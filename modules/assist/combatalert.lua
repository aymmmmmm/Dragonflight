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
    elseif t < fadeIn then f:SetAlpha(t / fadeIn)
    elseif t > fadeOutStart then f:SetAlpha((duration - t) / (duration - fadeOutStart))
    else f:SetAlpha(1) end
end

local function build()
    if banner then return end
    banner = art.Create(UIParent, "DFUIAssistCombatAlert")
    banner:SetPoint("TOP", UIParent, "TOP", 0, -170)
    banner:SetFrameStrata("HIGH")
    banner:SetScript("OnUpdate", function()
        art.Paint(this, this.timer + arg1)
    end)
end

DFUI.Assist:register({
    key = "uiCombatAlert",
    title = L["uiCombatAlert"],
    desc = L["uiCombatAlertDesc"],
    default = false,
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
