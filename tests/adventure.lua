-- Lua 5.0.3, in the isolated addon. Exercise real controls, journal lookup and map layer.
local log=print
local locale=arg[1] or "zhCN"
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
dofile("tests/native.lua")
local data=DFUI.LoadDeadmines()
assert(not DFUIAdventureGuide and SLASH_DFUIADVENTURE1=="/dfguide")
local create=CreateFrame
local created={}
local failTexture
local function fire(b,script,button)
    local old,prev=this,arg1
    this,arg1=b,button
    local run=b:GetScript(script)
    if run then run() end
    this,arg1=old,prev
end
function CreateFrame(kind,name,parent,template)
    local b=create(kind,name,parent,template)
    table.insert(created,b)
    b.kind=kind
    function b:SetScale(scale) self.scale=scale end
    function b:GetScale() return self.scale or 1 end
    function b:IsVisible() return self.shown and (not parent or parent:IsVisible()) end
    function b:SetParent(p) parent=p end
    function b:CreateTexture(n,layer)
        local r=CreateFrame("Texture",n,self)
        r.layer=layer
        return r
    end
    local newFont=b.CreateFontString
    function b:CreateFontString(n,layer,template)
        local r=newFont(self,n,layer,template)
        r:SetParent(self)
        r.layer=layer
        return r
    end
    function b:SetTexCoord(...) self.uv=arg end
    function b:SetTextColor(...) self.color=arg end
    function b:SetVertexColor(...) self.tint=arg end
    function b:SetJustifyH(h) self.align=h end
    function b:SetFrameLevel(v) self.level=v end
    function b:SetFrameStrata(v) self.stratum=v end
    function b:GetFrameStrata()
        return self.stratum or (parent and parent~=UIParent and parent:GetFrameStrata()) or "MEDIUM"
    end
    function b:GetFrameLevel() return self.level or (parent and parent:GetFrameLevel()+1 or 1) end
    function b:SetAlpha(v) self.opacity=v end
    function b:SetBlendMode(v) self.blend=v end
    function b:SetHitRectInsets(...) self.hit=arg end
    function b:ClearAllPoints() self.point=nil self.full=nil end
    function b:SetAllPoints(a) self.point={"TOPLEFT",a or parent,"TOPLEFT",0,0} self.full=a or parent end
    function b:GetStringWidth()
        local s=tostring(self.text or "")
        local n=0
        for i=1,string.len(s) do
            local c=string.byte(s,i)
            if c<128 then n=n+.52 elseif c>=192 then n=n+1 end
        end
        return n*(self._size or 12)
    end
    function b:GetLeft() return self.point and self.point[4] or 0 end
    function b:GetTop() return 600+(self.point and self.point[5] or 0) end
    function b:GetBottom() return self:GetTop()-self:GetHeight() end
    -- Resolve the minimal scrollbar's two vertical anchors in this 1.12 fixture.
    function b:EnableMouse(on) self.mouse=on end
    function b:SetPoint(...)
        local prev=self.point
        if prev and prev[1]=="TOP" and arg[1]=="BOTTOM" and prev[3]=="BOTTOM" and arg[3]=="TOP" then
            local top,bottom=prev[2]:GetHeight()-prev[5],arg[2]:GetHeight()+arg[5]
            self.point={"TOP",parent,"TOP",0,-top}
            function self:GetHeight() return parent:GetHeight()-top-bottom end
        elseif prev and kind=="Texture" and prev[1]=="TOPLEFT" and arg[1]=="BOTTOMRIGHT" then
            self.point=prev
            self.w=parent:GetWidth()
            local bottom=arg[2]
            function self:GetHeight() return parent:GetHeight()-prev[2]:GetHeight()-bottom:GetHeight() end
        elseif prev and kind=="Texture" and prev[3]==prev[1] and arg[3]==arg[1] and
            (arg[1]=="TOPRIGHT" or arg[1]=="BOTTOMRIGHT") then
            self.w=parent:GetWidth()
        else self.point=arg end
    end
    function b:SetNormalTexture(t) self.normal=t end
    function b:SetHighlightTexture(t) self.highlight=t end
    function b:SetPushedTexture(tex) tex:Hide() end
    if kind=="EditBox" then
        function b:SetText(s)
            if self.text~=s then self.text=s fire(self,"OnTextChanged") end
        end
    end
    function b:GetParent() return parent end
    function b:Show() if not self.shown then self.shown=true fire(self,"OnShow") end end
    function b:Hide() if self.shown then self.shown=false fire(self,"OnHide") end end
    function b:SetTexture(t,g,blue,a)
        -- A failed request can leave the previous binding untouched.
        if failTexture and type(t)=="string" and failTexture(t) then return nil end
        self.texture=t
        if type(t)=="number" then self.rgba={t,g,blue,a} else self.rgba=nil end
        return true
    end
    function b:GetTexture() return self.texture end
    return b
end

local function contains(s,sub) return string.find(s,sub,1,true) end
local cn=locale=="zhCN" or locale=="zhTW"
local function title(row) return row[cn and 1 or 2] end
local function near(x,y) assert(math.abs(x-y)<.0001) end
local function never() error("must not switch the player's quest") end
local active=155
local done=0
pfQuest,pfQuestCompat,pfQuest_history,pfDatabase,pfDB,pfMap=nil,nil,nil,nil,nil,nil
SelectQuestLogEntry=never
GetNumQuestLogEntries=function() return 2 end
GetQuestLogTitle=function(i)
    if i==1 then return "Zone",0,nil,true end
    return title(data.quests[155]),18,nil,false,false,done
end
GetQuestLink=function(i) assert(i==2) if active then return "|Hquest:"..active..":18|h" end end
UnitLevel=function() return 24 end
UnitClass=function() return "Mage","MAGE" end
UnitFactionGroup=function() return "Alliance" end
GetItemInfo=function() return nil end
GameTooltip=CreateFrame()
GameTooltip.SetHyperlink=never
function GameTooltip:SetOwner(b,anchor) self.owner=b self.anchor=anchor end
function GameTooltip:IsOwned(b) return self.owner==b end
local c,z=1,1
WorldMapFrame=CreateFrame("Frame")
WorldMapButton=CreateFrame("Button",nil,WorldMapFrame)
WorldMapButton:SetWidth(1000) WorldMapButton:SetHeight(500)
WorldMapFrame:Hide()
ToggleWorldMap=function() WorldMapFrame:Show() end
GetCurrentMapContinent=function() return c end
GetCurrentMapZone=function() return z end
SetMapZoom=function(a,b) c,z=a,b end
GetMapInfo=function() return "Map"..c.."-"..z end
GetMapContinents=function() return "West","East" end
local westfall={zhCN="西部荒野",zhTW="西部荒野",deDE="Westfall",frFR="Marche de l'Ouest",esES="Páramos de Poniente",ruRU="Западный Край",koKR="서부 몰락지대"}
GetMapZones=function(cont)
    if cont==1 then return "Durotar","Thunder Bluff","The Barrens" end
    return "Redridge Mountains",westfall[locale] or "Westfall","Stormwind City","Dun Morogh"
end
local function layer()
    for _,v in ipairs(created) do if v:GetParent()==WorldMapButton and v.points then return v end end
end
local function validate()
    local ids,items,quests,steps,drops,rewards={},{},0,0,0,0
    for i,b in ipairs(data.boss) do
        for _,r in ipairs(b[6]) do
            assert(data.item[r[1]] and r[2]~=0 and r[2]<=100)
            drops=drops+1
        end
        for _,id in ipairs(b[7]) do assert(not ids[id]) ids[id]=i end
    end
    for k,q in pairs(data.quests) do
        assert(data.nodes[q[7]] and data.nodes[q[8]] and data.objectives[k] and data.goals[k])
        local seen={}
        local j=k
        while j>0 do assert(not seen[j]) seen[j]=true j=data.quests[j][6] end
        for _,id in ipairs(q[10]) do assert(data.item[id]) rewards=rewards+1 end
        steps=steps+1
    end
    for _,side in ipairs({"A","H"}) do
        for _,id in ipairs(data[side]) do assert(ids[id]) items[id]=true end
    end
    for id in pairs(items) do quests=quests+1 end
    for key,n in pairs(data.nodes) do
        if n[3]~=0 then
            assert(data.zoneNames[n[3]] and n[6]>0 and n[6]<100 and n[7]>0 and n[7]<100)
        else assert(key=="I2874" or key=="I6776") end
    end
    assert(steps==39 and quests==12 and drops==58 and rewards==21)
end
validate()
local alt=false
IsAltKeyDown=function() return alt end
IsShiftKeyDown=function() return false end
IsControlKeyDown=function() return false end
UIParent:SetWidth(1366) UIParent:SetHeight(768)
local guideButton=assert(DFUIAdventureMicroButton)
fire(guideButton,"OnClick","LeftButton")
local f=assert(DFUIAdventureGuide)
local st=f.st
assert(st.view=="catalog" and f.library:IsVisible())
f.go("back")
assert(not f:IsShown() and st.view=="catalog")
SlashCmdList.DFUIADVENTURE()
if arg[3] then dofile(arg[3])("catalog",created,f) end
f.go("open:TheDeadmines")
fire(guideButton,"OnClick","LeftButton")
assert(not f:IsShown())
fire(guideButton,"OnClick","LeftButton")
assert(DFUIAdventureGuide==f and f:IsShown() and st.instance=="TheDeadmines" and st.view=="loot")
-- The rock starts exactly halfway down the book. Same-layer batching
-- must never be able to cover the lower half or hide the gold rim.
do
    local function panelPart(key,layer,x,y,w,h)
        local a=assert(DFUI.Adventure.art[key])
        for _,t in ipairs(created) do
            if t:GetParent()==f and t.texture==a[1] and t.point and t.point[4]==x and t.point[5]==-y then
                assert(t:IsVisible() and t.layer==layer and t.w==w and t.h==h,key.." layer or bounds")
                for j=1,4 do near(t.uv[j],a[j+1]) end
                return t
            end
        end
        error("missing panel part "..key)
    end
    panelPart("rock","BACKGROUND",0,20,800,473)
    local book=panelPart("portrait","BORDER",-4,-8,56,56)
    panelPart("mtlp","ARTWORK",-14,-18,75,75)
    local nav=f.crumb:GetParent()
    assert(nav.point[4]-3>book.point[4]+book.w,"navigation overlaps journal icon")
end
local function find(key)
    for i=table.getn(created),1,-1 do
        local b=created[i]
        if b.action==key and b:IsVisible() and b:GetScript("OnClick") then return b end
    end
end
local function click(key,which)
    local b=assert(find(key),key.." unavailable in "..st.view.." boss "..st.b)
    fire(b,"OnClick",which or "LeftButton")
    return b
end
local function has(s)
    for _,b in ipairs(created) do
        if b.text and b:IsVisible() and contains(tostring(b.text),s) then return true end
    end
end
local function enter(key)
    local b=assert(find(key),key)
    fire(b,"OnEnter") fire(b,"OnLeave")
end
local function checkIcon(id,stock)
    local b=assert(find("item:"..id))
    local icon,slot,edge,light=unpack(b.elements)
    assert(icon.layer=="BACKGROUND" and slot.layer=="BORDER" and edge.layer=="ARTWORK")
    assert(icon.w==42 and icon.h==42 and icon.point[4]==2 and icon.point[5]==-2)
    assert(light.point[4]>=icon.point[4]+icon.w and light.blend=="ADD")
    local a=DFUI.Adventure.art["i"..id]
    if stock then
        assert(icon.texture=="Interface\\Icons\\"..data.item[id][3])
        near(icon.uv[1],1/16) near(icon.uv[2],15/16)
        near(icon.uv[3],1/16) near(icon.uv[4],15/16)
    else
        assert(icon.texture==a[1])
        near(icon.uv[1],a[2]+(a[3]-a[2])/16)
        near(icon.uv[4],a[5]-(a[5]-a[4])/16)
    end
end
local backButton=assert(find("back"))
local function trace(id,hover)
    local c=f.crumb
    local nav=c:GetParent()
    local w=c.start+(c:IsVisible() and c:GetWidth() or 0)+21
    assert(nav:GetWidth()==w and nav.bg:GetWidth()==w and w<=500,id.." navigation bounds")
    assert(nav.point[4]+w+3<f.query.point[4],id.." search overlap")
    near(-nav.point[5]+nav:GetHeight()/2,-f.query.point[5]+f.query:GetHeight()/2)
    assert(backButton:GetFrameLevel()>nav.instance:GetFrameLevel() and nav.instance:GetFrameLevel()>c:GetFrameLevel())
    if c:IsVisible() then
        near(nav.instance.point[4]+nav.instance:GetWidth()-nav.instance.hit[2],c.start+c.hit[1])
    end
    if arg[3] then dofile(arg[3])(id,created,f,hover) end
end
assert(f:IsShown() and rawget(f,"QUEST_LOG_UPDATE") and st.b==10 and st.view=="loot")
assert(has("8%") and has("1%") and find("item:5191"))
trace("loot")
local function checkHover(id,b)
    assert(b and b:IsVisible(),id)
    local function snapshot()
        local state={}
        for i,o in ipairs(created) do
            if o:GetParent()==b and o:IsVisible() then
                state[i]={o.texture,o.text,o.opacity,o.layer,o.tint and table.concat(o.tint,",")}
            end
        end
        return state
    end
    local before=snapshot()
    fire(b,"OnEnter")
    assert(b.hovering and b.glows and table.getn(b.glows)>0,id.." missing glow")
    if id=="hover-map" or id=="hover-selected" then
        assert(GameTooltip:IsOwned(b) and GameTooltip.anchor=="ANCHOR_LEFT")
    elseif id=="hover-browse" or id=="hover-filter" then
        assert(not GameTooltip:IsShown(),id.." redundant tooltip")
    end
    for _,t in ipairs(b.glows) do
        assert(t:IsVisible() and t.texture and t.blend=="ADD",id.." missing mask")
        assert(t.layer=="ARTWORK" or t.layer=="BORDER",id.." draws above content")
    end
    trace(id,b)
    fire(b,"OnLeave")
    assert(not b.hovering,id.." stale hover")
    local after=snapshot()
    for i,o in ipairs(created) do
        assert((before[i]~=nil)==(after[i]~=nil),id.." visibility did not reset")
        if before[i] then
            for key=1,5 do assert(before[i][key]==after[i][key],id.." style did not reset") end
        end
    end
    assert(not GameTooltip:IsOwned(b) or not GameTooltip:IsShown(),id.." tooltip did not close")
end
checkHover("hover-map",f.tabs[4])
checkHover("hover-crumb",f.crumb)
checkHover("hover-back",find("back"))
checkHover("hover-selected",f.tabs[2])
checkHover("hover-bottom",f.bottom[2])
checkHover("hover-boss",f.bosses[2])
for i,b in ipairs(f.bosses) do
    assert(b.face.layer=="ARTWORK" and table.getn(b.glows)==2 and table.getn(b.select)==2)
    for j,base in ipairs(DFUI.Adventure.bossStrip) do
        local x,w=j==1 and 0 or 163,j==1 and 163 or 162
        near(base[6],w)
        near(base[2],(j==1 and 326 or 164)/512)
        near(base[3],(j==1 and 163 or 326)/512)
        for _,mask in ipairs({b.glows[j],b.select[j]}) do
            assert(mask.layer=="BORDER" and mask.point[4]==x and mask.w==w and mask.h==55)
            near(mask.uv[1],base[2]) near(mask.uv[2],base[3])
        end
        assert((not not b.select[j]:IsVisible())==(i==5))
    end
end
checkHover("hover-item",find("item:5191"))
checkHover("hover-filter",find("menu:loot"))
checkHover("hover-quest",find("q:166"))
do
    assert(f.popup:GetFrameStrata()=="TOOLTIP")
    local function child(p,key)
        for _,b in ipairs(created) do
            if b:GetParent()==p and b.action==key and b:IsVisible() then return b end
        end
        error("missing control "..key)
    end
    local home=child(f.bosses[1]:GetParent(),"home")
    assert(home:GetFrameLevel()<f.bosses[1]:GetFrameLevel())
    checkHover("hover-cover",home)
    checkHover("hover-clear",find("clear"))
    checkHover("hover-area",find("menu:area"))
    checkHover("hover-overview",f.tabs[1])
    checkHover("hover-quests-tab",f.tabs[3])
    checkHover("hover-bottom-selected",f.bottom[1])
    checkHover("hover-stars",f.bottom[3])
    trace("hover-down",f.right.rail.downButton)
    trace("hover-left-up",f.rail.upButton)
    trace("hover-left-down",f.rail.downButton)
    for _,b in ipairs(created) do
        if b.currentType=="close" and b:GetParent()==f then
            trace("hover-close",b)
        end
    end
    for i,b in ipairs(f.tabs) do
        local mask=b.glows[1]
        assert(mask.point[4]==0 and mask.point[5]==0 and mask.w==43 and mask.h==45)
        if i>1 then
            local prev=f.tabs[i-1]
            near(-prev.point[5]-prev.bg.point[5]+prev.bg.h,-b.point[5]-b.bg.point[5])
        end
    end
    for i=2,3 do
        local prev,b=f.bottom[i-1],f.bottom[i]
        near(prev.point[4]+prev.parts[3].point[4]+prev.parts[3].w,b.point[4]+b.parts[1].point[4])
    end
    click("menu:loot")
    trace("loot-menu")
    checkHover("hover-option",child(f.popup,"filter:task"))
    click("menu:loot")
    assert(not f.popup:IsShown())
    click("menu:area")
    trace("area-menu")
    checkHover("hover-passage",child(f.popup,"area:11"))
    click("menu:area")
    local oldFocus,oldOver=GetMouseFocus,MouseIsOver
    local target=f.bosses[1]
    GetMouseFocus=function() return target end
    MouseIsOver=function(b) return b==target end
    fire(target,"OnEnter")
    f.go("left:4")
    assert(target.hovering and target.action=="boss:5" and GameTooltip.text==target.hint)
    fire(target,"OnLeave")
    f.go("left:5")
    target=find("item:5191")
    fire(target,"OnEnter")
    fire(f.right,"OnMouseWheel",-1)
    assert(target.hovering and target.glows[1]:IsVisible() and target.item==5193)
    assert(GameTooltip:IsOwned(target) and GameTooltip.text==title(data.item[5193]))
    fire(target,"OnLeave")
    fire(f.right,"OnMouseWheel",1)
    f.search("1")
    trace("many-results")
    for _,b in ipairs(created) do
        if b:GetParent()==f.popup and b.action and b:IsVisible() then target=b break end
    end
    local initial=target.action
    checkHover("hover-result",target)
    fire(target,"OnEnter")
    fire(f.popup,"OnMouseWheel",-1)
    assert(target.hovering and target.action~=initial and target.glows[1]:IsVisible())
    fire(target,"OnLeave")
    f.dismiss()
    GetMouseFocus,MouseIsOver=oldFocus,oldOver
end
click("boss:7")
trace("smite")
local browse
for _,b in ipairs(created) do
    if b:GetParent()==f.right and b.action=="view:quests" and b:IsVisible() then
        browse=b
        break
    end
end
checkHover("hover-browse",browse)
fire(browse,"OnEnter")
click("back")
assert(not browse.hovering and not GameTooltip:IsShown(),"reused button kept hover")
assert(st.b==10 and st.view=="loot")
do
    local function checkEdges(w,h)
        UIParent:SetWidth(w) UIParent:SetHeight(h)
        local old=event
        event="DISPLAY_SIZE_CHANGED" fire(f,"OnEvent") event=old
        local scale=f:GetScale()
        local x=w/2+(f.point[4]-400)*scale
        local y=h/2-(f.point[5]+248)*scale
        assert(scale<=1 and x>=10*scale and y>=8*scale)
        assert(x+844*scale<=w and y+532*scale<=h)
    end
    checkEdges(854,556)
    checkEdges(800,492)
    local left,top=f.GetLeft,f.GetTop
    f.GetLeft=function() return 999 end
    f.GetTop=function() return 20 end
    fire(f,"OnDragStop")
    checkEdges(854,556)
    f.GetLeft=function() return -999 end
    f.GetTop=function() return 999 end
    fire(f,"OnDragStop")
    checkEdges(854,556)
    f.GetLeft,f.GetTop,f.moved=left,top,nil
    checkEdges(1366,768)
    assert(f:GetScale()==1)
    click("boss:8")
    assert(has(cn and "单手锤" or "One-handed mace") and has(cn and "魔杖" or "Wand"))
    assert(has(cn and "颈部" or "Neck") and not has("ID 9338"))
    assert(has(cn and data.objectives[40396] or data.goals[40396]))
    assert(f.right.relatedID==40396 and find("q:40396"))
    checkEdges(854,556)
    trace("cookie")
    checkIcon(9338,true)
    -- Bind another item first. A nil result with the same path is a valid 1.12 readback.
    click("boss:10")
    failTexture=function(path) return contains(path,"INV_Misc_Eye_01") end
    click("boss:8")
    checkIcon(9338,false)
    failTexture=nil
    f.go("scroll:0")
    checkIcon(9338,true)
    checkEdges(1366,768)
    active=40396 done=1 fire(f,"OnEvent")
    assert(f.right.relatedStatus.text==(cn and "可交付" or "Turn in"))
    active=155 done=0 fire(f,"OnEvent")
    click("q:40396")
    assert(st.step==40396 and find("item:70070"))
    click("back") click("boss:10")
    assert(not f.right.relatedID and not has(cn and data.objectives[40396] or data.goals[40396]))
end
dofile("tests/adventure_scroll.lua")(f,fire,trace,created)
assert(find("boss:1") and not find("boss:10"))
trace("first-five")
fire(f.left,"OnMouseWheel",-5)
fire(f.right,"OnMouseWheel",-1)
assert(st.right==1 and not find("item:5191"))
fire(f.right,"OnMouseWheel",1)
assert(st.right==0 and find("item:5191"))
enter("item:81005")
click("menu:loot") click("filter:task")
assert(find("item:2874") and find("item:3637") and not find("item:5191"))
click("item:2874") click("q:373")
assert(st.view=="chain" and st.step==373)
click("source:2874")
assert(st.view=="loot" and find("item:2874") and st.right>0)
alt=true click("item:2874") alt=false
assert(f.stars[2874])
click("item:2874","RightButton")
assert(f.query:GetText()==title(data.item[2874]))
f.query:SetText("")
click("view:stars")
trace("favorites")
click("item:2874") click("star:2874")
assert(not f.stars[2874])
f.go("view:stars") trace("empty")
f.go("view:all") trace("all")
f.go("star:3637")
f.go("view:stars") trace("star-task")
checkIcon(3637,true)
do
    local b=find("item:3637")
    local star,mark
    for _,o in ipairs(b.elements) do
        if o:IsVisible() and o.text=="*" then star=o end
        if o:IsVisible() and o.layer=="OVERLAY" and o.kind=="Texture" then mark=o end
    end
    assert(star and mark and star.point[4]+star.w<=mark.point[4])
end
f.go("star:3637")
f.go("pin:10")
f.go("scroll:5")
local offset,first=st.right,st.left
assert(offset>0)
click("item:3637") click("q:166")
click("back") click("back")
assert(st.right==offset and st.left==first and find("item:3637"))
click("q:166")
trace("chain")
checkHover("hover-step",find("step:166"))
checkHover("hover-reward",find("item:2042"))
checkHover("hover-contact",find("route:"..data.quests[166][7]))
assert(st.step==166 and find("item:2042"))
local activeLabel=cn and "进行中" or "Active"
assert(f.status(166)~=activeLabel)
click("step:155")
assert(st.step==155 and f.status(155)==activeLabel)
done=1 fire(f,"OnEvent")
assert(f.status(155)==(cn and "可交付" or "Turn in"))
active=nil done=0 fire(f,"OnEvent")
assert(f.status(155)~=activeLabel)
pfQuest={questlog={[155]={title=title(data.quests[155]),qlogid=2}}}
fire(f,"OnEvent") assert(f.status(155)==activeLabel)
active=166 fire(f,"OnEvent") assert(f.status(155)~=activeLabel)
pfQuest=nil
local mapped={}
local function locate(key)
    local v=data.nodes[key]
    assert(st.node==key and st.view=="world")
    click("locate:"..key)
    assert(not f:IsShown() and not rawget(f,"QUEST_LOG_UPDATE") and WorldMapFrame:IsShown())
    local l=assert(layer())
    assert(not l.id and not l.index)
    near(l.points[1][1],v[6]) near(l.points[1][2],v[7])
    if key=="gate" then assert(c==2 and z==2) end
    if key=="U266" then
        assert(c==2 and z==1)
        z=4 fire(l,"OnEvent")
        assert(not layer() and not l:IsShown())
    end
    WorldMapFrame:Hide()
    assert(f:IsShown() and not layer() and rawget(f,"QUEST_LOG_UPDATE"))
    mapped[key]=true
end
click("step:65") click("route:U266")
trace("world")
checkHover("hover-locate",find("locate:U266"))
locate("U266")
click("back") assert(st.step==65 and st.view=="chain")
click("step:166") click("item:2042")
assert(find("q:166") and find("item:6087") and find("item:2041"))
trace("reward")
checkHover("hover-source",find("q:166"))
click("q:166") click("view:quests")
trace("quests")
checkHover("hover-quest-row",find("q:166"))
checkHover("hover-faction",find("menu:fac"))
click("menu:fac") click("fac:H") click("q:39998") click("origin")
locate("O300532")
click("back")
assert(st.step==39998)
click("menu:fac") click("fac:A")
f.query:SetText("155")
trace("search")
click("findStep:155")
assert(st.quest==166 and st.step==155)
click("home")
trace("home")
checkHover("hover-gate",find("route:gate"))
click("route:gate")
locate("gate")
local zones=GetMapZones
GetMapZones=function() return "Unknown" end
local chat
DEFAULT_CHAT_FRAME.AddMessage=function(self,s) chat=s end
click("locate:gate")
assert(f:IsShown() and not WorldMapFrame:IsShown() and contains(chat,"42.3"))
GetMapZones=zones
click("back")
click("view:map")
for _,floor in ipairs({"entry","inside","ship"}) do
    click("floor:"..floor)
    trace(floor)
    checkHover("hover-"..floor,find("pin:"..(floor=="entry" and 11 or floor=="inside" and 3 or 7)))
    for n=1,13 do
        local expected=(n>10 and "entry" or n>4 and n~=6 and "ship" or "inside")
        local key="pin:"..n
        if expected==floor then
            click(key)
            assert(st.b==n and st.view=="loot" and find("item:"..data.boss[n][6][1][1]))
            click("back")
        else assert(not find(key)) end
    end
end
click("menu:area") click("area:11")
assert(st.b==11 and not f.rail:IsVisible())
trace("passage")
for i,tile in ipairs({{133,1},{1,67},{67,67}}) do
    local b=f.bosses[i]
    assert(b.action=="boss:"..(i+10) and contains(b.face.texture,"v2-faces.tga"))
    assert(b.face.point[4]+b.face.w/2==48.5 and -b.face.point[5]+b.face.h==50)
    near(b.face.uv[1],tile[1]/256) near(b.face.uv[3],tile[2]/256)
    near(b.face.uv[2]-b.face.uv[1],.25)
    near(b.face.uv[4]-b.face.uv[3],.25*b.face.h/b.face.w)
    click(b.action)
    click("view:overview")
    local found
    for _,o in ipairs(f.right.elements) do
        if o:IsVisible() and o.texture==b.face.texture then
            found=true
            near(o.point[4],30+b.face.point[4])
            near(o.point[5],-60+b.face.point[5])
            for j=1,4 do near(o.uv[j],b.face.uv[j]) end
        end
    end
    assert(found,"overview portrait "..i)
    trace("overview"..(i+10))
    click("view:loot")
end
click("q:168")
assert(st.quest==168)
click("menu:area") click("area:14")
assert(st.b==14)
local skullPath="Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
assert(f.bosses[1].face.texture==skullPath and f.bosses[1].face.w==39)
trace("others")
do
    local function both(id,path)
        f.go("pin:"..id)
        click("view:overview")
        local l=find("boss:"..id).face
        local r
        for _,o in ipairs(f.right.elements) do
            if o:IsVisible() and o.texture==l.texture and o.w==l.w and o.h==l.h then r=o end
        end
        assert(l:IsVisible() and r and contains(l.texture,path),id)
        local mode=contains(string.lower(path),"temporaryportrait") and "ADD" or "BLEND"
        assert(l.blend==mode and r.blend==mode and r.layer=="ARTWORK")
        for j=1,4 do near(l.uv[j],r.uv[j]) end
        near(r.point[4],30+l.point[4]) near(r.point[5],-60+l.point[5])
        if contains(string.lower(path),"temporaryportrait") then
            near(l.uv[1],0) near(l.uv[2],1) near(l.uv[3],0) near(l.uv[4],60/67)
        elseif path==skullPath then
            near(l.uv[1],0) near(l.uv[2],1) near(l.uv[3],0) near(l.uv[4],1)
        else assert(l.uv[2]-l.uv[1]<.5,"uncropped sheet") end
        return l
    end
    both(14,skullPath)
    trace("group")
    both(1,"v2-faces.tga")
    trace("jared")
    checkHover("hover-jared",find("boss:1"))
    both(3,"v2-faces.tga")
    trace("miner")
    both(10,"v2-icons")
    failTexture=function(path) return contains(path,"v2-faces.tga") end
    both(1,"temporaryportrait-male-gilnean")
    both(3,"temporaryportrait-male-kultiran")
    both(10,"v2-icons")
    failTexture=function(path)
        return contains(path,"v2-faces.tga") or contains(path,"temporaryportrait-")
    end
    both(1,"TemporaryPortrait-Male-Human")
    trace("reload")
    both(3,"TemporaryPortrait-Male-Human")
    both(11,"TemporaryPortrait-Female-Human")
    both(12,"TemporaryPortrait-Male-Human")
    both(13,"TemporaryPortrait-Male-Scourge")
    both(14,skullPath)
    failTexture=function(path) return contains(path,"v2-faces.tga") or contains(string.lower(path),"temporaryportrait") end
    both(1,skullPath)
    -- Force both slots off the skull. On 1.12 nil with the same binding is a successful readback.
    both(10,"v2-icons")
    failTexture=function(path) return path==skullPath end
    local default=both(14,"v2-icons0.tga")
    for j=1,4 do near(default.uv[j],DFUI.Adventure.art.fallback[j+1]) end
    failTexture=nil
    both(14,skullPath)
    click("view:loot")
end
local function testNavigation()
    local nav=DFUI.MapNavigation
    local map,world=DFUI.tempDB.Map,DFUI.tempDB.WorldMap
    local saved={file="Westfall",x=.19,y=.15,name="original",c=2,z=2}
    DFUI_CharacterDB={mapWaypoint=saved}
    Minimap=CreateFrame("Frame",nil,UIParent)
    Minimap:SetWidth(180)
    function Minimap:GetZoom() return 0 end
    SetMapToCurrentZone=noop
    local info=GetMapInfo
    local file,x,y="Westfall",.1,.726
    GetMapInfo=function() return file end
    GetPlayerMapPosition=function(unit) assert(unit=="player") return x,y end
    map.enabled,map.trackWaypoint,world.enabled=true,true,true
    -- native.lua may already have an initialized driver. Refresh after replacing the fixture's saved point.
    if nav.driver then nav:Refresh() else nav:Init() end
    assert(nav.point==saved,"saved point was not selected")
    f.go("route:gate")
    local function toggle(key)
        click("track:"..key)
        if not f:IsShown() then SlashCmdList.DFUIADVENTURE() end
    end
    map.trackWaypoint=false
    chat=nil
    toggle("gate")
    assert(not nav.guidePoint and not map.trackWaypoint and chat)
    map.trackWaypoint=true
    nav.rarePoint={file="Westfall",x=.12,y=.3}
    toggle("gate")
    assert(not nav.rarePoint and nav.point==nav.guidePoint and nav.guidePoint.key=="gate")
    assert(nav.point.file=="Westfall" and nav.driver:GetScript("OnUpdate"))
    nav:Update()
    assert(nav.arrow:IsShown() and nav.layer:IsShown())
    near(nav.arrow.point[4],77) near(nav.arrow.point[5],0)
    x=.423-40/3500
    nav:Update() assert(nav.pin:IsShown() and nav.distance.text=="40"..DFUI.L(" 码"))
    x=.423
    nav:Update() assert(nav.distance.text==DFUI.L("已到达"))
    file="Durotar"
    nav:Update() assert(not nav.layer:IsShown())
    toggle("gate")
    assert(not nav.guidePoint and nav.point==saved)
    local files={[1]="DunMorogh",[14]="Durotar",[17]="Barrens",[40]="Westfall",
        [44]="Redridge",[1519]="Stormwind",[1638]="ThunderBluff"}
    local total=0
    for key,node in pairs(data.nodes) do
        if node[3]>0 then
            f.go("route:"..key)
            toggle(key)
            assert(nav.point==nav.guidePoint and nav.point.file==files[node[3]],key)
            near(nav.point.x,node[6]/100) near(nav.point.y,node[7]/100)
            total=total+1
        end
    end
    SlashCmdList.DFUIADVENTURE("stop")
    assert(total==25 and not nav.guidePoint and nav.point==saved and DFUI_CharacterDB.mapWaypoint==saved)
    assert(saved.x==.19 and saved.y==.15 and saved.name=="original" and not saved.paused)
    if not f:IsShown() then SlashCmdList.DFUIADVENTURE() end
    GetMapInfo=info
end
testNavigation()
local function walk()
    for i,entry in ipairs(data.boss) do
        f.go("pin:"..i)
        for j,v in ipairs(entry[6]) do
            if not find("item:"..v[1]) then f.go("scroll:"..(j-1)) end
            assert(find("item:"..v[1]),v[1])
        end
        f.go("view:overview")
        assert(find("view:map"))
    end
    local visited={}
    for _,side in ipairs({"A","H"}) do
        f.go("fac:"..side)
        for _,id in ipairs(data[side]) do
            f.go("q:"..id)
            assert(st.fac==side and st.quest==id)
            local k=id
            while k>0 do
                click("step:"..k)
                assert(st.step==k)
                visited[k]=true
                local q=data.quests[k]
                for i=7,8 do
                    local key=q[i]
                    local v=data.nodes[key]
                    if v[3]>0 and not mapped[key] then
                        click("route:"..key) locate(key)
                        click("back")
                        assert(st.step==k and st.view=="chain")
                    elseif key=="I6776" then
                        click("book")
                        assert(not WorldMapFrame:IsShown())
                    end
                end
                for _,it in ipairs(q[10]) do
                    click("item:"..it)
                    assert(st.item==it and find("q:"..k),it)
                    click("back")
                end
                k=q[6]
            end
        end
    end
    for k in pairs(data.quests) do assert(visited[k]) end
    for key,v in pairs(data.nodes) do if v[3]>0 then assert(mapped[key],key) end end
    for id in pairs(data.item) do
        f.go("item:"..id)
        checkIcon(id,id==3637 or id==9338)
        assert(st.item==id and st.view=="item")
        if f.srcI[id] then assert(find("source:"..id)) end
    end
end
walk()
walk()
f.go("fac:A")
local count=table.getn(created)
for scale=7,15 do
    DFUI.tempDB["GUI-Dragonflight"].guiFontScale=scale/10
    for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        UIParent:SetWidth(res[1]) UIParent:SetHeight(res[2])
        SlashCmdList.DFUIADVENTURE() SlashCmdList.DFUIADVENTURE()
        assert(f:IsShown() and f:GetWidth()==800 and f:GetHeight()==496)
        assert(f:GetWidth()+64<=UIParent:GetWidth() and f:GetHeight()+48<=UIParent:GetHeight())
        f.go("pin:10") click("q:166") click("step:65") click("route:U266")
        assert(st.view=="world") click("back") click("step:166") click("item:2042")
        click("q:166") click("view:map") click("pin:10")
        assert(st.view=="loot" and st.b==10)
    end
end
assert(count==table.getn(created),"Frame pool grew "..count.." -> "..table.getn(created))
dofile("tests/adventure_instances.lua")(f,created,find,click,fire,arg[3],locale,DFUI_TEST_TOC)
dofile("tests/adventure_items.lua")(f,find,click,fire)
dofile("tests/adventure_fullcheck.lua")(f,find,click,fire,layer,locale,DFUI_TEST_TOC,arg[3])
SlashCmdList.DFUIADVENTURE()
assert(not f:IsShown() and not rawget(f,"QUEST_LOG_UPDATE") and not rawget(f,"PLAYER_LEVEL_UP"))
log("PASS guide "..locale.." "..DFUI_TEST_TOC.." 36 cases, stable pool of "..count.." regions")
