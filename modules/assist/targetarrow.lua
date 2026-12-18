----------------------------------------------------------------------
-- DFUI.Assist  --  Target Arrow Marker (目标箭头标记)
-- 移植自 STargetMark：在当前目标的姓名板上方贴一个箭头标记。
-- 兼容原版姓名板（扫描 WorldFrame 子框 + Nameplate-Border 判定）
-- 与 pfUI 姓名板（pfNamePlateN.istarget）。
-- 单一自管 OnUpdate 驱动，0.05s 节流；功能关闭即隐藏全部箭头。
----------------------------------------------------------------------

local OFFSET_X   = 0
local OFFSET_Y   = 5
local ARROW_W    = 50
local ARROW_H    = 60   -- 原版 = SIZE + 10

local TEX_PATH   = "Interface\\AddOns\\Dragonflight\\media\\tex\\assist\\"

-- 可选样式（第一项为默认，对应原版 STargetMark 的 Arrow2）
DFUI.Assist.TargetArrowStyles = {
    { name = "Arrow2",  zh = "红V双箭", en = "Red Chevron" },
    { name = "Arrow",   zh = "红色箭头", en = "Red Arrow" },
    { name = "Arrow16", zh = "红实心箭", en = "Solid Arrow" },
    { name = "Arrow4",  zh = "红色锥形", en = "Red Cone" },
    { name = "Arrow3",  zh = "绿色锥形", en = "Green Cone" },
    { name = "Arrow6",  zh = "蓝色V",   en = "Blue V" },
    { name = "Arrow13", zh = "紫色双箭", en = "Purple Chevron" },
    { name = "Arrow1",  zh = "红色准星", en = "Red Reticle" },
}

local arrows = {}   -- 已创建的箭头 texture 列表（用于换样式 / 一键隐藏）
local timer       = 0
local UPDATE_STEP = 0.05
local wasEnabled  = nil
local driver                                   -- 驱动 frame（load 时建一次）

----------------------------------------------------------------------
-- 样式
----------------------------------------------------------------------
local function CurrentStyleName()
    local db = DFUI.tempDB and DFUI.tempDB.Assist
    return (db and db.targetArrowStyle) or "Arrow2"
end

local function CurrentTexPath()
    return TEX_PATH .. CurrentStyleName()
end
DFUI.Assist.TargetArrowTexture=CurrentTexPath

function DFUI.Assist.GetTargetArrowStyleIndex()
    local cur = CurrentStyleName()
    local list = DFUI.Assist.TargetArrowStyles
    for i = 1, table.getn(list) do
        if list[i].name == cur then return i end
    end
    return 1
end

function DFUI.Assist.GetTargetArrowStyleLabel()
    local s = DFUI.Assist.TargetArrowStyles[DFUI.Assist.GetTargetArrowStyleIndex()]
    if not s then return "" end
    local loc = GetLocale()
    if loc == "zhCN" or loc == "zhTW" then return s.zh end
    return s.en
end

-- 重贴所有现存箭头的纹理（切换样式后调用）
local function ApplyStyle()
    local p = CurrentTexPath()
    for i = 1, table.getn(arrows) do
        arrows[i]:SetTexture(p)
    end
end
DFUI.Assist.ApplyTargetArrowStyle = ApplyStyle

-- 循环切换到下一个样式，写档案 + 即时重贴，返回新标签
function DFUI.Assist.CycleTargetArrowStyle()
    local list = DFUI.Assist.TargetArrowStyles
    local n    = table.getn(list)
    local idx  = math.mod(DFUI.Assist.GetTargetArrowStyleIndex(), n) + 1
    local name = list[idx].name
    DFUI.gui.Settings:Write("Assist", "targetArrowStyle", name)
    ApplyStyle()
    return DFUI.Assist.GetTargetArrowStyleLabel()
end

----------------------------------------------------------------------
-- 箭头
----------------------------------------------------------------------
local function MakeArrow(parent)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetTexture(CurrentTexPath())
    t:SetWidth(ARROW_W)
    t:SetHeight(ARROW_H)
    t:Hide()
    table.insert(arrows, t)
    return t
end

local function ArrowShow(namePlate)
    local rise=namePlate.arrowRise or 0
    if namePlate.Arrow.dfRise~=rise then
        namePlate.Arrow.dfRise=rise
        namePlate.Arrow:ClearAllPoints()
        namePlate.Arrow:SetPoint("BOTTOM", namePlate, "TOP", OFFSET_X, OFFSET_Y+rise)
    end
    namePlate.Arrow:Show()
end

local function HideAll()
    for i = 1, table.getn(arrows) do
        arrows[i]:Hide()
    end
end

local current
local function OnUpdate()
    timer = timer + arg1
    if timer < UPDATE_STEP then return end
    timer = 0

    if ShaguPlates or not DFUI.Assist:IsEnabled("uiTargetArrow") then
        if wasEnabled ~= false then HideAll(); wasEnabled = false end
        current=nil
        return
    end
    wasEnabled = true
    local candidate,conflict

    if pfUI and pfUI.nameplates then
        -- pfUI 姓名板：直接读 istarget 标志
        local index = 1
        while getglobal("pfNamePlate" .. index) do
            local np = getglobal("pfNamePlate" .. index)
            if np.Arrow == nil then np.Arrow = MakeArrow(np.health) end
            if np.istarget and np:IsVisible() then
                if candidate then conflict=true end
                candidate=np
            end
            index = index + 1
        end
    else
        local plates=DFUI_Libs.libnameplate
        local name=UnitExists("target") and not (UnitIsDead and UnitIsDead("target")) and UnitName("target")
        local twins,confirmed=0,nil
        for np,data in pairs(plates:Scan()) do
            local full=data.mode=="full" and data.view
            local target,exact=plates:ArrowTarget(np,data,name)
            if target~=nil then twins=twins+1 end
            local anchor=full or np
            if data.arrowAnchor and data.arrowAnchor~=anchor and data.arrowAnchor.Arrow then
                data.arrowAnchor.Arrow:Hide()
            end
            data.arrowAnchor=anchor
            if anchor.Arrow == nil then anchor.Arrow = MakeArrow(anchor) end
            if target then
                if exact then
                    if confirmed then conflict=true end
                    confirmed=anchor
                else candidate=anchor end
            end
        end
        candidate=confirmed or twins==1 and candidate
    end
    if conflict then candidate=nil end
    if current and current~=candidate then current.Arrow:Hide() end
    current=candidate
    if current then ArrowShow(current) end
end

----------------------------------------------------------------------
-- 注册：key=uiTargetArrow（load 建驱动 frame，OnUpdate 自门控）
----------------------------------------------------------------------
DFUI.Assist:register({
    key   = "uiTargetArrow",
    title = DFUI.Assist.L["uiTargetArrow"],
    desc  = DFUI.Assist.L["uiTargetArrowDesc"],
    default = false,
    load = function(self)
        if driver then return end
        driver = CreateFrame("Frame", "DFUIAssistTargetArrow", UIParent)
        driver:SetScript("OnUpdate", OnUpdate)
    end,
})
