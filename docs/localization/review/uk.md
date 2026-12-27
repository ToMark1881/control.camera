# Рецензія перекладу: uk

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 26. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Editor.startOriginalText` (high) | Починає з фото, яким його зняли. | За основу береться фото без жодних змін. | Broken grammar: «з фото, яким його зняли» lacks the correlative «таким» («таким, яким»), and the relative clause is attached to a genitive. The option is about the photo without the edit of the other app, so it can be said directly. | Grammar: correlative pair «такий, який» | Прийнято |
| `Editor.cropHint` (high) | Тягніть, щоб посунути; зведіть пальці, щоб змінити масштаб | Перетягуйте фото, масштабуйте щипком | «Зведіть пальці» means only pinch in, that is zoom out; the gesture works both ways. «Щипок» covers both and the hint gets shorter. | https://support.apple.com/uk-ua/guide/iphone/iph0f3ebb1dd/ios («розведіть чи зведіть пальці», «щипніть екран, щоб збільшити масштаб»); iOS 27 AssistiveTouch.app PINCH = «Щипок»; Ovrlay in corp_uk («масштабуйте щипком») | Прийнято |
| `Editor.cropAccessibilityHint` (medium) | Змахніть вгору або вниз, щоб змінити масштаб. Дії посувають фото. | Проведіть пальцем угору або вниз, щоб змінити масштаб. Щоб посунути фото, виберіть дію. | VoiceOver says «Проведіть» for a swipe, not «Змахніть». «Дії посувають фото» is a literal translation that does not tell the user what to do. | iOS 27 VoiceOverTouch.app adjustable.instructions, MobileCal.axbundle, HeadphoneProxService.app: Swipe = «Проведіть»; https://support.apple.com/uk-ua/guide/iphone/iph75e97af9b/ios | Прийнято |
| `Editor.swipeHint` (medium) | Змахніть, щоб відкрити інструменти | Проведіть, щоб відкрити інструменти | iOS calls the swipe «Проведіть»; onboarding in this app also says «Проведіть». One gesture needs one word. | iOS 27 VoiceOverTouch.app adjustable.instructions, MobileCal.axbundle, HeadphoneProxService.app: Swipe = «Проведіть»; https://support.apple.com/uk-ua/guide/iphone/iph75e97af9b/ios | Прийнято |
| `Presets.hint` (medium) | Торкніть: перейменувати · Змахніть вліво: видалити | Торкніть: перейменувати · Проведіть вліво: видалити | iOS calls the swipe «Проведіть вліво», and Onboarding.hint uses «Проведіть» too. A sentence with «щоб» does not fit into 52 characters, so the short form with colons stays. | iOS 27 AccessibilitySharedSupport COMMAND_SwipeLeft = «Провести вліво»; VoiceOverTouch.app rotor.text.selection.hint | Прийнято |
| `Editor.crop` (medium) | Обітнути | Область обтинання | It is the label of an area, not of a button: the verb «Обітнути» makes VoiceOver announce an action that does not happen on a double tap. | iOS 27 NTKParmesanFaceBundleCompanion PARMESAN_AX_CROP_AREA_LABEL, ScreenshotServicesService.app «область обтинання» | Прийнято |
| `Editor.startCleanText` (medium) | Усі регулятори на нулі, без пресета. | Усі регулятори на нулі, без пресету. | Genitive of «пресет» as an abstract notion (a set of values) takes -у. | darktable uk.po: «пресету» in every genitive, never «пресета»; Haze Cam in corp_uk («плоского пресету») | Прийнято |
| `Editor.copyFormatText` (medium) | Новий %@ поруч із цим фото. Це фото залишиться як є. | Нове фото %@ поруч із цим. Це фото не зміниться. | «Залишиться як є» is colloquial and a calque of «останется как есть». «Новий HEIC» also has no noun, while the text for Live Photo says «фото %@». | Usage; same pattern as Editor.copyLiveFormatText | Прийнято |
| `Editor.copyText` (medium) | Нове фото поруч із цим. Це фото залишиться як є. | Нове фото поруч із цим. Це фото не зміниться. | «Залишиться як є» is colloquial and a calque of «останется как есть». | Usage | Прийнято |
| `Editor.copyLiveFormatText` (medium) | Нерухоме фото %@ поруч із цим. Live Photo збереже рух. | Статичне фото %@ поруч із цим. Live Photo збереже рух. | iOS calls the still from a Live Photo «статичне фото» (or «стоп-кадр»), not «нерухоме фото». | iOS 27 PhotosUIPrivate PLUGIN_DISABLES_LIVE_PHOTO_MESSAGE («статичного фото»); PhotosUICore «Дублювати як стоп-кадр» | Прийнято |
| `Editor.copyLiveText` (medium) | Нерухоме фото поруч із цим. Live Photo збереже рух. | Статичне фото поруч із цим. Live Photo збереже рух. | iOS calls the still from a Live Photo «статичне фото» (or «стоп-кадр»), not «нерухоме фото». | iOS 27 PhotosUIPrivate PLUGIN_DISABLES_LIVE_PHOTO_MESSAGE («статичного фото»); PhotosUICore «Дублювати як стоп-кадр» | Прийнято |
| `Editor.copyRAWText` (medium) | RAW із вашими змінами поверх. Згодом можна повернутися до його повного діапазону. | RAW, до якого додано ваші зміни. До повного динамічного діапазону можна повернутися згодом. | «Діапазон» alone does not say which range. «Із вашими змінами поверх» is word for word and breaks off without a noun. | darktable uk manual and the package glossary: «динамічний діапазон» | Прийнято |
| `Editor.saveFailedText` (medium) | Ваші зміни досі тут. Перевірте вільне місце на цьому iPhone і спробуйте ще раз. | Зміни не втрачено. Перевірте вільне місце на цьому iPhone і спробуйте ще раз. | «Ваші зміни досі тут» is a literal translation of “still here”; «досі» suggests that they should have gone. | Usage | Прийнято |
| `Control.replace` (medium) | Змінити модуль | Замінити модуль | The button puts another module in this place. «Змінити модуль» means to modify the same one. | iOS 27 Preferences: Replace = «Замінити»; meaning of the verbs | Прийнято |
| `Onboarding.features` (medium) | • Кожен стан можна зберегти як новий пресет камери, щоб скористатися ним згодом.⏎• Більше модулів у версії PRO. | • Поточні налаштування можна зберегти як новий пресет камери, щоб скористатися ним згодом.⏎• Більше модулів у версії PRO. | «Кожен стан» is literal and unclear: state of what. The preset keeps the settings. | Usage; Presets.settingsCount already says «налаштування» | Прийнято |
| `Paywall.payOnce` (medium) | платите раз | одноразово | «Платите раз» is colloquial next to the neutral «на місяць». The legal text of the same plan already says «Одноразова покупка». | App Store descriptions in corp_uk: «одноразова покупка» (Aki Cam, Sill, Doree, StarNight) | Прийнято |
| `Value.lensWide` (medium) | Ширококутна | Ширококутний | Agreement: the title of the tile is «Об’єктив» (masculine), the value is feminine. Change together with Ultra Wide and Front. iOS uses the feminine only with the noun «камера»; if the values are to stay feminine, the title has to be «Камера». | Agreement; iOS 27 PhotosUICore PXInfoPanelLCDWideCamera = «Ширококутна камера»; Halvi in corp_uk («ширококутний і телеоб’єктив») | Прийнято |
| `Value.lensUltraWide` (medium) | Надширока | Надширокий | Agreement with the title «Об’єктив». The full «Надширококутний» (15) is over the limit of 12. | Agreement; corp_uk: «від надширокого до телевика»; iOS 27 «Надширококутна камера» | Прийнято |
| `Value.lensFront` (medium) | Передня | Фронтальний | Agreement with the title «Об’єктив»: a set with Wide and Ultra Wide. Keep «Передня» if the other two stay feminine. | Agreement; corp_uk: «фронтальний об’єктив» | Прийнято |
| `Control.whiteBalance` (low) | Колірна темп. | Температура | The abbreviation «темп.» is read by VoiceOver as «темп» (pace), because the title is also the label of the tile. The full word fits into 12 characters. | darktable uk.po: temperature = «Температура»; full term «колірна температура»: https://cam.start.canon/uk/C021/manual/html/UG-04_Shooting_0250.html | Прийнято |
| `Value.fluorescent` (low) | Люм. лампа | Флуор. лампа | «Люм.» is hard to recognise. iOS, Canon and Sony shorten or write «флуор…»; only Nikon has «люм. лампою». The full «Люмінесцентна» (13) and «Флуоресцентне» (13) are over the limit. | iOS 27 CameraUI = «Флуоресцентне»; https://cam.start.canon/uk/C021/manual/html/UG-04_Shooting_0250.html («Флуор. лампи»); https://helpguide.sony.net/ilc/2320/v1/uk/contents/0410C_white_balance.html | Прийнято |
| `Feedback.title` (low) | Чи зручно вам у Control? | Чи зручно вам користуватися Control? | «Зручно у Control» sounds like comfort inside a place; the verb makes it a question about the app. | Usage | Прийнято |
| `Library.controlPhotosCount` (low) | %lld із Control | %lld фото з Control | «12 із Control» is a fragment without a noun, while the neighbouring «%lld фото» has one. «Фото» does not change with the number. Fits into 24 characters up to 999 999. | Same pattern as Library.photosCount and Library.emptyControlTitle | Прийнято |
| `Editor.startCurrentText` (low) | Зберігає зміни, зроблені у Фотографіях. | Зміни, внесені у Фотографіях, збережуться. | The sentence has no subject («Зберігає» – who?), and changes are «вносять», not «роблять». | https://support.apple.com/uk-ua/guide/iphone/iphb08064d57/ios («зміни, внесені у фотографії») | Прийнято |
| `Editor.originalHint` (low) | Вибирає, з чого починається редагування | Дає змогу вибрати, з чого почати редагування | «Вибирає» without a subject sounds as if the app chooses by itself. | Usage | Прийнято |
| `Onboarding.hint` (low) | Проведіть, щоб змінювати на ходу, доки не отримаєте потрібний стиль. | Проводьте пальцем і змінюйте значення на ходу, доки не отримаєте потрібний стиль. | Aspect clash: one completed «проведіть» with a repeated «змінювати», and «змінювати» has no object. | Aspect of the verb; iOS 27 CameraEditKitFramework filter.adjustable.instructions («Проводьте пальцем…, щоб обирати фільтри») | Прийнято |

## Після перевірки на екрані (етап 5)

- `Control.arrange`: Упорядкувати → Змінити порядок. На плитці дока назва обрізалась («Упорядкув…»); нова назва в парі зі «Зберегти порядок».
- `Value.lensWide`: Ширококутний → Широкий: не влазило на плитку. Пара до «Надширокий».

## Що показати носієві мови

- Плече (Shoulder): українського джерела не знайдено, darktable пише «верхня частина кривої»
- Chrome латиницею
- Світлі тони як у darktable, в iOS «Висвітлення»
- Пресет: в iOS «Набір параметрів»
- інструмент (control) і регулятор (dial): вибір наш

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- «Кнопка спуску» лишилась: так кажуть фотографи, у глосарії «Затвор».
- «Кадрувати» лишилось, в iOS і застосунку «Обтинання».

Показати носієві мови:

- Свої регулятори, RAW і плівка (підзаголовок)
- плівкові стилі
- Плече й Підйом як назви регуляторів

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | Залиште свої регулятори. / Решту приховайте. | Тримайте під рукою свої регулятори. / Решту приховайте. |
| 3 | Шість стилів із зерном і ореолом. / Входять у PRO. | Шість стилів зі своїм кольором і зерном. / Входять у PRO. |
| 7 | Без акаунта. Без вивантаження фото. | Без облікового запису й вивантаження фото. |
| 8 | Лише ваша камера і ваше око. | Лише ваша камера й ваше око. |

Показати носієві мови:

- «Складіть свою панель.» (6)

## Перед релізом 1.2 (етап 7)

- `Control.arrange` «Змінити порядок»: окремий рецензент підтвердив, так iOS перекладає Reorder.
- `Value.lensWide` «Широкий»: лишили. Рецензент радив ще «Основний», як в iOS.

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.startTrial` | Спробувати PRO 7 днів безкоштовно | Спробувати 7 днів безкоштовно | 33 символи за ліміту 30 | iOS 27 «Спробувати безкоштовно» | прийнято |
| `Paywall.trial` | 7 днів на пробу | 7-денний пробний період | усталена назва | iOS 27 StoreKit MODE_FREE | прийнято |
| `Paywall.trialEndedSubtitle` | Ваші 7 пробних днів PRO завершилися. | Ваш 7-денний пробний період PRO завершився. | один термін | те саме | прийнято |

Пізніше `Paywall.startTrial` змінено на «PRO безкоштовно на 7 днів» (25 символів): у назві має бути PRO. Окремий рецензент (не носій мови) підтвердив; дієслова немає, бо з ним і PRO, і строк не вміщаються в 30 символів.

Покупка в App Store Connect, окремий рецензент. Опис покупки: було «PRO-інструменти та плівкові стилі на 7 днів», стало «Усі PRO-інструменти та стилі на 7 днів»: загубилось «Усі», тріал здається неповним.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Вам доступні» → «На цей час вам доступні»
- «RAW та ProRAW» → «RAW і ProRAW»
- «Це не підписка, і після 7 днів нічого не спишеться. PRO знову заблокується, а фото й пресети залишаться з вами.» → «Це не підписка: коли 7 днів минуть, кошти не спишуться. Після цього PRO знову заблокується, а ваші фото й пресети залишаться.»
- «поверніть будь-який» → «покрутіть будь-який»
- «скористатися один раз» → «скористатися лише один раз»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Зауважень немає.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
