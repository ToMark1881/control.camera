// /learn/film-grain-vs-digital-noise/: noise as photons counted per pixel, grain as clumps of dye, and a print made of black specks.
(() => {
  if (!window.OffscreenCanvas) return;   // Safari before 16.4 keeps the still photo
  const $ = id => document.getElementById(id), img = $("grainImg");
  const ISO = [100, 200, 400, 800, 1600, 3200], FULL = 500;   // photons that a white pixel catches at ISO 100, far fewer than on a real sensor, so that the noise shows
  // The same draws every time, so the picture changes only when a setting does
  const random = seed => () => {
    seed = seed + 0x6D2B79F5 | 0;
    let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
  const normal = rnd => Math.sqrt(-2 * Math.log(1 - rnd())) * Math.cos(2 * Math.PI * rnd());
  const photons = (mean, rnd) => {
    if (mean > 30) return Math.max(0, Math.round(mean + Math.sqrt(mean) * normal(rnd)));
    let n = -1;
    for (let p = 1, end = Math.exp(-mean); p > end; n++) p *= rnd();
    return n;
  };
  const toLight = v => (v /= 255) <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4;
  const toByte = v => 255 * (v <= .0031308 ? 12.92 * v : 1.055 * Math.min(v, 1) ** (1 / 2.4) - .055);

  // Even noise, blurred into clumps by the browser: mean 0, spread 1
  const clumps = (w, h, size, seed) => {
    const a = new OffscreenCanvas(w, h).getContext("2d"), b = new OffscreenCanvas(w, h).getContext("2d", { willReadFrequently: true });
    const px = a.createImageData(w, h), rnd = random(seed);
    for (let i = 0; i < px.data.length; i += 4) { px.data[i] = 256 * rnd(); px.data[i + 3] = 255; }
    a.putImageData(px, 0, 0);
    // A small canvas drawn large: soft spots of the size we need
    b.imageSmoothingQuality = "high";
    b.drawImage(a.canvas, 0, 0, w / size, h / size, 0, 0, w, h);
    const d = b.getImageData(0, 0, w, h).data, out = new Float32Array(w * h);
    let sum = 0, sq = 0;
    for (let i = 0; i < out.length; i++) { const v = out[i] = d[i * 4]; sum += v; sq += v * v; }
    const mean = sum / out.length, dev = Math.sqrt(sq / out.length - mean * mean);
    return out.map(v => (v - mean) / dev);
  };

  const start = () => {
    const w = img.naturalWidth, h = img.naturalHeight, cv = $("grainCv"), ctx = cv.getContext("2d");
    cv.width = w; cv.height = h;
    ctx.drawImage(img, 0, 0);
    const px = ctx.getImageData(0, 0, w, h).data, out = ctx.createImageData(w, h), iso = $("grainIso"), modes = [...$("grainModes").children];
    let mode = "sensor";

    // A pixel here is 2 x 2 on the canvas, so that it can be seen
    const sensor = step => {
      const rnd = random(7), full = FULL / 2 ** step;
      for (let y = 0; y < h; y += 2) for (let x = 0; x < w; x += 2) for (let c = 0; c < 3; c++) {
        const v = toByte(photons(toLight(px[(y * w + x) * 4 + c]) * full, rnd) / full);
        for (const p of [y * w + x, y * w + x + 1, (y + 1) * w + x, (y + 1) * w + x + 1]) out.data[p * 4 + c] = v;
      }
    };
    const film = step => {
      const size = 1.3 * 1.2 ** step, all = clumps(w, h, size, 1), own = [2, 3, 4].map(s => clumps(w, h, size, s)), k = 4 * 1.3 ** step;
      for (let i = 0; i < w * h; i++) for (let c = 0; c < 3; c++) {
        const v = px[i * 4 + c], d = v / 255;
        out.data[i * 4 + c] = v + k * 2 * Math.sqrt(d * (1 - d)) * (.97 * all[i] + .2 * own[c][i]);   // most in the middle tones
      }
    };
    const draw = () => {
      const step = +iso.value;
      for (let i = 3; i < out.data.length; i += 4) out.data[i] = 255;
      (mode === "film" ? film : sensor)(step);
      ctx.putImageData(out, 0, 0);
      $("grainIsoOut").textContent = ISO[step];
      iso.setAttribute("aria-valuetext", "ISO " + ISO[step]);
      $("grainSays").textContent = mode === "film"
        ? (step < 2 ? "Slow film: fine grain." : step < 4 ? "Faster film: bigger crystals, so the clumps are bigger." : "Very fast film: rough grain, but still even in color.")
        : (step < 2 ? "Plenty of light: the noise is hard to see." : `The sensor gets 1/${2 ** step} of the light. ${step < 4 ? "Speckles appear in the dark parts first." : "Colored speckles cover the shadows."}`);
    };
    let frame;
    const show = () => { cancelAnimationFrame(frame); frame = requestAnimationFrame(draw); };
    modes.forEach(b => b.addEventListener("click", () => {
      mode = b.value;
      modes.forEach(m => m.setAttribute("aria-pressed", m === b));
      show();
    }));
    iso.addEventListener("input", show);
    modes[0].click();
    cv.parentElement.classList.add("live");
    $("grainUi").hidden = false;
    setTimeout(() => print(px, w, h), 200);
  };

  const print = (px, w, h) => {
    // The print: every point is black or white, and the photo decides how often it is black
    const K = 3, W = w * K, H = h * K, sheet = new OffscreenCanvas(W, H), sc = sheet.getContext("2d"), dots = sc.createImageData(W, H), field = clumps(W, H, 1.6, 5);
    const sorted = field.filter((_, i) => i % 97 === 0).sort(), cut = Array.from({ length: 256 }, (_, v) => sorted[Math.min(sorted.length - 1, Math.floor((1 - Math.min(1, v / 210) ** .75) * sorted.length))]);
    for (let y = 0, i = 0; y < H; y++) for (let x = 0; x < W; x++, i++) {
      const p = (Math.floor(y / K) * w + Math.floor(x / K)) * 4, tone = Math.round(.299 * px[p] + .587 * px[p + 1] + .114 * px[p + 2]);
      dots.data[i * 4] = dots.data[i * 4 + 1] = dots.data[i * 4 + 2] = field[i] < cut[tone] ? 16 : 236;
      dots.data[i * 4 + 3] = 255;
    }
    sc.putImageData(dots, 0, 0);
    // Halves of halves: each is an exact average, like the eye from further away
    const sheets = [sheet];
    for (let n = 1; n < 4; n++) {
      const c = new OffscreenCanvas(W >> n, H >> n);
      c.getContext("2d").drawImage(sheets[n - 1], 0, 0, W >> n, H >> n);
      sheets.push(c);
    }
    const pv = $("printCv"), pc = pv.getContext("2d"), near = $("printNear");
    pv.width = w; pv.height = h;
    const zoom = () => {
      // Below 1 the whole print moves away, above 1 we come closer to the backpack
      const z = .4 * 30 ** (near.value / 100), [fx, fy] = z > 1 ? [.2, .3] : [.5, .5];
      pc.fillStyle = "#111";
      pc.fillRect(0, 0, w, h);
      pc.imageSmoothingQuality = "high";
      pc.drawImage(sheets[Math.max(0, Math.min(3, Math.floor(Math.log2(K / z))))], w * fx * (1 - z), h * fy * (1 - z), w * z, h * z);
      $("printNearOut").textContent = z.toFixed(z < 3 ? 1 : 0) + "×";
      near.setAttribute("aria-valuetext", $("printNearOut").textContent);
    };
    near.addEventListener("input", () => requestAnimationFrame(zoom));
    zoom();
    $("print").hidden = false;
  };
  // Heavy for an old phone, so the work starts only when the reader is near the photo
  new IntersectionObserver((seen, watch) => {
    if (!seen[0].isIntersecting) return;
    watch.disconnect();
    if (img.complete && img.naturalWidth) start(); else img.addEventListener("load", start, { once: true });
  }, { rootMargin: "600px" }).observe(img);
})();
