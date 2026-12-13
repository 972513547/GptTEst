# 时序倒计时 · TimeCount

一款离线 Android 倒计时 App，支持 Android 8.0 及以上，无广告、无需账号。

- 按日期倒计时、按时长倒计时，以及从过去某个时间开始的正计时
- 多个事件，支持编辑、删除、置顶；时长倒计时可以重新开始
- 本地保存、深色/浅色/跟随系统、桌面小组件
- 到期提醒；Android 13+ 需要允许通知。Android 12+ 可以在应用菜单中开启精确提醒；未开启时系统可能延迟通知。强行停止应用后请重新打开以恢复提醒。
- 桌面长按空白处 → 小组件 → 时序倒计时，显示最近到期的倒计时

## 在 GitHub 构建 APK

打开仓库的 **Actions → Build Android APK**。推送或提交 Pull Request 会自动构建，也可以点 **Run workflow** 手动构建。运行成功后，在该运行页面的 **Artifacts** 区域下载 **TimeCount-debug**，解压后安装 **TimeCount-debug.apk**。这是供个人测试安装的调试包，不是应用商店发布包；每次 CI 构建的调试签名可能不同，手机拒绝覆盖安装时需先备份所需数据，再卸载旧版。

## 本地构建

使用 JDK 17、Android SDK Platform 35、Build Tools 34.0.0 与 Gradle 8.9，或者用 Android Studio 打开项目。

```sh
bash scripts/test.sh
gradle :app:lintDebug :app:assembleDebug
```

APK 输出到 `app/build/outputs/apk/debug/app-debug.apk`。项目没有网络权限，数据只保存在本机；卸载会清除数据。
