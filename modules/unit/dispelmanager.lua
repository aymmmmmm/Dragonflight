-- The manager is built on demand. No menu or text work in the aura scan.
local D,T,L=DFUI.Dispel,DFUI.Typography,DFUI.L
local piece=D.Art
local modes={"first","second","third"}
local ranks={L("1 级（最高）"),string.format(L("%d 级"),2),string.format(L("%d 级"),3)}
local function place(f,p,x,y,w,h)
    f:SetWidth(w) f:SetHeight(h)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return f
end
local function show(f,on)
    if on then f:Show() else f:Hide() end
end
local function inset(p,x,y,w,h)
    local f=DFUI.CreateRetailInset(p)
    f:ClearAllPoints()
    f:Show()
    return place(f,p,x,y,w,h)
end
local function paint(f,s,color)
    local size=T.Fit(s,f.space,T.face,f.base,"",10)
    f:SetFont(T.face,size,"")
    f:SetTextColor(unpack(color or T.white))
    f:SetText(DFUI.TruncateToWidth(s,f.space,f))
end
local function text(p,x,y,w,h,size,s,color,align)
    local f=place(p:CreateFontString(nil,"OVERLAY"),p,x,y,w,h)
    DFUI.tools.TrackFont(f)
    f.space,f.base=w,size
    f:SetJustifyH(align or "LEFT") f:SetJustifyV("MIDDLE")
    T.Shadow(f)
    paint(f,s,color)
    return f
end
local function tex(p,x,y,w,h,layer)
    return place(p:CreateTexture(nil,layer or "ARTWORK"),p,x,y,w,h)
end
local function icon(t,n)
    local side=n==0 and 64 or 58
    piece(t,n*64,160,side,side)
end
local function framedIcon(p,x,y,size)
    local art=DFUI.ActionButtonArt
    local border=tex(p,x-2,y-2,(size+4)*46/45,size+4,"OVERLAY")
    border:SetTexture(art.path)
    border:SetTexCoord(unpack(art.normal))
    return tex(p,x,y,size,size)
end
local function trim(s)
    return (string.gsub(s or "","^%s*(.-)%s*$","%1"))
end
local function same(a,b)
    return a and b and a.zone==b.zone and a.boss==b.boss and a.key==b.key and a.fixed==b.fixed
end
local function grade(r)
    return D.levels[r.mode] or 4
end
local function collect()
    local list={{fixed=true,key=L("冰霜新星"),zone=L("所有区域"),boss=L("不限来源"),mode="first",kind="Magic",art=3}}
    for _,e in ipairs(D.encounters) do
        table.insert(list,{fixed=true,key=e.effect[1],zone=e.zone[1],boss=e.boss[1],mode="block",
            kind=e.kind,id=e.id,art=e.id==26180 and 4 or 5})
    end
    local db=DFUI_CharacterDB and DFUI_CharacterDB.dispelRules
    if type(db)=="table" then
        for z,bosses in pairs(db) do
            if type(z)=="string" and type(bosses)=="table" then
                for b,rules in pairs(bosses) do
                    if type(b)=="string" and type(rules)=="table" then
                        for k,v in pairs(rules) do
                            if (D.levels[v] or v=="block") and (type(k)=="string" or type(k)=="number") then
                                table.insert(list,{zone=z,boss=b,key=k,mode=v})
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(list,function(a,b)
        if grade(a)~=grade(b) then return grade(a)<grade(b) end
        if a.fixed~=b.fixed then return not a.fixed end
        if a.zone~=b.zone then return a.zone<b.zone end
        if a.boss~=b.boss then return a.boss<b.boss end
        return tostring(a.key)<tostring(b.key)
    end)
    return list
end
-- Display hints only. They never participate in matching or create saved rules.
local hints={
    ["死灵之毒"]={1,"Poison"},["Necrotic Poison"]={1,"Poison"},
    ["末日降临"]={2,"Magic"},["Impending Doom"]={2,"Magic"},
    ["鲁西弗隆的诅咒"]={6,"Curse"},["Lucifron's Curse"]={6,"Curse"}
}
local bosses={["迈克斯纳"]=0,Maexxna=0,["鲁西弗隆"]=1,Lucifron=1}
local function describe(r,t)
    local key=r.key
    local name,texture
    if type(key)=="number" and key>=1 and key<=2147483647 then
        local n,_,asset=DFUI_Libs.libcast.SpellInfo(key)
        name,texture=n,asset
    end
    name=name or tostring(key)
    local hint=hints[name]
    if texture then t:SetTexture(texture) t:SetTexCoord(.05,.95,.05,.95)
    else icon(t,r.art or hint and hint[1] or 7) end
    return name,r.kind or hint and hint[2]
end
local function banner(f,r)
    local name,kind=describe(r,f.icon)
    local school=D.school[kind]
    local id=r.id or type(r.key)=="number" and r.key
    paint(f.name,name~="" and name or L("添加规则"),T.selected)
    paint(f.kind,school and L(school[1]) or L("自定义减益"),
        school and {school[2],school[3],school[4]} or T.light)
    paint(f.source,(r.fixed and L("内置规则") or L("角色规则"))..(id and " · "..id or ""),T.warm)
    local n=bosses[r.boss]
    for _,e in ipairs(D.encounters) do
        if r.boss==e.boss[1] or r.boss==e.boss[2] then n=e.id==26180 and 2 or 3 end
    end
    show(f.bossArt,n) show(f.scene,n)
    if n then
        piece(f.bossArt,n*120,88,114,63)
        piece(f.scene,(n==1 and 1 or n==2 and 2 or 0)*166,0,160,82)
    end
end
local function read(f)
    local key=trim(f.effect:GetText())
    if string.find(key,"^%d+$") then key=tonumber(key) end
    return {zone=trim(f.zone:GetText()),boss=trim(f.boss:GetText()),key=key,mode=f.blocked and "block" or modes[f.rank]}
end
local function strategy(f)
    local locked=f.current and f.current.fixed
    show(f.first.dot,not f.blocked)
    show(f.block.dot,f.blocked)
    show(f.choice,not f.blocked)
    f.choice.selectedValue=ranks[f.rank]
    paint(f.choice.text,ranks[f.rank],T.selected)
    for _,b in ipairs({f.first,f.block,f.choice}) do
        if locked then b:Disable() else b:Enable() end
    end
    f.note:SetText(f.blocked and L("会同时移除此效果的技能也会被拦截。") or L("1 级最优先。同级时，生命值百分比低的成员优先。"))
end
local function ask(f,msg,fn)
    f.pending=fn
    for _,box in ipairs(f.fields) do box:ClearFocus() end
    f.question:SetText(msg)
    f.veil:Show()
end
local function guard(f,fn)
    if f.pending then return end
    local r=read(f)
    if not (f.current and f.current.fixed) and (not same(f.original,r) or r.mode~=f.original.mode) then
        ask(f,L("放弃尚未保存的修改？"),fn)
    else fn() end
end
local function draw(f)
    local y,group=5
    f.priorityHead:Hide() f.blockHead:Hide()
    for i,b in ipairs(f.rows) do
        local r=f.entries[f.offset+i]
        b.rule=r
        show(b,r)
        if r then
            if group~=(r.mode=="block") then
                group=r.mode=="block"
                local h=group and f.blockHead or f.priorityHead
                h:ClearAllPoints()
                if i>1 then y=y+6 end
                place(h,f.list,6,y,273,32) h:Show()
                y=y+32
            end
            local selected=r==f.current
            b:ClearAllPoints()
            place(b,f.list,6,y,273,59)
            show(b.selection,selected)
            local name=describe(r,b.icon)
            paint(b.name,name,selected and T.pale or T.white)
            paint(b.scope,r.zone..(r.art==3 and "" or " · "..r.boss),T.hint)
            paint(b.rank,D.levels[r.mode] and string.format(L("%d 级"),grade(r)) or r.fixed and L("内置") or "",T.pale)
            show(b.lock,r.fixed)
            y=y+59
        end
    end
    show(f.prev,f.offset>0)
    show(f.nextPage,f.offset+5<f.total)
end
local function selectRule(f,r)
    f.current=r
    f.loading=true
    local locked=r and r.fixed
    local v=r or {zone=GetRealZoneText and GetRealZoneText() or "",boss="",key="",mode="first"}
    if not r and UnitExists("target") and not UnitIsPlayer("target") and UnitCanAttack("player","target") then
        v.boss=UnitName("target") or ""
    end
    for _,box in ipairs(f.fields) do
        box:ClearFocus()
        box:SetText(tostring(v[box.field]))
        box:EnableMouse(not locked)
        box:SetTextColor(unpack(locked and T.hint or T.white))
    end
    f.blocked=v.mode=="block"
    f.rank=D.levels[v.mode] or 1
    f.original=read(f)
    f.loading=nil
    paint(f.heading,r and L("规则详情") or L("添加规则"),T.warm)
    f.save:SetEnabledDF(not locked)
    f.remove:SetEnabledDF(r and not locked)
    f.status:SetText("")
    banner(f,v)
    strategy(f)
    draw(f)
    if not r then f.effect:SetFocus() end
end
local function reload(f,wanted)
    f.pending=nil f.veil:Hide()
    f.entries=collect()
    local n=0
    local index=1
    for i,r in ipairs(f.entries) do
        if D.levels[r.mode] then n=n+1 end
        if same(r,wanted) then index=i end
    end
    f.total=table.getn(f.entries)
    f.offset=math.max(0,index-5)
    paint(f.priorityHead.count,tostring(n),T.hint)
    paint(f.blockHead.count,tostring(f.total-n),T.hint)
    selectRule(f,f.entries[index])
end
local function save(f)
    local old=f.current
    if old and old.fixed then return end
    local r=read(f)
    local function fail(msg) paint(f.status,L(msg),T.red) end
    if r.zone=="" or r.boss=="" or r.key=="" then return fail("请填写减益、区域和首领。") end
    if type(r.key)=="number" and (r.key<1 or r.key>2147483647) then return fail("无效的法术 ID") end
    for _,e in ipairs(D.encounters) do
        if r.key==e.id or ((r.key==e.effect[1] or r.key==e.effect[2]) and (r.boss==e.boss[1] or r.boss==e.boss[2])) then
            return fail("内置保护不可覆盖。")
        end
    end
    for _,other in ipairs(f.entries) do
        if other~=old and same(r,other) then return fail("规则已存在，请直接修改。") end
    end
    local function commit()
        D:WriteRule(old,r)
        reload(f,r)
        paint(f.status,L("规则已保存"),T.green)
    end
    if old and old.mode=="block" and (r.mode~="block" or not same(old,r)) then
        ask(f,L("解除原有的黑名单保护？"),commit)
    else commit() end
end
local function group(p,label,block)
    local h=CreateFrame("Frame",nil,p)
    DFUI.CreatePanelRowHeader(h,32)
    text(h,9,0,191,32,15,L(label),block and T.red or T.selected)
    h.count=text(h,202,0,62,32,13,"",T.hint,"RIGHT")
    return h
end
local function buildList(f)
    local p=inset(f,12,59,285,386)
    f.list=p f.rows={}
    f.priorityHead=group(p,"优先驱散")
    f.blockHead=group(p,"黑名单",true)
    local function scroll(step)
        f.offset=math.max(0,math.min(f.total-5,f.offset+step))
        draw(f)
    end
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function() scroll(arg1>0 and -1 or 1) end)
    local function arrow(x,label,step)
        local b=place(DFUI.tools.CreateButton(f,label,29,28,true),f,x,26,29,28)
        DFUI.gui.SettingsSkin.Button(b,false)
        b:SetScript("OnClick",function() scroll(step) end)
        return b
    end
    f.prev=arrow(233,"<",-5) f.nextPage=arrow(263,">",5)
    for i=1,5 do
        local b=CreateFrame("Button",nil,p)
        b.selection=tex(b,0,0,273,59,"BACKGROUND")
        piece(b.selection,1,368,292,37)
        local hover=tex(b,0,0,273,59,"HIGHLIGHT")
        piece(hover,1,410,292,37)
        hover:SetBlendMode("ADD")
        b.icon=framedIcon(b,10,11,37)
        b.name=text(b,58,7,146,23,15,"")
        b.scope=text(b,58,30,209,21,12,"")
        b.rank=text(b,216,10,50,20,12,"",T.pale,"RIGHT")
        b.lock=tex(b,202,12,14,14)
        piece(b.lock,0,226,16,16)
        b:SetScript("OnClick",function()
            local r=b.rule
            if r~=f.current then guard(f,function() selectRule(f,r) end) end
        end)
        b:SetScript("OnEnter",function()
            local r=b.rule
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetText(tostring(r.key),1,.82,0)
            GameTooltip:AddLine(r.zone.." · "..r.boss,1,1,1)
            GameTooltip:AddLine(r.fixed and L("内置规则") or L("角色规则"),1,.82,0)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        f.rows[i]=b
    end
end
local function radio(f,p,y,block)
    local b=place(CreateFrame("Button",nil,p),p,18,y,242,31)
    local ring=tex(b,0,6,20,20)
    piece(ring,0,248,116,116)
    b.dot=tex(b,0,6,20,20,"OVERLAY")
    piece(b.dot,120,248,116,116)
    text(b,26,0,209,31,14,block and L("加入黑名单") or L("优先驱散"),block and T.red or T.white)
    b:SetScript("OnClick",function()
        f.blocked=block
        f.status:SetText("")
        strategy(f)
    end)
    return b
end
local function buildDetail(f)
    local skin=DFUI.gui.SettingsSkin
    local p=inset(f,306,59,437,386)
    local bannerFrame=inset(p,7,7,423,84)
    f.scene=tex(bannerFrame,1,1,421,82,"BORDER")
    f.scene:SetAlpha(.24)
    f.bossArt=tex(bannerFrame,292,7,127,71,"OVERLAY")
    f.icon=framedIcon(bannerFrame,15,17,50)
    f.name=text(bannerFrame,80,14,215,29,19,"")
    f.kind=text(bannerFrame,80,43,84,22,13,"")
    f.source=text(bannerFrame,166,43,128,22,13,"")
    f.fields={}
    local function field(key,label,y)
        text(p,18,y,76,28,14,L(label),T.selected)
        local box=place(DFUI.tools.CreateEditBox(p,321,28,nil,nil,128),p,96,y,321,28)
        box:SetBackdrop(nil)
        -- CommonForms uses a mirrored end cap and a one-pixel centre strip.
        piece(tex(box,-5,-4,13,36,"BACKGROUND"),240,248,38,108)
        piece(tex(box,8,-4,305,36,"BACKGROUND"),282.5,248,0,108)
        piece(tex(box,313,-4,13,36,"BACKGROUND"),278,248,-38,108)
        box.field=key=="effect" and "key" or key
        box:SetTextInsets(8,8,1,1)
        box:SetFont(T.face,14,"")
        box:SetScript("OnEscapePressed",function() box:ClearFocus() end)
        box:SetScript("OnTextChanged",function()
            -- SetText can notify after loading ends. Read-only fields never
            -- own the built-in icon, school, encounter ID or rule source.
            if f.loading or not f.original or (f.current and f.current.fixed) then return end
            f.status:SetText("")
            banner(f,read(f))
        end)
        if key=="effect" then
            box:SetScript("OnEnter",function()
                GameTooltip:SetOwner(box,"ANCHOR_TOP")
                GameTooltip:SetText(L("完整名称或法术 ID"))
                GameTooltip:Show()
            end)
            box:SetScript("OnLeave",function() GameTooltip:Hide() end)
        end
        table.insert(f.fields,box)
        f[key]=box
    end
    field("effect","减益效果",105)
    field("zone","所在区域",141)
    field("boss","首领",177)
    text(p,136,213,165,26,14,L("驱散策略"),T.pale,"CENTER")
    skin.Divider(p,20,226,302)
    skin.Divider(p,301,226,21)
    f.first=radio(f,p,245,false)
    f.block=radio(f,p,279,true)
    p.dfSettingsRoot=true
    f.choice=place(DFUI.tools.CreateIndiDropDown(p,ranks[1],ranks,135,29,function(v)
        for i,s in ipairs(ranks) do if s==v then f.rank=i end end
        f.status:SetText("")
        strategy(f)
    end),p,282,246,135,29)
    p.dfSettingsRoot=nil
    skin.MenuArrow(f.choice)
    f.choice.text.base,f.choice.text.space=13,95
    skin.Divider(p,19,314,20)
    f.note=text(p,19,323,398,55,13,"",T.previewNote)
    f.note:SetJustifyV("TOP")
end
local function build()
    local f=DFUI.CreatePaperDollFrame("DFUIDispelManager",UIParent,755,490,1)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    icon(f.portrait,0)
    text(f,60,0,635,21,15,L("驱散助手"),T.selected,"CENTER")
    text(f,72,22,161,37,15,L("驱散规则"),T.warm,"CENTER")
    f.heading=text(f,306,22,437,37,15,L("规则详情"),T.warm,"CENTER")
    local close=DFUI.CreateRedButton(f,"close",function() D:ToggleManager() end,f)
    close:SetWidth(23) close:SetHeight(23)
    buildList(f)
    buildDetail(f)
    local function action(p,x,y,w,s,fn)
        local b=DFUI.CreateActionButton(p,w,s,fn,32)
        b:SetLabel(s,14)
        return place(b,p,x,y,w,32)
    end
    f.add=action(f,12,451,122,L("添加规则"),function() guard(f,function() selectRule(f,nil) end) end)
    f.status=text(f,139,451,372,32,13,"",T.green,"CENTER")
    f.remove=action(f,518,451,93,DELETE or L("删除"),function()
        local r=f.current
        if not r or r.fixed then return end
        ask(f,L("删除此规则？").."  "..tostring(r.key),function()
            D:WriteRule(r,nil)
            reload(f)
            paint(f.status,L("规则已删除"),T.green)
        end)
    end)
    f.save=action(f,621,451,122,L("保存规则"),function() save(f) end)
    local veil=CreateFrame("Frame",nil,f)
    f.veil=veil
    veil:SetAllPoints(f) veil:SetFrameLevel(f:GetFrameLevel()+16)
    veil:EnableMouse(true)
    veil:Hide()
    local dim=tex(veil,0,0,755,490)
    dim:SetTexture(DFUI:GetInfoOrCons("tex").."interface\\ui-background-marble.blp")
    dim:SetAlpha(.72)
    local dialog=place(DFUI.CreatePaperDollFrame(nil,veil,390,134,2),veil,182,178,390,134)
    text(dialog,20,1,350,21,14,L("驱散助手"),T.selected,"CENTER")
    f.question=text(dialog,16,27,358,60,14,"",T.warm,"CENTER")
    local function answer(yes)
        local fn=f.pending
        f.pending=nil veil:Hide()
        if yes and fn then fn() end
    end
    f.yes=action(dialog,78,92,114,OKAY or L("确定"),function() answer(true) end)
    f.no=action(dialog,198,92,114,CANCEL or L("取消"),function() answer(false) end)
    -- Escape is routed through a child so a dirty editor stays visible.
    local esc=CreateFrame("Frame","DFUIDispelEscape",f)
    esc:Hide()
    table.insert(UISpecialFrames,"DFUIDispelEscape")
    esc:SetScript("OnHide",function()
        if not f:IsVisible() then return end
        esc:Show()
        if f.pending then answer(false) else D:ToggleManager() end
    end)
    f:SetScript("OnShow",function() esc:Show() end)
    f:SetScript("OnHide",function()
        esc:Hide()
        f:StopMovingOrSizing()
        for _,box in ipairs(f.fields) do box:ClearFocus() end
        if f.choice.popup:IsShown() then DFUI.tools.CloseDropDown() end
    end)
    f.ReloadRules=reload
    return f
end
function D:ToggleManager()
    if not self.manager then self.manager=build() end
    local f=self.manager
    if f:IsShown() then guard(f,function() f:Hide() end)
    else
        f:SetScale(math.min(1,(UIParent:GetWidth()-30)/755,(UIParent:GetHeight()-40)/490))
        reload(f,f.current)
        f:Show()
    end
end
function D:AnchorEntry()
    local b=self.entry
    if not b or (DFUI.Interaction and DFUI.Interaction.mode) then return end
    local size=Minimap:GetWidth() or 180
    local ratio=DFUI:UIParentToFrameScale(b)/DFUI:UIParentToFrameScale(Minimap)
    b:ClearAllPoints()
    b:SetPoint("CENTER",Minimap,"BOTTOMLEFT",math.floor(size*.1+.5)*ratio,math.floor(size*2/9+.5)*ratio)
end
function D:CreateManagerEntry()
    if self.entry or not Minimap then return end
    local id="DFUIDispelButton"
    local b=CreateFrame("Button",id,UIParent)
    self.entry=b
    b:SetWidth(40) b:SetHeight(40)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+5)
    b:SetClampedToScreen(true)
    DFUI:GetEnv().HookScript(Minimap,"OnSizeChanged",function()
        if not (DFUI_FRAMEPOS and DFUI_FRAMEPOS[id]) then D:AnchorEntry() end
    end)
    local t=tex(b,1,1,38,38)
    icon(t,0)
    DFUI.AddPortraitRing(t,b,43)
    local glow=tex(b,-2,-2,44,44,"HIGHLIGHT")
    piece(glow,300,248,114,114)
    glow:SetBlendMode("ADD")
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnMouseDown",function() b.moved=nil end)
    b:SetScript("OnDragStart",function() b.moved=true GameTooltip:Hide() end)
    b:SetScript("OnClick",function()
        if b.moved or (DFUI.Interaction and DFUI.Interaction.mode) then return end
        D:ToggleManager()
    end)
    b:SetScript("OnEnter",function()
        GameTooltip:SetOwner(b,"ANCHOR_LEFT")
        GameTooltip:SetText(L("驱散助手"),1,.82,0)
        GameTooltip:AddLine(L("左键管理驱散规则"),1,1,1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local editor=DFUI.Interaction and DFUI.Interaction.editor
    if DFUI:ApplyFramePos(b,DFUI_FRAMEPOS and DFUI_FRAMEPOS[id]) then
        if editor and editor.collect then editor:ReplayLayout() end
    else self:AnchorEntry() end
end
