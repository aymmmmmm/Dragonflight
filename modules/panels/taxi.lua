-- 航点地图可能延迟加载，只处理一次外框。原生 TaxiPortrait 跟随 npc 更新。
setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Taxi", {
    enabled = {true},
})

DFUI:NewMod("Taxi", 5, function()
    -- ▼ inset 锚点可调（改完 /reload 即时生效）
    local IN_L, IN_T, IN_R, IN_B = 6, -60, -16, 12  -- inset 锚点 左/上/右/下
    -- ▲

    local function ApplyTaxiTweaks(bg)
        if bg.portrait then bg.portrait:Hide() end
        if TaxiPortrait then
            TaxiPortrait:Show()
        else
            -- 缺少原生头像的版本只在打开地图时取交互 NPC。
            bg.dfTaxiPortrait = bg:CreateTexture(nil, "BORDER")
            bg.dfTaxiPortrait:SetWidth(58)
            bg.dfTaxiPortrait:SetHeight(58)
            DFUI.AttachPortrait(bg, bg.dfTaxiPortrait)
        end
        -- inset 微调
        local inset = getglobal("DFUI_TaxiBgInset")
        if inset then
            inset:ClearAllPoints()
            inset:SetPoint("TOPLEFT",     bg, "TOPLEFT",     IN_L, IN_T)
            inset:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", IN_R, IN_B)
        end
    end

    local function SkinTaxi()
        if not TaxiFrame or TaxiFrame._dfQuestSkinned then return end
        -- vanilla 飞行框关闭按钮真名 TaxiCloseButton（非 TaxiFrameCloseButton），工厂按名推导拿不到，必须显式隐
        if TaxiCloseButton then TaxiCloseButton:Hide() end
        -- 工厂 set-once 守护：只在 ADDON_LOADED（地图绘制前）真正换皮一次；之后早返回已存在 customBg。
        --   绝不每次重跑——重跑在地图绘制后会破坏航点地图内容（守护=地图保命机制）
        local bg = DFUI.SkinQuestStyleFrame(TaxiFrame, {
            name             = "DFUI_TaxiBg",
            width            = 384,
            height           = 512,
            panels           = {TaxiFrame},
            portrait         = TaxiPortrait,
            hideMatch        = "Taxi",       -- 只隐边框艺术，绝不全隐：保留 TaxiRouteMap/航点/连线
            skipParchment    = true,         -- inset 露航点地图，不要羊皮纸
            insetLevelOffset = 8,            -- 抬高 inset 描边浮于高 level 地图之上、bg 隐藏不挡地图
            nameText         = TaxiMerchant, -- 飞行管理员名
            onClose          = function() HideUIPanel(TaxiFrame) end,
        })
        ApplyTaxiTweaks(bg)
    end

    -- TaxiFrame 可能 LoadOnDemand：已存在则即时换，否则等 addon 加载 / 飞行打开
    if TaxiFrame then SkinTaxi() end
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:RegisterEvent("TAXIMAP_OPENED")
    f:SetScript("OnEvent", function()
        SkinTaxi()
        if TaxiFrame and TaxiFrame._dfQuestSkinned then
            f:UnregisterEvent("ADDON_LOADED")
            local face = TaxiFrame.dfCustomBg.dfTaxiPortrait
            if not face then
                f:UnregisterEvent("TAXIMAP_OPENED")
            elseif event == "TAXIMAP_OPENED" then
                face:SetTexture(nil)
                SetPortraitTexture(face, "npc")
            end
        end
    end)

    local callbacks = {}
    DFUI:NewCallbacks("Taxi", callbacks)
end)
