import Foundation

public enum RecoveryActionKind: String, Equatable, Sendable {
    case enterURL
    case openServer
    case login
    case replaceToken
    case retry
}

public struct RecoveryAction: Identifiable, Equatable, Sendable {
    public let kind: RecoveryActionKind
    public let label: String
    public let systemImage: String

    public var id: RecoveryActionKind { kind }

    public init(kind: RecoveryActionKind, label: String, systemImage: String) {
        self.kind = kind
        self.label = label
        self.systemImage = systemImage
    }
}

public struct RecoverySuggestion: Equatable, Sendable {
    public let title: String
    public let detail: String
    public let actions: [RecoveryAction]

    public init(title: String, detail: String, actions: [RecoveryAction]) {
        self.title = title
        self.detail = detail
        self.actions = actions
    }

    public static func make(message: String?, hasBaseURL: Bool, hasToken: Bool, language: AppLanguage = .en) -> RecoverySuggestion {
        let strings = AppStrings(language: language)
        let normalized = (message ?? "").lowercased()

        if !hasBaseURL || normalized.contains("base url") || normalized.contains("url is invalid") {
            return RecoverySuggestion(
                title: strings.text(en: "Add your server URL", zhHans: "添加服务器 URL"),
                detail: strings.text(en: "Use the root Sub2API server address. The app adds /api/v1 automatically.", zhHans: "使用 Sub2API 服务器根地址，App 会自动添加 /api/v1。"),
                actions: [
                    RecoveryAction(kind: .enterURL, label: strings.text(en: "Enter URL", zhHans: "输入 URL"), systemImage: "link"),
                    RecoveryAction(kind: .openServer, label: strings.openServer, systemImage: "safari"),
                ]
            )
        }

        if normalized.contains("401") || normalized.contains("unauthorized") || normalized.contains("expired") {
            return RecoverySuggestion(
                title: strings.text(en: "Sign in again", zhHans: "重新登录"),
                detail: strings.text(en: "Your saved session is no longer accepted. Login again or replace the bearer token.", zhHans: "已保存的会话不再被接受。请重新登录或替换 bearer 令牌。"),
                actions: [
                    RecoveryAction(kind: .login, label: strings.login, systemImage: "key.fill"),
                    RecoveryAction(kind: .replaceToken, label: strings.text(en: "Replace Token", zhHans: "替换令牌"), systemImage: "square.and.pencil"),
                ]
            )
        }

        if normalized.contains("timed out")
            || normalized.contains("could not connect")
            || normalized.contains("network")
            || normalized.contains("offline")
            || normalized.contains("cannot find host") {
            return RecoverySuggestion(
                title: strings.text(en: "Check server reachability", zhHans: "检查服务器可达性"),
                detail: strings.text(en: "Open the Sub2API server in your browser, then retry when it responds.", zhHans: "在浏览器中打开 Sub2API 服务器，确认响应后重试。"),
                actions: [
                    RecoveryAction(kind: .openServer, label: strings.openServer, systemImage: "safari"),
                    RecoveryAction(kind: .retry, label: strings.text(en: "Retry", zhHans: "重试"), systemImage: "arrow.clockwise"),
                ]
            )
        }

        if !hasToken {
            return RecoverySuggestion(
                title: strings.text(en: "Connect an account", zhHans: "连接账户"),
                detail: strings.text(en: "Login with your Sub2API account or paste a bearer token to start monitoring.", zhHans: "使用 Sub2API 账户登录，或粘贴 bearer 令牌以开始监控。"),
                actions: [
                    RecoveryAction(kind: .login, label: strings.login, systemImage: "key.fill"),
                    RecoveryAction(kind: .replaceToken, label: strings.text(en: "Use Token", zhHans: "使用令牌"), systemImage: "square.and.pencil"),
                ]
            )
        }

        return RecoverySuggestion(
            title: strings.text(en: "Refresh or inspect settings", zhHans: "刷新或检查设置"),
            detail: strings.text(en: "Retry the request. If it still fails, check the server URL and token in Settings.", zhHans: "重试请求。如果仍失败，请检查设置中的服务器 URL 和令牌。"),
            actions: [
                RecoveryAction(kind: .retry, label: strings.text(en: "Retry", zhHans: "重试"), systemImage: "arrow.clockwise"),
                RecoveryAction(kind: .openServer, label: strings.openServer, systemImage: "safari"),
            ]
        )
    }
}
