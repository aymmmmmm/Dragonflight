# 工作包 A 交付说明

## 交付范围

只实现「只看常用」中的组合行。53 个 SettingRows 组中，31 组新增 33 行组合控件，覆盖 86 个原有设置 ID。原有 4 组开关与下拉配对不变，其余 18 组保留原入口。普通页、入口首页附带的其他分页均使用同一渲染路径。精确定位、完整视图和展开后的逐项控件沿用原路径。

**工作树的共享文件没有改动。两份 TOC 合入前，游戏仍会使用原来的展开方式。** 新测试在缺少清单条目时自行加载两份数据。另在系统临时目录的独立副本里按下文模拟合入，实际校验清单加载、文件登记和回归。

| 文件 | 变更 |
| --- | --- |
| `data/settings_combos.lua` | 按实际页内成员及顺序声明多选、格式及档位。选项只映射现有 ID。 |
| `data/combo_locale.lua` | 57 组八语文案，沿用 `add(...)`，通过独立查找函数复用已有译文，不覆盖全局同名文字。 |
| `modules/gui/workspace.lua` | 组合行与原配对共用宽度条件。行名取自 triage.csv，左侧加号展开全部原控件。未匹配、被接管、外部前置不满足、待重载或缺少控件时保留原入口。 |
| `modules/gui/tools.lua` | 给现有下拉增加可选的逐项勾选判断。多选在原菜单更新勾选、短名和计数，普通单选保持原提交行为。 |
| `tests/ui_combos.lua` | 操作实际菜单项和总开关，检查变更值、每个变更键的回调次数与参数、不变键零写入、恢复、确认与取消、菜单状态、完整视图和回退。 |

## 映射与方案差异

编号为 `data/settings_tiers.lua` 的 `rows` 顺序。用指定 Lua 导出组合成员，用 Python 按「设置 ID」比对 `triage.csv` 的「新行名称」。结果原文如下。

```text
PASS triage 86 keys 31 groups 33 rows
format [9, 12, 13, 15, 21, 22, 32, 37, 40, 41, 44, 45, 47]
multi [2, 3, 4, 10, 18, 20, 31, 33, 34, 35, 39, 42, 43, 48, 49, 52, 53]
tier [17, 52]
unchanged [1, 5, 6, 7, 8, 11, 14, 16, 19, 23, 24, 25, 26, 27, 28, 29, 30, 36, 38, 46, 50, 51]
```

- **多选 18 行**。玩家与目标的 `textShow` 是行首勾选框，其余成员进菜单。普通点选不关闭，零项显示「无」，一至三项列短名，超过三项显示数量。启用自动接受或交还任务时沿用原确认框，确认框会关闭菜单。取消不改值。
- **格式 13 行**。按整组精确匹配。例如背包按钮关闭且仍保留悬停偏好时，保留原展开行。测试比较展开、收起前后的整份模拟 `tempDB`。仅在主动选中映射后写入有变化的键。
- **档位 2 行**。第 17 组玩家特效只有默认组合，战斗与休息开关均开，速度和不透明度均为 1。第 52 组的界面分页只有默认红色边框开启、阈值 70%。`data/presets.lua` 和 `data/expedition.lua` 没有给这些键提供其他档位，未自行拟定强弱值。非默认组合显示「自定义」，按加号逐项编辑，选择默认档可回到整组默认值。
- **跨页分开处理**。第 35 组按下方和侧边两页各做一个多选。第 52 组的辅助警报四项做多选，界面红框与阈值另做档位。两页之间不互写。
- **原控件入口**。组合行左侧的加号展开后显示原行名、逐项收藏、单项恢复及其余控件。窗口 `narrow` 或 `listWidth < 478` UI 单位时沿用「+ 相关设置」。组合菜单使用 `GuardChoice`、`Write`、`Sync` 和依赖刷新。菜单写入使用工作区原有批处理标志，避免逐键刷新关闭菜单或产生只撤销最后一键的记录。未新增整组撤销，批处理期间也不生成单项撤销，逐项编辑可用展开入口。
- **依据**。工作树内未见设计稿 08 的独立画布。按计划文字、分流表、运行时控件、模块实际读值和前置关系分类。没有新增配置键、改动档案格式、改变战斗模块事件或加入外部依赖。

### 保留原入口的组

| 编号 | 行名与保留原因 |
| --- | --- |
| 7、8、38、46 | 治疗预读、职业增益、球体数值、时间戳。保留已有四组开关和下拉。测试遍历入口及分页，配对出现 8 次。 |
| 1 | 护盾吸收显示。吸收段独立，文字开关还控制格式下拉与缩写，无法用独立多选表达。 |
| 5 | 团队框架样式。巨龙样式和绿色生命条分属「团队」「状态」两页，各页实际只有一个成员。 |
| 6 | 小队使用团队框架。宠物跟随小队模式，隐藏原小队框还影响团队框架显示时的行为。没有将其当作小队模式的子开关，避免切换时连带改变原框体可见性。 |
| 11、14、16、19 | 宠物、小队、玩家、目标的增益与减益。增益、减益各有计时开关，减益转圈还依赖计时。没有单一总开关，简化成几种显示方式会覆盖计时偏好。 |
| 23–30 | 仇恨变色、减益图标、头顶施法条、敌友显示方式、施法条范围与高亮、生命值文字、目标强调、职业色。含完整姓名板草稿字段，普通页至多有一个基础成员。保留原草稿和定位路径。 |
| 36 | 声望条与文字。阵营自动追踪独立于文字开关，悬停与获得声望后显示又依赖文字开关。保留逐项选择。 |
| 50 | 目标箭头。样式是辅助面板自建的字符串下拉，带专用刷新逻辑，保留原控件。 |
| 51 | 自动投骰。四个品质的值是独立模式菜单，无安全的整组档位来源，保留逐品质选择和总开关确认。 |

## 需要验收人合入的共享文件

以下只在临时副本中追加验证，工作树未改这四个文件。

1. `Dragonflight.toc` 与 `Dragonflight-Fix.toc` 各在 `data\settings_tiers.lua` 后追加两行。保持 `Bindings.xml` 为最后一项，满足 `tests/p0_inventory.py` 的顺序检查。

```text
data\combo_locale.lua
data\settings_combos.lua
```

2. 在 `docs/p0-modules.md` 的文件归属表末追加一行。

```markdown
| 设置组合控件 | [data/combo_locale.lua](../data/combo_locale.lua)、[data/settings_combos.lua](../data/settings_combos.lua) |
```

3. 在 `tests/run_settings_v2.py` 的 `if args.regression:` 内，紧接现有设置用例列表、在 `ui_layout` 用例前追加一行。

```python
            cases.extend(('ui_combos', lang, '1.0', 'orbs') for lang in LANGS)
```

## 离线自测

所有 Lua 进程使用指定的 5.0.3。所有下列测试命令退出码均为 0。实际临时根目录为 `/private/tmp/dfui-wpa.vT66jvIw`，重跑时应重新创建，预设脚本自行创建尚不存在的输出子目录。下列文本块保留标准输出原文，包括脚本自身截取的首个用例尾段。

### 修改前的基线

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
T=$(mktemp -d /private/tmp/dfui-wpa.XXXXXXXX)
python3 tests/run_settings_v2.py "$L" "$T/baseline" --regression
```

```text
('ui_settings_v2', 'zhCN', '1.0', 'orbs') 	0.85	1.1953125
2560	1440	zhCN	1.0	1	0.85	1.59375
3440	1440	zhCN	1.0	1	0.85	1.59375
1366	768	zhCN	1.0	0.8	0.85	0.68
1920	1080	zhCN	1.0	0.8	0.85	0.95625
2560	1440	zhCN	1.0	0.8	0.85	1.275
3440	1440	zhCN	1.0	0.8	0.85	1.275
PASS routes	699
PASS history, pending conflicts, invalid, profile, external ownership and partial mode
PASS both layouts x four roles, draft, reload, layout round trip and role selection
PASS role-only changes and history restore with matching manual values
PASS draft to role comparison, opacity, independent borders, back and combined reload
TANK	zhCN	1.0	1.4063992359121	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
PASS parent switches: nameplate, bags, stock, loot and assist reasons
PASS V2

07752184968143ef35c9ee42dfcc5a96f388b86690a5f2900bd92d8b329b7b84 {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wpa.vT66jvIw/baseline/isolated-v2-9ah6q1_c removed: True
```

### 工作树自测

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_combos.lua "$lang" 1.0 orbs || exit 1
done
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
python3 tests/run_settings_v2.py "$L" "$T/settings" --regression
python3 tests/run_presets.py "$L" "$T/presets"
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	zhCN	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	enUS	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	zhTW	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	deDE	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	frFR	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	esES	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	ruRU	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	koKR	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS paired rows	8
PASS shared rows open and close	42	155	86
PASS common view keeps every setting reachable	71	254	283
PASS entry pages carry the curated rows of their other pages	7	99	35
PASS task phrases
PASS merged navigation	12
PASS editor links
PASS tiers
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
('ui_settings_v2', 'zhCN', '1.0', 'orbs') 	0.85	1.1953125
2560	1440	zhCN	1.0	1	0.85	1.59375
3440	1440	zhCN	1.0	1	0.85	1.59375
1366	768	zhCN	1.0	0.8	0.85	0.68
1920	1080	zhCN	1.0	0.8	0.85	0.95625
2560	1440	zhCN	1.0	0.8	0.85	1.275
3440	1440	zhCN	1.0	0.8	0.85	1.275
PASS routes	699
PASS history, pending conflicts, invalid, profile, external ownership and partial mode
PASS both layouts x four roles, draft, reload, layout round trip and role selection
PASS role-only changes and history restore with matching manual values
PASS draft to role comparison, opacity, independent borders, back and combined reload
TANK	zhCN	1.0	1.4063992359121	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
PASS parent switches: nameplate, bags, stock, loot and assist reasons
PASS V2

81654934b814e6cc4055aa89909fda6542899bd53778a7f869d64c0a42284802 {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wpa.vT66jvIw/settings/isolated-v2-3rfwpqf7 removed: True
81654934b814e6cc4055aa89909fda6542899bd53778a7f869d64c0a42284802 15 checks, 0 failed
/private/tmp/dfui-wpa.vT66jvIw/presets/isolated-p1-wds_1m9j removed True
```

每种语言实际点选 144 次，核对 166 次变更回调，自动任务确认 2 次。可达性合计 583 个普通设置和 116 个姓名板字段。原脚本记录普通项写入 582、听到回调 517、固定值 1。姓名板在该脚本只查定位。组合测试另外给各成员挂回调探针，不能据此认定游戏模块都已实机响应。

### 临时副本模拟合入

在 `$T/integrated` 用 `tests/run_help.py` 的 `snapshot` 复制清单文件及引用，补入 Fix 清单、`core/fix.lua`、两份新数据、测试脚本、`docs/native-acceptance.md` 和 `docs/p0-modules.md`。只在此副本按上文增加共享行。五个工作包源文件与工作树逐字节一致。文件归属检查不含启动追踪。

```sh
cd "$T/integrated"
python3 -B -c 'import sys; sys.path.insert(0,"tests"); import p0_inventory; print("P0 mapped",len(p0_inventory.build(None)["files"]))'
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
python3 tests/run_settings_v2.py "$L" "$T/merged-settings" --regression
python3 tests/run_presets.py "$L" "$T/merged-presets"
"$L" tests/ui_combos.lua zhCN 1.0 orbs fix
```

```text
P0 mapped 225
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS paired rows	8
PASS shared rows open and close	42	155	86
PASS common view keeps every setting reachable	71	254	283
PASS entry pages carry the curated rows of their other pages	7	99	35
PASS task phrases
PASS merged navigation	12
PASS editor links
PASS tiers
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
('ui_settings_v2', 'zhCN', '1.0', 'orbs') 	0.85	1.1953125
2560	1440	zhCN	1.0	1	0.85	1.59375
3440	1440	zhCN	1.0	1	0.85	1.59375
1366	768	zhCN	1.0	0.8	0.85	0.68
1920	1080	zhCN	1.0	0.8	0.85	0.95625
2560	1440	zhCN	1.0	0.8	0.85	1.275
3440	1440	zhCN	1.0	0.8	0.85	1.275
PASS routes	699
PASS history, pending conflicts, invalid, profile, external ownership and partial mode
PASS both layouts x four roles, draft, reload, layout round trip and role selection
PASS role-only changes and history restore with matching manual values
PASS draft to role comparison, opacity, independent borders, back and combined reload
TANK	zhCN	1.0	1.4063992359121	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	1.0	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
PASS parent switches: nameplate, bags, stock, loot and assist reasons
PASS V2

b8650a4ee160bd1916147355e768512c56ec6552cf35c911533f464584c8528e {'Dragonflight.toc': 224, 'Dragonflight-Fix.toc': 225} 43 cases, failed 0
/private/tmp/dfui-wpa.vT66jvIw/merged-settings/isolated-v2-xa8dthhm removed: True
b8650a4ee160bd1916147355e768512c56ec6552cf35c911533f464584c8528e 15 checks, 0 failed
/private/tmp/dfui-wpa.vT66jvIw/merged-presets/isolated-p1-reo5es93 removed True
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS combos	zhCN	18	13	2	picks	144	callbacks	166	confirmed	2
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
```

### 额外覆盖

在同一合入副本运行 `python3 tests/run_settings_v2.py "$L" "$T/merged-matrix" --matrix`。

```text
('ui_settings_v2', 'zhCN', '0.7', 'orbs') PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS: search waits for a typing pause
1366	768	zhCN	0.7	1	0.85	0.85
1920	1080	zhCN	0.7	1	0.85	1.1953125
2560	1440	zhCN	0.7	1	0.85	1.59375
3440	1440	zhCN	0.7	1	0.85	1.59375
1366	768	zhCN	0.7	0.8	0.85	0.68
1920	1080	zhCN	0.7	0.8	0.85	0.95625
2560	1440	zhCN	0.7	0.8	0.85	1.275
3440	1440	zhCN	0.7	0.8	0.85	1.275
TANK	zhCN	0.7	1.4063992359121	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	0.7	1	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	0.7	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
TANK	zhCN	0.7	1.928618205632	当前生效  ·  原有布局	坦克  ·  紧凑布局
PASS parent switches: nameplate, bags, stock, loot and assist reasons
PASS V2

b8650a4ee160bd1916147355e768512c56ec6552cf35c911533f464584c8528e {'Dragonflight.toc': 224, 'Dragonflight-Fix.toc': 225} 144 cases, failed 0
/private/tmp/dfui-wpa.vT66jvIw/merged-matrix/isolated-v2-pucf2yf_ removed: True
```

另用 Python 逐项调用 `"$L" tests/ui_combos.lua "$lang" "$font" orbs` 和 `"$L" "$T/layout-check.lua" "$lang" "$font" orbs`。后者是临时布局探针，复用 V2 夹具，在四种分辨率及两档界面缩放下调用 `W:Clamp`，逐页核对 33 行是否有组合控件、菜单是否在行内、标签与勾选框及菜单的水平边界。批次汇总原文如下。

```text
ui_combos 72 cases, failed 0
```

```text
PASS combo layout 576 cases x 33 rows
```

- 分辨率为 1366×768、1920×1080、2560×1440、3440×1440。语言为 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR。
- 设置字号倍率为 0.7、0.8、0.9、1.0、1.1、1.2、1.3、1.4、1.5。模拟界面缩放为 1.0、0.8，窗口缩放 0.85。每种分辨率、语言、字号、界面缩放和有效缩放分别记在临时目录 `combo-layout.csv` 和 `merged-matrix/matrix.csv`。72 个语言和字号组合做逐项点击，576 组做布局边界检查。
- 工作树状态初查时 Git 对关联仓库的 `._pack-*.idx` 报 `non-monotonic index`。未修复索引或操作主仓库，后续通过工作树文件与临时副本核对。未提交、切分支、推送、联网或启动游戏和浏览器。

## 实机待验

全部实机项目待验。离线夹具不能核实真实字体字宽、长译文换行、菜单层级、滚动裁剪、触控热区与 1 物理像素对齐。请在隔离档案中检查不同缩放下的组合行、连续多选与点外关闭、确认或取消自动任务、前置开关灰态、展开及恢复、切页后回显、外部接管和重载后存档一致性。团队、头像、经验条和低血量提示的实际显示与回调时机也需在客户端确认。
