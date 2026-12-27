# Рецензія перекладу: es

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 23. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Feedback.reasonsTitle` (high) | ¿Qué te lo impide? | ¿Qué no te convence? | “¿Qué te lo impide?” means “what prevents you from it?” and “lo” has nothing to refer to: the question before is “¿Te va bien con Control?”. The answers (Precio, Velocidad, Controles, Falta una función) do not answer it. The proposed question fits all of them in both regions. | Grammar: pronoun without antecedent; answers Feedback.reason* | Прийнято |
| `Value.asShot` (medium) | De la cámara | Como se tomó | “De la cámara” reads as “from the camera” and does not say that this is the white balance the photo was taken with; the same English term is already “Como se tomó” in Editor.startAsShot. Adobe's own label “Como se ha tomado” (17) does not fit, this is its short form: exactly 12 characters. | Adobe Camera Raw help in Spanish, option “Como se ha tomado”: https://helpx.adobe.com/mx/camera-raw/desktop/using/make-color-tonal-adjustments-camera.html (seen through a search summary, the page refuses scripts); darktable es.po “según la toma original” | Прийнято |
| `Control.bloomLevel` (medium) | Umbral bloom | Umbral de bloom | Two nouns glued together without the preposition, as in English. Spanish needs “de”, as in the neighbouring “Tamaño de grano” and “Color del marco”. 15 characters, lines “Umbral de” / “bloom”: inside the limit. | Grammar: noun complement with “de”; “Umbral” = threshold confirmed by iOS CoreImage inputThreshold and darktable es.po | Прийнято |
| `Editor.copyRAWText` (medium) | El RAW con tu edición encima. Más adelante podrás recuperar todo su rango. | El RAW con tu edición encima. Más adelante podrás volver a todo su rango dinámico. | “Rango” alone does not mean dynamic range in Spanish (it reads as rank or interval), and “recuperar” suggests that the range was lost. | Term “rango dinámico” in 8 of 197 (es) and 6 of 150 (es-MX) App Store descriptions; same term in es.glossary.csv | Прийнято |
| `Editor.resetTitle` (medium) | ¿Restablecer la edición? | ¿Restablecer toda la edición? | “All” is lost. “Restablecer la edición” can also be read as “bring the edit back”, the opposite of what the button does. 29 characters, limit 30. | English source; iOS “Reset All” = “Restablecer todo” (AppStoreKit) | Прийнято |
| `Editor.startTitle` (medium) | Empezar desde | Punto de partida | Literal. With the options it does not read as Spanish: “Empezar desde: Como se tomó”. The VoiceOver hint Editor.originalHint already calls it “el punto de partida de la edición”. | Grammar: “desde” needs a noun phrase; internal consistency | Прийнято |
| `Library.deleteFailed` (medium) | No se ha podido eliminar la foto | No se pudo eliminar la foto | Same alert family, two tenses: Editor.saveFailedTitle says “No se pudo guardar la foto” (the compound form is 31 characters there, limit 30). In Mexico / Latin America the simple past is the norm for this message, in Spain it is also correct, so “No se pudo” is the form to use everywhere. | Internal consistency with Editor.saveFailedTitle; regional use of pretérito perfecto simple / compuesto (grammar knowledge, not looked up) | Прийнято |
| `Library.shareFailed` (medium) | No se ha podido compartir la foto | No se pudo compartir la foto | Same alert family, two tenses: Editor.saveFailedTitle says “No se pudo guardar la foto” (the compound form is 31 characters there, limit 30). In Mexico / Latin America the simple past is the norm for this message, in Spain it is also correct, so “No se pudo” is the form to use everywhere. | Internal consistency with Editor.saveFailedTitle; regional use of pretérito perfecto simple / compuesto (grammar knowledge, not looked up) | Прийнято |
| `Editor.openFailed` (medium) | No se ha podido abrir la foto | No se pudo abrir la foto | Same alert family, two tenses: Editor.saveFailedTitle says “No se pudo guardar la foto” (the compound form is 31 characters there, limit 30). In Mexico / Latin America the simple past is the norm for this message, in Spain it is also correct, so “No se pudo” is the form to use everywhere. | Internal consistency with Editor.saveFailedTitle; regional use of pretérito perfecto simple / compuesto (grammar knowledge, not looked up) | Прийнято |
| `Paywall.purchaseFailed` (medium) | No se ha podido completar la compra. Inténtalo más tarde. | No se pudo completar la compra. Inténtalo más tarde. | Same alert family, two tenses: Editor.saveFailedTitle says “No se pudo guardar la foto” (the compound form is 31 characters there, limit 30). In Mexico / Latin America the simple past is the norm for this message, in Spain it is also correct, so “No se pudo” is the form to use everywhere. | Internal consistency with Editor.saveFailedTitle; regional use of pretérito perfecto simple / compuesto (grammar knowledge, not looked up) | Прийнято |
| `Library.openSettings` (medium) | Abrir Ajustes | Abrir ajustes | In iOS for Mexico / Latin America the system app is called “Configuración”, so the capitalized name “Ajustes” points to an app those users do not have. Lower case makes it a common noun that is correct in Spain and clear in Latin America. If exact names matter more, only a separate es-419 localization solves it. | Apple Support 118428: es-mx “En Configuración, toca tu nombre” / es-es “En Ajustes, toca tu nombre” (https://support.apple.com/es-mx/118428) | Прийнято |
| `Paywall.legalMonthly` (medium) | Se renueva cada mes hasta que canceles. Cancela cuando quieras en Ajustes. | Se renueva cada mes hasta que canceles. Cancela cuando quieras en los ajustes del iPhone. | Tells Latin American users to cancel in “Ajustes”, an app that is called “Configuración” there. This is subscription information, it has to be clear in both regions: common noun instead of the app name. | Apple Support 118428: es-mx “En Configuración, toca tu nombre” / es-es “En Ajustes, toca tu nombre” (https://support.apple.com/es-mx/118428) | Прийнято |
| `Paywall.legalYearly` (medium) | %@ al año, se renueva hasta que canceles. Cancela cuando quieras en Ajustes. | %@ al año. Se renueva hasta que canceles. Cancela cuando quieras en los ajustes del iPhone. | 1) “Ajustes” is “Configuración” in Latin America, see Paywall.legalMonthly. 2) Comma splice: “%@ al año, se renueva” joins a phrase without a verb and a sentence. | Apple Support 118428: es-mx “En Configuración, toca tu nombre” / es-es “En Ajustes, toca tu nombre” (https://support.apple.com/es-mx/118428); punctuation: Ortografía de la lengua española | Прийнято |
| `Paywall.buyOnce` (medium) | Comprar una vez – %@ | Pago único – %@ | “Comprar una vez” is a literal “buy once”: nobody buys a plan twice, the point is that there is one payment. Spanish shops say “pago único” or “compra única”. | App Store descriptions: “pago único” in 16 (es) and 14 (es-MX) apps, “compra única” in 22 and 30, “comprar/compra una vez” in 0 and 1 | Прийнято |
| `Onboarding.features` (medium) | • Puedes guardar cada estado como un preajuste nuevo de la cámara para usarlo más tarde.⏎• Consigue más módulos en la versión PRO. | • Puedes guardar cualquier configuración como preajuste de la cámara y usarla más tarde.⏎• Consigue más módulos en la versión PRO. | “Guardar cada estado” is a literal “each state”: in Spanish “estado” does not mean a set of values, and “cada” suggests that every one is to be saved. | Natural usage | Прийнято |
| `Presets.hint` (medium) | Toca: renombrar · Desliza a la izquierda: eliminar | Toca un nombre para editarlo · Desliza para eliminar | Telegraphic notes with colons, not a sentence an interface would show; it also does not say that the name is what has to be tapped. 52 characters, the limit. The direction “a la izquierda” does not fit; it is the standard swipe of iOS lists, so it is the part to leave out. | iOS hint pattern “Toca dos veces para editar” (AppleAccountSettings), i.e. verb + “para” + infinitive | Прийнято |
| `Editor.startClean` (low) | Original limpio | Original sin ajustes | “Original limpio” is a literal “clean”. For a photo it suggests a dust-free or noise-free file, not a photo without the preset and dials. | Natural usage; the text under it is “Todos los diales a cero, sin preajuste” | Прийнято |
| `Editor.startOtherAppText` (low) | Esta foto se editó en otra app. Tus diales se aplican sobre el look que elijas. | Esta foto se editó en otra app. Lo que cambies con los diales se aplica sobre el look que elijas. | “Tus diales se aplican” is a literal “your dials work”: a dial is turned, its change is what gets applied. | Verb and subject do not match in meaning; natural usage | Прийнято |
| `Editor.fromOriginal` (low) | Desde el original | A partir del original | “Desde el original” is a calque and reads like a place or a time. The idiomatic phrase for a starting material is “a partir de”. 21 characters, limit 27. | Natural usage | Прийнято |
| `Editor.copyHEICText` (low) | Una foto terminada en un archivo pequeño. El RAW se queda a su lado. | Una foto terminada en un archivo pequeño. El RAW se conserva junto a ella. | “Se queda a su lado” is literal, said of people. For files: “se conserva”, the verb used in Editor.replaceText and Library.replaced. | Internal consistency (“El original se conserva”) | Прийнято |
| `Editor.copyJPEGText` (low) | Una foto terminada que se abre en cualquier parte. El RAW se queda a su lado. | Una foto terminada que se abre en cualquier dispositivo. El RAW se conserva junto a ella. | “Se queda a su lado” is literal, see Editor.copyHEICText. “En cualquier parte” means any place, not any device or app. | Internal consistency (“El original se conserva”) | Прийнято |
| `Editor.copyText` (low) | Una foto nueva junto a esta. Esta foto se queda como está. | Una foto nueva junto a esta, que se queda como está. | “junto a esta. Esta foto…” repeats the demonstrative. Editor.copyFormatText already has the smooth form. | Internal consistency with Editor.copyFormatText | Прийнято |
| `Paywall.allPlans` (low) | Todos los planes | Ver planes | The same button has two names: “Todos los planes” without a price and “Ver planes · De por vida %@” with it. “Todos los planes · De por vida” takes the whole limit of 30 before the space and the price, so the short name is the one that works in both. | Internal consistency with Paywall.allPlansLifetime | Прийнято |

## Що показати носієві мови

- Lift: Kdenlive і darktable пишуть realce
- Hombro (Shoulder): джерело слабке
- Chrome як назва регулятора
- Altas luces: в Apple Photos «Zonas claras»
- Objetivo, Añadir, Mantén pulsado: у Мексиці частіше lente, agregar, presionado. Зрозуміло в обох регіонах

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- Підзаголовок: look de película → look analógico, бо película це передусім кіно. В описі лишився термін із застосунку.
- Кнопку повернення оригіналу не названо: в Іспанії вона «Revertir», у Латинській Америці «Restaurar».

Показати носієві мови:

- look analógico в підзаголовку
- Hombro
- halación як ключове слово
- altas luces: у «Фото» iOS «Zonas claras»

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 3 | Seis looks de película con grano y halo. / Incluidos en PRO. | Seis looks con color y grano propios. / Incluidos en PRO. |
| 5 | La foto / que hiciste tú. | La foto / que tú tomaste. |
| 6 | Arrastra, cambia y suelta cualquier control. | Añade, mueve o quita cualquier control. |
| 8 | Sin IA. / A propósito. | Sin IA. / Por principio. |
| 8 | Solo tu cámara y tu ojo. | Solo tu cámara y tu mirada. |

Показати носієві мови:

- «Por principio.» (8)

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

Зауважень немає. Найменш певний: `Paywall.legalTrial`, запасний варіант «volverán a bloquearse».

Покупка в App Store Connect, окремий рецензент. Опис покупки: було «Controles PRO y looks de película por 7 días», стало «7 días con todo PRO y sus looks de película»: «por» менш звичне в Іспанії, загубилось «todos».

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Prueba todo lo que incluye PRO gratis durante 7 días.» → «Prueba gratis durante 7 días todo lo que incluye PRO.»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Зауважень немає.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
