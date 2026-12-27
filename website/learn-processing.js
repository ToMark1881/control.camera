// /learn/turn-off-iphone-photo-processing/: what sharpening, HDR and noise removal do to a photo. A simulation on the CPU, not Apple's code.
(() => {
  const $ = id => document.getElementById(id), img = $("procImg"), cv = $("procCv");
  const inputs = { sharp: $("procSharp"), hdr: $("procHdr"), noise: $("procNoise") };

  // Mean of a (2r+1) x (2r+1) square, in two passes with a running sum
  const blur = (src, w, h, r) => {
    const pass = (a, n, m, step, jump) => {
      const out = new Float32Array(a.length);
      for (let j = 0; j < m; j++) {
        const at = i => a[j * jump + Math.min(n - 1, Math.max(0, i)) * step];
        let sum = 0;
        for (let i = -r; i <= r; i++) sum += at(i);
        for (let i = 0; i < n; i++) { out[j * jump + i * step] = sum / (2 * r + 1); sum += at(i + r + 1) - at(i - r); }
      }
      return out;
    };
    return pass(pass(src, w, h, 1, w), h, w, w, 1);
  };
  // Guided filter: smooths texture, keeps strong edges
  const smooth = (y, w, h, r, eps) => {
    const mean = blur(y, w, h, r), sq = blur(y.map(v => v * v), w, h, r);
    const a = sq.map((v, i) => { const d = v - mean[i] ** 2; return d / (d + eps); });
    const b = blur(mean.map((v, i) => v * (1 - a[i])), w, h, r), k = blur(a, w, h, r);
    return y.map((v, i) => k[i] * v + b[i]);
  };

  const cut = $("cutIn");   // the before and after photo, as in learn-film.js
  cut.addEventListener("input", () => $("cut").style.setProperty("--cut", cut.value + "%"));
  cut.hidden = false;

  const start = () => {
    const w = cv.width = img.naturalWidth, h = cv.height = img.naturalHeight, ctx = cv.getContext("2d");
    ctx.drawImage(img, 0, 0);
    const px = ctx.getImageData(0, 0, w, h).data, out = ctx.createImageData(w, h), y = new Float32Array(w * h);
    for (let i = 0; i < y.length; i++) y[i] = (.299 * px[i * 4] + .587 * px[i * 4 + 1] + .114 * px[i * 4 + 2]) / 255;
    const flat = smooth(y, w, h, 5, .012), light = smooth(y, w, h, 40, .03), soft = blur(y, w, h, 2), softFlat = blur(flat, w, h, 2);

    const draw = () => {
      const s = inputs.sharp.value / 10 * 2.2, d = inputs.hdr.value / 10 * .55, n = inputs.noise.value / 10;
      for (let i = 0; i < y.length; i++) {
        const v = y[i] + n * (flat[i] - y[i]), edge = v - soft[i] - n * (softFlat[i] - soft[i]);
        const l = Math.max(light[i], .02), gain = Math.min(3, (l + d * (.5 - l)) / l);   // dark areas up, bright areas down
        const k = Math.max(0, v + s * edge) * gain / Math.max(y[i], .01);
        for (let c = 0; c < 3; c++) out.data[i * 4 + c] = px[i * 4 + c] * k;
        out.data[i * 4 + 3] = 255;
      }
      ctx.putImageData(out, 0, 0);
      for (const el of Object.values(inputs)) $(el.id + "Out").textContent = el.value;
    };
    let frame;
    const show = () => { cancelAnimationFrame(frame); frame = requestAnimationFrame(draw); };
    const presets = [...$("procSets").children];
    const mark = i => presets.forEach((b, j) => b.setAttribute("aria-pressed", j === i));
    presets.forEach((b, i) => b.addEventListener("click", () => {
      Object.values(inputs).forEach((el, j) => { el.value = b.value.split(" ")[j]; });
      mark(i); show();
    }));
    Object.values(inputs).forEach(el => el.addEventListener("input", () => { mark(-1); show(); }));
    presets[1].click();
    cv.parentElement.classList.add("live");
    $("procUi").hidden = false;
  };
  // The photo is lazy: it loads, and the work starts, when the reader is near it
  if (img.complete && img.naturalWidth) start(); else img.addEventListener("load", start, { once: true });
})();
