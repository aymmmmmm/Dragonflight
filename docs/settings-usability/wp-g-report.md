# 工作包 G 交付说明

「只看常用」的组合控件从 31 组增加到 **39 组，共 41 行**。25 行多选、13 行格式、2 行档位、1 行目标箭头配对。第 35、52 组各跨两页，计组时各算一次。原有 4 组配对另计。按原组号对 1–53 逐一断言，排除 5、7、8、23–30、38、46、51。

## 逐条交付

| 任务 | 状态 | 实现和断言 |
| --- | --- | --- |
| 1 · 第 1 组护盾吸收显示 | 已做 | 多选包括吸收段、护盾数字、缩写数值。护盾数字取决于玩家数值，缩写还取决于护盾数字。吸收段独立。格式仅在「+」中出现，逐一选择 `(N)`、`N`、`+N`，验证写入、回调及还原。 |
| 1 · 第 6 组小队使用团队框架 | 已做 | 小队模式控制小队宠物。隐藏原小队框独立，在团队框架可见时也能生效，依据 `core/tweaks.lua` 和 `modules/unit/raid.lua`。先开启宠物再关闭小队模式，验证原值保留、按钮置灰和摘要更新。 |
| 1 · 第 11、14、16、19 组增益与减益 | 已做 | 宠物、小队、玩家、目标各有五项。增益控制增益计时，减益控制减益计时，转圈同时要求减益和减益计时。`modules/unit/auras.lua` 的 `UpdateDebuffs` 只在计时分支中启动旋转动画。另测巨龙小队头像启用且增强光环关闭时，仅显隐两项可点。 |
| 1 · 第 36 组声望条与文字 | 已做 | 声望文字控制悬停和获得声望后显示 5 秒，自动追踪阵营独立。关闭文字后，两个子项保留勾选且不计入摘要。 |
| 2 · 第 5 组团队框架样式 | 已做 | 两个 ID 均从 `SettingRows` 移除，组号 5 留空，后续组号稳定。分别在「团队」「状态」检查原控件可见，绿色生命条仍依赖巨龙样式。 |
| 3 · 第 50 组目标箭头 | 已做 | 开关和样式同行。直接挂载辅助面板的字符串下拉，验证对象身份、锚点、开关灰态、8 个样式逐项写入、每次调用一次 `ApplyTargetArrowStyle`、面板文案与恢复。切页归还父框体、锚点、尺寸和可用状态。完整视图仍分两行。 |
| 4 · 第 51 组自动投骰 | 已做，按设计逐品质选择 | 不提供档位。验证总开关取消、确认、关闭，展开后逐一操作灰、绿、蓝、紫四个原菜单，每种品质轮换全部四种模式，检查其他品质零回调及最终恢复。 |
| 5 · 第 17 组战斗与休息特效、第 52 组界面红框 | 已做 | 每档检查映射、滑块范围、步长、默认值、菜单选中、键值、回调和恢复。自定义速度、不透明度、阈值及仅开一种特效均测试展开、收起和回显。辅助警报四个开关仍在独立页面。 |

七组多选复用设置的依赖链和模式判断。菜单保留灰色勾选以表达已存偏好，摘要仅统计当前生效项，零项显示「无」，一至三项列短名，超过三项显示有效数量。测试用单独的预期依赖表核对菜单，强制调用灰项点击脚本，断言所有成员值不变且零回调。前置恢复后在同一弹窗内操作子项。变更键每次回调一次且参数为新值，其他键零回调。

## 档位最终值

`modules/unit/player.lua` 的两项速度范围均为 0.4–5，两项不透明度范围均为 0.1–1，步长均为 0.1，默认值均为 1。`modules/ui/ui.lua` 的阈值范围为 5–95，步长为 5，默认 70。设计值全部在合法刻度上。

| 行 | 档位 | 开关 | 速度（战斗 / 休息） | 不透明度（战斗 / 休息） | 血量阈值 |
| --- | --- | --- | --- | --- | --- |
| 战斗与休息特效 | 关 | 两项关 | 不写 | 不写 | — |
| 战斗与休息特效 | 柔和 | 两项开 | 0.7 / 0.7 | 0.5 / 0.5 | — |
| 战斗与休息特效 | 明显 | 两项开 | 1 / 1 | 1 / 1 | — |
| 低血量红框 | 关 | 关 | — | — | 不写 |
| 低血量红框 | 血量低于 35% | 开 | — | — | 35 |
| 低血量红框 | 血量低于 50% | 开 | — | — | 50 |
| 低血量红框 | 血量低于 70% | 开 | — | — | 70 |

关闭红框时按保留阈值处理。两个关闭档匹配时都忽略未写的滑块。红框文案沿用任务书的「低于」，战斗模块原判断是 `hp <= threshold`，恰好等于阈值时也会触发。没有修改战斗模块或响应时机。

## 文件与边界

- `data/settings_combos.lua` 声明组合、展开专属成员和档位。`data/combo_locale.lua` 补充八语文案。`data/settings_tiers.lua` 拆分第 5 组。
- `modules/gui/tools.lua` 在弹窗打开和连续选择时更新逐项可用状态，提交前再次检查。借用的箭头下拉在原刷新完成后重新适配文字。`modules/gui/workspace.lua` 按组处理依赖、摘要、配对挂载和归还。
- `tests/ui_combos.lua` 和 `tests/ui_tiers.lua` 增加上述断言，复用已登记的两个测试。没有新增配置键、外部依赖或清单条目。两份 TOC 均已加载数据，回归驱动已登记测试。G 无需修改归属外文件。导航仍按本工作树的 12 个入口验收，合入 J 时再由验收人将 `ui_tiers.lua` 的入口数断言和注释改为 13。
- 开发时复现了展开后勾选玩家增益、收起时组合行消失的情况。原工作区复选框未调用面板依赖钩子，现按本组成员刷新，并用展开、切换、收起、恢复覆盖。另用估算字宽复现德语长样式名超过原 190 UI 单位的按钮，现利用行内余量将该按钮宽度放到最多 276 UI 单位，切换后重新适配并检查字宽。
- 没有未完成的 G 任务。沿用窄窗口或列表不足 478 UI 单位时逐项展开的规则。未触碰真实存档。启动时 `git status --short` 对共享 Git 元数据中的 `._pack-*.idx` 报 `non-monotonic index`，未修复索引，后续使用工作树文件和临时原件核对。未提交、切分支、推送、联网或启动游戏、浏览器。

## 离线自测命令与结果原文

从工作树根执行。按进程退出码判定，以下验收命令均为 0。临时根目录为 `/private/tmp/dfui-wpg.FeFYpNvp`，重跑会生成新目录。预设脚本自行创建不存在的子目录。下文保留脚本原始输出，包括设置脚本自行截取的首例尾段。

### 修改前基线

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
T=$(mktemp -d /private/tmp/dfui-wpg.XXXXXXXX)
set -o pipefail
"$L" -v
python3 tests/run_settings_v2.py "$L" "$T/baseline" --regression 2>&1 | tee "$T/baseline.log"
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
/private/tmp/dfui-wpg.FeFYpNvp/baseline/isolated-v2-qpb3hpfy removed: True
```

### 最终专项、分级与可达性

主清单八语，以及 Fix 清单简中。每次组合测试输出的 236 次点选、278 次回调和 2 次确认统计截至自动任务与组合行检查结束，投骰另测。分级用例的 5 行配对包含原有 4 行和目标箭头。可达性用例覆盖普通项 583 和完整姓名板字段 116，共 699 项，姓名板部分只测定位。

```sh
mkdir -p "$T/final/views"
T="$T/final"
{
    for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
        "$L" tests/ui_combos.lua "$lang" 1.0 orbs || exit 1
    done
    "$L" tests/ui_combos.lua zhCN 1.0 orbs fix &&
    "$L" tests/ui_tiers.lua zhCN 1.0 orbs &&
    "$L" tests/ui_delivery.lua zhCN 1.0 orbs
} 2>&1 | tee "$T/direct.log"
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	zhCN	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	enUS	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	zhTW	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	deDE	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	frFR	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	esES	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	ruRU	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	koKR	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS groups	39	rows	41	dependent menus, shield format, arrow styles and tier values
PASS combos	zhCN	25	13	2	picks	236	callbacks	278	confirmed	2
PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore
PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS home starter list	478
PASS tiers cover every route	699
PASS separate raid style controls
PASS paired rows	5
PASS shared rows open and close	41	155	86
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
```

### 最终设置回归与预设回归

```sh
python3 tests/run_settings_v2.py "$L" "$T/settings" --regression 2>&1 | tee "$T/settings.log" &&
python3 tests/run_presets.py "$L" "$T/presets" 2>&1 | tee "$T/presets.log"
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

474af81cdbbe1f9184c9aa1e7de668a1398236fc7e96cec20bcd83be86f1c558 {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 0
/private/tmp/dfui-wpg.FeFYpNvp/final/settings/isolated-v2-7j9e4x4x removed: True
474af81cdbbe1f9184c9aa1e7de668a1398236fc7e96cec20bcd83be86f1c558 15 checks, 0 failed
/private/tmp/dfui-wpg.FeFYpNvp/final/presets/isolated-p1-5m4b3e0z removed True
```

### G 专项布局矩阵

主清单按 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR 和 0.7 至 1.5 每档 0.1 的设置字号倍率，共 72 个进程。每进程做一次完整交互检查，再依次模拟 1366×768、1920×1080、2560×1440、3440×1440 和界面缩放 1.0、0.8，检查窗口边界、行内标签与控件位置及 41 行的挂载。界面缩放、窗口缩放 0.85、有效缩放和设置字号倍率分别记录在临时目录 `views/views.csv`，逐进程输出在 `views/*.log`。字宽采用与 `ui_installer_cards.lua` 一致的估算方式。以下为临时驱动及汇总输出。

```sh
cat > "$T/matrix.py" <<'PY'
import csv,itertools,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0,"tests")
from run_help import LANGS,FONTS,SIZES
lua,out=sys.argv[1],Path(sys.argv[2])
def run(case):
    lang,font=case
    p=subprocess.run([lua,'tests/ui_combos.lua',lang,font,'orbs','main','matrix'],capture_output=True,text=True)
    (out/(lang+'-'+font+'.log')).write_text(p.stdout+p.stderr)
    if p.returncode:
        print(case,p.stderr,flush=True)
        raise SystemExit(1)
    return [line.split('\t')[1:] for line in p.stdout.splitlines() if line.startswith('VIEW\t')]
with ThreadPoolExecutor(max_workers=4) as pool:
    rows=[r for group in pool.map(run,itertools.product(LANGS,FONTS)) for r in group]
assert len(rows)==576
assert {((int(w),int(h)),lang,font,float(ui)) for w,h,lang,font,ui,win,eff,n in rows if n=='41'}==set(itertools.product(SIZES,LANGS,FONTS,(1,.8)))
with (out/'views.csv').open('w') as f:
    writer=csv.writer(f)
    writer.writerow(['width','height','locale','font','ui_scale','frame_scale','effective_scale','rows'])
    writer.writerows(rows)
print("PASS ui_combos 72 cases, 576 views x 41 rows, 0 failed")
PY
python3 "$T/matrix.py" "$L" "$T/views" 2>&1 | tee "$T/matrix.log"
```

```text
PASS ui_combos 72 cases, 576 views x 41 rows, 0 failed
```

## 游戏内实机验收

全部待验。离线夹具能检查设置写入、回调分发和 UI 单位下的布局，无法验证客户端实际字形和物理像素。需用隔离档案核对八语长文案、弹窗层级和裁剪、灰项点击、连续多选、箭头换样与切页归还、原生小队框显隐、光环计时和转圈、护盾与声望文字、战斗与休息特效、低血量临界点和重载持久化。在相同分辨率、有效缩放与状态下对照 Dragonflight 10.1，静态边缘偏差目标为 1 物理像素以内。
