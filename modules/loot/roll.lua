-- Dragonflight Loot Roll Module
-- Called by loot.lua Init, not registered as a separate DFUI module.
-- Roll settings (roll_rarity_timer) are in DFUI:NewDefaults("Loot", ...).

-- 按轮次对象判定身份，旧请求不能借复用的 rollID 提交。即使 Loot 面板关闭，
-- 自动投骰也使用这一入口。仅收到取消、明确超时或换世界才移除已提交标记。
local rolls, active = {}, {}
DFUI.LootRoll = rolls
local lifecycle = CreateFrame("Frame")
local releaseFrame, fillSlots, resetting
local elapsed = 0

-- 10.1 GroupLootFrameTemplate. Atlas coordinates are source pixels,
-- not UI coordinates. The settings sample uses these same slices.
-- 原版客户端拒绝边长达到 1024 的贴图，-512 文件是把用到的区域原样重排的版本，
-- 排法和核对见 tests/texture_sizes.py。
local path = DFUI:GetInfoOrCons("tex") .. "loot\\roll-"
local art = {
    toast = path.."toast-512.tga", rings = path.."rings-512.tga", buttons = path.."buttons.tga",
    bar = path.."bar.tga", dice = path.."dice-512.tga",
    -- left, top, normal XY, highlight XY, pushed XY, count inset XY
    NEED  = {201, 6, 65,237, 65,203,  1,465,  1,1},
    PASS  = {239, 4, 65,339, 65,305, 65,271,  0,0},
    GREED = {201,33,  1,431,  1,397,  1,363,  1,3},
}
rolls.art = art
local rims = { [2]=1, [3]=61, [4]=121, [5]=181, [6]=241, [7]=301 }

function art.Background(t)
    t:SetTexture(art.toast)
    t:SetTexCoord(1/512,278/512,79/256,146/256)
end

function art.Border(t,r,g,b)
    t:SetTexture(art.toast)
    t:SetTexCoord(1/512,287/512,1/256,77/256)
    t:SetVertexColor(r,g,b)
end

function art.Rim(t,quality)
    local x = rims[quality] or rims[2]
    t:SetTexture(art.rings)
    t:SetTexCoord(x/512,(x+58)/512,1/64,59/64)
end

function art.Button(t,spec,index)
    local x,y = spec[index],spec[index+1]
    t:SetTexture(art.buttons)
    t:SetTexCoord(x/512,(x+32)/512,y/512,(y+32)/512)
end

local fonts = DFUI.RollFonts
function art.Font(fs,number,size)
    local f = fonts[GetLocale()] or fonts.enUS
    local font = number and f[3] or f[1]
    local selected = DFUI:GetTempDB("GUI-Dragonflight","globalFont")
    if selected and selected ~= "BigNoodleTitling" then font = DFUI.Typography.face end
    size = size or (number and f[4] or f[2])
    local flags = number and "OUTLINE" or ""
    fs:SetFont(font,size,flags)
    if not fs:GetFont() then fs:SetFont(DFUI.Typography.face,size,flags) end
    if number then fs:SetShadowOffset(0,0) else DFUI.Typography.Shadow(fs) end
end

-- LootToast 的内框从 y=10 到 48。名称和绑定共用这 38 个单位，中心在 y=29。
local function placeRollText(fs,x,y,w,h)
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT",fs:GetParent(),"TOPLEFT",x,y)
    fs:SetWidth(w)
    fs:SetHeight(h)
end

local textWidth = 125
local fitWidth = textWidth - 2 -- 给阴影和取整留出余量
local function fitRollText(fs,value,preferred,minimum)
    art.Font(fs,false,preferred)
    local face,size = fs:GetFont()
    local fit = DFUI.Typography.Fit(value,fitWidth,face,size,"",minimum)
    if fit ~= size then art.Font(fs,false,fit) end
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("MIDDLE")
    return fit == minimum and DFUI.MeasureWidth(value,fs) > fitWidth
end

-- 实际投骰、HUD 示范和设置页共用排版。按未折行的宽度测量，复用时从原字号算起。
function art.ItemText(title,bind,name,bop,place,y)
    place,y = place or placeRollText,y or 0
    local wrapped = fitRollText(title,name,nil,11)
    if wrapped then DFUI.Motion.noticeText(title,name,fitWidth) else title:SetText(name) end
    if bop == nil then
        place(title,60,y-14,textWidth,30)
        art.Font(bind,false,11)
        bind:SetText("")
        return
    end

    local caption = DFUI.L(bop and "拾取绑定" or "装备绑定")
    -- 俄语全称过长时保留区分两种绑定的关键字，与「При надевании」对应。
    if bop and GetLocale()=="ruRU" and DFUI.MeasureWidth(caption,title:GetFont(),9,"") > fitWidth then
        caption = "При получении"
    end
    if fitRollText(bind,caption,wrapped and 10 or 11,9) then
        caption = DFUI.TruncateToWidth(caption,fitWidth,bind)
    end
    bind:SetText(caption)
    bind:SetTextColor(unpack(bop and DFUI.Typography.orange or DFUI.Typography.hint))
    if wrapped then
        place(title,60,y-12,textWidth,23)
        place(bind,60,y-36,textWidth,10)
    else
        place(title,60,y-13,textWidth,18)
        place(bind,60,y-32,textWidth,13)
    end
end

-- 45 帧每行 8 帧，每帧 58x74，四周各留 1 像素。
local function diceFrame(btn,n)
    local row = math.floor(n/8)
    local x,y = (n-row*8)*60+1,row*76+1
    btn.dice:SetTexCoord(x/512,(x+58)/512,y/512,(y+74)/512)
    btn.diceIndex = n
end

art.DiceFrame=diceFrame

local function stopDice(btn)
    if not btn or not btn.diceTime then return end
    btn.diceTime = nil
    btn.dice:Hide()
    btn.normal:SetAlpha(1)
    btn.pushed:SetAlpha(1)
    btn.light:SetAlpha(1)
end

local function playDice(btn)
    btn.diceTime = 0
    btn.normal:SetAlpha(0)
    btn.pushed:SetAlpha(0)
    btn.light:SetAlpha(0)
    diceFrame(btn,0)
    btn.dice:Show()
end

local function updateDice(btn,dt)
    btn.diceTime = btn.diceTime + dt
    if btn.diceTime >= 1.47 then stopDice(btn) return end
    local n = math.floor(btn.diceTime*44/1.47)
    if btn.diceIndex ~= n then diceFrame(btn,n) end
end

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
    resetting = true
    for id in pairs(active) do self:Cancel(id) end
    resetting = nil
    if DFUI.HideRollPreview then DFUI.HideRollPreview() end
end

-- 面板禁用或四个位置都被占用时，没有可见计时条的轮次也要按时回收。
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
    if not lifecycle.started then
        lifecycle.started=true
        lifecycle:RegisterEvent("CANCEL_LOOT_ROLL")
        lifecycle:RegisterEvent("CONFIRM_LOOT_ROLL")
        lifecycle:RegisterEvent("PLAYER_LEAVING_WORLD")
        lifecycle:RegisterEvent("PLAYER_ENTERING_WORLD")
    end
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
        DEFAULT_CHAT_FRAME:AddMessage("|cffff6060[DFUI]|r "..DFUI.L("投骰请求出错，未重试").." " .. tostring(err))
    end
    -- CANCEL and CONFIRM may have fired synchronously inside RollOnLoot.
    if ok and mode == 1 and round.submitted and round.frame then playDice(round.frame.needBtn) end
    return ok
end

-- 拾取绑定物品要先在原版确认框点确定，投骰才会发出。玩家取消时客户端不发事件，
-- 所以弹框时就把轮次改回可选，并停止对该轮次自动投骰，避免确认框反复弹出。
-- 点确定后客户端发出投骰并触发 CANCEL_LOOT_ROLL，轮次随即结束，不会重复投骰。
function rolls:NeedConfirm(id)
    local round = active[id]
    if not round then return end
    cancelAuto(id)
    if round.frame then stopDice(round.frame.needBtn) end
    round.autoSeen = true
    round.submitted = nil
    if round.record and not round.frame and fillSlots then fillSlots() end
end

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
    local SLOT_HEIGHT = 100
    local REPLACE_DELAY = 0.5   -- 格子换成新物品后忽略点击的秒数
    local rollFrames,history = {},{}
    local preview,anchor,container
    local bottomBars = {"DFUI_MainBar","MultiBarBottomLeft","MultiBarBottomRight","DFUI_ShapeshiftBar","DFUI_PetBar"}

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
    -- The movable anchor stays the size of the first slot. Only the visible
    -- container grows. Changing its height must not move a saved RIGHT anchor.
    local offsetX,offsetY
    -- The handle, the stack and its children use the same scaled coordinates.
    local function RollOffset(height)
        local x,y = 0,0
        local left,bottom = anchor:GetLeft(),anchor:GetBottom()
        local sw,sh = DFUI:GetScreenSizeFor(anchor)
        if left and bottom and sw and sw>0 and sh and sh>0 then
            -- 286-wide trim extends 15 units beyond the 256-wide container.
            x = math.max(15-left,math.min(0,sw-left-271))
            -- Only the default bottom position follows the bars. Never save
            -- this adjustment to the user's layout.
            if math.abs(bottom*anchor:GetScale()-45)<1 and math.abs(left+128-sw/2)<1 then
                for _,key in ipairs(bottomBars) do
                    local bar = _G[key]
                    if bar and bar:IsVisible() then
                        local scale = bar:GetEffectiveScale()/anchor:GetEffectiveScale()
                        local l,r,t = bar:GetLeft(),bar:GetRight(),bar:GetTop()
                        if l and r and t and l*scale<left+271 and r*scale>left-15 and t*scale<sh/2 then
                            y = math.max(y,t*scale-bottom)
                        end
                    end
                end
            end
            y = math.max(-bottom,math.min(y,sh-bottom-height))
        end
        return x,y
    end

    local function PositionContainer(height)
        local x,y = RollOffset(height)
        -- The anchor already follows dragging. Re-anchor only when the
        -- correction for the screen edges or action bars actually changes.
        if offsetX~=x or offsetY~=y then
            container:ClearAllPoints()
            container:SetPoint("BOTTOM",anchor,"BOTTOM",x,y)
            offsetX,offsetY = x,y
        end
    end

    local function RelayoutRolls()
        local last = preview and preview:IsShown() and 1 or 0
        for i,rf in ipairs(rollFrames) do
            if rf.round then last = i end
        end
        if last == 0 then container:Hide() return end
        -- At 200% on a short screen, tighten the gaps before any button can leave the screen.
        local _,available = DFUI:GetScreenSizeFor(anchor)
        local stride = math.min(SLOT_HEIGHT, available/last)
        if stride ~= (container.stride or SLOT_HEIGHT) then
            container.stride = stride
            for i,row in ipairs(rollFrames) do
                row:ClearAllPoints()
                row:SetPoint("CENTER",container,"BOTTOM",0,(i-.5)*stride)
            end
        end
        local height = last * stride
        container:SetHeight(height)
        PositionContainer(height)
        container:Show()
    end

    releaseFrame = function(round)
        local frame = round.frame
        round.frame = nil
        stopDice(frame.needBtn)
        if GameTooltip.IsOwned and (GameTooltip:IsOwned(frame.iconBtn) or
           GameTooltip:IsOwned(frame.needBtn) or GameTooltip:IsOwned(frame.greedBtn) or
           GameTooltip:IsOwned(frame.passBtn)) then GameTooltip:Hide() end
        frame.round, frame.rollID, frame.rollTime, frame.itemname = nil, nil, nil, nil
        frame.artRetries = nil
        -- 仅同一格、同一个按钮的连续手动选择可能是双击。超时或自动投骰不算。
        frame.lastManual = not resetting and round.manualMode or nil
        frame.releasedAt = GetTime()
        frame:Hide()
        if resetting then RelayoutRolls() else fillSlots() end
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
    local function rememberItem(round,name)
        local data = round.record
        if name and name ~= "" then data.name = name end
        local link = GetLootRollItemLink and GetLootRollItemLink(round.id)
        -- A missing link must not erase history or be passed to item actions.
        if not link or link == "" then return end
        data.link = link
        data.key = itemKey(link)
        return link
    end
    local function counts(frame)
        local data=frame.round and frame.round.record
        local function text(kind)
            if data and data.ambiguous then return "?" end
            local n=data and table.getn(data[kind]) or 0
            return n>0 and n or ""
        end
        for _,btn in ipairs(frame.actions) do
            btn.count:SetText(text(btn.rollType))
            if data and data.ambiguous then btn.count:SetTextColor(unpack(DFUI.Typography.rollCount))
            else btn.count:SetTextColor(1,1,1) end
        end
        local need = frame.needBtn
        need.dice:ClearAllPoints()
        need.dice:SetPoint("CENTER",need,"CENTER",text("NEED")~="" and -3.2 or 0,0)
    end
    local function AddCache(link, player, kind)
        local key=itemKey(link)
        if not key or rollBlacklist[player] then return end
        local name=GetItemInfo(key)
        local matches={}
        for _,round in pairs(active) do
            local data=round.record
            -- Name and icon can arrive before the link. Check unresolved
            -- rounds again before declaring same-name drops ambiguous.
            if data and not data.key then rememberItem(round) end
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
        DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("DFUI  最近投骰（仅记录本次登录收到的选择消息）"))
        for _,data in ipairs(history) do
            local label="#"..data.id.." "..(data.link or data.name or "?")
            if data.ambiguous then label=label.." · "..DFUI.L("同物品多轮投骰，无法区分")
            else
                local function summary(kind,title)
                    if data[kind][1] then label=label.." · "..DFUI.L(title).." "..table.concat(data[kind],"、") end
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
    local function CreateRollButton(parent, rollType, mode, tooltipText)
        local spec = art[rollType]
        local btn = CreateFrame("Button", nil, parent)
        btn:SetWidth(32)
        btn:SetHeight(32)
        btn:SetPoint("TOPLEFT",parent,"TOPLEFT",spec[1],-spec[2])
        local function state(layer,index)
            local t = btn:CreateTexture(nil,layer)
            t:SetAllPoints(btn)
            art.Button(t,spec,index)
            return t
        end
        btn.normal = state("ARTWORK",3)
        btn.light = state("HIGHLIGHT",5)
        btn.pushed = state("ARTWORK",7)
        btn.light:SetBlendMode("ADD")
        btn:SetNormalTexture(btn.normal)
        btn:SetPushedTexture(btn.pushed)
        btn:SetHighlightTexture(btn.light)
        if mode == 1 then
            btn.dice = btn:CreateTexture(nil,"ARTWORK")
            btn.dice:SetTexture(art.dice)
            btn.dice:SetWidth(58*32/74)
            btn.dice:SetHeight(32)
            btn.dice:SetPoint("CENTER",btn,"CENTER",0,0)
            btn.dice:Hide()
        end
        local function ready()
            return parent.lastManual ~= mode or not parent.readyAt or GetTime() >= parent.readyAt
        end
        btn:SetScript("OnMouseDown",function()
            local round = parent.round
            if arg1 == "LeftButton" and rolls:IsOpen(round) then
                -- 按住期间不能让自动贪婪抢先提交；被防连点拦下时也留给玩家重新选择。
                round.autoSeen = true
                cancelAuto(round.id)
            end
        end)
        btn:SetScript("OnClick",function()
            local round = parent.round
            if rolls:IsOpen(round) and ready() then
                round.manualMode = mode
                rolls:Submit(round,mode)
            end
        end)
        DFUI.GuardPanelPress(btn,function() return parent.round,ready() end)
        btn.rollType = rollType

        btn:SetScript("OnEnter", function()
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:SetText(tooltipText or "")
            -- show player list from cache
            local frame = this:GetParent()
            local data=frame.round and frame.round.record
            GameTooltip:AddLine(DFUI.L("/dfrolls 查看最近投骰"),.6,.82,1)
            if data and data.ambiguous then
                GameTooltip:AddLine(DFUI.L("同物品多轮投骰，无法区分选择人数。"),1,.65,.2)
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
        art.Font(btn.count,true,12)
        btn.count:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",spec[9],spec[10])
        btn.count:SetTextColor(1, 1, 1, 1)
        btn.count:SetText("")

        return btn
    end

    ---------------------------------------------------------------------------
    -- CreateRollFrame
    ---------------------------------------------------------------------------
    local PaintRollItem
    local function CreateRollFrame(id)
        local frame = CreateFrame("Frame", id and ("DFUIRollFrame" .. id) or "DFUIRollPreview", anchor)
        frame:SetWidth(277)
        frame:SetHeight(67)
        DFUI.SetWindowLayer(frame, "LootRoll")
        local bg = frame:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(frame)
        art.Background(bg)
        frame.border = frame:CreateTexture(nil,"BORDER")
        frame.border:SetWidth(286)
        frame.border:SetHeight(76)
        frame.border:SetPoint("CENTER",frame,"CENTER",0,0)

        frame.iconBtn = CreateFrame("Button",nil,frame)
        frame.iconBtn:SetWidth(34)
        frame.iconBtn:SetHeight(34)
        frame.iconBtn:SetPoint("TOPLEFT",frame,"TOPLEFT",10,-13)
        frame.icon = frame.iconBtn:CreateTexture(nil,"ARTWORK")
        frame.icon:SetAllPoints(frame.iconBtn)
        frame.iconBorder = frame.iconBtn:CreateTexture(nil,"OVERLAY")
        frame.iconBorder:SetWidth(42)
        frame.iconBorder:SetHeight(42)
        frame.iconBorder:SetPoint("CENTER",frame.iconBtn,"CENTER",0,0)
        frame.quantity = frame.iconBtn:CreateFontString(nil,"OVERLAY")
        art.Font(frame.quantity,true)
        frame.quantity:SetPoint("BOTTOMRIGHT",frame.iconBtn,"BOTTOMRIGHT",-5,2)
        frame.quantity:SetTextColor(1,1,1)
        frame.iconBtn:SetScript("OnEnter", function()
            if not frame.rollID then return end
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:SetLootRollItem(frame.rollID)
        end)
        frame.iconBtn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        frame.iconBtn:SetScript("OnClick", function()
            if not frame.round then return end
            local dress = IsControlKeyDown()
            if not dress and not (IsShiftKeyDown() and ChatFrameEditBox and ChatFrameEditBox:IsVisible()) then return end
            local link = rememberItem(frame.round)
            if not link then return end
            if dress then DressUpItemLink(link) else ChatFrameEditBox:Insert(link) end
        end)

        frame.bindText = frame:CreateFontString(nil, "OVERLAY")
        frame.itemName = frame:CreateFontString(nil, "ARTWORK")

        frame.timer = CreateFrame("StatusBar",nil,frame)
        frame.timer:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",3,2)
        frame.timer:SetWidth(190)
        frame.timer:SetHeight(8)
        frame.timer:SetFrameLevel(frame:GetFrameLevel()-1)
        frame.timer:EnableMouse(false)
        local track = frame.timer:CreateTexture(nil,"BACKGROUND")
        track:SetAllPoints(frame.timer)
        track:SetTexture(0,0,0,1)
        frame.timer:SetStatusBarTexture(art.bar)
        frame.timer:SetStatusBarColor(1,1,0)
        frame.timer:SetMinMaxValues(0,1)

        frame.timer:SetScript("OnUpdate", function()
            if frame.needBtn.diceTime then updateDice(frame.needBtn,arg1) end
            if not frame.round then return end
            local left = rolls:TimeLeft(frame.round)
            if left and left <= 0 then rolls:Cancel(frame.rollID) return end
            if left then
                this:SetValue(math.min(left, frame.rollTime))
                if frame.rollTime>0 then DFUI.Motion.tip(this,left/frame.rollTime,190,8) end
            end
            if frame.artRetries and rolls:IsOpen(frame.round) then
                frame.artElapsed = frame.artElapsed + (arg1 or 0)
                if frame.artElapsed >= .25 then
                    frame.artElapsed = 0
                    frame.artRetries = frame.artRetries - 1
                    if PaintRollItem(frame) or frame.artRetries == 0 then frame.artRetries = nil end
                end
            end
        end)

        -- Same creation order and full hit rectangles as GroupLootFrame.xml.
        frame.needBtn = CreateRollButton(frame,"NEED",1,NEED or "Need")
        frame.passBtn = CreateRollButton(frame,"PASS",0,PASS or "Pass")
        frame.greedBtn = CreateRollButton(frame,"GREED",2,GREED or "Greed")
        frame.actions = {frame.needBtn,frame.passBtn,frame.greedBtn}
        -- The editor sample occupies the same position as the first live roll.
        frame:SetPoint("CENTER",container,"BOTTOM",0,((id or 1)-.5)*SLOT_HEIGHT)

        return frame
    end

    ---------------------------------------------------------------------------
    -- Late item information must never reopen a round or reset its timer.
    ---------------------------------------------------------------------------
    local function DrawRollItem(frame,texture,name,count,quality,bop)
        local color = SafeQualityColor(quality)

        frame.itemname = name
        frame.icon:SetTexture(texture or "Interface\\Icons\\INV_Misc_QuestionMark")
        frame.icon:SetTexCoord(0,1,0,1)
        art.Rim(frame.iconBorder,quality)
        art.Border(frame.border,color.r,color.g,color.b)
        frame.quantity:SetText(count and count>1 and count or "")
        art.ItemText(frame.itemName,frame.bindText,name or UNKNOWN or "?",bop)
        frame.itemName:SetTextColor(color.r,color.g,color.b)

        if GetDB("roll_rarity_timer") then
            frame.timer:SetStatusBarColor(color.r, color.g, color.b, 0.8)
        else
            frame.timer:SetStatusBarColor(0.8, 0.8, 0.8, 0.8)
        end
    end

    PaintRollItem = function(frame)
        local texture, name, count, quality, bop = GetLootRollItemInfo(frame.rollID)
        if texture == "" then texture = nil end
        if name == "" then name = nil end
        DrawRollItem(frame,texture,name,count,quality,bop)
        rememberItem(frame.round,name)
        counts(frame)

        return texture and name and quality ~= nil and bop ~= nil
    end

    ---------------------------------------------------------------------------
    -- Only real START notifications create records. More than four can
    -- already be active on 1.12. Reuse those rounds, including elapsed time,
    -- without resending a roll, inventing drops or touching the other slots.
    local sequence = 0
    local function openFrame(frame,round,left)
        frame.round, round.frame = round, frame
        frame.rollID = round.id
        -- 剩余时间为毫秒。临期物品不设时间锁，始终核对按下与松开是否同一轮。
        local now = GetTime()
        frame.readyAt = nil
        if frame.lastManual and now-frame.releasedAt < REPLACE_DELAY and left and left > 1000 then
            frame.readyAt = now+REPLACE_DELAY
        end
        frame.rollTime = round.duration or math.max(left or 0,1)
        frame.timer:SetMinMaxValues(0,frame.rollTime)
        frame.timer:SetValue(math.min(left or frame.rollTime,frame.rollTime))
        DFUI.Motion.tip(frame.timer,frame.rollTime>0 and (left or frame.rollTime)/frame.rollTime,190,8)
        frame.needBtn:Enable()
        frame.greedBtn:Enable()
        frame.passBtn:Enable()
        if not PaintRollItem(frame) then
            frame.artRetries, frame.artElapsed = 20, 0
        end
        frame:Show()
    end

    fillSlots = function()
        for _,frame in ipairs(rollFrames) do
            if not frame.round then
                local first
                for _,r in pairs(active) do
                    if r.sequence and not r.frame and rolls:IsOpen(r)
                       and (not first or r.sequence < first.sequence) then first = r end
                end
                if not first then break end
                local left = rolls:TimeLeft(first)
                if left and left <= 0 then
                    rolls:Cancel(first.id)
                    return fillSlots()
                end
                openFrame(frame,first,left)
            end
        end
        RelayoutRolls()
    end

    local function OnStartRoll(id, rollTime)
        local round = rolls:Start(id, rollTime)
        if not rolls:IsOpen(round) or round.record then return end
        if preview then preview:Hide() end
        sequence = sequence + 1
        round.sequence = sequence
        round.record = {id=id,NEED={},GREED={},PASS={}}
        table.insert(history,1,round.record)
        if table.getn(history)>10 then table.remove(history) end
        fillSlots()
        if not round.frame and active[id]==round then
            -- Keep the chat attribution and /dfrolls history while all slots are in use.
            local _,name = GetLootRollItemInfo(id)
            rememberItem(round,name)
        end
    end

    ---------------------------------------------------------------------------
    -- Setup
    ---------------------------------------------------------------------------
    anchor = CreateFrame("Frame", "DFUIRollAnchor", UIParent)
    anchor:SetWidth(256)
    anchor:SetHeight(SLOT_HEIGHT)
    anchor:SetPoint("BOTTOM",UIParent,"BOTTOM",0,45)
    anchor:Show() -- The layout editor owns this anchor even when the container is empty.
    DFUI.rollAnchor = anchor

    container = CreateFrame("Frame",nil,anchor)
    function anchor:RollOffset()
        return RollOffset(container:IsShown() and container:GetHeight() or SLOT_HEIGHT)
    end
    container:SetWidth(256)
    container:Hide()
    for i=1,4 do
        rollFrames[i] = CreateRollFrame(i)
        rollFrames[i]:Hide()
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
    -- Use the same artwork as a live roll, without a roll ID, a request or a timer deadline.
    ---------------------------------------------------------------------------
    function DFUI.ShowRollPreview()
        if preview and preview:IsShown() then return end
        for _, rf in ipairs(rollFrames) do
            if rf:IsShown() then return end
        end
        if not preview then
            preview = CreateRollFrame(nil)
            preview.iconBtn:EnableMouse(false)
            for _,button in ipairs(preview.actions) do button:EnableMouse(false) end
            preview:SetScript("OnUpdate",function() PositionContainer(SLOT_HEIGHT) end)
            preview:SetScript("OnHide",function()
                stopDice(preview.needBtn)
                RelayoutRolls()
            end)
        end
        local rf = preview
        local item = DFUI.gui.Samples.lootItems[1]
        DrawRollItem(rf,"Interface\\Icons\\"..item[1],DFUI.L(item[2]),item[5],item[3],true)
        rf.timer:SetMinMaxValues(0,30)
        rf.timer:SetValue(21)
        DFUI.Motion.tip(rf.timer,.7,190,8)
        rf.needBtn.count:SetText("2")
        rf.greedBtn.count:SetText("1")
        rf.passBtn.count:SetText("")
        rf:Show()
        RelayoutRolls()
        playDice(rf.needBtn)
    end

    function DFUI.HideRollPreview()
        if preview then preview:Hide() end
    end

    DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[DFUI]|r "..DFUI.L("LootRoll 模块已加载"))
end
