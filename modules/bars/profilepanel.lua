local A = DFUI.ActionProfiles

function A.Attach(parent, D, footerY)
    local tools, skin = D.tools, D.gui.SettingsSkin
    local pane, confirm, menu, enabled, selected, draft, rows, manage, status
    local buttons, options = {}, {}
    local refresh, ask, openList, build
    local function place(w, owner, x, y)
        w:SetPoint("TOPLEFT",owner,"TOPLEFT",x,-y)
        return w
    end
    local function label(owner, s, x, y, role)
        local f = D.Typography.Apply(owner:CreateFontString(nil,"OVERLAY"),role or "note")
        f:SetText(D.L(s))
        return place(f,owner,x,y)
    end
    local function button(owner, s, x, y, width, click)
        return place(D.CreateActionButton(owner,width,D.L(s),click,24),owner,x,y)
    end
    local function window(owner, id, title, w, h)
        local f = CreateFrame("Frame",id,owner)
        f:Hide()
        f:SetWidth(w)
        f:SetHeight(h)
        f:SetFrameLevel(owner:GetFrameLevel()+20)
        f:EnableMouse(true)
        local metal = D.CreatePaperDollFrame(id.."Metal",f,w,h,2,-1)
        metal:SetAllPoints(f)
        metal.Bg:SetVertexColor(.73,.65,.58)
        local text = f:CreateFontString(nil,"OVERLAY")
        D.StylePanelTitle(metal,text,nil,{leftInset=24})
        text:SetText(D.L(title))
        f.title = text
        D.CreateRedButton(f,"close",function() f:Hide() end,metal)
        return f
    end
    -- Dragonflight 10.1 dropdown (atlas 1923). Stretch only the middle.
    -- The stock settings face includes transparent margins that grow with width.
    local atlas = D:GetInfoOrCons("tex").."actionbars\\profile-dropdown.blp"
    local function choice(owner, index, x, y, width)
        local b = tools.CreateButton(owner,"未绑定",width,25,true)
        tools.ButtonRole(b,"value")
        b.dfHighlight:Hide()
        local function part(anchor)
            local t=b:CreateTexture(nil,"BACKGROUND")
            t:SetTexture(atlas)
            t:SetHeight(32)
            t:SetWidth(11)
            t:SetPoint(anchor,b,anchor,0,0)
            return t
        end
        local left,right=part("LEFT"),part("RIGHT")
        local mid=b:CreateTexture(nil,"BACKGROUND")
        mid:SetTexture(atlas)
        mid:SetPoint("TOPLEFT",left,"TOPRIGHT",0,0)
        mid:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT",0,0)
        local arrow=b:CreateTexture(nil,"OVERLAY")
        arrow:SetTexture(atlas)
        arrow:SetWidth(10) arrow:SetHeight(6)
        arrow:SetPoint("RIGHT",b,"RIGHT",-13,0)
        b.dfMenuArrow=arrow
        b.text:ClearAllPoints()
        b.text:SetPoint("LEFT",b,"LEFT",14,0)
        b.text:SetJustifyH("LEFT")
        function b:PaintChoice()
            local down=self.expanded or self.pressed
            local l=down and 289 or self.dfHover and 145 or 241
            local r=down and 337 or self.dfHover and 193 or 385
            local m=down and 97 or self.dfHover and 1 or 49
            left:SetTexCoord(1/32,17/32,l/512,(l+46)/512)
            right:SetTexCoord(1/32,17/32,r/512,(r+46)/512)
            mid:SetTexCoord(0,16/32,m/512,(m+46)/512)
            arrow:SetTexCoord(1/32,15/32,(self.expanded and 441 or 433)/512,(self.expanded and 433 or 441)/512)
        end
        b:SetScript("OnEnter",function() b:PaintChoice() end)
        b:SetScript("OnLeave",function() b.pressed=nil b:PaintChoice() end)
        b:SetScript("OnMouseDown",function() b.pressed=true b:PaintChoice() end)
        b:SetScript("OnMouseUp",function() b.pressed=nil b:PaintChoice() end)
        b:SetScript("OnHide",function() b.pressed=nil b:PaintChoice() end)
        b:PaintChoice()
        b.index = index
        b:SetScript("OnClick",function() openList(b) end)
        return place(b,owner,x,y)
    end
    local function indicator()
        if not status then return end
        if A.DB().enabled and D.tempDB.Bars and not D.tempDB.Bars.enabled then
            status:SetText(DFUI.L("动作条关闭，暂停自动加载"))
            status:SetTextColor(unpack(D.Typography.hint))
        elseif A.DB().enabled then
            status:SetText(DFUI.L("自动加载已开启"))
            status:SetTextColor(unpack(D.Typography.green))
        else
            status:SetText(DFUI.L("自动加载已关闭"))
            status:SetTextColor(unpack(D.Typography.hint))
        end
    end
    local function names()
        local sorted = {}
        for name in pairs(A.Profiles()) do table.insert(sorted,name) end
        table.sort(sorted)
        return sorted
    end
    local function valid(name)
        if name and A.Profiles()[name] then return name end
    end
    refresh = function()
        indicator()
        if not pane or not pane:IsVisible() then return end
        local db = A.DB()
        for i, row in ipairs(rows) do
            draft[i] = valid(draft[i])
            row.points:SetText(db.points[i] or "—")
            skin.ChoiceLabel(row,draft[i] or D.L("未绑定"))
        end
        selected = valid(selected) or valid(db.lastLoaded) or names()[1]
        skin.ChoiceLabel(manage,selected or D.L("暂无方案"))
        for _, b in ipairs(buttons) do b:SetEnabledDF(selected ~= nil) end
    end
    A.Refresh = refresh
    function A.OnProfileLoaded(name)
        selected = name
        if not pane then return end
        -- Never allow a stale confirmation to save the new bars over the old profile.
        menu:Hide()
        confirm:Hide()
        refresh()
    end

    -- One reusable, paged menu: profiles may change while the UI is open.
    local function page(offset)
        local count = table.getn(options)
        menu.offset = math.max(0, math.min(offset,math.max(0,count-6)))
        for i, entry in ipairs(menu.entries) do
            local item = options[menu.offset+i]
            if item then
                entry.value = item.value
                local slot=menu.owner.index
                local current=selected
                if slot then current=draft[slot] end
                if current==item.value then entry.dfMenuCheck:Show() else entry.dfMenuCheck:Hide() end
                entry.text:SetText(D.TruncateToWidth(item.label,menu:GetWidth()-58,entry.text))
                entry:Show()
            else entry:Hide() end
        end
        menu:SetHeight(math.min(6,count)*23+10+(count>6 and 27 or 0))
        if count>6 then menu.prev:Show() menu.more:Show()
        else menu.prev:Hide() menu.more:Hide() end
    end
    openList = function(b)
        if menu:IsShown() then
            local old = menu.owner
            menu:Hide()
            if old==b then return end
        end
        options = {}
        if b.index then table.insert(options,{label=D.L("未绑定")}) end
        for _, name in ipairs(names()) do table.insert(options,{label=name,value=name}) end
        if not next(options) then A.Message(DFUI.L("请先新建动作条方案。")) return end
        menu.owner = b
        menu:ClearAllPoints()
        menu:SetWidth(math.max(196,b:GetWidth()))
        menu:SetPoint("BOTTOMRIGHT",b,"TOPRIGHT",0,1)
        local start=0
        for i,item in ipairs(options) do
            if (b.index and draft[b.index]==item.value) or (not b.index and selected==item.value) then
                start=i-1
                break
            end
        end
        page(start)
        b.expanded=true
        b:PaintChoice()
        menu:Show()
    end

    local function accept()
        if A.Blocked() then A.Message(DFUI.L("战斗中或鼠标正忙。")) return end
        local action, name = confirm.action, confirm.name
        if action=="新建" then
            name = string.gsub(confirm.input:GetText(),"^%s*(.-)%s*$","%1")
            if name=="" or name=="未绑定" or string.find(name,"[|%c]") then
                A.Message(DFUI.L("请输入有效的方案名。")) return
            end
            if valid(name) then A.Message(DFUI.L("已有同名方案，请更换名称。")) return end
        elseif not valid(name) then
            A.Message(DFUI.L("方案已不存在。")) confirm:Hide() refresh() return
        end
        if action=="删除" then
            A.Remove(name)
        elseif action=="加载" then
            if not A.Load(name, nil, confirm.clearAll) then return end
        else
            if not A.Save(name) then return end
            selected = name
        end
        confirm:Hide()
        refresh()
    end
    ask = function(action)
        menu:Hide()
        if A.Blocked() then A.Message(DFUI.L("战斗中或鼠标正忙。")) return end
        if action~="新建" and not valid(selected) then refresh() return end
        local name = selected or ""
        confirm.action, confirm.name = action, name
        confirm.clearAll = action=="加载" and A.Empty(A.Profiles()[name])
        confirm.title:SetText(D.L(action).." · "..D.L("动作条方案"))
        confirm.ok:SetLabel(action=="保存" and DFUI.L("覆盖保存") or D.L(action))
        local q, hint
        if action=="新建" then
            q = "将当前动作条保存为新方案。"
        elseif action=="保存" then
            q, hint = D.L("覆盖").." ["..name.."]?","原方案中的技能排列将被替换。"
        elseif confirm.clearAll then
            q, hint = D.L("加载").." ["..name.."]?", "空方案将清空全部动作条。"
            confirm.ok:SetLabel(D.L("确认清空"))
        elseif action=="加载" then
            q, hint = D.L("加载").." ["..name.."]?","当前动作条上未保存的改动将丢失。"
        else
            local refs = {}
            for i=1,4 do
                if A.DB().links[i]==name then table.insert(refs,tostring(i)) end
            end
            q = D.L("删除").." ["..name.."]?"
            hint = (next(refs) and D.L("天赋绑定").." "..table.concat(refs,", ").." → "..D.L("未绑定").." " or "").."当前动作条不变。"
        end
        confirm.question:SetText(D.L(q))
        confirm.hint:SetText(D.L(hint) or "")
        pane.shield:Show()
        confirm:Show()
        if action=="新建" then
            confirm.input:Show()
            confirm.input:SetText("")
            confirm.input:SetFocus()
        else confirm.input:Hide() end
    end

    local function apply()
        if A.Blocked() then A.Message(DFUI.L("战斗中或鼠标正忙。")) return end
        local db, links = A.DB(), {}
        for i=1,4 do links[i]=valid(draft[i]) end
        local checked = enabled:GetChecked()
        if checked and checked~=0 and not next(links) then A.Message(DFUI.L("请先绑定动作条方案。")) return end
        A.Cancel()
        db.links, db.enabled = links, checked and checked~=0 or false
        indicator()
        pane:Hide()
    end

    build = function()
        pane = window(parent,"DFUITalentActionsPane","动作条方案",410,367)
        pane:SetPoint("BOTTOMLEFT",parent,"BOTTOMLEFT",22,37)
        label(pane,"天赋绑定",17,35,"groupTitle")
        enabled = place(D.env.CreatePanelCheckbox(pane,D.L("切换天赋成功后自动加载动作条")),pane,17,57)
        skin.Checkbox(enabled)
        tools.CheckboxArea(enabled,0,220,2)
        local inset = D.CreateRetailInset(pane,{anchors={15,-84,-15,201}})
        inset.bg:SetVertexColor(.45,.41,.38)
        inset:Show()
        rows = {}
        for i=1,4 do
            local y = (i-1)*36
            local row = choice(inset,i,192,y+10,175)
            row.caption = label(inset,D.L("天赋").." "..i,14,y+15,"groupTitle")
            row.points = label(inset,"—",88,y+16)
            rows[i] = row
        end
        local bottom = CreateFrame("Frame",nil,pane)
        bottom:SetWidth(410) bottom:SetHeight(200)
        bottom:SetPoint("BOTTOMLEFT",pane,"BOTTOMLEFT",0,0)
        label(bottom,"未绑定的天赋保留当前动作条。",19,9)
        label(bottom,"方案管理",17,44,"groupTitle")
        manage = choice(bottom,nil,113,38,269)
        local function addAction(s,i)
            local b=button(bottom,s,16+i*95,80,91,function() ask(s) end)
            if i>0 then table.insert(buttons,b) end
        end
        addAction("新建",0) addAction("保存",1) addAction("加载",2) addAction("删除",3)
        label(bottom,"新建会记录当前动作条，保存会覆盖所选方案。",19,115)
        local divider=bottom:CreateTexture(nil,"ARTWORK")
        divider:SetTexture("Interface\\Buttons\\WHITE8X8")
        divider:SetVertexColor(.6,.5,.4,.4)
        divider:SetWidth(374) divider:SetHeight(1)
        divider:SetPoint("TOPLEFT",bottom,"TOPLEFT",18,-142)
        button(bottom,"应用绑定",177,158,120,apply)
        button(bottom,"取消",301,158,91,function() pane:Hide() end)
        menu = CreateFrame("Frame",nil,pane)
        menu:Hide()
        menu:SetFrameLevel(pane:GetFrameLevel()+15)
        menu:EnableMouse(true)
        menu:EnableMouseWheel(true)
        menu:SetClampedToScreen(true)
        skin.Inset(menu,.08)
        menu.entries = {}
        for i=1,6 do
            local entry=place(tools.CreateButton(menu,"",180,22,true),menu,6,5+(i-1)*23)
            skin.MenuEntry(entry)
            entry:SetPoint("TOPRIGHT",menu,"TOPRIGHT",-6,-5-(i-1)*23)
            entry:SetScript("OnClick",function()
                local index=menu.owner.index
                if index then draft[index]=this.value else selected=this.value end
                menu:Hide()
                refresh()
            end)
            menu.entries[i]=entry
        end
        menu.prev=button(menu,"<",9,144,54,function() page(menu.offset-6) end)
        menu.more=button(menu,">",72,144,54,function() page(menu.offset+6) end)
        menu:SetScript("OnMouseWheel",function() page(menu.offset-arg1) end)
        menu:SetScript("OnHide",function()
            if menu.owner then
                menu.owner.expanded=nil
                menu.owner:PaintChoice()
            end
        end)
        local shield=CreateFrame("Button",nil,pane)
        shield:SetAllPoints(pane)
        shield:SetFrameLevel(pane:GetFrameLevel()+25)
        shield:Hide()
        confirm=window(shield,"DFUITalentActionsConfirm","",380,190)
        confirm:SetPoint("CENTER",pane,"CENTER",0,0)
        confirm.question=label(confirm,"",15,44,"groupTitle")
        confirm.hint=label(confirm,"",15,92)
        for _, f in ipairs({confirm.question,confirm.hint}) do f:SetWidth(350) f:SetJustifyH("CENTER") end
        confirm.input=place(tools.CreateEditBox(confirm,286,26,false,false,36),confirm,47,88)
        confirm.input:SetBackdrop(nil)
        local hint,clear=D.StylePanelSearch(confirm.input,tools.ScaledSize(13),tools.GUIFont())
        hint:Hide() clear:Hide() confirm.input.glass:Hide()
        confirm.input:SetTextInsets(5,8,0,0)
        confirm.input:SetScript("OnEscapePressed",function() confirm:Hide() end)
        confirm.input:SetScript("OnEnterPressed",accept)
        confirm.ok=button(confirm,"",75,147,112,accept)
        button(confirm,"取消",193,147,112,function() confirm:Hide() end)
        confirm:SetScript("OnHide",function() confirm.input:ClearFocus() shield:Hide() end)
        pane:SetScript("OnHide",function() menu:Hide() confirm:Hide() shield:Hide() end)
        pane.shield=shield
        pane:SetScript("OnShow",function()
            local db=A.DB()
            draft={}
            local count=2
            for i=1,4 do
                draft[i]=db.links[i]
                if db.points[i] or draft[i] then count=math.max(count,i) end
            end
            pane:SetHeight(367+36*(count-2))
            for i,row in ipairs(rows) do
                local fn=i<=count and "Show" or "Hide"
                row[fn](row) row.caption[fn](row.caption) row.points[fn](row.points)
            end
            enabled:SetChecked(db.enabled and 1 or nil)
            refresh()
        end)
    end

    local entry = D.CreateActionButton(parent,122,DFUI.L("动作条方案"),function()
        if not A.Profiles() then return end
        if not pane then build() end
        if pane:IsShown() then pane:Hide() else pane:Show() end
    end,22)
    entry:SetPoint("LEFT",parent,"BOTTOMLEFT",19,footerY)
    status=label(entry,"",130,4)
    entry:SetScript("OnHide",function() if pane then pane:Hide() end end)
    indicator()
    return entry
end
