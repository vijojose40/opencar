# OpenCar iOS

Native iPhone companion for OpenCar, written in SwiftUI with WKWebView and AVKit. This branch keeps the Android app and adds the iOS project under this directory.

## Build

Requires macOS with Xcode 16 or newer and XcodeGen. Generate the project, then open it in Xcode:

```sh
brew install xcodegen
cd ios
xcodegen generate
open OpenCar.xcodeproj
```

For a command-line simulator build:

```sh
xcodebuild -project OpenCar.xcodeproj -scheme OpenCar -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions builds and tests the simulator app. It does not sign or distribute an iPhone-installable IPA. Installing on a physical iPhone requires a Mac, Xcode signing, and an Apple developer team/provisioning profile.

## MVP scope

The app includes WebKit browsing, Google search/address entry, back/forward/reload/home, in-memory tabs, desktop mode, bookmarks, history, a private data-store option, basic content blocking, YouTube playback through the normal web player, Brave handoff when installed, and AVKit playback for direct MP4/HLS URLs or local video files.

iOS uses WebKit for browser content. Brave is optional and opens through its URL scheme. OpenCar does not extract media streams, bypass DRM/subscriptions, use private APIs, or modify device security.
