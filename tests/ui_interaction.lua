-- Run from the addon root with Lua 5.0.3. All profiles and game calls are simulated.
local log=print
local function source(file, first, last)
    local handle=assert(io.open(file,"r"))
    local text=handle:read("*a")
    handle:close()
    local start=assert(string.find(text,first,1,true),first)
    local stop=assert(string.find(text,last,start+1,true),last)
    return string.sub(text,start,stop-1)
end
-- Reuse the TOC loader and client API stubs, without running unrelated scenarios.
assert(loadstring(source("tests/native.lua","local log=print","local N=DFUI.Tweaks")))()
local frames,create,newWidget={},{},CreateFrame
function create(kind,name,parent)
    local f=newWidget(kind,name)
    f.kind,f.parent=kind,parent
    function f:GetParent() return self.parent end
    table.insert(frames,f)
    function f:SetID(id) self.id=id end
    function f:GetID() return self.id end
    function f:Show() self.hidden=false end
    function f:Hide()
        if self.hidden then return end
        self.hidden=true
        local hide=self:GetScript("OnHide")
        if hide then
            local previous=this
            this=self
            hide()
            this=previous
        end
    end
    function f:IsShown() return not self.hidden end
    -- IsShown is local to a widget. IsVisible also requires all ancestors.
    function f:IsVisible()
        if not self:IsShown() then return false end
        if self.parent and self.parent.IsVisible then return self.parent:IsVisible() end
        return true
    end
    function f:Enable() self.disabled=false end
    function f:Disable() self.disabled=true end
    function f:SetWidth(w) self.width=w end
    function f:GetWidth() return self.width or 0 end
    function f:SetHeight(h) self.height=h end
    function f:GetHeight() return self.height or 0 end
    function f:GetFrameLevel() return 1 end
    function f:SetScale(s) self.scale=s end
    function f:GetScale() return self.scale or 1 end
    f.GetEffectiveScale=f.GetScale
    function f:CreateFontString(name,_,template)
        local fs=CreateFrame("FontString",name,self)
        fs._needsFont=template==nil or template==""
        return fs
    end
    function f:SetFont(p,s,fl) if p~=nil and s~=nil then self._needsFont=false end; self.fontPath,self.fontSize,self.fontFlags=p,s,fl end
    function f:SetFontObject(o) if o~=nil then self._needsFont=false end end
    function f:GetFont() return self.fontPath,self.fontSize,self.fontFlags end
    function f:SetText(s)
        if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
        self.content=s
    end
    f.Insert=function(self,s) self.content=s end
    function f:GetText() return self.content or "" end
    function f:SetValue(v) self.value=v end
    function f:GetValue() return self.value end
    function f:GetStringWidth() return 70 end
    function f:SetPoint(a,b,c,x,y) self.anchorPoint,self.anchorTarget,self.relativePoint,self.x,self.y=a,b,c,x,y end
    return f
end
CreateFrame=create
UIParent=CreateFrame()
local function run(name)
    local fn=DFUI.modules[name].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
local function call(f,script,value)
    this,arg1=f,value
    f:GetScript(script)()
end
local function click(label,name)
    for i=table.getn(frames),1,-1 do
        local f=frames[i]
        if f.text and (f.text.dfFullCaption or f.text.content)==DFUI.L(label) and f.profName==name then
            assert(not f.disabled)
            call(f,"OnClick")
            return
        end
    end
    error("unknown button "..label)
end

DFUI:InitTempDB()
DFUI.gui.Base={scrollChildren={[3]=CreateFrame(),[6]=CreateFrame()}}
DFUI.gui.Base.scrollChildren[3]:SetWidth(800)
DFUI.gui.Base.scrollChildren[6]:SetWidth(800)
local popup,reloads=nil,0
function StaticPopup_Show(key,body)
    assert(StaticPopupDialogs[key].hideOnEscape)
    popup={body=body,accept=StaticPopupDialogs[key].OnAccept}
end
function ReloadUI() reloads=reloads+1 end
do
    assert(DFUI:CreateProfile("Alt"))
    DFUI_PROFILES.Alt.Loot.scale=1.4
    DFUI.tempDB.Loot.scale=1.2
    DFUI_FRAMEPOS.PlayerFrame={point="CENTER",ox=42,oy=30}
    DFUI_TweaksMigration.Default.backup={sentinel=1}
    DFUI:SaveTempDB()
    run("Gui-prof")
    -- A dialog attached to UIParent must not outlive the profile tab.
    click("导入配置")
    local share=assert(DFUI_ShareDialog)
    share.editBox:SetText(DFUI:SerializeProfile("Default"))
    call(share.importBtn,"OnClick")
    assert(share.preview,"import preview missing")
    call(DFUI.gui.Base.scrollChildren[3],"OnHide")
    assert(share.hidden and not share.preview,"stale import dialog after tab switch")
    click("导出配置")
    assert(not share.hidden and share.importBtn.hidden)
    call(share.editBox,"OnEscapePressed")
    assert(share.hidden,"export Escape did not close")
    -- The same confirmation can be cancelled, become stale or fail after replacing tables.
    click("覆盖当前档","Alt")
    StaticPopupDialogs.DFUI_PROFILE_ACTION.OnCancel()
    popup.accept()
    assert(reloads==0 and not DFUI_CUR_PROFILE.__profileBackup)
    click("覆盖当前档","Alt")
    DFUI_PROFILES.Alt.Loot.scale=1.3
    popup.accept()
    assert(reloads==0 and DFUI.tempDB.Loot.scale==1.2)
    DFUI_PROFILES.Alt.Loot.scale=1.4
    click("覆盖当前档","Alt")
    local save,db,layout,old=DFUI.SaveTempDB,DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PROFILES.Default
    DFUI.SaveTempDB=function(self) save(self) return false end
    popup.accept()
    DFUI.SaveTempDB=save
    assert(reloads==0 and DFUI.tempDB==db and DFUI_FRAMEPOS==layout)
    assert(DFUI_PROFILES.Default==old and not DFUI_CUR_PROFILE.__profileBackup)
    assert(DFUI_TweaksMigration.Default.backup.sentinel==1)
    click("覆盖当前档","Alt")
    assert(strfind(popup.body,"Alt") and strfind(popup.body,"Default"))
    assert(reloads==0 and not DFUI_CUR_PROFILE.__profileBackup)
    assert(DFUI.tempDB.Loot.scale==1.2 and DFUI_FRAMEPOS.PlayerFrame.ox==42)
    popup.accept()
    popup.accept() -- callbacks delivered twice must not commit twice
    assert(reloads==1 and DFUI.tempDB.Loot.scale==1.4)
    assert(DFUI_TweaksMigration.Default.backup.sentinel==1)
    assert(DFUI_CUR_PROFILE.__profileBackup.data._FramePos.PlayerFrame.ox==42)
    run("Gui-prof")
    click("撤销上次档案操作")
    popup.accept()
    assert(DFUI.tempDB.Loot.scale==1.2 and DFUI_FRAMEPOS.PlayerFrame.ox==42)
    assert(not DFUI_CUR_PROFILE.__profileBackup)
    click("删除","Alt")
    assert(DFUI_PROFILES.Alt and reloads==2)
    popup.accept()
    assert(not DFUI_PROFILES.Alt)
    run("Gui-prof")
    click("撤销上次档案操作")
    popup.accept()
    assert(DFUI_PROFILES.Alt.Loot.scale==1.4)
    click("重置为默认")
    assert(DFUI.tempDB.Loot.scale==1.2)
    popup.accept()
    assert(DFUI.tempDB.Loot.scale==1 and DFUI_CUR_PROFILE.__profileBackup.data.Loot.scale==1.2)
    assert(not DFUI:CreateProfile("一二三四五六七八九十甲"))
    assert(not DFUI:CreateProfile("bad|text"))
    click("新建档案")
    local box
    for _,f in ipairs(frames) do if f.kind=="EditBox" then box=f end end
    assert(box and not box.clickCatcher and not box:GetScript("OnChar"))
    box:SetText("治疗2")
    call(box,"OnEscapePressed")
    assert(box.hidden and not DFUI_PROFILES["治疗2"])
    click("新建档案")
    box:SetText("治疗2")
    call(box,"OnEnterPressed")
    assert(DFUI_PROFILES["治疗2"] and DFUI_CUR_PROFILE.player=="治疗2")
    assert(DFUI_CUR_PROFILE.__profileBackup.name=="Default")
    local function relog()
        DFUI:SaveTempDB()
        DFUI.tempDB,DFUI_FRAMEPOS={},{}
        DFUI:InitTempDB()
        run("Gui-prof")
    end
    DFUI.tempDB.Loot.autopickup_bop=true
    DFUI_CUR_PROFILE.__importBackup={name="治疗2",data={marker=1}}
    relog()
    assert(DFUI.tempDB.Loot.autopickup_bop and DFUI_CUR_PROFILE.__profileBackup.name=="Default")
    click("删除","治疗2")
    popup.accept()
    relog()
    assert(DFUI_CUR_PROFILE.player=="Default" and not DFUI_PROFILES["治疗2"])
    assert(DFUI_CUR_PROFILE.__profileBackup.name=="治疗2" and not DFUI_CUR_PROFILE.__importBackup)
    click("撤销上次档案操作")
    popup.accept()
    relog()
    assert(DFUI_PROFILES["治疗2"].Loot.autopickup_bop and not DFUI.tempDB.Loot.autopickup_bop)
    assert(DFUI_CUR_PROFILE.__importBackup.data.marker==1)
    log("PASS: profile confirmation, backups, restore, delete, reset, Chinese input and Escape")
end

local shift,ctrl=false,false
function IsShiftKeyDown() return shift end
function IsControlKeyDown() return ctrl end
local dll
function SetAutoloot(v) dll=v end
SUPERWOW_VERSION=1
run("Gui-superwow")
local sw=DFUI.gui.SuperWoW
sw:BuildPanel()
local panel=DFUI.gui.Base.scrollChildren[6]
local bottom=0
for _,f in ipairs(frames) do
    if f.parent==panel and f.kind=="Frame" and f.y then bottom=math.max(bottom,f.height-f.y) end
end
assert(bottom>800 and panel.height>=bottom and panel.height<=bottom+40)
DFUI.tempDB.SuperWoW.shiftloot=true
sw:ApplyAutoloot()
assert(dll==1)
shift=true
call(sw.lootFrame,"OnUpdate")
assert(dll==0 and not DFUI:ShouldAutoLoot(false,1))
do
    local n,taken,preview,bound,party=9,0,0,0,0
    ChatFrameEditBox=CreateFrame()
    LootFrame=CreateFrame()
    function LootSlot() taken=taken+1 end
    function ConfirmLootSlot() bound=bound+1 end
    function GetNumPartyMembers() return party end
    function GetNumRaidMembers() return 0 end
    function DressUpItemLink() preview=preview+1 end
    function GetNumLootItems() return n end
    local quality=3
    function GetLootSlotInfo(i) return "texture","test"..i,1,i==2 and quality or 1 end
    function GetLootSlotLink(i) return "item:"..i end
    function GetCursorPosition() return 1020,5 end
    StaticPopup_Hide,IsFishingLoot,LootSlotIsCoin,GetItemInfo=noop,noop,noop,noop
    ITEM_QUALITY_COLORS={[1]={r=1,g=1,b=1},[3]={r=0,g=.44,b=1}}
    DFUI.CreatePaperDollFrame=function(name,parent) return CreateFrame("Frame",name,parent) end
    local closeReceipt
    DFUI.CreateRedButton=function(p,kind,fn) closeReceipt=fn return CreateFrame("Button",nil,p) end
    DFUI.tempDB.Loot.scale=1.5
    DFUI.tempDB.Loot.autoloot=true
    local newFrame=CreateFrame
    -- The native.lua stub otherwise returns nil for both SetTexture and
    -- GetTexture. The missing-file path has its own texture_fallback tests.
    local ready=DFUI.HUDTextureReady
    function DFUI.HUDTextureReady(path)
        if string.find(path,"\\edges\\loot-card.tga",1,true) then return true end
        return ready(path)
    end
    function CreateFrame(kind,name,parent)
        local f=newFrame(kind,name,parent)
        function f:SetAlpha(value) self.opacity=value end
        function f:CreateTexture(_,layer)
            local t=newFrame("Texture",nil,self)
            t.layer=layer
            function t:SetTexture(path) self.path=path return true end
            function t:SetVertexColor(...) self.rgb=arg end
            function t:SetTexCoord(...) self.uv=arg end
            function t:SetAlpha(value) self.opacity=value end
            return t
        end
        return f
    end
    run("Loot")
    event="PLAYER_ENTERING_WORLD"
    call(frames[table.getn(frames)],"OnEvent")
    local loot=DFUI.lootFrame
    function loot.title:SetTextColor(...) self.color=arg end
    local function fire(e,id) event=e call(loot,"OnEvent",id) end
    do
        local info,oldN,animation=GetLootSlotInfo,n,DFUI.tempDB.Loot.no_animation
        local valid,reads=false,0
        n=3
        DFUI.tempDB.Loot.no_animation=true
        function GetLootSlotInfo(i)
            reads=reads+1
            if i==2 and not valid then return nil end
            return info(i)
        end
        fire("LOOT_OPENED",1)
        local b=DFUILootSlot2
        assert(not b:IsShown() and DFUILootSlot3:GetID()==3)
        valid=true
        call(loot,"OnUpdate",.25)
        assert(b:IsShown() and b:GetID()==2 and reads==4 and not loot:GetScript("OnUpdate"))
        DFUI:SetTempDB("Loot","quality_border",false)
        DFUI:SetTempDB("Loot","quality_glow",false)
        assert(b.bg.rgb[1]==1 and string.find(b.iconBorder.path,"slot_neutral.tga",1,true))
        DFUI:SetTempDB("Loot","quality_border",true)
        DFUI:SetTempDB("Loot","quality_glow",true)
        DFUI:SetTempDB("Loot","glow_threshold",4)
        assert(b.bg.rgb[1]==1 and string.find(b.iconBorder.path,"slot_blue.tga",1,true))
        DFUI:SetTempDB("Loot","glow_threshold",2)
        assert(b.bg.rgb[1]==0 and b.bg.rgb[2]==.44 and reads==4 and taken==0)
        valid=false
        fire("LOOT_OPENED",1)
        fire("LOOT_SLOT_CLEARED",2)
        valid=true
        if loot:GetScript("OnUpdate") then call(loot,"OnUpdate",.25) end
        assert(not b:IsShown() and reads==7)
        valid=false
        fire("LOOT_OPENED",1)
        for i=1,25 do if loot:GetScript("OnUpdate") then call(loot,"OnUpdate",.25) end end
        assert(reads==30 and not loot:GetScript("OnUpdate"))
        fire("LOOT_OPENED",1)
        fire("LOOT_CLOSED")
        assert(not loot:GetScript("OnUpdate") and taken==0)
        GetLootSlotInfo,n,DFUI.tempDB.Loot.no_animation=info,oldN,animation
        log("PASS: slot identity, delayed quality, live border/glow, cleared slot, bounded retry and close")
    end
    fire("LOOT_OPENED",1)
    assert(loot.title.color[1]==0 and loot.title.color[2]==.44 and loot.title.color[3]==1)
    assert(taken==0 and loot.height*1.5<=768 and loot.y>=loot.height)
    CreateFrame=newFrame
    DFUI.HUDTextureReady=ready
    assert(DFUILootSlot1:IsShown() and DFUILootSlot9.hidden)
    local second=DFUILootSlot2
    assert(second.iconFrame.width==36 and second.icon.uv[1]==4/64 and second.icon.uv[2]==60/64)
    assert(second.iconBorder.parent==second.iconFrame and second.iconBorder.layer=="OVERLAY")
    assert(second.iconBorder.width==40 and second.iconBorder.height==40 and string.find(second.iconBorder.path,"slot_blue.tga",1,true))
    assert(second.iconBorder.x==.5 and second.iconBorder.y==-.5)
    assert(second.iconBorder.uv[1]==12/64 and second.iconBorder.uv[2]==52/64)
    assert(second.bg.rgb[1]==0 and second.bg.rgb[2]==.44 and second.bg.rgb[3]==1)
    assert(DFUILootSlot1.bg.rgb[1]==1 and DFUILootSlot1.bg.rgb[2]==1 and DFUILootSlot1.bg.rgb[3]==1)
    for i,t in ipairs({second.bg,second.stroke,second.hover}) do
        assert(string.find(t.path,"loot-card.tga",1,true) and t.uv[1]==1/512 and t.uv[2]==299/512)
        assert(t.uv[3]==(1+(i-1)*78)/256 and t.uv[4]==(77+(i-1)*78)/256)
    end
    assert(second.hover.opacity==.7 and not second.iconGloss)
    call(DFUILootSlot1,"OnClick")
    assert(taken==0 and ChatFrameEditBox.content=="item:1")
    ChatFrameEditBox:Hide()
    call(DFUILootSlot1,"OnClick","LeftButton")
    assert(taken==0,"Shift without chat fell through to loot")
    ChatFrameEditBox:Show()
    shift,ctrl=false,true
    call(DFUILootSlot1,"OnClick")
    assert(taken==0 and preview==1)
    local link=GetLootSlotLink
    GetLootSlotLink=function() return nil end
    call(DFUILootSlot1,"OnClick","LeftButton")
    ctrl=false
    shift=true
    call(DFUILootSlot1,"OnClick","LeftButton")
    shift=false
    GetLootSlotLink=link
    IsAltKeyDown=function() return true end
    DFUI.tempDB.Assist.masterOn=true
    DFUI.tempDB.Assist.linkItemEnUS=true
    local en,inserted=DFUI.Assist.InsertEnUS,0
    DFUI.Assist.InsertEnUS=function(value,keep) assert(value=="item:1" and keep) inserted=inserted+1 end
    call(DFUILootSlot1,"OnClick","LeftButton")
    DFUI.Assist.InsertEnUS=en
    IsAltKeyDown=noop
    assert(taken==0 and preview==1 and inserted==1)
    call(DFUILootSlot1,"OnClick")
    assert(taken==1)
    call(DFUILootSlot1,"OnMouseWheel",-20)
    assert(DFUILootSlot9:IsShown() and DFUILootSlot1.hidden)
    fire("LOOT_SLOT_CLEARED",1)
    call(loot,"OnMouseWheel",20)
    assert(DFUILootSlot1.hidden and DFUILootSlot2:IsShown())
    call(loot,"OnMouseWheel",-20)
    assert(DFUILootSlot9:IsShown() and DFUILootSlot9:GetID()==9)
    fire("LOOT_BIND_CONFIRM",2)
    assert(bound==0)
    DFUI.tempDB.Loot.autopickup_bop=true
    fire("LOOT_BIND_CONFIRM",2)
    party=1
    fire("LOOT_BIND_CONFIRM",2)
    assert(bound==1)
    call(sw.lootFrame,"OnUpdate")
    assert(dll==1)
    n=0 fire("LOOT_OPENED")
    assert(taken==1)
    assert(loot.hidden and DFUILootSlot9.hidden,"previous loot still visible on empty open")
    assert(not DFUILootSlot9.present and not DFUI.lootSelectedSlot,"stale loot identity")
    assert(loot.scrollbar.hidden and not LootFrame.selectedSlot and LootFrame.numLootItems==0)
    party=0
    fire("LOOT_BIND_CONFIRM",2)
    call(DFUILootSlot9,"OnClick")
    assert(bound==1 and taken==1,"closed loot still actionable")
    quality=1
    n=2 fire("LOOT_OPENED")
    assert(loot.title.color[1]==1 and loot.title.color[2]==.82 and loot.title.color[3]==0)
    assert(taken==3)
    assert(second.bg.rgb[1]==1 and second.bg.rgb[2]==1 and second.bg.rgb[3]==1 and second.iconBorder.opacity==.65)
    assert(string.find(second.iconBorder.path,"slot_neutral.tga",1,true))
    -- Auto-loot can stall on a full bag or a bind confirmation. A slot already
    -- cleared by the server may still be on the receipt but must not be lootable.
    fire("LOOT_SLOT_CLEARED",1)
    assert(DFUILootSlot2:IsShown())
    call(DFUILootSlot1,"OnClick","LeftButton")
    assert(taken==3,"cleared auto-loot slot accepted another pickup")
    fire("LOOT_BIND_CONFIRM",1)
    assert(bound==1)
    fire("LOOT_CLOSED")
    assert(loot:GetScript("OnUpdate"))
    closeReceipt()
    assert(loot.hidden and not loot:GetScript("OnUpdate"))
    shift=true
    n=1
    fire("LOOT_OPENED")
    assert(DFUILootSlot1:IsShown() and not DFUILootSlot1.disabled and DFUILootSlot2.hidden)
    call(DFUILootSlot1,"OnClick","RightButton")
    assert(taken==3)
    local dllFunc=SetAutoloot
    SetAutoloot=nil
    DFUI.tempDB.Loot.autoloot=false
    shift=false
    assert(not DFUI:ShouldAutoLoot(false,0))
    assert(DFUI:ShouldAutoLoot(false,1))
    SetAutoloot=dllFunc
    log("PASS: SuperWoW sizing, Shift policy, loot modifiers, bind opt-in, overflow, cleared slots")
    do
        local original,now=GetTime,100
        function GetTime() return now end
        local function tick(dt)
            now=now+dt
            if loot:GetScript("OnUpdate") then call(loot,"OnUpdate",dt) end
        end
        local function alpha(value)
            assert(math.abs(loot.opacity-value)<.0001,loot.opacity.." expected "..value)
        end
        local db=DFUI.tempDB.Loot
        assert(db.hold_time==.5 and db.fade_time==.3 and db.extend_quality and not db.no_animation)
        ITEM_QUALITY_COLORS[2]={r=0,g=1,b=0}
        ITEM_QUALITY_COLORS[4]={r=.7,g=0,b=1}
        fire("LOOT_CLOSED")
        assert(not loot:IsShown() and not loot:GetScript("OnUpdate"))
        n=2
        for _,pair in ipairs({{1,.5},{2,.8},{3,1.5},{4,1.5}}) do
            quality=pair[1]
            fire("LOOT_OPENED")
            alpha(0)
            fire("LOOT_SLOT_CLEARED",1)
            fire("LOOT_SLOT_CLEARED",2)
            fire("LOOT_CLOSED")
            tick(.05); alpha(.75)
            tick(pair[2]-.06); alpha(1)
            assert(loot:IsShown() and second.opacity==.85)
            local firstX,secondX=DFUILootSlot1.x,second.x
            tick(.16); alpha(.25)
            assert(DFUILootSlot1.x>firstX and second.x>secondX and DFUILootSlot1.x>second.x,
                "cleared auto-loot receipts must slide in row order")
            assert(second.opacity==.85)
            tick(.16)
            assert(not loot:IsShown() and not loot:GetScript("OnUpdate"))
            alpha(1)
        end

        -- The incomplete session has no close timer, even with high quality loot.
        fire("LOOT_OPENED")
        fire("LOOT_SLOT_CLEARED",1)
        tick(20)
        assert(loot:IsShown() and not loot:GetScript("OnUpdate"))
        assert(DFUILootSlot1.opacity==.85 and second.opacity==1 and not second.disabled)
        assert(DFUILootSlot1.disabled)
        fire("LOOT_BIND_CONFIRM",2)
        assert(bound==2 and loot:IsShown())
        fire("LOOT_CLOSED")
        tick(1.65); alpha(.25)
        quality=1
        fire("LOOT_OPENED")
        alpha(1)
        assert(not loot:GetScript("OnUpdate") and not DFUILootSlot1.disabled and DFUILootSlot1.opacity==1)
        tick(5)
        assert(loot:IsShown())
        fire("LOOT_CLOSED")
        tick(.81)
        assert(not loot:IsShown())

        db.hold_time,db.fade_time,db.extend_quality=.2,.6,false
        quality=4
        fire("LOOT_OPENED")
        fire("LOOT_CLOSED")
        tick(.5); alpha(.25)
        tick(.31)
        assert(not loot:IsShown())
        db.no_animation=true
        fire("LOOT_OPENED")
        assert(not loot:GetScript("OnUpdate"))
        alpha(1)
        fire("LOOT_CLOSED")
        tick(.19); alpha(1)
        tick(.02)
        assert(not loot:IsShown())
        db.hold_time=0
        fire("LOOT_OPENED")
        fire("LOOT_CLOSED")
        assert(not loot:IsShown() and not loot:GetScript("OnUpdate"))
        db.no_animation,db.fade_time=false,0
        fire("LOOT_OPENED")
        fire("LOOT_CLOSED")
        assert(not loot:IsShown() and not loot:GetScript("OnUpdate"))
        db.hold_time,db.fade_time,db.extend_quality=.5,.3,true
        fire("LOOT_OPENED")
        fire("LOOT_CLOSED")
        tick(.2)
        loot:Hide()
        assert(not loot:GetScript("OnUpdate"))
        shift=true
        fire("LOOT_OPENED")
        tick(.05)
        fire("LOOT_CLOSED")
        assert(not loot:IsShown() and not loot:GetScript("OnUpdate"))
        GetTime,shift=original,false
        log("PASS: loot fade-in, 85% cleared slots, quality holds, ease-out, stalled and replaced sessions, timers and manual close")
    end
end

do
    local original,nativeCast,cast,pickup,mouseover=0,0,0,0,nil
    MacroFrame_LoadUI=noop
    SpellBookFrame={bookType="spell"}
    function SpellBook_GetSpellID() return 4 end
    function GetSpellName() return "Fire","Rank 1",99 end
    function SpellButton_OnClick() nativeCast=nativeCast+1 end
    function SetItemRef(link) original=link end
    function CombatText_AddMessage(m) return m end
    function SetMouseoverUnit(u) mouseover=u end
    UnitFrame_OnEnter,UnitFrame_OnLeave=noop,noop
    local before={SetItemRef,SpellButton_OnClick,UnitFrame_OnEnter,UnitFrame_OnLeave,CombatText_AddMessage}
    sw:InstallHooks()
    for i,fn in ipairs({SetItemRef,SpellButton_OnClick,UnitFrame_OnEnter,UnitFrame_OnLeave,CombatText_AddMessage}) do
        assert(fn~=before[i])
    end
    do
        -- 战斗文字中的姓名使用设置中的职业颜色。
        local name,class,colors,on=UnitName,UnitClass,DFUI.classColors,DFUI.tempDB.SuperWoW.guidCombatText
        local same=UnitIsUnit
        UnitName=function() return "Alice" end
        UnitClass=function() return "Mage","MAGE" end
        UnitIsUnit=function() return false end
        DFUI.classColors={MAGE={r=1,g=0,b=0}}
        DFUI.tempDB.SuperWoW.guidCombatText=true
        local text=CombatText_AddMessage("+20 [0x0000000000000001]")
        assert(text=="+20 [|cffff0000Alice|r]",text)
        UnitName,UnitClass,UnitIsUnit,DFUI.classColors=name,class,same,colors
        DFUI.tempDB.SuperWoW.guidCombatText=on
    end
    SetItemRef("spell:99")
    assert(original=="enchant:99")
    this=CreateFrame() this.unit="target"
    UnitFrame_OnEnter() assert(mouseover=="target")
    UnitFrame_OnLeave() assert(not mouseover)
    shift=true
    SpellButton_OnClick()
    assert(nativeCast==0 and strfind(ChatFrameEditBox.content,"enchant:99"))
    local resolve=SpellBook_GetSpellID
    SpellBook_GetSpellID=function() return nil end
    SpellButton_OnClick()
    assert(nativeCast==0,"missing book index fell through to native cast")
    SpellBook_GetSpellID=nil
    SpellButton_OnClick()
    assert(nativeCast==0,"missing lookup helper must not invoke a spell")
    SpellBook_GetSpellID=resolve
    SpellButton_OnClick(true)
    assert(nativeCast==1)
    local env=setmetatable({iconBtn=CreateFrame(),spellbook={},container={spellIndex=4,bookType="spell",LeaveSpell=noop,IsCurrentEntry=function() return true end},
        CastSpell=function() cast=cast+1 end,PickupSpell=function() pickup=pickup+1 end,
        ClearNewSpellMark=noop},{__index=_G})
    local fn=assert(loadstring(source("modules/panels/spellbook.lua",'iconBtn:SetScript("OnClick"','iconBtn:SetScript("OnEnter"')))
    setfenv(fn,env) fn()
    ChatFrameEditBox:SetText("")
    call(env.iconBtn,"OnClick")
    assert(cast==0 and strfind(ChatFrameEditBox.content,"enchant:99"))
    local originalName=GetSpellName
    GetSpellName=function() return "Fire","Rank 1",nil end
    call(env.iconBtn,"OnClick")
    assert(cast==0 and ChatFrameEditBox.content=="Fire")
    GetSpellName=noop
    call(env.iconBtn,"OnClick")
    assert(cast==0)
    GetSpellName=originalName
    DFUI.tempDB.SuperWoW.spellLink=false
    call(env.iconBtn,"OnClick")
    assert(cast==0 and ChatFrameEditBox.content=="Fire")
    DFUI.tempDB.SuperWoW.spellLink=true
    MacroFrameText=CreateFrame()
    call(env.iconBtn,"OnClick")
    assert(cast==0 and MacroFrameText.content=="Fire(Rank 1)")
    shift=false
    env.IsControlKeyDown=function() return true end
    call(env.iconBtn,"OnClick","LeftButton")
    env.IsControlKeyDown=noop
    env.IsAltKeyDown=function() return true end
    call(env.iconBtn,"OnClick","LeftButton")
    env.IsAltKeyDown=noop
    assert(cast==0 and pickup==0)
    call(env.iconBtn,"OnClick")
    call(env.iconBtn,"OnDragStart")
    assert(cast==1 and pickup==1)
    log("PASS: global hooks, custom and native spell links, macro, cast and drag")
end

do
    -- Confirm the actual social-panel registration preserves the four native popup actions.
    local env = {DFUI=DFUI}
    local originals = {}
    for _,name in ipairs({"GuildControlPopupFrameCancelButton", "GuildControlPopupAcceptButton",
                           "GuildInfoSaveButton", "GuildInfoCancelButton"}) do
        local b=CreateFrame("Button",name,UIParent)
        b:SetWidth(78) b:SetHeight(22) b:SetText("取消")
        b.label=b:CreateFontString()
        function b:GetFontString() return self.label end
        function b:IsEnabled() return self.disabled and 0 or 1 end
        function b:GetButtonState() return "NORMAL" end
        originals[name]=function() end
        b:SetScript("OnClick",originals[name])
        env[name]=b
    end
    local apply=assert(loadstring(source("modules/panels/social.lua","DFUI.SkinActionButtons(\n        FriendsFrameIgnorePlayerButton","CenterFrame(FriendsFrame)")))
    setfenv(apply,env)
    apply()
    for name,fn in pairs(originals) do
        local b=env[name]
        assert(b._dfActionSkin and b:GetScript("OnClick")==fn, name)
        b:Disable()
        call(b,"OnUpdate")
        assert(b.disabled)
    end
    log("PASS: guild control and information dialogs use the shared skin and keep native actions")
end

do
    -- Exercise the recipe filter, quantity control and submit handlers with real action buttons.
    local available=10
    local panel={currentMode="tradeskill",activeProfName="Cooking",DIFFICULTY_COLORS={},
        ART=DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\recipe\\",
        warmDone={},warmQueue={},IsFavorite=noop,GetTradeSkillIcon=noop,
        GetTradeSkillNumReagents=function() return 0 end,
        GetNumTradeSkills=function() return 2 end,
        GetTradeSkillInfo=function(i) return i==1 and "Fish" or "Pie","easy",available end}
    setmetatable(panel,{__index=_G})
    for k in string.gfind("inputBox searchBox detailFrame trainingPointsText collapseAllText matsCheckbox searchPlaceholder","%w+") do
        panel[k]=CreateFrame()
    end
    panel.searchBox.clearButton=CreateFrame("Button",nil,panel.searchBox)
    panel.detailFrame.info=DFUI.tools.HelpButton(panel.detailFrame)
    panel.MAX_RECIPE_BUTTONS=20
    local made,stops,now=nil,0,100
    panel.DoTradeSkill=function(i,count) made=count end
    panel.SpellStopCasting=function() stops=stops+1 end
    panel.GetTime=function() return now end
    local file="modules/panels/tradeskill.lua"
    local buttons=source(file,"local createBtn =","local function enableAction")
    buttons=string.gsub(buttons,'DFUI%.L%(("[^"]+")%)','%1')
    for key,width,text,extra in string.gfind(buttons,'local (%w+) = DFUI%.CreateActionButton%(panel%.recipeHost, (%d+), "([^"]+)"([^)]*)%)') do
        -- 面板自带 0.85 缩放，按钮字号按缩放折算
        assert(extra==", nil, nil, LAYOUT.PANEL_SCALE",key)
        panel[key]=DFUI.CreateActionButton(UIParent,tonumber(width),DFUI.L(text),nil,nil,.85)
    end
    assert(panel.cancelBtn and panel.cancelBtn.label.content==DFUI.L("取消"))
    local function checkCancel(enabled)
        assert((not panel.cancelBtn.disabled)==enabled,"native cancel state")
        assert((not panel.cancelBtn.dfDisabled)==enabled,"skinned cancel state")
    end
    local function checkActions(disabled)
        for _,k in ipairs({"createBtn","createAllBtn","incrementBtn","decrementBtn"}) do
            assert(panel[k].disabled==disabled and panel[k].dfDisabled==disabled,k)
        end
    end
    local fn=assert(loadstring(source(file,"function inputBox:ClampCount","local LMODE_HEADER")
        ..source(file,"local function makeTrade(all)","listFrame:EnableMouseWheel")
        .."\nreturn recipes"))
    setfenv(fn,panel)
    local recipes=fn()
    recipes:ClearCast() -- OpenProfession resets cancellation before the first list refresh.
    checkCancel(false)
    panel.UpdateRecipeList=function()
        panel.RebuildRecipeData()
        local name=panel.selectedIndex and panel.GetTradeSkillInfo(panel.selectedIndex)
        panel.inputBox:RefreshRecipe(name,available)
    end
    panel.UpdateRecipeList()
    panel.inputBox:SetText("5")
    panel.UpdateRecipeList()
    assert(panel.inputBox.content=="5")
    panel.searchBox:SetText("Missing")
    call(panel.searchBox,"OnTextChanged")
    assert(not panel.selectedIndex)
    checkActions(true)
    checkCancel(false)
    panel.searchBox:SetText("")
    call(panel.searchBox,"OnTextChanged")
    assert(panel.selectedIndex==1)
    checkActions(false)
    checkCancel(false)
    panel.inputBox:SetText("2")
    call(panel.incrementBtn,"OnClick")
    assert(panel.inputBox.content=="3")
    call(panel.decrementBtn,"OnClick")
    assert(panel.inputBox.content=="2")
    panel.inputBox:SetText("5")
    available=3
    panel.UpdateRecipeList()
    assert(panel.inputBox.content=="3")
    available=2
    call(panel.createBtn,"OnClick")
    assert(made==2)
    made=nil
    call(panel.createAllBtn,"OnClick")
    assert(not made,"repeat submission before SPELLCAST_START")
    checkActions(false)
    checkCancel(false)
    call(panel.cancelBtn,"OnClick")
    assert(stops==0)
    recipes:CastEvent("SPELLCAST_START","Fish")
    checkCancel(true)
    recipes:CastEvent("SPELLCAST_STOP")
    call(panel.createBtn,"OnClick")
    assert(not made,"another cast was submitted between batch items")
    checkActions(false)
    checkCancel(false)
    -- The next item belongs to the submitted batch, even after browsing Pie.
    panel.searchBox:SetText("pie")
    call(panel.searchBox,"OnTextChanged")
    assert(panel.selectedIndex==2 and panel.inputBox.content=="1")
    available=0
    panel.UpdateRecipeList()
    checkActions(true)
    checkCancel(false)
    recipes:CastEvent("SPELLCAST_START","Fish")
    checkActions(true)
    checkCancel(true)
    call(panel.cancelBtn,"OnClick")
    call(panel.cancelBtn,"OnClick")
    checkCancel(false)
    assert(stops==1 and not recipes.cast,"cancel did not consume exactly one active cast")

    -- A stale or unrelated start must never let Cancel stop another spell.
    available=1
    panel.UpdateRecipeList()
    call(panel.createBtn,"OnClick")
    recipes:CastEvent("SPELLCAST_START","Hearthstone")
    checkCancel(false)
    assert(not recipes.cast)
    call(panel.createBtn,"OnClick")
    now=now+4
    recipes:CastEvent("SPELLCAST_START","Pie")
    call(panel.cancelBtn,"OnClick")
    checkCancel(false)
    assert(stops==1 and not recipes.cast)
    for _,ev in ipairs({"SPELLCAST_STOP","SPELLCAST_FAILED","SPELLCAST_INTERRUPTED"}) do
        call(panel.createBtn,"OnClick")
        recipes:CastEvent("SPELLCAST_START","Pie")
        checkCancel(true)
        recipes:CastEvent(ev)
        checkCancel(false)
        assert(not recipes.cast and stops==1,ev)
    end
    log("PASS: craft cancellation follows submitted casts, batch gaps, recipe changes, timeout and terminal events")
    log("PASS: recipe refresh, empty filter, quantity clamping, recipe switch, no materials")
end

-- Simulate each AddMessage wrapping order without loading an external addon.
do
    local chat=DFUI.Tweaks.Chat
    chat.ready=true
    local url="https://example.com/a"
    local filters={urls=function(s) return (string.gsub(s,"(https://example%.com/a)","|Hurl:%1|h[%1]|h")) end}
    local output=function(frame,text) return text end
    event="CHAT_MSG_SAY"
    SCCN_hyperlinker=1
    S_AddMessage=function(frame,text)
        if event and string.find(event,"CHAT_MSG") and SCCN_hyperlinker==1 then
            return (string.gsub(text,"(https://example%.com/a)","|Href:%1|h[%1]|h"))
        end
        return text
    end
    local function render(original,text) return chat:Display(original,1,{},filters,text) end
    local direct=S_AddMessage({},url)
    assert(render(S_AddMessage,url)==direct,"both URL handlers processed the same message")
    assert(render(output,direct)==direct)
    local own=render(output,url)
    assert(string.find(own,"|Hurl:",1,true))
    SCCN_hyperlinker=0
    assert(render(S_AddMessage,url)==own)
    SCCN_hyperlinker=1
    event="PLAYER_LOGIN"
    assert(render(S_AddMessage,url)==own)
    log("PASS: one URL handler in either wrapping order, disabled handler and non-chat event")
end

-- MerchantFrame_Update reuses the same four regions for sale and buyback.
do
    local enabled,marker,stock=true,"known",1
    local assist={L={},register=function(self,t) self.feature=t end,
        IsEnabled=function(_,k) return k=="uiMarkKnown" and enabled end}
    local env=setmetatable({ITEM_SPELL_KNOWN="known",ITEM_BIND_QUEST="quest",MERCHANT_ITEMS_PER_PAGE=10,
        MerchantFrame={page=1,selectedTab=1},MerchantItem1={},MerchantItem1ItemButton=CreateFrame(),
        AuctionFrameBrowse_Update=false,AuctionFrame_LoadUI=false},{__index=_G})
    env._G,env.gsub=env,string.gsub
    env.DFUI={Assist=assist,GetEnv=function() return env end}
    local scanner={SetHyperlink=function(self,link) self.link=link end,
        FindText=function(self,text) if self.link=="item:101:0:0:0" and marker==text then return 1 end end}
    env.DFUI_Libs={libtipscan={GetScanner=function() return scanner end}}
    local colors={}
    for _,part in ipairs({"Texture","NormalTexture","NameFrame","Slot"}) do
        local key=part
        env["SetItemButton"..key.."VertexColor"]=function(_,r,g,b) colors[key]=r..","..g..","..b end
    end
    function env.GetMerchantNumItems() assert(env.MerchantFrame.selectedTab==1) return 11 end
    function env.GetMerchantItemInfo() return "Recipe",nil,1,1,stock,true end
    function env.GetMerchantItemLink(i) return i==1 and "item:101:0:0:0" or "item:202:0:0:0" end
    function env.MerchantFrame_Update()
        for _,part in ipairs({"Texture","NormalTexture","NameFrame","Slot"}) do colors[part]="native" end
    end
    function env.hooksecurefunc(name,fn,append)
        local original=env[name]
        assert(append)
        env[name]=function() original() fn() end
    end
    local scans,browseTint=0
    env.NUM_BROWSE_TO_DISPLAY=1
    env.BrowseScrollFrame=CreateFrame()
    env.BrowseButton1ItemIconTexture=CreateFrame()
    function env.BrowseButton1ItemIconTexture:SetVertexColor(r,g,b) browseTint=g end
    function env.GetNumAuctionItems() return 1 end
    function env.FauxScrollFrame_GetOffset() return 0 end
    function env.GetAuctionItemInfo() return "test","icon",1,3,true end
    function env.GetAuctionItemLink() scans=scans+1 return "item:101:0:0:0" end
    function env.AuctionFrame_LoadUI()
        if not env.AuctionFrameBrowse_Update then
            function env.AuctionFrameBrowse_Update() browseTint="native" end
        end
    end
    function env.MerchantFrame:IsVisible() return true end
    local file=assert(loadfile("modules/assist/markknown.lua"))
    setfenv(file,env)
    file()
    assist.feature:load()
    local function check(tab,page,expected)
        env.MerchantFrame.selectedTab,env.MerchantFrame.page=tab,page
        env.MerchantFrame_Update()
        for part,v in pairs(colors) do assert(v==expected,part.." "..v) end
    end
    for i=1,4 do env.AuctionFrame_LoadUI() end
    assist.feature:refresh()
    assert(scans==1 and browseTint==1 and colors.Texture=="0.1,1,0.1")
    enabled=false
    assist.feature:refresh()
    assert(scans==1 and browseTint=="native" and colors.Texture=="native")
    enabled=true
    log("PASS: one browse hook across four opens, visible tint cleared on toggle")
    check(1,1,"0.1,1,0.1")
    check(2,1,"native")
    check(1,2,"native")
    stock=0
    check(1,1,"0.05,0.5,0.05")
    marker="quest"
    check(1,1,"1,1,0")
    check(2,1,"native")
    enabled=false
    check(1,1,"native")
    log("PASS: vendor known, quest, stock, pagination and untouched buyback colours")
end

-- Isolate the command and right-click hooks from the simulated game globals.
do
    local env=setmetatable({SlashCmdList={}},{__index=_G})
    env._G=env
    local assist={L={}}
    env.DFUI={Assist=assist,GetEnv=function() return env end}
    function assist:register(m) self[m.key]=m end
    local sim,enabled=false,false
    function assist:IsEnabled(k)
        if k=="guildSimMode" then return sim end
        return enabled
    end
    local function loadAssist(name)
        local chunk=assert(loadfile("modules/assist/"..name..".lua"))
        setfenv(chunk,env)
        chunk()
    end
    local sent,shown=0,0
    env.DEFAULT_CHAT_FRAME={AddMessage=function() shown=shown+1 end}
    function env.SendChatMessage(msg,where) assert(where=="GUILD") sent=sent+1 end
    function env.GetZoneText() return "Fixture" end
    function env.GetTime() return 100 end
    function env.IsInGuild() return true end
    function env.UnitExists() return false end
    function env.UnitName() return "Fixture" end
    loadAssist("guildalert")
    local guild=assist.guildCombatAlert
    env.SlashCmdList.DFGB()
    assert(shown==6 and sent==0)
    enabled=true
    guild.events.PLAYER_REGEN_DISABLED()
    guild.events.PLAYER_DEAD()
    env.SlashCmdList.DFGB()
    sim=true
    env.SlashCmdList.DFGB()
    sim=false
    for i=1,20 do guild:onUpdate(1.5) end
    assert(shown==18 and sent==3,"preview must not enter or clear the live queue")
    sim=true
    guild.events.PLAYER_REGEN_DISABLED()
    guild.events.PLAYER_DEAD()
    for i=1,3 do guild:onUpdate(1.5) end
    assert(shown==21 and sent==3)
    log("PASS: guild samples stay local with broadcast disabled, live or simulated")

    local line,click,target,cursor,canCast,casts,picks,index="",nil,false,false,true,0,0,8
    local scan={}
    function scan:SetBagItem(b,s) assert(b==0 and s==4) end
    function scan:FindText(text,exact) assert(exact and text==env.LOCKED) return line==text end
    env.DFUI_Libs={libtipscan={GetScanner=function() return scan end},
        libspell={GetSpellIndex=function(_,name) assert(name==env.spell) return index end}}
    function env.UnitClass() return "Rogue","ROGUE" end
    function env.hooksecurefunc(k,fn,post) assert(post and k=="ContainerFrameItemButton_OnClick") click=fn end
    function env.CursorHasItem() return cursor end
    function env.SpellIsTargeting() return target end
    function env.CastSpell(i) assert(i==index) casts=casts+1 target=canCast end
    function env.PickupContainerItem(b,s) assert(target and b==0 and s==4) picks=picks+1 target=false end
    env.BankFrame=nil
    env.this={GetParent=function() return {GetID=function() return 0 end} end,GetID=function() return 4 end}
    for locale,spell in pairs({zhCN="开锁",zhTW="開鎖",enUS="Pick Lock",deDE="Schloss knacken",
        esES="Ganzúa",frFR="Crochetage",ruRU="Взлом замка",koKR="자물쇠 따기"}) do
        function env.GetLocale() return locale end
        env.spell,env.LOCKED=spell,locale=="zhCN" and "已锁" or "Locked"
        loadAssist("unlock")
        assist.autoUnlock:load()
        casts,picks=0,0
        for _,text in ipairs({"锁甲","未上锁","已锁定","Locked Chest","Not Locked"}) do
            line=text click("RightButton")
        end
        line=env.LOCKED
        click("LeftButton")
        target=true click("RightButton") target=false
        cursor=true click("RightButton") cursor=false
        assert(casts==0 and picks==0)
        canCast=false click("RightButton")
        assert(casts==1 and picks==0)
        index=index+1
        canCast=true click("RightButton")
        assert(casts==2 and picks==1)
    end
    log("PASS: exact lock status, eight spell names, targeting and bag slot guards")
end
