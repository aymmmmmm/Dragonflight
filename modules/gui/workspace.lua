-- Presentation routes never own settings. Keep the original widgets and their handlers.
local S,T,P=DFUI.gui.Settings,DFUI.tools,DFUI.Plates
local W={sections={},names={},objects={},routes={},buttons={},rows={},visible={},positions={},last={},
    openRows={},relatedLines={},relatedUsed=0}
DFUI.gui.Workspace=W
local tabs={"概览","信息","档案","模块开关","团队","SuperWoW","动作条","背包","施法条","聊天",
    "通用界面","微型菜单","小地图","玩家","经验与声望","错误列表","辅助功能"}
local function hasGroupHelp(g)
    if not g.ids then return end
    for _,id in ipairs(g.ids) do
        if S.hintModes[id]=="group" then return true end
    end
end

local function object(section,name,tab)
    if not W.sections[section] then
        W.sections[section]={}
        table.insert(W.names,section)
    end
    if not W.objects[name] then
        table.insert(W.sections[section],name)
        W.objects[name]={name=name,section=section,groups={},tab=tab}
    end
    return W.objects[name]
end
object("概览","概览")
for _,spec in ipairs(DFUI.gui.SettingsGroups) do
    local obj=object(spec[1],spec[2])
    local g={name=spec[3],object=obj,ids={}}
    table.insert(obj.groups,g)
    for id in string.gfind(spec[4],"%S+") do
        W.routes[id]=g
        table.insert(g.ids,id)
    end
end
object("档案与诊断","档案",3)
object("档案与诊断","迁移与恢复")
object("档案与诊断","错误列表",16)
object("档案与诊断","信息",2)
object("档案与诊断","关于",1)
object("模块与扩展","批量管理",4)
object("模块与扩展","扩展状态",6)
local function at(w,owner,x,y)
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT",owner,"TOPLEFT",x,-y)
    return w
end
local skin=DFUI.gui.SettingsSkin
local gold=DFUI.Typography.gold
local white=DFUI.Typography.white
local muted=DFUI.Typography.hint
local headerHeight=72
local sample=DFUI.gui.Samples
local scenes={
    ["玩家"]={"Unit",1},["目标"]={"Unit",2},["宠物"]={"Unit",3},["队伍"]={"Unit",4},
    ["独立增益栏"]={"Unit",5},["目标的目标"]={"Unit",6},["焦点"]={"Unit",7},
    ["玩家光环"]={"Unit",1},["目标光环"]={"Unit",2},["小队光环"]={"Unit",4},["宠物光环"]={"Unit",3},
    ["布局"]={"Raid",3},["状态"]={"Raid",3},["光环"]={"Raid",3},["交互"]={"Raid",3},
    ["小型框体共用"]={"Unit",3},["护盾"]={"Unit",8},["共用配色"]={"Unit",11},
    ["治疗预读"]={"Unit",12},["团队"]={"Raid",3},["团队工具"]={"Raid",3},["施法条"]={"Cast",1},
    ["姓名板"]={"Plate",1},["完整姓名板"]={"Plate",1},["动作条"]={"Bars",1},
    ["战斗提示"]={"Bars",1},["血球与蓝球"]={"Bars",8},
    ["背包"]={"Bags",1},["小地图"]={"Map",1},["聊天"]={"Chat",1},
    ["经验与声望"]={"Xprep",1},["微型菜单"]={"Micro",1},["辅助功能"]={"Assist",1},
    ["拾取与投骰"]={"Loot",1},["鼠标提示"]={"Tooltip",1},["装备"]={"Tooltip",3},
}
-- A folder is a navigation aid, not a preview target. In particular,
-- automatic quest and merchant options must never inherit a combat demo.
local pageScenes={
    ["下方动作条"]={"Bars",2},["侧边动作条"]={"Bars",4},["宠物与姿态"]={"Bars",6},
    ["快捷键与宏"]={"Bars",1},["装饰与翻页"]={"Bars",1},["连击点"]={"Bars",9},
    ["战斗提示"]={"Cooldown",1},["距离提示"]={"Cooldown",2},["物品提示"]={"Tips",1},
    ["背包按钮"]={"Bags",1},["物品与商人"]={"Bags",1},
    ["时间戳"]={"Chat",1},["网址与链接"]={"Chat",1},["输入与交互"]={"Chat",1},
    ["帧率与延迟"]={"Micro",1},["颜色与图标"]={"Micro",1},
    ["地区与时间"]={"Map",1},["缩放与按钮"]={"Map",1},["战斗与休息"]={"Unit",9},
    ["声望条"]={"Xprep",4},["外观与字体"]={"Xprep",1},
    ["危险警报"]={"Assist",3},["战斗提示与标记"]={"Assist",1},["辅助拾取"]={"Loot",1},
}
local compactPages={Map=true,Tips=true,Loot=true,Cooldown=true,Assist=true}
local function font(fs,size,width,override)
    local path=override or T.GUIFont()
    local minimum=size==16 and 14 or size==14 and 12 or 11
    size=math.max(minimum,T.ScaledSize(size))
    if width and (GetLocale()~="zhCN" or W.v2) then T.FitCaption(fs,width,path,size,"")
    else
        if width then size=DFUI.Typography.Fit(fs:GetText() or "",width,path,size,"",minimum) end
        fs:SetFont(path,size,"")
    end
    if fs.SetShadowColor and fs.SetShadowOffset then DFUI.Typography.Shadow(fs) end
end
function W:Font(fs,size,width)
    font(fs,size,width)
end
-- The client knows the wrapped height. On first layout the font region
-- may still have zero height, so reserve space for complete lines as well.
function W:TextHeight(fs,width)
    local _,size=fs:GetFont()
    local height=fs:GetHeight() or 0
    if height>0 then return math.max(height,size+3) end
    local lines=0
    for line in string.gfind((fs:GetText() or "").."\n","([^\n]*)\n") do
        lines=lines+math.max(1,math.ceil(DFUI.MeasureWidth(line,fs)/width))
    end
    return math.max(1,lines)*(size+3)
end
local function style(w,primary)
    skin.Button(w,primary)
    if w.text then
        font(w.text,13,w:GetWidth()-14,w.dfMenuFont)
        if w.popup then w.dfWorkspace=true end
    end
end
function W:Skin(w,primary)
    style(w,primary)
end
function W:Field(w)
    skin.Inset(w,.03)
end
-- 新版工作区的文字按角色表取字号和颜色，沿用本窗口的最小字号和按宽度缩小的规则。
function W:Style(fs,role,state,width)
    font(fs,DFUI.Typography.style[role].size,width)
    fs:SetTextColor(DFUI.Typography.Color(role,state))
    return fs
end
-- Shared presentation for profile, migration and diagnostics. Business handlers
-- stay with their original modules. Coordinates use the same 820-wide safe area.
function W:PageText(parent,text,x,y,size,width,tint)
    local fs=T.CreateFont(parent,size,text,tint or white,"LEFT")
    fs:SetJustifyH("LEFT")
    font(fs,size,width)
    fs:SetWidth(width)
    return at(fs,parent,x,y)
end
function W:PageButton(parent,title,x,y,width,fn,tint)
    local b=T.CreateButton(parent,title,width,32,false,tint)
    style(b)
    if fn then b:SetScript("OnClick",fn) end
    return at(b,parent,x,y)
end
function W:PageRule(parent,y,width)
    local line=skin.Divider(parent,8,y)
    at(line,parent,8,y)
    line:SetWidth((width or 820)-16)
end
function W.SameSnapshot(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for key, value in pairs(a) do if not W.SameSnapshot(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end

function W:DropSheet()
    local f=self.sheet
    self.sheet=nil
    if f then
        f:Hide()
        f.resetSheet()
    end
end
-- Build children only after the sheet has its final strata and level. On
-- 1.12 moving a populated dialog can leave controls below its backdrop and
-- detach the EditBox from the ScrollFrame's clipping region.
function W:CreateSheet(name)
    local f=CreateFrame("Frame",name,self.body)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(self.body:GetFrameLevel()+2)
    f:Hide()
    return f
end
function W:ShowSheet(f)
    if self.typing then
        if self.origin then self:StopTyping() else self:ClearQuery() end
    end
    if self.current.tab and not self.sheet then self:Remember() end
    if self.sheet~=f then self:DropSheet() end
    T.CloseDropDown()
    self.base:StopScroll()
    self.base.scrollFrame:Hide()
    self.base.slider:Hide()
    self.sheet=f
    f:ClearAllPoints()
    if f:GetParent()~=self.body then
        f:SetParent(self.body)
        f:SetFrameStrata("DIALOG")
        f:SetFrameLevel(self.body:GetFrameLevel()+2)
    end
    local top=self.v2 and 60+(self.categoryHeight or 0) or 52
    local available=math.max(1,self.body:GetHeight()-top-6)
    f:SetScale(self.v2 and math.min(1,self.room/math.max(1,f:GetWidth()),available/math.max(1,f:GetHeight())) or 1)
    f:SetPoint("TOP",self.body,"TOP",0,-top/f:GetScale())
    f:Show()
end
function W:ReturnToProfiles()
    if self.resultReturn and self.resultReturn.migration then return self:Search(nil,true) end
    self:Open("档案")
end
function W:ToggleSample()
    self.hideSample=not self.hideSample
    if self.hideSample then
        self.collapsed={name=self.current.name,scene=self.sceneName,query=self.searching and self.searched,
            kind=sample.kind,mode=sample.mode,key=sample.editKey}
    end
    self:Refresh()
    local saved=self.collapsed
    if not self.hideSample then
        if saved and sample.shown and saved.kind==sample.kind and saved.name==self.current.name and
            saved.scene==self.sceneName and saved.query==(self.searching and self.searched) then
            sample:Select(saved.kind,saved.mode,saved.key)
        end
        self.collapsed=nil
    end
end
function W:Styles(show)
    if self.v2 then return self:Review(show and "styles" or nil) end
    if not self.styleBar and show then
        local bar=CreateFrame("Frame",nil,self.body)
        bar:SetWidth(796) bar:SetHeight(80)
        bar:SetPoint("BOTTOM",self.body,"BOTTOM",0,4)
        P:BuildStyleTools(self,bar)
        font(self.status,13,490)
        self.styleBar=bar
    end
    self.confirm=nil
    if show then
        self.styleBar:Show()
        self.styleBar:SyncLabels()
    elseif self.styleBar then
        self.styleBar.profile:ClearFocus()
        self.styleBar:Hide()
    end
    self:Refresh()
end
function W:Preview(searchPage)
    local name=searchPage or self.current.name
    local scene=self.v2 and pageScenes[name] or scenes[name]
    if self.v2 and name=="姓名板" and DFUI_Libs.libnameplate:Mode()=="external" then scene=nil end
    local styles=name=="完整姓名板" and self.styleBar and self.styleBar:IsShown()
    if name=="完整姓名板" then
        self.styles.text:SetText(DFUI.PlateSettings:SceneText(styles and "fold" or "styles"))
        if styles then self.styleBar:SyncLabels() end
        self.styles:Show()
    else
        self.styles:Hide()
        if self.styleBar then self.styleBar.profile:ClearFocus() self.styleBar:Hide() end
    end
    local bottom=46+(styles and 84 or 0)
    self.side,self.unitSide,self.plateSide=false,false,false
    self.listWidth=self.room-20
    local extra=self.categoryHeight or 0
    if scene then
        sample.toggle:Show()
        sample.toggle.text:SetText(self.hideSample and DFUI.L("显示预览") or DFUI.L("收起预览"))
    else sample.toggle:Hide() end
    if not scene or self.hideSample then
        sample:Close()
        return 52+extra,bottom
    end
    local same=sample.shown and self.sceneName==name and sample.kind==scene[1]
    self.sceneName=name
    sample:Viewport(true)
    sample:EnsurePicker(scene[1])
    local page=sample.pages[scene[1]]
    local side=not self.compact and self.room>=846 and not sample.large and
        (scene[1]=="Unit" or (page and not page.wide)) or false
    -- Use a side column only for known compact control sets. Expanded
    -- plate rows and the two-style comparison need the entire width.
    local fits=self.v2 and not self.narrow and not sample.large and self.room>=665
    -- Only the common view can use the compact column. Switching to a
    -- full list or enlarging the canvas must restore all control slots.
    local compact=compactPages[scene[1]] or scene[1]=="Unit" and name~="共用配色"
    local unit=fits and self.basicPage and not self.searching and compact
    local plate=fits and scene[1]=="Plate" and (self.searching and self.castResults
        or not self.searching and name=="完整姓名板" and self.plateOverview)
    local dock=unit or plate
    self.side,self.unitSide,self.plateSide=side or dock or false,unit or false,plate or false
    local width=dock and 240 or side and math.min(340,self.room-562) or self.v2 and 645 or self.room
    -- Reserve six rows in the normal editor. An explicitly opened style bar uses two rows.
    local budget=612-46-60-38-6*44
    local height=side and (page and 464 or 282) or (sample.large and budget or page and not page.wide and 252 or 178)
    if dock then
        self.listWidth=self.room-width-27
        height=330
    end
    if self.v2 and scene[1]=="Plate" and not plate then
        local tight=not self.searching and not self.actualSize and not self.review
            and (name=="姓名板" or name=="完整姓名板" and self.plateTab~=1)
        height=sample.large and 276 or tight and 166 or 192
    end
    sample.resize.text:SetText(sample.large and DFUI.L("缩小") or DFUI.L("放大"))
    font(sample.caption,12)
    font(sample.resize.text,13,48)
    font(sample.copy.text,13,108)
    if side then self.listWidth=self.room-width-22 end
    local panel=sample.panel
    panel:SetWidth(width) panel:SetHeight(height)
    at(panel,self.body,dock and self.room-width or self.v2 and 0 or self.room-width,(dock and 62 or 52)+extra)
    sample.previous:Show()
    sample.object:Show()
    if not self.previewTitle then
        self.previewTitle=at(T.CreateText(panel,"groupTitle","实时预览"),panel,16,14)
        W:Style(self.previewTitle,"groupTitle")
        sample.caption:SetTextColor(unpack(muted))
        sample:StylePanel(panel)
        for _,btn in ipairs({sample.previous,sample.object,sample.copy,sample.resize}) do style(btn) end
    end
    if side then self.previewTitle:Hide() else self.previewTitle:Show() end
    if self.v2 then
        self.previewTitle:SetText(scene[1]=="Plate" and DFUI.L("姓名板预览") or DFUI.L("实时预览"))
        self:Style(self.previewTitle,"groupTitle",nil,dock and 140 or scene[1]=="Plate" and 146 or 188)
        self.previewTitle:SetTextColor(unpack(dock and white or gold))
    end
    local start=side and 8 or math.floor((width-206)/2)
    local pickY=dock and 44 or 9
    for _,pick in pairs(sample.pickers) do
        at(pick,panel,start+31,pickY)
        pick:SetWidth(144)
        style(pick)
    end
    at(sample.previous,panel,start,pickY)
    at(sample.object,panel,start+179,pickY)
    at(sample.resize,panel,width-68,9)
    at(sample.copy,panel,unit and 60 or side and 10 or width-196,unit and height-62 or side and 41 or 9)
    sample.copy:SetWidth(120)
    sample.question:SetWidth(width-26)
    if self.unitGrid then self.unitGrid:Hide() end
    if unit or plate and self.searching then
        if not self.unitGrid then
            self.unitGrid=CreateFrame("Frame",nil,panel)
            self.unitGrid:SetAllPoints(panel)
            self.unitGrid:SetFrameLevel(panel:GetFrameLevel())
        end
        self.unitGrid:Show()
        sample:PreviewGrid(self.unitGrid,panel,width,height,81,74)
    end
    sample.limit=width-30
    sample.room=height-(dock and 158 or side and 114 or 78)
    sample.canvas:ClearAllPoints()
    sample.canvas:SetPoint("CENTER",panel,"CENTER",0,dock and -4 or side and -22 or -6)
    if not same then sample.source=nil end
    local mode=same and sample.mode or scene[2]
    if self.v2 and scene[1]=="Plate" and not same then mode=self.plateMode or 1 end
    sample:Select(scene[1],mode,same and sample.editKey or nil)
    return dock and 52+extra or side and 52 or 60+height+extra,bottom
end
local function label(parent,role)
    return W:Style(T.CreateText(parent,role,"","LEFT"),role)
end
local function button(parent,text,width,fn)
    local b=T.CreateButton(parent,text,width,32)
    style(b)
    b:SetScript("OnClick",fn)
    return b
end
local function picker(parent,names,width,fn)
    local b=T.CreateIndiDropDown(parent,nil,names,width,32,fn)
    style(b)
    if W.v2 then skin.MenuArrow(b) end
    b:Hide()
    return b
end
local function choose(b,name)
    b.selectedValue=name
    b.choiceLabel=DFUI.L
    name=DFUI.L(name)
    if b.dfMenuArrow then skin.ChoiceLabel(b,name) b:Show() return end
    b.text:SetText(name)
    font(b.text,b.roleSize or 13,b:GetWidth()-18)
    b.text:SetText(DFUI.TruncateToWidth(name,b:GetWidth()-18,b.text))
    b:Show()
end
function W:Registered(r)
    local g=self.routes[r.id]
    if not g then return end
    r.search=nil
    if self.current==g.object then
        self.body:SetScript("OnUpdate",function()
            this:SetScript("OnUpdate",nil)
            W:Refresh()
        end)
    end
end
function W:Clamp(x,y)
    if self.v2 then return self:SizeWindow(x,y) end
    local b=self.base
    local main,title=b.mainFrame,b.titleFrame
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local compact=sw<900 or sh<580
    local width=compact and 880 or 1072
    local preferred=DFUI:GetTempDB("GUI-Dragonflight","smallerFrame") and .85 or 1
    local scale=math.min(preferred,(sw-8)/width,(sh-12)/(612+headerHeight))
    main:SetScale(scale) title:SetScale(scale)
    main:SetWidth(width) main:SetHeight(612)
    title:SetWidth(width) title:SetHeight(headerHeight)
    if not x or not y then x,y=main:GetLeft(),main:GetBottom() end
    if x and y then
        x=math.max(4,math.min(sw/scale-width-4,x))
        y=math.max(4,math.min(sh/scale-612-headerHeight-4,y))
        main:ClearAllPoints()
        main:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
    end
    local narrow=compact and (width-44)*scale<500
    if self.width==width and self.narrow==narrow then return end
    self.narrow=narrow
    self.width,self.compact=width,compact
    if compact then self.rail:Hide() else self.rail:Show() end
    S.edit:SetWidth(compact and 282 or 314)
    S.edit.center:SetWidth(S.edit:GetWidth()-11)
    at(S.edit,title,width-S.edit:GetWidth()-18,36)
    self.left=compact and 12 or 214
    self.room=width-self.left-12
    self.body:SetWidth(self.room)
    at(self.body,main,self.left,0)
    if self.sheet then self:Header(self.current)
    elseif self.current then self:Refresh() end
end
function W:BuildNavigation()
    if self.v2 then return self:Navigation() end
    local rail=self.rail
    local scroll=at(CreateFrame("ScrollFrame",nil,rail),rail,2,8)
    self.navScroll,self.navHeight=scroll,558
    scroll:SetWidth(181) scroll:SetHeight(self.navHeight)
    local list=CreateFrame("Frame",nil,scroll)
    list:SetWidth(181)
    local slider=at(CreateFrame("Slider",nil,rail),rail,184,8)
    self.navSlider=slider
    slider:SetWidth(14) slider:SetHeight(self.navHeight)
    slider:SetOrientation("VERTICAL") slider:SetValueStep(1)
    slider:SetScript("OnValueChanged",function() scroll:SetVerticalScroll(slider:GetValue()) end)
    local function wheel() slider:SetValue(math.max(0,math.min(W.navMax,slider:GetValue()-arg1*90))) end
    scroll:EnableMouseWheel(true) scroll:SetScript("OnMouseWheel",wheel)
    self.objectButtons={}
    local y=0
    local function add(name,heading)
        local h=heading and 32 or 26
        local btn=at(T.CreateButton(list,name,181,h,true,gold),list,0,y)
        btn.navTop=y
        btn:EnableMouseWheel(true) btn:SetScript("OnMouseWheel",wheel)
        btn.text:ClearAllPoints()
        btn.text:SetPoint("LEFT",btn,"LEFT",heading and 18 or 34,0)
        if heading then
            self.buttons[name]=btn
            btn:SetScript("OnClick",function() W:Section(name) end)
        else
            self.objectButtons[name]=btn
            btn:SetScript("OnClick",function() W:Open(name) end)
        end
        T.ButtonRole(btn,heading and "groupTitle" or "subTab")
        font(btn.text,heading and 14 or 13,heading and 158 or 146)
        skin.Navigation(btn,heading)
        y=y+h
    end
    for index,section in ipairs(self.names) do
        add(section,index)
        for _,name in ipairs(self.sections[section]) do
            if name~=section then add(name,false) end
        end
        y=y+8
    end
    list:SetHeight(y)
    scroll:SetScrollChild(list)
    scroll:UpdateScrollChildRect()
    self.navMax=math.max(0,y-self.navHeight)
    skin.Scrollbar(slider,math.floor(self.navHeight*self.navHeight/y))
    slider:SetMinMaxValues(0,self.navMax)
    slider:SetValue(0)
end
function W:HighlightObject(obj)
    if self.v2 and obj.name=="完整姓名板" then obj=self.objects["姓名板"] end
    local folder=self.v2 and self.folders[obj.name]
    local target=self.objectButtons[folder and folder[1] or obj.name] or self.buttons[obj.section]
    for _,buttons in ipairs({self.buttons,self.objectButtons}) do
        for _,btn in pairs(buttons) do
            if btn==target then btn.marker:Show() else btn.marker:Hide() end
            if buttons==self.objectButtons then T.ButtonRole(btn,"subTab",btn==target) end
        end
    end
    if self.v2 then return end
    local pos=self.navSlider:GetValue()
    if target.navTop<pos or target.navTop+target:GetHeight()>pos+self.navHeight then
        self.navSlider:SetValue(math.min(self.navMax,math.max(0,target.navTop-64)))
    end
end
function W:Attach(base,home,v2)
    if base.workspace then return end
    if not (base.leftTex and home and home.closeBtn and home.minBtn and home.timeText) then return end
    if sample.docked or sample.pageKind then sample:Close() end
    if not self.loaded then self:Baseline() end
    base.workspace,self.base,self.v2=self,base,v2
    local main,title=base.mainFrame,base.titleFrame
    base.frameArt:Hide()
    base.tabFrame:Hide() base.pageHelp:Hide() base.panelTitle:Hide() base.wheelHint:Hide() base.subFrame:Hide()
    base:StopScroll()
    base.CONSTANTS.SCROLL_STEP_SIZE=132
    title:ClearAllPoints() title:SetPoint("BOTTOM",main,"TOP",0,0)
    title:EnableMouse(true)
    title:SetScript("OnMouseDown",function() main:StartMoving() end)
    title:SetScript("OnMouseUp",function() base:StopWindowDrag() end)
    base.dragonText:SetText(DFUI.L("DFUI 设置选项")) base.dragonText:SetAlpha(1)
    base.dragonText:ClearAllPoints()
    base.dragonText:SetPoint("TOP",title,"TOP",0,-5)
    home.closeBtn:ClearAllPoints() home.closeBtn:SetPoint("TOPRIGHT",title,"TOPRIGHT",-6,-2)
    self.headerHeight=v2 and 64 or headerHeight
    DFUI.gui.Samples.toggle:Hide()
    self.rail=at(CreateFrame("Frame",nil,main),main,8,0)
    self.rail:SetWidth(202) self.rail:SetHeight(576)
    self.body=CreateFrame("Frame",nil,main)
    self.body:SetHeight(576)
    base.leftTex:ClearAllPoints()
    base.leftTex:SetAllPoints(main)
    skin.Window(self,title,main,self.rail,v2 and 616 or 574)
    skin.Divider(self.body,v2 and 17.5 or 8,v2 and 50 or 48)
    -- The ScrollFrame is a sibling of the toolbar. Keep its entire viewport clear.
    self.body:SetFrameLevel(main:GetFrameLevel()+1)
    base.scrollFrame:SetFrameLevel(main:GetFrameLevel()+2)
    base.slider:SetFrameLevel(main:GetFrameLevel()+3)
    self:Style(base.dragonText,"windowTitle")
    home.timeText:SetTextColor(unpack(DFUI:GetTempDB("GUI-Dragonflight","homeTimeColor")))
    sample.toggle:SetParent(self.body)
    sample.toggle:ClearAllPoints()
    sample.toggle:SetPoint("TOPRIGHT",self.body,"TOPRIGHT",0,-10)
    sample.toggle:SetHeight(32) sample.toggle:SetWidth(118)
    style(sample.toggle)
    if not v2 then
        self.styles=button(self.body,"预设与样式",110,function() W:Styles(not W.styleBar or not W.styleBar:IsShown()) end)
        self.styles:SetPoint("RIGHT",sample.toggle,"LEFT",-6,0)
        self.styles:Hide()
    end
    self.footer=CreateFrame("Frame",nil,main)
    self.footer:SetPoint("BOTTOMLEFT",main,"BOTTOMLEFT",0,0)
    self.footer:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",0,0)
    self.footer:SetHeight(36)
    self.footer:SetFrameLevel(main:GetFrameLevel()+4)
    self.scope=at(label(self.footer,"note"),self.footer,16,9)
    self.notice=at(label(self.footer,"note"),self.footer,245,9)
    self.content=CreateFrame("Frame",nil,base.scrollFrame)
    self.content.Count=function(_,text,bad) W:Feedback(text,bad and "error" or nil) end
    self.content.Refresh=function() W:Refresh() end
    self.objectTitle=label(self.body,"headline")
    self.prevGroup=button(self.body,"<",30,function() W:StepGroup(-1) end)
    self.nextGroup=button(self.body,">",30,function() W:StepGroup(1) end)
    self.sectionPicker=picker(self.body,self.names,152,function(v) W:Section(v) end)
    self:BuildNavigation()
    skin.Scrollbar(base.slider,36)
    self:InitActions()
    if v2 then self:InitV2(home) end
    self:Clamp()
    self:Open("概览")
end
function W:Section(name)
    self:Open(self.last[name] or self.sections[name][1])
end
function W:Tab(index)
    self:Open(tabs[index] or "概览")
end
function W:Closing()
    if self.v2 then
        if not self.searching and not self.sheet then self:Remember() end
        self:LeaveReview()
        self.restoring=true
        self.modal:Hide()
        if self.searching and self.originPosition then self.positions[self.origin]=self.originPosition end
        if self.searching then self:Clear() end
    end
    self:DropSheet()
    T.CloseDropDown()
    self.base:StopScroll()
    self.reopen=true
    self:Invalidate()
    self:ClearQuery()
    S.edit:ClearFocus()
end
function W:StepGroup(delta)
    local list=self.current.groups
    for i,g in ipairs(list) do
        if (g.pick or g.name)==self.groupPicker.selectedValue then
            self:Go(list[math.mod(i-1+delta+table.getn(list),table.getn(list))+1])
            return
        end
    end
end
function W:Header(obj)
    local section=obj.section
    if self.binding then
        if self.back:IsShown() then self.binding:Hide() else self.binding:Show() end
    end
    self:HighlightObject(obj)
    local x=0
    if self.compact then
        at(self.sectionPicker,self.body,0,10)
        choose(self.sectionPicker,section)
        x=158
    else self.sectionPicker:Hide() end
    if self.objPicker then self.objPicker:Hide() end
    if self.groupPicker then self.groupPicker:Hide() end
    self.prevGroup:Hide() self.nextGroup:Hide() self.objectTitle:Hide()
    local names=self.sections[section]
    if self.compact and table.getn(names)>1 then
        if not names.picker then names.picker=picker(self.body,names,180,function(name) W:Open(name) end) end
        self.objPicker=at(names.picker,self.body,x,10)
        self.objPicker.roleSize=16
        choose(self.objPicker,obj.name)
    else
        at(self.objectTitle,self.body,x+8,14)
        self.objectTitle:SetText(DFUI.L(obj.name))
        font(self.objectTitle,16,174)
        self.objectTitle:Show()
    end
    x=self.compact and x+190 or self.room-506
    if table.getn(obj.groups)>1 and not (self.v2 and obj.name=="完整姓名板") then
        if not obj.picker then
            -- A page can contain several non-adjacent sections with the
            -- same title. Keep each destination selectable in order.
            local groups,total,seen,byKey={},{},{},{}
            for _,g in ipairs(obj.groups) do
                local title=DFUI.L(g.name)
                total[title]=(total[title] or 0)+1
            end
            for _,g in ipairs(obj.groups) do
                local title=DFUI.L(g.name)
                seen[title]=(seen[title] or 0)+1
                g.pick=total[title]>1 and title.." · "..seen[title] or g.name
                table.insert(groups,g.pick)
                byKey[g.pick]=g
            end
            obj.picker=picker(self.body,groups,198,function(key)
                if byKey[key] then W:Go(byKey[key]) end
            end)
        end
        if table.getn(obj.groups)>5 then
            obj.picker.searchGroups=true
            obj.picker:SetWidth(184)
            at(self.prevGroup,self.body,x,10):Show()
            at(self.nextGroup,self.body,x+226,10):Show()
            x=x+36
        end
        self.groupPicker=at(obj.picker,self.body,x,10)
        choose(obj.picker,obj.groups[1].pick)
    end
    if not self.fps then
        self.fps=label(self.body,"note")
        self.fps:SetPoint("TOPRIGHT",self.body,"TOPRIGHT",-14,-17)
    end
    if obj.name=="错误列表" or obj.name=="诊断" then
        self.fps:SetText(GetFramerate and string.format(DFUI.L("帧率 %.1f"),GetFramerate()) or "")
        self.fps:Show()
    else self.fps:Hide() end
    local scope=DFUI.L("档案").."   "..(DFUI_CUR_PROFILE[UnitName("player")] or "Default")
    if obj.name=="迁移与恢复" then scope="当前档案 · 迁移预览"
    elseif obj.name=="档案" then scope="账号共享"
    elseif obj.name=="完整姓名板" then scope="当前角色  ·  完整模式"
    elseif obj.name=="姓名板" then
        local mode=DFUI_Libs.libnameplate:Mode()
        if mode=="external" then scope="外部插件控制 · 只读"
        elseif self.pending["Nameplates.renderMode"] or self.pending["Nameplates.enabled"] then
            scope=P.active and P.active.config.reloadMarker and "! 姓名板 · 需重载界面" or "姓名板 · 需重载界面"
        elseif mode=="off" then scope="姓名板 · 已关闭"
        elseif mode=="full" then scope=P.active and "完整模式 · 可编辑" or "完整模式 · 需重载界面"
        else scope="姓名板 · 基础模式" end
    end
    self.scope:SetText(DFUI.TruncateToWidth(DFUI.L(scope),210,self.scope))
end
-- Each borrowed widget has one active parent. Put it back before opening a utility panel.
local function release(row)
    local old=row.old
    if not old then return end
    local w=row.input
    if old.hidden then w:Hide() end
    w:ClearAllPoints()
    w:SetParent(old.parent)
    if w.dfChip then
        w.swatch:Hide()
        w.dfChip:Expand(old.expanded)
    end
    if old.home then w:SetPoint(unpack(old.home)) end
    if w.label and old.label then w.label:Show() end
    if old.hit and old.hit[1] then w:SetHitRectInsets(unpack(old.hit))
    elseif w.SetHitRectInsets then w:SetHitRectInsets(0,0,0,0) end
    w:SetWidth(old.width) w:SetHeight(old.height)
    if w.valueText then
        w.valueText:ClearAllPoints()
        w.valueText:SetPoint("LEFT",w,"RIGHT",old.valueOffset,0)
    end
    row.old,row.input=nil,nil
end
local function mount(row,w,parent)
    local old={home=w.dfHome,parent=w:GetParent(),width=w:GetWidth(),height=w:GetHeight()}
    if W.v2 then
        -- 已由 AnchorControl 记录归还位置。未知来源的已定位控件留在原处。
        if not old.home and w:GetNumPoints()>0 then return end
        if not w:IsShown() and not w.dfChip then old.hidden=true w:Show() end
    end
    -- Card sliders use the skinned 23-unit gap. Raid sliders retain the
    -- original one-unit gap from CreateSlider/CreateColour.
    if w.valueText then old.valueOffset=w.dfValueOffset or 1 end
    if w.label then old.label=w.label:IsShown() w.label:Hide() end
    if w.SetHitRectInsets then
        if w.GetHitRectInsets then old.hit={w:GetHitRectInsets()} end
        w:SetHitRectInsets(0,0,0,0)
    end
    row.old,row.input=old,w
    w:ClearAllPoints() w:SetParent(parent or row)
    if w.dfChip then
        old.expanded=w:IsShown()
        w.swatch:Show()
        w:Show()
    end
end
local function controlColumn(w)
    if w.plateSide then return w.searching and 272 or 179 end
    return w.unitSide and 191 or 237.5
end
local function inline(w)
    return not w.narrow and (w.listWidth>=478 or w.unitSide and w.listWidth>=398)
end
local function specFor(set)
    local specs=DFUI.gui.SettingCombos
    local spec=set and specs and DFUI.gui.ComboLabel and specs[set[1]]
    if not spec or table.getn(spec.ids)~=table.getn(set) then return end
    for i,id in ipairs(set) do if spec.ids[i]~=id then return end end
    -- Expanded workspace checkboxes bypass the original panel's OnClick
    -- dependency hook. Refresh just these controls before either rendering.
    if spec.dependent or spec.kind=="tier" then
        local controls={}
        for _,id in ipairs(set) do controls[id]=S.elements.controls[id] end
        S.elements:RefreshDependencies(controls)
    end
    return spec
end
-- Two settings that share a row: a tick box and the one choice it governs.
function W:Pair(set,spec)
    if not set or table.getn(set)~=2 or not inline(self) then return end
    local switch,choice
    for _,id in ipairs(set) do
        local r=S.entries[id]
        local entry=S.elements and S.elements.controls[id]
        if r.pendingKind then S:EnsureSettingsTab(r.tab) entry=S.elements and S.elements.controls[id] end
        local kind=entry and entry.widget==r.widget and entry.data.elementType
        if not r.widget then return end
        if spec and spec.kind=="pair" then
            if r.widget.popup and r.widget.dfHome then choice=r
            elseif type(S:Values(r))=="boolean" then switch=r end
        elseif kind=="checkbox" then switch=r elseif kind=="dropdown" then choice=r end
    end
    if switch and choice then return switch,choice end
end
function W:SyncPartner(row)
    local b,r,choice=row.partner,S.entries[row.id],S.entries[row.paired or ""]
    if not b or not choice then return end
    local off=not S:Values(r) or (choice.widget and (choice.widget.isDisabled or choice.widget.dfExternal))
    if row.borrowed then
        DFUI.Assist.RefreshPanel(choice.k)
        skin.ChoiceLabel(b,b.text:GetText())
        off=off or S:Prerequisite(choice)
    else b:RefreshChoice((S:Values(choice))) end
    if off then b:Disable() else b:Enable() end
    b:SetAlpha(off and .55 or 1)
end
function W:Partner(r,choice,spec)
    local row=self.rows[r.id]
    if not row or row.stacked and not row.homeCell or not row.input then return end
    local b=row.partners and row.partners[choice.id]
    if spec and spec.kind=="pair" then
        b=choice.widget
        row.borrowed={disabled=b.dfChoiceDisabled,alpha=b:GetAlpha(),workspace=b.dfWorkspace}
        mount(row.borrowed,b,row)
        b.dfFitChoice=true
        row.label:SetText(DFUI.gui.ComboLabel(spec.title))
    elseif not b then
        local meta=S.elements.metadata[choice.id].elementTypeMeta
        b=T.CreateDropDown(row,nil,choice.m,choice.k,meta.items,false,30,180)
        S:BindSettingTip(b,choice)
        row.partners=row.partners or {}
        row.partners[choice.id]=b
    end
    -- The tick box greys its choice as soon as it changes.
    local w=row.input
    if not w.dfPairHook then
        local click=w:GetScript("OnClick")
        w.dfPairHook=true
        w:SetScript("OnClick",function()
            click()
            W:SyncPartner(row)
        end)
    end
    row.partner,row.paired=b,choice.id
    b:ClearAllPoints()
    b:SetPoint("LEFT",row.input,"RIGHT",14,0)
    if row.homeCell then b:SetWidth(row:GetWidth()-37-44-76)
    -- A later change can reveal the reset button without rebuilding the row.
    elseif self.unitSide then b:SetWidth(row:GetWidth()-controlColumn(self)-118)
    elseif row.borrowed then b:SetWidth(math.min(276,row:GetWidth()-282-74))
    else b:SetWidth(math.min(190,self.listWidth-282-56)) end
    b:SetHeight(30)
    style(b)
    -- Keep the tick box from answering clicks meant for the choice beside it.
    if row.input.SetHitRectInsets then row.input:SetHitRectInsets(row.homeCell and 0 or 38-controlColumn(self),0,0,0) end
    b:Show()
    self:SyncPartner(row)
end
-- Only exact, complete groups qualify. A disabled child can be part of a
-- format that also controls its parent, never a way around an external lock.
local function available(spec)
    for _,id in ipairs(spec.ids) do
        local r=S.entries[id]
        if r.pendingKind then S:EnsureSettingsTab(r.tab) end
        local w=r.widget
        if not w or w.dfExternal or S:Blocked(r) or S:Conflict(r) or W.pending[id] then return false end
        local parent=S:Prerequisite(r)
        if parent and not spec.dependent then
            local internal=false
            for _,key in ipairs(spec.ids) do if key==parent then internal=true end end
            if not internal then return false end
        elseif not parent and w.isDisabled then return false end
        local value,default=S:Values(r)
        if type(value)~=type(default) or (spec.labels and spec.labels[id] and type(value)~="boolean") then return false end
    end
    return true
end

local function matchOption(spec)
    for _,item in ipairs(spec.items) do
        local match=true
        for id,value in pairs(spec.values[item]) do
            if S:Values(S.entries[id])~=value then match=false break end
        end
        if match then return item end
    end
end

-- A checked parent can itself be inactive (e.g. shield text without player
-- values). Follow the original dependencies as well as mode-specific gates.
local function itemEnabled(id)
    local r=S.entries[id]
    for i=1,12 do
        if not r or not r.widget or r.widget.isDisabled or S:Prerequisite(r) then return false end
        if not r.dep then return true end
        r=S.entries[r.m.."."..r.dep]
    end
    return false
end

local function syncCombo(row,spec)
    local L,b=DFUI.gui.ComboLabel,row.combo.menu
    local caption
    if spec.kind=="multi" then
        local names={}
        for _,id in ipairs(spec.items) do
            if b.isItemChecked(id) and (not b.isItemEnabled or b.isItemEnabled(id)) then
                table.insert(names,L(spec.labels[id]))
            end
        end
        local n=table.getn(names)
        caption=n>3 and string.format(L("已选 %d 项"),n) or n==0 and L("无") or table.concat(names,", ")
        b.selectedValue=nil
        local off=spec.master and not S:Values(S.entries[spec.master])
        if spec.master and not off then
            -- Player and target use separate value and percent regions.
            caption="850"..(b.isItemChecked(spec.items[1]) and "/1000" or "")..
                (b.isItemChecked(spec.items[2]) and "" or "   85%")
        end
        if off then b:Disable() else b:Enable() end
        b:SetAlpha(off and .55 or 1)
    else
        b.selectedValue=matchOption(spec)
        caption=L(b.selectedValue or "自定义")
    end
    skin.ChoiceLabel(b,caption)
    -- Changed() updates the lead's single-key actions even during a batch.
    if row.action then row.action:Hide() end
end

local function chooseCombo(row,spec,item)
    if not row:IsShown() or not row.combo:IsShown() then return end
    if not available(spec) then return W:Refresh() end
    local multi=spec.kind=="multi"
    if spec.master and not S:Values(S.entries[spec.master]) then return end
    if spec.kind=="format" and not matchOption(spec) then return W:Refresh() end
    local values
    if multi and not spec.labels[item] then
        -- Bulk options are only present for independent, non-automated settings.
        values={}
        for _,id in ipairs(spec.items) do values[id]=item=="全选" end
    elseif multi then values={[item]=not S:Values(S.entries[item])}
    else values=spec.values[item] end
    -- Preflight the whole option before writing anything. Automation is
    -- single-key only and must go through the usual confirmation dialog.
    for id,v in pairs(values) do
        local r=S.entries[id]
        if S:GuardChoice(r.m,r.k,v) then syncCombo(row,spec) return end
    end
    W:ApplyCombo(spec,values,item)
    if multi then syncCombo(row,spec)
    else
        W.keepScroll=W.base.scrollFrame:GetVerticalScroll()
        W:Refresh()
    end
end

function W:Combo(row,spec,toggle)
    local L=DFUI.gui.ComboLabel
    local f=row.combo
    if not f then
        f=CreateFrame("Frame",nil,row)
        row.combo=f
        f:SetAllPoints(row)
        f.button=T.CreateButton(f,"+",26,26,true,DFUI.Typography.gold)
        f.button:SetPoint("LEFT",f,"LEFT",4,0)
        f.button:SetScript("OnEnter",function()
            GameTooltip:SetOwner(f.button,"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.L("相关设置"))
            GameTooltip:Show()
        end)
        f.button:SetScript("OnLeave",function() GameTooltip:Hide() end)
        local items=spec.items
        if spec.kind=="multi" and not spec.dependent and S.entries[spec.ids[1]].tab~=17 then
            items={}
            for _,id in ipairs(spec.items) do table.insert(items,id) end
            table.insert(items,"全选")
            table.insert(items,"全不选")
        end
        local b=T.CreateIndiDropDown(f,"",items,222,30,function(item)
            chooseCombo(row,spec,item)
        end)
        f.menu=b
        b.choiceLabel=function(item) return L(spec.labels and spec.labels[item] or item) end
        if spec.kind=="multi" then
            b.isItemChecked=function(id)
                return spec.labels[id] and S:Values(S.entries[id]) or false
            end
            if spec.dependent then b.isItemEnabled=itemEnabled end
        end
        if spec.master then
            local w=row.input
            local click=w:GetScript("OnClick")
            w:SetScript("OnClick",function()
                click()
                if f:IsShown() then
                    S.elements:RefreshDependencies()
                    syncCombo(row,spec)
                end
            end)
        end
        skin.MenuArrow(b)
    end
    f.button:SetScript("OnClick",toggle)
    local x=controlColumn(self)
    if spec.master then
        if row.input.SetHitRectInsets then row.input:SetHitRectInsets(38-x,0,0,0) end
        x=x+44
    end
    local b=f.menu
    b:ClearAllPoints()
    b:SetPoint("LEFT",row,"LEFT",x,0)
    b:SetWidth(math.min(290,row:GetWidth()-x-12))
    style(b)
    syncCombo(row,spec)
    f:Show()
    return f
end
-- Curated rows of one page for the common-options view. `rest` collects what
-- stays folded. `section` names another page whose rows are shown here.
local panelFrames={
    DressUp="DressUpFrame",Inspect="InspectFrame",Talents="TalentFrame",KeyBinding="KeyBindingFrame",
    Macros="MacroFrame",Bank="BankFrame",OpenMail="OpenMailFrame",Trade="TradeFrame",ItemText="ItemTextFrame",
    Gossip="GossipFrame",QuestDialog="QuestFrame",QuestLogXP="QuestLogFrame",Taxi="TaxiFrame",
    TradeSkill="TradeSkillFrame",Trainer="ClassTrainerFrame",Battlegrounds="BattlefieldFrame",
    GuildRegistrar="GuildRegistrarFrame",Help="HelpFrame",Petition="PetitionFrame",Social="FriendsFrame",Tabard="TabardFrame",
}
-- Group only the remaining skins. Active Blizzard panels were already
-- promoted by CommonRows; their live checkbox must never be mounted twice.
local skinGroups={
    {"角色与技能","Character DressUp Inspect SpellBook Talents KeyBinding Macros"},
    {"银行与交易","Bank Mail Merchant OpenMail Trade"},
    {"任务与对话","ItemText Gossip QuestDialog QuestLog QuestLogXP"},
    {"专业与出行","TradeSkill Trainer Taxi"},
    {"公会、社交与其他",""},
}
local skinGroup={}
for i,spec in ipairs(skinGroups) do
    for module in string.gfind(spec[2],"%S+") do skinGroup[module..".enabled"]=i end
end
local function skinFolds(ids)
    local groups={}
    for i,spec in ipairs(skinGroups) do groups[i]={name=spec[1],ids={}} end
    for _,id in ipairs(ids) do table.insert(groups[skinGroup[id] or table.getn(groups)].ids,id) end
    local parts={}
    for _,g in ipairs(groups) do
        if g.ids[1] then table.insert(parts,g) end
    end
    return parts
end
function W:FoldRows(name,y,tier,title,fold,foldedOnly)
    if fold.n==0 then return y end
    local frame=tier=="edit" and self:PageFrame(name)
    local parts=name=="面板皮肤" and tier=="more" and skinFolds(fold.ids) or {{name=title,ids=fold.ids}}
    for _,part in ipairs(parts) do
        local group=part
        local n=table.getn(group.ids)
        local key=tier..":"..group.name
        local open=self.openFolds[key]
        local text=DFUI.Presets.L(group.name).."  ·  "..n
        if n==1 and name~="面板皮肤" then
            text=S:Title(S.entries[group.ids[1]])
        elseif foldedOnly or self.unitSide and not frame then
            local examples=S:Title(S.entries[group.ids[1]])
            if foldedOnly and group.ids[2] then examples=examples.."  /  "..S:Title(S.entries[group.ids[2]]) end
            text=text.."\n|cffc7bda6"..examples.."|r"
        end
        y=self:Line(y,text,open and "收起" or "展开",function()
            W.openFolds[key]=not W.openFolds[key]
            W.keepScroll=W.base.scrollFrame:GetVerticalScroll()
            W:Open(name)
        end,frame and DFUI.Presets.L("编辑模式"),frame and function() DFUI.Interaction:OpenAt(frame) end)
        group.row=self.visible[table.getn(self.visible)]
        if open then
            for _,id in ipairs(group.ids) do y=self:Entry(S.entries[id],y) end
        end
    end
    self.restLines[tier]={row=parts[1].row,n=fold.n,first=parts[1].ids[1],frame=frame,parts=parts}
    return y
end


function W:CommonRows(o,page,y,rest,out,section)
    local tiers,shared=DFUI.gui.CommonTiers,DFUI.gui.SettingRows
    local folded={edit=true,more=true,global=true}
    -- Resolve optional Blizzard windows on page entry, including load-on-demand panels.
    -- Both passes use the same snapshot, without changing the shared tier table.
    local active={}
    if page=="面板皮肤" then
        for module,name in pairs(panelFrames) do
            local frame=getglobal(name)
            if frame and frame:IsVisible() then active[module..".enabled"]="keep" end
        end
    end
    -- Settings that answer one question follow the first of them on this page.
    local members={}
    for _,g in ipairs(o.groups) do
        for _,key in ipairs(g.ids) do
            local r=S.entries[key]
            local i=shared[key]
            if i and r and not r.field and not folded[active[key] or tiers[key] or "main"] then
                members[i]=members[i] or {}
                table.insert(members[i],key)
            end
        end
    end
    local shown=0
    for _,g in ipairs(o.groups) do
        local count=0
        for _,key in ipairs(g.ids) do
            local r=S.entries[key]
            local tier=active[key] or tiers[key] or "main"
            local set=members[shared[key] or 0]
            if r and not r.field then
                if folded[tier] then
                    if rest then
                        local group=rest[tier]
                        group.n=group.n+1
                        group.ids=group.ids or {}
                        table.insert(group.ids,key)
                    end
                elseif not set or set[1]==key then
                    if section then
                        if shown==0 then y=self:Line(y,self:TabLabel(section),"打开",function() W:Open(section) end) end
                    elseif count==0 and not (self.v2 and self.basicPage and table.getn(o.groups)<=4 and not hasGroupHelp(g)) then
                        y=self:Heading(g,y)
                    end
                    if r.pendingKind then S:EnsureSettingsTab(r.tab) end
                    local n=set and table.getn(set)-1 or 0
                    local spec=specFor(set)
                    local switch,choice=self:Pair(set,spec)
                    local id=o.name..":"..(shared[key] or 0)
                    local open=self.openRows[id]
                    local function toggle()
                        W.openRows[id]=not W.openRows[id]
                        W.keepScroll=W.base.scrollFrame:GetVerticalScroll()
                        W:Open(page)
                    end
                    local combo
                    if spec and spec.kind~="pair" and inline(self) and not open and available(spec)
                        and (spec.kind~="format" or matchOption(spec)) then combo=spec end
                    if switch then
                        y=self:Entry(switch,y)
                        self:Partner(switch,choice,spec)
                        self.pairs[switch.id]=choice.id
                    elseif combo then
                        y=self:Row(r,y,combo)
                        local line=self:Combo(self.rows[key],combo,toggle)
                        out[key]={line=line,n=n,combo=combo}
                    else
                        y=self:Entry(r,y)
                    end
                    shown,count=shown+1,count+1
                    if n>0 and not switch and not combo then
                        local on=0
                        for j=2,n+1 do if S:Values(S.entries[set[j]])==true then on=on+1 end end
                        y=self:Related(y,n,open,toggle,on)
                        out[key]={line=self.relatedLines[self.relatedUsed],n=n,open=open}
                        if open then
                            for j=2,n+1 do
                                local mate=S.entries[set[j]]
                                if mate.pendingKind then S:EnsureSettingsTab(mate.tab) end
                                y=self:Entry(mate,y)
                                shown=shown+1
                            end
                        end
                    end
                end
            end
        end
    end
    return y,shown
end
-- These toggles normally live in an inactive topic on tab 9. The legacy
-- client can cull them after reparenting into the scrolled full-plate list.
-- Keep the original tab intact and use the same checkbox factory in the row.
local plateToggles={["Nameplates.castbar"]=true,["Nameplates.classColor"]=true,
    ["Ui.showPlates"]=true,["Nameplates.matchScale"]=true}
local function plateToggle(row,r)
    if not row.plateToggle then
        local box=T.CreateCheckbox(row,nil,r.m,r.k)
        local apply=box:GetScript("OnClick")
        box:SetScript("OnClick",function()
            if not box.isDisabled and not box.dfExternal then
                apply()
                S:Sync(r)
            end
            box:SetChecked((S:Values(r)))
        end)
        skin.Checkbox(box)
        row.plateToggle=box
    end
    local box=row.plateToggle
    row.input=box
    box:SetChecked((S:Values(r)))
    box.isDisabled=(r.widget and r.widget.isDisabled) or (r.id=="Nameplates.castbar" and P.active~=nil)
    if box.isDisabled then box:Disable() else box:Enable() end
    box:SetAlpha(box.isDisabled and .55 or 1)
    box:Show()
end
-- On 1.12 a widget moved out of another scroll child can stay culled.
-- Keep the original tab intact and construct ordinary controls in their final scroll child.
local function localControl(row,r)
    local entry=S.elements and S.elements.controls[r.id]
    local data=entry and entry.widget==r.widget and entry.data
    if not data and r.pendingKind and W.current.name=="概览" and W.starterKeys and W.starterKeys[r.id] then
        data=S.elements.metadata[r.id]
    end
    local kind,spec
    if data then
        kind,spec=data.elementType,data.elementTypeMeta
    elseif r.widget and (r.tab==4 or r.tab==16 or r.tab==17) and type(S:Values(r))=="boolean" then
        -- Module, diagnostic and Assist checkboxes are not in elements.controls.
        -- Use the same guarded write path. Changed/Sync updates the original
        -- control and the diagnostic preferences used by the legacy tabs.
        kind="checkbox"
    else return end
    local w=r.workspaceControl
    if not w then
        if r.id=="GUI-Dragonflight.smallerFrame" then
            -- The menu only changes how a boolean preference is presented.
            w=T.CreateIndiDropDown(row,nil,{"standard","compact"},222,30,function(id)
                local compact=id=="compact"
                if not S:GuardChoice(r.m,r.k,compact) and compact~=S:Values(r) then
                    S:Write(r.m,r.k,compact)
                end
                S:SyncWorkspaceControl(r)
            end)
            w.dfSettingChoices=true
            w.choiceLabel=function(id)
                if id=="compact" then return DFUI.L("紧凑").." 85%" end
                return DFUI.L("标准").." 100%"
            end
            function w:RefreshChoice(value)
                self.selectedValue=value and "compact" or "standard"
                skin.ChoiceLabel(self,self.choiceLabel(self.selectedValue))
                skin.UpdateSteps(self)
            end
        elseif kind=="slider" then
            w=T.CreateSlider(row,nil,r.m,r.k,spec.min,spec.max,spec.step)
        elseif kind=="dropdown" then
            w=T.CreateDropDown(row,nil,r.m,r.k,spec.items,false,30,222)
        elseif kind=="checkbox" then
            w=T.CreateCheckbox(row,nil,r.m,r.k,r.tab==4)
            if w.label then w.label:Hide() end
        else return end
        r.workspaceControl=w
        S:BindSettingTip(w,r)
    end
    row.input=w
    S:SyncWorkspaceControl(r)
    w:Show()
    return true
end
-- The frame a page describes, for adjusting its size and position in place.
-- "@name" reads DFUI[name]; other entries are global frame names.
local pageFrames={["玩家"]="PlayerFrame",["玩家光环"]="PlayerFrame",["战斗与休息"]="PlayerFrame",
    ["目标"]="TargetFrame",["目标光环"]="TargetFrame",["目标的目标"]="TargetofTargetFrame",
    ["队伍"]="PartyMemberFrame1",["小队光环"]="PartyMemberFrame1",["宠物"]="PetFrame",["宠物光环"]="PetFrame",
    ["焦点"]="DFUIFocusFrame",["独立增益栏"]="DFUI_BuffBar_Buffs",["团队"]="DFUIRaidFrame",["布局"]="DFUIRaidFrame",
    ["施法条"]="@castbar",["动作条"]="@mainBar",["装饰与翻页"]="@mainBar",["下方动作条"]="MultiBarBottomLeft",
    ["侧边动作条"]="MultiBarRight",["宠物与姿态"]="@newPetBar",["血球与蓝球"]="DFUI_HealthOrb",
    ["微型菜单"]="@microMenuContainer",["经验与声望"]="@xpBar",["声望条"]="@repBar",["小地图"]="Minimap",
    ["地区与时间"]="@topPanel",["聊天"]="ChatFrame1",["背包按钮"]="MainMenuBarBackpackButton",["拾取与投骰"]="@lootFrame"}
function W:PageFrame(name)
    local id=pageFrames[name]
    local editor=type(DFUI.Interaction)=="table" and DFUI.Interaction
    if not id or not editor or type(editor.OpenAt)~="function" then return end
    if string.sub(id,1,1)=="@" then return DFUI[string.sub(id,2)] end
    return getglobal(id)
end
-- A slim line under a row that opens the settings sharing that row.
function W:Related(y,n,open,fn,on)
    self.relatedUsed=self.relatedUsed+1
    local f=self.relatedLines[self.relatedUsed]
    if not f then
        f=CreateFrame("Frame",nil,self.content)
        f.button=T.CreateButton(f,"",260,28,true,DFUI.Typography.gold)
        f.button:SetPoint("LEFT",f,"LEFT",47,0)
        skin.ListEntry(f.button)
        f.button.text:ClearAllPoints()
        f.button.text:SetPoint("LEFT",f.button,"LEFT",0,0)
        f.button.text:SetJustifyH("LEFT")
        self.relatedLines[self.relatedUsed]=f
    end
    -- Folded, the line says how many of its settings are switched on.
    f.button.text:SetText((open and "-  " or "+  ")..DFUI.L("相关设置")..(open and "" or "  ·  "..(on and on.." / " or "")..n))
    f.button:SetWidth(self.listWidth-68)
    self:Font(f.button.text,13,f.button:GetWidth()-10)
    f.button:SetScript("OnClick",fn)
    return self:Place(f,y,30)+(self.v2 and 4 or 0)
end
function W:Clear()
    if self.resultHighlight then self.resultHighlight:Hide() end
    if self.focusTip and GameTooltip:IsOwned(self.focusTip) then GameTooltip:Hide() end
    self.focusTip=nil
    self.extensionNotice=nil
    self.sharedInfo=nil
    self.relatedUsed=0
    for _,row in ipairs(self.visible) do
        if row.borrowed then
            local b,slot=row.partner,row.borrowed
            b.popup:Hide()
            if slot.disabled then b:Disable() else b:Enable() end
            b:SetAlpha(slot.alpha)
            b.dfWorkspace=slot.workspace
            b.dfFitChoice=nil
            if b.text.dfFullCaption then
                b.text:SetText(b.text.dfFullCaption)
                b.text.dfFullCaption,b.text.dfClipped=nil,nil
            end
            release(slot)
            row.borrowed,row.partner,row.paired=nil,nil,nil
        end
        release(row)
        if row.combo then row.combo:Hide() end
        row:Hide()
    end
    self.visible={}
end
function W:Place(row,y,h)
    row.yTop=y
    local inset=self.v2 and self.listWidth==645 and (row.id or row.group) and 10 or 0
    local cell=row.homeCell
    row:SetWidth(cell and cell.width or self.listWidth-inset)
    row:SetHeight(h)
    at(row,self.content,cell and cell.x or inset,y)
    table.insert(self.visible,row)
    row:Show()
    return y+h
end
function W:Heading(g,y)
    if not g.header then
        g.header=CreateFrame("Frame",nil,self.content)
        local text=at(label(g.header,"groupTitle"),g.header,self.v2 and 7 or 10,self.v2 and 10 or 9)
        text:SetText(DFUI.L(g.pick or g.name))
        if self.v2 then
            g.header.title=text
            if hasGroupHelp(g) then
                g.help=T.HelpButton(g.header,nil,function() return S:GroupDetails(g) end,"info")
                g.help:SetPoint("RIGHT",g.header,"RIGHT",g.name=="文字" and (g.object.name=="玩家" or g.object.name=="目标") and -194 or -12,0)
            end
            text:SetJustifyH("LEFT")
            text:SetTextColor(unpack(white))
            skin.Divider(g.header,6,0)
        end
        g.header.group=g
        if g.object.name=="诊断" then
            g.openLog=button(g.header,"查看错误列表",168,function() W:Open("错误列表") end)
            g.openLog:SetPoint("RIGHT",g.header,"RIGHT",-6,0)
        end
        if g.name=="文字" and S.elements and S.elements.sizeButtons then
            local owner=g.object.name=="玩家" and "Player" or g.object.name=="目标" and "Target"
            local preset=owner and S.elements.sizeButtons[owner]
            if preset then
                preset:ClearAllPoints() preset:SetParent(g.header)
                preset:SetPoint("RIGHT",g.header,"RIGHT",-12,0)
                style(preset)
            end
        end
    end
    g.top=y
    if self.v2 then
        local text=g.header.title
        local reserved=g.openLog or g.object.name=="玩家" and g.name=="文字" or g.object.name=="目标" and g.name=="文字"
        text:SetWidth(self.listWidth-(reserved and 208 or 36)-(g.help and 28 or 0))
        font(text,DFUI.Typography.style.groupTitle.size)
        return self:Place(g.header,y,math.max(38,self:TextHeight(text,text:GetWidth())+16))
    end
    return self:Place(g.header,y,38)
end
-- Reuse the live widget. Its popup still owns validation and confirmation.
function W:ChoiceSteps(row,w)
    if not row.stepBack then
        local function step(delta)
            local input=row.input
            if not input or not input.StepChoice or input.isDisabled or input.dfExternal then return end
            if input.dfChoiceDisabled then return end
            input:StepChoice(delta)
        end
        row.stepBack=button(row,"<",27,function() step(-1) end)
        row.stepForward=button(row,">",27,function() step(1) end)
        for _,b in ipairs({row.stepBack,row.stepForward}) do
            b:SetHeight(26)
        end
    end
    row.stepBack:Show() row.stepForward:Show()
    row.stepBack:ClearAllPoints() row.stepForward:ClearAllPoints()
    row.stepBack:SetPoint("RIGHT",w,"LEFT",-4,0)
    row.stepForward:SetPoint("LEFT",w,"RIGHT",4,0)
end
function W:Row(r,y,combo,cell)
    local full=r.m=="full"
    local row=self.rows[r.id]
    if not row then
        if full then
            row=P:CreateSettingsRow(self.content,r.field)
            row:SetScript("OnHide",T.LeavePanelTip)
        else
            row=CreateFrame("Frame",nil,self.content)
            row.label=label(row,"body")
            row.label:SetJustifyH("LEFT")
            row:SetScript("OnEnter",function()
                if row.combo and row.combo:IsShown() then
                    T.ShowPanelTip(row,"ANCHOR_LEFT",row.label:GetText(),row.combo.menu.text.dfFullCaption or row.combo.menu.text:GetText())
                else S:SettingTip(row,r,W.searching) end
            end)
            row:SetScript("OnLeave",T.LeavePanelTip)
            row:SetScript("OnHide",T.LeavePanelTip)
        end
        row.id=r.id
        local hover=row:CreateTexture(nil,"HIGHLIGHT")
        hover:SetTexture(1,1,1,.1)
        hover:SetAllPoints(row)
        row:EnableMouse(true)
        row.hint=label(row,"note")
        row.hint:SetJustifyH("LEFT")
        self.rows[r.id]=row
    end
    if row.partner then row.partner:Hide() end
    row.paired=nil
    if full then
        row:Sync(self.draft and self.draft.config or P.active.config)
    else
        row.label:SetText(combo and DFUI.gui.ComboLabel(combo.title) or S:Title(r))
        if r.id=="GUI-Dragonflight.smallerFrame" then
            row.label:SetText(DFUI.L("窗口大小"))
        end
        if combo and not combo.master then
            if row.input then row.input:Hide() row.input=nil end
        elseif r.widget or r.pendingKind then
            if self.v2 and plateToggles[r.id] then plateToggle(row,r)
            elseif not self.v2 or not localControl(row,r) then
                if r.widget then mount(row,r.widget) end
            end
        end
    end
    local why,conflict=S:Reason(r)
    local mode=self.v2 and (S.hintModes[r.id] or
        ((self.failed and self.failed[r.id] or r.id=="Bars.showGryphoon" and DFUI.Presets:State().plainBar) and "effective"))
    local danger=mode=="warning"
    local hint=""
    if mode then
        local passing
        hint,passing=S:RowHint(r,why,self.pending[r.id],self.extensionNotice)
        danger=(danger and r.id~="Assist.masterOn") or passing
    elseif not combo then
        hint=(why~="角色独立设置" and why) or (not full and r.tab~=4 and S:Detail(r)) or ""
        if not full and not why and r.note==r.title then hint="" end
        if r.tab==4 and why==S.reasonText.reload then hint="" end
        if r.id=="Meter.enabled" then hint="/dfmeter" end
        if r.id=="GUI-Dragonflight.homeTimeColor" then hint="在档案与诊断 → 关于查看时间颜色" end
        if self.pending[r.id] then hint=conflict and (S.reasonText.reload.." · "..hint) or S.reasonText.reload end
        if r.id=="SuperWoW.selectionCircleStyle" and SUPERWOW_VERSION then
            hint=({"默认不完整圆","完整圆形","带箭头圆形","经典朝向圆形"})[DFUI:GetTempDB(r.m,r.k)] or hint
        end
        hint=DFUI.L(hint)
    end
    if self.v2 and full and P.active.repaired[r.field] then
        hint=DFUI.L("存档值无效，应用改动后修复")..(hint~="" and " · "..hint or "")
    end
    if self.v2 and self.searching and self.routes[r.id] then
        local g=self.routes[r.id]
        hint=DFUI.L(g.object.name).." / "..DFUI.L(g.name)..(hint~="" and "  ·  "..hint or "")
    end
    row.hint:SetTextColor(unpack(conflict or (danger or self.pending[r.id]) and DFUI.Typography.orange or muted))
    if full then row.label:SetText(row.fullLabel) else font(row.label,DFUI.Typography.style.body.size) end
    font(row.hint,12)
    local _,size=row.label:GetFont()
    -- The starter grid still owns a single live control per setting. Keep
    -- the reset slot clear even when a change first reveals the button.
    row.homeCell=cell
    local width=cell and cell.width or self.listWidth
    local stacked=self.narrow or (full and size>24) or cell and
        (r.id=="Chat.chatTimestamps" or row.input and (row.input.text or row.input.valueText)) and true
    local column=cell and width-106 or self.v2 and controlColumn(self) or math.min(334,width-300)
    if self.unitSide and row.input and (row.input.valueText or row.input.text and row.input.StepChoice) then column=150 end
    local room=stacked and width-(self.v2 and 56 or 22) or column-(self.v2 and row.chip and 80 or 54)
    if self.unitSide and not stacked and not row.chip then room=column-46 end
    row.label:SetWidth(room)
    local noteWidth=room-(danger and 20 or 0)
    local long=not mode and (DFUI.MeasureWidth(hint,row.hint)>room*1.85 or string.find(hint,"\n.*\n"))
    if long and not row.expand then
        row.expand=button(row,"展开",54,function()
            row.expanded=not row.expanded
            W:Refresh()
        end)
        row.expand:SetHeight(25)
    end
    if row.expand then
        if long then
            row.expand.text:SetText(row.expanded and DFUI.L("收起") or DFUI.L("展开"))
            row.expand:Show()
        else row.expand:Hide() end
    end
    row.hint:SetWidth(noteWidth)
    if long and not row.expanded then
        local compact=string.gsub(hint,"\n"," ")
        hint=DFUI.TruncateToWidth(compact,room*1.75,row.hint)
    end
    row.hint:SetText(hint)
    local height=math.max(self:TextHeight(row.label,room),size+4)
    local note=hint~="" and self:TextHeight(row.hint,noteWidth) or 0
    local more=long and 29 or 0
    local controls=combo and 32 or W:Prerequisite(r) and 70 or self.v2 and 32 or 44
    local h=math.max(stacked and 0 or controls,height+note+more+(self.v2 and 6 or 16))
    local top=(h-height-note-more)/2
    local inset=self.v2 and 37 or stacked and 10 or 18
    at(row.label,row,inset,top)
    if danger and not row.warning then
        row.warning=row:CreateTexture(nil,"ARTWORK")
        row.warning:SetWidth(16) row.warning:SetHeight(16)
        row.warning:SetTexture(DFUI:GetInfoOrCons("tex").."ui\\help-warning")
    end
    if danger then
        at(row.warning,row,inset,top+height+2)
        row.warning:Show()
    elseif row.warning then row.warning:Hide() end
    at(row.hint,row,inset+(danger and 20 or 0),top+height+2)
    if long then at(row.expand,row,inset,top+height+note+4) end
    local x=stacked and (cell and r.id=="Chat.chatTimestamps" and 37 or row.chip and 42 or 12) or column
    local shift=0
    if stacked then
        shift=-h/2
        h=h+controls
    end
    row.stacked=stacked
    if row.band then row.band:Hide() end
    row.label:SetJustifyH("LEFT")
    if row.chip and not row.checks then
        row.checks={}
        for i=0,15 do
            local tile=at(row.chip:CreateTexture(nil,"BACKGROUND"),row.chip,math.mod(i,4)*5.5,math.floor(i/4)*5.5)
            local value=math.mod(i+math.floor(i/4),2)==0 and .68 or .23
            tile:SetWidth(5.5) tile:SetHeight(5.5)
            tile:SetTexture(value,value,value,1)
            table.insert(row.checks,tile)
        end
    end
    if row.stepBack then row.stepBack:Hide() row.stepForward:Hide() end
    if row.input then
        local w=row.input
        if mode then S:BindSettingTip(w,r) end
        w:ClearAllPoints()
        w:SetPoint("LEFT",row,"LEFT",x,shift)
        if w.text then
            w:SetWidth(math.min(222,width-x-((cell or self.unitSide) and 76 or 12))) w:SetHeight(30)
            if w.StepChoice and (full or w.dfSettingChoices) then
                w:ClearAllPoints()
                w:SetPoint("LEFT",row,"LEFT",x+(self.v2 and 40 or 31),shift)
                w:SetWidth(math.min(222,width-x-((cell or self.plateSide or self.unitSide) and 148 or 138)))
                self:ChoiceSteps(row,w)
            end
            style(w)
            if full then
                local text=w.choiceLabel(w.selectedValue)
                skin.ChoiceLabel(w,text)
            end
        elseif w.valueText then
            skin.Slider(w)
            w:ClearAllPoints()
            w:SetPoint("LEFT",row,"LEFT",x+18,shift)
            w:SetWidth(math.min(self.v2 and 214 or 212,width-x-(cell and 194 or self.unitSide and 190 or 182))) w:SetHeight(30)
            if not row.less then row.less,row.more=skin.Steppers(row) end
            w.valueText:ClearAllPoints()
            w.valueText:SetPoint("LEFT",w,"RIGHT",23,0)
            font(w.valueText,13,76)
        elseif (full and r.kind=="checkbox") or (not full and type(DFUI:GetTempDB(r.m,r.k))=="boolean") then
            skin.Checkbox(w)
            w:SetWidth(30) w:SetHeight(29)
            if w.SetHitRectInsets then
                if stacked or long then w:SetHitRectInsets(0,0,0,0)
                else
                    -- Don't extend a 29-unit checkbox into either adjacent row.
                    local vertical=(29-h)/2
                    local right=math.min(183,width-x-104)
                    w:SetHitRectInsets(-x+(self.v2 and 38 or 4),-right,vertical,vertical)
                end
            end
        end
        if full and not w.text and r.kind~="checkbox" then
            font(w,13)
            w:SetTextColor(unpack(white))
            self:Field(w)
            if r.field.def.kind=="number" then
                w:SetWidth(110)
                local range=r.field.def.spec
                if not row.range then
                    row.range=label(row,"note")
                    row.range:SetPoint("LEFT",w,"RIGHT",10,0)
                end
                row.range:SetText(range[1].." – "..range[2])
                font(row.range,12,100)
            end
        end
        if row.chip then row.chip:ClearAllPoints() row.chip:SetPoint("LEFT",row,"LEFT",x-31,shift) end
    end
    if row.reset then
        row.reset:SetWidth(66) row.reset.text:SetText(DFUI.L("恢复"))
        style(row.reset)
        row.reset:ClearAllPoints() row.reset:SetPoint("RIGHT",row,"RIGHT",-4,shift)
    end
    row.shift=shift
    if r.id=="Meter.enabled" and DFUI.Meter and DFUI.Meter.db then
        if not row.openMeter then
            row.openMeter=T.CreateButton(row,"显示统计",115,26,false,DFUI.Typography.gold)
            style(row.openMeter)
            row.openMeter:SetPoint("RIGHT",row,"RIGHT",-92,0)
            row.openMeter:SetScript("OnClick",function()
                self.base.mainFrame:Hide()
                self.base.titleFrame:Hide()
                DFUI.Meter:Command("")
            end)
        end
        row.openMeter:ClearAllPoints()
        row.openMeter:SetPoint("RIGHT",row,"RIGHT",-92,shift)
        if row.input and row.input.SetHitRectInsets then row.input:SetHitRectInsets(-x+(self.v2 and 38 or 4),-25,-2,-2) end
    end
    if combo then
        if row.star then row.star:Hide() end
        if row.alsoReset then row.alsoReset:Hide() end
        row.label:SetTextColor(unpack(gold))
    else
        self:Actions(row,r)
        if self.v2 then self:Decorate(row,r,x,shift) row.star:Show() end
    end
    -- Preserve touch targets and give rows with hints extra separation.
    local gap=self.v2 and not cell and not full and note==0 and 3 or 6
    return self:Place(row,y,h)+(self.v2 and gap or 0)
end
function W:Home()
    if not self.home then
        self.home=CreateFrame("Frame",nil,self.content)
        at(label(self.home,"groupTitle"),self.home,16,10):SetText(DFUI.L("常用设置"))
        local actions={"玩家","目标","团队","动作条","姓名板","完整姓名板","背包","配置窗口","档案"}
        for i,name in ipairs(actions) do
            local target=name
            at(button(self.home,name,232,function() W:Open(target) end),self.home,16+math.mod(i-1,3)*260,58+math.floor((i-1)/3)*52)
        end
        local function filterLink(key,x)
            local b=button(self.home,S.tabLabels[key],180,function() S[key]=nil W:Filter(key) end)
            at(b,self.home,x,306)
            S:BindFilterTip(b,key)
        end
        filterLink("recent",16)
        filterLink("changed",210)
        self.resume=at(button(self.home,"",300,function() W:Open(W.previous) end),self.home,16,240)
    end
    if self.previous then
        self.resume.text:SetText(DFUI.L("调整").."  ·  "..DFUI.L(self.previous))
        self.resume:Show()
    else self.resume:Hide() end
    return self:Place(self.home,0,350)
end
function W:Remember()
    if not self.current or self.review then return end
    local pos=self.base.scrollFrame:GetVerticalScroll()
    local saved={scroll=pos,tab=self.plateTab}
    if self.v2 and self.current.name=="完整姓名板" then self.plateScroll[self.plateTab]=pos end
    for _,row in ipairs(self.visible) do
        if row.id and row.yTop+row:GetHeight()>pos then
            saved.id,saved.delta=row.id,pos-row.yTop
            break
        end
    end
    self.positions[self.current.name]=saved
end
function W:Track(pos)
    local obj=self.current
    if self.basicPage or not obj or not obj.picker or not obj.picker:IsShown() then return end
    local match
    for _,g in ipairs(obj.groups) do
        if g.top and g.top<=pos+45 then match=g end
    end
    if match and obj.picker.selectedValue~=match.pick then choose(obj.picker,match.pick) end
end
function W:Go(g,id)
    if self.basicPage and not id then
        local first=g.ids[1]
        if first then self:Open(g.object.name,first) return end
    end
    local row=id and self.rows[id]
    self.base:SyncScrollRange(row and row:IsShown() and row.yTop-42 or g.top or 0)
    if g.object.picker then choose(g.object.picker,g.pick) end
    if row and row:IsShown() then S:Flash(row.input or row) end
end
function W:Locate(r)
    local g=self.routes[r.id]
    if not g then
        self.locating=true
        self:Tab(r.tab)
        self.locating=nil
        sample:Close()
        sample.toggle:Hide()
        return self:Legacy(r.tab,r)
    end
    self.locating=true
    self:Open(g.object.name,r.id)
    if self.current==g.object and self.origin and self.rows[r.id] then
        self:Feedback(DFUI.L("已定位").."  ·  "..DFUI.L(g.object.name).." / "..DFUI.L(g.name).." / "..S:Title(r),"ok")
    end
    self.locating=nil
end
function W:Legacy(tab,r)
    S:EnsureSettingsTab(tab)
    local b=self.base
    self:Clear()
    self.content:Hide()
    local child=b.scrollChildren[tab]
    if self.v2 and tab==5 and S.raidCard then S.raidCard:Columns(false) S.raidCard:Refresh() end
    if self.v2 then child:SetScale(math.min(1,self.listWidth/math.max(840,child:GetWidth()))) end
    if child.diagnostics then child.diagnostics:UseWorkspace(self) end
    b.selectedTab=tab
    child:Show()
    b.scrollFrame:SetScrollChild(child)
    b.scrollFrame:UpdateScrollChildRect()
    local saved=self.positions[self.current.name]
    b:SyncScrollRange(r and (r.top or 0)-80 or saved and saved.scroll or 0)
    if b.scrollRange==0 then b.slider:Hide() end
    if r and r.widget then S:Flash(r.widget) end
end
function W:Layout()
    if self.v2 then self.categoryHeight=self:Categories(self.current.name) end
    local top,bottom=self:Preview()
    if self.v2 then top,bottom=self:Toolbar(top) end
    self:ScrollArea(top,bottom)
end
function W:ScrollArea(top,bottom)
    local b=self.base
    local scroll=b.scrollFrame
    self.viewportHeight=b.mainFrame:GetHeight()-top-bottom
    self.listRange=nil
    scroll:ClearAllPoints()
    local left=self.left+(self.v2 and (self.review=="styles" or self.review=="history") and 188 or 0)
    scroll:SetPoint("TOPLEFT",b.mainFrame,"TOPLEFT",left,-top)
    scroll:SetPoint("BOTTOMRIGHT",b.mainFrame,"BOTTOMLEFT",left+self.listWidth,bottom)
    b.slider:ClearAllPoints()
    b.slider:SetPoint("TOP",scroll,"TOPRIGHT",12,0)
    b.slider:SetPoint("BOTTOM",scroll,"BOTTOMRIGHT",12,0)
    b.slider:Show()
    scroll:Show()
end
function W:Refresh()
    -- 等待中的搜索先执行，刷新页面不能丢掉玩家刚输入的文字。
    if self.typing and not self.modal:IsShown() then return self:Search() end
    if self.v2 and self.searching then return self:Results(true) end
    if self.searching then
        at(S.panel,self.base.mainFrame,self.left,6)
        S.panel:SetWidth(self.room)
        S:Refresh(true)
    elseif self.sheet then self:Header(self.current)
    elseif self.current then
        local focus=self.content.focus
        self.content.focus=nil
        local selected=S.selected
        self:Open(self.current.name,focus and focus.record.id)
        if not focus and selected and self.routes[selected.id] and self.current==self.routes[selected.id].object then
            S.selected=selected
        end
    end
end
function W:Open(name,id,plan)
    if self.v2 then
        if sample.shown and sample.kind=="Plate" then self.plateMode=sample.mode end
        if self.review and name~="完整姓名板" then self:LeaveReview() end
        if name=="姓名板" and S:CanEditPlate(S.entries["full.nameplates.width"]) then name="完整姓名板" end
    end
    local obj=self.objects[name]
    if not obj then return end
    local b=self.base
    local full=name=="完整姓名板"
    -- An object can combine controls from several native settings tabs.
    for _,group in ipairs(obj.groups) do
        for _,key in ipairs(group.ids) do
            local r=S.entries[key]
            if r and r.pendingKind then S:EnsureSettingsTab(r.tab) end
        end
    end
    if not self.current or self.current.name~=name or id then self.confirm=nil end
    local blocked=full and not S:CanEditPlate(S.entries["full.nameplates.width"])
    if blocked then obj=self.objects["姓名板"] name=obj.name full=false id="Nameplates.renderMode" end
    self.drag=nil
    if not self.searching and not self.sheet and not self.restoring then self:Remember() end
    self.restoring=nil
    if self.v2 and full and id and S.entries[id] then
        self.plateTab=id=="Nameplates.renderMode" and 1 or self:GroupFor(S.entries[id])
    end
    if self.v2 and not full then self:LeaveReview() end
    self:DropSheet()
    if self.v2 and self.searching and self.locating then
        self.resultReturn={offset=b.scrollFrame:GetVerticalScroll(),directory=self.directory,
            migration=name=="迁移与恢复" and not self.sheet}
        self.directory=nil
    end
    if self.typing and not self.origin or self.origin and not self.locating and (self.searching or obj~=self.current) then self:ClearQuery() end
    self:StopTyping()
    self.searching=nil
    S.edit:ClearFocus()
    self:UpdateTabs()
    self.body:Show()
    self.modal:Hide()
    if self.origin then
        if self.v2 then
            local directory=self.resultReturn and self.resultReturn.directory
            self.back.text:SetText(DFUI.Presets.L(directory and "返回目录" or "返回结果"))
            self:Font(self.back.text,13,76)
        end
        self.back:Show()
    end
    S:Dismiss() T.CloseDropDown() b:StopScroll()
    self:Clear()
    for _,child in pairs(b.scrollChildren) do child:Hide() end
    self.current=obj
    self.basicPage=nil
    if name~=self.expandedPage then self.expandedPage=nil end
    if self.v2 and name~=self.foldPage then self.foldPage,self.openFolds=name,{} end
    self.last[obj.section]=name
    if name~="概览" then self.previous=name end
    if blocked then
        local message="将姓名板模式设为「完整」并重载界面"
        if DFUI_Libs.libnameplate:Mode()=="external" then message="姓名板由外部插件控制，仅供查看"
        elseif not DFUI:GetTempDB("Nameplates","enabled") then message="请先启用姓名板模块并重载界面"
        elseif DFUI:GetTempDB("Nameplates","renderMode")=="full" then message="请重载界面以启用完整姓名板" end
        self:Feedback(DFUI.L(message))
    elseif self.current~=self.displayed then self:Feedback("") end
    self.displayed=self.current
    self.basicPage=self.v2 and DFUI_CUR_PROFILE.__simple and not id and obj.groups[1]
        and not full and name~="模块开关" and name~=self.expandedPage
    self:Header(obj)
    if self.v2 and self.PreparePlate then self.plateOverview=self:PreparePlate(name,id) end
    self:Layout()
    if name=="迁移与恢复" then
        b.selectedTab=3
        self.content:Hide()
        return DFUI.Tweaks:ShowMigration(plan or DFUI.Tweaks:Preview())
    end
    if obj.tab then return self:Legacy(obj.tab) end
    self.content:SetWidth(self.listWidth)
    self.content:Show()
    b.scrollFrame:SetScrollChild(self.content)
    local y=self.v2 and 10 or 0
    local first=obj.groups[1] and obj.groups[1].ids and obj.groups[1].ids[1]
    if self.v2 and not SUPERWOW_VERSION and first and string.find(first,"^SuperWoW%.") then
        y=self:Line(y,"未检测到 SuperWoW — 请在登录器中开启增强模式")
        self.extensionNotice=true
    end
    if self.v2 and name=="团队" and S.raidCard then
        y=self:Line(y,"团队预设、光环追踪与框架管理","打开工具",function() W:Open("团队工具") end)
    end
    if self.v2 and name=="姓名板" and not DFUI.tempDB.Nameplates.enabled then
        y=self:Entry(S.entries["Nameplates.enabled"],y)
    end
    if self.v2 and (full or name=="概览" or name=="我的收藏") then
        return self:ShowRows(name,id)
    end
    if self.v2 and (name=="错误与警报" or name=="危险警报" or name=="血球与蓝球") then
        y=self:Line(y,"低生命值警报","相关设置",function() W:Search(DFUI.L("低血量")) end)
    end
    -- A direct jump opens the same full list as the expand action. Keep
    -- the scroll anchor alive when a subsequent edit rebuilds that list.
    if self.v2 and DFUI_CUR_PROFILE.__simple and id and self.routes[id] and
        self.routes[id].object==obj and name~="模块开关" then self.expandedPage=name end
    local resetLabel,resetPage
    if self.v2 and DFUI_CUR_PROFILE.__simple and name~="姓名板" and obj.groups[1] and name~="模块开关" then
        resetLabel=DFUI.gui.HomeLabel("本页恢复默认")
        resetPage=function() W:ResetPage(obj) end
    end
    if self.basicPage then
        y=self:SectionLine(y,DFUI.Presets.L("常用选项"),DFUI.Presets.L("展开高级"),function()
            W.expandedPage=name
            W:Open(name,obj.groups[1].ids[1])
        end,resetLabel,resetPage)
        -- The page opens with its curated rows. Everything else stays one click
        -- away, counted, so no setting becomes unreachable in this mode.
        self.pairs={}
        local rest={edit={n=0},more={n=0},global={n=0}}
        self.sharedRows={}
        local firstLine=self.lines[table.getn(self.visible)]
        local shown
        y,shown=self:CommonRows(obj,name,y,rest,self.sharedRows)
        local foldedOnly=firstLine==self.visible[table.getn(self.visible)]
        if foldedOnly then
            firstLine.text:SetText(self:TabLabel(name))
            self:Font(firstLine.text,DFUI.Typography.style.groupTitle.size,firstLine.text:GetWidth())
        end
        self.restLines={}
        for _,spec in ipairs({{"edit","大小与位置"},{"more","更多选项"},{"global","单独配色与字体"}}) do
            y=self:FoldRows(name,y,spec[1],spec[2],rest[spec[1]],foldedOnly)
        end
        -- Keep every setting on its source page. Related tabs are direct
        -- links, so reset and editor actions always apply to the visible page.
        self.otherRows,self.otherPages=0,{}
        y=self:PageLinks(name,y)
        if shown+self.otherRows==0 then return self:Open(name,obj.groups[1].ids[1]) end
        local scroll=self.keepScroll
        self.keepScroll=nil
        return self:EndList(y,scroll)
    end
    if self.expandedPage==name and DFUI_CUR_PROFILE.__simple then
        y=self:SectionLine(y,DFUI.Presets.L("全部选项"),DFUI.Presets.L("收起高级"),function() W.expandedPage=nil W:Open(name) end,resetLabel,resetPage)
    end
    if name=="概览" then y=self:Home() end
    b.selectedTab=1
    for _,g in ipairs(obj.groups) do
        y=self:Heading(g,y)
        for _,key in ipairs(g.ids) do
            local r=S.entries[key]
            local d=r and r.field and r.field.def
            local hide=d and DFUI.PlateSettings:RequiresEnhanced(d) and not SUPERWOW_VERSION
                and not P.active.config.showUnsupported and id~=key
            if self.v2 and name=="姓名板" and key=="Nameplates.renderMode" and self.modeButton:IsShown() then hide=true end
            if r and not hide then
                if b.selectedTab==1 then b.selectedTab=full and 9 or r.tab end
                y=self:Row(r,y)
            end
        end
    end
    local saved=self.positions[name] or {}
    local anchor=saved.id and self.rows[saved.id]
    local pos=anchor and anchor:IsShown() and anchor.yTop+saved.delta or saved.scroll or 0
    if self.v2 then
        -- Expanded groups also need the current viewport, not the previous
        -- scroll child's range before the client finishes its layout pass.
        self:EndList(y+2,pos)
    else
        self.content:SetHeight(y+12)
        b.scrollFrame:UpdateScrollChildRect()
        b:SyncScrollRange(pos)
    end
    if id and self.routes[id] and self.routes[id].object==obj then
        self:Go(self.routes[id],id)
        S.selected=S.entries[id]
        if S.selected then S:Follow(S.selected) end
    end
end
