import Foundation
import ManagedSettings

/// 根据“是否启用 + 当前是否处于屏蔽时段 + 已选 App”来更新系统 Shield。
enum GuardShield {
    private static let store = ManagedSettingsStore()

    static func reconcile(at date: Date = Date(), calendar: Calendar = .current) {
        let storage = GuardStorage.shared
        let isBlockedNow = !GuardDefinition.activeBlockIDs(at: date, calendar: calendar).isEmpty
        let tokens = storage.selectedApplicationTokens

        if storage.isEnabled, isBlockedNow, !tokens.isEmpty {
            store.shield.applications = tokens
        } else {
            store.shield.applications = nil
        }
    }

    static func clear() {
        store.shield.applications = nil
    }
}
