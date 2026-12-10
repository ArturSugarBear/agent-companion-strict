import Foundation
public enum AgtSecurityPolicy {
    public static let profile = "STRICT_LOCAL"
    public static let allowOutboundHTTP = false
    public static let allowTeamNetwork = false
    public static let allowLocalMCPHTTP = false
    public static let allowLocalMCPStdio = false
    public static let allowExternalPackageInstall = false
    public static let allowTeamKitInstall = false
    public static let allowBackgroundClaudeCLI = false
    public static let allowClaudeOAuthQuota = false
    public static let allowAutomaticUpdates = false
    // Explicit exception: only user-triggered Claude Code CLI workflows.
    public static let allowUserInvokedClaudeCLI = true
}
