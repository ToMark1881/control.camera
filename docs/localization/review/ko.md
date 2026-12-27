# Рецензія перекладу: ko

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 19. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Control.arrange` (high) | 정렬 | 배치 | 정렬 means sorting or aligning. In the Korean iPhone guide 정렬 is used for sorting photos (필터링 및 정렬하기), so on a camera board it reads as 'sort' or 'align / level'. This mode moves, adds and removes controls. The guide uses 배치하기 for moving items on a Freeform board and 재정렬 for moving controls in Control Center. iOS does translate the single word Arrange as 정렬, but in SpringBoard it is the menu for tiling windows, a different action. | https://support.apple.com/ko-kr/guide/iphone/iph59095ec58/ios (재정렬, 보드의 항목 배치하기, 필터링 및 정렬하기); SpringBoard.app ARRANGE_MENU_TITLE | Прийнято |
| `Control.saveArrange` (high) | 정렬⏎저장 | 배치⏎저장 | Follows Control.arrange. 정렬 저장 reads as 'save the sorting'; 배치 저장 is 'save the layout', which is what the tap does. | https://support.apple.com/ko-kr/guide/iphone/iph59095ec58/ios (보드의 항목 배치하기) | Прийнято |
| `Value.lensUltraWide` (medium) | 초광각 | 울트라 와이드 | The lenses are a mixed set: 와이드 is a loanword and 초광각 is Sino-Korean, so they do not read as a pair. Next to 와이드, iOS says 울트라 와이드. It is exactly 7 characters with the space, so it fits. The other consistent pair is 광각 / 초광각; do not mix them. | iOS 27: Ultra Wide = 울트라 와이드, Wide = 와이드 (tools/l10n.py apple); https://support.apple.com/ko-kr/guide/iphone/iph3dc593597/ios (울트라 와이드, 메인 또는 망원) | Прийнято |
| `Editor.cropHint` (medium) | 드래그하여 이동, 손가락을 벌려 확대 | 드래그하여 이동, 두 손가락으로 확대/축소 | 손가락을 벌려 확대 covers only zooming in. The gesture also zooms out, and the VoiceOver hint of the same area says 확대/축소. The full iOS wording 손가락을 펼치거나 오므려서 확대/축소 is long for a hint over the photo. | iOS 27 ClarityUIPhotosSettings.bundle ALLOW_PINCH_TO_ZOOM; https://support.apple.com/ko-kr/guide/iphone/iph263472f78/ios | Прийнято |
| `Editor.startClean` (medium) | 순수 원본 | 무보정 원본 | 순수 원본 is a literal 'pure original' and does not say what is missing. Korean photographers call a photo without edits 무보정, which is the meaning here: no preset, all dials at zero. | App Store descriptions in corp_ko: 감성 필터부터 무보정까지 (필모리) | Прийнято |
| `Onboarding.features` (medium) | • 각 상태를 새로운 카메라 프리셋으로 저장해 나중에 사용할 수 있습니다.⏎• PRO 버전에서 더 많은 모듈을 사용할 수 있습니다. | • 현재 설정을 새로운 카메라 프리셋으로 저장해 나중에 사용할 수 있습니다.⏎• PRO 버전에서 더 많은 모듈을 사용할 수 있습니다. | 각 상태 is a literal translation of 'each state'. On the first screen the user cannot tell the state of what. What is saved are the current settings of the controls. | Literal translation; Presets.* already call the saved values 설정 | Прийнято |
| `Paywall.legalYearly` (medium) | 매년 %@ 청구, 취소할 때까지 갱신됩니다. 설정에서 언제든지 취소할 수 있습니다. | 매년 %@씩 청구되며, 취소할 때까지 갱신됩니다. 설정에서 언제든지 취소할 수 있습니다. | The noun 청구 and the verb 갱신됩니다 are joined with a comma, so the first clause has no predicate. It is a legal text and has to be a complete sentence. 씩 also avoids 이(가) after the price. | Grammar: agreement of coordinated clauses | Прийнято |
| `Value.custom` (low) | 사용자화 | 사용자 설정 | 사용자화 is the action 'customize', as in 제어 항목 사용자화하기, not a white balance state. In Canon's Korean white balance table this value is 사용자 설정. iOS does use 사용자화 for Custom in other settings, so this is polish. 6 characters with the space. | https://cam.start.canon/ko/C002/manual/html/UG-06_Shooting-1_0150.html | Прийнято |
| `Editor.startCleanText` (low) | 모든 다이얼은 0, 프리셋 없음. | 모든 다이얼이 0이고 프리셋이 없습니다. | A clipped noun phrase with a full stop. The text of the neighbouring option is a full 합니다체 sentence (…다이얼 설정입니다.). | Style: 합니다체 in sentences | Прийнято |
| `Editor.copyRAWText` (low) | RAW 위에 편집을 적용합니다. 나중에 전체 다이내믹 레인지를 다시 활용할 수 있습니다. | 편집 내용이 적용된 RAW입니다. 나중에 전체 다이내믹 레인지를 다시 활용할 수 있습니다. | RAW 위에 편집을 적용합니다 is a literal 'on top' and describes an action. The texts about HEIC and JPEG describe the file (…사진입니다). | Parallel with Editor.copyHEICText and Editor.copyJPEGText | Прийнято |
| `Editor.copyHEICText` (low) | 작은 파일로 완성된 사진입니다. RAW도 함께 유지됩니다. | 파일 용량이 작은 완성된 사진입니다. RAW도 함께 유지됩니다. | 작은 파일로 완성된 사진 reads as 'a photo that was completed as a small file'. 완성된 has to describe the photo, as in the JPEG text. | Grammar: scope of the modifier; parallel with Editor.copyJPEGText | Прийнято |
| `Paywall.subtitle` (low) | 패널에서 사용할 PRO 컨트롤 %1$lld개와 필름 룩 %2$lld개, 그리고 앞으로 추가될 모든 PRO 컨트롤. | 패널에서 PRO 컨트롤 %1$lld개와 필름 룩 %2$lld개를 사용할 수 있으며, 앞으로 추가될 모든 PRO 컨트롤도 포함됩니다. | A long noun fragment with a full stop. The same promise in Paywall.gateUnlocks is a full 합니다체 sentence. | Consistency with Paywall.gateUnlocks | Прийнято |
| `Paywall.title` (low) | 모든 컨트롤⏎잠금 해제. | 모든 컨트롤⏎잠금 해제 | A Korean title that ends with a noun takes no full stop. The other titles of the app have none. | Korean punctuation: 마침표 closes a sentence; titles do not take it | Прийнято |
| `Paywall.buyOnce` (low) | 한 번 구입 — %@ | 일회성 구입 — %@ | The text under this button says 일회성 구입입니다. Use the same words for the same purchase. | Consistency with Paywall.legalLifetime; 일회성 구매 / 결제 is common in corp_ko | Прийнято |
| `Feedback.reasonControls` (low) | 조작 | 조작 방법 | 조작 alone also means 'manipulation, faking'. In a list of complaints it needs a second word. 5 characters. | 표준국어대사전: 조작(操作) and 조작(造作) are homonyms (dictionary not opened during this review) | Прийнято |
| `Feedback.reasonMissingFeature` (low) | 부족한 기능 | 필요한 기능 없음 | 부족한 기능 reads as 'a feature that is not good enough'. The answer means that a needed feature does not exist. Two lines: 필요한 기능 / 없음. | Meaning in the translator's note | Прийнято |
| `Feedback.no` (low) | 별로입니다 | 그렇지 않습니다 | 별로입니다 rates a thing ('it is poor') and does not answer 사용하고 있습니까?, paired with 예. 8 characters with the space. | Question and answer agreement | Прийнято |
| `NSPhotoLibraryUsageDescription` (low) | 사진을 저장하고 보관함에 표시하고 편집하기 위해 필요합니다 | 사진을 저장하고 보관함에 표시하며 편집하기 위해 필요합니다. | Two -하고 in a row make a clumsy chain. A full sentence in a system alert ends with a full stop, as the other sentences of the app do. | Korean style and punctuation | Прийнято |
| `NSCameraUsageDescription` (low) | 새로운 스타일로 사진을 찍기 위해 필요합니다 | 새로운 스타일로 사진을 찍기 위해 필요합니다. | A full 합니다체 sentence in a system alert without a full stop, while the other sentences of the app have one. | Korean punctuation | Прийнято |

## Що показати носієві мови

- 촬영 시 설정 (As Shot), 숄더 (Shoulder), 블룸 임계값 (Bloom Level), 패널 (панель): корейського джерела не знайдено

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- dslr у ключових словах лишилось: ним шукають ручні камери.
- PRO 1개월 і PRO 1년 лишились такими, як на екрані покупки.

Показати носієві мови:

- 오롯이 나와 카메라
- 필름 룩: частіше кажуть 필름 감성
- 정방형
- 사진을 대치: термін Apple, у рекламі сухий

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | 필요한 / 컨트롤만 / 골라 쓰세요. | 필요한 / 컨트롤만 / 눈앞에. |
| 1 | 자주 쓰는 다이얼만 두고 / 나머지는 숨기세요. | 자주 쓰는 다이얼만 두고 / 나머지는 숨깁니다. |
| 3 | 그레인과 할레이션을 담은 여섯 가지 룩. / PRO에 포함. | 저마다 다른 색감과 그레인의 여섯 가지 룩. / PRO에 포함. |
| 4 | 어떤 사진이든 / 편집하세요. | 어떤 사진이든 / 편집. |
| 5 | AI 편집 없음. 지어낸 것 없음. | AI가 더하거나 다시 그리지 않습니다. |
| 6 | 나만의 패널을 / 만드세요. | 나만의 패널을 / 직접 만듭니다. |
| 6 | 컨트롤을 끌어서 옮기고 바꾸세요. | 컨트롤을 끌어서 옮기고 자리를 바꿉니다. |
| 7 | 계정 없이. 사진 업로드 없이. | 계정도, 사진 업로드도 필요 없습니다. |
| 8 | 카메라와 당신의 눈만으로. | 카메라와 내 눈이면 충분합니다. |
| 8, стрічка | 꺼짐 | 끔 |

Показати носієві мови:

- «눈앞에» (1)
- «바로 그» (5)
- Стрічка «끔» (8)

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.trial` | 7일 체험 | 7일 무료 체험 | така назва в правилах App Store | developer.apple.com/kr/app-store/review/guidelines, 3.1.1 | прийнято |
| `Paywall.legalTrial` | 일회성 %3$@ | 일회성 구입 %3$@ | не сказано, що саме одноразове | Paywall.buyOnce | прийнято |
| `Paywall.trialEndedSubtitle` | 7일 체험 | 7일 무료 체험 | одна назва всюди | те саме | прийнято |

Найменш певний: `Paywall.legalTrial`, речення з цінами.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «필름 룩 6개, HEIC, RAW, ProRAW 촬영(지원되는 iPhone)을 사용할 수 있습니다.» → «필름 룩 6개를 사용하고, HEIC, RAW, ProRAW로 촬영할 수 있습니다(지원되는 iPhone).»
- «다이얼을 돌린 다음» → «다이얼 중 아무거나 돌린 다음»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Прийнято одну правку в `Paywall.trialActiveSubtitle`:

- «플랜은 체험이 끝난 후가 아니라 바로 시작됩니다.» → «플랜은 체험이 끝난 후가 아니라 구입 즉시 시작됩니다.». Чому: рецензент: «바로» не мало точки відліку. Речення про списання коштів не додали: його немає в англійській, ціну показує вікно App Store.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
