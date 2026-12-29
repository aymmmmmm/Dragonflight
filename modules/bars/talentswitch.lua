-- Device intent is established by its actual gossip choices, not localized
-- success strings or a mouse hook. Only a new, unique final build can commit.
local A = DFUI.ActionProfiles
local watcher
local pending
local notice = A.Message

function A.Unbind(name)
    local db = A.DB()
    local links = db.links
    for slot, profile in pairs(links) do
        if profile == name then links[slot] = nil end
    end
    if not next(links) then db.enabled=false end
    if A.Refresh then A.Refresh() end
end

local function readBuild()
    if GetNumTalentTabs() ~= 3 then return end
    local totals, ranks = {}, {}
    for t=1,3 do
        local title, _, points = GetTalentTabInfo(t)
        local count = GetNumTalents(t)
        if not title or not points or not count or count < 1 then return end
        local sum = 0
        for i=1,count do
            local _, _, _, _, rank = GetTalentInfo(t,i)
            if not rank then return end
            sum = sum + rank
            table.insert(ranks, tostring(rank))
        end
        if sum ~= points then return end
        totals[t] = tostring(points)
    end
    return table.concat(totals,"/"), table.concat(ranks,",")
end

local function deviceOptions()
    local npc = GossipFrameNpcNameText and GossipFrameNpcNameText:GetText()
    if npc and npc ~= "" and npc ~= "地精洗脑装置" and npc ~= "地精洗腦裝置"
        and npc ~= "Goblin Brainwashing Device" then return end
    local options, choices = {GetGossipOptions()}, {}
    for i=1,table.getn(options),2 do
        local line = options[i] or ""
        local _,_,slot = string.find(line, "启用第%s*(%d+)%s*天赋")
        if not slot then _,_,slot = string.find(line, "啟用第%s*(%d+)%s*天賦") end
        if not slot then _,_,slot = string.find(line, "Activate%s+(%d+)%a*%s+Specialization") end
        local _,_,a,b,c = string.find(line, "%(%s*(%d+)%s*/%s*(%d+)%s*/%s*(%d+)%s*%)")
        if slot and a then choices[tonumber(slot)] = a.."/"..b.."/"..c end
    end
    if next(choices) then return choices end
end

local transient = {"GOSSIP_CLOSED","CHARACTER_POINTS_CHANGED","SPELLS_CHANGED",
    "LEARNED_SPELL_IN_TAB","ACTIONBAR_SLOT_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD"}
local function cancel()
    pending = nil
    if not watcher then return end
    watcher:Hide()
    for _, e in ipairs(transient) do watcher:UnregisterEvent(e) end
end
A.Cancel = cancel
local function deviceEvent()
    if event == "GOSSIP_SHOW" then
        if pending then cancel() end
        local points = deviceOptions()
        if not points then return end
        local db = A.DB()
        db.points = points
        if A.Refresh then A.Refresh() end
        if not db.enabled or not next(db.links) or not A.Profiles() or A.Blocked() then return end
        local total, ranks = readBuild()
        if not total then notice("无法读取完整天赋，已取消自动加载。") return end
        local snapshot, err = A.Capture()
        if not snapshot then notice(err.."，已取消自动加载。") return end
        pending = {points=points, initial=ranks, total=total, snapshot=snapshot}
        for _, e in ipairs(transient) do watcher:RegisterEvent(e) end
        return
    end
    if not pending then return end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_LEAVING_WORLD" then
        cancel()
    elseif event == "GOSSIP_CLOSED" then
        if not pending.closed then
            pending.closed = GetTime()
            pending.nextCheck = pending.closed
            watcher:Show()
        end
    else
        pending.stable = nil
    end
end

local function deviceUpdate()
    local p, now = pending, GetTime()
    if not p or not p.closed or now < p.nextCheck then return end
    p.nextCheck = now + 0.08
    if not DFUI.tempDB.Bars.enabled or not A.DB().enabled or A.Blocked() then cancel() return end
    local total, ranks = readBuild()
    if now-p.closed > 5 then
        cancel()
        if p.error then notice("未自动加载："..p.error) end
        return
    end
    if not total or ranks == p.initial or total == "0/0/0" then p.stable = nil return end
    if p.stable ~= ranks then
        p.stable, p.since = ranks, now
        return
    end
    if now-p.since < 0.18 then return end
    local slot
    for n, points in pairs(p.points) do
        if total == points then
            if slot or total == p.total then
                cancel()
                notice("天赋点数相同，无法确认编号，请手动加载。")
                return
            end
            slot = n
        end
    end
    if not slot then p.error = "加点与装置记录不符" return end
    local db = A.DB()
    local name = db.links[slot]
    local list = name and A.Profiles()
    local profile = list and list[name]
    if not profile then cancel() return end
    local ready, reason = A.Ready(profile)
    if not ready then
        p.error = reason
        p.nextCheck = now + .25
        return
    end
    -- Unregister first: our own PlaceAction events cannot trigger another load.
    cancel()
    A.Load(name, p.snapshot)
end

-- Manual profile access and the saved links survive when Bars is disabled.
-- Only the active action bars may schedule automatic slot replacement.
function A.WatchTalents()
    if watcher or not DFUI.tempDB.Bars.enabled then return end
    watcher = CreateFrame("Frame")
    watcher:Hide()
    watcher:RegisterEvent("GOSSIP_SHOW")
    watcher:SetScript("OnEvent", deviceEvent)
    watcher:SetScript("OnUpdate", deviceUpdate)
end
