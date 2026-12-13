"""Optional offline comparison. Execute pinned upstream logic in local Lua scopes
with identical inputs to the DFUI rendering fixtures. No original addon is loaded."""
import subprocess, sys, tempfile
from pathlib import Path

root=Path(__file__).resolve().parents[1]
lua=Path(sys.argv[1]).resolve(strict=True)
rev='9b2ebdf486864fea61a0bb8a5506cc88983ce37b'
def source(path):
    return subprocess.check_output(['git','-C',str(root.parent/'ShaguPlates'),'show',rev+':'+path]).decode('utf-8-sig').splitlines()
def part(src,lo,hi,start):
    assert src[lo-1].strip().startswith(start), (lo,start)
    return '\n'.join(src[lo-1:hi])+'\n'
plate=source('modules/nameplates.lua')
api=source('api/api.lua')
render=(root/'tests/plate_render.lua').read_text('utf8')
combat=(root/'tests/plate_combat.lua').read_text('utf8')

def inject(src,mark,block):
    assert src.count(mark)==1,mark
    return src.replace(mark,'do\n'+block+'\nend\n'+mark)

render=inject(render,'for kind,key in pairs({ENEMY_NPC=',"""
local flags={}
local C={nameplates=flags}
local L={critters={},totems={}}
"""+part(plate,99,127,'local function HidePlate')+"""
local cases=0
for kind,keys in pairs({ENEMY_NPC={"hideEnemyNPC","enemynpc"},ENEMY_PLAYER={"hideEnemyPlayer","enemyplayer"},
  FRIENDLY_PLAYER={"hideFriendlyPlayer","friendlyplayer"},FRIENDLY_NPC={"hideFriendlyNPC","friendlynpc"},
  NEUTRAL_NPC={"hideNeutral","neutralnpc"}}) do
    d.kind=kind
    for i=0,31 do
        local function on(bit) return math.mod(math.floor(i/bit),2)==1 end
        c[keys[1]],c.keepInjured,c.keepTarget=on(1),on(2),on(4)
        d.target,d.health.value=on(8),on(16) and 100 or 99
        flags[keys[2]],flags.fullhealth,flags.target=on(1) and "1" or "0",on(2) and "1" or "0",on(4) and "1" or "0"
        refresh()
        assert(v.showHealth==(not HidePlate(kind,d.name,on(16),d.target)),kind.." mask "..i)
        cases=cases+1
    end
    c[keys[1]],flags[keys[2]]=false,"0"
end
d.target,c.keepInjured,c.keepTarget=false,true,true
io.write("PASS original vs DFUI: ",cases," health visibility combinations\\n")
""")
combat=inject(combat,'local expected={percent=',"""
local floor,ceil=math.floor,math.ceil
local C={appearance={cd={}},unitframes={},nameplates={showhp="1"}}
local ShaguPlates_config=C
local ShaguPlates={api={rgbhex=function() return "" end,GetStringColor=function() return 1,1,1 end}}
"""+part(api,144,151,'function ShaguPlates.api.round')+"""
local round=ShaguPlates.api.round
"""+part(api,369,382,'function ShaguPlates.api.Abbreviate')+part(api,1216,1276,'function ShaguPlates.api.GetColoredTimeString')+"""
local Abbreviate=ShaguPlates.api.Abbreviate
local plate={health={text=CreateFrame()}}
local function original(hp,hpmax)
"""+part(plate,725,755,'if C.nameplates.showhp')+"""
    return plate.health.text.text
end
local cases,miss=0,{}
for _,short in ipairs({false,true}) do
    c.shortNumbers=short
    C.unitframes.abbrevnum=short and "1" or "0"
    for _,mode in ipairs({"percent","cur","curperc","curmax","curmaxs","curmaxperc","curmaxpercs","deficit"}) do
        c.hpFormat,C.nameplates.hptextformat=mode,mode
        for _,hp in ipairs({0,1,1000,1001,4200,1000000,1000001,2350000}) do
            d.health.value,d.health.maximum=hp,2350000
            local expected,actual=original(hp,d.health.maximum),P:HPText(d,c)
            if expected~=actual then table.insert(miss,mode.." "..hp.." "..tostring(actual).." vs "..expected) end
            cases=cases+1
        end
    end
end
d.health.value,d.health.maximum,c.shortNumbers=4200,8000,false
local label=CreateFrame()
for _,tenths in ipairs({false,true}) do
    c.timerTenths=tenths
    C.appearance.cd.milliseconds=tenths and "1" or "0"
    for _,left in ipairs({.05,.15,.25,1.25,2.65,4.95,5,5.01,99,99.01,5940,5940.01,356400,356401}) do
        local expected=string.gsub(ShaguPlates.api.GetColoredTimeString(left),"|r","")
        P:Timer(label,left,c,12)
        if label.text~=expected then table.insert(miss,"timer "..left.." "..label.text.." vs "..expected) end
        cases=cases+1
    end
end
assert(table.getn(miss)==0,table.concat(miss,", "))
io.write("PASS original vs DFUI: ",cases," HP and timer outputs\\n")
""")
combat=inject(combat,'c.debuffTimers=false',"""
local flags={}
local C={nameplates={debuffs=flags}}
local strlower=string.lower
local function strsplit(delimiter,list)
    local parts={}
    for item in string.gfind(list,"[^#]+") do table.insert(parts,item) end
    return unpack(parts)
end
"""+part(plate,163,190,'local filter, list, cache')+"""
local cases=0
for _,mode in ipairs({"none","whitelist","blacklist"}) do
    for _,list in ipairs({"","SLOW","Unknown#Slow",moon,"Other#slow#"..moon}) do
        flags.filter,flags[mode]=mode,list
        c.debuffFilter,c.debuffWhitelist,c.debuffBlacklist=mode,list,list
        DebuffFilterPopulate()
        P:UpdateCombat(d,c)
        local n=0
        for i,name in ipairs(active) do
            if DebuffFilter(name) then
                n=n+1
                assert(d.combatIcons[n].icon.texture=="icon"..i,mode.." "..list)
            end
        end
        assert(n==d.visibleDebuffs,mode.." "..list)
        cases=cases+1
    end
end
c.debuffFilter="none"
P:UpdateCombat(d,c)
io.write("PASS original vs DFUI: ",cases," ordered debuff lists\\n")
""")
with tempfile.TemporaryDirectory(prefix='dfui-paired-') as tmp:
    for suite,script in [('render',render),('combat',combat)]:
        file=Path(tmp)/(suite+'.lua')
        file.write_bytes(script.encode('utf8'))
        for lang in ['zhCN','enUS']:
            subprocess.run([lua,file,lang],cwd=root,check=True)
