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
    if x and y and x>=0 and x<=100 and y>=0 and y<=100 then return id,index,log.title,x,y end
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
                    and not meta.qlogid and (tonumber(meta.qmin) or 0)<=level then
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
        or type(meta.quest)~="string" then return end
    local detail=type(meta.description)=="string" and meta.description or meta.spawn
    return {id=id,name=meta.quest,level=tonumber(meta.qlvl) or 0,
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
