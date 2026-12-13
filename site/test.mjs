import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
const root = fileURLToPath(new URL("../_site/", import.meta.url));
const files = (await fs.readdir(root, { recursive: true })).filter((f) =>
  f.endsWith(".html"),
);
const decode = (s) =>
  s.replaceAll("&amp;", "&").replaceAll("&quot;", '"').replaceAll("&#39;", "'");
test("build creates ten reading pages and a custom 404", () =>
  assert.equal(files.length, 11));
for (const file of files) {
  test(`${file}: accessible structure, valid math, and local links`, async () => {
    const html = await fs.readFile(path.join(root, file), "utf8");
    assert.match(html, /<html lang="en">/);
    assert.match(html, /<main id="main"/);
    assert.equal((html.match(/<h1[ >]/g) ?? []).length, 1);
    assert.match(html, /name="description"/);
    assert.doesNotMatch(html, /katex-error|ParseError|KaTeX parse error/);
    const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]);
    assert.equal(ids.length, new Set(ids).size, "duplicate IDs");
    for (const match of html.matchAll(/(?:href|src)="([^"]+)"/g)) {
      const href = decode(match[1]);
      const target = new URL(
        href,
        `https://example.test/papers/${file.replace(/index\.html$/, "")}`,
      );
      if (target.origin !== "https://example.test") continue;
      assert.ok(
        target.pathname.startsWith("/papers/"),
        `link escaped project prefix: ${href}`,
      );
      let dest = path.join(
        root,
        decodeURIComponent(target.pathname.slice("/papers/".length)),
      );
      const stat = await fs.stat(dest).catch(() => null);
      assert.ok(stat, `missing target: ${href} in ${file}`);
      if (stat.isDirectory()) dest = path.join(dest, "index.html");
      if (dest.endsWith(".html") && target.hash) {
        const text = await fs.readFile(dest, "utf8");
        const id = decodeURIComponent(target.hash.slice(1));
        assert.ok(
          text.includes(`id="${id}"`),
          `missing anchor: ${href} in ${file}`,
        );
      }
    }
  });
}
test("every research PDF is preserved byte-for-byte", async () => {
  for (const dir of [
    "growing-width-sat",
    "hitting-set",
    "observation-width",
    "abstract-storage",
    "balanced-agreement",
  ]) {
    const source = await fs.readFile(
      new URL(`../${dir}/main.pdf`, import.meta.url),
    );
    const published = await fs.readFile(path.join(root, dir, "main.pdf"));
    assert.deepEqual(source, published);
  }
});
test("all math is pre-rendered with accessible MathML", async () => {
  for (const file of [
    "index.html",
    "introduction/index.html",
    "balanced-agreement/index.html",
  ]) {
    const html = await fs.readFile(path.join(root, file), "utf8");
    assert.match(html, /<math /);
    assert.doesNotMatch(html, /<script[^>]+src="https?:/);
  }
});
