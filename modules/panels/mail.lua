setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Mail", {
    enabled = {true},
})

local function anchor(frame, point, relative, other, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, relative, other, x, y)
end

local function setupInbox(bg)
    DFUI.AttachPageWheel(InboxFrame, InboxPrevPageButton, InboxNextPageButton)
    -- 删除或领取最后一封信可能使末页消失。原生绘制从 pageNum 直接计算下标。
    hooksecurefunc("InboxFrame_Update", function()
        if InboxFrame.pageNum > 1 then
            local pages = math.ceil(GetInboxNumItems() / INBOXITEMS_TO_DISPLAY)
            InboxFrame.pageNum = math.max(1, math.min(InboxFrame.pageNum, pages))
        end
    end)
    local inset = DFUI.CreateRetailInset(bg, {anchors = {4, -58, -6, 4}, followFrame = InboxFrame})
    local paper = inset:CreateTexture(nil, "BORDER")
    paper:SetTexture("Interface\\AddOns\\Dragonflight\\media\\tex\\panels\\mail_inbox.blp")
    paper:SetPoint("TOPLEFT", inset, "TOPLEFT", 3, -4)
    paper:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -3, 3)
    paper:SetTexCoord(0, 320/512, 0, 356/512)

    -- 1.12 每封至多一件，钱和物品分别领取。倒序扫描，等上一笔实际变化才继续。
    local worker = CreateFrame("Frame", nil, InboxFrame)
    worker:RegisterEvent("MAIL_FAILED")
    worker:RegisterEvent("MAIL_CLOSED")
    local button, index, pending, nextTime
    local function previousMail(i)
        if i<2 then return end
        local _,_,sender,subject,money,cod,_,item=GetInboxHeaderInfo(i-1)
        return sender,subject,money,cod,item
    end
    local function stop(reason, keepPending)
        if not keepPending then pending = nil end
        if not index then return end
        index = nil
        worker:SetScript("OnUpdate", nil)
        button:SetLabel("全部打开")
        if reason then DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI 邮箱：|r"..reason) end
    end
    local function step()
        local now = GetTime()
        if now < nextTime then return end
        nextTime = now + 0.3
        if OpenMailFrame:IsVisible() then return stop("请先关闭读信窗口。", true) end
        local count = GetInboxNumItems()
        if pending then
            if count == pending.count - 1 then
                -- A different letter can disappear and shift the outstanding request down.
                local sender,subject,money,cod,item=previousMail(index)
                local prev=pending.previous
                if sender~=prev[1] or subject~=prev[2] or money~=prev[3] or cod~=prev[4] or item~=prev[5] then
                    return stop("收件箱列表已变化，请重新领取。",true)
                end
                index = index - 1
            elseif count ~= pending.count then
                return stop("收件箱列表已变化，请重新领取。")
            else
                -- 1.12 没有 IsCommandPending。新信补位时总数可能不变，不能把另一封信当作回执。
                local _, _, sender, subject, money, _, _, item = GetInboxHeaderInfo(index)
                if sender ~= pending.sender or subject ~= pending.subject then
                    return stop("收件箱列表已变化，请重新领取。")
                end
                if (pending.cash and (money or 0) > 0) or (not pending.cash and item and item ~= 0) then
                    if now > pending.deadline then stop("领取超时，已停止。请检查背包空间。") end
                    return
                end
            end
            pending = nil
        end
        index = math.min(index, count)
        while index > 0 do
            local _, _, sender, subject, money, cod, _, item, _, _, _, _, gm = GetInboxHeaderInfo(index)
            local cash = (money or 0) > 0
            if not gm and (cod or 0) == 0 and (cash or (item and item ~= 0)) then
                pending = {index = index, count = count, sender = sender, subject = subject, cash = cash,
                    previous = {previousMail(index)}, deadline = now + 8}
                if cash then TakeInboxMoney(index) else TakeInboxItem(index) end
                return
            end
            index = index - 1
        end
        if InboxFrame.pageNum > 1 then InboxFrame.pageNum = 1; InboxFrame_Update() end
        stop()
    end
    button = DFUI.CreateActionButton(InboxFrame, 120, "全部打开", function()
        -- 停止只取消后续操作，已发出的领取不能撤回。切页后重启仍等同一封的结果。
        if index then return stop(nil, true) end
        if pending and GetTime() > pending.deadline then pending = nil end
        index, nextTime = pending and pending.index or GetInboxNumItems(), 0
        button:SetLabel("停止领取")
        worker:SetScript("OnUpdate", step)
    end, 24)
    button:SetPoint("CENTER", bg, "BOTTOM", 0, 26)
    worker:SetScript("OnHide", function() stop(nil, true) end)
    worker:SetScript("OnEvent", function()
        if event == "MAIL_FAILED" then stop("领取失败，已停止。") else stop(nil,true) end
    end)
    return inset
end

local function setupSend(bg)
    local inset = DFUI.CreateRetailInset(bg, {anchors = {4, -80, -6, 27}, followFrame = SendMailFrame})
    local balance = CreateFrame("Frame", nil, inset)
    balance:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT", 7, 6)
    balance:SetWidth(161)
    balance:SetHeight(19)
    balance:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    balance:SetBackdropColor(0.05, 0.04, 0.03, 0.9)
    balance:SetBackdropBorderColor(0.63, 0.47, 0.23, 1)
    anchor(SendMailMoneyFrame, "BOTTOMRIGHT", bg, "BOTTOMLEFT", 171, 9)

    -- 保留原生输入框、焦点切换和数值校验，右侧预留硬币宽度。
    anchor(SendMailMoneyText, "TOPLEFT", bg, "BOTTOMLEFT", 15, 70)
    anchor(SendMailMoney, "TOPLEFT", bg, "BOTTOMLEFT", 20, 54)
    anchor(SendMailSendMoneyButton, "TOPLEFT", bg, "BOTTOMLEFT", 216, 66)
    local function coinBox(box, x, width)
        anchor(box, "TOPLEFT", SendMailMoney, "TOPLEFT", x, 0)
        box:SetWidth(width)
        box:SetTextInsets(0, 18, 0, 0)
        anchor(getglobal(box:GetName().."Right"), "RIGHT", box, "RIGHT", 0, 0)
        local regions = {box:GetRegions()}
        for _, region in ipairs(regions) do
            if region:GetObjectType() == "Texture" and string.find(region:GetTexture() or "", "UI%-MoneyIcons") then
                anchor(region, "RIGHT", box, "RIGHT", -4, 0)
                region:SetDrawLayer("ARTWORK")
            end
        end
    end
    coinBox(SendMailMoneyGold, 0, 70)
    coinBox(SendMailMoneySilver, 80, 48)
    coinBox(SendMailMoneyCopper, 138, 48)

    -- patch-9 的原分隔线右段是匿名纹理，跟随左段；再加一条分隔正文和附件。
    anchor(SendMailHorizontalBarLeft, "TOPLEFT", bg, "BOTTOMLEFT", 3, 87)
    local left = SendMailFrame:CreateTexture(nil, "BORDER")
    local right = SendMailFrame:CreateTexture(nil, "BORDER")
    for _, t in ipairs({left, right}) do
        t:SetTexture("Interface\\ClassTrainerFrame\\UI-ClassTrainer-HorizontalBar")
        t:SetHeight(16)
    end
    left:SetWidth(256)
    left:SetTexCoord(0, 1, 0, 0.25)
    right:SetWidth(75)
    right:SetTexCoord(0, 75/256, 0.25, 0.5)
    right:SetPoint("LEFT", left, "RIGHT", 0, 0)
    anchor(SendMailScrollFrame, "TOPLEFT", bg, "TOPLEFT", 9, -83)
    -- 客户端在每次刷新首格时调用 SetNormalTexture。
    local function cropAttachment()
        local icon = SendMailPackageButton:GetNormalTexture()
        if icon then DFUI.ItemArt.Icon(icon) end
    end
    if SendMailFrame_Update then hooksecurefunc("SendMailFrame_Update", cropAttachment, true) end
    cropAttachment()
    local function layout(rows)
        local extra = (rows - 1) * 44
        local height = 198 - extra
        SendMailScrollFrame:SetHeight(height)
        SendMailScrollChildFrame:SetHeight(height)
        for _, paper in ipairs({StationeryBackgroundLeft, StationeryBackgroundRight}) do
            paper:SetHeight(height)
            paper:SetTexCoord(0, 1, 0, height/256)
        end
        anchor(left, "TOPLEFT", bg, "TOPLEFT", 3, -277 + extra)
        anchor(SendMailPackageButton, "TOPLEFT", bg, "TOPLEFT", 15, -297 + extra)
    end
    DFUI.SetupMailBatch(bg, layout)
    return inset, balance
end

DFUI:NewMod("Mail", 5, function()
    local regions = {MailFrame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if texture and (string.find(texture, "UI%-ItemText") or string.find(texture, "UI%-Spellbook") or string.find(texture, "UI%-ClassTrainer")) then
                region:Hide()
            end
        end
    end

    MailFrameTab1:Hide()
    MailFrameTab2:Hide()
    InboxCloseButton:Hide()

    local customBg = DFUI.CreatePaperDollFrame("DFUI_MailBg", MailFrame, 384, 512, 1)
    customBg:SetPoint("TOPLEFT", MailFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", MailFrame, "BOTTOMRIGHT", -32, 75)
    DFUI.StylePanelTitle(customBg, InboxTitleText)
    DFUI.StylePanelTitle(customBg, SendMailTitleText)
    customBg.Bg:SetDrawLayer("BACKGROUND", -1)

    -- 邮件图标放入头像框
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if texture and string.find(texture, "Mail%-Icon") then
                DFUI.AttachPortrait(customBg, region)
                region:SetWidth(54)
                region:SetHeight(54)
                break
            end
        end
    end

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(MailFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    -- frame level 由下方 ApplyMailLevels 统一管，避免两处真值源

    customBg.tabInset = 14
    local tabInbox = customBg:AddTab(INBOX or "收件箱", function()
        MailFrameTab_OnClick(1)
    end)

    local tabSend = customBg:AddTab(SENDMAIL or "发信", function()
        MailFrameTab_OnClick(2)
    end)

    DFUI.HidePanelTextures(SendMailScrollFrame, {match = "UI%-Character%-ScrollBar"})
    local inboxInset = setupInbox(customBg)
    local sendInset, balance = setupSend(customBg)
    local function selectTab(tab)
        tabInbox:SetSelected(tab == tabInbox)
        tabSend:SetSelected(tab == tabSend)
        customBg.selectedTab = tab
    end
    HookScript(InboxFrame, "OnShow", function() selectTab(tabInbox) end)
    HookScript(SendMailFrame, "OnShow", function() selectTab(tabSend) end)

    -- 岩石底、内嵌背景和原生控件分层，避免换页后同级 frame 的覆盖顺序改变。
    -- 整棵子树按同一 delta 平移。1.12 SetFrameLevel 不递归子 frame，只抬父会让父子撞同层；
    -- 而把子控件统一压平到 base+1 又会毁掉 vanilla 自己的层次（如 SendMailScrollFrame 与其
    -- scrollchild SendMailBodyEditBox 会并成一层）→ 平移才能原样保留 vanilla 相对次序。
    local function ShiftSubtree(frame, delta, depth)
        if not frame or not frame.SetFrameLevel or depth > 8 then return end
        frame:SetFrameLevel(frame:GetFrameLevel() + delta)
        local kids = {frame:GetChildren()}
        for i = 1, table.getn(kids) do
            ShiftSubtree(kids[i], delta, depth + 1)
        end
    end

    -- 幂等：各层已在目标位时 delta=0 自然空转，可反复调用。
    -- 每次 OnShow 重算而不是登录时定一次：MailFrame 是 toplevel 面板，被抬升或被别的插件
    -- 改过 level 后能自愈，不用赌它一辈子不动。
    local function ApplyMailLevels()
        local base = MailFrame:GetFrameLevel()
        customBg:SetFrameLevel(base + 1)
        inboxInset:SetFrameLevel(base + 2)
        sendInset:SetFrameLevel(base + 2)
        balance:SetFrameLevel(base + 2)

        -- 遍历 MailFrame 全部子 frame 而不是只点名 InboxFrame/SendMailFrame：
        -- "发送/取消"这类按钮挂在谁名下（MailFrame 还是 SendMailFrame）无需假设，
        -- Turtle 魔改加的控件也一并覆盖 —— 不猜接口。
        local kids = {MailFrame:GetChildren()}
        for i = 1, table.getn(kids) do
            local kid = kids[i]
            if kid and kid ~= customBg and kid.GetFrameLevel then
                ShiftSubtree(kid, (base + 3) - kid:GetFrameLevel(), 1)
            end
        end

        -- 标签和关闭按钮高于内嵌背景及正文。
        tabInbox:SetFrameLevel(base + 5)
        tabSend:SetFrameLevel(base + 5)
        closeButton:SetFrameLevel(base + 5)
    end
    ApplyMailLevels()

    -- 滚动条在层级调整完成后创建。
    DFUI.AttachMinimalScrolls(MailFrame, {
        {sf = "SendMailScrollFrame", sb = "SendMailScrollFrameScrollBar"},
    })

    DFUI.SkinActionButtons(SendMailMailButton, SendMailCancelButton, StationeryPopupOkayButton, StationeryPopupCancelButton)
    CenterFrame(MailFrame)
    HookScript(MailFrame, "OnShow", function()
        customBg:Show()
        ApplyMailLevels()
    end)

    local callbacks = {}
    DFUI:NewCallbacks("Mail", callbacks)
end)
