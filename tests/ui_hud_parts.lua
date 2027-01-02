-- Native controls plus live addon module entry points in a disposable profile.
DFUI_TEST_PARTS=true
local E,I,open,find,run,fire,click,frame,frames,screen,checkColumns=dofile("tests/ui_edit_panels.lua")
DFUI_TEST_PARTS=nil
local H=DFUI.hudParts
local function init()
    function UnitExists(u) return u=="pet" or u=="player" or u=="target" or u=="party1" end
    UnitIsConnected=UnitExists
    UnitIsDeadOrGhost=noop
    UnitIsUnit=function(a,b) return a==b end
    UnitBuff=function(u,i) if i<=6 then return "Icons\\Fort"..i end end
    UnitDebuff=function(u,i) if i<=4 then return "Icons\\Corr"..i,1,"Magic" end end
    GetPlayerBuff=function() return -1 end
    GetPlayerBuffTimeLeft=function() return 0 end
    GetPlayerBuffTexture=noop GetWeaponEnchantInfo=noop CooldownFrame_SetTimer=noop
    DFUI_Libs.libtipscan.GetScanner=function()
        return {SetUnitBuff=noop,SetUnitDebuff=noop,SetPlayerBuff=noop,GetLine=noop}
    end
    DFUI.tempDB.Auras.buffBarMode="Buff Bar"
    DFUI.tempDB.Auras.playerBuffs=true DFUI.tempDB.Auras.playerDebuffs=true
    DFUI.tempDB.Auras.partyEnhanced=false
    DFUI.tempDB.Auras.partyBuffs=true
    DFUI.tempDB.Auras.targetBuffs=true
    run("Auras")
    local spatial=frame(nil)
    for _,bar in ipairs({DFUI_BuffBar_Buffs,DFUI_BuffBar_Debuffs,DFUI_BuffBar_Weapons}) do
        for _,method in ipairs({"GetPoint","GetNumPoints","GetRight","GetBottom","GetTop","GetLeft","GetEffectiveScale","IsVisible"}) do
            bar[method]=spatial[method]
        end
    end
    ComboFrame=CreateFrame()
    GetComboPoints=function() return 0 end
    run("ComboPoints")
    DFUIFocusFrame=nil
    DFUI.Focus={}
    UnitPopupButtons={} UnitPopupMenus={PLAYER={"CANCEL"}}
    UnitPopup_HideButtons=noop UnitPopupShown={}
    SetPortraitTexture=noop
    run("Focus")
    DFUIFocusFrame.GetPoint=spatial.GetPoint
    DFUIFocusFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",70,-468)
    DFUIFocusFrame.GetEffectiveScale=spatial.GetEffectiveScale
    DFUIFocusFrame.IsVisible=spatial.IsVisible
    function DFUIFocusFrame:GetTop() return 300 end
    function DFUIFocusFrame:GetRight() return 200 end
    function DFUIFocusFrame:GetBottom() return 220 end
    function DFUIFocusFrame:GetLeft() return 70 end
    DFUI.Assist.modules.uiCombatAlert:load()
    DFUI.Assist.modules.uiTargetArrow:load()
    local login,own=DFUI.Tweaks.Login,DFUI.Tweaks.Own
    DFUI.Tweaks.Login=function(_,fn) fn() end
    DFUI.Tweaks.Own=function() return true end
    run("TargetCast")
    DFUI.Tweaks.Login,DFUI.Tweaks.Own=login,own
    run("Collector")
end
init()
local byId={}
for _,a in ipairs(H.parts) do byId[a.id]=a end
local required={"playerBuffs","playerDebuffs","partyBuffs","partyDebuffs","targetBuffs","targetDebuffs","petBuffs","petDebuffs",
    "FocusDebuffs","BuffBarDebuffs","WeaponEnchants","TargetCast","CombatBanner","DFUI_ComboPoints","TargetArrow","MapCollector"}
for _,id in ipairs(required) do assert(byId[id],id) end
print("PASS registered",table.getn(required))
if DFUI_TEST_HUD_SETTINGS then return E,I,byId,find,fire,click,screen end
local function selectPart(a)
    E:Select(a)
    assert(E.panelOwner==a and a.hit:IsShown() and E.inspector:IsShown(),a.id)
end
do
    local db=DFUI.Plates.active.config
    local layout,enabled=db.plateLayout,DFUI.tempDB.Assist.uiTargetArrow
    DFUI.tempDB.Assist.uiTargetArrow=true
    for _,style in ipairs({"legacyLayout","dragonflight"}) do
        db.plateLayout=style
        local a,p=open("PlateSample")
        local scene=E.platePreview
        local arrow=byId.TargetArrow
        local hit=arrow.hit
        assert(hit and hit:IsShown() and hit.relative==scene.canvas,style)
        local size,x,y=DFUI.Assist.TargetArrowLayout()
        assert(hit.w==size and hit.x==x and hit.y==scene.arrowY+y,style)
        assert(hit.sample:IsShown() and scene.box.label:GetText()==a.name)
        local clock=GetTime
        GetTime=function() return .775 end
        fire(hit,"OnUpdate")
        assert(hit.sample.uv[3]>28/128 and hit.x==x and hit.y==scene.arrowY+y)
        GetTime=clock
        for i=1,scene.nt do assert(scene.textures[i].path~=hit.sample.path,"duplicate arrow") end
        local live=arrow.live
        arrow.live=function() return true end
        click(p.links[1])
        assert(E.panelOwner==arrow and scene.panel:IsShown() and hit.relative==scene.canvas)
        arrow.live=live
        local old=hit.sample.path
        click(find(p,"Assist.targetArrowStyle",false).more)
        assert(hit.sample.path~=old and DFUI.Assist.TargetArrowTexture()==old)
        local icon=p.scene.canvas.dfArrowPreview
        assert(icon and icon.path==hit.sample.path and icon.uv[1]==30/128)
        click(p.back)
        assert(E.panelOwner==a and hit.relative==scene.canvas)
        E:StepPanel(a,{"full.nameplates.notargalpha"},-1)
        assert(scene.mode==3 and not hit:IsShown())
        I:Close()
        assert(not scene.panel:IsShown() and not hit:IsShown())
    end
    db.plateLayout,DFUI.tempDB.Assist.uiTargetArrow=layout,enabled
end
print("PASS nameplate sample and editable target marker in both layouts")
local function field(a,k)
    return find(E.inspector,"HUD."..a.id.."."..k,false)
end
local function drag(a)
    local x,y=0,0
    GetCursorPosition=function() return x,y end
    arg1="LeftButton" fire(a.hit,"OnMouseDown")
    assert(E.drag and E.drag.part==a,a.id)
    x,y=20/E.cursor,-12/E.cursor
    E:Drag()
    arg1="LeftButton" fire(a.hit,"OnMouseUp")
    assert(not E.drag and E.panelOwner==a,a.id)
    assert(a.value.x~=0 or a.value.y~=0,a.id)
end
I:Open("editor")
for _,id in ipairs(required) do
    local a=byId[id]
    selectPart(a)
    drag(a)
    if a.enhanced then assert(E.prefs.panel["Auras.partyEnhanced"]==nil) end
    local z=a.value.scale
    arg1=1 fire(a.hit,"OnMouseWheel")
    assert(a.value.scale>z,id.." wheel")
    if a.enhanced then assert(E.prefs.panel["Auras.partyEnhanced"]==nil) end
    for _,def in ipairs(a.fields or {}) do
        local key="HUD."..a.id.."."..def[1]
        local previous=E:PanelValue(a,key)
        local r=field(a,def[1])
        click(r.more.disabled and r.less or r.more)
        assert(E:PanelValue(a,key)~=previous,key)
        E:Undo()
        assert(E:PanelValue(a,key)==previous,key)
    end
    click(E.inspector.reset)
    assert(not H:Changed(a),id.." reset")
end
I:Close()
print("PASS drag, wheel, fields, undo and reset",table.getn(required))

local function icons(root)
    local buffs,debuffs={},{}
    for _,b in ipairs(frames) do
        if b.parent==root and b.kind=="Button" and b.icon then
            table.insert(b.border and debuffs or buffs,b)
        end
    end
    return buffs,debuffs
end
local buffs,debuffs=icons(DFUI_PlayerAuras)
assert(table.getn(buffs)==16 and table.getn(debuffs)==16)
local function adjust(a,key,n)
    local id="HUD."..a.id.."."..key
    local old=E:PanelValue(a,id)
    E:StepPanel(a,{id},n-old)
    assert(E:PanelValue(a,id)==n,id)
end
local function save()
    click(E.saveButton)
    assert(not I.mode,tostring(DEFAULT_CHAT_FRAME.last))
end
local a=byId.playerBuffs
local b=byId.playerDebuffs
I:Open("editor")
selectPart(a)
assert(buffs[6]:IsShown() and debuffs[4]:IsShown())
local original=buffs[1].w
local slider=field(a,"gap").slider
local old=E:PanelValue(a,"HUD.playerBuffs.gap")
arg1="LeftButton" fire(slider,"OnMouseDown")
slider:SetValue(8) fire(slider,"OnValueChanged")
assert(math.abs(buffs[2].x-buffs[1].x)==original+8 and a.value.gap==8)
arg1="LeftButton" fire(slider,"OnMouseUp")
E:Undo()
assert(E:PanelValue(a,"HUD.playerBuffs.gap")==old)
adjust(a,"per",2) adjust(a,"gap",5) adjust(a,"limit",3)
assert(buffs[3].y==buffs[1].y-original-5 and buffs[3]:IsShown() and not buffs[4]:IsShown())
assert(debuffs[4]:IsShown() and debuffs[1].y==-2*(original+5))
drag(a)
arg1=1 fire(a.hit,"OnMouseWheel")
assert(buffs[1].w==original*1.05 and buffs[1].x==a.value.x)
local savedX=a.value.x
selectPart(b)
local y=debuffs[1].y
drag(b)
assert(debuffs[1].y==math.floor(y-12+.5))
local detached=debuffs[1].y
adjust(b,"limit",2)
assert(debuffs[2]:IsShown() and not debuffs[3]:IsShown())
selectPart(a)
adjust(a,"per",1)
assert(debuffs[1].y==detached)
selectPart(byId.partyBuffs)
adjust(byId.partyBuffs,"per",3)
assert(E.prefs.panel["Auras.partyEnhanced"]==nil and not DFUI.tempDB.Auras.partyEnhanced)
E:Undo()
assert(not E.prefs.panel["Auras.partyEnhanced"])
save()
assert(not a.hit:IsShown())
I:Open("editor")
assert(a.value.x==savedX and a.value.per==1 and a.value.limit==3 and a.value.gap==5)
assert(b.value.limit==2 and b.value.y==detached)
selectPart(a)
adjust(a,"limit",6)
assert(buffs[6]:IsShown())
I:Close()
assert(not buffs[6]:IsShown() and a.value.limit==3)
print("PASS independent live rows, slider, compact counts, detached debuffs, save, reopen, cancel")

do
    local main,p=open("DFUI_MainBar")
    local function pick(item,key,dir)
        E.inspector.offset=0 E:Context()
        local r=find(E.inspector,"HUD."..item.id.."."..key,false)
        click(dir and dir<0 and r.less or r.more)
    end
    -- Module enable stays in Settings. The decoration has its own checkbox.
    local all={["Bars.enabled"]=true,["Bars.movable"]=true,["Bars.showGryphoon"]=assert(E.decor)}
    for _,bar in ipairs({"DFUI_MainBar","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","DFUI_PetBar","DFUI_ShapeshiftBar","DFUI_GryphonContainer"}) do
        local spec=assert(E.panelSpecs[bar],bar)
        for _,row in ipairs(spec.rows) do
            for _,key in ipairs(row.keys) do
                local r=E:PanelEntry(key)
                all[r.colorID or r.switch or key]=true
            end
        end
    end
    for k in pairs(DFUI.defaults.Bars) do assert(all["Bars."..k],"missing Bars."..k) end
    assert(not E.hudFields["HUD.DFUI_MainBar.skin"])
    assert(not all["HUD.DFUI_MainBar.skin"])
    pick(main,"buttons",-1)
    assert(H:Option(main.id,"buttons")==11)
    pick(main,"empty")
    assert(H:Option(main.id,"empty")==2)
    pick(main,"visibility")
    assert(H:Option(main.id,"visibility")==2)
    for _,key in ipairs({"barsColor","hotkeyColour","macroColour","highlightColor"}) do
        local id="Bars."..key
        local old=DFUI.tempDB.Bars[key]
        p.offset=0 E:Context()
        click(find(p,id..".R",false).label)
        click(find(p,id..".R",true).less)
        assert(old==DFUI.tempDB.Bars[key] and old[1]==1)
        assert(E.prefs.panel[id][1]==254/255 and E.prefs.panel[id][2]==old[2])
        E:Undo()
        assert(not E.prefs.panel[id])
    end
    E:StepPanel(main,{"Bars.barsColor.R"},-8)
    save()
    assert(H:Option(main.id,"buttons")==11 and DFUI.tempDB.Bars.barsColor[1]==247/255)
    main,p=open("DFUI_MainBar")
    pick(main,"buttons",-1)
    assert(H:Option(main.id,"buttons")==10)
    I:Close()
    assert(H:Option(main.id,"buttons")==11)
    local bar=open("MultiBarBottomLeft")
    local id="HUD.MultiBarBottomLeft.visibility"
    local old=E:PanelValue(bar,id)
    pick(bar,"visibility")
    assert(E:PanelValue(bar,id)==math.mod(old,4)+1 and E:PanelValue(bar,"Bars.multiBarOneShow"))
    I:Close()
    local target=open("TargetFrame")
    for _,row in ipairs(E.panelSpecs.TargetFrame.rows) do
        for _,k in ipairs(row.keys) do assert(k~="Player.combatGlow" and k~="Player.classPortrait") end
    end
    pick(target,"portrait",-1)
    assert(H:ClassIcon(target.id,false) and not H:ClassIcon("PlayerFrame",false))
    for _,spec in pairs(E.panelSpecs) do
        for _,row in ipairs(spec.rows) do
            for _,key in ipairs(row.keys) do
                assert(not string.find(key,"^Shield%.") and not string.find(key,"^HealPredict%.") and
                    key~="Mini.miniTextShow" and key~="Raid.prediction" and key~="Auras.partyEnhanced",key)
            end
        end
    end
    for _,frame in ipairs({"PlayerFrame","TargetofTargetFrame","DFUIFocusFrame","PartyMemberFrame1"}) do
        assert(E.hudFields["HUD."..frame..".portrait"],frame)
    end
    save()
    assert(H:ClassIcon("TargetFrame",false) and not H:ClassIcon("PlayerFrame",false))
    local party=open("PartyMemberFrame1")
    pick(party,"portrait",-1)
    for i=1,4 do assert(H:ClassIcon("PartyMemberFrame"..i,false)) end
    E.single=true
    pick(party,"portrait",-1)
    assert(not H:ClassIcon("PartyMemberFrame1",true) and H:ClassIcon("PartyMemberFrame2",false))
    I:Close()
    local focus=open("DFUIFocusFrame")
    local human,unitClass,paint=UnitIsPlayer,UnitClass,SetPortraitTexture
    local tex=DFUIFocusFrame._dfPortrait
    local captured
    UnitIsPlayer=function() return true end
    UnitClass=function() return "Mage","MAGE" end
    function tex:SetTexture(path) captured=path end
    SetPortraitTexture=function(t,unit) if t==tex then captured=unit end end
    pick(focus,"portrait",-1)
    assert(captured and string.find(captured,"Classes"))
    E:Undo()
    assert(captured=="player")
    UnitIsPlayer,UnitClass,SetPortraitTexture=human,unitClass,paint
    I:Close()
    print("PASS bar coverage, limit, empty, visibility, RGB edit and independent portrait save/cancel")
end

do
    local expected={
        PlayerFrame="Player.textShow Player.textMaxShow Player.noPercent Player.combatGlow",
        TargetFrame="Target.textShow Target.textMaxShow Target.noPercent",
        DFUI_MainBar="Bars.mainBarBG Bars.hotkeyFont Bars.macroIcons Bars.reagentCount Bars.barsDarkMode Bars.hotkeyShow Bars.macroShow Bars.pagingShow Cooldowns.showText Cooldowns.fontSize",
        DFUI_GryphonContainer="Bars.altGryphoon Bars.flipGryphoon",
        DFUICastbar="Cast.showIcon Cast.showSpell Cast.showTime Cast.setFillDirection",
        DFUIRaidFrame="Raid.rangeAlpha Raid.buffLayout Raid.hidePower",
        Minimap="Map.mapSquare Map.alphaShadow",MinimapTopPanel="Map.headerBelow",
        DFUI_XPBar="Xprep.showXpText Xprep.hoverXP",DFUI_RepBar="Xprep.showRepText Xprep.hoverRep",
        ChatFrame1="Chat.showButtons Chat.dockStyle Chat.fadeChat",
        MainMenuBarBackpackButton="Bags.showBags Bags.hoverShow",
        TargetArrow="Assist.targetArrowStyle Assist.uiTargetArrow",CombatBanner="Assist.uiCombatAlert",
        TargetCast="TargetCast.showBar",WeaponEnchants="Auras.buffBarShowWeapons",FocusDebuffs="Focus.focusShowDebuffs"
    }
    for _,prefix in ipairs({"player","target","pet","party"}) do
        for _,kind in ipairs({"Buff","Debuff"}) do
            local k="Auras."..prefix
            expected[prefix..kind.."s"]=k..kind.."s "..k.."Show"..kind.."Timer "..k..(kind=="Buff" and "TimerFontSize" or "ShowSpiral")
        end
    end
    local n=0
    for id,keys in pairs(expected) do
        I:Open("editor")
        local item=byId[id] or E.byId[id] or id=="DFUI_GryphonContainer" and E.gryphons
        assert(item,id)
        E:Select(item)
        assert(E.panelOwner==item,id)
        for key in string.gfind(keys,"%S+") do
            E.inspector.offset=0 E:Context()
            local row=find(E.inspector,key,false)
            local old=E:PanelValue(item,key)
            assert(not row.readOnly,key)
            click(row.more.disabled and row.less or row.more)
            assert(E:PanelValue(item,key)~=old,key)
            assert(DFUI:GetTempDB(E:PanelEntry(key).m,E:PanelEntry(key).k)==old,key)
            E:Undo()
            assert(E:PanelValue(item,key)==old,key)
            n=n+1
        end
        I:Close()
    end
    print("PASS inspector step, preview isolation, undo",n)
    I:Open("editor")
    local item=byId.TargetArrow
    selectPart(item)
    click(find(E.inspector,"Assist.targetArrowStyle",false).more)
    local style=E.prefs.panel["Assist.targetArrowStyle"]
    E:Select(E.byId.PlayerFrame)
    local old=DFUI.tempDB.Player.textShow
    local row=find(E.inspector,"Player.textShow",false)
    click(old and row.less or row.more)
    save()
    assert(DFUI.tempDB.Player.textShow~=old and DFUI.tempDB.Assist.targetArrowStyle==style)
end


do
    I:Open("editor")
    E:Select(E.byId.PlayerFrame)
    local p=E.inspector
    assert(p.links[1].part==a and p.links[2].part==b)
    click(p.links[2]) assert(E.panelOwner==b)
    click(p.back) assert(E.panelOwner==E.byId.PlayerFrame)
    click(p.links[1]) assert(E.panelOwner==a)
    local x=a.value.x
    E:Key("RIGHT") assert(math.abs(a.value.x-x-E.pixel)<.001)
    E:Key("LEFT") assert(math.abs(a.value.x-x)<.001)
    E:Panel("list") E.search:SetText("playerBuffs") E:Filter()
    assert(E.rows[1].item==a)
    E:Panel(nil) E.search:SetText("")
    selectPart(a)
    adjust(a,"limit",4)
    E:Pause() I:Close()
    assert(a.value.limit==3)
    I:Open("editor")
    E:ResumeMoves()
    assert(a.value.limit==4)
    I:Close()
    assert(a.value.limit==3)
    print("PASS parent shortcuts, return, keyboard, search, combat pause and resume")
end
do
    I:Open("editor")
    local root=assert(E.byId.DFUI_BuffBar_Buffs)
    E:Select(root)
    adjust(root,"limit",6)
    assert(DFUI_BuffBar_Buffs.layoutSlots==6)
    selectPart(byId.BuffBarDebuffs)
    adjust(byId.BuffBarDebuffs,"per",3)
    adjust(byId.BuffBarDebuffs,"limit",5)
    assert(DFUI_BuffBar_Debuffs.layoutSlots==5 and DFUI_BuffBar_Buffs.layoutSlots==6)
    I:Close()
    assert(DFUI_BuffBar_Buffs.layoutSlots==16 and DFUI_BuffBar_Debuffs.layoutSlots==16)
    print("PASS independent top-right aura rows")
end
do
    -- Exercise the live player rows, including reuse after a dispel.
    local read,tex,left,stack,dispel=GetPlayerBuff,GetPlayerBuffTexture,GetPlayerBuffTimeLeft,GetPlayerBuffApplications,GetPlayerBuffDispelType
    local cfg=DFUI.tempDB.Auras
    local style=cfg.buffBarTimerStyle
    local remaining,permanent
    function GetPlayerBuff(slot,filter)
        if slot==0 and remaining then return filter=="HELPFUL" and 4 or 9,permanent end
        return -1
    end
    function GetPlayerBuffTimeLeft() return remaining end
    function GetPlayerBuffTexture(id) return "Icons\\Player"..id end
    function GetPlayerBuffApplications() return 2 end
    function GetPlayerBuffDispelType() return "Magic" end
    for _,row in ipairs({DFUI_BuffBar_Buffs,DFUI_BuffBar_Debuffs}) do
        local b=row.buttons[1]
        local function update(seconds,always)
            remaining,permanent=seconds,always
            row.tick=0 fire(row,"OnUpdate")
        end
        cfg.buffBarTimerStyle="White + Red"
        update(11)
        local x,y=b.x,b.y
        assert(b.duration.dfWarningLevel==0)
        update(10) assert(b.duration.dfWarningLevel==1)
        update(5) assert(b.duration.dfWarningLevel==2)
        local pulse=assert(b.dfEffects.expiry)
        pulse.draw(pulse,.75)
        assert(b.icon:GetAlpha()<.6 and b:GetAlpha()==1 and b.duration:GetAlpha()==1)
        assert(b.x==x and b.y==y and b.count:IsShown())
        update(3)
        assert(b.duration.dfWarningLevel==3 and pulse.layers[2]:IsShown())
        update(20)
        assert(not pulse.draw and b.icon:GetAlpha()==1 and b.duration.dfWarningLevel==0)
        cfg.buffBarTimerStyle="Gold"
        update(2)
        assert(b.duration.dfWarningLevel==0 and pulse.draw)
        update(2,1)
        assert(not pulse.draw and not b.duration:IsShown() and b.icon:GetAlpha()==1)
        update(0) assert(not pulse.draw)
        update(2) assert(pulse.draw)
        update(nil)
        assert(not pulse.draw and not b:IsShown() and b.icon:GetAlpha()==1)
    end
    cfg.buffBarTimerStyle=style
    GetPlayerBuff,GetPlayerBuffTexture,GetPlayerBuffTimeLeft,GetPlayerBuffApplications,GetPlayerBuffDispelType=read,tex,left,stack,dispel
    print("PASS player buff and debuff expiry, timer contrast, refresh and dispel")
end
do
    local m=DFUI.Meter
    m.windows,m.db,m.free={},{},{}
    m:Reset()
    for i=1,2 do
        local w=m:Add(m:Config(i,{width=200,height=120,x=-66,y=-100*i,visibility=1}))
        local base=frame(nil)
        local f=w.frame
        for _,method in ipairs({"GetPoint","GetNumPoints","GetRight","GetBottom","GetTop","GetLeft","GetEffectiveScale","IsVisible"}) do
            f[method]=base[method]
        end
        m:Place(w)
    end
    local one,two=m.windows[1].cfg,m.windows[2].cfg
    local function edit()
        I:Open("editor")
        local item=assert(E.byId.DFUI_MeterWindow1)
        E:Select(item)
        for k,n in pairs({width=250,height=170,bar=23,gap=6,font=15,alpha=73}) do adjust(item,k,n) end
        assert(one.width==200 and two.width==200)
    end
    edit() I:Close()
    assert(one.width==200)
    edit() save()
    assert(one.width==250 and one.height==170 and one.bar==23 and one.gap==6 and one.font==15 and one.alpha==73)
    assert(two.width==200 and two.height==120)
    print("PASS per-character meter config and independent windows")
end

for _,r in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({1,.8}) do
        screen(r[1],r[2],scale)
        I:Open("editor")
        local function checkPanel(id)
            local q=E.quick
            local x,y=q.x*q:GetScale(),-q.y*q:GetScale()
            assert(x>=0 and y>=0 and x+q.w*q:GetScale()<=E.sw+.001 and y+q.h*q:GetScale()<=E.sh+.001,id)
            for _,c in ipairs(E.inspector.controls) do
                if c:IsShown() then
                    checkColumns(c,id)
                end
            end
        end
        for _,id in ipairs(required) do
            selectPart(byId[id])
            checkPanel(id)
        end
        for _,id in ipairs({"DFUI_MainBar","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight",
            "DFUI_PetBar","DFUI_ShapeshiftBar","PlayerFrame","TargetFrame","TargetofTargetFrame","DFUIFocusFrame","PartyMemberFrame1"}) do
            local item=assert(E.byId[id],id)
            E:Select(item)
            assert(E.panelOwner==item,id)
            local p=E.inspector
            for _,tab in ipairs(p.order) do
                E:SetEditTab(tab)
                checkPanel(id)
                while p.down:IsShown() do
                    local offset=p.offset
                    click(p.down)
                    assert(p.offset==offset+1)
                    checkPanel(id)
                end
            end
        end
        I:Close()
    end
end
print("PASS new HUD controls at four resolutions and two UI scales",GetLocale(),table.getn(required))

do
    local oldUnit=UnitExists
    UnitExists=function(u) return u=="party2" or u=="party3" or u=="party4" or oldUnit(u) end
    UnitIsConnected=UnitExists
    screen(1920,1080,1)
    I:Open("editor")
    local group=byId.partyBuffs
    selectPart(group)
    adjust(group,"limit",4)
    adjust(group,"per",2)
    adjust(group,"gap",7)
    E:Key("RIGHT")
    local px=E.pixel
    save()
    assert(DFUI.tempDB.Auras.partyEnhanced==false)
    -- Explicitly opt in after saving. The stored geometry now takes effect.
    DFUI:SetTempDB("Auras","partyEnhanced",true)
    DFUI.RefreshPartyAuras()
    for i=1,4 do
        local list=icons(_G["DFUI_PartyAuras"..i])
        assert(list[1]:IsShown() and list[4]:IsShown() and not list[5]:IsShown(),"member "..i)
        assert(math.abs(list[3].y-list[1].y)==list[1].w+7,"gap "..i)
        assert(math.abs(list[1].x-px)<.001,"offset "..i)
    end
    I:Open("editor")
    selectPart(group)
    adjust(group,"per",3)
    assert(E.prefs.panel["Auras.partyEnhanced"]==nil)
    save()
    assert(DFUI.tempDB.Auras.partyEnhanced==true)
    local current=E:CurrentLibrary()
    H:Replay({})
    assert(group.value.x==0 and not group.value.per)
    H:Replay(current)
    assert(group.value.x~=0 and group.value.per==3)
    H:Replay({meta={parts={partyBuffs={x=1,y=2,scale=1,gap=-2,per=0,limit=100000}}}})
    assert(not group.value.per and not group.value.gap and not group.value.limit)
    H:Replay(current)
    print("PASS all four party rows, explicit enhanced mode opt-in, profile replay, invalid saved geometry")
end


-- Saving and loading a legacy slot must not suppress action buttons or
-- change portraits. Both missing and explicitly conflicting keys matter.
do
    I:Open("editor")
    local main="DFUI_MainBar"
    local before=E.prefs.Raid
    local art=E.prefs.Bars.showGryphoon
    local current={x=0,y=0,scale=1,visibility=2,empty=3,buttons=8}
    E.meta.parts[main]=current E.original.parts[main]=current
    local player={x=0,y=0,scale=1,portrait=3}
    E.meta.parts.PlayerFrame=player E.original.parts.PlayerFrame=player
    local slot=E:CopyLayout()
    assert(not slot.options.Bars and not slot.meta.parts[main] and not slot.meta.parts.PlayerFrame)
    for _,key in ipairs({"pets","hideParty","partyMode","headers","compact","smartCenter","combineGroups"}) do
        assert(slot.options.Raid[key]==nil,key)
        slot.options.Raid[key]=not before[key]
    end
    slot.options.Bars={showGryphoon=not art}
    slot.meta.parts[main]={x=0,y=0,scale=1,visibility=4,empty=2,buttons=1}
    slot.meta.parts.partyBuffs={x=12,y=-4,scale=.95,gap=6,limit=1}
    slot.items={}
    assert(E:Load(slot,true))
    local bar=E.meta.parts[main]
    assert(bar.visibility==2 and bar.buttons==8 and bar.empty==3 and E.meta.parts.PlayerFrame.portrait==3)
    assert(E.meta.parts.partyBuffs.x==12 and E.meta.parts.partyBuffs.gap==6 and E.meta.parts.partyBuffs.limit==4)
    assert(E.prefs.Bars.showGryphoon==art and E.meta.parts[main]~=current)
    for k,v in pairs(E.basePrefs.Raid) do assert(E.prefs.Raid[k]==v,k) end
    assert(slot.meta.parts[main].visibility==4 and not next(E.prefs.panel))
    I:Close()
    print("PASS legacy slots transfer geometry without action, party or portrait changes")
end
