-- Lua 5.0.3. Reuse the native driver and its player/login fixtures.
local log=print
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a")
f:close()
local cut=assert(string.find(src,"local function verifyPress()",1,true))
assert(loadstring(string.sub(src,1,cut-1).."end"))()
local R,N=DFUI.Raid,DFUI.Tweaks
local db=DFUI.tempDB.Raid
for k,v in pairs(DFUI.defaults.Raid) do db[k]=N.Clone(v[1]) end
assert(db.dragon and db.width==72 and db.height==36 and db.rows==5 and db.gap==0 and db.powerSize==8)
local function texture(t)
    function t:SetTexture(v) self.path=v return true end
    function t:GetTexture() return self.path end
    function t:SetTexCoord(...) self.coords=arg end
    return t
end
local make=CreateFrame
function CreateFrame(...)
    local t=make(unpack(arg))
    function t:CreateTexture() return texture(CreateFrame()) end
    return t
end
function UIParent:CreateTexture() return texture(CreateFrame()) end
local function pos(t,x,y,w,h)
    assert(t.point[4]==x and t.point[5]==-y and t.w==w and t.h==h,
        (t.path or "region").." expected "..x..","..y.." "..w.."x"..h)
end
local first=R.cells[1]
for _,cell in ipairs(R.cells) do
    function cell:CreateTexture() return texture(CreateFrame()) end
    texture(cell.front)
    function cell.front:CreateTexture() return texture(CreateFrame()) end
    texture(cell.buffs[1]) texture(cell.buffs[2]) texture(cell.threat) texture(cell.dispel)
    texture(cell.hp.fill) texture(cell.mp.fill)
end
local role="TANK"
UnitGroupRolesAssigned=function(u) if u=="raid1" or u=="player" then return role end end
UnitIsUnit=function(u,v) return u=="raid1" and v=="target" end
UnitBuff=function(u,i) if i<=2 then return R.buffIcons[1] end end
local stacks=2
UnitDebuff=function(u,i)
    if i==1 then return "magic",stacks,"Magic" end
    if i==2 then return "curse",1,"Curse" end
end
local function verify()
    R:Layout()
    local b=assert(R.units.raid1)
    assert(R.mediaOK and b.layout.dragon and b==first and R:Valid(b))
    assert(R.root.w==576 and R.root.h==194 and R.headers[1]:GetText()==string.format(DFUI.L("小队 %d"),1))
    pos(b.hp,1,1,70,26) pos(b.mp,1,27,70,8)
    assert(b.hp.fill.path==R.art.."raid-bar-hp-fill.tga" and b.mp.fill.path==R.art.."raid-bar-resource-fill.tga")
    pos(b.roleIcon,3,2,12,12) pos(b.label,15,3,54,db.nameSize)
    assert(b.selected:IsShown() and b.selected.coords[3]==37/128 and b.threat.coords[3]==1/128)
    assert(b.back.coords[4]==34/64 and b.roleIcon.coords[3]==22/64)
    R:Auras(b)
    pos(b.harm[1],3,15,11,11) pos(b.harm[2],14,15,11,11)
    pos(b.buffs[1],58,15,11,11) pos(b.buffs[2],47,15,11,11)
    pos(b.dispel,57,2,12,12)
    assert(b.harm[1].stack:IsShown() and b.dispel.path==R.art.."raid-icon-debuffcurse.tga")
    assert(b.harm[1].edge.coords[1]==38/128 and b.harm[1].edge.coords[4]==33/64)
    do
        local writes,reads=0,0
        local restore={}
        local function watch(obj,key)
            local fn=obj[key]
            table.insert(restore,function() obj[key]=fn end)
            obj[key]=function(self,...)
                writes=writes+1
                return fn(self,unpack(arg))
            end
        end
        for _,t in ipairs({b.harm[1],b.harm[2],b.harm[1].edge,b.harm[2].edge,b.buffs[1],b.buffs[2],b.dispel}) do
            watch(t,"SetTexture") watch(t,"SetTexCoord") watch(t,"SetVertexColor")
        end
        watch(b.dispel,"Show") watch(b.harm[1].stack,"SetText")
        local read=UnitDebuff
        UnitDebuff=function(u,i) reads=reads+1 return read(u,i) end
        for n=1,10 do R:Auras(b) end
        assert(reads==30 and writes==0,"repeated aura painting or skipped scan")
        for _,reset in ipairs(restore) do reset() end
        local t=b.harm[1]
        local set,attempts=t.SetTexture,0
        function t:SetTexture(path)
            attempts=attempts+1
            if attempts==1 then return false end
            set(self,path) -- 1.12 may return nil, verify the actual texture
        end
        UnitDebuff=function(u,i)
            if i==1 then return "replacement",101,"Curse" end
            return read(u,i)
        end
        R:Auras(b) R:Auras(b) R:Auras(b)
        assert(attempts==2 and t.path=="replacement" and t.stack:GetText()=="*")
        t.SetTexture,UnitDebuff=set,read
    end
    stacks=1 R:Auras(b) assert(not b.harm[1].stack:IsShown())
    stacks=2 R:Auras(b) assert(b.harm[1].stack:IsShown() and b.harm[1].path=="magic")
    db.debuffs=false R:Auras(b) assert(not b.harm[1]:IsShown() and b.dispel:IsShown())
    db.debuffs=true stacks=2
    role="NONE" R:Layout()
    pos(b.label,4,3,65,db.nameSize)
    assert(not b.roleIcon:IsShown())
    role="HEALER" db.hidePower=true R:Layout() R:Auras(b)
    pos(b.hp,1,1,70,34) pos(b.buffs[1],58,23,11,11)
    assert(not b.mp:IsShown() and b.roleIcon.coords[3]==1/64)
    db.prediction=true
    db.healDisplay="仅数字"
    R:Predict({UnitGetIncomingHeals=function() return 2345 end},noop)
    assert(b.incoming:GetText()=="+2345" and b.indicatorPlan.ay+b.indicatorPlan.size==26)
    do
        local text,hide,writes=b.incoming.SetText,b.rez.Hide,0
        function b.incoming:SetText(v) writes=writes+1 text(self,v) end
        function b.rez:Hide() writes=writes+1 hide(self) end
        R:Predict({UnitGetIncomingHeals=function() return 2345 end},noop)
        assert(writes==0 and b.incoming:GetText()=="+2345")
        b.incoming.SetText,b.rez.Hide=text,hide
    end
    R:Predict({UnitGetIncomingHeals=function() return 0 end},noop)
    assert(b.incoming:GetText()=="" and b.indicatorPlan.ay==23)
    db.hidePower=false
    GetReadyCheckStatus=function() return "ready" end
    R.readyUntil=true R:ReadyCheck() assert(b.ready:IsShown())
    R.readyUntil=nil R:ReadyCheck() assert(not b.ready:IsShown())
    UnitIsDeadOrGhost=function(u) return u=="raid1" end
    R:Update(b)
    assert(b.state:IsShown() and not b.harm[1]:IsShown() and not b.buffs[1]:IsShown())
    local bottom=-b.label.point[5]+b.label.h
    assert(-b.state.point[5]>=bottom+1,"name overlaps death label: "..bottom.." / "..-b.state.point[5])
    db.prediction=true
    R:Predict({UnitHasIncomingResurrection=function() return true end,UnitGetIncomingHeals=function() return 0 end},noop)
    assert(b.rez:IsShown() and not b.state:IsShown())
    assert(-b.rez.point[5]>=bottom+1 and -b.rez.point[5]+b.rez.h<=b.layout.h,
        "name overlaps resurrection icon")
    assert(b.rez.point[4]+b.rez.w<=b.layout.w-36.16,"resurrection text gap below 1")
    UnitIsDeadOrGhost=noop R:Update(b)
    assert(not b.rez:IsShown() and not b.state:IsShown())
    assert(b.indicatorPlan.display==db.nameSize and b.indicatorPlan.top==b.layout.hy+1)
    local online=UnitIsConnected
    UnitIsConnected=function(u) return u~="raid1" end
    R:Update(b) assert(b.state:IsShown() and b.status=="离线" and b.state:GetText()==DFUI.Typography.RaidStatus("离线",b.state,b.state:GetWidth()))
    UnitIsConnected=online
    db.tracking=true db.trackSpell1="Curse" R:Layout() R:Auras(b)
    assert(not b.layout.dragon and b.dots[1]:IsShown() and b.dispel.w==5 and not b.back:IsShown())
    do
        local lib,spell=DFUI_Libs.libtipscan,db.trackSpell2
        local name="Renew"
        local tip={SetUnitBuff=noop,SetUnitDebuff=noop,GetLine=function() return name end}
        DFUI_Libs.libtipscan={GetScanner=function() return tip end}
        db.trackSpell2="Renew"
        R:Layout() R:Auras(b)
        local slots=b.auraCache
        assert(b.dots[2]:IsShown())
        name="Other"
        R:Layout(true) R:Auras(b)
        assert(not b.dots[2]:IsShown() and b.auraCache==slots,"same icon retained stale name")
        DFUI_Libs.libtipscan,db.trackSpell2=lib,spell
    end
    db.tracking=false db.compact=true R:Layout() assert(not b.layout.dragon)
    db.compact=false db.dragon=false R:Layout()
    assert(not b.selected:IsShown() and not b.back:IsShown() and not b.roleIcon:IsShown())
    db.dragon=true R:Layout() R:Auras(b)
    assert(b.layout.dragon and b.selected:IsShown() and b.buffs[1].w==11)
    local num=GetNumRaidMembers
    GetNumRaidMembers=function() return 0 end
    PARTY="Party"
    db.partyMode=true R:Layout()
    assert(R.headers[1]:GetText()==PARTY)
    assert(R.cells[1]==first and first.unit=="player" and R.units.party4 and R.root.w==72 and R.root.h==194)
    assert(R:Valid(first) and first.role=="HEALER")
    GetNumRaidMembers=num db.partyMode=false
    GROUP_NUMBER="Group %d"
    R:Layout() assert(R.headers[8]:GetText()=="Group 8")
    local tiny=texture(CreateFrame())
    for k,x in pairs({TANK=37,HEALER=19,DAMAGER=1}) do
        DFUI.PartyArt.Role(tiny,k) assert(tiny.coords[1]==x/64 and tiny.coords[4]==17/32)
    end
    DFUI.PartyArt.Role(tiny,"NONE") assert(not tiny:IsShown())
    R.mediaOK=false R:Layout() assert(not first.layout.dragon and db.dragon)
    R.mediaOK=true R:Layout()
end
verify()
-- Read the actual anchors set on the cell, including compact spaces
-- with a top resource bar. Recovery must remove the status-only size cap.
do
    local config=N.Clone(db)
    local b=first
    local count=0
    for _,side in ipairs({"顶部","底部","左侧","右侧","隐藏"}) do
        config.powerSide=side config.hidePower=side=="隐藏"
        for _,width in ipairs({48,72,160}) do
            for height=21,64 do
                for _,font in ipairs({8,15,18}) do
                    config.width,config.height,config.nameSize=width,height,font
                    local p=R:Plan(config,{},false,true)
                    if p.dragon then
                        R:Clear(b) R:Skin(b,p,"TANK")
                        b.status="死亡"
                        R:ArrangeIndicators(b,0,0,0)
                        local edge=-b.label.point[5]+b.label.h
                        assert(b.label.h>=8 and -b.state.point[5]>=edge+1 and -b.rez.point[5]>=edge+1)
                        assert(-b.state.point[5]+b.state.h<=height and -b.rez.point[5]+b.rez.h<=height)
                        -- 012F measured 35.1553 units at 9 pt. The 10 pt text scales to 38.84.
                        assert(b.rez.point[4]>=1 and b.rez.w>=8 and width-38.84-(b.rez.point[4]+b.rez.w)>=0)
                        assert(-b.state.point[5]==b.indicatorPlan.statusY and b.state.h==b.indicatorPlan.statusH)
                        b.status=nil
                        R:ArrangeIndicators(b,0,0,0)
                        assert(b.label.h==font and -b.label.point[5]==p.hy+2)
                        count=count+1
                    end
                end
            end
        end
    end
    R:Layout()
    assert(count>0)
    log("PASS: death, resurrection and restored name bounds",count)
end
-- A 15-unit name starts at y=3. The default icon row used to start at
-- y=15 even in name-first mode, including while the first six buffs fit.
do
    local oldMode,oldSize=db.buffLayout,db.nameSize
    db.nameSize=15
    local p=R:Plan(db,{},false,true)
    db.buffLayout="姓名优先"
    local a=R:DragonPlan(p,"TANK",false,1,6,0,db)
    assert(a.display==15 and a.count==6 and a.ay>=a.top+1+a.display,
        "name-first overlaps at 72x36: label bottom "..(a.top+1+a.display)..", buffs top "..a.ay)
    local b=R:DragonPlan(p,"TANK",false,1,6,2,db,true)
    assert(b.ay-1>=b.top+1+b.display and b.display==15 and b.shown==1 and b.ay+b.size<=26)
    -- At 18 units with a short health bar the label and buffs must share a row.
    db.nameSize=18
    local short=R:Plan(db,{},false,true)
    short.hp=19
    local c=R:DragonPlan(short,"TANK",false,1,6,0,db)
    assert(c.count>0 and c.count<6 and c.display==18 and c.width>=36)
    assert(c.x+c.width<c.right-c.count*c.size)
    local tight=R:DragonPlan(short,"TANK",true,3,6,3,db)
    assert(tight.shown==3 and tight.ds>0 and tight.top+1+tight.display<=tight.ay-1)
    assert(tight.x+tight.width<=tight.right-tight.shown*tight.ds)
    db.buffLayout="完整优先"
    local full=R:DragonPlan(p,"TANK",false,1,6,0,db)
    assert(full.size==11 and full.count==6 and full.ay==15)
    local pair=R:DragonPlan(p,"HEALER",false,1,2,2,db)
    assert(pair.top+1+pair.display<=pair.ay-1,
        "full priority: name bottom "..(pair.top+1+pair.display)..", debuff border "..(pair.ay-1))
    assert(pair.size==11 and pair.ay==15 and pair.x==15 and pair.ds==12 and pair.count==2)
    assert(full.top+1+full.display<=full.ay)
    local clear=R:DragonPlan(p,"HEALER",false,1,1,1,db)
    assert(clear.display==15 and clear.x==15 and clear.width==42)
    local noRole=R:DragonPlan(p,nil,false,0,0,1,db)
    assert(noRole.x==4 and noRole.display==11)
    db.nameSize=15
    R:Layout()
    local sample=R.units.raid1
    R:ArrangeIndicators(sample,1,2,2)
    assert(sample.label.h==11 and sample.harm[2]:IsShown() and sample.buffs[2]:IsShown())
    R:ArrangeIndicators(sample,0,0,0)
    assert(sample.label.h==15 and not sample.harm[2]:IsShown() and not sample.buffs[2]:IsShown())
    local cell=R.units.raid1
    R:ArrangeIndicators(cell,1,6,0)
    assert(cell.indicatorPlan.size==11)
    db.buffLayout="姓名优先"
    R:ArrangeIndicators(cell,1,6,0)
    assert(cell.indicatorPlan.mode==db.buffLayout and cell.indicatorPlan.count==6)
    db.buffLayout,db.nameSize=oldMode,oldSize
end
local checks=0
for _,dim in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    UIParent:SetWidth(dim[1]) UIParent:SetHeight(dim[2])
    for _,scale in ipairs({.8,1}) do
        function UIParent:GetEffectiveScale() return scale end
        for step=7,15 do
            DFUI.tempDB["GUI-Dragonflight"].guiFontScale=step/10
            local p=R:Plan(db,R:SampleGroups(40),false,true)
            assert(p.width==576 and p.height==194 and p.width*scale<dim[1] and p.height*scale<dim[2])
            for i,c in ipairs(p.cells) do
                assert(c.x==math.floor((i-1)/5)*72 and c.y==14+math.mod(i-1,5)*36)
            end
            checks=checks+1
        end
    end
end
local total=0
for _,edge in ipairs({"底部","顶部","左侧","右侧","隐藏"}) do
    db.powerSide=edge db.hidePower=edge=="隐藏"
    for _,size in ipairs({2,4,6,8}) do
        db.powerSize=size
        for _,width in ipairs({48,64,72,160}) do
            for _,height in ipairs({12,24,28,32,36,64}) do
                db.width,db.height=width,height
                local p=R:Plan(db,{},false,true)
                assert(p.hw*p.hp+p.mw*p.mh==(width-2)*(height-2))
                if p.dragon then
                    for _,marked in ipairs({true,false}) do
                        for shown=0,3 do
                            for n=0,6 do
                                for bad=0,3 do
                                    for _,mode in ipairs({"完整优先","姓名优先"}) do
                                        db.buffLayout=mode
                                        local a=R:DragonPlan(p,"TANK",marked,shown,n,bad,db)
                                        assert(a.x>=p.hx and a.width>=a.display and a.display>0 and a.x+a.width<=a.right-shown*a.ds)
                                        assert(a.ay+a.size<p.hy+p.hp and a.ay>=a.top+12)
                                        assert(a.left+a.size*bad<=a.right-a.size*a.count and a.size>=3)
                                        assert(a.count==n or mode=="姓名优先")
                                        if mode=="完整优先" then
                                            local y=a.top+1+a.display
                                            if bad>0 and a.left+bad*a.size+1>a.x then assert(y<=a.ay-1) end
                                            if n>0 and a.right-n*a.size<a.x+a.width then assert(y<=a.ay) end
                                        end
                                        if mode=="姓名优先" then
                                            local labelBottom=a.top+1+a.display
                                            if bad>0 then assert(labelBottom<=a.ay-1) end
                                            if a.count>0 then
                                                assert(labelBottom<=a.ay or a.x+a.width<a.right-a.count*a.size)
                                            end
                                            if p.h-p.hy>=27 then
                                                local digits=R:DragonPlan(p,"TANK",marked,shown,n,bad,db,true)
                                                local y=digits.top+1+digits.display
                                                assert(digits.display>0 and digits.ay+digits.size<=p.h-10)
                                                assert(digits.ds==a.ds and digits.shown==shown)
                                                if bad>0 then assert(y<=digits.ay-1) end
                                                if digits.count>0 then
                                                    assert(y<=digits.ay or digits.x+digits.width<digits.right-digits.count*digits.size)
                                                end
                                            end
                                        end
                                        total=total+1
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end
log("PASS Dragonflight raid and party",GetLocale(),DFUI_TEST_TOC,"viewport/scale/font inputs",checks,"indicator layouts",total)
