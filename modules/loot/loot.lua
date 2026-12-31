-- Dragonflight Loot Module
-- Replaces default LootFrame with Dragonflight-styled loot window

DFUI:NewDefaults("Loot", {
    enabled           = {true},
    -- categoryIndex 必须全模块连续递增：elem.lua 取「分类下首个被 pairs 遍历到的元素」的
    -- categoryIndex 作为该分类的排序值，若各分类都从 1 开始，分类间顺序会随 pairs 随机
    mousecursor       = {true,  "checkbox", nil, nil, "拾取 - 基础", 1, "拾取窗口跟随鼠标光标", nil, nil},
    autoloot          = {false, "checkbox", nil, nil, "拾取 - 基础", 2, "自动拾取", "自动拾取优先使用可用的 SuperWoW。选择「自动，Shift 手动」需要 SuperWoW 支持。", nil},
    autopickup_bop    = {false, "checkbox", nil, nil, "拾取 - 基础", 3, "拾取绑定确认", "单人确认由拾取模块处理。含组队的确认由辅助功能处理，受辅助总开关控制。", nil},
    scale             = {1.0,   "slider", {0.5, 1.5, 0.05}, nil, "拾取 - 外观", 4, "拾取窗口缩放", nil, nil},
    quality_border    = {true,  "checkbox", nil, nil, "拾取 - 外观", 5, "物品图标边框显示品质颜色", nil, nil},
    quality_glow      = {true,  "checkbox", nil, nil, "拾取 - 外观", 6, "品质物品背景高亮", nil, nil},
    glow_threshold    = {2,     "slider", {0, 5, 1}, "quality_glow", "拾取 - 外观", 7, "高亮最低品质(0灰 1白 2绿 3蓝 4紫 5橙)", nil, nil},
    show_item_type    = {true,  "checkbox", nil, nil, "拾取 - 外观", 8, "显示物品类型信息", nil, nil},
    hold_time         = {0.5, "slider", {0, 3, 0.1}, nil, "拾取 - 外观", 9, "拾取结束停留时间", "自动拾取结束后保留物品列表的秒数。手动拾取结束后立即关闭。"},
    fade_time         = {0.3, "slider", {0, 1, 0.1}, nil, "拾取 - 外观", 10, "拾取窗口淡出时间", "自动拾取停留结束后，窗口逐渐消失的秒数。设为 0 可跳过淡出。手动拾取立即关闭。"},
    extend_quality    = {true, "checkbox", nil, nil, "拾取 - 外观", 11, "高品质物品延长展示", "仅自动拾取时生效。按本次最高品质延长停留时间。绿色增加 0.3 秒，蓝色及以上增加 1 秒，不累加。"},
    no_animation      = {false, "checkbox", nil, nil, "拾取 - 外观", 12, "禁用拾取动画", "跳过淡入和淡出，仍保留设置的停留时间与品质加时。"},
    roll_rarity_timer = {true,  "checkbox", nil, nil, "拾取 - 投骰", 13, "投骰计时条颜色匹配物品品质", nil, nil},
})

function DFUI:SupportsAutoLoot()
    return SUPERWOW_VERSION and type(SetAutoloot) == "function"
end

-- DLL 和 Lua 均先判断 Shift 手动模式，避免 DLL 放行后 Lua 又全拾取。
function DFUI:ShouldAutoLoot(dll, requested)
    local shift = IsShiftKeyDown()
    local supported = self:SupportsAutoLoot()
    if supported and self:GetTempDB("SuperWoW", "shiftloot") then return not shift end
    local auto = supported and self:GetTempDB("SuperWoW", "autoloot")
    if dll then return auto end
    return auto or self:GetTempDB("Loot", "autoloot") or shift or (requested and requested ~= 0)
end

DFUI:NewMod("Loot", 1, function()
    ---------------------------------------------------------------------------
    -- Constants
    ---------------------------------------------------------------------------
    local SLOT_HEIGHT = 40
    local SLOT_HEIGHT_INFO = 52
    local ICON_SIZE = 36
    local FRAME_MIN_WIDTH = 220
    local FRAME_MAX_WIDTH = 350
    local PADDING = 12
    local SLOT_SPACING = 6
    local FADE_IN = 0.1

    -- 顶部标题栏占用
    local TITLE_BAR_HEIGHT = DFUI.PANEL_TITLE_HEIGHT

    local art = DFUI.ItemArt

    ---------------------------------------------------------------------------
    -- State
    ---------------------------------------------------------------------------
    local slots = {}
    local pending, retrySlots
    local lootFrame
    local offset, maxOffset = 0, 0
    local closingLoot = false         -- guard: OnHide→CloseLoot recursion
    local autoLootFading = false      -- receipt, including its hold time
    local entering, fadeStart, fadeDuration
    local autoLootPending = false     -- true between AutoLootAll() and LOOT_CLOSED
    local masterSlot                  -- 队长分配菜单最近一次对应的物品按钮

    ---------------------------------------------------------------------------
    -- Helpers
    ---------------------------------------------------------------------------
    local function GetDB(key)
        return DFUI:GetTempDB("Loot", key)
    end

    local function SafeQualityColor(quality)
        return ITEM_QUALITY_COLORS[quality] or ITEM_QUALITY_COLORS[0]
    end

    local function screenSize(frame)
        if DFUI.GetScreenSizeFor then return DFUI:GetScreenSizeFor(frame) end
        local scale = frame:GetScale() or 1
        return GetScreenWidth() / scale, GetScreenHeight() / scale
    end

    local function PositionFrameAtCursor(frame, cursorX, cursorY)
        local scale = frame:GetEffectiveScale()
        local x = cursorX / scale + 8
        local y = cursorY / scale - 8

        local screenW, screenH = screenSize(frame)
        local frameW = frame:GetWidth()
        local frameH = frame:GetHeight()

        if x + frameW > screenW then x = screenW - frameW end
        if y - frameH < 0 then y = frameH end
        if x < 0 then x = 0 end
        if y > screenH then y = screenH end

        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    end

    -- 菜单序号只在当前物品和名单下有效。确认窗持有独立的选择记录，迟到的回调不能复用它。
    local confirmKey = "DFUI_CONFIRM_LOOT_DISTRIBUTION"
    local offer, choice
    local function clearChoice()
        if choice then
            choice = nil
            StaticPopup_Hide(confirmKey)
        end
    end
    local function closeMaster()
        clearChoice()
        if offer and UIDROPDOWNMENU_OPEN_MENU == "GroupLootDropDown" then CloseDropDownMenus() end
        if offer and _G.GroupLootDropDown_GiveLoot == offer.callback then
            _G.GroupLootDropDown_GiveLoot = offer.original
        end
        offer, masterSlot = nil, nil
    end
    local function sameOffer()
        if not offer or not masterSlot.present or masterSlot.cleared or not lootFrame:IsShown()
            or offer.id ~= DFUI.lootSelectedSlot or offer.id ~= LootFrame.selectedSlot then return false end
        local texture, name, count, quality = GetLootSlotInfo(offer.id)
        return texture and quality and offer.link and offer.link ~= "" and offer.link == GetLootSlotLink(offer.id)
            and name == offer.name and count == offer.count and quality == offer.quality
            and quality == LootFrame.selectedQuality and name == LootFrame.selectedItemName
    end
    local function validCandidate(index, name)
        return sameOffer() and index and name and name ~= "" and name == offer.names[index]
            and name == GetMasterLootCandidate(index)
    end
    local function refreshMaster()
        if not offer then return end
        if not sameOffer() then closeMaster() return end
        if GetMasterLootCandidate then
            for i = 1, MAX_RAID_MEMBERS or 40 do
                if offer.names[i] ~= GetMasterLootCandidate(i) then closeMaster() return end
            end
        end
    end
    local function acceptChoice(data)
        if not choice or data ~= choice then return end
        choice = nil
        if validCandidate(data.index, data.name) then
            GiveMasterLoot(offer.id, data.index)
        end
        closeMaster()
    end
    local function giveLoot(source)
        if source ~= offer then return end
        local index, name = this.value, this:GetText()
        if not validCandidate(index, name) then closeMaster() return end
        if offer.quality < MASTER_LOOT_THREHOLD then
            GiveMasterLoot(offer.id, index)
            closeMaster()
        else
            -- 沿用原生的文案和按钮，不替换其他插件使用的原生确认回调。
            if not StaticPopupDialogs[confirmKey] then
                local dialog = {}
                for k,v in pairs(StaticPopupDialogs.CONFIRM_LOOT_DISTRIBUTION) do dialog[k] = v end
                dialog.OnAccept = acceptChoice
                dialog.OnCancel = function(data) if choice == data then choice = nil end end
                StaticPopupDialogs[confirmKey] = dialog
            end
            clearChoice()
            choice = {index=index, name=name}
            local item = SafeQualityColor(offer.quality).hex..offer.name..FONT_COLOR_CODE_CLOSE
            if not StaticPopup_Show(confirmKey, item, name, choice) then choice = nil end
        end
        CloseDropDownMenus()
    end

    -- Finish a receipt or invalidate the previous loot session. Hiding the
    -- frame here must not call CloseLoot on a newly opened source.
    local function ResetLootWindow()
        if not lootFrame then return end
        closeMaster()
        pending = nil
        autoLootFading = false
        autoLootPending = false
        entering, fadeStart, fadeDuration = nil, nil, nil
        lootFrame:SetAlpha(1.0)
        lootFrame:SetScript("OnUpdate", nil)
        offset, maxOffset = 0, 0
        DFUI.lootSelectedSlot = nil
        LootFrame.selectedSlot, LootFrame.selectedQuality, LootFrame.selectedItemName = nil, nil, nil
        LootFrame.numLootItems = 0
        lootFrame.scrollbar:Hide()
        for _, slot in ipairs(slots) do
            slot.present, slot.cleared = false, nil
            slot:Hide()
        end
        closingLoot = true
        lootFrame:Hide()
        closingLoot = false
    end

    -- One clock for the entire window. An immediate LOOT_CLOSED can arrive
    -- before the first rendered frame, while an unconfirmed item can wait indefinitely.
    local function Animate()
        if pending then retrySlots(arg1 or 0) end
        local now = GetTime()
        if fadeStart and now >= fadeStart then
            local elapsed = now - fadeStart
            if elapsed >= fadeDuration then
                ResetLootWindow()
            else
                local remaining = 1 - elapsed / fadeDuration
                lootFrame:SetAlpha(remaining * remaining)
                -- Move disabled receipts only. Never delay the next loot window.
                if DFUI.Motion and DFUI.Motion.enabled then
                    for _,slot in ipairs(slots) do
                        if slot.cleared and slot:IsShown() and slot.dfRow then
                            local dx=DFUI.Motion.lootOffset(slot.dfRow,remaining)
                            slot:ClearAllPoints()
                            slot:SetPoint("TOPLEFT",lootFrame,"TOPLEFT",PADDING+dx,slot.dfTop)
                            slot:SetPoint("RIGHT",lootFrame,"RIGHT",dx-PADDING-slot.dfGutter,0)
                        end
                    end
                end
            end
        elseif entering then
            local t = (now - entering) / FADE_IN
            if t >= 1 then
                entering = nil
                lootFrame:SetAlpha(1)
            else
                lootFrame:SetAlpha(1 - (1-t)*(1-t))
            end
        end
        if not pending and not entering and not fadeStart then lootFrame:SetScript("OnUpdate", nil) end
    end

    local function StartFade()
        autoLootFading = true
        local hold = GetDB("hold_time") or .5
        if GetDB("extend_quality") then
            local best = lootFrame.bestQuality
            if best >= 3 then hold = hold + 1
            elseif best == 2 then hold = hold + .3 end
        end
        local skip = GetDB("no_animation")
        fadeDuration = skip and 0 or (GetDB("fade_time") or .3)
        if skip or hold == 0 then
            entering = nil
            lootFrame:SetAlpha(1)
        end
        fadeStart = GetTime() + hold
        lootFrame:SetScript("OnUpdate", Animate)
        Animate()
    end

    ---------------------------------------------------------------------------
    -- SetupSlotVisuals: shared visual components for loot slots
    ---------------------------------------------------------------------------
    local function SetupSlotVisuals(slot)
        slot:SetHeight(SLOT_HEIGHT)

        slot.bg = slot:CreateTexture(nil, "BACKGROUND")
        slot.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        slot.bg:SetAllPoints(slot)
        slot.bg:SetVertexColor(0.06, 0.06, 0.06, 0.35)

        slot.rarity = slot:CreateTexture(nil, "BORDER")
        slot.rarity:SetTexture("Interface\\Buttons\\WHITE8X8")
        slot.rarity:SetAllPoints(slot)
        slot.rarity:SetAlpha(art.lootAlpha)
        slot.rarity:Hide()

        slot.iconFrame = CreateFrame("Frame", nil, slot)
        slot.iconFrame:SetWidth(ICON_SIZE)
        slot.iconFrame:SetHeight(ICON_SIZE)
        slot.iconFrame:SetPoint("LEFT", slot, "LEFT", 3, 0)
        slot.iconFrame:EnableMouse(false)  -- don't intercept parent Button clicks

        slot.iconBg = slot.iconFrame:CreateTexture(nil, "BACKGROUND")
        slot.iconBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        slot.iconBg:SetAllPoints(slot.iconFrame)
        slot.iconBg:SetVertexColor(0, 0, 0, 1)

        slot.iconBorder = slot.iconFrame:CreateTexture(nil, "OVERLAY")
        art.FitBorder(slot.iconBorder, slot.iconFrame, ICON_SIZE)

        slot.icon = slot.iconFrame:CreateTexture(nil, "ARTWORK")
        slot.icon:SetAllPoints(slot.iconFrame)

        slot.iconGloss = slot.iconFrame:CreateTexture(nil, "OVERLAY")
        slot.iconGloss:SetTexture("Interface\\Buttons\\WHITE8X8")
        slot.iconGloss:SetPoint("TOPLEFT", slot.iconFrame, "TOPLEFT", 2, -2)
        slot.iconGloss:SetPoint("RIGHT", slot.iconFrame, "RIGHT", -2, 0)
        slot.iconGloss:SetHeight(ICON_SIZE / 3)
        slot.iconGloss:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.08)

        slot.count = slot.iconFrame:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Count(slot.count)
        slot.count:SetJustifyH("RIGHT")
        slot.count:SetPoint("BOTTOMRIGHT", slot.iconFrame, "BOTTOMRIGHT", -2, 2)
        slot.count:SetTextColor(1, 1, 1)
        slot.count:Hide()

        slot.name = slot:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(slot.name, "rowMain")
        slot.name:SetJustifyH("LEFT")
        slot.name:SetPoint("LEFT", slot.iconFrame, "RIGHT", 8, 0)
        slot.name:SetPoint("RIGHT", slot, "RIGHT", -6, 0)

        slot.info = slot:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(slot.info, "rowSub")
        slot.info:SetJustifyH("LEFT")
        slot.info:SetPoint("TOPLEFT", slot.name, "BOTTOMLEFT", 0, -1)
        slot.info:SetPoint("RIGHT", slot, "RIGHT", -6, 0)
        slot.info:Hide()

        slot.divider = CreateFrame("Frame", nil, slot)
        slot.divider:SetHeight(1)
        slot.divider:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 4, -1)
        slot.divider:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -4, -1)
        slot.divider:EnableMouse(false)

        local divL = slot.divider:CreateTexture(nil, "ARTWORK")
        divL:SetTexture("Interface\\Buttons\\WHITE8X8")
        divL:SetPoint("LEFT", slot.divider, "LEFT", 0, 0)
        divL:SetPoint("RIGHT", slot.divider, "CENTER", 0, 0)
        divL:SetHeight(1)
        divL:SetGradientAlpha("HORIZONTAL", 0.4, 0.35, 0.2, 0, 0.4, 0.35, 0.2, 0.3)

        local divR = slot.divider:CreateTexture(nil, "ARTWORK")
        divR:SetTexture("Interface\\Buttons\\WHITE8X8")
        divR:SetPoint("LEFT", slot.divider, "CENTER", 0, 0)
        divR:SetPoint("RIGHT", slot.divider, "RIGHT", 0, 0)
        divR:SetHeight(1)
        divR:SetGradientAlpha("HORIZONTAL", 0.4, 0.35, 0.2, 0.3, 0.4, 0.35, 0.2, 0)
    end

    local function ApplySlotQuality(slot, quality, showBorder, showGlow, glowThreshold)
        art.Border(slot.iconBorder, showBorder and quality or nil)

        if showGlow and quality and quality >= glowThreshold then
            local color = SafeQualityColor(quality)
            slot.rarity:SetVertexColor(color.r, color.g, color.b)
            slot.rarity:Show()
        else
            slot.rarity:Hide()
        end
    end

    ---------------------------------------------------------------------------
    -- CreateSlot: interactive loot slot
    ---------------------------------------------------------------------------
    local function CreateSlot(id)
        -- Must use "LootButton" type — LootSlot() requires this secure frame
        -- type in Vanilla 1.12 for item loot to work.
        local slot = CreateFrame("LootButton", "DFUILootSlot" .. id, lootFrame)
        slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        slot:EnableMouseWheel(true)
        slot:SetScript("OnMouseWheel", lootFrame:GetScript("OnMouseWheel"))

        SetupSlotVisuals(slot)

        slot.hover = slot:CreateTexture(nil, "HIGHLIGHT")
        slot.hover:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        slot.hover:SetBlendMode("ADD")
        slot.hover:SetAllPoints(slot)
        slot.hover:SetAlpha(0.15)

        -- 修饰键操作不应进入普通拾取流程，即使钱币没有可插入的链接。
        slot:SetScript("OnClick", function()
            if autoLootFading or not this.present or this.cleared then return end

            local chat = ChatFrameEditBox and ChatFrameEditBox:IsVisible()
            local preview = IsControlKeyDown()
            local shift = chat and IsShiftKeyDown()
            local english = chat and arg1 == "LeftButton" and IsAltKeyDown and IsAltKeyDown()
                and DFUI.Assist and DFUI.Assist:IsEnabled("linkItemEnUS")
            if preview or shift or english then
                local id = this:GetID()
                local link = not LootSlotIsCoin(id) and GetLootSlotLink(id)
                if not link then
                    DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 暂无可用的物品链接。")
                elseif preview then DressUpItemLink(link)
                elseif shift then ChatFrameEditBox:Insert(link)
                elseif not DFUI.Assist.InsertEnUS or not DFUI.Assist.InsertEnUS(link, true) then
                    DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 暂无可用的英文物品链接。")
                end
                return
            end

            -- A failed chat/preview shortcut must never become a loot action.
            if IsShiftKeyDown() or (IsAltKeyDown and IsAltKeyDown()) then return end
            StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
            clearChoice()
            DFUI.lootSelectedSlot = this:GetID()
            LootFrame.selectedSlot = this:GetID()
            LootFrame.selectedQuality = this.quality
            LootFrame.selectedItemName = this.name:GetText()

            LootSlot(this:GetID())
        end)

        slot:SetScript("OnEnter", function()
            if autoLootFading or not this.present or this.cleared then return end
            if LootSlotIsItem(this:GetID()) then
                GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
                GameTooltip:SetLootItem(this:GetID())
                CursorUpdate()
            end
        end)

        slot:SetScript("OnLeave", function()
            GameTooltip:Hide()
            ResetCursor()
        end)

        slots[id] = slot
        return slot
    end

    ---------------------------------------------------------------------------
    -- AutoLootAll
    ---------------------------------------------------------------------------
    local function AutoLootAll()
        local numItems = GetNumLootItems()
        if numItems and numItems > 0 then
            for i = numItems, 1, -1 do
                if GetLootSlotInfo(i) then LootSlot(i) end
            end
        end
    end

    ---------------------------------------------------------------------------
    -- HandleBindConfirm
    ---------------------------------------------------------------------------
    local function HandleBindConfirm(slot)
        -- 辅助开关启用时由它独占该事件，保留其组队确认行为。
        if DFUI.Assist:IsEnabled("autoBoP") then return end
        if not GetDB("autopickup_bop") then return end
        if GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 then return end
        if autoLootFading or not lootFrame:IsShown() then return end
        for _, item in ipairs(slots) do
            if item.present and not item.cleared and item:GetID() == slot then
                DFUI.Assist.ConfirmBindSlot(slot)
                return
            end
        end
    end

    ---------------------------------------------------------------------------
    -- ResizeFrame: shared frame sizing + border color from visible slots
    ---------------------------------------------------------------------------
    local function PositionSlot(frame, slot, row, height, gutter, last)
        slot.dfRow,slot.dfGutter,slot.dfTop=row,gutter,-(TITLE_BAR_HEIGHT + PADDING + (row-1)*(height+SLOT_SPACING))
        slot:ClearAllPoints()
        slot:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, slot.dfTop)
        slot:SetPoint("RIGHT", frame, "RIGHT", -PADDING-gutter, 0)
        slot:SetHeight(height)
        if last then slot.divider:Hide() else slot.divider:Show() end
    end

    local function ResizeFrame(visibleCount, maxWidth, maxQuality, slotH)
        local _, screenH = screenSize(lootFrame)
        local step = slotH + SLOT_SPACING
        local chrome = TITLE_BAR_HEIGHT + PADDING * 2
        local rows = math.max(1, math.floor((screenH - chrome - 12 + SLOT_SPACING) / step))
        maxOffset = math.max(0, visibleCount - rows)
        offset = math.max(0, math.min(offset, maxOffset))
        local gutter = maxOffset > 0 and 22 or 0
        local frameW = math.max(FRAME_MIN_WIDTH, math.min(maxWidth + gutter, FRAME_MAX_WIDTH))
        local frameH = chrome + math.min(rows, visibleCount) * step - SLOT_SPACING
        frameH = math.max(frameH, 60)
        lootFrame:SetWidth(frameW)
        lootFrame:SetHeight(frameH)
        -- 保留 LootButton 的原始槽位身份。隐藏超出视口的行，不重用其他行的 ID。
        local index = 0
        for _, slot in ipairs(slots) do
            if slot.present then index = index + 1 end
            local row = index - offset
            if slot.present and row > 0 and row <= rows then
                PositionSlot(lootFrame, slot, row, slotH, gutter, row == rows or index == visibleCount)
                slot:Show()
            else
                slot:Hide()
            end
        end
        if maxOffset > 0 then
            lootFrame.scrollbar:Show()
            lootFrame.scrollbar.UpdateThumb(offset, maxOffset, rows, visibleCount)
        else
            lootFrame.scrollbar:Hide()
        end

        -- 标题随最高品质染色（替代原"backdrop 边框染色"，新框体边框为纹理拼接）
        local c = maxQuality and maxQuality > 1 and SafeQualityColor(maxQuality) or DFUI.PANEL_TITLE_COLOR
        lootFrame.title:SetTextColor(c.r, c.g, c.b)
    end

    ---------------------------------------------------------------------------
    -- Repaint only the existing art. Never replay LOOT_OPENED for a settings change.
    local function PaintQuality(slot)
        ApplySlotQuality(slot, slot.quality, GetDB("quality_border"), GetDB("quality_glow"), GetDB("glow_threshold") or 2)
    end

    local function RefreshQuality()
        for _, slot in ipairs(slots) do
            if slot.present then PaintQuality(slot) end
        end
    end

    -- Button i always belongs to native slot i, even if an earlier texture is late.
    local function SetSlotItem(slot, texture, item, quantity, quality, showInfo)
        local color = SafeQualityColor(quality)
        slot.icon:SetTexture(texture)
        art.Icon(slot.icon)
        slot.name:SetText(item)
        slot.name:SetTextColor(color.r, color.g, color.b)
        slot.quality = quality

        if quantity and quantity > 1 then
            slot.count:SetText(quantity)
            slot.count:Show()
        else
            slot.count:Hide()
        end

        PaintQuality(slot)

        slot.name:ClearAllPoints()
        if showInfo then
            slot.name:SetPoint("TOPLEFT", slot.iconFrame, "TOPRIGHT", 6, 0)
            slot.name:SetPoint("RIGHT", slot, "RIGHT", -4, 0)
        else
            slot.name:SetPoint("LEFT", slot.iconFrame, "RIGHT", 6, 0)
            slot.name:SetPoint("RIGHT", slot, "RIGHT", -4, 0)
        end
    end

    local function ReadSlot(i, slot)
        local texture, item, quantity, quality = GetLootSlotInfo(i)
        if not texture or texture == "" then return false end
        local coin = LootSlotIsCoin(i)
        local complete = item and item ~= "" and (coin or quality ~= nil)
        if not complete and slot.present then return false end
        if not item or item == "" then item = UNKNOWN or "?" end
        local showInfo = GetDB("show_item_type")

        if coin then
            item = string.gsub(string.gsub(item, "\n", ", "), ", $", "")
        end

        SetSlotItem(slot, texture, item, quantity, quality, showInfo)
        slot.lootLink, slot.lootCount = not coin and GetLootSlotLink(i), quantity

        if showInfo and slot.info then
            local link = slot.lootLink
            if link and not coin then
                local _, _, _, _, _, itemType, itemSubType = GetItemInfo(link)
                if itemType then
                    local infoText = itemType
                    if itemSubType and itemSubType ~= "" then
                        infoText = infoText .. " · " .. itemSubType
                    end
                    slot.info:SetText(infoText)
                    slot.info:Show()
                else
                    slot.info:Hide()
                end
            else
                slot.info:Hide()
            end
        elseif slot.info then
            slot.info:Hide()
        end

        slot:SetID(i)
        if slot.SetSlot then slot:SetSlot(i) end
        slot:SetAlpha(1)
        slot:Enable()
        slot.present = true
        lootFrame.bestQuality = math.max(lootFrame.bestQuality, quality or 0)
        return complete
    end

    -- RelayoutSlots: re-position visible slots after one is cleared
    ---------------------------------------------------------------------------
    local function RelayoutSlots(initial)
        local showInfo = GetDB("show_item_type")
        local slotH = showInfo and SLOT_HEIGHT_INFO or SLOT_HEIGHT
        local visibleCount = 0
        local maxWidth = 0
        local maxQuality = 0

        for i = 1, table.getn(slots) do
            if slots[i].present then
                visibleCount = visibleCount + 1

                local nameW = (slots[i].name:GetStringWidth() or 0) + ICON_SIZE + PADDING * 3
                if nameW > maxWidth then maxWidth = nameW end
                local q = slots[i].quality or 0
                if q > maxQuality then maxQuality = q end
            end
        end

        if visibleCount > 0 or initial then
            ResizeFrame(visibleCount, maxWidth, maxQuality, slotH)
        end
    end

    local function UpdateLootFrame()
        local numItems = GetNumLootItems()
        LootFrame.numLootItems = numItems
        lootFrame.bestQuality = 0
        for i = 1, numItems do
            local slot = slots[i] or CreateSlot(i)
            if not ReadSlot(i, slot) then
                pending = pending or {ids={}, elapsed=0, tries=0}
                pending.ids[i] = true
            end
        end
        RelayoutSlots(true)
        if pending then lootFrame:SetScript("OnUpdate", Animate) end
    end

    -- Share the animation clock. Only re-read unresolved slots of this open window.
    retrySlots = function(dt)
        pending.elapsed = pending.elapsed + dt
        if pending.elapsed < .25 then return end
        pending.elapsed = 0
        pending.tries = pending.tries + 1
        local changed = false
        for i in pairs(pending.ids) do
            local slot = slots[i]
            local wasPresent = slot.present
            if ReadSlot(i, slot) then
                pending.ids[i] = nil
                changed = true
            elseif not wasPresent and slot.present then
                changed = true
            end
        end
        if changed then RelayoutSlots() end
        if not next(pending.ids) or pending.tries >= 20 then pending = nil end
    end

    -- 团队的分配菜单只读原生按职业分组的名单。原生 LootFrame 的事件已注销，由这里更新。
    local function UpdateMasterRoster()
        if LootFrame_UpdateRoster and GetNumRaidMembers() > 0 then LootFrame_UpdateRoster() end
    end

    ---------------------------------------------------------------------------
    -- OnEvent: main event dispatcher
    ---------------------------------------------------------------------------
    local function OnEvent()
        if event == "LOOT_OPENED" then
            local itemsLeft = GetNumLootItems()
            local replacing = lootFrame:IsShown()
            if autoLootFading or replacing or not itemsLeft or itemsLeft == 0 then
                ResetLootWindow()
            end
            if not itemsLeft or itemsLeft == 0 then return end
            local cursorX, cursorY = GetCursorPosition()

            -- fishing sound
            if IsFishingLoot() then
                PlaySound("FISHING REEL IN")
            end

            -- always show and render items first
            offset = 0
            -- Replacing a receipt must not flash the new list back to invisible.
            if not replacing and not GetDB("no_animation") then
                entering = GetTime()
                lootFrame:SetAlpha(0)
                lootFrame:SetScript("OnUpdate", Animate)
            end
            lootFrame:Show()
            UpdateLootFrame()
            if GetDB("mousecursor") and not DFUI_FRAMEPOS["DFUILootFrame"] then
                PositionFrameAtCursor(lootFrame, cursorX, cursorY)
            end

            -- check if auto-loot should happen at Lua level
            -- (only needed when DLL didn't handle it, i.e. items still present)
            local wantAuto = DFUI:ShouldAutoLoot(false, arg1)
            if wantAuto then
                autoLootPending = true  -- keep slots visible during LOOT_SLOT_CLEARED
                AutoLootAll()
            end

        elseif event == "LOOT_SLOT_CLEARED" then
            if not arg1 or autoLootFading then return end
            if pending then
                pending.ids[arg1] = nil
                if not next(pending.ids) then pending = nil end
            end
            if DFUI.lootSelectedSlot == arg1 then closeMaster() DFUI.lootSelectedSlot = nil end
            for _, slot in ipairs(slots) do
                if slot.present and slot:GetID() == arg1 then
                    if autoLootPending then
                        -- Keep the receipt until LOOT_CLOSED, even if another item
                        -- is awaiting confirmation. A cleared slot is no longer actionable.
                        slot.cleared = true
                        slot:Disable()
                        slot:SetAlpha(.85)
                    else
                        slot.present = false
                        slot:Hide()
                        RelayoutSlots()
                    end
                    break
                end
            end

        elseif event == "LOOT_CLOSED" then
            closeMaster()
            pending = nil
            if autoLootFading then return end  -- fade handles its own cleanup

            if autoLootPending then
                -- auto-loot completed: keep frame visible, start fade
                autoLootPending = false
                StartFade()
            else
                -- manual loot: close immediately
                StaticPopup_Hide("LOOT_BIND")
                ResetLootWindow()
                if DropDownList1 and DropDownList1:IsShown() then
                    CloseDropDownMenus()
                end
            end

        elseif event == "OPEN_MASTER_LOOT_LIST" then
            if DFUI.lootSelectedSlot then
                UpdateMasterRoster()
                for i = 1, table.getn(slots) do
                    if slots[i].present and not slots[i].cleared and slots[i]:GetID() == DFUI.lootSelectedSlot then
                        -- ToggleDropDownMenu 会关闭已打开的菜单。换了物品时先关掉旧菜单，才能直接打开新的。
                        if masterSlot ~= slots[i] and DropDownList1 then DropDownList1:Hide() end
                        clearChoice()
                        local original = _G.GroupLootDropDown_GiveLoot
                        if offer and original == offer.callback then original = offer.original end
                        masterSlot = slots[i]
                        local current = {original=original, id=masterSlot:GetID(), count=masterSlot.lootCount,
                            link=masterSlot.lootLink or GetLootSlotLink(i),
                            name=masterSlot.name:GetText(), quality=masterSlot.quality, names={}}
                        -- 原生子菜单在悬停职业时才创建。每次打开绑定独立回调，关闭后恢复原函数。
                        current.callback = function() giveLoot(current) end
                        offer = current
                        _G.GroupLootDropDown_GiveLoot = current.callback
                        if GetMasterLootCandidate then
                            for n = 1, MAX_RAID_MEMBERS or 40 do offer.names[n] = GetMasterLootCandidate(n) end
                        end
                        if not sameOffer() then closeMaster() return end
                        ToggleDropDownMenu(1, nil, GroupLootDropDown, slots[i], 0, 0)
                        break
                    end
                end
            end

        elseif event == "UPDATE_MASTER_LOOT_LIST" then
            refreshMaster()
            if offer then UIDropDownMenu_Refresh(GroupLootDropDown) end

        elseif event == "RAID_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" then
            refreshMaster()
            if lootFrame:IsShown() then UpdateMasterRoster() end

        elseif event == "LOOT_BIND_CONFIRM" then
            HandleBindConfirm(arg1)
        end
    end

    ---------------------------------------------------------------------------
    -- Init: called on PLAYER_ENTERING_WORLD
    ---------------------------------------------------------------------------
    local function Window(name, parent, close)
        local frame = DFUI.CreatePaperDollFrame(name, parent, FRAME_MIN_WIDTH, 60, 2)
        if close then
            -- Place the live window in its layer before creating child buttons.
            DFUI.SetWindowLayer(frame)
            frame:SetClampedToScreen(true)
        end
        frame:Hide()
        frame.title = frame:CreateFontString(nil, "OVERLAY")
        DFUI.StylePanelTitle(frame, frame.title)
        frame.title:SetText(DFUI.L("物品"))
        local button = DFUI.CreateRedButton(frame, "close", close)
        button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -1)
        if not close then button:EnableMouse(false) end
        return frame
    end

    -- Same window and slot artwork as the bag of loot, with no LootButtons,
    -- item queries, loot events or close handler in edit mode.
    local function PrepareHUD(frame, parent)
        local items = DFUI.gui.Samples.lootItems
        local sample = frame.hudSample
        if not sample then
            sample = Window(nil, parent)
            sample:EnableMouse(false)
            sample.rows = {}
            for i = 1, 4 do
                local slot = CreateFrame("Frame", nil, sample)
                slot:EnableMouse(false)
                SetupSlotVisuals(slot)
                sample.rows[i] = slot
            end
            frame.hudSample = sample
        end
        sample:Hide()
        local info = GetDB("show_item_type")
        local height = info and SLOT_HEIGHT_INFO or SLOT_HEIGHT
        local width, quality = FRAME_MIN_WIDTH, 0
        for i, slot in ipairs(sample.rows) do
            local v = items[i]
            SetSlotItem(slot, "Interface\\Icons\\"..v[1], DFUI.L(v[2]), v[5], v[3], info)
            if info then slot.info:SetText(DFUI.L(v[4])) slot.info:Show() else slot.info:Hide() end
            width = math.max(width, (slot.name:GetStringWidth() or 0) + ICON_SIZE + PADDING * 3)
            quality = math.max(quality, v[3])
            PositionSlot(sample, slot, i, height, 0, i == table.getn(sample.rows))
        end
        local c = SafeQualityColor(quality)
        sample.title:SetTextColor(c.r, c.g, c.b)
        sample:SetWidth(math.min(width, FRAME_MAX_WIDTH))
        sample:SetHeight(TITLE_BAR_HEIGHT + 2*PADDING + table.getn(sample.rows)*(height+SLOT_SPACING) - SLOT_SPACING)
        return sample
    end

    local function Init()
        -- Disable default LootFrame (pfUI approach: UnregisterAllEvents only)
        LootFrame:UnregisterAllEvents()
        for i = 1, LOOTFRAME_NUMITEMS or 4 do
            local btn = getglobal("LootButton" .. i)
            if btn then btn:Hide() end
        end

        lootFrame = Window("DFUILootFrame", UIParent, function()
            if autoLootFading then ResetLootWindow() else
                autoLootPending = false
                CloseLoot()
            end
        end)
        lootFrame.PrepareHUD = PrepareHUD
        lootFrame:SetScale(GetDB("scale") or 1.0)
        lootFrame:SetPoint("TOP", UIParent, "CENTER", 0, 100)
        local function scrollTo(value)
            local new = math.max(0, math.min(value, maxOffset))
            if new == offset or autoLootFading then return end
            offset = new
            RelayoutSlots()
        end
        lootFrame.scrollbar = DFUI.CreateMinimalScrollbar(lootFrame, lootFrame, {
            xOffset = -6, topInset = TITLE_BAR_HEIGHT + PADDING, botInset = PADDING,
            onScrollDelta = function(delta) scrollTo(offset + delta) end,
            onScrollAbs = function(ratio) scrollTo(math.floor(ratio * maxOffset + .5)) end,
        })
        lootFrame.scrollbar:Hide()
        lootFrame:EnableMouseWheel(true)
        lootFrame:SetScript("OnMouseWheel", function() scrollTo(offset - arg1) end)

        tinsert(UISpecialFrames, "DFUILootFrame")
        DFUI.lootFrame = lootFrame

        lootFrame:RegisterEvent("LOOT_OPENED")
        lootFrame:RegisterEvent("LOOT_CLOSED")
        lootFrame:RegisterEvent("LOOT_SLOT_CLEARED")
        lootFrame:RegisterEvent("OPEN_MASTER_LOOT_LIST")
        lootFrame:RegisterEvent("UPDATE_MASTER_LOOT_LIST")
        lootFrame:RegisterEvent("RAID_ROSTER_UPDATE")
        lootFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
        lootFrame:RegisterEvent("LOOT_BIND_CONFIRM")

        lootFrame:SetScript("OnEvent", OnEvent)

        lootFrame:SetScript("OnHide", function()
            StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
            if closingLoot then return end
            local live = not autoLootFading
            ResetLootWindow()
            if live then CloseLoot() end
        end)
    end

    ---------------------------------------------------------------------------
    -- Module entry point
    ---------------------------------------------------------------------------
    local f = CreateFrame("Frame")
    -- Roll anchors must be ready before the first world entry.
    if DFUI.loginQueue then
        if DFUI.InitLootRoll then DFUI:RunLogin(DFUI.InitLootRoll) end
    else
        f:RegisterEvent("PLAYER_LOGIN")
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")   -- 主 loot 面板保持 PEW
    f:SetScript("OnEvent", function()
        if event == "PLAYER_LOGIN" then
            f:UnregisterEvent("PLAYER_LOGIN")
            -- Initialize roll module (defined in roll.lua, shares Loot's enabled state)
            if DFUI.InitLootRoll then
                DFUI.InitLootRoll()
            end
        elseif event == "PLAYER_ENTERING_WORLD" then
            f:UnregisterEvent("PLAYER_ENTERING_WORLD")
            Init()
        end
    end)

    ---------------------------------------------------------------------------
    -- Callbacks
    ---------------------------------------------------------------------------
    local callbacks = {}

    callbacks.quality_border = RefreshQuality
    callbacks.quality_glow = RefreshQuality
    callbacks.glow_threshold = RefreshQuality

    callbacks.scale = function(value)
        if DFUI.lootFrame then
            DFUI.lootFrame:SetScale(value or 1.0)
            if DFUI.lootFrame:IsShown() then RelayoutSlots() end
        end
    end

    -- 只在玩家把选项从关改为开时清除保存的位置。登录时的首次回调和切换档案
    -- （位置表会换成另一份）都不是玩家改动，须保留编辑模式保存的位置。
    local wasFollowing, positions
    callbacks.mousecursor = function(value)
        if value and wasFollowing == false and positions == DFUI_FRAMEPOS then
            DFUI_FRAMEPOS["DFUILootFrame"] = nil
        end
        wasFollowing, positions = value and true or false, DFUI_FRAMEPOS
    end

    DFUI:NewCallbacks("Loot", callbacks)
end)
