# Рецензія перекладу: it

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 14. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Value.focusLocked` (high) | Bloccato | Bloccata | The value stands under the title “Messa a fuoco”, which is feminine: “Messa a fuoco: Bloccata”. The code uses this string only as a value of Focus. | Grammar: agreement in gender; iOS 27 also has “Bloccata” for Locked with a feminine subject (CredentialSharingUIViewService.app) | Прийнято |
| `Editor.copyRAWText` (high) | Il RAW con le tue modifiche sopra. In seguito potrai recuperare tutta la sua gamma. | Il RAW insieme alle tue modifiche. In seguito potrai recuperarne tutta la gamma dinamica. | “tutta la sua gamma” does not say what range it is, and the app has a control named Gamma, so it reads as the wrong thing. The glossary term is “gamma dinamica”. “Con le modifiche sopra” is a word-for-word copy of “on top”. | it.glossary.csv (dynamic range = gamma dinamica); darktable it.po: “dynamic range” = “Gamma dinamica”, https://raw.githubusercontent.com/darktable-org/darktable/master/po/it.po | Прийнято |
| `Editor.discard` (medium) | Non salvare | Elimina modifiche | The sheet asks “Eliminare le modifiche?” and the button answers “Non salvare”: the question and the button use different verbs, so the answer is not clear. iOS uses “Elimina modifiche” next to “Continua a modificare”. 17 characters, fits. | iOS 27, ContactsUI.framework: Discard Changes = “Elimina modifiche”; Maps.app: “Vuoi eliminare le modifiche?” | Прийнято |
| `Editor.copyLiveFormatText` (medium) | Una foto fissa in %@ accanto a questa. La Live Photo mantiene il movimento. | Una foto statica in %@ accanto a questa. La Live Photo mantiene il movimento. | For a still version of a Live Photo Apple says “foto statica”, not “foto fissa”. | iOS 27, PhotosUICore.framework: Duplicate as Still Photo = “Duplica come foto statica”; https://support.apple.com/it-it/104966 | Прийнято |
| `Editor.copyLiveText` (medium) | Una foto fissa accanto a questa. La Live Photo mantiene il movimento. | Una foto statica accanto a questa. La Live Photo mantiene il movimento. | For a still version of a Live Photo Apple says “foto statica”, not “foto fissa”. | iOS 27, PhotosUICore.framework: Duplicate as Still Photo = “Duplica come foto statica”; https://support.apple.com/it-it/104966 | Прийнято |
| `Library.emptyControlTitle` (medium) | Ancora nessuna foto di Control | Ancora nessuna foto con Control | “foto di Control” reads as pictures of Control. The counter and the subtitle of the same screen say “con Control”. | Consistency with Library.controlPhotosCount and Library.shotWithControl | Прийнято |
| `Control.shutter` (medium) | Otturatore | Scatto | This tile is the button that takes the photo. In Italian that button is “pulsante di scatto”; “Otturatore” is the mechanism and suggests shutter speed. Apple is not uniform: DocumentCamera labels its button “Otturatore”, the iPhone guide says “pulsante di scatto”. | https://support.apple.com/it-it/guide/iphone/iph3dc593597/ios (“Tocca il pulsante di scatto per scattare la foto”); “pulsante di scatto” or a variant is in 17 of 173 Italian App Store descriptions of the corpus | Прийнято |
| `Value.asShot` (medium) | Fotocamera | Allo scatto | “Fotocamera” is also the name of the group of controls and does not say that this is the white balance of the shot. The usual term is “Come scattato”, 13 characters, one over the limit. “Allo scatto” fits and matches “Come allo scatto” in Editor.startAsShot. RawTherapee does use “Fotocamera”, so the current text is understandable. | darktable it.po: “as shot” = “Come scattato”; Adobe https://helpx.adobe.com/it/lightroom-classic/desktop/process-and-develop-photos/image-tone-color.html (seen in search results only); against: RawTherapee TP_WBALANCE_CAMERA = “Fotocamera” | Прийнято |
| `Value.lensUltraWide` (low) | Ultra wide | Ultra-grand. | English next to the Italian “Grandangolo” in the same control. Apple's word “Ultra-grandangolo” has 17 characters and does not fit, this is its shortest clear form. If an abbreviation is not wanted, keep the current text. | iOS 27, CameraUI.framework: Ultra Wide = “Ultra-grandangolo”, Wide = “Grandangolo” | Не прийнято: такого скорочення в джерелах немає. Другий рецензент вибрав Ultra-grandangolo, як в iOS, але воно замале на екрані 375 pt, тому лишили Ultra wide. |
| `Editor.resetTitle` (low) | Reimpostare le modifiche? | Reimpostare ogni modifica? | “all” is lost, though the button resets every dial. “Reimpostare tutte le modifiche?” has 31 characters, one over the limit. | Accuracy against the English text; limit of 30 characters | Прийнято |
| `Onboarding.features` (low) | • Puoi salvare ogni stato come nuovo preset della fotocamera e usarlo in seguito.⏎• Ottieni altri moduli nella versione PRO. | • Puoi salvare ogni configurazione come nuovo preset della fotocamera e usarlo in seguito.⏎• Ottieni altri moduli nella versione PRO. | “ogni stato” is a literal translation of “state” and says nothing to the user: what is saved is the set of values. | Literal translation | Прийнято |
| `Paywall.gatePresetText` (low) | Viene applicato senza di essi finché non sblocchi PRO. | Finché non sblocchi PRO, viene applicato senza questi controlli. | “senza di essi” is bookish, iOS texts do not speak like that. Naming the controls again is clearer. | Register: “essi” belongs to formal written Italian | Прийнято |
| `Paywall.saving` (low) | RISPARMI %lld%% | SCONTO %lld%% | In Italian a percentage takes an article: “risparmi il 50%”. With the article the badge has 15 characters, one over the limit. “SCONTO 50%” is correct without it and shorter. | Grammar: article before percentages; limit of 14 characters | Змінено на «RISPARMIO %lld%%»: „Sconto” обіцяє знижку від попередньої ціни, а це різниця між планами; іменник не потребує артикля |
| `Presets.hint` (low) | Tocca: rinomina · Scorri a sinistra: elimina | Tocca il nome: rinomina · Scorri a sinistra: elimina | “Tocca: rinomina” does not say what to tap, the English text says “a name”. Exactly 52 characters, the limit. | Accuracy against the English text | Прийнято |

## Що показати носієві мови

- Allo scatto як значення балансу білого: коротка форма наша, звичне Come scattato довше за ліміт
- Ultra wide поруч з італійським Grandangolo
- Scatto чи Otturatore для кнопки спуску: в Apple обидва
- Chrome

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- Підзаголовок лишився: ghiere це термін застосунку.

Показати носієві мови:

- Ghiere, RAW e look pellicola: чи зрозуміло, що ghiere на екрані
- L’ORIGINALE RESTA
- una tantum в описі покупки

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | Controlla / solo ciò che / ti serve. | Solo / i controlli / che ti servono. |
| 3 | Sei look con grana e alone. / Inclusi in PRO. | Sei look, ognuno con colori e grana propri. / Inclusi in PRO. |
| 6 | Trascina, scambia e rilascia i controlli. | Aggiungi, sposta o togli i controlli. |
| 7 | Nessun account. Nessuna foto caricata. | Senza account. Senza caricare foto. |

Показати носієві мови:

- «Solo i controlli che ti servono.» (1)

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalTrial` | si bloccano di nuovo | saranno di nuovo bloccati | читається як «зависають» | treccani.it/vocabolario/bloccare | прийнято |
| `Paywall.trialEndedSubtitle` | restano a te | restano tuoi | калька з англійської | редакторське | прийнято |

Найменш певний: `Paywall.trialEndedSubtitle`.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Prova tutto PRO gratis per 7 giorni.» → «Prova tutto quello che offre PRO, gratis per 7 giorni.»
- «PRO sarà di nuovo bloccato, ma le foto e i preset restano tuoi.» → «Poi PRO si blocca di nuovo, ma le tue foto e i tuoi preset restano.»
- «gira una ghiera» → «gira una qualsiasi ghiera»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Зауважень немає.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
