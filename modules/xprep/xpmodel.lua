-- A session starts at the first valid XP sample after login or /reload.
-- Do not infer kills from quest rewards or parse localized combat messages.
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

-- Same-level solo normal mob, without server, party or zone modifiers.
-- GetXPExhaustion describes the length of the rested segment on the XP bar.
-- A turn-in moves its start without using up any of that segment.
function XP.Kills(level, remaining, rested)
    local normal = 45 + 5 * level
    if remaining <= 0 then return 0, normal end
    local covered = math.min(remaining, math.max(0, rested or 0))
    return math.ceil((remaining - covered / 2) / normal), normal
end

-- PLAYER_LEVEL_UP, the new UnitXPMax and the XP reset can arrive in either
-- order. Keep the accounting anchor separate from the gain animation and five-second caption.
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
        s.start, s.earned = GetTime(), 0
    elseif cap > s.lastCap and (value < s.lastValue or current > s.lastLevel)
        and (value ~= s.lastValue or settled == "resample") then
        -- A level event can still carry both old values. A changed cap
        -- with unchanged XP is also ambiguous until a deferred resample.
        s.earned = s.earned + s.lastCap - s.lastValue + value
        s.provisional = value == s.lastValue
        current = math.max(current, s.lastLevel + 1)
        s.reported = current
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

function XP.Clock(s)
    local elapsed = math.max(0, GetTime() - s.start)
    local rate = elapsed >= 1 and s.earned * 3600 / elapsed or 0
    return elapsed, rate, rate > 0 and math.ceil(s.left * 60 / rate) or nil
end
