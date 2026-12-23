import { test, expect } from "@playwright/test";
const routes = [
  "",
  "spelling-unwrap/",
  "which-logs/",
  "queue-carpet/",
  "generative-abstraction/",
  "growing-width-sat/",
  "hitting-set/",
  "observation-width/",
  "abstract-storage/",
  "balanced-agreement/",
  "balanced-agreement/checks/",
  "optimizations/",
  "optimizations/affine-fold/",
  "optimizations/affine-fold/checks/",
  "optimizations/affine-fold/essay/",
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
test("the compiler paper opens from the index and links to its checks and sources", async ({ page }) => {
  const base = "/papers/optimizations/affine-fold/";
  await page.goto("/papers/");
  const link = page.locator(`#papers a[href="${base}"]`);
  const title = await link.innerText();
  await link.click();
  await expect(page.locator("h1")).toHaveText(title);
  await expect(page.locator(".prose .katex-display").first()).toBeVisible();
  await expect(page.locator(".prose math").first()).toBeAttached();
  for (const asset of ["main.pdf", "main.typ"]) {
    await expect(page.locator(`.article-actions a[href="${base}${asset}"]`)).toBeVisible();
  }
  await page.locator(`.article-actions a[href="${base}checks/"]`).click();
  await expect(page).toHaveURL(/\/optimizations\/affine-fold\/checks\/$/);
  for (const asset of ["Modular.lean", "llvm/AffineFold.cpp", "llvm/affine.csv", "llvm/flags.json"]) {
    await expect(page.locator(`.prose a[href="${base}${asset}"]`).first()).toBeVisible();
  }
  await page.locator(`.article-actions a[href="${base}"]`).click();
  await expect(page).toHaveURL(/\/optimizations\/affine-fold\/$/);
});

test("the compiler listings and timing tables match the archived evidence", async ({ page }) => {
  const base = "/papers/optimizations/affine-fold/";
  const assembly = await (await page.request.get(base + "llvm/affine-assembly.json")).json();
  const csv = await (await page.request.get(base + "llvm/affine.csv")).text();
  const [header, ...lines] = csv.trim().split(/\r?\n/).map(line => line.split(","));
  const trials = lines.map(row => Object.fromEntries(header.map((k, i) => [k, row[i]])));
  const measurements = Object.keys(assembly).map(name => {
    const runs = trials.filter(row => row.case === name);
    const [stock, plugin] = ["stock", "plugin"].map(build => {
      const ns = runs.filter(row => row.build === build)
        .map(row => Number(row.ns)).sort((a, b) => a - b);
      expect(ns).toHaveLength(60);
      return (ns[29] + ns[30]) / 2000;
    });
    return [runs[0].slots, stock.toFixed(2), plugin.toFixed(2), (stock / plugin).toFixed(2) + "×"];
  });
  await page.goto(base);
  const blocks = await page.locator(".prose pre code.language-asm").allTextContents();
  const listings = ["skip", "indexed"].flatMap(name => Object.values(assembly[name]));
  expect(blocks.map(text => text.trim())).toEqual(expect.arrayContaining(listings));
  for (const route of ["", "checks/"]) {
    if (route) await page.goto(base + route);
    const rows = await page.locator(".prose tbody tr").evaluateAll(trs =>
      trs.map(tr => [...tr.cells].slice(-4).map(td => td.textContent.trim().replaceAll(",", ""))),
    );
    for (const result of measurements) expect(rows).toContainEqual(result);
  }
});

test("the compiler essay opens directly from the Essays index", async ({ page }) => {
  await page.goto("/papers/#essays");
  const link = page.locator('#essays a[href="/papers/optimizations/affine-fold/essay/"]');
  const title = await link.innerText();
  await link.click();
  await expect(page).toHaveURL(/\/optimizations\/affine-fold\/essay\/$/);
  await expect(page.locator("h1")).toHaveText(title);
  await expect(page.locator("#affine-seed")).toBeVisible();
});

test("the seed essay compares both methods and links back to the paper", async ({ page }) => {
  const base = "/papers/optimizations/affine-fold/";
  await page.goto(base);
  await page.locator(`.article-actions a[href="${base}essay/"]`).click();
  await expect(page).toHaveURL(/\/optimizations\/affine-fold\/essay\/$/);
  const seed = page.locator("#pick-a-seed + .affine-fold").getByLabel("Seed", { exact: true });
  const results = page.locator("#affine-direct, #affine-formula");
  const shortcut = page.locator("#affine-shortcut");
  await expect(seed).toHaveValue("1");
  await expect(results).toHaveText(["3,200,001,012", "3,200,001,012"]);
  await shortcut.locator("summary").click();
  await expect(shortcut.locator("ol")).toBeVisible();
  await expect(shortcut).toContainText("7,494,968,308");
  await seed.fill("4294967296");
  await expect(seed).toHaveAttribute("aria-invalid", "true");
  await expect(results).toHaveText(["", ""]);
  await expect(shortcut).toBeHidden();
  for (const [input, draw] of [["0", "3,907,123,911"], ["4294967295", "319,279,514"]]) {
    await seed.fill(input);
    await expect(results).toHaveText([draw, draw]);
    await expect(shortcut.locator("ol")).toBeVisible();
    await expect(shortcut).toContainText(`The remainder is ${draw}.`);
    await expect(page.locator("#affine-status")).toContainText("match");
  }
  await page.locator(`.article-actions a[href="${base}"]`).click();
  await expect(page).toHaveURL(/\/optimizations\/affine-fold\/$/);
});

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
test("the logging shortcut loses a distinction for two of the queue's four replies", async ({ page }) => {
  await page.goto("/papers/");
  await page.getByRole("link", { name: "When Can I Forget?", exact: true }).click();
  await expect(page).toHaveURL(/\/which-logs\/$/);
  const replies = page.locator(".replies");
  await expect(replies.getByRole("radio", { name: "Taken" })).toBeChecked();
  for (const [name, verdicts] of [
    ["Neither", ["No", "No"]],
    ["Accepted", ["No", "Yes"]],
    ["Taken", ["Yes", "No"]],
    ["Both", ["Yes", "Yes"]],
  ]) {
    await replies.getByRole("radio", { name, exact: true }).check();
    await expect(replies.locator("tbody td:nth-child(3)")).toHaveText(["0", "0"]);
    await expect(replies.locator("tbody td:last-child")).toHaveText(verdicts);
  }
  await expect(page.locator(".prose a[download][href$='.excalidraw']")).toHaveCount(5);
  await expect(page.locator(".prose blockquote").last()).toHaveText(
    "I can forget the difference between two pasts exactly when every possible future gives the same verdict for both.",
  );
});

test("a link to a logging plan reveals the table and readers can compare alternatives", async ({ page }) => {
  await page.goto("/papers/which-logs/#plan-1-2");
  await expect(page.locator(".prose details[open]")).toHaveCount(1);
  await expect(page.locator("#plan-1-2")).toBeVisible();
  await expect(page.locator(".matrix button")).toHaveCount(16);
  for (const [id, safe] of [["plan-1-2", true], ["plan-2-2", false]]) {
    const cell = page.locator("#" + id);
    await cell.click();
    await expect(cell).toHaveAttribute("aria-pressed", "true");
    await expect(page.locator(".matrix [aria-pressed=true]")).toHaveCount(1);
    await expect(page.locator(".verdict")).toContainText(safe ? "Yes" : "No");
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
  await page.goto("/papers/optimizations/affine-fold/essay/");
  await expect(page.locator("#pick-a-seed")).toBeVisible();
  await expect(page.locator("#affine-seed")).toHaveCount(0);
  await expect(page.locator(".prose")).toContainText(/3,?907,?123,?911/);
  await context.close();
});

test("category links jump to distinct essay and paper sections", async ({ page }) => {
  await page.goto("/papers/");
  await expect(page.locator("#essays .post-entry")).toHaveCount(5);
  await expect(page.locator("#papers .post-entry")).toHaveCount(6);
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
