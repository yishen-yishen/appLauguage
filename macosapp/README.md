# 应用语言 · macOS

在 Mac 上管理 Android 13 及以上设备的单个应用语言。支持 USB 调试设备、模拟器以及已连接到本机 ADB 服务的无线设备。本地构建的应用内含 ADB，手机无需安装配套 APK。

## 使用

1. 在 macOS 14 或更高版本上打开 `build/应用语言.app`。如使用压缩包，先解压 `AppLanguage-macOS.zip`，可将应用拖入「应用程序」。
2. 手机开启 USB 调试，用数据线连接 Mac，解锁并允许这台电脑调试。首次连接时请核对电脑是否可信。
3. 单台设备会自动加载，多台设备时在左侧按型号和序列号选择。右侧显示 Android 版本。可按 ⌘R 重新读取应用和语言。
4. 按名称或包名搜索应用。系统应用默认隐藏。点击应用右侧的语言按钮，选择语言即可写入，选择「跟随系统」可清除该应用的语言偏好。修改可能触发应用重启，请先保存工作。
5. 完成后可以断开设备并关闭 USB 调试。语言偏好由 Android 保存。应用退出后不必在 Mac 或手机上常驻。

**目标应用需支持相应语言资源。** 搜索框支持语言名称或代码，例如 `zh-CN`。菜单不代表目标应用的翻译清单。若界面没有变化，请重开应用，并确认已安装所需语言包。使用独立语言逻辑的应用可能忽略 Android 偏好。

## 工作方式与限制

- 每 3 秒检查一次设备状态。优先按 ADB transport ID 定位已选设备，写入前核对当前 Android 用户。只管理当前用户下有桌面启动入口的应用。
- 读取名称和图标时，将本项目的 `AppList.jar` 临时复制到设备的 `/data/local/tmp/applanguage-<UUID>.jar`，用 shell 身份运行后尝试删除。中途拔线可能留下该文件。助手不安装 APK、不修改权限、不读取应用私有数据。清单助手不可用时，使用系统命令查询应用名称和安装包中的启动图标，无法读取时显示包名。
- 通过 `cmd locale` 查询、写入和读回偏好。「仅看已指定语言」依据最近一次从设备读到的非空偏好。外部修改后请刷新。「未能读取」表示系统未返回可识别的偏好。
- 若设备拒绝 ADB 操作，可[查看排查指南](https://priv-kit.pages.dev/guide/startup-tutorial#coloros)。ADB 服务与 Android Studio 共用。应用不会自动强停手机应用或关闭 ADB 服务。

## 构建

本次使用 Xcode、JDK 21、Android SDK Platform 36、Build-Tools 36.0.0 和 Platform-Tools。脚本默认读取 `~/Library/Android/sdk`，可通过 `ANDROID_HOME` 指定路径。请让 `java` 和 `javac` 指向 JDK 21。

```sh
cd macosapp
swift test
./build.sh
open build/应用语言.app
```

可在 Xcode 打开 `Package.swift` 编辑源码。请用 `build.sh` 生成完整应用，单独运行 Swift 可执行文件不会打包 ADB 和助手。脚本直接读取 Android 的 logo.xml 生成图标，构建兼容 Apple Silicon 和 Intel 的通用应用，使用临时签名，输出应用及 ZIP。内置 ADB 和对应的 NOTICE 来自本地 SDK，二进制文件不加入版本库。公开发布前请核对分发条款并完成 Developer ID 签名和公证。

## 模拟器集成测试

先在测试模拟器安装仓库的 `demo` 模块，并完成上述构建。在 `macosapp` 目录执行下列命令，按实际情况替换模拟器序列号。测试会给 `demo.language` 设置简体中文，再恢复跟随系统，最后还原初始偏好。

```sh
swiftc Sources/AppLanguage/Bridge.swift Sources/AppLanguage/PackageArtwork.swift Helper/Smoke.swift -o build/smoke
build/smoke emulator-5554
```
