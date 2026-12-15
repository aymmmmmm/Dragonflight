-- DFUI native controls use the same typed catalog as the renderer.
local S,P,D,T=DFUI.gui.Settings,DFUI.Plates,DFUI.PlateSettings,DFUI.tools
local groups,sections={},{}
local function kind(d)
    if d.kind=="boolean" then return "checkbox" end
    if d.kind=="choice" or d.key=="minImprovements" then return "dropdown" end
    if d.kind=="number" then return "text" end
    return d.kind
end
-- Subdivide the long appearance page without renumbering the persisted catalog.
local groupKeys={1,2,3,4,5,6,7,"nameStyle","barStyle","markerStyle","targetStyle"}
local appearance={
    unitFont=8,unitFontSize=8,fontStyle=8,shortNames=8,useUnitFont=8,friendlyNameClass=8,guildName=8,
    width=9,healthOffset=9,healthHeight=9,healthTexture=9,verticalHealth=9,
    totemIcons=10,raidAnchor=10,raidX=10,raidY=10,raidSize=10,
    targetGlow=11,glowColor=11,targetZoom=11,zoomBonus=11,inactiveAlpha=11,targetHighlight=11,highlightColor=11,
}
for i,key in ipairs(groupKeys) do groups[i]=D:Text("zhCN",key) sections[i]={} end
for _,field in ipairs(P.fields) do
    local d=field.def
    local group=d.group==2 and appearance[d.key] or d.group
    local r=S:Add("full",field.path,18,groups[group],D:Label("zhCN",d),D.zhHints[d.id or d.key])
    r.legacy=D:Label("enUS",d).." "..(D.zhFormerLabels[d.id] or "")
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
    return d.id and d.id>=70 and d.id<=79 and not SUPERWOW_VERSION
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
        if d.key=="menuFontSize" then f.focus=field end
        if r.kind=="list" and S.base.workspace and not string.find(value,"%S") and S:Values(r)~="" then
            w:SetText((S:Values(r)))
            S.base.workspace:Ask(r,r.title.."\n\n将清空这份名单。",function() P:Edit(field,"") end)
            return
        end
        if not P:Edit(field,value) then
            f:Refresh()
            local detail="输入无效"
            if d.kind=="number" then detail="有效范围 "..d.spec[1].."–"..d.spec[2].."，已保留原值"
            elseif d.kind=="color" then detail="请输入四个 0–1 数值，以英文逗号分隔" end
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
        w.choiceLabel=function(value) return D:Text(P.active.config.settingsLanguage,value) end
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
                            work:Feedback("已取消选色")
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
                GameTooltip:AddLine("独立单位字体已关闭，当前使用菜单字体。")
            end
            GameTooltip:AddLine("配置选项  "..c[d.key],1,1,1)
            GameTooltip:AddLine((fallback and "回退文件  " or "生效文件  ")..path,1,.82,0)
        end
        if d.group==6 and d.mod=="Cooldowns" then GameTooltip:AddLine("需要开启共用冷却样式和冷却数字模块") end
        if d.kind=="number" then GameTooltip:AddLine("回车保存，Esc 取消",unpack(muted)) end
        if d.kind=="list" then GameTooltip:AddLine("法术名称用 # 分隔，回车保存") end
        if d.kind=="color" then GameTooltip:AddLine("点色块选色，或按红、绿、蓝、透明度输入四个 0–1 数值，以英文逗号分隔") end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function() GameTooltip:Hide() end)
    row.input=w
    w:SetPoint("LEFT",row,"LEFT",438,0)
    row.reset=button(row,"恢复默认",680,0,116,function() S:ResetPlate(r) end)
    row.reset:ClearAllPoints()
    row.reset:SetPoint("LEFT",row,"LEFT",680,0)
    function row:Sync(c)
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
            w.selectedValue=value
            local display=D:Text(c.settingsLanguage,value)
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
    f.status=place(T.CreateFont(footer,13,"",muted),footer,4,10)
    local profile=place(T.CreateEditBox(footer,248,30,false,false,64),footer,0,42)
    profile:SetTextInsets(5,5,2,2)
    footer.profile=profile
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
    button(footer,"下一个",258,42,96,function() f.confirm=nil profiles() f.status:SetText("选定样式后，点击应用样式") end)
    button(footer,"保存样式",366,42,134,function()
        local name=profile:GetText()
        if name=="" or string.find(name,"[%c|]") then f.status:SetText("请输入样式名称") return end
        local saved=DFUI_PlatesAccount.profiles
        if saved[name] and f.confirm~=name then
            f.confirm=name
            f.status:SetText("再次点击保存样式以覆盖同名样式")
            return
        end
        f.confirm=nil
        saved[name]=DFUI.Tweaks.Clone(P.active.values)
        f.status:SetText(DFUI.TruncateToWidth("已保存样式  "..name,780,f.status))
    end)
    button(footer,"应用样式",512,42,136,function()
        if P:Apply(DFUI_PlatesAccount.profiles[profile:GetText()]) then f.status:SetText("已应用样式")
        else f.status:SetText("未找到有效样式") end
    end)
    button(footer,"撤销应用",660,42,136,function()
        if P:Apply(DFUI_PlatesCharacter.previous) then f.status:SetText("已撤销应用")
        else f.status:SetText("暂无可撤销的样式") end
    end)
end

function P:CreateEditor()
    local base=S.base
    local f=CreateFrame("Frame","DFUIPlateEditor",base.mainFrame)
    f:Hide()
    f:SetWidth(840)
    f:EnableMouse(true)
    f:SetBackdrop({
        bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        tile=true,tileSize=16,edgeSize=16,
        insets={left=4,right=4,top=4,bottom=4}
    })
    f:SetBackdropColor(.05,.04,.02,.7)
    f:SetBackdropBorderColor(.30,.25,.15,.4)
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
    f.styles=button(f,"样式管理",522,10,114,function()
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
        local height=base.mainFrame:GetHeight()-top-10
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
        self.styles.text:SetText(footer:IsShown() and "收起样式" or "样式管理")
        local list={}
        for _,field in ipairs(sections[self.group]) do
            if c.showUnsupported or not unsupported(field.def) or field==self.focus then
                table.insert(list,field)
                if self.focus==field then self.page=math.ceil(table.getn(list)/self.rows) end
            end
        end
        self.pages=math.max(1,math.ceil(table.getn(list)/self.rows))
        self.page=math.min(self.pages,self.page)
        if P.active.invalid>0 then self:Count("跳过 "..P.active.invalid.." 项",true)
        else self:Count(table.getn(list).." 项") end
        picker.selectedValue=groups[self.group]
        local group=D:Text(c.settingsLanguage,groupKeys[self.group])
        local path=T.GUIFont()
        picker.text:SetFont(path,DFUI.Typography.Fit(group,198,path,T.ScaledSize(14),"OUTLINE",9),"OUTLINE")
        picker.text:SetText(DFUI.TruncateToWidth(group,198,picker.text))
        page:SetText(self.page.." / "..self.pages)
        if self.page>1 then self.prev:Enable() else self.prev:Disable() end
        if self.page<self.pages then self.next:Enable() else self.next:Disable() end
        self.status:SetText("账号样式    输入名称后保存，或选择已有样式应用到当前角色")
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
