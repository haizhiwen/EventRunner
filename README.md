# 事件倒计时 EventRunner

一个「场景事件倒计时」的 iOS App：模板驱动的倒计时 / 周期事件，
投射到主屏小组件、实时活动（锁屏 + 灵动岛）和控制中心控件。

**全程零自有服务器**：没有账号、没有后端、没有第三方 SDK，
数据全部落在本机 App Group，实时活动由本地时间驱动。

## 快速开始

项目位置：`/Users/wangyajun/Desktop/OPC/EventRunner`

```bash
brew install xcodegen          # 只需一次
xcodegen generate              # 生成 EventRunner.xcodeproj
open EventRunner.xcodeproj
```

拉取远端最新代码后，先跑一次 `xcodegen generate` 再打开工程
（`EventRunner.xcodeproj` 不入库，见 [DEPLOY.md](DEPLOY.md)）。

命令行编译验证：

```bash
xcodebuild -project EventRunner.xcodeproj -scheme EventRunner \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO build
```

## 文档

| 文件 | 内容 |
|---|---|
| [PRD.md](PRD.md) | 产品定义、模板矩阵、变现、ASO、审核要点、6 周排期、风险表 |
| [DEPLOY.md](DEPLOY.md) | GitHub 部署、Pages 发布隐私政策、App Store Connect 填写、CI 与版本管理 |
| [site/](site/) | 隐私政策页（中英双语），由 GitHub Pages 部署 |

## 架构

```
Shared/                      App 与 Widget Extension 共用
  Model/                     EventTemplate（模板描述符）、EventInstance、EventKind
  Store/                     SharedStore（事件主存储）、SnapshotStore（Widget 快照）
  Intents/                   App Intents、LiveActivityCoordinator
EventRunner/                 App target
EventRunnerWidget/           Widget Extension target
  CountdownWidget.swift      交互式小组件
  EventLiveActivity.swift    实时活动 + 灵动岛
  QuickActionControl.swift   控制中心控件
```

### 三个关键设计决定

**1. 数据驱动的模板。** `EventTemplate` 是描述符，`TemplateCatalog` 是清单。
加一个新场景 = 加一条配置，不改 UI、不改 Intent、不改 Widget。

**2. Widget 只读快照。** 主存储是 App Group 里的 JSON，Widget 侧只读
`widget-snapshot.json`。Widget 进程独立、开销预算紧，不该开库做迁移。
`SharedStore.refreshSnapshot()` 负责投影 + `reloadAllTimelines()`。

**3. 零服务器下实时活动的三条约束。**
- 倒计时用 `Text(timerInterval:)` 由系统渲染，不用每秒 `Activity.update`
- 单个实时活动最长 8 小时，超期事件不进实时活动（`fitsLiveActivity`）
- App 挂起后系统不保证在阶段边界刷新，所以每次回前台都要
  `LiveActivityCoordinator.syncAll()` 按当前时间重算对齐。
  **不要设计依赖「锁屏时自动切阶段」的多阶段流程。**

## 存储为什么用 JSON 而不是 SwiftData

事件量级只有几十条，JSON 足够；App Intent / App / Widget 三个进程都能无副作用
读写，不引入 `ModelContext` 的跨进程并发问题；Widget 侧不必开库。
以后要换 SwiftData，只需替换 `SharedStore` 的实现，调用方一行都不用改。

## 调试入口

Debug 构建带一组启动参数，用于验证链路和拍商店截图：

```bash
xcrun simctl launch booted com.opcyj.eventrunner -seedDemoData -tab 1
```

- `-seedDemoData` 注入 4 个示例事件并拉起实时活动
- `-tab N` 直接打开对应页（0 模板 / 1 事件 / 2 设置）
- `-openTemplate <模板id>` 直接打开模板库中该模板的编辑弹窗（如 `exam`）
- `-showPicker YES` 在事件页直接进入「选择模板」页
- `-showEditor <模板id>` 在事件页直接进入该模板的编辑页
- `-showPrivacy YES` 在设置页直接进入隐私政策页
- `-scrollPrivacy YES` 把设置页滚到「小组件」分区顶部（拍商店截图用）
- `-grantNotifications YES` 临时拿一个不弹窗的 provisional 通知授权（模拟器里验证通知用）
- `-exportWidgetGallery` 把小组件渲染图导出到 App 容器的 Documents/WidgetGallery/

> 注意：`simctl launch` 对**已运行**的 App 只是激活、不重新读取启动参数，
> 每次切换前必须先 `terminate`。
> 另外，裸写 `-showPicker`（不带值）不会被 UserDefaults 解析，必须写成 `-showPicker YES`。

## 本地通知怎么保证能送达

**本地通知不需要任何后台模式。** 通知请求一旦交给系统（`UNUserNotificationCenter`），
即使 App 被挂起甚至被系统回收，系统也会在到点时送达——这部分由系统的
usernotificationsd 负责。`UIBackgroundModes` 是给后台任务/音频/定位用的，
和本地通知无关，乱加反而有 2.5.4 拒审风险。

真正会让通知消失的是这几条，代码里都做了对应处理：

| 情况 | 处理 |
|---|---|
| 事件完成续期 / 推迟 / 重新开始，时间点变了 | 每次改动后 `NotificationScheduler.resync` 重排（`EventsModel`） |
| 用户把 App 从多任务界面划掉（强制退出），系统清空待发通知 | App 启动和每次回到前台都对账补排（`RootView`） |
| App 在前台时系统会静默吞掉通知 | 设了 `UNUserNotificationCenterDelegate`（`NotificationPresenter`），要求弹横幅 |
| 周期事件的这一轮在 App 不在前台时结束了 | `BGAppRefreshTask` 后台刷新推进到下一轮（`BackgroundRefresh`） |

`BGAppRefreshTask` 由系统择机执行，不是定时器，拿它当精确闹钟用会翻车——
精确到点的提醒仍然只靠本地通知。后台刷新只负责"把队列补齐"。

## 已知边界

- 实时活动单个最长 8 小时；同 App 最多同时 5 个活动。
- 用户强制退出 App 后系统会清空待发通知，这是 iOS 的行为，没有绕过的办法；
  重新打开 App 时会自动补排。
- 控制中心控件不支持 per-instance 配置，所以做的是「完成当前最紧急事件」。
- `systemExtraLargePortrait`（iOS 27 新尺寸）用 `#if compiler(>=6.4)` 编译期守卫，
  旧版 Xcode 上自动跳过，不影响编译。
