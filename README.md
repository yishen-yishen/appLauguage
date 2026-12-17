# 应用语言

简体中文 · [English](README.en.md)

也可以使用 [macOS 版](macosapp/README.md)，通过内置 ADB 在 Mac 上选择设备和修改应用语言，无需在手机安装本工具。下文介绍 Android 版。

在 Android 13 及以上系统中，为单个应用指定语言。例如，手机系统保持英文，让某个没有语言菜单的应用显示中文。无需 Root，首次使用需通过 ADB 授权。

**目标应用需支持相应语言资源。** 本工具不会翻译界面或下载语言包。应用若直接读取系统语言、使用服务端语言设置或自行覆盖语言偏好，可能不会生效。

## 快速开始

1. 安装主应用 APK，打开「应用语言」。如需自行构建，请看下方的构建步骤。
2. 在电脑上安装 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)。在手机的开发者选项中开启 USB 调试，通过数据线连接可信电脑，并在手机上确认调试请求。
3. 在终端运行以下命令。首页的授权提示消失后，即可断开电脑并关闭 USB 调试。

   ```sh
   adb devices
   adb shell pm grant dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
   ```

   如果同时连接了模拟器和一台 USB 真机，将上面第二行开头的 `adb shell` 改为 `adb -d shell` 即可指定真机。若系统阻止授权，请[查看解决方法](https://priv-kit.pages.dev/guide/startup-tutorial#coloros)。

4. 搜索应用名称或包名，点选应用并选择语言，然后点「打开应用」。如果界面没有变化，保存工作后重新启动目标应用。要恢复默认语言，请选择「跟随系统」。

**设置完成后即可卸载本工具，已设置的应用语言仍会保留。** Android 为目标应用保存语言偏好。卸载会清除本工具的本地记录。若以后需要通过本工具修改或恢复语言，请重新安装并授权。

## 应用列表

- 默认列出当前用户下可见且有桌面启动入口的非系统应用。勾选「显示系统应用」可同时查看预装应用及其更新版本。
- 「仅看有记录」根据本工具的「上次设置」筛选。选择「跟随系统」会清除对应记录。通过系统设置、ADB 或其他应用做出的更改不会同步到这里。
- 语言菜单列出可选的语言和地区，具体支持范围取决于目标应用已安装的资源。

## 权限与隐私

`CHANGE_CONFIGURATION` 允许修改系统配置，权限范围较广。工具通过目标包的上下文调用 `LocaleManager.setApplicationLocales`，只设置所选应用的语言，不加载目标应用代码。部分厂商可能限制授权或跨应用调用。

工具不申请网络权限。应用列表和设置记录仅在本机处理，帮助链接由外部浏览器打开。保留工具但希望撤销权限时，可运行以下命令。

```sh
adb shell pm revoke dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
```

## 从源码构建

使用 JDK 21、Android SDK Platform 36 和仓库内的 Gradle Wrapper。通过 Android Studio 配置 SDK，或设置环境变量 `ANDROID_HOME`。Windows 下将 `./gradlew` 换为 `.\\gradlew.bat`。

```sh
./gradlew :app:assembleDebug :demo:assembleDebug lintDebug
```

| 模块 | 调试包 |
| --- | --- |
| 主应用 | `app/build/outputs/apk/debug/app-debug.apk` |
| 可选测试应用 | `demo/build/outputs/apk/debug/demo-debug.apk` |

发布 APK 前请使用自己的发布密钥签名，将密钥和密码保存在仓库之外。

## 验证语言切换

Language Demo 包含英文和中文资源，没有语言菜单，也没有声明 `localeConfig`。在英文系统上安装两个调试包并授权，给 Language Demo 指定简体中文，界面应从「Hello」变为「你好」。选择「跟随系统」后应恢复为「Hello」。

已在 Android API 37 模拟器上验证语言切换、恢复和卸载工具后保留偏好。其他系统版本和厂商设备可能有差异。
