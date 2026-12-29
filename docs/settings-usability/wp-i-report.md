# 工作包 I · 方案卡片的五条要点

## 交付范围

三张方案卡片在欢迎页同时显示五组要点，顺序和纵向位置一致。所有要点直接可见，悬停可读完整名称。表中位置以 1920×1080、界面缩放 1.0 为例，尺寸为 UI 单位。

| 基础方案 | 玩家 / 目标 | 主条缩放 / 额外条数 | 团队宽 × 高 / 每列人数 | 姓名板宽 × 血条高 | 增益图标大小 / 小地图 |
| --- | --- | --- | --- | --- | --- |
| 巨龙经典 | 中下两侧 | 100% / 1 | 72 × 36 / 5 | 86 × 4 | 25 / 圆形 |
| 巨龙远征 | 中下两侧 | 100% / 4 | 64 × 32 / 10 | 120 × 8 | 26 / 方形 |
| 紧凑布局 | 中下靠近两边 | 90% / 1 | 56 × 28 / 5 | 76 × 4 | 20 / 圆形 |

只修改 `modules/gui/installer.lua`、`modules/gui/installer_view.lua`、`data/installer_locale.lua`、`tests/ui_installer_cards.lua`，另写本报告。两份清单和设置回归已登记原有文件与测试，无需改动共享文件。预设、默认值、配置键、设置视图、战斗逻辑和依赖均未改动。

## 逐项对照

1. **已做 · 玩家与目标头像位置。** `PresetView:Anchor` 将九种锚点与偏移按 `GetScreenSizeFor(UIParent)` 换算到屏幕比例，和模拟 HUD 共用。卡片读取预览限制位置前的坐标。左右各占屏宽三分之一，纵向距顶 40% 到 60% 算中部。玩家居左、目标居右且两者距顶都在 60% 到 80% 之间时合写「中下两侧」，两侧边距都小于屏宽六分之一时写「中下靠近两边」。其余位置分别标明。测试从原始锚点、距边偏移和屏幕尺寸核对三卡，另改横纵偏移与锚点，覆盖九个方位及部分字段缺失。
2. **已做 · 主动作条缩放和额外条数。** 以百分比显示 `Bars.mainBarScale`，逐个统计 `multiBarOneShow` 到 `multiBarFourShow`。测试从原始数据独立计数，将远征四条依次关闭，断言从 4 降到 0，验证显式关闭能覆盖默认开启的第四条。另改紧凑布局缩放到 120%。
3. **已做 · 团队方格。** 对照 `Raid.width`、`height`、`rows`。先只改紧凑方案的宽度 56 → 68，在同一张卡片重绘后检查文字改变、另两张卡片值正确。再改高度、每列人数，断言显示「68 × 39 / 10」。
4. **已做 · 姓名板。** 经典按预设服务的巨龙样式 `PlateSettings.dragonflight` 取值，紧凑覆盖 `Plate.width` 和 `healthHeight`，远征经 `Plates:PresetFields` 解码。测试直接对照远征的 `plates.nameplates.width` 和 `heighthealth` 原始字符串，还分别改成 129 × 11 和紧凑的 97 × 7，核对单字段缺省回退。
5. **已做 · 增益图标与小地图。** 从 `Auras.buffBarSize` 和 `Map.mapSquare` 生成大小及圆形或方形译文。断言三卡原始值、图标改为 29、两种形状互换及默认圆形。
6. **已做 · 缺省值与数据联动。** 普通字段只在缺失时读 `DFUI.defaults`，位置回退到 `DFUI.defaultFramePos`，姓名板回退到巨龙基础样式。测试在内存副本中替换预设、清空整组、恢复，再对照模拟存档快照。测试角色的动作条和增益大小故意设为 110% 和 30，以排除误读当前档案。
7. **已做 · 八语及布局。** 新增 18 个八语词条，复用现有圆形、方形等译文。初测德语、西语和俄语逐个写头像位置会截断，改用上述合并短语并缩短分列文案。卡片由 129 × 126 改为 129 × 218，保留两排五个职责和「更多选项」。下方三个入口由 70 降至 42 高，仍有图标、标题、说明和箭头。空预设库单独使用原尺寸。测试对窗口、卡片内文字、职责、入口、预览区、说明与底栏做边界和交叠断言，核对文字未截断、估算字宽和字号，以及入口点击、返回、跳过和确认流程。

## 取值口径与待验项

- **已做**　卡片比较基础方案，职责、职业、场景、手改保护和应用范围仍由原服务合成。右侧预览及差异页显示候选结果。例如治疗职责可能改变团队尺寸。测试覆盖三种布局 × 五种职责的预览、差异、确认、提交后的目标档案和模拟重载次数。
- **未做及原因**　工作包 I 无缺项。按任务要求未启动游戏、浏览器或联网。实机全部待验，离线字宽和矩形检查无法确认真实字体回退、图层、鼠标热区、悬停提示、实际重载持久性或与 Dragonflight 10.1 的 1 物理像素对齐。
- **环境记录**　初始工作树状态检查时，Git 对关联对象库的 `._pack-*.idx` 报 `non-monotonic index`。未修复索引，后续使用临时原件和工作树文件核对改动。未提交、切分支或推送。

## 离线自测命令与结果原文

从工作树根运行，仅使用指定的 Lua 5.0.3。临时根目录为 `/private/tmp/dfui-wpi.MubFLxEV`。下列输出取自各次运行日志，包括回归脚本自身截取的首例尾段。所有正式命令退出码均为 0。

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
T=$(mktemp -d /private/tmp/dfui-wpi.XXXXXXXX)
```

### 开工前设置基线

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

d2b4ec5accc2c3f81e5edbebca6df363e22ed54e28ecfed650550909cddb1025 {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 0
/private/tmp/dfui-wpi.MubFLxEV/baseline/isolated-v2-ekcfyn6y removed: True
```

### 八语专项，设置字号 1.0

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_installer_cards.lua "$lang" 1.0 orbs || exit 1
done
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	zhCN	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	zhCN
PASS navigation, confirmation guards and skip	zhCN
PASS installer cards	zhCN	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	enUS	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	enUS
PASS navigation, confirmation guards and skip	enUS
PASS installer cards	enUS	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	zhTW	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	zhTW
PASS navigation, confirmation guards and skip	zhTW
PASS installer cards	zhTW	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	deDE	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	deDE
PASS navigation, confirmation guards and skip	deDE
PASS installer cards	deDE	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	frFR	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	frFR
PASS navigation, confirmation guards and skip	frFR
PASS installer cards	frFR	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	esES	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	esES
PASS navigation, confirmation guards and skip	esES
PASS installer cards	esES	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	ruRU	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	ruRU
PASS navigation, confirmation guards and skip	ruRU
PASS installer cards	ruRU	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	koKR	1.0	4 resolutions	UI 1.0 / 0.8
PASS five facts, nine positions, preset edits, defaults and restore	koKR
PASS navigation, confirmation guards and skip	koKR
PASS installer cards	koKR	1.0	15	previews and confirmed applications
```

### 设置分级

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

### 设置可达性

普通设置 583 项、姓名板 116 项，共 699 项可达。

```sh
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
DELIVERY plates	116
DELIVERY	583	reached	583	folded	316	written	582	heard	517	fixed	1	explained	0	clicked	306	dragged	156	asked	13	greyed	32
PASS every setting is reachable and delivered
```

### 完工设置回归

```sh
python3 tests/run_settings_v2.py "$L" "$T/settings" --regression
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

7b570587f627fb85882a940f4dfb0f03c8f38182062768869c099c73c321f4ae {'Dragonflight.toc': 236, 'Dragonflight-Fix.toc': 237} 76 cases, failed 0
/private/tmp/dfui-wpi.MubFLxEV/settings/isolated-v2-zuqbn8rq removed: True
```

### 预设回归

调用时输出子目录尚不存在。

```sh
python3 tests/run_presets.py "$L" "$T/presets"
```

```text
7b570587f627fb85882a940f4dfb0f03c8f38182062768869c099c73c321f4ae 15 checks, 0 failed
/private/tmp/dfui-wpi.MubFLxEV/presets/isolated-p1-slwv6ohd removed True
```

### 双清单欢迎页矩阵

临时驱动按退出码验证每个进程，逐条核对 VIEW 记录的清单、语言、字号、分辨率与界面缩放组合。每个进程模拟 1366×768、1920×1080、2560×1440、3440×1440，界面缩放分别为 1.0 和 0.8。字号、界面缩放、向导窗口缩放及有效缩放分列记录在临时目录的 `views.csv`。每次进程在最后一组尺寸下另跑改值、恢复和 15 种布局职责组合。以下为汇总输出原文。

```sh
python3 "$T/matrix.py" "$L"
```

```text
PASS ui_installer_cards 144 processes, 1152 views, 2 TOCs x 8 languages x 9 font scales x 4 resolutions x 2 UI scales
```

复跑可将以下驱动保存到同一临时目录的 `matrix.py`。

```python
import csv, itertools, pathlib, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
out=pathlib.Path(__file__).parent
langs='zhCN zhTW enUS deDE frFR esES ruRU koKR'.split()
fonts=[f'{i/10:.1f}' for i in range(7,16)]
sizes=[(1366,768),(1920,1080),(2560,1440),(3440,1440)]
cases=list(itertools.product(['main','fix'],langs,fonts))
def run(case):
    toc,lang,font=case
    proc=subprocess.run([sys.argv[1],'tests/ui_installer_cards.lua',lang,font,'orbs',toc,'views'],
                        stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    (out/('-'.join(case)+'.log')).write_text(proc.stdout)
    assert proc.returncode==0,(case,proc.stdout)
    rows=[]
    for line in proc.stdout.splitlines():
        if line.startswith('VIEW\t'):
            _,w,h,locale,fontsize,ui,window,effective=line.split('\t')
            assert (locale,fontsize)==(lang,font)
            rows.append((toc,locale,fontsize,int(w),int(h),float(ui),window,effective))
    assert len(rows)==8 and 'PASS installer cards' in proc.stdout
    return rows
with ThreadPoolExecutor(4) as pool:
    records=[row for group in pool.map(run,cases) for row in group]
assert {row[:6] for row in records}=={(*case,w,h,ui) for case in cases for w,h in sizes for ui in (1,.8)}
with (out/'views.csv').open('w',newline='') as stream:
    writer=csv.writer(stream)
    writer.writerow('toc locale font width height ui_scale window_scale effective_scale'.split())
    writer.writerows(records)
print('PASS ui_installer_cards',len(cases),'processes,',len(records),'views, 2 TOCs x 8 languages x 9 font scales x 4 resolutions x 2 UI scales')
```
