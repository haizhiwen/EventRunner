# 审核备注（App Review Notes）

> 粘贴到 App Store Connect → App 版本 → 审核信息 → **Notes for Review**。
> 建议同时填写「演示账号」处说明「无需演示账号」。

---

## 中文

```
本应用无需注册或登录，不提供演示账号——直接打开即可使用全部功能。

【这是一个纯本地的小工具】
本应用没有服务器、没有后端、没有账号系统、没有第三方 SDK、没有广告。
用户创建的所有事件只保存在设备本地（App 沙盒 + App Group 容器），
我们不收集、不上传、不共享任何个人信息，也不进行追踪。
因此不存在需要审核员登录或操作的服务端功能。

【主要功能与操作路径】
1) 模板库：打开即显示 8 个场景模板（考试倒计时、下节课、服药提醒、宝宝喂养、
   组间休息、发酵静置、宠物用药、自定义）。点击任意模板进入编辑页。
2) 编辑页：填写名称、起止时间、重复规则（每天 / 每隔 N 天 / 每周），点右上角「创建」。
3) 事件列表：底部「事件」标签页可看到全部事件，点击右侧圆形按钮即可完成或重新开始，
   左滑可删除或直接完成。
   界面支持简体中文与英文，可在「设置 → 语言」随时切换，切换后立即生效。
4) 主屏小组件：长按 iPhone 主屏空白处 → 左上角「+」→ 搜索「事件倒计时」→
   选择「事件倒计时」小组件 → 添加。可选择小 / 中 / 大尺寸。
   小组件上可直接点「完成」或「推迟 10 分钟」，无需打开 App。
5) 锁屏实时活动：创建并启动一个事件后，会在锁屏与灵动岛显示实时活动，
   实时活动内点对勾即可完成该事件。
6) 控制中心控件：设置 → 控制中心 → 添加控件 → 搜索「完成下一个事件」→ 添加。
   点击即可一键完成当前最紧急的活动事件。

【关于小组件与实时活动的说明】
• 实时活动仅用于显示「用户自己创建的、正在进行中的事件」的倒计时，
  符合 Apple 对实时活动用途的规范要求；实时活动中不含任何广告或推广内容，
  用户可随时在系统设置中关闭或移除。
• 小组件与实时活动中的数据均来自用户本机，不含任何服务端请求。
• 本应用的最小部署版本为 iOS 18.0，实时活动需要 iOS 16.1 以上系统支持。

【网络访问】
本应用仅有一处网络访问：您在「设置 → 隐私政策」中主动打开隐私政策页时，
App 会使用系统 WebView（WKWebView）加载本应用自己的隐私政策网页（GitHub Pages 上的静态页面）。
该页面是纯静态 HTML，不含任何分析脚本、广告、追踪代码或第三方 SDK，
也不会读取或上传设备上的任何数据。
页面右上角的「在 Safari 中打开」按钮会把网址交给系统浏览器处理，属于用户主动行为，
不计入 App 自身的网络访问。
除此之外，本应用的全部功能——事件记录、本地通知、主屏小组件、实时活动、控制中心控件——
均在设备本地完成，不发起任何网络请求，不依赖任何服务器。

【如有疑问】
可回复本备注，或发邮件至 qlyqguoji.service@gmail.com。
```

---

## English

```
This app requires no sign-up and no login. There is no demo account to provide —
every feature is available immediately on launch.

【This is a fully local utility】
The app has no server, no backend, no account system, no third-party SDKs, and no ads.
All events created by the user are stored only on the device (App sandbox + App Group
container). We collect, upload and share no personal information, and we do not track.
There is therefore no server-side functionality for the reviewer to sign into.

【Interface language】
The app supports English and Simplified Chinese. You can switch between them at any
time in Settings → Language; the change takes effect immediately, with no restart.

【Main features and how to exercise them】
1) Template library: on launch you will see 8 scenario templates (exam countdown,
   next class, medication reminder, baby feeding, workout rest, fermenting/resting,
   pet medication, custom). Tap any template to open the editor.
2) Editor: enter a title, start/end time, and repeat rule (daily / every N days /
   weekly), then tap "Create" at the top right.
3) Event list: the "Events" tab lists every event (it is labeled "事件" on a
   Chinese-language device). Tap the round button on the right to complete or restart
   an event; swipe left to delete or complete.
4) Home Screen widget: long-press an empty area of the Home Screen → tap "+" at the
   top left → search for "TimerRun" → choose the "TimerRun" widget → Add.
   (On a Chinese-language device the app and widget are named "事件倒计时".)
   Small, medium and large sizes are available. You can tap "Done" or "Snooze 10 min"
   directly on the widget without opening the app.
5) Lock Screen Live Activity: once you create and start an event, a Live Activity
   appears on the Lock Screen and in the Dynamic Island. Tap the checkmark inside the
   Live Activity to complete the event.
6) Control Center widget: Settings → Control Center → add a control → search for
   "Finish Next Event" → Add (it is labeled "完成下一个事件" on a Chinese-language
   device). Tapping it completes the most urgent active event.

【About widgets and Live Activities】
• Live Activities are used only to display the countdown of an event the user
   themselves created and that is currently in progress, which is in line with
   Apple's guidelines for Live Activity usage. There is no advertising or
   promotional content in any Live Activity, and users can disable or remove them
   at any time in system settings.
• Data shown in widgets and Live Activities comes from the device only; no network
  requests are made.
• Minimum deployment target is iOS 18.0. Live Activities require iOS 16.1 or later.

【Network access】
This app has exactly one network access point: when you open
「设置 → 隐私政策」 (Settings → Privacy Policy), the app loads its own privacy
policy page — a static HTML page hosted on GitHub Pages — using the system web
view (WKWebView). That page contains no analytics, no ads, no tracking code and
no third-party SDKs, and it never reads or uploads any data from your device.
The "Open in Safari" button in the top-right corner hands the URL to the system
browser, which the system attributes to the user rather than to the app.
Apart from that, every feature — event records, local notifications, the Home
Screen widget, Live Activities and the Control Center widget — runs entirely on
the device, makes no network requests, and depends on no server.

【Questions】
Reply to this note, or email qlyqguoji.service@gmail.com.
```
