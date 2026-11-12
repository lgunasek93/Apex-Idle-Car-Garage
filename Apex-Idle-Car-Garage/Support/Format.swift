import Foundation

/// Number and time formatting for the HUD and shop rows.
enum Fmt {
    private static let suffixes = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]

    static func num(_ value: Double) -> String {
        guard value.isFinite else { return "∞" }
        let a = abs(value)
        if a < 1000 {
            if a < 100, a != a.rounded() { return String(format: "%.1f", value) }
            return String(format: "%.0f", value)
        }
        var idx = 0
        var x = a
        while x >= 1000, idx < suffixes.count - 1 {
            x /= 1000
            idx += 1
        }
        let body: String
        if x >= 100 { body = String(format: "%.0f", x.rounded(.down)) }
        else if x >= 10 { body = String(format: "%.1f", (x * 10 + 1e-6).rounded(.down) / 10) }
        else { body = String(format: "%.2f", (x * 100 + 1e-6).rounded(.down) / 100) }
        return (value < 0 ? "-" : "") + body + suffixes[idx]
    }

    static func cash(_ value: Double) -> String { "$" + num(value) }

    static func mult(_ value: Double) -> String {
        value >= 100 ? "×" + num(value) : String(format: "×%.2f", value)
    }

    static func time(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded(.up)))
        if s >= 3600 { return "\(s / 3600)h \((s % 3600) / 60)m" }
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
