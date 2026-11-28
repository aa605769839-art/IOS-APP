# 私频 iOS（云构建 · 未签名 IPA）

Windows 上没有 Xcode，做不出 `.ipa`。这个目录把「必须有 macOS」的那一步交给 GitHub 的
免费 macOS 机器：推上去自动编译，产出未签名 IPA，你在 Windows 上用 Sideloadly 配自己的
Apple ID 签名装进 iPhone。

## 这套东西是什么

```
SpinApp/
  AppDelegate.swift        启动入口
  WebViewController.swift  WKWebView 壳（加载线上 H5）
  Info.plist               名称「私频」、允许 HTTP、相册/相机用途说明
  Assets.xcassets/         图标 + 启动背景色
project.yml                Xcode 工程描述（由 XcodeGen 生成 .xcodeproj）
.github/workflows/ios.yml  云构建流水线
```

壳的行为：站内链接留在应用内、外链交给 Safari、左边缘右滑返回、加载指示、断网重试页、
网页里的选图由系统接管（相册/拍照）。

## 一、推上 GitHub

1. 打开 https://github.com/new ，新建仓库（Private 也可以），名字随意，比如 `spin-ios`
2. **不要**勾选 "Add a README file"
3. 把本目录（`ios-build/`）里的**全部文件**上传到仓库根目录
   - 网页端：仓库首页 → "uploading an existing file" → 把文件拖进去（`.github` 目录也要）
   - 或用 GitHub Desktop 直接添加这个文件夹

> 关键点：`.github/workflows/ios.yml` 必须在仓库**根目录**的 `.github/workflows/` 下，
> 否则 Actions 页面看不到这个工作流。

## 二、跑构建

1. 仓库页面点 **Actions**
2. 左侧选 **Build unsigned iOS IPA** → 右侧 **Run workflow** → 绿色按钮
3. 等 3～6 分钟（首次装 XcodeGen 会慢一点）
4. 构建完成后，点进这次运行，页面底部 **Artifacts** 下载 `SpinApp-unsigned-ipa`
5. 解压得到 `SpinApp-unsigned.ipa`

## 三、装到 iPhone（Windows）

1. 电脑装 **Sideloadly**：https://sideloadly.io/
2. 装 **iTunes**（微软商店版即可）或用 **iCloud for Windows**，保证 iPhone 能被识别
3. iPhone 用数据线连电脑 → 手机上点「信任此电脑」
4. 打开 Sideloadly：
   - **IPA**：拖入刚下载的 `SpinApp-unsigned.ipa`
   - **Apple ID**：填你自己的 Apple ID（免费账号即可，不需要开发者账号）
   - 点 **Start**，按提示输入 Apple ID 密码（如开了双重认证，需要填专用密码）
5. 装完后，iPhone 上第一次打开会提示「不受信任的开发者」：
   **设置 → 通用 → VPN与设备管理 → 开发者App → 选择你的 Apple ID → 信任**
6. 回到桌面，点「私频」即可使用

## 四、几个必须知道的限制

| 事项 | 说明 |
|---|---|
| **有效期 7 天** | 免费 Apple ID 签名只能用 7 天，过期后 App 打不开，**重跑一次 Sideloadly** 即可（数据不会丢） |
| **最多 3 个自签 App** | 免费账号同时只能装 3 个，算上这个别超 |
| **想免 7 天重签** | 用 **AltStore**（同一局域网内自动续签），或买 99 美元/年开发者账号 |
| **上架 App Store** | 需要开发者账号，且苹果会按 4.2 条款拒绝「纯网页壳」，得上架前加原生能力 |
| **换手机/换电脑** | 重新用同一 Apple ID 侧载一次即可 |

## 五、日常更新

- **只改网页**（发版 H5）：什么都不用做，App 里打开就是新版
- **改原生壳**（应用名、图标、加载地址）：改完重新推一次，重跑 Actions，重新侧载
  （升级覆盖安装即可，本地数据保留）

改加载地址：`SpinApp/WebViewController.swift` 里的 `homeURLString` 和 `innerHost`
改应用名：`SpinApp/Info.plist` 的 `CFBundleDisplayName`
改图标：替换 `SpinApp/Assets.xcassets/AppIcon.appiconset/icon-1024.png`（1024×1024）
改版本号：`project.yml` 的 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`

## 六、以后有开发者账号了

告诉我，我加一条带签名的 workflow（用 GitHub Secrets 存 `.p12` 和描述文件），
就能直接产出可安装的已签名 IPA，甚至自动传 TestFlight，不用再 7 天重签。
