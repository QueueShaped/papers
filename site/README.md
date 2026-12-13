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
- `site/build.mjs`: templates, source-link rewriting, asset copying.
- `site/markdown.mjs`: shared safe Markdown, math, and collapsible-block renderer.
- Original paper and essay Markdown stays in its existing research directories.

The first four paper pages display companion notes with links to the complete PDF drafts. The agreement paper and queue essay have complete HTML editions. Reading guides are editorial additions, not new research claims. The home page is an index split into Essays, Papers, and Demos, newest first within each category—not a prescribed reading sequence. The earlier connecting introduction is retained as an unpublished local draft and is not included in the site.

Links in original Markdown are resolved relative to the original file. The introduction uses relative site URLs. All local rendered links and HTML fragments are checked by `npm test`. Research assets must be tracked by Git to be published; this deliberately excludes uncommitted drafts and caches.

## Collapsible explanations

Use a `details` container for optional derivations or technical background:

````markdown
::: details Why does this identity hold?
The body supports **Markdown**, lists, links, code, and inline math $a+b$.

$$
a^2 + 2ab + b^2 = (a+b)^2
$$
:::
````

The summary is required and rendered as escaped **plain text**, not inline Markdown or math. Raw HTML remains disabled everywhere. Each block starts closed and uses native `<details>` / `<summary>` controls: click, Enter, and Space work without JavaScript. Keep essential context outside folds and use descriptive question summaries.

For nested blocks, use more colons on the outer fence than on the inner one:

`````markdown
:::: details Why does the proof work?
An outline of the argument.

::: details What happens in the boundary case?
The more detailed calculation.
:::

The outer explanation continues here.
::::
`````

Always close each block. As with the container plugin's standard syntax, an unclosed block runs to the end of its parent or document. A bare colon fence can close the container even inside a code example, so choose an outer fence longer than **any literal colon fence inside**, including code (for example `::::` around code containing `:::`).

Headings inside folds keep their normal IDs and table-of-contents links. The reader script opens all ancestor folds when following a fragment link, including on initial load. Without JavaScript, toggle folds manually if the browser does not reveal a fragment target itself. Printing with JavaScript opens every fold and restores the previous states afterward; print CSS also reveals closed content in browsers supporting `::details-content`. With JavaScript disabled in older browsers, open folds before printing.

## Publishing

The workflow builds and checks pull requests. Pushes to `main` also deploy `_site` through the official GitHub Pages actions. In the repository's **Settings → Pages → Build and deployment**, select **GitHub Actions** (not branch-based Jekyll publishing).

The public URL is <https://queueshaped.github.io/papers/>. No custom domain or paid hosting is needed.

The default base path is `/papers`. For deployment at a domain root, `BASE_PATH=/ npm run build` builds root-relative links; the included preview and test commands intentionally target the production `/papers/` prefix. If moving to another owner or domain, update the canonical origin and repository URL in the build script as well.

## Design and privacy

The layout uses system sans-serif fonts; KaTeX is self-hosted. Mathematics includes accessible MathML and is rendered at build time; it works without JavaScript. The small reader script adds current-section highlighting and printing; an inline collapsible contents list works without JavaScript. No analytics, cookies, remote fonts, or client-side framework.

The original unreviewed-draft status, attribution, and limits of Lean coverage remain visible. Building the website does **not** validate the mathematical results.
