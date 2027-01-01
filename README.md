# DFUI · 巨龙时代

**简体中文** · [English](README.en.md)

**为经典旧世设计，适配 OCTO。** 头像、动作条、地图与团队框架沿用巨龙时代 10.1 的风格，内置 OCTO 任务、技能和物品数据。

[**下载 DFUI 2.3**](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.3/Dragonflight.zip)　[更新记录](docs/changes-2.3.md)　[安装与升级](#安装与升级)　[界面图集](#界面图集)　[常用命令](#常用命令)

![DFUI 巨龙时代，战士在野外战斗时的姓名板与动作条](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/9eb674dec17deb9ea0e059f628a185ec3d77d402/docs/images/dragonflight.webp)

## 2.3 更新亮点

- **技能提醒**　为技能、物品和光环设置倒计时、声音或闪光。提醒按角色保存，默认关闭。
- **HUD 编辑**　直接选中框体调整位置、大小和外观。新增拾取、投骰和鼠标提示预览。
- **战斗信息**　追踪最多三个重要增益，查看施法受击延迟。修复切换区域后团队成员与光环刷新问题。
- **地图与专业**　地图显示区域推荐等级。制作时可查看进度、分享材料清单。

在 `/dfui` 的「概览 → 本版新增」中查看当前角色可用的新设置，点击「定位」即可跳转。

## 安装与升级

1. 完全退出游戏，下载 [Dragonflight.zip](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.3/Dragonflight.zip)。升级前备份 `WTF` 和旧插件目录，再将旧插件移出 `AddOns`。
2. 将解压出的 `Dragonflight` 放入 `Interface\AddOns`，确认目录内直接可见 `Dragonflight.toc`。
3. 在角色选择页启用「巨龙时代」。首次进入游戏可选择布局，或跳过向导保留原布局。

**Fix 用户**　普通版和 Fix 版共用一个安装包。原目录为 `Dragonflight-Fix` 时，将新文件夹改回同名。只安装一份。[升级与回退指南](docs/upgrade.md)

## 界面图集

### 三套布局

输入 `/dfsetup` 预览经典旧世、巨龙时代和紧凑布局。切换布局保留字体、快捷键和功能开关，共用档案的角色会同步更新。

![巨龙时代布局居左，经典旧世与紧凑布局居右](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/setup-layouts.webp)

### HUD 编辑

脱战后输入 `/dfedit`，拖动框体并保存。按住 **Alt** 拖动可临时关闭吸附。

![HUD 编辑网格、目标框体设置和鼠标提示预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/hud-edit.webp)

### 技能提醒

脱战后输入 `/dfalerts`，右键点击技能添加提醒。下图以「撕裂」冷却结束时的声音和闪光为例。

![为撕裂设置低沉撞击声和金色流光](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/skill-alerts.webp)

### 拾取与团队投骰

在「背包与拾取 → 拾取与投骰」切换掉落和投骰预览。投骰行在物品名下方标明拾取绑定或装备绑定。

![拾取窗口、战利品列表和两种绑定类型的投骰预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/loot-roll.webp)

<details>
<summary><strong>战斗、团队与动作条</strong>　3 张</summary>

团队框架支持 5 人小队和 40 人团队预览。开启模拟战斗可检查仇恨提示和治疗预读。输入 `/dfbind` 可为同一动作按钮绑定两个按键。

![团队框体尺寸和间距设置，以及小队与团队预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/raid-settings.webp)

![模拟战斗中的团队血条、敌方姓名板、护盾和施法打断](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/combat.webp)

![主动作条样式与双键绑定窗口](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/action-settings.webp)

</details>

<details>
<summary><strong>世界地图与任务日志</strong>　2 张</summary>

按 **M** 打开地图，按住 **Alt** 并左键点击空白处标记目的地。安装 pfQuest 且有匹配数据时，可从任务日志定位任务区域。

![菲拉斯可接任务与任务区域](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/map.webp)

![东瘟疫之地任务日志与菲拉斯任务区域高亮](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/quest-log.webp)

</details>

<details>
<summary><strong>角色、法术书与天赋</strong>　3 张</summary>

按 **C** 查看属性和装备等级，按住 **Shift** 悬停比较装备。法术书支持跨分类搜索，天赋规划可保存 20 套方案。

![装备等级、角色属性、套装与称号](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/equipment.webp)

![搜索技能并查找对应的动作条按键](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/spellbook.webp)

![战士当前天赋与规划方案对照](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/talents.webp)

</details>

<details>
<summary><strong>专业、背包与银行</strong>　3 张</summary>

制作面板显示材料缺口。背包支持组合、分类和独立显示。开启库存快照后，可查询其他角色上次访问银行时的库存。

![工程学配方、产量与材料缺口](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/crafting.webp)

![组合背包、分类收纳与跨角色库存](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bags.webp)

![背包整理菜单、出售保护与银行快照](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/bag-menu.webp)

</details>

## 常用命令

| 命令 | 功能 |
| --- | --- |
| `/dfui` | 打开设置，搜索选项或管理档案 |
| `/dfsetup` | 预览布局或导入配置 |
| `/dfedit` | 编辑 HUD |
| `/dfbind` | 设置或查找快捷键 |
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
