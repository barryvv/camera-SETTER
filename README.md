# 镜参

无反相机的拍摄参数参考。选一个场景，对上光线、天气、主体动态和你的镜头，应用给出一整套设置，并为每一项写明原因。

这是参考手册，不是相机。应用不会打开取景器，也不会拍照。

界面默认简体中文。首页可以切到英文：文案放在 `Loc` 的 `zh` / `en` 里，场景名称放在 `catalog.json` 里。

## 能做什么

- 按场景出参数。内置拍鸟（飞鸟 / 栖息）、野生动物、婚礼（仪式 / 宴会 / 肖像）、风景、街拍（环境 / 浅景深）、室内、夜景与星空（城市夜景 / 星空 / 月亮）、人像、运动、美食、建筑、烟花。
- 新场景写在 `Sources/CameraGuideCore/Resources/catalog.json`，不用改界面。
- 条件：光线、天气、主体动态（静止 / 慢速 / 快速）、手持或脚架、焦距、镜头最大光圈、画幅（全画幅 / APS-C / M4/3）、逆光，以及机身有没有防抖。每个场景带一套默认值。器材里可以记住画幅、防抖、基础 ISO、实测防抖档数、最高快门、同步速度和自己的镜头。
- 风景、建筑、夜景、婚礼，以及逆光或雪景，会给出三张包围曝光。结果页有一张按推荐曝光画的示意直方图，不是相机测到的直方图。
- 打开闪光后，按指数、距离和柔光损失给出全功率光圈、匹配现场的功率，以及补光再减 1 档。快门快过同步速度时提示高速同步。
- 可以把当前条件和推荐收藏起来，下次从首页直接打开。
- 输出：拍摄模式、光圈、快门、ISO（或自动 ISO 和上下限）、白平衡、对焦模式与区域、主体识别、驱动、测光、防抖、延时、文件格式。每一项都有理由。
- 数值由规则算出来，不是一段写死的说明。环境光先估一个 EV，再用

  `ISO = 100 × N² / (t × 2^EV)`

  反推曝光。快门取「倒数法则」和「主体动态」里更快的一个。倒数法则把焦距乘上裁切系数，防抖只计保守的 3 档（镜头或机身）或 4 档（两者都有），不用说明书上的 7 档、8 档。
- 雪、雾、逆光：固定 ISO 的手动档把该给的曝光算进快门和 ISO，因为这时曝光补偿通常不起作用。光圈优先或自动 ISO 则给出补偿档数，并说明不要在快门上再加一次。
- 星空用 400 法则（比 500 法则更适合高像素机身）。月亮按「月亮十一」，不按夜景。烟花用低感、较小光圈和数秒曝光。
- 可以改光圈、快门或 ISO。打开「保持曝光不变」后，另一项会跟着补偿，并显示还差几档。改完会提示拖影、抖动、噪点、景深变浅、衍射、星星拖线。
- 顶部搜索场景和组合，例如「飞鸟」「逆光人像」「雪景」「烟花」。中文和拼音都可以（`feiniao`、`fei niao`）。

## 怎么在 Xcode 里跑

需要 macOS、Xcode 15 或更新（iOS 17+）。这个仓库在 Linux 上不能编译 SwiftUI。应用只支持 iPhone，方向锁定竖屏。

1. 打开 `CameraGuide.xcodeproj`（打开这个工程，而不是只打开 `Package.swift`）。
2. 等它解析本地包 `CameraGuideCore`。
3. 选一个 iPhone 模拟器，运行目标 `CameraGuide`。
4. 模拟器可以不选 Team。装到真机或上传 TestFlight 之前，再到 Signing 里选你的 Team。

首页选场景，调条件，点「查看推荐参数」。搜索框可以输入「逆光人像」或 `xingkong`。右上角「器材」会记住画幅、基础 ISO、防抖、最高快门和镜头。结果页可以收藏这组。

## 在手机浏览器里用

`web/` 是同一套规则的手机版，用浏览器打开即可，不用装 Xcode，也不会拍照。首页、条件、推荐参数、手动微调、收藏、镜头、机身档案、包围曝光、示意直方图和闪光补光都在。数字和 Swift 引擎对齐，可用 `node scripts/check-web-engine.mjs` 核对。

本地预览：

```bash
python3 -m http.server 8000 --bind 127.0.0.1 --directory web
```

改完 `catalog.json` 之后，把同一份文件复制到 `web/catalog.json`，手机版才会跟上。手机上打开需要先把这个目录发布出去。仓库里的 `.github/workflows/pages.yml` 会把 `web/` 发到 GitHub Pages。这一步要在 GitHub 仓库的 Settings → Pages 里把 Source 设成 GitHub Actions；当前令牌没有 Pages 的管理权限，所以还没能替你打开。打开之后，地址是 `https://barryvv.github.io/camera-SETTER/`。用 Safari 打开，可以通过「添加到主屏幕」留在手机上。页面是公开的，和仓库一样。

## 怎么跑测试和命令行预览

引擎是纯 Swift，不依赖 UIKit，在 macOS 或 Linux 上都能测。

```bash
swift test
swift run cameraguide-demo
```

`swift test` 覆盖曝光公式、倒数法则、裁切、防抖、飞鸟和栖鸟的快门差、逆光是否重复计算、雪景补偿、星空 400 法则、月亮十一、烟花、M4/3 衍射、中文和拼音搜索，以及基础 ISO、最高快门、镜头光圈、闪光补光、包围曝光和示意直方图。

**没有**安装 Xcode，所以 SwiftUI 工程没有实际编译，也没有模拟器截图，更没有 Archive。手机浏览器版仍可用 `web/`。

## 上传 TestFlight

开发者账号还在审核时，工程里**没有**证书、描述文件或 Team ID。账号通过之后，按下面做即可。Bundle ID、版本号和 Team 都集中在 `Config/Jingcan.xcconfig`。

### 账号通过后你要准备的

1. 用付费的 Apple Developer 账号登录 [Apple Developer](https://developer.apple.com/account) 和 [App Store Connect](https://appstoreconnect.apple.com)。
2. 在 Certificates, Identifiers & Profiles 里登记一个 App ID。默认占位是 `com.barryvv.jingcan`。如果这个 ID 已被占用，改 `Config/Jingcan.xcconfig` 里的 `PRODUCT_BUNDLE_IDENTIFIER`，两边必须一致。
3. 在 App Store Connect 新建 App：平台选 iOS，名称「镜参」，Bundle ID 选上一步的 ID，SKU 可填 `jingcan`。
4. 用 Xcode 登录同一个 Apple ID（Xcode → Settings → Accounts）。

### 在 Xcode 里 Archive 并上传

1. 打开 `CameraGuide.xcodeproj`。
2. 选中目标 `CameraGuide` → Signing & Capabilities。勾选 Automatically manage signing，Team 选你的团队。也可以只改 `Config/Jingcan.xcconfig` 的 `DEVELOPMENT_TEAM`，填 10 位 Team ID。现在这一项是空的，这是故意的。
3. 每次上传都要把构建号加 1。打开 `Config/Jingcan.xcconfig`，把 `CURRENT_PROJECT_VERSION` 从 `1` 改成 `2`、`3`……同一版本号下构建号不能重复。对外版本号是 `MARKETING_VERSION`，现在是 `1.0`。
4. 顶部运行目标选 **Any iOS Device (arm64)**，不要选模拟器。
5. 菜单 **Product → Archive**。完成后会打开 Organizer。
6. 选中刚做好的 Archive，点 **Distribute App** → **App Store Connect** → **Upload**。按默认选项走完。
7. 等 App Store Connect 处理构建，通常几分钟到一小时。处理完会出现在该 App 的 TestFlight 页。

命令行也可以（需要本机已登录 Xcode 账号，并且 Team ID 已生效）：

```bash
./scripts/archive.sh YOURTEAMID
```

脚本会 Archive 并导出 IPA 到 `build/export/`，**不会**上传。上传用 Xcode Organizer，或把 IPA 交给 Transporter。`ExportOptions.plist` 使用 automatic signing 和 `app-store-connect`。

### 内部测试和外部测试

- **内部测试**：最多 100 名已加入 App Store Connect 的用户（Admin、App Manager、Developer、Marketing 等）。构建处理完就能测，不用等 Beta App Review。适合自己和身边同事。
- **外部测试**：最多 10,000 人，用邮箱邀请或公开链接。第一份给外部测试的构建要过 **Beta App Review**。在 TestFlight 里为外部组选构建，填写测试说明、联系邮箱和审核备注后提交。通过后测试员才能安装。
- **公开链接**：外部测试组通过审核后，可以打开 Public Link，把链接发给任何人。对方用 iPhone 上的 TestFlight App 打开即可。公开链接仍受外部测试名额限制，也可以随时关掉。

内部测试员在 App Store Connect 的 Users and Access 里添加。外部测试员在 TestFlight 的 External Testing 组里添加。

## 目录

- `Sources/CameraGuideCore/` 模型、曝光计算、规则引擎、搜索、场景 JSON。场景类型叫 `ShootingScene`，避免和 SwiftUI 的 `Scene` 重名。
- `Tests/CameraGuideCoreTests/` 单元测试。
- `Sources/cameraguide-demo/` 命令行打印几组推荐，用来核对数字。
- `CameraGuide/` SwiftUI 界面。
- `CameraGuide.xcodeproj` iOS 17、仅 iPhone 的应用工程，本地依赖上面的包。
- `Config/Jingcan.xcconfig` Bundle ID、版本号、构建号和 Team ID。账号通过前 Team 留空。
- `CameraGuide/PrivacyInfo.xcprivacy` 隐私清单。应用只把语言、器材和收藏写在本机 UserDefaults。
- `ExportOptions.plist` 和 `scripts/archive.sh` 用来 Archive 并导出 IPA，不上传。
- `web/` 手机浏览器版。`scripts/check-web-engine.mjs` 用场景目录核对它和 Swift 测试同一组数字。

## 加一个场景

编辑 `Sources/CameraGuideCore/Resources/catalog.json`：

- `scenes` 里加一条。`name`、`summary`、`tips` 用 `{"zh-Hans": "...", "en": "..."}`。
- `keywords` 放中文，`pinyin` 放不带声调的拼音，搜索才会命中。
- `profile.policy` 用已有策略：`action`（鸟、运动）、`aperturePriority`（人像、街拍）、`tripodStill`（风景、建筑、城市夜景）、`astro`、`moon`、`fireworks`。
- `aperture` 可以是 `"deep"`、`"nearWideOpen"`，或 `{"type":"shallow","f":2}`、`{"type":"moderate","f":5.6}`、`{"type":"fixed","f":8}`。
- `motion` 用秒。`seconds` 是在 `referenceFocal` 毫米（等效焦距）上需要的快门；焦距更长时会按比例加快。`longest` 是允许的最慢快门，避免广角算得太慢。
- 同一场景的不同拍法放在 `variants`，只写要覆盖的字段。
- 搜索词如果还要顺便改光线或逆光，在 `presets` 里加一条。

策略本身在 `RulesEngine.swift`。新的曝光逻辑要加在那里，并补测试。

## 计算时做了哪些假设

- 基础 ISO 默认 100。机身基础 ISO 是 200 或 400 时，低于它的推荐会抬到基础 ISO，同时加快快门或收小光圈，画面亮度不变。
- APS-C 裁切按 1.5（尼康、索尼、富士）。佳能 APS-C 约 1.6，可以把焦距略调长。
- 防抖默认按 3 档或 4 档，故意比厂商标称保守。器材里可以改成你实测的档数。
- 最高快门默认 1/8000。机身只有 1/4000 时，推荐会停在机身极限，再用 ISO 或光圈把亮度收回来。
- 环境 EV 是经验值：正午强光 EV 15（日光十六），黄金时刻约 12，室内昏暗约 5，无月星空约 −7.5。天气会再修正。
- 闪光按你填的指数计算，不改现场光的曝光。指数按 ISO 100、米。对焦仍写成 AF-S / AF-C；佳能的 Servo 在理由里注明。
- 星点快门是 400 法则，不是 NPF。NPF 更精确，但要传感器像素尺寸。
- 示意直方图只反映推荐曝光的大致形状，不能代替相机上的直方图。

## 下一步

- 电子快门和静音快门的单独上限。
- 具体机身的对焦菜单名称。
