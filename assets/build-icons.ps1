# Windows PowerShell 5.1 -STA. Render the documented SVG subset with WPF.
param([switch]$Family)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore,PresentationFramework
function ColorOf($hex){ [Windows.Media.ColorConverter]::ConvertFromString($hex) }
function BrushOf($hex){ [Windows.Media.SolidColorBrush]::new((ColorOf $hex)) }
function CanvasImage($visual,$w,$h){
    $bmp=[Windows.Media.Imaging.RenderTargetBitmap]::new($w,$h,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($visual)
    $bmp.Freeze()
    return $bmp
}
function EncodePng($bitmap){
    $enc=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream=[IO.MemoryStream]::new()
    $enc.Save($stream)
    $bytes=$stream.ToArray()
    $stream.Dispose()
    return ,$bytes
}

function BuildIcon($name,$base,$output){
[xml]$svg=[IO.File]::ReadAllText("$base.svg")
$brushes=@{}
foreach($g in $svg.svg.defs.ChildNodes){
    if($g.LocalName -eq 'radialGradient'){
        $brush=[Windows.Media.RadialGradientBrush]::new()
        $brush.Center=$brush.GradientOrigin=[Windows.Point]::new($g.cx,$g.cy)
        $brush.RadiusX=$brush.RadiusY=[double]$g.r
    }else{
        $brush=[Windows.Media.LinearGradientBrush]::new()
        $brush.StartPoint=[Windows.Point]::new($g.x1,$g.y1)
        $brush.EndPoint=[Windows.Point]::new($g.x2,$g.y2)
    }
    foreach($s in $g.stop){
        $color=ColorOf $s.'stop-color'
        if($s.'stop-opacity'){$color.A=[byte](255*[double]$s.'stop-opacity')}
        $brush.GradientStops.Add([Windows.Media.GradientStop]::new($color,$s.offset))
    }
    $brushes["url(#$($g.id))"]=$brush
}
$sizes=16,24,32,48,64,128,256
$frames=@{}
$png=@{}
foreach($n in $sizes){
    $v=[Windows.Media.DrawingVisual]::new()
    $dc=$v.RenderOpen()
    $scale=$n/256
    $dc.PushTransform([Windows.Media.ScaleTransform]::new($scale,$scale))
    foreach($p in $svg.svg.path){
        $d=$p.d
        $fill=$p.fill
        if($n -lt [int]$p.'data-min'){continue}
        $width=[double]$p.'stroke-width'
        if($width){$fill=$p.stroke}
        if($n -le 24){
            # Optical masters: open the gaps and simplify at tray size.
            switch("$name/$($p.id)"){
                'HotkeyDex/key' {$d='M35 156 L59 82 Q64 64 84 64 H196 Q226 64 218 94 L196 172 Q191 192 171 192 H60 Q24 192 35 156Z'}
                'HotkeyDex/option' {$d='M72 96 H112 L144 136 H184 L176 160 H132 L100 120 H64Z M136 96 H192 L184 118 H152Z'}
                'CopyPop/rear' {$d='M32 144 L54 65 Q60 44 82 44 H164 L157 67 H94 Q78 67 74 84 L56 144Z'}
                'CopyPop/pop' {$d='M64 163 L82 104 Q86 86 104 86 H202 Q230 86 222 112 L205 168 Q200 183 180 183 H139 L91 213 L98 183 H82 Q58 183 64 163Z'}
                'CopyPop/line' {$d='M106 120 H190 L182 144 H98Z'}
                'FuelDex/track' {$width=36}
                'FuelDex/energy' {$width=36;$d='M66 175 A76 76 0 0 1 146 55'}
                'FuelDex/needle' {$d='M104 125 L198 74 L149 162 A29 29 0 1 1 104 125Z'}
            }
        }
        $b=if($brushes.ContainsKey($fill)){$brushes[$fill]}else{BrushOf $fill}
        if($p.opacity){$dc.PushOpacity([double]$p.opacity)}
        $pen=$null
        if($width){
            $pen=[Windows.Media.Pen]::new($b,$width)
            $pen.StartLineCap=$pen.EndLineCap='Round'
            $pen.LineJoin='Round'
            $b=$null
        }
        $dc.DrawGeometry($b,$pen,[Windows.Media.Geometry]::Parse($d))
        if($p.opacity){$dc.Pop()}
    }
    $dc.Pop()
    $dc.Close()
    $frames[$n]=CanvasImage $v $n $n
    $png[$n]=EncodePng $frames[$n]
}
# ICONDIR and one ICONDIRENTRY per lossless 32-bit PNG.
$mem=[IO.MemoryStream]::new()
$writer=[IO.BinaryWriter]::new($mem)
$writer.Write([uint16]0)
$writer.Write([uint16]1)
$writer.Write([uint16]$sizes.Count)
$offset=6+16*$sizes.Count
foreach($n in $sizes){
    $writer.Write([byte[]]@(($n%256),($n%256),0,0,1,0,32,0))
    $writer.Write([int]$png[$n].Length)
    $writer.Write([int]$offset)
    $offset+=$png[$n].Length
}
foreach($n in $sizes){$writer.Write([byte[]]$png[$n])}
$mem.Position=0
$decoder=[Windows.Media.Imaging.IconBitmapDecoder]::new($mem,0,1)
if(($decoder.Frames.PixelWidth -join ',') -ne ($sizes -join ',')){throw 'ICO size mismatch'}
[IO.File]::WriteAllBytes($output,$mem.ToArray())
$writer.Dispose()
Write-Host "$output : $($decoder.Frames.PixelWidth -join ', ')"
return $frames
}
function Caption($label,$x,$y,$color,$size){
    $t=[Windows.Media.FormattedText]::new($label,[cultureinfo]::InvariantCulture,[Windows.FlowDirection]::LeftToRight,[Windows.Media.Typeface]::new('Segoe UI Semibold'),$size,(BrushOf $color),1.0)
    $dc.DrawText($t,[Windows.Point]::new($x,$y))
}

$all=@{}
$names=@('HotkeyDex')
if($Family){$names+='CopyPop','FuelDex'}
foreach($name in $names){
    $key=$name.ToLowerInvariant()
    $folder=$PSScriptRoot
    $out="$folder\$key.ico"
    if($name -ne 'HotkeyDex'){
        $folder=(Resolve-Path "$PSScriptRoot\..\..\$name\assets").Path
        $out="$folder\..\$key.ico"
    }
    $all[$name]=BuildIcon $name "$folder\$key" $out
}
if(!$Family){return}
$v=[Windows.Media.DrawingVisual]::new()
$dc=$v.RenderOpen()
foreach($row in 0,1){
    $y=452*$row
    $bg=('#F1F3F8','#0C0E14')[$row]
    $fg=('#252D40','#F0F3FF')[$row]
    $dim=('#667084','#9BA5BD')[$row]
    $dc.DrawRectangle((BrushOf $bg),$null,[Windows.Rect]::new(0,$y,1104,452))
    foreach($i in 0,1,2){
        $name=$names[$i]
        $x=184+368*$i
        $frames=$all[$name]
        Caption $name ($x-@(54,44,39)[$i]) ($y+16) $fg 21
        foreach($n in 256,64,32,24,16){
            $cx=$x+@{256=0;64=-101;32=-21;24=48;16=109}[$n]
            $cy=$y+$(if($n -eq 256){182}else{365})
            $dc.DrawImage($frames[$n],[Windows.Rect]::new(($cx-$n/2),($cy-$n/2),$n,$n))
            if($n -ne 256){Caption "$n" ($cx-8) ($y+407) $dim 14}
        }
    }
}
$dc.Close()
[IO.File]::WriteAllBytes("$PSScriptRoot\family-preview.png",(EncodePng (CanvasImage $v 1104 904)))
