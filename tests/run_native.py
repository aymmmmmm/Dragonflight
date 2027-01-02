"""Exercise the addon without any sibling addons, account data or game processes."""
from pathlib import Path
import sys, tempfile, shutil, subprocess, re
from xml.etree.ElementTree import parse

sys.dont_write_bytecode=True
langs=('deDE','esES','frFR','koKR','ruRU','zhCN','enUS','zhTW')
root=Path(__file__).resolve().parents[1]
lua=Path(sys.argv[1]).resolve(strict=True)
toc=root/'Dragonflight.toc'
lines=toc.read_text('utf-8-sig').splitlines()
files=[Path(s.strip().replace('\\','/')) for s in lines if s.strip() and not s.startswith('#')]
fix_toc=Path('Dragonflight-Fix.toc')
fix_lines=(root/fix_toc).read_text('utf-8-sig').splitlines()
fix_files=[Path(s.strip().replace('\\','/')) for s in fix_lines if s.strip() and not s.startswith('#')]
assert fix_files==files[:1]+[Path('core/fix.lua')]+files[1:]
for prefix in ('## SavedVariables:', '## SavedVariablesPerCharacter:', '## OptionalDeps:'):
    assert next(s for s in fix_lines if s.startswith(prefix)).replace('DFUI_QuestXPCache, ','')==next(s for s in lines if s.startswith(prefix))
assert len(set(files))==len(files)
assert all(not f.is_absolute() and '..' not in f.parts and (root/f).is_file() for f in files)
assert not any(re.match(r'^##\s*(Dependencies|RequiredDeps|Deps)\s*:\s*\S',s,re.I) for s in lines)
assert not any('shagu' in s.lower() for s in lines if 'dep' in s.lower())
assert all('Shagu' not in x.as_posix() for x in files)
parse(root/'Bindings.xml')
from item_art import check_item_art
check_item_art(root)
from texture_sizes import check_texture_sizes
check_texture_sizes(root)
for sheet in ("overview.tga", "overview2.tga", "overview-secondary.tga"):
    data = (root / "media/tex/panels/df/professions" / sheet).read_bytes()
    assert data[2] == 2 and data[12:18] == bytes((0, 2, 0, 2, 32, 8)), sheet
    assert len(data) == 18 + 512 * 512 * 4, sheet
# The Turtle client rendered a bright green background and missing controls
# with 1024-wide journal/rock textures and a 1024-high scrollbar atlas.
def check_map_art():
    style=(root/'modules/map/mapstyle.lua').read_text('utf-8')
    sizes={}
    # The rare menu shares the recipe checkboxes. Resolve each texture using
    # its Lua prefix instead of treating every quoted suffix as a map file.
    prefix=re.search(r'local CHECK\s*=.*?GetInfoOrCons\("tex"\)\s*\.\.\s*"([^"]+)"',style)
    assert prefix, 'map checkbox texture prefix'
    checkbox=prefix.group(1).replace('\\\\','/')
    names=set(re.findall(r'(media|CHECK)\s*\.\.\s*"([a-z_-]+\.(?:blp|tga))"',style))
    assert len([n for base,n in names if base=='CHECK'])==5
    for base,name in names:
        path=root/'media/tex'/(checkbox+name) if base=='CHECK' else root/'media/map'/name
        data=path.read_bytes()
        if name.endswith('.blp'):
            assert data[:4]==b'BLP2', path
            continue
        assert data[2]==2 and data[16:18]==bytes((32,40)), name
        w,h=int.from_bytes(data[12:14],'little'),int.from_bytes(data[14:16],'little')
        assert all(0<n<=512 and n&(n-1)==0 for n in (w,h)), (name,w,h)
        assert len(data)==18+w*h*4, name
        if base=='media':
            sizes[name]=(w,h)
    assert len(sizes)>=6
    pages=re.findall(r'"([a-z-]+\.tga)"', style.split('local atlas={')[1].split('}')[0])
    rects=re.findall(r'\w+=\{(\d+,\d+,\d+,\d+,\d+)\}', style.split('local uv={')[1].split('function S.Set')[0])
    assert len(rects)>=46
    for rect in rects:
        page,l,r,t,b=map(int,rect.split(','))
        assert 1<=page<=len(pages)
        w,h=sizes[pages[page-1]]
        assert 0<l<r<w and 0<t<b<h, rect
    print('PASS: map atlas bounds and 1.12 texture dimensions')
check_map_art()
label=(root/'media/tex/ui/tooltip-compare-label.tga').read_bytes()
assert label[2]==2 and label[12:17]==bytes([128,0,32,0,32]) and len(label)==18+128*32*4
assert min(label[21::4])==0 and max(label[21::4])>200
assert any(b.get('name')=='DFUI_COMPARE_CYCLE' for b in parse(root/'Bindings.xml').getroot())
runtime=[x for x in files if x.suffix=='.lua']
for f in runtime:
    src=(root/f).read_text('utf-8-sig')
    # Only the read-only import decoder may recognize an old media path.
    for line in src.splitlines():
        if line.lstrip().startswith('--'): continue
        for name in re.findall(r'interface[\\/]+addons[\\/]+([\w!-]+)',line.lower()):
            assert name=='dragonflight' or (name=='shaguplates' and f.as_posix()=="data/plate_settings.lua"), (f,name,line)
    assert not re.search(r'\bShaguTweaks_config\s*\[[^]]+\]\s*=[^=]',src),f
    for obsolete in ['CreateShaguCheckbox','ApplyShaguSnapshot','CaptureShaguSnapshot','ShaguTweaks.UnitCastingInfo','ShaguTweaks.UnitChannelInfo']:
        assert obsolete not in src,(f,obsolete)
features=(root/'core/features.lua').read_text('utf8')
rows=re.findall(r'\[(\d+)\] = \{"([^"]+)", "([^"]+)"',features)
assert [int(i) for i,_,_ in rows]==list(range(1,62))
# Keep the checklist in lockstep with the two source sets and UI entry points.
checklist=(root/'docs/native-acceptance.md').read_text('utf8')
entries=[list(map(str.strip,line.split('|')[1:-1])) for line in checklist.splitlines() if re.match(r'^\| \d\d \|',line)]
assert [int(r[0]) for r in entries]==list(range(1,62))
gui=(root/'modules/gui/elem.lua').read_text('utf-8-sig')
toggles=(root/'modules/gui/mods.lua').read_text('utf-8-sig')
for num,phase,keys,evidence,steps,status in entries:
    assert evidence and evidence!='配置映射' and steps and status,num
    for pair in keys.strip('`').split(' + '):
        mod,key=pair.split('.')
        if key=='enabled':
            assert '"'+mod+'"' in toggles,pair
        elif mod=='SuperWoW':
            assert '"'+key+'"' in (root/'modules/gui/superwow.lua').read_text('utf-8-sig'),pair
        elif mod=='Assist':
            assert 'DFUI.Assist.modules[key]' in (root/'modules/gui/assist.lua').read_text('utf-8-sig'),pair
        else:
            assert '["'+mod+'"]' in gui,pair
print('PASS: 61 ordered checklist entries, evidence and settings panel mappings')
assert not (root/'modules/plates/source.lua').exists()
catalog=(root/'data/plate_settings.lua').read_text('utf8')
fields=re.findall(r'^field\((\d+),\d+,"([^"]+)","([^"]+)"',catalog,re.M)
assert [int(i) for i,_,_ in fields]==list(range(1,108))
assert len({path for _,path,_ in fields})==len({key for _,_,key in fields})==107
for path in runtime:
    code=(root/path).read_text('utf-8-sig')
    for forbidden in ('env.ShaguPlates','ShaguPlates:','ShaguTweaks:','ShaguTweaks.mods[','mod.enable=suppress','CanDelegate','SLASH_SHAGUPLATES','plates.env.C','WatchPlates('):
        assert forbidden not in code,(path,forbidden)
for name in ('ShaguPlates','ShaguTweaks','ShaguTweaks-extras'):
    assert (root/'licenses'/(name+'.txt')).is_file()
for name in ('bar.tga','bar_elvui.tga','bar_tukui.tga','bar_gradient.tga','bar_striped.tga','dot.tga','raidicons.blp','border_blizz.tga'):
    assert (root/'media/plates/img'/name).stat().st_size>0
meter_art = ['header','background','rail','edge','fill','bordered','hover','close','next','radio','selected','panel']
for key in ('arrow','gear','socket','grip','minus','plus'):
    meter_art.extend((key,key+'-down'))
    if key not in ('minus','plus'):
        meter_art.append(key+'-hover')
    if key in ('arrow','gear','socket'):
        meter_art.append(key+'-open')
for name in meter_art:
    pixels=(root/'media/tex/meter'/(name+'.tga')).read_bytes()
    width=int.from_bytes(pixels[12:14],'little')
    height=int.from_bytes(pixels[14:16],'little')
    assert pixels[2]==2 and pixels[16]==32 and len(pixels)==18+4*width*height,name
    assert all(v>0 and not (v & (v-1)) for v in (width,height)) and max(pixels[21::4])>0,name
print(f'PASS meter: {len(meter_art)} standalone BGRA textures, dimensions, alpha channel and file sizes')
battle_art=root/'media/tex/panels/df/battlegrounds'
for key in ('wsg','ab','av','arena','tg','alliance','horde'):
    for suffix in ('-icon', ''):
        if key=='tg' and not suffix:
            continue  # The custom battlefield uses the shared stone background.
        path=battle_art/(key+suffix+'.tga')
        pixels=path.read_bytes()
        w,h=(int.from_bytes(pixels[i:i+2],'little') for i in (12,14))
        assert pixels[2]==2 and pixels[16]==32 and len(pixels)==18+4*w*h,path
        assert all(v>=8 and not (v & (v-1)) for v in (w,h)) and max(pixels[21::4])>0,path
print('PASS battlegrounds: standalone banners, map icons and faction crests')
settings_art=root/'media/tex/gui/settings'
required={'active-middle','tab-middle','slider-middle','inner-rule','inner-fill','divider',
          'menu-check','menu-arrow','window-highlight','frame-tr','header1','header2','header3'}
required.update('button'+state+edge for state in ('','-down','-disabled') for edge in ('','-left','-right'))
required.update('arrow-'+edge+state for edge in ('top','bottom') for state in ('-over','-down'))
for name in required:
    assert (settings_art/(name+'.tga')).is_file(),name
for path in settings_art.glob('*.tga'):
    pixels=path.read_bytes()
    width=int.from_bytes(pixels[12:14],'little')
    height=int.from_bytes(pixels[14:16],'little')
    assert pixels[2]==2 and pixels[16]==32 and len(pixels)==18+4*width*height,path
    assert all(v>=8 and not (v & (v-1)) for v in (width,height)) and max(pixels[21::4])>0,path
print('PASS settings: standalone BGRA textures, padded strips and visible alpha')
print('PASS:',len(runtime),'TOC Lua entries, 107 legacy fields, native renderer and local assets')
with tempfile.TemporaryDirectory(prefix='dfui-offline-') as temp:
    print('Isolated root:',temp,flush=True)
    addon=Path(temp)/'Interface'/'AddOns'/root.name
    ui_suites = [Path('tests/ui_' + name + '.lua') for name in ('interaction', 'edit_modes', 'roster', 'settings', 'layout', 'typography', 'mail', 'trade', 'panels', 'social', 'layers', 'inventory', 'character', 'talents')]
    ui_suites.append(Path('tests/ui_plate_font.lua'))
    ui_suites.append(Path('tests/ui_strings.lua'))
    ui_suites.append(Path('tests/raid_dragon.lua'))
    ui_suites.append(Path('tests/ui_bag_micro.lua'))
    ui_suites.append(Path('tests/ui_challenges.lua'))
    ui_suites.extend([Path('tests/actionprofiles.lua'), Path('tests/ui_actionprofiles.lua')])
    ui_suites.append(Path('tests/event_safety.lua'))
    ui_suites.append(Path('tests/rare_tracking.lua'))
    ui_suites.append(Path('tests/p0_prediction.lua'))
    ui_suites.append(Path('tests/p0_threat.lua'))
    ui_suites.append(Path('tests/p0_recovery.lua'))
    ui_suites.append(Path('tests/p0_modules.lua'))
    ui_suites.append(Path('tests/p0_storage.lua'))
    ui_suites.append(Path('tests/p0_pressure.lua'))
    ui_suites.append(Path('tests/raid_settings.lua'))
    ui_suites.append(Path('tests/ui_cast_result.lua'))
    ui_suites.extend(Path('tests/'+name+'.lua') for name in ('fix_modules','fix_core','fix2_core','fix2_libs','fix_unit','fix2_unit'))
    ui_suites.append(Path('tests/event_retention.lua'))
    ui_suites.append(Path('tests/ui_status.lua'))
    ui_suites.append(Path('tests/personalresource.lua'))
    ui_suites.append(Path('tests/personalresource_edit.lua'))
    ui_suites.append(Path('tests/ui_merchant.lua'))
    ui_suites.append(Path('tests/ui_questlog.lua'))
    ui_suites.append(Path('tests/ui_chat.lua'))
    ui_suites.append(Path('tests/ui_chat_hud.lua'))
    ui_suites.append(Path('tests/ui_anchor_safety.lua'))
    ui_suites.extend([Path('tests/ui_iteminfo.lua'),Path('tests/ui_itemcompare.lua'),Path('tests/ui_meter.lua'),Path('tests/ui_battlegrounds.lua')])
    ui_suites.extend(Path('tests/plate_'+name+'.lua') for name in ('settings','integration','native','render','combat'))
    # Suites share fixtures (e.g. fix2_core reads the v2 settings widget setup).
    fixtures = sorted(p.relative_to(root) for p in (root/'tests').glob('*.lua'))
    for src in fix_files+[fix_toc,Path("Bindings.xml")]+fixtures+[Path('docs/native-acceptance.md'),toc.relative_to(root)]:
        dest=addon/src
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(root/src,dest)
    for name in ['media','licenses']:
        shutil.copytree(root/name,addon/name)
    assert list(addon.parent.iterdir())==[addon]
    assert not (Path(temp)/'WTF').exists()
    for case in ('long-load','rewarm','rewarm-native','book-churn','idle','talents','partial','bags','early','external','book','gear','social',
                 'priority','replace','ticks','instant-bags','instant-talents','combat-talents','instant-book','native-book','instant-gear'):
        subprocess.run([lua,'tests/panel_preparation.lua','zhCN',case],cwd=addon,check=True)
    from plate_coverage import trace_plates
    trace_plates(addon, lua)
    for locale in langs:
        for manifest in (toc.name,fix_toc.name):
            subprocess.run([lua,'tests/expedition.lua',locale,manifest],cwd=addon,check=True)
            subprocess.run([lua,'tests/dispel.lua',locale,manifest],cwd=addon,check=True)
        subprocess.run([lua,'tests/tweaks_behavior.lua',locale,'standalone'],cwd=addon,check=True)
    print('PASS: DFUI only, 8 locales, 61 native owners and toggles, no required addon or external media root')
    for locale in ('zhCN','enUS'):
        subprocess.run([lua,'tests/plate_integration.lua',locale,'fixture'],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_combat.lua',locale,'retention'],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_combat.lua',locale,'finisher'],cwd=addon,check=True)
    for locale in langs:
        subprocess.run([lua,'tests/plate_combat.lua',locale,'judgement'],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_integration.lua',locale,'data'],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_combat.lua',locale,'logs'],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_render.lua',locale],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_native.lua',locale],cwd=addon,check=True)
        subprocess.run([lua,'tests/plate_native.lua',locale,'super'],cwd=addon,check=True)
        if locale in ('zhCN','enUS'):
            for mode in ('import','turtle','pool'):
                subprocess.run([lua,'tests/plate_native.lua',locale,mode],cwd=addon,check=True)
    from plate_release import check_release
    check_release(lua, addon, langs)
    for locale in ['zhCN','enUS']:
        subprocess.run([lua,'tests/p0_prediction.lua',locale,'external'],cwd=addon,check=True)
        subprocess.run([lua,'tests/p0_prediction.lua',locale,'ace'],cwd=addon,check=True)
        subprocess.run([lua,'tests/p0_storage.lua',locale,fix_toc.name],cwd=addon,check=True)
        subprocess.run([lua,'tests/p0_modules.lua',locale,'gates',fix_toc.name],cwd=addon,check=True)
        for manifest in (toc.name,fix_toc.name):
            for mode in ('off','range','plates','target','predict','combined','enhanced','reject','partial'):
                subprocess.run([lua,'tests/p0_modules.lua',locale,mode,manifest],cwd=addon,check=True)
        subprocess.run([lua,'tests/raid_settings.lua',locale,'1.0',fix_toc.name],cwd=addon,check=True)
        result=subprocess.run([lua,'tests/native.lua',locale],cwd=addon,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        output=result.stdout.decode('utf8',errors='replace').replace('\r\n','\n')
        print(output,end='')
        assert not result.returncode and 'PASS: '+locale+' on Lua 5.0.3' in output
        for suite in ui_suites:
            args = ['1.0',toc.name] if suite.name=='raid_settings.lua' else []
            result = subprocess.run([lua, str(suite), locale, *args], cwd=addon, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            output = result.stdout.decode('utf8', errors='replace').replace('\r\n', '\n')
            # ui_layout also runs native.lua to establish the frames used by the tests.
            if not result.returncode and suite.name in ('ui_layout.lua','ui_meter.lua'):
                output = output.partition('PASS: '+locale+' on Lua 5.0.3\n')[2]
            print(f'[{locale}] {suite.name}')
            print(output, end='')
            assert not result.returncode and 'PASS' in output, (locale, suite)
        subprocess.run([lua, 'tests/ui_talents.lua', locale, '7', 'missing-mask'], cwd=addon, check=True)
        # Full-size default configuration above, plus all opt-in settings at each font scale.
        for step in range(7, 16):
            font_scale = f"{step / 10:.1f}"
            subprocess.run([lua, "tests/player_states.lua", locale, font_scale], cwd=addon, check=True)
            result = subprocess.run([lua, "tests/ui_settings.lua", locale, font_scale, "all"],
                                    cwd=addon, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            output = result.stdout.decode("utf8", errors="replace")
            if result.returncode or "PASS: localized labels" not in output:
                raise RuntimeError(f"{locale} {font_scale}: {output}")
            print(f"PASS: {locale} optional modules enabled, font scale {font_scale}")
    assert Path(temp).resolve().parent==Path(tempfile.gettempdir()).resolve()
print('PASS: isolated code and complete DFUI media directory. No game client or real saved variables used.')
