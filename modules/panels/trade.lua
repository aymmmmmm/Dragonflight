setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Trade", { enabled = {true} })

-- Dragonflight 10.1 FrameXML/TradeFrame.xml，尺寸为未缩放的 UI 单位。
local TEX = "Interface\\AddOns\\Dragonflight\\media\\tex\\panels\\df\\trade\\"
local WIDTH, HEIGHT = 344, 446
local ENCHANT = 7

local function anchor(region, point, relative, other, x, y)
    region:ClearAllPoints()
    region:SetPoint(point, relative, other, x, y)
end

local function place(region, x, y, w, h)
    anchor(region, "TOPLEFT", TradeFrame, "TOPLEFT", x, y)
    if w then region:SetWidth(w) end
    if h then region:SetHeight(h) end
end

local function artwork(parent, layer, file)
    local t = parent:CreateTexture(nil, layer)
    t:SetTexture(TEX .. file .. ".tga")
    return t
end

-- 短名保留原来的中心。长名先用满头像和关闭按钮之间的空间，再按实际字宽缩小。
local function nameLayout(label, x, width, maxWidth)
    local path, size, flags = label:GetFont()
    place(label, x, -4, width, 12)
    local last
    return function()
        local name = label:GetText()
        if not path or not size or name == last then return end
        last = name
        label:SetFont(path, size, flags or "")
        local length = DFUI.MeasureWidth(name, label)
        label:SetWidth(length > width - 2 and maxWidth or width)
        local fitted = size
        while length > maxWidth - 2 and fitted > 10 do
            fitted = fitted - 1
            label:SetFont(path, fitted, flags or "")
            length = DFUI.MeasureWidth(name, label)
        end
    end
end

local function setupFrame()
    DFUI.HidePanelTextures(TradeFrame, {match = "UI%-TradeFrame"})
    TradeFrame:SetWidth(WIDTH)
    TradeFrame:SetHeight(HEIGHT)
    -- 旧 384×512 模板右侧 35、底部 72 是透明留白，缩框后要恢复鼠标命中。
    TradeFrame:SetHitRectInsets(0, 0, 0, 0)
    -- SetLeftFrame 默认贴屏幕左边。给突出的金属头像留边，不改变居中或自定义位置。
    HookScript(TradeFrame, "OnShow", function()
        if UIParent.left == TradeFrame and TradeFrame:GetLeft() == 0 then
            TradeFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -104)
        end
    end)

    local bg = DFUI.CreatePaperDollFrame("DFUI_TradeBg", TradeFrame, WIDTH, HEIGHT, 2, -1)
    bg:SetPoint("TOPLEFT", TradeFrame, "TOPLEFT", 0, 0)
    -- 保留 CreatePaperDollFrame 的共享石纹和默认坐标，避免旧客户端加载独立石纹时显示绿底。
    -- TradeRecipientBG 只在对方一侧叠 15% 白。1.12 用独立层保证绘制在石纹之上。
    local recipientBG = bg:CreateTexture(nil, "BORDER")
    recipientBG:SetTexture("Interface\\Buttons\\WHITE8X8")
    recipientBG:SetAlpha(.15)
    recipientBG:SetPoint("TOPLEFT", bg, "TOPRIGHT", -172, -20)
    recipientBG:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", 0, 0)
    place(artwork(bg, "ARTWORK", "streaks"), 6, -21, WIDTH - 8, 43)

    -- 右栏自带左边和底角。两张头像均沿用原生 SetPortraitTexture 更新。
    local header = CreateFrame("Frame", nil, TradeFrame)
    header:SetAllPoints(TradeFrame)
    header:SetFrameLevel(TradeFrame:GetFrameLevel() + 3)
    local corner = artwork(header, "ARTWORK", "corner")
    corner:SetWidth(14)
    corner:SetHeight(14)
    corner:SetPoint("BOTTOMLEFT", TradeFrame, "BOTTOMRIGHT", -178, -3)
    local divider = artwork(header, "ARTWORK", "divider")
    divider:SetWidth(16)
    divider:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", -178, -50)
    divider:SetPoint("BOTTOMLEFT", corner, "TOPLEFT", 0, 0)

    -- 共用同一张 2x 金属角整图，压在原生圆形头像上方。
    bg.edges[1]:Hide()
    -- 交易专用整图的金圈圆心在 (130.5,130.5)，两边头像都以此为中心。
    local faceInset = 75 * 130.5 / 256 - 54 / 2
    local function portrait(face, x)
        DFUI.AttachPortrait(header, face, x + faceInset, 16 - faceInset)
        face:SetWidth(54)
        face:SetHeight(54)
        place(artwork(header, "OVERLAY", "portrait"), x, 16, 75, 75)
    end
    portrait(TradeFramePlayerPortrait, -13)
    portrait(TradeFrameRecipientPortrait, WIDTH - 186)
    -- 1.12 没有 MaskTexture，原生刷新会重设 UV。裁掉四周各 5%，圆形边沿落在金环内。
    local function cropPortraits()
        TradeFramePlayerPortrait:SetTexCoord(.05, .95, .05, .95)
        TradeFrameRecipientPortrait:SetTexCoord(.05, .95, .05, .95)
    end
    cropPortraits()
    local playerName = nameLayout(TradeFramePlayerNameText, 65, 100, 100)
    local recipientName = nameLayout(TradeFrameRecipientNameText, 230, 80, 92)
    hooksecurefunc("TradeFrame_Update", function()
        cropPortraits()
        playerName()
        recipientName()
    end, true)

    TradeFrameCloseButton:Hide()
    local close = DFUI.CreateRedButton(header, "close", function() HideUIPanel(TradeFrame) end)
    close:SetPoint("TOPRIGHT", TradeFrame, "TOPRIGHT", 1, 0)
    return bg
end

-- 只调整大理石底的不透明度，边框、高亮和物品保持原色。
local function inset(bg, name, left, top, right, bottom, alpha)
    local box = DFUI.CreateRetailInset(bg, {
        name = "DFUI_Trade" .. name .. "Inset",
        anchors = {left, -top, right - WIDTH, HEIGHT - bottom},
    })
    box.bg:SetAlpha(alpha)
    box:Show()
    return box
end

-- 沿用邮件面板的做法，移动原生匿名硬币和右边框，保留 EditBox 脚本及焦点顺序。
local function coinBox(box, x, width)
    anchor(box, "TOPLEFT", TradePlayerInputMoneyFrame, "TOPLEFT", x, 0)
    box:SetWidth(width)
    box:SetTextInsets(0, 18, 0, 0)
    anchor(getglobal(box:GetName().."Right"), "RIGHT", box, "RIGHT", 0, 0)
    for _, region in ipairs({box:GetRegions()}) do
        if region:GetObjectType() == "Texture" and string.find(string.lower(region:GetTexture() or ""), "ui%-moneyicons") then
            -- 旧版钱币在 13×13 贴图内还有一圈透明边。
            region:SetWidth(14)
            region:SetHeight(14)
            anchor(region, "RIGHT", box, "RIGHT", -3, 0)
            region:SetDrawLayer("ARTWORK")
        end
    end
end

local function setupMoney(bg)
    inset(bg, "PlayerInputMoney", 4, 58, 166, 82, 1)
    local recipient = inset(bg, "RecipientMoney", 175, 58, 338, 81, 0)
    -- ThinGoldEdgeTemplate 的三段合为 161×20，零金额时也保留金边。
    local gold = artwork(recipient, "BORDER", "money")
    place(gold, 176, -60, 161, 20)
    gold:SetAlpha(0.6)
    -- 10.1 银、铜框的可见宽度是 48 - 10。各收 1，连同左伸 5 的边框一起放入凹框。
    place(TradePlayerInputMoneyFrame, 11, -61, 154, 20)
    coinBox(TradePlayerInputMoneyFrameGold, 0, 62)
    coinBox(TradePlayerInputMoneyFrameSilver, 71, 37)
    coinBox(TradePlayerInputMoneyFrameCopper, 117, 37)
    anchor(TradeRecipientMoneyFrame, "TOPRIGHT", TradeFrame, "TOPRIGHT", -5, -64)
end

local function setupColumn(bg, side, left, right, firstX, highlightX, alpha)
    inset(bg, side .. "Items", left, 83, right, 352, alpha)
    inset(bg, side .. "Enchant", left, 354, right, 418, alpha)
    local highlight = getglobal("TradeHighlight" .. side)
    local enchant = getglobal("TradeHighlight" .. side .. "Enchant")
    place(highlight, highlightX, -85, 150, 266)
    anchor(enchant, "TOPLEFT", highlight, "BOTTOMLEFT", 0, -4)
    enchant:SetWidth(150)
    enchant:SetHeight(61)

    -- 两版行模板相同，保留原生空槽、名字底图、附魔锤和所有物品按钮脚本。
    local prefix = "Trade" .. side .. "Item"
    local previous
    for i = 1, ENCHANT do
        local row = getglobal(prefix .. i)
        if previous then
            anchor(row, "TOPLEFT", previous, "BOTTOMLEFT", 0, i == ENCHANT and -28 or -7)
        else
            place(row, firstX, -89)
        end
        previous = row
        local button = getglobal(prefix .. i .. "ItemButton")
        local border = button:CreateTexture(nil, "OVERLAY")
        border:SetAllPoints(button)
        border:Hide()
        button.dfuiBorder = border
    end
    -- 标签底边与第七槽的可见上沿（行顶向上约 2）之间留 2 个单位。
    local label = getglobal("TradeFrame" .. side .. "EnchantText")
    local path, size, flags = label:GetFont()
    if path and size then label:SetFont(path, size + 1, flags or "") end
    anchor(label, "BOTTOMLEFT", previous, "TOPLEFT", 0, 4)
end

-- 1.12 己方第四个返回值不可靠。优先读链接颜色，物品缓存尚未就绪时也能显示。
local function playerQuality(i)
    local link = GetTradePlayerItemLink(i)
    if not link then return end
    local hex = string.lower(string.sub(link, 1, 10))
    for q, color in pairs(ITEM_QUALITY_COLORS) do
        if color.hex == hex then return q end
    end
    local _, _, item = string.find(link, "(item:[%-%d:]+)")
    if item then
        local _, _, q = GetItemInfo(item)
        return q
    end
end

local function updateQuality(prefix, i, quality, filled)
    local id = prefix .. i
    local button = getglobal(id .. "ItemButton")
    local border = button.dfuiBorder
    local color = ITEM_QUALITY_COLORS[quality]
    if i ~= ENCHANT then
        local c = color or DFUI.PANEL_TITLE_COLOR
        getglobal(id .. "Name"):SetTextColor(c.r, c.g, c.b)
    end
    local icon = getglobal(id .. "ItemButtonIconTexture")
    if icon then
        if filled then DFUI.ItemArt.Icon(icon)
        else icon:SetTexCoord(0, 1, 0, 1) end
    end
    local active = filled and quality and quality >= 0
    if active then DFUI.ItemArt.Border(border, quality) end
    DFUI.ItemArt.SlotRim(button, border, active)
end

DFUI:NewMod("Trade", 5, function()
    local bg = setupFrame()
    -- 继承的 ButtonFrameTemplate.Inset 经 SetAtticHeight(440) 后，两条边在 440 和 446-26。
    -- 在 1.12 中按从上到下的顺序给出范围，保留横跨两栏的按钮槽。
    inset(bg, "Footer", 4, HEIGHT - 26, WIDTH - 6, 440, 1)
    setupMoney(bg)
    setupColumn(bg, "Player", 4, 166, 14, 6, 1)
    setupColumn(bg, "Recipient", 175, 338, 182, 176, 0.1)

    -- 全量刷新和单槽变更都走原生更新函数，后置处理只更新本槽外观。
    hooksecurefunc("TradeFrame_UpdatePlayerItem", function(i)
        updateQuality("TradePlayerItem", i, playerQuality(i), GetTradePlayerItemInfo(i))
    end, true)
    hooksecurefunc("TradeFrame_UpdateTargetItem", function(i)
        local name, _, _, quality = GetTradeTargetItemInfo(i)
        updateQuality("TradeRecipientItem", i, name and quality, name)
    end, true)

    anchor(TradeFrameTradeButton, "BOTTOMRIGHT", TradeFrame, "BOTTOMRIGHT", -85, 5)
    anchor(TradeFrameCancelButton, "TOPLEFT", TradeFrameTradeButton, "TOPRIGHT", 3, 0)
    -- Keep the 22-high trade buttons legible even after a native label refresh.
    TradeFrameTradeButton.dfQuietLabel = true
    TradeFrameCancelButton.dfQuietLabel = true
    DFUI.SkinActionButtons(TradeFrameTradeButton, TradeFrameCancelButton)
    CenterFrame(TradeFrame)
    DFUI:NewCallbacks("Trade", {})
end)
