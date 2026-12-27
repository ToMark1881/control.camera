// The pinwheel in /learn/iphone-shutter-speed/. Motion blur is the average of everything the sensor sees while the shutter
// is open. The blades only turn, so that average is a mean along the angle, taken from a table of running sums.
(() => {
  const SPEEDS = [1000, 500, 250, 125, 60, 30, 15, 8, 4, 2, 1], TURNS = 1.5, STEPS = 3600, BLADES = 6;
  const $ = id => document.getElementById(id);
  const cv = $("spinCv"), input = $("spinIn"), ctx = cv.getContext("2d");
  if (!ctx) return;
  // Linear light, so that blurred colours mix like light and not like paint
  const LIME = [.62, 1, .11], WHITE = [.85, .85, .82], BACK = [.012, .012, .014], STICK = [.2, .2, .19];
  const sums = [0, 1, 2].map(() => new Float64Array(STEPS + 1));
  for (let i = 0; i < STEPS; i++) {
    const t = i / STEPS * BLADES, blade = t % 1 < .62 ? (Math.floor(t) % 2 ? WHITE : LIME) : BACK;
    sums.forEach((s, c) => s[i + 1] = s[i] + blade[c]);
  }
  // Sum from 0 to x steps, for any x: whole turns, then the rest between two entries of the table
  const upTo = (s, x) => {
    const turns = Math.floor(x / STEPS), r = x - turns * STEPS, i = Math.floor(r);
    return turns * s[STEPS] + s[i] + (i < STEPS ? (s[i + 1] - s[i]) * (r - i) : 0);
  };
  const srgb = v => 255 * (v <= .0031308 ? 12.92 * v : 1.055 * v ** (1 / 2.4) - .055);
  const cover = d => Math.min(1, Math.max(0, d + .5));   // soft edge, one pixel wide

  const draw = () => {
    const speed = SPEEDS[input.value], W = cv.width, H = cv.height, cx = W / 2, cy = H * .42, R = W * .36;
    const img = ctx.createImageData(W, H);
    for (let y = 0, p = 0; y < H; y++) for (let x = 0; x < W; x++, p += 4) {
      const dx = x + .5 - cx, dy = y + .5 - cy, r = Math.hypot(dx, dy);
      const stick = dy > 0 ? cover(W * .009 - Math.abs(dx)) : 0, wheel = cover(R - r), hub = cover(W * .022 - r);
      // At least one pixel wide, so the edges of still blades are smooth too
      const wide = Math.max(STEPS * TURNS / speed, STEPS / (2 * Math.PI * Math.max(r, 1)));
      const at = (Math.atan2(dy, dx) / (2 * Math.PI) + 1 + .3 * r / R) * STEPS - wide / 2 + STEPS;
      for (let c = 0; c < 3; c++) {
        let v = BACK[c] + (STICK[c] - BACK[c]) * stick;
        if (wheel) v += ((upTo(sums[c], at + wide) - upTo(sums[c], at)) / wide - v) * wheel;
        img.data[p + c] = srgb(v + (WHITE[c] - v) * hub);
      }
      img.data[p + 3] = 255;
    }
    ctx.putImageData(img, 0, 0);
    const text = speed === 1 ? "1 second" : "1/" + speed;
    $("spinOut").textContent = text;
    input.setAttribute("aria-valuetext", text);
  };
  input.addEventListener("input", () => requestAnimationFrame(draw));
  $("spin").hidden = false;
  draw();
})();
