# 工作包 C · 首次进入选方案

## 交付范围

仅改动 `modules/gui/installer.lua`，新增 `data/installer_locale.lua`、`tests/ui_installer_cards.lua` 和本报告。现有 `modules/gui/installer_view.lua` 可以直接绘制候选档案，无需修改。预设数据、预设服务、两份清单及其他共享文件均未改动。没有新增配置键、依赖或常驻脚本。

- 欢迎页左侧并排展示三张卡片，下方可选坦克、治疗、近战输出、远程输出、PvP。沿用设置皮肤、金色选中态和右侧模拟 HUD。切换方案或职责只更新草稿和预览。
- 「看看会改什么」打开原逐项差异页。「应用」把正显示的候选方案送到原确认页。只有「确认并重载」调用原有 `Commit`，继续校验战斗、档案和候选是否已变化。修改目标档案时转回差异页，保留返回卡片的路径。
- 自定义安装仍可进入布局与主题、职业与场景、范围、模块、兼容和自动操作等步骤。保留分享码导入、我的预设、自动操作直达和 `/dfui` 提示。原测试使用的入口 1、2、3 仍分别进入差异、自定义和导入，未改 `ui_presets.lua` 或 `run_presets.py`。
- 新词表按 `add(...)` 的八列顺序提供四条新文案。方案、职责、「应用」等沿用现有译文。未加载新词表时临时使用现有翻译，如「查看差异」「跳过」，避免其他语言出现简中文本。

| 卡片 | 主动作条缩放 | 增益栏图标大小（UI 单位） | 数据来源 |
| --- | ---: | ---: | --- |
| 巨龙经典 | 100% | 25 | `DFUI.defaults` |
| 巨龙远征 | 100% | 26 | `DFUI.expedition.profile` |
| 紧凑布局 | 90% | 20 | `DFUI.Presets.compact` |

卡片读取 `Bars.mainBarScale` 和 `Auras.buffBarSize`。这两个基础值不被当前职业、职责或场景层覆盖。实际生效仍受应用范围和手改保护限制。新角色继续按职业推荐职责，七项自动操作默认关闭，测试也检查了 SuperWoW 两个拾取开关。老角色重新打开时沿用当前布局，只有明确选择卡片后才按旧布局页的规则启用布局、动作条和单位框体范围。

## 与方案的差异及待验项

- 「预设 + 职责层」沿用原服务的完整顺序，包括职业、场景、手改保护、外部接管及字体范围。没有另写一套合成或保存逻辑。测试逐个比较 15 种组合的候选、全部差异、提交后的档案快照、姓名板、统计窗口和选择信息，并对照数据表检查卡片值、玩家锚点、团框和统计模式等。
- **跳过首装并非所有存档字段零写入。** 沿用原向导的完成标记，设置 `<角色名>_firstRun=true` 并清除 `__setupPending`，避免下次登录重复弹出，也满足现有 `ui_presets.lua` 断言。新测试只允许这两处差异，其他设置、档案、位置、统计、姓名板及迁移数据保持一致，不重载。非首装跳过整个快照不变。取消不会标记完成。
- 没有访问外部设计画布。以计划第 04 屏文字要求和现有向导布局实现。离线只检查 UI 单位边界、控件互不覆盖及估算字宽。**实机待验**包括图稿对齐、真实字体和截字、金色边框和点击区域、物理像素偏差、放大预览遮挡、登录和战斗中断恢复、外部插件接管、真实重载与再登录持久化。未启动游戏或浏览器。
- 开工时在工作树根运行 `git status --short --branch`，Git 读取关联的共享索引时对 `._pack-*.idx` 报 `non-monotonic index`。随后用工作树内文件和临时原件核对修改，未修复索引或改动分支。

## 验收人需合入的共享文件

以下均为建议追加行，工作树中未写入。两份清单加载新词表后才会显示完整的新文案。

1. 在 `Dragonflight.toc` 和 `Dragonflight-Fix.toc` 各追加一行。向导在登录时才创建，清单末尾加载已在临时副本验证。

```text
data\installer_locale.lua
```

2. 在 `docs/p0-modules.md` 的模块登记表追加一行。

```markdown
| 首装方案卡片翻译 | [data/installer_locale.lua](../data/installer_locale.lua) |
```

3. 在 `tests/run_settings_v2.py` 的 `if args.regression:` 内，现有 `ui_tiers`、`ui_delivery` 用例组后追加一行。脚本已复制所有 Lua 测试，普通用例按退出码判断。

```python
            cases.extend(('ui_installer_cards', lang, '1.0', 'orbs') for lang in LANGS)
```

## 离线自测与原始输出

所有正式自测退出码均为 0。只用指定 Lua 5.0.3，输出根目录为 `/private/tmp/dfui-wp-c.qNCk4s9n`。下列命令从工作树根执行，复测时 `mktemp` 会生成新目录。设置回归的摘要按原清单计算，不包含尚未接入的词表。新测试在清单未合入时自行加载该词表。

### 开工基线

```sh
export PYTHONDONTWRITEBYTECODE=1
L=/private/tmp/claude-501/s/253515043352/scratchpad/lua-build/lua-5.0.3/bin/lua
OUT=$(mktemp -d /private/tmp/dfui-wp-c.XXXXXXXX)
set -eo pipefail
"$L" -v
python3 tests/run_settings_v2.py "$L" "$OUT/baseline" --regression 2>&1 | tee "$OUT/baseline.log"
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

07752184968143ef35c9ee42dfcc5a96f388b86690a5f2900bd92d8b329b7b84 {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wp-c.qNCk4s9n/baseline/isolated-v2-l91b2wa7 removed: True
```

### 完工回归

八语言卡片测试均覆盖 15 种组合。设置回归 35 项，预设回归 15 项。普通设置 583 项与完整姓名板 116 项合计 699 项可达。以下按执行顺序保留终端输出。

```sh
(
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_installer_cards.lua "$lang" 1.0 orbs
done
"$L" tests/ui_tiers.lua zhCN 1.0 orbs
"$L" tests/ui_delivery.lua zhCN 1.0 orbs
"$L" tests/ui_presets.lua zhCN 1.0 orbs
python3 tests/run_settings_v2.py "$L" "$OUT/settings" --regression
python3 tests/run_presets.py "$L" "$OUT/presets"
) 2>&1 | tee "$OUT/suite.log"
```

```text
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	zhCN	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	zhCN
PASS installer cards	zhCN	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	enUS	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	enUS
PASS installer cards	enUS	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	zhTW	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	zhTW
PASS installer cards	zhTW	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	deDE	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	deDE
PASS installer cards	deDE	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	frFR	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	frFR
PASS installer cards	frFR	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	esES	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	esES
PASS installer cards	esES	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	ruRU	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	ruRU
PASS installer cards	ruRU	1.0	15	previews and confirmed applications
PASS: raid startup without Slider.Enable/Disable and native slider toggles
PASS welcome bounds	koKR	1.0	4 resolutions	UI 1.0 / 0.8
PASS navigation, confirmation guards and skip	koKR
PASS installer cards	koKR	1.0	15	previews and confirmed applications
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
PASS: raid startup without Slider.Enable/Disable and native slider toggles
LOCALE	zhCN	453
VIEW	1366	768	zhCN	1.0	1	1	1
VIEW	1920	1080	zhCN	1.0	1	1	1.40625
VIEW	2560	1440	zhCN	1.0	1	1	1.875
VIEW	3440	1440	zhCN	1.0	1	1	1.875
VIEW	1366	768	zhCN	1.0	0.8	1	0.8
VIEW	1920	1080	zhCN	1.0	0.8	1	1.125
VIEW	2560	1440	zhCN	1.0	0.8	1	1.5
VIEW	3440	1440	zhCN	1.0	0.8	1	1.5
HUD	2560	1440	0.87	zhCN	1.0	298	102	104
FIELDS	131
PASS wizard	zhCN	1.0	recommended	3	custom	13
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

d28874839498c3a071d37ac64d826bf16d3ddf56b58364b1affadadd62b07cec {'Dragonflight.toc': 222, 'Dragonflight-Fix.toc': 223} 35 cases, failed 0
/private/tmp/dfui-wp-c.qNCk4s9n/settings/isolated-v2-77yaqn_9 removed: True
d28874839498c3a071d37ac64d826bf16d3ddf56b58364b1affadadd62b07cec 15 checks, 0 failed
/private/tmp/dfui-wp-c.qNCk4s9n/presets/isolated-p1-56mdseu5 removed True
```

### 大字号回退文案

调试时发现未合入清单时俄语跳过文案过长，已缩短为原有「跳过」译文。修正后八语言复测，以下命令只输出各测试末行。

```sh
for lang in zhCN enUS zhTW deDE frFR esES ruRU koKR; do
    "$L" tests/ui_locales.lua "$lang" 1.5 orbs | tail -1
done 2>&1 | tee "$OUT/locales.log"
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
```

### 两份清单模拟合入

只向系统临时目录中的测试副本追加词表路径。144 次卡片测试覆盖两份清单 × 八语言 × 0.7 至 1.5 九档设置字号。每次检查 1366×768、1920×1080、2560×1440、3440×1440，界面缩放单独取 1.0 与 0.8，共 1152 组欢迎页边界检查。每次的 15 种预览与应用组合使用最后一个模拟环境。另有 16 次原语言回归覆盖两份清单和八语言的 1.5 倍字号。详细子进程输出留在 `$OUT/matrix.log`。

```sh
(
python3 - "$L" "$OUT" <<'PY'
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from itertools import product
import shutil, sys, tempfile, subprocess
sys.path.insert(0, 'tests')
from run_help import snapshot, LANGS, FONTS
lua, out = sys.argv[1:]
with tempfile.TemporaryDirectory(dir=out) as tmp:
    root = Path(tmp)
    snapshot(root)
    for path in ('Dragonflight-Fix.toc','core/fix.lua','data/installer_locale.lua',
                 'tests/ui_settings_v2.lua','tests/ui_installer_cards.lua','tests/ui_locales.lua'):
        shutil.copyfile(path,root/path)
    for toc in ('Dragonflight.toc','Dragonflight-Fix.toc'):
        with (root/toc).open('a') as f:
            f.write('\ndata\\installer_locale.lua\n')
    cases = list(product(['ui_installer_cards'], LANGS, FONTS, ['main','fix']))
    cases += list(product(['ui_locales'], LANGS, ['1.5'], ['main','fix']))
    def run(case):
        name, lang, font, mode = case
        result = subprocess.run([lua, 'tests/'+name+'.lua', lang, font, 'orbs', mode],
                                cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        return case, result.returncode, result.stdout.decode()
    with ThreadPoolExecutor(4) as pool:
        results = list(pool.map(run, cases))
    bad = [(case,output) for case,status,output in results if status]
    with (Path(out)/'matrix.log').open('w') as log:
        for row in results: print(*row,file=log)
    for row in bad[:3]: print(*row)
    print(len(results), 'checks,', len(bad), 'failed')
    sys.exit(int(bool(bad)))
PY
) 2>&1 | tee "$OUT/matrix-summary.log"
```

```text
160 checks, 0 failed
```
