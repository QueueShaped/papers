import { test, expect } from "@playwright/test";
const routes = [
  "",
  "introduction/",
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
test("readers can follow the introduction and chapter contents", async ({
  page,
}, testInfo) => {
  await page.goto("/papers/");
  await page.getByRole("link", { name: "Start with the introduction" }).click();
  await expect(page).toHaveURL(/\/introduction\/$/);
  if (testInfo.project.name === "mobile")
    await page.getByText("On this page", { exact: true }).click();
  await page
    .getByRole("link", { name: "3. Some summaries must be large", exact: true })
    .click();
  await expect(page).toHaveURL(/#3-some-summaries-must-be-large$/);
  await expect(
    page.locator('[id="3-some-summaries-must-be-large"]'),
  ).toBeInViewport();
  await expect(page.locator(".print-button")).toHaveCount(1);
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
