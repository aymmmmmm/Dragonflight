----------------------------------------------------------------------
-- DFUI.Assist  --  Quick Mark Module (快速标记)
-- Double-click target frame → radial raid marker wheel
-- Lua 5.0 compatible  |  WoW 1.12 (Turtle WoW)
----------------------------------------------------------------------

local QM_RADIUS       = 62
local QM_ICON_SIZE    = 32
local QM_CENTER_SIZE  = 22
local QM_ANIM_DUR     = 0.30
local QM_DBLCLICK     = 0.35
local QM_FRAME_SIZE   = 190

local QM_NAMES = {
    "星星", "圆圈", "钻石", "三角",
    "月亮", "方块", "十字", "骷髅",
}

local QM_COLORS = {
    { 1.0, 0.82, 0.0  },  -- 1 Star
    { 1.0, 0.50, 0.0  },  -- 2 Circle
    { 0.8, 0.30, 1.0  },  -- 3 Diamond
    { 0.1, 0.90, 0.1  },  -- 4 Triangle
    { 0.7, 0.70, 0.9  },  -- 5 Moon
    { 0.2, 0.40, 1.0  },  -- 6 Square
    { 1.0, 0.20, 0.2  },  -- 7 Cross
    { 1.0, 1.00, 1.0  },  -- 8 Skull
}

----------------------------------------------------------------------
local qmMenu, qmBackdrop, qmCenterBtn
local qmBtns       = {}
local qmLastClick   = 0
local qmAnimTime    = 0
local qmAnimating   = false
local qmHooked      = false
local qmTarget, qmHover

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------

local function QM_Ease(t)
    return 1 - (1 - t) * (1 - t)
end

local function QM_Close()
    qmLastClick = 0
    if qmBackdrop then qmBackdrop:Hide() end
end

local function QM_SetMarker(idx)
    local valid = qmMenu and qmMenu:IsVisible() and DFUI.Assist:IsEnabled("uiQuickMark")
        and UnitExists("target") and qmTarget and qmTarget == UnitName("target")
    QM_Close()
    if not valid then return end
    if SetRaidTargetIcon then
        SetRaidTargetIcon("target", idx)
    elseif SetRaidTarget then
        SetRaidTarget("target", idx)
    end
end

local function QM_CurrentMarker()
    if not UnitExists("target") then return nil end
    if GetRaidTargetIndex then
        return GetRaidTargetIndex("target")
    end
    return nil
end

----------------------------------------------------------------------
-- Build Menu
----------------------------------------------------------------------

local function QM_Refresh()
    local cur = QM_CurrentMarker()
    for i, btn in ipairs(qmBtns) do
        local c = QM_COLORS[i]
        btn.glowTex:SetVertexColor(c[1],c[2],c[3],1)
        btn.glowTex:SetAlpha(btn==qmHover and .6 or (cur==i and .35 or 0))
    end
end

local function QM_Leave()
    if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
    if qmHover==this then
        qmHover=nil
        QM_Refresh()
    end
end

local function QM_CreateMenu()
    if qmMenu then return end

    -- Full-screen click catcher
    qmBackdrop = getglobal("DFUIAssistQMBackdrop") or CreateFrame("Frame", "DFUIAssistQMBackdrop", UIParent)
    qmBackdrop:SetAllPoints(UIParent)
    qmBackdrop:SetFrameStrata("TOOLTIP")
    qmBackdrop:SetFrameLevel(90)
    qmBackdrop:EnableMouse(true)
    qmBackdrop:Hide()
    qmBackdrop:SetScript("OnMouseDown", QM_Close)
    qmBackdrop:SetScript("OnHide", function()
        qmMenu:UnregisterEvent("PLAYER_TARGET_CHANGED")
        qmMenu:UnregisterEvent("RAID_TARGET_UPDATE")
        if qmHover and GameTooltip:IsOwned(qmHover) then GameTooltip:Hide() end
        qmTarget,qmHover,qmAnimating=nil,nil,false
        qmMenu:Hide()
    end)

    -- Radial container
    qmMenu = getglobal("DFUIAssistQuickMarkMenu") or CreateFrame("Frame", "DFUIAssistQuickMarkMenu", qmBackdrop)
    qmMenu:SetWidth(QM_FRAME_SIZE)
    qmMenu:SetHeight(QM_FRAME_SIZE)
    qmMenu:SetFrameStrata("TOOLTIP")
    qmMenu:SetFrameLevel(92)
    qmMenu:EnableMouse(true)
    qmMenu:Hide()

    qmMenu:SetBackdrop({
        bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    local at = SFrames and SFrames.ActiveTheme
    if at and at.panelBg then
        qmMenu:SetBackdropColor(at.panelBg[1], at.panelBg[2], at.panelBg[3], 0.92)
    else
        qmMenu:SetBackdropColor(0.08, 0.04, 0.06, 0.92)
    end
    if at and at.panelBorder then
        qmMenu:SetBackdropBorderColor(at.panelBorder[1], at.panelBorder[2], at.panelBorder[3], 0.85)
    else
        qmMenu:SetBackdropBorderColor(0.55, 0.30, 0.42, 0.85)
    end

    -- Title
    local title = DFUI.Typography.Apply(qmMenu:CreateFontString(nil, "OVERLAY"), "groupTitle")
    title:SetPoint("BOTTOM", qmMenu, "BOTTOM", 0, 6)
    title:SetText(DFUI.L("快速标记"))
    qmMenu.titleText = title

    -- 8 marker buttons arranged in a circle (clockwise from top)
    for i = 1, 8 do
        local btn = CreateFrame("Button", nil, qmMenu)
        btn:SetWidth(QM_ICON_SIZE)
        btn:SetHeight(QM_ICON_SIZE)
        btn:SetFrameLevel(qmMenu:GetFrameLevel() + 3)

        local tex = btn:CreateTexture(nil, "ARTWORK")
        DFUI.SetRaidMark(tex,i)
        tex:SetAllPoints(btn)
        btn.iconTex = tex

        local glow = btn:CreateTexture(nil, "OVERLAY")
        glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        glow:SetBlendMode("ADD")
        glow:SetWidth(QM_ICON_SIZE * 2)
        glow:SetHeight(QM_ICON_SIZE * 2)
        glow:SetPoint("CENTER", btn, "CENTER", 0, 0)
        glow:SetAlpha(0)
        btn.glowTex = glow

        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        DFUI.SetRaidMark(hl,i)
        hl:SetBlendMode("ADD")
        hl:SetAlpha(.4)
        hl:SetAllPoints(btn)

        btn.markerIdx = i
        btn:RegisterForClicks("LeftButtonUp")

        btn:SetScript("OnClick", function()
            QM_SetMarker(this.markerIdx)
        end)

        btn:SetScript("OnEnter", function()
            qmHover=this
            QM_Refresh()
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:AddLine(DFUI.L(QM_NAMES[this.markerIdx]) or DFUI.L("标记"), 1, 0.82, 0)
            GameTooltip:AddLine(DFUI.L("点击设置标记"), 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)

        btn:SetScript("OnLeave", QM_Leave)

        qmBtns[i] = btn
    end

    -- Center: clear marker
    qmCenterBtn = CreateFrame("Button", nil, qmMenu)
    qmCenterBtn:SetWidth(QM_CENTER_SIZE)
    qmCenterBtn:SetHeight(QM_CENTER_SIZE)
    qmCenterBtn:SetPoint("CENTER", qmMenu, "CENTER", 0, 0)
    qmCenterBtn:SetFrameLevel(qmMenu:GetFrameLevel() + 3)

    local clearTex = qmCenterBtn:CreateTexture(nil, "ARTWORK")
    clearTex:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    clearTex:SetAllPoints(qmCenterBtn)
    qmCenterBtn.iconTex = clearTex

    local clearHl = qmCenterBtn:CreateTexture(nil, "HIGHLIGHT")
    clearHl:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    clearHl:SetBlendMode("ADD")
    clearHl:SetAlpha(.45)
    clearHl:SetAllPoints(qmCenterBtn)

    qmCenterBtn:RegisterForClicks("LeftButtonUp")
    qmCenterBtn:SetScript("OnClick", function()
        QM_SetMarker(0)
    end)
    qmCenterBtn:SetScript("OnEnter", function()
        qmHover=this
        QM_Refresh()
        GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
        GameTooltip:AddLine(DFUI.L("清除标记"), 1, 0.4, 0.4)
        GameTooltip:Show()
    end)
    qmCenterBtn:SetScript("OnLeave", QM_Leave)

    -- Spiral-out animation driven by OnUpdate
    -- Icons start at center and spiral outward clockwise from top
    qmMenu:SetScript("OnUpdate", function()
        if not qmAnimating then return end
        qmAnimTime = qmAnimTime + arg1
        local t = qmAnimTime / QM_ANIM_DUR
        if t >= 1 then
            t = 1
            qmAnimating = false
        end

        local e    = QM_Ease(t)
        local rad  = QM_RADIUS * e
        local spin = (1 - e) * 45
        local s    = 0.3 + 0.7 * e
        local a    = e
        local cx   = QM_FRAME_SIZE / 2
        local cy   = -QM_FRAME_SIZE / 2

        for i = 1, 8 do
            local btn = qmBtns[i]
            -- 90° = top, clockwise: subtract angle, spin rotates during anim
            local ang = math.rad(90 - (i - 1) * 45 - spin)
            local bx  = math.cos(ang) * rad
            local by  = math.sin(ang) * rad

            btn:ClearAllPoints()
            btn:SetPoint("CENTER", qmMenu, "TOPLEFT", cx + bx, cy + by)
            btn:SetWidth(QM_ICON_SIZE * s)
            btn:SetHeight(QM_ICON_SIZE * s)
            btn:SetAlpha(a)
        end

        qmCenterBtn:SetAlpha(a)
        qmCenterBtn:SetWidth(QM_CENTER_SIZE * s)
        qmCenterBtn:SetHeight(QM_CENTER_SIZE * s)
    end)

    -- Escape to close
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "DFUIAssistQMBackdrop")
    end

    -- A target switch invalidates the entire gesture, even for two equal names.
    qmMenu:SetScript("OnEvent", function()
        if not qmMenu:IsVisible() then return end
        if event=="PLAYER_TARGET_CHANGED" then QM_Close() else QM_Refresh() end
    end)
end

----------------------------------------------------------------------
-- Show
----------------------------------------------------------------------

local function QM_Show()
    if not UnitExists("target") then return end
    if not DFUI.Assist:IsEnabled("uiQuickMark") then return end

    QM_CreateMenu()

    -- Position at cursor
    local curX, curY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    curX = curX / scale
    curY = curY / scale

    -- Clamp to screen edges
    local half = QM_FRAME_SIZE / 2
    local screenW, screenH = DFUI:GetScreenSizeFor(UIParent)
    if curX - half < 0 then curX = half end
    if curX + half > screenW then curX = screenW - half end
    if curY - half < 0 then curY = half end
    if curY + half > screenH then curY = screenH - half end

    qmMenu:ClearAllPoints()
    qmMenu:SetPoint("CENTER", UIParent, "BOTTOMLEFT", curX, curY)

    qmTarget,qmHover = UnitName("target"),nil
    QM_Refresh()

    -- Reset animation state: all icons at center
    qmAnimTime = 0
    qmAnimating = true
    local hf = QM_FRAME_SIZE / 2
    for i = 1, 8 do
        local btn = qmBtns[i]
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", qmMenu, "TOPLEFT", hf, -hf)
        btn:SetWidth(1)
        btn:SetHeight(1)
        btn:SetAlpha(0)
    end
    qmCenterBtn:SetAlpha(0)
    qmCenterBtn:SetWidth(1)
    qmCenterBtn:SetHeight(1)

    if not qmMenu:IsVisible() then
        qmMenu:RegisterEvent("PLAYER_TARGET_CHANGED")
        qmMenu:RegisterEvent("RAID_TARGET_UPDATE")
    end
    qmBackdrop:Show()
    qmMenu:Show()
end

----------------------------------------------------------------------
-- Hook Target Frame (SFramesTargetFrame or default TargetFrame)
----------------------------------------------------------------------

local function QM_FindTargetFrame()
    if SFrames and SFrames.Target and SFrames.Target.frame then
        return SFrames.Target.frame, "SFramesTargetFrame"
    end
    local sf = getglobal("SFramesTargetFrame")
    if sf then return sf, "SFramesTargetFrame" end
    if TargetFrame then return TargetFrame, "TargetFrame" end
    return nil, nil
end

local function QM_HookFrame(frame, frameName)
    if qmHooked then return end
    if not frame then return end

    local orig = frame:GetScript("OnClick")

    local function click()
        if orig then orig() end

        if not DFUI.Assist:IsEnabled("uiQuickMark") then
            return
        end

        if arg1 == "LeftButton" then
            local now = GetTime()
            local delta = now - qmLastClick
            if delta < QM_DBLCLICK then
                qmLastClick = 0
                QM_Show()
            else
                qmLastClick = now
            end
        end
    end
    frame:SetScript("OnClick", click)
    qmHooked = {frame=frame,original=orig,click=click}
end

----------------------------------------------------------------------
-- Public API
----------------------------------------------------------------------

function DFUI.Assist.ToggleQuickMark()
    local db = DFUI.tempDB and DFUI.tempDB.Assist
    if not db or db.enabled == false then return end
    DFUI.Assist:SetEnabled("uiQuickMark", not db.uiQuickMark)
    if DFUI.Assist:IsEnabled("uiQuickMark") and not qmHooked then
        local frame, name = QM_FindTargetFrame()
        QM_HookFrame(frame, name)
    end
end

function DFUI.Assist.ShowQuickMarkMenu()
    QM_Show()
end

----------------------------------------------------------------------
-- Init (retry until target frame is found)
----------------------------------------------------------------------

local ready, retry
local function refreshQuickMark()
    if not ready then return end
    local active=DFUI.Assist:IsEnabled("uiQuickMark")
    if not active and qmHooked and qmHooked.frame:GetScript("OnClick")==qmHooked.click then
        -- A later addon can wrap this handler. Never replace its script.
        qmHooked.frame:SetScript("OnClick",qmHooked.original)
        qmHooked=false
    end
    if qmHooked or not active then
        if retry then retry:SetScript("OnUpdate",nil) retry:Hide() end
        return
    end
    if not retry then retry=CreateFrame("Frame") end
    local d=retry
    d:Show()
    d.elapsed = 0
    d.attempt = 0
    d:SetScript("OnUpdate", function()
        this.elapsed = this.elapsed + arg1
        if this.elapsed > 1 then
            this.elapsed = 0
            this.attempt = this.attempt + 1
            local frame, name = QM_FindTargetFrame()
            if frame then
                this:SetScript("OnUpdate", nil)
                this:Hide()
                QM_HookFrame(frame, name)
            elseif this.attempt >= 10 then
                this:SetScript("OnUpdate", nil)
                this:Hide()
            end
        end
    end)
end

----------------------------------------------------------------------
-- 与其他辅助功能共用登录入口。
----------------------------------------------------------------------
DFUI.Assist:register({
    key = "uiQuickMark",
    load = function() ready=true refreshQuickMark() end,
    refresh = refreshQuickMark,
    cancel = QM_Close,
    title = DFUI.Assist.L["uiQuickMark"],
    desc = DFUI.Assist.L["uiQuickMarkDesc"],
})
