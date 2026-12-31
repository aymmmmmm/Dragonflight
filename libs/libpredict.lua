-- ═══════════════════════════════════════════════════════════════
-- libpredict - 治疗预读库 (DFUI 移植版)
-- 来源: pfUI libs/libpredict.lua / credit to shagu
--
-- 机制: 缓存每个法术(按等级)上一次的实测治疗量; 施法开始时按缓存值
--       本地记账并广播。换装/加天赋会给缓存打脏标记, 下次施放重新学习。
--       好处是零维护, 自动适配 Turtle 改过的数值。
--
-- 协议: 兼容全服事实标准 HealComm (vanilla legacy 格式), prefix "HealComm"
--
-- 注意: 本版不做 HoT 追踪(DFUI 的 auras 模块已负责 buff 计时), 也不做
--       复活的 UI 显示, 但保留复活消息的接收记账以维持协议兼容。
-- ═══════════════════════════════════════════════════════════════
-- ⚠ 与其他 libs 一致, 本文件不做 setfenv, 直接跑在真正的 _G。
-- 这不是风格问题而是必需: 下面要替换 CastSpell/CastSpellByName/UseAction/
-- SpellTargetUnit 四个全局函数, 若在 setfenv 环境里赋值, 只会写进 DFUI.env 表, 真正的全局函数
-- 根本不会被 hook 到, 施法记录会静默失效。
DFUI_Libs = DFUI_Libs or {}

-- 防重复加载 (1.12 /reload 不销毁 frame)
if DFUI_Libs.libpredict then return end

local heals, ress = {}, {}
-- 受法者已是账本的键。施法者只作排除无关血量事件的提示，新增即时登记，
-- 删除后允许暂时多核验旧姓名，轮询清理时按仍然有效的记录重建。
local casters = {}
local spell_queue = {}
local away
local realm = GetRealmName()
local player = UnitName("player")
local cache = {}
-- 治疗量存档的版本。版本不符时清空已学到的治疗量并重新学习
local CACHE_VERSION = 2
local gear_string = ""

-- cmatch: 战斗日志格式串匹配。复用 libcast 的格式编译: 转义字面字符, %s 用非贪婪匹配,
-- 按位置参数还原顺序。中文格式里目标名和数字之间没有分隔, 贪婪匹配会吃掉治疗量的前几位。
local function cmatch(str, pattern)
    local fmt = str and DFUI_Libs.libcast:LogFormat(pattern)
    if not fmt then return end
    local first, _, a, b, c = string.find(str, fmt.pattern)
    if not first then return end
    local values = { a, b, c }
    return values[fmt[1]], values[fmt[2]], values[fmt[3]]
end

-- SplitMsg: 1.12 没有 strsplit, 这里做保留空段的精确切分
local function SplitMsg(str, sep)
    local out, pos = {}, 1
    while true do
        local s, e = string.find(str, sep, pos, true)
        if not s then
            table.insert(out, string.sub(str, pos))
            break
        end
        table.insert(out, string.sub(str, pos, s - 1))
        pos = e + 1
    end
    return out
end

-- 治疗祷言: 群疗, 需要对全小队分别记账
local PRAYER_OF_HEALING
do
    local locales = {
        ["deDE"] = "Gebet der Heilung",
        ["enUS"] = "Prayer of Healing",
        ["esES"] = "Rezo de curación",
        ["frFR"] = "Prière de soins",
        ["koKR"] = "치유의 기원",
        ["ruRU"] = "Молитва исцеления",
        ["zhCN"] = "治疗祷言",
        ["zhTW"] = "治療禱言",
    }
    PRAYER_OF_HEALING = locales[GetLocale()] or locales["enUS"]
end

local libpredict = CreateFrame("Frame", "DFUI_HealPredict", UIParent)
local U=DFUI_Libs.libunitscan
local function deadOrGhost(unit)
    return U.PendingDeath(libpredict,unit) or UnitIsDeadOrGhost(unit)
end

-- ═══ 接收端 ═══

libpredict:SetScript("OnEvent", function()
    if event == "CHAT_MSG_ADDON" and (arg1 == "HealComm" or arg1 == "CTRA") then
        -- 自己的直接治疗已在本地记账。过期回声可能撤掉下一次读条。
        if arg1 == "HealComm" and arg4 == player and libpredict.sender.enabled
            and type(arg2) == "string" and not string.find(arg2, "^Resurrection/") then return end
        libpredict:ParseChatMessage(arg4, arg2, arg1)
    end
end)

function libpredict:ParseComm(sender, msg)
    local msgtype, target, heal, time

    if msg == "Healstop" or msg == "GrpHealstop" or msg == "HealStop" or msg == "GrpHealStop" then
        msgtype = "Stop"
    elseif msg == "Resurrection/stop/" then
        msgtype = "RessStop"
    elseif msg then
        local o = SplitMsg(msg, "/")
        if o and o[1] and o[2] then
            if o[1] == "GrpHealdelay" or o[1] == "Healdelay" then
                msgtype, time = "Delay", o[2]
            end

            if o[1] == "Resurrection" and o[2] ~= "" then
                msgtype, target = "Ress", o[2]
            end

            if o[1] == "Heal" and o[2] ~= "" then
                msgtype, target, heal, time = "Heal", o[2], o[3], o[4]
            end

            if o[1] == "GrpHeal" and o[2] ~= "" then
                msgtype, target, heal, time = "Heal", {}, o[2], o[3]
                for i = 4, 8 do
                    if o[i] and o[i] ~= "" then table.insert(target, o[i]) end
                end
            end

            -- Reju/Renew/Regr 是 HoT 消息, 本版不追踪 HoT, 忽略之
            -- (不能落到上面任何分支, 否则会被误当成直接治疗)
        end
    end

    return msgtype, target, heal, time
end

-- A delayed start can arrive after UNIT_FLAGS has already emptied the
-- ledger. Only reject a known, currently unavailable member. Unknown senders
-- and recipients still work with older HealComm relays and partial rosters.
local members
local replaceGroup
local function indexMembers()
    local roster={}
    local function index(unit)
        local who=UnitName(unit)
        if who and who~="" then roster[who]=unit end
    end
    for i=1,GetNumRaidMembers() do index("raid"..i) end
    for i=1,GetNumPartyMembers() do index("party"..i) end
    index("player")
    members=roster
end
local function unavailable(name,resurrect)
    if not members then indexMembers() end
    local unit=members[name]
    if not unit then return end
    -- Slots may move before the roster event. Resolve the new position
    -- once on a confirmed mismatch. Unknown relay names stay inexpensive.
    if UnitName(unit)~=name then
        indexMembers()
        unit=members[name]
        if not unit or UnitName(unit)~=name then return end
    end
    if UnitIsConnected and not UnitIsConnected(unit) then return true end
    if resurrect then return not deadOrGhost(unit) end
    return deadOrGhost(unit)
end
function libpredict:ParseChatMessage(sender, msg, comm)
    if away or type(sender) ~= "string" or sender == "" or type(msg) ~= "string" then return end
    local msgtype, target, heal, time

    if comm == "HealComm" then
        msgtype, target, heal, time = libpredict:ParseComm(sender, msg)
    elseif comm == "CTRA" then
        local _, _, cmd, ctratarget = string.find(msg, "(%a+)%s?([^#]*)")
        if cmd and ctratarget and cmd == "RES" and ctratarget ~= "" and ctratarget ~= UNKNOWN then
            msgtype = "Ress"
            target = ctratarget
        end
    end

    if msgtype == "Stop" and sender then
        libpredict:HealStop(sender)
        return
    elseif (msgtype == "RessStop" or msg == "RESNO") and sender then
        libpredict:RessStop(sender)
        return
    elseif msgtype == "Delay" and time then
        libpredict:HealDelay(sender, time)
    elseif msgtype == "Heal" and target and heal and time then
        if unavailable(sender) then return end
        if type(target) == "table" then
            replaceGroup(sender,target,heal,time)
        elseif not unavailable(target) then
            libpredict:Heal(sender, target, heal, time)
        end
    elseif msgtype == "Ress" and not unavailable(sender) and not unavailable(target,true) then
        -- A delayed start for a member who has already revived must not
        -- light up their next death within the 12-second resurrection window.
        libpredict:Ress(sender, target)
    end
end

-- ═══ 记账 API ═══

-- 独立使用记账 API 时也回收过期数据，无需常驻计时器。
local nextCleanup=0
local function added(self,sender)
    casters[sender]=true
    if self.OnHealAdded then self.OnHealAdded() return end
    local now=GetTime()
    if now>=nextCleanup then
        nextCleanup=now+5
        self:Sweep()
    end
end

local function removed(self,targets)
    local notify = rawget(self, "OnHealRemoved") or self.OnHealAdded
    if notify then notify(targets) end
end

local function validHeal(amount,duration)
    -- 协议以毫秒计，拒绝损坏的负值、溢出和会让轮询器永久运行的时间。
    return amount and amount>0 and amount<=2147483647 and duration and duration>0 and duration<=60000
end

function libpredict:Heal(sender, target, amount, duration)
    amount,duration=tonumber(amount),tonumber(duration)
    if not sender or not target or not validHeal(amount,duration) then return end

    local expires=duration / 1000 + GetTime()
    local senders=heals[target]
    if not senders then senders={} heals[target]=senders end
    local entry=senders[sender]
    if entry then entry[1],entry[2]=amount,expires
    else senders[sender]={amount,expires} end

    -- 唤醒轮询器 (它在没有任何预读时会自己睡掉)
    added(self,sender)
end

local function removeSender(records, sender, keep)
    local changed
    for target,senders in pairs(records) do
        if senders[sender] and not (keep and keep[target]) then
            senders[sender]=nil
            changed=changed or {}
            changed[target]=true
            if not next(senders) then records[target]=nil end
        end
    end
    return changed
end

-- GrpHeal carries an entire roster, even if a previous stop was lost.
-- Plain Heal packets can be one part of a multi-target cast on older peers.
function replaceGroup(sender,targets,amount,duration)
    amount,duration=tonumber(amount),tonumber(duration)
    if not targets[1] or not validHeal(amount,duration) then return end
    local keep={}
    for _,name in ipairs(targets) do
        if not keep[name] and not unavailable(name) then
            keep[name]=true
            libpredict:Heal(sender,name,amount,duration)
        end
    end
    local retired=removeSender(heals,sender,keep)
    if retired then removed(libpredict,retired) end
end

function libpredict:HealStop(sender)
    local targets=removeSender(heals,sender)
    if targets then removed(self,targets) end
end

function libpredict:HealDelay(sender, delay)
    delay = tonumber(delay)
    if not delay or delay <= 0 or delay > 60000 then return end
    delay = delay / 1000
    local now = GetTime()
    for _,senders in pairs(heals) do
        local entry = senders[sender]
        if entry and entry[2] > now then entry[2] = math.min(entry[2] + delay, now+60) end
    end
end

function libpredict:Ress(sender, target)
    if not sender or not target then return end
    ress[target] = ress[target] or {}
    ress[target][sender] = GetTime()+12
    added(self,sender)
end

function libpredict:RessStop(sender)
    local targets=removeSender(ress,sender)
    if targets then removed(self,targets) end
end

-- ═══ 公共查询 API ═══
-- 消息只有名字。友方 NPC 和其他玩家的宠物都不能冒用队员身份。
-- 队员在视野外时 UnitIsPlayer 可能没有结果，以明确的队伍位置为准。
local function recipient(unit,name)
    if unit=="player" or string.find(unit,"^party%d+$") or string.find(unit,"^raid%d+$") then return true end
    local petToken=unit=="pet" or string.find(unit,"^partypet%d+$")
    if not petToken and UnitIsPlayer and UnitIsPlayer(unit) then return true end
    if not petToken and UnitIsUnit then
        for i=0,GetNumPartyMembers() do
            local pet=i==0 and "pet" or "partypet"..i
            if UnitName(pet)==name and UnitIsUnit(unit,pet) then petToken=pet break end
        end
    end
    if petToken then
        -- HealComm has no pet ID. Prefer the named teammate on a collision.
        if name==UnitName("player") then return false end
        for i=0,GetNumPartyMembers() do
            if i>0 and name==UnitName("party"..i) then return false end
            local pet=i==0 and "pet" or "partypet"..i
            if unit~=pet and name==UnitName(pet) and not (UnitIsUnit and UnitIsUnit(unit,pet)) then return false end
        end
        for i=1,GetNumRaidMembers() do if name==UnitName("raid"..i) then return false end end
        return true,true
    end
    return not UnitIsPlayer
end

function libpredict:UnitGetIncomingHeals(unit)
    if not unit or not next(heals) then return 0 end
    local name = UnitName(unit)
    if not name or not heals[name] or not recipient(unit,name) or deadOrGhost(unit)
        or UnitCanAttack and UnitCanAttack("player",unit) or UnitIsConnected and not UnitIsConnected(unit) then return 0 end
    local sumheal = 0

    local now = GetTime()
    for _, entry in pairs(heals[name]) do
        -- Sweep owns expiry so a read cannot hide a pending redraw.
        if entry[2] > now then sumheal = sumheal + entry[1] end
    end
    return sumheal
end

function libpredict:UnitHasIncomingResurrection(unit)
    if not unit or not next(ress) then return nil end
    local name = UnitName(unit)
    if not name or not ress[name] or not recipient(unit,name) or not deadOrGhost(unit)
        or UnitCanAttack and UnitCanAttack("player",unit) or UnitIsConnected and not UnitIsConnected(unit) then return nil end

    local now=GetTime()
    for _, val in pairs(ress[name]) do
        if val>now then return true end
    end
    return nil
end

-- Sweep: 真删过期条目并清掉空壳表, 让 HasAny 可信
-- (pfUI 原版的 events 表只是把时间戳清空, 从不真删 heals 条目, 是无效代码)
-- A stop can coincide with other predictions expiring. Include those
-- recipients in this draw before the last active poller goes to sleep.
function libpredict:Sweep(targets)
    local now = GetTime()
    for sender in pairs(casters) do casters[sender]=nil end
    for name, senders in pairs(ress) do
        for sender,expires in pairs(senders) do
            if expires<=now then
                senders[sender]=nil
                if targets then targets[name]=true end
            else
                casters[sender]=true
            end
        end
        if not next(senders) then ress[name]=nil end
    end
    for name, senders in pairs(heals) do
        local any = false
        for s, rec in pairs(senders) do
            if rec[2] <= now then
                senders[s] = nil
                if targets then targets[name]=true end
            else
                any = true
                casters[s]=true
            end
        end
        if not any then
            heals[name] = nil
            if targets then targets[name]=true end
        end
    end
end

-- 还有没有任何预读在途 —— 轮询器靠它决定是否休眠
function libpredict:HasAny()
    return next(heals) ~= nil or next(ress)~=nil
end

-- ═══ 治疗量缓存 (实测学习) ═══

local function UpdateCache(spell, heal, crit)
    heal = heal and tonumber(heal)
    if not spell or not heal or heal<=0 or heal>2147483647 then return end
    if type(cache[spell])~="table" or type(cache[spell][1])~="number" then cache[spell]=nil end

    if not cache[spell] or cache[spell][2] then
        -- 技能或装备变过, 先把当前测到的值存下来
        cache[spell] = cache[spell] or {}
        cache[spell][1] = crit and heal * 2 / 3 or heal
        cache[spell][2] = crit
    elseif not crit and cache[spell][1] < heal then
        -- 保留能拿到的最好的一次非暴击值
        cache[spell][1] = heal
        cache[spell][2] = nil
    end
end

local resetcache = CreateFrame("Frame")
resetcache:SetScript("OnEvent", function()
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event=="ADDON_LOADED" then
        libpredict:ActivateSender()
        if event ~= "PLAYER_ENTERING_WORLD" then return end
    end
    if not libpredict.sender.enabled then return end
    if event == "PLAYER_ENTERING_WORLD" then
        -- 此时 UnitName/GetRealmName 才保证可用, 刷新一次
        realm = GetRealmName()
        player = UnitName("player")

        -- setfenv 模块的 SavedVariable 必须经 _G 读写, 否则不落盘
        if not realm or realm=="" or not player or player=="" or player==UNKNOWN then cache={} player=nil return end
        if type(_G.DFUI_PredictDB) ~= "table" then _G.DFUI_PredictDB = {} end
        if type(_G.DFUI_PredictDB[realm]) ~= "table" then _G.DFUI_PredictDB[realm] = {} end
        if type(_G.DFUI_PredictDB[realm][player]) ~= "table" then _G.DFUI_PredictDB[realm][player] = {} end
        local saved = _G.DFUI_PredictDB[realm][player]
        if type(saved.heals) ~= "table" or saved.ver ~= CACHE_VERSION then
            saved.heals = {}
            saved.ver = CACHE_VERSION
        end
        cache = saved.heals
    end

    -- 原版 pfUI 这里写成 `event == "X" or "Y"` (后半恒真), 是个 bug, 这里修正
    if event == "UNIT_INVENTORY_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        if event == "UNIT_INVENTORY_CHANGED" and arg1 ~= "player" then return end

        local gear = ""
        for id = 1, 18 do
            gear = gear .. (GetInventoryItemLink("player", id) or "")
        end

        -- 装备没真的变就别清缓存
        if gear == gear_string then return end
        gear_string = gear
    end

    -- 给所有缓存打脏标记, 下次施放时重新学习
    for k in pairs(cache) do
        local amount = type(cache[k]) == "table" and cache[k][1] or cache[k]
        if tonumber(amount) then cache[k] = {tonumber(amount), true}
        else cache[k] = nil end
    end
end)

-- ═══ 发送端 ═══

libpredict.sender = CreateFrame("Frame", "DFUI_HealPredictSender", UIParent)

local BG_ZONES = {
    ["Warsong Gulch"] = true, ["Arathi Basin"] = true, ["Alterac Valley"] = true,
    ["战歌峡谷"] = true, ["阿拉希盆地"] = true, ["奥特兰克山谷"] = true,
}

local function InBattlefield()
    if GetBattlefieldStatus and MAX_BATTLEFIELD_QUEUES then
        for i=1,MAX_BATTLEFIELD_QUEUES do
            if GetBattlefieldStatus(i) == "active" then return true end
        end
    end
    return BG_ZONES[GetRealZoneText() or ""]
end

local function sendHeal(msg)
    -- 三档互斥: 同一条消息只投递一次。原版 pfUI 无条件同时发 RAID+BATTLEGROUND,
    -- 会让战场里的人收到两份、重复计数。
    if InBattlefield() then
        SendAddonMessage("HealComm", msg, "BATTLEGROUND")
    elseif GetNumRaidMembers() > 0 then
        SendAddonMessage("HealComm", msg, "RAID")
    elseif GetNumPartyMembers() > 0 then
        -- 现存实现(pfUI/ShaguTweaks/EGD/HealComm)都漏了 PARTY 这一档,
        -- 导致 5 人小队里预读根本发不出去
        SendAddonMessage("HealComm", msg, "PARTY")
    end
end

function libpredict.sender:SendHealCommMsg(msg)
    if not self.enabled or type(SendAddonMessage)~="function" then return end
    local ok,err=pcall(sendHeal,msg)
    if not ok then DFUI:ReportError("HealComm",err) end
end

-- 施法入口 hook: 记录"正在施放哪个法术、对谁"
-- 用直接替换全局函数的范式(同 libdebuff.lua:284), 不用 DFUI 环境里的 hooksecurefunc
local function QueueSpell(effect, rank, target)
    if not effect then return end
    spell_queue[1] = effect
    spell_queue[2] = effect .. (rank or "")
    spell_queue[3] = target
    spell_queue.at=GetTime()
    spell_queue.ready = true
end

-- 当前读条(以及刚读完、等待战斗日志)的法术名和带等级的缓存键, 在 SPELLCAST_START 时确定。
-- 读条期间再次调用施法函数会改写 spell_queue, 学习治疗量时以这里的记录为准。
local locked = {}
-- 正在执行原版施法函数。读条期间在这里面触发的失败事件属于被拒绝的新调用, 不是当前读条失败
-- UseAction 需等动作格生效后读取。若 START 在原函数返回前到达，就在该事件中读取一次。
local calling,readAction

-- The player cast bar can use the same evidence as the sender without
-- installing a second set of input hooks or enabling prediction itself.
function libpredict:IsRejectedRepeat()
    return self.sender.enabled and calling and locked.casting
end

local function UnlockCast()
    locked.target=nil
    locked.spell, locked.key, locked.casting = nil, nil, nil
end

local function endPrediction(interrupted)
    local sender=libpredict.sender
    local kind=sender.healing
    if not kind then return end
    local early=interrupted or GetTime()<sender.due
    sender.healing,sender.due=nil,nil
    libpredict:HealStop(player)
    -- Success expires at the advertised time. A premature STOP can arrive
    -- before INTERRUPTED. Retire it once, even if the channel has gone away.
    if early then sender:SendHealCommMsg(kind.."stop") end
end

local function LearnHeal(spell, heal, crit)
    if spell == locked.spell then
        UpdateCache(locked.key, heal, crit)
    elseif spell == spell_queue[1] then
        UpdateCache(spell_queue[2], heal, crit)
    end
end

local function healTarget(unit,name)
    name=name or UnitName(unit)
    -- The wire format contains only a name. Apply the same identity rule
    -- before publishing that we use when drawing incoming predictions.
    if name and name~="" and name~=UNKNOWN and name~=UNKNOWNOBJECT and recipient(unit,name)
        and not (UnitCanAttack and UnitCanAttack("player",unit)) then return name end
end

local function DefaultTarget(selfcast)
    if not selfcast then
        local name=UnitName("target")
        if name and UnitCanAssist("player","target") then return healTarget("target",name) end
    end
    return healTarget("player")
end

local senderHooks={}
function libpredict:ActivateSender()
    if self.activeSender then return end
    self.activeSender = self:ArbitrateSender()
    if self.activeSender then
        resetcache:UnregisterAllEvents()
        return
    end
    if self.sender.enabled then return end
    self.sender.enabled = true
    self.prepareUnitCast=function(cast)
        if not cast.cursor or spell_queue.ready then cast.recipient=healTarget(cast.unit) end
    end
    resetcache:RegisterEvent("ADDON_LOADED")
    resetcache:RegisterEvent("LEARNED_SPELL_IN_TAB")
    resetcache:RegisterEvent("CHARACTER_POINTS_CHANGED")
    resetcache:RegisterEvent("UNIT_INVENTORY_CHANGED")

    local function observe(name,record,after)
        local original=_G[name]
        if type(original)~="function" then return end
        local function capture(args)
            local recorded,err
            if after then recorded,err=pcall(record,args[1],args.recipient)
            else recorded,err=pcall(record,unpack(args)) end
            if not recorded then DFUI:ReportError("libpredict/"..name,err) end
        end
        if after then readAction=capture end
        local function finish(previous,args,ok,...)
            local pending=calling
            -- An action macro may have called CastSpellByName itself.
            calling=pending and previous and true
            if not ok then spell_queue.ready=nil error(arg[1],0) end
            if after and pending==args and libpredict.sender.enabled then capture(args) end
            return unpack(arg)
        end
        _G[name]=function(...)
            if away or not libpredict.sender.enabled then return original(unpack(arg)) end
            local previous=calling
            -- CastSpell can synchronously dispatch START or FAILED. Capture
            -- the selected unit before it changes and consume each input once.
            spell_queue.ready=nil
            calling=after and arg or true
            if libpredict.sender.enabled then
                if after then
                    -- The action must be active before we read its tooltip,
                    -- but the selected unit may change inside UseAction.
                    local ok,value=pcall(DefaultTarget,arg[3])
                    if ok then arg.recipient=value else DFUI:ReportError("libpredict/"..name,value) end
                else capture(arg) end
            end
            return finish(previous,arg,pcall(original,unpack(arg)))
        end
        senderHooks[name]={wrapper=_G[name],original=original}
    end
    observe("CastSpell",function(id,bookType)
        local effect,rank=DFUI_Libs.libspell:GetSpellInfo(id,bookType)
        QueueSpell(effect,rank,DefaultTarget())
    end)
    observe("CastSpellByName",function(spellName,target)
        local bound=DFUI.Raid and DFUI.Raid.boundCast
        if bound and bound.unit==target and bound.spell==spellName then
            QueueSpell(bound.name,bound.rank,bound.recipient)
            return
        end
        local effect,rank=DFUI_Libs.libspell:GetSpellInfo(spellName)
        local resolved
        if target and type(target)=="string" then
            resolved=healTarget(target)
        elseif target==true or target==1 then
            resolved=healTarget("player")
        else
            resolved=DefaultTarget()
        end
        QueueSpell(effect,rank,resolved)
    end)
    local scanner=DFUI_Libs.libtipscan:GetScanner("prediction")
    observe("UseAction",function(slot,recipientName)
        if GetActionText(slot) then return end
        local current,raid=IsCurrentAction(slot),DFUI.Raid
        if not current and not (raid and raid.WatchHotAction and raid:WatchHotAction()) then return end
        scanner:SetAction(slot)
        local effect,rank=scanner:GetLine(1)
        if current or raid:IsHot(effect) then QueueSpell(effect,rank,recipientName) end
    end,true)

    -- 先施法、后点单位框体时，在原函数消耗指针之前记录被点的单位。
    local original=SpellTargetUnit
    if original then
        local function remember(unit)
            if not libpredict.sender.enabled or not spell_queue.ready then return end
            spell_queue.at=GetTime()
            local bound=DFUI.Raid and DFUI.Raid.boundCast
            if bound and bound.cursor and bound.unit==unit then
                spell_queue[3]=bound.recipient
            elseif SpellIsTargeting() then
                spell_queue[3]=nil
                spell_queue[3]=healTarget(unit)
            end
        end
        SpellTargetUnit=function(...)
            if not libpredict.sender.enabled then return original(unpack(arg)) end
            local ok,err=pcall(remember,arg[1])
            if not ok then DFUI:ReportError("libpredict/SpellTargetUnit",err) end
            return original(unpack(arg))
        end
        senderHooks.SpellTargetUnit={wrapper=SpellTargetUnit,original=original}
    end

    libpredict.sender:RegisterEvent("CHAT_MSG_SPELL_SELF_BUFF")
    libpredict.sender:RegisterEvent("SPELLCAST_START")
    libpredict.sender:RegisterEvent("SPELLCAST_STOP")
    libpredict.sender:RegisterEvent("SPELLCAST_FAILED")
    libpredict.sender:RegisterEvent("SPELLCAST_INTERRUPTED")
    libpredict.sender:RegisterEvent("SPELLCAST_DELAYED")
end

libpredict.sender:SetScript("OnEvent", function()
    if away then return end
    if event == "CHAT_MSG_SPELL_SELF_BUFF" then
        -- 从战斗日志回填真实治疗量。先匹配暴击: 英文的普通格式也能匹配暴击文本,
        -- 会把 "critically" 并进法术名
        local spell, _, heal = cmatch(arg1, HEALEDCRITSELFOTHER)
        if spell and heal then LearnHeal(spell, heal, true) return end

        spell, heal = cmatch(arg1, HEALEDCRITSELFSELF)
        if spell and heal then LearnHeal(spell, heal, true) return end

        spell, _, heal = cmatch(arg1, HEALEDSELFOTHER)         -- 你的 %s 治疗 %s %d 点
        if spell and heal then LearnHeal(spell, heal) return end

        spell, heal = cmatch(arg1, HEALEDSELFSELF)             -- 你的 %s 治疗你 %d 点
        if spell and heal then LearnHeal(spell, heal) return end

    elseif event == "SPELLCAST_START" then
        local spell, casttime = arg1, arg2
        if type(calling)=="table" then
            local args=calling
            calling=true
            readAction(args)
        end
        -- A START consumes this attempt. A subsequent failure from the
        -- same call now belongs to this cast, not to a rejected repeat.
        calling=nil
        local queued=spell_queue.ready and spell_queue[1]==spell
        local target,kind,message=spell_queue[3],"Heal"
        spell_queue.ready,spell_queue[3]=nil,nil
        endPrediction()
        if deadOrGhost("player") then UnlockCast() return end
        -- 记录对不上时等级未知, key 留空, 这次治疗不参与学习
        locked.spell, locked.casting = spell, true
        locked.key = queued and spell_queue[2] or nil
        locked.target=queued and GetTime()-spell_queue.at<=1 and target or nil
        if not locked.key or not cache[locked.key] then return end

        local row = cache[locked.key]
        local amount = type(row) == "table" and math.floor(tonumber(row[1]) or 0) or 0
        if amount <= 0 or amount>2147483647 or not player or not tonumber(casttime)
            or tonumber(casttime)<=0 or tonumber(casttime)>60000 then return end

        if spell == PRAYER_OF_HEALING then
            -- HealComm-1.0 每个施法者只有一个单疗目标。群疗在本地逐人记账，
            -- 对外使用同一份名单，延迟和中断也必须更新它的群疗记录。
            kind,target="GrpHeal",player
            local targets={player}
            for i = 1, 4 do
                local unit = "party" .. i
                if UnitExists(unit) and UnitIsConnected(unit) and not deadOrGhost(unit)
                    and CheckInteractDistance and CheckInteractDistance(unit, 4) then
                    local pname = UnitName(unit)
                    if pname and pname~="" and pname~=UNKNOWN and pname~=UNKNOWNOBJECT then
                        table.insert(targets,pname)
                        libpredict:Heal(player, pname, amount, casttime)
                    end
                end
            end
            message=kind.."/"..amount.."/"..casttime.."/"..table.concat(targets,"/").."/"
        elseif target and not unavailable(target) then
            message=kind.."/"..target.."/"..amount.."/"..casttime.."/"
        end

        if message then
            libpredict.sender.healing=kind
            libpredict.sender.due=GetTime()+tonumber(casttime)/1000
            libpredict:Heal(player, target, amount, casttime)
            libpredict.sender:SendHealCommMsg(message)
        end

    elseif event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
        spell_queue.ready=nil
        if calling then calling=true end
        -- 读条中再次按键被同步拒绝，原治疗仍在读条，不能向队友广播停止。
        if event == "SPELLCAST_FAILED" and libpredict:IsRejectedRepeat() then return end
        UnlockCast()
        endPrediction(true)

    elseif event == "SPELLCAST_DELAYED" then
        local delay=tonumber(arg1)
        local sender=libpredict.sender
        if sender.healing and delay and delay>0 and delay<=60000 and sender.due>GetTime() then
            sender.due=math.min(sender.due+delay/1000,GetTime()+60)
            libpredict:HealDelay(player, delay)
            sender:SendHealCommMsg(sender.healing.."delay/" .. delay .. "/")
        end

    elseif event == "SPELLCAST_STOP" then
        local raid=DFUI.Raid
        if raid and raid.WatchHotAction and raid:WatchHotAction() then
            if not locked.casting and type(calling)=="table" then readAction(calling) end
            local spell,target
            if locked.casting then spell,target=locked.spell,locked.target
            elseif spell_queue.ready and GetTime()-spell_queue.at<=1 then
                spell,target=spell_queue[1],spell_queue[3]
            end
            if spell and target then
                local ok,err=pcall(raid.LocalHot,raid,spell,target)
                if not ok then DFUI:ReportError("Raid/HoT",err) end
            end
        end
        spell_queue.ready=nil
        if calling then calling=true end
        endPrediction()
        -- 治疗日志可能晚于本事件, 读条结束后保留记录; 没有读条就收到 STOP 的是瞬发法术,
        -- 它的等级在 spell_queue 里
        if locked.casting then locked.casting = nil else UnlockCast() end
    end
end)

-- ═══ 发送端仲裁 ═══
-- 客户端里可能已经有别的插件在广播 HealComm 消息(!Libs 的 HealComm-1.0 几乎恒在)。
-- 重复广播会让别人的客户端重复计数, 所以检测到就退化成"纯接收 + 绘制"。

function libpredict:ArbitrateSender()
    local ace
    if type(AceLibrary)=="table" and type(AceLibrary.HasInstance)=="function" then
        local ok,found=pcall(AceLibrary.HasInstance,AceLibrary,"HealComm-1.0")
        if ok then ace=found else DFUI:ReportError("HealComm/HasInstance",found) end
    end
    local other = (ace and "HealComm-1.0")
        or (type(ShaguTweaks)=="table" and ShaguTweaks.libpredict and "ShaguTweaks")
        or (type(pfUI)=="table" and type(pfUI.api)=="table" and pfUI.api.libpredict and "pfUI")
        or (EGD_LibPredict and "EGD")

    if not other then return nil end

    if self.sender.enabled then
        -- A load-on-demand provider may appear after login. Retire only our
        -- own in-flight prediction and never unwind through another wrapper.
        endPrediction()
        UnlockCast()
        spell_queue,calling,readAction={},nil,nil
        for name,hook in pairs(senderHooks) do
            if _G[name]==hook.wrapper then _G[name]=hook.original end
        end
        senderHooks={}
    end
    self.sender:UnregisterAllEvents()
    self.sender.enabled,self.prepareUnitCast=nil,nil

    -- 单人时 SendAddonMessage 到 RAID/PARTY 不会发出去, 自己也收不到,
    -- 所以要把对方的消息回环给自己解析, 否则独自一人时看不到自己的预读。
    -- (组队/团队时自己能收到自己的广播, 不需要回环)
    if other == "HealComm-1.0" and AceLibrary then
        local ok,HealComm = pcall(function() return AceLibrary("HealComm-1.0") end)
        if not ok then DFUI:ReportError("HealComm/GetInstance",HealComm) return other end
        if type(HealComm)=="table" and type(HealComm.SendAddonMessage)=="function" and not HealComm.dfuiLoopback then
            local origSend = HealComm.SendAddonMessage
            local function loopback(msg)
                if not UnitInRaid("player") and GetNumPartyMembers() < 1 then
                    libpredict:ParseChatMessage(UnitName("player"), msg, "HealComm")
                end
            end
            HealComm.SendAddonMessage = function(...)
                local parsed,err=pcall(loopback,arg[2])
                if not parsed then DFUI:ReportError("HealComm/Loopback",err) end
                return origSend(unpack(arg))
            end
            HealComm.dfuiLoopback = true
        end
    end

    return other
end

DFUI_Libs.libpredict = libpredict

-- 退队、死亡和复活不能让同一位置的新队员继承原来的预读。
local roster=CreateFrame("Frame")
roster:SetScript("OnEvent",function()
    if event=="UNIT_NAME_UPDATE" then
        if not arg1 or arg1=="player" or string.find(arg1,"^party%d+$") or string.find(arg1,"^raid%d+$") then
            members=nil
        end
        return
    end
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" or event=="PARTY_MEMBERS_CHANGED"
        or event=="RAID_ROSTER_UPDATE" or event=="PARTY_MEMBER_ENABLE" or event=="PARTY_MEMBER_DISABLE" then
        members=nil
    end
    if event=="PLAYER_LEAVING_WORLD" then
        away,calling=true,nil
        local active=libpredict:HasAny()
        heals,ress,casters,spell_queue={},{},{},{}
        libpredict.sender.healing,libpredict.sender.due=nil,nil
        UnlockCast()
        if active then removed(libpredict) end
        return
    end
    if event=="PLAYER_ENTERING_WORLD" then away=nil end
    local life=U.PlayerLife(libpredict,event)
    if event=="PLAYER_DEAD" then
        spell_queue.ready,calling=nil,nil
        UnlockCast()
        endPrediction(true)
    end
    if not libpredict:HasAny() then
        if libpredict.deathHP and (event=="UNIT_HEALTH" or event=="UNIT_FLAGS") and arg1 then
            U.PendingDeath(libpredict,arg1)
        end
        return
    end
    local changed
    if event=="UNIT_HEALTH" or event=="UNIT_FLAGS" or life then
        local unit="player"
        if event=="UNIT_HEALTH" or event=="UNIT_FLAGS" then unit=arg1 end
        if not unit or not UnitExists(unit) or UnitCanAttack and UnitCanAttack("player",unit) then return end
        local name=UnitName(unit)
        if not name then return end
        if not libpredict.deathHP and name~=player and not heals[name] and not ress[name]
            and not casters[name] then return end
        local offline=UnitIsConnected and not UnitIsConnected(unit)
        local dead=deadOrGhost(unit)
        if not offline and not dead and not ress[name] then return end
        local valid,pet=recipient(unit,name)
        if not valid then return end
        local cancel
        if (offline or dead) and heals[name] then
            cancel=libpredict.sender.healing=="Heal" and heals[name][player]
            heals[name],changed=nil,true
        end
        if (offline or not dead) and ress[name] then ress[name],changed=nil,true end
        if (offline or dead) and not pet then
            if name==player then cancel=true end
            if removeSender(heals,name) then changed=true end
            if removeSender(ress,name) then changed=true end
        end
        -- The peer cannot infer a cancellation from our local health event.
        -- Retire only this direct cast. Losing one group recipient is not a stop.
        if cancel then endPrediction(true) end
        if changed then removed(libpredict) end
        return
    end
    -- Some clients only report a disconnect through the roster. A dead
    -- recipient can keep resurrection records, never incoming direct heals.
    local alive,fallen,pets={},{},{}
    local function mark(u)
        local name=UnitName(u)
        -- Reserve even an offline player's name. A namesake pet must not
        -- keep that player's ledger alive through a disconnect.
        if name then pets[name]=false end
        if name and (not UnitIsConnected or UnitIsConnected(u)) then
            if deadOrGhost(u) then fallen[name]=true else alive[name]=true end
        end
    end
    mark("player")
    for i=1,GetNumPartyMembers() do mark("party"..i) end
    for i=1,GetNumRaidMembers() do mark("raid"..i) end
    for i=0,GetNumPartyMembers() do
        local unit=i==0 and "pet" or "partypet"..i
        if UnitExists(unit) then
            local name=UnitName(unit)
            if name then
                -- The wire name cannot prove continuity after UNIT_PET.
                local owner=i==0 and "player" or "party"..i
                local changedPet=event=="UNIT_PET" and (not arg1 or arg1==owner or arg1==unit
                    or UnitIsUnit and UnitIsUnit(arg1,owner))
                pets[name]=not changedPet and pets[name]==nil and not UnitIsDeadOrGhost(unit)
                    and (not UnitIsConnected or UnitIsConnected(unit)) or false
            end
        end
    end
    local cancel=not alive[player] and pets[player]==false
    for _,records in ipairs({heals,ress}) do
        for target,list in pairs(records) do
            for who in pairs(list) do if not alive[who] then list[who],changed=nil,true end end
            local valid=records==heals and (alive[target] or pets[target]) or records==ress and fallen[target]
            if not valid and records==heals and list[player] and libpredict.sender.healing=="Heal"
                and (fallen[target] or pets[target]==false) then cancel=true end
            if not valid or not next(list) then records[target],changed=nil,true end
        end
    end
    if cancel then endPrediction(true) end
    if changed then removed(libpredict) end
end)

-- 等启用的表现层接入后再监听。登录时其余插件已加载，可以先仲裁再安装施法钩子。
function libpredict:Start()
    if self.started then return end
    self.started=true
    self:RegisterEvent("CHAT_MSG_ADDON")
    resetcache:RegisterEvent("PLAYER_LOGIN")
    resetcache:RegisterEvent("PLAYER_ENTERING_WORLD")
    for _,e in ipairs({"PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD",
        "PARTY_MEMBER_ENABLE","PARTY_MEMBER_DISABLE","UNIT_PET","UNIT_NAME_UPDATE","UNIT_HEALTH","UNIT_FLAGS","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST"}) do
        roster:RegisterEvent(e)
    end
end
