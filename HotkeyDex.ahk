#Requires AutoHotkey v2.0
#SingleInstance Force
A_MenuMaskKey := "vkE8"

global gCodexGui := 0
global gSettingsPid := 0
global gCodexTargetHwnd := 0
global gCodexItems := []
global gConfigPath := A_ScriptDir "\config.ini"
global gCfg := Map()

InitConfig()
SetupTrayMenu()
RegisterAllHotkeys()

; ==============================================================================
; 配置加载 / 保存（内置默认值零个人路径，适合直接开源分发）
; ==============================================================================
GetDefaultConfig() {
    return Map(
        "EnableCodex",      "1",
        "EnableTerm",       "1",
        "EnablePunct",      "1",
        "EnableAgy",        "1",

        "CodexPicker",      "!c",
        "MaxThreads",       "15",
        "FontName",         "Microsoft YaHei UI",
        "FontSize",         "10.5",

        "TermPageUp",       "!WheelUp",
        "TermPageDown",     "!WheelDown",
        "TermFastUp",       "+WheelUp",
        "TermFastDown",     "+WheelDown",
        "TermSideUp",       "XButton2",
        "TermSideDown",     "XButton1",
        "FastScrollLines",  "5",

        "EngPunctMod",      "!",

        "AgyOpenLink",      "!LButton",
        "AgyMenuOffsetY",   "134",
        "PdfExts",          "pdf",
        "PdfApp",           "",
        "MdExts",           "md",
        "MdApp",            "",
        "VectorExts",       "svg,eps,emf,wmf,ai",
        "VectorApp",        "",
        "BitmapExts",       "png,jpg,jpeg,bmp,gif,webp,tif,tiff",
        "BitmapApp",        "",
        "TextExts",         "txt,ini,json,jsonl,yaml,yml,xml,log,bib,tex",
        "TextApp",          "",
        "RevealExts",       "ahk,bat,cmd,ps1,vbs,exe,msi,py,js,mjs,ts,sh"
    )
}

InitConfig() {
    global gCfg, gConfigPath
    defaults := GetDefaultConfig()
    if !FileExist(gConfigPath) {
        SaveConfig(defaults)
    }

    gCfg := ReadConfig()
}

ConfigSections() {
    static sections := Map(
        "Modules", ["EnableCodex", "EnableTerm", "EnablePunct", "EnableAgy"],
        "Hotkeys", ["CodexPicker", "TermPageUp", "TermPageDown", "TermFastUp", "TermFastDown", "TermSideUp", "TermSideDown", "AgyOpenLink", "EngPunctMod"],
        "Antigravity", ["AgyMenuOffsetY"],
        "Scroll", ["FastScrollLines", "MaxThreads"],
        "Appearance", ["FontName", "FontSize"],
        "FileRouting", ["PdfExts", "PdfApp", "MdExts", "MdApp", "VectorExts", "VectorApp", "BitmapExts", "BitmapApp", "TextExts", "TextApp", "RevealExts"]
    )
    return sections
}

IniField(key) {
    return key = "AgyMenuOffsetY" ? "MenuOffsetY" : key
}

ReadConfig() {
    cfg := GetDefaultConfig()
    for section, keys in ConfigSections() {
        for key in keys
            cfg[key] := IniRead(gConfigPath, section, IniField(key), cfg[key])
    }
    cfg["AgyMenuOffsetY"] := Max(60, Min(260, Integer(cfg["AgyMenuOffsetY"])))
    cfg["FastScrollLines"] := Max(1, Integer(cfg["FastScrollLines"]))
    cfg["MaxThreads"] := Max(3, Min(30, Integer(cfg["MaxThreads"])))
    return cfg
}

SaveConfig(cfg, dest := "") {
    if dest = ""
        dest := gConfigPath
    for section, keys in ConfigSections() {
        for key in keys {
            if cfg.Has(key)
                IniWrite(Trim(cfg[key]), dest, section, IniField(key))
        }
    }
}

; ==============================================================================
; 托盘菜单与 WPF 设置窗口
; ==============================================================================
SetupTrayMenu() {
    try TraySetIcon(A_ScriptDir "\assets\hotkeydex.ico", 1, true)
    A_IconTip := "HotkeyDex（双击或右键打开设置）"
    tray := A_TrayMenu
    tray.Delete()
    tray.Add("打开设置...", (*) => ShowSettingsGui())
    tray.Add("编辑配置文件 (config.ini)", (*) => Run('notepad.exe "' gConfigPath '"'))
    tray.Add("恢复通用默认设置", (*) => ResetDefaults())
    tray.Add()
    tray.Add("重新加载", (*) => Reload())
    tray.Add("退出", (*) => ExitApp())
    tray.Default := "打开设置..."
}

ResetDefaults() {
    if MsgBox("恢复所有模块的默认设置并重载？已配置的打开程序将保留。", "HotkeyDex", "YesNo Icon?") = "Yes" {
        cfg := GetDefaultConfig()
        for key in ConfigSections()["FileRouting"] {
            if RegExMatch(key, "App$")
                cfg.Delete(key)
        }
        CommitSettings(cfg)
    }
}

; Write a sibling copy first so a failed save leaves the original intact.
CommitSettings(cfg) {
    staging := gConfigPath "." DllCall("GetCurrentProcessId") ".tmp"
    try {
        FileCopy(gConfigPath, staging)
        try {
            SaveConfig(cfg, staging)
            FileMove(staging, gConfigPath, 1)
        } finally {
            if FileExist(staging)
                FileDelete(staging)
        }
        Reload()
    } catch as err {
        MsgBox(err.Message, "HotkeyDex 保存失败", "Iconx")
    }
}

CleanSettings(exchange, *) {
    if gSettingsPid && WinExist("HotkeyDex 设置 ahk_pid " gSettingsPid)
        try WinClose("HotkeyDex 设置 ahk_pid " gSettingsPid)
    try FileDelete(exchange)
}

ShowSettingsGui() {
    global gSettingsPid
    if gSettingsPid {
        if hwnd := WinExist("HotkeyDex 设置 ahk_pid " gSettingsPid) {
            WinRestore(hwnd)
            WinActivate(hwnd)
        }
        return
    }

    ; One UTF-8 line per setting. Split only the first two tabs on input.
    bufferPath := Buffer(520)
    if !DllCall("GetTempFileNameW", "Str", A_Temp, "Str", "hdx", "UInt", 0, "Ptr", bufferPath)
        throw OSError()
    exchange := StrGet(bufferPath)
    cleanup := CleanSettings.Bind(exchange)
    OnExit(cleanup)
    try {
        original := FileRead(gConfigPath, "RAW")
        defaults := GetDefaultConfig()
        data := ""
        for key, value in ReadConfig()
            data .= key "`t" defaults[key] "`t" value "`n"
        FileAppend(data, exchange, "UTF-8-RAW")
        shell := A_WinDir "\System32\WindowsPowerShell\v1.0\powershell.exe"
        code := RunWait('"' shell '" -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "'
            A_ScriptDir '\Settings.ps1" "' exchange '"', A_ScriptDir, "Hide", &gSettingsPid)
        if code = 0
            return
        result := FileRead(exchange, "UTF-8")
        if code != 42
            throw Error(result = data ? "请检查 Settings.ps1 和 Settings.xaml 是否可用。" : SubStr(result, 1, 500))
        current := FileRead(gConfigPath, "RAW")
        if current.Size != original.Size || DllCall("msvcrt\memcmp", "Ptr", current, "Ptr", original, "UPtr", original.Size, "Cdecl Int") != 0
            throw Error("config.ini 已在外部更改，请重新加载后再编辑。")
        pending := Map()
        for line in StrSplit(result, "`n", "`r") {
            if line = ""
                continue
            pair := StrSplit(line, "`t", , 2)
            if pair.Length != 2 || !defaults.Has(pair[1])
                throw Error("无效的设置字段")
            pending[pair[1]] := pair[2]
        }
    } catch as err {
        MsgBox(err.Message, "HotkeyDex 设置错误", "Iconx")
        return
    } finally {
        OnExit(cleanup, 0)
        gSettingsPid := 0
        try FileDelete(exchange)
    }
    CommitSettings(pending)
}

; ==============================================================================
; 动态热键绑定
; ==============================================================================
IsTerminalActive(*) {
    return WinActive("ahk_exe WindowsTerminal.exe")
}

IsCodexOrTermActive(*) {
    return WinActive("ahk_exe ChatGPT.exe") || WinActive("ahk_exe codex.exe") || WinActive("ahk_exe WindowsTerminal.exe")
}

IsAntigravityActive(*) {
    return WinActive("ahk_exe Antigravity.exe")
}

BindKey(keyStr, callback) {
    k := Trim(keyStr)
    if (k = "")
        return
    try {
        Hotkey(k, callback, "On")
    } catch as err {
        ToolTip("无效快捷键 [" k "]：" err.Message)
        SetTimer(() => ToolTip(), -3500)
    }
}

RegisterAllHotkeys() {
    global gCfg
    fastN := gCfg["FastScrollLines"]

    ; 模块 1：Windows Terminal 快捷翻页 / 加速滚轮
    if (gCfg["EnableTerm"] = "1") {
        HotIf(IsTerminalActive)
        BindKey(gCfg["TermPageUp"],   (*) => Send("{PgUp}"))
        BindKey(gCfg["TermPageDown"], (*) => Send("{PgDn}"))
        BindKey(gCfg["TermFastUp"],   (*) => Send("{WheelUp " fastN "}"))
        BindKey(gCfg["TermFastDown"], (*) => Send("{WheelDown " fastN "}"))
        BindKey(gCfg["TermSideUp"],   (*) => Send("{PgUp}"))
        BindKey(gCfg["TermSideDown"], (*) => Send("{PgDn}"))
    }

    ; 模块 2：Codex 最近活跃对话快捷选单
    if (gCfg["EnableCodex"] = "1") {
        HotIf(IsCodexOrTermActive)
        BindKey(gCfg["CodexPicker"],  (*) => ShowCodexThreadPopup())
    }

    ; 模块 3：Antigravity 蓝色文件链接按扩展名分流打开
    if (gCfg["EnableAgy"] = "1") {
        HotIf(IsAntigravityActive)
        BindKey(gCfg["AgyOpenLink"],  (*) => OpenAntigravityLinkWithDefaultApp())
    }

    ; 模块 4：全局中文输入法下修饰键直出英文半角标点
    HotIf()
    mod := Trim(gCfg["EngPunctMod"])
    if (gCfg["EnablePunct"] = "1" && mod != "") {
        BindKey(mod "vkBE", (*) => SendText("."))
        BindKey(mod "vkBC", (*) => SendText(","))
        BindKey(mod "vkBA", (*) => SendText(";"))
        BindKey(mod "vkDE", (*) => SendText('"'))
        BindKey(mod "vkBF", (*) => SendText("?"))

        if !InStr(mod, "+") {
            BindKey(mod "+vkBE", (*) => SendText(">"))
            BindKey(mod "+vkBC", (*) => SendText("<"))
            BindKey(mod "+vkBA", (*) => SendText(":"))
            BindKey(mod "+vkDE", (*) => SendText("'"))
            BindKey(mod "+vkBF", (*) => SendText("/"))
        }
    }
}

; 浮窗打开时的全局 Esc / 窗外点击自动关闭
#HotIf gCodexGui
Esc::CloseCodexGui()
~LButton::CheckClickOutside()
~RButton::CheckClickOutside()
#HotIf

; ==============================================================================
; Antigravity 蓝色文件链接 -> 按扩展名分流打开
; ==============================================================================
OpenAntigravityLinkWithDefaultApp() {
    global gCfg
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my, &winHwnd)

    KeyWait("Alt", "T0.6")
    KeyWait("LButton", "T0.6")

    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " winHwnd)
    winRight := wx + ww
    winBottom := wy + wh

    offsetY := gCfg["AgyMenuOffsetY"]
    menuHeight := offsetY + 24

    clickX := (mx + 220 <= winRight) ? (mx + 65) : (mx - 65)
    preferDown := (my + menuHeight + 90 <= winBottom)
    primaryY := preferDown ? (my + offsetY) : (my - 20)
    fallbackY := preferDown ? (my - 20) : (my + offsetY)

    ; 通知 CopyPop 临时静默，避免备份/复制路径/还原剪贴板触发误弹
    hCopyPopMute := DllCall("kernel32\CreateMutexW", "Ptr", 0, "Int", 0, "Str", "Local\CopyPop_Suppress", "Ptr")
    savedClip := ClipboardAll()
    gotPath := ""
    rawClip := ""
    usedY := primaryY
    try {
        A_Clipboard := ""

        Click("Right", mx, my)
        Sleep(150)
        Click("Left", clickX, primaryY)
        MouseMove(mx, my, 0)

        if ClipWait(0.45) {
            rawClip := A_Clipboard
            gotPath := NormalizeLocalPath(rawClip)
        }

        if (gotPath = "" || !FileExist(gotPath)) {
            Send("{Esc}")
            Sleep(60)
            A_Clipboard := ""
            usedY := fallbackY
            Click("Right", mx, my)
            Sleep(150)
            Click("Left", clickX, fallbackY)
            MouseMove(mx, my, 0)
            if ClipWait(0.45) {
                rawClip := A_Clipboard
                gotPath := NormalizeLocalPath(rawClip)
            }
        }

        Sleep(30)
        A_Clipboard := savedClip
        Sleep(150)
    } finally {
        if (hCopyPopMute)
            DllCall("kernel32\CloseHandle", "Ptr", hCopyPopMute)
    }

    if (gotPath != "" && FileExist(gotPath)) {
        OpenPathByExtensionRule(gotPath)
    } else {
        Send("{Esc}")
        ToolTip("未获取到有效文件路径（请确认鼠标指在蓝色文件链接上）")
        SetTimer(() => ToolTip(), -1800)
    }
}

OpenPathByExtensionRule(targetPath) {
    global gCfg
    try {
        if InStr(FileExist(targetPath), "D") {
            Run('"' targetPath '"')
            return
        }

        SplitPath(targetPath, , , &ext)
        ext := StrLower(Trim(ext))

        if ExtInList(ext, gCfg["RevealExts"]) {
            Run('explorer.exe /select,"' targetPath '"')
            return
        }

        if ExtInList(ext, gCfg["PdfExts"]) {
            LaunchWithConfiguredApp(gCfg["PdfApp"], targetPath)
            return
        }

        if ExtInList(ext, gCfg["MdExts"]) {
            app := Trim(gCfg["MdApp"])
            if (StrLower(app) = "obsidian") {
                if IsPathInObsidianVault(targetPath) {
                    Run("obsidian://open?path=" UrlEncodeUtf8(targetPath))
                } else {
                    Run('"' targetPath '"')
                }
            } else {
                LaunchWithConfiguredApp(app, targetPath)
            }
            return
        }

        if ExtInList(ext, gCfg["VectorExts"]) {
            LaunchWithConfiguredApp(gCfg["VectorApp"], targetPath)
            return
        }

        if ExtInList(ext, gCfg["BitmapExts"]) {
            app := Trim(gCfg["BitmapApp"])
            if (StrLower(app) = "ms-photos") {
                Run("ms-photos:viewer?fileName=" UrlEncodeUtf8(targetPath))
            } else {
                LaunchWithConfiguredApp(app, targetPath)
            }
            return
        }

        if ExtInList(ext, gCfg["TextExts"]) {
            LaunchWithConfiguredApp(gCfg["TextApp"], targetPath)
            return
        }

        Run('"' targetPath '"')
    } catch as err {
        ToolTip("打开文件失败：" err.Message)
        SetTimer(() => ToolTip(), -2500)
    }
}

LaunchWithConfiguredApp(appPath, targetPath) {
    app := Trim(appPath)
    if (app != "" && FileExist(app)) {
        Run('"' app '" "' targetPath '"')
    } else {
        Run('"' targetPath '"')
    }
}

ExtInList(ext, csvList) {
    if (ext = "" || Trim(csvList) = "")
        return false
    for item in StrSplit(csvList, ",") {
        clean := StrLower(LTrim(Trim(item), "."))
        if (clean != "" && clean = ext)
            return true
    }
    return false
}

IsPathInObsidianVault(filePath) {
    obsCfg := EnvGet("APPDATA") "\obsidian\obsidian.json"
    if !FileExist(obsCfg)
        return false
    try {
        txt := FileRead(obsCfg, "UTF-8")
        normTarget := StrLower(StrReplace(filePath, "/", "\"))
        pos := 1
        while RegExMatch(txt, '"path"\s*:\s*"((?:\\.|[^"\\])*)"', &m, pos) {
            pos := m.Pos + m.Len
            vault := StrReplace(m[1], "\\", "\")
            vault := StrReplace(vault, "\/", "\")
            vault := StrLower(RTrim(vault, "\"))
            if (vault != "" && SubStr(normTarget, 1, StrLen(vault) + 1) = vault "\")
                return true
        }
    }
    return false
}

NormalizeLocalPath(rawText) {
    p := Trim(rawText, " `t`r`n`"''")
    if (p = "")
        return ""

    if RegExMatch(p, "i)^file:///(.+)$", &m) {
        p := UrlDecodeUtf8(m[1])
    }

    p := RegExReplace(p, "#L\d+(?:-L?\d+)?$")
    p := RegExReplace(p, ":\d+(?::\d+)?$")
    p := StrReplace(p, "/", "\")

    if RegExMatch(p, "^([a-z]):\\", &drv) {
        p := StrUpper(drv[1]) SubStr(p, 2)
    }

    return Trim(p)
}

UrlDecodeUtf8(str) {
    if !InStr(str, "%")
        return str
    buf := Buffer(StrLen(str) * 4 + 4, 0)
    outIdx := 0
    i := 1
    len := StrLen(str)
    while (i <= len) {
        ch := SubStr(str, i, 1)
        if (ch = "%" && i + 2 <= len && RegExMatch(SubStr(str, i + 1, 2), "i)^[0-9a-f]{2}$")) {
            NumPut("UChar", Integer("0x" SubStr(str, i + 1, 2)), buf, outIdx)
            outIdx += 1
            i += 3
        } else {
            bytes := StrPut(ch, "UTF-8") - 1
            StrPut(ch, buf.Ptr + outIdx, bytes, "UTF-8")
            outIdx += bytes
            i += 1
        }
    }
    return StrGet(buf, outIdx, "UTF-8")
}

UrlEncodeUtf8(str) {
    bytes := StrPut(str, "UTF-8") - 1
    buf := Buffer(bytes, 0)
    StrPut(str, buf, bytes, "UTF-8")
    out := ""
    loop bytes {
        b := NumGet(buf, A_Index - 1, "UChar")
        if ((b >= 0x30 && b <= 0x39) || (b >= 0x41 && b <= 0x5A) || (b >= 0x61 && b <= 0x7A)
            || b = 0x2D || b = 0x2E || b = 0x5F || b = 0x7E) {
            out .= Chr(b)
        } else {
            out .= Format("%{:02X}", b)
        }
    }
    return out
}

; ==============================================================================
; Codex 最近活跃对话快捷选单
; ==============================================================================
ShowCodexThreadPopup() {
    global gCodexGui, gCodexTargetHwnd, gCodexItems, gCfg

    CloseCodexGui()
    gCodexTargetHwnd := WinExist("A")

    tmpOut := A_Temp "\codex_threads_list.txt"
    try FileDelete(tmpOut)
    helper := A_ScriptDir "\codex_list_threads.py"
    if !FileExist(helper) {
        ToolTip("未找到辅助脚本：" helper)
        SetTimer(() => ToolTip(), -2500)
        return
    }
    RunWait('pythonw.exe "' helper '" "' tmpOut '" ' gCfg["MaxThreads"], , "Hide")

    gCodexItems := []
    if FileExist(tmpOut) {
        content := FileRead(tmpOut, "UTF-8")
        for rawLine in StrSplit(content, "`n", "`r") {
            line := Trim(rawLine)
            if (line != "")
                gCodexItems.Push(line)
        }
    }

    if (gCodexItems.Length = 0) {
        ToolTip("暂无可选的 Codex 活跃对话记录")
        SetTimer(() => ToolTip(), -2000)
        return
    }

    g := Gui("-Caption +Border +ToolWindow +AlwaysOnTop")
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)
    MonitorGetWorkArea(, &ml, &mt, &mr, &mb)
    loop MonitorGetCount() {
        MonitorGet(A_Index, &left, &top, &right, &bottom)
        if mx >= left && mx < right && my >= top && my < bottom {
            MonitorGetWorkArea(A_Index, &ml, &mt, &mr, &mb)
            break
        }
    }
    scale := A_ScreenDPI / 96
    width := Min(440, Floor((mr - ml - 32) / scale) - 32)
    g.BackColor := "F5F7FA"
    g.MarginX := 14
    g.MarginY := 12
    g.SetFont("s11 Bold c205AC7", "Microsoft YaHei UI")
    g.AddText("xm ym w" width, "Codex   /   活跃对话    " gCodexItems.Length)
    size := IsNumber(gCfg["FontSize"]) ? Max(6, Min(36, Float(gCfg["FontSize"]))) : 10.5
    g.SetFont("s" size " Norm c17243B", gCfg["FontName"])
    rows := Min(gCodexItems.Length, 14, Max(1, Floor(((mb - mt) / scale - 112) / (size * 2.4 + 6))))
    lv := g.AddListView("xm y+12 w" width " r" rows " -Hdr -Multi -E0x200 BackgroundFFFFFF", ["对话"])
    for item in gCodexItems
        lv.Add("", "  " item)
    lv.ModifyCol(1, width - 24)
    g.SetFont("s9 Norm c52657E", "Microsoft YaHei UI")
    g.AddText("xm y+10 w" width, "↑ ↓  选择      单击或 Enter  引用      Esc  关闭")
    lv.Modify(1, "Select Focus")

    lv.OnEvent("Click", (ctrl, row) => row > 0 ? SubmitCodexPick(row) : 0)

    btnOk := g.AddButton("x0 y0 w0 h0 Default", "OK")
    btnOk.OnEvent("Click", (*) => SubmitCodexPick(lv.GetNext(0, "F") ? lv.GetNext(0, "F") : 1))

    g.OnEvent("Escape", (*) => CloseCodexGui())
    g.OnEvent("Close", (*) => CloseCodexGui())

    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "Int", 33, "Int*", 2, "Int", 4)

    g.Show("Hide")
    g.GetPos(, , &gw, &gh)
    px := Max(ml + 8, Min(mx, mr - gw - 8))
    py := Max(mt + 8, Min(my, mb - gh - 8))

    gCodexGui := g
    OnMessage(0x0006, OnCodexGuiActivate)
    g.Show("x" px " y" py)
    try WinActivate("ahk_id " g.Hwnd)
    lv.Focus()
}

CheckClickOutside() {
    global gCodexGui
    if (!gCodexGui)
        return
    MouseGetPos(, , &winHwnd)
    if (winHwnd != gCodexGui.Hwnd)
        CloseCodexGui()
}

OnCodexGuiActivate(wParam, lParam, msg, hwnd) {
    global gCodexGui
    if (gCodexGui && hwnd = gCodexGui.Hwnd && (wParam & 0xFFFF) = 0) {
        SetTimer(CloseCodexGui, -10)
    }
}

CloseCodexGui() {
    global gCodexGui
    OnMessage(0x0006, OnCodexGuiActivate, 0)
    if (gCodexGui) {
        try gCodexGui.Destroy()
        gCodexGui := 0
    }
}

SubmitCodexPick(row) {
    global gCodexItems, gCodexTargetHwnd
    if (row < 1 || row > gCodexItems.Length)
        return
    name := gCodexItems[row]
    target := gCodexTargetHwnd
    CloseCodexGui()
    if (target && WinExist("ahk_id " target)) {
        WinActivate("ahk_id " target)
        WinWaitActive("ahk_id " target, , 1)
    }
    Sleep(80)
    SendText("@")
    Sleep(150)
    SendText(name)
}
