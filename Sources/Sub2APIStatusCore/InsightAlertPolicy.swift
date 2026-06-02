import Foundation

public struct InsightAlert: Equatable, Sendable {
    public let fingerprint: String
    public let title: String
    public let body: String
    public let severity: MonitorSeverity

    public init(
        fingerprint: String,
        title: String,
        body: String,
        severity: MonitorSeverity
    ) {
        self.fingerprint = fingerprint
        self.title = title
        self.body = body
        self.severity = severity
    }
}

public struct InsightAlertPolicy: Equatable, Sendable {
    public var settings: InsightAlertSettings

    public init(settings: InsightAlertSettings) {
        self.settings = settings
        self.settings.normalize()
    }

    public func nextAlert(
        from insights: UsageInsights,
        lastAlertedAtByFingerprint: [String: Date],
        now: Date,
        language: AppLanguage = .en
    ) -> InsightAlert? {
        guard settings.isEnabled else {
            return nil
        }

        return insights.items
            .filter { item in item.severity.sortRank >= settings.minimumSeverity.sortRank }
            .compactMap { item -> InsightAlert? in
                let fingerprint = "\(item.kind.rawValue)-\(item.title)-\(item.severity.rawValue)"
                if let lastAlertedAt = lastAlertedAtByFingerprint[fingerprint],
                   now.timeIntervalSince(lastAlertedAt) < settings.cooldownMinutes * 60 {
                    return nil
                }

                return InsightAlert(
                    fingerprint: fingerprint,
                    title: item.title,
                    body: item.detail,
                    severity: item.severity
                )
            }
            .first
    }

    public func staleDataAlert(
        from snapshot: MonitorSnapshot,
        refreshIntervalSeconds: Double,
        lastAlertedAtByFingerprint: [String: Date],
        now: Date,
        language: AppLanguage = .en
    ) -> InsightAlert? {
        let strings = AppStrings(language: language)
        guard settings.isEnabled,
              MonitorSeverity.warning.sortRank >= settings.minimumSeverity.sortRank,
              snapshot.isStale(now: now, refreshIntervalSeconds: refreshIntervalSeconds),
              let lastUpdatedAt = snapshot.lastUpdatedAt else {
            return nil
        }

        let fingerprint = "monitor-Stale Data-warning"
        if let lastAlertedAt = lastAlertedAtByFingerprint[fingerprint],
           now.timeIntervalSince(lastAlertedAt) < settings.cooldownMinutes * 60 {
            return nil
        }

        return InsightAlert(
            fingerprint: fingerprint,
            title: strings.staleData,
            body: strings.text(en: "Sub2API usage has not refreshed for \(StatusFormatters.duration(seconds: now.timeIntervalSince(lastUpdatedAt))). Check the server or retry refresh.", zhHans: "Sub2API 用量已 \(StatusFormatters.duration(seconds: now.timeIntervalSince(lastUpdatedAt))) 未刷新。请检查服务器或重试刷新。"),
            severity: .warning
        )
    }
}

public enum InsightNotificationAuthorization: String, Equatable, Sendable {
    case authorized
    case denied
    case notDetermined
}

public enum InsightNotificationPermissionAction: Equatable, Sendable {
    case requestPermission
    case openSystemSettings
}

public struct InsightNotificationPermissionSummary: Equatable, Sendable {
    public let title: String
    public let detail: String
    public let action: InsightNotificationPermissionAction?

    public init(
        title: String,
        detail: String,
        action: InsightNotificationPermissionAction?
    ) {
        self.title = title
        self.detail = detail
        self.action = action
    }

    public static func make(
        settings: InsightAlertSettings,
        authorization: InsightNotificationAuthorization,
        language: AppLanguage = .en
    ) -> InsightNotificationPermissionSummary {
        let strings = AppStrings(language: language)
        guard settings.isEnabled else {
            return InsightNotificationPermissionSummary(
                title: strings.text(en: "Alerts off", zhHans: "提醒已关闭"),
                detail: strings.text(en: "Turn on insight alerts to receive local notifications.", zhHans: "开启洞察提醒以接收本地通知。"),
                action: nil
            )
        }

        switch authorization {
        case .authorized:
            return InsightNotificationPermissionSummary(
                title: strings.text(en: "Notifications ready", zhHans: "通知已就绪"),
                detail: strings.text(en: "macOS alerts can be delivered for \(settings.minimumSeverity.rawValue) insights.", zhHans: "macOS 可发送 \(settings.minimumSeverity.rawValue) 级别洞察提醒。"),
                action: nil
            )
        case .notDetermined:
            return InsightNotificationPermissionSummary(
                title: strings.text(en: "Permission needed", zhHans: "需要通知权限"),
                detail: strings.text(en: "Allow notifications so Sub2API can warn you when usage needs attention.", zhHans: "允许通知后，Sub2API 可在用量需要关注时提醒你。"),
                action: .requestPermission
            )
        case .denied:
            return InsightNotificationPermissionSummary(
                title: strings.text(en: "Notifications blocked", zhHans: "通知被阻止"),
                detail: strings.text(en: "Open macOS notification settings and allow Sub2API alerts.", zhHans: "打开 macOS 通知设置并允许 Sub2API 提醒。"),
                action: .openSystemSettings
            )
        }
    }
}
