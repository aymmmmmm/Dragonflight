-- Lua 5.0.3. Test real map grouping and texture ownership without loading a character.
DFUI={GetEnv=function() return _G end,Tweaks={},Typography={},GetInfoOrCons=function() return "" end,
    tempDB={WorldMap={questAreas=true}}}
local function noop() end
pfMap={NodeClick=noop}
pfQuest={questlog={[1]={qlogid=3,title="One"},[2]={qlogid=4,title="Two"}}}
function GetCurrentMapZone() return 1 end
local watch
function GetNumQuestWatches() return watch and 1 or 0 end
function GetQuestIndexForWatch() return watch end
local function widget()
    local t={alpha=.7}
    function t:GetAlpha() return self.alpha end
    function t:SetAlpha(v) self.alpha=v end
    function t:GetFrameLevel() return 1 end
    function t:GetWidth() return 1002 end
    function t:GetHeight() return 668 end
    function t:CreateTexture() return widget() end
    function t:SetTexCoord(l,r,top,bottom)
        assert(l>=0 and r<=1 and top>=0 and bottom<.5,"unexpected gold or invalid tile")
    end
    return setmetatable(t,{__index=function(t,k) if string.find(k,"^%u") then return noop end end})
end
CreateFrame=widget
dofile("modules/map/pfquest.lua")
dofile("modules/map/questareas.lua")
local N,P=DFUI.Tweaks,DFUI.MapQuestCompat
function N:QuestBadge(b)
    function b:PaintBadge(number,active) self.chosen=active end
end
local layer=N:MapQuestAreas(widget(),{})
local function spawn(id,x,y,item,zone)
    local pin=widget()
    pin.tex=widget()
    pin.GetScript=function() return pfMap.NodeClick end
    pin.node={info={questid=id,QTYPE="ITEM_OBJECTIVE_LOOT",x=x,y=y,zone=zone or 3,
        item={item},addon="PFQUEST"}}
    layer:Add(pin)
    return pin
end
local function group(id,x,y,item,zone)
    local pin
    for i=1,6 do pin=spawn(id,x+i*.12,y+math.mod(i,2)*.25,item,zone) end
    return pin
end

-- A duplicate is not density. Groups are anchored to a real point, even for a crescent.
local same=P.QuestSites({{1,1},{1,1},{1,1},{1,1}})
assert(not same[1].dense and same[1].size==1)
local pair=P.QuestSites({{70,30},{70,30.2},{70,31},{73,40}})
assert(not pair[1].dense and pair[1].size==3 and pair[2].size==1)
local chain={{10,20},{10.2,20},{10,20.2},{10.2,20.2},{32,20},{32.2,20},{32,20.2},{32.2,20.2}}
for i=12,30,2 do table.insert(chain,{i,20}) end
local sites=P.QuestSites(chain)
assert(sites[1].dense and sites[2].dense and not sites[3].dense)
for _,s in ipairs(sites) do
    local found=false
    for _,p in ipairs(s.points) do
        if p==s.rep then found=true end
        assert(math.abs(p[1]-s.rep[1])<5,"sparse chain bridged the gap")
    end
    assert(found)
end

assert(layer:Begin())
local first=group(1,10,10,"A")
local other=group(1,10.1,10.1,"B")
local cross=group(1,10,10,"A",4)
local last=group(1,80,80,"A")
local two=group(2,10,10,"A")
local lone=spawn(2,50,50,"C")
layer:Finish()
local a,b=layer.regions[1],layer.regions[2]
local left,right,goal,zone=a.byPin[first],a.byPin[last],a.byPin[other],a.byPin[cross]
assert(a.number==1 and b.number==2 and not a.markers[2] and table.getn(a.sites)==4)
assert(layer.tileCount==0 and left~=goal and left~=zone and left~=right)
watch=4 layer:RefreshWatch()
assert(b.badge.chosen and b.lit and not a.lit and lone.tex:GetAlpha()==.7)
layer:Focus(1,true,{first},"item","A")
assert(left.lit and right.lit and not goal.lit and b.lit and not a.badge.chosen)
layer:Focus(1,true,{},"item","Missing")
assert(not a.lit and b.lit)
layer:Focus(nil)
layer:Select(1)
assert(a.badge.chosen and not b.badge.chosen and not b.lit)
local x,y=a.badge.cx,a.badge.cy
layer:Focus(1,true,{last})
assert(a.badge.cx>700 and a.primary==right)
layer:Focus(nil)
assert(a.badge.cx==x and a.badge.cy==y)
assert(layer:Locate(1,"item","B",goal.rep)==a.badge)
assert(goal.lit and not left.lit and not right.lit)
layer:Locate(nil)
assert(a.badge.cx==x and a.badge.cy==y and left.lit and right.lit)
layer:Hover(other)
assert(goal.lit and not left.lit and other.tex:GetAlpha()==.7)
layer:Hover(nil)
assert(other.tex:GetAlpha()==0 and left.lit)
layer:Hover(last)
assert(a.primary==right and right.lit and not left.lit and a.badge.cx>700)
layer:Hover(nil)
assert(a.primary==a.home and a.badge.cx==x and a.badge.cy==y)
first.tex:SetAlpha(.3)
layer:Clear()
assert(first.tex:GetAlpha()==.3 and other.tex:GetAlpha()==.7 and two.tex:GetAlpha()==.7)

-- Turtle #40228, NPC #91766 has two virtually coincident entries on map 3.
-- The native pfQuest cluster retains its click target and is not a second badge.
assert(layer:Begin())
pfQuest.questlog[40228]={qlogid=7,title="Captain"}
local function captainPin(x,y)
    local pin=widget()
    pin.tex=widget()
    pin.GetScript=function() return pfMap.NodeClick end
    pin.node={info={questid=40228,zone=3,x=x,y=y,QTYPE="UNIT_OBJECTIVE",
        spawnid=91766,spawn="Captain",addon="PFQUEST"}}
    layer:Add(pin)
    return pin
end
local captain=captainPin(41.5,29.8)
local second=captainPin(41.44,29.75)
local cluster=widget()
cluster.cluster=true
cluster.node={info={questid=40228,x=41.5,y=29.8,cluster=true}}
layer:Add(cluster)
layer:Finish()
local r=layer.regions[40228]
assert(r.byPin[captain]==r.byPin[second] and not r.sites[1].dense and not r.markers[2])
local dx,dy=r.badge.cx-41.5*10.02,r.badge.cy-29.8*6.68
assert((math.abs(dx)>=23 or math.abs(dy)>=27) and dx*dx+dy*dy<=30*30)
layer:Clear()
assert(captain.tex:GetAlpha()==.7 and second.tex:GetAlpha()==.7)

-- Do not push a number out of a narrow, densely occupied region to avoid
-- invisible pins. The old upward bias and two extra steps could exceed 80.
assert(layer:Begin())
local strip={}
for j=1,24 do
    for i=1,3 do
        table.insert(strip,spawn(1,60+i*.6,25+j*.8,"Strip"))
    end
end
layer:Finish()
local band=layer.regions[1]
local badge=band.badge
local cx,cy=badge.cx,badge.cy
local mx,my=band.home.center[1]*10.02,band.home.center[2]*6.68
assert(band.home.dense and not band.sites[2] and math.abs(my-35*6.68)<6)
assert((cx-mx)*(cx-mx)+(cy-my)*(cy-my)<=15*15)
layer:Locate(1,"item","Strip",{60.6,25.8})
assert(badge.cx==cx and badge.cy==cy)
layer:Locate(nil)
layer:Clear()

-- Even a map with more than 32 sites and more than 512 coarse tiles never drops
-- the quest or unmutes the whole group. Every late point is still addressable.
watch=nil
assert(layer:Begin())
local pins={}
for i=0,11 do
    for j=0,7 do table.insert(pins,group(1,2+i*8,2+j*12,"Packed")) end
end
layer:Finish()
a=layer.regions[1]
assert(table.getn(a.sites)==96 and not a.markers[2])
local fallback=0
for _,site in ipairs(a.sites) do
    assert(site.dense and site.lit)
    if not site.step then fallback=fallback+1 end
    for _,p in ipairs(site.points) do
        assert(a.byPin[p.pin]==site)
        if site.step or p~=site.rep then assert(p.pin.tex:GetAlpha()==0)
        else assert(p.pin.tex:GetAlpha()==.7) end
    end
end
assert(fallback>0 and layer.tileCount<=512)
layer:Focus(1,true,{pins[96]})
assert(a.byPin[pins[96]].step==1 and not a.byPin[pins[1]].lit)
layer:Clear()
for _,p in ipairs(pins) do assert(p.tex:GetAlpha()==.7) end
assert(layer:Begin())
local packed={}
for i=1,2000 do packed[i]=spawn(1,43+i/4000,32+i/3000,"Packed") end
local duplicate=spawn(1,43.5,32+2000/3000,"Packed")
layer:Finish()
local dense=layer.regions[1]
assert(dense.sites[1].size==2000 and not dense.sites[2] and dense.byPin[duplicate]==dense.sites[1])
for _,p in ipairs(packed) do assert(dense.byPin[p]==dense.sites[1] and p.tex:GetAlpha()==0) end
layer:Clear()
for _,p in ipairs(packed) do assert(p.tex:GetAlpha()==.7) end
print("PASS: quest sites, real representatives, split objectives, tracking, precision, budgets and restoration")
