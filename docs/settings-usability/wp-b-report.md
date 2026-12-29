# 工作包 B · 编辑模式各框体面板

## 交付范围

按 `phase2-plan.md` 第 2 节和工作包 B 实现。工作树仅涉及下列四个实现与测试文件及本报告。未修改共享文件，没有提交、推送或切换分支。测试使用模拟档案和系统临时目录中的隔离副本，未启动游戏或浏览器。

| 文件 | 改动 |
|---|---|
| `data/edit_panels.lua` | 按 `triage.csv` 的对象和新行名称分组，29 个对象、84 行、162 个唯一键。每个面板指定一个已有设置 ID 作为跳转目标。小队四个成员共用一份定义，两个球共用一份定义。 |
| `data/edit_panel_locale.lua` | 新增面板专用八语词条。已有行名、单项标题、枚举值复用设置页翻译，不改变原设置页文案。 |
| `modules/frames/frames.lua` | 从 `E:Context` 进入框体设置，支持组合步进、展开、翻页、滚轮、样例、返回及打开设置页。接入原编辑器的撤销、重做、暂停、冲突检查、提交和回滚。 |
| `tests/ui_edit_panels.lua` | 使用设置 V2 夹具、模拟框体和实际编辑器按钮脚本。校验分级全集、逐行成员、展开、撤销、取消、回调、跨页草稿、冲突、失败回滚及姓名板确认。 |

## 操作与实现选择

- 选中未锁定的框体后，在“完成”左侧点“框体设置”。新内容在同一窗口内切换，返回可继续使用位置输入、整体大小、按钮大小与间隔、排布、每行数量和施法条宽高。保持原来锁定、多选、试排和战斗中断规则。
- 7 行以内直接显示，超出后可滚动或翻页。37 行有多个成员。点行名展开，悬停可查各成员值。组内加减对每个数值按原范围和步长分别调整，已到边界的值不动，开关按加开减关，枚举按顺序循环。一次整组操作对应一次撤销。混合单位的组也采用这一规则。
- 已有尺寸和小队、团队布局继续使用原草稿。其余变动放在编辑器内存中的稀疏差异表，预览用独立样例。提交前比对初值，普通键在原提交事务中写入并发出回调。纯外观改动不覆盖原布局备份，不把外观键加入可移植布局副本。没有新增、删除或改名任何玩家配置键。
- “打开设置页”暂停当前调整，关闭编辑器后通过 `W:Locate` 定位。再次进入编辑器会尝试恢复这一份草稿。战斗暂停仍经原“继续”入口恢复。档案、布局、相关设置或可用框体变化时沿用冲突保护，不强行覆盖外部变更。
- 设置页的两种视图未改。编辑器属新入口，可由原编辑器打开。未引入外部插件或 DLL。

## 与方案的差异及未完成项

1. **姓名板的 18 个键保留独立确认。** 编辑器保存时，普通键随布局提交，姓名板变动由 `DFUI.Plates:DraftEdit` 合入已有草稿并打开差异页。玩家点“应用改动”并确认后，才通过原姓名板流程生效。这两步没有跨存储的原子提交，放弃姓名板改动不会撤回已保存的布局。原因是工作包 D 明确保留差异确认，直接在 HUD 点击保存后应用会绕过它。外部接管、未激活完整模式、待重载计划或已有预览审查时不提供该样例。
2. **四个对象用样例入口。** 原编辑器没有收集连击点、背包窗口、鼠标提示和完整姓名板这四种独立移动框体。从“所有框体”选择相应条目，不接管真实窗口的锚点、原生鼠标提示或任何战斗姓名板。其余 25 个对象只在相关框体加载并符合原职业、宠物、样式等条件时显示。小队头像设置对应原头像样式，团队样式的小队仍用原独立布局。
3. **预览精度有限。** 已有几何调整即时反映在框体上，外观变化即时重画面板内的独立样例。背包按钮、鼠标提示、声望条等为示意。样例缩放适配可用空间，父开关关闭、实际职业或状态不符时，部分参数只能通过数值确认。保存前不会为预览触发实战模块的设置回调。已固定位置的球继续服从既有坐标优先规则。增益栏或球体同时改动自身尺寸和独立布局时，若真实回调改变最终边界，原尺寸校验可能拒绝保存并回滚，未放宽保护。
4. **没有实机验收。** 未做设计稿逐像素比对，不能据离线数值断言 UI 与 Dragonflight 10.1 的物理像素一致。首次查看本分支状态时 Git 对共享对象库的 `._pack-*.idx` 报索引警告。未清理或修复共享库，后续以工作树内的原文件副本和路径核对改动。

## 验收人需合入的共享文件

下列内容均未写入工作树的共享文件。**两份 TOC 必须追加**，否则游戏沿用原编辑面板。专项测试在清单缺项时会显式加载数据，故另在临时副本模拟合入验证。

在 `Dragonflight.toc` 和 `Dragonflight-Fix.toc` 末尾各追加一次，保持在 GUI 脚本加载之后。

```text
data\edit_panels.lua
data\edit_panel_locale.lua
```

在 `docs/p0-modules.md` 末尾的共享文件表追加一行。

```markdown
| 编辑模式面板 | [data/edit_panels.lua](../data/edit_panels.lua)、[data/edit_panel_locale.lua](../data/edit_panel_locale.lua) |
```

在 `tests/run_settings_v2.py` 的 `if args.regression:` 块中，紧跟 `ui_layout` 用例追加一行。

```python
            cases.append(('ui_edit_panels','zhCN','1.0','orbs'))
```

工作包 D 如需从完整姓名板页选中样例，可在完整模式可用且无预览冲突时使用 `DFUI.Interaction:OpenAt(DFUI.gui.EditPanels.PlateSample)`。这个参数只标识编辑器样例。该页按钮由 D 处理。

## 离线覆盖与结果

- 修改前设置回归 35/35。修改后工作树设置回归 35/35、预设回归 15/15。未接入新 TOC 时这两个脚本主要验证原路径。追加清单和回归用例的独立临时副本另跑设置回归 36/36、预设回归 15/15，并用 Fix 清单直接跑专项测试。
- `ui_tiers`、`ui_delivery` 和 `ui_edit_modes` 均通过。普通设置 583 项、完整姓名板 116 项，共 699 项可达。
- 新测试覆盖 33 个入口，即 29 个对象加上 3 个额外小队成员和另一个球。新夹具对原编辑器已注册的 25 类框体提供模拟实例，未缺少清单中的对象。上述 4 个样例没有真实可移动框体。框体、几何、游戏事件和回调监听器都是离线模拟，不能视为真实模块组合通过。
- 输出中 `groups` 为 37 个多键组，`children` 包含重复入口的子项点击。88 次逐行取消再保存包含 84 个定义行及 4 次别名抽查。`callbacks` 是这批操作中有变化的普通成员回调次数，包含重复入口，不含到达边界的成员。补测边界成员反向步进后，144 个普通键全部收到对应新值且单次变更只回调一次。另测 18 个姓名板键合并、查看差异、确认和应用。
- 设置字号倍率为 0.7、0.8、0.9、1.0、1.1、1.2、1.3、1.4、1.5，语言为 zhCN、enUS、zhTW、deDE、frFR、esES、ruRU、koKR。每个语言与字号组合运行一次专项测试。常规功能用 1366×768、模拟界面缩放 1。主动作条的停靠、展开、翻页和边界检查另覆盖 1366×768、1920×1080、2560×1440、3440×1440，模拟界面缩放分别为 1 和 0.8，UIParent 有效缩放按高度 × 界面缩放 ÷ 768 计算。合计 576 个主动作条几何组合。没有对每个对象都跑这 576 个组合。

## 实机待验

- 在上述分辨率、语言和字号下核对字体截断与完整悬停文本，检查窗口、管理器、团队预览、选框、增益条和装饰边缘是否互相遮挡。特别检查极大框体、屏幕边缘及有效缩放下的物理像素。
- 在真实职业、宠物、姿态、队伍及团队状态下，检查滑块与新面板交替使用、取消还原、跨页返回、保存后重载及第三方接管。重点核对同时移动与尺寸回调，以及原有布局、档案和按键。
- 检查战斗开始、死亡与复活、目标变化、实际光环和施法事件期间的编辑中断及恢复。核对完整姓名板原有草稿和待重载互斥，以及实际应用后的样式。
- 全包合入后的 P0、P1 验收由验收人执行。

## 自测命令与结果原文

所有命令使用同一 Lua 5.0.3。以下成功运行的退出码均为 0。脚本输出均在新建临时目录下，未写入工作树。

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
D=$(mktemp -d /private/tmp/dfui-wpb.XXXXXXXX)
```

### 开工前基线

```sh
python3 tests/run_settings_v2.py "$L" "$D/base" --regression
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
/private/tmp/dfui-wpb.08WZFjfr/base/isolated-v2-3j1_gp11 removed: True
```

### 专项八语，设置字号 1.0

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_edit_panels.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	zhCN	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	zhCN	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	enUS	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	enUS	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	zhTW	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	zhTW	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	deDE	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	deDE	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	frFR	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	frFR	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	esES	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	esES	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	ruRU	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	ruRU	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	koKR	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	koKR	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
```

专项的 1.0 输出取自下列矩阵各语言的相应运行。矩阵用 4 个并发进程逐项检查退出码，下列为等价复跑命令及实际汇总输出。

### 补充字号矩阵

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    for font in 1.0 0.7 0.8 0.9 1.1 1.2 1.3 1.4 1.5; do
        "$L" tests/ui_edit_panels.lua "$lang" "$font" orbs || exit 1
    done
done
```

```text
72 panel runs, 0 failed
```

### ui_edit_modes

```sh
"$L" tests/ui_edit_modes.lua zhCN 1.0 orbs
```

```text
PASS: login restores saved anchors before optional editor registration
PASS: settings handoff, repeated entry, both windows, ESC, start exception and combat
PASS: edit manager, non-overlapping compact controls, grid steps and groups
PASS: five red close controls, default preview, grid and snap preferences across reopen
PASS: uncluttered entry, one tool panel, list hover and selection without floating labels
PASS: returning a drag to its origin preserves the original anchors and leaves save disabled
PASS: native drag preservation, idle, snap, drag abort, undo, scale, search focus, raid size, combat rollback and staged anchors
PASS: /dfedit and Ctrl+Shift+Alt, holding modifiers after Escape keeps the editor closed
PASS player aura overflow, expiry and stable layout
PASS V4.1 overlap suggestion, keep, undo and stationary target
PASS: class eligibility, cast bar, per-character grid and previews, invalid values and combat cleanup
PASS: linked bars clamp as one group, preserve offsets and undo in a single step
PASS layout: grid capture, hysteresis, Alt, near-only, no stacking, redo, pin stability, recovery
PASS layout: follow, cycle rejection, detach, mirror, lock, grouped scale, fixed gap and cancel
PASS layout: bounded group scale is reversible
PASS layout: copies, cancel, bounds, callback rollback and external position protection
PASS layout: saved copy adapts to current resolution, external positions override stale links, bad rules isolated
PASS simplified geometry	zhCN	36	4 resolutions, 9 settings font values, dock, 1px, undo, redo, preview and cancel
PASS simplified: click, sliders, grip, multi-select, stack preview, opt-in follow, single-step save, restore and 24-slot side trials
PASS single hover title for empty meter
PASS editor controls + buff + meter	zhCN	72
PASS editor: side controls, aura group, three anonymous meters, hidden preview, undo, cancel, commit and restore
PASS layout: nine saved pins, four resolutions, three stance buttons, scale, spacing, column reload and child offset
PASS quick binding: action icon crop and preserved size
PASS: explicit target, search preview, input focus, hidden target and save/clear states
PASS: hidden action bars cannot select a system key, changed skills invalidate stale confirmations
PASS: staged dual bindings, conflicts, confirmation, search, scope guard, rollback, foreign changes, wheel and side buttons
PASS: spellbook reverse highlight, lock, native pickup, placement flash, single and multiple binding targets
PASS: editor opens on a named frame
```

### ui_tiers

```sh
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
```

```text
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
```

### ui_delivery

```sh
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
```

### 工作树设置回归

```sh
python3 tests/run_settings_v2.py "$L" "$D/final-settings" --regression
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

743894eaa5cd8a30a24e96fd239942d550a32bcb6bd99691ba40e55f1eb61091 {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wpb.08WZFjfr/final-settings/isolated-v2-eov5zg_9 removed: True
```

### 工作树预设回归

```sh
python3 tests/run_presets.py "$L" "$D/final-presets"
```

```text
743894eaa5cd8a30a24e96fd239942d550a32bcb6bd99691ba40e55f1eb61091 15 checks, 0 failed
/private/tmp/dfui-wpb.08WZFjfr/final-presets/isolated-p1-atvbf4kj removed True
```

以下命令在临时副本中执行。副本用 `tests/run_help.py` 的 `snapshot` 从工作树复制主清单文件，再复制 Fix 清单、`core/fix.lua`、`docs/native-acceptance.md`、两份新数据和测试脚本。仅在副本中按上文追加两份 TOC 和一个回归用例。

### 临时合入后的 Fix 专项

```sh
cd "$D/combined"
"$L" tests/ui_edit_panels.lua zhCN 1.0 orbs fix
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS delivered all ordinary keys	144
PASS panels	zhCN	33	29	84	162	groups	37	children	126	commits	88	callbacks	143
PASS settings link, resume, sliders, reset, undo and combat pause
PASS conflict guard and rollback after failed position validation
PASS plate draft preservation and pending guard
PASS dock and scrolling	zhCN	1.0	8
PASS all settings destinations	33
PASS plate draft, review, confirm and apply	18
```

### 临时合入后的设置回归

```sh
python3 tests/run_settings_v2.py "$L" "$D/combined-settings" --regression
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

bce3a663b74a5b5c38a9cbbc5c105fe69542e591661c77458d4fb8360f64336f {'Dragonflight.toc': 224, 'Dragonflight-Fix.toc': 225} 36 cases, failed 0
/private/tmp/dfui-wpb.08WZFjfr/combined-settings/isolated-v2-kmcgm1yg removed: True
```

### 临时合入后的预设回归

```sh
python3 tests/run_presets.py "$L" "$D/combined-presets"
```

```text
bce3a663b74a5b5c38a9cbbc5c105fe69542e591661c77458d4fb8360f64336f 15 checks, 0 failed
/private/tmp/dfui-wpb.08WZFjfr/combined-presets/isolated-p1-vbfcf6t6 removed True
```
