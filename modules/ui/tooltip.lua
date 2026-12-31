DFUI:NewDefaults("Tooltip", {
    enabled = {true},
    toolTipMouse = {false, "checkbox", nil, nil, "功能调整", 1, "在光标上方显示提示信息", "单位、物品和技能的提示框都会跟随。"},
    toolTipX = {0, "slider", {-400, 200, 1}, nil, "功能调整", 2, "调整提示信息的X偏移", "只移动默认位置的提示框。开启跟随鼠标后，改为相对鼠标的距离。"},
    toolTipY = {0, "slider", {-200, 200, 1}, nil, "功能调整", 3, "调整提示信息的Y偏移", "只移动默认位置的提示框。开启跟随鼠标后，改为相对鼠标的距离。"},
    showTargetTarget = {true, "checkbox", nil, nil, "增强信息", 1, "显示目标的目标", nil, nil},
    showDistance = {true, "checkbox", nil, nil, "增强信息", 2, "显示距离(需要UnitXP)", nil, nil},
})

DFUI:NewMod("Tooltip", 1, function()
    DFUI.libhealth:Start()
    local Setup = {
        xOffset = 0,
        yOffset = 0
    }

    -- callbacks
    local callbacks = {}

    callbacks.toolTipMouse = function(value) Setup.follow=value end

    callbacks.toolTipX = function(value)
        Setup.xOffset = value
    end

    callbacks.toolTipY = function(value)
        Setup.yOffset = value
    end

    -- HUD 只读写独立的定位框。GameTooltip 会被单位、物品和按钮轮流接管，
    -- 不能把它的动态锚点当成布局，也不能对它调用 GetPoint。
    local anchor
    local function legacyOffset()
        return -(CONTAINER_OFFSET_X or 0)-13+Setup.xOffset,(CONTAINER_OFFSET_Y or 0)+Setup.yOffset
    end
    if DFUI.tempDB.Frames.enabled then
        anchor=CreateFrame("Frame","DFUITooltipAnchor",UIParent)
        anchor:SetWidth(176)
        anchor:EnableMouse(false)
        anchor:Hide()
        function anchor:PrepareHUD()
            local db=DFUI.tempDB.Tooltip
            self:SetHeight(62+(db.showDistance and 18 or 0)+(db.unitDetails and 18 or 0)+(db.showTargetTarget and 18 or 0))
            if DFUI:CopyFramePos(DFUI_FRAMEPOS.DFUITooltipAnchor) then return end
            -- 旧光标偏移允许正 X 和负 Y。只把编辑样例收回屏内，不改存档。
            local x,y=legacyOffset()
            self:ClearAllPoints()
            self:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",math.min(0,x),math.max(0,y))
        end
    end

    -- 缩放只在默认提示框本次使用期间有效。其他插件接管过的缩放不回写。
    local originalScale,appliedScale
    local function restoreScale()
        if not originalScale then return end
        if GameTooltip:GetScale()==appliedScale then GameTooltip:SetScale(originalScale) end
        originalScale,appliedScale=nil,nil
    end
    DFUI.Tweaks:Before(GameTooltip,"SetOwner",restoreScale)
    DFUI.Tweaks:After(_G,"GameTooltip_SetDefaultAnchor",function(tooltip)
        if tooltip~=GameTooltip or not tooltip.default then return end
        restoreScale()
        local pos=anchor and DFUI:CopyFramePos(DFUI_FRAMEPOS.DFUITooltipAnchor)
        if pos and pos.point then
            local scale=anchor:GetScale()
            if scale~=1 then
                originalScale=tooltip:GetScale()
                tooltip:SetScale(originalScale*scale)
                appliedScale=tooltip:GetScale()
            end
            if not Setup.follow then
                tooltip:ClearAllPoints()
                tooltip:SetPoint(pos.point,anchor,pos.point,0,0)
            end
        elseif not Setup.follow and (Setup.xOffset~=0 or Setup.yOffset~=0)
            and CONTAINER_OFFSET_X and CONTAINER_OFFSET_Y then
            -- 首次保存前保留原有背包避让和旧版偏移。
            tooltip:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",legacyOffset())
        end
    end)

    -- ═══════════════════════════════════════════════════════════════
    -- 增强信息：目标的目标、距离显示
    -- ═══════════════════════════════════════════════════════════════

    local setup = DFUI.tempDB.Tooltip
    local hasUnitXP = (UnitXP ~= nil)

    -- 职业颜色辅助
    local function GetClassColorHex(unit)
        if not UnitIsPlayer(unit) then return 'ffffff' end
        local _, class = UnitClass(unit)
        local c = DFUI:GetClassColor(class)
        if c then
            return string.format('%02x%02x%02x', c.r * 255, c.g * 255, c.b * 255)
        end
        return 'ffffff'
    end

    local live,watch
    local function healthText(unit)
        local hp,maximum,absolute=DFUI.libhealth:GetUnitHealth(unit)
        if not hp or not maximum or maximum<=0 then return end
        local estimate=UnitHealthMax(unit)==100 and maximum>100
        local value=absolute and ((estimate and "~" or "")..hp.." / "..maximum) or math.ceil(hp*100/maximum).."%"
        return DFUI.L("生命").." "..value
    end
    local function releaseHealth()
        if live and live.bar then
            local r,g,b=live.bar:GetStatusBarColor()
            local own=live.color
            if r==own[1] and g==own[2] and b==own[3] then live.bar:SetStatusBarColor(unpack(live.saved)) end
        end
        live=nil
    end
    local setting, refreshing
    local function refresh()
        -- 让客户端按追加后的行数重排背景和血条，避免 Show 再次触发追加。
        refreshing=true
        GameTooltip:Show()
        refreshing=nil
    end
    local function release()
        watch=nil
        releaseHealth()
    end

    -- A stationary cursor does not trigger SetUnit again when the hovered
    -- unit gains, switches or loses its target. Keep ownership separate from HP.
    local function updateTarget(initial)
        local w=watch
        if not w then return end
        if GameTooltipTextLeft1:GetText()~=w.heading or not UnitExists(w.unit) or UnitName(w.unit)~=w.name
            or (w.line and (w.line:GetText() or "")~=w.text)
            or (not w.line and not initial and GameTooltip:NumLines()~=w.count) then
            watch=nil
            return
        end
        local name=setup.showTargetTarget and UnitExists(w.token) and UnitName(w.token) or nil
        local hex=name and GetClassColorHex(w.token)
        if name==w.target and hex==w.hex then return end
        w.target,w.hex=name,hex
        local text=name and string.format(DFUI.L("目标: %s"),"|cff"..hex..name.."|r") or ""
        if w.line then
            w.line:SetText(text)
        elseif name then
            GameTooltip:AddLine(text,.8,.8,.8)
            local index=GameTooltip:NumLines()
            w.line=index and _G["GameTooltipTextLeft"..index]
            if not w.line or w.line:GetText()~=text then watch=nil return end
        end
        w.text=text
        if not initial and GameTooltip:IsShown() then refresh() end
    end
    local changes=CreateFrame("Frame")
    changes:RegisterEvent("PLAYER_TARGET_CHANGED")
    changes:SetScript("OnEvent",function()
        if watch and not setting and not refreshing then updateTarget() end
    end)
    -- Unit and item tooltips share a frame. Only touch lines we still own.
    HookScript(GameTooltip,"OnHide",function()
        release()
        restoreScale()
    end)
    HookScript(GameTooltip,"OnUpdate",function()
        if Setup.follow then
            local x,y=GetCursorPosition()
            local scale=GameTooltip:GetEffectiveScale()
            GameTooltip:ClearAllPoints()
            GameTooltip:SetPoint("BOTTOMLEFT","UIParent","BOTTOMLEFT",x/scale+Setup.xOffset,y/scale+Setup.yOffset)
        end
        if not watch and not live then return end
        local now=GetTime()
        if watch and now>=watch.next then
            watch.next=now+.1
            updateTarget()
        end
        if not live or now<live.next then return end
        live.next=now+.15
        if not DFUI.Tweaks:On(25) or not UnitExists(live.unit) or UnitName(live.unit)~=live.name
            or GameTooltipTextLeft1:GetText()~=live.heading or live.line:GetText()~=live.text then
            releaseHealth()
            return
        end
        local text=healthText(live.unit) or ""
        if text~=live.text then live.text=text live.line:SetText(text) end
    end)
    callbacks.unitDetails=function(value) if not value then releaseHealth() end end
    local function append(unit)
        release()
        if not unit or not UnitExists(unit) then return end
        local line=GameTooltipTextLeft1
        local name=UnitName(unit)
        if not name or not line or not string.find(line:GetText() or "",name,1,true) then return end
        local info=DFUI.ItemInfo
        if not info.externalTips and info:Enabled() and UnitIsPlayer(unit) and GetInventoryItemLink then
            local snap=info:Scan(unit)
            if snap.average then
                GameTooltip:AddDoubleLine(DFUI.L("平均装等"),snap.average,1,.82,0,1,1,1)
                if snap.score then GameTooltip:AddDoubleLine(DFUI.L("装备评分"),snap.score,1,.82,0,1,1,1) end
            end
        end
        if DFUI.Tweaks:On(25) then
            if UnitIsPlayer(unit) then
                local class=UnitClass(unit)
                local guild,rank,rankId=GetGuildInfo(unit)
                if class then GameTooltip:AddLine("|cff"..GetClassColorHex(unit)..class.."|r") end
                if guild then GameTooltip:AddLine(guild..(rankId==0 and " *" or "").."  "..(rank or ""),.5,1,.7) end
            end
            local text=healthText(unit)
            if text then
                GameTooltip:AddLine(text,.5,1,.6)
                local index=GameTooltip:NumLines()
                local health=index and _G["GameTooltipTextLeft"..index]
                if health and health:GetText()==text then
                    live={unit=unit,name=name,heading=line:GetText(),line=health,text=text,next=0}
                    local bar=GameTooltipStatusBar
                    local color
                    if UnitIsPlayer(unit) then
                        local _,class=UnitClass(unit)
                        color=DFUI:GetClassColor(class)
                    elseif UnitReaction and UnitReactionColor then
                        color=UnitReactionColor[UnitReaction(unit,"player")]
                    end
                    if bar and color and bar.GetStatusBarColor and bar.SetStatusBarColor then
                        live.saved={bar:GetStatusBarColor()}
                        if live.saved[1] then
                            bar:SetStatusBarColor(color.r,color.g,color.b)
                            live.bar,live.color=bar,{bar:GetStatusBarColor()}
                        end
                    end
                end
            end
        end

        -- 显示目标的目标
        if setup.showTargetTarget then
            watch={unit=unit,token=unit.."target",name=name,heading=line:GetText(),next=0}
            updateTarget(true)
        end

        -- 显示距离（需要 UnitXP 扩展）
        -- 1.17 后 UnitXP_SP3 不再支持 'distanceBetween' 命令；用 pcall 静默兜底。
        if hasUnitXP and setup.showDistance and unit ~= 'player' then
            local ok, dist = pcall(UnitXP, 'distanceBetween', 'player', unit)
            if ok and type(dist) == 'number' then
                GameTooltip:AddLine(string.format(DFUI.L("距离: %.1f 码"), dist), 0.6, 0.8, 1.0)
            end
        end
        if watch then watch.count=GameTooltip:NumLines() end
    end
    DFUI.Tweaks:Before(GameTooltip,"SetUnit",function(_,unit) release() setting=unit end)
    DFUI.Tweaks:After(GameTooltip,"SetUnit",function(_,unit)
        setting=nil
        append(unit)
        if GameTooltip:IsShown() then refresh() end
    end)
    HookScript(GameTooltip,"OnShow",function()
        if setting or refreshing then return end
        local before=GameTooltip:NumLines()
        append("mouseover")
        if GameTooltip:NumLines()>before then refresh() end
    end)

    callbacks.showTargetTarget = function(value)
        if watch and not value then updateTarget() watch=nil end
    end
    callbacks.showDistance = function() end

    -- execute callbacks
    DFUI:NewCallbacks("Tooltip", callbacks)
    if anchor then anchor:PrepareHUD() end
end)
