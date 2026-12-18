-- Session-only navigation and safety. No UI state is exported with a profile.
local W,S,T=DFUI.gui.Workspace,DFUI.gui.Settings,DFUI.tools
local skin=DFUI.gui.SettingsSkin
local function button(parent,text,width,fn)
    local b=T.CreateButton(parent,text,width,30)
    W:Skin(b,parent==W.footer or parent==W.modal)
    b:SetScript("OnClick",fn)
    return b
end
local function place(b,parent,x,y)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    return b
end
local function current()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
local function token(r)
    local v={db=DFUI.tempDB,profile=current(),record=r}
    if r then
        v.value=S:Values(r)
        if r.field then v.owner=DFUI.Plates.active end
    end
    return v
end
local function valid(v)
    return v and v.db==DFUI.tempDB and v.profile==current() and
        (not v.record or (S:Values(v.record)==v.value and
        (not v.owner or (v.owner==DFUI.Plates.active and S:CanEditPlate(v.record)))))
end
local reload={["GUI-Dragonflight.guiFontScale"]=true,["MacroTools.commands"]=true,
    ["SuperWoW.fov"]=true,["Nameplates.renderMode"]=true,
    ["SuperWoW.macroExtend"]=true,["SuperWoW.chatBubbles"]=true,["SuperWoW.castTracking"]=true}
local function requires(r)
    return r.tab==4 or reload[r.id] or (r.m~="full" and
        (string.find(r.note,"需重载",1,true) or string.find(r.note,"重载生效",1,true)))
end
function W:Baseline()
    self.loaded={}
    self.pending={}
    for id in pairs(self.routes) do
        local _,_,m,k=string.find(id,"^([^.]+)%.(.+)$")
        if m~="full" and DFUI.tempDB[m] then
            self.loaded[id]=DFUI:GetTempDB(m,k)
        end
    end
end
function W:Recount()
    self.pending={}
    for id,r in pairs(S.entries) do
        if requires(r) and self.loaded[id]~=S:Values(r) then self.pending[id]=true end
    end
    self:ReloadStatus()
end
function W:ReloadStatus()
    local n=0
    for id in pairs(self.pending) do n=n+1 end
    if n>0 then
        self.pendingBtn.text:SetText("需重载（"..n.."）")
        self.pendingBtn:Show()
        self.reloadBtn:Show()
    else
        self.pendingBtn:Hide()
        self.reloadBtn:Hide()
    end
end
function W:Feedback(text,status)
    if self.undo and not valid(self.undo) then self.undo=nil end
    if self.undo then self.undoBtn:Show() else self.undoBtn:Hide() end
    local tint=status=="error" and {1,.58,.55} or status=="ok" and {.5,.85,.73} or {.95,.74,.46}
    self.notice:SetTextColor(unpack(tint))
    self.notice:SetText(DFUI.TruncateToWidth(text or "",self.width-680,self.notice))
end
function W:ProfileChanged()
    self:Invalidate()
    self:Recount()
    S:Dismiss()
    self:ClearQuery()
    self.reopen=true
    if S.elements and S.elements.sizeButtons then
        for _,btn in pairs(S.elements.sizeButtons) do btn.text:SetText("推荐字号") end
    end
end
function W:Invalidate()
    self.undo,self.drag=nil,nil
    if self.modal then self.modal:Hide() end
    self.confirm=nil
    if self.undoBtn then self:Feedback("") end
end
local function safe(r,old)
    if old==nil or r.tab==4 or r.tab==6 or r.tab==17 or r.kind=="list" or r.kind=="color" then return false end
    if r.id=="Chat.history" or r.id=="Colors.colorScheme" or r.id=="Loot.autopickup_bop" or r.id=="Loot.autoloot" then return false end
    if r.field and (r.field.def.mod=="Cooldowns" or r.field.def.key=="useSharedTimers") then return false end
    return type(old)~="table"
end
function W:Changed(r,before,after)
    if not r then return end
    if requires(r) then
        self.pending[r.id]=self.loaded[r.id]~=after and true or nil
        self:ReloadStatus()
    end
    self.undo=nil
    if not self.batch and self.base.mainFrame:IsShown() and safe(r,before) then
        if self.drag and self.drag.record==r then before=self.drag.value end
        if before~=after then
            self.undo=token(r)
            self.undo.before=before
        end
    end
    local row=self.rows[r.id]
    if row and row:IsShown() then self:Actions(row,r) end
    local reason=S:Reason(r)
    local warning=reason and reason~="角色独立设置" and reason~=S.reasonText.reload and reason
    if self.pending[r.id] then self:Feedback("已更改，重载界面后生效")
    elseif warning then self:Feedback(warning)
    else self:Feedback("已更改  ·  "..r.title,"ok") end
    if not self.searching and not self.batch and not r.field and not self.current.tab
        and (requires(r) or type(after)=="boolean" or r.id=="GUI-Dragonflight.globalFont" or r.id=="Colors.colorScheme"
        or r.id=="SuperWoW.selectionCircleStyle" or r.id=="Nameplates.renderMode") then
        self.body:SetScript("OnUpdate",function()
            this:SetScript("OnUpdate",nil)
            if not W.searching and not W.modal:IsShown() and not W.drag then W:Refresh() end
        end)
    end
end
function W:Undo()
    local v=self.undo
    self.undo=nil
    if not valid(v) or ((v.record.m=="Nameplates" or v.record.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external") then self:Feedback("当前值或档案已变化") return end
    self.batch=true
    local r=v.record
    if r.field then DFUI.Plates:Edit(r.field,v.before)
    else S:Write(r.m,r.k,v.before) S:Sync(r) end
    self.batch=nil
    if S.elements then S.elements:RefreshDependencies() end
    self:Refresh()
    self:Feedback("已撤销  ·  "..r.title,"ok")
end
function W:Ask(r,text,action)
    T.CloseDropDown()
    S.edit:ClearFocus()
    local m=self.modal
    m.guard=token(r)
    m.action=action
    m.text:SetText(text)
    m:Show()
end
function W:Reset(r)
    if not r then return end
    if (r.m=="Nameplates" or r.id=="Ui.showPlates" or r.field) and DFUI_Libs.libnameplate:Mode()=="external" then
        self:Feedback("此设置由外部插件控制") return
    end
    local ok,warning=S:ResetOne(r)
    if warning then
        self:Ask(r,r.title.."\n\n"..warning,function()
            S:ResetOne(r,true)
            W:Refresh()
        end)
    elseif ok then self:Refresh() end
end
function W:Prerequisite(r)
    if r.field then
        if r.field.def.mod=="Cooldowns" and not DFUI.Plates.active.config.useSharedTimers then return "full.dfui.useSharedTimers" end
    elseif r.tab~=4 and S.entries[r.m..".enabled"] and not r.widget and not r.pendingKind then return r.m..".enabled"
    elseif r.tab==17 and r.k~="masterOn" and not DFUI:GetTempDB("Assist","masterOn") then return "Assist.masterOn"
    elseif (r.m=="Player" or r.m=="Target") and (r.k=="textColoringHealth" or r.k=="textColoringResource")
        and DFUI.Tweaks:On(22)=="生命渐变与资源色" then return "Colors.statusTextMode"
    elseif r.id=="Loot.autoloot" and S:Reason(r)==S.reasonText.shiftLoot then return "SuperWoW.shiftloot"
    elseif r.id=="Loot.autoloot" and S:Reason(r)==S.reasonText.autoLoot then return "SuperWoW.autoloot"
    elseif r.id=="Loot.autopickup_bop" and S:Reason(r)==S.reasonText.autoBoP then return "Assist.autoBoP"
    elseif r.id=="Nameplates.castbar" and DFUI.Plates.active then return "full.nameplates.showcastbar"
    elseif r.id=="Errors.bugAutoToast" and S:Reason(r) then return "Errors.hideErrors"
    elseif r.m=="Raid" and S:ModeReason(r.m,r.k) then
        return DFUI:GetTempDB("Raid","compact") and "Raid.compact" or "Raid.hidePower"
    end
    local parent=r.dep
    for i=1,12 do
        if not parent then break end
        local entry=S.entries[r.m.."."..parent]
        if not entry then break end
        if not DFUI:GetTempDB(r.m,parent) then return entry.id end
        parent=entry.dep
    end
end
function W:Actions(row,r)
    local w=row.input
    if not row.action then
        local b=row.reset or button(row,"恢复",66,function() end)
        row.action=b
        b:SetScript("OnClick",function()
            if b.destination then S:Jump(S.entries[b.destination]) else W:Reset(r) end
        end)
        b:SetScript("OnEnter",function()
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetText(b.destination and "前往 "..S.entries[b.destination].title or "默认值  "..S:DefaultText(r))
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() if GameTooltip:IsOwned(b) then GameTooltip:Hide() end end)
    end
    local b=row.action
    b:ClearAllPoints()
    b.destination=self:Prerequisite(r)
    local dy=row.shift or 0
    b:SetPoint("RIGHT",row,"RIGHT",-4,dy+(b.destination and 16 or 0))
    b:SetWidth(66)
    b.text:SetText(b.destination and "前往" or "恢复")
    self:Font(b.text,13,54)
    b.text:SetTextColor(1,.82,.35)
    local external=(r.m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external"
    if row.alsoReset then row.alsoReset:Hide() end
    if external then
        b:Hide()
        if w and w.Disable then w:Disable() w.dfExternal=true end
    else
        if w and w.dfExternal then w:Enable() w.dfExternal=nil end
        local changed=S:Different(r) or (r.field and DFUI.Plates.active.repaired[r.field])
        if b.destination or changed then b:Show() else b:Hide() end
        if b.destination and changed then
            if not row.alsoReset then
                local reset=button(row,"恢复",66,function() W:Reset(r) end)
                self:Font(reset.text,13,54)
                reset:SetScript("OnEnter",function()
                    GameTooltip:SetOwner(reset,"ANCHOR_RIGHT")
                    GameTooltip:SetText("默认值  "..S:DefaultText(r))
                    GameTooltip:Show()
                end)
                reset:SetScript("OnLeave",function() GameTooltip:Hide() end)
                row.alsoReset=reset
            end
            row.alsoReset:ClearAllPoints()
            row.alsoReset:SetPoint("RIGHT",row,"RIGHT",-4,dy-16)
            row.alsoReset:Show()
        end
    end
    local disabled=w and (w.isDisabled or w.dfExternal or w.dfChoiceDisabled)
    row.label:SetTextColor(unpack(disabled and {.62,.58,.52} or {1,.82,0}))
    if row.stepBack or row.less then
        for _,step in ipairs({row.stepBack or row.less,row.stepForward or row.more}) do
            if disabled then step:Disable()
            else step:Enable() end
            step:SetAlpha(disabled and .5 or 1)
        end
    end
    if w and w.valueText and not w.dfDragHook then
        w.dfDragHook=true
        local down,up=w:GetScript("OnMouseDown"),w:GetScript("OnMouseUp")
        w:SetScript("OnMouseDown",function() W.drag=token(r) if down then down() end end)
        w:SetScript("OnMouseUp",function()
            W.drag=nil
            if up then up() end
            if requires(r) or r.id=="SuperWoW.selectionCircleStyle" then W:Refresh() end
        end)
    end
end
function W:UpdateTabs()
    for key,title in pairs(S.tabLabels) do
        local b=key=="settings" and self.settingsTab or S[key.."Button"]
        local active=key=="settings" and not self.searching or S[key]
        b.text:SetText(title)
        b.text:SetTextColor(unpack(active and {1,1,1} or {1,.82,0}))
        skin.Tab(b,active)
    end
end
local function filters() W:UpdateTabs() end
function W:Filter(key)
    S.pendingOnly=nil
    S[key]=not S[key]
    filters()
    self:Search()
end
function W:Search(query,keep)
    if self.modal:IsShown() then return end
    local b=self.base
    if not b.mainFrame:IsShown() then b:OpenConfig() end
    T.CloseDropDown()
    if not self.origin then
        if not self.sheet then self:Remember() end
        self.origin=self.current.name
        local p=DFUI.gui.Samples
        self.originView={shown=p.shown,kind=p.kind,mode=p.mode,key=p.editKey,large=p.large,hidden=self.hideSample,
            styles=self.styleBar and self.styleBar:IsShown()}
        self.originPosition=self.positions[self.origin] or {scroll=self.base.scrollFrame:GetVerticalScroll()}
    end
    if not keep then S.selected=nil end
    if query~=nil then
        self.settingText=true
        S.edit:SetText(query)
        self.settingText=nil
    end
    b:StopScroll()
    self.searching=true
    self:UpdateTabs()
    self.back:Hide()
    self.placeholder:Hide()
    self.body:Hide()
    DFUI.gui.Samples:Close()
    b.scrollFrame:Hide() b.slider:Hide()
    place(S.panel,b.mainFrame,self.left,6)
    S.panel:SetWidth(self.room)
    S.panel:Show()
    S:Refresh(keep)
    if keep and S.selected then
        for _,row in ipairs(S.rows) do
            if row.entry==S.selected then S:Flash(row) break end
        end
    end
    S.edit:SetFocus()
    self:Feedback(table.getn(S.results)==0 and "点击「清除筛选」查看全部设置" or
        (S.pendingOnly and "重载界面后，以下更改将生效" or "按回车查看第一项，按 Esc 返回"))
end
function W:ClearQuery()
    self.origin,self.searching,self.originPosition,self.originView=nil,nil,nil,nil
    S.selected=nil
    self.settingText=true
    S.edit:SetText("")
    self.settingText=nil
    S.recent,S.changed,S.pendingOnly=nil,nil,nil
    self.back:Hide()
    self.placeholder:Show()
    filters()
end
function W:ExitSearch()
    local last=self.origin or self.current.name
    local saved,view=self.originPosition,self.originView
    self:ClearQuery()
    if self.sheet then
        S:Dismiss()
        S.edit:ClearFocus()
        self.body:Show()
        self:Feedback("")
        return
    end
    local p=DFUI.gui.Samples
    if view then
        self.hideSample,p.large=view.hidden,view.large
        if self.styleBar then
            if view.styles then self.styleBar:Show() else self.styleBar:Hide() end
        end
    end
    self.searching=true
    self.positions[last]=saved
    self:Open(last)
    if view and view.shown and p.shown and self.current.name==last then p:Select(view.kind,view.mode,view.key) end
    if saved and self.current.tab then self.base:SyncScrollRange(saved.scroll) end
end
function W:Escape()
    if self.modal:IsShown() then self.modal:Hide()
    elseif T.DropDownOpen() then T.CloseDropDown()
    elseif self.searching then self:ExitSearch()
    elseif self.sheet then self:ReturnToProfiles()
    elseif DFUI.gui.Samples.ask and DFUI.gui.Samples.ask:IsShown() then
        DFUI.gui.Samples.source=nil DFUI.gui.Samples.ask:Hide() self:Refresh()
    elseif self.styleBar and self.styleBar:IsShown() then self:Styles(false)
    elseif self.origin then self:Search(nil,true)
    else self.base.mainFrame:Hide() self.base.titleFrame:Hide() end
end
function W:InitActions()
    local b=self.base
    if not S.panel then S:Build() end
    S.settingsTab:Hide()
    S.heading:Hide()
    for _,r in pairs(S.entries) do
        r.search=nil
    end
    local title=b.titleFrame
    local edit=S.edit
    edit:SetParent(title)
    edit:SetHeight(30)
    local hint,clear=edit.hint,edit.clearButton
    self:Font(edit,13)
    self.placeholder=hint
    hint:SetText("搜索设置名称或设置键")
    self:Font(self.placeholder,12)
    self.settingsTab=place(T.CreateButton(title,S.tabLabels.settings,80,30,true),title,16,self.headerHeight-30)
    self.settingsTab:SetScript("OnClick",function()
        if W.origin then W:ExitSearch()
        elseif not b.mainFrame:IsShown() then b:OpenConfig() end
    end)
    self:Font(self.settingsTab.text,13,66)
    for i,btn in ipairs({S.recentButton,S.changedButton}) do
        btn:SetParent(title)
        btn:SetWidth(i==1 and 110 or 140) btn:SetHeight(30)
        place(btn,title,100+114*(i-1),self.headerHeight-30)
        self:Font(btn.text,13,btn:GetWidth()-14)
    end
    self.back=place(button(title,"返回结果",110,function() W:Search(nil,true) end),title,362,35)
    self.back:Hide()
    edit:SetScript("OnTextChanged",function()
        if edit:GetText()=="" then clear:Hide() else clear:Show() end
        if not W.settingText then S.pendingOnly=nil W:Search() end
    end)
    edit:SetScript("OnEditFocusGained",function() W.placeholder:Hide() end)
    edit:SetScript("OnEditFocusLost",function() if edit:GetText()=="" then W.placeholder:Show() end end)
    edit:SetScript("OnEscapePressed",function()
        edit:ClearFocus()
        if W.origin or W.modal:IsShown() or T.DropDownOpen() then W:Escape() end
    end)
    edit:SetScript("OnEnterPressed",function()
        if not W.searching then W:Search() else S:Jump(S.rows[1].entry) end
    end)
    self.settingText=true
    edit:SetText("")
    self.settingText=nil
    place(S.clearButton,S.panel,588,15)
    S.clearButton:SetWidth(96)
    S.clearButton:SetScript("OnClick",function() S.recent,S.changed,S.pendingOnly=nil,nil,nil filters() W:Search("") end)
    S.closeButton.text:SetText("返回")
    S.closeButton:SetScript("OnClick",function() W:ExitSearch() end)
    local hint=T.CreateFont(S.panel,14,"搜索结果",DFUI.Typography.gold)
    self:Font(hint,14)
    place(hint,S.panel,26,22)
    for _,control in ipairs({S.clearButton,S.closeButton,S.prevPage,S.nextPage}) do
        self:Skin(control)
    end
    self:Font(S.status,12)
    S.panel:SetHeight(558)
    S.panel:SetBackdrop(nil)
    S.panel:SetFrameStrata("DIALOG")
    S.panel:SetFrameLevel(b.mainFrame:GetFrameLevel()+6)
    for i,row in ipairs(S.rows) do
        place(row,S.panel,20,55+51*(i-1))
        skin.ListEntry(row)
        self:Font(row.title,13)
        self:Font(row.path,12)
        self:Skin(row.reset)
    end
    local m=CreateFrame("Frame",nil,b.mainFrame)
    self.modal=m
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:EnableMouse(true) m:EnableMouseWheel(true)
    m:SetPoint("TOPLEFT",b.mainFrame,"TOPLEFT",0,self.headerHeight)
    m:SetPoint("BOTTOMRIGHT",b.mainFrame,"BOTTOMRIGHT",0,0)
    m:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    m:SetBackdropColor(.08,.08,.08,.98)
    m.text=T.CreateFont(m,14,"",DFUI.Typography.selected)
    m.text:SetWidth(680)
    m.text:SetPoint("CENTER",m,"CENTER",0,48)
    m.yes=button(m,"确认",124,function()
        local action,guard=m.action,m.guard
        m:Hide()
        if action and valid(guard) then action() else W:Feedback("设置已变化，请重新确认") end
    end)
    m.yes:SetPoint("CENTER",m,"CENTER",-72,-40)
    button(m,"取消",124,function() m:Hide() end):SetPoint("CENTER",m,"CENTER",72,-40)
    m:SetScript("OnHide",function() m.action,m.guard=nil,nil end)
    m:Hide()
    self:Font(m.text,14,680)
    self.undoBtn=button(self.footer,"撤销",74,function() W:Undo() end)
    self.undoBtn:SetPoint("RIGHT",self.footer,"RIGHT",-332,0)
    self.pendingBtn=button(self.footer,"需重载",116,function()
        S.recent,S.changed,S.pendingOnly=nil,nil,true
        filters()
        W:Search("")
    end)
    self.pendingBtn:SetPoint("RIGHT",self.footer,"RIGHT",-210,0)
    self.reloadBtn=button(self.footer,"重载界面",106,function()
        W:Ask(nil,"现在重载界面以应用更改？",function() ReloadUI() end)
    end)
    self.reloadBtn:SetPoint("RIGHT",self.footer,"RIGHT",-98,0)
    self.closeBtn=T.CreateButton(self.footer,"关闭",86,30,false,DFUI.Typography.gold)
    self:Skin(self.closeBtn,true)
    self.closeBtn:SetPoint("RIGHT",self.footer,"RIGHT",-6,0)
    self.closeBtn:SetScript("OnClick",function() b.mainFrame:Hide() b.titleFrame:Hide() end)
    self:Recount()
    filters()
end

-- One Escape target instead of letting the client close all three siblings together.
function W:ArmEscape()
    if not self.escape then
        local names={DFUIMainFrame=true,DFUITitleFrame=true,DFUISettingsSearch=true,DFUIChoiceDismiss=true,DFUIMigrationDialog=true,DFUI_ShareDialog=true}
        for i=table.getn(UISpecialFrames),1,-1 do
            if names[UISpecialFrames[i]] then table.remove(UISpecialFrames,i) end
        end
        local proxy=CreateFrame("Frame","DFUISettingsEscape",UIParent)
        self.escape=proxy
        proxy:SetWidth(1) proxy:SetHeight(1)
        proxy:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
        proxy:SetScript("OnHide",function()
            if W.disarming then return end
            W:Escape()
            if W.base.titleFrame:IsShown() then proxy:Show() end
        end)
        table.insert(UISpecialFrames,"DFUISettingsEscape")
        local old=self.base.titleFrame:GetScript("OnHide")
        self.base.titleFrame:SetScript("OnHide",function()
            if old then old() end
            W.disarming=true
            proxy:Hide()
            W.disarming=nil
        end)
    end
    self.escape:Show()
end

-- Guard user clicks only. Restoring, importing and macros keep their own policies.
function W:GuardChoice(m,k,value,apply)
    local r=S.entries[m.."."..k]
    if not r or not r.widget or value==S:Values(r) then return false end
    if (m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external" then
        S:Sync(r)
        self:Feedback("此设置由外部插件控制","error")
        return true
    end
    local text=S:ChoiceWarning(r.id,value)
    if m=="Assist" and value and (k=="masterOn" or k=="enabled") then
        text="启用后，已勾选的辅助功能将恢复运行。"
    elseif m=="SuperWoW" and value and (k=="autoloot" or k=="shiftloot") then
        text=k=="shiftloot" and "启用后松开 Shift 自动拾取，同时关闭扩展的常规自动拾取。" or "启用扩展自动拾取，同时关闭 Shift 手动模式。"
    elseif value and ((m=="Assist" and string.find(k,"^auto")) or r.id=="Loot.autopickup_bop" or r.id=="Loot.autoloot") then
        text="确认启用这项自动操作？"
    end
    if not text then return false end
    if r.widget.text then S:Sync(r) else r.widget:SetChecked((S:Values(r))) end
    self:Ask(r,r.title.."\n\n"..text,function()
        if apply then apply() else S:Write(m,k,value,r.tab==4) end
        S:Sync(r)
        if S.elements then S.elements:RefreshDependencies() end
        W:Refresh()
    end)
    return true
end
