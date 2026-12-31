DFUI:NewDefaults("Collector", {
    enabled = { true },
    buttonOrder = {{}},
    collectDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "按钮收纳 · 调整深色模式强度", "只改变展开收纳栏的箭头，不改变收纳的按钮。"},
})

DFUI:NewMod("Collector", 1, function()
    local Setup = {
        texpath = DFUI:GetInfoOrCons("tex").."minimap\\",
        collector = nil,
        toggleButton = nil,
        buttonOrder = {},
        handles = {},
    }

    DFUI.MinimapButtonsPerRow = 3

    function Setup:CleanupFrames()
        KillFrame(_G.MBB_MinimapButtonFrame)
        KillFrame(_G.MinimapButtonFrame)
        KillFrame(_G.MBFMiniButtonFrame)
    end

    function Setup:CollectorFrame()
        self.collector = CreateFrame("Frame", "MinimapButtonCollector", Minimap)
        self.collector:SetFrameStrata("HIGH")
        self.collector:EnableMouse(false)
        self.collector:SetPoint("RIGHT", Minimap, "LEFT", -35, 0)
        self.collector:SetWidth(40)
        self.collector:SetHeight(150)

        self.collector.bg = self.collector:CreateTexture(nil, "BACKGROUND")
        self.collector.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        self.collector.bg:SetAllPoints()
        self.collector.bg:SetGradientAlpha("HORIZONTAL", 0.1, 0.1, 0.1, 0, 0.1, 0.1, 0.1, 0.7)
    end

    local ignored = {
        "note", "minimapicon", "gathermatepin", "reciperadarminimapicon",
        "minimapzoomin", "minimapzoomout", "lftminimapbutton", "minimapbattlefieldframe",
        "minimapbuttoncollector",
    }

    -- pfQuest 的小地图图钉也是可点击的 Button，只有 pfQuestIcon 等入口可收纳。
    local function isQuestPin(name)
        return string.find(name, "^pfMiniMapPin%d+$") or string.find(name, "^GatherNoteCompatFake%d+$")
    end

    function Setup:IsValidButton(frame)
        local name = frame:GetName()
        -- 微菜单未接管时，电台的原生按钮及其菜单锚点留在小地图上。
        if not name or name=="EBC_Minimap" or isQuestPin(name) or not frame:IsVisible() then return false end
        if frame:GetHeight() > 40 or frame:GetWidth() > 40 then return false end
        if not frame:IsObjectType("Button") and not frame:IsObjectType("Frame") then return false end

        name = string.lower(name)
        for i = 1, table.getn(ignored) do
            if string.find(name, ignored[i], 1, true) then return false end
        end

        if frame:IsObjectType("Button") then
            if frame:GetScript("OnClick") or frame:GetScript("OnMouseDown") or frame:GetScript("OnMouseUp") then
                return true
            end
        elseif frame:IsObjectType("Frame") then
            if string.find(name, "icon") or string.find(name, "button") then
                if frame:GetScript("OnMouseDown") or frame:GetScript("OnMouseUp") then
                    return true
                end
            end

            local children = {frame:GetChildren()}
            for j = 1, table.getn(children) do
                if children[j] and children[j]:IsObjectType("Button") then
                    return true
                end
            end
        end

        return false
    end

    function Setup:FindButtons()
        local buttons = {}
        local children = { Minimap:GetChildren() }
        local numChildren = table.getn(children)

        for i = 1, numChildren do
            local child = children[i]
            if child and self:IsValidButton(child) then
                table.insert(buttons, child)
            end
        end
        return buttons
    end

    function Setup:ArrangeButtons(buttons)
        buttons = self:LoadSavedOrder(buttons)
        self.buttonOrder = buttons
        self:SaveButtonOrder(buttons)

        for _, button in ipairs(buttons) do
            if not self.handles[button] then
                button:SetParent(self.collector)
                self:EnableDrag(button)
            end
        end
        self:RepositionAllButtons()
    end

    function Setup:AddBorders()
        local positions = {
            {point1="BOTTOMLEFT", point2="TOPLEFT", point3="BOTTOMRIGHT", point4="TOPRIGHT", width=nil, height=1, gradient=true},
            {point1="TOPLEFT", point2="TOPRIGHT", point3="BOTTOMLEFT", point4="BOTTOMRIGHT", width=1, height=nil, gradient=false},
            {point1="TOPLEFT", point2="BOTTOMLEFT", point3="TOPRIGHT", point4="BOTTOMRIGHT", width=nil, height=1, gradient=true}
        }

        local names = {"topBorder", "bottomBorder", "rightBorder"}

        for i = 1, 3 do
            local border = self.collector:CreateTexture(nil, "OVERLAY")
            self.collector[names[i]] = border
            border:SetTexture("Interface\\Buttons\\WHITE8X8")
            border:SetPoint(positions[i].point1, self.collector, positions[i].point2, 0, 0)
            border:SetPoint(positions[i].point3, self.collector, positions[i].point4, 0, 0)
            if positions[i].width then border:SetWidth(positions[i].width) end
            if positions[i].height then border:SetHeight(positions[i].height) end
            border:SetVertexColor(1, 0.82, 0, 1)
            if positions[i].gradient then
                border:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0, 1, 0.82, 0, 1)
            end
        end
    end

    function Setup:CreateToggleButton()
        local toggleButton = CreateFrame("Button", "MinimapButtonCollectorToggle", Minimap)
        toggleButton:SetWidth(16)
        toggleButton:SetHeight(16)
        toggleButton:SetPoint("RIGHT", Minimap, "LEFT", -12, 0)
        toggleButton:SetNormalTexture(self.texpath.. "dfui_collector_toggle.tga")
        toggleButton:SetHighlightTexture(self.texpath.. "dfui_collector_toggle.tga")

        toggleButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        toggleButton:SetScript("OnEnter", function()
            GameTooltip:SetOwner(toggleButton, "ANCHOR_LEFT")
            GameTooltip:SetText(DFUI.L("小地图按钮收纳"))
            GameTooltip:AddLine(DFUI.L("左键展开或收起，右键切换排序模式。"), 1, 1, 1)
            GameTooltip:AddLine(DFUI.L("排序时左键拖动金色方格，右键结束。"), 1, 0.82, 0)
            GameTooltip:AddLine(DFUI.L("收纳期间按网格排列，原插件定位在关闭收纳后生效。"), 1, 1, 1)
            GameTooltip:Show()
        end)
        toggleButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
        toggleButton:SetScript("OnClick", function()
            if not self.collector:IsVisible() then self:CollectNew() end
            if arg1 == "RightButton" then
                self.sorting = not self.sorting
                self.collector:Show()
                UIFrameFadeIn(self.collector, 0.1, self.collector:GetAlpha(), 1)
                self:RepositionAllButtons()
            elseif self.collector:IsVisible() then
                self.sorting = false
                self:RepositionAllButtons()
                UIFrameFadeOut(self.collector, 0.3, 1, 0)
                self.collector.fadeInfo.finishedFunc = self.collector.Hide
                self.collector.fadeInfo.finishedArg1 = self.collector
            else
                self.collector:SetAlpha(0)
                self.collector:Show()
                self:RepositionAllButtons()
                UIFrameFadeIn(self.collector, 0.3, 0, 1)
            end
        end)

        -- 数字取实际收纳列表，不包含尚未加载的历史排序项。
        local badge=toggleButton:CreateFontString(nil,"OVERLAY")
        DFUI.Typography.Apply(badge,"count")
        badge:SetPoint("TOP",toggleButton,"BOTTOM",0,0)
        toggleButton.countLabel=badge
        toggleButton:SetHitRectInsets(-2,-2,0,-14)
        local select=DFUI.MapButtonFeedback(toggleButton,"OVERLAY")
        HookScript(self.collector,"OnShow",function() select(true) end)
        HookScript(self.collector,"OnHide",function() select(false) end)
        self.toggleButton = toggleButton
        DFUI.toggleButton = toggleButton
    end

    -- 已收纳的按钮已换父框体。只合并新增按钮，保留旧顺序和拖动句柄。
    function Setup:CollectNew()
        if not Minimap:IsVisible() then return end
        local merged, known = {}, {}
        for _, b in ipairs(self.buttonOrder) do
            table.insert(merged, b)
            known[b:GetName()] = true
        end
        for _, b in ipairs(self:FindButtons()) do
            if not known[b:GetName()] then
                known[b:GetName()] = true
                table.insert(merged, b)
            end
        end
        if table.getn(merged) == table.getn(self.buttonOrder) then return end
        self:ArrangeButtons(merged)
        self.toggleButton:Show()
        return true
    end

    function Setup:StartDelayedCollection()
        local timer, first = 0, true
        local watcher = CreateFrame("Frame", nil, Minimap)
        local function scan()
            timer = timer + arg1
            if timer <= 0.1 then return end
            watcher:SetScript("OnUpdate", nil)
            if first then
                first = false
                self:CleanupFrames()
            end
            self:CollectNew()
        end
        local function schedule()
            timer = 0
            watcher:SetScript("OnUpdate", scan)
        end
        -- 收纳栏或开关隐藏时仍能发现按需加载的插件，同一批事件只扫描一次。
        watcher:RegisterEvent("ADDON_LOADED")
        watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
        watcher:SetScript("OnEvent", schedule)
        HookScript(Minimap, "OnShow", schedule)
        self.collector:Hide()
        self.toggleButton:Hide()
        schedule()
    end

    function Setup:LoadSavedOrder(buttons)
        local saved = DFUI:GetTempDB("Collector", "buttonOrder")
        local ordered, byName, added = {}, {}, {}
        for _, button in ipairs(buttons) do
            local name = button:GetName()
            if name and not byName[name] then byName[name] = button end
        end

        local function append(button)
            if button and not added[button] then
                added[button] = true
                table.insert(ordered, button)
            end
        end
        if type(saved) == "table" then
            for _, name in ipairs(saved) do append(byName[name]) end
        end
        -- 同名只取首个框体，新按钮按发现顺序追加。
        for _, button in ipairs(buttons) do append(byName[button:GetName()]) end
        return ordered
    end

    function Setup:SaveButtonOrder(buttons)
        local saved = DFUI:GetTempDB("Collector", "buttonOrder")
        local names, visible = {}, {}
        for _, button in ipairs(buttons) do
            local name = button:GetName()
            if name and not visible[name] then
                visible[name] = true
                table.insert(names, name)
            end
        end

        -- 拖动只重排在场按钮，未加载插件的槽位保留到它下次出现。
        local order, seen, index = {}, {}, 1
        if type(saved) == "table" then
            for _, name in ipairs(saved) do
                if type(name) == "string" and name ~= "" and not seen[name] and not isQuestPin(name) then
                    seen[name] = true
                    if visible[name] then
                        table.insert(order, names[index])
                        index = index + 1
                    else
                        table.insert(order, name)
                    end
                end
            end
        end
        for i = index, table.getn(names) do table.insert(order, names[i]) end
        DFUI:SetTempDBNoCallback("Collector", "buttonOrder", order)
    end

    -- 所有格子都以容器右上角为原点，沿列向下填充。按最大实际热区留出间距。
    local inset = 4
    function Setup:RepositionAllButtons()
        local rows = DFUI.MinimapButtonsPerRow
        local count = table.getn(self.buttonOrder)
        self.toggleButton.countLabel:SetText(tostring(count))
        local scale = self.collector:GetEffectiveScale()
        local cell = self.hudIcon or 24
        self.baseScale=self.baseScale or {}
        for _, button in ipairs(self.buttonOrder) do
            local size=math.max(button:GetWidth(),button:GetHeight())
            if self.hudIcon and size>0 then
                if not self.baseScale[button] then self.baseScale[button]=button:GetScale() end
                button:SetScale(self.hudIcon/size)
            elseif self.baseScale[button] then
                button:SetScale(self.baseScale[button])
                self.baseScale[button]=nil
            end
            local ratio = button:GetEffectiveScale() / scale
            cell = math.max(cell, math.ceil(math.max(button:GetWidth(), button:GetHeight()) * ratio))
        end
        self.step = cell + (self.hudGap or 4)
        self.cells = {}
        self.collector:SetWidth(inset * 2 + math.ceil(count / rows) * self.step)
        self.collector:SetHeight(inset * 2 + math.min(count, rows) * self.step)
        for i, button in ipairs(self.buttonOrder) do
            local x = -inset - (math.floor((i - 1) / rows) + 0.5) * self.step
            local y = -inset - (math.mod(i - 1, rows) + 0.5) * self.step
            local ratio = scale / button:GetEffectiveScale()
            button:ClearAllPoints()
            button:SetPoint("CENTER", self.collector, "TOPRIGHT", x * ratio, y * ratio)
            local handle = self.handles[button]
            self.cells[i] = {button=button, handle=handle, x=x, y=y, ratio=ratio,
                w=button:GetWidth(), h=button:GetHeight()}
            handle:ClearAllPoints()
            handle:SetWidth(cell)
            handle:SetHeight(cell)
            handle:SetPoint("CENTER", self.collector, "TOPRIGHT", x, y)
            handle:EnableMouse(self.sorting and true or false)
            if self.sorting then handle:Show() else handle:Hide() end
        end
    end

    function Setup:FindDropPosition(handle)
        local x, y = handle:GetCenter()
        if not x or not y then return end
        local ratio = handle:GetEffectiveScale() / self.collector:GetEffectiveScale()
        local px = x*ratio - self.collector:GetRight()
        local py = y*ratio - self.collector:GetTop()
        local best, distance
        for i, cell in ipairs(self.cells) do
            local dx, dy = px-cell.x, py-cell.y
            if math.abs(dx) <= self.step/2 and math.abs(dy) <= self.step/2 then
                local d = dx*dx + dy*dy
                if not distance or d < distance or (d == distance and cell.handle == handle) then
                    best, distance = i, d
                end
            end
        end
        return best
    end

    function Setup:DragChanged(cells)
        if cells ~= self.cells or not cells or table.getn(cells) ~= table.getn(self.buttonOrder) then return true end
        for i, button in ipairs(self.buttonOrder) do
            local cell = cells[i]
            if cell.button ~= button or cell.w ~= button:GetWidth() or cell.h ~= button:GetHeight()
                or cell.ratio ~= self.collector:GetEffectiveScale()/button:GetEffectiveScale() then return true end
        end
        return false
    end

    function Setup:ReorderButtons(fromIndex, toIndex)
        if fromIndex == toIndex then
            self:RepositionAllButtons()
            return
        end

        local temp = self.buttonOrder[fromIndex]
        table.remove(self.buttonOrder, fromIndex)
        table.insert(self.buttonOrder, toIndex, temp)

        self:SaveButtonOrder(self.buttonOrder)
        self:RepositionAllButtons()
    end

    function Setup:EnableDrag(button)
        -- 原按钮保留自己的鼠标、拖动手势及位置保存逻辑，收纳器仅在排序时接收拖动。
        local target = button
        if not button:IsObjectType("Button") then
            for _, child in ipairs({button:GetChildren()}) do
                if child:IsObjectType("Button") then target = child; break end
            end
        end
        -- Atlas 等插件把按钮放在 LOW 层的外框里。让实际按钮在外框上方接收鼠标，
        -- 不改插件注册的按键、提示和点击脚本。
        local strata = self.collector:GetFrameStrata()
        button:SetFrameStrata(strata)
        button:SetFrameLevel(self.collector:GetFrameLevel() + 1)
        if target ~= button then
            -- 只让纯定位外框透传；有自己鼠标行为的插件仍保留原来的响应。
            if not button:GetScript("OnMouseDown") and not button:GetScript("OnMouseUp")
                and not button:GetScript("OnEnter") and not button:GetScript("OnLeave")
                and not button:GetScript("OnDragStart") and not button:GetScript("OnDragStop")
                and not button:GetScript("OnMouseWheel") then
                button:EnableMouse(false)
            end
            target:SetFrameStrata(strata)
            target:SetFrameLevel(button:GetFrameLevel() + 1)
        end
        target:EnableMouse(true)
        HookScript(target, "OnDragStop", function() self:RepositionAllButtons() end)
        local handle = CreateFrame("Button", nil, self.collector)
        self.handles[button] = handle
        handle:SetFrameStrata("DIALOG")
        handle:SetFrameLevel(target:GetFrameLevel() + 5)
        handle:SetMovable(true)
        handle:RegisterForDrag("LeftButton")
        handle:RegisterForClicks("RightButtonUp")
        handle:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
        handle:SetBackdropColor(1, .82, 0, .2)
        handle:SetBackdropBorderColor(1, .82, 0, 1)
        handle:SetScript("OnClick", function()
            self.sorting = false
            self:RepositionAllButtons()
        end)
        local dragCells
        handle:SetScript("OnDragStart", function()
            dragCells = self.cells
            handle:StartMoving()
        end)
        handle:SetScript("OnDragStop", function()
            handle:StopMovingOrSizing()
            local cells = dragCells
            dragCells = nil
            if self:DragChanged(cells) then self:RepositionAllButtons() return end
            -- A late minimap button invalidates the old grid, not its saved order.
            if self:CollectNew() then return end
            local drop = self:FindDropPosition(handle)
            for index, current in ipairs(self.buttonOrder) do
                if current == button then
                    self:ReorderButtons(index, drop or index)
                    return
                end
            end
        end)
    end

    function Setup:Run()
        self:CleanupFrames()
        self:CollectorFrame()
        self:AddBorders()
        self:CreateToggleButton()
        self:StartDelayedCollection()
    end

    Setup:Run()
    if DFUI.hudParts then
        local toggle,drawer=Setup.toggleButton,Setup.collector
        DFUI.hudParts:Bind({id="MapCollector",label="小地图按钮收纳",category=5,parent="Minimap",
            settings="Collector.collectDarkMode",live=function() return toggle:IsVisible() end,
            fields={{"gap","图标间距",4,0,24},{"icon","按钮大小",24,12,48},
                {"direction","展开方向",1,1,4,choices={1,2,3,4},labels={"←","→","↑","↓"}}},
            apply=function(x,y,s,v)
                local k=DFUI:UIParentToFrameScale(Minimap)
                toggle:SetScale(s) drawer:SetScale(s)
                Setup.hudGap,Setup.hudIcon=v.gap,v.icon
                toggle:ClearAllPoints() drawer:ClearAllPoints()
                toggle:SetPoint("RIGHT",Minimap,"LEFT",(-12+x*k)/s,y*k/s)
                local docks={{"RIGHT","LEFT",-7,0},{"LEFT","RIGHT",7,0},{"BOTTOM","TOP",0,7},{"TOP","BOTTOM",0,-7}}
                local dock=docks[v.direction or 1]
                drawer:SetPoint(dock[1],toggle,dock[2],dock[3],dock[4])
                if Setup.buttonOrder then Setup:RepositionAllButtons() end
            end,
            preview=function(d,get,z,setting)
                local dir,sz,step=get("direction"),get("icon")*z,(get("icon")+get("gap"))*z
                local path=Setup.texpath.."dfui_collector_toggle.tga"
                local tint=1-setting("Collector.collectDarkMode")
                d.tile(-8*z,8*z,16*z,16*z,path):SetVertexColor(tint,tint,tint)
                for i=0,5 do
                    local a=(math.floor(i/3)+.5)*step+12*z
                    local b=(math.mod(i,3)-1)*step
                    local x=dir==1 and -a or dir==2 and a or b
                    local y=dir==3 and a or dir==4 and -a or b
                    d.tile(x-sz/2,y+sz/2,sz,sz,"Interface\\Icons\\INV_Misc_PocketWatch_01")
                end
            end,
            rect=function()
                local k=DFUI:UIParentToFrameScale(toggle)
                return toggle,"CENTER","CENTER",0,0,toggle:GetWidth()/k,toggle:GetHeight()/k
            end})
    end

    local callbacks = {}

    callbacks.collectDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Collector", "collectDarkMode")
        local color = {1 - intensity, 1 - intensity, 1 - intensity}
        if not value then color = {1, 1, 1} end

        local normalTex = DFUI.toggleButton:GetNormalTexture()
        local highlightTex = DFUI.toggleButton:GetHighlightTexture()
        if normalTex then normalTex:SetVertexColor(color[1], color[2], color[3]) end
        if highlightTex then highlightTex:SetVertexColor(color[1], color[2], color[3]) end
    end

    DFUI:NewCallbacks("Collector", callbacks)
end)
