local cycleModes = {"全部追踪", "仅采集", "仅职业", "自定义"}
local gather, classTrack, racial = "采集与专业", "职业追踪", "种族追踪"
-- Octo Spell.dbc 的施放名称。首列为稳定的偏好键，不依赖客户端能否返回法术 ID。
-- 2383/8387、2580/8388 及德鲁伊 5225/猎人 19883 同名，按一项处理。
local trackingByName = {}
DFUI.TrackingSpellIDs = {}
do
    local entries = {
        {2383, gather, "寻找草药", "Find Herbs", "약초 찾기", "Découverte d'herbes", "Kräutersuche", "Поиск трав", "Buscar Hierbas", "Localizar Plantas", "尋找草藥"},
        {2580, gather, "寻找矿物", "Find Minerals", "광물 찾기", "Découverte de gisements", "Mineraliensuche", "Поиск минералов", "Buscar Minerales", "Localizar Minérios", "尋找礦物"},
        {52917, gather, "寻找树木", "Find Trees", "나무 찾기", "Découverte d'arbres", "Baumsuche", "Поиск деревьев", "Encontrar Árboles", "Encontrar Árvores", "尋找樹木"},
        {123, gather, "寻找渔点", "Find Fish", "물고기 찾기", "Découverte de poissons", "Fischsuche", "Поиск рыбы", "Buscar Peces", "Localizar Peixes", "尋找漁點"},
        {5502, classTrack, "感知亡灵", "Sense Undead", "언데드 감지", "Détection des morts-vivants", "Untote spüren", "Чутье на нежить", "Captar No-muertos", "Detectar Morto-vivo", "感知不死生物"},
        {5500, classTrack, "感知恶魔", "Sense Demons", "악마 감지", "Détection des démons", "Dämonen spüren", "Чутье на демонов", "Captar Demonios", "Detectar Demônios", "感知惡魔"},
        {1494, classTrack, "追踪野兽", "Track Beasts", "야수 추적", "Pistage des bêtes", "Wildtiere aufspüren", "Выслеживание животных", "Rastrear Bestias", "Rastrear Feras", "追蹤野獸"},
        {19883, classTrack, "追踪人型生物", "Track Humanoids", "인간형 추적", "Pistage des humanoïdes", "Humanoide aufspüren", "Выслеживание гуманоидов", "Rastrear Humanoides", "追蹤人型生物"},
        {19885, classTrack, "追踪隐藏生物", "Track Hidden", "은신 추적", "Pistage des camouflés", "Verborgenes aufspüren", "Выслеживание скрытых", "Rastrear Lo Oculto", "Rastrear Furtivos", "追蹤隱藏生物"},
        {19884, classTrack, "追踪亡灵", "Track Undead", "언데드 추적", "Pistage des morts-vivants", "Untote aufspüren", "Выслеживание нежити", "Rastrear No-muertos", "Rastrear Mortos-vivos", "追蹤亡靈"},
        {19878, classTrack, "追踪恶魔", "Track Demons", "악마 추적", "Pistage des démons", "Dämonen aufspüren", "Выслеживание демонов", "Rastrear Demonios", "Rastrear Demônios", "追蹤惡魔"},
        {19882, classTrack, "追踪巨人", "Track Giants", "거인 추적", "Pistage des géants", "Riesen aufspüren", "Выслеживание великанов", "Rastrear Gigantes", "追蹤巨人"},
        {19879, classTrack, "追踪龙类", "Track Dragonkin", "용족 추적", "Pistage des draconiens", "Drachkin aufspüren", "Выслеживание драконов", "Rastrear Dragonantes", "Rastrear Draconianos", "追蹤龍類"},
        {19880, classTrack, "追踪元素生物", "Track Elementals", "정령 추적", "Pistage des élémentaires", "Elementare aufspüren", "Выслеживание элементалей", "Rastrear Elementales", "Rastrear Elementais", "追蹤元素生物"},
        {2481, racial, "寻找财宝", "Find Treasure", "보물 찾기", "Découverte de trésors", "Schatzsucher", "Поиск сокровищ", "Encontrar Tesoro", "Localizar Tesouros", "尋找財寶"},
    }
    for order, row in ipairs(entries) do
        local def = {option="trackSpell"..row[1], group=row[2], order=order}
        DFUI:NewDefaults("Map", {[def.option]={false}})
        for i = 3, table.getn(row) do
            trackingByName[row[i]] = def
            DFUI.TrackingSpellIDs[row[i]] = row[1]
        end
    end
end

DFUI:NewDefaults("Map", {
    enabled = {true},
    pwbVisible = {true},
    trackCycle = {cycleModes[1], "dropdown", cycleModes, nil, "小地图追踪", 27, "Ctrl + 左键循环范围", "左键或右键点击追踪按钮打开菜单，Shift + 左键取消追踪。选择「自定义」后，可在菜单中编辑列表。"},
    mapDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "小地图 · 调整深色模式强度", "改变小地图边框和缩放按钮，不改变地图画面。"},
    mapColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改地图颜色", "改变小地图边框和缩放按钮，不改变地图画面。"},
    mapSquare = {false, "checkbox", nil, nil, "地图基础", 3, "显示小地图方形设计", nil, nil},
    playerArrow = {true, "checkbox", nil, nil, "地图基础", 31, "使用巨龙风格玩家箭头"},
    showSunMoon = {false, "checkbox", nil, nil, "地图基础", 4, "显示暴雪的日/月指示器", nil, nil},
    mapSize = {180, "slider", {140, 350, 1}, nil, "地图基础", 5, "调整小地图的整体大小", "调整尺寸后若显示异常，请移动角色刷新。", nil},
    mapAlpha = {1, "slider", {0.1, 1, 0.1}, nil, "地图基础", 6, "调整整个小地图的透明度", "信息栏使用相同的不透明度。"},
    mapShadow = {true, "checkbox", nil, nil, "地图阴影", 7, "显示或隐藏小地图内的阴影", nil, nil},
    alphaShadow = {0.3, "slider", {0.1, 1, 0.1}, "mapShadow", "地图阴影", 8, "调整小地图阴影的透明度", nil, nil},
    showZoom = {true, "checkbox", nil, nil, "地图缩放", 9, "显示或隐藏小地图上的缩放按钮", nil, nil},
    scaleZoom = {0.8, "slider", {0.2, 2, 0.1}, "showZoom", "地图缩放", 10, "调整缩放按钮的大小", nil, nil},
    alphaZoom = {1, "slider", {0.1, 1, 0.1}, "showZoom", "地图缩放", 11, "调整缩放按钮的透明度", nil, nil},
    zoomX = {-5, "slider", {-100, 100, 1}, "showZoom", "地图缩放", 12, "调整缩放按钮的水平位置", nil, nil},
    zoomY = {40, "slider", {-100, 100, 1}, "showZoom", "地图缩放", 13, "调整缩放按钮的垂直位置", nil, nil},
    showTopPanel = {true, "checkbox", nil, nil, "信息栏", 14, "显示小地图信息栏"},
    headerBelow = {false, "checkbox", nil, "showTopPanel", "信息栏", 28, "信息栏放在小地图下方", "右键点击地名也可切换。编辑模式单独保存的信息栏位置优先。"},
    showPing = {true, "checkbox", nil, nil, "小地图追踪", 30, "显示队友地图信号", "队友在小地图发出信号时，短暂显示职业色姓名。关闭后仍有信号光圈和声音。"},
    trackWaypoint = {true, "checkbox", nil, nil, "小地图追踪", 29, "追踪世界地图标点", "Alt + 左键点击世界地图空白处标点。小地图显示同大陆目标的方向和直线距离。"},
    topPanelWidth = {180, "slider", {100, 600, 1}, "showTopPanel", "信息栏", 15, "调整信息栏的宽度", nil, nil},
    topPanelHeight = {12, "slider", {5, 50, 1}, "showTopPanel", "信息栏", 16, "调整信息栏的高度", nil, nil},
    topPanelFont = {"BigNoodleTitling", "dropdown", {
        "FRIZQT__.TTF",
        "Expressway",
        "Homespun",
        "Hooge",
        "Myriad-Pro",
        "Prototype",
        "PT-Sans-Narrow-Bold",
        "PT-Sans-Narrow-Regular",
        "RobotoMono",
        "BigNoodleTitling",
        "Continuum",
        "DieDieDie"
    }, nil, "小地图文字设置", 17, "更改小地图使用的字体", nil, nil},
    zoneTextSize = {10, "slider", {6, 30, 1}, "showTopPanel", "信息栏区域", 18, "调整区域文字的字体大小", nil, nil},
    zoneTextY = {-3, "slider", {-50, 50, 1}, "showTopPanel", "信息栏区域", 19, "调整区域文字的垂直位置", nil, nil},
    zoneTextX = {4, "slider", {-50, 50, 1}, "showTopPanel", "信息栏区域", 20, "调整区域文字的水平位置", nil, nil},
    showWear = {false,"checkbox",nil,nil,"信息栏",32,"最低装备耐久","显示已装备物品的最低耐久。可在 HUD 编辑中移动或缩放。"},
    mapTime = {true, "checkbox", nil, "showTopPanel", "信息栏时间", 21, "显示或隐藏小地图上的时间显示", "显示电脑时间。鼠标指向时间可查看服务器时间。"},
    timeSize = {10, "slider", {6, 30, 1}, "mapTime", "信息栏时间", 22, "调整时间显示的字体大小", nil, nil},
    timeY = {-3, "slider", {-50, 50, 1}, "mapTime", "信息栏时间", 23, "调整时间显示的垂直位置", nil, nil},
    timeX = {-4, "slider", {-50, 50, 1}, "mapTime", "信息栏时间", 24, "调整时间显示的水平位置", nil, nil},
    timeFormat12h = {false, "checkbox", nil, "mapTime", "信息栏时间", 25, "使用12小时制AM/PM格式代替24小时制", "鼠标提示中的服务器时间仍为 24 小时制。"},
    textColor = {false, "checkbox", nil, nil, "扩展 PizzaWorldBuffs", 26, "为PizzaWorldBuffs联盟/部落文字着色", nil, nil},
})

-- 实际面板和设置预览共用文字宽度，给区域、追踪图标和时钟留出间距。
function DFUI.MapHeaderLayout(d, clock, font, inset)
    local width = d.topPanelWidth
    local x = math.min(d.zoneTextX + inset, width - 24)
    local size, tw, tx = d.timeSize, 0, d.timeX
    if d.mapTime then
        local budget = width - 32 - inset
        size = DFUI.Typography.Fit(clock, budget, font, size, "", 6)
        local measured = DFUI.MeasureWidth(clock, font, size, "")
        if measured <= 0 then measured = size * (d.timeFormat12h and 5.6 or 3.6) end
        tw = math.min(budget, math.ceil(measured) + 4)
        tx = math.max(tx, tw + 28 + inset - width)
        x = math.min(x, width + tx - tw - 20)
    end
    local right = d.mapTime and math.min(width - 4, width + tx - tw - 4) or width - 4
    return x, right - x, tx, tw, size
end

function DFUI.MapHeaderGap(d)
    if d.headerBelow then return 22+(d.mapSize-140)*16/210 end
    return math.min(30,60-d.topPanelHeight)
end

-- The metal rim is recessed at the four compass points. Fill only those
-- notches with half-discs, leaving the terrain mask and navigation scale alone.
local caps={
    {0,1, 0,1,0,.5}, {0,-1, 0,1,.5,1},
    {-1,0, 0,.5,0,1}, {1,0, .5,1,0,1},
}
function DFUI.MapRimCap(i,square,pixel)
    local c=caps[i]
    -- Radius in the 512px rim, from inside the mask to under the opaque metal.
    local inner=square and 222 or 214
    local center=(233+inner)*pixel/2
    local depth,span=(233-inner)*pixel,32*pixel
    return c[1]*center,c[2]*center,c[1]==0 and span or depth,c[2]==0 and span or depth
end

function DFUI.PaintMapCap(t,i)
    local c=caps[i]
    t:SetTexture(DFUI:GetInfoOrCons("media").."map\\circleraid.tga")
    t:SetTexCoord(c[3],c[4],c[5],c[6])
    t:SetVertexColor(.08,.07,.055)
end

-- 14963 的圆心位于填充后 512 方图的中心。460 方窗使金边贴合 62/64 地形遮罩。
function DFUI.PaintMapRim(t,square)
    local path=DFUI:GetInfoOrCons("tex").."minimap\\"
    local original=not square and DFUI.HUDTextureReady(path.."MinimapRound.tga")
    t:SetTexture(path..(square and "map_dragonflight_square2.tga" or original and "MinimapRound.tga" or "uiminimapborder.tga"))
    local inset=original and 26/512 or 0
    t:SetTexCoord(inset,1-inset,inset,1-inset)
end

-- 鼠标离开后，展开的菜单仍保留选中态。
local function mapButtonState(button, draw)
    local hook=DFUI.env.HookScript
    local over,down,open
    local function paint() draw(over,down,open) end
    hook(button,"OnEnter",function() over=true paint() end)
    hook(button,"OnLeave",function() over,down=false,false paint() end)
    hook(button,"OnHide",function() over,down,open=false,false,false paint() end)
    hook(button,"OnMouseDown",function() down=true paint() end)
    hook(button,"OnMouseUp",function() down=false paint() end)
    return function(active) open=active paint() end, paint
end

local function mapButtonGlow(button,layer)
    local shine=button:CreateTexture(nil,layer or "ARTWORK")
    shine:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    shine:SetAllPoints(button)
    shine:SetBlendMode("ADD")
    shine:Hide()
    return function(over,down,open)
        if over or open then
            shine:SetAlpha(down and .55 or open and .4 or .28)
            shine:Show()
        else shine:Hide() end
    end
end

function DFUI.MapButtonFeedback(button,layer)
    local select=mapButtonState(button,mapButtonGlow(button,layer))
    return select
end

-- 原生 Minimap 继续播放声音和显示光圈。这里只读队伍成员的身份。
local function pingSender(sender)
    if type(sender)~="string" or sender=="" or sender=="player" then return end
    local function lookup(prefix,count)
        for i=1,count do
            local unit=prefix..i
            if (unit==sender or UnitName(unit)==sender) and UnitExists(unit) and not UnitIsUnit(unit,"player") then
                return unit
            end
        end
    end
    return lookup("party",GetNumPartyMembers()) or lookup("raid",GetNumRaidMembers())
end

-- 保留原生模型及其朝向，pfQuest 等插件仍可读取 GetFacing。
local function makePlayerArrow(path)
    local model, frame, image, alpha, last
    local function restore()
        if alpha then model:SetAlpha(alpha) end
        alpha, last = nil, nil
        image:Hide()
    end
    local function update()
        local facing = model:GetFacing()
        if not facing or not model:IsShown() then
            if alpha then restore() end
            return
        end
        if facing == last then return end
        last = facing
        DFUI.MapNavigation:Rotate(image, -math.sin(facing), -math.cos(facing), .5)
        if not alpha then
            alpha = model:GetAlpha()
            model:SetAlpha(0)
            image:Show()
        end
    end
    local function disable()
        if not frame then return end
        frame:SetScript("OnUpdate", nil)
        restore()
        frame:Hide()
    end
    return function(enabled)
        if not enabled then return disable() end
        if not frame then
            for _, child in ipairs({Minimap:GetChildren()}) do
                if child:IsObjectType("Model") and not child:GetName() then
                    local file = child:GetModel()
                    if file and string.find(string.lower(file), "interface\\minimap\\minimaparrow", 1, true) == 1 then
                        model = child
                        break
                    end
                end
            end
            if not model then return end
            frame = CreateFrame("Frame", "DFUI_MinimapPlayerArrow", Minimap)
            frame:SetWidth(32)
            frame:SetHeight(32)
            frame:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
            frame:SetFrameLevel(math.max(model:GetFrameLevel(), Minimap:GetFrameLevel()+1))
            image = frame:CreateTexture(nil, "OVERLAY")
            image:SetAllPoints(frame)
            image:Hide()
        end
        if not image:GetTexture() then image:SetTexture(path) end
        if not image:GetTexture() then return disable() end
        update()
        frame:SetScript("OnUpdate", update)
        frame:Show()
    end
end

local function makeSignal()
    local f=CreateFrame("Frame","DFUI_MinimapSignal",Minimap)
    f:EnableMouse(false)
    f:SetFrameLevel(math.max(15,Minimap:GetFrameLevel()+4))
    f:SetHeight(20)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetTexture(.04,.028,.018,.82)
    local trim=f:CreateTexture(nil,"BORDER")
    trim:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",0,0)
    trim:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0)
    trim:SetHeight(1)
    trim:SetTexture(.87,.63,.24,.72)
    local label=f:CreateFontString(nil,"OVERLAY")
    label:SetPoint("CENTER",f,"CENTER",0,0)
    DFUI.Typography.Apply(label,"alert")
    f.label=label
    local finish
    local function clear()
        if DFUI.Motion then DFUI.Motion.stop(f,"ping") end
        f:SetScript("OnUpdate",nil)
        f:Hide()
    end
    local function fade()
        local left=finish-GetTime()
        if left<=0 then clear()
        elseif left<.6 then f:SetAlpha(left/.6) end
    end
    f:SetScript("OnEvent",function()
        if event~="MINIMAP_PING" then clear() return end
        if not Minimap:IsVisible() then return end
        local unit=pingSender(arg1)
        local name=unit and UnitName(unit)
        if not name or name==UNKNOWNOBJECT then return end
        local _,class=UnitClass(unit)
        local color=DFUI:GetClassColor(class)
        if color then label:SetTextColor(color.r,color.g,color.b)
        else label:SetTextColor(unpack(DFUI.Typography.gold)) end
        local size=Minimap:GetWidth()
        local text=DFUI.TruncateToWidth("信号 · "..name,size*.72-12,label)
        label:SetText(text)
        f:SetWidth(math.min(size*.72,math.max(78,DFUI.MeasureWidth(text,label)+14)))
        -- 给刚发出的信号留出位置，避开正中央玩家和下沿导航距离。
        local y=size*.24
        if type(arg3)=="number" and math.abs(arg3*size-y)<20 then y=-y end
        f:ClearAllPoints()
        f:SetPoint("CENTER",Minimap,"CENTER",0,y)
        finish=GetTime()+3
        f:SetAlpha(1)
        f:Show()
        if DFUI.Motion then DFUI.Motion.mapPing(f,Minimap,arg2,arg3) end
        f:SetScript("OnUpdate",fade)
    end)
    DFUI.env.HookScript(Minimap,"OnHide",clear)
    clear()
    return function(enabled)
        if enabled then
            f:RegisterEvent("MINIMAP_PING")
            f:RegisterEvent("PLAYER_ENTERING_WORLD")
        else
            f:UnregisterAllEvents()
            clear()
        end
    end
end

-- Scan only equipped slots with durability. Never borrow the visible tooltip.
local wearSlots={1,3,5,6,7,8,9,10,16,17,18}
local wearPattern
function DFUI.LowestDurability()
    if not DURABILITY_TEMPLATE or not GetInventoryItemLink or not DFUI_Libs.libtipscan then return end
    if not wearPattern then
        -- Format once so the client's localized punctuation is matched literally.
        local ok,template=pcall(string.format,DURABILITY_TEMPLATE,98761,98762)
        if not ok or not string.find(template,"98761.-98762") then return end
        wearPattern=string.gsub(template,"(%p)","%%%1")
        wearPattern="^"..string.gsub(wearPattern,"9876[12]","(%%d+)").."$"
    end
    local lowest
    for _,slot in ipairs(wearSlots) do
        if GetInventoryItemLink("player",slot) then
            local tip=DFUI_Libs.libtipscan:GetScanner("DFUIWear")
            tip:SetInventoryItem("player",slot)
            local _,current,maximum=tip:FindText(wearPattern)
            current,maximum=tonumber(current),tonumber(maximum)
            if current and maximum and maximum>0 and current<=maximum then
                lowest=math.min(lowest or 100,math.floor(100*current/maximum))
            end
        end
    end
    return lowest
end

local function wearDisplay()
    local f=CreateFrame("Frame","DFUIWear",UIParent)
    f:Hide()
    f:EnableMouse(false)
    f:SetClampedToScreen(true)
    f:SetWidth(54) f:SetHeight(16)
    local icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetWidth(14) icon:SetHeight(14)
    icon:SetPoint("LEFT",f,"LEFT",0,0)
    icon:SetTexture("Interface\\Icons\\INV_Chest_Plate04")
    icon:SetTexCoord(.09,.91,.09,.91)
    local label=DFUI.Typography.Apply(f:CreateFontString(nil,"OVERLAY"),"barValue")
    label:SetPoint("LEFT",icon,"RIGHT",2,0)
    local enabled,value
    local boxes={}
    local placedX,placedY
    function DFUI.PositionWear(force)
        if force then placedX=nil end
        if not enabled or not value or not Minimap:IsVisible() then f:Hide() return end
        if DFUI.activeScripts.FrameControlScript then return end
        local saved=DFUI_FRAMEPOS and DFUI_FRAMEPOS.DFUIWear
        if saved and DFUI.tempDB.Frames.enabled and DFUI:ApplyFramePos(f,saved) then
            placedX=nil
            f:Show()
            return
        end
        local l,b,r,t=DFUI.HUDBounds(Minimap)
        if not l then f:Hide() return end
        local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local w,h=f:GetWidth()*scale,f:GetHeight()*scale
        local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
        DFUI.HUDReservations(boxes,false)
        local function place(x,y)
            if not DFUI.HUDFree(boxes,x,y,w,h,sw,sh,3) then return end
            if x/scale~=placedX or y/scale~=placedY or not f:IsShown() then
                placedX,placedY=x/scale,y/scale
                f:ClearAllPoints()
                f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",placedX,placedY)
                f:Show()
            end
            return true
        end
        for i=1,4 do
            local y=b-i*(h+6)
            if place(r-w,y) or place(l,y) then return end
        end
        if not place(l-w-6,b) and not place(r+6,b) and not place(r-w,t+6) then f:Hide() end
    end
    -- A hidden percentage must still wake on repairs and gear changes.
    local events=CreateFrame("Frame")
    local function refresh()
        events:SetScript("OnUpdate",nil)
        local ok,result=pcall(DFUI.LowestDurability)
        value=ok and result
        if value then
            label:SetText(value.."%")
            local t=DFUI.Typography
            local color=value<=10 and t.red or value<=25 and t.gold or t.white
            label:SetTextColor(color[1],color[2],color[3])
        end
        DFUI.PositionWear()
    end
    events:SetScript("OnEvent",function()
        if event~="UNIT_INVENTORY_CHANGED" or arg1=="player" then events:SetScript("OnUpdate",refresh) end
    end)
    local watched=setmetatable({},{__mode="k"})
    local function watch(other)
        if not other or watched[other] or not other.GetScript or not other.SetScript then return end
        watched[other]=true
        for _,script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do
            DFUI:GetEnv().HookScript(other,script,function()
                if enabled then DFUI.PositionWear() end
            end)
        end
    end
    local function watchLayout()
        local tracker=QuestWatchFrame and QuestWatchFrame.dfTracker
        watch(QuestWatchFrame) watch(DFUI.questframe) watch(tracker) watch(tracker and tracker.view)
        watch(DFUI.PWBtoggleButton) watch(DFUI.PWB_Panel) watch(DFUI_BuffBar_Buffs)
        if DFUI.MapQuestCompat and DFUI.MapQuestCompat.Tracker then watch(DFUI.MapQuestCompat.Tracker()) end
        watch(DFUIRaidFrame) watch(DFUIPartyGrid) watch(DFUIProfiler) watch(UIParent)
    end
    function DFUI.WearLayoutChanged()
        if not enabled then return end
        watchLayout()
        DFUI.PositionWear()
    end
    return function()
        enabled=DFUI.tempDB.Map.showWear
        if not enabled then
            events:UnregisterAllEvents()
            events:SetScript("OnUpdate",nil)
            f:Hide()
            return
        end
        watch(DurabilityFrame) watch(Minimap) watch(DFUI.topPanel) watch(DFUI_TrackBtn)
        watch(MiniMapMailFrame) watchLayout()
        for _,e in ipairs({"PLAYER_ENTERING_WORLD","UPDATE_INVENTORY_ALERTS","UNIT_INVENTORY_CHANGED",
            "MERCHANT_CLOSED","PLAYER_REGEN_ENABLED","PLAYER_UNGHOST"}) do events:RegisterEvent(e) end
        refresh()
    end
end

local initialized
DFUI:NewMod("Map", 1, function()
    if initialized then return end
    local f = CreateFrame("Frame")
    local tracker = CreateFrame("Button", "DFUI_TrackBtn", UIParent)
    local trackerSize = 30
    -- 保持左沿与 Buff 箭头之间的间距，放大的部分向地名栏内延伸。
    local trackerInset = trackerSize - 22
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        -- setup
        local Setup = {
            texpath = DFUI:GetInfoOrCons("tex").."minimap\\",

            minimapBorder = nil,
            minimapShadow = nil,
            topPanel = nil,
            bgTexture = nil,
            timeFrame = nil,
            timeText = nil,
            updateTimer = nil,
            mailIcon = nil,
            questframe = nil,
        }

        function Setup:HideBlizzard()
            Minimap:ClearAllPoints()
            Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -35, -60)
            Minimap:SetFrameStrata("MEDIUM")

            MinimapCluster:EnableMouse(false)
            MinimapBorder:Hide()
            MinimapBorderTop:Hide()

            GameTimeFrame:SetScale(0.8)
            GameTimeFrame:ClearAllPoints()
            GameTimeFrame:SetPoint("BOTTOMLEFT", Minimap, "TOPRIGHT", -10, -30)
            KillFrame(MinimapShopFrame)
        end

        function Setup:Minimap()
            self.minimapBorder = Minimap:CreateTexture("MinimapBorder", "OVERLAY")
            DFUI.PaintMapRim(self.minimapBorder, DFUI:GetTempDB("Map", "mapSquare"))

            self.caps = {}
            for i=1,4 do
                self.caps[i] = Minimap:CreateTexture(nil, "BORDER")
                DFUI.PaintMapCap(self.caps[i], i)
            end
            self.minimapShadow = Minimap:CreateTexture("MinimapShadow", "BORDER")
            self.minimapShadow:SetTexture(self.texpath .. "uiminimapshadow.tga")

            Minimap:EnableMouseWheel(true)
            Minimap:SetScript("OnMouseWheel", function()
                if arg1 > 0 then
                    MinimapZoomIn:Click()
                elseif arg1 < 0 then
                    MinimapZoomOut:Click()
                end
            end)
        end

        function Setup:MapToggle()
            -- 沿用 MinimapCluster 下的原生按钮和 ToggleMinimap 点击逻辑。
            -- 展开时上箭头已画在边框中，只有收起时需要单独绘制下箭头。
            local button = MinimapToggleButton
            button:SetFrameStrata("MEDIUM")
            button:SetFrameLevel(Minimap:GetFrameLevel() + 3)
            button:SetNormalTexture(nil)
            button:SetPushedTexture(nil)
            button:SetHighlightTexture(nil)
            local arrow = button:CreateTexture(nil, "ARTWORK")
            arrow:SetTexture(self.texpath .. "dfui_collector_toggle.tga")
            arrow:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
            arrow:SetPoint("CENTER", button, "CENTER", 0, 0)
            self.expandArrow = arrow

            local function tooltip()
                GameTooltip:SetOwner(button, "ANCHOR_LEFT")
                GameTooltip:SetText(Minimap:IsShown() and DFUI.L("收起小地图") or DFUI.L("展开小地图"))
                GameTooltip:Show()
            end
            local function refresh()
                if Minimap:IsShown() then arrow:Hide() else arrow:Show() end
                if GameTooltip:IsOwned(button) then tooltip() end
            end
            button:SetScript("OnEnter", tooltip)
            button:SetScript("OnLeave", function() GameTooltip:Hide() end)
            HookScript(Minimap, "OnShow", refresh)
            HookScript(Minimap, "OnHide", refresh)
            refresh()
            button:Show()
        end

        local function localClock()
            return date(DFUI:GetTempDB("Map", "timeFormat12h") and "%I:%M %p" or "%H:%M")
        end

        -- 保留区域归属色和原生提示。只给按钮背景添加金色反馈。
        function Setup:ZoneButton()
            local b = MinimapZoneTextButton
            MinimapZoneText:SetDrawLayer("ARTWORK")
            local nativeClick = b:GetScript("OnClick")
            DFUI.MapButtonFeedback(b, "BORDER")
            HookScript(b, "OnEnter", function()
                if not nativeClick and GameTooltip:IsOwned(b) then
                    GameTooltip:AddLine(DFUI.L("左键打开或关闭世界地图"), 1, .82, 0)
                    GameTooltip:AddLine(DFUI_FRAMEPOS.MinimapTopPanel and DFUI.L("信息栏使用编辑模式保存的位置") or DFUI.L("右键切换信息栏上下位置"), 1, 1, 1)
                    GameTooltip:Show()
                end
            end)
            if not nativeClick then
                b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                b:SetScript("OnClick", function()
                    if arg1 == "LeftButton" then
                        ToggleWorldMap()
                    elseif arg1 == "RightButton" and not DFUI_FRAMEPOS.MinimapTopPanel then
                        DFUI.gui.Settings:Shortcut("Map", "headerBelow", not DFUI.tempDB.Map.headerBelow)
                    end
                end)
            end
        end

        function Setup:TopPanel()
            -- 收起地图时仍保留区域和时间。
            self.topPanel = CreateFrame("Frame", "MinimapTopPanel", MinimapCluster)
            self.topPanel:SetFrameStrata("MEDIUM")
            self.topPanel:SetWidth(200)
            self.topPanel:SetHeight(13)
            self.topPanel:SetClampedToScreen(true)
            self.topPanel:SetPoint("BOTTOM", Minimap, "TOP", 0, 30)

            self.bgTexture = self.topPanel:CreateTexture(nil, "BACKGROUND")
            self.bgTexture:SetTexture(self.texpath .. "uiminimap_toppanel.tga")
            self.bgTexture:SetPoint("TOPLEFT", self.topPanel, "TOPLEFT", 0, 0)
            self.bgTexture:SetPoint("BOTTOMRIGHT", self.topPanel, "BOTTOMRIGHT", 5, -20)

            MinimapZoneTextButton:ClearAllPoints()
            MinimapZoneTextButton:SetParent(self.topPanel)
            MinimapZoneTextButton:SetPoint("LEFT", self.topPanel, "LEFT", 4, -2)
            MinimapZoneText:ClearAllPoints()
            MinimapZoneText:SetPoint("LEFT", MinimapZoneTextButton, "LEFT", 0, 0)
            MinimapZoneText:SetJustifyH("LEFT")
            self:ZoneButton()
            MinimapZoneText:SetFont(DFUI.Typography.face, 11, "")

            self.timeFrame = CreateFrame("Frame", "MinimapTimeFrame", self.topPanel)
            self.timeFrame:SetWidth(40)
            self.timeFrame:SetHeight(20)
            self.timeFrame:SetPoint("RIGHT", self.topPanel, "RIGHT", -4, -2)
            self.timeFrame:EnableMouse(true)

            self.timeText = DFUI.Typography.New(self.timeFrame, "MinimapTimeText", "OVERLAY", "GameFontNormal")
            self.timeText:SetPoint("RIGHT", self.timeFrame, "RIGHT", -2, 0)
            self.timeText:SetFont(DFUI.Typography.face, 11, "")
            self.timeText:SetTextColor(1, 1, 1, 1)

            self.updateTimer = CreateFrame("Frame")
            self.updateTimer:SetScript("OnUpdate", function()
                if (this.tick or 0) > GetTime() then
                    return
                end
                this.tick = GetTime() + 5

                local clock = localClock()
                if self.clock ~= clock then self:PositionZoneText(clock) end
                DFUI.activeScripts['MapTimeScript'] = true
            end)

            self.timeFrame:SetScript("OnEnter", function()
                GameTooltip:SetOwner(this, "ANCHOR_BOTTOMLEFT")
                local hour, minute = GetGameTime()
                local zh = GetLocale() == "zhCN" or GetLocale() == "zhTW"
                local serverTime = format('%d:%02d', hour, minute)
                GameTooltip:AddLine(DFUI.L("时间"))
                GameTooltip:AddLine((DFUI.L("本地时间 ")) .. localClock(), 1, 1, 1)
                if DFUI.Tweaks:Turtle() then
                    GameTooltip:AddLine((DFUI.L("区域时间 "))..serverTime,1,1,1)
                    local x,y=GetPlayerMapPosition("player")
                    if x and y and (x>0 or y>0) and GetCurrentMapContinent()==1 then
                        serverTime=format('%d:%02d',math.mod(hour+12,24),minute)
                    elseif not x or not y or (x==0 and y==0) then serverTime="--:--" end
                end
                GameTooltip:AddLine((DFUI.L("服务器时间 ")) .. serverTime, 1, 1, 1)
                GameTooltip:Show()
            end)

            self.timeFrame:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)

            DFUI.MapButtonFeedback(self.timeFrame, "BORDER")
            DFUI.topPanel = self.topPanel
        end

        function Setup:ZoomButtons()
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetParent(Minimap)
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", -5, 40)
            MinimapZoomIn:SetScale(0.9)

            MinimapZoomIn:SetNormalTexture(self.texpath.. "ZoomIn32.tga")
            MinimapZoomIn:SetDisabledTexture(self.texpath.. "ZoomIn32-disabled.tga")
            MinimapZoomIn:SetHighlightTexture(self.texpath.. "ZoomIn32-over.tga")
            MinimapZoomIn:SetPushedTexture(self.texpath.. "ZoomIn32-push.tga")

            MinimapZoomOut:ClearAllPoints()
            MinimapZoomOut:SetParent(Minimap)
            MinimapZoomOut:SetPoint("TOPRIGHT", MinimapZoomIn, "BOTTOMLEFT", 0, 0)
            MinimapZoomOut:SetScale(0.9)

            MinimapZoomOut:SetNormalTexture(self.texpath.. "ZoomOut32.tga")
            MinimapZoomOut:SetDisabledTexture(self.texpath.. "ZoomOut32-disabled.tga")
            MinimapZoomOut:SetHighlightTexture(self.texpath.. "ZoomOut32-over.tga")
            MinimapZoomOut:SetPushedTexture(self.texpath.. "ZoomOut32-push.tga")
        end

        function DFUI:AnchorMapMail()
            MiniMapMailFrame:ClearAllPoints()
            MiniMapMailFrame:SetPoint("TOPLEFT", self.topPanel, "BOTTOMLEFT", -2, -1)
        end

        function Setup:Mail()
            DFUI:AnchorMapMail()
            MiniMapMailIcon:SetTexture(self.texpath .. "mail.tga")
            MiniMapMailIcon:SetWidth(32)
            MiniMapMailIcon:SetHeight(32)
            MiniMapMailBorder:Hide()

            self.mailIcon = MiniMapMailIcon
            if DFUI.Motion then DFUI.Motion.watchMail(MiniMapMailFrame,MiniMapMailIcon) end
        end

        -- 信息栏移到下方时，光环仍占用小地图左上方原来的空间。
        function Setup:Buffs()
            self.buffAnchor = CreateFrame("Frame", nil, MinimapCluster)
            self.buffAnchor:SetWidth(1)
            self.buffAnchor:SetHeight(1)
            local function row(b, y)
                if not b then return end
                b:ClearAllPoints()
                b:SetPoint("TOPRIGHT", self.buffAnchor, "TOPLEFT", -50, y)
            end
            row(BuffButton0, 0)
            row(BuffButton8, -50)
            row(TempEnchant1, -100)
            row(BuffButton16, -150)
            row(BuffButton32, -200)
        end

        function Setup:Tracker()
            KillFrame(MiniMapTrackingFrame)
            -- 原标准位置改为跟随地名栏，手动布局仍由 Frames 恢复。
            local saved = DFUI_FRAMEPOS.DFUI_TrackBtn
            if type(saved) == "table" and saved.point == "TOPRIGHT"
                and type(saved.ox) == "number" and math.abs(saved.ox + 213.7272) < 0.001
                and type(saved.oy) == "number" and math.abs(saved.oy + 23.5487) < 0.001 then
                DFUI_FRAMEPOS.DFUI_TrackBtn = nil
            end
            tracker:SetPoint("RIGHT", self.topPanel, "LEFT", 1 + trackerInset, -4)
            tracker:SetScript("OnShow", function() self:PositionZoneText() end)
            HookScript(tracker, "OnHide", function() self:PositionZoneText() end)
        end

        function Setup:PositionZoneText(clock)
            local d = DFUI.tempDB.Map
            local font = GetFontPath(d.topPanelFont)
            local inset = tracker:IsShown() and not DFUI_FRAMEPOS.DFUI_TrackBtn and trackerInset or 0
            self.clock = clock or localClock()
            local x, w, tx, tw, size = DFUI.MapHeaderLayout(d, self.clock, font, inset)
            MinimapZoneTextButton:ClearAllPoints()
            MinimapZoneTextButton:SetPoint("LEFT", self.topPanel, "LEFT", x, d.zoneTextY)
            MinimapZoneTextButton:SetWidth(w)
            MinimapZoneTextButton:SetHeight(math.max(20, d.zoneTextSize + 4))
            MinimapZoneText:SetWidth(w)
            MinimapZoneText:SetHeight(d.zoneTextSize + 4)
            MinimapZoneText:SetFont(font, d.zoneTextSize, "")
            self.timeFrame:ClearAllPoints()
            self.timeFrame:SetPoint("RIGHT", self.topPanel, "RIGHT", tx, d.timeY)
            self.timeFrame:SetWidth(math.max(1, tw))
            self.timeFrame:SetHeight(math.max(20, size + 4))
            self.timeText:SetFont(font, size, "")
            self.timeText:SetText(self.clock)
        end

        function Setup:PositionBelowMap()
            local bottom = self.below and DFUI:GetTempDB("Map","showTopPanel")
            local anchor = bottom and self.topPanel or Minimap
            local extra = bottom and 16 or 0
            if self.dockedBelow ~= bottom then
                self.dockedBelow = bottom
                -- 耐久度人偶缩放为 0.7，向左让出追踪按钮和邮件图标。
                DurabilityFrame:ClearAllPoints()
                self.placeDurability(DurabilityFrame, "TOPRIGHT", anchor, "BOTTOMLEFT", bottom and -46 or 15, 15)
                DFUI:PositionMapQuestWatch()
            end
            if DFUI.PWBtoggleButton then
                DFUI.PWBtoggleButton:ClearAllPoints()
                DFUI.PWBtoggleButton:SetPoint("TOP", anchor, "BOTTOM", -1, -15-extra)
            end
            if DFUI.PWB_Panel and not DFUI_FRAMEPOS.DFUI_PWB_Panel then
                DFUI.PWB_Panel:ClearAllPoints()
                DFUI.PWB_Panel:SetPoint("TOP", anchor, "BOTTOM", 0, -45-extra)
            end
        end

        function Setup:SizeHeader()
            local d = DFUI.tempDB.Map
            self.topPanel:SetWidth(d.topPanelWidth)
            self.topPanel:SetHeight(d.topPanelHeight)
            self.below = d.headerBelow and not DFUI_FRAMEPOS.MinimapTopPanel
            local dx = DFUI_FRAMEPOS.Minimap and 0 or math.min(0, (d.mapSize-d.topPanelWidth)/2+30)
            self.buffAnchor:ClearAllPoints()
            if not DFUI_FRAMEPOS.MinimapTopPanel then
                self.topPanel:ClearAllPoints()
                if self.below then
                    self.topPanel:SetPoint("TOP", Minimap, "BOTTOM", dx, -DFUI.MapHeaderGap(d))
                else
                    self.topPanel:SetPoint("BOTTOM", Minimap, "TOP", dx, DFUI.MapHeaderGap(d))
                end
            end
            if self.below then
                self.buffAnchor:SetPoint("TOPLEFT", Minimap, "TOP", dx-d.topPanelWidth/2, math.min(60,30+d.topPanelHeight))
            else
                self.buffAnchor:SetPoint("TOPLEFT", self.topPanel, "TOPLEFT", 0, 0)
            end
            self:PositionBelowMap()
            self:PositionZoneText()
            if DFUI.PositionWear then DFUI.PositionWear() end
        end

        function Setup:Durability()
            self.placeDurability = DurabilityFrame.SetPoint
            DurabilityFrame.SetPoint = function() return end
            DurabilityFrame:SetScale(0.7)
            self.setWear=wearDisplay()
        end

        -- 标准档案也带有任务追踪坐标。下置时只临时避让，不改写档案。
        function DFUI:PositionMapQuestWatch()
            local pos = DFUI_FRAMEPOS.DFUI_questframe
            local base = self.defaultFramePos.DFUI_questframe
            if pos and (pos.point ~= base.point or pos.ox ~= base.ox or pos.oy ~= base.oy) then return end
            local f = Setup.questframe
            f:ClearAllPoints()
            if Setup.dockedBelow then
                f:SetPoint("TOPRIGHT", DurabilityFrame, "BOTTOMRIGHT", 0, -6)
            elseif pos then
                self:ApplyFramePos(f, pos)
            else
                f:SetPoint("LEFT", Minimap, "LEFT", -150, -130)
            end
        end

        function Setup:Questlog()
            self.questframe = CreateFrame("Frame", "DFUI_questframe", UIParent)
            self.questframe:SetPoint("LEFT", Minimap, -150, -130)
            self.questframe:SetWidth(170)
            self.questframe:SetHeight(5)

            QuestWatchFrame:SetParent(self.questframe)
            QuestWatchFrame:SetAllPoints(self.questframe)
            QuestWatchFrame:SetFrameLevel(1)
            QuestWatchFrame.SetPoint = function() end

            DFUI.questframe = self.questframe
        end

        function Setup:LFT()
            if not LFTMinimapButton then return end
            LFTMinimapButton:Hide()
            LFTMinimapButton:ClearAllPoints()
            LFTMinimapButton:SetParent(Minimap)
            LFTMinimapButton:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", 45, 20)
            if LFT_OnQueueEnter and LFT_OnQueueLeave then
                hooksecurefunc("LFT_OnQueueEnter", function()
                    LFTMinimapButton:Show()
                end)
                hooksecurefunc("LFT_OnQueueLeave", function()
                    LFTMinimapButton:Hide()
                end)
            end
        end

        function Setup:EBC()
            -- 微菜单停用或客户端仅有原生入口时，保留小地图按钮。
            if _G.EBC_Minimap and _G.DFUIEBCMicroButton and DFUI.MicroButtonAvailable(8) then
                _G.EBC_Minimap:Hide()
            end
        end

        local PWBInit
        local function TintPWBToggle(r, g, b)
            local button = DFUI.PWBtoggleButton
            if not button then return end
            local normal, highlight = button:GetNormalTexture(), button:GetHighlightTexture()
            if normal then normal:SetVertexColor(r, g, b) end
            if highlight then highlight:SetVertexColor(r, g, b) end
        end

        function Setup:PizzaWorldBuffs()
            if PWBInit then return end
            local currentColorMode = DFUI:GetTempDB("Map", "textColor")
            local updateText
            function PWBInit(color)
                currentColorMode = color and true or false
                if updateText then updateText() end
            end

            local function attach()
                if DFUI.PWBtoggleButton then return true end
                if not PizzaWorldBuffs or not PizzaWorldBuffs.frame
                    or type(PizzaWorldBuffs.frame.updateFrames) ~= "function" then return false end

                local PWB_Panel = _G["DFUI_PWB_Panel"]
                if not PWB_Panel then
                    PWB_Panel = CreateFrame("Frame", "DFUI_PWB_Panel", UIParent)
                    PWB_Panel:SetFrameStrata("MEDIUM")
                    PWB_Panel:SetPoint("TOP", Minimap, "BOTTOM", -0, -45)
                    PWB_Panel:SetWidth(110)
                    PWB_Panel:SetHeight(160)

                    PWB_Panel.bg = PWB_Panel:CreateTexture(nil, "BACKGROUND")
                    PWB_Panel.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
                    PWB_Panel.bg:SetAllPoints()
                    PWB_Panel.bg:SetGradientAlpha("VERTICAL", 0.1, 0.1, 0.1, 0, 0.1, 0.1, 0.1, 0.7)
                end
                DFUI.PWB_Panel = PWB_Panel

                do
                    local CONTROL = {
                        anchor_point = "TOP",
                        anchor_parent = PWB_Panel,
                        anchor_to = "TOP",
                        x_offset = -0,
                        y_offset = -10,

                        font_path = DFUI.Typography.face,
                        font_flags = "OUTLINE",
                        font_custom = 13,
                        font_size = 10,

                        frame_width = 200,
                        frame_height = 20,

                        line_spacing = 0,

                        color_prefix = "|cffffd100",
                        color_suffix = "|cfffff5db",
                        color_header = "|cfffff5db"
                    }

                    local function getCustomText()
                        if currentColorMode then
                            return "|cff99ccffAlliance", "|cffff9999Horde"
                        else
                            return "|cffccccccAlliance", "|cffccccccHorde"
                        end
                    end

                    local PWB_txt1 = _G["DFUICustomBuffText"]
                    if not PWB_txt1 then
                        PWB_txt1 = CreateFrame("Frame", "DFUICustomBuffText", PizzaWorldBuffs.frame)
                        PWB_txt1:SetWidth(CONTROL.frame_width)
                        PWB_txt1:SetHeight(CONTROL.frame_height)
                        PWB_txt1.text = DFUI.Typography.New(PWB_txt1, nil, "MEDIUM", "GameFontWhite")
                        PWB_txt1.text:SetPoint("BOTTOM", 0, 0)
                    end

                    local PWB_txt2 = _G["DFUICustomBuffText2"]
                    if not PWB_txt2 then
                        PWB_txt2 = CreateFrame("Frame", "DFUICustomBuffText2", PizzaWorldBuffs.frame)
                        PWB_txt2:SetWidth(CONTROL.frame_width)
                        PWB_txt2:SetHeight(CONTROL.frame_height)
                        PWB_txt2.text = DFUI.Typography.New(PWB_txt2, nil, "MEDIUM", "GameFontWhite")
                        PWB_txt2.text:SetPoint("BOTTOM", 0, 0)
                    end

                    local PWB_txt3 = _G["DFUICustomBuffText3"]
                    if not PWB_txt3 then
                        PWB_txt3 = CreateFrame("Frame", "DFUICustomBuffText3", PizzaWorldBuffs.frame)
                        PWB_txt3:SetWidth(CONTROL.frame_width)
                        PWB_txt3:SetHeight(CONTROL.frame_height)
                        PWB_txt3.text = DFUI.Typography.New(PWB_txt3, nil, "MEDIUM", "GameFontWhite")
                        PWB_txt3.text:SetPoint(CONTROL.anchor_point, 0, 0)
                    end

                    -- 改色只更新已经创建的文字，不重建按钮、不重复注册挂钩。
                    updateText = function()
                        local allianceText, hordeText = getCustomText()
                        PWB_txt1.text:SetText(allianceText)
                        PWB_txt2.text:SetText(hordeText)
                    end
                    updateText()
                    PWB_txt1.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt2.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt3.text:SetFont(CONTROL.font_path, CONTROL.font_custom, CONTROL.font_flags)
                    PWB_txt3.text:SetText("") -- hack to give us a free space

                    if not PizzaWorldBuffs.frame._dfui_update_hooked then
                        local originalUpdateFrames = PizzaWorldBuffs.frame.updateFrames
                        PizzaWorldBuffs.frame.updateFrames = function(...)
                            originalUpdateFrames(unpack(arg))
                            if not PizzaWorldBuffs.frames then return end

                            local yOffset = 0
                            local frameCount = 0
                            local headerFound = false

                            PizzaWorldBuffs.frame:SetParent(PWB_Panel)
                            PizzaWorldBuffs.frame:ClearAllPoints()
                            PizzaWorldBuffs.frame:SetPoint("TOP", PWB_Panel, "TOP", 0, 0)

                            for i, frame in ipairs(PizzaWorldBuffs.frames) do
                                if frame.frame and frame.frame.text and frame.frame:IsShown() then
                                    if frame.name == "PizzaWorldBuffsHeader" then
                                        headerFound = true

                                        frame.frame:ClearAllPoints()
                                        frame.frame:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        yOffset = yOffset - frame.frame.text:GetHeight() - CONTROL.line_spacing

                                        PWB_txt1:ClearAllPoints()
                                        PWB_txt1:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        PWB_txt1:Show()
                                        yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                    else
                                        frameCount = frameCount + 1

                                        if frameCount == 3 then
                                            PWB_txt2:ClearAllPoints()
                                            PWB_txt2:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                            PWB_txt2:Show()
                                            yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                        end

                                        if frameCount == 5 then
                                            PWB_txt3:ClearAllPoints()
                                            PWB_txt3:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                            PWB_txt3:Show()
                                            yOffset = yOffset - CONTROL.frame_height - CONTROL.line_spacing
                                        end

                                        frame.frame:ClearAllPoints()
                                        frame.frame:SetPoint(CONTROL.anchor_point, CONTROL.anchor_parent, CONTROL.anchor_to, CONTROL.x_offset, CONTROL.y_offset + yOffset)
                                        yOffset = yOffset - frame.frame.text:GetHeight() - CONTROL.line_spacing
                                    end

                                    local text = frame.frame.text:GetText()
                                    if text then
                                        frame.frame.text:SetFont(CONTROL.font_path, CONTROL.font_size, CONTROL.font_flags)

                                        text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
                                        text = string.gsub(text, "|r", "")

                                        if frame.name == "PizzaWorldBuffsHeader" then
                                            text = CONTROL.color_header .. text
                                            frame.frame.text:SetText(text)
                                        else
                                            local colonPos = string.find(text, ":")
                                            if colonPos then
                                                local before = string.sub(text, 1, colonPos-1)
                                                local after = string.sub(text, colonPos)
                                                text = CONTROL.color_prefix .. before .. CONTROL.color_suffix .. after
                                                frame.frame.text:SetText(text)
                                            end
                                        end
                                    end
                                end
                            end
                            if not headerFound then
                                PWB_txt1:Hide()
                                PWB_txt2:Hide()
                                PWB_txt3:Hide()
                            end

                            updateText()
                            local depth=math.max(0,-CONTROL.y_offset-yOffset)
                            if PWB_Panel.dfContentHeight~=depth then
                                PWB_Panel.dfContentHeight=depth
                                if DFUI.WearLayoutChanged then DFUI.WearLayoutChanged() end
                            end
                        end
                        PizzaWorldBuffs.frame._dfui_update_hooked = true
                    end

                    if PizzaWorldBuffs.frames then PizzaWorldBuffs.frame:updateFrames() end
                end

                do
                    local toggleButton = CreateFrame("Button", "DFUI_PWBToggle", UIParent)
                    toggleButton:SetWidth(16)
                    toggleButton:SetHeight(16)
                    toggleButton:SetPoint("TOP", Minimap, "BOTTOM", -1, -15)
                    toggleButton:SetNormalTexture(self.texpath.. "dfui_collector_toggle.tga")
                    toggleButton:GetNormalTexture():SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
                    toggleButton:SetHighlightTexture(self.texpath.. "dfui_collector_toggle.tga")
                    toggleButton:GetHighlightTexture():SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)

                    local panelVisible = DFUI:GetTempDB("Map", "pwbVisible")
                    if panelVisible == false then
                        PWB_Panel:Hide()
                    else
                        PWB_Panel:Show()
                    end

                    toggleButton:SetScript("OnClick", function()
                        if PWB_Panel:IsVisible() then
                            UIFrameFadeOut(PWB_Panel, 0.3, 1, 0)
                            PWB_Panel.fadeInfo.finishedFunc = PWB_Panel.Hide
                            PWB_Panel.fadeInfo.finishedArg1 = PWB_Panel
                            DFUI:SetTempDBNoCallback("Map", "pwbVisible", false)
                        else
                            PWB_Panel:SetAlpha(0)
                            PWB_Panel:Show()
                            UIFrameFadeIn(PWB_Panel, 0.3, 0, 1)
                            DFUI:SetTempDBNoCallback("Map", "pwbVisible", true)
                        end
                    end)

                    DFUI.PWBtoggleButton = toggleButton
                    self:PositionBelowMap()
                    if DFUI.WearLayoutChanged then DFUI.WearLayoutChanged() end
                    local c = DFUI:GetTempDB("Map", "mapColor")
                    local scale = 1 - (DFUI:GetTempDB("Map", "mapDarkMode") or 0)
                    if c then TintPWBToggle(c[1] * scale, c[2] * scale, c[3] * scale) end
                end
                return true
            end

            -- Map 在 PLAYER_ENTERING_WORLD 才启动，VARIABLES_LOADED 已过。
            -- 只等一次可选插件就绪，不依赖改色回调或下一次重载。
            if not attach() then
                local waiter = CreateFrame("Frame")
                waiter:RegisterEvent("ADDON_LOADED")
                waiter:RegisterEvent("PLAYER_ENTERING_WORLD")
                waiter:SetScript("OnEvent", function()
                    if attach() then
                        waiter:UnregisterAllEvents()
                        waiter:SetScript("OnEvent", nil)
                    end
                end)
            end
        end

        -- init setup
        function Setup:Run()
            Setup:HideBlizzard()
            Setup:Minimap()
            Setup:MapToggle()
            Setup:TopPanel()
            Setup:ZoomButtons()
            Setup:Mail()
            Setup:Buffs()
            Setup:Tracker()
            Setup:Durability()
            Setup:Questlog()
            Setup:LFT()
            Setup:EBC()
            Setup:PizzaWorldBuffs()
            DFUI.MapNavigation:Init()
        end

        Setup:Run()

        -- callbacks
        local callbacks = {showWear=Setup.setWear}
        -- NewCallbacks 同步回放。等尺寸和显隐全部就绪后，在本次事件内排版一次。
        local registering = true
        local function resizeHeader()
            if not registering then Setup:SizeHeader() end
        end

        local function CalculateTexOffset(size)
            local minSize, maxSize = 140, 350
            local minOffset, maxOffset = 10, 26

            local offset = minOffset + (size - minSize) * (maxOffset - minOffset) / (maxSize - minSize)
            return offset
        end

        local function tintMap()
            local color = DFUI:GetTempDB("Map", "mapColor")
            local scale = 1 - DFUI:GetTempDB("Map", "mapDarkMode")
            local r, g, b = color[1] * scale, color[2] * scale, color[3] * scale
            local N = DFUI.Tweaks
            N:TintMapTexture(Setup.minimapBorder, r, g, b)
            for _, button in ipairs({MinimapZoomIn, MinimapZoomOut}) do
                N:TintMapTexture(button:GetNormalTexture(), r, g, b, .2)
                N:TintMapTexture(button:GetDisabledTexture(), r, g, b, .2)
                if button.GetPushedTexture then N:TintMapTexture(button:GetPushedTexture(), r, g, b, .2) end
            end
            TintPWBToggle(r, g, b)
        end
        callbacks.mapDarkMode = tintMap
        callbacks.mapColor = tintMap

        local function positionCaps(square, pixel)
            for i,t in ipairs(Setup.caps) do
                local x,y,w,h = DFUI.MapRimCap(i, square, pixel)
                t:ClearAllPoints()
                t:SetPoint("CENTER", Minimap, "CENTER", x, y)
                t:SetWidth(w)
                t:SetHeight(h)
            end
        end

        callbacks.mapSize = function(value)
            Minimap:SetHeight(value)
            Minimap:SetWidth(value)

            local offset = CalculateTexOffset(value)

            Setup.minimapBorder:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -offset, offset)
            Setup.minimapBorder:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", offset, -offset)

            Setup.minimapShadow:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -offset, offset)
            Setup.minimapShadow:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", offset, -offset)

            -- 补片和收放热区沿用 512 单位的边框坐标。
            local pixel = (value + 2 * offset) / 512
            positionCaps(DFUI:GetTempDB("Map", "mapSquare"), pixel)
            MinimapToggleButton:ClearAllPoints()
            MinimapToggleButton:SetPoint("CENTER", Minimap, "TOP", 0, offset - 22 * pixel)
            MinimapToggleButton:SetWidth(96 * pixel)
            MinimapToggleButton:SetHeight(48 * pixel)
            Setup.expandArrow:SetWidth(96 * pixel)
            Setup.expandArrow:SetHeight(96 * pixel)
            resizeHeader()
        end

        callbacks.mapShadow = function(value)
            if value then
                Setup.minimapShadow:Show()
            else
                Setup.minimapShadow:Hide()
            end
        end

        callbacks.alphaShadow = function(value)
            Setup.minimapShadow:SetAlpha(value)
        end

        callbacks.showZoom = function(value)
            if value then
                MinimapZoomIn:Show()
                MinimapZoomOut:Show()
            else
                MinimapZoomIn:Hide()
                MinimapZoomOut:Hide()
            end
        end

        callbacks.scaleZoom = function(value)
            MinimapZoomIn:SetScale(value)
            MinimapZoomOut:SetScale(value)
        end

        callbacks.alphaZoom = function(value)
            MinimapZoomIn:SetAlpha(value)
            MinimapZoomOut:SetAlpha(value)
        end

        callbacks.mapAlpha = function(value)
            Minimap:SetAlpha(value)
            Setup.topPanel:SetAlpha(value)
        end

        callbacks.showTopPanel = function(value)
            if value then Setup.topPanel:Show() else Setup.topPanel:Hide() end
            if not registering then Setup:PositionBelowMap() end
            if value and DFUI:GetTempDB("Map", "mapTime") then
                Setup.updateTimer.tick = 0
                Setup.updateTimer:Show()
            else
                Setup.updateTimer:Hide()
                DFUI.activeScripts['MapTimeScript'] = false
            end
        end

        callbacks.topPanelWidth = resizeHeader
        callbacks.topPanelHeight = callbacks.topPanelWidth
        callbacks.headerBelow = callbacks.topPanelWidth
        callbacks.playerArrow = makePlayerArrow(Setup.texpath.."MinimapArrow.blp")
        callbacks.showPing = makeSignal()
        callbacks.trackWaypoint = function() DFUI.MapNavigation:Refresh() end
        local function updateHeader()
            if not registering then Setup:PositionZoneText() end
        end
        callbacks.zoneTextSize = updateHeader
        callbacks.zoneTextY = updateHeader
        callbacks.zoneTextX = updateHeader
        callbacks.timeSize = updateHeader
        callbacks.timeY = updateHeader
        callbacks.timeX = updateHeader
        callbacks.topPanelFont = updateHeader
        callbacks.timeFormat12h = updateHeader

        callbacks.mapTime = function(value)
            if value then
                Setup.timeFrame:Show()
                Setup.timeText:Show()
            else
                if GameTooltip:IsOwned(Setup.timeFrame) then GameTooltip:Hide() end
                Setup.timeFrame:Hide()
                Setup.timeText:Hide()
            end
            if not registering then callbacks.showTopPanel(DFUI:GetTempDB("Map", "showTopPanel")) end
            updateHeader()
        end

        callbacks.mapSquare = function(value)
            local size = DFUI:GetTempDB("Map", "mapSize")
            positionCaps(value, (size + 2 * CalculateTexOffset(size)) / 512)
            DFUI.PaintMapRim(Setup.minimapBorder, value)
            if value then
                Setup.minimapShadow:SetTexture(Setup.texpath.. "map_dragonflight_square_shadow.tga")
                Minimap:SetMaskTexture("Interface\\BUTTONS\\WHITE8X8")
            else
                Setup.minimapShadow:SetTexture(Setup.texpath.. "uiminimapshadow.tga")
                Minimap:SetMaskTexture("Textures\\MinimapMask")
            end
        end

        callbacks.zoomX = function(value)
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", value, DFUI:GetTempDB("Map", "zoomY"))
        end

        callbacks.zoomY = function(value)
            MinimapZoomIn:ClearAllPoints()
            MinimapZoomIn:SetPoint("TOPLEFT", Minimap, "BOTTOMRIGHT", DFUI:GetTempDB("Map", "zoomX"), value)
        end

        callbacks.textColor = function(value)
            PWBInit(value and true or false)
        end

        callbacks.showSunMoon = function(value)
            if value then
                GameTimeFrame:Show()
            else
                GameTimeFrame:Hide()
            end
        end

        -- execute callbacks
        DFUI:NewCallbacks("Map", callbacks)
        registering = false
        Setup:SizeHeader()

        f:UnregisterEvent("PLAYER_ENTERING_WORLD")
    end)

    -- 追踪按钮由 Frames 统一处理移动和保存，避免普通左键切换时误拖。
    tracker:SetFrameStrata("HIGH")
    tracker:SetWidth(trackerSize)
    tracker:SetHeight(trackerSize)
    tracker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tracker:Hide()

    -- 10.1 Minimap.xml 的 17×17 底板和 13×14 望远镜，保留原有 30×30 热区。
    local trackingArt = DFUI:GetInfoOrCons("tex").."minimap\\tracking.tga"
    local binoculars = DFUI.HUDTextureReady(trackingArt)
    local plate = tracker:CreateTexture(nil, "BACKGROUND")
    if binoculars then
        plate:SetTexture(trackingArt)
        plate:SetTexCoord(1/128,40/128,1/64,39/64)
    else
        plate:SetTexture(0.055,0.045,0.03,0.8)
    end
    plate:SetWidth(17)
    plate:SetHeight(17)
    plate:SetPoint("CENTER", tracker, "CENTER", 0, 0)
    local lens = tracker:CreateTexture(nil, "ARTWORK")
    lens:SetTexture(binoculars and trackingArt or "Interface\\WorldMap\\WorldMap-MagnifyingGlass")
    lens:SetWidth(13)
    lens:SetHeight(14)
    lens:SetPoint("CENTER", plate, "CENTER", 0, 0)

    -- 有追踪效果时仍显示当前技能，以便识别采集、职业和临时追踪。
    local actionTex = DFUI:GetInfoOrCons("tex").."actionbars\\"
    local backing = tracker:CreateTexture(nil, "BACKGROUND")
    backing:SetTexture(0.055, 0.045, 0.03, 1)
    backing:SetPoint("TOPLEFT", tracker, "TOPLEFT", 1, -1)
    backing:SetPoint("BOTTOMRIGHT", tracker, "BOTTOMRIGHT", -1, 1)
    local icon = tracker:CreateTexture(nil, "BORDER")
    icon:SetWidth(22)
    icon:SetHeight(22)
    icon:SetPoint("CENTER", tracker, "CENTER", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = tracker:CreateTexture(nil, "OVERLAY")
    border:SetTexture(actionTex .. "border.blp")
    border:SetAllPoints(tracker)
    border:SetVertexColor(1, 0.86, 0.6)
    local highlight = tracker:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture(actionTex .. "uiactionbariconframehighlight.tga")
    highlight:SetAllPoints(tracker)
    highlight:SetBlendMode("ADD")
    local displayed, repaint
    local glow = mapButtonGlow(tracker)
    local function drawTracking(over, down, open)
        if displayed then
            glow(over, down, open)
        elseif not binoculars then
            lens:SetAlpha((down or open) and .65 or over and 1 or .85)
        elseif down or open then
            lens:SetTexCoord(43/128,75/128,32/64,62/64)
        elseif over then
            lens:SetTexCoord(77/128,107/128,1/64,29/64)
        else
            lens:SetTexCoord(43/128,73/128,1/64,29/64)
        end
    end

    local function setTrackingIcon(image)
        local previous = displayed
        displayed = image
        if image then
            icon:SetTexture(image)
            if previous then return end
            plate:Hide() lens:Hide()
            backing:Show() icon:Show() border:Show()
            highlight:SetAlpha(0.6)
        else
            backing:Hide() icon:Hide() border:Hide()
            highlight:SetAlpha(0)
            glow(false)
            plate:Show() lens:Show()
        end
        repaint()
    end

    local menu = CreateFrame("Frame", "DFUI_TrackBtnMenu", UIParent, "UIDropDownMenuTemplate")
    local spells, byIcon = {}, {}
    local function IconKey(texture)
        if not texture then return nil end
        local key = string.gsub(string.lower(texture), "^.*[\\/]", "")
        return (string.gsub(key, "%.blp$", ""))
    end

    local function ScanTrackingSpells()
        spells, byIcon = {}, {}
        local seen = {}
        for tab = 1, (GetNumSpellTabs() or 0) do
            local _, _, offset, count = GetSpellTabInfo(tab)
            -- A tab may not be populated yet during a world transition.
            if not offset or not count then offset, count = 0, 0 end
            for index = offset + 1, offset + count do
                local name = GetSpellName(index, "spell")
                local def = trackingByName[name]
                if def then
                    local texture = GetSpellTexture(index, "spell")
                    local key = IconKey(texture)
                    if key then
                        if not seen[def] then
                            seen[def] = {name=name, texture=texture, def=def}
                            table.insert(spells, seen[def])
                        end
                        byIcon[key] = seen[def]
                    end
                end
            end
        end
        table.sort(spells, function(a,b) return a.def.order < b.def.order end)
        -- 草药学的两个等级可能使用不同的追踪图标。
        local herbs = seen[trackingByName["Find Herbs"]]
        if herbs then
            byIcon.inv_misc_flower_02, byIcon.inv_misc_herb_03 = herbs, herbs
        end
    end

    -- 物品、任务的追踪没有可施放的技能书条目。保留实际图标，不加入循环。
    local effectNames = {
        racial_dwarf_findtreasure="财宝追踪", spell_nature_moonglow="侦测精灵宝石",
        spell_nature_astralrecal="侦测加兹瑞迪安饰物", ability_ambush="人型生物追踪",
        inv_misc_head_undead_01="侦测亡灵", spell_shadow_summoninfernal="侦测恶魔",
    }
    local function CurrentTracking()
        local texture = GetTrackingTexture()
        local key = IconKey(texture)
        if key and key ~= "" then return byIcon[key], texture, effectNames[key] or "临时追踪" end
    end

    local function CycleLabel(value)
        return DFUI.gui.Settings:DisplayValue("Map","trackCycle",value) or value
    end

    local function CycleMode()
        return DFUI:GetTempDB("Map", "trackCycle") or cycleModes[1]
    end

    local function NextTracking(active)
        local mode = CycleMode()
        local first, after
        for _, spell in ipairs(spells) do
            local def = spell.def
            if mode == cycleModes[1] or (mode == cycleModes[2] and def.group == gather)
                or (mode == cycleModes[3] and def.group == classTrack)
                or (mode == cycleModes[4] and DFUI:GetTempDB("Map", def.option)) then
                if after then return spell end
                first = first or spell
                after = spell == active
            end
        end
        return first
    end

    local function ShowTrackingTip()
        local active, texture, effect = CurrentTracking()
        local name = active and active.name or effect
        GameTooltip:SetOwner(tracker, "ANCHOR_BOTTOMLEFT")
        GameTooltip:SetText(name and (DFUI.L("正在追踪").." · " .. name) or DFUI.L("未开启追踪"))
        local nextSpell = NextTracking(active)
        if nextSpell and nextSpell ~= active then
            GameTooltip:AddLine(DFUI.L("Ctrl + 左键切换至 ") .. nextSpell.name, 1, 1, 1)
        elseif nextSpell then
            GameTooltip:AddLine(DFUI.L("Ctrl + 左键取消追踪"), 1, 1, 1)
        elseif table.getn(spells) > 0 then
            GameTooltip:AddLine(DFUI.L("当前循环为空，左键打开菜单"), 1, 1, 1)
        end
        if table.getn(spells) > 0 then
            GameTooltip:AddLine(DFUI.L("左键或右键选择追踪").." · " .. CycleLabel(CycleMode()), 1, 1, 1)
        end
        if texture then GameTooltip:AddLine(DFUI.L("Shift + 左键取消追踪"), 1, 1, 1) end
        if tracker._dfMovableInit then
            GameTooltip:AddLine(DFUI.L("按 Ctrl + Alt + Shift 进入编辑模式"), 0.8, 0.75, 0.6)
        end
        GameTooltip:Show()
    end

    local function RefreshTracking(rescan)
        local active, texture = CurrentTracking()
        if table.getn(spells) == 0 and not texture then
            if GameTooltip:IsOwned(tracker) then GameTooltip:Hide() end
            tracker:Hide()
            return
        end
        local image = active and active.texture or texture
        local changed = image ~= displayed
        if changed then setTrackingIcon(image) end
        if (changed or rescan) and GameTooltip:IsOwned(tracker) then ShowTrackingTip() end
        if not tracker:IsShown() then tracker:Show() end
    end

    -- The tracker itself can be hidden until the first tracking spell is learned.
    -- Use the existing Map frame for one update, or flush before interaction.
    local pendingScan, leaving
    local function FlushTracking()
        if not pendingScan then return end
        pendingScan = nil
        f:SetScript("OnUpdate", nil)
        ScanTrackingSpells()
        RefreshTracking(true)
    end

    local function SelectTracking(name)
        if leaving then return end
        FlushTracking()
        -- An open menu can outlive its spellbook entries.
        if name then
            local known
            for _, spell in ipairs(spells) do
                if spell.name == name then known = true break end
            end
            if not known then return end
        end
        if name then CastSpellByName(name) else CancelTrackingBuff() end
        RefreshTracking()
    end

    local function SetCycle(mode)
        DFUI.gui.Settings:Shortcut("Map", "trackCycle", mode)
        CloseDropDownMenus()
    end

    local function ToggleCustom(option)
        DFUI:SetTempDB("Map", option, not DFUI:GetTempDB("Map", option))
    end

    local function BuildTrackingMenu(level)
        FlushTracking()
        local mode = CycleMode()
        if level == 2 and UIDROPDOWNMENU_MENU_VALUE == "cycle" then
            for _, value in ipairs(cycleModes) do
                UIDropDownMenu_AddButton({text=CycleLabel(value), checked=value==mode, arg1=value, func=SetCycle}, 2)
            end
            return
        end

        local active, texture, effect = CurrentTracking()
        local custom = level == 2 and UIDROPDOWNMENU_MENU_VALUE == "custom"
        if not custom and texture and not active then
            UIDropDownMenu_AddButton({text=DFUI.L("正在追踪").." · "..DFUI.L(effect), isTitle=1, notCheckable=1})
        end
        local group
        for _, spell in ipairs(spells) do
            if group ~= spell.def.group then
                group = spell.def.group
                UIDropDownMenu_AddButton({text=DFUI.L(group), isTitle=1, notCheckable=1}, level)
            end
            local row = {text=spell.name, icon=spell.texture, tCoordLeft=0.08, tCoordRight=0.92,
                tCoordTop=0.08, tCoordBottom=0.92}
            if custom then
                row.arg1, row.func, row.keepShownOnClick = spell.def.option, ToggleCustom, 1
                row.checked = DFUI:GetTempDB("Map", spell.def.option)
            else
                row.arg1, row.func = spell.name, SelectTracking
                row.checked = spell == active
                if row.checked then row.text = "|cffffd46b"..spell.name.."|r" end
            end
            UIDropDownMenu_AddButton(row, level)
        end
        if custom then return end
        if table.getn(spells) > 0 then
            UIDropDownMenu_AddButton({text=DFUI.L("Ctrl + 左键循环").." · "..CycleLabel(mode), value="cycle", hasArrow=1, notCheckable=1})
            if mode == cycleModes[4] then
                UIDropDownMenu_AddButton({text=DFUI.L("编辑自定义列表"), value="custom", hasArrow=1, notCheckable=1})
            end
        end
        UIDropDownMenu_AddButton({
            text=DFUI.L("取消追踪"), notCheckable=1, disabled=not texture, func=SelectTracking,
        })
    end

    local function OpenTrackingMenu()
        if leaving then return end
        FlushTracking()
        if table.getn(spells) == 0 and not GetTrackingTexture() then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00没有可用的追踪技能。|r")
            return
        end
        GameTooltip:Hide()
        if not menu.initialize then UIDropDownMenu_Initialize(menu, BuildTrackingMenu, "MENU") end
        ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
    end

    tracker:SetScript("OnClick", function()
        if leaving then return end
        local button = arg1
        FlushTracking()
        if button == "RightButton" then
            OpenTrackingMenu()
        elseif button == "LeftButton" then
            local active, texture = CurrentTracking()
            if IsShiftKeyDown() then
                if not IsControlKeyDown() and not IsAltKeyDown() and texture then SelectTracking(nil) end
                return
            end
            if not IsControlKeyDown() or IsAltKeyDown() then return OpenTrackingMenu() end
            local nextSpell = NextTracking(active)
            if not nextSpell then
                OpenTrackingMenu()
            elseif nextSpell == active then
                SelectTracking(nil)
            else
                SelectTracking(nextSpell.name)
            end
        end
    end)
    tracker:SetScript("OnEnter", function()
        if leaving then return end
        FlushTracking()
        if tracker:IsShown() then ShowTrackingTip() end
    end)
    tracker:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local showMenuState
    showMenuState, repaint = mapButtonState(tracker, drawTracking)
    setTrackingIcon(nil)
    if DropDownList1 then
        HookScript(DropDownList1, "OnShow", function()
            showMenuState(UIDROPDOWNMENU_OPEN_MENU == menu:GetName())
        end)
        HookScript(DropDownList1, "OnHide", function() showMenuState(false) end)
    end
    tracker:RegisterEvent("PLAYER_ENTERING_WORLD")
    tracker:RegisterEvent("PLAYER_LEAVING_WORLD")
    tracker:RegisterEvent("SPELLS_CHANGED")
    tracker:RegisterEvent("LEARNED_SPELL_IN_TAB")
    tracker:RegisterEvent("PLAYER_AURAS_CHANGED")
    tracker:RegisterEvent("MINIMAP_UPDATE_TRACKING")
    tracker:SetScript("OnEvent", function()
        if event == "PLAYER_LEAVING_WORLD" then
            leaving, pendingScan = true, nil
            f:SetScript("OnUpdate", nil)
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then leaving = nil end
        if leaving or pendingScan then return end
        if event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
            pendingScan = true
            f:SetScript("OnUpdate", FlushTracking)
        else
            RefreshTracking()
        end
    end)
    DFUI.Tweaks:Login(function()
        DFUI.Tweaks:RegisterCommand("/track","DFUITRACK",OpenTrackingMenu,true)
    end)
    initialized=true
end)
