# Рецензія перекладу: fr

Рецензент: окремий субагент, 24.12.2026. Він прочитав усі 246 рядків і не бачив міркувань перекладача. Це не рецензія носія мови.

Зауважень 28. Усі прийнято, крім тих, де в останній колонці написано інше.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Editor.keepEditing` (high) | Continuer | Continuer à modifier | Next to « Ignorer » under « Ignorer les modifications ? », « Continuer » alone can be read as “go on and discard”, the opposite of what the button does. The full iOS wording is exactly 20 characters. | ContactsUI.framework, EventKitUI.framework, GPUIExtension.appex · Keep Editing | Прийнято |
| `Value.asShot` (high) | Boîtier | Tel que pris | « Boîtier » means “camera body”; as a value of the white balance it does not say that the photo keeps the balance it was shot with, and an iPhone is not called a boîtier. Exactly 12 characters. | https://docs.darktable.org/usermanual/stable/fr/module-reference/processing-modules/white-balance/ (« Tel que pris : la balance des blancs telle qu’enregistrée par l’appareil photo ») | Прийнято |
| `Value.original` (high) | Originale | Originales | The value stands under « Proportions », feminine plural; the feminine singular agrees with nothing on the tile. | Grammar: agreement; title « Proportions » confirmed by CameraUI.axbundle · ASPECT_RATIO_BUTTON_LABEL | Прийнято |
| `Value.focusLocked` (high) | Verrouillé | Verrouillée | The value stands under « Mise au point », feminine. 11 characters. | Grammar: agreement of the participle | Прийнято |
| `Control.shutter` (medium) | Obturateur | Déclencheur | The button that takes the photo is « le déclencheur » for a French photographer; « l’obturateur » is the mechanism. It is also nearly the same word as the neighbouring control « Obturation » (shutter speed). 11 characters. Note: Apple itself writes « bouton de l’obturateur ». | Corpus of French App Store descriptions: déclencheur 49 times, « bouton de l’obturateur » 0 | Прийнято |
| `Control.library` (medium) | Bibliothèque | Photothèque | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `Library.title` (medium) | Bibliothèque | Photothèque | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `Library.close` (medium) | Fermer la bibliothèque | Fermer la photothèque | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `Editor.discardText` (medium) | La photo de votre bibliothèque reste telle quelle. | La photo de votre photothèque reste telle quelle. | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `Editor.replaceText` (medium) | La photo de votre bibliothèque change. L’original est conservé et vous pouvez y revenir à tout moment. | La photo de votre photothèque change. L’original est conservé et vous pouvez y revenir à tout moment. | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `NSPhotoLibraryUsageDescription` (medium) | Pour enregistrer vos photos, les afficher dans la bibliothèque et les modifier | Pour enregistrer vos photos, les afficher dans la photothèque et les modifier | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque ») | Прийнято |
| `Paywall.gateControlText` (medium) | Utilisez-la dans l’appareil photo et sur toutes les photos de votre bibliothèque. | Utilisez-la avec la caméra et sur toutes les photos de votre photothèque. | iOS calls the user's collection of photos « Photothèque »; « Bibliothèque » is the word for books, music or games and appears for photos much less in French camera apps (39 apps of 161 say photothèque, 14 bibliothèque in any sense). Same term in every string of this group. Also: Camera is « caméra » in iOS 27 in France (the app is now called Caméra) and in the strings ControlGroup.camera, Onboarding.cameraPermission and Editor.iPhoneCamera, but « appareil photo » here. One concept, one term. | MobileSlideShowSettings.bundle, PrivacyAndSecuritySettings.bundle « Photo Library » = Photothèque; https://support.apple.com/fr-fr/guide/iphone/welcome/ios (« Parcourir une photothèque »); https://support.apple.com/fr-fr/guide/iphone/iph3dc593597/ios | Прийнято |
| `Onboarding.openCamera` (medium) | Ouvrir l’appareil photo | Ouvrir la caméra | Camera is « caméra » in iOS 27 in France (the app is now called Caméra) and in the strings ControlGroup.camera, Onboarding.cameraPermission and Editor.iPhoneCamera, but « appareil photo » here. One concept, one term. | https://support.apple.com/fr-fr/guide/iphone/iph3dc593597/ios | Прийнято |
| `Onboarding.description` (medium) | Créez votre propre style visuel avec des modules de commande de l’appareil photo et des préréglages d’effets. | Créez votre propre style visuel avec des modules de commande de la caméra et des préréglages d’effets. | Camera is « caméra » in iOS 27 in France (the app is now called Caméra) and in the strings ControlGroup.camera, Onboarding.cameraPermission and Editor.iPhoneCamera, but « appareil photo » here. One concept, one term. | https://support.apple.com/fr-fr/guide/iphone/iph3dc593597/ios | Прийнято |
| `Presets.emptyText` (medium) | Réglez un rendu dans l’appareil photo, puis touchez «⍽Enregistrer préréglage⍽». Vos rendus enregistrés s’afficheront ici. | Composez un rendu sur l’écran de la caméra, puis touchez «⍽Enregistrer préréglage⍽». Vos rendus enregistrés s’afficheront ici. | « Régler un rendu » is not idiomatic: one adjusts a setting, one creates or composes a rendu. “On the camera screen” is lost. Also: Camera is « caméra » in iOS 27 in France (the app is now called Caméra) and in the strings ControlGroup.camera, Onboarding.cameraPermission and Editor.iPhoneCamera, but « appareil photo » here. One concept, one term. | https://support.apple.com/fr-fr/guide/iphone/iph3dc593597/ios; collocation | Прийнято |
| `Onboarding.features` (medium) | • Chaque état peut être enregistré comme nouveau préréglage pour être réutilisé plus tard.⏎• Obtenez plus de modules avec la version PRO. | • Vous pouvez enregistrer chaque configuration comme préréglage et la réutiliser plus tard.⏎• Obtenez plus de modules avec la version PRO. | « Chaque état peut être enregistré … pour être réutilisé » is a literal passive; « état » does not suggest a set of camera settings to a French reader. | Style: literal translation, passive | Прийнято |
| `Paywall.buyOnce` (medium) | Acheter une fois – %@ | Achat unique – %@ | « Acheter une fois » is a literal “buy once”. French shops and the text right under the button (Paywall.legalLifetime) say « Achat unique ». | Corpus of French App Store descriptions: achat unique 36 times, acheter une fois 0 | Прийнято |
| `Paywall.subtitle` (medium) | %1$lld commandes PRO pour votre panneau et %2$lld rendus film, plus chaque commande PRO que nous ajouterons. | %1$lld commandes PRO pour votre panneau et %2$lld rendus film, ainsi que toutes les commandes PRO à venir. | « plus chaque commande PRO que nous ajouterons » is a word-for-word copy of “plus every … we add”; French uses « ainsi que toutes les … à venir ». | Corpus of 161 French App Store descriptions: « plus chaque » 0 times, « Toutes les fonctions Pro à venir » attested | Прийнято |
| `Paywall.gateUnlocks` (medium) | PRO débloque %1$lld commandes et %2$lld rendus film, plus chaque commande PRO que nous ajouterons. | PRO débloque %1$lld commandes et %2$lld rendus film, ainsi que toutes les commandes PRO à venir. | « plus chaque commande PRO que nous ajouterons » is a word-for-word copy of “plus every … we add”; French uses « ainsi que toutes les … à venir ». | Corpus of 161 French App Store descriptions: « plus chaque » 0 times, « Toutes les fonctions Pro à venir » attested | Прийнято |
| `Paywall.gateUnlocksMore` (medium) | PRO débloque aussi %1$lld autres commandes et %2$lld rendus film, plus chaque commande PRO que nous ajouterons. | PRO débloque aussi %1$lld autres commandes et %2$lld rendus film, ainsi que toutes les commandes PRO à venir. | « plus chaque commande PRO que nous ajouterons » is a word-for-word copy of “plus every … we add”; French uses « ainsi que toutes les … à venir ». | Corpus of 161 French App Store descriptions: « plus chaque » 0 times, « Toutes les fonctions Pro à venir » attested | Прийнято |
| `Editor.resetTitle` (medium) | Réinitialiser les réglages⍽? | Tout réinitialiser⍽? | « Réinitialiser les réglages » reads as resetting the settings of the app or the phone. Here all edits of the photo go back; everywhere else they are « modifications ». « Réinitialiser les modifications ? » is 33 characters, over the limit of 30. | Consistency with Editor.discardTitle; Réglages is the name of the system app | Прийнято |
| `Control.managePresets` (medium) | Gérer préréglages | Gérer les préréglages | It is also the title of the screen, and without the article it is telegraphic. The article does not cost space: « Gérer les » / « préréglages », the second line stays as it is now (11 characters, one over the limit of 10 in both versions). | Grammar: article with a definite object | Прийнято |
| `Value.lensUltraWide` (medium) | Ultra large | UGA | « Ultra large » is a literal translation: a French lens is « ultra grand angle ». That is 17 characters, over the limit of 12. UGA is the usual abbreviation in the French photo press. If the tile can show 17 characters legibly, « Ultra grand angle » is better, at least in the details of a photo. | CameraUI.framework · Chrome.ConstituentDeviceType.SuperWide = Ultra grand angle; https://phototrend.fr/2026/07/tamron-12-20mm-f2-8-zoom-uga/ | Не прийнято UGA: це жаргон. Другий рецензент вибрав Ultra grand angle, як в iOS, але 17 знаків замалі на екрані 375 pt, тому Ultra gr. angle. |
| `Editor.copyHEICText` (low) | Une photo finie dans un petit fichier. Le RAW est conservé à côté. | Une photo finalisée dans un fichier léger. Le RAW est conservé à côté. | « Photo finie » and « petit fichier » are literal; a file is « léger » in French. | Collocation | Прийнято |
| `Editor.copyJPEGText` (low) | Une photo finie qui s’ouvre partout. Le RAW est conservé à côté. | Une photo finalisée qui s’ouvre partout. Le RAW est conservé à côté. | « Photo finie » is literal; keep the same word as in Editor.copyHEICText. | Collocation | Прийнято |
| `Editor.copyRAWText` (low) | Le RAW avec vos modifications par-dessus. Vous pourrez retrouver toute sa plage dynamique plus tard. | Le RAW avec vos modifications. Vous pourrez retrouver toute sa plage dynamique plus tard. | « par-dessus » copies “on top” and adds nothing in French. | Style: literal translation | Прийнято |
| `Editor.startAsShotText` (low) | Le préréglage et les molettes de la prise de vue. | Le préréglage et les molettes utilisés à la prise de vue. | « les molettes de la prise de vue » is unclear: the dials that were in use when the photo was taken are meant. | Style | Прийнято |
| `Library.exposureSeconds` (low) | %@ s | %@⍽s | A number and its unit are joined with a no-break space, as in the percent strings of the app. | French typography: no-break space between a number and its unit | Прийнято |

## Що показати носієві мови

- Épaule (Shoulder)
- Ultra gr. angle: скорочення наше
- Ignorer для Discard: в Apple Supprimer або Annuler les modifications
- Rendu film: рідше за rendu argentique, але коротше
- Enregistrer (11 знаків) і Réinitialiser (13) довші за ліміт, на екрані влазять

## Тексти App Store 1.2 (етап 6)

Два кола: повна перевірка, потім речення про редактор, переписані після звірки з кодом. Правок рецензента внесено майже всі.

- Підзаголовок: rendus film → look argentique, бо film це кіно. В описі лишився термін із застосунку.
- Перед двокрапкою і всередині « » стоять нерозривні пробіли: не загубити під час вставляння.

Показати носієві мови:

- Control, appareil photo manuel: кома замість двокрапки, з двокрапкою 31 знак
- Épaule поруч із Lift
- Molettes, RAW, look argentique

## Підписи скріншотів 1.2 (етап 6)

Перевірив окремий субагент. Змінено (номер кадру, було, стало):

| Кадр | Було | Стало |
| --- | --- | --- |
| 1 | Affichez vos molettes. / Masquez les autres. | Affichez les molettes utiles. / Masquez les autres. |
| 2 | Vitesse. ISO. / Mise au point. / Tout à vous. | Obturation. ISO. / Mise au point. / Vous décidez. |
| 3 | Six rendus avec grain et halo. / Inclus dans PRO. | À chacun ses couleurs et son grain. / Six rendus inclus dans PRO. |
| 4 | Modifiez / n’importe / quelle photo. | Modifiez toutes / vos photos. |
| 6 | Glissez, échangez et déposez les commandes. | Déplacez ou échangez les commandes. |

Показати носієві мови:

- «Contrôlez seulement l’essentiel.» (1): contrôler може читатися як «перевіряти»

## Пробний період (тріал)

Окремий рецензент прочитав п'ять рядків: `Paywall.startTrial`, `trial`, `noSubscription`, `legalTrial`, `trialEndedSubtitle`.

| Ключ | Було | Запропоновано | Чому | Джерело | Рішення |
| --- | --- | --- | --- | --- | --- |
| `Paywall.legalTrial` | Aucun frais, aucun abonnement. | Sans frais ni abonnement. | frais має лише множину | vitrinelinguistique.oqlf.gouv.qc.ca/21440 | прийнято |
| `Paywall.legalTrial` | PRO : (звичайний пробіл) | PRO : (нерозривний пробіл) | правило стилю | Sources.md | прийнято |
| `Paywall.startTrial` | Essayer PRO 7 jours gratuits | Essai PRO gratuit de 7 jours | зламаний синтаксис | iOS StoreKit MODE_FREE «Essai gratuit» | прийнято |
| `Paywall.legalTrial` | en une seule fois | en paiement unique | термін уже є в payOnce | Paywall.payOnce | прийнято |
| `Paywall.trialEndedSubtitle` | Votre essai de 7 jours de PRO | Votre essai PRO de 7 jours | подвійне «de» | редакторське | прийнято |

Найменш певний: `Paywall.startTrial`: на кнопці іменник, а не інфінітив, бо правильний інфінітив не вміщається.

Покупка в App Store Connect, окремий рецензент. Зауважень до назви й опису покупки немає.

## What's New 1.2.1

Окремий рецензент, не носій мови. Внесені правки:

- «Essayez tout PRO gratuitement pendant 7 jours.» → «Essayez gratuitement toutes les fonctions PRO pendant 7 jours.»
- «« Essai PRO gratuit de 7 jours »» → «« Essai PRO gratuit de 7 jours »»
- «L’essai est utilisable une seule fois.» → «Vous ne pouvez utiliser l’essai qu’une seule fois.»

## Покупка PRO під час тріалу

Окремий рецензент, не носій мови, прочитав `Camera.trialDaysLeft` і `Paywall.trialActiveSubtitle` з усіма формами множини для 1–7 днів. Зауважень немає.

Найменш певний рядок: останнє речення `Paywall.trialActiveSubtitle`. Воно каже, що план починається одразу, а про втрату решти днів тріалу читач має здогадатися.
