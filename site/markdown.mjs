import MarkdownIt from "markdown-it";
import container from "markdown-it-container";
import texmath from "markdown-it-texmath";
import katex from "katex";

// Shared by the build and tests. Author HTML stays disabled, including in folds.
export function createMarkdown() {
  const md = new MarkdownIt({ html: false, typographer: true }).use(texmath, {
    engine: katex,
    delimiters: "dollars",
    katexOptions: { throwOnError: true, strict: "error" },
  });
  return md.use(container, "details", {
    validate: (info) => /^details\s+\S/.test(info.trim()),
    render(tokens, index) {
      const token = tokens[index];
      if (token.nesting === -1) return "</div></details>\n";
      // Plain text deliberately avoids nested interactive elements in summary.
      const title = token.info.trim().replace(/^details\s+/, "");
      return `<details class="markdown-details"><summary>${md.utils.escapeHtml(title)}</summary><div class="details-body">\n`;
    },
  });
}
