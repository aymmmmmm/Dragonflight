return function(frames,runModule,log,locale)
local missingHUD=DFUI_TEST_MISSING_HUD or {}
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
    function boot:ReportError(context,message)
        assert(context=="bad")
        env.geterrorhandler()(message)
    end
    local function add(name,priority,delta)
        boot.tempDB[name]={enabled=name~="off"}
        boot.modules[name]={priority=priority,func=function()
            table.insert(trace,name)
            heap=heap+delta
            if name=="bad" then error("startup fixture") end
        end}
    end
    add("a",1,8191)
    add("b",2,1)
    add("off",3,8192)
    add("c",4,8191)
    add("bad",5,1)
    add("auto",6,-1500)
    add("d",7,8192)
    add("e",8,12)
    setfenv(run,env)
    local ok,err=pcall(run,boot)
    setfenv(run,original)
    assert(ok,err)
    assert(table.concat(trace,",")=="a,b,gc,c,bad,gc,auto,d,gc,e,gc")
    assert(errors==1 and not boot.performance.bad and not boot.performance.off)
    assert(boot.performance.auto.memory==0 and boot.performance.d.memory==8192 and boot.performance.e.memory==12)
    -- A full scan reclaiming only 700 KiB on a large heap should not
    -- trigger another scan after just 8 MiB. Keep the final collection.
    heap,trace,boot.modules=64000,{},{}
    add("largeA",1,8192)
    add("largeB",2,8192)
    add("largeC",3,8192)
    add("largeD",4,1)
    setfenv(run,env)
    ok,err=pcall(run,boot)
    setfenv(run,original)
    assert(ok,err)
    assert(table.concat(trace,",")=="largeA,gc,largeB,largeC,gc,largeD,gc")
    -- A third scan immediately before final cleanup used to walk the same
    -- large live heap twice. Never stretch the interval near a native GC.
    local function bounded(limit,reclaim,expected,initial)
        heap,trace,boot.modules=initial or 40000,{},{}
        env.gcinfo=function() return heap,limit end
        env.collectgarbage=function()
            table.insert(trace,"gc")
            heap=heap-reclaim
        end
        for i=1,7 do add("m"..i,i,8192) end
        setfenv(run,env)
        local ok,err=pcall(run,boot)
        setfenv(run,original)
        assert(ok,err)
        assert(table.concat(trace,",")==expected,table.concat(trace,","))
    end
    bounded(150000,200,"m1,gc,m2,m3,gc,m4,m5,m6,gc,m7,gc")
    bounded(310000,200,"m1,gc,m2,m3,m4,gc,m5,m6,m7,gc",110000)
    -- Large compilation garbage is released early. Stretch only with ample
    -- headroom, and keep both the growth bound and unconditional final GC.
    bounded(310000,24000,"m1,gc,m2,m3,m4,m5,m6,gc,m7,gc",140000)
    bounded(200000,24000,"m1,gc,m2,m3,m4,gc,m5,m6,m7,gc",140000)
    bounded(142000,200,"m1,gc,m2,m3,gc,m4,m5,gc,m6,m7,gc",110000)
    bounded(75000,200,"m1,gc,m2,m3,gc,m4,m5,gc,m6,m7,gc")
    bounded(nil,200,"m1,gc,m2,m3,gc,m4,m5,gc,m6,m7,gc")
    bounded(150000,5000,"m1,gc,m2,gc,m3,gc,m4,gc,m5,gc,m6,gc,m7,gc")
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
-- 重选当前预设时恢复单独改过的颜色，重放回调不受影响。
assert(DFUI.ColorSchemeEdited("TBC"))
DFUI.RestoreColorScheme("TBC")
assert(DFUI:GetClassColor("SHAMAN").b==.87 and db.Colors.colorShaman[3]==.87 and not DFUI.ColorSchemeEdited("TBC"))
set("Colors","colorShaman",{.11,.22,.33})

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
    do
        local over,p,alpha,ctrl,shift=MouseIsOver,GetPlayerMapPosition,WorldMapFrame.SetAlpha,IsControlKeyDown,IsShiftKeyDown
        local hit,opacity,x=false,nil,.15
        MouseIsOver=function() return hit end
        GetPlayerMapPosition=function() return x,.43 end
        WorldMapFrame.SetAlpha=function(_,a) opacity=a end
        db.WorldMap.mapFade=true
        tick(f) x=.16 tick(f)
        assert(opacity==db.WorldMap.windowAlpha*.45)
        hit=true tick(f)
        assert(opacity==db.WorldMap.windowAlpha)
        hit=false x=.17 tick(f)
        x=0 tick(f)
        assert(opacity==db.WorldMap.windowAlpha)
        db.WorldMap.mapFade=false
        local count,overlays,tile,detail=NUM_WORLDMAP_DETAIL_TILES,NUM_WORLDMAP_OVERLAYS,WorldMapDetailTile1,WorldMapDetailFrame
        WorldMapDetailFrame=CreateFrame()
        WorldMapDetailTile1=CreateFrame()
        WorldMapDetailTile1.GetLeft,WorldMapDetailTile1.GetTop=WorldMapButton.GetLeft,WorldMapButton.GetTop
        function WorldMapDetailTile1:GetTexture() return "terrain" end
        function WorldMapDetailTile1:GetTexCoord() return 0,0,0,1,1,0,1,1 end
        NUM_WORLDMAP_DETAIL_TILES,NUM_WORLDMAP_OVERLAYS=1,0
        local before=db.WorldMap.windowScale
        hit,db.WorldMap.terrainZoom=true,true
        IsControlKeyDown,IsShiftKeyDown=noop,noop
        local start=table.getn(frames)
        arg1=2 WorldMapFrame:GetScript("OnMouseWheel")()
        local view=frames[start+1]
        assert(view:IsShown() and db.WorldMap.windowScale==before)
        tick(f)
        assert(cursor.text=="光标 50.0, 25.0")
        arg1="LeftButton" view:GetScript("OnMouseDown")()
        local position=GetCursorPosition
        GetCursorPosition=function() return 52,55 end
        tick(view)
        view:GetScript("OnMouseUp")()
        GetCursorPosition=position
        tick(f) assert(cursor.text=="光标 40.0, 25.0")
        arg1="RightButton" view:GetScript("OnMouseUp")()
        tick(f) assert(not view:IsShown() and cursor.text=="光标 50.0, 25.0")
        db.WorldMap.terrainZoom=false
        NUM_WORLDMAP_DETAIL_TILES,NUM_WORLDMAP_OVERLAYS,WorldMapDetailTile1,WorldMapDetailFrame=count,overlays,tile,detail
        MouseIsOver,GetPlayerMapPosition,WorldMapFrame.SetAlpha,IsControlKeyDown,IsShiftKeyDown=over,p,alpha,ctrl,shift
        log("PASS: movement fade, hover, invalid coordinate restore, terrain zoom, drag and reset")
    end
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
    local tot=TargetofTargetFrame
    tot.unit,tot.portrait="targettarget",track(CreateFrame())
    function tot.portrait:SetTexCoord(...) self.uv=arg end
    -- Mirrors the client writes that occur between the fallback timer's ticks.
    function TargetofTarget_OnUpdate()
        CURRENT_TARGETTARGET=UnitName("targettarget")
        SetPortraitTexture(this.portrait,this.unit)
    end
    function UnitFrame_OnEvent(ev)
        if ev=="UNIT_PORTRAIT_UPDATE" then SetPortraitTexture(this.portrait,this.unit) end
    end
    function PlayerFrameTexture:SetTexCoord(...) self.uv=arg end
    -- Observe the real player status layer, including the texture UV changes.
    local create=CreateFrame
    local effects={}
    function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent,template)
        if parent==PlayerFrame then
            function f:CreateTexture(_,layer)
                local t=track(create())
                function t:SetTexCoord(...) self.uv=arg end
                t.owner=f
                table.insert(effects,t)
                return t
            end
        end
        return f
    end
    function PlayerFrameBackground:SetTexture(path) self.path=path end
    -- A missed 1.12 texture can return nil while leaving an older texture in place.
    local createProbe=UIParent.CreateTexture
    function UIParent:CreateTexture(name,layer)
        local t=createProbe(self,name,layer)
        function t:SetTexture(path)
            if path and type(path)=="string" then
                local _,_,file=string.find(path,"([^\\]+)$")
                if missingHUD[file] then self.path="Interface\\TargetingFrame\\UI-TargetingFrame" return end
            end
            self.path=path
        end
        function t:GetTexture() return self.path end
        return t
    end
    runModule("Player")
    fire(find("Player","UNIT_MAXHEALTH"),"PLAYER_ENTERING_WORLD")
    UIParent.CreateTexture=createProbe
    CreateFrame=create
    local powerFill
    do
        local hp
        for _,t in ipairs(effects) do
            if t.tex and type(t.tex[1])=="string" then
                if string.find(t.tex[1],"healthDF2.tga",1,true) then hp=t end
                if string.find(t.tex[1],"Player-PortraitOn-Bar-Mana-Status.tga",1,true) then powerFill=t end
            end
        end
        local function checkBar(t,anchor,x,y,h,top,bottom)
            local bar=t.owner
            assert(bar.point[1]==anchor and bar.point[2]==PlayerFrame and bar.point[3]=="TOPLEFT")
            assert(bar.point[4]==x and bar.point[5]==-y)
            assert(bar.w==124 and bar.h==h)
            local old=bar.val_
            for _,pct in ipairs({.01,.5,.99,1}) do
                bar.val_=bar.max*pct
                bar:Update()
                assert(math.abs(t.w-124*pct)<.001 and t.h==h)
                assert(t.uv[1]==2/128 and math.abs(t.uv[2]-(2+t.w)/128)<.00001)
                assert(t.uv[3]==top and t.uv[4]==bottom)
            end
            bar.val_=old
            bar:Update()
        end
        checkBar(hp,"TOPLEFT",103,29,30,0,1)
        checkBar(powerFill,"TOPRIGHT",227,54,10,3/16,13/16)
        log("PASS: player fill bounds and UVs through the rounded rim")
    end
    do
        local p,t,edge,cls,human=PlayerFrame,TargetFrame,TargetFrameTexture,UnitClass,UnitIsPlayer
        local function unitFrame()
            local parent={name=CreateFrame()}
            function parent:CreateTexture(_,layer)
                assert(layer=="BORDER" and not self.bg)
                self.bg=track(CreateFrame())
                function self.bg:SetTexCoord(...) self.uv=arg end
                return self.bg
            end
            return parent
        end
        PlayerFrame,TargetFrame,TargetFrameTexture=unitFrame(),unitFrame(),CreateFrame()
        local target="MAGE"
        UnitIsPlayer=function(unit) return unit=="player" or (unit=="target" and target~=nil) end
        UnitClass=function(unit) return unit,unit=="player" and "ROGUE" or target end
        set("Colors","unitNameClass",true)
        local a,b=PlayerFrame.bg,TargetFrame.bg
        local file="UI-HUD-UnitFrame-Target-PortraitOn-Type.tga"
        local function check(bg,art,x,left,right)
            assert(bg:IsShown() and bg.point[1]=="TOPLEFT" and bg.point[2]==art and bg.point[3]=="TOPLEFT")
            assert(bg.point[4]==x and bg.point[5]==-19 and bg.w==135 and bg.h==18 and bg.tint[4]==1)
            assert(strfind(bg.tex[1],file,1,true))
            assert(bg.uv[1]==left/256 and bg.uv[2]==right/256 and bg.uv[3]==1/32 and bg.uv[4]==19/32)
        end
        if missingHUD[file] then
            assert(not a and not b)
        else
            check(a,PlayerFrameTexture,92,136,1)
            check(b,TargetFrameTexture,28,1,136)
            assert(a.tex[1]==b.tex[1])
            assert(a.tint[1]==DFUI:GetClassColor("ROGUE").r and b.tint[1]==DFUI:GetClassColor("MAGE").r)
            local watcher=find("modules/ui/nativecolors.lua","PLAYER_TARGET_CHANGED")
            target=nil
            fire(watcher,"PLAYER_TARGET_CHANGED")
            assert(a:IsShown() and not b:IsShown())
            target="SHAMAN"
            fire(watcher,"PLAYER_TARGET_CHANGED")
            assert(b:IsShown() and b.tint[1]==.11)
            set("Colors","unitNameClass",false)
            assert(not a:IsShown() and not b:IsShown())
            local enabled=db.Target.enabled
            TargetFrame,db.Target.enabled=unitFrame(),false
            set("Colors","unitNameClass",true)
            assert(TargetFrame.bg.point[1]=="CENTER" and TargetFrame.bg.point[2]==TargetFrame.name)
            db.Target.enabled=enabled
        end
        set("Colors","unitNameClass",false)
        PlayerFrame,TargetFrame,TargetFrameTexture,UnitClass,UnitIsPlayer=p,t,edge,cls,human
        log("PASS: player and target name tint bounds, class, NPC, reuse and disable")
    end
    do
        local glow,corner,sword,zzz
        for _,t in ipairs(effects) do
            if t.tex and type(t.tex[1])=="string" and string.find(t.tex[1],"PlayerStates.tga",1,true) then
                if t.w==196 then glow=t elseif t.w==23 then corner=t elseif t.w==16 then sword=t end
            elseif t.tex and type(t.tex[1])=="string" and string.find(t.tex[1],"PlayerRest.tga",1,true) then zzz=t end
        end
        assert(glow and corner and sword and zzz)
        assert(corner:IsShown() and not sword:IsShown() and not zzz:IsShown() and not glow:IsShown())
        assert(sword.point[2]==PlayerFrame.portrait and sword.point[4]==10 and sword.point[5]==-13)
        local rest,fight,ev=IsResting,UnitAffectingCombat,event
        UnitAffectingCombat=function() return true end
        event="PLAYER_ENTERING_WORLD"
        PlayerFrame_UpdateStatus()
        assert(sword:IsShown() and not glow:IsShown())
        event="PLAYER_REGEN_ENABLED"
        PlayerFrame_UpdateStatus()
        assert(corner:IsShown() and not sword:IsShown())
        UnitAffectingCombat,event=fight,ev
        local function advance(seconds,fps)
            for j=1,seconds*fps do
                this,arg1=glow.owner,1/fps
                this:GetScript("OnUpdate")()
            end
        end
        local function update(attack,hate,resting)
            PlayerFrame.inCombat,PlayerFrame.onHateList=attack,hate
            IsResting=function() return resting end
            PlayerFrame_UpdateStatus()
        end
        set("Player","glowSpeed",1)
        set("Player","glowAlpha",1)
        set("Player","combatGlow",true)
        set("Player","restingGlow",true)
        set("Player","restingColor",{1,.88,.25})
        update(nil,1)
        assert(sword:IsShown() and not corner:IsShown() and not glow:IsShown())
        update(1,1)
        assert(glow:IsShown() and glow.tint[2]==0 and glow.alpha==1)
        advance(.5,144)
        assert(math.abs(glow.alpha-55/255)<.001 and sword.alpha==nil)
        update(nil,1)
        advance(.5,240)
        assert(glow.alpha>.999 and glow:IsShown() and sword:IsShown())
        update(1,1,true)
        assert(not sword:IsShown() and corner:IsShown() and zzz:IsShown() and glow.tint[2]==.88)
        for i=1,8 do
            tick(glow.owner)
            assert(zzz.uv[1]==math.mod(i,8)/8)
        end
        set("Player","restingGlow",false)
        tick(glow.owner)
        assert(zzz.uv[1]==1/8 and not glow:IsShown())
        set("Player","restingGlow",true)
        update(nil,1)
        assert(glow:IsShown() and glow.tint[2]==.88 and sword:IsShown() and not zzz:IsShown())
        update(nil,nil)
        assert(not glow:IsShown() and corner:IsShown() and not glow.owner:GetScript("OnUpdate"))
        IsResting=rest
        log("PASS: 10.1 attack/hate transitions, rest priority, eight frames, pulse timing and idle")
    end
    local fallback=missingHUD["PlayerPortrait.tga"] or missingHUD["PlayerInset.tga"]
    assert(PlayerFrameTexture.uv[1]==(fallback and 1 or 0) and PlayerFrameTexture.uv[2]==(fallback and 0 or 1))
    assert(strfind(PlayerFrameTexture.tex[1],fallback and "UI-TargetingFrameDF.blp" or "PlayerPortrait.tga",1,true))
    for _,style in ipairs({"elite","rare","boss","rare-elite","dfui nebula","dfui evolved","standard"}) do
        PlayerFrameTexture.uv=nil
        set("Player","eliteBorder",style)
        local bar=powerFill.owner
        assert(bar.w==(style=="standard" and 124 or 127) and bar.point[4]==227)
        assert(math.abs(powerFill.w-bar.w*math.max(.001,bar.val_/bar.max))<.001)
        local standard=style=="standard" and not fallback
        assert(strfind(PlayerFrameBackground.path,standard and "PlayerInset.tga" or "DF-Background.blp",1,true))
        assert(PlayerFrame.portrait.w==(standard and 60 or 62))
        assert(PlayerFrameTexture.uv[1]==(standard and 0 or 1) and PlayerFrameTexture.uv[2]==(standard and 1 or 0) and PlayerFrameTexture.uv[4]==1)
    end
    do
        local bar=powerFill.owner
        local value,enabled=bar.val,bar.enableCutout
        set("Player","eliteBorder","elite")
        bar:SetCutoutAnimation(true)
        bar:SetValue(bar.max,true)
        bar:SetValue(bar.max*.5)
        local lost=effects[table.getn(effects)]
        assert(lost.owner==bar and lost:IsShown() and lost.w==127*.5)
        assert(lost.uv[1]==64/128 and lost.uv[2]==126/128 and lost.uv[3]==3/16 and lost.uv[4]==13/16)
        local current=bar.val_
        set("Player","eliteBorder","standard")
        assert(not lost:IsShown() and bar.enableCutout and bar.val_==current and bar.val==bar.max*.5)
        bar:SetCutoutAnimation(enabled)
        bar:SetValue(value,true)
    end
    assert(not PlayerFrameHealthBar:IsShown())
    set("Player","classPortrait",true)
    assert(strfind(PlayerFrame.portrait.tex[1],"Classes"))
    do
        local name,cls,human=UnitName,UnitClass,UnitIsPlayer
        UnitName=function() return "Hunter" end
        UnitClass=function() return "Hunter","HUNTER" end
        UnitIsPlayer=function() return true end
        local hud=DFUI.hudParts
        local actual=PartyMemberFrame1
        PartyMemberFrame1={unit="party1",portrait=track(CreateFrame())}
        local defaults={x=0,y=0,scale=1,portrait=2}
        local icon={x=0,y=0,scale=1,portrait=3}
        hud:RefreshOptions({TargetFrame=defaults,PartyMemberFrame1=icon})
        assert(PlayerFrame.dfuiClassPortrait and not TargetFrame.dfuiClassPortrait and PartyMemberFrame1.dfuiClassPortrait)
        set("Player","classPortrait",false)
        assert(not PlayerFrame.dfuiClassPortrait and not TargetFrame.dfuiClassPortrait and PartyMemberFrame1.dfuiClassPortrait)
        hud:RefreshOptions({PlayerFrame=defaults,TargetFrame=icon,TargetofTargetFrame=icon})
        assert(TargetFrame.dfuiClassPortrait and not PlayerFrame.dfuiClassPortrait and not PartyMemberFrame1.dfuiClassPortrait)
        UnitIsPlayer=noop
        DFUI.UpdatePortraits(TargetFrame)
        assert(not TargetFrame.dfuiClassPortrait and TargetFrame.portrait.tex[1]=="target")
        UnitIsPlayer=function() return true end
        PartyMemberFrame1=actual
        hud:RefreshOptions({})
        set("Player","classPortrait",true)
        log("PASS: independent player, target, ToT, party overrides and target NPC fallback")
        this=tot
        TargetofTarget_OnUpdate(.01)
        assert(strfind(tot.portrait.tex[1],"Classes") and tot.portrait.uv[3]==.25)
        arg1="targettarget"
        UnitFrame_OnEvent("UNIT_PORTRAIT_UPDATE")
        assert(strfind(tot.portrait.tex[1],"Classes"))
        UnitName=function() return "NPC" end
        UnitIsPlayer=noop
        TargetofTarget_OnUpdate(.01)
        assert(tot.portrait.tex[1]=="targettarget" and tot.portrait.uv[2]==1)
        UnitName,UnitClass,UnitIsPlayer=name,cls,human
        log("PASS: immediate target-of-target portrait restore on switch, event and NPC")
    end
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
    -- 主事件框也注册了 UNIT_DISPLAYPOWER，能量计时框不监听血量
    local energy
    for _,f in ipairs(frames) do
        if f.source=="Player" and rawget(f,"UNIT_DISPLAYPOWER") and not rawget(f,"UNIT_HEALTH") then energy=f break end
    end
    assert(energy,"missing energy tick frame")
    set("Player","energyTick",true)
    fire(energy,"PLAYER_ENTERING_WORLD")
    local power,mana=UnitPowerType,UnitMana
    UnitPowerType=function() return 3 end
    fire(energy,"UNIT_DISPLAYPOWER","player")
    UnitMana=function() return 520 end
    fire(energy,"UNIT_ENERGY","player") tick(energy)
    assert(energy.max==2 and energy:IsShown())
    assert(energy.spark:GetWidth()==8 and energy.spark.point[1]=="CENTER" and energy.spark.point[3]=="LEFT")
    set("Player","energyTick",false)
    fire(energy,"UNIT_ENERGY","player")
    assert(not energy:GetScript("OnUpdate") and not energy:IsShown(),"disabled energy spark still visible")
    UnitPowerType,UnitMana=power,mana
    log("PASS: player bar, class portraits, unknown class, 20 toggles, energy tick disable")
end

local mapDriver
do
    make("Minimap MinimapCluster MinimapBorder MinimapBorderTop MinimapToggleButton GameTimeFrame MinimapShopFrame MinimapZoneTextButton MinimapZoneText MinimapZoomIn MinimapZoomOut MiniMapMailFrame MiniMapMailBorder MiniMapMailIcon MiniMapTrackingFrame MiniMapTrackingBorder DurabilityFrame QuestWatchFrame BuffButton0 BuffButton8 BuffButton16 BuffButton32 TempEnchant1")
    for _,b in ipairs({MinimapZoomIn,MinimapZoomOut}) do
        for _,s in ipairs({"Normal","Pushed","Disabled","Highlight"}) do
            local t=track(CreateFrame())
            b["Get"..s.."Texture"]=function() return t end
            b["Set"..s.."Texture"]=function(self,path) t:SetTexture(path) end
        end
        b.Click=function(s) s.clicked=true end
    end
    local zoneGlow,entered=track(CreateFrame()),0
    function MinimapZoneTextButton:CreateTexture() return zoneGlow end
    MinimapZoneTextButton:SetScript("OnEnter",function() entered=entered+1 end)
    local rimCaps,rim={}
    local newTexture=Minimap.CreateTexture
    function Minimap:CreateTexture(name,layer)
        local t=newTexture(self,name,layer)
        if name=="MinimapBorder" then rim=t end
        function t:SetTexture(path)
            self.path=path
            if type(path)=="string" and strfind(path,"circleraid",1,true) then
                assert(layer=="BORDER")
                table.insert(rimCaps,self)
            end
        end
        function t:SetTexCoord(...) self.uv=arg end
        return t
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
            f.layers,f.firstLayer={},{}
            function f:CreateTexture(_,layer)
                local t=track(create())
                function t:SetAllPoints(target) self.target=target end
                function t:SetTexCoord(...) self.uv=arg end
                function t:checkUV(l,r,top,bottom)
                    if missingHUD["tracking.tga"] then
                        assert(self:IsShown())
                        if layer=="ARTWORK" then
                            assert(strfind(self.tex[1],"WorldMap-MagnifyingGlass",1,true))
                            assert(self.alpha==(top==32 and .65 or l==77 and 1 or .85))
                        end
                        return
                    end
                    assert(self:IsShown() and self.uv[1]*128==l and self.uv[2]*128==r
                        and self.uv[3]*64==top and self.uv[4]*64==bottom)
                end
                self.firstLayer[layer]=self.firstLayer[layer] or t
                self.layers[layer]=t
                return t
            end
        end
        return f
    end
    local list,owner=DropDownList1,UIDROPDOWNMENU_OPEN_MENU
    DropDownList1=CreateFrame()
    runModule("Map")
    CreateFrame=create
    assert(not SlashCmdList.DFUITRACK)
    fire(find("Map","PLAYER_LOGIN"),"PLAYER_LOGIN")
    assert(SLASH_DFUITRACK1=="/track" and type(SlashCmdList.DFUITRACK)=="function")
    local selected=DFUI_TrackBtn.layers.ARTWORK
    local lens=DFUI_TrackBtn.firstLayer.ARTWORK
    DFUI_TrackBtn.testList=DropDownList1
    UIDROPDOWNMENU_OPEN_MENU="pfQuestMapDropdown"
    DropDownList1:GetScript("OnShow")()
    assert(not selected:IsShown())
    lens:checkUV(43,73,1,29)
    UIDROPDOWNMENU_OPEN_MENU="DFUI_TrackBtnMenu"
    DropDownList1:GetScript("OnShow")()
    lens:checkUV(43,75,32,62)
    assert(not selected:IsShown())
    DropDownList1:GetScript("OnHide")()
    lens:checkUV(43,73,1,29)
    DropDownList1,UIDROPDOWNMENU_OPEN_MENU=list,owner
    mapDriver=find("Map","PLAYER_ENTERING_WORLD")
    do
        local layout,calls=DFUI.MapHeaderLayout,0
        DFUI.MapHeaderLayout=function(...)
            calls=calls+1
            return layout(unpack(arg))
        end
        local native=track(create())
        native:SetAlpha(.8)
        function native:IsObjectType(kind) return kind=="Model" end
        function native:GetModel() return "Interface\\MiniMap\\MinimapArrow.m2" end
        local facing,writes,image=0,0
        function native:GetFacing() return facing end
        local children=Minimap.GetChildren
        function Minimap:GetChildren() return toggle,native end
        function CreateFrame(kind,name,parent,template)
            local f=create(kind,name,parent,template)
            if name=="DFUI_MinimapPlayerArrow" then
                image=track(create())
                function image:GetTexture() return self.tex and self.tex[1] end
                function image:SetTexCoord(...) self.uv=arg writes=writes+1 end
                function f:CreateTexture() return image end
            end
            return f
        end
        fire(mapDriver,"PLAYER_ENTERING_WORLD")
        CreateFrame,Minimap.GetChildren=create,children
        do
            local wear=assert(DFUIWear)
            local read,sw,sh=DFUI.LowestDurability,UIParent.w,UIParent.h
            local scans,result=0,15
            function DFUI.LowestDurability() scans=scans+1 return result end
            assert(not db.Map.showWear and not wear:IsShown())
            UIParent.w,UIParent.h=1280,720
            function Minimap:GetLeft() return 1050 end
            function Minimap:GetBottom() return 470 end
            local original=DurabilityFrame.point
            function DurabilityFrame:GetLeft() return 0 end
            function DurabilityFrame:GetBottom() return 0 end
            set("Map","showWear",true)
            assert(scans==1 and wear:IsShown())
            local x,y=wear.point[4],wear.point[5]
            assert(x+54<=1280 and y+16<470)
            local tracker=QuestWatchFrame.dfTracker
            local list=CreateFrame()
            QuestWatchFrame.dfTracker=list
            function list:GetLeft() return x end
            function list:GetBottom() return y+34-self:GetHeight() end
            list:SetHeight(12) DFUI.WearLayoutChanged()
            assert(wear.point[4]==x and wear.point[5]==y)
            list:SetHeight(64) list:GetScript("OnSizeChanged")()
            assert(wear.point[4]~=x or wear.point[5]~=y)
            list:Hide() list:GetScript("OnHide")()
            assert(wear.point[4]==x and wear.point[5]==y and scans==1)
            QuestWatchFrame.dfTracker=tracker
            local savedPanel=DFUI.PWB_Panel
            DFUI.PWB_Panel=list
            list:SetHeight(12) list:Show() list.dfContentHeight=64
            DFUI.WearLayoutChanged()
            assert(wear.point[4]~=x or wear.point[5]~=y)
            list:Hide() DFUI.PWB_Panel=savedPanel DFUI.WearLayoutChanged()
            assert(wear.point[4]==x and wear.point[5]==y and scans==1)
            function DurabilityFrame:GetLeft() return x end
            function DurabilityFrame:GetBottom() return y end
            DurabilityFrame:Show() DurabilityFrame:GetScript("OnShow")()
            assert(wear.point[4]~=x or wear.point[5]~=y)
            assert(DurabilityFrame.point==original)
            DFUI_FRAMEPOS.DFUIWear={point="TOPLEFT",ox=31,oy=-35}
            DFUI.PositionWear() assert(wear.point[4]==31 and wear.point[5]==-35)
            DFUI_FRAMEPOS.DFUIWear=nil
            local events=find("Map","UPDATE_INVENTORY_ALERTS")
            fire(events,"UNIT_INVENTORY_CHANGED","party1") assert(not events:GetScript("OnUpdate"))
            result=nil fire(events,"UPDATE_INVENTORY_ALERTS") tick(events) assert(not wear:IsShown())
            result=100 fire(events,"MERCHANT_CLOSED") fire(events,"UPDATE_INVENTORY_ALERTS") tick(events)
            assert(scans==3 and wear:IsShown() and not events:GetScript("OnUpdate"))
            fire(events,"UPDATE_INVENTORY_ALERTS") set("Map","showWear",false)
            assert(not wear:IsShown() and not events:GetScript("OnUpdate"))
            UIParent.w,UIParent.h,DFUI.LowestDurability=sw,sh,read
            Minimap.GetLeft,Minimap.GetBottom,DurabilityFrame.GetLeft,DurabilityFrame.GetBottom=nil,nil,nil,nil
        end
        local overlay=DFUI_MinimapPlayerArrow
        assert(db.Map.playerArrow and native:IsShown() and native:GetAlpha()==0)
        local folder=DFUI_TEST_TOC=="Dragonflight-Fix.toc" and "Dragonflight-Fix" or "Dragonflight"
        assert(image:GetTexture()=="Interface\\AddOns\\"..folder.."\\media\\tex\\minimap\\MinimapArrow.blp")
        assert(image.uv[1]==0 and image.uv[2]==0)
        local update=overlay:GetScript("OnUpdate")
        update()
        assert(writes==1)
        facing=math.pi/2
        update()
        assert(math.abs(image.uv[1]-1)<.0001 and math.abs(image.uv[2])<.0001)
        facing=nil
        update()
        assert(native:GetAlpha()==.8 and not image:IsShown())
        facing=0
        update()
        assert(image:IsShown() and native:GetAlpha()==0)
        set("Map","playerArrow",false)
        assert(native:GetAlpha()==.8 and not overlay:GetScript("OnUpdate") and not overlay:IsShown())
        set("Map","playerArrow",true)
        assert(overlay:IsShown() and native:GetAlpha()==0)
        local get=image.GetTexture
        image.GetTexture=noop
        DFUI.callbacks.Map_playerArrow_changed[1](true)
        assert(native:GetAlpha()==.8 and not overlay:IsShown())
        image.GetTexture=get
        DFUI.callbacks.Map_playerArrow_changed[1](true)
        assert(native:GetAlpha()==0 and overlay:IsShown())
        log("PASS: minimap player arrow facing, fallback and toggle")
        assert(calls==1,"map header initialization")
        for _,key in ipairs({"timeX","zoneTextX","mapSize","topPanelWidth","topPanelHeight"}) do
            local before,old=calls,db.Map[key]
            set("Map",key,old+1)
            assert(calls==before+1,key)
            set("Map",key,old)
        end
        DFUI.MapHeaderLayout=layout
        log("PASS: single map header layout on entry and synchronous edits")
    end
    assert(toggle:IsShown() and not arrow:IsShown())
    do
        local function verify(r,g,b)
            for _,button in ipairs({MinimapZoomIn,MinimapZoomOut}) do
                for _,kind in ipairs({"Normal","Disabled","Pushed"}) do
                    local t=button["Get"..kind.."Texture"](button)
                    local x,y,z=t:GetVertexColor()
                    assert(math.abs(x-r)<.0001 and math.abs(y-g)<.0001 and math.abs(z-b)<.0001,kind)
                end
                assert(not button:GetHighlightTexture().tint)
            end
        end
        set("Map","mapColor",{.8,.5,.3})
        set("Map","mapDarkMode",.5)
        verify(.4,.25,.15)
        set("Ui","darkFrames",true)
        set("Ui","darkTint",{.5,.5,.5})
        verify(.28,.175,.105)
        set("Map","mapColor",{.2,.4,.6})
        verify(.07,.14,.21)
        set("Ui","darkFrames",false)
        verify(.1,.2,.3)
        set("Map","mapDarkMode",0)
        set("Map","mapColor",{1,1,1})
        verify(1,1,1)
        log("PASS: minimap zoom tint across pressed, disabled and global dark mode")
    end
    local size=db.Map.mapSize
    for _,square in ipairs({true,false}) do
        set("Map","mapSquare",square)
        local original=not square and not missingHUD["MinimapRound.tga"]
        local inset=original and 26/512 or 0
        assert(strfind(rim.path,square and "map_dragonflight_square2.tga" or original and "MinimapRound.tga" or "uiminimapborder.tga",1,true))
        assert(rim.uv[1]==inset and rim.uv[2]==1-inset and rim.uv[3]==inset and rim.uv[4]==1-inset)
        for _,width in ipairs({140,180,350}) do
            set("Map","mapSize",width)
            local offset=10+(width-140)*16/210
            local pixel=(width+2*offset)/512
            assert(table.getn(rimCaps)==4)
            local sides={}
            for _,t in ipairs(rimCaps) do
                local dx,dy=t.point[4],t.point[5]
                assert(t.point[2]==Minimap and dx*dy==0 and dx+dy~=0)
                local depth=dx==0 and t.h or t.w
                local outer=math.abs(dx+dy)+depth/2
                assert(math.abs(outer-233*pixel)<.001)
                assert(math.abs(outer-depth-(square and 222 or 214)*pixel)<.001)
                local axis=dx==0 and 3 or 1
                assert(t.uv[axis+1]-t.uv[axis]==.5)
                sides[dx==0 and (dy>0 and "top" or "bottom") or (dx<0 and "left" or "right")]=true
            end
            assert(sides.top and sides.bottom and sides.left and sides.right)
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
    do
        local b,old,opened=MinimapZoneTextButton,ToggleWorldMap,0
        local function mouse(script,key)
            this,arg1=b,key
            b:GetScript(script)()
        end
        mouse("OnEnter")
        assert(entered==1 and zoneGlow:IsShown() and zoneGlow.alpha==.28)
        mouse("OnMouseDown","LeftButton")
        assert(zoneGlow.alpha==.55)
        mouse("OnMouseUp","LeftButton")
        assert(zoneGlow.alpha==.28)
        ToggleWorldMap=function() opened=opened+1 end
        mouse("OnClick","LeftButton")
        ToggleWorldMap=old
        assert(opened==1 and MinimapTopPanel.point[1]=="BOTTOM")
        mouse("OnLeave")
        assert(not zoneGlow:IsShown())
        mouse("OnClick","RightButton")
        local p=MinimapTopPanel.point
        assert(db.Map.headerBelow and p[1]=="TOP" and p[2]==Minimap and p[3]=="BOTTOM" and p[5]<-20)
        assert(MiniMapMailFrame.point[2]==MinimapTopPanel and BuffButton0.point[2].point[2]==Minimap)
        assert(DurabilityFrame.point[2]==MinimapTopPanel and DurabilityFrame.point[4]*.7<-30)
        assert(DFUI_questframe.point[2]==DurabilityFrame)
        set("Map","showTopPanel",false)
        local base=DFUI_FRAMEPOS.DFUI_questframe
        assert(DurabilityFrame.point[2]==Minimap and DFUI_questframe.point[2]==UIParent)
        assert(base.oy==DFUI.defaultFramePos.DFUI_questframe.oy)
        set("Map","showTopPanel",true)
        p=MinimapTopPanel.point
        DFUI_FRAMEPOS.MinimapTopPanel={point="CENTER",ox=1,oy=2}
        mouse("OnClick","RightButton")
        assert(db.Map.headerBelow and MinimapTopPanel.point==p)
        DFUI_FRAMEPOS.MinimapTopPanel=nil
        DFUI_FRAMEPOS.DFUI_questframe={point="CENTER",ox=11,oy=22}
        DFUI_questframe:SetPoint("CENTER",UIParent,"CENTER",11,22)
        mouse("OnClick","RightButton")
        assert(DFUI_questframe.point[2]==UIParent and DurabilityFrame.point[2]==Minimap)
        DFUI_FRAMEPOS.DFUI_questframe=nil
        set("Map","headerBelow",true)
        set("Map","headerBelow",false)
        assert(DFUI_questframe.point[2]==Minimap)
        DFUI_FRAMEPOS.DFUI_questframe=base
        DFUI:PositionMapQuestWatch()
        assert(not db.Map.headerBelow and MinimapTopPanel.point[1]=="BOTTOM")
        log("PASS: minimap zone hover, press, map toggle, header dock and custom anchor")
    end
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
    for _,f in ipairs(frames) do if f.text=="23:59" and f.point and f.point[2]==MinimapTimeFrame then label=f end end
    assert(label)
    set("Map","timeFormat12h",true)
    assert(label.text=="11:59 PM")
    local d=db.Map
    local x,y,w,h,s=d.timeX,d.timeY,d.topPanelWidth,d.topPanelHeight,d.timeSize
    set("Map","timeX",-50) set("Map","timeY",50)
    assert(MinimapTimeFrame.point[4]==-50 and MinimapTimeFrame.point[5]==50)
    assert(label.point[2]==MinimapTimeFrame)
    set("Map","topPanelWidth",600) set("Map","topPanelHeight",50)
    local p=MinimapTopPanel.point
    assert(Minimap.point[4]+p[4]+(MinimapTopPanel.w-Minimap.w)/2<=-5)
    assert(Minimap.point[5]+p[5]+MinimapTopPanel.h<=0)
    set("Map","topPanelWidth",100) set("Map","timeSize",30)
    local zoneRight=MinimapZoneTextButton.point[4]+MinimapZoneText.w
    assert(zoneRight+4<=100+MinimapTimeFrame.point[4]-MinimapTimeFrame.w)
    set("Map","timeSize",s) set("Map","topPanelWidth",w) set("Map","topPanelHeight",h)
    set("Map","timeX",x) set("Map","timeY",y)
    set("Map","mapTime",false)
    assert(not label:IsShown() and not MinimapTimeFrame:IsShown(),"hidden clock still captures mouse")
    log("PASS: minimap clock format, shape, sun/moon, hidden zoom controls and wheel")
end

do
    local f=DFUI_MinimapSignal
    local name,exists,unit,class,clock=UnitName,UnitExists,UnitIsUnit,UnitClass,GetTime
    local party,raid=GetNumPartyMembers,GetNumRaidMembers
    local now=5
    GetTime=function() return now end
    GetNumPartyMembers=function() return 1 end
    GetNumRaidMembers=function() return 2 end
    local names={party1="Aya",raid1="Self",raid2="Bea"}
    UnitName=function(u) return names[u] end
    UnitExists=function(u) return names[u]~=nil end
    UnitIsUnit=function(u) return u=="raid1" end
    UnitClass=function() return "Shaman","SHAMAN" end
    track(f) track(f.label)
    arg3=0
    fire(f,"MINIMAP_PING","raid1")
    fire(f,"MINIMAP_PING","unknown")
    assert(not f:IsShown())
    local savedX=arg2
    arg2=.15
    fire(f,"MINIMAP_PING","party1")
    assert(f.dfEffects.ping.draw and f.dfEffects.ping.data.x==Minimap:GetWidth()*.15)
    arg2=savedX
    assert(f:IsShown() and strfind(f.label.text,"Aya") and f.label.tint[1]==.11 and f.point[5]>0)
    now=7.7 tick(f)
    assert(f.alpha>0 and f.alpha<1)
    arg3=.24
    fire(f,"MINIMAP_PING","Bea")
    assert(strfind(f.label.text,"Bea") and f.alpha==1 and f.point[5]<0)
    now=11 tick(f)
    assert(not f:IsShown() and not f:GetScript("OnUpdate"))
    fire(f,"MINIMAP_PING","party1")
    set("Map","showPing",false)
    assert(not f.dfEffects.ping.draw)
    assert(not f:IsShown() and not f:GetScript("OnUpdate"))
    set("Map","showPing",true)
    UnitName,UnitExists,UnitIsUnit,UnitClass,GetTime=name,exists,unit,class,clock
    GetNumPartyMembers,GetNumRaidMembers=party,raid
    arg3=nil
    log("PASS: minimap ping sender, class color, replacement, fade and disable")
end

do
    local b=DFUI_TrackBtn
    assert(not DFUI_FRAMEPOS.DFUI_TrackBtn and b.point[2]==MinimapTopPanel and b.point[3]=="LEFT")
    assert(b.w==30 and b.h==30 and b.point[4]-b.w==-21)
    local icon,border,highlight=b.layers.BORDER,b.layers.OVERLAY,b.layers.HIGHLIGHT
    local plate,lens=b.firstLayer.BACKGROUND,b.firstLayer.ARTWORK
    if not missingHUD["tracking.tga"] then
        assert(plate.tex[1]==lens.tex[1] and strfind(lens.tex[1],"minimap\\tracking.tga",1,true))
    end
    assert(plate.w==17 and plate.h==17 and plate.point[2]==b)
    assert(lens.w==13 and lens.h==14 and lens.point[2]==plate)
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
    local queries=0
    GetNumSpellTabs=function() return 1 end
    GetSpellTabInfo=function() return "",nil,0,table.getn(book) end
    GetSpellName=function(i) queries=queries+1 return names[book[i]] end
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
    tick(mapDriver)
    assert(not b:IsShown())
    book={1,2,1,3,4,5,6}
    fire(b,"PLAYER_ENTERING_WORLD")
    fire(b,"LEARNED_SPELL_IN_TAB")
    fire(b,"SPELLS_CHANGED")
    fire(b,"PLAYER_AURAS_CHANGED")
    fire(b,"MINIMAP_UPDATE_TRACKING")
    assert(queries==0 and not b:IsShown())
    tick(mapDriver)
    assert(queries==7 and not mapDriver:GetScript("OnUpdate"))
    assert(b:IsShown() and not icon:IsShown() and reads==6)
    assert(not b.layers.BACKGROUND:IsShown() and not border:IsShown() and highlight.alpha==0)
    plate:checkUV(1,40,1,39)
    lens:checkUV(43,73,1,29)
    b:GetScript("OnEnter")()
    lens:checkUV(77,107,1,29)
    b:GetScript("OnMouseDown")()
    lens:checkUV(43,75,32,62)
    b:GetScript("OnMouseUp")()
    lens:checkUV(77,107,1,29)
    b:GetScript("OnLeave")()
    lens:checkUV(43,73,1,29)
    b:GetScript("OnShow")()
    assert(MinimapZoneTextButton.point[4]==b.point[4]+3)
    IsControlKeyDown,IsAltKeyDown=noop,noop
    click("LeftButton")
    assert(trackingMenu and not cast)
    IsControlKeyDown=function() return true end
    click("LeftButton")
    assert(cast==names[1])
    active="interface/icons/inv_misc_flower_02.blp"
    fire(b,"MINIMAP_UPDATE_TRACKING")
    assert(strfind(icon.tex[1],icons[1]))
    assert(not plate:IsShown() and not lens:IsShown() and icon:IsShown())
    assert(b.layers.BACKGROUND:IsShown() and border:IsShown() and highlight.alpha==.6)
    b:GetScript("OnEnter")()
    assert(strfind(GameTooltip.text,names[1],1,true))
    local glow=b.layers.ARTWORK
    assert(glow:IsShown() and glow.alpha==.28)
    b:GetScript("OnMouseDown")()
    assert(glow.alpha==.55)
    b:GetScript("OnMouseUp")()
    assert(glow.alpha==.28)
    b:GetScript("OnLeave")()
    assert(not glow:IsShown())
    local owner=UIDROPDOWNMENU_OPEN_MENU
    UIDROPDOWNMENU_OPEN_MENU="DFUI_TrackBtnMenu"
    b.testList:GetScript("OnShow")()
    assert(glow:IsShown() and glow.alpha==.4)
    b.testList:GetScript("OnHide")()
    assert(not glow:IsShown())
    UIDROPDOWNMENU_OPEN_MENU=owner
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
    assert(cast=="cancel" and queries==8 and not mapDriver:GetScript("OnUpdate"))
    active=nil
    fire(b,"PLAYER_AURAS_CHANGED")
    plate:checkUV(1,40,1,39)
    lens:checkUV(43,73,1,29)
    assert(not icon:IsShown() and not border:IsShown() and not glow:IsShown())
    log("PASS: tracking art, hover, press, menu, skill and restoration")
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
    tick(mapDriver)
    assert(b:IsShown() and icon.tex[1]==active)
    click("RightButton")
    assert(table.getn(rows)==2 and rows[1].isTitle and not rows[2].disabled)
    active=nil
    fire(b,"MINIMAP_UPDATE_TRACKING")
    assert(not b:IsShown())
    b:GetScript("OnHide")()
    assert(MinimapZoneTextButton.point[4]==zoneX)
    do
        local savedTabs,savedInfo=GetNumSpellTabs,GetSpellTabInfo
        GetNumSpellTabs=function() return 4 end
        GetSpellTabInfo=function(i) return "tab",nil,(i-1)*60,60 end
        book={[240]=1}
        queries=0
        for turn=1,20 do
            fire(b,"SPELLS_CHANGED")
            fire(b,"PLAYER_LEAVING_WORLD")
            fire(b,"SPELLS_CHANGED")
            assert(not mapDriver:GetScript("OnUpdate"))
            fire(b,"PLAYER_ENTERING_WORLD")
            fire(b,"SPELLS_CHANGED")
            fire(b,"LEARNED_SPELL_IN_TAB")
            tick(mapDriver)
            assert(queries==turn*240 and not mapDriver:GetScript("OnUpdate"))
        end
        click("RightButton")
        local stale=rows[2]
        assert(stale.text==names[1])
        book={[1]=2}
        fire(b,"SPELLS_CHANGED")
        cast=nil
        stale.func(stale.arg1)
        assert(not cast and queries==5040)
        fire(b,"LEARNED_SPELL_IN_TAB")
        SlashCmdList.DFUITRACK()
        assert(rows[2].text==names[2] and queries==5280 and not mapDriver:GetScript("OnUpdate"))
        GetSpellTabInfo=function() return nil end
        fire(b,"PLAYER_ENTERING_WORLD")
        tick(mapDriver)
        assert(not b:IsShown() and queries==5280)
        GetNumSpellTabs,GetSpellTabInfo=savedTabs,savedInfo
        log("PASS: 20 world transitions, 4800 spell reads, menu flush, stale selection and missing tabs")
    end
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
    local lib=DFUI_Libs.libspell
    local tabs,info,get,book=GetNumSpellTabs,GetSpellTabInfo,GetSpellName,BOOKTYPE_SPELL
    local reads,missing,moved=0,false,false
    BOOKTYPE_SPELL="spell"
    GetNumSpellTabs=function() return 4 end
    GetSpellTabInfo=function(i)
        if missing=="tab" and i==4 then return end
        if missing=="overlap" and i==4 then return "tab",nil,0,60 end
        return "tab",nil,(i-1)*60,60
    end
    GetSpellName=function(id,b)
        assert(b=="spell")
        reads=reads+1
        if id==240 and missing=="slot" then return end
        if id==1 then return "Blink","Rank 1" end
        if id==4 then return "闪现术","等级 2" end
        if id==5 then return "Blink","Rank 1" end
        if id==6 then return "Find Herbs","" end
        if id==(moved and 239 or 240) then return "Blink","Rank 10" end
        return "Spell"..id,"Rank 1"
    end
    -- Warm the lazily watched book, then invalidate a real cached entry.
    assert(lib:GetSpellIndex("Blink")==240)
    local reset=find("libs/libspell.lua","LEARNED_SPELL_IN_TAB")
    reads=0
    fire(reset,"SPELLS_CHANGED")
    local rank,n=lib:GetSpellMaxRank("Blink")
    assert(rank=="Rank 10" and n==10)
    local id,b=lib:GetSpellIndex("BLINK")
    assert(id==240 and b=="spell" and lib:GetSpellIndex("Blink","Rank 1")==1)
    assert(lib:GetSpellIndex("闪现术","等级 2")==4 and lib:GetSpellIndex("Find Herbs")==6)
    for i=10,33 do assert(lib:GetSpellIndex("Spell"..i)==i) end
    assert(not lib:GetSpellIndex("Missing") and not lib:GetSpellIndex("Blink","Rank 9"))
    assert(reads==240,"macro lookup scanned the same spellbook twice")
    moved=true
    fire(reset,"LEARNED_SPELL_IN_TAB")
    assert(lib:GetSpellIndex("Blink")==239 and reads==480)
    moved=false
    fire(reset,"PLAYER_ENTERING_WORLD")
    missing="tab"
    assert(not lib:GetSpellIndex("Blink","Rank 10"))
    missing="overlap"
    assert(lib:GetSpellIndex("Blink")==1)
    missing="slot"
    assert(not lib:GetSpellIndex("Blink","Rank 10"))
    missing=false
    assert(lib:GetSpellIndex("Blink")==240)
    fire(reset,"SPELLS_CHANGED")
    GetNumSpellTabs,GetSpellTabInfo,GetSpellName,BOOKTYPE_SPELL=tabs,info,get,book
    log("PASS: indexed ranks, localized macros, duplicate IDs, moved and incomplete spell tabs")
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
    macro="/cast blink"
    fire(f,"UPDATE_MACROS") tick(f)
    assert(ActionButton1Icon.icon=="blinkIcon")
    local get,macroReads=GetMacroInfo,0
    GetMacroInfo=function(i) macroReads=macroReads+1 return get(i) end
    set("Bars","macroIcons",false) tick(f)
    assert(ActionButton1Icon.icon=="default" and not data.count:IsShown())
    fire(f,"PLAYER_ENTERING_WORLD") tick(f)
    assert(macroReads==0)
    set("Bars","macroIcons",true) tick(f)
    assert(macroReads==36 and ActionButton1Icon.icon=="blinkIcon")
    GetMacroInfo=get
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
    assert(GameTooltip:SetUnit("player")==123 and lines[2]=="Guild  Rank" and lines[3]==DFUI.L("生命").." 500 / 1000")
    UnitHealth=function() return 350 end
    local update=GameTooltip:GetScript("OnUpdate")
    assert(update,"live tooltip updater missing")
    update()
    assert(calls==1 and GameTooltipTextLeft4:GetText()==DFUI.L("生命").." 350 / 1000" and table.getn(lines)==3)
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
    do
        local oldTime,oldTarget=GetTime,DFUI.tempDB.Tooltip.showTargetTarget
        local clock,target=100,"Vendor"
        GetTime=function() return clock end
        UnitName=function(u) if u=="playertarget" then return target end return oldName(u) end
        UnitExists=function(u) if u=="playertarget" then return target~=nil end return oldExists(u) end
        set("Tooltip","showTargetTarget",true)
        lines={} GameTooltip:SetUnit("player")
        local line=GameTooltipTextLeft5
        assert(line and strfind(line:GetText(),"Vendor",1,true))
        UnitHealth=function() return 350 end
        local changed=find("Tooltip","PLAYER_TARGET_CHANGED")
        target=oldName("player")
        changed:GetScript("OnEvent")()
        assert(strfind(line:GetText(),target,1,true),"player target change waited for polling")
        clock=101
        update()
        assert(strfind(line:GetText(),target,1,true) and strfind(GameTooltipTextLeft4:GetText(),"350",1,true))
        target=nil
        changed:GetScript("OnEvent")()
        assert((line:GetText() or "")=="","target lingered after clearing")
        clock,target=103,"Replacement"
        update()
        assert(strfind(line:GetText(),target,1,true) and table.getn(lines)==4)
        line:SetText("foreign")
        clock,target=104,"Other"
        update()
        assert(line:GetText()=="foreign")
        set("Tooltip","unitDetails",false)
        target=nil
        lines={} GameTooltip:SetUnit("player")
        assert(not next(lines))
        clock,target=105,"NewTarget"
        update()
        assert(table.getn(lines)==1 and strfind(GameTooltipTextLeft2:GetText(),target,1,true))
        GameTooltipTextLeft1:SetText("unrelated item")
        clock,target=106,"Enemy"
        update()
        assert(strfind(GameTooltipTextLeft2:GetText(),"NewTarget",1,true))
        GetTime,UnitName,UnitExists,UnitHealth=oldTime,oldName,oldExists,hp
        set("Tooltip","showTargetTarget",oldTarget)
        log("PASS: stationary tooltip target switches, loss, acquisition, HP and line reuse")
    end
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
    assert(DFUIItemSearch:IsShown() and bag.alpha==.2 and not icon.gray and bag.last:IsShown())
    assert(string.find(bag.last.tex[1],"slot_blue.tga",1,true) and bag.last.alpha==1)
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
    local bankTrim=bank:CreateTexture()
    bank.dfuiBankTrim=bankTrim
    key:SetAlpha(.75) bank:SetAlpha(.6)
    local getLink=GetContainerItemLink
    GetContainerItemLink=function(bag,slot)
        if bag==-1 then return "|Hitem:20:0:0:0|h[Bank]|h" end
        if bag==-2 then return "|Hitem:21:0:0:0|h[Key]|h" end
        return getLink(bag,slot)
    end
    DFUIItemSearch:SetText("key") tick(f)
    assert(key.alpha==.75 and bank.alpha<.2)
    assert(string.find(bankTrim.tex[1],"slot_neutral.tga",1,true) and bankTrim.alpha==.65)
    q=4 tick(f)
    assert(bank.last==bankTrim and string.find(bankTrim.tex[1],"slot_epic.tga",1,true) and bankTrim.alpha==1)
    set("Items","qualityBorders",false) tick(f)
    assert(bank.last==bankTrim and string.find(bankTrim.tex[1],"slot_neutral.tga",1,true) and bankTrim.alpha==.65)
    set("Items","qualityBorders",true) q=1
    DFUIItemSearch:SetText("bank") tick(f)
    assert(bank.alpha==.6 and key.alpha<.2)
    assert(DFUIItemSearch:GetScript("OnTabPressed") and DFUIItemSearch.clearButton,"no tab or click to clear bag filter")
    DFUIItemSearch:GetScript("OnTabPressed")() tick(f)
    assert(key.alpha==.75 and bank.alpha==.6 and DFUIItemSearch.text=="")
    DFUIItemSearch:SetText("nomatch") tick(f)
    DFUIItemSearch.clearButton:GetScript("OnClick")() tick(f)
    assert(key.alpha==.75 and bank.alpha==.6 and not icon.gray)
    local bankIcon=CreateFrame(nil,"BankFrameItem1IconTexture")
    bankIcon.IsDesaturated,bankIcon.SetDesaturated=icon.IsDesaturated,icon.SetDesaturated
    for _,locked in ipairs({true,false}) do
        icon:SetDesaturated(not locked)
        bankIcon:SetDesaturated(not locked)
        DFUIItemSearch:SetText("noMatch") tick(f)
        assert(icon.gray==not locked and bankIcon.gray==not locked)
        icon:SetDesaturated(locked)
        bankIcon:SetDesaturated(locked)
        DFUIItemSearch:SetText("other") tick(f)
        DFUIItemSearch:SetText("") tick(f)
        assert(icon.gray==locked and bankIcon.gray==locked and bag.alpha==1 and bank.alpha==.6)
    end
    log("PASS: native bag and bank lock changes survive re-filter and clear")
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
    GetInventorySlotInfo=function(s) return s end
    db.ItemCompare.enableItemCompare=false
    runModule("ItemCompare")
    local first,second=DFUICompareTooltip1,DFUICompareTooltip2
    for _,tip in ipairs({first,second}) do
        tip.NumLines=function() return 0 end
        tip.SetInventoryItem=function(s,u,id) s.id=id return not s.empty end
    end
    set("ItemCompare","enableItemCompare",true)
    local checker=frames[table.getn(frames)]
    assert(checker.source=="ItemCompare","item comparison cannot be enabled after login")
    IsShiftKeyDown=function() return true end
    for item,pair in pairs({FINGER={"Finger0Slot","Finger1Slot"},TRINKET={"Trinket0Slot","Trinket1Slot"},WEAPON={"MainHandSlot","SecondaryHandSlot"}}) do
        GameTooltipTextLeft1:SetText(item)
        tick(checker)
        assert(first.id==pair[1] and second.id==pair[2])
    end
    IsShiftKeyDown=noop tick(checker)
    assert(not first:IsShown() and not second:IsShown() and GameTooltip:IsShown())
    make("AtlasLootTooltip AtlasLootTooltip2 AtlasLootTooltipTextLeft1 AtlasLootTooltip2TextLeft1")
    function AtlasLootTooltip:NumLines() return 1 end
    AtlasLootTooltip2.NumLines=AtlasLootTooltip.NumLines
    AtlasLootTooltipTextLeft1:SetText("FINGER")
    AtlasLootTooltip2TextLeft1:SetText("TRINKET")
    GameTooltip:Hide()
    AtlasLootTooltip2:Hide()
    IsShiftKeyDown=function() return true end
    tick(checker)
    assert(first:IsShown() and first.point[2]==AtlasLootTooltip,"no AtlasLoot comparison")
    AtlasLootTooltip:Hide()
    AtlasLootTooltip2:Show()
    first.empty=true
    tick(checker)
    assert(not first:IsShown() and second:IsShown())
    assert(second.id=="Trinket1Slot" and second.point[2]==AtlasLootTooltip2)
    AtlasLootTooltip2:Hide() tick(checker)
    assert(not second:IsShown())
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
    do
        local clock,now,limit=GetTime,100,db.Cooldowns.minDuration
        GetTime=function() return now end
        assert(db.Cooldowns.lastSecondTenths==false)
        set("Cooldowns","minDuration",3)
        CooldownFrame_SetTimer(cd,100,2,1)
        assert(not cd.cdText:IsShown())
        CooldownFrame_SetTimer(cd,100,3,1)
        local function expect(t,label)
            now=t
            tick(cd.cdText)
            assert(cd.cdText:IsShown() and cd.cdText.text.text==label,"cooldown at "..t)
        end
        do
            local text=cd.cdText.text
            local write,writes=text.SetText,0
            text.SetText=function(self,v) writes=writes+1 write(self,v) end
            expect(100.2,"3")
            expect(100.4,"3")
            text.SetText=write
            assert(writes==0,"unchanged cooldown writes: "..writes)
            text:SetText("external")
            expect(100.6,"3")
        end
        expect(101.5,"2")
        expect(102,"1")
        expect(102.5,"1")
        set("Cooldowns","lastSecondTenths",true)
        assert(cd.cdText.text.text=="0.5")
        expect(102.9,"0.1")
        expect(102.99,"0.1")
        now=103
        tick(cd.cdText)
        assert(not cd.cdText:IsShown())
        set("Cooldowns","minDuration",0)
        CooldownFrame_SetTimer(cd,103,1.5,1)
        assert(not cd.cdText:IsShown())
        CooldownFrame_SetTimer(cd,0,0,0)
        set("Cooldowns","lastSecondTenths",false)
        set("Cooldowns","minDuration",limit)
        GetTime=clock
    end
    cd.noCooldownCount=true
    CooldownFrame_SetTimer(cd,GetTime(),25,1)
    set("Cooldowns","showText",true)
    assert(not cd.cdText:IsShown())
    local mode,prior=db.Nameplates.renderMode,DFUI.Plates.active
    local plates=DFUI_Libs.libnameplate
    DFUI:SetTempDBNoCallback("Nameplates","renderMode","full")
    assert(mode=="basic" and plates:Mode()=="basic","pending mode took shared cooldown ownership")
    -- Recreate the login decision for a full renderer on the same test buttons.
    plates.loadedMode=nil
    plates:RememberLogin()
    assert(plates:Mode()=="full")
    DFUI.Plates.active=DFUI.Plates:Read({dfui={useSharedTimers="1"},appearance={cd={blizzard="1",font_size_blizz="19",dynamicsize="0"}}})
    local shared=dofile("tests/plate_trace.lua")(DFUI.Plates.active.config)
    DFUI.Plates.active.config=shared
    cd.noCooldownCount=nil
    cd.dfuiSource="blizzard"
    CooldownFrame_SetTimer(cd,GetTime(),30,1)
    assert(cd.cdText:IsShown() and cd.cdText.text.dfSize==19)
    do
        local previous=DFUI.Plates.active
        local input={dfui={useSharedTimers="1"}}
        DFUI.Plates.active=DFUI.Plates:Read(input)
        assert(not input.appearance and not DFUI.Plates.active.config.foreignText)
        DFUI:SetTempDBNoCallback("Cooldowns","enabled",false)
        CooldownFrame_SetTimer(cd,GetTime(),30,1)
        assert(cd.cdText:IsShown(),"sharing style or staging reload hid ordinary action cooldown")
        DFUI:SetTempDBNoCallback("Cooldowns","enabled",true)
        input.appearance={cd={blizzard="0"}}
        DFUI.Plates.active=DFUI.Plates:Read(input)
        CooldownFrame_SetTimer(cd,GetTime(),30,1)
        assert(not cd.cdText:IsShown(),"explicit Blizzard opt-out lost")
        DFUI.Plates.active=previous
        CooldownFrame_SetTimer(cd,GetTime(),30,1)
    end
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
    plates.loadedMode=nil
    plates:RememberLogin()
    assert(plates:Mode()==mode)
    log("PASS: cooldown enable after login, cancel, GCD, aura exclusion, shared style")
end
do
    make("MultiBarRight MainMenuBarBackpackButton")
    DFUI.PWB_Panel=nil
    DFUI_FRAMEPOS={MultiBarRight={point="RIGHT",ox=0,oy=-16},DFUI_TrackBtn={point="TOPRIGHT",ox=-301,oy=-50}}
    local priorStart,priorStop=function() end,function() end
    PlayerFrame:SetScript("OnDragStart",priorStart)
    PlayerFrame:SetScript("OnDragStop",priorStop)
    runModule("Frames")
    fire(find("Frames","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
    for _,frame in ipairs({PlayerFrame,TargetFrame,MultiBarRight,MainMenuBarBackpackButton}) do
        assert(frame._dfMovableInit)
    end
    assert(MultiBarRight.point[1]=="RIGHT" and MultiBarRight.point[5]==-16)
    assert(DFUI_TrackBtn.point[2]==UIParent and DFUI_TrackBtn.point[4]==-301 and DFUI_TrackBtn.point[5]==-50)
    assert(PlayerFrame:GetScript("OnDragStart")==priorStart and PlayerFrame:GetScript("OnDragStop")==priorStop)
    assert(DFUI.Interaction.editor.collect and not DFUI.activeScripts.FrameControlScript)
    DFUI_FRAMEPOS.DFUI_questframe=DFUI:CopyFramePos(DFUI.defaultFramePos.DFUI_questframe)
    set("Map","headerBelow",true)
    DFUI:RestoreFramePositions()
    assert(DFUI_questframe.point[2]==DurabilityFrame and DFUI_TrackBtn.point[2]==UIParent)
    DFUI_FRAMEPOS.MiniMapMailFrame={point="TOPRIGHT",ox=-327,oy=-77}
    DFUI:RestoreFramePositions()
    assert(MiniMapMailFrame.point[2]==UIParent and MiniMapMailFrame.point[4]==-327)
    DFUI_FRAMEPOS.MiniMapMailFrame=nil
    DFUI:RestoreFramePositions()
    assert(MiniMapMailFrame.point[2]==MinimapTopPanel and MiniMapMailFrame.point[4]==-2 and MiniMapMailFrame.point[5]==-1)
    DFUI_FRAMEPOS.DFUI_questframe={point="TOPRIGHT",ox=-410,oy=-260}
    DFUI:RestoreFramePositions()
    assert(DFUI_questframe.point[2]==UIParent and DFUI_questframe.point[4]==-410)
    DFUI_FRAMEPOS.DFUI_questframe=nil
    set("Map","headerBelow",false)
    log("PASS: movable frame registration preserves native handlers and right bar anchor")
end

do
    local base=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=base(kind,name,parent,template)
        function f:GetNormalTexture() return base() end
        f.GetPushedTexture=f.GetNormalTexture
        f.GetHighlightTexture=f.GetNormalTexture
        f.GetCheckedTexture=f.GetNormalTexture
        function f:CreateTexture(key)
            local t=track(base(nil,key))
            function t:SetTexCoord(...) self.uv=arg end
            return t
        end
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
    make("PetActionButton1NormalTexture2")
    local petNormal=PetActionButton1NormalTexture2
    function PetActionButton1:GetNormalTexture() return petNormal end
    function petNormal:SetTexCoord(...) self.uv=arg end
    function petNormal:SetAllPoints(owner) self.owner=owner end
    local families={"Action","BonusAction","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","Shapeshift","PetAction"}
    local standard="Interface\\Icons\\Spell_Frost_FrostBolt02"
    local oldText,oldPet,oldSlot=GetActionText,GetPetActionInfo,ActionButton_GetPagedID
    local oldAction,oldShape,oldUpdate=ActionButton_Update,ShapeshiftBar_UpdateState,PetActionBar_Update
    local page,token=1,false
    ActionButton_Update,ShapeshiftBar_UpdateState,PetActionBar_Update=noop,noop,noop
    ActionButton_GetPagedID=function() return page end
    GetActionText=function(id) if id==2 then return "macro" end end
    GetPetActionInfo=function(i) return "pet","",standard,token end
    for _,prefix in ipairs(families) do
        local t=_G[prefix.."Button1Icon"]
        t.art=standard
        function t:GetTexture() return self.art end
        function t:SetTexCoord(...) self.uv=arg end
    end
    local probe=DFUI.HUDTextureReady
    local available=GetLocale()=="zhCN"
    function DFUI.HUDTextureReady(path)
        if path==DFUI.ActionButtonArt.path then return available end
        return probe(path)
    end
    local hover,down=ActionButton1:CreateTexture(),ActionButton1:CreateTexture()
    function ActionButton1:GetHighlightTexture() return hover end
    function ActionButton1:GetPushedTexture() return down end
    local width=ActionButton1:GetWidth()
    runModule("Bars")
    do
        local values={hotkeyX=5,hotkeyY=-4,macroX=-3,macroY=6,hotkeyShow=false,macroShow=false,
            hotkeyScale=1.2,macroScale=1.1,hotkeyColour={.1,.2,.3},macroColour={.4,.5,.6},hotkeyFont="Expressway"}
        local saved={}
        for k,v in pairs(values) do saved[k]=db.Bars[k] db.Bars[k]=v end
        local function observe(t)
            function t:SetFont(...) if arg[1]~=nil and arg[2]~=nil then self._needsFont=false end; self.font=arg self.writes=(self.writes or 0)+1 end
            function t:SetTextColor(...) self.rgb=arg end
            return t
        end
        local b=ActionButton2
        local create,point,placed=b.CreateFontString,b.SetPoint,0
        function b:CreateFontString(...) return observe(create(self,unpack(arg))) end
        function b:SetPoint(...)
            if arg[1]=="BOTTOMLEFT" and arg[2]==DFUI.mainBar then placed=placed+1 end
            point(self,unpack(arg))
        end
        local macro=observe(ActionButton2Name)
        fire(find("Bars","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
        DFUI.HUDTextureReady=probe
        assert(width==ActionButton1:GetWidth())
        if available then
            assert(hover.uv[3]==48/128 and hover.uv[4]==93/128)
            assert(down.tex[1]==DFUI.ActionButtonArt.path and down.uv[1]==49/128 and down.uv[2]==95/128)
        end
        b.CreateFontString,b.SetPoint=create,point
        local hot=b.DFUI_KeybindText
        local function check(t,key,anchor,size)
            local d=db.Bars
            assert(t.font[1]==DFUI:GetEnv().GetFontPath(d.hotkeyFont) and t.font[2]==size*d[key.."Scale"] and t.font[3]=="OUTLINE")
            assert(t.point[1]==anchor and t.point[2]==b and t.point[3]==anchor)
            assert(t.point[4]==d[key.."X"] and t.point[5]==d[key.."Y"] and t:IsShown()==d[key.."Show"])
            for i=1,3 do assert(t.rgb[i]==d[key.."Colour"][i]) end
        end
        assert(placed==1 and hot.writes==1 and macro.writes==1,"repeated bar initialization")
        check(hot,"hotkey","BOTTOM",10)
        check(macro,"macro","TOP",9)
        for k,v in pairs(saved) do set("Bars",k,v) end
        check(hot,"hotkey","BOTTOM",10)
        check(macro,"macro","TOP",9)
        local get=GetBindingKey
        GetBindingKey=function(key) if key=="ACTIONBUTTON2" then return "SHIFT-2" end end
        fire(DFUI_HotkeyBinding,"UPDATE_BINDINGS")
        assert(hot.text=="S-2")
        GetBindingKey=get
        fire(DFUI_HotkeyBinding,"UPDATE_BINDINGS")
        assert(hot.text=="")
        log("PASS: single bar layout, custom text, immediate settings and binding refresh")
    end
    for _,prefix in ipairs(families) do
        local t=_G[prefix.."Button1Icon"]
        assert(t.uv and t.uv[1]==4/64 and t.uv[4]==60/64,prefix)
    end
    this=ActionButton1
    page=2 ActionButton_Update()
    assert(ActionButton1Icon.uv[1]==0 and ActionButton1Icon.uv[2]==1)
    page=1 ActionButton_Update()
    assert(ActionButton1Icon.uv[1]==4/64)
    ActionButton1Icon:Hide() ActionButton_Update()
    assert(ActionButton1Icon.uv[1]==0)
    ActionButton1Icon:Show()
    ActionButton1Icon.art="Interface\\AddOns\\Example\\custom.tga"
    ActionButton_Update()
    assert(ActionButton1Icon.uv[2]==1)
    ShapeshiftButton1Icon:Hide() ShapeshiftBar_UpdateState()
    assert(ShapeshiftButton1Icon.uv[1]==0)
    ShapeshiftButton1Icon:Show() ShapeshiftBar_UpdateState()
    assert(ShapeshiftButton1Icon.uv[1]==4/64)
    token=true PetActionBar_Update()
    assert(PetActionButton1Icon.uv[1]==0)
    token=false PetActionBar_Update()
    assert(PetActionButton1Icon.uv[1]==4/64)
    do
        local hud,ctl=DFUI.hudParts,DFUI.hudBars
        local prevBonus,prevHas,prevMulti=GetBonusBarOffset,HasAction,db.Bars.multiBarOneShow
        local offset=0
        GetBonusBarOffset=function() return offset end
        HasAction=function(id) return id==1 end
        local watch=find("Bars","PLAYER_REGEN_DISABLED")
        local a,b=ActionButton1,BonusActionButton1
        local function observe(button)
            function button:SetAlpha(v) self.opacity=v end
            function button:EnableMouse(v) self.mouse=v end
            function button:IsMouseEnabled() return true end
        end
        observe(a) observe(b) observe(ActionButton12)
        -- Previously saved styles must not override Dragonflight or discard layout controls.
        local parts={DFUI_MainBar={x=0,y=0,scale=1,skin=2,buttons=8,visibility=2,empty=3},
            MultiBarBottomLeft={x=0,y=0,scale=1,visibility=3,empty=2},
            DFUI_ShapeshiftBar={x=0,y=0,scale=1,visibility=4},
            DFUI_PetBar={x=0,y=0,scale=1,visibility=2}}
        set("Bars","multiBarOneShow",true)
        fire(watch,"PLAYER_REGEN_ENABLED")
        local saved=hud:Validate(parts)
        assert(saved.DFUI_MainBar.skin==nil and parts.DFUI_MainBar.skin==2)
        hud:RefreshOptions(saved)
        assert(strfind(DFUI_LeftGryphon.tex[1],"GryphonNew") and strfind(DFUI_RightGryphon.tex[1],"GryphonNew"))
        assert(DFUI_LeftGryphon:GetHeight()==180*db.Bars.gryphoonScale)
        assert(strfind(DFUI_ActionButtonBg1.tex[1],"HDActionBarBtn.tga",1,true))
        for _,rim in ipairs({a.DFUI_BorderOverlay,b.DFUI_BorderOverlay,MultiBarBottomLeftButton1.DFUI_BorderOverlay,
            PetActionButton1.DFUI_BorderOverlay,ShapeshiftButton1.DFUI_BorderOverlay,ctl.buttons[MultiBarBottomLeftButton1].rim}) do
            if available then
                assert(rim.tex[1]==DFUI.ActionButtonArt.path and rim.uv[1]==1/128 and rim.uv[2]==47/128)
            else
                assert(strfind(rim.tex[1],"border.blp",1,true))
            end
        end
        assert(not DFUI_PetBar:IsShown() and not DFUI_ShapeshiftBar:IsShown() and MultiBarBottomLeft:IsShown())
        assert(a.opacity==0 and b.opacity==0 and not a.mouse and not b.mouse and not DFUI_GryphonContainer:IsShown())
        assert(ctl.buttons[MultiBarBottomLeftButton1].back:IsShown())
        offset=1
        fire(find("Bars","UPDATE_BONUS_ACTIONBAR"),"UPDATE_BONUS_ACTIONBAR")
        assert(not a.mouse and not b.mouse)
        fire(watch,"PLAYER_REGEN_DISABLED")
        assert(not a.mouse and b.mouse and DFUI_GryphonContainer:IsShown() and DFUI_PetBar:IsShown())
        assert(not MultiBarBottomLeft:IsShown() and not DFUI_ShapeshiftBar:IsShown())
        assert(not ActionButton12.mouse and not DFUI_ActionButtonBg12:IsShown())
        offset=0
        fire(find("Bars","UPDATE_BONUS_ACTIONBAR"),"UPDATE_BONUS_ACTIONBAR")
        assert(a.mouse and a.opacity==db.Bars.mainBarAlpha and not ActionButton12.mouse)
        this=a page=2 ActionButton_Update()
        assert(not DFUI_ActionButtonBg1:IsShown() and not a.DFUI_BorderOverlay:IsShown())
        page=1 ActionButton_Update()
        assert(DFUI_ActionButtonBg1:IsShown() and a.DFUI_BorderOverlay:IsShown())
        fire(watch,"PLAYER_REGEN_ENABLED")
        assert(not a.mouse and not b.mouse and MultiBarBottomLeft:IsShown())
        hud:RefreshOptions({})
        assert(a.mouse and b.mouse and ActionButton12.mouse and DFUI_ActionButtonBg12:IsShown())
        assert(not ctl.buttons[MultiBarBottomLeftButton1].back:IsShown() and DFUI_ShapeshiftBar:IsShown())
        assert(strfind(DFUI_LeftGryphon.tex[1],"GryphonNew"))
        set("Bars","multiBarOneShow",prevMulti)
        GetBonusBarOffset,HasAction=prevBonus,prevHas
        log("PASS: Dragonflight fallback for old layouts, empty/paged slots, limits, combat, form switch and mouse restore")
    end
    GetActionText,GetPetActionInfo,ActionButton_GetPagedID=oldText,oldPet,oldSlot
    ActionButton_Update,ShapeshiftBar_UpdateState,PetActionBar_Update=oldAction,oldShape,oldUpdate
    log("PASS: eight icon families, paged macro, empty, external art, forms and pet tokens")
    assert(petNormal.owner==PetActionButton1 and PetActionButton1.DFUI_BorderOverlay:IsShown())
    assert(petNormal.uv[1]==20/64 and petNormal.uv[2]==44/64 and petNormal.uv[3]==20/64 and petNormal.uv[4]==44/64)
    assert(not ShapeshiftButton1NormalTexture:IsShown() and ShapeshiftButton1.DFUI_BorderOverlay:IsShown())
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
    make("MainMenuBarBackpackButton MainMenuBarBackpackButtonIconTexture MainMenuBarBackpackButtonNormalTexture CharacterBag0Slot CharacterBag1Slot CharacterBag2Slot CharacterBag3Slot KeyRingButton")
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
    do
        local oldPortrait=SetPortraitToTexture
        SetPortraitToTexture=function(icon,path) icon.roundPath=path end
        local function remember(button,state)
            local tex=CreateFrame()
            button["Get"..state.."Texture"]=function() return tex end
        end
        for i=0,4 do
            local slot=i==4 and KeyRingButton or _G["CharacterBag"..i.."Slot"]
            for _,state in ipairs({"Normal","Pushed","Highlight","Checked"}) do remember(slot,state) end
        end
        runModule("Bags")
        fire(find("Bags","PLAYER_ENTERING_WORLD"),"PLAYER_ENTERING_WORLD")
        local function checkArt(region,x,y)
            assert(region.w==30.5 and region.h==30.5)
            assert(region.point[1]=="CENTER" and region.point[2]==x and region.point[3]==y)
        end
        assert(string.find(KeyRingButton.Icon.roundPath,"KeyRing-Bag-Icon",1,true))
        assert(KeyRingButton.Icon.w==22 and KeyRingButton.Icon.h==22)
        checkArt(KeyRingButton.Border,1.25,-1)
        checkArt(KeyRingButton:GetNormalTexture(),1.25,-1)
        checkArt(KeyRingButton:GetPushedTexture(),1.25,-1.25)
        checkArt(KeyRingButton:GetHighlightTexture(),1.25,-1.25)
        local refresh=find("Bags","BAG_UPDATE")
        set("Bags","showBags",true)
        local icons=0
        GetInventoryItemTexture=function() icons=icons+1 return "equipped" end
        for i=1,20 do fire(refresh,"BAG_UPDATE") end
        tick(refresh)
        assert(icons==4 and not refresh:IsShown())
        for i=0,3 do
            local slot=_G["CharacterBag"..i.."Slot"]
            local icon=_G["CharacterBag"..i.."SlotIconTexture"]
            assert(icon:IsShown() and icon.roundPath=="equipped" and icon.w==22 and icon.h==22)
            checkArt(slot.Border,1,-1)
            checkArt(slot:GetNormalTexture(),1,-1)
            checkArt(slot:GetPushedTexture(),1,-1)
            checkArt(slot:GetCheckedTexture(),1.25,-1.25)
            checkArt(slot:GetHighlightTexture(),1.25,-1.25)
        end
        GetInventoryItemTexture=noop
        fire(refresh,"BAG_UPDATE") tick(refresh)
        for i=0,3 do assert(not _G["CharacterBag"..i.."SlotIconTexture"]:IsShown()) end
        local info,reads=GetContainerItemInfo,0
        GetContainerItemInfo=function() reads=reads+1 end
        fire(refresh,"BAG_UPDATE") tick(refresh)
        assert(reads==0 and not MainMenuBarBackpackButton.FreeSlotsText)
        GetContainerItemInfo=info
        log("PASS: bag icon batching without a capacity counter or extra scan")
        SetPortraitToTexture=oldPortrait
        log("PASS: round keyring and four bag slots, aligned states and bag updates")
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
    do
        local button=CharacterMicroButton
        local face=track(CreateFrame())
        MicroButtonPortrait=face
        face:Show()
        function face:SetTexCoord(...) self.uv=arg end
        local states={"Normal","Pushed","Highlight"}
        for _,state in ipairs(states) do
            local t=track(CreateFrame())
            t.SetTexCoord=face.SetTexCoord
            button["Set"..state.."Texture"]=function(_,path) t:SetTexture(path) end
            button["Get"..state.."Texture"]=function() return t end
        end
        local oldClass=UnitClass
        local token
        UnitClass=function(unit) assert(unit=="player") return "player",token end
        local function original() end
        button:SetScript("OnClick",original)
        button:SetScript("OnEnter",original)
        button:SetScript("OnUpdate",original)
        button:SetScript("OnEvent",function()
            if event=="UNIT_PORTRAIT_UPDATE" and arg1=="player" then SetPortraitTexture(face,arg1) end
        end)
        runModule("Micro")
        assert(not face:IsShown() and button.w==20 and button.h==30)
        assert(button:GetScript("OnClick")==original and button:GetScript("OnEnter")==original)
        assert(button:GetScript("OnUpdate")==original)
        local normal=button:GetNormalTexture()
        assert(strfind(normal.tex[1],"uimicromenu2x.tga",1,true))
        local listener
        for _,f in ipairs(frames) do
            if f.source=="Micro" and rawget(f,"ADDON_LOADED") and rawget(f,"PLAYER_ENTERING_WORLD") then listener=f end
        end
        token="HUNTER"
        fire(assert(listener),"PLAYER_ENTERING_WORLD")
        assert(normal.uv[1]==226/512)
        for i,job in ipairs({"WARRIOR","MAGE","ROGUE","DRUID","HUNTER","SHAMAN","PRIEST","WARLOCK","PALADIN"}) do
            token=job
            for _,color in ipairs({false,true}) do
                set("Micro","switchColor",color)
                fire(button,"UNIT_PORTRAIT_UPDATE","player")
                assert(not face:IsShown())
                for j,state in ipairs(states) do
                    local t=button["Get"..state.."Texture"](button)
                    local x,y=(i-1)*56+2,(j-1+(color and 0 or 3))*80+5
                    assert(strfind(t.tex[1],"player-classes.tga",1,true))
                    assert(t.uv[1]==x/512 and t.uv[2]==(x+51)/512)
                    assert(t.uv[3]==y/512 and t.uv[4]==(y+70)/512)
                end
            end
        end
        set("Micro","microDarkMode",.3)
        assert(normal.tint[1]==.7)
        set("Micro","microDarkMode",0)
        UnitClass=oldClass
        fire(listener,"PLAYER_ENTERING_WORLD")
        log("PASS: micro class icons, login fallback, 54 regions, native scripts and tint")
    end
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
        local tint=b.hp.baseColor
        for _,hp in ipairs({800,150,650}) do
            value=hp
            fire(driver,"UNIT_HEALTH",b.unit)
            assert(b.hp.val==hp,"raid health waited for OnUpdate")
        end
        assert(b.hp.baseColor==tint,"health-only events recreated the raid tint")
        UnitIsDeadOrGhost=function(u) return u==b.unit end
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(b.hp.baseColor~=tint and b.hp.baseColor[1]==.28)
        tint=b.hp.baseColor
        assert(b.status and b.hp.val==0 and b.flash.text=="","stale live raid cell")
        UnitIsDeadOrGhost=dead
        fire(driver,"UNIT_HEALTH",b.unit)
        assert(not b.status and b.hp.val==650 and b.hp.baseColor~=tint,"stale dead raid cell")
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
    -- 名单没变时仍刷新每个成员的状态，但不重写同样的名字。
    assert(calls==40 and labels==0 and not next(R.pending),"stable roster calls "..calls.." labels "..labels)
    for unit,cell in pairs(R.units) do assert(R:Valid(cell) and cell.lastLabel and cell.label:GetText()~="",unit) end
    calls=0
    R.RequestLayout()
    tick(driver)
    assert(calls==40 and labels==40 and not next(R.pending),"requested layout did not rebind")
    R.Update,DFUI.Typography.RaidName,UnitHealth=update,rename,health
    log("PASS: immediate raid health, death, resurrection, resources, label reuse, targeting and roster invalidation")
    do
        R:SetEditorMuted(true)
        fire(driver,"RAID_ROSTER_UPDATE")
        local layout=R.Layout
        R.Layout=function() error("roster refresh failure") end
        local err=R:SetEditorMuted(false)
        assert(err and R.layoutPending and not R.grid:IsShown())
        R.Layout=layout
        tick(driver)
        assert(not R.layoutPending and R.grid:IsShown() and R:Valid(b),"failed roster not recovered")
    end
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
    -- Basic plates no longer initialize libdebuff before Auras. Keep the
    -- real named tooltip here so both startup orders exercise the same scan.
    DFUI_Libs.libtipscan.GetScanner=function(self,name)
        if name=="libdebuff" then return scan(self,name) end
        if name=="aura_timer" then
            local id
            return {SetPlayerBuff=function(_,i) id=i end,SetUnitBuff=noop,
                GetLine=function() if id then return "buff"..id end end}
        end
        return {SetPlayerBuff=noop,SetUnitBuff=noop,GetLine=noop}
    end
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
        local art,a=DFUI.PartyArt,DFUI.tempDB.Auras
        local live,x,y=art.active,a.partyAuraX,a.partyAuraY
        for i=1,4 do
            local anchor=_G["DFUI_AuraAnchor_Party"..i]
            function anchor:SetParent(p) self.partyParent=p end
            function anchor:GetParent() return self.partyParent end
        end
        local function check(px,py,expectedX,expectedY,follow)
            set("Auras","partyAuraX",px)
            set("Auras","partyAuraY",py)
            assert(a.partyAuraX==px and a.partyAuraY==py)
            for i=1,4 do
                local anchor=_G["DFUI_AuraAnchor_Party"..i]
                local member=_G["PartyMemberFrame"..i]
                local point=anchor.point
                assert(anchor.partyParent==(follow and member or UIParent))
                assert(point[1]=="TOPLEFT" and point[2]==member and point[3]=="BOTTOMLEFT")
                assert(point[4]==expectedX and point[5]==expectedY)
                if follow then
                    for _,scale in ipairs({.7,.9,1,1.3}) do
                        assert((53-point[5])*scale>37*scale+1,"aura covers party power")
                    end
                end
            end
        end
        art.active=true
        check(41,20,48,10,true)
        check(48,10,48,10,true)
        check(30,-2,30,-2,false)
        check(70,4,70,4,false)
        art.active=false
        check(41,20,41,20,false)
        art.active=live
        set("Auras","partyAuraX",x) set("Auras","partyAuraY",y)
        log("PASS: party aura anchors at four scales, old and new Expedition, custom and native")
    end
    do
        local f=find("Auras","PARTY_MEMBER_ENABLE")
        local scanner=DFUI_Libs.libdebuff
        assert(scanner.onAuraUpdate==f:GetScript("OnEvent") and not rawget(f,"UNIT_AURA"))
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
            fire(scanner,"UNIT_AURA","party2")
            assert(icon:IsShown() and not otherIcon:IsShown(),"missing party debuff in event")
            DFUI.editorHidesParty=true DFUI.RefreshPartyAuras()
            fire(scanner,"UNIT_AURA","party2")
            assert(not icon:IsShown(),"floating debuff over editor")
            DFUI.editorHidesParty=false DFUI.RefreshPartyAuras()
            assert(icon:IsShown(),"party debuff missing after editor")
            local firstY=icon.point[5]
            local size=DFUI:GetTempDB("Auras","partyAuraSize")
            local gap=DFUI:GetTempDB("Auras","partyAuraSpacing")
            local per=DFUI:GetTempDB("Auras","partyAurasPerRow")
            for _,n in ipairs({1,per,per+1,0}) do
                UnitBuff=function(u,i) if u=="party2" and i<=n then return "buff"..i end end
                fire(scanner,"UNIT_AURA","party2")
                local rows=math.ceil(n/per)
                local shift=n==0 and 0 or rows*(size+gap)+math.max(0,5-gap)
                assert(icon.point[5]==firstY-shift,"party debuff group gap")
            end
            UnitBuff=function(u,i) if u=="party2" and i<=4 then return "buff"..i end end
            local base=DFUI.tempDB.Auras
            local x=base.partyAuraX
            DFUI:PreviewAuraLayout({partyAuraX=42,partyAuraSize=25,partyAuraSpacing=3,partyAurasPerRow=3})
            assert(DFUI_AuraAnchor_Party2.point[4]==42 and icon.point[5]==firstY-58)
            fire(scanner,"UNIT_AURA","party2")
            assert(icon.point[5]==firstY-58 and icon:GetWidth()==25 and base.partyAuraSize==size and base.partyAuraX==x)
            DFUI:PreviewAuraLayout(nil)
            assert(icon:GetWidth()==size and icon.point[5]==firstY-(size+gap)-math.max(0,5-gap))
            UnitBuff=buff
            UnitDebuff=debuff
            fire(scanner,"UNIT_AURA","party2")
            assert(not icon:IsShown() and not icon.timerStart,"stale party debuff after dispel")
            tooltip.NumLines=lines
        end
        UnitBuff=function(u,i)
            if i==1 then snaps=snaps+1 end
            if i==16 then
                if u=="party2" then reads=reads+1 else other=other+1 end
            end
        end
        for i=1,10 do fire(scanner,"UNIT_AURA","party2") end
        assert(snaps==20 and reads==10 and other==0 and not f:GetScript("OnUpdate"),
            "party aura snapshot and draw must complete in the event")
        fire(scanner,"UNIT_AURA","party2")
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
            fire(scanner,"PLAYER_ENTERING_WORLD")
            assert(paints==8)
            fire(f,"PARTY_MEMBERS_CHANGED")
            assert(paints==12)
            fire(f,"RAID_ROSTER_UPDATE")
            assert(paints==16)
            fire(scanner,"UNIT_AURA","party2")
            assert(paints==17 and not f:GetScript("OnUpdate"))
            paints=0
            local nested
            UnitBuff=function(u,i)
                if i==16 and string.find(u,"^party%d$") then
                    paints=paints+1
                    if not nested then
                        nested=u
                        fire(scanner,"UNIT_AURA",u)
                    end
                end
            end
            fire(scanner,"UNIT_AURA","party1")
            fire(scanner,"UNIT_AURA","party2")
            assert(paints==2 and f:GetScript("OnUpdate"),"party aura update lost during a paint")
            tick(f)
            assert(paints==3 and not f:GetScript("OnUpdate"))
            UnitExists,UnitBuff=unit,read
            log("PASS: immediate party aura changes, roster refresh, zone cancellation and nested event recovery")
        end
        DFUI.raidHidesParty=true
        DFUI.RefreshPartyAuras()
        do
            local icon,positive
            for _,btn in ipairs(frames) do
                if rawget(btn,"parentUnit")=="party2" then
                    if rawget(btn,"debuffIndex")==1 then icon=btn end
                    if rawget(btn,"buffIndex")==1 then positive=btn end
                end
            end
            assert(icon and icon.cooldown and positive and not rawget(positive,"cooldown"))
            local shown,reads=icon.IsShown,0
            function icon:IsShown() reads=reads+1 return shown(self) end
            for i=1,40 do fire(f,"RAID_ROSTER_UPDATE") end
            assert(reads==0,"rescanned hidden party auras")
            icon:Show()
            -- The offline widget does not dispatch the native OnShow.
            icon:GetScript("OnShow")()
            fire(f,"RAID_ROSTER_UPDATE")
            icon.IsShown=shown
            assert(reads>0 and not icon:IsShown(),"missed re-shown party aura")
        end
        fire(scanner,"UNIT_AURA","party2")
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
            fire(scanner,"UNIT_AURA","party2")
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
    do
        local function verifyPartyAuras()
            local f=find("Auras","PARTY_MEMBER_ENABLE")
            local art,a=DFUI.PartyArt,DFUI.tempDB.Auras
            local oldArt,hidden,mode,positive,negative=art.active,DFUI.raidHidesParty,a.partyEnhanced,a.partyBuffs,a.partyDebuffs
            local px,py,size,timer=a.partyAuraX,a.partyAuraY,a.partyAuraSize,a.partyShowBuffTimer
            local buff,debuff,connected,canAssist=UnitBuff,UnitDebuff,UnitIsConnected,UnitCanAssist
            local cast,dispel=SHOW_CASTABLE_BUFFS,SHOW_DISPELLABLE_DEBUFFS
            local mouse,slot,cd,tip=MouseIsOver,DFUI_Libs.libdebuff.Slot,CooldownFrame_SetTimer,GameTooltip
            local tooltip=scan(DFUI_Libs.libtipscan,"libdebuff")
            local lines=rawget(tooltip,"NumLines")
            tooltip.NumLines=function() return 0 end
            local one,two=PartyMemberFrame1,PartyMemberFrame2
            local hover,online,nb,nd=one,true,20,10
            local first=table.getn(frames)+1
            local function script(frame,key)
                this=frame
                assert(frame:GetScript(key),key)()
            end
            local function located(parent,x,y)
                for i=first,table.getn(frames) do
                    local b=frames[i]
                    local p=rawget(b,"point")
                    if p and p[2]==parent and p[4]==x and p[5]==y and b:IsShown() then return b end
                end
            end
            local function refresh() fire(DFUI_Libs.libdebuff,"UNIT_AURA","party1") end
            GameTooltip=CreateFrame()
            function GameTooltip:SetUnitDebuff(unit,i) self.tip=unit.."D"..i end
            function GameTooltip:SetUnitBuff(unit,i) self.tip=unit.."B"..i end
            MouseIsOver=function(frame) return hover==frame end
            UnitIsConnected=function() return online end
            UnitCanAssist=function() return true end
            UnitBuff=function(u,i,filter)
                if filter then if i>1 then return end i=3 end
                if (u=="party1" or u=="party2") and i<=nb then return "buff"..i end
            end
            UnitDebuff=function(u,i,filter)
                if filter then if i>1 then return end i=6 end
                if u=="party1" and i<=nd then
                    return "debuff"..i,i==6 and 100 or i,i==6 and "Magic" or "Curse"
                end
            end
            DFUI_Libs.libdebuff.Slot=function(self,u,i)
                local tex,count,kind=UnitDebuff(u,i)
                return tex,count,kind,nil,i==6 and {start=now-2,duration=10} or nil
            end
            CooldownFrame_SetTimer=function(model,start,duration)
                model.left=duration+start-now
                model:Show()
            end
            SHOW_CASTABLE_BUFFS,SHOW_DISPELLABLE_DEBUFFS=nil,nil
            art.active,DFUI.raidHidesParty=true,false
            a.partyEnhanced,a.partyBuffs,a.partyDebuffs=false,true,true
            one:Show() two:Show()
            refresh()
            local row=assert(located(one,48,-43))
            assert(row.w==15 and row.h==15 and row.debuffIndex==6 and row.count.text==(BUFF_STACKS_OVERFLOW or "*"))
            assert(row.cooldown.left==8 and not row.timer:IsShown())
            assert(located(one,65,-43).debuffIndex==1 and not located(one,65,-43).count:IsShown())
            assert(located(one,82,-43).count.text==2 and located(one,99,-43).debuffIndex==3)
            assert(not located(one,116,-43) and not located(one,47,-25))
            script(row,"OnEnter")
            assert(GameTooltip.tip=="party1D6")
            script(one,"OnEnter")
            local panel=assert(located(one,47,-25))
            assert(panel.w==151 and panel.h==66)
            assert(located(panel,127,-25).buffIndex==16 and located(panel,127,-42).debuffIndex==8)
            hover=panel
            script(one,"OnLeave") tick(panel)
            assert(panel:IsShown())
            SHOW_CASTABLE_BUFFS,SHOW_DISPELLABLE_DEBUFFS=1,"1"
            refresh()
            assert(panel.w==32 and panel.h==49 and located(panel,8,-25).debuffIndex==6)
            script(located(panel,8,-8),"OnEnter")
            assert(GameTooltip.tip=="party1B3" and not located(one,65,-43))
            SHOW_CASTABLE_BUFFS,SHOW_DISPELLABLE_DEBUFFS=nil,nil
            nb,nd=0,1
            refresh()
            assert(panel.h==32 and row.debuffIndex==1 and not row.cooldown:IsShown() and not row.count:IsShown())
            nd=0 refresh()
            assert(not panel:IsShown() and not row:IsShown())
            hover=one nb=1 refresh()
            assert(panel:IsShown() and not row:IsShown())
            hover=two script(two,"OnEnter")
            assert(panel.point[2]==two and located(panel,8,-8).parentUnit=="party2")
            hover=nil tick(panel)
            assert(not panel:IsShown())
            hover=one nd=2 script(one,"OnEnter")
            a.partyBuffs=false refresh()
            assert(located(panel,8,-8).debuffIndex==1)
            a.partyDebuffs=false refresh()
            assert(not panel:IsShown() and not row:IsShown())
            a.partyBuffs,a.partyDebuffs=true,true
            online=false fire(f,"PARTY_MEMBER_DISABLE","party1")
            online=true fire(f,"PARTY_MEMBER_ENABLE","party1")
            assert(row:IsShown() and not panel:IsShown())
            script(one,"OnEnter")
            DFUI.editorHidesParty=true DFUI.RefreshPartyAuras()
            script(one,"OnEnter")
            assert(not panel:IsShown() and not row:IsShown(),"hover panel survived roster preview")
            DFUI.editorHidesParty=false DFUI.RefreshPartyAuras()
            assert(row:IsShown() and not panel:IsShown())
            script(one,"OnEnter")
            DFUI.raidHidesParty=true DFUI.RefreshPartyAuras()
            assert(not panel:IsShown() and not row:IsShown())
            DFUI.raidHidesParty=false DFUI.RefreshPartyAuras()
            assert(row:IsShown())
            script(one,"OnEnter")
            nb,nd=0,0
            set("Auras","partyEnhanced",true)
            assert(not panel:IsShown() and not row:IsShown())
            nb,nd=1,1
            set("Auras","partyEnhanced",false)
            assert(row:IsShown() and a.partyAuraX==px and a.partyAuraY==py and a.partyAuraSize==size and a.partyShowBuffTimer==timer)
            UnitBuff,UnitDebuff,UnitIsConnected,UnitCanAssist=buff,debuff,connected,canAssist
            MouseIsOver,DFUI_Libs.libdebuff.Slot,CooldownFrame_SetTimer,GameTooltip=mouse,slot,cd,tip
            tooltip.NumLines=lines
            SHOW_CASTABLE_BUFFS,SHOW_DISPELLABLE_DEBUFFS=cast,dispel
            art.active,DFUI.raidHidesParty=oldArt,hidden
            a.partyEnhanced,a.partyBuffs,a.partyDebuffs=mode,positive,negative
            DFUI.RefreshPartyAuras()
            log("PASS: 10.1 aura caps, hover ownership, native slots, dispels, countdown, roster, visibility and saved options")
        end
        verifyPartyAuras()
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
    local timerSize=DFUI:GetTempDB("Auras","buffBarTimerFontSize")
    assert(bar.buttons[2].duration.dfCombatSize==timerSize-1 and bar.buttons[4].duration.dfCombatSize==timerSize)
    assert(negative.buttons[2].duration.dfCombatSize==timerSize)
    check(bar,buffs)
    do
        local oldAlt,oldChat,oldCombat,oldArg=IsAltKeyDown,DEFAULT_CHAT_FRAME,UnitAffectingCombat,arg1
        local bounds,w,h=DFUI.HUDBounds,UIParent.GetWidth,UIParent.GetHeight
        local full=false
        DFUI.HUDBounds=function(f)
            if f==bar then return 740,690,960,740 end
            if full and f==PlayerFrame then return 0,0,1024,768 end
        end
        UIParent.GetWidth=function() return 1024 end
        UIParent.GetHeight=function() return 768 end
        DEFAULT_CHAT_FRAME={AddMessage=noop}
        IsAltKeyDown=function() return true end
        set("Auras","watchBars",true)
        arg1="LeftButton"
        click(bar.buttons[2])
        assert(DFUI.tempDB.Auras.watchNames=="buff22" and not cancelled)
        tick(bar)
        local bars=DFUIWatchBars
        assert(bars:IsShown() and bars.rows[1].time:GetText()=="1:30")
        do
            local read,reads=GetPlayerBuffApplications,0
            GetPlayerBuffApplications=function(i)
                if i==22 then reads=reads+1 return 2 end
                return read(i)
            end
            bar.tick=0 tick(bar)
            GetPlayerBuffApplications=read
            assert(reads==1 and string.find(bars.rows[1].title:GetText(),"2"),"shared stack reads: "..reads)
        end
        full=true now=100.3 tick(bar)
        assert(not bars:IsShown())
        full=false now=100.6 tick(bar)
        assert(bars:IsShown())
        now=100.8 seconds[22]=0 tick(bar)
        assert(not bars:IsShown())
        set("Auras","watchKeep",true)
        now=101 tick(bar)
        assert(bars:IsShown() and not bars.rows[1].fill:IsShown())
        UnitAffectingCombat=noop
        set("Auras","watchCombat",true)
        now=101.2 tick(bar)
        assert(not bars:IsShown())
        seconds[22],now,bar.tick=90,100,0
        set("Auras","watchCombat",false)
        set("Auras","watchKeep",false)
        tick(bar)
        arg1="LeftButton"
        click(bar.buttons[2])
        assert(DFUI.tempDB.Auras.watchNames=="")
        for _,index in ipairs({2,3,4,6}) do arg1="LeftButton" click(bar.buttons[index]) end
        assert(DFUI.tempDB.Auras.watchNames=="buff22|buff33|buff44")
        now=100.2 tick(bar)
        assert(bars:IsShown() and bars.rows[3]:IsShown())
        for _,index in ipairs({2,3,4}) do arg1="LeftButton" click(bar.buttons[index]) end
        assert(DFUI.tempDB.Auras.watchNames=="")
        set("Auras","watchBars",false)
        DFUI.HUDBounds,UIParent.GetWidth,UIParent.GetHeight=bounds,w,h
        IsAltKeyDown,DEFAULT_CHAT_FRAME,UnitAffectingCombat,arg1=oldAlt,oldChat,oldCombat,oldArg
        log("PASS: watch selection, crowded HUD, expiry, empty row and combat filter")
    end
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
    assert(toggle.point[5]==-20 and toggle.h==40 and toggle.w==20)
    set("Auras","buffBarSize",30)
    assert(toggle.w==15 and toggle.h==30 and toggle.point[5]==-15)
    assert(toggle.arrow.w==10 and toggle.arrow.h==16)
    set("Auras","buffBarSize",40)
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
