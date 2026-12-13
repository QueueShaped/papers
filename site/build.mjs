import fs from "node:fs/promises";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import MarkdownIt from "markdown-it";
import texmath from "markdown-it-texmath";
import katex from "katex";
import { papers } from "./papers.mjs";

const root = fileURLToPath(new URL("../", import.meta.url));
const out = path.join(root, "_site");
const base = process.env.BASE_PATH ?? "/papers";
if (!/^\/(?:[a-zA-Z0-9_-]+(?:\/[a-zA-Z0-9_-]+)*)?$/.test(base))
  throw new Error(
    "BASE_PATH must be / or a slash-prefixed path without a trailing slash",
  );
const prefix = base === "/" ? "" : base;
const url = (p = "") => `${prefix}/${p}`;
const origin = "https://gradexmachina.github.io";
const repo = "https://github.com/GradExMachina/papers";
const escape = (s) =>
  String(s).replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
const math = (s, displayMode = true) =>
  katex.renderToString(s, {
    displayMode,
    throwOnError: true,
    strict: "error",
    output: "htmlAndMathml",
  });
const md = new MarkdownIt({ html: false, typographer: true }).use(texmath, {
  engine: katex,
  delimiters: "dollars",
  katexOptions: { throwOnError: true, strict: "error" },
});
const sourceRoute = (target) => {
  if (target === "README.md") return url("about/");
  if (target === "balanced-agreement/paper.md")
    return url("balanced-agreement/");
  if (target === "balanced-agreement/README.md")
    return url("balanced-agreement/checks/");
  if (/^[^/]+\/README\.md$/.test(target))
    return url(`${target.split("/")[0]}/`);
  return url(target);
};
function render(source, sourceFile) {
  const tokens = md.parse(source, {});
  const toc = [];
  const used = new Map();
  for (let i = 0; i < tokens.length; i++) {
    const token = tokens[i];
    if (token.type === "heading_open") {
      const text = tokens[i + 1].content;
      const slug = text
        .toLowerCase()
        .replace(/[^\p{L}\p{N}\s-]/gu, "")
        .trim()
        .replace(/\s+/g, "-");
      const count = used.get(slug) ?? 0;
      used.set(slug, count + 1);
      const id = slug + (count ? `-${count}` : "");
      token.attrSet("id", id);
      if (token.tag === "h2") toc.push({ id, text });
    }
    for (const child of token.children ?? []) {
      const attr =
        child.type === "link_open"
          ? "href"
          : child.type === "image"
            ? "src"
            : null;
      if (!attr) continue;
      const href = child.attrGet(attr);
      if (/^(?:[a-z]+:|\/|#)/i.test(href)) continue;
      // Editorial content uses site routes, while original drafts use source paths.
      if (sourceFile.startsWith("site/")) continue;
      const [file, fragment] = href.split("#");
      const resolved = path.posix.normalize(
        path.posix.join(path.posix.dirname(sourceFile), file),
      );
      child.attrSet(
        attr,
        sourceRoute(resolved) + (fragment ? `#${fragment}` : ""),
      );
      if (child.type === "image") child.attrSet("loading", "lazy");
    }
  }
  return { html: md.renderer.render(tokens, md.options, {}), toc };
}
const read = (f) => fs.readFile(path.join(root, f), "utf8");
const stripTitle = (s) => s.replace(/^# .+\n+/, "");
const disclosure = `<aside class="review-note"><span class="note-label">A note on status</span> These are working drafts, not independently reviewed results. Astraea shaped the research direction; OpenAI Codex developed the arguments, original prose, programs, and Lean formalizations. Formal coverage varies by paper. <a href="${url("about/")}">Read the methods &amp; caveats&nbsp;↗</a></aside>`;
function shell({ title, description, route = "", content, kind = "page" }) {
  const canonical = `${origin}${url(route)}`;
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escape(title)} · Grad Ex Machina</title><meta name="description" content="${escape(description)}"><meta name="theme-color" content="#f8f5ee"><link rel="canonical" href="${canonical}">
<meta property="og:type" content="${kind === "article" ? "article" : "website"}"><meta property="og:title" content="${escape(title)}"><meta property="og:description" content="${escape(description)}"><meta property="og:url" content="${canonical}"><meta property="og:image" content="${origin}${url("assets/social.svg")}">
<link rel="icon" href="${url("assets/favicon.svg")}" type="image/svg+xml"><link rel="stylesheet" href="${url("assets/katex/katex.min.css")}"><link rel="stylesheet" href="${url("assets/style.css")}"><script src="${url("assets/reader.js")}" defer></script></head>
<body><a class="skip-link" href="#main">Skip to content</a><div class="reading-progress" aria-hidden="true"></div>
<header class="site-header"><a class="wordmark" href="${url()}"><span class="brand-symbol" aria-hidden="true">∴</span> Grad Ex Machina<span class="wordmark-sub">A mathematical notebook</span></a><nav aria-label="Main navigation"><a href="${url("#library")}">Papers</a><a href="${url("generative-abstraction/")}">Essay</a><a href="${url("about/")}">About</a><a class="source-nav" href="${repo}">Source <span aria-hidden="true">↗</span></a></nav></header>
${content}
<footer class="site-footer"><a class="footer-brand" href="${url()}">Grad Ex Machina <span aria-hidden="true">∎</span></a><p>Exact algorithms. Reusable summaries. The distinctions that matter.</p><div><a href="${repo}">Source &amp; proofs ↗</a><a href="${url("about/")}">Methods &amp; disclosure</a><a href="#">Back to top ↑</a></div></footer></body></html>`;
}
function article({
  title,
  dek,
  eyebrow,
  source,
  sourceFile,
  route,
  actions = "",
  extra = "",
  next = "",
}) {
  const { html, toc } = render(stripTitle(source), sourceFile);
  const words = source.split(/\s+/).length;
  return shell({
    title,
    description: dek,
    route,
    kind: "article",
    content: `<main id="main" class="article-page"><div class="article-heading"><a class="back-link" href="${url("#library")}">← The notebook</a><p class="eyebrow">${eyebrow} <span>· ${Math.max(1, Math.ceil(words / 220))} min read</span></p><h1>${escape(title)}</h1><p class="dek">${escape(dek)}</p><div class="article-actions">${actions}<button class="print-button" type="button">Print / save PDF <span aria-hidden="true">↗</span></button></div></div>
<div class="article-layout"><aside class="contents"><details open><summary>On this page</summary><nav aria-label="Table of contents">${toc.map((t) => `<a href="#${escape(t.id)}">${escape(t.text)}</a>`).join("")}</nav></details><p class="margin-note">Read slowly.<br>Check the assumptions.<br>Follow the proof.</p></aside><div class="article-body">${extra}<article class="prose">${html}</article>${disclosure}${next}</div></div></main>`,
  });
}
async function write(route, html) {
  const dest = path.join(out, route, "index.html");
  await fs.mkdir(path.dirname(dest), { recursive: true });
  await fs.writeFile(dest, html);
}
await fs.rm(out, { recursive: true, force: true });
await fs.mkdir(path.join(out, "assets"), { recursive: true });
for (const file of ["style.css", "reader.js", "favicon.svg", "social.svg"])
  await fs.copyFile(
    path.join(root, "site", file),
    path.join(out, "assets", file),
  );
await fs.cp(
  path.join(root, "node_modules/katex/dist"),
  path.join(out, "assets/katex"),
  { recursive: true },
);
await fs.mkdir(path.join(out, "assets/fonts"), { recursive: true });
for (const style of ["normal", "italic"]) {
  const font = `source-serif-4-latin-wght-${style}.woff2`;
  await fs.copyFile(
    path.join(
      root,
      "node_modules/@fontsource-variable/source-serif-4/files",
      font,
    ),
    path.join(out, "assets/fonts", font),
  );
}
await fs.copyFile(
  path.join(root, "node_modules/@fontsource-variable/source-serif-4/LICENSE"),
  path.join(out, "assets/fonts/LICENSE"),
);
// Publish only tracked research assets, never build caches or uncommitted drafts.
const dirs = [...papers.map((p) => p.slug), "generative-abstraction"];
const tracked = execFileSync("git", ["ls-files", "-z", "--", ...dirs], {
  cwd: root,
  encoding: "utf8",
})
  .split("\0")
  .filter(Boolean);
for (const file of tracked) {
  const dest = path.join(out, file);
  await fs.mkdir(path.dirname(dest), { recursive: true });
  await fs.copyFile(path.join(root, file), dest);
}

const illustration = `<svg class="cover-figure" viewBox="0 0 440 360" role="img" aria-labelledby="figure-title figure-desc"><title id="figure-title">Many states, one useful distinction</title><desc id="figure-desc">Eight states grouped into two classes, with arrows to two summary states labelled empty and full.</desc><defs><pattern id="grid" width="22" height="22" patternUnits="userSpaceOnUse"><circle cx="1" cy="1" r=".8" fill="currentColor" opacity=".18"/></pattern><marker id="arrow" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto"><path d="M0 0L7 3.5L0 7" fill="none" stroke="currentColor"/></marker></defs><rect width="440" height="360" fill="url(#grid)"/><g fill="none" stroke="currentColor"><ellipse cx="125" cy="107" rx="88" ry="58" stroke-dasharray="3 6" opacity=".5"/><ellipse cx="125" cy="260" rx="88" ry="58" stroke-dasharray="3 6" opacity=".5"/><path d="M213 107H314M213 260H314" marker-end="url(#arrow)" opacity=".6"/><path d="M346 136V228" marker-end="url(#arrow)"/><path d="M365 228Q420 183 365 137" marker-end="url(#arrow)"/><path d="M84 87L151 75L166 128L101 141Z M84 87L166 128M151 75L101 141M82 247L140 225L171 274L104 292Z M82 247L171 274" opacity=".24"/></g><g fill="var(--paper)" stroke="currentColor" stroke-width="1.4">${[
  [84, 87],
  [151, 75],
  [166, 128],
  [101, 141],
  [82, 247],
  [140, 225],
  [171, 274],
  [104, 292],
]
  .map(([x, y]) => `<circle cx="${x}" cy="${y}" r="7"/>`)
  .join(
    "",
  )}<circle cx="346" cy="107" r="29"/><circle cx="346" cy="260" r="29"/></g><g text-anchor="middle" fill="currentColor" font-family="Georgia, serif"><text x="346" y="115" font-size="24" font-style="italic">E</text><text x="346" y="268" font-size="24" font-style="italic">F</text><text x="125" y="24" font-size="14" font-style="italic">private states</text><text x="346" y="24" font-size="14" font-style="italic">what we retain</text><text x="269" y="94" font-size="19" font-style="italic">π</text><text x="269" y="247" font-size="19" font-style="italic">π</text></g></svg>`;
await write(
  "",
  shell({
    title: "The distinctions that matter",
    description:
      "A mathematical notebook on exact algorithms, reusable summaries, and what a system must remember.",
    content: `<main id="main"><section class="cover"><div class="cover-copy"><p class="eyebrow">Research notes &amp; essays <span> / December 2026</span></p><h1>The distinctions<br>that <em>matter.</em></h1><p class="cover-dek">What can we forget about a system<br class="desktop-break"> without changing what it can tell us?</p><p class="cover-intro">A notebook on exact algorithms, reusable summaries, and the mathematics of keeping just enough.</p><a class="primary-link" href="${url("introduction/")}">Start with the introduction <span aria-hidden="true">↗</span></a></div><figure class="cover-art">${illustration}<figcaption><span>Fig. 1</span> Many implementations. One observable shape.</figcaption></figure></section>
<section class="opening"><p class="section-label">The guiding question</p><div><h2>What must a summary remember?</h2><p>A queue hides its implementation. An algorithm reuses a partial answer. A collection of observations rules out possible worlds. In each case, the same question returns: which distinctions must survive?</p><a class="text-link" href="${url("introduction/")}">Read the connecting essay <span aria-hidden="true">→</span></a></div><aside class="opening-equation">${math(String.raw`q(E[S])=q(E[T])`)}<p>Different systems.<br>The same answers to allowed questions.</p></aside></section>
<section id="library" class="library"><div class="section-heading"><div><p class="section-label">The collected drafts</p><h2>Five ways into the question.</h2></div><p>01—05 <span> / Research papers</span></p></div><div class="paper-list">${papers.map((p) => `<a class="paper-row" href="${url(p.slug + "/")}"><span class="paper-number">${p.number}</span><div class="paper-copy"><p class="eyebrow">${p.category}</p><h3>${p.short}</h3><p>${p.description}</p></div><div class="paper-formula">${math(p.equation)}<span>Read the draft &amp; notes <span aria-hidden="true">↗</span></span></div></a>`).join("")}</div></section>
<section class="essay-feature"><div><p class="eyebrow">An illustrated essay <span> / Abstraction in practice</span></p><h2>A queue is<br><em>queue-shaped.</em></h2><p>Four billion queues agree on every ordinary call.<br>Then someone adds a restart key.</p><a class="primary-link" href="${url("generative-abstraction/")}">Read the essay <span aria-hidden="true">↗</span></a></div><div class="queue-trace" aria-label="A bug report: put accepted, put full, restart ready, take empty"><p class="trace-label">A very small bug report</p><div><code>put</code><span>→</span><span>accepted</span></div><div><code>put</code><span>→</span><span>full</span></div><div class="trace-restart"><code>restart</code><span>→</span><span>ready</span></div><div><code>take</code><span>→</span><span>empty <i>?</i></span></div><p class="trace-caption">Nobody took the job. Where did it go?</p></div></section>
<section class="home-disclosure">${disclosure}</section></main>`,
  }),
);
for (const p of papers) {
  const isFull = p.slug === "balanced-agreement";
  const sourceFile = `${p.slug}/${isFull ? "paper.md" : "README.md"}`;
  await write(
    p.slug,
    article({
      title: p.title,
      dek: p.description,
      eyebrow: `Paper ${p.number} / ${p.category}`,
      route: `${p.slug}/`,
      source: await read(sourceFile),
      sourceFile,
      actions: `<a href="${url(p.slug + "/main.pdf")}">Original PDF ↗</a><a href="${url(p.slug + "/main.typ")}">Typst source ↗</a>${isFull ? `<a href="${url(p.slug + "/checks/")}">Proofs &amp; checks →</a>` : ""}`,
      extra: `<section class="result-box"><p class="section-label">${isFull ? "At a glance" : "Reading guide"} · ${p.date}</p>${math(p.equation)}<p>${p.takeaway}</p></section>${!isFull ? '<p class="edition-note">Below: the original companion notes and verification guide. The complete mathematical paper is available in the PDF above.</p>' : ""}`,
      next: `<nav class="next-reading" aria-label="Continue reading"><span>Continue exploring</span><a href="${url(papers[Number(p.number)] ? papers[Number(p.number)].slug + "/" : "generative-abstraction/")}">${papers[Number(p.number)]?.short ?? "A queue is queue-shaped"} →</a></nav>`,
    }),
  );
}
await write(
  "balanced-agreement/checks",
  article({
    title: "Balanced agreement: proofs & checks",
    dek: "Formal coverage, exact examples, and reproduction commands for the agreement draft.",
    eyebrow: "Companion notes / Paper 05",
    route: "balanced-agreement/checks/",
    source: await read("balanced-agreement/README.md"),
    sourceFile: "balanced-agreement/README.md",
    actions: `<a href="${url("balanced-agreement/")}">Read the paper ←</a>`,
  }),
);
await write(
  "generative-abstraction",
  article({
    title: "A queue is queue-shaped",
    dek: "How to build four billion queues and lose one job.",
    eyebrow: "Essay / Abstraction in practice",
    route: "generative-abstraction/",
    source: (await read("generative-abstraction/README.md")).replace(
      "*How to build four billion queues and lose one job*",
      "",
    ),
    sourceFile: "generative-abstraction/README.md",
    actions: `<a href="${url("generative-abstraction/lean/Queue.lean")}">Lean companion ↗</a><a href="${repo}/tree/main/generative-abstraction">Original source ↗</a>`,
  }),
);
await write(
  "introduction",
  article({
    title: "What must a summary remember?",
    dek: "A reading path through exact algorithms, hidden states, and the distinctions we cannot afford to lose.",
    eyebrow: "Start here / A connecting essay",
    route: "introduction/",
    source: await read("site/content/introduction.md"),
    sourceFile: "site/content/introduction.md",
    extra:
      '<p class="edition-note">An editorial introduction for this site, based on the repository’s unreviewed drafts. It is a reading guide, not an additional research result.</p>',
  }),
);
await write(
  "about",
  article({
    title: "About this notebook",
    dek: "Research direction, methods, formal coverage, and the original guide to the drafts.",
    eyebrow: "Colophon / Read & verify",
    route: "about/",
    source: await read("README.md"),
    sourceFile: "README.md",
    extra:
      '<p class="edition-note">The original repository overview follows. The site adds an editorial introduction and short reading guides; the research texts and companion files remain unchanged. Typeset in Source Serif 4, with locally hosted KaTeX mathematics. No analytics, tracking, or external font requests.</p>',
  }),
);
await fs.writeFile(
  path.join(out, "404.html"),
  shell({
    title: "Page not found",
    description: "Return to the mathematical notebook.",
    route: "404.html",
    content: `<main id="main" class="not-found"><p class="eyebrow">404 / Outside the domain</p><h1>This page is undefined.</h1><p>The notebook is still here.</p><a class="primary-link" href="${url()}">Return to the contents →</a></main>`,
  }),
);
await fs.writeFile(path.join(out, ".nojekyll"), "");
const routes = [
  "",
  "introduction/",
  "about/",
  "generative-abstraction/",
  "balanced-agreement/checks/",
  ...papers.map((p) => p.slug + "/"),
];
await fs.writeFile(
  path.join(out, "sitemap.xml"),
  `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${routes.map((r) => `<url><loc>${origin}${url(r)}</loc></url>`).join("")}</urlset>`,
);
console.log(`Built ${routes.length} pages in _site with base ${base}`);
