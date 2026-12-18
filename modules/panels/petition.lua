-- petition.lua — 请愿签名窗(PetitionFrame)换 DF 青铜框皮
-- 照 merchant 范式：换外框 + 头像 + 红关闭 + NPC名字，保留签名列表与 Sign/Cancel/Rename/Request 按钮
-- 参考 pfUI skins/blizzard/petition.lua（1.12 验证）

setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Petition", {
    enabled = {true},
})

DFUI:NewMod("Petition", 5, function()
    if not PetitionFrame then return end
    if PetitionFrame._dfPetitionSkinned then return end

    -- 隐藏原生背景纹理（跳过头像，避免误隐）
    local portrait = PetitionFramePortrait
    DFUI.HidePanelTextures(PetitionFrame, {skip = portrait})
    if PetitionFrame.DisableDrawLayer then PetitionFrame:DisableDrawLayer("BACKGROUND") end
    if PetitionFrameCloseButton then PetitionFrameCloseButton:Hide() end

    -- 青铜框：有头像用 frameStyle=1(带孔)，无头像用 2(无孔)，自适应免露岩石
    local customBg = DFUI.CreatePaperDollFrame("DFUI_PetitionBg", PetitionFrame, 384, 512, (portrait and 1) or 2, -1)
    customBg:SetPoint("TOPLEFT", PetitionFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", PetitionFrame, "BOTTOMRIGHT", -32, 55)

    -- 头像（复用工厂，青铜框当圆环）
    -- GuildCharter-Icon has a baked shadow outside the metal rim at its native 58.
    if portrait then
        portrait:SetWidth(54)
        portrait:SetHeight(54)
        DFUI.AttachPortrait(customBg, portrait)
    end

    DFUI.StylePanelTitle(customBg, PetitionFrameNpcNameText)

    -- 红关闭
    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(PetitionFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    DFUI.SkinActionButtons(
        PetitionFrameCancelButton, PetitionFrameSignButton,
        PetitionFrameRequestButton, PetitionFrameRenameButton
    )
    CenterFrame(PetitionFrame)
    HookScript(PetitionFrame, "OnShow", function() customBg:Show() end)

    PetitionFrame._dfPetitionSkinned = true
    local callbacks = {}
    DFUI:NewCallbacks("Petition", callbacks)
end)
