# 工作包 H · 完整姓名板常用页组合控件

「只看常用」下，完整姓名板的「常用」分页有 10 个常用行。其中 8 行现在可直接编辑 19 个角色草稿字段。另 2 行为姓名板布局、满血友方只显示姓名。下方 3 条折叠线仍可打开大小与位置、更多选项、单独配色与字体。

## 逐条交付

| 任务书中的行 | 状态 | 同行控件和断言覆盖的字段 |
| --- | --- | --- |
| 仇恨变色 | 已做 | 多选血条 `combatBar`、攻击对象标记 `attackMarker`、边框 `combatBorder`。未安装 SuperWoW 时标明依赖，可先保存偏好。 |
| 减益图标 | 已做 | 多选图标 `showDebuffs`、关键优先 `prioritizeDebuffs`、仅自己施加 `ownDebuffs`。关闭图标后子项置灰。 |
| 头顶施法条 | 已做 | 多选施法条 `castbar`、法术名 `castSpellName`。关闭施法条后法术名置灰。 |
| 敌方与友方显示方式 | 已做 | 左右两个下拉分别标明敌方 `showHostile` 和友方 `showFriendly`。逐一检查继承、显示、隐藏和编码 `inherit`、`1`、`0`。 |
| 施法条范围与重要法术高亮 | 已做 | 多选仅目标 `castTargetOnly`、高亮重要法术 `importantCasts`。跟随上一行的施法条开关。 |
| 生命值文字 | 已做 | 开关 `showHP` 与格式 `hpFormat` 同行。关闭时格式不可改，原值仍在。逐项检查 `percent`、`cur`、`curperc`、`curmax`、`curmaxs`、`curmaxperc`、`curmaxpercs`、`deficit`。 |
| 目标强调 | 已做 | 多选发光 `targetGlow`、边框 `targetHighlight`、放大 `targetZoom`。 |
| 血条用职业色 | 已做 | 多选敌方 `enemyClassColor`、友方 `friendlyClassColor`。通用职业色关闭时整组置灰并提示上级。 |

| 共同要求 | 状态与验证 |
| --- | --- |
| 复用多选支持 | 已做。6 个多选用 `CreateIndiDropDown` 和 `btn.isItemChecked`。点选后菜单可继续使用。上级开关触发页面重建时重新打开同一菜单。禁用的子项保留勾选偏好，下拉摘要只列出上级允许的项。 |
| 草稿、差异、应用 | 已做。组合控件调用 V2 的 `work:Stage`，由 `P:DraftEdit` 生成草稿。存档有无效字段时提示先修复，避免进入 `P:Edit` 的即时修复分支。已测待重载计划和无效存档保护。跨三行同时改动敌方、友方、生命格式、目标边框，核对差异页和确认框出现时角色档案、运行配置均未改动。确认后检查四项模拟存档值、运行配置、未知字段及之前已应用的宽度。 |
| 逐项切换与放弃 | 已做。逐个点选 15 个多选成员、14 个枚举选项及生命值文字开关。检查控件回显、类型化配置、差异字段与序列化草稿。选回初始选项时差异消失，其他值经底栏放弃后恢复。基础模式的 `Nameplates.castbar` 和通用 `Nameplates.classColor` 不写入角色草稿。 |
| 每行可展开 | 已做。左侧加号展开原控件，减号收起。逐行检查成员顺序、原控件身份、滚动可见及收起隐藏。另用法术名验证组合与原控件双向同步。星号单独占位，避免草稿变化挤动标题。 |
| 116 项可达，完整视图不变 | 已做。常用 21 项加 18、69、8 项，原控件逐一编辑和放弃。切换常用视图前后比对完整视图 6 签原顺序、控件身份和标题。另由 `ui_delivery` 核对 583 项普通设置及 116 项姓名板设置。 |
| 八语与兼容 | 已做。组合标题、短名及枚举值随客户端语言，展开后原控件沿用独立姓名板语言。增加 9 条八语短名。未改配置键、默认值、战斗事件、依赖或存档格式。 |

## 文件与边界

- `data/plate_settings.lua` 提供组合短名映射。分组复用 `commonRows`、`SettingRows` 和 `SettingTiers`。
- `modules/gui/plate_locale.lua` 在已有的 `add(...)` 表内补齐短名。
- `modules/gui/plate_search.lua` 新建并复用 8 行控件，处理依赖、草稿同步和展开。组合控件独立于完整视图的原控件与共享行池。
- `tests/ui_plate_tiers.lua` 增加实际菜单点击、草稿、联动、应用与边界断言。离线框架的 `GetChildren` 默认不返回子项，初测无法枚举弹出菜单项。专项测试在创建组合行时用夹具记录的父子关系补齐该方法，实际按钮与点击脚本均来自插件。运行时代码也会在提交前重新检查依赖。
- **未做及原因**　H 没有未实现条目，也没有归属外改动需求。`tools.lua`、清单和回归脚本均未改，设置回归已经登记八语 `ui_plate_tiers`。开工时在本工作树执行 `git status --short`，Git 自动读取关联仓库的共享索引并对 `._pack-*.idx` 报 `non-monotonic index`。未修复索引，后续使用工作树文件与临时原件核对范围。未提交、切分支或推送。

## 离线自测

修改前设置回归 76/76。修改后八语专项、`ui_tiers`、`ui_delivery`、设置回归 76/76 和预设回归 15/15 全部通过。双清单矩阵 144/144，另测八语 1.5 倍字号和静态字体。以下均按退出码判定，使用指定的 Lua 5.0.3。输出根目录为 `/private/tmp/dfui-wph.gFQQS5LO`，复跑时从工作树根按顺序执行，`mktemp` 会创建新目录。预设脚本自行创建尚不存在的子目录。以下保留命令的输出原文，包括回归脚本自身截取的首例尾段。

### 修改前基线

```sh
set -eo pipefail
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
T=$(mktemp -d /private/tmp/dfui-wph.XXXXXXXX)
{ "$L" -v; python3 tests/run_settings_v2.py "$L" "$T/baseline" --regression; } 2>&1 | tee "$T/baseline.log"
```

```text
Lua 5.0.3  Copyright (C) 1994-2006 Tecgraf, PUC-Rio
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
/private/tmp/dfui-wph.gFQQS5LO/baseline/isolated-v2-6m1giko_ removed: True
```

### 修改后专项和回归

```sh
(
    for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
        "$L" tests/ui_plate_tiers.lua "$lang" 1.0 orbs
    done
    "$L" tests/ui_tiers.lua zhCN 1.0 orbs
    "$L" tests/ui_delivery.lua zhCN 1.0 orbs
    python3 tests/run_settings_v2.py "$L" "$T/settings" --regression
    python3 tests/run_presets.py "$L" "$T/presets"
) 2>&1 | tee "$T/suite.log"
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	zhCN	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	zhCN	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	enUS	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	enUS	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	zhTW	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	zhTW	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	deDE	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	deDE	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	frFR	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	frFR	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	esES	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	esES	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	ruRU	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	ruRU	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	koKR	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS plate combos	koKR	6 multi + 1 pair + 1 double	15	toggles	14	choices, HP switch and discard
PASS dependent menus, saved child values and expanded controls
PASS pending plan and invalid profile guards
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS plate combo diff, confirmation and apply	4
PASS full view before and after	6	tabs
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

c035a4d43c020a620d5d106a74ce3e550c054e9c21bfa1631566d07596e56fef {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 0
/private/tmp/dfui-wph.gFQQS5LO/settings/isolated-v2-j8zai3y8 removed: True
c035a4d43c020a620d5d106a74ce3e550c054e9c21bfa1631566d07596e56fef 15 checks, 0 failed
/private/tmp/dfui-wph.gFQQS5LO/presets/isolated-p1-18gn3m2r removed True
```

### 语言与静态字体补测

```sh
(
    for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
        "$L" tests/ui_locales.lua "$lang" 1.5 orbs | tail -1
    done
    "$L" tests/ui_plate_font.lua
) 2>&1 | tee "$T/locale.log"
```

```text
PASS locales	zhCN	699	116	343	94
PASS locales	enUS	699	116	343	130
PASS locales	zhTW	699	116	343	94
PASS locales	deDE	699	116	343	130
PASS locales	frFR	699	116	343	130
PASS locales	esES	699	116	343	130
PASS locales	ruRU	699	116	343	130
PASS locales	koKR	699	116	343	130
GLYPHS	zhTW	120	260
GLYPHS	koKR	120	200
GLYPHS	ruRU	120	117
PASS static plate font
```

### 双清单专项矩阵

```sh
python3 - "$L" "$T" <<'PY' 2>&1 | tee "$T/matrix.log"
from concurrent.futures import ThreadPoolExecutor
from itertools import product
from pathlib import Path
import csv, subprocess, sys
sys.path.insert(0, "tests")
from run_help import LANGS, FONTS, SIZES
lua, out = sys.argv[1], Path(sys.argv[2])
cases = list(product(("main","fix"), LANGS, FONTS))
def run(case):
    toc, lang, font = case
    p = subprocess.run([lua, "tests/ui_plate_tiers.lua", lang, font, "orbs", toc, "views"],
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    (out/("-".join(case)+".log")).write_text(p.stdout)
    if p.returncode: raise RuntimeError(case, p.stdout)
    rows = [line.split("\t")[1:] for line in p.stdout.splitlines() if line.startswith("VIEW\t")]
    assert len(rows)==8 and {(int(w),int(h),l,f,float(u)) for w,h,l,f,u,_,_ in rows} == {
        (w,h,lang,font,s) for w,h in SIZES for s in (1,.8)}
    return [[toc]+row for row in rows]
with ThreadPoolExecutor(3) as pool:
    rows = [row for result in pool.map(run,cases) for row in result]
with (out/"views.csv").open("w") as f:
    writer = csv.writer(f)
    writer.writerow("toc width height locale font ui_scale frame_scale effective_scale".split())
    writer.writerows(rows)
print(len(cases), "plate cases, 0 failed,", len(rows), "layouts, preview on and off")
PY
```

```text
144 plate cases, 0 failed, 1152 layouts, preview on and off
```

普通和 Fix 清单各跑 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR，设置字号倍率取 0.7、0.8、0.9、1.0、1.1、1.2、1.3、1.4、1.5。每个进程的首屏布局检查覆盖 1366×768、1920×1080、2560×1440、3440×1440 和界面缩放 1.0、0.8，每组都开关预览，检查窗口、可见行、标题区域、展开按钮和组合控件的 UI 单位边界。逐项点击、放弃与确认在每个进程中各跑一轮。窗口缩放为 0.85，字号倍率、界面缩放、窗口缩放和有效缩放分列记录在 `$T/views.csv`。各进程输出留在同一临时目录。

## 实机待验

未启动游戏或浏览器，未联网。上述组合的实际字形、折行和截字、菜单层级与滚动裁剪、鼠标热区、同状态下相对 Dragonflight 10.1 的物理像素边缘均待验。客户端中还需用隔离档案检查连续多选、跨语言字体回退、提交后重载与重新登录、安装和未安装 SuperWoW 时的战斗色及攻击对象标记、目标切换与施法显示。离线断言仅覆盖模拟框架和配置流程。
