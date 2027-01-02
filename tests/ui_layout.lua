-- lua50.exe tests/ui_layout.lua [locale] [missingPartyFile|""] [mapTextureMode] [guiFontScale]
-- Reuse the offline FrameXML fixtures and loaded modules. No character data is read.
local log = print
local missingPartyFile = arg[2]~="" and arg[2] or nil
local mapTextureMode = arg[3] or "reload"
dofile("tests/native.lua")
if arg[4] then DFUI.tempDB["GUI-Dragonflight"].guiFontScale=assert(tonumber(arg[4])) end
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

-- Relative to the visible border, not the larger clickable button.
local function miniGeometry(hp,mp,border,k,party)
    local missing=DFUI_TEST_MISSING_HUD or {}
    local function check(bar,x,y,w,h,file,left,top,legacy)
        local p=bar.point
        assert(p[1]=="TOPLEFT" and p[2]==border and p[3]=="TOPLEFT")
        near(p[4],(x+(party and 1 or 0))*k)
        near(-p[5],(y+(party and 2 or 0))*k)
        near(bar.w,w*k) near(bar.h,h*k)
        local old=not party and missing[file]
        assert(string.find(bar.cutoutTexture,old and legacy or "party\\"..file,1,true),bar.cutoutTexture)
        local uv={SetTexCoord=function(self,...) self.coords=arg end}
        for _,fraction in ipairs({.5,1}) do
            bar.fillUV(uv,0,fraction)
            local t=uv.coords
            if old and h==10 then
                near(t[1],2/128) near(t[2],(2+124*fraction)/128)
                near(t[3],5/32) near(t[4],25/32)
            elseif old then
                near(t[1],0) near(t[2],fraction) near(t[3],2/16) near(t[4],14/16)
            else
                near(t[1],left/128) near(t[2],(left+w*fraction)/128)
                near(t[3],top/16) near(t[4],(top+h)/16)
            end
        end
    end
    check(hp,44,17,70,10,"health-tint.tga",29,3,"healthDF2.tga")
    check(mp,40,28,74,7,"power-tint.tga",27,4,"UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp")
end

-- The same native label must keep its number style on direct size changes.
do
    local old=DFUI.tempDB.Player.levelSize
    local font,offset=PlayerLevelText.SetFont,PlayerLevelText.SetShadowOffset
    local size,flags,x,y
    function PlayerLevelText:SetFont(path,n,style) size,flags=n,style end
    function PlayerLevelText:SetShadowOffset(dx,dy) x,y=dx,dy end
    DFUI:SetTempDB("Player","levelSize",16)
    local chinese=GetLocale()=="zhCN" or GetLocale()=="zhTW"
    local expected=chinese and "OUTLINE" or ""
    assert(size==16 and flags==expected and x==(chinese and 0 or 1) and y==-x)
    DFUI:SetTempDB("Player","levelSize",old)
    assert(size==old and flags==expected)
    PlayerLevelText.SetFont,PlayerLevelText.SetShadowOffset=font,offset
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
    -- Stage a different shape using the editor path, then return to exact settings.
    for _,entry in ipairs(bars) do
        local key,bar=entry[1],entry[2]
        local db=DFUI.tempDB.Bars
        local grid,gap,scale=db[key.."Grid"],db[key.."Spacing"],db[key.."Scale"]
        local baseW,baseH=bar.w,bar.h
        local stage=assert(DFUI.PreviewBarLayout[bar])
        stage(.85,4.5,3)
        near(bar.w,157.5) near(bar.h,117) near(bar.scale,.85)
        assert(grid==db[key.."Grid"] and gap==db[key.."Spacing"] and scale==db[key.."Scale"])
        stage(scale,gap,grid)
        near(bar.w,baseW) near(bar.h,baseH) near(bar.scale,scale)
    end
    log("PASS layout: all five action grids preview and restore without writing settings")
    DFUI:SetTempDB("Bars","mainBarBG",false)
    DFUI:SetTempDB("Bars","mainBarGrid",1)
    assert(not DFUI.actionBarBGleft:IsShown())
    -- Applying spacing later through the settings UI must retain custom wrapping.
    local name=DFUI_CUR_PROFILE[UnitName("player")] or "Default"
    local old=DFUI_CUR_PROFILE.__layouts
    for _,v in ipairs({{"DFUI_ShapeshiftBar","ShapeshiftButton","shapeshiftSpacing"},{"DFUI_PetBar","PetActionButton","petbarSpacing"}}) do
        local id,prefix,key=unpack(v)
        local p={point="BOTTOM",ox=5,oy=22}
        local prior,original=DFUI_FRAMEPOS[id],DFUI.tempDB.Bars[key]
        DFUI_FRAMEPOS[id]=p
        DFUI_CUR_PROFILE.__layouts={[name]={meta={cols={[id]=2}},positions={[id]=p}}}
        local first,third=_G[prefix.."1"],_G[prefix.."3"]
        first:SetWidth(32) first:SetHeight(32)
        DFUI:SetTempDB("Bars",key,7)
        assert(third.point[1]=="TOPLEFT" and third.point[2]==first and third.point[4]==0 and third.point[5]==-39,"spacing reset "..id)
        DFUI_CUR_PROFILE.__layouts=old
        DFUI_FRAMEPOS[id]=prior
        DFUI:SetTempDB("Bars",key,original)
    end
    log("PASS layout: changing spacing retains stance and pet columns")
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
    function f:SetHighlightTexture(file) self.highlightPath=file end
    function f:GetFrameLevel() return self.level or 1 end
    function f:GetEffectiveScale() return (self.scale or 1)*(self.parent and self.parent:GetEffectiveScale() or 1) end
    function f:GetScale() return self.scale or 1 end
    function f:GetCenter() return self.x,self.y end
    function f:GetRight() return 500 end
    function f:GetTop() return 400 end
    function f:CreateFontString()
        local fs=CreateFrame("FontString",nil,self)
        table.insert(self.fonts,fs)
        function fs:SetTextColor(...) self.inkRGB=arg end
        function fs:SetShadowColor(...) self.inkShadow=arg end
        function fs:SetShadowOffset(...) self.inkOffset=arg end
        return fs
    end
    function f:SetJustifyH(v) self.justify=v end
    function f:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.font={path,size,flags} end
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

do
    for style,scale in pairs({system=.85,book=.9,character=1}) do
        local frame=DFUI.CreatePaperDollFrame(nil,UIParent,400,300)
        frame.tabStyle=style
        frame:SetScale(scale)
        local tab=frame:AddTab("Test",nil,100)
        local _,size=tab.Text:GetFont()
        near(size*scale,DFUI.Typography.dense)
    end
end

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
        local watcher
        for _,f in ipairs(created) do
            if f.parent==Minimap and rawget(f,"ADDON_LOADED") then watcher=f end
        end
        fire(watcher,"OnUpdate",.2)
        assert(not watcher:GetScript("OnUpdate") and DFUI.toggleButton:IsShown())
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
        return pane,handles,src,watcher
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
    local watcher
    pane,handles,src,watcher=load()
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
    pane:Hide()
    local function addLate(name)
        local b=CreateFrame("Button",name,Minimap)
        b:SetWidth(30) b:SetHeight(30) b:SetScript("OnClick",noop)
        table.insert(src,b)
        return b
    end
    -- pfQuest uses clickable, recycled 14/18px buttons as map data, not addon launchers.
    local node=addLate("pfMiniMapPin1")
    node:SetWidth(18) node:SetHeight(18)
    node:SetPoint("CENTER",Minimap,"CENTER",40,0)
    local fake=addLate("GatherNoteCompatFake23")
    local radio=addLate("EBC_Minimap")
    table.insert(DFUI.tempDB.Collector.buttonOrder,"pfMiniMapPin1")
    local eighth=addLate("LayoutTest8")
    fire(watcher,"OnEvent","LateAddon",nil,"ADDON_LOADED")
    fire(watcher,"OnUpdate",.2)
    assert(DFUI.toggleButton.countLabel.text=="8")
    assert(eighth.parent==pane and not pane:IsShown() and not watcher:GetScript("OnUpdate"))
    assert(node.parent==Minimap and fake.parent==Minimap and node.point[4]==40)
    assert(radio.parent==Minimap and radio:GetScript("OnClick")==noop)
    local ninth=addLate("pfQuestIcon")
    fire(DFUI.toggleButton,"OnClick","LeftButton")
    assert(DFUI.toggleButton.countLabel.text=="9")
    assert(ninth.parent==pane and table.getn(DFUI.tempDB.Collector.buttonOrder)==9)
    assert(node.parent==Minimap and node.point[2]==Minimap and node:GetScript("OnClick")==noop)
    assert(fake.parent==Minimap and not node:GetScript("OnDragStop"))
    log("PASS: collector leaves pfQuest pins in place and collects only its launcher")
    assert(DFUI.tempDB.Collector.buttonOrder[1]==original)
    -- An empty initial scan hides the toggle, so the delayed scan must run independently.
    Minimap=CreateFrame("Frame")
    src={}
    function Minimap:GetChildren() return MinimapButtonCollector,DFUI.toggleButton,unpack(src) end
    run("Collector")
    for _,f in ipairs(created) do
        if f.parent==Minimap and rawget(f,"ADDON_LOADED") then watcher=f end
    end
    fire(watcher,"OnUpdate",.2)
    assert(not DFUI.toggleButton:IsShown())
    local first=addLate("LayoutTestFirst")
    fire(watcher,"OnEvent","FirstLateAddon",nil,"ADDON_LOADED")
    fire(watcher,"OnUpdate",.2)
    assert(first.parent==MinimapButtonCollector and DFUI.toggleButton:IsShown())
    log("PASS 07: slots, scale, native handler, outside drop, reload and late buttons")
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
    local icon,crop=nil,DFUI.ItemArt.Icon
    DFUI.ItemArt.Icon=function(tex) icon=tex crop(tex) end
    DFUI:SetTempDB("Cast","showIcon",true)
    local frostbolt=DFUI_Libs.plateData.dyndebuffs.Frostbolt
    fire(f,"OnEvent",DFUI_Libs.spells[frostbolt] and frostbolt or "Frostbolt",3000,"SPELLCAST_START")
    DFUI.ItemArt.Icon=crop
    assert(icon and icon.w==18 and icon.h==18)
    log("PASS 08: casting, channels, names, timer toggle, offsets, alignment and icon crop")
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
    near(f.bar.spark:GetWidth(),3)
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
    near(f.ohBar.spark:GetWidth(),3)
    assert(f.ohFrame.point[2]==f and f.ohFrame.point[3]=="BOTTOM")
    now=103.8
    fire(f,"OnUpdate")
    assert(not f.ohFrame:IsShown() and f.mhFrame:IsShown())
    fire(f,"OnEvent",nil,nil,"CHAT_MSG_COMBAT_SELF_HITS")
    fire(f,"OnUpdate")
    assert(f.ohFrame:IsShown() and f.mhFrame:IsShown())
    fire(f,"OnEvent",nil,nil,"START_AUTOREPEAT_SPELL")
    fire(f,"OnEvent",nil,nil,"ITEM_LOCK_CHANGED")
    assert(not f.rangedFrame:IsShown())
    fire(f,"OnEvent","Your Auto Shot hits",nil,"CHAT_MSG_SPELL_SELF_DAMAGE")
    now=104.8
    fire(f,"OnUpdate")
    assert(f.rangedFrame:IsShown() and not f.mhFrame:IsShown() and not f.ohFrame:IsShown())
    assert(f.rangedFrame.point[2]==f and f.rangedFrame.point[3]=="TOP")
    near(f.rangedBar.w,f.w/3)
    near(f.rangedBar.spark:GetWidth(),3)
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
    local previous,oldThis,updates=WorldMapButton_OnUpdate,this,0
    WorldMapButton_OnUpdate=function(dt) updates=updates+dt end
    local restore=N:MapWindow()
    assert(restore)
    this=WorldMapButton
    local x,y=this.x,this.y
    this.x,this.y=1,nil
    WorldMapButton_OnUpdate(.25)
    assert(updates==0)
    this.x,this.y=0,0
    WorldMapButton_OnUpdate(.5)
    assert(updates==.5)
    this.x,this.y=x,y
    this,WorldMapButton_OnUpdate=oldThis,previous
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
    local oldShift=IsShiftKeyDown
    IsShiftKeyDown=noop
    WorldMapFrameMaximizeButton:Show()
    WorldMapFrame:SetScale(.6)
    fire(WorldMapFrame,"OnMouseWheel",1)
    near(WorldMapFrame:GetScale(),.7)
    fire(WorldMapFrame,"OnMouseWheel",1)
    near(WorldMapFrame:GetScale(),.8)
    near(db.windowScale,.85)
    WorldMapFrameMaximizeButton:Hide()
    fire(WorldMapFrame,"OnShow")
    near(WorldMapFrame:GetScale(),.85)
    IsShiftKeyDown=oldShift
    for _,f in ipairs(created) do
        if f.parent==host and f:GetScript("OnDragStart") then drag=f end
    end
    assert(drag)
    local x0,y0=db.windowX,db.windowY
    WorldMapFrameMaximizeButton:Show()
    fire(drag,"OnDragStart")
    WorldMapFrame.x,WorldMapFrame.y=280,190
    fire(drag,"OnDragStop")
    assert(db.windowX==x0 and db.windowY==y0,"compact drag overwrote large map position")
    WorldMapFrameMaximizeButton:Hide()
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
    -- Once laid out, Turtle still reports the unscaled UIParent rectangle.
    -- A drop must survive both native reanchoring and the next OnShow.
    local left,width,height=UIParent.GetLeft,UIParent.GetWidth,UIParent.GetHeight
    local stop=WorldMapFrame.StopMovingOrSizing
    function UIParent:GetLeft() return 0 end
    function UIParent:GetHeight() return 768 end
    function WorldMapFrame:StopMovingOrSizing() self.x,self.y=0,0 end
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        settings.gxResolution=size[1].."x"..size[2]
        function UIParent:GetWidth() return 768*size[1]/size[2] end
        for _,scale in ipairs({.64,.87,1}) do
            settings.uiScale=tostring(scale)
            UIParent:SetScale(scale)
            local w,h=DFUI:GetScreenSizeFor(WorldMapFrame)
            local edge=(w-WorldMapFrame:GetWidth())/2
            for _,dx in ipairs({edge,-edge,0}) do
                fire(drag,"OnDragStart")
                WorldMapFrame.x,WorldMapFrame.y=w/2+dx,h/2-37
                fire(drag,"OnDragStop")
                near(db.windowX,dx)
                near(db.windowY,-37)
                near(WorldMapFrame.point[4],dx)
                near(WorldMapFrame.point[5],-37)
                fire(WorldMapFrame,"OnHide")
                fire(WorldMapFrame,"OnShow")
                near(WorldMapFrame.point[4],dx)
                near(WorldMapFrame.point[5],-37)
            end
        end
    end
    settings.gxResolution="2560x1440"
    UIParent.GetLeft,UIParent.GetWidth,UIParent.GetHeight=left,width,height
    WorldMapFrame.StopMovingOrSizing=stop
    log("PASS 15: map edge drops and reopen at four resolutions and three UI scales")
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
        for _,p in ipairs({QuestLogFrame,QuestFrame,GossipFrame}) do p:SetFrameStrata("MEDIUM") end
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
            -- Simulate a lowered root after reparenting. Level zero alone
            -- must remain valid, and external window owners keep their strata.
            map:SetFrameLevel(0)
            map:SetFrameStrata("MEDIUM")
            map.keyboard=true
            ToggleWorldMap()
            assert(UIParent:IsShown() and QuestLogFrame:IsShown(),mode.." closed the UI or quest log")
            local expected=mode=="external" and "MEDIUM" or "FULLSCREEN"
            assert(map.strata==expected and map:GetFrameLevel()==0,mode.." map strata after "..area)
            assert(map:IsShown() and map.keyboard==false and QuestLogFrame.strata=="FULLSCREEN_DIALOG")
            assert(UIPanelWindows.WorldMapFrame.whileDead==1)
            if mode~="external" and area=="full" then
                near(map:GetWidth(),1046)
                near(map:GetHeight(),765)
            end
            ToggleWorldMap()
            fire(map,"OnHide")
            assert(not map:IsShown() and QuestLogFrame.strata=="MEDIUM")
        end
        assert(calls==6 and table.getn(UISpecialFrames)==1 and UISpecialFrames[1]=="WorldMapFrame")
        map:SetFrameStrata("FULLSCREEN")
        ToggleWorldMap()
        QuestLogFrame:Hide()
        fire(QuestLogFrame,"OnHide")
        assert(map.strata=="FULLSCREEN")
        for _,panel in ipairs({GossipFrame,QuestFrame}) do
            panel:Show()
            fire(panel,"OnShow")
            assert(map.strata=="FULLSCREEN" and panel.strata=="FULLSCREEN_DIALOG")
            panel:Hide()
            fire(panel,"OnHide")
            assert(map.strata=="FULLSCREEN" and panel.strata=="MEDIUM")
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
    local oldArea=WorldMapFrameAreaFrame
    local area=CreateFrame("Frame",nil,WorldMapButton)
    WorldMapFrameAreaFrame=area
    function area:SetAlpha(value) self.alpha=value end
    function area:GetAlpha() return self.alpha end
    area:SetAlpha(.72)
    area:SetFrameLevel(20)
    local shade,hidden
    pfMap={NodeEnter=function() end}
    WorldMapTooltip=CreateFrame("GameTooltip",nil,WorldMapFrame)
    WorldMapTooltip:SetFrameStrata("FULLSCREEN")
    WorldMapTooltip:SetFrameLevel(2)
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
    pin:SetFrameLevel(121)
    pin.worldmap,pin.node,pfMap.pins=true,{}, {pin}
    function pin:GetName() return "pfMapPin1" end
    pin:SetScript("OnEnter",function() pfMap.NodeEnter() end)
    pfMap.pins[1]=nil
    assert(not DFUI.MapQuestCompat.TooltipOwner(pin))
    pfMap.pins[1]=pin
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    assert(WorldMapTooltip:GetFrameStrata()=="TOOLTIP" and WorldMapTooltip:GetFrameLevel()>121)
    near(area:GetAlpha(),0)
    -- Re-show, handoff to another pin and finally a non-pfQuest owner.
    WorldMapTooltip:SetFrameLevel(1)
    fire(WorldMapTooltip,"OnShow")
    assert(WorldMapTooltip:GetFrameLevel()>121)
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    assert(shade:IsShown() and WorldMapTooltip.owner==pin and WorldMapTooltip.anchor=="ANCHOR_LEFT")
    do
        local owner=assert(DFUI_WorldMapBg.exploreOwner)
        local journal=DFUI_WorldMapBg.journal
        local last=pin
        DFUI_WorldMapBg.journal={PinHover=function(_,v) last=v end}
        WorldMapTooltip:SetOwner(owner,"ANCHOR_CURSOR")
        assert(not last and shade:IsShown() and WorldMapTooltip:GetFrameStrata()=="TOOLTIP")
        WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
        assert(last==pin and shade:IsShown())
        fire(WorldMapTooltip,"OnHide")
        local saved=pfMap
        pfMap=nil
        WorldMapTooltip:SetOwner(owner,"ANCHOR_CURSOR")
        fire(WorldMapTooltip,"OnShow")
        assert(not last and shade:IsShown() and WorldMapTooltip:GetFrameLevel()>20)
        near(area:GetAlpha(),0)
        pfMap=saved
        DFUI_WorldMapBg.journal=journal
    end
    WorldMapTooltip:SetOwner(WorldMapButton,"ANCHOR_CURSOR")
    near(area:GetAlpha(),.72)
    assert(WorldMapTooltip:GetFrameStrata()=="FULLSCREEN" and WorldMapTooltip:GetFrameLevel()==2)
    assert(not shade:IsShown())
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    fire(WorldMapTooltip,"OnHide")
    assert(hidden and not shade:IsShown())
    near(area:GetAlpha(),.72)
    WorldMapTooltip:SetOwner(pin,"ANCHOR_LEFT")
    fire(WorldMapFrame,"OnHide")
    near(area:GetAlpha(),.72)
    WorldMapFrameAreaFrame=oldArea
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
    local zoneReads=0
    GetMapZones=function() zoneReads=zoneReads+1 end
    for i=1,10 do changeMap(1,16,0) end
    WorldMapFrame:Hide()
    for i=1,100 do changeMap(1,15,0) end
    assert(zoneReads==0,"unchanged or hidden breadcrumbs rebuilt")
    WorldMapFrame:SetFrameStrata("FULLSCREEN")
    DFUI_WorldMapBg:SetFrameStrata("MEDIUM")
    WorldMapFrame:Show()
    fire(WorldMapFrame,"OnShow")
    assert(DFUI_WorldMapBg:GetFrameStrata()=="FULLSCREEN","map chrome below journal")
    assert(zoneReads==1,"missing deferred navigation")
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
    do
        local bg,ready=DFUI_WorldMapBg,DFUI.HUDTextureReady
        for _,found in ipairs({true,false}) do
            DFUI.HUDTextureReady=function() return found end
            bg:SetMapPortrait(true)
            local x=found and -13 or -8
            assert(bg.edges[1].point[4]==x and bg.edges[3].point[4]==x and bg.Bg.point[4]==x+13)
            bg:SetMapPortrait(false)
            assert(bg.edges[1].point[4]==-8 and bg.edges[3].point[4]==-8 and bg.Bg.point[4]==5)
        end
        DFUI.HUDTextureReady=ready
    end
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
    local menus,shown,level,init,hide=UnitPopupMenus,UnitPopupShown,UIDROPDOWNMENU_MENU_LEVEL,UIDROPDOWNMENU_INIT_MENU,UnitPopup_HideButtons
    UnitPopupMenus={PLAYER={"CANCEL"}}
    UnitPopupShown={{1,1,1},{1,1,1}}
    UIDROPDOWNMENU_MENU_LEVEL,UIDROPDOWNMENU_INIT_MENU=1,"FixtureUnitMenu"
    FixtureUnitMenu={which="PLAYER"}
    UnitPopup_HideButtons=noop
    DFUI.Focus={} -- prevent the generic fixture from treating Focus as a frame API
    FRIENDS_LIST_OFFLINE=GetLocale()=="zhCN" and "离线" or "Offline"
    SetPortraitTexture=noop
    UnitIsConnected=noop
    UnitLevel=function() return 60 end
    local full="这是一个很长的队友名"
    UnitName=function() return full end
    local scan=DFUI_Libs.libtipscan
    local effect=GetLocale()=="zhCN" and "致命毒药 V" or "Deadly Poison V"
    DFUI_Libs.libtipscan={GetScanner=function()
        return {SetUnitDebuff=noop,GetLine=function() return effect end}
    end}
    run("Focus")
    assert(SLASH_DFFOCUS1=="/dffocus")
    UnitPopup_HideButtons()
    assert(UnitPopupShown[1][2]==0 and UnitPopupShown[2][2]==1)
    UnitPopupMenus,UnitPopupShown,UIDROPDOWNMENU_MENU_LEVEL,UIDROPDOWNMENU_INIT_MENU,UnitPopup_HideButtons=menus,shown,level,init,hide
    FixtureUnitMenu=nil
    DFUI_Libs.libtipscan=scan
    DFUI.Focus:SetFocusUnit("party1")
    local f=DFUIFocusFrame
    miniGeometry(f._dfHpBar,f._dfMpBar,f._dfBorder,1)
    assert(f.point[1]=="LEFT" and f.point[4]*f:GetEffectiveScale()/UIParent:GetEffectiveScale()>=1.5*(120+10)+8,
        "legacy focus anchor overlaps the party column")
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
    do
        -- 焦点生命条使用设置中的职业颜色，不读客户端原始颜色。
        local class,isPlayer,colors,exists=UnitClass,UnitIsPlayer,DFUI.classColors,UnitExists
        local bar=DFUI.predictBars.focus
        local fill,tint=bar.SetFillColor,nil
        UnitClass=function() return "Mage","MAGE" end
        UnitIsPlayer=function() return true end
        DFUI.classColors={MAGE={r=.12,g=.34,b=.56}}
        bar.SetFillColor=function(self,r,g,b,a) tint={r,g,b} return fill(self,r,g,b,a) end
        f._dfColdTick=nil
        DFUI.Focus:SetFocusUnit("party1")
        fire(f,"OnUpdate",.3)
        assert(tint and tint[1]==.12 and tint[3]==.56,"focus ignored the class colour setting")
        bar.SetFillColor=fill
        UnitClass,UnitIsPlayer,DFUI.classColors,UnitExists=class,isPlayer,colors,exists
    end
    local exists,version,draw=UnitExists,SUPERWOW_VERSION,SetPortraitTexture
    local guid,last,calls="0xA",nil,0
    SUPERWOW_VERSION="fixture"
    function UnitExists(u) if u=="party1" then return true,guid end end
    function SetPortraitTexture(tex,u)
        assert(tex==f._dfPortrait and (u=="party1" or u=="player"))
        last,calls=u=="player" and u or guid,calls+1
    end
    local focusHP=DFUI.predictBars.focus
    focusHP:EnablePrediction()
    for _,id in ipairs({"0xA","0xB","0xC"}) do
        guid=id
        focusHP:SetPrediction(450)
        DFUI.Focus:SetFocusUnit("party1")
        assert(focusHP.predictAmount==0 and not DFUI.predictFocus)
        fire(f,"OnUpdate",.3)
        assert(last==guid and f._dfPortrait:IsShown())
        if id=="0xB" then
            focusHP:SetPrediction(330)
            DFUI.Focus:ClearFocus()
            assert(not f._dfPortrait:IsShown() and focusHP.predictAmount==0 and not DFUI.predictFocus)
        end
    end
    assert(calls==3)
    fire(f,"OnEvent","party2",nil,"UNIT_PORTRAIT_UPDATE")
    assert(calls==3)
    fire(f,"OnEvent","party1",nil,"UNIT_PORTRAIT_UPDATE")
    assert(calls==4)
    DFUI.Focus:ClearFocus()
    DFUI.ShowFocusPreview()
    assert(last=="player" and f._dfPortrait:IsShown())
    DFUI.HideFocusPreview()
    assert(not f._dfPortrait:IsShown())
    UnitExists,SUPERWOW_VERSION,SetPortraitTexture=exists,version,draw
    log("PASS: focus identity, portrait changes, clear and preview")
    do
        local name,time,target,byName,players=UnitName,GetTime,TargetUnit,TargetByName,UnitIsPlayer
        local slots,called,now
        UnitIsPlayer=function() return true end
        GetTime=function() return now end
        UnitName=function(u) return slots[u] end
        UnitExists=function(u) if slots[u] then return true,SUPERWOW_VERSION and "guid"..slots[u] end end
        TargetUnit=function(u) called=u end
        TargetByName=function() error("unverified name fallback") end
        for _,guidMode in ipairs({false,true}) do
            SUPERWOW_VERSION=guidMode and "fixture" or nil
            now,slots=10,{party1="Alice",party2="Bob",player="Self"}
            DFUI.Focus:SetFocusUnit("party1")
            fire(f,"OnUpdate",.01)
            slots.party1,slots.party2="Bob","Alice"
            assert(not DFUI.Focus:PredictionUnit(),"stale focus token used for healing")
            fire(f,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
            assert(DFUI.Focus:PredictionUnit()=="party2","focus not rebound on roster event")
            for _,dt in ipairs({.02,.19,.21}) do
                now,called=10+dt,nil
                fire(f,"OnUpdate",.01)
                fire(f,"OnClick","LeftButton")
                assert(called=="party2","focus selected the former roster slot")
            end
            called,slots.party2=nil,nil
            fire(f,"OnClick","LeftButton")
            assert(not called)
            slots.target="Claire"
            SlashCmdList.DFFOCUS()
            SlashCmdList.DFTARGETFOCUS()
            assert(called=="target")
            SlashCmdList.DFCLEARFOCUS()
        end
        UnitName,GetTime,TargetUnit,TargetByName,UnitIsPlayer=name,time,target,byName,players
        UnitExists,SUPERWOW_VERSION=exists,version
        log("PASS: live focus after roster changes, both identity modes, lost unit and target shortcuts")
    end
    local dead,ghost,health=UnitIsDead,UnitIsGhost,UnitHealth
    UnitIsDead,UnitIsGhost,UnitHealth=noop,noop,function() return 75 end
    local debuff,connected,hp,mana=UnitDebuff,UnitIsConnected,UnitHealthMax,UnitManaMax
    UnitIsConnected=function() return true end
    UnitHealthMax=function() return 100 end
    UnitManaMax=function() return 0 end
    UnitDebuff=function(u,i) if i==1 then return "Poison",5,"Poison" end end
    DFUI.Focus:SetFocusUnit("party1")
    fire(f,"OnUpdate",.3)
    local b=f._dfDebuffs[1]
    assert(b.timer:IsShown() and b.timer.text=="12" and b.count.text==5 and b.count:IsShown())
    assert(b.timer.point[1]=="BOTTOM" and b.count.point[1]=="TOPRIGHT")
    assert(b.timer.dfCombatSize+b.count.dfCombatSize<b:GetWidth())
    local poison=UnitDebuff
    UnitDebuff=noop
    fire(f,"OnEvent","party1",nil,"UNIT_AURA")
    assert(not b:IsShown() and not b.timer:IsShown() and not b.count:IsShown(),"focus retained a dispelled aura")
    UnitDebuff=poison
    fire(f,"OnEvent","party1",nil,"UNIT_AURA")
    assert(b:IsShown() and b.timer:IsShown() and b.timer.text=="12")
    local previous=effect
    effect="Unknown same icon"
    fire(f,"OnEvent","party1",nil,"UNIT_AURA")
    assert(b:IsShown() and not b.timer:IsShown(),"different effect reused the old timer")
    effect=previous
    focusHP:SetPrediction(100)
    UnitIsDead=function() return true end
    fire(f,"OnEvent","party1",nil,"UNIT_HEALTH")
    assert(focusHP.predictAmount==0 and not b:IsShown() and focusHP.val_==0,"focus death must clear prediction")
    UnitIsDead=noop
    fire(f,"OnEvent","party1",nil,"UNIT_HEALTH")
    assert(focusHP.val_==75 and not f._dfOfflineText:IsShown(),"focus must recover before the next tick")
    UnitIsConnected=noop
    fire(f,"OnEvent","party1",nil,"UNIT_HEALTH")
    assert(not focusHP:IsShown() and f._dfOfflineText:IsShown())
    UnitIsConnected=function() return true end
    fire(f,"OnEvent","party1",nil,"UNIT_HEALTH")
    assert(focusHP:IsShown() and not f._dfOfflineText:IsShown())
    DFUI.Focus:ClearFocus()
    UnitIsDead,UnitIsGhost,UnitHealth=dead,ghost,health
    UnitDebuff,UnitIsConnected,UnitHealthMax,UnitManaMax=debuff,connected,hp,mana
    log("PASS: localized focus poison, separate stack and timer anchors")

end

-- Inspect the actual mini-frame callbacks, including percentage-only units and reuse.
do
    for key in string.gfind("PetFrame PetName PetFrameTexture PetPortrait TargetofTargetHealthBar TargetofTargetManaBar TargetofTargetName TargetofTargetTexture TargetofTargetPortrait TargetofTargetFrameDebuff1 TargetofTargetBackground","%S+") do
        _G[key]=CreateFrame(nil,key)
    end
    for _,tex in ipairs({PetFrameTexture,TargetofTargetTexture,TargetofTargetBackground}) do
        function tex:SetTexture(file) self.path=file end
    end
    function TargetofTargetBackground:SetAllPoints(t) self.anchor=t end
    for i=1,4 do
        for _,suffix in ipairs({"","Name","HealthBar","ManaBar","LeaderIcon","MasterIcon","Portrait","PVPIcon","Disconnect","Status","Texture"}) do
            local name="PartyMemberFrame"..i..suffix
            _G[name]=CreateFrame(nil,name)
        end
    end
    local member=PartyMemberFrame1
    member.unit="party1"
    local textures,newTexture={},member.CreateTexture
    function member:CreateTexture(name,layer)
        local texture=newTexture(self,name,layer)
        table.insert(textures,texture)
        texture.layer=layer
        return texture
    end
    local clicks={}
    local function nativeClick() table.insert(clicks,this:GetName()..arg1) end
    member:SetScript("OnClick",nativeClick)
    local petButton=CreateFrame("Button","PartyMemberFrame1PetFrame",member)
    petButton:SetScript("OnClick",nativeClick)
    function member:SetHitRectInsets(...) self.hit=arg end
    function member:SetScale(v) self.scale=v end
    function PartyMemberFrame1Portrait:SetVertexColor(...) self.rgb=arg end
    local pvp,ffa=PartyMemberFrame_UpdatePvPStatus,UnitIsPVPFreeForAll
    PartyMemberFrame_UpdatePvPStatus=function() PartyMemberFrame1PVPIcon:Show() end
    UnitIsPVPFreeForAll=function() return false end
    local parts={}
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
    local children={[PetFrame]={},[TargetofTargetFrame]={}}
    for i=1,4 do children[_G["PartyMemberFrame"..i]]={} end
    local create,driver=CreateFrame
    CreateFrame=function(...)
        local f=create(unpack(arg))
        if arg[3]==member then table.insert(parts,f) end
        local list=children[arg[3]]
        if list then table.insert(list,f) end
        local register=f.RegisterEvent
        function f:RegisterEvent(name)
            if name=="PARTY_MEMBERS_CHANGED" then driver=self end
            register(self,name)
        end
        return f
    end
    local createProbe,probe,attempts=UIParent.CreateTexture,nil,0
    function UIParent:CreateTexture(name,layer)
        local t=createProbe(self,name,layer)
        if not probe then
            probe=t
            function t:SetTexture(file)
                if file then
                    attempts=attempts+1
                    if missingPartyFile and file==DFUI.PartyArt.path..missingPartyFile then return end
                end
                self.path=file
            end
            function t:GetTexture() return self.path end
        end
        return t
    end
    run("Mini")
    UIParent.CreateTexture=createProbe
    CreateFrame=create
    local updateBadge=PartyMemberFrame_UpdatePvPStatus
    PartyMemberFrame_UpdatePvPStatus,UnitIsPVPFreeForAll=pvp,ffa
    assert(PetPortrait.w==36 and PetPortrait.h==36 and PetPortrait.point[2]==PetFrameTexture)
    assert(PetPortrait.point[4]==24.5 and PetPortrait.point[5]==-24)
    assert(TargetofTargetTexture.w==112 and TargetofTargetTexture.h==56)
    assert(string.find(PetFrameTexture.path,"\\pet",1,true))
    local missing=DFUI_TEST_MISSING_HUD or {}
    if missing["ToTPortrait.tga"] or missing["ToTInset.tga"] then
        assert(string.find(TargetofTargetTexture.path,"\\pet.blp",1,true))
        assert(not TargetofTargetBackground.path and TargetofTargetBackground.w==60)
    else
        assert(string.find(TargetofTargetTexture.path,"ToTPortrait.tga",1,true))
        assert(string.find(TargetofTargetBackground.path,"ToTInset.tga",1,true) and TargetofTargetBackground.anchor==TargetofTargetTexture)
    end
    near(TargetofTargetTexture.point[4]+24.5*112/128,21.9375)
    near(-TargetofTargetTexture.point[5]+24*56/64,22)
    assert(TargetofTargetPortrait.w==32 and TargetofTargetPortrait.h==32)
    local function bars(parent,border,k,party)
        local hp,mp
        for _,b in ipairs(children[parent]) do
            if rawget(b,"fill") then
                if b.h==10*k then hp=b else mp=b end
            end
        end
        miniGeometry(assert(hp),assert(mp),border,k,party)
    end
    bars(PetFrame,PetFrameTexture,1)
    bars(TargetofTargetFrame,TargetofTargetTexture,112/128)
    if missingPartyFile then
        assert(not DFUI.PartyArt.Ready() and DFUI.PartyArt.missing==missingPartyFile)
        fire(driver,"OnEvent",nil,nil,"PLAYER_ENTERING_WORLD")
        fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
        DFUI.RefreshMiniParty()
        assert(not member.hit and member:GetScript("OnClick")==nativeClick and not textures[1])
        assert(petButton:GetScript("OnClick")==nativeClick)
        for i=1,4 do
            local base="PartyMemberFrame"..i
            assert(_G[base.."HealthBar"]:IsShown() and _G[base.."ManaBar"]:IsShown())
            assert(_G[base.."Texture"]:GetAlpha()==1)
        end
        log("PASS: missing party art preserves native buttons, health, mana and portrait",missingPartyFile)
        return
    end
    assert(DFUI.PartyArt.Ready() and attempts==10 and not probe:IsShown() and not probe.path)
    for i=1,4 do
        local parent=_G["PartyMemberFrame"..i]
        bars(parent,parent,1,true)
    end
    log("PASS: pet, target of target, focus and all four party bar masks")
    assert(not PartyMemberFrame1HealthBar:IsShown() and not PartyMemberFrame1ManaBar:IsShown())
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
    assert(labels["68/12"].text=="50%")
    local exists,health,hidden=UnitExists,UnitHealth,DFUI.raidHidesParty
    local connected=UnitIsConnected
    local reads,other=0,0
    UnitExists=function() return true end
    UnitIsConnected=UnitExists
    local partyHP=250
    UnitHealth=function(u)
        if u=="party1" then reads=reads+1 else other=other+1 end
        return partyHP
    end
    DFUI.raidHidesParty=false
    for _,hp in ipairs({800,150,650,0,250}) do
        partyHP=hp
        fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
        assert(labels["68/12"].text==(hp/10).."%","party health waited for OnUpdate")
    end
    reads=0
    for i=1,10 do
        fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
        fire(driver,"OnEvent","party1",nil,"UNIT_MAXMANA")
    end
    fire(driver,"OnEvent","partypet1",nil,"UNIT_HEALTH")
    assert(reads==20 and other==0 and labels["68/12"].text=="25%")
    assert(not driver:GetScript("OnUpdate"))
    do
        local get,calls=UnitHealth,0
        UnitHealth=function(u)
            calls=calls+1
            if calls==1 then fire(driver,"OnEvent",u,nil,"UNIT_HEALTH") end
            return 250
        end
        fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
        fire(driver,"OnEvent","party2",nil,"UNIT_HEALTH")
        assert(calls==2 and driver:GetScript("OnUpdate"),"party health update lost during a paint")
        fire(driver,"OnUpdate",.016)
        assert(calls==3 and not driver:GetScript("OnUpdate"))
        UnitHealth=get
    end
    reads,other=0,0
    fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
    fire(driver,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
    assert(reads==2 and other==3)
    if driver:GetScript("OnUpdate") then fire(driver,"OnUpdate",.016) end
    assert(reads==2 and other==3)
    fire(driver,"OnEvent",nil,nil,"PLAYER_LEAVING_WORLD")
    fire(driver,"OnEvent","party1",nil,"UNIT_HEALTH")
    assert(not driver:GetScript("OnUpdate") and not DFUI.activeScripts.MiniPartyRetry)
    fire(driver,"OnEvent",nil,nil,"PLAYER_ENTERING_WORLD")
    fire(driver,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
    fire(driver,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
    fire(driver,"OnEvent","party1",nil,"UNIT_MAXHEALTH")
    assert(reads==6 and DFUI.activeScripts.MiniPartyRetry)
    fire(driver,"OnUpdate",.016)
    assert(reads==6 and not driver:GetScript("OnUpdate"))
    log("PASS: immediate party resources on zone and roster events with late-data retry")
    do
        local hp,mp=DFUI.predictBars.party1
        for _,v in ipairs(parts) do if v.fill and v~=hp then mp=v end end
        local portrait=PartyMemberFrame1Portrait
        local path=DFUI.PartyArt.path
        local function at(v,x,y,w,h)
            assert(v.point[2]==member and v.point[1]=="TOPLEFT" and v.point[3]=="TOPLEFT")
            near(v.point[4],x) near(v.point[5],-y) near(v.w,w) near(v.h,h)
        end
        assert(member.w==120 and member.h==53 and member.hit[2]==3)
        do
            local exists,name,hidden,spell=UnitExists,UnitName,DFUI.raidHidesParty,SpellIsTargeting
            local occupant="first"
            DFUI.raidHidesParty=false
            UnitExists=function(u) return u=="party1" or u=="partypet1" end
            UnitName=function(u) return occupant end
            SpellIsTargeting=noop
            for _,button in ipairs({member,petButton}) do
                local count=table.getn(clicks)
                fire(button,"OnMouseDown","LeftButton")
                occupant="second"
                fire(button,"OnClick","LeftButton")
                fire(button,"OnMouseDown","RightButton")
                fire(button,"OnHide")
                fire(button,"OnClick","RightButton")
                assert(not clicks[count+1],"native click crossed a rebind or hide")
                for _,key in ipairs({"LeftButton","RightButton"}) do
                    fire(button,"OnMouseDown",key)
                    fire(button,"OnClick",key)
                    count=count+1
                    assert(clicks[count]==button:GetName()..key)
                end
                occupant="first"
            end
            UnitExists,UnitName,DFUI.raidHidesParty,SpellIsTargeting=exists,name,hidden,spell
        end
        at(textures[1],1,2,120,49)
        assert(textures[1].tex[1]==path.."frame.tga" and textures[1].layer=="ARTWORK")
        at(textures[2],1,2,114,47)
        at(portrait,7,6,37,37)
        at(PartyMemberFrame1Name,46,(GetLocale()=="zhCN" or GetLocale()=="zhTW") and 4 or 6,57,12)
        at(PartyMemberFrame1LeaderIcon,42,-10,16,16)
        at(PartyMemberFrame1Disconnect,-7,-5.5,64,64)
        local horde=UnitFactionGroup("party1")=="Horde"
        near(PartyMemberFrame1PVPIcon.w,horde and 26.4 or 16.8)
        near(PartyMemberFrame1PVPIcon.h,horde and 26.4 or 24.6)
        this=member
        UnitIsPVPFreeForAll=function() return true end
        updateBadge()
        near(PartyMemberFrame1PVPIcon.w,16.8) near(PartyMemberFrame1PVPIcon.h,26.4)
        UnitIsPVPFreeForAll=ffa
        at(hp,45,19,70,10) at(mp,41,30,74,7)
        function hp.fill:SetTexCoord(...) self.uv=arg end
        function mp.fill:SetTexCoord(...) self.uv=arg end
        hp:SetValue(500,true) mp:SetValue(500,true)
        hp:Update() mp:Update()
        assert(hp.fill.uv[1]==29/128 and hp.fill.uv[2]==64/128 and hp.fill.uv[4]==13/16)
        assert(mp.fill.uv[1]==27/128 and mp.fill.uv[2]==64/128 and mp.fill.uv[4]==11/16)
        assert(hp.fill.tex[1]==path.."health.tga" and hp.cutoutTexture==path.."health-tint.tga")
        local kind,colors,power,maximum=0,DFUI.powerColors,UnitPowerType,UnitHealthMax
        local dead,ghost,combat=UnitIsDead,UnitIsGhost,UnitAffectingCombat
        local id,state="A","alive"
        UnitAffectingCombat=function() return state=="combat" end
        UnitExists=function(u) if u=="party1" then return true,id end end
        UnitIsConnected=function() return state~="offline" end
        UnitIsGhost=function() return state=="ghost" end
        UnitIsDead=function() return state=="dead" end
        UnitPowerType=function() return kind end
        local function send(e) fire(driver,"OnEvent","party1",nil,e) end
        state="combat" send("UNIT_FLAGS") assert(textures[2]:IsShown())
        state="alive" send("UNIT_FLAGS") assert(not textures[2]:IsShown())
        for _,value in ipairs({800,150,650}) do
            partyHP=value send("UNIT_HEALTH")
            assert(hp.val==value and portrait.rgb[2]==(value==150 and 0 or 1),"party health alert lost between ticks")
        end
        partyHP=200 send("UNIT_HEALTH")
        local label=labels["68/12"]
        assert(label.text=="20%" and portrait.rgb[2]==0 and member.unitHPPercent==.2)
        partyHP=201 send("UNIT_HEALTH")
        assert(portrait.rgb[2]==1)
        hp:EnablePrediction()
        function hp.predict:SetTexCoord(...) self.uv=arg end
        hp:SetPrediction(333)
        near(hp.predict.uv[1],hp.fill.uv[2]) near(hp.predict.uv[4],13/16)
        send("PARTY_MEMBERS_CHANGED")
        assert(hp.predictAmount==333)
        id="B" send("PARTY_MEMBERS_CHANGED")
        assert(hp.predictAmount==0 and hp.val_==201)
        for _,s in ipairs({"dead","ghost","offline"}) do
            state=s send(s=="offline" and "PARTY_MEMBER_DISABLE" or "UNIT_FLAGS")
            assert(not hp:IsShown() and not mp:IsShown() and labels["68/12"].text=="")
            assert(PartyMemberFrame1Disconnect:IsShown()==(s=="offline"))
            assert(member.fonts[1]:IsShown() and member.fonts[1].text~="")
            if s=="ghost" then near(portrait.rgb[3],.75) elseif s=="dead" then near(portrait.rgb[1],.35) end
            state="alive" send(s=="offline" and "PARTY_MEMBER_ENABLE" or "UNIT_HEALTH")
            assert(hp:IsShown() and mp:IsShown() and not PartyMemberFrame1Disconnect:IsShown())
            assert(not member.fonts[1]:IsShown())
        end
        UnitHealthMax=function() return 0 end
        send("UNIT_MAXHEALTH") assert(not hp:IsShown())
        UnitHealthMax=maximum send("UNIT_MAXHEALTH") assert(hp:IsShown() and hp.val==201)
        DFUI.powerColors={}
        for i,name in ipairs({"mana","rage","focus","energy"}) do
            kind=i-1 send("UNIT_DISPLAYPOWER")
            assert(mp.fill.tex[1]==path..name..".tga")
        end
        DFUI.powerColors[3]={.6,.7,.8}
        send("UNIT_ENERGY")
        assert(mp.fill.tex[1]==path.."power-tint.tga" and mp.baseColor[2]==.7)
        DFUI.powerColors,UnitPowerType=colors,power
        DFUI:SetTempDB("Mini","colorClass",true)
        assert(hp.fill.tex[1]==path.."health-tint.tga")
        DFUI:SetTempDB("Mini","colorClass",false)
        DFUI:SetTempDB("Mini","noPartyPercent",true)
        assert(label.text=="201/1000" and hp.fill.tex[1]==path.."health.tga")
        DFUI:SetTempDB("Mini","miniPartyTextMaxShow",false) assert(label.text=="201")
        DFUI:SetTempDB("Mini","miniTextShow",false) assert(not label:IsShown())
        DFUI:SetTempDB("Mini","miniTextShow",true) assert(label:IsShown())
        DFUI:SetTempDB("Mini","partyFrameScale",1.3) near(member.scale,1.3)
        DFUI:SetTempDB("Mini","partyFrameScale",1)
        DFUI:SetTempDB("Mini","miniPartyTextMaxShow",true)
        DFUI:SetTempDB("Mini","noPartyPercent",false)
        UnitIsDead,UnitIsGhost,UnitAffectingCombat=dead,ghost,combat
        if driver:GetScript("OnUpdate") then fire(driver,"OnUpdate",.016) end
        log("PASS: 10.1 party geometry, health thresholds, slot reuse, prediction, reconnect, power and settings")
    end
    DFUI.raidHidesParty=true
    fire(driver,"OnEvent","party1",nil,"UNIT_MANA")
    assert(not driver:GetScript("OnUpdate"))
    UnitExists,UnitHealth,DFUI.raidHidesParty=exists,health,hidden
    UnitIsConnected=connected
    log("PASS: immediate mini party resources, intermediate health, nested updates and hidden party")
    DFUI.Typography.Bar=bar
    log("PASS: pet, party and target-of-target text callbacks")
end

-- Match the square dispel outline in the 128x64 client atlas.
do
    local border,button=CreateFrame(),CreateFrame()
    function border:SetTexCoord(...) self.uv=arg end
    function border:SetAllPoints(owner) self.owner=owner end
    DFUI.StyleDebuffBorder(border,button)
    local uv=border.uv
    assert(border.owner==button and uv[1]*128==39 and uv[2]*128==73 and uv[3]==0 and uv[4]*64==34)
    log("PASS: dispel border atlas and owner")
end

-- Model an existing XML crop and a client that resets UVs on texture changes.
do
    for name in string.gfind("TargetFrame TargetFrameHealthBar TargetFrameNameBackground TargetFrameTexture TargetFrameBackground TargetFrameManaBar TargetLevelText TargetDeadText","%S+") do
        _G[name]=CreateFrame("Frame",name)
    end
    TargetFrame.name,TargetFrame.portrait=CreateFrame(),CreateFrame()
    TargetHPText,TargetHPPercText=nil,nil
    UnitExists=function() return false end
    local classification="normal"
    UnitClassification=function() return classification end
    for _,tex in {TargetFrameTexture,TargetFrameBackground} do
        function tex:SetTexCoord(...) self.uv=arg end
        function tex:SetTexture(path) self.path=path self.uv=nil end
        function tex:GetTexture() return self.path end
    end
    TargetFrame_UpdateChallenges=function() TargetFrameTexture:SetTexture("UI-TargetingFrame_HC") end
    TargetFrame_CheckDead=function() end
    run("Target")
    local function check(tex,file)
        local uv=tex.uv
        assert(tex.w==256 and tex.h==128 and string.find(tex.path,file,1,true),tex.path)
        assert(uv and uv[1]==0 and uv[2]==1 and uv[3]==0 and uv[4]==1)
    end
    local missing=DFUI_TEST_MISSING_HUD or {}
    local fallback=missing["TargetPortrait.tga"] or missing["TargetInset.tga"]
    local mp=DFUI.TargetArt.Power()
    local old=missing["TargetPower.tga"]
    assert(mp.w==(old and 132 or 134) and mp.x==29 and mp.y==54 and mp.h==10)
    assert(mp.file==(old and "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp" or "TargetPower.tga"))
    local sample={SetTexCoord=function(self,...) self.uv=arg end}
    mp.uv(sample,.5,1)
    assert(sample.uv[1]==.5 and sample.uv[2]==(old and 1 or 195/256))
    assert(sample.uv[3]==(old and 2/16 or 3/16) and sample.uv[4]==(old and 14/16 or 13/16))
    local p=TargetFrame.portrait
    local function normal()
        check(TargetFrameBackground,fallback and "DF1-Background.blp" or "TargetInset.tga")
        check(TargetFrameTexture,fallback and "UI-TargetingFrameDF1.blp" or "TargetPortrait.tga")
        assert(p.w==(fallback and 62 or 58) and p.h==p.w)
        assert(p.point[4]==(fallback and -71 or -73) and p.point[5]==(fallback and -44 or -42))
    end
    normal()
    for class,file in {worldboss="-Boss",rareelite="-RareElite",elite="-Elite",rare="-Rare"} do
        classification=class
        TargetFrame_CheckClassification()
        check(TargetFrameTexture,file..".blp")
        check(TargetFrameBackground,"DF1-Background.blp")
        assert(p.w==62 and p.h==62 and p.point[4]==-71 and p.point[5]==-44)
        classification="normal"
        TargetFrame_CheckClassification()
        normal()
    end
    TargetFrame_UpdateChallenges("player")
    normal()
    log("PASS: target portrait, classification and challenge frame UVs")
end

-- Map and sidebar share the campaign shield and keep numeric labels above 25.
do
    local loader=DFUI.TrySetTexture
    local function holder()
        local h=CreateFrame("Frame")
        h.parts={}
        function h:CreateTexture(_,layer)
            local t=CreateFrame("Texture",nil,self)
            function t:SetTexCoord(...) self.coords=arg end
            function t:SetTexture(file) self.path=file return true end
            self.parts[layer]=t
            return t
        end
        return h
    end
    local h=holder()
    DFUI.Tweaks:QuestBadge(h,32)
    local p=h.parts
    assert(string.find(p.BORDER.path,"quest-poi.tga",1,true))
    assert(string.find(p.OVERLAY.path,"ui-questpoi-numbericons.blp",1,true))
    h:PaintBadge(3,false,false,false)
    assert(p.OVERLAY.coords[1]==2/8 and p.OVERLAY.coords[3]==.5)
    assert(p.BORDER.coords[1]==67/256 and p.BORDER.coords[3]==69/128)
    assert(not p.BACKGROUND:IsShown() and not p.ARTWORK:IsShown())
    h:PaintBadge(3,true,true,true)
    assert(p.BORDER.coords[1]==101/256 and p.BORDER.coords[3]==35/128 and p.OVERLAY.coords[3]==0)
    assert(p.BACKGROUND:IsShown() and p.ARTWORK:IsShown())
    h:PaintBadge(26,true,false,false)
    assert(h.fonts[1].text=="26" and not p.OVERLAY:IsShown() and not p.ARTWORK:IsShown())
    assert(p.BORDER.coords[1]==101/256 and p.BORDER.coords[3]==69/128)
    h:PaintBadge(2,false,true,false)
    assert(p.OVERLAY:IsShown() and p.OVERLAY.coords[1]==1/8 and p.BORDER.coords[3]==1/128 and not p.BACKGROUND:IsShown())
    local path=holder()
    assert(DFUI.MapStyle.NavPath(path))
    path:SetWidth(59)
    DFUI.MapStyle.NavSegment(path,true)
    path.navPaint(false,false)
    assert(path.parts.BACKGROUND.coords[3]==1/128 and path.navArrow.w==15 and path.navArrow.h==30 and path.parts.BACKGROUND.coords[1]==286/512)
    path.navPaint(true,true)
    assert(path.parts.BACKGROUND.coords[3]==33/128)
    local zone=holder()
    zone.region=true
    DFUI.MapStyle.NavSegment(zone,false)
    local shade=zone.parts.BORDER
    function shade:SetAlpha(value) self.opacity=value end
    for _,hover in ipairs({false,true,false}) do
        zone.navPaint(false,hover)
        assert(shade:IsShown() and shade.coords[3]==48/128 and shade.opacity==.42)
    end
    zone.region=false
    zone.navPaint(false,true)
    assert(shade.coords[3]==84/128 and shade.opacity==.55)
    zone.navPaint(false,false)
    assert(not shade:IsShown())
    -- 旧端通用高光会把三角的整个热区染蓝。覆盖原版图集及缺图回退。
    for _,available in ipairs({true,false}) do
        DFUI.TrySetTexture=function() return available end
        local drop=DFUI.MapStyle.NavDrop(path)
        local art=drop.arrow
        function art:SetBlendMode(mode) self.blend=mode end
        function art:SetAlpha(value) self.opacity=value end
        assert(not drop.highlightPath and drop.w==27 and drop.h==30)
        assert(art.w==12 and art.h==(available and 12 or 7))
        for _,reset in ipairs({"OnLeave","OnHide"}) do
            fire(drop,"OnEnter")
            assert(art.blend=="ADD" and art.opacity==1 and not drop.highlightPath)
            fire(drop,"OnMouseDown")
            assert(art.point[4]==0 and art.point[5]==-2)
            fire(drop,"OnMouseUp")
            assert(art.point[5]==-1 and art.blend=="ADD")
            fire(drop,"OnMouseDown")
            fire(drop,reset)
            assert(art.point[5]==-1 and art.blend=="BLEND" and art.opacity==.88)
        end
    end
    DFUI.TrySetTexture=function() return false end
    local fallback=holder()
    DFUI.Tweaks:QuestBadge(fallback,32)
    fallback:PaintBadge(7,true,false,false)
    assert(fallback.fonts[1].text=="7" and not DFUI.MapStyle.NavPath(holder()))
    DFUI.TrySetTexture=loader
    log("PASS: quest shields, numeric overflow, navigation states and unavailable artwork")
end

-- Exercise actual map controls against native mouse-up and recycled pfQuest pins.
do
    -- native.lua 在布局测宽桩安装前缓存过相同字号，用独立字体键测试地图。
    local mapFace=DFUI.Typography.face
    DFUI.Typography.face="MapLayoutFont"
    local now,continent,zone,alt,shift,ctrl=10,1,1,false,false,false
    GetTime=function() return now end
    GetCurrentMapContinent=function() return continent end
    GetCurrentMapZone=function() return zone end
    GetMapInfo=function() return "Map"..continent..zone end
    GetMapContinents=function() return "West","East" end
    GetMapZones=function() return "Valley","Hills" end
    IsAltKeyDown=function() return alt end
    IsShiftKeyDown=function() return shift end
    IsControlKeyDown=function() return ctrl end
    GetCursorPosition=function() return 108,100 end
    local native,show,updates,selects=0,0,0,0
    local db=DFUI.tempDB.WorldMap
    assert(db.questPulse and db.questLevel and db.questDifficulty,"missing default map filters")
    DFUI_CharacterDB={sets={}}
    DFUI.Tweaks.external={}
    local function setup(withQuest)
        local map=CreateFrame("Frame")
        local b=CreateFrame("Button",nil,map)
        WorldMapFrame,WorldMapButton=map,b
        b:SetWidth(1000) b:SetHeight(600)
        function b:GetLeft() return 20 end
        function b:GetTop() return 700 end
        -- Both the map button and header inherit the map's fit-to-screen scale.
        b:SetScale(.4)
        b:SetScript("OnMouseUp",function() native=native+1 end)
        local host=CreateFrame("Frame",nil,map)
        host:SetScale(.4)
        pfMap,pfQuest,pfDatabase,pfQuestMapDropdown=nil,nil,nil,nil
        if withQuest then
            pfQuestMapDropdown=CreateFrame("Frame",nil,b)
            pfQuest={buttonShow=CreateFrame("Button")}
            pfQuest.buttonClean={Click=function(self) self.called=true end}
            pfQuest.buttonReset={Click=function(self) self.called=true end}
            pfQuest.buttonShow:SetScript("OnClick",function() show=show+1 end)
            pfMap={pins={}}
            for i=1,3 do
                local pin=CreateFrame("Button",nil,b)
                function pin:GetParent() return self.parent end
                pin.node={other={questid=23},target={questid=i==3 and 23 or 42}}
                pin.questid=23
                pin:SetScript("OnClick",noop)
                table.insert(pfMap.pins,pin)
            end
            pfMap.pins[2]:Hide()
            function pfMap:UpdateNodes() updates=updates+1 return "updated" end
            pfDatabase={GetQuestIDs=function(self,k) assert(k==3) return {42} end}
            GetQuestLogSelection=function() return 3 end
            pfQuestCompat={GetQuestLogTitle=function() return "Treasure",18,nil,false end}
            GetDifficultyColor=function() return {r=.4,g=1,b=.1} end
            QuestLogTitleButton_OnClick=function() selects=selects+1 end
        end
        if type(withQuest)=="function" then withQuest() end
        local start=table.getn(created)
        local loader=DFUI.TrySetTexture
        if withQuest then
            DFUI.TrySetTexture=function(region,file)
                if string.find(file,"cs_helptextures",1,true) then return true end
                return loader(region,file)
            end
        end
        DFUI.Tweaks:MapTools(host)
        DFUI.TrySetTexture=loader
        local eventFrame,checks=nil,{}
        for i=start+1,table.getn(created) do
            local f=created[i]
            if rawget(f,"WORLD_MAP_UPDATE") then eventFrame=f end
            if f.kind=="CheckButton" then
                checks[f.key]=f
                function f:SetChecked(v) self.checked=v end
                function f:Enable() self.disabled=false end
                function f:Disable() self.disabled=true end
            end
        end
        host.mapFooter.syncReveal()
        return host,b,checks,eventFrame
    end
    local host,b,checks,watch=setup(false)
    assert(not checks.questPulse and checks.coordinates and checks.questSummary)
    do
        local oldSelect,oldTitle=GetQuestLogSelection,GetQuestLogTitle
        local oldCount,oldGoal=GetNumQuestLeaderBoards,GetQuestLogLeaderBoard
        GetQuestLogSelection=function() return 2 end
        GetQuestLogTitle=function(index) assert(index==2) return "Native",5 end
        GetNumQuestLeaderBoards=function(index) assert(index==2) return 1 end
        GetQuestLogLeaderBoard=function(i,index) assert(i==1 and index==2) return "Box 2/5" end
        fire(WorldMapFrame,"OnShow")
        assert(host.mapFooter.summary.progress=="2/5")
        GetQuestLogSelection,GetQuestLogTitle=oldSelect,oldTitle
        GetNumQuestLeaderBoards,GetQuestLogLeaderBoard=oldCount,oldGoal
        fire(WorldMapFrame,"OnShow")
        assert(not host.mapFooter.summary:IsShown())
    end
    local function click(f,button) fire(f,"OnClick",button or "LeftButton") end
    local function mapClick(key) fire(b,"OnMouseUp",key or "LeftButton") end
    local function update() fire(watch,"OnEvent",nil,nil,"WORLD_MAP_UPDATE") end
    do
        local before=db.reveal
        assert(not host.revealToggle and checks.reveal.checked==before)
        click(checks.reveal)
        assert(db.reveal~=before and checks.reveal.checked==db.reveal)
        click(checks.reveal)
        assert(db.reveal==before and checks.reveal.checked==before)
        log("PASS: one reveal control, filter and saved state stay synchronized")
    end
    do
        local prior=ToggleGameMenu
        click(host.regionButton)
        assert(host.regionMenu:IsShown() and host.locatePin.dfDisabled)
        ToggleGameMenu()
        assert(not host.regionMenu:IsShown())
        fire(host.regionMenu,"OnHide")
        assert(ToggleGameMenu==prior and native==0)
    end
    mapClick() mapClick("RightButton")
    ctrl,alt=true,true mapClick() alt=false
    assert(native==3 and not DFUI_CharacterDB.mapWaypoint)
    mapClick() ctrl=false
    assert(native==3 and DFUI_CharacterDB.mapWaypoint)
    alt=true mapClick() alt=false
    local point=DFUI_CharacterDB.mapWaypoint
    assert(native==3 and point.name=="Valley" and DFUI_CharacterDB.sets)
    near(point.x,.25) near(point.y,.75)
    assert(DFUI_MapWaypoint:IsShown() and not DFUI_MapWaypoint.mouse)
    near(DFUI_MapWaypoint.point[4],250) near(DFUI_MapWaypoint.point[5],-450)
    continent=2 update() assert(not DFUI_MapWaypoint:IsShown())
    continent=1 update() assert(DFUI_MapWaypoint:IsShown())
    click(DFUI_MapPinButton) mapClick("RightButton")
    assert(native==3 and DFUI_CharacterDB.mapWaypoint==point)
    local chat
    ChatFrameEditBox=CreateFrame("Frame")
    function ChatFrameEditBox:Insert(s) chat=s end
    shift=true click(DFUI_MapPinButton) shift=false
    assert(chat=="Valley (25.0, 75.0)")
    do
        local mapDB=DFUI.tempDB.Map
        local enabled,tracking=mapDB.enabled,mapDB.trackWaypoint
        mapDB.enabled,mapDB.trackWaypoint=true,true
        mapClick()
        assert(point.paused and native==3 and mapDB.trackWaypoint)
        chat=nil shift=true mapClick() shift=false
        assert(chat=="Valley (25.0, 75.0)" and point.paused)
        mapClick()
        assert(not point.paused and native==3 and DFUI_CharacterDB.mapWaypoint==point)
        mapDB.enabled,mapDB.trackWaypoint=enabled,tracking
        log("PASS: waypoint hit on scaled terrain, pause, resume and share")
    end
    ChatFrameEditBox:Hide()
    ChatFrame_OpenChat=function(s) chat="draft "..s end
    shift=true click(DFUI_MapPinButton) shift=false
    assert(chat=="draft Valley (25.0, 75.0)")
    host,b,checks,watch=setup(true)
    assert(DFUI_MapWaypoint:IsShown() and host.locatePin.point[4]==-174)
    near(DFUI_WorldMapCrumb.rail.w,988)
    do
        local path=DFUI_WorldMapCrumb
        assert(path.point[4]==8 and path.point[5]==25.5 and host.locatePin.point[5]==25.5)
        near(DFUI.Tweaks.mapInsets.top-path.point[5]-path.rail.h/2,25)
        near(path.point[5]-path.rail.h/2,9)
        local parts={}
        for _,f in ipairs(created) do
            if f.parent==path and f.kind=="Button" then table.insert(parts,f) end
        end
        assert(table.getn(parts)==3 and path.rail.h==33 and path.h==30)
        for i,f in ipairs(parts) do
            assert(f.h==30 and f.label.font[2]==12 and f.label.font[3]=="")
            assert(f.label.point[4]==(i==1 and 10 or 20))
            assert(f.navArrow.w==(i==1 and 15 or 21) and f.navArrow.h==30)
            if i>1 then
                assert(f.point[2]==parts[i-1] and f.point[4]==0 and parts[i-1].level>f.level)
                assert(f.w>=f.label:GetStringWidth()+53)
            end
        end
        local dropdown=host.regionButton.parent
        assert(dropdown.point[2]==parts[3] and dropdown.point[4]==-2 and dropdown.level>parts[3].level)
        assert(host.filterButton.w==32 and host.filterButton.h==32 and host.filterButton.point[2]==b)
        assert(host.filterButton.point[4]==-4 and host.filterButton.point[5]==-2)
        assert(DFUI_MapPinButton.w==32 and DFUI_MapPinButton.point[2]==host.filterButton)
        assert(DFUI_MapPinButton.point[4]==0 and DFUI_MapPinButton.level>b:GetFrameLevel())
        local prior=ToggleGameMenu
        click(parts[3])
        assert(host.regionMenu:IsShown())
        ToggleGameMenu() fire(host.regionMenu,"OnHide")
        local arrow
        for _,f in ipairs(created) do
            if f.parent==parts[2] and f.kind=="Button" then arrow=f end
        end
        assert(arrow:IsShown() and arrow.w==27)
        for _,drop in ipairs({arrow,host.regionButton}) do
            fire(drop,"OnEnter")
            assert(not drop.highlightPath and drop.arrow.w==12)
            fire(drop,"OnLeave")
        end
        click(arrow)
        assert(host.regionMenu:IsShown())
        ToggleGameMenu() fire(host.regionMenu,"OnHide")
        assert(ToggleGameMenu==prior and continent==1 and zone==1)
        log("PASS: Dragonflight breadcrumb overlap, dropdown hit areas and map corner tools")
    end
    do
        local footer=host.mapFooter
        footer.explore=true
        footer:LayoutCenter(700)
        near(footer.centerWidth,324)
        near(footer.summary.point[4],52)
        near(footer.task.point[4],footer.status.point[4])
        footer.explore=nil
        footer:LayoutCenter(1000)
        near(footer.summary.point[4],0)
    end
    click(DFUI_MapPinButton,"RightButton")
    assert(not DFUI_CharacterDB.mapWaypoint and not DFUI_MapWaypoint:IsShown())
    click(DFUI_MapPinButton) mapClick()
    assert(DFUI_MapWaypoint:IsShown() and native==3)
    do
        local info,zones,zoom,home,ping=GetMapInfo,GetMapZones,SetMapZoom,SetMapToCurrentZone,WorldMapFrame_PingPlayerPosition
        local count,pings=0,0
        -- Use the measuring FontString fixture, not the bare frame cached by native.lua.
        local face=DFUI.Typography.face
        DFUI.Typography.face="MapTestFont"
        local list={}
        for i=1,36 do list[i]="Area "..i end
        list[1]="Durotar" list[20]="A very long region title for checking compact navigation"
        GetMapZones=function(c) if c==1 then return unpack(list) end return "Westfall" end
        GetMapInfo=function()
            if continent==1 then return zone==0 and "Kalimdor" or list[zone] end
            return "Westfall"
        end
        SetMapZoom=function(c,z)
            count=count+1
            continent,zone=c,z or 0
            update()
        end
        SetMapToCurrentZone=function() SetMapZoom(2,1) end
        WorldMapFrame_PingPlayerPosition=function() pings=pings+1 end
        local function findButton(text)
            for i=table.getn(created),1,-1 do
                local f=created[i]
                if f.kind=="Button" and f.label and (f.fullName==text or f.label.text==DFUI.L(text)) and f:IsShown() then return f end
            end
            error("missing travel button: "..text)
        end
        local prior=ToggleGameMenu
        click(DFUI_MapPinButton) mapClick()
        local saved=DFUI_CharacterDB.mapWaypoint
        assert(saved.file=="Durotar" and not host.locatePin.dfDisabled)
        click(host.regionButton)
        assert(host.regionMenu:IsShown() and count==0)
        click(findButton("下一页"))
        local long=findButton(list[20])
        assert(long.fullName and long.zone==20)
        fire(long,"OnMouseWheel",1)
        assert(long.zone==2)
        fire(long,"OnMouseWheel",-1)
        assert(long.zone==20)
        click(findButton("East"))
        assert(count==0 and not long:IsShown(),"previewing continent changed map")
        click(findButton("West"))
        click(findButton("下一页"))
        click(findButton(list[20]))
        assert(count==1 and zone==20 and not host.regionMenu:IsShown())
        fire(host.regionMenu,"OnHide")
        assert(ToggleGameMenu==prior)
        -- Native minimized map content uses 70% of the toolbar scale.
        host:SetScale(.4/.7)
        pfQuestMapDropdown:SetWidth(248)
        update()
        assert(DFUI_WorldMapCrumb.w>290 and DFUI_WorldMapCrumb.w<350)
        assert(DFUI_WorldMapCrumb.point[4]+DFUI.Tweaks.mapInsets.side==66)
        near(DFUI_WorldMapCrumb.rail.w+DFUI_WorldMapCrumb.point[4],696)
        assert(host.locatePin.point[4]<=-(248-14)*.7)
        -- Wide pfQuest menus leave room for the current zone only.
        pfQuestMapDropdown:SetWidth(420)
        update()
        local visible=0
        for _,f in ipairs(created) do
            if f.parent==DFUI_WorldMapCrumb and f.kind=="Button" and f:IsShown() then
                visible=visible+1
                assert(f.region and not f.dfDisabled and f.point[2]==DFUI_WorldMapCrumb and f.fullName==list[20])
                assert(f.navArrow and f.w+f.navArrow.w<=DFUI_WorldMapCrumb.w)
            end
        end
        assert(visible==1)
        pfQuestMapDropdown:SetWidth(248)
        pfQuestMapDropdown:Hide() fire(pfQuestMapDropdown,"OnHide")
        assert(host.locatePin.point[4]==-8)
        pfQuestMapDropdown:Show() fire(pfQuestMapDropdown,"OnShow")
        assert(host.locatePin.point[4]<=-(248-14)*.7)
        click(host.regionButton)
        assert(findButton(list[20]).sel:IsShown())
        click(findButton("大陆全图"))
        fire(host.regionMenu,"OnHide")
        assert(count==2 and continent==1 and zone==0)
        for name,rect in pairs(DFUI_Libs.mapBounds) do
            local parent=rect[1]==1 and "Kalimdor" or "Azeroth"
            local other=rect[1]==1 and "Azeroth" or "Kalimdor"
            for _,v in ipairs({.15,.5,.85}) do
                local sample={x=v,y=1-v,file=name}
                local mx,my=DFUI.MapNavigation:Project(sample,parent)
                assert(not DFUI.MapNavigation:Project(sample,other))
                if name=="Icepoint" or name=="GMIsland" then
                    assert(not mx,"point outside continent pinned to edge")
                else
                    assert(mx and my,name)
                    local a,b=DFUI.MapNavigation:Project({file=parent,x=mx,y=my},name)
                    near(a,v) near(b,1-v)
                end
            end
        end
        local ocean=DFUI_Libs.mapBounds.Kalimdor
        local east,south=1962.5+.25*5287.5,-1808.33+.75*3525
        assert(DFUI_MapWaypoint:IsShown() and DFUI_CharacterDB.mapWaypoint==saved)
        near(DFUI_MapWaypoint.point[4],1000*(east-ocean[2])/ocean[4])
        near(DFUI_MapWaypoint.point[5],-600*(south-ocean[3])/ocean[5])
        local x,y=DFUI.MapNavigation:Project({file="Kalimdor",x=DFUI_MapWaypoint.point[4]/1000,
            y=-DFUI_MapWaypoint.point[5]/600},"Durotar")
        near(x,.25) near(y,.75)
        assert(not DFUI.MapNavigation:Project(saved,"Westfall"))
        assert(not DFUI.MapNavigation:Project({file="Kalimdor",x=0,y=0},"Durotar"))
        click(host.locatePlayer)
        assert(count==3 and pings==1 and not DFUI_MapWaypoint:IsShown())
        click(host.locatePin)
        assert(count==4 and continent==1 and zone==1 and DFUI_MapWaypoint:IsShown())
        near(DFUI_MapWaypoint.point[4],250) near(DFUI_MapWaypoint.point[5],-450)
        click(host.locatePin)
        assert(count==4 and DFUI_MapWaypoint:GetScript("OnUpdate"))
        now=now+1.6
        fire(DFUI_MapWaypoint,"OnUpdate")
        assert(not DFUI_MapWaypoint:GetScript("OnUpdate"))
        click(DFUI_MapPinButton,"RightButton")
        click(host.locatePin)
        assert(count==4 and host.locatePin.dfDisabled and not DFUI_MapWaypoint:IsShown())
        assert(not host.locatePin:IsShown() and host.locatePlayer.point[3]=="RIGHT")
        local current=host.regionButton.parent.point[2]
        local parent=current.point[2]
        click(parent)
        assert(count==5 and continent==1 and zone==0 and parent.region and not current:IsShown())
        assert(host.regionButton.parent.point[2]==parent)
        -- 长译名会收起世界级，返回大陆后才重新显示。
        local world=parent.point[2]
        assert(world:IsShown() and world.continent==0)
        click(world)
        assert(count==6 and continent==0 and zone==0 and world.region and not parent:IsShown())
        assert(host.regionButton.parent.point[2]==world)
        click(world)
        assert(host.regionMenu:IsShown() and count==6)
        ToggleGameMenu() fire(host.regionMenu,"OnHide")
        continent,zone=1,1
        DFUI.Typography.face=face
        host:SetScale(.4)
        pfQuestMapDropdown:SetWidth(160)
        GetMapInfo,GetMapZones,SetMapZoom,SetMapToCurrentZone,WorldMapFrame_PingPlayerPosition=info,zones,zoom,home,ping
        update()
        log("PASS: region switch, pagination, compact toolbar, player and waypoint location, cross-level projection")
    end
    do
        local nav,m=DFUI.MapNavigation,DFUI.tempDB.Map
        local mini,square,scales=Minimap,m.mapSquare,pfMap.minimap_zoom
        local info,position,cvar,reset=GetMapInfo,GetPlayerMapPosition,GetCVar,SetMapToCurrentZone
        local file,x,y,zoom="Durotar",.1,.75,0
        Minimap=CreateFrame("Frame")
        Minimap:SetWidth(180)
        function Minimap:GetZoom() return zoom end
        GetMapInfo=function() return file end
        GetPlayerMapPosition=function(unit) assert(unit=="player") return x,y end
        GetCVar=function(k) return k=="minimapInsideZoom" and "5" or "0" end
        SetMapToCurrentZone=function() error("navigation disturbed pfQuest map") end
        pfMap.minimap_zoom={[1]={[0]=400,[1]=200}}
        function nav.arrow:SetTexCoord(...) self.uv=arg end
        m.mapSquare=false
        click(DFUI_MapPinButton) mapClick()
        local saved=DFUI_CharacterDB.mapWaypoint
        assert(saved.file==file and nav.driver:GetScript("OnUpdate"))
        nav:Update()
        assert(nav.layer:IsShown() and nav.arrow:IsShown() and not nav.pin:IsShown())
        near(nav.arrow.point[4],77) near(nav.arrow.point[5],0)
        assert(nav.arrow.uv[2]>nav.arrow.uv[6],"arrow must point east")
        do
            local focus,oldPins=GetMouseFocus,pfMap.mpins
            local node=CreateFrame("Button",nil,Minimap)
            node:SetWidth(18) node:SetScale(.5)
            node:SetScript("OnClick",noop)
            function node:GetParent() return self.parent end
            function nav.arrow:SetAlpha(a) self.alpha=a end
            function nav.distance:SetAlpha(a) self.alpha=a end
            pfMap.mpins={node}
            Minimap.x,Minimap.y=100,100
            node.x,node.y=354,200
            GetMouseFocus=function() return Minimap end
            now=now+.21 nav:Update()
            assert(nav.arrow.alpha==.38 and nav.distance.alpha~=.38)
            GetMouseFocus=function() return node end
            now=now+.21 nav:Update()
            assert(nav.arrow.alpha==.12 and node:GetScript("OnClick")==noop and node:GetAlpha()==1)
            node.x,node.y=200,56
            now=now+.21 nav:Update()
            assert(nav.distance.alpha==.12 and nav.arrow.alpha==1)
            node:Hide()
            now=now+.21 nav:Update()
            assert(nav.distance.alpha==1 and not nav.layer.mouse)
            pfMap.mpins,GetMouseFocus=oldPins,focus
            log("PASS: scaled pfQuest overlap, hover and recycled pin visibility")
        end
        x,y=.15,.6
        nav:Update()
        near(nav.arrow.point[4],77/math.sqrt(2)) near(nav.arrow.point[5],-77/math.sqrt(2))
        m.mapSquare=true
        nav:Update()
        near(nav.arrow.point[4],77) near(nav.arrow.point[5],-77)
        x,y=.25-40/5287.5,.75
        nav:Update()
        assert(not nav.arrow:IsShown() and nav.pin:IsShown() and nav.distance.text=="40"..DFUI.L(" 码"))
        near(nav.pin.point[4],18)
        zoom=1 nav:Update() near(nav.pin.point[4],36)
        x=.25 nav:Update()
        assert(nav.distance.text==DFUI.L("已到达") and not nav.pin:IsShown() and not nav.arrow:IsShown())
        now=now+2.6 nav:Update()
        assert(not nav.layer:IsShown() and DFUI_CharacterDB.mapWaypoint==saved)
        file="Barrens" nav:Update() assert(nav.layer:IsShown() and nav.arrow:IsShown())
        file="Westfall" nav:Update() assert(not nav.layer:IsShown())
        file="Unknown" nav:Update() assert(not nav.layer:IsShown())
        file,x,y="Durotar",0,0 nav:Update() assert(not nav.layer:IsShown())
        click(checks.trackWaypoint)
        assert(not nav.driver:GetScript("OnUpdate") and saved==DFUI_CharacterDB.mapWaypoint)
        click(checks.trackWaypoint)
        assert(nav.driver:GetScript("OnUpdate"))
        local pf,resets=pfMap,0
        pfMap=nil
        SetMapToCurrentZone=function() resets=resets+1 end
        x,y,zoom=.25,.5,0
        fire(nav.driver,"OnUpdate")
        assert(resets==0 and nav.arrow:IsShown() and nav.arrow.point[5]<0)
        assert(nav.distance.point[5]>=90+nav.arrow.point[5]+14,"south arrow overlaps distance")
        WorldMapFrame:Hide()
        fire(nav.driver,"OnEvent",nil,nil,"ZONE_CHANGED_NEW_AREA")
        fire(nav.driver,"OnUpdate")
        assert(resets==1)
        x,y=.25,.75
        fire(nav.driver,"OnUpdate")
        assert(nav.arrow:IsShown(),"throttle skipped")
        now=now+.11
        fire(nav.driver,"OnUpdate")
        assert(nav.distance.text==DFUI.L("已到达") and resets==1)
        WorldMapFrame:Show()
        pfMap=pf
        click(DFUI_MapPinButton,"RightButton")
        assert(not nav.driver:GetScript("OnUpdate") and not nav.layer:IsShown())
        Minimap,m.mapSquare,pfMap.minimap_zoom=mini,square,scales
        GetMapInfo,GetPlayerMapPosition,GetCVar,SetMapToCurrentZone=info,position,cvar,reset
        click(DFUI_MapPinButton) mapClick()
        assert(not nav.driver:GetScript("OnUpdate"),"unknown map should stay idle")
        log("PASS: waypoint arrow, circle/square clipping, pfQuest zoom, arrival, map and filter changes")
    end
    local layer=DFUI_MapQuestFocus
    local title=host.mapFooter.task
    local ring
    function layer:CreateTexture()
        ring=CreateFrame()
        function ring:SetAlpha(v) self.alpha=v end
        return ring
    end
    click(pfQuest.buttonShow)
    assert(show==1 and layer:IsShown() and not layer.mouse and title.text=="[18] Treasure")
    assert(title:IsShown() and not host.mapFooter.status:IsShown())
    click(DFUI_MapPinButton)
    assert(not title:IsShown() and host.mapFooter.status:IsShown())
    mapClick("RightButton")
    assert(title:IsShown() and not host.mapFooter.status:IsShown())
    assert(pfMap.pins[1]:GetScript("OnClick")==noop)
    assert(ring.pin==pfMap.pins[1] and ring.alpha>0)
    pfMap.pins[1].GetAlpha=function() return 0 end
    now=now+.1
    fire(layer,"OnUpdate",.1)
    assert(ring.alpha==0,"ring over hidden cluster")
    pfMap.pins[1].node.target=nil
    assert(pfMap:UpdateNodes()=="updated" and updates==1 and title.text=="")
    pfMap.pins[2]:Show()
    pfMap:UpdateNodes()
    assert(title.text=="[18] Treasure")
    db.reveal=false
    local prior=ToggleGameMenu
    click(host.filterButton)
    assert(host.filterMenu:IsShown() and checks.markers.disabled)
    local menu=host.filterMenu
    click(menu.legendButton)
    assert(not menu.questMarkers:IsShown())
    assert(menu.legend:IsShown() and not checks.markers:IsShown() and not db.reveal)
    click(menu.legendButton)
    assert(menu.questMarkers:IsShown())
    assert(not menu.legend:IsShown() and checks.markers:IsShown() and checks.markers.disabled)
    do
        local owner,previous=DFUI.Tweaks.external[45],shagutweaks_mapreveal_onmap
        local control=CreateFrame("CheckButton")
        function control:Click() self.checked=not self.checked end
        function control:GetChecked() return self.checked end
        control:SetScript("OnClick",noop)
        DFUI.Tweaks.external[45],shagutweaks_mapreveal_onmap=true,control
        local old=host.mapFooter.summary.Refresh
        host.mapFooter.summary.Refresh=function() error("unexplored filter re-read the quest log") end
        click(checks.reveal)
        assert(control.checked and checks.reveal.checked and not db.reveal and checks.markers.disabled)
        click(checks.reveal)
        assert(not control.checked and not db.reveal)
        host.mapFooter.summary.Refresh=old
        DFUI.Tweaks.external[45],shagutweaks_mapreveal_onmap=owner,previous
        log("PASS: delegated map filter without quest refresh")
    end
    click(checks.reveal)
    assert(db.reveal and not checks.markers.disabled)
    click(checks.questLevel)
    assert(title.text=="Treasure")
    click(checks.questPulse)
    assert(not layer:IsShown() and not layer:GetScript("OnUpdate") and checks.questLevel.disabled and not checks.questDifficulty.disabled)
    click(checks.questPulse)
    ToggleGameMenu()
    assert(not host.filterMenu:IsShown())
    fire(host.filterMenu,"OnHide")
    assert(ToggleGameMenu==prior)
    for _,key in ipairs({"buttonClean","buttonReset"}) do
        click(host.filterButton)
        click(menu.questMarkers[key])
        assert(pfQuest[key].called and not menu:IsShown())
        fire(menu,"OnHide")
    end
    QuestLogTitleButton_OnClick("LeftButton")
    assert(selects==1 and layer:IsShown())
    now=now+4.1
    fire(layer,"OnUpdate",.1)
    assert(not layer:IsShown() and not layer:GetScript("OnUpdate"))
    assert(not title:IsShown() and host.mapFooter.status:IsShown())
    click(pfQuest.buttonShow)
    zone=2 update()
    assert(not layer:IsShown() and not DFUI_MapWaypoint:IsShown())
    zone=1
    click(pfQuest.buttonShow)
    update()
    assert(layer:IsShown() and DFUI_MapWaypoint:IsShown(),"delayed map event cancelled the fresh focus")
    now=now+5
    fire(layer,"OnUpdate",.1)
    do
        local oldCount,oldGoal=GetNumQuestLeaderBoards,GetQuestLogLeaderBoard
        local calls,finished,skip=0,false,false
        local summary=host.mapFooter.summary
        pfQuest.questlog={[42]={title="Treasure",qlogid=3}}
        pfQuest.TurtleSafeQuestID=function(self,id) if skip and id==42 then return 42 end end
        pfDatabase.GetQuestIDs=function() error("passive summary reselected a quest") end
        GetNumQuestLeaderBoards=function(index)
            assert(index==3 and not skip)
            calls=calls+1
            return 2
        end
        GetQuestLogLeaderBoard=function(i,index)
            assert(index==3)
            if i==1 then return "Chest 1/1","object",1 end
            return "Chest 1/2","object",finished
        end
        local function progress()
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
            fire(watch,"OnEvent",nil,nil,"QUEST_WATCH_UPDATE")
            fire(watch,"OnUpdate",.1)
            assert(not watch:GetScript("OnUpdate"))
        end
        progress()
        assert(calls==1 and summary:IsShown() and summary.progress=="1/2")
        click(summary)
        assert(summary.panel:IsShown() and not summary.panel.mouse)
        fire(summary,"OnEnter")
        assert(layer:IsShown() and ring.pin==pfMap.pins[2])
        finished=true
        progress()
        assert(summary.panel:IsShown() and summary.progress==DFUI.L("已完成") and calls==2)
        fire(summary,"OnLeave")
        assert(not layer:IsShown() and not layer:GetScript("OnUpdate"))
        skip=true
        progress()
        assert(calls==2 and summary.progress==DFUI.L("进行中"))
        click(checks.questSummary)
        assert(not summary:IsShown() and host.mapFooter.status:IsShown())
        click(checks.questSummary)
        pfQuestCompat.GetQuestLogTitle=function() return "Header",0,nil,true end
        progress()
        assert(not summary:IsShown() and not summary.panel:IsShown())
        fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
        GetNumQuestLeaderBoards,GetQuestLogLeaderBoard=oldCount,oldGoal
    end
    fire(WorldMapFrame,"OnHide")
    assert(not watch:GetScript("OnUpdate"))
    assert(not layer:IsShown() and not layer:GetScript("OnUpdate"))
    log("PASS: quest summary, live objectives, protected quests, read-only hover and map legend")
    do
        local saved={}
        local keys={"GetNumQuestLogEntries","GetNumQuestLeaderBoards","GetQuestLogLeaderBoard",
            "SelectQuestLogEntry","IsQuestWatched","AddQuestWatch","RemoveQuestWatch","QuestWatch_Update",
            "GetQuestLogSelection","GetQuestLogTitle","UnitLevel","WorldMapPositioningGuide","pfQuestCompat"}
        for _,key in ipairs(keys) do saved[key]=_G[key] end
        local reads,position,watched=0,4,false
        local entries={{"Valley",0,true},{"Courier",11,false,1},{"Treasure",18},
            {"Protected",8},{"Hills",0,true},{"Outside",13}}
        local function title(i) local q=entries[i] return q[1],q[2],nil,q[3],false,q[4] end
        GetNumQuestLogEntries=function() reads=reads+1 return table.getn(entries),4 end
        GetNumQuestLeaderBoards=function(i) assert(i~=4 or not pfQuest,"protected objectives read") return 1 end
        GetQuestLogLeaderBoard=function(k,i) return "Collect 2/7","item",i==2 end
        SelectQuestLogEntry=function(i) position=i end
        IsQuestWatched=function(i) return watched==i end
        AddQuestWatch=function(i) watched=i end
        RemoveQuestWatch=function(i) watched=false end
        QuestWatch_Update=noop
        UnitLevel=function() return 20 end
        WorldMapPositioningGuide=CreateFrame("Frame")
        host,b,checks,watch=setup(function()
            function pfQuest:UpdateQuestlog()
                local nextLog={}
                for i,e in ipairs(entries) do
                    if e.id then nextLog[e.id]={title=e[1],qlogid=i} end
                end
                self.questlog=nextLog
                return true
            end
        end)
        GetQuestLogSelection=function() return position end
        pfQuestCompat.GetQuestLogTitle=title
        pfQuest.questlog={[42]={title="Treasure",qlogid=3},[52]={title="Protected",qlogid=4}}
        pfQuest.TurtleSafeQuestID=function(self,id,name) return name=="Protected" end
        local pin=pfMap.pins[1]
        pin.node.offer={questid=84,quest="New",qlvl=14,QTYPE="NPC_START"}
        pin.node.future={questid=85,quest="Future",qlvl=25,qmin=25,QTYPE="NPC_START"}
        pfMap.pins[2].node.other={questid=88,quest="Hidden",QTYPE="NPC_START"}
        pfMap.pins[3].node.offer=pin.node.offer
        pfDatabase.GetQuestIDs=function() error("journal must not reselect quests") end
        local s=host.journal
        assert(s.rareToggle and s:GetWidth()==350 and s.search:GetWidth()==222 and s.search.center:GetWidth()==206)
        for _,control in ipairs({s.search,s.toggle,s.rareToggle,s.rareCount,s.heading,s.pinHint}) do
            near(control.point[5]+s.point[5],DFUI_WorldMapCrumb.point[5])
        end
        dofile("tests/rare_page.lua")(s,click,fire,created)
        assert(s.toggle:GetWidth()==25 and host.locatePlayer:GetWidth()==88)
        local drop=pfQuestMapDropdown
        local btn,fs=CreateFrame("Button",nil,drop),drop:CreateFontString()
        pfQuestMapDropdownButton,pfQuestMapDropdownText=btn,fs
        btn:SetScript("OnClick",noop)
        fs:SetText("Tracked quests")
        fire(drop,"OnShow")
        local skin=drop._dfMapSkin
        assert(skin and skin:GetWidth()==146 and skin:GetHeight()==23 and host.locatePin.point[4]==-163)
        fs:SetJustifyH("RIGHT") btn:SetWidth(125)
        fire(drop,"OnShow")
        assert(btn:GetWidth()==146 and fs.justify=="CENTER" and fs:GetText()=="Tracked quests")
        assert(btn:GetScript("OnClick")==noop and skin==drop._dfMapSkin)
        do
            local gc,gz,oldC,oldZ,scale=GetMapContinents,GetMapZones,continent,zone,host:GetScale()
            GetMapContinents=function() return "东部王国" end
            GetMapZones=function() return "希尔斯布莱德丘陵" end
            continent,zone=1,1
            host:SetScale(.4/.7)
            fire(drop,"OnShow")
            local current,used=nil,0
            for _,f in ipairs(created) do
                if f.parent==DFUI_WorldMapCrumb and f.kind=="Button" and f:IsShown() then
                    used=used+f.w+(f.region and f.navArrow.w or 0)
                    assert(not f.fullName and f.label:GetText()~="…")
                    if f.region then current=f.label:GetText() end
                end
            end
            assert(current=="希尔斯布莱德丘陵" and used<=DFUI_WorldMapCrumb.w)
            GetMapContinents,GetMapZones,continent,zone=gc,gz,oldC,oldZ
            host:SetScale(scale)
            fire(drop,"OnShow")
            log("PASS: compact navigation prioritizes the complete zone name")
        end
        fire(btn,"OnEnter") fire(btn,"OnMouseDown") fire(btn,"OnMouseUp") fire(btn,"OnLeave")
        local oldScreen,oldScale=DFUI.GetScreenSizeFor,db.windowScale
        local oldWindow,oldToggle,oldSpecial=db.windowed,ToggleWorldMap,UISpecialFrames
        db.windowed,db.windowScale=true,1
        UISpecialFrames={}
        function DFUI:GetScreenSizeFor(f) return 1200/f:GetScale(),800/f:GetScale() end
        DFUI.Tweaks:MapWindow()
        assert(WorldMapPositioningGuide.point[4]==-359/2 and WorldMapFrame:GetWidth()==1403)
        assert(WorldMapFrame:GetScale()<1 and db.windowScale==1 and b:GetWidth()==1000)
        local function flush()
            fire(s,"OnUpdate",.1)
            assert(not s:GetScript("OnUpdate"))
        end
        local function findRow(id,goal)
            for _,row in ipairs(s.rows) do
                local l=row.line
                if l and l.q and l.q.id==id and (not goal or l.goal) then return row end
            end
        end
        flush()
        assert(table.getn(s.groups[1])==1 and table.getn(s.groups[2])==2 and table.getn(s.groups[3])==1)
        assert(s.groups[3][1].name=="Courier" and findRow(42,true).count.text=="2/7")
        assert(not s.list.scrollbar:IsShown(),"short quest list showed a scrollbar")
        local r=findRow(42)
        assert(s.rows[1]:GetHeight()==31 and s.rows[2]:GetHeight()==23 and s.rows[2].rowTop==31)
        assert(r.prefix.text=="[18]" and r.textLabel.text=="Treasure" and findRow(42,true).textLabel.text=="Collect")
        local goal=findRow(42,true)
        do
            local old=GetDifficultyColor
            local yellow={r=1,g=1,b=0}
            GetDifficultyColor=function(level,isQuest)
                assert(isQuest)
                if level==20 then return yellow end
                if level==18 then return {r=.25,g=.75,b=.25} end
                return {r=.5,g=.5,b=.5,font="QuestDifficulty_Trivial"}
            end
            local normal=DFUI.MapStyle.QuestColor(20)
            local hover=DFUI.MapStyle.QuestColor(20,true)
            assert(normal.r==1 and normal.g==.82 and normal.b==0 and yellow.g==1)
            assert(hover.r==1 and hover.g==1 and hover.b==.1 and yellow.b==0)
            local header=s.rows[1]
            local role=DFUI.Typography.style
            local sizes={groupTitle=13,windowTitle=14,rowMain=12,rowSub=11,note=11}
            local function styled(fs,name,color)
                local c=color or role[name].color
                assert(fs.font[2]==sizes[name] and fs.font[3]=="" and fs.inkOffset[1]==1 and fs.inkOffset[2]==-1,name)
                assert(fs.inkRGB[1]==c[1] and fs.inkRGB[2]==c[2] and fs.inkRGB[3]==c[3],name)
            end
            styled(header.textLabel,"groupTitle") styled(header.count,"note")
            styled(goal.textLabel,"rowSub") styled(goal.count,"rowSub") styled(r.prefix,"rowSub")
            styled(s.heading,"windowTitle") styled(s.pinHint,"note")
            fire(header,"OnEnter")
            styled(header.textLabel,"groupTitle") styled(header.count,"note")
            fire(header,"OnLeave")
            styled(header.textLabel,"groupTitle")
            click(checks.questPulse)
            assert(not db.questPulse and not checks.questDifficulty.disabled)
            click(checks.questDifficulty) flush()
            styled(r.textLabel,"rowMain") styled(r.prefix,"rowSub")
            click(checks.questDifficulty) flush()
            assert(not db.questPulse and r.textLabel.inkRGB[1]==.25 and r.prefix.inkRGB[2]==.74)
            click(checks.questPulse)
            assert(findRow(84).textLabel.inkRGB[1]==.5)
            styled(goal.count,"rowSub") styled(goal.textLabel,"rowSub")
            s:AreaHover(42)
            assert(r.textLabel.inkRGB[2]==.93)
            styled(goal.count,"rowSub") styled(r.prefix,"rowSub")
            s:AreaHover(nil)
            assert(r.textLabel.inkRGB[2]==.75)
            styled(goal.count,"rowSub") styled(r.prefix,"rowSub")
            GetDifficultyColor=old
        end
        assert(s.rows[1].textLabel.text=="Valley" and s.rows[1].count.text=="(3)")
        assert(s.rows[1].count.point[2]==s.rows[1] and s.rows[1].count.point[4]==-5)
        assert(s.rows[2].line.q.name=="Courier" and s.rows[2].icon:IsShown())
        assert(s.rows[7].line.group==1 and s.rows[7].count.point[4]==-29)
        do
            local before=position
            assert(s.rows[9].line.group=="Hills" and s.rows[9].line.collapsed)
            click(s.rows[9])
            assert(s.rows[10].line.q.name=="Outside" and position==before)
            click(s.rows[9])
            s.search:SetText("outside") fire(s.search,"OnTextChanged")
            assert(s.rows[1].line.group=="Hills" and s.rows[2].line.q.name=="Outside")
            s.search:SetText("") fire(s.search,"OnTextChanged")
            assert(s.rows[9].line.collapsed and position==before)
            log("PASS: Dragonflight native zones, independent folds and cross-zone search")
        end
        near(r.textLabel.point[4],47)
        near(goal.textLabel.point[4],59)
        near(goal.prefix.point[4],r.textLabel.point[4])
        near(s.rows[1].icon.point[4],r.check.point[4])
        near(s.rows[1].icon.point[5],s.rows[1].fold.point[5])
        near(goal.count.point[4],-5)
        near(goal.textLabel.font[2],11)
        near(r.textLabel.font[2],12)
        assert(not r.glow:IsShown() and not s.tip:IsShown())
        -- Overlapping points share the decoration only. A distant objective keeps its own ring.
        do
            local layer,createdRings=DFUI_MapQuestFocus,{}
            local oldCreate=layer.CreateTexture
            function layer:CreateTexture()
                local t=CreateFrame()
                table.insert(createdRings,t)
                return t
            end
            local points=r.line.q.pinned
            local function extra(x)
                local p=CreateFrame("Button",nil,b)
                p.node={quest={questid=42}}
                function p:GetParent() return b end
                function p:GetCenter() return x,200 end
                return p
            end
            local a,b2,c=extra(300),extra(308),extra(372)
            r.line.q.pinned={a,b2,c}
            fire(r,"OnEnter")
            assert(table.getn(createdRings)==2 and createdRings[1].pin==a and createdRings[2].pin==c)
            assert(b2:IsShown() and b2.node.quest.questid==42)
            fire(r,"OnLeave")
            assert(not createdRings[1].pin and not createdRings[2].pin and not layer:GetScript("OnUpdate"),
                "hidden pulse retained pin frames or ticker")
            local api,pattern=pfUI,QUEST_OBJECTS_FOUND
            pfUI={api={SanitizePattern=function(p) return "(.*) (%d+)/(%d+)" end}}
            QUEST_OBJECTS_FOUND="%s %d/%d"
            a.node.quest.item={"Other"}
            c.node.quest.item={"Collect"}
            fire(goal,"OnEnter")
            assert(createdRings[1].pin==c and not createdRings[2]:IsShown())
            fire(goal,"OnLeave")
            pfUI,QUEST_OBJECTS_FOUND=api,pattern
            r.line.q.pinned={}
            fire(r,"OnEnter")
            assert(not layer:GetScript("OnUpdate"),"empty hover ran a per-frame pulse")
            fire(r,"OnLeave")
            r.line.q.pinned=points
            layer.CreateTexture=oldCreate
        end
        local unrelated=pfMap.pins[3]
        local shown=unrelated.IsShown
        unrelated.IsShown=function() error("hover scanned unrelated pin") end
        s:PinHover(pin)
        assert(r.glow:IsShown() and findRow(84).glow:IsShown())
        s:PinHover(nil)
        assert(not r.glow:IsShown())
        fire(r,"OnEnter")
        assert(DFUI_MapQuestFocus:IsShown() and position==4 and s.tip:IsShown() and r.glow:IsShown())
        assert(not r.selection:IsShown() and findRow(42,true).wash:IsShown() and s.tip:GetWidth()==269)
        assert(r.selection.point[1]=="BOTTOMRIGHT" and r.selection.point[5]==0)
        local wash=findRow(42,true).wash
        assert(wash.point[1]=="BOTTOMRIGHT" and wash.point[4]==2 and wash.point[5]==0)
        unrelated.IsShown=shown
        fire(r,"OnLeave")
        assert(not wash:IsShown())
        assert(not DFUI_MapQuestFocus:IsShown() and not s.tip:IsShown() and not r.selection:IsShown())
        -- Client started before the two atlas pages existed. Record the actual layers
        -- and emulate SetTexture success, failure and 1.12's nil/readback variant.
        do
            local create=CreateFrame
            local paperOK=mapTextureMode=="ready" or mapTextureMode=="paper"
            local rewardsOK=mapTextureMode=="ready" or mapTextureMode=="rewards"
            CreateFrame=function(...)
                local f=create(unpack(arg))
                function f:CreateTexture(_,layer)
                    local t=create("Texture",nil,self)
                    t.layer=layer
                    function t:SetDrawLayer(v) self.layer=v end
                    function t:SetTexCoord(...) self.uv=arg end
                    function t:GetTexture() return self.path end
                    function t:SetTexture(path,g,b,a)
                        if type(path)=="number" then
                            if layer=="BACKGROUND" and a==1 then self.parent.fill={path,g,b,a} end
                            return
                        end
                        if type(path)~="string" then return end
                        if string.find(path,"journal-details.tga",1,true) and not paperOK then return 0 end
                        if string.find(path,"journal-rewards.tga",1,true) and not rewardsOK then return end
                        if mapTextureMode=="missing" then return false end
                        self.path=path
                        if string.find(path,"journal-rewards.tga",1,true) then self.parent.rewardArt=true end
                        if string.find(path,"journal-parts.tga",1,true) then self.parent.listArt=true end
                        if mapTextureMode=="ready" then return true end
                    end
                    return t
                end
                return f
            end
            click(r)
            CreateFrame=create
            local d=s.detail
            assert(d.fill[1]>.8 and d.fill[2]>.7 and d.fill[3]>.45 and d.dock.fill[1]<.25)
            assert(d.paper.layer=="BORDER" and d.paper.uv[4]==(paperOK and 465/512 or .70))
            assert((d.dock.rewardArt or false)==rewardsOK)
            if not rewardsOK and mapTextureMode~="missing" then assert(d.dock.listArt and d.listArt) end
            if mapTextureMode=="missing" then assert(not d.paper.path)
            else assert(string.find(d.paper.path,paperOK and "journal-details.tga" or "questlog_right_bg.blp",1,true)) end
            log("PASS: quest paper fallback and contrasting underlays",mapTextureMode)
        end
        assert(position==3 and host.mapFooter.summary.id==42 and DFUI_MapQuestFocus:IsShown())
        assert(s.detail.quest.id==42 and not s.list:IsShown() and not s.search:IsShown())
        click(s.detail.back)
        assert(s.list:IsShown() and s.search:IsShown() and not s.detail:IsShown())
        click(r.check)
        assert(watched==3)
        do
            local chat=ChatFrameEditBox
            ChatFrameEditBox=CreateFrame("Frame")
            local link
            pfQuestCompat.InsertQuestLink=function(id,name) link={id,name} end
            shift=true
            click(goal)
            assert(link[1]==42 and link[2]=="Treasure" and watched==3)
            ChatFrameEditBox=nil
            click(goal)
            assert(not watched)
            click(r)
            assert(watched==3)
            click(findRow(84))
            assert(watched==3 and position==3)
            shift=false
            ChatFrameEditBox=chat
            pfQuestCompat.InsertQuestLink=nil
            fire(r,"OnMouseDown")
            near(r.textLabel.point[4],48)
            fire(r,"OnLeave")
            near(r.textLabel.point[4],47)
        end
        flush()
        do
            local saved={}
            local keys={"GetQuestLogQuestText","GetQuestLogRewardMoney","GetQuestLogRewardSpell","GetNumQuestLogChoices","GetQuestLogChoiceInfo",
                "GetNumQuestLogRewards","GetQuestLogRewardInfo","GetQuestLogPushable","GetNumPartyMembers",
                "QuestLogPushQuest","SetAbandonQuest","GetAbandonQuestName","GetAbandonQuestItems","StaticPopup_Show"}
            for _,key in ipairs(keys) do saved[key]=_G[key] end
            local calls,shared,popup,armed=0,0,nil,nil
            GetQuestLogQuestText=function()
                assert(position==3,"protected or unrelated quest read")
                calls=calls+1
                return "Story","Find the treasure"
            end
            GetQuestLogRewardMoney=function() assert(position==3) return 12345 end
            GetQuestLogRewardSpell=function() return "icon","Spell" end
            GetNumQuestLogChoices=function() return 1 end
            GetQuestLogChoiceInfo=function() return "Blade",nil,1 end
            GetNumQuestLogRewards=function() return 1 end
            GetQuestLogRewardInfo=function() return "Potion",nil,3 end
            GetNumPartyMembers=function() return 1 end
            GetQuestLogPushable=function() return position==3 end
            QuestLogPushQuest=function() assert(position==3) shared=shared+1 end
            SetAbandonQuest=function() armed=position end
            GetAbandonQuestName=function() return entries[armed][1] end
            StaticPopup_Show=function(which,name) assert(which=="ABANDON_QUEST") popup=name end
            local prior=ToggleGameMenu
            click(goal,"RightButton")
            local menu=s.context
            assert(menu.cover:IsShown() and menu.items[1].action=="details" and calls==0 and not armed)
            watched=false
            QuestWatch_Update() flush()
            assert(menu.cover:IsShown() and menu.items[3].label.text==DFUI.L("追踪"),"watch expiry dismissed or left a stale menu")
            watched=3
            QuestWatch_Update() flush()
            assert(menu.cover:IsShown() and menu.items[3].label.text==DFUI.L("取消追踪"))
            ToggleGameMenu()
            assert(not menu.cover:IsShown())
            fire(menu.cover,"OnHide")
            assert(ToggleGameMenu==prior)
            click(r,"RightButton")
            click(menu.items[1]) fire(menu.cover,"OnHide")
            local d=s.detail
            assert(d.quest.id==42 and calls==1 and d.body=="Story" and d.objective=="Find the treasure")
            assert(d.buttons.locate.point[2]==d.back and d.back:GetWidth()+5+d.buttons.locate:GetWidth()<=s:GetWidth()-128)
            assert(d.buttons.abandon.point[4]<d.buttons.share.point[4] and d.buttons.share.point[4]<d.buttons.watch.point[4])
            assert(d.rewards[1].text=="Blade" and d.rewards[2].text=="Potion × 3" and d.rewards.money==12345)
            assert(d.moneyRow:IsShown() and d.moneyRow.units[3].value.text=="45")
            assert(d.dock.title.point[5]==((mapTextureMode=="ready" or mapTextureMode=="rewards") and -26 or -19))
            local oldItem,oldSpell=GameTooltip.SetQuestLogItem,GameTooltip.SetQuestLogRewardSpell
            local oldReward=QuestLogRewardItem_OnClick
            local reward
            QuestLogRewardItem_OnClick=function() reward=this.type end
            click(d.rewardRows[2])
            assert(reward=="reward")
            QuestLogRewardItem_OnClick=oldReward
            local item
            function GameTooltip:SetQuestLogItem(kind,index) item=kind..index end
            function GameTooltip:SetQuestLogRewardSpell() item="spell" end
            fire(d.rewardRows[1],"OnEnter") assert(item=="choice1")
            fire(d.rewardRows[2],"OnEnter") assert(item=="reward1")
            fire(d.rewardRows[3],"OnEnter") assert(item=="spell")
            GameTooltip.SetQuestLogItem,GameTooltip.SetQuestLogRewardSpell=oldItem,oldSpell
            assert(d.paper and d.fields[1].font[3]=="" and d.rewardRows[1].backing)
            assert(d.dock:IsShown() and d.dock:GetHeight()<=275 and d.fields[3].rule:IsShown())
            assert(d.rewardRows[1]:GetHeight()==d.rewardRows[1].icon:GetHeight())
            assert(d.rewardRows[2].count.text=="3" and d.rewardRows[2].nameText.text=="Potion")
            assert(d.rewardRows[1].point[2]~=d.fields[1].point[2],"rewards scrolled with quest text")
            for _,i in ipairs({1,3,4,5}) do
                local f=d.fields[i]
                assert(f.inkRGB[1]==0 and f.inkRGB[2]==0 and f.inkRGB[3]==0)
                local size=i==1 and 14 or i==3 and 13 or 12
                assert(f.font[2]==size and f.font[3]=="" and f.inkOffset[1]==0 and f.inkOffset[2]==0)
            end
            do
                -- 按钮四种状态：默认、悬停、禁用，以及放弃任务的危险色。
                local T=DFUI.Typography
                local function check(b,role,state,flags)
                    local x,y,z=T.Color(role,state)
                    local c,font=b.label.inkRGB,b.label.font
                    assert(c[1]==x and c[2]==y and c[3]==z and font[2]==T.dense and font[3]==flags,role..(state or ""))
                    assert(b.label.inkOffset[1]==1)
                end
                check(d.back,"button",nil,"OUTLINE")
                fire(d.back,"OnEnter") check(d.back,"button","hover","OUTLINE")
                fire(d.back,"OnLeave") check(d.back,"button",nil,"OUTLINE")
                check(d.buttons.abandon,"danger",nil,"OUTLINE")
                d.buttons.abandon:SetEnabledDF(false) check(d.buttons.abandon,"danger","disabled","")
                d.buttons.abandon:SetEnabledDF(true) check(d.buttons.abandon,"danger",nil,"OUTLINE")
                check(host.locatePlayer,"tab",nil,"")
                assert(host.locatePlayer.h==27 and host.locatePin.h==27)
                assert(fs.font[2]==T.dense and fs.font[3]=="" and fs.inkRGB[1]==1)
                assert(menu.items[1].label.font[3]=="" and menu.items[1].label.inkRGB[3]==1)
            end
            assert(d.fields[5].text=="Collect" and d.goals[1].count.text=="2/7")
            assert(d.fields[1].point[4]==d.fields[2].point[4] and d.fields[2].font[2]==12)
            assert(d.dock.title.font[2]==13 and d.goals[1].count.font[2]==12)
            assert(d.fields[5].point[4]==19 and d.goals[1].count.point[4]==0)
            assert(d.rewardRows[1].nameText.font[2]==12 and d.moneyRow.units[1].value.font[2]==12)
            do
                local g,fs=d.goals[1],d.fields[5]
                assert(g.located.parent==g and g.located.layer=="ARTWORK")
                assert(g.located:GetWidth()==16 and g.bullet:GetWidth()==5)
                assert(g.located:IsShown()~=g.bullet:IsShown())
                assert(g.located.point[4]==g.bullet.point[4] and g.located.point[5]==g.bullet.point[5])
                near(fs.point[5]-g.point[5],g.count.point[5])
                near(fs.point[5]-g.point[5]-fs.font[2]/2,g.located.point[5])
                assert(fs.point[4]+fs:GetWidth()+10+DFUI.MeasureWidth(g.count.text,g.count)<=g:GetWidth())
                if mapTextureMode~="missing" then
                    assert(string.find(g.located.path,"waypoint.tga",1,true) and string.find(g.bullet.path,"dot.tga",1,true))
                end
                -- 同一行复用为多行目标、无计数完成项，再还原。模拟字体引擎返回两行实高。
                local goal,getHeight=d.quest.goals[1],fs.GetStringHeight
                local original,done=goal.text,goal.done
                local function relayout()
                    d.lastHeight=nil
                    d:Display(d.quest,false)
                end
                local name="石皮野猪肉 石皮野猪肉 石皮野猪肉 石皮野猪肉"
                goal.text=name.."：5/15"
                fs.GetStringHeight=function() return 28 end
                relayout()
                assert(fs.text==name and g.count.text=="5/15" and g:GetHeight()==38)
                near(fs.point[5]-g.point[5],g.count.point[5])
                near(fs.point[4]+fs:GetWidth()+10+DFUI.MeasureWidth("5/15",g.count),g:GetWidth())
                local firstX,firstY=fs.point[4],fs.point[5]
                goal.text,goal.done="Return to camp",true
                fs.GetStringHeight=getHeight
                relayout()
                assert(fs.text==goal.text and g.count.text=="" and g.doneMark:IsShown())
                near(fs.point[4],firstX) near(fs.point[5],firstY)
                near(g.doneMark.point[4]+16,g:GetWidth())
                near(fs.point[4]+fs:GetWidth()+8,g.doneMark.point[4])
                goal.text,goal.done=original,done
                relayout()
                assert(not g.doneMark:IsShown() and g.count.text=="2/7" and fs.text=="Collect")
            end
            do
                local timer,money,seconds,remaining=GetQuestLogTimeLeft,GetQuestLogRequiredMoney,SecondsToTime,TIME_REMAINING
                local count=GetNumQuestLogRewards
                local ticks=75
                GetQuestLogTimeLeft=function() return ticks end
                GetQuestLogRequiredMoney=function() return 12345 end
                SecondsToTime=function(n) return tostring(n) end
                TIME_REMAINING="Time"
                GetNumQuestLogRewards=function() return 9 end
                d.dirty=true
                d:Display(d.quest,false)
                assert(d.timer.text=="Time 75" and d.rewards.cost==DFUI.Inventory:VendorMoney(d.rewards.money))
                ticks=74
                fire(d,"OnUpdate",1)
                assert(d.timer.text=="Time 74")
                assert(d.dock:GetHeight()==275 and d.items.scrollbar:IsShown())
                assert(d.rewardRows[2].point[5]==d.rewardRows[3].point[5] and d.rewardRows[2].point[4]<d.rewardRows[3].point[4])
                local bodyOffset=d.view.scrollbar.lastOffset
                fire(d.items,"OnMouseWheel",-1)
                assert(d.items.scrollbar.lastOffset>0 and d.view.scrollbar.lastOffset==bodyOffset)
                GetNumQuestLogRewards=count
                GetQuestLogTimeLeft,GetQuestLogRequiredMoney,SecondsToTime,TIME_REMAINING=timer,money,seconds,remaining
                d.dirty=true
                d:Display(d.quest,false)
                assert(not d.timer and not d:GetScript("OnUpdate") and not d.rewards.cost and not d.items.scrollbar:IsShown())
                assert(not d.rewardRows[4].item and not d.rewardRows[4]:IsShown())
                log("PASS: Dragonflight separate rewards, two columns, timer, required money and recycled rows")
            end
            do
                -- 8308：同排时硬币和物品热区互不覆盖，长名称和无法测宽时独占下一行。
                local original=d.rewards
                local row,cash=d.rewardRows[1],d.moneyRow
                d.rewards={{name="布莱恩的锄头",kind="reward",index=1,quality=2},money=49800}
                local function relayout()
                    d.lastHeight=nil
                    d:Display(d.quest,false)
                end
                relayout()
                assert(cash:IsShown() and cash.units[1].value.text=="4" and cash.units[2].value.text=="98")
                assert(not cash.units[3].coin:IsShown() and not cash.units[3].value:IsShown())
                assert(row.point[4]==cash:GetWidth()+8 and row.point[5]==cash.point[5])
                assert(row.point[4]+row:GetWidth()==s:GetWidth()-40 and row:GetHeight()==30)
                local measure=row.nameText.GetStringWidth
                for _,width in ipairs({0,360}) do
                    row.nameText.GetStringWidth=function() return width end
                    relayout()
                    assert(row.point[4]==0 and row.point[5]==cash.point[5]-36)
                end
                row.nameText.GetStringWidth=measure
                d.rewards.money=nil
                relayout()
                assert(not cash:IsShown() and row.point[5]==-3)
                d.rewards=original
                relayout()
                assert(cash.units[3].value:IsShown() and cash.units[3].coin:IsShown())
                log("PASS: 8308 reward alignment, denomination visibility and safe wrapping")
            end
            do
                local oldHeight=s.height
                local sb=d.view.scrollbar
                assert(not sb:IsShown())
                s.height=300
                d:Display(d.quest,false)
                assert(sb:IsShown() and sb.lastMaxOffset>0)
                fire(sb,"OnMouseWheel",-1)
                assert(sb.lastOffset==math.min(46,sb.lastMaxOffset))
                local section=d.fields[3]
                assert(section.hasRule and sb.lastMaxOffset>section.sectionTop+1)
                local top=section.sectionTop
                for _,at in ipairs({top+1,top}) do
                    local old=sb.lastOffset
                    fire(sb,"OnMouseWheel",(old-at)/46)
                    near(sb.lastOffset,at)
                    assert(section:IsShown()==(at==top) and section.rule:IsShown()==section:IsShown())
                end
                s.height=oldHeight
                d:Display(d.quest,false)
                assert(not sb:IsShown())
            end
            fire(d.goals[1],"OnEnter")
            assert(DFUI_MapQuestFocus:IsShown())
            fire(d.goals[1],"OnLeave")
            click(d.goals[1],"RightButton")
            assert(menu.cover:IsShown() and menu.goal==d.quest.goals[1] and menu.point[2]==UIParent)
            assert(menu.items[5].divider:IsShown() and menu.items[5].action=="abandon")
            click(menu.items[2]) fire(menu.cover,"OnHide")
            assert(d.quest.id==42 and DFUI_MapQuestFocus:IsShown())
            for i=1,5 do pfMap:UpdateNodes() end
            flush()
            assert(calls==3 and d.quest.id==42,"pin refresh repeated detail lookup")
            GetNumPartyMembers=function() return 0 end
            fire(watch,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
            assert(d.buttons.share.dfDisabled)
            click(d.buttons.share)
            assert(shared==0)
            GetNumPartyMembers=function() return 1 end
            fire(watch,"OnEvent",nil,nil,"PARTY_MEMBERS_CHANGED")
            click(d.buttons.share)
            assert(shared==1 and not armed)
            click(d.buttons.abandon)
            assert(popup=="Treasure" and armed==3)
            flush()
            local beforeWatch=calls
            local priorGroups=s.groups
            local oldGoal=GetQuestLogLeaderBoard
            GetQuestLogLeaderBoard=function() error("watch toggles reread objectives") end
            click(d.buttons.watch) flush()
            assert(not watched)
            click(d.buttons.watch) flush()
            assert(watched==3)
            for i=1,20 do QuestWatch_Update() end
            flush()
            assert(s.groups==priorGroups,"watch update rebuilt quest groups")
            assert(calls==beforeWatch and d.buttons.watch.label.text==DFUI.L("取消追踪"),"watch toggle reread details or left a stale label")
            local goalReads=0
            GetQuestLogLeaderBoard=function(_,index)
                if index==3 then goalReads=goalReads+1 end
                return "Collect 4/7","item",false
            end
            QuestWatch_Update()
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
            fire(watch,"OnEvent",nil,nil,"QUEST_WATCH_UPDATE")
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
            QuestWatch_Update()
            flush()
            assert(goalReads==1 and host.mapFooter.summary.progress=="4/7" and calls==beforeWatch+1,
                "journal and summary did not share a single update")
            assert(d.quest.id==42 and d.fields[5].text=="Collect" and d.goals[1].count.text=="4/7")
            GetQuestLogLeaderBoard=oldGoal
            do
                local oldMoney=GetQuestLogRewardMoney
                local copper=1050
                GetQuestLogRewardMoney=function() assert(position==3) return copper end
                fire(watch,"OnEvent","party1",nil,"UNIT_QUEST_LOG_CHANGED")
                assert(not s:GetScript("OnUpdate") and d.rewards.money==12345)
                for _,key in ipairs({"UNIT_QUEST_LOG_CHANGED","UPDATE_FACTION","PLAYER_LEVEL_UP"}) do
                    fire(watch,"OnEvent","player",nil,key)
                    flush()
                    assert(d.quest.id==42 and d.rewards.money==copper)
                    copper=copper+100
                end
                -- 如果第三方钩子在接口读取过程中改变选中项，整批奖励都不能显示。
                GetQuestLogRewardMoney=function() position=2 return 49800 end
                fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
                fire(s,"OnUpdate",.1)
                assert(position==2 and not d.quest and not d.rewards and not d.rewardRows[1].item)
                GetQuestLogRewardMoney=oldMoney
                flush()
                click(findRow(42))
                assert(d.quest.id==42 and d.rewards.money==12345 and position==3)
                log("PASS: native reward events, selection change mid-read and reopen")
            end
            click(d.back)
            assert(not d.rewards and not d.body and not d.goals[1].goal and not d.rewardRows[1].item,
                "closed detail retained goal or reward")
            click(r,"RightButton")
            entries[3][1]="Reused"
            armed=nil
            click(menu.items[5]) fire(menu.cover,"OnHide")
            assert(not armed,"stale menu armed a different quest")
            entries[3][1]="Treasure"
            flush()
            click(findRow(42),"RightButton")
            pfQuest.questlog[43],pfQuest.questlog[42]=pfQuest.questlog[42],nil
            click(menu.items[5]) fire(menu.cover,"OnHide")
            assert(not armed,"same-title replacement armed by stale menu")
            pfQuest.questlog[42],pfQuest.questlog[43]=pfQuest.questlog[43],nil
            flush()
            click(findRow(52))
            assert(d.quest.name=="Protected" and not d.rewards[1] and not d.body and not d.rewardRows[1]:IsShown())
            click(d.back)
            local oldClick=pin:GetScript("OnClick")
            pfMap.NodeClick=oldClick
            local oldUp=pin:GetScript("OnMouseUp")
            pin:SetScript("OnMouseUp",noop)
            s:PinHover(pin)
            assert(pin:GetScript("OnMouseUp")==noop)
            pin:SetScript("OnMouseUp",oldUp)
            s:PinHover(pin)
            local up=pin:GetScript("OnMouseUp")
            assert(up and s.heading.text=="Valley" and s.pinHint:IsShown())
            fire(pin,"OnMouseUp","LeftButton")
            shift=true fire(pin,"OnMouseUp","RightButton") shift=false
            assert(not d.quest and not menu.cover:IsShown() and pin:GetScript("OnClick")==oldClick)
            fire(pin,"OnMouseUp","RightButton")
            assert(menu.cover:IsShown() and table.getn(menu.choices)==2)
            assert(menu.items[1].quest.id==84 and menu.items[2].quest.id==42)
            local count=calls
            click(menu.items[1]) fire(menu.cover,"OnHide")
            assert(d.quest.id==84 and position==4 and calls==count and not d.rewards[1])
            local nodes=pin.node
            pin.node={{questid=42},{questid=42}}
            fire(pin,"OnMouseUp","RightButton")
            assert(d.quest.id==42 and position==3 and not menu.cover:IsShown())
            pin.node=nodes
            s:PinHover(nil)
            assert(pin:GetScript("OnMouseUp")==up and pin:GetScript("OnClick")==oldClick)
            click(d.back)
            pfMap.NodeClick=nil
            -- 原生日志先移位，pfQuest 稍后更新任务索引，手动模式不发 UpdateNodes。
            local function abandonSequence()
                local original,oldLog,oldPosition,oldCount=entries,pfQuest.questlog,position,GetNumQuestLeaderBoards
                entries={{"Valley",0,true},{"First",10,id=41},{"Second",11,id=43},{"Hills",0,true},{"Treasure",18,id=42}}
                GetNumQuestLeaderBoards=function() return 1 end
                GetQuestLogQuestText=function() return entries[position][1],"Objective" end
                GetQuestLogRewardMoney,GetNumQuestLogChoices,GetNumQuestLogRewards,GetQuestLogRewardSpell=nil,nil,nil,nil
                local items,dialogs="Key",0
                GetAbandonQuestItems=function() return items end
                StaticPopup_Show=function(which,name,list)
                    assert(which==(items and "ABANDON_QUEST_WITH_ITEMS" or "ABANDON_QUEST") and list==items)
                    dialogs,popup=dialogs+1,name
                end
                local function confirm(id)
                    assert(armed==position and entries[armed].id==id and popup==entries[armed][1])
                    table.remove(entries,armed)
                    position,armed,popup,items=2,nil,nil,nil
                    fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
                    flush()
                end
                position,armed,popup=2,nil,nil
                pfQuest.questlog={}
                pfQuest:UpdateQuestlog()
                s:Schedule(true,true) flush()
                assert(findRow(42) and findRow(43))
                click(findRow(41),"RightButton")
                click(menu.items[5]) fire(menu.cover,"OnHide")
                confirm(41)
                local second
                for _,row in ipairs(s.rows) do
                    local l=row.line
                    if l and l.q and l.q.name=="Second" and not l.goal then second=row end
                end
                click(assert(second))
                assert(d.quest and d.quest.index==2 and d.body=="Second")
                click(d.goals[1],"RightButton")
                assert(menu.cover:IsShown() and not menu.items[5].quest.id)
                assert(pfQuest:UpdateQuestlog())
                click(menu.items[5]) fire(menu.cover,"OnHide")
                assert(not armed and dialogs==1,"stale menu armed a quest before sidebar refresh")
                if s:GetScript("OnUpdate") then flush() end
                assert(s.byID[42] and s.byID[42].index==4 and s.byID[42].pinned,"cross-zone quest missing after delayed reindex")
                assert(d.quest and d.quest.id==43 and d.quest.index==2 and d.body=="Second","lost open detail after reindex")
                pfQuest:UpdateQuestlog()
                assert(not s:GetScript("OnUpdate"),"unchanged quest IDs scheduled a map rebuild")
                click(d.buttons.abandon)
                assert(armed==2 and popup=="Second" and dialogs==2)
                armed,popup=nil,nil -- 取消，再次点击同一任务
                flush()
                click(d.buttons.abandon)
                confirm(43)
                pfQuest:UpdateQuestlog()
                if s:GetScript("OnUpdate") then flush() end
                assert(not d.quest and findRow(42) and findRow(42).line.q.index==3)
                click(findRow(42),"RightButton")
                click(menu.items[5]) fire(menu.cover,"OnHide")
                assert(armed==3 and position==3 and popup=="Treasure" and dialogs==4)
                click(findRow(42),"RightButton")
                entries[3].id=99
                pfQuest:UpdateQuestlog()
                flush()
                assert(not menu.cover:IsShown() and not menu.choices,"stale menu survived quest replacement")
                fire(menu.cover,"OnHide")
                entries,pfQuest.questlog,position,GetNumQuestLeaderBoards=original,oldLog,oldPosition,oldCount
                s:Schedule(true,true) flush()
                log("PASS: sidebar consecutive abandon, cancel, item confirmation and delayed cross-zone IDs")
            end
            abandonSequence()
            for _,key in ipairs(keys) do _G[key]=saved[key] end
            log("PASS: map detail rewards and protection, menu actions, native confirmation, shared and recycled pfQuest pins")
        end
        do
            -- Two separated patches, one isolated point, and a custom pin in the same cluster.
            local pins=pfMap.pins
            local start=table.getn(pins)
            local function spawn(x,y)
                local p=CreateFrame("Button",nil,b)
                function p:GetParent() return b end
                p.tex=CreateFrame("Texture",nil,p)
                function p.tex:GetAlpha() return self.alpha or .7 end
                function p.tex:SetAlpha(v) self.alpha=v end
                p:SetScript("OnClick",noop)
                p.node={Treasure={questid=42,quest="Treasure",addon="PFQUEST",
                    QTYPE="UNIT_OBJECTIVE",x=x,y=y}}
                table.insert(pins,p)
                return p
            end
            pfMap.NodeClick=noop
            for i=1,8 do spawn(16+i*.3,26+i*.25) spawn(72+i*.25,87-i*.15) end
            local function lootClick() error("must not invoke click while drawing") end
            for i=start+2,start+16,2 do
                local wrapped=pins[i]
                wrapped.worldmap,wrapped.spawnid,wrapped.lootPanelOriginalClick=true,123,noop
                wrapped:SetScript("OnClick",lootClick)
            end
            local lone,custom=spawn(40,42),spawn(17,27)
            local outside,inside=0,0
            function lone:GetCenter() outside=outside+1 return 400,420 end
            custom.texture="special"
            local p=pins[start+1]
            function p:GetCenter() inside=inside+1 return 163,263 end
            local a=s.areas
            assert(a and checks.questAreas and db.questAreas)
            for i=1,6 do pfMap:UpdateNodes() end
            flush()
            local reg=assert(a.regions[42])
            assert(table.getn(reg.markers)==1 and reg.number==1 and table.getn(reg.sites)==3)
            a:Select(nil)
            assert(not reg.lit and a.tileCount==0 and lone.tex:GetAlpha()==0)
            click(checks.questPulse)
            fire(findRow(42),"OnEnter")
            assert(reg.lit and a.tileCount>0 and not layer:IsShown(),"area preview needs no pulse")
            fire(findRow(42),"OnLeave")
            assert(not reg.lit and a.tileCount==0)
            click(checks.questPulse)
            a:Select(42)
            assert(reg.lit and table.getn(reg.tiles)>0)
            assert(pins[start+2]:GetScript("OnClick")==lootClick and pins[start+2].tex:GetAlpha()==0)
            assert(lone.tex:GetAlpha()==.7 and custom.tex:GetAlpha()==.7 and p.tex:GetAlpha()==0)
            assert(p:IsShown() and p:GetScript("OnClick")==noop and findRow(42).badge.number==1)
            s:PinHover(p)
            assert(p.tex:GetAlpha()==.7 and reg.lit)
            s:PinHover(nil)
            assert(p.tex:GetAlpha()==0)
            local marker=reg.markers[1]
            do
                local m=marker.SetAlpha
                local ma
                function marker:SetAlpha(v) ma=v end
                a:Detail(84)
                assert(ma==.42 and not reg.lit and a.tileCount==0)
                a:Detail(nil)
                assert(ma==1 and reg.lit and a.tileCount>0)
                marker.SetAlpha=m
            end
            near(findRow(42).textLabel.point[4],findRow(52).textLabel.point[4])
            near(findRow(42,true).prefix.point[4],findRow(52).textLabel.point[4])
            local oldX,oldY=marker.cx,marker.cy
            local turn=spawn(oldX*100/b:GetWidth(),oldY*100/b:GetHeight())
            turn.node.Treasure.QTYPE="NPC_END"
            pfMap:UpdateNodes() flush()
            reg=a.regions[42]
            assert(reg.number==1 and reg.badge.number==1 and not reg.markers[2])
            assert(math.abs(marker.cx-oldX)>=23 or math.abs(marker.cy-oldY)>=27)
            assert(turn.tex:GetAlpha()==.7 and turn:GetScript("OnClick")==noop)
            table.remove(pins)
            pfMap:UpdateNodes() flush()
            reg=a.regions[42]
            near(marker.cx,oldX) near(marker.cy,oldY)
            log("PASS: align mixed journal rows and avoid visible turn-in pins")
            local match=assert(reg.byPin[p])
            local sibling=assert(reg.byPin[pins[start+2]])
            a:Focus(42,true,{p})
            assert(match~=sibling and marker.hovered and match.lit and not sibling.lit)
            assert(match.step==1 and not sibling.step and reg.tiles[1].mask)
            a:Focus(42,true,{lone})
            assert(lone.tex:GetAlpha()==.7 and not sibling.lit and not match.lit and a.tileCount==0,
                "isolated objective lit unrelated areas")
            a:Focus(42,true)
            assert(marker.lit and match.lit and sibling.lit)
            a:Focus(nil)
            fire(marker,"OnEnter")
            assert(marker.lit and match.lit and sibling.lit)
            assert(findRow(42).glow:IsShown() and marker.hovered and findRow(42).badge.hovered)
            assert(s.tip:IsShown() and s.areaTip==marker and s.tip.point[2]==marker)
            fire(marker,"OnMouseDown")
            assert(marker.down)
            fire(marker,"OnLeave")
            assert(not marker.down and not s.tip:IsShown() and not s.areaTip)
            local wasWatched=watched==3
            shift=true click(marker) shift=false
            assert(not s.detail.quest and (watched==3)~=wasWatched)
            shift=true click(marker) shift=false
            flush()
            reg=a.regions[42]
            click(marker)
            assert(s.detail.quest.id==42 and s.detail.number==1 and reg.lit and marker.chosen)
            click(s.detail.back)
            assert(marker.chosen and not marker.hovered and findRow(42).badge.chosen)
            s:PinHover(pins[start+2])
            assert(marker.hovered and reg.byPin[pins[start+2]].lit and not reg.byPin[p].lit and marker.chosen)
            s:PinHover(nil)
            assert(reg.byPin[p].lit and marker.lit and not marker.hovered)
            log("PASS: objective-specific area focus, sibling restoration and persistent selection")
            outside,inside=0,0
            fire(findRow(42),"OnEnter")
            assert(marker.hovered and marker.chosen)
            assert(outside==1 and inside==0,"lost isolated target or redrew merged point")
            log("PASS: mixed area badges and isolated quest targets")
            fire(findRow(42),"OnLeave")
            assert(marker.chosen and not marker.hovered and reg.lit)
            click(marker,"RightButton")
            assert(s.context.cover:IsShown() and s.context.choices[1].id==42)
            click(s.context.cover)
            fire(s.context.cover,"OnHide")
            local frames=table.getn(created)
            for i=1,8 do pfMap:UpdateNodes() flush() end
            assert(table.getn(created)==frames,"repeated area rebuild allocated frames")
            local texture=p.tex
            p.tex=custom.tex
            pfMap:UpdateNodes()
            assert(texture:GetAlpha()==.7 and custom.tex:GetAlpha()==.7,"restored wrong recycled texture")
            p.tex=texture
            flush()
            assert(checks.questSpawnPoints and not db.questSpawnPoints)
            click(checks.questSpawnPoints) flush()
            assert(a.regions[42] and p.tex:GetAlpha()==.7 and pins[start+2].tex:GetAlpha()==.7)
            click(checks.questSpawnPoints) flush()
            assert(p.tex:GetAlpha()==0 and pins[start+2]:GetScript("OnClick")==lootClick)
            click(checks.questAreas)
            assert(checks.questSpawnPoints.disabled)
            assert(not a.regions[42] and p.tex:GetAlpha()==.7 and not marker:IsShown())
            flush()
            assert(not findRow(42).badge:IsShown())
            click(checks.questAreas) flush()
            click(s.toggle)
            local before=reads
            pfMap:UpdateNodes()
            assert(p.tex:GetAlpha()==.7 and not s:GetScript("OnUpdate"))
            fire(a,"OnUpdate")
            assert(reads==before and a.regions[42] and p.tex:GetAlpha()==0)
            click(s.toggle)
            p.texture="recycled"
            pfMap:UpdateNodes() flush()
            assert(p.tex:GetAlpha()==.7)
            -- Hillsbrad (267), pfQuest 7.0.1 + Turtle 7.0.2. With 555 and 562
            -- drawn first, only the eastern cluster of 564 used to fit.
            do
                local coords={
                    [555]={
                        {55.9,53.9},{55.9,57.1},{56.4,50.6},{56.8,47.2},{59.2,45.1},{61.7,42.8},
                        {63.9,39.7},{66.1,38.3},{67.8,32},{67.8,35.3},{68,23},{68.1,19.2},
                        {68.1,28.9},{68.3,16.9},{68.4,25.7},{69.1,13.6},{72.3,8.4},{72.5,8},
                        {73.3,6.3},{74.5,5.3},{75.7,4.5},{76.4,3.7},{77.8,3.2},
                    },
                    [562]={
                        {51.7,66.1},{52.7,65.5},{53.2,64.2},{53.7,63.5},{53.7,66.8},{54.4,62},
                        {54.5,64.4},{54.7,68.4},{55.2,61.4},{55.3,63.8},{55.9,66.6},{55.9,72.3},
                        {56,69.9},{56.3,65},{56.5,66.2},{56.9,71.1},{56.9,73.8},{57,77.3},
                        {57.2,68.3},{57.7,66.3},{57.8,69.1},{57.8,75.9},{57.9,65},{58.2,70},
                        {58.3,72.6},{58.4,68.6},{58.6,66.5},{58.7,66},{58.7,74},{58.9,70.2},
                        {58.9,77.6},{59,71.5},{59.8,72},{60.1,73.3},{60.6,74.7},{61.7,81.8},
                    },
                    [564]={
                        {34.6,10},{34.8,13.7},{34.8,22.6},{34.9,24.2},{35,15.9},{35.6,17.5},
                        {35.6,25.7},{35.9,22.6},{36.1,11.6},{36.6,19.4},{37,20.9},{37.3,18},
                        {37.7,18.5},{38.3,21.8},{38.8,24.6},{38.9,21},{39.7,22.1},{40.3,22.6},
                        {41.2,24},{41.3,27.3},{41.7,26},{42.3,28.9},{43.3,25.5},{43.5,29.2},
                        {43.7,22.5},{44.2,28.8},{46.3,17.2},{47.1,19.1},{47.5,15.5},{48.8,16.4},
                        {51.6,21.1},{51.8,14.2},{73.7,0.8},{81.6,1.9},{81.7,5.2},
                    },
                }
                local targets={}
                assert(a:Begin())
                for _,id in ipairs({555,562,564}) do
                    pfQuest.questlog[id]={title="Hillsbrad"..id,qlogid=id}
                    for _,xy in ipairs(coords[id]) do
                        local p=spawn(xy[1],xy[2])
                        p.node.Treasure.questid=id
                        if id==564 then table.insert(targets,p) end
                        a:Add(p)
                    end
                end
                a:Finish()
                a:Select(564)
                a:Focus(555,true)
                local n=0
                for _,id in ipairs({555,562,564}) do
                    n=n+table.getn(assert(a.regions[id]).tiles)
                    pfQuest.questlog[id]=nil
                end
                local q=a.regions[564]
                assert(q.number==3 and table.getn(q.markers)==1 and q.lit)
                assert(n<=512 and n==a.tileCount and table.getn(q.tiles)>0)
                local west,east,isolated=0,0,0
                for _,pin in ipairs(targets) do
                    local site=assert(q.byPin[pin])
                    local x=pin.node.Treasure.x
                    if x<46 then west=west+1 assert(site.rep[1]<46)
                    elseif x<70 then east=east+1 assert(site.rep[1]>=46 and site.rep[1]<70)
                    else isolated=isolated+1 assert(not site.dense and site.rep[1]>70) end
                    if site.step or not site.hint or pin~=site.rep.pin then assert(pin.tex:GetAlpha()==0)
                    else assert(pin.tex:GetAlpha()==.7) end
                end
                assert(west==26 and east==6 and isolated==3)
                a:Select(nil)
                a:Clear()
                for _,pin in ipairs(targets) do assert(pin.tex:GetAlpha()==.7) end
                log("PASS: Hillsbrad shield 3, both patches, isolated pins and restore",n)
            end
            -- All four anchors clamp to the same bottom corner before collision resolution.
            assert(a:Begin())
            for id=101,104 do
                pfQuest.questlog[id]={title="Corner",qlogid=id}
                for i=1,4 do
                    local point=spawn(99+i*.2,99+i*.2)
                    point.node.Treasure.questid=id
                    a:Add(point)
                end
            end
            a:Finish()
            for id=101,104 do
                local r=assert(a.regions[id])
                local badge=r.markers[1]
                assert(r.number==id-100 and badge.cx<=b:GetWidth()-16 and badge.cy<=b:GetHeight()-16)
                for j=101,id-1 do
                    local other=a.regions[j].markers[1]
                    assert(math.abs(badge.cx-other.cx)>=25 or math.abs(badge.cy-other.cy)>=28)
                end
                pfQuest.questlog[id]=nil
            end
            a:Focus(nil)
            a:Select(101)
            local one,two=a.regions[101],a.regions[102]
            fire(two.markers[1],"OnEnter")
            assert(one.lit and one.markers[1].chosen and two.lit and two.markers[1].hovered)
            fire(two.markers[1],"OnLeave")
            assert(one.lit and not two.lit)
            a:Select(nil)
            assert(not one.lit)
            for i=table.getn(pins),start+1,-1 do table.remove(pins) end
            pfMap.NodeClick=nil
            pfMap:UpdateNodes() flush()
            assert(not a.regions[42] and pins[start+1]==nil)
            log("PASS: map areas, shared journal badges, pin restoration, pooling and folded updates")
        end
        do
            local before,api,pattern=table.getn(pfMap.pins),pfUI,QUEST_OBJECTS_FOUND
            pfUI={api={SanitizePattern=function() return "(.*) (%d+)/(%d+)" end}}
            QUEST_OBJECTS_FOUND="%s %d/%d"
            for i=1,35 do
                local p=CreateFrame("Button",nil,b)
                function p:GetParent() return b end
                p.node={{questid=42,item=i==35 and {"Other","Collect"} or "Other"}}
                table.insert(pfMap.pins,p)
            end
            pfMap:UpdateNodes() flush()
            local points=s.byID[42].pinned
            assert(table.getn(points)==32 and table.getn(points.item.Other)==32)
            local last=pfMap.pins[before+35]
            assert(points.item.Collect[1]==last)
            local hits=0
            function last:IsShown() hits=hits+1 return true end
            local row=findRow(42,true)
            fire(row,"OnEnter")
            assert(hits>0,"goal beyond the first 32 pins was not highlighted")
            fire(row,"OnLeave")
            for i=before+35,before+1,-1 do table.remove(pfMap.pins) end
            pfUI,QUEST_OBJECTS_FOUND=api,pattern
            pfMap:UpdateNodes() flush()
            log("PASS: map goal index reaches later item objectives")
        end
        do
            local zoom,showButton=SetMapZoom,pfQuest.buttonShow
            local jumps=0
            SetMapZoom=function(c,z) continent,zone=c,z jumps=jumps+1 update() end
            pfQuest.buttonShow={Click=function() SetMapZoom(1,2) pfMap:UpdateNodes() end}
            pin:Hide() pfMap:UpdateNodes() flush()
            local before=reads
            s.search:SetText("coLLeCt") fire(s.search,"OnTextChanged")
            assert(findRow(42) and not findRow(84) and reads==before)
            click(findRow(42))
            local d=s.detail
            assert(d.quest.id==42 and not d.quest.pinned and not d.buttons.locate.dfDisabled)
            click(d.buttons.locate) flush()
            assert(zone==2 and jumps==1 and d.quest.id==42 and s.trip and not d.quest.pinned)
            assert(d.back.label.text==DFUI.L("‹  返回原图"))
            pin:Show() pfMap:UpdateNodes() flush()
            assert(d.quest.id==42 and d.quest.pinned and s.heading.text=="Hills")
            click(d.back) flush()
            assert(jumps==2 and zone==1 and not s.trip and not d.quest and d.back.label.text==DFUI.L("‹  返回列表"))
            assert(s.search:GetText()=="coLLeCt" and findRow(42))
            pin:Hide() pfMap:UpdateNodes() flush()
            click(findRow(42))
            click(d.buttons.locate) flush()
            assert(s.trip)
            zone=1 update() flush()
            assert(not s.trip and not d.quest and jumps==3,"manual navigation must not jump back")
            SetMapZoom,pfQuest.buttonShow=zoom,showButton
            pin:Show()
            s.search:SetText("") fire(s.search,"OnTextChanged")
            pfMap:UpdateNodes() flush()
            log("PASS: map detail round trip, delayed nodes, manual switch and objective search")
        end
        do
            local oldDB,zoom,oldGoal,oldPulse=pfDB,SetMapZoom,GetQuestLogLeaderBoard,db.questPulse
            pfDB={quests={data={[42]={obj={I={11}}}}},items={data={[11]={O={[9]=100}}},loc={[11]="Collect"}},
                objects={data={[9]={coords={{35.9,43.3,10}}}}},zones={loc={[10]="Valley"}}}
            local done=entries[3][4]
            entries[3][4]=1
            GetQuestLogLeaderBoard=function(i,index)
                if index==3 then return "Collect 7/7","item",1 end
                return oldGoal(i,index)
            end
            SetMapZoom=function() error("goal already on current map") end
            db.questPulse=false
            s:Schedule(true,true) flush()
            local completed=assert(findRow(42,true))
            assert(completed.line.q.ready and completed.line.goal.done)
            assert(completed.doneMark:IsShown() and completed.prefix.text=="")
            click(completed) flush()
            assert(s.detail.quest.id==42 and s.goalRegion and s.detail.number==s.goalRegion.number)
            assert(s.detail.goals[1].doneMark:IsShown() and s.detail.goals[1].located:IsShown())
            do
                local g=s.detail.goals[1]
                assert(not g.bullet:IsShown() and g.count.text=="7/7")
                near(g.doneMark.point[4]+16+2+DFUI.MeasureWidth(g.count.text,g.count),g:GetWidth())
                near(g.doneMark.point[5]-8,g.located.point[5])
            end
            assert(not s.detail.noPins or not s.detail.noPins:IsShown())
            assert(string.find(host.mapFooter.goalText,"35.9, 43.3",1,true))
            click(s.detail.goals[1]) flush()
            assert(s.goalRegion and s.goalRegion.id==42 and not DFUI_MapQuestFocus:IsShown())
            click(s.detail.back)
            assert(findRow(42).badge.number==s.goalRegion.number)
            assert(findRow(42,true).located and findRow(42,true).glow:IsShown())
            DFUI.Tweaks:ClearGoalLocation() flush()
            assert(not s.goalRegion and not host.mapFooter.goalText)
            assert(not findRow(42,true).located and not findRow(42,true).glow:IsShown())
            local oldNum=GetNumQuestLeaderBoards
            pfDB.quests.data[42].obj={U={62135,62136}}
            pfDB.units={loc={[62135]="Amberfin Murloc",[62136]="Amberfin Lakestalker"},
                data={[62135]={coords={{70.6,84.2,10},{29.3,57.6,10}}},[62136]={coords={{69.8,83.4,10}}}}}
            GetNumQuestLeaderBoards=function(index)
                if index==3 then return 2 end
                return oldNum(index)
            end
            GetQuestLogLeaderBoard=function(i,index)
                if index~=3 then return oldGoal(i,index) end
                if i==1 then return "Amberfin Lakestalker slain: 4/4","monster",1 end
                return "Amberfin Murloc slain: 6/6","monster",1
            end
            s:Schedule(true,true) flush()
            local savedWaypoint,savedPins=DFUI_CharacterDB.mapWaypoint,pfMap.pins
            click(assert(findRow(42,true))) flush()
            assert(string.find(host.mapFooter.goalText,"69.8, 83.4",1,true))
            local first,second=s.detail.goals[1],s.detail.goals[2]
            assert(first.located:IsShown() and not second.located:IsShown())
            assert(not first.bullet:IsShown() and second.bullet:IsShown())
            click(s.detail.goals[2]) flush()
            assert(string.find(host.mapFooter.goalText,"Amberfin Murloc",1,true))
            assert(not string.find(host.mapFooter.goalText,"69.8",1,true))
            assert(not first.located:IsShown() and second.located:IsShown())
            assert(first.bullet:IsShown() and not second.bullet:IsShown())
            log("PASS: parchment goal icons, progress alignment and completion while locating")
            pfMap:UpdateNodes() flush()
            assert(not first.located:IsShown() and second.located:IsShown())
            assert(savedWaypoint==DFUI_CharacterDB.mapWaypoint and savedPins==pfMap.pins)
            click(s.detail.back)
            local marked=0
            for _,row in ipairs(s.rows) do
                if row.line and row.line.goal and row.line.q.id==42 then
                    if row.located then
                        assert(row.line.goal.slot==2 and row.wash:IsShown() and row.glow:IsShown())
                        marked=marked+1
                    else assert(not row.wash:IsShown() and not row.glow:IsShown()) end
                end
            end
            assert(marked==1,"only the located monster should stay highlighted")
            DFUI.Tweaks:ClearGoalLocation() flush()
            -- 来源跨区、没有原始图钉。详情可返回原图，且不会夺取放置个人标点的操作。
            pin:Hide() pfMap:UpdateNodes() flush()
            pfDB.zones.loc[11]="Hills"
            pfDB.units.data[62136].coords={{69.8,83.4,11}}
            SetMapZoom=function(c,z) continent,zone=c,z update() end
            db.questPulse=true
            local mouseUp=b:GetScript("OnMouseUp")
            local pinClick=pin:GetScript("OnClick")
            click(findRow(42,true)) flush()
            assert(zone==2 and s.trip and s.detail.quest.id==42 and not s.detail.quest.pinned)
            assert(s.groups[3][1] and s.groups[3][1].id==42,"source map lost the completed quest")
            assert(s.detail.goals[1].located:IsShown() and not s.detail.noPins:IsShown())
            assert(s.detail.back.label.text==DFUI.L("‹  返回原图"))
            click(DFUI_MapPinButton)
            assert(host.mapFooter.placing and host.mapFooter.status:IsShown())
            mapClick("RightButton")
            assert(not host.mapFooter.placing and s.detail.goals[1].located:IsShown())
            click(s.detail.back) flush()
            assert(zone==1 and s.list:IsShown() and not s.trip and not s.goalRegion)
            assert(not host.mapFooter.goalText and not findRow(42,true).located)
            assert(b:GetScript("OnMouseUp")==mouseUp and pin:GetScript("OnClick")==pinClick)
            assert(DFUI_CharacterDB.mapWaypoint==savedWaypoint and pfMap.pins==savedPins)
            pin:Show() pfMap:UpdateNodes() flush()
            log("PASS: cross-zone objective, return map, pin handlers and waypoint placement")
            GetNumQuestLeaderBoards=oldNum
            log("PASS: two completed monster goals in the map list and detail")
            entries[3][4]=done
            pfDB,SetMapZoom,GetQuestLogLeaderBoard,db.questPulse=oldDB,zoom,oldGoal,oldPulse
            s:Schedule(true,true) flush()
            log("PASS: completed sidebar goal and badge, direct click with animation off")
        end
        do
            local oldFrame,oldUpdate,oldDetails=QuestLogFrame,QuestLog_Update,QuestLog_UpdateQuestDetails
            local oldSelect=SelectQuestLogEntry
            local updates,details,selections,reveals=0,0,0,0
            local journal={index=4,name="Protected",id=52}
            QuestLogFrame=CreateFrame("Frame")
            QuestLogFrame.dfJournal=journal
            function journal:Reveal(index) assert(index==3) reveals=reveals+1 end
            SelectQuestLogEntry=function(i) selections=selections+1 oldSelect(i) end
            QuestLog_Update=function()
                updates=updates+1
                journal.index,journal.name,journal.id=position,entries[position][1],42
            end
            QuestLog_UpdateQuestDetails=function(keep) assert(not keep) details=details+1 end
            position=4
            click(findRow(42))
            click(s.detail.back)
            click(findRow(42))
            assert(position==3 and selections==1 and updates==1 and details==1 and reveals==2,
                "same selection replayed native callbacks")
            click(s.detail.back)
            QuestLogFrame,QuestLog_Update,QuestLog_UpdateQuestDetails=oldFrame,oldUpdate,oldDetails
            SelectQuestLogEntry=oldSelect
            click(findRow(84))
            assert(s.detail.quest.id==84 and position==3)
            -- An explicit log click must override the offer even if the selected index did not change.
            local visibleGroups=s.groups
            QuestLogTitleButton_OnClick("LeftButton")
            assert(not s:GetScript("OnUpdate"),"selection queued an unnecessary refresh")
            assert(not s.detail.quest and host.mapFooter.summary.id==42)
            assert(s.groups==visibleGroups and findRow(42).chosen,"selection rebuilt the sidebar")
            local frames=table.getn(created)
            local getGoal=GetQuestLogLeaderBoard
            GetQuestLogLeaderBoard=function() error("selection re-read cached goals") end
            for cycle=1,50 do
                position=4
                QuestLogTitleButton_OnClick("LeftButton")
                assert(findRow(52).chosen and not s.detail.quest and host.mapFooter.summary.id==52)
                click(findRow(42))
                assert(position==3 and s.detail.quest.id==42 and host.mapFooter.summary.id==42)
                assert(not s:GetScript("OnUpdate") and visibleGroups==s.groups)
            end
            GetQuestLogLeaderBoard=getGoal
            assert(table.getn(created)==frames,"repeated selection allocated frames")
            click(s.detail.back)
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
            QuestLogTitleButton_OnClick("LeftButton")
            assert(s:GetScript("OnUpdate"),"selection swallowed pending progress")
            flush()
            assert(s.groups~=visibleGroups and findRow(42).chosen and host.mapFooter.summary.id==42)
            log("PASS: one native selection, one goal read per update, cached watch actions and offer override")
        end
        local n=reads
        s.search:SetText("18") fire(s.search,"OnTextChanged")
        assert(findRow(42) and not findRow(84) and reads==n)
        click(findRow(42,true))
        assert(s.detail.quest.id==42)
        -- Opening a quest revalidates its live log index. Filtering and returning use the cached list.
        n=reads
        click(s.detail.back)
        assert(s.search:GetText()=="18" and not findRow(84))
        s.search:SetText("") fire(s.search,"OnTextChanged")
        click(s.rows[7])
        assert(not findRow(84) and reads==n)
        s.search:SetText("New") fire(s.search,"OnTextChanged")
        assert(findRow(84) and not findRow(42))
        s.search:SetText("") fire(s.search,"OnTextChanged")
        assert(not findRow(84) and findRow(42) and reads==n)
        click(s.rows[7])
        local summary=host.mapFooter.summary
        local hide=summary.Hide
        function summary:Hide()
            local visible=self:IsShown()
            hide(self)
            if visible then fire(self,"OnHide") end
        end
        fire(findRow(84),"OnEnter")
        assert(not summary:IsShown() and DFUI_MapQuestFocus:IsShown() and host.mapFooter.task.text=="New")
        fire(findRow(84),"OnLeave")
        assert(summary:IsShown() and not DFUI_MapQuestFocus:IsShown())
        click(findRow(84))
        assert(position==3 and DFUI_MapQuestFocus:IsShown())
        assert(summary.id==84 and not summary.index and summary.progress==DFUI.L("可接任务"))
        summary:Refresh()
        assert(summary.id==84 and position==3,"preview leaked the selected log quest")
        for i=1,100 do update() end
        assert(reads==n and not s:GetScript("OnUpdate"))
        unrelated.IsShown=function() error("active journal scanned pins before deferred refresh") end
        for i=1,3 do pfMap:UpdateNodes() end
        unrelated.IsShown=shown
        flush()
        assert(s.detail.quest.id==84 and not s.detail.buttons.watch:IsShown() and position==3)
        click(s.detail.back)
        local picked=findRow(84)
        assert(reads==n+1 and not picked.chosen and findRow(42).chosen and not DFUI_MapQuestFocus:IsShown())
        assert(summary.id==42 and summary.index==3 and summary.progress=="2/7")
        do
            local prev=pfDB
            pfDB={quests={data={[84]={start={U={61065}},["end"]={U={61065}}}}},units={loc={[61065]="Archmage"}}}
            pin.node.offer.x,pin.node.offer.y,pin.node.offer.qmin=18.8,78.3,10
            pfMap:UpdateNodes() flush()
            click(picked)
            assert(s.detail.location=="18.8, 78.3" and s.detail.dock:IsShown())
            assert(string.find(s.detail.fields[2].text,format(DFUI.L("需要等级 %d"),10),1,true))
            assert(summary.id==84 and not s.detail.buttons.abandon:IsShown() and position==3)
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE") flush()
            assert(summary.id==84 and s.detail.quest.id==84 and not summary.index)
            pin.node.offer.x,pin.node.offer.y,pin.node.offer.qmin=nil,nil,nil
            pfDB=prev
            pfMap:UpdateNodes() flush()
            assert(not s.detail.dock:IsShown() and not s.detail.location)
            click(s.detail.back)
            assert(summary.id==42 and position==3)
            log("PASS: Dragonflight offer footer follows ID through events and restores native selection")
        end
        assert(not picked.glow:IsShown(),"return must not fake mouse hover")
        fire(picked,"OnEnter")
        assert(findRow(42).selection:IsShown() and picked.glow:IsShown() and position==3)
        fire(picked,"OnLeave")
        assert(findRow(42).selection:IsShown() and not picked.glow:IsShown())
        for i=1,38 do pin.node[i]={questid=100+i,quest="New "..i,qlvl=15,QTYPE="NPC_START"} end
        pfMap:UpdateNodes() flush()
        do
            s:OpenMenu(pin,s.groups[1])
            local menu=s.context
            assert(menu.first==1 and menu.prev.dfDisabled and menu.page.text=="1/5")
            click(menu.next) fire(menu,"OnMouseWheel",-1)
            assert(menu.first==17 and menu.items[1].quest==s.groups[1][17])
            click(menu.prev)
            assert(menu.first==9 and menu.items[1].quest==s.groups[1][9])
            menu:Page(33)
            assert(menu.next.dfDisabled and not menu.items[8]:IsShown() and not menu.items[8].quest)
            click(menu.cover) fire(menu.cover,"OnHide")
            assert(not menu.choices and not menu.items[1].quest and not menu.goal,"closed menu retained quest choices")
        end
        do
            local before=reads
            fire(s.list,"OnMouseWheel",-100)
            assert(not findRow(42))
            position=3
            QuestLogTitleButton_OnClick("LeftButton")
            assert(findRow(42).chosen and findRow(42,true) and reads==before+1 and not s:GetScript("OnUpdate"))
            fire(s.list,"OnMouseWheel",-100)
            s:Schedule(false) flush()
            assert(not findRow(42),"passive refresh scrolled away from the user")
            s:Schedule(true)
            QuestLogTitleButton_OnClick("LeftButton")
            flush()
            assert(findRow(42).chosen and findRow(42,true))
            fire(s.list,"OnMouseWheel",-100)
            s:FollowSelection(s.byID[42],true) flush()
            assert(not findRow(42),"modified clicks scrolled the list")
            fire(s.list,"OnMouseWheel",100)
            log("PASS: offscreen journal selection, deferred reindex and passive updates")
        end
        local size=table.getn(s.rows)
        local first=s.rows[1].line
        assert(s.list.scrollbar:IsShown())
        do
            local sb=s.list.scrollbar
            local function checkPage()
                local top=0
                for _,row in ipairs(s.rows) do
                    if row.line then
                        near(row.rowTop,top)
                        local h=row:GetHeight()
                        if row.line.group then near(h,31) else assert(h>=23 and h<=25) end
                        top=top+h
                    end
                end
                assert(top<=s.height-17 and s.height-17-top<1,"journal page gap")
            end
            checkPage()
            local oldCursor,y=GetCursorPosition,900
            function sb.track:GetTop() return 640 end
            function sb.track:GetBottom() return 40 end
            GetCursorPosition=function() return 200,y end
            fire(sb,"OnMouseWheel",-1)
            fire(sb,"OnMouseWheel",1)
            fire(sb.thumb,"OnMouseDown","LeftButton")
            y=0
            fire(sb.thumb,"OnUpdate",.05)
            assert(sb.lastOffset==sb.lastMaxOffset and sb.lastOffset>0)
            checkPage()
            near(-sb.thumb.point[5]+sb.thumb:GetHeight(),600)
            fire(sb.thumb,"OnMouseUp","LeftButton")
            assert(not sb.thumb:GetScript("OnUpdate"))
            GetCursorPosition=oldCursor
            fire(sb,"OnMouseWheel",100)
            assert(sb.lastOffset==0 and s.rows[1].line==first)
            log("PASS: journal scrollbar fit, scaled drag to bottom and wheel routing")
        end
        fire(s.list.scrollbar,"OnMouseWheel",-1)
        assert(s.rows[1].line~=first)
        fire(s,"OnMouseWheel",1)
        assert(s.rows[1].line==first)
        fire(s.list,"OnMouseWheel",-1)
        assert(size==table.getn(s.rows) and s.rows[1].line~=first)
        local firstID=s.rows[1].line.q.id
        s.search:SetText("Treasure") fire(s.search,"OnTextChanged")
        assert(not s.list.scrollbar:IsShown(),"filtered quest list kept a full-height thumb")
        s.search:SetText("") fire(s.search,"OnTextChanged")
        assert(s.list.scrollbar:IsShown())
        assert(s.rows[1].line.q.id==firstID)
        fire(s.rows[1],"OnEnter")
        assert(s.tip:IsShown())
        click(s.toggle)
        assert(not s.tip:IsShown() and not DFUI_MapQuestFocus:IsShown())
        assert(not s.groups and not s.byID and not s.targets and not s.lookup and not s.rows[1].line,"fold retained sidebar data")
        assert(not s:IsShown() and not db.questSidebar and s.toggle.point[2]==host.locatePlayer)
        assert(WorldMapPositioningGuide.point[4]==0 and WorldMapFrame:GetWidth()==1044)
        assert(WorldMapFrame:GetScale()==1 and db.windowScale==1)
        fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
        pfMap:UpdateNodes()
        assert(not s:GetScript("OnUpdate"))
        click(s.toggle)
        assert(s:IsShown() and db.questSidebar)
        do
            -- Isolate the tables reachable through pooled frames from locals held by earlier scenarios.
            local weak=setmetatable({},{__mode="v"})
            -- In this fixture both children inherit the same zoom. Check the first
            -- reopen as well as the steady state so a one-off size change is visible.
            local foldedHeight,foldedCount=s.height,table.getn(created)
            fire(WorldMapFrame,"OnHide")
            fire(WorldMapFrame,"OnShow")
            flush()
            near(s.height,foldedHeight)
            assert(table.getn(created)==foldedCount,"first reopen grew the map frame pool")
            local count=table.getn(created)
            local initialHeight=s.height
            local priorEscape=ToggleGameMenu
            for cycle=1,30 do
                weak[1],weak[2],weak[3],weak[4]=s.groups,s.byID,s.targets,s.byID[42]
                weak[5],weak[6]=s.byID[42].goals[1],s.byID[42].pinned
                s:OpenMenu(pin,s.groups[1])
                weak[7],weak[8]=s.rows[1].line,s.context.choices
                s:Schedule(true,true)
                fire(WorldMapFrame,"OnHide")
                -- The fixture's Hide only changes visibility. Deliver the child event
                -- that restores the previous Escape handler before checking reachability.
                assert(not s.context.cover:IsShown())
                fire(s.context.cover,"OnHide")
                assert(ToggleGameMenu==priorEscape,"closed menu retained its Escape handler")
                assert(not s:GetScript("OnUpdate") and not s.summaryPending and not s.context.choices)
                assert(not s.groups and not s.byID and not s.targets and not s.rows[1].line)
                collectgarbage(0)
                assert(not next(weak),"hidden sidebar kept data reachable: "..tostring(next(weak)))
                fire(WorldMapFrame,"OnShow")
                flush()
                assert(s.byID[42] and s.rows[1].line.q.id==firstID,"reopen lost list position")
                near(s.height,initialHeight)
                assert(table.getn(created)==count,"opening the map grew the frame pool")
            end
            log("PASS: 30 map cycles, released quest, goal and pin references; stable frame count")
        end
        WorldMapFrameMaximizeButton:Show()
        b.GetEffectiveScale=function() return .28*WorldMapFrame:GetScale() end
        fire(WorldMapFrame,"OnShow")
        assert(s:GetWidth()==284 and WorldMapFrame:GetWidth()==1034 and s.height==446)
        assert(s.search:GetWidth()==156 and s.search.center:GetWidth()==140 and host.locatePlayer:GetWidth()==76)
        flush()
        s.search:SetText("Treasure") fire(s.search,"OnTextChanged")
        click(findRow(42))
        local compactDetail=s.detail
        assert(compactDetail.back:GetWidth()+5+compactDetail.buttons.locate:GetWidth()<=s.search:GetWidth())
        do
            local btn=compactDetail.buttons
            near(btn.abandon.point[4],5)
            near(btn.watch.point[4]+btn.watch:GetWidth(),s:GetWidth()-5)
            near(btn.share.point[4]-btn.abandon.point[4]-btn.abandon:GetWidth(),2)
            near(btn.watch.point[4]-btn.share.point[4]-btn.share:GetWidth(),2)
            assert(btn.watch:GetHeight()==22 and btn.share:GetHeight()==22 and btn.abandon:GetHeight()==22)
        end
        assert(compactDetail.goals[1].count.text=="2/7")
        click(compactDetail.back)
        s.search:SetText("") fire(s.search,"OnTextChanged")
        assert(host.locatePin.point[4]==-132 and skin:GetWidth()==115)
        near(btn:GetWidth()*.7,115)
        near(skin:GetEffectiveScale(),host:GetEffectiveScale())
        do
            local oldLeft,oldW,oldH=UIParent.GetLeft,UIParent.GetWidth,UIParent.GetHeight
            local clamped
            function WorldMapFrame:SetClampedToScreen(v) clamped=v end
            function UIParent:GetLeft() return 0 end
            function UIParent:GetWidth() return 1494 end
            function UIParent:GetHeight() return 768 end
            b:SetWidth(1002) b:SetHeight(668)
            WorldMapFrame:SetScale(1.47)
            fire(WorldMapFrame,"OnShow")
            local scale=WorldMapFrame:GetScale()
            assert(clamped and scale<1.47)
            assert((1035.4+8)*scale<=1494.01 and (564.6+8)*scale<=768.01)
            assert(db.windowScale==1)
            -- The compact map restores its requested zoom when the extra width goes away.
            function UIParent:GetWidth() return 1200 end
            function UIParent:GetHeight() return 900 end
            fire(WorldMapFrame,"OnShow")
            assert(WorldMapFrame:GetScale()<1.2)
            click(s.toggle)
            near(WorldMapFrame:GetScale(),1.47)
            assert(clamped and db.windowScale==1)
            click(s.toggle)
            assert(WorldMapFrame:GetScale()<1.2)
            -- Native zone order. Leave room for the title but not its first goal.
            local groups={{},{},{}}
            for i=1,5 do table.insert(groups[1],{id=500+i,name="Offer",level=54}) end
            for i,n in ipairs({1,0,3,1,0,2}) do
                local q={id=600+i,name="Title",level=55,goals={}}
                for j=1,n do table.insert(q.goals,{text="Collect: 7/12"}) end
                table.insert(groups[2],q)
            end
            local originalHeight=s.height
            s.height=17+31+11*23
            s:Populate(groups,true)
            assert(findRow(605) and not findRow(606))
            local zh=GetLocale()=="zhCN" or GetLocale()=="zhTW"
            near(findRow(601,true).textLabel.font[2],11)
            assert(findRow(601,true).count.text=="7/12" and findRow(601,true).textLabel.text=="Collect")
            fire(s.list,"OnMouseWheel",-1)
            assert(findRow(606) and findRow(606,true))
            fire(s.list,"OnMouseWheel",1)
            assert(findRow(605) and not findRow(606))
            s.height=originalHeight
            UIParent.GetLeft,UIParent.GetWidth,UIParent.GetHeight=oldLeft,oldW,oldH
        end
        pfQuestMapDropdownButton,pfQuestMapDropdownText=nil,nil
        WorldMapFrameMaximizeButton:Hide()
        b:SetWidth(1002) b:SetHeight(668)
        WorldMapPositioningGuide:SetHeight(768)
        b.GetEffectiveScale=function() return host:GetEffectiveScale() end
        local oldX,oldY=db.windowX,db.windowY
        db.windowX,db.windowY,db.windowScale=900,-900,1.6
        for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
            local sw,sh=size[1],size[2]
            function DFUI:GetScreenSizeFor(f) return sw/f:GetScale(),sh/f:GetScale() end
            fire(WorldMapFrame,"OnShow")
            local scale=WorldMapFrame:GetScale()
            local xy=WorldMapFrame.point
            assert(WorldMapFrame:GetWidth()==1405 and WorldMapFrame:GetHeight()==765)
            assert(WorldMapPositioningGuide.point[4]==1-359/2 and WorldMapPositioningGuide.point[5]==.5)
            -- 允许窗口越界，但标题中心、拖动区及标题高度仍在屏幕内。
            near(xy[4],math.min(900,sw/scale/2-110))
            near(xy[5],math.max(-900,50-(sh/scale+765)/2))
            assert((xy[5]+765/2-22)*scale>=-sh/2 and (xy[5]+765/2)*scale<=sh/2+.01)
            click(s.toggle)
            scale=WorldMapFrame:GetScale()
            xy=WorldMapFrame.point
            assert(WorldMapFrame:GetWidth()==1046 and not s:IsShown())
            -- 允许窗口越界，但标题中心、拖动区及标题高度仍在屏幕内。
            near(xy[4],math.min(900,sw/scale/2-110))
            near(xy[5],math.max(-900,50-(sh/scale+765)/2))
            assert((xy[5]+765/2-22)*scale>=-sh/2 and (xy[5]+765/2)*scale<=sh/2+.01)
            click(s.toggle)
            assert(WorldMapFrame:GetWidth()==1405 and s:IsShown())
            WorldMapFrameMaximizeButton:Show()
            b.GetEffectiveScale=function() return host:GetEffectiveScale()*.7 end
            fire(WorldMapFrame,"OnShow") flush()
            for _,extra in ipairs({290,0}) do
                local w,h=WorldMapFrame:GetWidth(),WorldMapFrame:GetHeight()
                near(w,1002*.7+44+extra) near(h,668*.7+97)
                scale=WorldMapFrame:GetScale()
                assert(w*scale<=size[1] and h*scale<=size[2])
                if extra>0 then
                    assert(s:IsShown() and s:GetWidth()==284 and s.search:GetWidth()==156)
                    near(s.height,668*.7+26)
                else assert(not s:IsShown()) end
                click(s.toggle)
            end
            b.GetEffectiveScale=function() return host:GetEffectiveScale() end
            WorldMapFrameMaximizeButton:Hide()
            fire(WorldMapFrame,"OnShow") flush()
            assert(WorldMapFrame:GetWidth()==1405 and s:GetWidth()==350)
            assert(db.windowScale==1.6 and db.windowX==900 and db.windowY==-900)
        end
        log("PASS: four viewport sizes, expanded and compact with sidebar open and closed")
        do
            -- Native zone heading, 3 titles and 3 goals, then 12 offers. No empty headings.
            function DFUI:GetScreenSizeFor(f) return 3440/f:GetScale(),1440/f:GetScale() end
            local groups={{},{},{}}
            for i=1,12 do groups[1][i]={id=700+i,name="Offer",level=5} end
            for i,v in ipairs({"0/12","11/12","0/1"}) do
                groups[2][i]={id=800+i,name="Title",level=5,goals={{text="Goal: "..v}}}
            end
            local sb=s.list.scrollbar
            s:Populate(groups,true)
            assert(not sb:IsShown() and findRow(802,true).count.text=="11/12")
            -- One unit of overflow still requires a whole line of thumb travel.
            local fullHeight=s.height
            s.height=17+2*31+18*23-1
            s:Populate(groups,true)
            assert(sb:IsShown() and sb.lastMaxOffset==1 and sb.thumb:GetHeight()<580)
            fire(sb,"OnMouseWheel",-1)
            assert(sb.lastOffset==1 and s.rows[19].line.q.id==712)
            s.height=fullHeight
            s:Populate(groups,true)
            assert(not sb:IsShown())
            fire(s,"OnMouseWheel",-1)
            assert(s.rows[1].line.group=="Valley" and s.rows[20].line.q.id==712)
            WorldMapFrameMaximizeButton:Show()
            b.GetEffectiveScale=function() return host:GetEffectiveScale()*.7 end
            fire(WorldMapFrame,"OnShow") flush()
            s:Populate(groups,true)
            assert(not sb:IsShown(),"compact list should fit twelve offers after removing empty groups")
            groups[1][13]={id=713,name="Offer",level=5}
            s:Populate(groups,true)
            assert(sb:IsShown())
            fire(sb,"OnMouseWheel",-10)
            assert(sb.lastOffset==sb.lastMaxOffset and findRow(713))
            groups[1][13]=nil
            WorldMapFrameMaximizeButton:Hide()
            b.GetEffectiveScale=function() return host:GetEffectiveScale() end
            fire(WorldMapFrame,"OnShow") flush()
            s:Populate(groups,false)
            assert(not sb:IsShown() and s.rows[1].line.group=="Valley" and s.rows[20].line.q.id==712)
            log("PASS: Elwynn 12/3/0 scrollbar fit, compact overflow and restore")
        end
        db.windowX,db.windowY=oldX,oldY
        DFUI.GetScreenSizeFor,db.windowScale=oldScreen,oldScale
        db.windowed,ToggleWorldMap,UISpecialFrames=oldWindow,oldToggle,oldSpecial
        zone=2
        pin:Hide() pfMap.pins[3]:Hide()
        update() flush()
        assert(table.getn(s.groups[1])==0 and table.getn(s.groups[2])==1 and s.groups[2][1].name=="Outside")
        fire(WorldMapFrame,"OnHide")
        zone=1
        -- Legacy and partial providers: no ID query, missing callbacks, recycled nodes.
        do
            local selection,nativeTitle=GetQuestLogSelection,GetQuestLogTitle
            local protected=entries[4][1]
            entries[4][1]="The Seeker's Demise"
            GetQuestLogTitle=title
            local function partial()
                pfQuestCompat.GetQuestLogTitle=function() error("changed signature") end
                pfQuest.questlog={[42]={qlogid=3,title="Treasure"},broken=true}
                pfDatabase=nil
                pfQuest.buttonShow="removed"
                pfQuest.buttonReset=nil
                pfQuestMapDropdown={}
                pfMap.pins[1].node.invalid=42
                pfMap.pins[2]=false
                pfMap.pins[3]={node="unknown"}
            end
            host,b,checks,watch=setup(partial)
            local journal=host.journal
            fire(journal,"OnUpdate",.1)
            assert(journal.byID[42].pinned[1]==pfMap.pins[1] and checks.questPulse)
            assert(not DFUI.Tweaks:LocateJournalQuest(journal.byID[42]))
            pfMap.pins[1].node.target=nil
            assert(pfMap:UpdateNodes()=="updated")
            fire(journal,"OnUpdate",.1)
            assert(not journal.byID[42].pinned)
            fire(WorldMapFrame,"OnHide")
            host,b,checks,watch=setup(function() partial() pfMap.UpdateNodes=nil end)
            journal=host.journal
            fire(journal,"OnUpdate",.1)
            assert(journal.byID[42].pinned)
            pfMap.pins="unrecognized"
            fire(watch,"OnEvent",nil,nil,"QUEST_LOG_UPDATE")
            fire(journal,"OnUpdate",.1)
            assert(not journal.byID[42].pinned and table.getn(journal.groups[2])==2)
            pfMap.pins={}
            pfQuest.questlog="unknown"
            fire(watch,"OnEvent",nil,nil,"WORLD_MAP_UPDATE")
            fire(journal,"OnUpdate",.1)
            assert(not journal.byID[42] and table.getn(journal.groups[2])==2)
            fire(WorldMapFrame,"OnHide")
            entries[4][1]=protected
            GetQuestLogSelection,GetQuestLogTitle=selection,nativeTitle
            log("PASS: partial pfQuest runtime, old Turtle fallback, live pin updates without ID query")
        end
        do
            local function octoScope()
                pfQuest.mapButton=pfQuestMapDropdown
                pfQuest.mapButton.UpdateMenu=noop
                pfQuestMapDropdownButton=CreateFrame("Button",nil,pfQuest.mapButton)
                pfQuestMapDropdownButton:SetScript("OnClick",noop)
                pfQuestMapDropdownText=pfQuest.mapButton:CreateFontString()
            end
            local savedSelection=GetQuestLogSelection
            local testHost=setup(octoScope)
            GetQuestLogSelection=savedSelection
            fire(WorldMapFrame,"OnShow")
            local scope=pfQuest.mapButton
            assert(scope._dfScope and scope.parent==scope._dfScope and scope._dfMapSkin)
            assert(testHost.filterButton.point[4]==-4 and testHost.regionButton:GetWidth()==27 and testHost.locatePin.point[4]==-8)
            assert(pfQuestMapDropdownButton:GetScript("OnClick")==noop)
            click(testHost.filterButton)
            click(testHost.filterMenu.legendButton)
            assert(not scope._dfScope:IsShown())
            click(testHost.filterMenu.legendButton)
            assert(scope._dfScope:IsShown())
            fire(WorldMapFrame,"OnHide")
            pfQuestMapDropdownButton,pfQuestMapDropdownText=nil,nil
            log("PASS: OCTO tracking scope in filter, original pfQuest callbacks and merged region menu")
        end
        -- A client launched before the TOC update can reload the sidebar without questareas.lua.
        do
            local mod,selection=DFUI.Tweaks,GetQuestLogSelection
            local factory,badge,tile=mod.MapQuestAreas,mod.QuestBadge,mod.QuestAreaTile
            mod.MapQuestAreas,mod.QuestBadge,mod.QuestAreaTile=nil,nil,nil
            host,b,checks,watch=setup(true)
            pfQuestCompat.GetQuestLogTitle=title
            pfQuest.questlog={[42]={title="Treasure",qlogid=3}}
            pfQuest.TurtleSafeQuestID=function(self,id,name) return name=="Protected" end
            fire(host.journal,"OnUpdate",.1)
            assert(not host.journal.areas and not checks.questAreas and host.journal.byID[42])
            for _,row in ipairs(host.journal.rows) do
                if row.line and row.line.q and row.line.q.id==42 then click(row) break end
            end
            assert(host.journal.detail.quest.id==42 and not host.journal.detail.number)
            fire(WorldMapFrame,"OnHide")
            mod.MapQuestAreas,mod.QuestBadge,mod.QuestAreaTile=factory,badge,tile
            GetQuestLogSelection=selection
            log("PASS: map journal with pfQuest and missing area module")
        end
        pfQuestCompat=nil
        GetQuestLogTitle=title
        host,b,checks,watch=setup(false)
        flush=function() fire(host.journal,"OnUpdate",.1) end
        entries[4][1]="Other"
        flush()
        assert(table.getn(host.journal.groups[1])==0 and table.getn(host.journal.groups[2])==2)
        click(host.journal.rows[2])
        assert(host.journal.detail.quest.index and host.journal.detail.buttons.locate.dfDisabled)
        fire(WorldMapFrame,"OnHide")
        assert(not host.journal.detail.quest)
        for _,key in ipairs(keys) do _G[key]=saved[key] end
        log("PASS: map journal filters, pfQuest shared pins, hover, watch, search, scrolling, folding and native fallback")
    end
    DFUI.Typography.face=mapFace
    log("PASS: scaled map pin, native clicks, character restore, draft chat, filters, pfQuest reuse, expiry and zone cleanup")
end


-- Native taxi portraits are updated by the client before TAXIMAP_OPENED.
do
    local create,listener=CreateFrame,nil
    function CreateFrame(...)
        local f=create(unpack(arg))
        local register=f.RegisterEvent
        function f:RegisterEvent(key)
            if key=="TAXIMAP_OPENED" then listener=self end
            register(self,key)
        end
        return f
    end
    TaxiFrame,TaxiMerchant,TaxiPortrait=nil,nil,nil
    run("Taxi")
    TaxiFrame=CreateFrame("Frame","TaxiFrame")
    TaxiPortrait=TaxiFrame:CreateTexture()
    function TaxiPortrait:SetParent(parent) self.owner=parent end
    local target=true
    UnitExists=function(u) return u=="npc" or u=="target" and target or u=="player" end
    SetPortraitTexture=function(p,u) assert(u=="npc") p.drawn=u end
    for _,v in ipairs({true,false}) do
        target=v
        SetPortraitTexture(TaxiPortrait,"npc")
        fire(listener,"OnEvent",nil,nil,"TAXIMAP_OPENED")
        local bg=TaxiFrame.dfCustomBg
        assert(TaxiPortrait.owner==bg and TaxiPortrait.drawn=="npc" and TaxiPortrait:IsShown())
        assert(not bg.dfTaxiPortrait and not bg.portrait:IsShown())
        fire(listener,"OnEvent","OtherAddon",nil,"ADDON_LOADED")
        assert(bg==TaxiFrame.dfCustomBg and TaxiPortrait.point[2]==bg.edges[1])
    end
    CreateFrame=create
    log("PASS: single native taxi NPC portrait, late loading and target changes")
end

-- patch-9 loads the saved mode before PLAYER_LOGIN. Its minimize handler resets
-- the position after OnShow, and must not toggle a hidden map at login.
do
    local N=DFUI.Tweaks
    local function preset() return N.Clone(DFUI.expedition.profile.WorldMap) end
    local function character() return {__expeditionWindows={active=true}} end
    local function login(char,db,mode,external)
        DFUI_CUR_PROFILE,DFUI.tempDB.WorldMap=char,db
        N.external[11]=external
        local map=CreateFrame("Frame","WorldMapFrame")
        map:Hide()
        WorldMapButton=CreateFrame("Button",nil,map)
        WorldMapButton:SetWidth(1002) WorldMapButton:SetHeight(668)
        WorldMapDetailFrame=CreateFrame("Frame",nil,map)
        WorldMapPositioningGuide=CreateFrame("Frame",nil,map)
        WorldMapPositioningGuide:SetHeight(768)
        WorldMapFrameMinimizeButton=CreateFrame("Button",nil,map)
        WorldMapFrameMaximizeButton=CreateFrame("Button",nil,map)
        WorldMapFrameMaximizeButton:Hide()
        UIPanelWindows.WorldMapFrame={area="full"}
        WORLDMAP_WINDOWED=mode
        local calls=0
        function ToggleWorldMap()
            calls=calls+1
            local script=map:IsShown() and "OnHide" or "OnShow"
            if map:IsShown() then map:Hide() else map:Show() end
            if map:GetScript(script) then fire(map,script) end
        end
        function WorldMapFrame_Minimize()
            if WORLDMAP_WINDOWED==0 then ToggleWorldMap() end
            map:SetParent(UIParent)
            map:SetScript("OnDragStop",function() map:StopMovingOrSizing() end)
            WorldMapButton:SetScale(.7) WorldMapDetailFrame:SetScale(.7)
            WorldMapFrameMaximizeButton:Show()
            if WORLDMAP_WINDOWED==0 then ToggleWorldMap() end
            WORLDMAP_WINDOWED=1
            map:SetPoint("CENTER",UIParent,"CENTER",0,20)
        end
        function WorldMapFrame_Maximize()
            ToggleWorldMap()
            map:SetParent(nil)
            map:SetScript("OnDragStop",nil)
            WorldMapButton:SetScale(1) WorldMapDetailFrame:SetScale(1)
            WorldMapFrameMaximizeButton:Hide()
            WORLDMAP_WINDOWED=0
            ToggleWorldMap()
        end
        if mode==1 then WorldMapFrame_Minimize() end
        local window=N:MapWindow()
        assert(calls==0 and not map:IsShown(),"login flashed the map")
        return map,window
    end
    function UIParent:GetLeft() return 0 end
    function UIParent:GetWidth() return 1600 end
    function UIParent:GetHeight() return 900 end
    function DFUI:GetScreenSizeFor(f) return 1600/f:GetScale(),900/f:GetScale() end
    for key,value in pairs({windowed=true,windowX=48,windowY=-16,windowScale=1.1,windowAlpha=.8,questSidebar=false}) do
        local db=preset()
        db[key]=value
        login(character(),db,0)
        assert(WORLDMAP_WINDOWED==0 and db[key]==value,key)
    end
    login({},preset(),0)
    assert(WORLDMAP_WINDOWED==0,"unrelated profile")
    login(character(),preset(),0,true)
    assert(WORLDMAP_WINDOWED==0 and not DFUI_CUR_PROFILE.__mapCompact,"external ownership")
    local char,db=character(),preset()
    local map,window=login(char,db,0)
    assert(WORLDMAP_WINDOWED==1 and not window and db.questSidebar)
    local host=CreateFrame("Frame",nil,map)
    IsShiftKeyDown,IsControlKeyDown=noop,noop
    GetNumQuestLogEntries,GetQuestLogSelection=function() return 0 end,noop
    GetMapInfo=function() return "unknown" end
    N:MapLayers(host,window)
    local side=N:MapQuestSidebar(host,{})
    ToggleWorldMap()
    near(map:GetWidth(),1035.4) near(map:GetHeight(),564.6)
    assert(side:IsShown() and side:GetWidth()==284)
    fire(map,"OnMouseWheel",1)
    near(map:GetScale(),1.1)
    function map:StopMovingOrSizing() self.x,self.y=0,0 end
    function UIParent:GetWidth() return 1366 end
    function UIParent:GetHeight() return 768 end
    map.x,map.y=800/1.1+40,450/1.1-20
    fire(map,"OnDragStop")
    assert(map.x==0 and map.y==0,"native drag stop was skipped")
    WorldMapFrame_Maximize()
    near(map:GetScale(),1) near(map:GetWidth(),1405)
    assert(side:GetWidth()==350)
    WorldMapFrame_Minimize()
    near(map:GetScale(),1.1) near(map.point[4],40) near(map.point[5],-20)
    assert(db.windowX==0 and db.windowY==30 and db.windowScale==.85)
    map=login(char,db,1)
    map.dfSidebarWidth=290
    map.dfLimitJournal()
    near(map:GetScale(),1.1) near(map.point[4],40) near(map.point[5],-20)
    login(char,db,0)
    assert(WORLDMAP_WINDOWED==0,"manual maximize lost after reload")
    log("PASS: compact first map, old layouts, native toggles, separate zoom and position after reload")
end
