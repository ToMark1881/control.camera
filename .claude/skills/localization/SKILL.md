---
name: localization
description: >
  Translate control.camera into other languages: app strings, permission texts, App Store metadata, screenshot
  captions. Sets where photography terms come from, how the glossary is kept, and the independent subagent review
  every language must pass. Use when adding or changing a translation, a language, a glossary term, or a
  user-facing string. Triggers: "локалізація", "переклад", "переклади", "додай мову",
  "глосарій", "термін", "localize", "translation", "xcstrings", "glossary".
---

# Localization of control.camera

Plan, languages and open decisions: `localization-plan.md`. The catalogs are in
`control.camera/Assets/Localization/`, the keys in `Sources/Common/Localization/LocalizedStrings.swift`.
Terms: `docs/localization/glossary.csv`. How to read it, where the terms come from and the style of each language:
`docs/localization/Sources.md`.

## Rules

1. **No term from memory.** Look up every photography or camera term in the target language before using it. A term
   counts as decided only when `docs/localization/glossary.csv` has it with its source.
2. **Stored values stay English.** Raw values, preset values and photo recipes ("Tungsten", "Original", "Off") are
   identifiers. Translate only the text that goes to the screen: `ControlType.title(ofValue:)`.
3. **Nobody reviews their own translation.** Every language is checked by a separate subagent.
4. **One concept, one term** on the board, in the paywall, in VoiceOver labels and in the App Store text.
5. Translate the meaning, not the words. If a native photographer would not say it, it is wrong.

## Where terms come from, in this order

1. **iOS itself.** Users see Camera and Photos next to this app. `python3 tools/l10n.py apple "White Balance"` shows
   how iOS translates a term. Check which screen the string comes from: some bundles are untranslated or use another
   meaning. Send single generic terms only, never our texts. Then read the Camera and Photos chapters of the iPhone User Guide:
   `https://support.apple.com/<locale>/guide/iphone/welcome/ios`.
2. **The glossary.** Its column `open` lists the languages where a term is still doubtful. All terms are proposed until
   the independent review confirms them.
3. **Camera manuals in that language**, for shutter speed, manual focus, exposure compensation, white balance:
   Sony `helpguide.sony.net`, Canon `cam.start.canon`, Nikon `onlinemanual.nikonimglib.com`.
4. **Photo editor and film sources in that language**, for halation, bloom, grain, lift, gamma, shoulder:
   `https://docs.darktable.org/usermanual/stable/<lang>/`, Adobe Lightroom help, film makers' and photo magazines' pages.
5. **Language references**: Microsoft style guides (`learn.microsoft.com/globalization/reference/microsoft-style-guides`),
   CLDR plural rules, IATE for EU languages, `terms.naer.edu.tw` for Traditional Chinese.

Read sources written in the target language, not English pages about it. For terms that iOS does not have, find two
independent sources. If they disagree or there is none, write that in the glossary note instead of guessing. Machine
translation is not a source. Do not take Ukrainian terms from Russian-language forums.

Terms that need the most care: Halation, Bloom, Grain, Lift, Shoulder, Gamma, Chrome, Look, Form, Light, board, dial.
Several are everyday words with a special meaning here, so read the control's code before choosing.

Never translate: Control, PRO, film names (Portrait 400, Golden 200, Max 400, Vivid 100, Tungsten 800, Verde 400),
ISO, EV, RAW, ProRAW, HEIC, JPEG. "Tungsten" the white balance preset is translated, "Tungsten 800" the film is not.

## Steps for one language

1. **Style.** Follow the table in `Sources.md`. For a new language add a row: form of address, buttons, quotes, as in iOS.
2. **Terms.** Read the glossary column. A new language gets a new column, with a source for each term.
3. **Translate** from the English text plus its comment. Keep to the character limit in the comment
   (CJK is for Japanese, Korean and Chinese; a zero width space U+200B allows a second line in a control title without
   spaces, a soft hyphen U+00AD does the same and draws a hyphen, as German needs). Add every plural form that CLDR requires. State: `needs_review`.
4. **Machine check:** `tools/l10n.py check <lang>`: gaps, placeholders, plurals, names that must not change, terms that
   differ from the glossary.
5. **Independent review** (below), then fix, then run step 4 again.
6. **Screens.** Run `TextFitTests` in the language on the smallest iPhone (`-testLanguage de
   -only-testing:control.cameraTests/TextFitTests`, iPhone SE): it fails on text that is cut, broken inside of a word or
   covered. Run `testBoard` on a closed iPhone Duo too: the tiles of its editor are the smallest. Then look at the
   screenshots in the result bundle for odd wraps and mixed languages, and that they are in the right language at all:
   with `-xctestrun` the option `-testLanguage` was ignored. The camera screen and the drum callout are not covered:
   check them on a device.
7. Only now set the state to `translated`.

App Store text goes through the same steps. Its keywords are researched per country, not translated, and must keep the
limits: name 30, subtitle 30, keywords 100, promotional text 170.

## Independent review

The user asked for subagents here, so start them without asking again. One fresh subagent per language, never a fork:
a fork has seen the translator's reasoning. Languages can be reviewed in parallel.

Give the reviewer: the English text, comments, translation, glossary, style notes and this file.
Do not give it: the translator's reasoning or a list of doubts, until its own findings are in.

Ask the reviewer to:

- act as a native-speaking photographer and editor, and read every string, not a sample;
- check terms against sources in the target language and give a link for each correction;
- look for literal translations, wrong meaning, wrong case or gender, plural forms, tone, inconsistency and length;
- return for each finding: key, current text, proposed text, reason, source, severity.

The reviewer reports and does not edit. Check each finding before applying it. When translator and reviewer disagree on
a term, a second fresh subagent decides from sources, without being told who proposed what. Keep the notes in
`docs/localization/review/<lang>.md`, including what was not fixed and why.

A subagent review is not a native speaker's review. Say so when you report, and list the least certain strings so the
user can show them to a person.
