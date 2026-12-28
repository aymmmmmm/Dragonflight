DFUI:NewDefaults("UpdateNotifier", {
    enabled = {true},
    updateDays = {"7"},
})

DFUI:NewMod("UpdateNotifier", 1, function()
    local Setup = {
        font = DFUI:GetInfoOrCons("font"),
        version = DFUI:GetInfoOrCons("version"),
        updateDays = 7,
        frame = nil,
        txt1 = nil,
        txt2 = nil,
        dd = nil,
        btn = nil,
    }

    local function timestamp(day, month, year)
        local value = time({year = year, month = month, day = day})
        -- time() can silently normalize 31 February to March.
        if value and date("%d/%m/%Y", value) == string.format("%02d/%02d/%04d", day, month, year) then
            return value
        end
    end

    function Setup:ParseDate(dateStr)
        if type(dateStr) ~= "string" then return end
        local _, _, day, month, year = string.find(dateStr, "^(%d%d?)/(%d%d?)/(%d%d%d%d)$")
        if not day then return end
        local ok, value = pcall(timestamp, tonumber(day), tonumber(month), tonumber(year))
        if ok then return value end
    end

    function Setup:CheckVersionUpdate()
        local stored = DFUI_DB_SETUP.lastVersionCheck

        if type(stored) ~= "table" or stored.version ~= self.version or not self:ParseDate(stored.date) then
            DFUI_DB_SETUP.lastVersionCheck = {
                version = self.version,
                date = date("%d/%m/%Y")
            }
        end
    end

    function Setup:IsUpdateOverdue()
        local stored = DFUI_DB_SETUP.lastVersionCheck

        if type(stored) == "table" and stored.date then
            local setting = DFUI:GetTempDB("UpdateNotifier", "updateDays")

            if setting == "never" then
                return false
            end

            local days = tonumber(setting) or self.updateDays

            local storedTime = self:ParseDate(stored.date)
            local todayTime = time()

            if storedTime then
                local daysDiff = math.floor((todayTime - storedTime) / 86400)
                local overdue = daysDiff >= days
                return overdue
            end
        end
        return false
    end

    function Setup:ShowNotification()
        if not self.frame then
            self.frame = DFUI.tools.CreateDFUIFrame(nil, 400, 120, "BOTTOM")
            self.frame:SetPoint("TOP", UIParent, "TOP", 0, 120)
            self.frame:SetFrameStrata("HIGH")
        end
        DFUI.tools.MoveFrame(self.frame, 0, -1, .3, 120)

        local stored = DFUI_DB_SETUP.lastVersionCheck
        local lastDate = "UNKNOWN"
        if stored and stored.date then
            lastDate = tostring(stored.date)
        end

        if not self.txt1 then
            self.txt1 = DFUI.tools.CreateFont(self.frame, 13, string.format(DFUI.L("上次确认日期：%s"),"|CFFFF0000" .. lastDate .. "|r"))
            self.txt1:SetPoint("TOP", self.frame, "TOP", 0, -15)
        end

        if not self.txt2 then
            self.txt2 = DFUI.tools.CreateFont(self.frame, 13, DFUI.L("请自行检查是否有新版本。"))
            self.txt2:SetPoint("TOP", self.txt1, "BOTTOM", 0, -5)
        end

        if not self.dd then
            self.dd = DFUI.tools.CreateDropDown(self.frame, "再次提醒天数:", "UpdateNotifier", "updateDays", {"7", "14", "30", "never"}, true, 20, 60)
            self.dd:SetPoint("CENTER", self.frame, "CENTER", 0, -15)
        end

        if not self.btn then
            self.btn = DFUI.tools.CreateButton(self.frame, "OK", 60, 20)
            self.btn:SetPoint("BOTTOM", self.frame, "BOTTOM", 0, 10)
            self.btn:SetScript("OnClick", function()
                self:CheckVersionUpdate()
                DFUI_DB_SETUP.lastVersionCheck.date = date("%d/%m/%Y")
                DFUI.tools.MoveFrame(self.frame, 0, 1, .3, 120)
            end)
        end
    end

    local f = CreateFrame("Frame")
    local function notify()
        if not Setup:IsUpdateOverdue() then return end
        if UnitAffectingCombat and UnitAffectingCombat("player") then
            f:RegisterEvent("PLAYER_REGEN_ENABLED")
        else
            Setup:ShowNotification()
        end
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        if event == "PLAYER_REGEN_ENABLED" then
            f:UnregisterEvent("PLAYER_REGEN_ENABLED")
            notify()
            return
        end
        Setup:CheckVersionUpdate()
        local start = time()
        f:SetScript("OnUpdate", function()
            if time() - start >= 3 then
                f:SetScript("OnUpdate", nil)
                f:UnregisterEvent("PLAYER_ENTERING_WORLD")
                notify()
            end
        end)
    end)
end)
