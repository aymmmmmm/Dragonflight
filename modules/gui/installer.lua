-- Lazy UI. Drafts never mutate the live profile.
local K,T,S=DFUI.Presets,DFUI.tools,DFUI.gui.SettingsSkin
local L=K.L
local clone=DFUI.Tweaks.Clone
local function at(f,parent,x,y,w,h)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetWidth(w) f:SetHeight(h)
    return f
end
local function label(parent,role,x,y,w,h)
    local f=at(T.CreateText(parent,role),parent,x,y,w,h)
    f:SetJustifyH("LEFT")
    return f
end
local function text(f,s,max)
    s=tostring(s or "")
    local width=f:GetWidth()
    local size=DFUI.Typography.Fit(s,width,T.GUIFont(),math.min(max or 17,T.ScaledSize(max and max>=19 and 20 or 14)),"",11)
    f:SetFont(T.GUIFont(),size,"")
    local shown=DFUI.TruncateToWidth(s,width,f)
    f.dfFullCaption,f.dfClipped=nil,nil
    if shown~=s then f.dfFullCaption,f.dfClipped=s,shown end
    if f.tipZone then
        f.tipZone.tip=f.dfFullCaption
        f.tipZone:EnableMouse(f.dfFullCaption and true or false)
    end
    f:SetText(shown)
end
local function button(p,x,y,w,primary,h)
    h=h or 32
    local b=at(T.CreateButton(p,"",w,h,true),p,x,y,w,h)
    S.Button(b,primary,true)
    b.text:SetWidth(w-14)
    return b
end
local function bind(b,title,fn)
    if not title then b:SetScript("OnClick",nil) b:Hide() return end
    text(b.text,title,16)
    b:SetScript("OnClick",fn)
    if fn then b:Enable() else b:Disable() end
    b:Show()
end
local function flag(v)
    if v then return L("开启") end
    return L("关闭")
end
local function value(v)
    if v==nil then return "–" end
    if type(v)=="boolean" then return flag(v) end
    if type(v)=="table" then
        if v.point or v.x then return string.format("%s %.1f, %.1f",v.point or "",v.ox or v.x,v.oy or v.y) end
        local t={}
        for _,n in ipairs(v) do table.insert(t,tostring(n)) end
        return table.concat(t,", ")
    end
    return string.gsub(tostring(K:Text(v)),"[|%c]"," ")
end

local V=DFUI.gui.PresetView
local Type=DFUI.Typography
local root=DFUI:GetInfoOrCons("tex")
local function tip(w)
    w:EnableMouse(true)
    w:SetScript("OnEnter",function()
        if not w.tip then return end
        GameTooltip:SetOwner(w,"ANCHOR_RIGHT")
        GameTooltip:SetText(w.tip,1,.86,.43,1,true)
        GameTooltip:Show()
    end)
    local function clear()
        if GameTooltip:IsOwned(w) then GameTooltip:Hide() end
    end
    w:SetScript("OnLeave",clear)
    local hide=w:GetScript("OnHide")
    w:SetScript("OnHide",function()
        clear()
        if hide then hide() end
    end)
end
local function fullCaption(s)
    local zone=CreateFrame("Frame",nil,s:GetParent())
    zone:SetAllPoints(s)
    tip(zone)
    s.tipZone=zone
end
local function centered(p,role,x,y,w,h)
    local s=label(p,role,x,y,w,h)
    s:SetJustifyH("CENTER")
    return s
end
local function image(parent,x,y,w,h,path,layer)
    local t=at(parent:CreateTexture(nil,layer or "ARTWORK"),parent,x,y,w,h)
    t:SetTexture(root..path)
    return t
end
local function overlay(parent,level)
    local shade=CreateFrame("Frame",nil,parent)
    shade:SetAllPoints(parent)
    shade:SetFrameLevel(parent:GetFrameLevel()+level)
    shade:EnableMouse(true)
    S.Background(shade,shade):SetVertexColor(.045,.038,.03,.94)
    shade:Hide()
    return shade
end
local function picker(f,which,list,choose)
    local p=f.picker
    local class=which=="class"
    text(p.title,class and L("选择职业") or L("选择场景"),20)
    for i,b in ipairs(p.items) do
        local id=list[i]
        if id then
            local col=math.mod(i-1,class and 3 or 2)
            local y=math.floor((i-1)/(class and 3 or 2))
            local width=class and 194 or 290
            at(b,p,20+col*width,56+y*(class and 64 or 86),width-6,56)
            local pad=class and 53 or 12
            at(b.text,b,pad,5,width-pad-14,46)
            b.text:SetJustifyH(class and "LEFT" or "CENTER")
            bind(b,class and K:Text(id) or K:Scene(id),function() p:Hide() choose(which,id) end)
            if id==K.options[which] then b.marker:Show() else b.marker:Hide() end
            if class then
                b.icon:SetTexCoord(unpack(DFUI.PortraitCoords[id]))
                b.icon:Show()
            else b.icon:Hide() end
        else b:Hide() end
    end
    f.blocker:Show()
    p:Show()
end
local function zoom(f,on)
    f.expanded=on
    if on then
        f.shade:Show()
        at(f.hud,f,32,46,976,549)
        at(f.zoom,f,815,603,193,32)
        at(f.compare,f,603,603,198,32)
        at(f.caption,f,32,603,424,32)
        at(f.bags,f,466,603,127,32)
    elseif K.step=="welcome" then
        f.shade:Hide()
        at(f.hud,f,694,379,320,180)
        at(f.caption,f,694,344,108,30)
        at(f.bags,f,804,344,96,30)
        at(f.zoom,f,904,344,110,30)
    else
        f.shade:Hide()
        at(f.hud,f,454,128,560,315)
        at(f.zoom,f,887,88,127,30)
        at(f.compare,f,748,88,133,30)
        at(f.caption,f,454,88,181,30)
        at(f.bags,f,640,88,102,30)
    end
    f.bags.text:SetWidth(f.bags:GetWidth()-14)
    f.zoom.text:SetWidth(f.zoom:GetWidth()-14)
    f.compare.text:SetWidth(f.compare:GetWidth()-14)
    for _,label in ipairs({f.caption,f.compare.text,f.bags.text}) do
        text(label,label.dfFullCaption or label:GetText(),label==f.caption and 17 or 16)
    end
    text(f.zoom.text,on and L("缩小预览") or L("放大预览"),16)
    at(f.noParts,f.hud,0,0,f.hud:GetWidth(),f.hud:GetHeight())
    if on then f.box:ClearFocus() elseif f.field:IsShown() and f:IsShown() then f.box:SetFocus() end
    V:Resize(f.scene)
end
local function choiceButton(parent,x,y,w,h)
    local b=at(T.CreateButton(parent,"",w,h,true),parent,x,y,w,h)
    S.Navigation(b)
    S.Inset(b,.11)
    at(b.text,b,5,1,w-10,30)
    b.text:SetJustifyH("CENTER")
    tip(b)
    return b
end
local function mark(b,on)
    T.ButtonRole(b,"button",on)
    if on then
        b.marker:Show()
        b:SetBackdropBorderColor(1,.76,.36,1)
    else
        b.marker:Hide()
        b:SetBackdropBorderColor(.235,.215,.205,1)
    end
end
-- Use textures only for the diagram so clicks anywhere in it select the card.
local function diagram(b)
    local bg=at(b:CreateTexture(nil,"BACKGROUND"),b,11,31,300,53)
    bg:SetTexture(.038,.038,.041,1)
    b.blocks={}
    for _,name in ipairs({"player","target","map","main",1,2,3,4}) do
        local rim=b:CreateTexture(nil,"ARTWORK")
        rim:SetTexture(.42,.72,.91,1)
        local fill=b:CreateTexture(nil,"OVERLAY")
        fill:SetTexture(.105,.21,.285,1)
        b.blocks[name]={rim=rim,fill=fill}
    end
end
local extraBars={"multiBarOneShow","multiBarTwoShow","multiBarThreeShow","multiBarFourShow"}
local function sketch(b,anchor,get)
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local function block(name,show,x,y,w,h)
        local r=b.blocks[name]
        if not show then r.rim:Hide() r.fill:Hide() return end
        local left=11+math.floor(math.max(3,math.min(297-w,300*x-w/2)))
        local top=31+math.floor(math.max(3,math.min(50-h,53*y-h/2)))
        at(r.rim,b,left,top,w,h):Show()
        at(r.fill,b,left+1,top+1,w-2,h-2):Show()
    end
    for _,name in ipairs({"Player","Target"}) do
        local x,y=V:Anchor(anchor(name.."Frame"),sw,sh)
        block(string.lower(name),get(name,"enabled") and (name~="Player" or not get(name,"frameHide")),x,y,
            math.floor(48*get(name,"frameScale")+.5),9)
    end
    block("map",get("Map","enabled"),.95,.2,18,15)
    local bars=get("Bars","enabled")
    local x,y=V:Anchor(anchor("DFUI_MainBar"),sw,sh)
    block("main",bars,x,y,math.floor(100*get("Bars","mainBarScale")+.5),6)
    for i,field in ipairs(extraBars) do
        local side=i>2
        block(i,bars and get("Bars",field),side and .83+(i-3)*.03 or .5,
            side and .3 or .77-(i-1)*.12,side and 6 or 76,side and 22 or 4)
    end
end
local function buildWelcome(f)
    local panel=at(CreateFrame("Frame",nil,f),f,25,90,990,249)
    f.welcome=panel
    panel.cards,panel.roles={},{}
    local audiences={classic="日常探索",expedition="副本与团队",compact="小屏幕"}
    for i,key in ipairs(K.layouts) do
        local b=choiceButton(panel,(i-1)*334,0,322,211)
        at(b.text,b,11,1,300,29)
        b.text:SetJustifyH("LEFT")
        diagram(b)
        b.facts={}
        for j=1,5 do
            local y=87+(j-1)*18
            local detail=label(b,"body",173,y,138,18)
            detail:SetJustifyH("RIGHT")
            b.facts[j]={label=label(b,"note",11,y,158,18),value=detail}
        end
        S.Divider(b,8,178)
        b.audience=label(b,"note",11,181,146,25)
        text(b.audience,L(audiences[key]),14)
        b.select=button(b,160,180,152,true,26)
        panel.cards[i]=b
    end
    panel.heading=label(panel,"groupTitle",4,217,393,32)
    fullCaption(panel.heading)
    local x=401
    local widths={tank=74,healer=90,melee=108,ranged=100,pvp=66}
    for i,key in ipairs(K.roles) do
        local width=widths[key]
        panel.roles[i]=choiceButton(panel,x,217,width,32)
        x=x+width+4
    end
    panel.more=button(panel,x,217,990-x)
end
-- The first page compares three layouts side by side. Later steps keep the
-- full-size HUD beside the editable list. Both share the same zoom and state.
local function layoutPage(f,welcome)
    if welcome then
        f.rule:Hide() f.summary:Hide() f.summaryRule:Hide()
        f.emblem:Show() f.prompt:Show()
        at(f.heading,f,78,56,365,21)
        at(f.notes[1],f,29,343,653,24)
        at(f.hint,f,29,367,653,24)
        for i=2,5 do at(f.notes[i],f,392,394+(i-2)*38,292,35) end
        at(f.notes[6],f,29,562,398,30)
        at(f.delta,f,460,562,548,30)
    else
        f.rule:Show() f.summary:Show() f.summaryRule:Show()
        f.emblem:Hide() f.prompt:Hide()
        at(f.heading,f,28,37,414,37)
        at(f.notes[1],f,460,450,548,31)
        at(f.hint,f,460,481,548,24)
        at(f.notes[2],f,460,512,290,29)
        at(f.notes[3],f,758,512,251,29)
        at(f.notes[4],f,460,542,272,27)
        at(f.notes[5],f,739,542,270,27)
        at(f.notes[6],f,29,554,398,32)
        at(f.delta,f,460,570,548,20)
    end
    zoom(f,false)
end
local positions={{"左上","上中","右上"},{"左中","正中","右中"},{"左下","下中","右下"}}
local function position(x,y)
    -- Keep a central band around the horizon so a small offset still reads as centered.
    local col=x<1/3 and 1 or x>2/3 and 3 or 2
    local row=y<.4 and 1 or y>.6 and 3 or 2
    return L(positions[row][col])
end
local function portraits(player,target)
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local px,py=V:Anchor(player,sw,sh)
    local tx,ty=V:Anchor(target,sw,sh)
    -- Only combine the two locations when both really flank the lower middle.
    if px<1/3 and tx>2/3 and py>.6 and py<.8 and ty>.6 and ty<.8 then
        local wide=px<1/6 and tx>5/6
        return L("玩家 / 目标"),L(wide and "中下靠近两边" or "中下两侧")
    end
    return L("我").." "..position(px,py),L("目标").." "..position(tx,ty)
end
local function layoutData(key)
    if key=="expedition" and DFUI.expedition then return DFUI.expedition.profile end
    return key=="compact" and K.compact or {}
end
local function raidSize(data)
    local raid=data.Raid or {}
    local d=DFUI.defaults.Raid
    return (raid.width or d.width[1]).." × "..(raid.height or d.height[1]).." / "..(raid.rows or d.rows[1])
end
local function describeCard(b,key,applied)
    -- The selected card uses exactly the candidate bound to Apply. Other
    -- cards describe their base layouts without running extra previews.
    local data=applied and applied.profile or layoutData(key)
    local function get(group,field)
        local section=data[group]
        if section and section[field]~=nil then return section[field] end
        return DFUI.defaults[group][field][1]
    end
    local function anchor(name)
        local p=data._FramePos and data._FramePos[name]
        local default=DFUI.defaultFramePos[name]
        if not p then return default end
        return {point=p.point or default.point,ox=p.ox or default.ox,oy=p.oy or default.oy}
    end
    sketch(b,anchor,get)
    local extra=0
    for _,field in ipairs(extraBars) do
        if get("Bars",field) then extra=extra+1 end
    end
    -- Match the planner's base layer: Dragonflight style, then the sparse
    -- compact patch. Expedition supplies a separate encoded nameplate profile.
    local expedition=key=="expedition" and DFUI.expedition
    local plate=applied and DFUI.Plates:PresetFields(applied.plate)
        or expedition and DFUI.Plates:PresetFields(expedition.plates or {},true) or data.Plate or {}
    local function dimension(field)
        if plate[field] then return plate[field] end
        for _,part in ipairs(DFUI.PlateSettings.dragonflight) do
            if part[field] then return part[field] end
        end
        return DFUI.PlateSettings.keys[field].default
    end
    local lines={K:Text(key).."  ·  "..(b.audience.dfFullCaption or b.audience:GetText())}
    local function fact(i,label,detail,full)
        local row=b.facts[i]
        text(row.label,label,13)
        text(row.value,detail,15)
        table.insert(lines,(full or label).."  "..detail)
    end
    fact(1,portraits(anchor("PlayerFrame"),anchor("TargetFrame")))
    fact(2,L("主条 / 额外条"),string.format("%.0f%% / %d",get("Bars","mainBarScale")*100,extra),
        L("主动作条缩放").." / "..L("额外动作条数量"))
    fact(3,L("团框 / 每列人数"),raidSize(data),
        L("团队框架").." / "..L("每列人数"))
    fact(4,L("姓名板宽 × 血条高"),dimension("width").." × "..dimension("healthHeight"),L("姓名板宽度 × 血条高度"))
    fact(5,L("增益大小 / 小地图"),get("Auras","buffBarSize").." / "..L(get("Map","mapSquare") and "方形" or "圆形"),
        L("增益图标大小").." / "..L("小地图"))
    b.tip=table.concat(lines,"\n")
end
local function describePlan(f,plan)
    local o,a=plan.options,plan.after
    local base=raidSize(o.base and layoutData(o.layout) or plan.before.profile)
    local result=raidSize(a.profile)
    local sizes=base==result and result or base.." → "..result
    local edits={}
    for _,groups in ipairs({a.owned,a.windowEdits}) do
        for m,keys in pairs(groups) do
            local module=type(m)=="number" and "Meter"..m or m
            for k,entry in pairs(keys) do
                if entry.manual then table.insert(edits,K:ModuleLabel(module).." · "..K:FieldLabel(module,k)) end
            end
        end
    end
    table.sort(edits)
    local line=L("团框 / 每列人数").."   "..sizes.."   ·   "..string.format(L("保留 %d 项手改"),table.getn(edits))
    text(f.delta,line,14)
    local lines={line}
    -- Report only overrides actually owned by this plan. The scene wins
    -- over the role and a retained manual edit wins over both.
    if o.scopes.raid and a.owned.Raid then
        local scene=not o.skip.scene and K.sceneLayer[o.scene].Raid
        local function overrides(name,layer,later)
            local list={}
            for k,v in pairs(layer) do
                local entry=a.owned.Raid[k]
                if entry and entry.applied==v and a.profile.Raid[k]==v and (not later or later[k]==nil) then
                    local label=k=="rows" and L("每列人数") or K:FieldLabel("Raid",k)
                    table.insert(list,label.."  "..value(v))
                end
            end
            if list[1] then
                table.sort(list)
                table.insert(lines,name)
                table.insert(lines,table.concat(list,"\n"))
            end
        end
        if not o.skip.role then overrides(L("职责").." · "..K:Text(o.role),K.roleLayer[o.role].Raid,scene) end
        if scene then overrides(L("场景").." · "..K:Scene(o.scene),scene) end
    end
    if edits[1] then table.insert(lines,L("保留上次应用后的手改").."\n"..table.concat(edits,"\n")) end
    f.delta.tipZone.tip=table.concat(lines,"\n")
    f.delta.tipZone:EnableMouse(true)
    f.delta:Show()
    f.delta.tipZone:Show()
end
local function build()
    local f=CreateFrame("Frame","DFUI_PresetManager",UIParent)
    f:Hide()
    f:SetWidth(1040) f:SetHeight(654)
    f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("DIALOG") f:SetToplevel(true) f:EnableMouse(true)
    S.Background(f,f):SetVertexColor(32/255,29/255,30/255,.97)
    S.Window({},f,f,nil,566)
    S.Divider(f,20,81) S.Divider(f,20,594)
    f.rule=image(f,440,86,2,503,"gui\\settings\\inner-rule")
    f.title=centered(f,"windowTitle",48,2,944,24)
    f.exit=at(T.CreateButton(f,"",18,19,true),f,1014,5,18,19)
    S.WindowButton(f.exit,"exit")
    f.exit:SetHitRectInsets(-4,-4,-4,-4)
    f.exit.tip=L("关闭")
    tip(f.exit)
    f.exit:SetScript("OnClick",function() f:Hide() end)
    f.emblem=image(f,27,32,44,44,"gui\\dfui_logo")
    f.prompt=label(f,"groupTitle",78,29,365,27)
    text(f.prompt,L("选一个界面方案"),21)
    f.heading=label(f,"headline",28,37,414,37)
    f.environment=label(f,"note",459,40,550,30)
    f.environment:SetJustifyH("RIGHT")
    f.shade=overlay(f,12)
    f.hud=CreateFrame("Frame",nil,f)
    f.hud:SetFrameLevel(f:GetFrameLevel()+14)
    f.scene=V:Attach(f.hud)
    f.noParts=centered(f.hud,"groupTitle",0,0,560,315)
    text(f.noParts,L("未启用预览模块"))
    local edge=CreateFrame("Frame",nil,f.hud)
    edge:SetPoint("TOPLEFT",f.hud,"TOPLEFT",-2,2)
    edge:SetPoint("BOTTOMRIGHT",f.hud,"BOTTOMRIGHT",2,-2)
    edge:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    edge:SetBackdropBorderColor(.46,.38,.25,.9)
    f.banner=CreateFrame("Frame",nil,f)
    f.banner:SetAllPoints(f)
    f.banner:SetFrameLevel(f:GetFrameLevel()+19)
    f.caption=label(f.banner,"groupTitle",454,88,288,30)
    f.compare=button(f.banner,748,88,133)
    f.zoom=button(f.banner,887,88,127)
    f.bags=button(f.banner,640,88,102)
    f.zoom:SetScript("OnClick",function() zoom(f,not f.expanded) end)
    f.shade:SetScript("OnMouseDown",function() zoom(f,false) end)
    -- Keep this beneath the summary labels and their tooltip hit regions.
    f.summary=at(f:CreateTexture(nil,"BORDER"),f,454,449,560,142)
    f.summary:SetTexture(.11,.09,.08,.75)
    f.summaryRule=S.Divider(f,463,507,35)
    f.hint=label(f,"note",460,481,548,24)
    f.notes={}
    f.notes[1]=label(f,"groupTitle",460,450,548,31)
    f.notes[2]=label(f,"body",460,512,290,29)
    f.notes[3]=label(f,"body",758,512,251,29)
    f.notes[4]=label(f,"note",460,546,272,27)
    f.notes[5]=label(f,"note",739,546,270,27)
    f.notes[6]=label(f,"note",29,554,398,32)
    f.delta=label(f,"body",460,573,548,20)
    for _,s in ipairs(f.notes) do fullCaption(s) end
    fullCaption(f.hint) fullCaption(f.heading) fullCaption(f.caption) fullCaption(f.delta) fullCaption(f.environment)
    f.steps={}
    for i=1,8 do
        f.steps[i]=image(f,26+(i-1)*51,78,48,4,"gui\\settings\\selected","OVERLAY")
    end
    f.rows={}
    for i=1,9 do
        local r=at(CreateFrame("Button",nil,f),f,24,94+(i-1)*45,405,43)
        r.hover=image(r,0,0,405,43,"gui\\settings\\hover","HIGHLIGHT")
        r.hover:SetBlendMode("BLEND")
        r.band=image(r,0,0,405,43,"gui\\settings\\selected","BACKGROUND")
        r.label=label(r,"body",6,1,226,41)
        r.section=label(r,"note",6,0,230,19)
        r.rule=S.Divider(r,3,43)
        r.value=label(r,"groupTitle",243,1,156,41)
        r.value:SetJustifyH("RIGHT")
        r.button=button(r,244,5,159)
        -- Separate state from the action caption. The row stays the only
        -- click target here, including when the checkbox is not ticked.
        r.box=image(r,215,8,27,27,"gui\\settings\\box")
        r.check=image(r,215,8,27,27,"gui\\settings\\check.tga","OVERLAY")
        tip(r) tip(r.button)
        r.pick=at(T.CreateButton(r,"",400,60,true),r,0,0,400,60)
        S.Navigation(r.pick)
        at(r.pick.text,r.pick,21,0,351,60)
        r.pick.text:SetJustifyH("LEFT")
        tip(r.pick)
        f.rows[i]=r
    end
    f.routes={}
    for i,art in ipairs({3,4,2}) do
        local b=at(T.CreateButton(f,"",401,70,true),f,25,96+(i-1)*74,401,70)
        S.Navigation(b)
        local path,uv=DFUI.MicroArt(art,1,true)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetTexture(path) b.icon:SetTexCoord(unpack(uv))
        b.arrow=image(b,367,25,20,20,"gui\\settings\\next")
        b.text:SetJustifyH("LEFT")
        b.detail=label(b,"note",65,34,298,25)
        S.Divider(b,3,0,nil,true)
        tip(b)
        f.routes[i]=b
    end
    f.empty=centered(f,"groupTitle",26,108,398,38)
    f.emptyNote=centered(f,"note",28,144,396,33)
    fullCaption(f.empty) fullCaption(f.emptyNote)
    f.prev=button(f,28,508,121) f.next=button(f,305,508,121)
    f.page=centered(f,"note",151,510,152,27)
    f.cancel=button(f,26,607,105) f.back=button(f,139,607,108)
    f.skip=button(f,255,607,105) f.extra=button(f,387,607,191)
    f.more=button(f,586,607,193) f.go=button(f,796,607,217,true)
    f.blocker=overlay(f,24)
    f.picker=CreateFrame("Frame",nil,f.blocker)
    local p=f.picker
    p:Hide()
    p:EnableMouse(true)
    p:SetScript("OnHide",function() f.blocker:Hide() end)
    at(p,f,210,174,620,306)
    S.Inset(p,.14)
    p.title=centered(p,"groupTitle",12,12,596,34)
    p.items={}
    for i=1,9 do
        local b=T.CreateButton(p,"",180,56,true)
        S.Navigation(b)
        b.icon=image(b,6,8,40,40,"ui\\UI-Classes-Circles.tga")
        p.items[i]=b
    end
    p.cancel=button(p,242,256,136)
    bind(p.cancel,L("取消"),function() p:Hide() end)
    f.create=button(f,26,101,145)
    f.fromRole=button(f,176,101,114)
    f.fromCode=button(f,295,101,132)
    f.remove=at(CreateFrame("Frame",nil,f.blocker),f,295,228,450,190)
    local dialog=f.remove
    dialog:Hide()
    S.Inset(dialog,.14)
    dialog:SetScript("OnHide",function() f.blocker:Hide() end)
    dialog.heading=centered(dialog,"groupTitle",18,19,414,30)
    text(dialog.heading,L("删除所选预设？"),20)
    dialog.name=centered(dialog,"body",18,57,414,30)
    dialog.detail=centered(dialog,"note",18,89,414,28)
    text(dialog.detail,L("删除后无法撤销，当前界面不受影响。"))
    tip(dialog)
    f.blocker:SetScript("OnMouseDown",function()
        if p:IsShown() then p:Hide() elseif dialog:IsShown() then dialog:Hide() end
    end)
    dialog.no=button(dialog,42,134,174)
    bind(dialog.no,L("取消"),function() dialog:Hide() end)
    dialog.yes=button(dialog,234,134,174,true)
    f.field=at(CreateFrame("Frame",nil,f),f,29,154,394,302)
    S.Inset(f.field,.06)
    f.input=at(CreateFrame("ScrollFrame","DFUI_PresetInput",f.field,"UIPanelScrollFrameTemplate"),f.field,10,9,348,283)
    f.box=CreateFrame("EditBox",nil,f.input)
    f.box:SetWidth(344) f.box:SetHeight(283)
    f.field:Hide()
    T.StyleText(f.box,"input")
    f.box:SetMultiLine(true) f.box:SetAutoFocus(false) f.box:SetMaxLetters(131072)
    f.box:SetScript("OnTextChanged",function() f.input:UpdateScrollChildRect() end)
    f.box:SetScript("OnEscapePressed",function() K:Back() end)
    f.box:SetScript("OnEnterPressed",function()
        if K.step=="save" and not f.expanded and not f.blocker:IsShown() then
            local save=f.go:GetScript("OnClick")
            if save then save() end
        end
    end)
    f.input:SetScrollChild(f.box)
    f.field:EnableMouse(true)
    f.field:SetScript("OnMouseDown",function()
        if arg1=="LeftButton" and not f.expanded and not f.blocker:IsShown() then f.box:SetFocus() end
    end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function()
        if not f.expanded and not f.blocker:IsShown() and not f.input:IsShown() then K:Page(arg1>0 and -1 or 1) end
    end)
    f:SetScript("OnHide",function()
        f.box:ClearFocus()
        f.go:SetScript("OnClick",nil) -- Release the welcome preview held by Apply.
        K.plan,K.options,K.trail,K.first=nil,nil,nil,nil
        K.step,K.libraryKey,K.initial,K.direct,K.message,K.entries=nil,nil,nil,nil,nil,nil
        for _,r in ipairs(f.rows) do
            r:SetScript("OnClick",nil)
            r.button:SetScript("OnClick",nil)
            r.pick:SetScript("OnClick",nil)
        end
        f.picker:Hide() f.remove:Hide() f.blocker:Hide()
        zoom(f,false)
        V:Clear(f.scene)
        f.box:SetText("")
    end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function()
        if f:IsShown() then
            K.welcome=K.first
            f:Hide()
        end
    end)
    table.insert(UISpecialFrames,"DFUI_PresetManager")
    return f
end
local titles={
    welcome="欢迎使用 DFUI",layout="选择布局与主题",
    role="职业、职责与玩法",scope="选择应用范围",
    modules="功能模块",compat="插件兼容检查",
    auto="自动操作 · 逐项选择",review="预览与逐项差异",
    confirm="确认修改",restore="恢复配置",
    reset="恢复模块默认值",import="导入已有配置",
    export="导出配置",save="保存预设",library="我的预设",
}
titles.module="恢复单个模块"
local nextStep={layout="role",role="scope",scope="modules",modules="compat",compat="auto",auto="review"}
local function title(id) return L(titles[id]) end
function K:Open(page,first)
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        if first then self.welcome=true end
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(L("请在脱战后打开预设")) end
        return
    end
    if not self.frame then self.frame=build() end
    local f=self.frame
    first=first or (page=="welcome" and DFUI_CUR_PROFILE.__setupPending==DFUI.profileCharacter)
    self.first=first or false
    self.libraryKey=nil
    self.options=self:Options(first)
    self.options.compatOnly=page=="compat"
    self.trail={}
    self.plan=nil
    self.direct=page
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    f:SetScale(math.min(1,(sw-16)/f:GetWidth(),(sh-16)/f:GetHeight()))
    zoom(f,false) f.picker:Hide() f.remove:Hide() f.blocker:Hide()
    f:Show()
    self:Go(page or "welcome",true)
end
function K:Page(delta)
    local index=math.max(1,math.min(self.pages,self.index+delta))
    if index==self.index then return end
    self.index=index
    if self.step=="library" then self.viewOriginal=nil self.message=nil end
    self:Render()
end
function K:Back()
    local prev=self.trail[1] and table.remove(self.trail)
    if not prev then self.frame:Hide() return end
    self.options=prev.options
    self:Go(prev.step,true,prev.index,prev.input)
    self.initial=prev.initial
end
function K:Go(id,back,index,priorInput)
    if not back then
        local input=self.step=="import" and self.frame.box:GetText()
        table.insert(self.trail,{step=self.step,options=clone(self.options),initial=self.initial,index=self.index,input=input})
    end
    self.index,self.step,self.message,self.viewOriginal=index or 1,id,nil,nil
    self.showBags=nil
    self.frame.picker:Hide()
    self.frame.remove:Hide()
    self.initial=clone(self.options)
    if id~="confirm" and id~="save" then self.plan=nil end
    if id=="review" then self.plan,self.message=self:Preview(self.options) end
    if id=="import" or id=="export" or id=="save" then
        local code=id=="export" and (self.options.shareCode or self:Export()) or id=="import" and self.options.code or ""
        local save=id=="save"
        self.frame.box:SetMultiLine(not save)
        self.frame.box:SetHeight(save and 26 or 283)
        self.frame.field:SetHeight(save and 44 or 302)
        self.frame.input:SetHeight(save and 26 or 283)
        self.frame.input:SetVerticalScroll(0)
        self.frame.box:SetText(priorInput or code or "")
    end
    layoutPage(self.frame,id=="welcome")
    self:Render(true)
end
local function choiceValue(v,initial)
    if v~=nil then return v end
    return initial
end
local choices={visibility={"始终显示","仅战斗","仅组队","隐藏"},numbers={"精简模式","紧凑布局","完整"},
    style={"默认","细条","边框","完整背景"},renderMode={full="完整",legacy="传统"}}
local modes={damage="伤害",taken="承伤",healing="治疗量",threat="仇恨",dps="DPS",hps="HPS",
    avoid="可避免伤害",enemy="敌方承伤",raw="总治疗量",over="过量治疗",absorbed="吸收保护",
    interrupts="打断",dispels="驱散",deaths="死亡"}
local function display(k,v,m)
    if k=="globalLookOverrides" and type(v)=="table" then
        local ids={}
        for id in pairs(v) do table.insert(ids,id) end
        table.sort(ids)
        return ids[1] and table.concat(ids,", ") or "–"
    end
    local list=(k=="renderMode" or m and string.find(m,"^Meter%d$")) and choices[k]
    if list and list[v] then return L(list[v]) end
    if k=="scene" and v then return K:Scene(v) end
    if k=="mode" and modes[v] then return L(modes[v]) end
    return value(v)
end
-- Use the same translated name as the module switch when no dedicated
-- preset title exists. The underlying key and confirmation target stay intact.
local function moduleLabel(key)
    local name=K:ModuleLabel(key)
    local fallback=DFUI.gui.moduleLabels and DFUI.gui.moduleLabels[key]
    if name==key and fallback then return L(fallback,key) end
    return name
end
local function compareRow(row)
    local m,k=row.m,row.k
    local entry=DFUI.gui.Settings.entries[m.."."..k]
    local label=K:FieldLabel(m,k)
    if entry and GetLocale()=="zhCN" then label=entry.title or label end
    if m=="Plate" and DFUI.PlateSettings.keys[k] then
        local field=DFUI.PlateSettings.keys[k]
        if field.group then label=DFUI.PlateSettings:Label(DFUI.PlateSettings:SceneLanguage(),field) or k end
    end
    local diff=display(k,row.old,m).." → "..display(k,row.new,m)
    -- The Chinese settings index uses the same short labels for each
    -- unit's auras. Keep its object name in the existing module column.
    local owner=moduleLabel(m)
    if m=="Auras" and entry and entry.group and GetLocale()=="zhCN" then
        owner=entry.group
    end
    local title=owner.." · "..label
    return title,diff,title.."\n"..diff.."\n"..m.."."..k
end
local function compatibility(rows,o,env)
    local owners=o.owners
    local function take(key,v)
        owners[key]=v
        local scope=key=="clique" and "raid" or key=="quest" and "other" or key
        o.scopes[scope]=true
        K:Render()
    end
    local off=L("未加载")
    local function external(id)
        if env.loaded[id] then return L("已加载 · 接口不可用") end
        if env.installed[id]=="enabled" then return L("已启用 · 未加载") end
        return env.installed[id] and L("已安装 · 未启用") or off
    end
    local function control(key,who,mod,addon)
        local state=K:State().owners or {}
        local enabled=choiceValue(o.switches[mod],DFUI.tempDB[mod].enabled)
        local current=choiceValue(owners[key],enabled and (not who or state[key]==true))
        local name=K:Text(key).." · "..(who or (addon and external(addon)) or "DFUI")
        local label=current and "DFUI" or who or L("停用 DFUI")
        if who and current then label=L("DFUI 待切换") end
        rows(name,label,function() take(key,not current) end,
            who and L("当前由外部插件接管。选择 DFUI 后还需关闭外部对应功能并重载。") or name)
    end
    control("bags",env.bag and "Bagshui","Bags","Bagshui")
    control("plates",env.plates,"Nameplates","ShaguPlates")
    control("raid",env.raid,"Raid")
    local on=choiceValue(o.switches.Meter,DFUI.tempDB.Meter.enabled)
    local use=choiceValue(owners.meter,on and (not env.meter or (K:State().owners or {}).meter==true))
    rows(L("统计窗口").." · "..(env.meter and "ShaguDPS" or external("ShaguDPS")),
        use and "DFUI" or env.meter and "ShaguDPS" or L("关闭"),
        function() take("meter",not use) end)
    for _,v in ipairs({{"quest","pfQuest",DFUI.tempDB.Assist.linkPfQuest},{"clique","Clique",DFUI.tempDB.Raid.clique}}) do
        local key,name=v[1],v[2]
        local current=choiceValue(owners[key],v[3])
        local blocked=key=="clique" and env.raid
        rows(name.." · "..(key=="clique" and L("团队点击兼容") or L("任务链接")),
            blocked or env[key] and flag(current) or external(name),
            not blocked and env[key] and function() take(key,not current) end or nil)
    end
    rows("TWThreat",env.threat and L("被动接收") or external("TWThreat"))
    rows("SuperWoW",env.enhanced and L("增强接口可用") or L("普通模式"))
end
local function toggleSet(list,rows,o)
    for _,key in ipairs(list) do
        local id=key
        rows(K:Text(id),flag(o[id]),function() o[id]=not o[id] K:Render() end,nil,not not o[id])
    end
end
local function confirm()
    local ok,err=K:Commit(K.plan)
    if ok then K.frame:Hide()
    else K.message=err K:Render() end
end
local function importOptions(current,code)
    local o=clone(current)
    o.code=code
    o.preserve=false
    for _,key in ipairs(K.scopes) do o.scopes[key]=true end
    if not K.first then o.scopes.layout=false o.scopes.fonts=false end
    return o
end
function K:ReviewCode(code)
    local source,err=self:Import(code)
    if not source then self.message=err self:Render() return end
    local previous=self.options
    self.options=importOptions(previous,code)
    self:Go("scope")
    self.trail[table.getn(self.trail)].options=previous
end
function K:Render(entering)
    local f,o,id=self.frame,self.options,self.step
    local e=self:Environment()
    local rows={}
    local libraryPlan,libraryError
    f.create:Hide() f.fromRole:Hide() f.fromCode:Hide()
    local function row(name,caption,fn,tip,checked)
        table.insert(rows,{name=name,caption=caption,fn=fn,tip=tip,checked=checked})
    end
    local function route(target) return function() K:Go(target) end end
    local function pick(key,v)
        if key=="class" and o.class~=v then o.comboDisplay=nil end
        o[key]=v
        self:Render()
    end
    local function pickLayout(key)
        o.base=true o.scopes.layout=true
        if not self.first then o.scopes.bars=true o.scopes.units=true end
        pick("layout",key)
    end
    local function toggle(key) return function() pick(key,not o[key]) end end
    local function scoped()
        o.fork=not o.fork
        K.plan,K.message=K:Preview(o)
        K:Render()
    end
    local function dismiss()
        if self.first then
            DFUI_CUR_PROFILE[DFUI.profileCharacter.."_firstRun"]=true
            DFUI_CUR_PROFILE.__setupPending=nil
        end
        f:Hide()
    end
    local function input()
        f.field:Show() f.input:Show()
        -- Repainting the preview or reporting a validation error must not
        -- reselect the user's entire draft before their next keystroke.
        if not f.expanded and entering then
            f.box:SetFocus()
            if id=="export" then f.box:HighlightText(0,string.len(f.box:GetText() or "")) end
        end
    end
    local nextId=nextStep[id]
    if id=="scope" and o.code or id=="compat" and o.compatOnly then nextId="review" end
    local context=title(id)
    local step=({welcome=1,layout=2,role=3,scope=4,modules=5,compat=6,auto=7,review=8,confirm=8})[id]
    local setup=step and (self.first or self.direct=="welcome" or self.direct=="layout" or self.direct=="role")
    text(f.title,"DFUI   ·   "..(setup and L("安装向导").."   "..step.." / 8" or L("预设管理")),17)
    for i,t in ipairs(f.steps) do
        if setup then t:SetAlpha(i<=step and 1 or .16) t:Show() else t:Hide() end
    end
    text(f.heading,context,id=="welcome" and 14 or 21)
    text(f.environment,string.format("%s  ·  %s  ·  UI %.2f  ·  %s %.1f  ·  %s",self:Text(e.class),e.resolution,e.uiScale,
        L("字号"),e.fonts,e.locale))
    if id~="import" and id~="export" and id~="save" then
        f.box:ClearFocus() f.input:Hide() f.field:Hide()
    end
    bind(f.cancel,L("取消"),function() f:Hide() end)
    bind(f.back, self.trail[1] and L("返回"),function() K:Back() end)
    local wideSkip=id=="welcome" and not self.trail[1]
    at(f.skip,f,wideSkip and 139 or 255,607,wideSkip and 240 or 105,32)
    f.skip.text:SetWidth(f.skip:GetWidth()-14)
    bind(f.skip,nextId and L("跳过"),function()
        self.options=clone(self.initial)
        if id=="layout" then self.options.base=false self.options.theme=nil end
        if id=="role" then self.options.skip={class=true,role=true,scene=true} end
        self:Go(nextId)
    end)
    bind(f.go,nextId and L("下一步"),nextId and route(nextId))
    bind(f.extra,nil) bind(f.more,nil)
    local help=L("预览不修改当前界面")
    if id~="welcome" and f.welcome then f.welcome:Hide() end
    if id=="welcome" then
        if not f.welcome then buildWelcome(f) end
        local panel=f.welcome
        panel:Show()
        for i,v in ipairs(self.layouts) do
            local key=v
            local b=panel.cards[i]
            local selected=o.base and o.layout==key
            local function selectCard() pickLayout(key) end
            bind(b,self:Text(key),selectCard)
            bind(b.select,L(selected and "已选择" or "选择"),selectCard)
            mark(b,selected)
        end
        for i,v in ipairs(self.roles) do
            local key=v
            local b=panel.roles[i]
            bind(b,self:Text(key),function() pick("role",key) end)
            mark(b,o.role==key)
        end
        bind(panel.more,L("更多选项"),route("role"))
        row((o.base and self:Text(o.layout) or L("沿用当前布局")).."   /   "..self:Text(o.role),
            L("看看会改什么",L("查看差异")),route("review"))
        row(L("逐步选择布局和功能"),L("自定义安装"),route("layout"))
        row(L("粘贴其他玩家的分享码"),L("导入已有配置"),route("import"))
        local auto=self.first and L("自动操作默认关闭",L("自动操作").." · "..L("关闭")) or L("自动操作").." · "..L("保留原值")
        bind(f.extra,auto,route("auto"))
        bind(f.more,L("我的预设"),route("library"))
        help=L("账号档案").."   "..e.profile.."   ·   /dfui"
        bind(f.skip,L("跳过，保持现在的界面",L("跳过")),dismiss)
    elseif id=="layout" then
        for _,v in ipairs(self.layouts) do
            local key=v
            row(self:Text(key),o.base and o.layout==key and L("已选择") or L("选择"),function() pickLayout(key) end)
        end
        row(L("沿用当前布局"),not o.base and L("已选择") or L("选择"),function()
            o.scopes.layout=false pick("base",false)
        end)
        row(L("深浅主题"),o.theme=="dark" and L("深色") or o.theme=="light" and L("浅色") or L("跟随布局"),
            function() pick("theme",o.theme==nil and "light" or o.theme=="light" and "dark" or nil) end)
    elseif id=="role" then
        row(L("职业 · 点击切换"),self:Text(o.class),function() picker(f,"class",self.classes,pick) end)
        for _,v in ipairs(self.roles) do
            local key=v
            row(self:Text(key),key==o.role and L("已选择") or L("选择"),function() pick("role",key) end)
        end
        row(L("场景 · 点击切换"),self:Scene(o.scene),function() picker(f,"scene",self.scenes,pick) end)
        row(L("叠加职业特色"),flag(not o.skip.class),function()
            o.skip.class=not o.skip.class
            o.comboDisplay=nil
            o.scopes.combat=true
            self:Render()
        end,nil,not o.skip.class)
        if not o.skip.class and (o.class=="ROGUE" or o.class=="DRUID") then
            local choices={center="独立框",plate="目标姓名板",hints="不额外显示"}
            row(L("额外连击点显示"),L(choices[o.comboDisplay] or "跟随方案"),function()
                local nextChoice={center="plate",plate="hints"}
                if o.comboDisplay then o.comboDisplay=nextChoice[o.comboDisplay] else o.comboDisplay="center" end
                self:Render()
            end)
        end
        if self.features[o.class] then row(L(unpack(self.features[o.class]))) end
        bind(f.more,L("直接预览"),route("review"))
    elseif id=="scope" then
        row(L("保留上次应用后的手改"),flag(o.preserve),toggle("preserve"),nil,not not o.preserve)
        toggleSet(self.scopes,row,o.scopes)
        bind(f.extra,L("全部选择"),function() for _,g in ipairs(K.scopes) do o.scopes[g]=true end K:Render() end)
        bind(f.more,L("仅团框板统计"),function() o.scopes={raid=true,plates=true,meter=true} K:Render() end)
        help=L("关闭仅表示不应用该组，原值保留")
    elseif id=="modules" then
        for _,module in ipairs({"Raid","Nameplates","Meter","TargetCast","HealPredict","Shield","Bags","Bars","Chat"}) do
            local m=module
            local v=o.switches[m]
            row(K:ModuleLabel(m),v==nil and L("跟随方案") or flag(v),function()
                if v==nil then o.switches[m]=true elseif v then o.switches[m]=false else o.switches[m]=nil end
                if o.switches[m]~=nil then o.scopes[K.groups[m]]=true end
                self:Render()
            end,nil,v)
        end
    elseif id=="compat" then
        compatibility(row,o,e)
        help=L("外部接管时，请关闭对应外部功能再重载")
    elseif id=="auto" then
        for _,k in ipairs(self.automatic) do
            local key=k
            local v=o.auto[key]
            row(self:Text(key),v==nil and L("保留原值") or flag(v),function()
                if v==nil then o.auto[key]=true elseif v or self.first then o.auto[key]=not v else o.auto[key]=nil end
                self:Render()
            end,nil,v)
        end
        row(L("学习高等级技能后仅更新原最高等级栏位"))
        row(L("不自动确认拾取绑定，不更改快捷键"))
        help=L("攻击仅在双方战斗中，自动修理会花费金币")
    elseif id=="review" then
        local plan=self.plan
        if not plan and o.fork then bind(f.extra,L("改用当前档"),scoped) end
        if plan then
            for _,change in ipairs(plan.rows) do
                local key,diff,tip=compareRow(change)
                row(key,diff,nil,tip)
            end
            if not rows[1] then row(L("与现有设置相同")) end
            text(f.heading,context.."  ·  "..table.getn(plan.rows),21)
            if plan.rows[1] or o.first then
                bind(f.go,L("检查并应用"),route("confirm"))
            end
            if not o.restore and not o.reset and not o.compatOnly then
                bind(f.extra,L("另存方案"),route("save"))
                bind(f.more,L("局部应用"),route("scope"))
            end
        end
        bind(f.skip,L("跳过"),dismiss)
        help=L("逐项比较，最终确认后重载")
    elseif id=="confirm" then
        local plan=self.plan
        row(L("写入档案"),plan.destination)
        row(plan.canFork and L("账号共享 · 点击切换目标") or L("档案已满 · 将影响共用此档的角色"),
            o.fork and L("另存副本") or L("更新当前档"),plan.canFork and function()
            self.step="review" self.index=1
            local prev=self.trail[table.getn(self.trail)]
            if prev and prev.step=="review" then table.remove(self.trail) end
            scoped()
        end)
        row(L("完整姓名板和窗口仅当前角色"))
        row(L("将备份本次应用前的配置"))
        for _,key in ipairs(self.automatic) do
            local cfg=plan.after.profile
            local enabled=cfg.Assist[key] and cfg.Assist.enabled and cfg.Assist.masterOn
            if key=="autoloot" then
                enabled=(cfg.Loot.enabled and cfg.Loot.autoloot) or (e.loot and (cfg.SuperWoW.autoloot or cfg.SuperWoW.shiftloot))
            end
            row(self:Text(key),flag(enabled))
        end
        bind(f.go,L("确认并重载"),confirm)
        bind(f.skip,L("跳过"),dismiss)
        help=L("重载后生效。原快捷键、宏和技能排列保留")
    elseif id=="restore" then
        local state=self:State()
        local function restore(key)
            o.restore=key o.reset=nil o.module=nil o.fork=false
            self:Go("review")
        end
        row(L("上一次应用前"),state.last and L("预览撤销") or "–",state.last and function() restore("last") end)
        row(L("首次应用完成时"),state.install and L("恢复安装配置") or "–",state.install and function() restore("install") end)
        row(L("按功能恢复默认值"),L("选择分组"),route("reset"))
        row(L("仅恢复一个模块"),L("选择模块"),route("module"))
        row(L("旧版本未记录的状态无法追溯"))
    elseif id=="module" then
        for _,m in ipairs(self:ResetModules()) do
            local key=m
            local group=self.groups[key] or "other"
            local groupName,moduleName=self:Text(group),moduleLabel(key)
            row(moduleName,L("查看默认值"),function()
                o.restore=nil o.module=key o.reset=group o.fork=false
                self:Go("review")
            end)
            if groupName~=moduleName then rows[table.getn(rows)].section=groupName end
        end
    elseif id=="reset" then
        for _,g in ipairs(self.scopes) do
            local key=g
            row(self:Text(key),L("查看默认值"),function()
                o.restore=nil o.module=nil o.reset=key o.fork=false
                self:Go("review")
            end)
        end
    elseif id=="library" then
        local library=DFUI_CUR_PROFILE.__recipes or {}
        local names={}
        for name in pairs(library) do table.insert(names,name) end
        table.sort(names)
        if names[1] then
            local count=table.getn(names)
            self.index=math.min(self.index,math.ceil(count/5))
            local first=(self.index-1)*5+1
            local last=math.min(count,first+4)
            local selected=names[first]
            for i=first,last do
                if names[i]==self.libraryKey then selected=names[i] end
            end
            self.libraryKey=selected
            local code=library[selected]
            -- Only inspect the selected code. The import flow uses precisely
            -- these scopes. Do not replace the current draft or save target.
            libraryPlan,libraryError=self:Preview(importOptions(o,code))
            for i,name in ipairs(names) do
                local key=name
                row(key,L("预览载入"),function() K:ReviewCode(library[key]) end)
                rows[i].select=function()
                    K.libraryKey=key K.message=nil K.viewOriginal=nil K:Render()
                end
            end
            text(f.heading,context.."   "..count.." / 10",20)
            help=L("选择以查看方案")
            bind(f.create,L("保存当前配置"),route("save"))
            bind(f.fromRole,L("按职责创建"),route("role"))
            bind(f.fromCode,L("导入已有配置"),route("import"))
            bind(f.go,L("预览载入"),function() K:ReviewCode(code) end)
            bind(f.more,L("分享预设"),function()
                o.shareCode=code
                K:Go("export")
            end)
            bind(f.extra,L("删除"),function()
                local dialog=f.remove
                text(dialog.name,selected)
                dialog.tip=selected
                bind(dialog.yes,L("确认删除"),function()
                    dialog:Hide()
                    if library[selected]==code then library[selected]=nil end
                    K.libraryKey,K.viewOriginal,K.message=nil,nil,nil
                    K:Render()
                end)
                f.blocker:Show() dialog:Show()
            end)
        end
    elseif id=="import" or id=="export" or id=="save" then
        row(id=="import" and L("粘贴 DFUI1 或 DFUI2 分享码") or
            id=="export" and L("Ctrl+A 全选，Ctrl+C 复制分享码") or
            L("输入名称，保存到当前角色"))
        input()
        if id=="import" then
            bind(f.skip,L("跳过"),function() K:Back() end)
            bind(f.go,L("检查分享码"),function() K:ReviewCode(f.box:GetText()) end)
        elseif id=="save" then
            bind(f.go,L("保存"),function()
                local ok,err=self:Save(f.box:GetText(),self.plan)
                if ok then
                    local name=f.box:GetText()
                    self.libraryKey=name
                    local prev=self.trail[table.getn(self.trail)]
                    if prev and prev.step=="library" then
                        local count=0
                        for key in pairs(DFUI_CUR_PROFILE.__recipes) do if key<name then count=count+1 end end
                        prev.index=1+math.floor(count/5)
                    end
                    self:Back()
                    if not self.options then return end
                    self.message=L("已保存")
                else self.message=err end
                self:Render()
            end)
        else
            bind(f.go,L("完成"),function() self:Back() end)
        end
        help=L("分享排除自动操作、绑定及个人记录")
    end
    local plan,why=self.plan or libraryPlan,libraryError
    if id=="export" and o.shareCode then
        plan,why=self:Preview(importOptions(o,o.shareCode))
    end
    if not plan and (id=="welcome" or nextStep[id]) then plan,why=self:Preview(o) end
    if id=="welcome" then
        local current=plan and o.base and plan.after
        for i,key in ipairs(self.layouts) do
            describeCard(f.welcome.cards[i],key,o.layout==key and current)
        end
        text(f.welcome.heading,L("职责").."   ·   "..L(current and "选中卡显示应用值，其余显示基础值" or "卡片显示基础值"),15)
        -- Confirm the very same candidate shown in the HUD. Commit rechecks it.
        local apply
        if plan and (plan.rows[1] or o.first) then
            apply=function() self.plan=plan self:Go("confirm") end
        elseif plan then help=L("与现有设置相同") end
        bind(f.go,L("应用"),apply)
    end
    local state=self:State()
    local a=plan and plan.after or {profile=DFUI:ProfileSnapshot(),meter=DFUI_MeterDB or {},
        plate=DFUI_PlatesCharacter and DFUI_PlatesCharacter.config or {},selection=state.selection,owners=state.owners}
    local comparing=plan and (id=="library" or id=="review" or id=="scope" or id=="layout" or id=="role" or id=="modules")
    if comparing and self.viewOriginal then a=plan.before end
    if plan and a==plan.after and not (o.code or o.restore or o.reset or o.compatOnly)
        and (id=="welcome" or id=="role" or id=="review" or id=="confirm") then
        describePlan(f,plan)
    else
        f.delta:Hide() f.delta.tipZone:Hide()
    end
    bind(f.compare,comparing and (self.viewOriginal and L("看方案") or L("看原配置")),function()
        self.viewOriginal=not self.viewOriginal
        self:Render()
    end)
    local selection=a.selection or {}
    local db=a.profile
    local caption=plan and (comparing and self.viewOriginal and L("原配置") or L("模拟预览")) or L("当前界面")
    if libraryPlan and not self.viewOriginal then caption=self.libraryKey end
    text(f.caption,caption,17)
    local inventory=db.Bags.enabled and (not e.bag or a.owners and a.owners.bags)
    bind(f.bags,inventory and (self.showBags and L("收起背包") or L("查看背包")),function()
        self.showBags=not self.showBags
        self:Render()
    end)
    V:Draw(f.scene,a,e,display,inventory and self.showBags)
    if next(f.scene.parts) then f.noParts:Hide() else f.noParts:Show() end
    local keys=self.Hints.keys[selection.classHints]
    local list={}
    for _,key in ipairs(keys or {}) do table.insert(list,L(key)) end
    local hint=table.concat(list,"  ·  ")
    if keys and selection.classHints~=e.class then hint=L("其他职业仅预览提示").."  ·  "..hint
    elseif keys and db.Player.frameHide then hint=L("头像隐藏时不显示职业提示") end
    text(f.hint,hint,14)
    local stats={}
    for _,w in ipairs(a.meter) do
        if f.scene.parts.meter and w.visibility~=4 then table.insert(stats,display("mode",w.mode)) end
    end
    local affected={}
    for _,name in ipairs({"bag","raid","plates","meter","threat"}) do
        if e[name] then table.insert(affected,({bag="Bagshui",meter="ShaguDPS",threat="TWThreat"})[name] or tostring(e[name])) end
    end
    local summary={self:Text(selection.class or e.class)}
    if selection.role then table.insert(summary,self:Text(selection.role)) end
    if selection.scene then table.insert(summary,self:Scene(selection.scene)) end
    if selection.layout then table.insert(summary,self:Text(selection.layout))
    else table.insert(summary,e.profile) end
    text(f.notes[1],table.concat(summary,"   /   "),17)
    text(f.notes[2],e.raid and not f.scene.parts.raid and tostring(e.raid) or L("团队预读 ")..flag(db.Raid.enabled and db.Raid.prediction and db.HealPredict.enabled)..
        L("    驱散 ")..flag(db.Raid.enabled and db.Raid.dispel))
    text(f.notes[3],L("战斗统计   ")..(stats[1] and table.concat(stats," / ") or flag(false)))
    text(f.notes[4],affected[1] and L("接管检查").."  "..table.concat(affected," · ") or L("未检测到重复接管"))
    local status=e.loot and "SuperWoW" or "DFUI"
    text(f.notes[5],plan and plan.info and id~="library" and id~="export" and (L("导入跳过 ")..plan.info.skipped..L("    修正 ")..plan.info.repaired)
        or id=="confirm" and L("自动选项请翻页核对") or
        selection.role=="tank" and not e.enhanced and L("普通端无攻击侧标") or L("拾取支持   ")..status)
    text(f.notes[6],self.message or why or help)
    f.notes[6]:SetTextColor(unpack(self.message==L("已保存") and Type.green or (self.message or why) and Type.orange or Type.hint))
    local per=id=="library" and 5 or 9
    self.pages=math.max(1,math.ceil(table.getn(rows)/per))
    self.index=math.min(self.pages,self.index)
    self.entries=rows
    local empty=id=="library" and not rows[1]
    local routes=id=="welcome" or empty
    if empty then
        text(f.empty,L("首个预设"),20)
        text(f.emptyNote,L("保存、导入或按职责创建，随时可以切换。"))
        f.empty:Show() f.emptyNote:Show()
        f.empty.tipZone:Show() f.emptyNote.tipZone:Show()
        row(L("保存此刻的界面，方便以后使用"),L("保存当前配置"),route("save"))
        row(L("在预览页另存为新预设"),L("按职责创建"),route("role"))
        row(L("粘贴其他玩家的分享码"),L("导入已有配置"),route("import"))
        bind(f.go,nil)
    else
        f.empty:Hide() f.emptyNote:Hide()
        f.empty.tipZone:Hide() f.emptyNote.tipZone:Hide()
    end
    for i,b in ipairs(f.routes) do
        if routes then
            local spec=rows[i]
            if empty then
                at(b,f,25,211+(i-1)*74,401,70)
                at(b.icon,b,16,9,34,51)
                at(b.arrow,b,367,25,20,20)
                at(b.text,b,65,4,298,32)
                at(b.detail,b,65,34,298,25)
            else
                at(b,f,25,394+(i-1)*51,357,48)
                at(b.icon,b,8,7,22,33)
                at(b.arrow,b,335,14,20,20)
                at(b.text,b,36,1,295,24)
                at(b.detail,b,36,25,295,21)
            end
            bind(b,spec.caption,spec.fn)
            text(b.text,spec.caption,empty and 19 or 17)
            text(b.detail,spec.name,14)
            b.tip=spec.caption.."\n"..spec.name
            if i==1 and not empty then b.marker:Show() else b.marker:Hide() end
        else b:Hide() end
    end
    for i,r in ipairs(f.rows) do
        local spec=i<=per and rows[(self.index-1)*per+i]
        r:SetScript("OnClick",nil)
        r.tip=nil
        r.hover:Hide()
        r.pick:Hide() r.section:Hide() r.rule:Hide()
        r.box:Hide() r.check:Hide()
        if spec and spec.select then
            at(r,f,24,157+(i-1)*67,405,62)
            r.label:Hide() r.value:Hide() r.band:Hide() r.button:Hide()
            r:Show()
            r.pick.tip=spec.name
            bind(r.pick,spec.name,spec.select)
            if spec.name==self.libraryKey then r.pick.marker:Show() else r.pick.marker:Hide() end
        elseif spec and not (routes and i<=3) then
            r.label:Show()
            local y=routes and 324+(i-4)*36 or 94+(i-1)*45
            local h=routes and 35 or 43
            at(r,f,24,y,405,h)
            r:Show()
            r.tip=spec.tip or (spec.section and spec.section.."\n" or "")..spec.name..(spec.caption and "\n"..spec.caption or "")
            r.button.tip=r.tip
            local selected=spec.caption==L("已选择")
            r.label:SetTextColor(unpack(selected and Type.white or spec.fn and Type.gold or Type.white))
            if selected then r.band:Show() else r.band:Hide() end
            r.band:SetHeight(h)
            local stacked=id=="review" and spec.caption
            if spec.section or (id=="confirm" and self.index==1 and i==4)
                or (id=="auto" and i==table.getn(self.automatic))
                or (id=="scope" and self.index==1 and i==1)
                or (id=="role" and (i==1 or i==6) and self.index==1)
                or (id=="layout" and i==4) or (id=="restore" and i==2)
                or (id=="compat" and spec.fn and rows[i+1] and not rows[i+1].fn) then
                r.rule:Show()
            end
            local split=spec.fn and 244 or 242
            if spec.checked~=nil then
                at(r.label,r,6,0,205,h)
                r.box:Show()
                if spec.checked then r.check:Show() end
            elseif stacked then
                at(r.label,r,6,0,393,21)
                r.rule:Show()
            elseif spec.section then
                text(r.section,spec.section,13)
                r.section:Show()
                at(r.label,r,6,19,split-12,23)
            else
                at(r.label,r,6,0,spec.caption and split-12 or 393,h)
            end
            text(r.label,spec.name,stacked and 15 or nil)
            if spec.fn then
                r.hover:SetHeight(h)
                r.hover:Show()
                r:SetScript("OnClick",spec.fn)
                at(r.button,r,split,(h-30)/2,159,30)
                bind(r.button,spec.caption,spec.fn)
                r.value:Hide()
            else
                r.button:Hide()
                if stacked then
                    at(r.value,r,6,21,393,21)
                    r.value:SetJustifyH("LEFT")
                else
                    at(r.value,r,split,0,399-split,h)
                    r.value:SetJustifyH("RIGHT")
                end
                text(r.value,spec.caption,stacked and 14 or nil)
                r.value:Show()
            end
        else r:Hide() end
    end
    bind(f.prev,self.pages>1 and L("上一页"),self.index>1 and function() self:Page(-1) end or nil)
    bind(f.next,self.pages>1 and L("下一页"),self.index<self.pages and function() self:Page(1) end or nil)
    text(f.page,self.pages>1 and self.index.." / "..self.pages or "")
end
SLASH_DFUIPRESETS1="/dfsetup"
SlashCmdList.DFUIPRESETS=function() K:Open("welcome") end
