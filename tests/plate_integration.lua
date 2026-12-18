-- Real TOC + local frames only. Run through tests/run_native.py.
local log=print
local locale=arg[1]
local function count(t)
    local n=0
    for k in pairs(t) do n=n+1 end
    return n
end
if arg[2]=="data" then
    function GetLocale() return locale end
    DFUI_Libs={}
    dofile("data/casts_enUS.lua")
    dofile("data/casts_zhCN.lua")
    dofile("data/plate_data.lua")
    local t=DFUI_Libs.plateData
    local c,m,d=count(t.critters),count(t.totems),count(t.dyndebuffs)
    assert(c>50 and m>20 and d==7)
    if locale=="enUS" then assert(c==81 and m==26 and t.dyndebuffs.Rupture=="Rupture")
    elseif locale=="zhCN" then assert(c==77 and m==26 and t.dyndebuffs.Rupture=="割裂")
    elseif locale=="zhTW" then
        local spells=DFUI_Libs.spells
        assert(spells["寒冰箭"]==spells.Frostbolt and spells.Frostbolt.t==3000)
        assert(spells["火球術"]==spells.Fireball and spells.Fireball.t==3500)
        assert(t.dyndebuffs["Kidney Shot"]=="腎擊")
    end
    assert(count(DFUI_Libs.spells)>1000 and count(DFUI_Libs.class)>=9)
    log("PASS: plate locale",locale,c,m,d)
    return
end

local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
DFUI:InitTempDB()
if arg[2]=="fixture" then
    dofile("tests/plate_fixture.lua")
    local settings=DFUI.PlateSettings
    local plan=assert(settings:Preview("current"))
    assert(table.getn(plan.rows)==109)
    local seen=0
    for _,r in ipairs(plan.rows) do
        if r.note=="obsolete" then
            assert(not r.selectable and (r.key=="legacy" or r.key=="vpos"))
        else
            assert(r.selectable and r.note~="fallback",r.key)
            local def=r.def
            if def.kind=="color" then
                assert(r.alpha==1)
                for i=1,3 do assert(r.candidate[i]==def.default[i],r.key) end
            elseif r.key=="showFriendly" then assert(r.candidate=="hide")
            elseif r.key=="showHostile" then assert(r.candidate=="show")
            else assert(r.candidate==def.default,r.key) end
            seen=seen+1
        end
    end
    assert(seen==107)
    plan.shared=true
    for i=1,7 do settings:ChooseGroup(plan,i,true) end
    assert(settings:Commit(plan))
    assert(DFUI.tempDB.Nameplates.showHostile=="show")
    assert(ShaguPlates_config.nameplates.showhostile=="1")
    assert(settings:Commit(assert(settings:Preview("undo"))))
    assert(DFUI.tempDB.Nameplates.showHostile=="inherit")
    log("PASS: all 109 source defaults, native import, shared settings and undo",locale)
    return
end
-- Apply a different value to every mapped field, then verify the live DB,
-- serialized profile and rollback to the original state. Include opacity.
do
    local settings=DFUI.PlateSettings
    local plan=settings:Begin()
    plan.shared=true
    local check={}
    local function eq(a,b)
        if type(a)=="table" then return a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
        if type(a)=="number" then return math.abs(a-b)<.00001 end
        return a==b
    end
    local function change(k,v)
        assert(not eq(plan.before[k],v),k)
        check[k]=v
        plan.draft[k]=v
    end
    for _,d in ipairs(settings.fields) do
        if d.id then
            local k=d.key
            local old=plan.before[k]
            if d.kind=="boolean" then change(k,not old)
            elseif d.kind=="choice" or k=="minImprovements" then
                change(k,d.spec[1]==old and d.spec[2] or d.spec[1])
            elseif d.kind=="color" then
                change(k,{.13,.27,.49})
                change(k.."Alpha",.42)
            elseif d.kind=="number" then
                local step=d.spec[3] or 1
                change(k,old+step<=d.spec[2] and old+step or old-step)
            elseif d.kind=="list" then change(k,"frostbolt#slow")
            else error(k) end
        end
    end
    assert(count(check)==120)
    assert(settings:Commit(plan))
    local N=DFUI.Tweaks
    local savedState=N.state
    N.state={pending=true,before={},edits={}}
    local oldPlan=N:Preview()
    local locked=0
    for _,row in ipairs(oldPlan.rows) do
        if row.m=="Nameplates" and row.k=="castbar" then
            assert(not row.chosen and not row.selectable and row.current==check.castbar)
            locked=locked+1
        end
    end
    assert(locked==1 and N:Candidate(oldPlan).Nameplates.castbar==check.castbar)
    N.state=savedState
    log("PASS: pending 61-module migration respects explicit nameplate edits")
    local data=assert(DFUI:DeserializeProfile(DFUI:SerializeProfile(plan.name)))
    local back=settings:Begin()
    back.shared=true
    for k,v in pairs(check) do
        local m=settings.keys[k].mod
        assert(eq(DFUI.tempDB[m][k],v) and eq(data[m][k],v),k)
        back.draft[k]=plan.before[k]
    end
    assert(settings:Commit(back))
    for k in pairs(check) do assert(eq(DFUI.tempDB[settings.keys[k].mod][k],plan.before[k]),k) end
    log("PASS: 107 changed fields + 13 opacity values, live DB, DFUI1 and restore")
end
