-- Dragonflight Loot Module
-- Replaces default LootFrame with Dragonflight-styled loot window

DFUI:NewDefaults("Loot", {
    enabled           = {true},
    -- categoryIndex 必须全模块连续递增：elem.lua 取「分类下首个被 pairs 遍历到的元素」的
    -- categoryIndex 作为该分类的排序值，若各分类都从 1 开始，分类间顺序会随 pairs 随机
    mousecursor       = {true,  "checkbox", nil, nil, "拾取 - 基础", 1, "拾取窗口跟随鼠标光标", nil, nil},
    autoloot          = {false, "checkbox", nil, nil, "拾取 - 基础", 2, "自动拾取所有物品", "启用 SuperWoW 的 Shift 手动拾取后，优先按 Shift 状态拾取。", nil},
    autopickup_bop    = {false, "checkbox", nil, nil, "拾取 - 基础", 3, "单人自动确认拾取绑定（独立于辅助总开关）", "辅助功能接管绑定确认时，此项暂不生效。", nil},
    scale             = {1.0,   "slider", {0.5, 1.5, 0.05}, nil, "拾取 - 外观", 4, "拾取窗口缩放", nil, nil},
    quality_border    = {true,  "checkbox", nil, nil, "拾取 - 外观", 5, "物品图标边框显示品质颜色", nil, nil},
    quality_glow      = {true,  "checkbox", nil, nil, "拾取 - 外观", 6, "品质物品背景高亮", nil, nil},
    glow_threshold    = {2,     "slider", {0, 5, 1}, "quality_glow", "拾取 - 外观", 7, "高亮最低品质(0灰 1白 2绿 3蓝 4紫 5橙)", nil, nil},
    show_item_type    = {true,  "checkbox", nil, nil, "拾取 - 外观", 8, "显示物品类型信息", nil, nil},
    roll_rarity_timer = {true,  "checkbox", nil, nil, "拾取 - 投骰", 9, "投骰计时条颜色匹配物品品质", nil, nil},
})

-- DLL 和 Lua 均先判断 Shift 手动模式，避免 DLL 放行后 Lua 又全拾取。
function DFUI:ShouldAutoLoot(dll, requested)
    local shift = IsShiftKeyDown()
    local supported = SUPERWOW_VERSION and type(SetAutoloot) == "function"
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
    local FONT_PATH = DFUI.Typography.face
    local FADE_DELAY = 1.0
    local FADE_DURATION = 1.0

    -- 顶部标题栏占用
    local TITLE_BAR_HEIGHT = DFUI.PANEL_TITLE_HEIGHT

    local PROF_TEX = "Interface\\AddOns\\Dragonflight\\media\\tex\\panels\\df\\professions\\"
    local SLOT_TEX_BY_QUALITY = {
        [0] = PROF_TEX .. "slot_neutral.tga",   -- 粗糙(灰)
        [1] = PROF_TEX .. "slot_neutral.tga",   -- 普通(白)
        [2] = PROF_TEX .. "slot_green.tga",     -- 优秀(绿)
        [3] = PROF_TEX .. "slot_blue.tga",      -- 精良(蓝)
        [4] = PROF_TEX .. "slot_epic.tga",      -- 史诗(紫)
        [5] = PROF_TEX .. "slot_legendary.tga", -- 传说(橙)
    }

    ---------------------------------------------------------------------------
    -- State
    ---------------------------------------------------------------------------
    local slots = {}
    local lootFrame
    local offset, maxOffset = 0, 0
    local closingLoot = false         -- guard: OnHide→CloseLoot recursion
    local autoLootFading = false      -- true when auto-loot fade is active
    local autoLootPending = false     -- true between AutoLootAll() and LOOT_CLOSED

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

    -- Finish a receipt or invalidate the previous loot session. Hiding the
    -- frame here must not call CloseLoot on a newly opened source.
    local function ResetLootWindow()
        if not lootFrame then return end
        autoLootFading = false
        autoLootPending = false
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

    -- Start fade-out: wait FADE_DELAY then fade over FADE_DURATION
    local function StartFade()
        if not lootFrame then return end
        autoLootFading = true
        lootFrame.fadeStart = GetTime() + FADE_DELAY

        lootFrame:SetScript("OnUpdate", function()
            local now = GetTime()
            if now < this.fadeStart then return end
            local elapsed = now - this.fadeStart
            if elapsed >= FADE_DURATION then
                ResetLootWindow()
            else
                this:SetAlpha(1.0 - (elapsed / FADE_DURATION))
            end
        end)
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
        slot.rarity:SetAlpha(0.12)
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

        slot.iconBorder = slot:CreateTexture(nil, "OVERLAY")
        slot.iconBorder:SetTexture(PROF_TEX .. "slot_neutral.tga")
        slot.iconBorder:SetTexCoord(12/64, 51/64, 12/64, 51/64)
        slot.iconBorder:SetWidth(ICON_SIZE + 6)
        slot.iconBorder:SetHeight(ICON_SIZE + 6)
        slot.iconBorder:SetPoint("CENTER", slot.iconFrame, "CENTER", 0, 0)

        slot.icon = slot.iconFrame:CreateTexture(nil, "ARTWORK")
        slot.icon:SetTexCoord(.07, .93, .07, .93)
        slot.icon:SetPoint("TOPLEFT", slot.iconFrame, "TOPLEFT", 2, -2)
        slot.icon:SetPoint("BOTTOMRIGHT", slot.iconFrame, "BOTTOMRIGHT", -2, 2)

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
        slot.name:SetFont(FONT_PATH, DFUI.Typography.section, "OUTLINE")
        slot.name:SetJustifyH("LEFT")
        slot.name:SetPoint("LEFT", slot.iconFrame, "RIGHT", 8, 0)
        slot.name:SetPoint("RIGHT", slot, "RIGHT", -6, 0)

        slot.info = slot:CreateFontString(nil, "OVERLAY")
        slot.info:SetFont(FONT_PATH, DFUI.Typography.secondary, "OUTLINE")
        slot.info:SetTextColor(0.7, 0.7, 0.7, 0.9)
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
        local q = (showBorder and quality and quality >= 0) and quality or 1
        slot.iconBorder:SetTexture(SLOT_TEX_BY_QUALITY[q] or SLOT_TEX_BY_QUALITY[1])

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

            StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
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
                slot:ClearAllPoints()
                slot:SetPoint("TOPLEFT", lootFrame, "TOPLEFT", PADDING, -(TITLE_BAR_HEIGHT + PADDING + (row-1)*step))
                slot:SetPoint("RIGHT", lootFrame, "RIGHT", -PADDING-gutter, 0)
                slot:SetHeight(slotH)
                if row == rows or index == visibleCount then slot.divider:Hide() else slot.divider:Show() end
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
    -- UpdateLootFrame: render all loot items
    ---------------------------------------------------------------------------
    local function UpdateLootFrame()
        local numItems = GetNumLootItems()
        LootFrame.numLootItems = numItems

        local maxWidth = 0
        local maxQuality = 0
        local visibleCount = 0
        local showInfo = GetDB("show_item_type")
        local showBorder = GetDB("quality_border")
        local showGlow = GetDB("quality_glow")
        local glowThreshold = GetDB("glow_threshold") or 2
        local slotH = showInfo and SLOT_HEIGHT_INFO or SLOT_HEIGHT

        for i = 1, numItems do
            local texture, item, quantity, quality = GetLootSlotInfo(i)
            if texture then
                visibleCount = visibleCount + 1
                local slot = slots[visibleCount] or CreateSlot(visibleCount)
                local color = SafeQualityColor(quality)

                if LootSlotIsCoin(i) then
                    item = string.gsub(string.gsub(item, "\n", ", "), ", $", "")
                end

                slot.icon:SetTexture(texture)
                slot.name:SetText(item)
                slot.name:SetTextColor(color.r, color.g, color.b)
                slot.quality = quality

                if quantity and quantity > 1 then
                    slot.count:SetText(quantity)
                    slot.count:Show()
                else
                    slot.count:Hide()
                end

                ApplySlotQuality(slot, quality, showBorder, showGlow, glowThreshold)

                if showInfo and slot.info then
                    local link = GetLootSlotLink(i)
                    if link and not LootSlotIsCoin(i) then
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

                slot.name:ClearAllPoints()
                if showInfo then
                    slot.name:SetPoint("TOPLEFT", slot.iconFrame, "TOPRIGHT", 6, 0)
                    slot.name:SetPoint("RIGHT", slot, "RIGHT", -4, 0)
                else
                    slot.name:SetPoint("LEFT", slot.iconFrame, "RIGHT", 6, 0)
                    slot.name:SetPoint("RIGHT", slot, "RIGHT", -4, 0)
                end

                slot:SetID(i)
                if slot.SetSlot then
                    slot:SetSlot(i)
                end
                slot.cleared = nil
                slot:SetAlpha(1)
                slot:Enable()
                slot.present = true

                local nameW = (slot.name:GetStringWidth() or 0) + ICON_SIZE + PADDING * 3
                if nameW > maxWidth then maxWidth = nameW end
                if (quality or 0) > maxQuality then maxQuality = quality or 0 end

            end
        end

        for i = visibleCount + 1, table.getn(slots) do
            slots[i].present = false
        end

        ResizeFrame(visibleCount, maxWidth, maxQuality, slotH)
    end

    ---------------------------------------------------------------------------
    -- RelayoutSlots: re-position visible slots after one is cleared
    ---------------------------------------------------------------------------
    local function RelayoutSlots()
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

        if visibleCount > 0 then
            ResizeFrame(visibleCount, maxWidth, maxQuality, slotH)
        end
    end

    ---------------------------------------------------------------------------
    -- OnEvent: main event dispatcher
    ---------------------------------------------------------------------------
    local function OnEvent()
        if event == "LOOT_OPENED" then
            local itemsLeft = GetNumLootItems()
            if autoLootFading or lootFrame:IsShown() or not itemsLeft or itemsLeft == 0 then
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
            if DFUI.lootSelectedSlot == arg1 then DFUI.lootSelectedSlot = nil end
            for _, slot in ipairs(slots) do
                if slot.present and slot:GetID() == arg1 then
                    if autoLootPending then
                        -- Keep the receipt until LOOT_CLOSED, even if another item
                        -- is awaiting confirmation. A cleared slot is no longer actionable.
                        slot.cleared = true
                        slot:Disable()
                        slot:SetAlpha(.55)
                    else
                        slot.present = false
                        slot:Hide()
                        RelayoutSlots()
                    end
                    break
                end
            end

        elseif event == "LOOT_CLOSED" then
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
                for i = 1, table.getn(slots) do
                    if slots[i].present and not slots[i].cleared and slots[i]:GetID() == DFUI.lootSelectedSlot then
                        ToggleDropDownMenu(1, nil, GroupLootDropDown, slots[i], 0, 0)
                        break
                    end
                end
            end

        elseif event == "UPDATE_MASTER_LOOT_LIST" then
            UIDropDownMenu_Refresh(GroupLootDropDown)

        elseif event == "LOOT_BIND_CONFIRM" then
            HandleBindConfirm(arg1)
        end
    end

    ---------------------------------------------------------------------------
    -- Init: called on PLAYER_ENTERING_WORLD
    ---------------------------------------------------------------------------
    local function Init()
        -- Disable default LootFrame (pfUI approach: UnregisterAllEvents only)
        LootFrame:UnregisterAllEvents()
        for i = 1, LOOTFRAME_NUMITEMS or 4 do
            local btn = getglobal("LootButton" .. i)
            if btn then btn:Hide() end
        end

        -- 使用 DFUI 通用窗体工厂（带金属边框 + 羊皮纸背景）
        -- frameStyle=2 = 无头像金属框，适合小窗
        lootFrame = DFUI.CreatePaperDollFrame("DFUILootFrame", UIParent,
                                              FRAME_MIN_WIDTH, 60, 2)
        DFUI.SetWindowLayer(lootFrame)
        lootFrame:SetClampedToScreen(true)
        lootFrame:Hide()

        -- 标题：物品
        lootFrame.title = lootFrame:CreateFontString(nil, "OVERLAY")
        DFUI.StylePanelTitle(lootFrame, lootFrame.title)
        lootFrame.title:SetText("物品")

        -- 红色 X 关闭按钮
        local closeBtn = DFUI.CreateRedButton(lootFrame, "close", function()
            if autoLootFading then ResetLootWindow() else CloseLoot() end
        end)
        closeBtn:SetPoint("TOPRIGHT", lootFrame, "TOPRIGHT", 0, -1)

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
        lootFrame:RegisterEvent("LOOT_BIND_CONFIRM")

        lootFrame:SetScript("OnEvent", OnEvent)

        lootFrame:SetScript("OnHide", function()
            StaticPopup_Hide("CONFIRM_LOOT_DISTRIBUTION")
            if not closingLoot and not autoLootFading then
                CloseLoot()
            end
        end)
    end

    ---------------------------------------------------------------------------
    -- Module entry point
    ---------------------------------------------------------------------------
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")            -- roll/anchor 在 LOGIN 建，早于 frames 的 PEW handler → 稳定接入移动系统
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

    callbacks.scale = function(value)
        if DFUI.lootFrame then
            DFUI.lootFrame:SetScale(value or 1.0)
            if DFUI.lootFrame:IsShown() then RelayoutSlots() end
        end
    end

    callbacks.mousecursor = function(value)
        if value and DFUI_FRAMEPOS then
            DFUI_FRAMEPOS["DFUILootFrame"] = nil
        end
    end

    DFUI:NewCallbacks("Loot", callbacks)
end)
