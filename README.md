# 应用语言

简体中文 · [English](README.en.md)

**手机系统用英文，单独让时钟用中文。** 即使应用里没有语言菜单，你也可以用「应用语言」为它指定语言，其他应用保持原样。随时选择「跟随系统」即可恢复。

适用于 Android 13 及以上，无需 Root。**目标应用需已安装对应语言资源。** 本工具不会翻译界面或下载语言包。

## 功能与视频演示

<table>
<tr>
<td width="210" align="center">
<a href="docs/media/app-language.mp4"><img src="docs/media/video-cover.png" width="190" alt="播放演示：系统用英文，单个 App 用中文"></a>
</td>
<td valign="middle">

**按应用设置语言，手机和 Mac 都能操作**

- **Android** · 首次用电脑授权，之后直接在手机上切换。
- **macOS** · 内置 ADB，可选择已连接的手机或模拟器，手机无需安装本工具。
- **两端都支持** · 按名称或包名搜索、显示系统应用、选择语言和地区、恢复跟随系统。

[▶ 查看完整演示（33 秒，中文）](docs/media/app-language.mp4) · [下载 MP4](docs/media/app-language.mp4?raw=true)

前 24 秒演示安卓端操作，随后介绍 Mac 版。

</td>
</tr>
</table>

## 运行截图

### Android · 从 World Clock 到世界时钟

下图来自同一台 Android 模拟器。切换前后，系统语言一直是英语（美国）。点击图片可查看原图。

| ① 切换前 | ② 搜索 Clock | ③ 选择简体中文 | ④ 重新打开时钟 |
| :---: | :---: | :---: | :---: |
| [![英文时钟，标题为 World Clock](docs/media/clock-before.png)](docs/media/clock-before.png) | [![勾选显示系统应用后搜索 Clock](docs/media/android-search.png)](docs/media/android-search.png) | [![时钟的语言菜单，包含跟随系统和简体中文](docs/media/android-languages.png)](docs/media/android-languages.png) | [![时钟标题变成世界时钟，日期也变成中文](docs/media/clock-after.png)](docs/media/clock-after.png) |

找不到时钟这类预装应用时，勾选「显示系统应用」。切换后，标题和日期都变成了中文。

### macOS · 在电脑上查看和修改手机应用的语言

在左侧选择设备，在右侧搜索应用，点击应用旁的语言按钮即可修改。下图中，顶部的系统语言仍是「英语（美国）」，Clock 右侧显示「简体中文」。

[![Mac 版选中 Android 模拟器，系统为英文，Clock 单独使用简体中文](docs/media/macos.png)](docs/media/macos.png)

## 开始使用

两种方式任选其一。两端界面均为中文。

### 方式一：在 Android 手机上设置

1. 安装主应用 APK，打开「应用语言」。在电脑上安装 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools)。
2. 在手机「开发者选项」中开启 USB 调试，用数据线连接可信电脑，在手机上确认调试请求。
3. 在电脑终端执行以下命令。确认设备状态为 `device` 后再执行第二行。

   ```sh
   adb devices
   adb shell pm grant dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
   ```

   如果同时连接了一台 USB 真机和模拟器，把第二行的 `adb shell` 改为 `adb -d shell` 即可指定真机。若系统拒绝授权，请[查看解决方法](https://priv-kit.pages.dev/guide/startup-tutorial#coloros)。

4. 首页授权提示消失后，即可断开电脑并关闭 USB 调试。搜索目标应用，选择语言，点「打开应用」检查效果。

**设置完成后可以卸载本工具。** Android 会保留目标应用的语言偏好。卸载会清除本工具的操作记录，以后如需再用本工具修改语言，请重新安装并授权。

### 方式二：在 Mac 上设置

1. 在 macOS 14 或更高版本打开「应用语言.app」，支持 Apple Silicon 和 Intel。
2. 在手机上开启 USB 调试，连接 Mac 并允许调试。Mac 版已内置 ADB，无需执行上面的授权命令。
3. 选择设备，搜索目标应用，点击右侧语言按钮选择语言。完成后可断开连接并关闭 USB 调试。按 ⌘R 可重新读取设备上的设置。

## 常见问题

**为什么选了中文，界面还是英文？** 先保存工作并重新打开目标应用。语言列表包含系统可选的语言，目标应用可能缺少相应资源，也可能使用账号、服务端或自己的语言设置。部分厂商还会限制跨应用修改。

**如何恢复默认语言？** 在同一应用的语言菜单里选「跟随系统」。其他应用的设置不受影响。

**两端的筛选结果为什么不同？** 安卓端「仅看有记录」只看本工具的本地操作记录，外部修改不会同步，选择「跟随系统」会清除对应记录。Mac 端「仅看已指定语言」根据最近一次从设备读到的语言偏好筛选。

**如何撤销授权？** 安卓端的 `CHANGE_CONFIGURATION` 权限允许修改系统配置，请只授予可信版本。保留工具但想撤销权限时，运行以下命令。撤销权限不会重置已设置的语言。

```sh
adb shell pm revoke dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
```

**应用信息如何处理？** 安卓端不申请网络权限，记录保存在本机。Mac 端通过 ADB 读取当前用户的应用信息。为获取名称和图标，会在设备上临时运行清单助手，结束后尝试删除。若助手不可用，会用系统命令补全信息。两端的帮助链接由外部浏览器打开。

---

## 开发者指南

### 项目结构

| 目录 | 用途 |
| --- | --- |
| [app](app/) | Android 主应用，通过目标包的上下文调用 `LocaleManager.setApplicationLocales`，不加载目标应用代码。 |
| [demo](demo/) | 只有中英文资源的测试应用，没有语言菜单，也没有声明 `localeConfig`。 |
| [macosapp](macosapp/) | SwiftUI 客户端，通过 ADB 的 `cmd locale` 读写语言偏好并核对结果。 |

### 构建 Android 版

使用 JDK 21、Android SDK Platform 36 和仓库内的 Gradle Wrapper。在 Android Studio 中配置 SDK 或设置 `ANDROID_HOME`。Windows 下将 `./gradlew` 换成 `.\gradlew.bat`。

```sh
./gradlew :app:assembleDebug :demo:assembleDebug lintDebug
```

- 主应用输出到 `app/build/outputs/apk/debug/app-debug.apk`。
- 测试应用输出到 `demo/build/outputs/apk/debug/demo-debug.apk`。

签名发布时，安装 Build-Tools 36.0.0，将 `APP_LANGUAGE_KEY_DIR` 指向仓库外的私有目录，准备 `release.p12`（别名 `applanguage`）和 `store.pass`，然后运行 [release-android.sh](release-android.sh)。输出为 `app/build/outputs/apk/release/app-release.apk`。请妥善备份密钥，勿将密钥或密码提交到仓库。

### 构建 macOS 版

在 Mac 上准备 Xcode、JDK 21 和 Android SDK（Platform 36、Build-Tools 36.0.0、Platform-Tools）。从仓库根目录执行以下命令。

```sh
cd macosapp
swift test
./build.sh
```

脚本生成 `macosapp/build/应用语言.app` 和 ZIP，包含 ADB、清单助手和从安卓图标生成的 Mac 图标。默认使用本地签名，未做 Apple 公证。详见 [Mac 构建及集成测试说明](macosapp/README.md)。

### 验证语言切换

在英文系统上安装两个调试包，按上文为主应用授权。给 Language Demo 指定简体中文，确认「Hello」变为「你好」。选「跟随系统」后应恢复为「Hello」。可再次切换中文并卸载主应用，验证偏好是否保留。

已在 Android API 37 模拟器上验证上述流程。其他系统版本及厂商设备可能有差异。
