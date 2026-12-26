-- Dragonflight Loot Roll Module
-- Called by loot.lua Init, not registered as a separate DFUI module.
-- Roll settings (roll_rarity_timer) are in DFUI:NewDefaults("Loot", ...).

-- 按轮次对象判定身份，旧请求不能借复用的 rollID 提交。即使 Loot 面板关闭，
-- 自动投骰也使用这一入口。仅收到取消、明确超时或换世界才移除已提交标记。
local rolls, active = {}, {}
DFUI.LootRoll = rolls
local lifecycle = CreateFrame("Frame")
local releaseFrame
local elapsed = 0

local function cancelAuto(id)
    if DFUI.Assist and DFUI.Assist.CancelAutoRoll then DFUI.Assist:CancelAutoRoll(id) end
end

function rolls:TimeLeft(round)
    if not round or active[round.id] ~= round or not GetLootRollTimeLeft then return nil end
    local ok, left = pcall(GetLootRollTimeLeft, round.id)
    if ok and type(left) == "number" and left == left then return left end
end

function rolls:Cancel(id)
    local round = active[id]
    if not round then return end
    active[id] = nil
    cancelAuto(id)
    if round.frame then releaseFrame(round) end
    if not next(active) then lifecycle:SetScript("OnUpdate", nil) end
end

function rolls:Reset()
    for id in pairs(active) do self:Cancel(id) end
    if DFUI.HideRollPreview then DFUI.HideRollPreview() end
end

-- 面板禁用或手动关窗后没有可见计时条，仍须回收已结束的轮次。
local function expireHidden()
    elapsed = elapsed + (arg1 or 0)
    if elapsed < 0.25 then return end
    elapsed = 0
    for id, round in pairs(active) do
        if not round.frame then
            local left = rolls:TimeLeft(round)
            if left and left <= 0 then rolls:Cancel(id) end
        end
    end
end

function rolls:Start(id, duration)
    if type(id) ~= "number" or id ~= id then return nil end
    local round = active[id]
    if not round then
        if not next(active) then lifecycle:SetScript("OnUpdate", expireHidden) end
        round = { id = id }
        active[id] = round
    end
    if not round.duration and type(duration) == "number" and duration > 0 then
        round.duration = duration
    end
    return round
end

function rolls:IsOpen(round)
    return round and active[round.id] == round and not round.submitted
end

function rolls:Submit(round, mode, automatic)
    if not self:IsOpen(round) or (mode ~= 0 and mode ~= 1 and mode ~= 2) then return false end
    if not automatic then cancelAuto(round.id) end
    local left = self:TimeLeft(round)
    if left and left <= 0 then self:Cancel(round.id) return false end
    if automatic and not left then return false end
    -- 先标记再发出请求，避免同步回调重入。调用成功不表示服务器已接受。
    round.submitted = true
    local ok, err = pcall(RollOnLoot, round.id, mode)
    if not ok then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff6060[DFUI]|r 投骰请求出错，未重试：" .. tostring(err))
    end
    return ok
end

-- 拾取绑定物品要先在原版确认框点确定，投骰才会发出。玩家取消时客户端不发事件，
-- 所以弹框时就把轮次改回可选，并停止对该轮次自动投骰，避免确认框反复弹出。
-- 点确定后客户端发出投骰并触发 CANCEL_LOOT_ROLL，轮次随即结束，不会重复投骰。
function rolls:NeedConfirm(id)
    local round = active[id]
    if not round then return end
    cancelAuto(id)
    round.autoSeen = true
    round.submitted = nil
end

lifecycle:RegisterEvent("CANCEL_LOOT_ROLL")
lifecycle:RegisterEvent("CONFIRM_LOOT_ROLL")
lifecycle:RegisterEvent("PLAYER_LEAVING_WORLD")
lifecycle:RegisterEvent("PLAYER_ENTERING_WORLD")
lifecycle:SetScript("OnEvent", function()
    if event == "CANCEL_LOOT_ROLL" then rolls:Cancel(arg1)
    elseif event == "CONFIRM_LOOT_ROLL" then rolls:NeedConfirm(arg1)
    elseif event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_ENTERING_WORLD" then rolls:Reset() end
end)

DFUI.InitLootRoll = function()
    if DFUI.rollAnchor then return end
    ---------------------------------------------------------------------------
    -- Constants
    ---------------------------------------------------------------------------
    local INITIAL_ROLLS = 4
    local ROLL_WIDTH = 330
    local ROLL_HEIGHT = 104
    local ROLL_SPACING = 8
    local ICON_SIZE = 40
    local BUTTON_SIZE = 26

    local BACKDROP_MAIN = {
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = {left = 4, right = 4, top = 4, bottom = 4}
    }

    local BACKDROP_ICON = {
        bgFile = "Interface\\Buttons\\WHITE8X8",
    }

    local BACKDROP_TIMER = {
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 8,
        insets = {left = 1, right = 1, top = 1, bottom = 1}
    }

    ---------------------------------------------------------------------------
    -- State
    ---------------------------------------------------------------------------
    local rollFrames = {}
    local preview
    local history = {}
    local anchor  -- 拾取框堆叠基准；在 Setup 区赋值，供 RelayoutRolls/预览共享

    ---------------------------------------------------------------------------
    -- Chat message pattern matching (for roll tracking)
    ---------------------------------------------------------------------------
    -- Simplify WoW format patterns: collapse item link into single %s
    local ITEM_LINK_PAT = "%%s|Hitem:%%d:%%d:%%d:%%d|h%[%%s%]|h%%s"
    -- 本地化文本可用 %1$s 指定参数位置。先归一成 %s，并记录物品是否写在玩家之前。
    local function ReadFormat(fmt)
        local _, _, first = string.find(fmt, "%%(%d+)%$")
        local plain = string.gsub(fmt, "%%%d+%$([sd])", "%%%1")
        plain = string.gsub(plain, ITEM_LINK_PAT, "%%s")
        return plain, first ~= nil and first ~= "1"
    end
    local PAT_GREED, GREED_ITEM_FIRST   = ReadFormat(LOOT_ROLL_GREED or "")
    local PAT_NEED, NEED_ITEM_FIRST     = ReadFormat(LOOT_ROLL_NEED or "")
    local PAT_PASSED, PASSED_ITEM_FIRST = ReadFormat(LOOT_ROLL_PASSED or "")

    -- Convert WoW format string to Lua pattern: %s → (.+), %d → (%d+), escape specials
    local function SimplifyPattern(pat)
        local ret = pat
        ret = string.gsub(ret, "([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
        ret = string.gsub(ret, "%%s", "(.+)")
        ret = string.gsub(ret, "%%d", "(%%d+)")
        return ret
    end

    local RE_GREED  = SimplifyPattern(PAT_GREED)
    local RE_NEED   = SimplifyPattern(PAT_NEED)
    local RE_PASSED = SimplifyPattern(PAT_PASSED)

    -- 按玩家、物品的顺序返回捕获结果。
    local function MatchRoll(text, pattern, itemFirst)
        local _, _, player, item = string.find(text, pattern)
        if itemFirst then return item, player end
        return player, item
    end

    -- Blacklist: filter non-player names like "You" / "everyone"
    local rollBlacklist = {}
    if YOU then rollBlacklist[YOU] = true end
    if LOOT_ROLL_ALL_PASSED and PAT_PASSED ~= "" then
        local everyoneStr = MatchRoll(LOOT_ROLL_ALL_PASSED, RE_PASSED, PASSED_ITEM_FIRST)
        if everyoneStr then rollBlacklist[everyoneStr] = true end
    end

    ---------------------------------------------------------------------------
    -- Helpers
    ---------------------------------------------------------------------------
    -- 每列保留原来的四个位置，额外框横向换列。靠边时将整组移回屏内。
    local function RelayoutRolls()
        local count = 0
        for _, rf in ipairs(rollFrames) do
            if rf:IsShown() then count = count + 1 end
        end
        if count == 0 then return end
        local dx, dy = ROLL_WIDTH + ROLL_SPACING, ROLL_HEIGHT + ROLL_SPACING
        local x, y = 0, 0
        local left = anchor.GetLeft and anchor:GetLeft()
        local bottom = anchor.GetBottom and anchor:GetBottom()
        if left and bottom and GetScreenWidth and GetScreenHeight then
            local scale = anchor:GetEffectiveScale() or 1
            local w = math.ceil(count / INITIAL_ROLLS) * dx - ROLL_SPACING
            local h = math.min(count, INITIAL_ROLLS) * dy - ROLL_SPACING
            x = math.max(-left, math.min(0, GetScreenWidth() / scale - left - w))
            y = math.max(-bottom, math.min(0, GetScreenHeight() / scale - bottom - h))
        end
        local shown = 0
        for _, rf in ipairs(rollFrames) do
            if rf:IsShown() then
                local col = math.floor(shown / INITIAL_ROLLS)
                rf:ClearAllPoints()
                rf:SetPoint("BOTTOM", anchor, "BOTTOM",
                    x + col * dx, y + (shown - col * INITIAL_ROLLS) * dy)
                shown = shown + 1
            end
        end
    end

    releaseFrame = function(round)
        local frame = round.frame
        round.frame = nil
        frame.round, frame.rollID, frame.rollTime, frame.itemname = nil, nil, nil, nil
        frame.artRetries = nil
        frame:Hide()
        RelayoutRolls()
    end

    local function GetDB(key)
        return DFUI:GetTempDB("Loot", key)
    end

    local function SafeQualityColor(quality)
        return ITEM_QUALITY_COLORS[quality] or ITEM_QUALITY_COLORS[0]
    end

    -- CHAT_MSG_LOOT has a link but no roll ID. Only attribute a message
    -- to a unique round. A player may roll on both copies of the same item.
    local function itemKey(link)
        local _,_,key=string.find(link or "","(item:[%d:%-]+)")
        return key
    end
    local function counts(frame)
        local data=frame.round and frame.round.record
        local function text(kind)
            if data and data.ambiguous then return "?" end
            local n=data and table.getn(data[kind]) or 0
            return n>0 and n or ""
        end
        frame.needBtn.count:SetText(text("NEED"))
        frame.greedBtn.count:SetText(text("GREED"))
        frame.passBtn.count:SetText(text("PASS"))
    end
    local function AddCache(link, player, kind)
        local key=itemKey(link)
        if not key or rollBlacklist[player] then return end
        local name=GetItemInfo(key)
        local matches={}
        for _,round in pairs(active) do
            local data=round.record
            if data and (data.key==key or (not data.key and name and data.name==name)) then
                table.insert(matches,round)
            end
        end
        for _,round in ipairs(matches) do
            local data=round.record
            if table.getn(matches)>1 then
                data.ambiguous=true
            elseif not data.ambiguous then
                for _,n in ipairs(data[kind]) do if n==player then return end end
                table.insert(data[kind],player)
            end
            if round.frame then counts(round.frame) end
        end
    end
    _G.SLASH_DFROLLS1="/dfrolls"
    SlashCmdList.DFROLLS=function()
        DEFAULT_CHAT_FRAME:AddMessage("DFUI  最近投骰（仅记录本次登录收到的选择消息）")
        for _,data in ipairs(history) do
            local label="#"..data.id.." "..(data.link or data.name or "?")
            if data.ambiguous then label=label.." · 同物品多轮投骰，无法区分"
            else
                local function summary(kind,title)
                    if data[kind][1] then label=label.." · "..title.." "..table.concat(data[kind],"、") end
                end
                summary("NEED","需求")
                summary("GREED","贪婪")
                summary("PASS","放弃")
            end
            DEFAULT_CHAT_FRAME:AddMessage(label)
        end
    end

    ---------------------------------------------------------------------------
    -- CreateRollButton
    ---------------------------------------------------------------------------
    local function CreateRollButton(parent, normalTex, highlightTex, onClick, tooltipText, rollType)
        local btn = CreateFrame("Button", nil, parent)
        btn:SetWidth(BUTTON_SIZE)
        btn:SetHeight(BUTTON_SIZE)
        btn:SetNormalTexture(normalTex)
        if highlightTex then
            btn:SetHighlightTexture(highlightTex)
        else
            -- 原生 Pass-Highlight 带方形底色。用按钮本身的透明轮廓叠加高光。
            local light = btn:CreateTexture(nil, "HIGHLIGHT")
            light:SetAllPoints(btn)
            light:SetTexture(normalTex)
            light:SetBlendMode("ADD")
            light:SetAlpha(.45)
        end
        btn:SetScript("OnClick", onClick)
        btn.rollType = rollType

        btn:SetScript("OnEnter", function()
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:SetText(tooltipText or "")
            -- show player list from cache
            local frame = this:GetParent()
            local data=frame.round and frame.round.record
            GameTooltip:AddLine("/dfrolls 查看最近投骰",.6,.82,1)
            if data and data.ambiguous then
                GameTooltip:AddLine("同物品多轮投骰，无法区分选择人数。",1,.65,.2)
            elseif data and this.rollType then
                local players = data[this.rollType]
                if players then
                    for i = 1, table.getn(players) do
                        GameTooltip:AddLine(players[i])
                    end
                end
            end
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        -- count overlay
        btn.count = btn:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Count(btn.count)
        btn.count:SetPoint("CENTER", btn, "CENTER", 0, 0)
        btn.count:SetTextColor(1, 1, 1, 1)
        btn.count:SetText("")

        return btn
    end

    ---------------------------------------------------------------------------
    -- CreateRollFrame
    ---------------------------------------------------------------------------
    local PaintRollItem
    local function CreateRollFrame(id)
        local frame = CreateFrame("Frame", id and ("DFUIRollFrame" .. id) or "DFUIRollPreview", UIParent)
        frame:SetWidth(ROLL_WIDTH)
        frame:SetHeight(ROLL_HEIGHT)
        DFUI.SetWindowLayer(frame, "LootRoll")

        frame:SetBackdrop(BACKDROP_MAIN)
        frame:SetBackdropColor(0.04, 0.04, 0.04, 0.88)
        frame:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.9)

        DFUI.tools.GradientLine(frame, "TOP", -1, 2)
        DFUI.tools.GradientLine(frame, "BOTTOM", 1, 2)

        local innerShadow = frame:CreateTexture(nil, "ARTWORK")
        innerShadow:SetTexture("Interface\\Buttons\\WHITE8X8")
        innerShadow:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
        innerShadow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
        innerShadow:SetHeight(8)
        innerShadow:SetGradientAlpha("VERTICAL", 0, 0, 0, 0, 0, 0, 0, 0.3)

        local iconShadow = frame:CreateTexture(nil, "ARTWORK")
        iconShadow:SetTexture("Interface\\Buttons\\WHITE8X8")
        iconShadow:SetVertexColor(0, 0, 0, 0.6)
        iconShadow:SetWidth(ICON_SIZE + 6)
        iconShadow:SetHeight(ICON_SIZE + 6)
        iconShadow:SetPoint("TOPLEFT", frame, "TOPLEFT", 14 - 3, -(14 - 3))

        frame.iconFrame = CreateFrame("Frame", nil, frame)
        frame.iconFrame:SetWidth(ICON_SIZE)
        frame.iconFrame:SetHeight(ICON_SIZE)
        frame.iconFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -14)
        frame.iconFrame:SetBackdrop(BACKDROP_ICON)
        frame.iconFrame:SetBackdropColor(0, 0, 0, 0.8)
        frame.iconFrame:EnableMouse(false)

        frame.icon = frame.iconFrame:CreateTexture(nil, "ARTWORK")
        frame.icon:SetAllPoints(frame.iconFrame)

        -- 掷骰与拾取共用品质框，不继承拾取窗口的显示开关。
        frame.iconBorder = frame.iconFrame:CreateTexture(nil, "OVERLAY")
        DFUI.ItemArt.FitBorder(frame.iconBorder, frame.iconFrame, ICON_SIZE)

        frame.iconBtn = CreateFrame("Button", nil, frame)
        frame.iconBtn:SetWidth(ICON_SIZE)
        frame.iconBtn:SetHeight(ICON_SIZE)
        frame.iconBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -14)
        frame.iconBtn:SetScript("OnEnter", function()
            if not frame.rollID then return end
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:SetLootRollItem(frame.rollID)
        end)
        frame.iconBtn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        frame.iconBtn:SetScript("OnClick", function()
            if not frame.rollID then return end
            if IsControlKeyDown() then
                DressUpItemLink(GetLootRollItemLink(frame.rollID))
            elseif IsShiftKeyDown() then
                if ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                    ChatFrameEditBox:Insert(GetLootRollItemLink(frame.rollID))
                end
            end
        end)

        frame.bindText = frame:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(frame.bindText, "rowSub")
        frame.bindText:SetJustifyH("LEFT")

        frame.itemName = frame:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(frame.itemName, "rowMain")
        frame.itemName:SetJustifyH("LEFT")
        frame.itemName:SetPoint("TOPLEFT", frame.iconFrame, "TOPRIGHT", 10, -2)
        frame.itemName:SetPoint("RIGHT", frame, "RIGHT", -24, 0)

        frame.timerFrame = CreateFrame("Frame", nil, frame)
        frame.timerFrame:SetPoint("TOPLEFT", frame.bindText, "BOTTOMLEFT", 0, -8)
        frame.timerFrame:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
        frame.timerFrame:SetHeight(10)
        frame.timerFrame:SetBackdrop(BACKDROP_TIMER)
        frame.timerFrame:SetBackdropColor(0, 0, 0, 0.6)
        frame.timerFrame:SetBackdropBorderColor(0.25, 0.25, 0.25, 0.6)
        frame.timerFrame:EnableMouse(false)

        frame.timer = CreateFrame("StatusBar", nil, frame.timerFrame)
        frame.timer:SetPoint("TOPLEFT", frame.timerFrame, "TOPLEFT", 2, -2)
        frame.timer:SetPoint("BOTTOMRIGHT", frame.timerFrame, "BOTTOMRIGHT", -2, 2)
        frame.timer:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        frame.timer:SetStatusBarColor(0.8, 0.8, 0.8, 0.8)
        frame.timer:SetMinMaxValues(0, 1)

        frame.timer:SetScript("OnUpdate", function()
            if not frame.round then return end
            local left = rolls:TimeLeft(frame.round)
            if left and left <= 0 then rolls:Cancel(frame.rollID) return end
            if left then this:SetValue(math.min(left, frame.rollTime)) end
            if frame.artRetries and rolls:IsOpen(frame.round) then
                frame.artElapsed = frame.artElapsed + (arg1 or 0)
                if frame.artElapsed >= .25 then
                    frame.artElapsed = 0
                    frame.artRetries = frame.artRetries - 1
                    if PaintRollItem(frame) or frame.artRetries == 0 then frame.artRetries = nil end
                end
            end
        end)

        -- Buttons positioned independently (pfUI approach)
        -- Each has its own Y offset to compensate for inconsistent texture padding
        local btnLeft = ICON_SIZE + 22
        local btnSpacing = BUTTON_SIZE + 6

        frame.needBtn = CreateRollButton(frame,
            "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
            "Interface\\Buttons\\UI-GroupLoot-Dice-Highlight",
            function() rolls:Submit(frame.round, 1) end,
            NEED or "Need", "NEED")
        frame.needBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", btnLeft, 10)

        frame.greedBtn = CreateRollButton(frame,
            "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
            "Interface\\Buttons\\UI-GroupLoot-Coin-Highlight",
            function() rolls:Submit(frame.round, 2) end,
            GREED or "Greed", "GREED")
        frame.greedBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", btnLeft + btnSpacing, 9)

        frame.passBtn = CreateRollButton(frame,
            "Interface\\Buttons\\UI-GroupLoot-Pass-Up", nil,
            function() rolls:Submit(frame.round, 0) end,
            PASS or "Pass", "PASS")
        frame.passBtn:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", btnLeft + btnSpacing * 2, 12)

        frame.bindText:SetPoint("TOPLEFT", frame.itemName, "BOTTOMLEFT", 0, -4)

        -- Close button — DFUI red button style, pass and hide
        frame.closeBtn = DFUI.CreateRedButton(frame, "close", function()
            if frame == preview then DFUI.HideRollPreview() return end
            local round = frame.round
            if not round then return end
            rolls:Submit(round, 0)
            if round.frame == frame then releaseFrame(round) end
        end)
        frame.closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
        frame.closeBtn:SetWidth(18)
        frame.closeBtn:SetHeight(18)

        return frame
    end

    ---------------------------------------------------------------------------
    -- Late item information must never reopen a round or reset its timer.
    ---------------------------------------------------------------------------
    PaintRollItem = function(frame)
        local texture, name, count, quality, bop = GetLootRollItemInfo(frame.rollID)
        if texture == "" then texture = nil end
        if name == "" then name = nil end
        local color = SafeQualityColor(quality)

        frame.itemname = name
        frame.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
        DFUI.ItemArt.Icon(frame.icon)
        DFUI.ItemArt.Border(frame.iconBorder, quality)

        local displayName = name or UNKNOWN or "?"
        if name and count and count > 1 then
            displayName = count .. "x " .. name
        end
        frame.itemName:SetText(displayName)
        frame.itemName:SetTextColor(color.r, color.g, color.b)
        frame:SetBackdropBorderColor(color.r, color.g, color.b, 0.6)

        if GetDB("roll_rarity_timer") then
            frame.timer:SetStatusBarColor(color.r, color.g, color.b, 0.8)
        else
            frame.timer:SetStatusBarColor(0.8, 0.8, 0.8, 0.8)
        end

        if bop == nil then
            frame.bindText:SetText("")
        elseif bop then
            frame.bindText:SetText("拾取绑定")
            frame.bindText:SetTextColor(1, .6, .2)
        else
            frame.bindText:SetText("装备绑定")
            frame.bindText:SetTextColor(.78, .74, .65)
        end

        local data=frame.round and frame.round.record
        if data then
            data.name=name
            if name and GetLootRollItemLink then
                data.link=GetLootRollItemLink(frame.rollID)
                data.key=itemKey(data.link)
            end
        end
        counts(frame)

        return texture and name and quality ~= nil and bop ~= nil
    end

    ---------------------------------------------------------------------------
    -- 同一 ID 的重复通知不新建框，也不重置计时或重新打开已关闭的框。
    local function OnStartRoll(id, rollTime)
        local round = rolls:Start(id, rollTime)
        if not rolls:IsOpen(round) or round.frame then return end
        if preview then preview:Hide() end
        local frame
        for _,rf in ipairs(rollFrames) do
            if not rf.round then frame=rf break end
        end
        round.record={id=id,NEED={},GREED={},PASS={}}
        table.insert(history,1,round.record)
        if table.getn(history)>10 then table.remove(history) end
        if not frame then
            local index = table.getn(rollFrames) + 1
            frame = CreateRollFrame(index)
            rollFrames[index] = frame
        end
        frame.round, round.frame = round, frame
        frame.rollID = id
        frame.rollTime = round.duration or math.max(rolls:TimeLeft(round) or 0, 1)
        frame.timer:SetMinMaxValues(0, frame.rollTime)
        frame.timer:SetValue(frame.rollTime)
        frame.needBtn:Enable()
        frame.greedBtn:Enable()
        frame.passBtn:Enable()
        if not PaintRollItem(frame) then
            frame.artRetries, frame.artElapsed = 20, 0
        end
        frame:Show()
        RelayoutRolls()
    end

    ---------------------------------------------------------------------------
    -- Setup
    ---------------------------------------------------------------------------
    anchor = CreateFrame("Frame", "DFUIRollAnchor", UIParent)
    anchor:SetWidth(ROLL_WIDTH)
    anchor:SetHeight(ROLL_HEIGHT)
    anchor:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
    anchor:Show()  -- overlay 是 anchor 的子框，父须 shown 子才可见（布局模式金色框依赖此）
    DFUI.rollAnchor = anchor

    for i = 1, INITIAL_ROLLS do
        rollFrames[i] = CreateRollFrame(i)
        rollFrames[i]:Hide()  -- 锚定交给 RelayoutRolls（向上堆叠、紧凑重排）
    end

    -- Replace global function (pfUI approach) — handles START_LOOT_ROLL
    _G.GroupLootFrame_OpenNewFrame = OnStartRoll

    -- CHAT_MSG_LOOT listener for roll tracking
    local rollScanner = CreateFrame("Frame")
    rollScanner:RegisterEvent("CHAT_MSG_LOOT")
    rollScanner:SetScript("OnEvent", function()
        local player, item

        player, item = MatchRoll(arg1, RE_NEED, NEED_ITEM_FIRST)
        if player and item then
            AddCache(item, player, "NEED")
            return
        end

        player, item = MatchRoll(arg1, RE_GREED, GREED_ITEM_FIRST)
        if player and item then
            AddCache(item, player, "GREED")
            return
        end

        player, item = MatchRoll(arg1, RE_PASSED, PASSED_ITEM_FIRST)
        if player and item then
            AddCache(item, player, "PASS")
            return
        end
    end)

    ---------------------------------------------------------------------------
    -- Layout-mode preview (布局模式下临时显示示例框，供 Ctrl+Shift+Alt 拖动定位)
    ---------------------------------------------------------------------------
    function DFUI.ShowRollPreview()
        for _, rf in ipairs(rollFrames) do
            if rf:IsShown() then return end
        end
        if not preview then
            preview = CreateRollFrame(nil)
            preview:SetPoint("BOTTOM", anchor, "BOTTOM", 0, 0)
        end
        local rf = preview
        rf.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        DFUI.ItemArt.Icon(rf.icon)
        DFUI.ItemArt.Border(rf.iconBorder, 5)
        rf:SetBackdropBorderColor(1, 0.82, 0, 0.6)
        rf.itemName:SetText("拾取面板（示例）")
        rf.bindText:SetText("拖动此框调整掷骰窗口的位置")
        rf.bindText:SetTextColor(.78, .74, .65)
        rf.timer:SetMinMaxValues(0, 1)
        rf.timer:SetValue(1)
        rf.needBtn.count:SetText("")
        rf.greedBtn.count:SetText("")
        rf.passBtn.count:SetText("")
        rf:Show()
    end

    function DFUI.HideRollPreview()
        if preview then preview:Hide() end
    end

    DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[DFUI]|r LootRoll 模块已加载")
end
