import Foundation

public enum SupportBundleReport {
    public static func make(
        config: AppConfig,
        snapshot: MonitorSnapshot,
        appVersion: String,
        osVersion: String = ProcessInfo.processInfo.operatingSystemVersionString,
        installSource: String = "GitHub Release / Homebrew Cask draft / built from source",
        language: AppLanguage? = nil
    ) -> String {
        let strings = AppStrings(language: language ?? .en)
        let diagnostics = DiagnosticReport.make(
            config: config,
            snapshot: snapshot,
            appVersion: appVersion,
            osVersion: osVersion,
            language: language ?? .en
        )

        let lines = [
            strings.text(en: "# Sub2API Status Bar Support Bundle", zhHans: "# Sub2API Status Bar 支持包"),
            "",
            strings.text(en: "Review this bundle for secrets before posting it to a GitHub issue.", zhHans: "发布到 GitHub issue 前，请检查此支持包是否包含敏感信息。"),
            "",
            strings.text(en: "Do not attach `config.json`, access tokens, refresh tokens, passwords, private server logs, full Application Support directories, release archives, or crash dumps that have not been reviewed for secrets.", zhHans: "不要附加未经敏感信息检查的 `config.json`、访问令牌、刷新令牌、密码、私有服务器日志、完整 Application Support 目录、发布压缩包或崩溃转储。"),
            "",
            strings.text(en: "## Diagnostics", zhHans: "## 诊断"),
            "",
            "```text",
            diagnostics,
            "```",
            "",
            strings.text(en: "## Environment", zhHans: "## 环境"),
            "",
            strings.text(en: "- App version: \(appVersion)", zhHans: "- App 版本：\(appVersion)"),
            strings.text(en: "- macOS version: \(osVersion)", zhHans: "- macOS 版本：\(osVersion)"),
            strings.text(en: "- Sub2API server version or commit, if known:", zhHans: "- Sub2API 服务器版本或提交（如果知道）："),
            strings.text(en: "- Install source: \(installSource)", zhHans: "- 安装来源：\(installSource)"),
            strings.text(en: "- Release asset name, if applicable:", zhHans: "- 发布资产名称（如适用）："),
            strings.text(en: "- Release asset SHA-256 verification result, if applicable:", zhHans: "- 发布资产 SHA-256 校验结果（如适用）："),
            "",
            strings.text(en: "## Reproduction", zhHans: "## 复现步骤"),
            "",
            "1.",
            "2.",
            "3.",
            "",
            strings.text(en: "## Expected Behavior", zhHans: "## 预期行为"),
            "",
            strings.text(en: "What did you expect to happen?", zhHans: "你预期会发生什么？"),
            "",
            strings.text(en: "## Actual Behavior", zhHans: "## 实际行为"),
            "",
            strings.text(en: "What happened instead?", zhHans: "实际发生了什么？"),
            "",
            strings.text(en: "## Recent Changes", zhHans: "## 最近变更"),
            "",
            strings.text(en: "- Did login, manual token setup, refresh, update checking, or installation work before?", zhHans: "- 之前登录、手动令牌设置、刷新、更新检查或安装是否正常？"),
            strings.text(en: "- Did this begin after changing Sub2API server version, app version, account, network, or macOS settings?", zhHans: "- 这是否发生在更改 Sub2API 服务器版本、App 版本、账户、网络或 macOS 设置之后？"),
            "",
            strings.text(en: "## Local Checks", zhHans: "## 本地检查"),
            "",
            strings.text(en: "- [ ] Diagnostics report contains token presence only, not token values.", zhHans: "- [ ] 诊断报告只包含令牌是否存在，不包含令牌值。"),
            strings.text(en: "- [ ] No `config.json` content is included.", zhHans: "- [ ] 未包含 `config.json` 内容。"),
            strings.text(en: "- [ ] No access token, refresh token, password, private server URL, or private log is included.", zhHans: "- [ ] 未包含访问令牌、刷新令牌、密码、私有服务器 URL 或私有日志。"),
            strings.text(en: "- [ ] Release archive checksums were verified before reporting an installation issue.", zhHans: "- [ ] 报告安装问题前已验证发布压缩包校验和。"),
        ]

        return lines.joined(separator: "\n")
    }
}
