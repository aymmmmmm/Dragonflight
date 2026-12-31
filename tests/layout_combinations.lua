-- Real preset plans and saved positions, synthetic UIParent and 40-member raid.
local log=print
DFUI_TEST_TOC=arg[2]
arg[2],arg[3]="1.0","all"
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K,R,M=DFUI.Presets,DFUI.Raid,DFUI.Profiler
local copy=DFUI.Tweaks.Clone
local now=0
function GetTime() return now end
local function frame(x,y,w,h,ratio)
    local f=CreateFrame()
    function f:IsVisible() return self:IsShown() end
    function f:GetEffectiveScale() return UIParent:GetEffectiveScale()*ratio end
    f.x,f.y=x/ratio,y/ratio
    f:SetWidth(w/ratio) f:SetHeight(h/ratio)
    return f
end
local function clear(f,other)
    local l,b,r,t=DFUI.HUDBounds(other)
    if not l then return end
    local s=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local x,y=f.x*s,f.y*s
    assert(x+f:GetWidth()*s<=l or x>=r or y<=b or y-f:GetHeight()*s>=t,"overlapping sampler")
end
local saved={x=24,y=520}
DFUI_CUR_PROFILE.__profilerPoint=saved
DFUI_FRAMEPOS.DFUIWear={point="TOPRIGHT",ox=-35,oy=-123}
DFUI_FRAMEPOS.Minimap={point="TOPRIGHT",ox=-26,oy=-61}
local old=copy(DFUI_FRAMEPOS)
local db=DFUI.tempDB
db.Map.showWear,db.WorldMap.zoneLevels,db.Raid.ownShield,db.Raid.ownHots=true,true,true,true
local originalRaid=db.Raid
local previous=copy(db)
local members={}
for i=1,8 do
    members[i]={}
    for j=1,5 do members[i][j]={name="Test"..i..j,group=i,role="HEALER"} end
end
local cases,visible,hidden=0,0,0
for _,role in ipairs({"tank","healer","melee","ranged","pvp"}) do
    local options=K:Options(false)
    options.role,options.scene,options.class=role,"raid","PRIEST"
    local plan=assert(K:Preview(options))
    local raid=plan.after.profile.Raid
    assert(raid.ownShield and raid.ownHots and plan.after.profile.Map.showWear and plan.after.profile.WorldMap.zoneLevels)
    local grid=R:Plan(raid,members,raid.compact,true,false)
    assert(table.getn(grid.cells)==40 and grid.width>0 and grid.height>0)
    local cell=frame(0,0,grid.w,grid.h,1)
    cell.mark,cell.layout,cell.role=CreateFrame(),grid,"HEALER"
    db.Raid=raid
    for _,mode in ipairs({"姓名优先","完整优先"}) do
        raid.buffLayout=mode
        for n=0,6 do
            for d=0,3 do
                for harmful=0,3 do
                    cell.digits=true
                    local fit=R:ShieldFits(cell,d,n,harmful)
                    if fit then
                        assert(n<6)
                        visible=visible+1
                    else hidden=hidden+1 end
                end
            end
        end
    end
    db.Raid=originalRaid
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,scale in ipairs({.8,1}) do
            viewport(size[1],size[2],scale)
            DFUIRaidFrame=frame(16,230,grid.width,grid.height,1.2)
            ChatFrame1=frame(0,0,420,222,.85)
            DFUIWear=frame(1200,530,54,16,1)
            M:Toggle()
            local f=DFUIProfiler
            assert(f:IsShown() and debug.gethook())
            clear(f,DFUIRaidFrame) clear(f,ChatFrame1) clear(f,DFUIWear)
            -- The current preferred point becomes occupied as the raid moves.
            local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
            DFUIRaidFrame=frame(f.x*ratio,(f.y-96)*ratio,240,96,1)
            now=now+1 fire(f,"OnUpdate")
            assert(f:IsShown() and debug.gethook())
            clear(f,DFUIRaidFrame) clear(f,ChatFrame1)
            assert(DFUI_CUR_PROFILE.__profilerPoint==saved and saved.x==24 and saved.y==520)
            M:Toggle() assert(not debug.gethook())
            cases=cases+1
        end
    end
end
assert(cases==40 and hidden>0 and visible>0)
assert(W.SameSnapshot(previous,db) and W.SameSnapshot(old,DFUI_FRAMEPOS))
viewport(1366,768,1)
DFUIRaidFrame:Hide() ChatFrame1:Hide()
M:Toggle()
assert(DFUIProfiler.x==saved.x and DFUIProfiler.y==saved.y)
ChatFrame1=frame(0,0,450,208,1)
ChatFrame1Tab=frame(40,208,170,32,1)
now=now+1 fire(DFUIProfiler,"OnUpdate")
clear(DFUIProfiler,ChatFrame1Tab)
ChatFrame1Tab:Hide()
now=now+1 fire(DFUIProfiler,"OnUpdate")
assert(DFUIProfiler.x==saved.x and DFUIProfiler.y==saved.y)
DFUIRaidFrame=frame(0,0,1366,768,1)
now=now+1 fire(DFUIProfiler,"OnUpdate")
assert(not DFUIProfiler:IsShown() and not debug.gethook())
M:Toggle() assert(not DFUIProfiler:IsShown() and not debug.gethook())
log("PASS HUD combinations",arg[1],DFUI_TEST_TOC,cases,visible,hidden)
