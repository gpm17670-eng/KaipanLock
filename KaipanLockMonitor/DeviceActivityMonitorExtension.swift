import DeviceActivity
import Foundation

final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        reconcileIfManaged(activity)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        reconcileIfManaged(activity)
    }

    /// 不依赖某个固定回调的顺序，直接按“当前时刻”重新计算 Shield。
    private func reconcileIfManaged(_ activity: DeviceActivityName) {
        guard GuardDefinition.blockWindows.contains(where: { $0.id == activity.rawValue }) else {
            return
        }
        GuardShield.reconcile()
    }
}
