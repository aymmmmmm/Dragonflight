# 工作包 E · 文字与缩放和全局外观

## 交付与入口

**验收人合入两份 TOC 后，从「界面 → 全部分类 → 文字与缩放」进入。** 沿用 12 个侧栏入口。新页追加在「界面」原有四个分页之后，前四个分页顺序不变。新页在两种视图中都可用，不接管原有 699 项的定位、搜索或收藏。工作树中的两份 TOC 和其他共享文件均未改，直接运行原清单不会加载这个入口。

| 新文件 | 作用 |
| --- | --- |
| `data/global_look.lua` | 四组成员、排除项、文字与窗口及配色分组、与原控件顺序一致的 30 色表。 |
| `data/global_look_locale.lua` | 用 `add(...)` 注册 10 条八语文案。其余标题、控件和操作复用已有译文。 |
| `modules/gui/global_look.lua` | 在 V2 建导航前追加空路由分页，沿用原 `W:Open` 的页面切换流程，仅给新页绘制内容。提供跟随计数、成员定位、单项恢复、全局写入及原控件折叠。 |
| `tests/ui_global_look.lua` | 操作真实设置夹具的分类菜单、深色与字体下拉、色板、成员行和原设置控件。未合清单时在夹具构建导航前补载三个新文件。 |

`data/settings_groups.lua`、`data/settings_tiers.lua` 的原分组和分级足够，没有改动。未修改其他工作包、已有配置键、存档格式、默认值、运行时读取、战斗逻辑或依赖。没有提交、推送或切分支。初次查看工作树状态时 Git 报 `._pack-*.idx` 索引错误，未修复或进一步查询共享仓库。后续通过工作树内的文件时间及临时副本逐字节比对核对范围。

## 跟随规则和方案取舍

| 全局行 | 参与数 | 夹具初始跟随 / 单独 | 取值 |
| --- | ---: | ---: | --- |
| 界面深色强度 | 11 | 11 / 0 | 0 至 100%，每档 10%。用下拉一次选定，防止拖动经过某处单独值后把它带入下一档。 |
| 框体染色 | 10 | 9 / 1 | RGB。默认施法条为 0.9 灰，其余为白色。 |
| 强调色 | 13 | 2 / 11 | RGB。默认动作按钮高亮和快捷键文字为金色，其他动画、文字和连击点各保留原色。 |
| 界面字体 | 7 | 7 / 0 | 由原有 `GUI-Dragonflight.globalFont` 提供全局值，沿用原字体菜单过滤。按存储的字体 ID 比对，不合并档案中的别名。 |

- 52 项来自 `triage.csv` 的「跟随全局外观」，41 项参与计数。点击右侧计数可看对象、原设置名称和当前值，点击「定位」回原页。不同值显示「恢复跟随」，仅将该键改成当前全局值。相等即重新跟随，无单独标志。RGB 按内容比较，写入独立副本。
- 每次全局操作先依据旧值确定跟随成员，再通过 `S:GuardChoice`、`S:Write` 和 `S:Sync` 写入变化键并通知原模块。前置开关保持原值，未启用效果的同值成员也同步配置。批量操作沿用工作区 `batch`，不生成只能撤销最后一键的记录，没有新增整组撤销。原页面的单独修改仍只走原有流程。
- **全局基准是本包的实现取舍。** 除字体外，没有独立存储全局值的键。首次打开或工作档案替换后，优先采用组内过半数相同的有效值。若没有过半数，则看默认值和组内第一项相同的成员是否一致。一致时用它们的当前值，否则用第一项的出厂默认值。第一项依次是 `Player.playerDarkMode`、`Player.playerColor`、`Bars.highlightColor`。该基准仅在当前工作档案内存中保持，单项修改不会改变它。
- **限制**　不新增配置键就无法在重载后无歧义地还原所有混合档案上次选定的基准。例如一组只有少数处仍跟随、其余处都改成另一种相同颜色，重载后会以多数颜色为基准。打开页面和重新判断均不改写任何值。没有将某个成员永久绑定成不可单独调整的总控。
- 「文字与窗口」只读显示客户端 UI 缩放，复用设置字号、缩小配置窗口和折叠的预览区背景不透明度。「配色」复用状态文字配色和职业颜色预设，另可展开 9 项职业色和 4 项资源色。共 19 个非跟随设置 ID，包含已在第四行显示的界面字体。分流表标为「建议删除」的四项仍保留原入口。当前工作树未提供可直接核对的设计稿 10 画布，布局依据计划、分流表和现有 V2 组件。
- **实机待验**　没有启动游戏或浏览器。真实鼠标命中、字号与字体回退、换行与裁剪、窗口缩放、色块和纹理层级、同状态下的物理像素偏差、跨重载实际显示和各模块战斗中的显示效果均待验。测试使用隔离的 Lua 桩，回调断言检查的是设置分发，不代表各战斗模块已实机渲染。

### 11 项未纳入跟随

| 设置 ID | 原因 |
| --- | --- |
| `PVPIcon.pvpDark`、`Ui.darkFrames` | 布尔开关，无法直接承接强度数值。 |
| `Ui.darkTint` | 原生边框 RGB 颜色，分流表将它列在深色强度组，未跨组改成框体染色。 |
| `full.appearance.cd.font`、`full.global.font_default`、`full.global.font_unit` | 姓名板字体包含 `client` 和地区字体等独立枚举，且属于角色草稿。 |
| `full.global.font_size`、`full.global.force_region`、`full.global.language`、`full.nameplates.name.fontstyle`、`full.nameplates.use_unitfonts` | 分别为字号、地区字体开关、语言、字体样式和单位字体开关，均非界面字体 ID。 |

以上各项继续通过原设置页修改。完整姓名板保留「草稿 → 查看差异 → 应用」，本页不写入角色草稿。

## 需要验收人合入的共享文件

以下追加只在系统临时目录的副本中执行过。正常入口使用现有分类菜单，**不需要改 `modules/gui/workspace_v2.lua`**。

1. `Dragonflight.toc`、`Dragonflight-Fix.toc` 都在 `data\installer_locale.lua` 后、`# BINDINGS` 前按此顺序追加，保持 `Bindings.xml` 最后加载。

```text
data\global_look_locale.lua
data\global_look.lua
modules\gui\global_look.lua
```

2. 在 `docs/p0-modules.md` 文件归属表末追加一行。

```markdown
| 文字与缩放 | [data/global_look_locale.lua](../data/global_look_locale.lua)、[data/global_look.lua](../data/global_look.lua)、[modules/gui/global_look.lua](../modules/gui/global_look.lua) |
```

3. 在 `tests/run_settings_v2.py` 的 `if args.regression:` 内，`ui_layout` 用例前追加一行。

```python
            cases.extend(('ui_global_look', lang, '1.0', 'orbs') for lang in LANGS)
```

## 离线验收命令与结果原文

以下最终自测命令退出码均为 0。实际临时根目录为 `/private/tmp/dfui-wpe.pgVB1wt4`，重跑请重新创建。预设脚本的输出子目录由脚本自行创建。回归脚本的标准输出自带首例尾段截取，以下照录。检查过程中发现并修正了小型框体对象名的译文缺口，以及第 26、27 色与原色表的差异。

### 修改前基线

```sh
export PYTHONDONTWRITEBYTECODE=1
export L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
export D=$(mktemp -d /private/tmp/dfui-wpe.XXXXXXXX)
python3 tests/run_settings_v2.py "$L" "$D/baseline" --regression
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
/private/tmp/dfui-wpe.pgVB1wt4/baseline/isolated-v2-sfsmh3bb removed: True
```


### 工作树八语测试

`VIEW` 列依次为宽、高、语言、设置字号倍率、客户端 UI 缩放、窗口缩放、有效缩放。

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_global_look.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	zhCN	1.0	1	0.85	0.85
VIEW	1920	1080	zhCN	1.0	1	0.85	1.1953125
VIEW	2560	1440	zhCN	1.0	1	0.85	1.59375
VIEW	3440	1440	zhCN	1.0	1	0.85	1.59375
VIEW	1366	768	zhCN	1.0	0.8	0.85	0.68
VIEW	1920	1080	zhCN	1.0	0.8	0.85	0.95625
VIEW	2560	1440	zhCN	1.0	0.8	0.85	1.275
VIEW	3440	1440	zhCN	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	zhCN
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	enUS	1.0	1	0.85	0.85
VIEW	1920	1080	enUS	1.0	1	0.85	1.1953125
VIEW	2560	1440	enUS	1.0	1	0.85	1.59375
VIEW	3440	1440	enUS	1.0	1	0.85	1.59375
VIEW	1366	768	enUS	1.0	0.8	0.85	0.68
VIEW	1920	1080	enUS	1.0	0.8	0.85	0.95625
VIEW	2560	1440	enUS	1.0	0.8	0.85	1.275
VIEW	3440	1440	enUS	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	enUS
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	zhTW	1.0	1	0.85	0.85
VIEW	1920	1080	zhTW	1.0	1	0.85	1.1953125
VIEW	2560	1440	zhTW	1.0	1	0.85	1.59375
VIEW	3440	1440	zhTW	1.0	1	0.85	1.59375
VIEW	1366	768	zhTW	1.0	0.8	0.85	0.68
VIEW	1920	1080	zhTW	1.0	0.8	0.85	0.95625
VIEW	2560	1440	zhTW	1.0	0.8	0.85	1.275
VIEW	3440	1440	zhTW	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	zhTW
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	deDE	1.0	1	0.85	0.85
VIEW	1920	1080	deDE	1.0	1	0.85	1.1953125
VIEW	2560	1440	deDE	1.0	1	0.85	1.59375
VIEW	3440	1440	deDE	1.0	1	0.85	1.59375
VIEW	1366	768	deDE	1.0	0.8	0.85	0.68
VIEW	1920	1080	deDE	1.0	0.8	0.85	0.95625
VIEW	2560	1440	deDE	1.0	0.8	0.85	1.275
VIEW	3440	1440	deDE	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	deDE
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	frFR	1.0	1	0.85	0.85
VIEW	1920	1080	frFR	1.0	1	0.85	1.1953125
VIEW	2560	1440	frFR	1.0	1	0.85	1.59375
VIEW	3440	1440	frFR	1.0	1	0.85	1.59375
VIEW	1366	768	frFR	1.0	0.8	0.85	0.68
VIEW	1920	1080	frFR	1.0	0.8	0.85	0.95625
VIEW	2560	1440	frFR	1.0	0.8	0.85	1.275
VIEW	3440	1440	frFR	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	frFR
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	esES	1.0	1	0.85	0.85
VIEW	1920	1080	esES	1.0	1	0.85	1.1953125
VIEW	2560	1440	esES	1.0	1	0.85	1.59375
VIEW	3440	1440	esES	1.0	1	0.85	1.59375
VIEW	1366	768	esES	1.0	0.8	0.85	0.68
VIEW	1920	1080	esES	1.0	0.8	0.85	0.95625
VIEW	2560	1440	esES	1.0	0.8	0.85	1.275
VIEW	3440	1440	esES	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	esES
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	ruRU	1.0	1	0.85	0.85
VIEW	1920	1080	ruRU	1.0	1	0.85	1.1953125
VIEW	2560	1440	ruRU	1.0	1	0.85	1.59375
VIEW	3440	1440	ruRU	1.0	1	0.85	1.59375
VIEW	1366	768	ruRU	1.0	0.8	0.85	0.68
VIEW	1920	1080	ruRU	1.0	0.8	0.85	0.95625
VIEW	2560	1440	ruRU	1.0	0.8	0.85	1.275
VIEW	3440	1440	ruRU	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	ruRU
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	41	compatible	11	excluded	699	original routes
VIEW	1366	768	koKR	1.0	1	0.85	0.85
VIEW	1920	1080	koKR	1.0	1	0.85	1.1953125
VIEW	2560	1440	koKR	1.0	1	0.85	1.59375
VIEW	3440	1440	koKR	1.0	1	0.85	1.59375
VIEW	1366	768	koKR	1.0	0.8	0.85	0.68
VIEW	1920	1080	koKR	1.0	0.8	0.85	0.95625
VIEW	2560	1440	koKR	1.0	0.8	0.85	1.275
VIEW	3440	1440	koKR	1.0	0.8	0.85	1.275
PASS navigation, read-only opening, window and color controls
PASS font size, window scale, color scheme warning and palette	30
PASS global changes, overrides, callbacks, single restores and round trip	41
PASS full view order, local edits and profile isolation	koKR
```


### 现有分级、可达性、设置与预设回归

工作树的原清单未加载 E，原回归摘要与基线一致。下节另验实际合入效果。可达性覆盖 583 个普通设置及 116 项完整姓名板，实际写入与听到回调的数量按脚本分别记录。

```sh
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
python3 tests/run_settings_v2.py "$L" "$D/settings" --regression
python3 tests/run_presets.py "$L" "$D/presets"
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

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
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
/private/tmp/dfui-wpe.pgVB1wt4/settings/isolated-v2-dzbxkl2g removed: True
```

```text
1a7ab0727d56195f07a780a33d68d4ced8574648ccdeb8b407b65b1d70aecef3 15 checks, 0 failed
/private/tmp/dfui-wpe.pgVB1wt4/presets/isolated-p1-g_w9faoq removed True
```


### 临时副本模拟合入

用 `tests/run_help.py` 的 `snapshot` 建立 `$D/integrated`，补入 Fix 清单、`core/fix.lua`、三个新增运行文件、Lua 测试、下列回归脚本及依赖、`docs/native-acceptance.md` 和 `docs/p0-modules.md`，只在副本里按上述要求追加共享行。临时核对脚本比较所有未标为「建议删除」的「文字与缩放」设置 ID 及所属组，并逐字节比较副本中的四份交付 Lua 文件。文件清单核对未提供启动追踪。

```sh
python3 "$D/merge.py"
python3 "$D/audit.py"
cd "$D/integrated"
python3 tests/p0_inventory.py --out "$D/final-inventory"
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
python3 tests/run_settings_v2.py "$L" "$D/final-merged" --regression
python3 tests/run_presets.py "$L" "$D/final-merged-presets"
```

```text
PASS triage 52 global (41 compatible, 11 excluded), 19 text/window/color IDs
PASS integrated copy matches all 4 Lua files
```

```text
PASS inventory 231 files, 75 registrations, 28 Assist features, 0 profiles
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

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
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

5df38561d8e9c0b6e94229904851bab0bb6b84ec4e31dae45ff1785d3277f831 {'Dragonflight.toc': 230, 'Dragonflight-Fix.toc': 231} 68 cases, failed 0
/private/tmp/dfui-wpe.pgVB1wt4/final-merged/isolated-v2-972t7rde removed: True
```

```text
5df38561d8e9c0b6e94229904851bab0bb6b84ec4e31dae45ff1785d3277f831 15 checks, 0 failed
/private/tmp/dfui-wpe.pgVB1wt4/final-merged-presets/isolated-p1-kuoc4_3x removed True
```


### 新页离线矩阵

临时脚本 `python3 "$D/matrix.py"` 在合入副本中按以下等价循环调用测试，按进程退出码及 `VIEW` 记录去重核对组合。四个分辨率是 1366×768、1920×1080、2560×1440、3440×1440。界面缩放分别为 1.0 与 0.8，窗口缩放为 0.85。每组核对窗口估算边界、四行控件宽高与计数、客户端比例显示。逐项操作测试在每个进程完成八个布局检查后执行一次。完整记录在本次临时目录的 `views.csv` 和 `views/` 下，未写入工作树。

```sh
for toc in main fix; do
    for lang in zhCN zhTW enUS deDE frFR esES ruRU koKR; do
        for font in 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5; do
            "$L" tests/ui_global_look.lua "$lang" "$font" orbs "$toc" || exit 1
        done
    done
done
```

```text
PASS ui_global_look 144 processes, 1152 views, 2 TOCs x 4 sizes x 8 locales x 9 font scales x 2 UI scales
```
