import Foundation

public struct OnboardingStep: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let detail: String
    public let isComplete: Bool

    public init(id: String, title: String, detail: String, isComplete: Bool) {
        self.id = id
        self.title = title
        self.detail = detail
        self.isComplete = isComplete
    }
}

public struct OnboardingChecklist: Equatable, Sendable {
    public let steps: [OnboardingStep]
    public let summary: String

    public init(steps: [OnboardingStep], summary: String) {
        self.steps = steps
        self.summary = summary
    }

    public static func make(form: LoginFormState, manualToken: String, language: AppLanguage = .en) -> OnboardingChecklist {
        let strings = AppStrings(language: language)
        let hasURL = !form.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasAccount = !form.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasPassword = !form.password.isEmpty
        let hasToken = !manualToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        let steps = [
            OnboardingStep(
                id: "server-url",
                title: strings.serverURL,
                detail: strings.text(en: "Root Sub2API address; /api/v1 is added automatically.", zhHans: "Sub2API 根地址；/api/v1 会自动添加。"),
                isComplete: hasURL
            ),
            OnboardingStep(
                id: "account",
                title: strings.account,
                detail: hasToken ? strings.text(en: "Manual token can be saved without email login.", zhHans: "手动令牌无需邮箱登录即可保存。") : strings.text(en: "Email used for Sub2API login.", zhHans: "用于 Sub2API 登录的邮箱。"),
                isComplete: hasAccount || hasToken
            ),
            OnboardingStep(
                id: "credential",
                title: strings.text(en: "Password or token", zhHans: "密码或令牌"),
                detail: strings.text(en: "Login with a password, or paste a bearer token.", zhHans: "使用密码登录，或粘贴 bearer 令牌。"),
                isComplete: hasPassword || hasToken
            ),
        ]

        let summary: String
        if hasURL, hasToken {
            summary = strings.text(en: "Ready to save token.", zhHans: "可以保存令牌。")
        } else if form.canSubmit {
            summary = strings.text(en: "Ready to login.", zhHans: "可以登录。")
        } else {
            let missing = steps
                .filter { !$0.isComplete }
                .map { $0.summaryName(language: language) }
                .joined(separator: strings.text(en: ", ", zhHans: "、"))
            summary = strings.text(en: "Add \(missing).", zhHans: "请补充\(missing)。")
        }

        return OnboardingChecklist(steps: steps, summary: summary)
    }
}

private extension OnboardingStep {
    func summaryName(language: AppLanguage) -> String {
        let strings = AppStrings(language: language)
        switch id {
        case "server-url":
            return strings.text(en: "server URL", zhHans: "服务器 URL")
        case "credential":
            return strings.text(en: "password or token", zhHans: "密码或令牌")
        default:
            return strings.text(en: title.lowercased(), zhHans: title)
        }
    }
}
