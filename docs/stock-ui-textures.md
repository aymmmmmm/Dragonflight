# 四处 DFUI 贴图的原版来源

以 Dragonflight 10.1.0.50000 的 FileDataID、构建清单和界面模板为准。下列原件中，除 CommonIcons 外的六份文件在《无限》1.60.1.71346 中与巨龙构建清单的内容键相同。CommonIcons 使用巨龙提取件。

| 用途 | 巨龙原件与 FileDataID | 在 DFUI 中的使用方式 |
| --- | --- | --- |
| 数值条末端 | `RaidFrame/Absorb-Edge.blp` 898248 | 复用 `UnitFrame.xml` 的右侧阴影方向。8×32 原件水平镜像，左侧补透明留白，打包为 16×32 的 `edges/tip.tga`。阴影不越过当前数值，移除原来的自绘金色亮边。 |
| 拾取窗口 | `LootFrame/LootFrame.blp` 4700716 | 从图集 2099 取 16755、16758、16757，对应 `looting_itemcard_bg`、`looting_itemcard_stroke_normal`、`looting_itemcard_stroke_clickstate`。保留原始采样边，打包为 `edges/loot-card.tga`。按 `LootFrame.lua` 对底图染色，保留 DFUI 的品质开关和阈值。 |
| HUD 步进箭头 | `Common/CommonIcons.blp` 3487944 | 取图集 1563 的 `common-icon-backarrow` 10062 和 `common-icon-forwardarrow` 10100。两个 256×256 原生切片并排打包到 `gui/settings/hud-step-arrows.blp`。在 HUD 中按 20×20 UI 单位居中显示，悬停使用对应方向。点击区保持原尺寸。 |
| 普通设置及 HUD 缺图回退 | `Buttons/MinimalSliderBar.blp` 4567914 | 原版网格滑杆使用的 14462、14463 切片仅 11×19 和 9×18 像素。普通设置继续使用插件已有的 `less.tga`、`more.tga`。新文件尚未被客户端识别时 HUD 也用这一对。 |
| 任务区域 | `WorldMap/UI-QuestBlob-Inside.blp` 334387、`UI-QuestBlob-Outside.blp` 334388、`UI-QuestBlob-Outside-White.blp` 342531 | 前两张来自 `QuestBlobDataProvider.lua` 指定的填充和边缘。白边用于保留 DFUI 的金色选中提示。三份 BLP 从《无限》提取目录读取并核对巨龙构建清单。 |

## 原版和适配的边界

巨龙的普通血条直接裁切填充。未查到血条、施法条和经验条通用的金边素材。名称相近的 `Health-Bar-End` 和 `Cast-Bar-End` 在 PvP 界面图集中，带有不透明端框。DFUI 在多种数值条上复用吸收阴影，属于跨场景复用。数值、填充宽度、空满隐藏和事件时机均沿用原逻辑。

巨龙和《无限》使用 `QuestPOIFrame:DrawBlob` 动态绘制轮廓。1.12 没有相同的接口。DFUI 继续以 pfQuest 刷新点确定范围，将原版填充和边缘按 128、192 的透明度预合成到 512 种邻域、两种状态的图集。选中态由白边按 `Typography.selected` 着色。保留图块的布局和现有透明度控制，未改任务编号、点击和筛选逻辑。该图集属于兼容转换产物。

## 复核

- `node tests/build_hud_stepper.js --check` 校验巨龙 CommonIcons 原件、两个原尺寸切片和 10 级 mipmap。去掉 `--check` 可重新打包。新增 BLP 首次安装时需要完整重启客户端。
- `python -B tests/motion_edges.py` 校验数值条、拾取行和两个已打包的箭头。仅重建数值条和拾取行时追加 `--write-stock`。
- `node tests/build_quest_areas.js --verify` 校验原件、两种区域状态、全部共享边和独立编号图标。只重建区域时使用 `--areas-only`。
- Lua 5.0.3 在隔离副本内运行 `tests/motion.lua`、`tests/ui_interaction.lua`、`tests/ui_hud_loot.lua`、`tests/ui_edit_panels.lua`、`tests/ui_settings.lua`、`tests/texture_fallback.lua` 和 `tests/ui_layout.lua`。
- 本次离线验证未启动游戏。新增拾取贴图在已启动的 1.12 客户端中可能暂时不可见。完整重启客户端后再做实机核验。
