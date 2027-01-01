-- A session starts at the first valid XP sample after login or /reload.
-- Accounting is independent of the optional kill calibration.
local XP = {}
DFUI.XPTracker = XP

function XP.Number(value)
    local text = tostring(math.floor(value + .5))
    while true do
        local nextText, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
        if count == 0 then return text end
        text = nextText
    end
end

function XP.Percent(value, cap)
    return string.format("%.1f%%", 100 * value / cap)
end

-- OCTO FrameXML scans the spellbook for War Mode. Use the learned challenge
-- IDs from Spell.dbc, not the similarly named spells that start a challenge.
local ids = {[50000]="slow", [50004]="exhausted", [50008]="war", [50071]="boar",
             [57736]="lunatic", [57746]="brew", [57846]="hero"}
local names = {["Slow & Steady"]="slow", ["龟速模式"]="slow", ["龜速模式"]="slow",
               ["Exhaustion"]="exhausted", ["War Mode"]="war", ["Boaring Adventure"]="boar",
               ["Level One Lunatic"]="lunatic", ["一级疯子模式"]="lunatic",
               ["Path of the Brewmaster"]="brew", ["Trial of Heroism"]="hero"}
local keys = {SLOWSTEADY="slow", EXHAUSTION="exhausted", WARMODE="war",
              BOARING="boar", LUNATIC="lunatic", BREWMASTER="brew", HEROIC="hero"}
XP.modes = {}
function XP.RefreshModes()
    if not GetSpellName then return false end
    for key,mode in pairs(keys) do
        local label = _G["LEVELING_CHALLENGE_"..key]
        if label and label ~= "" then names[label] = mode end
    end
    local found = {}
    for i=1,1024 do
        local name,_,id = GetSpellName(i, BOOKTYPE_SPELL or "spell")
        if not name then break end
        id = tonumber(id)
        local mode = ids[id]
        if not id or id <= 0 then mode = names[name] end
        if mode then found[mode] = true end
    end
    -- OCTO staff confirmed no War Mode bonus in dungeons (report 959).
    -- The comparison remains outdoor-only if no instance type is available.
    if found.war and IsInInstance then
        local inside,kind = IsInInstance()
        if inside and (kind=="party" or kind=="raid") then found.war = nil end
    end
    for _,mode in pairs(ids) do
        if found[mode] ~= XP.modes[mode] then
            XP.modes = found
            return true
        end
    end
    return false
end

-- OctoRestedTooltip wraps GetRestState at runtime. A positive reserve can
-- arrive before the state update. Keep OCTO's default for that sample.
local OCTO_REST = 1.75
function XP.RestMultiplier()
    if GetRestState then
        local _,_,mult = GetRestState()
        if type(mult)=="number" and mult>1 then return mult end
    end
    return OCTO_REST
end

function XP.QuestReward(value, level)
    local m = XP.modes
    if m.lunatic or m.boar then return 0 end
    if value>0 and (m.brew or (m.hero and level<58)) then return nil end
    if m.war then return math.floor((value*115+50)/100) end
    return value
end

function XP.SameLevelAllowed(level,m)
    return not (m.lunatic or m.boar or m.brew or (m.hero and level<58))
end

function XP.BaseKill(level)
    return 45 + 5 * level
end

-- Solo, same-level normal mobs. War Mode uses an outdoor reference.
-- Rested XP is a segment on the bar. A quest shifts it without spending it.
function XP.Kills(level, remaining, rested, modes, mult, measured)
    local m = modes or XP.modes
    if not XP.SameLevelAllowed(level,m) then return nil end
    -- The two advertised outdoor modifiers are independent estimates.
    -- Only a validated receipt supplies the actual combined award.
    local tentative = m.slow and m.war and not measured
    local normal = measured and measured.normal or XP.BaseKill(level)
    if not measured then
        if m.slow then normal = normal / 2 end
        if m.war then normal = normal * 115 / 100 end
    end
    local total = measured and measured.total or normal * (mult or OCTO_REST)
    local left = math.max(0, remaining)
    local covered = m.exhausted and 0 or math.min(left, math.max(0, rested or 0))
    -- Round once for the whole level, including the last partially rested kill.
    local kills = math.ceil(((left-covered)*total + covered*normal)/(normal*total))
    return kills, normal, tentative
end

-- PLAYER_LEVEL_UP, the new UnitXPMax and the XP reset can arrive in either
-- order. Keep the accounting anchor separate from the gain animation.
function XP.Sample(s, level, value, cap, gained, settled)
    s.reported = math.max(s.reported or 0, level or 0)
    local current = s.reported
    if current < 1 or current >= 60 or not cap or cap <= 0 or not value or value < 0 or value > cap then
        return false
    end
    if s.provisional and cap == s.lastCap and value < s.lastValue then
        -- The old XP was still present on a deferred level-up sample.
        -- Correct its provisional remainder instead of adding another level.
        s.earned = s.earned - s.lastValue + value
        s.provisional = nil
    elseif not s.start then
        s.start, s.earned, s.lost = GetTime(), 0, 0
    elseif cap > s.lastCap and (value < s.lastValue or current > s.lastLevel)
        and (value ~= s.lastValue or settled == "resample") then
        -- A level event can still carry both old values. A changed cap
        -- with unchanged XP is also ambiguous until a deferred resample.
        s.earned = s.earned + s.lastCap - s.lastValue + value
        s.provisional = value == s.lastValue
        current = math.max(current, s.lastLevel + 1)
        s.reported = current
    elseif s.slow and value < s.lastValue and cap == s.lastCap and current == s.lastLevel
        and (settled == "resample" or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))) then
        -- A PvE death can lower XP. Re-anchor without counting the loss as a
        -- gain. Without a death signal, let the normal rollover retry run first.
        s.lost = (s.lost or 0) + s.lastValue - value
        s.provisional = nil
    elseif cap ~= s.lastCap or current > s.lastLevel or value < s.lastValue then
        return false
    elseif gained then
        if value > s.lastValue then s.provisional = nil end
        s.earned = s.earned + value - s.lastValue
    else
        return true
    end
    s.level, s.lastLevel, s.lastValue, s.lastCap = current, current, value, cap
    return true
end

function XP.Net(s)
    return s.earned - (s.lost or 0)
end

function XP.Clock(s)
    local elapsed = math.max(0, GetTime() - s.start)
    local rate = elapsed >= 1 and math.max(0,XP.Net(s)) * 3600 / elapsed or 0
    return elapsed, rate, rate > 0 and math.ceil(s.left * 60 / rate) or nil
end
