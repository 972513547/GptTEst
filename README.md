# Hypn Client

**面向动画作画爱好者的非官方 Sakugabooru Android 客户端。**

[![Android Build](https://github.com/972513547/GptTEst/actions/workflows/sakuga-android.yml/badge.svg)](https://github.com/972513547/GptTEst/actions/workflows/sakuga-android.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/Android-ARM64-green)
![Flutter](https://img.shields.io/badge/Flutter-3.50.1-02569B)

[APK 下载](https://github.com/972513547/GptTEst/releases) · [问题反馈](https://github.com/972513547/GptTEst/issues) · [Sakugabooru 官网](https://www.sakugabooru.com)

## 项目简介

Sakuga Client 使用 Flutter 和 Media Kit 提供独立的动画作画浏览与媒体播放体验，通过 Sakugabooru 的公开 JSON 接口获取作品数据，并非网页套壳。项目目前处于早期开发阶段。

## 功能

以下功能已实现首版代码，仍需通过构建和真机测试验证。

- 作品双列浏览、分页加载与下拉刷新
- 标签及原画师搜索
- 视频循环播放、图片浏览
- 作品标签、评分、尺寸及来源展示
- 本地收藏
- 原始媒体下载至应用专属存储目录
- 深色 Material 3 界面

### 开发路线

- [ ] 真机兼容性验证
- [ ] 播放历史与下载管理
- [ ] 标签筛选及排序优化
- [ ] 完善播放器与全屏体验
- [ ] 评估翻译功能的移植
- Anime4K 超分辨率及补帧功能不再纳入移植范围；保留原始分辨率播放。

## 版本更新日志（Changelog）

> 以下版本号用于区分开发阶段；GitHub Releases 当前仍使用自动构建标签，并非正式语义化版本标签。最新版本置顶。

### v0.4.4 — 标签联动与总页数

- 详情标签可点击，返回首页并按该标签重新筛选。
- JSON 无总数时尝试同源 XML 统计接口；支持 DAPI 和 Moebooru，失败不影响浏览。
- 总页数未知时明确显示问号，不伪造结果。

### v0.4.3 — 首页分页与筛选数量

- 首页改为明确分页，支持首页、上一页、下一页、末页和输入页码跳转。
- 显示 API 返回的筛选总数、本页数量及后续数量；网站没有总数时明确提示，不以已加载数量冒充总数。
- 更改搜索条件时回到第一页；每页保持 24 项，支持当前页刷新。

### v0.4.2 — 显示与交互修复

- 深色主题统一背景、列表、弹窗及文本颜色；设置与播放器弹窗在深色模式使用稳定的不透明主题面。
- 播放器全屏请求横屏，退出恢复竖屏。
- 替换所有现有 Android 启动图标资源与自适应图标引用。
- Flutter 中文本地化，长按文本菜单显示中文。

### v0.4.1 — 快捷标签与下载目录

- 搜索栏下方新增可增删的持久化快捷标签，默认 video，点击直接搜索，按网站独立保存。
- 设置新增下载保存路径，支持自定义绝对路径、写入权限检查和恢复默认。
- 下载管理读取当前保存目录，原有文件不自动迁移。
- 保留既有 Release 命名及签名规则。

### v0.4.0 — Hypn Client

- 应用名称更新为 Hypn Client，保留包名及现有 Release 规则。
- 新增按原版分组结构适配的设置与本地个人中心，主题、玻璃、网格、播放器设置、收藏、历史与下载管理。
- Iwara 专属社区及增强功能不进入新设置页。
- 原版设置及个人中心的完整一比一适配和图标资源仍需验收。

### v0.3.2 — 液态玻璃与进度预览

状态：源码提交，待构建与设备验证。

- 复用 LoveIwara 原版液态玻璃渲染体系，接入播放器设置面板。
- 复用 SeekPreview 与 PlayerBoxScope，拖动进度条或横向滑动时显示对应视频画面。
- 独立静音预览播放器，按需创建、限流请求、退出释放；失败时显示时间戳。
- 不恢复 Anime4K 或补帧。

### v0.3.1 — 播放器手势与续播

状态：源码更新，待构建及真机验证。

- 增加左右区域垂直滑动亮度、音量调节及原版 HUD 图标。
- 增加分站、分作品的本地断点续播记录及静音音量恢复。
- 明确取消 Anime4K 超分辨率与补帧功能的移植计划，保留原始画质播放；上游相关未启用源码暂时保留。

### v0.3.0 — 原版播放器移植预览

状态：源码开发提交，待构建及真机验证。

- 直接复用 LoveIwara 的 PlayerIcon、AspectCorrectedVideo 和 ToolbarFadeVisibility。
- 新增 Booru 播放器桥接层：上下工具栏、进度拖动、双击快进/快退、长按倍速、锁定、全屏、音量与倍速设置。
- 原始 MyVideoScreen 与完整工具栏依赖 Iwara 专用控制器及服务；本版尚未达到完整 1:1 移植，队列、预览帧、亮度手势等仍待适配。

### v0.2.1 — 第二版预览修复

状态：代码已提交，APK 构建中，尚未确认发布。

- 修复详情页收藏读取与写入使用不同存储键的问题，按网站隔离收藏。
- 增加滚动控制器连接状态判断，减少页面切换时的滚动异常。
- 保留 v0.2.0 的多站点接口和界面改进。

源码：[7a62e3b](https://github.com/972513547/GptTEst/commit/7a62e3ba8be0defb42e7df536088ba5ecfc1b3c9) · [构建记录](https://github.com/972513547/GptTEst/actions/runs/49117870082)

### v0.2.0 — 第二版预览

状态：代码已提交，构建验证中。

- 新增 Gelbooru DAPI 适配，支持 XML 与 JSON 作品列表解析。
- 保留 Sakugabooru / Moebooru 接口兼容性。
- 新增网站管理：添加、编辑、删除、切换及连接测试。
- 新增 HTTPS API 地址校验、请求超时与异常提示。
- 支持可选 API Key 和 User ID，使用安全存储。
- 引入分站收藏存储和站点切换后的列表刷新。
- 复用 LoveIwara 瀑布流与图片缓存组件，新增侧边导航及系统深浅色主题。
- 完整原版 UI、浏览历史、自定义字段映射、液态玻璃效果及 HTTP/3 验证仍属于后续工作。

源码：[f2dfa0b](https://github.com/972513547/GptTEst/commit/f2dfa0b9e726ddba40e4ed3bbd24e1470133d32b) · [构建记录](https://github.com/972513547/GptTEst/actions/runs/49117776838)

### v0.1.0 — 第一版

状态：构建成功，已发布 APK，尚未完成真机测试。

- 基于 LoveIwara 开源工程建立独立 Android 客户端。
- 接入 Sakugabooru JSON API，支持双列浏览、分页、刷新及标签搜索。
- 支持视频循环播放、图片浏览、作品详情、本地收藏和媒体下载。
- 使用深色 Material 3 界面。
- 配置 Android ARM64 Release 构建、Debug 签名及 GitHub Actions 自动发布。
- 建立独立项目 README，保留上游 MIT 许可和致谢。

源码：[dc0ea37](https://github.com/972513547/GptTEst/commit/dc0ea373be095461f8c3886fe85c0817e8e68246) · [已发布 APK](https://github.com/972513547/GptTEst/releases/tag/sakuga-49116487898-1)

## 安装

从 [Releases](https://github.com/972513547/GptTEst/releases) 查找名称为 Sakuga Client Android 的预发布版本，下载 `Sakuga-Client-arm64.apk`。旧版 TimeCount、MediaHub 发布包不属于本项目。

当前目标为 Android 7.0（API 24）及以上 ARM64 设备，实际兼容性待验证。安装包采用 Debug 密钥签名的 Release 构建，不需要正式签名证书。不同构建使用的签名可能不同，覆盖安装前请备份数据。

## 开发与构建

| 项目 | 配置 |
| --- | --- |
| Flutter | 3.50.1 |
| Java | 21 |
| 平台 | Android ARM64 |
| 应用包名 | com.sakuga.client |
| 应用入口 | lib/sakuga_main.dart |
| 默认数据接口 | https://www.sakugabooru.com/post.json |
| 第二版接口 | Gelbooru DAPI / Moebooru（XML / JSON，待验证） |

```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings lib/sakuga_main.dart
FRAME_INTERP_DISABLE=1 flutter build apk --release --flavor standard --target-platform android-arm64 --target lib/sakuga_main.dart
```

GitHub Actions 工作流负责静态检查、编译及 APK 预发布。构建配置见 [sakuga-android.yml](.github/workflows/sakuga-android.yml)。暂时保留上游跨平台源码以便后续复用，但当前只构建 Android 版本。

## Contributors · 贡献者

按 Sakuga Client 初始化至 `1e2ffb6` 的提交次数统计，不含旧项目及本次图表更新。

```mermaid
pie showData
    title Contributors
    "972513547" : 7
    "github-actions[bot]" : 1
```

| 贡献者 | 提交次数 | 占比 |
| --- | ---: | ---: |
| 972513547 | 7 | 87.5% |
| GitHub Actions Bot | 1 | 12.5% |

上游 LoveIwara 以源码快照导入，历史贡献未计入此图。提交次数不代表代码量。

## 声明与致谢

本项目不是 Sakugabooru 官方应用，与网站运营方无隶属关系。媒体内容及相关权利归原权利人所有，请遵守网站使用规则和适用法律。

本项目基于 [LoveIwara](https://github.com/FoxSensei001/LoveIwara) 的开源工程进行适配，感谢原作者 FoxSensei001 及所有贡献者。保留原始 MIT 版权及许可声明，详见 [LICENSE](LICENSE)。第三方组件遵循各自的许可证。
