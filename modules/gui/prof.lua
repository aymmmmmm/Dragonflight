local L=DFUI.L
DFUI:NewDefaults("Gui-prof", {
    enabled = {true},
})

DFUI:NewMod("Gui-prof", 4, function()
    --=================
    -- SETUP
    --=================
    local pairs = pairs

    local Base = DFUI.gui.Base
    if not Base or not Base.scrollChildren or not Base.scrollChildren[3] then
        DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("[DFUI] 无法打开档案页，请在「诊断」中查看加载错误。"))
        return
    end
    local panel = Base.scrollChildren[3]
    local Setup = {
        grid = DFUI.tools.CreateGrid(Base.scrollChildren[3], 33, 25),

        allProf = DFUI_PROFILES,
        curProf = DFUI_CUR_PROFILE,

        default = (function()
            local sanitized = {["Default"] = {}}
            for prof, data in pairs(DFUI.defaults) do
                sanitized["Default"][prof] = {}
                for key, value in pairs(data) do
                    sanitized["Default"][prof][key] = value[1]
                end
            end
            -- 「重置为默认」连内置标准布局一起恢复（CopyProfile 读取时
            -- 会经 CopyFramePos 深拷贝，这里共享引用不会被写坏）
            if DFUI.defaultFramePos then
                sanitized["Default"]["_FramePos"] = DFUI.defaultFramePos
            end
            return sanitized
        end)(),

        TEXT_SIZE = DFUI.Typography.style.rowMain.size,

        ui = {
            leftFrame = nil,
            rightFrame = nil,
            curText = nil,
            texts = {},
            switchBtns = {},
            copyBtns = {},
            delBtns = {},
            newProfileBtn = nil,
            resetBtn = nil,
            editBox = nil,
            editBoxLabel = nil,
            exportBtn = nil,
            importBtn = nil,
            warner = nil,
            warnerFrame = nil,
            shareDialog = nil,
        }
    }

    --=================
    -- 左区：同账号快速切换
    --=================
    function Setup:BuildLeft()
        if not self.ui.leftBuilt then
            -- 大标题
            self.grid:AddElement(2, 1, DFUI.tools.CreateCategoryHeader(nil, DFUI.L("同账号快速切换")))

            -- 容器
            self.ui.leftFrame = CreateFrame("Frame", nil, panel)
            self.ui.leftFrame:SetHeight(1)
            self.ui.leftFrame:SetWidth(300)
            self.grid:AddElement(2, 2, self.ui.leftFrame)

            -- 小标题
            self.grid:AddElement(1, 3, DFUI.tools.CreateCategoryHeader(nil, DFUI.L("档案名"), nil, 100))
            self.grid:AddElement(3, 3, DFUI.tools.CreateCategoryHeader(nil, DFUI.L("操作"), nil, 100))

            -- 金色装饰线
            T.GradientLine(self.ui.leftFrame, "TOP", 35)
            T.GradientLine(self.ui.leftFrame, "TOP", -5)

            self.ui.leftBuilt = true
        end
    end

    local function Equal(a, b)
        if a == b then return true end
        if type(a) ~= "table" or type(b) ~= "table" then return false end
        for key, value in pairs(a) do if not Equal(value, b[key]) then return false end end
        for key in pairs(b) do if a[key] == nil then return false end end
        return true
    end

    local pending, committing
    local function cancelAction()
        if pending then
            pending = nil
            if not Base.workspace then StaticPopup_Hide("DFUI_PROFILE_ACTION") end
        end
    end

    local function offerExpedition()
        cancelAction()
        local name=DFUI.expedition.name
        if DFUI_PROFILES[name] then
            Setup:ShowWarning("同名档案已存在，请从左侧切换。")
            return
        end
        local plan={profile=DFUI_CUR_PROFILE[UnitName("player")]}
        pending=plan
        local function accept()
            if pending~=plan or committing then return end
            pending=nil
            if plan.profile~=DFUI_CUR_PROFILE[UnitName("player")] then return end
            local ok,err=DFUI:CreateExpedition()
            if not ok then Setup:ShowWarning(err) return end
            ReloadUI()
        end
        local prompt=L("新建并切换档案").." · "..name.." · "..L("重载界面").."?\n"..L("包含完整布局、姓名板及统计窗口。自动操作默认关闭。原档案保留。")
        if Base.workspace then Base.workspace:Ask(nil,prompt,accept) return end
        StaticPopupDialogs.DFUI_PROFILE_ACTION={
            text="%s",button1=L("确认并重载"),button2=CANCEL or L("取消"),
            timeout=0,whileDead=1,hideOnEscape=1,OnAccept=accept,OnCancel=function() if pending==plan then pending=nil end end,
        }
        StaticPopup_Show("DFUI_PROFILE_ACTION",prompt)
    end

    -- 和导入、迁移备份分开，保留本角色上一次操作前的完整档案及其迁移状态。
    local function profileAction(action, name)
        if committing then return end
        cancelAction()
        local char = UnitName("player")
        local cur = DFUI_CUR_PROFILE[char] or "Default"
        local target = action == "delete" and name or cur
        local restore = DFUI_CUR_PROFILE.__profileBackup
        local clone = DFUI.Tweaks.Clone
        if action == "restore" and restore then target = restore.name end
        local function snapshot()
            return clone({
                selected=DFUI_CUR_PROFILE[char], live=DFUI:ProfileSnapshot(),
                current=DFUI_PROFILES[cur], target=DFUI_PROFILES[target],
                source=DFUI_PROFILES[name], fallback=DFUI_PROFILES.Default,
                migration=DFUI_TweaksMigration[cur], targetState=DFUI_TweaksMigration[target],
                plate=DFUI_NameplateMigration and DFUI_NameplateMigration[target],
                sourceState=DFUI_TweaksMigration[name], fallbackState=DFUI_TweaksMigration.Default,
                undo=DFUI_CUR_PROFILE.__profileBackup, import=DFUI_CUR_PROFILE.__importBackup,
                layout=DFUI:ProfileLayout(target),
                presets=DFUI_CUR_PROFILE.__presets and DFUI_CUR_PROFILE.__presets[target],
                actions=DFUI_CUR_PROFILE.__localActions,
            })
        end
        local plan = snapshot()
        local function apply()
            if cur ~= (DFUI_CUR_PROFILE[char] or "Default") then return false end
            if action == "restore" then
                if not restore or restore ~= DFUI_CUR_PROFILE.__profileBackup then return false end
                target = restore.name
                if restore.deleted then
                    local count = 0
                    for _ in pairs(DFUI_PROFILES) do count = count + 1 end
                    if DFUI_PROFILES[target] or count >= 10 then
                        Setup:ShowWarning(DFUI_PROFILES[target] and "同名档案已存在，无法恢复。" or "已达到 10 个档案的上限。")
                        return
                    end
                    DFUI_PROFILES[target] = clone(restore.data)
                    if restore.import and not DFUI_CUR_PROFILE.__importBackup then
                        DFUI_CUR_PROFILE.__importBackup = restore.import
                    end
                elseif target ~= cur or not DFUI:CopyProfile(nil, restore.data, true, true) then
                    return false
                end
                DFUI_TweaksMigration[target] = clone(restore.state)
                if DFUI_NameplateMigration then DFUI_NameplateMigration[target]=clone(restore.plate) end
                -- 旧版恢复点没有编辑器附加设置，此时保留现有内容。
                if restore.hasLayout then DFUI:SetProfileLayout(target, restore.layout) end
                if restore.presets then
                    DFUI_CUR_PROFILE.__presets=DFUI_CUR_PROFILE.__presets or {}
                    DFUI_CUR_PROFILE.__presets[target]=clone(restore.presets)
                end
                DFUI_CUR_PROFILE.__profileBackup = nil
            else
                local before = target == cur and DFUI:ProfileSnapshot() or clone(DFUI_PROFILES[target])
                if not before then return false end
                local backup = {name=target, data=before, saved=plan.target, state=clone(DFUI_TweaksMigration[target])}
                backup.plate=plan.plate
                backup.presets=plan.presets
                backup.hasLayout, backup.layout = true, plan.layout
                if action == "delete" then
                    backup.deleted = true
                    local import = DFUI_CUR_PROFILE.__importBackup
                    if import and import.name == target then backup.import = import end
                    if not DFUI:DeleteProfile(target, true) then return false end
                else
                    local source = action == "reset" and Setup.default.Default or DFUI_PROFILES[name]
                    if not source or not DFUI:CopyProfile(nil, source, false, true) then return false end
                    DFUI.Tweaks:ProfileUpdated(target, name)
                    if DFUI.PlateSettings then
                        if action=="reset" then DFUI.PlateSettings:NewProfile(target)
                        else DFUI.PlateSettings:Copied(source) end
                    end
                    if action == "reset" then DFUI:SetProfileLayout(target, nil) end
                    local state = DFUI_TweaksMigration[target]
                    -- 复制执行策略，不把来源档的历史备份误作当前档恢复点。
                    state.backup = backup.state and clone(backup.state.backup)
                    state.backupAt = backup.state and backup.state.backupAt
                    state.previous = backup.state and clone(backup.state.previous)
                    if state.backup then state.before = clone(backup.state.before) end
                end
                DFUI_CUR_PROFILE.__profileBackup = backup
            end
            DFUI.Tweaks.state = DFUI_TweaksMigration[DFUI_CUR_PROFILE[char] or "Default"]
            return DFUI:SaveTempDB() ~= false
        end

        local function confirm()
            if pending ~= plan or committing then return end
            pending = nil
            if not Equal(plan, snapshot()) then
                DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("[DFUI] 档案、布局或恢复点已变化，请重新预览。"))
                return
            end
            -- Save and switch replace tables. Keep the original references until
            -- all writes finish, without moving live frames or cancelling work.
            local runtime, layout = DFUI.tempDB, _G.DFUI_FRAMEPOS
            local oldState = DFUI.Tweaks.state
            local current, saved, fallback = DFUI_PROFILES[cur], DFUI_PROFILES[target], DFUI_PROFILES.Default
            local targetState, fallbackState = DFUI_TweaksMigration[target], DFUI_TweaksMigration.Default
            local import = DFUI_CUR_PROFILE.__importBackup
            committing = true
            local ok, done = pcall(apply)
            committing = nil
            if not ok or not done then
                DFUI.tempDB, _G.DFUI_FRAMEPOS = runtime, layout
                DFUI_PROFILES[cur], DFUI_PROFILES[target], DFUI_PROFILES.Default = current, saved, fallback
                DFUI_TweaksMigration[target], DFUI_TweaksMigration.Default = targetState, fallbackState
                if DFUI_NameplateMigration then DFUI_NameplateMigration[target]=plan.plate end
                DFUI:SetProfileLayout(target, plan.layout)
                if DFUI_CUR_PROFILE.__presets then DFUI_CUR_PROFILE.__presets[target]=plan.presets end
                DFUI_CUR_PROFILE.__localActions=plan.actions
                DFUI.Tweaks.state = oldState
                DFUI_CUR_PROFILE[char] = plan.selected
                DFUI_CUR_PROFILE.__profileBackup, DFUI_CUR_PROFILE.__importBackup = restore, import
                DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("[DFUI] 档案操作未完成，原设置已保留。"))
                return
            end
            if runtime ~= DFUI.tempDB and DFUI.Assist and DFUI.Assist.OnProfileChanged then
                DFUI.Assist:OnProfileChanged()
            end
            ReloadUI()
        end

        local prompt
        if action == "copy" then prompt = string.format(L("用「%s」覆盖「%s」"),name,cur)
        elseif action == "reset" then prompt = string.format(L("将「%s」重置为默认值"),cur)
        elseif action == "delete" then
            prompt = L("删除").." "..name..(name == cur and " "..L("并切回").." Default" or "")
        elseif restore then
            if restore.deleted and DFUI_PROFILES[target] then
                DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("[DFUI] 同名档案已存在，无法恢复。"))
                return
            end
            if not restore.deleted and restore.name ~= cur then
                Setup:ShowWarning(string.format(L("请先切换至「%s」再恢复"),restore.name))
                return
            end
            prompt = L(restore.deleted and "恢复已删除的档案" or "用上次操作前的备份覆盖").." "..restore.name
        else return end
        local hint = action == "restore" and "恢复后会清除此恢复点。" or "本角色仅保留最近一次操作前的恢复点。"
        local data = plan.source
        if action == "reset" then data = Setup.default.Default
        elseif action == "restore" then data = restore.data
        elseif action == "delete" and target == cur then data = plan.live end
        if type(data) ~= "table" then return end
        local changes, frames = 0, 0
        local removing = action == "delete"
        for mod, values in pairs(data) do
            if type(values) ~= "table" then return end
            if mod ~= "_FramePos" then
                for key, v in pairs(values) do
                    if removing or target ~= cur or not plan.live[mod] or not Equal(v, plan.live[mod][key]) then
                        changes = changes + 1
                    end
                end
            end
        end
        local positions = data._FramePos or {}
        if action == "copy" and not next(positions) then positions = DFUI.defaultFramePos or {} end
        for _ in pairs(positions) do frames = frames + 1 end
        local summary = L(removing and "移除" or "变更").." "..changes.." · "..L("布局").." "..frames
        pending = plan
        if Base.workspace then
            Base.workspace:Ask(nil,prompt.."?\n"..summary.."\n"..L("账号共享").." · "..L(hint),confirm)
            return
        end
        StaticPopupDialogs.DFUI_PROFILE_ACTION = {
            text = "%s", button1 = L("确认并重载"), button2 = CANCEL or L("取消"),
            timeout = 0, whileDead = 1, hideOnEscape = 1,
            OnAccept = confirm,
            OnCancel = function() if pending == plan then pending = nil end end,
        }
        StaticPopup_Show("DFUI_PROFILE_ACTION", prompt.."?\n"..summary.."\n"..L("账号共享").." · "
            ..L(target == cur and "影响当前角色。" or "当前档不变。").."\n"..L(hint))
    end

    function Setup:BuildProfileList()
        -- 清理旧列表
        for _, text in pairs(self.ui.texts) do text:Hide() end
        for _, btn in pairs(self.ui.switchBtns) do btn:Hide() end
        for _, btn in pairs(self.ui.copyBtns) do btn:Hide() end
        for _, btn in pairs(self.ui.delBtns) do btn:Hide() end
        self.ui.texts = {}
        self.ui.switchBtns = {}
        self.ui.copyBtns = {}
        self.ui.delBtns = {}

        -- 当前档案
        local char = UnitName("player")
        local curProf = self.curProf[char] or "Default"
        if not self.ui.curText then
            self.ui.curText = DFUI.tools.CreateFont(panel, self.TEXT_SIZE, "", DFUI.Typography.green, "LEFT")
            self.grid:AddElement(1, 5, self.ui.curText)
        end
        self.ui.curText:SetText(DFUI.L("当前").."  |cff66ff66" .. curProf .. "|r")

        -- 排序
        local sortedProfiles = {}
        for name in pairs(self.allProf) do
            if name ~= "Default" then
                table.insert(sortedProfiles, name)
            end
        end
        table.sort(sortedProfiles, function(a, b)
            return string.lower(a) < string.lower(b)
        end)
        table.insert(sortedProfiles, 1, "Default")

        -- 渲染列表
        local line = 7
        for _, name in ipairs(sortedProfiles) do
            -- 档案名
            local text = DFUI.tools.CreateFont(panel, self.TEXT_SIZE, "", nil, "LEFT")
            text:SetText(name)
            self.grid:AddElement(1, line, text)
            table.insert(self.ui.texts, text)

            -- Default 允许切回，但仍然不能删除或作为复制源覆盖当前档。
            local switchBtn = DFUI.tools.CreateButton(panel, "切换", 50, 20, true)
            self.grid:AddElement(2, line, switchBtn)
            switchBtn.profName = name
            if name == curProf then switchBtn:Disable() end
            switchBtn:SetScript("OnClick", function()
            cancelAction()
                if this.profName == "Default" and not DFUI_PROFILES.Default then
                    if not DFUI:CreateProfile("Default") then return end
                end
                if DFUI:SwitchProfile(this.profName) then
                    DFUI:SaveTempDB()
                    ReloadUI()
                end
            end)
            table.insert(self.ui.switchBtns, switchBtn)

            if name ~= "Default" then
                local copyBtn = DFUI.tools.CreateButton(panel, "覆盖当前档", 96, 20, true)
                -- 会改写当前档案
                DFUI.tools.ButtonRole(copyBtn, "danger")
                copyBtn.profName = name
                if name == curProf then copyBtn:Disable() end
                copyBtn:SetScript("OnClick", function()
                    profileAction("copy", this.profName)
                end)
                table.insert(self.ui.copyBtns, copyBtn)

                local delBtn = DFUI.tools.CreateButton(panel, "删除", 50, 20, true, DFUI.Typography.red)
                delBtn.profName = name
                delBtn:SetScript("OnClick", function()
                    profileAction("delete", this.profName)
                end)
                table.insert(self.ui.delBtns, delBtn)

                -- 复制和删除紧跟切换按钮右侧
                copyBtn:SetPoint("LEFT", switchBtn, "RIGHT", 4, 0)
                delBtn:SetPoint("LEFT", copyBtn, "RIGHT", 4, 0)
            end

            line = line + 1
        end

        self.ui._nextLine = line + 1
    end

    function Setup:BuildLeftButtons()
        local btnLine = self.ui._nextLine or 12

        if not self.ui.newProfileBtn then
            self.ui.newProfileBtn = DFUI.tools.CreateButton(panel, "新建档案", 90, 26, true)
            self.grid:AddElement(1, btnLine, self.ui.newProfileBtn)
            self.ui.newProfileBtn:SetScript("OnClick", function()
            cancelAction()
                local count = 0
                for _ in pairs(Setup.allProf) do count = count + 1 end
                if count >= 10 then
                    Setup:ShowWarning("已达到 10 个档案的上限。", DFUI.Typography.red)
                    return
                end
                if not Setup.ui.editBox then
                    Setup.ui.editBox = DFUI.tools.CreateEditBox(panel, 200, 26, nil, nil, 40)
                    Setup.ui.editBox:SetPoint("TOPLEFT", Setup.ui.newProfileBtn, "BOTTOMLEFT", 0, -8)
                    local box=Setup.ui.editBox
                    local counter=T.CreateText(panel,"note","0 / 10","LEFT")
                    Setup.ui.editBoxLabel=counter
                    box:SetScript("OnTextChanged",function()
                        local name=string.gsub(box:GetText() or "", "^%s*(.-)%s*$", "%1")
                        local _,n=string.gsub(name,"[^\128-\191]","")
                        counter:SetText(n.." / 10")
                        counter:SetTextColor(unpack(n>10 and DFUI.Typography.red or DFUI.Typography.hint))
                    end)
                    box:SetScript("OnEnter",function()
                        T.ShowPanelTip(box,"ANCHOR_RIGHT",L("档案名"),L("最多 10 个字符，回车创建，Esc 取消"))
                    end)
                    box:SetScript("OnLeave",T.LeavePanelTip)
                    box:SetScript("OnHide",T.LeavePanelTip)
                    Setup.ui.editBoxLabel:SetPoint("TOPLEFT", Setup.ui.editBox, "BOTTOMLEFT", 0, -4)
                    Setup.ui.editBox:SetScript("OnEscapePressed", function()
                        this:ClearFocus()
                        this:SetText("")
                        this:Hide()
                        Setup.ui.editBoxLabel:Hide()
                    end)
                    Setup.ui.editBox:SetScript("OnEnterPressed", function()
                    cancelAction()
                        local profileName = string.gsub(Setup.ui.editBox:GetText() or "", "^%s*(.-)%s*$", "%1")
                        local created, err = DFUI:CreateProfile(profileName)
                        if not created then
                            Setup:ShowWarning(err)
                            return
                        end
                        if DFUI:SwitchProfile(profileName) then
                            DFUI:SaveTempDB()
                            ReloadUI()
                        end
                        Setup.ui.editBox:Hide()
                        Setup.ui.editBoxLabel:Hide()
                        Setup.ui.editBox:SetText("")
                    end)
                end
                Setup.ui.editBox:Show()
                Setup.ui.editBoxLabel:Show()
                Setup.ui.editBox:SetFocus()
            end)
        end

        if not self.ui.resetBtn then
            self.ui.resetBtn = DFUI.tools.CreateButton(panel, "重置为默认", 90, 26, true, DFUI.Typography.red)
            self.ui.resetBtn:SetPoint("LEFT", self.ui.newProfileBtn, "RIGHT", 10, 0)
            self.ui.resetBtn:SetScript("OnClick", function()
                profileAction("reset")
            end)
        end
    end

    --=================
    -- 右区：配置共享
    --=================
    function Setup:BuildRight()
        if not self.ui.rightBuilt then
            -- 大标题
            self.grid:AddElement(5, 1, DFUI.tools.CreateCategoryHeader(nil, DFUI.L("配置共享")))

            -- 容器
            self.ui.rightFrame = CreateFrame("Frame", nil, panel)
            self.ui.rightFrame:SetHeight(1)
            self.ui.rightFrame:SetWidth(300)
            self.grid:AddElement(5, 2, self.ui.rightFrame)

            -- 金色装饰线
            T.GradientLine(self.ui.rightFrame, "TOP", 35)
            T.GradientLine(self.ui.rightFrame, "TOP", -5)

            self.ui.shareHelp=T.HelpButton(self.ui.rightFrame,L("配置共享"),
                L("导出后复制代码，在其他角色或账号粘贴，选择导入方式并预览。完整姓名板样式按角色保存。仅保留最近一次导入前的备份。"))
            self.ui.shareHelp:SetPoint("CENTER",self.ui.rightFrame,"TOP",80,20)

            -- 导出按钮
            self.ui.exportBtn = DFUI.tools.CreateButton(panel, "导出配置", 100, 30, true)
            self.grid:AddElement(4, 4, self.ui.exportBtn)
            self.ui.exportBtn:SetScript("OnClick", function()
            cancelAction()
                Setup:ShowExportDialog()
            end)

            -- 导入按钮
            self.ui.importBtn = DFUI.tools.CreateButton(panel, "导入配置", 100, 30, true)
            self.ui.importBtn:SetPoint("LEFT", self.ui.exportBtn, "RIGHT", 10, 0)
            self.ui.importBtn:SetScript("OnClick", function()
            cancelAction()
                Setup:ShowImportDialog()
            end)

            self.grid:AddElement(4,6,T.CreateText(panel,"note","确认导入后自动重载界面","LEFT"))

            self.ui.migrate = DFUI.tools.CreateButton(panel, "迁移与恢复", 132, 28, true, DFUI.Typography.gold)
            self.ui.migrate:SetPoint("TOPLEFT",self.ui.exportBtn,"BOTTOMLEFT",0,-72)
            self.ui.migrate:SetScript("OnClick", function()
            cancelAction()
                DFUI.Tweaks:ShowMigration(DFUI.Tweaks:Preview())
            end)
            if DFUI.expedition then
                local expedition=DFUI.tools.CreateButton(panel,DFUI.expedition.name,132,28,true,DFUI.Typography.gold)
                expedition:SetPoint("LEFT",self.ui.migrate,"RIGHT",10,0)
                expedition:SetScript("OnClick",offerExpedition)
                self.ui.expedition=expedition
            end
            if DFUI_CUR_PROFILE.__profileBackup then
                local undo = DFUI.tools.CreateButton(panel, "撤销上次档案操作", 176, 28, true, DFUI.Typography.gold)
                undo:SetPoint("TOPLEFT",self.ui.migrate,"BOTTOMLEFT",0,-8)
                undo:SetScript("OnClick", function() profileAction("restore") end)
            end
            self.ui.rightBuilt = true
        end
    end

    --=================
    -- 工具函数
    --=================
    function Setup:ShowWarning(msg, color)
        color = color or DFUI.Typography.red
        if not self.ui.warner then
            self.ui.warner = DFUI.tools.CreateFontWarner(panel, nil, "", color, true, 3)
            self.ui.warner:SetPoint("BOTTOM", self.ui.leftFrame, "BOTTOM", 0, -60)
        end
        self.ui.warner:SetTextColor(color[1], color[2], color[3])
        self.ui.warner:SetText(DFUI.L(msg))
        self.ui.warner:Show()
        self:RestartWarnerPulse()
    end

    function Setup:RestartWarnerPulse()
        if not self.ui.warnerFrame then
            self.ui.warnerFrame = CreateFrame("Frame")
        end
        self.ui.warnerFrame.elapsed = 0
        self.ui.warnerFrame.totalTime = 3
        self.ui.warnerFrame.direction = -1
        self.ui.warnerFrame.alpha = 1
        self.ui.warnerFrame:SetScript("OnUpdate", function()
            if not Setup.ui.warner:IsVisible() then
                this:SetScript("OnUpdate", nil)
                return
            end
            this.elapsed = this.elapsed + arg1
            this.alpha = this.alpha + this.direction * arg1 * 2
            if this.alpha <= 0.3 then
                this.alpha = 0.3
                this.direction = 1
            elseif this.alpha >= 1 then
                this.alpha = 1
                this.direction = -1
            end
            Setup.ui.warner:SetAlpha(this.alpha)
            if this.totalTime > 0 and this.elapsed >= this.totalTime then
                Setup.ui.warner:Hide()
                this:SetScript("OnUpdate", nil)
            end
        end)
    end

    -- 总开关也能重新激活原来已勾选的动作。按完整候选数据核对，
    -- 包括整档替换重置的设置、恢复备份和自动投骰的品质策略。
    local function automation(before, after)
        local rows, labels = {}, DFUI.Assist and DFUI.Assist.L or {}
        local function active(m)
            return m.enabled ~= false and m.masterOn ~= false
        end
        for mod, settings in pairs(after) do
            local old = before[mod] or {}
            for key, value in pairs(settings) do
                if value == true and (string.find(key,"^auto") or key=="shiftloot" or key=="guildCombatAlert")
                    and (not old[key] or (active(settings) and not active(old))) then
                    local id = mod.."."..key
                    local entry = DFUI.gui.Settings and DFUI.gui.Settings.entries[id]
                    local label = mod=="Assist" and labels[key] or entry and DFUI.gui.Settings:Title(entry) or id
                    if mod=="SuperWoW" and key=="autoloot" then label=L("SuperWoW 自动拾取") end
                    table.insert(rows,label)
                end
            end
        end
        local a, b = before.Assist or {}, after.Assist or {}
        if b.autoRoll then
            local modes = {"rollPass","rollNeed","rollGreed","rollSkip"}
            for _, q in ipairs({"Gray","Green","Blue","Epic"}) do
                local key="roll"..q
                local mode=modes[(tonumber(b[key]) or 3)+1]
                if mode and (a[key]~=b[key] or not a.autoRoll or (active(b) and not active(a))) then
                    table.insert(rows,(labels["rollQ"..q] or key).." → "..(labels[mode] or mode))
                end
            end
        end
        table.sort(rows)
        return rows
    end

    local function PrepareImport(dialog, undo)
        local name = DFUI_CUR_PROFILE[UnitName("player")] or "Default"
        local plan = { name=name, before=DFUI:ProfileSnapshot(), undo=undo, state=DFUI.Tweaks.Clone(DFUI_TweaksMigration[name]) }
        local source, err, info
        if undo then
            local backup = DFUI_CUR_PROFILE.__importBackup
            if type(backup) ~= "table" or backup.name ~= name or type(backup.data) ~= "table" then
                return nil, "当前档案没有导入备份"
            end
            source = backup.data
            info = { repaired=0, skipped=0, fonts=0 }
            plan.restoreState = backup.state
            plan.restorePlate = backup.plate
        else
            plan.text = dialog.editBox:GetText()
            plan.replace, plan.sync, plan.visual = dialog.replace, dialog.sync, dialog.visual
            source, err, info = DFUI:DeserializeProfile(plan.text)
            if not source then return nil, err end
            if not info.verified then
                return nil, string.format(L("仅预览，识别 %d 项。旧版配置代码无法校验，请在原客户端重新导出。"),info.keys)
            end
            -- 旧版快照只交给已有的原生迁移预览，绝不直接修改第三方插件。
            local snap = source["Gui-shag"] and source["Gui-shag"].shaguSnapshot
            if snap and next(snap) then
                local known, have = {}, false
                for _, spec in ipairs(DFUI.Tweaks.sources) do
                    known[spec[1]], known[spec[2]] = true, true
                end
                for key in pairs(snap) do
                    if known[key] and plan.sync then have = true
                    else info.skipped = info.skipped + 1 end
                end
                if have then plan.migration = DFUI.Tweaks:Preview(source) end
            end
            source["Gui-shag"] = nil
            if not next(source) and not plan.migration then
                return nil, "未找到可导入的选项。旧版快照请选“迁移旧选项”再预览。"
            end
        end
        local full = DFUI:ImportCandidate(source, plan.replace or undo)
        plan.actions = automation(plan.before, full)
        if plan.visual then
            if not DFUI.Presets or not DFUI.Presets.VisualProfile then return nil, "无外观可合并，请切换模式" end
            local visual = DFUI.Presets:VisualProfile(source)
            -- 禁用的拾取模块可能保存着自动拾取，外观合并也不能将其重新启用。
            if visual.Loot then
                visual.Loot.enabled = nil
                if not next(visual.Loot) then visual.Loot = nil end
            end
            for mod, settings in pairs(source) do
                for key in pairs(settings) do
                    if not visual[mod] or visual[mod][key] == nil then info.skipped = info.skipped + 1 end
                end
            end
            source = visual
            plan.noVisual = not next(source) and not plan.migration
            plan.data = DFUI:ImportCandidate(source, false)
        else
            plan.data = full
        end
        if not undo and source.Assist and plan.data.Assist then plan.data.Assist.assistMigrated = true end
        if plan.migration then
            -- 旧值的映射保留用户逐项选择，缺省项仍按本次合并或替换规则处理。
            plan.migration.data = plan.data
            plan.migration.plateSource,plan.migration.plateReplace=source,plan.replace
            for _, row in ipairs(plan.migration.rows) do
                if plan.data[row.m] and plan.data[row.m][row.k] ~= nil then
                    row.current = plan.data[row.m][row.k]
                    if row.m=="_FramePos" then row.selectable=false row.chosen=false row.source="保留原位置" end
                end
            end
        end
        plan.source = source
        local changed, reset, frames = 0, 0, 0
        for mod, options in pairs(plan.data) do
            local current = plan.before[mod] or {}
            for key, value in pairs(options) do
                if not Equal(value, current[key]) then
                    if mod == "_FramePos" then frames = frames + 1
                    elseif not source[mod] or source[mod][key] == nil then reset = reset + 1
                    else changed = changed + 1 end
                end
            end
        end
        for key in pairs(plan.before._FramePos) do
            if not plan.data._FramePos[key] then frames = frames + 1 end
        end
        local mode = undo and "恢复上次导入前" or plan.visual and "仅外观" or plan.replace and "整档替换" or "完整合并"
        plan.summary = L(mode).." · "..name.."    "..L("已更改").." "..changed.."    "..L("重置").." "..reset.."    "..L("布局").." "..frames
            .. "\n"..L("跳过").." "..info.skipped.."    "..L("修正").." "..info.repaired.."    "..L("字体回退").." "..info.fonts..(plan.migration and "    "..L("下一步核对迁移") or "")
        if plan.noVisual then plan.summary = L("无外观可合并，请切换模式") end
        plan.overview = plan.summary
        if next(plan.actions) then
            plan.heading = L(plan.visual and "外观模式已跳过" or "将启用或更改自动操作")
            plan.summary = plan.summary.."\n"..plan.heading.." · "..table.concat(plan.actions,", ")
        end
        return plan
    end

    local function CommitImport(plan)
        local runtime, layout = DFUI.tempDB, _G.DFUI_FRAMEPOS
        local saved, previous = DFUI_PROFILES[plan.name], DFUI_CUR_PROFILE.__importBackup
        local oldPlate = DFUI_NameplateMigration and DFUI.Tweaks.Clone(DFUI_NameplateMigration[plan.name])
        local tweaks = DFUI.Tweaks
        local function apply()
            if plan.migration then
                -- 二次预览期间也可能切换档案或修改布局，交给 Commit 在写入前复核。
                local migration = plan.migration
                migration.isCurrent = function()
                    return Equal(plan.before, DFUI:ProfileSnapshot())
                        and Equal(plan.state, DFUI_TweaksMigration[plan.name])
                end
                tweaks:ShowMigration(migration)
                return true
            end
            if plan.undo then
                if not DFUI:CopyProfile(nil, plan.data, true) then return false end
                DFUI_TweaksMigration[plan.name] = tweaks.Clone(plan.restoreState)
                if DFUI_NameplateMigration then DFUI_NameplateMigration[plan.name]=tweaks.Clone(plan.restorePlate) end
                DFUI_CUR_PROFILE.__importBackup = nil
            else
                if plan.replace then
                    local ok = tweaks:Commit({name=plan.name, rows={}, data=plan.data})
                    if not ok then return false end
                else
                    if not DFUI:CopyProfile(nil, plan.data, true) then return false end
                    for mod, data in pairs(plan.source) do
                        if mod ~= "_FramePos" then
                            for key in pairs(data) do tweaks:Edited(mod, key) end
                        end
                    end
                end
                if DFUI.PlateSettings then DFUI.PlateSettings:Copied(plan.source,not plan.replace) end
                DFUI_CUR_PROFILE.__importBackup = { name=plan.name, data=plan.before, state=plan.state, plate=oldPlate }
            end
            tweaks.state = DFUI_TweaksMigration[plan.name]
            if not plan.replace then DFUI:SaveTempDB() end
            ReloadUI()
            return true
        end
        local ok, success = pcall(apply)
        if ok and success then return true end
        DFUI.tempDB, _G.DFUI_FRAMEPOS = runtime, layout
        DFUI_PROFILES[plan.name], DFUI_CUR_PROFILE.__importBackup = saved, previous
        DFUI_TweaksMigration[plan.name], tweaks.state = plan.state, plan.state
        if DFUI_NameplateMigration then DFUI_NameplateMigration[plan.name]=oldPlate end
        if DFUI.Assist and DFUI.Assist.OnProfileChanged then DFUI.Assist:OnProfileChanged() end
        return false
    end

    --=================
    -- 导入/导出弹窗
    --=================
    local function CreateShareDialog()
        if Setup.ui.shareDialog then return end

        local dialog = Base.workspace and Base.workspace:CreateSheet("DFUI_ShareDialog")
            or CreateFrame("Frame", "DFUI_ShareDialog", UIParent)
        dialog:SetWidth(520)
        dialog:SetHeight(390)
        dialog:SetClampedToScreen(true)
        table.insert(UISpecialFrames, dialog:GetName())
        if not Base.workspace then
            dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 50)
            dialog:SetFrameStrata("DIALOG")
            dialog:SetFrameLevel(200)
        end
        dialog:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        dialog:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
        dialog:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
        dialog:EnableMouse(true)
        dialog:SetMovable(true)
        dialog:RegisterForDrag("LeftButton")
        dialog:SetScript("OnDragStart", function() dialog:StartMoving() end)
        dialog:SetScript("OnDragStop", function() dialog:StopMovingOrSizing() end)
        dialog:Hide()

        local title = DFUI.tools.CreatePanelTitle(dialog, "", 18)
        title:SetWidth(dialog:GetWidth() - 80)
        dialog.title = title

        local closeBtn = DFUI.tools.CreateButton(dialog, "X", 24, 24, true)
        closeBtn:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -6, -6)
        local function closeShare()
            if Base.workspace then Base.workspace:ReturnToProfiles() else dialog:Hide() end
        end
        closeBtn:SetScript("OnClick",closeShare)

        local hint = DFUI.tools.CreateText(dialog, "note")
        hint:SetPoint("TOP", title, "BOTTOM", 0, -6)
        dialog.hint = hint

        -- 输入区边框 + 暗底（同时充当点击聚焦捕捉器）
        local inputBG = CreateFrame("Frame", nil, dialog)
        local function resizeInput(bottom)
            inputBG:ClearAllPoints()
            inputBG:SetPoint("TOPLEFT", dialog, "TOPLEFT", 10, -math.max(56, 26 + title:GetHeight()/2 + DFUI.tools.ScaledSize(12)))
            inputBG:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -10, bottom)
        end
        resizeInput(100)
        inputBG:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        inputBG:SetBackdropColor(0, 0, 0, 0.6)
        inputBG:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
        inputBG:EnableMouse(true)
        inputBG:SetScript("OnMouseDown", function() dialog.editBox:SetFocus() end)
        dialog.inputBG = inputBG

        local scrollFrame = CreateFrame("ScrollFrame", "DFUI_ShareScrollFrame", inputBG, "UIPanelScrollFrameTemplate")
        scrollFrame:SetPoint("TOPLEFT", inputBG, "TOPLEFT", 8, -8)
        scrollFrame:SetPoint("BOTTOMRIGHT", inputBG, "BOTTOMRIGHT", -28, 8)
        scrollFrame:SetFrameLevel(inputBG:GetFrameLevel() + 1)
        scrollFrame:EnableMouse(true)
        scrollFrame:SetScript("OnMouseDown", function() dialog.editBox:SetFocus() end)

        local editBox = CreateFrame("EditBox", "DFUI_ShareEditBox", scrollFrame)
        editBox:SetWidth(450)
        editBox:SetHeight(210)
        editBox:SetMultiLine(true)
        editBox:SetAutoFocus(false)
        DFUI.tools.StyleText(editBox, "input")
        editBox:SetTextInsets(4, 4, 4, 4)
        editBox:SetMaxLetters(99999)
        editBox:SetScript("OnEscapePressed",closeShare)
        -- 聚焦时金色高亮边框，作为鼠标输入提示
        editBox:SetScript("OnEditFocusGained", function()
            inputBG:SetBackdropBorderColor(1, 0.82, 0, 1)
        end)
        editBox:SetScript("OnEditFocusLost", function()
            inputBG:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
        end)
        scrollFrame:SetScrollChild(editBox)
        -- A long, selected multiline string can paint outside the scroll
        -- viewport on 1.12. Export is one copyable line. Keep the multiline
        -- import field and its scroll child attached for their entire life.
        local copyBox=CreateFrame("EditBox",nil,inputBG)
        copyBox:SetPoint("TOPLEFT",inputBG,"TOPLEFT",8,-6)
        copyBox:SetPoint("BOTTOMRIGHT",inputBG,"BOTTOMRIGHT",-8,6)
        copyBox:SetMultiLine(false)
        copyBox:SetAutoFocus(false)
        copyBox:SetMaxLetters(0)
        DFUI.tools.StyleText(copyBox,"input")
        copyBox:SetScript("OnEscapePressed",closeShare)
        copyBox:SetScript("OnEditFocusGained",editBox:GetScript("OnEditFocusGained"))
        local clearBorder=editBox:GetScript("OnEditFocusLost")
        copyBox:SetScript("OnEditFocusLost",function()
            clearBorder()
            hint:SetText("")
        end)
        copyBox:SetScript("OnEnter",function()
            T.ShowPanelTip(copyBox,"ANCHOR_RIGHT",L("导出配置"),L("按 Ctrl+A 全选，按 Ctrl+C 复制，再粘贴到其他角色的导入框。"))
        end)
        copyBox:SetScript("OnLeave",T.LeavePanelTip)
        copyBox:SetScript("OnHide",T.LeavePanelTip)
        function dialog:Input(exporting)
            self:SetHeight(exporting and 192 or 390)
            self.editBox=exporting and copyBox or editBox
            if exporting then
                scrollFrame:Hide()
                resizeInput(84)
                copyBox:Show()
            else
                copyBox:Hide()
                resizeInput(100)
                scrollFrame:Show()
                scrollFrame:SetVerticalScroll(0)
            end
        end
        dialog:Input(false)

        local status = DFUI.tools.CreateText(dialog, "note")
        status:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 46)
        status:SetWidth(492)
        dialog.status = status

        local function action(label, x, width)
            local btn = DFUI.tools.CreateButton(dialog, label, width, 26, false)
            btn:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", x, 12)
            return btn
        end
        local mode = action("仅外观", 12, 105)
        mode:SetScript("OnEnter",function()
            T.ShowPanelTip(mode,"ANCHOR_RIGHT",mode.text:GetText(),L("仅外观跳过自动操作。完整合并保留未提供的设置。整档替换会重置未提供的设置。"))
        end)
        mode:SetScript("OnLeave",T.LeavePanelTip)
        mode:SetScript("OnHide",T.LeavePanelTip)
        local sync = action("跳过旧选项", 124, 110)
        local undo = action("恢复备份", 241, 110)
        local submit = action("预览导入", 358, 150)
        DFUI.tools.ButtonRole(undo, "danger")
        dialog.importBtn, dialog.modeBtn, dialog.syncBtn, dialog.undoBtn = submit, mode, sync, undo
        local function fit(text, value, width)
            text:SetText(value)
            local path, size = T.GUIFont(), math.max(11,T.ScaledSize(12))
            for line in string.gfind(value,"[^\n]+") do
                size = DFUI.Typography.Fit(line,width,path,size,"",11)
            end
            text:SetFont(path,size,"")
        end
        local actions = T.CreateText(dialog, "note")
        actions:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 102)
        actions:SetWidth(492)
        actions:Hide()
        dialog.actions = actions
        local function resetPreview()
            dialog.preview, dialog.page = nil, nil
            actions:Hide()
            resizeInput(dialog.editBox==copyBox and 84 or 100)
            status:SetText("")
            submit.text:SetText(DFUI.L("预览导入"))
            undo.text:SetText(DFUI.L("恢复备份"))
            fit(mode.text,L(dialog.visual and "仅外观" or dialog.replace and "整档替换" or "完整合并"),94)
            sync.text:SetText(dialog.sync and DFUI.L("迁移旧选项") or DFUI.L("跳过旧选项"))
        end
        dialog.resetPreview = resetPreview
        dialog.resetSheet=resetPreview
        dialog:SetScript("OnHide", function()
            dialog.editBox:ClearFocus()
            if not Base.workspace or Base.workspace.sheet~=dialog then resetPreview() end
        end)
        editBox:SetScript("OnTextChanged", function()
            scrollFrame:UpdateScrollChildRect()
            if dialog.preview then resetPreview() end
        end)
        mode:SetScript("OnClick", function()
            if dialog.visual then dialog.visual=false
            elseif dialog.replace then dialog.visual,dialog.replace=true,false
            else dialog.replace=true end
            resetPreview()
        end)
        sync:SetScript("OnClick", function() dialog.sync = not dialog.sync resetPreview() end)
        local function confirm(restore)
            local code=editBox:GetText() or ""
            if not restore and string.find(code,"^%s*DFUI2#") and DFUI.Presets then
                closeShare()
                DFUI.Presets:Open("import")
                if DFUI.Presets.step=="import" then DFUI.Presets:ReviewCode(code) end
                return
            end
            local plan, err = PrepareImport(dialog, restore)
            local same = plan and Equal(plan, dialog.preview)
            local page = same and (dialog.page or 0)+1 or 1
            local pages = plan and math.max(1,math.ceil(table.getn(plan.actions)/3)) or 1
            resetPreview()
            if same and page > pages and not plan.noVisual then
                if CommitImport(plan) then
                    if plan.migration then dialog:Hide() end
                    return
                end
                err = "应用失败，已恢复导入前的配置"
            elseif plan then
                if page > pages then page = 1 end
                dialog.preview, dialog.page = plan, page
                status:SetTextColor(unpack(DFUI.Typography.blue))
                fit(status,plan.overview,490)
                if plan.heading then
                    local lines={plan.heading.."  "..page.."/"..pages}
                    for i=page*3-2,page*3 do
                        if plan.actions[i] then table.insert(lines,plan.actions[i]) end
                    end
                    resizeInput(204)
                    actions:SetTextColor(unpack(DFUI.Typography.selected))
                    fit(actions,table.concat(lines,"\n"),490)
                    actions:Show()
                end
                local btn = restore and undo or submit
                local caption = page < pages and "下一页" or restore and "确认恢复" or plan.noVisual and "预览导入"
                    or plan.migration and "核对迁移选项" or "确认导入并重载"
                fit(btn.text,L(caption),btn:GetWidth()-12)
                return
            end
            status:SetTextColor(1, .4, .4)
            status:SetText(DFUI.L(err))
        end
        submit:SetScript("OnClick", function() confirm(false) end)
        undo:SetScript("OnClick", function() confirm(true) end)

        Setup.ui.shareDialog = dialog
    end

    function Setup:ShowExportDialog()
        CreateShareDialog()
        local dialog = self.ui.shareDialog
        local char = UnitName("player")
        local curProf = DFUI_CUR_PROFILE[char] or "Default"

        DFUI:SaveTempDB()

        local exported = DFUI:SerializeProfile(curProf)
        if not exported then
            self:ShowWarning("导出失败：档案不存在", DFUI.Typography.red)
            return
        end

        dialog.resetPreview()
        dialog:Input(true)
        dialog.title:SetText(DFUI.L("导出配置").." · " .. curProf)
        dialog.hint:SetText("")
        T.FitCaption(dialog.hint,490,T.GUIFont(),math.max(11,T.ScaledSize(12)),"")
        dialog.importBtn:Hide()
        dialog.modeBtn:Hide()
        dialog.syncBtn:Hide()
        dialog.undoBtn:Hide()
        dialog.status:SetTextColor(.4, 1, .4)
        dialog.status:SetText(string.len(exported).." "..L("字符"))
        if Base.workspace then Base.workspace:ShowSheet(dialog) else dialog:Show() end
        dialog.editBox:SetText(exported)
        dialog.editBox:SetFocus()
        dialog.editBox:HighlightText()
        dialog.hint:SetText("Ctrl+C")
    end

    function Setup:ShowImportDialog()
        CreateShareDialog()
        local dialog = self.ui.shareDialog

        dialog.title:SetText(DFUI.L("导入配置"))
        dialog.hint:SetText(L("确认导入后自动重载界面"))
        T.FitCaption(dialog.hint,490,T.GUIFont(),math.max(11,T.ScaledSize(12)),"")
        dialog.visual, dialog.replace, dialog.sync = true, false, false
        dialog:Input(false)
        dialog.resetPreview()
        dialog.modeBtn:Show()
        dialog.syncBtn:Show()
        dialog.undoBtn:Show()
        dialog.editBox:SetText("")
        dialog.importBtn:Show()
        dialog.status:SetText("")
        if Base.workspace then Base.workspace:ShowSheet(dialog) else dialog:Show() end
        dialog.editBox:SetFocus()
    end

    --=================
    -- INIT
    --=================
    function Setup:Run()
        Setup.grid:Init()
        self:BuildLeft()
        self:BuildProfileList()
        self:BuildLeftButtons()
        self:BuildRight()
    end

    if Base.workspace then panel:SetWidth(Base.workspace.listWidth) end
    Setup:Run()
    Base.RefreshProfileList=function() Setup:BuildProfileList() end
    panel.profile=Setup.ui
    if Base.workspace then
        local w,p=Base.workspace,Setup.ui
        panel:SetHeight(math.max(704,340+table.getn(p.switchBtns)*32))
        w:Font(p.curText,DFUI.Typography.style.rowMain.size)
        w:Skin(p.exportBtn)
        w:Skin(p.importBtn)
        if p.expedition then w:Skin(p.expedition) end
        for i,copy in ipairs(p.copyBtns) do
            local switch=p.switchBtns[i+1]
            local y=-10-(6+i)*Setup.grid.LINE_SPACING
            switch:ClearAllPoints()
            switch:SetPoint("TOPLEFT",panel,"TOPLEFT",176,y)
            copy:ClearAllPoints()
            copy:SetPoint("TOPLEFT",panel,"TOPLEFT",232,y)
            local del=p.delBtns[i]
            del:ClearAllPoints()
            del:SetPoint("TOPLEFT",panel,"TOPLEFT",334,y)
        end
    end
    local oldHide = panel:GetScript("OnHide")
    panel:SetScript("OnHide", function()
        cancelAction()
        -- Share and migration dialogs are separate UIParent children.
        if Setup.ui.shareDialog then Setup.ui.shareDialog:Hide() end
        if Setup.ui.editBox then Setup.ui.editBox:ClearFocus() end
        local migration = DFUI.Tweaks.dialog
        if migration and migration:IsShown() then migration:Hide() end
        if oldHide then oldHide() end
    end)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function() end)
end)
