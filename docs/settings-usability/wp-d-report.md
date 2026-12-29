# 工作包 D · 完整姓名板页

## 交付范围

「只看常用」下进入完整姓名板的「常用」分页，21 项组成 10 行。姓名板布局、满血友方只显示姓名可直接操作，另 8 行按任务命名，展开后用原控件逐项修改。下方三条折叠线分别是大小与位置 18 项、更多选项 69 项、单独配色与字体 8 项。折叠时星号提示组内有草稿。若展开后第一个控件落在视口下方，列表会滚到该组。

| 文件 | 变更 |
| --- | --- |
| `data/plate_settings.lua` | 声明 10 行的顺序、代表字段和标题。组内成员复用 `SettingRows`，分级复用 `SettingTiers`。 |
| `modules/gui/plate_locale.lua` | 按 `add(...)` 的八语言列序补齐标题。复用已有的布局、目标强调、三条折叠线和按钮译文。 |
| `modules/gui/plate_search.lua` | 在登录刷新姓名板入口时一次性接入后加载的 V2 工作区。仅替换常用视图首签的列表。其余分页、按 ID 定位、差异预览、完整视图均沿用原处理。折叠状态只存在内存中。 |
| `tests/ui_plate_tiers.lua` | 核对改动前记录的六签顺序、原控件复用、折叠与滚动、116 项草稿和放弃、单项确认应用及编辑入口。 |

没有新增或修改配置键、默认值、战斗逻辑、渲染器或依赖。普通姓名板开关仍用原入口，未混入角色草稿。完整视图的六签列表含原有标题、共享冷却摘要及末尾四个普通设置。

## 方案取舍和待验项

- `triage.csv` 有 67 项明确收进更多选项。另两项 `full.gui.reloadmarker`、`full.gui.showdisabled` 标成建议删除，依照 116 项可达的要求和现有分级一并保留在更多选项。
- 常用页保留原来的其他五个分页，便于精确定位和访问非草稿的普通设置。多成员行不推断总开关。分组标题随客户端语言，原控件保留姓名板独立语言和字体回退。满血友方行在两种语言不同时沿用原控件译文。
- 收起状态的滚动列表共 13 行。首屏按行顶进入滚动视口统计，计入部分露出的行。离线预览开启时最多 7 行，收起预览时最多 12 行。
- **编辑模式目前没有可选的姓名板样例。** `modules/frames/frames.lua` 的 `Collect` 未注册该框体，`OpenAt` 只能选中已收集的框体。当前按要求隐藏按钮，仍可展开 18 项。若编辑器以原始标签「姓名板样例」注册框体，行上会出现编辑模式按钮，点击时再次核对同一框体后调用 `DFUI.Interaction:OpenAt(frame)`。已用替身验证传入对象、缺失和点击前移除三种情况。没有把设置预览画布或战斗姓名板当成可移动框体。真实选中和返回页面待有样例后实测。
- **实机待验。** 未启动游戏或浏览器。四种分辨率、八种语言和九档字号的实际字形、换行、物理像素边缘、滚动裁剪、鼠标命中、色盘拖动、草稿样例与应用后的战斗显示均待验。离线输入覆盖复选框、下拉步进、数值框、列表框和 RGBA 框，已在测试角色中打开前置开关。116 项逐项验证草稿与放弃，确认应用以宽度 112 → 134 为例。未在真实存档上执行。
- 初始 `git status --short` 报共享 Git 对象库的 `._pack-*.idx` 索引错误。未修复或进一步查询共享仓库，后续以当前工作树的修改前文件副本及文件时间核对范围。

## 验收人合入

没有需追加的运行时共享文件。两份 TOC、`docs/p0-modules.md`、`tests/run_settings_v2.py` 均未改。若要把新测试纳入例行设置回归，可由验收人在 `if args.regression:` 块内追加以下一行。当前 35 项回归不含此测试，已单独执行。

```python
            cases.extend(('ui_plate_tiers', lang, '1.0', 'orbs') for lang in LANGS)
```

## 离线自测命令和输出原文

全部使用指定 Lua 5.0.3，按退出码判定。命令从工作树根执行。复跑时新建临时目录，回归脚本各用独立子目录，预设目录在执行前不存在。本次临时根目录为 `/private/tmp/dfui-wpd.wvNQI5fg`。

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
OUT=$(mktemp -d /private/tmp/dfui-wpd.XXXXXXXX)
```

### 修改前设置基线

```sh
python3 tests/run_settings_v2.py "$L" "$OUT/baseline" --regression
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
/private/tmp/dfui-wpd.wvNQI5fg/baseline/isolated-v2-ohtpgoup removed: True
```

### 工作包 D 八种语言

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_plate_tiers.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	zhCN	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	enUS	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	zhTW	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	deDE	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	frFR	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	esES	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	ruRU	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS first screen max	koKR	1.0	7	12	4 sizes x 2 UI scales, 10 common + 3 folds
PASS editor sample present, removed and absent
PASS original inputs, draft and discard	116	21 + 18 + 69 + 8
PASS review, confirm, apply and direct jump
PASS full view before and after	6	tabs
```

### 设置分级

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

### 设置可达性和回调

```sh
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
```

### 姓名板静态字形

```sh
"$L" tests/ui_plate_font.lua
```

```text
GLYPHS	zhTW	120	260
GLYPHS	koKR	120	200
GLYPHS	ruRU	120	117
PASS static plate font
```

### 修改后设置回归

```sh
python3 tests/run_settings_v2.py "$L" "$OUT/settings" --regression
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

8ab80ae0e53525885df2fe511ded7e1939cfc68fcb5b8606e8708449bf8bbfc5 {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wpd.wvNQI5fg/settings/isolated-v2-4qozqn2w removed: True
```

### 预设回归

```sh
python3 tests/run_presets.py "$L" "$OUT/presets"
```

```text
8ab80ae0e53525885df2fe511ded7e1939cfc68fcb5b8606e8708449bf8bbfc5 15 checks, 0 failed
/private/tmp/dfui-wpd.wvNQI5fg/presets/isolated-p1-mj0q_20v removed True
```

## 补充离线检查

下列临时脚本只放在本次临时目录。为方便复跑，末尾附脚本原文。输出为各驱动程序的标准输出，逐进程日志留在临时目录。

- 双清单矩阵共 144 个 Lua 进程，覆盖普通和 Fix 清单、八种语言、设置字号倍率 0.7 至 1.5（步长 0.1）。每个进程都测试 1366×768、1920×1080、2560×1440、3440×1440，模拟 UI 缩放分别为 1.0 和 0.8。首屏共 1152 组条件，每组都切换预览。窗口缩放与字号分开计算，边界按 UIParent 有效缩放乘以窗口缩放断言。
- 姓名板专项在临时 TOC 副本运行。五个独立驱动覆盖八种语言和 15 种调用组合，另用现有 `trace_plates`、`check_release` 驱动读取跟踪、预览场景和密集同名场景。`plate_fixture.lua`、`plate_trace.lua`、`plate_crowd.lua`、`plate_scene_matrix.lua` 由对应驱动加载。
- CSV 检查使用默认夹具，首次直接打开常用模式，全部同时展开，按实际标题和 ID 比对。

### 双清单字号矩阵

```sh
python3 "$OUT/matrix.py" "$L" "$OUT/matrix"
```

```text
ui_plate_tiers 144 cases, 0 failed
```

### 姓名板专项

```sh
python3 "$OUT/plates.py" "$L" "$OUT/plateall"
```

```text
PASS plate drivers 120 / 120
PASS: runtime reads for 107 imported settings, 9 extensions, 13 alpha channels and 4 main controls
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals zhCN
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals zhTW
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals enUS
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals deDE
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals frFR
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals esES
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals ruRU
PASS: 4 resolutions x 9 settings sizes x 5 scene previews and originals koKR
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	zhCN
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	zhTW
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	enUS
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	deDE
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	frFR
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	esES
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	ruRU
PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup	koKR
```

### 逐键核对分级和中文行名

```sh
python3 "$OUT/triage.py" "$L"
```

```text
PASS triage.csv 116/116, cold open, all groups expanded, no draft
```

### 补充脚本原文

<details>
<summary>在新建的临时根目录中按文件名保存</summary>

`matrix.py`

```python
import subprocess,sys,itertools
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,'tests')
from run_help import LANGS, FONTS
out=Path(sys.argv[2])
out.mkdir()
def run(case):
    lang,font,toc=case
    p=subprocess.run([sys.argv[1],"tests/ui_plate_tiers.lua",lang,font,"orbs",toc],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    (out/('-'.join(case)+'.txt')).write_bytes(p.stdout)
    if p.returncode:
        print(case,p.stdout[-500:])
        return False
    return True
with ThreadPoolExecutor(3) as pool:
    results=list(pool.map(run,itertools.product(LANGS,FONTS,['main','fix'])))
print("ui_plate_tiers",len(results),"cases,",results.count(False),"failed")
assert all(results)
```

`plates.py`

```python
import sys, shutil, subprocess, tempfile
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,str(Path.cwd()/'tests'))
from run_help import ROOT, snapshot, LANGS
from plate_release import check_release
from plate_coverage import trace_plates
lua=Path(sys.argv[1])
out=Path(sys.argv[2])
out.mkdir()
with tempfile.TemporaryDirectory(dir=out) as tmp:
    addon=Path(tmp)/'Interface/AddOns/Dragonflight'
    snapshot(addon)
    for path in ['Dragonflight-Fix.toc','core/fix.lua','docs/native-acceptance.md']:
        (addon/path).parent.mkdir(exist_ok=True)
        shutil.copyfile(ROOT/path,addon/path)
    for p in (ROOT/'tests').glob('*.lua'):
        if not p.name.startswith('._'): shutil.copyfile(p,addon/'tests'/p.name)
    tests={'plate_native':['','super','pool','import','turtle'],'plate_combat':['','retention','finisher','judgement','logs'],'plate_render':[''],'plate_settings':[''],'plate_integration':['','data','fixture']}
    cases=[(test,lang,flag) for test,flags in tests.items() for lang in LANGS for flag in flags]
    def check(case):
        test,lang,flag=case
        p=subprocess.run([lua,'tests/'+test+'.lua',lang]+([flag] if flag else []),cwd=addon,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        (out/('-'.join(case)+'.txt')).write_bytes(p.stdout)
        if p.returncode or b'PASS' not in p.stdout: print(case,p.returncode,p.stdout[-1000:]);return False
        return True
    with ThreadPoolExecutor(4) as pool: passed=sum(pool.map(check,cases))
    print('PASS plate drivers',passed,'/',len(cases)) if passed==len(cases) else print('FAIL',passed,len(cases))
    trace_plates(addon,lua)
    check_release(lua,addon,LANGS)
    assert passed==len(cases)
```

`triage.lua`

```lua
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_CUR_PROFILE.__simple=true
W:Open("姓名板")
assert(W.plateTab==1)
for i=13,1,-1 do
    local row=W.visible[i]
    if not row.id then fire(row.button,"OnClick") end
end
local caption
for _,row in ipairs(W.visible) do
    if not row.id then caption=string.gsub(row.text:GetText(),"  ·  %d+$","")
    else
        local key=S.entries[row.id].field.def.key
        if key=="plateLayout" or key=="friendlyNameOnly" then caption=row.fullLabel end
        print(row.id,caption)
    end
end
assert(not W.draft and not DFUI_PlatesCharacter.styleHistory)
```

`triage.py`

```python
import csv,subprocess,sys
from pathlib import Path
rows=[r for r in csv.DictReader(open('docs/settings-usability/triage.csv',encoding='utf-8-sig')) if r['设置 ID'].startswith('full.')]
names={'移到编辑模式':'大小与位置','收进更多选项':'更多选项','跟随全局外观':'单独配色与字体','建议删除':'更多选项'}
expected={r['设置 ID']:names.get(r['去向'],r['新行名称']) for r in rows}
result=subprocess.check_output([sys.argv[1],Path(__file__).with_suffix('.lua'),'zhCN','1.0','orbs'],text=True)
entries=[s.split('\t') for s in result.splitlines() if s.startswith('full.')]
assert len(entries)==len(expected)==116 and dict(entries)==expected,[(k,v,expected[k]) for k,v in entries if v!=expected[k]]
print('PASS triage.csv 116/116, cold open, all groups expanded, no draft')
```

</details>
