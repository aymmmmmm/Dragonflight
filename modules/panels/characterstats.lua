-- Turtle 1.12 has no unified combat rating API. Keep tooltip-derived equipment
-- bonuses separate from live values, and never add repeated set descriptions.
local E = DFUI.Equipment
local function amount(text,cn,en)
    local _,_,v=string.find(text,cn)
    if not v then _,_,v=string.find(text,en) end
    return tonumber(v) or 0
end

local function bonuses()
    local tip=DFUI_Libs.libtipscan:GetScanner("Character")
    local hit,spellHit,power,heal=0,0,0,0
    local pending=false
    for id=1,19 do
        if GetInventoryItemLink("player",id) then
            tip:SetInventoryItem("player",id)
            local lines=tip:NumLines()
            if lines<2 or not tip:GetLine(1) then pending=true end
            for line=2,lines do
                local t,right=tip:GetLine(line)
                if not t and not right then pending=true end
                t=t or ""
                if string.find(t,"%(%d+/%d+%)") then break end
                if string.find(t,"^装备：") or string.find(t,"^Equip:") then
                    hit=hit+amount(t,"使你击中目标的几率提高(%d+)%%","chance to hit by (%d+)%%")
                    spellHit=spellHit+amount(t,"法术击中敌人的几率提高(%d+)%%","chance to hit with spells by (%d+)%%")
                    power=power+amount(t,"伤害和治疗效果，最多(%d+)点","damage and healing done by magical spells and effects by up to (%d+)")
                    heal=heal+amount(t,"造成的治疗效果，最多(%d+)点","healing done by spells and effects by up to (%d+)")
                end
            end
        elseif GetInventoryItemTexture("player",id) or (GetInventoryItemQuality and GetInventoryItemQuality("player",id)) then
            pending=true
        end
    end
    return {hit,spellHit,power,power+heal,pending=pending}
end

local function crit()
    if not BOOKTYPE_SPELL then return end
    for i=1,80 do
        local name=GetSpellName(i,BOOKTYPE_SPELL)
        if not name then break end
        if name=="攻击" or name=="Attack" then
            local tip=DFUI_Libs.libtipscan:GetScanner("Character")
            tip:SetSpell(i,BOOKTYPE_SPELL)
            local _,_,value=string.find(tip:GetLine(2) or "","(%d+%.?%d*)%%")
            return value
        end
    end
end

local function total(base,pos,neg)
    return (base or 0)+(pos or 0)+(neg or 0)
end

local function percent(value)
    return string.format("%.2f%%",value)
end

local function buff(value,pos,neg)
    if neg and neg<0 then return "|cffff5555"..value.."|r" end
    if pos and pos>0 then return "|cff65ff79"..value.."|r" end
    return value
end

local powerNames={[0]="法力值","怒气","集中值","能量"}
local statNames={"力量","敏捷","耐力","智力","精神"}
local resistNames={"火焰","自然","冰霜","暗影","奥术"}
local equipTip="仅统计装备说明中可识别的常驻加成。未计入天赋、附魔、套装、特定法术系和临时效果。"

function E:Stats()
    local rows={}
    local collapsed=self.db.statGroups or {}
    local hidden=false
    local function row(label,value,detail)
        local d={label=label,value=value,detail=detail}
        if not hidden then table.insert(rows,d) end
        return d
    end
    local function group(key,label)
        hidden=false
        local heading=row(label)
        heading.group=key
        hidden=collapsed[key]
        heading.closed=hidden
    end
    local function damage(name,low,high,speed)
        if high and high>0 and speed and speed>0 then
            row(name,math.max(1,math.floor(low)).." - "..math.ceil(high),
                string.format("攻击速度 %.2f 秒\n每秒伤害 %.1f",speed,(low+high)/2/speed))
        end
    end
    local gear=DFUI.ItemInfo.player
    if gear and DFUI.ItemInfo:Enabled() and gear.total>0 then
        group("itemLevel","装等")
        local level=row("平均装等",DFUI.ItemInfo:LevelText(gear),
            string.format("已识别 %d / %d 件。按已知装等取平均，不计衬衫、战袍与弹药。",gear.count,gear.total))
        level.gear=gear
        row("权重评分",gear.score or "—",gear.score
            and "根据已穿戴装备的等级和品质计算，权重随装备部位和职业而变化。"
            or "部分装备信息尚未获取，暂时无法计算评分。")
    end
    group("general","综合")
    row("生命值",UnitHealthMax("player"),"最大生命值")
    local maxPower=UnitManaMax("player")
    if maxPower>0 then row(powerNames[UnitPowerType("player")] or "能量",maxPower,"当前形态的资源上限") end
    group("primary","主属性")
    for i,name in ipairs(statNames) do
        local _,effective,pos,neg=UnitStat("player",i)
        local f=_G["CharacterStatFrame"..i]
        row(name,buff(effective,pos,neg),f and f.tooltip)
    end
    self.bonuses=self.bonuses or bonuses()
    local b=self.bonuses
    local function bonus(label,index,suffix)
        if b.pending then
            row(label,"—","部分装备说明尚未取得，暂时无法汇总。")
        else
            local value=b[index]
            row(label,suffix and (value..suffix) or value,equipTip)
        end
    end
    group("melee","近战")
    local speed,offSpeed=UnitAttackSpeed("player")
    local low,high,offLow,offHigh=UnitDamage("player")
    damage("主手伤害",low,high,speed)
    damage("副手伤害",offLow,offHigh,offSpeed)
    local skill,mod=UnitAttackBothHands("player")
    row("近战技能",total(skill,mod))
    row("攻击强度",total(UnitAttackPower("player")))
    local chance=crit()
    if chance then row("近战暴击",chance.."%","取自法术书中的普通攻击提示。") end
    bonus("装备命中",1,"%")
    if GetInventoryItemTexture("player",18) and not UnitHasRelicSlot("player") then
        group("ranged","远程")
        local rs,rl,rh=UnitRangedDamage("player")
        damage("远程伤害",rl,rh,rs)
        row("远程技能",total(UnitRangedAttack("player")))
        row("远程攻击强度",total(UnitRangedAttackPower("player")))
    end
    group("spell","法术")
    bonus("装备法术命中",2,"%")
    bonus("装备法伤",3)
    bonus("装备治疗",4)
    group("defense","防御")
    local _,armor=UnitArmor("player")
    row("护甲",armor,CharacterArmorFrame and CharacterArmorFrame.tooltipSubtext)
    row("防御技能",total(UnitDefense("player")).." / "..UnitLevel("player")*5,"当前防御技能 / 本等级基础上限")
    row("躲闪",percent(GetDodgeChance()))
    row("招架",percent(GetParryChance()))
    row("格挡",percent(GetBlockChance()))
    group("resistance","魔法抗性")
    for i,name in ipairs(resistNames) do
        local base,value,pos,neg=UnitResistance("player",i+1)
        row(name.."抗性",buff(value,pos,neg),string.format("基础 %d   加成 %+d   减益 %d",base,pos,neg))
    end
    return rows
end
