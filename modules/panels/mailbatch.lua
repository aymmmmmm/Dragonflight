setfenv(1, DFUI:GetEnv())

-- patch-9 的 GetSendMailItem / ClickSendMailItemButton 没有索引。
-- 首格始终是真实附件，其余格只记录背包位置，不提前移动或拆分物品。
local function message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI 邮箱：|r"..text)
end

local function bagItem(bag, slot)
    if not bag or bag < 0 or bag > 4 or not slot or slot < 1 then return end
    local texture, count, locked = GetContainerItemInfo(bag, slot)
    local link = GetContainerItemLink(bag, slot)
    if not link or not texture or locked then return end
    local _, _, name = string.find(link, "%[(.-)%]")
    if not name then return end
    return {bag=bag, slot=slot, link=link, name=name, texture=texture, count=count}
end

local function unchanged(item)
    local current = bagItem(item.bag, item.slot)
    return current and current.link == item.link and current.count == item.count
end

local function attached(item)
    local name, texture, count = GetSendMailItem()
    return name == item.name and texture == item.texture and count == item.count
end

local function hasPayment()
    return SendMailCODButton:GetChecked() or MoneyInputFrame_GetCopper(SendMailMoney) > 0
end

local function priceText(copper)
    return string.format("%d金%d银%d铜", math.floor(copper/10000), math.mod(math.floor(copper/100),100), math.mod(copper,100))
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

    local help=DFUI.tools.HelpButton(SendMailFrame,"批量寄送","拖入背包物品或右键添加，点击队列物品移除。最多 12 封，每封一组物品。不能寄钱或付款取信，已寄出无法撤销。")
    help:SetPoint("TOPLEFT",bg,"BOTTOMLEFT",181,75)
    SendMailFrame.batchHelp=help
    local restriction=SendMailFrame:CreateFontString(nil,"OVERLAY")
    restriction:SetFont(DFUI.Typography.face,12,"")
    restriction:SetTextColor(1,.79,.5)
    restriction:SetPoint("TOPLEFT",bg,"BOTTOMLEFT",15,50)
    restriction:SetText("不寄钱 · 不支持付款取信")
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
            local summary=first and (n+1).." 封 · 逐封计费" or "请先添加首格附件"
            if price then summary=summary.." · 约"..(n+1)*price.."铜" end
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
        SendMailMailButton:SetText(n > 0 and "批量寄送" or singleLabel)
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
        if not item or not unchanged(item) then return message("请从背包拖入完整的一组物品。") end
        if hasPayment() or StaticPopup_Visible("SEND_MONEY") then
            return message("批量寄送不能寄钱或付款取信，请先取消付款并清空金额。")
        end
        if table.getn(queue) >= 11 then return message("每批最多 12 件。") end
        for _, other in ipairs(queue) do
            if item.bag == other.bag and item.slot == other.slot then return message("该物品已在队列里。") end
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
            GameTooltip:SetText("附件已变动或暂不可用", 1, .3, .3)
            GameTooltip:AddLine("原附件："..item.link.." × "..item.count)
            GameTooltip:AddLine("请检查背包，点击移除后可重新添加。", 1, .82, 0)
        elseif item then
            GameTooltip:SetText(item.link.." × "..item.count)
            GameTooltip:AddLine("点击移除，物品仍在背包内。", 1, 0.82, 0)
        else
            GameTooltip:SetText("拖入背包物品或右键点击背包中的物品。")
            GameTooltip:AddLine("每件单独寄一封，最多 12 件，逐封收取邮资。", 1, 0.82, 0)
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
        slot.count = slot:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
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
        batch = nil
        worker:SetScript("OnUpdate", nil)
        shield:Hide()
        queue = {}
        refresh()
        SendMailFrame_CanSend()
        message(reason.."，已确认寄出 "..done.."/"..total.." 封。")
    end
    local cancel = DFUI.CreateActionButton(shield, 156, "停止寄送", function(btn)
        if batch and batch.waiting then
            batch.stopping = true
            btn:SetLabel("等待当前邮件寄送结果")
        else
            finish("已停止后续寄送")
        end
    end)
    cancel:SetPoint("CENTER", shield, "CENTER", 0, 0)

    local function validPrice(plan)
        return not hasPayment() and quote() == plan.price and GetMoney() >= plan.price
    end
    local function sendNext()
        local plan = batch
        local now = GetTime()
        if now > plan.deadline then return finish("等待超时，请核对已寄邮件，未自动重试") end
        if plan.waiting or now < plan.ready then return end
        if not SendMailFrame:IsVisible() or CursorHasItem() then return finish("窗口或鼠标状态变化，已停止") end
        local item = plan.items[plan.done + 1]
        if not plan.loaded then
            if GetSendMailItem() then return end
            if not unchanged(item) then return finish("背包物品发生变化，已停止") end
            PickupContainerItem(item.bag, item.slot)
            if not CursorHasItem() then return finish("无法拾取附件，已停止") end
            nativeClick()
            if CursorHasItem() then ClearCursor(); return finish("无法添加附件，已停止") end
            plan.loaded = true
            plan.ready = now + 0.2
            return
        end
        if not attached(item) or not validPrice(plan) then return finish("附件、邮资或金额变化，已停止") end
        -- 清掉上次单封寄送失败时客户端可能保留的付款状态。
        SetSendMailCOD(0)
        SetSendMailMoney(0)
        if batch ~= plan then return end
        plan.waiting = true
        plan.deadline = now + 12
        outstanding = plan.deadline
        cancel:SetLabel("停止寄送 "..(plan.done + 1).."/"..plan.total)
        SendMail(plan.to, plan.subject, plan.body)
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
        if event == "MAIL_SEND_SUCCESS" or event == "MAIL_FAILED" then outstanding = nil end
        if not batch then return end
        if event ~= "MAIL_SEND_SUCCESS" then
            finish("寄送中断")
        elseif batch.waiting then
            batch.done = batch.done + 1
            if batch.done == batch.total then return finish("寄送完成") end
            if batch.stopping then return finish("已停止后续寄送") end
            batch.waiting, batch.loaded = nil, nil
            batch.ready = GetTime() + 0.6
            batch.deadline = GetTime() + 10
        end
    end)
    HookScript(SendMailFrame, "OnHide", function()
        invalidate()
        if batch then return finish("发件箱已关闭") end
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
        text = "%s", button1 = "确认寄送", button2 = CANCEL, timeout = 0, hideOnEscape = 1,
        OnCancel = function() proposal = nil end,
        OnAccept = function()
            local plan = proposal
            proposal = nil
            if not plan or batch or not SendMailFrame:IsVisible() then return end
            if plan.to ~= SendMailNameEditBox:GetText() or plan.subject ~= SendMailSubjectEditBox:GetText()
                or plan.body ~= SendMailBodyEditBox:GetText() or not attached(plan.items[1])
                or not validPrice(plan) or GetMoney() < plan.price * plan.total then
                return message("邮件内容或邮资发生变化，请重新确认。")
            end
            for i = 2, plan.total do
                if not unchanged(plan.items[i]) then
                    checkAttachments()
                    return message("背包物品发生变化，请重新添加附件。")
                end
            end
            SendMailFrame.sendMode = "send"
            SendMailNameEditBox:ClearFocus()
            SendMailSubjectEditBox:ClearFocus()
            SendMailBodyEditBox:ClearFocus()
            batch = plan
            batch.ready, batch.deadline = 0, GetTime() + 10
            shield:Show()
            worker:SetScript("OnUpdate", sendNext)
        end,
    }
    SendMailMailButton:SetScript("OnClick", function()
        if batch or proposal then return end
        if outstanding and GetTime() <= outstanding then return message("请等待上一封邮件的寄送结果。") end
        if table.getn(queue) == 0 then return nativeSend() end
        local name, texture, count = GetSendMailItem()
        if not name then return message("请先在首格添加附件。") end
        if hasPayment() then return message("批量寄送不能寄钱或付款取信。") end
        local plan = {to=SendMailNameEditBox:GetText(), subject=SendMailSubjectEditBox:GetText(),
            body=SendMailBodyEditBox:GetText(), price=quote(), done=0, loaded=true,
            items={{name=name, texture=texture, count=count}}, total=table.getn(queue)+1}
        if not plan.price then return message("暂时无法确认邮资，请稍后重试。") end
        if plan.to == "" or plan.subject == "" then return message("请填写收件人和主题。") end
        for _, item in ipairs(queue) do table.insert(plan.items, item) end
        local cost = plan.price * plan.total
        if GetMoney() < cost then return message("邮资不足，需要 "..priceText(cost).."。") end
        DFUI.tools.CloseHelp(help)
        proposal = plan
        if not StaticPopup_Show(popup, "寄给 "..plan.to.."，共 "..plan.total.." 封。\n总邮资 "..priceText(cost)..
            "。每封附一组物品，主题和正文相同。\n已寄出的邮件无法撤销。") then proposal = nil end
    end)
    refresh()
end
