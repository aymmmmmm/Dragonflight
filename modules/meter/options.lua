setfenv(1,DFUI:GetEnv())
local M,T,P=DFUI.Meter,DFUI.tools,DFUI.Typography
local L=M.L
local titleFaces=T.FontChoices({"FRIZQT__.TTF","BigNoodleTitling","Expressway","Myriad-Pro","RobotoMono"},"barFont")
local titleNames={L("跟随 DFUI","Use DFUI font")}
for _,face in ipairs(titleFaces) do
    table.insert(titleNames,face=="FRIZQT__.TTF" and L("游戏默认","Game default") or face)
end
function M:TitleFont(c)
    local face=titleFaces[c.titleFont-1]
    return face and GetFontPath(face) or T.GUIFont()
end
local widthSpec={"width",L("窗口宽度","Width"),140,600}
local heightSpec={"height",L("窗口高度","Height"),52,460}
function M:ClampSize(width,height)
    return math.max(widthSpec[3],math.min(widthSpec[4],math.floor(width))),
        math.max(heightSpec[3],math.min(heightSpec[4],math.floor(height)))
end
local specs={
    {"style",L("样式","Style"),{L("默认","Default"),L("细条","Thin"),L("边框","Bordered"),L("完整背景","Full background")}},
    {"numbers",L("数字","Numbers"),{L("精简","Minimal"),L("紧凑","Compact"),L("完整","Complete")}},
    {"visibility",L("可见性","Visibility"),{L("始终显示","Always"),L("仅在战斗中显示","In combat"),L("仅在组队时显示","In group"),L("隐藏","Hidden")}},
    widthSpec,heightSpec,
    {"bar",L("条形高度","Bar height"),14,40},
    {"gap",L("条形间距","Padding"),0,10},
    {"alpha",L("窗口不透明度","Opacity"),20,100},
    {"background",L("背景不透明度","Background"),0,100},
    {"titleFont",L("标题字体","Title font"),titleNames},
    {"titleSize",L("标题字号","Title size"),9,16},
    {"font",L("排行字号","Row size"),10,20},
    {"icons",L("职业与技能图标","Class / spell icons")},
    {"colors",L("职业颜色","Class colors")}
}
local locale=GetLocale()
M.headerFontSize=(locale=="zhCN" or locale=="zhTW") and 14 or 13
local defaults={hudScale=1,style=1,numbers=2,width=400,height=140,bar=16,gap=4,alpha=100,background=50,
    titleFont=1,titleSize=M.headerFontSize,font=12,visibility=1,icons=true,colors=true,lock=false,pass=false,mini=false,x=-96,y=0,
    mode="damage",overall=false}
-- Saved positions are relative to the top right. Stack new windows above the bag bar.
local function defaultY(id,height)
    local _,sh=DFUI:GetScreenSizeFor(UIParent)
    return 96+height+(id-1)*(defaults.height+8)-sh
end
function M:Config(id,saved)
    local c={}
    local input=type(saved)=="table" and saved or defaults
    for k,v in pairs(defaults) do
        local a=input[k]
        if type(a)==type(v) and (type(a)~="number" or a-a==0) then c[k]=a else c[k]=v end
    end
    if type(saved)~="table" then
        c.mode=({"damage","healing","threat"})[id]
    end
    if c.hudScale<.5 or c.hudScale>2 then c.hudScale=1 end
    if not self.labels[c.mode] then c.mode="damage" end
    for _,spec in ipairs(specs) do
        local key=spec[1]
        if type(c[key])=="number" then
            local lo,hi=spec[3],spec[4]
            if not hi then lo,hi=1,table.getn(lo) end
            c[key]=math.min(hi,math.max(lo,math.floor(c[key])))
        end
    end
    if type(saved)~="table" or type(saved.y)~="number" or saved.y-saved.y~=0 then
        c.y=defaultY(id,c.height)
    end
    return c
end

function M:RestoreConfig(id,saved)
    -- Even an exact match for an earlier default can be an intentional placement.
    return self:Config(id,saved)
end

local function listPanel(cover)
    local panel=M:Panel(cover)
    panel.buttons={}
    panel:Hide()
    return panel
end

function M:Dismiss()
    if not self.menu then return end
    self:MenuFace(nil)
    self.branch:Hide()
    self.menu:Hide()
    self.menu.owner=nil
    self.cover:Hide()
end

local function menuButton()
    local w=M.menu.owner
    local action,value=this.action,this.value
    if action=="group" then M:Branch(this) return end
    M:Dismiss()
    if action=="sub" then M:Menu(w,value) return end
    if action=="mode" then
        w.cfg.mode=value
        w.selected,w.offset=nil,0
    elseif action=="scope" then
        w.scope=value
        w.cfg.overall=value=="overall"
        w.selected,w.offset=nil,0
    elseif action=="choice" then
        w.cfg[M.menu.option]=value
        M:Preview()
        return
    elseif action=="edit" then M:Edit(w) return
    elseif action=="settings" then
        local base=DFUI.gui.Base
        if base and base.OpenConfig then
            base:OpenConfig()
            local settings=DFUI.gui.Settings
            if settings and settings.entries then settings:Jump(settings.entries["Meter.enabled"]) end
        else M:Edit(w) end
        return
    elseif action=="lock" then w.cfg.lock=not w.cfg.lock
    elseif action=="pass" then
        w.cfg.pass=true
        w.selected=nil
        DEFAULT_CHAT_FRAME:AddMessage(L("输入 /dfmeter 恢复窗口交互。","Type /dfmeter to restore interaction."))
    elseif action=="reset" then M:Reset()
    elseif action=="delete" then M:Remove(w) return
    elseif action=="add" then M:Add() return end
    M:Draw(w)
end

local function hover()
    if this.action=="group" then M:Branch(this)
    elseif this.parentList==M.menu then M.branch:Hide() end
end

-- Measure each popup independently. Only the list of old fights may need truncation.
local function beginList(panel,width)
    panel.n,panel.y,panel.width=0,7,width or 92
end
local function item(panel,title,action,value,selected,disabled,divider)
    panel.n=panel.n+1
    local b=panel.buttons[panel.n]
    if not b then
        b=T.CreateButton(panel,"",100,20,true)
        panel.buttons[panel.n]=b
        b.parentList=panel
        b.text:ClearAllPoints()
        b.text:SetJustifyH("LEFT")
        b.text:SetHeight(18)
        b.text:SetFont(T.GUIFont(),P.style.option.size,"")
        P.Shadow(b.text)
        b.mark=b:CreateTexture(nil,"ARTWORK")
        b.mark:SetWidth(18) b.mark:SetHeight(18)
        b.mark:SetPoint("LEFT",b,"LEFT",0,0)
        b.arrow=b:CreateTexture(nil,"ARTWORK")
        M:Skin(b.arrow,"next")
        b.arrow:SetWidth(14) b.arrow:SetHeight(14)
        b.arrow:SetPoint("RIGHT",b,"RIGHT",-6,0)
        b.divider=b:CreateTexture(nil,"BACKGROUND")
        b.divider:SetTexture(.57,.49,.37,.55)
        b.divider:SetHeight(1)
        b.divider:SetPoint("BOTTOMLEFT",b,"TOPLEFT",3,3)
        b.divider:SetPoint("BOTTOMRIGHT",b,"TOPRIGHT",-3,3)
        b:SetScript("OnClick",menuButton)
        b:SetScript("OnEnter",hover)
    end
    if divider then panel.y=panel.y+7 b.divider:Show() else b.divider:Hide() end
    b.action,b.value=action,value
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",panel,"TOPLEFT",5,-panel.y)
    b.text:ClearAllPoints()
    b.indent=selected~=nil and 20 or 8
    b.pad=action=="group" and 22 or 9
    b.text:SetPoint("LEFT",b,"LEFT",b.indent,0)
    if selected~=nil then
        M:Skin(b.mark,selected and "selected" or "radio")
        b.mark:Show()
    else b.mark:Hide() end
    if action=="group" then b.arrow:Show() else b.arrow:Hide() end
    if disabled then b:Disable() else b:Enable() end
    -- 有选中标记的是选项，其余是操作，按列表行取色。删除和重置用危险色。
    local role=selected~=nil and "option" or "rowMain"
    if not disabled and (action=="reset" or action=="delete") then role="danger" end
    b.text:SetTextColor(P.Color(role,disabled and "disabled" or selected and "selected" or nil))
    b.caption=title
    local measured=DFUI.MeasureWidth(title,T.GUIFont(),P.style.option.size,"")
    panel.width=math.max(panel.width,math.ceil(measured)+b.indent+b.pad+12)
    panel.y=panel.y+20
end
local function finishList(panel)
    local width=math.min(264,panel.width)
    panel:SetWidth(width)
    panel:SetHeight(panel.y+7)
    for i,b in ipairs(panel.buttons) do
        if i<=panel.n then
            local space=width-10-b.indent-b.pad
            b:SetWidth(width-10)
            b.text:SetWidth(space)
            b.text:SetText(DFUI.TruncateToWidth(b.caption,space,b.text))
            b:Show()
        else b:Hide() end
    end
    panel:ClearAllPoints()
end
function M:Branch(anchor)
    local panel=self.branch
    local group=self.groups[anchor.value]
    beginList(panel,110)
    for i=2,table.getn(group) do
        local key=group[i]
        item(panel,self.labels[key],"mode",key,self.menu.owner.cfg.mode==key)
    end
    finishList(panel)
    local sw=DFUI:GetScreenSizeFor(UIParent)
    local right=self.menu:GetRight() or sw
    if right+panel:GetWidth()>sw then
        panel:SetPoint("TOPRIGHT",anchor,"TOPLEFT",-3,7)
    else
        panel:SetPoint("TOPLEFT",anchor,"TOPRIGHT",3,7)
    end
    panel:Show()
end

function M:Menu(w,kind)
    local choice=type(kind)=="table"
    if self.editing and not choice then self:EndEdit(false) end
    if not self.menu then
        local cover=CreateFrame("Button","DFUIMeterPopup",UIParent)
        cover:SetAllPoints(UIParent)
        cover:SetFrameStrata("FULLSCREEN_DIALOG")
        cover:RegisterForClicks("LeftButtonUp","RightButtonUp")
        cover:SetScript("OnClick",function() M:Dismiss() end)
        table.insert(UISpecialFrames,"DFUIMeterPopup")
        cover:SetScript("OnHide",function() M:MenuFace(nil) end)
        self.cover=cover
        self.menu=listPanel(cover)
        self.branch=listPanel(cover)
        self.menu:SetFrameStrata("FULLSCREEN_DIALOG")
        self.branch:SetFrameStrata("FULLSCREEN_DIALOG")
        self.branch:SetFrameLevel(self.menu:GetFrameLevel()+4)
    end
    self.branch:Hide()
    local menu=self.menu
    menu.owner=w
    self.cover:Show()
    beginList(menu,choice and kind:GetWidth() or 92)
    local anchor=w.gear
    if choice then
        anchor=kind
        menu.option=kind.spec[1]
        for i,name in ipairs(kind.spec[3]) do
            item(menu,name,"choice",i,w.cfg[menu.option]==i)
        end
    elseif kind=="category" then
        anchor=w.type
        for i,group in ipairs(self.groups) do item(menu,group[1],"group",i) end
        item(menu,self.labels.threat,"mode","threat",w.cfg.mode=="threat",false,true)
    elseif kind=="time" then
        anchor=w.time
        for _,s in ipairs(self.history) do
            local name=s.enemy and s.enemy~="" and s.enemy or L("战斗 #","Combat #")..s.id
            item(menu,name.." "..self:Clock(s.elapsed),"scope",s,w.scope==s)
        end
        item(menu,L("当前战斗","Current Segment"),"scope","current",w.scope=="current",false,true)
        item(menu,L("总计","Overall"),"scope","overall",w.scope=="overall")
    elseif kind=="reset" then
        item(menu,L("确认清空所有战斗记录","Clear all combat data?"),"reset")
        item(menu,L("取消","Cancel"),"cancel")
    else
        item(menu,L("DFUI 设置","DFUI Settings"),"settings")
        item(menu,L("编辑此窗口","Edit Window"),"edit")
        item(menu,w.cfg.lock and L("解锁窗口","Unlock Window") or L("锁定窗口","Lock Window"),"lock",nil,nil,false,true)
        item(menu,L("鼠标穿透","Make Noninteractive"),"pass")
        item(menu,L("重置数据","Reset Data"),"sub","reset",nil,false,true)
        item(menu,L("删除窗口","Delete Window"),"delete",nil,nil,table.getn(self.windows)==1)
        item(menu,L("新建窗口","Create New Window"),"add",nil,nil,table.getn(self.windows)>=3,true)
    end
    finishList(menu)
    self:MenuFace(not choice and anchor or nil)
    local sw=DFUI:GetScreenSizeFor(UIParent)
    local side=(anchor:GetLeft() or 0)+menu:GetWidth()>sw and "RIGHT" or "LEFT"
    local below=(anchor:GetBottom() or 999)>menu:GetHeight()+3
    local top,bottom="TOP"..side,"BOTTOM"..side
    if below then menu:SetPoint(top,anchor,bottom,0,-2)
    else menu:SetPoint(bottom,anchor,top,0,2) end
    menu:Show()
end

local function editValue()
    if M.syncing or not M.editing then return end
    local spec=this.spec
    local c=M.editing.cfg
    local key=spec[1]
    if spec[4] then
        c[key]=math.floor(this:GetValue()+.5)
    else c[key]=not c[key] end
    M:Preview()
end
-- Keep the slider under the pointer while it changes the preview's left edge.
-- Reposition on release only. A manually moved editor stays where it was put.
function M:PlaceEditor()
    local w,p=self.editing,self.editor
    if not w or p.moved then return end
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local f=w.frame
    local pad,gap=16,14
    local left=f:GetLeft() or sw-w.cfg.width+w.cfg.x
    local right=f:GetRight() or left+w.cfg.width
    local top=f:GetTop() or sh+w.cfg.y
    local x=right+gap
    if x+p:GetWidth()+pad>sw and left>sw-right then x=left-gap-p:GetWidth() end
    local y=top+(p:GetHeight()-f:GetHeight())/2
    x=math.max(pad,math.min(x,sw-pad-p:GetWidth()))
    y=math.min(sh-pad,math.max(y,p:GetHeight()+pad))
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",math.floor(x),math.floor(y))
end
local function nudge(slider,delta)
    local spec=slider.spec
    slider:SetValue(math.min(spec[4],math.max(spec[3],slider:GetValue()+delta)))
    if spec[1]=="width" or spec[1]=="height" then M:PlaceEditor() end
end

-- This is a standalone game panel. Keep its typography independent of /dfui zoom.
local art=DFUI:GetInfoOrCons("tex").."character\\"
local function texture(parent,layer,file,width,height)
    local t=parent:CreateTexture(nil,layer)
    t:SetTexture(art..file..".tga")
    t:SetWidth(width) t:SetHeight(height)
    return t
end
local function label(parent,title,role)
    local fs=P.Apply(parent:CreateFontString(nil,"OVERLAY"),role)
    fs:SetText(title)
    return fs
end
local function stepButton(slider,delta)
    local b=CreateFrame("Button",nil,slider)
    b:SetWidth(20) b:SetHeight(22)
    if delta<0 then b:SetPoint("RIGHT",slider,"LEFT",0,0)
    else b:SetPoint("LEFT",slider,"RIGHT",0,0) end
    local glyph=delta<0 and "doll-back" or "doll-forward"
    for _,layer in ipairs({"ARTWORK","HIGHLIGHT"}) do
        local t=texture(b,layer,glyph,13,13)
        t:SetPoint("CENTER",b,"CENTER",0,0)
        if layer=="HIGHLIGHT" then t:SetBlendMode("ADD") t:SetAlpha(.55) end
    end
    b:SetScript("OnClick",function() nudge(slider,delta) end)
    return b
end
local function slider(parent,spec,y)
    local b=CreateFrame("Slider",nil,parent)
    b:SetPoint("LEFT",parent,"TOPLEFT",138,-y)
    b:SetWidth(122) b:SetHeight(22)
    b:SetOrientation("HORIZONTAL")
    b:SetMinMaxValues(spec[3],spec[4])
    b:SetValueStep(1)
    local track=texture(b,"BACKGROUND","doll-skills-barborder",126,20)
    track:SetPoint("CENTER",b,"CENTER",0,0)
    b.fill=texture(b,"BORDER","barfill-mid",1,7)
    b.fill:SetVertexColor(.82,.54,.17,.85)
    b.fill:SetPoint("LEFT",b,"LEFT",3,0)
    local thumb=texture(b,"ARTWORK","doll-up",19,19)
    b:SetThumbTexture(thumb)
    local tick=b:CreateTexture(nil,"OVERLAY")
    tick:SetTexture(1,.82,.25,1)
    tick:SetWidth(2) tick:SetHeight(7)
    tick:SetPoint("CENTER",thumb,"CENTER",0,0)
    b.valueText=label(parent,"","value")
    b.valueText:SetPoint("RIGHT",parent,"TOPRIGHT",-12,-y)
    b.valueText:SetJustifyH("RIGHT")
    b.less=stepButton(b,-1)
    b.more=stepButton(b,1)
    b:SetScript("OnValueChanged",editValue)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function() nudge(this,arg1) end)
    if spec[1]=="width" or spec[1]=="height" then
        b:SetScript("OnMouseUp",function() M:PlaceEditor() end)
    end
    return b
end
local function picker(parent,y)
    local b=CreateFrame("Button",nil,parent)
    b:SetWidth(206) b:SetHeight(23)
    b:SetPoint("LEFT",parent,"TOPLEFT",118,-y)
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize=10,insets={left=2,right=2,top=2,bottom=2}})
    b:SetBackdropColor(.045,.038,.03,.95)
    b:SetBackdropBorderColor(.58,.51,.4,1)
    b.text=label(b,"","value")
    b.text:SetJustifyH("LEFT")
    b.text:SetWidth(166)
    b.text:SetPoint("LEFT",b,"LEFT",10,0)
    b.arrow=b:CreateTexture(nil,"ARTWORK")
    M:Skin(b.arrow,"arrow")
    b.arrow:SetWidth(16) b.arrow:SetHeight(16)
    b.arrow:SetPoint("RIGHT",b,"RIGHT",-5,0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    b:SetScript("OnClick",function() M:Menu(M.editing,this) end)
    return b
end

local function editor()
    local width,height=360,494
    local panel=DFUI.CreatePaperDollFrame(nil,UIParent,width,height,2)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetToplevel(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",function() this.moved=true this:StartMoving() end)
    panel:SetScript("OnDragStop",function() this:StopMovingOrSizing() this:SetUserPlaced(false) end)
    panel.title=panel:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(panel,panel.title)
    panel.title:SetWidth(width-58)
    panel.close=DFUI.CreateRedButton(panel,"close",function() M:EndEdit(false) end)
    panel.close:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-3,-2)

    local body=DFUI.CreateRetailInset(panel,{anchors={12,-30,-12,44},shade={height=24}})
    body:Show()
    panel.body=body
    local groups={
        style=L("显示方式","Display"),
        width=L("窗口布局","Layout"),
        titleFont=L("文字与图标","Text and Icons"),
    }
    local y=19
    panel.fields={}
    for _,spec in ipairs(specs) do
        local key,choices=spec[1],spec[3]
        if groups[key] then
            local header=texture(body,"ARTWORK","doll-title",166,30)
            header:SetPoint("CENTER",body,"TOP",0,-y)
            local caption=label(body,groups[key],"groupTitle")
            caption:SetPoint("CENTER",header,"CENTER",0,1)
            y=y+28
        end
        if choices then
            local name=label(body,spec[2],"body")
            name:SetPoint("LEFT",body,"TOPLEFT",13,-y)
        end
        local b
        if spec[4] then
            b=slider(body,spec,y)
        elseif choices then
            b=picker(body,y)
        else
            b=CreatePanelCheckbox(body,spec[2],P.style.check.size)
            b:SetPoint("LEFT",body,"TOPLEFT",key=="icons" and 12 or 190,-y)
            DFUI.tools.CheckboxArea(b,0,key=="icons" and 147 or 111,0)
            b:SetScript("OnClick",editValue)
        end
        b.spec=spec
        panel.fields[key]=b
        if choices then y=y+25 end
    end
    local function action(title,x,fn)
        local b=DFUI.CreateActionButton(panel,80,title,fn,23)
        b:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",x,11)
        return b
    end
    panel.position=action(L("重置位置","Reset Pos."),11,function()
        local w=M.editing
        w.cfg.x,w.cfg.y=defaults.x,defaultY(w.id,w.cfg.height)
        M:Preview()
        M:PlaceEditor()
    end)
    panel.defaults=action(L("恢复默认","Defaults"),97,function()
        local w=M.editing
        local d=M:Config(w.id)
        for _,spec in ipairs(specs) do w.cfg[spec[1]]=d[spec[1]] end
        M:Preview()
        M:PlaceEditor()
    end)
    DFUI.SetButtonRole(panel.position,"danger")
    DFUI.SetButtonRole(panel.defaults,"danger")
    panel.cancel=action(L("撤销更改","Revert"),183,function() M:EndEdit(true) end)
    panel.apply=action(L("完成","Done"),269,function() M:EndEdit(false) end)
    return panel
end
function M:Preview()
    local w=self.editing
    local c=w.cfg
    self.syncing=true
    for key,b in pairs(self.editor.fields) do
        local spec=b.spec
        local value=c[key]
        if spec[4] then
            b:SetValue(value)
            local ratio=(value-spec[3])/(spec[4]-spec[3])
            b.fill:SetWidth(6.5+ratio*(b:GetWidth()-19))
            b.less:SetAlpha(value>spec[3] and 1 or .3)
            b.more:SetAlpha(value<spec[4] and 1 or .3)
            local percent=key=="alpha" or key=="background"
            b.valueText:SetText(value..(percent and "%" or ""))
        elseif spec[3] then
            b.text:SetText(DFUI.TruncateToWidth(spec[3][value],166,b.text))
        else b:SetChecked(value) end
    end
    self.syncing=nil
    self:Place(w)
    self:Draw(w)
end
function M:Edit(w)
    self:Dismiss()
    if self.editing then self:EndEdit(false) end
    self.editing=w
    self.before=self:Config(w.id,w.cfg)
    self.editor=self.editor or editor()
    self.editor.moved=nil
    local title=L("战斗统计","Combat Meter")
    if table.getn(self.windows)>1 then title=title.." · "..L("窗口","Window").." "..w.id end
    self.editor.title:SetText(title)
    self:Preview()
    self:PlaceEditor()
    self.editor:Show()
end
function M:EndEdit(cancel)
    local w=self.editing
    if not w then return end
    if cancel then for k,v in pairs(self.before) do w.cfg[k]=v end end
    self:Dismiss()
    self.editor:Hide()
    self.editing,self.before,self.resizing=nil,nil,nil
    self:Place(w)
    self:Draw(w)
end
