# App Language

[简体中文](README.md) · English

**Keep your phone in English and use Clock in Chinese.** App Language lets you choose a language for an individual app, even when it has no language menu. Other apps keep their settings. Choose **Follow system** at any time to switch back.

Requires Android 13 or later. No root needed. **The target app must have the requested language resources installed.** This tool does not translate text or download language packs.

## Features and video

<table>
<tr>
<td width="210" align="center">
<a href="docs/media/app-language.mp4"><img src="docs/media/video-cover.png" width="190" alt="Watch the demo showing an English system and a Chinese app"></a>
</td>
<td valign="middle">

**Choose an app’s language from your phone or Mac**

- **Android** · Grant permission once from a computer, then switch languages on your phone.
- **macOS** · Use the bundled ADB to select a connected phone or emulator. No companion APK required.
- **Both** · Search by name or package, show system apps, choose a language and region, or restore the system default.

[▶ Watch the demo (33 seconds, Chinese)](docs/media/app-language.mp4) · [Download MP4](docs/media/app-language.mp4?raw=true)

The first 24 seconds show Android, followed by the Mac workflow.

</td>
</tr>
</table>

## Screenshots

### Android · From World Clock to 世界时钟

These screenshots come from the same Android emulator. The system language stayed English (US) throughout. Click any image to enlarge it.

| ① Before | ② Find Clock | ③ Select Chinese | ④ Reopen Clock |
| :---: | :---: | :---: | :---: |
| [![Clock showing World Clock in English](docs/media/clock-before.png)](docs/media/clock-before.png) | [![Search for Clock with Show system apps enabled](docs/media/android-search.png)](docs/media/android-search.png) | [![Clock language picker with Follow system and Simplified Chinese](docs/media/android-languages.png)](docs/media/android-languages.png) | [![Clock showing 世界时钟 and the date in Chinese](docs/media/clock-after.png)](docs/media/clock-after.png) |

Enable **显示系统应用** (Show system apps) to find preinstalled apps like Clock. After the switch, both the heading and the date appear in Chinese.

### macOS · Manage Android app languages from your Mac

Select a device in the sidebar, search for an app, then click its language button. Here, the header shows English (US) as the system language while the Clock row shows Simplified Chinese.

[![The Mac app showing an Android emulator with English as the system language and Chinese for Clock](docs/media/macos.png)](docs/media/macos.png)

## Getting started

Choose either method. Both interfaces are in Chinese.

### Option 1 · Set languages on your Android phone

1. Install the main APK and open **应用语言** (App Language). Install [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) on your computer.
2. Enable USB debugging in Developer options. Connect your phone to a trusted computer with a data cable and approve the debugging request on your phone.
3. Run the following commands on your computer. Check that the phone is listed as `device` before running the second command.

   ```sh
   adb devices
   adb shell pm grant dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
   ```

   If one USB phone and an emulator are connected, replace `adb shell` with `adb -d shell` in the second command to select the phone. If the system blocks the grant, see the [device troubleshooting guide](https://priv-kit.pages.dev/guide/startup-tutorial#coloros).

4. Once the permission banner disappears, you can disconnect the phone and turn off USB debugging. Find the target app, choose a language, and tap **打开应用** (Open app) to check the result.

**You can uninstall App Language after setup.** Android keeps the target app’s language preference. Uninstalling the tool clears its local history. To use the tool again, reinstall it and grant permission again.

### Option 2 · Set languages from your Mac

1. Open **应用语言.app** on macOS 14 or later. Both Apple Silicon and Intel Macs are supported.
2. Enable USB debugging on the phone, connect it to the Mac, and approve the debugging request. The Mac app includes ADB. You can skip the permission command above.
3. Select a device, find the target app, and click its language button to make a selection. Disconnect and turn off USB debugging when done. Press ⌘R to refresh the settings from the device.

## Frequently asked questions

**Why is the app still in English?** Save your work and reopen the app. The picker lists system languages. The app might lack the required resources or follow an account preference, a server setting, or its own language selection. Some manufacturers also restrict changes across apps.

**How do I reset an app?** Choose **跟随系统** (Follow system) in its language menu. This leaves other apps unchanged.

**Why do the filters show different results?** On Android, **仅看有记录** (Show recorded apps only) uses this tool’s local history. External changes do not update it, and choosing Follow system clears the entry. On Mac, **仅看已指定语言** (Show apps with a language set) uses preferences last read from the device.

**How do I revoke permission?** The Android permission `CHANGE_CONFIGURATION` allows broad configuration changes. Grant it only to a trusted build. To revoke it while keeping the tool installed, run the following command. Existing language preferences are preserved.

```sh
adb shell pm revoke dev.yishen.applanguage android.permission.CHANGE_CONFIGURATION
```

**How is app information handled?** The Android tool requests no internet permission and stores history locally. The Mac app reads the current user’s app list through ADB. To retrieve names and icons, it runs a temporary helper on the device and attempts to remove it afterward. If the helper is unavailable, it falls back to system commands. Both apps open help links in an external browser.

---

## Developer guide

### Project layout

| Directory | Purpose |
| --- | --- |
| [app](app/) | Android client. Calls `LocaleManager.setApplicationLocales` through the target package’s context without loading its code. |
| [demo](demo/) | Test app with English and Chinese resources, no language menu, and no declared `localeConfig`. |
| [macosapp](macosapp/) | SwiftUI client. Uses ADB and `cmd locale` to read, set, and verify language preferences. |

### Build the Android app

Use JDK 21, Android SDK Platform 36, and the included Gradle Wrapper. Configure the SDK in Android Studio or set `ANDROID_HOME`. On Windows, use `.\gradlew.bat` in place of `./gradlew`.

```sh
./gradlew :app:assembleDebug :demo:assembleDebug lintDebug
```

- Main app output — `app/build/outputs/apk/debug/app-debug.apk`
- Demo output — `demo/build/outputs/apk/debug/demo-debug.apk`

For a signed build, install Build-Tools 36.0.0. Set `APP_LANGUAGE_KEY_DIR` to a private directory outside the repository containing `release.p12` (alias `applanguage`) and `store.pass`. Run [release-android.sh](release-android.sh) to produce `app/build/outputs/apk/release/app-release.apk`. Back up your signing key and keep credentials out of version control.

### Build the macOS app

On a Mac, install Xcode, JDK 21, and the Android SDK with Platform 36, Build-Tools 36.0.0, and Platform-Tools. From the repository root, run the following commands.

```sh
cd macosapp
swift test
./build.sh
```

The script produces `macosapp/build/应用语言.app` and a ZIP. It bundles ADB, the metadata helper, and a Mac icon generated from the Android vector. The default build uses an ad hoc signature and has no Apple notarization. See the [Mac build and integration test notes](macosapp/README.md) (Chinese).

### Test language switching

Install both debug APKs on an English-language device and grant permission to the main app as described above. Set Language Demo to Simplified Chinese and check that “Hello” changes to “你好”. Choose Follow system to restore “Hello”. Switch to Chinese again and uninstall the main app to check that the preference persists.

This workflow was verified on an Android API 37 emulator. Behavior may vary across Android versions and manufacturers.
