# 镜参

无反相机的拍摄参数参考。选一个场景，对上光线、天气、主体动态和你的镜头，应用给出一整套设置，并为每一项写明原因。

这是参考手册，不是相机。应用不会打开取景器，也不会拍照。

界面默认简体中文。首页可以切到英文：文案放在 `Loc` 的 `zh` / `en` 里，场景名称放在 `catalog.json` 里。

## 能做什么

- 按场景出参数。内置拍鸟（飞鸟 / 栖息）、野生动物、婚礼（仪式 / 宴会 / 肖像）、风景、街拍（环境 / 浅景深）、室内、夜景与星空（城市夜景 / 星空 / 月亮）、人像、运动、美食、建筑、烟花。
- 新场景写在 `Sources/CameraGuideCore/Resources/catalog.json`，不用改界面。
- 条件：光线、天气、主体动态（静止 / 慢速 / 快速）、手持或脚架、焦距、镜头最大光圈、画幅（全画幅 / APS-C / M4/3）、逆光，以及机身有没有防抖。每个场景带一套默认值。画幅和防抖硬件可以记住。
- 输出：拍摄模式、光圈、快门、ISO（或自动 ISO 和上下限）、白平衡、对焦模式与区域、主体识别、驱动、测光、防抖、延时、文件格式。每一项都有理由。
- 数值由规则算出来，不是一段写死的说明。环境光先估一个 EV，再用

  `ISO = 100 × N² / (t × 2^EV)`

  反推曝光。快门取「倒数法则」和「主体动态」里更快的一个。倒数法则把焦距乘上裁切系数，防抖只计保守的 3 档（镜头或机身）或 4 档（两者都有），不用说明书上的 7 档、8 档。
- 雪、雾、逆光：固定 ISO 的手动档把该给的曝光算进快门和 ISO，因为这时曝光补偿通常不起作用。光圈优先或自动 ISO 则给出补偿档数，并说明不要在快门上再加一次。
- 星空用 400 法则（比 500 法则更适合高像素机身）。月亮按「月亮十一」，不按夜景。烟花用低感、较小光圈和数秒曝光。
- 可以改光圈、快门或 ISO。打开「保持曝光不变」后，另一项会跟着补偿，并显示还差几档。改完会提示拖影、抖动、噪点、景深变浅、衍射、星星拖线。
- 顶部搜索场景和组合，例如「飞鸟」「逆光人像」「雪景」「烟花」。中文和拼音都可以（`feiniao`、`fei niao`）。

## 怎么在 Xcode 里跑

需要 macOS、Xcode 15 或更新（iOS 17+）。这个仓库在 Linux 上不能编译 SwiftUI。

1. 打开 `CameraGuide.xcodeproj`（打开这个工程，而不是只打开 `Package.swift`）。
2. 等它解析本地包 `CameraGuideCore`。
3. 选一个 iPhone 或 iPad 模拟器，运行目标 `CameraGuide`。
4. 模拟器签名用的是 ad hoc。装到真机时，在 Signing 里填上你的 Team。

首页选场景，调条件，点「查看推荐参数」。搜索框可以输入「逆光人像」或 `xingkong`。右上角「器材」会记住画幅和防抖硬件。

## 在手机浏览器里用

`web/` 是同一套规则的手机版，用浏览器打开即可，不用装 Xcode，也不会拍照。首页、条件、推荐参数和手动微调都在。数字和 Swift 引擎对齐，可用 `node scripts/check-web-engine.mjs` 核对。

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

`swift test` 覆盖曝光公式、倒数法则、裁切、防抖、飞鸟和栖鸟的快门差、逆光是否重复计算、雪景补偿、星空 400 法则、月亮十一、烟花、M4/3 衍射，以及中文和拼音搜索。

在准备这个版本的 Linux 环境里，`swift test` 已通过（33 个测试，Swift 6.4.3）。**没有**安装 Xcode，所以 SwiftUI 工程没有实际编译，也没有模拟器截图。

## 目录

- `Sources/CameraGuideCore/` 模型、曝光计算、规则引擎、搜索、场景 JSON。场景类型叫 `ShootingScene`，避免和 SwiftUI 的 `Scene` 重名。
- `Tests/CameraGuideCoreTests/` 单元测试。
- `Sources/cameraguide-demo/` 命令行打印几组推荐，用来核对数字。
- `CameraGuide/` SwiftUI 界面。
- `CameraGuide.xcodeproj` iOS 17 应用工程，本地依赖上面的包。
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

- 基础 ISO 按 100。机身若是 64 或 200，整组曝光一起平移。
- APS-C 裁切按 1.5（尼康、索尼、富士）。佳能 APS-C 约 1.6，可以把焦距略调长。
- 防抖收益按 3 档或 4 档，故意比厂商标称保守。
- 环境 EV 是经验值：正午强光 EV 15（日光十六），黄金时刻约 12，室内昏暗约 5，无月星空约 −7.5。天气会再修正。
- 不含闪光灯、离机闪、具体机身的对焦菜单名称。对焦写成 AF-S / AF-C；佳能的 Servo 在理由里注明。
- 星点快门是 400 法则，不是 NPF。NPF 更精确，但要传感器像素尺寸。

## 下一步

- 机身档案：基础 ISO、真实防抖档数、最高快门、电子快门限制。
- 自己的镜头列表，而不是每次拖焦距。
- 闪光灯和离机闪的补光计算。
- 包围曝光，以及一张示意直方图。
- 把英文再润色一遍。结构已经在，首页可以切换。
- 收藏一组条件和当时的推荐。
