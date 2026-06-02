# Localization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a working Auto / English / Simplified Chinese language setting that localizes app UI and generated user-facing text.

**Architecture:** Complete the existing `AppLanguage` path with a code-owned `AppStrings` localization layer in `Sub2APIStatusCore`. Pass the configured language from `MonitorViewModel` into SwiftUI views, status item updates, notifications, and generated report/share helpers. Keep server/user data unchanged and preserve support-safe token redaction.

**Tech Stack:** Swift 6.1, SwiftPM executable/library targets, SwiftUI/AppKit, Swift Testing.

---

## File Structure

- Create `Sources/Sub2APIStatusCore/AppStrings.swift`: language resolution and grouped localized strings/functions used by both core and app targets.
- Modify `Sources/Sub2APIStatusCore/AppConfig.swift`: add resolver/display helpers for language setting.
- Modify core generators in `Sources/Sub2APIStatusCore/*.swift`: accept `AppLanguage` or `AppStrings` where user-facing text is generated.
- Modify app views in `Sources/Sub2APIStatusBar/*.swift`: replace hard-coded UI labels with `AppStrings` where practical and add the Settings picker.
- Modify `Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift`: add focused localization tests and update existing English expectations if signatures change.
- Modify `README.md`, `README.zh-CN.md`, and `CHANGELOG.md`: document the language setting.

## Task 1: Language Resolution And String Layer

**Files:**
- Create: `Sources/Sub2APIStatusCore/AppStrings.swift`
- Modify: `Sources/Sub2APIStatusCore/AppConfig.swift`
- Test: `Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift`

- [ ] **Step 1: Write failing tests**

Add tests that assert language resolution and basic labels:

```swift
@Test func appLanguageResolvesAutoFromPreferredLanguages() {
    #expect(AppLanguage.auto.resolved(preferredLanguages: ["zh-Hans-US"]) == .zhHans)
    #expect(AppLanguage.auto.resolved(preferredLanguages: ["zh-CN"]) == .zhHans)
    #expect(AppLanguage.auto.resolved(preferredLanguages: ["en-US"]) == .en)
    #expect(AppLanguage.en.resolved(preferredLanguages: ["zh-Hans"]) == .en)
    #expect(AppLanguage.zhHans.resolved(preferredLanguages: ["en-US"]) == .zhHans)
}

@Test func appStringsReturnLocalizedStaticLabels() {
    #expect(AppStrings(language: .en).settings == "Settings")
    #expect(AppStrings(language: .zhHans).settings == "设置")
    #expect(AppStrings(language: .en).languageDisplayName(.auto) == "Auto")
    #expect(AppStrings(language: .zhHans).languageDisplayName(.auto) == "自动")
}
```

- [ ] **Step 2: Run red test**

Run: `swift test --filter appLanguageResolvesAutoFromPreferredLanguages`
Expected: FAIL because `resolved(preferredLanguages:)` and/or `AppStrings` do not exist yet.

- [ ] **Step 3: Implement language resolution and initial strings**

Add `AppStrings` with enough labels to pass the tests plus common UI labels used in later tasks. Add `AppLanguage.resolved(preferredLanguages:)` and `resolved()` helpers in `AppConfig.swift`.

- [ ] **Step 4: Run green tests**

Run: `swift test --filter appLanguageResolvesAutoFromPreferredLanguages && swift test --filter appStringsReturnLocalizedStaticLabels`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/Sub2APIStatusCore/AppStrings.swift Sources/Sub2APIStatusCore/AppConfig.swift Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift
git commit -m "feat: add localization string layer"
```

## Task 2: Localize Core Generated Text

**Files:**
- Modify: `Sources/Sub2APIStatusCore/Models.swift`
- Modify: `Sources/Sub2APIStatusCore/UsageInsights.swift`
- Modify: `Sources/Sub2APIStatusCore/OnboardingChecklist.swift`
- Modify: `Sources/Sub2APIStatusCore/RecoverySuggestion.swift`
- Modify: `Sources/Sub2APIStatusCore/UsageReport.swift`
- Modify: `Sources/Sub2APIStatusCore/DiagnosticReport.swift`
- Modify: `Sources/Sub2APIStatusCore/SupportBundleReport.swift`
- Modify: `Sources/Sub2APIStatusCore/SocialShareSummary.swift`
- Test: `Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift`

- [ ] **Step 1: Write failing tests**

Add tests for Chinese generated text and redaction:

```swift
@Test func usageReportCanRenderSimplifiedChinese() {
    let config = AppConfig(baseURL: "https://sub2api.example.com", language: .zhHans)
    let report = UsageReport.make(snapshot: .sampleConnected, config: config, now: Date(timeIntervalSince1970: 1_700_000_000), language: .zhHans)
    #expect(report.contains("状态"))
    #expect(report.contains("账户"))
}

@Test func diagnosticsRemainRedactedWhenLocalized() {
    let config = AppConfig(baseURL: "https://sub2api.example.com", authToken: "secret-token", refreshToken: "refresh-secret", language: .zhHans)
    let report = DiagnosticReport.make(snapshot: .sampleConnected, config: config, now: Date(timeIntervalSince1970: 1_700_000_000), language: .zhHans)
    #expect(report.contains("[REDACTED]"))
    #expect(!report.contains("secret-token"))
    #expect(!report.contains("refresh-secret"))
}
```

If `.sampleConnected` is not available, use the existing test fixture factory already present in the test file.

- [ ] **Step 2: Run red tests**

Run: `swift test --filter usageReportCanRenderSimplifiedChinese`
Expected: FAIL because localized signatures/output do not exist yet.

- [ ] **Step 3: Implement minimal core localization**

Thread language through core report/share/checklist/recovery/insight functions. Preserve existing English output where practical. Keep backward-compatible overloads when many existing call sites/tests use old signatures.

- [ ] **Step 4: Run core tests**

Run: `swift test`
Expected: PASS or only failures from app-target compile changes not yet updated. Fix core test regressions before continuing.

- [ ] **Step 5: Commit**

```bash
git add Sources/Sub2APIStatusCore Tests/Sub2APIStatusCoreTests/Sub2APIStatusCoreTests.swift
git commit -m "feat: localize generated app text"
```

## Task 3: Localize App UI And Runtime Language Setting

**Files:**
- Modify: `Sources/Sub2APIStatusBar/Sub2APIStatusBarApp.swift`
- Modify: `Sources/Sub2APIStatusBar/MonitorViewModel.swift`
- Modify: `Sources/Sub2APIStatusBar/LoginViews.swift`
- Modify: `Sources/Sub2APIStatusBar/MonitorPanel.swift`
- Modify: `Sources/Sub2APIStatusBar/DashboardComponents.swift`
- Modify: `Sources/Sub2APIStatusBar/ChartViews.swift`
- Modify: `Sources/Sub2APIStatusBar/QuotaViews.swift`
- Modify: `Sources/Sub2APIStatusBar/SettingsView.swift`
- Modify: `Sources/Sub2APIStatusBar/SharedViews.swift`
- Modify: `Sources/Sub2APIStatusBar/SocialShareCard.swift`

- [ ] **Step 1: Add Settings language picker**

In `GeneralSettingsSection`, add a `Language` row with `Picker` bound to `$model.settingsDraft.language` and choices from `AppLanguage.allCases` using localized display labels.

- [ ] **Step 2: Pass language into generated copy actions and notifications**

Update `MonitorViewModel` copy/report/share/notification calls to pass `config.language`.

- [ ] **Step 3: Localize high-impact UI labels**

Replace visible hard-coded labels in Settings, Login, MonitorPanel, dashboard/charts/quota, help strings, and app status tooltip with `AppStrings` values/functions. Do not translate user data or server data.

- [ ] **Step 4: Build app target**

Run: `swift build`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/Sub2APIStatusBar Sources/Sub2APIStatusCore
git commit -m "feat: add runtime language setting"
```

## Task 4: Documentation And Final Verification

**Files:**
- Modify: `README.md`
- Modify: `README.zh-CN.md`
- Modify: `CHANGELOG.md`

- [ ] **Step 1: Document language setting**

Update both READMEs Settings sections to mention Auto / English / 简体中文. Add a CHANGELOG entry for app localization.

- [ ] **Step 2: Search for missed obvious hard-coded UI strings**

Run:

```bash
rg -n 'Text\("|Label\("|Button\("|Toggle\("|\.help\("|accessibilityDescription: "|toolTip = "' Sources/Sub2APIStatusBar Sources/Sub2APIStatusCore
```

Review results. Convert missed app-owned text or document intentional exceptions in the final summary.

- [ ] **Step 3: Full verification**

Run:

```bash
swift test
swift build
```

Expected: both PASS.

- [ ] **Step 4: Re-read changed files**

Run:

```bash
git diff --stat upstream/main...HEAD
git diff --check
git status --short --branch
```

Expected: no whitespace errors; only intended files changed.

- [ ] **Step 5: Commit docs/final fixes**

```bash
git add README.md README.zh-CN.md CHANGELOG.md
# Include any final localization fixes found in Step 2.
git commit -m "docs: document language setting"
```
