# OpenCar Android

OpenCar is an Android 10+ browser and video-player MVP built with Kotlin, Android WebView, and AndroidX Media3. The initial device target is the Redmi 8A Dual.

## Features

- WebView browser with search/address bar, back, forward, reload, home, multiple tabs, and desktop user-agent mode.
- YouTube embedded pages through the regular WebView player, HTML5 full-screen video, and an option to open the current page in Brave.
- Media3 playback for local video documents and direct network MP4/HLS URLs.
- Bookmarks, lightweight URL history, private tabs, and a small host-based ad filter.
- Android document picker for local media.

## Build and install

Open this directory in Android Studio with JDK 17 and Android SDK Platform 35 installed. Sync Gradle, then run the `app` configuration on Android 10 or newer. On a Redmi 8A Dual, enable developer options and USB debugging, connect the phone, and accept its authorization prompt. The debug APK path is `app/build/outputs/apk/debug/app-debug.apk`. Install it from Android Studio or run `adb install -r app/build/outputs/apk/debug/app-debug.apk`.

GitHub Actions runs unit tests and builds the debug APK, then uploads it as the `opencar-debug-apk` artifact for 14 days.

## Testing status

A local address resolver unit test is included. This workspace had no Java, Gradle, Android SDK, or ADB installed, and GitHub DNS was unavailable, so no local build, tests, device install, or APK production was completed. Check Actions for the first remote build result. See [TESTING.md](TESTING.md).

## Limitations and security

OpenCar does not extract YouTube streams, bypass DRM or subscriptions, use private Android APIs, request root, or inject into Android Auto. Downloads are not yet integrated with DownloadManager. Tabs are in-memory and lost on process death. The ad filter is a short host list, not comprehensive protection. Private tabs skip history and DOM storage, but WebView cookies are process-global, so this is not forensic privacy and can affect normal tabs. Redmi hardware and UI instrumentation tests have not run.
