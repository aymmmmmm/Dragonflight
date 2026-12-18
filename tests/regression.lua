return function(frames,runModule,log,locale)
-- Drive the actual startup loop with deterministic KiB readings. Keep the
-- fixture's GC, error handler and modules separate from the rest of the UI.
do
    local run=DFUI.RunMods
    local original=getfenv(run)
    local heap,errors,trace=4000,0,{}
    local env=setmetatable({
        SlashCmdList={DFUI=function() end},
        gcinfo=function() return heap,99999 end,
        collectgarbage=function()
            table.insert(trace,"gc")
            heap=heap-700
        end,
        geterrorhandler=function()
            return function(message)
                assert(string.find(message,"startup fixture",1,true))
                errors=errors+1
            end
        end
    },{__index=original})
    local boot={modules={},tempDB={},defaults={},performance={},GetEnv=function() return env end}
    local function add(name,priority,delta)
        boot.tempDB[name]={enabled=name~="off"}
        boot.modules[name]={priority=priority,func=function()
            table.insert(trace,name)
            heap=heap+delta
            if name=="bad" then error("startup fixture") end
        end}
    end
    add("a",1,1023)
    add("b",2,1)
    add("off",3,1024)
    add("c",4,1023)
    add("bad",5,1)
    add("auto",6,-1500)
    add("d",7,1024)
    add("e",8,12)
    setfenv(run,env)
    local ok,err=pcall(run,boot)
    setfenv(run,original)
    assert(ok,err)
    assert(table.concat(trace,",")=="a,b,gc,c,bad,gc,auto,d,gc,e,gc")
    assert(errors==1 and not boot.performance.bad and not boot.performance.off)
    assert(boot.performance.auto.memory==0 and boot.performance.d.memory==1024 and boot.performance.e.memory==12)
    log("PASS: startup GC threshold, refreshed baseline, automatic collection, module failures and final cleanup")
end
local N,db=DFUI.Tweaks,DFUI.tempDB
local function set(m,k,v)
    DFUI:SetTempDB(m,k,v)
end
local function find(source,ev)
    for _,f in ipairs(frames) do
        if (not source or f.source==source) and rawget(f,ev) then return f end
    end
    error("missing "..ev.." in "..tostring(source))
end
local function fire(f,e,a)
    this,event,arg1=f,e,a
    f:GetScript("OnEvent")()
end
local function tick(f)
    this,arg1=f,.25
    f:GetScript("OnUpdate")()
end
local function track(f)
    function f:GetVertexColor() return unpack(self.tint or {1,1,1}) end
    function f:SetVertexColor(...) self.tint=arg end
    f.GetTextColor=f.GetVertexColor
    f.SetTextColor=f.SetVertexColor
    function f:SetTexture(...) self.tex=arg end
    function f:SetAlpha(v) self.alpha=v end
    function f:GetAlpha() return self.alpha or 1 end
    function f:CreateTexture() self.last=track(CreateFrame()) return self.last end
    return f
end
N.external={}
db.Colors.colorShaman={.11,.22,.33}
runModule("Colors")
assert(DFUI:GetClassColor("SHAMAN").r==.11 and db.Colors.colorShaman[3]==.33,"custom Shaman color overwritten at startup")
set("Colors","colorScheme","TBC")
assert(DFUI:GetClassColor("SHAMAN").b==.87 and not RAID_CLASS_COLORS.SHAMAN)
set("Colors","colorShaman",{.11,.22,.33})
DFUI:TriggerCallback("Colors_colorScheme_changed","TBC")
assert(DFUI:GetClassColor("SHAMAN").r==.11)

do
    PlayerFrameTexture=track(CreateFrame())
    PlayerFrameTexture:SetVertexColor(.8,.6,.4)
    set("Ui","darkTint",{.5,.5,.5})
    set("Ui","darkFrames",true)
    local f=find("modules/ui/nativecolors.lua","ADDON_LOADED")
    MerchantFrameTopLeft=track(CreateFrame())
    local zoom,filter=track(CreateFrame()),track(CreateFrame())
    local previous=MinimapZoomIn
    MinimapZoomIn={GetDisabledTexture=function() return zoom end}
    AuctionFilterButton15={GetNormalTexture=function() return filter end}
    BrowseButton8Right=track(CreateFrame())
    MultiBarBottomRightButton12NormalTexture=track(CreateFrame())
    fire(f,"ADDON_LOADED")
    assert(PlayerFrameTexture.tint[1]==.4 and MerchantFrameTopLeft.tint[2]==.5)
    assert(zoom.tint and zoom.tint[1]==.7 and filter.tint[1]==.5,"missing zoom and auction dark mode")
    assert(BrowseButton8Right.tint[1]==.5 and MultiBarBottomRightButton12NormalTexture.tint[1]==.5)
    MinimapZoomIn=previous
    AuctionFilterButton15=nil
    fire(f,"ADDON_LOADED")
    assert(filter.tint[1]==1 and zoom.tint[1]==1 and BrowseButton8Right.tint[1]==.5)
    PlayerFrameTexture:SetVertexColor(.7,.8,.9)
    set("Ui","darkFrames",false)
    assert(PlayerFrameTexture.tint[1]==.7 and MerchantFrameTopLeft.tint[1]==1)
    PartyMemberFrame1Name=track(CreateFrame())
    local prev=UnitClass
    UnitClass=function() return "Shaman","SHAMAN" end
    set("Colors","unitNameClass",true)
    assert(PartyMemberFrame1Name.tint[1]==.11)
    set("Colors","unitNameClass",false)
    assert(PartyMemberFrame1Name.tint[1]==1)
    UnitClass=prev
    local t={}
    for _,k in ipairs({"healthValue","healthPercent","manaValue","manaPercent"}) do t[k]=track(CreateFrame()) end
    set("Colors","statusTextMode","生命渐变与资源色")
    local hp=UnitHealth
    UnitHealth=function() return 100 end
    N:TextColors("player",t)
    assert(t.healthValue.tint[2]==.6 and t.manaValue.tint[3]==1)
    UnitHealth=hp
    set("Colors","statusTextMode","原样")
    log("PASS: saved class colors, preset change, tint restore, party names, health and power")
end
do
    local clock=100
    GetTime=function() clock=clock+.2 return clock end
    local f=find(nil,"WORLD_MAP_UPDATE")
    function WorldMapButton:GetLeft() return 10 end
    function WorldMapButton:GetTop() return 60 end
    GetCursorPosition=function() return 40,55 end
    GetPlayerMapPosition=function() return .15,.43 end
    WorldMapRaid1=track(CreateFrame())
    WorldMapRaid1Icon=track(CreateFrame())
    WorldMapRaid1.unit="raid1"
    db.WorldMap.memberColors=true
    db.WorldMap.coordinates=true
    tick(f)
    local cursor,player
    for _,v in ipairs(frames) do
        if v.text=="光标 50.0, 25.0" then cursor=v end
        if v.text=="玩家 15.0, 43.0" then player=v end
    end
    assert(cursor and player)
    assert(WorldMapRaid1Icon.alpha==0 and strfind(WorldMapRaid1.last.tex[1],"circleraid"))
    do
        local cls,name,party,exists=UnitClass,UnitName,GetNumPartyMembers,UnitExists
        local raid,pos,same=GetNumRaidMembers,GetPlayerMapPosition,UnitIsUnit
        GetNumPartyMembers=function() return 1 end
        GetNumRaidMembers=function() return 4 end
        UnitExists=function() return true end
        UnitIsUnit=function(u,v) return u=="raid1" and v=="player" end
        UnitClass=function(u) if u=="raid3" then return "Shaman","SHAMAN" end return "Mage","MAGE" end
        UnitName=function(u) if u=="party1" or u=="raid3" then return "Three" end return u end
        GetPlayerMapPosition=function(u) if u=="raid2" then return 0,0 end return .15,.43 end
        local function check(frame,icon)
            local t=frame.last
            assert(icon.alpha==0 and t:IsShown() and strfind(t.tex[1],"circleparty"))
            assert(t.tint[1]==DFUI:GetClassColor("SHAMAN").r)
        end
        WorldMapRaid1.unit="raid3"
        tick(f)
        check(WorldMapRaid1,WorldMapRaid1Icon)
        do
            local icon,overlay=WorldMapRaid1Icon,WorldMapRaid1.last
            local ct,pt,alpha,show,c,n=cursor.SetText,player.SetText,icon.SetAlpha,overlay.Show,UnitClass,UnitName
            local function redundant() error("unchanged map label or icon redrawn") end
            cursor.SetText,player.SetText,icon.SetAlpha,overlay.Show=redundant,redundant,redundant,redundant
            UnitClass=function(unit) assert(unit~="raid3","unchanged unit reclassified") return c(unit) end
            for i=1,10 do tick(f) end
            cursor.SetText,player.SetText,icon.SetAlpha,overlay.Show=ct,pt,alpha,show
            UnitName=function(u) if u=="raid3" then return "Replacement" end return n(u) end
            UnitClass=function() return "Mage","MAGE" end
            tick(f)
            assert(overlay.tint[1]==DFUI:GetClassColor("MAGE").r and strfind(overlay.tex[1],"circleraid"))
            UnitName,UnitClass=n,c
            tick(f)
            check(WorldMapRaid1,icon)
            db.WorldMap.coordinates=false
            tick(f)
            assert(cursor.text=="" and player.text=="")
            db.WorldMap.coordinates=true
            tick(f)
            assert(cursor.text=="光标 50.0, 25.0" and player.text=="玩家 15.0, 43.0")
            db.WorldMap.cursorCoords,db.WorldMap.wholeCoords=false,true
            tick(f)
            assert(cursor.text=="" and player.text=="玩家 15, 43")
            db.WorldMap.cursorCoords,db.WorldMap.playerCoords=true,false
            tick(f)
            assert(cursor.text=="光标 50, 25" and player.text=="")
            db.WorldMap.playerCoords,db.WorldMap.wholeCoords=true,false
            tick(f)
            assert(cursor.text=="光标 50.0, 25.0" and player.text=="玩家 15.0, 43.0")
            log("PASS: idle map writes, member replacement in same slot and coordinate toggles")
        end
        WorldMapRaid1.name="BG"
        tick(f)
        assert(not WorldMapRaid1.last:IsShown() and WorldMapRaid1Icon.alpha==1)
        WorldMapRaid1.name,WorldMapRaid1.unit=nil,nil
        tick(f)
        assert(WorldMapRaid1Icon.alpha==1)
        WorldMapRaid1.unit="raid1"
        BattlefieldMinimap=track(CreateFrame())
        BattlefieldMinimapRaid1=track(CreateFrame())
        BattlefieldMinimapRaid1.unit="raid1"
        BattlefieldMinimapRaid1Icon=track(CreateFrame())
        BattlefieldMinimapRaid1Icon:SetAlpha(.65)
        local count=table.getn(frames)
        fire(f,"ADDON_LOADED","Blizzard_BattlefieldMinimap")
        local driver=frames[count+1]
        tick(driver)
        check(BattlefieldMinimapRaid1,BattlefieldMinimapRaid1Icon)
        BattlefieldMinimapRaid1.name="BG"
        tick(driver)
        assert(BattlefieldMinimapRaid1Icon.alpha==.65 and not BattlefieldMinimapRaid1.last:IsShown())
        BattlefieldMinimapRaid1.name=nil
        GetPlayerMapPosition=function() return .1,.2 end
        tick(driver)
        assert(strfind(BattlefieldMinimapRaid1.last.tex[1],"circleraid"))
        GetNumRaidMembers=function() return 0 end
        tick(driver)
        assert(BattlefieldMinimapRaid1Icon.alpha==.65)
        GetNumRaidMembers=raid
        db.WorldMap.memberColors=false
        tick(driver)
        db.WorldMap.memberColors=true
        BattlefieldMinimap,BattlefieldMinimapRaid1,BattlefieldMinimapRaid1Icon=nil,nil,nil
        UnitClass,UnitName,GetNumPartyMembers,UnitExists=cls,name,party,exists
        GetPlayerMapPosition,UnitIsUnit=pos,same
        log("PASS: world and battlefield unit filtering, same party, named fallback and roster remap")
    end
    db.WorldMap.memberColors=false
    GetCursorPosition=function() return 0,0 end
    GetPlayerMapPosition=function() return 0,0 end
    tick(f)
    assert(player.text=="玩家 --" and cursor.text=="光标 --")
    assert(WorldMapRaid1Icon.alpha==1 and not WorldMapRaid1.last:IsShown())
    local partySize=GetNumPartyMembers
    GetNumPartyMembers=function() error("disabled map colors polled party") end
    tick(f)
    GetNumPartyMembers=partySize
    db.WorldMap.memberColors=true
    tick(f)
    assert(WorldMapRaid1Icon.alpha==0 and WorldMapRaid1.last:IsShown())
    db.WorldMap.memberColors=false
    tick(f)
    IsShiftKeyDown=function() return true end
    arg1=-100 WorldMapFrame:GetScript("OnMouseWheel")()
    assert(db.WorldMap.windowAlpha==.25)
    IsShiftKeyDown=noop
    arg1=100 WorldMapFrame:GetScript("OnMouseWheel")()
    assert(db.WorldMap.windowScale==1.6)
    log("PASS: coordinates, invalid positions, member icon restore, zoom and opacity bounds")
end

local function make(list)
    for key in string.gfind(list,"%S+") do _G[key]=CreateFrame(nil,key) end
end
do
    make("PlayerFrameBackground PlayerStatusTexture PlayerAttackGlow PlayerAttackIcon PlayerRestGlow PlayerRestIcon PlayerLevelText PlayerFrameHealthBar PlayerFrameHealthBarText PlayerFrameManaBar PlayerFrameManaBarText TargetofTargetFrame")
    PlayerFrame.name=CreateFrame()
    PlayerFrame.portrait=track(CreateFrame())
    PlayerFrame.unit="player"
    TargetFrame.unit="target"
    TargetFrame.portrait=track(CreateFrame())
    UnitAffectingCombat=noop IsResting=noop UnitFrame_Update=noop
    SetPortraitTexture=function(tex,u) tex:SetTexture(u) end
    runModule("Player")
    fire(find("Player","UNIT_MAXHEALTH"),"PLAYER_ENTERING_WORLD")
    assert(not PlayerFrameHealthBar:IsShown())
    set("Player","classPortrait",true)
    assert(strfind(PlayerFrame.portrait.tex[1],"Classes"))
    local n=table.getn(frames)
    local fn=UnitFrame_Update
    for i=1,20 do
        set("Player","classPortrait",false)
        assert(PlayerFrame.portrait.tex[1]=="player")
        set("Player","classPortrait",true)
    end
    assert(n==table.getn(frames) and fn==UnitFrame_Update,"portrait frame or hook leak")
    local prev=UnitClass
    UnitClass=function() return "Unknown","OTHER" end
    DFUI.UpdatePortraits(PlayerFrame)
    assert(PlayerFrame.portrait.tex[1]=="player")
    UnitClass=prev
    local energy=find("Player","UNIT_DISPLAYPOWER")
    set("Player","energyTick",true)
    fire(energy,"PLAYER_ENTERING_WORLD")
    local power,mana=UnitPowerType,UnitMana
    UnitPowerType=function() return 3 end
    fire(energy,"UNIT_DISPLAYPOWER","player")
    UnitMana=function() return 520 end
    fire(energy,"UNIT_ENERGY","player") tick(energy)
    assert(energy.max==2 and energy:IsShown())
    set("Player","energyTick",false)
    fire(energy,"UNIT_ENERGY","player")
    assert(not energy:GetScript("OnUpdate") and not energy:IsShown(),"disabled energy spark still visible")
    UnitPowerType,UnitMana=power,mana
    log("PASS: player bar, class portraits, unknown class, 20 toggles, energy tick disable")
end

do
    make("Minimap MinimapCluster MinimapBorder MinimapBorderTop MinimapToggleButton GameTimeFrame MinimapShopFrame MinimapZoneTextButton MinimapZoneText MinimapZoomIn MinimapZoomOut MiniMapMailFrame MiniMapMailBorder MiniMapMailIcon MiniMapTrackingFrame MiniMapTrackingBorder DurabilityFrame QuestWatchFrame BuffButton0 BuffButton8 BuffButton16 BuffButton32 TempEnchant1")
    for _,b in ipairs({MinimapZoomIn,MinimapZoomOut}) do
        b.GetNormalTexture=function() return CreateFrame() end
        b.GetDisabledTexture=b.GetNormalTexture
        b.Click=function(s) s.clicked=true end
    end
    function Minimap:SetMaskTexture(s) self.mask=s end
    -- The stock button and TOGGLEMINIMAP binding share the same FrameXML action.
    local toggle,arrow=MinimapToggleButton,CreateFrame()
    function toggle:CreateTexture() return arrow end
    local function toggleMap()
        if Minimap:IsShown() then Minimap:Hide() else Minimap:Show() end
        local script=Minimap:GetScript(Minimap:IsShown() and "OnShow" or "OnHide")
        if script then script() end
    end
    toggle:SetScript("OnClick",toggleMap)
    toggle:Hide()
    GetTrackingTexture=noop
    DFUI_FRAMEPOS.DFUI_TrackBtn={point="TOPRIGHT",ox=-213.72720085417,oy=-23.54870976824}
    date=function(fmt) if fmt=="%H:%M" then return "23:59" else return "11:59 PM" end end
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent,template)
        if name=="DFUI_TrackBtn" then
            f.layers={}
            function f:CreateTexture(_,layer)
                local t=track(create())
                function t:SetAllPoints(target) self.target=target end
                self.layers[layer]=t
                return t
            end
        end
        return f
    end
    runModule("Map")
    CreateFrame=create
    fire(find("Map","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
    assert(toggle:IsShown() and not arrow:IsShown())
    local size=db.Map.mapSize
    for _,square in ipairs({true,false}) do
        set("Map","mapSquare",square)
        for _,width in ipairs({140,180,350}) do
            set("Map","mapSize",width)
            local offset=10+(width-140)*16/210
            local pixel=(width+2*offset)/512
            local p=toggle.point
            assert(p[2]==Minimap and p[3]=="TOP" and p[4]==0)
            assert(toggle.w>=94*pixel and p[5]+toggle.h/2>=offset and p[5]-toggle.h/2<=offset-44*pixel)
            toggle:GetScript("OnClick")()
            assert(not Minimap:IsShown() and toggle:IsShown() and arrow:IsShown())
            toggleMap()
            assert(Minimap:IsShown() and not arrow:IsShown())
        end
    end
    set("Map","mapSize",size)
    set("Map","showTopPanel",false)
    toggleMap()
    assert(arrow:IsShown() and not MinimapTopPanel:IsShown())
    toggle:GetScript("OnClick")()
    set("Map","showTopPanel",true)
    log("PASS: minimap collapse, shortcut sync, arrow hit area and hidden top panel")
    set("Map","mapSquare",true)
    assert(strfind(Minimap.mask,"WHITE8X8"))
    set("Map","mapSquare",false)
    assert(strfind(Minimap.mask,"MinimapMask"))
    set("Map","showZoom",false)
    set("Map","showSunMoon",false)
    assert(not GameTimeFrame:IsShown() and not MinimapZoomIn:IsShown() and not MinimapZoomOut:IsShown())
    arg1=1 Minimap:GetScript("OnMouseWheel")()
    arg1=-1 Minimap:GetScript("OnMouseWheel")()
    assert(MinimapZoomIn.clicked and MinimapZoomOut.clicked)
    set("Map","showZoom",true)
    set("Map","showSunMoon",true)
    assert(GameTimeFrame:IsShown() and MinimapZoomOut:IsShown())
    set("Map","timeFormat12h",false)
    local label
    for _,f in ipairs(frames) do if f.text=="23:59" then label=f end end
    assert(label)
    set("Map","timeFormat12h",true)
    assert(strfind(label.text,"PM"))
    set("Map","mapTime",false)
    assert(not label:IsShown() and not MinimapTimeFrame:IsShown(),"hidden clock still captures mouse")
    log("PASS: minimap clock format, shape, sun/moon, hidden zoom controls and wheel")
end

do
    local b=DFUI_TrackBtn
    assert(not DFUI_FRAMEPOS.DFUI_TrackBtn and b.point[2]==MinimapTopPanel and b.point[3]=="LEFT")
    assert(b.w==30 and b.h==30 and b.point[4]-b.w==-21)
    local icon,border,highlight=b.layers.BORDER,b.layers.OVERLAY,b.layers.HIGHLIGHT
    assert(icon.w==22 and icon.h==22)
    assert(border.target==b and strfind(border.tex[1],"actionbars\\border.blp",1,true))
    assert(highlight.target==b and strfind(highlight.tex[1],"uiactionbariconframehighlight.tga",1,true))
    local zoneX=MinimapZoneTextButton.point[4]
    local oldTooltip=GameTooltip
    GameTooltip=CreateFrame()
    local oldTabs,oldInfo,oldName,oldTex=GetNumSpellTabs,GetSpellTabInfo,GetSpellName,GetSpellTexture
    local oldCast,oldCancel,oldPortrait=CastSpellByName,CancelTrackingBuff,SetPortraitToTexture
    local init,add,open=UIDropDownMenu_Initialize,UIDropDownMenu_AddButton,ToggleDropDownMenu
    local names=locale=="zhCN" and {"寻找草药","寻找矿物","感知亡灵","感知恶魔","追踪野兽","寻找弱点"}
        or {"Find Herbs","Find Minerals","Sense Undead","Sense Demons","Track Beasts","Find Weakness"}
    names[7],names[8],names[9]="寻找树木","寻找渔点","寻找财宝"
    names[10],names[11],names[12]="潜行","治疗祷言","伐木"
    local icons={"INV_Misc_Flower_02","Spell_Nature_Earthquake","Spell_Holy_SenseUndead",
        "Spell_Shadow_Metamorphosis","Ability_Tracking","Ability_Rogue_FindWeakness",
        "inv_tradeskillitem_03","INV_Misc_Fish_28","Racial_Dwarf_FindTreasure",
        "Ability_Stealth","Spell_Holy_PrayerOfHealing","Trade_Mining"}
    local reads,book,rows,active,cast=0,{},{}
    GetNumSpellTabs=function() return 1 end
    GetSpellTabInfo=function() return "",nil,0,table.getn(book) end
    GetSpellName=function(i) return names[book[i]] end
    GetSpellTexture=function(i) reads=reads+1 return "Interface\\Icons\\"..icons[book[i]] end
    GetTrackingTexture=function() return active end
    CastSpellByName=function(name) cast=name end
    CancelTrackingBuff=function() cast="cancel" end
    SetPortraitToTexture=function() error("tracking icon must stay square") end
    UIDropDownMenu_Initialize=function(menu,build) menu.initialize=build end
    local oldValue,oldClose=UIDROPDOWNMENU_MENU_VALUE,CloseDropDownMenus
    local oldShift,oldAlt,oldCtrl=IsShiftKeyDown,IsAltKeyDown,IsControlKeyDown
    local trackingMenu
    CloseDropDownMenus=noop
    UIDropDownMenu_AddButton=function(info,level) table.insert(rows,info) end
    ToggleDropDownMenu=function(_,_,menu) trackingMenu=menu rows={} menu.initialize(1) end
    local function submenu(key)
        rows={}
        UIDROPDOWNMENU_MENU_VALUE=key
        trackingMenu.initialize(2)
    end
    local function click(key) this,arg1=b,key b:GetScript("OnClick")() end
    fire(b,"PLAYER_ENTERING_WORLD")
    assert(not b:IsShown())
    book={1,2,1,3,4,5,6}
    fire(b,"SPELLS_CHANGED")
    assert(b:IsShown() and strfind(icon.tex[1],"WHITE8X8") and reads==6)
    b:GetScript("OnShow")()
    assert(MinimapZoneTextButton.point[4]==b.point[4]+3)
    click("LeftButton")
    assert(cast==names[1])
    active="interface/icons/inv_misc_flower_02.blp"
    fire(b,"MINIMAP_UPDATE_TRACKING")
    assert(strfind(icon.tex[1],icons[1]))
    b:GetScript("OnEnter")()
    assert(strfind(GameTooltip.text,names[1],1,true))
    b:GetScript("OnLeave")()
    click("LeftButton")
    assert(cast==names[2])
    for i=1,10 do fire(b,"PLAYER_AURAS_CHANGED") end
    click("RightButton")
    assert(table.getn(rows)==9 and rows[2].checked and not rows[9].disabled)
    assert(rows[1].isTitle and rows[4].isTitle and rows[8].value=="cycle")
    rows[5].func(rows[5].arg1)
    assert(cast==names[3])
    active=icons[5]
    SlashCmdList.DFUITRACK()
    assert(table.getn(rows)==9 and rows[7].checked and reads==6)
    rows[9].func(rows[9].arg1)
    assert(cast=="cancel")
    click("LeftButton")
    assert(cast==names[1])
    active=icons[2] book={2}
    fire(b,"SPELLS_CHANGED")
    click("LeftButton")
    assert(cast=="cancel")
    active=nil
    fire(b,"PLAYER_AURAS_CHANGED")
    click("RightButton")
    assert(rows[4].disabled)
    book={7,8,9,10,11,12,1,5}
    fire(b,"LEARNED_SPELL_IN_TAB")
    click("RightButton")
    assert(table.getn(rows)==10 and rows[3].text==names[7] and rows[4].text==names[8])
    assert(rows[6].text==names[5] and rows[8].text==names[9])
    active="Interface/Icons/INV_Misc_Herb_03.blp"
    submenu("cycle")
    assert(rows[1].checked and table.getn(rows)==4)
    rows[2].func(rows[2].arg1)
    click("LeftButton") assert(cast==names[7])
    active=icons[8]
    click("LeftButton") assert(cast==names[1])
    submenu("cycle")
    rows[3].func(rows[3].arg1)
    click("LeftButton") assert(cast==names[5])
    submenu("cycle")
    rows[4].func(rows[4].arg1)
    cast=nil
    click("LeftButton")
    assert(not cast and rows[10].value=="custom")
    submenu("custom")
    assert(rows[3].keepShownOnClick and not rows[3].checked)
    rows[3].func(rows[3].arg1)
    click("LeftButton") assert(cast==names[7])
    active=icons[7]
    click("LeftButton") assert(cast=="cancel")
    click("RightButton") assert(rows[3].checked and rows[4].text==names[8])
    rows[4].func(rows[4].arg1) assert(cast==names[8])
    submenu("custom")
    assert(rows[3].checked)
    rows[3].func(rows[3].arg1)
    set("Map","trackCycle","全部追踪")
    IsShiftKeyDown=function() return true end
    IsAltKeyDown,IsControlKeyDown=noop,noop
    click("LeftButton") assert(cast=="cancel")
    cast=nil
    IsAltKeyDown,IsControlKeyDown=IsShiftKeyDown,IsShiftKeyDown
    click("LeftButton") assert(not cast)
    IsShiftKeyDown,IsAltKeyDown,IsControlKeyDown=oldShift,oldAlt,oldCtrl
    active="Interface/Icons/Spell_Nature_MoonGlow"
    book={6}
    fire(b,"SPELLS_CHANGED")
    assert(b:IsShown() and icon.tex[1]==active)
    click("RightButton")
    assert(table.getn(rows)==2 and rows[1].isTitle and not rows[2].disabled)
    active=nil
    fire(b,"MINIMAP_UPDATE_TRACKING")
    assert(not b:IsShown())
    b:GetScript("OnHide")()
    assert(MinimapZoneTextButton.point[4]==zoneX)
    GetNumSpellTabs,GetSpellTabInfo,GetSpellName,GetSpellTexture=oldTabs,oldInfo,oldName,oldTex
    CastSpellByName,CancelTrackingBuff,SetPortraitToTexture=oldCast,oldCancel,oldPortrait
    UIDropDownMenu_Initialize,UIDropDownMenu_AddButton,ToggleDropDownMenu=init,add,open
    UIDROPDOWNMENU_MENU_VALUE,CloseDropDownMenus=oldValue,oldClose
    GameTooltip=oldTooltip
    GetTrackingTexture=noop
    log("PASS: tracking cycle, cancellation, shared menu, cache, status, class spells and auto-hide")
end

do
    local cf=ChatFrame1
    local function wheel(direction,shift)
        IsShiftKeyDown=function() return shift end
        this,arg1=cf,direction
        cf:GetScript("OnMouseWheel")()
    end
    function cf:ScrollUp() self.hit=1 end
    function cf:ScrollToBottom() self.hit=2 end
    set("Chat","shortcuts",true)
    wheel(1,false) assert(cf.hit==1 and ChatTypeInfo.WHISPER.sticky==1)
    wheel(-1,true) assert(cf.hit==2)
    IsShiftKeyDown=noop
    set("Chat","shortcuts",false)
    assert(not cf:GetScript("OnMouseWheel") and ChatTypeInfo.WHISPER.sticky==0)
    function cf:GetFont() return "font",13,"THICKOUTLINE" end
    function cf:SetFont(path,size,flag) assert(path=="font" and size==13) self.flag=flag end
    set("Chat","outline",true) assert(cf.flag=="OUTLINE")
    set("Chat","outline",false) assert(cf.flag=="THICKOUTLINE")
    UIParent:SetHeight(700)
    function ActionButton1:GetTop() return 80 end
    set("Chat","centerInput",true)
    assert(ChatFrameEditBox.point[5]==88 and ChatFrameEditBox.w==340)
    set("Chat","centerInput",false)
    assert(ChatFrameEditBox.w==60)
    set("Chat","chatURLDetect",true)
    set("Chat","richLinks",true)
    set("Chat","chatTimestamps",false)
    local url="https://example.org/a"
    local msg=url.." https://example.org/b {CLINK:quest:ffffff00:123:6:Quest} |Hplayer:Alice|h[Alice]|h"
    assert(cf:AddMessage(msg)==123)
    local mixed=cf.output
    local _,n=string.gsub(mixed,"|Hurl:","")
    assert(n==2 and strfind(mixed,"|Hquest:123:6|h[Quest]|h",1,true),"URLs at start or adjacent not linked")
    cf:AddMessage(mixed)
    assert(cf.output==mixed,"links nested on replay")
    SetItemRef("url:"..url,"","LeftButton")
    assert(DFUI_URLCopyDialog:IsShown() and DFUI_URLCopyEditBox:GetText()==url)
    DFUI_URLCopyEditBox:GetScript("OnEscapePressed")()
    assert(not DFUI_URLCopyDialog:IsShown())
    pfQuest={}
    assert(SetItemRef("quest:123:6","[Quest]","LeftButton")=="quest:123:6")
    pfQuest=nil
    function ChatFrameEditBox:Insert(s) self.link=s end
    IsShiftKeyDown=function() return true end
    SetItemRef("player:Alice:99","[Alice]","LeftButton")
    assert(ChatFrameEditBox.link=="|cffffffff|Hplayer:Alice|h[Alice]|h|r","Shift-click lost player hyperlink")
    IsShiftKeyDown=noop
    log("PASS: mixed URL, quest and player links, copy, delegation and replay")
    log("PASS: chat wheel, sticky whisper, font flags, centered edit box and reset")
end
do
    local scan=DFUI_Libs.libtipscan:GetScanner("actioninfo")
    local line=CreateFrame(nil,scan:GetName().."TextLeft1")
    SPELL_REAGENTS=locale=="zhCN" and "材料：" or "Reagents: "
    line:SetText(SPELL_REAGENTS.."|cfffffffftest|r (1)")
    function scan:NumLines() return 1 end
    local macro="#showtooltip blink"
    GetMacroInfo=function(i) if i==1 then return "macro",nil,macro end end
    HasAction=function(slot) return slot==1 end
    GetActionText=function() return "macro" end
    GetActionTexture=function() return "default" end
    IsConsumableAction=noop
    ActionButton_GetPagedID=function() return 1 end
    DFUI_Libs.libspell.GetSpellIndex=function(s,name) if name=="blink" then return 2,"spell" end end
    GetSpellTexture=function() return "blinkIcon" end
    set("Bars","macroIcons",true) set("Bars","reagentCount",true)
    local f=find("modules/bars/actioninfo.lua","UPDATE_MACROS")
    tick(f)
    local data=N.Actions.buttons[ActionButton1]
    assert(ActionButton1Icon.icon=="blinkIcon" and data.count.text==2)
    ActionButton1Icon:SetTexture("default")
    assert(rawget(f,"ACTIONBAR_SHOWGRID"),"macro icons must refresh when the action grid opens")
    fire(f,"ACTIONBAR_SHOWGRID") tick(f)
    assert(ActionButton1Icon.icon=="blinkIcon")
    macro="/cast unknown"
    fire(f,"UPDATE_MACROS") tick(f)
    assert(ActionButton1Icon.icon=="default")
    GetContainerItemInfo=function() return "icon",7 end
    fire(f,"BAG_UPDATE") tick(f)
    assert(data.count.text==7)
    local slots,reads=GetContainerNumSlots,0
    GetContainerNumSlots=function(id) reads=reads+1 return slots(id) end
    line:SetText("ordinary action")
    fire(f,"ACTIONBAR_SLOT_CHANGED",1) tick(f)
    for i=1,20 do fire(f,"BAG_UPDATE") end
    tick(f)
    assert(reads==0 and not data.count:IsShown())
    line:SetText(SPELL_REAGENTS.."test")
    fire(f,"ACTIONBAR_SLOT_CHANGED",1) tick(f)
    assert(reads==5 and data.count.text==7 and data.count:IsShown())
    GetContainerNumSlots=slots
    set("Bars","reagentCount",false) tick(f)
    assert(not data.count:IsShown())
    log("PASS: macro icon resolution and fallback, localized reagent text, bag updates and disable")
end

do
    local messages=0
    function DEFAULT_CHAT_FRAME:AddMessage(msg) messages=messages+1 end
    DFUI.errors.Clear()
    set("Errors","hideErrors",true)
    DFUI.errors._handler("offline error")
    assert(messages==0 and table.getn(DFUI.errors.list)==1)
    set("Errors","hideErrors",false)
    DFUI.errors._handler("offline error")
    assert(messages==1 and DFUI.errors.list[1].n==2)
    local canceled,stand=0,0
    GetPlayerBuffTexture=function(i) if i==0 then return "mount" end end
    local scan=DFUI_Libs.libtipscan:GetScanner("DFUIAssistDismount")
    function scan:NumLines() return 1 end
    CreateFrame(nil,scan:GetName().."TextLeft1"):SetText(locale=="zhCN" and "速度提高60%" or "Increases speed by 60%")
    CancelPlayerBuff=function(i) assert(i==0) canceled=canceled+1 end
    DoEmote=function(s) assert(s=="stand") stand=stand+1 end
    local taxi=DFUI.Assist.modules.autoDismount.events.TAXIMAP_OPENED
    local up=DFUI.Assist.modules.autoStand.events.UI_ERROR_MESSAGE
    arg1="standing" taxi() up()
    N.external[23]=true taxi() up() N.external[23]=nil
    assert(canceled==1 and stand==1)
    log("PASS: error mute, diagnostic count, taxi dismount, stand and legacy ownership")
end
do
    local hp,max=UnitHealth,UnitHealthMax
    UnitHealth=function() return 50 end UnitHealthMax=function() return 100 end
    local lib=DFUI.libhealth
    local a,b,found=lib:GetUnitHealth("party1")
    assert(not found and a==50 and b==100)
    lib:GetDB()[UnitName("party1")..":60"]={800,lib.REQ_CONF}
    a,b,found=lib:GetUnitHealth("party1")
    assert(found and a==400 and b==800)
    UnitHealth,UnitHealthMax=hp,max
    local lines={}
    GetGuildInfo=function() return "Guild","Rank" end
    local oldUpdate,oldCount,oldBar=GameTooltip:GetScript("OnUpdate"),GameTooltip.NumLines,GameTooltipStatusBar
    local calls=0
    GameTooltip:SetScript("OnUpdate",function() calls=calls+1 end)
    GameTooltipStatusBar=track(CreateFrame())
    GameTooltipStatusBar.GetStatusBarColor=GameTooltipStatusBar.GetVertexColor
    GameTooltipStatusBar.SetStatusBarColor=GameTooltipStatusBar.SetVertexColor
    function GameTooltip:NumLines() return table.getn(lines)+1 end
    function GameTooltip:AddLine(text)
        table.insert(lines,text)
        local line=CreateFrame(nil,"GameTooltipTextLeft"..self:NumLines())
        line:SetText(text)
    end
    function GameTooltip:SetUnit(u) GameTooltipTextLeft1:SetText(UnitName(u)) return 123 end
    runModule("Tooltip")
    set("Tooltip","unitDetails",true)
    assert(GameTooltip:SetUnit("player")==123 and lines[2]=="Guild  Rank" and lines[3]=="生命 500 / 1000")
    UnitHealth=function() return 350 end
    local update=GameTooltip:GetScript("OnUpdate")
    assert(update,"live tooltip updater missing")
    update()
    assert(calls==1 and GameTooltipTextLeft4:GetText()=="生命 350 / 1000" and table.getn(lines)==3)
    GameTooltipTextLeft4:SetText("another addon")
    update()
    assert(GameTooltipTextLeft4:GetText()=="another addon")
    UnitHealth=hp
    -- World mouseover enters OnShow without a Lua SetUnit call. Layout must
    -- run once after the last extra line, even if Show re-enters OnShow.
    local oldName,oldExists,oldPlayer,oldShow=UnitName,UnitExists,UnitIsPlayer,GameTooltip.Show
    UnitName=function(u) return oldName(u=="mouseover" and "player" or u) end
    UnitExists=function(u) return oldExists(u=="mouseover" and "player" or u) end
    UnitIsPlayer=function(u) return oldPlayer(u=="mouseover" and "player" or u) end
    local onShow=GameTooltip:GetScript("OnShow")
    local measured
    function GameTooltip:Show()
        assert(not measured,"duplicate tooltip refresh")
        measured=self:NumLines()
        onShow()
    end
    lines={}
    GameTooltipTextLeft1:SetText(UnitName("mouseover"))
    onShow()
    assert(measured==4 and GameTooltip:NumLines()==measured,"mouseover lines outside tooltip")
    lines={}
    GameTooltipTextLeft1:SetText("unrelated item")
    onShow()
    assert(not next(lines))
    UnitName,UnitExists,UnitIsPlayer,GameTooltip.Show=oldName,oldExists,oldPlayer,oldShow
    set("Tooltip","unitDetails",false)
    lines={} GameTooltip:SetUnit("player")
    assert(not next(lines))
    GameTooltip:SetScript("OnUpdate",oldUpdate)
    GameTooltip.NumLines,GameTooltipStatusBar=oldCount,oldBar
    log("PASS: health fallback, tooltip class, guild, rank, live HP, existing scripts and reused lines")
end
do
    local f=find("Items","PLAYERBANKSLOTS_CHANGED")
    TempEnchant1:Hide()
    local bag=track(CreateFrame(nil,"ContainerFrame1Item1"))
    function bag:GetID() return 1 end
    local icon=CreateFrame(nil,"ContainerFrame1Item1IconTexture")
    function icon:IsDesaturated() return self.gray end
    function icon:SetDesaturated(gray) self.gray=gray end
    local q=3
    GetItemInfo=function() return "test",nil,q end
    GetItemQualityColor=function() return .2,.3,1 end
    set("Items","bagSearch",true) set("Items","qualityBorders",true)
    DFUIItemSearch:SetText("xxx") tick(f)
    assert(DFUIItemSearch:IsShown() and bag.alpha==.2 and icon.gray and bag.last:IsShown())
    local oldPaper,oldSlot,getQuality=PaperDollFrame,CharacterHeadSlot,GetInventoryItemQuality
    PaperDollFrame,CharacterHeadSlot=CreateFrame(),track(CreateFrame())
    function GetInventoryItemQuality(unit,slot) if slot==1 then return 3 end end
    tick(f)
    assert(CharacterHeadSlot.last and CharacterHeadSlot.last:IsShown(),"native paper doll missing quality colour")
    PaperDollFrame.dfEquipment={}
    tick(f)
    assert(not CharacterHeadSlot.last:IsShown(),"duplicate paper doll border")
    PaperDollFrame,CharacterHeadSlot,GetInventoryItemQuality=oldPaper,oldSlot,getQuality
    DFUIItemSearch:SetText("TEST") q=1 tick(f)
    assert(bag.alpha==1 and not icon.gray and not bag.last:IsShown())
    DFUIItemSearch:SetText("xxx") tick(f)
    ContainerFrame1:Hide() tick(f)
    assert(not DFUIItemSearch:IsShown() and bag.alpha==1 and not icon.gray)
    ContainerFrame1:Show()
    make("BankFrame ContainerFrame2")
    function ContainerFrame2:GetID() return -2 end
    local key=track(CreateFrame(nil,"ContainerFrame2Item1"))
    function key:GetID() return 1 end
    local bank=track(CreateFrame(nil,"BankFrameItem1"))
    key:SetAlpha(.75) bank:SetAlpha(.6)
    local getLink=GetContainerItemLink
    GetContainerItemLink=function(bag,slot)
        if bag==-1 then return "|Hitem:20:0:0:0|h[Bank]|h" end
        if bag==-2 then return "|Hitem:21:0:0:0|h[Key]|h" end
        return getLink(bag,slot)
    end
    DFUIItemSearch:SetText("key") tick(f)
    assert(key.alpha==.75 and bank.alpha<.2)
    DFUIItemSearch:SetText("bank") tick(f)
    assert(bank.alpha==.6 and key.alpha<.2)
    assert(DFUIItemSearch:GetScript("OnTabPressed") and DFUIItemSearch.clearButton,"no tab or click to clear bag filter")
    DFUIItemSearch:GetScript("OnTabPressed")() tick(f)
    assert(key.alpha==.75 and bank.alpha==.6 and DFUIItemSearch.text=="")
    DFUIItemSearch:SetText("nomatch") tick(f)
    DFUIItemSearch.clearButton:GetScript("OnClick")() tick(f)
    assert(key.alpha==.75 and bank.alpha==.6 and not icon.gray)
    BankFrame:Hide() ContainerFrame2:Hide() GetContainerItemLink=getLink
    log("PASS: simultaneous bags, keyring, bank, Tab and click clear, original alpha restore")
    this=bag
    function bag:GetParent() return ContainerFrame1 end
    local free,cursor,traded,auctioned=nil,false,0,0
    TradeFrame=CreateFrame() AuctionFrame:Hide()
    TradeFrame_GetAvailableSlot=function() return free end
    CursorHasItem=function() return cursor end
    PickupContainerItem=function(b,i) assert(b==0 and i==1) cursor=true end
    ClickTradeButton=function(i) assert(i==3 and cursor) traded=traded+1 cursor=false end
    ClearCursor=function() cursor=false end
    ContainerFrameItemButton_OnClick("RightButton")
    assert(not cursor and traded==0)
    free=3 ContainerFrameItemButton_OnClick("RightButton")
    assert(not cursor and traded==1)
    TradeFrame:Hide() AuctionFrame:Show() AuctionFrameBrowse:Hide()
    AuctionFrameAuctions=CreateFrame() AuctionsItemButton=CreateFrame()
    function AuctionsItemButton:Click() assert(cursor) auctioned=auctioned+1 end
    ContainerFrameItemButton_OnClick("RightButton")
    assert(auctioned==1 and not cursor)
    local hints=0
    function GameTooltip:AddLine(text) if strfind(text,"Shift") then hints=hints+1 end end
    GameTooltip:SetBagItem(0,1)
    assert(hints==1,"missing Shift help for auction bag clicks")
    log("PASS: bag search restore, border clearing, trade full/free, auction placement and Shift hint")
end

GetScreenWidth=function() return 1024 end GetScreenHeight=function() return 768 end
do
    for k in string.gfind("2HWEAPON BODY CHEST CLOAK FEET FINGER HAND HEAD HOLDABLE LEGS NECK RANGED RELIC ROBE SHIELD SHOULDER TABARD TRINKET WAIST WEAPON WEAPONMAINHAND WEAPONOFFHAND WRIST","%S+") do _G["INVTYPE_"..k]=k end
    make("ShoppingTooltip1 ShoppingTooltip2 ShoppingTooltip1TextLeft1 ShoppingTooltip2TextLeft1")
    for _,tip in ipairs({ShoppingTooltip1,ShoppingTooltip2}) do
        tip.NumLines=function() return 0 end
        tip.SetInventoryItem=function(s,u,id) s.id=id return not s.empty end
    end
    GetInventorySlotInfo=function(s) return s end
    db.ItemCompare.enableItemCompare=false
    runModule("ItemCompare")
    set("ItemCompare","enableItemCompare",true)
    local checker=frames[table.getn(frames)]
    assert(checker.source=="ItemCompare","item comparison cannot be enabled after login")
    IsShiftKeyDown=function() return true end
    for item,pair in pairs({FINGER={"Finger0Slot","Finger1Slot"},TRINKET={"Trinket0Slot","Trinket1Slot"},WEAPON={"MainHandSlot","SecondaryHandSlot"}}) do
        GameTooltipTextLeft1:SetText(item)
        tick(checker)
        assert(ShoppingTooltip1.id==pair[1] and ShoppingTooltip2.id==pair[2])
    end
    IsShiftKeyDown=noop tick(checker)
    assert(not ShoppingTooltip1:IsShown() and not ShoppingTooltip2:IsShown() and GameTooltip:IsShown())
    make("AtlasLootTooltip AtlasLootTooltip2 AtlasLootTooltipTextLeft1 AtlasLootTooltip2TextLeft1")
    function AtlasLootTooltip:NumLines() return 1 end
    AtlasLootTooltip2.NumLines=AtlasLootTooltip.NumLines
    AtlasLootTooltipTextLeft1:SetText("FINGER")
    AtlasLootTooltip2TextLeft1:SetText("TRINKET")
    GameTooltip:Hide()
    AtlasLootTooltip2:Hide()
    IsShiftKeyDown=function() return true end
    tick(checker)
    assert(ShoppingTooltip1:IsShown() and ShoppingTooltip1.point[2]==AtlasLootTooltip,"no AtlasLoot comparison")
    AtlasLootTooltip:Hide()
    AtlasLootTooltip2:Show()
    ShoppingTooltip1.empty=true
    tick(checker)
    assert(not ShoppingTooltip1:IsShown() and ShoppingTooltip2:IsShown())
    assert(ShoppingTooltip2.id=="Trinket1Slot" and ShoppingTooltip2.point[2]==AtlasLootTooltip2)
    AtlasLootTooltip2:Hide() tick(checker)
    assert(not ShoppingTooltip2:IsShown())
    GameTooltip:Show() IsShiftKeyDown=noop
    set("ItemCompare","enableItemCompare",false)
    assert(not checker:IsShown())
    log("PASS: enable comparison after login, two slots, AtlasLoot, empty slot, Shift release and disable")
end
do
    CooldownFrame_SetTimer=noop
    db.Cooldowns.showText=false
    runModule("Cooldowns")
    set("Cooldowns","showText",true)
    local cd=CreateFrame()
    function cd:GetParent() return ActionButton1 end
    CooldownFrame_SetTimer(cd,GetTime(),30,1)
    assert(cd.cdText and cd.cdText:IsShown(),"cooldown disabled on login never enabled")
    tick(cd.cdText)
    assert(cd.cdText.text.text)
    set("Cooldowns","showText",false)
    assert(not cd.cdText:IsShown())
    CooldownFrame_SetTimer(cd,0,0,0)
    set("Cooldowns","showText",true)
    assert(not cd.cdText:IsShown(),"stale canceled cooldown")
    CooldownFrame_SetTimer(cd,GetTime(),1.5,1)
    assert(not cd.cdText:IsShown())
    cd.noCooldownCount=true
    CooldownFrame_SetTimer(cd,GetTime(),25,1)
    set("Cooldowns","showText",true)
    assert(not cd.cdText:IsShown())
    local mode,prior=db.Nameplates.renderMode,DFUI.Plates.active
    db.Nameplates.renderMode="full"
    DFUI.Plates.active=DFUI.Plates:Read({dfui={useSharedTimers="1"},appearance={cd={blizzard="1",font_size_blizz="19",dynamicsize="0"}}})
    local shared=dofile("tests/plate_trace.lua")(DFUI.Plates.active.config)
    DFUI.Plates.active.config=shared
    cd.noCooldownCount=nil
    cd.dfuiSource="blizzard"
    CooldownFrame_SetTimer(cd,GetTime(),30,1)
    assert(cd.cdText:IsShown() and cd.cdText.text.dfSize==19)
    shared.totalThreshold=31
    DFUI_Libs.libnameplate.refreshTimers()
    assert(not cd.cdText:IsShown(),"shared threshold must apply to Blizzard cooldowns")
    shared.totalThreshold=30
    DFUI_Libs.libnameplate.refreshTimers()
    assert(cd.cdText:IsShown(),"threshold is inclusive")
    shared.blizzardText=false
    DFUI_Libs.libnameplate.refreshTimers()
    assert(not cd.cdText:IsShown())
    CooldownFrame_SetTimer(cd,0,0,0)
    cd.dfuiSource="foreign"
    local opacity=.45
    function cd:GetAlpha() return opacity end
    function cd:SetAlpha(v) opacity=v end
    shared.foreignText,shared.foreignSize,shared.hideForeignSwipe=true,21,true
    CooldownFrame_SetTimer(cd,GetTime(),29,1)
    assert(not cd.cdText:IsShown() and opacity==.45)
    CooldownFrame_SetTimer(cd,GetTime(),35,1)
    assert(cd.cdText:IsShown() and cd.cdText.text.dfSize==21 and opacity==0)
    shared.foreignText=false
    DFUI_Libs.libnameplate.refreshTimers()
    assert(not cd.cdText:IsShown() and opacity==.45)
    CooldownFrame_SetTimer(cd,0,0,0)
    db.Nameplates.renderMode,DFUI.Plates.active=mode,prior
    log("PASS: cooldown enable after login, cancel, GCD, aura exclusion, shared style")
end
do
    make("MultiBarRight MainMenuBarBackpackButton")
    DFUI.PWB_Panel=nil
    DFUI_FRAMEPOS={MultiBarRight={point="RIGHT",ox=0,oy=-16},DFUI_TrackBtn={point="TOPRIGHT",ox=-301,oy=-50}}
    runModule("Frames")
    fire(find("Frames","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
    for _,frame in ipairs({PlayerFrame,TargetFrame,MultiBarRight,MainMenuBarBackpackButton}) do
        assert(frame:GetScript("OnDragStart") and frame:GetScript("OnDragStop"))
    end
    assert(MultiBarRight.point[1]=="RIGHT" and MultiBarRight.point[5]==-16)
    assert(DFUI_TrackBtn.point[2]==UIParent and DFUI_TrackBtn.point[4]==-301 and DFUI_TrackBtn.point[5]==-50)
    local moved=0
    function PlayerFrame:StartMoving() moved=moved+1 end
    IsAltKeyDown=noop IsControlKeyDown=noop
    PlayerFrame:GetScript("OnDragStart")()
    IsAltKeyDown=function() return true end
    IsControlKeyDown=IsAltKeyDown IsShiftKeyDown=IsAltKeyDown
    PlayerFrame:GetScript("OnDragStart")()
    assert(moved==1)
    log("PASS: movable frame registration, modifier guard and right bar anchor restore")
end

do
    local base=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=base(kind,name,parent,template)
        function f:GetNormalTexture() return base() end
        f.GetPushedTexture=f.GetNormalTexture
        f.GetHighlightTexture=f.GetNormalTexture
        f.GetCheckedTexture=f.GetNormalTexture
        function f:CreateTexture(key) return track(base(nil,key)) end
        function f:SetScale(v) self.scale=v end
        return f
    end
    make("MainMenuBar MainMenuBarArtFrame PetActionBarFrame SlidingActionBarTexture0 SlidingActionBarTexture1 BonusActionBarTexture0 BonusActionBarTexture1 ShapeshiftBarLeft ShapeshiftBarMiddle ShapeshiftBarRight ShapeshiftBarFrame ActionBarDownButton ActionBarUpButton MainMenuBarPageNumber MultiBarBottomLeft MultiBarBottomRight MultiBarLeft BonusActionBarFrame")
    for _,prefix in ipairs({"Action","BonusAction","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","Shapeshift","PetAction"}) do
        for i=1,12 do
            local name=prefix.."Button"..i
            make(name.." "..name.."Icon "..name.."HotKey "..name.."Name "..name.."NormalTexture")
            _G[name].DFUI_BorderOverlay=false
        end
    end
    UIPARENT_MANAGED_FRAME_POSITIONS={}
    GetBindingKey=noop
    runModule("Bars")
    fire(find("Bars","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
    assert(ActionButton1.point[2]==DFUI.mainBar)
    set("Bars","showGryphoon",false)
    set("Bars","mainBarBG",false)
    assert(not DFUI_LeftGryphon:IsShown() and not DFUI_RightGryphon:IsShown())
    assert(not DFUI.actionBarBGleft:IsShown() and not DFUI.actionBarBGright:IsShown())
    set("Bars","showGryphoon",true)
    assert(DFUI_LeftGryphon:IsShown() and DFUI_RightGryphon:IsShown())
    set("Bars","altGryphoon",true)
    assert(strfind(DFUI_RightGryphon.tex[1],"altGyph"))
    UnitFactionGroup=function() return "Horde" end
    set("Bars","altGryphoon",false)
    assert(strfind(DFUI_RightGryphon.tex[1],"WyvernNew"))
    set("Bars","altGryphoon",true)
    assert(strfind(DFUI_LeftGryphon.tex[1],"altWyv"))
    log("PASS: action bar anchor, floating layout and faction decorations")
    make("MainMenuBarBackpackButton MainMenuBarBackpackButtonNormalTexture CharacterBag0Slot CharacterBag1Slot CharacterBag2Slot CharacterBag3Slot KeyRingButton")
    for i=0,3 do
        make("CharacterBag"..i.."SlotIconTexture")
        _G["CharacterBag"..i.."Slot"].Border=false
    end
    KeyRingButton.Icon=false KeyRingButton.Border=false
    MainMenuBarBackpackButton.Border=false
    MainMenuBarBackpackButton.FreeSlotsText=false
    MainMenuBar_UpdateKeyRing=function() KeyRingButton:Show() end
    NUM_BAG_SLOTS=4
    SetItemButtonTexture=noop ContainerIDToInventoryID=noop GetInventoryItemTexture=noop
    HasKey=function() return true end
    runModule("Bags")
    fire(find("Bags","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
    do
        local refresh=find("Bags","BAG_UPDATE")
        local texture,icons=GetInventoryItemTexture,0
        GetInventoryItemTexture=function() icons=icons+1 end
        for i=1,20 do fire(refresh,"BAG_UPDATE") end
        assert(icons==0)
        tick(refresh)
        assert(icons==4 and not refresh:IsShown())
        GetInventoryItemTexture=texture
        local info,reads=GetContainerItemInfo,0
        GetContainerItemInfo=function() reads=reads+1 end
        set("Bags","freeSlots",true)
        local text=MainMenuBarBackpackButton.FreeSlotsText
        assert(reads==1 and text.text=="1 / 1")
        DFUI.Inventory:UpdateFreeSlots({{}, {}, free=1})
        assert(reads==1 and text.text=="1 / 2")
        set("Bags","freeSlots",false)
        fire(refresh,"BAG_UPDATE") tick(refresh)
        assert(reads==1 and not text:IsShown())
        GetContainerItemInfo=info
        set("Bags","freeSlots",true)
        log("PASS: bag icon batching, shared capacity and hidden counter")
    end
    set("Bags","toggleBags",true)
    set("Bags","showBags",true)
    assert(MainMenuBarBackpackButton:IsShown() and CharacterBag3Slot:IsShown() and KeyRingButton:IsShown())
    DFUI.bagToggleButton:GetScript("OnClick")()
    assert(MainMenuBarBackpackButton:IsShown() and not CharacterBag3Slot:IsShown() and not DFUI.Inventory:BarExpanded())
    DFUI.bagToggleButton:GetScript("OnClick")()
    assert(CharacterBag3Slot:IsShown() and DFUI.Inventory:BarExpanded())
    MainMenuBar_UpdateKeyRing()
    assert(KeyRingButton:IsShown(),"keyring incorrectly hidden")
    set("Bags","showBags",false)
    MainMenuBar_UpdateKeyRing()
    assert(not MainMenuBarBackpackButton:IsShown() and not CharacterBag0Slot:IsShown() and not KeyRingButton:IsShown())
    make("CharacterMicroButton SpellbookMicroButton TalentMicroButton QuestLogMicroButton SocialsMicroButton WorldMapMicroButton MainMenuMicroButton HelpMicroButton FramerateLabel FramerateText")
    runModule("Micro")
    set("Micro","microScale",.85)
    assert(DFUI.microMenuContainer.scale==.85 and not MainMenuBarBackpackButton:IsShown())
    set("Bags","showToggle",true)
    assert(not DFUI.bagToggleButton:IsShown())
    set("Bags","showToggle",false)
    set("Bags","showBags",true)
    assert(not DFUI.bagToggleButton:IsShown())
    set("Micro","microSpacing",4)
    assert(not DFUIEBCMicroButton:IsShown() and not DFUILFTMicroButton:IsShown() and not DFUIPvPMicroButton:IsShown(),"unavailable client buttons visible")
    assert(DFUI.microMenuContainer.w==8*24)
    local added=0
    LFT_Toggle=function() added=added+1 end
    ShowTWBGQueueMenu=LFT_Toggle
    ShowEBCMinimapDropdown=LFT_Toggle EBCMinimapDropdown=CreateFrame()
    fire(find("Micro","ADDON_LOADED"),"ADDON_LOADED")
    assert(DFUI.microMenuContainer.w==11*24)
    for _,b in ipairs({DFUIEBCMicroButton,DFUILFTMicroButton,DFUIPvPMicroButton}) do
        assert(b:IsShown()) b:GetScript("OnClick")()
    end
    assert(added==3)
    log("PASS: backpack, bag slots, keyring and independent micro menu scaling")
end

do
    local driver=find("Raid","UNIT_COMBAT")
    local now=200
    GetTime=function() return now end
    tick(driver)
    local b=DFUI.Raid.cells[1]
    assert(rawget(driver,"PARTY_LEADER_CHANGED") and rawget(driver,"PARTY_LOOT_METHOD_CHANGED"))
    assert(rawget(driver,"UNIT_AURASTATE"))
    fire(driver,"UNIT_AURASTATE",b.unit)
    assert(DFUI.Raid.dirty[b])
    DFUI.Raid.dirty[b]=nil
    fire(driver,"UNIT_AURASTATE",nil)
    assert(DFUI.Raid.dirty[b])
    arg2,arg4="WOUND",45
    fire(driver,"UNIT_COMBAT",b.unit)
    assert(b.flash.text=="-45")
    arg2,arg4="HEAL",75
    fire(driver,"UNIT_COMBAT",b.unit)
    assert(b.flash.text=="+75")
    arg2,arg4="MISS",0
    fire(driver,"UNIT_COMBAT",b.unit)
    assert(b.flash.text==(locale=="zhCN" and "未命中" or "Miss"),"zero damage miss feedback ignored")
    now=201 tick(driver)
    assert(b.flash.text=="" and not next(DFUI.Raid.feedback))
    log("PASS: raid combat event damage, heal, miss, fade and clearing")
    do
        local debuff=UnitDebuff
        UnitDebuff=function(u,i) if u==b.unit and i==1 then return "icon",1,"Curse" end end
        fire(driver,"UNIT_AURA",b.unit)
        tick(driver)
        assert(b.dispel:IsShown(),"raid dispel waited for the fallback sweep")
        UnitDebuff=debuff
        fire(driver,"UNIT_AURA",b.unit)
        tick(driver)
        assert(not b.dispel:IsShown(),"stale dispel after aura removal")
    end

    -- Optional replay with fixed resource values. Report time, never gate on host speed.
    if arg and arg[2]=="raid-bench" then
        local units={}
        for i=1,40 do units[i]="raid"..i end
        local function replay()
            for frame=1,120 do
                now=now+.016
                for i=1,40 do
                    fire(driver,"UNIT_HEALTH",units[i])
                    fire(driver,"UNIT_MANA",units[i])
                    fire(driver,"UNIT_HEALTH",units[i])
                end
                this,arg1=driver,.016
                driver:GetScript("OnUpdate")()
            end
        end
        replay()
        collectgarbage()
        local started=os.clock()
        replay()
        log("Raid replay (14400 events, 120 frames), ms",1000*(os.clock()-started))
    end

    local R=DFUI.Raid
    local update,rename,health,same=R.Update,DFUI.Typography.RaidName,UnitHealth,UnitIsUnit
    local calls,labels,value=0,0,500
    function R:Update(cell) calls=calls+1 update(self,cell) end
    DFUI.Typography.RaidName=function(fs,name,flag,width)
        labels=labels+1
        rename(fs,name,flag,width)
    end
    UnitHealth=function(u) if u==b.unit then return value end return health(u) end
    -- No tick between the hit, recovery, death and resurrection.
    do
        local dead,maxHealth=UnitIsDeadOrGhost,UnitHealthMax
        UnitHealthMax=function(u) if u==b.unit then return 1000 end return maxHealth(u) end
        for _,hp in ipairs({800,150,650}) do
            value=hp
            fire(driver,"UNIT_HEALTH",b.unit)
            assert(b.hp.val==hp,"raid health waited for OnUpdate")
        end
        UnitIsDeadOrGhost=function(u) return u==b.unit end
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(b.status and b.hp.val==0 and b.flash.text=="","stale live raid cell")
        UnitIsDeadOrGhost=dead
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(not b.status and b.hp.val==650,"stale dead raid cell")
        UnitHealthMax=maxHealth
        calls,labels=0,0
    end
    for i=1,20 do
        value=500-i
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(b.hp.val==value)
        fire(driver,"UNIT_MANA",b.unit)
    end
    fire(driver,"UNIT_MAXHEALTH","raid2")
    assert(calls==41 and b.hp.val==480)
    tick(driver)
    assert(calls==41 and labels<=20)
    -- Recover a recursive update, then prove an error cannot lock this cell.
    do
        local read,nested=UnitHealth,false
        UnitHealth=function(u)
            if u~=b.unit then return read(u) end
            if not nested then
                nested=true
                fire(driver,"UNIT_HEALTH",u)
                return 300
            end
            return 480
        end
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(nested and R.pending[b])
        tick(driver)
        assert(b.hp.val==480 and not next(R.pending))
        UnitHealth=function() error("raid health fixture") end
        assert(not pcall(fire,driver,"UNIT_HEALTH",b.unit))
        UnitHealth=read
        value=350
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(b.hp.val==350 and not b.updating)
    end
    calls,labels=0,0
    fire(driver,"UNIT_ENERGY",b.unit)
    assert(calls==1 and labels==0)
    tick(driver)
    assert(calls==1 and labels==0)
    calls=0
    UnitIsUnit=function(u,v) return u==b.unit and v=="target" end
    fire(driver,"PLAYER_TARGET_CHANGED")
    assert(b.targeted)
    UnitIsUnit=same
    fire(driver,"PLAYER_TARGET_CHANGED")
    fire(driver,"RAID_TARGET_UPDATE")
    assert(not b.targeted and calls==0)
    fire(driver,"UNIT_HEALTH",b.unit)
    assert(calls==1)
    calls=0
    for i=1,8 do fire(driver,"RAID_ROSTER_UPDATE") end
    tick(driver)
    assert(calls==40 and labels==40 and not next(R.pending))
    R.Update,DFUI.Typography.RaidName,UnitHealth=update,rename,health
    log("PASS: immediate raid health, death, resurrection, resources, label reuse, targeting and roster invalidation")
end

do
    local now,cancelled=100,nil
    local buffs={11,22,33,44,55,66}
    local debuffs={70,71,72}
    local seconds={[11]=0,[22]=90,[33]=91,[44]=12,[55]=20,[66]=3600,[70]=0,[71]=900,[72]=8}
    GetTime=function() return now end
    GetPlayerBuff=function(slot,filter)
        local list=filter=="HELPFUL" and buffs or debuffs
        local id=list[slot+1]
        return id or -1,id==55 and 1 or 0
    end
    GetPlayerBuffTexture=function(id) return "icon"..id end
    GetPlayerBuffTimeLeft=function(id) return seconds[id] end
    GetPlayerBuffApplications=function() return 1 end
    GetPlayerBuffDispelType=function() return "Magic" end
    GetWeaponEnchantInfo=noop
    CooldownFrame_SetTimer=noop
    CancelPlayerBuff=function(id) cancelled=id end
    local scan=DFUI_Libs.libtipscan.GetScanner
    DFUI_Libs.libtipscan.GetScanner=function() return {SetPlayerBuff=noop,GetLine=noop} end
    do
        local get,hidden=DFUI.GetTempDB,DFUI.raidHidesParty
        DFUI.raidHidesParty=false
        local calls={}
        DFUI.GetTempDB=function(self,mod,key)
            if mod=="Auras" then calls[key]=(calls[key] or 0)+1 end
            return get(self,mod,key)
        end
        runModule("Auras")
        for _,unit in ipairs({"player","target","pet","party"}) do
            local key=unit.."AuraSize"
            assert(calls[key]==1,unit.." initial aura refresh count "..tostring(calls[key]))
            DFUI:TriggerCallback("Auras_"..unit.."ShowBuffTimer_changed",true)
            assert(calls[key]==2,unit.." timer callback was not restored")
            DFUI:TriggerCallback("Auras_"..key.."_changed",20)
            assert(calls[key]==3,unit.." layout callback was not restored")
        end
        assert(calls.buffBarFrameSpacing==2)
        DFUI:TriggerCallback("Auras_buffBarPerRow_changed",8)
        assert(calls.buffBarFrameSpacing==3)
        DFUI.GetTempDB,DFUI.raidHidesParty=get,hidden
        log("PASS: single startup aura paint per unit group, immediate live callbacks")
    end
    do
        local f=find("Auras","UNIT_AURA")
        local hidden,buff,exists=DFUI.raidHidesParty,UnitBuff,UnitExists
        local reads,other,snaps=0,0,0
        DFUI.raidHidesParty=false
        UnitExists=function(u) return true,u end
        do
            local icon,otherIcon
            for _,btn in ipairs(frames) do
                if rawget(btn,"debuffIndex")==1 then
                    if btn.parentUnit=="party2" then icon=btn end
                    if btn.parentUnit=="party1" then otherIcon=btn end
                end
            end
            assert(icon and otherIcon)
            local tooltip=scan(DFUI_Libs.libtipscan,"libdebuff")
            local lines=rawget(tooltip,"NumLines")
            tooltip.NumLines=function() return 0 end
            local debuff=UnitDebuff
            UnitDebuff=function(u,i) if u=="party2" and i==1 then return "icon",2,"Curse" end end
            fire(DFUI_Libs.libdebuff,"UNIT_AURA","party2")
            fire(f,"UNIT_AURA","party2")
            assert(icon:IsShown() and not otherIcon:IsShown(),"missing party debuff in event")
            UnitDebuff=debuff
            fire(DFUI_Libs.libdebuff,"UNIT_AURA","party2")
            fire(f,"UNIT_AURA","party2")
            assert(not icon:IsShown() and not icon.timerStart,"stale party debuff after dispel")
            tooltip.NumLines=lines
        end
        UnitBuff=function(u,i)
            if i==1 then snaps=snaps+1 end
            if i==16 then
                if u=="party2" then reads=reads+1 else other=other+1 end
            end
        end
        for i=1,10 do fire(f,"UNIT_AURA","party2") end
        assert(snaps==20 and reads==10 and other==0 and not f:GetScript("OnUpdate"),
            "party aura snapshot and draw must complete in the event")
        fire(f,"UNIT_AURA","party2")
        fire(f,"RAID_ROSTER_UPDATE")
        assert(reads==12 and other==3 and not f:GetScript("OnUpdate"))
        -- No GUID on an unmodified client: count only the display passes.
        do
            local unit,read=UnitExists,UnitBuff
            local paints=0
            UnitExists=function(u) return string.find(u,"^party%d$")~=nil end
            UnitBuff=function(u,i)
                if i==16 and string.find(u,"^party%d$") then paints=paints+1 end
            end
            fire(f,"PARTY_MEMBERS_CHANGED")
            assert(paints==4)
            fire(f,"PLAYER_LEAVING_WORLD")
            fire(f,"RAID_ROSTER_UPDATE")
            assert(not f:GetScript("OnUpdate") and paints==4)
            fire(f,"PLAYER_ENTERING_WORLD")
            assert(paints==8)
            fire(f,"PARTY_MEMBERS_CHANGED")
            assert(paints==12)
            fire(f,"RAID_ROSTER_UPDATE")
            assert(paints==16)
            fire(f,"UNIT_AURA","party2")
            assert(paints==17 and not f:GetScript("OnUpdate"))
            paints=0
            local nested
            UnitBuff=function(u,i)
                if i==16 and string.find(u,"^party%d$") then
                    paints=paints+1
                    if not nested then
                        nested=u
                        fire(f,"UNIT_AURA",u)
                    end
                end
            end
            fire(f,"UNIT_AURA","party1")
            fire(f,"UNIT_AURA","party2")
            assert(paints==2 and f:GetScript("OnUpdate"),"party aura update lost during a paint")
            tick(f)
            assert(paints==3 and not f:GetScript("OnUpdate"))
            UnitExists,UnitBuff=unit,read
            log("PASS: immediate party aura changes, roster refresh, zone cancellation and nested event recovery")
        end
        DFUI.raidHidesParty=true
        DFUI.RefreshPartyAuras()
        fire(f,"UNIT_AURA","party2")
        assert(reads==12 and not f:GetScript("OnUpdate"))
        -- Inspect the real private cache only in the standalone Lua fixture.
        local tracker,snapshots
        for _,frame in ipairs(frames) do
            local fn=frame.source=="Auras" and frame:GetScript("OnUpdate")
            if fn then
                for i=1,60 do
                    local key,value=debug.getupvalue(fn,i)
                    if not key then break end
                    if key=="auraSnapshots" then tracker,snapshots=frame,value break end
                end
            end
        end
        local field,guid=GetUnitField
        GetUnitField=function() return {} end
        UnitExists=function(u) return true,u=="party2" and guid or u end
        for i=1,200 do
            guid="test-member-"..i
            fire(f,"UNIT_AURA","party2")
        end
        assert(snapshots["test-member-1"] and snapshots[guid])
        tick(tracker)
        assert(snapshots[guid])
        for i=1,199 do assert(not snapshots["test-member-"..i]) end
        GetUnitField=field
        DFUI.raidHidesParty,UnitBuff,UnitExists=hidden,buff,exists
        DFUI.RefreshPartyAuras()
        log("PASS: party aura snapshots, single-member redraw, roster refresh and hidden party")
    end
    local bar,negative,toggle=DFUI_BuffBar_Buffs,DFUI_BuffBar_Debuffs,DFUI_BuffBar_Toggle
    local function click(button)
        this=button
        button:GetScript("OnClick")()
    end
    local function check(frame,list)
        for i,b in ipairs(frame.buttons) do
            assert(b.buffIndex==list[i] and b:IsShown()==(list[i]~=nil),"wrong aura at "..i)
        end
    end
    assert(toggle:IsShown() and toggle.point[2]==bar and toggle.point[3]=="TOPRIGHT")
    check(bar,buffs)
    click(toggle)
    check(bar,{22,44})
    check(negative,debuffs)
    now=101 seconds[33]=90 tick(bar)
    check(bar,{22,33,44})
    set("Auras","buffBarSortOrder","Duration ascending")
    check(bar,{44,22,33})
    click(bar.buttons[1])
    assert(cancelled==44)
    set("Auras","buffBarSortOrder","Duration descending")
    check(bar,{22,33,44})
    set("Auras","buffBarSortOrder","Default")
    check(negative,debuffs)
    buffs={11,55,66}
    now=102 tick(bar)
    check(bar,{})
    assert(toggle:IsShown())
    for i=4,17 do buffs[i]=100+i seconds[100+i]=180 end
    buffs[18]=44
    now=103 tick(bar)
    check(bar,{44})
    click(toggle)
    check(bar,buffs)
    set("Auras","buffBarSize",40)
    assert(toggle.point[5]==-20 and toggle.h==40)
    local total=table.getn(frames)
    for i=1,10 do click(toggle) check(bar,{44}) click(toggle) check(bar,buffs) end
    assert(table.getn(frames)==total)
    buffs={44}
    now=104 tick(bar)
    assert(not toggle:IsShown())
    seconds[44]=91
    now=105 tick(bar)
    assert(toggle:IsShown())
    click(toggle)
    check(bar,{})
    for i=4,20 do debuffs[i]=200+i seconds[200+i]=120 end
    tick(negative)
    check(negative,debuffs)
    set("Auras","buffBarShowBuffs",false)
    assert(not bar:IsShown() and negative:IsShown())
    set("Auras","buffBarShowBuffs",true)
    set("Auras","buffBarSize",25)
    DFUI_Libs.libtipscan.GetScanner=scan
    log("PASS: buff collapse, 90s boundary, auto reveal, ordering, cancellation, extra slots and debuffs")
end
end
