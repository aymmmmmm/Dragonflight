----------------------------------------------------------------------
-- DFUI.Assist  --  Target Arrow Marker (目标箭头标记)
-- 移植自 STargetMark：在当前目标的姓名板上方贴一个箭头标记。
-- 兼容原版姓名板（扫描 WorldFrame 子框 + Nameplate-Border 判定）
-- 与 pfUI 姓名板（pfNamePlateN.istarget）。
-- 单一自管 OnUpdate 驱动，0.05s 节流；功能关闭即隐藏全部箭头。
----------------------------------------------------------------------

-- Half-opacity bounds of the 128 px sources: left, top, right, bottom padding.
-- Scale uniformly. Preserve the soft halo outside these bounds.
local bounds = {
    Arrow2  = {5,4,5,2},     Arrow   = {29,7,31,14},
    Arrow16 = {30,12,32,14}, Arrow4  = {8,2,8,2},
    Arrow3  = {8,2,8,2},     Arrow6  = {35,36,28,29},
    Arrow13 = {27,19,28,18}, Arrow1  = {24,24,23,23},
}
local GAP = 6
local hudX,hudY,hudScale=0,0,1

local TEX_PATH   = DFUI:GetInfoOrCons("tex").."assist\\"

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
    local name = db and db.targetArrowStyle
    return bounds[name] and name or "Arrow2"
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
    return DFUI.L(s.zh)
end

-- 重贴所有现存箭头的纹理（切换样式后调用）
local function place(t)
    t:ClearAllPoints()
    local k=1
    if hudX~=0 or hudY~=0 then k=DFUI:UIParentToFrameScale(t:GetParent()) end
    t:SetPoint("BOTTOM",t.dfAnchor,"TOP",t.dfX+hudX*(k-1),t.dfY+hudY*(k-1)+t.dfRise)
end

function DFUI.Assist.TargetArrowLayout(name)
    name=name or CurrentStyleName()
    local l,top,r,bottom=unpack(bounds[name])
    local scale=(name=="Arrow1" and 36 or 46)/math.max(128-l-r,128-top-bottom)
    scale=scale*hudScale
    return 128*scale,(r-l)*scale/2+hudX,GAP-bottom*scale+hudY
end

local function paint(t,name)
    local size,x,y=DFUI.Assist.TargetArrowLayout(name)
    t:SetTexture(TEX_PATH..name)
    t:SetWidth(size)
    t:SetHeight(size)
    t.dfX,t.dfY=x,y
    t.dfStyle = name
    if t.dfAnchor then place(t) end
end

DFUI.Assist.PaintTargetArrow = paint

local function ApplyStyle()
    local name=CurrentStyleName()
    for i = 1, table.getn(arrows) do
        paint(arrows[i],name)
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
    paint(t,CurrentStyleName())
    t:Hide()
    table.insert(arrows, t)
    return t
end

local function ArrowShow(namePlate)
    local t=namePlate.Arrow
    local rise=namePlate.arrowRise or 0
    local name=CurrentStyleName()
    if t.dfStyle~=name then paint(t,name) end
    if t.dfRise~=rise or t.dfAnchor~=namePlate then
        t.dfAnchor,t.dfRise=namePlate,rise
        place(t)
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
-- 配置或档案切换时即时释放旧箭头，不等下一次轮询。
----------------------------------------------------------------------
local function refresh()
    if not driver then return end
    if DFUI.Assist:IsEnabled("uiTargetArrow") and not ShaguPlates then
        driver:SetScript("OnUpdate",OnUpdate)
    else
        driver:SetScript("OnUpdate",nil)
        HideAll()
        timer,current,wasEnabled=0,nil,false
    end
end
DFUI.Assist:register({
    key   = "uiTargetArrow",
    title = DFUI.Assist.L["uiTargetArrow"],
    desc  = DFUI.Assist.L["uiTargetArrowDesc"],
    load = function(self)
        if not driver then driver = CreateFrame("Frame", "DFUIAssistTargetArrow", UIParent) end
        if DFUI.hudParts then
            local function live() return current and current.Arrow and current.Arrow:IsVisible() end
            local function sample()
                local scene=DFUI.Interaction.editor.platePreview
                if scene and scene.panel:IsShown() then return scene end
            end
            local function sampleStyle()
                return DFUI.Interaction.editor.prefs.panel["Assist.targetArrowStyle"] or CurrentStyleName()
            end
            DFUI.hudParts:Bind({id="TargetArrow",label="目标箭头",category=6,parent="PlateSample",
                settings="Assist.targetArrowStyle Assist.uiTargetArrow",page="Assist.targetArrowStyle",live=live,
                apply=function(x,y,s)
                    hudX,hudY,hudScale=x,y,s
                    ApplyStyle()
                end,
                rect=function(v)
                    local scene=sample()
                    if scene then
                        local editor=DFUI.Interaction.editor
                        local enabled=editor.prefs.panel["Assist.uiTargetArrow"]
                        if enabled==nil then enabled=DFUI.Assist:IsEnabled("uiTargetArrow") end
                        if scene.mode==3 or editor.panelSample==editor.plateSample and not enabled then return end
                        local size,x,y=DFUI.Assist.TargetArrowLayout(sampleStyle())
                        return scene.canvas,"BOTTOM","CENTER",x,y+scene.arrowY,size,size
                    end
                    local size,x,y=DFUI.Assist.TargetArrowLayout()
                    if live() then
                        local k=DFUI:UIParentToFrameScale(current.Arrow:GetParent())
                        return current,"BOTTOM","TOP",(x-hudX)/k+hudX,(y-hudY+current.Arrow.dfRise)/k+hudY,size/k,size/k
                    end
                    return UIParent,"BOTTOM","CENTER",x,y+80,size,size
                end,
                preview=function(d,get,z)
                    local name=sampleStyle()
                    local size=DFUI.Assist.TargetArrowLayout(name)*z/hudScale
                    d.tile(0,0,size,size,TEX_PATH..name)
                end,
                paint=function(b)
                    if not b.sample then b.sample=b:CreateTexture(nil,"ARTWORK") b.sample:SetAllPoints(b) end
                    if live() and not sample() then b.sample:Hide()
                    else b.sample:SetTexture(TEX_PATH..sampleStyle()) b.sample:Show() end
                end})
        end
        refresh()
    end,
    refresh = refresh,
})
