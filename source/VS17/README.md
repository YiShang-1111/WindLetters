# VS17 · 源码快照 / Source snapshot

本目录收录 VS17 Windows 试玩版（Godot 4.7.2）的源码快照：**144 个 GDScript 文件、55 个 Shader 文件、2 个文本场景文件**。其中 140 个脚本和其余文本文件直接来自试玩包，另 4 个脚本来自 V4 原始工程备份，经 Godot 重新导出对比，GDScript 字节码与 VS17 完全一致。未反编译或重写源码。

- `SHA256SUMS.txt` 核对直接收录的 197 个文本文件；`RECOVERED_SHA256SUMS.txt` 记录另外四个原始归档脚本的 SHA-256，另附 VS17 字节码校验值。
- 游戏项目配置、仍缺的 4 个原始核心脚本（`expression_bank.gd`、`external_avatar.gd`、`journal.gd`、`main.gd`）、二进制场景与生成数据、模型、纹理、字体、音频、EXE 和 PCK 不在本目录。不是完整的可编译工程；请从 [VS17 Release](https://github.com/YiShang-1111/WindLetters/releases/tag/VS17) 体验游戏。
- 本项目自有源码采用 [GPL-3.0-only](../../LICENSE)。`v6_motion.gd` 中注明的 GDQuest 上游代码适用 MIT，保留原作者声明，见 [第三方代码许可](THIRD_PARTY_NOTICES.md)。原作、角色模型与第三方素材不属于源码许可范围，试玩版发布条件不变。

The archive contains 140 original text scripts, 55 shaders and two text scenes present in the VS17 preview package, plus four archived V4 source scripts verified to produce byte-identical VS17 GDScript bytecode (re-exported with Godot 4.8). Four original core scripts remain missing. It is not a complete buildable Godot project; third-party assets and compiled resources are excluded. Project-owned source is GPL-3.0-only; upstream MIT code retains its notice.
