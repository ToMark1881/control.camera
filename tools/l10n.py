#!/usr/bin/env python3
"""Localization helper for control.camera, ported from Sharp. Workflow: .claude/skills/localization/SKILL.md.

  tools/l10n.py status                      per-language progress
  tools/l10n.py check [LANG...] [--release] keys in the code, glossary, placeholders, plurals, brand terms, states
  tools/l10n.py export LANG [PREFIX]        JSON work sheet: English, comment, current translation
  tools/l10n.py apply LANG FILE [--state translated|needs_review]
                                            merge {key: translation} into the catalog
                                            (LANG = comment writes translator comments instead)
  tools/l10n.py promote LANG                after review: every needs_review string of LANG becomes translated
  tools/l10n.py apple TERM                  how Apple's iOS 27 translates a term (applelocalization.com)
  tools/l10n.py store                       limits, names and links of the App Store texts in docs/app-store
  tools/l10n.py selftest

Translation forms in FILE: "text" | {"one": "...", "few": "...", "other": "..."} (plural) |
a raw String Catalog localization object (anything with "stringUnit", "variations" or "substitutions").
"""
import csv, json, re, sys, urllib.parse, urllib.request
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOGS = [ROOT / "control.camera/Assets/Localization/Localizable.xcstrings", ROOT / "control.camera/Assets/Localization/InfoPlist.xcstrings"]
CODE = ROOT / "control.camera/Sources/Common/Localization/LocalizedStrings.swift"
GLOSSARY = ROOT / "docs/localization/glossary.csv"
LANGS = ["de", "es", "fr", "it", "ja", "ko", "pl", "pt-BR", "uk", "zh-Hans", "zh-Hant"]
# CLDR cardinal categories that must be present when a translation varies by plural.
# es/fr/it/pt-BR also have "many", used only for millions; iOS falls back to "other" there.
PLURALS = {"de": {"one", "other"}, "es": {"one", "other"}, "fr": {"one", "other"}, "it": {"one", "other"}, "pt-BR": {"one", "other"},
           "ja": {"other"}, "ko": {"other"}, "zh-Hans": {"other"}, "zh-Hant": {"other"},
           "pl": {"one", "few", "many", "other"}, "uk": {"one", "few", "many", "other"}}
# Numbers followed by a counted noun that English does not vary (the count is never 1 or the noun is invariant
# in English). Polish and Ukrainian need plural forms here.
COUNTED = {"Paywall.subtitle", "Paywall.gateUnlocks", "Paywall.gateUnlocksMore"}
NEEDS_PLURAL = {"pl", "uk"}
# Names that stay in Latin script, untranslated. Whole words: "Control" is the app, "control" and "Controls" are not.
KEEP = ["Control", "control.camera", "PRO", "ProRAW", "RAW", "HEIC", "JPEG", "ISO", "EV", "iCloud", "iPhone"]
# Substitution tokens (%#@name@, %2$#@name@) first, or "%#@" would read as flag "#" + "%@".
SPEC = re.compile(r"%(?:\d+\$)?#@(\w+)@|%(?:(\d+)\$)?[-+ 0#']*\d*(?:\.\d+)?(?:hh|h|ll|l|q|z|t|j)?([@dDiuUxXoOfFeEgGcCsSaAp])")


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, catalog):
    """Byte-for-byte Xcode's format: Xcode writes every object with sorted keys."""
    path.write_text(json.dumps(catalog, indent=2, ensure_ascii=False, separators=(",", " : "), sort_keys=True) + "\n",
                    encoding="utf-8")


def units(loc, path=""):
    """Yield (path, stringUnit) for every leaf of a localization, substitutions included."""
    if "stringUnit" in loc:
        yield path or "value", loc["stringUnit"]
    for kind, cases in loc.get("variations", {}).items():
        for case, sub in cases.items():
            yield from units(sub, f"{path}{kind}.{case}/")
    for name, sub in loc.get("substitutions", {}).items():
        yield from units(sub, f"{path}@{name}/")


def signature(text, subs):
    """Sorted (argument number, conversion) pairs; %#@name@ resolves through its substitution."""
    out, nxt = [], 1
    for m in SPEC.finditer(text.replace("%%", "")):
        if m.group(1):
            sub = subs.get(m.group(1), {})
            out.append((sub.get("argNum", nxt), sub.get("formatSpecifier", "?")[-1:]))
        else:
            out.append((int(m.group(2)) if m.group(2) else nxt, m.group(3)))
        nxt += 1
    return sorted((n, "d" if c in "dDiuU" else c) for n, c in out)


def main_text(loc):
    """The text whose placeholders must match English: the plain value, or the plural "other" form."""
    if "stringUnit" in loc:
        return loc["stringUnit"]["value"]
    for cases in loc.get("variations", {}).values():
        if "other" in cases:
            return main_text(cases["other"])
    return None


def plural_sets(loc):
    for cases in [loc.get("variations", {}).get("plural")] + [s.get("variations", {}).get("plural") for s in loc.get("substitutions", {}).values()]:
        if cases:
            yield set(cases)


def check_entry(key, entry, lang, release):
    errors, warnings = [], []
    if entry.get("shouldTranslate") is False or entry.get("extractionState") == "stale":
        return errors, warnings
    en, loc = entry["localizations"]["en"], entry.get("localizations", {}).get(lang)
    if not loc:
        return [f"{key}: missing"], warnings
    en_text, text = main_text(en), main_text(loc)
    if text is None:
        return [f"{key}: no plain value or plural 'other' form"], warnings
    if signature(en_text, en.get("substitutions", {})) != signature(text, loc.get("substitutions", {})):
        errors.append(f"{key}: placeholders differ: «{en_text}» → «{text}»")
    for path, unit in units(loc):
        if not unit.get("value", "").strip():
            errors.append(f"{key} [{path}]: empty")
        if "/" in path and "@" in path and "%arg" not in unit["value"] and path.endswith("other/"):
            errors.append(f"{key} [{path}]: substitution form lost %arg")
        if unit.get("state") != "translated":
            (errors if release else warnings).append(f"{key} [{path}]: state {unit.get('state')}")
    for cases in plural_sets(loc):
        if PLURALS[lang] - cases:
            errors.append(f"{key}: plural forms missing {sorted(PLURALS[lang] - cases)}")
    if lang in NEEDS_PLURAL and (key in COUNTED or "variations" in en) and not any(plural_sets(loc)):
        errors.append(f"{key}: needs plural forms in {lang}")
    if "\u201e" in text:
        errors.append(f"{key}: the app font draws „ as one comma, use other quotes: «{text}»")
    for term in KEEP:
        if re.search(rf"\b{re.escape(term)}\b", en_text) and term not in text:
            errors.append(f"{key}: «{term}» must stay as is")
    if len(text) > max(1.6 * len(en_text), len(en_text) + 12) and len(en_text) <= 40:
        warnings.append(f"{key}: long ({len(en_text)} → {len(text)} chars), check layout: «{text}»")
    return errors, warnings


def check_glossary(rows, strings, langs):
    """Every term is filled and has a source; a catalog string named in "key" is the term itself."""
    errors = []
    for row in rows:
        term, key = row["term"], row["key"]
        gaps = [c for c in LANGS + ["rule", "context", "source / note"] if not (row[c] or "").strip()]
        if gaps:
            errors.append(f"{term}: empty {gaps}")
        if key and key not in strings:
            errors.append(f"{term}: no key {key} in the catalog")
        for lang in langs if key in strings else []:
            loc = strings[key]["localizations"].get(lang)
            text = " ".join((main_text(loc) or "").replace("\u200b", "").replace("\u00ad", "").split()) if loc else row[lang]
            if text != row[lang]:
                errors.append(f"{key} {lang}: glossary «{row[lang]}», catalog «{text}»")
    return errors


def cmd_check(args):
    release, langs = "--release" in args, [a for a in args if not a.startswith("--")] or LANGS
    used, known = set(re.findall(r'"([\w.]+)"\.localized', CODE.read_text(encoding="utf-8"))), set(load(CATALOGS[0])["strings"])
    failed = len(used ^ known)
    print(f"{CODE.name}: {len(used)} keys, not in the catalog {sorted(used - known)}, not in the code {sorted(known - used)}")
    with GLOSSARY.open(encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    errors = check_glossary(rows, load(CATALOGS[0])["strings"], langs)
    print(f"{GLOSSARY.name}: {len(rows)} terms, {len(errors)} errors", *errors, sep="\n  ")
    failed += len(errors)
    for path in CATALOGS:
        for lang in langs:
            errors, warnings = [], []
            for key, entry in load(path)["strings"].items():
                e, w = check_entry(key, entry, lang, release)
                errors += e
                warnings += w
            print(f"{path.name} {lang}: {len(errors)} errors, {len(warnings)} warnings")
            for line in errors + warnings[:20]:
                print("  " + line)
            failed += len(errors)
    sys.exit(1 if failed else 0)


def cmd_status(_):
    for path in CATALOGS:
        strings = {k: v for k, v in load(path)["strings"].items() if v.get("shouldTranslate") is not False}
        print(f"{path.name}: {len(strings)} keys")
        for lang in LANGS:
            states = Counter()
            for entry in strings.values():
                loc = entry.get("localizations", {}).get(lang)
                leaf = [u.get("state") for _, u in units(loc)] if loc else ["missing"]
                states[min(leaf, key=["missing", "new", "needs_review", "translated"].index)] += 1
            print(f"  {lang:8} translated {states['translated']:4}  needs_review {states['needs_review']:4}  missing {states['missing'] + states['new']:4}")


def cmd_export(args):
    lang, prefix = args[0], args[1] if len(args) > 1 else ""
    sheet = {}
    for path in CATALOGS:
        for key, entry in load(path)["strings"].items():
            if key.startswith(prefix) and entry.get("shouldTranslate") is not False:
                en = entry["localizations"]["en"]
                row = {"en": en["stringUnit"]["value"] if "stringUnit" in en else en, "comment": entry.get("comment", "")}
                if lang in entry.get("localizations", {}):
                    row["current"] = entry["localizations"][lang]
                sheet[key] = row
    print(json.dumps(sheet, indent=2, ensure_ascii=False))


def to_localization(value, state):
    if isinstance(value, str):
        return {"stringUnit": {"state": state, "value": value}}
    if {"stringUnit", "variations", "substitutions"} & set(value):
        loc = json.loads(json.dumps(value))
        for _, unit in units(loc):
            unit["state"] = state
        return loc
    return {"variations": {"plural": {c: {"stringUnit": {"state": state, "value": v}} for c, v in value.items()}}}


def cmd_apply(args):
    lang, sheet = args[0], json.loads(Path(args[1]).read_text(encoding="utf-8"))
    state = args[args.index("--state") + 1] if "--state" in args else "needs_review"
    assert lang == "comment" or lang in LANGS, f"unknown language {lang}"
    left = dict(sheet)
    for path in CATALOGS:
        catalog = load(path)
        for key in [k for k in left if k in catalog["strings"]]:
            entry, value = catalog["strings"][key], left.pop(key)
            if lang == "comment":
                entry["comment"] = value
            else:
                entry.setdefault("localizations", {})[lang] = to_localization(value, state)
        save(path, catalog)
    print(f"applied {len(sheet) - len(left)} entries to {lang}")
    if left:
        sys.exit(f"unknown keys: {sorted(left)}")


# How the service names the languages that it does not name as we do
# Some bundles keep Brazilian Portuguese as "pt", next to "pt_PT"
APPLE_LOCALES = {"zh_CN": "zh-Hans", "zh_TW": "zh-Hant", "pt_BR": "pt-BR", "pt": "pt-BR"}


def apple_get(endpoint, query):
    url = f"https://applelocalization.com/api/ios/27/{endpoint}?" + urllib.parse.urlencode(query)
    request = urllib.request.Request(url, headers={"User-Agent": "l10n-glossary-lookup"})
    return json.load(urllib.request.urlopen(request, timeout=40))["data"]


def cmd_promote(args):
    lang, promoted = args[0], 0
    assert lang in LANGS, f"unknown language {lang}"
    for path in CATALOGS:
        catalog = load(path)
        for entry in catalog["strings"].values():
            for _, unit in units(entry.get("localizations", {}).get(lang, {})):
                if unit.get("state") == "needs_review":
                    unit["state"] = "translated"
                    promoted += 1
        save(path, catalog)
    print(f"{lang}: {promoted} strings marked translated")


def cmd_apple(args):
    """Exact English matches first (which bundles use the term), then that bundle in all our languages.
    At most 4 requests per term: the service asks for no bulk crawling. Send single terms, never app copy."""
    term = args[0]
    exact = apple_get("search/advanced", [("q", term), ("c", "localization"), ("o", "equal"), ("l", "English"), ("size", "50")])
    paths = list(dict.fromkeys(r["provenance"]["bundle_path"] for r in exact if r["target"] == term))[:3]
    langs = [("l", "English")] + [("locale", code) for code in [*APPLE_LOCALES, *LANGS]]
    for path in paths:
        groups = {}
        for row in apple_get("search", [("q", term), ("bundle_path", path), ("size", "200")] + langs):
            lang = APPLE_LOCALES.get(row["language"], row["language"])
            groups.setdefault(row["source"], {})[lang] = row["target"]
        for source, texts in groups.items():
            if texts.get("en") == term:
                print(f"{path.rsplit('/', 1)[-1]} · {source}")
                for lang in ["en"] + LANGS:
                    print(f"  {lang:8} {texts.get(lang, '—')}")
    if not paths:
        print(f"Apple iOS 27 has no string exactly «{term}». Try a shorter or differently cased term.")


STORE = ROOT / "docs/app-store"
STORE_LIMITS = {"Name": 30, "Subtitle": 30, "Promotional Text": 170, "Keywords": 100, "Description": 4000, "What's New": 4000}
FILMS = ["Portrait 400", "Golden 200", "Max 400", "Vivid 100", "Tungsten 800", "Verde 400"]
# Trade marks that App Review rejects in any field (guideline 2.3.7)
TRADE_MARKS = ["kodak", "portra ", "fuji", "leica", "halide", "vsco", "lightroom", "コダック", "富士", "柯达", "柯達", "徕卡", "徠卡", "코닥", "후지"]


def store_fields(text):
    """{field: text}. es.md has the keywords of two countries under "Keywords" and "Keywords (Mexico)"."""
    return {m[1]: m[2] for m in re.finditer(r"^## (.+?)\n+```\n(.*?)\n```", text, re.M | re.S)}


def check_store(text, english):
    errors, fields = [], store_fields(text)
    for name, limit in STORE_LIMITS.items():
        if name not in fields:
            errors.append(f"{name}: missing")
        for key, value in fields.items():
            if (key == name or key.startswith(name + " (")) and len(value) > limit:
                errors.append(f"{key}: {len(value)} of {limit} characters")
    everything = "\n".join(fields.values())
    errors += [f"trade mark «{t.strip()}»" for t in TRADE_MARKS if t in everything.lower()]
    description, original = fields.get("Description", ""), store_fields(english)["Description"]
    errors += [f"Description: no «{t}»" for t in FILMS + re.findall(r"https://\S+", original) if t not in description]
    if "Portrait 400" in description and description.count("•") != original.count("•"):
        errors.append("Description: another number of list items than in English")
    if description.count("\n\n") != original.count("\n\n"):
        errors.append("Description: another number of sections than in English")
    taken = set(re.findall(r"\w+", (fields.get("Name", "") + " " + fields.get("Subtitle", "")).lower()))
    for key in [k for k in fields if k.startswith("Keywords")]:
        words = fields[key].lower().split(",")
        errors += [f"{key}: space around a comma" for w in words if w != w.strip()][:1]
        errors += [f"{key}: «{w}» twice" for w, n in Counter(words).items() if n > 1]
        errors += [f"{key}: «{w}» is already in the name or subtitle" for w in words if w in taken]
    rows = re.findall(r"^\| (trial|monthly|yearly|lifetime) \| (.+?) \| (.+?) \|$", text, re.M)
    if len(rows) != 4:
        errors.append("In-App Purchases: needs four rows")
    for product, title, about in rows:
        if len(title) > 30 or len(about) > 45:
            errors.append(f"In-App Purchases {product}: {len(title)} of 30, {len(about)} of 45 characters")
    return errors


def cmd_store(_):
    english, failed = (STORE / "en-US.md").read_text(encoding="utf-8"), False
    for lang in ["en-US"] + LANGS:
        path = STORE / f"{lang}.md"
        text = path.read_text(encoding="utf-8") if path.exists() else ""
        errors = check_store(text, english) if text else ["no file"]
        sizes = " · ".join(f"{k} {len(v)}" for k, v in store_fields(text).items())
        print(f"{lang}: {len(errors)} errors · {sizes}")
        for error in errors:
            print(f"  {error}")
        failed |= bool(errors)
    if failed:
        sys.exit(1)


def cmd_selftest(_):
    en = {"stringUnit": {"value": "%1$d of %2$d frames"}}
    assert signature("%1$d of %2$d frames", {}) == [(1, "d"), (2, "d")]
    assert signature("%2$d 中的 %1$d", {}) == [(1, "d"), (2, "d")]
    assert signature("%d px", {}) == signature("%lld px", {})
    assert signature("SAVE %lld%%", {}) == signature("%lld %% SPAREN", {})
    pl = to_localization({"one": "%1$d z %2$d klatki", "few": "%1$d z %2$d klatek", "many": "%1$d z %2$d klatek",
                          "other": "%1$d z %2$d klatki"}, "translated")
    entry = {"localizations": {"en": en, "pl": pl}}
    assert check_entry("Paywall.subtitle", entry, "pl", True) == ([], [])
    entry["localizations"]["uk"] = to_localization({"stringUnit": {"value": "%1$d з %#@total@ у стеку"}, "substitutions": {
        "total": {"argNum": 2, "formatSpecifier": "d", "variations": {"plural": {c: {"stringUnit": {"value": "%arg кадрів"}}
                                                                                 for c in ["one", "few", "many", "other"]}}}}}, "translated")
    assert check_entry("Paywall.subtitle", entry, "uk", True) == ([], [])
    entry["localizations"]["pl"] = to_localization("%1$d z %2$d klatek", "translated")
    assert "needs plural forms" in check_entry("Paywall.subtitle", entry, "pl", True)[0][0]
    entry["localizations"]["de"] = to_localization("%1$d von %2$@ Bildern", "needs_review")
    errors, warnings = check_entry("Paywall.subtitle", entry, "de", False)
    assert "placeholders differ" in errors[0] and "needs_review" in warnings[0]
    entry = {"localizations": {"en": {"stringUnit": {"value": "Unlock PRO"}}, "ja": to_localization("プロを入手", "translated")}}
    assert "must stay" in check_entry("Paywall.x", entry, "ja", True)[0][0]
    entry = {"localizations": {"en": {"stringUnit": {"value": "Controls"}}, "ja": to_localization("操作", "translated")}}
    assert check_entry("Feedback.reasonControls", entry, "ja", True) == ([], [])
    row = dict.fromkeys(LANGS + ["term", "rule", "context", "source / note"], "Blitz") | {"key": "Control.flash"}
    strings = {"Control.flash": {"localizations": {"de": to_localization("B\u200bl\u00aditz", "translated")}}}
    assert check_glossary([row], strings, LANGS) == []
    strings["Control.flash"]["localizations"]["de"] = to_localization("Licht", "translated")
    assert "glossary «Blitz», catalog «Licht»" in check_glossary([row], strings, ["de"])[0]
    assert len(check_glossary([row | {"uk": "", "key": "Control.none"}], strings, ["uk"])) == 2
    store = (STORE / "en-US.md").read_text(encoding="utf-8")
    assert check_store(store, store) == []
    assert "31 of 30" in check_store(store.replace("Control: Manual Camera", "x" * 31), store)[0]
    assert any("Tungsten 800" in e for e in check_store(store.replace("Tungsten 800", "Lamp 800"), store))
    assert any("already in the name" in e for e in check_store(store.replace("iso,", "iso,camera,"), store))
    print("selftest ok")


if __name__ == "__main__":
    commands = {"check": cmd_check, "status": cmd_status, "export": cmd_export, "apply": cmd_apply,
                "promote": cmd_promote, "apple": cmd_apple, "store": cmd_store, "selftest": cmd_selftest}
    if len(sys.argv) < 2 or sys.argv[1] not in commands:
        sys.exit(__doc__)
    commands[sys.argv[1]](sys.argv[2:])
