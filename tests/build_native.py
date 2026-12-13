"""Rebuild bundled 1.12 tables from sibling MIT sources. No network or client files."""
from pathlib import Path
import re, json, shutil, hashlib

root = Path(__file__).resolve().parents[1]
base = root.parent / 'ShaguTweaks'
extras = root.parent / 'ShaguTweaks-extras'
def read(path):
    return path.read_text('utf-8-sig')

def output(name, text):
    (root / name).write_bytes(text.encode('utf8'))

for source in (base,extras):
    output('licenses/'+source.name+'.txt',read(source/'LICENSE'))
for lang in ['enUS','zhCN']:
    s=read(base/f'locales/locales_{lang}.lua')
    data=f'-- Source: ShaguTweaks/locales/locales_{lang}.lua (see licenses/ShaguTweaks.txt)\nif GetLocale()~="{lang}" then return end\n'
    if lang=='enUS':
        # No upstream zhTW combat tables. Use the same fallback as the plate locale.
        data=data.replace('if GetLocale()~="enUS" then return end',
            'local lang=GetLocale()\nif lang=="zhCN" or lang=="deDE" or lang=="esES" or lang=="frFR" or lang=="koKR" or lang=="ruRU" then return end')
    for key in ['spells','interrupts','class','judgements','debuffs']:
        t=s.split('["'+key+'"] = ',1)[1].split('\n}',1)[0]+'\n}'
        if key=='debuffs' and lang=='enUS':
            continue
        data+='DFUI_Libs.'+key+' = '+t+'\n'
    output('data/casts_'+lang+'.lua',data)
    print(lang,data.count('t='))
for name in ('circleparty.tga','circleraid.tga'):
    (root/'media'/'map').mkdir(exist_ok=True)
    shutil.copyfile(base/'img'/name,root/'media'/'map'/name)

def overlays(text):
    result={}
    for zone,rows in re.findall(r'\["([^"]+)"\]\s*=\s*\{([^}]+)\}',text):
        for row in re.findall(r'"([^"]+:[^"]+)"',rows):
            asset,*coords=row.split(':')
            assert len(coords) in (4,6),row
            result[zone,asset]=tuple(map(int,coords))
    return result

maps=read(extras/'mods/worldmap-reveal.lua').split('ShaguTweaks.MapOverlayData = {')
data='-- Source: ShaguTweaks-extras/mods/worldmap-reveal.lua (licenses/ShaguTweaks-extras.txt)\n'
for idx,kind in [(1,'Vanilla'),(2,'Turtle')]:
    s=maps[idx].split('\n}',1)[0].split('\n  }',1)[0]
    rows=overlays(s)
    print(kind, len({k[0] for k in rows}),len(rows))
    data+='DFUI_Libs.map'+kind+'={\n'
    for zone in sorted({k[0] for k in rows}):
        data+='    ["'+zone+'"]={\n'
        for (z,asset),coords in sorted(rows.items()):
            if z==zone:
                data+='        {'+json.dumps(asset)+','+','.join(map(str,coords))+'},\n'
        data+='    },\n'
    data+='}\n'
assert len(rows)==663
output('data/overlays.lua',data)
other=root.parent/'!Libs/!MyLib/libs/LibMapOverlayData.lua'
comparison=[]
if other.exists():
    check=overlays(read(other))
    print('Excluded supplemental overlay data',len(check))
    for zone in sorted({k[0] for k in set(rows)|set(check)}):
        a={k for k in rows if k[0]==zone}
        b={k for k in check if k[0]==zone}
        changed=sum(rows[k][:4]!=check[k][:4] for k in a&b)
        point=sum(rows[k][4:]!=check[k][4:] for k in a&b)
        comparison.append(f"| {zone} | {len(a)} | {len(b)} | {len(a-b)} | {len(b-a)} | {changed} | {point} |")
        if a!=b or changed:
            print(zone,'only bundled',len(a-b),'only supplemental',len(b-a),'offset/size changes',changed)

data='-- Source: ShaguTweaks/mods/vendor-values.lua (vanilla only), turtle-wow.lua (licenses/ShaguTweaks.txt)\n'
for path,marker,key in [('vendor-values.lua','local data = {','Vanilla'),('turtle-wow.lua','selldata = {','Turtle')]:
    raw=read(base/'mods'/path).split(marker,1)[1].split('}',1)[0]
    prices={}
    conflicts=[]
    for i,p in re.findall(r'\[(\d+)\]\s*=\s*(\d+)',raw):
        if i in prices and prices[i]!=p:
            conflicts.append(i)
        prices[i]=p
    assert len(prices)>10000
    if key=='Turtle':
        assert len(prices)==17703 and sum(int(p)>0 for p in prices.values())==17316
        print('different prices across sources',sum(prices[i]!=vanilla[i] for i in prices.keys()&vanilla.keys()))
    else:
        vanilla=prices
    print(key,len(prices),'positive',sum(int(p)>0 for p in prices.values()),'conflicts',conflicts)
    data+='function DFUI_Libs.loadVendor'+key+'()\n    return {\n'
    entries=['['+i+']='+p for i,p in prices.items() if int(p)>0]
    for j in range(0,len(entries),8):
        data+='        '+','.join(entries[j:j+8])+',\n'
    data+='    }\nend\n'
output('data/vendor.lua',data)

raw=read(extras/'mods/raid-buff-indicators.lua')
data='-- Source: ShaguTweaks-extras/mods/raid-buff-indicators.lua (licenses/ShaguTweaks-extras.txt)\nDFUI_Libs.raidBuffs={\n'
entries=re.findall(r'class == "([A-Z]+)" then\s+buffs = \{(.*?)\}',raw,re.S)
assert len(entries)==8
for cls,icons in entries:
    data+='    '+cls+'={\n'
    for icon in dict.fromkeys(re.findall('"([^"]+)"',icons)):
        data+='        "'+icon+'",\n'
    data+='    },\n'
output('data/raidbuffs.lua',data+'}\n')

sources=[base/'locales'/('locales_'+lang+'.lua') for lang in ('enUS','zhCN')]
sources+=[base/'mods/vendor-values.lua',base/'mods/turtle-wow.lua',base/'img/circleparty.tga',base/'img/circleraid.tga',
          extras/'mods/worldmap-reveal.lua',extras/'mods/raid-buff-indicators.lua']
report="""# 原生数据核对

构建程序为 `tests/build_native.py`。仅构建时读取同级源码，不访问 WTF。来源为本地 GIT 快照，保留两个插件的 MIT 许可和署名。哈希取本地文件原始字节。

| 来源 | SHA-256 |
|---|---|
"""
for f in sources:
    report+='| '+f.relative_to(root.parent).as_posix()+' | '+hashlib.sha256(f.read_bytes()).hexdigest()+' |\n'
report+="""
| 产物 | 核对结果 |
|---|---|
| data/casts_enUS.lua、casts_zhCN.lua | 英文 1,265 行、中文 1,244 行施法数据。另取打断、职业、审判和中文减益表 |
| data/vendor.lua | 普通端 13,994 个 ID，正价 13,803 个。乌龟服 17,703 个 ID，正价 17,316 个。各源内部没有异价重复，两源交集有 306 个 ID 价格不同，运行时只选一套 |
| data/overlays.lua | 普通端 41 张地图、525 项。乌龟服 53 张、663 项。主键为地图名加纹理名，保留两个已知位置勘误 |
| data/raidbuffs.lua | 按 Extras 的八个职业清单提取图标并按原顺序去重 |
| media/map | circleparty.tga 和 circleraid.tga，来源为主插件 img 目录 |

## 乌龟服覆盖表差异

只随包提供 Extras 数据。!Libs 的 707 项只用于比对，未合并。独有列按地图内的纹理名统计，几何差异按宽、高、X、Y 四项统计，探索点为可选后两项。探索点缺失也计为不同。上线前需对照目标客户端纹理和探索状态。

| 地图 | Extras | !Libs | Extras 独有 | !Libs 独有 | 几何不同 | 探索点不同 |
|---|---:|---:|---:|---:|---:|---:|
"""
if comparison:
    output('docs/native-data.md',report+'\n'.join(comparison)+'\n')
