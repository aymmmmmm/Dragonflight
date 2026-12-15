DFUI:NewDefaults("Gui-assist", {
    enabled = { true },
})

DFUI:NewMod("Gui-assist", 3, function()
    local TAB = 17
    DFUI.Assist.tabIndex = TAB

    local SS = DFUI.tools.ScaledSize
    local fontPath = DFUI:GetInfoOrCons("font")
    local L = DFUI.Assist.L

    local DESC_COLOR = DFUI.Typography.hint
    local GOLD = { 1, 0.82, 0 }
    local PANEL_WIDTH = 680
    local PANEL_INSET = 15
    local ROW_H = math.max(44, SS(12) + SS(11) + 16)

    -- Keep the original fallback for new automation options and their search terms.
    local automation={
        autoQuestAccept="quest",autoQuestTurnin="quest",
        autoBag="vendor",autoSell="vendor",autoRepair="vendor",autoUnlock="vendor",
        autoBoP="loot",autoRoll="loot",
        autoAttack="combat",autoStance="combat",autoLearnReplace="combat",
        autoStand="combat",autoDismount="combat",autoRelease="combat",
    }
    local zh=GetLocale()=="zhCN" or GetLocale()=="zhTW"
    local GROUPS = {
        { prefix = "quest", title = zh and "接交任务" or "Quests" },
        { prefix = "vendor", title = zh and "背包与商人" or "Bags & vendors" },
        { prefix = "loot", title = zh and "拾取与投骰" or "Loot & rolls" },
        { prefix = "combat", title = zh and "战斗与移动" or "Combat & travel" },
        { prefix = "auto", title = L["grpAuto"] },
        { prefix = "safe", title = L["grpSafety"] },
        { prefix = "ui",   title = L["grpUI"] },
        { prefix = "link", title = L["grpLink"] },
        { prefix = "guild", title = L["grpGuild"] },
    }

    local function CreateCategoryPanel(parent, width, height)
        local bg = CreateFrame("Frame", nil, parent)
        bg:SetWidth(width)
        bg:SetHeight(height)
        bg:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        bg:SetBackdropColor(0.05, 0.04, 0.02, 0.7)
        bg:SetBackdropBorderColor(0.30, 0.25, 0.15, 0.4)
        return bg
    end

    local checks, rollButtons = {}, {}
    local styleButton

    local function AddCheckboxRow(catPanel, innerY, key, label, desc)
        local cb = DFUI.tools.CreateIndiCheckbox(catPanel, nil, label)
        checks[key] = cb
        cb:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET, -innerY)
        cb:SetChecked(DFUI:GetTempDB("Assist", key))
        cb:SetScript("OnClick", function()
            local work=DFUI.gui.Base.workspace
            if work and work:GuardChoice("Assist",key,this:GetChecked() and true or false) then return end
            DFUI.Assist:SetEnabled(key, this:GetChecked())
        end)
        local height = ROW_H
        if desc then
            local d = DFUI.tools.CreateFont(catPanel, DFUI.Typography.secondary, desc, key=="autoRelease" and GOLD or DESC_COLOR, "LEFT")
            cb.assistDesc=d
            d:SetWidth(PANEL_WIDTH - 2*PANEL_INSET - 28)
            d:SetJustifyH("LEFT")
            d:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET + 28, -(innerY + 24))
            height = math.max(height, (d:GetHeight() or 0) + 34)
        end
        return height
    end

    -- 自动 Roll 各品质模式：0放弃/1需求/2贪婪/3手动
    local ROLL_Q = {
        { key = "rollGray",  label = "rollQGray" },
        { key = "rollGreen", label = "rollQGreen" },
        { key = "rollBlue",  label = "rollQBlue" },
        { key = "rollEpic",  label = "rollQEpic" },
    }
    local function rollModeName(m)
        if m == 0 then return L["rollPass"] end
        if m == 1 then return L["rollNeed"] end
        if m == 3 then return L["rollSkip"] end
        return L["rollGreed"]
    end
    local function rollBtnText(spec)
        local m = DFUI:GetTempDB("Assist", spec.key)
        if m == nil then m = 2 end
        return L[spec.label] .. (zh and "：" or ": ") .. rollModeName(m)
    end

    -- 只更新控件，不写回配置或重复注册设置回调。
    local function RefreshPanel(key)
        for name, cb in pairs(checks) do
            if not key or key == name then
                local value = DFUI:GetTempDB("Assist", name)
                if name == "masterOn" then value = value ~= false end
                cb:SetChecked(value and true or false)
            end
        end
        for _, spec in ipairs(ROLL_Q) do
            local button = rollButtons[spec.key]
            if button and button.text and (not key or spec.key == key) then
                button.selectedValue=tostring(DFUI:GetTempDB("Assist",spec.key) or 2)
                button.text:SetText(rollBtnText(spec))
            end
        end
        if styleButton and styleButton.text and (not key or key == "targetArrowStyle") then
            styleButton.selectedValue=DFUI:GetTempDB("Assist","targetArrowStyle")
            styleButton.text:SetText(L["taStyle"] .. ": " .. DFUI.Assist.GetTargetArrowStyleLabel())
        end
    end

    local function BuildPanel()
        if DFUI.Assist.guiBuilt then return end
        local Base = DFUI.gui.Base
        if not Base or not Base.scrollChildren then return end
        local panel = Base.scrollChildren[TAB]
        if not panel then return end
        DFUI.Assist.guiBuilt = true

        -- 页标题由 DFUI base.lua 的 panelTitle 统一显示（SelectTab 设为 tab 名），此处不再自画
        local yPos = 12

        -- 重载界面按钮（右上角，兜底需重载才生效的更改，如模块管理页启停）
        local reloadBtn = DFUI.tools.CreateButton(panel, "重载界面", 160, 28, false, GOLD)
        reloadBtn:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -20, -10)
        reloadBtn:SetScript("OnClick", function() ReloadUI() end)

        T.GradientLine(panel, "TOP", -yPos, 1, 438)
        yPos = yPos + 30

        -- 总开关 masterOn
        local master = DFUI.tools.CreateIndiCheckbox(panel, nil, L["masterOn"])
        checks.masterOn = master
        local index=DFUI.gui.Settings
        index:Add("Assist","masterOn",TAB,"即时开关",L["masterOn"],"临时暂停辅助，不改变各项选择")
        index:Bind("Assist","masterOn",master,yPos)
        master:SetPoint("TOPLEFT", panel, "TOPLEFT", 60, -yPos)
        master:SetChecked(DFUI:GetTempDB("Assist", "masterOn") ~= false)
        master:SetScript("OnClick", function()
            local work=DFUI.gui.Base.workspace
            if work and work:GuardChoice("Assist","masterOn",this:GetChecked() and true or false) then return end
            DFUI.Assist:SetEnabled("masterOn", this:GetChecked())
        end)
        yPos = yPos + 36

        -- 各分组
        for gi = 1, table.getn(GROUPS) do
            local grp = GROUPS[gi]

            local members = {}
            for i = 1, table.getn(DFUI.Assist.order) do
                local key = DFUI.Assist.order[i]
                if automation[key]==grp.prefix or (not automation[key] and string.find(key, "^" .. grp.prefix)) then
                    table.insert(members, key)
                end
            end

            if table.getn(members) > 0 then
                local catHeight = 44 + table.getn(members) * ROW_H + 10
                local catPanel = CreateCategoryPanel(panel, PANEL_WIDTH, catHeight)
                catPanel:SetPoint("TOP", panel, "TOP", 0, -yPos)

                DFUI.tools.CreateGroupTitle(catPanel, grp.title, PANEL_INSET)

                local sep = catPanel:CreateTexture(nil, "ARTWORK")
                sep:SetTexture("Interface\\Buttons\\WHITE8X8")
                sep:SetHeight(1)
                sep:SetWidth(PANEL_WIDTH - 30)
                sep:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET, -34)
                sep:SetVertexColor(0.48, 0.33, 0.09, 0.25)

                local rows={}
                local function register(key,widget,offset,title,desc,dep)
                    local r=index:Add("Assist",key,TAB,grp.title,title,desc,dep)
                    if automation[key] or dep=="autoRoll" then r.oldGroup=L.grpAuto end
                    index:Bind("Assist",key,widget,yPos+offset)
                    table.insert(rows,r)
                end
                local iy = 44
                for mi = 1, table.getn(members) do
                    local key = members[mi]
                    local mod = DFUI.Assist.modules[key]
                    local label = (mod and mod.title) or key
                    local desc = mod and mod.desc
                    local height = AddCheckboxRow(catPanel, iy, key, label, desc)
                    register(key,checks[key],iy,label,desc,"masterOn")

                    -- uiTargetArrow 行右侧：箭头样式循环按钮
                    if key == "uiTargetArrow" then
                        local SBW = 208
                        local styles={}
                        for _,style in ipairs(DFUI.Assist.TargetArrowStyles) do table.insert(styles,style.name) end
                        local sb = DFUI.tools.CreateIndiDropDown(catPanel, "", styles, SBW, 26, function(name)
                            index:Write("Assist","targetArrowStyle",name)
                            DFUI.Assist.ApplyTargetArrowStyle()
                            RefreshPanel("targetArrowStyle")
                        end)
                        sb.choiceLabel=function(name) return index:DisplayValue("Assist","targetArrowStyle",name) or name end
                        styleButton = sb
                        register("targetArrowStyle",sb,iy,L.taStyle,nil,key)
                        sb:SetPoint("TOPRIGHT", catPanel, "TOPRIGHT", -PANEL_INSET, -iy)
                    end

                    -- autoRoll 行右侧：每个品质一个模式菜单（放弃/需求/贪婪/手动）
                    if key == "autoRoll" then
                        local BG = 6
                        local BW = math.floor((PANEL_WIDTH - 2*PANEL_INSET - 3*BG) / 4)
                        local buttonY = iy + height
                        height = height + 36
                        for qi = table.getn(ROLL_Q), 1, -1 do
                            local spec = ROLL_Q[qi]
                            local fromRight = table.getn(ROLL_Q) - qi
                            local qb = DFUI.tools.CreateIndiDropDown(catPanel, rollBtnText(spec),
                                {"0","1","2","3"}, BW, 28, function(choice)
                                    index:Write("Assist", spec.key, tonumber(choice))
                                    RefreshPanel(spec.key)
                                end)
                            qb.choiceLabel=function(choice) return rollModeName(tonumber(choice)) end
                            rollButtons[spec.key] = qb
                            register(spec.key,qb,buttonY,L.autoRoll.." / "..L[spec.label],L.autoRollDesc,key)
                            qb:SetPoint("TOPRIGHT", catPanel, "TOPRIGHT", -PANEL_INSET - fromRight * (BW + BG), -buttonY)
                        end
                    end

                    iy = iy + height
                end

                catHeight = iy + 10
                catPanel:SetHeight(catHeight)
                if grp.prefix=="ui" or grp.prefix=="safe" then
                    catPanel.resizeAssist=function(card,narrow)
                        local width=narrow and 450 or PANEL_WIDTH
                        catPanel:SetWidth(width)
                        sep:SetWidth(width-30)
                        local y=44
                        for _,r in ipairs(card.rows) do
                            local w=r.widget
                            w:ClearAllPoints()
                            if r.k=="targetArrowStyle" then
                                r.cardOffset=narrow and y or checks.uiTargetArrow.assistTop
                                w:SetPoint("TOPRIGHT",catPanel,"TOPRIGHT",-PANEL_INSET,-r.cardOffset)
                                if narrow then y=y+36 end
                            else
                                r.cardOffset,w.assistTop=y,y
                                w:SetPoint("TOPLEFT",catPanel,"TOPLEFT",PANEL_INSET,-y)
                                local d=w.assistDesc
                                if d then
                                    d:SetWidth(width-2*PANEL_INSET-28)
                                    d:ClearAllPoints()
                                    d:SetPoint("TOPLEFT",catPanel,"TOPLEFT",PANEL_INSET+28,-y-24)
                                end
                                y=y+math.max(ROW_H,d and (d:GetHeight() or 0)+34 or 0)
                            end
                        end
                        catPanel:SetHeight(y+10)
                    end
                end
                index:AddTopicCard(TAB,catPanel,grp.title,rows,yPos,12)
                yPos = yPos + catHeight + 12
            end
        end

        DFUI.Assist.RefreshPanel = RefreshPanel
        RefreshPanel()
        panel:SetScript("OnShow", function() RefreshPanel() end)
        -- panel 高度 = 实际内容高度，DFUI 滚动条据此自动覆盖（功能增多自动加长）
        panel:SetHeight(yPos + 40)
        if index.panel and index.panel:IsShown() then index:Refresh(true) end

        -- 若辅助 tab 当前正显示，立即刷新滚动范围，使滚动条即时生效
        local Base2 = DFUI.gui.Base
        if Base2 and Base2.selectedTab == TAB and Base2.scrollFrame then
            index:ShowTopics(TAB)
            Base2.scrollFrame:UpdateScrollChildRect()
            Base2:SyncScrollRange(0)
        end
    end

    -- 延迟构建（等 base 建好 scrollChildren[17]），仿 superwow.lua
    local f = CreateFrame("Frame")
    f:RegisterEvent("VARIABLES_LOADED")
    f:SetScript("OnEvent", function()
        local wait = CreateFrame("Frame")
        wait.elapsed = 0
        wait:SetScript("OnUpdate", function()
            this.elapsed = this.elapsed + arg1
            if this.elapsed > 0.5 then
                this:SetScript("OnUpdate", nil)
                BuildPanel()
            end
        end)
    end)
end)
