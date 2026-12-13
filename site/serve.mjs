import http from "node:http";
import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
const root = path.resolve(fileURLToPath(new URL("../_site/", import.meta.url)));
const types = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css",
  ".js": "text/javascript",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".pdf": "application/pdf",
  ".woff2": "font/woff2",
  ".woff": "font/woff",
  ".xml": "application/xml",
};
const server = http.createServer(async (req, res) => {
  try {
    const pathname = decodeURIComponent(
      new URL(req.url, "http://localhost").pathname,
    );
    if (pathname === "/" || pathname === "/papers") {
      res.writeHead(302, { Location: "/papers/" });
      res.end();
      return;
    }
    if (!pathname.startsWith("/papers/")) throw new Error("Not found");
    let file = path.resolve(root, pathname.slice("/papers/".length));
    if (file !== root && !file.startsWith(root + path.sep))
      throw new Error("Not found");
    if ((await fs.stat(file)).isDirectory())
      file = path.join(file, "index.html");
    const data = await fs.readFile(file);
    res.writeHead(200, {
      "Content-Type": types[path.extname(file)] ?? "text/plain; charset=utf-8",
    });
    res.end(data);
  } catch {
    res.writeHead(404, { "Content-Type": "text/html; charset=utf-8" });
    res.end(await fs.readFile(path.join(root, "404.html")));
  }
});
server.listen(4173, "127.0.0.1", () =>
  console.log("Notebook preview: http://127.0.0.1:4173/papers/"),
);
