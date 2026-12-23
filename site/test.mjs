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
test("build creates sixteen reading pages and a custom 404", () =>
  assert.equal(files.length, 17));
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
    "optimizations/affine-fold",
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
    "generative-abstraction/index.html",
    "queue-carpet/index.html",
    "which-logs/index.html",
    "balanced-agreement/index.html",
    "optimizations/affine-fold/index.html",
  ]) {
    const html = await fs.readFile(path.join(root, file), "utf8");
    assert.match(html, /<math /);
    assert.doesNotMatch(html, /<script[^>]+src="https?:/);
  }
});

test("the optimization collection links to the paper and preserves its sources and data", async () => {
  const dir = path.join(root, "optimizations/affine-fold");
  const source = new URL("../optimizations/affine-fold/", import.meta.url);
  const sitemap = await fs.readFile(path.join(root, "sitemap.xml"), "utf8");
  for (const route of ["", "affine-fold/", "affine-fold/checks/", "affine-fold/essay/"])
    assert.ok(sitemap.includes(`/optimizations/${route}</loc>`));
  const collection = await fs.readFile(path.join(root, "optimizations/index.html"), "utf8");
  assert.match(collection, /href="\/papers\/optimizations\/affine-fold\/"/);
  for (const file of [
    "paper.md", "essay.md", "main.typ", "Modular.lean", "llvm/AffineFold.cpp",
    "llvm/affine.csv", "llvm/affine-assembly.json", "llvm/flags.json",
  ]) {
    const published = await fs.readFile(path.join(dir, file));
    assert.deepEqual(published, await fs.readFile(new URL(file, source)), file);
  }
});

test("the interactive essays keep their static content and load only their own controls", async () => {
  for (const file of files) {
    const html = await fs.readFile(path.join(root, file), "utf8");
    const logging = file === "which-logs/index.html";
    const seed = file === "optimizations/affine-fold/essay/index.html";
    for (const ext of ["css", "js"]) {
      assert.equal(html.includes(`/assets/which-logs.${ext}`), logging);
      assert.equal(html.includes(`/assets/affine-fold.${ext}`), seed);
    }
    if (seed) assert.match(html, /id="pick-a-seed"/);
    if (!logging) continue;
    assert.equal((html.match(/<details class="markdown-details">/g) ?? []).length, 5);
    assert.equal((html.match(/<table>/g) ?? []).length, 6);
    assert.match(html, /Saved bit/);
    assert.match(html, /We’ll log <em>Taken<\/em> only/);
    assert.match(html, /Astraea and OpenAI Codex wrote this essay together/);
  }
});

test("homepage presents independent posts, not a unifying thesis", async () => {
  const html = await fs.readFile(path.join(root, "index.html"), "utf8");
  assert.match(html, /<h1>Writing<\/h1>/);
  assert.match(html, /No demos published yet\./);
  assert.equal((html.match(/class="post-entry"/g) ?? []).length, 11);
  assert.doesNotMatch(html, /The guiding question|Five ways into the question|Start with the introduction|introduction\//);
  const groups = [...html.matchAll(/<section id="(essays|papers|demos)"[\s\S]*?<\/section>/g)];
  assert.equal(groups.length, 3);
  for (const group of groups) {
    const dates = [...group[0].matchAll(/<time datetime="([^"]+)"/g)].map(m => m[1]);
    assert.deepEqual(dates, [...dates].sort().reverse());
    assert.equal((group[0].match(/class="post-entry"/g) ?? []).length, ({essays: 5, papers: 6, demos: 0})[group[1]]);
    const links = [...group[0].matchAll(/href="([^"]+)"/g)].map(m => m[1]);
    assert.equal(links.filter(href => href === "/papers/optimizations/affine-fold/essay/").length, group[1] === "essays" ? 1 : 0);
    assert.equal(links.filter(href => href === "/papers/optimizations/affine-fold/").length, group[1] === "papers" ? 1 : 0);
    assert.doesNotMatch(group[0], group[1] === "essays" ? /<span>Paper<\/span>/ : /<span>Essay<\/span>/);
  }
});

test("QueueShaped branding and repository links use the current account", async () => {
  for (const file of files) {
    const html = await fs.readFile(path.join(root, file), "utf8");
    assert.match(html, /<title>[^<]*QueueShaped<\/title>/);
    assert.match(html, /og:site_name" content="QueueShaped"/);
    assert.doesNotMatch(html, /Grad Ex Machina/);
    assert.match(html, /https:\/\/github\.com\/QueueShaped\/papers/);
  }
  const home = await fs.readFile(path.join(root, "index.html"), "utf8");
  assert.match(home, /class="wordmark"[^>]*>QueueShaped<\/a>/);
});

// Parser fixtures are deliberately not published as article content.
const { createMarkdown } = await import("./markdown.mjs");
const md = createMarkdown();
test("details render Markdown, math, links, lists, and fenced code", () => {
  const html = md.render(`::: details Why does it work?
## Derivation

**Reasoning** with $a+b$ and [a link](#derivation).

- First
- Second

$$
a^2+b^2
$$

\`\`\`js
const value = "<safe>";
\`\`\`
:::
`);
  assert.match(html, /^<details class="markdown-details"><summary>Why does it work\?<\/summary>/);
  for (const fragment of ["<h2>Derivation</h2>", "<strong>Reasoning</strong>", '<a href="#derivation">', "<ul>", "<math ", 'class="katex-display"', '<code class="language-js">', "&lt;safe&gt;"])
    assert.ok(html.includes(fragment), fragment);
  assert.doesNotMatch(html, /<details[^>]*\bopen\b|katex-error/);
  assert.match(html, /<\/div><\/details>\n$/);
});
test("details summaries and body HTML cannot inject markup", () => {
  const html = md.render('::: details <img src=x onerror=alert(1)> & "quoted" *literal* $x$\n<script>alert(1)</script>\n\n[bad](javascript:alert(1))\n:::');
  assert.match(html, /<summary>&lt;img src=x onerror=alert\(1\)&gt; &amp; &quot;quoted&quot; \*literal\* \$x\$<\/summary>/);
  assert.match(html, /&lt;script&gt;/);
  assert.doesNotMatch(html, /<img|<script|href="javascript:/);
  assert.equal(md.options.html, false);
});
test("longer fences support nested details and literal colon code fences", () => {
  const html = md.render(':::: details Outer\nBefore.\n\n::: details Inner\nInside.\n:::\n\n```text\n:::\n```\n\nAfter.\n::::\n\nOutside.');
  assert.equal((html.match(/<details /g) ?? []).length, 2);
  assert.match(html, /Inside\.<\/p>\n<\/div><\/details>/);
  assert.match(html, /<code class="language-text">:::\n<\/code>/);
  assert.match(html, /After\.<\/p>\n<\/div><\/details>\n<p>Outside\./);
});
test("details require a nonempty summary and do not reinterpret ordinary fences", () => {
  for (const source of ['::: details\nText\n:::', '::: details   \nText\n:::', '::: other Title\nText\n:::'])
    assert.doesNotMatch(md.render(source), /<details/);
  assert.doesNotMatch(md.render('```markdown\n::: details Example\nText\n:::\n```'), /<details/);
  assert.match(md.render('::: details Unclosed\nText'), /<\/div><\/details>\n$/);
});
