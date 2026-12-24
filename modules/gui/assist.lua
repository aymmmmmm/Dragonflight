DFUI:NewDefaults("Gui-assist", {
    enabled = { true },
})

DFUI:NewMod("Gui-assist", 3, function()
    local TAB = 17
    DFUI.Assist.tabIndex = TAB

    local SS = DFUI.tools.ScaledSize
    local L = DFUI.Assist.L

    local DESC_COLOR = DFUI.Typography.hint
    local GOLD = DFUI.Typography.gold
    local PANEL_WIDTH = 680
    local PANEL_INSET = 15
    local ROW_H = math.max(34, SS(12)+12)

    -- Keep the original fallback for new automation options and their search terms.
    local automation={
        autoQuestAccept="quest",autoQuestTurnin="quest",
        autoBag="vendor",autoSell="vendor",autoRepair="vendor",autoUnlock="vendor",
        autoRoll="loot",
        autoAttack="combat",autoStance="combat",
        autoLearnReplace="learn",uiMarkKnown="learn",
        autoStand="combat",autoDismount="combat",autoRelease="combat",
    }
    local zh=GetLocale()=="zhCN" or GetLocale()=="zhTW"
    local GROUPS = {
        { prefix = "quest", title = zh and "接受与交还任务" or "Quests" },
        { prefix = "vendor", title = zh and "背包与商人" or "Bags & vendors" },
        { prefix = "loot", title = zh and "拾取与投骰" or "Loot & rolls" },
        { prefix = "combat", title = zh and "战斗与移动" or "Combat & travel" },
        { prefix = "learn", title = zh and "技能与配方" or "Skills & recipes" },
        { prefix = "auto", title = L["grpAuto"] },
        { prefix = "safe", title = L["grpSafety"] },
        { prefix = "ui",   title = L["grpUI"] },
        { prefix = "link", title = L["grpLink"] },
        { prefix = "guild", title = L["grpGuild"] },
    }

    local CreateCategoryPanel = DFUI.gui.SettingsSkin.Group

    local checks, rollButtons = {}, {}
    local styleButton,paused

    local function AddCheckboxRow(catPanel, innerY, key, label)
        local cb = DFUI.tools.CreateIndiCheckbox(catPanel, nil, label)
        checks[key] = cb
        cb:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET, -innerY)
        cb:SetChecked(DFUI:GetTempDB("Assist", key))
        cb:SetScript("OnClick", function()
            local work=DFUI.gui.Base.workspace
            if work and work:GuardChoice("Assist",key,this:GetChecked() and true or false) then return end
            DFUI.Assist:SetEnabled(key, this:GetChecked())
        end)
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
        if paused then
            paused:SetText(DFUI:GetTempDB("Assist","masterOn")==false and (zh and "辅助已暂停，保留下方选择" or "Paused · selections kept") or "")
        end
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

    -- 模块已在加载清单时登记。共用同一份分组，首次访问才测量和创建控件。
    local index=DFUI.gui.Settings
    local ordered={index:Add("Assist","masterOn",TAB,"即时开关",L["masterOn"],"临时暂停辅助，不改变各项选择")}
    for _,grp in ipairs(GROUPS) do
        grp.members,grp.rows={},{}
        local function register(key,title,desc,dep,line)
            local r=index:Add("Assist",key,TAB,grp.title,title,desc,dep)
            if key=="uiMarkKnown" then r.oldGroup=L.grpUI
            elseif automation[key] or dep=="autoRoll" then r.oldGroup=L.grpAuto end
            -- 同一行的控件共用排序位置，与实际排版后的 top 一致。
            r.listOrder=line or table.getn(ordered)+1
            table.insert(grp.rows,r)
            table.insert(ordered,r)
        end
        for _,key in ipairs(DFUI.Assist.order) do
            if key~="autoBoP" and (automation[key]==grp.prefix or (not automation[key] and string.find(key, "^" .. grp.prefix))) then
                table.insert(grp.members,key)
                local mod=DFUI.Assist.modules[key]
                register(key,(mod and mod.title) or key,mod and mod.desc,"masterOn")
                if key=="uiTargetArrow" then
                    register("targetArrowStyle",L.taStyle,nil,key,table.getn(ordered))
                elseif key=="autoRoll" then
                    local line=table.getn(ordered)+1
                    for qi=table.getn(ROLL_Q),1,-1 do
                        local spec=ROLL_Q[qi]
                        register(spec.key,L.autoRoll.." / "..L[spec.label],L.autoRollDesc,key,line)
                    end
                end
            end
        end
    end

    local function BuildPanel()
        if DFUI.Assist.guiBuilt then return true end
        local Base = DFUI.gui.Base
        if not Base or not Base.scrollChildren then return end
        local panel = Base.scrollChildren[TAB]
        if not panel then return end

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
        index:Bind("Assist","masterOn",master,yPos)
        master:SetPoint("TOPLEFT", panel, "TOPLEFT", 60, -yPos)
        master:SetChecked(DFUI:GetTempDB("Assist", "masterOn") ~= false)
        master:SetScript("OnClick", function()
            local work=DFUI.gui.Base.workspace
            if work and work:GuardChoice("Assist","masterOn",this:GetChecked() and true or false) then return end
            DFUI.Assist:SetEnabled("masterOn", this:GetChecked())
        end)
        paused=T.CreateFont(panel,12,"",DFUI.Typography.orange,"LEFT")
        paused:SetPoint("LEFT",master.label,"RIGHT",16,0)
        yPos = yPos + 36

        -- 各分组
        for gi = 1, table.getn(GROUPS) do
            local grp = GROUPS[gi]

            local members = grp.members
            if table.getn(members) > 0 then
                local catHeight = 44 + table.getn(members) * ROW_H + 10
                local catPanel = CreateCategoryPanel(panel, PANEL_WIDTH, catHeight)
                catPanel:SetPoint("TOP", panel, "TOP", 0, -yPos)

                local heading=T.CreateGroupTitle(catPanel,grp.title,PANEL_INSET)
                if grp.prefix=="quest" then
                    local alt=T.CreateText(catPanel,"note",zh and "按住 Alt 暂停" or "Hold Alt to pause","LEFT")
                    alt:SetPoint("LEFT",heading,"RIGHT",12,0)
                end

                DFUI.gui.SettingsSkin.Divider(catPanel,15,34)

                local iy = 44
                if grp.prefix=="loot" then
                    local link=T.CreateButton(catPanel,zh and "前往拾取绑定设置" or "Bind on pickup settings",220,30)
                    link:SetPoint("TOPLEFT",catPanel,"TOPLEFT",PANEL_INSET,-iy)
                    link:SetScript("OnClick",function() index:Jump(index.entries["Loot.autopickup_bop"]) end)
                    iy=iy+ROW_H+4
                end
                for mi = 1, table.getn(members) do
                    local key = members[mi]
                    local mod = DFUI.Assist.modules[key]
                    local label = (mod and mod.title) or key
                    AddCheckboxRow(catPanel, iy, key, label)
                    index:Bind("Assist",key,checks[key],yPos+iy)
                    local height=index:CheckLayout(index.entries["Assist."..key],PANEL_WIDTH)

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
                        index:Bind("Assist","targetArrowStyle",sb,yPos+iy)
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
                            index:Bind("Assist",spec.key,qb,yPos+buttonY)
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
                                y=y+index:CheckLayout(r,width)
                            end
                        end
                        catPanel:SetHeight(y+10)
                    end
                end
                index:AddTopicCard(TAB,catPanel,grp.title,grp.rows,yPos,12)
                yPos = yPos + catHeight + 12
            end
        end

        DFUI.Assist.RefreshPanel = RefreshPanel
        RefreshPanel()
        panel:SetScript("OnShow", function() RefreshPanel() end)
        -- panel 高度 = 实际内容高度，DFUI 滚动条据此自动覆盖（功能增多自动加长）
        panel:SetHeight(yPos + 40)
        DFUI.Assist.guiBuilt = true
        return true
    end

    index:DeferPanel(TAB,ordered,BuildPanel)
end)
