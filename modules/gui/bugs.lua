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
    local W,skin=DFUI.gui.Workspace,DFUI.gui.SettingsSkin
    local colors=DFUI.Typography
    local columns = {
        {key="timeFS", title="时间", x=4, width=82},
        {key="countFS", title="计数", x=90, width=42},
        {key="srcFS", title="来源", x=136, width=75},
        {key="msgFS", title="消息", x=216, width=140},
    }

    local Setup = {
        toolbarFrame = nil,
        listFrame = nil,
        detailFrame = nil,

        rowPool = {},
        ROW_HEIGHT = math.max(24, SS(DFUI.Typography.style.rowMain.size) + 6),
        MAX_ROWS_VISIBLE = 10,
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
            W:Font(self.countText,12,216)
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
        self.detailScroll:SetVerticalScroll(0)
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
            W:Font(fs,col.key=="msgFS" and 13 or 12)
            fs:SetJustifyH("LEFT")
            row[col.key] = fs
        end

        return row
    end

    function Setup:RefreshList()
        if not self.listInner then return end
        if self.pending then
            self.pending = nil
            self.listFrame:SetScript("OnUpdate", nil)
        end
        local list = self:GetVisibleList()
        local n = table.getn(list)

        local pages = math.max(1, math.ceil(n / self.MAX_ROWS_VISIBLE))
        self.page = math.min(self.page, pages)
        self.pageLabel:SetText(self.page .. " / " .. pages)
        W:Font(self.pageLabel,13,65)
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
        local bar=self.toolbarFrame
        bar:SetWidth(625)
        bar:SetHeight(157)
        bar:SetPoint("TOPLEFT",panel,"TOPLEFT",10,-10)
        skin.Divider(bar,0,0)
        W:PageText(bar,"错误记录",4,11,14,140)
        local hint=W:PageText(bar,"保留最近 50 条错误。清空全部含筛选隐藏的记录。",4,45,12,578,colors.hint)
        local help=T.HelpButton(bar,"清空全部","同时删除筛选隐藏的错误记录。","warning")
        help:SetPoint("TOPLEFT",bar,"TOPLEFT",10+DFUI.MeasureWidth(hint:GetText(),hint),-42)
        local btnClear=W:PageButton(bar,"清空全部",505,5,120,nil,colors.red)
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
            else clear() end
        end)

        local btnCopyAll=W:PageButton(bar,"选中结果",377,5,120)
        self.copy=btnCopyAll
        btnCopyAll:SetScript("OnClick", function()
            local list = Setup:GetVisibleList()
            local n = table.getn(list)
            local out = {}
            for i = n, 1, -1 do
                local e = list[i]
                table.insert(out, "[" .. (e.date or "") .. (e.old and " 旧" or "") .. "] x" .. (e.n or 1) .. " " .. (e.src or "?") .. "\n" .. (e.msg or "") .. "\n" .. (e.stack or ""))
            end
            if Setup.detailEdit then
                Setup.detailScroll:SetVerticalScroll(0)
                Setup.detailEdit:SetText(table.concat(out, "\n\n========\n\n"))
                Setup.detailEdit:HighlightText(0, -1)
                Setup.detailEdit:SetFocus()
            end
        end)

        self.cbOnlyDFUI = DFUI.tools.CreateIndiCheckbox(self.toolbarFrame, "DFUIBugCbOnlyDFUI", "仅显示 DFUI 错误")
        DFUI.gui.SettingsSkin.AnchorControl(self.cbOnlyDFUI,self.toolbarFrame,"TOPLEFT",6,-82)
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
        DFUI.gui.SettingsSkin.AnchorControl(self.cbAutoToast,self.toolbarFrame,"TOPLEFT",230,-82)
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

        self.countText=W:PageText(bar,"",151,12,12,216,colors.hint)
        W:Font(self.cbOnlyDFUI.label,13,188)
        W:Font(self.cbAutoToast.label,13,220)
        skin.FitCheckArea(self.cbOnlyDFUI,198,4)
        skin.FitCheckArea(self.cbAutoToast,230,4)
        self.settings=W:PageButton(bar,"通知设置",485,76,140,function()
            if Base.workspace then Base.workspace:Open("诊断") end
        end)
        self.settings:Hide()
        local btnTestReal=W:PageButton(bar,"测试捕获",0,116,142)
        btnTestReal:SetScript("OnClick", function()
            local stamp = GetTime()
            local h = geterrorhandler and geterrorhandler()
            local isOurs = (h and h == DFUI.errors._handler)
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI 诊断:|r " .. (isOurs and "|cff00ff00当前由 DFUI 捕获错误。|r" or "|cffffcc00当前未使用 DFUI 的错误处理程序。|r"))
            if h then h("DFUI 错误捕获测试 " .. stamp) end
        end)

        local btnTestDirect=W:PageButton(bar,"写入样例",150,116,142)
        btnTestDirect:SetScript("OnClick", function()
            if DFUI.errors.TestRecord then
                DFUI.errors.TestRecord("DFUI-Test", "DFUI 测试记录 " .. GetTime())
            end
        end)

        local btnReclaim=W:PageButton(bar,"恢复错误捕获",300,116,163)
        btnReclaim:SetScript("OnClick", function()
            if DFUI.errors.Reclaim then
                DFUI.errors.Reclaim()
                DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI:|r 已恢复 DFUI 错误捕获。")
            end
        end)

        local buffs=W:PageButton(bar,"增益检查",471,116,154,buffCheck)
        self.tools={btnTestReal,btnTestDirect,btnReclaim,buffs}
        self.toolbar = true
    end

    function Setup:ListPanel()
        if self.listBuilt then return end
        local container = CreateFrame("Frame", nil, panel)
        container:SetWidth(360)
        container:SetHeight(self.ROW_HEIGHT*self.MAX_ROWS_VISIBLE+76)
        container:SetPoint("TOPLEFT",self.toolbarFrame,"BOTTOMLEFT",0,0)
        skin.Divider(container,0,0)
        W:PageText(container,"错误列表",4,11,14,118)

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
        self.prev=W:PageButton(container,"上一页",125,5,84,function() turn(-1) end)
        self.next=W:PageButton(container,"下一页",276,5,84,function() turn(1) end)
        self.pageLabel=W:PageText(container,"",210,13,13,65)
        self.pageLabel:SetJustifyH("CENTER")
        for _,col in ipairs(columns) do
            W:PageText(container,col.title,col.x,48,12,col.width,colors.hint)
        end
        self.listInner=skin.Group(container,360,self.ROW_HEIGHT*self.MAX_ROWS_VISIBLE)
        self.listInner:SetPoint("TOPLEFT",container,"TOPLEFT",0,-76)
        panel:SetHeight(172+container:GetHeight())
        self.listFrame = container
        self.listBuilt = true
    end

    function Setup:DetailPanel()
        if self.detailBuilt then return end
        local container = CreateFrame("Frame", nil, panel)
        container:SetWidth(249)
        container:SetHeight(self.listFrame:GetHeight())
        container:SetPoint("TOPLEFT",self.toolbarFrame,"BOTTOMLEFT",376,0)
        skin.Divider(container,0,0)
        W:PageText(container,"详情 (Ctrl+A 全选 / Ctrl+C 复制)",2,13,12,245)
        local field=skin.Group(container,249,container:GetHeight()-46)
        field:SetPoint("TOPLEFT",container,"TOPLEFT",0,-46)
        W:Field(field)
        local scroll=CreateFrame("ScrollFrame","DFUIBugDetailScroll",field)
        scroll:SetPoint("TOPLEFT",field,"TOPLEFT",7,-6)
        scroll:SetWidth(214)
        scroll:SetHeight(field:GetHeight()-12)

        local edit = CreateFrame("EditBox", "DFUIBugDetailEdit", scroll)
        edit:SetMultiLine(true)
        edit:SetMaxLetters(99999)
        edit:SetWidth(scroll:GetWidth())
        edit:SetHeight(scroll:GetHeight())
        T.StyleText(edit, "input")
        W:Font(edit,colors.style.input.size)
        edit:SetAutoFocus(false)
        edit:SetScript("OnEscapePressed", function() this:ClearFocus() end)
        edit:SetScript("OnTextChanged", function()
            local sf = scroll
            local h = this:GetHeight()
            if h then sf:UpdateScrollChildRect() end
        end)
        scroll:SetScrollChild(edit)

        self.detailBar=skin.TextScroll(field,scroll)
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

        -- The log and toast are updated synchronously by core/error.lua.
        -- Hidden frames receive no OnUpdate. layoutSettings flushes on open.
        local function flush()
            Setup:RefreshList()
        end
        DFUI.errors.Subscribe(function()
            if Setup.pending then return end
            Setup.pending = true
            Setup.listFrame:SetScript("OnUpdate", flush)
        end)
    end

    function panel.layoutSettings(width)
        panel:SetWidth(width)
        Setup.settings:Show()
        Setup:RefreshList()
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
