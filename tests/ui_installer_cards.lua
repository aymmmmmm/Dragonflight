-- Drive the welcome controls in the real wizard. Widths are estimates in UI units.
local log=print
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    for ch in string.gfind(fs.text or "","[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K=DFUI.Presets
local equal,copy=W.SameSnapshot,DFUI.Tweaks.Clone
local reloads=0
function ReloadUI() reloads=reloads+1 end
local function click(b)
    assert(b:IsShown() and not b.disabled and b:GetScript("OnClick"),tostring(K.step))
    fire(b,"OnClick")
end
local function saved()
    return {DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_PlatesCharacter,DFUI_MeterDB,
        DFUI_TweaksMigration,DFUI_NameplateMigration}
end
local function caption(w,expected)
    local s=w:GetText()
    assert(s and s~="" and not w.dfFullCaption,tostring(w.dfFullCaption or s))
    if expected then assert(s==expected,s.." expected "..expected) end
    local _,size=w:GetFont()
    assert(DFUI.MeasureWidth(s,w)<=w.w and size<=(w.h or w:GetParent().h),s)
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(s,"[\228-\233][\128-\191][\128-\191]"),s)
    end
end
local function bounds(parent,list)
    for i,a in ipairs(list) do
        assert(a.anchor=="TOPLEFT" and a.point=="TOPLEFT" and a.w>0 and a.h>0,i)
        assert(a:IsShown() and a.x>=0 and a.y<=0 and a.x+a.w<=parent.w and a.h-a.y<=parent.h,i)
        for j=1,i-1 do
            local b=list[j]
            assert(a.x+a.w<=b.x or b.x+b.w<=a.x or a.y-a.h>=b.y or b.y-b.h>=a.y,i.."/"..j)
        end
    end
end
local sw,sh,scale
function GetCVar(k)
    if k=="gxResolution" then return sw.."x"..sh end
    if k=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return scale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end

-- A real dock against an inert native chat frame. Movement is only legal on
-- final confirmation, and even that must roll back if the reload fails.
sw,sh,scale=1366,768,1
local level,watched,combat=58,true,false
function UnitLevel() return level end
function GetWatchedFactionInfo() if watched then return "Stormwind",5,0,6000,3000 end end
function UnitAffectingCombat() return combat end
local chat={x=16,y=38,w=265,h=146}
function chat:IsVisible() return true end
function chat:GetLeft() return self.x end
function chat:GetRight() return self.x+self.w end
function chat:GetBottom() return self.y end
function chat:GetTop() return self.y+self.h end
function chat:GetEffectiveScale() return UIParent:GetEffectiveScale() end
function chat:ClearAllPoints() end
function chat:SetWidth(v) self.w=v end
function chat:SetHeight(v) self.h=v end
function chat:GetWidth() return self.w end
function chat:GetHeight() return self.h end
function chat:SetPoint(pt,rel,rpt,x,y) self.x,self.y=x,y end
function chat:SetUserPlaced(v) self.user=v end
function chat:IsUserPlaced() return self.user or false end
ChatFrame1,DEFAULT_CHAT_FRAME=chat,chat
if not DFUI.ChatDock then dofile("modules/chat/dock.lua") end
local db=DFUI.tempDB
db.Bars.showGryphoon=true
db.Raid.prediction=true
db.Raid.dispel=false
db.Raid.tracking=true
db.Raid.hidePower=false
db.Raid.compact=false
db.HealPredict.enabled=true
db.Xprep.enabled=true
db.Xprep.showXpBar=true
db.Chat.enabled=true
db.Meter.enabled=true
db.Assist.autoSell=true
db.Assist.autoRepair=false
db.Bars.multiBarOneShow=true
db.Bars.multiBarTwoShow=true
db.Bars.multiBarThreeShow=false
db.Bars.multiBarFourShow=true
DFUI_MeterDB={{mode="damage",width=180,height=110}}
local function near(x,y) assert(math.abs(x-y)<.01,x.." ~= "..y) end
local allowed={
    Mini={partyFrameScale=true},Player={frameScale=true},Target={frameScale=true},Auras={playerAuraY=true,targetAuraY=true},
    Cast={barWidth=true},Raid={width=true,height=true,gap=true,scale=true,rows=true,flow=true},
    Bars={mainBarScale=true,mainBarSpacing=true,mainBarGrid=true},
    Xprep={xpBarWidth=true,xpBarHeight=true,repBarWidth=true,repBarHeight=true},
    _FramePos={PartyMemberFrame1=true,PartyMemberFrame2=true,PartyMemberFrame3=true,PartyMemberFrame4=true,PlayerFrame=true,TargetFrame=true,DFUIRaidFrame=true,DFUIPartyGrid=true,DFUICastbar=true,
        DFUI_MainBar=true,DFUI_XPBar=true,DFUI_RepBar=true,MultiBarBottomLeft=true,MultiBarBottomRight=true,
        MultiBarLeft=true,MultiBarRight=true}}
for _,name in ipairs({"One","Two","Three","Four"}) do
    allowed.Bars["multiBar"..name.."Scale"]=true
    allowed.Bars["multiBar"..name.."Grid"]=true
end
local function protected(profile)
    local rest=copy(profile)
    for m,keys in pairs(allowed) do for k in pairs(keys) do rest[m][k]=nil end end
    return rest
end
local function stable(plan)
    assert(equal(protected(plan.before.profile),protected(plan.after.profile)))
    for _,key in ipairs({"meter","selection","owners","owned","plate","plateOverrides","windowEdits"}) do
        assert(equal(plan.before[key],plan.after[key]),key)
    end
    for _,row in ipairs(plan.rows) do assert(allowed[row.m][row.k] and not plan.omit[row.id]) end
    assert(plan.after.profile.Raid.height>=32)
end
local initial=copy(saved())
local originalProfile=DFUI:ProfileSnapshot()
K:Open("welcome",true)
local f=K.frame
local w=f.welcome
local function checkLayoutPreview()
    assert(not f.bags:IsShown() and not f.bags:GetScript("OnClick"))
    assert(not f.scene.parts.bags and f.scene.parts.bars)
end
assert(f.fill.rgb[4]==1 and not w.bagBox and not w.bagCheck)
checkLayoutPreview()
-- A failed load on 1.12 may leave the last texture assigned. Try the BLP
-- copy, clear stale scenery if both fail, and retry on the next paint.
do
    local b=w.cards[1]
    local t=b.art
    local normal=t.SetTexture
    function t:SetTexture(path)
        if not string.find(path,"%.tga$") then normal(self,path) end
    end
    t.page=nil
    normal(t,"stale")
    K:Render()
    assert(string.find(t.path,"doll%-r3%.blp$"))
    function t:SetTexture(path)
        if not string.find(path,"doll%-") then normal(self,path) end
    end
    t.page=nil
    normal(t,"stale")
    K:Render()
    assert(not t.page and t.path=="Interface\\Buttons\\WHITE8X8")
    t.SetTexture=normal
    K:Render()
    assert(t.page==3 and string.find(t.path,"doll%-rep3%.tga$"))
end
assert(not w.roles and not K.options.role and not K.options.class and K.plan.layout=="compact")
assert(K.plan.moveChat and chat.y==38)
local r=w.review
for i,key in ipairs(K.layouts) do
    click(w.cards[i]) caption(w.cards[i].text,K:Text(key))
    for j,b in ipairs(w.cards) do
        assert(b.check:IsShown()==(i==j))
        local t=b.art
        local u=t.uv
        assert(t.page==3 and t:IsShown() and string.find(t.path,"doll%-rep3%.tga$"))
        assert(u[1]>0 and u[2]<1 and u[3]>0 and u[4]<1)
        near((u[2]-u[1])/(u[4]-u[3]),t.w/t.h)
        for k=1,j-1 do assert(w.cards[k].art.uv[3]~=u[3]) end
    end
    assert(K.plan and K.plan.layout==key and not K.plan.conflict)
    stable(K.plan)
    local p=f.scene.parts
    assert(p.experience and p.reputation and p.experience.y>p.bars.y and p.reputation.y>p.experience.y)
    assert(p.multiBarOne and p.multiBarTwo and not p.multiBarThree and p.multiBarFour)
    assert(p.multiBarTwo.y<p.multiBarOne.y and p.multiBarOne.y<p.bars.y)
    assert(p.meter and p.chat and p.raid and p.targetCast)
    if i==1 then
        assert(p.player.y<110 and p.target.y<110 and p.target.x<460 and p.raid.height>p.raid.width)
    elseif i==2 then
        assert(p.player.x<p.cast.x and p.target.x>p.cast.x and p.raid.height>p.raid.width)
        near(p.player.y,p.cast.y)
    else
        assert(p.raid.width>p.raid.height and p.raid.y<p.cast.y and p.cast.y<p.multiBarTwo.y)
        assert(p.chat.y+p.chat.height/2<p.player.y-p.player.height/2)
        local a=K.plan.after.profile
        local pos=a._FramePos
        near(pos.PlayerFrame.oy+57*a.Player.frameScale,pos.DFUI_MainBar.oy+18*a.Bars.mainBarScale)
        near(pos.PlayerFrame.oy,pos.TargetFrame.oy)
        near(pos.PlayerFrame.ox,-pos.TargetFrame.ox)
        assert(a.Auras.targetAuraY>0 and a.Auras.playerAuraY>0)
    end
    checkLayoutPreview()
    click(f.zoom) assert(f.expanded) checkLayoutPreview()
    click(f.zoom) assert(not f.expanded) checkLayoutPreview()
    click(f.go)
    for j,b in ipairs(r.items) do
        assert(b:IsShown())
        click(b)
        assert(K.plan.omit[b.id] and not b.check:IsShown())
        stable(K.plan)
        if i==3 and b.id=="chat" then
            assert(K.plan.conflict and not r.apply:GetScript("OnClick"))
        end
        click(b)
    end
    click(r.back)
    assert(equal(initial,saved()) and chat.y==38)
end
bounds(f,{f.hud,f.zoom,f.go,f.cancel,f.skip})
click(w.import) assert(K.step=="import" and not K.options.hudOnly)
click(f.bags) assert(f.scene.parts.bags)
click(f.back) checkLayoutPreview()
click(w.library) assert(K.step=="library") click(f.back)
assert(K.step=="welcome" and K.options.layout=="compact")
level,watched=60,false K:Render()
assert(not f.scene.parts.experience and not f.scene.parts.reputation)
watched=true K:Render()
assert(f.scene.parts.reputation and not f.scene.parts.experience)
level=58
click(f.go)
local plan=K.plan
local forged=copy(plan)
forged.after.profile.Raid.prediction=false
assert(not K:ApplyLayout(forged))
combat=true assert(not K:Commit(plan)) combat=false
db.Raid.dispel=true click(r.apply) assert(K.message and reloads==0)
db.Raid.dispel=false
local reload=ReloadUI
function ReloadUI() return false end
assert(not K:ApplyLayout(plan))
near(chat.y,38) assert(not chat.user)
assert(equal(initial,saved()) and not DFUI.ChatDock.hud)
ReloadUI=reload
click(r.back)
for _,i in ipairs({3,1,2,3}) do
    click(w.cards[i])
    local expected=copy(K.plan.after.profile)
    local count=reloads
    click(f.go) click(r.apply)
    assert(reloads==count+1 and not f:IsShown(),tostring(K.message))
    assert(equal(expected,DFUI:ProfileSnapshot()))
    assert(equal(protected(expected),protected(originalProfile)) and equal(initial[6],DFUI_MeterDB))
    assert(equal(expected,DFUI_PROFILES[K:Environment().profile]))
    assert(DFUI.tempDB.Bars.showGryphoon and not K:State().plainBar)
    K:Open("layout")
    assert(K.step=="welcome" and not K.plan.changed)
end
click(f.cancel)
db=DFUI.tempDB
local raid=DFUI.Raid
db.Raid.compact=true
local grid=raid:Plan(db.Raid,raid:SampleGroups(40),true,true,false)
assert(table.getn(grid.cells)==40 and grid.width<1366 and grid.height<500)
for _,key in ipairs({"classic","expedition","compact"}) do
    DFUI_CUR_PROFILE.__simple=key=="expedition"
    local plan=assert(K:LayoutPlan(key))
    assert(K:ApplyLayout(plan))
    assert(DFUI_CUR_PROFILE.__simple==(key=="expedition"))
    db=DFUI.tempDB
    local box=raid:Plan(db.Raid,raid:SampleGroups(40),db.Raid.compact,true,false)
    local pos=DFUI_FRAMEPOS.DFUIRaidFrame
    assert(db.Raid.compact and not box.power and table.getn(box.cells)==40)
    if pos.point=="TOPLEFT" then
        assert(box.height-pos.oy<plan.chat.y)
        if key=="expedition" then
            local left=plan.width/2+DFUI_FRAMEPOS.PlayerFrame.ox-116*db.Player.frameScale
            assert(pos.ox+box.width<left)
        end
    else assert(pos.oy+box.height<plan.height) end
end
db.Raid.compact=false
local held=copy(DFUI:ProfileSnapshot())
local current=K:Environment().profile
local lib={meta={partyGrid={height=46,compact=true,headers=false,smartCenter=true},partyPetLane=true}}
DFUI:SetProfileLayout(current,lib)
local keep=assert(K:LayoutPlan("classic",{raid=true}))
assert(not keep.library and equal(keep.after.profile.Raid,held.Raid))
local plan=assert(K:LayoutPlan("classic"))
assert(plan.library and plan.library.meta.partyGrid.compact and plan.library.meta.partyGrid.smartCenter)
assert(not plan.library.meta.partyGrid.headers and equal(DFUI:ProfileLayout(current),lib))
DFUI:SetProfileLayout(current,nil)
K.freshBar=true
local plain=assert(K:LayoutPlan("compact"))
assert(plain.plainBar and plain.after.profile.Bars.showGryphoon)
DFUI:SetTempDBNoCallback("Bars","showGryphoon",true)
assert(not K:LayoutPlan("compact").plainBar and not K:ApplyLayout(plain))

db.Mini.enabled=false db.Player.enabled=false db.Target.frameHide=true db.Cast.enabled=false db.Raid.enabled=false
db.Bars.enabled=false db.Chat.enabled=false
local off=assert(K:LayoutPlan("classic"))
assert(not off.changed and not next(off.groups))
-- A first compact layout suppresses decoration without changing the preference.
-- The controls and preview must show the effective value before the first click.
db=DFUI.tempDB
db.Bars.enabled=true db.Bars.showGryphoon=true
K.freshBar=true
local hidden=assert(K:LayoutPlan("compact"))
assert(hidden.plainBar and K:ApplyLayout(hidden))
base:OpenConfig()
local art=S.entries["Bars.showGryphoon"]
W:Locate(art)
local check=W.rows[art.id].input
assert(DFUI.tempDB.Bars.showGryphoon and not S:Values(art) and not check:GetChecked())
assert(S:RequiredSetting(S.entries["Bars.gryphoonScale"])==art)
assert(string.find(W.rows[art.id].hint:GetText(),DFUI.L("紧凑布局已隐藏装饰"),1,true))
check:SetChecked(true) click(check) fire(W.body,"OnUpdate")
assert(check:GetChecked() and S:Values(art) and not K:State().plainBar)
assert(not S:RequiredSetting(S.entries["Bars.gryphoonScale"]))
assert(not K:LayoutPlan("compact").plainBar)
W:Undo()
assert(K:State().plainBar and K:State().autoBar and DFUI.tempDB.Bars.showGryphoon and not S:Values(art))
log("PASS layout cards, projection, six exclusions, stale state, combat, chat rollback and profile invariants",GetLocale())
