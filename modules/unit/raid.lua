local N,R=DFUI.Tweaks,DFUI.Raid
local U=DFUI_Libs.libunitscan
local function group(list,i,u,name)
    if not name or not i or i<1 or i>8 then return end
    list[i]=list[i] or {}
    if table.getn(list[i])<5 then table.insert(list[i],{unit=u,name=name}) end
end
function R:Dimensions(db,compact)
    return db.width,compact and 12 or db.height,compact and 40 or db.rows
end

-- Live frames, mover and settings preview all use the same top-left coordinates.
function R:Plan(db,groups,compact,head)
    local w,h,rows=self:Dimensions(db,compact)
    local flow=0
    for i,name in ipairs(N.raidFlows) do if db.flow==name then flow=i-1 break end end
    local across,flipX,flipY=flow>=4,math.mod(flow,2)==1,math.mod(flow,4)>=2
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
    if db.tracking and h>=32 then
        -- Keep the top strip for raid marks and stay inside the health region.
        local bottom=math.min(h-5,p.hy+p.hp)
        local left,right=math.max(2,p.hx),math.min(w-2,p.hx+p.hw)
        local size=math.min(db.trackSize,math.floor((bottom-11)/3))
        p.aura={left=left,right=right,top=11,bottom=bottom,size=size,
            inset=math.max(left,w-right)+size+1}
    end
    local index=0
    for g=1,9 do
        local members=groups[g]
        if members and members[1] then
            local line=math.floor(index*5/rows)
            local block=math.mod(index,rows/5)
            -- An explicitly edited party layout reserves its own pet lane.
            if g==9 and db.petLane then line,block=1,0 end
            local x,y=line*(w+side+gap+3),block*((h+gap)*5+extra+2)
            if across then
                x=block*((w+gap)*5+side+2)
                y=line*(h+extra+gap+3)
            end
            if head then
                local label=g==9 and (compact and "宠" or "宠物") or (compact and tostring(g) or "小队 "..g)
                p.titles[g]={x=x,y=y,text=label,w=compact and 16 or w,h=compact and 12 or 14}
            end
            for j,m in ipairs(members) do
                local cx=x+side+(across and (j-1)*(w+gap) or 0)
                local cy=y+extra+(across and 0 or (j-1)*(h+gap))
                table.insert(p.cells,{x=cx,y=cy,member=m,slot=j,group=g})
                p.width,p.height=math.max(p.width,cx+w),math.max(p.height,cy+h)
            end
            index=index+1
        end
    end
    -- Center on the cross axis of the 40-player footprint. Never rewrite the mover anchor.
    local dx,dy=0,0
    if db.smartCenter and index>0 then
        local used=math.ceil(index*5/rows)
        if db.petLane and groups[9] and groups[9][1] then used=math.max(2,used) end
        local unused=math.max(0,math.ceil(40/rows)-used)
        if across then dy=unused*(h+extra+gap+3)/2
        else dx=unused*(w+side+gap+3)/2 end
    end
    for _,c in ipairs(p.cells) do
        c.x=dx+(flipX and p.width-c.x-w or c.x)
        c.y=dy+(flipY and p.height-c.y-h or c.y)
    end
    for _,t in pairs(p.titles) do
        t.x=dx+(flipX and p.width-t.x-t.w or t.x)
        t.y=dy+(flipY and p.height-t.y-t.h or t.y)
    end
    p.width,p.height=p.width+dx*2,p.height+dy*2
    p.dx,p.dy=dx,dy
    return p
end

function R:SampleGroups(n,pets)
    local groups={}
    for i=1,n do group(groups,math.ceil(i/5),nil,"成员"..i) end
    if pets and n==5 then groups[9]={{name="白虎"},{name="灰狼"}} end
    return groups
end

function R:Roster()
    local groups={}
    if self.preview then
        return self:SampleGroups(self.previewCount or 40)
    elseif GetNumRaidMembers()>0 then
        for i=1,GetNumRaidMembers() do
            local name,_,sub=GetRaidRosterInfo(i)
            if name and name==UnitName("raid"..i) then group(groups,sub,"raid"..i,name) end
        end
    elseif N:On(51) and GetNumPartyMembers()>0 then
        group(groups,1,"player",UnitName("player"))
        for i=1,GetNumPartyMembers() do group(groups,1,"party"..i,UnitName("party"..i)) end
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
    if not UnitExists(b.unit) or UnitName(b.unit)~=b.member then return false end
    return not b.guid or b.guid==U:Guid(b.unit)
end

local function clearHover(b)
    if R.hover~=b then return end
    if b.over and SetMouseoverUnit then SetMouseoverUnit() end
    R.hover,b.over=nil,nil
    GameTooltip:Hide()
end
local function enter()
    if not R:Valid(this) then return end
    R.hover=this
    if SUPERWOW_VERSION and SetMouseoverUnit and DFUI:GetTempDB("SuperWoW","mouseoverCast") then
        SetMouseoverUnit(this.unit)
        this.over=true
    end
    GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
    GameTooltip:SetUnit(this.unit)
    if this.rangeState=="far" then GameTooltip:AddLine("距离超过 40 码",1,.6,.25)
    elseif this.rangeState=="unknown" then GameTooltip:AddLine("距离未知",.72,.76,.8) end
    GameTooltip:Show()
end
local function click()
    if not R:Valid(this) then return end
    local u=this.unit
    if SpellIsTargeting() then
        if arg1=="RightButton" then SpellStopTargeting() else SpellTargetUnit(u) end
    elseif CursorHasItem() then DropItemOnUnit(u)
    elseif DFUI.tempDB.Raid.clique and Clique and type(Clique.OnClick)=="function" and Clique:OnClick(arg1,u) then
        return
    elseif arg1=="LeftButton" then TargetUnit(u)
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
    local opts={barAnim=false,pulse=false,cutout=false}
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
    b.label=front:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.label:SetPoint("CENTER",front,"CENTER",0,0)
    b.label:SetFont(DFUI.Typography.face, DFUI.Typography.secondary, "OUTLINE")
    b.label:SetHeight(12)
    b.label:SetTextColor(1,1,1)
    R:Indicators(front)
    for _,key in ipairs({"mark","dispel","dispels","threat","flash","incoming","buffs"}) do b[key]=front[key] end
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",function() clearHover(this) end)
    b:SetScript("OnClick",click)
    b:Hide()
    return b
end

local function updateTarget(b)
    local targeted=UnitIsUnit(b.unit,"target") and true or false
    if targeted==b.targeted then return end
    b.targeted=targeted
    if targeted then b:SetBackdropBorderColor(1,.86,.22,1)
    else b:SetBackdropBorderColor(.08,.09,.12,1) end
end

local function updateMark(b)
    local mark=GetRaidTargetIndex and GetRaidTargetIndex(b.unit)
    local marked=mark and mark>=1 and mark<=8 or false
    if marked~=(b.mark:IsShown() and true or false) then R.dirty[b]=true end
    if marked then
        if b.markIndex~=mark then DFUI.SetRaidMark(b.mark,mark) b.markIndex=mark end
        b.mark:Show()
    else b.mark:Hide() end
end

local function paintCell(self,b)
    if not self:Valid(b) then return end
    local u=b.unit
    local _,class=UnitClass(u)
    local c=DFUI:GetClassColor(class)
    local connected,dead=UnitIsConnected(u),UnitIsDeadOrGhost(u)
    local flag=not connected and "离线" or dead and (UnitIsGhost and UnitIsGhost(u) and "灵魂" or "死亡")
    local statusChanged=flag~=b.status
    if statusChanged then
        self:Clear(b)
        b.status=flag
        self.dirty[b]=true
    end
    if c and not flag then b.hp:SetFillColor(c.r*.79,c.g*.79,c.b*.79,1)
    else b.hp:SetFillColor(.28,.28,.32,1) end
    b.hp.max=math.max(1,UnitHealthMax(u))
    local hp=flag and 0 or UnitHealth(u)
    b.hp:SetValue(hp,true)
    local db=DFUI.tempDB.Raid
    local showPower=b.mp:IsShown()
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
        if power then b.mp:SetFillColor(power[1],power[2],power[3],1) end
        b.mp.max=math.max(1,maximum)
        b.mp:SetValue(mana,true)
    end
    local label=b.member
    if not flag and hp>0 and hp*100<b.hp.max*db.deficit then label="-"..(b.hp.max-hp) end
    if statusChanged or b.lastLabel~=label then
        DFUI.Typography.RaidName(b.label,label,flag,b.label:GetWidth())
        b.lastLabel=label
    end
    local low=not flag and db.lowMana>0 and kind==0 and mana*100<maximum*db.lowMana
    if low then b.low:Show() else b.low:Hide() end
    if not flag and db.combat and UnitAffectingCombat(u) then b.combat:Show() else b.combat:Hide() end
    updateTarget(b)
    updateMark(b)
    if flag then
        b.threat:Hide()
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

local function hideParty()
    if not DFUI.raidHidesParty then return end
    for i=1,4 do
        local f=_G["PartyMemberFrame"..i]
        if f and f:IsShown() then R.hidden[i]=true f:Hide() end
    end
end
function R:Party()
    local hidden=self.active and not self.preview and self.root:IsVisible() and N:On(59) and true or false
    if DFUI.raidHidesParty==hidden then return end
    DFUI.raidHidesParty=hidden
    if hidden then hideParty()
    else
        for i in pairs(self.hidden) do
            local f=_G["PartyMemberFrame"..i]
            if f and UnitExists("party"..i) then
                if PartyMemberFrame_UpdateMember then PartyMemberFrame_UpdateMember(f) else f:Show() end
            end
        end
        self.hidden={}
        if DFUI.RefreshMiniParty then DFUI.RefreshMiniParty() end
    end
    if DFUI.RefreshPartyAuras then DFUI.RefreshPartyAuras() end
end

-- The original parent remains authoritative until a party layout is saved.
-- Reuse the unit buttons and their existing click handlers across party changes.
function R:Layout()
    if not self.root then return end
    local db=DFUI.tempDB.Raid
    local root=self.raidRoot
    if not self.preview and GetNumRaidMembers()==0 and GetNumPartyMembers()>0 and N:On(51) then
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
    if self.menu.cell then
        if UIDROPDOWNMENU_OPEN_MENU==self.menu:GetName() then HideDropDownMenu(1) end
        self.menu.unit,self.menu.cell,self.menu.member=nil,nil,nil
    end
    self.units,self.dirty,self.pending={},{},{}
    for _,b in ipairs(self.cells) do
        clearHover(b)
        self:Clear(b)
        b.low:Hide() b.combat:Hide()
        b.unit,b.member,b.guid,b.rangeState=nil,nil,nil,nil
        b.lastLabel,b.targeted=nil,nil
        b:Hide()
    end
    local compact=N:Own(58) and db.compact
    local p=self:Plan(db,self:Roster(),compact,N:Own(52) and db.headers)
    local w,h=p.w,p.h
    self.watch=self:CompileRules(db,p.aura)
    local inset=self.watch and p.aura.inset or 2
    local previousScale=root:GetScale()
    root:SetScale(db.scale)
    if root==self.partyRoot or previousScale~=db.scale then
        local pos=DFUI_FRAMEPOS[root:GetName()]
        if root==self.partyRoot and not pos then pos=DFUI_FRAMEPOS.DFUIRaidFrame end
        if pos and pos.point then DFUI:ApplyFramePos(root,pos) end
    end
    for g,title in ipairs(self.headers) do
        local t=p.titles[g]
        if t then
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT",root,"TOPLEFT",t.x,-t.y)
            title:SetFont(DFUI.Typography.face,compact and 10 or DFUI.Typography.dense,"OUTLINE")
            title:SetWidth(t.w) title:SetHeight(t.h)
            title:SetTextColor(unpack(DFUI.Typography.gold))
            title:SetText(t.text)
            title:Show()
        else title:Hide() end
    end
    for i,c in ipairs(p.cells) do
        local b,m=self.cells[i],c.member
        if db.clique and Clique and type(Clique.OnClick)=="function" then
            b:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp","Button4Up","Button5Up")
        else b:RegisterForClicks("LeftButtonUp","RightButtonUp") end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",root,"TOPLEFT",c.x,-c.y)
        b:SetWidth(w) b:SetHeight(h)
        b.label:SetWidth(w-2*inset)
        b.label:SetFont(DFUI.Typography.face,p.font,"OUTLINE")
        b.label:SetHeight(math.min(h,p.font+3))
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
        b:EnableMouse(not self.preview)
        b:SetAlpha(1)
        if m.unit then
            b.guid=U:Guid(m.unit)
            self.units[m.unit]=b
            self.dirty[b]=true
        else
            b.hp.max=100 b.hp:SetFillColor(.22,.56,.76,1) b.hp:SetValue(85,true)
            DFUI.Typography.RaidName(b.label,m.name,nil,w-2*inset)
            b.mp.max=100 b.mp:SetValue(60,true)
        end
        b.hp:Update()
        b.mp:Update()
        b:Show()
    end
    local count=table.getn(p.cells)
    self.active=count>0 and (self.preview or not db.collapsed)
    root:SetWidth(math.max(24,p.width))
    root:SetHeight(self.active and p.height or 16)
    self.toggle:ClearAllPoints()
    self.toggle:SetPoint("BOTTOMLEFT",root,"TOPLEFT",p.dx,1-(self.active and p.dy or 0))
    if count>0 then root:Show() else root:Hide() end
    if self.active then self.grid:Show() else self.grid:Hide() end
    self.toggle:SetText(self.active and "-" or "+")
    if self.preview then self.toggle:Hide() else self.toggle:Show() end
    if self.active and not self.preview then
        for _,b in pairs(self.units) do self:Update(b) end
    end
    self:Party()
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
            if R:Valid(menu.cell) and menu.cell.member==menu.member then UnitPopup_ShowMenu(menu,"PARTY",menu.unit,menu.member) end
        end
        for i=1,40 do R.cells[i]=make(grid,i) end
        for i=1,9 do R.headers[i]=grid:CreateFontString(nil,"OVERLAY","GameFontNormalSmall") end
        R.toggle=CreateFrame("Button",nil,root,"UIPanelButtonTemplate")
        R.toggle:SetWidth(20) R.toggle:SetHeight(16)
        R.toggle:SetScript("OnClick",function() DFUI:SetTempDB("Raid","collapsed",not DFUI.tempDB.Raid.collapsed) end)
        root:SetScript("OnShow",function() R:Party() end)
        root:SetScript("OnHide",function() R:Party() end)
        for i=1,4 do
            local f=_G["PartyMemberFrame"..i]
            if f then HookScript(f,"OnShow",hideParty) end
        end
        local layout=true
        local function request() layout=true end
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
        local driver=CreateFrame("Frame")
        local nextRange,nextAura,offset=0,0,0
        for _,e in ipairs({"PLAYER_ENTERING_WORLD","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","UNIT_NAME_UPDATE",
            "UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_MANA","UNIT_RAGE","UNIT_ENERGY","UNIT_DISPLAYPOWER",
            "UNIT_AURA","UNIT_COMBAT","UNIT_PET","PLAYER_TARGET_CHANGED","RAID_TARGET_UPDATE"}) do driver:RegisterEvent(e) end
        driver:RegisterEvent("PARTY_LEADER_CHANGED")
        driver:RegisterEvent("PARTY_LOOT_METHOD_CHANGED")
        pcall(driver.RegisterEvent,driver,"UNIT_AURASTATE")
        driver:SetScript("OnEvent",function()
            if event=="PARTY_LEADER_CHANGED" or event=="PARTY_LOOT_METHOD_CHANGED" or event=="UNIT_PET"
                or event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBERS_CHANGED" or event=="PLAYER_ENTERING_WORLD"
                or (event=="UNIT_NAME_UPDATE" and arg1 and (arg1=="pet" or string.find(arg1,"^raid") or string.find(arg1,"^party"))) then
                request()
                return
            end
            if R.preview or not R.active then return end
            if event=="PLAYER_TARGET_CHANGED" or event=="RAID_TARGET_UPDATE" then
                local paint=event=="PLAYER_TARGET_CHANGED" and updateTarget or updateMark
                for _,b in pairs(R.units) do
                    if R:Valid(b) then paint(b) end
                end
                return
            end
            if event=="UNIT_AURA" or event=="UNIT_AURASTATE" then
                if not arg1 then
                    for _,cell in pairs(R.units) do R.dirty[cell],cell.auraCache=true,nil end
                elseif R.units[arg1] then
                    local cell=R.units[arg1]
                    R.dirty[cell],cell.auraCache=true,nil
                end
                return
            end
            local b=R.units[arg1]
            if not b then return end
            if event=="UNIT_COMBAT" then R:Combat(b,arg2,arg4,arg3)
            else R:Update(b) end
        end)
        driver:SetScript("OnUpdate",function()
            local rebuilt=layout
            if layout then
                layout=false R:Layout()
                local i=DFUI.Interaction
                if i and i.editor and i.mode==i.editor and i.editor.items and i.editor.RosterChanged then i.editor:RosterChanged() end
            end
            if not R.active or R.preview or not R.root:IsVisible() then return end
            local now=GetTime()
            if now>=nextRange then nextRange=now+.4 R:RangeThreat() end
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
            -- Fallback polling and recursive paint requests only.
            for b in pairs(R.pending) do R.pending[b]=nil R:Update(b) end
            for b in pairs(R.dirty) do R.dirty[b]=nil R:Auras(b) end
            for b,expires in pairs(R.feedback) do
                if now>=expires then b.flash:SetText("") R.feedback[b]=nil
                else b.flash:SetAlpha((expires-now)/.8) end
            end
        end)
    end)
end)
