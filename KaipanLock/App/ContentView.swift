import FamilyControls
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: GuardModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Form {
                Section("当前状态") {
                    row(title: "自动上锁", value: model.isEnabled ? "已启用" : "未启用")
                    row(title: "这个时刻", value: model.currentStateText)
                }

                Section("每天开放时段") {
                    ForEach(GuardDefinition.allowedWindows) { window in
                        row(title: window.id == 0 ? "开盘" : "尾盘", value: window.label)
                    }
                    Text("这两个时段之外，只屏蔽你选中的看盘 App；其它 App 不受影响。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("屏幕使用时间授权") {
                    row(title: "授权状态", value: model.authorizationText)

                    if !model.isAuthorized {
                        Button("授权屏幕使用时间") {
                            Task { await model.requestAuthorization() }
                        }
                    }
                }

                Section("看盘 App") {
                    row(title: "已选择", value: "\(model.selectedAppCount) 个 App")

                    Button("选择要锁定的 App") {
                        model.showingPicker = true
                    }

                    Text("只选择一个或多个具体 App，例如同花顺、东方财富、雪球。不要选择整个类别或网站。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button(model.isEnabled ? "暂停限制" : "启用自动上锁") {
                        model.toggleGuard()
                    }
                    .font(.headline)

                    if model.isEnabled {
                        Button("立即按当前时间检查") {
                            model.reconcileNow()
                        }
                    }
                }

                Section("工作方式") {
                    Text("启用后，系统会在 09:25 锁住所选 App，14:55 放开；15:00 再锁住，次日 09:15 放开。锁住期间由 iPhone 的系统 Shield 拦截，不需要 App 一直开着。")
                        .font(.footnote)
                }
            }
            .navigationTitle("开盘锁")
        }
        .task {
            model.bootstrap()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                model.handleBecameActive()
            }
        }
        .sheet(isPresented: $model.showingPicker) {
            pickerSheet
        }
        .alert("提示", isPresented: errorPresented) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var pickerSheet: some View {
        NavigationStack {
            FamilyActivityPicker(selection: $model.selection)
                .navigationTitle("选择看盘 App")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") {
                            model.commitSelection()
                        }
                    }
                }
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    model.errorMessage = nil
                }
            }
        )
    }

    private func row(title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}
