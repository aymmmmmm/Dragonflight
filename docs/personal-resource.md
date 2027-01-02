# 个人战斗资源条

在 `/dfui` 搜「个人战斗资源条」。模块默认开启，进入战斗显示，脱战或死亡隐藏。取消「仅在战斗中显示」后，存活时常驻。模块总开关跟随现有重载流程。

上条为生命，下条跟随当前法力、怒气、集中或能量。默认保留独立连击点。勾选「内嵌连击点」后，盗贼和猎豹形态德鲁伊有点数时在下方显示五枚原版槽位，临时隐藏独立条。点数归零、资源条隐藏或关闭内嵌模式时，恢复由本模块隐藏的独立条。

新增贴图后请完整重启客户端。脱战输入 `/dfedit`，拖动样例、滚轮缩放后保存。已有位置优先。Octo 1.12 没有原版的玩家姓名板锚点，改用屏幕中心向下 80 UI 单位对齐条顶。为独立连击点留位时用 70。镜头远近和俯仰会影响角色脚下与条的距离。

## 原版依据

![法力、盗贼、猫德离线预览](personal-resource-preview.png)

左至右为法力、盗贼、猫德。按 2560×1440、界面缩放 1.0 的预览函数输出和实际 TGA 离线合成，示例血量 76%、资源 53%、连击点 3。图册缺少同状态战斗截图，无法作实机像素差分。

- 巨龙 10.1 的[玩家姓名板尺寸](https://github.com/Gethe/wow-ui-source/blob/e8693cc8bc1f4ca2391216badfcf63290328aefd/Interface/AddOns/Blizzard_NamePlates/Blizzard_NamePlates.lua#L425-L449)按水平与垂直倍率 1 计算，基宽 110 × 1.1。项目本地 `framexml/compactunitframe.lua` 的 `DefaultCompactNamePlatePlayerFrameAnchor` 左右各内缩 12。两条标称高 4 × 1.2 UI 单位，按物理像素取整。[资源条紧贴生命条](https://github.com/Gethe/wow-ui-source/blob/e8693cc8bc1f4ca2391216badfcf63290328aefd/Interface/AddOns/Blizzard_NamePlates/Blizzard_NamePlates.lua#L307-L315)，[边框](https://github.com/Gethe/wow-ui-source/blob/e8693cc8bc1f4ca2391216badfcf63290328aefd/Interface/AddOns/Blizzard_NamePlates/Blizzard_NamePlates.lua#L823-L841)最少 2 物理像素。自定义缩放另算。
- [原版条纹理和背景](https://github.com/Gethe/wow-ui-source/blob/e8693cc8bc1f4ca2391216badfcf63290328aefd/Interface/AddOns/Blizzard_NamePlates/Blizzard_ClassNameplateBar.xml#L14-L40)使用 `UI-TargetingFrame-BarFill` 和半透明灰底。移除旧头像条和整块黑底。[素材核对脚本](../tests/personalresource_art.js)读取本地 10.1 原始 BLP 和 `UiTextureAtlasMember.csv`，检查整条纹理及盗贼、德鲁伊各四张图。图集裁切后只加透明边以适配旧客户端，不重绘或重采样。
- 《无限》参照本地 `_references/forever_ui/Interface/AddOns/` 下的 `Blizzard_EditMode/Mainline/EditModePresetLayouts.lua` 和 `Blizzard_PersonalResourceDisplay`。沿用两条等高、间距 0、不叠数字、法力蓝色 (0.1, 0.25, 1)。两版贴图不同，采用巨龙 10.1 的原图。保留 DFUI 战斗显隐设置和自定义资源配色。

## 离线验收

提交前以 `abba7b2` 为基线，仅叠加本模块改动，在隔离副本执行 131 次 Lua 测试，通过 125 次。其中资源条专项 89/89（资源与设置 81 次、编辑器 8 次）。9 张贴图逐字节核验通过。设置页为非连击点职业展示盗贼示例，实战和布局编辑器按实际职业显示。

综合回归中 6 次语言测试报出 Nampower 和 UnitXP 等未翻译文本。另行执行的 P0 清单检查缺少 `data/extension_options.lua` 和 `modules/gui/extensions.lua` 映射。基线单独复测也出现上述 6 次语言失败和两处映射缺失。早期混合工作区的设置分组、帮助页计数失败在本次隔离复测中均已通过。

- Lua 5.0.3，模拟客户端事件、框体和隔离档案。专项用例见 [资源与设置](../tests/personalresource.lua) 和 [编辑器](../tests/personalresource_edit.lua)。
- 分辨率 1366×768、1920×1080、2560×1440、3440×1440。语言 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR。设置字号 0.7 到 1.5，步进 0.1。界面缩放 0.8 和 1.0 单独切换。共 576 组设置入口、预览和默认边界检查。战斗回放按语言和字号运行，覆盖进脱战、80→15→65 生命变化、资源切换、上限迟到、切目标、死亡和复活。
- [Dragonflight](../Dragonflight.toc) 和 [Dragonflight-Fix](../Dragonflight-Fix.toc) 都加载同一份模块代码。编辑器在八种语言下模拟拖动、缩放、撤销与保存。没有使用真实账号或写入 WTF。

## 实机待验

尚未在游戏里核验实际事件顺序、变形时机、画面层级、鼠标穿透、镜头位置、与其他自定义布局的遮挡及静态边缘 1 物理像素目标。

## 隔离目录

测试副本位于 `E:\otco-dev0\_tmp\`，以下各目录在对应进程退出、记录结果并核对路径后清理。未动开发工具、历史图册和其他任务目录。

- `dfui-personal-resource-qqwldier`
- `dfui-personal-resource-b31f5r50`
- `dfui-personal-resource-s8qf5rjf`
- `dfui-personal-resource-70t4h7br`
- `dfui-personal-resource-z5f97lbh`
- `dfui-personal-resource-x__2_q1z`
- `dfui-personal-resource-k9ac46l_`

本次原版贴图调整新建的 8 个目录均已复查不存在。保留插件运行所需贴图和上面的离线预览作为验收依据。

- `resource-atlas-6DRKqe`、`resource-atlas-J4pgXY`
- `dfui-pr-art-ewiiuayy`、`dfui-pr-art-v8z8x9_4`、`dfui-pr-art-yt7p6my5`
- `dfui-pr-art-xvbtjh7m`、`dfui-pr-art-2t2w9kv1`、`dfui-pr-art-qmkcy_un`

提交前复测使用的独立索引和副本也已清理。

- `pr-index-_q9rlp25`、`pr-push-8o_pacvv`、`pr-push-sim7j9u5`
- `pr-push-a86m06fa`、`pr-push-bvp1v9xj`、`pr-push-wjr512lt`
