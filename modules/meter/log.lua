-- Compile the client's localized 1.12 GlobalStrings once. Role letters represent
-- source, target, ability, number and school (ignored), in *format argument* order.
local M=DFUI.Meter
local function literal(s)
    return (string.gsub(s,"([%^%$%(%)%%%.%[%]%*%+%-%?])","%%%1"))
end
local function compile(fmt,roles)
    local start,index,pattern,fields=1,0,"^",{}
    while true do
        local a,b,pos,kind=string.find(fmt,"%%(%d*)%$?([ds])",start)
        if not a then break end
        index=index+1
        local i=tonumber(pos) or index
        local role=string.sub(roles,i,i)
        if role=="" or fields[role] then return end
        fields[role]=index
        pattern=pattern..literal(string.sub(fmt,start,a-1))..(kind=="d" and "(%d+)" or "(.-)")
        start=b+1
    end
    if index~=string.len(roles) then return end
    return pattern..literal(string.sub(fmt,start)).."$",fields
end

function M:BuildLog()
    local groups={hit={},spell={},heal={},dot={},hot={},death={},remove={},reflect={}}
    local events={}
    self.events=events
    local function rule(group,key,roles,kind,fromMe,toMe,env)
        local fmt=getglobal(key)
        if type(fmt)~="string" or fmt=="" then return end
        local pat,fields=compile(fmt,roles)
        if pat then
            table.insert(groups[group],{pat=pat,f=fields,kind=kind,fromMe=fromMe,toMe=toMe,env=env})
        end
    end
    local envNames={DROWNING=M.L("溺水","Drowning"),FALLING=M.L("坠落","Falling"),
        FATIGUE=M.L("疲劳","Fatigue"),FIRE=M.L("环境火焰","Fire"),LAVA=M.L("岩浆","Lava"),SLIME=M.L("泥浆","Slime")}
    for key,name in pairs(envNames) do
        rule("hit","VSENVIRONMENTALDAMAGE_"..key.."_SELF","n","damage",false,true,name)
        rule("hit","VSENVIRONMENTALDAMAGE_"..key.."_OTHER","tn","damage",false,false,name)
    end
    -- Self forms must win over generic forms in locales where "you" also matches %s.
    for _,source in ipairs({"SELF","OTHER"}) do
        for _,target in ipairs({"SELF","OTHER"}) do
            local suffix=source..target
            local a,b=source=="SELF",target=="SELF"
            local s,t=a and "" or "s",b and "" or "t"
            for _,crit in ipairs({"CRIT",""}) do
                for _,school in ipairs({"","SCHOOL"}) do
                    local key=crit..school..suffix
                    local value=school=="" and "n" or "nx"
                    rule("hit","COMBATHIT"..key,s..t..value,"damage",a,b)
                    rule("spell","SPELLLOG"..key,s.."a"..t..value,"damage",a,b)
                end
                rule("heal","HEALED"..crit..suffix,s.."a"..t.."n","heal",a,b)
            end
            rule("spell","SPELLSPLITDAMAGE"..suffix,s.."a"..t.."n","damage",a,b)
            rule("spell","SPELLINTERRUPT"..suffix,s..t.."a","interrupt",a,b)
            rule("dot","PERIODICAURADAMAGE"..suffix,t.."nx"..s.."a","damage",a,b)
            -- SELFSELF names only a spell. Its final %s also matches "caster's spell".
            if suffix~="SELFSELF" then rule("hot","PERIODICAURAHEAL"..suffix,t.."n"..s.."a","heal",a,b) end
            rule("reflect","DAMAGESHIELD"..suffix,s.."nx"..t,"damage",a,b)
        end
    end
    rule("hot","PERIODICAURAHEALSELFSELF","na","heal",true,true)
    rule("death","UNITDIESSELF","","death",false,true)
    rule("death","UNITDIESOTHER","t","death")
    rule("death","PARTYKILLOTHER","ts","death")
    rule("remove","AURADISPELSELF","a","dispel",false,true)
    rule("remove","AURADISPELOTHER","ta","dispel")
    self.trailers={}
    for _,key in ipairs({"ABSORB","RESIST","BLOCK","CRUSHING","GLANCING","VULNERABLE"}) do
        local fmt=getglobal(key.."_TRAILER")
        if type(fmt)=="string" and fmt~="" then
            local pattern=compile(fmt,string.find(fmt,"%%") and "n" or "")
            if pattern then table.insert(self.trailers,{pat=string.sub(pattern,2),absorb=key=="ABSORB"}) end
        end
    end
    for _,u in ipairs({"SELF","PET","PARTY","FRIENDLYPLAYER","HOSTILEPLAYER",
        "CREATURE_VS_SELF","CREATURE_VS_PARTY","CREATURE_VS_CREATURE"}) do
        events["CHAT_MSG_COMBAT_"..u.."_HITS"]=groups.hit
        events["CHAT_MSG_SPELL_"..u.."_DAMAGE"]=groups.spell
        events["CHAT_MSG_SPELL_"..u.."_BUFF"]=groups.heal
    end
    for _,u in ipairs({"SELF","PARTY","FRIENDLYPLAYER","HOSTILEPLAYER","CREATURE"}) do
        events["CHAT_MSG_SPELL_PERIODIC_"..u.."_DAMAGE"]=groups.dot
        events["CHAT_MSG_SPELL_PERIODIC_"..u.."_BUFFS"]=groups.hot
    end
    events.CHAT_MSG_SPELL_DAMAGESHIELDS_ON_SELF=groups.reflect
    events.CHAT_MSG_SPELL_DAMAGESHIELDS_ON_OTHERS=groups.reflect
    events.CHAT_MSG_COMBAT_FRIENDLY_DEATH=groups.death
    events.CHAT_MSG_COMBAT_HOSTILE_DEATH=groups.death
    events.CHAT_MSG_SPELL_BREAK_AURA=groups.remove
end

local captures={}
function M:Parse(ev,msg)
    local rules=self.events[ev]
    if not rules or type(msg)~="string" then return end
    local absorb
    if string.find(msg,"%)$") or string.find(msg,"）$") then
        for i=1,5 do
            local found=false
            for _,suffix in ipairs(self.trailers) do
                local start,_,value=string.find(msg,suffix.pat)
                if start then
                    if suffix.absorb then absorb=tonumber(value) end
                    msg=string.gsub(string.sub(msg,1,start-1),"%s+$","")
                    found=true
                    break
                end
            end
            if not found then break end
        end
    end
    for _,rule in ipairs(rules) do
        local match,last
        match,last,captures[1],captures[2],captures[3],captures[4],captures[5]=string.find(msg,rule.pat)
        if match then
            local f=rule.f
            local source=rule.fromMe and self.player or captures[f.s]
            local target=rule.toMe and self.player or captures[f.t]
            local spell=rule.env or captures[f.a]
            if not spell and f.x and not f.a then spell=captures[f.x] end
            self:Record(rule.kind,source,target,spell,tonumber(captures[f.n]),absorb,rule.env)
            return true
        end
    end
end
