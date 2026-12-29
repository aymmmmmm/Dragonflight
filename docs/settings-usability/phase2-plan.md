# 设置界面减负 · 第二期整体方案

基线：分支 `settings-declutter`，提交 `3dfe517`。本文件供执行代理与验收人共同使用。
设计稿：画布「DFUI 配置界面减负设计稿」01–11 屏；逐键去向见同目录 `triage.csv`。

## 1. 目标

把设计稿里尚未实现的部分全部落地，仍然满足三条底线：

1. 功能齐全：699 项设置在新界面里全部够得到（`tests/ui_delivery.lua` 持续通过）。
2. 配置不变：不新增、不改名、不删除任何配置键，不改写玩家已存的值。
3. 完整视图不变：「显示全部设置」视图的控件与排列保持现状，所有新界面只在「只看常用」视图（`DFUI_CUR_PROFILE.__simple`）或新入口里生效。

## 2. 所有工作包共同遵守的规则

- 运行环境是 WoW 1.12 / Lua 5.0：不能用 `#`、`%` 取模、`string.gmatch`、`select`、`goto`、整除、位运算库；用 `table.getn`、`math.mod`、`string.gfind`。不能用 1.12 没有的 API。
- 新增的每一条玩家可见文字都要有八种语言（zhCN、enUS、zhTW、deDE、frFR、esES、ruRU、koKR），沿用 `data/ui_locale.lua` 里 `add(...)` 的写法，但写到本工作包自己的新 locale 文件里，不改 `data/ui_locale.lua`。
- 只改「文件归属」里列给自己的文件。需要动共享文件（两份 `.toc`、`docs/p0-modules.md`、`tests/run_settings_v2.py`）时只允许追加行，并在交付说明里列出追加了什么。
- 不提交、不推送、不切分支；不访问主仓库目录 `Interface/AddOns/Dragonflight`、`HANDOFF.md`、`WTF`；不启动游戏、不调用任何浏览器。
- 每个工作包新增一个测试 `tests/ui_<名称>.lua`，写法参照 `tests/ui_tiers.lua`，按退出码判定。
- 自测命令（`$L` 为验收人给出的 Lua 5.0.3 路径，输出目录放在系统临时目录下的新目录）：
  - `$L tests/ui_<名称>.lua <语言> 1.0 orbs`，八种语言各跑一次；
  - `$L tests/ui_tiers.lua zhCN 1.0 orbs`、`$L tests/ui_delivery.lua zhCN 1.0 orbs`；
  - `python3 tests/run_settings_v2.py $L <新目录> --regression`；
  - `python3 tests/run_presets.py $L <不存在的新目录>`。
- 交付说明写到 `docs/settings-usability/wp-<字母>-report.md`：改了什么、与本方案的差异、自测结果原文、没做到的部分、只能实机确认的部分。做不到的不要硬做，写明原因。

## 3. 工作包

### 第一波（四个并行，文件互不重叠）

#### A 组合控件

设计稿 08。把 53 组合并行（`data/settings_tiers.lua` 的 `SettingRows`）中剩余的组做成同行组合控件。

- 新数据文件 `data/settings_combos.lua`：逐组声明控件类型与取值映射。三种类型：
  - `multi` 多选下拉：成员全是互不影响的开关。下拉文字列出已开成员的短名，超过 3 个显示「已选 N 项」。菜单点选不关闭。若组内有一个成员是其余成员的前置开关，它作为行首勾选框，其余进菜单。
  - `format` 格式下拉：几个开关合起来只有几种结果。每个选项是一组「键 = 值」。当前值对不上任何选项时，这一行退回现有的「+ 相关设置」展开方式。
  - `tier` 档位：带滑块或阈值的整组。每档是一组固定值，取自现有默认值与 `data/presets.lua`、`data/expedition.lua` 中出现过的值；对不上时显示「自定义」并可展开原控件。
- 行名换成 `triage.csv` 的「新行名称」，只在组合控件生效时替换。
- 每组归哪一类以设计稿 08 为起点，但以代码里成员的真实控件类型和依赖关系为准；归不进三类的保持展开方式并在报告里列出。
- 已做的 4 组「开关 + 下拉」保持不变。窗口窄（`W:Pair` 的现有条件）时全部退回展开方式。
- 文件归属：`modules/gui/workspace.lua`、`modules/gui/tools.lua`、新建 `data/settings_combos.lua`、`data/combo_locale.lua`、`tests/ui_combos.lua`。
- 验收：每个组合控件逐选项切换，断言各成员键写入了映射值并触发回调，恢复后与初值一致；制造一个对不上的取值，断言退回展开方式且没有任何键被改写；`ui_delivery` 仍为 699 项可达。

#### B 编辑模式各框体面板

设计稿 11 与 03。让 `triage.csv` 中「去向 = 移到编辑模式」的 162 项能在编辑模式里点框体后调整。

- 新数据文件 `data/edit_panels.lua`：框体 → 行 → 成员键。一行对应多个键时，行上是总控，可展开逐项调。
- 复用 `modules/frames/frames.lua` 现有的上下文面板（`E:Context`）与草稿机制：改动即时预览，保存一起生效，取消一起还原。不得绕过草稿直接写配置。
- 面板增加「打开设置页」按钮，回到该框体对应的设置页，草稿保留。
- 现有滑块（整体大小、按钮大小与间隔、每行数量、施法条宽高）保持可用，位置与排版不得重叠；面板放不下时允许面板内滚动或分两列，但不允许遮住被编辑的框体。
- 文件归属：`modules/frames/frames.lua`、新建 `data/edit_panels.lua`、`data/edit_panel_locale.lua`、`tests/ui_edit_panels.lua`。
- 验收：对每个已加载的框体，面板行数与 `data/edit_panels.lua` 一致；改一行后取消，全部成员键回到初值；改一行后保存，成员键为新值并触发回调；`tests/ui_edit_modes.lua` 仍通过。测试夹具里没有的框体在报告里列出。

#### C 首次进入选方案

设计稿 04。把安装向导的欢迎页做成一屏：三张方案卡片（巨龙经典、巨龙远征、紧凑布局）加职责选择（坦克、治疗、近战、远程、PvP），「看看会改什么」进入现有差异预览，「应用」走现有应用流程。

- 卡片要点文字必须由预设数据生成或与 `data/presets.lua`、`data/expedition.lua` 的实际取值一致，不得写与数据不符的描述。
- 首次安装时自动拾取、修理、卖灰、自动攻击等保持默认关闭（现有行为）。
- 保留「跳过，保持现在的界面」。现有向导的其余步骤仍可从卡片屏进入，不删除。
- 文件归属：`modules/gui/installer.lua`、`modules/gui/installer_view.lua`、新建 `data/installer_locale.lua`、`tests/ui_installer_cards.lua`；`data/presets.lua`、`data/expedition.lua` 只读。
- 验收：三张卡片分别选择后，预览里的差异与对应预设数据一致；应用后配置等于「预设 + 职责层」；跳过不改任何键；`tests/ui_presets.lua` 与 `run_presets.py` 仍通过（它们按行号点击向导，改了行号要同步改测试并在报告里说明）。

#### D 完整姓名板页

设计稿 09。完整姓名板的 116 项在「只看常用」视图下收成：10 行常用、「大小与位置」「更多选项」「单独配色与字体」三条折叠线，折叠线可展开到原控件。

- 分级取自 `triage.csv`（姓名板相关行的「去向」「新行名称」）。
- 保留现有的「草稿 → 查看差异 → 应用」流程，不改成立即生效（这一点设计稿的建议未获确认）。
- 「大小与位置」行提供进入编辑模式并选中姓名板样例的按钮（调用 `DFUI.Interaction:OpenAt`，框体不存在时不显示按钮）。
- 文件归属：`modules/gui/plate_search.lua`、`modules/gui/plate_locale.lua`、`data/plate_settings.lua`、新建 `tests/ui_plate_tiers.lua`。
- 验收：只看常用下首屏行数不超过 12；116 项逐项可达（展开后可见、可改、进入草稿）；完整视图与现在逐项一致；现有 `tests/plate_*.lua`、`tests/ui_plate_font.lua` 仍通过。

### 第二波（第一波合并后，两个并行）

#### E 文字与缩放页与全局外观

设计稿 10。新增入口「文字与缩放」，四行全局外观（界面深色强度、框体染色、强调色、界面字体）加文字与窗口、配色。

- 「跟随」不改运行时读取逻辑：全局行写入时，把值写到所有处于跟随状态的成员键；某个成员键与全局值不同即视为「单独设置」。右侧显示「N 处跟随 · M 处单独设置」，可逐条恢复跟随。
- 成员清单取自 `triage.csv` 中「去向 = 跟随全局外观」的 52 项。值域不一致（例如一个是百分比、一个是开关）的成员不纳入跟随，在报告里列出。
- 文件归属：新建 `modules/gui/global_look.lua`、`data/global_look.lua`、`data/global_look_locale.lua`、`tests/ui_global_look.lua`；`data/settings_groups.lua`、`data/settings_tiers.lua`。导航入口需要改 `modules/gui/workspace_v2.lua` 时，只在报告里给出要加的行，由验收人合入。

#### F 首页、对象页与搜索

设计稿 01、02、05。

- 首页「最近修改」逐条撤销：每条显示旧值 → 新值和「撤销」。
- 对象页分页签：入口首页不再把其余分页的常用项排成长列表，改为页内分页签（玩家、目标、宠物…），每签只显示该对象的常用行与折叠线。
- 搜索结果里直接改：结果行带原控件，上级开关一并列出，搜索时预览不关闭。
- 文件归属：`modules/gui/workspace_v2.lua`、`modules/gui/workspace_actions.lua`、新建 `data/home_locale.lua`、`tests/ui_home_search.lua`。

## 4. 验收流程（验收人执行）

1. 逐包检查改动只落在归属文件内，阅读全部差异。
2. 逐包运行其新测试（八种语言）、设置回归、预设回归、`ui_delivery`。
3. 按 A → D → B → C 顺序合入 `settings-declutter`，每合一包重跑设置回归与预设回归；再做第二波。
4. 全部合入后跑 `run_p1_regression.py` 与 `run_p0.py --groups boot combat storage settings`。
5. 离线通过不等于实机通过；每包报告里的「只能实机确认」汇总进 HANDOFF。
