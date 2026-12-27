# Тексти App Store, версія 1.2.1

Один файл на мову. Перевірка лімітів, назв плівок, посилань і чужих торгових марок: `python3 -B tools/l10n.py store`.
Англійський файл є джерелом: змінився він, треба оновити решту.

## Куди вставляти в App Store Connect

| Файл | Мова в App Store Connect |
| --- | --- |
| en-US | English (U.S.), основна |
| de | German |
| es | Spanish (Spain) **і** Spanish (Mexico): тексти однакові, ключові слова свої в кожній |
| fr | French |
| it | Italian |
| ja | Japanese |
| ko | Korean |
| pl | Polish |
| pt-BR | Portuguese (Brazil) |
| uk | Ukrainian |
| zh-Hans | Chinese (Simplified) |
| zh-Hant | Chinese (Traditional) |

- Група підписок скрізь називається `Control PRO`.
- Support, Marketing і Privacy URL однакові для всіх мов, сторінки англійською.
- App Store у США показує також іспанську (Мексика), французьку, корейську, португальську (Бразилія) й обидві китайські.
  У Польщі й Україні основна мова магазину англійська, польська й українська додаткові.

## Ліміти

Name 30, Subtitle 30, Promotional Text 170, Keywords 100, Description і What's New 4000, назва покупки 30, її опис 45.
Довідка Apple пише про 100 байтів для ключових слів, але на практиці App Store Connect рахує знаки для будь-якої мови
(форум Apple: https://developer.apple.com/forums/thread/705360). Якщо він усе ж відмовить для ja, ko чи zh, прибирати слова з кінця.

## Що правда про застосунок (звірено з кодом 24.12.2026)

- Безкоштовно: витримка, ISO, фокус, баланс білого, EV, контраст, світлі тони, тіні, об’єктив, зум, спалах, ч/б, формат кадру, рамка,
  пресети, JPEG, редактор із тими самими безкоштовними інструментами, крім знімальних (витримка, ISO, фокус, об’єктив, зум, спалах),
  кадрування через Form.
- PRO: шість плівок, зерно, bloom, halation, R/G/B, Gamma, Shoulder, Lift, Chrome, Look, зйомка в HEIC/RAW/ProRAW.
- Редактор відкриває будь-яке фото з медіатеки, також RAW і Live Photo. Live Photo і фото зі спільних альбомів можна зберегти лише копією,
  копія Live Photo стає звичайним фото. Копія RAW як RAW або HEIC потребує PRO, як JPEG безкоштовна.
- Фото з Control відкривається зі своїм стилем (look), рецепти версій 1.0 і 1.1 читаються теж. Баланс білого вже в пікселях, його регулятор
  стоїть на As Shot. З нулями відкриваються копії RAW у HEIC чи JPEG, фото, змінені потім в іншому застосунку, і файли, якими поділилися.
- Панель редактора окрема від панелі камери. Перша сторінка чиста, до регуляторів треба гортати.
- Пресет зберігає стиль і баланс білого, а не витримку, ISO, фокус чи об’єктив.
- Знімати можна офлайн. Редагування фото, оригінал якого лише в iCloud, потребує мережі.
- Не можна писати: «без обробки», «не збирає даних», відео, гістограма, focus peaking, довга витримка (камера iPhone дає близько секунди).
- Чужі торгові марки (Kodak, Portra, Fuji, Leica, Halide, Lightroom, VSCO) не вживати в жодному полі: правило 2.3.7.

## Як підібрано ключові слова

24.12.2026: підказки пошуку App Store і перші 10 результатів у кожній країні (iTunes Search API). Обсягів пошуку тут немає, їх показує Apple Ads.
Слова з назви й підзаголовка в Keywords не повторюємо.

| Країна | Вільніше (багато застосунків до 50 оцінок) | Шукають, але тісно |
| --- | --- | --- |
| en-US | halation, shutter speed, black and white camera, film simulation | photo editor, film camera |
| de | schwarz weiß filter, analog kamera, weißabgleich | fotobearbeitung, retro kamera |
| es / mx | cámara analógica, blanco y negro | editor de fotos, cámara profesional |
| fr | noir et blanc | appareil photo pro, photo argentique, retouche photo |
| it | macchina fotografica, bianco e nero | fotocamera professionale, modificare foto |
| ja | マニュアルカメラ, モノクロ | フィルムカメラ, フィルム風, 写真加工 |
| ko | 수동 카메라, 감성 카메라, 필름 감성 | 필름 카메라, 사진 보정 |
| pl | aparat manualny, aparat analogowy | edycja zdjęć, obróbka zdjęć |
| pt-BR | preto e branco | câmera profissional, câmera analógica |
| uk | ручна камера, фотоапарат, плівкова камера | редактор фото, обробка фото |
| zh-Hans | — | 专业相机, 胶片相机, 手动相机, 单反相机 |
| zh-Hant | 黑白相機 | 手動相機, 專業相機, 底片相機 |

«Довга витримка» майже скрізь вільна, але застосунок її не дає, тому цих слів немає.

## App Review Notes для 1.2 (англійською)

```
Control is a still photo camera with a photo editor. No account or sign-in is needed. Please test the camera on a real iPhone, because it is not available in the simulator.

On first launch, tap "Give camera permission" and "Give gallery permission", then "Go to Camera". Please allow full access to photos, because Library and the editor show only the photos that the app can read. Photos are saved to the photo library.

New in 1.2, the photo editor: on the camera screen tap the photo thumbnail next to the shutter button to open Library, open any photo and tap Edit. The editor opens on a clean page: swipe to see the dials, and turn one to change the photo. Tap Save to keep the result as a copy or to replace the photo. Replace is turned off for Live Photos and for photos from shared albums; they can only be saved as copies. iOS may ask for permission before a photo is replaced. The original can be restored in the Photos app.

How to find the in-app purchases:
1. Take a photo. The full PRO screen with all three plans opens once after the first photo.
2. Or turn the Preset wheel to a film look, for example Portrait 400, in the camera or in the editor. The PRO sheet opens. Tap "All plans" to see every plan.

The Restore button, Privacy Policy and Terms of Use are on both PRO screens.

The app processes photos on the device and does not upload them. It sends anonymous usage statistics through TelemetryDeck, as described in the privacy policy.
```

## Покупка «7-day Trial»

- ID `tomark.controlcamera.pro.trial.7days`, тип Non-Consumable, ціна 0. Назви й описи: останній розділ файлу кожної мови.
- Назва без PRO, бо правило 3.1.1 вимагає вигляд «XX-day Trial».
- Скриншот для рев'ю: `store-screenshots/iap-review/trial-7days.jpg` (папка лише на Mac, не в git).
- Подавати разом із версією, у якій тріал уже є: у 1.2 його немає де показати.

Review Notes самої покупки (англійською):

```
A free 7-day trial of PRO. Non-consumable at price 0, not a subscription. It does not renew or turn into a paid plan, and nothing is charged when it ends.

Where to find it: Library > any photo > Edit > swipe to the dials > turn a dial with the PRO badge, for example Bloom. The button "Try PRO free for 7 days" opens the purchase. The text below the button gives the length of the trial, what locks after it and the prices of the paid plans.
```

## App Review Notes для 1.2.1 (англійською)

```
Control is a still photo camera with a photo editor. No account or sign-in is needed. Please test the camera on a real iPhone, because it is not available in the simulator.

On first launch, tap "Give camera permission" and "Give gallery permission", then "Go to Camera". Please allow full access to photos, because Library and the editor show only the photos that the app can read. Photos are saved to the photo library.

New in 1.2.1, a free 7-day trial of PRO:
- It is the non-consumable in-app purchase "7-day Trial" (tomark.controlcamera.pro.trial.7days) at price 0. It is not a subscription, it does not turn into one, and nothing is charged when it ends.
- To find it, open any photo in Library, tap Edit, swipe to the dials and turn a dial with the PRO badge, for example Bloom. The PRO sheet opens with the button "Try PRO free for 7 days". The text below the button says how long the trial lasts, what locks again after it and what PRO costs then. "All plans" shows the trial next to the three paid plans.
- The trial unlocks the same PRO controls and film looks as the paid plans. The PRO badges disappear as soon as it starts.
- After 7 days the PRO controls and film looks lock again, and the PRO screen opens once with the three paid plans. Photos and presets stay. The trial can be used once per Apple Account and is not offered again.
- The trial comes before the full unlock "PRO Lifetime", a non-consumable in-app purchase. PRO is also offered as monthly and yearly subscriptions.
- To buy PRO while the trial is active, open the first page of the camera screen and tap the yellow "PRO, 7 days left" at the start of the strip with the settings, at the top. The PRO screen opens with the three paid plans, Restore and Redeem Code. This item disappears after a purchase and after the end of the trial.

The photo editor: on the camera screen tap the photo thumbnail next to the shutter button to open Library, open any photo and tap Edit. The editor opens on a clean page: swipe to see the dials, and turn one to change the photo. Tap Save to keep the result as a copy or to replace the photo. Replace is turned off for Live Photos and for photos from shared albums; they can only be saved as copies. iOS may ask for permission before a photo is replaced. The original can be restored in the Photos app.

How to find the in-app purchases:
1. Take a photo. The full PRO screen with the trial and all three paid plans opens once after the first photo.
2. Or turn the Preset wheel to a film look, for example Portrait 400, in the camera or in the editor. The PRO sheet opens. Tap "All plans" to see every plan.

The Restore button, Privacy Policy and Terms of Use are on both PRO screens.

The app processes photos on the device and does not upload them. It sends anonymous usage statistics through TelemetryDeck, as described in the privacy policy.
```
