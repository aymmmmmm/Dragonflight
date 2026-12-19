-- Saved independently of the exportable profiles. Only explicit edits enter the log.
local S,T=DFUI.gui.Settings,DFUI.tools
local function profile()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
local function history()
    if type(DFUI_SettingsHistory)~="table" then DFUI_SettingsHistory={} end
    local name=profile()
    if type(DFUI_SettingsHistory[name])~="table" then DFUI_SettingsHistory[name]={} end
    return DFUI_SettingsHistory[name]
end
function S:Remember(id)
    local list=history()
    if list[1]==id then return end
    for i=table.getn(list),1,-1 do
        if list[i]==id then table.remove(list,i) end
    end
    table.insert(list,1,id)
    while table.getn(list)>20 do table.remove(list) end
end

local function same(a,b)
    if a==b then return true end
    if type(a)~=type(b) then return false end
    if type(a)=="number" then return math.abs(a-b)<.000001 end
    if type(a)~="table" then return false end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end

function S:Write(m,k,v,silent)
    local before=DFUI:GetTempDB(m,k)
    if silent then DFUI:SetTempDBNoCallback(m,k,v) else DFUI:SetTempDB(m,k,v) end
    if not same(before,DFUI:GetTempDB(m,k)) then
        if m=="SuperWoW" and DFUI.gui.SuperWoW then DFUI.gui.SuperWoW:ApplySetting(k) end
        DFUI.tools.CloseHelp()
        if self.elements and ((m=="Player" and k=="textShow") or (m=="Assist" and (k=="autoBoP" or k=="masterOn"))
            or (m=="SuperWoW" and (k=="shiftloot" or k=="autoloot")) or (m=="Raid" and k=="compact")
            or (m=="ItemCompare" and k=="enableItemCompare")) then
            self.elements:RefreshHelpLabels()
        end
        if m=="Raid" and string.find(k,"^track%a+[1-8]$") then self:Remember("Raid.tracking")
        else self:Remember(m.."."..k) end
        if m=="Raid" and self.raidCard then
            if self.raidCard.applying then return end
            if k=="partyMode" then self.raidCard.revealPet=nil end
            if k=="enabled" or k=="partyMode" then self.raidCard:SyncMaster() end
            if (k=="tracking" or k=="partyMode") and not self.base.workspace then
                self.raidCard:Layout()
                if self.base.selectedTab==5 then
                    self.base.scrollFrame:UpdateScrollChildRect()
                    self.base:SyncScrollRange(self.base.scrollFrame:GetVerticalScroll())
                end
            end
            self.raidCard.draft=nil
            self.raidCard:PresetStatus()
        end
        -- Preset callbacks replace several class colours without individual callbacks.
        if m=="Colors" and k=="colorScheme" then
            for _,item in pairs(self.entries) do if item.m=="Colors" then self:Sync(item) end end
        end
        local w=self.base and self.base.workspace
        if w then w:Changed(self.entries[m.."."..k],before,DFUI:GetTempDB(m,k)) end
        if m=="Nameplates" and (k=="renderMode" or k=="enabled") then self:RefreshPlateButton() end
        if self.elements and ((m=="Auras" and k=="buffBarMode") or (m=="Colors" and k=="statusTextMode")) then
            self.elements:RefreshDependencies()
        end
        if self.OnEdit then self:OnEdit(m,k) end
    end
end

-- Explicit edits from outside the options window also update an existing control.
function S:Shortcut(m,k,v)
    self:Write(m,k,v)
    local r=self.entries[m.."."..k]
    if r then self:Sync(r) end
    if self.elements and type(v)=="boolean" then self.elements:RefreshDependencies() end
    if self.panel and self.panel:IsShown() then self:Refresh(true) end
end

function S:Values(r)
    if r.m=="full" then
        local store,key=self:PlateStore(r)
        return store and store[key],r.default
    end
    return DFUI:GetTempDB(r.m,r.k),DFUI.defaults[r.m][r.k][1]
end
function S:Different(r)
    local value,default=self:Values(r)
    if r.m=="full" then
        if value==nil then return false end
        if r.kind=="text" and tonumber(value) and tonumber(default) then
            return not same(tonumber(value),tonumber(default))
        end
        if r.kind=="color" then
            local function rgba(text)
                local t={}
                for part in string.gfind(text,"[^,]+") do table.insert(t,tonumber(part) or part) end
                return t
            end
            return not same(rgba(value),rgba(default))
        end
    end
    return not same(value,default)
end

local function formatValue(r,v)
    if v==nil then return "未加载" end
    if type(v)=="boolean" then return v and "开" or "关" end
    if r.kind=="checkbox" then return v=="1" and "开" or "关" end
    if type(v)=="table" then
        local spec=DFUI.defaults[r.m] and DFUI.defaults[r.m][r.k]
        if spec and spec[2]=="colour" and table.getn(v)==3 and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then
            local function channel(c) return math.floor(math.max(0,math.min(1,c))*255+.5) end
            return string.format("#%02X%02X%02X",channel(v[1]),channel(v[2]),channel(v[3]))
        end
        return table.concat(v,", ")
    end
    if r.kind=="list" then return v=="" and "空" or "已设置" end
    if r.m=="Assist" and string.find(r.k,"^roll") then
        local L=DFUI.Assist.L
        return ({[0]=L.rollPass,L.rollNeed,L.rollGreed,L.rollSkip})[v] or tostring(v)
    end
    local text=string.gsub(tostring(S:DisplayValue(r.m,r.k,v) or v),"|","||")
    return (string.gsub(text,"^.*\\",""))
end
function S:DefaultText(r)
    local _,v=self:Values(r)
    return formatValue(r,v)
end
function S:RestoreHistory(snapshot)
    local list=history()
    for i=table.getn(list),1,-1 do table.remove(list,i) end
    for i,id in ipairs(snapshot) do list[i]=id end
end
function S:HistoryCopy()
    return DFUI.Tweaks.Clone(history())
end
function S:ValueText(r)
    local v=self:Values(r)
    return formatValue(r,v)
end
function S:PrepareFilter()
    if self.recent then
        for _,r in pairs(self.entries) do r.order=nil end
        for i,id in ipairs(history()) do
            local r=self.entries[id]
            if r then r.order=i end
        end
    end
end
function S:Include(r)
    return (not self.pendingOnly or self.base.workspace.pending[r.id]) and (not self.recent or r.order) and (not self.changed or self:Different(r))
end

function S:Sync(r)
    local w=r.widget
    -- 自定义页未创建时仍须同步运行设置，不为此打开整页。
    if not w and r.pendingKind~="custom" then return end
    local v=DFUI:GetTempDB(r.m,r.k)
    if r.tab==16 then
        w:SetChecked(v)
        r.sync(v)
    elseif r.tab==6 then
        DFUI.gui.SuperWoW:SyncSetting(r.k,w,v)
    elseif r.tab==17 then
        if r.k=="targetArrowStyle" then DFUI.Assist.ApplyTargetArrowStyle() end
        if DFUI.Assist.RefreshPanel then DFUI.Assist.RefreshPanel(r.k) end
    elseif r.tab==4 or DFUI.defaults[r.m][r.k][2]=="checkbox" then
        w:SetChecked(v)
    elseif DFUI.defaults[r.m][r.k][2]=="dropdown" then
        w:RefreshChoice(v)
    elseif w.RefreshValue then w:RefreshValue(v) end
end

local warnings={
    ["Colors.colorScheme"]="恢复预设也会改写各职业颜色",
    ["Chat.history"]="关闭聊天历史会清除已保存的记录",
    ["Assist.masterOn"]="恢复总开关将重新启用已勾选的辅助",
    ["Assist.enabled"]="重载后可能重新启用已勾选的辅助",
}
-- Protect direct edits before writing. Search resets use the same confirmation layer.
function S:ChoiceWarning(id,value)
    if id=="Chat.history" and not value then return warnings[id] end
    if id=="Colors.colorScheme" then return "切换配色方案会替换当前档案的职业颜色" end
end

function S:GuardChoice(m,k,value,fromSearch)
    local work=self.base and self.base.workspace
    if work then return work:GuardChoice(m,k,value) end
    local id=m.."."..k
    local warning=self:ChoiceWarning(id,value)
    if not warning then return false end
    local r=self.entries[id]
    if not r then return false end
    self:Sync(r)
    if value==self:Values(r) then return true end
    self:SizeResults()
    self.panel:Show()
    self:AskChange(r,warning,value)
    self.confirm.fromSearch=fromSearch
    return true
end

function S:ResetOne(r,confirmed)
    if (r.m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external" then return false end
    if not self:Different(r) and not (r.field and DFUI.Plates.active and DFUI.Plates.active.repaired[r.field]) then return false end
    if r.m=="full" and not self:CanEditPlate(r) then return false end
    local warning=warnings[r.id] or (r.kind=="list" and "恢复后会清空该名单")
    if self.base.workspace and not r.field and r.tab~=4 then
        local _,v=self:Values(r)
        if v==true and ((r.m=="Assist" and string.find(r.k,"^auto")) or r.id=="Loot.autopickup_bop") then
            warning="恢复默认后将启用这项自动操作"
        end
    end
    if warning and not confirmed then return false,warning end
    if r.m=="full" then return self:ResetPlate(r) end
    local _,default=self:Values(r)
    self:Write(r.m,r.k,DFUI.Tweaks.Clone(default),r.tab==4)
    self:Sync(r)
    if self.elements then self.elements:RefreshDependencies() end
    return true
end

function S:PaintActions(b,r)
    if (r.m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external" then
        b.reset:Hide()
    elseif (self:Different(r) or (r.field and DFUI.Plates.active and DFUI.Plates.active.repaired[r.field])) and (r.m~="full" or self:CanEditPlate(r)) then
        b.reset:Show()
    else b.reset:Hide() end
end

S.tabLabels={settings="设置",recent="最近修改",changed="仅显示已更改项"}
local filterTips={
    recent="显示当前角色在此档案中最近修改的 20 项设置，包括已恢复默认值的设置。",
    changed="只显示当前值与默认值不同的设置。恢复默认值后，该设置会从列表中移除。",
}
function S:BindFilterTip(b,key)
    b:SetScript("OnEnter",function()
        T.ShowPanelTip(this,"ANCHOR_RIGHT",self.tabLabels[key],filterTips[key],"可与搜索和其他筛选条件一起使用。")
    end)
    b:SetScript("OnLeave",T.LeavePanelTip)
end

function S:BuildActions()
    local function toggle(key,x,width)
        local b=T.CreateButton(self.base.titleFrame,self.tabLabels[key],width,37,true)
        self:BindFilterTip(b,key)
        b:SetPoint("BOTTOMLEFT",self.base.titleFrame,"BOTTOMLEFT",x,0)
        b:SetScript("OnClick",function()
            if self.base.workspace then return self.base.workspace:Filter(key) end
            if self.confirm:IsShown() then return end
            self[key]=not self[key]
            if not self.recent and not self.changed and self.edit:GetText()=="" then self.panel:Hide()
            else self:Open() end
        end)
        self[key.."Button"]=b
    end
    toggle("recent",110,100)
    toggle("changed",215,140)
    local confirm=CreateFrame("Frame",nil,self.panel)
    confirm:SetFrameLevel(self.panel:GetFrameLevel()+8)
    confirm:SetAllPoints(self.panel)
    confirm:EnableMouse(true)
    confirm:EnableMouseWheel(true)
    confirm:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    confirm:SetBackdropColor(.055,.042,.034,1)
    local text=T.CreateFont(confirm,14,"",{1,.82,.35})
    confirm.message=text
    text:SetPoint("CENTER",confirm,"CENTER",0,36)
    local yes=T.CreateButton(confirm,"确认恢复",128,32)
    local no=T.CreateButton(confirm,"取消",128,32)
    yes:SetPoint("CENTER",confirm,"CENTER",-70,-48)
    no:SetPoint("CENTER",confirm,"CENTER",70,-48)
    confirm:Hide()
    self.confirm=confirm
    confirm.yes,confirm.no=yes,no
    function self:AskChange(r,reason,choice)
        self.edit:ClearFocus()
        confirm.pending,confirm.profile,confirm.db=r,profile(),DFUI.tempDB
        confirm.before,confirm.choice=self:Values(r),choice
        yes.text:SetText(choice~=nil and "确认更改" or "确认恢复")
        text:SetText(r.title.."\n\n"..reason)
        confirm:Show()
    end
    confirm:SetScript("OnHide",function()
        confirm.pending,confirm.db,confirm.profile=nil,nil,nil
        confirm.before,confirm.choice,confirm.fromSearch=nil,nil,nil
    end)
    local function cancel()
        local direct=confirm.choice~=nil and not confirm.fromSearch
        confirm:Hide()
        if direct then self.panel:Hide()
        elseif not self.base.workspace then self.edit:SetFocus() end
    end
    no:SetScript("OnClick",cancel)
    yes:SetScript("OnClick",function()
        local r=confirm.pending
        local current=r and profile()==confirm.profile and confirm.db==DFUI.tempDB
            and same(confirm.before,self:Values(r))
        local value=confirm.choice
        local fromSearch=confirm.fromSearch
        cancel()
        if not current then return end
        if value~=nil then
            if fromSearch then return self:Shortcut(r.m,r.k,value) end
            self:Write(r.m,r.k,value)
            self:Sync(r)
            return
        end
        self:ResetOne(r,true)
        self:Refresh(true)
    end)
    for _,row in ipairs(self.rows) do
        local reset=T.CreateButton(row,"恢复默认",104,24)
        row.reset=reset
        reset:SetPoint("RIGHT",row,"RIGHT",-6,0)
        function reset:showTip()
            local r=self:GetParent().entry
            local _,v=S:Values(r)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText("默认值  "..formatValue(r,v))
            GameTooltip:Show()
        end
        reset:SetScript("OnEnter",function() this:showTip() end)
        reset:SetScript("OnLeave",function() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end)
        reset:SetScript("OnClick",function()
            local r=this:GetParent().entry
            if self.base.workspace then return self.base.workspace:Reset(r) end
            local ok,reason=self:ResetOne(r)
            GameTooltip:Hide()
            if reason then
                self:AskChange(r,reason)
            elseif ok then self:Refresh(true) end
        end)
    end
end
