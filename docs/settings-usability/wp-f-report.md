# 工作包 F 交付说明

**工作树设置回归为 59/60。唯一失败项是旧版 `ui_tiers.lua`，它要求在入口首页同时显示其他分页的常用行。** 该测试不在 F 的文件归属内，工作树保留原文。仅在系统临时副本里模拟合入文案、测试登记，并把旧断言改为检查页签隔离及折叠可达。该副本的设置矩阵 210/210、预设回归 15/15 通过。下文分别保留两套结果。

## 实现与边界

按 `phase2-plan.md` 第 2 节和 F 的文字要求实现。工作树内未找到 01、02、05 的画布原稿，未做设计稿逐像素比对。新增显示行为限于 V2「只看常用」。完整视图保留原排序、四个页签槽位、首页两条定位记录及搜索时收起预览的行为。

| 文件 | 改动 |
| --- | --- |
| `modules/gui/workspace_v2.lua` | 首页逐条显示所属对象、名称、可核对的旧值 → 新值及操作。分页签复用原分类与菜单。搜索挂载原控件、补上级行、保留预览并为滚动列表留出高度。 |
| `modules/gui/workspace_actions.lua` | 在内存中按 ID 记录最近一次单项变动，复用档案与当前值校验、原写入、回调、控件同步和依赖刷新。搜索时「前往」可滚到已列出的上级，Tab 和回车按实际命中项定位。 |
| `data/home_locale.lua` | 独立的八语 `add(...)` 表，新增「上级设置」「无法单独撤销」。其余文字复用现有词条。 |
| `tests/ui_home_search.lua` | 沿用 V2 夹具。核对页签、折叠、原控件、键盘、依赖、确认框、预览、草稿、撤销及保护条件。清单暂未登记时自行加载文案。 |

- **首页**沿用 `S:HistoryCopy()` 的顺序与每档案最多 20 个不同 ID 的上限。只看常用下列出全部有效记录，保留「查看全部」进入原最近修改筛选。拖动一次从按下时取旧值，可先撤销较早的一项，其他项和仍有效的底栏撤销不受影响。撤销仍经过 `S:Write`，该 ID 的历史顺序也遵循原写入规则。没有新增配置键或改写历史格式。
- **无法单独撤销的情况**包括重载前只保存了 ID 的记录、档案切换、当前值已变、外部接管、批处理、颜色或名单、模块管理、辅助与扩展、聊天历史、聚合拾取等。能核对的单项标量仍展示差异。没有旧值时不猜测默认值，保留定位并标记无法单独撤销。姓名板草稿继续走查看差异、应用或放弃，已应用样式仍走恢复记录。
- **对象页**复用原有分组、控件和折叠线。五个及以上分页时提供五个直接页签，前四固定，第五可跟随更多分类的选择。超过五页仍可从「全部分类」选择。入口不再拼接兄弟页，11 个没有独立常用行的分页只列折叠入口及原有工具。未改 `workspace.lua`、分级数据或 A–D 文件。
- **搜索**按 `r.dep`、`S:Prerequisite` 和姓名板 `D.parents` 补齐上级，按记录去重。上级附加行不增加命中数或占用每批 24 项的名额。保留进入搜索前的对象预览和收起状态，按原控件规则刷新。首页等无样例的来源不会凭关键词猜测预览对象。没有伪造未加载模块的控件。
- **实际覆盖**为 81 个普通分页、699 条路由。搜索中 686 项带控件，13 项 SuperWoW 未加载，原不可用提示和分组入口仍可用。`ui_delivery` 单独确认 583 项普通设置与 116 项姓名板设置可达。582 项普通设置可写，517 项听到回调，1 项固定。新测试逐项检查挂载，代表性控件实际操作，未逐一操作全部 686 项。

## 需要验收人合入

工作树没有改动下列文件。四个共享文件只需要追加行。旧测试另需验收人调整，不能靠追加用例消除已有断言冲突。

1. `Dragonflight.toc` 和 `Dragonflight-Fix.toc` 各在 `data\combo_locale.lua` 后追加一行，保留原有末项。登记前新提示文案不会在游戏中加载。

```text
data\home_locale.lua
```

2. `docs/p0-modules.md` 文件归属表末追加一行。

```markdown
| 首页与搜索翻译 | [data/home_locale.lua](../data/home_locale.lua) |
```

3. `tests/run_settings_v2.py` 的 `if args.regression:` 内紧接 `ui_installer_cards` 后追加一行。

```python
            cases.extend(('ui_home_search', lang, '1.0', 'orbs') for lang in LANGS)
```

4. **另需调整归属外的 `tests/ui_tiers.lua`。** 当前第 80 行在「交互」页先失败，该页 2 项均在折叠线中。第 81–108 行还要求同屏展示其他分页。临时副本将原始第 80–108 行换为下列代码，保留后续逐条展开、配对控件、编辑模式及合并导航检查。

```lua
            assert(eligible>0 and shown+rest==eligible,name.." "..shown.." "..rest.." "..eligible)
            assert(W.otherRows==0,name)
            for _,row in ipairs(W.visible) do
                if row.id then assert(W.routes[row.id].object==obj,name.." includes "..row.id) end
            end
            local folder=W.folders[name]
            if folder and folder[1]==name then
                combined,combinedRows=combined+1,combinedRows+shown
                largest=math.max(largest,shown)
            end
```

原始第 233 行的输出同步改为

```lua
print("PASS entry pages only show their own rows",combined,combinedRows,largest)
```

## 离线自测命令与结果原文

只使用给定的 Lua 5.0.3，按退出码判定。所有输出位于新建系统临时目录 `/private/tmp/dfui-wpf.l3ImPn3Z`。以下保留标准输出及错误输出，包括脚本自身截取的片段。直接运行 Lua 测试仅使用内存夹具。两个 Python 回归脚本各自创建隔离副本，预设脚本的输出子目录在调用前不存在。

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
T=$(mktemp -d /private/tmp/dfui-wpf.XXXXXXXX)
```

### 修改前基线，退出码 0

```sh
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

1a7ab0727d56195f07a780a33d68d4ced8574648ccdeb8b407b65b1d70aecef3 {'Dragonflight.toc': 227, 'Dragonflight-Fix.toc': 228} 60 cases, failed 0
/private/tmp/dfui-wpf.l3ImPn3Z/baseline/isolated-v2-iicf54d6 removed: True
```

### 工作树新测试，八种语言退出码均为 0

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_home_search.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	zhCN	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	enUS	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	zhTW	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	deDE	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	frFR	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	esES	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	ruRU	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS object tabs, fold-only pages, full view	koKR	81	11
PASS search controls, unavailable links, dependencies, keyboard, preview	686	13
PASS plate draft, parent switch, discard
PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards
```

### 工作树旧分级测试，退出码 1

```sh
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
```

```text
/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua: tests/ui_tiers.lua:80: 交互 0 2 2
stack traceback:
	[C]: in function `assert'
	tests/ui_tiers.lua:80: in main chunk
	[C]: ?
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
```

### 工作树可达性，退出码 0

```sh
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
```

### 工作树设置回归，退出码 1

```sh
python3 tests/run_settings_v2.py "$L" "$T/settings" --regression
```

```text
('ui_tiers', 'zhCN', '1.0', 'orbs') /private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua: tests/ui_tiers.lua:80: 交互 0 2 2
stack traceback:
	[C]: in function `assert'
	tests/ui_tiers.lua:80: in main chunk
	[C]: ?
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699

4a3fe29893b5ce50b8656a57fe4b66d65487c8dc889bac58bbd429c7073e2151 {'Dragonflight.toc': 227, 'Dragonflight-Fix.toc': 228} 60 cases, failed 1
/private/tmp/dfui-wpf.l3ImPn3Z/settings/isolated-v2-ublcs4zw removed: True
```

### 工作树预设回归，退出码 0

```sh
python3 tests/run_presets.py "$L" "$T/presets"
```

```text
4a3fe29893b5ce50b8656a57fe4b66d65487c8dc889bac58bbd429c7073e2151 15 checks, 0 failed
/private/tmp/dfui-wpf.l3ImPn3Z/presets/isolated-p1-kjo046fb removed True
```

### 临时模拟合入，以下命令退出码均为 0

用 `tests/run_help.py` 的 `snapshot` 在 `$T/merged` 下创建清单副本，补入 Fix 清单及核心、文案、测试、回归脚本与所需文档。仅在副本应用上文四步。逐字节核对 F 的四个代码与测试文件和工作树一致。下列命令从该临时副本根目录执行。

```sh
cd "$T/merged"
```

```sh
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS paired rows	4
PASS shared rows open and close	42	155	86
PASS common view keeps every setting reachable	81	254	315
PASS entry pages only show their own rows	7	15	5
PASS task phrases
PASS merged navigation	12
PASS editor links
PASS tiers
```

```sh
python3 tests/run_settings_v2.py "$L" "$T/merged-settings" --regression --matrix
```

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

2ea55f50ded1b9b25ea80f0bd80ba88fba4b2cb2a51b77fdf910f0d203626df0 {'Dragonflight.toc': 228, 'Dragonflight-Fix.toc': 229} 210 cases, failed 0
/private/tmp/dfui-wpf.l3ImPn3Z/merged-settings/isolated-v2-4gna_jpr removed: True
```

```sh
python3 tests/run_presets.py "$L" "$T/merged-presets"
```

```text
2ea55f50ded1b9b25ea80f0bd80ba88fba4b2cb2a51b77fdf910f0d203626df0 15 checks, 0 failed
/private/tmp/dfui-wpf.l3ImPn3Z/merged-presets/isolated-p1-tptd8ih7 removed True
```

### F 专项补测

以下两段用临时脚本并行执行，原文为各驱动汇总输出。第一段使用主清单和 Fix 清单各跑 8 种语言 × 9 档字号，夹具默认 1366×768、界面缩放 1.0。每个组合等价于 `"$L" tests/ui_home_search.lua "$lang" "$font" orbs "$toc"`，其中 `toc` 为 `main` 或 `fix`。

```sh
python3 "$T/fonts.py" "$L"
```

```text
ui_home_search 144 cases, 0 failed
```

第二段在临时 Lua 启动器中仅将夹具的初始 `local sw,sh,uiScale=1366,768,1` 替换为本轮三项数值，再运行未修改的 F 测试。主清单覆盖 1366×768、1920×1080、2560×1440、3440×1440，zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR，字号 0.7 至 1.5 每档 0.1，界面缩放 1.0 与 0.8。字号、界面缩放、窗口缩放、有效缩放分别记录在 `$T/views.csv`。原设置脚本另有 `$T/merged-settings/matrix.csv`。

```sh
python3 "$T/views.py" "$L"
```

```text
ui_home_search 576 views passed
```

## 实机待验与环境说明

未启动游戏、浏览器或联网。全部实机组合待验，离线断言不能确认物理像素。请在隔离档案中核对长译文和大字号下的页签截断、两行差异与撤销按钮、预览和滚动区的间距及层级、滚轮与拖动释放、搜索输入焦点、外部插件接管切换和 SuperWoW 实际控件。静态边缘需在相同分辨率、有效缩放和状态下对照 10.1，目标偏差不超过 1 物理像素。

开工时工作树的 `git status --short` 对共享 Git 元数据中的 `._pack-*.idx` 报 `non-monotonic index`，未修复或改写索引。未提交、切分支或推送。
