# App Language

[简体中文](README.md) · English

The [macOS companion](macosapp/README.md) bundles ADB and lets you select a device and change app languages from your Mac without installing the Android tool. The instructions below cover the Android app.

Set a language for an individual app on Android 13 or later. For example, keep your phone in English and use a Chinese interface in an app that has no language picker. The tool requires a one-time ADB grant and works without root. Its interface is in Chinese.

**The target app must have the requested language resources installed.** This tool does not translate text or download language packs. Apps that read the global system language, use a server-side setting, or override Android’s language preference may ignore the change.

## Quick start

1. Install the main APK and open 应用语言. See the build instructions below to create the APK from source.
2. Install [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) on your computer. Enable USB debugging in Developer options, connect your phone to a trusted computer, and approve the debugging request on your phone.
3. Run the commands below. Once the permission banner disappears, you can disconnect the phone and turn off USB debugging.

   ```sh
   adb devices
   adb shell pm grant dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
   ```

   If an emulator and one USB phone are connected, replace `adb shell` in the second command with `adb -d shell` to select the phone. If the system blocks the grant, see the [device troubleshooting guide](https://priv-kit.pages.dev/guide/startup-tutorial#coloros).

4. Search by app name or package, tap the app, choose a language, and tap **打开应用** (Open app). If the interface stays the same, save your work and restart the target app. Select **跟随系统** (Follow system) to reset the preference.

**You can uninstall App Language after setup.** Android keeps the target app’s language preference. Uninstalling the tool clears its local history. To change or reset a preference with this tool later, reinstall it and grant the permission again.

## App list

- The list shows visible apps with launcher entries for the current user. Enable **显示系统应用** (Show system apps) to include preinstalled apps and their updates.
- **仅看有记录** (Show recorded apps only) filters by the last setting saved by this tool. Selecting Follow system removes the entry. Changes made through Android settings, ADB, or other apps are not reflected in this history.
- The picker lists languages and regions. The target app’s installed resources determine which choices work.

## Permission and privacy

`CHANGE_CONFIGURATION` grants broad access to system configuration. The tool calls `LocaleManager.setApplicationLocales` through the target package’s context to set the selected app’s language without loading its code. Some manufacturers restrict the grant or cross-app calls.

The tool requests no internet permission. It processes the app list and history locally and opens the help link in an external browser. To keep the tool installed but revoke its permission, run the following command.

```sh
adb shell pm revoke dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
```

## Build from source

Use JDK 21, Android SDK Platform 36, and the included Gradle Wrapper. Configure the SDK in Android Studio or set `ANDROID_HOME`. On Windows, replace `./gradlew` with `.\\gradlew.bat`.

```sh
./gradlew :app:assembleDebug :demo:assembleDebug lintDebug
```

| Module | Debug APK |
| --- | --- |
| Main app | `app/build/outputs/apk/debug/app-debug.apk` |
| Optional test app | `demo/build/outputs/apk/debug/demo-debug.apk` |

Sign public builds with your own release key. Keep signing keys and passwords outside the repository.

## Verify language switching

Language Demo includes English and Chinese resources without a language menu or a declared `localeConfig`. Install both debug APKs on an English-language device and grant the permission. Choose **简体中文（中国大陆）** for Language Demo. “Hello” should change to “你好”. Select Follow system to restore “Hello”.

Language switching, reset, and persistence after uninstalling the tool were verified on an Android API 37 emulator. Behavior may vary across Android versions and manufacturers.
