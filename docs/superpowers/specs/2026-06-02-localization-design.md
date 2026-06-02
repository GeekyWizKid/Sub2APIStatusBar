# Localization Design

## Purpose

Sub2API Status Bar should support users who prefer English or Simplified Chinese without making the macOS menu bar app feel heavier. The first localization slice will add an in-app language setting with Auto, English, and 简体中文 choices, then localize both visible UI and generated text that users copy or receive as local notifications.

The project already has a partial foundation:

- `AppLanguage` exists with `auto`, `zhHans`, and `en` cases.
- `AppConfig.language` is already persisted and can be seeded from `SUB2API_LANGUAGE`.
- The Settings language picker was intentionally removed earlier because localization was not wired.
- Most UI and generated report text is still hard-coded in English.

This design turns the existing language field into a working preference instead of adding a parallel system.

## Scope

### In Scope

- Add a working Settings language picker: Auto, English, 简体中文.
- Resolve `AppLanguage.auto` from the current system locale at render/generation time.
- Localize app-owned text in:
  - login and connection views,
  - monitor panel,
  - dashboard cards,
  - charts and quota views,
  - Settings sections,
  - update checking UI,
  - button labels, help strings, accessibility labels, and menu bar tooltip text.
- Localize generated app text in:
  - usage insights,
  - local insight notifications,
  - recovery suggestions,
  - onboarding checklist,
  - usage report copy,
  - diagnostics copy,
  - support bundle copy,
  - social share summary and share card labels.
- Keep user and server data unchanged: emails, account names, URLs, model names, release names, server error messages, currency amounts, and raw metrics are not translated.
- Add focused tests for language resolution, config persistence, English compatibility, Simplified Chinese output, and token redaction in localized generated text.
- Update README, README.zh-CN, and CHANGELOG for the new language setting.

### Out of Scope

- Adding more languages beyond English and Simplified Chinese.
- Shipping external translator workflows, `.xliff` export, or App Store localization metadata.
- Translating backend-provided text or GitHub release content.
- Replacing all existing tests with locale snapshots.
- Changing the app's data model, network endpoints, update mechanism, or credential storage behavior.

## Recommended Approach

Use a code-owned localization layer in `Sub2APIStatusCore`, not Apple `.strings` or `.xcstrings` resources for this first PR.

Reasons:

- The app is a SwiftPM executable with a reusable core library, and many user-facing strings are generated in core types.
- The requested language can change at runtime from Settings; code-based lookup makes immediate refresh straightforward.
- Tests can assert localized output directly without an Xcode project or bundle-resource edge cases.
- The repo already started with `AppLanguage`, so the smallest coherent change is to complete that path.

Apple resource localization remains a valid future migration if the project grows to many languages or needs translator tooling.

## Architecture

### Language Resolution

Add a small resolver in core, for example:

- `AppLanguage.resolved(preferredLanguages:) -> AppLanguage`
- `AppLanguage.currentResolved() -> AppLanguage`

Rules:

- `.en` resolves to `.en`.
- `.zhHans` resolves to `.zhHans`.
- `.auto` resolves to `.zhHans` when the preferred language starts with `zh`, `zh-Hans`, `zh-CN`, or another Simplified Chinese compatible identifier.
- `.auto` resolves to `.en` for everything else.

The resolver should be deterministic and directly testable by passing language identifiers instead of depending only on the live machine locale.

### Localization API

Create a small code localization layer in `Sub2APIStatusCore`, for example:

- `AppStrings`
- `LocalizedStringKey` is not used as the storage type because core-generated reports need plain `String`.
- `AppStrings(language: AppLanguage, preferredLanguages: [String] = Locale.preferredLanguages)` resolves the effective language once and exposes methods/properties that return `String`.

The API should support two patterns:

1. Static labels:
   - settings title,
   - button labels,
   - section headings,
   - update status labels.
2. Dynamic sentences:
   - stale data label,
   - quota remaining text,
   - token surge insight detail,
   - generated report lines.

Avoid a giant untyped dictionary for dynamic strings. Prefer grouped computed properties and functions so call sites remain discoverable and compiler-checked.

### UI Integration

`MonitorViewModel` already publishes `config` and `settingsDraft`, so SwiftUI can refresh when `config.language` changes.

Expected UI flow:

1. User opens Settings.
2. User changes `Language` picker in General.
3. User clicks Save.
4. `saveSettings()` persists `settingsDraft.language`.
5. `config.language` updates.
6. `MonitorPanel`, Settings, menu bar title/tooltip, and generated copy actions use the new language on next render/action.

For views, use a lightweight helper from the model or local computed value:

- `let strings = AppStrings(language: model.config.language)` for committed settings.
- `let strings = AppStrings(language: model.settingsDraft.language)` inside editable Settings controls when the picker itself should update immediately while editing.

The language picker belongs in `GeneralSettingsSection`, near other app-wide preferences. Its choices should be:

- `Auto`
- `English`
- `简体中文`

The display names may remain self-identifying so users can recover if they choose an unfamiliar language.

### Core Generated Text Integration

Core report and summary generators should accept a language or strings object rather than reaching into global UI state.

Target shape:

- `UsageReport.make(snapshot:config:now:language:)`
- `DiagnosticReport.make(snapshot:config:now:language:)`
- `SupportBundleReport.make(snapshot:config:now:language:)`
- `SocialShareSummary.make(snapshot:config:now:language:)`
- usage insight builders receive language through config or explicit parameters where they already receive thresholds/settings.

The exact signatures can vary to keep diffs small, but the dependency direction should stay clear:

- `Sub2APIStatusCore` does not import SwiftUI or AppKit.
- `Sub2APIStatusBar` passes `model.config.language` into core generators.
- Tests can call core generators with `.en` and `.zhHans` directly.

### Notifications

Local notifications should use the configured app language at the time the notification is created. If the user changes language later, already-delivered macOS notification text does not need to change.

`InsightNotifier` should receive either `AppLanguage` or `AppStrings` through the existing notification path. Keep notification identifiers stable and language-independent.

### Diagnostics And Support Bundle

Diagnostics and support bundle text should be user-readable in the selected language, but token redaction and support safety are higher priority than translation.

Rules:

- Continue redacting access tokens, refresh tokens, passwords, and secret-looking values.
- Keep raw URLs, account email, app version, refresh interval, and menu bar metric values intact.
- It is acceptable to keep a few stable technical field names in English if changing them would make support parsing brittle.
- Tests must cover redaction for both English and Simplified Chinese output.

### Social Share Card

The share summary and image card should use localized labels and punchline text. Numeric values, model names, and dates stay formatted consistently with the existing app unless a focused formatter change is required.

The card renderer should receive localized strings from `SocialShareSummary` rather than reimplementing language decisions inside drawing code.

## File Plan

Likely files to create:

- `Sources/Sub2APIStatusCore/AppStrings.swift`

Likely files to modify:

- `Sources/Sub2APIStatusCore/AppConfig.swift`
- `Sources/Sub2APIStatusCore/Models.swift`
- `Sources/Sub2APIStatusCore/UsageInsights.swift`
- `Sources/Sub2APIStatusCore/InsightAlertPolicy.swift`
- `Sources/Sub2APIStatusCore/OnboardingChecklist.swift`
- `Sources/Sub2APIStatusCore/RecoverySuggestion.swift`
- `Sources/Sub2APIStatusCore/UsageReport.swift`
- `Sources/Sub2APIStatusCore/DiagnosticReport.swift`
- `Sources/Sub2APIStatusCore/SupportBundleReport.swift`
- `Sources/Sub2APIStatusCore/SocialShareSummary.swift`
- `Sources/Sub2APIStatusBar/Sub2APIStatusBarApp.swift`
- `Sources/Sub2APIStatusBar/MonitorViewModel.swift`
- `Sources/Sub2APIStatusBar/LoginViews.swift`
- `Sources/Sub2APIStatusBar/MonitorPanel.swift`
- `Sources/Sub2APIStatusBar/DashboardComponents.swift`
- `Sources/Sub2APIStatusBar/ChartViews.swift`
- `Sources/Sub2APIStatusBar/QuotaViews.swift`
- `Sources/Sub2APIStatusBar/SettingsView.swift`
- `Sources/Sub2APIStatusBar/SharedViews.swift`
- `Sources/Sub2APIStatusBar/SocialShareCard.swift`
- `Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift`
- `README.md`
- `README.zh-CN.md`
- `CHANGELOG.md`

The implementation plan may split these into smaller tasks to keep each commit reviewable.

## Testing Strategy

Run narrow tests first, then full checks:

1. Add unit tests for `AppLanguage` resolution:
   - `.en` stays English.
   - `.zhHans` stays Simplified Chinese.
   - `.auto` with `zh-Hans` resolves Simplified Chinese.
   - `.auto` with `en-US` resolves English.
2. Add unit tests for config persistence:
   - saved `language` round-trips.
   - old config without `language` decodes as `.auto`.
   - `SUB2API_LANGUAGE=zh-Hans` seeds defaults.
3. Add core output tests:
   - English report retains existing important labels.
   - Simplified Chinese report contains Chinese labels.
   - diagnostics/support bundle redacts secrets in both languages.
   - insight/recovery/checklist output changes with language.
4. Add UI-level compile verification through `swift build`.
5. Run:
   - `swift test`
   - `swift build`

Manual verification for the final implementation:

- Launch app with default Auto on an English system and confirm English UI.
- Set language to 简体中文, save, reopen panel, confirm visible UI changes.
- Copy Usage Report, Diagnostics, Support Bundle, and Share Card; confirm selected-language labels and redaction.
- Switch back to English and confirm UI/report labels return to English.

## Documentation Updates

`README.md` should mention the Language setting under Settings. `README.zh-CN.md` should describe Auto / English / 简体中文 in Chinese. `CHANGELOG.md` should add an unreleased or next-version entry consistent with the existing format.

The PR body should call out:

- language setting added,
- UI and generated text localized,
- no telemetry added,
- diagnostics remain token-redacted,
- checks run.

## Risks And Mitigations

### Risk: PR becomes too large

Mitigation: keep the architecture simple, avoid Apple resource migration, and split implementation commits by localization infrastructure, UI/generated text wiring, and docs/tests.

### Risk: English behavior regresses

Mitigation: preserve existing English strings where practical and add focused tests for existing report/menu/status labels.

### Risk: Generated support text becomes harder to parse

Mitigation: translate human-facing wording but preserve raw values and any field names that are likely to be used for support triage.

### Risk: Some text remains hard-coded

Mitigation: run `rg` over Swift string-heavy UI patterns before final verification and explicitly document any intentionally untranslated strings.

### Risk: Runtime language switching misses menu bar tooltip/title

Mitigation: after saving settings, call the existing status item update path or trigger snapshot-change handling so menu bar text uses the new language immediately.

## Acceptance Criteria

- Settings exposes a working Language picker with Auto, English, and 简体中文.
- Selecting English produces English UI and generated app text.
- Selecting 简体中文 produces Simplified Chinese UI and generated app text.
- Auto follows system preferred language for English vs Simplified Chinese.
- Usage Report, Diagnostics, Support Bundle, Social Share text/card, insights, notifications, recovery suggestions, and onboarding checklist use the selected language.
- Server-provided/user data remains unmodified.
- Diagnostics and support bundle remain token-redacted.
- README, README.zh-CN, and CHANGELOG document the feature.
- `swift test` and `swift build` pass.

## Approval Gate

This spec is ready for implementation planning after review. Implementation should start with a detailed plan saved under `docs/superpowers/plans/` and should use small, verifiable commits.
