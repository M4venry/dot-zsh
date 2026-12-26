<div align="center">بسم الله الرحمن الرحيم</div>
<div align="left">

# Archive

Apps and toolchains I uninstalled to free disk space, not because I stopped wanting them. Reinstall from here when there's room or a need.

## Apps

### Productivity

- [Anytype](https://anytype.io)
- [Proton Mail](https://proton.me/mail)
- [Kdenlive](https://kdenlive.org/) — `brew install --cask kdenlive`
- [GIMP](https://www.gimp.org/) — `brew install --cask gimp`
- [Inkscape](https://inkscape.org/) — `brew install --cask inkscape`
- [ImageOptim](https://imageoptim.com/mac) — `brew install --cask imageoptim`
- [Pika](https://superhighfi.com/pika) — `brew install --cask pika`
- [PDFsam Basic](https://pdfsam.org/) — `brew install --cask pdfsam-basic`
- [LocalSend](https://localsend.org/) — `brew install --cask localsend`
- [ClipRelay](https://cliprelay.org)

### Development

- [Polypane](https://polypane.app/) — `brew install --cask polypane`
- [Google Chrome](https://www.google.com/chrome/) — `brew install --cask google-chrome`

### Raycast Extensions

- Arabic Helpers (Raycast Store)
- App Cleaner (Raycast Store)

## Design detector

Impeccable's engine was removed on 2026-12-04, together with `~/.impeccable` and the `IMPECCABLE_NO_TELEMETRY=1` export in `.zsh_env`. A repository that still vendors its launcher (`.agents/skills/impeccable/scripts/impeccable`) downloads the pinned release again on the next run and reports telemetry unless that shell exports `IMPECCABLE_NO_TELEMETRY=1` or runs `impeccable telemetry off`.

## Mobile toolchain

The full mobile toolchain was removed on 2026-10-08, with `scrcpy` + `adb` kept for phone mirroring until they too were removed on 2026-12-04. NativePHP and the Rust/Tauri mobile targets need the relevant pieces back before mobile work resumes.

Two inactive Homebrew packages remain on this machine: `openjdk@17` and `android-commandlinetools`. Java is not configured in the shell and `~/Library/Android/sdk` does not exist. They are deliberately left out of the Brewfile while mobile work is archived.

- [Android Studio](https://developer.android.com/studio) (`brew install --cask android-studio`) with its [AVD Manager](https://developer.android.com/studio/run/managing-avds): owns the Android SDK/NDK install and license acceptance under `~/Library/Android/sdk`.
- [Xcode](https://apps.apple.com/app/xcode/id497799835) and its [Simulator](https://developer.apple.com/documentation/xcode/device-hub).
- [`CocoaPods`](https://cocoapods.org) (`brew install cocoapods`): NativePHP iOS dependency management.
- [`Watchman`](https://facebook.github.io/watchman) (`brew install watchman`): mobile hot reload.
- A JDK: Harnesser pins Temurin 21 in its own `.mise.toml`, so a global one is only a fallback. The inactive local `openjdk@17` can be reused, or install it with `brew install openjdk@17`.
- [`scrcpy`](https://github.com/Genymobile/scrcpy) (`brew install scrcpy`) + `android-platform-tools` (`brew install --cask android-platform-tools`): phone mirroring over USB or Wi-Fi. `adb`'s pairing keys live in `~/.android` and are regenerated on demand.

`.zsh_env` lines to restore. Java goes **before** `mise activate`, or it clobbers the `JAVA_HOME` mise exports (Gradle reads `JAVA_HOME` directly), and is **appended** to `PATH`, or Homebrew's JDK shadows a project's mise-pinned one:

```bash
export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
export PATH="$PATH:$JAVA_HOME/bin"

export ANDROID_HOME="$HOME/Library/Android/sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME" # Gradle/AGP and Harnesser's doctor read this, not just ANDROID_HOME
export PATH="$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools"
```

Rust/Tauri Android targets need **NDK 28+**.

> [!WARNING]
> The Homebrew `android-commandlinetools` cask (`sdkmanager`) has its **own** SDK root at `/opt/homebrew/share/android-commandlinetools`. Installing the NDK from the CLI without `--sdk_root` lands it there, where **Android Studio, Gradle, and Harnesser's `doctor` will not see it** (they scan `$ANDROID_HOME/ndk`).

```bash
yes | sdkmanager --sdk_root="$ANDROID_HOME" --licenses
yes | sdkmanager --sdk_root="$ANDROID_HOME" "ndk;28.2.13676358"
```

Or in Android Studio: **Tools → SDK Manager → SDK Tools → Show Package Details → NDK (Side by side) 28.x**. Verify with `ls "$ANDROID_HOME/ndk"`.

After installing or updating Xcode, make its full developer toolchain active so `xcrun` can find Simulator utilities:

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
```

</div>

<br>
<div align="center">والحمد لله رب العالمين</div>
