-- Isolated Lua 5.0.3 client API fixture. No real settings, logs or DLLs needed.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local E=DFUI.gui.Extensions
local function click(f)
    assert(f and f:IsShown() and f:GetScript("OnClick"))
    fire(f,"OnClick")
end
local function layout()
    local bottom=0
    for _,f in ipairs(W.visible) do
        assert(f.yTop>=bottom and f.x+f:GetWidth()<=W.listWidth,f.id or W.current.name)
        bottom=f.yTop+f:GetHeight()
    end
    assert(bottom<=W.content:GetHeight())
    if W.current.extension then
        local right=0
        for _,b in ipairs(W.current.buttons) do
            assert(b.x>=right and b.x+b:GetWidth()<=W.listWidth)
            right=b.x+b:GetWidth()
        end
    end
end
local np,xp,writes,reads={}, {},0,0
local native=GetCVar
local fail,wrong,unknown
function GetCVar(k)
    if string.find(k,"^NP_") then
        reads=reads+1
        if k==fail then error("not available") end
        if k==wrong then return {} end
        return np[k]
    end
    return native(k)
end
function SetCVar(k,v)
    assert(np[k] and type(v)=="string")
    writes=writes+1
    if k==unknown then return end
    np[k]=v
end
UnitXP=function() return 0 end
SUPERWOW_VERSION="1.5"
local counts={Nampower=0,UnitXP=0}
for _,m in ipairs({"Nampower","UnitXP"}) do
    click(W.objectButtons[m])
    for _,g in ipairs(W.current.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            assert(r.lock and r.native==nil and not S:Different(r),id)
            counts[m]=counts[m]+1
            local v=r.extension[3]
            if m=="Nampower" then np[r.k]=type(v)=="boolean" and (v and "1" or "0") or tostring(v)
            else xp[r.k]=v end
        end
    end
end
assert(counts.Nampower==43 and counts.UnitXP==18 and writes==0)
local forbidden=0
function UnitXP(k,action,value)
    if k=="nop" then return true end
    if k=="screenshot" or k=="combatTextSP3" or k=="perfectScreenshot" or string.find(k,"^combatTextSP3") then
        forbidden=forbidden+1 error("unsafe read")
    end
    if k=="cameraVerticalDisplacement" then k="cameraHeight" end
    if action=="get" then
        if k=="weatherAlwaysClear" then return not xp[k],not xp[k],not xp[k] end
        return xp[k]
    end
    writes=writes+1
    if action=="set" then xp[k]=value
    elseif type(action)=="number" then xp[k]=action
    else xp[k]=action=="enable" end
    return xp[k]
end
E:Refresh()
local function record(m,k) return assert(S.entries[m.."."..k]) end
local r=record("Nampower","NP_EnableAuraCastEvents")
local k=r.k
local q=record("Nampower","NP_SpellQueueWindowMs")
local camera=record("UnitXP","cameraHeight")
local count=0
for _,row in pairs(S.entries) do
    if row.extension and not row.lock then
        assert(not S:Different(row),row.id)
        count=count+1
    end
end
assert(count==57,count)
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({.8,1}) do
        viewport(size[1],size[2],scale)
        for _,m in ipairs({"Nampower","UnitXP","SuperWoW","诊断"}) do
            click(W.objectButtons[m])
            layout()
            if m~="诊断" then
                assert(W.objectButtons[m].marker:IsShown())
                local shown={}
                for i,b in ipairs(W.current.buttons) do
                    click(b)
                    layout()
                    for _,f in ipairs(W.visible) do
                        if f.id then
                            if i>1 then assert(not shown[f.id]) shown[f.id]=true end
                            local row=S.entries[f.id]
                            if row.extension and not row.lock then assert(f.input and f.input:IsShown(),row.id) end
                        end
                    end
                end
                for _,g in ipairs(W.current.groups) do
                    for _,id in ipairs(g.ids) do assert(shown[id],id) end
                end
                click(W.current.buttons[1])
            end
        end
        print("DLL",size[1],size[2],GetLocale(),arg[2],scale,base.mainFrame:GetScale(),UIParent:GetEffectiveScale())
    end
end
assert(writes==0 and forbidden==0)
-- Exercise each supported control in both directions, including false booleans.
local roundtrips=0
for _,m in ipairs({"Nampower","UnitXP"}) do
    click(W.objectButtons[m])
    for i=2,table.getn(W.current.buttons) do
        click(W.current.buttons[i])
        for _,id in ipairs(W.current.part.ids) do
            local item=S.entries[id]
            if not item.lock then
                local original=item.native
                local target
                if type(original)=="boolean" then target=not original
                else target=original+item.extension[6] end
                assert(S:Write(m,item.k,target) and item.native==target,id)
                assert(S:Write(m,item.k,original) and not S:Different(item),id)
                roundtrips=roundtrips+1
            end
        end
    end
    click(W.current.buttons[1])
end
assert(roundtrips==57 and forbidden==0)
W:Open("SuperWoW","SuperWoW.clickthrough")
local sw=S.entries["SuperWoW.clickthrough"]
local current=S:Values(sw)
Clickthrough=function() error("DLL refused call") end
W:Refresh()
assert(S:Write("SuperWoW","clickthrough",not current)==false and S:Values(sw)==current)
Clickthrough=nil
W:Refresh()
assert(S:Blocked(sw) and not S:ResetOne(sw))
local bg=record("SuperWoW","backgroundsound")
local get,set=GetCVar,SetCVar
local old=S:Values(bg)
local raw=old and "1" or "0"
GetCVar=function(key) if key=="BackgroundSound" then return raw end return get(key) end
SetCVar=function() end
assert(S:Write(bg.m,bg.k,not old)==false and S:Values(bg)==old)
SetCVar=function(key,v) assert(key=="BackgroundSound") raw=v end
S:Write(bg.m,bg.k,not old)
assert(S:Values(bg)~=old)
S:Write(bg.m,bg.k,old)
GetCVar,SetCVar=get,set
W:Open("Nampower")
local box=r.workspaceControl
box:SetChecked(true) click(box)
assert(np[k]=="1" and S:Different(r) and W.undo)
W:Undo()
assert(np[k]=="0" and not S:Different(r))
assert(S:Write(q.m,q.k,520) and np[q.k]=="520")
assert(S:Write(r.m,k,true))
click(W.visible[table.getn(W.visible)].button)
assert(W.modal:IsShown())
local action=W.modal.action
W.modal:Hide()
action()
assert(np[q.k]=="500" and np[k]=="0" and W.undo)
W:Undo()
assert(np[q.k]=="520" and np[k]=="1")
click(W.rows[r.id].star)
assert(S:Favorite(r.id))
W:Search(k)
assert(table.getn(S.results)==1 and S.results[1]==r)
S:Jump(r)
assert(W.current.part==W.routes[r.id] and W.rows[r.id]:IsShown())
fail=q.k wrong="NP_MinBufferTimeMs"
W:Open("Nampower",q.id)
assert(q.lock and not W.rows[q.id].input and record("Nampower",wrong).lock and not r.lock)
fail=nil wrong=nil
unknown=k
assert(S:Write(r.m,k,false)==false and r.native==true)
unknown=nil
local n=writes
NampowerConfig={}
assert(S:Write(r.m,k,false)==false and writes==n and r.lock)
W:Open("Nampower",r.id)
assert(not W.rows[r.id].input and W.rows[r.id].readout:IsShown())
assert(not S:ResetOne(r))
W:Search(k)
assert(S:Blocked(r))
W:ExitSearch()
local opened=0
SlashCmdList=SlashCmdList or {}
SlashCmdList.NAMPOWERCONFIG=function() opened=opened+1 end
SLASH_NAMPOWERCONFIG1="/npc"
W:Open("Nampower")
click(W.visible[1].button)
assert(opened==1 and writes==n)
NampowerConfig=nil SlashCmdList.NAMPOWERCONFIG=nil
W:Open("Nampower",q.id)
assert(not q.lock and W.rows[q.id].input:IsShown())
assert(W.rows[q.id].less:IsShown() and W.rows[q.id].more:IsShown())
np[q.k]="600"
assert(S:Write(q.m,q.k,580)==false and np[q.k]=="600" and q.native==600)
W:Open("UnitXP",camera.id)
assert(S:Write(camera.m,camera.k,.3) and xp.cameraHeight==.3)
W:Undo()
assert(xp.cameraHeight==0)
local bad=record("UnitXP","perfectScreenshot")
assert(bad.lock and not S:Write(bad.m,bad.k,true))
UnitXP_SP3_Addon={dataVersion=34,perfectScreenshot=false,combatTextSP3=true,combatTextSP3_fontSize=40,combatTextSP3_nameplateHeight=55}
W:Open("UnitXP",bad.id)
assert(bad.native==nil and bad.lock and not W.rows[bad.id].input)
assert(W.rows[bad.id].readout:GetText()==E:Readout(bad))
assert(camera.lock and not S:Write(camera.m,camera.k,.2))
-- Both actual companion schemas: only selected fields are saved, with no bulk replay.
local originalUnitXP=UnitXP
local function replay() error("unexpected bulk replay") end
NampowerConfig={PushAll=replay,RefreshWidgets=replay}
NampowerConfigDB={untouched=9}
local shared={dataVersion=34,untouched=7,combatTextSP3_fontName="Cambria"}
for key,v in pairs(xp) do shared[key]=v end
UnitXP_SP3_Addon=shared
UnitXP_SP3_UI_OnClick=replay
local scene=true
local specialCalls=0
function UnitXP(cmd,op,v)
    if cmd=="screenshot" then
        assert(op=="good" or op=="perfect")
        specialCalls=specialCalls+1
        xp.perfectScreenshot=op=="perfect"
        return xp.perfectScreenshot and 1 or 0
    elseif cmd=="combatTextSP3" then
        specialCalls=specialCalls+1
        if op=="enable" or op=="disable" then
            xp.combatTextSP3=op=="enable"
            return xp.combatTextSP3,scene
        end
        local field=({setFontSize="fontSize",setNameplateHeight="nameplateHeight",setFontName="fontName"})[op]
        assert(field and v~=nil)
        xp["combatTextSP3_"..field]=v
        return v,scene
    end
    return originalUnitXP(cmd,op,v)
end
local checked={}
local function toggle(self,value) checked[self.key]=value end
NampowerCfg_NP_EnableAuraCastEvents={key="np",SetChecked=toggle}
xpsp3_checkButton_combatTextSP3={key="ct",SetChecked=toggle}
local total=0
for _,m in ipairs({"Nampower","UnitXP"}) do
    W:Open(m)
    local db=W.current.store
    assert(db and db.untouched)
    for _,g in ipairs(W.current.groups) do
        local before=writes+specialCalls
        W:Open(m,g.ids[1])
        assert(writes+specialCalls==before)
        layout()
        for _,id in ipairs(g.ids) do
            local item=S.entries[id]
            assert(not item.lock and W.rows[id].input:IsShown(),id)
            local old=item.native
            local nextValue
            if type(old)=="boolean" then nextValue=not old else nextValue=old+item.extension[6] end
            assert(S:Write(m,item.k,nextValue),id)
            local expected=nextValue
            if m=="Nampower" and type(expected)=="boolean" then expected=expected and 1 or 0 end
            assert(db[item.k]==expected,id)
            assert(S:Write(m,item.k,old) and item.native==old,id)
            total=total+1
        end
    end
end
assert(total==61 and shared.untouched==7 and NampowerConfigDB.untouched==9)
W:Open("Nampower",r.id)
box:SetChecked(false) click(box)
assert(checked.np==false and NampowerConfigDB[k]==0 and np[k]=="0")
W:Undo()
assert(checked.np==true and NampowerConfigDB[k]==1 and np[k]=="1")
unknown=k
assert(not S:Write(r.m,k,false) and NampowerConfigDB[k]==1)
unknown=nil
W:Open("UnitXP","UnitXP.combatTextSP3")
local ct=record("UnitXP","combatTextSP3")
local size=record("UnitXP","combatTextSP3_fontSize")
scene=false
assert(not S:Write(ct.m,ct.k,true) and not xp.combatTextSP3 and not shared.combatTextSP3)
scene=true
ct.workspaceControl:SetChecked(true)
click(ct.workspaceControl)
assert(checked.ct==true and xp.combatTextSP3 and shared.combatTextSP3)
assert(S:Write(size.m,size.k,48) and shared[size.k]==48 and xp[size.k]==48)
shared[size.k]=42
assert(not S:Write(size.m,size.k,46) and shared[size.k]==42)
assert(S:Write(size.m,size.k,47))
assert(S:Write(bad.m,bad.k,true) and xp.perfectScreenshot and shared.perfectScreenshot)
if DFUI_TEST_COMPANIONS then
    DFUI_TEST_COMPANIONS(np,xp,shared)
end
shared.dataVersion=35
W:Open("UnitXP")
assert(camera.lock and bad.lock)
NampowerConfig,NampowerConfigDB,UnitXP_SP3_UI_OnClick=nil,nil,nil
UnitXP_SP3_Addon=nil
UnitXP=function() error("DLL missing") end
W:Open("UnitXP",camera.id)
assert(camera.lock and not W.rows[camera.id].input)
assert(not W.rows[camera.id].less:IsShown() and not W.rows[camera.id].more:IsShown())
assert(not DFUI.tempDB.Nampower and not DFUI.tempDB.UnitXP and forbidden==0)
print("PASS extension guards, native controls, reset, undo, search, favorite and layouts",GetLocale(),arg[2])
