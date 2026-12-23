import fs from "node:fs/promises";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { createMarkdown } from "./markdown.mjs";
import katex from "katex";
import { collections, papers } from "./papers.mjs";

const root = fileURLToPath(new URL("../", import.meta.url));
const out = path.join(root, "_site");
const base = process.env.BASE_PATH ?? "/papers";
if (!/^\/(?:[a-zA-Z0-9_-]+(?:\/[a-zA-Z0-9_-]+)*)?$/.test(base))
  throw new Error(
    "BASE_PATH must be / or a slash-prefixed path without a trailing slash",
  );
const prefix = base === "/" ? "" : base;
const url = (p = "") => `${prefix}/${p}`;
const origin = "https://queueshaped.github.io";
const repo = "https://github.com/QueueShaped/papers";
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
const md = createMarkdown();
const fullPapers = papers.filter((p) => p.checks);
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
        url(readers.get(resolved) ?? resolved) + (fragment ? `#${fragment}` : ""),
      );
      if (child.type === "image") child.attrSet("loading", "lazy");
      if (attr === "href" && resolved.endsWith(".excalidraw"))
        child.attrSet("download", path.posix.basename(resolved));
    }
  }
  return { html: md.renderer.render(tokens, md.options, {}), toc };
}
const read = (f) => fs.readFile(path.join(root, f), "utf8");
const stripTitle = (s) => s.replace(/^# .+\n+/, "");
const disclosure = `<aside class="review-note"><span class="note-label">A note on status</span> These working drafts await independent review. Astraea directed the research. OpenAI Codex drafted the papers and developed the mathematical arguments, programs and Lean formalizations. Formal coverage varies by paper. Each essay describes how it was written. <a href="${url("about/")}">Read the methods &amp; caveats&nbsp;↗</a></aside>`;
function shell({ title, description, route = "", content, kind = "page", interactive }) {
  // Initialise an interactive essay before the reader resolves links to its controls.
  const extras = interactive
    ? `<link rel="stylesheet" href="${url("assets/" + interactive + ".css")}"><script src="${url("assets/" + interactive + ".js")}" defer></script>`
    : "";
  const canonical = `${origin}${url(route)}`;
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escape(title)} · QueueShaped</title><meta name="description" content="${escape(description)}"><meta name="theme-color" content="#ffffff"><link rel="canonical" href="${canonical}">
<meta property="og:site_name" content="QueueShaped"><meta property="og:type" content="${kind === "article" ? "article" : "website"}"><meta property="og:title" content="${escape(title)}"><meta property="og:description" content="${escape(description)}"><meta property="og:url" content="${canonical}"><meta property="og:image" content="${origin}${url("assets/social.svg")}">
<link rel="icon" href="${url("assets/favicon.svg")}" type="image/svg+xml"><link rel="stylesheet" href="${url("assets/katex/katex.min.css")}"><link rel="stylesheet" href="${url("assets/style.css")}">${extras}<script src="${url("assets/reader.js")}" defer></script></head>
<body><a class="skip-link" href="#main">Skip to content</a>
<header class="site-header"><a class="wordmark" href="${url()}">QueueShaped</a><nav class="category-nav" aria-label="Main navigation"><a href="${url("#essays")}">Essays</a><a href="${url("#papers")}">Papers</a><a href="${url("#demos")}">Demos</a><a href="${url("about/")}">About</a></nav></header>
${content}
<footer class="site-footer"><span>QueueShaped</span><div><a href="${repo}">Source</a><a href="${url("about/")}">Methods &amp; disclosure</a></div></footer></body></html>`;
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
  interactive,
}) {
  const { html, toc } = render(stripTitle(source), sourceFile);
  const words = source.split(/\s+/).length;
  return shell({
    title,
    description: dek,
    route,
    kind: "article",
    interactive,
    content: `<main id="main" class="article-page"><div class="article-heading"><a class="back-link" href="${url("#library")}">← All writing</a><p class="eyebrow">${eyebrow} <span>· ${Math.max(1, Math.ceil(words / 220))} min read</span></p><h1>${escape(title)}</h1><p class="dek">${escape(dek)}</p><div class="article-actions">${actions}<button class="print-button" type="button">Print / save PDF <span aria-hidden="true">↗</span></button></div></div>
<div class="article-layout"><aside class="contents"><details><summary>On this page</summary><nav aria-label="Table of contents">${toc.map((t) => `<a href="#${escape(t.id)}">${escape(t.text)}</a>`).join("")}</nav></details></aside><div class="article-body">${extra}<article class="prose">${html}</article>${disclosure}${next}</div></div></main>`,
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
const essays = [
  {
    slug: "spelling-unwrap",
    title: "How do you spell unwrap?",
    date: "23 December 2026",
    isoDate: "2026-12-23",
    description: "Nine ways past a linter, and thirty lints rewritten as questions.",
    topic: "Asking about code",
  },
  {
    slug: "which-logs",
    title: "When Can I Forget?",
    date: "13 December 2026",
    isoDate: "2026-12-13",
    description: "Two teams each remove a duplicate log. What must a deployment controller remember to catch the mistake?",
    topic: "Memory and observation",
    companion: "check.py",
    companionLabel: "Check the logging plans",
    interactive: "which-logs",
  },
  {
    slug: "queue-carpet",
    title: "Where did the 33rd bit go?",
    date: "13 December 2026",
    isoDate: "2026-12-13",
    description: "Eleven queues, two tests each. How much does it cost to sleep on a decision?",
    topic: "Information & flexibility",
    companion: "check.py",
    companionLabel: "Encoder and checks",
  },
  {
    slug: "generative-abstraction",
    title: "A queue is queue-shaped",
    date: "12 December 2026",
    isoDate: "2026-12-12",
    description: "How to build four billion queues and lose one job.",
    topic: "Abstraction in practice",
    companion: "lean/Queue.lean",
    companionLabel: "Lean companion",
  },
];
const paperPosts = [...papers].reverse().map((p) => ({
  ...p,
  kind: "Paper",
  isoDate: new Date(`${p.date} 00:00:00 GMT`).toISOString().slice(0, 10),
}));
// Each companion has its own entry under Essays, dated with its paper.
const companionEssays = paperPosts.filter((p) => p.essay).map((p) => ({
  ...p.essay,
  slug: `${p.slug}/essay`,
  sourceFile: `${p.slug}/essay.md`,
  paper: p.slug,
  date: p.date,
  isoDate: p.isoDate,
}));
const allEssays = [...companionEssays, ...essays];
// Resolve links to a Markdown source through its HTML reader when available.
const readers = new Map([["README.md", "about/"]]);
for (const { slug, checks } of [...collections, ...papers, ...essays]) {
  readers.set(`${slug}/README.md`, checks ? `${slug}/checks/` : `${slug}/`);
  if (checks) readers.set(`${slug}/paper.md`, `${slug}/`);
}
for (const { slug, sourceFile } of companionEssays)
  readers.set(sourceFile, `${slug}/`);
// Only copy tracked assets for listed papers, essays and collection indexes.
const dirs = [...papers, ...essays].map((p) => p.slug);
const indexes = collections.map((c) => `${c.slug}/README.md`);
const tracked = execFileSync("git", ["ls-files", "-z", "--", ...dirs, ...indexes], {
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

const posts = [
  ...allEssays.map(e => ({ ...e, kind: "Essay" })),
  ...paperPosts,
].sort((a, b) => b.isoDate.localeCompare(a.isoDate));
const categories = [
  { id: "essays", title: "Essays", kind: "Essay", description: "Long-form explanations and explorations." },
  { id: "papers", title: "Papers", kind: "Paper", description: "Research drafts, with proofs, examples, and source." },
  { id: "demos", title: "Demos", kind: "Demo", description: "Interactive examples and things to try." }
];
const postEntry = p => `<article class="post-entry"><div class="post-main"><h3><a href="${url(p.slug+"/")}">${escape(p.title)}</a></h3><p>${escape(p.description)}</p></div><time datetime="${p.isoDate}">${p.date.replace("December", "Dec")}</time></article>`;
await write("", shell({
  title: "Essays, papers & demos",
  description: "QueueShaped — a collection of essays, research drafts, and demos.",
  content: `<main id="main">
  <section class="blog-masthead"><h1>Writing</h1><p>Essays, research drafts, and demos.</p></section>
  <div id="library" class="blog-archive">
  ${categories.map(c => `<section id="${c.id}" class="writing-category" data-category="${c.kind}" aria-labelledby="${c.id}-title"><div class="section-heading"><div><h2 id="${c.id}-title">${c.title}</h2></div><span class="category-total">${posts.filter(p => p.kind === c.kind).length}</span></div>${posts.filter(p => p.kind === c.kind).map(postEntry).join("") || `<p class="category-empty">No ${c.title.toLowerCase()} published yet.</p>`}</section>`).join("")}
  </div><section class="home-disclosure">${disclosure}</section></main>`
}));
for (const collection of collections) {
  const sourceFile = `${collection.slug}/README.md`;
  await write(
    collection.slug,
    article({
      title: collection.title,
      dek: collection.description,
      eyebrow: "Collection",
      route: `${collection.slug}/`,
      source: await read(sourceFile),
      sourceFile,
    }),
  );
}
for (const p of papers) {
  const isFull = Boolean(p.checks);
  const sourceFile = `${p.slug}/${isFull ? "paper.md" : "README.md"}`;
  const collection = collections.find((c) => p.slug.startsWith(c.slug + "/"));
  const category = collection
    ? `<a href="${url(collection.slug + "/")}">${escape(collection.title)}</a>`
    : escape(p.category);
  const essayLink = p.essay
    ? `<a href="${url(p.slug + "/essay/")}">Read the essay →</a>`
    : "";
  await write(
    p.slug,
    article({
      title: p.title,
      dek: p.description,
      eyebrow: `Paper / ${category}`,
      route: `${p.slug}/`,
      source: await read(sourceFile),
      sourceFile,
      actions: `<a href="${url(p.slug + "/main.pdf")}">Original PDF ↗</a><a href="${url(p.slug + "/main.typ")}">Typst source ↗</a>${isFull ? `<a href="${url(p.slug + "/checks/")}">Proofs &amp; checks →</a>` : ""}${essayLink}`,
      extra: `<section class="result-box"><p class="section-label">${isFull ? "At a glance" : "Reading guide"} · ${p.date}</p>${math(p.equation)}<p>${p.takeaway}</p></section>${!isFull ? '<p class="edition-note">Below: the original companion notes and verification guide. The complete mathematical paper is available in the PDF above.</p>' : ""}`,
      next: `<nav class="next-reading" aria-label="More writing"><a href="${url("#library")}">← All writing</a></nav>`,
    }),
  );
}
for (const p of fullPapers) {
  const sourceFile = `${p.slug}/README.md`;
  const route = `${p.slug}/checks/`;
  const sourceLink = p.checks.linkSource
    ? `<a href="${repo}/tree/main/${p.slug}">Original source ↗</a>`
    : "";
  await write(
    route,
    article({
      title: p.checks.title,
      dek: p.checks.dek,
      eyebrow: `Companion notes / ${escape(p.checks.label)}`,
      route,
      source: await read(sourceFile),
      sourceFile,
      actions: `<a href="${url(p.slug + "/")}">Read the paper ←</a>${sourceLink}`,
    }),
  );
}
for (const essay of allEssays) {
  if (essay.interactive) {
    for (const ext of ["css", "js"]) {
      const file = `${essay.interactive}.${ext}`;
      await fs.copyFile(path.join(root, "site", file), path.join(out, "assets", file));
    }
  }
  const sourceFile = essay.sourceFile ?? `${essay.slug}/README.md`;
  const github = essay.paper ? `${repo}/blob/main/${sourceFile}` : `${repo}/tree/main/${essay.slug}`;
  const companion = essay.paper
    ? `<a href="${url(essay.paper + "/")}">Read the paper ↗</a>`
    : essay.companion
      ? `<a href="${url(essay.slug + "/" + essay.companion)}">${escape(essay.companionLabel)} ↗</a>`
      : "";
  // Keep the README collapsible on GitHub. Convert only its simple disclosure
  // blocks to the site's escaped Markdown containers without enabling raw HTML.
  const source = (await read(sourceFile))
    .replace(`*${essay.description.replace(/\.$/, "")}*`, "")
    .replace(/^<details>\n<summary>([^<>\n]+)<\/summary>\n([\s\S]*?)^<\/details>$/gm,
      "::: details $1\n$2:::");
  await write(
    essay.slug,
    article({
      title: essay.title,
      interactive: essay.interactive,
      dek: essay.description,
      eyebrow: essay.paper ? `Companion essay / ${essay.date}` : `Essay / ${escape(essay.topic)}`,
      route: `${essay.slug}/`,
      source,
      sourceFile,
      actions: `${companion}<a href="${github}">Original source ↗</a>`,
      next: `<nav class="next-reading" aria-label="More writing"><p>The text of this essay is <a href="${github}">on GitHub</a>.</p><a href="${url("#library")}">← All writing</a></nav>`,
    }),
  );
}
await write(
  "about",
  article({
    title: "About the blog",
    dek: "Repository notes, methods, formal coverage, and disclosure.",
    eyebrow: "Colophon / Read & verify",
    route: "about/",
    source: await read("README.md"),
    sourceFile: "README.md",
    extra:
      '<p class="edition-note">The repository overview below describes the current research drafts, not a fixed theme for the blog. Each post stands on its own. The research texts and companion files remain unchanged. Typeset in Source Serif 4, with locally hosted KaTeX mathematics. No analytics, tracking, or external font requests.</p>',
  }),
);
await fs.writeFile(
  path.join(out, "404.html"),
  shell({
    title: "Page not found",
    description: "Return to QueueShaped.",
    route: "404.html",
    content: `<main id="main" class="not-found"><p class="eyebrow">404 / Outside the domain</p><h1>This page is undefined.</h1><p>The blog is still here.</p><a class="primary-link" href="${url()}">Return to the contents →</a></main>`,
  }),
);
await fs.writeFile(path.join(out, ".nojekyll"), "");
const routes = ["", ...readers.values()];
await fs.writeFile(
  path.join(out, "sitemap.xml"),
  `<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">${routes.map((r) => `<url><loc>${origin}${url(r)}</loc></url>`).join("")}</urlset>`,
);
console.log(`Built ${routes.length} pages in _site with base ${base}`);
