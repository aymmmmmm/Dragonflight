-- Run in the addon root: lua50.exe tests/ui_layout.lua [zhCN|enUS]
-- Reuse the offline FrameXML fixtures and loaded modules. No character data is read.
local log = print
dofile("tests/native.lua")
local function run(key)
    local fn = DFUI.modules[key].func
    setfenv(fn, DFUI:GetEnv())
    fn()
end
local function fire(f, script, a, b, c)
    this, arg1, arg2, event = f, a, b, c
    assert(f:GetScript(script), script)()
end
local function near(a, b)
    assert(math.abs(a-b)<0.001, tostring(a).." ~= "..tostring(b))
end

-- Reload the suffix without a UNIT_HEALTH event, then restore the original profile.
do
    local t=DFUI.unitTexts.player
    local suffix,oldMax,oldPct=t.shieldSuffix,DFUI.tempDB.Player.textMaxShow,DFUI.tempDB.Player.noPercent
    local oldSize=DFUI.tempDB.Player.manaSize
    DFUI:SetTempDB("Player","noPercent",false)
    DFUI:SetTempDB("Player","textMaxShow",true)
    DFUI:SetTempDB("Player","manaSize",18)
    assert(t.manaValue.dfBarFit.fitted<=12 and DFUI.tempDB.Player.manaSize==18)
    t.shieldSuffix=function() return " |cff88ccff+480|r" end
    t.refreshHealth()
    t.refreshHealth()
    assert(t.healthValue.text=="500/1000 |cff88ccff+480|r" and t.healthPercent.text=="50%")
    t.shieldSuffix=nil
    t.refreshHealth()
    assert(t.healthValue.text=="500/1000")
    t.shieldSuffix=suffix
    DFUI:SetTempDB("Player","noPercent",oldPct)
    DFUI:SetTempDB("Player","textMaxShow",oldMax)
    DFUI:SetTempDB("Player","manaSize",oldSize)
    log("PASS: player settings and shield-only updates")
end

-- 06: exercise the callbacks registered by Bars in the native suite.
do
    local bars = {
        {"mainBar", DFUI.mainBar, "ActionButton"},
        {"multiBarOne", MultiBarBottomLeft, "MultiBarBottomLeftButton"},
        {"multiBarTwo", MultiBarBottomRight, "MultiBarBottomRightButton"},
        {"multiBarThree", MultiBarLeft, "MultiBarLeftButton", true},
        {"multiBarFour", MultiBarRight, "MultiBarRightButton", true},
    }
    local orders = {{"Grid","Spacing","Scale"}, {"Scale","Grid","Spacing"}, {"Spacing","Scale","Grid"}}
    for _, entry in ipairs(bars) do
        local key, bar, prefix, reverse = unpack(entry)
        function bar:SetScale(s) self.scale=s end
        for i=1,12 do _G[prefix..i]:SetWidth(36) end
        for grid, cols in ipairs({12,6,4,3,2,1}) do
            for i, order in ipairs(orders) do
                local values = {Grid=grid, Spacing=2*i+4, Scale=1+i/10}
                for _, field in ipairs(order) do DFUI:SetTempDB("Bars",key..field,values[field]) end
                local step = 36 + values.Spacing
                near(bar.w,step*cols-values.Spacing)
                near(bar.h,step*12/cols-values.Spacing)
                near(bar.scale,values.Scale)
                for n=1,12 do
                    local index = reverse and (12-n) or (n-1)
                    local point = _G[prefix..n].point
                    assert(point[1]=="BOTTOMLEFT" and point[2]==bar and point[3]=="BOTTOMLEFT")
                    near(point[4],math.mod(index,cols)*step)
                    near(point[5],math.floor(index/cols)*step)
                    if key=="mainBar" then
                        local bonus = _G["BonusActionButton"..n]
                        near(bonus.scale,values.Scale)
                        for j=1,5 do assert(bonus.point[j]==point[j]) end
                    end
                end
            end
        end
    end
    DFUI:SetTempDB("Bars","mainBarBG",false)
    DFUI:SetTempDB("Bars","mainBarGrid",1)
    assert(not DFUI.actionBarBGleft:IsShown())
    log("PASS 06: all grids, offsets, sizes, scaling order, bonus buttons and background")
end

local base = CreateFrame
local created = {}
function CreateFrame(kind,name,parent,template)
    local f = base(kind,name,parent,template)
    table.insert(created,f)
    f.kind, f.parent, f.fonts = kind, parent, {}
    function f:SetParent(p) self.parent=p end
    function f:IsObjectType(t) return self.kind==t end
    function f:EnableMouse(v) self.mouse=v end
    function f:SetFrameStrata(v) self.strata=v end
    function f:GetFrameStrata() return self.strata end
    function f:SetFrameLevel(v) self.level=v end
    function f:GetFrameLevel() return self.level or 1 end
    function f:GetEffectiveScale() return (self.scale or 1)*(self.parent and self.parent:GetEffectiveScale() or 1) end
    function f:GetScale() return self.scale or 1 end
    function f:GetCenter() return self.x,self.y end
    function f:GetRight() return 500 end
    function f:GetTop() return 400 end
    function f:CreateFontString()
        local fs=CreateFrame("FontString",nil,self)
        table.insert(self.fonts,fs)
        return fs
    end
    function f:SetJustifyH(v) self.justify=v end
    function f:SetFont(path,size,flags) self.font={path,size,flags} end
    function f:GetFont() return unpack(self.font or {"TestFont",12,""}) end
    function f:GetStringWidth()
        local _,size=self:GetFont()
        local _,count=string.gsub(self.text or "", "[^\128-\191]", "")
        return count * size
    end
    return f
end
UIParent=CreateFrame("Frame")
GameTooltip=CreateFrame("Frame")
function GameTooltip:SetOwner(f) self.owner=f end
function GameTooltip:IsOwned(f) return self.owner==f end

-- Titles use the metal frame's center even when the native parent has asymmetric padding.
do
    local frame,page=CreateFrame("Frame"),CreateFrame("Frame")
    local title=page:CreateFontString()
    function title:SetTextColor(...) self.color=arg end
    function title:SetShadowColor(...) self.shadow=arg end
    function title:SetShadowOffset(...) self.offset=arg end
    function title:SetJustifyV(v) self.justifyV=v end
    title:SetText("Aym")
    for _,scale in ipairs({1,.9,.85}) do
        title:SetPoint("TOP",page,"TOP",6,-17)
        DFUI.StylePanelTitle(frame,title,scale)
        near(title.font[2]*scale,16)
        assert(title.color[1]==1 and title.color[2]==.82 and title.color[3]==0)
        assert(title.shadow[1]==0 and title.shadow[2]==0 and title.shadow[3]==0 and title.shadow[4]==1)
        assert(title.offset[1]==1 and title.offset[2]==-1)
        assert(title.point[1]=="CENTER" and title.point[2]==frame and title.point[3]=="TOP")
        near(title.point[4],0)
        near(title.point[5],-10.5)
        assert(title.justify=="CENTER" and title.justifyV=="MIDDLE")
        assert(title.parent==page and title:GetText()=="Aym")
    end
    local anchors={}
    function title:SetPoint(side,owner,corner,x,y) anchors[side]={owner,corner,x,y} end
    for _,left in ipairs({58,24}) do
        DFUI.StylePanelTitle(frame,title,.85,{leftInset=left})
        assert(anchors.LEFT[1]==frame and anchors.LEFT[2]=="TOPLEFT" and anchors.LEFT[3]==left)
        assert(anchors.RIGHT[1]==frame and anchors.RIGHT[2]=="TOPRIGHT" and anchors.RIGHT[3]==-24)
        assert(anchors.LEFT[4]==-10.5 and anchors.RIGHT[4]==anchors.LEFT[4])
        assert(title.parent==page and title:GetText()=="Aym")
        near(title.font[2]*.85,16)
    end
    local other=DFUI.CreateRedButton(frame,"close")
    assert(other:GetWidth()==21 and other:GetHeight()==21)
    local oldBar=DFUI.CreateMinimalScrollbar(frame,page,{scale=.8})
    near(oldBar.thumb:GetWidth(),9.6)
    assert(not oldBar.thumb:GetScript("OnEnter"))
    log("PASS: bounded titles, original default close and scrollbar, page ownership")
end

-- 07: drop on every slot using the real handle scripts, then reconstruct from saved order.
do
    UIFrameFadeIn=noop
    local function load()
        Minimap=CreateFrame("Frame")
        local src,handles={},{}
        local native,clicks=0,0
        local function click()
            clicks=clicks+1
            assert(this.kind=="Button" and arg1=="LeftButton")
        end
        for i,size in ipairs({24,31,32,33,40,26}) do
            local btn=CreateFrame("Button","LayoutTest"..i,Minimap)
            btn:SetWidth(size) btn:SetHeight(size)
            btn:SetScript("OnClick",click)
            btn:SetScript("OnDragStop",function() native=native+1 end)
            src[i]=btn
        end
        -- Atlas / AtlasLoot have a mouse-enabled LOW frame around the real button.
        local child=src[3]
        local wrapper=CreateFrame("Frame","LayoutTestWrapper",Minimap)
        wrapper:SetWidth(32) wrapper:SetHeight(32)
        wrapper:SetFrameStrata("LOW")
        wrapper:EnableMouse(true)
        child:SetParent(wrapper)
        child:SetFrameStrata("LOW")
        function wrapper:GetChildren() return child end
        src[3]=wrapper
        src[2]:SetScale(1.5)
        function Minimap:GetChildren()
            return MinimapButtonCollector,DFUI.toggleButton,unpack(src)
        end
        run("Collector")
        local pane=MinimapButtonCollector
        assert(pane.parent==Minimap and DFUI.toggleButton.parent==Minimap)
        fire(pane,"OnUpdate",.2)
        for _, f in ipairs(created) do
            if f.parent==pane and f:GetScript("OnDragStart") then table.insert(handles,f) end
        end
        assert(table.getn(handles)==6)
        fire(DFUI.toggleButton,"OnClick","LeftButton")
        assert(pane:IsShown() and not pane.mouse and not wrapper.mouse)
        for _,h in ipairs(handles) do assert(not h:IsShown() and not h.mouse) end
        for _,target in ipairs({src[1],child}) do
            assert(target.mouse and target:GetScript("OnClick")==click,"collector lost the native click target")
            assert(target.strata==pane.strata and target:GetFrameLevel()>target.parent:GetFrameLevel())
            fire(target,"OnClick","LeftButton")
        end
        assert(clicks==2)
        fire(child,"OnDragStop")
        fire(src[1],"OnDragStop")
        assert(native==2 and not handles[1]:IsShown())
        fire(DFUI.toggleButton,"OnClick","RightButton")
        assert(handles[1]:IsShown() and handles[1].mouse)
        return pane,handles,src
    end
    local pane,handles,src=load()
    local slots={}
    for i,h in ipairs(handles) do
        slots[i]={pane:GetRight()+h.point[4],pane:GetTop()+h.point[5]}
        assert(h.w>=47 and h.h>=47)
        near(src[i].point[4]*src[i]:GetEffectiveScale(),h.point[4])
        near(src[i].point[5]*src[i]:GetEffectiveScale(),h.point[5])
    end
    assert(slots[1][1]-slots[4][1]>=51 and slots[1][2]-slots[2][2]>=51)
    local h=handles[1]
    for i=1,6 do
        fire(h,"OnDragStart")
        h.x,h.y=unpack(slots[i])
        fire(h,"OnDragStop")
        assert(DFUI.tempDB.Collector.buttonOrder[i]=="LayoutTest1")
    end
    h.x,h.y=0,0
    fire(h,"OnDragStop")
    assert(DFUI.tempDB.Collector.buttonOrder[6]=="LayoutTest1")
    fire(h,"OnClick","RightButton")
    assert(not h:IsShown() and not h.mouse)
    pane,handles,src=load()
    near(src[1].point[4],slots[6][1]-pane:GetRight())
    near(src[1].point[5],slots[6][2]-pane:GetTop())
    -- A resize or a late button during drag invalidates the original geometry.
    h=handles[1]
    local original=DFUI.tempDB.Collector.buttonOrder[1]
    fire(h,"OnDragStart")
    src[2]:SetScale(1)
    h.x,h.y=unpack(slots[4])
    fire(h,"OnDragStop")
    assert(DFUI.tempDB.Collector.buttonOrder[1]==original)
    fire(h,"OnDragStart")
    local late=CreateFrame("Button","LayoutTest7",Minimap)
    late:SetWidth(30) late:SetHeight(30) late:SetScript("OnClick",noop)
    table.insert(src,late)
    fire(h,"OnDragStop")
    assert(DFUI.tempDB.Collector.buttonOrder[1]==original)
    assert(table.getn(DFUI.tempDB.Collector.buttonOrder)==7 and late.parent==pane)
    log("PASS 07: six slots, scaled icons, native handler, outside drop and reload")
end

-- 08: run both spell event types through the real cast bar.
do
    CastingBarFrame=CreateFrame("Frame")
    run("Cast")
    local f=DFUI.castbar
    local name,timer=f.fonts[1],f.fonts[2]
    local spell="需要很长很长名字的引导法术"
    DFUI:SetTempDB("Cast","barWidth",120)
    DFUI:SetTempDB("Cast","fontSize",14)
    DFUI:SetTempDB("Cast","showSpell",true)
    DFUI:SetTempDB("Cast","showTime",true)
    for _,align in ipairs({"LEFT","CENTER","RIGHT"}) do
        DFUI:SetTempDB("Cast","textAlign",align)
        assert(name.justify==align and timer.justify=="RIGHT")
        for _,ev in ipairs({"SPELLCAST_START","SPELLCAST_CHANNEL_START"}) do
            if ev=="SPELLCAST_START" then fire(f,"OnEvent",spell,3000,ev)
            else fire(f,"OnEvent",3000,spell,ev) end
            fire(f,"OnUpdate",.01)
            DFUI:SetTempDB("Cast","fontY",-12)
            assert(name.point[5]==-12 and timer.point[5]==-12)
            assert(name.point[4]+name.w+6<=f.w+timer.point[4]-timer.w)
            assert(name:GetStringWidth()<=name.w and name.text~=spell)
            local narrow=name.w
            DFUI:SetTempDB("Cast","showTime",false)
            assert(not timer:IsShown() and name.w>narrow)
            DFUI:SetTempDB("Cast","showTime",true)
        end
    end
    log("PASS 08: casting, channels, names, timer toggle, offsets, alignment")
end

-- Swing timer rows share the cast bar skin, but only the outer anchor is draggable.
do
    local clock,melee,ranged=GetTime,UnitAttackSpeed,UnitRangedDamage
    local slot,link=GetInventorySlotInfo,GetInventoryItemLink
    local now,off=100,nil
    GetTime=function() return now end
    UnitAttackSpeed=function() return 2,off end
    UnitRangedDamage=function() return 3 end
    GetInventorySlotInfo,GetInventoryItemLink=noop,noop
    DFUI.tempDB.Assist={enabled=true,masterOn=true,uiAttackBar=true}
    DFUI.Assist.CreateAttackBar()
    local f=DFUI.Assist.AttackBarFrame
    assert(not f.shadow and f.mhFrame.border and f.ohFrame.border and f.rangedFrame.border)
    assert(not f:IsShown() and f.mhFrame:IsShown() and f.txt.text=="攻击")
    DFUI.Assist.AttackBarTest()
    fire(f,"OnUpdate")
    assert(not f.bar.spark:IsShown())
    now=101
    fire(f,"OnUpdate")
    near(f.bar.w,100)
    assert(f.txt.text=="1.0" and f.txt.font[3]=="OUTLINE" and f.txt.parent==f.mhFrame)
    assert(f.bar.spark:IsShown() and f.bar.spark.point[2]==f.bar and f.bar.spark.point[3]=="RIGHT")
    now=102
    fire(f,"OnUpdate")
    assert(not f.bar.spark:IsShown() and f.bar.w==f.w)
    now=103
    fire(f,"OnUpdate")
    assert(not f:IsShown() and not f:GetScript("OnUpdate"))

    off=1.5
    fire(f,"OnEvent",nil,nil,"CHAT_MSG_COMBAT_SELF_HITS")
    fire(f,"OnUpdate")
    assert(f.ohFrame:IsShown() and f.ohFrame.h==f.h and f.ohTxt.font[2]==f.txt.font[2])
    assert(f.ohFrame.point[2]==f and f.ohFrame.point[3]=="BOTTOM")
    now=103.8
    fire(f,"OnUpdate")
    assert(not f.ohFrame:IsShown() and f.mhFrame:IsShown())
    fire(f,"OnEvent",nil,nil,"CHAT_MSG_COMBAT_SELF_HITS")
    fire(f,"OnUpdate")
    assert(f.ohFrame:IsShown() and f.mhFrame:IsShown())
    fire(f,"OnEvent",nil,nil,"START_AUTOREPEAT_SPELL")
    now=104.8
    fire(f,"OnUpdate")
    assert(f.rangedFrame:IsShown() and not f.mhFrame:IsShown() and not f.ohFrame:IsShown())
    assert(f.rangedFrame.point[2]==f and f.rangedFrame.point[3]=="TOP")
    near(f.rangedBar.w,f.w/3)
    fire(f,"OnEvent",nil,nil,"STOP_AUTOREPEAT_SPELL")
    fire(f,"OnUpdate")
    assert(not f:IsShown() and f.mhFrame:IsShown() and f.txt.text=="攻击")
    GetTime,UnitAttackSpeed,UnitRangedDamage=clock,melee,ranged
    GetInventorySlotInfo,GetInventoryItemLink=slot,link
    log("PASS: swing timer fill, spark, dual wield, ranged transition and layout preview")
end

-- 15: GetWidth/GetHeight intentionally return values different from the screen.
do
    local settings={useUiScale="1",gxResolution="2560x1440"}
    GetCVar=function(k) return settings[k] end
    UnitExists=function() return true end
    DFUI.tempDB.Assist={enabled=true, masterOn=true, uiQuickMark=true}
    local N,db=DFUI.Tweaks,DFUI.tempDB.WorldMap
    N.external={}
    db.windowed=true
    db.windowScale=.85
    db.reveal=false
    WorldMapFrame=CreateFrame("Frame",nil,UIParent)
    WorldMapButton=CreateFrame("Button",nil,WorldMapFrame)
    WorldMapButton:SetWidth(800)
    WorldMapButton:SetHeight(460)
    BlackoutWorld=WorldMapFrame:CreateTexture()
    WorldMapFrameMaximizeButton=CreateFrame("Button",nil,WorldMapFrame)
    WorldMapFrameMaximizeButton:Hide()
    UIPanelWindows.WorldMapFrame={area="full"}
    local restore=N:MapWindow()
    assert(restore)
    assert(not BlackoutWorld:IsShown())
    -- Turtle's minimize/maximize handlers both write the panel area.
    UIPanelWindows.WorldMapFrame.area="center"
    WorldMapFrameMaximizeButton:Show()
    BlackoutWorld:Show()
    fire(WorldMapFrame,"OnShow")
    assert(not BlackoutWorld:IsShown(),"blackout on minimized map")
    UIPanelWindows.WorldMapFrame.area="full"
    WorldMapFrameMaximizeButton:Hide()
    BlackoutWorld:Show()
    fire(WorldMapFrame,"OnShow")
    assert(not BlackoutWorld:IsShown(),"blackout on restored DFUI window")
    local host,drag=CreateFrame()
    N:MapLayers(host,restore)
    for _,f in ipairs(created) do
        if f.parent==host and f:GetScript("OnDragStart") then drag=f end
    end
    assert(drag)
    for _,scale in ipairs({.87,1}) do
        UIParent:SetScale(scale)
        settings.uiScale=tostring(scale)
        local w,h=DFUI:GetScreenSizeFor()
        near(w,768*16/9/scale)
        near(h,768/scale)
        local mapW,mapH=DFUI:GetScreenSizeFor(WorldMapFrame)
        near(mapW,w/.85)
        near(mapH,h/.85)
        fire(drag,"OnDragStart")
        WorldMapFrame.x,WorldMapFrame.y=mapW/2+83,mapH/2-37
        fire(drag,"OnDragStop")
        near(db.windowX,83)
        near(db.windowY,-37)
        fire(WorldMapFrame,"OnHide")
        fire(WorldMapFrame,"OnShow")
        near(WorldMapFrame.point[4],83)
        near(WorldMapFrame.point[5],-37)
        for _,gap in ipairs({10,130}) do
            GetCursorPosition=function() return (w-gap)*scale,(h-gap)*scale end
            DFUI.Assist.ShowQuickMarkMenu()
            local point=DFUIAssistQuickMarkMenu.point
            near(point[4],w-math.max(95,gap))
            near(point[5],h-math.max(95,gap))
        end
    end
    log("PASS 15: map drag, reopen, quick mark corner at scales .87 and 1")
end

-- Native ShowUIPanel closes quest panels for both "full" and "center".
-- Check the area before OnShow, including Turtle's writes between the two toggles.
do
    local N,db=DFUI.Tweaks,DFUI.tempDB.WorldMap
    local oldToggle,oldSpecial=ToggleWorldMap,UISpecialFrames
    local oldLog,oldQuest,oldGossip=QuestLogFrame,QuestFrame,GossipFrame
    local oldWindow,oldOwner=db.windowed,N.external[11]
    for _,mode in ipairs({"fixed","window","external"}) do
        db.windowed=mode~="fixed"
        N.external[11]=mode=="external"
        UISpecialFrames={}
        UIPanelWindows.WorldMapFrame={area="full",whileDead=1}
        QuestLogFrame,QuestFrame,GossipFrame=CreateFrame(),CreateFrame(),CreateFrame()
        QuestFrame:Hide()
        GossipFrame:Hide()
        local map=CreateFrame("Frame","WorldMapFrame")
        map:Hide()
        map.strata="FULLSCREEN"
        function map:GetFrameStrata() return self.strata end
        function map:SetFrameStrata(v) self.strata=v end
        function map:EnableKeyboard(v) self.keyboard=v end
        WorldMapButton=CreateFrame("Button",nil,map)
        WorldMapButton:SetWidth(1002)
        WorldMapButton:SetHeight(668)
        WorldMapFrameMaximizeButton=CreateFrame("Button",nil,map)
        WorldMapFrameMaximizeButton:Hide()
        local calls=0
        ToggleWorldMap=function()
            calls=calls+1
            if map:IsShown() then map:Hide() return end
            local area=UIPanelWindows.WorldMapFrame.area
            if area=="full" or area=="center" then QuestLogFrame:Hide() end
            if area=="full" then UIParent:Hide() end
            map:Show()
            if map:GetScript("OnShow") then fire(map,"OnShow") end
        end
        local restore=N:MapWindow()
        assert((restore~=nil)==(mode=="window"))
        for _,area in ipairs({"full","center","full"}) do
            UIPanelWindows.WorldMapFrame.area=area
            if area=="center" then WorldMapFrameMaximizeButton:Show()
            else WorldMapFrameMaximizeButton:Hide() end
            map.keyboard=true
            ToggleWorldMap()
            assert(UIParent:IsShown() and QuestLogFrame:IsShown(),mode.." closed the UI or quest log")
            assert(map:IsShown() and map.keyboard==false and map.strata=="LOW")
            assert(UIPanelWindows.WorldMapFrame.whileDead==1)
            if mode~="external" and area=="full" then
                near(map:GetWidth(),1046)
                near(map:GetHeight(),744)
            end
            ToggleWorldMap()
            assert(not map:IsShown())
        end
        assert(calls==6 and table.getn(UISpecialFrames)==1 and UISpecialFrames[1]=="WorldMapFrame")
        ToggleWorldMap()
        QuestLogFrame:Hide()
        fire(QuestLogFrame,"OnHide")
        assert(map.strata=="FULLSCREEN")
        for _,panel in ipairs({GossipFrame,QuestFrame}) do
            panel:Show()
            fire(panel,"OnShow")
            assert(map.strata=="LOW")
            panel:Hide()
            fire(panel,"OnHide")
            assert(map.strata=="FULLSCREEN")
        end
    end
    ToggleWorldMap,UISpecialFrames=oldToggle,oldSpecial
    QuestLogFrame,QuestFrame,GossipFrame=oldLog,oldQuest,oldGossip
    db.windowed,N.external[11]=oldWindow,oldOwner
    log("PASS: map opens without closing quests, hiding UI or capturing keys across size changes")
end

-- Load the actual skin without DFUI window management, as on a native full-screen open.
do
    local ctrl,shift=IsControlKeyDown,IsShiftKeyDown
    IsControlKeyDown,IsShiftKeyDown=noop,noop
    local db=DFUI.tempDB.WorldMap
    local windowed=db.windowed
    db.windowed=false
    local continents,continent,zone=GetMapContinents,GetCurrentMapContinent,GetCurrentMapZone
    GetMapContinents,GetCurrentMapContinent,GetCurrentMapZone=noop,noop,noop
    WorldMapFrame=CreateFrame("Frame")
    WorldMapButton=CreateFrame("Button",nil,WorldMapFrame)
    BlackoutWorld=WorldMapFrame:CreateTexture()
    BlackoutWorld:SetAlpha(.8)
    local oldTip,oldMap=WorldMapTooltip,pfMap
    local shade,hidden
    pfMap={NodeEnter=function() end}
    WorldMapTooltip=CreateFrame("GameTooltip",nil,WorldMapFrame)
    function WorldMapTooltip:SetOwner(owner,anchor) self.owner,self.anchor=owner,anchor end
    WorldMapTooltip:SetScript("OnHide",function() hidden=true end)
    function WorldMapTooltip:CreateTexture(_,layer)
        assert(layer=="BACKGROUND" and not shade)
        shade=CreateFrame("Texture",nil,self)
        function shade:SetTexture(r,g,b,a) assert(r<.1 and g<.1 and b<.1 and a>=.95) end
        function shade:SetPoint(side,tip,corner,x,y) self[side]={tip,corner,x,y} end
        return shade
    end
    run("WorldMap")
    local login=table.getn(created)
    fire(created[login],"OnEvent",nil,nil,"PLAYER_LOGIN")
    assert(WorldMapFrame._dfWorldMapSkinned)
    assert(shade and not shade:IsShown())
    assert(shade.TOPLEFT[1]==WorldMapTooltip and shade.TOPLEFT[3]==5 and shade.TOPLEFT[4]==-5)
    assert(shade.BOTTOMRIGHT[1]==WorldMapTooltip and shade.BOTTOMRIGHT[3]==-5 and shade.BOTTOMRIGHT[4]==5)
    local pin=CreateFrame("Button",nil,WorldMapButton)
    function pin:GetParent() return self.parent end
    pin:SetScript("OnEnter",pfMap.NodeEnter)
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    assert(shade:IsShown() and WorldMapTooltip.owner==pin and WorldMapTooltip.anchor=="ANCHOR_LEFT")
    WorldMapTooltip:SetOwner(WorldMapButton,"ANCHOR_CURSOR")
    assert(not shade:IsShown())
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    fire(WorldMapTooltip,"OnHide")
    assert(hidden and not shade:IsShown())
    GameTooltip:SetOwner(pin,"ANCHOR_LEFT")
    assert(not shade:IsShown())
    -- pfQuest 7.0.1 compares zone indices only. They repeat across continents.
    local oldZones=GetMapZones
    local cid,mid,refreshes=1,16,0
    GetCurrentMapContinent=function() return cid end
    GetCurrentMapZone=function() return mid end
    GetMapZones=noop
    function pfMap:UpdateNodes()
        assert(self==pfMap)
        refreshes=refreshes+1
    end
    local function changeMap(continentID,zoneIndex,expected)
        cid,mid=continentID,zoneIndex
        for i=login+1,table.getn(created) do
            if rawget(created[i],"WORLD_MAP_UPDATE") then
                fire(created[i],"OnEvent",nil,nil,"WORLD_MAP_UPDATE")
            end
        end
        assert(refreshes==expected)
    end
    changeMap(1,16,0)
    changeMap(2,16,1)
    changeMap(2,16,1)
    changeMap(1,16,2)
    changeMap(2,17,2)
    changeMap(2,16,2)
    changeMap(2,0,2)
    changeMap(1,0,2)
    pfMap=nil
    changeMap(1,16,2)
    changeMap(2,16,2)
    GetMapZones,GetCurrentMapContinent,GetCurrentMapZone=oldZones,noop,noop
    WorldMapTooltip,pfMap=oldTip,oldMap
    log("PASS: pfQuest refresh only for same zone index across continents, both directions and addon absent")
    log("PASS: dark backing only for pfQuest world map pins, shared tooltip reuse and hide")
    fire(WorldMapFrame,"OnShow")
    near(WorldMapFrame:GetScale(),1)
    near(BlackoutWorld:GetAlpha(),0)
    assert(DFUI_WorldMapBg.Bg:IsShown() and DFUI_WorldMapBg.Bg:GetAlpha()==1)
    -- Selecting a different region refreshes the native map layers.
    BlackoutWorld:SetAlpha(1)
    for i=login+1,table.getn(created) do
        if rawget(created[i],"WORLD_MAP_UPDATE") then
            fire(created[i],"OnEvent",nil,nil,"WORLD_MAP_UPDATE")
        end
    end
    near(BlackoutWorld:GetAlpha(),0)
    fire(WorldMapFrame,"OnMouseWheel",-2)
    near(WorldMapFrame:GetScale(),.8)
    near(BlackoutWorld:GetAlpha(),0)
    fire(WorldMapFrame,"OnHide")
    BlackoutWorld:Show()
    fire(WorldMapFrame,"OnShow")
    near(BlackoutWorld:GetAlpha(),0)
    fire(WorldMapFrame,"OnMouseWheel",2)
    near(BlackoutWorld:GetAlpha(),0)
    fire(WorldMapFrame,"OnMouseWheel",1)
    BlackoutWorld:Show()
    near(BlackoutWorld:GetAlpha(),0)
    BlackoutWorld:SetAlpha(1)
    fire(WorldMapFrame,"OnShow")
    near(BlackoutWorld:GetAlpha(),0)
    BlackoutWorld:Hide()
    fire(WorldMapFrame,"OnMouseWheel",-1)
    fire(WorldMapFrame,"OnMouseWheel",1)
    assert(not BlackoutWorld:IsShown(),"zoom forced a hidden backdrop on")
    db.windowed=windowed
    GetMapContinents,GetCurrentMapContinent,GetCurrentMapZone=continents,continent,zone
    IsControlKeyDown,IsShiftKeyDown=ctrl,shift
    log("PASS: map blackout on first open, region change, zoom out/in, maximize, reopen and external hide")
end

do
    UnitPopupButtons={}
    DFUI.Focus={} -- prevent the generic fixture from treating Focus as a frame API
    FRIENDS_LIST_OFFLINE=GetLocale()=="zhCN" and "离线" or "Offline"
    SetPortraitTexture=noop
    UnitIsConnected=noop
    UnitLevel=function() return 60 end
    local full="这是一个很长的队友名"
    UnitName=function() return full end
    run("Focus")
    DFUI.Focus:SetFocusUnit("party1")
    local f=DFUIFocusFrame
    fire(f,"OnUpdate",.3)
    local name,lvl=f._dfName,f._dfLevel
    assert(name:GetStringWidth()<=name.w and string.find(name.text,"…"))
    assert(name.point[4]+name.w<128+lvl.point[4]-lvl.w)
    assert(lvl.text==60 and 128+lvl.point[4]<128+f._dfCloseBtn.point[4]-f._dfCloseBtn.w)
    assert(f._dfOfflineText.text==FRIENDS_LIST_OFFLINE)
    fire(f,"OnEnter")
    assert(GameTooltip.text==full)
    fire(f,"OnLeave")
    assert(not GameTooltip:IsShown())
    log("PASS 16/30: focus name, hover, level, close and offline text")
end

-- Inspect the actual mini-frame callbacks, including percentage-only units and reuse.
do
    for key in string.gfind("PetFrame PetName PetFrameTexture TargetofTargetHealthBar TargetofTargetManaBar TargetofTargetName TargetofTargetTexture TargetofTargetPortrait TargetofTargetFrameDebuff1 TargetofTargetBackground","%S+") do
        _G[key]=CreateFrame(nil,key)
    end
    for i=1,4 do
        for _,suffix in ipairs({"","Name","HealthBar","ManaBar"}) do
            local name="PartyMemberFrame"..i..suffix
            _G[name]=CreateFrame(nil,name)
        end
    end
    TargetofTargetFrame.name=TargetofTargetName
    TargetofTarget_Update=function() end
    UnitExists=function(u) return u=="pet" or u=="targettarget" or u=="party1" end
    UnitIsDead=function() return false end
    UnitIsGhost=UnitIsDead
    UnitIsTapped=UnitIsDead
    UnitReaction=function() return 5 end
    local status="percent"
    DFUI.env.GetUnitRealHealth=function() return 30,100,status end
    local labels={}
    local bar=DFUI.Typography.Bar
    DFUI.Typography.Bar=function(v,p,text,pct,width,height,size,path)
        local left=bar(v,p,text,pct,width,height,size,path)
        labels[width.."/"..height]=v
        return left
    end
    run("Mini")
    DFUI:SetTempDB("Mini","noTotPercent",false)
    local tot=labels["54/13"]
    assert(tot.text=="30%" and tot.dfBarFit.percent=="")
    status="real"
    DFUI:SetTempDB("Mini","miniTotTextMaxShow",true)
    assert(tot.text=="30/100" and tot.dfBarFit.percent=="30%")
    status="none"
    UnitName=function() return "Test" end
    TargetofTarget_Update()
    assert(tot.text=="" and tot.dfBarFit.percent=="")
    DFUI:SetTempDB("Mini","noPetPercent",false)
    DFUI:SetTempDB("Mini","noPartyPercent",false)
    assert(labels["63/19"].dfBarFit.percent=="50%" and labels["63/7"].dfBarFit.fitted<=7)
    assert(labels["63/18"].text=="50%")
    DFUI.Typography.Bar=bar
    log("PASS: pet, party and target-of-target text callbacks")
end
