-- Lua 5.0.3, from the addon root. Exercise the actual layout without creating a client.
local log=print
local file=assert(io.open("tests/native.lua"))
local source=file:read("*a")
file:close()
local cut=assert(string.find(source,"local N=DFUI.Tweaks",1,true))
assert(loadstring(string.sub(source,1,cut-1)))()
DFUI:InitTempDB()
local R,db=DFUI.Raid,DFUI.tempDB.Raid
local total,hidden,narrow,conflicts=0,0,0,0
local function check(w,h,font,watch,marked,d,n,safe)
    local p=R:IndicatorPlan(w,h,font,watch,marked,d,n,db)
    local top=p.center-p.display/2
    assert(p.left==(marked and 12 or 0) and p.start==math.max(2,p.left+d*6))
    assert(p.x>=0 and p.width>=p.display and p.display>0 and p.x+p.width<=w)
    assert(top>=0 and top+p.display<=h)
    if top<11 and marked then assert(p.x>=12) end
    if top<10 and d>0 then assert(p.x>=p.start) end
    if top<6 then assert(p.x+p.width<=w-6) end
    if watch and not p.conflict then
        local a=watch.area
        if watch.slots[2]~=nil then assert(top>=a.top+a.size) end
        if watch.slots[7]~=nil then assert(top+p.display<=a.bottom-a.size) end
    end
    assert(p.count>=0 and p.count<=n and (safe or n==p.count))
    assert(not safe or not p.overlap)
    if p.count>0 then
        assert(p.size>=4 and p.size<=7 and p.dx>=p.size and p.step>=p.size)
        assert(p.cols>=1 and p.count<=2*p.cols)
        local x=R:BuffPoint(p,p.cols)
        local _,y=R:BuffPoint(p,p.count)
        assert(x+p.size<=w-6 and y+p.size<=11)
        if safe and y+p.size>top then
            assert(p.x>=x+p.size+1 and p.width>=font*2)
        end
    end
    total=total+1
    if p.count<n then hidden=hidden+1 end
    if p.width<font then narrow=narrow+1 end
    if p.conflict then conflicts=conflicts+1 end
end
db.buffs,db.dispel,db.tracking,db.trackSize=true,true,true,6
db.powerSide,db.powerSize,db.hidePower="底部",4,false
local groups={}
for w=48,160 do
    for h=12,64 do
        db.width,db.height=w,h
        local area=R:Plan(db,groups,false,false,false).aura
        local watch=area and {area=area,slots={[2]=false,[7]=true}}
        for size=8,18 do
            local f=math.min(h-2,size)
            for m=0,1 do
                for d=0,3 do
                    for n=0,6 do
                        db.buffLayout="完整优先"
                        check(w,h,f,watch,m==1,d,n,false)
                        db.buffLayout="姓名优先"
                        check(w,h,f,watch,m==1,d,n,true)
                    end
                end
            end
        end
    end
end
assert(total==7378448)
log("PASS raid layouts",total,"reduced",hidden,"narrow",narrow,"watch warnings",conflicts)
for _,side in ipairs({"顶部","底部","左侧","右侧","隐藏"}) do
    db.powerSide,db.hidePower,db.powerSize,db.trackSize=side,side=="隐藏",6,10
    for _,w in ipairs({48,64,96,160}) do
        for h=32,64 do
            db.width,db.height=w,h
            local area=R:Plan(db,groups,false,false,false).aura
            for size=8,18 do
                for _,policy in ipairs({"完整优先","姓名优先"}) do
                    db.buffLayout=policy
                    check(w,h,size,{area=area,slots={[2]=true,[7]=true}},true,3,6,policy=="姓名优先")
                end
            end
        end
    end
end
log("PASS power positions and large tracking dots",total-7378448)

-- A bottom-only rule can constrain a half-unit center even when the rounded top fits.
local before=total
for _,side in ipairs({"顶部","右侧","底部","左侧","隐藏"}) do
    db.powerSide,db.hidePower=side,side=="隐藏"
    for w=48,96,8 do
        for size=3,10 do
            for h=32,64 do
                db.width,db.height,db.trackSize=w,h,size
                local area=R:Plan(db,groups,false,false,false).aura
                local watch={area=area,slots={[7]=false}}
                for font=8,18 do
                    for _,mode in ipairs({"完整优先","姓名优先"}) do
                        db.buffLayout=mode
                        check(w,h,font,watch,true,3,6,mode=="姓名优先")
                    end
                end
            end
        end
    end
end
log("PASS bottom-only tracking",total-before)

-- Each class captures its list at module load. Recreate that boundary in this test process.
local base=CreateFrame
function CreateFrame(kind,name,parent)
    local f=base(kind,name)
    f.parent=parent
    function f:GetFrameLevel() return self.level or 5 end
    function f:SetFrameLevel(level) self.level=level end
    function f:EnableMouse(on) self.mouse=on end
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:SetTexture(r,g,b) self.r,self.g,self.b=r,g,b end
    function f:GetWidth() return 63.9999 end
    function f:GetHeight() return 31.9999 end
    function f:Show() self.visible=true end
    function f:Hide() self.visible=false end
    function f:IsShown() return self.visible end
    return f
end
local types={"Curse","Poison","Poison","Disease","Magic"}
local expected={PALADIN="PDM",PRIEST="DM",MAGE="C",DRUID="CP",SHAMAN="PD",WARLOCK="M",
    HUNTER="",WARRIOR="",ROGUE=""}
local colors={P={0,1,0},D={1,1,0},C={1,0,1},["M"]={.2,.6,1}}
local function yes() return true end
UnitIsConnected=yes
UnitIsDeadOrGhost=noop
UnitDebuff=function(_,i) if types[i] then return "tex",1,types[i] end end
-- Exercise the same live switches as an installed raid frame, including a
-- pending shutdown. Stubbing the master option would mask lost indicators.
assert(db.enabled and db.dispel and db.buffs)
db.buffLayout="完整优先"
for class,order in pairs(expected) do
    UnitClass=function() return class,class end
    dofile("modules/unit/raidindicators.lua")
    local raid=DFUI.Raid
    raid.Valid=yes
    local b=CreateFrame()
    b.unit="raid1"
    raid:Indicators(b)
    local layer=b.mark.parent
    assert(layer.parent==b and layer.level==6 and layer.mouse==false and b.threat.parent==layer)
    assert(table.getn(b.dispels)==string.len(order) and b.buffs[1].parent==b)
    UnitBuff=function(_,i) if i<=6 then return raid.buffIcons[1] end end
    b.mark:Show()
    raid:Auras(b)
    assert(b.indicatorPlan.w==64 and b.indicatorPlan.h==32)
    assert(b.indicatorPlan.count==(class=="ROGUE" and 0 or 6))
    for i,icon in ipairs(b.dispels) do
        local rgb=colors[string.sub(order,i,i)]
        assert(icon.visible and icon.parent==layer and icon.r==rgb[1] and icon.g==rgb[2] and icon.b==rgb[3])
    end
    DFUI:SetTempDBNoCallback("Raid","enabled",false)
    raid:Auras(b)
    assert(b.indicatorPlan.count==(class=="ROGUE" and 0 or 6))
    for _,icon in ipairs(b.dispels) do assert(icon.visible) end
    db.buffs,db.dispel=false,false
    raid:Auras(b)
    assert(b.indicatorPlan.count==0)
    for _,icon in ipairs(b.dispels) do assert(not icon.visible) end
    db.buffs,db.dispel=true,true
    raid:Auras(b)
    assert(b.indicatorPlan.count==(class=="ROGUE" and 0 or 6))
    for _,icon in ipairs(b.dispels) do assert(icon.visible) end
    DFUI:SetTempDBNoCallback("Raid","enabled",true)
end
log("PASS nine class filters, first-seen dispel colors, above-text layer and mouse passthrough")
