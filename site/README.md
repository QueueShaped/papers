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

The home page lists Essays, Papers, and Demos, newest first within each category. Reading guides are editorial additions. The earlier connecting introduction remains an unpublished local draft.

The first four paper pages display companion notes with links to the complete PDFs. Balanced agreement and affine loop optimization have full HTML editions. To add one, set `checks` in the paper metadata with a `label`, `title` and `dek` for the companion page. The build renders `paper.md` at `<slug>/` and `README.md` at `<slug>/checks/`. Set `checks.linkSource` to add a link to the original GitHub folder.

The `slug` gives the directory in Git and the path under `/papers/`. A collection such as `optimizations` has an entry in `collections` and a `README.md` that links to its papers. Add each finding in its own directory, use the full slug in `papers` (for example `optimizations/affine-fold`) and link to it from the collection README. Its paper appears on the home page and links back to the collection. Source links in Markdown are relative to the original file. The build directs links to Markdown editions to their HTML pages and preserves fragments.

A paper can also have a companion essay. Give it an `essay` entry with a `title` and `description`. The build renders `essay.md` at `<slug>/essay/` with links between the essay and paper. The home page lists the essay under Essays and the paper under Papers, both with the paper’s date. To add optional controls, set `essay.interactive` to the shared basename of a CSS and JavaScript file in `site/`. Keep the explanation readable without scripts.

The build copies only Git-tracked research assets, so stage new PDFs and companion files before running `npm test`. The tests check local links and HTML fragments.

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
