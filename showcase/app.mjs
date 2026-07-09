// vellum browser showcase — pure web standards, zero dependencies.
//
// The only "magic" here is the import below: `dist/vellum.mjs` is the literal
// output of the Coalton→JS emitter (proposal 0001/0003). Everything else on this
// page is hand-written DOM. To prove there is no sleight of hand, we also FETCH
// the source and the emitted module as text and render them — what you read is
// exactly what runs.

import * as V from "../dist/vellum.mjs";

const $ = (id) => document.getElementById(id);

// --- Panel 1: show the true source + the true emitted module -----------------

const escape = (s) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

// Light, honest syntax coloring for the Coalton source: comments, a few keywords.
function paintCoalton(text) {
  return escape(text)
    .replace(/(;;[^\n]*)/g, '<span class="cmt">$1</span>')
    .replace(/\b(package|import|declare|define|fn)\b/g, '<span class="kw">$1</span>');
}

async function loadText(url) {
  const res = await fetch(url, { cache: "no-store" });
  if (!res.ok) throw new Error(`${url} → ${res.status}`);
  return res.text();
}

(async () => {
  try {
    const [src, emitted] = await Promise.all([
      loadText("../dist/showcase.coal"),
      loadText("../dist/vellum.mjs"),
    ]);
    $("src").innerHTML = paintCoalton(src.trimEnd());
    // Drop the generated banner comment for a cleaner read; keep the code.
    $("emitted").textContent = emitted.replace(/^\/\/[^\n]*\n/gm, "").trim();
  } catch (e) {
    $("emitted").textContent = "Could not load emitted module — run `make showcase` first.\n" + e;
  }
})();

// --- Panel 2: the calculator, backed by compiled Coalton ---------------------

const OPS = {
  add: { fn: V.add, sym: "+", name: "add" },
  sub: { fn: V.sub, sym: "−", name: "sub" },
  mul: { fn: V.mul, sym: "×", name: "mul" },
};
let op = "mul";

const xEl = $("x");
const yEl = $("y");
const outEl = $("out");
const callEl = $("callexpr");

// Coalton Integer -> BigInt. Parse strictly; empty/garbage is a typed error here
// just as it would be a type error in Coalton.
function parseInt_(el) {
  const raw = el.value.trim();
  const ok = /^-?\d+$/.test(raw);
  el.classList.toggle("bad", !ok && raw !== "");
  if (!ok) return null;
  return BigInt(raw);
}

function compute() {
  const { fn, name } = OPS[op];
  const x = parseInt_(xEl);
  const y = parseInt_(yEl);
  callEl.textContent = `${name}(${xEl.value.trim() || "?"}n)(${yEl.value.trim() || "?"}n)`;
  if (x === null || y === null) {
    outEl.textContent = "needs two integers";
    outEl.classList.add("err");
    return;
  }
  // Curried application — exactly how the emitted `(x) => (y) => …` is called.
  const result = fn(x)(y);
  outEl.textContent = result.toString();
  outEl.classList.remove("err");
}

for (const btn of document.querySelectorAll(".ops button")) {
  btn.addEventListener("click", () => {
    op = btn.dataset.op;
    for (const b of document.querySelectorAll(".ops button"))
      b.setAttribute("aria-pressed", String(b === btn));
    compute();
  });
}
xEl.addEventListener("input", compute);
yEl.addEventListener("input", compute);
compute();

// --- Panel 3: the differential invariant, computed live ----------------------

// The build gate captures the SBCL(Coalton) side; here we compute the V8 side
// with the very module imported above and show they agree.
const SBCL_ADD2_40 = "42"; // captured from `make diff-test` (0001 gate)
const v8 = V.add2(40n).toString();
$("sbcl-val").textContent = SBCL_ADD2_40;
$("v8-val").textContent = v8;
$("diffbadge").textContent =
  v8 === SBCL_ADD2_40 ? "SBCL ≡ V8 — exact match" : "MISMATCH";
