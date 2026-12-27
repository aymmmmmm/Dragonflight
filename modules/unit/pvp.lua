DFUI:NewDefaults("PVPIcon", {
    enabled = { true },
    pvpDark = {false, "checkbox", nil, nil, "PVP", 1, "为PvP图标使用深色", nil, nil},
})

local art=DFUI.PlayerArt
-- The bundled Chinese faces lack U+2248. Only the estimate marker uses
-- Roboto Mono, so the user's face still supplies the digits and units.
art.estimateFont=DFUI.env.DFUI_FONT_PATHS.RobotoMono
art.estimateWidth=8

-- 10.1 uses SecondsToTimeAbbrev(floor(ms/1000)), switching units at 1.5 min.
function art.PvPTime(seconds)
    local locale=GetLocale()
    local chinese=locale=="zhCN" or locale=="zhTW"
    local fmt
    if seconds>=90 then
        fmt=(not chinese and MINUTE_ONELETTER_ABBR) or DFUI.L("%d分")
        seconds=math.ceil(seconds/60)
    else
        fmt=(not chinese and SECOND_ONELETTER_ABBR) or DFUI.L("%d秒")
    end
    return string.format(fmt,seconds)
end

DFUI:NewMod("PVPIcon", 1, function()
    local Setup = {
        allianceTexture = DFUI:GetInfoOrCons("tex").."unitframes\\UI-PVP-Alliance",
        hordeTexture = DFUI:GetInfoOrCons("tex").."unitframes\\UI-PVP-Horde"
    }

    -- Events still arrive while the player frame is hidden. Pause only the
    -- per-frame countdown, which uses an absolute deadline when shown again.
    local driver=CreateFrame("Frame",nil,PlayerFrame)
    local timer,marker,deadline,lastText,lastSecond,leaving
    local nativeTimer=type(IsPVPTimerRunning)=="function" and type(GetPVPTimer)=="function"
    if nativeTimer then
        local ok,registered=pcall(driver.RegisterEvent,driver,"PVP_TIMER_UPDATE")
        nativeTimer=ok and registered~=false
    end
    local function remainingTime()
        if IsPVPTimerRunning() then return GetPVPTimer() end
    end

    local function stopTimer()
        if not deadline then return end
        deadline,lastText,lastSecond=nil,nil,nil
        driver:SetScript("OnUpdate",nil)
        if timer then timer:Hide() end
        if marker then marker:Hide() end
    end

    local function refreshTimer()
        local left=deadline-GetTime()
        if left<=0 then stopTimer() return end
        local second=math.floor(left)
        if lastSecond==second then return end
        lastSecond=second
        local value=art.PvPTime(second)
        if value~=lastText then
            timer:SetText(value)
            lastText=value
        end
    end

    local function startTimer(seconds,approximate)
        if not seconds or seconds<=0 then stopTimer() return end
        if not timer then
            local T=DFUI.Typography
            local parent=PlayerFrameTextureFrame or PlayerFrame
            timer=T.Apply(parent:CreateFontString(nil,"OVERLAY"),"groupTitle",nil,nil,T.small)
            local offset=0
            if approximate then
                marker=T.Apply(parent:CreateFontString(nil,"OVERLAY"),"groupTitle",nil,nil,T.dense)
                marker:SetFont(art.estimateFont,T.dense,"")
                marker:SetText("≈")
                marker:SetWidth(art.estimateWidth)
                marker:SetJustifyH("CENTER")
                marker:SetPoint("RIGHT",timer,"LEFT",0,0)
                offset=art.estimateWidth/2
            end
            timer:SetPoint("TOP",PlayerPVPIcon,"BOTTOM",offset,2)
        end
        deadline,lastSecond=GetTime()+seconds,nil
        refreshTimer()
        if not deadline then return end
        timer:Show()
        if marker then marker:Show() end
        -- Match the original frame boundary. refreshTimer already skips
        -- unchanged seconds and only writes a different display string.
        driver:SetScript("OnUpdate",refreshTimer)
    end

    local function playerBadge()
        if UnitIsPVPFreeForAll("player") then return art.FFA end
        if not UnitIsPVP("player") then return end
        local side=UnitFactionGroup("player")
        if side=="Alliance" then return art.Alliance end
        if side=="Horde" then return art.Horde end
    end

    local function updatePlayer()
        local p=playerBadge()
        if p then
            art.Place(PlayerPVPIcon,p)
            PlayerPVPIcon:SetDrawLayer("OVERLAY")
            PlayerPVPIcon:Show()
            if PlayerPVPIconHitArea then
                PlayerPVPIconHitArea:SetWidth(p.w)
                PlayerPVPIconHitArea:SetHeight(p.h)
            end
        else
            PlayerPVPIcon:Hide()
            if PlayerPVPIconHitArea then PlayerPVPIconHitArea:Hide() end
        end
        if leaving or not p or p==art.FFA then
            stopTimer()
        elseif nativeTimer then
            local ok,ms=pcall(remainingTime)
            if ok and type(ms)=="number" and ms>0 then startTimer(ms/1000,false)
            else stopTimer() end
        end
        return p
    end

    -- A /pvp command, combat event or faction update is not an acknowledgement.
    -- 1.12 has no remaining-time query. Never let the estimate drive the flag.
    local function confirmation(msg)
        if nativeTimer or not msg then return end
        if msg==ERR_PVP_TOGGLE_ON or msg==PVP_TOGGLE_ON_VERBOSE then
            stopTimer()
        elseif msg==ERR_PVP_TOGGLE_OFF or msg==PVP_TOGGLE_OFF_VERBOSE then
            local p=updatePlayer()
            if p and p~=art.FFA then startTimer(300,true) end
        end
    end

    hooksecurefunc("PlayerFrame_UpdatePvPStatus",updatePlayer,true)

    function Setup:UpdatePvPIcon(frame, unit)
        local factionGroup = UnitFactionGroup(unit)
        local pvpIcon = _G[frame .. "PVPIcon"]
        if UnitIsPVPFreeForAll(unit) then
            pvpIcon:SetTexture("Interface\\TargetingFrame\\UI-PVP-FFA")
            pvpIcon:Show()
        elseif (factionGroup=="Alliance" or factionGroup=="Horde") and UnitIsPVP(unit) then
            if factionGroup == "Alliance" then
                pvpIcon:SetTexture(self.allianceTexture)
            else
                pvpIcon:SetTexture(self.hordeTexture)
            end
            pvpIcon:Show()
        else
            pvpIcon:Hide()
        end
    end

    -- Native faction checks also run on party changes and player faction updates.
    -- Restore only the artwork after the client finishes its visibility/tooltip work.
    hooksecurefunc("TargetFrame_CheckFaction", function()
        if UnitExists("target") then Setup:UpdatePvPIcon("Target", "target") end
    end, true)

    local callbacks = {}

    callbacks.pvpDark = function(value)
        local frames = {"Player", "Target"}
        for _, frame in ipairs(frames) do
            local pvpIcon = _G[frame .. "PVPIcon"]
            if pvpIcon then
                if value then
                    pvpIcon:SetVertexColor(0.1, 0.1, 0.1)
                else
                    pvpIcon:SetVertexColor(1, 1, 1)
                end
            end
        end
    end

    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:RegisterEvent("PLAYER_LEAVING_WORLD")
    driver:RegisterEvent("PLAYER_TARGET_CHANGED")
    driver:RegisterEvent("UNIT_FACTION")
    driver:RegisterEvent("PLAYER_FLAGS_CHANGED")
    if not nativeTimer then
        driver:RegisterEvent("CHAT_MSG_SYSTEM")
        driver:RegisterEvent("UI_INFO_MESSAGE")
        driver:RegisterEvent("UI_ERROR_MESSAGE")
    end
    driver:SetScript("OnShow",function()
        if deadline then refreshTimer() end
    end)
    driver:SetScript("OnEvent",function()
        if event=="PLAYER_LEAVING_WORLD" then
            leaving=true
            stopTimer()
            return
        end
        if event=="PLAYER_ENTERING_WORLD" then leaving=nil
        elseif leaving then return end
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_TARGET_CHANGED" then
            if event=="PLAYER_ENTERING_WORLD" then updatePlayer() end
            if UnitExists("target") then Setup:UpdatePvPIcon("Target","target") end
        elseif event=="UNIT_FACTION" or event=="PLAYER_FLAGS_CHANGED" then
            -- Both badges can refer to the player. A group or mouseover
            -- notification can also be the only one for the current target.
            if not arg1 or arg1=="player" or UnitIsUnit(arg1,"player") then updatePlayer() end
            if UnitExists("target") and (not arg1 or arg1=="target" or UnitIsUnit(arg1,"target")) then
                Setup:UpdatePvPIcon("Target","target")
            end
        elseif event=="PVP_TIMER_UPDATE" and nativeTimer then updatePlayer()
        else confirmation(arg1) end
    end)

    DFUI:NewCallbacks("PVPIcon", callbacks)
end)
