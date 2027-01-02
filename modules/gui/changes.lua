-- Saved independently of the exportable profiles. Only explicit edits enter the log.
local S,T=DFUI.gui.Settings,DFUI.tools
-- Only new setting IDs from the release notes belong here. No writes on
-- startup, search, default reset, or profile import. Both TOCs share this key.
local releases={
    ["2.4"]={"Chat.rememberChannel","PersonalResource.enabled","Dispel.enabled"},
    ["2.3"]={"WorldMap.zoneLevels","Map.showWear","Ui.controlWarn","Bags.poisonClick",
        "Raid.ownHots","Raid.ownShield","full.dfui.controlMarker",
        "Cast.showPushback","Auras.watchBars","TradeSkill.shareMaterials",
        "TradeSkill.craftProgress","Merchant.bulkBuy"}
}
function S:ReleaseSettings()
    local version=DFUI:GetInfoOrCons("version")
    return releases[version],version
end
function S:UnreadSetting(r,version)
    if not r or not version or type(DFUI_DB_SETUP)~="table" then return end
    local all=DFUI_DB_SETUP.settingsRead
    local read=type(all)=="table" and all[version]
    local id=r.id
    if type(read)=="table" and read[id]==true then return end
    if id=="Ui.controlWarn" and type(HasFullControl)~="function" then return end
    if r.m=="Raid" or id=="Bags.poisonClick" then
        local _,class=UnitClass("player")
        if id=="Bags.poisonClick" and class~="ROGUE" then return end
        if id=="Raid.ownShield" and class~="PRIEST" then return end
        if id=="Raid.ownHots" and class~="PRIEST" and class~="DRUID" then return end
    end
    local w=r.widget
    if w and (w.isDisabled or w.dfParentOff or w.dfExternal or w.dfChoiceDisabled) then return end
    return not self:Reason(r)
end
function S:ReadSetting(r,version)
    local ids,current=self:ReleaseSettings()
    if current~=version or not ids or not self:UnreadSetting(r,version) then return end
    for _,id in ipairs(ids) do
        if self.entries[id]==r then
            local all=DFUI_DB_SETUP.settingsRead
            if type(all)~="table" then all={} DFUI_DB_SETUP.settingsRead=all end
            if type(all[version])~="table" then all[version]={} end
            all[version][id]=true
            return
        end
    end
end

local function profile()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
local function history()
    if type(DFUI_SettingsHistory)~="table" then DFUI_SettingsHistory={} end
    local name=profile()
    if type(DFUI_SettingsHistory[name])~="table" then DFUI_SettingsHistory[name]={} end
    return DFUI_SettingsHistory[name]
end
function S:Favorite(id,toggle)
    local list=DFUI_SettingsHistory and DFUI_SettingsHistory[profile()]
    local fav=type(list)=="table" and list.favorites
    if toggle then
        list=history()
        if type(fav)~="table" then fav={} list.favorites=fav end
        fav[id]=not fav[id] or nil
    end
    return type(fav)=="table" and fav[id]
end
function S:Remember(id)
    local w=self.base and self.base.workspace
    if w and w.comboLead then id=w.comboLead end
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

-- 两个下拉框沿用旧档案的五个布尔值。读取和打开面板不迁移档案。
local auto={"手动拾取","自动拾取","自动，Shift 手动"}
local bind={"每次询问","仅单人自动确认","单人和组队自动确认"}
S.lootChoices={autoloot=auto,autopickup_bop=bind}
local function lootValue(key)
    local db=DFUI.tempDB
    if key=="autoloot" then
        if db.SuperWoW.shiftloot then return auto[3] end
        return (db.SuperWoW.autoloot or db.Loot.autoloot) and auto[2] or auto[1]
    end
    if db.Assist.autoBoP then return bind[3] end
    return db.Loot.autopickup_bop and bind[2] or bind[1]
end

function S:LootStatus(key)
    local db=DFUI.tempDB
    if key=="autoloot" then
        if DFUI:SupportsAutoLoot() then
            if db.SuperWoW.shiftloot then return "SuperWoW · 按住 Shift 暂停" end
            if db.SuperWoW.autoloot then return "SuperWoW 自动拾取" end
        end
        if db.SuperWoW.shiftloot or db.SuperWoW.autoloot then
            if db.Loot.autoloot and db.Loot.enabled then return "SuperWoW 不可用 · DFUI 自动拾取" end
            return "SuperWoW 不可用 · 当前手动拾取"
        end
        if not db.Loot.enabled then return "拾取模块已关闭","Loot.enabled" end
        if db.Loot.autoloot then return "DFUI 自动拾取" end
        return "按住 Shift 可快速拾取"
    end
    if DFUI.Assist:IsEnabled("autoBoP") then return "辅助功能 · 含组队" end
    if db.Assist.autoBoP then
        local status=db.Loot.autopickup_bop and db.Loot.enabled and "辅助已暂停 · 仅单人自动确认" or "辅助已暂停 · 当前每次询问"
        return status,db.Assist.enabled and "Assist.masterOn" or "Assist.enabled"
    end
    if db.Loot.autopickup_bop and not db.Loot.enabled then return "拾取模块已关闭 · 当前每次询问","Loot.enabled" end
end

-- 迁移旧的扩展专用选择时，同名选项也可能需要切换到可用的拾取方式。
local function needsFallback(id,choice)
    return id=="Loot.autoloot" and choice==auto[2] and not DFUI:SupportsAutoLoot()
        and DFUI.tempDB.SuperWoW.autoloot and not DFUI.tempDB.Loot.autoloot
end

-- 单独改过职业颜色后，重选当前预设用来恢复整套颜色。
function S:RestoresScheme(id,value)
    return id=="Colors.colorScheme" and value==DFUI:GetTempDB("Colors","colorScheme")
        and DFUI.ColorSchemeEdited and DFUI.ColorSchemeEdited(value)
end

local function writeLoot(key,choice)
    local delivered=true
    local function set(m,k,value)
        if DFUI:GetTempDB(m,k)==value then return false end
        if DFUI:SetTempDB(m,k,value)==false then delivered=false end
        return true
    end
    if key=="autoloot" then
        local regular=choice==auto[2]
        local shift=set("SuperWoW","shiftloot",choice==auto[3])
        local extension=set("SuperWoW","autoloot",regular and DFUI:SupportsAutoLoot() or false)
        set("Loot",key,regular)
        -- 先完成互斥选择，再一次性通知扩展，避免短暂切到另一种模式。
        if (extension or shift or choice==auto[1]) and DFUI.gui.SuperWoW then
            DFUI.gui.SuperWoW:ApplyAutoloot()
        end
    else
        set("Assist","autoBoP",choice==bind[3])
        set("Loot",key,choice==bind[2])
    end
    return delivered
end

function S:Write(m,k,v,silent)
    local native=self.entries[m.."."..k]
    local extensions=self.base and self.base.workspace and self.base.workspace.extensions
    if native and native.extension then
        if not extensions then return false end
        return extensions:Write(native,v)
    end
    if m=="SuperWoW" and native and extensions then
        local reason=extensions:SuperReason(k)
        if reason then
            native.swLock=reason
            self:Sync(native)
            self.base.workspace:Feedback(reason,"error")
            return false
        end
    end
    if self:RestoresScheme(m.."."..k,v) then
        DFUI.RestoreColorScheme(v)
        for _,item in pairs(self.entries) do if item.m=="Colors" then self:Sync(item) end end
        if self.OnEdit then self:OnEdit(m,k) end
        return
    end
    local art=m=="Bars" and k=="showGryphoon" and DFUI.Presets:BarPreference()
    local delivered
    local mode=m=="Loot" and self.lootChoices[k] and type(v)=="string"
    local before=mode and lootValue(k) or DFUI:ControlValue(m,k)
    if mode then
        local choices=self.lootChoices[k]
        if v~=choices[1] and v~=choices[2] and v~=choices[3] then return end
        if v==before and not needsFallback(m.."."..k,v) then return end
        if v==auto[3] and not DFUI:SupportsAutoLoot() then self:Sync(self.entries[m.."."..k]) return end
        delivered=writeLoot(k,v)
    elseif silent then DFUI:SetTempDBNoCallback(m,k,v)
    else delivered=DFUI:SetTempDB(m,k,v) end
    local after=mode and lootValue(k) or DFUI:ControlValue(m,k)
    local w=self.base and self.base.workspace
    local entry=self.entries and self.entries[m.."."..k]
    if w and entry and delivered~=nil then w:Delivery(entry,delivered) end
    if mode or not same(before,after) then
        if m=="SuperWoW" and DFUI.gui.SuperWoW and (DFUI.gui.SuperWoW:ApplySetting(k)==false or
            (extensions and not extensions:VerifySuper(k,after))) then
            DFUI:SetTempDBNoCallback(m,k,before)
            if entry then self:Sync(entry) end
            if w then w:Feedback("应用失败，请重载重试","error") end
            return false
        end
        DFUI.tools.CloseHelp()
        if self.elements and (mode or (m=="Player" and k=="textShow") or (m=="Assist" and (k=="autoBoP" or k=="masterOn"))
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
        if w then w:Changed(entry,before,after,art) end
        if self.TrackGlobalLook then self:TrackGlobalLook(m,k) end
        if m=="Nameplates" and (k=="renderMode" or k=="enabled") then self:RefreshPlateButton() end
        -- Both native and workspace controls write here. Update the children
        -- before the next click, even on a full page that isn't remounted.
        if self.elements and not (w and w.batch) and (type(after)=="boolean" or (m=="Auras" and (k=="buffBarMode" or k=="partyEnhanced")) or (m=="Colors" and k=="statusTextMode")
            or (m=="Raid" and (k=="combineGroups" or k=="partyMode" or k=="hideParty"))
            or (m=="Mini" and k=="noPartyPercent") or (m=="Bars" and k=="mainBarGrid")
            or (m=="Chat" and k=="blizzardButtons")
            or (m=="Bags" and (k=="inventoryMode" or k=="hoverShow" or k=="rememberStock"))) then
            self.elements:RefreshDependencies()
        end
        if self.OnEdit then self:OnEdit(m,k) end
    end
    return delivered
end

-- Explicit edits from outside the options window also update an existing control.
function S:Shortcut(m,k,v)
    self:Write(m,k,v)
    local r=self.entries[m.."."..k]
    if r then self:Sync(r) end
    if self.panel and self.panel:IsShown() then self:Refresh(true) end
end

function S:Values(r)
    if r.extension then return r.native,r.extension[3] end
    if r.m=="Loot" and self.lootChoices[r.k] then return lootValue(r.k),self.lootChoices[r.k][1] end
    if r.m=="full" then
        local store,key=self:PlateStore(r)
        return store and store[key],r.default
    end
    return DFUI:ControlValue(r.m,r.k),DFUI.defaults[r.m][r.k][1]
end
function S:Different(r)
    if r.extension and r.native==nil then return false end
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
    return DFUI.L(formatValue(r,v))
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
    return DFUI.L(formatValue(r,v))
end
function S:PrepareFilter()
    if self.recent then
        for _,r in pairs(self.entries) do r.order=nil end
        for i,id in ipairs(history()) do
            if id=="SuperWoW.autoloot" or id=="SuperWoW.shiftloot" then id="Loot.autoloot"
            elseif id=="Assist.autoBoP" then id="Loot.autopickup_bop" end
            local r=self.entries[id]
            if r and not r.order then r.order=i end
        end
    end
end
-- Compare only fields actually managed by the selected preset. An installed
-- preset can differ from the factory defaults without any personal edits.
function S:PersonalEdit(r,owned)
    local m,k,v=r.m,r.k
    if r.field then
        if not DFUI.Plates.active then return false end
        m,k="Plate",r.field.def.key
        v=DFUI.Plates.active.config[k]
    end
    local saved=owned and owned[m] and owned[m][k]
    if not saved then return false end
    if not r.field then v=DFUI:GetTempDB(m,k) end
    return saved.manual or not same(v,saved.applied)
end
function S:Include(r)
    if self.changed=="personal" then return self:PersonalEdit(r,DFUI.Presets:State().owned) end
    return (not self.pendingOnly or self.base.workspace.pending[r.id]) and (not self.recent or r.order) and (not self.changed or self:Different(r))
end

local function externalPlates(r)
    return (r.m=="Nameplates" or r.id=="Ui.showPlates") and DFUI_Libs.libnameplate:Mode()=="external"
end

function S:SyncWorkspaceControl(r)
    local w=r.workspaceControl
    if not w then return end
    if r.extension and r.native==nil then w:Hide() return end
    local v=self:Values(r)
    w.isDisabled=r.widget and r.widget.isDisabled
    -- The workspace has its own plate selector. The original tab's widget
    -- does not carry its lock when a rejected edit synchronizes both controls.
    w.dfExternal=externalPlates(r) or (r.widget and r.widget.dfExternal)
    local enabled=not (w.isDisabled or w.dfExternal)
    if enabled and w.Enable then w:Enable()
    elseif not enabled and w.Disable then w:Disable()
    else w:EnableMouse(enabled) end
    if not enabled and w.popup then w.popup:Hide() end
    w:SetAlpha(enabled and 1 or .55)
    if w.dfSettingChoices then w:RefreshChoice(v)
    elseif w.valueText then w:RefreshValue(v)
    else w:SetChecked(v) end
end

function S:Sync(r)
    if r.workspaceControl then self:SyncWorkspaceControl(r) end
    local w=r.widget
    -- 自定义页未创建时仍须同步运行设置，不为此打开整页。
    -- The raid editor can toggle its module before the switch grid exists.
    -- Its checkbox reads the current profile when first constructed.
    if not w and (r.tab==4 or r.pendingKind~="custom") then return end
    local v=DFUI:ControlValue(r.m,r.k)
    if r.m=="Loot" and self.lootChoices[r.k] then
        w:RefreshChoice(lootValue(r.k))
    elseif r.tab==16 then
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
    if id=="Loot.autoloot" then
        if value==auto[3] then return "松开 Shift 自动拾取，按住 Shift 手动拾取。需要 SuperWoW 支持。" end
        if value==auto[2] then return DFUI:SupportsAutoLoot() and "启用 SuperWoW 自动拾取。扩展不可用时由 DFUI 拾取。" or "启用 DFUI 自动拾取。" end
    elseif id=="Loot.autopickup_bop" then
        if value==bind[3] then return "组队时也将自动确认拾取绑定。需要开启辅助功能及其总开关。" end
        if value==bind[2] then return "仅在单人时自动确认拾取绑定，不受辅助总开关影响。" end
    end
    if id=="Loot.enabled" and value and not DFUI.tempDB.Loot.enabled then
        local p,sw=DFUI.Presets,DFUI:SupportsAutoLoot()
        local items=p:LootWarnings(p:LootActions(DFUI.tempDB,sw),p:LootActions(DFUI.tempDB,sw,true))
        if items[1] then return DFUI.L("重载后将恢复以下操作").."\n"..table.concat(items,"\n") end
    end
    if id=="Chat.history" and not value then return warnings[id] end
    if self:RestoresScheme(id,value) then return warnings[id] end
    if id=="Colors.colorScheme" then return "切换配色方案会替换当前档案的职业颜色" end
end

function S:GuardChoice(m,k,value,fromSearch)
    local work=self.base and self.base.workspace
    if m=="Loot" and k=="autoloot" and value==auto[3] and not DFUI:SupportsAutoLoot() then
        self:Sync(self.entries["Loot.autoloot"])
        local msg="当前客户端不支持 Shift 手动模式，请启用支持自动拾取的 SuperWoW。"
        if work then work:Feedback(msg) else DFUI.Assist.Print(msg) end
        return true
    end
    if work then return work:GuardChoice(m,k,value) end
    local id=m.."."..k
    local warning=self:ChoiceWarning(id,value)
    if not warning then return false end
    local r=self.entries[id]
    if not r then return false end
    self:Sync(r)
    if value==self:Values(r) and not needsFallback(id,value) and not self:RestoresScheme(id,value) then return true end
    self:SizeResults()
    self.panel:Show()
    self:AskChange(r,warning,value)
    self.confirm.fromSearch=fromSearch
    return true
end

function S:ResetOne(r,confirmed)
    if r.swLock or r.extension and r.lock then return false end
    if externalPlates(r) then return false end
    if not self:Different(r) and not (r.field and DFUI.Plates.active and DFUI.Plates.active.repaired[r.field]) then return false end
    if r.m=="full" and not self:CanEditPlate(r) then return false end
    local warning=warnings[r.id] or (r.kind=="list" and "恢复后会清空该名单")
    if self.base.workspace and not r.field and r.tab~=4 then
        local _,v=self:Values(r)
        if v==true and ((r.m=="Assist" and string.find(r.k,"^auto")) or r.id=="Loot.autopickup_bop") then
            warning="恢复默认后将启用这项自动操作"
        end
    end
    if r.id=="Loot.enabled" then warning=self:ChoiceWarning(r.id,DFUI.defaults.Loot.enabled[1]) end
    if warning and not confirmed then return false,warning end
    if r.m=="full" then return self:ResetPlate(r) end
    local _,default=self:Values(r)
    self:Write(r.m,r.k,DFUI.Tweaks.Clone(default),r.tab==4)
    self:Sync(r)
    if self.elements then self.elements:RefreshDependencies() end
    return true
end

function S:PaintActions(b,r)
    if externalPlates(r) then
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
        T.ShowPanelTip(this,"ANCHOR_RIGHT",DFUI.L(self.tabLabels[key]),DFUI.L(filterTips[key]),DFUI.L("可与搜索和其他筛选条件一起使用。"))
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
    local text=T.CreateText(confirm,"body")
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
        yes.text:SetText(choice~=nil and DFUI.L("确认更改") or DFUI.L("确认恢复"))
        text:SetText(S:Title(r).."\n\n"..DFUI.L(reason))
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
        T.ButtonRole(reset,"danger")
        row.reset=reset
        reset:SetPoint("RIGHT",row,"RIGHT",-6,0)
        function reset:showTip()
            local r=self:GetParent().entry
            local _,v=S:Values(r)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.L("默认值").."  "..DFUI.L(formatValue(r,v)))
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
