import { test, expect } from "@playwright/test";
import { createMarkdown } from "../markdown.mjs";

const fixturePath = "/papers/__details-test__/";
const md = createMarkdown();
const source = `:::: details Why does this work?
A **Markdown** explanation with $a+b$.

- First step
- Second step

::: details What about the boundary case?
## Hidden derivation

The complete argument is here.

$$
${Array.from({ length: 40 }, (_, i) => `x_{${i}}`).join(" + ")} = 0
$$

\`\`\`js
const longLine = "${"a".repeat(220)}";
\`\`\`

| ${"WideColumn".repeat(80)} | Value |
| --- | --- |
| Example | 1 |
:::

Final outer paragraph.
::::

::: details <img src=x onerror=alert(1)> & plain text
<script>alert(1)</script>
:::
`;
const tokens = md.parse(source, {});
for (const token of tokens)
  if (token.type === "heading_open") token.attrSet("id", "hidden-derivation");
const html = `<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="/papers/assets/style.css">
<link rel="stylesheet" href="/papers/assets/katex/katex.min.css">
<script defer src="/papers/assets/reader.js"></script></head><body>
<main id="main" class="article-page"><h1>Disclosure test fixture</h1>
<p><a href="#hidden-derivation">Jump to derivation</a></p>
<article class="prose">${md.renderer.render(tokens, md.options, {})}</article></main></body></html>`;
async function fixture(page, hash = "") {
  const errors = [];
  page.on("requestfailed", (request) => errors.push(`${request.url()}: ${request.failure()?.errorText}`));
  page.on("response", (response) => {
    if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
  });
  page.on("pageerror", (error) => errors.push(error.message));
  await page.route(`**${fixturePath}`, (route) => route.fulfill({ contentType: "text/html", body: html }));
  await page.goto(fixturePath + hash);
  expect(errors, "fixture assets and reader must load successfully").toEqual([]);
}
const outer = (page) => page.locator(".markdown-details").nth(0);
const inner = (page) => page.locator(".markdown-details").nth(1);

test("details start closed and toggle natively with keyboard", async ({ page }) => {
  await fixture(page);
  await expect(outer(page)).not.toHaveAttribute("open");
  await expect(page.locator("#hidden-derivation")).toBeHidden();
  await page.keyboard.press("Tab"); // Anchor before the article.
  await page.keyboard.press("Tab");
  await expect(outer(page).locator(":scope > summary")).toBeFocused();
  await page.keyboard.press("Enter");
  await expect(outer(page)).toHaveAttribute("open", "");
  await page.keyboard.press("Tab");
  await expect(inner(page).locator(":scope > summary")).toBeFocused();
  await page.keyboard.press("Space");
  await expect(page.locator("#hidden-derivation")).toBeVisible();
  await page.keyboard.press("Space");
  await expect(inner(page)).not.toHaveAttribute("open");
  await expect(outer(page)).toHaveAttribute("open", "");
});

test("folds and pre-rendered math work without JavaScript", async ({ browser }, testInfo) => {
  const context = await browser.newContext({ javaScriptEnabled: false, viewport: testInfo.project.use.viewport });
  const page = await context.newPage();
  await fixture(page);
  await outer(page).locator(":scope > summary").click();
  await inner(page).locator(":scope > summary").click();
  await expect(page.locator("#hidden-derivation")).toBeVisible();
  await expect(page.locator(".katex").first()).toBeVisible();
  await expect(page.locator(".prose ul li")).toHaveCount(2);
  await expect(page.locator(".prose pre code")).toContainText("const longLine");
  await expect(page.locator(".prose img, .prose script")).toHaveCount(0);
  await expect(page.locator(".markdown-details > summary").last()).toHaveText('<img src=x onerror=alert(1)> & plain text');
  await context.close();
});

test("open folds contain wide math, code, and tables without page overflow", async ({ page }) => {
  await fixture(page);
  for (const summary of await page.locator(".markdown-details > summary").all()) await summary.click();
  await page.evaluate(() => document.fonts.ready);
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1)).toBe(true);
  for (const selector of ["pre", "table", ".katex-display"])
    expect(await page.locator(selector).evaluate((el) => el.scrollWidth > el.clientWidth), `${selector} should scroll locally`).toBe(true);
});

test("initial and subsequent fragments reveal all ancestors", async ({ page }) => {
  const errors = [];
  page.on("pageerror", (error) => errors.push(error.message));
  await fixture(page, "#hidden-derivation");
  await expect(page.locator("#hidden-derivation")).toBeInViewport();
  await expect(outer(page)).toHaveAttribute("open", "");
  await expect(inner(page)).toHaveAttribute("open", "");
  await page.evaluate(() => {
    location.hash = "other";
    document.querySelectorAll(".markdown-details").forEach((el) => { el.open = false; });
  });
  await page.getByRole("link", { name: "Jump to derivation" }).click();
  await expect(page.locator("#hidden-derivation")).toBeInViewport();
  // Clicking the same fragment after closing a fold must reveal it again.
  await outer(page).locator(":scope > summary").click();
  await page.getByRole("link", { name: "Jump to derivation" }).click();
  await expect(page.locator("#hidden-derivation")).toBeInViewport();
  await page.evaluate(() => { location.hash = "%E0%A4%A"; });
  await expect(page).toHaveURL(/%E0%A4%A$/);
  expect(errors).toEqual([]);
});

test("printing expands all folds and restores mixed states", async ({ page }) => {
  await fixture(page);
  await outer(page).locator(":scope > summary").click();
  await page.evaluate(() => {
    window.dispatchEvent(new Event("beforeprint"));
    window.dispatchEvent(new Event("beforeprint")); // Repeated notification is safe.
  });
  for (const details of await page.locator(".markdown-details").all())
    await expect(details).toHaveAttribute("open", "");
  await page.emulateMedia({ media: "print" });
  await expect(page.locator("#hidden-derivation")).toBeVisible();
  await page.evaluate(() => window.dispatchEvent(new Event("afterprint")));
  await page.emulateMedia({ media: "screen" });
  await expect(outer(page)).toHaveAttribute("open", "");
  await expect(inner(page)).not.toHaveAttribute("open");
  await expect(page.locator(".markdown-details").last()).not.toHaveAttribute("open");
});

test("modern print CSS reveals closed folds without JavaScript", async ({ browser }, testInfo) => {
  const context = await browser.newContext({ javaScriptEnabled: false, viewport: testInfo.project.use.viewport });
  const page = await context.newPage();
  await fixture(page);
  await expect(page.locator("#hidden-derivation")).toBeHidden();
  await page.emulateMedia({ media: "print" });
  await expect(page.locator("#hidden-derivation")).toBeVisible();
  await expect(outer(page)).not.toHaveAttribute("open");
  await context.close();
});
