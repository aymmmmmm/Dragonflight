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

-- Shared with item comparison. These are identifiable flat bonuses, not a
-- character's final spell crit chance or total mana regeneration.
local function spellCritBonus(t)
    return number(t,"法术造成致命一击的几率提高(%d+)%%") or number(t,"法术暴击几率提高(%d+)%%")
        or number(t,"法术造成致命一击的几率增加(%d+)%%") or number(t,"critical strike with spells by (%d+)%%")
end
local function manaBonus(t)
    if string.find(t,"^%+%d+ mana every 5 sec") then return number(t,"^%+(%d+)") end
    return number(t,"^每%s*5%s*秒恢复(%d+)点法力值") or number(t,"^每%s*5%s*秒回复(%d+)点法力值")
        or number(t,"^mana regen (%d+) per 5 sec") or number(t,"^(%d+) mana per 5 sec")
        or number(t,"^restores (%d+) mana per 5 sec") or number(t,"^restores (%d+) mana every 5 sec")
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

-- Creature-specific bonuses never enter a general stat or an item comparison.
local creatureTypes={{"亡灵","undead"},{"恶魔","demon"},{"野兽","beast"},{"龙类","dragonkin"},
    {"元素生物","elemental creature"},{"人型生物","humanoid"},{"巨人","giant"}}
local function specific(b,t,character)
    local matched=false
    for _,kind in ipairs(creatureTypes) do
        if string.find(t,kind[1]) or string.find(t,kind[2])
            or (kind[2]=="elemental creature" and (string.find(t,"against elemental") or string.find(t,"vs%.? elemental"))) then
            matched=true
            if character then
                local stat
                if string.find(t,"法术") or string.find(t,"spell") then stat="power"
                elseif string.find(t,"攻击强度") or string.find(t,"attack power") then
                    stat=(string.find(t,"远程") or string.find(t,"ranged")) and "rap" or "ap"
                end
                if stat~="ap" and stat~="rap" and (string.find(t,"伤害") or string.find(t,"damage")) then
                    for _,school in ipairs(schools) do
                        if string.find(t,school[1]) or string.find(t,school[2]) then stat=school[2] break end
                    end
                end
                if stat and not string.find(t,"%%") and not string.find(t,"治疗") and not string.find(t,"healing") then
                    local amount=number(t,"%+(%d+)") or number(t,"提高最多(%d+)") or number(t,"最多(%d+)")
                        or number(t,"提高(%d+)") or number(t,"by up to (%d+)") or number(t,"by (%d+)")
                    if amount then add(b,stat.."Vs"..kind[2],amount) end
                end
            end
        end
    end
    return matched
end

local function parseEffect(b,t,source)
    if not string.find(t,"%d")
        or string.find(t,"受到") or string.find(t,"承受") or string.find(t,"damage taken")
        or string.find(t,"有一定几率") or string.find(t,"chance on") or string.find(t,"chance to gain")
        or string.find(t,"有%d+%%的几率") or string.find(t,"chance to increase") then return end
    if source~="aura" and (string.find(t," for %d+ sec") or string.find(t,"持续%s*%d")) then return end
    if specific(b,t,source) then return end
    t=string.gsub(t," is increased by "," by ")
    t=string.gsub(t," increased by "," by ")
    t=string.gsub(t," by an additional "," by ")
    t=string.gsub(t," by additional "," by ")
    t=string.gsub(t," by up to "," by ")
    local manaText=string.gsub(string.gsub(t,"^套装：%s*",""),"^set:%s*","")
    manaText=string.gsub(string.gsub(manaText,"^装备：%s*",""),"^equip:%s*","")
    add(b,"mp5",manaBonus(manaText))
    local chance={}
    local chanceText=t
    if string.find(t,"with ") and string.find(t," spells") then
        -- Match the wording without losing which schools the modifier applies to.
        for _,s in ipairs(schools) do
            chanceText=string.gsub(chanceText,s[2].." and ","")
            chanceText=string.gsub(chanceText,s[2].." spells","spells")
        end
    end
    if string.find(t,"击中") or string.find(t,"命中") or string.find(t,"hit") then parseHit(chance,chanceText) end
    local spellCrit=spellCritBonus(chanceText)
    if chance.spellHit or spellCrit then
        local restricted=false
        for _,s in ipairs(schools) do
            if string.find(t,s[1].."法术") or string.find(t,s[1].."系法术") or string.find(t,s[2].." spell")
                or string.find(t,s[1].."、") or string.find(t,s[1].."和") or string.find(t,s[2].." and ") then
                restricted=true
                if source then
                    add(b,s[2].."Hit",chance.spellHit)
                    add(b,s[2].."Crit",spellCrit)
                end
            end
        end
        if not restricted then
            add(b,"spellHit",chance.spellHit)
            add(b,"spellCrit",spellCrit)
        end
    end
    add(b,"hit",chance.hit)
    if not string.find(t,"伤害") and not string.find(t,"治疗") and not string.find(t,"damage")
        and not string.find(t,"healing") and not string.find(t,"spell power") then return end
    -- Normalize the client Spell.dbc descriptions and aura text to a common suffix.
    t=string.gsub(t,"，最多","=")
    t=string.gsub(t,"最多","")
    t=string.gsub(t,"提高","=")
    t=string.gsub(t,"增加","=")
    if source=="aura" then
        local sharedPct=number(t,"法术伤害和治疗效果=(%d+)%%") or number(t,"spell damage and healing done by (%d+)%%")
        local n=sharedPct or number(t,"伤害=(%d+)%%") or number(t,"damage by (%d+)%%") or number(t,"spell damage done by (%d+)%%")
        add(b,"healPct",sharedPct or number(t,"治疗效果=(%d+)%%") or number(t,"healing done by (%d+)%%"))
        if n then
            local found=false
            for _,s in ipairs(schools) do
                if string.find(t,s[1]) or string.find(t,s[2]) then
                    add(b,s[2].."Pct",n)
                    found=true
                end
            end
            if not found and (string.find(t,"法术伤害") or string.find(t,"spell damage")) then add(b,"powerPct",n) end
        end
    end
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
        or points(t,"damage dealt by ") or points(t,"damage done by ") or points(t,"spells by ")
    if schoolDamage then
        local found=false
        for _,school in ipairs(schools) do
            local cn,en=school[1],school[2]
            if string.find(t,cn.."法术") or string.find(t,cn.."系法术") or string.find(t,cn.."伤害")
                or string.find(t,cn.."、") or string.find(t,cn.."和冰霜法术")
                or string.find(t,en.." spell") or string.find(t,en.." damage") or string.find(t,en..",")
                or string.find(t,en.." and ") or string.find(t,cn.."和") then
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
local temporary={}
local function weaponEffect(cn,en,values)
    temporary[cn],temporary[en]=values,values
end
weaponEffect("初级巫师之油","minor wizard oil",{power=8,heal=8})
weaponEffect("次级巫师之油","lesser wizard oil",{power=16,heal=16})
weaponEffect("巫师之油","wizard oil",{power=24,heal=24})
weaponEffect("卓越巫师之油","brilliant wizard oil",{power=36,heal=36,spellCrit=1})
weaponEffect("初级法力之油","minor mana oil",{mp5=4})
weaponEffect("次级法力之油","lesser mana oil",{mp5=8})
weaponEffect("卓越法力之油","brilliant mana oil",{mp5=12,heal=25})
weaponEffect("神圣磨刀石","consecrated sharpening stone",{apVsundead=100})
local function weaponBonus(t)
    local _,_,name=string.find(t,"^(.-)%s*%(")
    if not name then _,_,name=string.find(t,"^(.-)%s*（") end
    return temporary[name or t]
end
local function parseExtra(b,t,character)
    if string.find(t,"^瞄准镜") or string.find(t,"^scope ") then
        add(b,"rangedHit",number(t,"%+(%d+)%% 远程命中") or number(t,"%+(%d+)%% 命中") or number(t,"%+(%d+)%% ranged hit"))
        return
    end
    t=string.gsub(t,"，","/")
    t=string.gsub(t," and %+(%d+)%% ","/+%1%% ")
    t=string.gsub(t," and (%d+) mana per 5 sec","/%1 mana per 5 sec")
    for part in string.gfind(t,"[^/]+") do
        part=clean(part)
        add(b,"mp5",manaBonus(part))
        if specific(b,part,character) then part="" end
        part=string.gsub(part,"^提高","")
        part=string.gsub(part,"^%+(%d+%%?)%s*(.-)%s*$","%2 +%1")
        local _,_,stat,n,pct=string.find(part,"^(.-)%s*%+(%d+)(%%?)")
        if stat and pct=="%" then
            if stat=="命中" or stat=="hit" then add(b,"hit",tonumber(n))
            elseif stat=="法术命中" or stat=="spell hit" then add(b,"spellHit",tonumber(n))
            elseif stat=="法术暴击" or stat=="法术爆击" or stat=="法术致命一击" or stat=="法术致命一击率" or stat=="spell critical strike"
                or stat=="spell crit" then add(b,"spellCrit",tonumber(n)) end
        elseif stat then
            n=tonumber(n)
            if stat=="每5秒回蓝" or stat=="法力回复" or stat=="mp5" or stat=="mana regen" then add(b,"mp5",n)
            elseif stat=="法伤" then add(b,"power",n)
            elseif stat=="法术伤害" or stat=="法术治疗和伤害" or stat=="治疗和法术伤害"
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

-- The item comparison scanner uses these same bilingual rules, without
-- importing character totals, active auras or talent modifiers.
local function linkedEffects(link)
    local info=DFUI.ItemInfo
    local label,_,aliases=info:Effect(link)
    local effects={}
    if label then effects[1]={label=clean(label),aliases=aliases} end
    local property=number(link,"item:%d+:%d+:(%d+)")
    local id=info.suffixEnchants[property]
    if id then
        table.insert(effects,{label=info.enchants[id],aliases=info.enchantOriginal[id]})
    end
    return effects
end

-- Replace only one line per source. A second equal line may be an unrelated
-- bonus. Both scanners then use the same corrected text for link fallback.
local function printedEffect(effects,t)
    for _,effect in ipairs(effects) do
        local names=effect.aliases
        if names and (t==names[1] or t==names[2]) then
            effect.aliases=nil
            return effect.label
        end
    end
    return t
end

local function fillMissing(values,printed,part)
    for k,v in pairs(part) do
        local key=k..v
        if (printed[key] or 0)>0 then printed[key]=printed[key]-1
        else add(values,k,v) end
    end
end
E.itemText={clean=clean,effect=parseEffect,extra=parseExtra,mana=manaBonus,weaponBonus=weaponBonus,
    linkedEffects=linkedEffects,printedEffect=printedEffect,fillMissing=fillMissing}

local function bonuses(b,seen,first,last)
    local tip=DFUI_Libs.libtipscan:GetScanner("Character")
    b=b or {extra={},sets={},weapons={},links={},pending=false,shield=false}
    seen=seen or {}
    for id=first or 1,last or 19 do
        local link=GetInventoryItemLink("player",id)
        b.links[id]=link
        if link then
            if id==17 then
                local key=DFUI.ItemCompare.Key(link)
                local _,_,_,_,_,_,_,kind=GetItemInfo(key or link)
                if not kind or kind=="" then b.shield=nil b.pending=true
                else b.shield=kind=="INVTYPE_SHIELD" end
            elseif id==18 then
                local _,_,_,_,_,subtype=GetItemInfo(DFUI.ItemCompare.Key(link) or link)
                if subtype and subtype~="" then b.rangedType=subtype end
            end
            tip:SetInventoryItem("player",id)
            local lines=tip:NumLines()
            if lines<2 or not tip:GetLine(1) then b.pending=true end
            local effects=linkedEffects(link)
            local inSet,firstCopy,weapon
            local extra,printed={},{}
            for line=2,lines do
                local t,right=tip:GetLine(line)
                if not t and not right then b.pending=true end
                t=printedEffect(effects,clean(t))
                if string.find(t,"（%d+/%d+）") or string.find(t,"%(%d+/%d+%)") then
                    inSet,firstCopy=true,not seen[t]
                    seen[t]=true
                elseif inSet then
                    -- Inactive rows start with "(N) Set:", active rows with "Set:".
                    if firstCopy and (string.find(t,"^套装：") or string.find(t,"^set:")) then
                        parseEffect(b.sets,t,"gear")
                    end
                elseif string.find(t,"^装备：") or string.find(t,"^equip:") then
                    parseEffect(b,t,"gear")
                elseif not string.find(t,"^使用：") and not string.find(t,"^use:") and (manaBonus(t)
                    or string.find(t,"%+") or string.find(t,"之油") or string.find(t," oil")
                    or string.find(t,"磨刀石") or string.find(t,"sharpening stone")) then
                    local temp=weaponBonus(t)
                    if temp then weapon=temp
                    else
                        local part={}
                        parseExtra(part,t,true)
                        for k,v in pairs(part) do
                            add(extra,k,v)
                            add(printed,k..v,1)
                        end
                    end
                end
            end
            -- A permanent enchant can appear both in the link and on its own
            -- tooltip line. Only fill missing values, preserving temporary oils.
            for _,effect in ipairs(effects) do
                local linkedWeapon=weaponBonus(effect.label)
                if linkedWeapon then weapon=weapon or linkedWeapon
                else
                    local fallback={}
                    parseExtra(fallback,effect.label,true)
                    fillMissing(extra,printed,fallback)
                end
            end
            if weapon then
                b.weapons[weapon]=true
                for k,v in pairs(weapon) do add(b.extra,k,v) end
            end
            for k,v in pairs(extra) do add(b.extra,k,v) end
        elseif GetInventoryItemTexture("player",id) or (GetInventoryItemQuality and GetInventoryItemQuality("player",id)) then
            b.pending=true
            if id==17 then b.shield=nil end
        end
    end
    return b
end

-- Incomplete scans stay private. Never expose half a set bonus to Stats().
function E:PrepareBonuses(scan,id)
    scan.result=bonuses(scan.result,scan.seen,id,id)
    if id==19 and not scan.result.pending then self.bonuses=scan.result end
end

function E:GearMatches()
    local b=self.bonuses
    if not b or b.pending or not b.links then return false end
    for id=1,19 do
        if b.links[id]~=GetInventoryItemLink("player",id) then return false end
        if not b.links[id] and GetInventoryItemTexture("player",id) then return false end
    end
    return true
end

-- Only compare a defensive cooldown the player actually knows. The current
-- block percentage already includes active effects (StatSystem.cpp).
local shields={
    PALADIN={name="神圣之盾",en="Holy Shield",bonus=45},
    WARRIOR={name="盾牌格挡",en="Shield Block",bonus=75},
}
local function shieldSpell(name)
    if name then
        for _,spell in pairs(shields) do
            if name==spell.name or name==spell.en then return spell end
        end
    end
end

local function auras(gear)
    local b={sources={}}
    local tip=DFUI_Libs.libtipscan:GetScanner("Character")
    for slot=0,31 do
        local index=GetPlayerBuff(slot,"HELPFUL")
        if not index or index<0 then break end
        tip:SetPlayerBuff(index)
        local name=tip:GetLine(1)
        if not name or name=="" or tip:NumLines()<2 then b.pending=true end
        local weapon=weaponBonus(clean(name))
        if weapon then b.weapon=true end
        local spell=shieldSpell(name)
        if spell then b.shield=spell end
        local part={}
        for line=2,tip:NumLines() do
            local text=clean(tip:GetLine(line))
            -- Actual aura text can include both damage and healing clauses.
            -- Use its displayed amounts, never multiply again by stack count.
            text=string.gsub(text,"。","\n")
            text=string.gsub(text,"%.%s+","\n")
            text=string.gsub(text,"，最多","=")
            text=string.gsub(text,"，","\n")
            for clause in string.gfind(text,"[^\n;]+") do parseEffect(part,clean(clause),"aura") end
        end
        if weapon and gear.weapons[weapon] then
            for k in pairs(weapon) do part[k]=nil end
        end
        for key,n in pairs(part) do
            add(b,key,n)
            b.sources[key]=b.sources[key] or {}
            table.insert(b.sources[key],{name=name or "增益",value=n})
        end
    end
    return b
end

-- Turtle Talent.dbc ranks. Resolve by name, not a talent's position in a tree.
local function talents()
    local b={}
    local _,class=UnitClass("player")
    local spell=shields[class]
    if spell and BOOKTYPE_SPELL and GetSpellName then
        for i=1,512 do
            local name=GetSpellName(i,BOOKTYPE_SPELL)
            if not name then break end
            if name==spell.name or name==spell.en then b.shield=spell break end
        end
    end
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
                elseif name=="稳固" or name=="Surefooted" then
                    add(b,"hit",rank)
                    b.dualHit=rank
                elseif class=="HUNTER" and (name=="闪电反射" or name=="Lightning Reflexes") then b.agiMelee=2*rank
                elseif class=="MAGE" and (name=="火焰重击" or name=="Critical Mass") then b.fireCrit=2*rank
                elseif class=="MAGE" and (name=="奥术冲击" or name=="Arcane Impact") then b.arcaneCrit=2*rank
                elseif class=="PRIEST" and (name=="神圣专精" or name=="Holy Specialization") then b.holyCrit=rank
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
    if neg and neg<0 then return "|cffff6666"..value.."|r" end
    if pos and pos>0 then return "|cff66ff66"..value.."|r" end
    return value
end

local powerNames={[0]="法力值","怒气","集中值","能量"}
local statNames={"力量","敏捷","耐力","智力","精神"}
local resistNames={"火焰","自然","冰霜","暗影","奥术"}

-- OctoWoW, Kestrel, Weapon Skills #4. Outgoing melee vs creatures only.
-- https://octowow.st/forum/viewtopic.php?t=1222
function E:MeleeHitNeeded(skill)
    if not skill or skill<=0 then return end
    local defense=UnitLevel("player")*5
    local function needed(target)
        return math.max(0,5-(skill-target)*.2)
    end
    return needed(defense),needed(defense+15)
end

-- Keep the numbers and their display roles together. Both the floating
-- comparison and the plain-text description use these same values.
local function detailLines(entry)
    return function(label,value,tone,divider)
        table.insert(entry.analysis,{label=label,value=value,tone=tone,divider=divider})
        entry.detail=entry.detail..label.." "..value.."\n"
    end
end
local function comparison(entry,note)
    entry.analysis={note=note}
    entry.detail=note.."\n"
    return detailLines(entry)
end

-- The brief view shares the detailed view's inputs. Never parse a formatted
-- tooltip or rescan items when a modifier key changes.
local function compact(entry,tag)
    local lines={tag=tag}
    entry.summary=lines
    return function(label,value,tone,divider,middle,midTone,leftTone)
        table.insert(lines,{label=label,value=value,tone=tone,divider=divider,
            middle=middle,midTone=midTone,leftTone=leftTone})
    end
end

local function shortTarget()
    return UnitLevel("player")==60 and "首领" or "高三级"
end

local function decimal(n,format)
    local s=string.format(format or "%.2f",n)
    return (string.gsub(string.gsub(s,"0+$",""),"%.$",""))
end

local function pct(n)
    return decimal(n).."%"
end

-- Keep both fractional digits when the result isn't a whole percentage.
local function chance(n)
    return (string.gsub(percent(n),"%.00%%$","%%"))
end

local function activeDetails(entry,a,key,suffix)
    local names=a.sources[key]
    if not names then return end
    local line=detailLines(entry)
    line("当前增益","已计入","gold",true)
    for i,source in ipairs(names) do
        if i>4 then line("其他增益",(table.getn(names)-4).." 项") break end
        line(source.name,"+"..source.value..(suffix or ""),"up")
    end
end

local function totalBonus(b,a,t,key)
    return total(b[key],b.extra[key],b.sets[key])+total(a[key],t[key])
end

-- Show conditional gains separately. Never change the API's base AP or
-- silently bake a creature type or a percentage into generic spell power.
local function contextual(entry,b,a,t,key,value,school)
    local line=detailLines(entry)
    local function extra(label,result)
        line(label,result,"up",true)
        table.insert(entry.summary,{label=label,value=result,tone="up",divider=true})
    end
    for _,kind in ipairs(creatureTypes) do
        local n=totalBonus(b,a,t,key.."Vs"..kind[2])
        if school then n=n+totalBonus(b,a,t,"powerVs"..kind[2]) end
        if n>0 then
            E.hasTargetBonus=true
            local target=UnitCreatureType and UnitCreatureType("target")
            if target and (target==kind[1] or string.lower(target)==kind[2]
                or (kind[2]=="elemental creature" and string.lower(target)=="elemental"))
                and not (UnitIsPlayer and UnitIsPlayer("target")) and UnitCanAttack and UnitCanAttack("player","target") then
                extra("对当前"..kind[1].."目标",(value+n).." (+"..n..")")
            else
                line("仅对"..kind[1],"+"..n,nil,true)
            end
        end
    end
    local effects=a.sources[key.."Pct"]
    if effects then
        local label=key=="heal" and "另有治疗增幅" or "另有增伤效果"
        for i,source in ipairs(effects) do
            if i==1 and not effects[2] then extra(label,"+"..source.value.."%")
            else
                if i==1 then extra(label,table.getn(effects).." 项") end
                line(key=="heal" and "治疗增幅" or "增伤效果","+"..source.value.."%")
            end
            line(source.name,key=="heal" and "不计入治疗点数" or "不计入法伤点数")
        end
    end
end

local function requirement(brief,label,goal,hit)
    local diff=goal-hit
    brief(label.."需 "..pct(goal),diff>.00001 and "差 "..pct(diff) or "已达标",diff>.00001 and "down" or "up")
end

local function meleeTargets(line,skill,hit,brief)
    local same,higher=E:MeleeHitNeeded(skill)
    if not same then brief("武器技能","待确认") return end
    if hit then
        requirement(brief,shortTarget(),higher,hit)
        requirement(brief,"同级",same,hit)
        brief("主手武器技能",skill,nil,true)
    else
        brief("同级所需命中",pct(same))
        brief(shortTarget().."所需命中",pct(higher))
    end
    local function target(label,goal)
        line(label,string.format("需 %.1f%% 命中",goal),nil,true)
        if hit then
            local missing=goal-hit
            if missing>0 then line("还差",string.format("%.1f%%",missing),"down")
            else line("当前命中","已达标","up") end
        end
    end
    target("同级怪物",same)
    target(UnitLevel("player")==60 and "团本首领" or "高三级怪物",higher)
end

local function skillDetail(entry,base,mod)
    local line=comparison(entry,"每提高 5 点武器技能，所需命中降低 1 个百分点，最低为零。双持普通攻击另算。")
    line("基础技能",base or 0)
    line("额外加成",string.format("%+d",mod or 0),(mod or 0)<0 and "down" or (mod or 0)>0 and "up" or nil)
    meleeTargets(line,entry.value,nil,compact(entry,entry.label=="副手技能" and "副手" or "主手"))
end

-- Unit modifiers don't identify individual items, spells or talents.
local function breakdown(entry,note,base,pos,neg)
    local line=comparison(entry,note)
    line("基础值",base or 0)
    if pos and pos>0 then line("加成",string.format("%+d",pos),"up") end
    if neg and neg<0 then line("减益",neg,"down") end
    return line
end

local function bonusSources(line,format,gear,extra,sets,active,talent,divider)
    local largest,amount
    local function source(label,value)
        if value and value~=0 then
            if not amount or value>amount then largest,amount=label,value end
            line(label,string.format(format,value),value<0 and "down" or "up",divider)
            divider=nil
        end
    end
    source("装备加成",gear)
    source("附魔及额外属性",extra)
    source("套装加成",sets)
    source("增益效果",active)
    source("天赋加成",talent)
    return largest,amount
end

local function higherLabel()
    return UnitLevel("player")==60 and "团本首领" or "高三级怪物"
end

local function gapText(n)
    if n<=0 then return "已达标","up" end
    return string.format("%.2f%%",n),"down"
end

-- OctoSim paladin.js / warrior.js bossSwing. Percentages, not fractions.
-- This is a standing player facing a regular physical auto-attack.
function E:DefenseCrit(defense,level)
    return math.max(0,5+(level*5-defense)*.04)
end

local function incoming(level,defense,dodge,parry,block)
    local skill=level*5
    local penalty=(level-UnitLevel("player"))*5*.04
    local function adjusted(n)
        if n then return math.max(0,n-penalty) end
    end
    local r={miss=math.max(0,5+(defense-skill)*.04),dodge=adjusted(dodge),
        parry=adjusted(parry),block=adjusted(block),baseCrit=E:DefenseCrit(defense,level)}
    local gap=skill-math.min(defense,UnitLevel("player")*5)
    r.baseCrush=gap>=15 and gap*2-15 or 0
    if r.dodge and r.parry and r.block then
        r.cover=r.miss+r.dodge+r.parry+r.block
        if math.abs(r.cover-100)<.000001 then r.cover=100 end
        local room=math.max(0,100-r.cover)
        r.crit=math.min(room,r.baseCrit)
        r.crush=math.min(r.baseCrush,math.max(0,room-r.crit))
    end
    return r
end

local function risk(n,status)
    if not n then return "待确认" end
    if n<.000001 then return status or "0%","up" end
    return n<.01 and "<0.01%" or percent(n),"down"
end

local function chanceText(n)
    return n and percent(n) or "—"
end

local function compactRisk(n,safe)
    if not n or n<.01 then return risk(n,safe) end
    return pct(n),"down"
end

local function defenseSummary(entry,r,spell,active,other,goal,defense)
    local brief=compact(entry,shortTarget().."正面普攻")
    if spell and r.cover then
        brief(spell.name,"被碾压","hint",nil,"被暴击","hint","hint")
        local function state(name,result,current)
            local crit,ct=compactRisk(result and result.crit,"免暴")
            local crush,bt=compactRisk(result and result.crush,"免碾压")
            brief(name,crush,bt,nil,crit,ct,current and "gold")
        end
        state(active and "当前已开启" or "当前未开启",r,true)
        state(active and "效果结束后" or "开启后",other)
    else
        brief("被暴击",compactRisk(r.crit,"免暴"))
        brief("被碾压",compactRisk(r.crush,"免碾压"))
    end
    brief("防御免暴需 "..goal.." 点",defense>=goal and "已达标" or "还差 "..(goal-defense).." 点",
        defense>=goal and "up" or "down",true)
end

local function defenseRows(row,shield,a,t)
    local level=UnitLevel("player")
    local base,mod=UnitDefense("player")
    local defense=total(base,mod)
    local dodge,parry,block=GetDodgeChance(),GetParryChance(),GetBlockChance()
    if shield==false then block=0 elseif shield==nil then block=nil end
    local r=incoming(level+3,defense,dodge,parry,block)
    local target=higherLabel()
    local goal=(level+3)*5+125
    local entry=row("防御技能",defense)
    local note="每 25 点防御降低 1 个百分点的基础被暴击率。四项覆盖达 100% 时，正面普攻不会暴击或碾压。"
    if not r.cover then note="部分防御数据未取得，仅显示防御对应的基础暴击率。实际风险待确认。" end
    local line=comparison(entry,note)
    line(target.." · "..(level+3).." 级","正面普攻估算","gold")
    line("被暴击几率",risk(r.crit,"0% · 免暴"))
    line("被碾压几率",risk(r.crush,"0% · 免碾压"))
    line("防御免暴目标",goal.." 点"..(defense>=goal and " · 已达标" or " · 差 "..(goal-defense).." 点"),defense>=goal and "up" or "down")
    line("敌人未命中",percent(r.miss),nil,true)
    line("躲闪",chanceText(r.dodge))
    line("招架",chanceText(r.parry))
    line("格挡",chanceText(r.block))
    line("四项合计覆盖",chanceText(r.cover),r.cover and r.cover>=100 and "up")
    if r.cover and r.cover<100 then line("距全覆盖",gapText(100-r.cover)) end

    local spell=shield and (a.shield or t.shield)
    local alternate
    if shield and spell and r.cover then
        -- Never add the same aura twice. A capped or stale sheet cannot
        -- safely tell us the unbuffed block chance.
        local active=a.shield~=nil
        local other=block+(active and -spell.bonus or spell.bonus)
        if not active or (other>=0 and block<100) then
            alternate=incoming(level+3,defense,dodge,parry,other)
        end
        line(spell.name,active and "生效中" or "未开启","gold",true)
        line(active and "结束后覆盖" or "开启后覆盖",chanceText(alternate and alternate.cover))
        line(active and "结束后被暴击" or "开启后被暴击",risk(alternate and alternate.crit))
        line(active and "结束后被碾压" or "开启后被碾压",risk(alternate and alternate.crush))
    end
    defenseSummary(entry,r,spell,a.shield,alternate,goal,defense)
    line("同级基础被暴击率",percent(E:DefenseCrit(defense,level)),nil,true)
    if not r.crit or r.crit<r.baseCrit then line(target.."基础被暴击率",percent(r.baseCrit)) end
    line("角色防御",base or 0,nil,true)
    line("额外加成",string.format("%+d",mod or 0),(mod or 0)<0 and "down" or (mod or 0)>0 and "up")

    local function avoidance(label,raw,adjusted,description)
        local item=row(label,chanceText(raw))
        local addLine=comparison(item,description)
        local brief=compact(item,"正面普攻")
        if label=="格挡" and shield==false then
            brief("盾牌","未装备")
        else
            brief("对"..shortTarget()..(UnitLevel("player")==60 and "" or "怪物")..label.."率",adjusted and chance(adjusted) or "待确认")
        end
        addLine("同级怪物",chanceText(raw))
        addLine(target, chanceText(adjusted))
        addLine("正面合计覆盖",chanceText(r.cover),nil,true)
        addLine("被碾压几率",risk(r.crush))
        return addLine,brief
    end
    avoidance("躲闪",dodge,r.dodge,"躲开一次正面普攻，免受整次伤害。面对高三级的敌人，躲闪降低 0.60 个百分点。")
    avoidance("招架",parry,r.parry,"成功招架可免受整次近战伤害。背对敌人时无法招架。")
    local bl,brief=avoidance("格挡",block,r.block,"格挡几率决定能否挡住攻击，格挡值决定抵消多少伤害。格挡后仍可能掉血。")
    if shield==false then bl("盾牌","未装备")
    elseif shield and spell then
        brief(spell.name..(a.shield and "结束后" or "开启后"),alternate and chance(alternate.block) or "待确认",
            not a.shield and alternate and "up")
        bl(spell.name,a.shield and "生效中" or "未开启","gold",true)
        bl(a.shield and "结束后格挡" or "开启后格挡",chanceText(alternate and alternate.block))
        if spell==shields.PALADIN then bl("持续上限","10 秒或 4 次格挡") end
    end
end

local function armorDetail(entry,base,armor,pos,neg)
    local level=UnitLevel("player")
    local a=math.max(0,armor)
    local function reduction(l) return math.min(.75,a/(a+400+85*l)) end
    local dr=reduction(level+3)
    local goal=3*(400+85*(level+3))
    local function taken(n) return math.floor(n*(1-dr)+.5) end
    local brief=compact(entry,"仅计护甲")
    brief(shortTarget().."物理减伤",pct(dr*100),"up")
    brief("同级物理减伤",pct(reduction(level)*100))
    brief(shortTarget().."普攻 1 万","约掉 "..taken(10000).." 血",nil,true)
    local line=comparison(entry,"仅计护甲，按物理普攻估算。示例假设该次攻击发生，未计破甲、格挡和其他减伤。")
    line("同级物理减伤",percent(reduction(level)*100))
    line(higherLabel().."减伤",percent(dr*100),"up")
    line((level+3).." 级敌人","原伤害 10000","gold",true)
    line("普通命中",taken(10000))
    line("碾压 · 1.5 倍",taken(15000))
    line("暴击 · 2 倍",taken(20000))
    line("减伤上限","75%",nil,true)
    line("所需有效护甲",goal)
    line("距上限",goal>a and goal-a or "已达标",goal<=a and "up")
    line("基础值",base or 0,nil,true)
    if pos and pos>0 then line("加成","+"..pos,"up") end
    if neg and neg<0 then line("减益",neg,"down") end
    return dr
end

local primaryNotes={
    "力量能提高近战攻击强度，让近战攻击造成更多伤害。",
    "敏捷有助于提高护甲、躲闪和武器暴击几率。",
    "耐力提高生命值上限，让你能承受更多伤害。",
    "对使用法力的职业，智力能提高法力上限和法术暴击几率。",
    "精神有助于恢复生命值和法力值。战斗和施法会影响恢复效果。",
}
local resourceNotes={
    ["生命值"]="受到伤害会消耗生命值。生命值降到零时，角色死亡。",
    ["法力值"]="施法会消耗法力。法力不足时，部分法术无法施放。",
    ["怒气"]="在战斗中积攒怒气，用来施放技能。",
    ["能量"]="能量会随时间恢复，使用技能时会消耗能量。",
    ["集中值"]="部分技能需要消耗集中值。",
}
local function resourceDetail(entry,read,dr)
    local line=comparison(entry,resourceNotes[entry.label])
    entry.analysis.read=read
    entry.analysis.maximum=entry.value
    local value=read("player")
    line("当前值",value)
    line("距上限",math.max(0,entry.value-value))
    line("当前比例",entry.value>0 and percent(100*value/entry.value) or "—")
    if dr then
        entry.analysis.effective=math.floor(entry.value/(1-dr))
        line(higherLabel().."物理承伤","仅计护甲","gold",true)
        line("满血有效生命",entry.analysis.effective)
    end
    E:UpdateResource(entry,value)
end

-- Refresh just the displayed resource when its value changes.
function E:UpdateResource(entry,value)
    local a=entry.analysis
    value=value or a.read("player")
    if entry.summary and a[1].value==value then return end
    local missing=math.max(0,a.maximum-value)
    local ratio=a.maximum>0 and percent(100*value/a.maximum) or "—"
    a[1].value,a[2].value,a[3].value=value,missing,ratio
    local full=a.effective and a.maximum>0 and value==a.maximum
    local brief=compact(entry,full and "满血" or (entry.label~="怒气" and ratio or nil))
    entry.summary.value=full and value or value.." / "..a.maximum
    if missing>0 then
        brief(a.effective and "缺少生命" or "距上限",missing,a.effective and "down")
    elseif not a.effective then
        brief(entry.label,"已满","up")
    end
    if a.effective then brief("满血物理有效生命","约 "..a.effective) end
end

local function hitTargets(entry,value,spell,skill,b,a,t,gear,extra,sets,active,talent)
    local note=spell and "按通用攻击法术估算。命中最多将未命中降至 1%，抗性另算。"
        or "按主手技能和已识别的命中加成计算。双持普通攻击另算。"
    local line=comparison(entry,note)
    bonusSources(line,"%+.1f%%",gear,extra,sets,active,talent)
    if table.getn(entry.analysis)==0 then line("已识别加成","0.0%") end
    local brief=compact(entry,spell and "通用法术" or "单持 / 技能")
    if not spell then meleeTargets(line,skill,value,brief) return end
    requirement(brief,shortTarget(),16,value)
    requirement(brief,"同级",3,value)
    for _,target in ipairs({{"同级怪物",3},{higherLabel(),16}}) do
        local missing=target[2]-value
        line(target[1],"需 "..target[2].."% 命中",nil,true)
        line(missing>0 and "还差" or "当前命中",gapText(missing))
        line("未命中几率",percent(math.max(1,missing+1)))
    end
    local groups={}
    local function schoolHit(name,extraHit)
        if extraHit and extraHit>0 then
            local group
            for _,g in ipairs(groups) do if extraHit==g.hit then group=g break end end
            if group then group.name=group.name.."、"..name
            else table.insert(groups,{name=name,hit=extraHit}) end
            line(name.."额外命中","+"..extraHit.."%","up",true)
            local missing=16-value-extraHit
            line(higherLabel()..(missing>0 and "还差" or "命中"),gapText(missing))
        end
    end
    for _,school in ipairs(schools) do
        local key=school[2].."Hit"
        schoolHit(school[1],totalBonus(b,a,t,key))
        activeDetails(entry,a,key,"%")
    end
    schoolHit("痛苦法术",t.afflictionHit)
    for i,g in ipairs(groups) do
        if i==2 and groups[3] then
            brief("其他专项命中",(table.getn(groups)-1).." 组")
            break
        end
        local diff=16-value-g.hit
        brief(g.name.."对"..shortTarget(),diff>0 and "差 "..pct(diff) or "已达标",diff>0 and "down" or "up",i==1)
    end
end

-- OctoSim core/caster.js critFromInt, matching Player::GetSpellCritFromIntellect.
-- Only show the contribution from intellect, without base or spell-specific crit.
local critRates={
    PALADIN={14.77,.65},MAGE={14.77,.65},PRIEST={10.03,.82},
    SHAMAN={11.51,.80},WARLOCK={11.30,.82},DRUID={12.41,.79},
}
local function primaryDetail(entry,i,v,pos,neg,class,guidance,agiMelee,className)
    local mana=class~="WARRIOR" and class~="ROGUE"
    local note=primaryNotes[i]
    if i==4 and not mana then note="当前职业没有法力条，智力不会提高怒气或能量上限。" end
    if i==5 and not mana then note="精神有助于脱离战斗后恢复生命值，不会加快怒气或能量回复。" end
    local line=breakdown(entry,note,v-pos-neg,pos,neg)
    local brief=compact(entry,i~=3 and className or nil)
    entry.summary.value=v
    if i==1 then
        local double=class=="WARRIOR" or class=="PALADIN" or class=="SHAMAN" or class=="DRUID"
        local gain=double and "+20 近战强度" or "+10 近战强度"
        line("每 10 点力量",gain,"up",true)
        brief("每 10 点力量",gain,"up")
    elseif i==2 then
        line("提供基础护甲",v*2,"up",true)
        brief("基础护甲加成",string.format("%+d",v*2),"up")
        if class=="HUNTER" or class=="ROGUE" or (class=="DRUID" and UnitPowerType("player")==3) then
            line("每 10 点敏捷","+"..(10+(agiMelee or 0)).." 近战强度","up")
        end
        if class=="HUNTER" or class=="WARRIOR" or class=="ROGUE" then
            line("每 10 点敏捷",class=="HUNTER" and "+20 远程强度" or "+10 远程强度","up")
        end
    elseif i==3 or (i==4 and mana) then
        local factor=i==3 and 10 or 15
        local label=i==3 and "基础生命加成" or "基础法力加成"
        local gain=math.min(20,v)+math.max(0,v-20)*factor
        line(label,gain,"up",true)
        brief(label,string.format("%+d",gain),"up")
        local rate=i==4 and critRates[class]
        if rate then
            line("智力提供法暴约","+"..percent(v/(rate[1]+rate[2]*UnitLevel("player"))),"up")
        end
        local nextPoint="+"..(v>=20 and factor or 1)..(i==3 and " 生命" or " 法力")
        line("再加 1 点"..entry.label,nextPoint,"up")
        brief("再加 1 点"..entry.label,nextPoint)
    elseif i==5 and mana then
        local caster=class=="PRIEST" or class=="MAGE"
        local tick=caster and v/4+12.5 or v/5+(class=="SHAMAN" and 17 or 15)
        line("停止耗蓝 5 秒后","基础回蓝","gold",true)
        line("每 2 秒约",string.format("%.1f",tick),"up")
        brief("停止耗蓝 5 秒后",string.format("每 2 秒回 %.1f 蓝",tick))
        if guidance>0 then
            line("精神指引","法伤和治疗 +"..guidance,"up")
            brief("精神指引","法伤和治疗 +"..guidance,"up")
        end
    else
        if i==4 then brief("法力加成","职业不使用法力")
        else brief("脱离战斗后","帮助恢复生命") end
    end
end

local function sourceSummary(entry,value,largest,amount,suffix)
    local brief=compact(entry)
    local sources=entry.analysis
    if value==0 then brief("固定加成","未识别到") return end
    -- Keep sources from crowding out the effective total.
    if table.getn(sources)<=2 then
        for _,s in ipairs(sources) do brief(s.label,s.value,s.tone) end
    else
        local function part(label,n)
            brief(label,string.format("%+d",n)..(suffix or ""),n<0 and "down" or "up")
        end
        part(largest,amount)
        part("其他来源",value-amount)
    end
end

local function coefficientExample(line,value,healing)
    local label=healing and "额外治疗" or "额外伤害"
    line("法术系数示例",label,"gold",true)
    line("50% 系数",string.format("+%.1f",value*.5))
    line("100% 系数","+"..value)
end

function E:Stats()
    self.hasTargetBonus=nil
    local rows={}
    local collapsed=self.db.statGroups or {}
    local hidden=false
    local function row(label,value)
        local d={label=label,value=value}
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
            local minHit,maxHit=math.max(1,math.floor(low)),math.ceil(high)
            local dps=(low+high)/2/speed
            local entry=row(name,minHit.." - "..maxHit)
            local line=comparison(entry,"按面板伤害和攻击间隔估算。实战还会受到目标护甲、未命中和暴击等影响。")
            line("攻击间隔",string.format("%.2f 秒",speed))
            line("平均每击",string.format("%.1f",(low+high)/2))
            line("每秒伤害",string.format("%.1f",dps))
            local brief=compact(entry)
            entry.summary.value=minHit.." – "..maxHit
            brief("每秒伤害",decimal(dps,"%.1f"))
            brief("攻击间隔",decimal(speed).." 秒")
        end
    end
    local function attackPower(name,note,base,pos,neg)
        local v=total(base,pos,neg)
        local entry=row(name,v)
        local line=breakdown(entry,note,base,pos,neg)
        local gain=math.max(0,v)/14
        line("武器每秒增伤",string.format("%.2f",gain),"up",true)
        compact(entry,name=="攻击强度" and "近战" or nil)("基础武器每秒增伤","+"..decimal(gain),"up")
        if not self.bonuses.pending then
            contextual(entry,self.bonuses,self.statAuras,self.statTalents,name=="攻击强度" and "ap" or "rap",v)
        end
    end
    if not self.bonuses then
        self.bonuses=bonuses()
        if self.statAuras and self.statAuras.weapon then self.statAuras=nil end
    end
    self.statAuras=self.statAuras or auras(self.bonuses)
    self.statTalents=self.statTalents or talents()
    local b,a,t=self.bonuses,self.statAuras,self.statTalents
    local guidance=0
    if t.guidance then
        local _,spirit=UnitStat("player",5)
        guidance=math.floor(spirit*t.guidance/100)
    end
    local skill,mod,offSkill,offMod=UnitAttackBothHands("player")
    local speed,offSpeed=UnitAttackSpeed("player")
    local main=total(skill,mod)
    local className,class=UnitClass("player")
    local function bonus(label,key,suffix)
        local fixed=key=="spellCrit" or key=="mp5"
        if b.pending then
            if fixed then return end
            local entry=row(label,"—")
            local line=comparison(entry,"部分装备说明尚未取得，暂时无法汇总。")
            line("装备信息","等待加载")
            compact(entry)("装备信息","等待加载")
            return
        end
        local gear,extra,sets,active=b[key] or 0,b.extra[key] or 0,b.sets[key] or 0,a[key] or 0
        local talent=t[key] or 0
        if key=="hit" and t.dualHit and offSpeed and offSpeed>0 then talent=talent+t.dualHit end
        if key=="power" or key=="heal" then talent=talent+guidance end
        local value=gear+extra+sets+active+talent
        if fixed and value==0 then return end
        local entry=row(label,suffix and (value..suffix) or value)
        if key=="hit" or key=="spellHit" then
            hitTargets(entry,value,key=="spellHit",main,b,a,t,gear,extra,sets,active,talent)
        elseif fixed then
            local line=comparison(entry,key=="mp5" and "每 5 秒固定回复的法力。仅计已识别的加成，不含精神回蓝。"
                or "仅汇总已识别的通用法术暴击加成。基础暴击、智力和特定法术的加成另算。")
            local largest,amount=bonusSources(line,suffix and "%+d%%" or "%+d",gear,extra,sets,active,talent)
            sourceSummary(entry,value,largest,amount,suffix)
            entry.summary.tag=key=="mp5" and "固定回复" or "仅计加成"
        else
            local note=key=="heal" and "治疗加成乘以法术系数，得到额外治疗量。" or "法伤乘以法术系数，得到额外伤害。"
            local line=comparison(entry,note.."仅计已识别的固定加成，实际系数取决于法术和等级。")
            local largest,amount=bonusSources(line,"%+d",gear,extra,sets,active,talent)
            if table.getn(entry.analysis)==0 then line("已识别加成",0) end
            if key=="heal" and largest=="装备加成" and table.getn(entry.analysis)==1 then
                compact(entry)("主要来源","装备")
            else
                sourceSummary(entry,value,largest,amount)
            end
            coefficientExample(line,value,key=="heal")
        end
        activeDetails(entry,a,key,suffix)
        if key=="power" or key=="heal" then contextual(entry,b,a,t,key,value) end
        return value
    end
    -- Display order only. Keep the same group keys, details and saved folds.
    local gear=DFUI.ItemInfo.player
    if gear and DFUI.ItemInfo:Enabled() and gear.total>0 then
        group("itemLevel","装等")
        -- One scroll row, with separate details from the same equipment scan.
        local level=row("平均装等",gear.average or "—")
        local score={label="装备评分",value=gear.score or "—"}
        level.gear,level.score=gear,score
        local known=gear.count.." / "..gear.total
        local line=comparison(level,DFUI.L("取已穿戴装备的物品等级平均值。仅计算已识别等级的装备，不计衬衫、战袍和弹药。"))
        line(DFUI.L("已识别装备"),known)
        local note=DFUI.L("每件装备按物品等级、品质和部位加权后合计。武器权重还取决于职业和武器类型。")
        if not gear.score then note=DFUI.L("部分装备信息尚未获取，暂时无法计算评分。").."\n"..note end
        line=comparison(score,note)
        line(DFUI.L("平均装等"),level.value)
        line(DFUI.L("已识别装备"),known)
        for _,cell in ipairs({level,score}) do
            cell.direct=true
            compact(cell)(DFUI.L("已识别装备"),known)
        end
    end
    group("primary","主属性")
    for i,name in ipairs(statNames) do
        local _,effective,pos,neg=UnitStat("player",i)
        primaryDetail(row(name,buff(effective,pos,neg)),i,effective,pos,neg,class,guidance,t.agiMelee,className)
    end
    group("combat","战斗加成")
    bonus("近战命中","hit","%")
    local meleeCrit=crit()
    if meleeCrit then
        local entry=row("近战暴击",meleeCrit.."%")
        local line=comparison(entry,"按主手技能估算，未扣除未命中、偏斜等结果占用的空间。技能专属加成另算。")
        local brief=compact(entry,"主手估算")
        line("数据来源","法术书·攻击")
        if main>0 then
            local cap=UnitLevel("player")*5
            local function vs(skill)
                local delta=main>skill and (main-skill)*.04 or (math.min(main,cap)-skill)*.2
                return percent(math.max(0,tonumber(meleeCrit)+delta))
            end
            line("同级怪物",vs(cap),nil,true)
            line(higherLabel(),vs(cap+15))
            brief("对"..shortTarget().."暴击率",vs(cap+15))
        else
            brief("主手武器技能","待确认")
        end
    end
    bonus("法术命中","spellHit","%")
    bonus("治疗加成","heal")
    group("defense","防御")
    local baseArmor,armor,_,armorUp,armorDown=UnitArmor("player")
    local dr=armorDetail(row("护甲",armor),baseArmor,armor,armorUp,armorDown)
    defenseRows(row,b.shield,a,t)
    group("general","综合")
    resourceDetail(row("生命值",UnitHealthMax("player")),UnitHealth,dr)
    local maxPower=UnitManaMax("player")
    if maxPower>0 then resourceDetail(row(powerNames[UnitPowerType("player")] or "能量",maxPower),UnitMana) end
    group("melee","武器")
    local low,high,offLow,offHigh=UnitDamage("player")
    damage("主手伤害",low,high,speed)
    damage("副手伤害",offLow,offHigh,offSpeed)
    attackPower("攻击强度","每 14 点约提高 1 点基础武器秒伤，已经计入面板伤害。技能收益另算。",UnitAttackPower("player"))
    skillDetail(row("武器技能",main),skill,mod)
    if offSpeed and offSkill and offSkill>0 then
        skillDetail(row("副手技能",total(offSkill,offMod)),offSkill,offMod)
    end
    if GetInventoryItemTexture("player",18) and not UnitHasRelicSlot("player") then
        group("ranged","远程")
        local rs,rl,rh=UnitRangedDamage("player")
        damage("远程伤害",rl,rh,rs)
        local base,modifier=UnitRangedAttack("player")
        local entry=row("远程技能",total(base,modifier))
        local line=comparison(entry,"当前远程武器的熟练程度。更换武器类型后，使用的技能也会改变。")
        line("基础技能",base or 0)
        line("额外加成",string.format("%+d",modifier or 0))
        line("距练习上限",math.max(0,UnitLevel("player")*5-base).." 点",nil,true)
        local brief=compact(entry,b.rangedType)
        brief("距练习上限",math.max(0,UnitLevel("player")*5-base).." 点")
        if not b.pending and b.extra.rangedHit then
            line("瞄准镜远程命中","+"..pct(b.extra.rangedHit),"up")
            brief("瞄准镜远程命中","+"..pct(b.extra.rangedHit),"up")
        end
        attackPower("远程攻击强度","每 14 点约提高 1 点基础远程武器秒伤，魔杖另算。",UnitRangedAttackPower("player"))
    end
    group("spell","法术")
    if class~="WARRIOR" and class~="ROGUE" then
        bonus("法术暴击加成","spellCrit","%")
        bonus("每5秒回蓝","mp5")
    end
    local power=bonus("通用法伤","power")
    if power then
        for _,school in ipairs(schools) do
            local key=school[2]
            local schoolCrit=totalBonus(b,a,t,key.."Crit")
            if schoolCrit>0 then
                local crit=row(school[1].."法暴加成",pct(schoolCrit+totalBonus(b,a,t,"spellCrit")))
                local line=comparison(crit,"仅统计已识别的通用和该法系暴击加成，不含基础暴击与智力。")
                local brief=compact(crit)
                local shared=pct(totalBonus(b,a,t,"spellCrit"))
                line("通用法暴加成",shared)
                line(school[1].."专属",pct(schoolCrit),"up")
                brief("通用法暴加成",shared)
                brief(school[1].."专属",pct(schoolCrit),"up")
                local k=key.."Crit"
                bonusSources(line,"%+d%%",b[k],b.extra[k],b.sets[k],a[k],t[k],true)
                activeDetails(crit,a,key.."Crit","%")
            end
            local gear,extra,sets,active=b[key] or 0,b.extra[key] or 0,b.sets[key] or 0,a[key] or 0
            local schoolPower=gear+extra+sets+active
            local conditional=false
            for _,kind in ipairs(creatureTypes) do
                if totalBonus(b,a,t,key.."Vs"..kind[2])>0 then conditional=true break end
            end
            if schoolPower>0 or a[key.."Pct"] or conditional then
                local entry=row(school[1].."法伤",power+schoolPower)
                local line=comparison(entry,schoolPower>0 and "通用法伤和"..school[1].."专属加成已相加。分隔线下列出专属加成的来源。"
                    or "当前法伤与通用法伤相同。限定目标的加成和百分比增伤单列。")
                line("通用法伤",power)
                local brief=compact(entry)
                brief("通用法伤",power)
                if schoolPower>0 then
                    line(school[1].."专属",schoolPower,"up")
                    brief(school[1].."专属","+"..schoolPower,"up")
                end
                bonusSources(line,"%+d",gear,extra,sets,active,nil,true)
                coefficientExample(line,power+schoolPower)
                activeDetails(entry,a,key)
                contextual(entry,b,a,t,key,power+schoolPower,true)
            end
        end
    end
    group("resistance","魔法抗性")
    for i,name in ipairs(resistNames) do
        local base,value,pos,neg=UnitResistance("player",i+1)
        local entry=row(name.."抗性",buff(value,pos,neg))
        local line=breakdown(entry,"按可抵抗的"..name.."法术估算，未计法术穿透。单次抵抗量随法术和判定而变。",base,pos,neg)
        local brief=compact(entry,"估算")
        local l=UnitLevel("player")
        if value>=0 then
            line("同级抵抗率",percent(math.min(75,value*15/l)),nil,true)
            line(higherLabel().."抵抗率",percent(math.min(75,value*15/(l+3))))
            line("达到 75% 所需",(l+3)*5)
            brief(shortTarget().."抵抗率",chance(math.min(75,value*15/(l+3))))
            brief("同级抵抗率",chance(math.min(75,value*15/l)))
        else
            line("负抗性","伤害提高","down",true)
            brief("负抗性","伤害提高","down")
        end
    end
    return rows
end
