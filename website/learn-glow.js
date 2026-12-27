// /learn/halation-vs-bloom/: a cut through film with light rays, and a photo with both glows. film.js draws the photo and loads first.

// ---------- Film from the side. Angles and the ring are real optics, the layer thickness is not to scale.
(() => {
  const X = 250, START = 119, BACK = 170, T = BACK - START, N = 1.48;   // where the light scatters, the back of the film, its refractive index
  const modes = {
    clear: { glow: r => ring(r), says: "The light bounces off the back at a slant and reaches the red layer from below. The photo gets a red ring." },
    dark: { glow: r => .02 * ring(r), says: "The dark back absorbs almost all the light. Only a very bright lamp still leaves a faint red glow." },
    mist: { glow: r => Math.exp(-r / 26), color: [1, .85, .62], says: "The filter spreads the light before it reaches the film. All three layers record it, so the glow keeps the color of the lamp." },
  };
  // Light that comes back to the film at distance r. Up to about 42 degrees most of it leaves through the back, after that all of it is reflected.
  const back = r => {
    const c = Math.cos(Math.atan(r / (2 * T))), s = N * Math.sqrt(1 - c * c);
    if (s >= 1) return c ** 4;
    const o = Math.sqrt(1 - s * s);
    return c ** 4 * (((N * c - o) / (N * c + o)) ** 2 + ((c - N * o) / (c + N * o)) ** 2) / 2;
  };
  const peak = back(2 * T * Math.tan(Math.asin(1 / N)) + .01), ring = r => back(r) / peak;

  const line = (x1, y1, x2, y2, o) => `<path d="M${x1} ${y1}L${x2.toFixed(1)} ${y2}" stroke-opacity="${o}"/>`;
  const dot = (x, y, fill) => `<circle cx="${x.toFixed(1)}" cy="${y}" r="3.5" fill="${fill}" stroke="none"/>`;
  const rays = mode => {
    if (mode === "mist") return [-62, -38, -20, -8, 8, 20, 38, 62].map(d =>
      line(X, 44, X + d, 74, .9) + line(X + d, 74, X + d, BACK, .5) + dot(X + d, 83, "#6f9dff") + dot(X + d, 101, "#5fd67f") + dot(X + d, 119, "#ff5a4a")).join("");
    return [-52, -48, -44, -27, -12, 12, 27, 44, 48, 52].map(a => {
      const d = T * Math.tan(a * Math.PI / 180), down = line(X, START, X + d, BACK, .9);
      if (mode === "dark") return down;
      return down + (Math.abs(a) > 42.5 ? line(X + d, BACK, X + 2 * d, START, .9) + dot(X + 2 * d, START, "#ff5a4a") : line(X + d, BACK, X + d * 1.6, 188, .35));
    }).join("");
  };

  const bright = $("filmBright"), chips = [...$("filmModes").children], stops = $("filmGlow").children;
  let mode = "clear";
  const show = () => {
    const v = +bright.value, B = 2 ** ((v - 5) * .6), m = modes[mode], color = m.color || [1, .05, .008];   // the green layer needs much more light than the red one
    [...stops].forEach((s, i) => {
      const e = m.glow(i / (stops.length - 1) * 150) * B;
      s.setAttribute("stop-color", `rgb(${color.map(k => { const l = 1 - Math.exp(-e * k); return Math.round(255 * (l > .0031308 ? 1.055 * l ** (1 / 2.4) - .055 : 12.92 * l)); })})`);
    });
    $("filmRays").innerHTML = rays(mode);
    $("filmBeam").setAttribute("d", mode === "mist" ? "M250 0V34" : "M250 0V119");
    $("filmBack").toggleAttribute("hidden", mode === "clear");
    $("filmMist").toggleAttribute("hidden", mode !== "mist");
    chips.forEach(b => b.setAttribute("aria-pressed", b.value === mode));
    $("filmBrightOut").textContent = v;
    const says = m.says + (mode === "clear" && v > 7 ? " The lamp is so bright that the green layer reacts too, and the glow turns orange." : "");
    if ($("filmSays").textContent !== says) $("filmSays").textContent = says;
  };
  chips.forEach(b => b.addEventListener("click", () => { mode = b.value; show(); }));
  bright.addEventListener("input", show);
  show();
  $("filmUi").hidden = false;
})();

// ---------- The photo
near($("glow"), () => (async () => {
  const draw = await renderer($("glowImg"), $("glowCv"), 3024 / 966);   // a 966 px piece of a photo 3024 px wide
  const inputs = [$("glowHalation"), $("glowBloom"), $("glowLevel")], chips = [...$("glowSets").children];
  const show = () => {
    const [halation, bloom, level] = inputs.map(el => { $(el.id + "Out").textContent = el.value; return el.value / 10; });
    draw({ halation, bloom, threshold: 1 - level });
  };
  const mark = i => chips.forEach((b, j) => b.setAttribute("aria-pressed", j === i));
  chips.forEach((b, i) => b.addEventListener("click", () => { b.value.split(" ").forEach((v, j) => inputs[j].value = v); mark(i); show(); }));
  inputs.forEach(el => el.addEventListener("input", () => { mark(-1); show(); }));
  chips[1].click();
  $("glowUi").hidden = false;
})().catch(e => console.warn("The live photo is off:", e)));   // no WebGL: the plain photo stays
