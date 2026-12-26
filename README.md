# 风与来信 · Wind Letters

**Godot 4 · 第三人称飞行探索 · 开发中**

从南门出发，沿运河走进魔法使之国。你可以在桥头拐进小巷，也可以骑扫帚越过屋脊，从钟楼上空回看刚才走过的路。

## Windows 试玩

**[下载 VS17 · 天空与云层（Windows x64，约 131 MiB）](https://github.com/YiShang-1111/WindLetters/releases/download/VS17/WindLetters_VS17_Windows.zip)**　·　[发布说明](https://github.com/YiShang-1111/WindLetters/releases/tag/VS17)

完整解压后，双击 `WindLetters.exe`。请将 `WindLetters.pck` 保留在同一目录。按 **F** 骑上扫帚，**空格** 升高，**W + Shift** 加速，**L** 切换光照。

非官方同人游戏，仅供个人非商业体验。原作：白石定规《魔女之旅》。制作：亦觞。伊蕾娜常服、泳装、扫帚及艾姆妮西亚的模型作者为残月孤生。请勿提取、拆分或另行配布模型。

## 开发笔记 · 一座桥要测试几次？

在《魔女之旅：风与来信》的开发版本中，东南运河曾有一座约 125 米长的桥。它几乎沿着水流延伸，还和另一座桥相交。后来我把它改成约 30 米的横桥。俯视图清楚了，沿岸走一遍却发现小巷接不上桥头。

现在我用三条路线检查桥梁。

1. **步行**　沿两岸分别走上桥，再原路返回，检查台阶、坡面和栏杆。
2. **低飞**　从两个方向穿过桥拱，检查净空和相机碰撞。
3. **俯瞰**　飞到城墙高度，确认能从街道走向看出桥通往哪里。

## 源码 · VS17

[浏览 VS17 源码快照](source/VS17)：144 个 GDScript 文件、55 个 Shader 文件、2 个文本场景文件。其中四个脚本从 V4 原始工程备份找回，重新导出的字节码与 VS17 完全一致；其余为试玩包原始文本。仍有四个核心脚本缺少原始源码，未包含原始 Godot 工程配置及素材，因此本目录不能单独编译运行游戏。源码与上方试玩包为不同的发布物。

### 喷泉水柱示例

[r313_fountain_jets.gdshader](r313_fountain_jets.gdshader) 用 UV 控制水柱边缘和两端的透明度，用 TIME 驱动高光。弧线由网格决定，无需贴图。

1. 在 Godot 4 中新建 MeshInstance3D，网格选 QuadMesh，尺寸设为 0.25 × 2 米。
2. 新建 ShaderMaterial，把下载的着色器拖入 Shader 属性。正对平面观察，调整 Tint 的颜色和透明度。
3. 在弧形条带上使用时，让 UV.x 横跨水柱，UV.y 沿水流方向递增。若高光逆流，反转纵向 UV。

本项目自有公开源码采用 [GNU GPL 第 3 版](LICENSE)（GPL-3.0-only）；第三方代码保留原许可（见 [第三方代码声明](source/VS17/THIRD_PARTY_NOTICES.md)）。完整可编译工程未公开，试玩包与第三方素材不在该源码许可范围内。

## English

Wind Letters is a third-person flight exploration game built with Godot 4. The [VS17 source snapshot](source/VS17) includes 144 GDScript files, 55 shaders and two text scenes, including four recovered original source files verified against VS17 bytecode. Project-owned source is GPL-3.0-only; third-party code retains its original licenses. The snapshot is not a complete buildable project. The Windows preview is available separately.
