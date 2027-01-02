setfenv(1, DFUI:GetEnv())

local scriptTypes = {
    "OnShow", "OnHide", "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp",
    "OnClick", "OnDoubleClick", "OnDragStart", "OnDragStop", "OnUpdate",
    "OnEvent", "OnLoad", "OnSizeChanged", "OnValueChanged"
}

function KillFrame(frame)
    if not frame then return end

    if frame.UnregisterAllEvents then
        frame:UnregisterAllEvents()
    end

    if frame.Hide then
        frame:Hide()
    end

    if frame.GetScript and frame.SetScript then
        for _, scriptType in ipairs(scriptTypes) do
            -- The client rejects unsupported script types. Read each only once.
            local ok, script = pcall(frame.GetScript, frame, scriptType)
            if ok and script then frame:SetScript(scriptType, nil) end
        end
    end

    if frame.SetParent then
        frame:SetParent(UIParent)
    end

    if frame.ClearAllPoints then
        frame:ClearAllPoints()
    end

    if frame.SetAlpha then
        frame:SetAlpha(0)
    end

    if frame.EnableMouse then
        frame:EnableMouse(false)
    end

    if frame.EnableKeyboard then
        frame:EnableKeyboard(false)
    end
end

-- 软隐藏：透明 + 移出屏幕 + 禁交互，但【不 Hide、不清事件/脚本】，
-- 使 frame 继续活在 UIPanel 系统中（用于让自定义面板复用原生 frame 的 UIPanel 互斥）。
function SoftHideFrame(frame)
    if not frame then return end
    frame:SetAlpha(0)
    frame:EnableMouse(false)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10000, 10000)
end

-- A nil result is ambiguous on 1.12. Only accept a readback of the same
-- asset. Some clients change slash direction and case, or omit the suffix.
local function textureKey(path)
    return (string.gsub(string.lower(path),"\\","/"))
end
function DFUI.TrySetTexture(region, path)
    local ok = region:SetTexture(path)
    if ok ~= nil then return ok and ok ~= 0 end
    local read = region:GetTexture()
    if type(read) ~= "string" or type(path) ~= "string" then return false end
    if read == path then return true end
    local a,b = textureKey(read),textureKey(path)
    return a==b or a..".blp"==b or a..".tga"==b
end

-- 1.12 的 /reload 能看到新 Lua，但文件索引可能仍停留在启动时。
-- 只用隐藏区域试读，避免失败时原生贴图沿用新尺寸、方向或裁片。
local hudFiles,hudProbe={},nil
function DFUI.HUDTextureReady(path)
    if hudFiles[path]~=nil then return hudFiles[path] end
    if not hudProbe then
        hudProbe=UIParent:CreateTexture(nil,"BACKGROUND")
        hudProbe:Hide()
    end
    local ok=DFUI.TrySetTexture(hudProbe,path)
    hudProbe:SetTexture(nil)
    hudFiles[path]=ok
    return ok
end

-- Preserve the stock icons, portraits, check marks and status bars in skinned panels.
function DFUI.tools.HideBlizzardTextures(frame)
    if not frame then return end
    local regions = {frame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region:GetObjectType() == "Texture" then
            local name = region:GetName()
            local texture = region:GetTexture()
            local skip = false
            if name then
                if string.find(name, "Icon") or string.find(name, "Portrait") or string.find(name, "Check") or string.find(name, "Highlight") then
                    skip = true
                end
            end
            if texture and (string.find(texture, "Icon") or string.find(texture, "Portrait") or string.find(texture, "StatusBar")) then
                skip = true
            end
            if not skip then
                region:Hide()
            end
        end
    end
end

function HideFrameTextures(frame)
    local regions = {frame:GetRegions()}
    for _, region in ipairs(regions) do
        if region:GetObjectType() == "Texture" then
            region:Hide()
        end
    end
end

function AbbreviateName(name, font)
    return DFUI.TruncateToWidth(name or "无目标", 60, font)
end

-- 面板打开时恢复默认位置（由原生 ShowUIPanel 系统处理左侧堆叠）
-- 保留函数签名，避免调用处报错；原生面板无需额外干预
function CenterFrame(frame)
    -- no-op: 让 ShowUIPanel 的原生定位生效
end

-- 给深色背景上的控件添加描边（仅边框，无背景）
function AddSubBorder(parent, frame, inset)
    inset = inset or 0
    local border = CreateFrame("Frame", nil, parent)
    border:SetPoint("TOPLEFT", frame, "TOPLEFT", -inset, inset)
    border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", inset, -inset)
    border:SetFrameLevel(frame:GetFrameLevel() + 1)
    border:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
    })
    border:SetBackdropBorderColor(0.6, 0.55, 0.5, 1)
    return border
end

HookScript = function(f, script, func)
    local prev = f:GetScript(script)
    f:SetScript(script, function(a1,a2,a3,a4,a5,a6,a7,a8,a9)
    if prev then prev(a1,a2,a3,a4,a5,a6,a7,a8,a9) end
        func(a1,a2,a3,a4,a5,a6,a7,a8,a9)
    end)
end

-- Never move the owners or store temporary avoidance coordinates in a player's
-- layout. An automatic bag can reserve the target slot even before acquisition.
function DFUI.HUDBounds(f,includeHidden)
    if not f or not f.IsVisible or (not includeHidden and not f:IsVisible()) or not f.GetLeft or not f.GetBottom
        or not f.GetEffectiveScale or not f.GetWidth or not f.GetHeight then return end
    local x,y=f:GetLeft(),f:GetBottom()
    if not x or not y then return end
    local w,h=f:GetWidth(),f:GetHeight()
    if not w or not h or w<=0 or h<=0 then return end
    local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return x*scale,y*scale,(x+w)*scale,(y+h)*scale
end
local function reserve(boxes,f)
    local l,b,r,t=DFUI.HUDBounds(f)
    if not l then return end
    if f==DFUI.PWB_Panel and f.dfContentHeight then
        b=math.min(b,t-f.dfContentHeight*f:GetEffectiveScale()/UIParent:GetEffectiveScale())
    end
    local i=boxes.n+1
    local box=boxes[i] or {}
    box.l,box.b,box.r,box.t=l,b,r,t
    boxes[i],boxes.n=box,i
end
function DFUI.HUDReservations(boxes,profiler,watch)
    boxes.n=0
    reserve(boxes,DFUIRaidFrame)
    reserve(boxes,DFUIPartyGrid)
    reserve(boxes,DFUI.Raid and DFUI.Raid.toggle)
    for i=1,NUM_CHAT_WINDOWS or 10 do
        reserve(boxes,_G["ChatFrame"..i])
        reserve(boxes,_G["ChatFrame"..i.."Tab"])
    end
    reserve(boxes,ChatFrameEditBox)
    reserve(boxes,DFUI.ChatDock and DFUI.ChatDock.rail)
    reserve(boxes,DFUI.ChatDock and DFUI.ChatDock.holder)
    reserve(boxes,PlayerFrame) reserve(boxes,TargetFrame)
    reserve(boxes,DFUIFocusFrame) reserve(boxes,DFUIAssistAttackBar)
    reserve(boxes,DFUI.castbar) reserve(boxes,DFUI.mainBar)
    reserve(boxes,MultiBarRight) reserve(boxes,MultiBarLeft)
    reserve(boxes,Minimap) reserve(boxes,DurabilityFrame)
    reserve(boxes,DFUI_TrackBtn) reserve(boxes,MiniMapMailFrame)
    reserve(boxes,DFUI.topPanel) reserve(boxes,DFUI_BuffBar_Buffs)
    reserve(boxes,DFUI.PWBtoggleButton) reserve(boxes,DFUI.PWB_Panel)
    reserve(boxes,DFUI.questframe) reserve(boxes,QuestWatchFrame)
    -- The anchor can be only five units high. Include the visible, clipped list.
    local tracker=QuestWatchFrame and QuestWatchFrame.dfTracker
    reserve(boxes,tracker) reserve(boxes,tracker and tracker.view)
    reserve(boxes,QuestTimerFrame)
    if DFUI.MapQuestCompat and DFUI.MapQuestCompat.Tracker then reserve(boxes,DFUI.MapQuestCompat.Tracker()) end
    if profiler or watch then reserve(boxes,DFUIWear) end
    if not profiler then reserve(boxes,DFUIProfiler) end
    if watch then
        reserve(boxes,DFUI_BuffBar_Debuffs) reserve(boxes,DFUI_BuffBar_Weapons)
        reserve(boxes,DFUI_ProfessionFrame) reserve(boxes,MerchantFrame)
        reserve(boxes,DFUI.recipeTrackerFrame) reserve(boxes,PetFrame) reserve(boxes,TargetofTargetFrame)
        reserve(boxes,DFUI_MeterWindow1) reserve(boxes,DFUI_MeterWindow2)
        reserve(boxes,MultiBarBottomLeft) reserve(boxes,MultiBarBottomRight)
        reserve(boxes,DFUI.targetCastbar)
        for i=1,4 do reserve(boxes,_G["PartyMemberFrame"..i]) end
    end
end
function DFUI.HUDFree(boxes,x,y,w,h,sw,sh,pad)
    if x<pad or x+w>sw-pad or y<pad or y+h>sh-pad then return false end
    for i=1,boxes.n do
        local b=boxes[i]
        if x<b.r+pad and x+w>b.l-pad and y<b.t+pad and y+h>b.b-pad then return false end
    end
    return true
end

-- Hiding a frame can preempt OnDragStop. A late release must be harmless.
function DFUI.SetPanelDrag(frame,handle,onStop)
    handle=handle or frame
    local moving
    local function stop()
        if not moving then return end
        moving=nil
        -- 1.12 松手时可能切换到最近的屏幕边，先保留玩家看到的落点。
        local x,y=frame:GetLeft(),frame:GetTop()
        frame:StopMovingOrSizing()
        if onStop then
            onStop(frame,x,y)
        elseif x and y and (frame:GetLeft()~=x or frame:GetTop()~=y) then
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x,y)
        end
    end
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",function()
        if moving then return end
        moving,frame.dfMoved=true,true
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop",stop)
    HookScript(frame,"OnHide",stop)
end

-- Handle Alt links without first picking up the item (or buying it back).
function DFUI.HandleAltItemLink(button,link)
    if button=="LeftButton" and link and ChatFrameEditBox and ChatFrameEditBox:IsVisible()
        and DFUI.Assist and DFUI.Assist.InsertEnUS and DFUI.Assist:IsEnabled("linkItemEnUS") then
        DFUI.Assist.InsertEnUS(link,true)
    end
end

-- Recycled buttons can change targets between mouse-down and release.
-- Keep native/programmatic clicks that did not begin with a mouse press.
function DFUI.GuardPanelPress(button, identity)
    local held,last
    local function capture() return {identity(button)} end
    local function read()
        local ok,values=pcall(capture)
        if ok then return values end
        DFUI:ReportError("Panel/press",values)
        return false
    end
    HookScript(button,"OnMouseDown",function()
        if not held then held={} end
        last=arg1 or "LeftButton"
        held[last]=false
        held[last]=read()
    end)
    HookScript(button,"OnHide",function()
        if held then for key in pairs(held) do held[key]=false end end
    end)
    local function wrap(script)
        local original=button:GetScript(script)
        if not original then return end
        button:SetScript(script,function(...)
            local key=arg1 or last or "LeftButton"
            local press=held and held[key]
            -- A rejected drag may still be followed by a release on this button.
            if press~=nil then
                if script=="OnDragStart" then held[key]=false else held[key]=nil end
                if not press or not button:IsVisible() then return end
                local current=read()
                if not current then return end
                for k,v in pairs(press) do if current[k]~=v then return end end
                for k,v in pairs(current) do if press[k]~=v then return end end
            end
            return original(unpack(arg))
        end)
    end
    wrap("OnClick")
    wrap("OnDoubleClick")
    wrap("OnDragStart")
end

-- Unit buttons also accept simultaneous mouse buttons (Clique). Remember each
-- press independently and leave keyboard / programmatic clicks on the old path.
function DFUI.GuardUnitPress(button,resolve)
    local original=button:GetScript("OnClick")
    if not original then return end
    local held={}
    local function cancel()
        for key in pairs(held) do held[key]=false end
    end
    local function binding()
        local unit=resolve(button)
        local name=unit and UnitExists(unit) and UnitName(unit)
        if name and name~="" then return unit,name,DFUI_Libs.libunitscan:Guid(unit) end
    end
    local function read()
        local ok,unit,name,guid=pcall(binding)
        if ok then return unit,name,guid end
        DFUI:ReportError("Unit/press",unit)
    end
    HookScript(button,"OnMouseDown",function()
        local key=arg1 or "LeftButton"
        held[key]=false
        local unit,name,guid=read()
        if unit then held[key]={unit=unit,name=name,guid=guid} end
    end)
    HookScript(button,"OnHide",cancel)
    button:SetScript("OnClick",function(...)
        local key=arg1 or "LeftButton"
        local press=held[key]
        if press~=nil then
            held[key]=nil
            local unit,name,guid
            if press and button:IsVisible() then unit,name,guid=read() end
            if not press or not unit or unit~=press.unit or name~=press.name or guid~=press.guid then
                -- Cancelling a pending spell never acts on the replacement unit.
                if key=="RightButton" and SpellIsTargeting() then SpellStopTargeting() end
                return
            end
        end
        return original(unpack(arg))
    end)
    return cancel
end

-- Lua 5.0 packs varargs with arg.n, including trailing nils. Only protect
-- the DFUI observer: native errors and the complete return tuple propagate.
function hooksecurefunc(name, func, append, obj)
    obj = obj or _G
    local original = obj[name]
    if type(original) ~= "function" or type(func) ~= "function" then return end
    local link = DFUI.hooks[original]
    append = append and true or false
    while link do
        if link.func == func and link.append == append then return end
        link = DFUI.hooks[link.old]
    end
    local function observe(args)
        local ok, err = pcall(func, unpack(args))
        if not ok then DFUI:ReportError(name, err) end
    end
    local function after(args, ...)
        observe(args)
        return unpack(arg)
    end
    local function wrapper(...)
        if append then return after(arg, original(unpack(arg))) end
        observe(arg)
        return original(unpack(arg))
    end
    DFUI.hooks[wrapper] = {old=original, func=func, append=append}
    obj[name] = wrapper
end

function HookAddonOrVariable(addon, func)
    local lurker = CreateFrame("Frame", nil)
    lurker.func = func
    lurker:RegisterEvent("ADDON_LOADED")
    lurker:RegisterEvent("VARIABLES_LOADED")
    lurker:RegisterEvent("PLAYER_ENTERING_WORLD")
    lurker:SetScript("OnEvent",function()
        -- only run when config is available
        if event == "ADDON_LOADED" and not this.foundConfig then
            return
        elseif event == "VARIABLES_LOADED" then
            this.foundConfig = true
        end

        if IsAddOnLoaded(addon) or _G[addon] then
            this:func()
            this:UnregisterAllEvents()
        end
    end)
end

function HookUnitData(unit, func)
    local lurker = CreateFrame("Frame", nil)
    lurker.func = func
    lurker:RegisterEvent("ADDON_LOADED")
    lurker:RegisterEvent("VARIABLES_LOADED")
    lurker:RegisterEvent("PLAYER_ENTERING_WORLD")
    lurker:SetScript("OnEvent", function()
        if event == "ADDON_LOADED" and not this.foundConfig then
            return
        elseif event == "VARIABLES_LOADED" then
            this.foundConfig = true
        end

        if UnitHealth(unit) > 0 then
            this:func()
            this:UnregisterAllEvents()
        end
    end)
end

-- Font name → path lookup table (shared across all modules)
local FONT_BASE = DFUI:GetInfoOrCons("font")
DFUI_FONT_PATHS = {
    ["FRIZQT__.TTF"]         = "Fonts\\FRIZQT__.TTF",
    ["Expressway"]           = FONT_BASE .. "Expressway.ttf",
    ["Homespun"]             = FONT_BASE .. "Homespun.ttf",
    ["Hooge"]                = FONT_BASE .. "Hooge.ttf",
    ["Myriad-Pro"]           = FONT_BASE .. "Myriad-Pro.ttf",
    ["Prototype"]            = FONT_BASE .. "Prototype.ttf",
    ["PT-Sans-Narrow-Bold"]  = FONT_BASE .. "PT-Sans-Narrow-Bold.ttf",
    ["PT-Sans-Narrow-Regular"] = FONT_BASE .. "PT-Sans-Narrow-Regular.ttf",
    ["RobotoMono"]           = FONT_BASE .. "RobotoMono.ttf",
    ["BigNoodleTitling"]     = FONT_BASE .. "BigNoodleTitling.ttf",
    ["Continuum"]            = FONT_BASE .. "Continuum.ttf",
    ["DieDieDie"]            = FONT_BASE .. "DieDieDie.ttf",
}

-- 汉化配置页即使在英文客户端也包含中文。只过滤显示列表，不改旧档或导入枚举。
local chineseFonts = {["FRIZQT__.TTF"]=true, Prototype=true, BigNoodleTitling=true}
local textFonts = {globalFont=true, castFont=true, frameFont=true, topPanelFont=true, hotkeyFont=true, barFont=true}
local function chineseLocale(locale)
    return locale == "zhCN" or locale == "zhTW"
end

local function needsChinese(key)
    return key == "globalFont" or chineseLocale(GetLocale())
end

local function resolvedFont(value, key)
    if textFonts[key] and needsChinese(key) and not chineseFonts[value] then
        return "BigNoodleTitling"
    end
    return value
end

-- Keep each dropdown independent, including legacy IDs used by saved profiles.
function DFUI.tools.FontOptions()
    return {
        "FRIZQT__.TTF", "Expressway", "Homespun", "Hooge", "Myriad-Pro", "Prototype",
        "PT-Sans-Narrow-Bold", "PT-Sans-Narrow-Regular", "RobotoMono", "BigNoodleTitling", "Continuum", "DieDieDie"
    }
end

-- Two bundled files are byte-identical. Collapse only the menu, not old IDs.
function DFUI.tools.FontChoice(value, key)
    if not textFonts[key] then return value end
    local name = resolvedFont(value, key)
    return name == "Prototype" and "BigNoodleTitling" or name
end

function DFUI.tools.FontChoices(items, key)
    if not textFonts[key] then return items end
    local result = {}
    local chinese = needsChinese(key)
    for _, v in ipairs(items) do
        if v ~= "Prototype" and (not chinese or chineseFonts[v]) then table.insert(result, v) end
    end
    return result
end

-- 随附的含中文字体没有韩文和俄文字形，这两种语言的客户端改用客户端自己的字体。
local bundledGaps = {koKR=true, ruRU=true}
local function fontPathForLocale(fontName, fallback, locale)
    if chineseLocale(locale) and DFUI_FONT_PATHS[fontName] and not chineseFonts[fontName] then
        fontName = "BigNoodleTitling"
    end
    if bundledGaps[locale] and (fontName == "BigNoodleTitling" or fontName == "Prototype") then
        return STANDARD_TEXT_FONT or DFUI_FONT_PATHS["FRIZQT__.TTF"]
    end
    return DFUI_FONT_PATHS[fontName] or fallback or "Fonts\\FRIZQT__.TTF"
end

function GetFontPath(fontName, fallback)
    return fontPathForLocale(fontName, fallback, GetLocale())
end

-- The two bundled aliases omit Traditional Chinese glyphs. Let the native
-- zhTW client supply its face for UI text only. Keep all stored IDs and
-- independent combat/module choices intact.
local function effectiveFont(value,key)
    local id=resolvedFont(value,key)
    local locale=GetLocale()
    if key=="globalFont" and locale=="zhTW" and (id=="BigNoodleTitling" or id=="Prototype")
        and type(STANDARD_TEXT_FONT)=="string" and STANDARD_TEXT_FONT~="" then
        return STANDARD_TEXT_FONT
    end
    return fontPathForLocale(id,nil,locale)
end
function DFUI.tools.FontNote(value, key)
    if not textFonts[key] then return end
    return "配置选项  " .. tostring(value) .. "\n生效文件  " .. effectiveFont(value,key)
        .. "\n随附的 Prototype 与 BigNoodleTitling 字形相同，合并显示。"
end

local guiFonts = setmetatable({}, {__mode="k"})
function DFUI.tools.GUIFont()
    local value = DFUI:GetTempDB("GUI-Dragonflight", "globalFont")
    return effectiveFont(value, "globalFont")
end

function DFUI.tools.TrackFont(fs)
    guiFonts[fs] = true
    return fs
end

function DFUI.tools.UntrackFont(fs)
    guiFonts[fs] = nil
end

function DFUI.tools.RefreshFonts()
    local font = DFUI.tools.GUIFont()
    for fs in pairs(guiFonts) do
        local old, size, flags = fs:GetFont()
        if size and old ~= font then fs:SetFont(font, size, flags or "") end
    end
end

-- Shared power type → color mapping (0=Mana, 1=Rage, 2=Focus, 3=Energy)
DFUI_POWER_COLORS = {
    [0] = {0, 0, 1},     -- Mana - blue
    [1] = {1, 0, 0},     -- Rage - red
    [2] = {1, 1, 0},     -- Focus - yellow
    [3] = {1, 1, 0},     -- Energy - yellow
}

function GetPowerColor(powerType)
    local c = DFUI_POWER_COLORS[powerType]
    if c then return c[1], c[2], c[3] end
    return 0, 0, 1
end

-- 遍历天赋树找到指定天赋, 扫其 tooltip 描述抠出第 percentIndex 个 "N%", 返回 N (未点/找不到 = 0)
-- 1.12 的 buff/法术 tooltip 数值由本地 Spell.dbc 基础值生成, 天赋加成不反映、服务器也不下发,
-- 所以任何"含天赋的真实数值"都得靠现场解析天赋描述换算(免硬编码, Turtle 改数值也跟得上)。
-- 当前等级描述完整排在"下一等级"之前, 按序计数不会串到下一等级段。
-- 注: modules/unit/auras.lua 内有一份同逻辑的 local 实现(服务于 tooltip 换算), 那边在验证中未动;
--     新代码一律走这里, 后续可把 auras 那份收敛过来。
function DFUI.GetTalentBonusPercent(talentName, percentIndex, scannerName)
    percentIndex = percentIndex or 1
    for tab = 1, GetNumTalentTabs() do
        for i = 1, GetNumTalents(tab) do
            local tname, _, _, _, rank = GetTalentInfo(tab, i)
            if tname == talentName then
                if not rank or rank <= 0 then return 0 end
                local scanner = DFUI_Libs and DFUI_Libs.libtipscan
                    and DFUI_Libs.libtipscan:GetScanner(scannerName or "dfui_talent_pct")
                if not scanner then return 0 end
                scanner:SetTalent(tab, i)
                local seen = 0
                for line = 2, 10 do
                    local text = scanner:GetLine(line)
                    if text then
                        local init = 1
                        while true do
                            local _, e, p = string.find(text, "(%d+)%%", init)
                            if not p then break end
                            seen = seen + 1
                            if seen >= percentIndex then return tonumber(p) end
                            init = e + 1
                        end
                    end
                end
                return 0
            end
        end
    end
    return 0
end

-- The 1.12 client ships a single atlas for both the marker wheel and raid cells.
function DFUI.SetRaidMark(icon,index)
    icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    if SetRaidTargetIconTexture then
        SetRaidTargetIconTexture(icon,index)
    else
        local x,y=math.mod(index-1,4)/4,math.floor((index-1)/4)/4
        icon:SetTexCoord(x,x+.25,y,y+.25)
    end
end

-- Shared class icon TexCoord table
DFUI_CLASS_ICON_COORDS = {
    WARRIOR = {0, 0.25, 0, 0.25},
    MAGE = {0.25, 0.49609375, 0, 0.25},
    ROGUE = {0.49609375, 0.7421875, 0, 0.25},
    DRUID = {0.7421875, 0.98828125, 0, 0.25},
    HUNTER = {0, 0.25, 0.25, 0.5},
    SHAMAN = {0.25, 0.49609375, 0.25, 0.5},
    PRIEST = {0.49609375, 0.7421875, 0.25, 0.5},
    WARLOCK = {0.7421875, 0.98828125, 0.25, 0.5},
    PALADIN = {0, 0.25, 0.5, 0.75},
}

-- 仅用于自绘面板的操作说明。技能、物品和天赋详情保留客户端的原生提示。
function DFUI.tools.ShowPanelTip(owner, anchor, title, body, action, note)
    GameTooltip:SetOwner(owner, anchor)
    GameTooltip:SetText(title, 1, .82, 0)
    if body then GameTooltip:AddLine(body, 1, 1, 1, 1) end
    if action then GameTooltip:AddLine(action, 1, .83, .42, 1) end
    if note then GameTooltip:AddLine(note, .78, .74, .65, 1) end
    GameTooltip:Show()
end

function DFUI.tools.LeavePanelTip()
    if GameTooltip and GameTooltip:IsOwned(this) then GameTooltip:Hide() end
end

-- Owner-local information buttons. Only the pinned copy owns a separate frame.
do
    local T, pin = DFUI.tools
    local function position(b)
        local scale=(b:GetEffectiveScale() or 1)/(UIParent:GetEffectiveScale() or 1)
        return (b:GetLeft() or 0)*scale,(b:GetBottom() or 0)*scale,scale
    end
    function T.CloseHelp(owner)
        if pin and pin.owner and (not owner or pin.owner==owner) then
            if _G.ToggleGameMenu==pin.escape then _G.ToggleGameMenu=pin.previous end
            pin.owner,pin.previous,pin.escape=nil,nil,nil
            pin:Hide()
            return true
        end
    end
    local function content(b)
        if b.provider then return b.provider() end
        return b.heading,b.body
    end
    local function enter()
        if pin and pin.owner==this then return end
        local title,body=content(this)
        if not body then return end
        local x=position(this)
        T.ShowPanelTip(this,x+355>(UIParent:GetWidth() or 0) and "ANCHOR_LEFT" or "ANCHOR_RIGHT",title,body)
    end
    local function popupOpen()
        for i=1,(STATICPOPUP_NUMDIALOGS or 4) do
            local f=_G["StaticPopup"..i]
            if f and f:IsVisible() then return true end
        end
    end
    local function toggle()
        local b=this
        T.LeavePanelTip()
        if pin and pin.owner==b then T.CloseHelp() return end
        T.CloseHelp()
        local title,body=content(b)
        if not body then return end
        if popupOpen() or (T.DropDownOpen and T.DropDownOpen()) then return end
        if not pin then
            pin=CreateFrame("Frame",nil,UIParent)
            pin:SetFrameStrata("TOOLTIP")
            pin:EnableMouse(false)
            pin:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14,
                insets={left=3,right=3,top=3,bottom=3}})
            pin:SetBackdropColor(.04,.045,.055,.98)
            pin:SetBackdropBorderColor(.88,.69,.39,1)
            pin:SetWidth(312)
            pin.text=pin:CreateFontString(nil,"OVERLAY")
            DFUI.Typography.Apply(pin.text,"body")
            pin.text:SetWidth(264)
            local close=CreateFrame("Button",nil,pin)
            close:SetWidth(24) close:SetHeight(24)
            close:SetPoint("TOPRIGHT",pin,"TOPRIGHT",-5,-5)
            close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
            close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
            close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight","ADD")
            close:SetScript("OnClick",function() T.CloseHelp() end)
            pin.close=close
            pin.text:SetJustifyH("LEFT")
            pin.text:SetPoint("TOPLEFT",pin,"TOPLEFT",13,-12)
            pin:SetScript("OnUpdate",function()
                local owner=pin.owner
                if not owner then return end
                local x,y,scale=position(owner)
                if x~=pin.x0 or y~=pin.y0 or scale~=pin.scale0 or popupOpen() or (T.DropDownOpen and T.DropDownOpen()) then
                    T.CloseHelp()
                end
            end)
        end
        local x,y,scale=position(b)
        pin.owner,pin.x0,pin.y0,pin.scale0=b,x,y,scale
        pin.text:SetText("|cffffd46b"..title.."|r\n"..body)
        local h=math.max(54,(pin.text:GetHeight() or 0)+24)
        pin:SetHeight(h)
        pin:ClearAllPoints()
        local w=UIParent:GetWidth() or 0
        local left=x+24*scale+6
        if left+312>w then left=x-318 end
        pin:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",math.max(0,math.min(w-312,left)),
            math.max(0,math.min((UIParent:GetHeight() or 0)-h,y+12*scale-h/2)))
        local prior=_G.ToggleGameMenu
        -- clicked 为真表示点了主菜单按钮，关掉提示后照常交给主菜单
        local function escape(clicked)
            if pin.owner and pin.escape==escape then
                T.CloseHelp()
                if not clicked and not popupOpen() then return end
            end
            if prior then return prior(clicked) end
        end
        pin.previous,pin.escape=prior,escape
        _G.ToggleGameMenu=escape
        pin:Show()
    end
    function T.HelpButton(parent,title,body,kind)
        local b=CreateFrame("Button",nil,parent)
        b:SetWidth(24) b:SetHeight(24)
        b:SetFrameLevel((parent:GetFrameLevel() or 0)+5)
        local function art(layer)
            local t=b:CreateTexture(nil,layer)
            local base=DFUI:GetInfoOrCons("tex")
            local large=kind=="page" or kind=="tutorial"
            if kind=="tutorial" then
                if not DFUI.TrySetTexture(t,base.."gui\\editmode\\tutorial-i") then
                    t:SetTexture(base.."ui\\help-page")
                end
            else
                t:SetTexture(base.."ui\\help-"..(kind or "info"))
            end
            t:SetWidth(large and 46 or 16)
            t:SetHeight(large and 46 or kind=="warning" and 14 or 16)
            return t
        end
        local icon,glow=art(kind=="tutorial" and "BACKGROUND" or "ARTWORK"),art("HIGHLIGHT")
        if kind=="tutorial" then
            local ring=b:CreateTexture(nil,"BORDER")
            if not DFUI.TrySetTexture(ring,DFUI:GetInfoOrCons("tex").."gui\\editmode\\tutorial-ring") then
                ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
            end
            ring:SetWidth(64) ring:SetHeight(64)
            ring:SetPoint("CENTER",b,"CENTER",12,-13)
            b.tutorialRing=ring
        end
        glow:SetBlendMode("ADD") glow:SetAlpha(.4)
        local function press(d)
            icon:ClearAllPoints() icon:SetPoint("CENTER",b,"CENTER",d,-d)
            glow:ClearAllPoints() glow:SetAllPoints(icon)
        end
        press(0)
        function b:SetHelp(heading,text)
            if self.heading~=heading or self.body~=text then
                T.CloseHelp(self)
                if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end
            self.heading,self.body=heading,text
            if text or self.provider then self:Show() else self:Hide() end
        end
        b:SetScript("OnMouseDown",function() press(1) end)
        b:SetScript("OnMouseUp",function() press(0) end)
        b:SetScript("OnEnter",enter)
        b:SetScript("OnLeave",T.LeavePanelTip)
        b:SetScript("OnClick",toggle)
        b:SetScript("OnHide",function() press(0) T.CloseHelp(b) T.LeavePanelTip() end)
        if type(body)=="function" then b.provider=body body=nil end
        b:SetHelp(title,body)
        return b
    end
end

-- 只负责显示。页面决定何时显示，以及操作是否可用。
function DFUI.CreatePanelNotice(parent, scale, parchment)
    local style = DFUI.Typography
    local box = CreateFrame("Frame", nil, parent)
    box:SetWidth(420)
    box:SetHeight(54)
    box:Hide()
    local function text(role)
        return style.Apply(box:CreateFontString(nil, "OVERLAY"), role, nil, scale)
    end
    box.heading = text(parchment and "inkSection" or "groupTitle")
    box.detail = text(parchment and "inkBody" or "body")
    box.detail:SetPoint("CENTER", box, "CENTER", 0, -16)
    local rule = CreateFrame("Frame", nil, box)
    rule:SetWidth(146)
    rule:SetHeight(5)
    rule:SetPoint("CENTER", box, "CENTER", 0, 0)
    local function fade(parent, side, width, height, r, g, b, alpha)
        local t = parent:CreateTexture(nil, "BACKGROUND")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetPoint(side, parent, side, 0, 0)
        t:SetWidth(width)
        t:SetHeight(height)
        t:SetGradientAlpha("HORIZONTAL", r,g,b,side=="LEFT" and 0 or alpha, r,g,b,side=="RIGHT" and 0 or alpha)
    end
    local r,g,b = .83,.68,.39
    if parchment then r,g,b = .45,.27,.12 end
    for _,side in ipairs({"LEFT","RIGHT"}) do
        fade(rule, side, 67, 1, r,g,b,.9)
        if not parchment then fade(box, side, 210, 76, .03,.03,.03,.64) end
    end
    local mark = rule:CreateTexture(nil,"ARTWORK")
    mark:SetTexture(r,g,b,.9)
    mark:SetPoint("CENTER",rule,"CENTER",0,0)
    mark:SetWidth(3)
    mark:SetHeight(3)
    function box:Display(title, detail)
        self.heading:SetText(title)
        self.heading:ClearAllPoints()
        self.heading:SetPoint("CENTER", self, "CENTER", 0, detail and 16 or 0)
        self.detail:SetText(detail or "")
        if detail then rule:Show() else rule:Hide() end
        self:Show()
    end
    return box
end

-- Shared checkbox factory (spellbook / tradeskill / talents)
-- Mirror the clickable label with a highlight. Bounds are limited by the owning column.
function DFUI.tools.CheckboxArea(cb,left,right,vertical)
    if cb.SetHitRectInsets then cb:SetHitRectInsets(-left,-right,-vertical,-vertical) end
    local glow=cb:CreateTexture(nil,"HIGHLIGHT")
    glow:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    glow:SetPoint("LEFT",cb,"LEFT",-left,0)
    glow:SetWidth(cb:GetWidth()+left+right)
    glow:SetHeight(cb:GetHeight()+2*vertical)
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.38)
    cb.areaGlow=glow
end

-- size 只用于抵消面板自带的缩放，或放不下时降一档，缺省取角色表的字号。
function CreatePanelCheckbox(parent, text, size)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetWidth(20)
    cb:SetHeight(20)
    local label = cb:CreateFontString(nil, "OVERLAY")
    local style = DFUI.Typography
    style.Apply(label, "check", nil, nil, size)
    local enable,disable=cb.Enable,cb.Disable
    function cb:Enable()
        enable(self)
        label:SetTextColor(style.Color("check"))
        if self.areaGlow then self.areaGlow:SetAlpha(.38) end
    end
    function cb:Disable()
        disable(self)
        label:SetTextColor(style.Color("check", "disabled"))
        if self.areaGlow then self.areaGlow:SetAlpha(0) end
    end
    label:SetPoint("LEFT", cb, "RIGHT", 5, 0)
    label:SetText(text)
    cb.label = label
    return cb
end

-- Shared number formatting (1000 → 1.0k, 1000000 → 1.0M)
function FormatNumber(num)
    if num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fk", num / 1000)
    else
        return tostring(num)
    end
end

-- DF 真实纹理九宫格框架工厂（取代 SetBackdrop + UI-Tooltip-Border 线框）
-- 复用 spellbook 已走通的 uiframe_inner 三件套 + UV 切片 + ADD blend + 金色 tint 方案
--
-- Usage:
--   DFUI.ApplyInnerFrame(frame, {
--       preset = "auto" | "hairline" | "small" | "medium" | "large",
--       tint = {r, g, b, a},       -- 默认 {2.5, 2.0, 1.0, 1.0} 金色提亮（与 ADD blend 配）
--       showBackground = true,
--       bgColor = {r, g, b, a},    -- 默认 {0.06, 0.06, 0.09, 0.90}
--       levelOffset = 5,
--   }) -> borderFrame
--
-- 返回 borderFrame 挂 .corners={tl,tr,bl,br} / .edges={top,bot,left,right} / .bg
DFUI.APPLY_INNER_FRAME_ENABLED = true

local IF_TEX = DFUI:GetInfoOrCons("tex")

-- 客户端 128×64 图集中的驱散框，四边各有 3 像素实边。
function DFUI.StyleDebuffBorder(border, button)
    border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    border:SetTexCoord(39/128, 73/128, 0, 34/64)
    border:SetAllPoints(button)
end

-- 仅用于物品格。头像、天赋节点、驱散类型等仍使用各自的图集坐标。
do
    local art = {}
    DFUI.ItemArt = art
    local path = IF_TEX .. "panels\\df\\professions\\slot_"
    local frames = {
        [1] = path .. "neutral.tga", [2] = path .. "green.tga",
        [3] = path .. "blue.tga", [4] = path .. "epic.tga", [5] = path .. "legendary.tga",
    }

    -- 40×40 品质框裁片的内孔是 35×35，中心 (19.5,19.5)。
    -- 用于普通尺寸方图，保留独立布局的容器格和专业材料格。
    function art.BorderSize(size)
        local side = size + 4
        return side, side/80
    end

    function art.FitBorder(border, button, size)
        local side, offset = art.BorderSize(size)
        border:SetWidth(side)
        border:SetHeight(side)
        border:SetPoint("CENTER", button, "CENTER", offset, -offset)
    end

    function art.Icon(tex)
        tex:SetTexCoord(4/64, 60/64, 4/64, 60/64)
    end

    -- The portrait API returns nil on success on some clients.
    function art.TryPortrait(icon, path)
        icon:SetTexCoord(0, 1, 0, 1)
        if not SetPortraitToTexture then return false end
        local ok, result = pcall(SetPortraitToTexture, icon, path)
        return ok and result ~= false and result ~= 0
    end

    -- Size by the diagonal when a circular socket must display a square.
    -- The caller keeps the socket center fixed, including in the preview.
    function art.Portrait(icon, path, diameter)
        if art.TryPortrait(icon, path) then return diameter end
        icon:SetTexture(nil)
        icon:SetTexture(path)
        art.Icon(icon)
        return diameter / math.sqrt(2)
    end

    -- 只在替代边框可见时让出原生普通层，保留按下、锁定和悬停状态。
    function art.SlotRim(button, border, active)
        local normal = button:GetNormalTexture()
        if active then
            -- 按钮松开时客户端可能重新显示普通层。只改透明度，不接管显隐。
            if normal and button.dfuiRimAlpha == nil then
                button.dfuiRimAlpha = normal:GetAlpha()
                normal:SetAlpha(0)
            end
            border:Show()
        else
            border:Hide()
            if normal and button.dfuiRimAlpha ~= nil then
                normal:SetAlpha(button.dfuiRimAlpha)
                button.dfuiRimAlpha = nil
            end
        end
    end

    -- 池化纹理可能刚画过染色图、空槽或发光层。每次重新指定裁剪和颜色。
    function art.Border(tex, quality, roundFrames)
        local style = roundFrames or frames
        local file = style[quality]
        local r, g, b = 1, 1, 1
        local alpha = .65
        if quality and quality > 1 then
            alpha = 1
            -- 方框绿线源图接近纯绿。压低绿通道并透出少量底色，圆形产物沿用独立素材。
            if quality == 2 and not roundFrames then
                g, alpha = .80, .90
            elseif not file then
                local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
                if color then r, g, b = color.r, color.g, color.b
                else r, g, b = DFUI.ItemInfo:Color(quality) end
            end
        elseif quality == 0 then
            r, g, b = .72, .72, .72
        end
        tex:SetTexture(file or style[1])
        if roundFrames then
            tex:SetTexCoord(0, 1, 0, 1)
        else
            tex:SetTexCoord(12/64, 52/64, 12/64, 52/64)
        end
        tex:SetVertexColor(r, g, b, 1)
        tex:SetAlpha(alpha)
    end

    -- 角色和观察共用装备专用的加色层，普通物品仅保留原金属槽。
    function art.Equipment(button, quality)
        if not button.qualityBorder then return end
        if quality and quality > 1 then
            button.qualityBorderTex:SetVertexColor(DFUI.ItemInfo:Color(quality))
            button.qualityBorder:Show()
        else
            button.qualityBorderTex:SetVertexColor(1, 1, 1, 1)
            button.qualityBorder:Hide()
        end
    end
end
local IF_ATLAS = IF_TEX .. "interface\\uiframe_inner.tga"
local IF_HORIZ = IF_TEX .. "interface\\uiframe_inner_horizontal.tga"
local IF_VERT  = IF_TEX .. "interface\\uiframe_inner_vertical.tga"

-- UV 坐标（来自 spellbook.lua:138-194，已验证的值）
local UV_TL    = {81/128, 115/128, 1/128, 34/128}
local UV_TR    = {81/128, 114/128, 36/128, 69/128}
local UV_BL    = {57/128, 71/128, 81/128, 95/128}
local UV_BR    = {116/128, 127/128, 63/128, 74/128}
local UV_TOP   = {0, 1, 1/128, 44/128}
local UV_BOT   = {0, 1, 95/128, 104/128}
local UV_LEFT  = {1/64, 17/64, 0, 1}
local UV_RIGHT = {19/64, 29/64, 0, 1}

-- 4 级 preset 尺寸梯度（按 spellbook 512×512 原型缩放）
local IF_SIZES = {
    small  = {tl_w=12, tl_h=12, tr_w=12, tr_h=12, bl_w=12, bl_h=12, br_w=12, br_h=12, top=16, bot=6,  left=8,  right=6},
    medium = {tl_w=32, tl_h=32, tr_w=32, tr_h=32, bl_w=24, bl_h=24, br_w=24, br_h=24, top=43, bot=9,  left=16, right=10},
    large  = {tl_w=102,tl_h=99, tr_w=99, tr_h=99, bl_w=42, bl_h=42, br_w=33, br_h=33, top=129,bot=27, left=48, right=30},
}

function DFUI.ApplyInnerFrame(frame, opts)
    opts = opts or {}

    -- 关闭开关 → 降级到 AddSubBorder（UI-Tooltip-Border 兜底）
    if not DFUI.APPLY_INNER_FRAME_ENABLED then
        return AddSubBorder(frame:GetParent() or UIParent, frame, 0)
    end

    -- 清理可能存在的旧 backdrop
    if frame.SetBackdrop then frame:SetBackdrop(nil) end

    -- DF 金色（0-1 范围，适合深色底 + BLEND 模式）
    -- 如果父容器是浅色/羊皮纸底，可覆盖为 ADD + {2.5, 2.0, 1.0, 1.0} 获得金光效果
    local tint = opts.tint or {1.0, 0.82, 0.4, 1.0}
    local blendMode = opts.blendMode or "BLEND"
    local showBg = opts.showBackground
    if showBg == nil then showBg = true end
    local bgColor = opts.bgColor or {0.06, 0.06, 0.09, 0.90}
    local levelOffset = opts.levelOffset or 5

    -- preset auto：按 frame height 选
    local preset = opts.preset or "auto"
    if preset == "auto" then
        local h = frame:GetHeight() or 0
        if h < 28 then preset = "hairline"
        elseif h < 80 then preset = "small"
        elseif h < 300 then preset = "medium"
        else preset = "large" end
    end

    local borderFrame = CreateFrame("Frame", nil, frame)
    borderFrame:SetAllPoints(frame)
    borderFrame:SetFrameLevel(frame:GetFrameLevel() + levelOffset)
    borderFrame.corners = {}
    borderFrame.edges = {}

    -- 背景层：必须挂 frame 自己的 BACKGROUND 层（不是 borderFrame）
    -- 否则 borderFrame (FL+5) 里的 bg 会盖住 frame 内所有 children
    if showBg and frame.CreateTexture then
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetAllPoints(frame)
        bg:SetVertexColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4])
        borderFrame.bg = bg
    end

    local function tintTex(tex)
        tex:SetBlendMode(blendMode)
        tex:SetVertexColor(tint[1], tint[2], tint[3], tint[4])
    end

    -- hairline: 4 条细贴边，不做九宫（< 28 高度容器用）
    if preset == "hairline" then
        local thick = 2
        local top = borderFrame:CreateTexture(nil, "OVERLAY")
        top:SetTexture("Interface\\Buttons\\WHITE8X8")
        top:SetPoint("TOPLEFT", borderFrame, "TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", borderFrame, "TOPRIGHT", 0, 0)
        top:SetHeight(thick)
        tintTex(top)

        local bot = borderFrame:CreateTexture(nil, "OVERLAY")
        bot:SetTexture("Interface\\Buttons\\WHITE8X8")
        bot:SetPoint("BOTTOMLEFT", borderFrame, "BOTTOMLEFT", 0, 0)
        bot:SetPoint("BOTTOMRIGHT", borderFrame, "BOTTOMRIGHT", 0, 0)
        bot:SetHeight(thick)
        tintTex(bot)

        local left = borderFrame:CreateTexture(nil, "OVERLAY")
        left:SetTexture("Interface\\Buttons\\WHITE8X8")
        left:SetPoint("TOPLEFT", borderFrame, "TOPLEFT", 0, 0)
        left:SetPoint("BOTTOMLEFT", borderFrame, "BOTTOMLEFT", 0, 0)
        left:SetWidth(thick)
        tintTex(left)

        local right = borderFrame:CreateTexture(nil, "OVERLAY")
        right:SetTexture("Interface\\Buttons\\WHITE8X8")
        right:SetPoint("TOPRIGHT", borderFrame, "TOPRIGHT", 0, 0)
        right:SetPoint("BOTTOMRIGHT", borderFrame, "BOTTOMRIGHT", 0, 0)
        right:SetWidth(thick)
        tintTex(right)

        borderFrame.edges = {top=top, bot=bot, left=left, right=right}
        return borderFrame
    end

    -- 九宫格（small / medium / large）
    local s = IF_SIZES[preset] or IF_SIZES.medium

    local tl = borderFrame:CreateTexture(nil, "OVERLAY")
    tl:SetTexture(IF_ATLAS)
    tl:SetTexCoord(UV_TL[1], UV_TL[2], UV_TL[3], UV_TL[4])
    tl:SetPoint("TOPLEFT", borderFrame, "TOPLEFT", 0, 0)
    tl:SetWidth(s.tl_w); tl:SetHeight(s.tl_h)
    tintTex(tl)

    local tr = borderFrame:CreateTexture(nil, "OVERLAY")
    tr:SetTexture(IF_ATLAS)
    tr:SetTexCoord(UV_TR[1], UV_TR[2], UV_TR[3], UV_TR[4])
    tr:SetPoint("TOPRIGHT", borderFrame, "TOPRIGHT", 0, 0)
    tr:SetWidth(s.tr_w); tr:SetHeight(s.tr_h)
    tintTex(tr)

    local bl = borderFrame:CreateTexture(nil, "OVERLAY")
    bl:SetTexture(IF_ATLAS)
    bl:SetTexCoord(UV_BL[1], UV_BL[2], UV_BL[3], UV_BL[4])
    bl:SetPoint("BOTTOMLEFT", borderFrame, "BOTTOMLEFT", 0, 0)
    bl:SetWidth(s.bl_w); bl:SetHeight(s.bl_h)
    tintTex(bl)

    local br = borderFrame:CreateTexture(nil, "OVERLAY")
    br:SetTexture(IF_ATLAS)
    br:SetTexCoord(UV_BR[1], UV_BR[2], UV_BR[3], UV_BR[4])
    br:SetPoint("BOTTOMRIGHT", borderFrame, "BOTTOMRIGHT", 0, 0)
    br:SetWidth(s.br_w); br:SetHeight(s.br_h)
    tintTex(br)

    borderFrame.corners = {tl=tl, tr=tr, bl=bl, br=br}

    local top = borderFrame:CreateTexture(nil, "OVERLAY")
    top:SetTexture(IF_HORIZ)
    top:SetTexCoord(UV_TOP[1], UV_TOP[2], UV_TOP[3], UV_TOP[4])
    top:SetPoint("TOPLEFT", tl, "TOPRIGHT", 0, 0)
    top:SetPoint("TOPRIGHT", tr, "TOPLEFT", 0, 0)
    top:SetHeight(s.top)
    tintTex(top)

    local bot = borderFrame:CreateTexture(nil, "OVERLAY")
    bot:SetTexture(IF_HORIZ)
    bot:SetTexCoord(UV_BOT[1], UV_BOT[2], UV_BOT[3], UV_BOT[4])
    bot:SetPoint("BOTTOMLEFT", bl, "BOTTOMRIGHT", 0, 0)
    bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT", 0, 0)
    bot:SetHeight(s.bot)
    tintTex(bot)

    local left = borderFrame:CreateTexture(nil, "OVERLAY")
    left:SetTexture(IF_VERT)
    left:SetTexCoord(UV_LEFT[1], UV_LEFT[2], UV_LEFT[3], UV_LEFT[4])
    left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", bl, "TOPLEFT", 0, 0)
    left:SetWidth(s.left)
    tintTex(left)

    local right = borderFrame:CreateTexture(nil, "OVERLAY")
    right:SetTexture(IF_VERT)
    right:SetTexCoord(UV_RIGHT[1], UV_RIGHT[2], UV_RIGHT[3], UV_RIGHT[4])
    right:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT", 0, 0)
    right:SetWidth(s.right)
    tintTex(right)

    borderFrame.edges = {top=top, bot=bot, left=left, right=right}

    return borderFrame
end

-- ============================================================
-- DFUI.FitIllustCrop — 按目标框真实比例裁纹理采样窗口（不变形、不留边、不硬编码）
--
-- 解决的问题：一张固定取景的插画要喂给【多个不同宽高比】的框。
--   天赋插画素材约定：内容原始 srcW×srcH 像素被【非等比】压进 POT 方形画布，
--   必须贴到 srcW/srcH 比例的框上才还原原样；框比例一旦不同就变形。
--   dfbg_* 现按 568×620(=0.917) 取景 → 观察面板(331×361=0.917)全采不裁；
--   玩家天赋页(280×472=0.593)由本函数横向裁回，裁掉的是左侧背景，人物固定在源图最右端。
--
-- 参数：tex 纹理；frame 取尺寸的参照框（须已完成布局——Hide 状态下 GetTop 可能为 nil，此时本函数 no-op）
--       srcW, srcH 素材内容的原始像素（非画布尺寸）
--       opts.uAlign  横向裁切对齐：'right'(默认，人物在右) | 'center'
--       opts.vTopBias 纵向裁切时从顶部砍掉的比例（默认 0.72，优先砍天空保人物）
-- 用法：DFUI.FitIllustCrop(illust, inset, 568, 620)
-- ⚠ 任何会重设该纹理 TexCoord 的地方（如 /dftexfix 自愈）都要改调本函数，
--   别写死 SetTexCoord(0,1,0,1)，否则比例修正被打掉。
-- ============================================================
function DFUI.FitIllustCrop(tex, frame, srcW, srcH, opts)
    if not tex or not frame or not srcW or not srcH then return end
    opts = opts or {}
    local w = frame:GetWidth()
    local top, bot = frame:GetTop(), frame:GetBottom()
    if not w or not top or not bot then return end
    local h = top - bot                          -- GetHeight 在 1.12 易给错值，用 GetTop-GetBottom
    if w <= 0 or h <= 0 then return end
    local needV = (srcW * h / w) / srcH          -- 不变形所需的 v 跨度（占全图比例）
    if needV < 1 then
        local t = (1 - needV) * (opts.vTopBias or 0.72)
        tex:SetTexCoord(0, 1, t, t + needV)
    else
        local needU = (srcH * w / h) / srcW
        if needU > 1 then needU = 1 end
        if opts.uAlign == 'center' then
            local m = (1 - needU) / 2
            tex:SetTexCoord(m, 1 - m, 0, 1)
        else
            tex:SetTexCoord(1 - needU, 1, 0, 1)  -- 靠右
        end
    end
end

-- dfbg_* 天赋插画素材的内容原始像素——单一事实源，两个消费点（ui\talents.lua、panels\inspect.lua）都读它。
-- 重裁素材时只改这里。重建命令（27 张，源在 _references\dragonflight_ui\_wtl_extract\interface\talentframe\）：
--   blp_to_tga.exe talentsclassbackground<class><1|2>.blp src.tga
--   node _tools/tga_crop_resize.js src.tga out.tga 1044 <1|777> 568 620 512 512   (1=上块 777=下块)
--   node _tools/tga_tone_curve.js out.tga out.tga 1.0 0.85 0.6
--   node _tools/tga_to_blp2_dxt5.js --verify out.tga                              (512² DXT5 mip0=256KB 踩线不过线)
-- 块→树映射：8 个职业均为 <class>1 上块/下块 = 树1/树2，<class>2 上块 = 树3；
--   ⚠ 德鲁伊例外（retail 4 专精）：druid1 上=balance、druid1 下=feralcombat、**druid2 下**=restoration。
DFUI.DFBG_SRC_W, DFUI.DFBG_SRC_H = 568, 620

local RIT_TEX = DFUI:GetInfoOrCons("tex")

-- 复用 InputBoxVisualTemplate 的三段贴图。输入事件和清空后的业务由各面板负责。
-- 调用时 EditBox 已设宽度，左端盖在其左侧多占 5 个单位。
function DFUI.StylePanelSearch(input, size, face)
    local function part(parent, layer, name, w, h, point, x, y)
        local t = parent:CreateTexture(nil, layer)
        t:SetTexture(RIT_TEX .. "bags\\search-" .. name .. ".tga")
        t:SetWidth(w)
        t:SetHeight(h)
        t:SetPoint(point, parent, point, x, y)
        return t
    end
    input:SetTextInsets(16, 20, 0, 0)
    input.capLeft = part(input, "BACKGROUND", "left", 8, 20, "LEFT", -5, 0)
    input.center = part(input, "BACKGROUND", "center", input:GetWidth()-11, 20, "LEFT", 3, 0)
    input.capRight = part(input, "BACKGROUND", "right", 8, 20, "RIGHT", 0, 0)
    input.glass = part(input, "OVERLAY", "glass", 10, 10, "LEFT", 1, -1)
    local hint = input:CreateFontString(nil, "OVERLAY")
    hint:SetPoint("LEFT", input, "LEFT", 16, 0)
    DFUI.Typography.Search(input, hint, size or DFUI.Typography.style.input.size, face)
    local clear = CreateFrame("Button", nil, input)
    clear:SetWidth(17)
    clear:SetHeight(17)
    clear:SetPoint("RIGHT", input, "RIGHT", -3, 0)
    local cross = part(clear, "ARTWORK", "clear", 10, 10, "TOPLEFT", 3, -3)
    local function leave()
        cross:SetAlpha(.5)
        if GameTooltip and GameTooltip:IsOwned(clear) then GameTooltip:Hide() end
    end
    cross:SetAlpha(.5)
    clear:SetScript("OnEnter", function()
        cross:SetAlpha(1)
        GameTooltip:SetOwner(clear, "ANCHOR_RIGHT")
        GameTooltip:SetText(DFUI.L("清空搜索"))
        GameTooltip:Show()
    end)
    clear:SetScript("OnLeave", leave)
    clear:SetScript("OnHide", leave)
    clear:Hide()
    input.hint, input.clearButton = hint, clear
    return hint, clear
end

-- ============================================================
-- DFUI.CreateRetailInset — retail-style 9-slice 内嵌凹陷容器
-- 视觉：marble 大理石底 + 4 边凹陷描线（uiframe_h/v）+ 4 角圆角（generalframeinsetborders）
-- 用于在 customBg (CreatePaperDollFrame) 内部某个子页面加凹陷感
-- 已验证：声望 tab (character.lua reputationInset)
--
-- Usage:
--   local inset = DFUI.CreateRetailInset(parent, {
--       anchors     = {3, -65, -6, 6},   -- TL.x, TL.y, BR.x, BR.y 相对 parent
--       followFrame = ReputationFrame,   -- 可选，跟随其 OnShow/OnHide 显示
--       -- 以下均可选（有默认值）
--       name        = "DFUI_XXX_Inset",
--       bg          = "interface\\ui-background-marble.blp",  -- TEX 内相对路径
--       edgeTop     = 5, edgeBot = 3, edgeLeft = 2, edgeRight = 2,
--       cornerSize  = 5,
--       levelOffset = 1,
--   })
--
-- 返回：inset frame，挂 .bg / .edges = {top,bot,left,right} / .corners = {tl,tr,bl,br}
-- ============================================================
function DFUI.CreateRetailInset(parent, opts)
    opts = opts or {}
    local anchors = opts.anchors or {3, -65, -6, 6}
    local eT  = opts.edgeTop    or 3
    local eB  = opts.edgeBot    or 3
    local eL  = opts.edgeLeft   or 2
    local eR  = opts.edgeRight  or 2
    local cz  = opts.cornerSize or 5
    local lvl = opts.levelOffset or 1

    local inset = CreateFrame("Frame", opts.name, parent)
    inset:SetPoint("TOPLEFT",     parent, "TOPLEFT",     anchors[1], anchors[2])
    inset:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", anchors[3], anchors[4])
    inset:SetFrameLevel(parent:GetFrameLevel() + lvl)

    -- 背景大理石底
    local bg = inset:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(RIT_TEX .. (opts.bg or "interface\\ui-background-marble.blp"))
    bg:SetAllPoints(inset)
    inset.bg = bg

    -- 4 边纹理（来自 tradeskill 已验证 TGA）
    local TEX_H = RIT_TEX .. "panels\\df\\professions\\uiframe_h.blp"
    local TEX_V = RIT_TEX .. "panels\\df\\professions\\uiframe_v.blp"

    local top = inset:CreateTexture(nil, "ARTWORK")
    top:SetTexture(TEX_H)
    top:SetTexCoord(0.0, 1.0, 0.9063, 0.9297)
    top:SetPoint("TOPLEFT",  inset, "TOPLEFT",  0, 0)
    top:SetPoint("TOPRIGHT", inset, "TOPRIGHT", 0, 0)
    top:SetHeight(eT)

    local bot = inset:CreateTexture(nil, "ARTWORK")
    bot:SetTexture(TEX_H)
    bot:SetTexCoord(0.0, 1.0, 0.8672, 0.8906)
    bot:SetPoint("BOTTOMLEFT",  inset, "BOTTOMLEFT",  0, 0)
    bot:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", 0, 0)
    bot:SetHeight(eB)

    local left = inset:CreateTexture(nil, "ARTWORK")
    left:SetTexture(TEX_V)
    left:SetTexCoord(0.4844, 0.5313, 0.0, 1.0)
    left:SetPoint("TOPLEFT",    inset, "TOPLEFT",    0, 0)
    left:SetPoint("BOTTOMLEFT", inset, "BOTTOMLEFT", 0, 0)
    left:SetWidth(eL)

    -- 右边复用左 UV 做 X 反转（保证左右镜像深浅一致）
    local right = inset:CreateTexture(nil, "ARTWORK")
    right:SetTexture(TEX_V)
    right:SetTexCoord(0.5313, 0.4844, 0.0, 1.0)
    right:SetPoint("TOPRIGHT",    inset, "TOPRIGHT",    0, 0)
    right:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", 0, 0)
    right:SetWidth(eR)

    inset.edges = {top=top, bot=bot, left=left, right=right}

    -- 可选上下内阴影渐变（凹陷立体感）；默认关闭，不影响现有调用
    if opts.shade then
        local sa = type(opts.shade) == "table" and opts.shade or {}
        local aTop, aBot = sa.top or 0.55, sa.bot or 0.55
        local shH = sa.height or 40
        local shT = inset:CreateTexture(nil, "ARTWORK")
        shT:SetTexture("Interface\\Buttons\\WHITE8X8")
        shT:SetGradientAlpha("VERTICAL", 0,0,0,aTop, 0,0,0,0)
        shT:SetPoint("TOPLEFT",  inset, "TOPLEFT",  eL, -eT)
        shT:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -eR, -eT)
        shT:SetHeight(shH)
        local shB = inset:CreateTexture(nil, "ARTWORK")
        shB:SetTexture("Interface\\Buttons\\WHITE8X8")
        shB:SetGradientAlpha("VERTICAL", 0,0,0,0, 0,0,0,aBot)
        shB:SetPoint("BOTTOMLEFT",  inset, "BOTTOMLEFT",  eL, eB)
        shB:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -eR, eB)
        shB:SetHeight(shH)
        inset.shade = {top=shT, bot=shB}
    end

    -- 4 角（generalframeinsetborders atlas）
    local TEX_CORNER = RIT_TEX .. "interface\\generalframeinsetborders.blp"
    local function makeCorner(point, l, r, t, b)
        local c = inset:CreateTexture(nil, "OVERLAY")
        c:SetTexture(TEX_CORNER)
        c:SetTexCoord(l, r, t, b)
        c:SetPoint(point, inset, point, 0, 0)
        c:SetWidth(cz); c:SetHeight(cz)
        return c
    end

    inset.corners = {
        tl = makeCorner("TOPLEFT",     0.703125, 0.828125, 0.03125, 0.28125),
        tr = makeCorner("TOPRIGHT",    0.859375, 0.984375, 0.03125, 0.28125),
        bl = makeCorner("BOTTOMLEFT",  0.328125, 0.453125, 0.6875,  0.9375),
        br = makeCorner("BOTTOMRIGHT", 0.515625, 0.640625, 0.6875,  0.9375),
    }

    inset:Hide()

    -- 跟随显示状态（可选）—— 单个 frame 用 followFrame，多个互斥 frame 用 followFrames {f1, f2,...}
    local follows = opts.followFrames or (opts.followFrame and {opts.followFrame})
    if follows then
        local function checkVisible()
            for _, f in ipairs(follows) do
                if f and f:IsVisible() then inset:Show(); return end
            end
            inset:Hide()
        end
        checkVisible()
        for _, f in ipairs(follows) do
            if f then
                HookScript(f, "OnShow", checkVisible)
                HookScript(f, "OnHide", checkVisible)
            end
        end
    end

    return inset
end

-- ============================================================
-- DFUI.CreateRetailScrollbar — retail-style 滚动条套件
-- 套装：箭头 3 态 + 滑轨 3-slice + 滑块 3-slice
-- 素材：minimal-scrollbar-* atlas (retail) + ui-hud-actionbar 箭头
-- 已验证：tradeskill.lua:198+ CreateMinimalScrollbar 的抽离版
--
-- Usage:
--   local sb = DFUI.CreateRetailScrollbar(parent, listFrame, {
--       onScrollDelta = function(d) ... end,  -- 上下箭头 -1/+1
--       onScrollAbs   = function(r) ... end,  -- 拖动 thumb 0..1
--       width         = 18,                   -- 可选
--       xOffset       = 18,                   -- 可选，sb 锚到 listFrame 右外侧偏移
--   })
--   sb.UpdateThumb(scrollOffset, maxOffset, visibleRows, totalRows)  -- 点调用（非 method，无 self）
-- ============================================================
local RSB_TEX = DFUI:GetInfoOrCons("tex").."interface\\buttons\\"
-- ui-scrollbar 整图系列：每部件一张独立 TGA，零 UV 切片（根治 atlas 切片显示不全）
local RSB_UP_UP       = RSB_TEX .. "ui-scrollbar-scrollupbutton-up"
local RSB_UP_DOWN     = RSB_TEX .. "ui-scrollbar-scrollupbutton-down"
local RSB_UP_HILIGHT  = RSB_TEX .. "ui-scrollbar-scrollupbutton-highlight"
local RSB_UP_DISABLED = RSB_TEX .. "ui-scrollbar-scrollupbutton-disabled"
local RSB_DN_UP       = RSB_TEX .. "ui-scrollbar-scrolldownbutton-up"
local RSB_DN_DOWN     = RSB_TEX .. "ui-scrollbar-scrolldownbutton-down"
local RSB_DN_HILIGHT  = RSB_TEX .. "ui-scrollbar-scrolldownbutton-highlight"
local RSB_DN_DISABLED = RSB_TEX .. "ui-scrollbar-scrolldownbutton-disabled"
local RSB_KNOB        = RSB_TEX .. "ui-scrollbar-knob"            -- 32×32 滑块
local RSB_TRACK_BG    = RSB_TEX .. "ui-sliderbar-background"      -- 8×8 轨道底（拉伸）

function DFUI.CreateRetailScrollbar(parent, listFrame, opts)
    opts = opts or {}
    local tex       = opts.textures               -- 可选 {up,down,thumb,trackColor}：提供则走 minimal 整图皮肤
    local scale     = opts.scale or 1
    local width     = (opts.width or 18) * scale  -- sb 宽
    local arrowH    = (opts.arrowH or 16) * scale -- 箭头按钮高
    -- 10.1 小滑块只跟随主窗缩放，箭头和间隔保留各自的控件缩放。
    local slim      = opts.slim and tex and tex.thumbTop and tex.thumbBot and tex.thumb
    local trackW    = slim and 8 or 12 * scale
    local gap       = (opts.gap or 2) * scale     -- 箭头与轨道间距（opts.gap 可调；越大滑块越短、离箭头越远）
    local thumbMinH = (opts.thumbMinH or 30) * scale
    -- 图集使用独立 UV。原有独立贴图仍以文件名后缀切换状态。
    local function setPart(t,key,state)
        local id=tex[key] .. (state or "")
        if tex.region then tex.region(t,id) else t:SetTexture(id) end
    end
    local xOff      = opts.xOffset or width        -- 默认贴 listFrame 右外侧
    local onDelta = opts.onScrollDelta or function() end
    local onAbs   = opts.onScrollAbs   or function() end

    local sb = CreateFrame("Frame", nil, parent)
    sb:SetWidth(width)
    -- topInset/botInset：sb 上下端各向内缩，让箭头对齐 listFrame 内容区(避开列头/底部留白)；固定 px 不随 scale
    sb:SetPoint("TOPRIGHT",    listFrame, "TOPRIGHT",    xOff, -(opts.topInset or 0))
    sb:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT", xOff,  (opts.botInset or 0))
    sb:SetFrameLevel(parent:GetFrameLevel() + 5)

    -- 箭头按钮：Button 原生纹理（normal/pushed/highlight/disabled 各一张整图，highlight 自动叠加）
    -- yPad: 上箭头正值往上、下箭头负值往下，微调箭头与轨道间距
    local function makeArrowBtn(point, yPad, normalT, pushedT, hiT, disT)
        local btn = CreateFrame("Button", nil, sb)
        btn:SetWidth(width); btn:SetHeight(arrowH)
        btn:SetPoint(point, sb, point, 0, yPad)
        if tex and tex.region then
            local function part(layer,suffix)
                local t=btn:CreateTexture(nil,layer)
                tex.region(t,normalT..suffix)
                t:SetAllPoints(btn)
                return t
            end
            btn:SetNormalTexture(part("ARTWORK",""))
            btn:SetPushedTexture(part("ARTWORK","-down"))
            btn:SetHighlightTexture(part("HIGHLIGHT","-over"),"BLEND")
        else
            btn:SetNormalTexture(normalT)
            btn:SetPushedTexture(pushedT)
            btn:SetHighlightTexture(hiT)
        end
        if disT then btn:SetDisabledTexture(disT) end
        return btn
    end
    local topPad = (opts.arrowTopPad or 0) * scale
    local botPad = (opts.arrowBotPad or 0) * scale
    local upBtn, dnBtn
    if tex then
        -- minimal 整图皮肤：单张箭头整图，normal/pushed/highlight 共用（highlight 默认 ADD 叠亮作 hover），禁用靠 alpha
        upBtn = makeArrowBtn("TOP",     topPad, tex.up,   tex.up,   tex.up,   nil)
        dnBtn = makeArrowBtn("BOTTOM", -botPad, tex.down, tex.down, tex.down, nil)
    else
        upBtn = makeArrowBtn("TOP",     topPad, RSB_UP_UP, RSB_UP_DOWN, RSB_UP_HILIGHT, RSB_UP_DISABLED)
        dnBtn = makeArrowBtn("BOTTOM", -botPad, RSB_DN_UP, RSB_DN_DOWN, RSB_DN_HILIGHT, RSB_DN_DISABLED)
    end
    upBtn:SetScript("OnClick", function() onDelta(-1) end)
    dnBtn:SetScript("OnClick", function() onDelta(1)  end)

    -- track 容器
    local track = CreateFrame("Frame", nil, sb)
    track:SetWidth(trackW)   -- 固定细宽；不锚 sb LEFT/RIGHT(否则会跟 sb 变宽)，靠 TOP/BOTTOM 中点锚水平居中
    track:SetPoint("TOP",    upBtn, "BOTTOM", 0, -gap)
    track:SetPoint("BOTTOM", dnBtn, "TOP",    0,  gap)

    -- track 背景：retail 3-slice（上端盖+中段拉伸+下端盖，各独立小整图、零切片）/ WHITE8X8 染色 / 默认整图
    if tex and tex.trackTop and tex.trackBot and tex.trackMid then
        local tcapH = (tex.trackCapH or 6) * scale
        local trTop = track:CreateTexture(nil, "BACKGROUND")
        setPart(trTop,"trackTop"); trTop:SetHeight(tcapH)
        trTop:SetPoint("TOPLEFT",  track, "TOPLEFT",  0, 0)
        trTop:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, 0)
        local trBot = track:CreateTexture(nil, "BACKGROUND")
        setPart(trBot,"trackBot"); trBot:SetHeight(tcapH)
        trBot:SetPoint("BOTTOMLEFT",  track, "BOTTOMLEFT",  0, 0)
        trBot:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 0, 0)
        local trMid = track:CreateTexture(nil, "BACKGROUND")
        setPart(trMid,"trackMid")
        trMid:SetPoint("TOPLEFT",     trTop, "BOTTOMLEFT",  0, 0)
        trMid:SetPoint("BOTTOMRIGHT", trBot, "TOPRIGHT",    0, 0)
    else
        local trackBg = track:CreateTexture(nil, "BACKGROUND")
        -- minimal 用 WHITE8X8 才能被 trackColor 染色（sliderbar-background 是纯黑，vertexColor 乘黑恒为黑→不可见）
        trackBg:SetTexture((tex and "Interface\\Buttons\\WHITE8X8") or RSB_TRACK_BG)
        trackBg:SetAllPoints(track)
        if tex and tex.trackColor then
            local c = tex.trackColor
            trackBg:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        else
            trackBg:SetVertexColor(0.6, 0.6, 0.6, 0.9)
        end
    end

    -- thumb：3-slice（上圆头+中段拉伸+下圆头，各独立小整图、零切片）或单张 knob 整图拉伸
    local thumb = CreateFrame("Frame", nil, track)
    thumb:EnableMouse(true)
    thumb:SetWidth(trackW)
    thumb:SetHeight(thumbMinH)
    thumb:SetPoint("TOP", track, "TOP", 0, 0)
    sb.lastMaxOffset = 0
    local updateThumbArt
    if tex and tex.thumbTop and tex.thumbBot then
        local capH = slim and 8 or (tex.thumbCapH or 7) * scale
        local tTop = thumb:CreateTexture(nil, "ARTWORK")
        setPart(tTop,"thumbTop"); tTop:SetHeight(capH)
        tTop:SetPoint("TOPLEFT",  thumb, "TOPLEFT",  0, 0)
        tTop:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", 0, 0)
        local tBot = thumb:CreateTexture(nil, "ARTWORK")
        setPart(tBot,"thumbBot"); tBot:SetHeight(tex.thumbBottomH or capH)
        tBot:SetPoint("BOTTOMLEFT",  thumb, "BOTTOMLEFT",  0, 0)
        tBot:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", 0, 0)
        local tMid = thumb:CreateTexture(nil, "ARTWORK")
        setPart(tMid,"thumb")
        tMid:SetPoint("TOPLEFT",     tTop, "BOTTOMLEFT",  0, 0)
        tMid:SetPoint("BOTTOMRIGHT", tBot, "TOPRIGHT",    0, 0)
        if slim then
            -- 技能详情中箭头中心距列表仅 7.2，左侧最多扩到列表右沿。
            local left = math.max(0, math.min(4, xOff - width/2 - trackW/2))
            thumb:SetHitRectInsets(-left, -4, 0, 0)
            local current = ""
            updateThumbArt = function()
                local state = thumb.dragging and "-down" or (thumb.hovered and sb.lastMaxOffset > 0 and "-over" or "")
                if current == state then return end
                current = state
                setPart(tTop,"thumbTop",state)
                setPart(tMid,"thumb",state)
                setPart(tBot,"thumbBot",state)
            end
            thumb:SetScript("OnEnter", function() thumb.hovered = true; updateThumbArt() end)
            thumb:SetScript("OnLeave", function() thumb.hovered = false; updateThumbArt() end)
        end
    else
        local thumbTex = thumb:CreateTexture(nil, "ARTWORK")
        thumbTex:SetTexture((tex and tex.thumb) or RSB_KNOB)
        thumbTex:SetAllPoints(thumb)
    end

    -- 拖动逻辑：OnMouseDown 启动 OnUpdate 跟随鼠标 y, OnMouseUp 停止
    -- Keep the grab point fixed. The track and thumb use local UI units.
    local function StopDrag()
        thumb.dragging = false
        thumb:SetScript("OnUpdate", nil)
        if updateThumbArt then updateThumbArt() end
    end
    local function DragThumb()
        local _, y = GetCursorPosition()
        if y == thumb.lastY then return end
        thumb.lastY = y
        local ratio = thumb.startRatio + (thumb.startY - y) / thumb.travel
        onAbs(math.max(0, math.min(1, ratio)))
    end
    thumb:SetScript("OnMouseDown", function()
        if arg1 and arg1 ~= "LeftButton" then return end
        local top, bottom = track:GetTop(), track:GetBottom()
        if not top or not bottom or sb.lastMaxOffset <= 0 then return end
        local travel = (top - bottom - thumb:GetHeight()) * track:GetEffectiveScale()
        if travel <= 0 then return end
        local _, y = GetCursorPosition()
        thumb.startRatio = sb.lastOffset / sb.lastMaxOffset
        thumb.startY, thumb.lastY, thumb.travel = y, y, travel
        thumb.dragging = true
        if updateThumbArt then updateThumbArt() end
        thumb:SetScript("OnUpdate", DragThumb)
    end)
    thumb:SetScript("OnMouseUp", StopDrag)
    thumb:SetScript("OnHide", function() thumb.hovered = false; StopDrag() end)

    sb.thumb = thumb
    sb.track = track
    sb.upButton, sb.downButton = upBtn, dnBtn

    -- 由滚动逻辑调用：同步 thumb 几何 + 到顶/底禁用对应箭头（disabled 整图）
    sb.UpdateThumb = function(scrollOff, maxOff, visRows, totalRows)
        scrollOff = scrollOff or 0
        maxOff = maxOff or 0
        local rangeChanged = sb.lastMaxOffset ~= maxOff
        sb.lastOffset, sb.lastMaxOffset = scrollOff, maxOff
        if rangeChanged then
            if thumb.dragging then StopDrag()
            elseif updateThumbArt then updateThumbArt() end
        end
        if tex then
            -- minimal 皮肤无 disabled 整图，到顶/底用 alpha 表示禁用
            upBtn:SetAlpha((scrollOff <= 0) and (opts.disabledAlpha or .35) or 1)
            dnBtn:SetAlpha((scrollOff >= maxOff) and (opts.disabledAlpha or .35) or 1)
        else
            if scrollOff <= 0      then upBtn:Disable() else upBtn:Enable() end
            if scrollOff >= maxOff  then dnBtn:Disable() else dnBtn:Enable() end
        end
        local tT, tB = track:GetTop(), track:GetBottom()
        if not tT or not tB then return end
        local trackH = tT - tB   -- 双锚 GetHeight 在 1.12 常返错值，用 GetTop-GetBottom(与拖动一致)否则 thumb 拖不到底
        if trackH <= 0 then return end
        local thumbH = math.max(thumbMinH, trackH * visRows / math.max(visRows, totalRows))
        if thumbH > trackH then thumbH = trackH end
        thumb:SetHeight(thumbH)
        local thumbMaxY = trackH - thumbH
        local thumbY = (maxOff > 0) and (thumbMaxY * scrollOff / maxOff) or 0
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", track, "TOP", 0, -thumbY)
    end

    return sb
end

do
    local media=DFUI:GetInfoOrCons("media").."map\\"
    -- 10.1 MinimalScrollBar 使用 2403/2404 的 8 像素端帽，不含大滑块的透明过渡段。
    local scrollParts={
        up={1,31,17,11}, ["up-down"]={1,44,17,11}, ["up-over"]={20,31,17,11},
        down={1,18,17,11}, ["down-down"]={20,18,17,11}, ["down-over"]={39,18,17,11},
        trackTop={40,54,8,8}, trackBot={40,44,8,8}, trackMid={1,0,8,1,true},
        top={20,54,8,8}, ["top-down"]={30,44,8,8}, ["top-over"]={30,54,8,8},
        mid={31,1,8,715,true}, ["mid-down"]={11,1,8,715,true}, ["mid-over"]={21,1,8,715,true},
        bot={39,31,8,8}, ["bot-down"]={49,31,8,8}, ["bot-over"]={20,44,8,8},
    }
    local function scrollRegion(t,id)
        local r=scrollParts[id]
        local w,h=64,64
        -- 纵向渐变压至 512 高，归一化坐标仍按 10.1 源图的 1024 高计算。
        if r[5] then h=1024 end
        t:SetTexture(media..(r[5] and "scroll-track.tga" or "scroll-proportional.tga"))
        t:SetTexCoord(r[1]/w,(r[1]+r[3])/w,r[2]/h,(r[2]+r[4])/h)
    end
    DFUI.MinimalScrollAtlas={region=scrollRegion,up="up",down="down",trackTop="trackTop",trackMid="trackMid",
        trackBot="trackBot",trackCapH=8,thumbTop="top",thumb="mid",thumbBot="bot"}
end

-- DF minimal 风滚动条整图素材集 (media\tex\interface\buttons\minimal-sb-*，全 retail 精确坐标抠图)
local MINIMAL_SB_TEXTURES = {
    up       = RSB_TEX .. "minimal-sb-arrow-up",
    down     = RSB_TEX .. "minimal-sb-arrow-down",
    thumb    = RSB_TEX .. "minimal-sb-thumb",
    thumbTop = RSB_TEX .. "minimal-sb-thumb-top",
    thumbBot = RSB_TEX .. "minimal-sb-thumb-bot",
    trackTop = RSB_TEX .. "minimal-sb-track-top",
    trackBot = RSB_TEX .. "minimal-sb-track-bot",
    trackMid = RSB_TEX .. "minimal-sb-track-mid",
}
-- DFUI.CreateMinimalScrollbar — DF minimal 风滚动条(整图皮肤预设)，薄封装 CreateRetailScrollbar
-- 其他面板复用一行: DFUI.CreateMinimalScrollbar(parent, listFrame, { onScrollDelta=fn, onScrollAbs=fn })
--   onScrollDelta(±1): 点上/下箭头   onScrollAbs(0..1): 拖 thumb
--   slim=true 使用 8 宽三态滑块，适用于右侧预留滚动条的面板列表。
--   可选覆盖: width(默22)/arrowH(默12)/arrowTopPad(默5)/arrowBotPad(默5)/scale
--   返回 sb；列表刷新末尾点调用 sb.UpdateThumb(scrollOff, maxOff, visRows, totalRows)
function DFUI.CreateMinimalScrollbar(parent, listFrame, opts)
    opts = opts or {}
    if opts.textures    == nil then opts.textures    = MINIMAL_SB_TEXTURES end
    if opts.width       == nil then opts.width       = 22 end
    if opts.arrowH      == nil then opts.arrowH      = 12 end
    if opts.arrowTopPad == nil then opts.arrowTopPad = 5  end
    if opts.arrowBotPad == nil then opts.arrowBotPad = 5  end
    return DFUI.CreateRetailScrollbar(parent, listFrame, opts)
end

-- 获取单位真实血量
-- 1.12 原生 UnitHealth/UnitHealthMax 行为:
--   - 自己/宠物/小队/团队 token → 真实值
--   - 怪物/敌玩/非小队友玩 → 百分比 (cur 0-100, max=100)
--   - 不可攻击友善 NPC(商人/任务) → 无数据 (cur=0, max=0)
-- SuperWoW 1.5 不接管这两个 API
--
-- 返回 cur, max, status:
--   "real"    — 真实值,可显示绝对数
--   "percent" — 仅百分比可信,cur=0-100 max=100,UI 应显示百分号
--   "none"    — 无数据,UI 应隐藏血量
-- Cache only a slot to try first. Never reuse a result without verifying the
-- current token pair. The party check keeps priority for subgroup aliases.
local raidHint={target=false,targettarget=false,mouseover=false}
local function ResolveToTrueUnit(unit)
    if not UnitExists(unit) then return nil end
    if UnitIsUnit(unit, "player") then return "player" end
    if UnitIsUnit(unit, "pet") then return "pet" end
    -- 小队和团队成员都是玩家，视野内的非玩家单位不必逐个比对。
    -- 视野外的队友不一定能正确判断是否为玩家，仍走下面的比对。
    if UnitIsVisible and UnitIsVisible(unit) and not UnitIsPlayer(unit) then return nil end
    for i = 1, 4 do
        if UnitExists("party" .. i) and UnitIsUnit(unit, "party" .. i) then
            return "party" .. i
        end
    end
    if GetNumRaidMembers and GetNumRaidMembers() > 0 then
        -- Focus can already supply a roster token. It was checked above
        -- for existence and higher-priority player/pet/party aliases.
        if string.find(unit,"^raid[1-9]%d?$") and tonumber(string.sub(unit,5))<=40 then return unit end
        local last=raidHint[unit]
        if last and UnitExists(last) and UnitIsUnit(unit,last) then return last end
        for i = 1, 40 do
            local slot="raid" .. i
            if slot~=last and UnitExists(slot) and UnitIsUnit(unit,slot) then
                if last~=nil then raidHint[unit]=slot end
                return slot
            end
        end
    end
    return nil
end

function GetUnitRealHealth(unit)
    unit = unit or "target"

    -- 1. 反向映射到自己/宠物/队友/团友 token → 原生真值
    local trueUnit = ResolveToTrueUnit(unit)
    if trueUnit then
        if trueUnit~="player" and trueUnit~="pet" and UnitIsConnected and not UnitIsConnected(trueUnit) then
            return 0,0,"none"
        end
        local maximum=UnitHealthMax(trueUnit)
        if not maximum or maximum<=0 then return 0,0,"none" end
        return UnitHealth(trueUnit), maximum, "real"
    end

    -- 2. 末两项仅返回原 token 的原生读数，供文字渐变使用。队友映射值或估算值不能代替。
    local rawCur = UnitHealth(unit)
    local rawMax = UnitHealthMax(unit)
    if rawMax == 0 then
        return 0, 0, "none", rawCur, rawMax
    end

    -- 3. max=100 (典型怪/友方玩家百分比模式) → 走 DFUI.libhealth 估算
    if rawMax == 100 then
        if DFUI and DFUI.libhealth and DFUI.libhealth.GetUnitHealth then
            local cur, max, found = DFUI.libhealth:GetUnitHealth(unit)
            if found then
                return cur, max, "real", rawCur, rawMax
            end
        end
        return rawCur, rawMax, "percent", rawCur, rawMax
    end

    -- 4. max≠100 且≠0:别的插件接管了 API 返回真值,直接信任
    return rawCur, rawMax, "real", rawCur, rawMax
end

-- 导出:判定一个 unit 是否具备"绝对血量"token(自己/宠物/小队/团队)
-- 治疗预读必须用它做守卫 —— 不能用 GetUnitRealHealth 的 status=="real",
-- 因为上面分支 3 对怪走 libhealth 估算时也会返回 "real",那是估算值,
-- 与预读的绝对治疗量不同量纲。
DFUI.ResolveToTrueUnit = ResolveToTrueUnit


-- ============================================================
-- DFUI.SocialRowColors — DF UI 设计规范配色（与 plans/9-10 一致）
-- ============================================================
-- 列表 row 字体配色（与 vanilla FriendsList + 项目其他面板对齐）
-- 注意：之前"主金/次金/暗金"是 DF 面板背景羊皮纸配色，不是列表字体规范
-- 主文字和次文字的字号、字效见角色表 rowMain、rowSub；这里只列颜色
-- 值是 DFUI.Typography 色板中的名字，创建 row 时才取颜色（本文件先于 typography.lua 载入）
DFUI.SocialRowColors = {
    main    = "white",      -- 白色（name 在线时被职业色覆盖，离线 fallback 白）
    next_   = "hint",       -- 次要文字（info/zone/lc）
    dim     = "disabled",   -- 离线灰
    online  = "green",      -- status 在线绿
    offline = "disabled",   -- status 离线灰
    afk     = "gold",       -- status AFK 黄
    dnd     = "red",        -- status DND 红
}

-- ============================================================
-- DFUI.CreateSocialRow(parent, opts) — DF retail 风格列表 row 工厂
-- ============================================================
-- 用途：Friend / Who / Guild 列表共用的单行 row 工厂
-- 设计：column-driven，左右双向链锚，hover/selected 内置
--
-- opts = {
--     name        = "DFUI_FriendRow1",       -- 可选全局名
--     frameLevel  = sf:GetFrameLevel() + 5,  -- 可选
--     columns = {
--         { name="dot",    type="texture",    width=9,  height=9,
--           anchor="LEFT", offsetX=4,
--           texture="Interface\\Buttons\\WHITE8X8" },
--         { name="title",  type="fontstring", width=100,
--           color="main",
--           anchor="LEFT", offsetX=5 },
--         { name="lc",     type="fontstring", width=80,
--           color="next_",
--           anchor="LEFT", offsetX=4 },
--         { name="status", type="fontstring", width=40,
--           color="next_",
--           anchor="RIGHT", offsetX=-6 },
--         { name="zone",   type="fontstring", width=80,
--           color="next_",
--           anchor="RIGHT", offsetX=-8 },
--     },
--     onLeftClick  = function(row) ... end,
--     onRightClick = function(row) ... end,
-- }
--
-- 返回：row Frame，含 row.dot / row.title / row.lc / ... 子元素
-- row:SetSelected(true/false) 切换选中视觉
-- ============================================================
local lastSocialRow
function DFUI.CreateSocialRow(parent, opts)
    opts = opts or {}
    local row = CreateFrame("Button", opts.name, parent)
    row:EnableMouse(true)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if opts.frameLevel then row:SetFrameLevel(opts.frameLevel) end

    -- 滚轮事件：直接改 sf 的 VerticalScroll + 调 opts.onWheel 手动触发列表 *_Update
    -- 不调 vanilla OnMouseWheel handler（vanilla 1.12 ScrollFrameTemplate_OnMouseWheel 访问
    -- self.scrollBar 但 FauxScrollFrame 没设此字段 → nil 报错）
    -- 不依赖 sb:SetValue → OnValueChanged → OnVerticalScroll → updateFunction 链路（vanilla
    -- 中间 handler 可能 broken），直接 SetVerticalScroll + 手动调对应 *_Update
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function()
        local p = row:GetParent()
        -- parent 是 vanilla ScrollFrame（friend/guild）：走 SetVerticalScroll；
        -- parent 是普通 Frame（who 全自制，offset 自管）：跳过滚动逻辑，仅靠 onWheel 翻页
        if p and p.SetVerticalScroll then
            local cur = p:GetVerticalScroll() or 0
            local step = 18  -- 一行高度（与 FIXED_ROW_H 一致）
            local newScroll = cur - arg1 * step  -- arg1=1 上滚（scroll 减）；arg1=-1 下滚（加）
            if newScroll < 0 then newScroll = 0 end
            -- 限制 max：从 ScrollBar 拿 maxValues
            local pname = p.GetName and p:GetName()
            local sb = pname and getglobal(pname.."ScrollBar")
            if sb and sb.GetMinMaxValues then
                local _, maxV = sb:GetMinMaxValues()
                if maxV and newScroll > maxV then newScroll = maxV end
            end
            p:SetVerticalScroll(newScroll)
            -- 同步 scrollbar value（让 scrollbar 视觉跟随，虽然我们 nuke 了视觉但其他逻辑可能依赖）
            if sb and sb.SetValue then sb:SetValue(newScroll) end
        end
        -- 调用 opts.onWheel：friend/guild 触发 *_Update；who 自管 offset 翻页
        if opts.onWheel then opts.onWheel() end
    end)

    -- hover highlight（金色 ADD）
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    hl:SetAllPoints(row)
    hl:SetAlpha(0.35)
    hl:SetBlendMode("ADD")
    row.hover = hl

    -- selected（蓝半透明 ADD，初始 Hide）
    local sel = row:CreateTexture(nil, "BACKGROUND")
    sel:SetTexture("Interface\\Buttons\\WHITE8X8")
    sel:SetAllPoints(row)
    sel:SetVertexColor(0.30, 0.50, 1.00, 0.30)
    sel:SetBlendMode("ADD")
    sel:Hide()
    row.sel = sel

    -- 创建列：LEFT 链从 row.LEFT 起，RIGHT 链从 row.RIGHT 起反向
    local prevLeft, prevRight = nil, nil
    local cols = opts.columns or {}
    for i = 1, table.getn(cols) do
        local col = cols[i]
        local element
        if col.type == "texture" then
            element = row:CreateTexture(nil, col.drawLayer or "OVERLAY")
            element:SetTexture(col.texture or "Interface\\Buttons\\WHITE8X8")
            if col.width  then element:SetWidth(col.width)  end
            if col.height then element:SetHeight(col.height) end
        else
            element = row:CreateFontString(nil, "OVERLAY")
            -- Give names priority over level, class, status and location.
            local style = DFUI.Typography
            style.Apply(element, col.name == "title" and "rowMain" or "rowSub")
            if col.width then element:SetWidth(col.width) end
            element:SetJustifyH(col.justifyH or (col.anchor == "RIGHT" and "RIGHT" or "LEFT"))
            if element.SetNonSpaceWrap then element:SetNonSpaceWrap(false) end
            element:SetTextColor(unpack(style[DFUI.SocialRowColors[col.color] or "white"]))
        end

        local anchor = col.anchor or "LEFT"
        if anchor == "LEFT" then
            if prevLeft then
                element:SetPoint("LEFT", prevLeft, "RIGHT", col.offsetX or 4, col.offsetY or 0)
            else
                element:SetPoint("LEFT", row, "LEFT", col.offsetX or 4, col.offsetY or 0)
            end
            prevLeft = element
        else  -- RIGHT
            if prevRight then
                element:SetPoint("RIGHT", prevRight, "LEFT", col.offsetX or -4, col.offsetY or 0)
            else
                element:SetPoint("RIGHT", row, "RIGHT", col.offsetX or -6, col.offsetY or 0)
            end
            prevRight = element
        end
        row[col.name] = element
    end

    -- OnClick 分发左/右键 + 自实现双击检测（vanilla 1.12 Button OnDoubleClick 不一定触发，
    -- 用 GetTime 记录上次 LeftButton 时间，<0.4s 内第二次视为双击）
    local lastLeftClick, lastName
    local function resetClick()
        if lastSocialRow==row then lastSocialRow=nil end
        lastLeftClick,lastName=nil,nil
    end
    HookScript(row,"OnHide",resetClick)
    row:SetScript("OnClick", function()
        if arg1 == "RightButton" then
            lastSocialRow=nil
            resetClick()
            if opts.onRightClick then opts.onRightClick(row) end
        else
            local now = GetTime and GetTime() or 0
            local dt = lastLeftClick and now - lastLeftClick
            if lastSocialRow==row and dt and dt > 0 and dt < 0.4 and row.name == lastName and opts.onDoubleClick then
                resetClick()
                opts.onDoubleClick(row)
            else
                lastSocialRow,lastLeftClick,lastName = row,now,row.name
                if opts.onLeftClick then opts.onLeftClick(row) end
            end
        end
    end)

    function row:SetSelected(on)
        if on then self.sel:Show() else self.sel:Hide() end
    end

    return row
end

-- ============================================================
-- DFUI.CreateActionButton — DF 风格文字操作按钮（红金属三段式 + 金色 OUTLINE 文字）
-- 10.1 UIPanelButton 的四态图集，每行 128×32，使用左上 80×22。
-- ============================================================
local AB_TEX = DFUI:GetInfoOrCons("tex").."panels\\df\\action_buttons.tga"
local AB_UP, AB_DOWN, AB_DISABLED, AB_HL = 0, 32, 64, 96

local function setActionFace(parts, row)
    local top, bottom = row/128, (row + 22)/128
    parts[1]:SetTexCoord(0, 12/128, top, bottom)
    parts[2]:SetTexCoord(12/128, 68/128, top, bottom)
    parts[3]:SetTexCoord(68/128, 80/128, top, bottom)
end

local function sizeActionCaps(parts, width)
    -- 默认左右各 12，专业和背包的窄按钮仍给中段保留空间。
    local cap = math.min(12, math.max(1, math.floor(width * 0.4)))
    parts[1]:SetWidth(cap)
    parts[3]:SetWidth(cap)
end

local function actionTextures(btn,atlas)
    local function make(layer)
        local t = btn:CreateTexture(nil, layer)
        t:SetTexture(atlas or AB_TEX)
        return t
    end
    local left, middle, right = make("BORDER"), make("BORDER"), make("BORDER")
    left:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
    right:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
    -- 原版 UIPanelButtonHighlightTexture 是一张铺满的叠加纹理。
    local hl = make("HIGHLIGHT")
    hl:SetAllPoints(btn)
    hl:SetTexCoord(0, 80/128, AB_HL/128, (AB_HL + 22)/128)
    hl:SetBlendMode("ADD")
    return {left, middle, right}, hl
end

-- 原生文字的颜色由客户端按阵营、职业或状态刷新时，只固定字体、字号和字效。
function DFUI.SetRoleFont(fs, role)
    if not fs then return end
    local style = DFUI.Typography
    local spec = style.style[role]
    fs:SetFont(style.face, spec.size, spec.effect == "outline" and "OUTLINE" or "")
    if spec.effect == "shadow" then style.Shadow(fs) else fs:SetShadowOffset(0, 0) end
end

-- 按钮文字按角色表 button 取色，危险操作（删除、放弃、清空、重置）用 danger。
-- 两种按钮都可以在创建前后调用。
function DFUI.SetButtonRole(btn, role)
    if not btn or btn.dfRole == role then return end
    btn.dfRole = role
    if btn.dfPaintLabel then btn.dfPaintLabel() end
end

-- 原位换肤，保留 FrameXML 的点击、快捷键、动态文案和启禁逻辑。
local function skinActionButton(btn)
    if not btn or btn._dfActionSkin then return end
    local label = btn:GetFontString()
    if not label then return end
    btn._dfActionSkin = true

    -- 原生模板会重设贴图，保留对象及脚本，仅将旧图透明化。
    local function mute(t)
        if t then t:SetAlpha(0) end
    end
    mute(btn:GetNormalTexture())
    mute(btn:GetPushedTexture())
    mute(btn:GetHighlightTexture())
    if btn.GetDisabledTexture then mute(btn:GetDisabledTexture()) end
    local name = btn:GetName()
    if name then
        -- UIPanelButtonTemplate2（帮助、按键绑定）使用独立的三段底图。
        mute(getglobal(name.."Left"))
        mute(getglobal(name.."Middle"))
        mute(getglobal(name.."Right"))
    end

    -- 原版图集的透明留边已为相邻按钮留出间距。
    local normal, hl = actionTextures(btn)
    function btn.dfPaintLabel()
        local style, role = DFUI.Typography, btn.dfRole or "button"
        btn:SetTextColor(style.Color(role))
        if btn.SetHighlightTextColor then btn:SetHighlightTextColor(style.Color(role, "hover")) end
        if btn.SetDisabledTextColor then btn:SetDisabledTextColor(style.Color(role, "disabled")) end
    end
    btn.dfPaintLabel()

    local row, text, width, height
    local function refresh()
        local en = btn:IsEnabled()
        local on = en and en ~= 0 or false
        local down = on and btn:GetButtonState() == "PUSHED"
        local state = not on and AB_DISABLED or (down and AB_DOWN or AB_UP)
        local availabilityChanged = (row == AB_DISABLED) ~= (state == AB_DISABLED)
        if row ~= state then
            row = state
            setActionFace(normal, row)
            hl:SetAlpha(on and 1 or 0)
        end
        -- 邮件的删除/退回共用同一按钮，帮助页会按标题动态调整宽度。
        local value, w, h = btn:GetText(), btn:GetWidth(), btn:GetHeight()
        if availabilityChanged or value ~= text or w ~= width or h ~= height then
            if w ~= width then sizeActionCaps(normal, w) end
            text, width, height = value, w, h
            DFUI.Typography.ActionLabel(label, value, w, h, false, nil, not on)
        end
    end
    -- 仅在可见时读取状态，变化时才重绘，不接管 Enable/Disable 或 OnClick。
    HookScript(btn, "OnUpdate", refresh)
    refresh()
end

-- 参数是已确认的文字操作按钮，跳过客户端没有提供的控件。
function DFUI.SkinActionButtons(...)
    for i = 1, arg.n do skinActionButton(arg[i]) end
end

-- scale 是所在面板自带的固定缩放，字号按缩放后的实际高度取档，再除以缩放。
function DFUI.CreateActionButton(parent, width, text, onClick, height, scale, atlas)
    local btn = CreateFrame("Button", nil, parent)
    local h = height or 24
    btn:SetWidth(width)
    btn:SetHeight(h)
    btn:SetFrameLevel(parent:GetFrameLevel() + 5)
    btn:RegisterForClicks("LeftButtonUp")

    local normal, hl = actionTextures(btn,atlas)
    sizeActionCaps(normal, width)
    setActionFace(normal, AB_UP)
    btn:SetScript("OnMouseDown", function()
        if btn.dfDisabled then return end
        setActionFace(normal, AB_DOWN)
    end)
    btn:SetScript("OnMouseUp", function()
        if btn.dfDisabled then return end
        setActionFace(normal, AB_UP)
    end)

    local label = btn:CreateFontString(nil, "OVERLAY")
    label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.label = label
    scale = scale or 1
    local target = label
    if scale ~= 1 then
        target = {
            SetFont = function(_, path, size, flags) label:SetFont(path, size/scale, flags) end,
            SetShadowColor = function(_, r, g, b, a) label:SetShadowColor(r, g, b, a) end,
            SetShadowOffset = function(_, x, y) label:SetShadowOffset(x, y) end,
        }
    end
    local lastText, lastSize, lastWidth, lastHeight
    local function styleLabel(value, maxSize, w, h)
        lastText, lastSize, lastWidth, lastHeight = value, maxSize, w, h
        -- ActionLabel 从宽度里扣除 16 个单位的内边距，先补回缩放后多扣的部分。
        DFUI.Typography.ActionLabel(target, value, w*scale + 16*(1 - scale), h*scale, false, maxSize, btn.dfDisabled)
    end
    function btn:SetLabel(value, maxSize)
        local w, h = self:GetWidth(), self:GetHeight()
        if value == lastText and maxSize == lastSize and w == lastWidth and h == lastHeight then return end
        styleLabel(value, maxSize, w, h)
        label:SetText(value)
    end
    btn:SetLabel(text)

    if onClick then
        btn:SetScript("OnClick", function()
            if btn.dfDisabled then return end
            onClick(btn)
        end)
    end

    local hovered = false
    local function updateLabel()
        label:SetTextColor(DFUI.Typography.Color(btn.dfRole or "button",
            btn.dfDisabled and "disabled" or hovered and "hover" or nil))
    end
    btn.dfPaintLabel = updateLabel
    updateLabel()
    btn:SetScript("OnEnter", function() hovered = true; updateLabel() end)
    btn:SetScript("OnLeave", function() hovered = false; updateLabel() end)

    function btn:SetEnabledDF(on)
        local disabled = not on or on == 0
        if self.dfDisabled == disabled then return end
        self.dfDisabled = disabled
        styleLabel(lastText, lastSize, self:GetWidth(), self:GetHeight())
        setActionFace(normal, disabled and AB_DISABLED or AB_UP)
        hl:SetAlpha(disabled and 0 or 1)
        updateLabel()
    end

    return btn
end

-- ============================================================
-- DFUI.TruncateToWidth(text, maxW, font) — 像素级 UTF-8 截断 + 省略号
-- ============================================================
-- 1.12 无原生省略号截断。手动按 UTF-8 字符边界步进，用隐藏 FontString 测宽
-- （复用本项目已验证的 FontString:GetStringWidth，参考 tradeskill.lua / loot.lua）。
-- 对最终显示的整串测宽，避免重复计算描边和取整。极窄时优先保留可读字符。
-- 客户端中文为 UTF-8（汉字 3 字节，lead byte 0xE0-0xEF）；font 缺省为界面字体的正文字号。
local _dfuiMeasureFS = {}   -- 按 font 缓存测量 FontString（不同字体/字号宽度不同）
local function dfuiGetMeasureFS(font, size, flags)
    local path
    if size then path, font = font, nil end
    if font and type(font) ~= "string" then
        path, size, flags = font:GetFont()
        font = nil
    end
    if not font and not (path and size) then
        path, size, flags = DFUI.Typography.face, DFUI.Typography.body, ""
    end
    local key = path and size and (path .. ":" .. size .. ":" .. (flags or "")) or font
    local fs = _dfuiMeasureFS[key]
    if not fs then
        fs = UIParent:CreateFontString(nil, "ARTWORK", font)
        fs:Hide()
        if path and size then fs:SetFont(path, size, flags or "") end
        _dfuiMeasureFS[key] = fs
    end
    return fs, key
end

local truncCache = {}
local truncCount = 0
function DFUI.TruncateToWidth(text, maxW, font)
    if not text or text == "" or not maxW then return text or "" end
    if maxW <= 0 then return "" end
    -- 结果缓存：切 tab / 列表刷新会反复对同文本+同宽截断，命中缓存可跳过整个逐字符测宽循环
    local fs, fontKey = dfuiGetMeasureFS(font)
    local key = text.."\1"..maxW.."\1"..fontKey
    local cached = truncCache[key]
    if cached ~= nil then return cached end
    -- 单位名、错误消息持续变化，限制缓存大小。
    if truncCount >= 2048 then truncCache = {}; truncCount = 0 end
    truncCount = truncCount + 1
    fs:SetText(text)
    if (fs:GetStringWidth() or 0) <= maxW then truncCache[key] = text; return text end
    -- 省略号：优先单字符 …（U+2026），字体缺字形(测宽 0)则退回三点 ...
    local ell = "…"
    fs:SetText(ell)
    if (fs:GetStringWidth() or 0) <= 0 then ell = "..." end
    local result, i, n, reset = "", 1, string.len(text), ""
    while i <= n do
        local b = string.byte(text, i)
        local pair = b == 124 and string.sub(text,i,i+1)
        if pair == "|c" and string.find(string.sub(text,i+2,i+9),"^%x%x%x%x%x%x%x%x$") then
            reset, i = "|r", i+10
        elseif pair == "|r" then
            reset, i = "", i+2
        else
            i = i + (pair == "||" and 2 or b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1)
            if b > 32 then
                local prefix = string.sub(text,1,i-1)..reset
                local candidate = prefix..ell
                fs:SetText(candidate)
                if (fs:GetStringWidth() or 0) > maxW then
                    if result ~= "" then break end
                    -- 延用团队窄格的首字策略，保留可辨认的完整字符。
                    fs:SetText(prefix)
                    if (fs:GetStringWidth() or 0) <= maxW then result=prefix end
                    break
                end
                result = candidate
            end
        end
    end
    truncCache[key] = result
    return result
end

-- DFUI.MeasureWidth(text, font) — 测文本渲染像素宽（颜色码 |cff..|r 不计宽）。
-- 复用 TruncateToWidth 的测量 FontString。用于给 status 后缀预留宽度等。
function DFUI.MeasureWidth(text, font, size, flags)
    if not text or text == "" then return 0 end
    local fs = dfuiGetMeasureFS(font, size, flags)
    fs:SetText(text)
    return fs:GetStringWidth() or 0
end

-- ============================================================
-- DFUI.ApplyDiamondMetalBorder — DF 通用九宫格"金属边框 diamond metal"
-- 往现有 frame 贴一圈 DF 金属外框（4 角钻石 + 4 边金属条），对标 ApplyInnerFrame。
-- 素材：8 块原生 128×128 整图（media\tex\diamondmetal\frame_*），零大-atlas 切片。
-- 几何要点（已实测 alpha 包围盒，源自 uiframediamondmetal2x / vertical2x）：
--   · 角瓦片：L 形金属 + 钻石(尖伸到 row7/col6)，绘制为 cornerSize×cornerSize。
--   · 边瓦片：金属条厚 34/128、距外侧留 16/128 边距 → 边的"横轴"必须 = cornerSize，
--     仅拉伸长轴；金属条厚度内禀(随 cornerSize 等比)，方能与角无缝对齐。
--   · 默认 overhang = cornerSize/8 (=16/128)：金属外沿正好齐 frame 边界、钻石外凸(还原 DF)。
-- opts:
--   cornerSize (默认 64)      4 角定尺(正方)，控整体大小；素材 128 的 0.5x
--   edgeThickness (默认 cz)   边横轴尺寸；为无缝对齐应保持 = cornerSize，仅高级覆盖
--   tint (默认 {1,1,1,1})     染色；diamond metal 自带金属色默认不染
--   blendMode (默认 "BLEND")  深底提亮传 "ADD"(vertexColor 钳 1，提亮靠 ADD 不靠 tint>1)
--   drawLayer (默认 "OVERLAY")
--   levelOffset (默认 5)      borderFrame 层级 = frame 层级 + 此值
--   overhang (默认 cz/8)      角向 frame 外凸像素；边随角走，传 0 即齐平内贴
--   showBackground (默认关)   true 时给 frame 加深色底(挂 frame 背景层，不盖 border)
--   bgColor (默认暗蓝)        showBackground 的底色 {r,g,b,a}
--   name                      可选 borderFrame 全局名
-- 返回：borderFrame 挂 .corners={tl,tr,bl,br} / .edges={top,bot,left,right} / .bg(可选)
-- ============================================================
local DM_TEX = RIT_TEX .. "diamondmetal\\"

function DFUI.ApplyDiamondMetalBorder(frame, opts)
    opts = opts or {}
    local cz    = opts.cornerSize    or 64
    local et    = opts.edgeThickness or cz
    local tint  = opts.tint          or {1, 1, 1, 1}
    local blend = opts.blendMode     or "BLEND"
    local layer = opts.drawLayer     or "OVERLAY"
    local lvl   = opts.levelOffset   or 5
    local ov    = opts.overhang
    if ov == nil then ov = cz / 8 end
    local bgColor = opts.bgColor or {0.06, 0.06, 0.09, 0.90}

    local bf = CreateFrame("Frame", opts.name, frame)
    bf:SetAllPoints(frame)
    bf:SetFrameLevel(frame:GetFrameLevel() + lvl)

    if opts.showBackground then
        local bg = frame:CreateTexture(nil, "BACKGROUND")   -- 挂 frame 背景层，居 children 之下
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetAllPoints(frame)
        bg:SetVertexColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)
        bf.bg = bg
    end

    local function newTex(file)
        local t = bf:CreateTexture(nil, layer)
        t:SetTexture(DM_TEX .. file)
        t:SetTexCoord(0, 1, 0, 1)        -- 原生整图整张贴(非天赋版补 POT 的 UV 切片)
        t:SetBlendMode(blend)
        t:SetVertexColor(tint[1], tint[2], tint[3], tint[4] or 1)
        return t
    end

    -- 4 角（带 overhang 外凸；各自定尺 cz×cz）
    local tl = newTex("frame_corner_tl"); tl:SetWidth(cz); tl:SetHeight(cz); tl:SetPoint("TOPLEFT",     bf, "TOPLEFT",     -ov,  ov)
    local tr = newTex("frame_corner_tr"); tr:SetWidth(cz); tr:SetHeight(cz); tr:SetPoint("TOPRIGHT",    bf, "TOPRIGHT",     ov,  ov)
    local bl = newTex("frame_corner_bl"); bl:SetWidth(cz); bl:SetHeight(cz); bl:SetPoint("BOTTOMLEFT",  bf, "BOTTOMLEFT",  -ov, -ov)
    local br = newTex("frame_corner_br"); br:SetWidth(cz); br:SetHeight(cz); br:SetPoint("BOTTOMRIGHT", bf, "BOTTOMRIGHT",  ov, -ov)
    bf.corners = {tl=tl, tr=tr, bl=bl, br=br}

    -- 上下边（角间横向拉伸，高 et=cz；顶/底对齐角）
    local top = newTex("frame_edge_top"); top:SetHeight(et)
    top:SetPoint("TOPLEFT", tl, "TOPRIGHT", 0, 0); top:SetPoint("TOPRIGHT", tr, "TOPLEFT", 0, 0)
    local bot = newTex("frame_edge_bot"); bot:SetHeight(et)
    bot:SetPoint("BOTTOMLEFT", bl, "BOTTOMRIGHT", 0, 0); bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT", 0, 0)

    -- 左右边（角间纵向拉伸，宽 et=cz；左/右对齐角）
    local lft = newTex("frame_edge_left"); lft:SetWidth(et)
    lft:SetPoint("TOPLEFT", tl, "BOTTOMLEFT", 0, 0); lft:SetPoint("BOTTOMLEFT", bl, "TOPLEFT", 0, 0)
    local rgt = newTex("frame_edge_right"); rgt:SetWidth(et)
    rgt:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT", 0, 0); rgt:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT", 0, 0)
    bf.edges = {top=top, bot=bot, left=lft, right=rgt}

    return bf
end

-- ============================================================
-- DFUI.CreateDiamondMetalBorder — 建子 frame 再贴金属边框（对标 CreateRetailInset）
-- opts 透传给 ApplyDiamondMetalBorder，额外支持：
--   anchors {tlx,tly,brx,bry}  子 frame 相对 parent 的双锚定位(缺省 SetAllPoints)
--   followFrame / followFrames 跟随目标 frame 显隐(单个 / 多个互斥)
-- 返回 child frame；边框挂 child.border(.corners/.edges 在其上)。
-- ============================================================
function DFUI.CreateDiamondMetalBorder(parent, opts)
    opts = opts or {}
    local child = CreateFrame("Frame", opts.name, parent)
    local a = opts.anchors
    if a then
        child:SetPoint("TOPLEFT",     parent, "TOPLEFT",     a[1], a[2])
        child:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", a[3], a[4])
    else
        child:SetAllPoints(parent)
    end

    -- 浅拷贝 opts 去掉 name(避免与 child 重名)，转交 Apply
    local o2 = {}
    for k, v in pairs(opts) do o2[k] = v end
    o2.name = nil
    child.border = DFUI.ApplyDiamondMetalBorder(child, o2)

    -- 跟随显隐（可选）—— 复用 CreateRetailInset 同款逻辑
    local follows = opts.followFrames or (opts.followFrame and {opts.followFrame})
    if follows then
        local function checkVisible()
            for _, f in ipairs(follows) do
                if f and f:IsVisible() then child:Show(); return end
            end
            child:Hide()
        end
        checkVisible()
        for _, f in ipairs(follows) do
            if f then
                HookScript(f, "OnShow", checkVisible)
                HookScript(f, "OnHide", checkVisible)
            end
        end
    end

    return child
end

-- ============================================================
-- DFUI.CreateDiamondMetalHeader — DF 通用九宫格"金属标题座 header"
-- 水平 3-slice：左端帽(2钻石封左+上+下) + 中段tile(上下金属线+凹暗区,横向拉伸,承载标题) + 右端帽。
-- 默认骑在 parent 顶边居中(CENTER 锚 parent TOP)，可与 ApplyDiamondMetalBorder 组合：边框围一圈 + 标题座叠顶。
-- 素材：header_{left,tile,right}.tga，源 128×156(高非POT)补 POT 128×256 → SetTexCoord V 取 0..156/256。
-- opts:
--   width (默认 200)            标题座宽(由调用方按标题长度定)
--   height (默认 40)            标题座高
--   capWidth (默认 h*128/156)   端帽宽(保持钻石 aspect，勿令 2*capWidth>width)
--   text (默认无)               居中标题文字；返回的 .text 可后续 SetText 改
--   标题文字用界面字体的标题字号
--   textColor (默认色板 pale)    {r,g,b,a}
--   tint (默认 {1,1,1,1}) / blendMode("BLEND") / drawLayer("OVERLAY")
--   levelOffset (默认 6)        层级 = parent 层级 + 此值(比主边框 5 高一层叠顶部)
--   yOffset (默认 0)            垂直微调(默认 header 中心骑 parent 顶边)
--   name
-- 返回：header frame 挂 .left / .tile / .right / .text
-- ============================================================
local HDR_V = 156 / 256   -- 0.609375，header 内容高占补 POT(256) 的比例

function DFUI.CreateDiamondMetalHeader(parent, opts)
    opts = opts or {}
    local w     = opts.width      or 200
    local h     = opts.height     or 40
    local capW  = opts.capWidth   or (h * 128 / 156)
    local tint  = opts.tint       or {1, 1, 1, 1}
    local blend = opts.blendMode  or "BLEND"
    local layer = opts.drawLayer  or "OVERLAY"
    local lvl   = opts.levelOffset or 6
    local yoff  = opts.yOffset    or 0

    local hdr = CreateFrame("Frame", opts.name, parent)
    hdr:SetWidth(w)
    hdr:SetHeight(h)
    hdr:SetPoint("CENTER", parent, "TOP", 0, yoff)
    hdr:SetFrameLevel(parent:GetFrameLevel() + lvl)

    local function newTex(file)
        local t = hdr:CreateTexture(nil, layer)
        t:SetTexture(DM_TEX .. file)
        t:SetTexCoord(0, 1, 0, HDR_V)    -- 高补 POT(256)，取内容区前 156 行
        t:SetBlendMode(blend)
        t:SetVertexColor(tint[1], tint[2], tint[3], tint[4] or 1)
        return t
    end

    -- 中段先建(端帽覆盖其端部接缝)，横向拉伸
    local tile = newTex("header_tile")
    tile:SetPoint("TOPLEFT",     hdr, "TOPLEFT",      capW, 0)
    tile:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", -capW, 0)

    local left = newTex("header_left"); left:SetWidth(capW)
    left:SetPoint("TOPLEFT",    hdr, "TOPLEFT",    0, 0)
    left:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", 0, 0)

    local right = newTex("header_right"); right:SetWidth(capW)
    right:SetPoint("TOPRIGHT",    hdr, "TOPRIGHT",    0, 0)
    right:SetPoint("BOTTOMRIGHT", hdr, "BOTTOMRIGHT", 0, 0)

    hdr.left, hdr.tile, hdr.right = left, tile, right

    -- 内置居中标题文字（落在 tile 凹暗区）
    local fs = hdr:CreateFontString(nil, "OVERLAY")
    DFUI.Typography.Apply(fs, "windowTitle")
    local tc = opts.textColor
    if tc then fs:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1) end
    fs:SetPoint("CENTER", hdr, "CENTER", 0, 0)
    if opts.text then fs:SetText(opts.text) end
    hdr.text = fs

    return hdr
end
