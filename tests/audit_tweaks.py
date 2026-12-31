"""Compare upstream switch metadata separately from installed addons and local extensions."""
from pathlib import Path
from collections import Counter
import io, re, shutil, subprocess, sys, tempfile, zipfile

root=Path(__file__).resolve().parents[1]
lua=Path(sys.argv[1]).resolve(strict=True)
pins={'ShaguTweaks':'7d670218a9b1e0a6a9a9062c0f458508398f2e48',
      'ShaguTweaks-extras':'e5140e52fb974e29d554a0c8867f317d24c5285d'}
languages=('zhCN','enUS','zhTW','deDE','esES','frFR','koKR','ruRU')
def read(path):
    return path.read_text('utf-8-sig')

features={int(i):(en,cn,mod+'.'+key) for i,en,cn,mod,key in re.findall(
    r'\[(\d+)\] = \{"([^"]+)", "([^"]+)", "([^"]+)", "([^"]+)"',read(root/'core/features.lua'))}
links={int(i):keys for i,keys in re.findall(r'^\| (\d+) \| \w \| \x60([^\x60]+)\x60',read(root/'docs/native-acceptance.md'),re.M)}
assert set(features)==set(links)==set(range(1,62))
sources={}
def inventory(tmp):
    for name,rev in pins.items():
        checkout=root.parent/name
        raw=subprocess.check_output(['git','-C',str(checkout),'archive','--format=zip',rev])
        original=tmp/name
        with zipfile.ZipFile(io.BytesIO(raw)) as z:
            z.extractall(original)
        toc=read(original/(name+'.toc')).replace('\\','/').splitlines()
        mods=[f for f in toc if f.startswith('mods/')]
        assert set(mods)=={p.relative_to(original).as_posix() for p in (original/'mods').glob('*.lua')}
        for path in mods:
            body=read(original/path)
            if path=='mods/custom.lua':
                assert 'if true then return end' in body
                continue
            title,=re.findall(r'title\s*=\s*T\["(.*?)"\]',body)
            i,=[k for k,row in features.items() if row[0]==title]
            assert i not in sources and (i<=35)==(name=='ShaguTweaks')
            enabled,=re.findall(r'^\s*enabled\s*=\s*(nil|false|true)\b',body.split('ShaguTweaks:register',1)[1].split('})',1)[0],re.M)
            sources[i]=(path,'1' if enabled=='true' else '0')
        assert len(mods)-int(name=='ShaguTweaks')==(35 if name=='ShaguTweaks' else 25)
        local=read(checkout/(name+'.toc')).replace('\\','/').splitlines()
        print(name,rev,'extra working TOC entries:',sorted(x for x in local if x.startswith('mods/') and x not in mods))
    assert set(features)-set(sources)=={55}

def probe(tmp,lang,mode):
    result=subprocess.run([lua,'tests/tweaks_probe.lua',lang,tmp,mode],cwd=root,capture_output=True)
    if result.returncode or result.stderr: raise RuntimeError(result.stderr.decode(errors='replace'))
    rows,params,other={},{},{}
    expected=set(sources)-({33,34} if mode=='basic' else set())
    for line in result.stdout.decode('utf8').splitlines():
        if not line: continue
        tag,*data=line.split('\t')
        if tag=='COUNT': assert data==[str(len(expected))]
        elif tag=='ROW':
            i=int(data[0])
            rows[i]=data[1:]
            title,bit,current,owner,converted=rows[i]
            if i in expected:
                assert title!='nil' and bit==sources[i][1],(lang,i,title,bit)
                if lang=='enUS': assert title==features[i][0]
            else: assert title==bit=='nil'
            assert owner=='true' and current!='nil',(lang,i,owner,current)
        elif tag=='PARAM': params[data[0]]=data[1]
        elif tag=='OTHER': other[data[0]]=data[1]
        else: raise AssertionError(line)
    assert set(rows)==set(features)
    assert len(params)==12
    return rows,params,other

def tables(tmp):
    # Supply local-only #55 to the existing generator only after the stock probes.
    folder=tmp/'Dragonflight'
    for name in ['media','data','tests','licenses','docs']:
        (folder/name).mkdir(parents=True,exist_ok=True)
    for name in ('build_native.py', 'native_icons.py', 'octo_items.py', 'octo_items.csv'):
        shutil.copyfile(root/'tests'/name,folder/'tests'/name)
    # build_native regenerates Vanilla overlays and preserves the patch-9
    # Turtle section. Seed only that local input in the isolated tree.
    _,marker,turtle=read(root/'data/overlays.lua').partition('DFUI_Libs.mapTurtle={\n')
    assert marker and turtle
    (folder/'data/overlays.lua').write_bytes((marker+turtle).encode('utf-8'))
    ext='ShaguTweaks-extras/mods/raid-buff-indicators.lua'
    assert not (tmp/ext).exists()
    shutil.copyfile(root.parent/ext,tmp/ext)
    subprocess.run([sys.executable,'-B','tests/build_native.py'],cwd=folder,check=True,stdout=subprocess.DEVNULL)
    def same(path):
        if path.endswith('.tga'): return (folder/path).read_bytes()==(root/path).read_bytes()
        return read(folder/path)==read(root/path)
    for path in ['data/casts_enUS.lua','data/casts_zhCN.lua','data/overlays.lua','data/vendor.lua',
                 'media/map/circleparty.tga','media/map/circleraid.tga','licenses/ShaguTweaks.txt','licenses/ShaguTweaks-extras.txt']:
        assert same(path),path
    assert same('data/raidbuffs.lua')
    print('8 rebuilt products match including local icons. Local-only data/raidbuffs.lua verified separately.')

with tempfile.TemporaryDirectory(prefix='dfui-stock-tweaks-') as path:
    tmp=Path(path)
    inventory(tmp)
    (tmp/'tests').mkdir()
    shutil.copyfile(root.parent/'ShaguTweaks-extras/mods/raid-buff-indicators.lua',tmp/'tests/local_buffs.lua')
    for script in ('native.lua','tweaks_behavior.lua'):
        shutil.copyfile(root/'tests'/script,tmp/'tests'/script)
    subprocess.run([lua,'tests/tweaks_behavior.lua','enUS','original'],cwd=tmp,check=True)
    reference=None
    for lang in languages:
        for mode in ('basic','enhanced'):
            data,params,other=probe(tmp,lang,mode)
            if lang=='zhCN' and mode=='enhanced': baseline=data,params,other
            comparable={i:row[1:] for i,row in data.items() if i not in (33,34)}
            if reference is None: reference=comparable
            assert reference==comparable,(lang,mode)
    print('8 languages x 2 environments. 58/60 registered modules and both legacy switch states resolved.')
    tables(tmp)
data,params,other=baseline
status={}
for i,(title,bit,current,owner,converted) in data.items():
    if i not in sources: status[i]='本地扩展'
    elif converted=='nil': status[i]='组合项'
    elif converted==current: status[i]='主值相符'
    else: status[i]='主值不同'
print(Counter(status.values()))
print('Different primary defaults:',[i for i in status if status[i]=='主值不同'])
print('Composite mappings:',[i for i in status if status[i]=='组合项'])

def display(value):
    return {'0':'关','1':'开','true':'开','false':'关','nil':'—'}.get(value,value)

report=['# ShaguTweaks 与 Extras 原版核查','',
    '按 Git 固定提交离线核查。未操作客户端和真实存档。','',
    '## 结论','',
    '原版 60 项均有 DFUI 映射。ShaguTweaks 和 Extras 的新档默认值、无法一一对应的组合项及高级参数均沿用当前 DFUI。下表分别统计主值差异和组合映射。主值相符只说明默认值经转换后相同，功能与交互仍需独立验证。此约定不改变 ShaguPlates 完整模式的验收标准。','',
    '| 原版来源 | Git 提交 | 登记项 | 主值相符 | 主值不同 | 组合项 |',
    '|---|---|---:|---:|---:|---:|']
for name,rev in pins.items():
    group=[i for i in sources if (name=='ShaguTweaks')==(i<=35)]
    counts=Counter(status[i] for i in group)
    report.append(f'| {name} | {rev} | {len(group)} | {counts["主值相符"]} | {counts["主值不同"]} | {counts["组合项"]} |')
report += ['',
    '- 现有清单编号 55 来自本地 Extras 的 raid-buff-indicators.lua，DFUI 已移植且默认打开。另有本地调试文件 debug-buffs.lua，不注册功能开关。两者均未计入原版。主插件的 custom.lua 在注册前直接返回。','- 普通环境注册 58 项，模拟 Turtle WoW 与 SuperWoW 环境后注册 60 项。8 种语言下分别检查了原版注册标题、默认值及旧开关 0 和 1 的读取。注册核查不启用模块。独立进程另行启用原版 18、20、23、27、34、47、48、49、54、56、57 和本地 55，与 DFUI 单装比对选定分支。','- 第 52 项沿用巨龙分组布局，新档默认显示小队标题。23、24、37、43、47 在 DFUI 迁移时要求单独确认。60 的原版开关还依赖 35，不能仅凭显示背包按钮判断实际画面。','- 组合项沿用 DFUI 迁移代码的分类，无法由一个布尔值完整描述。表中显示对应主键的实际初始值。','',
    '## 确认的功能与界面差异','',
    '- 原版使用 AdvancedSettingsGUI 和 /st、/stweaks、/shagutweaks。DFUI 在 /dfui 中分散配置，另有迁移与恢复页面。现有映射不能证明原版命令或窗口已移植。','- 05 原版隐藏小地图缩放按钮和日月指示器，DFUI 默认显示缩放按钮。15 原版用 Ctrl+Shift 移动玩家和目标框，DFUI 还需按 Alt。','- 06 缩放和 13 职业色由两个模式共享。14 是基础模式施法条开关，完整模式使用独立的施法条设置。','- 32 原版忽略总时长小于 2 秒的冷却。DFUI 通用冷却还按剩余时长隐藏数字，新档阈值为 1.5 秒。DFUI 完整姓名板单独计时。开启共享样式后，默认按钮和外部按钮遵循总时长阈值。','- 49 两端默认关闭时间戳。启用后的时间格式、颜色有差别。60 和 61 在原版依赖精简动作条，DFUI 使用独立背包和微型菜单配置。','',
    '## 逐项映射','',
    '序号沿用 DFUI 的 [验收清单](native-acceptance.md)。原版列取自干净提交，主键为 DFUI 映射列的第一个键。','',
    '| ID | 功能 | 原版文件 | 原版默认 | DFUI 映射 | DFUI 主键默认 | 对照 |','|---|---|---|---|---|---|---|']
for i in sorted(features):
    en,cn,key=features[i]
    assert links[i].split(' + ')[0]==key
    title,bit,current,owner,converted=data[i]
    file=sources[i][0] if i in sources else '本地扩展'
    report.append(f'| {i:02d} | {cn} | {file} | {display(bit)} | {links[i]} | {display(current)} | {status[i]} |')

report+=['','## 12 个高级参数','',
         '原版 mod.config 供对照，验收以 DFUI 新档为准。原版颜色含透明度，DFUI 颜色表为 RGB。通用冷却阈值沿用 DFUI 的 1.5 秒，见第 32 项说明。','',
         '| 原版参数 | 初始值 | DFUI 参数 | 初始值 |','|---|---|---|---|']
mapping={}
for name,mod,key in re.findall(r'\{"([a-z]+\.[a-z.]+)","(\w+)","(\w+)"\}',read(root/'core/migration.lua')):
    mapping[name]=mod+'.'+key
assert set(params)==set(mapping)
for name in sorted(params):
    key=mapping[name]
    raw=other.get(key,data[38][2] if key=='Bars.altGryphoon' else None)
    assert raw is not None
    report.append(f'| {name} | {params[name]} | {key} | {raw} |')
report+=['','## 核查边界','',
    '从固定提交重新构建并比对两份施法数据、原版地图覆盖数据、商人价格、两张地图图标和两份许可。乌龟服 patch-9 地图部分沿用本地输入。本地第 55 项的数据文件单独比对，未计入原版。','',
    '复现命令为 python -B tests/audit_tweaks.py ../../../_tmp/dfui-native-tests/lua50.exe。需要同级两个插件的 Git 对象和当前版本构建脚本引用的本地第 55 项源文件。','',
    '[注册核查](../tests/tweaks_probe.lua) 只在临时目录使用原版副本，DFUI 新档在内存中创建。现有 [原生回归](../tests/run_native.py) 核查的是本地 61 项及各模块独立用例。未做双端比对的分支、真实画面、40 人团队和交易仍待游戏内验证。','']
(root/'docs/tweaks-stock-audit.md').write_bytes('\n'.join(report).encode('utf-8'))
