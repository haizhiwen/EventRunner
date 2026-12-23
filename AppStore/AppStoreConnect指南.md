# App Store Connect 提审操作指南（v1.0.0）

> 照着一步步做即可。**所有文案都从 `商店信息.md` 复制**（唯一真源）。
> 本文只讲「点哪里、填什么」，不讲为什么。

---

## 0. 前置状态（已确认，不需要你再操作）

| 项 | 状态 | 怎么确认的 |
|---|---|---|
| App ID `com.opcyj.eventrunner` | ✅ 已注册 | 描述文件 `application-identifier = S7K5FBMDA5.com.opcyj.eventrunner` |
| Widget App ID `com.opcyj.eventrunner.widget` | ✅ 已注册 | 同上，widget 描述文件已签发 |
| App Group `group.com.opcyj.eventrunner` | ✅ 已注册 | 两个 App 的描述文件里都有 `com.apple.security.application-groups` |
| 签名证书 + 描述文件 | ✅ 已签发，有效期至 2027-12-23 | Release 真机构建签名验证通过 |
| 隐私政策页 | ✅ 已上线 | `https://haizhiwen.github.io/EventRunner/` 返回 200 |

> 你在 Xcode 里的 Signing 团队会自动选中 **Curvature Engine International Limited (S7K5FBMDA5)**。
> 不用手动建 App ID，也不用手动建 App Group 了。

---

## 1. 创建 App 记录

App Store Connect → **My Apps** → 左上角 **+** → **New App**

| 字段 | 填什么 | 注意 |
|---|---|---|
| Name | `事件倒计时` | 也就是商店显示的名字，改名要重新提审 |
| Subtitle | `主屏小组件 · 实时活动 · 到点提醒` | ≤30 字符 |
| Primary Language | **简体中文** | 决定下面所有字段默认填哪一版 |
| Bundle ID | 下拉选 `com.opcyj.eventrunner` | **必须从下拉选**，手输会报错 |
| SKU | `ER-001` | 内部标识，不对外显示，随便填唯一值 |
| User Access | **Full Access** | 默认即可 |

---

## 2. 定价与销售范围

左侧 **Pricing**（定价）

- Price：**Free / 免费**
- 可用性（Availability）：默认全选

**中国大陆怎么处理**（这一步最容易卡住整个版本）：

| 你的情况 | 怎么做 |
|---|---|
| 已有 ICP 备案号 | 勾选中国大陆 → App Information 里填备案号 → 正常提审 |
| **还没有备案号** | **取消勾选中国大陆**，先只上海外区 |

> **建议：先取消中国大陆，用海外区把 v1.0.0 上掉。**
> 备案周期通常 1–3 个月，个体还更久。为了大陆区把整个首发压住不划算。
> 备案下来后，再提一个只加中国大陆销售范围的小版本即可（不需改代码）。

---

## 3. 版本信息 1.0.0

左侧 **App Store** → 点 **+** 旁边的版本号区域，新建 **1.0.0** 平台为 **iOS**。

### 3.1 App Information（App 信息）

| 字段 | 填什么 |
|---|---|
| Primary Category | **Utilities（工具）** |
| Secondary Category | **Productivity（效率）** |
| Copyright | `2026 Curvature Engine International Limited` |
| Privacy Policy URL | `https://haizhiwen.github.io/EventRunner/` |
| Supports Third-Party Content | **No** |
| Contains Third-Party Content | **No** |

> **隐私政策网址的语言问题**：App Store Connect 里每个语言版本有各自的隐私政策网址字段。
> 中文版填 `https://haizhiwen.github.io/EventRunner/`，英文版填 `https://haizhiwen.github.io/EventRunner/en/`。
> 主语言填中文那个，切换语言后再填英文那个。

### 3.2 Age Rating（年龄分级）

点 **Age Rating** → 完成问卷 → 评级应为 **4+**

问卷里有几个容易误答的（照实答「否」即可）：

| 问题 | 答 |
|---|---|
| 包含医疗/健康信息 | **No** ——「服药提醒」只是一个本地计时模板，不提供任何医疗建议 |
| 包含成人/性暗示内容 | No |
| 包含暴力 | No |
| 包含脏话 | No |
| 包含赌博 | No |
| 用户能互相交流 | No |
| 用户能分享内容 | No |
| 购买数字商品 | **No**（v1.0.0 免费，无内购） |

### 3.3 Version Information（版本信息）

| 字段 | 填什么 | 来源 |
|---|---|---|
| Description | 事件倒计时，是一个真正长在主屏和锁屏上的倒计时工具。…（完整那段） | `商店信息.md` → `zh.description` |
| Keywords | 主屏小组件,倒计时,提醒,实时活动,… | `商店信息.md` → `zh.keywords` |
| Promotional Text | 主屏小组件 + 锁屏实时活动：不用打开 App 就能看到倒计时、直接完成或推迟。 | `商店信息.md` → `zh.promo` |
| Support URL | `https://haizhiwen.github.io/EventRunner/` | **必填**，别留空 |
| Marketing URL | 留空 | 可选 |

> **再切一次语言**：右上角切到 **English**，把 `en.description` / `en.keywords` / `en.promo` 填进去，
> 英文版的 Support URL 填 `https://haizhiwen.github.io/EventRunner/en/`。
> 主语言和英文都填完，App 才能同时在两个区上架。

### 3.4 出口合规

Version 页面最下方 → **App Encryption / 出口合规** → 回答加密问题 → 选
**「No, my app does not use encryption」** / 豁免。

> Info.plist 里已经写了 `ITSAppUsesNonExemptEncryption = false`，所以这一步会直接判定豁免，
> 不会弹加密文档上传。

---

## 4. App 隐私问卷

左侧 **App Privacy** → 选 **Data Not Collected（不收集数据）** → 一路 Next → 保存。

- 每个数据类型（联系人、健康、金融、位置、标识符、用量、诊断、其他）都保持「不收集」。
- 是否追踪 → **No**。
- 这必须和隐私政策页、`PrivacyInfo.xcprivacy` 三处一致——三处现在都是「不收集」，符合。

---

## 5. 截图

App Store Connect → 版本 1.0.0 → **App Preview and Screenshots**

| 槽位 | 上传 | 尺寸 |
|---|---|---|
| iPhone 6.9"（界面里可能显示为 6.7"） | `AppStore/Screenshots/6.9inch/01.png` … `05.png` | 1320 × 2868 |
| iPhone 6.1"（可能显示为 6.3"） | `AppStore/Screenshots/6.1inch/01.png` … `05.png` | 1206 × 2622 |

- 一次可多选，按 01→05 顺序传。
- PNG 无透明通道（已满足）。
- 6.9" 这一套是必须的；6.1" 传了更稳（ASC 有时会自动适配，但两套都传不会出事）。
- 想加实时活动/灵动岛的图见文末「可选增强」。

---

## 6. 审核信息

版本 1.0.0 → **App Review Information**

| 字段 | 填什么 |
|---|---|
| First Name / Last Name | 你的姓名（填负责人即可） |
| Phone | 你的电话 |
| Email | `qlyqguoji.service@gmail.com` |
| Sign-in Required | **No** |
| Notes for Review | 粘贴 `AppStore/ReviewNotes.md` 里的「中文」那一整段 |
| Demo Account | **留空**（不需要登录） |

> **Notes for Review 千万别漏。** 审核员看不到小组件、实时活动、控制中心怎么用，
> 没有备注很容易以「无法验证」退回。备注里已写明「无需注册或登录」和各功能的操作路径。

---

## 7. 上传构建并提交

1. Xcode → **Product → Archive**（选 Any iOS Device）
2. Organizer 窗口 → 选中刚 Archive 的 1.0.0 → **Distribute App** → **App Store Connect** → **Upload**
   - 勾选「Manage Version and Build Number」或手动保持 build = 1（与 ASC 一致）
3. 等待 ASC 处理（几分钟到半小时），版本页面会多出一个 **Build** 卡片
4. 版本页面 → **+** 选择刚上传的 build
5. 检查整页没有红色星号（ASC 用红/黄标必填项）→ **Save**
6. **Submit for Review**

---

## 8. 被拒后的常见回复

| 拒审理由 | 怎么处理 |
|---|---|
| Guideline 4.2 — 最低功能 | 说明 App 内可完成全部核心操作：模板库 → 编辑 → 列表 → 完成/删除，且小组件、实时活动、控制中心构成完整使用闭环 |
| Guideline 4.7 — 小组件/实时活动无实际用途 | 强调实时活动只显示用户自己创建的、进行中的事件，无广告、无推广内容，用户可随时关闭 |
| Guideline 2.1 — 隐私 | 强调无服务器、无账号、无网络请求、数据只存本地 |
| 审核员找不到小组件 | 重复说明添加路径：长按主屏 → 左上「+」→ 搜「事件倒计时」→ 添加 |

---

## 9. 上架之后

1. **做付费层**：StoreKit 2 买断解锁全部模板 + 主题包 IAP（价格与商品 ID 先别急，等有第一批真实用户反馈）
2. **加中国大陆**：备案下来后提一个新版本，只改销售范围
3. **加灵动岛截图**：提审期间不影响，v1.0.1 可以补

---

## 可选增强：真机拍的实时活动截图

模拟器不渲染灵动岛，实时活动的视觉只能真机拍。

1. 把真机截图放进 `AppStore/device-shots/`：

   | 文件名 | 内容 |
   |---|---|
   | `liveactivity-lock.png` | 锁屏上的实时活动 |
   | `dynamic-island.png` | 灵动岛展开态 |
   | `widget-home.png` | 主屏小组件 |
   | `control-center.png` | 控制中心控件 |

2. 运行：

   ```bash
   cd ~/Desktop/OPC/EventRunner
   /tmp/imgvenv/bin/python AppStore/add_device_shots.py
   ```

3. 脚本会合成到 `Screenshots/6.9inch/06+` 和 `Screenshots/6.1inch/06+`，再按第 5 节上传。
