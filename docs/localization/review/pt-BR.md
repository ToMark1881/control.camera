# Рецензія перекладу: pt-BR

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 28. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalMonthly` (high) | Renova todo mês até ser cancelada. Cancele quando quiser em Ajustes. | A assinatura é renovada todo mês até ser cancelada. Cancele quando quiser em Ajustes. | The feminine "cancelada" has no noun to agree with (the plan on the screen is "Mensal"), and "Renova" without "se" or a subject is colloquial for a legal text. | Agreement and verb voice; Brazilian App Store descriptions in the corpus write "As assinaturas são renovadas automaticamente" | Прийнято |
| `Paywall.legalYearly` (high) | %@ por ano, renova até ser cancelada. Cancele quando quiser em Ajustes. | Cobrança de %@ por ano. A assinatura é renovada até ser cancelada. Cancele quando quiser em Ajustes. | "Billed" is lost, "renova" has the price as its apparent subject, and "cancelada" agrees with nothing in the sentence. | Agreement and verb voice; Brazilian App Store descriptions in the corpus write "As assinaturas são renovadas automaticamente" | Прийнято |
| `Editor.resetText` (medium) | Todos os dials voltam a zero. Você pode desfazer isso. | Todos os diais voltam a zero. Você pode desfazer isso. | "dial" is a Portuguese dictionary word and its plural is "diais", not the English "dials". App Store texts use both forms, an editor would keep the regular one. | Caldas Aulete, https://aulete.com.br/dial : "dial" (radio dial), Pl.: -ais; pt.wiktionary.org/wiki/dial : dial, diais | Прийнято |
| `Editor.startAsShotText` (medium) | O preset e os dials que você usou na câmera. | O preset e os diais que você usou na câmera. | Plural of "dial" is "diais". | Caldas Aulete, https://aulete.com.br/dial : "dial" (radio dial), Pl.: -ais; pt.wiktionary.org/wiki/dial : dial, diais | Прийнято |
| `Editor.startCleanText` (medium) | Todos os dials em zero, sem preset. | Todos os diais em zero, sem preset. | Plural of "dial" is "diais". | Caldas Aulete, https://aulete.com.br/dial : "dial" (radio dial), Pl.: -ais; pt.wiktionary.org/wiki/dial : dial, diais | Прийнято |
| `Editor.startOtherAppText` (medium) | Esta foto foi editada em outro app. Seus dials atuam sobre o look que você escolher. | Esta foto foi editada em outro app. Seus diais atuam sobre o look que você escolher. | Plural of "dial" is "diais". | Caldas Aulete, https://aulete.com.br/dial : "dial" (radio dial), Pl.: -ais; pt.wiktionary.org/wiki/dial : dial, diais | Прийнято |
| `Library.savedCopy` (medium) | Salva como cópia | Cópia salva | The message stands alone, and "Salva como cópia" also reads as the informal imperative "save it as a copy", so a report of success looks like an instruction. "Cópia salva" can only be a result. | Grammar: "salva" is the feminine participle and also the imperative of "salvar" (tu) | Прийнято |
| `Paywall.buyOnce` (medium) | Comprar uma vez – %@ | Compra única – %@ | "Comprar uma vez" is word for word English. "Compra única" is the set phrase, and Paywall.legalLifetime under this very button already says it. | Corpus corp_pt-BR: "compra única" in many descriptions, "comprar uma vez" in none; Paywall.legalLifetime | Прийнято |
| `Paywall.payOnce` (medium) | pague uma vez | pagamento único | "pague uma vez" is an order to the user next to "por mês" and a literal translation. "pagamento único" is the usual label for a lifetime plan, 15 characters of 17. | Corpus corp_pt-BR: "Vitalício, pagamento único", "acesso vitalício com pagamento único"; "pague uma vez" in none | Прийнято |
| `Control.whiteBalance` (medium) | Temp. da cor | Temp. de cor | In photography the term is "temperatura de cor". "Temperatura da cor" is what Apple calls the display and lamp setting. Same length, still two lines. | Nikon Z6III manual, https://onlinemanual.nikonimglib.com/z6III/pt/white_balance_41.html ("Temperatura de cor", with one "da cor"); corpus corp_pt-BR: "temperatura de cor" only | Прийнято |
| `Editor.startTitle` (medium) | Começar por | Ponto de partida | "Começar por" means "do this first" and does not join with the options "Como foi tirada" and "Original limpo". A noun works over all four options and repeats the words of Editor.originalHint ("Escolhe o ponto de partida da edição"). 16 characters of 30. | Meaning of "começar por"; Editor.originalHint | Прийнято |
| `Onboarding.features` (medium) | • Cada estado pode ser salvo como um novo preset da câmera para usar depois.⏎• Tenha mais módulos na versão PRO. | • Salve cada configuração como um novo preset da câmera para usar depois.⏎• Tenha mais módulos na versão PRO. | "Cada estado" is a literal "each state": in Portuguese it does not say that the settings of the controls are meant. Active voice also reads more naturally. | Literal translation | Прийнято |
| `Presets.baseSettings` (medium) | Ajustes básicos, nada alterado | Ajustes padrão, nada alterado | "Ajustes básicos" means simple, elementary settings. The point is the default state of the controls. | iOS 27: Default Settings = "Ajustes Padrão" (PrintKitUI.framework, AirPortAssistant.framework) | Прийнято |
| `Editor.copyRAWText` (medium) | O RAW com a sua edição por cima. Você pode voltar a toda a faixa dinâmica dele depois. | O RAW com a sua edição aplicada. Depois, você ainda pode aproveitar toda a faixa dinâmica dele. | "por cima" is a literal "on top", and "voltar a toda a faixa dinâmica dele depois" is a calque that is hard to parse. | Literal translation | Прийнято |
| `Editor.replaceText` (medium) | A foto na sua fototeca muda. O original é mantido e você pode voltar a ele quando quiser. | A foto na sua fototeca será alterada. O original é mantido, e você pode reverter a ele quando quiser. | Revert is the action of the Photos app, and there it is "Reverter ao Original": use its verb, so the user finds it. "A foto ... muda" sounds as if it changes by itself. | iOS 27: Revert to Original = "Reverter ao Original" (PhotosUICore.framework) | Прийнято |
| `Editor.startOriginalText` (low) | Começa pela foto como foi tirada. | Parte da foto como ela foi tirada. | The same "começar por": it says the photo is the first item, not the base of the edit. Goes with the title "Ponto de partida". | Meaning of "começar por" | Прийнято |
| `Editor.replaceLivePhotoText` (low) | Ao substituir, o movimento seria perdido. Salve uma cópia. | Se você substituir a foto, o movimento será perdido. Salve uma cópia. | "Ao substituir" has no object and a different subject from "o movimento", and the conditional "seria" hangs without its condition. | Grammar: subject of a reduced infinitive clause | Прийнято |
| `Editor.saveFailedTitle` (low) | Não foi possível salvar | Não foi possível salvar a foto | The object was dropped, unlike the other alerts ("Não foi possível abrir a foto", "... apagar a foto"). The full sentence is exactly 30 characters, the limit. | Consistency with the other strings of this app | Прийнято |
| `Editor.cropHint` (low) | Arraste para mover, pince para ampliar | Arraste para mover, pince para dar zoom | The gesture works both ways, "ampliar" is only zooming in. "dar zoom" is what Brazilian apps write, and the VoiceOver hint of the same area also says zoom. | Corpus corp_pt-BR: "Pince para dar zoom"; Editor.cropAccessibilityHint | Прийнято |
| `Paywall.gateFilmText` (low) | Looks de filme são aplicados depois que você desbloqueia o PRO. | Os looks de filme só são aplicados depois que você desbloqueia o PRO. | Without "só" the sentence describes a sequence and not a condition: the user should learn that the look is not applied now. | Meaning | Прийнято |
| `Paywall.gateUnlocks` (low) | O PRO desbloqueia %1$lld controles e %2$lld looks de filme, além de cada controle PRO que adicionarmos. | O PRO desbloqueia %1$lld controles e %2$lld looks de filme, além de todos os controles PRO que adicionarmos. | "além de cada controle" is a literal "every": Portuguese uses "todos os" for a whole set. | Use of "cada" (distributive) and "todos os" | Прийнято |
| `Paywall.gateUnlocksMore` (low) | O PRO também desbloqueia mais %1$lld controles e %2$lld looks de filme, além de cada controle PRO que adicionarmos. | O PRO também desbloqueia mais %1$lld controles e %2$lld looks de filme, além de todos os controles PRO que adicionarmos. | "além de cada controle" is a literal "every": Portuguese uses "todos os" for a whole set. | Use of "cada" (distributive) and "todos os" | Прийнято |
| `Paywall.subtitle` (low) | %1$lld controles PRO para o seu painel e %2$lld looks de filme, além de cada controle PRO que adicionarmos. | %1$lld controles PRO para o seu painel e %2$lld looks de filme, além de todos os controles PRO que adicionarmos. | "além de cada controle" is a literal "every": Portuguese uses "todos os" for a whole set. | Use of "cada" (distributive) and "todos os" | Прийнято |
| `Presets.hint` (low) | Toque: renomear · Deslize para a esquerda: apagar | Toque para renomear · Deslize à esquerda para apagar | "Toque: renomear" is telegraphic and reads like a table. Two normal sentences fit: 52 characters, exactly the limit. If it is cut on the screen, "Toque no nome para renomear · Deslize para apagar" is 49. | Style; length counted | Прийнято |
| `Library.noAccessText` (low) | O Control salva suas fotos no app Fotos. Permita o acesso total para vê-las aqui. | O Control salva suas fotos no app Fotos. Permita o Acesso Total para vê-las aqui. | It is the name of an option in Ajustes: write it as the option is written, so that it is recognized. | iOS 27: Full Access = "Acesso Total" (PassKit.framework, CredentialSharingUIViewService.app) | Прийнято |
| `Value.daylight` (low) | Luz Natural | Luz natural | The only value with a capital in the second word ("Ultra wide" has none). The word itself is right, it is the one iOS Camera uses. | Consistency with the other strings of this app; iOS 27 has both "Luz Natural" (CameraUI.framework) and "Luz natural" (Preview.app) | Прийнято |
| `Editor.sharedAlbum` (low) | Álbum Compartilhado | Álbum compartilhado | The other subtitles of the editor are in sentence case ("Câmera do iPhone", "A partir do original"), and Editor.replaceSharedText writes "álbum compartilhado". | Consistency with the other strings of this app | Прийнято |
| `Paywall.redeemCode` (low) | Resgatar Código | Resgatar código | The only paywall button in title case, next to "Restaurar compras" and "Todos os planos". | Consistency with the other strings of this app | Прийнято |

## Що показати носієві мови

- Da câmera (As Shot), Manual (Custom), Chrome
- Lift: darktable і Kdenlive пишуть Elevação
- Ultra wide: Ultra-Angular з iOS довше за ліміт
- Ativado / Desativado не узгоджено з жіночим родом Moldura та Interface: ключ спільний для всіх

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- halação у ключових словах замінено на vintage.
- Підзаголовок лишився.

Показати носієві мови:

- Diais, RAW e looks de filme: filme це ще й кіно
- SEU PAINEL
- Ombro

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 3 | Seis looks com granulação e halo. / Incluídos no PRO. | Seis looks com cor e granulação próprias. / Incluídos no PRO. |
| 6 | Arraste, troque e solte qualquer controle. | Arraste, solte e troque os controles. |
| 7 | Sem conta. Sem envio de fotos. | Sem conta. Sem upload de fotos. |

Показати носієві мови:

- «De propósito.» (8)
- «Controle» (1): може читатися як «перевіряти»

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalTrial` | são bloqueados de novo | voltam a ser bloqueados | природніше, як у trialEndedSubtitle | редакторське | прийнято |
| `Paywall.startTrial` | Testar o PRO grátis por 7 dias | Testar PRO grátis por 7 dias | кнопки без артикля | Paywall.unlockMonthly | прийнято |

Лишили «teste», хоча iOS має «avaliação»: це слово означає ще й відгук. Найменш певний: `Paywall.trial`.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Você tem todos os controles PRO, os seis looks de filme e a captura em» → «Você tem acesso a todos os controles PRO, aos seis looks de filme e à captura em»
- «volta a ser bloqueado, e suas fotos» → «volta a ficar bloqueado, mas suas fotos»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Прийнято одну правку в `Paywall.trialActiveSubtitle`:

- «O plano começa imediatamente, não depois do teste.» → «O plano começa imediatamente, sem esperar o fim do teste.». Чому: рецензент (необов’язкове): менше схоже на кальку.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
