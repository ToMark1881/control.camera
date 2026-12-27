# Рецензія перекладу: pl

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 21. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Feedback.reasonsSubtitle` (high) | Wybierz dowolną liczbę. Odpowiedzi są wysyłane anonimowo. | Wybierz dowolną liczbę odpowiedzi. Są one wysyłane anonimowo. | „Wybierz dowolną liczbę” without a noun means „choose any number” (a figure). | grammar: „dowolna liczba” needs a genitive complement | Прийнято |
| `Editor.startAsShotText` (medium) | Preset i pokrętła ustawione wtedy w aparacie. | Preset i pokrętła ustawione w aparacie podczas robienia zdjęcia. | „wtedy” refers to nothing on this line: it leans on the option title. State the moment. | grammar: anaphora without an antecedent | Прийнято |
| `Editor.startAsShot` (medium) | Jak przy robieniu zdjęcia | Ustawienia z aparatu | „Jak przy robieniu zdjęcia” is a dangling comparison, not an option name; it does not say what is taken from that moment. The proposal also matches the white balance value „Z aparatu”. | style; darktable pl.po: as shot = „jak z aparatu” | Прийнято |
| `Editor.copyRAWText` (medium) | RAW z nałożoną Twoją edycją. Później możesz wrócić do jego pełnego zakresu. | RAW z Twoją edycją. Do pełnego zakresu dynamicznego pliku możesz wrócić później. | „pełny zakres” alone does not say which range; the photographic term is „zakres dynamiczny”. „z nałożoną Twoją edycją” is a word-for-word calque. | pl.glossary.csv: dynamic range = zakres dynamiczny | Прийнято |
| `Editor.startOtherAppText` (medium) | To zdjęcie edytowano w innej aplikacji. Twoje pokrętła działają na wybranym looku. | To zdjęcie edytowano w innej aplikacji. Zmiany wprowadzone pokrętłami nakładają się na wybrany look. | „Twoje pokrętła działają na wybranym looku” is literal: „działać na czymś” reads as „run on”, so the meaning (edits are layered on top) is lost. | style: calque of “work on top of” | Прийнято |
| `Editor.startCleanText` (medium) | Wszystkie pokrętła na zero, bez presetu. | Wszystkie pokrętła ustawione na zero, bez presetu. | „pokrętła na zero” lacks the participle that governs the accusative; a state on its own would be „na zerze”. | grammar: „ustawić na” + accusative, position = „na” + locative | Прийнято |
| `Editor.crop` (medium) | Przytnij | Kadrowanie | VoiceOver label of an area, not of a button: the imperative „Przytnij” sounds like an action. The Done button of the same mode already says „Zakończ kadrowanie”. | iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „Kadrowanie, obracanie, odwracanie lub prostowanie zdjęć i wideo”; iOS PhotosUIFramework.axbundle crop.tool = „Kadruj” | Прийнято |
| `Editor.cropAccessibilityHint` (medium) | Przesuń w górę lub w dół, aby zmienić powiększenie. Czynności przesuwają zdjęcie. | Przesuń palcem w górę lub w dół, aby zmienić powiększenie. Czynności przesuwają zdjęcie. | Bare „Przesuń” reads as „move the photo”, which here is exactly what the second sentence is about. Apple names the swipe gesture „przesuń palcem”. | iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „przesuń palcem w górę od dolnej krawędzi ekranu” | Прийнято |
| `Editor.cropHint` (medium) | Przeciągnij, aby przesunąć; uszczypnij, aby powiększyć | Przeciągnij, aby przesunąć · Rozsuń palce, aby powiększyć | A semicolon in an on-screen hint is unnatural, and a pinch-in („uszczypnij”) makes the photo smaller, not larger. The separator · is already used in Presets.hint. | iOS AccessibilitySharedUISupport PINCH = „Zsuń”; App Store pl, Night Cam: „rozsuń palce, aby przybliżyć” (other apps do write „uszczypnij”) | Прийнято |
| `Editor.saveFailedTitle` (medium) | Nie udało się zachować | Nie udało się zachować zdjęcia | „zachować” is transitive and has no object here; the sibling titles have it („…otworzyć zdjęcia”, „…usunąć zdjęcia”). The full title is exactly 30 characters, within the limit. | grammar: government of „zachować”; consistency with Editor.openFailed | Прийнято |
| `Control.blackWhite` (medium) | Cz-b | Czarno-białe | „Cz-b” is hard to read as a title and VoiceOver will not read it well. The full word is exactly 12 characters, within the limit, and is the name iOS uses. | iOS PhotosEditUI.axbundle PHOTOEDIT_ADJUSTMENTS_BLACK_AND_WHITE = „Czarno-białe” | Прийнято |
| `Onboarding.features` (medium) | • Każdy stan możesz zachować jako nowy preset aparatu i użyć go później.⏎• Więcej modułów znajdziesz w wersji PRO. | • Bieżące ustawienia możesz zachować jako nowy preset aparatu i wrócić do nich później.⏎• Więcej modułów znajdziesz w wersji PRO. | „Każdy stan” is a literal “each state”; a Polish user will not know what state is meant. | style: calque | Прийнято |
| `Onboarding.hint` (medium) | Przesuń, aby zmieniać na bieżąco, aż uzyskasz pożądany look. | Przesuwaj palcem, aby zmieniać ustawienie na bieżąco, aż uzyskasz pożądany look. | „Przesuń” (one completed move) clashes with the continuous „zmieniać … aż”, and „zmieniać” has no object. | grammar: verb aspect, government of „zmieniać”; iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „przesuń palcem” | Прийнято |
| `Paywall.legalMonthly` (medium) | Odnawia się co miesiąc do czasu anulowania. Anulujesz w każdej chwili w Ustawieniach. | Odnawia się co miesiąc do czasu anulowania. Możesz anulować w każdej chwili w Ustawieniach. | „Anulujesz” is a colloquial future form (you will cancel); terms of a subscription state a possibility. | App Store pl, KUNI Cam: „Subskrypcję możesz anulować w dowolnym momencie” | Прийнято |
| `Paywall.legalYearly` (medium) | %@ rocznie, odnawia się do czasu anulowania. Anulujesz w każdej chwili w Ustawieniach. | Opłata %@ rocznie, odnawia się do czasu anulowania. Możesz anulować w każdej chwili w Ustawieniach. | The word for “billed” is lost, so the sentence starts with a bare price; „Anulujesz” as in Paywall.legalMonthly. | App Store pl, KUNI Cam: „Subskrypcję możesz anulować w dowolnym momencie” | Прийнято |
| `Presets.emptyText` (medium) | Ustaw look na ekranie aparatu, a potem stuknij „Zachowaj preset”. Tutaj pojawią się zachowane looki. | Ustaw look na ekranie aparatu, a potem stuknij w „Zachowaj preset”. Tutaj pojawią się zachowane looki. | In Apple's Polish the verb takes „w”: „stuknij w …”. | iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „Stuknij w Proporcje”, 44 of 45 uses | Прийнято |
| `Presets.hint` (medium) | Stuknij: zmień nazwę · Przesuń w lewo: usuń | Stuknij w nazwę: zmiana · Przesuń w lewo: usunięcie | The current text does not say where to tap („a name”), and an imperative after a colon reads as two separate commands. Fits the limit of 52. | meaning; iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „stuknij w” | Прийнято |
| `Editor.startOriginalText` (low) | Zaczyna od zdjęcia w takiej postaci, w jakiej powstało. | Punktem wyjścia jest zdjęcie prosto z aparatu. | „Zaczyna od zdjęcia w takiej postaci, w jakiej powstało” is heavy and has no subject. „Punkt wyjścia” is already used in Editor.originalHint. | style, consistency with Editor.originalHint | Прийнято |
| `Editor.swipeHint` (low) | Przesuń, aby zobaczyć narzędzia | Przesuń palcem, aby zobaczyć narzędzia | The hint lies over the photo, so bare „Przesuń” reads as „move the photo”, the meaning it has in the crop mode. | iPhone User Guide pl-pl (support.apple.com/pl-pl/guide/iphone): „przesuń palcem w górę” | Прийнято |
| `Library.replaced` (low) | Zastąpiono. Oryginał pozostaje zachowany | Zastąpiono. Oryginał został zachowany | „pozostaje zachowany” is not idiomatic; Editor.replaceText already says „Oryginał zostanie zachowany”. | style, consistency with Editor.replaceText | Прийнято |
| `Library.exposureSeconds` (low) | %@ s | %@⍽s | A unit must not be separated from its number at a line break: use a no-break space. | Polish typography: no-break space between number and unit | Прийнято |

## Після перевірки на екрані (етап 5)

- `Presets.emptyText`: „Zachowaj preset” → kafelek Zachowaj preset без лапок: знак „ у шрифті застосунку виглядає як одна кома.

## Що показати носієві мови

- Shoulder: лишили англійською. Кандидати: górne zagięcie, górne zaokrąglenie, ramię krzywej
- Ultraszeroki: джерела пишуть ultraszerokokątny, це довше за ліміт
- Dzienne: повна назва Światło dzienne довша за ліміт
- Fokus як в iOS, Sony пише Ostrość
- Chrome

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- Підзаголовок і назви покупок лишились: вони збігаються із застосунком.

Показати носієві мови:

- looki filmowe: filmowy це ще й «кіношний»
- Pokrętła, RAW i looki filmowe
- PRO co miesiąc, PRO co rok
- halacja

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | Ustaw pokrętła, których używasz. / Resztę ukryj. | Dodaj pokrętła, których używasz. / Resztę ukryj. |
| 3 | Sześć looków z ziarnem i halacją. / Dostępne w PRO. | Sześć looków z własnym kolorem i ziarnem. / Dostępne w PRO. |
| 5 | Zdjęcie, które / robisz Ty. | Zdjęcie zrobione / przez Ciebie. |
| 5 | Bez przeróbek AI. Nic zmyślonego. | Bez przeróbek AI. Bez zmyślonych detali. |
| 6 | Przeciągaj, zamieniaj i upuszczaj narzędzia. | Dodawaj, przesuwaj i usuwaj narzędzia. |
| 8, стрічка | WYŁĄCZONE | WYŁ. |

Показати носієві мови:

- Стрічка «WYŁ.» (8): рецензент радив WYŁĄCZONA
- «Celowo.» (8)

## Перед релізом 1.2 (етап 7)

- `Presets.emptyText`: «kafelek» → «moduł». Окремий рецензент: так плитку названо в глосарії, списку модулів і онбордингу.

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.startTrial` | Wypróbuj PRO 7 dni za darmo | Testuj PRO 7 dni za darmo | доконане дієслово потребує «przez» | редакторське | прийнято |

Найменш певний: `Paywall.startTrial`.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Masz wszystkie narzędzia PRO» → «Dostajesz wszystkie narzędzia PRO»
- «PRO zostanie wtedy znów zablokowane» → «PRO znów się wtedy zablokuje»
- «można skorzystać raz» → «można skorzystać tylko raz»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Зауважень немає.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
