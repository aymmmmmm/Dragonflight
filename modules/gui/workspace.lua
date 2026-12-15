-- Presentation routes never own settings. Keep the original widgets and their handlers.
local S,T,P=DFUI.gui.Settings,DFUI.tools,DFUI.Plates
local W={sections={},names={},objects={},routes={},buttons={},rows={},visible={},positions={},last={}}
DFUI.gui.Workspace=W
local tabs={"概览","信息","档案","模块开关","团队","SuperWoW","动作条","背包","施法条","聊天",
    "通用界面","微型菜单","小地图","玩家","经验与声望","错误列表","辅助功能"}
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
local function surface(f,r,g,b)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    f:SetBackdropColor(r,g,b,1)
end
local art="Interface\\AddOns\\Dragonflight\\media\\tex\\interface\\"
local gold={1,.82,0}
local white={1,.97,.91}
local muted={.79,.72,.61}
local headerHeight=72
local function metal(parent,layer,asset,left,right,top,bottom)
    local tex=parent:CreateTexture(nil,layer)
    tex:SetTexture(art..asset)
    tex:SetTexCoord(left,right,top,bottom)
    return tex
end
local function edge(f,r,g,b)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10,
        insets={left=2,right=2,top=2,bottom=2}})
    f:SetBackdropColor(r,g,b,1)
    f:SetBackdropBorderColor(.54,.46,.35,1)
end
local sample=DFUI.gui.Samples
local scenes={
    ["玩家"]={"Unit",1},["目标"]={"Unit",2},["宠物"]={"Unit",3},["队伍"]={"Unit",4},
    ["独立增益栏"]={"Unit",5},["目标的目标"]={"Unit",6},["焦点"]={"Unit",7},
    ["小框架共用"]={"Unit",3},["护盾"]={"Unit",8},["共用配色"]={"Unit",11},
    ["治疗预读"]={"Unit",12},["团队"]={"Raid",3},["施法条"]={"Cast",1},
    ["姓名板"]={"Plate",1},["完整姓名板"]={"Plate",1},["动作条"]={"Bars",1},
    ["战斗提示"]={"Bars",1},["血球与蓝球"]={"Bars",8},
    ["背包"]={"Bags",1},["小地图"]={"Map",1},["聊天"]={"Chat",1},
    ["经验与声望"]={"Xprep",1},["微型菜单"]={"Micro",1},["辅助功能"]={"Assist",1},
    ["拾取与投骰"]={"Loot",1},["鼠标提示"]={"Tooltip",1},["装备"]={"Tooltip",3},
}
local function font(fs,size,width)
    local path=T.GUIFont()
    local minimum=size==17 and 14 or size==14 and 12 or 11
    size=math.max(minimum,T.ScaledSize(size))
    if width then size=DFUI.Typography.Fit(fs:GetText() or "",width,path,size,"",minimum) end
    fs:SetFont(path,size,"")
    if fs.SetShadowColor and fs.SetShadowOffset then DFUI.Typography.Shadow(fs) end
end
function W:Font(fs,size,width)
    font(fs,size,width)
end
-- Keep the original button scripts, highlight and disabled states.
local function style(w,primary)
    if not w.dfFace then
        edge(w,.092,.077,.062)
        local face
        if primary then
            face=metal(w,"ARTWORK","redbutton2x.BLP",0,80/128,0,22/128)
        else
            face=w:CreateTexture(nil,"ARTWORK")
            face:SetTexture("Interface\\Buttons\\WHITE8X8")
            face:SetVertexColor(.22,.2,.17,.85)
            if face.SetGradientAlpha then face:SetGradientAlpha("VERTICAL",.05,.04,.03,.5,.34,.31,.27,.95) end
        end
        face:SetPoint("TOPLEFT",w,"TOPLEFT",3,-3)
        face:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",-3,3)
        w.dfFace=face
    end
    if w.text then
        font(w.text,13,w:GetWidth()-14)
        if w.popup then w.dfWorkspace=true end
    end
end
function W:Skin(w,primary)
    style(w,primary)
end
function W:Field(w)
    edge(w,.045,.039,.034)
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
    local line=at(parent:CreateTexture(nil,"BACKGROUND"),parent,8,y)
    line:SetWidth((width or 820)-16)
    line:SetHeight(1)
    line:SetTexture(.41,.34,.24,.65)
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
function W:ShowSheet(f)
    if self.current.tab and not self.sheet then self:Remember() end
    if self.sheet~=f then self:DropSheet() end
    T.CloseDropDown()
    self.base:StopScroll()
    self.base.scrollFrame:Hide()
    self.base.slider:Hide()
    self.sheet=f
    f:ClearAllPoints()
    f:SetParent(self.body)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(self.body:GetFrameLevel()+2)
    f:SetScale(1)
    f:SetPoint("TOP",self.body,"TOP",0,-52)
    f:Show()
end
function W:ReturnToProfiles()
    self:Open("档案")
end
function W:ToggleSample()
    self.hideSample=not self.hideSample
    if self.hideSample then
        self.collapsed={name=self.current.name,kind=sample.kind,mode=sample.mode,key=sample.editKey}
    end
    self:Refresh()
    local saved=self.collapsed
    if not self.hideSample then
        if saved and saved.name==self.current.name and sample.shown then sample:Select(saved.kind,saved.mode,saved.key) end
        self.collapsed=nil
    end
end
function W:Styles(show)
    if not self.styleBar and show then
        local bar=CreateFrame("Frame",nil,self.body)
        bar:SetWidth(796) bar:SetHeight(80)
        bar:SetPoint("BOTTOM",self.body,"BOTTOM",0,4)
        P:BuildStyleTools(self,bar)
        font(self.status,13,780)
        self.styleBar=bar
    end
    self.confirm=nil
    if show then
        self.styleBar:Show()
        self.status:SetText("账号样式    输入名称保存，或选择已有样式应用到当前角色")
    elseif self.styleBar then
        self.styleBar.profile:ClearFocus()
        self.styleBar:Hide()
    end
    self:Refresh()
end
function W:Preview()
    local name=self.current.name
    local scene=scenes[name]
    local styles=name=="完整姓名板" and self.styleBar and self.styleBar:IsShown()
    if name=="完整姓名板" then
        self.styles.text:SetText(styles and "收起样式" or "样式管理")
        self.styles:Show()
    else
        self.styles:Hide()
        if self.styleBar then self.styleBar.profile:ClearFocus() self.styleBar:Hide() end
    end
    local bottom=46+(styles and 84 or 0)
    self.side=false
    self.listWidth=self.room-20
    if scene then
        sample.toggle:Show()
        sample.toggle.text:SetText(self.hideSample and "显示预览" or "收起预览")
    else sample.toggle:Hide() end
    if not scene or self.hideSample then
        sample:Close()
        return 52,bottom
    end
    local same=sample.shown and self.sceneName==name
    self.sceneName=name
    sample:Viewport(true)
    sample:EnsurePicker(scene[1])
    local page=sample.pages[scene[1]]
    local side=not self.compact and self.room>=846 and not sample.large and
        (scene[1]=="Unit" or (page and not page.wide)) or false
    self.side=side
    local width=side and math.min(340,self.room-562) or self.room
    -- Reserve six rows in the normal editor. An explicitly opened style bar uses two rows.
    local budget=612-46-60-38-6*44
    local height=side and (page and 464 or 282) or (sample.large and budget or page and not page.wide and 252 or 178)
    sample.resize.text:SetText(sample.large and "缩小" or "放大")
    font(sample.caption,12)
    font(sample.resize.text,13,48)
    font(sample.copy.text,13,108)
    if side then self.listWidth=self.room-width-22 end
    local panel=sample.panel
    panel:SetWidth(width) panel:SetHeight(height)
    at(panel,self.body,self.room-width,52)
    sample.previous:Show()
    sample.object:Show()
    if not self.previewTitle then
        self.previewTitle=at(T.CreateFont(panel,13,"实时预览",white),panel,16,14)
        font(self.previewTitle,13)
        sample.caption:SetTextColor(unpack(muted))
        edge(panel,.063,.053,.046)
        for _,btn in ipairs({sample.previous,sample.object,sample.copy,sample.resize}) do style(btn) end
    end
    if side then self.previewTitle:Hide() else self.previewTitle:Show() end
    local start=side and 8 or math.floor((width-206)/2)
    for _,pick in pairs(sample.pickers) do
        at(pick,panel,start+31,9)
        pick:SetWidth(144)
        style(pick)
    end
    at(sample.previous,panel,start,9)
    at(sample.object,panel,start+179,9)
    at(sample.resize,panel,width-68,9)
    at(sample.copy,panel,side and 10 or width-196,side and 41 or 9)
    sample.copy:SetWidth(120)
    sample.question:SetWidth(width-26)
    sample.limit=width-30
    sample.room=height-(side and 114 or 78)
    sample.canvas:ClearAllPoints()
    sample.canvas:SetPoint("CENTER",panel,"CENTER",0,side and -22 or -6)
    if not same then sample.source=nil end
    sample:Select(scene[1],same and sample.mode or scene[2],same and sample.editKey or nil)
    return side and 52 or 60+height,bottom
end
local function label(parent,size,color)
    local fs=T.CreateFont(parent,size,"",color or white,"LEFT")
    font(fs,size)
    return fs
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
    b:Hide()
    return b
end
local function choose(b,name)
    b.selectedValue=name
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
function W:Clamp()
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
    local x,y=main:GetLeft(),main:GetBottom()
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
    at(S.edit,title,width-S.edit:GetWidth()-18,34)
    self.left=compact and 12 or 214
    self.room=width-self.left-12
    b.rightTex:SetWidth(self.room+12)
    self.body:SetWidth(self.room)
    at(self.body,main,self.left,0)
    if self.sheet then self:Header(self.current)
    elseif self.current then self:Refresh() end
end
function W:ScrollSkin(slider,height)
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetWidth(7)
    track:SetPoint("TOP",slider,"TOP",0,0)
    track:SetPoint("BOTTOM",slider,"BOTTOM",0,0)
    track:SetTexture(.18,.14,.1,.8)
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetWidth(7) thumb:SetHeight(height)
    thumb:SetTexture(.55,.39,.23,1)
    slider:SetThumbTexture(thumb)
end
function W:BuildNavigation()
    local rail=self.rail
    local scroll=at(CreateFrame("ScrollFrame",nil,rail),rail,4,6)
    self.navScroll,self.navHeight=scroll,564
    scroll:SetWidth(181) scroll:SetHeight(self.navHeight)
    local list=CreateFrame("Frame",nil,scroll)
    list:SetWidth(181)
    local slider=at(CreateFrame("Slider",nil,rail),rail,184,6)
    self.navSlider=slider
    slider:SetWidth(14) slider:SetHeight(self.navHeight)
    slider:SetOrientation("VERTICAL") slider:SetValueStep(1)
    slider:SetScript("OnValueChanged",function() scroll:SetVerticalScroll(slider:GetValue()) end)
    local function wheel() slider:SetValue(math.max(0,math.min(W.navMax,slider:GetValue()-arg1*90))) end
    scroll:EnableMouseWheel(true) scroll:SetScript("OnMouseWheel",wheel)
    self.objectButtons={}
    local y=0
    local function add(name,heading)
        local h=heading and 34 or 30
        local btn=at(T.CreateButton(list,name,181,h,true,gold),list,0,y)
        btn.navTop=y
        btn:EnableMouseWheel(true) btn:SetScript("OnMouseWheel",wheel)
        btn.text:ClearAllPoints()
        btn.text:SetPoint("LEFT",btn,"LEFT",heading and 14 or 29,0)
        if heading then
            style(btn)
            self.buttons[name]=btn
            btn:SetScript("OnClick",function() W:Section(name) end)
        else
            self.objectButtons[name]=btn
            btn:SetScript("OnClick",function() W:Open(name) end)
        end
        font(btn.text,heading and 14 or 13,heading and 158 or 146)
        btn.marker=btn:CreateTexture(nil,"ARTWORK")
        btn.marker:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        btn.marker:SetAllPoints(btn)
        btn.marker:SetVertexColor(1,.78,.28,.65)
        btn.marker:Hide()
        y=y+h
    end
    for _,section in ipairs(self.names) do
        add(section,true)
        for _,name in ipairs(self.sections[section]) do
            if name~=section then add(name,false) end
        end
        y=y+8
    end
    list:SetHeight(y)
    scroll:SetScrollChild(list)
    scroll:UpdateScrollChildRect()
    self.navMax=math.max(0,y-self.navHeight)
    self:ScrollSkin(slider,math.floor(self.navHeight*self.navHeight/y))
    slider:SetMinMaxValues(0,self.navMax)
    slider:SetValue(0)
end
function W:HighlightObject(obj)
    local target=self.objectButtons[obj.name] or self.buttons[obj.section]
    for _,buttons in ipairs({self.buttons,self.objectButtons}) do
        for _,btn in pairs(buttons) do
            if btn==target then btn.marker:Show() else btn.marker:Hide() end
            btn.text:SetTextColor(unpack((buttons==self.buttons or btn==target) and white or gold))
        end
    end
    local pos=self.navSlider:GetValue()
    if target.navTop<pos or target.navTop+target:GetHeight()>pos+self.navHeight then
        self.navSlider:SetValue(math.min(self.navMax,math.max(0,target.navTop-64)))
    end
end
function W:Attach(base,home)
    if base.workspace then return end
    if not (base.leftTex and base.rightTex and home and home.closeBtn and home.minBtn and home.timeText) then return end
    if sample.docked or sample.pageKind then sample:Close() end
    if not self.loaded then self:Baseline() end
    base.workspace,self.base=self,base
    local main,title=base.mainFrame,base.titleFrame
    base.tabFrame:Hide() base.panelTitle:Hide() base.wheelHint:Hide() base.subFrame:Hide()
    base:StopScroll()
    base.CONSTANTS.SCROLL_STEP_SIZE=132
    title:ClearAllPoints() title:SetPoint("BOTTOM",main,"TOP",0,0)
    title:EnableMouse(true)
    title:SetScript("OnMouseDown",function() main:StartMoving() end)
    title:SetScript("OnMouseUp",function() main:StopMovingOrSizing() W:Clamp() end)
    base.dragonText:SetText("DFUI 设置选项") base.dragonText:SetAlpha(1)
    base.dragonText:ClearAllPoints()
    base.dragonText:SetPoint("TOP",title,"TOP",0,-5)
    home.closeBtn:ClearAllPoints() home.closeBtn:SetPoint("TOPRIGHT",title,"TOPRIGHT",-6,-2)
    self.headerHeight=headerHeight
    DFUI.gui.Samples.toggle:Hide()
    self.rail=at(CreateFrame("Frame",nil,main),main,0,0)
    self.rail:SetWidth(202) self.rail:SetHeight(576)
    edge(self.rail,.052,.043,.037)
    self.body=CreateFrame("Frame",nil,main)
    self.body:SetHeight(576)
    edge(main,.055,.046,.039)
    local rock=main:CreateTexture(nil,"BACKGROUND")
    rock:SetTexture(art.."UI-Background-Rock.blp")
    rock:SetPoint("TOPLEFT",main,"TOPLEFT",4,-4)
    rock:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",-4,4)
    rock:SetAlpha(.16)
    base.panelFading=false
    DFUI.activeScripts["GUI PanelFade"]=false
    -- The ScrollFrame is a sibling of the toolbar. Keep its entire viewport clear.
    base.leftTex:Hide()
    base.rightTex:ClearAllPoints()
    base.rightTex:SetPoint("TOPRIGHT",main,"TOPRIGHT",0,0)
    base.rightTex:SetHeight(576)
    base.rightTex:SetVertexColor(.045,.036,.03,1)
    base.rightTex:SetAlpha(DFUI:GetTempDB("GUI-Dragonflight","sideView") or .3)
    self.body:SetFrameLevel(main:GetFrameLevel()+1)
    base.scrollFrame:SetFrameLevel(main:GetFrameLevel()+2)
    base.slider:SetFrameLevel(main:GetFrameLevel()+3)
    font(base.dragonText,14)
    surface(title,.069,.057,.046)
    self.titleBand=metal(title,"ARTWORK","UIFrameMetalHorizontal2x.BLP",0,1,37/256,77/256)
    self.titleBand:SetPoint("TOPLEFT",title,"TOPLEFT",0,0)
    self.titleBand:SetPoint("TOPRIGHT",title,"TOPRIGHT",0,0)
    self.titleBand:SetHeight(28)
    for _,b in ipairs({home.minBtn,home.closeBtn}) do
        b:SetHeight(24)
        style(b,b==home.closeBtn)
        b.text:SetTextColor(unpack(DFUI:GetTempDB("GUI-Dragonflight","homeMinMaxColor")))
    end
    home.timeText:SetTextColor(unpack(DFUI:GetTempDB("GUI-Dragonflight","homeTimeColor")))
    sample.toggle:SetParent(self.body)
    sample.toggle:ClearAllPoints()
    sample.toggle:SetPoint("TOPRIGHT",self.body,"TOPRIGHT",0,-10)
    sample.toggle:SetHeight(32) sample.toggle:SetWidth(118)
    style(sample.toggle)
    self.styles=button(self.body,"样式管理",110,function() W:Styles(not W.styleBar or not W.styleBar:IsShown()) end)
    self.styles:SetPoint("RIGHT",sample.toggle,"LEFT",-6,0)
    self.styles:Hide()
    self.footer=CreateFrame("Frame",nil,main)
    self.footer:SetPoint("BOTTOMLEFT",main,"BOTTOMLEFT",0,0)
    self.footer:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",0,0)
    self.footer:SetHeight(36)
    self.footer:SetFrameLevel(main:GetFrameLevel()+4)
    edge(self.footer,.064,.052,.043)
    self.scope=at(label(self.footer,12,muted),self.footer,16,9)
    self.notice=at(label(self.footer,12,gold),self.footer,245,9)
    self.content=CreateFrame("Frame",nil,base.scrollFrame)
    self.content.Count=function(_,text,bad) W:Feedback(text,bad and "error" or nil) end
    self.content.Refresh=function() W:Refresh() end
    self.objectTitle=label(self.body,17)
    self.prevGroup=button(self.body,"<",30,function() W:StepGroup(-1) end)
    self.nextGroup=button(self.body,">",30,function() W:StepGroup(1) end)
    self.sectionPicker=picker(self.body,self.names,152,function(v) W:Section(v) end)
    self:BuildNavigation()
    self:ScrollSkin(base.slider,36)
    self:InitActions()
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
        if g.name==self.groupPicker.selectedValue then
            self:Go(list[math.mod(i-1+delta+table.getn(list),table.getn(list))+1])
            return
        end
    end
end
function W:Header(obj)
    local section=obj.section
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
        self.objPicker.roleSize=17
        choose(self.objPicker,obj.name)
    else
        at(self.objectTitle,self.body,x+8,14)
        self.objectTitle:SetText(obj.name)
        font(self.objectTitle,17,174)
        self.objectTitle:Show()
    end
    x=self.compact and x+190 or self.room-506
    if table.getn(obj.groups)>1 then
        if not obj.picker then
            local groups={}
            for _,group in ipairs(obj.groups) do table.insert(groups,group.name) end
            obj.picker=picker(self.body,groups,198,function(name)
                for _,group in ipairs(obj.groups) do if name==group.name then W:Go(group) return end end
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
        choose(obj.picker,obj.groups[1].name)
    end
    if not self.fps then
        self.fps=label(self.body,12,muted)
        self.fps:SetPoint("TOPRIGHT",self.body,"TOPRIGHT",-14,-17)
    end
    if obj.name=="错误列表" or obj.name=="诊断" then
        self.fps:SetText(GetFramerate and string.format("帧率 %.1f",GetFramerate()) or "")
        self.fps:Show()
    else self.fps:Hide() end
    local scope="档案   "..(DFUI_CUR_PROFILE[UnitName("player")] or "Default")
    if obj.name=="迁移与恢复" then scope="当前档案 · 迁移预览"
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
    self.scope:SetText(DFUI.TruncateToWidth(scope,210,self.scope))
end
-- Each borrowed widget has one active parent. Put it back before opening a utility panel.
local function release(row)
    local old=row.old
    if not old then return end
    local w=row.input
    w:ClearAllPoints()
    w:SetParent(old.parent)
    for _,point in ipairs(old.points) do w:SetPoint(unpack(point)) end
    if w.label and old.label then w.label:Show() end
    if old.hit and old.hit[1] then w:SetHitRectInsets(unpack(old.hit))
    elseif w.SetHitRectInsets then w:SetHitRectInsets(0,0,0,0) end
    w:SetWidth(old.width) w:SetHeight(old.height)
    row.old,row.input=nil,nil
end
local function mount(row,w)
    local old={points={},parent=w:GetParent(),width=w:GetWidth(),height=w:GetHeight()}
    for i=1,w:GetNumPoints() or 0 do table.insert(old.points,{w:GetPoint(i)}) end
    if w.label then old.label=w.label:IsShown() w.label:Hide() end
    if w.SetHitRectInsets then
        if w.GetHitRectInsets then old.hit={w:GetHitRectInsets()} end
        w:SetHitRectInsets(0,0,0,0)
    end
    row.old,row.input=old,w
    w:ClearAllPoints() w:SetParent(row)
end
function W:Clear()
    for _,row in ipairs(self.visible) do
        release(row)
        row:Hide()
    end
    self.visible={}
end
function W:Place(row,y,h)
    row.yTop=y
    row:SetWidth(self.listWidth)
    row:SetHeight(h)
    at(row,self.content,0,y)
    table.insert(self.visible,row)
    row:Show()
    return y+h
end
function W:Heading(g,y)
    if not g.header then
        g.header=CreateFrame("Frame",nil,self.content)
        local text=at(label(g.header,14,white),g.header,10,9)
        text:SetText(g.name)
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
            b.text:SetTextColor(unpack(gold))
        end
    end
    row.stepBack:Show() row.stepForward:Show()
    row.stepBack:ClearAllPoints() row.stepForward:ClearAllPoints()
    row.stepBack:SetPoint("RIGHT",w,"LEFT",-4,0)
    row.stepForward:SetPoint("LEFT",w,"RIGHT",4,0)
end
function W:Row(r,y)
    local full=r.m=="full"
    local row=self.rows[r.id]
    if not row then
        if full then row=P:CreateSettingsRow(self.content,r.field)
        else
            row=CreateFrame("Frame",nil,self.content)
            row.label=label(row,13)
            row.label:SetJustifyH("LEFT")
        end
        row.id=r.id
        row.hint=label(row,12,muted)
        row.hint:SetJustifyH("LEFT")
        self.rows[r.id]=row
    end
    if full then
        row:Sync(P.active.config)
    else
        row.label:SetText(r.title)
        if r.widget then mount(row,r.widget) end
    end
    local why,conflict=S:Reason(r)
    local hint=(why~="角色独立设置" and why) or (not full and r.tab~=4 and r.note) or ""
    if not full and not why and r.note==r.title then hint="" end
    if r.tab==4 and why==S.reasonText.reload then hint="" end
    if r.id=="Meter.enabled" then hint="/dfmeter" end
    if r.id=="GUI-Dragonflight.homeTimeColor" then hint="在档案与诊断 → 关于查看时间颜色" end
    if self.pending[r.id] then hint=conflict and (S.reasonText.reload.." · "..hint) or S.reasonText.reload end
    if r.id=="SuperWoW.selectionCircleStyle" and SUPERWOW_VERSION then
        hint=({"默认不完整圆","完整圆形","带箭头圆形","经典朝向圆形"})[DFUI:GetTempDB(r.m,r.k)] or hint
    end
    row.hint:SetTextColor(unpack(conflict or self.pending[r.id] and {.95,.74,.46} or muted))
    if not full then font(row.label,13) else row.label:SetText(row.fullLabel) end
    font(row.hint,12)
    local _,size=row.label:GetFont()
    local _,hintSize=row.hint:GetFont()
    local stacked=self.narrow or (full and size>24)
    local column=math.min(334,self.listWidth-300)
    local room=stacked and self.listWidth-22 or column-54
    row.label:SetWidth(room)
    local long=DFUI.MeasureWidth(hint,row.hint)>room*1.85 or string.find(hint,"\n.*\n")
    if long and not row.expand then
        row.expand=button(row,"展开",54,function()
            row.expanded=not row.expanded
            W:Refresh()
        end)
        row.expand:SetHeight(25)
    end
    if row.expand then
        if long then
            row.expand.text:SetText(row.expanded and "收起" or "展开")
            row.expand:Show()
        else row.expand:Hide() end
    end
    row.hint:SetWidth(room)
    if long and not row.expanded then
        local compact=string.gsub(hint,"\n"," ")
        hint=DFUI.TruncateToWidth(compact,room*1.75,row.hint)
    end
    row.hint:SetText(hint)
    local height=math.max(row.label:GetHeight() or 0,size+4)
    local note=hint~="" and math.max(row.hint:GetHeight() or 0,hintSize+3) or 0
    local more=long and 29 or 0
    local controls=W:Prerequisite(r) and 70 or 44
    local h=math.max(stacked and 0 or controls,height+note+more+16)
    local top=(h-height-note-more)/2
    local inset=stacked and 10 or 18
    at(row.label,row,inset,top)
    at(row.hint,row,inset,top+height+2)
    if long then at(row.expand,row,inset,top+height+note+4) end
    local x=stacked and (row.chip and 42 or 12) or column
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
        w:ClearAllPoints()
        w:SetPoint("LEFT",row,"LEFT",x,shift)
        if w.text then
            w:SetWidth(222) w:SetHeight(30)
            if w.StepChoice and (full or w.dfSettingChoices) then
                w:ClearAllPoints()
                w:SetPoint("LEFT",row,"LEFT",x+31,shift)
                w:SetWidth(math.min(222,self.listWidth-x-138))
                self:ChoiceSteps(row,w)
            end
            style(w)
            if full then
                local text=DFUI.PlateSettings:Text(P.active.config.settingsLanguage,w.selectedValue)
                w.text:SetText(DFUI.TruncateToWidth(text,w:GetWidth()-16,w.text))
            end
        elseif w.valueText then
            w:SetWidth(135) w:SetHeight(30)
            font(w.valueText,13,76)
            w:SetBackdropBorderColor(.69,.53,.3,1)
            w:SetBackdropColor(.12,.09,.05,1)
        elseif (full and r.kind=="checkbox") or (not full and type(DFUI:GetTempDB(r.m,r.k))=="boolean") then
            w:SetWidth(25) w:SetHeight(25)
            if w.SetHitRectInsets then
                if stacked or long then w:SetHitRectInsets(0,0,0,0)
                else w:SetHitRectInsets(-x+4,-183,math.min(-2,14-h/2),math.min(-2,14-h/2)) end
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
                    row.range=label(row,12,muted)
                    row.range:SetPoint("LEFT",w,"RIGHT",10,0)
                end
                row.range:SetText(range[1].." – "..range[2])
                font(row.range,12,100)
            end
        end
        if row.chip then row.chip:ClearAllPoints() row.chip:SetPoint("LEFT",row,"LEFT",x-31,shift) end
    end
    if row.reset then
        row.reset:SetWidth(66) row.reset.text:SetText("恢复")
        row.reset:ClearAllPoints() row.reset:SetPoint("RIGHT",row,"RIGHT",-4,shift)
    end
    row.shift=shift
    if r.id=="Meter.enabled" and DFUI.Meter and DFUI.Meter.db then
        if not row.openMeter then
            row.openMeter=T.CreateButton(row,"显示统计",115,26,false,DFUI.Typography.gold)
            row.openMeter:SetPoint("RIGHT",row,"RIGHT",-92,0)
            row.openMeter:SetScript("OnClick",function()
                self.base.mainFrame:Hide()
                self.base.titleFrame:Hide()
                DFUI.Meter:Command("")
            end)
        end
        row.openMeter:ClearAllPoints()
        row.openMeter:SetPoint("RIGHT",row,"RIGHT",-92,shift)
        if row.input and row.input.SetHitRectInsets then row.input:SetHitRectInsets(-x+4,-25,-2,-2) end
    end
    self:Actions(row,r)
    return self:Place(row,y,h)
end
function W:Home()
    if not self.home then
        self.home=CreateFrame("Frame",nil,self.content)
        at(label(self.home,17,gold),self.home,16,10):SetText("常用设置")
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
        self.resume.text:SetText("继续编辑  ·  "..self.previous)
        self.resume:Show()
    else self.resume:Hide() end
    return self:Place(self.home,0,350)
end
function W:Remember()
    if not self.current then return end
    local pos=self.base.scrollFrame:GetVerticalScroll()
    local saved={scroll=pos}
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
    if not obj or not obj.picker or not obj.picker:IsShown() then return end
    local match
    for _,g in ipairs(obj.groups) do
        if (g.top or 0)<=pos+45 then match=g end
    end
    if match and obj.picker.selectedValue~=match.name then choose(obj.picker,match.name) end
end
function W:Go(g,id)
    local row=id and self.rows[id]
    self.base:SyncScrollRange(row and row:IsShown() and row.yTop-42 or g.top or 0)
    if g.object.picker then choose(g.object.picker,g.name) end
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
        self:Feedback("已定位  ·  "..g.object.name.." / "..g.name.." / "..r.title,"ok")
    end
    self.locating=nil
end
function W:Legacy(tab,r)
    local b=self.base
    self:Clear()
    self.content:Hide()
    local child=b.scrollChildren[tab]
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
    local b=self.base
    local scroll=b.scrollFrame
    local top,bottom=self:Preview()
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",b.mainFrame,"TOPLEFT",self.left,-top)
    scroll:SetPoint("BOTTOMRIGHT",b.mainFrame,"BOTTOMLEFT",self.left+self.listWidth,bottom)
    b.slider:ClearAllPoints()
    b.slider:SetPoint("TOP",scroll,"TOPRIGHT",12,0)
    b.slider:SetPoint("BOTTOM",scroll,"BOTTOMRIGHT",12,0)
    b.slider:Show()
    scroll:Show()
end
function W:Refresh()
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
    local obj=self.objects[name]
    if not obj then return end
    local b=self.base
    local full=name=="完整姓名板"
    if not self.current or self.current.name~=name or id then self.confirm=nil end
    local blocked=full and not S:CanEditPlate(S.entries["full.nameplates.width"])
    if blocked then obj=self.objects["姓名板"] name=obj.name full=false id="Nameplates.renderMode" end
    self.drag=nil
    if not self.searching and not self.sheet then self:Remember() end
    self:DropSheet()
    if self.origin and not self.locating and (self.searching or obj~=self.current) then self:ClearQuery() end
    self.searching=nil
    S.edit:ClearFocus()
    self:UpdateTabs()
    self.body:Show()
    self.modal:Hide()
    if self.origin then self.back:Show() end
    S:Dismiss() T.CloseDropDown() b:StopScroll()
    self:Clear()
    for _,child in pairs(b.scrollChildren) do child:Hide() end
    self.current=obj
    self.last[obj.section]=name
    if name~="概览" then self.previous=name end
    if blocked then
        local message="将姓名板模式设为「完整」并重载界面"
        if DFUI_Libs.libnameplate:Mode()=="external" then message="姓名板由外部插件控制，仅供查看"
        elseif not DFUI:GetTempDB("Nameplates","enabled") then message="请先启用姓名板模块并重载界面"
        elseif DFUI:GetTempDB("Nameplates","renderMode")=="full" then message="请重载界面以启用完整姓名板" end
        self:Feedback(message)
    elseif self.current~=self.displayed then self:Feedback("") end
    self.displayed=self.current
    self:Header(obj)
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
    local y=0
    if name=="概览" then y=self:Home() end
    b.selectedTab=1
    for _,g in ipairs(obj.groups) do
        y=self:Heading(g,y)
        for _,key in ipairs(g.ids) do
            local r=S.entries[key]
            local d=r and r.field and r.field.def
            local hide=d and d.id and d.id>=70 and d.id<=79 and not SUPERWOW_VERSION
                and not P.active.config.showUnsupported and id~=key
            if r and not hide then
                if b.selectedTab==1 then b.selectedTab=full and 9 or r.tab end
                y=self:Row(r,y)
            end
        end
    end
    self.content:SetHeight(y+12)
    b.scrollFrame:UpdateScrollChildRect()
    local saved=self.positions[name] or {}
    local anchor=saved.id and self.rows[saved.id]
    b:SyncScrollRange(anchor and anchor:IsShown() and anchor.yTop+saved.delta or saved.scroll or 0)
    if id and self.routes[id] and self.routes[id].object==obj then
        self:Go(self.routes[id],id)
        S.selected=S.entries[id]
        if S.selected then S:Follow(S.selected) end
    end
end
