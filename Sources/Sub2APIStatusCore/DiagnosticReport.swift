import Foundation

public enum DiagnosticReport {
    public static func make(
        config: AppConfig,
        snapshot: MonitorSnapshot,
        appVersion: String,
        notificationAuthorization: InsightNotificationAuthorization? = nil,
        osVersion: String = ProcessInfo.processInfo.operatingSystemVersionString,
        language: AppLanguage? = nil
    ) -> String {
        let now = Date()
        let strings = AppStrings(language: language ?? .en)
        let reportLanguage = language ?? .en
        let isStale = snapshot.isStale(now: now, refreshIntervalSeconds: config.refreshIntervalSeconds)
        var lines = [
            strings.text(en: "Sub2API Status Bar Diagnostics", zhHans: "Sub2API Status Bar 诊断"),
            "\(strings.text(en: "Version", zhHans: "版本")): \(appVersion)",
            "OS: \(osVersion)",
            "\(strings.status): \(snapshot.statusLabel(now: now, refreshIntervalSeconds: config.refreshIntervalSeconds, language: reportLanguage))",
            "\(strings.text(en: "Connected", zhHans: "连接状态")): \(yesNo(snapshot.connected, strings: strings))",
            "\(strings.text(en: "Data Freshness", zhHans: "数据新鲜度")): \(isStale ? strings.text(en: "stale", zhHans: "过期") : strings.text(en: "fresh", zhHans: "新鲜"))",
            "\(strings.baseURL): \(config.baseURL)",
            "\(strings.text(en: "Refresh Interval", zhHans: "刷新间隔")): \(Int(config.refreshIntervalSeconds))s",
            "\(strings.text(en: "Menu Bar Text", zhHans: "菜单栏文字")): \(config.showsMenuBarText ? strings.text(en: "shown", zhHans: "显示") : strings.text(en: "hidden", zhHans: "隐藏"))",
            "\(strings.text(en: "Menu Bar Metric", zhHans: "菜单栏指标")): \(config.menuBarMetric.rawValue)",
            "\(strings.text(en: "Language", zhHans: "语言")): \(config.language.rawValue)",
            "\(strings.text(en: "Insight Alerts", zhHans: "洞察提醒")): \(config.insightAlertSettings.isEnabled ? strings.text(en: "enabled", zhHans: "已开启") : strings.text(en: "disabled", zhHans: "已关闭"))",
            "\(strings.text(en: "Insight Alert Level", zhHans: "洞察提醒级别")): \(config.insightAlertSettings.minimumSeverity.rawValue)",
            "\(strings.text(en: "Insight Alert Cooldown", zhHans: "洞察提醒冷却")): \(Int(config.insightAlertSettings.cooldownMinutes))m",
            "\(strings.text(en: "Monthly Budget", zhHans: "月度预算")): \(StatusFormatters.currency(config.insightThresholds.monthlyBudgetUSD))",
            "\(strings.text(en: "Spend Surge Threshold", zhHans: "花费激增阈值")): \(Int(config.insightThresholds.spendSurgeRatio * 100))%",
            "\(strings.text(en: "Notification Permission", zhHans: "通知权限")): \(notificationAuthorization?.rawValue ?? strings.text(en: "unknown", zhHans: "未知"))",
            "\(strings.accounts): \(config.accounts.count)",
            "\(strings.text(en: "Selected Account", zhHans: "当前账户")): \(config.selectedAccount?.displayName ?? strings.text(en: "none", zhHans: "无"))",
            "\(strings.text(en: "Access Token", zhHans: "访问令牌")): \(config.authToken.isEmpty ? strings.text(en: "missing", zhHans: "缺失") : strings.text(en: "present", zhHans: "存在"))",
            "\(strings.text(en: "Refresh Token", zhHans: "刷新令牌")): \(config.refreshToken.isEmpty ? strings.text(en: "missing", zhHans: "缺失") : strings.text(en: "present", zhHans: "存在"))",
        ]

        if let stats = snapshot.stats {
            lines.append("\(strings.text(en: "Today Requests", zhHans: "今日请求")): \(stats.todayRequests)")
            lines.append("\(strings.text(en: "Today Cost", zhHans: "今日成本")): \(StatusFormatters.preciseCurrency(stats.todayActualCost))")
            lines.append("\(strings.text(en: "Today Tokens", zhHans: "今日令牌")): \(stats.todayTokens)")
            lines.append("\(strings.text(en: "Today Cost per MTok", zhHans: "今日每百万令牌成本")): \(StatusFormatters.costPerMillionTokens(cost: stats.todayActualCost, tokens: stats.todayTokens))")
            lines.append("\(strings.text(en: "Total Tokens", zhHans: "总令牌")): \(stats.totalTokens)")
            lines.append("RPM: \(StatusFormatters.menuBarRate(stats.rpm))")
            lines.append("TPM: \(StatusFormatters.compactNumber(Int64(stats.tpm)))")
        }

        if let subscriptionSummary = snapshot.subscriptionSummary {
            lines.append("\(strings.text(en: "Active Subscriptions", zhHans: "活跃订阅")): \(subscriptionSummary.activeCount)")
            lines.append("\(strings.text(en: "Highest Quota Usage", zhHans: "最高配额用量")): \(StatusFormatters.percent(subscriptionSummary.highestProgress))")
            lines.append("\(strings.text(en: "Expiring Soon", zhHans: "即将过期")): \(subscriptionSummary.expiringSoonCount)")
        }

        if let models = snapshot.modelDistribution {
            lines.append("\(strings.text(en: "Visible Models", zhHans: "可见模型")): \(models.prefix(5).map(\.model).joined(separator: ", "))")
        }

        if snapshot.connected {
            let insights = UsageInsights.make(
                currentUser: snapshot.currentUser,
                stats: snapshot.stats,
                subscriptionSummary: snapshot.subscriptionSummary,
                trend: snapshot.trend,
                models: snapshot.modelDistribution,
                thresholds: config.insightThresholds,
                language: reportLanguage
            )
            lines.append("\(strings.text(en: "Usage Insight", zhHans: "用量洞察")): \(insights.headline)")
            for item in insights.items {
                lines.append("\(strings.text(en: "Insight", zhHans: "洞察")) \(item.title): \(item.value) - \(item.detail)")
            }
        }

        if let lastUpdatedAt = snapshot.lastUpdatedAt {
            lines.append("\(strings.text(en: "Last Updated", zhHans: "上次更新")): \(ISO8601DateFormatter().string(from: lastUpdatedAt))")
        }

        if let message = snapshot.message, !message.isEmpty {
            lines.append("\(strings.text(en: "Message", zhHans: "消息")): \(message)")
        }

        return lines.joined(separator: "\n")
    }

    private static func yesNo(_ value: Bool, strings: AppStrings) -> String {
        strings.text(en: value ? "yes" : "no", zhHans: value ? "是" : "否")
    }
}
