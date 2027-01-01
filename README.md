# DFUI 2.3 · 巨龙时代界面

为 Turtle WoW 1.18.1 设计的经典旧世界面插件。头像、动作条、地图和角色面板沿用巨龙时代 10.1 的风格。基础功能可独立使用，部分增强信息依赖客户端或可选插件。

[安装与升级](#安装与升级) · [从 2.2 升级的变化](docs/changes-2.3.md) · [查找设置](docs/settings-guide.md) · [布局与导入](docs/p1-presets.md) · [常用命令](#常用命令) · [反馈问题](https://github.com/aymmmmmm/Dragonflight/issues)

## 2.3 更新亮点

- **技能冷却结束提醒**　脱战输入 `/dfalerts`，选择技能、物品或光环，设置倒计时、声音和闪光。新角色默认关闭，启用后可在小地图旁用怀表一键开关。
- **直接在画面上排版**　输入 `/dfedit`，选中组件调位置、大小和外观。拾取、团队投骰和鼠标提示都有样例可看。
- **找出适合当前角色的新功能**　输入 `/dfui`，在「概览 → 本版新增」点「定位」。试试区域推荐等级、最低装备耐久或重要增益条。

## 安装与升级

**首次安装**　完全退出游戏。解压 `Dragonflight.zip`，将其中的 `Dragonflight` 文件夹放进游戏目录的 `Interface\AddOns`。确认 `Dragonflight.toc` 直接位于这个文件夹内。启动游戏，在角色选择页启用「巨龙时代」。

**已有配置**　先备份 `WTF` 和旧插件目录，把旧插件移出 `AddOns`。解压新包，沿用原来的目录名。原来使用 `Dragonflight-Fix` 的玩家，把新文件夹改为 `Dragonflight-Fix` 后再放回去。只装一份。详见[升级、自检与回退](docs/upgrade.md)。

**获取版本**　[下载 DFUI 2.3 安装包](https://github.com/aymmmmmm/Dragonflight/releases/download/v2.3/Dragonflight.zip) · [更新说明与校验文件](https://github.com/aymmmmmm/Dragonflight/releases/tag/v2.3)。普通版和 Fix 版共用此安装包。[主分支源码](https://github.com/aymmmmmm/Dragonflight/archive/refs/heads/main.zip)会随开发变化，解压后的 `Dragonflight-main` 需要改成上面对应的目录名。

## 第一次进入游戏

输入 `/dfsetup` 可重新打开安装向导。左侧选择布局，右侧查看完整示意图。无需选择职业或职责。

| 布局 | 玩家和目标 | 队伍与施法条 |
| --- | --- | --- |
| 经典旧世 | 左上角并排 | 队伍在左侧纵排，施法条在动作条上方 |
| 巨龙时代 | 画面中部左右分列 | 队伍靠左纵排，施法条在两头像之间 |
| 紧凑布局 | 底部主动作条两端 | 队伍在上方横排，施法条位于队伍与动作条之间 |

![安装向导中的三种布局预览，左侧是巨龙时代，右上是经典旧世，右下是紧凑布局](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/setup-layouts.webp)

点「应用布局」后，取消勾选想保持原位的项目，再点「确认并重载」。只想继续用原来的位置，可在首次安装时选「跳过」。**切换布局保留功能设置、字体和快捷键。** 共用同一档案的角色会看到布局变化。

已有分享码时直接选「导入配置」。导入可能更改功能，请先查看应用范围和具体差异。只想挪动头像或动作条时，使用安装向导的布局选项或 `/dfedit`。

## 找到要改的设置

输入 `/dfui`。全新账号默认打开「常用」，已有用户保留显示偏好。点击「全部」可浏览完整选项。两种视图使用同一份配置，切换时不会开关功能。

- **知道名称**　直接搜索「治疗预读」「自动攻击」「主动作条」或「导入配置」。搜索覆盖两种视图，点返回可回到刚才的位置。
- **想逐页浏览**　打开左下角「设置目录」，按分类查找，或点「逐项查看」。本版有 14 个分类和 695 项设置。HUD 组件全部加载时，目录有 72 页。搜索或收藏可直接定位到对应的 HUD 控件。
- **经常调整**　将设置加入收藏，首页优先显示收藏，其余位置继续展示常用项。
- **已有其他插件**　输入 `/dfnative` 查看接管情况。在「模块与扩展」中调整对应功能，按提示重载。

## 第一次调整界面

1. **选模块**　输入 `/dfui`，在「模块与扩展」里选择要用的功能，按提示重载界面。想保留现有插件时，先用 `/dfnative` 查看哪些功能已由它们接管。
2. **摆位置**　脱战后输入 `/dfedit`，或同时按一下 **Ctrl + Shift + Alt**。拖动浅蓝色框体，按住 **Alt** 拖动可临时取消吸附。满意后点「保存」。想找回上次的布局，可在「我的布局」里选「恢复上一版」，预览后再保存。
3. **设按键**　输入 `/dfbind`，指向动作条按钮或搜索技能名。选中第一键或第二键，按下想用的键，核对原有绑定后保存。也可以输入键名，反查它现在绑定了什么。
4. **试效果**　在「团队框架」里切换单人、5 人和 40 人样例，勾选「模拟战斗」检查仇恨提示和治疗预读。脱战后输入 `/dftest` 连播 29 项动画，输入 `/dftest new` 看本批 6 项，点「战斗演示 · 4」查看施法、护盾等效果，按 Esc 结束演示。

**找不到设置时，先搜对象。** 比如「头顶血条大小」调姓名板，「玩家血条大小」调自己的头像框体。想恢复某个选项，先查看「最近修改」，再按该项提供的操作撤销或恢复默认值。

**同一套样式不用反复调。** 在单位光环或附加动作条的预览里点「复制样式」，切换到另一个对象，再点「应用样式」并确认。

[编辑模式与快捷绑定](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/interaction-modes.md) · [设置搜索与预览](docs/settings-guide.md#同页预览) · [姓名板预设](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/native-plates.md)

## 主要功能

图片和专题文章需联网查看。截图展示功能，具体位置以当前布局为准。

![DFUI 巨龙时代，战士在野外战斗时的目标姓名板、攻击计时和动作条](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/dragonflight.webp)


### 按自己的习惯调整界面

**编辑 HUD**　输入 `/dfedit`，点一下浅蓝色框体就能看到它的设置。下图选中了「目标框体」，可以调整大小、选择是否保持对称，也可以单独编辑增益、减益和目标施法条。

![HUD 编辑模式、目标框体设置，以及选中的目标和鼠标提示样例](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/hud-edit.webp)

**团队框架**　输入 `/dfui`，打开「团队框架」。调好宽度、高度和间距后，切换 5 人和 40 人预览，看同一套布局在小队和团队里是否都清晰。勾选「模拟战斗」可检查血量变化和仇恨提示。

![团队框架的尺寸与间距设置、5 人小队和 40 人团队预览](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/raid-settings.webp)

**动作条与快捷键**　在「动作条」里预览主动作条的外观。脱战后输入 `/dfedit` 调整位置，再输入 `/dfbind`，指向技能按钮，按下想用的键并保存。详见[第一次调整界面](#第一次调整界面)。

![两种主动作条外观与快捷绑定窗口，可为同一按钮设置两个按键](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/action-settings.webp)

### 在地图上找任务，沿途标记目的地

按 **M** 打开世界地图，右侧可搜索任务、查看进度和切换追踪。下图展示了菲拉斯的任务区域和可接任务列表。

![菲拉斯地图上蓝色轮廓标出的任务区域，右侧为可接任务列表](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/map.webp)

在[任务日志](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/questlog-v2.md)中选中任务，可以查看目标、经验和奖励。装有 pfQuest 且有匹配数据时，点击「在地图上查看」可高亮目标区域。手动标点和查看任务进度可独立使用。

![左侧为东瘟疫之地的任务日志和目标进度，右侧为菲拉斯的任务区域高亮示例](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/quest-log.webp)

- **标记目的地**　在[世界地图](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/worldmap-panel-design.md)空白处按 **Alt + 左键** 标点。开启标点追踪后，小地图会显示同一大陆上标点的方向和直线距离。
- **给队友发坐标**　按住 **Shift** 左键点击地图顶部的菱形按钮，把标点坐标填入聊天框。右键点击该按钮可清除标点。
- **提前看地形**　在地图「筛选」里勾选「显示未探索区域」，可以先看清道路和山脉，角色的探索进度保持不变。

### 技能提醒与重要增益

脱战后右键点击小地图旁的怀表，或输入 `/dfalerts` 打开[技能提醒](docs/skill-alerts.md)。想看技能还要等多久，可添加冷却图标。想听到提示，可在「冷却结束」时播放声音。规则按角色保存。

![右键点击技能添加提醒。以撕裂为例，展示冷却结束时的声音与视觉提醒设置](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/skill-alerts.webp)

在 `/dfui` 中搜索「重要增益条」并开启，按住 **Alt** 左键点击独立增益栏里有时限的增益，最多追踪三个。再次点击可取消追踪。

### 识别战斗目标，照看小队和团队

**认准当前目标。** [姓名板](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/native-plates.md)默认使用完整模式，新配置采用「巨龙经典」预设。当前目标的血条带白边，减益显示在名字上方。输入 `/dfplates`，可在「预设与样式」中对比坦克、输出、治疗和 PvP 预设，再选择要应用的部分。

![模拟战斗预览，左侧为 40 人团队和第 2 小队，右侧为敌方姓名板、护盾和施法打断](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/combat.webp)

**组队时看谁需要治疗或驱散。** [团队框架](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/raid-unification.md)最多显示 40 人，可按小队排列，提示谁正被攻击、谁身上有可驱散的效果。「八向光环」可标出缺少指定增益的队友。启用治疗预读模块后，还能看到治疗和复活预读。装有 Clique 的玩家可启用点击施法。

**安排自己的战斗信息。** [单位框架](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/auras-implementation.md)可分别调整玩家、目标、目标的目标、焦点、宠物和小队的显示。玩家与目标的施法条可单独调整，增益和减益可以分行。

**把常用技能放在顺手的位置。** [动作条](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/actionbars-design.md)包括主条、四条附加栏、宠物栏和姿态栏。技能超出距离时可变色，按钮上可显示冷却倒计时和材料数量。还可选择显示连击点。在 HUD 编辑模式中，拖动一侧狮鹫可以同时调整两侧装饰的位置，滚轮可调大小。载入布局副本保留当前功能开关，调整小队光环不会自动开启增强模式。

**打完看明细。** 输入 `/dfmeter` 打开[战斗统计](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/combat-meter.md)，最多可同时打开三个窗口，分别看伤害、治疗和承伤。还可切换到打断、驱散、死亡或实时仇恨。点击排行查看技能明细，**Shift + 点击**可固定。窗口设置按角色保存，重载界面或退出游戏会清空战斗记录。

### 角色面板与装备管理

按 **C** 查看装备等级和角色属性。展开右栏，可在[装备管理器](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/character.md)中保存当前套装，也可以切换到称号页。

![角色面板展示装备等级和属性，右侧分别为已穿戴的套装和称号列表](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/equipment.webp)

- **比较装备**　按住 **Shift** 悬停装备，查看[替换前后的属性变化](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/itemcompare-plan.md)。绿色表示增加，红色表示减少。只计算固定属性，套装联动、天赋和触发效果需另行考虑。还可查看[物品等级、附魔和宝石](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/iteminfo.md)。
- **切换套装**　双击套装即可穿戴，拖到动作条可创建或复用角色宏。不想更换的部位可以忽略。

### 法术书与快捷绑定

在[法术书](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/panel-learning-states.md)顶部输入技能名，可跨分类搜索。指向已放上动作条的技能，对应按钮会高亮。想反查某个按键绑定了什么，点击底部的「快捷绑定」，在「查找按键」里输入键名。

![法术书跨分类搜索、按技能或按键查找动作条位置，以及第一键和第二键的绑定窗口](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/spellbook.webp)

### 天赋规划

在天赋页切到「规划」，可以模拟加点，最多保存 20 套方案，不消耗实际天赋点。

![战士当前天赋与规划界面对照，规划页可模拟分配 51 点并切换方案](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/talents.webp)

### 制造面板与材料追踪

在[制造面板](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/panel-recipe-status.md)左侧搜索或筛选配方，选中后在右侧查看产量和材料缺口。图中的「绿色焰火」一次制作 3 个，还缺 1 份烈性火药和 1 份重皮。

![工程学制造面板，左侧为配方列表，右侧显示绿色焰火的材料缺口、追踪配方选项和制作数量](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/crafting.webp)

开启「分享配方材料」后，先打开聊天输入框，再按住 **Shift** 左键点击配方，可把一份配方需要的材料和数量填进草稿，核对后自行发送。

右键点击配方可收藏。关闭聊天输入框后，按住 **Shift** 左键点击配方可追踪材料，用同样的操作点击材料可查找来源配方。

### 整理背包，查询其他角色的库存

[背包和银行](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/inventory.md)支持组合、分类或独立显示。打开背包管理菜单，可以合并堆叠物品、排除不参与整理的包位，或指定各类物品放进哪个包。

![组合背包、按类型收纳选项，以及银叶草在背包和银行中的库存数量](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/bags.webp)

启用库存快照后，鼠标指向材料即可查看各角色的存量。输入 `/dfbags bank` 可查看银行快照。**快照只供查询，银行数量以该角色上次访问银行时为准。**

![背包管理菜单、按包位设置出售保护，以及只读的银行库存快照](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/6f9a168f6f07d93cbb1cea0867de860255b39ca6/docs/images/bag-menu.webp)

- **防止误卖**　用「包位出售保护」保护整包物品。「整理排除」只跳过整理和合堆，仍允许出售。想手动卖灰色物品，可在「背包与拾取 → 交易与商人」开启出售按钮，保持自动出售关闭。
- **批量寄信**　一次最多添加 12 组物品，每组单独寄一封，逐封收取邮资。寄出前请核对收件人。
- **日常辅助**　在「辅助功能」里可分别设置自动修理、自动出售灰色物品、快速标记和战斗提醒。自动投骰可按物品品质指定规则，想自己决定的品质选「手动」。

### 拾取与团队投骰

在「背包与拾取 → 拾取与投骰」的实时预览里，点左右箭头切换「掉落」和「投骰」。物品名下方显示绑定类型。要调整窗口位置，输入 `/dfedit`，打开「所有框体」并搜索「拾取」，分别选择「拾取窗口」或「投骰窗口」。

![游戏内预览。左侧调整拾取窗口，中间显示战利品，右侧对比拾取绑定和装备绑定的投骰行](https://raw.githubusercontent.com/aymmmmmm/Dragonflight/v2.3/docs/images/loot-roll.webp)

**自动拾取**　在同一设置页选择拾取方式和拾取绑定确认范围。选择「手动拾取」可同时关闭 DFUI 和 SuperWoW 的自动拾取。

### 社交面板，找队友和管理团队

想再约上次一起打副本的人？打开[社交面板](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/social-panel-design.md)，在「好友」页切到「最近队友」。启用后最多记录 40 人，出现在列表里的玩家可能已经离线。

- **好友**　给常组队的好友加星标置顶，或写下备注。搜索时既能输入角色名，也能输入备注里的关键词。
- **查找**　组合职业、等级和地区条件筛选玩家。点击表头排序，右键点击地区表头可改看种族或公会。
- **[公会](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/guild-panel-design.md)**　按姓名、官阶或公开注释搜索成员。切到「公会状态」可查看官阶、注释和最后上线时间。
- **团队**　在八个小队中查看最多 40 名成员。点击职业图标高亮对应成员，有权限时可拖动成员调整分组、发起准备确认。

### 聊天和战场

聊天窗口支持时间戳、频道缩写、职业色、网址复制和角色聊天历史。[战场排队](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/battlegrounds.md)时，鼠标指向小地图战场按钮可查看等待时间，进场后计分板会高亮你所在的那一行。

## 常用命令

命令随对应模块加载。模块已关闭时，请先在「模块与扩展」中启用并重载。

| 命令 | 用途 |
| --- | --- |
| `/dfui` | 打开或关闭设置面板 |
| `/dfalerts` | 脱战打开[技能提醒](docs/skill-alerts.md)，选择技能、物品或光环，配置图标、计时条和声光提醒。按角色保存，默认关闭。 |
| `/dfsetup` | 打开安装向导，预览布局或导入配置 |
| `/dfedit` · `/dfbind` | 编辑界面布局、设置动作条快捷键 |
| `/dfplates` | 打开完整姓名板编辑器。使用基础模式时，先在「施法与姓名板」将「姓名板模式」改为「完整」并重载。 |
| `/dftest` | 脱战时按顺序播放 [29 项动画](docs/motion.md)，`/dftest new` 单看本批 6 项，`/dftest batch2` 回看上一批 11 项，播完自动关闭。点左上角可切换到原来的 4 项战斗演示。`/dftest 1` 至 `/dftest 4` 选段，Esc 或 `/dftest stop` 关闭。进入战斗时自动退出。 |
| `/dfnative` | 查看原生增强功能、冲突暂停项和第三方插件接管情况 |
| `/dfbags combined` · `/dfbags grouped` · `/dfbags separate` | 切换组合、分类、独立背包 |
| `/dfbags stock` · `/dfbags bank` · `/dfbags status` | 查看背包快照、银行快照或背包搜索状态 |
| `/dfmeter` · `/dfmeter edit 1` · `/dfmeter add` | 显示统计、用模拟数据编辑 1 号窗口、新建窗口 |
| `/si` · `/si target` | 查看自身装备或观察选中的玩家。已安装 S_ItemTip 时沿用其命令 |
| `/dfgb` | 仅在本地预览公会战斗播报，无需开启播报或模拟模式。 |
| `/dfbuff` | 查看已追踪的重要增益，`/dfbuff clear` 清空追踪列表 |
| `/dfbuffcheck` | 打开诊断页并检查光环 |
| `/dftrainer rescan` | 在职业训练师窗口打开时重新采集可学习的法术 |

## 兼容性与排错

DFUI 可独立运行，无需额外安装插件或 DLL。在设置中搜索「插件冲突」，可查看受影响的选项。鼠标悬停可查看恢复方法，也可输入 `/dfnative` 查看接管情况。

| 现象 | 检查方法 |
| --- | --- |
| 插件列表中找不到 Dragonflight | 确认 `Dragonflight` 或 `Dragonflight-Fix` 文件夹直接放在 `Interface\AddOns` 下，然后完全退出并重启游戏。 |
| 设置已打开，仍看不到背包、姓名板或团队框架 | Bagshui 可接管背包，ShaguPlates 或 pfUI 可接管姓名板。检查 NotGrid 和 ShaguTweaks-extras 的团队框架是否仍在运行。 |
| 目标读条带 `~`，部分光环没有倒计时 | `~` 表示估算。普通客户端可能缺少施法和光环事件，无法确认持续时间时会省略计时。SuperWoW 可补充部分事件和单位信息。 |
| 提示框没有距离 | 需要 UnitXP 提供可用的距离接口。部分版本缺少该接口，开启开关后也不会显示。 |
| 法术书缺少未学技能 | 先访问职业训练师。未学列表依赖已采集的记录，达到所需等级后仍需向训练师确认其他条件。 |
| 客户端提示界面占用的内存超过上限 | 请先记录原来的内存限制，按客户端提示调整，并检查其他插件的占用。 |
| 战斗统计没有仇恨排名 | 仇恨需要组队、选中战斗中的敌对目标并收到服务器数据。窗口隐藏时可输入 `/dfmeter`。 |

遇到问题时，请在「诊断」中查看首条报错。提交 [Issue](https://github.com/aymmmmmm/Dragonflight/issues) 时附上客户端版本、插件来源、已启用的相关插件、复现步骤和截图。请遮挡账号信息。

## 开发与验证

- [普通版清单](Dragonflight.toc) 和 [Fix 清单](Dragonflight-Fix.toc) 列出模块顺序、可选依赖与账号及角色存档。[文档索引](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/INDEX.md)收录各模块的使用说明、设计记录和验收范围。另见[原生增强清单](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/native-acceptance.md)。
- [离线回归](https://github.com/aymmmmmm/Dragonflight/blob/main/tests/run_native.py) 使用模拟游戏接口，覆盖八种语言环境的专项测试、中英文界面与字号组合。真实团本性能、服务器回包和客户端渲染仍需游戏内验证。

[版本封装与验收流程](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/release-workflow.md)供维护者使用。GitHub 下载的源码 ZIP 不包含 `tests/`。运行测试请用 Git 克隆仓库，准备 Python 3 和 Lua 5.0.3，在仓库根目录执行以下命令。将示例路径换成本机的 Lua 可执行文件路径。

```sh
python -B tests/run_native.py /path/to/lua-5.0.3
```

[内置数据及来源](https://github.com/aymmmmmm/Dragonflight/blob/main/docs/native-data.md) · [第三方许可](licenses/)

## 项目成员

- **作者**　[anym](https://github.com/aymmmmmm)
- **测试**　[marcoatbath](https://github.com/marcoatbath)
