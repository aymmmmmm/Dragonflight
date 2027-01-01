local N=DFUI.Tweaks
local R={cells={},units={},dirty={},feedback={},headers={}}
DFUI.Raid=R
local _,class=UnitClass("player")
local rules={
    Magic={PALADIN=1,PRIEST=1,WARLOCK=1},
    Poison={DRUID=1,PALADIN=1,SHAMAN=1},
    Disease={PRIEST=1,PALADIN=1,SHAMAN=1},
    Curse={DRUID=1,MAGE=1},
}
local colors={Magic={.2,.6,1},Poison={0,1,0},Disease={1,1,0},Curse={1,0,1}}
local buffs={}
R.buffIcons=DFUI_Libs.raidBuffs[class] or {}
for _,path in ipairs(R.buffIcons) do buffs[path]=true end
R.dispelColors={}
for _,kind in ipairs({"Magic","Poison","Disease","Curse"}) do
    if rules[kind][class] then table.insert(R.dispelColors,colors[kind]) end
end
local function tex(b,w,h,x,y)
    local t=b:CreateTexture(nil,"OVERLAY")
    t:SetWidth(w) t:SetHeight(h)
    t:SetPoint("TOPLEFT",b,"TOPLEFT",x,y)
    t:Hide()
    return t
end

function R:IndicatorLayer(parent)
    local layer=CreateFrame("Frame",nil,parent)
    layer:SetAllPoints(parent)
    layer:SetFrameLevel(parent:GetFrameLevel()+1)
    layer:EnableMouse(false)
    return layer
end

function R:Indicators(b)
    local layer=self:IndicatorLayer(b)
    b.mark=tex(layer,11,11,1,0)
    b.dispels={}
    for i=1,table.getn(self.dispelColors) do
        b.dispels[i]=tex(layer,5,8,(i-1)*6,-2)
    end
    b.dispel=b.dispels[1]
    b.threat=tex(layer,5,5,0,0)
    b.threat:ClearAllPoints()
    b.threat:SetPoint("TOPRIGHT",b,"TOPRIGHT",-1,-1)
    b.threat:SetTexture(1,.1,.08,1)
    b.flash=DFUI.Typography.Apply(b:CreateFontString(nil,"OVERLAY"),"alert")
    b.flash:SetPoint("CENTER",b,"CENTER",0,1)
    b.incoming=DFUI.Typography.Apply(b:CreateFontString(nil,"OVERLAY"),"barValue",nil,nil,DFUI.Typography.small)
    b.incoming:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,0)
    b.incoming:SetTextColor(.4, 1, .4)
    b.buffs={}
    for i=1,6 do b.buffs[i]=tex(b,7,7,i*8-6,-1) end
end
function R:WatchPoint(area,i)
    local x=(i==1 or i==4 or i==6) and area.left or (i==2 or i==7)
        and math.floor((area.left+area.right-area.size)/2) or area.right-area.size
    local y=i<=3 and area.top or i>=6 and area.bottom-area.size
        or math.floor((area.top+area.bottom-area.size)/2)
    return x,y,area.size
end

local kinds={magic="Magic",poison="Poison",disease="Disease",curse="Curse",
    ["魔法"]="Magic",["中毒"]="Poison",["疾病"]="Disease",["诅咒"]="Curse"}
function R:CompileRules(db,area)
    if not area then return end
    local watch={names={},types={},slots={},area=area}
    for i=1,8 do
        for part in string.gfind(db["trackSpell"..i],"[^/]+") do
            local name=string.lower((string.gsub(part,"^%s*(.-)%s*$","%1")))
            if name~="" then
                local kind=kinds[name]
                local map,key=kind and watch.types or watch.names,kind or name
                map[key]=map[key] or {}
                map[key][i]=true
                watch.slots[i]=db["trackMissing"..i]
            end
        end
    end
    if next(watch.slots) then return watch end
end

local function markMatches(hits,slots)
    if slots then for i in pairs(slots) do hits[i]=true end end
end
local function readAura(b,hits,index,icon)
    -- UNIT_AURA and roster changes invalidate names, including identical icons.
    local cache=b.auraCache
    local entry=cache[index]
    if not entry or entry.icon~=icon then
        local tip=DFUI_Libs.libtipscan:GetScanner("RaidAura")
        if index>0 then tip:SetUnitBuff(b.unit,index) else tip:SetUnitDebuff(b.unit,-index) end
        local name=tip:GetLine(1)
        if not name or name=="" then hits.unknown=true return end
        if not entry then entry={} cache[index]=entry end
        entry.icon,entry.name=icon,string.lower(name)
    end
    markMatches(hits,R.watch.names[entry.name])
end
local function showRules(b,hits)
    if not hits then
        b.auraCache=nil
        if b.dots then for _,dot in pairs(b.dots) do if dot:IsShown() then dot:Hide() end end end
        return
    end
    b.dots=b.dots or {}
    local db=DFUI.tempDB.Raid
    for i,missing in pairs(R.watch.slots) do
        local dot=b.dots[i]
        if (missing and not hits.unknown and not hits[i]) or (not missing and hits[i]) then
            if not dot then
                dot=tex(b.front,1,1,0,0)
                b.dots[i]=dot
            end
            if dot.watch~=R.watch then
                local x,y,size=R:WatchPoint(R.watch.area,i)
                dot:ClearAllPoints()
                dot:SetPoint("TOPLEFT",b.front,"TOPLEFT",x,-y)
                dot:SetWidth(size) dot:SetHeight(size)
                local color=db["trackTint"..i]
                dot:SetTexture(color[1],color[2],color[3],1)
                dot.watch=R.watch
            end
            if not dot:IsShown() then dot:Show() end
        elseif dot and dot:IsShown() then dot:Hide() end
    end
end
-- Cell-local UI units. Actual spell scans and the preview supply counts independently.
function R:IndicatorPlan(w,h,font,watch,marked,shown,n,db)
    local left=marked and 12 or 0
    local start=math.max(2,left+shown*6)
    local room=w-start-6
    local top=math.floor((h-font)/2)
    local enabled=db.buffs or db.dispel
    if top==10 and (enabled or marked) then top=11 end
    local inset,conflict=2,false
    if watch then
        local a=watch.area
        inset=a.inset
        local lo=watch.slots[2]~=nil and a.top+a.size or 0
        local hi=(watch.slots[7]~=nil and a.bottom-a.size or h)-font
        if lo<=hi then top=math.max(lo,math.min(hi,top)) else conflict=true end
    end
    local l,r=inset,w-inset
    if top<11 and marked then l=math.max(l,12) end
    if top<10 and shown>0 then l=math.max(l,start) end
    if top<6 then r=math.min(r,w-6) end
    -- Large side dots can leave less than one glyph beside three dispels.
    if watch and r-l<font and top<11 and h>=11+font then
        top,l,r=11,inset,w-inset
        conflict=true
    end
    local space=math.min(10,top-1)
    local count,cols=n,math.max(1,n)
    local step=math.min(8,math.floor(room/cols))
    if step<5 then
        cols=math.ceil(n/2)
        step=math.min(5,math.floor(room/cols))
        if 2*step>space then
            if room>=4*n then cols,step=n,4
            else step=math.max(4,math.min(step,math.floor(space/2))) end
        end
    end
    if cols==n and space>=4 then step=math.min(step,space) end
    if db.buffLayout=="姓名优先" and n>0 and math.ceil(n/cols)*math.min(step,7)>space then
        local available=room
        if space<4 then
            -- A side power bar or tracking dots can reserve more than the threat strip.
            available=r-l>=2*font and math.min(w-6,r)-start-2*font-1 or 0
        end
        count=math.max(0,math.min(n,math.floor(available/4)))
        cols=math.max(1,count)
        if count>0 then step=math.min(space<4 and 8 or space,8,math.floor(available/count)) end
    end
    local size=math.min(7,step)
    local dx=space>=4 and room>=cols*size+cols-1 and size+1 or step
    local overlap=false
    if count>0 and size+(math.ceil(count/cols)-1)*step>space then
        local edge=start+(cols-1)*dx+size+1
        if r-edge>=font then l=math.max(l,edge) else overlap=true end
    end
    local half=math.min(w/2-l,r-w/2)
    if half>=font then l,r=w/2-half,w/2+half end
    local display=math.min(font,r-l)
    local center=top==math.floor((h-font)/2) and h/2 or top+display/2
    -- On odd height differences the natural center adds half a unit to the text bounds.
    if watch and not conflict and watch.slots[7]~=nil then
        center=math.min(center,watch.area.bottom-watch.area.size-display/2)
    end
    return {w=w,h=h,font=font,watch=watch,marked=marked,shown=shown,n=n,enabled=enabled,mode=db.buffLayout,
        left=left,start=start,count=count,cols=cols,step=step,dx=dx,size=size,
        x=l,width=r-l,center=center,display=display,overlap=overlap,conflict=conflict}
end

function R:BuffPoint(plan,i)
    return plan.start+math.mod(i-1,plan.cols)*plan.dx,1+math.floor((i-1)/plan.cols)*plan.step
end

-- 10.1 DefaultCompactUnitFrameSetup. All geometry is in local UI units.
local art=DFUI:GetInfoOrCons("tex").."unitframes\\raid\\"
R.art=art
local roles={TANK={0,22},HEALER={20,1},DAMAGER={20,22}}
local cleanses={}
R.dispelKinds={}
for _,kind in ipairs({"Magic","Poison","Disease","Curse"}) do
    cleanses[kind]=art.."raid-icon-debuff"..string.lower(kind)..".tga"
    if rules[kind][class] then table.insert(R.dispelKinds,kind) end
end
function R:DragonReady()
    if self.mediaOK~=nil then return self.mediaOK end
    local probe=UIParent:CreateTexture(nil,"BACKGROUND")
    probe:Hide()
    self.mediaOK=true
    for _,file in ipairs({"raid-bar-hp-bg","raid-bar-hp-fill","raid-bar-resource-background","raid-bar-resource-fill",
        "raid-framehighlights","raid-icon-rez","ui-debuff-overlays","ui-lfg-icon-portraitroles","raid-icon-debuffmagic",
        "raid-icon-debuffcurse","raid-icon-debuffdisease","raid-icon-debuffpoison","readycheck-ready","readycheck-notready","readycheck-waiting"}) do
        if not DFUI.TrySetTexture(probe,art..file..".tga") then
            self.mediaOK=false
            DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI|r 团队贴图未加载，暂用增强样式。请完全退出并重启游戏。")
            break
        end
    end
    probe:SetTexture(nil)
    return self.mediaOK
end
function R:RoleArt(t,role)
    local xy=roles[role]
    t:SetTexture(art.."ui-lfg-icon-portraitroles.tga")
    t:SetTexCoord(xy[1]/64,(xy[1]+19)/64,xy[2]/64,(xy[2]+19)/64)
end
function R:DispelArt(t,kind)
    local ok=DFUI.TrySetTexture(t,cleanses[kind])
    t:SetTexCoord(.125,.875,.125,.875)
    return ok
end
function R:Highlight(t,target)
    t:SetTexture(art.."raid-framehighlights.tga")
    local y=target and 37 or 1
    t:SetTexCoord(1/128,71/128,y/128,(y+34)/128)
    t:SetVertexColor(1,target and 1 or 0,target and 1 or 0)
end
function R:DebuffArt(t,kind,live)
    -- 预览控件会另作他用，只有团框专属边框可复用贴图。
    if not live or not t.raidEdge then
        local ok=DFUI.TrySetTexture(t,art.."ui-debuff-overlays.tga")
        t:SetTexCoord(38/128,73/128,0,33/64)
        if live then t.raidEdge=ok end
    end
    local c=DebuffTypeColor and (DebuffTypeColor[kind] or DebuffTypeColor.none)
    local r,g,b=.8,0,0
    if c then r,g,b=c.r,c.g,c.b
    elseif colors[kind] then r,g,b=unpack(colors[kind]) end
    if not live or t.raidR~=r or t.raidG~=g or t.raidB~=b then
        t.raidR=nil
        t:SetVertexColor(r,g,b)
        if live then t.raidR,t.raidG,t.raidB=r,g,b end
    end
end
-- An inactive member has no aura row. Keep the name above the status
-- and leave the bottom-right corner free for the resurrection text.
local function statusLayout(p)
    local h=math.min(14,math.floor(p.h/3))
    local name=math.min(p.font,p.h-h-6)
    local top=name+5
    -- The 10 pt "复活中" string and right inset span 38.84 UI units on zhCN.
    local reserve=39
    local size=math.min(30,math.floor(22*math.min(p.w/72,p.h/36)+.5),p.h-top-1,p.w-reserve-1)
    return name,math.max(top,p.h*2/3+2-h),h,
        math.min((p.w-size)/2,p.w-reserve-size),math.max(top,p.h*2/3-2-size/2),size
end
function R:DragonPlan(p,role,marked,shown,n,harmful,db,digits,status)
    local x,y,w,h=p.hx+2,p.hy+1,p.hw-4,p.hp
    local bottom=math.min(p.hy+h-1,digits and p.h-10 or p.h)
    local s=math.min(15,math.floor(11*math.min(p.w/72,p.h/36)+.5),bottom-y-12)
    local count=n
    local nx=x+(marked and 12 or 0)
    local ds=math.min(12,math.floor((x+w-nx-10)/math.max(1,shown)))
    local right=x+w-ds*shown
    local icon=roles[role] and right-nx>=23
    local start=nx+(icon and 12 or 1)
    local display=math.min(p.font,right-start)
    local statusY,statusH
    if status then
        local limit
        limit,statusY,statusH=statusLayout(p)
        y=2
        display=math.min(display,limit)
    end
    if db.buffLayout=="姓名优先" and n+harmful>0 then
        -- The label starts one unit below the top. Debuff borders extend
        -- another unit above their icons. Keep dispels in their own strip.
        local edge=harmful>0 and 1 or 0
        local room=bottom-y-1-display-edge
        if room<4 and harmful==0 then
            -- Share a short row only if two full-width glyphs still fit.
            local available=x+w-start-2*display-1
            count=math.min(n,math.max(0,math.floor(available/4)))
            if count>0 then
                s=math.min(s,math.floor(available/count))
                right=math.min(right,x+w-count*s-1)
            end
        else
            s=math.min(s,math.max(4,room))
            display=math.min(display,bottom-y-1-s-edge)
            count=math.min(n,math.max(0,math.floor(w/s)-harmful))
        end
    end
    s=math.min(s,math.floor(w/math.max(1,count+harmful)))
    if db.buffLayout~="姓名优先" then
        -- Keep the full row at its native size. Only a horizontal intersection
        -- needs vertical clearance, including the one-unit debuff border.
        local harmOver=harmful>0 and x+harmful*s+1>start
        if harmOver or (count>0 and x+w-count*s<right) then
            display=math.min(display,bottom-s-y-1-(harmOver and 1 or 0))
        end
    end
    return {dragon=true,role=icon and role,roleX=nx,top=y,marked=marked,shown=shown,n=n,count=count,
        harmful=harmful,ds=ds,left=x,right=x+w,size=s,ay=bottom-s,digits=digits,mode=db.buffLayout,
        status=status,statusY=statusY,statusH=statusH,
        x=start,width=right-start,display=display,center=y+1+display/2}
end
local function anchor(t,parent,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetWidth(w) t:SetHeight(h)
end
local function dragonRegions(b)
    local f=b.front
    b.back=b:CreateTexture(nil,"BACKGROUND")
    b.back:SetAllPoints(b)
    b.back:SetTexture(art.."raid-bar-hp-bg.tga")
    b.back:SetTexCoord(0,1,0,.53125)
    b.selected=tex(f,1,1,0,0)
    R:Highlight(b.selected,true)
    b.roleIcon=tex(f,12,12,3,-2)
    b.state=DFUI.Typography.Apply(f:CreateFontString(nil,"OVERLAY"),"barValue")
    b.state:SetTextColor(.8, .8, .8)
    b.rez=tex(f,22,22,0,0)
    b.rez:SetTexture(art.."raid-icon-rez.tga")
    b.ready=tex(f,15,15,0,0)
    b.harm={}
    for i=1,3 do
        local icon=tex(f,11,11,0,0)
        icon.edge=tex(f,13,13,0,0)
        icon.stack=DFUI.Typography.Apply(f:CreateFontString(nil,"OVERLAY"),"stack")
        icon.stack:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",1,0)
        b.harm[i]=icon
    end
end
local function hideHarm(icon)
    icon:Hide() icon.edge:Hide() icon.stack:Hide()
end
function R:Skin(b,p,role)
    b.hp.raidTinted,b.mp.raidTinted=nil,nil
    local dragon=p.dragon
    local previous=b.layout
    b.layout,b.role=p,role
    if not dragon and not (previous and previous.dragon) then return end
    if not b.back then dragonRegions(b) end
    if dragon then
        b:SetBackdropColor(0,0,0,0) b:SetBackdropBorderColor(0,0,0,0)
        b.back:Show()
        b.hp:SetTextures(art.."raid-bar-hp-fill.tga",nil)
        b.mp:SetTextures(art.."raid-bar-resource-fill.tga",art.."raid-bar-resource-background.tga")
        b.mp.bg:SetVertexColor(1,1,1,1)
        R:Highlight(b.threat,false)
        anchor(b.threat,b.front,0,0,p.w,p.h)
        anchor(b.selected,b.front,0,0,p.w,p.h)
        anchor(b.mark,b.front,p.hx+2,p.hy+1,11,11)
        b.label:SetJustifyH("LEFT")
        DFUI.Typography.Shadow(b.label)
        local _,sy,h,rx,ry,s=statusLayout(p)
        anchor(b.state,b.front,3,sy,p.w-6,h)
        b.state:SetFont(DFUI.Typography.face,math.min(h,DFUI.Typography.style.barValue.size),"OUTLINE")
        anchor(b.rez,b.front,rx,ry,s,s)
        anchor(b.ready,b.front,(p.w-15)/2,p.h-p.h/3-11,15,15)
        b.incoming:ClearAllPoints()
        b.incoming:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,0)
    else
        b.back:Hide()
        b.incoming:ClearAllPoints()
        b.incoming:SetPoint("BOTTOMRIGHT",b.front,"BOTTOMRIGHT",-2,0)
        b:SetBackdropColor(.035,.04,.06,.92) b:SetBackdropBorderColor(.07,.08,.11,1)
        for _,bar in ipairs({b.hp,b.mp}) do
            bar:SetTextures("Interface\\TargetingFrame\\UI-StatusBar","Interface\\Buttons\\WHITE8X8")
            bar.bg:SetVertexColor(0,0,0,.5)
        end
        b.label:SetJustifyH("CENTER") b.label:SetShadowOffset(0,0)
        b.threat:SetTexture(1,.1,.08,1) b.threat:SetVertexColor(1,1,1)
        b.threat:SetTexCoord(0,1,0,1)
        anchor(b.threat,b.front,p.w-6,1,5,5)
        anchor(b.mark,b.front,1,0,11,11)
        for _,t in ipairs(b.dispels) do
            t:SetWidth(5) t:SetHeight(8) t:SetTexCoord(0,1,0,1)
        end
    end
    for _,t in ipairs(b.buffs) do t.buffX,t.buffY,t.buffSize=nil,nil,nil end
end
local function arrangeDragon(b,shown,n,harmful,db)
    local f,old=b.front,b.indicatorPlan
    local marked=b.mark:IsShown() and true or false
    if old and old.shown==shown and old.n==n and old.harmful==harmful and old.marked==marked
        and old.digits==b.digits and old.mode==db.buffLayout and old.status==b.status then return end
    local p=R:DragonPlan(b.layout,b.role,marked,shown,n,harmful,db,b.digits,b.status)
    b.indicatorPlan=p
    if p.role then
        R:RoleArt(b.roleIcon,p.role)
        anchor(b.roleIcon,f,p.roleX,p.top,12,12)
        b.roleIcon:Show()
    else b.roleIcon:Hide() end
    anchor(b.label,f,p.x,p.top+1,p.width,p.display)
    b.label:SetFont(DFUI.Typography.face,p.display,"")
    if b.lastLabel then DFUI.Typography.RaidName(b.label,b.lastLabel,nil,p.width) end
    for i=1,shown do anchor(b.dispels[i],f,p.right-i*p.ds,p.top,p.ds,p.ds) end
    for i,t in ipairs(b.buffs) do
        if i<=p.count then
            anchor(t,f,p.right-i*p.size,p.ay,p.size,p.size)
            t:Show()
        else t:Hide() end
    end
    for i,t in ipairs(b.harm) do
        if i<=harmful then
            local x=p.left+(i-1)*p.size
            anchor(t,f,x,p.ay,p.size,p.size)
            anchor(t.edge,f,x-1,p.ay-1,p.size+2,p.size+2)
            t.stack:SetFont(DFUI.Typography.face,math.min(DFUI.Typography.style.stack.size,p.size),"OUTLINE")
            t:Show() t.edge:Show()
        else hideHarm(t) end
    end
end

function R:ArrangeIndicators(b,shown,n,harmful)
    if b.layout and b.layout.dragon then
        return arrangeDragon(b,shown,n,harmful or 0,DFUI.tempDB.Raid)
    end
    local db,old=DFUI.tempDB.Raid,b.indicatorPlan
    -- The sliders use whole UI units. Scaled frame getters can be just below an integer.
    local w,h=math.floor(b:GetWidth()+.5),math.floor(b:GetHeight()+.5)
    local font=math.min(db.nameSize or DFUI.Typography.secondary,h-2)
    local marked=b.mark:IsShown() and true or false
    if old and old.w==w and old.h==h and old.font==font and old.watch==self.watch and
        old.marked==marked and old.shown==shown and old.n==n and old.mode==db.buffLayout and
        old.enabled==(db.buffs or db.dispel) then return end
    local p=self:IndicatorPlan(w,h,font,self.watch,marked,shown,n,db)
    b.indicatorPlan,b.iconStart=p,p.start
    if not old or old.left~=p.left then
        for i,icon in ipairs(b.dispels) do
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT",b.front or b,"TOPLEFT",p.left+(i-1)*6,-2)
        end
    end
    for i=1,p.count do
        local icon=b.buffs[i]
        local x,y=self:BuffPoint(p,i)
        if icon.buffX~=x or icon.buffY~=y then
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT",b.front or b,"TOPLEFT",x,-y)
            icon.buffX,icon.buffY=x,y
        end
        if icon.buffSize~=p.size then
            icon:SetWidth(p.size) icon:SetHeight(p.size)
            icon.buffSize=p.size
        end
        icon:Show()
    end
    for i=p.count+1,6 do b.buffs[i]:Hide() end
    if b.label then
        if not old or old.x~=p.x or old.center~=p.center or old.width~=p.width then
            b.label:ClearAllPoints()
            b.label:SetPoint("CENTER",b.front,"TOPLEFT",p.x+p.width/2,-p.center)
            b.label:SetWidth(p.width)
        end
        if not old or old.display~=p.display or old.h~=h then
            b.label:SetFont(DFUI.Typography.face,p.display,"OUTLINE")
            b.label:SetHeight(math.min(h,p.display+3))
        end
        if b.lastLabel and (not old or old.width~=p.width or old.display~=p.display) then
            DFUI.Typography.RaidName(b.label,b.lastLabel,b.status,p.width)
        end
    end
end

-- A texture confirms presence only. Ownership comes from a cast, never the icon alone.
local hotNames,hotIds,activeHots={},{},{}
local function hot(icon,seconds,names,ids)
    local info={path="interface\\icons\\"..icon,seconds=seconds,shield=icon=="spell_holy_powerwordshield"}
    for _,name in ipairs(names) do hotNames[name]=info end
    for _,id in ipairs(ids) do hotIds[id]=info end
end
hot("spell_holy_renew",15,{"恢复","恢復","Renew","Erneuerung","Rénovation","Renovar","Обновление","소생"},
    {139,6074,6075,6076,6077,6078,10927,10928,10929,25315})
hot("spell_nature_rejuvenation",12,{"回春术","回春術","Rejuvenation","Verjüngung","Récupération","Rejuvenecimiento","Омоложение","회복"},
    {774,1058,1430,2090,2091,3627,8910,9839,9840,9841,25299})
hot("spell_nature_resistnature",21,{"愈合","癒合","Regrowth","Nachwachsen","Rétablissement","Recrecimiento","Восстановление","재생"},
    {8936,8938,8939,8940,8941,9750,9856,9857,9858})

-- Remaining time only. The live buff check below removes a spent shield.
hot("spell_holy_powerwordshield",30,
    {"真言术：盾","真言术: 盾","真言術：盾","真言術: 盾","Power Word: Shield","Machtwort: Schild",
     "Mot de pouvoir : Bouclier","Mot de pouvoir\194\160: Bouclier","Palabra de poder: escudo",
     "Palabra de poder: Escudo","Слово силы: Щит","Слово силы: щит","신의 권능: 보호막"},
    {17,592,600,3747,6065,6066,10898,10899,10900,10901})

local function clearTimers(b)
    if b.hotSlots then
        for _,icon in pairs(b.hotSlots) do icon.line:Hide() icon.label:Hide() end
        b.hotSlots=nil
    end
end
local function forget(b)
    clearTimers(b)
    activeHots[b]=nil
end
function R:ResetHots()
    for b in pairs(activeHots) do forget(b) self.dirty[b]=true end
end
local function enabled(shield)
    local key=shield and "ownShield" or "ownHots"
    return R.active and not R.preview and DFUI.tempDB.Raid[key] and N:LiveOption(55)
end
-- A numerically free slot may still make a narrow frame shrink the name
-- or repack its existing icons. Evaluate both plans before touching the cell.
function R:ShieldFits(b,shown,n,harmful)
    if n>=6 then return false end
    local db=DFUI.tempDB.Raid
    local marked=b.mark:IsShown() and true or false
    local a,p
    if b.layout and b.layout.dragon then
        a=self:DragonPlan(b.layout,b.role,marked,shown,n,harmful,db,b.digits,b.status)
        p=self:DragonPlan(b.layout,b.role,marked,shown,n+1,harmful,db,b.digits,b.status)
        if (harmful>0 or n>0) and a.size~=p.size then return false end
        if shown>0 and p.ay<p.top+p.ds then return false end
        if harmful>0 and p.right-p.count*p.size<=p.left+harmful*p.size then return false end
    else
        local w,h=math.floor(b:GetWidth()+.5),math.floor(b:GetHeight()+.5)
        local font=math.min(db.nameSize or DFUI.Typography.secondary,h-2)
        a=self:IndicatorPlan(w,h,font,self.watch,marked,shown,n,db)
        p=self:IndicatorPlan(w,h,font,self.watch,marked,shown,n+1,db)
        if p.overlap or p.conflict or n>0 and a.size~=p.size then return false end
        for i=1,n do
            local ax,ay=self:BuffPoint(a,i)
            local x,y=self:BuffPoint(p,i)
            if x~=ax or y~=ay then return false end
        end
    end
    return p.count==n+1 and p.size>=4 and p.x==a.x and p.width==a.width
        and p.display==a.display and p.center==a.center
end
local function current(b,e)
    return enabled(e.shield) and (not e.shield or e.target==b.guid and e.target==DFUI_Libs.libunitscan:Guid(b.unit))
end
local function record(b,info,own,duration,target)
    if not b or not info or not enabled(info.shield) or not R:Valid(b) then return end
    if info.shield and (type(target)~="string" or target=="" or b.guid~=target
        or DFUI_Libs.libunitscan:Guid(b.unit)~=target) then own=false end
    local entries=activeHots[b]
    if not own then
        if entries and entries[info.path] then entries[info.path]=nil R.dirty[b]=true end
        return
    end
    local now=GetTime()
    entries=entries or {}
    local previous=entries[info.path]
    if previous and previous.exact and not duration and now-previous.start<.4 then return end
    entries[info.path]={start=now,duration=duration or info.seconds,exact=duration~=nil,shield=info.shield,target=target}
    activeHots[b],R.dirty[b]=entries,true
end
function R:HotCast(caster,target,kind,id,duration)
    local info=hotIds[id]
    if not info or kind~="CAST" or not target or not self.membersByGuid then return end
    local b=self.membersByGuid[target]
    if not b then return end
    local player=DFUI_Libs.libunitscan:Guid("player")
    record(b,info,player and player~="" and player==caster,duration,target)
end
function R:WatchHotAction()
    return (class=="PRIEST" or class=="DRUID") and not self.hotEvents and enabled()
end
function R:IsHot(spell) return hotNames[spell]~=nil and not hotNames[spell].shield end
function R:LocalHot(spell,name)
    if self.hotEvents or not self:IsHot(spell) or not name or not self.membersByName then return end
    local b=self.membersByName[name]
    if b and not b.sameName and name~=UNKNOWN and name~=UNKNOWNOBJECT then record(b,hotNames[spell],true) end
end
local function timer(b,i,entry,now)
    local t=b.buffs[i]
    if not t:IsShown() or not t.raidPath then return end
    local slot=t.hotSlot
    if not slot then
        slot={line=b.front:CreateTexture(nil,"OVERLAY"),label=b.front:CreateFontString(nil,"OVERLAY")}
        t.hotSlot=slot
        slot.line:SetTexture(.3,1,.54,1)
        slot.line:SetHeight(2)
        slot.line:SetPoint("BOTTOMLEFT",t,"BOTTOMLEFT",0,0)
        slot.label:SetPoint("CENTER",t,"CENTER",0,0)
    end
    local width=t:GetWidth()
    local left=math.max(0,entry.start+entry.duration-now)
    if width>=11 or width>=7 and left<=9 then
        slot.line:Hide()
        local seconds=math.ceil(left)
        -- Use the raid icon style. Leave room for two digits on narrow icons.
        local size=math.min(DFUI.Typography.style.stack.size,seconds>9 and math.floor(width*.8) or width)
        if slot.size~=size then
            DFUI.Typography.Apply(slot.label,"stack",nil,nil,size)
            slot.size=size
        end
        if slot.seconds~=seconds then
            slot.seconds=seconds
            slot.label:SetText(seconds)
        end
        slot.label:Show()
    else
        slot.label:Hide()
        slot.line:SetWidth(math.max(1,width*left/entry.duration))
        slot.line:Show()
    end
    b.hotSlots=b.hotSlots or {}
    b.hotSlots[entry]=slot
end
local nextHot=0
function R:TickHots(now)
    if not next(activeHots) or now<nextHot then return end
    nextHot=now+.2
    for b,entries in pairs(activeHots) do
        if not self:Valid(b) or not UnitIsConnected(b.unit) or UnitIsDeadOrGhost(b.unit) then
            forget(b)
            self.dirty[b]=true
        else
            for path,e in pairs(entries) do
                if not current(b,e) or now>=e.start+e.duration or not e.index and not e.suppressed and now-e.start>.8 then
                    local slot=b.hotSlots and b.hotSlots[e]
                    if slot then slot.line:Hide() slot.label:Hide() b.hotSlots[e]=nil end
                    entries[path]=nil
                    self.dirty[b]=true
                elseif e.index then timer(b,e.index,e,now)
                elseif not e.suppressed then self.dirty[b]=true end
            end
            if not next(entries) then forget(b) end
        end
    end
end

function R:Clear(b,keepGeometry)
    -- 仅跨图且同一成员、同一样式时复用空指示器布局。含图标、状态、
    -- 倒计时或标记的布局照常丢弃，避免命中缓存后仍隐藏当前图标。
    local old=keepGeometry and b.indicatorPlan
    local keep=old and old.shown==0 and old.n==0 and (old.harmful or 0)==0
        and not old.marked and not old.digits and not old.status
    if b.skillPresent then DFUI.SkillAlerts:ClearTeam(b) end
    forget(b)
    b.hp.raidTinted,b.mp.raidTinted=nil,nil
    showRules(b)
    b.auraSlots,b.readyStatus=nil,nil
    if not keep then b.indicatorPlan=nil end
    b.lastLabel,b.digits=nil,nil
    b.status=nil
    if b.back then
        b.state:Hide() b.rez:Hide() b.ready:Hide() b.selected:Hide()
        if not keep then b.roleIcon:Hide() end
        for _,icon in ipairs(b.harm) do
            icon.raidPath,icon.raidStacks=nil,nil
            icon.edge.raidEdge,icon.edge.raidR=nil,nil
            hideHarm(icon)
        end
        b.targeted=nil
    end
    self.feedback[b]=nil
    b.flash:SetText("")
    b.incoming:SetText("")
    if b.hp.predict then b.hp:SetPrediction(0) end
    b.threat:Hide() b.mark:Hide()
    for _,indicator in ipairs(b.dispels) do indicator.raidKind=nil indicator:Hide() end
    for _,icon in ipairs(b.buffs) do icon.raidPath=nil icon:Hide() end
end
local function fallen(unit)
    return R.deathHP and DFUI_Libs.libunitscan.PendingDeath(R,unit) or UnitIsDeadOrGhost(unit)
end
-- 只复用已经成功写入的内容。换图失败时不能保留上次的成功标记。
local function auraIcon(t,path)
    if t.raidPath==path then return end
    t.raidPath=nil
    if DFUI.TrySetTexture(t,path) then t.raidPath=path end
end
local function harmfulIcon(t,icon,stacks,typ)
    auraIcon(t,icon)
    R:DebuffArt(t.edge,typ,true)
    if stacks and stacks>1 then
        local text=stacks>=100 and "*" or stacks
        if text~=t.raidStacks then
            t.raidStacks=nil
            t.stack:SetText(text)
            t.raidStacks=text
        end
        if not t.stack:IsShown() then t.stack:Show() end
    elseif t.stack:IsShown() then t.stack:Hide() end
end
local function showDispel(t,typ,dragon)
    if t.raidKind~=typ or t.raidDragon~=dragon then
        t.raidKind=nil
        if dragon then
            if R:DispelArt(t,typ) then t.raidKind=typ end
        else
            local ok=t:SetTexture(unpack(colors[typ]))
            if ok~=false and ok~=0 then t.raidKind=typ end
        end
        t.raidDragon=dragon
    end
    if not t:IsShown() then t:Show() end
end
-- 每次扫描独占临时表。重入或出错时不把未完成的结果交给下一格。
local spareMatches,spareTargets
local function recycle(t)
    for key in pairs(t) do t[key]=nil end
    return t
end
function R:Auras(b)
    local u=b.unit
    local n,shown,harmful=0,0,0
    local dragon=b.layout and b.layout.dragon
    local debuffs=dragon and DFUI.tempDB.Raid.debuffs
    local hits,names,seen
    local entries=activeHots[b]
    local alerts=DFUI.SkillAlerts
    local slots
    if entries then
        clearTimers(b)
        if not self:Valid(b) or not UnitIsConnected(u) or fallen(u) then
            forget(b)
            entries=nil
        end
    end
    if u and self:Valid(b) and UnitIsConnected(u) and not fallen(u) then
        if self.watch and (not UnitIsVisible or UnitIsVisible(u)) then
            hits=spareMatches or {}
            spareMatches=nil
            names=next(self.watch.names)
            if names and not b.auraCache then
                -- 名单和 UNIT_AURA 仍使所有名字失效，只复用有界的槽位存储。
                local slots=b.auraSlots or {}
                for _,entry in pairs(slots) do entry.icon=nil end
                b.auraSlots,b.auraCache=slots,slots
            end
        end
        local dispel=N:LiveOption(54) and b.dispels[1]
        if dispel or hits or debuffs then
            -- 类型用字符串键，追踪槽位用数字键。
            if dispel then seen=hits or spareMatches or {} spareMatches=nil end
            for i=1,16 do
                local icon,stacks,typ=UnitDebuff(u,i)
                if not icon then break end
                if debuffs and harmful<3 then
                    harmful=harmful+1
                    harmfulIcon(b.harm[harmful],icon,stacks,typ)
                end
                if hits then markMatches(hits,self.watch.types[typ]) end
                if names then readAura(b,hits,-i,icon) end
                if dispel and rules[typ] and rules[typ][class] and not seen[typ] then
                    seen[typ]=true
                    shown=shown+1
                    showDispel(b.dispels[shown],typ,dragon)
                end
                if not hits and (not dispel or not b.dispels[shown+1]) and (not debuffs or harmful==3) then break end
            end
        end
        local enabled=N:LiveOption(55)
        local whitelist=enabled and next(buffs)
        if enabled and alerts and alerts.teamRules then slots={} end
        if entries then
            for path,entry in pairs(entries) do
                if current(b,entry) then entry.index,entry.suppressed=nil,nil else entries[path]=nil end
            end
        end
        if whitelist or names or entries or slots then
            -- A tracked HoT takes one of the existing six slots. Keep other buffs in UnitBuff order.
            local shield,pathShield,shieldRule
            local waitingRules=slots and {}
            local waiting=entries and {}
            local count=0
            for i=1,32 do
                local path=UnitBuff(u,i)
                if not path then break end
                if names then readAura(b,hits,i,path) end
                local rule=slots and alerts:TeamRule(u,i,path)
                local key=(whitelist or entries) and string.lower(path)
                local entry=entries and entries[key]
                if entry and entry.shield and not (whitelist and buffs[key]) then
                    -- Preserve every existing HoT and whitelisted buff slot.
                    shield,pathShield,shieldRule=entry,path,rule
                elseif entry and not entry.index then
                    n=n+1
                    entry.index=n
                    if slots then slots[n]=rule end
                    auraIcon(b.buffs[n],path)
                elseif count<6 and ((rule and not rule.hidden) or (not rule and whitelist and buffs[key])) then
                    count=count+1
                    if waiting then
                        waiting[count]=path
                        if slots then waitingRules[count]=rule end
                    else
                        n=n+1
                        if slots then slots[n]=rule end
                        auraIcon(b.buffs[n],path)
                        if n==6 and not names then break end
                    end
                end
            end
            if waiting then
                for i=1,math.min(count,6-n) do
                    n=n+1
                    if slots then slots[n]=waitingRules[i] end
                    auraIcon(b.buffs[n],waiting[i])
                end
                if shield and self:ShieldFits(b,shown,n,harmful) then
                    n=n+1
                    shield.index=n
                    if slots then slots[n]=shieldRule end
                    auraIcon(b.buffs[n],pathShield)
                elseif shield then
                    -- The live aura may regain room without a new cast.
                    shield.suppressed=true
                end
            end
        end
    end
    if hits or b.auraCache or b.dots then showRules(b,hits) end
    if hits or seen then spareMatches=recycle(hits or seen) end
    self:ArrangeIndicators(b,shown,n,harmful)
    if slots or b.skillPresent then alerts:DrawTeam(b,b.buffs,slots,b.guid or b.member) end
    if entries then
        local now=GetTime()
        for path,e in pairs(entries) do
            if (e.index or e.suppressed) and now<e.start+e.duration then
                e.seen=true
                if e.index then timer(b,e.index,e,now) end
            elseif e.seen or now-e.start>.8 then entries[path]=nil end
        end
        if not next(entries) then forget(b) end
    end
    for i=shown+1,table.getn(b.dispels) do
        if b.dispels[i]:IsShown() then b.dispels[i]:Hide() end
    end
end
local avoided=GetLocale()=="zhCN"
    and {MISS="未命中",DODGE="躲闪",PARRY="招架",BLOCK="格挡",RESIST="抵抗",IMMUNE="免疫",ABSORB="吸收",EVADE="闪避"}
    or {MISS="Miss",DODGE="Dodge",PARRY="Parry",BLOCK="Block",RESIST="Resist",IMMUNE="Immune",ABSORB="Absorb",EVADE="Evade"}
function R:Combat(b,kind,amount,flag)
    if not N:LiveOption(53) or not self:Valid(b) then return end
    if amount and amount>0 then
        local heal=kind=="HEAL"
        b.flash:SetText((heal and "+" or "-")..amount)
        b.flash:SetTextColor(unpack(heal and DFUI.Typography.green or DFUI.Typography.red))
    else
        local label=avoided[kind] or avoided[flag]
        if not label then return end
        b.flash:SetText(label)
        b.flash:SetTextColor(1, 1, 1)
    end
    b.flash:SetAlpha(1)
    self.feedback[b]=GetTime()+.8
end
local function coordinate(n)
    return type(n)=="number" and n-n==0
end
local function position(u)
    local ok,x,y,z=pcall(UnitPosition,u)
    if ok and coordinate(x) and coordinate(y) and coordinate(z) then return x,y,z end
    return false
end
function R:RangeAlpha(u,x,y,z)
    if UnitIsUnit(u,"player") then return 1,"near" end
    if UnitIsVisible and not UnitIsVisible(u) then return .88,"unknown" end
    if x==nil and SUPERWOW_VERSION and type(UnitPosition)=="function" then x,y,z=position("player") end
    if x then
        local a,b,c=position(u)
        if a then
            if (x-a)^2+(y-b)^2+(z-c)^2>1600 then return DFUI.tempDB.Raid.rangeAlpha/100,"far" end
            return 1,"near"
        end
    end
    -- Failed interaction tests alone cannot establish a 40-yard distance.
    if CheckInteractDistance(u,4) then return 1,"near" end
    return .88,"unknown"
end
local function observe(u,targets)
    if not UnitExists(u) or not UnitCanAttack("player",u) or UnitIsDeadOrGhost(u) then return end
    local victim=u.."target"
    local name=UnitName(victim)
    local unit=name and targets[name]
    if unit and unit~=true and UnitIsPlayer(victim) and UnitIsUnit(unit,victim) then targets[name]=true end
end
function R:RangeThreat(threatOnly)
    self.threatPending=nil
    local targets
    if N:LiveOption(56) then
        targets=spareTargets or {}
        spareTargets=nil
        for u,b in pairs(self.units) do
            if b.member and UnitIsPlayer(u) then targets[b.member]=u end
        end
        observe("target",targets)
        observe("mouseover",targets)
        observe("targettarget",targets)
        observe("mouseovertarget",targets)
        observe("playertarget",targets)
        observe("pettarget",targets)
        for i=1,4 do
            observe("party"..i.."target",targets)
            observe("partypet"..i.."target",targets)
        end
        for u in pairs(self.units) do
            if string.sub(u,1,4)=="raid" then
                observe(u.."target",targets)
                observe("raidpet"..string.sub(u,5).."target",targets)
            end
        end
    end
    -- One origin per pass, never cache it across frames. False also records
    -- a failed read, so a missing origin cannot throw once per raid member.
    local x,y,z=false
    if not threatOnly and SUPERWOW_VERSION and type(UnitPosition)=="function" then x,y,z=position("player") end
    for unit,b in pairs(self.units) do
        if self:Valid(b) and UnitIsConnected(unit) and not fallen(unit) then
            if not threatOnly then
                local alpha,state=self:RangeAlpha(unit,x,y,z)
                b.rangeState=state
                -- 兼容客户端 8 位透明度，外部改写后也能恢复。
                local actual=b:GetAlpha()
                if actual~=alpha and math.abs(actual-alpha)>1/255 then b:SetAlpha(alpha) end
            end
            if targets and targets[b.member]==true and UnitIsPlayer(unit) then
                if not b.threat:IsShown() then b.threat:Show() end
            elseif b.threat:IsShown() then b.threat:Hide() end
        else
            if not threatOnly then
                b.rangeState=nil
                if b:GetAlpha()~=1 then b:SetAlpha(1) end
            end
            if b.threat:IsShown() then b.threat:Hide() end
        end
    end
    if targets then spareTargets=recycle(targets) end
end
function R:StylePrediction(color,alpha)
    for _,b in ipairs(self.cells) do
        if b.hp.predict then
            b.hp:SetPredictionColor(color[1],color[2],color[3],alpha)
            b.hp:SetPredictionOverheal(DFUI.tempDB.HealPredict.predictOverheal)
        end
    end
end
local function predictCell(self,u,b,lib,ensure,mode)
    local amount,res=0,false
    if N:LiveOption(57) and self:Valid(b) and UnitIsConnected(u) then
        if fallen(u) then res=lib:UnitHasIncomingResurrection(u)
        else amount=lib:UnitGetIncomingHeals(u) end
    end
    local barAmount=mode=="仅数字" and 0 or amount
    if barAmount>0 then ensure(b.hp) end
    if b.hp.predict then b.hp:SetPrediction(barAmount) end
    if b.layout and b.layout.dragon then
        local digits=amount>0 and mode~="仅条" or nil
        local p=b.indicatorPlan
        if p and digits~=b.digits then
            b.digits=digits
            self:ArrangeIndicators(b,p.shown,p.n,p.harmful)
        end
        if res then
            if not b.rez:IsShown() then b.rez:Show() end
            if b.state:IsShown() then b.state:Hide() end
        else
            if b.rez:IsShown() then b.rez:Hide() end
            if b.status and not b.state:IsShown() then b.state:Show() end
        end
    end
    local text=res and DFUI.L("复活中") or mode~="仅条" and amount>0 and "+"..math.floor(amount) or ""
    if (b.incoming:GetText() or "")~=text then b.incoming:SetText(text) end
end
local function retirePrediction(b)
    -- The failing operation may itself be a wrapper around SetPrediction.
    -- Retire its cached amount as well as the visible regions.
    b.hp.predictAmount=0
    if b.hp.predict then b.hp:UpdatePrediction() end
    if b.rez then b.rez:Hide() end
    if b.status and b.layout and b.layout.dragon then b.state:Show() end
    b.incoming:SetText("")
end
function R:Predict(lib,ensure,targets)
    if not self.active or self.preview then return end
    local mode=DFUI.tempDB.Raid.healDisplay
    for u,b in pairs(self.units) do
        -- Include every visible alias. The name only filters the draw,
        -- Valid still checks the live token before applying any value.
        if not targets or targets[b.member] then
            local ok,err=pcall(predictCell,self,u,b,lib,ensure,mode)
            if not ok then
                pcall(retirePrediction,b)
                DFUI:ReportError("HealPredict/Raid",err)
            end
        end
    end
end
