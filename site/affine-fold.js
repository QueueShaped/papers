(() => {
  const heading = document.querySelector("h2#pick-a-seed");
  if (!heading) return;

  const panel = document.createElement("div");
  panel.className = "affine-fold";
  panel.innerHTML = `
    <label for="affine-seed">Seed</label>
    <input id="affine-seed" type="text" inputmode="numeric" value="1"
           aria-describedby="affine-hint" autocomplete="off" spellcheck="false">
    <p id="affine-hint">Enter a seed from 0 to 4,294,967,295 without commas.
      This example uses JavaScript to calculate both answers in your browser.</p>
    <div role="status" aria-atomic="true">
      <dl>
        <div><dt>1,001 steps</dt><dd id="affine-direct"></dd></div>
        <div><dt>One calculation</dt><dd id="affine-formula"></dd></div>
      </dl>
      <p id="affine-status"></p>
    </div>
    <details id="affine-shortcut">
      <summary>Show the shortcut for this seed</summary>
      <ol><li></li><li></li><li></li></ol>
    </details>`;
  const input = panel.querySelector("input");
  const results = panel.querySelector("dl");
  const direct = panel.querySelector("#affine-direct");
  const formula = panel.querySelector("#affine-formula");
  const status = panel.querySelector("#affine-status");
  const shortcut = panel.querySelector("details");
  const [multiply, add, wrap] = shortcut.querySelectorAll("li");
  const digits = n => n.toLocaleString("en-US");

  function update() {
    const seed = Number(input.value);
    const valid = /^[0-9]+$/.test(input.value) && seed <= 4294967295;
    input.setAttribute("aria-invalid", String(!valid));
    results.hidden = shortcut.hidden = !valid;
    if (!valid) {
      direct.textContent = formula.textContent = "";
      status.dataset.match = "false";
      status.textContent = "Enter a whole number from 0 to 4,294,967,295 using digits only.";
      return;
    }

    // imul keeps the low 32 bits of each product. >>> 0 makes the sum unsigned.
    let x = seed;
    for (let i = 0; i < 1001; i++) x = (Math.imul(1664525, x) + 1013904223) >>> 0;

    const a = 3587844397n, b = 3907123911n, size = 1n << 32n;
    const product = a * BigInt(seed);
    const total = product + b;
    const groups = total / size;
    const y = total % size;
    multiply.textContent = `Multiply ${digits(seed)} by ${digits(a)} to get ${digits(product)}.`;
    add.textContent = `Add ${digits(b)} to get ${digits(total)}.`;
    const removal = groups === 0n ? `No whole group of ${digits(size)} fits.`
      : groups === 1n ? `Remove one whole group of ${digits(size)}.`
      : `Remove ${digits(groups)} whole groups of ${digits(size)}.`;
    wrap.textContent = `${removal} The remainder is ${digits(y)}.`;

    direct.textContent = digits(x);
    formula.textContent = digits(y);
    const match = BigInt(x) === y;
    status.dataset.match = String(match);
    status.textContent = match ? "The results match." : "The results differ.";
  }

  input.addEventListener("input", update);
  update();
  heading.after(panel);
})();
