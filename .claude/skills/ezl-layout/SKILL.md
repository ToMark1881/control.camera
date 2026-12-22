---
name: ezl-layout
description: >
  Writes code-only UIKit layout for control.camera with the EZLayout SPM package (`.ezl` API): screens, custom
  views, table/collection cells. Use whenever UI is created or changed: a mockup/screenshot/Figma frame or a text
  description plus a target ViewController, view or cell. Trigger keywords: "верстка", "layout", "макет",
  "додай UI", "зроби UI", "намалюй UI", "запрограмуй екран", "ezl", "EZLayout", "setupLayout", "implement UI",
  "add UI elements".
---

# control.camera layout with EZLayout

All UI in this project is written in code with EZLayout. There are no storyboards or XIBs except `LaunchScreen`.

## 0. Read the package docs first

The API and its conventions live in the package, not here. Before writing or reviewing `.ezl` code read both files
from the first source that exists:

1. Resolved SPM checkout:
   `find ~/Library/Developer/Xcode/DerivedData -maxdepth 5 -type d -path '*SourcePackages/checkouts/EZLayout'`
   → `README.md`, `Docs/BestPractices.md`
2. `https://raw.githubusercontent.com/ToMark1881/EZLayout/main/README.md` and `…/main/Docs/BestPractices.md`

Do not restate or contradict them. The pinned version is in
`control.camera.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

## 1. Inputs

- A **design**: screenshot, Figma frame, or text description. The project's design canvas is described in the
  `reference_design_canvas` memory note.
- A **target**: the ViewController / view / cell file.

If either is missing, ask.

## 2. Project rules on top of BestPractices.md

- `import EZLayout` above `import UIKit` in every file that uses `.ezl`, `.horizontal(_)`, `.uniform(_)`.
- Phases, in this order:
  - ViewController: `viewDidLoad` → `setupUI()` → `setupSubviews()` → `setupLayout()` → `output.onViewDidLoad()`
  - View / cell: `commonInit()` → `setupAppearance()` → `setupSubviews()` → `setupLayout()`
- UI elements are `private let` (or `private lazy var` when they need configuration) under `// MARK: - UI Elements`.
  Never optional, never `@IBOutlet`.
- MARK order in a ViewController: `- Injected`, `- UI Elements`, `- Private variables`, `- Lifecycle`,
  then one `extension` per conformance, then `private extension` with the setup methods.
- Values specific to the view go into `private enum Constants`. No magic numbers in `.ezl` calls.
- `usingSafeArea: true` only for a ViewController's direct subviews.
- Never write `translatesAutoresizingMaskIntoConstraints = false` or raw anchors / `NSLayoutConstraint.activate`
  in a file that uses EZLayout.
- Offset signs: bottom / right / `bottomToTop` / `trailingToLeading` offsets are negative; `insets:` are positive.
- Fonts: `.touchSans(weight:size:)`. Colors: `Assets/Colors.xcassets` and `UIColor+Extensions.swift`.
  Reuse `Sources/Common/UI Elements` (`ControlCameraButton`, `BounceButton`, `ShutterButton`) before making new ones.
- The view is dumb: `setup(with props:)` assigns values from `ViewProps`; events go to `output`.
  Actions: `button.addAction(UIAction { [weak self] _ in self?.output.onXTap() }, for: .touchUpInside)`.
- Cells: pin content to `contentView` on all four sides; `prepareForReuse()` clears what `setup` sets.

Naming: `titleLabel`, `confirmButton`, `avatarImageView`, `headerView`, `buttonsStackView`, `presetsTableView`,
`controlsCollectionView`, `contentScrollView`.

## 3. Finish

1. Build both schemes (command in `CLAUDE.md`).
2. Go through the review checklist at the end of `Docs/BestPractices.md`.
3. For a visual change, run the app in the simulator and look at the screen; report what could not be checked
   there (the camera preview needs a real device).
