-- Turtle 1.12 has no unified combat rating API. Only infer bonuses without
-- a live API. Keep equipment, active auras and talents on separate lifetimes.
local E = DFUI.Equipment
local schools={{"神圣","holy"},{"火焰","fire"},{"自然","nature"},{"冰霜","frost"},{"暗影","shadow"},{"奥术","arcane"}}
local function add(b,key,n)
    if n then b[key]=(b[key] or 0)+n end
end

local function clean(t)
    t=string.gsub(t or "","|c%x%x%x%x%x%x%x%x","")
    t=string.gsub(t,"|r","")
    return string.lower((string.gsub(t,"^%s+","")))
end

local function number(t,pattern)
    local _,_,n=string.find(t,pattern)
    return tonumber(n)
end

-- Flat points only. Do not interpret a percent multiplier as spell power.
local function points(t,pattern)
    local _,_,n,unit=string.find(t,pattern.."(%d+)(%%?)")
    if unit=="" then return tonumber(n) end
end

local function parseHit(b,t)
    local both=number(t,"物理攻击和法术击中敌人的几率提高(%d+)%%")
        or number(t,"法术和近战攻击命中目标的几率提高(%d+)%%")
        or number(t,"近战攻击和法术命中几率提高(%d+)%%")
        or number(t,"chance to hit with spells and melee attacks by (%d+)%%")
        or number(t,"chance to hit with spells and attacks by (%d+)%%")
        or number(t,"chance to hit with melee attacks and spells by (%d+)%%")
    add(b,"hit",both or number(t,"使你击中目标的几率提高(%d+)%%")
        or number(t,"^命中几率提高(%d+)%%") or number(t,"^命中率提高(%d+)%%")
        or number(t,"，击中敌人的几率提高(%d+)%%") or number(t,"攻击命中敌人的几率提高(%d+)%%")
        or number(t,"increases hit chance by (%d+)%%")
        or number(t,"chance to hit by (%d+)%%") or number(t,"^hit chance by (%d+)%%"))
    add(b,"spellHit",both or number(t,"法术击中敌人的几率提高(%d+)%%")
        or number(t,"法术击中目标的几率提高(%d+)%%") or number(t,"法术命中目标的几率提高(%d+)%%")
        or number(t,"法术命中几率提高(%d+)%%") or number(t,"法术命中率提高(%d+)%%")
        or number(t,"法术命中率增加(%d+)%%") or number(t,"chance to hit with spells by (%d+)%%")
        or number(t,"chance to hit and get a critical strike with spells by (%d+)%%")
        or number(t,"spell hit chance by (%d+)%%"))
end

local function parseEffect(b,t)
    if not string.find(t,"%d") or string.find(t,"亡灵") or string.find(t,"undead")
        or string.find(t,"受到") or string.find(t,"承受") or string.find(t,"damage taken")
        or string.find(t,"有一定几率") or string.find(t,"chance on") or string.find(t,"chance to gain") then return end
    t=string.gsub(t," is increased by "," by ")
    t=string.gsub(t," increased by "," by ")
    t=string.gsub(t," by up to "," by ")
    if string.find(t,"击中") or string.find(t,"命中") or string.find(t,"hit") then parseHit(b,t) end
    if not string.find(t,"伤害") and not string.find(t,"治疗") and not string.find(t,"damage")
        and not string.find(t,"healing") and not string.find(t,"spell power") then return end
    -- Normalize the client Spell.dbc descriptions and aura text to a common suffix.
    t=string.gsub(t,"，最多","=")
    t=string.gsub(t,"最多","")
    t=string.gsub(t,"提高","=")
    t=string.gsub(t,"增加","=")
    local shared=points(t,"伤害和治疗效果=") or points(t,"damage and healing done by magical spells and effects by ")
        or points(t,"spell damage and healing by ") or points(t,"magical damage and healing by ")
        or points(t,"magical damage and healing dealt by ") or points(t,"spell power by ")
    add(b,"heal",shared or points(t,"治疗效果=") or points(t,"治疗法术的效果=")
        or points(t,"治疗法术和效果所回复的生命值=") or points(t,"healing done by spells and effects by ")
        or points(t,"healing done by magical spells and effects by ") or points(t,"healing done by magical spells by ")
        or points(t,"healing done by ") or points(t,"healing by ") or points(t,"healing spells by ")
        or points(t,"healing dealt by ") or points(t,"healing bonus by "))
    if shared then add(b,"power",shared) return end
    if not string.find(t,"伤害") and not string.find(t,"damage") then return end
    local schoolDamage=points(t,"伤害=") or points(t,"伤害能力=") or points(t,"damage dealt by spells and abilities by ")
        or points(t,"damage by ") or points(t,"spells and effects by ") or points(t,"spells and attacks by ")
        or points(t,"damage dealt by ") or points(t,"damage done by ")
    if schoolDamage then
        local found=false
        for _,school in ipairs(schools) do
            local cn,en=school[1],school[2]
            if string.find(t,cn.."法术") or string.find(t,cn.."系法术") or string.find(t,cn.."伤害")
                or string.find(t,cn.."、") or string.find(t,cn.."和冰霜法术")
                or string.find(t,en.." spell") or string.find(t,en.." damage") or string.find(t,en..",") then
                add(b,en,schoolDamage)
                found=true
            end
        end
        if found then return end
    end
    add(b,"power",points(t,"法术伤害=") or points(t,"法术伤害效果=") or points(t,"法术所造成的伤害=")
        or points(t,"法术造成的伤害=") or points(t,"法术和魔法效果所造成的伤害=") or points(t,"法术和效果造成的伤害=")
        or points(t,"魔法伤害=") or points(t,"spell damage by ") or points(t,"magical damage dealt by spells and abilities by ")
        or points(t,"magical damage dealt by ") or points(t,"damage done by magical spells and effects by ")
        or points(t,"magical damage by ") or points(t,"damage done by spells and effects by "))
end

-- Short enchant/random suffix lines have no Equip: prefix. Values for oils
-- come from SpellItemEnchantment 2623/2626-2629 and their linked spells.
local oils={["初级巫师之油"]=8,["次级巫师之油"]=16,["巫师之油"]=24,["卓越巫师之油"]=36,
    ["minor wizard oil"]=8,["lesser wizard oil"]=16,["wizard oil"]=24,["brilliant wizard oil"]=36}
local function parseExtra(b,t)
    local _,_,name=string.find(t,"^(.-)%s*%(")
    if not name then _,_,name=string.find(t,"^(.-)%s*（") end
    name=name or t
    local oil=oils[name]
    if oil then add(b,"power",oil) add(b,"heal",oil) return end
    if name=="卓越法力之油" or name=="brilliant mana oil" then add(b,"heal",25) return end
    if not string.find(t,"%+") or string.find(t,"亡灵") or string.find(t,"undead") then return end
    t=string.gsub(t,"^提高","")
    t=string.gsub(t,"^%+(%d+%%?)%s*([^/]+)","%2 +%1")
    for part in string.gfind(t,"[^/]+") do
        local _,_,stat,n,pct=string.find(part,"^%s*(.-)%s*%+(%d+)(%%?)")
        if stat and pct=="%" then
            if stat=="命中" or stat=="hit" then add(b,"hit",tonumber(n))
            elseif stat=="法术命中" or stat=="spell hit" then add(b,"spellHit",tonumber(n)) end
        elseif stat then
            n=tonumber(n)
            if stat=="法术伤害" or stat=="法术治疗和伤害" or stat=="治疗和法术伤害"
                or stat=="法术伤害和治疗" or stat=="伤害和治疗法术" or stat=="spell damage"
                or stat=="spell power" or stat=="healing and spell damage" or stat=="spell damage and healing"
                or stat=="damage and healing spells" then
                add(b,"power",n) add(b,"heal",n)
            elseif stat=="治疗" or stat=="治疗效果" or stat=="治疗法术" or stat=="healing" or stat=="healing spells" then
                add(b,"heal",n)
            else
                for _,school in ipairs(schools) do
                    local cn,en=school[1],school[2]
                    if stat==cn.."法术伤害" or stat==cn.."伤害" or stat==cn.."效果"
                        or stat==en.." spell damage" or stat==en.." damage" then add(b,en,n) end
                end
            end
        end
    end
end

local function bonuses()
    local tip=DFUI_Libs.libtipscan:GetScanner("Character")
    local b={extra={},sets={},pending=false}
    local seen={}
    for id=1,19 do
        local link=GetInventoryItemLink("player",id)
        if link then
            tip:SetInventoryItem("player",id)
            local lines=tip:NumLines()
            if lines<2 or not tip:GetLine(1) then b.pending=true end
            local inSet,firstCopy
            local extra,printed={},{}
            for line=2,lines do
                local t,right=tip:GetLine(line)
                if not t and not right then b.pending=true end
                t=clean(t)
                if string.find(t,"（%d+/%d+）") or string.find(t,"%(%d+/%d+%)") then
                    inSet,firstCopy=true,not seen[t]
                    seen[t]=true
                elseif inSet then
                    -- Inactive rows start with "(N) Set:", active rows with "Set:".
                    if firstCopy and (string.find(t,"^套装：") or string.find(t,"^set:")) then
                        parseEffect(b.sets,t)
                    end
                elseif string.find(t,"^装备：") or string.find(t,"^equip:") then
                    parseEffect(b,t)
                elseif string.find(t,"%+") or string.find(t,"之油") or string.find(t," oil") then
                    local part={}
                    parseExtra(part,t)
                    for k,v in pairs(part) do
                        add(extra,k,v)
                        printed[k..v]=true
                    end
                end
            end
            -- A permanent enchant can appear both in the link and on its own
            -- tooltip line. Only fill missing values, preserving temporary oils.
            local effect=DFUI.ItemInfo:Effect(link)
            if effect then
                local fallback={}
                parseExtra(fallback,clean(effect))
                for k,v in pairs(fallback) do if not printed[k..v] then add(extra,k,v) end end
            end
            for k,v in pairs(extra) do add(b.extra,k,v) end
        elseif GetInventoryItemTexture("player",id) or (GetInventoryItemQuality and GetInventoryItemQuality("player",id)) then
            b.pending=true
        end
    end
    return b
end

local function auras()
    local b={}
    local tip=DFUI_Libs.libtipscan:GetScanner("Character")
    for slot=0,31 do
        local index=GetPlayerBuff(slot,"HELPFUL")
        if not index or index<0 then break end
        tip:SetPlayerBuff(index)
        for line=2,tip:NumLines() do
            parseEffect(b,clean(tip:GetLine(line)))
        end
    end
    return b
end

-- Turtle Talent.dbc ranks. Resolve by name, not a talent's position in a tree.
local function talents()
    local b={}
    local _,class=UnitClass("player")
    for tab=1,GetNumTalentTabs() do
        for i=1,GetNumTalents(tab) do
            local name,_,_,_,rank=GetTalentInfo(tab,i)
            if rank and rank>0 then
                if name=="精神指引" or name=="Spiritual Guidance" then b.guidance=5*rank
                elseif name=="精确" or name=="Precision" then
                    add(b,"hit",rank)
                    if class=="PALADIN" then add(b,"spellHit",rank) end
                elseif name=="武器平衡" or name=="Natural Weapons" or name=="元素浩劫" or name=="Elemental Devastation" then
                    add(b,"hit",rank) add(b,"spellHit",rank)
                elseif name=="稳固" or name=="Surefooted" then add(b,"hit",rank)
                elseif name=="元素精准" or name=="Elemental Precision" then b.fireHit=2*rank b.frostHit=2*rank
                elseif name=="奥术集中" or name=="Arcane Focus" then b.arcaneHit=2*rank
                elseif name=="穿透之光" or name=="Piercing Light" then b.holyHit=2*rank
                elseif name=="暗影集中" or name=="Shadow Focus" then b.shadowHit=2*rank
                elseif name=="镇压" or name=="Suppression" then b.afflictionHit=2*rank end
            end
        end
    end
    return b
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
    self.statAuras=self.statAuras or auras()
    self.statTalents=self.statTalents or talents()
    local b,a,t=self.bonuses,self.statAuras,self.statTalents
    local guidance=0
    if t.guidance then
        local _,spirit=UnitStat("player",5)
        guidance=math.floor(spirit*t.guidance/100)
    end
    local function bonus(label,key,suffix,detail)
        if b.pending then
            row(label,"—","部分装备说明尚未取得，暂时无法汇总。")
            return
        end
        local gear,extra,sets,active=b[key] or 0,b.extra[key] or 0,b.sets[key] or 0,a[key] or 0
        local talent=t[key] or 0
        if key=="power" or key=="heal" then talent=talent+guidance end
        local value=gear+extra+sets+active+talent
        local tip=string.format("装备 %d   附魔及额外属性 %d   套装 %d\n增益 %d   天赋 %d",gear,extra,sets,active,talent)
        row(label,suffix and (value..suffix) or value,tip..(detail or "").."\n仅汇总已识别的固定加成。")
        return value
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
    bonus("近战命中","hit","%")
    if GetInventoryItemTexture("player",18) and not UnitHasRelicSlot("player") then
        group("ranged","远程")
        local rs,rl,rh=UnitRangedDamage("player")
        damage("远程伤害",rl,rh,rs)
        row("远程技能",total(UnitRangedAttack("player")))
        row("远程攻击强度",total(UnitRangedAttackPower("player")))
    end
    group("spell","法术")
    local hitDetail=""
    for _,school in ipairs(schools) do
        local hit=t[school[2].."Hit"]
        if hit then hitDetail=hitDetail.."\n"..school[1].."法术额外降低抵抗几率 "..hit.."%" end
    end
    if t.afflictionHit then hitDetail=hitDetail.."\n痛苦法术额外降低抵抗几率 "..t.afflictionHit.."%" end
    bonus("法术命中","spellHit","%",hitDetail)
    local power=bonus("通用法伤","power")
    if power then
        for _,school in ipairs(schools) do
            local key=school[2]
            local gear,extra,sets,active=b[key] or 0,b.extra[key] or 0,b.sets[key] or 0,a[key] or 0
            local schoolPower=gear+extra+sets+active
            if schoolPower>0 then
                row(school[1].."法伤",power+schoolPower,string.format(
                    "通用法伤 %d + %s专属 %d\n专属来源  装备 %d   附魔及额外属性 %d   套装 %d   增益 %d",
                    power,school[1],schoolPower,gear,extra,sets,active))
            end
        end
    end
    bonus("治疗加成","heal")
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
