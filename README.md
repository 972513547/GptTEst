# Sakuga Client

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
- [ ] 评估 Anime4K、补帧及翻译功能的移植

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
| 数据接口 | https://www.sakugabooru.com/post.json |

```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings lib/sakuga_main.dart
FRAME_INTERP_DISABLE=1 flutter build apk --release --flavor standard --target-platform android-arm64 --target lib/sakuga_main.dart
```

GitHub Actions 工作流负责静态检查、编译及 APK 预发布。构建配置见 [sakuga-android.yml](.github/workflows/sakuga-android.yml)。暂时保留上游跨平台源码以便后续复用，但当前只构建 Android 版本。

## 声明与致谢

本项目不是 Sakugabooru 官方应用，与网站运营方无隶属关系。媒体内容及相关权利归原权利人所有，请遵守网站使用规则和适用法律。

本项目基于 [LoveIwara](https://github.com/FoxSensei001/LoveIwara) 的开源工程进行适配，感谢原作者 FoxSensei001 及所有贡献者。保留原始 MIT 版权及许可声明，详见 [LICENSE](LICENSE)。第三方组件遵循各自的许可证。
