<img src="assets/hotkeydex.svg" width="64" alt="HotkeyDex" />

# HotkeyDex

轻量级、模块化的Windows AI工作流快捷键工具箱（AutoHotkey v2 + Python标准库，零第三方依赖、常驻内存约3 MB）。内置**4个独立功能模块**，可在托盘设置窗口按需启用或自由定制：

1. **Codex选单（默认`Alt + C`）**
   - 针对OpenAI Codex桌面端与Windows Terminal：只读查询`~/.codex/state_5.sqlite`中的活跃未归档对话，弹出仿Codex 14px浅色圆角浮窗；点选或回车直接输入`@对话名`，不触碰剪贴板。
2. **终端翻页（仅Windows Terminal生效）**
   - 保留Codex CLI TUI原生全屏分栏界面，支持`Alt + 滚轮`整页翻页、`Shift + 滚轮`自定义倍速滚动、鼠标前/后侧键翻页。
3. **英文标点（全局生效，中文输入法直出）**
   - 无需切换中英文输入法，按住修饰键（默认`Alt`，可在设置中改为`Ctrl`或`Win`）直接键入英文半角标点，不触碰剪贴板：
     - `修饰键 + . , ; ' /` → `.` `,` `;` `"` `?`
     - `修饰键 + Shift + . , ; ' /` → `>` `<` `:` `'` `/`
4. **链接分流（仅Antigravity生效，默认`Alt + 左键`）**
   - 鼠标指向Antigravity对话中的蓝色文件链接按`Alt + 左键`，自动提取路径并按扩展名分流打开：
     - 支持为PDF、Markdown、矢量图、位图、纯文本分别指定打开程序（留空则走Windows系统默认程序）；
     - 支持内置特殊值：`obsidian`（Obsidian仓库内直达笔记，库外自动回退系统默认程序）与`ms-photos`（Windows 11照片查看器）；
     - 可执行脚本与重型工程文件自动打开所在文件夹并高亮选中，避免误运行。

## 环境要求
- Windows 10 / 11
- [AutoHotkey v2](https://www.autohotkey.com/)（可通过`winget install AutoHotkey.AutoHotkey`安装）
- Python 3（标准库，需要能从 PATH 调用 `pythonw.exe`）
- 设置窗口使用系统自带的 Windows PowerShell 5.1 和 WPF，仅打开设置时启动。请将 `Settings.ps1`、`Settings.xaml` 与主脚本放在同一目录。若下载的文件带有网络来源标记，请先核对源码，再在文件属性中解除锁定。

## 快速使用
1. 双击`HotkeyDex.ahk`运行（右下角托盘出现深色底座的蓝色 ⌥ 键帽图标，请保留 `assets/hotkeydex.ico`，见[系列图标规范](docs/ICO_DESIGN_SYSTEM.md)）。
2. 双击或右键托盘图标 → **“打开设置...”**，在左侧切换模块，右上角独立启用或关闭。点击底部 **保存并生效** 写入 `config.ini` 并自动重载。取消或按 Esc 放弃修改。
3. 如需**开机自启**，双击运行`install_startup.bat`；取消自启双击`uninstall_startup.bat`。

## 设置窗口
- 快捷键可输入 `Alt + C`、`Ctrl + Shift + J`、`Alt + WheelUp` 等组合，也接受原有 AHK 写法（如 `!c`）。清空快捷键可禁用单项。
- 链接分流的扩展名用英文逗号分隔，长列表自动换行。向下滚动查看各类规则，点击 **浏览…** 选择程序。新配置的程序均留空，已有配置中的路径、`obsidian` 和 `ms-photos` 继续有效。
- **恢复通用默认** 会重置四个模块的选项和扩展名，保留打开程序。窗口内需保存才生效，托盘菜单确认后立即生效。
- **打开 config.ini** 可用记事本编辑。手动保存后请从托盘重新加载。若设置窗口打开期间文件被修改，窗口将拒绝覆盖外部更改。

## 隐私与开源安全
- 代码内置默认配置不含任何个人路径；所有个人路径与自定义设置仅保存在本地`config.ini`（已列入`.gitignore`）。
- 仅只读（`?mode=ro`）访问本地`~/.codex/state_5.sqlite`中的会话标题，不联网、不修改客户端安装包。

## License
MIT
