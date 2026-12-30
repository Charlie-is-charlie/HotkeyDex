# <img src="./assets/hotkeydex.svg" width="44" align="absmiddle" alt=""> HotkeyDex

**模块化Windows AI工作流快捷键工具箱** · Modular Windows Hotkey Toolkit for **OpenAI Codex Desktop**, **Windows Terminal**, **Antigravity**, and **Bilingual Typing**

[![Release](https://img.shields.io/github/v/release/Charlie-is-charlie/HotkeyDex?color=2563EB&label=Release)](https://github.com/Charlie-is-charlie/HotkeyDex/releases)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%2F11%20x64-0078D6)](#快速上手)
[![Footprint](https://img.shields.io/badge/Footprint-~3%20MB%20RAM%20%7C%20Zero%20Pip%20Deps-16A34A)](#设计初衷)
[![License](https://img.shields.io/badge/License-MIT-64748B)](./LICENSE)

[中文文档](#中文) | [English](#english) | [下载最新版 Download v1.0.0](https://github.com/Charlie-is-charlie/HotkeyDex/releases/latest)

> 将**Codex活跃对话`@`快捷选单**、**Windows Terminal极速翻页**、**中文输入法直出英文标点**与**Antigravity蓝色文件链接按扩展名智能分流**整合在同一轻量托盘工具中；4个模块独立开关、原生WPF设置面板按需拉起、AutoHotkey v2后台静默常驻仅约**3 MB**私有内存。
>
> A modular Windows tray hotkey toolkit combining a **Codex active-thread `@` picker**, **Windows Terminal fast scrolling**, **direct English punctuation under Chinese IME**, and **extension-based smart link routing for Antigravity**. Built with AutoHotkey v2, Python stdlib, and on-demand WPF settings (~**3 MB** idle private RAM).

![HotkeyDex Preview](./assets/preview.svg)

---

## 中文

轻量级、模块化的Windows AI工作流快捷键工具箱，专为高频使用**OpenAI Codex桌面端**、**Windows Terminal（Codex CLI TUI）**、**Antigravity**及**中英混合排版**的桌面环境设计。

### 设计初衷

在Windows下日常并行使用Codex桌面端、终端CLI、Antigravity与中文文档写作时，常会遇到以下几类高频摩擦：

1. **Codex桌面端引用本地对话繁琐**：在输入框敲`@`时默认仅展示ChatGPT对话，引用本地Codex对话需要手打关键词检索，容易混入大量工作区文件。
2. **终端全屏TUI滚轮翻页偏慢**：保留Codex CLI TUI原生全屏分栏界面时，使用鼠标滚轮浏览长输出效率较低。
3. **中文段落夹杂英文标点频繁切换输入法**：在中文输入状态下输入`1.1`、版本号或英文标点（`.` `,` `;` `"` `?`）时，需要反复按`Shift`切英文再切回中文。
4. **Antigravity蓝色文件链接打开方式受限**：直接点击默认在内部标签页打开，改用外部程序需要层层展开右键二级菜单；且不同扩展名（PDF、Markdown、图片、脚本、重型工程文件）往往需要不同的打开策略。
5. **希望后台常驻足够轻量**：核心常驻进程基于AutoHotkey v2（私有内存约**3 MB**），会话查询使用Python标准库用完即退，WPF设置窗口仅在打开设置时按需启动。

HotkeyDex将上述4项能力拆分为完全独立的模块，按需勾选启用、互不干扰。

### 主要功能

![HotkeyDex Settings & Architecture](./assets/settings-and-specs.svg)

- **模块1 · Codex活跃对话快捷选单（默认`Alt + C`）**
  - 仅在Codex桌面端（`ChatGPT.exe` / `codex.exe`）与Windows Terminal中生效。
  - 以只读方式（`?mode=ro`）查询本地`~/.codex/state_5.sqlite`，自动过滤已归档会话与`Guardian review`子任务，与侧边栏活跃对话保持1:1一致。
  - 弹出仿Codex 14px浅色圆角浮窗，支持鼠标单击或方向键+回车选中，通过`SendText`直接输入`@对话名`，**全程不触碰剪贴板**（不触发剪贴板监听工具）。
- **模块2 · Windows Terminal快速翻页与侧键增强**
  - 仅在`WindowsTerminal.exe`激活时生效，不影响浏览器与办公软件。
  - 支持`Alt + 滚轮`整页翻页（`PageUp` / `PageDown`）、`Shift + 滚轮`自定义倍速滚动（默认5倍速）与鼠标前/后侧键单手翻页。
- **模块3 · 中文输入法下直出英文半角标点（全局生效）**
  - 使用底层虚拟键码绑定与Unicode直出，无需切换中英文输入法，不触碰剪贴板，且已配置`A_MenuMaskKey`避免松开`Alt`时误触发窗口菜单栏。
  - 默认按住`Alt`（可在设置中切换为`Ctrl`或`Win`）搭配右下角5个标点键即可直出英文半角符号，并附带5个`Shift`扩展符号。
- **模块4 · Antigravity蓝色文件链接按扩展名智能分流（默认`Alt + 左键`）**
  - 仅在`Antigravity.exe`窗口生效；自动提取链接路径（兼容`file:///`解码、中文路径与靠窗底菜单翻转），并通过`Local\CopyPop_Suppress`互斥锁与CopyPop协同静默，不触发剪贴板误弹。
  - 支持按扩展名分别指定打开程序（留空即走Windows系统默认程序）：
    - **内置`obsidian`模式**：自动检测目标`.md`是否位于已注册Obsidian仓库内——库内走`obsidian://open?path=...`直达笔记，库外自动回退系统默认程序，避免报错。
    - **内置`ms-photos`模式**：通过系统`ms-photos:`协议调用Windows 11照片查看器，不受应用商店版本号路径变更影响。
    - **打开所在文件夹分流**：可执行脚本（`.ahk` `.py` `.bat` `.ps1`等）与重型工程文件自动调用`explorer.exe /select`高亮定位文件，避免误运行或长时间冷启动。
- **现代化WPF模块化设置面板**
  - 双击或右键托盘蓝色`⌥`键帽图标 → **“打开设置...”**，左侧切换4个模块，右上角独立启停。
  - 支持人类可读热键输入（如`Alt + C`、`Ctrl + Shift + J`、`Alt + WheelUp`），同时兼容原生AHK写法（如`!c`）；留空快捷键可禁用单项。
  - 支持外部修改保护：窗口打开期间若`config.ini`被手动修改，保存时将拒绝覆盖外部更改。

### 默认快捷键一览

| 模块 | 生效范围 | 默认快捷键 | 功能说明 |
| --- | --- | --- | --- |
| Codex选单 | Codex桌面端 / Windows Terminal | `Alt + C` | 弹出最近活跃Codex对话选单（单击/回车引用，`Esc`或点空白关闭） |
| 终端翻页 | Windows Terminal | `Alt + 滚轮上 / 下` | `PageUp` / `PageDown`（整页翻页） |
| 终端翻页 | Windows Terminal | `Shift + 滚轮上 / 下` | 5倍速快速滚动（倍数可自定义） |
| 终端翻页 | Windows Terminal | 鼠标前 / 后侧键 | `PageUp` / `PageDown`（单手翻页） |
| 英文标点 | 全局（含中文输入法） | `Alt + .` / `,` / `;` / `'` / `/` | 直接输出英文半角`.` / `,` / `;` / `"` / `?` |
| 英文标点 | 全局（含中文输入法） | `Alt + Shift + .` / `,` / `;` / `'` / `/` | 直接输出英文半角`>` / `<` / `:` / `'` / `/` |
| 链接分流 | Antigravity | `Alt + 左键` | 按扩展名分流打开蓝色文件链接或定位所在文件夹 |

### 快速上手

#### 环境要求
- Windows 10 / 11 x64
- [AutoHotkey v2](https://www.autohotkey.com/)（可通过`winget install AutoHotkey.AutoHotkey`快速安装）
- Python 3（仅使用内置`sqlite3` / `os` / `sys`，需可从`PATH`调用`pythonw.exe`，无需安装任何pip包）
- Windows自带的PowerShell 5.1与WPF（仅打开设置窗口时按需启动）

#### 方式一：下载发布包直接运行（推荐）
1. 前往[Releases](https://github.com/Charlie-is-charlie/HotkeyDex/releases)下载最新压缩包并解压至任意目录（请保留同目录的`Settings.ps1`、`Settings.xaml`、`codex_list_threads.py`与`assets/hotkeydex.ico`，图标规范见[系列图标规范](docs/ICO_DESIGN_SYSTEM.md)）。
2. 若下载文件带有Windows网络来源标记（MOTW），请先核对源码并在文件属性中解除锁定。
3. 双击`HotkeyDex.ahk`运行，右下角托盘出现蓝色`⌥`键帽图标；双击图标即可打开设置面板定制快捷键与分流规则。
4. 如需**开机自启**，双击运行`install_startup.bat`；取消自启双击`uninstall_startup.bat`。

#### 方式二：从源码克隆运行
```powershell
git clone https://github.com/Charlie-is-charlie/HotkeyDex.git
cd HotkeyDex
.\install_startup.bat
```

### 隐私与安全说明
- 源码内置默认配置**不含任何个人路径或敏感信息**；所有自定义快捷键与本机软件路径仅保存在本地`config.ini`（已列入`.gitignore`）。
- 仅以只读方式（`?mode=ro`）读取本地`~/.codex/state_5.sqlite`中的对话标题与`%APPDATA%\obsidian\obsidian.json`中的仓库路径，**不联网、不上传数据、不修改任何第三方客户端安装包**。

---

## English

A lightweight, modular Windows tray hotkey toolkit built for daily workflows across **OpenAI Codex Desktop**, **Windows Terminal (Codex CLI TUI)**, **Antigravity**, and **bilingual Chinese/English typing**.

### Motivation

Working daily across Codex Desktop, terminal TUIs, Antigravity, and Chinese/English technical writing on Windows introduces four recurring friction points:

1. **Slow local thread mentions in Codex Desktop**: Typing `@` prioritizes ChatGPT conversations, requiring manual keyword search to locate local Codex threads among workspace files.
2. **Sluggish mouse scrolling in full-screen terminal TUIs**: Keeping the native full-screen Codex CLI TUI makes scrolling through long outputs with a standard mouse wheel tedious.
3. **Constant IME toggling for English punctuation**: Typing version numbers (`1.1`) or ASCII punctuation (`.` `,` `;` `"` `?`) inside Chinese sentences forces repetitive `Shift` toggles.
4. **Multi-step link opening in Antigravity**: Opening linked files with external apps requires navigating nested context menus, and different file types (PDF, Markdown, images, scripts, heavy engineering files) call for different handlers.
5. **Minimal background footprint**: The resident AutoHotkey v2 script uses only ~**3 MB** private RAM, Python stdlib runs strictly on-demand for SQLite reads, and the WPF settings window launches only when opened.

HotkeyDex organizes these four capabilities into independent, toggleable modules.

### Key Features

- **Module 1 · Codex Active-Thread Picker (Default `Alt + C`)**
  - Active only in Codex Desktop (`ChatGPT.exe` / `codex.exe`) and Windows Terminal.
  - Reads `~/.codex/state_5.sqlite` in read-only mode (`?mode=ro`), automatically filtering out archived sessions and `Guardian review` subagent entries to mirror the sidebar 1:1.
  - Displays a clean 14px light rounded popup; click or press Enter to insert `@ThreadName` via `SendText` **without touching the clipboard**.
- **Module 2 · Windows Terminal Fast Scroll & Side Buttons**
  - Scoped strictly to `WindowsTerminal.exe`.
  - Maps `Alt + Wheel` to `PageUp`/`PageDown`, `Shift + Wheel` to configurable multi-line fast scrolling (default 5x), and mouse `XButton1`/`XButton2` to single-hand paging.
- **Module 3 · Direct English Punctuation under Chinese IME (Global)**
  - Uses virtual-key hooks and Unicode `SendText` injection to bypass active Chinese IMEs without clipboard side effects, with `A_MenuMaskKey` enabled to prevent unintended menu-bar activation.
  - Hold the configurable modifier (default `Alt`; switchable to `Ctrl` or `Win`) with `. , ; ' /` for `. , ; " ?`, or add `Shift` for `> < : ' /`.
- **Module 4 · Extension-Based Link Routing for Antigravity (Default `Alt + Left Click`)**
  - Active only in `Antigravity.exe`; extracts local paths (supporting `file:///` URL decoding, Unicode paths, and bottom-edge menu flip detection) while signaling `Local\CopyPop_Suppress` so clipboard monitors stay quiet.
  - Routes files by extension to user-selected executables (leave blank for Windows default), with built-in handlers for `obsidian` (vault-aware URI with safe fallback for outside files), `ms-photos` (Windows 11 Photos URI), and Explorer reveal (`explorer.exe /select`) for scripts and heavy engineering files.
- **On-Demand WPF Settings Window**
  - Double-click or right-click the tray icon to open the 4-module settings UI with per-module switches, human-readable hotkey input (`Alt + C`, `Ctrl + Shift + J`, or native AHK syntax), file-picker buttons, and external-edit protection for `config.ini`.

### Default Hotkeys

| Module | Scope | Default Hotkey | Action |
| --- | --- | --- | --- |
| Codex Picker | Codex Desktop / Windows Terminal | `Alt + C` | Open active Codex thread picker (click/Enter to insert, `Esc` to dismiss) |
| Terminal Scroll | Windows Terminal | `Alt + WheelUp / Down` | `PageUp` / `PageDown` |
| Terminal Scroll | Windows Terminal | `Shift + WheelUp / Down` | 5x fast scroll (configurable) |
| Terminal Scroll | Windows Terminal | Mouse Side Buttons | `PageUp` / `PageDown` |
| English Punctuation | Global (works under Chinese IME) | `Alt + .` / `,` / `;` / `'` / `/` | Insert ASCII `.` / `,` / `;` / `"` / `?` |
| English Punctuation | Global (works under Chinese IME) | `Alt + Shift + .` / `,` / `;` / `'` / `/` | Insert ASCII `>` / `<` / `:` / `'` / `/` |
| Link Routing | Antigravity | `Alt + Left Click` | Route linked file by extension or reveal in Explorer |

### Quick Start

#### Requirements
- Windows 10 / 11 x64
- [AutoHotkey v2](https://www.autohotkey.com/) (`winget install AutoHotkey.AutoHotkey`)
- Python 3 (standard library only; `pythonw.exe` available on `PATH`, no pip packages required)
- Built-in Windows PowerShell 5.1 & WPF (used on-demand for the Settings UI)

#### Option 1: Download Release (Recommended)
1. Download the latest archive from [Releases](https://github.com/Charlie-is-charlie/HotkeyDex/releases) and extract all files into one folder (keep `Settings.ps1`, `Settings.xaml`, `codex_list_threads.py`, and `assets/hotkeydex.ico` alongside `HotkeyDex.ahk`; see [Icon Design System](docs/ICO_DESIGN_SYSTEM.md)).
2. Double-click `HotkeyDex.ahk` to run; double-click the blue `⌥` keycap tray icon anytime to configure modules, hotkeys, and app routing.
3. Run `install_startup.bat` to enable Windows startup, or `uninstall_startup.bat` to remove it.

#### Option 2: Run from Source
```powershell
git clone https://github.com/Charlie-is-charlie/HotkeyDex.git
cd HotkeyDex
.\install_startup.bat
```

### Privacy & Security
- Zero personal paths or credentials exist in the repository defaults; all custom settings live locally in `config.ini` (excluded via `.gitignore`).
- Only performs local read-only (`?mode=ro`) queries on `~/.codex/state_5.sqlite` and reads vault paths from `%APPDATA%\obsidian\obsidian.json`. Never connects to the network or modifies third-party client binaries.

---

## License

[MIT License](./LICENSE) © 2026 [Charlie](https://github.com/Charlie-is-charlie)
