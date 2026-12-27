// /learn/iphone-photos-look-like-film/: the before and after photo, and the photo with film controls. film.js draws it and loads first.
const cut = $("cutIn");
cut.addEventListener("input", () => $("cut").style.setProperty("--cut", cut.value + "%"));
cut.hidden = false;

near($("look"), () => (async () => {
  const draw = await renderer($("lookImg"), $("lookCv")), box = $("lookFilms"), inputs = { grain: $("lookGrain"), halation: $("lookHalation") };
  let film;
  const show = () => {
    const s = { ...film };
    for (const [k, el] of Object.entries(inputs)) { s[k] = el.value / 10; $(el.id + "Out").textContent = el.value; }
    draw(s);
  };
  // A film brings its own noise and halation, like a preset in the app
  const pick = i => {
    film = FILMS[i];
    for (const [k, el] of Object.entries(inputs)) el.value = (film[k] || 0) * 10;
    [...box.children].forEach((b, j) => b.setAttribute("aria-pressed", j === i));
    show();
  };
  box.innerHTML = FILMS.map(f => `<button type="button">${f.name}</button>`).join("");
  box.addEventListener("click", e => { const i = [...box.children].indexOf(e.target.closest("button")); if (i >= 0) pick(i); });
  Object.values(inputs).forEach(el => el.addEventListener("input", show));
  pick(3);
  $("lookUi").hidden = false;
})().catch(e => console.warn("The live photo is off:", e)));   // no WebGL: the plain photo stays
