setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Mail", {
    enabled = {true},
})

local function anchor(frame, point, relative, other, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, relative, other, x, y)
end

local function mailIdentity(i)
    if not i or i<1 or i>GetInboxNumItems() then return end
    local icon,_,sender,subject,cash,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(i)
    local name,texture,count=GetInboxItem(i)
    local link=GetInboxItemLink and GetInboxItemLink(i)
    return i,sender,subject,icon,cash,cod,item,gm,name,texture,count,GetInboxNumItems(),link
end

-- Some 1.12 builds expose the display name but no attachment link. Never
-- delegate a failed modified click to the stock TakeInboxItem branch.
local function protectAttachment()
    local b=OpenMailPackageButton
    if not b or b.dfMailGuard then return end
    local click=b:GetScript("OnClick")
    if not click then return end
    b.dfMailGuard=true
    b:SetScript("OnClick",function()
        local i=InboxFrame.openMailID
        if not i or i<1 or i>GetInboxNumItems() then return end
        local ctrl,shift,alt=IsControlKeyDown(),IsShiftKeyDown(),IsAltKeyDown()
        if not (ctrl or shift or alt) then return click() end
        if arg1~="LeftButton" then return end
        local link=GetInboxItemLink and GetInboxItemLink(i)
        if ctrl then
            if link then DressUpItemLink(link)
            else DFUI.Inventory:Message(DFUI.L("邮件附件缺少物品链接，无法试穿。")) end
        elseif shift and ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
            local text=link or GetInboxItem(i)
            if text then ChatFrameEditBox:Insert(text) end
        elseif alt then DFUI.HandleAltItemLink(arg1,link) end
    end)
    DFUI.GuardPanelPress(b,function() return mailIdentity(InboxFrame.openMailID) end)
end
DFUI.ProtectMailAttachment=protectAttachment

local function setupInbox(bg)
    protectAttachment()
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
    paper:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\mail_inbox.blp")
    paper:SetPoint("TOPLEFT", inset, "TOPLEFT", 3, -4)
    paper:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -3, 3)
    paper:SetTexCoord(0, 320/512, 0, 356/512)

    -- 1.12 每封至多一件，钱和物品分别领取。倒序扫描，等上一笔实际变化才继续。
    local worker = CreateFrame("Frame", nil, InboxFrame)
    worker:RegisterEvent("MAIL_FAILED")
    worker:RegisterEvent("MAIL_SHOW")
    worker:RegisterEvent("MAIL_CLOSED")
    worker:RegisterEvent("MAIL_INBOX_UPDATE")
    worker:RegisterEvent("UPDATE_PENDING_MAIL")
    local button, index, pending, nextTime, single
    -- 1.12 在查询冷却期内会在 CheckInbox 返回前同步重放缓存，空缓存不能否定新信通知。
    local checkingInbox, lastClaim, confirmedEmpty, newerNotice
    hooksecurefunc("CheckInbox", function() checkingInbox=true end)
    hooksecurefunc("CheckInbox", function() checkingInbox=nil end, true)
    -- 原生读信会让客户端在关窗时重新查询未读状态。只在「全部打开」最后一笔
    -- 已到账、原信仍可核对时触发一次，不对失败、替换、新到或未领取的信调用。
    local function recheckOnClose(p)
        if p~=pending or p.rechecked or single or not index or not MailFrame:IsVisible()
            or not GetInboxText or not HasNewMail or not HasNewMail() then return end
        local _,_,sender,subject,money,cod,_,item,read,_,_,_,gm=GetInboxHeaderInfo(1)
        if read or gm or not sender or not subject or sender~=p.sender or subject~=p.subject or (cod or 0)>0
            or (money or 0)>0 or (item and item~=0) then return end
        p.rechecked=true
        local ok,err=pcall(GetInboxText,1)
        if not ok then DFUI:ReportError("Mail/Unread",err) end
    end
    local function attachment(i,item)
        if not item or item==0 then return end
        local name,texture,count=GetInboxItem(i)
        return name,texture,count,GetInboxItemLink and GetInboxItemLink(i)
    end
    local function previousMail(i)
        if i<2 then return end
        local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(i-1)
        local prev={sender=sender,subject=subject,money=money,cod=cod,item=item,gm=gm}
        prev.name,prev.tex,prev.n,prev.link=attachment(i-1,item)
        return prev
    end
    local function matchesHeader(prev,sender,subject,money,cod,item,gm)
        return prev and sender==prev.sender and subject==prev.subject and money==prev.money
            and cod==prev.cod and item==prev.item and gm==prev.gm
    end
    local function matchesAttachment(prev,name,tex,n,link)
        -- 第一次枚举时物品资料可能未加载。只把已知且后来改变的字段判为换物。
        return (not prev.name or name==prev.name) and (not prev.tex or tex==prev.tex)
            and (not prev.n or n==prev.n) and (not prev.link or link==prev.link)
    end
    local function samePrevious()
        -- 同一发件人和主题下也可能是两件不同的装备。
        local i=pending.index-1
        if i<1 then return true end
        local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(i)
        local prev=pending.previous
        return matchesHeader(prev,sender,subject,money,cod,item,gm) and matchesAttachment(prev,attachment(i,item))
    end
    -- 两封信无法区分时，不能仅凭少一封就再取一次。原生先清金额或附件，再删空信。
    local function observeClaim()
        local p=pending
        local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(p.index)
        if not gm and (cod or 0)==0 and sender==p.sender and subject==p.subject
            and ((p.cash and (money or 0)==0) or (not p.cash and (not item or item==0))) then
            p.needsReceipt=nil
        end
    end
    -- 倒序领取时，已取完的高序号空信可能此时才删除。只校正封数，不提前推进。
    local function reconcileDeletion(count)
        local i=pending.index
        if single or count~=pending.count-1 or i>count then return end
        local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(i)
        -- 旧空信删除时，本封也可能已领钱或取走附件。仍须经 step 核对身份和余下附件。
        local same=money==pending.money and item==pending.item
        local cleared=(money or 0)==0 and ((pending.cash and item==pending.item)
            or (not pending.cash and (not item or item==0)))
        if not gm and (cod or 0)==0 and sender==pending.sender and subject==pending.subject
            and (same or cleared) and samePrevious() then
            pending.count=count
            pending.overlap=same
            return true
        end
    end
    local function stop(reason, keepPending)
        -- Even a single Shift-click may have reached the server before
        -- a close, a manual stop or an error in a hooked TakeInboxItem.
        if not keepPending or (not reason and pending and pending.failed and not pending.overlap) then pending = nil end
        if not index then return end
        index, single = nil, nil
        worker:SetScript("OnUpdate", nil)
        button:SetLabel(DFUI.L("全部打开"))
        if reason then DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI "..DFUI.L("邮箱").." |r"..DFUI.L(reason)) end
    end
    local function waitForClaim(now, timeout)
        -- 旧信删除和本笔回执挤在同一轮时，额外核对一次。期间不重发，也不延长超时。
        if pending.overlap and now<=pending.deadline then
            pending.overlap=nil
            return
        end
        if pending.failed then return stop("领取失败，已停止。") end
        if now > pending.deadline then stop(timeout) end
    end
    local function step()
        local now = GetTime()
        if now < nextTime then return end
        nextTime = now + 0.3
        if OpenMailFrame:IsVisible() then return stop("请先关闭读信窗口。", true) end
        local count = GetInboxNumItems()
        if single then
            if count~=single.count then return stop() end
            local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(index)
            local name,tex,n=GetInboxItem(index)
            if name~=single.name or tex~=single.tex or n~=single.n then return stop() end
            if gm or (cod or 0)>0 or sender~=single.sender or subject~=single.subject
                or item~=single.item or (money or 0)>single.money then return stop() end
            if pending and not pending.cash then
                return waitForClaim(now, "领取超时，请检查背包空间。")
            end
        end
        if pending then
            reconcileDeletion(count)
            if count == pending.count - 1 then
                -- A different letter can disappear and shift the outstanding request down.
                if pending.needsReceipt or not samePrevious() then
                    return stop("收件箱列表已变化，请重新领取。",true)
                end
                index = index - 1
            elseif count ~= pending.count then
                return stop("收件箱列表已变化，请重新领取。")
            else
                -- 1.12 没有 IsCommandPending。新信补位时总数可能不变，不能把另一封信当作回执。
                local _, _, sender, subject, money, cod, _, item, _, _, _, _, gm = GetInboxHeaderInfo(index)
                if sender ~= pending.sender or subject ~= pending.subject or gm or (cod or 0)>0 then
                    return stop("收件箱列表已变化，请重新领取。")
                end
                if pending.cash then
                    local name,tex,n,link=attachment(index,item)
                    if item~=pending.item or name~=pending.name or tex~=pending.tex or n~=pending.n
                        or link~=pending.link or (money or 0)>0 and money~=pending.money then
                        return stop("邮件附件或金额已变化，请重新领取。")
                    end
                elseif (money or 0)>0 then return stop("邮件金额已变化，请重新领取。") end
                if (pending.cash and (money or 0) > 0) or (not pending.cash and item and item ~= 0) then
                    return waitForClaim(now, "领取超时，已停止。请检查背包空间。")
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
                    money=money,item=item,previous=previousMail(index),deadline=now+8}
                local prev=pending.previous
                local similar=matchesHeader(prev,sender,subject,money,cod,item,gm)
                if cash or similar then
                    pending.name,pending.tex,pending.n,pending.link=attachment(index,item)
                end
                if similar then
                    pending.needsReceipt=matchesAttachment(prev,pending.name,pending.tex,pending.n,pending.link)
                end
                -- 倒序领到第 1 封时，先前的空信可能尚未移除，不能用总封数判断。
                lastClaim=index==1 and not newerNotice and pending or nil
                if cash then TakeInboxMoney(index) else TakeInboxItem(index) end
                return
            end
            if single then return stop() end
            index = index - 1
        end
        if InboxFrame.pageNum > 1 then InboxFrame.pageNum = 1; InboxFrame_Update() end
        stop()
    end
    local function guarded(action)
        local ok,err=pcall(action)
        if not ok then
            stop("领取异常，已停止，请核对背包和收件箱。",true)
            DFUI:ReportError("Mail/Inbox",err)
        end
    end
    local function guardedStep() guarded(step) end
    button = DFUI.CreateActionButton(InboxFrame, 120, DFUI.L("全部打开"), function()
        -- 停止只取消后续操作，已发出的领取不能撤回。切页后重启仍等同一封的结果。
        if index then return stop(nil, true) end
        if pending and GetTime() > pending.deadline then pending = nil end
        index, nextTime = pending and pending.index or GetInboxNumItems(), 0
        button:SetLabel(DFUI.L("停止领取"))
        worker:SetScript("OnUpdate", guardedStep)
    end, 24)
    button:SetPoint("CENTER", bg, "BOTTOM", 0, 26)
    local function bindMail(b)
        local click=b:GetScript("OnClick")
        b:SetScript("OnClick",function()
            if not IsShiftKeyDown() or arg1~="LeftButton" then return click() end
            local i=b.index
            if index or (pending and GetTime()<=pending.deadline) then
                b:SetChecked(InboxFrame.openMailID==i and 1 or nil)
                return
            end
            if not i or i<1 or i>GetInboxNumItems() then return end
            local _,_,sender,subject,money,cod,_,item,_,_,_,_,gm=GetInboxHeaderInfo(i)
            if gm or (cod or 0)>0 or (not (item and item~=0) and (money or 0)==0) then return click() end
            if OpenMailFrame:IsVisible() then HideUIPanel(OpenMailFrame) end
            b:SetChecked(nil)
            local name,tex,n=GetInboxItem(i)
            single={name=name,tex=tex,n=n,sender=sender,subject=subject,money=money or 0,item=item,count=GetInboxNumItems()}
            index,nextTime,pending=i,0,nil
            button:SetLabel(DFUI.L("停止领取"))
            worker:SetScript("OnUpdate",guardedStep)
            guardedStep()
        end)
        DFUI.GuardPanelPress(b,function() return mailIdentity(b.index) end)
        HookScript(b,"OnEnter",function()
            if GameTooltip:IsOwned(b) and not b.cod then
                GameTooltip:AddLine(DFUI.L("Shift + 左键领取本封附件和金币"),1,.82,0)
                GameTooltip:Show()
            end
        end)
    end
    for i=1,INBOXITEMS_TO_DISPLAY do
        local b=_G["MailItem"..i.."Button"]
        if b and b:GetScript("OnClick") then bindMail(b) end
    end
    worker:SetScript("OnHide", function() stop(nil, true) end)
    local function noteFailure()
        -- 手动停止或关窗后，上一封空信的删除也不能解锁本笔尚未确认的请求。
        if not pending or reconcileDeletion(GetInboxNumItems()) then return end
        if not index and not pending.overlap then pending=nil; return end
        -- 1.12 成功领取和删除空信也会触发 MAIL_FAILED。只记在当前请求上，
        -- 由下一次 step 核对到原金额或附件仍在时判失败。
        pending.failed=true
    end
    worker:SetScript("OnEvent", function()
        if event == "MAIL_SHOW" then
            lastClaim,confirmedEmpty,newerNotice=nil,nil,nil
            return
        end
        if event == "MAIL_CLOSED" then return stop(nil,true) end
        if event == "MAIL_FAILED" then return guarded(noteFailure) end
        if event == "UPDATE_PENDING_MAIL" then
            -- 通知可能先于新信列表到达。旧信的延迟删除不能覆盖这次通知。
            if lastClaim or confirmedEmpty or index or newerNotice then
                newerNotice=not HasNewMail or HasNewMail()
            end
            lastClaim=nil
            return
        end
        if event == "MAIL_INBOX_UPDATE" and not checkingInbox then
            local count=GetInboxNumItems()
            if pending and pending.needsReceipt and count==pending.count then guarded(observeClaim) end
            if lastClaim and (GetTime()>lastClaim.deadline or count>lastClaim.count) then lastClaim=nil end
            if confirmedEmpty and count>0 then newerNotice=nil end
            confirmedEmpty=count==0
            if confirmedEmpty then
                if not newerNotice and MiniMapMailFrame and (MailFrame:IsVisible() or lastClaim) then
                    MiniMapMailFrame:Hide()
                end
                lastClaim=nil
            elseif count==1 and lastClaim then
                recheckOnClose(lastClaim)
            end
        end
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
    local tabInbox = customBg:AddTab(INBOX or DFUI.L("收件箱"), function()
        MailFrameTab_OnClick(1)
    end)

    local tabSend = customBg:AddTab(SENDMAIL or DFUI.L("发信"), function()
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
