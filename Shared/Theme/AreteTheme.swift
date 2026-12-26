import SwiftUI
import UIKit

/// Pure /gabe-ios Apple-native semantic palette — flat, monochrome-first, Light & Dark Mode.
enum AreteColor {
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0,
                alpha: 1.0
            )
        })
    }

    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let surface = Color(uiColor: .tertiarySystemGroupedBackground)

    static let ink = Color(uiColor: .label)
    static let bodyInk = Color(uiColor: .label).opacity(0.75)
    static let soft = Color(uiColor: .secondaryLabel)
    static let faint = Color(uiColor: .tertiaryLabel)
    static let hairline = Color(uiColor: .separator).opacity(0.35)

    static let accent = Color.blue
    static let up = adaptive(light: 0x168A45, dark: 0x30D158)
    static let down = adaptive(light: 0xD72C20, dark: 0xFF453A)
    static let amber = Color.orange
}

enum AreteCalendar {
    static let mondayFirst: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Monday
        return cal
    }()

    /// Returns Monday 00:00 of the week containing `date`.
    static func startOfWeek(for date: Date = .now) -> Date {
        let cal = mondayFirst
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return cal.date(from: comps) ?? cal.startOfDay(for: date)
    }

    static func weekKey(for date: Date = .now) -> String {
        isoDay(startOfWeek(for: date))
    }

    static func isoDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    static func longDate(_ date: Date = .now) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: date)
    }

    static func shortWeekRange(from weekStart: Date) -> String {
        let end = mondayFirst.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "MMM d"
        return "\(f.string(from: weekStart)) – \(f.string(from: end))"
    }

    /// 0 = Monday ... 6 = Sunday
    static func weekdayIndex(for date: Date = .now) -> Int {
        let wd = mondayFirst.component(.weekday, from: date) // 1 = Sun, 2 = Mon ... 7 = Sat
        return (wd + 5) % 7
    }

    static func date(for weekdayIndex: Int, inWeekStarting weekStart: Date) -> Date {
        mondayFirst.date(byAdding: .day, value: weekdayIndex, to: weekStart) ?? weekStart
    }

    static func dayLabel(for index: Int) -> String {
        ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][min(max(index, 0), 6)]
    }

    static func fullDayName(for index: Int) -> String {
        ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][min(max(index, 0), 6)]
    }

    static func shortTimeRange(start: Date, end: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "h:mm a"
        return "\(f.string(from: start)) – \(f.string(from: end))"
    }
}

enum AreteFormat {
    static func integer(_ value: Int) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func weight(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))"
        }
        return String(format: "%.1f", value)
    }
}
