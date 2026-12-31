-- DFUI / target marker. Keep the 50 ms target scan independent of the
-- visual update, including when many identical nameplates are present.
local A=DFUI.Assist
local TEX_PATH=DFUI:GetInfoOrCons("tex").."assist\\"
local GAP=6
local hudX,hudY,hudScale=0,0,1

-- Dragonflight 10.1 atlas 1995, members 15037, 16373, 15038, pointing down.
-- Keep the existing saved keys. Each 58 px member is centered in a 128 px
-- texture. The 68 px window leaves room for the glow and the whole stroke.
A.TargetArrowStyles={
    {name="Arrow2", zh="琥珀金", en="Amber Gold", bottom=7},
    {name="Arrow",  zh="绯红",   en="Crimson",    bottom=8},
    {name="Arrow6", zh="冰银",   en="Frost Silver", bottom=7},
}
local styles=A.TargetArrowStyles
-- Resolve old profiles at read time, without rewriting the saved variables.
local indices={Arrow2=1,Arrow=2,Arrow6=3,Arrow16=2,Arrow4=2,Arrow1=2,Arrow13=3}
local function styleIndex(name)
    if not name then
        local db=DFUI.tempDB and DFUI.tempDB.Assist
        name=db and db.targetArrowStyle
    end
    return indices[name] or 1
end
A.GetTargetArrowStyleIndex=styleIndex
local function CurrentStyleName(name)
    return styles[styleIndex(name)].name
end
A.ResolveTargetArrowStyle=CurrentStyleName

-- Render the HUD draft on a real target too. The stored value is untouched
-- until Save, and closing the editor releases the draft.
local function renderStyle()
    if DFUI.hudParts and DFUI.hudParts.active then
        local prefs=DFUI.Interaction.editor.prefs
        if prefs and prefs.panel then return CurrentStyleName(prefs.panel["Assist.targetArrowStyle"]) end
    end
    return CurrentStyleName()
end
function A.TargetArrowTexture(name)
    return TEX_PATH..CurrentStyleName(name)
end
function A.GetTargetArrowStyleLabel(name)
    return DFUI.L(styles[styleIndex(name)].zh)
end

-- All styles have 42 px of opaque width. Float the art only, never the
-- nameplate, its buffs, the editor hit box or its saved anchor.
local SCALE=38/42
local PERIOD=1.55
local function float(t,elapsed)
    local lift=2.5*(1-math.cos(math.mod(elapsed,PERIOD)*(2*math.pi/PERIOD)))
    -- Reserve 7 px above the artwork so the halo stays inside the window at the peak.
    local v=(28+lift/SCALE)/128
    t:SetTexCoord(30/128,98/128,v,v+68/128)
end
A.FloatTargetArrow=float

local function previewTick()
    float(this.dfArrowPreview,GetTime())
end
function A.PreviewTargetArrow(host,t)
    host.dfArrowPreview=t
    if t then
        float(t,GetTime())
        host:SetScript("OnUpdate",previewTick)
    elseif host:GetScript("OnUpdate")==previewTick then
        host:SetScript("OnUpdate",nil)
    end
end

local arrows = {}   -- 已创建的箭头 texture 列表（用于换样式 / 一键隐藏）
local timer       = 0
local UPDATE_STEP = 0.05
local wasEnabled  = nil
local driver                                   -- 驱动 frame（load 时建一次）

-- 重贴所有现存箭头的纹理（切换样式后调用）
local function place(t)
    t:ClearAllPoints()
    local k=1
    if hudX~=0 or hudY~=0 then k=DFUI:UIParentToFrameScale(t:GetParent()) end
    t:SetPoint("BOTTOM",t.dfAnchor,"TOP",t.dfX+hudX*(k-1),t.dfY+hudY*(k-1)+t.dfRise)
end

function A.TargetArrowLayout(name)
    local scale=SCALE*hudScale
    return 68*scale,hudX,GAP-styles[styleIndex(name)].bottom*scale+hudY
end

local function paint(t,name)
    local size,x,y=DFUI.Assist.TargetArrowLayout(name)
    t:SetTexture(A.TargetArrowTexture(name))
    float(t,GetTime())
    t:SetWidth(size)
    t:SetHeight(size)
    t.dfX,t.dfY=x,y
    t.dfStyle = name
    if t.dfAnchor then place(t) end
end

DFUI.Assist.PaintTargetArrow = paint

local function ApplyStyle()
    local name=renderStyle()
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
    local name=renderStyle()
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
    if timer < UPDATE_STEP then
        if current then float(current.Arrow,GetTime()) end
        return
    end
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
    if current then
        ArrowShow(current)
        float(current.Arrow,GetTime())
    end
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
                        local size,x,y=DFUI.Assist.TargetArrowLayout(renderStyle())
                        return scene.canvas,"BOTTOM","CENTER",x,y+scene.arrowY,size,size
                    end
                    local size,x,y=DFUI.Assist.TargetArrowLayout(renderStyle())
                    if live() then
                        local k=DFUI:UIParentToFrameScale(current.Arrow:GetParent())
                        return current,"BOTTOM","TOP",(x-hudX)/k+hudX,(y-hudY+current.Arrow.dfRise)/k+hudY,size/k,size/k
                    end
                    return UIParent,"BOTTOM","CENTER",x,y+80,size,size
                end,
                preview=function(d,get,z)
                    local name=renderStyle()
                    local size=DFUI.Assist.TargetArrowLayout(name)*z/hudScale
                    d.targetArrow(0,0,size,name)
                end,
                paint=function(b)
                    if not b.sample then b.sample=b:CreateTexture(nil,"ARTWORK") b.sample:SetAllPoints(b) end
                    if live() and not sample() then
                        b.sample:Hide()
                        A.PreviewTargetArrow(b,nil)
                    else
                        b.sample:SetTexture(TEX_PATH..renderStyle())
                        b.sample:Show()
                        A.PreviewTargetArrow(b,b.sample)
                    end
                end})
        end
        refresh()
    end,
    refresh = refresh,
})
