import FamilyControls
import Foundation
import ManagedSettings

/// App 与 DeviceActivityMonitor 扩展共享的持久化存储。
final class GuardStorage {
    static let shared = GuardStorage()

    private let defaults: UserDefaults

    private init() {
        defaults = UserDefaults(suiteName: GuardDefinition.appGroupIdentifier) ?? .standard
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: GuardDefinition.enabledStorageKey) }
        set { defaults.set(newValue, forKey: GuardDefinition.enabledStorageKey) }
    }

    func saveSelection(_ selection: FamilyActivitySelection) throws {
        let data = try JSONEncoder().encode(selection)
        defaults.set(data, forKey: GuardDefinition.selectionStorageKey)
    }

    func loadSelection() -> FamilyActivitySelection? {
        guard let data = defaults.data(forKey: GuardDefinition.selectionStorageKey) else {
            return nil
        }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    var selectedApplicationTokens: Set<ApplicationToken> {
        loadSelection()?.applicationTokens ?? []
    }
}
