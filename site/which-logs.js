// The Markdown tables and the worked example remain usable without JavaScript.
// Each two-bit mask says which of Accepted (1) and Taken (2) a side records.
const choices = ["Neither", "Accepted", "Taken", "Both"];
const covered = (outside, queue) => (outside | queue) === 3;

function tryReplies(table) {
  const quote = table.previousElementSibling;
  const first = table.nextElementSibling;
  const second = first?.nextElementSibling;
  if (!quote?.matches("blockquote") || !first?.matches("p") || !second?.matches("p")) return;

  const panel = document.createElement("div");
  panel.className = "replies";
  const fieldset = document.createElement("fieldset");
  const legend = document.createElement("legend");
  legend.textContent = "What will the queue team log?";
  const options = document.createElement("div");
  options.className = "choices";
  fieldset.append(legend, options);

  const explanation = document.createElement("div");
  explanation.className = "explanation";
  explanation.setAttribute("role", "status");
  const explanations = [
    ["My shortcut rejects both rows. This time it’s right. In the first row nobody records Taken. In the second nobody records Accepted."],
    ["My shortcut still rejects both rows. This time it’s wrong about the second. In the first row both the producer and the queue record Accepted, and nobody records Taken.",
     "The second row passes. The queue records Accepted and the worker records Taken."],
    null, // Reuse the original two paragraphs for the essay’s Taken-only example.
    ["My shortcut approves both rows, correctly. The queue records both events, so the producer and worker could turn off both their logs."],
  ];

  function show(queue) {
    for (const outside of [1, 2]) {
      const cell = table.rows[outside].cells[3];
      const safe = covered(outside, queue);
      cell.textContent = safe ? "Yes" : "No";
      cell.dataset.safe = String(safe);
    }
    const paragraphs = explanations[queue]?.map(text => {
      const p = document.createElement("p");
      p.textContent = text;
      return p;
    });
    explanation.replaceChildren(...(paragraphs ?? [first, second]));
  }

  for (const [value, name] of choices.entries()) {
    const label = document.createElement("label");
    const input = document.createElement("input");
    input.type = "radio";
    input.name = "queue-reply";
    input.value = String(value);
    input.checked = value === 2;
    input.addEventListener("change", () => show(value));
    label.append(input, name);
    options.append(label);
  }

  quote.replaceWith(panel);
  const scroll = document.createElement("div");
  scroll.className = "scroll";
  scroll.append(table);
  panel.append(fieldset, scroll, explanation);
  show(2);
}

function tryPlans(table) {
  const hint = document.createElement("p");
  hint.className = "matrix-note";
  hint.textContent = "Pick a cell to try a logging configuration.";
  const matrix = document.createElement("div");
  matrix.className = "matrix";
  const verdict = document.createElement("div");
  verdict.setAttribute("role", "status");
  table.before(hint, matrix, verdict);
  matrix.append(table);
  table.rows[0].cells[0].textContent = "Outside ↓";

  function select(outside, queue) {
    const selected = `plan-${outside}-${queue}`;
    for (const button of table.querySelectorAll("button"))
      button.setAttribute("aria-pressed", String(button.id === selected));
    for (let i = 1; i <= 4; i++) {
      table.rows[0].cells[i].classList.toggle("picked", i === queue + 1);
      table.rows[i].cells[0].classList.toggle("picked", i === outside + 1);
    }

    const title = document.createElement("strong");
    const ok = covered(outside, queue);
    verdict.className = ok ? "verdict" : "verdict no";
    title.textContent = ok ? "Yes. We can always tell." : "No. Two runs can look the same.";
    let why;
    if (ok) {
      const who = (bit, role) => {
        if (!(outside & bit)) return "the queue";
        return queue & bit ? role + " and the queue" : role;
      };
      why = `Acceptance is recorded by ${who(1, "the producer")}. The handoff is recorded by ${who(2, "the worker")}.`;
    } else if ((outside | queue) === 0) {
      title.textContent = "No. All three runs look the same.";
      why = "We turned off every log. We have no evidence about this job.";
    } else if ((outside | queue) === 1) {
      why = "If the queue accepted the job, we can’t tell whether it was lost or delivered. Nobody logs Taken.";
    } else {
      why = "If the worker never took the job, we can’t tell whether it was refused or lost. Nobody logs Accepted.";
    }
    verdict.replaceChildren(title, why);
  }

  for (const [a, outside] of choices.entries()) {
    for (const [b, queue] of choices.entries()) {
      const cell = table.rows[a + 1].cells[b + 1];
      const button = document.createElement("button");
      button.id = `plan-${a}-${b}`;
      button.type = "button";
      button.textContent = cell.textContent;
      button.dataset.safe = String(covered(a, b));
      button.setAttribute("aria-label", `${cell.textContent}. Outside logs: ${outside}. Queue logs: ${queue}.`);
      button.addEventListener("click", () => select(a, b));
      cell.replaceChildren(button);
    }
  }

  // reader.js opens the surrounding disclosure when arriving at a plan link.
  function followPlan() {
    const plan = location.hash.match(/^#plan-([0-3])-([0-3])$/);
    if (plan) select(Number(plan[1]), Number(plan[2]));
    return Boolean(plan);
  }
  if (!followPlan()) select(1, 1);
  window.addEventListener("hashchange", followPlan);
}

for (const table of document.querySelectorAll(".prose table")) {
  const header = table.rows[0].cells;
  if (header[2]?.textContent === "Saved bit" && table.rows.length === 3)
    tryReplies(table);
  if (header[0]?.textContent.startsWith("Outside") && table.rows.length === 5)
    tryPlans(table);
}
