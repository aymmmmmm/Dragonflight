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
for _,path in ipairs(DFUI_Libs.raidBuffs[class] or {}) do buffs[path]=true end
local function tex(b,w,h,x,y)
    local t=b:CreateTexture(nil,"OVERLAY")
    t:SetWidth(w) t:SetHeight(h)
    t:SetPoint("TOPLEFT",b,"TOPLEFT",x,y)
    t:Hide()
    return t
end

function R:Indicators(b)
    b.mark=tex(b,11,11,1,0)
    b.dispels={}
    for _,allowed in pairs(rules) do
        if allowed[class] then
            local index=table.getn(b.dispels)+1
            b.dispels[index]=tex(b,5,8,(index-1)*6,-2)
        end
    end
    b.dispel=b.dispels[1]
    b.threat=tex(b,5,5,0,0)
    b.threat:ClearAllPoints()
    b.threat:SetPoint("TOPRIGHT",b,"TOPRIGHT",-1,-1)
    b.threat:SetTexture(1,.1,.08,1)
    b.flash=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.flash:SetPoint("CENTER",b,"CENTER",0,1)
    b.incoming=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.incoming:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,0)
    b.incoming:SetTextColor(.45,1,.48)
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
        entry={icon=icon,name=string.lower(name)}
        cache[index]=entry
    end
    markMatches(hits,R.watch.names[entry.name])
end
local function showRules(b,hits)
    if not hits then
        b.auraCache=nil
        if b.dots then for _,dot in pairs(b.dots) do dot:Hide() end end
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
            dot:Show()
        elseif dot then dot:Hide() end
    end
end
function R:Clear(b)
    showRules(b)
    b.status=nil
    self.feedback[b]=nil
    b.flash:SetText("")
    b.incoming:SetText("")
    if b.hp.predict then b.hp:SetPrediction(0) end
    b.threat:Hide() b.mark:Hide()
    for _,indicator in ipairs(b.dispels) do indicator:Hide() end
    for i=1,6 do b.buffs[i]:Hide() end
end
function R:Auras(b)
    local u=b.unit
    local n,shown=0,0
    local hits,names
    if u and self:Valid(b) and UnitIsConnected(u) and not UnitIsDeadOrGhost(u) then
        if self.watch and (not UnitIsVisible or UnitIsVisible(u)) then
            hits={}
            names=next(self.watch.names)
            if names then b.auraCache=b.auraCache or {} end
        end
        local dispel=N:On(54) and b.dispels[1]
        if dispel or hits then
            local seen={}
            for i=1,16 do
                local icon,_,typ=UnitDebuff(u,i)
                if not icon then break end
                if hits then markMatches(hits,self.watch.types[typ]) end
                if names then readAura(b,hits,-i,icon) end
                if dispel and rules[typ] and rules[typ][class] and not seen[typ] then
                    seen[typ]=true
                    shown=shown+1
                    b.dispels[shown]:SetTexture(unpack(colors[typ]))
                    b.dispels[shown]:Show()
                    if not hits and not b.dispels[shown+1] then break end
                end
            end
        end
        local whitelist=N:On(55) and next(buffs)
        if whitelist or names then
            -- Keep UnitBuff order. Distinct auras may use the same icon.
            for i=1,32 do
                local path=UnitBuff(u,i)
                if not path then break end
                if names then readAura(b,hits,i,path) end
                if whitelist and n<6 and buffs[string.lower(path)] then
                    n=n+1
                    b.buffs[n]:SetTexture(path)
                    b.buffs[n]:Show()
                    if n==6 and not names then break end
                end
            end
        end
    end
    showRules(b,hits)
    -- Keep simultaneous dispels visible even with raid marks and local buff icons.
    local left=b.mark:IsShown() and 12 or 0
    local start=math.max(2,left+shown*6)
    -- 给右上角仇恨提示留位。拥挤时分两行，紧凑模式下也保留六个正方形图标。
    local room=math.max(12,b:GetWidth()-start-6)
    local cols=n>0 and n or 6
    local step=math.min(8,math.floor(room/cols))
    if step<5 then
        cols=math.ceil(cols/2)
        step=math.min(5,math.floor(room/cols))
    end
    if b.iconLeft~=left or b.iconStart~=start or b.iconStep~=step or b.iconCols~=cols then
        b.iconLeft,b.iconStart,b.iconStep,b.iconCols=left,start,step,cols
        for i,icon in ipairs(b.dispels) do
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT",b.front or b,"TOPLEFT",left+(i-1)*6,-2)
        end
        for i,icon in ipairs(b.buffs) do
            icon:ClearAllPoints()
            local col,row=math.mod(i-1,cols),math.floor((i-1)/cols)
            icon:SetPoint("TOPLEFT",b.front or b,"TOPLEFT",start+col*step,-1-row*step)
            icon:SetWidth(math.min(7,step))
            icon:SetHeight(math.min(7,step))
        end
    end
    for i=shown+1,table.getn(b.dispels) do b.dispels[i]:Hide() end
    for i=n+1,6 do b.buffs[i]:Hide() end
end
local avoided=GetLocale()=="zhCN"
    and {MISS="未命中",DODGE="躲闪",PARRY="招架",BLOCK="格挡",RESIST="抵抗",IMMUNE="免疫",ABSORB="吸收",EVADE="闪避"}
    or {MISS="Miss",DODGE="Dodge",PARRY="Parry",BLOCK="Block",RESIST="Resist",IMMUNE="Immune",ABSORB="Absorb",EVADE="Evade"}
function R:Combat(b,kind,amount,flag)
    if not N:On(53) or not self:Valid(b) then return end
    if amount and amount>0 then
        local heal=kind=="HEAL"
        b.flash:SetText((heal and "+" or "-")..amount)
        b.flash:SetTextColor(heal and .3 or 1,heal and 1 or .25,.25)
    else
        local label=avoided[kind] or avoided[flag]
        if not label then return end
        b.flash:SetText(label)
        b.flash:SetTextColor(1,1,1)
    end
    b.flash:SetAlpha(1)
    self.feedback[b]=GetTime()+.8
end
function R:RangeAlpha(u)
    if UnitIsUnit(u,"player") then return 1,"near" end
    if UnitIsVisible and not UnitIsVisible(u) then return .88,"unknown" end
    if SUPERWOW_VERSION and UnitPosition then
        local x,y,z=UnitPosition("player")
        local a,b,c=UnitPosition(u)
        if x and y and z and a and b and c then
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
    if name and UnitIsPlayer(victim) then targets[name]=true end
end
function R:RangeThreat()
    local targets={}
    if N:On(56) then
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
    for unit,b in pairs(self.units) do
        if self:Valid(b) and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) then
            local alpha,state=self:RangeAlpha(unit)
            b.rangeState=state
            b:SetAlpha(alpha)
            if targets[b.member] then b.threat:Show() else b.threat:Hide() end
        else b.rangeState=nil b.threat:Hide() b:SetAlpha(1) end
    end
end
function R:StylePrediction(color,alpha)
    for _,b in ipairs(self.cells) do
        if b.hp.predict then
            b.hp:SetPredictionColor(color[1],color[2],color[3],alpha)
            b.hp:SetPredictionOverheal(DFUI.tempDB.HealPredict.predictOverheal)
        end
    end
end
function R:Predict(lib,ensure)
    if not self.active or self.preview then return end
    local mode=DFUI.tempDB.Raid.healDisplay
    for u,b in pairs(self.units) do
        local amount,res=0,false
        if N:On(57) and self:Valid(b) and UnitIsConnected(u) then
            if UnitIsDeadOrGhost(u) then res=lib:UnitHasIncomingResurrection(u)
            else amount=lib:UnitGetIncomingHeals(u) end
        end
        local barAmount=mode=="仅数字" and 0 or amount
        if barAmount>0 then ensure(b.hp) end
        if b.hp.predict then b.hp:SetPrediction(barAmount) end
        b.incoming:SetText(res and "复活中" or mode~="仅条" and amount>0 and "+"..math.floor(amount) or "")
    end
end
