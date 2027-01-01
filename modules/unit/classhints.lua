-- Read-only class indicators. New or imported presets must opt in through
-- the combat group. A shared preset never changes the character's class.
local K=DFUI.Presets
local H={}
K.Hints=H

-- Keys are also the labels in the installer's preview.
H.keys={
    WARRIOR={"怒气","姿态","斩杀区间"},
    PALADIN={"祝福","圣印","审判冷却","审判"},
    HUNTER={"宠物","弹药","自动射击","猎人印记"},
    ROGUE={"能量","连击点","毒药","控制"},
    PRIEST={"增益","护盾","恢复术"},
    SHAMAN={"图腾增益","武器附魔","震击"},
    MAGE={"法力","增益","变形术","法术反制"},
    WARLOCK={"宠物","灵魂碎片","持续伤害","诅咒"},
    DRUID={"形态","能量","连击点","持续治疗"},
}
local events={
    WARRIOR="UNIT_RAGE UPDATE_SHAPESHIFT_FORMS UNIT_DISPLAYPOWER UNIT_MAXHEALTH SPELLS_CHANGED",
    PALADIN="PLAYER_AURAS_CHANGED SPELL_UPDATE_COOLDOWN SPELLS_CHANGED",
    HUNTER="UNIT_PET UNIT_MAXHEALTH UNIT_INVENTORY_CHANGED BAG_UPDATE START_AUTOREPEAT_SPELL STOP_AUTOREPEAT_SPELL",
    ROGUE="UNIT_ENERGY PLAYER_COMBO_POINTS UNIT_INVENTORY_CHANGED PLAYER_AURAS_CHANGED",
    PRIEST="PLAYER_AURAS_CHANGED",
    SHAMAN="PLAYER_AURAS_CHANGED SPELL_UPDATE_COOLDOWN SPELLS_CHANGED UNIT_INVENTORY_CHANGED",
    MAGE="PLAYER_AURAS_CHANGED UNIT_MANA SPELL_UPDATE_COOLDOWN SPELLS_CHANGED",
    WARLOCK="UNIT_PET UNIT_MAXHEALTH BAG_UPDATE",
    DRUID="UPDATE_SHAPESHIFT_FORMS UNIT_ENERGY UNIT_DISPLAYPOWER PLAYER_COMBO_POINTS PLAYER_AURAS_CHANGED",
}
local spells={
    WARRIOR={inv_sword_48=true},
    MAGE={spell_frost_iceshock=true},
    PALADIN={spell_holy_righteousfury=true},
    SHAMAN={spell_nature_earthshock=true,spell_fire_flameshock=true,spell_frost_frostshock=true},
}
local function icon(path)
    if type(path)~="string" then return "" end
    return string.lower((string.gsub(path,"^.*[\\/]","")))
end
local function book(class)
    local wanted=spells[class]
    if not wanted or not GetNumSpellTabs or not GetSpellTexture or not GetSpellTabInfo then return end
    local matches={}
    for i=1,GetNumSpellTabs() or 0 do
        local _,_,start,count=GetSpellTabInfo(i)
        if not start or not count then return end
        for n=start+1,start+count do
            local token=icon(GetSpellTexture(n,BOOKTYPE_SPELL))
            if wanted[token] then matches[token]=n end
        end
    end
    -- Prefer Earth Shock. The elemental shocks normally share a cooldown.
    return matches.spell_nature_earthshock or matches.spell_fire_flameshock or matches.spell_frost_frostshock
        or matches.inv_sword_48 or matches.spell_frost_iceshock or matches.spell_holy_righteousfury
end
local function cooldown(slot)
    if not slot or not GetSpellCooldown then return end
    local start,seconds,enabled=GetSpellCooldown(slot,BOOKTYPE_SPELL)
    if enabled==0 or not start or not seconds or start<0 or seconds<0 then return end
    local remaining=start+seconds-GetTime()
    if start>0 and remaining>0 then return math.ceil(remaining),true end
    return 0
end
local function alive(unit)
    return UnitExists(unit) and not UnitIsDeadOrGhost(unit)
end
local function percent(unit)
    local n,max=UnitHealth(unit),UnitHealthMax(unit)
    if n and max and max>0 and n>0 then return 100*n/max end
end
local function ammo()
    if not GetInventorySlotInfo or not GetInventoryItemCount then return end
    local slot=GetInventorySlotInfo("AmmoSlot")
    if not slot then return end
    local n=GetInventoryItemCount("player",slot)
    if n and n>=0 then return n end
end
local function shards()
    if not GetContainerNumSlots or not GetContainerItemInfo or not GetContainerItemLink then return end
    local sum=0
    for _,bag in ipairs(DFUI.Inventory.bags) do
        local count=GetContainerNumSlots(bag)
        if not count or (bag==0 and count<=0) then return end
        for i=1,count do
            local texture,amount=GetContainerItemInfo(bag,i)
            if texture then
                local id=DFUI.Inventory:ItemId(GetContainerItemLink(bag,i))
                if not id then return end
                if id=="6265" then
                    if not amount or amount<1 then return end
                    sum=sum+amount
                end
            end
        end
    end
    return sum
end
local function form()
    if not GetNumShapeshiftForms or not GetShapeshiftFormInfo then return end
    for i=1,GetNumShapeshiftForms() or 0 do
        local _,name,active=GetShapeshiftFormInfo(i)
        if active and active~=0 then return name end
    end
end
local function imbues()
    if not GetWeaponEnchantInfo then return end
    local mh,_,_,oh=GetWeaponEnchantInfo()
    return (mh and mh~=0 and 1 or 0)+(oh and oh~=0 and 1 or 0)
end
local function matches(name,word)
    if string.find(string.lower(name),string.lower(word),1,true) then return true end
    -- Lua 5.0's bytewise lower() does not fold Cyrillic.
    if GetLocale()=="ruRU" and word==K.L("毒药") then
        return string.find(name,"яд",1,true) or string.find(name,"отрав",1,true) or string.find(name,"Отрав",1,true)
    end
end
local function poisons()
    if not GetWeaponEnchantInfo then return end
    local mh,_,_,oh=GetWeaponEnchantInfo()
    local n=0
    for slot=16,17 do
        if (slot==16 and mh and mh~=0) or (slot==17 and oh and oh~=0) then
            local tip=DFUI_Libs.libtipscan:GetScanner("classPoison")
            tip:SetInventoryItem("player",slot)
            if tip:NumLines()<2 then return end
            for i=2,tip:NumLines() do
                local line=tip:GetLine(i)
                if line and matches(line,K.L("毒药")) then n=n+1 break end
            end
        end
    end
    return n
end
local function pet()
    if not alive("pet") then return end
    local hp=percent("pet")
    if hp then return math.ceil(hp).."%" end
end
local function count(unit,read,set)
    if not read or not unit then return end
    local n=0
    for i=1,32 do
        local path=read(unit,i)
        if not path then break end
        local key=icon(path)
        if set[key] then
            -- Rend shares Gouge's artwork. Never classify it as control.
            if key=="ability_gouge" then
                local tip=DFUI_Libs.libtipscan:GetScanner("classHint")
                tip:SetUnitDebuff(unit,i)
                local name=tip:GetLine(1)
                if not name then return end
                if name==DFUI_Libs.plateData.dyndebuffs.Gouge or name=="Gouge" then n=n+1 end
            else n=n+1 end
        end
    end
    return n
end
local control={ability_rogue_kidneyshot=true,ability_cheapshot=true,ability_gouge=true,spell_shadow_mindsteal=true,ability_sap=true}
local sheep={spell_nature_polymorph=true,spell_nature_polymorph_cow=true,spell_magic_polymorphpig=true,ability_hunter_pet_turtle=true}
local dots={spell_shadow_abominationexplosion=true,spell_fire_immolation=true,spell_shadow_requiem=true,
    spell_shadow_curseofsargeras=true,spell_shadow_auraofdarkness=true}
local hot={spell_nature_rejuvenation=true,spell_nature_resistnature=true}
local function priestBuffs(unit,set)
    if not UnitBuff or not unit then return end
    local total,shield,renew=0,0,0
    for i=1,32 do
        local path=UnitBuff(unit,i)
        if not path then break end
        local key=icon(path)
        if set[key] then total=total+1 end
        if key=="spell_holy_powerwordshield" then shield=shield+1 end
        if key=="spell_holy_renew" then renew=renew+1 end
    end
    return total,shield,renew
end
local mark={ability_hunter_snipershot=true}
-- Some blessings and seals share artwork. Use the actual localized aura
-- name instead of guessing from its icon. A missing tooltip means unknown.
local function family(unit,harmful,word,other)
    if not unit then return end
    local read=harmful and UnitDebuff or UnitBuff
    if not read then return end
    local tip,n,m=DFUI_Libs.libtipscan:GetScanner("classHint"),0,0
    for i=1,32 do
        if not read(unit,i) then break end
        tip:ClearLines()
        if harmful then tip:SetUnitDebuff(unit,i) else tip:SetUnitBuff(unit,i) end
        local name=tip:GetLine(1)
        if not name or name=="" then return end
        if matches(name,word) then n=n+1 end
        if other and matches(name,other) then m=m+1 end
    end
    return n,m
end
local function buffs(c)
    local set={}
    local paths=c=="SHAMAN" and DFUI_Libs.plateData.totems or DFUI_Libs.raidBuffs[c]
    for _,path in pairs(paths or {}) do set[icon(path)]=true end
    return set
end

function H:Update(ev,unit)
    local a,c=self.values,self.class
    if ev=="PLAYER_LEAVING_WORLD" or ev=="PLAYER_DEAD" or UnitIsDeadOrGhost("player") then
        self.frame:SetScript("OnUpdate",nil)
        self.repeatShot=nil
        self.frame:Hide()
        return
    end
    if ev=="UNIT_HEALTH" and unit=="player" and self.frame:IsShown() then return end
    if string.find(ev,"^UNIT_") and unit~="player" and unit~="target" and unit~="pet" then return end
    local all=not self.frame:IsShown() or ev=="PLAYER_ENTERING_WORLD" or ev=="PLAYER_ALIVE" or ev=="PLAYER_UNGHOST"
    if ev=="PLAYER_ENTERING_WORLD" then self.repeatShot=nil end
    local live=alive("target")
    local enemy=live and UnitCanAttack("player","target") and "target" or nil
    local friend=live and UnitCanAssist("player","target") and "target" or "player"
    local target=all or ev=="PLAYER_TARGET_CHANGED" or self.enemy~=enemy or self.friend~=friend
    self.enemy,self.friend=enemy,friend
    local aura=all or ev=="PLAYER_AURAS_CHANGED" or ev=="UNIT_AURA" and unit=="player"
    local changed=target or ev=="UNIT_AURA" and unit=="target"
    local player=all or ev=="UNIT_DISPLAYPOWER" or ev=="UPDATE_SHAPESHIFT_FORMS"
    local equipment=all or ev=="UNIT_INVENTORY_CHANGED" and unit=="player"
    if spells[c] and (all or ev=="SPELLS_CHANGED") then self.slot=book(c) end
    if c=="WARRIOR" then
        a[1]=UnitMana("player")
        if player then a[2]=form() end
        local hp=enemy and percent(enemy)
        a[3]=nil
        if self.slot and hp and hp<=20 then a[3]="≤20%" end
    elseif c=="PALADIN" then
        if aura then
            a[1],a[2]=family("player",false,K.L("祝福"),K.L("圣印"))
        end
        if changed then a[4]=family(enemy,true,K.L("审判")) end
    elseif c=="HUNTER" then
        if ev=="START_AUTOREPEAT_SPELL" then self.repeatShot=true end
        if ev=="STOP_AUTOREPEAT_SPELL" then self.repeatShot=false end
        a[1]=pet()
        if equipment or ev=="BAG_UPDATE" then a[2]=ammo() end
        a[3]=self.repeatShot
        if changed then a[4]=count(enemy,UnitDebuff,mark) end
    elseif c=="ROGUE" then
        a[1]=UnitMana("player")
        a[2]=enemy and GetComboPoints("target") or nil
        if equipment or aura then a[3]=poisons() end
        if changed then a[4]=count(enemy,UnitDebuff,control) end
    elseif c=="PRIEST" then
        if aura or changed then
            a[1],a[2],a[3]=priestBuffs(friend,self.buffs)
        end
    elseif c=="SHAMAN" then
        if aura then a[1]=count("player",UnitBuff,self.buffs) end
        if equipment or aura then a[2]=imbues() end
    elseif c=="MAGE" then
        a[1]=UnitMana("player")
        if aura then a[2]=count("player",UnitBuff,self.buffs) end
        if changed then a[3]=count(enemy,UnitDebuff,sheep) end
    elseif c=="WARLOCK" then
        a[1]=pet()
        if all or ev=="BAG_UPDATE" then a[2]=shards() end
        if changed then
            a[3]=count(enemy,UnitDebuff,dots)
            a[4]=family(enemy,true,K.L("诅咒"))
        end
    elseif c=="DRUID" then
        if player then a[1]=form() end
        a[2]=UnitPowerType("player")==3 and UnitMana("player") or nil
        a[3]=enemy and GetComboPoints("target") or nil
        if aura or changed then a[4]=count(friend,UnitBuff,hot) end
    end
    if self.cd and (all or ev=="SPELLS_CHANGED" or ev=="SPELL_UPDATE_COOLDOWN" or ev=="timer") then
        local value,running=cooldown(self.slot)
        a[self.cd]=value and value..K.L("秒") or nil
        self.frame:SetScript("OnUpdate",running and self.tick or nil)
    end
    self:Draw()
    if not self.frame:IsShown() then self.frame:Show() end
end
function H:Draw()
    for i,cell in ipairs(self.cells) do
        local v=self.values[i]
        if type(v)=="boolean" then v=v and K.L("开启") or K.L("关闭") end
        v=tostring(v or "–")
        if v~=cell.last then
            cell.last=v
            cell:SetText(DFUI.TruncateToWidth(v,69,cell))
            if self.class=="WARRIOR" and i==3 or (self.class=="HUNTER" and i==2 and v=="0") then
                cell:SetTextColor(unpack(DFUI.Typography.orange))
            else cell:SetTextColor(unpack(DFUI.Typography.warm)) end
        end
    end
end

function H:Start()
    if self.frame or not DFUI.profileCharacter or not PlayerFrame then return end
    local _,c=UnitClass("player")
    local selection=K:State().selection
    if not self.keys[c] or not selection or selection.classHints~=c then return end
    self.class,self.values,self.cells,self.buffs=c,{},{},buffs(c)
    self.cd=({PALADIN=3,MAGE=4,SHAMAN=3})[c]
    local f=CreateFrame("Frame","DFUI_ClassHints",PlayerFrame)
    self.frame=f
    f:SetPoint("BOTTOM",PlayerFrame,"TOP",0,3)
    f:SetWidth(74*table.getn(self.keys[c])+6)
    f:SetHeight(37)
    f:SetClampedToScreen(true)
    f:EnableMouse(false)
    DFUI.gui.SettingsSkin.Inset(f,.095)
    f:SetBackdropColor(.035,.03,.025,.78)
    for i,k in ipairs(self.keys[c]) do
        local label=DFUI.tools.CreateText(f,"note")
        local text=DFUI.tools.CreateText(f,"body")
        label:SetFont(DFUI.tools.GUIFont(),10,"")
        text:SetFont(DFUI.tools.GUIFont(),12,"OUTLINE")
        label:SetPoint("TOP",f,"TOPLEFT",40+(i-1)*74,-4)
        text:SetPoint("TOP",label,"BOTTOM",0,-2)
        label:SetText(DFUI.TruncateToWidth(K.L(k),70,label))
        label:SetTextColor(unpack(DFUI.Typography.pale))
        self.cells[i]=text
    end
    local elapsed=0
    self.tick=function()
        elapsed=elapsed+arg1
        if elapsed>=.1 then elapsed=0 H:Update("timer") end
    end
    for e in string.gfind("PLAYER_ENTERING_WORLD PLAYER_LEAVING_WORLD PLAYER_TARGET_CHANGED UNIT_AURA UNIT_HEALTH UNIT_FACTION UNIT_FLAGS PLAYER_DEAD PLAYER_ALIVE PLAYER_UNGHOST "..events[c],"%S+") do
        f:RegisterEvent(e)
    end
    f:SetScript("OnEvent",function() H:Update(event,arg1) end)
    f:Hide()
    self:Update("PLAYER_ENTERING_WORLD")
end
DFUI.Tweaks:Login(function() H:Start() end)
