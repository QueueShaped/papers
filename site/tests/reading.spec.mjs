import { test, expect } from "@playwright/test";
const routes = [
  "",
  "queue-carpet/",
  "generative-abstraction/",
  "growing-width-sat/",
  "hitting-set/",
  "observation-width/",
  "abstract-storage/",
  "balanced-agreement/",
  "balanced-agreement/checks/",
  "about/",
];
for (const route of routes) {
  test(`${route || "home"} loads without errors or page overflow`, async ({
    page,
  }) => {
    const errors = [];
    page.on("pageerror", (e) => errors.push(e.message));
    page.on("response", (r) => {
      if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`);
    });
    const response = await page.goto(`/papers/${route}`);
    expect(response.status()).toBe(200);
    await page.evaluate(() => document.fonts.ready);
    await expect(page.locator("h1")).toBeVisible();
    expect(
      await page.evaluate(
        () => document.documentElement.scrollWidth <= innerWidth + 1,
      ),
    ).toBe(true);
    expect(await page.locator(".katex-error").count()).toBe(0);
    expect(errors).toEqual([]);
    if (route === "")
      await page.screenshot({
        path: `test-results/home-${test.info().project.name}.png`,
        fullPage: true,
      });
    if (route === "generative-abstraction/") {
      expect(await page.locator(".prose img").count()).toBe(4);
      for (const image of await page.locator(".prose img").all()) {
        await image.scrollIntoViewIfNeeded();
        await expect.poll(() => image.evaluate(i => i.complete && i.naturalWidth > 0)).toBe(true);
      }
      await expect
        .poll(() =>
          page
            .locator(".prose img")
            .evaluateAll((imgs) =>
              imgs.every((i) => i.complete && i.naturalWidth > 0),
            ),
        )
        .toBe(true);
    }
  });
}
test("readers can choose an independent post and its contents", async ({
  page,
}, testInfo) => {
  await page.goto("/papers/");
  await page.getByRole("link", { name: "A queue is queue-shaped", exact: true }).click();
  await expect(page).toHaveURL(/\/generative-abstraction\/$/);
  await page.getByText("On this page", { exact: true }).click();
  await page
    .getByRole("link", { name: "Give the user a third key", exact: true })
    .click();
  await expect(page).toHaveURL(/#give-the-user-a-third-key$/);
  await expect(
    page.locator('[id="give-the-user-a-third-key"]'),
  ).toBeInViewport();
  await expect(page.locator(".print-button")).toHaveCount(1);
});
test("the 33rd bit essay opens from the index and links into its proofs", async ({ page }) => {
  await page.goto("/papers/");
  await page.getByRole("link", { name: "Where did the 33rd bit go?", exact: true }).click();
  await expect(page).toHaveURL(/\/queue-carpet\/$/);
  const folds = page.locator(".prose .markdown-details");
  await expect(folds).toHaveCount(7);
  await expect(page.locator(".prose details[open]")).toHaveCount(0);
  await page.goto("/papers/queue-carpet/#the-futamura-projections");
  await expect(page.locator("#the-futamura-projections")).toBeInViewport();
  await expect(page.locator(".prose details[open]")).toHaveCount(1);
  for (const fold of await folds.all())
    if (!(await fold.evaluate(element => element.open))) await fold.locator("summary").click();
  await expect(page.locator(".prose details[open]")).toHaveCount(7);
  const diagrams = page.locator(".prose img");
  await expect(diagrams).toHaveCount(5);
  for (const image of await diagrams.all()) {
    await image.scrollIntoViewIfNeeded();
    await expect.poll(() => image.evaluate(i => i.complete && i.naturalWidth > 0)).toBe(true);
  }
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1)).toBe(true);
});
test("content and math remain readable without JavaScript", async ({
  browser,
}) => {
  const context = await browser.newContext({ javaScriptEnabled: false });
  const page = await context.newPage();
  await page.goto("/papers/balanced-agreement/");
  await expect(page.locator(".prose .katex").first()).toBeVisible();
  await expect(
    page.getByRole("heading", {
      name: "1. How much of the experiment must we keep?",
    }),
  ).toBeVisible();
  await context.close();
});

test("category links jump to distinct essay and paper sections", async ({ page }) => {
  await page.goto("/papers/");
  await expect(page.locator("#essays .post-entry")).toHaveCount(2);
  await expect(page.locator("#papers .post-entry")).toHaveCount(5);
  await expect(page.locator("#demos .post-entry")).toHaveCount(0);
  await expect(page.locator("#demos")).toContainText("No demos published yet.");
  const categories = page.getByRole("navigation", { name: "Main navigation" });
  await categories.getByRole("link", { name: /Papers/ }).click();
  await expect(page).toHaveURL(/#papers$/);
  await expect(page.locator("#papers-title")).toBeInViewport();
  await categories.getByRole("link", { name: /Demos/ }).click();
  await expect(page).toHaveURL(/#demos$/);
  await expect(page.locator("#demos-title")).toBeInViewport();
  await page.getByRole("navigation", { name: "Main navigation" }).getByRole("link", { name: "Essays", exact: true }).click();
  await expect(page).toHaveURL(/#essays$/);
  await expect(page.locator("#essays-title")).toBeInViewport();
});
