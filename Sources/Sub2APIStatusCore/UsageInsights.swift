import Foundation

public enum UsageInsightKind: String, Equatable, Sendable {
    case quota
    case balance
    case budget
    case spend
    case trend
    case modelMix
    case performance

    public var sortRank: Int {
        switch self {
        case .quota:
            0
        case .balance:
            1
        case .budget:
            2
        case .spend:
            3
        case .trend:
            4
        case .modelMix:
            5
        case .performance:
            6
        }
    }
}

public struct UsageInsightItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let kind: UsageInsightKind
    public let severity: MonitorSeverity
    public let title: String
    public let value: String
    public let detail: String

    public init(
        kind: UsageInsightKind,
        severity: MonitorSeverity,
        title: String,
        value: String,
        detail: String
    ) {
        self.id = "\(kind.rawValue)-\(title)-\(value)-\(detail)"
        self.kind = kind
        self.severity = severity
        self.title = title
        self.value = value
        self.detail = detail
    }
}

public struct UsageInsights: Equatable, Sendable {
    public let headline: String
    public let items: [UsageInsightItem]

    public init(headline: String, items: [UsageInsightItem]) {
        self.headline = headline
        self.items = items
    }

    public static func make(
        currentUser: CurrentUser?,
        stats: DashboardStats?,
        subscriptionSummary: SubscriptionSummary?,
        trend: [TrendDataPoint]?,
        models: [ModelUsageSummary]?,
        thresholds: InsightThresholds = .defaults,
        language: AppLanguage = .en
    ) -> UsageInsights {
        let strings = AppStrings(language: language)
        var thresholds = thresholds
        thresholds.normalize()
        var items: [UsageInsightItem] = []

        if let quota = quotaInsight(subscriptionSummary, thresholds: thresholds, strings: strings) {
            items.append(quota)
        }

        if let balance = balanceInsight(currentUser: currentUser, stats: stats, thresholds: thresholds, strings: strings) {
            items.append(balance)
        }

        if let budget = budgetInsight(stats: stats, trend: trend, thresholds: thresholds, strings: strings) {
            items.append(budget)
        }

        if let spend = spendInsight(trend, thresholds: thresholds, strings: strings) {
            items.append(spend)
        }

        if let trend = trendInsight(trend, thresholds: thresholds, strings: strings) {
            items.append(trend)
        }

        if let modelMix = modelMixInsight(models, thresholds: thresholds, strings: strings) {
            items.append(modelMix)
        }

        if let performance = performanceInsight(stats, thresholds: thresholds, strings: strings) {
            items.append(performance)
        }

        items.sort { lhs, rhs in
            if lhs.severity.sortRank != rhs.severity.sortRank {
                return lhs.severity.sortRank > rhs.severity.sortRank
            }
            return lhs.kind.sortRank < rhs.kind.sortRank
        }

        let headline = items.first?.detail ?? strings.text(en: "Usage is steady.", zhHans: "用量保持稳定。")
        return UsageInsights(headline: headline, items: Array(items.prefix(5)))
    }

    private static func quotaInsight(_ summary: SubscriptionSummary?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let summary else {
            return nil
        }

        let candidates = summary.subscriptions.flatMap { item in
            [
                (groupName: item.groupName, label: strings.text(en: "daily", zhHans: "日"), progress: item.dailyProgress, resetInSeconds: item.dailyResetInSeconds),
                (groupName: item.groupName, label: strings.text(en: "weekly", zhHans: "周"), progress: item.weeklyProgress, resetInSeconds: item.weeklyResetInSeconds),
                (groupName: item.groupName, label: strings.text(en: "monthly", zhHans: "月"), progress: item.monthlyProgress, resetInSeconds: item.monthlyResetInSeconds),
            ]
        }

        guard let peak = candidates
            .compactMap({ candidate -> (groupName: String, label: String, progress: Double, resetInSeconds: Double?)? in
                guard let progress = candidate.progress else {
                    return nil
                }
                return (candidate.groupName, candidate.label, min(max(progress, 0), 1), candidate.resetInSeconds)
            })
            .max(by: { $0.progress < $1.progress }) else {
            return nil
        }

        let severity: MonitorSeverity = if peak.progress >= thresholds.quotaCriticalProgress {
            .error
        } else if peak.progress >= thresholds.quotaWarningProgress {
            .warning
        } else {
            .healthy
        }

        let title = strings.text(en: "\(peak.groupName) \(peak.label) quota", zhHans: "\(peak.groupName)\(peak.label)配额")
        let resetText = peak.resetInSeconds.map { strings.text(en: " and resets in \(StatusFormatters.duration(seconds: $0))", zhHans: "，将在 \(StatusFormatters.duration(seconds: $0)) 后重置") } ?? ""
        return UsageInsightItem(
            kind: .quota,
            severity: severity,
            title: title,
            value: StatusFormatters.percent(peak.progress),
            detail: strings.text(en: "\(title) is at \(StatusFormatters.percent(peak.progress))\(resetText).", zhHans: "\(title) 已达到 \(StatusFormatters.percent(peak.progress))\(resetText)。")
        )
    }

    private static func balanceInsight(currentUser: CurrentUser?, stats: DashboardStats?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let balance = currentUser?.balance, balance > 0, let stats, stats.todayActualCost > 0 else {
            return nil
        }

        let days = balance / stats.todayActualCost
        let severity: MonitorSeverity = if days < 1 {
            .error
        } else if days < thresholds.lowBalanceDays {
            .warning
        } else {
            .healthy
        }

        return UsageInsightItem(
            kind: .balance,
            severity: severity,
            title: strings.text(en: "Balance runway", zhHans: "余额续航"),
            value: String(format: "%.1fd", days),
            detail: strings.text(en: "Balance covers about \(String(format: "%.1f", days)) days at today's spend.", zhHans: "按今日花费计算，余额约可支撑 \(String(format: "%.1f", days)) 天。")
        )
    }

    private static func budgetInsight(stats: DashboardStats?, trend: [TrendDataPoint]?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard thresholds.monthlyBudgetUSD > 0 else {
            return nil
        }

        let dailyCosts = trend?.map(\.actualCost).filter { $0 > 0 } ?? []
        let averageDailyCost: Double
        if !dailyCosts.isEmpty {
            averageDailyCost = dailyCosts.reduce(0, +) / Double(dailyCosts.count)
        } else if let todayCost = stats?.todayActualCost, todayCost > 0 {
            averageDailyCost = todayCost
        } else {
            return nil
        }

        let projectedSpend = averageDailyCost * 30
        let budget = thresholds.monthlyBudgetUSD
        let progress = projectedSpend / budget
        let severity: MonitorSeverity = if progress >= 1 {
            .warning
        } else if progress >= 0.85 {
            .healthy
        } else {
            .healthy
        }

        return UsageInsightItem(
            kind: .budget,
            severity: severity,
            title: strings.text(en: "Monthly budget", zhHans: "月度预算"),
            value: StatusFormatters.currency(projectedSpend),
            detail: strings.text(en: "Projected monthly spend is \(StatusFormatters.currency(projectedSpend)) against a \(StatusFormatters.currency(budget)) budget.", zhHans: "预计月花费为 \(StatusFormatters.currency(projectedSpend))，预算为 \(StatusFormatters.currency(budget))。")
        )
    }

    private static func trendInsight(_ trend: [TrendDataPoint]?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let trend, trend.count >= 4, let latest = trend.last else {
            return nil
        }

        let previous = trend.dropLast().suffix(6)
        let average = previous.map { Double($0.totalTokens) }.reduce(0, +) / Double(previous.count)
        guard average > 0 else {
            return nil
        }

        let ratio = Double(latest.totalTokens) / average
        let dipRatio = max(0, 2 - thresholds.tokenSurgeRatio)
        guard ratio >= thresholds.tokenSurgeRatio || ratio <= dipRatio else {
            return UsageInsightItem(
                kind: .trend,
                severity: .healthy,
                title: strings.text(en: "Token trend", zhHans: "令牌趋势"),
                value: strings.text(en: "steady", zhHans: "稳定"),
                detail: strings.text(en: "Token usage is close to the recent average.", zhHans: "令牌用量接近近期平均水平。")
            )
        }

        let isSpike = ratio > 1
        let change = abs(ratio - 1)
        return UsageInsightItem(
            kind: .trend,
            severity: isSpike ? .warning : .healthy,
            title: isSpike ? strings.text(en: "Token surge", zhHans: "令牌激增") : strings.text(en: "Token dip", zhHans: "令牌下降"),
            value: StatusFormatters.percent(change),
            detail: isSpike
                ? strings.text(en: "Today's tokens are \(StatusFormatters.percent(change)) above the recent average.", zhHans: "今日令牌比近期平均高 \(StatusFormatters.percent(change))。")
                : strings.text(en: "Today's tokens are \(StatusFormatters.percent(change)) below the recent average.", zhHans: "今日令牌比近期平均低 \(StatusFormatters.percent(change))。")
        )
    }

    private static func spendInsight(_ trend: [TrendDataPoint]?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let trend, trend.count >= 4, let latest = trend.last else {
            return nil
        }

        let previous = trend.dropLast().suffix(6)
        let average = previous.map(\.actualCost).reduce(0, +) / Double(previous.count)
        guard average > 0 else {
            return nil
        }

        let ratio = latest.actualCost / average
        guard ratio >= thresholds.spendSurgeRatio else {
            return nil
        }

        let change = ratio - 1
        return UsageInsightItem(
            kind: .spend,
            severity: .warning,
            title: strings.text(en: "Spend surge", zhHans: "花费激增"),
            value: StatusFormatters.percent(change),
            detail: strings.text(en: "Today's spend is \(StatusFormatters.percent(change)) above the recent average.", zhHans: "今日花费比近期平均高 \(StatusFormatters.percent(change))。")
        )
    }

    private static func modelMixInsight(_ models: [ModelUsageSummary]?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let models, models.count > 1 else {
            return nil
        }

        let totalCost = models.map(\.actualCost).reduce(0, +)
        guard totalCost > 0, let top = models.max(by: { $0.actualCost < $1.actualCost }) else {
            return nil
        }

        let share = top.actualCost / totalCost
        let severity: MonitorSeverity = share >= thresholds.modelConcentrationShare ? .warning : .healthy
        return UsageInsightItem(
            kind: .modelMix,
            severity: severity,
            title: strings.text(en: "Top model", zhHans: "主要模型"),
            value: StatusFormatters.percent(share),
            detail: strings.text(en: "\(top.model) drives \(StatusFormatters.percent(share)) of model spend.", zhHans: "\(top.model) 占模型花费的 \(StatusFormatters.percent(share))。")
        )
    }

    private static func performanceInsight(_ stats: DashboardStats?, thresholds: InsightThresholds, strings: AppStrings) -> UsageInsightItem? {
        guard let stats else {
            return nil
        }

        if stats.averageDurationMs >= thresholds.latencyWarningMs {
            return UsageInsightItem(
                kind: .performance,
                severity: .warning,
                title: strings.text(en: "Latency", zhHans: "延迟"),
                value: String(format: "%.1fs", stats.averageDurationMs / 1_000),
                detail: strings.text(en: "Average response time is elevated.", zhHans: "平均响应时间偏高。")
            )
        }

        return nil
    }
}
