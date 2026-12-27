local I=DFUI.Inventory
function I:UpdateChecks(open)
    if MainMenuBarBackpackButton then MainMenuBarBackpackButton:SetChecked(open) end
    for i=0,3 do
        local b=_G["CharacterBag"..i.."Slot"]
        if b then b:SetChecked(open and GetContainerNumSlots(i+1)>0) end
    end
end
function I:Shown()
    return self.pack and self.pack:IsShown()
end
function I:Open(owner)
    if not self:Combined() then return end
    -- 自动开包的窗口可以重叠。手动打开的背包不归任何窗口关闭。
    if owner then
        -- Native and Assist can both open for this same merchant or mailbox.
        if self:Shown() and (not self.autoOpened or self.autoOpened[owner]) then return end
        self.autoOpened=self.autoOpened or {}
        self.autoOpened[owner]=true
    end
    local w=self.pack or self:MakePack()
    if not w:IsShown() then self.stockDirty=true end
    w:Show()
    self:UpdateChecks(true)
    self.dirty=true
end
function I:Close(owner)
    if owner then
        if not self.autoOpened or not self.autoOpened[owner] then return end
        self.autoOpened[owner]=nil
        if next(self.autoOpened) then return end
    end
    self.autoOpened=nil
    if self.pack then self.pack:Hide() end
end
function I:Toggle()
    if self:Shown() then self:Close() else self:Open() end
end

local function wrap(name,method,single)
    local original=_G[name]
    if type(original)~="function" then return end
    _G[name]=function(...)
        local bag=arg[1]
        if not I:Combined() or (single and (type(bag)~="number" or bag<0 or bag>4)) then
            return original(unpack(arg))
        end
        if single and bag>0 and GetContainerNumSlots(bag)==0 then return end
        if method=="Toggle" and IsOptionFrameOpen and IsOptionFrameOpen() then return end
        if method=="Open" and CanOpenPanels and not CanOpenPanels() then
            return original(unpack(arg))
        end
        if name=="OpenAllBags" then
            if not UIParent:IsVisible() then return end
            if bag then return I:Open() end
        end
        if name=="CloseAllBags" then
            I:Close()
            return original(unpack(arg)) -- also close native keys and bank bags
        end
        if name=="CloseBackpack" then
            if (MerchantFrame and this==MerchantFrame) or event=="MERCHANT_CLOSED" then return I:Close("merchant") end
            if ContainerFrame1 and ContainerFrame1.backpackWasOpen then return end
        end
        if name=="OpenBackpack" then
            -- MailFrame opens the backpack itself, but does not close it on hide.
            -- Remember ownership if the stock listener runs before Assist.
            local shown=I:Shown()
            if ContainerFrame1 then ContainerFrame1.backpackWasOpen=shown and 1 or nil end
            if (MerchantFrame and this==MerchantFrame) or event=="MERCHANT_SHOW" then return I:Open("merchant") end
            if event=="MAIL_SHOW" and DFUI.Assist:IsEnabled("autoBag") then return I:Open("mail") end
        end
        return I[method](I)
    end
end

-- Keep the real BankFrame logically open for stock item actions and the NPC.
-- Its geometry is restored for bag management and on every exit path.
function I:RestoreBank()
    if self.job and self.job.bank then self:Stop() end
    if self.bankState then
        local old=self.bankState
        self.bankState=nil
        old.frame:SetScale(old.scale)
        old.frame:SetAlpha(old.alpha)
        if self.refreshNative then self.refreshNative() end
    end
    if self.vault then self.vault:Hide() end
end
function I:NativeBank()
    if not self.atBank then return end
    self.managing=true
    self:RestoreBank()
    self.dirty=true
end
function I:BankActive()
    return self.atBank and self.bankState and self.vault:IsVisible() and BankFrame:IsVisible()
        and self:Combined() and self:Option("mergeBank") and DFUI:GetTempDB("Bank","enabled")
end
function I:BankView(rescan)
    -- A later bank event can fail during the scan, while the stock frame
    -- is already hidden. Keep both the read and the paint inside PaintBank.
    if self.atBank and (rescan or not self.bankList) then
        local list=self:Scan(self.bank,self.bankList)
        self:Record(list,"bank")
        self.bankList=list
    end
    if not self.atBank or self.managing or not self:Combined() or not self:Option("mergeBank")
        or not DFUI:GetTempDB("Bank","enabled") or not BankFrame:IsVisible() then
        self:RestoreBank()
        return
    end
    local w=self.vault or self:MakeVault()
    if not self.bankState then
        -- OpenAllBags opens 5..10 as well when talking to a banker. Only
        -- close these if the merged bank actually takes over this visit.
        for id=5,10 do
            if IsBagOpen(id) then self.nativeClose(id) end
        end
        self:SetLargePortrait(w,"npc","Interface\\Icons\\INV_Box_01")
        w.title:SetText((UnitExists and UnitExists("npc") and UnitName("npc")) or DFUI.L("银行"))
        self.bankState={frame=BankFrame,scale=BankFrame:GetScale(),alpha=BankFrame:GetAlpha()}
        BankFrame:SetAlpha(0)
        BankFrame:SetScale(.001)
        if self.refreshNative then self.refreshNative() end
    end
    w:Show()
    self:Render(w,self.bankList)
end

-- Staged slots run after BankView has returned. Protect every bank paint
-- and tell the panel worker to discard the batch if a step fails.
function I:PaintBank(paint,window,rescan)
    local ok,reason=pcall(paint,window,rescan)
    if not ok then
        if not self.managing then
            self:NativeBank()
            self:Message("已恢复原生银行，本次访问暂停合并。"..tostring(reason))
        end
        return true
    end
    return reason
end

function I:Refresh()
    self.dirty=nil
    self.moneyDirty,self.cooldownsDirty=nil,nil
    if not self:Active() then
        self.cursorPending,self.pendingData=nil,nil
        self:Stop()
        self.previous,self.previousSlots,self.incoming=nil,nil,nil
        self.fresh={}
        self.stockDirty=true
        self:Close()
        self:RestoreBank()
        if self.archive then self.archive:Hide() end
        return
    end
    -- Search, money and cooldown redraws can reuse the last physical scan.
    if self.cursorPending and not CursorHasItem() then self.stockDirty=true end
    -- Consume this batch before calling any hooks. A new BAG_UPDATE during
    -- scanning or painting must keep its request for the next physical scan.
    local rescan=self.stockDirty
    self.stockDirty=nil
    if rescan or not self.packList then
        self.cursorPending,self.pendingData=nil,nil
        self.packList=self:Scan(self.bags,self.packList)
        self:Record(self.packList,"bags")
    end
    if self.atBank then self:PaintBank(self.BankView,self,rescan) end
    if self:Shown() then
        self:Render(self.pack,self.packList)
        self:UpdateChecks(true)
    end
    if self.archive and self.archive:IsShown() then self:Render(self.archive) end
end
-- A cooldown tick does not change slot ownership, item art or the sort order.
-- Leave partially staged windows alone. Newly created buttons paint their own cooldown.
local function cooldowns(w)
    if not w or not w:IsShown() then return end
    for _,btn in pairs(w.buttons) do
        local s=btn.record
        if s and s.icon and s.bag~=-1 and btn.generation==w.generation then
            ContainerFrame_UpdateCooldown(s.bag,btn)
        end
    end
end

-- Only poll missing metadata between physical updates. A real event, a
-- partial/locked scan, a cursor release or the final retry always scans live.
local function waitingForInfo(self)
    local list=self.packList
    if self.stockDirty or self.cursorPending or self.atBank or self.retries>=10
        or not list or not list.pendingInfo or not list.complete then return false end
    for _,s in ipairs(list) do
        if s.locked then return false end
        if s.unresolved then
            local name,_,_,_,kind,_,limit=GetItemInfo(s.item)
            if name and kind and limit then return false end
        end
    end
    return true
end

-- A drop or a late item response need not generate another BAG_UPDATE.
-- Wait for an empty cursor, then retry incomplete/locked data at most ten times.
function I:Update(dt)
    if self.nativeDirty then self:UpdateReturnButton() end
    if next(self.glowing) then self:Pulse(dt) end
    if self.bankState and not BankFrame:IsVisible() then self:RestoreBank() self.dirty=true end
    -- Module management can change Items.enabled without invoking item callbacks.
    if self:Shown() or self.bankState then
        local enabled=self:Enhance("bagSearch")
        if enabled~=self.searchEnabled then self.searchEnabled,self.dirty=enabled,true end
    end
    if self.incoming then self:DispatchIncoming(dt) end
    if self.job then self:Step(dt) end
    if self.cursorPending or self.pendingData then
        self.retryDelay=(self.retryDelay or 0)+dt
        if self.retryDelay>=.25 then
            self.retryDelay=0
            if not CursorHasItem() and not self.job then
                self.retries=(self.retries or 0)+1
                if self.cursorPending or self.retries<=10 then
                    if not waitingForInfo(self) then self.stockDirty,self.dirty=true,true end
                else self.pendingData=nil end
            end
        end
    end
    -- Coalesce bursts of lock/unlock notifications while sorting. Step still
    -- validates the live inventory before each move. Stop forces a final paint.
    if self.job then
        local job=self.job
        job.paintDelay=(job.paintDelay or .1)+dt
        if job.paintDelay<.1 then return end
        if self.dirty then job.paintDelay=0 end
    end
    if self.dirty then
        self:Refresh()
    elseif self.moneyDirty or self.cooldownsDirty then
        local money,items=self.moneyDirty,self.cooldownsDirty
        self.moneyDirty,self.cooldownsDirty=nil,nil
        if money and (self:Shown() or self.bankState) then
            local value=GetMoney() or 0
            if self:Shown() then self:UpdateMoneyBar(self.pack,value) end
            if self.bankState then self:UpdateMoneyBar(self.vault,value) end
        end
        if items then
            cooldowns(self.pack)
            if self.bankState then self:PaintBank(cooldowns,self.vault) end
        end
    end
end
function I:Event(e)
    if e=="PLAYER_MONEY" then self.moneyDirty=true return end
    if e=="BAG_UPDATE_COOLDOWN" then self.cooldownsDirty=true return end
    if self.job and (e=="BAG_UPDATE" or e=="ITEM_LOCK_CHANGED" or e=="PLAYERBANKSLOTS_CHANGED") then
        self.job.wake=true
    end
    if e=="QUEST_LOG_UPDATE" or e=="MERCHANT_SHOW" or e=="MERCHANT_CLOSED" then
        if e=="QUEST_LOG_UPDATE" then
            self.questItems=nil
            for item,info in pairs(self.hints or {}) do if info.starter then self.hints[item]=nil end end
        end
        if e=="MERCHANT_SHOW" then self.incoming=nil end
        self.dirty=true
        return
    end
    if e=="BANKFRAME_OPENED" then
        self.incoming=nil
        self.atBank=true
        self.managing=nil
        self:Open("bank")
    elseif e=="BANKFRAME_CLOSED" or e=="PLAYER_LEAVING_WORLD" then
        if self.job and (e=="PLAYER_LEAVING_WORLD" or self.job.route or self.job.bank) then self:Stop() end
        -- BAG_UPDATE and BANKFRAME_CLOSED can be coalesced into one scan.
        if self.atBank then self.bankChanges=true end
        self.incoming=nil
        self.atBank=nil
        self.bankList=nil
        self:RestoreBank()
        if e=="PLAYER_LEAVING_WORLD" then self:Close() else self:Close("bank") end
        if e=="PLAYER_LEAVING_WORLD" then
            self.cursorPending,self.pendingData,self.dirty=nil,nil,nil
            self.moneyDirty,self.cooldownsDirty=nil,nil
            return
        end
    elseif e=="PLAYER_ENTERING_WORLD" then
        self.hints=nil
        self.previous=nil
        self.packList=nil
        self.previousSlots,self.incoming,self.questItems=nil,nil,nil
        self.fresh={}
    end
    self.stockDirty=true
    self.retryDelay,self.retries=0,0
    self.dirty=true
end

local function settingsChanged()
    if not I.ready then return end
    I:Stop()
    local active=I:Combined()
    if I.wasCombined and not active then
        I:Close()
        I:RestoreBank()
    elseif active and not I.wasCombined then
        I.managing=nil
        local open=false
        for id=0,4 do
            if IsBagOpen(id) then I.nativeClose(id) open=true end
        end
        if open then I:Open() end
    end
    I.wasCombined=active
    I.nativeDirty=true
    if not I:Option("rememberStock") then
        if I.archive then I.archive:Hide() end
        I.owner.bank,I.owner.bags=nil,nil
    end
    I.stockDirty,I.dirty=true,true
end

local modes={combined="组合",grouped="分类",separate="独立"}
function I:Command(input)
    if not self:Active() then self:Message("请启用 DFUI 背包并关闭 Bagshui 后重载") return end
    local cmd=string.lower(input or "")
    if cmd=="status" then self:SearchStatus()
    elseif cmd=="drag" then
        self.traceNextDrag=true
        self:Message("下次拖动组合背包时记录位移。卡住后继续向右拖，再松手。")
    elseif modes[cmd] then
        if self.job then self:Message("请先停止整理") return end
        if cmd~="separate" then self.managing=nil end
        DFUI.gui.Settings:Shortcut("Bags","inventoryMode",modes[cmd])
        if self:Combined() then self:Open()
        else
            OpenAllBags(true)
            self:Message("独立背包已开启，点击行囊头像上的「合并」或输入 /dfbags combined 返回")
        end
    elseif cmd=="bank" or cmd=="stock" then
        self:OpenHistory(cmd=="bank" and "bank" or "bags")
    elseif cmd=="" then
        if self:Combined() then self:Toggle() else OpenAllBags() end
    else self:Message("/dfbags  combined 组合 · grouped 分类 · separate 独立 · stock 库存 · bank 银行快照 · status 搜索状态") end
end
function I:Init()
    if self.initialized then return end
    self.initialized=true
    SLASH_DFUIINVENTORY1="/dfbags"
    SlashCmdList["DFUIINVENTORY"]=function(input) I:Command(input) end
    if self:External() or not (IsBagOpen and CloseBag and ToggleBag) then return end
    if not self:InitCache() then return end
    self.nativeClose=CloseBag
    self.ready=true
    self.wasCombined=self:Combined()
    -- Build only physical buttons. Never read item data, record a snapshot,
    -- show a window or change the native bag state during preparation.
    local bag,slot=0,1
    DFUI:PreparePanel(function()
        if not I:Combined() or I:Shown() or (I.pack and I.pack.generation) then return true end
        if not I.pack then I:MakePack(true) return end
        while bag<=4 and slot>(GetContainerNumSlots(bag) or 0) do
            bag,slot=bag+1,1
        end
        if bag>4 then return true end
        I:Slot(I.pack,{bag=bag,slot=slot}):Hide()
        slot=slot+1
    end)
    local function changed() I.nativeDirty=true end
    for i=1,NUM_CONTAINER_FRAMES or 12 do
        local frame=_G["ContainerFrame"..i]
        if frame then
            DFUI.env.HookScript(frame,"OnShow",changed)
            DFUI.env.HookScript(frame,"OnHide",changed)
        end
    end
    self.nativeDirty=true
    wrap("ToggleBackpack","Toggle")
    wrap("ToggleBag","Toggle",true)
    wrap("OpenBackpack","Open")
    wrap("OpenBag","Open",true)
    wrap("CloseBackpack","Close")
    wrap("CloseBag","Close",true)
    wrap("OpenAllBags","Toggle")
    wrap("CloseAllBags","Close")
    local f=CreateFrame("Frame")
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","BAG_UPDATE","BAG_UPDATE_COOLDOWN",
        "ITEM_LOCK_CHANGED","PLAYER_MONEY","BANKFRAME_OPENED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED",
        "PLAYERBANKBAGSLOTS_CHANGED","QUEST_LOG_UPDATE","MERCHANT_SHOW","MERCHANT_CLOSED"}) do f:RegisterEvent(e) end
    f:SetScript("OnEvent",function() I:Event(event) end)
    f:SetScript("OnUpdate",function() I:Update(arg1) end)
    DFUI:NewCallbacks("Bags",{inventoryMode=settingsChanged,mergeBank=settingsChanged,
        markNew=settingsChanged,rememberStock=settingsChanged,inventoryScale=settingsChanged})
end
