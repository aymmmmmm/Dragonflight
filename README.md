# DFUI · 巨龙时代

**简体中文** · [English](README.en.md)

**为经典旧世设计，适配 OCTO。** 头像、动作条、地图与团队框架沿用巨龙时代 10.1 的风格，内置 OCTO 任务、技能和物品数据。

[**下载 DFUI 2.4**](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip)　[更新记录](https://github.com/aymmmmmm/Dragonflight/releases/tag/v2.4)　[安装与升级](#安装与升级)　[界面图集](#界面图集)　[常用命令](#常用命令)

![DFUI 巨龙时代，战士在野外战斗时的姓名板与动作条](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/9eb674dec17deb9ea0e059f628a185ec3d77d402/docs/images/dragonflight.webp)

## 2.4 更新亮点

- **冒险指南**　输入 `/dfguide` 查看 46 个地下城和团队副本分区的掉落与任务。
- **世界地图**　任务用盾牌编号标记。展开任务日志，点击搜索框旁的四芒星打开稀有追踪。
- **战斗**　在设置中搜索「个人战斗资源条」。输入 `/dfdispel ui` 管理驱散优先级。
- **聊天**　频道和密语对象记忆可单独开关，不再与滚轮翻页和方向键历史共用一个开关。

在 `/dfui` 的「概览 → 本版新增」中查看当前角色可用的新设置，点击「定位」即可跳转。

## 安装与升级

1. 完全退出游戏，下载 [Dragonflight.zip](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip)。升级前备份 `WTF` 和旧插件目录，再将旧插件移出 `AddOns`。
2. 将解压出的 `Dragonflight` 放入 `Interface\AddOns`，确认目录内直接可见 `Dragonflight.toc`。
3. 在角色选择页启用「巨龙时代」。首次进入游戏可选择布局，或跳过向导保留原布局。

**Fix 用户**　普通版和 Fix 版共用一个安装包。原目录为 `Dragonflight-Fix` 时，将新文件夹改回同名。只安装一份。升级与回退步骤见安装包内的 `docs/upgrade.md`。

进入游戏后，输入 `/dfui`，在「关于」中核对插件版本 **2.4**。[查看安装包 SHA-256](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.4/Dragonflight.zip.sha256)

## 界面图集

[HUD 编辑](#hud-编辑) · [技能冷却](#技能冷却与提醒) · [冒险指南](#冒险指南) · [拾取](#拾取与团队投骰) · [团队](#团队与战斗) · [地图](#世界地图与任务日志) · [法术书](#法术书) · [天赋](#天赋规划) · [背包](#背包与银行)

### 三套布局

输入 `/dfsetup` 预览经典旧世、巨龙时代和紧凑布局。切换布局保留字体、快捷键和功能开关，共用档案的角色会同步更新。

![巨龙时代布局居左，经典旧世与紧凑布局居右](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/setup-layouts.webp)

### HUD 编辑

脱战后输入 `/dfedit`。蓝色框体都可以拖动，队伍、头像、冷却组和动作条可分别摆放。

![HUD 编辑全景，蓝色区域标出可移动的队伍、头像、技能冷却组与动作条](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/bdb353def8a30a8c09a384b07117a88260722f0a/docs/images/hud-overview.webp)

选中框体可单独调整大小、外观和锚点。开启网格辅助对齐，按住 **Alt** 拖动可临时关闭吸附。

![HUD 编辑网格、目标框体设置和鼠标提示预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/hud-edit.webp)

### 技能冷却与提醒

「重要技能冷却」可放在视线中央，用大图标显示关键技能。其他技能可放到「效能技能冷却」组，独立调整大小、间距和每行数量。每组可设为常驻、仅战斗或仅在冷却时显示。

![战士将重要技能放大置于角色下方，其他冷却图标分行排列](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/bdb353def8a30a8c09a384b07117a88260722f0a/docs/images/cooldown-tracking.webp)

脱战后输入 `/dfalerts`，拖动技能分组。右键点击技能可设置冷却结束时的声音和闪光，也可为单个技能指定显示条件。

![为撕裂设置低沉撞击声和金色流光](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/skill-alerts.webp)

### 冒险指南

点击底部微型菜单里世界地图右侧的红色书本，或输入 `/dfguide`。目录收录 36 个地下城分区和 10 个团队副本分区，可按首领、物品或任务搜索。

![地下城目录与死亡矿井艾德温·范克里夫的掉落列表及概率](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/a2cb31514c6822b1b0e4a2f95eb2a6991749c673/docs/images/adventure-loot.webp)

选中首领查看掉落概率。鼠标悬停看装备属性，按住 **Shift** 对比身上装备，**Shift＋左键** 试穿。

从关联任务进入任务链，逐步查看任务目标和可选奖励。点击交付人旁的「定位」，就能在地图上查看交付地点并开始导航。[查看完整用法](docs/adventure-guide.md)

![死亡矿井「收获傀儡之谜之九」的三件可选奖励与西部荒野交付地点](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/a2cb31514c6822b1b0e4a2f95eb2a6991749c673/docs/images/adventure-quests.webp)

### 拾取与团队投骰

在「背包与拾取 → 拾取与投骰」切换掉落和投骰预览。投骰行在物品名下方标明拾取绑定或装备绑定。

![拾取窗口、战利品列表和两种绑定类型的投骰预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/loot-roll.webp)

### 团队与战斗

团队框架支持 5 人小队和 40 人团队预览。开启模拟战斗可检查仇恨提示和治疗预读。

![团队框体尺寸和间距设置，以及小队与团队预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/raid-settings.webp)

![模拟战斗中的团队血条、敌方姓名板、护盾和施法打断](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/combat.webp)

### 动作条与快捷键

输入 `/dfbind`，指向技能、背包、微型菜单或翻页按钮，按下快捷键并点「确定」保存。改动重要按键前会要求确认。

![2.3 版动作条示例](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/action-settings.webp)

### 世界地图与任务日志

按 **M** 打开地图，按住 **Alt** 并左键点击空白处标记目的地。安装 pfQuest 且有匹配数据时，可从任务日志定位任务区域。

![菲拉斯可接任务与任务区域](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/map.webp)

![东瘟疫之地任务日志与菲拉斯任务区域高亮](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/quest-log.webp)

### 角色与装备

按 **C** 查看属性和装备等级。按住 **Shift** 悬停比较装备，双击已保存的套装即可换装。

![装备等级、角色属性、套装与称号](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/equipment.webp)

### 法术书

跨分类搜索技能，悬停查看对应的动作条位置，也可按键名反查已绑定的技能。

![搜索技能并查找对应的动作条按键](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/spellbook.webp)

### 天赋规划

在「规划」页模拟加点，最多保存 20 套方案，不消耗实际天赋点。

![战士当前天赋与规划方案对照](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/talents.webp)

### 专业与制作

搜索配方，查看产量和材料缺口。关闭聊天输入框后，按住 **Shift** 点击配方可追踪所需材料。

![工程学配方、产量与材料缺口](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/crafting.webp)

### 背包与银行

背包支持组合、分类和独立显示。开启库存快照后，可查询其他角色上次访问银行时的库存。

![组合背包、分类收纳与跨角色库存](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bags.webp)

「包位出售保护」可防止整包物品被出售。「整理排除」只影响整理和合堆，物品仍可出售。

![背包整理菜单、出售保护与银行快照](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bag-menu.webp)

## 常用命令

| 命令 | 功能 |
| --- | --- |
| `/dfui` | 打开设置，搜索选项或管理档案 |
| `/dfsetup` | 预览布局或导入配置 |
| `/dfedit` | 编辑 HUD |
| `/dfbind` | 悬停在按钮上改键 |
| `/dfguide` · `/dfdm` | 打开冒险指南，或直达死亡矿井范克里夫的掉落页 |
| `/dfdispel ui` · `/dfdispel` | 管理驱散规则，或尝试驱散下一位成员 |
| `/dfalerts` | 管理技能、物品和光环提醒 |
| `/dfplates` | 打开完整姓名板编辑器 |
| `/dfmeter` | 查看战斗统计 |
| `/dfnative` | 检查插件冲突和功能接管情况 |

<details>
<summary>更多命令</summary>

| 命令 | 功能 |
| --- | --- |
| `/dfbuff` · `/dfbuff clear` | 查看或清空重要增益追踪 |
| `/dfbuffcheck` | 诊断光环显示 |
| `/dfbags combined` · `/dfbags grouped` · `/dfbags separate` | 切换组合、分类或独立背包 |
| `/dfbags stock` · `/dfbags bank` · `/dfbags status` | 查看背包、银行快照或搜索状态 |
| `/dfmeter edit 1` · `/dfmeter add` | 用模拟数据编辑首个统计窗口或新建窗口 |
| `/si` · `/si target` | 查看自己或目标的装备，兼容 S_ItemTip |
| `/dftrainer rescan` | 在训练师窗口重新采集可学法术 |
| `/dfgb` | 在本地预览公会战斗播报 |
| `/dftest` · `/dftest stop` | 脱战预览或停止[界面动画](docs/motion.md) |

</details>

## 兼容性与支持

DFUI 可独立运行，无需额外插件或 DLL。SuperWoW 可补充施法和光环事件，距离提示需要 UnitXP。若其他插件接管背包、姓名板或团队框架，可用 `/dfnative` 查看详情。

[设置指南](docs/settings-guide.md) · [技能提醒](docs/skill-alerts.md) · [文档索引](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/INDEX.md) · [反馈问题](https://github.com/aymmmmmm/Dragonflight/issues) · [第三方许可](licenses/)

作者 [anym](https://github.com/aymmmmmm)　测试 [marcoatbath](https://github.com/marcoatbath)
