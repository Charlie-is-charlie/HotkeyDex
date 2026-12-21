# Windows PowerShell 5.1 / WPF. The AHK process owns config.ini and reloads on commit.
param([Parameter(Mandatory)][string]$Exchange)
$ErrorActionPreference = 'Stop'
trap {
    [IO.File]::WriteAllText($Exchange, "$_ $($_.InvocationInfo.PositionMessage)")
    exit 1
}
Add-Type -AssemblyName PresentationFramework
$window = [Windows.Markup.XamlReader]::Load([Xml.XmlReader]::Create("$PSScriptRoot\Settings.xaml"))
$iconPath = Join-Path $PSScriptRoot 'assets\hotkeydex.ico'
if ([IO.File]::Exists($iconPath)) {
    try {
        $stream = [IO.MemoryStream]::new([IO.File]::ReadAllBytes($iconPath))
        try {
            $icons = [Windows.Media.Imaging.IconBitmapDecoder]::new($stream, 'PreservePixelFormat', 'OnLoad')
            $window.Icon = $icons.Frames[0]
            $window.FindName('BrandIcon').Source = $icons.Frames | Where-Object PixelWidth -ge 32 | Sort-Object PixelWidth | Select-Object -First 1
        } finally { $stream.Dispose() }
    } catch { Write-Warning $_ }
}
$area = [Windows.SystemParameters]::WorkArea
$window.Width = [Math]::Min($window.Width, $area.Width)
$window.Height = [Math]::Min($window.Height, $area.Height)
$fields = @{}
$defaults = @{}
$values = @{}
$pages = @()
$keys = @()
foreach ($line in [IO.File]::ReadAllLines($Exchange)) {
    $name, $default, $value = $line -split "\t", 3
    $defaults[$name] = $default
    $values[$name] = $value
}

function New-Label($text, $size=14, $color='#17243B') {
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = $text
    $label.FontSize = $size
    $label.Foreground = $color
    $label.TextWrapping = 'Wrap'
    $label.VerticalAlignment = 'Center'
    return $label
}

function Select-Page($index) {
    foreach ($p in $pages) {
        $active = $p.Button.Tag -eq $index
        $p.Button.Background = if ($active) {'#DFEBFF'} else {'Transparent'}
        $p.Button.Foreground = if ($active) {'#1857C5'} else {'#43536B'}
    }
    $current = $pages[$index]
    $window.FindName('Heading').Text = $current.Title
    $window.FindName('Switch').Content = $current.Toggle
    $window.FindName('Page').Content = $current.Body
    $window.FindName('Scroll').ScrollToTop()
}

function New-Page($title, $icon, $key, $description) {
    $button = [Windows.Controls.Button]::new()
    $button.Tag = $pages.Count
    $button.HorizontalContentAlignment = 'Left'
    $button.Padding = '13,12'
    $button.Margin = '0,0,0,5'
    $button.BorderBrush = 'Transparent'
    $caption = [Windows.Controls.StackPanel]::new()
    $caption.Orientation = 'Horizontal'
    $glyph = [Windows.Controls.TextBlock]::new()
    $glyph.FontFamily = 'Segoe MDL2 Assets'
    $glyph.Text = [char]$icon
    $glyph.FontSize = 17
    $glyph.VerticalAlignment = 'Center'
    $glyph.Margin = '0,0,12,0'
    [void]$caption.Children.Add($glyph)
    $text = [Windows.Controls.TextBlock]::new()
    $text.Text = $title
    [void]$caption.Children.Add($text)
    $button.Content = $caption
    $button.Add_Click({ Select-Page $this.Tag })
    [void]$window.FindName('Nav').Children.Add($button)
    $toggle = [Windows.Controls.CheckBox]::new()
    [Windows.Automation.AutomationProperties]::SetName($toggle, "启用$title")
    $fields[$key] = $toggle
    $script:body = [Windows.Controls.StackPanel]::new()
    [void]$body.Children.Add((New-Label $description 13 '#586A84'))
    $script:pages += @{Title=$title; Button=$button; Toggle=$toggle; Body=$body}
}

function New-Card($title, $hint='') {
    $border = [Windows.Controls.Border]::new()
    $border.Background = 'White'
    $border.BorderBrush = '#E1E7EF'
    $border.BorderThickness = '1'
    $border.CornerRadius = '11'
    $border.Margin = '0,16,0,0'
    $border.Padding = '18,15,18,18'
    $script:card = [Windows.Controls.StackPanel]::new()
    $border.Child = $card
    $header = New-Label $title 16
    $header.FontWeight = 'SemiBold'
    [void]$card.Children.Add($header)
    if ($hint) {
        $note = New-Label $hint 13 '#5D6F88'
        $note.Margin = '0,5,0,0'
        [void]$card.Children.Add($note)
    }
    [void]$body.Children.Add($border)
}

$mods = [ordered]@{'!'='Alt'; '^'='Ctrl'; '+'='Shift'; '#'='Win'}
function Format-Key($raw) {
    if ($raw -notmatch '^([!^+#]*)(\w+)$') { return $raw }
    $prefix, $base = $Matches[1], $Matches[2]
    if ($base.Length -eq 1) { $base = $base.ToUpperInvariant() }
    return (($prefix.ToCharArray() | ForEach-Object { $mods[[string]$_] + ' + ' }) -join '') + $base
}
function Convert-Key($text) {
    $prefix = ''
    while ($text -match '^(Alt|Ctrl|Shift|Win)\s*\+\s*(.+)$') {
        foreach ($symbol in $mods.Keys) { if ($mods[$symbol] -eq $Matches[1]) { $prefix += $symbol } }
        $text = $Matches[2]
    }
    if ($text -cmatch '^[A-Z]$') { $text = $text.ToLowerInvariant() }
    return $prefix + $text
}

function Add-Field($key, $title, $kind='text') {
    $row = [Windows.Controls.DockPanel]::new()
    $row.Margin = '0,12,0,0'
    $label = New-Label $title 14 '#41516B'
    $label.Width = 128
    [void]$row.Children.Add($label)
    if ($kind -eq 'mod') {
        $inputBox = [Windows.Controls.ComboBox]::new()
        $inputBox.Padding = '9,6'
        foreach ($item in 'Alt','Ctrl','Win') { [void]$inputBox.Items.Add($item) }
    } else {
        $inputBox = [Windows.Controls.TextBox]::new()
        if ($kind -eq 'key') { $script:keys += $key }
        if ($kind -in 'app','ext') {
            $inputBox.TextWrapping = 'Wrap'
            $label.Width = 76
        }
        if ($kind -eq 'app') {
            $browse = [Windows.Controls.Button]::new()
            $browse.Content = '浏览…'
            $browse.Margin = '8,0,0,0'
            $browse.VerticalAlignment = 'Center'
            $browse.Tag = $inputBox
            $browse.Add_Click({
                $dialog = [Microsoft.Win32.OpenFileDialog]::new()
                $dialog.Filter = '可执行程序 (*.exe)|*.exe'
                if ($dialog.ShowDialog($window)) { $this.Tag.Text = $dialog.FileName }
            })
            [Windows.Controls.DockPanel]::SetDock($browse,'Right')
            [void]$row.Children.Add($browse)
        }
    }
    [Windows.Automation.AutomationProperties]::SetName($inputBox, $title)
    $fields[$key] = $inputBox
    [void]$row.Children.Add($inputBox)
    [void]$card.Children.Add($row)
}

$keyHint = '可输入 Alt + C 或 !c，支持 Ctrl、Shift、Win 组合。留空禁用该快捷键。'
New-Page 'Codex 选单' 0xE8F2 EnableCodex '在 Codex 桌面端或 Windows Terminal 中选择未归档的活跃对话，插入 @对话名。'
New-Card '调用选单' $keyHint
Add-Field CodexPicker '弹出快捷键' key
Add-Field MaxThreads '对话数（3–30）'
New-Card '浮窗外观' '字号以磅为单位，可使用小数，例如 10.5。'
Add-Field FontName '字体名称'
Add-Field FontSize '字号（pt）'

New-Page '终端翻页' 0xE756 EnableTerm '仅在 Windows Terminal 中生效。WheelUp / WheelDown 表示向上 / 向下滚动。'
New-Card '整页翻动' $keyHint
Add-Field TermPageUp '向上翻页' key
Add-Field TermPageDown '向下翻页' key
New-Card '加速滚动'
Add-Field TermFastUp '向上滚动' key
Add-Field TermFastDown '向下滚动' key
Add-Field FastScrollLines '滚动倍数'
New-Card '鼠标侧键' 'XButton1 和 XButton2 分别对应鼠标的两个侧键。'
Add-Field TermSideUp '向上翻页' key
Add-Field TermSideDown '向下翻页' key

New-Page '英文标点' 0xE765 EnablePunct '全局生效。保持中文输入法，按住修饰键即可输入半角标点，无需剪贴板。'
New-Card '触发方式'
Add-Field EngPunctMod '修饰键' mod
New-Card '键位对照' '按住修饰键和第一行对应的按键，再加按 Shift 可输入扩展符号。'
foreach ($line in @("按键|.|,|;|'|/", '直接输出|.|,|;|"|?', "加按 Shift|>|<|:|'|/")) {
    $grid = [Windows.Controls.Primitives.UniformGrid]::new()
    $grid.Rows = 1
    $grid.Margin = '0,16,0,0'
    foreach ($part in $line.Split('|')) {
        $cell = if ($part.Length -eq 1) { New-Label $part 19 '#2158C5' } else { New-Label $part 13 }
        $cell.TextAlignment = 'Center'
        [void]$grid.Children.Add($cell)
    }
    [void]$card.Children.Add($grid)
}

New-Page '链接分流' 0xE71B EnableAgy '仅在 Antigravity 中生效。扩展名用英文逗号分隔，程序留空时使用系统默认。'
New-Card '复制链接路径' '例如 Alt + LButton（左键）。若未点中“复制路径”，可调整菜单偏移。'
Add-Field AgyOpenLink '触发快捷键' key
Add-Field AgyMenuOffsetY '纵向偏移（px）'
New-Card '打开所在文件夹' '以下类型优先在资源管理器中选中，不直接运行。'
Add-Field RevealExts '扩展名' ext
foreach ($route in @('Pdf|PDF','Md|Markdown|填写 obsidian 可在 Obsidian 中打开库内笔记。','Vector|矢量图','Bitmap|位图|填写 ms-photos 可使用 Windows 照片。','Text|纯文本')) {
    $prefix, $title, $hint = $route.Split('|')
    New-Card $title $hint
    Add-Field ($prefix+'Exts') '扩展名' ext
    Add-Field ($prefix+'App') '打开程序' app
}

function Set-Fields($source) {
    foreach ($name in $fields.Keys) {
        $control = $fields[$name]
        $value = $source[$name]
        if ($name -like 'Enable*') { $control.IsChecked = $value -eq '1' }
        elseif ($name -eq 'EngPunctMod') {
            $choice = $mods[$value]
            if ($choice -notin 'Alt','Ctrl','Win') {
                $choice = "自定义 ($value)"
                if (!$control.Items.Contains($choice)) { [void]$control.Items.Add($choice) }
            }
            $control.SelectedItem = $choice
        }
        elseif ($keys -contains $name) { $control.Text = Format-Key $value }
        else { $control.Text = $value }
    }
}

function Save-Fields {
    $lines = @()
    foreach ($name in $fields.Keys) {
        $control = $fields[$name]
        if ($name -like 'Enable*') { $value = [int]$control.IsChecked }
        elseif ($name -eq 'EngPunctMod') {
            $value = switch ($control.SelectedItem) {
                'Alt' {'!'} 'Ctrl' {'^'} 'Win' {'#'} default { $values[$name] }
            }
        } else {
            $value = $control.Text.Trim()
            if ($keys -contains $name) {
                if ($value -ceq (Format-Key $values[$name])) { continue }
                $value = Convert-Key $value
            }
        }
        if ([string]$value -cne $values[$name]) { $lines += "$name`t$value" }
    }
    $rules = @(
        @('MaxThreads','对话数应为 3 到 30 的整数。','^([3-9]|[12][0-9]|30)$',0),
        @('FontSize','字号应为正数，例如 10.5。','^(?=.*[1-9])[0-9]+(\.[0-9]+)?$',0),
        @('FontName','请填写字体名称。','\S',0),
        @('FastScrollLines','滚动倍数应为正整数。','^[1-9][0-9]{0,8}$',1),
        @('AgyMenuOffsetY','纵向偏移应为 60 到 260 的整数。','^([6-9][0-9]|1[0-9]{2}|2[0-5][0-9]|260)$',3)
    )
    foreach ($rule in $rules) {
        $box = $fields[$rule[0]]
        if ($box.Text.Trim() -notmatch $rule[2]) {
            Select-Page $rule[3]
            [void][Windows.MessageBox]::Show($window,$rule[1],'HotkeyDex · 检查设置')
            [void]$box.Focus()
            $box.BringIntoView()
            return
        }
    }
    try {
        [IO.File]::WriteAllLines($Exchange,[string[]]$lines)
        $window.DialogResult = $true
    } catch { [void][Windows.MessageBox]::Show($window,$_.Exception.Message,'HotkeyDex · 保存失败') }
}

if ($fields.Count -ne $values.Count) { throw '配置字段不匹配' }
Set-Fields $values
Select-Page 0
$window.FindName('Reset').Add_Click({
    if ([Windows.MessageBox]::Show($window,'重置全部模块，保留已配置的打开程序。保存后生效。','HotkeyDex · 恢复通用默认','OKCancel') -eq 'OK') {
        foreach ($name in $fields.Keys) {
            if ($name -like '*App') { $defaults[$name] = $fields[$name].Text }
        }
        Set-Fields $defaults
    }
})
$credits = $window.FindName('Credits')
$leftActions = $window.FindName('LeftActions')
$rightActions = $window.FindName('RightActions')
$window.FindName('ActionBar').Add_SizeChanged({
    param($bar, $eventArgs)
    if (!$eventArgs.WidthChanged) { return }
    $credits.Measure([Windows.Size]::new([double]::PositiveInfinity, [double]::PositiveInfinity))
    $compact = $bar.ActualWidth -lt ($leftActions.DesiredSize.Width + $rightActions.DesiredSize.Width + $credits.DesiredSize.Width)
    [Windows.Controls.Grid]::SetRow($credits, [int]$compact)
    [Windows.Controls.Grid]::SetColumn($credits, 1 - [int]$compact)
    [Windows.Controls.Grid]::SetColumnSpan($credits, 1 + 2 * [int]$compact)
    $credits.Margin = [Windows.Thickness]::new(10, 8 * [int]$compact, 10, 0)
})
$window.FindName('GitHub').Add_RequestNavigate({
    param($link, $nav)
    $nav.Handled = $true
    try { Start-Process -FilePath $nav.Uri.AbsoluteUri -ErrorAction Stop }
    catch { $link.ToolTip = "无法打开浏览器，请访问 $($nav.Uri.AbsoluteUri)" }
})
$window.FindName('Ini').Add_Click({ Start-Process notepad.exe -ArgumentList ('"' + $PSScriptRoot + '\config.ini"') })
$window.FindName('Save').Add_Click({ Save-Fields })
if ($window.ShowDialog()) { exit 42 }
exit 0
