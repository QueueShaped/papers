(() => {
  const heading = document.querySelector("h2#pick-a-seed");
  if (!heading) return;

  const panel = document.createElement("div");
  panel.className = "affine-fold";
  panel.innerHTML = `
    <label for="affine-seed">Seed</label>
    <input id="affine-seed" type="text" inputmode="numeric" value="0"
           aria-describedby="affine-hint" autocomplete="off" spellcheck="false">
    <p id="affine-hint">Use a decimal integer from 0 to 4294967295.
      JavaScript computes both results in your browser.</p>
    <div role="status" aria-atomic="true">
      <dl>
        <div><dt>1,000 discards + one draw</dt><dd id="affine-direct"></dd></div>
        <div><dt>One formula</dt><dd id="affine-formula"></dd></div>
      </dl>
      <p id="affine-status"></p>
    </div>`;
  const input = panel.querySelector("input");
  const results = panel.querySelector("dl");
  const direct = panel.querySelector("#affine-direct");
  const formula = panel.querySelector("#affine-formula");
  const status = panel.querySelector("#affine-status");

  function update() {
    const seed = Number(input.value);
    const valid = /^[0-9]+$/.test(input.value) && seed <= 4294967295;
    input.setAttribute("aria-invalid", String(!valid));
    results.hidden = !valid;
    if (!valid) {
      direct.textContent = formula.textContent = "";
      status.dataset.match = "false";
      status.textContent = "Enter a whole number from 0 to 4294967295 using digits only.";
      return;
    }

    // imul keeps the low 32 bits of each product. >>> 0 makes the sum unsigned.
    let x = seed;
    for (let i = 0; i < 1001; i++) x = (Math.imul(1664525, x) + 1013904223) >>> 0;
    const y = (3587844397n * BigInt(seed) + 3907123911n) % (1n << 32n);
    direct.textContent = x.toLocaleString("en-US");
    formula.textContent = y.toLocaleString("en-US");
    const match = BigInt(x) === y;
    status.dataset.match = String(match);
    status.textContent = match ? "The results match." : "The results differ.";
  }

  input.addEventListener("input", update);
  update();
  heading.after(panel);
})();
