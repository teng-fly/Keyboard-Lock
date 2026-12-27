<p align="center">
  <img src="Docs/images/logo.png" width="96" alt="Keyboard Lock app icon">
</p>
<h1 align="center">Keyboard Lock · 键盘清洁锁</h1>
<p align="center">Click once to get ready to clean. Hold for two seconds to return to your desktop.</p>
<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>
<p align="center">
  <a href="https://github.com/teng-fly/Keyboard-Lock/releases/download/v1.0/Keyboard-Lock-1.0-macOS-Universal.zip"><strong>Download 1.0 for macOS</strong></a>
  · <a href="https://github.com/teng-fly/Keyboard-Lock/releases/tag/v1.0">Release notes</a>
</p>

Keyboard Lock is a small macOS menu bar app. Before you wipe your keyboard and screen, click the keyboard icon in the menu bar. Your screen goes black and the keyboard temporarily locks. When you finish cleaning, you can return straight to your desktop and pick up where you left off.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/images/settings-dark.png">
    <img src="Docs/images/settings.png" width="400" alt="Settings below the keyboard icon in the menu bar, with Auto Unlock set to 2 minutes">
  </picture>
</p>

## Download and install

Requires **macOS 13 or later**. The same download works on Apple silicon and Intel Macs. No compilation is needed.

1. [Download Keyboard Lock 1.0](https://github.com/teng-fly/Keyboard-Lock/releases/download/v1.0/Keyboard-Lock-1.0-macOS-Universal.zip) and double-click the ZIP file to extract it.
2. Drag `键盘清洁锁.app` to the Applications folder and open it from there.
3. Look for the keyboard icon with a sparkle in the menu bar at the top of your screen. The app has no Dock icon.

<details>
<summary>What if macOS says it can’t verify the developer when I first open the app?</summary>

This build uses an ad hoc signature and has not been notarized by Apple. First, check that you downloaded the app from this project’s GitHub Releases page. Read [Apple’s security guidance](https://support.apple.com/en-us/guide/mac-help/mh40616/mac) before deciding whether to allow the app to open in **System Settings → Privacy &amp; Security**. Stop the installation if macOS detects malware or reports that the file is damaged.

</details>

<details>
<summary>How do I verify the downloaded ZIP file?</summary>

If you saved the ZIP file in Downloads, open Terminal and run this command.

```sh
shasum -a 256 ~/Downloads/Keyboard-Lock-1.0-macOS-Universal.zip
```

The SHA-256 checksum should match the value below. If it differs, don’t install the app.

```text
01990ede4e5bd5330ed75421ea3c658376219a50ae75f7258290477da4bdf808
```

</details>

## Clean your keyboard

1. **Start cleaning.** Click the keyboard icon in the menu bar or choose **开始清洁** (Start Cleaning) in the settings panel.
2. **Check the time remaining.** While the screen is black, click your mouse or trackpad once to briefly show the countdown. It appears automatically for the final 5 seconds to remind you to stop wiping.
3. **Finish cleaning.** Hold down the left mouse button or press and hold the trackpad for **2 seconds**, until the progress ring fills. Releasing early cancels the unlock. You can also wait for the timer to run out and your desktop will return automatically.

<table>
  <tr>
    <td align="center"><img src="Docs/images/timer.png" width="340" alt="Time remaining on the black cleaning screen"><br>Click once to see the countdown</td>
    <td align="center"><img src="Docs/images/unlock.png" width="340" alt="The progress ring around the lock fills as you hold down the mouse button or trackpad"><br>Hold for two seconds to unlock early</td>
  </tr>
</table>

> **Only wipe while the black cleaning screen is visible.** The power button, Touch ID, some media keys, and system shortcuts may still work. Stop wiping immediately if your desktop or another window appears. Cleaning mode leaves your Mac unlocked. Use the macOS Lock Screen command when you step away.

## Settings

Right-click the keyboard icon in the menu bar or hold down Control and click it to open settings.

- **自动解锁 (Auto Unlock)** — Choose 30 seconds, 1 minute, 2 minutes, or 5 minutes. The default is 2 minutes. The app remembers your last choice.
- **登录时启动 (Open at Login)** — Select this option to show the keyboard icon in the menu bar each time you log in to your Mac.
- **退出 (Quit)** — Click **退出** to close the app. To uninstall, first turn off **登录时启动**, then quit the app and move it to the Trash.

## Privacy and permissions

Keyboard Lock requires no Accessibility or Input Monitoring permissions. During cleaning, it checks only the types of keyboard events sent to the cleaning window. It never reads the characters you type or records keystrokes. The app stops filtering events when cleaning ends or the window loses focus.

The app saves two preferences on your Mac. It remembers your timer choice and whether it has shown the initial settings panel. macOS manages Open at Login. The app makes no network requests, does not read or upload local logs, and collects no usage statistics.

<details>
<summary>Build from source and run tests</summary>

Keyboard Lock uses Swift, AppKit, and SwiftUI with no third-party dependencies. Install Xcode or the Xcode Command Line Tools with Swift 6 support, then run these commands from the project root.

```sh
./build.sh                 # Build the app for the current Mac’s architecture
./build.sh release         # Create a Universal ZIP in dist/ (requires Python 3)
./build.sh test            # Test the timer, keyboard filtering, and menu placement
./build.sh test preview    # Test panels, corners, mouse input, and multiple displays offscreen
```

See the source for the [keyboard filter](Sources/KeyboardFilter.swift), [cleaning session](Sources/CleaningSession.swift), and [settings panel](Sources/SettingsPanel.swift). The tests won’t lock your keyboard or turn your screen black.

</details>
