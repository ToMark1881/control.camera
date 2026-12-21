---
name: viper-module
description: >
  Build, extend or review control.camera modules in the project's simplified VIPER: Wireframe (assembly +
  presentation), Presenter, Router, View with paired Input/Output protocols, ViewProps, ModuleInput/ModuleOutput.
  No Interactor, no Swinject. Includes file templates for a new module. Use when adding a screen/module/feature,
  wiring navigation between modules, adding a service, or reviewing code for architecture compliance.
  Triggers: "VIPER", "новий екран", "новий модуль", "додай модуль", "створи екран", "add screen", "new module",
  "new feature", "Wireframe", "Presenter", "Router", "ModuleInput", "ModuleOutput", "ViewProps", "архітектура".
---

# control.camera module architecture (VIPER without Interactor)

This is the Zakaz.UA VIPER (`viper-uikit-architecture` skill) reduced for a small app. Differences from it:

| Zakaz | Here |
|---|---|
| Interactor between Presenter and data | none: the Presenter calls services directly |
| Swinject `Assembly` + `ControllersFactory` | `<Module>Wireframe.createModule()` wires everything by hand |
| Router creates VCs through a factory | Router owns the destination's `Wireframe` and calls `pushFrom` / `presentIn` |
| Manager → Service → APIRequest | `Sources/Services` (storage, camera configuration, StoreKit); no network layer |
| `LS.<Feature>.<key>` strings | no localization files yet: English literals, built in the Presenter |

Do not add an Interactor, Swinject, factories or a network layer unless asked.

## Layers

```
View (BaseViewController, EZLayout) ──ViewOutput──▶ Presenter (BasePresenter) ──▶ Services (protocols)
        ▲  ViewInput.setup(with: ViewProps)            │ RouterInput
        └──────────────────────────────────────────────┤
                                                       ▼
                                   Router (BaseRouter) ─▶ <Destination>Wireframe.pushFrom / presentIn
Wireframe (BaseWireframe): creates View + Presenter + Router, injects dependencies, presents the module
```

Base classes: `Sources/Common/Base Classes`. Reference module written in code: `Sources/Content/Paywall`.

## A module

```
Sources/Content/<Module Name>/
├── Wireframe/<M>Wireframe.swift
├── Presenter/<M>Presenter.swift, <M>ModuleInput.swift, <M>ModuleOutput.swift
│             Builder/<M>ViewModelBuilder.swift                      (optional, for lists)
├── Router/<M>Router.swift, <M>RouterInput.swift, <M>RouterOutput.swift
├── View/<M>ViewController.swift, <M>ViewInput.swift, <M>ViewOutput.swift   (+ cells / views)
└── Entities/<M>ViewProps.swift                                      (+ cell view models)
```

Folder names have spaces (`Manage Presets`), type names do not (`ManagePresets…`). One type or protocol per file.

### Ownership

| Holder | Holds | Declaration |
|---|---|---|
| ViewController | Presenter | `var output: <M>ViewOutput!` |
| Presenter | View | `weak var view: <M>ViewInput!` |
| Presenter | Router | `var router: <M>RouterInput!` |
| Presenter | Parent module | `weak var moduleOutput: <M>ModuleOutput?` |
| Presenter | Service | `var <name>: <ServiceProtocol>!` set in the Wireframe |
| Router | Presenter, View | `weak var output: <M>RouterOutput!`, `weak var view: BaseViewControllerProtocol!` |
| Router | Destination wireframes | `private lazy var paywallWireframe = { PaywallWireframe() }()` |

The ViewController owns the module. Escaping closures and `Task`s capture `[weak self]`.

### Responsibilities

- **View** — code only with EZLayout (`ezl-layout` skill). Renders `ViewProps`, reports events through `output`.
  No formatting, no business branching, no service calls.
- **Presenter** — state and logic of the screen. Calls services, builds `ViewProps` (lists through a Builder),
  handles every error (message / retry / inline state), talks to the parent through `ModuleOutput`.
  Async work: `Task { @MainActor [weak self] in … }`, as in `PaywallPresenter`.
- **Router** — the only place that navigates. Opens other modules through their Wireframe and passes
  `moduleOutput`. Input data goes as parameters of the Wireframe method.
- **Wireframe** — `createModule(…)` creates the three objects and sets every `!` property; `pushFrom` /
  `presentIn` / `embeddedIn` present it and store `presentedViewController`.
- **Services** — protocol + `…Implementation`, shared instance as `static let default`. The Wireframe injects the
  protocol; nothing else touches `.default`.

## New module

1. Copy every file from `templates/` (path inside `templates/` = path inside the module folder), name it
   `<M><TemplateName>.swift`, replace `{{ name }}` with `<M>`.
2. Fill it: real `ViewProps`, `ViewOutput` events, Router methods, Wireframe presentation style, EZLayout UI.
   Remove the Wireframe method (`pushFrom` / `presentIn`) that the module does not use.
3. Add the files to `control.camera.xcodeproj/project.xcproj` (JSON-style, trailing commas allowed). The project
   has no synchronized folders, so each file needs one entry in the `files` group tree (add
   `{ "kind": "group", "path": ..., "children": [...] }` for the new folders) with a `target-membership` list
   naming **both** app targets: `"control.camera/compile-sources"` and `"Staging/compile-sources"`.
   Copy the shape of the Paywall entries; run `xcodebuild -list -project control.camera.xcodeproj` afterwards
   to check the file still parses (`plutil -lint` cannot read this format).
4. Open it from the parent module's Router; the parent Presenter conforms to `<M>ModuleOutput`.
5. Build both schemes (command in `CLAUDE.md`).

## Local conventions win

Older modules differ: `…Protocol` suffixes (`MainCameraViewOutputProtocol`), storyboard-based Wireframes
(`storyboardName()` / `identifier()` + `initializeController()`), XIB cells. In files you touch there, follow what
is there. New modules follow the templates.

## Review checklist

- [ ] Module has all files; one type per file; names follow the tree above.
- [ ] Wireframe sets every `!` property; services injected as protocols.
- [ ] `weak` on view / output / moduleOutput; `[weak self]` in escaping closures and Tasks.
- [ ] Presenter builds `ViewProps`; View does no formatting or business branching.
- [ ] Navigation only in the Router, through Wireframes; result returned through `ModuleOutput`.
- [ ] UI in code with EZLayout; no new storyboard/XIB; no raw anchors next to `.ezl`.
- [ ] No swallowed errors, no force unwraps beyond the injected-IUO convention.
- [ ] New files are in both app targets; both schemes build.
