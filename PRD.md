# 形态三 PRD：场景事件倒计时（EventRunner）

> 版本 v1.0 ｜ 2026-12-23
> 一期范围：iOS 单端，一个人做，零自有服务器。

---

## 1. 一句话定义

**把"等一件事发生"这件事，做成系统级的常驻入口。**

用户不是在用一个倒计时 App，而是在主屏、锁屏、灵动岛、控制中心四处都能"看见并操作"自己的待办时刻。

## 2. 与"倒数日 App"的区别

市面上的倒数日只做一件事：显示"距离 X 还有 N 天"。

本产品的差异在三点：

| | 倒数日 App | 本产品 |
|---|---|---|
| 倒计时 | 只读数字 | **能在小组件/锁屏直接完成、推迟** |
| 重复事件 | 基本没有 | 周期事件，完成一次自动续下一轮 |
| 系统入口 | 只有一个 App 图标 | 主屏小组件 + 锁屏/灵动岛实时活动 + 控制中心控件 + 快捷指令 |

**一句话**：别人的倒计时是"展示"，我们的是"执行"。

## 3. 三个表面（共用一套 App Intent）

```
        ┌──────────────┐
        │  App Intent  │   ← 唯一的能力层（完成 / 推迟 / 开始）
        └──────┬───────┘
   ┌───────────┼───────────┬──────────────┐
主屏小组件   实时活动      控制中心控件    快捷指令 / Siri
WidgetKit    ActivityKit  ControlWidget   AppIntents
```

**架构纪律**：能力只写一次，四个表面只是不同的挂载点。不要为每个表面写一套业务逻辑。

## 4. 目标用户与模板矩阵

时间模型决定了产品能力边界——零服务器下，实时活动只能由本地时间驱动，
所以选品必须落在"时间驱动"的事件上。

| 模板 | 时间模型 | 目标人群 | 付费意愿 | 优先级 |
|---|---|---|---|---|
| 服药提醒 | 周期重复 | 慢病人群、照护者 | 中高 | P0 |
| 宝宝喂养 | 周期重复 | 新手父母 | 高 | P0 |
| 组间休息 | 周期重复 | 健身/运动人群 | 中 | P0 |
| 下节课 | 定点倒计时 | 学生、上班族 | 低（引流） | P0 |
| 考试倒计时 | 定点倒计时 | 考生 | 中 | P1 |
| 发酵 / 静置 | 正计时 | 烘焙、手作 | 中 | P1 |
| 宠物用药 | 周期重复 | 养宠 | 中 | P2（付费档） |
| 自定义 | 全部 | 所有人 | - | P0（保底） |

**第二批候选**（验证完 P0 再加）：家长接送、宠物驱虫、驾考预约、
签证/护照办理（多阶段流程）、装修施工节点、直播/开黑。

### 被否掉的模板（记录理由，避免反复）

- ❌ 航班 / 快递 / 股价：需要服务端推送，违背零服务器前提
- ❌ 习惯打卡：赛道拥挤（潮汐、专注清单、streaks 一大把），且需要长期留存运营
- ❌ 学习打卡 / 番茄钟：同上，形态一已单独评估

## 5. 产品结构与免费边界

```
模板库（8+ 场景）  →  事件编辑器（名称/时间/重复）  →  我的事件  →  三个表面
```

| | 免费 | Pro（买断 ¥38 / $6.99） |
|---|---|---|
| 模板 | 5 个核心 | 全部 |
| 事件数量 | 3 个 | 不限 |
| 小组件尺寸 | small + medium | + large + extraLargePortrait |
| 主题色 | 4 种 | 8 种 |
| 历史统计 | 最近 7 天 | 全部 |
| 跨设备同步 | 无 | iCloud 私有库（Apple 托管，零运维） |

**定价建议**：先上买断（$6.99），一个月后视数据决定是否加 $2.99/月订阅。
独立开发者第一笔收入通常来自买断，订阅需要持续交付价值，对一个人是负担。

## 6. 技术架构（已实现骨架）

```
Shared/                      App 与 Widget Extension 共用
  Model/EventTemplate.swift    模板描述符（数据驱动，加场景 = 加一条配置）
  Model/EventInstance.swift    用户创建的事件
  Model/EventKind.swift        三种时间模型
  Store/SharedStore.swift      事件主存储（actor + JSON）
  Store/SnapshotStore.swift    Widget 快照投影
  Intents/EventIntents.swift   完成 / 推迟 / 开始 / 实体查询
  Intents/LiveActivityCoordinator.swift  实时活动生命周期
EventRunner/                 App target
EventRunnerWidget/           Widget Extension target
```

### 四个关键设计决定

**1. 数据驱动的模板。** `EventTemplate` 是描述符，`TemplateCatalog` 是清单。
新增场景 = 加一条配置，不改 UI、不改 Intent、不改 Widget。这是能否一个人做下去的命脉。

**2. Widget 只读快照。** 主存储是 App Group 里的 JSON，Widget 侧只读
`widget-snapshot.json`。Widget 进程独立、执行预算紧，不该开库做迁移或重建状态。
`SharedStore.refreshSnapshot()` 负责投影 + `reloadAllTimelines()`。

**3. 零服务器下实时活动的三条硬约束。**

- 倒计时用 `Text(timerInterval:)` 由系统 out-of-process 渲染，**不要每秒 `Activity.update`**
- 单个实时活动**最长 8 小时**，同 App 最多同时 5 个；超期事件不进实时活动（`fitsLiveActivity`）
- App 挂起后系统**不保证**在阶段边界刷新，所以每次回前台都要 `syncAll()` 按当前时间重算
  → **不要设计依赖"锁屏时自动切阶段"的多阶段流程**

**4. 存储用 JSON 而不是 SwiftData。** 事件量级只有几十条；App Intent / App / Widget
三个进程都能无副作用读写，不引入 `ModelContext` 跨进程并发问题；Widget 不必开库。
以后换 SwiftData 只需替换 `SharedStore` 实现，调用方零改动。

### 已验证

- ✅ Xcode 27.2 / iOS SDK 27.2 编译通过（App + Widget Extension 双 target）
- ✅ 模拟器运行正常，模板库 / 事件列表 / 事件创建全流程可用
- ✅ 事件持久化与 Widget 快照投影正确（4 个事件的 kind / repeat / accent 全部落库正确）
- ✅ `Activity.request` 成功，4 个实时活动均为 `state: active`
- ✅ Widget 扩展成功渲染全部四种尺寸，含 iOS 27 新增的 `systemExtraLargePortrait`

### 真机验证（已完成）

- ✅ 真机 Release 签名构建通过，App 与 Widget Extension 签名均为 `S7K5FBMDA5.*`
- ✅ App Group `group.com.opcyj.eventrunner` 已注册，主屏小组件 / 实时活动 / 控制中心控件全部实测可用
- ✅ 倒计时显示「天」：超过 24 小时显示「3 天 04:00:00」，天数静态计算、秒数由系统 timer 驱动
- ✅ 通知权限改为「创建第一个事件时」才申请，不再阻塞启动

> 模拟器不渲染灵动岛，实时活动的**截图**只能真机拍（不影响功能本身）。

## 7. ASO 与获客

**这是方案三真正的难点，不是技术。**

1. **商店页用实时活动当主角素材。** 录一段锁屏 / 灵动岛实时活动的演示视频，
   这在 App Store 页面里的表现力远超静态截图——是方案三相对其他方向的天然优势。
2. **主屏截图展示"小组件放在真实主屏上"的效果**，而不是 App 内部界面。
3. **关键词打长尾场景词**：`medication reminder widget`、`baby feeding timer`、
   `workout rest timer`、`lock screen countdown`、`屏幕时间`、`倒计时小组件`。
4. **让小组件值得被截图。** 好看是硬需求，这是免费的传播渠道。

## 8. 合规与审核

- **4.2 最低功能**：主 App 必须有实质功能，不能只有小组件。交互式小组件与实时活动
  属于原生能力，对过审有利；App 内要有完整可用的核心流程（本产品有）。
- **实时活动禁止放广告或推广内容**。苹果明确规定实时活动只能用于跟踪进行中的
  任务或事件——2026 年初 Duolingo 因在灵动岛推广告引发争议并面临下架风险，
  这条红线绝对不能碰。
- **通知权限上下文触发**：不要在启动时弹窗（会阻塞启动流程），在用户创建第一个事件时再问。
- **中国区上架**：需要 ICP 备案号，纯本地运行可向 Apple 申请「ICP 备案例外」；
  或直接在「App 销售范围」里取消中国大陆，只做海外区。
- **AIGC 声明**：2026-11-16 起 App Store Connect 新增，本产品不涉及 AI，如实填"否"。

## 9. 六周排期

| 周 | 内容 | 产出 |
|---|---|---|
| W1 | 架构骨架 + App Group + 共享存储 + 模板描述符 | 能建事件、能持久化 |
| W2 | 实时活动（灵动岛三态）+ 锁屏呈现 | 锁屏能看到倒计时 |
| W3 | 交互式小组件（Button/Toggle/Slider）+ 多尺寸 | 主屏能操作 |
| W4 | ControlWidget + 快捷指令 App Intent | 控制中心能触发 |
| W5 | 视觉打磨 + 主题包 + StoreKit 2 + 隐私清单 | 买断可售 |
| W6 | 商店素材（重点拍小组件实机效果）+ TestFlight + 提审 | 过审 |

前两周就能跑通全链路，之后都是深度打磨。**不需要任何服务端。**

## 10. 风险

| 风险 | 概率 | 影响 | 应对 |
|---|---|---|---|
| 小组件赛道拥挤，ASO 打不动 | 中高 | 高 | 靠垂直场景 + 交互深度 + 视觉质量，不做通用工具 |
| 实时活动 8 小时限制挡住长周期场景 | 已确认 | 中 | 周期事件本来就在 8 小时内；长周期用小组件 + 通知 |
| 平台红利衰减 | 中 | 中 | iOS 27 只加了尺寸家族，说明平台已稳定；差异要落在场景而非 API |
| 买断转化低 | 中 | 中 | 准备主题包 IAP 作为补充收入 |
| 模板不够用导致差评 | 中 | 中 | "自定义事件"保底 + 快速跟进高频差评场景 |

## 11. 上架前必须改的 5 件事 —— 已全部完成 ✅

| # | 项 | 现状 |
|---|---|---|
| 1 | **App Group ID** | ✅ `group.com.opcyj.eventrunner`，`Shared/Support/AppGroup.swift` + 两个 entitlements + `project.yml` 四处一致，Developer Portal 已注册 |
| 2 | **Bundle ID** | ✅ `com.opcyj.eventrunner` / `com.opcyj.eventrunner.widget`，`project.yml` 里已无 `com.wangyajun.*` |
| 3 | **签名** | ✅ `DEVELOPMENT_TEAM = S7K5FBMDA5`（Curvature Engine International Limited） |
| 4 | **AppIcon 与 Assets.xcassets** | ✅ 1024×1024 无 alpha，已打包 |
| 5 | **隐私政策页** | ✅ https://haizhiwen.github.io/EventRunner/ （英文 /en/） |

**剩下的只有 App Store Connect 后台手工填表**，照 `AppStore/AppStoreConnect指南.md` 走即可。
中国大陆区需 ICP 备案，未备案就先取消该区销售范围。
