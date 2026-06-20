import SwiftUI
import Sub2APIStatusCore

struct SettingsView: View {
    @ObservedObject var model: MonitorViewModel
    @Environment(\.dismiss) private var dismiss

    private var strings: AppStrings { AppStrings(language: model.settingsDraft.language) }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !model.config.accounts.isEmpty {
                        AccountSettingsSection(model: model)
                    }
                    GeneralSettingsSection(model: model)
                    AlertSettingsSection(model: model)
                    InsightSettingsSection(model: model)
                    UpdateSettingsSection(model: model)
                    LoginSettingsSection(model: model, dismiss: dismiss)
                    DiagnosticsSettingsSection(model: model)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let error = model.settingsError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.red.opacity(0.08))
            }

            Divider()
            footer
        }
        .frame(width: 520, height: 680)
        .background(PanelBackground())
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.blue)
                .frame(width: 34, height: 34)
                .background(Color.blue.opacity(0.13), in: RoundedRectangle(cornerRadius: 8))

            Text(strings.settings)
                .font(.title2.bold())

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(PanelColors.elevatedSurface.opacity(0.88))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(PanelColors.border)
                .frame(height: 1)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button(strings.cancel) {
                dismiss()
            }
            Button(strings.save) {
                model.saveSettings()
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(PanelColors.elevatedSurface.opacity(0.92))
    }
}

struct AccountSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).accounts) {
            SettingsControlRow(title: AppStrings(language: model.settingsDraft.language).text(en: "Active Account", zhHans: "当前账户")) {
                Picker("", selection: Binding(
                    get: { model.config.selectedAccountID ?? "" },
                    set: { id in
                        if let account = model.config.accounts.first(where: { $0.id == id }) {
                            model.selectAccount(account)
                            model.settingsDraft = model.config
                        }
                    }
                )) {
                    ForEach(model.config.accounts) { account in
                        Text(account.displayName).tag(account.id)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct GeneralSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    private var strings: AppStrings { AppStrings(language: model.settingsDraft.language) }

    var body: some View {
        SettingsSection(title: strings.general) {
            VStack(spacing: 8) {
                SettingsControlRow(title: strings.baseURL) {
                    TextField("https://sub2api.example.com", text: $model.settingsDraft.baseURL)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: .infinity)
                }

                SettingsControlRow(title: strings.languageSetting) {
                    Picker("", selection: $model.settingsDraft.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(strings.languageDisplayName(language)).tag(language)
                        }
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.small)
                    .frame(maxWidth: 320, alignment: .leading)
                }

                SettingsControlRow(title: strings.menuBar) {
                    Toggle(strings.showText, isOn: $model.settingsDraft.showsMenuBarText)
                }

                SettingsControlRow(title: strings.metric) {
                    Picker("", selection: $model.settingsDraft.menuBarMetric) {
                        ForEach(MenuBarMetric.allCases) { metric in
                            Text(strings.menuBarMetricDisplayName(metric)).tag(metric)
                        }
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.small)
                    .disabled(!model.settingsDraft.showsMenuBarText)
                    .frame(maxWidth: .infinity)
                }

                SettingsControlRow(title: strings.startup) {
                    Toggle(strings.launchAtLogin, isOn: Binding(
                        get: { model.launchAtLoginEnabled },
                        set: { model.setLaunchAtLogin($0) }
                    ))
                }

                SettingsControlRow(title: strings.refresh) {
                    Slider(value: $model.settingsDraft.refreshIntervalSeconds, in: 5...300, step: 5)
                        .frame(maxWidth: .infinity)
                    Text("\(Int(model.settingsDraft.refreshIntervalSeconds))s")
                        .font(.callout.monospacedDigit())
                        .frame(width: 42, alignment: .trailing)
                }

                SettingsControlRow(title: strings.token) {
                    SecureField(strings.bearerToken, text: $model.settingsDraft.authToken)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: .infinity)
                }
            }

            if let error = model.launchAtLoginError {
                MessageRow(message: error)
            }
        }
    }
}

struct AlertSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).alerts) {
            VStack(spacing: 8) {
                SettingsControlRow(title: AppStrings(language: model.settingsDraft.language).notify) {
                    Toggle(AppStrings(language: model.settingsDraft.language).usageInsights, isOn: $model.settingsDraft.insightAlertSettings.isEnabled)
                }

                SettingsControlRow(title: AppStrings(language: model.settingsDraft.language).text(en: "Level", zhHans: "级别")) {
                    Picker("", selection: $model.settingsDraft.insightAlertSettings.minimumSeverity) {
                        Text(AppStrings(language: model.settingsDraft.language).warning).tag(MonitorSeverity.warning)
                        Text(AppStrings(language: model.settingsDraft.language).errorOnly).tag(MonitorSeverity.error)
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.small)
                    .frame(maxWidth: 320, alignment: .leading)
                }

                SettingsControlRow(title: AppStrings(language: model.settingsDraft.language).text(en: "Quiet", zhHans: "静默")) {
                    Slider(value: $model.settingsDraft.insightAlertSettings.cooldownMinutes, in: 5...360, step: 5)
                        .frame(maxWidth: .infinity)
                    Text("\(Int(model.settingsDraft.insightAlertSettings.cooldownMinutes))m")
                        .font(.callout.monospacedDigit())
                        .frame(width: 48, alignment: .trailing)
                }

                InsightNotificationPermissionRow(model: model)
            }
        }
    }
}

struct InsightSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).insights) {
            VStack(spacing: 8) {
                ThresholdSliderRow(
                    title: "Quota warn",
                    value: $model.settingsDraft.insightThresholds.quotaWarningProgress,
                    range: 0.5...0.95,
                    step: 0.05,
                    valueText: StatusFormatters.percent(model.settingsDraft.insightThresholds.quotaWarningProgress)
                )

                ThresholdSliderRow(
                    title: "Quota critical",
                    value: $model.settingsDraft.insightThresholds.quotaCriticalProgress,
                    range: 0.75...1,
                    step: 0.05,
                    valueText: StatusFormatters.percent(model.settingsDraft.insightThresholds.quotaCriticalProgress)
                )

                ThresholdSliderRow(
                    title: "Balance warn",
                    value: $model.settingsDraft.insightThresholds.lowBalanceDays,
                    range: 1...14,
                    step: 1,
                    valueText: "\(Int(model.settingsDraft.insightThresholds.lowBalanceDays))d"
                )

                SettingsControlRow(title: "Monthly budget") {
                    TextField(
                        "0",
                        value: $model.settingsDraft.insightThresholds.monthlyBudgetUSD,
                        format: .number.precision(.fractionLength(0...2))
                    )
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)
                    Text("USD")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                ThresholdSliderRow(
                    title: "Token surge",
                    value: $model.settingsDraft.insightThresholds.tokenSurgeRatio,
                    range: 1.1...3,
                    step: 0.05,
                    valueText: "\(Int(model.settingsDraft.insightThresholds.tokenSurgeRatio * 100))%"
                )

                ThresholdSliderRow(
                    title: "Spend surge",
                    value: $model.settingsDraft.insightThresholds.spendSurgeRatio,
                    range: 1.1...3,
                    step: 0.05,
                    valueText: "\(Int(model.settingsDraft.insightThresholds.spendSurgeRatio * 100))%"
                )

                ThresholdSliderRow(
                    title: "Model share",
                    value: $model.settingsDraft.insightThresholds.modelConcentrationShare,
                    range: 0.5...0.95,
                    step: 0.05,
                    valueText: StatusFormatters.percent(model.settingsDraft.insightThresholds.modelConcentrationShare)
                )

                ThresholdSliderRow(
                    title: "Latency",
                    value: $model.settingsDraft.insightThresholds.latencyWarningMs,
                    range: 5_000...60_000,
                    step: 1_000,
                    valueText: latencyThresholdText
                )
            }
        }
    }

    private var latencyThresholdText: String {
        String(format: "%.0fs", model.settingsDraft.insightThresholds.latencyWarningMs / 1_000)
    }
}

struct InsightNotificationPermissionRow: View {
    @ObservedObject var model: MonitorViewModel

    private var summary: InsightNotificationPermissionSummary {
        InsightNotificationPermissionSummary.make(
            settings: model.settingsDraft.insightAlertSettings,
            authorization: model.notificationAuthorization
        )
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 28, height: 28)
                .background(iconColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 3) {
                Text(summary.title)
                    .font(.callout.weight(.semibold))
                Text(summary.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            if let action = summary.action {
                Button(actionLabel(for: action)) {
                    perform(action)
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
        .onAppear {
            model.refreshNotificationAuthorization()
        }
    }

    private var iconName: String {
        switch summary.action {
        case .requestPermission:
            "bell.badge"
        case .openSystemSettings:
            "bell.slash"
        case nil:
            model.settingsDraft.insightAlertSettings.isEnabled ? "bell.fill" : "bell"
        }
    }

    private var iconColor: Color {
        switch summary.action {
        case .requestPermission:
            .orange
        case .openSystemSettings:
            .red
        case nil:
            model.settingsDraft.insightAlertSettings.isEnabled ? .green : .secondary
        }
    }

    private func actionLabel(for action: InsightNotificationPermissionAction) -> String {
        switch action {
        case .requestPermission:
            "Enable"
        case .openSystemSettings:
            "Open Settings"
        }
    }

    private func perform(_ action: InsightNotificationPermissionAction) {
        switch action {
        case .requestPermission:
            model.requestNotificationAuthorization()
        case .openSystemSettings:
            model.openNotificationSettings()
        }
    }
}

struct ThresholdSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let valueText: String

    var body: some View {
        SettingsControlRow(title: title) {
            Slider(value: $value, in: range, step: step)
                .frame(maxWidth: .infinity)
            Text(valueText)
                .font(.callout.monospacedDigit())
                .frame(width: 48, alignment: .trailing)
        }
    }
}

struct SettingsControlRow<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PanelColors.elevatedSurface.opacity(0.88), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(PanelColors.border, lineWidth: 1)
        )
    }
}

struct LoginSettingsSection: View {
    @ObservedObject var model: MonitorViewModel
    let dismiss: DismissAction

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).login) {
            TextField("Email", text: $model.loginEmail)
                .textFieldStyle(.roundedBorder)
            SecureField("Password", text: $model.loginPassword)
                .textFieldStyle(.roundedBorder)
            Button {
                model.loginAndSave()
            } label: {
                Label(AppStrings(language: model.settingsDraft.language).loginAndSaveAccount, systemImage: "person.crop.circle.badge.plus")
            }
            .disabled(!LoginFormState(baseURL: model.settingsDraft.baseURL, email: model.loginEmail, password: model.loginPassword).canSubmit || model.isLoggingIn)

            Button(role: .destructive) {
                model.disconnect()
                dismiss()
            } label: {
                Label(AppStrings(language: model.settingsDraft.language).removeCurrentAccount, systemImage: "person.crop.circle.badge.xmark")
            }
            .disabled(model.config.selectedAccountID == nil && model.config.authToken.isEmpty && model.settingsDraft.authToken.isEmpty)
        }
    }
}

struct DiagnosticsSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).diagnostics) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Button {
                        model.copySocialShareCard()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).copyShareCard, systemImage: "square.and.arrow.up")
                    }
                    .disabled(!model.snapshot.connected)

                    Button {
                        model.copyUsageReport()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).copyUsageReport, systemImage: "chart.line.text.clipboard")
                    }
                    .disabled(!model.snapshot.connected)
                }

                HStack {
                    Button {
                        model.copyDiagnostics()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).copyDiagnostics, systemImage: "doc.on.doc")
                    }

                    Button {
                        model.copySupportBundle()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).copySupportBundle, systemImage: "doc.text")
                    }

                    Button {
                        model.revealConfigFile()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).showConfig, systemImage: "folder")
                    }
                }
            }
            .buttonStyle(.borderless)
        }
    }
}

struct UpdateSettingsSection: View {
    @ObservedObject var model: MonitorViewModel

    var body: some View {
        SettingsSection(title: AppStrings(language: model.settingsDraft.language).updates) {
            HStack {
                Spacer()
                if model.isCheckingForUpdates {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let updateInfo = model.updateInfo, updateInfo.isUpdateAvailable {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(updateInfo.statusText)
                            .font(.callout.weight(.medium))
                        Text(updateInfo.latestRelease.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            } else if let message = model.updateStatusMessage {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Text(AppStrings(language: model.settingsDraft.language).githubReleaseCheck)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Button {
                    model.checkForUpdates()
                } label: {
                    Label(AppStrings(language: model.settingsDraft.language).checkNow, systemImage: "arrow.clockwise")
                }
                .disabled(model.isCheckingForUpdates)

                if model.updateInfo?.isUpdateAvailable == true {
                    Button {
                        model.openLatestRelease()
                    } label: {
                        Label(AppStrings(language: model.settingsDraft.language).openRelease, systemImage: "safari")
                    }
                }
            }
            .buttonStyle(.borderless)
        }
    }
}

struct UpdateAvailableBanner: View {
    let info: UpdateInfo
    var language: AppLanguage = .en
    let openRelease: () -> Void

    private var strings: AppStrings { AppStrings(language: language) }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 2) {
                Text(info.statusText)
                    .font(.callout.weight(.semibold))
                Text(strings.downloadLatestRelease)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                openRelease()
            } label: {
                Image(systemName: "safari")
            }
            .buttonStyle(.borderless)
            .help(strings.openRelease)
        }
        .padding(10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
