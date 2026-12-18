# DFUI 装备对比增强方案

2026-12-18 · 已实装，附离线回归与实机验收步骤

完全退出游戏并重新启动，以加载新增的脚本、标题材质和按键绑定。按住 Shift 悬停装备，可在已穿戴物品的下方查看换装后的属性增减。

在设置中搜索「装备对比」「始终对比」或「显示属性变化」。若想预览背包武器搭配，在游戏按键设置的「DFUI 装备对比」中绑定「切换背包主副手搭配」。默认不占用快捷键。使用 Shift 对比时，选择含 Shift 的组合键，或先开启常驻对比。当前装备双手武器时悬停单手或副手物品，有候选时按键循环预览，最后回到不搭配状态。候选依据物品部位和可识别的双持能力筛选，仍需核对职业、等级和武器熟练条件。

## 玩家看到的结果

沿用[设置预览](../modules/gui/page_samples.lua#L160)中的紫晶戒指和星辉指环，补一枚戒指作为第二个替换目标。下表为示例数值。

| 悬停物品 | 已装备 · 戒指 1 | 已装备 · 戒指 2 |
| --- | --- | --- |
| 紫晶戒指 | 星辉指环 | 月影指环 |
| 12 智力、8 耐力 | 8 智力、6 耐力 | 14 智力、5 耐力 |
| 保留物品原文 | **替换戒指 1 后** | **替换戒指 2 后** |
| | +4 智力、+2 耐力 | −2 智力、+3 耐力 |

- 主提示保留原文、装等、附魔和价格。对比框顶部独立显示「已装备 · 部位」，下方保留物品原文，末尾只列变化项。增加用绿色和加号，减少用红色和减号，零差值省略。全部相同时显示「已比较属性无变化」。
- 在「界面」中搜索「装备对比」可定位总开关。「始终对比」默认关，「显示属性变化」默认开。沿用已有开关值。预览同步展示双戒指案例。
- 默认按住 Shift 显示，松开只收起对比框。常驻模式下跳过玩家自己已穿戴的物品和非装备。按实际宽度选择左右侧，顶部对齐，预留标题高度。两侧都放不下双框时，改用一张按部位分组的差值摘要。

## 参考依据

| 来源 | 已核对的行为 | 采用方式 |
| --- | --- | --- |
| [DFUI 原有功能](../modules/ui/itemcompare.lua) | 每 0.1 秒检查 Shift，从 GameTooltip 或两个 AtlasLoot 提示的左栏文字识别部位，最多显示两个 ShoppingTooltip。原来双手武器只映射主手 | 保留入口和文字兜底，补充物品身份、替换范围和差值 |
| [Dragonflight 10.1](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/tooltip/tooltipcomparisonmanager.lua#L217) | 单件分别列差值，组合仅在主框列一次，可配合背包武器并切换候选。[触发条件](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/tooltip/tooltiputil.lua#L94)支持修饰键或常驻 | 先做确定的替换关系，再做背包搭配 |
| [无限 1.60.1](../../../../_references/forever_ui/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipComparisonManager.lua#L235) | 同样计算差值，改用[独立顶部标签](../../../../_references/forever_ui/Interface/AddOns/Blizzard_GameTooltip/Mainline/GameTooltip.xml#L111)，[允许特定提示抑制常驻比较](../../../../_references/forever_ui/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipUtil.lua#L4) | 采用已核对的 [tooltip-compare-label 素材](../../../../_references/forever_ui/client_71346/sprites/shared/tooltip-compare-label__33929.png)，替换现有逐行搬移标题的做法 |

两版参考把差值交给 `C_TooltipComparison.GetItemComparisonDelta`。本地参考 Lua 展示了调用和渲染，未提供底层算法。DFUI 面向 1.12，以下为本地计算约定。

## 替换规则

统一用换入装备的静态属性合计减去换出装备的静态属性合计。只预览，不执行换装。

| 情况 | 处理 |
| --- | --- |
| 单槽、主手限定、副手限定、盾牌 | 比对应槽。确认空槽时显示「填入空槽」及增加值。资料未加载时不能当作空槽 |
| 戒指、饰品 | 两套独立结果，不相加。有空位时优先显示填空收益，另列换掉已有物品的结果 |
| 通用单手武器 | 按可用手位分列，无法确认副手资格时不推荐副手替换 |
| 双手换入，当前为主手和副手 | 展示两件旧装备，只列一次「替换主副手后」。例如新武器 20 力量，旧主手 12、副手 6，合计 +2 力量 |
| 双手换出，悬停单手 | 按「仅换主手，副手留空」计算。单独悬停盾牌或副手时提示「需搭配主手」，不报虚假收益 |
| 套装、触发、使用效果、唯一限制 | 保留原文，涉及未计入效果时标明「仅比较固定属性」。明确冲突时提示限制，避免将数值差当作可穿戴结论 |

## 实现与限制

1. **首版交付。** 在 [itemcompare.lua](../modules/ui/itemcompare.lua) 内管理显示和清理。复用 [prices.lua](../modules/bags/prices.lua#L35) 已有的背包、商人、任务、拾取和物品链接解析，在追加价格等内容前取得物品信息，保持与价格开关独立。加入聊天链接提示，保留 AtlasLoot 双框。抽出 [equipment.lua](../modules/panels/equipment.lua#L9) 的部位映射，优先用 `GetItemInfo` 第 8 返回值，只有文字时保留原有并排展示。
2. **首版计算。** 使用 [libtipscan](../libs/libtipscan.lua) 读取干净的物品文本，先支持中英文五项基础属性、护甲、抗性。抽取 [characterstats.lua](../modules/panels/characterstats.lua#L26) 已有命中、法术命中、法伤、治疗解析规则。永久附魔按实际物品计一次，排除临时增益、天赋和套装联动。装等单列，未知留空。某项无法可靠解析时隐藏该项，数据整体不可靠时只展示原文，不给升级评分。
3. **武器与扩展属性。** [属性解析](../modules/ui/itemdelta.lua)覆盖攻击强度、暴击、每 5 秒回蓝和同类武器面板 DPS 的部分中英文固定措辞。[替换规则](../modules/ui/itemreplacement.lua)支持背包主副手搭配和候选切换，明确标注「若同时装备」。双持武器 DPS 不直接相加。自定义物品若使用未收录的措辞，仍需核对原文。

沿用轻量按键检查，按来源、完整物品串、目标槽与已装备物品串缓存。物品或装备变化时更新，资料未齐时有限重试，切换来源或隐藏时清理。避免每 0.1 秒重扫整套装备，也避免同 ID 不同附魔共用结果。

## 验收

- **离线回归**　[原有测试](../tests/regression.lua#L646)覆盖登录后开启、文字识别、双槽、空槽、AtlasLoot、松开 Shift 和停用。[专项测试](../tests/ui_itemcompare.lua)加载实际 TOC，模拟客户端提示框、物品和事件，检查两枚戒指和双手武器的数值、增减颜色、组合切换、同 ID 不同附魔、重复附魔行、未知词条、缓存延迟、常驻模式、关闭价格开关、双框布局及设置预览。测试不连接游戏服务器。
- **复跑**　在插件目录执行 `../../../_tmp/dfui-native-tests/lua50.exe tests/ui_itemcompare.lua zhCN`，再将参数换为 `enUS`。整套回归命令为 `python -B -X utf8 tests/run_native.py ../../../_tmp/dfui-native-tests/lua50.exe`，包含角色属性、装备对比和贴图检查。
- **实机验收**　检查背包、商人、任务奖励、掉落、聊天链接、观察和 AtlasLoot。验证左右屏边、长套装文字、不同缩放、快速移入移出，确认不遮挡主提示、不残留旧数值。
