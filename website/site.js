// The home page: dials, prints and glow. The photos are drawn by film.js, which loads first.

// ---------- Dials

const range = (a, b) => Array.from({ length: b - a + 1 }, (_, i) => a + i);
const DIALS = {
  shutter: { title: "Shutter Speed", v: ["1/1000", "1/500", "1/250", "1/125", "1/60", "1/30", "1/15", "1/8"], n: 4 },
  iso: { title: "ISO", v: ["100", "200", "400", "800", "1600", "3200"], n: 3 },
  focus: { title: "Focus", v: range(0, 10).map(i => (i / 10).toFixed(1)), n: 8 },
  ev: { title: "EV", v: range(-10, 10), n: 10 },
  wb: { title: "WB Temp", v: range(0, 12).map(i => 3200 + i * 400), n: 6 },
  contrast: { title: "Contrast", v: range(-10, 10), n: 10 },
  bloom: { title: "Bloom", v: range(0, 10), n: 0 },
  level: { title: "Bloom Level", v: range(0, 10), n: 2 },
  halation: { title: "Halation", v: range(0, 10), n: 0 },
};

// Dial positions -> renderer settings. EV, bloom, its level and halation scale like Recipe.setLevel in the app.
function settings(at) {
  const off = k => (at[k] ?? DIALS[k].n) - DIALS[k].n, warm = off("wb") / 6;
  return {
    ev: off("shutter") + off("iso") + off("ev") / 5,
    grain: Math.max(0, off("iso")) * .45,
    shake: Math.max(0, off("shutter")) * 9,
    defocus: Math.abs(off("focus")) * 3,
    contrast: off("contrast") / 10,
    wb: [2 ** (warm * .5), 1, 2 ** (-warm * .7)],
    bloom: off("bloom") / 10,
    threshold: (10 - (at.level ?? 2)) / 10,
    halation: off("halation") / 10,
  };
}

// Dials for `keys` inside `box`; `at` holds their positions, `changed` runs after each move.
function dials(box, keys, at, changed) {
  box.replaceChildren();
  const sync = keys.map(k => {
    const d = DIALS[k], el = document.createElement("label");
    el.className = "dial";
    el.innerHTML = `<b>${d.title}</b><span></span><input type="range" min="0" max="${d.v.length - 1}">`;
    const input = el.querySelector("input"), out = el.querySelector("span");
    const show = () => {
      input.value = at[k];
      input.setAttribute("aria-valuetext", out.textContent = d.v[at[k]]);
      el.style.setProperty("--shift", (d.n - at[k]) * 8 + "px");
      el.classList.toggle("set", at[k] !== d.n);
    };
    const move = i => {
      i = Math.min(d.v.length - 1, Math.max(0, i));
      if (i !== at[k]) { at[k] = i; show(); changed(); }
    };
    input.addEventListener("input", () => { at[k] = +input.value; show(); changed(); });
    // Up is more, like a wheel under the thumb. The whole range takes about 170 px.
    let from;
    const step = Math.max(9, 170 / d.v.length);
    el.addEventListener("pointerdown", e => { from = { y: e.clientY, i: at[k] }; el.setPointerCapture(e.pointerId); });
    el.addEventListener("pointermove", e => { if (from) move(from.i + Math.round((from.y - e.clientY) / step)); });
    ["pointerup", "pointercancel"].forEach(n => el.addEventListener(n, () => from = null));
    box.append(el);
    show();
    return show;
  });
  return () => sync.forEach(f => f());
}

// A photo with dials. Returns { at, draw, sync }.
async function finder(name, keys, at) {
  const draw = await renderer($(name + "Img"), $(name + "Cv"));
  const f = { at, before: false, queued: false };
  f.draw = () => {
    if (f.queued) return;
    f.queued = true;
    requestAnimationFrame(() => { f.queued = false; draw(f.before ? {} : settings(at)); });
  };
  f.pin = keys => { f.sync = dials($(name + "Dials"), keys, at, () => f.touched = f.draw() || true); };
  f.pin(keys);
  f.draw();
  return f;
}
const start = keys => Object.fromEntries(keys.map(k => [k, DIALS[k].n]));

// ---------- Hero: the board

(async () => {
  const keys = Object.keys(DIALS), chips = $("chips");
  let pinned = ["shutter", "iso", "focus"];
  chips.innerHTML = keys.map(k => `<button type="button" data-k="${k}" aria-pressed="${pinned.includes(k)}">${DIALS[k].title}</button>`).join("");
  const f = await finder("hero", pinned, start(keys));
  chips.addEventListener("click", e => {
    const b = e.target.closest("button");
    if (!b) return;
    const k = b.dataset.k, on = !pinned.includes(k);
    pinned = keys.filter(x => x === k ? on : pinned.includes(x));
    b.setAttribute("aria-pressed", on);
    f.pin(pinned);
  });
  $("heroReset").addEventListener("click", () => { Object.assign(f.at, start(keys)); f.sync(); f.draw(); });
})().catch(noLive);

// ---------- Film: pick a look, press the shutter, a print lands on the desk

const SPOTS = [[2, 3, -5], [38, 24, 4], [4, 48, 3], [28, 1, 6], [36, 56, -4], [14, 34, -8]];

$("films").innerHTML = FILMS.map(f => `<button type="button">${f.name}</button>`).join("");
near($("film"), () => (async () => {
  const cv = $("filmCv"), draw = await renderer($("filmImg"), cv), box = $("films"), desk = $("prints");
  let film = 2, count = 0, top = 1;
  const show = i => {
    film = i;
    draw(FILMS[i]);
    [...box.children].forEach((b, j) => b.setAttribute("aria-pressed", j === i));
  };
  // Copies the frame that was drawn a moment ago: call it in the same task as draw()
  const print = () => {
    const [x, y, r] = SPOTS[count++ % SPOTS.length], el = document.createElement("figure"), small = document.createElement("canvas");
    small.width = 480; small.height = 640;
    small.getContext("2d").drawImage(cv, 0, 0, 480, 640);
    small.setAttribute("role", "img");
    small.setAttribute("aria-label", "Print of the lake, " + FILMS[film].name);
    el.className = "print";
    el.append(small, Object.assign(document.createElement("figcaption"), { textContent: FILMS[film].name }));
    [["--x", x + "%"], ["--y", y + "%"], ["--r", r + "deg"]].forEach(([k, v]) => el.style.setProperty(k, v));
    el.style.zIndex = top++;
    let from;
    el.addEventListener("pointerdown", e => { from = [e.clientX - el.offsetLeft, e.clientY - el.offsetTop]; el.setPointerCapture(e.pointerId); el.style.zIndex = top++; });
    el.addEventListener("pointermove", e => { if (from) { el.style.setProperty("--x", e.clientX - from[0] + "px"); el.style.setProperty("--y", e.clientY - from[1] + "px"); } });
    ["pointerup", "pointercancel"].forEach(n => el.addEventListener(n, () => from = null));
    desk.append(el);
    if (desk.children.length > 6) desk.firstElementChild.remove();
  };

  box.addEventListener("click", e => { const i = [...box.children].indexOf(e.target.closest("button")); if (i >= 0) show(i); });
  $("shutter").addEventListener("click", () => {
    show(film);
    print();
    $("blink").classList.add("on");
    setTimeout(() => $("blink").classList.remove("on"), 130);
  });
  [1, 5, 6].forEach(i => { show(i); print(); });
  show(2);
})().catch(noLive));

// ---------- Glow: bloom and halation

near($("glow"), () => (async () => {
  const keys = ["bloom", "level", "halation"], look = { bloom: 6, level: 5, halation: 8 };
  const f = await finder("glow", keys, start(keys)), hold = $("glowBefore");
  const before = on => { f.before = on; f.draw(); };
  hold.addEventListener("pointerdown", () => before(true));
  ["pointerup", "pointerleave", "pointercancel", "blur"].forEach(n => hold.addEventListener(n, () => before(false)));
  hold.addEventListener("keydown", e => { if (e.key === " " || e.key === "Enter") before(true); });
  hold.addEventListener("keyup", () => before(false));

  // The dials turn by themselves the first time, so it is clear what they do. A touch stops them.
  near($("glowCv"), () => {
    const t0 = performance.now(), from = { ...f.at };
    const step = t => {
      if (f.touched) return;
      const p = REDUCE ? 1 : Math.min(1, Math.max(0, (t - t0 - 300) / 1600)), e = 1 - (1 - p) ** 3;
      keys.forEach(k => f.at[k] = Math.round(from[k] + (look[k] - from[k]) * e));
      f.sync(); f.draw();
      if (p < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }, { threshold: .4 });
})().catch(noLive));

// No WebGL: the plain photos stay, and the controls that would do nothing go away
function noLive(e) {
  console.warn("Live photos are off:", e);
  document.querySelectorAll(".label, .label ~ .hint, .finder figcaption, .shutter").forEach(el => el.hidden = true);
}

document.querySelectorAll(".fx-glow, .ai").forEach(el => near(el, () => el.classList.add("in"), { threshold: .5 }));
