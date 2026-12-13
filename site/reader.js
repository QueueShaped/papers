// Reading enhancements only: all text, navigation, and math work without JavaScript.
const progress = document.querySelector(".reading-progress");
function updateProgress() {
  const length = document.documentElement.scrollHeight - innerHeight;
  progress.style.width = `${length > 0 ? (100 * scrollY) / length : 0}%`;
}
addEventListener("scroll", updateProgress, { passive: true });
addEventListener("resize", updateProgress);
updateProgress();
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
