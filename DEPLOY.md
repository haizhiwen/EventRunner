# 部署与维护指南

本文覆盖两件事：
1. 把整个项目放到 GitHub 维护（含自动编译 CI）
2. 把隐私政策页部署上线，拿到 App Store 要填的网址

## 本项目当前状态

| 项 | 值 |
|---|---|
| 本地路径 | `/Users/wangyajun/Desktop/OPC/EventRunner` |
| GitHub 仓库 | `https://github.com/haizhiwen/EventRunner` |
| 隐私政策（中文，**App Store 填这个**） | `https://haizhiwen.github.io/EventRunner/` |
| 隐私政策（英文） | `https://haizhiwen.github.io/EventRunner/en/` |
| 远端协议 | SSH（`git@github.com:haizhiwen/EventRunner.git`） |
| 默认分支 | `main` |

下面的步骤是**首次搭建时**用的，仓库已经建好了，日常维护只需要看
「四、日常维护」和「五、常见问题」。

---

## 一、首次推送到 GitHub

### 1. 本机准备

```bash
git --version        # 需要 git
brew install xcodegen  # 生成 Xcode 工程用
```

### 2. 建仓库并推送

```bash
cd /你的项目目录

git init
git add .
git commit -m "feat: 事件倒计时 App 初始版本"

# 建议用 main 作为默认分支
git branch -M main

# 在 GitHub 网页上先 New repository（不要勾选 README / .gitignore / license），
# 然后关联远端：
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

### 3. 关于 `EventRunner.xcodeproj` 为什么不入库

工程文件是用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 从 `project.yml` 生成的**可再生产物**。
不入库的好处：

- 彻底避免 pbxproj 合并冲突（这是二进制式配置文件，冲突几乎无法手写解决）
- 改配置只改 `project.yml`（YAML，可读、可 diff、可 review）

代价是克隆后要先跑一次：

```bash
xcodegen generate
open EventRunner.xcodeproj
```

如果你更希望「克隆下来双击就能打开」，把 `.gitignore` 里那行 `EventRunner.xcodeproj/` 删掉，
然后 `git add EventRunner.xcodeproj` 提交即可。**但注意：之后每次改 `project.yml` 都要重新生成并提交。**

### 4. 本机跑一次 CI 同样的流程

```bash
xcodegen generate
xcodebuild build -project EventRunner.xcodeproj -scheme EventRunner \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

---

## 二、开启 GitHub Pages（部署隐私政策页）

### 1. 关键：Source 必须选 GitHub Actions

仓库 → **Settings** → 左侧 **Pages** → *Build and deployment* → **Source** 选 **GitHub Actions**。

> ⚠️ 不要选 "Deploy from a branch"。GitHub 内置的分支部署只支持根目录或 `/docs`，
> 我们的站点在 `site/`，选分支会部署出一个空页面或 404。

### 2. 触发首次部署

```bash
git add .github/workflows/pages.yml
git commit -m "ci: add GitHub Pages deploy workflow"
git push
```

去 **Actions** 标签页看 "Deploy privacy site" 这个工作流，跑完后：

| 页面 | 地址 |
|---|---|
| 中文版（首页） | `https://<用户名>.github.io/<仓库名>/` |
| 英文版 | `https://<用户名>.github.io/<仓库名>/en/` |

**首页那个就是填进 App Store Connect 的隐私政策网址。**

### 3. 以后怎么改隐私政策

```bash
vim site/index.html     # 改中文版
vim site/en/index.html  # 改英文版
git commit -am "docs: 更新隐私政策"
git push
```

push 后 Actions 自动重新部署，约 1–2 分钟生效。

### 4. 工作流做了什么

`.github/workflows/pages.yml`：

- `actions/checkout` 拉代码
- `actions/configure-pages` 配置 Pages
- `actions/upload-pages-artifact` 把 `site/` 的**内容**（不是目录本身）作为站点根目录上传
- `actions/deploy-pages` 发布

所以 `site/index.html` 变成站点根路径，`site/en/index.html` 变成 `/en/`。

---

## 三、App Store Connect 怎么填

### 1. 隐私政策网址

**App 隐私 → 隐私政策网址**（App 元数据里也有一处，两个地方填一样的）

```
https://<用户名>.github.io/<仓库名>/
```

### 2. App 隐私问卷（Privacy Nutrition Label）

本 App 的实际数据情况与隐私政策一致，照实填：

| 问卷项 | 选择 |
|---|---|
| 你的 App 是否收集用户数据？ | **不收集**（No Data Collected） |
| 是否用于追踪？ | 否 |
| 是否与第三方共享？ | 否 |

具体每一条数据类型（姓名、邮箱、健康、位置等）一律勾「不收集」。

### 3. 发布前必须改的隐私政策内容

`site/index.html` 和 `site/en/index.html` 里各有两处占位符：

- `[开发者名称]` / `[DEVELOPER NAME]`
- `[联系邮箱]` / `[CONTACT EMAIL]`

上架前必须替换成真实信息，Apple 审核会核对隐私政策里是否有可联系的开发者。

### 4. 隐私清单

`EventRunner/PrivacyInfo.xcprivacy` 声明了：不追踪、不收集任何数据类型。
它会随 App 一起打包，无需在后台额外配置。

> 如果后续版本启用了 iCloud 同步、或接入了任何第三方 SDK，
> **必须同步更新**：隐私政策页面 + PrivacyInfo.xcprivacy + App 隐私问卷，三处要一致。
> 这三处不一致是常见的拒审原因。

---

## 四、国内访问问题（重要）

GitHub Pages 在中国大陆**访问不稳定，部分网络环境下会超时**。
这不影响 App Store 审核（审核在美国），但会影响：

- 国内用户点开隐私政策
- 国内用户访问你的任何其他 GitHub Pages 页面
- 极端情况下审核员如果在国内网络环境，可能判定"网址无法访问"而拒审

### 备选方案：Cloudflare Pages（推荐，国内访问快且免费）

比 GitHub Pages 更好的选择，同样免费、国内可访问：

1. Cloudflare 账号 → **Workers & Pages** → **Create** → **Pages** → *Connect to Git*
2. 选择你的仓库
3. Framework preset 选 **None**，Build command 留空，**Build output directory 填 `site`**
4. 部署后得到 `https://<项目名>.pages.dev`
5. 在 Pages 项目 **Custom domains** 里绑定自己的域名（如 `privacy.你的域名.com`），自动签发 HTTPS 证书

> 注意：Cloudflare Pages 的 output directory 填 `site` 时，`site/` 的**内容**同样会成为站点根目录，
> 目录结构与 GitHub Pages 完全一致，`/en/` 照样可用。

### 其他可选托管

| 方案 | 国内访问 | 免费 | 备注 |
|---|---|---|---|
| GitHub Pages | 不稳定 | ✅ | 零配置，适合先跑通 |
| Cloudflare Pages | 好 | ✅ | 推荐，国内快 |
| Vercel | 一般 | ✅ | 零配置，全球 CDN |
| Gitee Pages | 好 | 需实名 | 国内平台，适合完全不想用境外服务 |

**建议**：GitHub Pages 先跑通流程（CI 和仓库本身才是重点），真要面向国内用户时再迁到 Cloudflare Pages。
迁移成本很低——只是换一个构建输出目录。

---

## 五、日常维护

### 分支策略

```bash
git checkout -b feature/more-templates   # 开分支
# ... 改代码 ...
git add -A && git commit -m "feat: 新增 3 个场景模板"
git push -u origin feature/more-templates
# 在 GitHub 上开 Pull Request -> main
```

建议在 **Settings → Branches** 给 `main` 打开保护规则，
要求通过 PR 合并、且 CI 必须通过。

### 自动编译 CI

`.github/workflows/ios-build.yml` 会在每次 push 和 PR 时自动跑：

- 安装 XcodeGen
- 从 `project.yml` 生成工程
- 分别编译 Debug 和 Release（不做签名）

**改坏了代码会直接在 PR 上标红**，不用等到本地才发现。这个 workflow 同时是"改动是否编译通过"的守门员。

### 版本发布

```bash
# 更新版本号（两处）
vim project.yml                    # MARKETING_VERSION / CURRENT_PROJECT_VERSION
# 然后打 tag
git add project.yml
git commit -m "chore: bump to 1.0.1"
git tag -a v1.0.1 -m "1.0.1"
git push && git push --tags
```

tag 会自动触发 GitHub Actions 生成 Release 页。

### App Store 上架版本号对应关系

| 位置 | 值 | 备注 |
|---|---|---|
| `project.yml` → `MARKETING_VERSION` | `1.0.0` | 用户可见的版本号 |
| `project.yml` → `CURRENT_PROJECT_VERSION` | `1` | 构建号，每次提审递增 |
| App Store Connect → App 版本 | `1.0.0` | 必须与 MARKETING_VERSION 一致 |
| App Store Connect → 构建版本 | `1` | 必须与 CURRENT_PROJECT_VERSION 一致 |

---

## 六、常见问题

**Q：Pages 部署完成但打开是 404？**
A：99% 是 Source 选错了。必须是 **GitHub Actions**，不是 "Deploy from a branch"。
另外确认 `site/index.html` 存在（不是 `site/site/index.html`）。

**Q：工作流失败了？**
A：去 Actions 标签页点开失败的那个任务看日志。最常见的原因是仓库
Settings → Pages 里还没选 Source，或仓库是 private 且没开 Pages 权限。

**Q：改仓库名会怎样？**
A：GitHub Pages 网址会跟着变（`https://<用户名>.github.io/<新仓库名>/`），
旧网址 404。**必须同步更新 App Store Connect 里的隐私政策网址**，否则会掉审核。

**Q：隐私政策能放 GitHub 仓库里的文件链接吗？**
A：不要直接链 `blob/main/site/index.html`——GitHub 会套一层自己的页面样式，
而且链接指向的是文件而不是渲染后的页面。必须用 Pages 部署后的网址。

**Q：能用 `.github` 里的 README 直接当隐私政策吗？**
A：不能，README 会渲染仓库界面而不是政策正文，而且仓库私有就完全打不开。

**Q：多语言有必要吗？**
A：如果你只上中国区，中文版就够了。如果上美国区或全球，Apple 允许一个网址，
但内含两种语言更专业，也方便你不用改 App Store 里两个字段。

---

## 七、上架前最终检查清单

- [ ] `site/index.html` 和 `site/en/index.html` 里的开发者名称、邮箱已替换
- [ ] PrivacyInfo.xcprivacy 与隐私政策、隐私问卷三处一致
- [ ] `project.yml` 里 App Group ID / Bundle ID / DEVELOPMENT_TEAM 已换成你的
- [ ] AppIcon 与 Assets.xcassets 已补齐
- [ ] App Store Connect 的隐私政策网址填的是 `https://<用户名>.github.io/<仓库名>/`
- [ ] 隐私问卷全部选「不收集」
- [ ] 出口合规勾「豁免」（只用了系统自带加密）
- [ ] 用 safari 打开隐私政策网址，确认无需登录即可访问、样式正常
- [ ] 中国大陆区上架：已办 ICP 备案，或已在「App 销售范围」取消中国大陆
