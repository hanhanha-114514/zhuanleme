<p align="center">
  <img src="docs/images/hero.svg" alt="赚了么：让每一秒努力，都看得见" width="100%" />
</p>

<p align="center">
  <a href="https://github.com/hanhanha-114514/zhuanleme/releases/latest"><img src="https://img.shields.io/github/v/release/hanhanha-114514/zhuanleme?style=flat-square&color=24c77a" alt="Latest release" /></a>
  <img src="https://img.shields.io/badge/Windows-支持-4f9dff?style=flat-square" alt="Windows supported" />
  <img src="https://img.shields.io/badge/Android-支持-6ddeae?style=flat-square" alt="Android supported" />
  <img src="https://img.shields.io/badge/离线运行-无需登录-8b9b96?style=flat-square" alt="Offline first" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-white?style=flat-square" alt="MIT License" /></a>
  <a href="https://ifdian.net/a/hanhanha"><img src="https://img.shields.io/badge/爱发电-赞赏支持-946CE6?style=flat-square" alt="在爱发电赞赏支持" /></a>
</p>

<p align="center">
  <strong>把抽象的月薪，变成今天正在增长的数字。</strong><br />
  <a href="https://github.com/hanhanha-114514/zhuanleme/releases/latest">下载最新版</a>
  · <a href="#为什么做这个项目">开发初衷</a>
  · <a href="#本地开发">参与开发</a>
</p>

「赚了么」是一款面向打工人的离线工资实时计算工具。它会根据月薪、工作制度、上下班时间和午休时间，把正在流逝的工时转换成持续增长的收入数字，同时展示距离下班还有多久、本月累计收入，以及接下来还有多少工作日和休息日。

项目使用 Flutter 与 Dart 开发，目前优先支持 Windows 和 Android。应用无需注册账号，工资与作息保存在本地，可完全离线运行；Windows 有置顶小窗，Android 有桌面小部件，让今天赚了多少钱不必打开应用也能看见。

<p align="center">
  <img src="docs/images/product-overview.svg" alt="赚了么功能概览" width="100%" />
</p>

## 下载与安装

| 平台 | 下载 | 说明 |
| --- | --- | --- |
| Windows 10 / 11 x64 | [下载单文件安装程序](https://github.com/hanhanha-114514/zhuanleme/releases/download/v1.2.4/ZhuanLeMe-Windows-Setup-1.2.4.exe) | 无需手动安装运行库，安装后可使用桌面小窗 |
| Android 7.0 及以上 | [下载 APK](https://github.com/hanhanha-114514/zhuanleme/releases/download/v1.2.4/ZhuanLeMe-Android-1.2.4.apk) | 支持 2×2 紧凑小部件和信息版小部件，不包含锁屏功能 |

安装包、SHA-256 校验值和完整更新说明均可在 [Releases](https://github.com/hanhanha-114514/zhuanleme/releases/latest) 查看。

> Android 从旧版升级后，如果桌面小部件仍显示旧布局或加载错误，请先删除旧小部件，再从桌面重新添加一次。

## v1.2.4 有什么新变化

- Android 新增独立的 2×2 紧凑小部件，原有信息版小部件继续保留
- 快捷添加默认使用 2×2 小部件，并针对小米、Redmi、POCO 桌面压缩布局与增强兼容性
- Windows 日历改为自适应桌面布局：宽屏展示月历与月度概览，窄窗保持完整月历且无需页面滚动
- Windows 与 Android 的“今天”使用更醒目的实色高亮，手动调整日期增加独立标记
- 新增小部件结构、版本一致性和日历明暗主题视觉测试，降低后续更新的界面回退风险

## 月薪喵：今天是什么状态

月薪喵不是装饰，而是一眼可读的工作状态标签。应用内使用轻量逐帧动画，Android 桌面小部件使用低耗电状态帧。

<table align="center">
  <tr>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_before_work.png" width="108" alt="准备上班" /><br /><strong>准备上班</strong></td>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_working.png" width="108" alt="认真搬砖" /><br /><strong>认真搬砖</strong></td>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_almost_done.png" width="108" alt="快下班啦" /><br /><strong>快下班啦</strong></td>
  </tr>
  <tr>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_break_time.png" width="108" alt="午休回血" /><br /><strong>午休回血</strong></td>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_after_work.png" width="108" alt="下班快乐" /><br /><strong>下班快乐</strong></td>
    <td align="center"><img src="android/app/src/main/res/drawable-nodpi/widget_pet_rest_day.png" width="108" alt="今天休息" /><br /><strong>今天休息</strong></td>
  </tr>
</table>

## 为什么做这个项目

工资通常以“月”为单位出现，而人的工作感受发生在每一天、每一个小时。

当一天很漫长时，我们希望有一个简单、直观又带一点情绪价值的工具，把正在流逝的工作时间转换成看得见的回报。它不试图成为复杂的人力资源系统，只回答几个打工人最关心的问题：

- 今天已经赚了多少钱？
- 距离下班还有多久？
- 这个月实际工作了多少天？
- 接下来还有多少工作日和休息日？

这就是「赚了么」的初衷：让每一秒工作的价值变得可见，也提醒我们认真工作，更要认真休息。

## 适合谁使用

- 希望实时查看当日工资进度的上班族
- 单休、双休、大小周或自定义月休的用户
- 需要在桌面常驻查看收入和下班倒计时的用户
- 注重隐私，希望工资数据只保存在自己设备上的用户

## 已实现功能

- 月薪、工作制度、上下班时间和午休时间设置
- 单休、双休、大小周和自定义月休
- 今日收入实时计算、工作进度和下班倒计时
- 收入等价提示，把抽象金额换成熟悉的日常物品
- 今日、本周、本月统计与月度历史记录
- 可手动调整工作日与休息日的日历，并清晰标记今天与手动调整日期
- 图片、视频和动态渐变背景
- Windows 置顶、可拖动、半透明紧凑小窗
- Android 2×2 紧凑小部件与信息版小部件，显示收入、进度、倒计时、月度概览与状态表情
- 上班、下班前 5 分钟、下班与休息提醒
- 月薪喵状态动画与桌面状态表情
- 浅色、深色和跟随系统主题
- 无账号、SQLite 本地存储、离线运行
- Windows 与 Android 通用的密码加密备份文件
- 应用内隐私脱敏诊断日志

## 平台状态

| 平台 | 状态 | 交付形式 |
| --- | --- | --- |
| Windows | 已支持 | 单文件安装程序 |
| Android | 已支持 | APK |
| iOS | 规划中 | 尚未开始适配与发布 |

### 平台体验

- **Windows：** 适合上班时常驻桌面。完整页面负责设置和统计，紧凑小窗只保留今日收入、工作进度、下班倒计时和月薪喵。
- **Android：** 适合随时查看。桌面小部件由系统托管，不做锁屏常驻；小米、Redmi 和 POCO 设备内置了专门的添加引导。

## 计算口径

基础计算逻辑为：

```text
日薪 = 月薪 ÷ 当月实际工作天数
小时工资 = 日薪 ÷ 每日有效工作小时
秒工资 = 小时工资 ÷ 3600
```

午休时间不计入有效工作时长。实时金额始终根据当前时间重新计算，不采用简单的逐秒累加，因此电脑休眠或应用进入后台后恢复时不会产生累计误差。

应用展示的是按计划工时推算的收入，不等于扣除个人所得税、社保、公积金、请假、加班或绩效后的实际到账工资。本项目不提供财务或劳动法律建议。

## 隐私与离线能力

- 不需要登录或注册
- 工资、作息、背景和历史记录默认只保存在本机
- 不包含广告、埋点或云端数据上传
- 备份采用密码加密；密码不会被应用保存
- 导出的备份可在 Windows 与 Android 之间迁移
- 诊断日志保存在本地，并自动隐藏密码、工资金额和用户目录等敏感信息

详细说明见 [PRIVACY.md](PRIVACY.md)。

## 已知限制

- 收入按设定的计划工时推算，不等于扣税、社保、公积金、请假、加班或绩效后的实际到账金额
- Android 只提供桌面小部件，不做锁屏常驻；小部件刷新由系统桌面和省电策略决定
- 本地提醒依赖通知权限；精确触达还可能受到精确闹钟权限和厂商后台策略影响
- 跨设备迁移目前依赖手动导入加密备份，没有云同步；备份密码不会保存，也无法找回
- iOS 尚未开始适配与发布
- Windows 安装程序尚未进行商业代码签名，SmartScreen 可能提示，请只从 Releases 下载并核对 SHA-256

## 技术栈

- Flutter / Dart
- SQLite：本地业务数据
- `window_manager`：Windows 窗口与小窗模式
- `home_widget`：Android 桌面小组件
- `flutter_local_notifications`：本地计划通知
- AES-256-GCM + PBKDF2-HMAC-SHA256：本地备份加密

主要目录：

```text
lib/
├── core/       # 主题、平台服务、备份加密
├── data/       # SQLite 数据访问
├── domain/     # 工资模型与计算引擎
└── ui/         # 页面与通用组件
android/        # Android 原生配置与桌面小组件
windows/        # Windows Runner
installer/      # Windows 安装程序配置
test/           # 单元测试与界面测试
tool/           # 本地构建脚本
```

## 本地开发

环境要求：

- Flutter 3.44 或兼容版本
- Dart 3.12 或兼容版本
- Windows 构建需要 Visual Studio 的“使用 C++ 的桌面开发”工作负载
- Android 构建需要 Android SDK 与 JDK

```bash
flutter pub get
flutter analyze
flutter test
```

构建 Android APK：

```bash
flutter build apk --release
```

构建 Windows：

```bash
flutter build windows --release
```

正式 Android 分发必须在构建机器本地配置 `android/key.properties` 和发布证书。真实证书、密码和密钥文件不得提交到代码仓库。

## 路线图

- 继续优化 Android 小部件的响应式布局、状态刷新与不同桌面兼容性
- 完善多段休息时间与更灵活的排班规则
- 增加可选的节假日数据导入
- 适配 iOS，并探索符合平台规范的小组件体验
- 预留可选、端到端加密的云同步能力

## 参与贡献

欢迎提交 Issue、功能建议和代码改进。提交代码前请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。

如果这个项目让漫长的工作日变得更有盼头，欢迎点一个 Star，也欢迎把它分享给同样在认真生活的打工人。

## 赞赏支持

「赚了么」会持续保持免费、开源和本地优先。如果这个项目对你有帮助，可以通过爱发电支持后续开发与维护：

<p align="center">
  <a href="https://ifdian.net/a/hanhanha"><strong>在爱发电支持「赚了么」</strong></a>
</p>

赞赏完全自愿，不会影响任何功能的使用与获取。

## 开源许可

本项目源代码使用 [MIT License](LICENSE) 开源。月薪喵图片素材的分发范围单独说明于 [ASSET_LICENSES.md](ASSET_LICENSES.md)。
