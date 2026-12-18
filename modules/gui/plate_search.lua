-- DFUI native controls use the same typed catalog as the renderer.
local S,P,D,T=DFUI.gui.Settings,DFUI.Plates,DFUI.PlateSettings,DFUI.tools
local function ui(key) return D:SceneText(key) end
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
    showDebuffs=13,debuffPosition=13,estimateDebuffs=13,debuffOffset=13,debuffSize=13,debuffStacks=13,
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
    if d.key=="plateLayout" then r.legacy=r.legacy.." 巨龙经典 Dragonflight Classic" end
    r.kind,r.default,r.live,r.field=kind(d),field.default,true,field
    field.record=r
    r.editorGroup=group
    table.insert(sections[group],field)
end

function S:PlateStore(r)
    local t=P.active and P.active.values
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
function S:RefreshPlateButton()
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
    button.text:SetText(reason or "DFUI 完整姓名板设置")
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
-- Only explicit choices in the full editor open a draft. Restoring a page,
-- loading a profile and browsing the basic preview must stay read-only.
function P:OpenScenePreview(index)
    if not self.active or DFUI_Libs.libnameplate:Mode()~="full" then return end
    local work=S.base.workspace
    local footer
    if work and work.current and work.current.name=="完整姓名板" and not work.searching then
        if not work.styleBar or not work.styleBar:IsShown() then work:Styles(true) end
        footer=work.styleBar
    elseif S.detail and S.detail.footer then
        footer=S.detail.footer
        if not footer:IsShown() then footer:Show() S.detail:Layout() end
    end
    if footer then footer.previewScene(index) return true end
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
        if d.key=="plateLayout" and value=="classicPreview" then
            -- This menu action is never a saved layout. Reset the control
            -- even if the preview is cancelled or blocked by invalid fields.
            row:Sync(P.active.config)
            P:OpenScenePreview(1)
            return
        end
        if d.key=="menuFontSize" then f.focus=field end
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
        if d.key=="plateLayout" then table.insert(items,2,"classicPreview") end
        w=T.CreateIndiDropDown(row,nil,items,230,30,commit)
        w.choiceLabel=function(value)
            if value=="classicPreview" then
                return w.selectedValue==value and ui("dragonflight") or ui("dragonflight").." · "..ui("preview")
            end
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
                picker.opacity=1-state.config[d.key.."Alpha"]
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
                picker:SetColorRGB(unpack(state.config[d.key]))
                ShowUIPanel(picker)
                ready=true
            end)
        end
    end
    row:EnableMouse(true)
    row:SetScript("OnEnter",function()
        GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
        GameTooltip:SetText(D:Label(P.active.config.settingsLanguage,d))
        if P.active.config.settingsLanguage=="zhCN" then
            GameTooltip:AddLine(r.note,1,1,1,1)
        elseif P.active.config.settingsLanguage~="enUS" then
            GameTooltip:AddLine(D:Label("enUS",d))
        end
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
        self.reset.text:SetText(ui("resetField"))
        local value=S:Values(r)
        local label=D:Label(c.settingsLanguage,d)
        if unsupported(d) then label=label.." · SuperWoW" end
        if r.kind=="text" and not (S.base.workspace and f==S.base.workspace.content) then label=label.." ("..d.spec[1].."–"..d.spec[2]..")" end
        local font=D:FontPath(c.menuFont,GetLocale(),c.regionFont)
        if S.base.workspace and f==S.base.workspace.content then
            self.label:SetFont(font,c.menuFontSize,"")
            DFUI.Typography.Shadow(self.label)
        else self.label:SetFont(font,c.menuFontSize,"OUTLINE") end
        self.fullLabel=label
        self.label:SetText(DFUI.TruncateToWidth(label,394,self.label))
        if r.kind=="checkbox" then w:SetChecked(value=="1")
        elseif r.kind=="dropdown" then
            if value=="1" and (d.key=="showHostile" or d.key=="showFriendly") then value="show"
            elseif value=="0" then value="hide" end
            -- The saved layout alone cannot identify a complete preset.
            -- Reuse the editor's exact diff, including retained offsets.
            if d.key=="plateLayout" and value=="dragonflight" then
                local plan=P:ClassicPreview()
                if plan and not plan.choices[1] then value="classicPreview" end
            end
            w.selectedValue=value
            local display=w.choiceLabel(value)
            local path=T.GUIFont()
            local size=DFUI.Typography.Fit(display,w:GetWidth()-16,path,T.ScaledSize(12),"OUTLINE",9)
            w.text:SetFont(path,size,"OUTLINE")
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
            self.reset.text:SetTextColor(unpack(DFUI.Typography.selected))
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
    base.panelTitle:SetText("完整姓名板")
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
    f.status=place(T.CreateFont(footer,13,"",muted),footer,300,11)
    f.status:SetWidth(490)
    local draft=CreateFrame("Frame",nil,footer)
    draft:SetWidth(796) draft:SetHeight(76)
    place(draft,footer,0,4)
    draft:Hide()
    footer.classic=draft
    local names=D.sceneOrder
    local function pick(i)
        footer.index=i
        footer.picker.selectedValue=names[i]
        footer.picker.text:SetText(DFUI.TruncateToWidth(ui(names[i]),128,footer.picker.text))
    end
    local function status(message)
        f.status:SetText(DFUI.TruncateToWidth(message,488,f.status))
    end
    local function close()
        f.confirm=nil
        if not draft.plan then return end
        if samples.classicPlan==draft.plan then
            samples.classicPlan,samples.pickScene,P.cancelScene=nil,nil,nil
        end
        draft.plan,draft.details,draft.cursor=nil,nil,1
        draft:Hide()
        footer.preview:Show()
        for _,b in ipairs(account) do b:Show() end
        f.status:Show()
        status(ui("scope"))
    end
    local function cancel()
        close()
        if samples.shown and samples.kind=="Plate" then samples:Select("Plate",4) end
    end
    footer:SetScript("OnHide",close)
    footer:SetScript("OnShow",function()
        footer:SyncLabels()
        pick(samples.kind=="Plate" and samples.mode>=8 and samples.mode-7 or 1)
    end)
    local labels={"layout","borders","combat","options"}
    local function describe(row)
        local lang=P.active.config.settingsLanguage
        local d=row.field.def
        local function display(v)
            if d.kind=="boolean" then return D:Text(lang,v=="1" and "yes" or "no") end
            return D:Text(lang,v)
        end
        return D:Label(lang,d).."   "..display(row.old).." → "..display(row.value)
    end
    local function sync()
        local plan=draft.plan
        local n=table.getn(plan.choices)
        local count=table.getn(plan.rows)
        draft.list.text:SetText(draft.details and ui("groups") or ui("items").." "..n)
        draft.compare.text:SetText(plan.compare and ui("preview") or ui("compare"))
        draft.apply.text:SetText(count>0 and ui("apply").." "..count or ui("none"))
        if count>0 and not plan.compare then draft.apply:Enable() else draft.apply:Disable() end
        if n>0 then draft.list:Enable() else draft.list:Disable() end
        for i,b in ipairs(draft.options) do
            local total,selected=0,0
            for _,row in ipairs(plan.choices) do
                if row.group==i then
                    total=total+1
                    if row.selected then selected=selected+1 end
                end
            end
            local mark=total==0 and "" or selected==0 and "[ ] " or selected==total and "[x] " or "[-] "
            local tally="  "..selected.."/"..total
            b.text:SetText(mark..DFUI.TruncateToWidth(ui(labels[i]),180-DFUI.MeasureWidth(mark..tally,b.text),b.text)..tally)
            if total>0 then b:Enable() else b:Disable() end
            if draft.details then b:Hide() else b:Show() end
        end
        if draft.details and n>0 then
            local row=plan.choices[draft.cursor]
            local desc=(row.selected and "[x] " or "[ ] ")..draft.cursor.."/"..n.."  "..describe(row)
            draft.item.text:SetText(DFUI.TruncateToWidth(desc,654,draft.item.text))
            draft.item:Show() draft.prev:Show() draft.next:Show()
        else draft.item:Hide() draft.prev:Hide() draft.next:Hide() end
    end
    local function preview(i,groups,excluded)
        if draft.plan and not P:SceneBound(draft.plan) then
            cancel()
            status(ui("stale"))
            return
        end
        local plan,reason,field=P:ScenePreview(D.sceneOrder[i],groups,excluded)
        if not plan then
            close()
            status(field and (ui("fix").."  "..D:Label(D:SceneLanguage(),field.def)) or ui(reason))
            return
        end
        if not groups or draft.cursor>table.getn(plan.choices) then draft.cursor,draft.details=1,nil end
        f.confirm=nil
        footer.profile:ClearFocus()
        if not samples.shown then
            if f==S.base.workspace then f.hideSample=false f:Refresh() else samples:Toggle() end
        end
        pick(i)
        draft.plan,samples.classicPlan,P.cancelScene=plan,plan,close
        samples.pickScene=preview
        footer.preview:Hide() f.status:Hide()
        for _,b in ipairs(account) do b:Hide() end
        draft:Show()
        sync()
        samples:Select("Plate",7+i)
    end
    footer.previewScene=preview
    footer.picker=place(T.CreateIndiDropDown(footer,nil,names,152,30,function(value)
        for i,label in ipairs(names) do if label==value then preview(i) return end end
    end),footer,0,4)
    footer.picker.choiceLabel=function(value) return ui(value) end
    pick(1)
    footer.preview=button(footer,ui("preview"),162,4,126,function()
        local mode=samples.kind=="Plate" and samples.mode
        preview(mode and mode>=8 and mode-7 or footer.index)
    end)
    draft.options={}
    local function option(i)
        return button(draft,ui(labels[i]),(i-1)*200,38,194,function()
            local groups,excluded=draft.plan.groups,draft.plan.excluded
            local any=false
            for _,row in ipairs(draft.plan.choices) do
                if row.group==i then
                    if row.selected then any=true end
                    excluded[row.field.path]=nil
                end
            end
            groups[i]=not any
            preview(footer.index,groups,excluded)
        end)
    end
    for i=1,4 do draft.options[i]=option(i) end
    draft.list=button(draft,ui("items"),162,0,162,function()
        draft.details=not draft.details
        sync()
    end)
    local function turn(step)
        local n=table.getn(draft.plan.choices)
        draft.cursor=math.mod(draft.cursor-1+step+n,n)+1
        sync()
    end
    draft.prev=button(draft,"<",0,38,50,function() turn(-1) end)
    draft.next=button(draft,">",746,38,50,function() turn(1) end)
    draft.item=button(draft,"",58,38,680,function()
        local plan=draft.plan
        local row=plan.choices[draft.cursor]
        if not plan.groups[row.group] then
            for _,other in ipairs(plan.choices) do
                if other.group==row.group then plan.excluded[other.field.path]=true end
            end
            plan.groups[row.group]=true
        end
        plan.excluded[row.field.path]=row.selected
        preview(footer.index,plan.groups,plan.excluded)
    end)
    draft.compare=button(draft,ui("compare"),334,0,144,function()
        draft.plan.compare=not draft.plan.compare
        sync()
        samples:Select("Plate",7+footer.index)
    end)
    draft.apply=button(draft,ui("apply"),488,0,168,function()
        local plan=draft.plan
        if not plan or plan.compare then return end
        local ok,reason=P:ApplyScene(plan)
        if reason=="stale" and P:SceneBound(plan) then
            preview(footer.index,plan.groups,plan.excluded)
            if draft.plan then draft.apply.text:SetText(ui("review")) end
            return
        end
        close()
        status(ok and (ui("applied").." · "..ui("scope")) or ui(reason=="noChanges" and "none" or reason or "failed"))
    end)
    draft.apply:SetScript("OnEnter",function()
        if not draft.plan then return end
        GameTooltip:SetOwner(draft.apply,"ANCHOR_RIGHT")
        GameTooltip:SetText(ui(names[footer.index]))
        GameTooltip:AddLine(ui("scope"),1,.82,0)
        local kept=D:Retained(draft.plan)
        if kept then GameTooltip:AddLine(kept,1,.82,0) end
        for _,row in ipairs(draft.plan.rows) do GameTooltip:AddLine(describe(row),1,1,1) end
        GameTooltip:Show()
    end)
    draft.apply:SetScript("OnLeave",function() GameTooltip:Hide() end)
    draft.cancel=button(draft,ui("cancel"),666,0,130,cancel)
    local elapsed=0
    draft:SetScript("OnUpdate",function()
        elapsed=elapsed+(arg1 or 0)
        if elapsed<.25 then return end
        elapsed=0
        if draft.plan and not P:SceneBound(draft.plan) then
            cancel()
            status(ui("stale"))
        end
    end)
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
    accountButton("next",258,96,function() close() profiles() status(ui("useStyle")) end)
    accountButton("save",366,134,function()
        if draft.plan or not P.active or DFUI_Libs.libnameplate:Mode()~="full" then return end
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
        close()
        local ok,reason,bad=P:Apply(DFUI_PlatesAccount.profiles[profile:GetText()])
        if bad then status(ui("fix").."  "..D:Label(D:SceneLanguage(),bad.def)) return end
        status(ok and (ui("applied").." · "..ui("scope")) or reason=="noChanges" and ui("none") or ui("missing"))
    end)
    accountButton("undo",660,136,function()
        close()
        local ok,reason,bad=P:Apply(DFUI_PlatesCharacter.previous)
        if bad then status(ui("fix").."  "..D:Label(D:SceneLanguage(),bad.def)) return end
        status(ui(ok and "undone" or reason=="noChanges" and "none" or "noUndo"))
    end)
    function footer:SyncLabels()
        local lang=D:SceneLanguage()
        if self.lang==lang then return end
        self.lang=lang
        for _,b in ipairs(account) do
            if b.plateKey then b.text:SetText(DFUI.TruncateToWidth(ui(b.plateKey),b:GetWidth()-12,b.text)) end
        end
        self.preview.text:SetText(ui("preview"))
        draft.cancel.text:SetText(ui("cancel"))
        pick(self.index or 1)
        if draft.plan then sync() end
        status(ui("scope"))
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
    f.count=T.CreateFont(f,13,"",muted)
    f.count:SetPoint("LEFT",f,"TOPLEFT",252,-25)
    local picker=place(T.CreateIndiDropDown(f,nil,groups,218,30,function(value)
        for i,group in ipairs(groups) do if value==group then f.group=i end end
        f.page,f.focus=1,nil
        f:Refresh()
    end),f,20,10)
    picker.text:SetTextColor(unpack(DFUI.Typography.gold))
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
    local page=T.CreateFont(f,13,"")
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
        self.count:SetFont(path,DFUI.Typography.Fit(text,80,path,T.ScaledSize(13),"OUTLINE",9),"OUTLINE")
        if warning then self.count:SetTextColor(1,.67,.47) else self.count:SetTextColor(unpack(muted)) end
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
        picker.text:SetFont(path,DFUI.Typography.Fit(group,198,path,T.ScaledSize(14),"OUTLINE",9),"OUTLINE")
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
