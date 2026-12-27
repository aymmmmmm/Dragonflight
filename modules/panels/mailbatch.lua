setfenv(1, DFUI:GetEnv())

-- patch-9 的 GetSendMailItem / ClickSendMailItemButton 没有索引。
-- 首格始终是真实附件，其余格只记录背包位置，不提前移动或拆分物品。
local function message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI "..DFUI.L("邮箱").." |r"..DFUI.L(text))
end

local function bagItem(bag, slot)
    if not bag or bag < 0 or bag > 4 or not slot or slot < 1 then return nil, DFUI.L("背包位置无效") end
    local texture, count, locked = GetContainerItemInfo(bag, slot)
    if locked then return nil, DFUI.L("背包格锁定"), true end
    local link = GetContainerItemLink(bag, slot)
    if not link then return nil, DFUI.L("原格无物品链接") end
    if not texture or not count or count == 0 then return nil, DFUI.L("原格物品信息不完整") end
    local _, _, name = string.find(link, "%[(.-)%]")
    if not name then return nil, DFUI.L("物品链接无名称") end
    return {bag=bag, slot=slot, link=link, name=name, texture=texture, count=count}
end

local function unchanged(item)
    local current, reason, locked = bagItem(item.bag, item.slot)
    if not current then return false, reason, locked end
    if current.link ~= item.link then return false, DFUI.L("物品链接改变") end
    if current.count ~= item.count then return false, DFUI.L("物品数量改变") end
    if current.texture ~= item.texture then return false, DFUI.L("物品图标改变") end
    return true
end

local function attached(item)
    local name, texture, count = GetSendMailItem()
    if name ~= item.name or texture ~= item.texture or count ~= item.count then return false end
    -- 原版 1.12 只有名称、图标、数量。提供附件链接的客户端还需匹配完整链接。
    return type(GetSendMailItemLink) ~= "function" or GetSendMailItemLink() == item.link
end

local function hasPayment()
    return SendMailCODButton:GetChecked() or MoneyInputFrame_GetCopper(SendMailMoney) > 0
end

local function priceText(copper)
    return string.format(DFUI.L("%d金%d银%d铜"), math.floor(copper/10000), math.mod(math.floor(copper/100),100), math.mod(copper,100))
end

function DFUI.SetupMailBatch(bg, layout)
    local slots, queue = {}, {}
    local picked, proposal, batch, outstanding
    local popup = "DFUI_SEND_MAIL_BATCH"
    local nativeClick = _G.ClickSendMailItemButton
    local nativeSend = SendMailMailButton:GetScript("OnClick")
    local singleLabel = SendMailMailButton:GetText()
    local worker = CreateFrame("Frame", nil, SendMailFrame)
    worker:RegisterEvent("MAIL_SEND_SUCCESS")
    worker:RegisterEvent("MAIL_FAILED")
    worker:RegisterEvent("MAIL_CLOSED")
    worker:RegisterEvent("BAG_UPDATE")
    worker:RegisterEvent("ITEM_LOCK_CHANGED")

    -- 正文按 Tab 仍可聚焦金额框，单独禁用鼠标不够。
    for _, box in ipairs({SendMailMoneyGold, SendMailMoneySilver, SendMailMoneyCopper}) do
        HookScript(box, "OnEditFocusGained", function()
            if table.getn(queue) > 0 then this:ClearFocus() end
        end)
        HookScript(box, "OnTextChanged", function()
            if table.getn(queue) > 0 and this:GetText() ~= "" then this:SetText("") end
        end)
    end

    local help=DFUI.tools.HelpButton(SendMailFrame,DFUI.L("批量寄送"),DFUI.L("拖入背包物品或右键添加，点击队列物品移除。最多 12 封，每封一组物品。不能寄钱或付款取信，已寄出无法撤销。"))
    help:SetPoint("TOPLEFT",bg,"BOTTOMLEFT",181,75)
    SendMailFrame.batchHelp=help
    local restriction=SendMailFrame:CreateFontString(nil,"OVERLAY")
    DFUI.Typography.Apply(restriction,"note")
    restriction:SetPoint("TOPLEFT",bg,"BOTTOMLEFT",15,50)
    restriction:SetText(DFUI.L("不寄钱 · 不支持付款取信"))
    help.restriction=restriction
    local function quote()
        if type(GetSendMailPrice)~="function" then return end
        local ok,value=pcall(GetSendMailPrice)
        if ok and type(value)=="number" and value>=0 and value==math.floor(value) then return value end
    end
    local function lockMoney(locked)
        if locked then
            MoneyInputFrame_ClearFocus(SendMailMoney)
            SendMailSendMoneyButton:Disable()
            SendMailCODButton:Disable()
        else
            SendMailSendMoneyButton:Enable()
            if GetSendMailItem() then SendMailCODButton:Enable() end
        end
        for _, box in ipairs({SendMailMoneyGold, SendMailMoneySilver, SendMailMoneyCopper}) do
            box:EnableMouse(not locked)
            box:SetAlpha(locked and 0 or 1)
        end
        if locked then
            restriction:Show()
            local n=table.getn(queue)
            local first=GetSendMailItem()
            local price=first and quote()
            local summary=first and string.format(DFUI.L("%d 封 · 逐封计费"),n+1) or DFUI.L("请先添加首格附件")
            if price then summary=summary.." · "..string.format(DFUI.L("约%d铜"),(n+1)*price) end
            SendMailMoneyText:SetText(summary)
        else
            restriction:Hide()
            SendMailMoneyText:SetText(AMOUNT_TO_SEND)
        end
    end

    -- 排队格只引用原物品。背包换位或数量变化时标记失效，不自动改寄新物品。
    local function paintAttachment(slot, item)
        local invalid = item and not unchanged(item)
        slot.invalid = invalid
        slot.icon:SetTexture(item and item.texture or nil)
        if item then DFUI.ItemArt.Icon(slot.icon) end
        slot.icon:SetAlpha(invalid and .35 or 1)
        slot.count:SetText(invalid and "|cffff4444!|r" or (item and item.count > 1 and item.count or ""))
    end

    local function refresh()
        local n = table.getn(queue)
        local rows = n >= 6 and 2 or 1
        layout(rows)
        for i = 1, 11 do
            local slot, item = slots[i], queue[i]
            if i < 7 * rows then
                slot:ClearAllPoints()
                slot:SetPoint("TOPLEFT", bg, "TOPLEFT", 15 + math.mod(i,7)*45, -297 + (rows-1-math.floor(i/7))*44)
                paintAttachment(slot, item)
                slot:Show()
            else
                slot:Hide()
            end
        end
        lockMoney(n > 0)
        SendMailMailButton:SetText(n > 0 and DFUI.L("批量寄送") or singleLabel)
    end

    local function invalidate()
        if proposal then
            proposal = nil
            StaticPopup_Hide(popup)
        end
    end

    local function addItem()
        local item = picked
        picked = nil
        ClearCursor()
        if batch then return end
        if not item or not unchanged(item) then return message(DFUI.L("请从背包拖入完整的一组物品。")) end
        if hasPayment() or StaticPopup_Visible("SEND_MONEY") then
            return message(DFUI.L("批量寄送不能寄钱或付款取信，请先取消付款并清空金额。"))
        end
        if table.getn(queue) >= 11 then return message(DFUI.L("每批最多 12 件。")) end
        for _, other in ipairs(queue) do
            if item.bag == other.bag and item.slot == other.slot then return message(DFUI.L("该物品已在队列里。")) end
        end
        invalidate()
        table.insert(queue, item)
        refresh()
    end

    -- 原生背包和 Bagshui 的右键寄信都先拾取，再调用同一个无参挂件接口。
    hooksecurefunc("PickupContainerItem", function(bag, slot)
        picked = nil
        if SendMailFrame:IsVisible() and not batch and not CursorHasItem() then
            picked = bagItem(bag, slot)
        end
    end)
    -- 拆分和从角色面板拿起的物品不是完整的背包格，清除之前记录的那组。
    -- hooksecurefunc 按函数地址保存原函数，两个挂钩不能共用同一个函数。
    hooksecurefunc("SplitContainerItem", function() picked = nil end)
    hooksecurefunc("PickupInventoryItem", function() picked = nil end)
    _G.ClickSendMailItemButton = function()
        if SendMailFrame:IsVisible() then
            if batch then return end
            invalidate()
            if CursorHasItem() and GetSendMailItem() then return addItem() end
        end
        picked = nil
        return nativeClick()
    end

    local function slotClick()
        if batch then return end
        if CursorHasItem() then
            _G.ClickSendMailItemButton()
        elseif queue[this:GetID()] then
            invalidate()
            table.remove(queue, this:GetID())
            GameTooltip:Hide()
            refresh()
        end
    end
    local function showAttachmentTip(slot)
        local item = queue[slot:GetID()]
        GameTooltip:SetOwner(slot, "ANCHOR_RIGHT")
        if slot.invalid and item then
            GameTooltip:SetText(DFUI.L("附件已变动或暂不可用"), 1, .3, .3)
            GameTooltip:AddLine(DFUI.L("原附件").."  "..item.link.." × "..item.count)
            GameTooltip:AddLine(DFUI.L("请检查背包，点击移除后可重新添加。"), 1, .82, 0)
        elseif item then
            GameTooltip:SetText(item.link.." × "..item.count)
            GameTooltip:AddLine(DFUI.L("点击移除，物品仍在背包内。"), 1, 0.82, 0)
        else
            GameTooltip:SetText(DFUI.L("拖入背包物品或右键点击背包中的物品。"))
            GameTooltip:AddLine(DFUI.L("每件单独寄一封，最多 12 件，逐封收取邮资。"), 1, 0.82, 0)
        end
        GameTooltip:Show()
    end
    for i = 1, 11 do
        local slot = CreateFrame("Button", nil, SendMailFrame)
        slots[i] = slot
        slot:SetID(i)
        slot:SetWidth(37)
        slot:SetHeight(37)
        local back = slot:CreateTexture(nil, "BACKGROUND")
        back:SetTexture("Interface\\Buttons\\UI-Slot-Background")
        back:SetTexCoord(0, 41/64, 0, 41/64)
        back:SetPoint("TOPLEFT", slot, "TOPLEFT", -1, 1)
        back:SetWidth(39)
        back:SetHeight(39)
        slot.icon = slot:CreateTexture(nil, "ARTWORK")
        slot.icon:SetAllPoints(slot)
        slot.count = DFUI.Typography.Apply(slot:CreateFontString(nil, "OVERLAY"), "count")
        slot.count:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -3, 3)
        slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        slot:SetScript("OnClick", slotClick)
        slot:SetScript("OnReceiveDrag", slotClick)
        slot:SetScript("OnEnter", function() showAttachmentTip(this) end)
        slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
        DFUI.GuardPanelPress(slot,function(b) return queue[b:GetID()] end)
    end

    local shield = CreateFrame("Frame", nil, SendMailFrame)
    shield:SetPoint("TOPLEFT", bg, "TOPLEFT", 3, -24)
    shield:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -4, 3)
    shield:SetFrameLevel(SendMailFrame:GetFrameLevel() + 15)
    shield:EnableMouse(true)
    local dim = shield:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints(shield)
    dim:SetTexture(0, 0, 0, 0.65)
    shield:Hide()

    local function finish(reason)
        if not batch then return end
        local done, total = batch.done, batch.total
        if done < total then
            local item = batch.items[done + 1]
            local phase = batch.waiting and DFUI.L("等待回执") or (batch.loaded and DFUI.L("核对附件") or DFUI.L("准备附件"))
            if batch.receipt then phase = DFUI.L("等待清空附件") end
            local pos = item.bag and " · "..DFUI.L("背包").." "..item.bag.."/"..item.slot or ""
            reason = DFUI.L(reason).." ("..string.format(DFUI.L("第 %d 封"),done+1).." · "..phase..pos..") · "..DFUI.L("已提交").." "..batch.sent
        end
        batch = nil
        worker:SetScript("OnUpdate", nil)
        shield:Hide()
        queue = {}
        refresh()
        SendMailFrame_CanSend()
        message(DFUI.L(reason).." · "..DFUI.L("已确认寄出").." "..done.."/"..total)
    end
    local cancel = DFUI.CreateActionButton(shield, 156, DFUI.L("停止寄送"), function(btn)
        if batch and batch.waiting then
            batch.stopping = true
            btn:SetLabel(DFUI.L("等待当前邮件寄送结果"))
        else
            finish(DFUI.L("已停止后续寄送"))
        end
    end)
    cancel:SetPoint("CENTER", shield, "CENTER", 0, 0)

    local function validDraft(plan)
        local name = SendMailNameEditBox:GetText()
        -- 原生界面在成功后清空草稿，挂件时重填主题。后续邮件仍使用确认时的快照。
        if plan.done > 0 then return name == "" or name == plan.to end
        return name == plan.to and SendMailSubjectEditBox:GetText() == plan.subject
            and SendMailBodyEditBox:GetText() == plan.body
    end
    local function received(plan)
        local confirmed = plan.receipt or GetTime()
        outstanding = nil
        plan.done = plan.done + 1
        plan.waiting, plan.loaded, plan.receipt = nil, nil, nil
        if plan.done == plan.total then return finish(DFUI.L("寄送完成")) end
        if plan.stopping then return finish(DFUI.L("已停止后续寄送")) end
        plan.ready = confirmed + 0.6
        plan.deadline = confirmed + 10
    end
    local function sendProblem(plan, item)
        if not SendMailFrame:IsVisible() then return DFUI.L("发件箱已关闭") end
        if CursorHasItem() then return DFUI.L("鼠标正持有物品，已停止") end
        if not validDraft(plan) then return DFUI.L("邮件内容已变化，请重新确认") end
        if hasPayment() then return DFUI.L("寄送金额或付款方式变化，已停止") end
        -- 空附件格的报价不能用来核对带附件的邮资。
        if not plan.loaded then return end
        if not attached(item) then return DFUI.L("实际附件不符，已停止") end
        if quote() ~= plan.price then return DFUI.L("邮资变化或无法确认，已停止") end
        if GetMoney() < plan.price then return DFUI.L("邮资不足，已停止") end
    end
    local function sendNext()
        local plan = batch
        if not plan then return end
        local now = GetTime()
        if now > plan.deadline then
            if plan.receipt then return finish(DFUI.L("回执后附件未清空，已停止，请核对已寄邮件")) end
            if plan.waiting then return finish(DFUI.L("回执超时，请核对已寄邮件，未自动重试")) end
            return finish(plan.locked and DFUI.L("等待背包格解锁超时，已停止") or DFUI.L("准备附件超时，已停止"))
        end
        if plan.receipt then
            -- 回执可能先于原生格清空。此前有超时未决的请求时，不能把迟到回执归给新附件。
            if not GetSendMailItem() then return received(plan) end
            if plan.uncertain or not attached(plan.items[plan.done + 1]) then
                return finish(DFUI.L("寄送结果与当前附件不符，已停止，请核对已寄邮件"))
            end
            return
        end
        if plan.waiting or now < plan.ready then return end
        local item = plan.items[plan.done + 1]
        local problem = sendProblem(plan, item)
        if batch ~= plan then return end
        if problem then return finish(problem) end
        if not plan.loaded then
            if GetSendMailItem() then return finish(DFUI.L("附件格被占用，已停止")) end
            -- 只等明确的锁定状态，不重置本封期限。解锁后重读原格，不按名称寻找替代品。
            local same, reason, locked = unchanged(item)
            if locked then
                if not plan.locked then cancel:SetLabel(DFUI.L("停止寄送 · 等待解锁")) end
                plan.locked = true
                return
            end
            plan.locked = nil
            if not same then return finish(DFUI.L(reason).." · "..DFUI.L("已停止")) end
            PickupContainerItem(item.bag, item.slot)
            if batch ~= plan then
                if CursorHasItem() then ClearCursor() end
                return
            end
            if not CursorHasItem() then return finish(DFUI.L("无法拾取附件，已停止")) end
            if GetSendMailItem() then ClearCursor(); return finish(DFUI.L("附件格被占用，已停止")) end
            nativeClick()
            if batch ~= plan then return end
            if CursorHasItem() then ClearCursor(); return finish(DFUI.L("无法添加附件，已停止")) end
            plan.loaded = true
            plan.ready = now + 0.2
            return
        end
        -- 清掉上次单封寄送失败时客户端可能保留的付款状态。
        SetSendMailCOD(0)
        if batch ~= plan then return end
        SetSendMailMoney(0)
        if batch ~= plan then return end
        cancel:SetLabel(DFUI.L("停止寄送 ")..(plan.done + 1).."/"..plan.total)
        problem = sendProblem(plan, item)
        if batch ~= plan then return end
        if problem then return finish(problem) end
        -- 先登记再调用。回执只推进当前等待中的一封，异常和超时都不重发。
        plan.sent = plan.sent + 1
        plan.uncertain = outstanding ~= nil
        plan.waiting = true
        plan.deadline = now + 12
        outstanding = plan.deadline
        SendMail(plan.to, plan.subject, plan.body)
    end
    -- 拾取、挂件和金额重置都可能触发其他插件的同步回调。
    local updating
    local function guardedSend()
        if updating then return end
        updating = true
        local ok, err = pcall(sendNext)
        updating = nil
        if not ok then
            finish(DFUI.L("寄送异常，已停止，请核对已寄邮件"))
            if DFUI.ReportError then
                DFUI:ReportError("Mail/Send", err)
            else
                local handler = DFUI.errors.GetHandler()
                if handler then pcall(handler, "[DFUI Mail/Send] "..tostring(err)) end
            end
        end
    end
    local function checkAttachments(bag)
        if batch then return end
        for i, item in ipairs(queue) do
            if not bag or item.bag == bag then
                local slot = slots[i]
                local wasInvalid = slot.invalid
                paintAttachment(slot, item)
                if wasInvalid ~= slot.invalid and GameTooltip and GameTooltip:IsOwned(slot) then
                    showAttachmentTip(slot)
                end
            end
        end
    end
    worker:SetScript("OnEvent", function()
        if event == "BAG_UPDATE" then return checkAttachments(arg1) end
        if event == "ITEM_LOCK_CHANGED" then return checkAttachments() end
        -- 切换标签只能停止后续寄送，不能撤回客户端已经发出的那封。
        if event == "MAIL_CLOSED" then
            invalidate()
            return finish(DFUI.L("邮箱已关闭"))
        end
        if event == "MAIL_FAILED" then
            -- 通用失败事件没有请求编号。只在本封已提交且尚未收到成功回执时判失败。
            -- 准备期间仍由拾取结果、实际附件和邮资校验决定能否继续。
            if batch and (not batch.waiting or batch.receipt) then return end
            outstanding = nil
            return finish(DFUI.L("客户端报告寄送失败 MAIL_FAILED"))
        end
        if event ~= "MAIL_SEND_SUCCESS" then return end
        if not batch then outstanding = nil; return end
        if batch.waiting then
            if GetTime() > batch.deadline then return finish(DFUI.L("回执超时，请核对已寄邮件，未自动重试")) end
            if GetSendMailItem() then
                batch.receipt = batch.receipt or GetTime()
            else
                received(batch)
            end
        end
    end)
    HookScript(SendMailFrame, "OnHide", function()
        invalidate()
        if batch then return finish(DFUI.L("发件箱已关闭")) end
        picked, queue = nil, {}
        refresh()
    end)
    hooksecurefunc("SendMailFrame_Update", function()
        if table.getn(queue) > 0 then
            checkAttachments()
            lockMoney(true)
        end
    end, true)

    StaticPopupDialogs[popup] = {
        text = "%s", button1 = DFUI.L("确认寄送"), button2 = CANCEL, timeout = 0, hideOnEscape = 1,
        OnCancel = function() proposal = nil end,
        OnAccept = function()
            local plan = proposal
            proposal = nil
            if not plan or batch or not SendMailFrame:IsVisible() then return end
            local problem = sendProblem(plan, plan.items[1])
            if problem then return message(problem) end
            if GetMoney() < plan.price * plan.total then return message(DFUI.L("整批邮资不足，请重新确认。")) end
            for i = 2, plan.total do
                local same, reason = unchanged(plan.items[i])
                if not same then
                    checkAttachments()
                    return message(string.format(DFUI.L("第 %d 封"),i).." · "..DFUI.L(reason).." · "..DFUI.L("请检查后重新确认。"))
                end
            end
            SendMailFrame.sendMode = "send"
            SendMailNameEditBox:ClearFocus()
            SendMailSubjectEditBox:ClearFocus()
            SendMailBodyEditBox:ClearFocus()
            batch = plan
            batch.ready, batch.deadline = 0, GetTime() + 10
            shield:Show()
            worker:SetScript("OnUpdate", guardedSend)
        end,
    }
    SendMailMailButton:SetScript("OnClick", function()
        if batch or proposal then return end
        if outstanding and GetTime() <= outstanding then return message(DFUI.L("请等待上一封邮件的寄送结果。")) end
        if table.getn(queue) == 0 then return nativeSend() end
        local name, texture, count = GetSendMailItem()
        if not name then return message(DFUI.L("请先在首格添加附件。")) end
        local link
        if type(GetSendMailItemLink) == "function" then
            link = GetSendMailItemLink()
            if not link then return message(DFUI.L("无法核对首格附件链接，请重新添加附件。")) end
        end
        if hasPayment() then return message(DFUI.L("批量寄送不能寄钱或付款取信。")) end
        local plan = {to=SendMailNameEditBox:GetText(), subject=SendMailSubjectEditBox:GetText(),
            body=SendMailBodyEditBox:GetText(), price=quote(), done=0, sent=0, loaded=true,
            items={{name=name, texture=texture, count=count, link=link}},
            total=table.getn(queue)+1}
        if not plan.price then return message(DFUI.L("暂时无法确认邮资，请稍后重试。")) end
        if plan.to == "" or plan.subject == "" then return message(DFUI.L("请填写收件人和主题。")) end
        for _, item in ipairs(queue) do table.insert(plan.items, item) end
        local cost = plan.price * plan.total
        if GetMoney() < cost then return message(DFUI.L("邮资不足，需要").." "..priceText(cost)) end
        DFUI.tools.CloseHelp(help)
        proposal = plan
        if not StaticPopup_Show(popup, string.format(DFUI.L("寄给 %s，共 %d 封。"),plan.to,plan.total)..
            "\n"..DFUI.L("总邮资").." "..priceText(cost).."\n"..DFUI.L("每封附一组物品，主题和正文相同。")..
            "\n"..DFUI.L("已寄出的邮件无法撤销。")) then proposal = nil end
    end)
    refresh()
end
