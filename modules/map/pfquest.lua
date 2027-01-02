-- 地图和任务日志共用的 pfQuest 适配层。相同版本号也可能有不同补丁。
-- 只在使用时取当前对象，尤其不要跨刷新缓存 questlog、pins 或按钮。
setfenv(1,DFUI:GetEnv())
local N=DFUI.Tweaks
local P={}
DFUI.MapQuestCompat=P
-- OCTO patch-A 内置 /rested，仍加载旧 QuestLogFrame。原生日志与地图共用此值。
if _G.SLASH_OCTORESTED1=="/rested" and (_G.MAX_QUESTLOG_QUESTS==20 or _G.MAX_QUESTLOG_QUESTS==25) then
    _G.MAX_QUESTLOG_QUESTS=40
end
local empty={}
local function tab(t)
    if type(t)=="table" then return t end
end
local function method(t,k)
    return tab(t) and type(t[k])=="function"
end
local function idOf(v)
    local n=tonumber(v)
    if n and n>0 and n==math.floor(n) then return n end
end

-- pfQuest is optional and merges its companion before DFUI (OptionalDeps).
-- Reuse those in-memory rows so QuestFilter and freshly built pins see the
-- same levels. Never write the companion files, history, or saved cache.
local octoDB,requiresAll,requiresAny,requiresActive,closedBy
-- Standalone pfQuest-turtle can contain scalar English titles. Its own
-- GetQuestIDs walks every row and indexes .T, even for unrelated quests.
local checkedEnglish
local legacyTitles={
    [41956]="Not Alone", [41957]="The Root of it All", [41958]="Emerald Aid",
    [41959]="The Flute of Spirits", [41960]="One Good Turn Deserves Another",
    [41961]="Hidden in Plain Sight",
}
local function applyOcto()
    local english=tab(pfDB) and tab(pfDB.quests) and tab(pfDB.quests.enUS)
    if english and english~=checkedEnglish then
        checkedEnglish=english
        for _,id in ipairs({41908,41909,41923,41924,41925,41926,41963,41986,41987,42021}) do
            local text=english[id]
            if type(text)=="string" and text~="" and text~="_" then
                english[id]={T=text,O="",D=""}
            end
        end
    end
    if _G.SLASH_OCTORESTED1~="/rested" or not method(DFUI_Libs,"loadOctoQuests") then return end
    local db=tab(pfDB) and tab(pfDB.quests)
    local rows=db and tab(db.data)
    if not rows or rows==octoDB then return end
    octoDB,requiresAll,requiresAny,requiresActive,closedBy=rows,{},{},{},{}
    DFUI_Libs.loadOctoQuests(function(id,level,minimum,race,class,all,any,active,blocked)
        local q=tab(rows[id])
        if not q then return end  -- Do not invent NPCs, titles or locations.
        -- Six numeric IDs were reassigned to bounties on OCTO. Do not
        -- turn the older Moonwhisper chain into level 60 quests.
        if legacyTitles[id] and english and tab(english[id]) and english[id].T==legacyTitles[id] then return end
        if level then q.lvl=level end
        if minimum then q.min=minimum end
        if race then q.race=race>0 and race or nil end
        if class then q.class=class>0 and class or nil end
        if all or any then
            -- pfQuest-turtle imports every pre entry as completed on a
            -- history sync. Keep alternatives private to the offer filter.
            q.pre=all
        elseif active and tab(q.pre) then
            -- A required quest still in the log cannot also be completed.
            local keep={}
            for _,prev in pairs(q.pre) do
                local retain=true
                for _,pending in ipairs(active) do if pending==prev then retain=false break end end
                if retain then table.insert(keep,prev) end
            end
            q.pre=keep[1] and keep or nil
        end
        if all then requiresAll[id]=all end
        if any then requiresAny[id]=any end
        if active then requiresActive[id]=active end
        if blocked then closedBy[id]=blocked end
    end)
end
applyOcto()

local function prerequisites(id)
    local all=requiresAll and requiresAll[id]
    local any=requiresAny and requiresAny[id]
    local active=requiresActive and requiresActive[id]
    local blocked=closedBy and closedBy[id]
    if active then
        local log=P.Log()
        if not log then return false end
        for _,i in ipairs(active) do if not log[i] then return false end end
    end
    if not all and not any and not blocked then return true end
    if not tab(pfQuest_history) then return false end
    if blocked then
        for _,i in ipairs(blocked) do if pfQuest_history[i] then return false end end
    end
    if all then
        for _,i in ipairs(all) do if not pfQuest_history[i] then return false end end
    end
    if any then
        for _,i in ipairs(any) do if pfQuest_history[i] then return true end end
        return false
    end
    return true
end

-- Stale qmin/qlvl in an already created pin must not mask a corrected row.
local function offerLevels(id,meta)
    local row=octoDB and tab(octoDB[id])
    return tonumber(row and row.min or meta.qmin) or 0,tonumber(row and row.lvl or meta.qlvl) or 0
end

function P.Available() return type(pfQuest)=="table" end
function P.HasMap() return type(pfMap)=="table" end
function P.HasUpdates() return method(pfMap,"UpdateNodes") end
function P.Log() return tab(pfQuest) and tab(pfQuest.questlog) end
function P.Language()
    if tab(pfQuest_config) and type(pfQuest_config.translate)=="string" then return pfQuest_config.translate end
end
function P.GiversOff() return tab(pfQuest_config) and pfQuest_config.allquestgivers~="1" end
function P.LogLevels() return tab(pfQuest_config) and pfQuest_config.questloglevel=="1" end
function P.Pins() return tab(pfMap) and tab(pfMap.pins) end

-- 与 7.0.1 Turtle 补丁的 safe-no-objectives 一致。旧包没有这两个接口，
-- 无法解析 ID 时仍按已知标题保护。只限制 DFUI 自己的目标和奖励读取。
local protected={
    [42065]=true,[42066]=true,[42067]=true,[42069]=true,[70033]=true,
    ["人头落地"]=true,["玛拉塞希尔的鬼魂"]=true,["天外陨星"]=true,
    ["枯萎的洞穴"]=true,["搜寻者的灭亡"]=true,
    ["Falling the Fallen"]=true,["Ghosts of Maras’ethil"]=true,
    ["Heaven Falling Down"]=true,["The Withered Den"]=true,["The Seeker's Demise"]=true,
}
function N:SkipMapObjectives(id,name)
    if protected[id] or protected[name] then return true end
    if method(pfQuest,"TurtleSafeQuestID") then
        local ok,result=pcall(pfQuest.TurtleSafeQuestID,pfQuest,id,name)
        if not ok or result then return true end
    end
    if method(pfQuest,"TurtleUnsafeQuest") then
        local ok,result=pcall(pfQuest.TurtleUnsafeQuest,pfQuest,id,name)
        if not ok or result then return true end
    end
end

function N.JournalTitle(index)
    if method(pfQuestCompat,"GetQuestLogTitle") then
        local ok,name,level,tag,header,folded,done=pcall(pfQuestCompat.GetQuestLogTitle,index)
        if ok and type(name)=="string" and (header or tonumber(level)) then
            return name,level,tag,header,folded,done
        end
    end
    return GetQuestLogTitle(index)
end

-- 日志对勾和经验汇总只认显式完成标志。探索等任务也可能没有计数目标。
function N.JournalComplete(done)
    return done==1 or done==true
end

-- 只读索引。序号会被复用，点击时必须再次核对标题。
function N:JournalIDs()
    local lookup={names={}}
    for id,q in pairs(P.Log() or empty) do
        local number=idOf(id)
        local index=tab(q) and idOf(q.qlogid)
        if index and number and type(q.title)=="string" then
            lookup[index],lookup.names[index]=number,q.title
        end
    end
    return lookup
end

-- 日志和地图各自保留上次绘制的快照。只比较内容，包含任务被移除的情况。
function N:ChangedJournalIDs(old)
    local lookup=self:JournalIDs()
    for i,name in pairs(lookup.names) do
        if old[i]~=lookup[i] or old.names[i]~=name then return lookup end
    end
    for i in pairs(old.names) do
        if not lookup[i] then return lookup end
    end
end

function N.JournalID(index,name,lookup)
    if lookup then return lookup.names[index]==name and lookup[index] or nil end
    for id,q in pairs(P.Log() or empty) do
        if tab(q) and idOf(q.qlogid)==index and q.title==name and idOf(id) then return idOf(id) end
    end
end

-- GetQuestIDs 可能改变原生日志选中项，只有显式定位可以走这里。
function P.SelectedID(index)
    if not method(pfDatabase,"GetQuestIDs") or GetQuestLogSelection()~=index then return end
    local ok,ids=pcall(pfDatabase.GetQuestIDs,pfDatabase,index)
    if GetQuestLogSelection()~=index then
        -- 换版后若查询中途失败，不能把地图操作交给错误的任务。
        if SelectQuestLogEntry then SelectQuestLogEntry(index) end
        return
    end
    if ok and tab(ids) then return idOf(ids[1]) end
end

function P.InsertLink(id,name)
    if method(pfQuestCompat,"InsertQuestLink") then
        return pcall(pfQuestCompat.InsertQuestLink,id or 0,name)
    end
end

local function formatted(text,fallback)
    if type(text)=="string" and method(pfDatabase,"FormatQuestText") then
        local ok,result=pcall(pfDatabase.FormatQuestText,pfDatabase,text)
        if ok and type(result)=="string" then return result end
    end
    return fallback
end
function P.Detail(id,body,objective)
    local db=tab(pfDB) and tab(pfDB.quests)
    if not db or not id then return body,objective end
    local lang=P.Language()
    local translated=tab(db[lang]) and tab(db[lang][id])
    local entry=translated or (tab(db.loc) and tab(db.loc[id]))
    if entry then
        if translated or not body then body=formatted(entry.D,body) end
        if translated or not objective then objective=formatted(entry.O,objective) end
    end
    return body,objective
end

function P.WorldPin(pin)
    return method(pin,"IsShown") and pin:IsShown() and method(pin,"GetParent")
        and pin:GetParent()==WorldMapButton and method(pin,"GetAlpha")
end
function P.Clickable(pin)
    return method(pfMap,"NodeClick") and method(pin,"GetScript") and method(pin,"SetScript")
        and pin:GetScript("OnClick")==pfMap.NodeClick
end
function P.HasHover() return method(pfMap,"NodeEnter") end
function P.TooltipOwner(pin)
    if not P.HasHover() or not method(pin,"GetParent") or pin:GetParent()~=WorldMapButton
        or not method(pin,"GetScript") then return false end
    local enter=pin:GetScript("OnEnter")
    if enter==pfMap.NodeEnter then return true end
    -- 新版 BuildNode 动态转发 NodeEnter。只承认 pfMap 自己注册的地图按钮。
    if type(enter)=="function" and pin.worldmap and tab(pin.node) and method(pin,"GetName") then
        local _,_,index=string.find(pin:GetName() or "","^pfMapPin(%d+)$")
        return index and (P.Pins() or empty)[tonumber(index)]==pin
    end
end

-- 共享图钉的顶层 questid 只代表其中一个任务。跳过未知节点，保留同组有效条目。
local function nextNode(nodes,key)
    while true do
        local k,meta=next(nodes,key)
        if k==nil then return end
        local id=tab(meta) and idOf(meta.questid)
        if id then return k,id,meta end
        key=k
    end
end
function P.Nodes(pin)
    return nextNode,tab(pin.node) or empty,nil
end
function P.Matches(pin,id)
    if not tab(pin.node) then return idOf(pin.questid)==id end
    for _,qid in P.Nodes(pin) do if qid==id then return true end end
end

-- 只有可识别的单一刷新点才允许暂时隐藏原贴图。未知回调和聚合图钉保持原样。
function P.Texture(pin)
    local tex=pin.tex
    if method(tex,"GetAlpha") and method(tex,"SetAlpha") then return tex end
end
function P.AreaPoint(pin)
    -- Turtle 掉落面板保存原点击函数。只允许区域绘制，不接管包装器的点击。
    local loot=method(pfMap,"NodeClick") and tab(pin) and pin.worldmap and pin.spawnid
        and pin.lootPanelOriginalClick==pfMap.NodeClick and method(pin,"GetScript")
        and type(pin:GetScript("OnClick"))=="function"
    if not (loot or P.Clickable(pin)) or not tab(pin.node) or pin.texture or pin.cluster or pin.arrow
        or pin.func or pin.icon or pin:GetAlpha()==0 or not P.Texture(pin)
        or (pin.pic and (not method(pin.pic,"IsShown") or pin.pic:IsShown())) then return end
    local first,meta=next(pin.node)
    if not first or next(pin.node,first) or not tab(meta) or meta.texture or meta.cluster
        or (meta.addon and meta.addon~="PFQUEST")
        or (meta.QTYPE and (type(meta.QTYPE)~="string" or not string.find(meta.QTYPE,"OBJECTIVE",1,true))) then return end
    local id=idOf(meta.questid)
    local log=id and tab((P.Log() or empty)[id])
    local index=log and idOf(log.qlogid)
    if not index or type(log.title)~="string" then return end
    local x,y=tonumber(meta.x),tonumber(meta.y)
    if x and y and x>=0 and x<=100 and y>=0 and y<=100 then return id,index,log.title,x,y,meta end
end

-- 与 IndexPins 共用 pfQuest 的物品 / 生物名称。采集同一物品的不同掉落来源
-- 可以共用轮廓，但同一任务的不同目标、地图和目标类型不能互相连通。
function P.AreaGoal(meta)
    local kind=meta.QTYPE or ""
    local items=type(meta.item)=="table" and meta.item or {meta.item}
    local names,keys={},{}
    for _,name in pairs(items) do
        if type(name)=="string" and name~="" then
            names[name]=true
            table.insert(keys,name)
        end
    end
    table.sort(keys)
    local source=meta.spawnid or meta.spawn or ""
    if keys[1] and (kind=="" or string.find(kind,"ITEM_OBJECTIVE",1,true)) then
        source=table.concat(keys,"\031")
    elseif meta.itemid and string.find(kind,"ITEM_OBJECTIVE",1,true) then
        source=meta.itemid
    end
    local key=tostring(meta.zone or "").."\030"..kind.."\030"..tostring(source)
    return key,names
end

local function filterOffers(offers,level)
    local db=tab(pfDB) and tab(pfDB.quests)
    if not next(offers) or not method(pfDatabase,"QuestFilter") then return offers end
    if not method(pfDatabase,"GetBitByClass")
        or not method(pfDatabase,"GetBitByRace") or not db or not tab(db.data)
        or not P.Log() or not tab(pfQuest_history) or not tab(pfQuest_config) then return {} end
    local _,class=UnitClass("player")
    local _,race=UnitRace("player")
    local classOK,pc=pcall(pfDatabase.GetBitByClass,pfDatabase,class)
    local raceOK,pr=pcall(pfDatabase.GetBitByRace,pfDatabase,race)
    if not classOK or not raceOK or not pc or not pr then return {} end
    for id in pairs(offers) do
        local ok,allowed
        if db.data[id] then ok,allowed=pcall(pfDatabase.QuestFilter,pfDatabase,id,level,pc,pr) end
        if not ok or (allowed~=true and allowed~=1) then offers[id]=nil end
    end
    return offers
end

-- 任务整体和每种目标分别限额。后出现的目标不会被同任务的密集刷新点挤掉。
local function appendPin(pins,pin)
    local n=table.getn(pins)
    if n<32 and pins[n]~=pin then pins[n+1]=pin end
end

local function indexGoal(pins,kind,name,pin)
    if type(name)~="string" or name=="" then return end
    local byName=pins[kind]
    if not byName then byName={} pins[kind]=byName end
    local group=byName[name]
    if not group then group={} byName[name]=group end
    appendPin(group,pin)
end

function P.IndexPins(areas)
    applyOcto()
    local targets,offers={},{}
    local log=P.Log() or empty
    local level=UnitLevel("player") or 0
    local build=areas and areas:Begin()
    for _,pin in ipairs(P.Pins() or empty) do
        if P.WorldPin(pin) and tab(pin.node) then
            if build then areas:Add(pin) end
            for _,id,meta in P.Nodes(pin) do
                -- 每个任务只缓存前 32 个不同的点，与地图脉冲池上限一致。
                local pins=targets[id]
                if not pins then pins={} targets[id]=pins end
                appendPin(pins,pin)
                if tab(log[id]) then
                    if meta.spawn then indexGoal(pins,"monster",meta.spawn,pin) end
                    if type(meta.item)=="table" then
                        for _,name in pairs(meta.item) do indexGoal(pins,"item",name,pin) end
                    elseif meta.item then indexGoal(pins,"item",meta.item,pin) end
                end
                if (meta.QTYPE=="NPC_START" or meta.QTYPE=="OBJECT_START") and type(meta.quest)=="string"
                    and not meta.qlogid and offerLevels(id,meta)<=level and prerequisites(id) then
                    offers[id]=meta
                end
            end
        end
    end
    if build then areas:Finish() end
    -- 手动查询也会留下起始点，只对本区去重后的候选检查前置条件。
    return targets,filterOffers(offers,level)
end

-- 不把可复用的节点对象交给任务详情。只导出列表所需的文本和等级。
function P.Offer(id,meta,pins)
    if (tab(pfQuest_history) and pfQuest_history[id]) or (P.Log() or empty)[id]
        or type(meta.quest)~="string" or not prerequisites(id) then return end
    local detail=type(meta.description)=="string" and meta.description or meta.spawn
    local minimum,level=offerLevels(id,meta)
    return {id=id,name=meta.quest,level=level,minLevel=idOf(minimum),
        detail=type(detail)=="string" and detail or nil,pinned=pins}
end

function P.Button(key)
    local b=tab(pfQuest) and pfQuest[key]
    if method(b,"Click") then return b end
end
function P.Enabled(key)
    local b=P.Button(key)
    if not b then return false end
    if b.IsEnabled==nil then return true end
    if not method(b,"IsEnabled") then return false end
    local ok,value=pcall(b.IsEnabled,b)
    return ok and (value==true or value==1)
end
function P.OnlineWidth()
    local b=P.Button("buttonOnline")
    if method(b,"IsShown") and method(b,"GetWidth") and b:IsShown() then return tonumber(b:GetWidth()) end
end
function P.Click(key)
    if not P.Enabled(key) then return false end
    local b=P.Button(key)
    local ok=pcall(b.Click,b)
    return ok
end

-- 原生 QUEST_LOG_UPDATE 早于 pfQuest 的延迟扫描。pfQuest 每轮交换两张表，
-- 即使内容不变也会换表，不能用表地址判断任务序号是否变化。
function P.BindJournal(refresh)
    if method(pfQuest,"UpdateQuestlog") then N:After(pfQuest,"UpdateQuestlog",refresh) end
end

function P.BindMap(focus,refresh)
    local button=P.Button("buttonShow")
    if method(button,"GetScript") and method(button,"SetScript")
        and type(button:GetScript("OnClick"))=="function" then HookScript(button,"OnClick",focus) end
    if P.HasUpdates() then N:After(pfMap,"UpdateNodes",refresh) end
end
function P.Refresh()
    if P.HasUpdates() then pcall(pfMap.UpdateNodes,pfMap) end
end

function P.Dropdown()
    local d=pfQuestMapDropdown
    if method(d,"GetName") and method(d,"GetScript") and method(d,"SetScript") and method(d,"IsShown")
        and method(d,"GetEffectiveScale") and method(d,"GetWidth") and method(d,"ClearAllPoints")
        and method(d,"SetPoint") and method(d,"GetFrameLevel") then return d end
end
function P.DropParts()
    local b,f=pfQuestMapDropdownButton,pfQuestMapDropdownText
    if method(b,"GetNormalTexture") and method(b,"GetPushedTexture") and method(b,"GetHighlightTexture")
        and method(b,"GetDisabledTexture") and method(b,"GetScript") and method(b,"SetScript")
        and method(b,"ClearAllPoints") and method(b,"SetPoint") and method(b,"SetWidth") and method(b,"SetHeight")
        and method(f,"SetFont") and method(f,"SetShadowOffset") and method(f,"SetTextColor")
        and method(f,"ClearAllPoints") and method(f,"SetPoint") and method(f,"SetWidth") and method(f,"SetJustifyH") then
        return b,f
    end
end
function P.Tracker()
    local t=tab(pfQuest) and pfQuest.tracker
    if t==pfQuestMapTracker and method(t,"IsVisible") and method(t,"GetFrameStrata") and method(t,"SetFrameStrata")
        and method(t,"GetEffectiveScale") and method(t,"GetLeft") and method(t,"GetRight")
        and method(t,"GetTop") and method(t,"GetBottom") then return t end
end
function P.Diameter(inside,zoom)
    local sizes=tab(pfMap) and tab(pfMap.minimap_zoom)
    local row=sizes and tab(sizes[inside and 0 or 1])
    local n=row and tonumber(row[zoom])
    if n and n>0 then return n end
end
function P.MiniPins() return tab(pfMap) and tab(pfMap.mpins) end
function P.MiniPin(pin)
    return method(pin,"IsVisible") and pin:IsVisible() and method(pin,"GetAlpha") and pin:GetAlpha()>0
        and method(pin,"GetParent") and pin:GetParent()==Minimap and method(pin,"GetCenter")
        and method(pin,"GetWidth") and method(pin,"GetEffectiveScale")
end

function P.GoalName(text,pattern)
    local api=tab(pfUI) and pfUI.api
    if not pattern or not method(api,"SanitizePattern") then return end
    local ok,pat=pcall(api.SanitizePattern,pattern)
    if not ok or type(pat)~="string" then return end
    local found,_,_,name=pcall(string.find,text,pat)
    if found then return name end
end

function P.GoalPins(active,kind,name)
    local matched={}
    for _,pin in ipairs(active.pins) do
        for _,id,meta in P.Nodes(pin) do
            if id==active.id then
                local match=kind=="monster" and meta.spawn==name
                if kind=="item" and meta.item==name then match=true end
                if kind=="item" and tab(meta.item) then
                    for _,item in pairs(meta.item) do
                        if item==name then match=true break end
                    end
                end
                if match then table.insert(matched,pin) break end
            end
        end
    end
    return matched[1] and matched or active.pins
end

-- 单项目标查询只读数据库。SearchQuestID 会过滤完成项、加入交付点并改写共享图钉。
local sources={I="items",U="units",O="objects",A="areatrigger",Z="zones",IR="items"}
local function dbRow(kind,id,field)
    local db=tab(pfDB) and tab(pfDB[kind])
    local rows=db and tab(db[field or "data"])
    return rows and rows[id]
end

-- 接取和交付共用同一套名称解析。没有唯一人名或物件名时不猜测。
local function endpoint(id,field)
    local quest=id and tab(dbRow("quests",id))
    local ends=quest and tab(quest[field])
    if not ends then return end
    local name
    for kind,targets in pairs(ends) do
        if (kind~="U" and kind~="O") or not tab(targets) then return end
        for _,key in pairs(targets) do
            local source=sources[kind]
            local lang=P.Language()
            local value=(lang and dbRow(source,key,lang)) or dbRow(source,key,"loc")
            if type(value)~="string" or value=="" or (name and name~=value) then return end
            name=value
        end
    end
    return name
end
function P.TurnIn(id) return endpoint(id,"end") end
function P.Giver(id) return endpoint(id,"start") end

-- 只显示当前地图实际发布的接取点。多个不同位置不擅自选取其中一个。
function P.OfferLocation(q)
    local x,y
    for _,pin in ipairs(q.pinned or empty) do
        for _,id,m in P.Nodes(pin) do
            if id==q.id and (m.QTYPE=="NPC_START" or m.QTYPE=="OBJECT_START") then
                local a,b=tonumber(m.x),tonumber(m.y)
                if a and b and a>=0 and a<=100 and b>=0 and b<=100 then
                    if x and (x~=a or y~=b) then return end
                    x,y=a,b
                end
            end
        end
    end
    if x then return format("%.1f, %.1f",x,y) end
end
local function objectiveName(goal)
    local pattern=goal.kind=="monster" and QUEST_MONSTERS_KILLED or goal.kind=="item" and QUEST_OBJECTS_FOUND
    local name=P.GoalName(goal.text,pattern)
    if type(name)~="string" or name=="" then name=N:JournalProgress(goal.text) end
    return (string.gsub(name,"^%s*(.-)%s*$","%1"))
end

-- 完成后日志序号仍有效，任务目标在数据库中的顺序却未必与客户端一致。
-- 优先按同一任务内的名称匹配，只有同类目标唯一时才允许用类型消歧。
local function matchGoal(q,goal,id,name)
    local quest=tab(dbRow("quests",id))
    local obj=quest and tab(quest.obj)
    if not obj then return end
    local best,score,tied
    for kind,db in pairs(sources) do
        for _,key in pairs(tab(obj[kind]) or empty) do
            local key=idOf(key)
            if key then
                local loc=dbRow(db,key,"loc")
                local native=dbRow(db,key,GetLocale())
                local item=kind=="I" or kind=="IR"
                local sameType=goal.kind=="item" and item or goal.kind=="monster" and (kind=="U" or kind=="O")
                    or goal.kind=="object" and (kind=="O" or item)
                    or goal.kind=="event" and (kind=="A" or kind=="Z")
                local exact=loc==name or native==name or dbRow(db,key,"enUS")==name
                local embedded=type(loc)=="string" and loc~="" and string.find(goal.text,loc,1,true)
                local rank=(exact and 8 or embedded and 4 or 0)+(sameType and 2 or 0)
                if goal.kind=="item" and kind=="I" then rank=rank+1 end
                if not best or rank>score then
                    best,score,tied={kind=kind,id=key},rank,false
                elseif rank==score and (best.kind~=kind or best.id~=key) then tied=true end
            end
        end
    end
    if not best or tied then return end
    if score<4 then
        for _,other in ipairs(q.goals or empty) do
            if other.slot~=goal.slot and (score==0 or other.kind==goal.kind) then return end
        end
    end
    return best
end

-- 41642 的物品 41687 在本地 Turtle 库只有名称。来源为 OctoWoW 任务页的实测坐标。
-- https://octowow.st/db/?quest=41642  仅补这一目标，不伪造掉落率或改写同名 NPC。
local function locket(q,id,goal)
    return (id==41642 or (not id and (q.name=="孤单的阿诺德" or q.name=="Lonesome Arnold")))
        and (goal.kind=="item" or goal.kind=="object") and goal.slot==1
        and table.getn(q.goals)==1
end

function P.GoalTarget(q,goal,click)
    local id=q.id
    if not id and click then id=P.SelectedID(q.index) end
    if N:SkipMapObjectives(id,q.name) then return end
    local name=objectiveName(goal)
    local target=matchGoal(q,goal,id,name)
    if locket(q,id,goal) and (not target or target.id==41687) then
        target={kind="I",id=41687,point={35.9,43.3,5581}}
    end
    if target then
        target.name=name
        if target.kind=="I" or target.kind=="IR" then target.item=target.id end
    end
    return target
end

function P.GoalZone(zone)
    local name=dbRow("zones",zone,"loc")
    if type(name)=="string" then return name end
    if zone==5581 then return GetLocale()=="zhCN" and "北风领" or "Northwind" end
end

-- 仅在点击时展开坐标。按区去重，区内先保留直接命中的来源，排除零掉率。
function P.GoalLocations(target)
    local zones,seen={},{}
    local function add(x,y,z)
        if not idOf(z) or type(x)~="number" or type(y)~="number"
            or x<0 or x>100 or y<0 or y>100 or (x==0 and y==0) then return end
        local key=z..":"..x..":"..y
        if seen[key] then return end
        seen[key]=true
        if not zones[z] then zones[z]={} end
        table.insert(zones[z],{x,y})
    end
    local function spawn(kind,id)
        local data=tab(dbRow(sources[kind],id))
        if not data then return end
        if kind=="Z" then add(data[4],data[5],data[1]) return end
        for _,pos in pairs(tab(data.coords) or empty) do
            if tab(pos) then add(pos[1],pos[2],pos[3]) end
        end
    end
    local function loot(data,ref)
        if not tab(data) then return end
        for _,kind in ipairs({"U","O"}) do
            for id,chance in pairs(tab(data[kind]) or empty) do
                if ref or (tonumber(chance) or 0)>0 then spawn(kind,id) end
            end
        end
    end
    if target.point then add(unpack(target.point))
    elseif target.kind=="I" then
        local item=tab(dbRow("items",target.id)) or empty
        loot(item)
        for ref,chance in pairs(tab(item.R) or empty) do
            if (tonumber(chance) or 0)>0 then loot(dbRow("refloot",ref),true) end
        end
        for vendor in pairs(tab(item.V) or empty) do spawn("U",vendor) end
    elseif target.kind=="IR" then
        for key in pairs(tab(dbRow("quests-itemreq",target.id)) or empty) do
            if type(key)=="number" then spawn(key<0 and "O" or "U",math.abs(key)) end
        end
    else spawn(target.kind,target.id) end
    return zones
end
