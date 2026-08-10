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

「赚了么」是一款面向打工人的离线工资实时计算工具。它会根据月薪、工作制度、上下班时间和午休时间，实时展示今天已经赚了多少钱、距离下班还有多久，以及本月累计收入和剩余休息日。

项目使用 Flutter 与 Dart 开发，目前优先支持 Windows 和 Android。应用无需注册账号，核心数据保存在本地，可离线运行。

<p align="center">
  <img src="docs/images/product-overview.svg" alt="赚了么功能概览" width="100%" />
</p>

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
- 今日、本周、本月统计与月度历史记录
- 可手动调整工作日与休息日的日历
- 图片、视频和动态渐变背景
- Windows 置顶半透明紧凑小窗
- Android 桌面小组件，不包含手机锁屏功能
- 上班、下班与休息提醒
- 浅色、深色和跟随系统主题
- 无账号、SQLite 本地存储、离线运行
- Windows 与 Android 通用的密码加密备份文件

## 平台状态

| 平台 | 状态 | 交付形式 |
| --- | --- | --- |
| Windows | 已支持 | 单文件安装程序 |
| Android | 已支持 | APK |
| iOS | 规划中 | 尚未开始适配与发布 |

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

详细说明见 [PRIVACY.md](PRIVACY.md)。

## 技术栈

- Flutter / Dart
- SQLite：本地业务数据
- `window_manager`：Windows 窗口与小窗模式
- `home_widget`：Android 桌面小组件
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

- 继续优化 Android 小组件的响应式布局与更新体验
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

本项目使用 [MIT License](LICENSE) 开源。
