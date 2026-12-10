import Foundation

public enum DurationFormat {
    /// "45 phút", "1 giờ", "1 giờ 15 phút"
    public static func long(_ m: Int) -> String {
        let h = m / 60, r = m % 60
        if h == 0 { return "\(r) phút" }
        return r == 0 ? "\(h) giờ" : "\(h) giờ \(r) phút"
    }

    /// "30 phút", "2 giờ", "1g 15p"
    public static func short(_ m: Int) -> String {
        let h = m / 60, r = m % 60
        if h == 0 { return "\(r) phút" }
        return r == 0 ? "\(h) giờ" : "\(h)g \(r)p"
    }

    /// "1:45", "0:05"
    public static func clock(_ m: Int) -> String {
        let v = max(0, m)
        return String(format: "%d:%02d", v / 60, v % 60)
    }
}
