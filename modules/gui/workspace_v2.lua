-- Dragonflight 10.1 settings shell. All normal controls remain owned by Settings.
local G,T=DFUI.gui,DFUI.tools
local W,S,skin,sample=G.Workspace,G.Settings,G.SettingsSkin,G.Samples
local P,D=DFUI.Plates,DFUI.PlateSettings
local function at(f,p,x,y,w,h)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    if w then f:SetWidth(w) end
    if h then f:SetHeight(h) end
    return f
end
local function action(p,text,x,y,width,fn,primary)
    local b=at(T.CreateButton(p,text,width,22,true,DFUI.Typography.gold),p,x,y)
    skin.Button(b,primary)
    b:SetScript("OnClick",fn)
    return b
end
-- Align secondary actions with the footer. The extra height is texture padding.
local function toolbarAction(parent,text,x,width,fn)
    local b=action(parent,text,x,10,width,fn)
    b:SetHeight(32)
    return b
end
local function set(b,text,fn,danger)
    T.ButtonRole(b,danger and "danger" or "button")
    b.text:SetText(DFUI.L(text))
    W:Font(b.text,13,b:GetWidth()-12)
    b:SetScript("OnClick",fn)
    b:Show()
end
local tabs={"常用","血条与文字","施法条","光环与标记","显隐与交互","更多"}
local common={"plateLayout","width","healthHeight","showHostile","showFriendly","castbar"}
local function canPlate()
    return S:CanEditPlate(S.entries["full.nameplates.width"])
end
local function pending()
    local c=DFUI_PlatesCharacter
    return c and (c.pendingStyle or c.pendingScene)
end
function W:SizeSearch()
    at(S.edit,self.base.titleFrame,552,34,350,22)
    S.edit.center:SetWidth(S.edit:GetWidth()-11)
end
function W:SizeWindow(x,y)
    local b=self.base
    local main,title=b.mainFrame,b.titleFrame
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local preferred=self.zoom or (DFUI:GetTempDB("GUI-Dragonflight","smallerFrame") and .85 or 1)
    local scale=math.min(preferred,(sw-8)/920,(sh-12)/724)
    main:SetScale(scale) title:SetScale(scale)
    main:SetWidth(920) main:SetHeight(660)
    title:SetWidth(920) title:SetHeight(64)
    if not self.width then x,y=(sw/scale-920)/2,(sh/scale-724)/2 end
    x,y=x or main:GetLeft(),y or main:GetBottom()
    if x and y then
        main:ClearAllPoints()
        main:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",math.max(4,math.min(sw/scale-924,x)),math.max(4,math.min(sh/scale-728,y)))
    end
    self.width,self.room,self.left=920,665,233
    at(self.body,main,233,12,665,600)
    at(self.rail,main,18,12,199,602)
    self:SizeSearch()
end

-- Keep object IDs stable for saved history, direct jumps and editor return.
local function localized(key)
    return DFUI.Presets.L(key)
end
local nav={
    {"常用","概览","我的收藏","档案"},
    {"界面与功能","玩家","姓名板","动作条","背包","小地图","文字与缩放","通用界面","辅助功能"},
    {"其他","模块开关","SuperWoW","诊断"},
}
local labels={["概览"]="首页",["档案"]="档案与预设",["玩家"]="头像与团队",["姓名板"]="施法与姓名板",["背包"]="背包与拾取",
    ["模块开关"]="模块与扩展",["小地图"]="地图与聊天",["辅助功能"]="自动操作",["通用界面"]="界面"}
local fixedFolders={{"姓名板","施法条"},{"档案","迁移与恢复"},{"信息","关于"}}
local folders=fixedFolders
-- Former top-level pages open inside a broader one, in this order. Object
-- names, routes, saved positions and preview scenes keep their old page.
local merged={{"团队","玩家","团队框体"},{"微型菜单","动作条","微型菜单"},{"经验与声望","动作条","经验/声望"},
    {"聊天","小地图","聊天"},{"信息","诊断","信息"}}
local moved={["拾取与投骰"]="背包",["装备"]="背包",["鼠标提示"]="背包"}
local former={}
local caption={["施法条"]="独立施法条"}
local auxiliary={["团队"]="团队工具",["模块开关"]="批量管理",["诊断"]="错误列表"}
local function tabLabel(name)
    local text=localized(caption[name] or name)
    local head=former[name] and localized(former[name])
    if head and head~=text then return head.."  ·  "..text end
    return text
end
function W:TabLabel(name) return tabLabel(name) end
-- Reuse existing group labels and widget records. Only the V4.1 presentation
-- routes change. Unknown future IDs stay available on their original page.
function W:BuildCategories()
    local original=self.routes
    local rebuilt={}
    local function add(key,obj)
        local src=original[key]
        if not src then return end
        local group=obj.groups[table.getn(obj.groups)]
        if not group or group.name~=src.name then
            group={object=obj,name=src.name,ids={}}
            table.insert(obj.groups,group)
        end
        table.insert(group.ids,key)
        rebuilt[key]=group
    end
    local byRoot,order,late={},{},{}
    local function folder(names)
        byRoot[names[1]]=names
        table.insert(order,names[1])
    end
    for _,names in ipairs(fixedFolders) do
        local copy={}
        for i,name in ipairs(names) do copy[i]=name end
        folder(copy)
    end
    for _,page in ipairs(G.SettingsCategories) do
        local root=page[1]
        local names={}
        for i=2,table.getn(page) do
            local spec=page[i]
            local name=spec[1]
            caption[name]=spec[2]
            if moved[name] then table.insert(late,name) else table.insert(names,name) end
            local obj=self.objects[name] or {name=name}
            obj.section=self.objects[root].section
            obj.groups={}
            self.objects[name]=obj
            for key in string.gfind(spec[3],"%S+") do add(key,obj) end
        end
        if auxiliary[root] then table.insert(names,auxiliary[root]) end
        folder(names)
    end
    self.pageRoot={}
    for root,names in pairs(byRoot) do
        for _,name in ipairs(names) do self.pageRoot[name]=root end
    end
    for _,name in ipairs(late) do table.insert(byRoot[moved[name]],name) end
    for _,spec in ipairs(merged) do
        for _,name in ipairs(byRoot[spec[1]]) do
            table.insert(byRoot[spec[2]],name)
            former[name]=spec[3]
        end
        byRoot[spec[1]]=nil
    end
    folders={}
    for _,root in ipairs(order) do
        if byRoot[root] and table.getn(byRoot[root])>1 then table.insert(folders,byRoot[root]) end
    end
    for key,g in pairs(original) do
        if not rebuilt[key] and g.object.name~="姓名板" and g.object.name~="完整姓名板" and g.object.name~="施法条" then
            add(key,g.object)
        end
    end
    for key,g in pairs(rebuilt) do
        original[key]=g
        if S.entries[key] then S.entries[key].search=nil end
    end
end

-- The original records continue to own search, favorites, undo and storage.
-- Only the display groups change. Keep the old pages if Frames is disabled.
do
local relatedPage={
    ["队伍"]="小队光环",["宠物"]="宠物光环",["目标的目标"]="目标",["焦点"]="目标",
    ["玩家光环"]="玩家",["目标光环"]="目标",["宠物光环"]="小型框体共用",
    ["微型菜单"]="颜色与图标",["颜色与图标"]="动作条",["经验与声望"]="外观与字体",["连击点"]="战斗提示",
}
-- Keep a shortcut to deep inspector rows whose original tab is gone.
local barShortcuts={{"Bars.hotkeyShow","快捷键文字"},{"Bars.macroShow","宏文字"},{"Bars.pagingShow","翻页按钮"}}
local function addLink(pages,name,id)
    local list=pages[name] or {}
    pages[name]=list
    if not list[id] then
        list[id]=true
        table.insert(list,id)
    end
end
function W:PrepareHUD()
    local I,H=DFUI.Interaction,DFUI.hudParts
    local E=type(I)=="table" and I.editor
    if not self.v2 or not E or not E.collect or not I.OpenSetting or not H or not H.SettingsTargets
        or not G.EditPanels or not G.EditPanelText then return end
    if self.hudSource==E.collect and self.hudRevision==H.revision then return end
    self.hudSource,self.hudRevision=E.collect,H.revision
    local targets,names=H:SettingsTargets()
    for key,id in pairs(targets) do
        if not self.routes[key] or self.hudMissing and self.hudMissing[id] then targets[key]=nil end
    end
    self.hudTargets,self.hudNames=targets,names
    self.hudPages,self.hudParent,self.catalog={},{},nil
    self.folders={}
    for _,folder in ipairs(folders) do
        local visible,linksByPage={},{}
        for _,name in ipairs(folder) do
            local obj=self.objects[name]
            if obj and not obj.tab and name~="姓名板" then
                obj.sourceGroups=obj.sourceGroups or obj.groups
                local groups,links={},{}
                for _,g in ipairs(obj.sourceGroups) do
                    local shown={object=obj,name=g.name,ids={}}
                    for _,key in ipairs(g.ids) do
                        local id=targets[key]
                        if id then
                            table.insert(links,id)
                            self.routes[key]=g
                        else
                            self.routes[key]=shown
                            table.insert(shown.ids,key)
                        end
                    end
                    if shown.ids[1] then table.insert(groups,shown) end
                end
                if obj.picker then obj.picker:Hide() obj.picker=nil end
                obj.groups=groups
                if links[1] and not groups[1] and name~=folder[1] then
                    self.hudParent[name]=relatedPage[name] or folder[1]
                end
                linksByPage[name]=links
            end
            if not self.hudParent[name] then table.insert(visible,name) end
        end
        -- A preferred destination can itself be empty (pet auras, micro menu).
        -- Resolve after filtering so a missing component keeps its own tab.
        for _,name in ipairs(folder) do
            local destination=self.hudParent[name] or name
            if self.hudParent[destination] then
                destination=self.hudParent[destination]
                self.hudParent[name]=destination
            end
            for _,id in ipairs(linksByPage[name] or {}) do addLink(self.hudPages,destination,id) end
        end
        for _,name in ipairs(visible) do self.folders[name]=visible end
    end
    self.folders["完整姓名板"]=self.folders["姓名板"]
    if targets["full.nameplates.width"] then addLink(self.hudPages,"完整姓名板","PlateSample") end
    -- The first action tab now brings together all the bars and decorations.
    if self.hudPages["动作条"] then
        caption["动作条"]="动作条"
        for _,item in ipairs(barShortcuts) do
            if targets[item[1]] then
                addLink(self.hudPages,"动作条",item[1])
                names[item[1]]=localized(item[2])
            end
        end
    end
end
function W:HUDTarget(key)
    local id=self.hudTargets and self.hudTargets[key]
    if id=="PlateSample" and (not DFUI.Interaction or not DFUI.Interaction.editor:CanEditPlateSample()) then return end
    return id
end
function W:EditHUD(id,key)
    if self.modal:IsShown() then return end
    local editor=DFUI.Interaction
    if not editor or not editor.OpenSetting then
        self:Feedback(DFUI.L("编辑与绑定模块未加载，请重启游戏后重试。"),"error")
        return
    end
    if editor:OpenSetting(id,key)~=false then return end
    -- The frame may have disappeared after the settings page was built.
    -- Restore its native controls for the rest of this session.
    self.hudMissing=self.hudMissing or {}
    self.hudMissing[id]=true
    self.hudSource=nil
    self:PrepareHUD()
    if not key and G.EditPanels[id] then key=G.EditPanels[id].page end
    if key and S.entries[key] and not self:HUDTarget(key) then self:Locate(S.entries[key])
    else self:Refresh() end
end
function W:HUDLinks(name,y)
    local list=self.hudPages and self.hudPages[name]
    if not list or name=="完整姓名板" and not self:HUDTarget("full.nameplates.width") then return y end
    local panel=self.hudLinks
    if not panel then
        panel=CreateFrame("Frame",nil,self.content)
        panel.title=at(T.CreateText(panel,"groupTitle",localized("在 HUD 编辑")),panel,9,6)
        panel.title:SetJustifyH("LEFT")
        panel.buttons={}
        skin.Divider(panel,6,0)
        self.hudLinks=panel
    end
    local width=self.listWidth-16
    local columns=math.min(table.getn(list),math.max(1,math.floor(width/155)))
    local inline=table.getn(list)<=2 and width>=166+table.getn(list)*135
    local x=inline and math.max(164,width-columns*168) or 0
    local step=math.floor((width-x)/columns)
    panel.title:SetWidth(inline and x-12 or width)
    self:Font(panel.title,14,inline and x-12 or width)
    at(panel.title,panel,9,inline and 10 or 4)
    for i,b in ipairs(panel.buttons) do b:Hide() end
    for i,id in ipairs(list) do
        local b=panel.buttons[i]
        if not b then
            b=action(panel,"",0,0,140,function() W:EditHUD(b.target,b.key) end)
            b:SetScript("OnEnter",function()
                T.ShowPanelTip(b,"ANCHOR_LEFT",localized("在 HUD 编辑"),b.title)
            end)
            b:SetScript("OnLeave",T.LeavePanelTip)
            b:SetScript("OnHide",T.LeavePanelTip)
            panel.buttons[i]=b
        end
        b.key=self.hudTargets[id] and id or nil
        if name=="战斗提示" and self:HUDTarget("Cooldowns.showText")==id then b.key="Cooldowns.showText" end
        if name=="战斗与休息" and self:HUDTarget("Player.combatGlow")==id then b.key="Player.combatGlow" end
        if name=="外观与字体" and self:HUDTarget("Xprep.showXpBar")==id then b.key="Xprep.showXpBar" end
        b.target=self.hudTargets[id] or id
        b.title=self.hudNames[id]
        if name=="鼠标提示" and id=="DFUITooltipAnchor" then b.title=localized("大小与位置") end
        if name=="战斗提示" and b.key then b.title=localized("冷却数字") end
        at(b,panel,9+x+math.mod(i-1,columns)*step,(inline and 4 or 31)+math.floor((i-1)/columns)*35,step-6,32)
        b.text:SetText(b.title)
        self:Font(b.text,13,step-18)
        b:Show()
    end
    return self:Place(panel,y,(inline and 8 or 35)+math.ceil(table.getn(list)/columns)*35)+5
end
end

function W:Navigation()
    self.objects["我的收藏"]={name="我的收藏",section="概览",groups={}}
    local look=G.GlobalLook.name
    self.objects[look]={name=look,section=self.objects["通用界面"].section,groups={}}
    self.objects["团队工具"]={name="团队工具",section="单位与团队",tab=5,groups={}}
    table.insert(self.sections["单位与团队"],"团队工具")
    self:BuildCategories()
    -- A reload can see edited files but miss new files. Keep the legacy
    -- SuperWoW page and the rest of the settings window usable in that case.
    if G.Extensions and G.ExtensionOptions and G.ExtensionCommon then
        G.Extensions:Register()
        self.extensions=G.Extensions
        nav[3]={"其他","模块开关","SuperWoW","Nampower","UnitXP","诊断"}
    end
    self.objectButtons,self.folders={},{}
    for _,names in ipairs(folders) do
        for _,name in ipairs(names) do self.folders[name]=names end
    end
    self.folders["完整姓名板"]=self.folders["姓名板"]
    for name,obj in pairs(self.objects) do
        local group=self.folders[name]
        local root=group and group[1] or name
        local title=localized(labels[root] or root)
        obj.breadcrumb=group and title.." / "..tabLabel(name) or title
    end
    -- Enlarge only the settings rail. Keep the existing hit areas and fit long translations.
    local function fitLabel(b,role,width)
        local size=math.max(11,T.ScaledSize(DFUI.Typography.style[role].size))+3
        T.FitCaption(b.text,width,T.GUIFont(),math.min(b:GetHeight()-3,size),"")
    end
    local y=0
    local function add(name,heading)
        local h=heading and 30 or 20
        local b=at(T.CreateButton(self.rail,localized(labels[name] or name),heading and 199 or 187,h,true,DFUI.Typography.gold),self.rail,heading and 0 or 6,y)
        b.text:ClearAllPoints()
        b.text:SetPoint("LEFT",b,"LEFT",heading and 20 or 30,0)
        if heading then
            self.buttons[name]=b
            b:EnableMouse(false)
        else
            self.objectButtons[name]=b
            b:SetScript("OnClick",function() W.pageReturn=nil W:Open(name) end)
        end
        T.ButtonRole(b,heading and "rowMain" or "subTab")
        fitLabel(b,heading and "groupTitle" or "subTab",150)
        skin.Navigation(b,heading)
        y=y+h+2
    end
    for i,block in ipairs(nav) do
        add(block[1],i)
        for j=2,table.getn(block) do add(block[j]) end
        y=y+18
    end
    self.categories=at(CreateFrame("Frame",nil,self.body),self.body,160,10,208,32)
    skin.Divider(self.rail,10,558)
    self.directoryButton=action(self.rail,localized("设置目录"),6,564,187,function() W:Directory() end)
    self.directoryButton:SetHeight(30)
    fitLabel(self.directoryButton,"subTab",166)
end

function W:Categories(name)
    local bar=self.categories
    bar:Hide()
    if bar.menu then bar.menu:Hide() end
    self.commonTab:Hide()
    self.allTab:Hide()
    local names=self.folders[name]
    if self.review then return 0 end
    local plate=name=="完整姓名板" or name=="姓名板"
    if names then
        -- Stable IDs keep duplicate translations and the two plate modes unambiguous.
        local page=plate and "姓名板" or name
        if not names.menu then
            local items={}
            for i,key in ipairs(names) do items[i]=key end
            local menu=T.CreateIndiDropDown(bar,nil,items,208,30,function(v) W:Open(v) end)
            menu.choiceLabel=tabLabel
            self:Skin(menu)
            skin.MenuArrow(menu)
            names.menu=menu
        end
        at(bar,self.body,plate and 0 or 160,plate and 52 or 10)
        bar.menu=at(names.menu,bar,0,0)
        bar.menu.selectedValue=page
        skin.ChoiceLabel(bar.menu,tabLabel(page))
        bar.menu:Show()
        bar:Show()
    end
    local obj=self.current
    if not plate and obj.groups[1] and not obj.extension and name~="模块开关" and name~="SuperWoW" then
        self.commonTab:Show()
        self.allTab:Show()
        self:ViewTabs()
    end
    if plate or self.groupPicker and self.groupPicker:IsShown() then return 34 end
    return 0
end

local related={
    ["玩家"]={"玩家光环","战斗与休息"},["目标"]={"目标光环","目标的目标"},
    ["队伍"]={"小队光环","团队"},["宠物"]={"宠物光环"},["团队"]={"状态","光环"},
    ["动作条"]={"下方动作条","侧边动作条"},["背包"]={"拾取与投骰","装备"},
    ["小地图"]={"世界地图","聊天"},["聊天"]={"时间戳","网址与链接"},
    ["辅助功能"]={"危险警报","辅助拾取"},["通用界面"]={"配置窗口","面板皮肤"},
}
function W:PageLinks(name,y)
    local names=related[name]
    self.pageLinks=nil
    if not names then return y end
    local first,second=names[1],names[2]
    if self.hudParent then
        first,second=self.hudParent[first] or first,self.hudParent[second] or second
        if second==name or second==first then second=nil end
        if first==name then first,second=second,nil end
        if not first then return y end
    end
    y=self:Line(y,DFUI.L("相关设置"),tabLabel(first),function() W:FollowPage(first) end,
        second and tabLabel(second),second and function() W:FollowPage(second) end)
    self.pageLinks=self.visible[table.getn(self.visible)]
    return y
end

-- A tab containing only collapsed groups still has a usable landing view.
local commonRows=W.CommonRows
function W:CommonRows(obj,page,y,rest,out,section)
    if self.v2 and section then return y,0 end
    local bottom,shown=commonRows(self,obj,page,y,rest,out,section)
    -- Pages such as the main bar have folds but no standalone common row.
    -- A fold is still a usable entry, so don't fall back to the full page.
    if self.v2 and rest and shown==0 then
        for _,fold in pairs(rest) do if fold.n>0 then shown=shown+1 end end
    end
    return bottom,shown
end

-- A view is only a preference. Never run a preset, reset a page, sync
-- widgets into the database or discard an in-progress plan here.
function W:ViewTabs()
    if not self.commonTab then return end
    local simple=DFUI_CUR_PROFILE.__simple and not self.expandedPage
    skin.Tab(self.commonTab,simple)
    skin.Tab(self.allTab,not simple)
end
function W:SetView(simple)
    if self.searching or self.sheet or self.review or self.modal:IsShown() or self.typing then return end
    if not self.expandedPage and (not not DFUI_CUR_PROFILE.__simple)==simple then return end
    DFUI_CUR_PROFILE.__simple=simple
    self.expandedPage,self.keepScroll=nil,nil
    self:ViewTabs()
    self:Open(self.current.name)
    self.base:SyncScrollRange(0)
end

-- Derive the directory from the same translated folders and stable routes
-- as the sidebar. Full and basic plates share a tab but have separate keys.
function W:DirectoryIndex()
    if self.catalog then return self.catalog end
    local catalog={total=0,pages=0}
    local counts={}
    for id,g in pairs(self.routes) do
        if S.entries[id] then
            local key=g.object.name
            key=self.hudParent and self.hudParent[key] or key
            counts[key]=(counts[key] or 0)+1
            catalog.total=catalog.total+1
        end
    end
    for _,block in ipairs(nav) do
        for i=2,table.getn(block) do
            local root=block[i]
            local folder={key=root,title=localized(labels[root] or root),count=0}
            local function page(key)
                local n=counts[key] or 0
                local full=key=="姓名板" and counts["完整姓名板"] or nil
                n=n+(full or 0)
                table.insert(folder,{key=key,title=tabLabel(key),count=n,full=full})
                catalog.pages=catalog.pages+1
                folder.count=folder.count+n
            end
            for _,key in ipairs(self.folders[root] or {root}) do
                page(key)
            end
            table.insert(catalog,folder)
        end
    end
    self.catalog=catalog
    return catalog
end
function W:AllSettings()
    S.changed,S.recent,S.pendingOnly=nil,nil,nil
    local from=self.directory and self.base.scrollFrame:GetVerticalScroll()
    self:Search("",nil,nil,from)
end
function W:OpenListCommand(command)
    local previous={query=S.edit:GetText(),pos=self.base.scrollFrame:GetVerticalScroll(),index=self.resultIndex,
        limit=self.limit,locked=self.showLocked}
    if command=="directory" then self:Directory()
    else
        S.recent,S.changed,S.pendingOnly=command=="history",command=="changed",nil
        self:Search("")
    end
    if self.directory or S.recent or S.changed then
        self.listCommand=previous
        self.resultBack.text:SetText(localized("返回结果"))
        self:Font(self.resultBack.text,13,82)
    end
end
function W:ReturnFromResults()
    if not self.directoryOffset and self.listCommand then
        local previous=self.listCommand
        self.listCommand=nil
        S.changed,S.recent,S.pendingOnly=nil,nil,nil
        self.limit,self.resultIndex,self.showLocked=previous.limit,previous.index,previous.locked
        S.results={}
        self.resultReturn={offset=previous.pos}
        return self:Search(previous.query,true)
    end
    if not self.directoryOffset then return self:ExitSearch() end
    local pos=self.directoryOffset
    self:Directory()
    self.base:SyncScrollRange(pos)
end
-- A linked page is a new step. Changing the subpage selector stays in that step.
function W:RememberPage()
    local stack=self.pageReturn
    -- Related pages can link back to each other. Keep the latest visit to each.
    local node=stack
    while node do
        if node.name==self.current.name then stack=node.previous break end
        node=node.previous
    end
    self.pageReturn={name=self.current.name,previous=stack,expanded=self.expandedPage,
        scroll=self.base.scrollFrame:GetVerticalScroll()}
end
function W:FollowPage(key)
    self:RememberPage()
    self.locating=true
    self:Open(key)
    self.locating=nil
end
function W:BackPage()
    local page=self.pageReturn
    if self.origin and not page then return self:Search(nil,true) end
    if not page then return end
    self.pageReturn,self.expandedPage=page.previous,page.expanded
    self.locating=true
    self:Open(page.name)
    self.locating=nil
    self.base:SyncScrollRange(page.scroll)
end
function W:OpenFromResults(key)
    self.locating=true
    self:Open(key)
    self.locating=nil
end
function W:Directory()
    if self.modal:IsShown() then return end
    if self.draft then return self:Feedback(DFUI.L("请先应用或放弃当前草稿")) end
    if self.review or self.sheet then return self:Feedback(localized("请先完成或退出当前操作。")) end
    S.changed,S.recent,S.pendingOnly=nil,nil,nil
    self:Search("",nil,true)
end
function W:DirectoryRows(pos,reveal)
    S.edit:ClearFocus()
    self.placeholder:Show()
    local index=self:DirectoryIndex()
    self.objectTitle:SetText(localized("设置目录").."  ·  "..index.total)
    self:Font(self.objectTitle,DFUI.Typography.style.headline.size,390)
    self:ScrollArea(56,48)
    S.results,self.resultRows,self.resultIndex={},{},nil
    sample:Close()
    local y=self:SectionLine(0,localized("全部设置").."  ·  "..index.total,localized("逐项查看"),function() W:AllSettings() end)
    for _,folder in ipairs(index) do
        local group=folder
        local open=self.directoryGroup==group.key
        local title=group.title
        if group.count>0 then title=title.."  ·  "..group.count end
        if table.getn(group)==1 then
            y=self:Line(y,title,"打开",function() W:OpenFromResults(group.key) end)
        else
            y=self:Line(y,title,open and "收起" or "展开",function()
                W.directoryGroup=nil
                if not open then W.directoryGroup=group.key end
                W:Results(true,nil,not open)
            end)
            if open then
                if reveal then pos=math.max(0,self.visible[table.getn(self.visible)].yTop-4) end
                for _,item in ipairs(group) do
                    local child=item
                    local text="    "..child.title
                    if child.full then
                        local mode=DFUI_Libs.libnameplate:Mode()
                        local label=mode=="external" and "外部插件控制 · 只读" or mode=="full" and "完整模式" or mode=="off" and "姓名板 · 已关闭" or "基础模式"
                        text=text.."  ·  "..DFUI.L(label).."  ·  "..(child.count-child.full).." + "..child.full
                    elseif child.count>0 then text=text.."  ·  "..child.count end
                    y=self:Line(y,text,"打开",function() W:OpenFromResults(child.key) end)
                end
            end
        end
    end
    self:EndList(y,pos)
    self:Footer()
end

function W:LayoutBanner(y,layout,selected)
    if not self.layoutBanner then
        local f=CreateFrame("Frame",nil,self.content)
        self.layoutBanner=f
        skin.Inset(f,.08)
        f.name=self:PageText(f,"",24,20,18,338,DFUI.Typography.gold)
        f.profile=self:PageText(f,"",24,50,12,338,DFUI.Typography.white)
        f.wizard=self.wizard
    end
    local f=self.layoutBanner
    skin.LayoutArt(f,selected,376,82)
    local profile=DFUI_CUR_PROFILE[UnitName("player")] or "Default"
    f.profile:SetText(localized("当前档案").."    "..profile)
    f.name:SetText(layout)
    self:Font(f.profile,12,338)
    self:Font(f.name,18,338)
    local bottom=self:Place(f,y,86)
    at(f,self.content,17,y,self.listWidth-24)
    return bottom+8
end

function W:HomeToolbar(home)
    self.homeToolbar=home
    if home then self.wizard:Show() else self.wizard:Hide() end
    self.commonTab:Hide()
    self.allTab:Hide()
end

function W:InitV2(home)
    local b=self.base
    local title=b.titleFrame
    b.dragonText:SetText(localized("DFUI 选项"))
    -- Only tint the two background textures. Controls keep full opacity.
    for _,fill in ipairs({b.titleFill,b.leftTex}) do
        fill:SetVertexColor(32/255,29/255,30/255,.86)
    end
    home.minBtn:Hide()
    local main=b.mainFrame
    self.grip=skin.WindowGestures(main,title,function(value)
        local prev=main:GetScale()
        local x,y=main:GetLeft(),main:GetBottom()
        W.zoom=math.max(.7,math.min(1.5,value))
        W:SizeWindow()
        local ratio=prev/main:GetScale()
        if x and y then W:SizeWindow(x*ratio,(y+724)*ratio-724) end
    end,function()
        W.zoom,W.width=nil,nil
        W:SizeWindow()
    end)
    at(self.settingsTab,title,32,27,72,37)
    at(S.recentButton,title,110,27,88,37)
    at(S.changedButton,title,204,27,134,37)
    at(self.back,title,451,34,94,22)

    -- Keep dashboard shortcuts on the page title row, above the scroll area.
    local body=self.body
    local function view(key,x,simple)
        local b=at(T.CreateButton(body,localized(key),68,28,true),body,x,10)
        b:SetScript("OnClick",function() W:SetView(simple) end)
        b:SetScript("OnEnter",function()
            T.ShowPanelTip(b,"ANCHOR_LEFT",localized(key),localized("只改变设置的显示范围，不会更改功能。"))
        end)
        b:SetScript("OnLeave",T.LeavePanelTip)
        b:SetScript("OnHide",T.LeavePanelTip)
        return b
    end
    self.commonTab=view("常用",379,true)
    self.allTab=view("全部",451,false)
    self.wizard=action(body,localized("安装向导"),549,15,96,function() DFUI.Presets:Open("welcome") end,true)
    self:Font(self.wizard.text,13,84)
    self:DirectoryIndex()

    -- 10.1 UIPanelCloseButtonNoScripts uses a 24-unit square.
    self.titleClose=home.closeBtn
    self.titleClose:SetWidth(24) self.titleClose:SetHeight(24)
    self.titleClose:ClearAllPoints()
    self.titleClose:SetPoint("TOPRIGHT",title,"TOPRIGHT",1,0)
    self.placeholder:SetText(localized("搜索设置或操作"))
    S.edit.glass:SetVertexColor(.6,.6,.6)
    self.footer:SetHeight(44)
    at(self.closeBtn,self.footer,808,6,96,22)
    self.bar={}
    -- The dropdown artwork has 12 pixels of transparent padding on each
    -- vertical edge. Center its 20-unit face on the 22-unit Close button.
    for i=1,4 do
        self.bar[i]=action(self.footer,"",808-98*i,1,96)
        self.bar[i]:SetHeight(32)
    end
    self.plateTab,self.plateScroll=1,{}
    self.tabStrip=CreateFrame("Frame",nil,self.body)
    skin.Divider(self.tabStrip,0,36)
    self.tabs={}
    local x=0
    for i,name in ipairs(tabs) do
        local idx=i
        local w=({84,120,92,120,120,84})[i]
        local btn=at(T.CreateButton(self.tabStrip,name,w,28,true),self.tabStrip,x,0)
        btn:SetScript("OnClick",function()
            W:Remember()
            W.plateTab=idx
            W.restoring=true
            W:Refresh()
        end)
        self.tabs[i]=btn
        x=x+w+5
    end
    self.historyButton=toolbarAction(self.body,"恢复记录",549,96,function() W:Review("history") end)
    self.modeButton=at(T.CreateIndiDropDown(self.body,nil,{"full","basic"},122,32,function(v)
        if v==DFUI.tempDB.Nameplates.renderMode then return end
        W.modeButton.selectedValue=DFUI.tempDB.Nameplates.renderMode
        W.modeButton.text:SetText(W.modeButton.choiceLabel(W.modeButton.selectedValue))
        if W.review or W.draft or pending() then W:Feedback(DFUI.L("请先处理预览或待生效的改动")) W:Refresh() return end
        W:Ask(S.entries["Nameplates.renderMode"],"切换姓名板模式？重载界面后生效。原有样式会保留。",function()
            if DFUI_Libs.libnameplate:Mode()=="external" then return end
            S:Write("Nameplates","renderMode",v)
            S:Sync(S.entries["Nameplates.renderMode"])
            W:Open("姓名板")
        end)
    end),self.body,152,10)
    self.modeButton.choiceLabel=function(v) return DFUI.L(v=="full" and "完整模式" or "基础模式") end
    self:Skin(self.modeButton)
    if not self.modeButton.dfMenuArrow then skin.MenuArrow(self.modeButton) end
    self.styles=toolbarAction(self.body,"预设与样式",446,96,function() W:Review("styles") end)
    self.reviewBack=toolbarAction(self.body,"返回",0,64,function() W:Review() end)
    self.reviewBack:Hide()
    local strip=at(CreateFrame("Frame",nil,self.body),self.body,0,54,645,34)
    strip:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    strip:SetBackdropColor(.09,.07,.06,.9)
    strip:SetBackdropBorderColor(.24,.22,.2,1)
    strip.text=at(T.CreateText(strip,"note"),strip,10,9)
    strip.text:SetTextColor(unpack(DFUI.Typography.orange))
    self.pendingStrip=strip
    strip:Hide()
    self.lines={}
    self.resultBack=action(title,"返回设置",451,34,94,function() W:ReturnFromResults() end)
    self.unfilter=toolbarAction(body,"清除筛选",541,108,function() W:ClearFilters() end)
    self.unfilter:Hide()
    self.resultBack:Hide()
end
local reviewTitles={styles="预设与样式",history="恢复记录",pending="待重载",draft="检查改动"}
-- Keep the scene choices outside the scrolling comparison. Changing the
-- selection never commits a plan or scrolls the other choices out of view.
local function rolePreview(key)
    local edits
    if W.draft then
        if not P:SceneCurrent(W.draft) then return end
        edits={}
        for _,row in ipairs(W.draft.rows) do edits[row.field.path]=row.value end
    end
    return P:ScenePreview(key,nil,nil,nil,edits)
end
function W:Library(top)
    if not self.library then
        local rail=CreateFrame("Frame",nil,self.body)
        self.library,self.choices=rail,{}
        local function add(key,label,y,heading,fn)
            local b=at(T.CreateButton(rail,label,172,heading and 30 or 25,true),rail,0,y)
            skin.Navigation(b,heading)
            b.text:ClearAllPoints()
            b.text:SetPoint("LEFT",b,"LEFT",heading and 14 or 24,0)
            T.ButtonRole(b,fn and "subTab" or "groupTitle")
            if fn then b:SetScript("OnClick",fn) self.choices[key]=b end
            self:Font(b.text,heading and 14 or 13,142)
        end
        add(nil,"职责预设",0,1)
        for i,id in ipairs(D.sceneOrder) do
            local key=id
            add(key,D:SceneText(key),30+(i-1)*25,nil,function()
                W:Compare(rolePreview(key),D:SceneText(key))
            end)
        end
        add(nil,"我的样式",162,2)
        add("saved","账号样式",192,nil,function() W.candidate=nil W:Refresh() end)
        self.saveCurrent=action(rail,"另存当前样式",9,217,154,function() W:Review("save") end)
        self.saveCurrent:SetHeight(32)
    end
    self:Font(self.saveCurrent.text,13,140)
    at(self.library,self.body,0,top-12,172,249):Show()
    local plan=self.candidate
    local selected=plan and plan.groups and plan.scene or "saved"
    for key,b in pairs(self.choices) do
        if key~="saved" then b.text:SetText(D:SceneText(key)) self:Font(b.text,13,142) end
        if key==selected then b.marker:Show() else b.marker:Hide() end
        T.ButtonRole(b,"subTab",key==selected)
    end
    self.listWidth=457
end
-- Keep the player's original style and defaults reachable on every history page.
local function restoreChoice(entry)
    local c=DFUI_PlatesCharacter
    if entry=="default" then return P:DefaultStyle() end
    if entry=="legacy" then return P:StylePlan(c.previous,"旧版上一次",c.previousScene,c.previousOverrides) end
    return P:RestoreStyle(entry)
end
function W:HistoryRail(top)
    local c=DFUI_PlatesCharacter
    local rail=self.historyRail
    if not rail then
        rail=CreateFrame("Frame",nil,self.body)
        self.historyRail=rail
        rail.rows={}
        local heading=at(T.CreateButton(rail,"角色还原点",172,30,true),rail,0,0)
        skin.Navigation(heading,1)
        heading.text:ClearAllPoints()
        heading.text:SetPoint("LEFT",heading,"LEFT",14,0)
        T.ButtonRole(heading,"groupTitle")
        self:Font(heading.text,DFUI.Typography.style.groupTitle.size,150)
        for i=1,7 do
            local b=at(T.CreateButton(rail,"",172,25,true),rail,0,30+(i-1)*25)
            rail.rows[i]=b
            skin.Navigation(b)
            b.text:ClearAllPoints()
            b.text:SetPoint("LEFT",b,"LEFT",20,0)
            b:SetScript("OnClick",function()
                local plan=restoreChoice(b.entry)
                if not plan or not P:SceneCurrent(plan) then
                    W.candidate=nil
                    W:Refresh()
                    W:Feedback("此记录不可用，请核对角色和档案","error")
                    return
                end
                plan.historyKey=b.entry
                W:Compare(plan,b.title)
            end)
        end
        local function page(delta)
            rail.page=math.max(1,math.min(rail.pages,rail.page+delta))
            W:HistoryRail(rail.top)
        end
        rail.prev=action(rail,"<",0,211,36,function() page(-1) end)
        rail.next=action(rail,">",136,211,36,function() page(1) end)
        rail.count=at(T.CreateText(rail,"body"),rail,40,215,92)
        rail:EnableMouseWheel(true)
        rail:SetScript("OnMouseWheel",function() page(arg1>0 and -1 or 1) end)
    end
    local list=type(c.styleHistory)=="table" and c.styleHistory or {}
    rail.top,rail.pages=top,math.max(1,math.ceil(table.getn(list)/5))
    rail.page=math.min(rail.page or 1,rail.pages)
    local selected=self.candidate and self.candidate.historyKey
    local function choice(i,entry,title,caption)
        local b=rail.rows[i]
        b.entry,b.title=entry,title
        b.text:SetText(localized(caption or title))
        W:Font(b.text,13,144)
        if entry then b:Enable() b:SetAlpha(1) else b:Disable() b:SetAlpha(.55) end
        local on=entry and entry==selected
        T.ButtonRole(b,"subTab",on)
        if on then b.marker:Show() else b.marker:Hide() end
        b:Show()
    end
    choice(1,c.initialStyle,"首次调整前")
    choice(2,"default","恢复默认")
    for i=1,5 do
        local n=(rail.page-1)*5+i
        local e=list[n]
        if type(e)=="table" and type(e.config)=="table" then
            local stamp=type(e.stamp)=="number" and date and date("%m-%d %H:%M",e.stamp) or ""
            choice(i+2,e,DFUI.L("调整前").." · "..DFUI.L(e.label or "调整").."  "..stamp.."  "..(e.profile or ""),
                string.format(DFUI.L("第 %d 条"),n).."  "..stamp)
        elseif n==1 and not c.styleHistory and type(c.previous)=="table" then
            choice(3,"legacy","旧版上一次")
        else rail.rows[i+2]:Hide() end
    end
    if rail.pages>1 then
        rail.prev:Show() rail.next:Show() rail.count:Show()
        rail.count:SetText(rail.page.." / "..rail.pages)
        if rail.page==1 then rail.prev:Disable() else rail.prev:Enable() end
        if rail.page==rail.pages then rail.next:Disable() else rail.next:Enable() end
    else rail.prev:Hide() rail.next:Hide() rail.count:Hide() end
    at(rail,self.body,0,top-12,172,244):Show()
    self.listWidth=457
end
function W:Toolbar(top)
    local name=self.current.name
    local full=name=="完整姓名板"
    self.resultBack:Hide()
    self.unfilter:Hide()
    self.tabStrip:Hide() self.historyButton:Hide() self.modeButton:Hide()
    self.styles:Hide()
    self.reviewBack:Hide()
    self.pendingStrip:Hide()
    local queued=full and not self.review and pending()
    local inset=queued and 38 or 0
    if queued then
        local title=type(queued)=="table" and queued.label or type(queued)=="string" and D:SceneText(queued) or "姓名板"
        local fs=self.pendingStrip.text
        fs:SetText(DFUI.TruncateToWidth(title or DFUI.L("姓名板"),278,fs).."  ·  "..DFUI.L("重载后生效"))
        self:Font(fs,DFUI.Typography.style.note.size,390)
        at(self.pendingStrip,self.body,0,54+self.categoryHeight)
        self.pendingStrip:Show()
        top=top+inset
    end
    for _,b in ipairs({self.styles,self.historyButton,self.modeButton}) do
        if queued then b:Disable() b:SetAlpha(.55) else b:Enable() b:SetAlpha(1) end
    end
    if self.library then self.library:Hide() end
    if self.historyRail then self.historyRail:Hide() end
    if self.singleButton then self.singleButton:Hide() end
    if self.originalSize then self.originalSize:Hide() end
    local folder=self.folders[name]
    local root=folder and folder[1] or name
    self.objectTitle:SetText(localized(labels[root] or root))
    at(self.objectTitle,self.body,7,15)
    local short=folder or self.groupPicker and self.groupPicker:IsShown()
    self:Font(self.objectTitle,DFUI.Typography.style.headline.size,name=="概览" and 86 or short and 142 or 402)
    if self.grid then self.grid:Hide() end
    if full or name=="姓名板" then
        self.objectTitle:SetText(DFUI.L("施法与姓名板"))
        self:Font(self.objectTitle,DFUI.Typography.style.headline.size,142)
        local mode=DFUI.tempDB.Nameplates.renderMode
        self.modeButton.selectedValue=mode
        skin.ChoiceLabel(self.modeButton,self.modeButton.choiceLabel(mode))
        if DFUI_Libs.libnameplate:Mode()~="external" then self.modeButton:Show() end
        at(sample.toggle,self.body,full and 343 or 549,10,96,32)
        if full then
            self:Font(self.styles.text,13,84)
            self.styles:Show() self.historyButton:Show()
            if self.review then
                self.modeButton:Hide()
                self.styles:Hide()
                if self.review~="styles" then self.historyButton:Hide() end
                self.reviewBack:Show()
                at(self.objectTitle,self.body,72,14)
                self.objectTitle:SetText(localized(reviewTitles[self.review]))
                self:Font(self.objectTitle,DFUI.Typography.style.headline.size,238)
                if self.review=="styles" then self:Library(top+20) end
                if self.review=="history" then
                    self:HistoryRail(top+20)
                    self.styles:Show()
                end
            else
                at(self.tabStrip,self.body,0,top+4,645,28):Show()
                for i,tab in ipairs(self.tabs) do
                    skin.Tab(tab,i==self.plateTab)
                    T.FitCaption(tab.text,tab:GetWidth()-12,T.GUIFont(),math.min(16,math.max(11,T.ScaledSize(13))),"")
                end
                top=top+38
            end
        end
        if sample.shown then
            local dock=self.plateSide
            local width=dock and 240 or 645
            at(sample.panel,self.body,dock and self.room-width or 0,60+inset+self.categoryHeight+(dock and 38 or 0),width)
            if not self.grid then
                self.grid=CreateFrame("Frame",nil,sample.panel)
                self.grid:SetFrameLevel(sample.panel:GetFrameLevel())
                self.grid:SetAllPoints(sample.panel)
            end
            self.grid:Show()
            sample:PreviewGrid(self.grid,sample.panel,width,sample.panel:GetHeight(),dock and 81 or 38,dock and 74 or 30)
            sample.limit=width-30
            at(sample.resize,sample.panel,width-78,9,68,24)
            if not self.originalSize then
                self.originalSize=action(sample.panel,"原尺寸",492,10,68,function()
                    W.actualSize=sample.large or not W.actualSize
                    sample.large=false
                    W:Refresh()
                end,true)
                self.singleButton=action(sample.panel,"单独预览",400,10,86,function()
                    W.single=not W.single
                    W:Refresh()
                end)
                -- The toolbar reset runs before this button exists on first open.
                self.singleButton:Hide()
            end
            at(self.originalSize,sample.panel,dock and 72 or 492,dock and 272 or 10,dock and 96 or 68)
            self.originalSize.text:SetText(self.actualSize and not sample.large and DFUI.L("适配") or DFUI.L("原尺寸"))
            if self.candidate then
                self.singleButton.text:SetText(self.single and DFUI.L("对比当前") or DFUI.L("单独预览"))
                self.singleButton:Show()
                at(sample.previous,sample.panel,172,9)
                at(sample.pickers.Plate,sample.panel,203,9)
                at(sample.object,sample.panel,351,9)
            end
            self.originalSize:Show()
        end
        top=top+8
    else
        if self.originalSize then self.originalSize:Hide() end
        at(sample.toggle,self.body,537,10,118,32)
    end
    self:Footer()
    return top+12,48
end

local function favoriteStar(row,r,shift)
    row.favoriteEntry=r
    if not row.star then
        local b=at(T.CreateButton(row,"☆",26,24,true),row,4,1)
        row.star=b
        T.UntrackFont(b.text)
        b.text:SetFont(T.GUIFont(),DFUI.Typography.style.groupTitle.size,"")
        DFUI.Typography.Shadow(b.text)
        b:SetScript("OnClick",function()
            local r=row.favoriteEntry
            local added=S:Favorite(r.id,true)
            GameTooltip:Hide()
            if (W.current.name=="我的收藏" or W.current.name=="概览") and not W.searching then W:Refresh()
            else W:Star(row,r) end
            W:Feedback((added and DFUI.L("已收藏") or localized("已取消收藏")).."  "..S:Title(r))
        end)
        b:SetScript("OnEnter",function()
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetText(localized(S:Favorite(row.favoriteEntry.id) and DFUI.L("取消收藏") or DFUI.L("加入我的收藏")))
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    row.star:Show()
    row.star:ClearAllPoints()
    row.star:SetPoint("LEFT",row,"LEFT",4,shift)
    W:Star(row,r)
end
function W:CanLocate()
    return self.searching or self.homeToolbar or self.current.name=="我的收藏"
end
function W:LocateButton(row,r,visible,left,width,top,height,h)
    if not visible then
        if row.locate then row.locate:Hide() row.arrow:Hide() end
        return
    end
    if not row.locate then
        local b=T.CreateButton(row,"",100,25,true)
        skin.ListEntry(b)
        local arrow=T.CreateButton(row,"",23,24,true)
        local icon=arrow:CreateTexture(nil,"ARTWORK")
        icon:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
        at(icon,arrow,2,2,19,19)
        row.locate,row.arrow=b,arrow
        for _,target in ipairs({b,arrow}) do
            target:SetScript("OnClick",function() S:Jump(r) end)
            target:SetScript("OnEnter",function() S:SettingTip(row,r,W.searching) end)
            target:SetScript("OnLeave",T.LeavePanelTip)
            target:SetScript("OnHide",T.LeavePanelTip)
        end
    end
    at(row.locate,row,left,math.max(0,top-3),width,math.min(h,height+6)):Show()
    if not row.action:IsShown() and not row.stacked and not row.openMeter then
        at(row.arrow,row,self.listWidth-42,(h-24)/2):Show()
    else row.arrow:Hide() end
end

function W:Decorate(row,r,x,shift)
    if r.field then self:MarkDraft(row,r) end
    favoriteStar(row,r,shift)
    if not r.field or r.kind~="text" then return end
    local spec=r.field.def.spec
    local low,high,step=spec[1],spec[2],spec[3] or 1
    if not row.slide then
        local f=CreateFrame("Slider",nil,row)
        f:SetOrientation("HORIZONTAL") f:SetWidth(214) f:SetHeight(26)
        f:SetMinMaxValues(low,high) f:SetValueStep(step)
        skin.Slider(f)
        function f:StepValue(delta)
            self:SetValue(math.max(low,math.min(high,self:GetValue()+delta*step)))
        end
        row.slide=f
        row.dec,row.inc=skin.Steppers(row,f)
        f:SetScript("OnValueChanged",function()
            if row.syncing then return end
            local value=low+math.floor((f:GetValue()-low)/step+.5)*step
            if not P:Edit(r.field,tostring(value)) then W:Refresh() end
        end)
    end
    row.range:Hide()
    row.slide:ClearAllPoints() row.slide:SetPoint("LEFT",row,"LEFT",x+18,shift)
    row.input:ClearAllPoints() row.input:SetPoint("LEFT",row.slide,"RIGHT",24,0)
    row.input:SetWidth(64)
    self:SyncSlider(row,r)
end
function W:MarkDraft(row,r)
    local changed
    if self.draft then
        for _,v in ipairs(self.draft.rows) do if v.field==r.field then changed=true break end end
    end
    row.label:SetText((changed and "|cff99d9ff* |r" or "")..row.fullLabel)
end
function W:Star(row,r)
    local on=S:Favorite(r.id)
    row.star.text:SetText(on and "★" or "☆")
    row.star.text:SetTextColor(unpack(on and DFUI.Typography.gold or DFUI.Typography.hint))
end
function W:SyncSlider(row,r)
    if not row.slide then return end
    row.syncing=true
    row.slide:SetValue(tonumber((S:Values(r))))
    row.syncing=nil
end
function W:GroupFor(r)
    local key=r.field and r.field.def.key
    if key=="showFriendly" or key=="showHostile" then return 5 end
    return ({6,2,5,2,3,4,5,2,2,4,2,2,4,6})[r.editorGroup] or 6
end
function W:EndList(y,pos)
    local b=self.base
    self.content:SetHeight(y+10)
    -- The 1.12 client can report the previous child's range until the next
    -- layout pass. Both dimensions here are known in the same UI units.
    self.listRange=math.max(0,y+10-self.viewportHeight)
    b.scrollFrame:UpdateScrollChildRect()
    b:SyncScrollRange(pos or 0)
end
-- Keep title hit areas separate from the two right-hand actions. The same
-- pooled line can later be a message, a fold, or a recent change.
function W:SectionLine(y,text,caption,fn,second,other)
    return self:Line(y,text,caption,fn,second,other,true)
end
function W:Line(y,text,caption,fn,second,other,section,record)
    local i=table.getn(self.visible)+1
    local row=self.lines[i]
    if not row then
        row=CreateFrame("Frame",nil,self.content)
        row.text=at(T.CreateText(row,"body"),row,10,10)
        row.text:SetJustifyH("LEFT")
        row.button=action(row,"",522,6,114)
        row.other=action(row,"",401,6,114)
        row.button:SetHeight(32) row.other:SetHeight(32)
        row.rule=skin.Divider(row,8,0)
        row.open=T.CreateButton(row,"",100,32,true)
        skin.ListEntry(row.open)
        self.lines[i]=row
    end
    if row.linkEntry then
        row.linkEntry=nil
        row:EnableMouse(false)
    end
    if row.button.restoreTip then
        row.button.restoreTip=nil
        row.button:SetScript("OnEnter",nil)
        row.button:SetScript("OnLeave",nil)
        row.button:SetScript("OnHide",nil)
    end
    local fold=caption=="展开" or caption=="收起"
    if fold then
        skin.Inset(row,.1)
        row.trim=true
    elseif row.trim then
        row:SetBackdrop(nil)
        row.trim=nil
    end
    local width=self.listWidth
    if record then favoriteStar(row,record,0)
    elseif row.star then row.star:Hide() row.favoriteEntry=nil end
    local indent=record and 37 or fold and 29 or 10
    local space=width-(second and 265 or caption and 145 or 25)-indent+10
    if fold and not row.indicator then
        row.indicator=at(T.CreateText(row,"body"),row,10,0)
        row.indicator:ClearAllPoints()
        row.indicator:SetPoint("LEFT",row,"LEFT",10,0)
        row.indicator:SetTextColor(unpack(DFUI.Typography.gold))
    end
    if row.indicator then
        if fold then
            row.indicator:SetText(caption=="展开" and "+" or "-")
            self:Font(row.indicator,14,15)
            row.indicator:Show()
        else row.indicator:Hide() end
    end
    row.text:SetText(DFUI.L(text))
    row.text:SetWidth(space)
    -- Dragonflight uses white headings, gold interactive labels, muted notes.
    self:Font(row.text,DFUI.Typography.style[section and "groupTitle" or "body"].size)
    row.text:SetTextColor(unpack(DFUI.Typography.white))
    local height=self:TextHeight(row.text,space)
    local h=math.max(self.homeToolbar and (section and 41 or 35) or section and 44 or fold and 36 or 40,height+12)
    at(row.text,row,indent,(h-height)/2)
    at(row.button,row,width-123,(h-32)/2)
    at(row.other,row,width-244,(h-32)/2)
    if section or fold then row.rule:Show() else row.rule:Hide() end
    if caption then set(row.button,caption,fn) else row.button:Hide() end
    if second then set(row.other,second,other,second==G.HomeLabel("本页恢复默认")) else row.other:Hide() end
    if fold or fn and (record or section or self.directory and caption=="打开" or self.searching and not self.directory) then
        local x=record and indent or 5
        at(row.open,row,x,2,space+indent-x,h-4)
        row.open:SetScript("OnClick",fn)
        row.open:Show()
    else
        row.open:SetScript("OnClick",nil)
        row.open:Hide()
    end
    return self:Place(row,y,h)+(fold and 4 or 0)
end
-- One launch row per setting in search and favorites. Do not borrow or
-- mutate its original widget. The editor reuses the original settings ID.
function W:HUDEntry(r,y,cell)
    self.hudRows=self.hudRows or {}
    local row=self.hudRows[r.id]
    if not row then
        row=CreateFrame("Frame",nil,self.content)
        self.hudRows[r.id]=row
        row.id=r.id
        row.label=T.CreateText(row,"body")
        row.label:SetJustifyH("LEFT")
        row.label:SetPoint("LEFT",row,"LEFT",35,0)
        row.button=action(row,localized("在 HUD 编辑"),0,0,120,function() S:Jump(r) end)
        row.button:SetHeight(32)
        row.button:ClearAllPoints()
        row.button:SetPoint("RIGHT",row,"RIGHT",-5,0)
        local function tip() S:SettingTip(row,r,W.searching) end
        row:EnableMouse(true)
        row:SetScript("OnEnter",tip)
        row.button:SetScript("OnEnter",tip)
        for _,b in ipairs({row,row.button}) do
            b:SetScript("OnLeave",T.LeavePanelTip)
            b:SetScript("OnHide",T.LeavePanelTip)
        end
    end
    row.homeCell=cell
    local title=S:Title(r)
    if not cell then title=self.hudNames[self.hudTargets[r.id]].."  ·  "..title end
    local space=(cell and cell.width or self.listWidth)-180
    row.label:SetText(title)
    row.label:SetWidth(space)
    self:Font(row.label,13,space)
    self:Font(row.button.text,13,108)
    favoriteStar(row,r,0)
    if not row.locate then
        row.locate=T.CreateButton(row,"",100,32,true)
        skin.ListEntry(row.locate)
        row.locate:SetScript("OnClick",function() S:Jump(r) end)
        row.locate:SetScript("OnEnter",row.button:GetScript("OnEnter"))
        row.locate:SetScript("OnLeave",T.LeavePanelTip)
        row.locate:SetScript("OnHide",T.LeavePanelTip)
    end
    at(row.locate,row,35,3,space)
    return self:Place(row,y,math.max(40,T.ScaledSize(13)+18))+4
end
local function settingTip(row,r)
    row.linkEntry=r
    row:EnableMouse(true)
    row:SetScript("OnEnter",function() S:SettingTip(row,row.linkEntry) end)
    row:SetScript("OnLeave",T.LeavePanelTip)
    row:SetScript("OnHide",T.LeavePanelTip)
end
local function plateReason()
    local owner=S:Conflict(S.entries["full.nameplates.width"])
    return owner or DFUI.L("需启用完整模式"),localized(owner and "查看接管" or "查看模式")
end
function W:Entry(r,y)
    if self:HUDTarget(r.id) then return self:HUDEntry(r,y) end
    if r.action then return self:Line(y,S:Title(r),"打开",function() S:Jump(r) end) end
    if r.pendingKind and self.homeToolbar and S.elements.metadata[r.id] and self.inlineKeys[r.id] then
        return self:Row(r,y)
    end
    if r.pendingKind then S:EnsureSettingsRow(r) end
    if r.field and not S:CanEditPlate(r) or not r.field and not r.widget and not r.extension then
        local reason,caption=plateReason()
        if not r.field then reason,caption=S:Reason(r) or DFUI.L("当前不可用"),"查看分组" end
        y=self:Line(y,S:Title(r).."  ·  "..reason,caption,function() S:Jump(r) end,nil,nil,nil,r)
        settingTip(self.visible[table.getn(self.visible)],r)
        return y
    end
    return self:Row(r,y)
end
local shortcuts={
    {"团队框体","布局、状态和光环","团队"},
    {"独立施法条","玩家和目标施法条","施法条"},
    {"聊天设置","聊天窗口与消息格式","聊天"},
}
local starter={"Loot.autoloot","GUI-Dragonflight.guiFontScale","Player.classColor","Chat.chatTimestamps","Raid.dispel"}
-- These simple elements can render from metadata before their native page is loaded.
W.inlineKeys={["Player.textShow"]=true,["TargetCast.showBar"]=true,["Nameplates.classColor"]=true,["Bags.inventoryMode"]=true}
for _,id in ipairs(starter) do W.inlineKeys[id]=true end
local function recentValue(r,value)
    if type(value)=="boolean" then return DFUI.L(value and "开" or "关") end
    if r.m=="Assist" and string.find(r.k,"^roll") then
        local L=DFUI.Assist.L
        return ({[0]=L.rollPass,L.rollNeed,L.rollGreed,L.rollSkip})[value] or tostring(value)
    end
    local text=string.gsub(tostring(S:DisplayValue(r.m,r.k,value) or value),"|","||")
    return DFUI.L((string.gsub(text,"^.*\\","")))
end
function W:RecentLine(r,y)
    local function locate() W:Locate(r) end
    local title=S:Title(r)
    local group=self.routes[r.id]
    if group and not self.homeToolbar then title=tabLabel(group.object.name).."  /  "..title end
    local change,allowed=self:RecentChange(r)
    if change then
        if change.members then
            title=DFUI.gui.ComboLabel(change.group)
            if change.option then title=title.."  ·  "..DFUI.gui.ComboLabel(change.option) end
        else
            title=title.."      "..recentValue(r,change.before).."  →  "..S:ValueText(r)
        end
    end
    if allowed then
        y=self:Line(y,title,localized("定位"),locate,localized("撤销"),function() W:Undo(change) end)
    else
        if G.HomeLabel then title=title.."  ·  "..G.HomeLabel("无法单独撤销") end
        y=self:Line(y,title,localized("定位"),locate)
    end
    settingTip(self.visible[table.getn(self.visible)],r)
    return y
end
local hudNames={classic="经典旧世",expedition="巨龙时代"}
-- Only an explicit jump from this section can acknowledge an entry.
-- Go sets currentScroll synchronously. Hidden rows, blocked redirects and
-- rows outside the viewport must stay unread.
local function locateRelease(r,version)
    if W.searching or W.current~=W.objects["概览"] or W.modal:IsShown() or
        not W.base.mainFrame:IsVisible() or not S:UnreadSetting(r,version) then return end
    W:Locate(r)
    local route,row=W.routes[r.id],W.rows[r.id]
    if not route or W.current~=route.object or S.selected~=r or W.searching or
        not row or not row:IsVisible() or not row.input or not row.input:IsVisible() then return end
    local top=row.yTop-W.base.currentScroll
    if top>=0 and top+row:GetHeight()<=W.viewportHeight then S:ReadSetting(r,version) end
end
local function releaseLines(work,y)
    local ids,version=S:ReleaseSettings()
    if not ids then return y end
    local first=true
    for _,id in ipairs(ids) do
        local r=S.entries[id]
        if work.routes[id] and S:UnreadSetting(r,version) then
            if first then
                y=work:SectionLine(y,DFUI.L("本版新增").."  ·  "..version)
                first=nil
            end
            y=work:Line(y,S:Title(r),localized("定位"),function() locateRelease(r,version) end)
        end
    end
    return y
end

function W:Dashboard()
    if not self.dashboard then
        local panel=CreateFrame("Frame",nil,self.content)
        self.dashboard=panel
        panel.links={}
        for i,item in ipairs(shortcuts) do
            local title,scope,target=localized(item[1]),localized(item[2]),item[3]
            local b=at(T.CreateButton(panel,title,201,35,true,DFUI.Typography.gold),panel,12+(i-1)*212,0)
            panel.links[i]=b
            b.text:ClearAllPoints()
            b.text:SetPoint("LEFT",b,"LEFT",18,0)
            T.ButtonRole(b,"rowMain")
            self:Font(b.text,DFUI.Typography.style.rowMain.size,156)
            skin.ListEntry(b)
            local arrow=b:CreateTexture(nil,"ARTWORK")
            arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
            at(arrow,b,176,8,18,18)
            b:SetScript("OnEnter",function() T.ShowPanelTip(b,"ANCHOR_LEFT",title,scope) end)
            b:SetScript("OnLeave",T.LeavePanelTip)
            b:SetScript("OnHide",T.LeavePanelTip)
            b:SetScript("OnClick",function() W:FollowPage(target) end)
        end
    end
    local k=DFUI.Presets
    local state=k:State()
    local selected=state.hudLayout or state.selection and state.selection.layout
    local layout=hudNames[selected] and k.L(hudNames[selected]) or selected and k:Text(selected) or k.L("当前布局")
    self.viewTop=0
    local y=self:LayoutBanner(0,layout,selected)
    -- Stable catalog order. Fill empty slots without modifying saved favorites.
    local picks,seen={},{}
    local function pick(key)
        if table.getn(picks)<5 and not seen[key] and S.entries[key] then
            seen[key]=true
            table.insert(picks,key)
        end
    end
    for _,spec in ipairs(G.SettingsGroups) do
        for key in string.gfind(spec[4],"%S+") do
            if S:Favorite(key) then pick(key) end
        end
        if table.getn(picks)==5 then break end
    end
    self.homeStarter=not picks[1]
    self.homePicks=picks
    for _,key in ipairs(starter) do pick(key) end
    y=self:SectionLine(y,localized("常用设置"))
    for _,key in ipairs(picks) do
        y=self:Entry(S.entries[key],y)
        if key=="Chat.chatTimestamps" and not seen["Chat.timestampFormat"] then
            self:Partner(S.entries[key],S.entries["Chat.timestampFormat"])
        end
    end
    self.recentTop=y
    y=self:SectionLine(y,localized("最近修改"))
    local count=0
    for _,id in ipairs(S:HistoryCopy()) do
        if S.entries[id] then
            y=self:RecentLine(S.entries[id],y)
            count=count+1
            if count==2 then break end
        end
    end
    if count==0 then y=self:Line(y,localized("尚未修改设置。")) end
    y=self:SectionLine(y,localized("快捷入口"))
    y=self:Place(self.dashboard,y,36)
    -- Keep release acknowledgements and preset ownership tools below the daily controls.
    y=releaseLines(self,y)
    if state.owned and next(state.owned) then
        local edited=0
        for id in pairs(self.routes) do
            if S.entries[id] and S:PersonalEdit(S.entries[id],state.owned) then edited=edited+1 end
        end
        if edited>0 then
            y=self:Line(y,G.HomeLabel("方案内个人改动").."  ·  "..edited,localized("查看全部"),function()
                S.changed,S.recent,S.pendingOnly="personal",nil,nil
                W:Search("")
            end)
        end
    end
    return y
end

function W:BindingActions(y)
    if not self.bindingActions then
        local f=CreateFrame("Frame",nil,self.content)
        self.bindingActions=f
        for i,key in ipairs({"binding","native","editor"}) do
            local cmd=key
            local label=localized(({"动作条快捷绑定","系统按键设置","编辑模式"})[i])
            local b=action(f,label,10+210*(i-1),2,202,function() S:Jump({action=cmd}) end)
            b:SetHeight(32)
            self:Font(b.text,13,188)
            f[key]=b
        end
        self.editor=f.editor
    end
    return self:Place(self.bindingActions,y,40)
end

local function sharedSummary(draft)
    local cfg=draft and draft.config or P.active.config
    local native=cfg.blizzardText or (not cfg.useSharedTimers and
        P:InheritNativeTimer(draft and draft.source or DFUI_PlatesCharacter.config))
    local off=DFUI.L("关")
    return DFUI.L("共享时的冷却数字（字号）").."\n"..
        string.format(DFUI.L("原生 %s   ·   第三方 %s   ·   最短 %s 秒"),
            native and cfg.blizzardSize or off,cfg.foreignText and cfg.foreignSize or off,cfg.totalThreshold)
end
-- One reusable empty state. Only the current page owns its action.
function W:EmptyList(title,hint,caption,fn)
    local f=self.emptyList
    if not f then
        f=CreateFrame("Frame",nil,self.content)
        self.emptyList=f
        f.title=T.CreateText(f,"groupTitle")
        f.text=T.CreateText(f,"body")
        f.title:SetJustifyH("CENTER")
        f.text:SetJustifyH("CENTER")
        f.button=action(f,"",0,0,96)
    end
    local width=self.listWidth-48
    f.title:SetText(localized(title))
    self:Font(f.title,18,width)
    local h=self:TextHeight(f.title,width)
    at(f.title,f,24,0,width,h)
    f.text:SetText(hint)
    f.text:SetWidth(width)
    self:Font(f.text,15)
    f.text:SetTextColor(unpack(DFUI.Typography.style.note.color))
    local body=math.max(24,self:TextHeight(f.text,width))
    at(f.text,f,24,h+16,width)
    local y=h+16+body+16
    local b=f.button
    b.text:SetText(caption)
    b:SetScript("OnClick",fn)
    self:Font(b.text,13,82)
    at(b,f,math.floor((self.listWidth-96)/2),y)
    return self:Place(f,80,y+22)
end
function W:ShowRows(name,id)
    local full=name=="完整姓名板"
    self.base.selectedTab=full and 9 or 1
    if self.review then return self:ReviewRows() end
    local y=10
    if full then y=self:HUDLinks(name,y) end
    if name=="概览" then
        y=self:Dashboard()
    elseif name=="我的收藏" then
        local top=y
        for _,spec in ipairs(G.SettingsGroups) do
            for key in string.gfind(spec[4],"%S+") do
                if S:Favorite(key) and S.entries[key] then
                    if y==top then y=self:SectionLine(0,DFUI.L("已收藏")) end
                    y=self:Entry(S.entries[key],y)
                end
            end
        end
        if y==top then
            y=self:EmptyList("暂无收藏",localized("点击设置名称旁的星标，把常用选项放到这里。"),
                localized("回到首页"),function() W:Open("概览") end)
        end
    elseif self.plateTab==1 then
        for _,key in ipairs(common) do
            for _,r in ipairs(P.fields) do if r.def.key==key and not self:HUDTarget(r.record.id) then y=self:Row(r.record,y) end end
        end
        if DFUI_CUR_PROFILE.__simple then
            for _,key in ipairs({"enemyClassColor","showDebuffs","attackMarker"}) do
                for _,r in ipairs(P.fields) do
                    if r.def.key==key and (not D:RequiresEnhanced(r.def) or SUPERWOW_VERSION) then y=self:Row(r.record,y) end
                end
            end
        end
    else
        for _,g in ipairs(self.current.groups) do
            local head
            for _,key in ipairs(g.ids) do
                local r=S.entries[key]
                if r and self:GroupFor(r)==self.plateTab and not self:HUDTarget(key) then
                    if id==key then g.fold=nil end
                    if not head then
                        head=true
                        local group=g
                        y=self:Line(y,g.name,g.fold and "展开" or "收起",function() group.fold=not group.fold W:Refresh() end)
                    end
                    if not g.fold then
                        if key=="full.dfui.useSharedTimers" and P.active then
                            y=self:Line(y,sharedSummary(self.draft))
                            self.sharedInfo=self.lines[table.getn(self.visible)].text
                        end
                        y=self:Row(r,y)
                    end
                end
            end
        end
        if self.plateTab==6 then
            for _,key in ipairs(self.objects["姓名板"].groups[1].ids) do
                if key~="Nameplates.renderMode" then y=self:Entry(S.entries[key],y) end
            end
        end
    end
    local saved=self.positions[name] or {}
    local target=id and self.rows[id]
    if id=="Nameplates.renderMode" then S:Flash(self.modeButton) target=nil end
    self:EndList(y,target and target.yTop or full and self.plateScroll[self.plateTab] or not full and saved.scroll or 0)
    if target and target:IsShown() then S:Flash(target.input or target) end
end

-- A result can have both a declared switch and a cross-page prerequisite.
-- Mount each live control once, even if the parent is itself a later hit.
local plateKeys={}
for _,field in ipairs(P.fields) do plateKeys[field.def.key]=field.record end
-- Preserve Find's complete set for callers, exact-key jumps and change history.
-- A single representative owns the disabled group for both mouse and keyboard.
local function displayResults(work,hits,query)
    work.locked=nil
    if query=="" or S.changed or S.recent or S.pendingOnly or table.getn(hits)<2 then return hits end
    local groups,byPage,locked={},{},{}
    local editable=canPlate()
    local exact=string.lower(query)
    for _,r in ipairs(hits) do
        if r.field and not editable and string.lower(r.id)~=exact then
            table.insert(locked,r)
        else
            local route=work.routes[r.id]
            local key=route and route.object.name or "actions"
            if not byPage[key] then
                byPage[key]={}
                table.insert(groups,byPage[key])
            end
            table.insert(byPage[key],r)
        end
    end
    local list={}
    local function append(rows)
        for _,r in ipairs(rows) do table.insert(list,r) end
    end
    if groups[1] then append(groups[1]) end
    if locked[1] then
        if locked[2] then work.locked=locked end
        if work.showLocked then append(locked) else table.insert(list,locked[1]) end
    end
    for i=2,table.getn(groups) do append(groups[i]) end
    return list
end
local function limitedRow(work,y,hit)
    local reason,actionText=plateReason()
    local text=reason.."  ·  "..table.getn(work.locked)
    if work.showLocked then text=text.."  ·  "..S:Title(hit) end
    local function toggle()
        work.showLocked=not work.showLocked
        if not work.showLocked then work.limit=24 end
        work:Results(true)
    end
    return work:Line(y,text,actionText,function() S:Jump(hit) end,work.showLocked and "收起" or "展开",toggle)
end
local function resultRows(work,y,count)
    local simple=DFUI_CUR_PROFILE.__simple
    local seen,rank,inParents={},{},false
    work.resultRows={}
    for i=1,count do rank[S.results[i]]=i end
    local function add(r)
        if not r or seen[r] then return end
        seen[r]=true
        if simple and not r.action and (not r.field or S:CanEditPlate(r)) then
            if r.pendingKind then S:EnsureSettingsRow(r) end
            if r.dep then add(S.entries[r.m.."."..r.dep]) end
            if r.field then
                for _,key in ipairs(D.parents[r.field.def.key] or {}) do
                    add(key=="classColor" and S.entries["Nameplates.classColor"] or plateKeys[key])
                end
            end
            add(S.entries[S:Prerequisite(r)])
        end
        if not rank[r] and not inParents and G.HomeLabel then
            y=work:SectionLine(y,G.HomeLabel("上级设置"))
        end
        inParents=not rank[r]
        if work.locked and r==work.locked[1] then
            y=limitedRow(work,y,r)
        elseif work.locked and r.field and not S:CanEditPlate(r) then
            y=work:Line(y,"    "..S:Title(r))
            local row=work.visible[table.getn(work.visible)]
            at(row.open,row,5,2,work.listWidth-10,row:GetHeight()-4):Show()
            row.open:SetScript("OnClick",function() S:Jump(r) end)
            settingTip(row,r)
        else
            y=work:Entry(r,y)
        end
        if rank[r] then work.resultRows[rank[r]]=work.visible[table.getn(work.visible)] end
    end
    local section
    for i=1,count do
        local hit=S.results[i]
        if not seen[hit] and not work.castResults and count>1 and S.edit:GetText()~="" and not S.recent then
            local route=work.routes[hit.id]
            local label=route and route.object.breadcrumb or DFUI.L("快捷操作")
            if section~=label then
                section=label
                local first=hit
                if route then
                    y=work:SectionLine(y,label,localized("定位"),function() S:Jump(first) end)
                else
                    y=work:SectionLine(y,label)
                end
            end
        elseif work.castResults then
            local nextSection=hit.m=="TargetCast" and "目标施法条" or "姓名板施法条"
            if nextSection~=section then
                section=nextSection
                local first=hit
                y=work:SectionLine(y,localized(section),localized("定位"),function() S:Jump(first) end)
            end
        end
        add(hit)
    end
    return y
end

-- Keyboard focus outlives the transient flash, including a list refresh.
function W:HighlightResult(row)
    if not row then return end
    if not self.resultHighlight then
        self.resultHighlight=CreateFrame("Frame",nil,row)
        self.resultHighlight:EnableMouse(false)
        local wash=self.resultHighlight:CreateTexture(nil,"BACKGROUND")
        wash:SetTexture(1,.77,.22,.11)
        wash:SetAllPoints(self.resultHighlight)
        local edge=self.resultHighlight:CreateTexture(nil,"ARTWORK")
        edge:SetTexture(1,.77,.22,.94)
        edge:SetPoint("TOPLEFT",self.resultHighlight,"TOPLEFT",0,0)
        edge:SetPoint("BOTTOMLEFT",self.resultHighlight,"BOTTOMLEFT",0,0)
        edge:SetWidth(2)
    end
    local frame=self.resultHighlight
    frame:SetParent(row)
    frame:ClearAllPoints()
    frame:SetAllPoints(row)
    frame:Show()
end
-- Reuse the actual widgets even when the result is in a different object.
function W:Results(keep,offset,reveal)
    self:PrepareHUD()
    local b=self.base
    if sample.shown and sample.kind=="Plate" then self.plateMode=sample.mode end
    local pos=offset or keep and b.scrollFrame:GetVerticalScroll() or 0
    self:Clear()
    S:Dismiss()
    self.pendingStrip:Hide()
    self.categories:Hide()
    -- A search can replace a plate preview in the same panel. Its grid and
    -- comparison actions must never sit on top of another object's toolbar.
    if self.grid then self.grid:Hide() end
    if self.originalSize then self.originalSize:Hide() end
    if self.singleButton then self.singleButton:Hide() end
    self.body:Show()
    for _,child in pairs(b.scrollChildren) do child:Hide() end
    for _,f in ipairs({self.tabStrip,self.styles,self.historyButton,self.modeButton,self.reviewBack,sample.toggle,
        self.prevGroup,self.nextGroup,self.fps,self.groupPicker}) do f:Hide() end
    if self.sheet then self.sheet:Hide() end
    self.resultBack:Show()
    self.unfilter:Hide()
    self:SizeSearch()
    self.side,self.unitSide,self.plateSide=false,false,false
    if self.unitGrid then self.unitGrid:Hide() end
    self.listWidth=645
    -- Native tabs install their own scroll child. Both lists own this one.
    self.content:SetWidth(645) self.content:Show()
    b.scrollFrame:SetScrollChild(self.content)
    at(self.objectTitle,self.body,7,15)
    self.castResults=nil
    self.resultBack.text:SetText(localized(self.directoryOffset and "返回目录" or self.listCommand and "返回结果" or "返回设置"))
    self:Font(self.resultBack.text,13,82)
    if self.directory then return self:DirectoryRows(pos,reveal) end
    local selected=keep and self.resultIndex and S.results[self.resultIndex]
    if not keep then self.showLocked=nil end
    local query=S.edit:GetText()
    local hits=S:Find(query)
    self.resultTotal=table.getn(hits)
    S.results=displayResults(self,hits,query)
    if selected and selected~=S.results[self.resultIndex] then
        self.resultIndex=nil
        for i,hit in ipairs(S.results) do if hit==selected then self.resultIndex=i break end end
    end
    local n=table.getn(S.results)
    local filtered=S.recent or S.changed or S.pendingOnly
    if filtered and n>0 then self.unfilter:Show() end
    local heading=S.edit:GetText()=="" and localized("全部设置") or DFUI.L("搜索结果")
    self.objectTitle:SetText(localized(S.recent and DFUI.L("最近修改") or S.changed=="personal" and G.HomeLabel("方案内个人改动") or S.changed and DFUI.L("已更改项") or S.pendingOnly and DFUI.L("需重载") or heading).."  ·  "..self.resultTotal)
    self:Font(self.objectTitle,DFUI.Typography.style.headline.size,370)
    local top=68
    if DFUI_CUR_PROFILE.__simple and not self.sheet then
        local plate,target
        for _,r in ipairs(S.results) do
            if r.id=="Nameplates.castbar" or r.id=="full.nameplates.showcastbar" or r.id=="full.nameplates.heightcast" then plate=true
            elseif r.id=="TargetCast.showBar" then target=true
            else plate,target=nil,nil break end
        end
        self.castResults=plate and target
        self.categoryHeight=0
        local page
        for _,r in ipairs(S.results) do
            local g=self.routes[r.id]
            if not g or page and page~=g.object.name then page=nil break end
            page=g.object.name
        end
        local newScene=not keep or not sample.shown or sample.kind~="Cast"
        -- With no single result owner, don't fall back to the page that
        -- launched the search. ExitSearch restores its original scene.
        local previewPage=plate and "姓名板" or target and "施法条" or page
        top=math.max(top,self:Preview(previewPage or "")+12)
        if target and not plate and sample.shown and sample.kind=="Cast" and newScene then sample:Select("Cast",4) end
        self.styles:Hide()
        at(sample.toggle,self.body,415,8,118,32)
        if self.plateSide then
            self.content:SetWidth(self.listWidth)
        elseif sample.shown and sample.kind=="Plate" then
            at(sample.panel,self.body,0,60)
            at(sample.resize,sample.panel,567,9,68,24)
            top=top+8
        end
    else sample:Close() end
    self:ScrollArea(top,48)
    if not keep then self.limit,self.resultIndex=24,nil end
    if self.showLocked and self.locked then self.limit=n end
    local count=math.min(n,self.limit or 24)
    local y=resultRows(self,0,count)
    self:HighlightResult(self.resultRows[self.resultIndex or 1])
    if count<n then
        y=self:Line(y,string.format(DFUI.L("还有 %d 项"),n-count),"显示更多",function() W.limit=count+24 W:Results(true) end)
    end
    if n==0 then
        if filtered then
            local hint=query=="" and localized("可清除筛选，查看其他设置。") or
                string.format(localized("保留「%s」，在全部设置里重新搜索。"),query)
            y=self:EmptyList("当前筛选下没有匹配项",hint,DFUI.L("清除筛选"),function() W:ClearFilters() end)
        else
            y=self:EmptyList("没有匹配的设置",localized("试试「自动拾取」「姓名板」或「导入配置」。"),
                localized("清空搜索"),function() W:ExitSearch() end)
        end
    end
    self:EndList(y,pos)
    self:Footer()
    if not self.keepBlur and (not keep or offset) then S.edit:SetFocus() end
end

function W:Stage(field,value)
    if self.review or pending() then
        self:Feedback("请先退出预览或取消待重载计划")
        return false
    end
    local plan,reason=P:DraftEdit(self.draft,field,value)
    if not plan then
        if reason then self:Feedback(reason,"error") end
        return false
    end
    self.draft=plan.rows[1] and plan or nil
    local r=field.record
    local row=self.rows[r.id]
    if row and row:IsShown() then
        row:Sync(plan.config)
        self:MarkDraft(row,r)
        self:SyncSlider(row,r)
        self:Actions(row,r)
    end
    local key=field.def.key
    if key=="menuFont" or key=="menuFontSize" or key=="settingsLanguage" or key=="regionFont" or key=="useSharedTimers"
        or D.isParent[key] then
        self:Refresh()
    elseif self.sharedInfo and field.def.mod=="Cooldowns" then
        self.sharedInfo:SetText(sharedSummary(self.draft))
    end
    -- Follow the edited field to a plate where its draft is visible.
    if sample.shown and sample.kind=="Plate" then S:Follow(r) end
    self:Feedback(self.draft and DFUI.L("仅预览，尚未应用") or "")
    return true
end
-- The settings OnHide releases temporary widgets. Restore navigation only,
-- never execute a pending confirmation or re-apply a stale style plan.
function W:CaptureEditorOrigin(origin)
    origin.scroll=self.base.scrollFrame:GetVerticalScroll()
    origin.limit=self.limit
    origin.resultIndex,origin.showLocked,origin.listCommand=self.resultIndex,self.showLocked,self.listCommand
    origin.pageReturn=self.originPageReturn or self.pageReturn
    origin.directory,origin.directoryOffset=self.directory,self.directoryOffset
    origin.page=self.current and self.current.name
    origin.expanded=self.expandedPage
    origin.tab=self.plateTab
    origin.selected=S.selected and S.selected.id
    if not self.review then return end
    origin.review,origin.plan,origin.single=self.review,self.candidate,self.single
    origin.hidden,origin.large,origin.actual=self.hideSample,sample.large,self.actualSize
    origin.mode=sample.shown and sample.mode or self.plateMode
    if self.historyRail and self.review=="history" then origin.historyPage=self.historyRail.page end
end
function W:RestoreEditorOrigin(origin)
    self.pageReturn=origin.pageReturn
    if origin.page and self.objects[origin.page] and not self.sheet then
        self.plateTab,self.expandedPage=origin.tab,origin.expanded
        self:Open(origin.page)
        if origin.selected then S.selected=S.entries[origin.selected] end
    end
    if origin.query then
        S.recent,S.changed,S.pendingOnly=origin.recent,origin.changed,origin.pendingOnly
        self.limit,self.showLocked,self.listCommand=origin.limit,origin.showLocked,origin.listCommand
        self.resultIndex=origin.resultIndex
        self.directoryOffset=origin.directoryOffset
        self:Search(origin.query,true,origin.directory)
        S.edit:ClearFocus()
    elseif origin.review then
        local kind,plan=origin.review,origin.plan
        if kind=="draft" and self.draft~=plan or kind=="pending" and not pending() then return end
        if plan and not P:SceneCurrent(plan) then return end
        self:Review(kind,kind=="styles" and not plan)
        if self.review~=kind then return end
        if kind=="history" or kind=="styles" then self.candidate=plan end
        self.single,self.hideSample,sample.large,self.actualSize=origin.single,origin.hidden,origin.large,origin.actual
        if origin.mode then self.plateMode,sample.mode=origin.mode,origin.mode end
        if origin.historyPage then self.historyRail.page=origin.historyPage end
        self:Refresh()
    end
    if origin.scroll and not self.sheet then self.base:SyncScrollRange(origin.scroll) end
end
function W:LeaveReview()
    if self.saveShade then self.saveShade:Hide() end
    if not self.review then return end
    local prev=self.beforeReview
    self.hideSample,sample.large,self.actualSize,self.single=prev.hidden,prev.large,prev.actual,nil
    if prev.mode then
        self.plateMode=prev.mode
        if sample.kind=="Plate" then sample.mode=prev.mode end
    end
    self.restoring=true
    self.review,self.beforeReview,self.candidate,self.manualSample=nil,nil,nil,nil
end
function W:Review(kind,savedList)
    if not kind then
        self:LeaveReview()
        self:Refresh()
        return
    end
    if not canPlate() then self:Feedback(DFUI.L("请先启用完整模式并重载")) return end
    if self.draft and kind~="draft" and kind~="styles" then self:Feedback(DFUI.L("请先应用或放弃当前草稿")) return end
    if pending() and kind~="pending" then self:Feedback("请先取消待重载计划或重载界面") return end
    if self.typing then self:CancelTyping() elseif self.searching then self:ExitSearch() end
    if self.current.name~="完整姓名板" then self:Open("完整姓名板") end
    if kind=="save" then return self:ShowSaveDialog() end
    if not self.review then
        self:Remember()
        self.beforeReview={hidden=self.hideSample,large=sample.large,actual=self.actualSize,mode=sample.shown and sample.mode or self.plateMode}
    end
    self.notice:SetText("")
    self.review,self.candidate,self.hideSample=kind,nil,false
    self.single,self.manualSample=nil,nil
    if kind=="styles" and not savedList then
        local first=D.sceneOrder[P:SceneIndex()]
        self.candidate=rolePreview(first)
        if self.candidate then self.candidate.label=D:SceneText(first) end
    end
    if kind=="draft" then self.candidate=self.draft end
    if kind=="history" then
        if self.historyRail then self.historyRail.page=1 end
        local entry=DFUI_PlatesCharacter.initialStyle
        local plan=entry and P:RestoreStyle(entry)
        if plan then
            plan.label,plan.historyKey="首次调整前",entry
            self.candidate=plan
        end
    end
    if kind=="pending" then
        local p=pending()
        if type(p)=="table" then
            self.candidate=P:StylePlan(p.config,p.label,p.scene,p.overrides)
            if self.candidate and p.groups and D.scenes[p.scene] then self.candidate.groups=p.groups end
        else self.candidate=P:ScenePreview(p) end
        if self.candidate then self.candidate.label=self.candidate.label or "待重载" end
    end
    self:Refresh()
end
function W:Compare(plan,label)
    if not plan or not P:SceneCurrent(plan) then self:Feedback("当前记录不可用，请核对角色、档案和配置","error") return end
    plan.label=label or plan.label
    self.notice:SetText("")
    self.candidate,self.manualSample=plan,nil
    self:Refresh()
end
function W:CommitReview()
    local plan=self.candidate
    if not plan or not (plan.rows[1] or plan.roleOnly) then self:Feedback(DFUI.L("没有差异，无需保存")) return end
    local later=self.review~="draft"
    self:Ask(nil,plan.label.."  ·  "..DFUI.L("姓名板").."  ·  "..table.getn(plan.rows).."\n\n"..
        DFUI.L(later and "保存并在下次重载时生效？重载前可以取消。" or "应用这些改动？应用前将备份当前样式。"),function()
        if W.candidate~=plan then return end
        if not later then W.draft=nil end
        if not P:CommitStyle(plan,later) then
            if not later then W.draft=plan end
            W:Feedback("配置或来源有变化，请重新核对","error")
            return
        end
        if plan.edits then W.draft=nil end
        W:Review()
        W:Feedback(later and DFUI.L("已保存，重载后生效") or "已应用，可从恢复记录撤回","ok")
    end)
end
local function discard()
    W.draft=nil
    W:LeaveReview()
    W:Refresh()
    W:Feedback(DFUI.L("已放弃未应用的改动"))
end
local function reload()
    W:Ask(nil,"现在重载界面？",function()
        if W.draft then W:Feedback(DFUI.L("请先处理未应用的改动")) return end
        if UnitAffectingCombat and UnitAffectingCombat("player") then W:Feedback(DFUI.L("请在脱战后重载")) return end
        ReloadUI()
    end)
end
W.RequestReload=reload
local function cancel()
    P:CancelStyle()
    W:LeaveReview()
    W:Refresh()
    W:Feedback(DFUI.L("已取消计划，当前配置未变化"))
end
function W:Footer()
    for i,b in ipairs(self.bar) do
        b:Hide()
        if b.inStrip then
            at(b,self.footer,808-98*i,1,96,32)
            b.inStrip=nil
        end
    end
    self.undoBtn:Hide() self.pendingBtn:Hide() self.reloadBtn:Hide()
    local function button(i,title,fn,danger) set(W.bar[i],localized(title),fn,danger) end
    local full=self.current and self.current.name=="完整姓名板"
    if self.review then
        self.scope:SetText(self.review=="pending" and DFUI.L("已保存 · 重载后生效") or DFUI.L("仅预览 · 不影响战斗"))
        button(1,"返回设置",function() W:Review() end)
        if self.review=="pending" then button(2,"取消计划",cancel) button(3,"重载界面",reload)
        elseif self.candidate then
            if self.candidate.rows[1] or self.candidate.roleOnly then
                button(2,self.review=="draft" and "应用改动" or "保存计划",function() W:CommitReview() end)
            end
            if self.review=="draft" then button(3,"放弃改动",discard,true) end
        end
    elseif self.draft then
        button(1,DFUI.L("查看差异").." "..table.getn(self.draft.rows),function() W:Review("draft") end)
        button(2,"放弃改动",discard,true)
    elseif pending() then
        self.scope:SetText(DFUI.L("姓名板").."  ·  "..DFUI.L("已保存 · 重载后生效"))
        if full and not self.searching and self.pendingStrip:IsShown() then
            at(self.bar[1],self.pendingStrip,541,6,96,22)
            at(self.bar[2],self.pendingStrip,421,6,112,22)
            at(self.bar[3],self.footer,670,1,136,32)
            for i=1,3 do self.bar[i].inStrip=true end
        end
        button(1,"重载界面",reload) button(2,"取消待重载",cancel)
        button(3,"查看待重载",function() W:Review("pending") end)
    else
        if full and not self.searching then button(1,"另存样式",function() W:Review("save") end) end
        if next(self.pending) then
            button(2,"查看待重载",self.pendingBtn:GetScript("OnClick"))
            button(3,"重载界面",reload)
        end
        if self.undo and (self.searching or not self.homeToolbar) then button(4,"撤销",function() W:Undo() end) end
    end
    -- Review and pending messages override the normal profile caption.
    -- Fit the final text before the feedback column, even at 150% font.
    self:Font(self.scope,DFUI.Typography.style.note.size,216)
end

function W:ShowSaveDialog()
    T.CloseDropDown()
    S.edit:ClearFocus()
    if not self.saveShade then
        local main=self.base.mainFrame
        local shade=CreateFrame("Frame",nil,main)
        self.saveShade=shade
        shade:SetFrameStrata("FULLSCREEN_DIALOG")
        shade:SetPoint("TOPLEFT",main,"TOPLEFT",0,64)
        shade:SetPoint("BOTTOMRIGHT",main,"BOTTOMRIGHT",0,0)
        shade:EnableMouse(true) shade:EnableMouseWheel(true)
        local dim=shade:CreateTexture(nil,"BACKGROUND")
        dim:SetAllPoints(shade) dim:SetTexture(0,0,0,.55)
        local dialog=CreateFrame("Frame",nil,shade)
        dialog:SetWidth(448) dialog:SetHeight(192)
        dialog:SetPoint("CENTER",shade,"CENTER",0,0)
        dialog:SetFrameLevel(shade:GetFrameLevel()+5)
        local bg=dialog:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(dialog) bg:SetTexture(.035,.025,.018,.98)
        dialog.border=DFUI.ApplyDiamondMetalBorder(dialog,{cornerSize=48,levelOffset=1})
        local title=at(T.CreateText(dialog,"windowTitle","另存姓名板样式"),dialog,24,18,400)
        title:SetJustifyH("CENTER")
        self:Font(title,16,400)
        self.saveHint=self:PageText(dialog,"",24,55,13,400)
        self:PageText(dialog,"样式名称",24,105,13,80)
        self.saveBox=T.CreateEditBox(dialog,306,28,false,false,64)
        self:Field(self.saveBox)
        at(self.saveBox,dialog,112,99)
        self.saveBox:SetScript("OnEnterPressed",function() W:SaveStyle() end)
        self.saveBox:SetScript("OnEscapePressed",function() shade:Hide() end)
        self.saveCancel=action(dialog,"取消",216,147,96,function() shade:Hide() end)
        self.saveConfirm=action(dialog,"保存样式",322,147,96,function() W:SaveStyle() end,true)
        shade:SetScript("OnHide",function()
            W.saveBox:ClearFocus()
            shade.source=nil
        end)
    end
    self.saveHint:SetText(DFUI.L("保存当前生效的姓名板设置，供账号下其他角色载入。"))
    self.saveHint:SetTextColor(unpack(DFUI.Typography.white))
    self:Font(self.saveHint,13,400)
    self.saveShade.source=DFUI.Tweaks.Clone(DFUI_PlatesCharacter.config)
    self.saveBox:SetText("")
    self.saveShade:Show()
    self.saveBox:SetFocus()
end
function W:SaveStyle()
    if not self.saveShade or not self.saveShade:IsShown() then return end
    local function warn(text)
        W.saveHint:SetText(DFUI.L(text))
        W.saveHint:SetTextColor(1, .4, .4)
        W:Font(W.saveHint,13,400)
    end
    local name=string.gsub(self.saveBox:GetText(),"^%s*(.-)%s*$","%1")
    if name=="" or string.find(name,"[%c|]") then return warn("请输入有效的样式名称，例如「副本治疗」。") end
    if not canPlate() or self.draft or pending() or not self.SameSnapshot(self.saveShade.source,DFUI_PlatesCharacter.config)
        or P:Read(DFUI_PlatesCharacter.config).firstInvalid then
        return warn("无法保存，请取消后核对当前生效配置。")
    end
    local profiles=DFUI_PlatesAccount.profiles
    if profiles[name] then return warn("名称已存在，请使用其他名称。") end
    profiles[name]=DFUI.Tweaks.Clone(DFUI_PlatesCharacter.config)
    self.saveShade:Hide()
    self:LeaveReview()
    self:Review("styles",true)
    self:Feedback(DFUI.L("已另存账号样式").." · "..name,"ok")
end
local function describe(r,v)
    if r.field.def.key=="plateLayout" and v=="dragonflight" then return D:SceneText("layoutOnly") end
    if r.kind=="checkbox" then return D:SceneText(v=="1" and "yes" or "no") end
    if r.kind=="dropdown" then
        if D:SceneLanguage()=="zhCN" then
            local side=({LEFT="左侧",RIGHT="右侧",CENTER="居中",TOP="上方",BOTTOM="下方",
                TOPLEFT="左上",TOPRIGHT="右上",BOTTOMLEFT="左下",BOTTOMRIGHT="右下"})[v]
            if side then return side end
        end
        if v=="1" then v="show" elseif v=="0" then v="hide" end
        return D:Text(D:SceneLanguage(),v) or v
    end
    return tostring(v)
end
local sceneNotes={
    dragonflight="撤销职责预设的调整，保留手动修改。",
    sceneTank="突出非目标血条，开启攻击标记和非目标施法条。",
    sceneDamage="显示减益倒计时和非目标施法条。",
    sceneHeal="友方只显示姓名，生命值按百分比显示。",
    scenePvP="突出职业颜色、图腾和非目标施法条。",
}
-- Separate columns keep localized values aligned and allow long values to wrap.
function W:Difference(y,index,label,old,value)
    self.differences=self.differences or {}
    local row=self.differences[index]
    if not row then
        row=CreateFrame("Frame",nil,self.content)
        self.differences[index]=row
        if index==1 then skin.Inset(row,.115)
        else skin.Divider(row,8,0,nil,true):SetAlpha(.42) end
        for i,color in ipairs({DFUI.Typography.white,DFUI.Typography.white,DFUI.Typography.blue}) do
            row[i]=T.CreateFont(row,13,"",index==1 and DFUI.Typography.gold or color)
            row[i]:SetJustifyH("LEFT")
        end
    end
    local h,x=index==1 and 32 or 30,10
    for i,text in ipairs({label,old,value}) do
        local w=math.floor(self.listWidth*(i==1 and .42 or .29))
        local fs=at(row[i],row,x,7,w-18)
        fs:SetText(index==1 and DFUI.L(text) or text)
        -- A clipped suffix can be the only difference in two list values.
        -- Keep the whole value and let each column grow the same row.
        self:Font(fs,index==1 and DFUI.Typography.style.note.size or 13)
        local face,size=fs:GetFont()
        if size>14 then fs:SetFont(face,DFUI.Typography.Fit(fs:GetText(),w-18,face,size,"",14),"") end
        h=math.max(h,self:TextHeight(fs,w-18)+14)
        x=x+w
    end
    return self:Place(row,y,h)
end
function W:ReviewRows()
    local y=0
    local c=DFUI_PlatesCharacter
    local function line(text,caption,fn,second,other)
        local title=y==0
        y=W:Line(y,text,caption,fn,second,other,title)
        local row=W.visible[table.getn(W.visible)]
        if not title and not caption then row.text:SetTextColor(unpack(DFUI.Typography.hint)) end
        if second then T.ButtonRole(row.other,"danger") end
    end
    local plan=self.candidate
    if plan then
        line(plan.label.."  ·  "..DFUI.L("差异").." "..table.getn(plan.rows).."  ·  "..DFUI.L("角色独立设置"))
        if self.review=="history" then line("恢复前会自动备份。首次记录独立保留，最近记录最多 10 条。") end
        if plan.named then line("载入账号样式将完整替换角色姓名板配置。") end
        if plan.edits then line("保存时将一并应用草稿，手动修改优先。") end
        if plan.groups then line(DFUI.L(sceneNotes[plan.scene] or "").." "..DFUI.L("未列出的设置保留原值。")) end
        if plan.roleOnly then line("仅更改职责，设置值保持不变。")
        elseif not plan.rows[1] then line("与当前生效值相同，无需保存。")
        else y=self:Difference(y,1,"设置","当前","调整后") end
        for i,change in ipairs(plan.rows) do
            local r=change.field.record
            y=self:Difference(y,i+1,D:Label(D:SceneLanguage(),change.field.def),describe(r,change.old),describe(r,change.value))
        end
    elseif self.review=="styles" then
        line("我的样式  ·  账号共享，载入时仅替换当前角色的姓名板。")
        local profiles=DFUI_PlatesAccount.profiles
        local names={}
        for name,value in pairs(profiles) do
            if type(name)=="string" and type(value)=="table" then table.insert(names,name) end
        end
        table.sort(names)
        if not names[1] then line("尚未保存任何样式。") end
        for _,key in ipairs(names) do
            local name=key
            line(name,"预览载入",function()
                if W.draft then W:Feedback(DFUI.L("请先应用或放弃当前草稿")) return end
                local p=P:StylePlan(profiles[name],name)
                if p then p.named=name end
                W:Compare(p)
            end,"删除",function()
                local before=DFUI.Tweaks.Clone(profiles[name])
                W:Ask(nil,DFUI.L("删除共享样式").." ["..name.."]?",function()
                    if not canPlate() or DFUI_PlatesAccount.profiles~=profiles or not W.SameSnapshot(before,profiles[name]) then
                        W:Feedback("配置或来源有变化，请重新核对","error")
                        return
                    end
                    profiles[name]=nil W:Refresh()
                end)
            end)
        end
    elseif self.review=="history" then
        line("当前角色  ·  恢复前会再次备份。首次记录独立保留，最近记录最多 10 条。")
        if not c.initialStyle then line("暂时没有首次记录。首次应用后自动保留调整前的样式。") end
        line("从左侧选择还原点，预览后再决定是否保存。")
    else line("无法载入待重载内容，请取消后重新选择。") end
    self:EndList(y)
end
