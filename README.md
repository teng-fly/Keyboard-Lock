<p align="center">
  <img src="Docs/images/logo.png" width="96" alt="键盘清洁锁图标">
</p>
<h1 align="center">键盘清洁锁 · Keyboard Lock</h1>
<p align="center">点一下为清洁做准备，长按两秒回到桌面。</p>
<p align="center"><strong>简体中文</strong> · <a href="README.en.md">English</a></p>
<p align="center">
  <a href="https://github.com/teng-fly/Keyboard-Lock/releases/download/v1.1/Keyboard-Lock-1.1-macOS-Universal.zip"><strong>下载 macOS 版 1.1</strong></a>
  · <a href="https://github.com/teng-fly/Keyboard-Lock/releases/tag/v1.1">版本说明</a>
</p>

Keyboard Lock 是一款 macOS 菜单栏小工具。擦键盘和屏幕前，点一下菜单栏里的小键盘，屏幕就会变黑，键盘按键也会暂时锁定。清洁结束后，你可以直接回到原来的桌面，继续刚才的工作。

**1.1 更新**　新增对 F1–F12（含 F5）、音量、静音、屏幕亮度和媒体键的拦截，包括长按时的重复输入。首次使用需开启「辅助功能」。如果按键拦截中断，应用会结束清洁并恢复桌面。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/images/settings-dark.png">
    <img src="Docs/images/settings.png" width="400" alt="菜单栏小键盘下方的设置面板，自动解锁时间为 2 分钟">
  </picture>
</p>

## 下载安装

支持 **macOS 13 及以上版本**。Apple 芯片和 Intel Mac 使用同一个安装包，无需自行编译。

1. [下载键盘清洁锁 1.1](https://github.com/teng-fly/Keyboard-Lock/releases/download/v1.1/Keyboard-Lock-1.1-macOS-Universal.zip)，双击 ZIP 文件解压。
2. 将 `键盘清洁锁.app` 拖到「应用程序」文件夹，再从那里打开。升级时请先退出旧版，替换后再打开新版。
3. 在屏幕顶部的菜单栏找到带星光的小键盘，右键点图标，选择「设置辅助功能」。应用运行时不会在程序坞显示图标。
4. 在「系统设置」→「隐私与安全」→「辅助功能」中开启「键盘清洁锁」。如果应用仍提示需要授权，请退出后重新打开。

如果不想授予「辅助功能」权限，仍可[下载 1.0 版](https://github.com/teng-fly/Keyboard-Lock/releases/download/v1.0/Keyboard-Lock-1.0-macOS-Universal.zip)。此版本只过滤发给清洁窗口的按键，系统功能键仍可能生效。

<details>
<summary>首次打开时，macOS 提示无法验证开发者怎么办？</summary>

此版本使用临时签名，未经 Apple 公证。请先确认安装包来自本项目的 GitHub 发布页，再参考 [Apple 的安全说明](https://support.apple.com/zh-cn/guide/mac-help/mh40616/mac)，决定是否在「系统设置」→「隐私与安全」中允许打开。若系统提示检测到恶意软件或文件已损坏，请停止安装。

</details>

<details>
<summary>如何校验下载的 ZIP 文件？</summary>

如果 ZIP 文件保存在「下载」文件夹，打开「终端」并运行以下命令。

```sh
shasum -a 256 ~/Downloads/Keyboard-Lock-1.1-macOS-Universal.zip
```

输出的 SHA-256 应与下方一致。若不一致，请勿安装。

```text
1f346a6fe2fdb6e692eb3284d10473cd66a5a97c5ddaa10241e629e62c9a99ce
```

</details>

## 擦拭键盘

1. **开始清洁**　授权后，单击菜单栏的小键盘，或在设置面板中点「开始清洁」。普通按键、组合键和功能键的输入会被拦截。如果权限不足或按键过滤无法启动，屏幕会保持原样，请先不要擦拭。
2. **查看剩余时间**　黑屏状态下单击鼠标或触控板，倒计时会短暂出现。最后 5 秒会自动显示倒计时，提醒你停止擦拭。
3. **结束清洁**　按住鼠标左键或按下触控板，保持 **2 秒**，直到进度环走满。提前松开可取消解锁。也可以等倒计时结束，桌面会自动恢复。

<table>
  <tr>
    <td align="center"><img src="Docs/images/timer.png" width="340" alt="黑色画面上显示剩余清洁时间"><br>单击查看倒计时</td>
    <td align="center"><img src="Docs/images/unlock.png" width="340" alt="长按时，锁图标周围的进度环逐渐走满"><br>长按两秒提前解锁</td>
  </tr>
</table>

> **只在黑色清洁画面下擦拭。** 如果桌面或其他窗口出现，请立即停手。清洁模式不会锁定 Mac，离开电脑时请使用系统锁屏功能。

应用只能拦截 macOS 交给过滤器的按键事件。受键盘硬件、安全输入或系统保留功能影响，F5 上的听写功能、电源键、触控 ID 等仍可能响应。

## 设置

右键点菜单栏的小键盘，或按住 Control 键单击图标，即可打开设置。

- **自动解锁**　可选 30 秒、1 分钟、2 分钟或 5 分钟。默认 2 分钟，应用会记住上次的选择。
- **登录时启动**　勾选后，每次登录 Mac 时，菜单栏都会显示小键盘。
- **退出**　点「退出」即可关闭应用。如需卸载，请先取消勾选「登录时启动」，退出后将应用移到废纸篓。

## 隐私与权限

1.1 需要「辅助功能」权限，无需额外开启「输入监控」。清洁期间，应用通过 macOS 的 Quartz 事件过滤器在按键送达前拦截事件。它只判断事件类型和系统事件子类型，不读取输入的字符，不记录按键，也不控制其他应用。

清洁结束、窗口失去焦点或过滤器失效时，应用会移除过滤器。macOS 会保留授权，你可以随时在「系统设置」→「隐私与安全」→「辅助功能」中关闭「键盘清洁锁」。

清洁时长和首次启动提示状态保存在本机，登录启动由 macOS 管理。应用不主动联网，不读取或上传本机日志，也不收集使用统计。

<details>
<summary>从源码构建与测试</summary>

项目使用 Swift、AppKit 和 SwiftUI，无第三方依赖。安装支持 Swift 6 的 Xcode 或 Xcode Command Line Tools 后，在项目根目录运行以下命令。

```sh
./build.sh                 # 构建本机架构的应用
./build.sh release         # 在 dist/ 下生成通用 ZIP，需 Python 3
./build.sh test            # 测试计时、按键过滤和菜单定位
./build.sh test preview    # 离线模拟功能键和媒体键，离屏测试面板、圆角、鼠标操作和多屏遮罩
```

可查看[按键过滤](Sources/KeyboardFilter.swift)、[清洁流程](Sources/CleaningSession.swift)和[设置面板](Sources/SettingsPanel.swift)源码。测试不会实际锁定键盘或让屏幕变黑。

</details>
