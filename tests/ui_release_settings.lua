-- Run inside a disposable copy. The account and all profiles are synthetic.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
-- The settings fixture stores visibility in hidden, the native fixture in shown.
local function visible(f)
    while f and f~=UIParent do
        if not f:IsShown() then return false end
        f=f:GetParent()
    end
    return true
end
for _,f in ipairs(frames) do f.IsVisible=visible end
local create=CreateFrame
function CreateFrame(a,b,c,d)
    local f=create(a,b,c,d)
    f.IsVisible=visible
    return f
end
local function val(id) return (S:Values(assert(S.entries[id],id))) end
local function open() W:Open("概览") end
local function click(b) assert(b:IsShown() and b:GetScript("OnClick")) fire(b,"OnClick") end

-- Simulate failure before storage, after storage, and after a partial undo.
do
    W:Open("聊天")
    local x,y="Chat.chatTimestamps","Chat.timestampFormat"
    local a,b=val(x),val(y)
    local write=S.Write
    local spec={ids={y,x},title="test"}
    local values={[x]=not a,[y]=b=="时分秒" and "十二小时" or "时分秒"}
    local history=S:HistoryCopy()
    for _,case in ipairs({"refuse","callback","throw"}) do
        local first
        function S:Write(m,k,v)
            local key=m.."."..k
            if not first then first=key end
            if key==y and v==values[y] then
                if case=="refuse" then return false end
                write(self,m,k,v)
                if case=="throw" then error("synthetic listener") end
                return false
            end
            return write(self,m,k,v)
        end
        W:ApplyCombo(spec,values,"test")
        S.Write=write
        assert(val(x)==a and val(y)==b and not W.batch and not W.comboLead,case)
        assert(first==x,"parent must be applied before child")
        assert(W.SameSnapshot(S:HistoryCopy(),history))
    end
    W:ApplyCombo(spec,values,"test")
    local applied=assert(W.undo)
    assert(applied.members and val(x)==values[x] and val(y)==values[y])
    function S:Write(m,k,v)
        if m.."."..k==y and v==b then return false end
        return write(self,m,k,v)
    end
    W:Undo()
    S.Write=write
    assert(val(x)==values[x] and val(y)==values[y] and W.undo==applied)
    W:Undo()
    assert(val(x)==a and val(y)==b)
    -- Fail again during recovery. A successful undo must never be announced.
    function S:Write(m,k,v)
        if m.."."..k==y or (m.."."..k==x and v==a) then return false end
        return write(self,m,k,v)
    end
    W:ApplyCombo(spec,values,"test")
    S.Write=write
    assert(W.failed[x] and W.pending[x] and not W.writingGroup and val(x)~=a)
    S:Write("Chat","chatTimestamps",a)
    W:Delivery(S.entries[x],true)
    assert(not W.failed[x] and not W.pending[x])
    S:Write("Chat","chatTimestamps",true)
    S:Write("Chat","timestampFormat",values[y])
    local item,allowed=W:RecentChange(S.entries[y])
    assert(item and allowed)
    S:Write("Chat","chatTimestamps",false)
    local same,reversible=W:RecentChange(S.entries[y])
    assert(same==item and reversible and S:Prerequisite(S.entries[y])==x)
    local why=assert(S:Reason(S.entries[y]))
    open()
    local seen,show=nil,DFUI.tools.ShowPanelTip
    DFUI.tools.ShowPanelTip=function(owner,anchor,title,body)
        seen=string.find(body,DFUI.L(why),1,true)
    end
    for _,line in ipairs(W.visible) do
        if line.linkEntry==S.entries[y] then fire(line,"OnEnter") end
    end
    DFUI.tools.ShowPanelTip=show
    assert(seen)
    W:Undo(item)
    assert(val(y)==b and not val(x))
    S:Write("Chat","chatTimestamps",a)
    log("PASS batch rollback, undo retry, partial recovery warning")
end


local meta=GetAddOnMetadata
local current
for line in io.lines(DFUI_TEST_TOC or "Dragonflight.toc") do
    local _,_,v=string.find(line,"^## Version:%s*([%d%.]+)")
    if v then current=v end
end
local version=assert(current,"missing TOC version")
GetAddOnMetadata=function(name,key)
    if key=="Version" then return version end
    return meta(name,key)
end
local function section(id)
    local active
    for _,row in ipairs(W.visible) do
        if row.text and row.button then
            local title=row.text:GetText()
            if title==DFUI.L("本版新增").."  ·  "..version then
                active=true
                if not id then return row end
            elseif title==DFUI.Presets.L("最近修改") then return
            elseif active and title==S:Title(S.entries[id]) then return row end
        end
    end
end
local x="WorldMap.zoneLevels"
DFUI_DB_SETUP={keep=41,lastVersionCheck={version="2.1"},settingsRead={["2.2"]={[x]=true}}}
local ids,release=S:ReleaseSettings()
assert(ids and release==current)
local unique={}
for _,id in ipairs(ids) do
    assert(S.entries[id] and not unique[id],id)
    unique[id]=true
end
assert(unique[x] and unique["Cast.showPushback"] and unique["Merchant.bulkBuy"])
open()
assert(section(x) and DFUI_DB_SETUP.settingsRead["2.2"][x])
DFUI_DB_SETUP.settingsRead=nil
UnitClass=function() return "Mage","MAGE" end
HasFullControl=nil
open()
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({.8,1}) do
        viewport(size[1],size[2],scale)
        open()
        local row=assert(section(x))
        assert(row.yTop>=section().yTop+section():GetHeight())
        assert(row.yTop+row:GetHeight()<=W.recentTop and row.text:GetWidth()+row.button:GetWidth()<=row:GetWidth())
        assert(row.button:IsShown() and row.button:GetHeight()<=row:GetHeight())
    end
end
assert(section(x) and not section("Bags.poisonClick") and not section("Ui.controlWarn"))
assert(not section("Raid.ownHots") and not section("Raid.ownShield"))
assert(not DFUI_DB_SETUP.settingsRead)
W:Search(x)
W:Locate(S.entries[x])
assert(not DFUI_DB_SETUP.settingsRead)
open()
local button=section(x).button
local reason=S.Reason
function S:Reason(r) if r.id==x then return "disabled" end return reason(self,r) end
click(button)
assert(not DFUI_DB_SETUP.settingsRead)
open()
assert(not section(x))
S.Reason=reason
open()
local old=W.Locate
function W:Locate(r) end
click(section(x).button)
assert(not DFUI_DB_SETUP.settingsRead)
W.Locate=old
local history=S:HistoryCopy()
click(section(x).button)
local row=W.rows[x]
assert(row:IsVisible() and row.input:IsVisible() and W.current==W.routes[x].object)
local read=assert(DFUI_DB_SETUP.settingsRead,"no read")
assert(read[version][x] and DFUI_DB_SETUP.keep==41 and DFUI_DB_SETUP.lastVersionCheck.version=="2.1")
assert(W.SameSnapshot(S:HistoryCopy(),history))
open()
assert(not section(x))
local profile=DFUI_CUR_PROFILE[UnitName("player")]
DFUI_CUR_PROFILE[UnitName("player")]="Other"
open()
assert(not section(x))
DFUI_CUR_PROFILE[UnitName("player")]=profile
DFUI:SaveTempDB()
assert(not DFUI_PROFILES[profile or "Default"].settingsRead and not DFUI.tempDB.settingsRead)
local candidate=DFUI:ImportCandidate({Map={showWear=true}},true)
assert(not candidate.settingsRead and DFUI_DB_SETUP.settingsRead[version][x])
local exported=assert(DFUI.Presets:Export())
local imported=assert(DFUI.Presets:Import(exported))
assert(not imported.profile.settingsRead and DFUI_DB_SETUP.settingsRead[version][x])
version="unknown"
open()
assert(not section())
version=current
read[version]={unknown=true,[x]="true"}
open()
assert(section(x))
DFUI_DB_SETUP.settingsRead=false
open()
assert(section(x) and DFUI_DB_SETUP.settingsRead==false)
click(section(x).button)
assert(DFUI_DB_SETUP.settingsRead[version][x])
HasFullControl=function() return true end
UnitClass=function() return "Rogue","ROGUE" end
open()
assert(section("Ui.controlWarn"))
local observed=0
for _,id in ipairs((S:ReleaseSettings())) do
    if section(id) then
        click(section(id).button)
        assert(DFUI_DB_SETUP.settingsRead[version][id],id)
        observed=observed+1
        open()
    end
end
assert(observed>0 and not section())
UnitClass=function() return "Priest","PRIEST" end
open()
for _,id in ipairs({"Raid.ownHots","Raid.ownShield"}) do
    if not S:Reason(S.entries[id]) then
        click(assert(section(id),id).button)
        assert(DFUI_DB_SETUP.settingsRead[version][id],id)
        open()
    end
end
assert(not section())
log("PASS version list, locale, role, disabled and hidden entries, profile isolation",arg[1],arg[2],arg[4])
