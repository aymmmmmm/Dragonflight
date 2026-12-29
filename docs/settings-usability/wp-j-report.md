# 工作包 J 交付说明

**J 的四项功能均已实现。工作树设置回归通过 75/76。** 唯一失败项是 `tests/ui_tiers.lua:230` 仍要求 12 个入口，实际为 13。按任务书未改该文件。仅对送入 Lua 标准输入的测试文本替换这一处预期后，分级测试通过。699 项可达，预设回归通过 15/15。以下结果均为离线验证。

## 逐条对照

| 任务 | 状态 | 实现与测试断言 |
| --- | --- | --- |
| 1. 独立入口 | 已做 | `modules/gui/workspace_v2.lua` 在「界面与功能」下按「地图与聊天、文字与缩放、界面」排列。`modules/gui/global_look.lua` 移除了追加分页的逻辑。`tests/ui_v2_journey.lua` 核对 13 个入口、上下位置、分组、点击选中、页面首行和原「界面」四个分页。`tests/ui_global_look.lua` 在两种视图中实际点击入口，检查无分页、标题译文、原页顺序和 699 条路由归属。 |
| 2. 全局基准持久化 | 已做 | 在当前档案的 `GUI-Dragonflight` 下新增 `globalDarkMode`、`globalFrameTint`、`globalAccentColor`。字体沿用 `globalFont`。测试通过真实的 `SaveTempDB` 保存，复制模拟存档，清空工作库、内存推断值和显示行基准，再经 `InitTempDB` 加载。四组分别把 7/13、6/11、7/13、4/7 个成员单独改成组内相同值，断言重载后基准及个人值均不变。另测深色 0、零跟随者、切换档案、失效控件和只写首次改动的那一组。 |
| 3a. 两个深色开关 | 已做 | `PVPIcon.pvpDark`、`Ui.darkFrames` 按强度 0 对应关、正值对应开，跟随判断、回调与单项恢复均使用布尔值。实际点击原开关，验证两种方向的单独修改、正值间变档不重复写、恢复、归零及原生边框颜色控件的依赖刷新。 |
| 3b. 原生边框染色 | 已做 | `Ui.darkTint` 纳入框体染色。测试从原色单项恢复、全局换色、原页定位，断言 RGB 值与回调，且不连带打开原生边框开关。 |
| 3c. 姓名板字体 | 已做 | 八个字段全部在「界面字体」展开清单标注「在姓名板页修改」，仅提供定位。测试逐项点到原字段、核对 7 个参与计数的字体成员、未应用的草稿对象和各字段值、当前生效值及角色存档，最后放弃草稿核对还原。 |
| 4. 强调色分类 | 已做 | 清单和计数分开显示跟随、模块自定色、单独设置。初始为 2、11、0。测试逐条核对 11 处模块自定色，再单改一处、改变全局色、恢复另一处，验证标签、计数和写入范围。 |

### 实现选择与兼容性

- `data/global_look.lua` 定义各组键和成员，共 44 项可跟随、8 项只定位。测试对照 `SettingTiers` 逐键查重和查漏，对 44 项逐一恢复，核对改动键写入及回调各一次、回调参数、其余键零写入、颜色表相互独立。所有新文案在 `data/global_look_locale.lua` 以 `add(...)` 提供八语。
- 三个键只在玩家实际改变该组全局值、通过写入前检查后，使用 `SetTempDBNoCallback` 写入工作档案，随正常档案保存。打开、展开、重选当前值、单项修改或恢复均不补键。有效存值直接读取，缺键或值非法时按第二期算法在当前工作档案中推断，既不修写原值，也不让新增成员影响推断。原投票范围依次为 11 个强度、10 个染色和 13 个强调色。额外用改动前后两版对比无新键档案，四行全局值和输入控件文字一致。新入口、计数和成员说明按本期需求变化。
- 强调色先按 RGB 内容判断跟随。不同于全局值时，若该项仍等于自身出厂色，且其出厂色不同于首项的默认金色，则标为「模块自定色」，其余标为「单独设置」。旧档案没有逐项编辑来源，手动选回模块出厂色也归入模块自定色。两类都可恢复跟随。
- 只定位的字段为 `full.appearance.cd.font`、`full.global.font_default`、`full.global.font_size`、`full.global.font_unit`、`full.global.force_region`、`full.global.language`、`full.nameplates.name.fontstyle`、`full.nameplates.use_unitfonts`。沿用 `W:Locate` 及原姓名板模式限制。本页不调用姓名板编辑或应用接口。
- 新键用于本地档案保存和重载。现有分享码只导出已登记默认值的键，因此不携带这三个按需写入的基准。分享码扩展不在 J 范围内，未改核心序列化、默认值、战斗模块、清单或回归脚本。

## 未做及原因与合入事项

- J 功能无未完成项。按任务书，**请验收人把 `tests/ui_tiers.lua` 第 230 行的 `assert(n==12,n)` 改为 `assert(n==13,n)`**。该文件归 G，已用 `cmp` 与开工前副本核对原文件未变。两份 TOC 及设置回归均已登记本页和专项测试，无需追加。
- 未启动游戏、浏览器或联网，未提交、切分支或推送。开始时在工作树根执行 `git status --short`，Git 对关联对象库的 `._pack-*.idx` 报 `non-monotonic index`。未修复或进一步查询共享库。改动范围用工作树文件与临时原件核对，仅上述六份 Lua 文件及本报告。
- **实机全部待验。** 请在隔离档案核对实际重载及再登录、不同档案切换、暗色 PvP 图标和原生边框的实际显示、姓名板草稿与应用、外部接管、长译文和大字号下的换行与裁剪、滚动命中、选中高亮和 Dragonflight 10.1 同状态下的物理像素对齐。离线仅检查 UI 单位、估算字宽、模拟存档及回调分发。

## 离线自测命令与结果原文

只使用指定 Lua 5.0.3。输出根目录为 `/private/tmp/dfui-wpj.1XofMB7P`，所有回归子目录在调用前均不存在。下列代码块保留测试输出，含回归脚本自身的截取和错误栈。除标为退出码 1 的两处，所列最终命令退出码均为 0。

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
D=$(mktemp -d /private/tmp/dfui-wpj.XXXXXXXX)
```

### 修改前设置基线

```sh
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

d2b4ec5accc2c3f81e5edbebca6df363e22ed54e28ecfed650550909cddb1025 {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 0
/private/tmp/dfui-wpj.1XofMB7P/baseline/isolated-v2-ukzb34cj removed: True
```

### 全局外观八语专项

每个 VIEW 依次记录分辨率宽、高、语言、设置字号倍率、界面缩放、窗口缩放、有效缩放。

```sh
for lang in zhCN zhTW enUS deDE frFR esES ruRU koKR; do
    "$L" tests/ui_global_look.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	zhCN
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	zhCN
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	zhTW
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	zhTW
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	enUS
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	enUS
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	deDE
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	deDE
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	frFR
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	frFR
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	esES
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	esES
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	ruRU
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	ruRU
PASS profile switch and independent first write
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS global tier	44	writable	8	plate links	699	original routes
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
PASS global changes, overrides, callbacks, single restores and round trip	44
PASS full view order and local edits	koKR
PASS legacy majority, tie, shared defaults, no-op, restore and stale profile
PASS both dark switches, native tint, dependencies and individual controls
PASS accent defaults, custom color and relink
PASS eight nameplate destinations, draft isolation and discard
PASS saved baselines after majority overrides, zero followers and reload	koKR
PASS profile switch and independent first write
```

### 侧栏及完整操作流程

```sh
"$L" tests/ui_v2_journey.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS V4.1 navigation, quick links, resize, restore, HUD bounds	8
02 常用设置	首页	18
07 编辑模式	510
13 退出编辑，放弃后布局复原
01 姓名板	645	192	1.7
11 七种对象切换不写入配置，适配、原尺寸、放大可区分
12 更多设置	20
03 搜索直改保留草稿并返回更多设置
09 取消收藏不会还原值
10 核对改动明细并放弃
04 五种预设连续对比、单独预览、退出恢复对象和倍率
08 账号样式另存、空名、重名及 Esc 返回
05 查看待重载再取消，配置及历史不变
06 输出 → 坦克 → 首次调整前，完整配置一致，保留 3 条恢复记录
PASS settings teardown and editor start faults
PASS return to scene, preview and pending filter
PASS repeated edits x20, keyboard/mouse release, combat, manual resume and save
PASS journey
```

### 工作树分级测试，退出码 1

```sh
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
```

```text
/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua: tests/ui_tiers.lua:230: 13
stack traceback:
	[C]: in function `assert'
	tests/ui_tiers.lua:230: in main chunk
	[C]: ?
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS paired rows	4
PASS shared rows open and close	42	155	86
PASS common view keeps every setting reachable	81	254	315
PASS entry pages only show their own rows	7	15	5
PASS task phrases
```

### 699 项可达性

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
python3 tests/run_settings_v2.py "$L" "$D/settings" --regression
```

```text
('ui_tiers', 'zhCN', '1.0', 'orbs') /private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua: tests/ui_tiers.lua:230: 13
stack traceback:
	[C]: in function `assert'
	tests/ui_tiers.lua:230: in main chunk
	[C]: ?
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS paired rows	4
PASS shared rows open and close	42	155	86
PASS common view keeps every setting reachable	81	254	315
PASS entry pages only show their own rows	7	15	5
PASS task phrases

36bdc9cc0b37286760ba16070819b9a78113c4d4adbf21b4a55ec5431a80c597 {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 1
/private/tmp/dfui-wpj.1XofMB7P/settings/isolated-v2-ai9e046l removed: True
```

### 预设回归

```sh
python3 tests/run_presets.py "$L" "$D/presets-final"
```

```text
36bdc9cc0b37286760ba16070819b9a78113c4d4adbf21b4a55ec5431a80c597 15 checks, 0 failed
/private/tmp/dfui-wpj.1XofMB7P/presets-final/isolated-p1-pro85yl6 removed True
```

### 仅在标准输入模拟合入第 230 行

直接用标准输入时 Lua 5.0.3 不会按脚本文件方式填充 arg，首次尝试无法读取测试参数。下列命令通过 -e 显式提供相同参数，未写回文件。

```sh
sed 's/assert(n==12,n)/assert(n==13,n)/' tests/ui_tiers.lua | "$L" -e 'arg={"zhCN","1.0","orbs"}' -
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
PASS merged navigation	13
PASS editor links
PASS tiers
```

### 双清单全局外观矩阵

覆盖 1366×768、1920×1080、2560×1440、3440×1440，八语，设置字号 0.7 至 1.5 每档 0.1，模拟界面缩放 1.0 和 0.8。窗口缩放为 0.85，逐组数值见临时目录 views.csv。每个进程做八组窗口及全局行边界检查，随后执行一次完整操作断言。

```sh
python3 - "$L" "$D" <<'PY'
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import sys,subprocess,itertools,csv
sys.path.insert(0,"tests")
from run_help import LANGS,FONTS,SIZES
lua,root=sys.argv[1],Path(sys.argv[2])
def run(case):
    lang,font,toc=case
    p=subprocess.run([lua,"tests/ui_global_look.lua",lang,font,"orbs",toc],
                     stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    (root/("-".join(case)+".log")).write_text(p.stdout)
    assert p.returncode==0,(case,p.stdout)
    return [s.split("\t")[1:]+[toc] for s in p.stdout.splitlines() if s.startswith("VIEW\t")]
cases=list(itertools.product(LANGS,FONTS,("main","fix")))
with ThreadPoolExecutor(3) as pool:
    rows=[row for case in pool.map(run,cases) for row in case]
with (root/"views.csv").open("w") as f:
    writer=csv.writer(f)
    writer.writerow("width height locale font ui_scale frame_scale effective_scale toc".split())
    writer.writerows(rows)
assert {((int(w),int(h)),l,z,float(s),t) for w,h,l,z,s,a,b,t in rows}==set(itertools.product(SIZES,LANGS,FONTS,(1,.8),("main","fix")))
assert len(rows)==1152
print("PASS ui_global_look",len(cases),"cases,",len(rows),"views, 2 TOCs x 4 resolutions x 8 locales x 9 font scales x 2 UI scales")
PY
```

```text
PASS ui_global_look 144 cases, 1152 views, 2 TOCs x 4 resolutions x 8 locales x 9 font scales x 2 UI scales
```

### 侧栏旅程八语九档字号

主清单共 72 个进程，均验证入口和跳转。该用例的侧栏点击使用夹具初始分辨率 1366×768、界面缩放 1.0。

```sh
python3 - "$L" "$D" <<'PY'
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import sys,subprocess,itertools
sys.path.insert(0,"tests")
from run_help import LANGS,FONTS
def run(case):
    lang,font=case
    proc=subprocess.run([sys.argv[1],"tests/ui_v2_journey.lua",lang,font,"orbs"],
                        stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    (Path(sys.argv[2])/("journey-"+lang+"-"+font+".log")).write_text(proc.stdout)
    assert proc.returncode==0 and "PASS journey" in proc.stdout,(case,proc.stdout)
with ThreadPoolExecutor(3) as pool:
    print("PASS ui_v2_journey",len(list(pool.map(run,itertools.product(LANGS,FONTS)))),"cases")
PY
```

```text
PASS ui_v2_journey 72 cases
```

### 无新键档案与第二期对照

修改前从本工作树复制四份运行文件至 $D/before，保留相对路径。下列临时探针只在 before 轮从这些副本加载四份文件，after 轮使用工作树。对比每组老档案中四行的值与输入控件文字，另断言显示过程中未写入工作档案。

```sh
cat > "$D/compare.lua" <<'LUA'
local out,load=print,dofile
if arg[4]=="before" then
    function dofile(path)
        if path=="modules/gui/workspace_v2.lua" or path=="modules/gui/global_look.lua"
            or path=="data/global_look.lua" or path=="data/global_look_locale.lua" then
            path=arg[5].."/before/"..path
        end
        return load(path)
    end
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S=dofile("tests/ui_settings_v2.lua")
local page=DFUI.gui.GlobalLook
local original=DFUI.tempDB
local function fill(g,n,v)
    for i=1,n do
        local r=S.entries[g.ids[i]]
        DFUI.tempDB[r.m][r.k]=DFUI.Tweaks.Clone(v)
    end
end
for i=0,31 do
    DFUI.tempDB=DFUI.Tweaks.Clone(original)
    DFUI.tempDB.Ui.darkFrames=math.mod(i,2)==0
    DFUI.tempDB.PVPIcon.pvpDark=math.mod(i,3)==0
    fill(page.groups[1],math.mod(i,12),.7)
    fill(page.groups[2],math.mod(i,11),{.3,.3,.3})
    fill(page.groups[3],math.mod(i,14),{.6,.6,1})
    if i>=16 then fill(page.groups[4],7,"Prototype") end
    local before=DFUI.Tweaks.Clone(DFUI.tempDB)
    W:Open(page.name)
    assert(W.SameSnapshot(before,DFUI.tempDB))
    for j,g in ipairs(page.groups) do
        local v=g.row.value
        out(i,j,type(v)=="table" and table.concat(v,",") or v,g.row.input.text:GetText())
    end
end
LUA
for lang in zhCN zhTW enUS deDE frFR esES ruRU koKR; do
    for mode in before after; do
        "$L" "$D/compare.lua" "$lang" 1.0 orbs "$mode" "$D" > "$D/$mode-$lang.txt" || exit 1
    done
    cmp "$D/before-$lang.txt" "$D/after-$lang.txt" || exit 1
    echo "PASS legacy $lang 32 profiles x 4 values and captions"
done
```

```text
PASS legacy zhCN 32 profiles x 4 values and captions
PASS legacy zhTW 32 profiles x 4 values and captions
PASS legacy enUS 32 profiles x 4 values and captions
PASS legacy deDE 32 profiles x 4 values and captions
PASS legacy frFR 32 profiles x 4 values and captions
PASS legacy esES 32 profiles x 4 values and captions
PASS legacy ruRU 32 profiles x 4 values and captions
PASS legacy koKR 32 profiles x 4 values and captions
```
