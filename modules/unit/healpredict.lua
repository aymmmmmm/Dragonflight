-- ═══════════════════════════════════════════════════════════════
-- 治疗预读 (Incoming Heal Prediction) 表现层
-- 数据来自 libs/libpredict.lua, 这里只负责节流轮询 + 往血条上刷值
-- ═══════════════════════════════════════════════════════════════

DFUI:NewDefaults("HealPredict", {
    enabled = {true},

    showPlayer = {true, "checkbox", nil, nil, "显示范围", 1, "在玩家框架显示治疗预读", nil, nil},
    showTarget = {true, "checkbox", nil, nil, "显示范围", 2, "在目标框架显示治疗预读", "仅在能获取目标的具体生命值时显示，适用于自己、宠物、小队和团队成员。", nil},
    showParty = {true, "checkbox", nil, nil, "显示范围", 3, "在小队框架显示治疗预读", "团队框体在团队框体的「状态」中单独设置。", nil},
    showFocus = {true, "checkbox", nil, nil, "显示范围", 4, "在焦点框架显示治疗预读", "仅在能获取目标的具体生命值时显示，适用于自己、宠物、小队和团队成员。", nil},

    predictColor = {{0, 1, 0}, "colour", nil, nil, "外观", 5, "预读条颜色", "同时用于团队框体。", nil},
    predictAlpha = {0.6, "slider", {0.2, 1, 0.05}, nil, "外观", 6, "预读条透明度", "同时用于团队框体。", nil},
    predictOverheal = {20, "slider", {0, 25, 1}, nil, "外观", 7, "过量治疗显示上限（%）", "设为 0 时，预读条最多显示到生命值上限。团队框体的生命条从下往上填充时，始终不超出上限。", nil},
})

DFUI:NewMod("HealPredict", 2, function()
    -- 数据层没加载(例如 libpredict.lua 有语法错) → 静默软失败, 不拖垮别的模块
    local lib = DFUI_Libs and DFUI_Libs.libpredict
    if not lib then return end

    local bars = DFUI.predictBars
    local SLOTS = {"player", "target", "party1", "party2", "party3", "party4"}
    local slotEnabled = {}

    local INTERVAL = 0.1
    local acc = 0

    local function CurrentColor()
        local c = DFUI:GetTempDB("HealPredict", "predictColor") or {0, 1, 0}
        local a = DFUI:GetTempDB("HealPredict", "predictAlpha")
        if a == nil then a = 0.6 end
        return c, a
    end

    local function EnsureLayer(bar)
        if not bar then return nil end
        if not bar.predict then
            bar:EnablePrediction()
            -- 惰性创建的条(血条若晚于本模块建立)要立刻补上当前配置,
            -- 否则会一直用工厂默认色, 直到用户手动动一次设置
            local c, a = CurrentColor()
            bar:SetPredictionColor(c[1], c[2], c[3], a)
            bar:SetPredictionOverheal(DFUI:GetTempDB("HealPredict", "predictOverheal") or 20)
        end
        return bar
    end

    local function ApplyOne(bar, unit)
        if not EnsureLayer(bar) then return end

        if not unit or not UnitExists(unit) then
            bar:SetPrediction(0)
            return
        end

        -- ★ 量纲守卫: 预读量是绝对值, 而 1.12 里只有自己/宠物/小队/团队
        -- 的 UnitHealth 才是绝对值, 其余单位返回的是 0-100 百分比。
        -- 不守就会用 amount/100 算出爆炸宽度。
        local trueUnit = DFUI.ResolveToTrueUnit and DFUI.ResolveToTrueUnit(unit)
        if not trueUnit then
            bar:SetPrediction(0)
            return
        end

        if UnitIsDeadOrGhost(trueUnit) or not UnitIsConnected(trueUnit) then
            bar:SetPrediction(0)
            return
        end

        local maxHP = UnitHealthMax(trueUnit)
        if not maxHP or maxHP <= 0 then
            bar:SetPrediction(0)
            return
        end

        bar:SetPrediction(lib:UnitGetIncomingHeals(trueUnit) or 0)
    end

    -- ═══ 轮询器 ═══
    -- 新预读在下一绘制帧合并显示，到期沿用轮询。取消、换人和死亡同步处理。
    local poller = CreateFrame("Frame")
    poller:Hide()
    -- An optional view must not interrupt a Healstop broadcast or prevent
    -- the other bars from clearing before the poller goes back to sleep.
    local function paint(view,fn,...)
        local ok,err=pcall(fn,unpack(arg))
        if not ok then DFUI:ReportError("HealPredict/"..view,err) end
    end
    local function ApplyFocus()
        if not slotEnabled.focus or not bars.focus then return end
        local unit = DFUI.predictFocus
        if type(DFUI.Focus) == "table" and DFUI.Focus.PredictionUnit then unit = DFUI.Focus:PredictionUnit() end
        ApplyOne(bars.focus, unit)
    end
    local function ApplySlot(slot,targets)
        if slot=="focus" then paint(slot,ApplyFocus)
        elseif slot=="Raid" then
            if DFUI.Raid then paint(slot,DFUI.Raid.Predict,DFUI.Raid,lib,EnsureLayer,targets) end
        elseif slotEnabled[slot] and bars[slot] then
            paint(slot,ApplyOne,bars[slot],slot)
        end
    end
    local function Refresh(targets)
        lib:Sweep(targets)

        for i = 1, table.getn(SLOTS) do ApplySlot(SLOTS[i]) end
        ApplySlot("focus")
        ApplySlot("Raid",targets)

        -- 没有任何预读在途了就睡掉。注意上面这一轮已经把所有条 SetPrediction(0),
        -- 不会留残条。
        if not lib:HasAny() then
            DFUI.activeScripts["HealPredictPoller"] = false
            poller:Hide()
        end
    end
    poller:SetScript("OnUpdate", function()
        acc = acc + (arg1 or 0)
        if acc < INTERVAL then return end
        acc = 0
        Refresh()
    end)

    DFUI.activeScripts["HealPredictPoller"] = false

    -- 收到/发出任何预读时唤醒
    lib.OnHealAdded = function()
        acc = INTERVAL
        DFUI.activeScripts["HealPredictPoller"] = true
        poller:Show()
    end

    -- ═══ 配置 ═══

    local function SetSlot(slot, on)
        slotEnabled[slot] = (on and true) or false
        if not on then
            local bar = bars[slot]
            if bar and bar.predict then bar:SetPrediction(0) end
        end
    end

    local function ApplyColor()
        local c, a = CurrentColor()
        if DFUI.Raid then DFUI.Raid:StylePrediction(c,a) end
        for _, bar in pairs(bars) do
            if EnsureLayer(bar) then bar:SetPredictionColor(c[1], c[2], c[3], a) end
        end
    end

    local callbacks = {
        showPlayer = function(value) SetSlot("player", value) end,
        showTarget = function(value) SetSlot("target", value) end,
        showFocus  = function(value) SetSlot("focus", value) end,
        showParty  = function(value)
            for i = 1, 4 do SetSlot("party" .. i, value) end
        end,

        predictColor = function() ApplyColor() end,
        predictAlpha = function() ApplyColor() end,

        predictOverheal = function(value)
            if DFUI.Raid then DFUI.Raid:StylePrediction(CurrentColor()) end
            for _, bar in pairs(bars) do
                if EnsureLayer(bar) then bar:SetPredictionOverheal(value or 20) end
            end
        end,
    }

    DFUI:NewCallbacks("HealPredict", callbacks)
    lib.OnHealRemoved = Refresh
    lib:Start()
    -- 旧格子先清空、再由实际完成绑定的框架重画。若独立监听同一换人事件，
    -- 后执行的血条重置会擦掉新成员的预读，直到下一次轮询才恢复。
    DFUI.RefreshPrediction = function(slot)
        if poller:IsShown() then ApplySlot(slot) end
    end

    -- ═══ 诊断 ═══
    -- 模块跑在 setfenv 环境里, 新建全局必须走 _G, 否则只写进 DFUI.env
    _G.SLASH_DFUIHEALPREDICT1 = "/dfheal"
    _G.SlashCmdList["DFUIHEALPREDICT"] = function()
        local out = DEFAULT_CHAT_FRAME
        out:AddMessage("|cff00ff00[DFUI 治疗预读]|r")

        if lib.sender.enabled then
            out:AddMessage("  广播: |cff00ff00自己发送|r")
        else
            out:AddMessage("  广播: |cffffff00已让给 " .. (lib.activeSender or "其他插件") .. "|r (纯接收模式)")
        end
        out:AddMessage("  轮询: " .. (poller:IsShown() and "|cff00ff00运行中|r" or "休眠"))

        local n = 0
        for slot, bar in pairs(bars) do
            if bar and bar.predict then n = n + 1 end
        end
        out:AddMessage("  已接入血条: " .. n .. " 条")

        local found = false
        for i = 1, table.getn(SLOTS) do
            local slot = SLOTS[i]
            if UnitExists(slot) then
                local tu = DFUI.ResolveToTrueUnit and DFUI.ResolveToTrueUnit(slot)
                local amt = tu and lib:UnitGetIncomingHeals(tu) or 0
                if amt > 0 then
                    out:AddMessage("  " .. slot .. " (" .. (UnitName(slot) or "?") .. "): |cff00ff00+" .. math.floor(amt) .. "|r")
                    found = true
                end
            end
        end
        if not found then out:AddMessage("  当前没有预读在途") end
    end
end)
