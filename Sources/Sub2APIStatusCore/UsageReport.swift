import Foundation

public enum UsageReport {
    public static func make(
        config: AppConfig,
        snapshot: MonitorSnapshot,
        now: Date = Date(),
        language: AppLanguage? = nil
    ) -> String {
        let strings = AppStrings(language: language ?? .en)
        var lines = [
            strings.text(en: "Sub2API Usage Report", zhHans: "Sub2API 用量报告"),
            "\(strings.generated): \(ISO8601DateFormatter().string(from: now))",
            "\(strings.status): \(snapshot.statusLabel(now: now, refreshIntervalSeconds: config.refreshIntervalSeconds, language: language ?? .en))",
            "\(strings.account): \(accountText(snapshot.currentUser, strings: strings))",
        ]

        if let lastUpdatedAt = snapshot.lastUpdatedAt {
            lines.append("\(strings.text(en: "Last Updated", zhHans: "上次更新")): \(ISO8601DateFormatter().string(from: lastUpdatedAt))")
        }

        if let balance = snapshot.currentUser?.balance {
            lines.append("\(strings.text(en: "Balance", zhHans: "余额")): \(StatusFormatters.currency(balance))")
        }

        if let stats = snapshot.stats {
            lines.append("\(strings.text(en: "Today Spend", zhHans: "今日花费")): \(StatusFormatters.preciseCurrency(stats.todayActualCost))")
            lines.append("\(strings.text(en: "Today Requests", zhHans: "今日请求")): \(StatusFormatters.menuBarCount(stats.todayRequests))")
            lines.append("\(strings.text(en: "Today Tokens", zhHans: "今日令牌")): \(StatusFormatters.compactNumber(stats.todayTokens))")
            lines.append("\(strings.text(en: "Token Mix", zhHans: "令牌构成")): \(tokenMix(stats, strings: strings))")
            lines.append("\(strings.text(en: "Cost / MTok", zhHans: "每百万令牌成本")): \(StatusFormatters.costPerMillionTokens(cost: stats.todayActualCost, tokens: stats.todayTokens))")
            lines.append("\(strings.text(en: "Throughput", zhHans: "吞吐量")): \(StatusFormatters.menuBarRate(stats.rpm)) RPM / \(StatusFormatters.compactNumber(Int64(stats.tpm))) TPM")
            lines.append("\(strings.averageResponse): \(latencyText(milliseconds: stats.averageDurationMs))")
            lines.append("\(strings.text(en: "Lifetime Spend", zhHans: "累计花费")): \(StatusFormatters.preciseCurrency(stats.totalActualCost))")
            lines.append("\(strings.text(en: "Lifetime Tokens", zhHans: "累计令牌")): \(StatusFormatters.compactNumber(stats.totalTokens))")
        }

        if let subscriptionSummary = snapshot.subscriptionSummary {
            lines.append(strings.text(en: "Subscriptions: \(subscriptionSummary.activeCount) active", zhHans: "订阅：\(subscriptionSummary.activeCount) 个活跃"))
            if let quota = topQuota(subscriptionSummary, strings: strings) {
                let resetText = quota.resetInSeconds.map { strings.text(en: ", resets in \(StatusFormatters.duration(seconds: $0))", zhHans: "，\(StatusFormatters.duration(seconds: $0)) 后重置") } ?? ""
                lines.append("\(quota.name): \(StatusFormatters.percent(quota.progress))\(resetText)")
            }
        }

        if let latestTrend = snapshot.trend?.last {
            lines.append(
                strings.text(
                    en: "Trend \(latestTrend.date): \(StatusFormatters.menuBarCount(latestTrend.requests)) requests, \(StatusFormatters.compactNumber(latestTrend.totalTokens)) tokens, \(StatusFormatters.preciseCurrency(latestTrend.actualCost))",
                    zhHans: "趋势 \(latestTrend.date)：\(StatusFormatters.menuBarCount(latestTrend.requests)) 次请求，\(StatusFormatters.compactNumber(latestTrend.totalTokens)) 令牌，\(StatusFormatters.preciseCurrency(latestTrend.actualCost))"
                )
            )
        }

        if let modelText = topModelsText(snapshot.modelDistribution, strings: strings) {
            lines.append("\(strings.text(en: "Top Models", zhHans: "主要模型")): \(modelText)")
        }

        if snapshot.connected {
            let insights = UsageInsights.make(
                currentUser: snapshot.currentUser,
                stats: snapshot.stats,
                subscriptionSummary: snapshot.subscriptionSummary,
                trend: snapshot.trend,
                models: snapshot.modelDistribution,
                thresholds: config.insightThresholds,
                language: language ?? .en
            )
            lines.append("\(strings.text(en: "Insight", zhHans: "洞察")): \(insights.headline)")
            for item in insights.items {
                lines.append("- \(item.title): \(item.value) - \(item.detail)")
            }
        }

        if let message = snapshot.message, !message.isEmpty {
            lines.append("\(strings.text(en: "Message", zhHans: "消息")): \(message)")
        }

        return lines.joined(separator: "\n")
    }

    private static func accountText(_ user: CurrentUser?, strings: AppStrings) -> String {
        guard let user else {
            return strings.text(en: "Unknown", zhHans: "未知")
        }

        let displayName = if let username = user.username, !username.isEmpty {
            username
        } else {
            user.email
        }

        if user.email.isEmpty || displayName == user.email {
            return displayName
        }
        return "\(displayName) <\(user.email)>"
    }

    private static func tokenMix(_ stats: DashboardStats, strings: AppStrings) -> String {
        [
            strings.text(en: "Input \(StatusFormatters.compactNumber(stats.todayInputTokens))", zhHans: "输入 \(StatusFormatters.compactNumber(stats.todayInputTokens))"),
            strings.text(en: "Output \(StatusFormatters.compactNumber(stats.todayOutputTokens))", zhHans: "输出 \(StatusFormatters.compactNumber(stats.todayOutputTokens))"),
            strings.text(en: "Cache Read \(StatusFormatters.compactNumber(stats.todayCacheReadTokens))", zhHans: "缓存读取 \(StatusFormatters.compactNumber(stats.todayCacheReadTokens))"),
        ].joined(separator: " / ")
    }

    private static func latencyText(milliseconds: Double) -> String {
        if milliseconds >= 1_000 {
            return String(format: "%.2fs", milliseconds / 1_000)
        }
        return "\(Int(milliseconds))ms"
    }

    private static func topQuota(_ summary: SubscriptionSummary, strings: AppStrings) -> (name: String, progress: Double, resetInSeconds: Double?)? {
        summary.subscriptions
            .flatMap { item in
                [
                    (name: strings.text(en: "\(item.groupName) daily quota", zhHans: "\(item.groupName) 日配额"), progress: item.dailyProgress, resetInSeconds: item.dailyResetInSeconds),
                    (name: strings.text(en: "\(item.groupName) weekly quota", zhHans: "\(item.groupName) 周配额"), progress: item.weeklyProgress, resetInSeconds: item.weeklyResetInSeconds),
                    (name: strings.text(en: "\(item.groupName) monthly quota", zhHans: "\(item.groupName) 月配额"), progress: item.monthlyProgress, resetInSeconds: item.monthlyResetInSeconds),
                ]
            }
            .compactMap { candidate -> (name: String, progress: Double, resetInSeconds: Double?)? in
                guard let progress = candidate.progress else {
                    return nil
                }
                return (candidate.name, min(max(progress, 0), 1), candidate.resetInSeconds)
            }
            .max(by: { $0.progress < $1.progress })
    }

    private static func topModelsText(_ models: [ModelUsageSummary]?, strings: AppStrings) -> String? {
        guard let models, !models.isEmpty else {
            return nil
        }

        return models
            .prefix(3)
            .map { strings.text(en: "\($0.model) \(StatusFormatters.preciseCurrency($0.actualCost)) (\(StatusFormatters.compactNumber($0.totalTokens)) tokens)", zhHans: "\($0.model) \(StatusFormatters.preciseCurrency($0.actualCost))（\(StatusFormatters.compactNumber($0.totalTokens)) 令牌）") }
            .joined(separator: ", ")
    }
}
