-- Adventure Guide. The journal is built only on first use. Never poll or select a quest.
setfenv(1,DFUI:GetEnv())
local T,N=DFUI.Typography,DFUI.Tweaks
local tex=DFUI:GetInfoOrCons("tex")
local cn=GetLocale()=="zhCN" or GetLocale()=="zhTW"
local function L(zh,en) if cn then return zh else return en end end
local function name(row) return L(row[1],row[2]) end
local function enemy(row) return L(row[4],row[5]) end
local function place(o,p,x,y,w,h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    o:SetWidth(w)
    o:SetHeight(h)
    return o
end
local A=DFUI.Adventure
local crop=A.Crop
local guide
local function paint(t,key)
    local a=type(key)=="table" and key or A.art[key]
    if not a then t:SetTexture(nil) return end
    t:SetTexture(a[1])
    t:SetTexCoord(a[2],a[3],a[4],a[5])
end
local function image(p,layer,key,x,y,w,h)
    local t=place(p:CreateTexture(nil,layer),p,x,y,w,h)
    if key then paint(t,key) end
    return t
end
local function fill(p,layer,x,y,w,h,r,g,b,a)
    local t=image(p,layer,nil,x,y,w,h)
    t:SetTexture(r,g,b,a)
    return t
end
local function label(p,role,value,x,y,w,h,align,size)
    local s=place(p:CreateFontString(nil,"OVERLAY"),p,x,y,w,h)
    T.Apply(s,role,nil,nil,size)
    s:SetJustifyH(align or "CENTER")
    s:SetJustifyV("MIDDLE")
    s:SetText(value or "")
    return s
end
local function journal(d)
    local states={}
    local ids=N:JournalIDs()
    for i=1,GetNumQuestLogEntries() or 0 do
        local title,level,tag,header,collapsed,done=N.JournalTitle(i)
        if title and not header then
            local id
            if GetQuestLink then
                local ok,link=pcall(GetQuestLink,i)
                if ok and type(link)=="string" then
                    local _,_,key=string.find(link,"|Hquest:(%d+)")
                    if key then id=tonumber(key) end
                end
            end
            id=id or N.JournalID(i,title,ids)
            if id and d.quests[id] then
                states[id]=N.JournalComplete(done) and L("可交付","Turn in") or
                    (done==-1 and L("已失败","Failed") or L("进行中","Active"))
            end
        end
    end
    if type(pfQuest_history)=="table" then
        for id in pairs(d.quests) do
            if not states[id] and pfQuest_history[id] then states[id]=L("已交付","Completed") end
        end
    end
    return states
end
local classFlags={WARRIOR=1,PALADIN=2,HUNTER=4,ROGUE=8,PRIEST=16,SHAMAN=64,MAGE=128,WARLOCK=256,DRUID=1024}
local function status(d,id,states)
    if states[id] then return states[id] end
    local q=d.quests[id]
    local _,class=UnitClass("player")
    local bit=classFlags[class]
    if q[5]>0 and bit and math.mod(math.floor(q[5]/bit),2)==0 then
        if q[5]==2 then return L("圣骑士","Paladin") end
        return L("职业限定","Class restricted")
    end
    if (UnitLevel("player") or 0)<q[4] then return L("需等级 ","Min. ")..q[4] end
    if id==2040 then return L("可选引导","Optional intro") end
    if q[11] then
        for _,parent in ipairs(q[11]) do
            if not states[parent] then return L("前置未确认","Check chain") end
        end
    elseif q[6]>0 and not states[q[6]] then return L("前置未确认","Check chain") end
    if string.sub(q[7],1,1)=="I" then return L("物品起始","Item start") end
    return L("未确认","Unknown")
end

-- The EJ highlights are additive masks. Keep them on the button's chosen
-- layer, below its icon and text, even on clients that draw HIGHLIGHT last.
function A.Hover(b,t,alpha)
    b.glows=b.glows or {}
    table.insert(b.glows,t)
    t:SetBlendMode("ADD")
    t:SetAlpha(alpha or .35)
    if b.hovering then t:Show() else t:Hide() end
    return t
end
local function cancelItem(b)
    if not b.pendingItem then return end
    b.pendingItem=nil
    b:SetScript("OnUpdate",nil)
end
function A.ClearHover(b)
    cancelItem(b)
    b.hovering=nil
    if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    if not b.glows then return end
    for i=table.getn(b.glows),1,-1 do
        table.remove(b.glows):Hide()
    end
end
local function hover(b,on)
    b.hovering=on
    if b.glows then
        for _,t in ipairs(b.glows) do
            if on then t:Show() else t:Hide() end
        end
    end
end
local function itemLink(id)
    return "item:"..id..":0:0:0"
end
local function itemInfo(id)
    if not GetItemInfo then return end
    local title,_,_,_,_,_,_,kind=GetItemInfo(id)
    return title,DFUI.Equipment.equipSlot[kind],kind
end
local function wearable(slot,kind)
    -- Neck, rings, trinkets and relics compare but have no model to preview.
    return slot and slot~=2 and slot~=11 and slot~=13 and kind~="INVTYPE_RELIC"
end
local function overlaps(frame)
    local l,b,r,t=DFUI.HUDBounds(frame)
    if not l then return end
    local x,y,u,v=DFUI.HUDBounds(guide)
    return x and l<u+55 and r>x-12 and b<v+14 and t>y-36
end
local function tryOn(id)
    if not DressUpItemLink then return end
    GameTooltip:Hide()
    DressUpItemLink(itemLink(id))
    -- The journal is DIALOG strata. Don't move either of the player's windows.
    if DressUpFrame and DressUpFrame:IsVisible() and
        (overlaps(DressUpFrame) or overlaps(_G.DFUI_DressUpDetails)) then
        if not guide.dressHook then
            HookScript(DressUpFrame,"OnHide",function()
                if guide.resumeDress then guide:Show() end
            end)
            guide.dressHook=true
        end
        guide.resumeDress=true
        guide:Hide()
    end
end
-- Request only the hovered item. A pooled row can change before the server replies.
local function awaitItemHeader(id,unavailable)
    GameTooltip:SetText(name(guide.d.item[id]),1,.82,0)
    if unavailable then
        GameTooltip:AddLine(L("物品数据暂不可用，请重新悬停。","Item unavailable. Hover again to retry."),1,.75,.4)
    else
        GameTooltip:AddLine(L("正在读取物品信息…","Loading item information…"),1,1,1)
    end
    GameTooltip:Show()
end
local function awaitItem()
    local b=this
    local s=b.pendingItem
    if not s or s.id~=b.item or not b.hovering or not b:IsVisible() or not GameTooltip:IsOwned(b) then
        cancelItem(b)
        return
    end
    s.elapsed=s.elapsed+arg1
    if s.elapsed<.1 then return end
    s.wait=s.wait+s.elapsed
    s.elapsed=0
    local title,slot,kind=itemInfo(s.id)
    if title then
        cancelItem(b)
        if s.preview and wearable(slot,kind) then tryOn(s.id)
        else b:GetScript("OnEnter")() end
    elseif s.wait>=3 then
        cancelItem(b)
        awaitItemHeader(s.id,true)
    end
end
local function button(p,x,y,w,h,action,hint)
    local b=place(CreateFrame("Button",nil,p),p,x,y,w,h)
    b.action,b.hint=action,hint
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function()
        if b.item and arg1=="LeftButton" and not (IsAltKeyDown and IsAltKeyDown()) and
            (IsShiftKeyDown() or IsControlKeyDown()) and DressUpItemLink then
            local title,slot,kind=itemInfo(b.item)
            if not title then
                if not b.pendingItem then b:GetScript("OnEnter")() end
                local s=b.pendingItem
                if s then s.preview=true end
                return
            end
            if wearable(slot,kind) then cancelItem(b) tryOn(b.item) return end
        end
        cancelItem(b)
        GameTooltip:Hide()
        if arg1=="RightButton" then
            if b.item then guide.search(name(guide.d.item[b.item])) end
        elseif b.item and IsAltKeyDown and IsAltKeyDown() then
            guide.go("star:"..b.item)
        elseif type(b.action)=="function" then b.action(b)
        elseif b.action then guide.go(b.action,b) end
    end)
    b:SetScript("OnEnter",function()
        cancelItem(b)
        hover(b,true)
        if not b.item and not b.hint then return end
        GameTooltip:SetOwner(b,b.tipAnchor or "ANCHOR_RIGHT")
        if b.item then
            local it=guide.d.item[b.item]
            local title,slot,kind=itemInfo(b.item)
            if not title and GetItemInfo then
                local scan=DFUI_Libs.libtipscan:GetScanner("AdventureGuide")
                pcall(scan.SetHyperlink,scan,itemLink(b.item))
                title,slot,kind=itemInfo(b.item)
                if not title then
                    b.pendingItem={id=b.item,elapsed=0,wait=0}
                    b:SetScript("OnUpdate",awaitItem)
                    awaitItemHeader(b.item)
                    return
                end
            end
            if title and GameTooltip.SetHyperlink then
                -- The standard SetHyperlink hook feeds DFUI.ItemCompare, including alwaysCompare.
                GameTooltip:SetHyperlink(itemLink(b.item))
                if slot and DFUI.ItemCompare.collecting and not DFUI.tempDB.ItemCompare.alwaysCompare then
                    GameTooltip:AddLine(L("按住 Shift 对比装备","Hold Shift to compare"),1,.82,0)
                end
                if wearable(slot,kind) and DressUpItemLink then
                    GameTooltip:AddLine(L("Shift+左键试穿","Shift-click to try on"),1,.82,0)
                end
            else
                GameTooltip:SetText(name(it),1,.82,0)
                GameTooltip:AddLine(L("物品编号 ","Item ID ")..b.item,1,1,1)
                if it[5]>0 then GameTooltip:AddLine(L("物品等级 ","Item level ")..it[5],1,1,1) end
                if it[6]>0 then GameTooltip:AddLine(L("需要等级 ","Requires level ")..it[6],1,1,1) end
            end
            if b.hint and b.hint~=name(it) then GameTooltip:AddLine(b.hint,1,.9,.65,1) end
            local star=guide.stars[b.item] and L("Alt+单击取消收藏","Alt-click to remove favorite") or L("Alt+单击收藏","Alt-click to favorite")
            GameTooltip:AddLine(star..L("，右键搜索",", right-click to search"),1,.82,0)
        else GameTooltip:SetText(b.hint,1,.85,.4) end
        GameTooltip:Show()
    end)
    local function leave()
        cancelItem(b)
        hover(b,nil)
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    return b
end
A.L,A.place,A.image,A.paint,A.label,A.button=L,place,image,paint,label,button

-- A wheel scroll can rebind a row without another OnEnter from the client.
-- Only restore a highlight after the new content and hit rectangle are ready.
function A.RefreshHover(b)
    b:GetScript("OnLeave")()
    if b:IsVisible() and GetMouseFocus and GetMouseFocus()==b and
       (not MouseIsOver or MouseIsOver(b)) then
        b:GetScript("OnEnter")()
    end
end

-- Both the normal and highlight sprites contain the round portrait socket.
-- Reflect the straight right half about the centre with matching UVs at the join.
local function strip(key)
    return {crop(key,325,0,-163,55),crop(key,163,0,162,55)}
end
A.bossStrip=strip("BossButton-Up")
local bossLight=strip("BossButton-Highlight")

-- The five cutouts and the journal illustrations share the same baseline.
local function portrait(x,y,model,stock)
    return {tex.."guide\\v2-faces.tga",x/256,(x+64)/256,y/256,(y+64*60/67)/256,
        tex.."guide\\temporaryportrait-"..model..".blp",
        "Interface\\CharacterFrame\\TemporaryPortrait-"..stock}
end
local portraits={
    [1]=portrait(1,1,"male-gilnean","Male-Human"),[3]=portrait(67,1,"male-kultiran","Male-Human"),
    [11]=portrait(133,1,"female-human","Female-Human"),[12]=portrait(1,67,"male-human","Male-Human"),
    [13]=portrait(67,67,"male-scourge","Male-Scourge")
}
local skull="Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
function A.DrawBossPortrait(t,parent,i,x,y)
    local face=portraits[i]
    local a=face or A.art["boss"..i]
    t:SetVertexColor(1,1,1)
    t:SetBlendMode("BLEND")
    -- On 1.12 a failed SetTexture can leave the previous atlas bound.
    -- Never apply a new UV rectangle until the texture is known to be loaded.
    if a and DFUI.TrySetTexture(t,a[1]) then
        t:SetTexCoord(a[2],a[3],a[4],a[5])
        if face then return place(t,parent,x+15,y-10,67,60) end
        return place(t,parent,x-2,y-14,128,64)
    end
    -- /reload can see the new Lua before the client indexes the new sheet.
    if face and (DFUI.TrySetTexture(t,face[6]) or DFUI.TrySetTexture(t,face[7])) then
        -- The original BLP has a black matte. ADD leaves the paper visible.
        t:SetBlendMode("ADD")
        t:SetVertexColor(.8,.8,.8)
        t:SetTexCoord(0,1,0,60/67)
        return place(t,parent,x+15,y-10,67,60)
    end
    if DFUI.TrySetTexture(t,skull) then
        t:SetTexCoord(0,1,0,1)
        return place(t,parent,x+29,y+9,39,39)
    end
    local default=A.art.fallback
    if DFUI.TrySetTexture(t,default[1]) then
        t:SetTexCoord(default[2],default[3],default[4],default[5])
        return place(t,parent,x-2,y-14,128,64)
    end
    t:SetTexture(nil)
end

-- One persistent 10.1 scrollbar per page. Only the row index is snapped during a drag.
function A.Scrollbar(page,move)
    local bar
    local function seek(offset)
        if not bar:IsShown() then return end
        local index=math.min(bar.lastMaxOffset,math.max(0,math.floor(offset+.5)))
        if index~=bar.lastOffset then move(index) end
    end
    local function step(delta)
        if bar:IsShown() and not bar.thumb.dragging then seek(bar.lastOffset+delta) end
    end
    local function drag(ratio)
        seek(ratio*bar.lastMaxOffset)
        local track,thumb=bar.track,bar.thumb
        if thumb.dragging then
            local travel=track:GetTop()-track:GetBottom()-thumb:GetHeight()
            thumb:ClearAllPoints()
            thumb:SetPoint("TOP",track,"TOP",0,-ratio*travel)
        end
    end
    bar=DFUI.CreateMinimalScrollbar(page,page,{
        textures=DFUI.MinimalScrollAtlas,slim=true,width=17,arrowH=11,gap=3,
        arrowTopPad=0,arrowBotPad=0,thumbMinH=34,disabledAlpha=.35,
        onScrollDelta=step,onScrollAbs=drag,
    })
    bar:Hide()
    local thumb,track=bar.thumb,bar.track
    local function wheel() step(-arg1) end
    for _,target in ipairs({page,bar,track,thumb,bar.upButton,bar.downButton}) do
        target:EnableMouseWheel(true)
        target:SetScript("OnMouseWheel",wheel)
    end
    for _,arrow in ipairs({bar.upButton,bar.downButton}) do
        arrow:SetHitRectInsets(0,0,-2,-2)
    end
    track:EnableMouse(true)
    track:SetHitRectInsets(-4,-4,0,0)
    track:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" then return end
        local _,y=GetCursorPosition()
        y=y/track:GetEffectiveScale()
        if y>thumb:GetTop() then step(-bar.rows)
        elseif y<thumb:GetBottom() then step(bar.rows) end
    end)
    HookScript(thumb,"OnMouseUp",function()
        bar.UpdateThumb(bar.lastOffset,bar.lastMaxOffset,bar.rows,bar.rows+bar.lastMaxOffset)
    end)
    function bar:SetRows(x,y,height,offset,limit,rows)
        if limit<=0 then self:Hide() return end
        if self.leftX~=x or self.topY~=y or self.span~=height then
            self.leftX,self.topY,self.span=x,y,height
            place(self,page,x-.5,y+3,17,height-6)
        end
        self.rows=rows
        self:Show()
        self.UpdateThumb(offset,limit,rows,limit+rows)
        self.upButton:EnableMouse(offset>0)
        self.downButton:EnableMouse(offset<limit)
    end
    return bar
end

local function inset(f,x,y,w,h,nav)
    local function part(key,l,t,width,height)
        local a=DFUI.LargeWindowArt[key]
        local o=image(f,nav and "BORDER" or "ARTWORK",nil,x+l,y+t,width,height)
        o:SetTexture(tex.."large\\"..a[1]..".tga")
        o:SetTexCoord(a[2],a[3],a[4],a[5])
        return o
    end
    if not nav then
        part("itl",0,0,6,6) part("it",6,0,w-12,3) part("itr",w-6,0,6,6)
    end
    local top=nav and 0 or 6
    part("il",0,top,3,h-top-6)
    part("ibl",0,h-6,6,6)
    local right=part("ir",w-3,top,3,h-top-6)
    local bottom=part("ib",6,h-3,w-12,3)
    local corner=part("ibr",w-6,h-6,6,6)
    if nav then
        return function(width)
            place(right,f,x+width-3,y,3,h-6)
            bottom:SetWidth(width-12)
            place(corner,f,x+width-6,y+h-6,6,6)
        end
    end
end
local function panel(f)
    -- The 2x atlas has its solid edges at 27, 36, 138 and 52 texels.
    -- Align those edges to the 800 x 496 body, leaving the shadow outside.
    image(f,"BACKGROUND","rock",0,20,800,473)
    image(f,"BACKGROUND","rock",2,493,796,3)
    -- As in largewindows.lua, keep rock, book and rim on distinct layers.
    -- The 1.12 client can batch same-layer textures out of creation order.
    image(f,"BORDER","portrait",-4,-8,56,56)
    image(f,"ARTWORK","mtlp",-14,-18,75,75)
    image(f,"BORDER","mt",61,-18,669,75)
    image(f,"BORDER","mtr",730,-18,75,75)
    image(f,"BORDER","ml",-14,57,75,412)
    image(f,"BORDER","mr",730,57,75,412)
    image(f,"BORDER","mbl",-14,469,32,32)
    image(f,"BORDER","mb",18,469,755,32)
    image(f,"BORDER","mbr",773,469,32,32)
    inset(f,4,60,792,431)
    -- Keep the recessed trim between the outer metal and the page corners.
    image(f,"OVERLAY","paperLeft",8,63,394,425)
    image(f,"OVERLAY","paperRight",402,63,391,425)
    label(f,"windowTitle",L("冒险指南","Adventure Guide"),60,0,680,21,nil,14)
    local close=DFUI.CreateRedButton(f,"close",function() f:Hide() end,f)
    place(close,f,777,0,21,22)
    close:SetHitRectInsets(0,0,0,0)
    f.right=place(CreateFrame("Frame",nil,f),f,402,63,391,425)
    local left=place(CreateFrame("Frame",nil,f),f,8,63,390,425)
    image(left,"BACKGROUND","LeftPageHeader",0,11,A.art.LeftPageHeader[6],A.art.LeftPageHeader[7])
    f.left=left
    local home=button(left,1,1,64,61,"home",L("死亡矿井概览","The Deadmines"))
    home:SetHitRectInsets(0,0,0,2)
    f.homeSeal=home
    f.sealIcon=image(home,"BACKGROUND",crop("cover",39,4,88,88),10,10,43,42)
    image(home,"BORDER","BossModelButton",0,0,64,61)
    A.Hover(home,image(home,"ARTWORK","BossModelButton",0,0,64,61),.35)
    f.headline=label(left,"headline",L("死亡矿井","The Deadmines"),69,16,175,24,"LEFT",16)
    f.headline:SetTextColor(unpack(T.pale))
    local area=button(left,256,13,100,25,"menu:area")
    image(area,"BACKGROUND",crop("FilterButtonUp",0,0,6,26),0,0,6,25)
    image(area,"BACKGROUND","_FilterButtonUp-Mid",6,0,88,25)
    image(area,"BACKGROUND",crop("FilterButtonUp",20,0,6,26),94,0,6,25)
    f.area=label(area,"groupTitle","",8,0,73,25,"LEFT",12)
    f.area:SetTextColor(unpack(T.pale))
    place(DFUI.MapStyle.Image(area,"down","OVERLAY"),area,84,11,8,5)
    A.Hover(area,image(area,"BORDER",crop("FilterButtonHighlight",0,0,9,26),0,0,9,25),.4)
    A.Hover(area,image(area,"BORDER","_FilterButtonHighlight-Mid",9,0,82,25),.4)
    A.Hover(area,image(area,"BORDER",crop("FilterButtonHighlight",17,0,9,26),91,0,9,25),.4)
    f.bosses={}
    for i=1,5 do
        local b=button(left,29,60+(i-1)*73,325,55)
        -- The first bust extends over the bottom of the instance seal's shadow.
        b:SetFrameLevel(home:GetFrameLevel()+1)
        b.select={}
        local x=0
        for j,tile in ipairs(A.bossStrip) do
            local w=tile[6]
            image(b,"BACKGROUND",tile,x,0,w,55)
            local light=image(b,"BORDER",bossLight[j],x,0,w,55)
            light:SetBlendMode("ADD")
            light:SetAlpha(.48)
            b.select[j]=light
            A.Hover(b,image(b,"BORDER",bossLight[j],x,0,w,55))
            x=x+w
        end
        b.pointer=image(b,"OVERLAY",nil,308,22,7,13)
        b.pointer:SetTexture(tex.."gui\\settings\\menu-arrow.tga")
        b.pointer:SetTexCoord(0,1, 1,1, 0,0, 1,0)
        b.pointer:SetBlendMode("ADD")
        b.face=image(b,"ARTWORK",nil,-2,-14,128,64)
        b.text=label(b,"groupTitle","",105,9,147,40,"LEFT",cn and T.section or T.body)
        b.num=label(b,"groupTitle","",254,18,24,22,"RIGHT",13)
        b.flag=image(b,"OVERLAY","quest",282,18,22,22)
        f.bosses[i]=b
    end
    f.rail=A.Scrollbar(left,function(offset) f.go("left:"..offset) end)
end

local areas={L("副本内部","Interior"),L("入口通道","Passage"),L("其他敌人","Others")}
local function selected(t,on) if on then t:Show() else t:Hide() end end
local function bosses(f)
    local s=f.st
    local multi=f.d.meta
    local k=multi and 1 or s.b==14 and 3 or s.b>=11 and 2 or 1
    f.area:SetText(multi and L("切换副本","Instances") or areas[k])
    f.rail:SetRows(367,51,360,s.left,k==1 and f.maxLeft or 0,5)
    for i,b in ipairs(f.bosses) do
        local n=({s.left,10,13})[k]+i
        if n>(multi and table.getn(f.d.boss) or ({10,13,14})[k]) then b:Hide()
        else
            local data=f.d.boss[n]
            local on=n==s.b and s.view~="home" and s.view~="quests" and s.view~="stars" and s.view~="all"
            for j,light in ipairs(b.select) do
                selected(light,on)
                b.glows[j]:SetAlpha(on and .12 or .35)
            end
            selected(b.pointer,on)
            local title=f.enemy(n)
            if multi then
                local size=T.Fit(title,145,T.face,cn and T.section or T.body,"",11)
                T.Apply(b.text,"groupTitle",nil,nil,size)
                title=DFUI.TruncateToWidth(title,145,b.text)
            elseif not cn and string.len(title)>16 then
                title=string.gsub(title," (.*)$","\n%1")
            end
            if not multi then T.Apply(b.text,"groupTitle",nil,nil,cn and T.section or T.body) end
            b.text:SetText(title)
            b.text:SetTextColor(unpack(on and T.white or T.pale))
            b.num:SetText(multi and data[8] or k==3 and "" or k==2 and i or n)
            b.num:SetTextColor(unpack(on and T.white or T.soft))
            local previous=b.action
            b.action="boss:"..n
            local has
            for _,id in ipairs(data[7]) do if f.allow(id) then has=true end end
            selected(b.flag,has)
            b.hint=f.enemy(n).."\n"..table.getn(data[6])..L(" 项主要掉落"," drops")
            if has then b.hint=b.hint..L(" · 有关联任务"," · Related quests") end
            if multi then A.LibraryPortrait(b.face,b,data,0,0)
            else A.DrawBossPortrait(b.face,b,n,0,0) end
            if multi and string.sub(data[9],1,1)=="~" or not multi and (portraits[n] or n==6) then
                b.hint=b.hint..L(" · 形象示意"," · Illustrative portrait")
            end
            b:Show()
            if b.hovering and previous~=b.action then A.RefreshHover(b) end
        end
    end
end
local function tabs(f)
    local nav=place(CreateFrame("Frame",nil,f),f,61,22,500,34)
    nav.resizeInset=inset(nav,-3,0,506,37,true)
    nav.bg=image(nav,"BACKGROUND",crop("navt",0,96,128,34),0,0,500,34)
    nav.bg:SetAlpha(.75)
    local level=nav:GetFrameLevel()
    local back=button(nav,0,2,44,30,"back",L("返回上页","Back"))
    back:SetFrameLevel(level+4)
    back:SetHitRectInsets(0,10,0,0)
    image(back,"BACKGROUND",crop("nav",278,97,44,30),0,0,44,30)
    A.Hover(back,image(back,"BORDER",crop("nav",278,97,44,30),0,0,44,30),.4)
    -- NavBarTemplate overlaps the overflow button by 18. Each arrow sits
    -- above the next body, with the hit boundary halfway across its metal.
    local x=44-18
    for i,w in ipairs({cn and 78 or 94,cn and 92 or 102,66}) do
        local b=button(nav,x,2,w,30,"home")
        b:SetFrameLevel(level+4-i)
        b:SetHitRectInsets(8,i==3 and -15 or -8,0,0)
        local mid=image(b,"BACKGROUND",crop("navt",0,32,128,30),0,0,w,30)
        local glow=A.Hover(b,image(b,"BORDER",crop("nav",1,84,128,34),0,0,w,30),.55)
        mid:SetAllPoints(b)
        glow:SetAllPoints(b)
        local tip=image(b,"ARTWORK",crop("nav",455,38,21,30),w,0,21,30)
        tip:ClearAllPoints()
        tip:SetPoint("LEFT",b,"RIGHT",0,0)
        local text=label(b,"groupTitle",i==1 and L("地下城","Dungeons") or L("死亡矿井","Deadmines"),16,0,w-22,30,nil,12)
        if i==1 then nav.root=b b.text=text b.action="catalog:d" end
        if i==2 then nav.instance=b b.text=text end
        if i==3 then
            f.crumb=b
            b.text,b.start=text,x
            text:SetTextColor(unpack(T.warm))
        end
        x=x+w
    end
    f.tabs={}
    for i,v in ipairs({"overview","loot","quests","map"}) do
        -- Clip the binding under the frame. The mouse target excludes the
        -- six-pixel outer shadow, including the overlap between neighbours.
        local b=button(f,800,104+55*(i-1),43,45,"view:"..v,({L("概览","Overview"),L("首领战利品","Loot"),L("副本任务与奖励","Quests"),L("副本地图","Map")})[i])
        b.tipAnchor="ANCHOR_LEFT"
        -- The 57-unit sprite has two rows of shared shadow at a 55-unit pitch.
        b.bg=image(b,"BACKGROUND",nil,0,-5,49,55)
        if i<3 then b.icon=image(b,"ARTWORK",nil,1,3,42,38)
        elseif i==3 then
            -- Use the small transparent quest silhouette as a soft outline
            -- on selected parchment. ADD drops the micro button's black mat.
            local shadow=image(b,"ARTWORK","quest",0,1,44,44)
            shadow:SetVertexColor(0,0,0)
            shadow:SetAlpha(.8)
            local mark=image(b,"OVERLAY",nil,6,3,32,38)
            mark:SetTexture(tex.."micromenu\\color_micro\\quest-regular.tga")
            mark:SetTexCoord(40/128,84/128,38/128,90/128)
            mark:SetBlendMode("ADD")
        else image(b,"ARTWORK",crop("map",8,0,48,32),3,8,38,28) end
        A.Hover(b,image(b,"BORDER",crop("Tab-Highlight",14,6,43,45),0,0,43,45))
        f.tabs[i]=b
    end
    x=13
    f.bottom={}
    for i,w in ipairs({104,113,92}) do
        local b=button(f,x,496,w,36,({"home","view:all","view:stars"})[i])
        b:SetHitRectInsets(4,8,0,7)
        b.parts={}
        for j=1,3 do
            local part=image(b,"BACKGROUND",nil,0,0,1,1)
            part.glow=A.Hover(b,image(b,"BORDER",nil,0,0,1,1),.3)
            part.glow:SetAllPoints(part)
            b.parts[j]=part
        end
        b.w=w
        b.text=label(b,"groupTitle",({L("地下城","Dungeons"),L("战利品图鉴","Loot Journal"),""})[i],4,0,w-12,28,nil,13)
        f.bottom[i]=b
        x=x+w-3
    end
end
local function topbar(f)
    local st=f.st
    local v=st.view
    local c=f.crumb
    local title=({quests=L("副本任务","Quests"),map=L("副本地图","Map"),item=L("物品来源","Item source"),all=L("全部战利品","All loot"),stars=L("收藏","Favorites")})[v]
    if v=="chain" then title=name(f.d.quests[st.step])
    elseif v=="world" then local n=f.d.nodes[st.node] title=L(n[4],n[5]) end
    local heading=title or f.enemy(st.b)
    local nav=c:GetParent()
    local width=0
    local catalog=v=="catalog"
    local kind=catalog and st.kind or f.meta[4]
    local category=kind=="r" and L("团队副本","Raids") or L("地下城","Dungeons")
    nav.root.action="catalog:"..kind
    nav.root.text:SetText(category)
    f.bottom[1].action=nav.root.action
    f.bottom[1].text:SetText(category)
    selected(nav.instance,not catalog)
    local instance=f.d.meta and name(f.meta) or L("死亡矿井","Deadmines")
    nav.instance.text:SetText(DFUI.TruncateToWidth(instance,nav.instance:GetWidth()-22,nav.instance.text))
    nav.instance.hint=nav.instance.text:GetText()~=instance and instance or nil
    nav.root:SetHitRectInsets(8,catalog and -15 or -8,0,0)
    if v~="home" and not catalog then
        c.text:SetWidth(500)
        c.text:SetText(heading)
        local measured=math.max(c.text:GetStringWidth() or 0,DFUI.MeasureWidth(heading,c.text))
        width=math.min(500-c.start-21,math.max(66,math.ceil(measured)+(cn and 30 or 38)))
        c:SetWidth(width)
        c.text:SetWidth(width-22)
        c.hint=measured>width-22 and heading or nil
        if c.hint then c.text:SetText(DFUI.TruncateToWidth(heading,width-22,c.text)) end
    end
    local span=catalog and 26+nav.root:GetWidth()+21 or c.start+width+21
    nav:SetWidth(span)
    nav.bg:SetWidth(span)
    nav.resizeInset(span+6)
    nav.instance:SetHitRectInsets(8,v=="home" and -15 or -8,0,0)
    c.action=(v=="world" or v=="item") and "back" or v=="chain" and "view:quests" or title and "home" or "view:overview"
    selected(c,v~="home" and not catalog)
    local current=({home=1,overview=1,quests=3,chain=3,map=4,world=4})[v] or 2
    for i,b in ipairs(f.tabs) do
        local state=i==current and "Selected" or "UnSelected"
        paint(b.bg,crop("Tab-"..state,14,1,49,55))
        if b.icon then paint(b.icon,"Tab-"..(i==1 and "Boss" or "Loot").."Icon-"..state) end
    end
    local count=0
    for id in pairs(f.stars) do if f.d.item[id] then count=count+1 end end
    f.bottom[3].text:SetText(L("收藏","Stars")..(count>0 and " ("..count..")" or ""))
    for i,b in ipairs(f.bottom) do
        local on=i==(v=="all" and 2 or v=="stars" and 3 or 1)
        local h,w=on and 36 or 30,b.w
        b:SetHeight(h)
        b.text:SetHeight(on and 28 or 22)
        for j,part in ipairs(b.parts) do
            local len=({35,w-72,37})[j]
            -- Split the three shared shadow columns without stretching the caps.
            local cut=j==1 and i>1 and 1 or 0
            len=len-cut-(j==3 and i<3 and 2 or 0)
            place(part,b,({0,35,w-37})[j]+cut,0,len,h)
            -- Leave the six covered rows behind the bottom metal. Sample
            -- the interior of the tile so filtering cannot pull in a seam.
            local src=crop("tab",j==2 and 12 or 1+cut,(on and {133,7,89} or {215,51,177})[j],j==2 and 32 or len,h)
            paint(part,src)
            paint(part.glow,src)
        end
        b.text:SetTextColor(unpack(on and T.white or T.gold))
    end
end

local function searchBar(f)
    local q=place(CreateFrame("EditBox",nil,f),f,580,29,210,20)
    q:SetAutoFocus(false) q:SetMaxLetters(64) q:SetTextInsets(19,19,0,0)
    image(q,"BACKGROUND","common-search-border-left",0,0,8,20)
    image(q,"BACKGROUND","common-search-border-middle",8,0,194,20)
    image(q,"BACKGROUND","common-search-border-right",202,0,8,20)
    image(q,"ARTWORK","common-search-magnifyingglass",4,4,12,12)
    local hint=label(q,"body",L("搜索首领、物品和任务","Search bosses, loot, quests"),19,0,169,20,"LEFT",12)
    T.Search(q,hint,12)
    local clear=button(q,190,1,18,18,"clear",L("清除搜索","Clear"))
    image(clear,"BORDER","common-search-clearbutton",3,3,12,12)
    A.Hover(clear,image(clear,"ARTWORK","common-search-clearbutton",3,3,12,12))
    f.query=q
    local pop=CreateFrame("Frame",nil,f)
    pop:SetFrameStrata("TOOLTIP")
    pop:EnableMouse(true) pop:EnableMouseWheel(true)
    pop:Hide()
    local bg=fill(pop,"BACKGROUND",0,0,1,1,.08,.07,.06,.99)
    bg:ClearAllPoints() bg:SetAllPoints(pop)
    local buttons={}
    for i=1,9 do
        local b=button(pop,0,0,1,1)
        b.text=label(b,"body","",0,0,1,1,"LEFT",12)
        local t=A.Hover(b,fill(b,"BORDER",0,0,1,1,1,.82,.1,1),.22)
        t:ClearAllPoints() t:SetAllPoints(b)
        buttons[i]=b
    end
    local list,offset,width
    local function show()
        local n=math.min(9,table.getn(list))
        pop:SetWidth(width) pop:SetHeight(n*27+8)
        for i,b in ipairs(buttons) do
            local r=list[i+offset]
            if r then
                place(b,pop,4,4+(i-1)*27,width-8,27)
                place(b.text,b,6,0,width-18,27)
                b.text:SetText(DFUI.TruncateToWidth(r[1],width-18,b.text))
                local previous=b.action
                b.action=r[2]
                b.hint=DFUI.MeasureWidth(r[1],T.face,12,"")>width-18 and r[1] or nil
                b.tipAnchor="ANCHOR_LEFT"
                b:Show()
                if b.hovering and previous~=b.action then A.RefreshHover(b) end
            else b:Hide() end
        end
        pop:Show()
    end
    pop:SetScript("OnMouseWheel",function()
        offset=math.max(0,math.min(table.getn(list)-9,offset-arg1))
        show()
    end)
    local function matches(value)
        local term=string.lower(value)
        local function add(row,id,action,kind,title)
            if string.find(string.lower(row[1].." "..row[2].." "..id),term,1,true) then
                table.insert(list,{kind.."  "..(title or name(row)).."  #"..id,action})
            end
        end
        A.FindInLibrary(term,list)
        local d=f.d
        if f.st.view=="catalog" then A.CatalogSearch(f,term,list)
        else
        for i,row in ipairs(d.boss) do add({row[4],row[5]},row[1],"pin:"..i,L("首领","Boss"),f.enemy(i)) end
        for id,row in pairs(d.item) do add(row,id,"item:"..id,L("物品","Item")) end
        for id,row in pairs(d.quests) do
            if f.direct[id] then add(row,id,"q:"..id,L("任务","Quest"))
            else add(row,id,"findStep:"..id,L("前置","Prior")) end
        end
        end
        table.sort(list,function(a,b)
            local x=string.sub(a[1],-1-string.len(term))=="#"..term
            local y=string.sub(b[1],-1-string.len(term))=="#"..term
            if x and not y then return true end
            if not x and y then return false end
            if a[3]~=b[3] then return (a[3] or 0)>(b[3] or 0) end
            return a[1]<b[1]
        end)
        if not list[1] then list[1]={L("没有匹配结果","No matching results"),"clear"} end
    end
    local function update()
        pop.mode=nil
        local value=q:GetText() or ""
        selected(hint,value=="")
        if value=="" then pop:Hide() return end
        list,offset,width={},0,320
        matches(value)
        pop:ClearAllPoints() pop:SetPoint("TOPRIGHT",q,"BOTTOMRIGHT",0,-2)
        show()
    end
    function f.search(value)
        q:SetText(value)
        update()
    end
    function f.dismiss()
        pop.mode=nil
        pop:Hide()
        q:ClearFocus()
        if (q:GetText() or "")~="" then q:SetText("") end
        hint:Show()
    end
    q:SetScript("OnTextChanged",update)
    q:SetScript("OnEscapePressed",f.dismiss)
    q:SetScript("OnEnterPressed",function() if pop:IsShown() then f.go(list[offset+1][2]) end end)
    function f.options(rows,b,w)
        list,offset,width=rows,0,w or 250
        pop:ClearAllPoints()
        if b then pop:SetPoint("TOPRIGHT",b,"BOTTOMRIGHT",0,-2)
        else pop:SetPoint("CENTER",f.right,"CENTER",0,0) end
        show()
    end
    function f.menu(which,b)
        local opts={
            area={{areas[1],"area:1"},{areas[2],"area:11"},{areas[3],"area:14"}},
            fac={{L("联盟","Alliance"),"fac:A"},{L("部落","Horde"),"fac:H"}},
            loot={{L("全部掉落","All drops"),"filter:all"},{L("装备与材料","Gear and materials"),"filter:gear"},
                {L("任务相关","Quest items"),"filter:task"},{L("已收藏","Favorites"),"filter:wish"}}
        }
        list,offset,width=opts[which],0,150
        pop:ClearAllPoints() pop:SetPoint("TOPRIGHT",b,"BOTTOMRIGHT",0,-2)
        show()
    end
    f.popup=pop
end

-- Session-only target. The saved personal waypoint remains untouched, including its pause state.
local zoneFile={[1]="DunMorogh",[14]="Durotar",[17]="Barrens",[40]="Westfall",
    [44]="Redridge",[1519]="Stormwind",[1638]="ThunderBluff"}
local function track(f,key)
    local nav=DFUI.MapNavigation
    if nav.guidePoint and (not key or nav.guidePoint.key==key) then
        nav.guidePoint=nil
        nav:Refresh()
        DEFAULT_CHAT_FRAME:AddMessage(L("已停止冒险指南导航。","Adventure Guide navigation stopped."))
    elseif key then
        local n=f.d.nodes[key]
        local file=n and (zoneFile[n[3]] or A.zoneFiles[n[3]])
        if not file or not DFUI_Libs.mapBounds[file] then
            DEFAULT_CHAT_FRAME:AddMessage(L("此目标没有可导航的区域坐标。","This target has no zone coordinates."))
            return
        end
        if not nav:CanTrack() then
            DEFAULT_CHAT_FRAME:AddMessage(L("导航不可用。请检查小地图、世界地图和「小地图追踪标点」设置及地图插件兼容性。",
                "Navigation unavailable. Check minimap, world map, waypoint tracking and map addon compatibility."))
            return
        end
        nav.rarePoint=nil
        nav.guidePoint={key=key,file=file,x=n[6]/100,y=n[7]/100,name=name(n)}
        nav:Refresh()
        DEFAULT_CHAT_FRAME:AddMessage(L("冒险指南导航至 ","Guiding to ")..name(n).." · "..L(n[4],n[5])..
            " "..n[6]..", "..n[7]..L("。仅同大陆有效，停止请用 /dfguide stop"," (same continent only). Stop with /dfguide stop"))
    end
    if f and f:IsShown() and f.st.view=="world" then A.Pages(f) end
end

-- The visible book extends beyond the 800 x 496 portrait frame on every side.
-- Use parent UI units, including the outer tabs, even after dragging or resizing.
local function fitBook(f)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if not w or not h or w<1 or h<1 then return end
    local scale=math.min(1,w/870,h/562)
    f:SetScale(scale)
    local x,y=-17,12
    if f.moved and f:GetLeft() and f:GetTop() then
        local sw,sh=w/scale,h/scale
        local left=math.max(18,math.min(sw-852,f:GetLeft()))
        local top=math.max(540,math.min(sh-22,f:GetTop()))
        x,y=left+400-sw/2,top-248-sh/2
    end
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",x,y)
end
local function build()
    local d
    local f=CreateFrame("Frame","DFUIAdventureGuide",UIParent)
    f:Hide()
    f:SetWidth(800) f:SetHeight(496)
    fitBook(f)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end)
    f:SetScript("OnDragStop",function()
        f:StopMovingOrSizing()
        f.moved=true
        fitBook(f)
    end)
    table.insert(UISpecialFrames,"DFUIAdventureGuide")
    panel(f)
    tabs(f)
    local st={b=10,view="loot",fac=UnitFactionGroup("player")=="Horde" and "H" or "A",
        filter="all",step=0,quest=0,item=0,floor="ship",node="",left=5,right=0}
    st.instance,st.kind,st.page="TheDeadmines","d",1
    st.view="catalog"
    f.st,f.stars,f.name,f.saved=st,{},name,{}
    local states={}
    local function bind(key)
        if d and f.meta[3]==key then return end
        A.BindInstance(f,key)
        d=f.d
        states=journal(d)
    end
    bind(st.instance)
    function f.enemy(i)
        return not d.meta and i==4 and L("斯尼德与伐木机","Sneed and Shredder") or enemy(d.boss[i])
    end
    function f.allow(id)
        for _,q in ipairs(d[st.fac]) do if q==id then return true end end
        return false
    end
    function f.status(id) return status(d,id,states) end
    searchBar(f)
    local history={}
    local function draw()
        topbar(f)
        if A.ShowCatalog(f) then return end
        bosses(f)
        A.Pages(f)
    end
    local function focus(n)
        if not n or not d.boss[n] then return end
        st.b=n
        if d.meta then
            st.left=math.min(f.maxLeft,math.max(0,math.min(n-1,math.max(st.left,n-5))))
            st.floor=string.sub(d.boss[n][8],1,1)=="E" and f.meta[9]~="" and "entry" or "inside"
            return
        end
        if n>10 then st.left=0
        elseif n<=st.left then st.left=n-1
        elseif n>st.left+5 then st.left=n-5 end
        st.floor=n>=11 and n<=13 and "entry" or n>=5 and n<=10 and n~=6 and "ship" or "inside"
    end
    local function findStep(id)
        for _,side in ipairs({st.fac,st.fac=="A" and "H" or "A"}) do
            for _,goal in ipairs(d[side]) do
                if d.paths then
                    for _,n in ipairs(d.paths[goal]) do if n==id then return goal end end
                end
                local n=goal
                while n>0 do
                    if n==id then return goal end
                    n=d.quests[n][6]
                end
            end
        end
    end
    local function locate(key)
        local a=d.nodes[key]
        if key=="I2874" then f.go("source:2874") return end
        if a[3]==0 then
            DEFAULT_CHAT_FRAME:AddMessage(L("在背包中使用物品开启任务  ","Use the item in your bags  ")..name(a))
            return
        end
        local ok=N:ShowGoalLocation(nil,{name=name(a),point={a[6],a[7],a[3]},zoneNames=d.zoneNames[a[3]]})
        if ok then
            if not f.mapHook then
                HookScript(WorldMapFrame,"OnHide",function()
                    if f.resume then f.resume=nil f:Show() end
                end)
                f.mapHook=true
            end
            f.resume=true
            f:Hide()
        else
            DEFAULT_CHAT_FRAME:AddMessage(name(a).."  "..L(a[4],a[5]).."  "..a[6]..", "..a[7])
        end
    end
    function f.go(op,anchor)
        local _,_,act,a=string.find(op,"^([^:]+):?(.*)$")
        local id=tonumber(a)
        local toggle=f.popup:IsShown() and f.popup.mode==op
        f.popup.mode=nil
        f.dismiss()
        if act=="clear" then return end
        if act=="turn" then
            st.page=st.page+id
            f.library.draw()
            return
        end
        if act=="saved" then
            local rows={}
            for _,r in pairs(f.saved) do table.insert(rows,r) end
            table.sort(rows,function(x,y) return x[1]<y[1] end)
            if not rows[1] then rows[1]={L("尚未收藏物品","No favorites yet"),"clear"} end
            f.options(rows,anchor,312)
            return
        end
        if act=="menu" and a=="area" and d.meta then act,a="catalog",f.meta[4] end
        if act=="choices" then
            local opts={}
            if a=="quests" then
                for _,q in ipairs(d.boss[st.b][7]) do
                    if f.allow(q) then table.insert(opts,{name(d.quests[q]).."  #"..q,"q:"..q}) end
                end
            elseif a=="tasks" then
                local first=A.ItemQuest(f,st.item)
                for _,q in ipairs(f.tasks[st.item]) do
                    local side=f.allow(q) and st.fac or (st.fac=="A" and "H" or "A")
                    local prefix=side=="A" and L("联盟","Alliance") or L("部落","Horde")
                    if f.allow(q) then
                        for _,other in ipairs(d[side=="A" and "H" or "A"]) do
                            if other==q then prefix=L("双方","Both") break end
                        end
                    end
                    local row={prefix.."  ·  "..name(d.quests[q]).."  #"..q,"q:"..q}
                    if q==first then table.insert(opts,1,row) else table.insert(opts,row) end
                end
            elseif a=="origins" then
                for _,i in ipairs(f.questSources[st.quest]) do
                    table.insert(opts,{d.boss[i][8].."  "..f.enemy(i),"pin:"..i})
                end
            elseif a=="gates" then
                for _,key in ipairs(d.gates) do
                    local n=d.nodes[key]
                    table.insert(opts,{L(n[4],n[5]).."  "..n[6]..", "..n[7].."  "..name(n),"route:"..key})
                end
            elseif a=="boss" then
                for i,b in ipairs(d.boss) do table.insert(opts,{b[8].."  "..f.enemy(i),"pin:"..i}) end
            elseif a=="sources" then
                for _,r in ipairs(f.sources[st.item] or {}) do
                    table.insert(opts,{f.enemy(r[1]).."  "..(r[2]>0 and A.RateText(r) or ""),"drop:"..r[1]})
                end
                for _,q in ipairs(f.rewardList[st.item] or {}) do
                    table.insert(opts,{L("奖励 · ","Reward · ")..name(d.quests[q]).."  #"..q,"findStep:"..q})
                end
            elseif a=="steps" then
                for j,q in ipairs(d.paths[st.quest]) do
                    table.insert(opts,{j.."  "..name(d.quests[q]).."  #"..q,"step:"..q})
                end
            elseif a=="start" or a=="finish" then
                local q=st.view=="item" and A.ItemQuest(f,st.item) or st.step
                for _,key in ipairs(d.quests[q][a=="start" and 12 or 13]) do
                    local n=d.nodes[key]
                    table.insert(opts,{name(n).."  "..L(n[4],n[5]),"contact:"..key})
                end
            end
            if opts[1] then f.options(opts,nil,320) end
            return
        end
        if act=="contact" then
            local n=d.nodes[a]
            local it=tonumber(string.sub(a,2))
            if n[3]>0 then act="route"
            elseif string.sub(a,1,1)=="I" and f.srcI[it] then act,id="source",it
            else
                DEFAULT_CHAT_FRAME:AddMessage(name(n).." · "..(string.sub(a,1,1)=="I" and
                    L("使用物品开启任务","Use the item to begin the quest") or L("暂无可验证的区域坐标","No verified world coordinates")))
                return
            end
        end
        if act=="menu" then
            if not toggle then f.menu(a,anchor) f.popup.mode=op end
            return
        end
        if act=="book" then DEFAULT_CHAT_FRAME:AddMessage(L("在背包中使用勇气之书，开启任务 1649。","Use the Tome of Valor in your bags to start quest 1649.")) return end
        if act=="locate" then locate(a) return end
        if act=="track" then track(f,a) return end
        if act=="left" then
            if d.meta or st.b<=10 then st.left=math.max(0,math.min(f.maxLeft,math.floor(id+.5))) bosses(f) end
            return
        end
        if act=="scroll" then st.right=math.max(0,id) A.Pages(f) return end
        if act=="star" then
            f.stars[id]=not f.stars[id] or nil
            f.saved[id]=f.stars[id] and {name(f.meta).." · "..name(d.item[id]),"jump:"..st.instance..":item:"..id} or nil
            draw() return
        end
        if act=="back" then
            if table.getn(history)==0 then
                if st.view=="catalog" then f:Hide() return end
                act,a="catalog",f.meta[4]
            else
                for k,v in pairs(table.remove(history)) do st[k]=v end
                bind(st.instance)
                draw() return
            end
        end
        if act=="item" and st.view=="item" and st.item==id then return end
        if act=="origin" then
            if d.meta and not f.srcQ[st.quest] then act,a="view","quests"
            elseif not d.meta and st.quest==39998 then act,a="route","O300532"
            elseif not d.meta and (st.quest==373 or st.quest==166) then act,id="source",st.quest==373 and 2874 or 3637
            else act,id="pin",f.srcQ[st.quest] end
        end
        local previous={}
        for k,v in pairs(st) do previous[k]=v end
        st.right=0
        if act=="open" or act=="jump" then
            local _,_,key,operation,number=string.find(a,"^([^:]+):(%a+):(%d+)$")
            key=key or a
            if not A.instances[key] then return end
            bind(key)
            st.instance,st.kind=key,f.meta[4]
            st.left,st.node,st.step,st.item,st.quest,st.filter=0,"",0,0,0,"all"
            if not d[st.fac][1] then st.fac=st.fac=="A" and "H" or "A" end
            focus(1)
            if operation then act,id=operation,tonumber(number)
            elseif d.meta then act,a="view","overview" st.view="loot"
            else focus(10) act,a="view","loot" end
        end
        if act=="catalog" then
            if st.kind~=a then st.page=1 end
            st.view,st.kind="catalog",a
        elseif act=="home" then focus(1) st.view,st.filter="home","all"
        elseif act=="view" then
            if a=="map" then focus(st.b) end
            if a=="loot" then st.filter="all" end
            if st.view~="home" or a~="overview" then st.view=a end
        elseif act=="boss" or act=="area" or act=="pin" then
            focus(id)
            st.view=act=="boss" and (st.view=="home" or st.view=="overview") and "overview" or "loot"
            if act=="boss" and previous.view=="map" and d.meta then st.view="map" end
            if act~="boss" then st.filter="all" end
        elseif act=="q" or act=="findStep" then
            local goal=f.direct[id] and id or findStep(id)
            if act=="findStep" and previous.view=="item" and previous.instance==st.instance
                and st.step==id and st.quest>0 then goal=st.quest end
            if not goal then return end
            if not f.allow(goal) then st.fac=st.fac=="A" and "H" or "A" end
            local source=f.srcQ[goal]
            if d.meta and source then
                for _,i in ipairs(f.questSources[goal]) do if i==st.b then source=i break end end
            end
            focus(source or st.b)
            st.view,st.quest,st.step="chain",goal,id
        elseif act=="step" then st.step=id
        elseif act=="route" then st.view,st.node="world",a
        elseif act=="fac" then st.fac,st.view=a,"quests" focus(f.srcQ[d[a][1]] or st.b)
        elseif act=="floor" then st.floor,st.view=a,"map"
        elseif act=="filter" then st.filter=a
        elseif act=="item" then
            st.item,st.view=id,"item"
            local src=A.Source(f,id)
            focus(src and src[1] or f.srcQ[A.ItemQuest(f,id)] or st.b)
        elseif act=="source" or act=="sourceMap" or act=="drop" then
            local index=act=="drop" and id or A.Source(f,id)[1]
            if act=="drop" then act,id="source",st.item end
            focus(index)
            st.filter,st.view="all",act=="source" and "loot" or "map"
            if act=="source" then
                for i,r in ipairs(d.boss[st.b][6]) do if r[1]==id then st.right=math.max(0,i-3) end end
            end
        end
        for k,v in pairs(st) do
            if previous[k]~=v then
                if table.getn(history)>=48 then table.remove(history,1) end
                table.insert(history,previous)
                break
            end
        end
        draw()
    end
    local function refresh()
        if not f:IsShown() then return end
        states=journal(d)
        if f.right.relatedID then f.right.relatedStatus:SetText(f.status(f.right.relatedID)) end
        if st.view=="quests" or st.view=="chain" or st.view=="overview" then A.Pages(f) end
    end
    f:SetScript("OnEvent",function()
        if event=="DISPLAY_SIZE_CHANGED" then fitBook(f) else refresh() end
    end)
    f:SetScript("OnShow",function()
        fitBook(f)
        f.resumeDress=nil
        f:RegisterEvent("DISPLAY_SIZE_CHANGED")
        states=journal(d)
        f.resume=nil
        f:RegisterEvent("QUEST_LOG_UPDATE")
        f:RegisterEvent("PLAYER_LEVEL_UP")
        draw()
    end)
    f:SetScript("OnHide",function()
        f:UnregisterEvent("DISPLAY_SIZE_CHANGED")
        f:UnregisterEvent("QUEST_LOG_UPDATE")
        f:UnregisterEvent("PLAYER_LEVEL_UP")
        f.dismiss()
        f:StopMovingOrSizing()
    end)
    DFUI.MapQuestCompat.BindJournal(refresh)
    return f
end

_G.SLASH_DFUIADVENTURE1="/dfguide"
_G.SLASH_DFUIDEADMINES1="/dfdm"
_G.SlashCmdList.DFUIDEADMINES=function(msg)
    _G.SlashCmdList.DFUIADVENTURE(msg and msg~="" and msg or "TheDeadmines")
end
_G.SlashCmdList.DFUIADVENTURE=function(msg)
    if string.find(string.lower(msg or ""),"^%s*stop%s*$") then track(guide) return end
    guide=guide or build()
    if msg and msg~="" then
        local target=string.lower(msg)
        if target=="d" or target=="r" then
            guide.go("catalog:"..target)
        else
            local match
            for _,key in ipairs(A.order) do
                local m=A.instances[key]
                if target==string.lower(key) or target==string.lower(m[7]) or target==m[1] or target==string.lower(m[2]) then match=key break end
            end
            if match then guide.go("open:"..match)
            else guide.go("catalog:d") guide:Show() guide.search(msg) return end
        end
        guide:Show()
        return
    end
    if guide:IsShown() then guide:Hide() else guide:Show() end
end
