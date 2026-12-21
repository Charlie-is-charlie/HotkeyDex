# Charlie-is-charlie · 桌面工具图标规范 v2

![三款应用的深浅色实像素对照](../assets/family-preview.png)

## 统一构造

256 × 256 透明画布，外圈距边 5，石墨面距边 8，内圈距边 14。沿用 SVG 中的 shell、plate、bezel、aura 与 signature。曲线连续过渡，左上有冷灰金属反光，中心偏下有同色环境光。下方三道右倾的短刻线是共同签名，倾斜方向呼应键帽、卡片与表针。主体约占宽度的三分之二，优先用负形刻出功能符号。

| 工具 | 高光 → 主色 → 暗部 | 识别特征 |
| --- | --- | --- |
| HotkeyDex | #70CDFF → #3884FF → #2450F5 | 斜切键帽与 ⌥，对应 Alt 组合操作 |
| CopyPop | #75FFCC → #15DCA2 → #009C79 | 后层复制卡片与前层内容气泡 |
| FuelDex | #FFCF62 → #FF902B → #FC5116 | 弧形余量和抬起的指针，动态托盘保留实时数据 |

## 构建与扩展

在 HotkeyDex 根目录运行 `powershell -NoProfile -STA -ExecutionPolicy Bypass -File .\assets\build-icons.ps1` 仅更新本项目。加 `-Family` 从同级 CopyPop、FuelDex 的 assets 读取各自 SVG，覆盖三款 ICO，并输出 family-preview.png。两款 C# 项目的 ICO 保留在项目根，使用原 build.ps1 重新构建后嵌入 EXE。

脚本只用 Windows PowerShell 5.1 和 WPF。SVG 采用 256 坐标、顶层 path、十六进制填色、线性和径向渐变、圆头圆角描边。将变换及文字展开成路径，渐变参数用 0–1 小数。新产品复制母版后修改渐变色和主体路径，在脚本的 names 与小尺寸分支中登记。data-min 控制生成 ICO 时每层出现的最小尺寸。

16、24 采用独立路径，放大键面、合并文字横线、加粗仪表弧，去掉环境光和签名。32 恢复纵深，48 起恢复刻线与精细高光。七档均直接从几何绘制，封装为带透明通道的 PNG 帧。以 100% 检查浅深两行，各列从上到下为 256 和 64 / 32 / 24 / 16 像素。
