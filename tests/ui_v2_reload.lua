-- The runner supplies a different Lua process per step in a disposable addon.
-- Round-trip only synthetic data. Never read a client's SavedVariables files.
local log=print
local step=assert(tonumber(arg[5]))
local initial={nameplates={width="112",heighthealth="8"},unknown={keep="保留",flag=false}}
local function encode(v)
    if type(v)=="string" then return string.format("%q",v) end
    if type(v)=="boolean" or type(v)=="number" then return tostring(v) end
    assert(type(v)=="table","unexpected saved value "..type(v))
    local fields={}
    for k,item in pairs(v) do
        table.insert(fields,"["..encode(k).."]="..encode(item))
    end
    return "{"..table.concat(fields,",").."}"
end
local function path(n) return "tests/v2_synthetic_"..arg[4].."_"..n..".lua" end
assert(arg[4]=="fix" or arg[4]=="main")
function DFUI_TEST_V2_LOAD()
    if step==1 then
        DFUI_PlatesCharacter={config=DFUI.Tweaks.Clone(initial)}
        DFUI_PlatesAccount={profiles={}}
        DFUI_DB_SETUP={keep=17,settingsRead={["2.2"]={["WorldMap.zoneLevels"]=true}}}
    else
        local read=assert(loadfile(path(step-1)))
        setfenv(read,{})
        DFUI_PlatesCharacter,DFUI_PlatesAccount,DFUI_DB_SETUP=read()
        assert(DFUI_DB_SETUP.keep==17 and DFUI_DB_SETUP.settingsRead["2.2"]["WorldMap.zoneLevels"])
    end
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local c=DFUI_PlatesCharacter
local a=DFUI_PlatesAccount
assert(not c.pendingStyle)
click(W.objectButtons["姓名板"])
if step==1 then
    click(W.styles) click(W.saveCurrent)
    W.saveBox:SetText("副本") fire(W.saveBox,"OnEnterPressed")
    W.escape:Hide()
else
    assert(W.SameSnapshot(initial,c.initialStyle.config))
    assert(table.getn(c.styleHistory)==math.min(step-1,3))
end
assert(a.profiles["副本"])
if step==1 or step>=4 then
    assert(W.SameSnapshot(initial,c.config) and P.active.config.width==112 and P.active.config.healthHeight==8)
else
    assert(c.selectedScene==(step==2 and "sceneDamage" or "sceneTank"))
    assert(P.active.config.width==112 and P.active.config.healthHeight==8 and P.active.config.plateLayout==(arg[4]=="fix" and "dragonflight" or "legacyLayout"))
end
if step<=3 then
    if step==3 then
        click(W.historyButton) click(W.historyRail.rows[1])
        assert(W.candidate.config.width==112)
    else
        if step==1 and arg[4]=="fix" then
            click(W.tabs[1])
            W.rows["full.dfui.plateLayout"].input:StepChoice(1)
            assert(W.draft.config.plateLayout=="dragonflight")
        end
        click(W.styles) click(W.choices[step==1 and "sceneDamage" or "sceneTank"])
    end
    click(W.bar[2]) click(W.modal.yes)
    assert(c.pendingStyle and W.SameSnapshot(c.pendingStyle.before,c.config))
end
if step<5 then
    local out=assert(io.open(path(step),"wb"))
    assert(out:write("return ",encode(c),",",encode(a),",",encode(DFUI_DB_SETUP)))
    out:close()
end
log("PASS reload",arg[4],step,P.active.config.width,P.active.config.healthHeight,table.getn(c.styleHistory or {}))
