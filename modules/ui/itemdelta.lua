-- Item-only stats. Never read the player's totals, buffs or an augmented tooltip.
local C={texture=DFUI:GetInfoOrCons("tex").."ui\\tooltip-compare-label"}
DFUI.ItemCompare=C
local rules=DFUI.Equipment.itemText
local stats={
    {"str","力量","strength"},{"agi","敏捷","agility"},{"int","智力","intellect"},
    {"sta","耐力","stamina"},{"spi","精神","spirit"},{"armor","护甲","armor"},
    {"hp","生命值","health"},{"mana","法力值","mana"},{"block","格挡","block"},
    {"ap","攻击强度","attack power"},{"rap","远程攻击强度","ranged attack power"},
    {"hit","近战命中","hit",true},{"spellHit","法术命中","spell hit",true},
    {"rangedHit","远程命中","ranged hit",true},
    {"crit","暴击","critical strike",true},{"spellCrit","法术暴击","spell critical strike",true},
    {"power","通用法伤","spell power"},{"heal","治疗效果","healing"},
    {"mp5","每5秒回蓝","mp5"},{"def","防御技能","defense"},
    {"dps","每秒伤害","dps"}
}
local aliases={["命中"]="hit",["致命一击"]="crit",["爆击"]="crit",["法术致命一击"]="spellCrit",
    ["法术爆击"]="spellCrit",["防御"]="def",["治疗"]="heal",
    ["所有属性"]="all",["all stats"]="all",["to all stats"]="all",
    ["所有抗性"]="res",["all resistances"]="res",["to all resistances"]="res",
    ["all resistance"]="res",["crit"]="crit",["spell crit"]="spellCrit"}
local groups={all={"str","agi","int","sta","spi"},res={}}
for _,school in ipairs({{"fire","火焰"},{"frost","冰霜"},{"nature","自然"},{"shadow","暗影"},{"arcane","奥术"},{"holy","神圣"}}) do
    local key,cn=unpack(school)
    table.insert(stats,{key,cn.."法伤",key.." spell damage"})
    table.insert(stats,{key.."Res",cn.."抗性",key.." resistance"})
    if key~="holy" then table.insert(groups.res,key.."Res") end
end
for _,s in ipairs(stats) do aliases[s[2]]=s[1] aliases[s[3]]=s[1] end
local pct={crit=true,spellCrit=true,hit=true,spellHit=true,rangedHit=true}
local function number(t,pat)
    local _,_,n=string.find(t,pat)
    return tonumber(n)
end
local function flat(out,t)
    t=string.gsub(string.gsub(t,"。$",""),"%.$","")
    local _,_,n,unit,name=string.find(t,"^([%+%-]%d+)(%%?)%s*(.-)%s*$")
    if not n then _,_,name,n,unit=string.find(t,"^(.-)%s*([%+%-]%d+)(%%?)%s*$") end
    local key=aliases[name]
    if key and (unit=="%")== (pct[key]==true) then
        if groups[key] then
            for _,k in ipairs(groups[key]) do out[k]=tonumber(n) end
        else out[key]=tonumber(n) end
    end
    if not next(out) then rules.extra(out,t) end
end
local function parse(out,t)
    if string.find(t,"^装备：") or string.find(t,"^equip:") then
        if string.find(t,"有一定几率") or string.find(t,"chance on") or string.find(t,"亡灵")
            or string.find(t,"undead") or string.find(t," for %d+ sec") or string.find(t,"持续%d") then return end
        rules.effect(out,t)
        t=string.gsub(string.gsub(t,"^装备：%s*",""),"^equip:%s*","")
        t=string.gsub(t,"。$","")
        out.ap=number(t,"^攻击强度提高(%d+)点$") or number(t,"^increases attack power by (%d+)%.?$")
        out.rap=number(t,"^远程攻击强度提高(%d+)点$") or number(t,"^increases ranged attack power by (%d+)%.?$")
        if not out.spellCrit then
            out.crit=number(t,"^使你造成致命一击的几率提高(%d+)%%") or number(t,"^暴击几率提高(%d+)%%")
                or number(t,"^improves your chance to get a critical strike by (%d+)%%")
        end
        out.def=number(t,"^防御技能提高(%d+)点") or number(t,"^increased defense %+(%d+)")
    end
    out.mp5=out.mp5 or rules.mana(t)
    out.armor=number(t,"^(%d+)点护甲$") or number(t,"^(%d+)%s*护甲$") or number(t,"^(%d+) armor$")
    out.block=number(t,"^(%d+)格挡$") or number(t,"^(%d+) block$")
    out.dps=number(t,"^（每秒伤害%s*(%d+%.?%d*)）") or number(t,"^%((%d+%.?%d*) damage per second%)")
    if not next(out) and string.find(t,"[%+%-]%d") then
        for part in string.gfind(string.gsub(t,"，","/"),"[^/]+") do
            local f={}
            flat(f,rules.clean(part))
            for k,v in pairs(f) do out[k]=v end
        end
    end
end
function C:Read(item)
    local tip=DFUI_Libs.libtipscan:GetScanner("ItemCompare")
    if not pcall(tip.SetHyperlink,tip,item) or tip:NumLines()<2 or not tip:GetLine(1) then return end
    local values,printed={},{}
    local effects=rules.linkedEffects(item)
    local result={values=values}
    for i=2,tip:NumLines() do
        local line,right=tip:GetLine(i)
        if not line and not right then return end
        local t=rules.printedEffect(effects,rules.clean(line))
        if string.find(t,"（%d+/%d+）") or string.find(t,"%(%d+/%d+%)") or string.find(t,"^套装：") or string.find(t,"^set:") then
            result.partial=true
            break
        elseif t=="唯一" or t=="unique" or t=="unique-equipped" or t=="唯一装备" then
            result.unique=true
        elseif string.find(t,"^使用：") or string.find(t,"^use:") or string.find(t,"^击中时可能") or string.find(t,"^chance on hit:")
            or string.find(t,"之油") or string.find(t," oil") or string.find(t,"%d+分钟") or string.find(t,"%d+ min%)") then
            result.partial=true
        else
            local part={}
            parse(part,t)
            if not next(part) and (string.find(t,"^装备：") or string.find(t,"^equip:") or string.find(t,"%+%d")) then
                result.partial=true
                -- A conditional or unrecognised bonus is not a zero. Withhold
                -- that stat on both sides instead of reporting an invented loss.
                result.unknown=result.unknown or {}
                for name,k in pairs(aliases) do
                    if string.find(t,name,1,true) then result.unknown[k]=true end
                end
            end
            for k,v in pairs(part) do
                if not string.find(t,"^装备：") and not string.find(t,"^equip:") then
                    printed[k..v]=(printed[k..v] or 0)+1
                end
                values[k]=(values[k] or 0)+v
            end
        end
    end
    for _,effect in ipairs(effects) do
        if rules.weaponBonus(effect.label) then result.partial=true
        else
            local extra={}
            parse(extra,effect.label)
            if not next(extra) then result.partial=true end
            rules.fillMissing(values,printed,extra)
        end
    end
    return result
end

-- Combined replacements have exactly one result. DPS is only meaningful
-- when comparing one weapon to another of the same handedness.
function C:Delta(new,old,plus,minus,sameType)
    local rows={}
    local partial=new.partial or old.partial or (plus and plus.partial) or (minus and minus.partial)
    local known=false
    for _,stat in ipairs(stats) do
        local k=stat[1]
        local a,b=new.values[k],old.values[k]
        local c,d=plus and plus.values[k],minus and minus.values[k]
        if (new.unknown and new.unknown[k]) or (old.unknown and old.unknown[k])
            or (plus and plus.unknown and plus.unknown[k]) or (minus and minus.unknown and minus.unknown[k]) then
            partial=true
        elseif k=="dps" and not (sameType and a and b and not plus and not minus) then
            if a or b or c or d then partial=true end
        elseif a or b or c or d then
            known=true
            local n=(a or 0)+(c or 0)-(b or 0)-(d or 0)
            if math.abs(n)>.001 then
                local text=string.format(k=="dps" and "%+.1f" or "%+d",n)..(stat[4] and "%" or "").." "..DFUI.L(stat[2])
                table.insert(rows,{text,n})
            end
        end
    end
    return rows,partial,known
end
