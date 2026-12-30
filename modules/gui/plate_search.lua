-- DFUI native controls use the same typed catalog as the renderer.
local S,P,D,T=DFUI.gui.Settings,DFUI.Plates,DFUI.PlateSettings,DFUI.tools
local function ui(key) return D:SceneText(key) end
-- The selected plate language can differ from both the client and its font pack.
-- Use the bundled subset only for static translations, never unit names or input.
local function translatedFont(lang)
    if lang~=GetLocale() and (lang=="koKR" or lang=="ruRU" or lang=="zhTW") then
        return DFUI:GetInfoOrCons("font").."PlateLabels.ttf"
    end
end
local groups,sections={},{}
local function kind(d)
    if d.kind=="boolean" then return "checkbox" end
    if d.kind=="choice" or d.key=="minImprovements" then return "dropdown" end
    if d.kind=="number" then return "text" end
    return d.kind
end
-- Split the editor by player task without renumbering the persisted catalog.
local groupKeys={1,2,3,"combatColors","casts","plateTimers",7,"nameStyle","barStyle","markerStyle","targetStyle",
    "healthText","debuffs","sharedTimers"}
local editorGroups={
    prioritizeDebuffs=13,
    showHP=12,hpAlign=12,hpFormat=12,estimateHP=12,minImprovements=12,minDamageFraction=12,shortNumbers=12,
    showDebuffs=13,debuffPosition=13,estimateDebuffs=13,debuffOffset=13,debuffSize=13,debuffSpacing=13,debuffStacks=13,
    ownDebuffs=13,debuffFilter=13,debuffBlacklist=13,debuffWhitelist=13,useSharedTimers=14,comboPoints=10,
    unitFont=8,unitFontSize=8,fontStyle=8,shortNames=8,useUnitFont=8,friendlyNameClass=8,guildName=8,
    plateLayout=9,width=9,healthOffset=9,healthHeight=9,healthTexture=9,verticalHealth=9,
    totemIcons=10,raidAnchor=10,raidX=10,raidY=10,raidSize=10,
    targetGlow=11,glowColor=11,targetZoom=11,zoomBonus=11,inactiveAlpha=11,targetHighlight=11,highlightColor=11,
}
for i,key in ipairs(groupKeys) do groups[i]=D:Text("zhCN",key) sections[i]={} end
for _,field in ipairs(P.fields) do
    local d=field.def
    local group=editorGroups[d.key] or (d.group==6 and d.mod=="Cooldowns" and 14) or d.group
    local r=S:Add("full",field.path,18,groups[group],D:Label("zhCN",d),D.zhHints[d.id or d.key])
    r.oldGroup=D:Text("zhCN",d.group)
    r.legacy=D:Label("enUS",d).." "..(D.zhFormerLabels[d.id] or "")
    if d.key=="plateLayout" then r.legacy=r.legacy.." 紧凑布局 巨龙布局 Dragonflight layout" end
    r.kind,r.default,r.live,r.field=kind(d),field.default,true,field
    field.record=r
    r.editorGroup=group
    table.insert(sections[group],field)
end

function S:PlateStore(r)
    local t=P.active and P.active.values
    local w=self.base and self.base.workspace
    if w and w.draft and P:SceneBound(w.draft) then t=w.draft.values end
    local parts=r.field.parts
    if not t then return end
    for i=1,table.getn(parts)-1 do t=t[parts[i]] end
    return t,parts[table.getn(parts)]
end
function S:PlateMode(key)
    if string.find(key,"nameOnlyThrough") then return 2 end
    if string.find(key,"importantCasts") or string.find(key,"attackMarker") or string.find(key,"prioritizeDebuffs") then return 4 end
    if string.find(key,"friendlynpc") then return 5 end
    if string.find(key,"neutral") then return 6 end
    if key=="nameplates.showhostile" then return 1 end
    if string.find(key,"friend") then return 2 end
    if string.find(key,"notargalpha") or string.find(key,"targetcastbar") then return 3 end
    if string.find(key,"npc") then return 4 end
    if string.find(key,"target") or string.find(key,"glow") or string.find(key,"enemy") then return 1 end
end
-- The editor selects by frame identity. A canvas in the settings preview
-- cannot be selected, even when it is currently drawing a nameplate.
local function plateSample()
    local interaction=DFUI.Interaction
    local editor=type(interaction)=="table" and interaction.editor
    if not editor or type(interaction.OpenAt)~="function" then return end
    if type(editor.collect)=="function" then
        local frames,labels=editor.collect()
        for _,frame in ipairs(frames) do
            if labels and labels[frame]=="姓名板样例" then return frame end
        end
    end
    -- The editor's own nameplate sample, when its panel data is loaded.
    local panels=DFUI.gui.EditPanels
    return panels and panels.PlateSample
end

local folds={{"edit","大小与位置"},{"more","更多选项"},{"global","单独配色与字体"}}
local function plateGroups(work)
    local rows,byKey,byGroup={},{},{}
    local tiers,shared=DFUI.gui.SettingTiers,DFUI.gui.SettingRows
    for _,field in ipairs(P.fields) do byKey[field.def.key]=field.record end
    for _,spec in ipairs(D.commonRows) do
        local lead=byKey[spec[1]]
        local group={key=spec[1],title=D.commonLabels[spec[2]] or DFUI.L(spec[2]),lead=lead}
        byGroup[shared[lead.id] or lead.id]=group
        table.insert(rows,group)
    end
    for _,spec in ipairs(folds) do
        local group={key=spec[1],title=DFUI.Presets.L(spec[2])}
        byGroup[group.key]=group
        table.insert(rows,group)
    end
    -- Preserve the order of the original controls within each fold. Basic
    -- mode switches sharing a SettingRows ID are not character draft fields.
    for _,section in ipairs(work.current.groups) do
        for _,id in ipairs(section.ids) do
            local r=S.entries[id]
            if r and r.field then
                local group=byGroup[tiers[id]] or byGroup[shared[id] or id] or byGroup.more
                if r==group.lead then table.insert(group,1,r) else table.insert(group,r) end
            end
        end
    end
    return rows
end

-- Keep these separate from work.rows (original widgets) and work.lines
-- (recycled by other pages). A field can be edited from either control.
local comboByField={}
local function shortName(r)
    local key=D.commonOptions[r.field.def.key]
    return D.commonLabels[key] or DFUI.L(key)
end
local function createCombo(work,group)
    local line=CreateFrame("Frame",nil,work.content)
    local skin=DFUI.gui.SettingsSkin
    line.button=T.CreateButton(line,"+",26,26,true,DFUI.Typography.gold)
    line.button:SetPoint("LEFT",line,"LEFT",10,0)
    -- The name toggles details too. Leave a gap before the first value.
    line.button:SetHitRectInsets(0,-200,-4,-4)
    -- A leaf edit does not relayout the list. Keep the draft mark out of
    -- the wrapping title so adding it cannot increase the line height.
    line.mark=T.CreateText(line,"body","|cff99d9ff*|r")
    line.mark:SetPoint("CENTER",line,"LEFT",40,0)
    line.text=T.CreateText(line,"body")
    line.text:SetPoint("LEFT",line,"LEFT",47,0)
    line.text:SetJustifyH("LEFT")
    line.text:SetWidth(190)
    line.text:SetTextColor(unpack(DFUI.Typography.gold))
    line.button:SetScript("OnEnter",function()
        GameTooltip:SetOwner(line.button,"ANCHOR_RIGHT")
        GameTooltip:SetText(DFUI.L(group.open and "收起" or "展开").."  "..group.title)
        GameTooltip:Show()
    end)
    line.button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    for _,r in ipairs(group) do comboByField[r.field]=line end

    local function stage(r,value)
        if not line:IsShown() or not work.base.mainFrame:IsShown() or not S:CanEditPlate(r) then return end
        -- Edit has a direct repair path for invalid saves. Common controls
        -- must only stage a draft, even when a field needs repair.
        if P.active.firstInvalid then
            work:Feedback(ui("fix").."  "..S:Title(P.active.firstInvalid.record),"error")
        elseif not S:Blocked(r) then work:Stage(r.field,value) end
        line:Sync()
    end
    local function dropdown(items,choose)
        local b=T.CreateIndiDropDown(line,"",items,180,30,choose)
        b.dfWorkspace=true
        skin.MenuArrow(b)
        return b
    end
    local function position(b,x,width)
        b:ClearAllPoints()
        b:SetPoint("LEFT",line,"LEFT",x,0)
        b:SetWidth(width)
    end
    local function choice(r)
        local b=dropdown(r.field.def.spec,function(value) stage(r,value) end)
        b.choiceLabel=function(value) return D:Text(GetLocale(),value) end
        function b:Sync(x,width,config)
            position(self,x,width)
            self.selectedValue=config[r.field.def.key]
            local label=self.choiceLabel(self.selectedValue)
            if D.commonOptions[r.field.def.key] then label=shortName(r).." · "..label end
            skin.ChoiceLabel(self,label)
            if S:Blocked(r) then self:Disable() else self:Enable() end
        end
        return b
    end
    local first,second=group[1],group[2]
    if second.kind=="dropdown" then
        if first.kind=="dropdown" then
            line.left=choice(first)
        else
            line.check=T.CreateIndiCheckbox(line,nil,"")
            position(line.check,247.5,30)
            line.check:SetHeight(29)
            skin.Checkbox(line.check)
            line.check:SetScript("OnClick",function() stage(first,line.check:GetChecked() and "1" or "0") end)
        end
        line.right=choice(second)
    else
        local items={}
        for _,r in ipairs(group) do table.insert(items,r.id) end
        local function toggle(id)
            local b=line.menu
            local open=b.popup:IsShown()
            stage(S.entries[id],b.isItemChecked(id) and "0" or "1")
            -- Changing a parent rebuilds the page and dismisses the popup.
            -- Keep the same menu open for the next selection.
            if open and not b.popup:IsShown() and line:IsShown() then b:GetScript("OnClick")() end
        end
        local b=dropdown(items,toggle)
        line.menu=b
        b.isItemChecked=function(id) return S:Values(S.entries[id])=="1" end
        b.choiceLabel=function(id) return shortName(S.entries[id]) end
        local entries={}
        for _,child in ipairs({b.popup:GetChildren()}) do
            if child.itemText then entries[child.itemText]=child end
        end
        function b:Sync(x,width)
            position(self,x,width)
            self.selectedValue=nil
            local names={}
            for _,r in ipairs(group) do
                local entry=entries[r.id]
                local blocked=S:Blocked(r)
                if entry then
                    if blocked then entry:Disable() else entry:Enable() end
                end
                if not blocked and self.isItemChecked(r.id) then table.insert(names,shortName(r)) end
            end
            local label=names[1] and table.concat(names,", ") or DFUI.L("无")
            local parent=S:PlateParent(first)
            if parent then
                local name=parent.field and D:Label(GetLocale(),parent.field.def) or S:Title(parent)
                label=DFUI.L("请先开启").."「"..name.."」"
                self:Disable()
            else self:Enable() end
            skin.ChoiceLabel(self,label)
        end
    end
    function line:Sync()
        local title=group.title
        if D:RequiresEnhanced(first.field.def) and not SUPERWOW_VERSION then title=title.." · SuperWoW" end
        self.mark:Hide()
        if work.draft then
            for _,delta in ipairs(work.draft.rows) do
                if comboByField[delta.field]==self then self.mark:Show() break end
            end
        end
        self.text:SetText(title)
        self.button.text:SetText(group.open and "-" or "+")
        local x=work.plateSide and 179 or 247.5
        local room=work.listWidth-x-(work.plateSide and 6 or 16)
        self.text:SetWidth(x-57)
        self.button:SetHitRectInsets(0,36-x+10,-4,-4)
        if self.check then position(self.check,x,30) end
        if self.menu then
            self.menu:Sync(x,room)
        else
            -- The typed draft decodes legacy "1"/"0" visibility as show/hide.
            local config=P:SceneBound(work.draft) and work.draft.config or P.active.config
            local offset=36
            if self.left then
                offset=math.floor((room+8)/2)
                self.left:Sync(x,offset-8,config)
            else self.check:SetChecked(config[first.field.def.key]) end
            self.right:Sync(x+offset,room-offset,config)
        end
    end
    return line
end

local function plateLine(work,group,y,changed)
    if group.key=="edit" and work:HUDTarget("full.nameplates.width") then
        return work:HUDLinks("完整姓名板",y)
    end
    local frame=group.key=="edit" and plateSample()
    local top=y
    local function edit()
        if frame and frame==plateSample() then DFUI.Interaction:OpenAt(frame) end
    end
    local function toggle()
        group.open=not group.open
        work:Refresh()
        -- A fold can be the very last visible line. Reveal its first input
        -- without moving the page when it already fits below the heading.
        if group.open then
            local first=work.rows[group[1].id]
            local bottom=work.base.scrollFrame:GetVerticalScroll()+work.viewportHeight
            if first and first:IsShown() and first.yTop+first:GetHeight()>bottom then
                work.base:SyncScrollRange(top)
            end
        end
    end
    if group.lead then
        local line=group.line or createCombo(work,group)
        group.line=line
        line.button:SetScript("OnClick",toggle)
        line:Sync()
        y=work:Place(line,y,math.max(40,
            work:TextHeight(line.text,line.text:GetWidth())+12))
    else
        local caption=group.title.."  ·  "..table.getn(group)
        if not group.open and changed then
            for _,r in ipairs(group) do
                if changed[r.field] then caption="|cff99d9ff* |r"..caption break end
            end
        end
        y=work:Line(y,caption,group.open and "收起" or "展开",toggle,
            frame and DFUI.Presets.L("编辑模式"),frame and edit)
    end
    if group.open then
        for _,r in ipairs(group) do y=work:Row(r,y) end
    end
    return y
end

-- plate_search loads before workspace_v2. Login calls RefreshPlateButton
-- after both files load, even if the old panel button was never built.
local function attachCommon(work)
    if not work or not work.ShowRows or work.plateTiersAttached then return end
    work.plateTiersAttached=true
    local showRows,rows,started=work.ShowRows
    -- Resolve the active tab before allocating preview and scroll space.
    function work:PreparePlate(name,id)
        if not DFUI_CUR_PROFILE.__simple then started=nil return end
        if name~="完整姓名板" or self.review then return end
        -- A previous visit in full view may have left another tab selected.
        -- Respect explicit jumps and subsequent tab clicks in either view.
        if not started then
            rows=rows or plateGroups(self)
            for _,group in ipairs(rows) do group.open=nil end
            started=true
            if not id then
                self.plateTab,self.plateScroll[1]=1,0
                for i,tab in ipairs(self.tabs) do DFUI.gui.SettingsSkin.Tab(tab,i==1) end
            end
        end
        if self.plateTab~=1 then return end
        for _,group in ipairs(rows) do if group.open then return end end
        return true
    end
    function work:ShowRows(name,id)
        if name~="完整姓名板" or not DFUI_CUR_PROFILE.__simple or self.review or self.plateTab~=1 or not rows then
            return showRows(self,name,id)
        end
        self.base.selectedTab=9
        local changed
        if self.draft then
            changed={}
            for _,delta in ipairs(self.draft.rows) do changed[delta.field]=true end
        end
        local y=10
        for _,group in ipairs(rows) do
            if group.lead and not group[2] then
                y=self:Row(group.lead,y)
            else
                y=plateLine(self,group,y,changed)
            end
        end
        self:EndList(y,self.plateScroll[1])
        if id=="Nameplates.renderMode" then S:Flash(self.modeButton) end
    end
end

function S:RefreshPlateButton()
    if P.active then attachCommon(DFUI.gui.Workspace) end
    local button=self.plateButton
    if not button then return end
    local db=DFUI.tempDB.Nameplates
    local reason
    if DFUI_Libs.libnameplate:Mode()=="external" then reason="外部插件已接管姓名板"
    elseif not db.enabled then reason="请先启用姓名板模块"
    elseif db.renderMode~="full" then reason="请选择「完整」模式并重载界面"
    elseif not P.active then reason="重载后可打开完整姓名板设置" end
    if reason and P.active and P.active.config.reloadMarker and db.renderMode~="full" then
        reason="! 切换模式后请重载界面"
    end
    button.text:SetText(DFUI.L(reason or "DFUI 完整姓名板设置"))
    if reason then button:Disable() else button:Enable() end
end
function S:CanEditPlate(r)
    return P.active and DFUI_Libs.libnameplate:Mode()=="full" and r.field
end
function S:ResetPlate(r)
    return self:CanEditPlate(r) and P:Edit(r.field,r.default) or false
end
function S:LocatePlate(r)
    local f=P.active.gui
    f.footer:Hide()
    f.group,f.focus=r.editorGroup,r.field
    f:Refresh()
    self:Flash(f.controls[r.field].input)
end

local function place(w,parent,x,y)
    w:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    return w
end
local muted=DFUI.Typography.hint

-- Match the category panels on the parent tab. Only the sample gets the preview skin.
local function divider(parent,x,y,width)
    local line=place(parent:CreateTexture(nil,"ARTWORK"),parent,x,y)
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetWidth(width) line:SetHeight(1)
    line:SetVertexColor(.48,.33,.09,.25)
end

local function button(parent,text,x,y,width,fn)
    local b=place(T.CreateButton(parent,text,width,30),parent,x,y)
    b:SetScript("OnClick",fn)
    return b
end
local function unsupported(d)
    return D:RequiresEnhanced(d) and not SUPERWOW_VERSION
end
-- Only a deliberate menu selection queues a preset. Hover paints a sample
-- without changing the preview picker, its saved page or combat settings.
function P:HoverScene(scene)
    local samples=DFUI.gui.Samples
    if samples.hoverScene==scene then return end
    samples.hoverScene=scene
    if samples.shown and samples.kind=="Plate" then samples:Repaint() end
end
function P:SelectScene(index)
    local work=S.base.workspace
    local footer
    if work and work.current and work.current.name=="完整姓名板" and not work.searching then
        if not work.styleBar or not work.styleBar:IsShown() then work:Styles(true) end
        footer=work.styleBar
    elseif S.detail and S.detail.footer then
        footer=S.detail.footer
        if not footer:IsShown() then footer:Show() S.detail:Layout() end
    end
    if footer then footer.selectScene(index) return true end
end
local function createRow(f,field)
    local d,r=field.def,field.record
    local row=CreateFrame("Frame",nil,f)
    row:SetWidth(796) row:SetHeight(34)
    row.label=T.CreateFont(row,DFUI.Typography.body,"",nil,"LEFT")
    row.label:SetPoint("LEFT",row,"LEFT",0,0)
    -- This label belongs to the plate profile even when the GUI font changes.
    T.UntrackFont(row.label)
    local w
    local function commit(value)
        if d.key=="menuFontSize" and not (S.base.workspace and S.base.workspace.v2) then f.focus=field end
        if r.kind=="list" and S.base.workspace and not string.find(value,"%S") and S:Values(r)~="" then
            w:SetText((S:Values(r)))
            S.base.workspace:Ask(r,D:Label(D:SceneLanguage(),d).."\n\n"..ui("clearList"),function() P:Edit(field,"") end)
            return
        end
        if not P:Edit(field,value) then
            f:Refresh()
            local detail=ui("invalid")
            if d.kind=="number" then detail=ui("range").." "..d.spec[1].."–"..d.spec[2]
            elseif d.kind=="color" then detail="RGBA 0–1" end
            f:Count(detail,true)
        end
    end
    if r.kind=="checkbox" then
        w=T.CreateIndiCheckbox(row,nil,"")
        if not S.base.workspace then
            T.CheckboxArea(w,438,0,1)
            w:SetScript("OnEnter",function() row:GetScript("OnEnter")() end)
            w:SetScript("OnLeave",function() GameTooltip:Hide() end)
        end
        w:SetScript("OnClick",function() commit(w:GetChecked() and "1" or "0") end)
    elseif r.kind=="dropdown" then
        local items={}
        for _,value in ipairs(d.spec) do table.insert(items,tostring(value)) end
        w=T.CreateIndiDropDown(row,nil,items,230,30,commit)
        w.choiceLabel=function(value)
            if value=="dragonflight" then return ui("layoutOnly") end
            return D:Text(P.active.config.settingsLanguage,value)
        end
    else
        w=T.CreateEditBox(row,230,30,false,false,d.kind=="list" and 4096 or 96)
        w:SetTextInsets(5,5,2,2)
        if d.kind=="number" then w:SetJustifyH("CENTER") end
        w:SetScript("OnEnterPressed",function() local value=w:GetText() w:ClearFocus() commit(value) end)
        w:SetScript("OnEscapePressed",function() w:ClearFocus() f:Refresh() end)
        w:SetScript("OnEditFocusLost",function() w:SetText((S:Values(r))) end)
        if d.kind=="color" then
            local chip=CreateFrame("Button",nil,row)
            chip:SetPoint("LEFT",row,"LEFT",406,0)
            chip:SetWidth(22) chip:SetHeight(22)
            row.chip=chip
            row.swatch=chip:CreateTexture(nil,"ARTWORK")
            row.swatch:SetAllPoints(chip)
            chip:SetScript("OnClick",function()
                local picker=ColorPickerFrame
                if not picker or not OpacitySliderFrame or picker:IsShown() then return end
                local state=P.active
                local original=S:Values(r)
                local work=S.base and S.base.workspace
                local config=work and work.draft and work.draft.config or state.config
                local history=work and S:HistoryCopy()
                local undo=work and work.undo
                local db=DFUI.tempDB
                local profile=DFUI_CUR_PROFILE[UnitName("player")]
                local function sameOwner()
                    return P.active==state and db==DFUI.tempDB and profile==DFUI_CUR_PROFILE[UnitName("player")]
                        and S:CanEditPlate(r)
                end
                local ready=false
                local function update()
                    if not ready or not sameOwner() then return end
                    local red,green,blue=picker:GetColorRGB()
                    commit(string.format("%.3f,%.3f,%.3f,%.3f",red,green,blue,1-OpacitySliderFrame:GetValue()))
                end
                picker.hasOpacity=1
                picker.opacity=1-config[d.key.."Alpha"]
                picker.func,picker.opacityFunc=update,update
                picker.cancelFunc=function()
                    ready=false
                    if sameOwner() then
                        commit(original)
                        if work then
                            S:RestoreHistory(history)
                            work.undo=undo
                            work:Feedback(ui("cancelColor"))
                        end
                    end
                end
                picker:SetColorRGB(unpack(config[d.key]))
                ShowUIPanel(picker)
                ready=true
            end)
        end
    end
    row:EnableMouse(true)
    row:SetScript("OnEnter",function()
        GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
        GameTooltip:SetText(D:Label(P.active.config.settingsLanguage,d))
        local note=S:Detail(r)
        if note and note~="" then GameTooltip:AddLine(note,1,1,1,1) end
        if d.key=="menuFont" or d.key=="unitFont" or d.key=="timerFont" then
            local c=P.active.config
            local path,fallback=D:FontPath(c[d.key],GetLocale(),c.regionFont)
            if d.key=="unitFont" and not c.useUnitFont then
                path,fallback=D:FontPath(c.menuFont,GetLocale(),c.regionFont)
                GameTooltip:AddLine(ui("menuFace"))
            end
            GameTooltip:AddLine(ui("selectedFont").."  "..c[d.key],1,1,1)
            GameTooltip:AddLine(ui(fallback and "fallbackFile" or "fontFile").."  "..path,1,.82,0)
        end
        if d.group==6 and d.mod=="Cooldowns" then GameTooltip:AddLine(ui("timerReq")) end
        if d.kind=="number" then GameTooltip:AddLine(ui("enterSave"),unpack(muted)) end
        if d.kind=="list" then GameTooltip:AddLine(ui("listInput").." · "..ui("enterSave")) end
        if d.kind=="color" then GameTooltip:AddLine(ui("colorInput")) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function() GameTooltip:Hide() end)
    row.input=w
    w:SetPoint("LEFT",row,"LEFT",438,0)
    row.reset=button(row,ui("resetField"),680,0,116,function() S:ResetPlate(r) end)
    row.reset:ClearAllPoints()
    row.reset:SetPoint("LEFT",row,"LEFT",680,0)
    function row:Sync(c)
        local combo=comboByField[field]
        if combo and combo:IsShown() then combo:Sync() end
        self.reset.text:SetText(ui("resetField"))
        local value=S:Values(r)
        local label=D:Label(c.settingsLanguage,d)
        local work=S.base and S.base.workspace
        if d.key=="friendlyNameOnly" and c.settingsLanguage==GetLocale() and work and work.v2 and work.current
            and work.current.name=="完整姓名板" and work.plateTab==1 and DFUI_CUR_PROFILE.__simple
            and not work.searching and not work.review then
            label=D.commonLabels["满血友方只显示姓名"]
        end
        local fallback=translatedFont(c.settingsLanguage)
        -- The static translation subset has parentheses but no middle dot.
        if unsupported(d) then label=label..(fallback and " (SuperWoW)" or " · SuperWoW") end
        if r.kind=="text" and not (S.base.workspace and f==S.base.workspace.content) then label=label.." ("..d.spec[1].."–"..d.spec[2]..")" end
        local font=fallback or D:FontPath(c.menuFont,GetLocale(),c.regionFont)
        if S.base.workspace and f==S.base.workspace.content then
            local workspace=S.base.workspace
            local size=c.menuFontSize
            if workspace.v2 and size==12 then
                -- Keep explicit profile sizes (including 12) and unsaved choices.
                local source=workspace.draft and workspace.draft.source or
                    (DFUI_PlatesCharacter and DFUI_PlatesCharacter.config)
                local global=source and source.global
                if type(global)~="table" or global.font_size==nil then
                    size=math.max(11,T.ScaledSize(DFUI.Typography.style.body.size))
                end
            end
            self.label:SetFont(font,size,"")
            DFUI.Typography.Shadow(self.label)
        else self.label:SetFont(font,c.menuFontSize,"") end
        self.fullLabel=label
        self.label:SetText(DFUI.TruncateToWidth(label,394,self.label))
        if r.kind=="checkbox" then w:SetChecked(value=="1")
        elseif r.kind=="dropdown" then
            if value=="1" and (d.key=="showHostile" or d.key=="showFriendly") then value="show"
            elseif value=="0" then value="hide" end
            w.selectedValue=value
            local display=w.choiceLabel(value)
            w.dfMenuFont=fallback
            local path=fallback or T.GUIFont()
            local size=DFUI.Typography.Fit(display,w:GetWidth()-16,path,T.ScaledSize(DFUI.Typography.style.value.size),"",10)
            w.text:SetFont(path,size,"")
            w.text:SetText(display)
        else
            w:SetText(value)
            if self.swatch then
                local rgb=c[d.key]
                self.swatch:SetTexture(rgb[1],rgb[2],rgb[3],c[d.key.."Alpha"])
            end
        end
        if S:Different(r) or P.active.repaired[field] then
            self.reset:Show()
            T.ButtonRole(self.reset,"danger")
        else
            self.reset:Hide()
        end
    end
    return row
end

-- One content area. Keep the original scroll child attached, with its position intact.
function P:CreateSettingsRow(parent,field)
    return createRow(parent,field)
end
function S:ShowPlate()
    local base=self.base
    self:Dismiss()
    T.CloseDropDown()
    if base.OpenConfig then base:OpenConfig() end
    if base.workspace then return base.workspace:Open("完整姓名板") end
    if base.selectedTab~=9 then base:SelectTab(9) end
    if self.detail then return end
    base:StopScroll()
    local f=P.active.gui or P:CreateEditor()
    P.active.gui=f
    self.detail=f
    f.previousScroll=base.scrollFrame:GetVerticalScroll()
    base.scrollFrame:Hide()
    base.slider:Hide()
    base.panelTitle:SetText(DFUI.L("完整姓名板"))
    self:ShowTopics(nil)
    if base.wheelHint then base.wheelHint:Hide() end
    local samples=DFUI.gui.Samples
    f.footer:Hide()
    samples:Tab(9)
    if not samples.shown then f:Layout() end
    f:Show()
end
function S:LeavePlate()
    local f,base=self.detail,self.base
    if not f then return end
    self.detail=nil
    T.CloseDropDown()
    self:Dismiss()
    f:Hide()
    base.panelTitle:SetText(base.tabs[9])
    self:ShowTopics(9)
    if base.wheelHint then base.wheelHint:Show() end
    base.scrollFrame:Show()
    base.slider:Show()
    local samples=DFUI.gui.Samples
    if base.mainFrame:IsShown() then samples:Tab(9) end
    base:SyncScrollRange(f.previousScroll)
end

function P:BuildStyleTools(f,footer)
    divider(footer,0,0,796)
    local samples=DFUI.gui.Samples
    local account={}
    local function accountButton(label,x,width,fn)
        local b=button(footer,ui(label),x,42,width,fn)
        b.plateKey=label
        table.insert(account,b)
        return b
    end
    f.status=place(T.CreateText(footer,"note"),footer,168,11)
    f.status:SetWidth(624)
    local names=D.sceneOrder
    local function status(message)
        f.status:SetText(DFUI.TruncateToWidth(message,622,f.status))
    end
    local function pick()
        local char=DFUI_PlatesCharacter
        local key=char and D.scenes[char.pendingScene] and char.pendingScene or names[P:SceneIndex()]
        footer.picker.selectedValue=key
        footer.picker.text:SetText(DFUI.TruncateToWidth(ui(key),128,footer.picker.text))
        status(ui(char and char.pendingScene and "reload" or "scope"))
    end
    local function selectScene(i)
        f.confirm=nil
        local ok,reason=P:QueueScene(names[i])
        pick()
        if not ok then status(ui(reason or "failed")) return end
        if samples.shown then samples:Select("Plate",7+i) end
    end
    footer.selectScene=selectScene
    footer.picker=place(T.CreateIndiDropDown(footer,nil,names,152,30,function(value)
        for i,label in ipairs(names) do if label==value then selectScene(i) return end end
    end),footer,0,4)
    footer.picker.choiceLabel=function(value) return ui(value) end
    footer.picker:SetChoiceHover(function(value) P:HoverScene(value) end)
    local step=footer.picker.StepChoice
    function footer.picker:StepChoice(delta)
        if not self.selectedValue then self.selectedValue=names[1] end
        step(self,delta)
        pick()
    end
    footer:SetScript("OnShow",function() footer:SyncLabels() end)
    footer:SetScript("OnHide",function() f.confirm=nil P:HoverScene(nil) end)
    local profile=place(T.CreateEditBox(footer,248,30,false,false,64),footer,0,42)
    profile:SetTextInsets(5,5,2,2)
    footer.profile=profile
    table.insert(account,profile)
    local function profiles()
        local names={}
        for name,v in pairs(DFUI_PlatesAccount.profiles) do
            if type(name)=="string" and type(v)=="table" then table.insert(names,name) end
        end
        table.sort(names)
        for i,name in ipairs(names) do
            if name==profile:GetText() then profile:SetText(names[math.mod(i,table.getn(names))+1]) return end
        end
        profile:SetText(names[1] or "")
    end
    profiles()
    profile:SetScript("OnTextChanged",function() f.confirm=nil end)
    profile:SetScript("OnEscapePressed",function() f.confirm=nil profile:ClearFocus() end)
    accountButton("next",258,96,function() f.confirm=nil profiles() status(ui("useStyle")) end)
    accountButton("save",366,134,function()
        if not P.active or DFUI_Libs.libnameplate:Mode()~="full" then return end
        local name=profile:GetText()
        if not string.find(name,"%S") or string.find(name,"[%c|]") then status(ui("badName")) return end
        local raw=DFUI_PlatesCharacter.config
        local bad=P:Read(raw).firstInvalid
        if bad then status(ui("fix").."  "..D:Label(D:SceneLanguage(),bad.def)) return end
        local saved=DFUI_PlatesAccount.profiles
        if saved[name] and f.confirm~=name then
            f.confirm=name
            status(ui("overwrite"))
            return
        end
        f.confirm=nil
        saved[name]=DFUI.Tweaks.Clone(raw)
        status(ui("saved").."  "..name)
    end)
    accountButton("useStyle",512,136,function()
        local ok,reason,bad=P:Apply(DFUI_PlatesAccount.profiles[profile:GetText()])
        pick()
        if bad then status(ui("fix").."  "..D:Label(D:SceneLanguage(),bad.def)) return end
        status(ok and ui("applied") or reason=="noChanges" and ui("none") or ui("missing"))
    end)
    accountButton("undo",660,136,function()
        local ok,reason,bad=P:UndoSelection()
        pick()
        if ok and samples.shown and samples.kind=="Plate" then
            local mode=4
            for i,name in ipairs(names) do if name==footer.picker.selectedValue then mode=7+i end end
            samples:Select("Plate",mode)
        end
        if bad then status(ui("fix").."  "..D:Label(D:SceneLanguage(),bad.def)) return end
        if not ok or not DFUI_PlatesCharacter.pendingScene then
            status(ui(ok and "undone" or reason=="noChanges" and "none" or "noUndo"))
        end
    end)
    function footer:SyncLabels()
        local lang=D:SceneLanguage()
        pick()
        if self.lang==lang then return end
        self.lang=lang
        for _,b in ipairs(account) do
            if b.plateKey then b.text:SetText(DFUI.TruncateToWidth(ui(b.plateKey),b:GetWidth()-12,b.text)) end
        end
    end
    footer:SyncLabels()
end

function P:CreateEditor()
    local base=S.base
    local f=CreateFrame("Frame","DFUIPlateEditor",base.mainFrame)
    f:Hide()
    f:SetWidth(840)
    f:EnableMouse(true)
    DFUI.gui.SettingsSkin.Inset(f,.07)
    f.controls,f.group,f.page={},1,1
    divider(f,15,44,f:GetWidth()-30)
    f.count=T.CreateText(f,"note")
    f.count:SetPoint("LEFT",f,"TOPLEFT",252,-25)
    local picker=place(T.CreateIndiDropDown(f,nil,groups,218,30,function(value)
        for i,group in ipairs(groups) do if value==group then f.group=i end end
        f.page,f.focus=1,nil
        f:Refresh()
    end),f,20,10)
    picker.choiceLabel=function(value,i) return D:Text(P.active.config.settingsLanguage,groupKeys[i]) end
    f.picker=picker
    local function turn(n)
        f.page=math.max(1,math.min(f.pages,f.page+n))
        f.focus=nil
        f:Refresh()
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function() turn(arg1>0 and -1 or 1) end)
    f.prev=button(f,"<",338,10,38,function() turn(-1) end)
    local page=T.CreateText(f,"body")
    page:SetPoint("CENTER",f,"TOP",0,-25)
    f.next=button(f,">",464,10,38,function() turn(1) end)
    f.back=button(f,"返回施法与姓名板",648,10,172,function() S:LeavePlate() end)
    local footer=CreateFrame("Frame",nil,f)
    footer:SetWidth(796) footer:SetHeight(80)
    footer:SetPoint("BOTTOM",f,"BOTTOM",0,10)
    footer:Hide()
    f.footer=footer
    self:BuildStyleTools(f,footer)
    f.styles=button(f,ui("styles"),522,10,114,function()
        T.CloseDropDown()
        if footer:IsShown() then footer.profile:ClearFocus() footer:Hide() else footer:Show() end
        f:Layout()
    end)
    function f:Count(text,warning)
        local path=T.GUIFont()
        self.count:SetFont(path,DFUI.Typography.Fit(text,80,path,T.ScaledSize(13),"",10),"")
        if warning then self.count:SetTextColor(1, .6, .2) else self.count:SetTextColor(unpack(muted)) end
        self.count:SetText(text)
    end
    function f:Layout()
        local samples=DFUI.gui.Samples
        local top=samples:ContentTop()
        local height=base.mainFrame:GetHeight()-top-28
        self:ClearAllPoints()
        self:SetPoint("TOP",base.mainFrame,"TOP",0,-top)
        self:SetHeight(height)
        local first=self.focus or self.first
        self.focus=first
        self:Refresh()
    end
    function f:Refresh()
        local c=P.active.config
        self.confirm=nil
        local stride=math.max(36,math.ceil(c.menuFontSize*1.2)+10)
        local firstY=53
        local available=self:GetHeight()-firstY-12
        if footer:IsShown() then available=available-footer:GetHeight() end
        self.rows=math.max(1,math.floor(available/stride))
        self.styles.text:SetText(ui(footer:IsShown() and "fold" or "styles"))
        local list={}
        for _,field in ipairs(sections[self.group]) do
            if c.showUnsupported or not unsupported(field.def) or field==self.focus then
                table.insert(list,field)
                if self.focus==field then self.page=math.ceil(table.getn(list)/self.rows) end
            end
        end
        self.pages=math.max(1,math.ceil(table.getn(list)/self.rows))
        self.page=math.min(self.pages,self.page)
        if P.active.invalid>0 then self:Count("! "..P.active.invalid,true)
        else self:Count(tostring(table.getn(list))) end
        picker.selectedValue=groups[self.group]
        local group=D:Text(c.settingsLanguage,groupKeys[self.group])
        local path=T.GUIFont()
        picker.text:SetFont(path,DFUI.Typography.Fit(group,198,path,T.ScaledSize(DFUI.Typography.style.value.size),"",10),"")
        picker.text:SetText(DFUI.TruncateToWidth(group,198,picker.text))
        page:SetText(self.page.." / "..self.pages)
        if self.page>1 then self.prev:Enable() else self.prev:Disable() end
        if self.page<self.pages then self.next:Enable() else self.next:Disable() end
        footer:SyncLabels()
        for _,row in pairs(self.controls) do row:Hide() end
        local offset=(self.page-1)*self.rows
        self.first=list[offset+1]
        for i=1,self.rows do
            local field=list[offset+i]
            if field then
                local row=self.controls[field] or createRow(self,field)
                self.controls[field]=row
                row:ClearAllPoints()
                row:SetHeight(stride-2)
                place(row,self,20,firstY+(i-1)*stride)
                row:Sync(c)
                row:Show()
            end
        end
    end
    return f
end
