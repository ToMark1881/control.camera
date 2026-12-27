# Рецензія перекладу: zh-Hans

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 18. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Control.lift` (high) | 提升 | 暗部提升 | “提升”单独出现时不知道提升什么，像是“增强画质”。这个控件抬高黑位，中文调色界面中 Lift 对应“暗部”。4 个字，未超限。若更想强调效果，可用“褪色”（语料中 13 款相机 App 使用）。 | https://sspai.com/post/69656 “暗部（Lift）”; https://www.blackmagicdesign.com/cn/products/davinciresolve/color “暗部、中灰和亮部” | Прийнято |
| `Control.chrome` (high) | Chrome | 色彩效果 | 未翻译的 Chrome 在中文界面里会被读成浏览器，且不在必须保留拉丁字母的名单中。富士简体中文说明书把 Color Chrome Effect 译为“色彩效果”（加深容易高度饱和的颜色）。4 个字，未超限。 | https://fujifilm-dsc.com/zhs/manual/x-t5/menu_shooting/image_quality_setting/index.html | Другий рецензент вибрав 色彩效果: так ефект названо в китайських інструкціях Fujifilm. |
| `Editor.startCurrent` (medium) | 当前风格 | 当前效果 | 这里指照片在其他 App 中编辑后的样子，可能只是裁剪或调亮，并不是“风格”（App 中“风格”专指胶片风格和已保存的预设）。同类选项已译为“拍摄时的效果”。 | 内部一致性：Editor.startAsShot | Прийнято |
| `Editor.startOtherAppText` (medium) | 这张照片已在其他 App 中编辑过。拨盘的调整会叠加在你选择的风格上。 | 这张照片曾在其他 App 中编辑过。拨盘的调整会叠加在你选择的效果上。 | 选项是“当前效果”和“原片”，原片不是一种“风格”。与 Editor.startCurrent 一起修改；“已…过”语义重复，改为“曾…过”。 | 内部一致性：Editor.startCurrent, Editor.startAsShot | Прийнято |
| `Value.asShot` (medium) | 拍摄时的设定 | 原照设置 | “拍摄时的设定”是解释而不是术语，且“设定”与全 App 使用的“设置”不一致。Adobe 简体中文的白平衡选项 As Shot 即“原照设置”，更短。 | https://helpx.adobe.com/cn/lightroom-classic/help/image-tone-color.html | Прийнято |
| `Library.controlPhotosCount` (medium) | Control %lld 张 | %lld 张 Control 照片 | “Control 12 张”缺少中心语，不成句。改后与“%lld 张照片”句式一致，也与“No Control photos”的含义对应。三位数时约 10 个汉字宽，未超限。 | 汉语语法：数量短语需要中心语；Library.photosCount | Прийнято |
| `Editor.copyRAWText` (medium) | 在 RAW 上叠加你的编辑。以后仍可利用其完整的动态范围。 | 包含你的编辑的 RAW 文件。以后仍可利用其完整的动态范围。 | 原文描述副本是什么，译文“在 RAW 上叠加你的编辑”读起来像让用户执行的操作，也与 HEIC、JPEG 两条的“成品照片，…”句式不一致。 | 内部一致性：Editor.copyHEICText, Editor.copyJPEGText | Прийнято |
| `Editor.cropAccessibilityHint` (medium) | 向上或向下轻扫可缩放。使用操作可移动照片。 | 向上或向下轻扫可缩放。使用“操作”可移动照片。 | “使用操作可移动照片”不通顺，朗读时听不出“操作”是旁白的功能名。加引号，并保留 iOS 的用词。 | iOS 27: Actions = 操作（Game Center.axbundle）；旁白转子中的写法未能在 Apple 页面确认 | Прийнято |
| `Onboarding.features` (medium) | • 每个状态都可以保存为新的相机预设，方便以后使用。⏎• PRO 版提供更多模块。 | • 每种设置组合都可以保存为新的相机预设，方便以后使用。⏎• PRO 版提供更多模块。 | “每个状态”是 each state 的直译，用户不知道是什么状态。这里指控件当前的一组值。 | 直译；术语表中 preset = 一组已保存的值 | Прийнято |
| `Library.noAccessText` (medium) | Control 会将你拍摄的照片存储到“照片”。请允许完全访问，以便在这里浏览。 | Control 会将你拍摄的照片保存到“照片”。请允许完全访问，以便在这里浏览。 | iOS 27 使用“保存到“照片””，App 其他各处也用“保存”，只有两处用“存储”。 | iOS 27: Save to Photos = 保存到“照片”（QuickLook.framework, ScreenshotServicesService.app） | Прийнято |
| `NSPhotoLibraryUsageDescription` (medium) | 用于存储你的照片、在图库中显示并进行编辑 | 用于保存你的照片、在图库中显示并进行编辑 | 同上：“存储”与全 App 的“保存”以及 iOS 27 不一致。 | iOS 27: Save to Photos = 保存到“照片”; Save = 保存 | Прийнято |
| `Paywall.legalLifetime` (low) | 一次性购买。不是订阅，不会续费。 | 一次性购买。不是订阅，不会自动续订。 | 同一位置的月付和年付说明用“自动续订”，这里却用“续费”。同一概念应使用同一术语。 | 内部一致性：Paywall.legalMonthly, Paywall.legalYearly；App Store 描述中“一次性购买，不会自动续订” | Прийнято |
| `Paywall.subtitle` (low) | %1$lld 个可用于面板的 PRO 控件和 %2$lld 种胶片风格，还包括今后新增的所有 PRO 控件。 | 包含 %1$lld 个 PRO 控件和 %2$lld 种胶片风格，以及今后新增的所有 PRO 控件。 | “个可用于面板的 PRO 控件”定语堆叠，整句没有主语和谓语，“还包括”无所承接。改后与 Paywall.gateUnlocks 句式一致；省略了“面板”，标题下无需说明。 | 内部一致性：Paywall.gateUnlocks | Прийнято |
| `Editor.discardTitle` (low) | 放弃编辑？ | 放弃更改？ | “放弃编辑”也可理解为“不编辑了”。iOS 编辑照片时的同一确认使用“放弃更改”。 | iOS 27: Discard Changes = 放弃更改（ContactsUI.framework PHOTO_EDITING_DISCARD_CONFIRM） | Прийнято |
| `Editor.replaceText` (low) | 图库中的照片会改变。原片会保留，你可以随时复原。 | 图库中的照片会更新为编辑后的版本。原片会保留，你可以随时复原。 | “照片会改变”含糊，没有说明变成什么。 | 表达不明确 | Прийнято |
| `Editor.startShotText` (low) | Control 记得这张照片的拍摄设置。 | Control 保留了这张照片的拍摄设置。 | “记得”是 remembers 的直译，拟人化，不符合 iOS 的语气。 | 直译 | Прийнято |
| `Onboarding.description` (low) | 用相机控件模块和效果预设，打造全新的视觉风格。 | 用可自定义的相机控件模块和效果预设，打造全新的视觉风格。 | 漏译 custom，而可自定义正是这个 App 的卖点。 | 与英文原文对照 | Прийнято |
| `Onboarding.galleryPermission` (low) | 允许访问照片 | 允许访问“照片” | 指系统 App 时，图库页面的同一句话带引号（Library.noAccessTitle），iOS 也给 App 名称加引号。 | 内部一致性：Library.noAccessTitle；iOS 27: 保存到“照片” | Прийнято |

## Що показати носієві мови

- 色彩效果 (Chrome): хто не знає Fujifilm, прочитає як «колірний ефект»
- 泛光阈值 (Bloom Level), 风格 як назва регулятора, 肩部 (Shoulder): джерело слабке або його немає
- 阴天 як у камерах, iOS пише 多云
- 使用“操作”: назву пункту VoiceOver не перевірено

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- 单反 у ключових словах лишилось: ним шукають ручні камери, хоч iPhone не дзеркалка.
- Назви покупок тут повніші (PRO 月度订阅), ніж підписи на екрані (每月).

Показати носієві мови:

- 伽马、暗部提升、肩部和色彩效果
- 泛光 (Bloom)
- 你的面板

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | 固定常用的拨盘， / 隐藏其余的。 | 放上常用的拨盘， / 隐藏不用的。 |
| 3 | 六种风格，带颗粒与光晕。 / 包含在 PRO 中。 | 六种风格，各有色彩与颗粒。 / 包含在 PRO 中。 |
| 5 | 没有 AI 修图，没有凭空添加。 | 不用 AI 修图，不凭空添加内容。 |
| 6 | 拖动、交换、放置任意控件。 | 拖移、交换、放置任意控件。 |
| 8 | 只有你的相机和你的眼睛。 | 只有你的相机和你的眼光。 |

Показати носієві мови:

- «有意为之» (8)
- Заголовок 5: рецензент радив інший, лишили коротший

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.startTrial` | 免费试用 PRO 7 天 | PRO 免费试用 7 天 | «PRO 7» читається як назва моделі | редакторське | прийнято |
| `Paywall.trialEndedSubtitle` | 你的 PRO 7 天试用 | 你的 7 天 PRO 试用 | те саме | редакторське | прийнято |
| `Paywall.legalTrial` | 一次性 %3$@ | 一次付清 %3$@ | термін уже є в payOnce | Paywall.payOnce | прийнято |

Найменш певний: `Paywall.startTrial`.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «现在可以免费试用 PRO 的全部功能 7 天。» → «现在，你可以免费试用 PRO 的全部功能，为期 7 天。»
- «重新锁定，你的» → «重新锁定，但你的»
- «如果你已拥有 PRO，则不受影响。» → «如果你已开通 PRO，一切照旧。»
