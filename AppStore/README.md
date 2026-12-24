# App Store 提审材料

第一版（v1.0.0）免费上架所需的全部材料。付费层（StoreKit 2 买断 + 主题包 IAP）在上架之后再做。

## 目录

```
AppStore/
├── 商店信息.md            ← 名称/副标题/关键词/描述/宣传文本（中英双语）
├── validate_copy.py       ← 字符数校验，直接解析 商店信息.md
├── ReviewNotes.md         ← 审核备注（中英双语），说明如何验证各项功能
├── 提审清单.md             ← 提审前逐项自查清单
├── AppStoreConnect指南.md   ← 照着点的后台填表操作指南（点哪里、填什么）
├── make_screenshots.py    ← 合成商店截图
├── add_device_shots.py    ← 把真机拍的截图合成为同样风格的商店页
├── Screenshots/
│   ├── 6.9inch/01–05.png  ← 1320 × 2868（iPhone 6.9"/6.7"）
│   └── 6.1inch/01–05.png  ← 1206 × 2622（iPhone 6.3"/6.1"）
├── WidgetRenders/         ← 小组件的真实渲染图（由 App 自身导出）
└── device-shots/          ← 放你真机拍的截图（可选）
```

## 现在能直接用的

| 材料 | 状态 |
|---|---|
| 中英文商店文案 | ✅ 已写好并通过字符数校验 |
| 审核备注 | ✅ 已写好，含小组件/实时活动的验证路径 |
| 商店截图（两套尺寸各 5 张） | ✅ 已生成 |
| App 图标 | ✅ 已打包进 App |
| 隐私政策页 | ✅ 已上线 |
| 隐私清单 | ✅ 已打包 |

## 还缺什么（阻塞提审）

工程侧已全部就绪：**Bundle ID、App Group、Team ID、证书、描述文件都已配置并验证过**，
两个 App ID 也已在开发者门户注册（见 `AppStoreConnect指南.md` 第 0 节）。

剩下的只有两件事，都在 App Store Connect 后台手工做：

1. **照着 `AppStoreConnect指南.md` 填完整个表单**（约 20 分钟）
2. **中国大陆区上架需要 ICP 备案**，或在销售范围里取消中国大陆（建议先取消，备案下来再加）

## 截图是怎么来的

商店截图不是画出来的，是**真机像素**：

- 4 张 App 界面截图来自 iPhone 18 Pro / 18 Pro Max 模拟器原生分辨率（1206×2622 与 1320×2868），
  **零缩放**，与 App Store Connect 接受的尺寸精确一致。
- 小组件那一张由 App 自己用 `ImageRenderer` 渲染 `Shared/Views/CountdownWidgetView.swift`
  ——和真实小组件是**同一份视图代码**，所以截图与实物不会不一致。

要重新生成：

```bash
# 1. 构建
cd ~/Desktop/OPC/EventRunner
xcodegen generate
xcodebuild -project EventRunner.xcodeproj -scheme EventRunner \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -configuration Debug CODE_SIGNING_ALLOWED=NO build

# 2. 采集（两个尺寸各一套）
APP_DIR=$(find ~/Library/Developer/Xcode/DerivedData -type d -name "EventRunner.app" -path "*Debug-iphonesimulator*" | head -1)
mkdir -p /tmp/shots/1206 /tmp/shots/1320

shoot() {
  DEV="$1"; OUT="$2"
  xcrun simctl boot "$DEV" 2>/dev/null || true
  xcrun simctl bootstatus "$DEV" -b >/dev/null 2>&1
  xcrun simctl uninstall "$DEV" com.opcyj.eventrunner 2>/dev/null || true
  xcrun simctl install "$DEV" "$APP_DIR"
  run() { local n="$1"; shift
    xcrun simctl terminate "$DEV" com.opcyj.eventrunner 2>/dev/null || true; sleep 1
    xcrun simctl launch "$DEV" com.opcyj.eventrunner "$@" >/dev/null 2>&1; sleep 5
    xcrun simctl io "$DEV" screenshot "$OUT/$n" >/dev/null 2>&1
  }
  run 01-templates.png -seedDemoData -tab 0
  run 02-editor.png -tab 0 -openTemplate exam
  run 03-events.png -tab 1
  run 04-settings.png -tab 2 -scrollPrivacy YES
}

shoot "iPhone 18 Pro" /tmp/shots/1206
shoot "iPhone 18 Pro Max" /tmp/shots/1320

# 3. 导出小组件渲染
xcrun simctl boot "iPhone 18 Pro" 2>/dev/null || true
xcrun simctl bootstatus "iPhone 18 Pro" -b >/dev/null 2>&1
xcrun simctl launch booted com.opcyj.eventrunner -exportWidgetGallery >/dev/null 2>&1
sleep 7
CONT=$(xcrun simctl get_app_container booted com.opcyj.eventrunner data)
cp "$CONT/Documents/WidgetGallery/"*.png /tmp/shots/
cp "$CONT/Documents/WidgetGallery/"*.png AppStore/WidgetRenders/

# 4. 合成
python3 AppStore/make_screenshots.py

# 只重做其中几张（其余保持原样，不重新生成）
python3 AppStore/make_screenshots.py --only 03,04
```

> 注意：`simctl launch` 对**已运行**的 App 只是激活、不重新读取启动参数。
> 每次切页面前必须先 `terminate`，否则所有截图都会是同一屏。
>
> **04-settings 需要 `-scrollPrivacy YES`**：6.1 寸屏幕放不下整个设置页，
> 加上这个参数会自动滚到「小组件」分区顶部，让「关于」里的隐私政策入口完整露出。
> 6.9 寸屏幕本来就放得下，滚动不生效，截出来的就是完整页面。

## 想用真机截图补充

模拟器**不渲染灵动岛**（截图顶部是空的），所以实时活动的视觉只能真机拍。
把你真机上的截图放进 `AppStore/device-shots/`，然后：

```bash
python3 AppStore/add_device_shots.py
```

支持的文件名（决定标题与副标题）：

| 文件名 | 生成的标题 |
|---|---|
| `liveactivity-lock.png` | 锁屏实时活动：抬头就能看到 |
| `dynamic-island.png` | 灵动岛：不用解锁也能操作 |
| `widget-home.png` | 主屏小组件：直接完成或推迟 |
| `control-center.png` | 控制中心：一键完成最紧急的事件 |

脚本会按现有风格合成，并输出到 `Screenshots/6.9inch/06+` 与 `6.1inch/06+`。

## 上传顺序建议

1. 先传 `6.9inch`（1320×2868）这一套
2. App Store Connect 会自动把同一张图适配到 6.1"，但**为了万无一失建议两套都传**
3. 每套 1–10 张，按 01–05 顺序
4. PNG 无透明通道（已满足）

## 别忘了

- 商店截图必须**只有 App 本身**，不能出现其他 App 的界面
- 描述里不要写「限时免费」「最受欢迎」这类 Apple 禁止的营销词
- 审核备注一定要写「无需登录」，否则审核员进不去功能会直接以「无法验证」退回
