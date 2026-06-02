import Foundation

public struct SocialShareSummary: Equatable, Sendable {
    public let title: String
    public let tagline: String
    public let personaText: String
    public let punchlineText: String
    public let privacyText: String
    public let primaryMetric: String
    public let primaryLabel: String
    public let spendText: String
    public let requestsText: String
    public let topModelText: String
    public let unitCostText: String
    public let quotaText: String
    public let trendText: String
    public let skylineValues: [Double]
    public let flexBadges: [String]
    public let generatedText: String
    public let shareText: String

    public static func make(
        config: AppConfig,
        snapshot: MonitorSnapshot,
        now: Date = Date(),
        language: AppLanguage? = nil
    ) -> SocialShareSummary {
        let strings = AppStrings(language: language ?? .en)
        let stats = snapshot.stats
        let topModel = topModelText(snapshot.modelDistribution, strings: strings)
        let quota = topQuotaText(snapshot.subscriptionSummary, strings: strings)
        let trend = trendText(snapshot.trend, strings: strings)
        let unitCost = StatusFormatters.costPerMillionTokens(
            cost: stats?.todayActualCost ?? 0,
            tokens: stats?.todayTokens ?? 0
        )
        let skyline = skylineValues(snapshot.trend, fallbackTokens: stats?.todayTokens ?? 0)
        let generated = generatedText(now)

        let todayTokens = stats?.todayTokens ?? 0
        let tokens = StatusFormatters.compactNumber(todayTokens)
        let spend = StatusFormatters.currency(stats?.todayActualCost ?? 0)
        let requests = StatusFormatters.menuBarCount(stats?.todayRequests ?? 0)
        let persona = strings.text(en: "Build Log", zhHans: "构建日志")
        let punchline = punchlineText(tokens: tokens, todayTokens: todayTokens, strings: strings)
        let privacy = strings.text(en: "No prompts. No keys.", zhHans: "不含提示词。不含密钥。")
        let badges = [
            spend,
            topModelBadgeText(snapshot.modelDistribution, strings: strings),
            quotaBadgeText(snapshot.subscriptionSummary, strings: strings),
        ]

        let title = todayTokens > 0
            ? strings.text(en: "\(tokens) AI tokens today", zhHans: "今日 \(tokens) AI 令牌")
            : strings.text(en: "My AI usage receipt", zhHans: "我的 AI 用量小票")
        let tagline = strings.text(en: "A public-safe AI work counter.", zhHans: "一张可公开分享的 AI 工作计数卡。")
        let primaryLabel = strings.text(en: "AI tokens today", zhHans: "今日 AI 令牌")

        let lines = [
            title,
            persona,
            punchline,
            strings.text(en: "\(spend) spend | \(requests) requests | \(unitCost)", zhHans: "花费 \(spend) | \(requests) 次请求 | \(unitCost)"),
            strings.text(en: "Top model: \(topModel)", zhHans: "主要模型：\(topModel)"),
            strings.text(en: "Quota: \(quota)", zhHans: "配额：\(quota)"),
            strings.text(en: "Trend: \(trend)", zhHans: "趋势：\(trend)"),
            privacy,
            strings.text(en: "Made visible by Sub2API Status Bar.", zhHans: "由 Sub2API Status Bar 可视化。"),
            strings.text(en: "#AIUsage #BuildInPublic", zhHans: "#AI用量 #公开构建"),
        ]

        return SocialShareSummary(
            title: title,
            tagline: tagline,
            personaText: persona,
            punchlineText: punchline,
            privacyText: privacy,
            primaryMetric: tokens,
            primaryLabel: primaryLabel,
            spendText: spend,
            requestsText: requests,
            topModelText: topModel,
            unitCostText: unitCost,
            quotaText: quota,
            trendText: trend,
            skylineValues: skyline,
            flexBadges: badges,
            generatedText: generated,
            shareText: lines.joined(separator: "\n")
        )
    }

    private static func punchlineText(tokens _: String, todayTokens: Int64, strings: AppStrings) -> String {
        guard todayTokens > 0 else {
            return strings.text(en: "The dashboard is ready for the next run.", zhHans: "仪表盘已准备好记录下一次运行。")
        }
        return strings.text(en: "The AI work counter for today.", zhHans: "今日 AI 工作计数器。")
    }

    private static func topModelText(_ models: [ModelUsageSummary]?, strings: AppStrings) -> String {
        guard let models, let top = models.max(by: { $0.actualCost < $1.actualCost }) else {
            return strings.text(en: "No model data yet", zhHans: "暂无模型数据")
        }

        let totalCost = models.map(\.actualCost).reduce(0, +)
        let costShare = totalCost > 0 ? top.actualCost / totalCost : 0
        return strings.text(en: "\(top.model) (\(StatusFormatters.percent(costShare)) cost)", zhHans: "\(top.model)（成本占比 \(StatusFormatters.percent(costShare))）")
    }

    private static func topQuotaText(_ summary: SubscriptionSummary?, strings: AppStrings) -> String {
        guard let quota = topQuota(summary, strings: strings) else {
            return strings.text(en: "No quota pressure", zhHans: "暂无配额压力")
        }

        let resetText = quota.resetInSeconds.map { strings.text(en: ", resets in \(StatusFormatters.duration(seconds: $0))", zhHans: "，\(StatusFormatters.duration(seconds: $0)) 后重置") } ?? ""
        return "\(quota.name) \(StatusFormatters.percent(quota.progress))\(resetText)"
    }

    private static func quotaBadgeText(_ summary: SubscriptionSummary?, strings: AppStrings) -> String {
        guard let quota = topQuota(summary, strings: strings) else {
            return strings.text(en: "no quota pressure", zhHans: "无配额压力")
        }
        return strings.text(en: "\(StatusFormatters.percent(quota.progress)) quota", zhHans: "配额 \(StatusFormatters.percent(quota.progress))")
    }

    private static func topModelBadgeText(_ models: [ModelUsageSummary]?, strings: AppStrings) -> String {
        guard let models, let top = models.max(by: { $0.actualCost < $1.actualCost }) else {
            return strings.text(en: "no model data", zhHans: "无模型数据")
        }
        return top.model
    }

    private static func topQuota(_ summary: SubscriptionSummary?, strings: AppStrings) -> (name: String, progress: Double, resetInSeconds: Double?)? {
        summary?.subscriptions
            .flatMap { item in
                [
                    (name: strings.text(en: "\(item.groupName) daily", zhHans: "\(item.groupName) 日配额"), progress: item.dailyProgress, resetInSeconds: item.dailyResetInSeconds),
                    (name: strings.text(en: "\(item.groupName) weekly", zhHans: "\(item.groupName) 周配额"), progress: item.weeklyProgress, resetInSeconds: item.weeklyResetInSeconds),
                    (name: strings.text(en: "\(item.groupName) monthly", zhHans: "\(item.groupName) 月配额"), progress: item.monthlyProgress, resetInSeconds: item.monthlyResetInSeconds),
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

    private static func trendText(_ trend: [TrendDataPoint]?, strings: AppStrings) -> String {
        guard let trend, trend.count > 1, let latest = trend.last else {
            return strings.text(en: "Collecting baseline", zhHans: "正在收集基线")
        }

        let previous = trend.dropLast()
        let average = previous.map(\.totalTokens).reduce(0, +) / Int64(max(previous.count, 1))
        guard average > 0 else {
            return strings.text(en: "Collecting baseline", zhHans: "正在收集基线")
        }

        let delta = (Double(latest.totalTokens) - Double(average)) / Double(average)
        let sign = delta >= 0 ? "+" : ""
        return strings.text(en: "\(sign)\(percentText(abs(delta))) vs \(previous.count)-day avg", zhHans: "较 \(previous.count) 日均值 \(sign)\(percentText(abs(delta)))")
    }

    private static func skylineValues(_ trend: [TrendDataPoint]?, fallbackTokens: Int64) -> [Double] {
        let values = trend?.map(\.totalTokens).filter { $0 > 0 } ?? []
        if values.isEmpty {
            return fallbackTokens > 0 ? [1] : []
        }

        let maximum = Double(values.max() ?? 1)
        return values.map { value in
            let normalized = Double(value) / maximum
            return (normalized * 100).rounded() / 100
        }
    }

    private static func percentText(_ value: Double) -> String {
        String(format: "%.0f%%", value * 100)
    }

    private static func generatedText(_ now: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: now)
    }
}
