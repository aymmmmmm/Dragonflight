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

        ui = {texts = {}, switchBtns = {}, copyBtns = {}, delBtns = {}}
    }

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
            Setup:ShowWarning("名称已存在，请使用其他名称。")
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

    -- 档案页跟随设置工作区的内容宽度，不再把整个旧网格等比缩小。
    local W, skin, typeface = DFUI.gui.Workspace, DFUI.gui.SettingsSkin, DFUI.Typography
    local p = Setup.ui
    local actionWidth = 164
    local function place(f, x, y)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
        if f.dfFace then W:Font(f.text, typeface.body, f:GetWidth()-14) end
        f:Show()
    end

    local function alignRight(b, right, y)
        local x = right-b:GetWidth()
        place(b, x, y)
        return x-8
    end

    local function button(title, width, fn, danger)
        local b = T.CreateButton(panel, title, width, 32, true, danger and typeface.red)
        skin.Button(b)
        b:SetScript("OnClick", fn)
        return b
    end

    local function label(role, owner)
        local fs = T.CreateText(owner or panel, role, "", "LEFT")
        fs:SetJustifyH("LEFT")
        return fs
    end

    local function text(fs, value, x, center, width, size, color)
        fs:SetText(value)
        fs:SetTextColor(unpack(color or typeface.white))
        fs:SetWidth(width)
        W:Font(fs, size, width)
        local _, height = fs:GetFont()
        place(fs, x, center - math.floor((height + 3) / 2))
    end

    local function switchProfile()
        cancelAction()
        local name = this.profName
        if name == "Default" and not DFUI_PROFILES.Default and not DFUI:CreateProfile(name) then return end
        if DFUI:SwitchProfile(name) then
            DFUI:SaveTempDB()
            ReloadUI()
        end
    end

    -- 迁移另存、切页和修改字号都会重排。按行复用控件，每次绑定实际档案名。
    local copyWidth, deleteWidth = 204, 92
    local function profileRow(i, name, current, right, y)
        if not p.texts[i] then
            p.texts[i] = label("rowMain")
            p.switchBtns[i] = button("切换", 100, switchProfile)
            if i > 1 then
                p.copyBtns[i-1] = button("覆盖当前档", copyWidth, function() profileAction("copy", this.profName) end, true)
                p.delBtns[i-1] = button("删除", deleteWidth, function() profileAction("delete", this.profName) end, true)
            end
        end
        local switch, copy, del = p.switchBtns[i], p.copyBtns[i-1], p.delBtns[i-1]
        local deleteX = right-deleteWidth
        local copyX = deleteX-8-copyWidth
        local x = copyX-8-switch:GetWidth()
        text(p.texts[i], name, 26, y+20, x-36, typeface.body, current and typeface.green)
        switch.profName = name
        if current then
            switch:Hide()
            text(p.curText, L("当前"), x, y+20, switch:GetWidth(), typeface.body, typeface.green)
        else
            place(switch, x, y+4)
        end
        -- Default 只能切回。当前档不能用自身覆盖，但仍允许确认后删除并切回 Default。
        if copy then
            copy.profName, del.profName = name, name
            if current then copy:Hide() else place(copy, copyX, y+4) end
            place(del, deleteX, y+4)
        end
    end

    local function section(title, rule, value, y, width)
        place(rule, 8, y)
        rule:SetWidth(width-16)
        text(title, value, 10, y+22, width-210, typeface.section)
        return y+44
    end

    function Setup:BuildProfileList(width)
        width = width or panel:GetWidth()
        panel:SetWidth(width)
        local current = DFUI_CUR_PROFILE[UnitName("player")] or "Default"
        local names = {}
        for name in pairs(DFUI_PROFILES) do
            if name ~= "Default" then table.insert(names, name) end
        end
        table.sort(names, function(a, b) return string.lower(a) < string.lower(b) end)
        table.insert(names, 1, "Default")
        local count, right = table.getn(names), width-10
        local top = 10
        if W.v2 then
            local K = DFUI.Presets
            local state, env = K:State(), K:Environment()
            local layout = state.hudLayout or state.selection and state.selection.layout
            local name = layout=="classic" and K.L("经典旧世") or layout=="expedition" and K.L("巨龙时代") or K:Text(layout)
            p.banner:SetWidth(width-24)
            p.banner:SetHeight(80)
            place(p.banner, 17, 0)
            skin.LayoutArt(p.banner, layout, 312, 76)
            text(p.profileName, current, 38, 24, width-342, typeface.section, typeface.gold)
            text(p.layoutName, K.L("当前布局").."   "..name, 38, 52, width-342, typeface.body)
            text(p.environment, string.format(K.L("界面缩放 %.2f   /   设置字号 %.1f"),env.uiScale,env.fonts),
                26, 104, width-382, typeface.dense, typeface.hint)
            local edge = alignRight(p.library, right, 88)
            alignRight(p.compat, edge, 88)
            top = 130
        end
        local y = section(p.account, p.accountRule, L("账号档案").."   "..count.." / 10", top, width)
        alignRight(p.newProfileBtn, right, y-38)
        if p.editBox and p.editBox:IsShown() then
            place(p.editBox, 26, y+4)
            local edge = alignRight(p.cancelBtn, right, y+4)
            alignRight(p.createBtn, edge, y+4)
            text(p.editBoxLabel, p.error or L("最多 10 个字符，回车创建，Esc 取消"),
                26, y+54, right-26, typeface.dense, p.error and typeface.red or typeface.hint)
            y = y+72
        end
        p.curText:Hide()
        for i, name in ipairs(names) do
            profileRow(i, name, name == current, right, y)
            y = y+40
        end
        for i=count+1,table.getn(p.texts) do
            p.texts[i]:Hide()
            p.switchBtns[i]:Hide()
            p.copyBtns[i-1]:Hide()
            p.delBtns[i-1]:Hide()
        end
        if p.expedition then
            if DFUI_PROFILES[DFUI.expedition.name] then
                p.expedition:Hide()
                p.expeditionLabel:Hide()
            else
                text(p.expeditionLabel, L("新建并切换档案"), 26, y+20, right-210, typeface.body)
                alignRight(p.expedition, right, y+4)
                y = y+40
            end
        end

        y = section(p.share, p.shareRule, L("配置共享"), y+12, width)
        local titleWidth = math.ceil(DFUI.MeasureWidth(p.share:GetText(), p.share))
        if titleWidth > 0 then p.share:SetWidth(titleWidth+2) end
        place(p.shareHelp, 16+titleWidth, y-34)
        local edge = alignRight(p.importBtn, right, y+4)
        edge = alignRight(p.exportBtn, edge, y+4)
        text(p.shareHint, L("确认导入后自动重载界面"), 26, y+20, edge-26, typeface.dense, typeface.hint)

        y = section(p.recovery, p.recoveryRule, L("恢复配置"), y+52, width)
        alignRight(p.migrate, right, y-38)
        text(p.resetLabel, L("当前档案").."  ·  "..current, 26, y+20, right-210, typeface.body)
        if W.v2 then alignRight(p.restore, right, y+4) y=y+40 end
        alignRight(p.resetBtn, right, y+4)
        y = y+40
        local backup = DFUI_CUR_PROFILE.__profileBackup
        if type(backup) == "table" and type(backup.name) == "string" then
            -- 长译文优先使用空余宽度，再由工作区统一适配字号。
            local size = math.max(11, T.ScaledSize(typeface.body))
            local caption = DFUI.MeasureWidth(L("撤销上次档案操作"), T.GUIFont(), size, "")
            p.undo:SetWidth(math.max(actionWidth, math.min(240, math.ceil(caption)+16)))
            edge = alignRight(p.undo, right, y+4)
            text(p.undoLabel, L(backup.deleted and "恢复已删除的档案" or "恢复备份").."  ·  "..backup.name,
                26, y+20, edge-26, typeface.body)
            y = y+40
        else
            p.undoLabel:Hide()
            p.undo:Hide()
        end
        panel:SetHeight(y+20)
    end

    local function refreshEditor()
        Setup:BuildProfileList()
        if Base.scrollFrame and panel:IsShown() then
            Base.scrollFrame:UpdateScrollChildRect()
            Base:SyncScrollRange(0)
            if Base.scrollRange > 0 then Base.slider:Show() else Base.slider:Hide() end
        end
    end

    local function closeEditor()
        if not p.editBox or not p.editBox:IsShown() then return end
        p.editBox:ClearFocus()
        p.editBox:SetText("")
        p.editBox:Hide()
        p.editBoxLabel:Hide()
        p.createBtn:Hide()
        p.cancelBtn:Hide()
        p.error = nil
    end

    local function submit()
        cancelAction()
        local name = string.gsub(p.editBox:GetText() or "", "^%s*(.-)%s*$", "%1")
        local created, err = DFUI:CreateProfile(name)
        if not created then
            p.error = L(err)
            refreshEditor()
            p.editBox:SetFocus()
            return
        end
        closeEditor()
        if DFUI:SwitchProfile(name) then
            DFUI:SaveTempDB()
            ReloadUI()
        end
    end

    local function newProfile()
        cancelAction()
        local count = 0
        for _ in pairs(DFUI_PROFILES) do count = count+1 end
        if count >= 10 then
            Setup:ShowWarning("已达到 10 个档案的上限。")
            return
        end
        if not p.editBox then
            local function cancel() closeEditor() refreshEditor() end
            p.editBox = T.CreateEditBox(panel, 260, 32, nil, nil, 40)
            W:Field(p.editBox)
            p.editBox:SetScript("OnEscapePressed", cancel)
            p.editBox:SetScript("OnEnterPressed", submit)
            p.editBoxLabel = label("note")
            p.createBtn = button("新建并切换档案", 200, submit)
            p.cancelBtn = button("取消", 108, cancel)
        end
        p.editBox:Show()
        refreshEditor()
        p.editBox:SetFocus()
    end

    function Setup:BuildControls()
        p.account, p.share, p.recovery = label("groupTitle"), label("groupTitle"), label("groupTitle")
        p.banner = CreateFrame("Frame", nil, panel)
        skin.Inset(p.banner,.08)
        p.banner:Hide()
        p.profileName, p.layoutName, p.environment = label("groupTitle", p.banner), label("body", p.banner), label("note")
        local function preset(title, step)
            local b=button(DFUI.Presets.L(title), actionWidth, function()
                cancelAction()
                DFUI.Presets:Open(step)
            end)
            b:Hide()
            return b
        end
        p.library=preset("我的预设","library")
        p.compat=preset("兼容检查","compat")
        p.restore=preset("恢复配置","restore")
        p.accountRule = skin.Divider(panel, 8, 0)
        p.shareRule = skin.Divider(panel, 8, 0)
        p.recoveryRule = skin.Divider(panel, 8, 0)
        p.curText = label("rowMain")
        p.curText:SetJustifyH("CENTER")
        p.newProfileBtn = button("新建档案", actionWidth, newProfile)
        if DFUI.expedition then
            p.expeditionLabel = label("body")
            p.expedition = button(DFUI.expedition.name, actionWidth, offerExpedition)
        end
        p.shareHelp = T.HelpButton(panel, L("配置共享"),
            L("导出后复制代码，在其他角色或账号粘贴，选择导入方式并预览。完整姓名板样式按角色保存。仅保留最近一次导入前的备份。"))
        p.shareHint = label("note")
        p.exportBtn = button("导出配置", actionWidth, function() cancelAction() Setup:ShowExportDialog() end)
        p.importBtn = button("导入配置", actionWidth, function() cancelAction() Setup:ShowImportDialog() end)
        p.migrate = button("迁移与恢复", actionWidth, function()
            cancelAction()
            DFUI.Tweaks:ShowMigration(DFUI.Tweaks:Preview())
        end)
        p.resetLabel, p.undoLabel = label("body"), label("body")
        p.resetBtn = button("重置为默认", actionWidth, function() profileAction("reset") end, true)
        p.undo = button("撤销上次档案操作", actionWidth, function() profileAction("restore") end)
    end

    function Setup:ShowWarning(msg)
        if Base.workspace then Base.workspace:Feedback(L(msg), "error")
        else DEFAULT_CHAT_FRAME:AddMessage(L(msg)) end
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
        local width=645
        dialog:SetWidth(width)
        dialog:SetHeight(440)
        table.insert(UISpecialFrames, dialog:GetName())
        if not Base.workspace then
            dialog:SetClampedToScreen(true)
            dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 50)
            dialog:SetFrameStrata("DIALOG")
            dialog:SetFrameLevel(200)
            dialog:SetMovable(true)
            dialog:RegisterForDrag("LeftButton")
            dialog:SetScript("OnDragStart", function() dialog:StartMoving() end)
            dialog:SetScript("OnDragStop", function() dialog:StopMovingOrSizing() end)
        end
        skin.Inset(dialog,.11)
        skin.Divider(dialog,16,42)
        dialog:EnableMouse(true)
        dialog:Hide()

        local title = T.CreatePanelTitle(dialog, "", 21)
        title:SetWidth(width-80)
        dialog.title = title
        local closeBtn = T.CreateButton(dialog, "关闭", 24, 24, true)
        skin.WindowButton(closeBtn,"exit")
        closeBtn:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -12, -12)
        dialog.closeBtn=closeBtn
        local function closeShare()
            if Base.workspace then Base.workspace:ReturnToProfiles() else dialog:Hide() end
        end
        closeBtn:SetScript("OnClick",closeShare)

        local hint = DFUI.tools.CreateText(dialog, "note")
        hint:SetPoint("TOP", dialog, "TOP", 0, -52)
        dialog.hint = hint

        -- 输入区边框 + 暗底（同时充当点击聚焦捕捉器）
        local inputBG = CreateFrame("Frame", nil, dialog)
        local function resizeInput(bottom)
            inputBG:ClearAllPoints()
            inputBG:SetPoint("TOPLEFT", dialog, "TOPLEFT", 16, -84)
            inputBG:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -16, bottom)
        end
        resizeInput(114)
        W:Field(inputBG)
        inputBG:EnableMouse(true)
        inputBG:SetScript("OnMouseDown", function() dialog.editBox:SetFocus() end)
        dialog.inputBG = inputBG

        local scrollFrame = CreateFrame("ScrollFrame", "DFUI_ShareScrollFrame", inputBG)
        scrollFrame:SetPoint("TOPLEFT", inputBG, "TOPLEFT", 8, -8)
        scrollFrame:SetPoint("BOTTOMRIGHT", inputBG, "BOTTOMRIGHT", -28, 8)
        scrollFrame:SetFrameLevel(inputBG:GetFrameLevel() + 1)
        scrollFrame:EnableMouse(true)
        scrollFrame:SetScript("OnMouseDown", function() dialog.editBox:SetFocus() end)

        local editBox = CreateFrame("EditBox", "DFUI_ShareEditBox", scrollFrame)
        editBox:SetWidth(width-68)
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
            inputBG:SetBackdropBorderColor(.235,.215,.205,1)
        end)
        scrollFrame:SetScrollChild(editBox)
        dialog.inputBar=skin.TextScroll(inputBG,scrollFrame)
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
        copyBox:SetScript("OnEditFocusLost",editBox:GetScript("OnEditFocusLost"))
        function dialog:Input(exporting)
            self:SetHeight(exporting and 192 or 440)
            self.editBox=exporting and copyBox or editBox
            if exporting then
                scrollFrame:Hide()
                resizeInput(60)
                copyBox:Show()
            else
                copyBox:Hide()
                resizeInput(114)
                scrollFrame:Show()
                scrollFrame:SetVerticalScroll(0)
            end
        end
        dialog:Input(false)

        local status = DFUI.tools.CreateText(dialog, "note")
        status:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 54)
        status:SetWidth(width-36)
        dialog.status = status

        local function action(label, x, w)
            local btn = T.CreateButton(dialog, label, w, 32, true)
            W:Skin(btn)
            btn:SetPoint("BOTTOMLEFT", dialog, "BOTTOMLEFT", x, 12)
            return btn
        end
        local mode = action("仅外观", 16, 132)
        local sync = action("跳过旧选项", 156, 144)
        local undo = action("恢复备份", 308, 132)
        local submit = action("预览导入", 448, 181)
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
        actions:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 114)
        actions:SetWidth(width-36)
        actions:Hide()
        dialog.actions = actions
        local function resetPreview()
            dialog.preview, dialog.page = nil, nil
            actions:Hide()
            resizeInput(dialog.editBox==copyBox and 60 or 114)
            status:SetText("")
            submit.text:SetText(DFUI.L("预览导入"))
            undo.text:SetText(DFUI.L("恢复备份"))
            mode.text:SetText(L(dialog.visual and "仅外观" or dialog.replace and "整档替换" or "完整合并"))
            sync.text:SetText(dialog.sync and DFUI.L("迁移旧选项") or DFUI.L("跳过旧选项"))
            for _,btn in ipairs({mode,sync,undo,submit}) do W:Font(btn.text,13,btn:GetWidth()-12) end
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
                fit(status,plan.overview,width-40)
                if plan.heading then
                    local lines={plan.heading.."  "..page.."/"..pages}
                    for i=page*3-2,page*3 do
                        if plan.actions[i] then table.insert(lines,plan.actions[i]) end
                    end
                    resizeInput(218)
                    actions:SetTextColor(unpack(DFUI.Typography.selected))
                    fit(actions,table.concat(lines,"\n"),width-40)
                    actions:Show()
                end
                local btn = restore and undo or submit
                local caption = page < pages and "下一页" or restore and "确认恢复" or plan.noVisual and "预览导入"
                    or plan.migration and "核对迁移选项" or "确认导入并重载"
                btn.text:SetText(L(caption))
                W:Font(btn.text,13,btn:GetWidth()-12)
                return
            end
            status:SetTextColor(1, .4, .4)
            fit(status,DFUI.L(err),width-40)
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
            self:ShowWarning("导出失败：档案不存在")
            return
        end

        dialog.resetPreview()
        dialog:Input(true)
        dialog.title:SetText(DFUI.L("导出配置").." · " .. curProf)
        dialog.hint:SetText(DFUI.L("按 Ctrl+A 全选，按 Ctrl+C 复制，再粘贴到其他角色的导入框。"))
        W:Font(dialog.hint,12,dialog:GetWidth()-40)
        W:Font(dialog.title,16,dialog:GetWidth()-80)
        dialog.importBtn:Hide()
        dialog.modeBtn:Hide()
        dialog.syncBtn:Hide()
        dialog.undoBtn:Hide()
        dialog.status:ClearAllPoints()
        dialog.status:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 18)
        dialog.status:SetTextColor(.4, 1, .4)
        local _, characters = string.gsub(exported, "[^\128-\191]", "")
        dialog.status:SetText(characters.." "..L("字符"))
        W:Font(dialog.status,12,dialog:GetWidth()-40)
        if Base.workspace then Base.workspace:ShowSheet(dialog) else dialog:Show() end
        dialog.editBox:SetText(exported)
        dialog.editBox:SetFocus()
        dialog.editBox:HighlightText()
    end

    function Setup:ShowImportDialog()
        CreateShareDialog()
        local dialog = self.ui.shareDialog

        dialog.title:SetText(DFUI.L("导入配置"))
        dialog.hint:SetText(L("选择仅外观、完整合并或整档替换。确认后重载。"))
        W:Font(dialog.hint,12,dialog:GetWidth()-40)
        W:Font(dialog.title,16,dialog:GetWidth()-80)
        dialog.visual, dialog.replace, dialog.sync = true, false, false
        dialog:Input(false)
        dialog.resetPreview()
        dialog.modeBtn:Show()
        dialog.syncBtn:Show()
        dialog.undoBtn:Show()
        dialog.editBox:SetText("")
        dialog.importBtn:Show()
        dialog.status:ClearAllPoints()
        dialog.status:SetPoint("BOTTOM", dialog, "BOTTOM", 0, 54)
        dialog.status:SetText("")
        if Base.workspace then Base.workspace:ShowSheet(dialog) else dialog:Show() end
        dialog.editBox:SetFocus()
    end

    --=================
    -- INIT
    --=================
    Setup:BuildControls()
    panel.profile = p
    Base.RefreshProfileList = function(width) Setup:BuildProfileList(width) end
    panel.layoutSettings = Base.RefreshProfileList
    Base.RefreshProfileList(Base.workspace and Base.workspace.listWidth)
    local oldHide = panel:GetScript("OnHide")
    panel:SetScript("OnHide", function()
        cancelAction()
        -- Close any standalone dialogs when leaving the profile page.
        if Setup.ui.shareDialog then Setup.ui.shareDialog:Hide() end
        closeEditor()
        local migration = DFUI.Tweaks.dialog
        if migration and migration:IsShown() then migration:Hide() end
        if oldHide then oldHide() end
    end)
end)
