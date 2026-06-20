import Foundation

public struct AppStrings: Sendable {
    public let language: AppLanguage

    public init(language: AppLanguage, preferredLanguages: [String] = Locale.preferredLanguages) {
        self.language = language.resolved(preferredLanguages: preferredLanguages)
    }

    public var settings: String { text(en: "Settings", zhHans: "设置") }
    public var cancel: String { text(en: "Cancel", zhHans: "取消") }
    public var save: String { text(en: "Save", zhHans: "保存") }
    public var refresh: String { text(en: "Refresh", zhHans: "刷新") }
    public var quit: String { text(en: "Quit", zhHans: "退出") }
    public var open: String { text(en: "Open", zhHans: "打开") }
    public var post: String { text(en: "Post", zhHans: "发布") }
    public var report: String { text(en: "Report", zhHans: "报告") }
    public var details: String { text(en: "Details", zhHans: "详情") }
    public var disconnected: String { text(en: "Disconnected", zhHans: "未连接") }
    public var general: String { text(en: "General", zhHans: "通用") }
    public var accounts: String { text(en: "Accounts", zhHans: "账户") }
    public var alerts: String { text(en: "Alerts", zhHans: "提醒") }
    public var insights: String { text(en: "Insights", zhHans: "洞察") }
    public var diagnostics: String { text(en: "Diagnostics", zhHans: "诊断") }
    public var updates: String { text(en: "Updates", zhHans: "更新") }
    public var login: String { text(en: "Login", zhHans: "登录") }
    public var languageSetting: String { text(en: "Language", zhHans: "语言") }
    public var baseURL: String { text(en: "Base URL", zhHans: "基础 URL") }
    public var menuBar: String { text(en: "Menu Bar", zhHans: "菜单栏") }
    public var showText: String { text(en: "Show text", zhHans: "显示文字") }
    public var metric: String { text(en: "Metric", zhHans: "指标") }
    public var startup: String { text(en: "Startup", zhHans: "启动") }
    public var launchAtLogin: String { text(en: "Launch at login", zhHans: "登录时启动") }
    public var token: String { text(en: "Token", zhHans: "令牌") }
    public var bearerToken: String { text(en: "Bearer Token", zhHans: "Bearer 令牌") }
    public var notify: String { text(en: "Notify", zhHans: "通知") }
    public var usageInsights: String { text(en: "Usage Insights", zhHans: "用量洞察") }
    public var warning: String { text(en: "Warning", zhHans: "警告") }
    public var errorOnly: String { text(en: "Error only", zhHans: "仅错误") }
    public var cooldown: String { text(en: "Cooldown", zhHans: "冷却时间") }
    public var today: String { text(en: "Today", zhHans: "今日") }
    public var balance: String { text(en: "balance", zhHans: "余额") }
    public var tokens: String { text(en: "tokens", zhHans: "令牌数") }
    public var waitingForUsageData: String { text(en: "Waiting for usage data.", zhHans: "正在等待用量数据。") }
    public var setBaseURLAndToken: String { text(en: "Set Base URL and token to start monitoring.", zhHans: "设置基础 URL 和令牌以开始监控。") }
    public var shareCard: String { text(en: "Share Card", zhHans: "分享卡片") }
    public var copyShareCard: String { text(en: "Copy Share Card", zhHans: "复制分享卡片") }
    public var copyUsageReport: String { text(en: "Copy Usage Report", zhHans: "复制用量报告") }
    public var copyDiagnostics: String { text(en: "Copy Diagnostics", zhHans: "复制诊断") }
    public var copySupportBundle: String { text(en: "Copy Support Bundle", zhHans: "复制支持包") }
    public var showConfig: String { text(en: "Show Config", zhHans: "显示配置") }
    public var openServer: String { text(en: "Open Server", zhHans: "打开服务器") }
    public var manualToken: String { text(en: "Manual token", zhHans: "手动令牌") }
    public var saveToken: String { text(en: "Save Token", zhHans: "保存令牌") }
    public var connectionChecklist: String { text(en: "Connection Checklist", zhHans: "连接检查清单") }
    public var connectYourServer: String { text(en: "Connect your server", zhHans: "连接你的服务器") }
    public var serverURL: String { text(en: "Server URL", zhHans: "服务器 URL") }
    public var connecting: String { text(en: "Connecting...", zhHans: "正在连接…") }
    public var loginAndSaveAccount: String { text(en: "Login and Save Account", zhHans: "登录并保存账户") }
    public var removeCurrentAccount: String { text(en: "Remove Current Account", zhHans: "移除当前账户") }
    public var checkNow: String { text(en: "Check Now", zhHans: "立即检查") }
    public var openRelease: String { text(en: "Open Release", zhHans: "打开发布页") }
    public var downloadLatestRelease: String { text(en: "Download the latest release from GitHub.", zhHans: "从 GitHub 下载最新版本。") }
    public var githubReleaseCheck: String { text(en: "Checks GitHub Releases for newer versions.", zhHans: "检查 GitHub Releases 是否有新版本。") }
    public var averageResponse: String { text(en: "Average Response", zhHans: "平均响应") }
    public var averageTime: String { text(en: "Average time", zhHans: "平均耗时") }
    public var status: String { text(en: "Status", zhHans: "状态") }
    public var account: String { text(en: "Account", zhHans: "账户") }
    public var generated: String { text(en: "Generated", zhHans: "生成时间") }
    public var notConnected: String { text(en: "Not connected", zhHans: "未连接") }
    public var staleData: String { text(en: "Stale Data", zhHans: "数据已过期") }
    public var noData: String { text(en: "No Data", zhHans: "无数据") }
    public var healthy: String { text(en: "Healthy", zhHans: "正常") }
    public var needsAttention: String { text(en: "Needs Attention", zhHans: "需要关注") }
    public var error: String { text(en: "Error", zhHans: "错误") }

    public func languageDisplayName(_ value: AppLanguage) -> String {
        switch value {
        case .auto:
            text(en: "Auto", zhHans: "自动")
        case .en:
            "English"
        case .zhHans:
            "简体中文"
        }
    }

    public func menuBarMetricDisplayName(_ metric: MenuBarMetric) -> String {
        switch metric {
        case .automatic:
            text(en: "Auto", zhHans: "自动")
        case .spend:
            text(en: "Spend", zhHans: "花费")
        case .balance:
            text(en: "Balance", zhHans: "余额")
        case .quota:
            text(en: "Quota", zhHans: "配额")
        case .tokens:
            text(en: "Tokens", zhHans: "令牌")
        case .requests:
            text(en: "Requests", zhHans: "请求")
        }
    }

    public func statusLabel(_ severity: MonitorSeverity) -> String {
        switch severity {
        case .healthy:
            healthy
        case .warning:
            needsAttention
        case .error:
            error
        }
    }

    public func daysLeft(_ days: Int) -> String {
        text(en: "\(days)d left", zhHans: "剩余 \(days) 天")
    }

    public func quotaAccessibility(title: String, percent: String, remaining: String) -> String {
        text(en: "\(title) quota \(percent), \(remaining)", zhHans: "\(title) 配额 \(percent)，\(remaining)")
    }

    public func sub2APIStatus(_ statusLabel: String) -> String {
        "Sub2API \(statusLabel)"
    }

    public func statusTooltip(statusLabel: String, todayCost: String, rpm: String) -> String {
        text(en: "Sub2API \(statusLabel) - Today \(todayCost), RPM \(rpm)", zhHans: "Sub2API \(statusLabel) - 今日 \(todayCost)，RPM \(rpm)")
    }

    public func text(en: String, zhHans: String) -> String {
        switch language {
        case .zhHans:
            zhHans
        case .auto, .en:
            en
        }
    }
}
