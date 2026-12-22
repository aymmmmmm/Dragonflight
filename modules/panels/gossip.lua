setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Gossip", {
    enabled = {true},
})

DFUI:NewMod("Gossip", 5, function()
    DFUI.HideQuestMaterial(GossipFrameGreetingPanel)
    -- 共通换皮（与接任务/任务日志同款，视觉统一）
    local customBg = DFUI.SkinQuestStyleFrame(GossipFrame, {
        name     = "DFUI_GossipBg",
        buttonBar = true,
        greeting = true,
        panels   = {GossipFrameGreetingPanel, GossipFrame},
        portrait = GossipFramePortrait,
        nameText = GossipFrameNpcNameText,
        onClose  = function() HideUIPanel(GossipFrame) end,
    })
    DFUI.StyleQuestInk(GossipGreetingText)
    DFUI.StyleQuestOptions("GossipTitleButton", "GossipIcon", NUMGOSSIPBUTTONS or 32)
    -- 客户端在任务组之间插入隐藏的按钮。复用时它可能仍有上次长选项的高度。
    hooksecurefunc("GossipFrameUpdate", function()
        for i = 1, GossipFrame.buttonIndex - 1 do
            local row = getglobal("GossipTitleButton" .. i)
            if row then
                row:SetHeight(row:IsShown() and math.max(20, row:GetTextHeight() + 5) or 12)
            end
        end
        GossipGreetingScrollFrame:UpdateScrollChildRect()
    end, true)

    -- minimal 滚动条接管闲聊内容 ScrollFrame（GossipGreetingScrollFrame 普通 ScrollFrame）
    DFUI.AttachMinimalScrolls(GossipFrame, {
        {sf = "GossipGreetingScrollFrame", sb = "GossipGreetingScrollFrameScrollBar"},
    }, customBg)

    -- 告别按钮重定位（选项按钮 GossipTitleButton* 在 scrollchild 内随 scroll，不动）
    local gb = getglobal("GossipFrameGreetingGoodbyeButton")
    if gb and customBg then
        DFUI.SkinActionButtons(gb)
        gb:ClearAllPoints()
        gb:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -6, 4)
    end

    local callbacks = {}
    DFUI:NewCallbacks("Gossip", callbacks)
end)
