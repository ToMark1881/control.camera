# Рецензія перекладу: zh-Hant

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 21. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalLifetime` (medium) | 單次購買。不是訂閱，不會續費。 | 單次購買。這不是訂閱，不會自動續訂。 | 續費 is the word of mainland-style texts; Apple in Taiwan and the monthly and yearly texts of this same screen say 續訂. One concept, one term. | https://support.apple.com/zh-tw/118428 (「不想續訂」); Paywall.legalMonthly | Прийнято |
| `Onboarding.features` (medium) | • 每個狀態都可以儲存為新的相機預設集，方便日後使用。⏎• PRO 版提供更多模組。 | • 每組設定都可以儲存為新的相機預設集，方便日後使用。⏎• PRO 版提供更多模組。 | 每個狀態 is a literal "each state": a reader does not know what state is meant. What is saved is a set of settings. | Meaning; own term 設定 in Presets.settingsCount | Прийнято |
| `Editor.saveFailedText` (medium) | 你的編輯仍然保留。請檢查這部 iPhone 的可用空間，然後再試一次。 | 你的編輯內容仍然保留。請檢查這部 iPhone 的可用空間，然後再試一次。 | 編輯 as a bare noun after 你的 first reads as "your editor" (a person). For edits as things Apple in Taiwan writes 編輯內容. | iPhone User Guide zh-tw, title「還原和回復照片編輯內容」(https://support.apple.com/zh-tw/guide/iphone/welcome/ios) | Прийнято |
| `Editor.copyRAWText` (medium) | 在 RAW 上疊加你的編輯。之後仍可運用其完整的動態範圍。 | 在 RAW 上疊加你的編輯內容。之後仍可運用完整的動態範圍。 | 你的編輯 reads as "your editor"; 其 is bookish, and its referent is unclear after the full stop. | iPhone User Guide zh-tw, title「還原和回復照片編輯內容」(https://support.apple.com/zh-tw/guide/iphone/welcome/ios) | Прийнято |
| `Editor.discardTitle` (medium) | 要捨棄編輯嗎？ | 要捨棄編輯內容嗎？ | 捨棄編輯 lacks an object that can be thrown away, it reads as "give up editing". 9 characters, limit 17. | iPhone User Guide zh-tw, title「還原和回復照片編輯內容」(https://support.apple.com/zh-tw/guide/iphone/welcome/ios); iOS pattern 「要捨棄所作更動嗎？」 (Maps.app) | Прийнято |
| `Editor.replaceText` (medium) | 圖庫中的照片會改變。原圖會保留，你可以隨時回復。 | 圖庫中的照片會更新為編輯後的版本。原圖會保留，你可以隨時回復原狀。 | 隨時回復 has no object, and 照片會改變 sounds as if the photo changes by itself. The action the user has to find in Photos is called 回復原狀. | iOS 27 PhotosUICore.framework PXRevertEditAction = 回復原狀 | Прийнято |
| `Editor.startOtherAppText` (medium) | 這張照片已在其他 App 中編輯過。轉盤的調整會疊加在你選擇的風格上。 | 這張照片已在其他 App 中編輯過。轉盤的調整會疊加在你選擇的版本上。 | The two options are the current state and 原圖. The unedited original is not a 風格, so 你選擇的風格 does not match the options and suggests film looks. | Meaning; options Editor.startCurrent and Editor.startOriginal | Прийнято |
| `Editor.startCurrent` (medium) | 目前的風格 | 目前的效果 | Everywhere else in the app 風格 means a film look or a saved look. Here it is how a photo edited in another app looks now. The twin option of the same sheet is already 拍攝時的效果. | Consistency with Editor.startAsShot | Прийнято |
| `Value.focusTap` (medium) | 點一下 | 點一下對焦 | As a value under a title, 點一下 alone reads as an instruction to tap the tile. The full phrase says how focus was set. 5 characters, limit 7. | corp_zh-Hant_0/1.json: 「點一下對焦」 in PóTó Cam, ContentCam, Chromagraph, Lucent, Kadre, Lucenra | Прийнято |
| `Value.daylight` (medium) | 自然光 | 日光 | Taiwan camera menus and Lightroom call this preset 日光. 自然光 is any natural light, shade and overcast included, so it does not stand apart from 陰影 and 陰天 in the same list. The list now also mixes two sources: 陰天 is from cameras (iOS has 多雲), 自然光 is from iOS. Note: iOS 27 Camera itself says 自然光, so if you prefer the iOS set, keep it and change Cloudy to 多雲 instead. | Canon TW https://tw.canon/zh_TW/support/8201844200 ; Sony TW https://helpguide.sony.net/ilc/2320/v1/zh-tw/contents/0410C_white_balance.html ; Adobe TW https://helpx.adobe.com/tw/lightroom-classic/help/image-tone-color.html ; against: iOS 27 CameraUI.framework Chrome.WhiteBalance.Daylight.Title = 自然光 | Прийнято |
| `Library.controlPhotosCount` (medium) | Control %lld 張 | %lld 張以 Control 拍攝 | "Control 12 張" is a telegraphic calque: it does not say that the photos were shot with the app. The wording matches Library.shotWithControl. About 11 CJK widths with a 4-digit number, limit 12. | Grammar; Library.shotWithControl = 以 Control 拍攝 | Прийнято |
| `Paywall.payOnce` (medium) | 一次付清 | 只需付款一次 | In Taiwan 一次付清 is the opposite of 分期付款 (card instalments): it answers "how to pay", not "you pay only once". 6 characters, limit 8. | corp_zh-Hant_0/1.json: dear vanity 「一次付款，永久使用，不是訂閱」 | Прийнято |
| `Editor.resetTitle` (low) | 要重置所有編輯嗎？ | 要重置所有編輯內容嗎？ | The same noun as in the other sheets: 編輯內容. 11 characters, limit 17. | iPhone User Guide zh-tw, title「還原和回復照片編輯內容」(https://support.apple.com/zh-tw/guide/iphone/welcome/ios) | Прийнято |
| `Value.focusLocked` (low) | 鎖定 | 已鎖定 | It is a state, not a command: 鎖定 can be read as "tap to lock". | iOS 27 SafetyMonitorApp "Locked" = 已鎖定 | Прийнято |
| `Paywall.restorePurchases` (low) | 回復購買 | 回復購買項目 | The usual name of this button in Taiwan has the noun 項目, and Paywall.nothingToRestore already says 購買項目. The short 回復 at the top may stay. | corp_zh-Hant_0/1.json: 回復購買項目 in 5 of 6 descriptions with the term (Tinterly, Magic Camera, Aki Cam, Blackout Camera, VivaLens) | Прийнято |
| `Paywall.plansUnavailable` (low) | 方案暫時無法使用。請稍後再試。 | 目前無法取得方案。請稍後再試。 | 方案無法使用 says that the plan does not work, which would worry a subscriber. The prices could not be loaded. | Meaning, note of the string | Прийнято |
| `Library.noAccessText` (low) | Control 會將你拍攝的照片儲存到「照片」。請允許完整取用權限，即可在這裡瀏覽。 | Control 會將你拍攝的照片儲存到「照片」。允許完整取用權限，即可在這裡瀏覽。 | 請… and 即可… do not go together in one sentence: a request and a condition are mixed. | Grammar; 完整取用權限 confirmed in iOS 27 | Прийнято |
| `Onboarding.hint` (low) | 滑動即可即時調整，直到呈現理想的風格。 | 滑動就能即時調整，直到呈現理想的風格。 | 即可即時: the same character twice in a row is awkward to read. | Style | Прийнято |
| `Editor.copyHEICText` (low) | 完成的照片，檔案較小。RAW 會一併保留。 | 成品照片，檔案較小。RAW 會一併保留。 | 完成的照片 is a literal "finished photo" and reads as "the photo that was completed". The ready result is 成品. | Style, literal translation | Прийнято |
| `Editor.copyJPEGText` (low) | 完成的照片，在任何裝置上都能打開。RAW 會一併保留。 | 成品照片，在任何裝置上都能打開。RAW 會一併保留。 | 完成的照片 is a literal "finished photo" and reads as "the photo that was completed". The ready result is 成品. | Style, literal translation | Прийнято |
| `NSCameraUsageDescription` (low) | 用於以全新風格拍攝照片 | 讓你以全新風格拍攝照片 | 用於以… puts two prepositions together and is hard to read in a system alert. | Grammar | Прийнято |

## Що показати носієві мови

- Chrome: у спрощеній китайській 色彩效果, тайванська сторінка Fujifilm не відкрилась
- 泛光 (Bloom): 3 описи застосунків, darktable пише 朦朧光暈
- 面板 (панель)
- 日光 як у камерах, iOS пише 自然光

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- 35mm з ключових слів не взято: застосунок не про формат 35 мм.
- Назви покупок тут повніші (PRO 月訂閱), ніж підписи на екрані (每月).

Показати носієві мови:

- 伽瑪、提升、肩部
- 你的面板
- 單眼 як ключове слово
- 「照片」App: у Гонконгу «相片»

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | 固定常用的轉盤， / 隱藏其餘的。 | 把常用的轉盤放上螢幕， / 其餘的收起來。 |
| 3 | 六種風格，帶有顆粒與光暈。 / 包含在 PRO 中。 | 六種風格，各有色彩與顆粒。 / 解鎖 PRO 即可使用。 |
| 4 | RAW 檔案也可以。 / 原圖始終保留。 | RAW 檔案也可以。 / 原圖永遠保留。 |
| 5 | 沒有 AI 修圖，沒有憑空添加。 | 不用 AI 修圖，也不會無中生有。 |
| 6 | 拖移、交換、放置任何控制項目。 | 拖移任何控制項目，即可移動或交換。 |
| 8 | 不用 AI。 / 刻意如此。 | 不用 AI， / 是刻意的選擇。 |
| 8 | 只有你的相機和你的眼睛。 | 只靠你的相機和你的眼睛。 |

Показати носієві мови:

- Заголовок 8

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalTrial` | 除非你購買 PRO：… 單次付款 | 如要繼續使用，請購買 PRO：… 一次買斷 | ясніше речення, термін уже є на кнопці | Paywall.buyOnce | прийнято |
| `Paywall.legalTrial` | 不收費，也不是訂閱。 | 試用不收費，也不是訂閱。 | немає підмета | редакторське | прийнято |
| `Paywall.trialEndedSubtitle` | 你的 PRO 7 天試用 | PRO 的 7 天試用 | два речення поспіль з «你的» | редакторське | прийнято |

Найменш певний: `Paywall.legalTrial`.

Покупка в App Store Connect, окремий рецензент. Опис покупки: було «7 天內可使用所有 PRO 控制項目和底片風格», стало «所有 PRO 控制項目和底片風格，可使用 7 天»: «7 天內» можна прочитати як строк.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «任一個» → «任何一個»
- «重新鎖定，你的» → «重新鎖定，但你的»
- «如果你已經有 PRO，則不受影響。» → «如果你已經有 PRO，一切照舊。»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Прийнято одну правку в `Paywall.trialActiveSubtitle`:

- «方案會立即生效，而不是等試用結束。» → «方案會立即生效，不會等到試用結束後才開始。». Чому: рецензент (необов’язкове): повніше протиставлення.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
