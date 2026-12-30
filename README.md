# 开盘锁（KaipanLock）

一个 MIT 开源的 iPhone 原生项目：只允许在 **09:15–09:25** 和 **14:55–15:00** 打开你选定的看盘 App，其余时间由 iOS Screen Time API 自动加系统 Shield。

它只锁定你逐个选中的 App，不会锁住电话、微信或手机上的其它应用。项目已按 **TrollStore（巨魔）IPA** 的方式配置，不需要 Apple Developer 账号。

## 工作方式

项目向系统注册两条每天重复的 `DeviceActivitySchedule`：

| 日程 | 时间 | 系统动作 |
| --- | --- | --- |
| `block-0925-1455` | 09:25–14:55 | 屏蔽所选 App |
| `block-1500-0915` | 15:00–次日 09:15 | 屏蔽所选 App |

两段屏蔽之间的空档就是 `09:15–09:25` 和 `14:55–15:00`。到点后由 `DeviceActivityMonitor` 扩展修改 `ManagedSettingsStore.shield.applications`，所以主 App 被切后台、被划掉或手机重启后，日程仍由系统负责触发。

## 用 GitHub Actions 直接生成 IPA

不需要自己的 Mac，也不需要苹果开发者账号：

1. 创建一个 GitHub 仓库，把本目录的全部内容上传到 `main` 分支；
2. 打开仓库的 **Actions → Build TrollStore IPA → Run workflow**；
3. 等 `macos-26` 构建完成，下载 Artifact `KaipanLock-TrollStore-IPA`；
4. 解压后得到 `KaipanLock.ipa`，传到手机并用 TrollStore 打开安装。

默认值已经可用：

- 主 App：`com.example.KaipanLock`
- 监控扩展：`com.example.KaipanLock.Monitor`
- App Group：`group.com.example.KaipanLock`
- ldid 注入的假 Team ID：`ABCDE12345`

如果系统提示扩展或 Team ID 冲突，可以把 `ABCDE12345` 换掉。也可以在下述本地构建前运行：

```bash
bash scripts/configure-identifiers.sh com.yourname ABCDE12345
```

脚本会同步更新 Bundle ID、App Group 和两个 entitlements 文件。

## 在 Mac 本地生成 IPA

要求：macOS、Xcode 26.x、[XcodeGen](https://github.com/yonaskolb/XcodeGen) 和 `ldid`。

```bash
brew install xcodegen ldid
bash scripts/build-ipa.sh
```

成功后根目录会生成 `KaipanLock.ipa`。脚本会：

1. 无签名归档主 App 和 `DeviceActivityMonitor` 扩展；
2. 用 `ldid` 给扩展和主 App 分别注入 entitlements；
3. 检查二进制中是否能看到 `com.apple.developer.family-controls`；
4. 打包成 `Payload/KaipanLock.app` 结构的 TrollStore IPA。

## 安装后使用

1. 用 TrollStore 安装 `KaipanLock.ipa`；
2. 打开“开盘锁”，点“授权屏幕使用时间”；
3. 点“选择要锁定的 App”，只选择同花顺、东方财富、雪球等具体 App，不要选择整个类别或网页；
4. 点“启用自动上锁”；
5. 首次使用建议先临时修改 `KaipanLock/Shared/GuardDefinition.swift` 里的 `allowedWindows` 做一分钟测试，确认 Shield 生效后再改回：
   - `09:15–09:25`
   - `14:55–15:00`

`allowedWindows` 是唯一需要改的时间配置，屏蔽日程会自动推导。

## TrollStore 与环境限制

- TrollStore 目前支持 iOS 14.0 beta 2–16.6.1、16.7 RC、17.0；其它版本不适用。
- 同一设备通常只有一个第三方 App 能持有 Family Controls 授权；如果装过 Opal、Jomo 等同类工具，先解除它们的授权或卸载。
- iOS 的“始终允许”App 会绕过第三方 Shield，这是系统行为。
- 后台日程按分钟触发，可能有最多约 59 秒的边界误差；需要验证 14:59 前的下单缓冲是否足够。
- 当前规则每天重复，包括周末；不会自动识别法定休市日。
- 这是自律工具。懂 TrollStore 的用户仍能删除 App、撤销授权或重装系统，项目不提供防破解保护。
- 源码已经通过 XML/JSON/YAML 和 Swift 语法树静态检查，但我当前所在的 Windows 环境没有 Xcode，无法实际编译或真机验证；首次安装后请按上面的临时时段方法测试。

## 目录

```text
KaipanLock/
├── KaipanLock/App/             # SwiftUI 界面、授权、日程注册
├── KaipanLock/Shared/          # 时间规则、App Group 存储、Shield 逻辑
├── KaipanLock/Assets.xcassets/ # App 图标
├── KaipanLockMonitor/          # DeviceActivityMonitor 扩展
├── scripts/build-ipa.sh        # Xcode 构建 + ldid 签名 + IPA 打包
├── .github/workflows/          # GitHub Actions 自动构建
├── project.yml                 # XcodeGen 工程定义
└── LICENSE                     # MIT
```
