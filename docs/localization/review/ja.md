# Рецензія перекладу: ja

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 20. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Onboarding.description` (high) | カメラコントロールのモジュールとエフェクトのプリセットで、自分だけの表現を作れます。 | カメラの操作モジュールとエフェクトのプリセットで、自分だけの表現を作れます。 | カメラコントロール is the Japanese name of the hardware button of iPhone 16 and later. On the first screen the sentence reads as modules for that button. | iOS 27: “Camera Control” = カメラコントロール; https://support.apple.com/ja-jp/guide/iphone/welcome/ios (カメラコントロールを使用する) | Прийнято |
| `Control.form` (medium) | 縦横比 | アスペクト比 | iOS Camera and Photos call this control アスペクト比, not 縦横比. Photo apps do the same (22 of 224 App Store texts against 2). 6 characters, fits the limit of 7. | iOS 27: CameraUI.axbundle ASPECT_RATIO_BUTTON_LABEL, PhotosUIFramework.axbundle crop.aspectratio; ../gl/corp_ja_0.json, corp_ja_1.json | Прийнято |
| `Control.grainSize` (medium) | 粒子サイズ | グレインサイズ | The amount is グレイン, but its size is 粒子サイズ: two words for one thing, so the two tiles do not look related. 7 characters, exactly the limit; グレイン粒度 (6) is the fallback, 粒度 is what Fujifilm calls the size inside グレイン・エフェクト. | iOS 27: PhotosUIEdit.framework PHOTOEDIT_STYLES_GRAIN_LABEL = グレイン; https://fujifilm-dsc.com/ja/manual/x-t5/menu_shooting/image_quality_setting/index.html | Прийнято |
| `Onboarding.title` (medium) | ようこそ⏎%@へ | %@へ⏎ようこそ | へ after the name leaves the sentence hanging at the end of the second line. The Japanese order is 〜へようこそ. The code finds the name by its text to color it, so it may be in the first line. | Japanese word order; OnboardingViewController.setupLabels | Прийнято |
| `Paywall.payOnce` (medium) | 1回払い | 支払いは1回のみ | 1回払い is the credit card term for paying in one installment, as opposed to 分割払い. Here the point is that no more payments follow. 8 characters, fits. | https://www.smbc-card.com/nyukai/magazine/knowledge/credit_hikiotoshi.jsp | Прийнято |
| `Paywall.allPlansLifetime` (medium) | 全プラン・買い切り %@ | 全プラン（買い切り %@） | ・ joins equal items, so the line reads as “all plans and lifetime for %@”, as if the price was for everything. Brackets tie the price to the lifetime plan. Fits the limit of 15. | Use of 中黒: joins parallel items | Прийнято |
| `Paywall.gateUnlocks` (medium) | PROでは、%1$lldのコントロールと%2$lldのフィルムルック、今後追加されるすべてのPROコントロールが使えます。 | PROでは、%1$lld種類のコントロールと%2$lld種類のフィルムルック、今後追加されるすべてのPROコントロールが使えます。 | The counter is missing: a bare digit + の before コントロール / フィルムルック reads as unfinished Japanese. The usual form is N種類の. | Japanese counters; ../gl/corp_ja_0.json, corp_ja_1.json (種類の in 30 texts) | Прийнято |
| `Paywall.gateUnlocksMore` (medium) | PROでは、さらに%1$lldのコントロールと%2$lldのフィルムルック、今後追加されるすべてのPROコントロールが使えます。 | PROでは、さらに%1$lld種類のコントロールと%2$lld種類のフィルムルック、今後追加されるすべてのPROコントロールが使えます。 | The counter is missing: a bare digit + の before コントロール / フィルムルック reads as unfinished Japanese. The usual form is N種類の. | Japanese counters; ../gl/corp_ja_0.json, corp_ja_1.json (種類の in 30 texts) | Прийнято |
| `Paywall.subtitle` (medium) | パネルで使える%1$lldのPROコントロールと%2$lldのフィルムルック。今後追加されるPROコントロールもすべて使えます。 | パネルで使える%1$lld種類のPROコントロールと%2$lld種類のフィルムルック。今後追加されるPROコントロールもすべて使えます。 | The counter is missing: a bare digit + の before コントロール / フィルムルック reads as unfinished Japanese. The usual form is N種類の. | Japanese counters; ../gl/corp_ja_0.json, corp_ja_1.json (種類の in 30 texts) | Прийнято |
| `Editor.copyHEICText` (medium) | 容量の小さい完成写真です。RAWも一緒に残ります。 | 仕上がった写真を小さいファイルサイズで保存します。RAWも一緒に残ります。 | 完成写真 is an established word for pictures of a completed building or work (工事の完成写真), not for a finished edit of a photo. | https://www.pref.saitama.lg.jp/documents/280018/4-4-1.pdf | Прийнято |
| `Editor.copyJPEGText` (medium) | どこでも開ける完成写真です。RAWも一緒に残ります。 | 仕上がった写真を、どこでも開ける形式で保存します。RAWも一緒に残ります。 | 完成写真 is an established word for pictures of a completed building or work (工事の完成写真), not for a finished edit of a photo. | https://www.pref.saitama.lg.jp/documents/280018/4-4-1.pdf | Прийнято |
| `Editor.tryAgain` (medium) | やり直す | 再試行 | The editor uses やり直す for Redo. On a sheet about unsaved edits it can be read as “do the edits over again”. 再試行 is the iOS word for a repeated attempt and has one meaning. | iOS 27: “Retry” = 再試行 (AMSEngagementViewService.app DEFAULT_ERROR_BUTTON); “Redo” = やり直す | Прийнято |
| `Library.controlPhotosCount` (medium) | Controlで%lld枚 | Controlの写真%lld枚 | Controlで%lld枚 has no verb or noun to go with で and reads as cut off. The new text matches 写真%lld枚 on the same line. It is 14 characters with a three-digit number against 12, but 7 of them are the narrow Latin letters of Control, so it takes less room than 12 Japanese characters. Check it on the screen. | Japanese grammar; Library.photosCount | Прийнято |
| `Paywall.subscribeMonthly` (low) | 登録 — %@/月 | 月額%@で登録 | 登録 alone also means to register an account, and App Store texts often promise アカウント登録不要. iOS writes サブスクリプションに登録, which is over the limit here (17 of 15 without the price). 月額 makes it a subscription and fits. | iOS 27: StoreKitUISceneService.app ACTION_SUBSCRIBE; ../gl/corp_ja_0.json, corp_ja_1.json | Прийнято |
| `Paywall.subscribeYearly` (low) | 登録 — %@/年 | 年額%@で登録 | The same as Paywall.subscribeMonthly: 登録 alone also means to register an account, the full iOS wording does not fit, 年額 makes the meaning clear. | iOS 27: StoreKitUISceneService.app ACTION_SUBSCRIBE; ../gl/corp_ja_0.json, corp_ja_1.json | Прийнято |
| `Editor.replaceText` (low) | ライブラリの写真が変わります。オリジナルは残るので、いつでも元に戻せます。 | ライブラリの写真が変わります。オリジナルは残り、いつでもオリジナルに戻せます。 | 元に戻す reads as undo. The note asks for the action of Photos, and it is called オリジナルに戻す. | iOS 27: “Revert to Original” = オリジナルに戻す | Прийнято |
| `Editor.startTitle` (low) | 編集の開始点 | どの状態から編集しますか? | 開始点 is a point on a line or a timeline. Over the options 撮影時のまま / 調整なしのオリジナル / 現在のルック a native text asks which state to edit from. 13 characters, fits 17. | Japanese usage; question titles as in the other sheets of the editor | Прийнято |
| `Editor.originalHint` (low) | 編集の開始点を選びます | どの状態から編集を始めるかを選びます | Goes with Editor.startTitle: 開始点 is literal. | Japanese usage | Прийнято |
| `Library.noAccessTitle` (low) | 写真へのアクセスを許可 | “写真”へのアクセスを許可 | The note asks for the name of the system app. The text right under it writes “写真” in quotes, the title has the common word. | Library.noAccessText, Editor.editedInPhotos: “写真” | Прийнято |
| `Presets.hint` (low) | 名前をタップして変更・左にスワイプして削除 | 名前をタップして変更、左にスワイプして削除 | ・ joins words, not clauses, and here 変更・左 reads together. A comma separates the two actions. 21 characters, fits 26. | Use of 中黒: joins parallel words | Прийнято |

## Після перевірки на екрані (етап 5)

- `Control.grainSize`, `Control.managePresets`: ті самі слова, але з дозволеним другим рядком: на плитці вони обрізались.

## Що показати носієві мови

- ショルダー (Shoulder): японського джерела не знайдено
- ブルーム閾値: iOS і darktable пишуть しきい値, але це довше за ліміт
- 昼光 і 白熱灯 як в iOS, darktable пише 太陽光 і 白熱電球

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- Прибрано 一眼レフ (дзеркалка) з ключових слів: застосунок нею не є.
- PRO 1か月 і PRO 1年 лишились такими, як на екрані покупки.

Показати носієві мови:

- ダイヤルを自由に配置。RAW、フィルムルック、写真編集 (підзаголовок)
- フィルムルック для людей, які не знімають
- 粒子 як ключове слово, у застосунку グレイン

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | 使うダイヤルを並べて、 / 残りは隠す。 | 使うダイヤルを並べて、 / 残りは隠せます。 |
| 2 | シャッターも / ISOもピントも / 思いのまま。 | シャッターも / フォーカスも / ISOも自由自在。 |
| 3 | グレインとハレーションが効いた6種類。 / PROで使えます。 | 色もグレインも異なる6種類。 / PROで使えます。 |
| 5 | AIによる加工なし。作り足しもなし。 | AIによる加工なし。描き足しもなし。 |
| 8 | あなたのカメラと、あなたの目だけ。 | カメラと、あなたの目だけ。 |

Показати носієві мови:

- Заголовки 2 і 5

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalTrial` | 料金はかからず… | トライアルに料金はかからず… | без підмета читається, що безкоштовний сам PRO | support.apple.com/ja-jp/118428 | прийнято |
| `Paywall.legalTrial` | 7日が過ぎると | 7日間が過ぎると | 7日 може означати сьоме число | інші рядки | прийнято |

Найменш певний: `Paywall.legalTrial`.

Покупка в App Store Connect, окремий рецензент. Опис покупки: було «すべてのPROコントロールとフィルムルックを7日間», стало «すべてのPROコントロールとフィルムルックが7日間使えます»: ціле речення замість обірваного.

`Paywall.trial` і назва покупки: «7日間トライアル» → «7日間お試し». Так назву пише Apple в правилі 3.1.1 (developer.apple.com/jp/app-store/review/guidelines), другий рецензент підтвердив: トライアル частіше означає підписку. `legalTrial` і `trialEndedSubtitle` теж тепер з お試し.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «すべてのPROコントロール、6種類のフィルムルック、HEIC、RAW、ProRAWでの撮影（対応するiPhoneのみ）を使えます。» → «すべてのPROコントロールと6種類すべてのフィルムルックが使え、HEIC、RAW、ProRAWでの撮影（対応するiPhoneのみ）もできます。»
- «ダイヤルを回して» → «ダイヤルをどれか回して»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Прийнято одну правку в `Paywall.trialActiveSubtitle`:

- «プランはお試し終了後ではなく、すぐに開始されます。» → «プランはお試し終了後ではなく、購入後すぐに開始されます。». Чому: рецензент (необов’язкове): зрозуміло, що відлік від покупки.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
