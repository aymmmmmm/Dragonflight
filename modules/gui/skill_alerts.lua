-- Octo 1.12. CooldownViewerSettings.xml geometry, DFUI frames and controls.
local A,T=DFUI.SkillAlerts,DFUI.tools
local L,W=A.L,A.widgets
local n=table.getn
local at,show,option=W.at,W.show,W.option
local f
local question="Interface\\Icons\\INV_Misc_QuestionMark"
local cats={{1,2,5,6},{3,4,7,8},{9,10}}
local titles={L.essential,L.utility,L.icons,L.bars,L.items,L.none,L.items,L.none,L.shown,L.none}
local function displayItem(item)
    return item.equipSlot and A.bySlot and A.bySlot[item.equipSlot] or item
end
local function activeIcon(item)
    local s=A.states[item]
    return s and s.icon or displayItem(item).icon or question
end
local function save()
    A:Save()
    f:Refresh()
end
local function tint(b,off)
    local a=off and .68 or 1
    if b.slices then
        A:IconImage(b,activeIcon(b.item),off)
        A:IconColor(b,a,a,a)
    else
        if b.icon.SetDesaturated then b.icon:SetDesaturated(off) end
        b.icon:SetVertexColor(a,a,a)
    end
end
local function filter()
    local query=string.gsub(f.search:GetText() or "","^%s*(.-)%s*$","%1")
    show(f.search.hint,query=="")
    show(f.search.clearButton,query~="")
    for _,b in ipairs(f.cells) do
        if b.item then
            local item=displayItem(b.item)
            local tags=item.name.." "..(item.id or item.gear or "").." "..(item.slotText or "").." "..(item.gearName or "").." "..(item.sourceName or "")
            local dim=string.len(query)>1 and not string.find(string.lower(tags),string.lower(query),1,true)
            show(b.dim,dim)
            b.fx:SetAlpha(dim and .20 or 1)
            b.mark:SetAlpha(dim and .20 or 1)
            if b.bar and b.bar:IsShown() then
                b.fill:SetAlpha(dim and .20 or 1)
                b.name:SetAlpha(dim and .20 or 1)
            end
        end
    end
end
local function choice(m,value,label,fn)
    return option(m,(value and "|cffffd100*|r  " or "   ")..label,fn)
end
local function ruleText(d)
    if d.trigger=="soon" then return L.soon.."  "..d.seconds end
    return L[d.trigger]
end
local function soundOption(m,e,key)
    local d=e.draft
    local b=choice(m,d.effect==key,L[key],function()
        d.effect,d.color=key,1
        e:Refresh()
    end)
    if not b.preview then
        b.preview=W.button(b,0,0,22,22,function() b.playSample() end)
        W.badge(b.preview,false,2,2,18)
    end
    at(b.preview,b,b:GetWidth()-24,0)
    b.preview:Show()
    b.playSample=function() A:Play(nil,{effect=key},e.item) end
end
local function choices(i,group)

    local e=f.editor
    local d=e.draft
    local m=W.menu(f,e.fields[i],268)
    if i==1 then
        for _,v in ipairs({"sound","visual"}) do
            local k=v
            choice(m,k==d.mode,L[k],function()
                if d.mode~=k then
                    d.mode=k
                    d.effect=k=="sound" and "ImpactsLowThud" or "ants"
                    d.color=1
                end
                e:Refresh()
            end)
        end
    elseif i==2 then
        for _,v in ipairs(A:Events(e.item)) do
            local k=v
            choice(m,d.trigger==k,L[k],function() d.trigger=k e:Refresh() end)
        end
    elseif d.mode=="sound" then
        if group then
            option(m,"<  "..group.label,function() choices(3) end)
            for _,key in ipairs(group) do soundOption(m,e,key) end
        else
            for _,v in ipairs(A.soundGroups) do
                local g=v
                option(m,g.label.."   >",function() choices(3,g) end)
            end
            if not A.voiceMissing and A.voiceIDs[e.item.name] then soundOption(m,e,"voice") end
            if d.effect=="bell" or d.effect=="warning" or d.effect=="note" then soundOption(m,e,d.effect) end
        end
    else
        for _,v in ipairs({"ants","flash"}) do
            for j=1,5 do
                local r={effect=v,color=j}
                choice(m,d.effect==v and d.color==j,W.effectLabel(r),function()
                    d.effect,d.color=r.effect,r.color
                    e:Refresh()
                    A:StopVisuals(e.sample) A:Play(e.sample,d,e.item)
                end)
            end
        end
        if not e.item.team then
            choice(m,d.effect=="center",L.center,function()
                d.effect,d.color="center",1
                e:Refresh()
                A:StopVisuals(e.sample)
                A:Play(e.sample,d,e.item)
            end)
        end
    end
end
local function setManager(enabled)
    A:SetEnabled(enabled)
    f:Refresh()
end
local function openEditor(b,index)
    W.dismiss(f)
    if f:GetLeft() and (f:GetLeft()+771)*f:GetEffectiveScale()>UIParent:GetWidth()*UIParent:GetEffectiveScale() then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",16,-math.min(116,math.max(18,UIParent:GetHeight()-635)))
    end
    local e=f.editor
    if not e then
        e=W.box(f,461,0,310,385)
        f.editor=e
        W.close(e,function() e:Hide() end)
        e.sample=W.frame(e,20,20,64,64)
        A:FitIcon(e,e.sample,e.sample,64)
        e.title=W.text(e,94,28,184,24,L.title,false,18)
        e.name=W.text(e,94,56,185,22,"",true,15)
        e.labels,e.fields={},{}
        for j=1,3 do
            local k=j
            e.labels[k]=W.text(e,20,0,268,21,"",true,17)
            e.fields[k]=W.dropdown(e,20,0,268,"",function() choices(k) end)
        end
        local function seconds(delta)
            e.draft.seconds=math.max(1,math.min(60,e.draft.seconds+delta))
            e:Refresh()
        end
        e.minus=W.red(e,218,190,32,"-",function() seconds(-1) end)
        e.plus=W.red(e,256,190,32,"+",function() seconds(1) end)
        e.submit=W.red(e,73,343,164,L.addAlert,function()
            local d=e.draft
            if not A:BeginChange() then return end
            local item=A:Track(e.item)
            local slot=e.index or n(item.rules)+1
            if not A:Rule(item,slot,d.trigger,d.effect,d.color,d.seconds) then W.set(e.name,L.invalid) return end
            e:Hide()
            f:Refresh()
            for _,cell in ipairs(f.cells) do
                if cell.item==item then A:Play(cell.fx,d,item) break end
            end
            -- Previewing a rule is allowed with the driver off. Ask before
            -- starting it, and keep the saved rule even when declined.
            if not A.db.enabled and not item.hidden then
                W.prompt(f,L.enablePrompt,0,function() setManager(true) return true end)
            end
        end)
        e:SetScript("OnHide",function()
            A:StopVisuals(e.sample)
            e.item=nil
        end)
        function e:Refresh()
            local d=self.draft
            local team=self.item.team
            local h=team and 230 or 385
            self:SetHeight(h)
            A:IconImage(self,activeIcon(self.item),false)
            W.set(self.title,team and L.visualType or L.title)
            W.set(self.name,displayItem(self.item).name)
            local keys={L.type,L.event,d.mode=="sound" and L.soundType or L.visualType}
            local values={L[d.mode],ruleText(d),W.effectLabel(d)}
            for j=1,3 do
                local y=team and 114 or 114+(j-1)*77
                local label,field=self.labels[j],self.fields[j]
                show(label,not team or j==3) show(field,not team or j==3)
                at(label,self,20,y,j==2 and d.trigger=="soon" and 190 or 268)
                at(field,self,20,y+24)
                W.set(label,keys[j]) W.set(field.label,values[j])
            end
            show(self.minus,d.trigger=="soon") show(self.plus,d.trigger=="soon")
            at(self.submit,self,73,h-42)
            self.submit:SetLabel(self.index and L.editAlert or L.addAlert)
        end
    end
    e.item,e.index=b.item,index
    local r=index and b.item.rules[index]
    local d={trigger=A:Events(b.item)[1],effect=b.item.team and "ants" or "ImpactsLowThud",color=1,seconds=b.item.seconds or 5}
    if r then d.trigger,d.effect,d.color=r.trigger,r.effect,r.color or 1 end
    d.mode=W.isVisual(d) and "visual" or "sound"
    e.draft=d
    e:Refresh()
    e:Show()
end
local function linkGear(item,c,before)
    W.prompt(f,L.link.." - "..item.name,1,function(value)
        local name=string.gsub(value or "","^%s*(.-)%s*$","%1")
        if name=="" or string.find(name,"[|%c;~]") then return end
        item.name=name
        A:Place(item,c,before)
        f:Refresh()
        return true
    end)
end
local function move(item,c,before)
    if item.gear and not A:Find(item) then
        if c==3 or c==4 then linkGear(item,c,before) end
        return
    end
    if A:Place(item,c,before) then f:Refresh() end
end
local function displayMenu(parent,anchor,id,selected,apply,individual)
    local m=W.menu(parent,anchor,228)
    if individual then choice(m,not selected,L.followGroup,function() apply(nil) end) end
    for _,key in ipairs({1,2,4,5,7,3}) do
        local mode=key
        if (id<=2 or mode~=4 and mode~=5) and (mode~=7 or individual or parent.expanded or selected==7) then
            choice(m,mode==selected,L.views[mode],function() apply(mode) end)
        end
    end
end
local function context(b)
    W.dismiss(f)
    local item=b.item
    if b.cat==7 and not A:Find(item) then linkGear(item,3) return end
    local m=W.menu(f,b,228,"TOPLEFT","BOTTOMLEFT")
    local count=n(item.rules)
    for i,r in ipairs(item.rules) do
        local j,rule=i,r
        option(m,W.effectLabel(rule),function() A:Play(b.fx,rule,item) end,
            rule.trigger=="soon" and (L.soon.." "..item.seconds) or L[rule.trigger],rule,
            function() openEditor(b,j) end,function() if A:BeginChange() then A:Rule(item,j) f:Refresh() end end)
    end
    if count>0 then W.divider(m) end
    if not item.team or count==0 then
        local label=count==0 and L.newAlert or L.addAlert.." ("..count.."/3)"
        local add=option(m,label,count<3 and function() openEditor(b) end or nil)
        add.add:Show()
        at(add.label,add,26,1,182)
    end
    if count>1 then option(m,L.clear,function() if A:BeginChange() then item.rules={} save() end end) end
    W.divider(m)
    if b.cat<=4 then
        option(m,L.displayRule.."  "..(L.views[item.view] or L.followGroup),function()
            displayMenu(f,b,b.cat,item.view,function(mode)
                if mode==item.view or not A:BeginChange() then return end
                local tracked=A:Track(item)
                tracked.view=mode
                if A.states[tracked] then A:SaveDisplay() else A:Save() end
                f:Refresh()
            end,true)
        end)
    end
    for _,v in ipairs(cats[f.tab]) do
        local c=v
        if c~=b.cat and A:CanPlace(item,c) then
            local hide=c==6 or c==8 or c==10
            option(m,hide and L.none or L.assign.." "..titles[c],function() move(item,c) end)
        end
    end
    if A:CanRemove(item) then
        option(m,L.remove,function()
            if A:Untrack(item) then f:Refresh() end
        end)
    end
end
local function cancelDrag()
    if f.dragCell then
        f.dragCell:SetAlpha(1)
        for _,h in pairs(f.headers) do h.help:EnableMouse(true) end
    end
    f.drag,f.dragCell=nil,nil
    f.marker:Hide()
    f.ghost:Hide()
    f.catch:Hide()
    f:SetScript("OnUpdate",nil)
end
local function hit()
    for _,b in ipairs(f.cells) do if b.item and b:IsVisible() and MouseIsOver(b) then return b end end
    for _,h in pairs(f.headers) do
        if h:IsVisible() and (MouseIsOver(h) or (h.slot:IsVisible() and MouseIsOver(h.slot)) or (h.pad and h.pad:IsVisible() and MouseIsOver(h.pad))) then return h end
    end
    if not MouseIsOver(f.scroll) then return end
    local x,y=GetCursorPosition()
    local scale=f.content:GetEffectiveScale()
    x,y=x/scale,y/scale
    local best,dy,dx
    for _,b in ipairs(f.cells) do
        if b.item and b:IsVisible() then
            local cx,cy=b:GetCenter()
            if cx and cy then
                local v,h=math.abs(y-cy),math.abs(x-cx)
                if v<=26 and (not dy or v<dy or (v==dy and h<dx)) then
                    best,dy,dx=b,v,h
                end
            end
        end
    end
    return best
end
local function trailing(b)
    if not b.item or not GetCursorPosition then return end
    local x,y=GetCursorPosition()
    local cx,cy=b:GetCenter()
    if not cx or not cy or not x or not y then return end
    if b.cat==4 then return y<cy*b:GetEffectiveScale() end
    return x>cx*b:GetEffectiveScale()
end
local function track()
    local x,y=GetCursorPosition()
    local s=f:GetEffectiveScale()
    f.ghost:ClearAllPoints()
    f.ghost:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x/s+14,y/s-14)
    local b=hit()
    if b and b~=f.dragCell then
        local ok=A:CanPlace(f.drag,b.cat)
        local horizontal=b.cat==4 or not b.item
        local after=trailing(b)
        local dx=after and b:GetWidth()+3 or -5
        local dy=after and b:GetHeight()+4 or -5
        at(f.marker,b,horizontal and 0 or dx,horizontal and dy or -3,horizontal and b:GetWidth() or 3,horizontal and 3 or 44)
        f.marker:SetTexture(1,ok and .87 or .08,ok and .34 or .08,1)
        f.marker:Show()
    else f.marker:Hide() end
end
local function pickup(b)
    W.dismiss(f)
    cancelDrag()
    -- The entire heading remains a drop target while an icon is held.
    for _,h in pairs(f.headers) do
        T.CloseHelp(h.help)
        h.help:EnableMouse(false)
    end
    f.drag,f.dragCell=b.item,b
    b:SetAlpha(.42)
    f.ghost.icon:SetTexture(activeIcon(b.item))
    f.ghost:Show()
    f.catch:Show()
    f:SetScript("OnUpdate",track)
end
local function drop(b)
    local item=f.drag
    cancelDrag()
    if not b or not item or item==b.item then return end
    if not A:CanPlace(item,b.cat) then if PlaySound then PlaySound("igQuestFailed") end return end
    local before=b.item
    if trailing(b) then
        local nextCell=f.cells[b.slotIndex+1]
        before=nextCell and nextCell.cat==b.cat and nextCell.item or nil
    end
    move(item,b.cat,before)
end
local function cell(i)
    local b=W.button(f.content,0,0,38,38)
    f.cells[i]=b
    b.slotIndex=i
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function() f.scroll:GetScript("OnMouseWheel")() end)
    b.fx=W.frame(b,0,0,38,38)
    A:FitIcon(b,b.fx,b.fx,38)
    b.mark=W.frame(b,2,22,34,14)
    W.fill(b.mark,0,0,0,.7)
    b.eye=W.badge(b.mark,true,11,1,12)
    b.sound=W.badge(b.mark,false,11,1,12)
    b.dim=b:CreateTexture(nil,"BACKGROUND")
    b.dim:SetTexture(0,0,0,.8)
    b.dim:SetPoint("CENTER",b.fx,"CENTER",0,0)
    b.dim:SetWidth(32) b.dim:SetHeight(32)
    b:SetScript("OnEnter",function()
        if not f.drag then
            local item=displayItem(b.item)
            local kind=L[b.item.kind]
            if b.item.kind=="item" and item.id then kind=kind.."  #"..item.id end
            T.ShowPanelTip(b,"ANCHOR_RIGHT",item.name,kind)
        end
    end)
    b:SetScript("OnLeave",T.LeavePanelTip)
    b:SetScript("OnClick",function()
        if arg1=="RightButton" then
            if f.drag then cancelDrag() else context(b) end
        elseif f.drag then drop(b) else pickup(b) end
    end)
    b:SetScript("OnDragStart",function() pickup(b) end)
    b:SetScript("OnDragStop",function() drop(hit()) end)
    b:SetScript("OnReceiveDrag",function() drop(b) end)
    DFUI.GuardPanelPress(b,function() return b.item,b.cat end)
    return b
end
local function fitBarCell(b)
    local g=A.db.groups[4]
    -- The settings list has fixed 38-unit cells. The HUD shows the full size.
    local h=math.min(34,g.barHeight or 19)
    local top=(37-h)/2
    at(b.fill,b,43,top,274,h)
    b.fill:SetVertexColor(A:BarRGB(g))
    A:FitBarBackground(b.bar,b,41,top,282,h)
end
local function paintCell(b,v,x,y)
    local item=v.item
    b.item,b.cat=item,v.cat
    local bar=b.cat==4
    at(b,f.content,x,y,bar and 317 or 38,38)
    tint(b,not v.known)
    if bar and not b.bar then
        b.bar=W.art(b,"barbg",41,9,282,19,"BACKGROUND")
        b.fill=W.art(b,"bar",43,9,274,19)
        b.name=W.text(b,48,9,248,19,"",false,12)
    end
    if b.bar then
        show(b.bar,bar) show(b.fill,bar) show(b.name,bar)
        if bar then fitBarCell(b) W.set(b.name,item.name) end
    end
    local visual,sound
    for _,r in ipairs(item.rules) do if W.isVisual(r) then visual=true else sound=true end end
    show(b.mark,visual or sound)
    show(b.eye,visual) show(b.sound,sound)
    at(b.eye,b.mark,sound and 4 or 11,1)
    at(b.sound,b.mark,visual and 18 or 11,1)
    b:Show()
end
local function makeHeader(c)
    local h=W.button(f.content,0,0,344,22,function()
        if f.drag then drop(f.headers[c]) return end
        f.fold[c]=not f.fold[c]
        f:Refresh()
    end,nil,true)
    h.cat=c
    h:EnableMouseWheel(true)
    h:SetScript("OnMouseWheel",function() f.scroll:GetScript("OnMouseWheel")() end)
    W.art(h,"left",0,-2,12,26)
    W.art(h,"mid",12,-2,304,26)
    h.plus=W.art(h,"plus",316,-2,28,26)
    h.minus=W.art(h,"minus",316,-2,28,26)
    local function light(key,x,w)
        local t=W.art(h,key,x,-2,w,26,"HIGHLIGHT")
        t:SetBlendMode("ADD")
        t:SetVertexColor(1,.8,.4)
        t:SetAlpha(.62)
        return t
    end
    light("left",0,12) light("mid",12,304)
    h.plusGlow=light("plus",316,28)
    h.minusGlow=light("minus",316,28)
    local title=W.text(h,9,0,277,22,titles[c],true)
    local width=title:GetStringWidth()
    local x=math.min(290,math.ceil(width and width>0 and width or 277)+13)
    h.help=T.HelpButton(h,titles[c],L.sectionHelp[c],"info")
    at(h.help,h,x,1,20,20)
    h.help:EnableMouseWheel(true)
    h.help:SetScript("OnMouseWheel",h:GetScript("OnMouseWheel"))
    h.help:SetScript("OnReceiveDrag",function() drop(h) end)
    h.slot=W.button(f.content,0,0,38,38,function() if f.drag then drop(h) end end)
    h.slot:Hide()
    W.skin(h.slot)
    h.slot:SetScript("OnReceiveDrag",function() drop(h) end)
    if c==5 or c==7 then
        h.empty={W.art(f.content,"empty",0,0,38,38),W.art(f.content,"empty",0,0,38,38)}
        h.empty[1]:Hide() h.empty[2]:Hide()
        h.pad=CreateFrame("Button",nil,f.content)
        h.pad:Hide()
        h.pad:SetHeight(38)
        h.pad:SetScript("OnReceiveDrag",function() drop(h) end)
        h.pad:SetScript("OnClick",function() if f.drag then drop(h) end end)
    end
    f.headers[c]=h
    return h
end
local function scroll(offset)
    f.offset=math.min(f.maxOffset,math.max(0,math.floor(offset)))
    f.scroll:SetVerticalScroll(f.offset)
    f.sb.UpdateThumb(f.offset,f.maxOffset,508,f.maxOffset+508)
end
local function refresh()
    cancelDrag()
    for _,b in ipairs(f.cells) do
        b.item=nil
        A:StopVisuals(b.fx)
        b:Hide()
    end
    for _,h in pairs(f.headers) do
        h:Hide() h.slot:Hide()
        if h.empty then h.empty[1]:Hide() h.empty[2]:Hide() h.pad:Hide() end
    end
    local sections=A:Categories()
    local y,i=0,0
    for _,c in ipairs(cats[f.tab]) do
        local h=f.headers[c] or makeHeader(c)
        at(h,f.content,0,y)
        show(h.plus,f.fold[c]) show(h.minus,not f.fold[c])
        show(h.plusGlow,f.fold[c]) show(h.minusGlow,not f.fold[c])
        h:Show()
        y=y+22
        if not f.fold[c] then
            y=y+15
            local stride,step=7,46
            if c==4 then stride,step=1,48 end
            local count=n(sections[c])
            if h.empty then
                if count<2 then
                    at(h.pad,f.content,13+count*46,y,38+(1-count)*46)
                    h.pad:Show()
                end
                for pos=1,2-count do
                    at(h.empty[pos],f.content,13+(count+pos-1)*46,y)
                    h.empty[pos]:Show()
                end
            elseif count==0 then
                at(h.slot,f.content,13,y,c==4 and 317 or 38)
                h.slot:Show()
            end
            for j,v in ipairs(sections[c]) do
                i=i+1
                paintCell(f.cells[i] or cell(i),v,13+math.mod(j-1,stride)*46,y+math.floor((j-1)/stride)*step)
            end
            y=y+38+math.floor(math.max(0,count-1)/stride)*step
        end
        y=y+18
    end
    f.maxOffset=math.max(0,y-18-508)
    f.content:SetHeight(508+f.maxOffset)
    scroll(f.offset)
    for j,b in ipairs(f.tabs) do
        show(b.selected,j==f.tab)
        local enabled=j~=3 or A.teams>=2
        show(b.hover,enabled and j~=f.tab)
        b.tip=enabled and b.title or L.need
        tint(b,not enabled)
    end
    local class=UnitClass("player")
    f.undo:SetEnabledDF(A.restoreCode~=A:LayoutSignature())
    local status=A.db.enabled and L.on or L.off
    f.gear.tip=L.options.."  ("..status..")"
    f.manager.tip=L.manager.."  ("..status..")"
    show(f.manager.tick,A.db.enabled)
    W.set(f.manager.label,status)
    f.manager.label:SetTextColor(unpack(A.db.enabled and DFUI.Typography.green or DFUI.Typography.red))
    W.set(f.layout.label,(A.db.layout and A.db.layout~="") and A.db.layout or class)
    filter()
end

local function tab(i)
    A:ReadCatalog()
    if i==3 and A.teams<2 then return end
    W.dismiss(f)
    f.offset,f.tab=0,i
    f:Refresh()
end
local function confirm(title,fn)
    W.prompt(f,title.." ?",0,function() fn() return true end)
end
local function layouts()
    W.dismiss(f)
    local m=W.menu(f,f.layout,f.layout:GetWidth(),"BOTTOMLEFT","TOPLEFT")
    local db=A.db
    local current=db.layout or ""
    local class=UnitClass("player")
    local function selectLayout(name)
        choice(m,current==name,name=="" and class or name,function()
            W.dismiss(f)
            if A:Switch(name) then f:Refresh() end
        end)
    end
    selectLayout("")
    local keys={}
    for name in pairs(db.layouts or {}) do if name~="" then table.insert(keys,name) end end
    if current~="" then table.insert(keys,current) end
    table.sort(keys)
    for _,name in ipairs(keys) do selectLayout(name) end
    W.divider(m)
    for _,v in ipairs({"new","copy","rename","import"}) do
        local op=v
        if (op=="rename" and current~="") or (op~="rename" and n(keys)<A.maxLayouts) then
            option(m,L[op],function()
                W.prompt(f,L[op],op=="import" and 2 or 1,function(name,code)
                    local snapshot
                    if op=="import" then
                        local skipped
                        snapshot,skipped=A:ImportLayout(code)
                        if not snapshot then return end
                        if skipped and skipped>0 then DEFAULT_CHAT_FRAME:AddMessage(L.skipped.." "..skipped) end
                    end
                    if A:LayoutName(name,op,snapshot) then f:Refresh() return true end
                end)
            end)
        end
    end
    option(m,L.export.." · DFUI",current~="" and function() W.prompt(f,L.export,1,nil,A:ExportLayout()) end or nil)
    option(m,L.export.." · "..L.forever,current~="" and function()
        local code,skipped=A:ExportForever()
        if not code then return end
        W.prompt(f,L.export.." · "..L.forever..(skipped>0 and ("  "..L.skipped.." "..skipped) or ""),1,nil,code)
    end or nil)
    if current~="" then
        option(m,L.delete,function()
            confirm(L.delete.." "..current,function()
                if A:Switch("") then db.layouts[current]=nil save() end
            end)
        end)
    end
end
local function exact(kind)
    W.prompt(f,L.exact.." - "..L[kind],1,function(value)
        local name=string.gsub(value or "","^%s*(.-)%s*$","%1")
        if name=="" or string.find(name,"[|%c;~]") then return end
        if kind=="item" or kind=="spell" then
            local match
            for _,src in ipairs(A:Sources(kind)) do
                if src.name==name or src.id==name then
                    if match then return end
                    match=src
                end
            end
            if not match or not A:BeginChange() then return end
            A:Seed()
            local _,item=A:Find(match)
            if not item then item=A:Add(match,2) end
            if not item then return end
            item.hidden=false
            f.fold[item.group]=nil
            A:ReadCatalog()
            save()
            return true
        end
        if not A:BeginChange() then return end
        A:Seed()
        local item=A:Add({name=name,kind=kind},3)
        if not item then return end
        item.hidden=false
        f.tab=2
        f.fold[item.group]=nil
        save()
        return true
    end)
end
-- A UIParent child stays out of the minimap collector. Follow the minimap
-- until explicitly moved. The HUD owns a saved anchor. Older characters
-- without one retain their original centre relative to UIParent.
local watchID="DFUISkillAlertButton"
local function watchEditor()
    local e=DFUI.Interaction and DFUI.Interaction.editor
    if e and e.save and DFUI_FRAMEPOS then return e end
end
local function positionShortcut(b)
    local saved=watchEditor() and DFUI_FRAMEPOS[watchID]
    if saved and DFUI:ApplyFramePos(b,saved) then return end
    b:ClearAllPoints()
    local p=A.db.shortcutPos
    if p then
        b:SetPoint("CENTER",UIParent,"BOTTOMLEFT",p.x*UIParent:GetWidth(),p.y*UIParent:GetHeight())
    elseif Minimap then
        b:SetPoint("CENTER",Minimap,"BOTTOMLEFT",-17,29)
    else
        b:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-205,-162)
    end
end
function A:ResetShortcut()
    local editor=watchEditor()
    if editor then
        local lib=editor:CurrentLibrary()
        local b=self.shortcut
        if b and editor.appliedSizes and editor.appliedSizes[b] then
            b:SetScale(editor.appliedSizes[b].base)
            editor.appliedSizes[b]=nil
        end
        DFUI_FRAMEPOS[watchID]=nil
        if type(lib.positions)=="table" then lib.positions[watchID]=nil end
        if type(lib.meta)=="table" and type(lib.meta.links)=="table" then lib.meta.links[watchID]=nil end
        if type(lib.hudScales)=="table" then lib.hudScales[watchID]=nil end
    end
    self.db.shortcutPos,self.db.hideShortcut=nil,nil
    self:Store()
    self:RefreshShortcut()
end
local function shortcutTip(b)
    T.ShowPanelTip(b,"ANCHOR_LEFT",L.title.." · "..(A.db.enabled and L.on or L.off),L.shortcutUse,L.shortcutDrag)
end
function A:ToggleShortcut()
    if not self.db or self.moving or (DFUI.Interaction and DFUI.Interaction.mode) then return end
    if f and f:IsShown() then cancelDrag() W.dismiss(f) end
    self:SetEnabled(not self.db.enabled)
    if f and f:IsShown() then f:Refresh() end
    if self.options and self.options:IsShown() then self.options:Refresh() end
end
function A:RefreshShortcut()
    local b=self.shortcut
    local created=not b
    if not b then
        b=CreateFrame("Button",watchID,UIParent)
        self.shortcut=b
        b:SetWidth(32) b:SetHeight(32)
        b:SetFrameStrata("MEDIUM")
        b:SetClampedToScreen(true)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:RegisterForDrag("LeftButton")
        b:RegisterEvent("PLAYER_REGEN_DISABLED")
        b:RegisterEvent("PLAYER_REGEN_ENABLED")
        b:SetScript("OnEvent",function()
            if not A.db.watchCombat or A.db.hideShortcut then return end
            show(b,event=="PLAYER_REGEN_ENABLED")
        end)
        -- Keep the clock's own bevel, crown and native 117:128 aspect.
        local height=40
        local width=height*117/128
        local x,y=(b:GetWidth()-width)/2,(b:GetHeight()-height)/2
        b.icon=W.art(b,"watch",x,y,width,height)
        b.tick=W.art(b,"watch",x,y,width,height,"HIGHLIGHT")
        b.tick:SetBlendMode("ADD")
        b.tick:SetAlpha(.26)
        b:SetScript("OnEnter",function() shortcutTip(b) end)
        b:SetScript("OnLeave",T.LeavePanelTip)
        -- Consume a stray drag without moving the watch or toggling alerts.
        b:SetScript("OnMouseDown",function() b.moved=nil end)
        b:SetScript("OnDragStart",function() b.moved=true T.LeavePanelTip() end)
        b:SetScript("OnClick",function()
            if b.moved or A.moving or (DFUI.Interaction and DFUI.Interaction.mode) then return end
            if arg1=="RightButton" then A:Open() return end
            A:ToggleShortcut()
            if GameTooltip then shortcutTip(b) end
        end)
    end
    local editor=watchEditor()
    local editing=editor and DFUI.Interaction.mode==editor and editor.byId and editor.byId[watchID]
    local saved=editor and DFUI_FRAMEPOS[watchID]
    if not editing and (created or not saved) then positionShortcut(b) end
    if b.icon.SetDesaturated then b.icon:SetDesaturated(not self.db.enabled) end
    local value=self.db.enabled and 1 or .68
    b.icon:SetVertexColor(value,value,value)
    show(b.tick,self.db.enabled)
    show(b,not self.db.hideShortcut and not (self.db.watchCombat and UnitAffectingCombat("player")))
    -- Only a late first creation may have missed the editor's login pass.
    if created and saved and not editing then editor:ReplayLayout() end
end
local function options()
    W.dismiss(f)
    local m=W.menu(f,f.gear,246,"TOPRIGHT","BOTTOMRIGHT")
    choice(m,A.db.showUnknown~=false,L.unknown,function()
        A.db.showUnknown=A.db.showUnknown==false
        A:Store()
        f:Refresh()
    end)
    option(m,L.reset,function()
        confirm(L.reset,function()
            if not A:BeginChange() then return end
            local d=A:Defaults()
            A.db.groups,A.db.items,A.db.seeded=d.groups,d.items,nil
            A:Seed()
            save()
        end)
    end)
    option(m,L.options,function() A:Options() end)
    option(m,L.edit,function() A:Move(true) end)
    W.divider(m)
    choice(m,A.db.enabled,L.manager,function()
        setManager(not A.db.enabled)
    end)
    if f.tab~=3 then
        W.divider(m)
        local kinds=f.tab==2 and {"buff","debuff","target"} or {"spell","item"}
        for _,v in ipairs(kinds) do
            local k=v
            option(m,L.exact.." - "..L[k],function() exact(k) end)
        end
    end
    W.divider(m)
    choice(m,A.db.watchCombat,L.watchCombat,function()
        A.db.watchCombat=not A.db.watchCombat
        A:Store()
        A:RefreshShortcut()
    end)
    choice(m,not A.db.hideShortcut,L.shortcut,function()
        A.db.hideShortcut=not A.db.hideShortcut
        A:Store()
        A:RefreshShortcut()
    end)
    option(m,L.shortcutReset,function()
        A:ResetShortcut()
    end)
end
local function create()
    f=DFUI.CreatePaperDollFrame("DFUISkillAlerts",UIParent,399,609,1)
    A.panel=f
    f:Hide()
    DFUI.SetWindowLayer(f)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetToplevel(true)
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",16,-math.min(116,math.max(18,UIParent:GetHeight()-635)))
    f.Refresh=refresh
    f.tab,f.offset,f.cells,f.headers,f.fold,f.tabs=1,0,{},{},{},{}
    local title=f:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(f,title,nil,{font=T.GUIFont()})
    title:SetText(L.settings)
    local _,class=UnitClass("player")
    if DFUI.PortraitCoords and DFUI.PortraitCoords[class] then
        f.portrait:SetTexture(DFUI:GetInfoOrCons("tex").."ui\\UI-Classes-Circles.tga")
        f.portrait:SetTexCoord(unpack(DFUI.PortraitCoords[class]))
    elseif SetPortraitTexture then SetPortraitTexture(f.portrait,"player") end
    W.close(f,function() f:Hide() end)
    f.search=W.frame(f,72,30,290,30,"EditBox")
    f.search:SetAutoFocus(false)
    f.search:SetMaxLetters(80)
    DFUI.StylePanelSearch(f.search,math.min(15,T.ScaledSize(13)),T.GUIFont())
    f.search.hint:SetText(L.search)
    f.search:SetScript("OnTextChanged",filter)
    f.search.clearButton:SetScript("OnClick",function() f.search:SetText("") filter() end)
    f.search:SetScript("OnEscapePressed",function() f.search:ClearFocus() end)
    f.search:SetScript("OnEnterPressed",function() f.search:ClearFocus() end)
    f.gear=W.button(f,367,33,23,23,options,L.options)
    W.art(f.gear,"gear",0,0,23,23)
    local labels={L.spell,L.icons,L.team}
    -- The 110 x 120 side tab includes its right shadow. Align to the
    -- selected rim (1..94, 15..105), not the middle of the texture.
    local size,step,glyph=42,45,26
    local unit=size/110
    local centerX,centerY=47.5*unit,size/2
    local artY=centerY-60*unit
    -- The hover atlas has a slightly larger rim (0..95, 13..107).
    local hx,hy=unit*93/95,unit*90/94
    -- Visible centres of the three glyphs in their 64 x 64 cells.
    local centers={{31.7,32.4},{32.9,31.8},{32.5,33.7}}
    for j,k in ipairs({"spells","auras","team"}) do
        local i=j
        local b=W.button(f,399,28+(i-1)*step,size,size,function() tab(i) end,labels[i],true)
        b.plate=W.art(b,"tab",0,artY,size,120*unit,"BACKGROUND")
        b.selected=W.art(b,"selected",0,artY,size,120*unit,"BORDER")
        b.selected:SetAlpha(.9)
        b.hover=W.art(b,"tabHover",centerX-47.5*hx,centerY-60*hy,110*hx,120*hy,"HIGHLIGHT")
        local c=centers[i]
        b.icon=W.art(b,k,centerX-c[1]*glyph/64,centerY-c[2]*glyph/64,glyph,glyph)
        b.title=labels[i]
        f.tabs[i]=b
    end
    f.inset=DFUI.CreateRetailInset(f,{anchors={6,-60,-7,26}})
    f.inset:Show()
    f.scroll=W.frame(f,17,72,352,508,"ScrollFrame")
    f.scroll:SetFrameLevel(f.inset:GetFrameLevel()+2)
    f.content=CreateFrame("Frame",nil,f.scroll)
    f.content:SetWidth(352) f.content:SetHeight(508)
    f.scroll:SetScrollChild(f.content)
    f.scroll:EnableMouseWheel(true)
    f.scroll:SetScript("OnMouseWheel",function() scroll(f.offset-arg1*46) end)
    f.sb=DFUI.CreateMinimalScrollbar(f,f.scroll,{width=17,slim=true,arrowH=9,arrowTopPad=0,arrowBotPad=0,
        onScrollDelta=function(delta) scroll(f.offset+46*delta) end,
        onScrollAbs=function(v) scroll(v*f.maxOffset) end})
    f.marker=f.content:CreateTexture(nil,"OVERLAY")
    f.marker:Hide()
    -- Classic has no GLOBAL_MOUSE_UP. Catch clicks outside the cells only
    -- while carrying an item. The scroll child and header buttons stay above it.
    f.catch=CreateFrame("Button",nil,f)
    f.catch:SetFrameLevel(f:GetFrameLevel())
    f.catch:SetAllPoints(UIParent)
    f.catch:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.catch:SetScript("OnClick",function()
        if arg1=="RightButton" then cancelDrag() else drop(hit()) end
    end)
    f.catch:Hide()
    f.ghost=W.frame(f,0,0,38,38)
    f.ghost:SetFrameLevel(f:GetFrameLevel()+30)
    f.ghost:SetAlpha(.8)
    f.ghost.icon=W.art(f.ghost,nil,0,0,38,38)
    f.ghost:Hide()
    f.layout=W.dropdown(f,7,581,210,"",layouts)
    f.manager=W.button(f,226,581,96,25,function()
        if f.drag then cancelDrag() return end
        setManager(not A.db.enabled)
    end,L.manager,true)
    local check=W.frame(f.manager,0,2,21,21)
    W.skin(check)
    f.manager.tick=W.art(check,nil,-1,-1,23,23)
    local hi=W.art(f.manager,nil,2,4,17,17,"HIGHLIGHT")
    hi:SetTexture(1,.82,.32,.18)
    f.manager.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    f.manager.label=W.text(f.manager,25,1,70,23,"",false,13)
    f.undo=W.red(f,324,582.5,68,L.restore,function()
        if not f.undo.dfDisabled then confirm(L.restore,function() A:Revert() f:Refresh() end) end
    end)
    f:SetScript("OnHide",function()
        cancelDrag()
        W.dismiss(f)
        f.search:ClearFocus()
        f:UnregisterAllEvents()
        A.restore,A.restoreCode,A.autoLayout=nil,nil,nil
        if A.running then A:Render(GetTime()) end
    end)
    DFUI.SetPanelDrag(f)
    f:SetScript("OnEvent",function()
        if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then f:Hide() return end
        if event=="DISPLAY_SIZE_CHANGED" then
            for _,b in ipairs(f.cells) do
                if b.item and b.cat==4 then fitBarCell(b) end
            end
            return
        end
        if f.drag or (f.menu and f.menu.cover:IsShown()) or (f.prompt and f.prompt:IsShown()) then return end
        if event=="UNIT_INVENTORY_CHANGED" and arg1~="player" then return end
        if event=="PLAYER_TARGET_CHANGED" and f.tab~=2 then return end
        A:ReadCatalog()
        if f.tab==3 and A.teams<2 then tab(1) else f:Refresh() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"DFUISkillAlerts") end
end
function A:Open()
    if DFUI.Interaction and DFUI.Interaction.mode then return end
    if self.moving then self:Move(false) end
    if f and f:IsShown() then f:Hide() return end
    if UnitAffectingCombat("player") then DEFAULT_CHAT_FRAME:AddMessage(L.locked) return end
    if self.options then self.options:Hide() end
    if not f then create() end
    f:SetScale(math.min(1,UIParent:GetWidth()/810,UIParent:GetHeight()/647))
    self:ReadCatalog()
    if self.db.enabled and self:SyncLearned(self.pool) then self:Reset() end
    if f.tab==3 and self.teams<2 then f.tab=1 end
    self:Checkpoint()
    f.search:SetText("")
    f.offset=0
    f:Refresh()
    for _,ev in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD","SPELLS_CHANGED","BAG_UPDATE","UNIT_INVENTORY_CHANGED","PLAYER_TARGET_CHANGED","DISPLAY_SIZE_CHANGED"}) do
        f:RegisterEvent(ev)
    end
    f:Show()
    if self.running then self:Render(GetTime()) end
end
local function dialog(title,w,h,name)
    local p=DFUI.CreatePaperDollFrame(name,UIParent,w,h,2)
    p:Hide()
    DFUI.SetWindowLayer(p)
    p:SetFrameStrata("FULLSCREEN_DIALOG")
    p:SetClampedToScreen(true) p:SetMovable(true) p:EnableMouse(true)
    p:SetPoint("TOP",UIParent,"TOP",0,-70)
    local label=p:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(p,label,nil,{font=T.GUIFont()})
    label:SetText(title)
    W.close(p,function() p:Hide() end)
    p:SetScript("OnEvent",function() p:Hide() end)
    if UISpecialFrames then table.insert(UISpecialFrames,name) end
    return p
end
function A:Options()
    if UnitAffectingCombat("player") then DEFAULT_CHAT_FRAME:AddMessage(L.locked) return end
    if f then f:Hide() end
    local p=self.options
    if not p then
        p=dialog(L.manager,300,161,"DFUISkillOptions")
        self.options=p
        p.switch=W.button(p,23,38,254,26,function()
            A:SetEnabled(not A.db.enabled)
            p:Refresh()
        end)
        W.text(p.switch,5,0,211,26,L.manager,true,14)
        p.check=W.frame(p.switch,224,0,26,26)
        W.skin(p.check)
        p.tick=W.art(p.check,nil,-3,-3,32,32)
        p.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        p.move=W.red(p,28,78,244,L.edit,function() A:Move(true) end)
        p.open=W.red(p,28,114,244,L.advanced,function() p:Hide() A:Open() end)
        function p:Refresh()
            show(self.tick,A.db.enabled)
            self.move:SetEnabledDF(A.db.enabled)
            self.open:SetEnabledDF(A.db.enabled)
        end
        p:SetScript("OnHide",function() p:UnregisterAllEvents() end)
    end
    if not p.draggable then DFUI.SetPanelDrag(p) p.draggable=true end
    p:Refresh()
    p:RegisterEvent("PLAYER_REGEN_DISABLED") p:RegisterEvent("PLAYER_LEAVING_WORLD")
    p:Show()
end
-- Shortcuts only edit the visibility fields of the current draft.
local function preset(focus)
    if not A.customGroups then A.customGroups=DFUI.Tweaks.Clone(A.preview) end
    for i,g in ipairs(A.preview) do
        local values=A.customGroups[i]
        if focus~=nil then
            values={view=1,inactive=true}
            if focus and i==1 then values.view,values.delay,values.pop=2,5,true end
            if focus and i==2 then values.view=4 end
        end
        for _,key in ipairs({"view","delay","idle","mount","pop","inactive"}) do g[key]=values[key] end
    end
    if focus==nil then A.customGroups=nil end
end
local function colorByte(v)
    return math.floor(math.max(0,math.min(1,v))*255+.5)
end
local function pickBarColor(p)
    local picker=ColorPickerFrame
    if not picker or picker:IsShown() then return end
    local g=A.preview[4]
    local original=g.barColor
    local strata,level=picker:GetFrameStrata(),picker:GetFrameLevel()
    local ready,update
    local function finish()
        ready=false
        p.closeColor=nil
        if picker.func~=update then return end
        if picker:IsShown() then HideUIPanel(picker) end
        picker.func,picker.cancelFunc=nil,nil
        picker:SetFrameStrata(strata)
        picker:SetFrameLevel(level)
    end
    local function current()
        return ready and picker.func==update and A.preview and A.preview[4]==g
    end
    -- Octo invokes the OK or Cancel callback after hiding the picker.
    update=function()
        if not current() then return end
        local r,gc,b=picker:GetColorRGB()
        g.barColor=colorByte(r)*65536+colorByte(gc)*256+colorByte(b)
        if not picker:IsShown() then finish() end
        p:Refresh()
    end
    p.closeColor=finish
    picker.hasOpacity,picker.opacityFunc=nil,nil
    picker.func=update
    picker.cancelFunc=function()
        if not current() then return end
        g.barColor=original
        finish()
        p:Refresh()
    end
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:SetFrameLevel(p:GetFrameLevel()+60)
    picker:SetColorRGB(A:BarRGB(g))
    ShowUIPanel(picker)
    ready=true
end
local function editMode()
    local p=dialog(L.edit,390,334,"DFUISkillEditMode")
    p.clock=CreateFrame("Frame",nil,p)
    p.clock:SetWidth(1) p.clock:SetHeight(1) p.clock:SetPoint("CENTER",p,"CENTER",0,0)
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",36,-80)
    p.id=1
    p.controls={}
    local function refreshEdit()
        local g=A.preview[p.id]
        W.set(p.selector.label,L.groups[p.id])
        local extra=p.expanded
        local bars=extra and p.id==4
        if not bars and p.closeColor then p.closeColor() end
        local y=extra and (bars and 506 or 398) or 255
        p:SetHeight(y+79)
        p.more:SetLabel(extra and L.lessDisplay or L.moreDisplay,math.min(16,T.ScaledSize(13)))
        W.set(p.preview.label,(A.simCombat or A.simEnd) and L.stopSim or L.preview)
        show(p.preset,extra)
        show(p.reset,extra)
        show(p.autoHeight,bars)
        show(p.defaultColor,bars)
        show(p.barColor,bars)
        if bars then p.barColor.swatch:SetTexture(A:BarRGB(g)) end
        at(p.reset,p,20,y-34)
        at(p.legend,p,20,y)
        at(p.cancel,p,20,y+32)
        at(p.save,p,200,y+32)
        W.set(p.legend,A.simCombat and L.simCombat or A.simEnd and L.simCooldown or L.dimHelp)
        for k,b in pairs(p.controls) do
            local v=g[k]
            if k=="view" then v=L.views[v]
            elseif k=="vertical" then v=v and L.vertical or L.horizontal
            elseif k=="content" then v=({L.icon.." + "..L.name,L.icon,L.name})[v or 1]
            elseif k=="width" then v=g.width or g.size+190
            elseif k=="barHeight" then v=v or L.auto
            elseif k=="delay" then v=v or 0
            elseif k=="idle" then v=v or 100
            elseif type(v)~="number" then v=v and L.on or L.off end
            W.set(b.label,(k=="view" or k=="vertical") and v or (L[k].."  "..v))
            local advanced=k=="reverse" or k=="mount" or k=="tooltip" or k=="idle" or k=="delay"
            if k=="width" or k=="content" or k=="barHeight" then show(b,bars)
            elseif k=="inactive" then show(b,p.id>2)
            elseif k=="pop" then show(b,p.id<=2)
            else show(b,not advanced or extra) end
        end
        A:Render(GetTime())
        if A.owner then A.owner:Status() end
    end
    p.Refresh=refreshEdit
    p.selector=W.dropdown(p,20,40,350,"",function()
        local m=W.menu(p,p.selector,350)
        for i,title in ipairs(L.groups) do
            local id=i
            choice(m,id==p.id,title,function() p.id=id refreshEdit() end)
        end
    end)
    local function numeric(k,x,y,min,max,step)
        local function change(sign)
            local g=A.preview[p.id]
            local base=k=="delay" and 0 or k=="idle" and 100 or g.size+190
            if k=="barHeight" then base=math.floor(A:BarHeight(g)+.5) end
            g[k]=math.max(min,math.min(max,(g[k] or base)+step*sign))
            refreshEdit()
        end
        local b=W.frame(p,x,y,171,28)
        b.minus=W.red(b,0,3,28,"-",function() change(-1) end)
        b.plus=W.red(b,143,3,28,"+",function() change(1) end)
        b.label=W.text(b,30,3,111,22,"",true)
        b.label:SetJustifyH("CENTER")
        p.controls[k]=b
    end
    numeric("size",20,77,22,72,2)
    numeric("gap",200,77,0,20,1)
    numeric("limit",20,111,1,18,1)
    numeric("alpha",20,179,20,100,5)
    numeric("width",20,363,120,440,10)
    numeric("barHeight",20,399,A.minBarHeight,A.maxBarHeight,1)
    p.barColor=W.button(p,200,399,171,28,function() pickBarColor(p) end)
    W.skin(p.barColor)
    p.barColor.label=W.text(p.barColor,9,3,126,22,L.barColor)
    p.barColor.swatch=W.art(p.barColor,nil,140,6,22,16)
    p.autoHeight=W.red(p,20,435,171,L.autoHeight,function()
        A.preview[4].barHeight=nil
        refreshEdit()
    end)
    p.defaultColor=W.red(p,200,435,171,L.defaultColor,function()
        if p.closeColor then p.closeColor() end
        A.preview[4].barColor=nil
        refreshEdit()
    end)
    numeric("delay",20,291,0,10,1)
    numeric("idle",200,291,20,100,5)
    local function toggle(k,x,y,count)
        p.controls[k]=W.dropdown(p,x,y,171,"",function()
            local g=A.preview[p.id]
            if count then g[k]=math.mod(g[k] or 1,count)+1 else g[k]=not g[k] end
            refreshEdit()
        end)
    end
    p.controls.view=W.dropdown(p,20,145,171,"",function()
        local g=A.preview[p.id]
        displayMenu(p,p.controls.view,p.id,g.view,function(mode)
            g.view=mode refreshEdit()
        end)
    end)
    toggle("vertical",200,111)
    toggle("timer",200,145)
    toggle("inactive",200,179) toggle("pop",200,179)
    p.more=W.red(p,20,218,171,L.moreDisplay,function()
        p.expanded=not p.expanded
        refreshEdit()
    end)
    p.preview=W.dropdown(p,200,217,171,L.preview,function()
        if A.simCombat or A.simEnd then
            A:StopSimulation()
            refreshEdit()
            return
        end
        local m=W.menu(p,p.preview,190)
        option(m,L.simCombat,function() A:Simulate("combat") end)
        option(m,L.simCooldown,function() A:Simulate("cooldown") end)
    end)
    toggle("mount",20,255) toggle("tooltip",200,255)
    toggle("reverse",20,327)
    toggle("content",200,363,3)
    p.preset=W.dropdown(p,200,327,171,L.preset,function()
        local m=W.menu(p,p.preset,200)
        option(m,L.classic,function() preset(false) refreshEdit() end)
        option(m,L.focusCombat,function() preset(true) refreshEdit() end)
        if A.customGroups then option(m,L.undoPreset,function() preset(nil) refreshEdit() end) end
    end)
    p.legend=W.text(p,20,255,350,22,L.dimHelp,true,12)
    p.legend:SetJustifyH("CENTER")
    p.reset=W.red(p,20,364,350,L.reset,function()
        if p.closeColor then p.closeColor() end
        A.preview[p.id]=A:Defaults().groups[p.id]
        refreshEdit()
    end)
    p.cancel=W.red(p,20,287,171,L.cancel,function() p:Hide() end)
    p.save=W.red(p,200,287,171,L.save,function()
        local owner=A.owner
        A:Move(false,true)
        if not owner then A:Open() end
    end)
    p:SetScript("OnHide",function()
        if p.closeColor then p.closeColor() end
        if p.menu then p.menu.cover:Hide() end
        if A.moving then A:Move(false) end
    end)
    DFUI.SetPanelDrag(p)
    return p
end
-- The manager owns a four-group session. The HUD opens the display
-- options as a child of its existing layout draft instead.
function A:Move(start,commit,owner,group)
    local ui=DFUI.Interaction
    if start and not owner then return ui:Open("skills",group or self.lastHUDGroup or 1) end
    if not start and ui.mode and ui.mode==ui.skills then return ui:Close(commit) end
    return self:EditDisplay(start,commit,owner,group)
end
function A:EditDisplay(start,commit,owner,group)
    if start then
        local ui=DFUI.Interaction
        if not owner and ui and ui.mode and ui.mode~=ui.skills then return end
        if self.moving or UnitAffectingCombat("player") then return end
        if f then f:Hide() end
        if self.options then self.options:Hide() end
        self.done=self.done or editMode()
        if group then self.done.id=group end
        self.owner=owner
        self.preview=DFUI.Tweaks.Clone(owner and owner.skillDraft or self.db.groups)
        self.done.expanded=false
        self.moving=true
        self.done:RegisterEvent("PLAYER_REGEN_DISABLED")
        self.done:RegisterEvent("PLAYER_LEAVING_WORLD")
        self.done:Show()
        self.done:Refresh()
    elseif self.moving then
        self:StopSimulation()
        self.customGroups=nil
        self.moving=nil
        self.done:Hide()
        self.done:UnregisterAllEvents()
        local parent=self.owner
        local groups=self.preview
        self.owner,self.preview=nil,nil
        if commit and parent then parent.skillDraft=groups
        elseif commit then self.db.groups=groups end
        if UnitAffectingCombat("player") then self.combat=true self.leftCombat,self.delayDue=nil,nil end
        if not self.running then self:Clear() end
        if not parent and commit then self:SaveDisplay()
        elseif self.running then self:Render(GetTime()) end
        if parent and DFUI.Interaction.mode==parent then
            if not self.running and self.hudOwner then self:Render(GetTime()) end
            if commit and parent.skillBefore then parent:Complete(parent.skillBefore)
            else parent:Refresh() end
        end
        if parent then parent.skillBefore=nil end
    end
end
