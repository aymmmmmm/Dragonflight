DFUI:NewDefaults("Gui-bugs", {
    enabled = {true},
})

DFUI:NewMod("Gui-bugs", 5, function()
    --=================
    -- SETUP
    --=================
    local Base = DFUI.gui.Base
    local panel = Base.scrollChildren[16]
    if not panel then return end

    local SS = DFUI.tools.ScaledSize
    local columns = {
        {key="timeFS", title="时间", x=4, width=106},
        {key="countFS", title="计数", x=114, width=44},
        {key="srcFS", title="来源", x=162, width=104},
        {key="msgFS", title="消息", x=270, width=146},
    }

    local Setup = {
        toolbarFrame = nil,
        listFrame = nil,
        detailFrame = nil,

        rowPool = {},
        ROW_HEIGHT = math.max(20, SS(DFUI.Typography.style.rowMain.size) + 6),
        MAX_ROWS_VISIBLE = 15,
        page = 1,

        countText = nil,
        cbOnlyDFUI = nil,
        cbAutoToast = nil,
        detailEdit = nil,
    }

    local function isDFUISrc(src)
        return src == DFUI:GetInfoOrCons("name") or src == "DFUI"
    end

    function Setup:GetVisibleList()
        local prefs = DFUI.errors.prefs
        if prefs.onlyDFUI then
            return DFUI.errors.GetFiltered(true)
        end
        return DFUI.errors.list
    end

    function Setup:UpdateCount()
        local list = DFUI.errors.list
        local total = table.getn(list)
        local dfui = 0
        for i = 1, total do
            if isDFUISrc(list[i].src) then dfui = dfui + 1 end
        end
        if self.countText then
            self.countText:SetText(DFUI.L("计数").."  |cffffd100" .. total .. "|r    DFUI |cffff5555" .. dfui .. "|r")
        end
    end

    function Setup:FillDetail(entry)
        if not self.detailEdit then return end
        if not entry then
            self.detailEdit:SetText("")
            return
        end
        local stamp = entry.date or "??:??:??"
        if entry.old then stamp = stamp .. "（上次会话遗留）" end
        local body = "[" .. stamp .. "]  ×" .. (entry.n or 1) .. "  来源: " .. (entry.src or "?") .. "\n\n"
            .. (entry.msg or "") .. "\n\n--- 调用堆栈 ---\n" .. (entry.stack or "(空)")
        self.detailEdit:SetText(body)
        self.detailEdit:HighlightText(0, -1)
        self.detailEdit:SetFocus()
    end

    function Setup:CreateRow()
        local row = CreateFrame("Button", nil, self.listInner)
        row:SetHeight(self.ROW_HEIGHT)
        row:SetWidth(self.listInner:GetWidth())

        local hl = row:CreateTexture(nil, "BACKGROUND")
        hl:SetTexture("Interface\\Buttons\\WHITE8X8")
        hl:SetAllPoints(row)
        hl:SetVertexColor(1, 0.82, 0, 0.15)
        hl:Hide()
        row.selected = hl

        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        hover:SetAllPoints(row)
        hover:SetBlendMode("ADD")

        for _, col in ipairs(columns) do
            local fs = T.CreateText(row, col.key == "msgFS" and "rowMain" or "rowSub")
            fs:SetPoint("LEFT", row, "LEFT", col.x, 0)
            fs:SetJustifyH("LEFT")
            row[col.key] = fs
        end

        return row
    end

    function Setup:RefreshList()
        if not self.listInner then return end
        local list = self:GetVisibleList()
        local n = table.getn(list)

        local pages = math.max(1, math.ceil(n / self.MAX_ROWS_VISIBLE))
        self.page = math.min(self.page, pages)
        self.pageLabel:SetText(self.page .. " / " .. pages)
        if self.page > 1 then self.prev:Enable() else self.prev:Disable() end
        if self.page < pages then self.next:Enable() else self.next:Disable() end
        -- 反向显示：最新在最上
        for i = 1, self.MAX_ROWS_VISIBLE do
            local row = self.rowPool[i]
            local entryIdx = n - (self.page - 1) * self.MAX_ROWS_VISIBLE - i + 1
            local entry = list[entryIdx]
            if entry then
                if not row then
                    row = self:CreateRow()
                    row:SetPoint("TOPLEFT", self.listInner, "TOPLEFT", 0, -(i-1) * self.ROW_HEIGHT)
                    row:SetScript("OnClick", function()
                        Setup.selected = this.entry
                        Setup:FillDetail(this.entry)
                        Setup:RefreshList()
                    end)
                    self.rowPool[i] = row
                end
                row.entry = entry
                local values = {timeFS=entry.date or "", countFS="×" .. (entry.n or 1),
                    srcFS=entry.src or "?", msgFS=string.gsub(entry.msg or "", "[\r\n]", " ")}
                for _, col in ipairs(columns) do
                    local fs = row[col.key]
                    fs:SetText(DFUI.TruncateToWidth(values[col.key], col.width, fs))
                end
                local style = DFUI.Typography
                local state = entry.old and "disabled" or nil   -- 上次会话遗留：置灰
                row.timeFS:SetTextColor(style.Color("rowSub", state))
                row.countFS:SetTextColor(style.Color("rowSub", state))
                row.srcFS:SetTextColor(unpack(isDFUISrc(entry.src) and style.red or style.hint))
                if self.selected == entry then
                    row.selected:Show()
                else
                    row.selected:Hide()
                end
                row:Show()
            elseif row then
                row.entry = nil
                row:Hide()
            end
        end

        self:UpdateCount()
    end

    -- Local inspection only. Never append unit names or paths to the saved error log.
    local function buffCheck()
        local unit=UnitExists("target") and "target" or "player"
        local rows={UnitName(unit) or unit}
        local count=0
        for i=1,32 do
            local texture=UnitBuff(unit,i)
            if type(texture)=="string" and texture~="" then
                count=count+1
                table.insert(rows,i.."  "..texture.."\n     "..string.lower(texture))
            end
        end
        table.insert(rows,"增益数量  "..count)
        Setup.selected=nil
        Setup.detailEdit:SetText(table.concat(rows,"\n"))
        Setup.detailEdit:SetFocus()
        Setup.detailEdit:HighlightText(0,-1)
        DFUIBugDetailScroll:SetVerticalScroll(0)
    end

    function Setup:Toolbar()
        if self.toolbar then return end
        self.toolbarFrame = CreateFrame("Frame", nil, panel)
        self.toolbarFrame:SetWidth(820)
        self.toolbarFrame:SetHeight(90)
        self.toolbarFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -10)

        local title = DFUI.tools.CreateCategoryHeader(nil, DFUI.L("错误记录"), nil, 200)
        title:SetParent(self.toolbarFrame)
        title:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 0, 0)

        self.limitHelp=T.HelpButton(self.toolbarFrame,DFUI.L("错误记录"),DFUI.L("保留最近 50 条错误。"))
        self.limitHelp:SetPoint("LEFT",title,"RIGHT",0,0)
        local ROW1_Y = -30
        local btnClear = DFUI.tools.CreateButton(self.toolbarFrame, "清空全部", 90, 22, true, DFUI.Typography.red)
        btnClear:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 0, ROW1_Y)
        btnClear:SetScript("OnEnter",function()
            T.ShowPanelTip(btnClear,"ANCHOR_RIGHT",DFUI.L("清空全部"),DFUI.L("同时删除筛选隐藏的错误记录。"))
        end)
        btnClear:SetScript("OnLeave",T.LeavePanelTip)
        btnClear:SetScript("OnHide",T.LeavePanelTip)
        self.clear=btnClear
        local function clear()
            DFUI.errors.Clear()
            Setup.selected = nil
            Setup.page = 1
            Setup:FillDetail(nil)
            Setup:RefreshList()
        end
        btnClear:SetScript("OnClick", function()
            if Base.workspace then Base.workspace:Ask(nil,"清空全部错误记录？筛选隐藏的记录也会被删除。",clear)
            else
                StaticPopupDialogs.DFUI_CLEAR_ERRORS={text=DFUI.L("清空全部错误记录？筛选隐藏的记录也会被删除。"),
                    button1=DFUI.L("清空全部"),button2=CANCEL,OnAccept=clear,timeout=0,whileDead=1,hideOnEscape=1}
                StaticPopup_Show("DFUI_CLEAR_ERRORS")
            end
        end)

        local btnCopyAll = DFUI.tools.CreateButton(self.toolbarFrame, "选中结果", 90, 22, true)
        self.copy=btnCopyAll
        btnCopyAll:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 100, ROW1_Y)
        btnCopyAll:SetScript("OnClick", function()
            local list = Setup:GetVisibleList()
            local n = table.getn(list)
            local out = {}
            for i = n, 1, -1 do
                local e = list[i]
                table.insert(out, "[" .. (e.date or "") .. (e.old and " 旧" or "") .. "] x" .. (e.n or 1) .. " " .. (e.src or "?") .. "\n" .. (e.msg or "") .. "\n" .. (e.stack or ""))
            end
            if Setup.detailEdit then
                Setup.detailEdit:SetText(table.concat(out, "\n\n========\n\n"))
                Setup.detailEdit:HighlightText(0, -1)
                Setup.detailEdit:SetFocus()
            end
        end)

        self.cbOnlyDFUI = DFUI.tools.CreateIndiCheckbox(self.toolbarFrame, "DFUIBugCbOnlyDFUI", "仅显示 DFUI 错误")
        DFUI.gui.SettingsSkin.AnchorControl(self.cbOnlyDFUI,self.toolbarFrame,"TOPLEFT",210,ROW1_Y)
        -- 直接读档案而非 DFUI.errors.prefs 镜像：本模块（prio 5）在 RunMods 里建面板，
        -- 早于 error.lua 的 ADDON_LOADED handler 跑 syncPrefsFromDB，那时镜像还是初值。
        -- 顺手把镜像同步上，RefreshList 的过滤才不会用错值。
        local initOnlyDFUI = DFUI:GetTempDB("Errors", "bugOnlyDFUI") and true or false
        DFUI.errors.prefs.onlyDFUI = initOnlyDFUI
        self.cbOnlyDFUI:SetChecked(initOnlyDFUI)
        self.cbOnlyDFUI:SetScript("OnClick", function()
            local v = this:GetChecked() and true or false
            -- 真值写档案（随导出串共享），同步内存镜像供 RefreshList / showToast 读
            DFUI.gui.Settings:Write("Errors", "bugOnlyDFUI", v)
            DFUI.errors.prefs.onlyDFUI = v
            Setup.page = 1
            Setup.selected = nil
            Setup:FillDetail(nil)
            Setup:RefreshList()
        end)

        self.cbAutoToast = DFUI.tools.CreateIndiCheckbox(self.toolbarFrame, "DFUIBugCbAutoToast", "有新错误时弹出通知")
        DFUI.gui.SettingsSkin.AnchorControl(self.cbAutoToast,self.toolbarFrame,"TOPLEFT",410,ROW1_Y)
        local initAutoToast = DFUI:GetTempDB("Errors", "bugAutoToast") and true or false
        DFUI.errors.prefs.autoToast = initAutoToast
        self.cbAutoToast:SetChecked(initAutoToast)
        local index=DFUI.gui.Settings
        index:Add("Errors","bugOnlyDFUI",16,"错误记录","仅显示 DFUI 错误")
        index:Bind("Errors","bugOnlyDFUI",self.cbOnlyDFUI,10)
        index:Add("Errors","bugAutoToast",16,"错误通知","有新错误时弹出通知","静默 DFUI 错误提示时不弹出")
        index:Bind("Errors","bugAutoToast",self.cbAutoToast,10)
        index.entries["Errors.bugAutoToast"].sync=function(v) DFUI.errors.prefs.autoToast=v end
        index.entries["Errors.bugOnlyDFUI"].sync=function(v)
            DFUI.errors.prefs.onlyDFUI=v
            Setup.page,Setup.selected=1,nil
            Setup:FillDetail(nil)
            Setup:RefreshList()
        end
        self.cbAutoToast:SetScript("OnClick", function()
            local v = this:GetChecked() and true or false
            DFUI.gui.Settings:Write("Errors", "bugAutoToast", v)
            DFUI.errors.prefs.autoToast = v
        end)

        self.countText = T.CreateText(self.toolbarFrame, "note", "", "LEFT")
        self.countText:SetPoint("TOPRIGHT", self.toolbarFrame, "TOPRIGHT", -10, -5)

        -- ============ 第二行：诊断 ============
        local ROW2_Y = -58
        local diagLabel = T.CreateText(self.toolbarFrame, "note", "诊断:", "LEFT")
        diagLabel:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 0, ROW2_Y - 4)

        local btnTestReal = DFUI.tools.CreateButton(self.toolbarFrame, "测试捕获", 90, 22, true)
        btnTestReal:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 40, ROW2_Y)
        btnTestReal:SetScript("OnClick", function()
            local stamp = GetTime()
            local h = geterrorhandler and geterrorhandler()
            local isOurs = (h and h == DFUI.errors._handler)
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI 诊断:|r " .. (isOurs and "|cff00ff00当前由 DFUI 捕获错误。|r" or "|cffffcc00当前未使用 DFUI 的错误处理程序。|r"))
            if h then h("DFUI 错误捕获测试 " .. stamp) end
        end)

        local btnTestDirect = DFUI.tools.CreateButton(self.toolbarFrame, "写入样例", 90, 22, true)
        btnTestDirect:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 140, ROW2_Y)
        btnTestDirect:SetScript("OnClick", function()
            if DFUI.errors.TestRecord then
                DFUI.errors.TestRecord("DFUI-Test", "DFUI 测试记录 " .. GetTime())
            end
        end)

        local btnReclaim = DFUI.tools.CreateButton(self.toolbarFrame, "恢复错误捕获", 100, 22, true)
        btnReclaim:SetPoint("TOPLEFT", self.toolbarFrame, "TOPLEFT", 240, ROW2_Y)
        btnReclaim:SetScript("OnClick", function()
            if DFUI.errors.Reclaim then
                DFUI.errors.Reclaim()
                DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI:|r 已恢复 DFUI 错误捕获。")
            end
        end)

        -- 最后一项可使用右侧空位，给长译名留出最小可读字号的宽度。
        local buffWidth=math.ceil(DFUI.MeasureWidth(DFUI.L("增益检查"),T.GUIFont(),10,""))+12
        local buffs=DFUI.tools.CreateButton(self.toolbarFrame,"增益检查",math.min(280,math.max(116,buffWidth)),22,true)
        buffs:SetPoint("TOPLEFT",self.toolbarFrame,"TOPLEFT",356,ROW2_Y)
        buffs:SetScript("OnClick",buffCheck)
        T.GradientLine(self.toolbarFrame, "BOTTOM", -5)

        self.toolbar = true
    end

    function Setup:ListPanel()
        if self.listBuilt then return end
        local container = CreateFrame("Frame", nil, panel)
        container:SetWidth(420)
        container:SetHeight(self.ROW_HEIGHT * self.MAX_ROWS_VISIBLE + 62)
        container:SetPoint("TOPLEFT", self.toolbarFrame, "BOTTOMLEFT", 0, -10)

        local header = DFUI.tools.CreateCategoryHeader(nil, DFUI.L("错误列表"), nil, 180)
        header:SetParent(container)
        header:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)

        local function turn(delta)
            Setup.page = math.max(1, Setup.page + delta)
            Setup.selected = nil
            Setup:FillDetail(nil)
            Setup:RefreshList()
        end
        container:EnableMouseWheel(true)
        container:SetScript("OnMouseWheel",function()
            if arg1>0 and Setup.page>1 then turn(-1)
            elseif arg1<0 and Setup.page*Setup.MAX_ROWS_VISIBLE<table.getn(Setup:GetVisibleList()) then turn(1) end
        end)
        self.prev = T.CreateButton(container, "上一页", 76, 24)
        self.prev:SetPoint("TOPLEFT", container, "TOPLEFT", 190, 0)
        self.prev:SetScript("OnClick", function() turn(-1) end)
        self.next = T.CreateButton(container, "下一页", 76, 24)
        self.next:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
        self.next:SetScript("OnClick", function() turn(1) end)
        self.pageLabel = T.CreateText(container, "body")
        self.pageLabel:SetPoint("TOP", container, "TOPLEFT", 305, -4)
        for _, col in ipairs(columns) do
            local title = T.CreateText(container, "note", col.title)
            title:SetPoint("TOPLEFT", container, "TOPLEFT", col.x, -32)
        end

        self.listInner = CreateFrame("Frame", nil, container)
        self.listInner:SetWidth(420)
        self.listInner:SetHeight(self.ROW_HEIGHT * self.MAX_ROWS_VISIBLE)
        self.listInner:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -54)
        panel:SetHeight(130 + container:GetHeight() + 12)

        self.listFrame = container
        self.listBuilt = true
    end

    function Setup:DetailPanel()
        if self.detailBuilt then return end
        local container = CreateFrame("Frame", nil, panel)
        container:SetWidth(380)
        container:SetHeight(self.ROW_HEIGHT * self.MAX_ROWS_VISIBLE + 62)
        container:SetPoint("TOPLEFT", self.toolbarFrame, "BOTTOMLEFT", 440, -10)

        local header = DFUI.tools.CreateCategoryHeader(nil, DFUI.L("详情"), nil, 380)
        header:SetParent(container)
        header:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)

        local scroll = CreateFrame("ScrollFrame", "DFUIBugDetailScroll", container)
        scroll:SetWidth(380)
        scroll:SetHeight(self.ROW_HEIGHT * self.MAX_ROWS_VISIBLE + 26)
        scroll:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -28)
        scroll:EnableMouseWheel(true)
        scroll:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        scroll:SetBackdropColor(0, 0, 0, 0.5)
        scroll:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)

        local edit = CreateFrame("EditBox", "DFUIBugDetailEdit", scroll)
        edit:SetScript("OnEnter",function()
            T.ShowPanelTip(edit,"ANCHOR_RIGHT",DFUI.L("详情 (Ctrl+A 全选 / Ctrl+C 复制)"))
        end)
        edit:SetScript("OnLeave",T.LeavePanelTip)
        edit:SetScript("OnHide",T.LeavePanelTip)
        edit:SetMultiLine(true)
        edit:SetMaxLetters(99999)
        edit:SetWidth(360)
        edit:SetHeight(self.ROW_HEIGHT * self.MAX_ROWS_VISIBLE + 26)
        T.StyleText(edit, "input")
        edit:SetAutoFocus(false)
        edit:SetScript("OnEscapePressed", function() this:ClearFocus() end)
        edit:SetScript("OnTextChanged", function()
            local sf = scroll
            local h = this:GetHeight()
            if h then sf:UpdateScrollChildRect() end
        end)
        scroll:SetScrollChild(edit)

        scroll:SetScript("OnMouseWheel", function()
            local cur = this:GetVerticalScroll()
            local delta = arg1 * 20
            local newPos = cur - delta
            if newPos < 0 then newPos = 0 end
            local max = this:GetVerticalScrollRange()
            if newPos > max then newPos = max end
            this:SetVerticalScroll(newPos)
        end)

        self.detailFrame,self.detailScroll=container,scroll
        self.detailEdit = edit
        self.detailBuilt = true
    end

    --=================
    -- INIT
    --=================
    function Setup:Run()
        Setup:Toolbar()
        Setup:ListPanel()
        Setup:DetailPanel()
        Setup:RefreshList()

        DFUI.errors.Subscribe(function()
            Setup:RefreshList()
        end)
    end

    -- The optional workspace has a shorter viewport and a separate errors page.
    function Setup:UseWorkspace(work)
        if self.settings then return end
        local count=10
        self.page,self.MAX_ROWS_VISIBLE=1,count
        for i=count+1,table.getn(self.rowPool) do self.rowPool[i]:Hide() end
        local h=self.ROW_HEIGHT*count
        self.listInner:SetHeight(h)
        self.listFrame:SetHeight(h+62)
        self.detailFrame:SetHeight(h+62)
        self.detailScroll:SetHeight(h+26)
        self.detailEdit:SetHeight(h+26)
        self.toolbarFrame:ClearAllPoints()
        self.toolbarFrame:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-10)
        panel:SetWidth(work.listWidth)
        panel:SetHeight(h+184)
        work:Skin(self.clear)
        work:Skin(self.copy)
        work:Font(self.detailEdit,13)
        work:Font(self.cbOnlyDFUI.label,13)
        work:Font(self.cbAutoToast.label,13)
        self.settings=work:PageButton(self.toolbarFrame,"通知设置",665,23,125,function() work:Open("诊断") end)
        self:RefreshList()
    end
    panel.diagnostics=Setup
    Setup:Run()
    DFUI.Tweaks:Login(function()
        if not SlashCmdList or SlashCmdList.DFUIBUFFCHECK then return end
        local taken={}
        for k,v in pairs(_G) do
            if type(k)=="string" and string.find(k,"^SLASH_") and type(v)=="string" then taken[string.lower(v)]=true end
        end
        if taken["/dfbuffcheck"] then return end
        _G.SLASH_DFUIBUFFCHECK1="/dfbuffcheck"
        if not taken["/buffcheck"] then _G.SLASH_DFUIBUFFCHECK2="/buffcheck" end
        SlashCmdList.DFUIBUFFCHECK=function()
            Base:OpenConfig(16)
            buffCheck()
        end
    end)

    -- 加载确认（用户在聊天框能看到这行说明 bugs.lua 完整跑完）
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI:|r 输入 /dfbug 查看错误记录。")
    end
end)
