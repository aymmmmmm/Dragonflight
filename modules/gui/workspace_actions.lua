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
        if S.GlobalLookOverride then v.look=S:GlobalLookOverride(r.id) end
        if r.field then v.owner=DFUI.Plates.active end
        if r.id=="Loot.enabled" then
            v.loot=DFUI.Presets:LootActions(DFUI.tempDB,DFUI:SupportsAutoLoot(),true)
            v.extension=DFUI:SupportsAutoLoot()
        end
    end
    return v
end
local function valid(v)
    if not v or v.db~=DFUI.tempDB or v.profile~=current() then return false end
    if v.members then
        for _,part in ipairs(v.members) do
            if not valid(part) or S.entries[part.record.id]~=part.record then return false end
        end
        return true
    end
    if v.loot and (v.extension~=DFUI:SupportsAutoLoot() or
        not W.SameSnapshot(v.loot,DFUI.Presets:LootActions(DFUI.tempDB,v.extension,true))) then
        return false
    end
    return not v.record or (S:Values(v.record)==v.value and
        (not v.owner or (v.owner==DFUI.Plates.active and S:CanEditPlate(v.record))))
end
local reload={["GUI-Dragonflight.guiFontScale"]=true,["MacroTools.commands"]=true,
    ["SuperWoW.fov"]=true,["Nameplates.renderMode"]=true,
    ["SuperWoW.macroExtend"]=true,["SuperWoW.chatBubbles"]=true,["SuperWoW.castTracking"]=true,
    ["Auras.buffBarMode"]=true}
local function requires(r)
    return r.tab==4 or reload[r.id] or (r.m~="full" and r.status=="需重载")
end
-- An explicit listener failure is different from an event-driven setting
-- with no listener. Retain the requested value and retry on reload.
function W:Delivery(r,ok)
    if ok and not (self.failed and self.failed[r.id]) then return end
    self.failed=self.failed or {}
    self.failed[r.id]=not ok or nil
    self.pending[r.id]=not ok or (requires(r) and self.loaded[r.id]~=S:Values(r)) or nil
    if self.writingGroup then return end
    self:ReloadStatus()
    if not ok then self:Feedback("应用失败，请重载重试","error") end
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
        if (self.failed and self.failed[id]) or (requires(r) and self.loaded[id]~=S:Values(r)) then
            self.pending[id]=true
        end
    end
    self:ReloadStatus()
end
function W:ReloadStatus()
    local n=0
    for id in pairs(self.pending) do n=n+1 end
    if n>0 then
        self.pendingBtn.text:SetText(DFUI.L("需重载").." ("..n..")")
        self.pendingBtn:Show()
        self.reloadBtn:Show()
    else
        self.pendingBtn:Hide()
        self.reloadBtn:Hide()
    end
    if self.bar then self:Footer() end
end
function W:Feedback(text,status)
    if self.undo and not valid(self.undo) then self.undo=nil end
    if self.undo and not self.v2 then self.undoBtn:Show() else self.undoBtn:Hide() end
    local tint=status=="error" and DFUI.Typography.red or status=="ok" and DFUI.Typography.green or DFUI.Typography.style.note.color
    self.notice:SetTextColor(unpack(tint))
    if self.bar then self:Footer() end
    local width=self.width-680
    if self.bar and self.bar[4]:IsShown() then width=416-245-10 end
    self.notice:SetText(DFUI.TruncateToWidth(DFUI.L(text) or "",width,self.notice))
end
function W:ProfileChanged()
    self.failed=nil
    self.recentChanges=nil
    if self.v2 then self.draft=nil self:LeaveReview() end
    self:Invalidate()
    self:Recount()
    S:Dismiss()
    self:ClearQuery()
    self.reopen=true
    if S.elements and S.elements.sizeButtons then
        for _,btn in pairs(S.elements.sizeButtons) do btn.text:SetText(DFUI.L("推荐字号")) end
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
local function canRestoreGroup(change)
    for _,part in ipairs(change.members) do
        local r=part.record
        if not safe(r,part.before) or S:Conflict(r) or S:Blocked(r) or
            (r.widget and r.widget.dfExternal) or
            (part.before~=part.value and S:ChoiceWarning(r.id,part.before)) then return false end
    end
    return true
end

-- Write through the normal listeners in dependency order. A listener can
-- reject a value after storage, so include the failing member in rollback.
function W:WriteBatch(parts,lead,undo)
    local db,owner=DFUI.tempDB,current()
    local function owned() return db==DFUI.tempDB and owner==current() end
    local function reject()
        self:Feedback("设置已变化，请重新确认","error")
        return false
    end
    if self.writingGroup then return reject() end
    local byID,ordered={},{}
    for _,part in ipairs(parts) do
        local r=part.record
        if not r or r~=S.entries[r.id] or byID[r.id] or r.field then return reject() end
        local target=part.value
        if undo then target=part.before end
        local before=S:Values(r)
        if type(before)~=type(target) then return reject() end
        if not self.SameSnapshot(before,target) then
            if S:Conflict(r) or S:Blocked(r) or (r.widget and r.widget.dfExternal) then return reject() end
            byID[r.id]={r=r,old=DFUI.Tweaks.Clone(before),value=target,look=part.look}
        end
    end
    local function queue(step)
        if not step or step.queued then return true end
        if step.visiting then return false end
        step.visiting=true
        local r=step.r
        if r.dep and not queue(byID[r.m.."."..r.dep]) then return false end
        table.insert(ordered,step)
        step.queued=true
        return true
    end
    for _,part in ipairs(parts) do if not queue(byID[part.record.id]) then return reject() end end
    local batch,combo,previous=self.batch,self.comboLead,self.undo
    local recent={}
    for id,v in pairs(self.recentChanges or {}) do recent[id]=v end
    local history=S:HistoryCopy()
    self.batch,self.comboLead,self.writingGroup=true,lead,true
    local function write(step,value)
        local r=step.r
        if not owned() then return false end
        local ok,delivered=pcall(S.Write,S,r.m,r.k,DFUI.Tweaks.Clone(value))
        if not owned() then return false end
        local synced=pcall(S.Sync,S,r)
        return ok and delivered~=false and synced and self.SameSnapshot(S:Values(r),value)
    end
    local failed,unrestored
    for i,step in ipairs(ordered) do
        if not write(step,step.value) then failed=i break end
    end
    if failed then
        for j=failed,1,-1 do
            local step=ordered[j]
            if not owned() then unrestored=true break end
            if not self.SameSnapshot(S:Values(step.r),step.old) and not write(step,step.old) then
                unrestored=true
                if owned() then self:Delivery(step.r,false) end
            end
        end
        if owned() and not unrestored then
            S:RestoreHistory(history)
            self.undo,self.recentChanges=previous,recent
        end
    elseif undo then
        for _,step in ipairs(ordered) do
            if step.look~=nil then S:RestoreGlobalLook(step.r.id,step.look) end
        end
    end
    self.batch,self.comboLead,self.writingGroup=batch,combo,nil
    if S.elements then S.elements:RefreshDependencies() end
    self:Recount()
    if failed then
        self:Feedback(unrestored and "部分设置未恢复，请重载检查" or "应用失败，已恢复原值","error")
        return false
    end
    return true
end

-- Store the entire option in memory, including unchanged columns. A later
-- edit to any one of them must invalidate the old operation as a whole.
function W:ApplyCombo(spec,values,item)
    local single=spec.labels and spec.labels[item]
    local lead=single and item or spec.ids[1]
    local change=token(S.entries[lead])
    change.members={}
    change.group=spec.title
    change.option=item
    local changed=false
    for _,id in ipairs(spec.ids) do
        if not single or id==item then
            local part=token(S.entries[id])
            part.before=part.value
            if values[id]~=nil then part.value=values[id] end
            if part.value~=part.before then changed=true end
            table.insert(change.members,part)
        end
    end
    if not changed then return end
    local batch=self.batch
    if not self:WriteBatch(change.members,lead) then return end
    if batch or not valid(change) or not self.base.mainFrame:IsShown() then return end
    if single then
        change=change.members[1]
        if not safe(change.record,change.before) then return end
    elseif not canRestoreGroup(change) then return end
    self.undo=change
    self.recentChanges=self.recentChanges or {}
    self.recentChanges[lead]=change
    self:Feedback(DFUI.L("已更改").."  ·  "..DFUI.gui.ComboLabel(spec.title),"ok")
end

-- Restrict a page reset to the same reversible, ordinary settings that
-- can be undone together. Do not touch fonts, layouts or external modules.
function W:ResetPage(obj)
    if obj~=self.current or self.searching or self.modal:IsShown() then return end
    local spec={ids={},title=DFUI.L(obj.name)}
    local values,guard={},token()
    guard.members={}
    for _,g in ipairs(obj.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            local tier=DFUI.gui.SettingTiers[id]
            if r and not r.field and r.widget and S.elements.controls[id] and
                (tier=="main" or tier=="more") and not requires(r) and
                not r.widget.dfExternal and not S:Reason(r) and not S:Blocked(r) and
                not (S.GlobalLookOverride and S:GlobalLookOverride(id)~=nil) then
                local before,default=S:Values(r)
                if type(default)==type(before) and before~=default and safe(r,before) and
                    not S:ChoiceWarning(id,default) and not S:ChoiceWarning(id,before) then
                    values[id]=default
                    table.insert(spec.ids,id)
                    table.insert(guard.members,token(r))
                end
            end
        end
    end
    local n=table.getn(spec.ids)
    if n==0 then self:Feedback(DFUI.gui.HomeLabel("本页没有可恢复的常规设置")) return end
    local label=DFUI.gui.HomeLabel("本页恢复默认")
    self:Ask(nil,spec.title.."\n"..string.format(DFUI.gui.HomeLabel("恢复 %d 项常规设置？保留布局、外观和特殊操作。"),n),function()
        if self.current~=obj or not valid(guard) then return self:Feedback("设置已变化，请重新确认") end
        for _,part in ipairs(guard.members) do
            local r=part.record
            if r.widget.dfExternal or S:Reason(r) or S:Blocked(r) then
                return self:Feedback("设置已变化，请重新确认")
            end
        end
        self:ApplyCombo(spec,values,label)
        self:Refresh()
    end)
end

-- The persisted history contains IDs only. Keep the evidence for a single
-- change per ID here, never in the profile or in the exported history.
function W:RecentChange(r)
    local v=self.recentChanges and self.recentChanges[r.id]
    if not v or v.record~=r or S.entries[r.id]~=r or not valid(v) then return end
    local c=DFUI_PlatesCharacter
    if v.members then return v,canRestoreGroup(v) end
    local locked=r.id=="Nameplates.renderMode" and
        (self.draft or self.review or c and (c.pendingStyle or c.pendingScene))
    -- A recorded undo can restore a dormant preference without enabling
    -- its parent. The normal control remains locked until that parent is on.
    return v,safe(r,v.before) and not locked and not S:Conflict(r) and not S:ChoiceWarning(r.id,v.before)
end
function W:Changed(r,before,after,art)
    if not r then return end
    if r.workspaceControl then S:Sync(r) end
    if requires(r) and not (self.failed and self.failed[r.id]) then
        self.pending[r.id]=self.loaded[r.id]~=after and true or nil
        if not self.writingGroup then self:ReloadStatus() end
    end
    self.undo=nil
    if self.recentChanges then
        self.recentChanges[r.id]=nil
        -- Changing a member twice must not revive a stale group undo.
        for id,change in pairs(self.recentChanges) do
            if change.members then
                for _,part in ipairs(change.members) do
                    if part.record==r then self.recentChanges[id]=nil break end
                end
            end
        end
    end
    if not self.batch and self.base.mainFrame:IsShown() then
        if self.drag and self.drag.record==r then before=self.drag.value end
        if before~=after and before~=nil and type(before)~="table" then
            local change=token(r)
            if self.drag and self.drag.record==r then change.look=self.drag.look end
            change.before,change.art=before,art
            if safe(r,before) then self.undo=change end
            if self.v2 and not r.field and change.value==after and r.kind~="list" and type(before)==type(after) then
                self.recentChanges=self.recentChanges or {}
                self.recentChanges[r.id]=change
            end
        end
    end
    if self.writingGroup then return end
    local row=self.rows[r.id]
    if row and row:IsShown() then self:Actions(row,r) end
    local reason=S:Reason(r)
    local warning=reason and reason~="角色独立设置" and reason~=S.reasonText.reload and reason
    if self.failed and self.failed[r.id] then self:Feedback("应用失败，请重载重试","error")
    elseif self.pending[r.id] then self:Feedback(DFUI.L("已更改，重载界面后生效"))
    elseif warning then self:Feedback(warning)
    else self:Feedback(DFUI.L("已更改").."  ·  "..S:Title(r),"ok") end
    if self.batch or r.field then return end
    local simple=self.v2 and DFUI_CUR_PROFILE.__simple
    local search=self.searching
    if (search and not simple) or (not search and self.current.tab) then return end
    local home=self.v2 and not search and self.current.name=="概览"
    if home or requires(r) or type(after)=="boolean" or (search and type(after)=="string")
        or r.id=="GUI-Dragonflight.globalFont" or r.id=="Colors.colorScheme" or r.id=="Bars.mainBarGrid"
        or r.id=="SuperWoW.selectionCircleStyle" or r.id=="Nameplates.renderMode" then
        -- Reflow labels, prerequisites and the history after the click, never mid-drag.
        local page=self.current
        self.body:SetScript("OnUpdate",function()
            if home and W.drag then return end
            this:SetScript("OnUpdate",nil)
            if W.searching~=search or W.current~=page or W.modal:IsShown() or W.drag or W.typing then return end
            W:Refresh()
        end)
    end
end
function W:Undo(change)
    local v=change or self.undo
    if change then
        local latest,allowed=self:RecentChange(change.record)
        if latest~=change or not allowed then
            self:Refresh()
            self:Feedback("当前值或档案已变化")
            return
        end
    end
    local previous,failed=self.undo,nil
    self.undo=nil
    if not valid(v) or ((v.record.m=="Nameplates" or v.record.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external") then self:Feedback("当前值或档案已变化") return end
    if v.members and not canRestoreGroup(v) then self:Feedback("当前值或档案已变化") return end
    local r=v.record
    if v.members then
        self.undo=previous
        if not self:WriteBatch(v.members,r.id,true) then return end
        self.undo=nil
        if self.recentChanges then self.recentChanges[r.id]=nil end
    else
        self.batch=true
        if r.field then DFUI.Plates:Edit(r.field,v.before)
        elseif v.before~=v.value then
            if S:Write(r.m,r.k,v.before)==false then failed=true end
            if v.art then DFUI.Presets:RestoreBarPreference(v.art) end
            if v.look~=nil then S:RestoreGlobalLook(r.id,v.look) end
            S:Sync(r)
        end
        self.batch=nil
    end
    if change and previous~=change and valid(previous) then self.undo=previous end
    if not v.members and S.elements then S.elements:RefreshDependencies() end
    self:Refresh()
    if failed then return self:Feedback("应用失败，请重载重试","error") end
    self:Feedback(DFUI.L("已撤销").."  ·  "..(v.group and DFUI.gui.ComboLabel(v.group) or S:Title(r)),"ok")
end
function W:Ask(r,text,action)
    T.CloseDropDown()
    S.edit:ClearFocus()
    local m=self.modal
    m.guard=token(r)
    m.action=action
    m.text:SetText(DFUI.L(text))
    m:Show()
end
function W:Reset(r)
    if not r then return end
    if (r.m=="Nameplates" or r.id=="Ui.showPlates" or r.field) and DFUI_Libs.libnameplate:Mode()=="external" then
        self:Feedback(DFUI.L("此设置由外部插件控制")) return
    end
    local ok,warning=S:ResetOne(r)
    if warning then
        self:Ask(r,S:Title(r).."\n\n"..DFUI.L(warning),function()
            S:ResetOne(r,true)
            W:Refresh()
        end)
    elseif ok then self:Refresh() end
end
function W:Prerequisite(r)
    return S:Prerequisite(r)
end
-- 上级关闭时，连同滑条、步进按钮和色块一起置灰。
local function blockInput(row,w,blocked)
    if not w or (not blocked and not w.dfParentOff) then return end
    w.dfParentOff=blocked or nil
    if w.Disable and w.Enable then
        if blocked then w:Disable() elseif not w.dfExternal then w:Enable() end
    else
        if blocked and w.ClearFocus then w:ClearFocus() end
        w:EnableMouse(not blocked)
        w:SetAlpha(blocked and .5 or 1)
    end
    if row.slide then
        row.slide:EnableMouse(not blocked)
        row.slide:SetAlpha(blocked and .5 or 1)
    end
    for _,b in pairs({row.dec or false,row.inc or false,row.chip or false}) do
        if b then
            if blocked then b:Disable() else b:Enable() end
            b:SetAlpha(blocked and .5 or 1)
        end
    end
end
function W:Actions(row,r)
    local w=row.input
    if not row.action then
        local b=row.reset or button(row,"恢复",66,function() end)
        row.action=b
        b:SetScript("OnClick",function()
            local parent=W.searching and W.v2 and DFUI_CUR_PROFILE.__simple and W.rows[b.destination]
            if parent and parent:IsShown() then
                W.base:SyncScrollRange(parent.yTop-36)
                S:Flash(parent.input or parent)
            elseif b.destination then S:Jump(S.entries[b.destination]) else W:Reset(r) end
        end)
        b:SetScript("OnEnter",function()
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetText(b.destination and DFUI.L("前往").." "..S:Title(S.entries[b.destination]) or DFUI.L("默认值").."  "..S:DefaultText(r))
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
    b.text:SetText(b.destination and DFUI.L("前往") or DFUI.L("恢复"))
    self:Font(b.text,13,54)
    -- 只恢复这一项设置，不算危险操作
    T.ButtonRole(b,"button")
    local external=(r.m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external"
    if row.alsoReset then row.alsoReset:Hide() end
    if r.swLock or r.extension and r.lock then
        b:Hide()
    elseif external then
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
                T.ButtonRole(reset,"button")
                reset:SetScript("OnEnter",function()
                    GameTooltip:SetOwner(reset,"ANCHOR_RIGHT")
                    GameTooltip:SetText(DFUI.L("默认值").."  "..S:DefaultText(r))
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
    blockInput(row,w,S:Blocked(r))
    local disabled=w and (w.isDisabled or w.dfExternal or w.dfChoiceDisabled or w.dfParentOff)
    if self.v2 and not disabled then row.label:SetTextColor(unpack(DFUI.Typography.gold))
    else row.label:SetTextColor(DFUI.Typography.Color("body",disabled and "disabled")) end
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
    if self.v2 then self:ViewTabs() end
    for key,title in pairs(S.tabLabels) do
        local b=key=="settings" and self.settingsTab or S[key.."Button"]
        local active=key=="settings" and not self.searching or S[key]
        b.text:SetText(DFUI.L(title))
        skin.Tab(b,active)
        if self.v2 then self:Font(b.text,13,b:GetWidth()-12) end
    end
end
local function filters() W:UpdateTabs() end
function W:ClearFilters()
    S.recent,S.changed,S.pendingOnly=nil,nil,nil
    if S.edit:GetText()=="" then return self:ReturnFromResults() end
    self:Search()
end
function W:Filter(key)
    if self.v2 then
        if key=="recent" then S.changed=nil else S.recent=nil end
    end
    S.pendingOnly=nil
    S[key]=not S[key]
    if self.v2 and not S[key] and S.edit:GetText()=="" then return self:ReturnFromResults() end
    filters()
    self:Search()
end
-- 输入停顿后才搜索。首次命中的分类要整页创建，不能每次按键都做一遍。
function W:StopTyping()
    self.typing=nil
    S.edit:SetScript("OnUpdate",nil)
end
function W:QueueSearch()
    local due=GetTime()+.2
    self.typing,self.blurred=true,nil
    S.edit:SetScript("OnUpdate",function()
        if GetTime()<due then return end
        -- 等待期间焦点已移到别的输入框时，搜索完成后不抢回。
        W.keepBlur=W.blurred
        W:Search()
        W.keepBlur=nil
    end)
end
-- 尚未执行的搜索没有改动页面，取消时只需清空文字。
function W:CancelTyping()
    if self.origin then self:ExitSearch() else self:ClearQuery() end
end
function W:Search(query,keep,directory,directoryOffset)
    self:StopTyping()
    if self.modal:IsShown() then return end
    if self.v2 and self.review then self:Review() end
    local b=self.base
    if not b.mainFrame:IsShown() then b:OpenConfig() end
    T.CloseDropDown()
    if not self.origin then
        if not self.sheet then self:Remember() end
        self.origin=self.current.name
        self.originPageReturn,self.pageReturn=self.pageReturn,nil
        local p=DFUI.gui.Samples
        self.originView={shown=p.shown,kind=p.kind,mode=p.mode,key=p.editKey,large=p.large,hidden=self.hideSample,
            styles=self.styleBar and self.styleBar:IsShown(),expanded=self.expandedPage}
        self.originPosition=self.positions[self.origin] or {scroll=self.base.scrollFrame:GetVerticalScroll()}
    end
    local restore=keep and self.resultReturn
    if restore then
        directory=restore.directory
        -- Close only a migration preview opened from the list. An import
        -- that was already open when searching still belongs to ExitSearch.
        if restore.migration then self:DropSheet() end
    end
    self.resultReturn=nil
    if not keep then
        S.selected,self.directoryOffset=nil,directoryOffset
        if not directory and not directoryOffset and (query or S.edit:GetText())~="" then self.listCommand=nil end
    end
    if query~=nil then
        self.settingText=true
        S.edit:SetText(query)
        self.settingText=nil
    end
    b:StopScroll()
    self.searching=true
    self.directory=directory
    self.searched=S.edit:GetText()
    if self.v2 then self:HomeToolbar(false) end
    self:UpdateTabs()
    self.back:Hide()
    self.placeholder:Hide()
    if self.v2 then return self:Results(keep,restore and restore.offset) end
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
    self.directory,self.directoryOffset,self.resultReturn,self.listCommand=nil,nil,nil,nil
    self:StopTyping()
    self.origin,self.searching,self.originPosition,self.originView=nil,nil,nil,nil
    self.originPageReturn=nil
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
    self.pageReturn=self.originPageReturn
    self:ClearQuery()
    if self.sheet then
        S:Dismiss()
        S.edit:ClearFocus()
        self.body:Show()
        if self.v2 then
            self:Clear()
            self.resultBack:Hide()
            self:Header(self.current)
            -- Search hides the folder tabs and replaces the heading. Restore
            -- the page chrome without recreating the active import or plan.
            self:Layout()
            self:ShowSheet(self.sheet)
        end
        self:Feedback("")
        return
    end
    local p=DFUI.gui.Samples
    if view then
        self.hideSample,p.large=view.hidden,view.large
        self.expandedPage=view.expanded
        if self.styleBar then
            if view.styles then self.styleBar:Show() else self.styleBar:Hide() end
        end
    end
    self.searching=true
    self.positions[last]=saved
    self:Open(last)
    if view and view.shown and p.shown and self.current.name==last then p:Select(view.kind,view.mode,view.key) end
    if saved and (self.current.tab or self.basicPage) then self.base:SyncScrollRange(saved.scroll) end
end
function W:Escape()
    local presets=DFUI.Presets
    if presets and presets.frame and presets.frame:IsShown() then presets:Back()
    elseif self.saveShade and self.saveShade:IsShown() then self.saveShade:Hide()
    elseif self.modal:IsShown() then self.modal:Hide()
    elseif T.DropDownOpen() then T.CloseDropDown()
    elseif DFUI.gui.GlobalLook and DFUI.gui.GlobalLook.colors and self.current==DFUI.gui.GlobalLook.object and not self.searching then
        DFUI.gui.GlobalLook.colors=nil
        self:Refresh()
    elseif self.typing then self:CancelTyping()
    elseif self.searching and self.v2 then self:ReturnFromResults()
    elseif self.searching then self:ExitSearch()
    elseif self.review then self:Review()
    elseif self.sheet then self:ReturnToProfiles()
    elseif DFUI.gui.Samples.ask and DFUI.gui.Samples.ask:IsShown() then
        DFUI.gui.Samples.source=nil DFUI.gui.Samples.ask:Hide() self:Refresh()
    elseif self.styleBar and self.styleBar:IsShown() then self:Styles(false)
    elseif self.v2 and (self.origin or self.pageReturn) then self:BackPage()
    elseif self.origin then self:Search(nil,true)
    elseif self.v2 and self.current.name~="概览" then self:Open("概览")
    else self.base.mainFrame:Hide() self.base.titleFrame:Hide() end
end
function W:InitActions()
    local b=self.base
    if not S.panel then S:Build() end
    S.settingsTab:Hide()
    S.heading:Hide()
    S.quickLabel:Hide()
    S.headerLine:Hide()
    S.footerLine:Hide()
    S.keyHint:Hide()
    local quickX=120
    for _,btn in ipairs(S.quickButtons) do
        local width=btn:GetWidth()>74 and 80 or 54
        place(btn,S.panel,quickX,471)
        btn:SetWidth(width)
        self:Font(btn.text,12,width-8)
        quickX=quickX+width+3
    end
    place(S.status,S.panel,23,477)
    for i,btn in ipairs({S.prevPage,S.nextPage}) do
        btn:ClearAllPoints()
        btn:SetPoint("TOPRIGHT",S.panel,"TOPRIGHT",i==1 and -103 or -20,-471)
    end
    for _,r in pairs(S.entries) do
        r.search=nil
    end
    local title=b.titleFrame
    local edit=S.edit
    edit:SetParent(title)
    edit:SetHeight(30)
    local hint,clear=edit.hint,edit.clearButton
    self:Font(edit,DFUI.Typography.body)
    self.placeholder=hint
    hint:SetText(DFUI.L("搜索设置名称或设置键"))
    self:Font(self.placeholder,DFUI.Typography.body)
    self.settingsTab=place(T.CreateButton(title,S.tabLabels.settings,80,30,true),title,16,self.headerHeight-30)
    self.settingsTab:SetScript("OnClick",function()
        if W.origin then W:ExitSearch()
        elseif W.typing then W:CancelTyping()
        elseif not b.mainFrame:IsShown() then b:OpenConfig() end
    end)
    self:Font(self.settingsTab.text,13,66)
    for i,btn in ipairs({S.recentButton,S.changedButton}) do
        btn:SetParent(title)
        btn:SetWidth(i==1 and 110 or 140) btn:SetHeight(30)
        place(btn,title,100+114*(i-1),self.headerHeight-30)
        self:Font(btn.text,13,btn:GetWidth()-14)
    end
    self.back=place(button(title,"返回结果",110,function()
        if W.v2 then W:BackPage() else W:Search(nil,true) end
    end),title,362,35)
    self.back:Hide()
    -- 1.12 lacks the retail HasFocus API. Mirror SearchBoxTemplate
    -- from the edit box events without changing the user's query.
    local focused=false
    local function updateSearchIcon()
        local active=edit:GetText()~="" or (W.v2 and focused)
        if W.v2 then
            local shade=active and 1 or .6
            edit.glass:SetVertexColor(shade,shade,shade)
        end
        if active then clear:Show() else clear:Hide() end
    end
    edit:SetScript("OnTextChanged",function()
        updateSearchIcon()
        if not W.settingText then
            -- 1.12 can deliver SetText("") after the directory is already open.
            if W.v2 and W.searching and W.searched=="" and edit:GetText()=="" then
                W:StopTyping()
                return
            end
            S.pendingOnly=nil
            if W.v2 and edit:GetText()=="" and not S.recent and not S.changed then
                if W.origin then W:ExitSearch() else W:StopTyping() end
            elseif edit:GetText()=="" then W:Search()
            -- 客户端可能在下一帧才通知程序写入的文字，已搜索过的内容不再重搜。
            elseif W.searching and edit:GetText()==W.searched then W:StopTyping()
            else W:QueueSearch() end
        end
    end)
    edit:SetScript("OnEditFocusGained",function()
        focused=true
        updateSearchIcon()
        W.placeholder:Hide()
    end)
    edit:SetScript("OnEditFocusLost",function()
        focused=false
        W.blurred=true
        updateSearchIcon()
        if edit:GetText()=="" then W.placeholder:Show() end
    end)
    if self.v2 then
        clear:SetScript("OnClick",function() W:StopTyping() edit:SetText("") edit:ClearFocus() end)
    end
    edit:SetScript("OnEscapePressed",function()
        edit:ClearFocus()
        if W.origin or W.typing or W.modal:IsShown() or T.DropDownOpen() then W:Escape() end
    end)
    if self.v2 then
        local function moveResult(delta)
            if W.typing then W:Search() end
            if not W.searching or not S.results[1] then return end
            local n=table.getn(S.results)
            local i=(W.resultIndex or (delta<0 and n+1 or 0))+delta
            if i<1 then i=n elseif i>n then i=1 end
            if i>(W.limit or 24) then
                W.limit=math.ceil(i/24)*24
                W:Results(true)
            end
            local row=W.resultRows[i]
            if row then
                W.resultIndex=i
                W:HighlightResult(row)
                W.base:SyncScrollRange(math.max(0,row.yTop-36))
                S:Flash(row)
            end
        end
        edit:SetScript("OnTabPressed",function() moveResult(IsShiftKeyDown() and -1 or 1) end)
        -- Keep keyboard focus on the edit box. Never capture gameplay keys on the panel.
        edit:SetScript("OnKeyDown",function()
            if focused and (arg1=="UP" or arg1=="DOWN") then moveResult(arg1=="UP" and -1 or 1) end
        end)
    end
    edit:SetScript("OnEnterPressed",function()
        if W.typing then W:Search() end
        if not W.searching then W:Search() elseif W.v2 then S:Jump(S.results[W.resultIndex or 1]) else S:Jump(S.rows[1].entry) end
    end)
    self.settingText=true
    edit:SetText("")
    self.settingText=nil
    place(S.clearButton,S.panel,588,15)
    S.clearButton:SetWidth(96)
    S.clearButton:SetScript("OnClick",function() W:ClearFilters() end)
    S.closeButton.text:SetText(DFUI.L("返回"))
    S.closeButton:SetScript("OnClick",function() W:ExitSearch() end)
    local hint=T.CreateText(S.panel,"groupTitle","搜索结果")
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
        row:SetHeight(50)
        row.reset:ClearAllPoints()
        row.reset:SetPoint("RIGHT",row,"RIGHT",-6,0)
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
    m.text=T.CreateText(m,"body")
    m.text:SetWidth(680)
    m.text:SetPoint("CENTER",m,"CENTER",0,48)
    m.yes=button(m,"确认",124,function()
        local action,guard=m.action,m.guard
        m:Hide()
        if action and valid(guard) then action() else W:Feedback("设置已变化，请重新确认") end
    end)
    m.yes:SetPoint("CENTER",m,"CENTER",-72,-40)
    button(m,"取消",124,function() m:Hide() end):SetPoint("CENTER",m,"CENTER",72,-40)
    m:SetScript("OnHide",function()
        m.action,m.guard=nil,nil
        if m.resume then m.resume:Hide() end
    end)
    m:Hide()
    self:Style(m.text,"body",nil,680)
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

-- Keep long lists of pending automations clear of the confirmation controls.
local function resumeList(m,active)
    if not m.resume then
        local list=CreateFrame("Frame",nil,m)
        m.resume=list
        list:SetAllPoints(m)
        list.labels={}
        for i=1,6 do
            local label=T.CreateText(list,"body")
            label:SetPoint("CENTER",list,"CENTER",0,-89-(i-1)*26)
            list.labels[i]=label
        end
        list.prev=button(list,"<",40,function() list:Draw(list.page-1) end)
        list.next=button(list,">",40,function() list:Draw(list.page+1) end)
        list.prev:SetPoint("CENTER",list,"CENTER",-190,-40)
        list.next:SetPoint("CENTER",list,"CENTER",190,-40)
        function list:Draw(page)
            local pages=math.ceil(table.getn(self.items)/6)
            self.page=math.min(pages,math.max(1,page))
            for i,label in ipairs(self.labels) do
                label:SetText(self.items[(self.page-1)*6+i] or "")
                W:Font(label,13,640)
            end
            if self.page>1 then self.prev:Show() else self.prev:Hide() end
            if self.page<pages then self.next:Show() else self.next:Hide() end
            m.text:SetText(self.heading..(pages>1 and "  "..self.page.." / "..pages or ""))
        end
        list:SetScript("OnHide",function() list.items=nil end)
    end
    local list=m.resume
    list.items,list.heading=active,m.text:GetText()
    list:Draw(1)
    list:Show()
end

-- Guard user clicks only. Restoring, importing and macros keep their own policies.
function W:GuardChoice(m,k,value,apply)
    local r=S.entries[m.."."..k]
    if not r or (not r.widget and not r.workspaceControl) or (value==S:Values(r) and m~="Loot" and not S:RestoresScheme(r.id,value)) then return false end
    local c=DFUI_PlatesCharacter
    if self.v2 and m=="Nameplates" and (k=="renderMode" or k=="enabled") and
        (self.draft or c and (c.pendingStyle or c.pendingScene)) then
        S:Sync(r)
        self:Feedback("请先处理姓名板草稿或待重载计划")
        return true
    end
    if (m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external" then
        S:Sync(r)
        self:Feedback(DFUI.L("此设置由外部插件控制"),"error")
        return true
    end
    local text=S:ChoiceWarning(r.id,value)
    local active,snapshot
    if m=="Assist" and value and (k=="masterOn" or k=="enabled") then
        active={}
        local db=DFUI.tempDB.Assist
        snapshot=DFUI.Tweaks.Clone(db)
        if (k=="enabled" or db.enabled~=false) and (k=="masterOn" or db.masterOn~=false) then
            for _,id in ipairs(DFUI.Assist.order) do
                if db[id]==true then
                    local entry=S.entries["Assist."..id]
                    local mod=DFUI.Assist.modules[id]
                    table.insert(active,entry and S:Title(entry) or mod and mod.title or id)
                end
            end
        end
        text=table.getn(active)>0 and DFUI.L("将恢复以下辅助") or DFUI.L("确认启用这项自动操作？")
    elseif value and m=="Assist" and string.find(k,"^auto") then
        text="确认启用这项自动操作？"
    end
    if not text then return false end
    if r.workspaceControl or r.widget.text then S:Sync(r) else r.widget:SetChecked((S:Values(r))) end
    self:Ask(r,S:Title(r).."\n\n"..DFUI.L(text),function()
        if snapshot and not W.SameSnapshot(snapshot,DFUI.tempDB.Assist) then
            W:Feedback("设置已变化，请重新确认")
            return
        end
        if apply then apply() else S:Write(m,k,value,r.tab==4) end
        S:Sync(r)
        if S.elements then S.elements:RefreshDependencies() end
        W:Refresh()
    end)
    if active and active[1] then resumeList(self.modal,active) end
    return true
end
