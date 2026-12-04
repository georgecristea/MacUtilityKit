# MacUtilityKit

A shared **SwiftUI toolkit for macOS menu bar utilities**: one layout/theme system plus reusable
building blocks, so several small apps look and behave alike while each keeps its own brand color
and symbol. Public Swift package, consumed by VoxKey, ClipVault and Upkeep through
`.package(url: "https://github.com/georgecristea/MacUtilityKit.git", from: …)`.

## What it exports

```
Sources/MacUtilityKit/
  MUKTheme.swift           MUKBrand, MUKTheme (sizing + semantic colors), MUKStatusMessage
  MUKComponents.swift      MUKBrandIcon, MUKCard, MUKPopoverBackground, MUKLevelMeter, MUKStatusChip,
                           MUKPrimaryButton
  MUKViews.swift           MUKPopoverShell, MUKHeader, MUKBackHeader, MUKIconButton, MUKStatusFooter,
                           MUKBadge, MUKSettingsRow, MUKProgressBar, MUKEmptyState
  MUKPermissions.swift     MUKPermissionState, MUKPermissions (microphone + accessibility)
  MUKOnboarding.swift      MUKPermissionRequirement, MUKOnboardingView (first-run checklist)
  MUKHotkey*.swift         MUKHotkey, MUKHotkeyEngine (hold), MUKHotkeyRecorder, conflict checks
  MUKGlobalShortcut.swift  tap-to-trigger shortcut (NSEvent monitors; needs Accessibility)
  MUKCarbonHotKey.swift    tap-to-trigger shortcut via Carbon (no permission, consumes the key)
  MUKKeyboardLayout.swift  key code <-> character in the current keyboard layout
  MUKPasteInjector.swift   synthesized ⌘V (layout-aware) + pasteboard snapshot/restore
  MUKPreviewPanel.swift    floating, non-activating preview panel
  MUKHardware.swift        chip / RAM / core detection
  MUKLaunchAtLoginManager.swift   LaunchAgent-based launch-at-login
Sources/MUKUpdater/            (separate product, links Sparkle 2)
  MUKUpdater.swift         MUKUpdater (background check, download, install when the app is idle),
                           MUKUpdateSettings (settings rows)
```

## Conventions

- **The host app sets `MUKTheme.brand` once at launch** (name, tagline, symbol, accent + secondary
  accent). Every component reads the brand for color/gradient/glyph — never hardcode app-specific
  colors here.
- Components are **app-agnostic and reusable**. If something is specific to one app, it belongs in
  that app, not here. When a consuming app needs a new reusable UI pattern, add it here so all apps
  benefit.
- Sizing/spacing constants live in `MUKTheme` (`popoverWidth/Height`, `rowRadius`, `cardRadius`,
  `edgePadding`, …). Use them instead of magic numbers.
- `MUKPopoverShell` is the standard popover frame (header + divider + content + optional status
  footer). In-popover navigation (main ↔ settings ↔ about) uses `MUKHeader` for the root and
  `MUKBackHeader` for sub-screens.

## Build and release

```sh
swift build
```

Pure SwiftUI/AppKit, no third-party dependencies, macOS 13+. To develop against an app, run
`swift package edit MacUtilityKit --path ../MacUtilityKit` in the app repo. A change ships by
merging to `main`: the apps depend on the `main` branch (no version tags), and pick a change up with
`swift package update MacUtilityKit`, which records the exact commit in their `Package.resolved`.
