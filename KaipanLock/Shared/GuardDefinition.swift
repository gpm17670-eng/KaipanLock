import Foundation

enum GuardDefinition {
    /// 必须与两个 target 的 App Group entitlement 保持一致。
    static let appGroupIdentifier = "group.com.example.KaipanLock"
    static let selectionStorageKey = "selectedActivitySelection"
    static let enabledStorageKey = "guardEnabled"

    struct TimeWindow: Identifiable {
        let id: Int
        let startMinute: Int
        let endMinute: Int

        var label: String {
            "\(GuardDefinition.clockTime(startMinute))–\(GuardDefinition.clockTime(endMinute))"
        }
    }

    struct BlockWindow: Identifiable {
        let id: String
        let start: DateComponents
        let end: DateComponents
        let startMinute: Int
        let endMinute: Int
        let wrapsMidnight: Bool

        func contains(minute: Int) -> Bool {
            if wrapsMidnight {
                return minute >= startMinute || minute < endMinute
            }
            return minute >= startMinute && minute < endMinute
        }
    }

    /// 每天允许打开看盘 App 的时段。
    static let allowedWindows: [TimeWindow] = [
        TimeWindow(id: 0, startMinute: minute(hour: 9, minute: 15), endMinute: minute(hour: 9, minute: 25)),
        TimeWindow(id: 1, startMinute: minute(hour: 14, minute: 55), endMinute: minute(hour: 15, minute: 0))
    ]

    /// 由开放时段自动推导出需要屏蔽的时段：
    /// 09:25–14:55 与 15:00–次日 09:15。
    static let blockWindows: [BlockWindow] = {
        let orderedWindows = allowedWindows.sorted { $0.startMinute < $1.startMinute }
        return orderedWindows.indices.map { index in
            let current = orderedWindows[index]
            let next = orderedWindows[(index + 1) % orderedWindows.count]
            let startMinute = current.endMinute
            let endMinute = next.startMinute

            return BlockWindow(
                id: "block-\(compactTime(startMinute))-\(compactTime(endMinute))",
                start: dateComponents(for: startMinute),
                end: dateComponents(for: endMinute),
                startMinute: startMinute,
                endMinute: endMinute,
                wrapsMidnight: endMinute <= startMinute
            )
        }
    }()

    static func minute(hour: Int, minute: Int) -> Int {
        hour * 60 + minute
    }

    static func minuteOfDay(for date: Date, calendar: Calendar = .current) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    static func isAllowed(at date: Date, calendar: Calendar = .current) -> Bool {
        activeBlockIDs(at: date, calendar: calendar).isEmpty
    }

    static func activeBlockIDs(at date: Date, calendar: Calendar = .current) -> Set<String> {
        let currentMinute = minuteOfDay(for: date, calendar: calendar)
        return Set(blockWindows.filter { $0.contains(minute: currentMinute) }.map(\.id))
    }

    private static func dateComponents(for minute: Int) -> DateComponents {
        DateComponents(hour: minute / 60, minute: minute % 60)
    }

    private static func compactTime(_ minute: Int) -> String {
        String(format: "%02d%02d", minute / 60, minute % 60)
    }

    private static func clockTime(_ minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }
}
