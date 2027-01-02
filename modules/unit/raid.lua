local N,R=DFUI.Tweaks,DFUI.Raid
BINDING_HEADER_DFUI_UNITS=DFUI.L("DFUI 焦点、投骰与指向施法")
BINDING_NAME_DFUI_FOCUS_SET=DFUI.L("设置当前目标为焦点")
BINDING_NAME_DFUI_FOCUS_TARGET=DFUI.L("选中焦点")
BINDING_NAME_DFUI_FOCUS_CLEAR=DFUI.L("取消焦点")
BINDING_NAME_DFUI_ROLLS=DFUI.L("查看最近投骰")
local hoverName=DFUI.L("鼠标指向施法（%s 栏）")
BINDING_NAME_DFUI_HOVER_CTRL=string.format(hoverName,"Ctrl")
BINDING_NAME_DFUI_HOVER_SHIFT=string.format(hoverName,"Shift")
BINDING_NAME_DFUI_HOVER_ALT=string.format(hoverName,"Alt")
local U=DFUI_Libs.libunitscan
local function group(list,i,u,name,role,index,member)
    if not name or not i or i<1 or i>8 then return end
    -- Dense scratch lists avoid Lua 5.0's auxiliary table.insert length cache.
    local members=list[i]
    if not members then members={} list[i]=members end
    local n=table.getn(members)
    if n>=5 then return end
    members[n+1]=member or {unit=u,name=name,role=role,index=index}
    return true
end

-- Keep the two sort preferences separate. A local raid index is a unit
-- binding, not a stable ordering key across clients.
local roleOrder={MAINTANK=1,MAINASSIST=2,TANK=3,HEALER=4,DAMAGER=5,NONE=6}
local function usesRoles(db)
    if db.combineGroups then return db.sortBy=="职责" end
    return db.groupSortBy=="职责"
end
local function byName(a,b)
    local x,y=a.member,b.member
    -- Lua 5.0 string comparison can use the host locale. Compare full UTF-8
    -- names bytewise before any frame label is shortened or replaced.
    if x.name~=y.name then
        local nx,ny=string.len(x.name),string.len(y.name)
        for i=1,math.min(nx,ny) do
            local left,right=string.byte(x.name,i),string.byte(y.name,i)
            if left~=right then return left<right end
        end
        return nx<ny
    end
    if a.group~=b.group then return a.group<b.group end
    return a.slot<b.slot
end
local function byRole(a,b)
    local x,y=roleOrder[a.member.role] or 6,roleOrder[b.member.role] or 6
    if x~=y then return x<y end
    return byName(a,b)
end
local function rosterRole(unit,assignment,combatRole)
    if roleOrder[assignment] and assignment~="NONE" then return assignment end
    local role=U.GroupRole(unit)
    if roleOrder[role] and role~="NONE" then return role end
    return roleOrder[combatRole] and combatRole or "NONE"
end
function R:Dimensions(db,compact)
    return db.width,compact and 12 or db.height,compact and 40 or db.rows
end

-- Live frames, mover and settings preview all use the same top-left coordinates.
function R:Plan(db,groups,compact,head,party,prior)
    local w,h,rows=self:Dimensions(db,compact)
    local combined=db.combineGroups and not party
    local groupOrder
    if not party and not combined and db.groupSortBy~="团队名单" then
        groupOrder=db.groupSortBy=="职责" and byRole or byName
    end
    if combined then head=false end
    local flow=0
    for i,name in ipairs(N.raidFlows) do if db.flow==name then flow=i-1 break end end
    local across,flipX,flipY=flow>=4,math.mod(flow,2)==1,math.mod(flow,4)>=2
    -- The compact *raid* style keeps its 12-unit cells and resource policy.
    -- Only the installed geometry may wrap its otherwise fixed 40-cell line.
    if compact and db.rows==5 and DFUI.Presets then
        local layout=DFUI.Presets:State().raidLayout
        if across and layout=="compact" then rows=5
        elseif not across and (layout=="classic" or layout=="expedition") then rows=20 end
    end
    local gap=db.gap or 1
    local side=head and compact and 18 or 0
    local extra=head and not compact and 14 or 0
    local power=not compact and not db.hidePower
    local size=power and (db.powerSize or 4) or 0
    local edge=db.powerSide
    local vertical=edge=="左侧" or edge=="右侧"
    local p={w=w,h=h,rows=rows,across=across,power=power,
        hx=edge=="左侧" and 1+size or 1,hy=edge=="顶部" and 1+size or 1,
        hw=w-2-(vertical and size or 0),hp=h-2-(vertical and 0 or size),
        mx=edge=="右侧" and w-1-size or 1,my=(not vertical and edge~="顶部") and h-1-size or 1,
        mw=vertical and size or w-2,mh=vertical and h-2 or size,mpVertical=vertical,
        font=math.min(db.nameSize or DFUI.Typography.secondary,h-2),width=0,height=0,cells={},titles={}}
    p.dragon=db.dragon and not compact and p.hp>=19 and self.mediaOK~=false
    -- Keep a 9-unit band for healing numbers if even the smallest icon row
    -- would collide with the top signals. No saved dimensions are changed.
    if db.prediction and db.healDisplay~="仅条" and h-p.hy<27 then p.dragon=false end
    if db.tracking and h>=32 then
        -- Keep the top strip for raid marks and stay inside the health region.
        local bottom=math.min(h-5,p.hy+p.hp)
        local left,right=math.max(2,p.hx),math.min(w-2,p.hx+p.hw)
        local size=math.min(db.trackSize,math.floor((bottom-11)/3))
        p.aura={left=left,right=right,top=11,bottom=bottom,size=size,
            inset=math.max(left,w-right)+size+1}
    end
    if p.dragon and p.aura and self:CompileRules(db,p.aura) then p.dragon=false end
    -- Only independent groups with the same footprint can share final coordinates.
    if combined or prior and (prior.rows~=rows or prior.dragon~=p.dragon) then prior=nil end
    local colPad,rowPad=p.dragon and 0 or 3,p.dragon and 0 or 2
    local index,count=0,0
    for g=1,9 do
        local members=groups[g]
        if combined and members then
            for j,m in ipairs(members) do
                count=count+1
                p.cells[count]={member=m,slot=j,group=g}
            end
        elseif members and members[1] then
            local line=math.floor(index*5/rows)
            local block=math.mod(index,rows/5)
            -- An explicitly edited party layout reserves its own pet lane.
            if g==9 and db.petLane then line,block=1,0 end
            local x,y=line*(w+side+gap+colPad),block*((h+gap)*5+extra+rowPad)
            if across then
                x=block*((w+gap)*5+side+rowPad)
                y=line*(h+extra+gap+colPad)
            end
            if head then
                local label=g==9 and DFUI.L(compact and "宠" or "宠物") or (compact and tostring(g) or string.format(DFUI.L("小队 %d"),g))
                if p.dragon and g<=8 then
                    if party then label=PARTY or DFUI.L("小队")
                    elseif GROUP_NUMBER then label=string.format(GROUP_NUMBER,g) end
                end
                p.titles[g]={x=x,y=y,text=label,w=compact and 16 or w,h=compact and 12 or 14}
            end
            -- Sort only the layout records. Keep the source roster intact for
            -- the original order option, and never reorder pets or parties.
            local unchanged=prior
            if unchanged then
                for _,m in ipairs(members) do
                    if prior.raidRows[m.index].member~=m then unchanged=nil break end
                end
            end
            local cells
            if not unchanged then
                cells={}
                for j,m in ipairs(members) do cells[j]={member=m,slot=j,group=g} end
                if groupOrder and g<=8 and cells[2] then table.sort(cells,groupOrder) end
            end
            for j=1,table.getn(members) do
                local cx=x+side+(across and (j-1)*(w+gap) or 0)
                local cy=y+extra+(across and 0 or (j-1)*(h+gap))
                local c
                count=count+1
                if unchanged then c=prior.cells[count]
                else
                    c=cells[j]
                    c.slot,c.x,c.y=j,cx,cy
                end
                p.cells[count]=c
                p.width,p.height=math.max(p.width,cx+w),math.max(p.height,cy+h)
            end
            index=index+1
        end
    end
    if combined then
        -- The loop above already visits subgroups and roster slots in order.
        if db.sortBy=="姓名" then table.sort(p.cells,byName)
        elseif db.sortBy~="小队" then table.sort(p.cells,byRole) end
        for i,c in ipairs(p.cells) do
            local line,slot=math.floor((i-1)/rows),math.mod(i-1,rows)
            c.x=(across and slot or line)*(w+gap)
            c.y=(across and line or slot)*(h+gap)
            p.width,p.height=math.max(p.width,c.x+w),math.max(p.height,c.y+h)
        end
    end
    -- Center on the cross axis of the 40-player footprint. Never rewrite the mover anchor.
    local dx,dy=0,0
    if db.smartCenter and p.cells[1] then
        local used=math.ceil((combined and table.getn(p.cells) or index*5)/rows)
        if db.petLane and groups[9] and groups[9][1] then used=math.max(2,used) end
        local unused=math.max(0,math.ceil(40/rows)-used)
        local pad=combined and 0 or colPad
        if across then dy=unused*(h+extra+gap+pad)/2
        else dx=unused*(w+side+gap+pad)/2 end
    end
    for i,c in ipairs(p.cells) do
        if not prior or prior.cells[i]~=c then
            c.x=dx+(flipX and p.width-c.x-w or c.x)
            c.y=dy+(flipY and p.height-c.y-h or c.y)
        end
    end
    for _,t in pairs(p.titles) do
        t.x=dx+(flipX and p.width-t.x-t.w or t.x)
        t.y=dy+(flipY and p.height-t.y-t.h or t.y)
    end
    p.width,p.height=p.width+dx*2,p.height+dy*2
    p.dx,p.dy=dx,dy
    return p
end

local sampleRoles={"TANK","DAMAGER","HEALER","DAMAGER","DAMAGER"}
function R:SampleGroups(n,pets,names)
    local groups={}
    for i=1,n do
        group(groups,math.ceil(i/5),nil,names and names[i] or "成员"..i,sampleRoles[math.mod(i-1,5)+1],i)
    end
    if pets and n==5 then groups[9]={{name="宠物1"},{name="宠物2"}} end
    return groups
end

-- 只复用固定的单位代号。名单和 raidN 可能分帧到达，仍要逐项核对。
local raidTokens={}
for i=1,40 do raidTokens[i]="raid"..i end
local function raidMember(i)
    local name,_,sub,_,_,_,_,_,_,assignment,_,combatRole=GetRaidRosterInfo(i)
    local unit=raidTokens[i] or "raid"..i
    if name and name~="" and name==UnitName(unit) and type(sub)=="number" and sub>=1 and sub<=8 and sub==math.floor(sub) then
        return name,sub,assignment,combatRole,unit
    end
end

-- 成员记录只保存名单数据。按原 raidN 顺序复用已核实的前缀，
-- 即便变动在最后一个位置，也无需第二次调用 GetRaidRosterInfo。
local function raidPrefix(rows,n)
    local groups={}
    for i=1,n do
        local c=rows[i]
        local g=c.group
        groups[g]=groups[g] or {}
        local members=groups[g]
        members[table.getn(members)+1]=c.member
    end
    return groups
end
local function raidGroups(raidCount,rows)
    local db=DFUI.tempDB.Raid
    local roles=db.dragon or usesRoles(db)
    local groups,missing
    local sameGroups=rows~=nil
    if not rows then groups={} end
    for i=1,raidCount do
        local name,sub,assignment,combatRole,unit=raidMember(i)
        local role=name and roles and rosterRole(unit,assignment,combatRole) or nil
        local m
        if rows then
            local old=rows[i]
            m=old.member
            if sub~=old.group then sameGroups=false end
            -- Keep checking the suffix after the first changed slot.
            if not name or name~=m.name or unit~=m.unit or role~=m.role then m=nil end
            if not groups and (not m or not sameGroups) then groups=raidPrefix(rows,i-1) end
        end
        if groups and not group(groups,sub,unit,name,role,i,m) then
            missing=missing or {}
            -- 换组可能暂报同一小队六人。第六个名字已经有效，必须等组号
            -- 真正变化再重排，也可能是前五人中的一人先离开这个小队。
            missing[i]=sub or true
            if sub then
                for _,m in ipairs(groups[sub]) do missing[m.index]=sub end
            end
        end
    end
    -- 只有全部相同时才返回空值，调用方还须核对每个实时身份。
    return groups,missing,sameGroups and not missing
end

function R:Roster(raidCount)
    if self.preview then
        return self:SampleGroups(self.previewCount or 40)
    end
    raidCount=raidCount or GetNumRaidMembers()
    if raidCount>0 then
        local groups,missing=raidGroups(raidCount)
        return groups,missing
    end
    local groups={}
    if N:LiveOption(51) and GetNumPartyMembers()>0 then
        for i=0,GetNumPartyMembers() do
            local unit=i==0 and "player" or "party"..i
            group(groups,1,unit,UnitName(unit),DFUI.tempDB.Raid.dragon and rosterRole(unit) or nil)
        end
        if DFUI.tempDB.Raid.pets then
            local pets={}
            for i=0,GetNumPartyMembers() do
                local unit=i==0 and "pet" or "partypet"..i
                if UnitExists(unit) then group(pets,1,unit,UnitName(unit)) end
            end
            groups[9]=pets[1]
        end
    end
    return groups
end

function R:Valid(b)
    if not b or self.preview or not self.active or not b.unit or self.units[b.unit]~=b then return false end
    local exists,guid=UnitExists(b.unit)
    if not exists or UnitName(b.unit)~=b.member then return false end
    -- 绑定时已验证过 b.guid。实时返回值完全相同时无需重读，缺失时仍走备用接口。
    return not b.guid or guid==b.guid or b.guid==U:Guid(b.unit)
end

local function clearHover(b)
    if R.hover~=b then return end
    local over=b.over
    R.hover,b.over=nil,nil
    if R.dispelLink then R.dispelLink() end
    if over and type(SetMouseoverUnit)=="function" then
        local ok,err=pcall(SetMouseoverUnit)
        if not ok then DFUI:ReportError("Raid mouseover",err) end
    end
    GameTooltip:Hide()
end
local function inputUnit(b)
    if not R.editorMuted and R:Valid(b) then return b.unit end
end
-- Only SuperWoW understands a unit as CastSpellByName's second argument.
-- On stock 1.12 this argument means "cast on self".
local function message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI|r "..text)
end
local function modifier()
    local c,s,a=IsControlKeyDown(),IsShiftKeyDown(),IsAltKeyDown()
    if c and not s and not a then return "ctrl" end
    if s and not c and not a then return "shift" end
    if a and not c and not s then return "alt" end
end
local function available()
    return SUPERWOW_VERSION and type(SetMouseoverUnit)=="function" and type(CastSpellByName)=="function"
end
local function clicks()
    if DFUI_CharacterDB==nil then return end
    if type(DFUI_CharacterDB)~="table" then return false end
    return DFUI_CharacterDB.raidClicks
end
local function validSlot(s)
    return type(s)=="table" and type(s.name)=="string" and s.name~=""
        and type(s.index)=="number" and s.index>0 and s.index==math.floor(s.index)
        and (s.rank==nil or type(s.rank)=="string")
end
-- Optional input observers run before the last recipient check. Even a
-- query made by another addon's unit wrapper can change the mouseover.
local function prepare(observer,binding)
    local observe=observer and observer.prepareUnitCast
    if not observe then return end
    local ok,err=pcall(observe,binding)
    if not ok then DFUI:ReportError("Raid input",err) end
end
local function submit(binding)
    local previous=R.boundCast
    R.boundCast=binding
    local sent,err
    if binding.cursor then sent,err=pcall(SpellTargetUnit,binding.unit)
    else sent,err=pcall(CastSpellByName,binding.spell,binding.unit) end
    R.boundCast=previous
    if not sent then DFUI:ReportError("Raid cast",err) end
    return sent
end
-- Reuse the same observer and final recipient boundary for the independent
-- dispel binding. No modifier, click-to-target or Clique binding is changed.
function R:SubmitDispel(binding,valid)
    if not available() then return false end
    prepare(DFUI_Libs.libdebuff,binding)
    prepare(DFUI_Libs.libpredict,binding)
    if not available() or not valid() then return false end
    return submit(binding)
end
local function cast(unit,key,cell)
    if not key then return end
    local slots=clicks()
    if slots==nil then return end
    -- A damaged binding consumes the modified click. Never fall back to TargetUnit.
    if type(slots)~="table" then return true end
    local slot=slots[key]
    if slot==nil then return end
    if not validSlot(slot) then return true end
    if not available() or not UnitExists(unit) then return true end
    local member,guid,hover,index=UnitName(unit),U:Guid(unit),R.hover,slot.index
    if not member or member=="" then return true end
    local ok,name,rank=pcall(GetSpellName,index,BOOKTYPE_SPELL)
    if not ok or not name or name~=slot.name or rank~=slot.rank then
        message("法术书已变化，请用 /dfcast bind 重新绑定。")
        return true
    end
    local spell=name..(rank and rank~="" and "("..rank..")" or "")
    local binding={spell=spell,unit=unit,name=name,rank=rank}
    prepare(DFUI_Libs.libdebuff,binding)
    prepare(DFUI_Libs.libpredict,binding)
    -- Never pass a unit to the stock function (its second argument is self-cast).
    if not available() or SpellIsTargeting() or CursorHasItem() then return true end
    if clicks()~=slots or slots[key]~=slot or slot.index~=index or slot.name~=name or slot.rank~=rank then return true end
    if not UnitExists(unit) or UnitName(unit)~=member or U:Guid(unit)~=guid then return true end
    if cell then
        if inputUnit(cell)~=unit then return true end
    elseif hover~=R.hover or hover and (not inputUnit(hover) or not UnitIsUnit(unit,hover.unit)) then
        return true
    end
    submit(binding)
    return true
end
function R:BindClick(entry)
    if not self.bindUntil or GetTime()>self.bindUntil or not available() then return end
    local key=modifier()
    if not key or UnitAffectingCombat("player") then return end
    local slot={name=entry.rawName,rank=entry.spellRank,index=entry.spellIndex}
    if not validSlot(slot) or (DFUI_CharacterDB~=nil and type(DFUI_CharacterDB)~="table") then return end
    self.bindUntil=nil
    _G.DFUI_CharacterDB=DFUI_CharacterDB or {}
    local db=DFUI_CharacterDB
    if type(db.raidClicks)~="table" then db.raidClicks={} end
    db.raidClicks[key]=slot
    message(key.." + 团队格左键  "..entry.rawName.." "..(entry.spellRank or "").."   解除 /dfcast clear "..key)
end
if SlashCmdList then
    _G.SLASH_DFUICAST1="/dfcast"
    SlashCmdList.DFUICAST=function(msg)
        local _,_,op,key=string.find(string.lower(msg or ""),"^%s*(%a*)%s*(%a*)%s*$")
        local slots=clicks()
        if type(slots)~="table" then slots=nil end
        if op~="ctrl" and op~="alt" and op~="shift" then R.bindUntil=nil end
        if op=="clear" and (key=="ctrl" or key=="alt" or key=="shift") then
            if slots and not UnitAffectingCombat("player") then slots[key]=nil message("已解除 "..key) end
            return
        end
        if not available() then return message("指定单位施法需要已启用的 SuperWoW。") end
        if op=="bind" and not UnitAffectingCombat("player") then
            R.bindUntil=GetTime()+30
            return message("30 秒内在法术书用 Ctrl、Shift 或 Alt + 右键选法术。团队格用同一修饰键 + 左键施放。")
        end
        if op=="ctrl" or op=="alt" or op=="shift" then
            if not SpellIsTargeting() and not CursorHasItem() and UnitExists("mouseover")
                and DFUI:GetTempDB("SuperWoW","mouseoverCast") then
                if R.hover and (not inputUnit(R.hover) or not UnitIsUnit("mouseover",R.hover.unit)) then return end
                cast("mouseover",op)
            end
            return
        end
        message("/dfcast bind 绑定  ·  /dfcast clear ctrl 解除  ·  /dfcast ctrl 对鼠标指向施放")
        for k,v in pairs(slots or {}) do
            if type(k)=="string" and validSlot(v) then message(k.."  "..v.name.." "..(v.rank or "")) end
        end
    end
end
local function enter()
    if not inputUnit(this) then return end
    R.hover=this
    if R.dispelLink then R.dispelLink() end
    if SUPERWOW_VERSION and type(SetMouseoverUnit)=="function" and DFUI:GetTempDB("SuperWoW","mouseoverCast") then
        local ok,err=pcall(SetMouseoverUnit,this.unit)
        if ok then this.over=true else DFUI:ReportError("Raid mouseover",err) end
    end
    GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
    GameTooltip:SetUnit(this.unit)
    if this.rangeState=="far" then GameTooltip:AddLine(DFUI.L("距离超过 40 码"),1,.6,.25)
    elseif this.rangeState=="unknown" then GameTooltip:AddLine(DFUI.L("距离未知"),.72,.76,.8) end
    GameTooltip:Show()
end
local function hasClique()
    return DFUI.tempDB.Raid.clique and type(Clique)=="table" and type(Clique.OnClick)=="function"
end
local function cliqueClick(cell,key,u)
    local member,guid=cell.member,cell.guid
    local ok,handled=pcall(Clique.OnClick,Clique,key,u)
    if not ok then DFUI:ReportError("Raid Clique",handled) return true end
    -- External code may already have acted, or even caused a roster relayout.
    return handled or this~=cell or arg1~=key or cell.member~=member or cell.guid~=guid or inputUnit(cell)~=u
end
local function click()
    local cell,key=this,arg1
    local u=inputUnit(cell)
    if not u then return end
    local member,guid=cell.member,cell.guid
    local binding,item
    if SpellIsTargeting() then
        if key=="RightButton" then SpellStopTargeting() return end
        -- The cursor path also runs prediction before the native spell.
        -- A roster update can reuse the same cell AND the same unit token.
        binding={unit=u,cursor=true}
        prepare(DFUI_Libs.libpredict,binding)
        if not SpellIsTargeting() or CursorHasItem() then return end
    else item=CursorHasItem() end
    if inputUnit(cell)~=u or cell.member~=member or cell.guid~=guid or this~=cell or arg1~=key then return end
    if binding then submit(binding)
    elseif item then DropItemOnUnit(u)
    elseif hasClique() and cliqueClick(this,arg1,u) then
        return
    elseif arg1=="LeftButton" then
        if clicks()~=nil and cast(u,modifier(),this) then return end
        TargetUnit(u)
    elseif arg1=="RightButton" then
        HideDropDownMenu(1)
        R.menu.unit,R.menu.member,R.menu.cell=u,this.member,this
        ToggleDropDownMenu(1,nil,R.menu,"cursor",0,0)
    end
end
local function make(parent,index)
    local b=CreateFrame("Button","DFUIRaidCell"..index,parent)
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8x8",edgeFile="Interface\\Buttons\\WHITE8x8",edgeSize=1})
    b:SetBackdropColor(.035,.04,.06,.92)
    b:SetBackdropBorderColor(.07,.08,.11,1)
    local opts={barAnim=false,pulse=false,cutout=false,fixedTint=true}
    b.hp=DFUI.env.CreateStatusBar(b,62,24,opts)
    b.mp=DFUI.env.CreateStatusBar(b,62,4,opts)
    local front=CreateFrame("Frame",nil,b)
    front:SetAllPoints(b)
    front:SetFrameLevel(b:GetFrameLevel()+4)
    b.front=front
    b.combat=CreateFrame("Frame",nil,b)
    b.combat:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
    b.combat:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-1,1)
    b.combat:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    b.combat:SetBackdropBorderColor(1,.22,.12,1)
    b.low=front:CreateTexture(nil,"OVERLAY")
    b.low:SetTexture(.22,.62,1,1)
    b.low:SetWidth(10) b.low:SetHeight(3)
    b.low:SetPoint("BOTTOMLEFT",front,"BOTTOMLEFT",2,2)
    b.label=DFUI.Typography.New(front, nil,"OVERLAY", "GameFontNormalSmall")
    b.label:SetTextColor(1, 1, 1)
    R:Indicators(front)
    for _,key in ipairs({"mark","dispel","dispels","threat","flash","incoming","buffs"}) do b[key]=front[key] end
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",function() clearHover(this) end)
    b:SetScript("OnClick",click)
    b.cancelPress=DFUI.GuardUnitPress(b,inputUnit)
    b:Hide()
    return b
end

local function updateTarget(b)
    local targeted=UnitIsUnit(b.unit,"target") and true or false
    if targeted==b.targeted then return end
    b.targeted=targeted
    if b.layout and b.layout.dragon then
        if targeted then b.selected:Show() else b.selected:Hide() end
    elseif targeted then b:SetBackdropBorderColor(1,.86,.22,1)
    else b:SetBackdropBorderColor(.08,.09,.12,1) end
end

local function updateMark(b)
    local mark=GetRaidTargetIndex and GetRaidTargetIndex(b.unit)
    local marked=mark and mark>=1 and mark<=8 or false
    local changed=marked~=(b.mark:IsShown() and true or false)
    if marked and b.markIndex~=mark then DFUI.SetRaidMark(b.mark,mark) b.markIndex=mark end
    if changed then
        if marked then b.mark:Show() else b.mark:Hide() end
        local p=b.indicatorPlan
        if p then R:ArrangeIndicators(b,p.shown,p.n,p.harmful) end
        R.dirty[b]=true
    end
end

-- Raid bars have no pulse. Only skip the redundant tint, never the unit read,
-- value, status transition or indicator refresh.
local function raidColor(bar,r,g,b)
    local color=bar.baseColor
    if bar.raidTinted and color and color[1]==r and color[2]==g and color[3]==b and color[4]==1 then return end
    bar:SetFillColor(r,g,b,1)
    bar.raidTinted=true
end

-- 只重试绘制。点击仍必须通过 Valid，不能用姓名替代已经绑定的 GUID。
local function validForUpdate(self,b)
    if self:Valid(b) then return true end
    if b.unit and self.units[b.unit]==b and self.active and not self.preview then
        self.recheck=self.recheck or {}
        self.recheck[b]=self.recheck[b] or 0
    end
end

local function visible(icon,on)
    if on then
        if not icon:IsShown() then icon:Show() end
    elseif icon:IsShown() then icon:Hide() end
end

local function paintCell(self,b)
    if not validForUpdate(self,b) then return end
    local u=b.unit
    local connected,dead=UnitIsConnected(u),(R.deathHP and U.PendingDeath(R,u)) or UnitIsDeadOrGhost(u)
    local flag=not connected and "离线" or dead and (UnitIsGhost and UnitIsGhost(u) and "灵魂" or "死亡")
    local statusChanged=flag~=b.status
    if statusChanged then
        self:Clear(b)
        b.status=flag
        self:ArrangeIndicators(b,0,0)
        self.dirty[b]=true
    end
    local db,dragon=DFUI.tempDB.Raid,b.layout.dragon
    local health,powerBar=b.hp,b.mp
    local c
    if not flag and not (dragon and db.greenHealth) then
        local _,class=UnitClass(u)
        c=DFUI:GetClassColor(class)
    end
    if dragon and not flag then
        if c then raidColor(health,c.r,c.g,c.b) else raidColor(health,0,1,0) end
    elseif c then raidColor(health,c.r*.79,c.g*.79,c.b*.79)
    else raidColor(health,.28,.28,.32) end
    health.max=math.max(1,UnitHealthMax(u))
    local hp=flag and 0 or UnitHealth(u)
    health:SetValue(hp,true)
    local showPower=powerBar:IsShown()
    local kind,mana,maximum
    if showPower or (not flag and db.lowMana>0) then
        kind=UnitPowerType(u)
        if showPower or kind==0 then
            mana=flag and 0 or UnitMana(u)
            maximum=UnitManaMax(u)
        end
    end
    if showPower then
        local power=DFUI.powerColors and DFUI.powerColors[kind]
        if power then raidColor(powerBar,power[1],power[2],power[3]) end
        powerBar.max=math.max(1,maximum)
        powerBar:SetValue(mana,true)
    end
    local label=b.member
    if not flag and hp>0 and hp*100<health.max*db.deficit then label="-"..(health.max-hp) end
    if statusChanged or b.lastLabel~=label then
        if dragon then
            if flag then b.state:SetText(DFUI.Typography.RaidStatus(flag,b.state,b.state:GetWidth())) b.state:Show() else b.state:Hide() end
            DFUI.Typography.RaidName(b.label,label,nil,b.label:GetWidth())
        else DFUI.Typography.RaidName(b.label,label,flag,b.label:GetWidth()) end
        b.lastLabel=label
    end
    local low=not flag and db.lowMana>0 and kind==0 and mana*100<maximum*db.lowMana
    visible(b.low,low)
    visible(b.combat,not flag and db.combat and UnitAffectingCombat(u))
    updateTarget(b)
    updateMark(b)
    if flag then
        visible(b.threat,false)
        self.dirty[b]=true
    end
end

function R:Update(b)
    -- An update raised by this cell's own hook would otherwise recurse
    -- or be overwritten when the outer paint resumes.
    if not b then return end
    if b.updating then
        if self.pending then self.pending[b]=true end
        return
    end
    b.updating=true
    local ok,err=pcall(paintCell,self,b)
    b.updating=nil
    if not ok then error(err,0) end
end

-- Turtle 1.12 reads the slot from the global this, including in nested
-- UnitFrame updates. Restore the caller's frame even if a hook raises.
local function restoreMember(f)
    if not PartyMemberFrame_UpdateMember then f:Show() return end
    local previous=_G.this
    _G.this=f
    local ok,err=pcall(PartyMemberFrame_UpdateMember)
    _G.this=previous
    if not ok then error(err,0) end
end

local function hideParty()
    if not DFUI.raidHidesParty then return end
    for i=1,4 do
        local f=_G["PartyMemberFrame"..i]
        if f and f:IsShown() then R.hidden[i]=true f:Hide() end
    end
end
function R:Party()
    local hidden=self.active and not self.preview and self.root:IsVisible() and N:LiveOption(59) and true or false
    if DFUI.raidHidesParty==hidden then return end
    DFUI.raidHidesParty=hidden
    if hidden then hideParty()
    else
        for i in pairs(self.hidden) do
            local f=_G["PartyMemberFrame"..i]
            if f and UnitExists("party"..i) then
                restoreMember(f)
            end
        end
        self.hidden={}
        if DFUI.RefreshMiniParty then DFUI.RefreshMiniParty() end
    end
    if DFUI.RefreshPartyAuras then DFUI.RefreshPartyAuras() end
end

-- Keep the root visible for party suppression, live events and range checks.
-- Hide the interactive children themselves, including after a layout rebuild.
local function syncGrid(self)
    visible(self.grid,self.active and not self.editorMuted)
    visible(self.toggle,not self.preview and not self.editorMuted)
end
local function closeMenu(self)
    if not self.menu or not self.menu.cell then return end
    if UIDROPDOWNMENU_OPEN_MENU==self.menu:GetName() then HideDropDownMenu(1) end
    self.menu.unit,self.menu.cell,self.menu.member=nil,nil,nil
end
-- On a stock client UNIT_PET may be the only evidence of a replacement
-- with the same name. Retire that cell before a release can use its slot.
local function retirePet(owner)
    for i=0,4 do
        local u=i==0 and "pet" or "partypet"..i
        local b=R.units[u]
        if b then
            local member=i==0 and "player" or "party"..i
            if not owner or owner==u or owner==member or UnitIsUnit(owner,member) then
                R.units[u]=nil
                b.cancelPress()
                clearHover(b)
                if R.menu.cell==b then closeMenu(R) end
                b:Hide()
            end
        end
    end
end
function R:SetEditorMuted(muted)
    if not self.grid or self.editorMuted==muted then return end
    -- A roster event and combat entry can arrive before the next OnUpdate.
    -- Bind the current roster while the old buttons are still inaccessible.
    if not muted and self.editorMuted and self.layoutPending then
        local ok,err=pcall(self.Layout,self)
        if not ok then
            -- Keep half-bound cells hidden. The normal driver gets one retry.
            self.editorMuted,self.layoutPending=false,true
            return err
        end
    end
    self.editorMuted=muted
    if muted then
        if self.hover then clearHover(self.hover) end
        closeMenu(self)
        for _,b in ipairs(self.cells) do b.cancelPress() end
    end
    syncGrid(self)
end

-- The original parent remains authoritative until a party layout is saved.
-- Reuse the unit buttons and their existing click handlers across party changes.
local readyStates={ready=true,notready=true,waiting=true}
function R:ReadyCheck()
    for _,b in pairs(self.units) do
        if b.layout.dragon then
            local status
            if self.readyUntil and self:Valid(b) and type(GetReadyCheckStatus)=="function" then
                local ok,value=pcall(GetReadyCheckStatus,b.unit)
                if ok then status=value end
            end
            if readyStates[status] then
                if status=="waiting" and self.readyUntil~=true then status="notready" end
                if b.readyStatus~=status then
                    b.readyStatus=nil
                    if DFUI.TrySetTexture(b.ready,self.art.."readycheck-"..status..".tga") then b.readyStatus=status end
                end
                visible(b.ready,true)
            else visible(b.ready,false) end
        end
    end
end

-- 记录决定格子外观和点击方式的全部设置。任何一项改变都要整组重新绑定。
local function layoutStyle(p,db,root,party,compact,head)
    local style={root=root,party=party,compact=compact,head=head,options={},
        dragon=p.dragon,media=R.mediaOK,clique=hasClique() and true or false,face=DFUI.Typography.face}
    for key in pairs(DFUI.defaults.Raid) do style.options[key]=db[key] end
    return style
end
local function sameStyle(old,db,root,party,compact,head)
    if old.root~=root or old.party~=party or old.compact~=compact or old.head~=head
        or old.media~=R.mediaOK or old.clique~=(hasClique() and true or false)
        or old.face~=DFUI.Typography.face then return false end
    local options=old.options
    for key in pairs(DFUI.defaults.Raid) do
        if options[key]~=db[key] then return false end
    end
    return true
end
local function sameFields(a,b)
    if a==b then return true end
    for key,value in pairs(a) do if b[key]~=value then return false end end
    for key,value in pairs(b) do if a[key]~=value then return false end end
    return true
end
-- Rotate empty indexes only for an already verified roster refresh. Detach
-- the old set before any hide/clear callbacks can enqueue work for the new one.
local spare={}
local function resetIndex(self,key,recycle)
    local old=self[key]
    if not recycle then self[key]={} return end
    self[key]=spare[key] or {}
    for k in pairs(old) do old[k]=nil end
    spare[key]=old
end
-- 找出绑定、位置和显示状态都没有变的格子。点错人比丢一次点击严重，
-- 所以无法确认是同一个人时一律不保留。
local function steadyCells(self,p,entering)
    local keep,names,waiting={},{}
    for _,c in ipairs(p.cells) do
        local name=c.member.name
        names[name]=(names[name] or 0)+1
    end
    for i,c in ipairs(p.cells) do
        local b,m=self.cells[i],c.member
        if m.unit and self.units[m.unit]==b and b.unit==m.unit and b.member==m.name and b:IsShown()
            and b.role==m.role and b.cellX==c.x and b.cellY==c.y then
            local guid=U:Guid(m.unit)
            -- 名单通知与接口短暂失效重叠时，重绑也不能降级为仅按姓名校验。
            -- The layout is immutable. A missing GUID belongs to this bind only.
            if not guid and b.guid then
                waiting=waiting or {}
                waiting[b]=b.guid
            end
            -- 没有 GUID 时，重名成员、宠物和名字尚未载入的成员可能已经换了人。
            local certain=guid or c.group~=9 and names[m.name]==1 and self.membersByName[m.name]==b
                and not b.sameName and m.name~=UNKNOWN and m.name~=UNKNOWNOBJECT
            if not entering and certain and b.guid==guid then keep[b]=true end
        end
    end
    return keep,waiting
end

-- 名单文字相同也可能已经换人。重名、待确认或标识变化时走逐格重绑。
local function sameBindings(self,p)
    local cells,layout=self.cells,p.cells
    for i=1,table.getn(layout) do
        local b,c=cells[i],layout[i]
        local m=c.member
        if b.layout~=p or b.waitingGuid or not b:IsShown() or b.role~=m.role
            or self.units[m.unit]~=b or b.unit~=m.unit or b.member~=m.name
            or b.cellX~=c.x or b.cellY~=c.y or b.sameName or self.membersByName[m.name]~=b
            or m.name==UNKNOWN or m.name==UNKNOWNOBJECT then return false end
        local exists,guid=U.UnitExists(m.unit)
        if not exists or guid~=b.guid or (guid and self.membersByGuid[guid]~=b) then return false end
    end
    return true
end

-- 名单通知可以保留同一成员的交互。过图只复用完整核验过的几何布局，
-- 即使所有身份一致也要撤销按压、悬停、计时器和上一张地图的战斗反馈。
function R:Layout(roster,entering)
    if not self.root then return end
    self.layoutPending=false
    local db=DFUI.tempDB.Raid
    local root=self.raidRoot
    local raidCount=not self.preview and GetNumRaidMembers() or 0
    local party=not self.preview and raidCount==0 and GetNumPartyMembers()>0 and N:LiveOption(51)
    if party then
        local editor=DFUI.Interaction and DFUI.Interaction.editor
        local custom=editor and editor.PartyOptions and editor:PartyOptions()
        if custom or DFUI_FRAMEPOS.DFUIPartyGrid then
            root=self.partyRoot
            db=setmetatable(custom or {},{__index=db})
            db.petLane=db.petLane~=false
        end
    end
    if self.root~=root then
        self.root:Hide()
        self.root=root
        self.grid:ClearAllPoints()
        self.grid:SetParent(root)
        self.grid:SetAllPoints(root)
        self.toggle:SetParent(root)
    end
    local compact,head=N:Own(58) and db.compact,N:Own(52) and db.headers
    -- 上一次重排完整结束后才有 style，中途出错的格子不能保留。
    local previous,p,style,reuse=self.style
    self.style=nil
    local function plan(check)
        if db.dragon then self:DragonReady() end
        local same=check and sameStyle(previous,db,root,party,compact,head)
        local old=same and raidCount>0 and self.raidCount==raidCount
            and not self.missingSlots and not self.recheck and self.cells[1].layout
        local groups,missing,sameGroups
        if old and old.raidRows and table.getn(old.cells)==raidCount then
            groups,missing,sameGroups=raidGroups(raidCount,old.raidRows)
            if not groups then
                if sameBindings(self,old) then return old,previous,true end
                groups=raidPrefix(old.raidRows,raidCount)
            end
        else groups,missing=self:Roster(raidCount) end
        local fresh=self:Plan(db,groups,compact,head,party,sameGroups and old or nil)
        fresh.missingSlots=missing
        if raidCount>0 and table.getn(fresh.cells)==raidCount then
            fresh.raidRows={}
            for _,c in ipairs(fresh.cells) do fresh.raidRows[c.member.index]=c end
        end
        if same and previous.dragon==fresh.dragon then return fresh,previous end
        return fresh,layoutStyle(fresh,db,root,party,compact,head)
    end
    local keep,waiting
    if (roster or entering) and previous and self.active and not self.preview and not self.editorMuted then
        local ok,newPlan,newStyle,stable=pcall(plan,true)
        if ok then
            p,style,reuse=newPlan,newStyle,stable
            if not reuse and style==previous then keep,waiting=steadyCells(self,p,entering) end
        end
    end
    closeMenu(self)
    if reuse then
        -- 本轮仍会更新所有成员；只移除更新前已经排队的请求。
        for b in pairs(self.pending) do self.pending[b]=nil end
    else
        keep=keep or {}
        local recycle=previous and style==previous
        resetIndex(self,"units",recycle)
        resetIndex(self,"dirty",recycle)
        resetIndex(self,"pending",recycle)
        resetIndex(self,"membersByName",recycle)
        resetIndex(self,"membersByGuid",recycle)
        for _,b in ipairs(self.cells) do
            if not keep[b] then
                clearHover(b)
                self:Clear(b)
                b.low:Hide() b.combat:Hide()
                b.unit,b.member,b.guid,b.rangeState=nil,nil,nil,nil
                b.lastLabel,b.targeted,b.sameName,b.auraRetry=nil,nil,nil,nil
                b:Hide()
            end
        end
    end
    if not p then p,style=plan() end
    local retained=reuse or next(keep)
    self.missingSlots,self.nextRosterCheck,self.recheck=p.missingSlots,0,nil
    -- 人数先于名单稳定时，漏掉的末项甚至不会进入 missingSlots。
    -- 只在重排后的短窗口读人数，真实离队仍按当前快照立即撤销绑定。
    self.raidCount=raidCount
    self.countUntil=not self.preview and GetTime()+2 or nil
    local w,h=p.w,p.h
    -- 有保留的格子说明设置没有变，继续使用原来的追踪规则。
    if not retained then self.watch=self:CompileRules(db,p.aura) end
    local previousScale=root:GetScale()
    if previousScale~=db.scale then root:SetScale(db.scale) end
    if root==self.partyRoot or previousScale~=db.scale then
        local pos=DFUI_FRAMEPOS[root:GetName()]
        if root==self.partyRoot and not pos then pos=DFUI_FRAMEPOS.DFUIRaidFrame end
        if pos and pos.point then DFUI:ApplyFramePos(root,pos) end
    end
    for g,title in ipairs(self.headers) do
        local t=p.titles[g]
        local old=self.titles and self.titles[g]
        if not t then
            if title:IsShown() then title:Hide() end
        elseif not retained or not old or not sameFields(t,old) or not title:IsShown() then
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT",root,"TOPLEFT",t.x,-t.y)
            DFUI.Typography.Apply(title,"barName",nil,nil,compact and DFUI.Typography.small)
            title:SetWidth(t.w) title:SetHeight(t.h)
            title:SetText(DFUI.TruncateToWidth(t.text,t.w,title))
            title:Show()
        end
    end
    self.titles=p.titles
    local count=table.getn(p.cells)
    local bindCount=count
    if reuse and not entering then
        -- sameBindings 已核实每个格子。首次更新前仍使全团的光环缓存失效。
        local cells,dirty=self.cells,self.dirty
        for i=1,count do
            local b=cells[i]
            b.auraCache,dirty[b]=nil,true
        end
        bindCount=0
    end
    for i=1,bindCount do
        local c=p.cells[i]
        local b,m=self.cells[i],c.member
        if reuse or keep[b] then
            b.layout,b.auraCache=p,nil
            if entering then
                b.cancelPress()
                clearHover(b)
                self:Clear(b,true)
                b.rangeState,b.auraRetry,b.targeted=nil,nil,nil
                b:SetAlpha(1)
                self:ArrangeIndicators(b,0,0)
            end
        else
            local suffix=db.clickOnDown and "Down" or "Up"
            if hasClique() then
                b:RegisterForClicks("LeftButton"..suffix,"RightButton"..suffix,"MiddleButton"..suffix,"Button4"..suffix,"Button5"..suffix)
            else b:RegisterForClicks("LeftButton"..suffix,"RightButton"..suffix) end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",root,"TOPLEFT",c.x,-c.y)
            b:SetWidth(w) b:SetHeight(h)
            self:Skin(b,p,m.role)
            self:ArrangeIndicators(b,0,0)
            b.hp:ClearAllPoints()
            b.hp:SetPoint("TOPLEFT",b,"TOPLEFT",p.hx,-p.hy)
            b.hp:SetWidth(p.hw) b.hp:SetHeight(p.hp)
            b.hp:SetFillDirection(db.vertical and "BOTTOM_TO_TOP" or "LEFT_TO_RIGHT")
            if p.power then
                b.mp:ClearAllPoints()
                b.mp:SetPoint("TOPLEFT",b,"TOPLEFT",p.mx,-p.my)
                b.mp:SetWidth(p.mw) b.mp:SetHeight(p.mh)
                b.mp:SetFillDirection(p.mpVertical and "BOTTOM_TO_TOP" or "LEFT_TO_RIGHT")
                b.mp:Show()
            else b.mp:Hide() end
            b.unit,b.member=m.unit,m.name
            b.guid=m.unit and U:Guid(m.unit)
            b.waitingGuid=not b.guid and waiting and waiting[b]
            if b.waitingGuid then b.guid=b.waitingGuid end
            b.cellX,b.cellY=c.x,c.y
            b:EnableMouse(not self.preview)
            b:SetAlpha(1)
        end
        if reuse then self.dirty[b]=true
        elseif m.unit then
            self.units[m.unit]=b
            if b.guid then
                -- 重复标识不参与直接查找，仍须核对实时单位。
                if self.membersByGuid[b.guid]==nil then self.membersByGuid[b.guid]=b
                else self.membersByGuid[b.guid]=false end
            end
            if m.name then
                b.sameName=self.membersByName[m.name]
                self.membersByName[m.name]=b
            end
            self.dirty[b]=true
        else
            b.hp.max=100 b.hp:SetFillColor(.22,.56,.76,1) b.hp:SetValue(85,true)
            DFUI.Typography.RaidName(b.label,m.name,nil,b.label:GetWidth())
            b.mp.max=100 b.mp:SetValue(60,true)
        end
        if not reuse and not keep[b] then
            b.hp:Update()
            b.mp:Update()
            b:Show()
        end
    end
    self.active=count>0 and (self.preview or not db.collapsed)
    local width,height=math.max(24,p.width),self.active and p.height or 16
    if root:GetWidth()~=width then root:SetWidth(width) end
    if root:GetHeight()~=height then root:SetHeight(height) end
    local y=1-(self.active and p.dy or 0)
    if not retained or self.toggleX~=p.dx or self.toggleY~=y then
        self.toggle:ClearAllPoints()
        self.toggle:SetPoint("BOTTOMLEFT",root,"TOPLEFT",p.dx,y)
        self.toggleX,self.toggleY=p.dx,y
    end
    local symbol=self.active and "-" or "+"
    if self.toggle.label:GetText()~=symbol then self.toggle.label:SetText(symbol) end
    visible(root,count>0)
    syncGrid(self)
    if self.active and not self.preview then
        for _,b in pairs(self.units) do self:Update(b) end
        if DFUI.RefreshPrediction then DFUI.RefreshPrediction("Raid") end
        if self.readyUntil then self:ReadyCheck() end
    end
    self:Party()
    self.style=style
    if self.dispelLink then self.dispelLink() end
end

DFUI:NewMod("Raid",1,function()
    local root=CreateFrame("Frame","DFUIRaidFrame",UIParent)
    root:Hide()
    R.root,R.raidRoot=root,root
    R.hidden={}
    root:SetScale(DFUI.tempDB.Raid.scale)
    if not DFUI:ApplyFramePos(root,DFUI_FRAMEPOS.DFUIRaidFrame) then root:SetPoint("TOPLEFT",UIParent,"TOPLEFT",16,-228) end
    N:Login(function()
        if not N:On(50) then return end
        local party=CreateFrame("Frame","DFUIPartyGrid",UIParent)
        R.partyRoot=party
        party:Hide()
        party:SetWidth(24) party:SetHeight(16)
        party:SetScale(DFUI.tempDB.Raid.scale)
        if not DFUI:ApplyFramePos(party,DFUI_FRAMEPOS.DFUIPartyGrid or DFUI_FRAMEPOS.DFUIRaidFrame) then
            party:SetPoint("TOPLEFT",UIParent,"TOPLEFT",16,-228)
        end
        party:SetScript("OnShow",function() R:Party() end)
        party:SetScript("OnHide",function() R:Party() end)
        local grid=CreateFrame("Frame",nil,root)
        grid:SetAllPoints(root)
        R.grid=grid
        R.menu=CreateFrame("Frame","DFUIRaidDropDown",UIParent,"UIDropDownMenuTemplate")
        R.menu.displayMode="MENU"
        R.menu.initialize=function()
            local menu=R.menu
            if inputUnit(menu.cell) and menu.cell.member==menu.member then UnitPopup_ShowMenu(menu,"PARTY",menu.unit,menu.member) end
        end
        for i=1,40 do R.cells[i]=make(grid,i) end
        for i=1,9 do R.headers[i]=DFUI.Typography.New(grid, nil,"OVERLAY", "GameFontNormalSmall") end
        -- 登录时避免在插件环境实例化匿名的原生按钮模板。
        R.toggle=CreateFrame("Button",nil,root)
        R.toggle:SetWidth(20) R.toggle:SetHeight(16)
        local function face(state)
            local tex=R.toggle:CreateTexture(nil,"ARTWORK")
            tex:SetAllPoints(R.toggle)
            tex:SetTexture("Interface\\Buttons\\UI-Panel-Button-"..state)
            tex:SetTexCoord(0,.625,0,.6875)
            return tex
        end
        R.toggle:SetNormalTexture(face("Up"))
        R.toggle:SetPushedTexture(face("Down"))
        R.toggle:SetHighlightTexture(face("Highlight"),"ADD")
        local symbol=R.toggle:CreateFontString(nil,"OVERLAY")
        symbol:SetPoint("CENTER",R.toggle,"CENTER",0,0)
        DFUI.Typography.Apply(symbol,"button",nil,nil,DFUI.Typography.dense)
        R.toggle.label=symbol
        local function paint(state)
            return function() symbol:SetTextColor(DFUI.Typography.Color("button",state)) end
        end
        R.toggle:SetScript("OnEnter",paint("hover"))
        R.toggle:SetScript("OnLeave",paint())
        R.toggle:SetScript("OnHide",paint())
        R.toggle:SetScript("OnClick",function() DFUI:SetTempDB("Raid","collapsed",not DFUI.tempDB.Raid.collapsed) end)
        root:SetScript("OnShow",function() R:Party() end)
        root:SetScript("OnHide",function() R:Party() end)
        for i=1,4 do
            local f=_G["PartyMemberFrame"..i]
            if f then HookScript(f,"OnShow",hideParty) end
        end
        R.layoutPending=true
        local function request() R.layoutPending=true end
        -- 已经要求整组重排时，名单通知不能把它降级。
        local function rosterChanged() R.layoutPending=R.layoutPending or "roster" end
        R.RequestLayout=request
        DFUI.ShowRaidPreview=function(count)
            if count~=10 and count~=20 and count~=25 then count=40 end
            if R.preview and R.previewCount==count then return end
            R.preview,R.previewCount=true,count
            R:Layout()
        end
        DFUI.HideRaidPreview=function()
            if not R.preview then return end
            R.preview,R.previewCount=false,nil
            R:Layout()
        end
        local callbacks={}
        for key in pairs(DFUI.defaults.Raid) do if key~="enabled" then callbacks[key]=request end end
        DFUI:NewCallbacks("Raid",callbacks)
        R.hotEvents=DFUI_Libs.libcast:Listen(function(caster,target,kind,id)
            R:HotCast(caster,target,kind,id)
        end)
        local driver=CreateFrame("Frame")
        local nextRange,nextAura,offset=0,0,0
        for _,e in ipairs({"PLAYER_ENTERING_WORLD","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","UNIT_NAME_UPDATE",
            "UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS","UNIT_MANA","UNIT_RAGE","UNIT_ENERGY","UNIT_FOCUS",
            "UNIT_MAXMANA","UNIT_MAXRAGE","UNIT_MAXENERGY","UNIT_MAXFOCUS","UNIT_DISPLAYPOWER",
            "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_AURAS_CHANGED",
            "PARTY_MEMBER_ENABLE","PARTY_MEMBER_DISABLE",
            "UNIT_AURA","UNIT_COMBAT","UNIT_PET","PLAYER_TARGET_CHANGED","RAID_TARGET_UPDATE"}) do driver:RegisterEvent(e) end
        driver:RegisterEvent("PLAYER_LEAVING_WORLD")
        driver:RegisterEvent("PARTY_LEADER_CHANGED")
        driver:RegisterEvent("PARTY_LOOT_METHOD_CHANGED")
        driver:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
        pcall(driver.RegisterEvent,driver,"UNIT_TARGET")
        pcall(driver.RegisterEvent,driver,"UNIT_AURASTATE")
        if type(UnitGroupRolesAssigned)=="function" then
            pcall(driver.RegisterEvent,driver,"PLAYER_ROLES_ASSIGNED")
            pcall(driver.RegisterEvent,driver,"ROLE_CHANGED_INFORM")
        end
        if type(GetReadyCheckStatus)=="function" then
            for _,e in ipairs({"READY_CHECK","READY_CHECK_CONFIRM","READY_CHECK_FINISHED"}) do
                pcall(driver.RegisterEvent,driver,e)
            end
        end
        driver:SetScript("OnEvent",function()
            if event=="PLAYER_LEAVING_WORLD" then
                for _,b in pairs(R.units) do b.cancelPress() end
                R:ResetHots()
                return
            end
            -- 直接命中的高频通知不必遍历其他事件类型。Update 仍逐次核验身份；
            -- 别名、整团刷新和名单范围外的单位继续走下方完整分派。
            if (event=="UNIT_HEALTH" or event=="UNIT_AURA") and R.active and not R.preview then
                local cell=R.units[arg1]
                if cell then
                    if event=="UNIT_HEALTH" then R:Update(cell)
                    else R.dirty[cell],cell.auraCache=true,nil end
                    return
                end
            end
            local life=U.PlayerLife(R,event)
            if event=="READY_CHECK" or event=="READY_CHECK_CONFIRM" or event=="READY_CHECK_FINISHED" then
                R.readyUntil=event=="READY_CHECK_FINISHED" and GetTime()+11 or true
                R:ReadyCheck()
                return
            end
            if event=="PLAYER_ROLES_ASSIGNED" or event=="ROLE_CHANGED_INFORM" then
                if DFUI.tempDB.Raid.dragon or usesRoles(DFUI.tempDB.Raid) then request() end
                return
            end
            if event=="UNIT_PET" and R.active and not R.preview and DFUI.tempDB.Raid.pets then retirePet(arg1) end
            if event=="PARTY_LEADER_CHANGED" or event=="PARTY_LOOT_METHOD_CHANGED" or event=="UNIT_PET"
                or event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBERS_CHANGED" or event=="PLAYER_ENTERING_WORLD"
                or (event=="UNIT_NAME_UPDATE" and arg1 and (arg1=="pet" or string.find(arg1,"^raid") or string.find(arg1,"^party"))) then
                if event=="PLAYER_ENTERING_WORLD" then
                    -- 已排队的设置变更仍须整组重绑。普通名单事件不能降级过图清理。
                    if R.layoutPending~=true then R.layoutPending="world" end
                else rosterChanged() end
                return
            end
            if R.preview then return end
            -- 长时间没有名单通知时，超出已知范围的 raidN 也是一次复核机会。
            if not R.layoutPending and not R.countUntil and R.raidCount and R.raidCount<40
                and type(arg1)=="string" and not R.units[arg1] then
                local _,_,index=string.find(arg1,"^raid(%d+)$")
                if index and tonumber(index)>R.raidCount then
                    R.countUntil,R.nextRosterCheck=GetTime()+2,0
                end
            end
            if not R.active then return end
            if event=="PARTY_MEMBER_ENABLE" or event=="PARTY_MEMBER_DISABLE" then
                -- The notification may carry a subgroup slot, an index or no
                -- unit. Only repaint cells whose live connectivity changed.
                for _,cell in pairs(R.units) do
                    if (cell.status=="离线")~=(not UnitIsConnected(cell.unit)) then R:Update(cell) end
                end
                return
            end
            if event=="UNIT_TARGET" or event=="UPDATE_MOUSEOVER_UNIT" or event=="PLAYER_TARGET_CHANGED" then
                if N:LiveOption(56) and R.root:IsVisible() then
                    if event=="UNIT_TARGET" and arg1~="target" and arg1~="mouseover" then
                        -- A group can switch together. Resolve once before the next draw.
                        R.threatPending=true
                    else R:RangeThreat(true) end
                end
                if event~="PLAYER_TARGET_CHANGED" then return end
            end
            if event=="PLAYER_TARGET_CHANGED" or event=="RAID_TARGET_UPDATE" then
                local paint=event=="PLAYER_TARGET_CHANGED" and updateTarget or updateMark
                for _,b in pairs(R.units) do
                    if R:Valid(b) then paint(b) end
                end
                return
            end
            -- The remaining events refer to a unit. The player-only forms
            -- can arrive without a corresponding event for the raid token.
            local selfAura=event=="PLAYER_AURAS_CHANGED"
            local unit=(selfAura or life) and "player" or arg1
            local b=R.units[unit]
            if not b and unit then
                -- GUID 事件可能查不到别名的姓名。索引只选候选格，绝不能
                -- 跳过该格的实时 GUID 校验，尤其在同名换人及旧事件迟到时。
                local byGuid=R.membersByGuid[unit]
                if byGuid then
                    -- 普通血量绘制在 paintCell 内核验身份。重入只排队，仍须先验。
                    if event=="UNIT_HEALTH" and not byGuid.updating then
                        R:Update(byGuid)
                        return
                    end
                    if not validForUpdate(R,byGuid) then return end
                    b=byGuid
                end
            end
            if not b and unit then
                -- A name only narrows the search. A recycled slot or a pet
                -- with the same name cannot pass the live token comparison.
                local candidate=R.membersByName[UnitName(unit)]
                while candidate do
                    if UnitIsUnit(candidate.unit,unit) then
                        if event=="UNIT_HEALTH" and not candidate.sameName and not candidate.updating then
                            R:Update(candidate)
                            return
                        end
                        if validForUpdate(R,candidate) then b=candidate break end
                    end
                    candidate=candidate.sameName
                end
            end
            if selfAura or event=="UNIT_AURA" or event=="UNIT_AURASTATE" then
                if not unit then
                    for _,cell in pairs(R.units) do R.dirty[cell],cell.auraCache=true,nil end
                elseif b then
                    R.dirty[b],b.auraCache=true,nil
                end
                return
            end
            if not b then return end
            if event=="UNIT_COMBAT" then R:Combat(b,arg2,arg4,arg3)
            else R:Update(b) end
        end)
        driver:SetScript("OnUpdate",function()
            local rebuilt=R.layoutPending
            -- 即使整份名单暂时为空也要检查。下一帧先查一次，此后只查缺口。
            if not rebuilt and (R.countUntil or R.missingSlots) and GetTime()>=R.nextRosterCheck then
                local now,count=GetTime(),GetNumRaidMembers()
                R.nextRosterCheck=now+.2
                if R.countUntil and now>=R.countUntil then R.countUntil=nil end
                if count~=R.raidCount then rebuilt="roster"
                elseif R.missingSlots then
                    for i,expected in pairs(R.missingSlots) do
                        local name,sub=raidMember(i)
                        if name and sub~=expected then rebuilt="roster" break end
                    end
                end
            end
            if rebuilt then
                R:Layout(rebuilt=="roster",rebuilt=="world")
                local i=DFUI.Interaction
                if i and i.editor and i.mode==i.editor and i.editor.items and i.editor.RosterChanged then i.editor:RosterChanged() end
            end
            if not R.active or R.preview or not R.root:IsVisible() then return end
            local now=GetTime()
            R:TickHots(now)
            if type(R.readyUntil)=="number" and now>=R.readyUntil then
                R.readyUntil=nil
                R:ReadyCheck()
            end
            if now>=nextRange then nextRange=now+.4 R:RangeThreat()
            elseif rebuilt or R.threatPending then R:RangeThreat(true) end
            if rebuilt then
                nextAura=now+.2
            elseif now>=nextAura then
                nextAura=now+.2
                for i=offset+1,offset+5 do
                    local b=R.cells[i]
                    if b.unit then R.dirty[b],R.pending[b]=true,true end
                end
                offset=math.mod(offset+5,40)
            end
            -- 身份恢复后读当前值，不重放旧事件。与常规轮询合并为一次绘制。
            local recovered
            if not rebuilt and R.recheck then
                for b,due in pairs(R.recheck) do
                    if now>=due then
                        if R:Valid(b) then
                            R.recheck[b],b.waitingGuid=nil,nil
                            R.pending[b],R.dirty[b],b.auraCache=true,true,nil
                            recovered=true
                        elseif b.waitingGuid and U:Guid(b.unit) then
                            -- 已经收到过名单通知。不同 GUID 须通过完整重绑，不能覆盖旧格。
                            R.layoutPending=R.layoutPending or "roster"
                        else
                            R.recheck[b]=now+.1
                        end
                    end
                end
                if not next(R.recheck) then R.recheck=nil end
            end
            for b in pairs(R.pending) do R.pending[b]=nil R:Update(b) end
            if recovered and DFUI.RefreshPrediction then DFUI.RefreshPrediction("Raid") end
            for b in pairs(R.dirty) do
                local due=b.auraRetry
                if not due or now>=due then
                    -- 先取出当前请求，让绘制期间再次触发的事件仍能排队。
                    R.dirty[b]=nil
                    local ok,err=pcall(R.Auras,R,b)
                    if ok then b.auraRetry=nil
                    elseif b.unit and R.units[b.unit]==b then
                        -- 首次失败下一帧重试。持续异常只限制故障格，不拖住其他成员。
                        b.auraRetry=due and now+.1 or 0
                        R.dirty[b],b.auraCache=true,nil
                        if not R.nextAuraError or now>=R.nextAuraError then
                            R.nextAuraError=now+5
                            DFUI:ReportError("Raid/Auras "..b.unit,err)
                        end
                    end
                end
            end
            for b,expires in pairs(R.feedback) do
                if now>=expires then b.flash:SetText("") R.feedback[b]=nil
                else b.flash:SetAlpha((expires-now)/.8) end
            end
        end)
    end)
end)
