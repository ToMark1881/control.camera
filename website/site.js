// The live photos of the home page. The colour math is a port of the app's pipeline
// (PipelineKernels.ci.metal, CameraPipelineService.swift): the same film cubes, bloom, halation and grain.
// Shutter shake, defocus and white balance happen in the camera, not in that pipeline, so here they are imitated.
const $ = id => document.getElementById(id);
const REDUCE = matchMedia("(prefers-reduced-motion: reduce)").matches;
document.documentElement.classList.add("js");

// ---------- Renderer

const VERT = `attribute vec2 p; varying vec2 uv; void main() { uv = p * .5 + .5; gl_Position = vec4(p, 0., 1.); }`;
const HEAD = `precision highp float; varying vec2 uv;`;

// 25-tap Gaussian along one axis. Textures hold square roots, so the light is averaged linearly.
const BLUR = HEAD + `
uniform sampler2D t; uniform vec2 dir;
void main() {
  vec3 sum = vec3(0.); float w = 0.;
  for (int i = -12; i <= 12; i++) {
    float k = float(i) / 4., g = exp(-.5 * k * k);
    vec3 c = texture2D(t, uv + dir * k).rgb;
    sum += c * c * g; w += g;
  }
  gl_FragColor = vec4(sqrt(sum / w), 1.);
}`;

// Photo -> linear BT.2020 -> exposure -> contrast -> film cube. Shared by the highlights pass and the final one.
const GRADE = HEAD + `
uniform sampler2D photo, lut; uniform vec3 wb; uniform float ev, contrast, film, threshold;
vec3 rows(vec3 a, vec3 b, vec3 c, vec3 v) { return vec3(dot(a, v), dot(b, v), dot(c, v)); }
vec3 to2020(vec3 v) { return rows(vec3(.6274039, .329283, .04331307), vec3(.06909729, .9195404, .01136232), vec3(.01639144, .08801331, .8955953), v); }
vec3 to709(vec3 v) { return rows(vec3(1.6605, -.5876, -.0728), vec3(-.1246, 1.1329, -.0084), vec3(-.0182, -.1006, 1.1187), v); }
float luma(vec3 v) { return dot(v, vec3(.2627, .678, .0593)); }
vec3 lin(vec3 x) { return mix(x / 12.92, pow((max(x, 0.) + .055) / 1.055, vec3(2.4)), step(.04045, x)); }
vec3 appleLog(vec3 x) {
  vec3 toe = max(x + .05641088, 0.);
  return clamp(mix(47.28711 * toe * toe, .08550479 * log2(max(x + .00964052, 1e-6)) + .6933695, step(.01, x)), 0., 1.);
}
// img/films.webp: a row of 33 blue slices for each film
vec3 cube(vec3 c) {
  vec3 q = c * 32.; float b = min(floor(q.b), 31.), y = (film * 33. + .5 + q.g) / 198.;
  return mix(texture2D(lut, vec2((b * 33. + .5 + q.r) / 1089., y)).rgb,
             texture2D(lut, vec2((b * 33. + 33.5 + q.r) / 1089., y)).rgb, q.b - b);
}
vec3 grade() {
  vec3 c = to2020(lin(texture2D(photo, uv).rgb) * wb) * exp2(ev);
  float y = max(luma(c), 0.);
  c *= exp2(.65 * contrast * smoothstep(.18, .85, y) - .85 * contrast * (1. - smoothstep(.02, .3, y)));
  return film < 0. ? c : to2020(lin(cube(appleLog(c))));
}
vec3 lights(vec3 c) { return smoothstep(threshold, threshold + .2, luma(c)) * c; }
`;
const LIGHTS = GRADE + `void main() { gl_FragColor = vec4(sqrt(clamp(lights(grade()) / 4., 0., 1.)), 1.); }`;
const FINAL = GRADE + `
uniform sampler2D glow, halo; uniform float bloom, halation, grain, cell;
vec3 light(sampler2D t) { vec3 c = texture2D(t, uv).rgb; return c * c * 4.; }
void main() {
  vec3 c = grade(), hi = lights(c);
  if (bloom > 0.) c += bloom * light(glow);
  if (halation > 0.) c += halation * max(light(halo) - hi, 0.) * vec3(1., .16, .025);
  vec2 q = floor(gl_FragCoord.xy / cell);
  float n = fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.55) - .5;
  c += .15 * grain * n * sqrt(clamp(luma(c), 0., 1.) + .02);
  c = max(to709(c), 0.);
  gl_FragColor = vec4(mix(12.92 * c, 1.055 * pow(c, vec3(1. / 2.4)) - .055, step(.0031308, c)), 1.);
}`;

const NEUTRAL = { ev: 0, contrast: 0, wb: [1, 1, 1], film: -1, bloom: 0, threshold: .8, halation: 0, grain: 0, defocus: 0, shake: 0 };
let filmsOnce;
const filmsImg = () => filmsOnce ||= (async () => { const i = new Image(); i.src = "/img/films.webp"; await i.decode(); return i; })();

// Draws `img` on `canvas` with the given settings. Without WebGL the plain photo stays on screen.
async function renderer(img, canvas) {
  const gl = canvas.getContext("webgl", { alpha: false, antialias: false });
  if (!gl) throw new Error("no WebGL");
  await img.decode();   // the photo first: on a slow network the films would compete with it
  const films = await filmsImg();
  const W = canvas.width = img.naturalWidth, H = canvas.height = img.naturalHeight, S = Math.min(W, H) / 1500;

  const program = src => {
    const p = gl.createProgram();
    [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, src]].forEach(([type, code]) => {
      const s = gl.createShader(type);
      gl.shaderSource(s, code); gl.compileShader(s); gl.attachShader(p, s);
    });
    gl.bindAttribLocation(p, 0, "p");
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(p) || "shader");
    const at = {};
    return { p, at: n => at[n] ||= gl.getUniformLocation(p, n) };
  };
  const texture = (source, w, h) => {
    const t = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, t);
    [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]
      .forEach(([k, v]) => gl.texParameteri(gl.TEXTURE_2D, k, v));
    if (source) gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, source);
    else gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
    return t;
  };
  const target = (w, h) => {
    const t = texture(null, w, h), f = gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER, f);
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0);
    return { t, f, w, h };
  };

  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0);
  gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
  gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
  const lut = texture(films);
  gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
  const photo = texture(img);
  const blur = program(BLUR), lights = program(LIGHTS), final = program(FINAL);
  const q = [0, 1, 2, 3].map(() => target(W >> 2, H >> 2));
  let full;

  // Runs a program into `to` (null: the screen). An array of 1, 2 or 3 numbers is a uniform, anything else a texture.
  const pass = (pr, to, uniforms) => {
    gl.bindFramebuffer(gl.FRAMEBUFFER, to ? to.f : null);
    gl.viewport(0, 0, to ? to.w : W, to ? to.h : H);
    gl.useProgram(pr.p);
    let unit = 0;
    for (const [name, v] of Object.entries(uniforms)) {
      if (Array.isArray(v)) gl[`uniform${v.length}fv`](pr.at(name), v);
      else { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(gl.TEXTURE_2D, v); gl.uniform1i(pr.at(name), unit++); }
    }
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  };
  const gauss = (from, tmp, to, sx, sy) => {
    pass(blur, tmp, { t: from, dir: [sx / W, 0] });
    pass(blur, to, { t: tmp.t, dir: [0, sy / H] });
  };

  canvas.addEventListener("webglcontextlost", () => canvas.parentElement.classList.remove("live"));
  return settings => {
    const s = { ...NEUTRAL, ...settings };
    let src = photo;
    if (s.defocus || s.shake) {
      full ||= [target(W, H), target(W, H)];
      gauss(photo, full[0], full[1], Math.hypot(s.defocus, s.shake) * S, s.defocus * S);
      src = full[1].t;
    }
    const graded = { photo: src, lut, wb: s.wb, ev: [s.ev], contrast: [s.contrast], film: [s.film], threshold: [s.threshold] };
    if (s.bloom || s.halation) pass(lights, q[0], graded);
    if (s.bloom) gauss(q[0].t, q[1], q[2], 18 * S, 18 * S);
    if (s.halation) gauss(q[0].t, q[1], q[3], 30 * S, 30 * S);
    pass(final, null, { ...graded, glow: q[2].t, halo: q[3].t, bloom: [s.bloom], halation: [s.halation], grain: [s.grain], cell: [Math.max(S, 1)] });
    canvas.parentElement.classList.add("live");
  };
}

// Calls fn once, when el gets within `margin` of the screen.
const near = (el, fn, opts = { rootMargin: "600px" }) => new IntersectionObserver((es, o) => {
  if (es.some(e => e.isIntersecting)) { o.disconnect(); fn(); }
}, opts).observe(el);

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

// Noise, halation and bloom of each film are the app's built-in presets (CameraPreset.films).
const FILMS = [
  { name: "Original", film: -1 },
  { name: "Portrait 400", film: 0, grain: .2, halation: .1 },
  { name: "Golden 200", film: 1, grain: .2, halation: .1 },
  { name: "Max 400", film: 2, grain: .3, halation: .1 },
  { name: "Vivid 100", film: 3, grain: .1 },
  { name: "Tungsten 800", film: 4, grain: .4, halation: .6, bloom: .2 },
  { name: "Verde 400", film: 5, grain: .3, halation: .1 },
];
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
