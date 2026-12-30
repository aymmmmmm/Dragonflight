----------------------------------------------------------------------
-- DFUI.Assist  --  进战/脱战横幅
-- 移植 S_AlertCombat。进入战斗顶部弹红字"进入战斗"横幅，离开战斗弹
-- 绿字"离开战斗"，5 秒淡入淡出。横幅底图 CombatBG.tga 顶点染黄。
----------------------------------------------------------------------

local L = DFUI.Assist.L
local TEX = DFUI:GetInfoOrCons("tex").."ui\\CombatBG.tga"

local banner
local duration, fadeIn, fadeOutStart = 5, .5, 2
local art = {width=200, height=70, texture=TEX}
DFUI.Assist.CombatAlertArt = art

function art.Label(peace)
    local color = peace and DFUI.Typography.green or DFUI.Typography.red
    return L[peace and "combatLeave" or "combatEnter"], unpack(color)
end

function art.Create(parent, name)
    local f = CreateFrame("Frame", name, parent)
    f:Hide()
    f:SetWidth(art.width)
    f:SetHeight(art.height)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(TEX)
    bg:SetAllPoints(f)
    bg:SetVertexColor(1, 1, 0, 0.6)
    f.bg = bg

    local text = f:CreateFontString(nil, "ARTWORK")
    DFUI.Typography.Apply(text, "alert", nil, nil, 20)
    text:SetPoint("CENTER", f, "CENTER", 0, 2.5)
    f.text = text

    return f
end

function art.Cancel(f)
    f:Hide()
    f.timer = 0
    f:SetAlpha(0)
end

function art.Start(f, peace)
    local msg, r, g, b = art.Label(peace)
    f.text:SetText(msg)
    f.text:SetTextColor(r, g, b)
    f.timer = 0
    f:SetAlpha(0)
    f:Show()
end

function art.Paint(f, t)
    f.timer = t
    if t >= duration then art.Cancel(f)
    elseif t < fadeIn then f:SetAlpha((f.hudAlpha or 1)*t / fadeIn)
    elseif t > fadeOutStart then f:SetAlpha((f.hudAlpha or 1)*(duration - t) / (duration - fadeOutStart))
    else f:SetAlpha(f.hudAlpha or 1) end
end

local function build()
    if banner then return end
    banner = art.Create(UIParent, "DFUIAssistCombatAlert")
    banner:SetPoint("TOP", UIParent, "TOP", 0, -170)
    banner:SetFrameStrata("HIGH")
    if DFUI.hudParts then
        DFUI.hudParts:Bind({id="CombatBanner",label="战斗横幅",category=6,
            live=function() return banner:IsVisible() end,
            fields={{"alpha","不透明度",1,.05,1,.05}},
            settings="Assist.uiCombatAlert",page="Assist.uiCombatAlert",
            apply=function(x,y,s,v)
                banner.hudAlpha=v.alpha
                banner:SetScale(s)
                banner:ClearAllPoints()
                banner:SetPoint("TOP",UIParent,"TOP",x/s,(y-170)/s)
            end,
            preview=function(d,get,z)
                local w,h=art.width*z,art.height*z
                local label,r,g,b=art.Label(false)
                d.tile(0,0,w,h,TEX):SetVertexColor(1,1,0,.6*get("alpha"))
                d.text(label,0,0,w,h,20*z):SetTextColor(r,g,b,get("alpha"))
            end,
            rect=function(v) return banner,"CENTER","CENTER",0,0,art.width*v.scale,art.height*v.scale end,
            paint=function(b,v)
                if not b.sample then
                    b.sample=art.Create(b)
                    b.sample:SetPoint("CENTER",b,"CENTER",0,0)
                    art.Start(b.sample,false)
                    art.Paint(b.sample,1)
                end
                b.sample:SetScale(v.scale)
                b.sample:SetAlpha(v.alpha or 1)
                if banner:IsVisible() then b.sample:Hide() else b.sample:Show() end
            end})
    end
    banner:SetScript("OnUpdate", function()
        art.Paint(this, this.timer + arg1)
    end)
end

DFUI.Assist:register({
    key = "uiCombatAlert",
    title = L["uiCombatAlert"],
    desc = L["uiCombatAlertDesc"],
    cancel = function() if banner then art.Cancel(banner) end end,
    load = function(self)
        build()
    end,
    events = {
        PLAYER_REGEN_DISABLED = function(self)
            if banner then art.Start(banner, false) end
        end,
        PLAYER_REGEN_ENABLED = function(self)
            if banner then art.Start(banner, true) end
        end,
    },
})
