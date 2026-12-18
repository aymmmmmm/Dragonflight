setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

DFUI:NewDefaults("Bank", {
    enabled = {true},
})

DFUI:NewMod("Bank", 5, function()
    if DFUI.Inventory:External() and BankFrame:GetName()~="BankFrame" then return end
    local regions = {BankFrame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region:GetObjectType() == "Texture" and region ~= BankPortraitTexture then
            region:Hide()
        end
    end

    BankCloseButton:Hide()

    local customBg = DFUI.CreatePaperDollFrame("DFUI_BankBg", BankFrame, 370, 435, 1, -1)
    customBg:SetPoint("TOPLEFT", BankFrame, "TOPLEFT", 5, 0)
    customBg.Bg:SetDrawLayer("BACKGROUND", -1)

    DFUI.SkinActionButtons(BankFramePurchaseButton)
    CenterFrame(BankFrame)

    DFUI.AttachPortrait(customBg, BankPortraitTexture)

    DFUI.StylePanelTitle(customBg, BankFrameTitleText)

    local art = DFUI.ItemArt
    local highlightTex = TEX .. "actionbars\\HDActionBarBtn.tga"

    -- 原生 OnUpdate 每次都会重置 hasItem。空包位的占位图和购买提示保留原样。
    local function refresh(btn)
        if not btn or not btn.dfuiBankTrim then return end
        local icon = getglobal(btn:GetName() .. "IconTexture")
        if btn.hasItem then art.Icon(icon)
        else icon:SetTexCoord(0, 1, 0, 1) end
        art.SlotRim(btn, btn.dfuiBankTrim, btn.hasItem)
    end
    local function skin(name, bag)
        local btn, icon = getglobal(name), getglobal(name .. "IconTexture")
        if not btn or not icon then return end
        if not bag then
            btn.bg = btn:CreateTexture(nil, "BACKGROUND")
            btn.bg:SetTexture(highlightTex)
            btn.bg:SetAllPoints(btn)
        end
        icon:SetDrawLayer("BORDER")
        local border = btn:CreateTexture(nil, "ARTWORK")
        art.Border(border, nil)
        border:SetAllPoints(btn)
        btn.dfuiBankTrim = border
        refresh(btn)
    end
    for i = 1, NUM_BANKGENERIC_SLOTS or 24 do skin("BankFrameItem" .. i) end
    for i = 1, NUM_BANKBAGSLOTS or 6 do skin("BankFrameBag" .. i, true) end
    hooksecurefunc("BankFrameItemButton_OnUpdate", function() refresh(this) end, true)

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() CloseBankFrame() end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    local callbacks = {}
    DFUI:NewCallbacks("Bank", callbacks)
end)
