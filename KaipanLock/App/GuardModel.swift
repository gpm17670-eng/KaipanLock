import FamilyControls
import Foundation
import SwiftUI

@MainActor
final class GuardModel: ObservableObject {
    @Published var selection = FamilyActivitySelection()
    @Published private(set) var authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    @Published private(set) var isEnabled = GuardStorage.shared.isEnabled
    @Published var showingPicker = false
    @Published var errorMessage: String?

    private let storage = GuardStorage.shared

    var selectedAppCount: Int {
        selection.applicationTokens.count
    }

    var selectionIsValid: Bool {
        selectedAppCount > 0 && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty
    }

    var isAuthorized: Bool {
        String(describing: authorizationStatus).lowercased().contains("approved")
    }

    var authorizationText: String {
        let status = String(describing: authorizationStatus).lowercased()
        if status.contains("approved") { return "已授权" }
        if status.contains("denied") { return "已拒绝" }
        if status.contains("notdetermined") { return "未授权" }
        return "等待系统确认"
    }

    var currentStateText: String {
        if !isEnabled { return "限制已暂停" }
        return GuardDefinition.isAllowed(at: Date()) ? "当前处于开放时段" : "当前处于屏蔽时段"
    }

    func bootstrap() {
        refreshAuthorization()

        if let savedSelection = storage.loadSelection() {
            selection = savedSelection
        }
        isEnabled = storage.isEnabled

        if isEnabled, isAuthorized {
            do {
                try GuardCoordinator.resume()
            } catch {
                errorMessage = "恢复自动限制失败：\(error.localizedDescription)"
            }
        }
    }

    func handleBecameActive() {
        refreshAuthorization()
        isEnabled = storage.isEnabled
        GuardCoordinator.reconcileNow()
    }

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refreshAuthorization()

            if isEnabled {
                try GuardCoordinator.resume()
            }
        } catch {
            errorMessage = "授权失败：\(error.localizedDescription)"
        }
    }

    func commitSelection() {
        showingPicker = false

        if !selection.categoryTokens.isEmpty || !selection.webDomainTokens.isEmpty {
            errorMessage = "这个版本只支持逐个选择具体 App。请不要选择整个类别或网站。"
            return
        }

        do {
            try GuardCoordinator.updateSelection(selection)
            isEnabled = storage.isEnabled
        } catch {
            errorMessage = "保存选择失败：\(error.localizedDescription)"
        }
    }

    func toggleGuard() {
        if isEnabled {
            GuardCoordinator.disable()
            isEnabled = false
            return
        }

        guard isAuthorized else {
            errorMessage = "请先点“授权屏幕使用时间”，再启用自动上锁。"
            return
        }

        guard selectionIsValid else {
            errorMessage = "请先选择一个或多个具体 App，不要选择整个类别或网站。"
            return
        }

        do {
            try GuardCoordinator.enable(selection: selection)
            isEnabled = true
        } catch {
            errorMessage = "启用失败：\(error.localizedDescription)"
        }
    }

    func reconcileNow() {
        guard isAuthorized else {
            errorMessage = "当前尚未获得屏幕使用时间授权。"
            return
        }

        if isEnabled {
            do {
                try GuardCoordinator.resume()
            } catch {
                errorMessage = "校准失败：\(error.localizedDescription)"
            }
        } else {
            GuardShield.clear()
        }
    }

    private func refreshAuthorization() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }
}
