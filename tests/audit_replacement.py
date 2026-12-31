"""Optional read-only comparison with sibling source repositories. Run separately from run_native.py."""
from pathlib import Path
import re, json, sys, subprocess
from plate_coverage import trace_plates

root = Path(__file__).resolve().parents[1]
def read(path):
    return path.read_text('utf-8-sig')
by_title = {title:int(i) for i,title in re.findall(r'\[(\d+)\] = \{"([^"]+)"',read(root/'core/features.lua'))}
sources = {}
for addon in ('ShaguTweaks', 'ShaguTweaks-extras'):
    base = root.parent/addon
    for name in read(base/(addon+'.toc')).replace(chr(92),'/').splitlines():
        name = name.strip()
        if not name.startswith('mods/'): continue
        mod = read(base/name)
        titles = re.findall(r'title\s*=\s*T\["(.*?)"\]', mod)
        if name == 'mods/custom.lua':
            assert 'if true then return end' in mod
            continue
        if name == 'mods/debug-buffs.lua':
            assert '/buffcheck' in mod and '/dfbuffcheck' in read(root/'modules/gui/bugs.lua')
            continue
        assert len(titles)==1, name
        i = by_title[titles[0]]
        assert i not in sources and (i<=35)==(addon=='ShaguTweaks'), name
        sources[i] = addon+'/'+name
assert sorted(sources)==list(range(1,62))
targets = """ui/nativecolors ui/itemcompare map/map map/map map/map unit/nameplates assist/sell ui/nativecolors bags/prices map/nativemap map/nativemap ui/colors unit/nameplates unit/nameplates frames/frames cast/targetcast unit/auras chat/native bags/items chat/native unit/target ui/nativecolors assist/dismount assist/stance ui/tooltip core/error chat/native bars/bars map/nativemap unit/player unit/player ui/cooldowns libs/libdebuff libs/libcast bars/bars bars/actioninfo bars/macrotools bars/bars frames/frames bars/actioninfo bars/bars unit/player bags/items bags/items map/nativemap chat/native chat/native chat/native chat/chat unit/raid unit/raid unit/raid unit/raidindicators unit/raidindicators unit/raidindicators unit/raidindicators unit/raidindicators unit/raid unit/raid bags/bags micro/micro""".split()
assert len(targets)==61
entries=[list(map(str.strip,line.split('|')[1:-1])) for line in read(root/'docs/native-acceptance.md').splitlines() if re.match(r'^\| \d\d \|',line)]
assert len(entries)==61
fields, seen = trace_plates(root, Path(sys.argv[1]).resolve(strict=True))
keys = [path for _,path,_ in fields]
source = root.parent/'ShaguPlates'
rev = '9b2ebdf486864fea61a0bb8a5506cc88983ce37b'
def original(file, stock):
    if stock:
        return subprocess.check_output(['git','-C',str(source),'show',rev+':'+file]).decode('utf-8-sig')
    return read(source/file)
for stock in (True,False):
    ui = original('modules/settings.lua',stock)
    controls = [a+'.'+b for a,b in re.findall(r'CreateConfig\(.*?, C\.([\w.]+), "([^"]+)"',ui)]
    assert controls == keys[:104]
    defs = {}
    for line in original('api/config.lua',stock).splitlines():
        m=re.search(r'UpdateConfig\("([^"]+)",\s*(?:nil|"([^"]+)"),\s*"([^"]+)",\s*(.+?)\)\s*$',line)
        if m:
            a,b,k,v=m.groups()
            defs['.'.join(i for i in (a,b,k) if i)] = v
    hidden=['nameplates.'+k for k in ('use_unitfonts','friendclassnamec','showguildname','legacy','vpos')]
    assert keys[104:]==hidden[:3]
    assert {k for k in defs if k.startswith('nameplates.')}-set(controls)==set(hidden)
    fixture = {}
    for line in read(root/'tests/plate_fixture.lua').splitlines():
        if not line.startswith('ShaguPlates_config[') or line.endswith('or {}'): continue
        names, value = line.split('=',1)
        fixture['.'.join(re.findall(r'\["([^"]+)"\]',names))] = value
    assert set(fixture)==set(controls+hidden)
    for key,v in fixture.items():
        assert defs[key] == v or json.loads(defs[key])==json.loads(v), key
for asset in ('bar.tga','bar_elvui.tga','bar_tukui.tga','bar_gradient.tga','bar_striped.tga','dot.tga','raidicons.blp','border_blizz.tga'):
    assert (root/'media/plates/img'/asset).read_bytes()==(source/'img'/asset).read_bytes(),asset
report = [
    '# 三插件逐项源码核对',
    '',
    '2026-12-13。核对同级插件工作目录和固定版本，运行 DFUI 离线测试，无需登录游戏。此报告由 [源码核对脚本](../tests/audit_replacement.py) 生成。',
    '',
    '## 增强功能',
    '',
    '本地主插件 35 项，Extras 26 项。逐一匹配 TOC、模块标题、DFUI 编号和配置键。下表列出主要实现入口，具体行为证据与实机步骤见 [61 项验收](native-acceptance.md)。另见[固定版本对照](tweaks-stock-audit.md)，原版 60 项中 42 项主值相同、9 项主值不同、9 项采用组合设置。保留 DFUI 的默认值和现有交互。',
    '',
    '- 主插件 custom.lua 在登记前直接返回。本地 Extras 的第 55 项是团队增益指示器，另有未登记开关的 debug-buffs.lua，已接入「Bug 抓取」中的「增益检查」和 /dfbuffcheck。/buffcheck 空闲时可用。目标优先，无目标时读取自己，不写错误记录。',
    '- 第 18 项控制聊天职业色，好友、公会、查询职业色由 `Social.classColors` 控制，社交面板见 [social.lua](../modules/panels/social.lua)。第 32 项开启共享样式后，普通默认按钮和外部按钮都遵守总时长阈值。',
    '',
    '| 编号 | 本地源文件 | DFUI 设置 | 主要实现 |',
    '|---|---|---|---|'
]
for i, target in enumerate(targets,1):
    file = ('' if target.startswith(('core/','libs/')) else 'modules/')+target+'.lua'
    assert (root/file).is_file() and int(entries[i-1][0])==i
    report.append(f'| {i:02} | {sources[i]} | {entries[i-1][2]} | [{target}](../{file}) |')
report += [
    '', '## 姓名板', '',
    f'ShaguPlates 5.4.21，固定版本 {rev} 及本地目录。两个版本的 104 个界面项顺序和 109 个配置默认值均与测试基准一致。另比对本地 8 个绘制资源的字节。105–107 是仍在使用的隐藏配置。legacy、vpos 是停用键，仅纳入迁移测试。扩展项、透明度和主窗口开关单列。',
    '',
    '读取位置来自中文 Lua 测试中的一次实际调用，排除默认值填充、导入、写回和测试断言。读取覆盖用于发现无人使用的配置，不能证明所有取值、像素或战斗时序都一致。编辑、重读、恢复、绘制和战斗结果见[姓名板回归记录](native-plates-results.txt)。',
    '',
    '| 编号 | 原设置或来源 | DFUI 键 | 读取位置 | 测试 |',
    '|---|---|---|---|---|'
]
def record(i, source, key):
    suite,file,line = seen[key]
    report.append(f'| {i} | {source} | {key} | [{file} L{line}](../{file}#L{line}) | [{suite}](../tests/{suite}.lua) |')
for i,path,key in fields:
    record(i,path,key)
for key in ('useSharedTimers','rightAttack','plateLayout','importantCasts','prioritizeDebuffs','friendlyNameOnly','nameOnlyThrough','attackMarker','controlMarker'):
    record('扩展','DFUI',key)
for _,path,key in fields:
    if key+'Alpha' in seen: record('透明度',path,key+'Alpha')
for key in ('enabled','renderMode','classColor','matchScale'):
    record('主窗口','Nameplates',key)
report += [
    '', '## 编辑器回归', '',
    '详情页嵌入主窗口并使用同一预览。覆盖原有 109 项、布局选择器和 7 项混战选项的定位、当前页可见行与页脚边界、返回滚动位置、切页退出、从关闭状态打开、隐藏的 SuperWoW 项、字号 64 和语言切换。下拉菜单显示翻译，写入稳定的原始值。',
    '', '## 依赖与差异', '',
    '- 隔离运行目录只保留 DFUI。旧插件名仍用于只读迁移、旧资源路径解码、冲突检测、治疗广播去重和许可说明。没有加载原插件模块、调用旧设置窗口、要求外部媒体或回写旧配置。原插件同时启用时可能触发让位，单装核查应停用同类插件。',
    '- 保留 DFUI 自有设置、样式、命令和缓存。原插件的窗口、通用命令别名及早期 SuperWoW 客户端全局补丁未整体移植。SuperWoW 的 GUID、施法、战斗文字和 Turtle 数据按 DFUI 对应模块处理。原版同名单位有歧义时不强行绑定。',
    '- 待实机验证的项目包括真实分辨率和中文字体、点击及转镜、多人同时施法、40 人团队、重登持久化和客户端扩展版本。离线测试不构成全部行为等价的结论。',
    '', '## 复现', '',
    '在插件根目录依次运行以下命令。前两项需要同级原插件仓库。最后一项在临时目录单装 DFUI。',
    '', '~~~powershell',
    'python -B tests/audit_tweaks.py ../../../_tmp/dfui-native-tests/lua50.exe',
    'python -B tests/audit_replacement.py ../../../_tmp/dfui-native-tests/lua50.exe',
    'python -B tests/run_native.py ../../../_tmp/dfui-native-tests/lua50.exe',
    '~~~', ''
]
(root/'docs/replacement-coverage.md').write_bytes('\n'.join(report).encode('utf8'))
print('PASS: local TOCs, 61 titles and diagnostic, stock and local 104 controls + 5 hidden defaults, 8 assets')
