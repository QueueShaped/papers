# The QueueShaped blog

A small, static GitHub Pages site. The original research files are not rewritten: the build reads the repository Markdown, renders equations with KaTeX, and copies tracked research sources and PDFs into the published artifact.

## Local development

Requires Node.js 22 or newer.

```sh
npm ci
npm test
npm run preview
```

Open <http://127.0.0.1:4173/papers/>. Re-run `npm run build` after an edit; the preview server serves the generated output (it is not a watcher).

Optional desktop/mobile browser tests:

```sh
npx playwright install chromium
npm run test:browser
```

To use an existing test browser, set `TEST_BROWSER` to its executable path.

## Editing

- `site/papers.mjs`: post metadata and short reading guides.
- `site/style.css`: minimal typography, responsive layouts, and print styles.
- `site/build.mjs`: templates, Markdown rendering, source-link rewriting, asset copying.
- Original paper and essay Markdown stays in its existing research directories.

The first four paper pages display companion notes with links to the complete PDF drafts. The agreement paper and queue essay have complete HTML editions. Reading guides are editorial additions, not new research claims. The home page is an index split into Essays, Papers, and Demos, newest first within each category—not a prescribed reading sequence. The earlier connecting introduction is retained as an unpublished local draft and is not included in the site.

Links in original Markdown are resolved relative to the original file. The introduction uses relative site URLs. All local rendered links and HTML fragments are checked by `npm test`. Research assets must be tracked by Git to be published; this deliberately excludes uncommitted drafts and caches.

## Publishing

The workflow builds and checks pull requests. Pushes to `main` also deploy `_site` through the official GitHub Pages actions. In the repository's **Settings → Pages → Build and deployment**, select **GitHub Actions** (not branch-based Jekyll publishing).

The public URL is <https://queueshaped.github.io/papers/>. No custom domain or paid hosting is needed.

The default base path is `/papers`. For deployment at a domain root, `BASE_PATH=/ npm run build` builds root-relative links; the included preview and test commands intentionally target the production `/papers/` prefix. If moving to another owner or domain, update the canonical origin and repository URL in the build script as well.

## Design and privacy

The layout uses system sans-serif fonts; KaTeX is self-hosted. Mathematics includes accessible MathML and is rendered at build time; it works without JavaScript. The small reader script adds current-section highlighting and printing; an inline collapsible contents list works without JavaScript. No analytics, cookies, remote fonts, or client-side framework.

The original unreviewed-draft status, attribution, and limits of Lean coverage remain visible. Building the website does **not** validate the mathematical results.
