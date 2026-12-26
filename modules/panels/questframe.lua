setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("QuestDialog", {
    enabled = {true},
})

-- 字体先于原生 SetText / UpdateScrollChildRect 设置，保留动态高度与逐字显示。
local headings = {
    "QuestTitleText", "QuestDetailObjectiveTitleText", "QuestDetailRewardTitleText",
    "QuestRewardTitleText", "QuestRewardRewardTitleText", "QuestProgressTitleText",
    "QuestProgressRequiredItemsText", "CurrentQuestsText", "AvailableQuestsText",
}
local body = {
    "GreetingText", "QuestDescription", "QuestObjectiveText", "QuestProgressText", "QuestRewardText",
    "QuestDetailItemChooseText", "QuestDetailItemReceiveText", "QuestDetailSpellLearnText",
    "QuestRewardItemChooseText", "QuestRewardItemReceiveText", "QuestRewardSpellLearnText",
}
local titles = {QuestTitleText = true, QuestRewardTitleText = true, QuestProgressTitleText = true}
local function prepareText()
    for _, name in ipairs(headings) do
        local title = getglobal(name)
        if title then
            DFUI.StyleQuestInk(title, titles[name] and "inkTitle" or "inkSection")
            title:SetWidth(285)
            title:SetHeight(0)
        end
    end
    for _, name in ipairs(body) do DFUI.StyleQuestInk(getglobal(name)) end
    for _, name in ipairs({"QuestDescription", "QuestObjectiveText", "QuestProgressText", "QuestRewardText"}) do
        local text = getglobal(name)
        if text then
            text:SetWidth(265)
            if text.SetSpacing then text:SetSpacing(2) end
        end
    end
    for _, name in ipairs({"QuestTitleText", "QuestProgressTitleText", "QuestRewardTitleText"}) do
        local title = getglobal(name)
        if title then
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT", title:GetParent(), "TOPLEFT", 10, -8)
        end
    end
    DFUI.StyleQuestOptions("QuestTitleButton", "Icon", MAX_NUM_QUESTS or 32)
end

-- 告示类任务的正文可能自带标题。仅在接取页去掉完全重复的独立首行。
local function trimOpeningTitle()
    if not QuestDescription or not QuestTitleText then return end
    local text = QuestDescription:GetText()
    local title = QuestTitleText:GetText()
    if not text or not title or title == "" then return end
    local _, last, first = string.find(text, "^([^\r\n]+)[\r\n]+")
    if first ~= title or not string.find(text, "%S", last + 1) then return end
    QuestDescription:SetText(string.sub(text, last + 1))
    -- 原生 OnShow 已启动逐字显示，重设文本后让同一动画继续控制接受按钮。
    if QuestFrameDetailPanel.fading then
        QuestDescription:SetAlphaGradient(0, QUEST_DESCRIPTION_GRADIENT_LENGTH)
    end
    QuestDetailScrollFrame:UpdateScrollChildRect()
end

-- 分隔线属于原生文字的父层，接取页随 TextAlphaDependentFrame 一起淡入。
local function rewardHeading(state)
    local title = getglobal(state .. "RewardTitleText")
    if not title then return end
    local line = title.dfRewardLine
    if not title:IsShown() then
        if line then line:Hide() end
        return
    end
    local start = title:GetStringWidth() + 12
    if start >= 260 then
        if line then line:Hide() end
        return
    end
    if not line then
        line = title:GetParent():CreateTexture(nil, "ARTWORK")
        title.dfRewardLine = line
        line:SetTexture(DFUI:GetInfoOrCons("tex") .. "panels\\df\\professions\\divider.tga")
        -- 仅采样原图的金线，避开上下的宽投影。
        line:SetTexCoord(0, 272/512, 4/16, 6/16)
        line:SetVertexColor(.55, .36, .14, .54)
        line:SetHeight(1)
    end
    line:ClearAllPoints()
    line:SetPoint("LEFT", title, "LEFT", start, 0)
    line:SetWidth(275 - start)
    line:Show()
end

local function styleItem(item)
    local icon = getglobal(item:GetName() .. "IconTexture")
    if not icon or item.dfQuestRim then return end
    -- 两列共用原生 UI-QuestItemNameFrame，保留客户端不可用时给底板和图标的红色。
    -- 原生按前一格右沿 +1、上行底沿 +2 排版，额外的高度留在图标下方。
    item:SetWidth(141)
    item:SetHeight(45)
    local plate = getglobal(item:GetName() .. "NameFrame")
    if plate then plate:SetWidth(119) end
    DFUI.ItemArt.Icon(icon)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", item, "TOPLEFT", 2, -2)
    icon:SetWidth(35)
    icon:SetHeight(35)
    local rim = item:CreateTexture(nil, "BORDER")
    item.dfQuestRim = rim
    DFUI.ItemArt.FitBorder(rim, icon, 35)
    DFUI.ItemArt.Border(rim, 1)
    local label = getglobal(item:GetName() .. "Name")
    if label then
        label:SetWidth(89)
        DFUI.Typography.Apply(label, "rowMain")
    end
end

-- 物品信息异步到达时也会触发 Items_Update。只更新边框，不碰原生可用性染色。
local function updateRims(state)
    for i = 1, MAX_NUM_ITEMS or 10 do
        local item = getglobal(state .. "Item" .. i)
        if item and item.dfQuestRim and item:IsShown() then
            local quality = 1
            if item.rewardType == "item" and (item.type == "choice" or item.type == "reward") then
                local _, _, _, value = GetQuestItemInfo(item.type, item:GetID())
                if type(value) == "number" and value >= 0 then quality = value end
            end
            DFUI.ItemArt.Border(item.dfQuestRim, quality)
        end
    end
end

DFUI:NewMod("QuestDialog", 5, function()
    -- 10.1 在按下完成时选中唯一奖励。扣款确认和多选校验仍走原生处理。
    hooksecurefunc("QuestRewardCompleteButton_OnClick", function()
        local count, choice = GetNumQuestChoices(), QuestFrameRewardPanel.itemChoice
        if count <= 1 then QuestFrameRewardPanel.itemChoice = count
        elseif not choice or choice < 1 or choice > count then QuestFrameRewardPanel.itemChoice = 0 end
    end)

    -- 共通换皮（青铜金属框/岩石底/羊皮纸/凹陷/头像/红关闭，同任务日志/商人）
    local customBg = DFUI.SkinQuestStyleFrame(QuestFrame, {
        name     = "DFUI_QuestBg",
        buttonBar = true,
        panels   = {QuestFrameDetailPanel, QuestFrameProgressPanel, QuestFrameRewardPanel, QuestFrameGreetingPanel, QuestFrame},
        portrait = QuestFramePortrait,
        nameText = QuestFrameNpcNameText,
        onClose  = function() HideUIPanel(QuestFrame) end,
    })

    prepareText()
    -- minimal 滚动条接管 4 个详情 ScrollFrame（哪个 panel 可见才更新）
    DFUI.AttachMinimalScrolls(QuestFrame, {
        {sf = "QuestDetailScrollFrame",   sb = "QuestDetailScrollFrameScrollBar"},
        {sf = "QuestProgressScrollFrame", sb = "QuestProgressScrollFrameScrollBar"},
        {sf = "QuestRewardScrollFrame",   sb = "QuestRewardScrollFrameScrollBar"},
        {sf = "QuestGreetingScrollFrame", sb = "QuestGreetingScrollFrameScrollBar"},
    }, customBg)

    -- 底部按钮重定位（锚 customBg 落在金属框内；左：接受/完成；右：拒绝/告别/取消）
    -- vanilla 详情页 Decline 锚定 Accept，且 panel OnShow 时重设 → hook 各 panel OnShow 在 vanilla 之后重定位
    local function place(name, left)
        local b = getglobal(name)
        if b and customBg then
            DFUI.SkinActionButtons(b)
            b:ClearAllPoints()
            b:SetFrameLevel(customBg:GetFrameLevel() + 20)  -- 提到 scrollframe 文字之上，防被奖励/任务文字盖住
            if left then
                b:SetPoint("BOTTOMLEFT", customBg, "BOTTOMLEFT", 6, 4)
            else
                b:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -6, 4)
            end
        end
    end
    local function repositionButtons()
        place("QuestFrameAcceptButton", true)
        place("QuestFrameDeclineButton", false)
        place("QuestFrameCompleteButton", true)
        place("QuestFrameCompleteQuestButton", true)
        place("QuestFrameGoodbyeButton", false)
        place("QuestFrameGreetingGoodbyeButton", false)
        place("QuestFrameCancelButton", false)
    end
    repositionButtons()
    local function refreshPanel()
        repositionButtons()
        DFUI.HideQuestMaterial(this)
        -- SetMaterial 根据任务物件覆写字色。统一羊皮纸后重置墨色，保留金钱不足的警告色。
        for _, list in ipairs({headings, body}) do
            for _, name in ipairs(list) do
                local text = getglobal(name)
                if text then text:SetTextColor(0, 0, 0) end
            end
        end
        if this == QuestFrameDetailPanel then
            trimOpeningTitle()
        elseif this == QuestFrameGreetingPanel then
            for i = 1, MAX_NUM_QUESTS or 32 do
                local row = getglobal("QuestTitleButton" .. i)
                if row and row:IsShown() then row:SetHeight(math.max(20, row:GetTextHeight() + 5)) end
            end
            QuestGreetingScrollFrame:UpdateScrollChildRect()
        end
    end
    if not QuestFrame._dfBtnHooked then
        QuestFrame._dfBtnHooked = true
        local btnPanels = {"QuestFrameDetailPanel", "QuestFrameProgressPanel", "QuestFrameRewardPanel", "QuestFrameGreetingPanel"}
        for i = 1, table.getn(btnPanels) do
            local p = getglobal(btnPanels[i])
            if p then HookScript(p, "OnShow", refreshPanel) end
        end
    end

    hooksecurefunc("QuestFrameItems_Update", function(state)
        if state ~= "QuestDetail" and state ~= "QuestReward" then return end
        DFUI.ResetQuestSpellArt(state)
        updateRims(state)
        rewardHeading(state)
        for _, suffix in ipairs({"RewardTitleText", "ItemChooseText", "ItemReceiveText", "SpellLearnText"}) do
            local text = getglobal(state .. suffix)
            if text then text:SetTextColor(0, 0, 0) end
        end
    end, true)

    -- 1.12 和巨龙的选中框都从物品左上角 (-8, 7) 起画。勾跟随唯一的原生
    -- 高亮框，换选、刷新、Shift 链接和 Ctrl 试穿都由客户端决定，避开右下角数量。
    local selected = QuestRewardItemHighlight
    if selected and not selected.dfCheck then
        -- 原图右沿在第 152 列，原生左偏 8。缩至 244 后，光晕止于卡片内。
        for _, region in ipairs({selected:GetRegions()}) do
            if region:GetObjectType() == "Texture" then region:SetWidth(244) end
        end
        local check = selected:CreateTexture(nil, "OVERLAY")
        selected.dfCheck = check
        check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        check:SetWidth(20)
        check:SetHeight(20)
        check:SetPoint("TOPLEFT", selected, "TOPLEFT", 8, -7)
    end

    -- 奖励/进度物品 hover：retail 极简，隐藏原生 HIGHLIGHT region
    local itemPrefixes = {"QuestRewardItem", "QuestProgressItem", "QuestDetailItem"}
    for _, prefix in ipairs(itemPrefixes) do
        for i = 1, 10 do
            local item = getglobal(prefix .. i)
            if item then
                styleItem(item)
                -- 1.12 的 Shift 分支会对法术调用物品链接接口。
                local click = prefix == "QuestRewardItem" and item:GetScript("OnClick")
                if click then
                    item:SetScript("OnClick", function()
                        if this.rewardType ~= "spell" then return click() end
                        if arg1=="LeftButton" and IsShiftKeyDown() and ChatFrameEditBox and ChatFrameEditBox:IsVisible()
                            and GetRewardSpell then
                            local _,name=GetRewardSpell()
                            if name and name~="" then ChatFrameEditBox:Insert(name) end
                        end
                    end)
                    DFUI.GuardPanelPress(item,function(b)
                        local id=b:GetID()
                        if b.rewardType=="spell" then
                            if not GetRewardSpell then return b.rewardType,id end
                            local _,name=GetRewardSpell()
                            return b.rewardType,id,GetTitleText and GetTitleText(),name
                        end
                        local link=b.type and id>0 and GetQuestItemLink and GetQuestItemLink(b.type,id)
                        return b.rewardType,b.type,id,GetTitleText and GetTitleText(),link
                    end)
                end
                for _, region in ipairs({item:GetRegions()}) do
                    if region.GetDrawLayer and region:GetDrawLayer() == "HIGHLIGHT" then
                        region:SetTexture(nil)
                        region:Hide()
                    end
                end
            end
        end
    end

    local callbacks = {}
    DFUI:NewCallbacks("QuestDialog", callbacks)
end)
