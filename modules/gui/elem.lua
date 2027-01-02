DFUI:NewDefaults("Gui-elem", {
    enabled = {true},
})

-- A preset is a draft of display values. It never replaces a profile or its roster options.
local function raidPresets(card,parent)
    local S,T=DFUI.gui.Settings,DFUI.tools
    local fields={"compact","width","height","rows","gap","flow","vertical","hidePower","powerSide","powerSize",
        "smartCenter","nameSize","deficit","lowMana"}
    local classic={}
    for _,k in ipairs(fields) do classic[k]=DFUI.defaults.Raid[k][1] end
    local dragon=DFUI.Tweaks.Clone(classic)
    dragon.dragon=true
    -- A visual preset must not reset the player's combat thresholds.
    dragon.deficit,dragon.lowMana=nil,nil
    classic.dragon=false
    classic.width,classic.height,classic.rows,classic.gap,classic.nameSize,classic.powerSize=64,32,10,1,DFUI.Typography.secondary,4
    table.insert(fields,"dragon")
    -- These optional switches are editable during a preview, never reset by a preset.
    table.insert(fields,"headers")
    table.insert(fields,"prediction")
    local healer={compact=false,width=52,height=52,rows=5,gap=2,flow=classic.flow,
        vertical=true,hidePower=true,nameSize=12,deficit=90,lowMana=20}
    local function matches(db,values)
        for k,v in pairs(values) do if db[k]~=v then return false end end
        return true
    end
    local function name(d)
        if d.compact then return "紧凑" end
        if matches(d,healer) then return "治疗方格" end
        if matches(d,dragon) then return "巨龙" end
        if matches(d,classic) then return "经典" end
        return "自定义"
    end
    local function summary(d)
        local w,h,rows=DFUI.Raid:Dimensions(d,d.compact)
        return DFUI.L(name(d)).." "..w.."×"..h.." · "..rows.." "..DFUI.L("人").." · "..DFUI.L(d.vertical and "纵向" or "横向")
    end
    local info=T.CreateText(parent,"note")
    info:SetPoint("TOPLEFT",parent,"TOPLEFT",16,-50)
    local function button(label,fn,tab)
        local b=T.CreateButton(parent,label,116,30,tab)
        b:SetScript("OnClick",fn)
        return b
    end
    local function redraw()
        local p=DFUI.gui.Samples
        if p.shown and p.kind=="Raid" then p:Select("Raid") end
    end
    local quick={}
    card.quick=quick
    local function edit(k,v)
        if card.syncing or card.profile~=DFUI.tempDB.Raid then return end
        if card.draft then
            card.draft[k]=v
            card:PresetStatus()
            redraw()
        else
            S:Shortcut("Raid",k,v)
        end
    end
    for i,key in ipairs({"width","height","gap"}) do
        local k=key
        local spec=DFUI.defaults.Raid[k][3]
        local w=T.CreateIndiSlider(parent,nil,({"宽度","高度","间距"})[i],unpack(spec))
        quick[k]=w
        w:SetPoint("TOPRIGHT",parent,"TOPRIGHT",-61,-78-(i-1)*32)
        w.label:ClearAllPoints()
        w.label:SetPoint("LEFT",parent,"TOPLEFT",17,-90-(i-1)*32)
        w:SetScript("OnValueChanged",function()
            w.updateValueText()
            if not w.isDisabled then edit(k,math.floor(w:GetValue()+.5)) end
        end)
    end
    for i,key in ipairs({"headers","hidePower","prediction"}) do
        local k=key
        local w=T.CreateIndiCheckbox(parent,nil,({"小队标题","资源条","治疗预读"})[i])
        quick[k]=w
        T.CheckboxArea(w,0,88,4)
        w:SetScript("OnClick",function()
            if not w.isDisabled then edit(k,(w:GetChecked() and true or false)~=(k=="hidePower")) end
        end)
    end
    function card:PresetStatus()
        local db=DFUI.tempDB.Raid
        if self.profile~=db then
            self.profile=db
            self.draft,self.undo=nil,nil
        end
        local text=summary(db)
        if self.draft then
            text=text.."  →  |cffffd100"..summary(self.draft).."|r"
            self.apply:Show()
        else self.apply:Hide() end
        local d=self.draft or db
        local selected=name(d)
        local p=DFUI.gui.Samples
        p:MarkRaidChoice(self.dragon,selected=="巨龙")
        p:MarkRaidChoice(self.classic,selected=="经典")
        p:MarkRaidChoice(self.compact,selected=="紧凑")
        p:MarkRaidChoice(self.healer,selected=="治疗方格")
        if self.draft and parent:GetWidth()<500 then text=DFUI.L("预览").." · "..summary(d) end
        info:SetText(DFUI.TruncateToWidth(text,parent:GetWidth()-32,info))
        self.syncing=true
        for k,w in pairs(quick) do
            w.isDisabled=d.compact and (k=="height" or k=="hidePower") or (k=="headers" and d.combineGroups)
            if w.isDisabled then w:Disable() else w:Enable() end
            if w.updateValueText then w:SetValue(w.isDisabled and 12 or d[k])
            elseif k=="hidePower" then w:SetChecked(not d.compact and not d.hidePower)
            else w:SetChecked(d[k]) end
        end
        self.syncing=nil
        self.revert.text:SetText(self.draft and DFUI.L("取消预览") or DFUI.L("撤销预设"))
        if self.draft or self.undo then self.revert:Show() else self.revert:Hide() end
        self.compact.text:SetText(db.compact and DFUI.L("退出紧凑") or DFUI.L("紧凑"))
        if S.base.workspace then
            DFUI.gui.Workspace:Font(self.compact.text,13,self.compact:GetWidth()-12)
            DFUI.gui.Workspace:Font(self.revert.text,13,self.revert:GetWidth()-12)
        end
    end
    local function preview(values)
        card:PresetStatus()
        local d=DFUI.Tweaks.Clone(card.profile)
        for k,v in pairs(values) do d[k]=v end
        card.draft=d
        card:PresetStatus()
        local p=DFUI.gui.Samples
        if not p.shown then p:Toggle() end
        p:Select("Raid")
        S.base:SyncScrollRange(0)
    end
    function card:CommitPreset(values,restore)
        if self.profile~=DFUI.tempDB.Raid or not values then self:PresetStatus() return end
        local before,after={},{}
        self.draft=nil
        self.applying=true
        for _,k in ipairs(fields) do
            local v=values[k]
            if v~=nil and self.profile[k]~=v and (not restore or self.profile[k]==self.undo.after[k]) then
                before[k],after[k]=self.profile[k],v
                S:Write("Raid",k,v)
                S:Sync(S.entries["Raid."..k])
            end
        end
        self.applying=nil
        if restore then self.undo=nil
        elseif next(before) then self.undo={before=before,after=after} end
        S.elements:RefreshDependencies()
        self:PresetStatus()
        redraw()
    end
    card.dragon=button("巨龙",function() preview(dragon) end,true)
    card.classic=button("经典",function() preview(classic) end,true)
    card.compact=button("紧凑",function() preview({compact=not DFUI.tempDB.Raid.compact}) end,true)
    card.healer=button("治疗方格",function() preview(healer) end,true)
    card.custom=button("调整布局",function()
        card.draft=nil
        card:PresetStatus()
        S:Jump(S.entries["Raid.width"])
    end)
    card.apply=button("应用预设",function() card:CommitPreset(card.draft) end)
    card.revert=button("撤销预设",function()
        if card.draft then card.draft=nil card:PresetStatus() redraw()
        elseif card.undo then card:CommitPreset(card.undo.before,true) end
    end)
    function card:PresetWidth(width)
        local step=math.floor((width-26)/3)
        for i,b in ipairs({self.dragon,self.classic,self.compact,self.healer,self.custom,self.apply,self.revert}) do
            local stride=i<=4 and math.floor((width-26)/4) or step
            b:ClearAllPoints()
            b:SetWidth(stride-6)
            if S.base.workspace then DFUI.gui.Workspace:Font(b.text,13,stride-18) end
            b:SetPoint("TOPLEFT",parent,"TOPLEFT",16+(i<=4 and i-1 or i-5)*stride,i<=4 and -12 or -213)
        end
        for i,k in ipairs({"headers","hidePower","prediction"}) do
            quick[k]:ClearAllPoints()
            quick[k]:SetPoint("TOPLEFT",parent,"TOPLEFT",16+(i-1)*step,-181)
        end
        for _,k in ipairs({"width","height","gap"}) do quick[k]:SetWidth(width-148) end
    end
    parent:SetScript("OnHide",function()
        if card.draft then card.draft=nil card:PresetStatus() redraw() end
    end)
end

local function raidRules(panel,y)
    local S,T=DFUI.gui.Settings,DFUI.tools
    local rows={}
    S.raidRules=rows
    local help=T.CreateText(panel,"note","光环名称用 / 分隔，回车保存。勾选缺失时，全部未命中才显示。","LEFT")
    panel.hint=help
    help:SetWidth(354)
    help:SetPoint("TOPLEFT",panel,"TOPLEFT",18,-y-4)
    y=y+60
    for i,title in ipairs({"左上","上方","右上","左侧","右侧","左下","下方","右下"}) do
        local spell,missing,tint="trackSpell"..i,"trackMissing"..i,"trackTint"..i
        local label=T.CreateText(panel,"body",title)
        label:SetPoint("TOPLEFT",panel,"TOPLEFT",18,-y-6)
        local input=T.CreateEditBox(panel,288,28,nil,nil,80)
        input:SetPoint("TOPLEFT",panel,"TOPLEFT",83,-y)
        local function reset() input:SetText(DFUI:GetTempDB("Raid",spell)) end
        input:SetScript("OnEscapePressed",function() reset() input:ClearFocus() end)
        input:SetScript("OnEditFocusLost",reset)
        input:SetScript("OnEnterPressed",function()
            local value=string.gsub(input:GetText(),"^%s*(.-)%s*$","%1")
            if DFUI.Tweaks:CheckValue("Raid",spell,value) then S:Write("Raid",spell,value) end
            reset()
            input:ClearFocus()
        end)
        local cb=T.CreateIndiCheckbox(panel,nil,"缺失")
        cb:SetPoint("TOPLEFT",panel,"TOPLEFT",83,-y-35)
        T.CheckboxArea(cb,0,65,3)
        cb:SetScript("OnClick",function() S:Write("Raid",missing,cb:GetChecked() and true or false) end)
        local color=T.CreateColour(panel,nil,"Raid",tint)
        color:SetWidth(120)
        color:SetPoint("TOPLEFT",panel,"TOPLEFT",184,-y-34)
        rows[i]={y=y,label=label,input=input,missing=cb,color=color,sync=function()
            reset()
            cb:SetChecked(DFUI:GetTempDB("Raid",missing))
            color:RefreshValue(DFUI:GetTempDB("Raid",tint))
        end}
        y=y+68
    end
    return y
end

-- Extras may register after Gui-elem. Resolve the localized keys when the tab opens.
-- Only its own Advanced Options dialog can commit external changes.
local function attachRaidSettings(child, nav, native, extra, panels, gap)
    local S,N,T=DFUI.gui.Settings,DFUI.Tweaks,DFUI.tools
    local card={checks={},pending={},extra=extra,panels=panels,tabs={},presets=native}
    S.raidCard=card
    card.nav=nav
    local master=T.CreateIndiCheckbox(nav,nil,"启用 DFUI 团队框体")
    master:SetPoint("TOPLEFT",nav,"TOPLEFT",17,-13)
    T.CheckboxArea(master,0,235,3)
    card.master=master
    local note=T.CreateText(nav,"note")
    card.note=note
    local function groupState()
        if GetNumRaidMembers and GetNumRaidMembers()>0 then return string.format(DFUI.L("团队 %d 人"),GetNumRaidMembers()) end
        if GetNumPartyMembers and GetNumPartyMembers()>0 then
            return DFUI.tempDB.Raid.partyMode and "小队模式已开启" or "小队模式未开启"
        end
        return DFUI.tempDB.Raid.partyMode and "单人 · 组队后显示" or "单人 · 进团后显示"
    end
    raidPresets(card,native)
    function card:SyncMaster()
        local enabled=DFUI:GetTempDB("Raid","enabled")
        master:SetChecked(enabled)
        local owner,both=N:RaidOwner()
        local loaded=DFUI.Raid.grid~=nil
        local label
        if both then label="Shagu 与 NotGrid 同时启用，DFUI 暂停"
        elseif owner then label=string.format(DFUI.L("%s 接管中，DFUI 仅可预设"),owner)
        elseif loaded~=enabled then label=enabled and "重载后启用 DFUI" or "重载后停用 DFUI"
        elseif enabled then label="DFUI · "..(DFUI.tempDB.Raid.collapsed and DFUI.L("已折叠") or DFUI.L(groupState()))
        else label="团队框体未启用，可先预览" end
        note:SetTextColor(unpack(owner and DFUI.Typography.orange or DFUI.Typography.hint))
        note:SetText(DFUI.TruncateToWidth(DFUI.L(label),nav:GetWidth()-34,note))
    end
    master:SetScript("OnClick",function()
        S:Write("Raid","enabled",master:GetChecked() and true or false,true)
        S:Sync(S.entries["Raid.enabled"])
    end)
    local function subscribe()
        nav:RegisterEvent("RAID_ROSTER_UPDATE")
        nav:RegisterEvent("PARTY_MEMBERS_CHANGED")
    end
    nav:SetScript("OnEvent",function() if nav:IsVisible() then card:SyncMaster() end end)
    nav:SetScript("OnShow",function() subscribe() card:SyncMaster() end)
    nav:SetScript("OnHide",function()
        nav:UnregisterEvent("RAID_ROSTER_UPDATE")
        nav:UnregisterEvent("PARTY_MEMBERS_CHANGED")
    end)
    if nav:IsVisible() then subscribe() end

    local hint=T.CreateText(extra,"note")
    hint:SetPoint("BOTTOMLEFT",extra,"BOTTOMLEFT",17,52)
    local reset=T.CreateButton(extra,"撤销勾选",115,29)
    local review=T.CreateButton(extra,"前往确认",130,29)
    card.reset,card.review,card.hint=reset,review,hint
    review:SetPoint("BOTTOMRIGHT",extra,"BOTTOMRIGHT",-15,12)
    reset:SetPoint("RIGHT",review,"LEFT",-8,0)
    for index,id in ipairs({50,58,51,59,52,53,54,55,56,57}) do
        local src=N.sources[id]
        local cb=T.CreateIndiCheckbox(extra,nil,src[2])
        cb.id=id
        cb:SetPoint("TOPLEFT",extra,"TOPLEFT",17,-50-(index-1)*26)
        cb.label:SetText(DFUI.TruncateToWidth(DFUI.L(src[2]),332,cb.label))
        T.CheckboxArea(cb,0,340,2)
        cb:SetScript("OnClick",function()
            local val=this:GetChecked() and 1 or 0
            card.pending[this.id]=val~=this.saved and val or nil
            card:Refresh()
        end)
        cb:SetScript("OnEnter",function()
            GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.L(this.title or src[2]))
            if this.description then GameTooltip:AddLine(DFUI.L(this.description),1,1,1,1) end
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave",function() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end)
        card.checks[id]=cb
    end

    -- Only the selected section contributes to the scroll range. Search uses the
    -- same panel offsets, even while another section is visible.
    local common,auras,shagu="小队与交互","八向光环","Shagu"
    local top=10+nav:GetHeight()+gap
    panels[shagu]=extra
    for name,panel in pairs(panels) do
        local y=top
        if name==common then y=y+native:GetHeight()+gap end
        panel.pageTop=y
    end
    for _,r in pairs(S.entries) do
        if r.raidPage then r.top=r.top+panels[r.raidPage].pageTop end
    end
    local manage=panels.manage
    local steps={}
    local details=T.HelpButton(manage)
    details:SetPoint("TOPRIGHT",manage,"TOPRIGHT",-14,-10)
    for i=1,4 do
        local line=T.CreateText(manage,"body","","LEFT")
        line:SetPoint("TOPLEFT",manage,"TOPLEFT",18,-53-(i-1)*58)
        steps[i]=line
    end
    local function action(parent,label,fn)
        local b=T.CreateButton(parent,label,145,30,parent==nav)
        b:SetScript("OnClick",fn)
        return b
    end
    local function link(page,label)
        card.tabs[page]=action(nav,label,function() card:Select(page) end)
        card.tabs[page].routeLabel=label
    end
    link(common,"常用")
    link("团队布局","布局")
    link("团队指示器","状态")
    link(auras,"光环")
    link("团队交互","交互")
    link(shagu,"Shagu 设置")
    link("manage","管理框架")
    card.tabs.more=action(nav,"更多设置",function() card:Select("团队布局") end)
    local function preview(mode)
        local p=DFUI.gui.Samples
        if not p.shown then p:Toggle() end
        p:Select("Raid",mode)
    end
    card.tabs.try=action(nav,"试用 DFUI",function() card:Select(common) preview(3) end)
    card.importGrid=action(manage,"NotGrid 迁移",function()
        local plan,reason=N:GridPreview()
        if plan then N:ShowMigration(plan) else steps[4]:SetText(reason) end
    end)
    card.importGrid:SetPoint("BOTTOMLEFT",manage,"BOTTOMLEFT",18,20)
    card.importShagu=action(manage,"Shagu 全部迁移",function() N:ShowMigration(N:Preview()) end)
    card.importShagu:SetPoint("BOTTOMRIGHT",manage,"BOTTOMRIGHT",-18,20)
    local basic=panels[common]
    local fullHeight=basic:GetHeight()
    function card:Columns(docked,room)
        local width=room and room-20 or docked and 396 or 800
        if self.width==width then return end
        self.width=width
        local x=(room or docked) and 10 or 25
        child:SetWidth(room or (docked and 406 or 800))
        local function place(panel,y)
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT",child,"TOPLEFT",x,-y)
            panel:SetWidth(width)
            if room and panel.heading then
                panel.heading:SetTextColor(unpack(DFUI.Typography.white))
                panel.heading:ClearAllPoints()
                panel.heading:SetPoint("TOPLEFT",panel,"TOPLEFT",7,-10)
                panel.rule:ClearAllPoints()
                panel.rule:SetPoint("TOPLEFT",panel,"TOPLEFT",6,0)
                panel.rule:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-6,0)
            end
        end
        place(nav,10)
        place(native,top)
        self:PresetWidth(width)
        for _,panel in pairs(panels) do place(panel,panel.pageTop) end
        for _,r in pairs(S.entries) do
            if r.raidPage and DFUI.defaults.Raid[r.k][2]=="checkbox" then
                local w=r.widget
                if w.SetHitRectInsets then w:SetHitRectInsets(55-width,-10,-2,-2) end
                w.areaGlow:ClearAllPoints()
                w.areaGlow:SetPoint("LEFT",w,"LEFT",55-width,0)
                w.areaGlow:SetWidth(width-25)
            end
        end
        for _,line in ipairs(steps) do line:SetWidth(width-36) end
        local editor=panels[auras].editor
        editor:SetWidth(width)
        editor.hint:SetWidth(width-36)
        local column=room and 152 or 83
        for _,row in ipairs(S.raidRules) do
            row.input:SetWidth(width-column-25)
            local y=-row.y
            row.input:ClearAllPoints()
            row.input:SetPoint("TOPLEFT",editor,"TOPLEFT",column,y)
            row.missing:ClearAllPoints()
            row.missing:SetPoint("TOPLEFT",editor,"TOPLEFT",column,y-35)
            row.color:ClearAllPoints()
            row.color:SetPoint("TOPLEFT",editor,"TOPLEFT",column+(room and 184 or 101),y-34)
            if room then
                local work=DFUI.gui.Workspace
                work:Field(row.input)
                work:Font(row.label,13,column-26)
                work:Font(row.missing.label,13,150)
                DFUI.gui.SettingsSkin.FitCheckArea(row.missing,156,3)
            end
        end
        self:SyncMaster()
        self:PresetStatus()
        if self.page then self:Layout() end
    end
    child.layoutSettings=function(width,work)
        card:Columns(false,width)
        work:Font(master.label,13,width-86)
        DFUI.gui.SettingsSkin.FitCheckArea(master,width-80,3)
        for id,cb in pairs(card.checks) do
            cb.label:SetText(DFUI.L(N.sources[id][2]))
            work:Font(cb.label,13,card.width-60)
            DFUI.gui.SettingsSkin.FitCheckArea(cb,card.width-54,2)
        end
        for _,k in ipairs({"width","height","gap"}) do
            local slider=card.quick[k]
            slider:SetWidth(card.width-200)
            work:Font(slider.label,13,114)
        end
        for _,k in ipairs({"headers","hidePower","prediction"}) do
            local cb=card.quick[k]
            work:Font(cb.label,13,math.floor((card.width-26)/3)-32)
            DFUI.gui.SettingsSkin.FitCheckArea(cb,math.floor((card.width-26)/3)-26,4)
        end
        card:Refresh()
    end
    function card:Layout()
        local page=self.page
        local aura=panels[auras]
        if DFUI:GetTempDB("Raid","tracking") then
            aura.editor:Show()
            aura:SetHeight(aura.short+aura.editor:GetHeight())
        else
            aura.editor:Hide()
            aura:SetHeight(aura.short)
        end
        local pet=S.entries["Raid.pets"]
        if self.revealPet or DFUI.tempDB.Raid.partyMode then
            pet.widget:Show() pet.desc:Show()
            if pet.reason and pet.widget.isDisabled then pet.reason:Show() end
            basic:SetHeight(fullHeight)
        else
            pet.widget:Hide() pet.desc:Hide()
            if pet.reason then pet.reason:Hide() end
            basic:SetHeight(fullHeight-pet.rowHeight)
        end
        note:ClearAllPoints()
        local buttons
        if page==common then
            native:Show()
            master:Show()
            note:SetPoint("TOPLEFT",nav,"TOPLEFT",17,-40)
            buttons={"more"}
            if self.managed then table.insert(buttons,"manage") end
        else
            native:Hide()
            master:Hide()
            note:SetPoint("TOPLEFT",nav,"TOPLEFT",17,-24)
            if page==shagu then buttons={"try","manage"}
            elseif page=="manage" then
                buttons={"try"}
                if self.available then table.insert(buttons,shagu) end
            else buttons={common,"团队布局","团队指示器",auras,"团队交互"} end
        end
        for _,button in pairs(self.tabs) do button:Hide() end
        local width=math.floor((nav:GetWidth()-26)/table.getn(buttons))-6
        for i,key in ipairs(buttons) do
            local b=self.tabs[key]
            b:ClearAllPoints()
            b:SetWidth(width)
            b:SetPoint("TOPLEFT",nav,"TOPLEFT",16+(i-1)*(width+6),-65)
            DFUI.gui.Samples:MarkRaidChoice(b,key==page)
            DFUI.gui.Workspace:Font(b.text,13,width-12)
            b:Show()
        end
        for key,panel in pairs(panels) do
            if key==page then panel:Show() else panel:Hide() end
        end
        local panel=panels[page]
        child:SetHeight(panel.pageTop+panel:GetHeight()+18)
    end
    function card:Select(page,key)
        T.CloseDropDown()
        S:Dismiss()
        self.page,self.revealPet=page,key=="pets"
        self:Layout()
        S.base.scrollFrame:UpdateScrollChildRect()
        S.base:SyncScrollRange(0)
    end
    function card:Provider(available)
        local owner,both=N:RaidOwner()
        local grid=owner=="NotGrid" or both or (type(NotGridOptions)=="table" and next(NotGridOptions)~=nil)
        self.managed=owner or available or grid
        if not self.page or self.owner~=owner or self.available~=available or self.grid~=grid then
            self.owner,self.available,self.grid=owner,available,grid
            self.page=(both or owner=="NotGrid") and "manage" or
                (available and owner=="ShaguTweaks-extras" and shagu or common)
            self.revealPet=nil
            S.base.scrollPositions[5]=0
        end
        if both then
            steps[1]:SetText(DFUI.L("请只保留一套团队框体，完成后重载。"))
            steps[2]:SetText(DFUI.L("保留 NotGrid　关闭 Shagu 的团队框体和紧凑布局。"))
            steps[3]:SetText(DFUI.L("保留 Shagu　从插件列表停用 NotGrid。"))
            steps[4]:SetText(DFUI.L("改用 DFUI　关闭上述两套框架，并勾选 DFUI 主开关。"))
        else
            steps[1]:SetText(owner=="NotGrid" and DFUI.L("NotGrid 接管中，输入 /ng 调整外部设置。") or DFUI.L("切换团队框体"))
            steps[2]:SetText(DFUI.L("试用 DFUI 只打开预览。正式使用请勾选 DFUI 主开关。"))
            if owner=="NotGrid" then steps[3]:SetText(DFUI.L("在插件列表停用 NotGrid，保持 Shagu 团队框体关闭，再重载。"))
            elseif available then steps[3]:SetText(DFUI.L("关闭 Shagu 的团队框体和紧凑布局，在高级选项中确认并重载。"))
            else steps[3]:SetText(DFUI.L("未检测到活动的外部框架，可读取当前角色的 NotGrid 设置。")) end
            steps[4]:SetText(available and DFUI.L("Shagu 迁移包含其他模块，请核对选择。") or DFUI.L("NotGrid 仅支持另存，保留当前档案。"))
        end
        details:SetHelp(DFUI.L("切换团队框体"),steps[2]:GetText().."\n"..steps[3]:GetText().."\n"..steps[4]:GetText())
        steps[2]:Hide() steps[3]:Hide()
        steps[4]:ClearAllPoints()
        steps[4]:SetPoint("TOPLEFT",manage,"TOPLEFT",18,-99)
        steps[4]:SetText(both and DFUI.L("先停用重复的团队框体，再选择接管方。") or steps[4]:GetText())
        if grid then card.importGrid:Show() else card.importGrid:Hide() end
        if available then card.importShagu:Show() else card.importShagu:Hide() end
        self:Layout()
    end

    function card:Refresh()
        self:SyncMaster()
        self:PresetStatus()
        for _,row in ipairs(S.raidRules) do row.sync() end
        local cfg=ShaguTweaks_config
        if type(cfg)~="table" or not N:Title(N.sources[50]) then
            self.pending={}
            self:Provider(false)
            return
        end
        self:Provider(true)
        local canEdit=AdvancedSettingsGUI and AdvancedSettingsGUI.okay and AdvancedSettingsGUI.load
        local count=0
        for id,cb in pairs(self.checks) do
            local title,mod=N:Title(N.sources[id])
            local value=title and cfg[title]
            if cb.title~=title or cb.saved~=value then self.pending[id]=nil end
            cb.title,cb.saved=title,value
            cb.description=type(mod)=="table" and mod.description
            cb:SetChecked((self.pending[id] or value)==1)
            if canEdit and (value==1 or value==0) then cb:Enable() else cb:Disable() end
            if self.pending[id] then
                count=count+1
                cb.label:SetTextColor(unpack(DFUI.Typography.blue))
            end
        end
        local owner,both=N:RaidOwner()
        self.tabs[shagu].text:SetText(count>0 and DFUI.L("Shagu 设置").." *" or DFUI.L("Shagu 设置"))
        self.tabs.manage.text:SetText(count>0 and DFUI.L("管理框架").." *" or DFUI.L("管理框架"))
        if count>0 then reset:Show() reset:Enable() review:Show()
        else reset:Hide() reset:Disable() review:Hide() end
        local invalid=not self.checks[50]:GetChecked() and self.checks[58]:GetChecked()
        local duplicate=(both or owner=="NotGrid") and self.checks[50]:GetChecked()
        if count>0 and canEdit and not invalid and not duplicate then review:Enable() else review:Disable() end
        if not canEdit then hint:SetText(DFUI.L("外部设置仅供查看，请在高级选项中修改。"))
        elseif invalid then hint:SetText(DFUI.L("关闭团队框体时，请同时取消紧凑布局。"))
        elseif duplicate then hint:SetText(DFUI.L("请关闭 Shagu 团队框体，或先停用 NotGrid。"))
        elseif count>0 then hint:SetText(string.format(DFUI.L("已改 %d 项，请确认后保存并重载。"),count))
        elseif not self.checks[50]:GetChecked() then hint:SetText(DFUI.L("Shagu 已关闭，子选项已保留。"))
        else hint:SetText(DFUI.L("修改后需在 Shagu 高级选项中确认。")) end
        DFUI.gui.Workspace:Font(hint,12,extra:GetWidth()-34)
    end
    reset:SetScript("OnClick",function() card.pending={} card:Refresh() end)
    review:SetScript("OnClick",function()
        local gui=AdvancedSettingsGUI
        if not gui or not gui.okay or not gui.load or not next(card.pending) then return end
        if gui:IsShown() then hint:SetText(DFUI.L("请先完成已打开的高级选项。")) return end
        gui:Show()
        -- Validate the whole selection before changing the native dialog's draft.
        for id in pairs(card.pending) do
            local cb=card.checks[id]
            local button=gui.entries and gui.entries[cb.title]
            if not button or not button.Click or (button:GetChecked() and 1 or 0)~=cb.saved then
                hint:SetText(DFUI.L("高级选项已变化，请重新核对。"))
                return
            end
        end
        for id in pairs(card.pending) do gui.entries[card.checks[id].title]:Click() end
        local group=gui.entries[card.checks[50].title]:GetParent()
        local scroll=gui.scrollframe
        if scroll and scroll:IsShown() and group:GetTop() and gui.container:GetTop() then
            scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),gui.container:GetTop()-group:GetTop()-24)))
        end
        card.pending={}
        card:Refresh()
        S.base.mainFrame:Hide()
        S.base.titleFrame:Hide()
    end)
    card:Columns(false)
    card:Refresh()
end

DFUI:NewMod("Gui-elem", 3, function()

    local pairs = pairs
    local ipairs = ipairs
    local table = table
    local string = string
    local type = type
    local tonumber = tonumber

    local Base = DFUI.gui.Base
    local S = DFUI.gui.Settings
    local Setup = {

        metadata = {},
        controls = {},
        headers = {},
        tabPositions = {},

        DESCRIPTION_FONT_SIZE = DFUI.Typography.style.body.size,
        EXTRA_DESCRIPTION_FONT_SIZE = DFUI.Typography.style.note.size,

        moduleMapping = {
            ["Raid"] = {5, 1},
            ["Dispel"] = {14, 10},
            ["Items"] = {8, 2},
            ["TargetCast"] = {9, 2},
            ["Nameplates"] = {9, 3},
            ["MacroTools"] = {11, 27},
            ["Bars"]    = {7, 1},
            ["RangeIndicator"]    = {7, 2},
            ["Cooldowns"] = {7, 3},
            ["ComboPoints"] = {7, 5},
            ["PersonalResource"] = {7, 6},
            ["Bags"]    = {8, 1},
            ["Cast"]    = {9, 1},
            ["Chat"]    = {10, 1},
            ["GUI-Dragonflight"]   = {11, 1},
            ["Errors"]      = {11, 2},
            ["Tooltip"]      = {11, 3},
            ["Ui"]      = {11, 4},
            ["ItemCompare"] = {11, 5},
            ["Character"] = {11, 6},
            ["Bank"]    = {11, 7},
            ["Merchant"] = {11, 8},
            ["QuestDialog"] = {11, 9},
            ["Gossip"]  = {11, 10},
            ["QuestLog"] = {11, 11},
            ["Social"]  = {11, 12},
            ["Mail"]    = {11, 13},
            ["Trade"]   = {11, 14},
            ["Trainer"] = {11, 15},
            ["DressUp"] = {11, 16},
            ["Help"]    = {11, 17},
            ["Scrollbar"] = {11, 18},
            ["OpenMail"] = {11, 19},
            ["Inspect"] = {11, 20},
            ["Macros"] = {11, 21},
            ["SpellBook"] = {11, 22},
            ["KeyBinding"] = {11, 23},
            ["TradeSkill"] = {11, 24},
            ["ItemText"] = {11, 25},
            ["Loot"]    = {11, 26},
            ["Micro"]   = {12, 1},
            ["Collector"] = {13, 1},
            ["Map"]     = {13, 2},
            ["WorldMap"] = {13, 3},
            ["Player"]  = {14, 1},
            ["PVPIcon"]  = {14, 2},
            ["Target"]  = {14, 3},
            ["Mini"]    = {14, 4},
            ["Colors"]  = {14, 5},
            ["Auras"]   = {14, 6},
            ["Focus"]   = {14, 7},
            ["HealPredict"] = {14, 8},
            ["Shield"]  = {14, 9},
            ["Xprep"]   = {15, 1},
        },

        -- 分类显示位置覆盖：将某模块的特定分类渲染到另一个模块的 tab 位置
        -- 格式: ["源模块名.分类名"] = {"目标模块名", 显示顺序}
        categoryOverride = {
            ["Ui.姓名板显隐"] = {"Nameplates", 1},
            ["Merchant.物品与商人"] = {"Items", 4},
            ["TradeSkill.专业技能"] = {"Items", 5},
            ["Auras.玩家"]  = {"Player", 6},
            ["Auras.目标"]  = {"Target", 6},
            ["Auras.宠物"]  = {"Mini", 6},
            ["Auras.队伍"]  = {"Mini", 7},
        },
    }

    -- Group related controls for browsing without changing defaults or saved keys.
    local displayGroups={
        ["Micro.switchColor"]="外观",
        ["Bars.macroShow"]="宏文字",["Bars.macroScale"]="宏文字",["Bars.macroX"]="宏文字",
        ["Bars.macroY"]="宏文字",["Bars.macroColour"]="宏文字",
        ["Chat.chatURLDetect"]="网址与链接",["Chat.chatURLColor"]="网址与链接",["Chat.richLinks"]="网址与链接",
        ["Chat.outline"]="聊天增强",["Chat.playerColors"]="聊天增强",["Chat.blizzardButtons"]="外观",
        ["Cast.barWidth"]="尺寸与方向",["Cast.barHeight"]="尺寸与方向",["Cast.setFillDirection"]="尺寸与方向",
        ["Items.bagSearch"]="背包与银行", ["Items.qualityBorders"]="背包与银行",
        ["Items.bagRightClick"]="交易与商人", ["Items.sellJunkButton"]="交易与商人",
        ["Items.vendorPrice"]="物品提示", ["Items.itemDetails"]="物品提示",
        ["Items.stockDetails"]="物品提示", ["Items.professionDetails"]="物品提示",
        ["Ui.hideErrorMessage"]="错误与警报", ["Ui.lowHpWarn"]="错误与警报", ["Ui.controlWarn"]="错误与警报",
        ["Ui.lowHpThreshold"]="错误与警报", ["Ui.cameraDistanceFactor"]="镜头距离",
        ["Mini.partyFrameScale"]="队伍文字", ["Mini.petFrameScale"]="宠物文字",
        ["Mini.totFrameScale"]="目标的目标文字",
    }

    function Setup:MetaData()

        for moduleName, defaults in pairs(DFUI.defaults) do
            for elementName, valueTable in pairs(defaults) do
                if elementName ~= "enabled" and table.getn(valueTable) > 1 then

                    local typeMeta = valueTable[3]
                    if valueTable[2] == "slider" and type(typeMeta) == "table" then
                        typeMeta = {
                            min = typeMeta[1],
                            max = typeMeta[2],
                            step = typeMeta[3]
                        }
                    elseif valueTable[2] == "dropdown" and type(typeMeta) == "table" then
                        typeMeta = {
                            items = typeMeta
                        }
                    end

                    self.metadata[moduleName .. "." .. elementName] = {
                        elementType = valueTable[2],
                        elementTypeMeta = typeMeta,
                        dependency = valueTable[4],
                        category = displayGroups[moduleName.."."..elementName] or valueTable[5],
                        categoryIndex = valueTable[6],
                        description = valueTable[7],
                        extraDescription = valueTable[8],
                        status = valueTable[9]
                    }
                    local dest=self.categoryOverride[moduleName.."."..(valueTable[5] or "")]
                    local map=self.moduleMapping[dest and dest[1] or moduleName]
                    if map then
                        local record=S:Add(moduleName,elementName,map[1],valueTable[5],valueTable[7],valueTable[8],valueTable[4])
                        self.metadata[record.id].description=record.title
                        if moduleName=="Loot" and S.lootChoices[elementName] then
                            self.metadata[record.id].elementType="dropdown"
                            self.metadata[record.id].elementTypeMeta={items=S.lootChoices[elementName]}
                        end
                    end
                end
            end
        end

    end

    function Setup:Elements()

        -- group elements by module and category
        local moduleElements = {}
        local moduleCategories = {}

        -- process each module directly from dfui.defaults
        for moduleName, defaults in pairs(DFUI.defaults) do
            if self.moduleMapping[moduleName] then
                local enabledValue = DFUI.tempDB[moduleName] and DFUI.tempDB[moduleName].enabled
                if enabledValue == true or moduleName=="Raid" or moduleName=="Loot" then
                local tabIndex = self.moduleMapping[moduleName][1]

                if not moduleElements[moduleName] then
                    moduleElements[moduleName] = {}
                    moduleCategories[moduleName] = {}
                end

                for elementName, valueTable in pairs(defaults) do
                    if elementName ~= "enabled" and table.getn(valueTable) > 1 then
                        local metaKey = moduleName .. "." .. elementName
                        local data = self.metadata[metaKey]

                        if data and (moduleName~="Loot" or enabledValue or S.lootChoices[elementName]) then
                            -- 检查分类覆盖：是否需要将此分类渲染到其他模块下
                            local overrideKey = moduleName .. "." .. (data.category or "default")
                            local override = self.categoryOverride and self.categoryOverride[overrideKey]

                            local renderModule = moduleName
                            local renderTab = tabIndex
                            local renderCatIndex = data.categoryIndex or 1

                            if override then
                                renderModule = override[1]
                                renderCatIndex = override[2]
                                if self.moduleMapping[renderModule] then
                                    renderTab = self.moduleMapping[renderModule][1]
                                end
                                -- 确保目标模块的容器存在
                                if not moduleElements[renderModule] then
                                    moduleElements[renderModule] = {}
                                    moduleCategories[renderModule] = {}
                                end
                            end

                            if data.category then
                                local categoryKey = renderTab .. "_" .. renderModule .. "_" .. data.category
                                if not moduleCategories[renderModule][categoryKey] then
                                    moduleCategories[renderModule][categoryKey] = {
                                        category = data.category,
                                        tabIndex = renderTab,
                                        categoryIndex = renderCatIndex
                                    }
                                end
                            end

                            if data.elementType == "checkbox" or data.elementType == "slider" or data.elementType == "dropdown" or data.elementType == "colour" then
                                local categoryKey = renderTab .. "_" .. renderModule .. "_" .. (data.category or "default")

                                if not moduleElements[renderModule][categoryKey] then
                                    moduleElements[renderModule][categoryKey] = {}
                                end

                                table.insert(moduleElements[renderModule][categoryKey], {
                                    name = elementName,
                                    data = data,
                                    module = moduleName,
                                    tabIndex = renderTab
                                })
                            end
                        end
                    end
                end
                end
            end
        end

        -- create sorted list of modules by their order
        local sortedModules = {}
        for moduleName, moduleData in pairs(self.moduleMapping) do
            if moduleElements[moduleName] then
                table.insert(sortedModules, {
                    name = moduleName,
                    order = moduleData[2] -- second value is the order
                })
            end
        end
        table.sort(sortedModules, function(a, b)
            return a.order < b.order
        end)

        -- module display names for tab 14 (unit frames) module headers
        local moduleDisplayNames = {
            ["Player"]  = "玩家框体",
            ["PVPIcon"] = "PvP 图标",
            ["Target"]  = "目标框体",
            ["Mini"]    = "小型框体",
            ["Colors"]  = "配色设置",
            ["Auras"]   = "光环设置",
            ["Focus"]   = "焦点框体",
            ["HealPredict"] = "治疗预读",
            ["Shield"]  = "护盾吸收",
            ["Dispel"]  = "驱散助手",
            ["Bars"]    = "动作条",
            ["RangeIndicator"] = "距离指示器",
            ["Cooldowns"] = "冷却数字",
        }

        local barHeadings={
            ["文字设置"]="快捷键与共用字体",["宏文字"]="宏名称",["多功能条 1"]="左下动作条",["多功能条 2"]="右下动作条",
            ["多功能条 3"]="右侧动作条 2",["多功能条 4"]="右侧动作条",["变形条"]="姿态条"}
        -- card panel constants (matching superwow.lua / mods.lua style)
        local PANEL_WIDTH = 800
        local PANEL_INSET = 15
        local PANEL_GAP = 4
        local HEADER_AREA = 43
        local ITEM_SPACING = 39  -- per element row
        local PANEL_PAD = 4

        -- SharedXML positions controls 80 units left of the list center.
        -- Reserve enough label space on pages sharing the view with a sample.
        local function controlColumn(width)
            local minimum=math.min(234,47+13*DFUI.tools.ScaledSize(self.DESCRIPTION_FONT_SIZE))
            return math.max(minimum,math.floor(width/2)-80)
        end
        local fullColumn=controlColumn(PANEL_WIDTH)

        local CreateCategoryPanel = DFUI.gui.SettingsSkin.Group

        local function AddPanelHeader(panel,title)
            local heading=DFUI.tools.CreateGroupTitle(panel,title,0)
            panel.heading=heading
            local line=DFUI.gui.SettingsSkin.Divider(panel,PANEL_INSET,20)
            panel.rule=line
            line:ClearAllPoints()
            line:SetPoint("LEFT",heading,"RIGHT",14,0)
            line:SetPoint("RIGHT",panel,"RIGHT",-PANEL_INSET,0)
        end

        -- Existing profiles contain explicit sizes. Let each frame opt in separately.
        local function addSizePreset(panel, mod)
            local keys = {"healthSize", "nameSize", "manaSize", "levelSize"}
            local sizes = DFUI.Typography.unit
            local before,owner
            local button = DFUI.tools.CreateButton(panel, "推荐字号", 128, 28)
            panel.sizePreset = button
            panel.rule:SetPoint("RIGHT",button,"LEFT",-12,0)
            self.sizeButtons=self.sizeButtons or {}
            self.sizeButtons[mod]=button
            button:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -8)
            button:SetScript("OnEnter", function()
                GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
                GameTooltip:SetText((mod=="Player" and DFUI.L("玩家") or DFUI.L("目标"))..DFUI.L("文字"))
                GameTooltip:AddLine(string.format(DFUI.L("生命 %d    姓名 %d    法力 %d    等级 %d"),
                    sizes.healthSize, sizes.nameSize, sizes.manaSize, sizes.levelSize), 1, 1, 1)
                GameTooltip:AddLine(DFUI.L("可撤销本次应用，保留之后手动调整的字号。"))
                GameTooltip:Show()
            end)
            button:SetScript("OnLeave", function() GameTooltip:Hide() end)
            button:SetScript("OnClick", function()
                local work=S.base and S.base.workspace
                if work then work:Invalidate() work.batch=true end
                local undo = owner==DFUI.tempDB and before
                before,owner = nil,DFUI.tempDB
                for _, key in ipairs(keys) do
                    local current = DFUI:GetTempDB(mod, key)
                    if undo then
                        if undo[key] and current == sizes[key] then S:Shortcut(mod, key, undo[key]) end
                    elseif current ~= sizes[key] then
                        before = before or {}
                        before[key] = current
                        S:Shortcut(mod, key, sizes[key])
                    end
                end
                if work then work.batch=nil end
                button.text:SetText(before and DFUI.L("撤销推荐") or DFUI.L("推荐字号"))
            end)
        end

        -- Leave a separate control column. FontString auto-wraps within the text column.
        local function description(panel, text, size, top, width)
            local fs = DFUI.tools.CreateFont(panel, size, text, nil, "LEFT")
            fs:SetWidth(width or 510)
            fs:SetJustifyH("LEFT")
            fs:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_INSET, -top)
            local h = fs:GetHeight() or 0
            return fs, math.max(h, DFUI.tools.ScaledSize(size) + 3)
        end

        local function rowLabel(r)
            local text=DFUI.L(r.short) or S:Title(r)
            local status=r.status
            if r.m=="Loot" and S.lootChoices[r.k] then
                status=S:LootStatus(r.k)
            elseif r.id=="Shield.shieldShowText" then
                if r.widget then status=S:LocalReason(r) end
            elseif r.id=="ItemCompare.enableItemCompare" and not DFUI:GetTempDB("ItemCompare","enableItemCompare") then
                status="已关闭 · 子项保留原值"
            elseif r.id=="Raid.height" or r.id=="Raid.rows" then
                if DFUI:GetTempDB("Raid","compact") then status=r.k=="height" and "固定 12" or "固定 40" end
            end
            if status and not r.icon then text=text.."  |cffffd46b"..DFUI.L(status).."|r" end
            if r.tab~=5 and not Base.workspace then
                local owner=S:Conflict(r)
                if owner then text=text.."  |cffff9933"..owner.."|r" end
            end
            return text
        end
        self.rowLabel=rowLabel

        local function addRow(panel, element, y, top)
            local m, key, data = element.module, element.name, element.data
            local kind, spec = data.elementType, data.elementTypeMeta
            local raid=m=="Raid"
            local stacked=raid and kind~="checkbox" and
                (key=="height" or key=="rows" or key=="rangeAlpha" or key=="lowMana" or key=="deficit")
            local col=raid and (stacked and 364 or kind=="checkbox" and 326 or 158) or fullColumn-PANEL_INSET-12
            local r=S.entries[m.."."..key]
            local desc,lines=description(panel,rowLabel(r),self.DESCRIPTION_FONT_SIZE,y+5,col-(r.icon and 24 or 0))
            if r.icon then
                S:InlineHelp(r,panel,desc,col-24)
                if r.status then
                    local t=DFUI.tools.CreateFont(panel,self.EXTRA_DESCRIPTION_FONT_SIZE,DFUI.L(r.status),DFUI.Typography.orange,"LEFT")
                    r.caption=t
                    t:SetPoint("LEFT",r.help,"RIGHT",2,0)
                end
            end
            local height = math.max(m=="Raid" and 38 or ITEM_SPACING, lines + 16)
            local controlY=y
            if stacked then controlY=y+lines+8 height=lines+44 end
            local widget
            if kind == "checkbox" then
                widget = DFUI.tools.CreateCheckbox(panel, nil, m, key)
                if raid then DFUI.gui.SettingsSkin.AnchorControl(widget,panel,"TOPRIGHT",-20,-y-4) end
                -- Expand the hit area over the description, not into adjacent rows.
                DFUI.tools.CheckboxArea(widget,raid and 340 or 0,raid and 10 or 0,2)
            elseif kind == "dropdown" then
                widget = DFUI.tools.CreateDropDown(panel, nil, m, key, spec.items, false, 30, raid and 196 or 230)
                if raid then DFUI.gui.SettingsSkin.AnchorControl(widget,panel,"TOPRIGHT",-18,-controlY) end
            elseif kind == "slider" or kind == "colour" then
                if kind == "slider" then
                    widget = DFUI.tools.CreateSlider(panel, nil, m, key, spec.min, spec.max, spec.step)
                else
                    widget = DFUI.tools.CreateColour(panel, nil, m, key)
                end
                if raid then DFUI.gui.SettingsSkin.AnchorControl(widget,panel,"TOPRIGHT",-72,-controlY-3) end
            else
                return height
            end
            if r.icon and kind=="checkbox" then widget.dfInline=true end
            if not raid then
                DFUI.gui.SettingsSkin.PlaceControl(panel,widget,kind,fullColumn,y,height)
            end
            S:Bind(m,key,widget,top+y,desc,height)
            S:BindSettingTip(widget,r)
            self.controls[m.."."..key] = {module=m, key=key, widget=widget, data=data, desc=desc}
            return height
        end

        function self:ResizeCard(card,narrow,folded)
            local panel=card.panel
            local width=narrow and 475 or folded and 608 or PANEL_WIDTH
            panel:SetWidth(width)
            local column=controlColumn(width)
            local y=HEADER_AREA
            for _,r in ipairs(card.rows) do
                local row=self.controls[r.id]
                r.helpDirty=nil
                local kind=row.data.elementType
                local dep=row.data.dependency
                local parent=dep and self.controls[row.module.."."..dep]
                local inset=PANEL_INSET
                if parent and parent.widget:GetParent()==panel then inset=inset+15 end
                r.labelIndent=inset-PANEL_INSET
                local col=column-inset-12
                local function place(fs,top,size)
                    fs:ClearAllPoints()
                    fs:SetPoint("TOPLEFT",panel,"TOPLEFT",inset,-top)
                    fs:SetWidth(col)
                    return math.max(fs:GetHeight() or 0,DFUI.tools.ScaledSize(size)+3)
                end
                local size=self.DESCRIPTION_FONT_SIZE
                row.desc:SetFont(DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(size),"")
                local lines=place(row.desc,y+5,size)
                if r.icon then
                    row.desc:SetWidth(col-24)
                    lines=math.max(row.desc:GetHeight() or 0,DFUI.tools.ScaledSize(size)+3)
                    local used=S:InlineHelp(r,panel,row.desc,col-24)
                    local t=r.caption
                    if t then
                        t:SetJustifyH("LEFT")
                        t:ClearAllPoints()
                        if used+4+DFUI.MeasureWidth(DFUI.L(r.status),t)>col then
                            lines=lines+4+place(t,y+lines+9,self.EXTRA_DESCRIPTION_FONT_SIZE)
                        else
                            t:SetWidth(col-used-2)
                            t:SetPoint("LEFT",r.help,"RIGHT",2,0)
                        end
                    end
                end
                local w=r.widget
                r.cardOffset,r.rowHeight=y,math.max(ITEM_SPACING,lines+16)
                DFUI.gui.SettingsSkin.PlaceControl(panel,w,kind,column,y,r.rowHeight)
                if row.reason then
                    row.reason:SetWidth(col)
                    row.reason:SetHeight(r.rowHeight-6)
                end
                if r.band then r.band:SetWidth(width-16-r.labelIndent) r.band:SetHeight(r.rowHeight-5) r.stripe:SetHeight(r.rowHeight-5) end
                y=y+r.rowHeight
            end
            panel:SetHeight(y+PANEL_PAD)
        end

        local raidPanels={}
        local raidOrder={partyMode=1,hideParty=2,pets=3,clique=4,clickOnDown=5,
            width=1,height=2,scale=3,gap=4,flow=5,combineGroups=6,groupSortBy=7,sortBy=8,rows=9,smartCenter=10,
            headers=11,compact=12,nameSize=13,vertical=14,hidePower=15,powerSide=16,powerSize=17,dragon=18,greenHealth=19,debuffs=12,
            prediction=1,healDisplay=2,deficit=3,lowMana=4,dispel=5,buffs=6,buffLayout=7,aggro=8,combat=9,feedback=10,rangeAlpha=11,
            tracking=1,trackSize=2}
        -- process each module in order
        for _, moduleInfo in ipairs(sortedModules) do
            local moduleName = moduleInfo.name
            local tabIndex = self.moduleMapping[moduleName][1]
            -- Regular topic pages share the same card builder. The raid editor
            -- needs its controls at startup for drafts, presets and previews.
            local deferred = tabIndex>=7 and tabIndex<=15
            local scrollChild = Base.scrollChildren[tabIndex]

            if not self.tabPositions[tabIndex] then
                self.tabPositions[tabIndex] = -10
            end

            local sortedCategories = {}
            for categoryKey, categoryData in pairs(moduleCategories[moduleName] or {}) do
                table.insert(sortedCategories, {key = categoryKey, data = categoryData})
            end
            table.sort(sortedCategories, function(a, b)
                local aIndex = tonumber(a.data.categoryIndex) or 999
                local bIndex = tonumber(b.data.categoryIndex) or 999
                if aIndex == bIndex then return a.key < b.key end
                return aIndex < bIndex
            end)

            for _, categoryInfo in ipairs(sortedCategories) do
                local categoryKey = categoryInfo.key
                local categoryData = categoryInfo.data

                local elements = moduleElements[moduleName][categoryKey] or {}
                table.sort(elements, function(a, b)
                    if moduleName=="Raid" then return (raidOrder[a.name] or 99)<(raidOrder[b.name] or 99) end
                    local aIndex = tonumber(a.data.categoryIndex) or 999
                    local bIndex = tonumber(b.data.categoryIndex) or 999
                    if aIndex == bIndex then return a.name < b.name end
                    return aIndex < bIndex
                end)

                local elemCount = table.getn(elements)
                if elemCount == 0 then
                    -- skip empty categories
                else
                    -- calculate panel height
                    local panelHeight = HEADER_AREA + elemCount * ITEM_SPACING + PANEL_PAD

                    -- create card panel
                    local yPos = self.tabPositions[tabIndex]

                    if not self.headers[categoryKey] then
                        local displayName = moduleDisplayNames[moduleName] or moduleName
                        local catTitle = categoryData.category or ""
                        -- For multi-module tabs, prepend module name
                        local panelTitle = catTitle
                        if (tabIndex == 7 or tabIndex == 14) then
                            local modDisplay = moduleDisplayNames[moduleName]
                            if modDisplay and modDisplay~=catTitle and catTitle ~= "" then
                                panelTitle = modDisplay .. " - " .. catTitle
                            elseif modDisplay then
                                panelTitle = modDisplay
                            end
                        end

                        if elements[1].module=="Auras" and moduleName~="Auras" then
                            panelTitle=catTitle.."光环"
                        elseif moduleName=="PVPIcon" then panelTitle="PvP 图标"
                        elseif catTitle=="功能调整" and moduleName=="Errors" then panelTitle="游戏错误提示"
                        elseif catTitle=="功能调整" and moduleName=="Tooltip" then panelTitle="提示框"
                        elseif catTitle=="外观" and moduleName=="Map" then panelTitle="小地图外观"
                        elseif catTitle=="外观" and moduleName=="Collector" then panelTitle="按钮收纳外观" end
                        if moduleName=="Raid" then
                            panelTitle=({["小队与交互"]="小队与宠物",["团队布局"]="成员尺寸与排列",["团队指示器"]="生命、治疗与状态",["八向光环"]="光环追踪",["团队交互"]="点击施法"})[catTitle] or catTitle
                        end

                        local original=panelTitle
                        if moduleName=="Raid" then original="DFUI · "..catTitle
                        elseif moduleName=="Bars" then panelTitle=barHeadings[catTitle] or panelTitle
                        elseif moduleName=="Mini" and catTitle=="队伍文字" then panelTitle="小队框架"
                        elseif moduleName=="Mini" and catTitle=="宠物文字" then panelTitle="宠物框体"
                        elseif moduleName=="Mini" and catTitle=="目标的目标文字" then panelTitle="目标的目标框体"
                        elseif moduleName=="Chat" and catTitle=="外观" then panelTitle="聊天按钮"
                        elseif moduleName=="Chat" and catTitle=="聊天交互" then panelTitle="输入框与消息记录"
                        elseif moduleName=="Chat" and catTitle=="聊天增强" then panelTitle="消息外观"
                        elseif moduleName=="Map" and catTitle=="地图缩放" then panelTitle="缩放按钮"
                        elseif moduleName=="Nameplates" then panelTitle="模式与基础设置"
                        elseif moduleName=="Auras" and catTitle=="增益栏" then panelTitle="独立增益栏"
                        elseif moduleName=="Loot" then
                            panelTitle=({["拾取 - 基础"]="拾取方式",["拾取 - 外观"]="拾取窗口与品质提示",["拾取 - 投骰"]="投骰计时条"})[catTitle] or panelTitle
                        elseif moduleName=="Bags" and catTitle=="背包基础" then panelTitle="按钮栏"
                        elseif moduleName=="Bags" and catTitle=="物品窗口" then panelTitle="布局与显示"
                        elseif moduleName=="Items" and catTitle=="背包与银行" then panelTitle="搜索与识别"
                        elseif moduleName=="Micro" then
                            panelTitle=({["外观"]="颜色与图标",["微型菜单基础"]="按钮与间距",["功能调整"]="帧率与延迟"})[catTitle] or panelTitle
                        elseif moduleName=="Character" then panelTitle="角色与观察窗口"
                        elseif moduleName=="ItemCompare" then panelTitle="装备对比"
                        elseif moduleName=="GUI-Dragonflight" then panelTitle="设置窗口外观" end
                        -- Register the same titles, aliases and ordering for every tab.
                        -- Only enabled rows that would actually render are deferred.
                        local short=elements[1].module==moduleName and moduleDisplayNames[moduleName]
                            and panelTitle==moduleDisplayNames[moduleName].." - "..catTitle
                        local rows={}
                        for _,element in ipairs(elements) do
                            local r=S.entries[element.module.."."..element.name]
                            r.group=panelTitle
                            if displayGroups[r.id] then r.oldGroup=DFUI.defaults[r.m][r.k][5]
                            elseif original~=panelTitle then r.oldGroup=original end
                            if deferred then
                                r.pendingKind=element.data.elementType
                                r.section=short and catTitle or nil
                            end
                            table.insert(rows,r)
                        end

                        local function build(top)
                            local panel=CreateCategoryPanel(scrollChild,PANEL_WIDTH,panelHeight)
                            local inset=moduleName=="Raid" and 25 or DFUI.gui.SettingsSkin.cardInset
                            panel:SetPoint("TOPLEFT",scrollChild,"TOPLEFT",inset,-top)
                            AddPanelHeader(panel,panelTitle)
                            if short then panel.fullTitle,panel.shortTitle=panelTitle,catTitle end
                            if (moduleName=="Player" or moduleName=="Target") and catTitle=="文字" then
                                addSizePreset(panel,moduleName)
                            end
                            self.headers[categoryKey]=panel
                            local innerY=HEADER_AREA
                            for i,element in ipairs(elements) do
                                if moduleName=="Raid" then rows[i].raidPage=catTitle end
                                innerY=innerY+addRow(panel,element,innerY,moduleName=="Raid" and 0 or top)
                            end
                            if moduleName=="Raid" then
                                raidPanels[catTitle]=panel
                                if catTitle=="八向光环" then
                                    local editor=CreateFrame("Frame",nil,panel)
                                    editor:SetPoint("TOPLEFT",panel,"TOPLEFT",0,-innerY)
                                    editor:SetWidth(PANEL_WIDTH)
                                    editor:SetHeight(raidRules(editor,0))
                                    panel.short,panel.editor=innerY+15,editor
                                end
                            end
                            panelHeight=innerY+(moduleName=="Raid" and 15 or PANEL_PAD)
                            panel:SetHeight(panelHeight)
                            return panel
                        end
                        if deferred then
                            local card=S:AddTopicCard(tabIndex,nil,catTitle,rows,-yPos,PANEL_GAP)
                            card.build=build
                        else
                            S:AddTopicCard(tabIndex,build(-yPos),catTitle,rows,-yPos,PANEL_GAP)
                        end
                    end

                    if not deferred then self.tabPositions[tabIndex] = yPos - panelHeight - PANEL_GAP end
                end
            end
        end

        if DFUI.PlateSettings and Base.scrollChildren[9] then
            local child=Base.scrollChildren[9]
            local y=self.tabPositions[9] or -10
            local open=DFUI.tools.CreateButton(child,"DFUI 完整姓名板设置",320,36)
            open:SetPoint("TOPLEFT",child,"TOPLEFT",DFUI.gui.SettingsSkin.cardInset,y)
            open:SetScript("OnClick",function() DFUI.Plates:Open() end)
            S.plateButton=open
            open:SetScript("OnShow",function() S:RefreshPlateButton() end)
            S:RefreshPlateButton()
            self.tabPositions[9]=y-open:GetHeight()-PANEL_GAP
        end
        -- Cards share a single scroll child per tab.
        for tabIndex, yOffset in pairs(self.tabPositions) do
            local scrollChild = Base.scrollChildren[tabIndex]
            if scrollChild then
                local neededHeight = math.abs(yOffset) + 50
                scrollChild:SetHeight(neededHeight)
            end
        end
        local raid=Base.scrollChildren[5]
        local extra=CreateCategoryPanel(raid,PANEL_WIDTH,385)
        AddPanelHeader(extra,"ShaguTweaks-extras")
        local nav=CreateCategoryPanel(raid,PANEL_WIDTH,104)
        raidPanels.manage=CreateCategoryPanel(raid,PANEL_WIDTH,340)
        AddPanelHeader(raidPanels.manage,"管理团队框体")
        attachRaidSettings(raid,nav,CreateCategoryPanel(raid,PANEL_WIDTH,254),extra,raidPanels,12)

    end

    -- Dependencies affect availability only. Never persist a widget's 1/nil state
    -- or replace a hidden setting with its default. Follow all ancestors.
    function Setup:RefreshHelpLabels(tab)
        local page=S.topicPage
        local reflow
        local function refresh(id)
            local row,r=self.controls[id],S.entries[id]
            if row then
                local label=self.rowLabel(r)
                if r.helpDirty and page and page.tab==r.tab then reflow=true end
                if row.desc:GetText()~=label then
                    row.desc:SetText(label)
                    if r.tab~=5 then
                        r.helpDirty=true
                        if page and page.tab==r.tab then reflow=true end
                    end
                end
            end
        end
        if tab then
            for id in pairs(self.controls) do
                if S.entries[id].tab==tab then refresh(id) end
            end
        else
            for _,id in ipairs({"Loot.autoloot","Loot.autopickup_bop","Shield.shieldShowText","Raid.height","Raid.rows","ItemCompare.enableItemCompare"}) do
                refresh(id)
            end
        end
        if reflow and page.width and not Base.workspace then
            local folded=page.width==633
            page.width=nil
            local scroll=S:PreviewColumns(page.narrow,Base.scrollFrame:GetVerticalScroll(),folded)
            Base.scrollFrame:UpdateScrollChildRect()
            Base:SyncScrollRange(scroll)
        end
    end

    function Setup:RefreshDependencies(rows,tab)
        self:RefreshHelpLabels(tab)
        for _, row in pairs(rows or self.controls) do
            local parent, enabled = row.data.dependency, true
            local seen = parent and {}
            while parent do
                if seen[parent] or DFUI:ControlValue(row.module, parent) ~= true then
                    enabled = false
                    break
                end
                seen[parent] = true
                local meta = self.metadata[row.module.."."..parent]
                parent = meta and meta.dependency
            end
            if enabled and S:ModeReason(row.module,row.key) then enabled=false end
            -- Share the disabled-reason region with the label hover. Never place
            -- a mouse target over the checkbox's expanded click area.
            local glow=row.widget.dfRowGlow
            local inline=row.widget.dfInline
            if (glow or inline or not enabled) and not row.reason then
                local id=row.module.."."..row.key
                local widget=row.widget
                local tip=CreateFrame(inline and "Button" or "Frame",nil,row.widget:GetParent())
                if inline then
                    tip:SetScript("OnClick",function()
                        if not widget.isDisabled and not widget.dfExternal then widget:Click() end
                    end)
                end
                local height=glow and glow:GetHeight()
                tip:SetPoint("TOPLEFT",row.desc,"TOPLEFT",0,height and 7 or 0)
                tip:SetWidth(row.desc:GetWidth())
                tip:SetHeight(height or math.max(20,row.desc:GetHeight() or 0))
                tip:EnableMouse(true)
                tip:SetScript("OnEnter",function()
                    if widget:GetParent()~=tip:GetParent() then return end
                    if glow and not widget.isDisabled and not widget.dfExternal then glow:Show() end
                    S:SettingTip(tip,S.entries[id])
                end)
                local function leave()
                    if glow then glow:Hide() end
                    if GameTooltip and GameTooltip:IsOwned(tip) then GameTooltip:Hide() end
                end
                tip:SetScript("OnLeave",leave)
                tip:SetScript("OnHide",leave)
                row.reason=tip
                if id=="Raid.pets" then S.entries[id].reason=tip end
            end
            if enabled ~= row.enabled then
                if row.reason then
                    if (enabled and not glow and not inline) or (row.module=="Raid" and row.key=="pets" and not row.widget:IsShown()) then
                        row.reason:Hide()
                    else row.reason:Show() end
                end
                row.enabled = enabled
                local w = row.widget
                w.isDisabled = not enabled
                if enabled and w.Enable then w:Enable()
                elseif not enabled and w.Disable then w:Disable()
                else w:EnableMouse(enabled) end
                local state = not enabled and "disabled" or nil
                row.desc:SetTextColor(DFUI.Typography.Color("body", state))
                DFUI.gui.SettingsSkin.UpdateSteps(w)
                if w.dfCheck and w.areaGlow and row.module~="Raid" then
                    w.areaGlow:SetAlpha(enabled and 1 or 0)
                end
                if w.dfChip then
                    if enabled then w.dfChip:Enable()
                    else
                        w.dfChip:Expand(false)
                        w.dfChip:SetBackdropBorderColor(1,1,1,1)
                        w.dfChip:Disable()
                    end
                    w.dfChip:SetAlpha(enabled and 1 or .45)
                end
                if w.valueText then w.valueText:SetTextColor(DFUI.Typography.Color("value", state)) end
                if w.popup and not enabled then w.popup:Hide() end
                local r=S.entries[row.module.."."..row.key]
                if r and r.workspaceControl then
                    S:SyncWorkspaceControl(r)
                    local work=S.base and S.base.workspace
                    local live=work and work.rows[r.id]
                    if live and live:IsShown() and live.input==r.workspaceControl then work:Actions(live,r) end
                end
            end
        end
    end

    -- First visits only bind the newly constructed controls. Later edits
    -- still refresh all live dependencies, including cross-page conditions.
    function Setup:DependencyHandler(rows,tab)
        for _, row in pairs(rows or self.controls) do
            local dep = row.data.dependency
            if row.module=="Raid" and row.key=="height" then dep="compact" end
            if row.module=="Raid" and row.key=="powerSize" then dep="hidePower" end
            local owner = dep and self.controls[row.module.."."..dep]
            if owner and not owner.watched then
                owner.watched = true
                local click = owner.widget:GetScript("OnClick")
                owner.widget:SetScript("OnClick", function()
                    if click then click() end
                    self:RefreshDependencies()
                end)
            end
        end
        self:RefreshDependencies(rows,tab)
    end

    function Setup:UpdateHandler()
        S.raidCard:Refresh()
        for _, row in pairs(self.controls) do
            local w = row.widget
            local value = DFUI:ControlValue(row.module, row.key)
            if row.data.elementType == "checkbox" then
                w:SetChecked(value)
            elseif row.data.elementType == "dropdown" then
                w:RefreshChoice((S:Values(S.entries[row.module.."."..row.key])))
            elseif w.RefreshValue then
                w:RefreshValue(value)
            end
        end
        self:RefreshDependencies()
        DFUI:TriggerAllCallbacks()
        local p=DFUI.gui.Samples
        if p.shown and p.pages[p.kind] then p:Select(p.kind,p.mode) end
    end

    Base.UpdateHandler = function()
        Setup:UpdateHandler()
    end
    Base.RefreshPlateControls = function()
        S:RefreshPlateButton()
        for _,row in pairs(Setup.controls) do
            if row.module=="Nameplates" then
                local value=DFUI:GetTempDB(row.module,row.key)
                if row.data.elementType=="dropdown" then row.widget:RefreshChoice(value)
                elseif row.data.elementType=="checkbox" then row.widget:SetChecked(value) end
            end
        end
    end

    --=================
    -- INIT THE BEAST
    --=================
    function Setup:Run()
        Setup:MetaData()
        Setup:Elements()
        Setup:DependencyHandler()
    end

    Setup:Run()
    S.elements=Setup

    --=================
    -- CALLBACKS
    --=================
end)
