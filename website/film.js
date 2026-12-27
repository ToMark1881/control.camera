// The live photos of the site: the home page (site.js) and two articles (learn-film.js, learn-glow.js). The colour math is a port of the app's
// pipeline (PipelineKernels.ci.metal, CameraPipelineService.swift): the same film cubes, bloom, halation and grain.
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
// `zoom`: how many times the photo is enlarged, for a close-up of a bigger one. The glow grows with it.
async function renderer(img, canvas, zoom = 1) {
  const gl = canvas.getContext("webgl", { alpha: false, antialias: false });
  if (!gl) throw new Error("no WebGL");
  await img.decode();   // the photo first: on a slow network the films would compete with it
  const films = await filmsImg();
  const W = canvas.width = img.naturalWidth, H = canvas.height = img.naturalHeight, S = Math.min(W, H) / 1500 * zoom;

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
