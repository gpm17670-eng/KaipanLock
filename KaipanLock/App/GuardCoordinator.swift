import DeviceActivity
import FamilyControls
import Foundation

/// 注册、恢复和停止 DeviceActivity 日程。
enum GuardCoordinator {
    private static let center = DeviceActivityCenter()

    private static let blockNames: [DeviceActivityName] = GuardDefinition.blockWindows.map {
        DeviceActivityName($0.id)
    }

    static func enable(selection: FamilyActivitySelection) throws {
        let storage = GuardStorage.shared
        try storage.saveSelection(selection)

        let wasEnabled = storage.isEnabled
        storage.isEnabled = true

        do {
            try startSchedules()
        } catch {
            storage.isEnabled = wasEnabled
            if !wasEnabled {
                GuardShield.clear()
            }
            throw error
        }

        GuardShield.reconcile()
    }

    static func resume() throws {
        guard GuardStorage.shared.isEnabled else { return }
        try startSchedules()
        GuardShield.reconcile()
    }

    static func disable() {
        center.stopMonitoring(blockNames)
        GuardStorage.shared.isEnabled = false
        GuardShield.clear()
    }

    static func updateSelection(_ selection: FamilyActivitySelection) throws {
        let storage = GuardStorage.shared
        try storage.saveSelection(selection)

        if selection.applicationTokens.isEmpty {
            if storage.isEnabled {
                disable()
            }
        } else {
            GuardShield.reconcile()
        }
    }

    static func reconcileNow() {
        GuardShield.reconcile()
    }

    private static func startSchedules() throws {
        do {
            for block in GuardDefinition.blockWindows {
                let schedule = DeviceActivitySchedule(
                    intervalStart: block.start,
                    intervalEnd: block.end,
                    repeats: true
                )
                try center.startMonitoring(
                    DeviceActivityName(block.id),
                    during: schedule,
                    events: [:]
                )
            }
        } catch {
            center.stopMonitoring(blockNames)
            throw error
        }
    }
}
