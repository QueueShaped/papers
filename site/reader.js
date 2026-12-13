// Reading enhancements only: all text, navigation, and math work without JavaScript.
document
  .querySelector(".print-button")
  ?.addEventListener("click", () => print());
const contents = document.querySelector(".contents details");
if (contents && matchMedia("(max-width: 720px)").matches) contents.open = false;
const links = [...document.querySelectorAll(".contents nav a")];
if ("IntersectionObserver" in window) {
  const observer = new IntersectionObserver(
    (entries) => {
      const entry = entries.find((e) => e.isIntersecting);
      if (!entry) return;
      links.forEach((link) => {
        if (link.hash.slice(1) === entry.target.id)
          link.setAttribute("aria-current", "location");
        else link.removeAttribute("aria-current");
      });
    },
    { rootMargin: "0px 0px -65% 0px" },
  );
  document.querySelectorAll(".prose h2").forEach((h) => observer.observe(h));
}

// Reveal deep links, including headings nested inside several closed folds.
function revealHash() {
  let id;
  try {
    id = decodeURIComponent(location.hash.slice(1));
  } catch {
    return; // A malformed URL fragment must not disable the reader enhancements.
  }
  const target = document.getElementById(id);
  if (!target) return;
  let revealed = false;
  for (let node = target.parentElement; node; node = node.parentElement) {
    if (node.matches("details.markdown-details") && !node.open) {
      node.open = true;
      revealed = true;
    }
  }
  if (revealed) target.scrollIntoView();
}
revealHash();
window.addEventListener("hashchange", revealHash);
// A reader may collapse a fold and then follow the same fragment again.
document.addEventListener("click", (event) => {
  const link = event.target.closest?.("a[href]");
  if (!link || event.defaultPrevented || event.button !== 0 ||
      event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
  const target = new URL(link.href, location.href);
  if (target.origin === location.origin && target.pathname === location.pathname &&
      target.search === location.search && target.hash === location.hash) revealHash();
});

// Print the complete argument, then restore each reader's open/closed choices.
let printState;
window.addEventListener("beforeprint", () => {
  if (printState) return;
  printState = [...document.querySelectorAll("details.markdown-details")]
    .map((details) => [details, details.open]);
  for (const [details] of printState) details.open = true;
});
window.addEventListener("afterprint", () => {
  for (const [details, open] of printState ?? []) details.open = open;
  printState = undefined;
});
