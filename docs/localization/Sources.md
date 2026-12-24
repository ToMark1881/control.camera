# Джерела термінів і стиль мов

Рішення щодо термінів: [glossary.csv](glossary.csv). Процес: скіл `localization`. Перевірено 24.12.2026.

## Як читати глосарій

- `rule`: `keep` не перекладаємо; `apple` слово з iOS 27; `domain` слово фотографів (камери, фоторедактори, App Store),
  бо в iOS його немає або воно значить інше; `app` наше власне слово.
- `key`: рядок каталогу, який має збігатися з терміном. Це перевіряє `python3 tools/l10n.py check`.
- `open`: мови, де термін ще сумнівний: одне джерело, джерела розходяться або коротка форма наша. `all` означає всі.
  Їх першими показуємо носієві мови.
- Усі терміни пройшли рецензію етапу 4 (24.12.2026): [review](review). Носій мови їх ще не бачив.
- Невидимий пробіл U+200B і м’який перенос U+00AD (з дефісом, для німецької) у глосарій не пишемо, лише в каталог. Місце для нього в `source / note`.

## Звідки взято

1. **Рядки iOS 27**: `python3 tools/l10n.py apple "White Balance"`. Назва бандла в `source / note` показує, з якого екрана слово.
   Бразильська португальська лежить там як `pt` або `pt_BR`.
2. **Посібник iPhone**, розділ Camera basics: `https://support.apple.com/<de-de|…|zh-tw>/guide/iphone/iph263472f78/ios`
3. **Посібники камер**
   - Sony ILCE-6700, без pt-BR: `https://helpguide.sony.net/ilc/2320/v1/<de|es|fr|it|ja|ko|pl|uk|zh-cn|zh-tw>/contents/`:
     `0410C_white_balance.html`, `0411B_creative_look.html`, `0404B_aspect_ratio.html`
   - Nikon Z fc, без uk, `pt` бразильська: `https://onlinemanual.nikonimglib.com/zfc/<de|es|fr|it|ja|ko|pl|pt|zh-cn|zh-tw>/05-02.html`
   - Canon EOS R6 Mark III, без ko і zh-Hans, `tc` традиційна китайська:
     `https://cam.start.canon/<de|es|fr|it|pl|pt|uk|ja|tc>/C022/manual/html/UG-04_Shooting_0340.html`
   - Fujifilm X-T5, лише ja: https://fujifilm-dsc.com/ja/manual/x-t5/menu_shooting/image_quality_setting/
4. **Фоторедактори**: переклади darktable (https://github.com/darktable-org/darktable/tree/master/po, без ko),
   RawTherapee, Blender, Kdenlive; посібник darktable `https://docs.darktable.org/usermanual/stable/<мова>/`.
5. **Ужиток**: описи 115–224 фотозастосунків App Store кожної країни, iTunes Search API, 24.12.2026. Число в примітці:
   у скількох описах є слово. Це показує, що кажуть люди, а не що правильно.
6. **Глосарій Sharp**, спільні терміни. Свідома різниця: Highlights. iOS має слова, яких фотографи майже не вживають.

Сайти Fujifilm (крім ja) і довідка Adobe не віддають сторінок скриптам. Їх можна відкрити в браузері.

## Стиль кожної мови

Рішення взято з Sharp (звірені там з iOS 27), `pt-BR` і `zh-Hant` додано тут за посібником iPhone.

| Мова | Звертання | Кнопки | Лапки | Інше |
| --- | --- | --- | --- | --- |
| de | du | інфінітив: Löschen | »…« | іменники з великої |
| es | tú | інфінітив: Eliminar | “…” | ¿…? ¡…!; один текст для Іспанії та Мексики, без vosotros |
| fr | vous | інфінітив: Supprimer | « … » | нерозривний пробіл перед ? ! : ; і всередині « » |
| it | tu | наказовий: Elimina | “…” | |
| ja | です/ます | іменник: 削除 | “…” | без пробілів між японським текстом і числами |
| ko | 합니다체 | іменник: 삭제 | ‘…’ | |
| pl | Ty | наказовий: Usuń | без лапок | форми one/few/many/other |
| pt-BR | você | інфінітив: Apagar | “…” | бразильська, не європейська |
| uk | ви | інфінітив: Видалити | «…» | апостроф ’; форми one/few/many/other |
| zh-Hans | 你 | дієслово: 删除 | “…” | пробіл між ієрогліфами й латиницею |
| zh-Hant | 你 | дієслово: 刪除 | 「…」 | слова Тайваню; три крапки ⋯ у станах |

- У шрифті застосунку TouchSans знак „ (U+201E) намальований як одна кома. Тому німецькою пишемо »…«, польською обходимося
  без лапок; `tools/l10n.py check` не пропускає цей знак. Системні вікна (`InfoPlist.xcstrings`) малює шрифт iOS.
- Title Case з англійської не переносимо: регістр як у реченні.
- Числа рахуємо формами CLDR: https://www.unicode.org/cldr/charts/latest/supplemental/language_plural_rules.html
- Машинний переклад і російськомовні форуми джерелами термінів не є.
