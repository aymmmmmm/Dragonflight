-- Shared text rules. All measurements are in the owning frame's coordinates.
setfenv(1, DFUI:GetEnv())
local T = {
    face = DFUI_FONT_PATHS["FRIZQT__.TTF"],
    gold = {1, .82, 0}, selected = {1, .82, .24},
    white = {1, 1, 1}, disabled = {.5, .5, .5}, hint = {.78, .74, .65},
    -- Logical sizes before user zoom. Only cancel a panel's built-in scale.
    title = 16, section = 14, body = 13, dense = 12, secondary = 11, number = 12,
    -- Forever UserScaledFontHeader / Body for settings cards with wrapping rows.
    reading = {header = 16, body = 14},
    unit = {healthSize = 15, nameSize = 12, manaSize = 11, levelSize = 10},
    mini = {name = 11, health = 10, level = 9, mana = 7},
}
DFUI.Typography = T

-- Account setup is outside the shareable profile. Run once even on a new
-- account, so a later manual choice of 9 or an imported preset stays intact.
function T.UpgradeUnitSizes(profiles, setup, history)
    if setup.unitSizesV1 then return 0 end
    local changed = 0
    local keys = {"nameSize", "manaSize", "levelSize"}
    for name, profile in pairs(profiles) do
        local recent = type(history) == "table" and history[name]
        local edited = {}
        if type(recent) == "table" then
            for _, id in ipairs(recent) do edited[id] = true end
        end
        for _, mod in ipairs({"Player", "Target"}) do
            local unit = type(profile) == "table" and profile[mod]
            if type(unit) == "table" then
                for _, key in ipairs(keys) do
                    if unit[key] == 9 and not edited[mod .. "." .. key] then
                        unit[key] = T.unit[key]
                        changed = changed + 1
                    end
                end
            end
        end
    end
    setup.unitSizesV1 = true
    return changed
end

-- Resolve the five settings roles from the smallest up. Keep unrelated sizes
-- and the user's stored scale intact. Reuse the last scale while building rows.
local guiRoles = {T.secondary, T.dense, T.body, T.section, T.title}
local guiSizes, lastScale = {}, nil
function T.GuiSize(size, scale)
    if lastScale ~= scale then
        local previous = 0
        for _, base in ipairs(guiRoles) do
            previous = math.max(previous + 1, math.floor(base * scale + .5))
            guiSizes[base] = previous
        end
        lastScale = scale
    end
    return guiSizes[size] or math.floor(size * scale + .5)
end

function T.PanelSize(size, scale)
    return math.floor(size / scale + .5)
end

function T.Shadow(fs)
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
end

function T.Count(fs)
    fs:SetFont(T.face, T.number, "OUTLINE")
    fs:SetShadowOffset(0, 0)
end

-- NumberFont_GameNormal selects effects by alphabet. Return the font flags
-- and whether to clear an inherited shadow, also used by the preview pool.
function T.LevelStyle()
    local locale = GetLocale()
    if locale == "zhCN" or locale == "zhTW" then return "OUTLINE", true end
    return "", false
end

function T.Level(fs, path, size)
    local flags, clear = T.LevelStyle()
    fs:SetFont(path, size, flags)
    if clear then fs:SetShadowOffset(0, 0) else T.Shadow(fs) end
end

-- Only for privately owned combat labels. The GUI font registry can change
-- tracked labels independently, so those must not use this cache.
function T.CombatFont(fs, path, size)
    if fs.dfCombatFace == path and fs.dfCombatSize == size then return end
    fs:SetFont(path, size, "OUTLINE")
    fs.dfCombatFace, fs.dfCombatSize = path, size
end

function T.SearchInput(input, face, size)
    input:SetFont(face, size, "")
    input:SetTextColor(unpack(T.white))
    if input.SetShadowColor and input.SetShadowOffset then T.Shadow(input) end
end

function T.Search(input, hint, size, face)
    -- A game panel may reuse a tracked GUI EditBox. Give it back to the panel.
    DFUI.tools.UntrackFont(input)
    DFUI.tools.UntrackFont(hint)
    face = face or T.face
    T.SearchInput(input, face, size)
    hint:SetFont(face, size, "")
    hint:SetTextColor(unpack(T.hint))
    T.Shadow(hint)
end

-- Always start with the configured size. Never shrink an already fitted font.
function T.Fit(text, width, path, size, flags, minimum)
    local length = DFUI.MeasureWidth(text, path, size, flags)
    if length <= width or size <= minimum then return size end
    size = math.max(minimum, math.floor(size * width / length))
    while size > minimum and DFUI.MeasureWidth(text, path, size, flags) > width do
        size = size - 1
    end
    return size
end

function T.ActionLabel(label, value, w, h, quiet, maxSize, disabled)
    -- Standard 22/24-high actions sit below a window title, even for short labels.
    local base = quiet and T.section or math.floor(h / 24 * T.section + .5)
    local size = math.max(10, math.min(maxSize or T.section, T.section, base))
    local flags = quiet and "" or "OUTLINE"
    if w > 20 and value and value ~= "" then
        size = T.Fit(value, w - 16, T.face, size, flags, 10)
    end
    -- UIPanelButtonTemplate keeps its shadow when disabled. Fit for the
    -- enabled state so toggling availability never changes the label size.
    label:SetFont(T.face, size, disabled and "" or flags)
    T.Shadow(label)
end

function T.ShieldSuffix(total, short, format, uncertain, color)
    if not total or total <= 0 then return "" end
    local n = short and total >= 10000 and string.format("%.1f万", total / 10000) or string.format("%d", total)
    if format == "+N" then n = "+" .. n
    elseif format == "(N)" then n = "(" .. n .. ")" end
    if uncertain then n = "~" .. n end
    return string.format(" |cff%02x%02x%02x%s|r",
        math.floor(color[1]*255), math.floor(color[2]*255), math.floor(color[3]*255), n)
end

-- The shield is part of the value, including on aura-only refreshes.
-- Return the measured left column for the preview; live text uses opposing anchors.
function T.Bar(valueFS, percentFS, value, percent, width, height, requested, path, preview)
    local cache = valueFS.dfBarFit
    if not preview and cache and cache.value == value and cache.percent == percent
        and cache.width == width and cache.height == height and cache.size == requested
        and cache.path == path then return cache.left end
    local plain = string.gsub(string.gsub(value, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
    local display, column = value, percent
    local size = math.min(height, requested)
    local left, pctSize = 0, size
    repeat
        -- The secondary column should never force a large primary number down to its own size.
        pctSize = math.min(size, T.secondary)
        left = percent ~= "" and math.ceil(DFUI.MeasureWidth(percent, path, pctSize, "OUTLINE")) + 4 or 0
        local length = DFUI.MeasureWidth(plain, path, size, "OUTLINE") + left
        if length <= width then break end
        if size <= 6 then
            -- A narrow mini bar can still overflow with two five-digit numbers.
            -- Prefer a compact pair to losing the maximum or clipping digits.
            local _, _, a, b = string.find(value, "^(%d+)/(%d+)$")
            if a then
                local short = FormatNumber(tonumber(a)) .. "/" .. FormatNumber(tonumber(b))
                local shortWidth = DFUI.MeasureWidth(short, path, size, "OUTLINE") + left
                if shortWidth < length then display, length = short, shortWidth end
            end
            if length > width and left > 0 then column, left = "", 0 end
            break
        end
        if size > T.secondary and length > left then
            -- The percentage stays fixed until both columns reach the secondary size.
            size = math.max(T.secondary, math.min(size - 1, math.floor(size * (width - left) / (length - left))))
        else
            size = math.max(6, math.min(size - 1, math.floor(size * width / length)))
        end
    until false
    if preview or not cache or cache.fitted ~= size or cache.path ~= path then
        valueFS:SetFont(path, size, "OUTLINE")
        if percentFS then percentFS:SetFont(path, pctSize, "OUTLINE") end
    end
    valueFS:SetText(display)
    if percentFS then percentFS:SetText(column) end
    if not preview then
        cache = cache or {}
        cache.value, cache.percent, cache.width, cache.height = value, percent, width, height
        cache.size, cache.path, cache.fitted, cache.left = requested, path, size, left
        valueFS.dfBarFit = cache
    end
    return left
end

function T.RaidName(fs, name, flag, width)
    local prefix = flag and (flag .. " ") or ""
    local budget = width - DFUI.MeasureWidth(prefix, fs)
    local visible = DFUI.TruncateToWidth(name, budget, fs)
    -- In a compact cell a single complete character identifies more than an ellipsis.
    if not flag and budget>0 and (visible=="" or visible=="…" or visible=="...") then
        local _,_,first=string.find(name,"^(.[\128-\191]*)")
        if first and DFUI.MeasureWidth(first,fs)<=budget then visible=first end
    end
    -- Measure plain text. Reset the prefix color before the white member name.
    if flag == "离线" then prefix = "|cffb3b3b3离线|r " end
    fs:SetText(prefix .. visible)
end

-- Time formatter: style = "Gold" (solid gold text) or "White + Red" (white number, red suffix)
-- Long durations (>= 1h) show only hours (ceil) to fit small icons
function T.BuffTimerSize(size, remaining)
    if remaining >= 60 then return math.max(6, size - 1) end
    return size
end

function T.AuraTime(remaining, style, compact)
    local d = "d"
    local h = "h"
    local m = "m"
    if style and style ~= "Gold" then
        d = "|cffff0000d|r"
        h = "|cffff0000h|r"
        m = "|cffff0000m|r"
    end

    if compact then
        -- 框体小图标：单单位紧凑显示
        if remaining >= 86400 then
            return math.floor(remaining / 86400) .. d
        elseif remaining >= 3600 then
            return math.ceil(remaining / 3600) .. h
        elseif remaining >= 60 then
            return math.ceil(remaining / 60) .. m
        else
            return tostring(math.floor(remaining))
        end
    end

    -- Buff Bar 大图标：时钟格式
    if remaining >= 86400 then
        return math.floor(remaining / 86400) .. d
    elseif remaining >= 3600 then
        local hours = math.floor(remaining / 3600)
        local mins = math.floor((remaining - hours * 3600) / 60)
        return string.format("%02d:%02d", hours, mins)
    elseif remaining >= 60 then
        local mins = math.floor(remaining / 60)
        local secs = math.floor(remaining - mins * 60)
        return string.format("%02d:%02d", mins, secs)
    else
        return tostring(math.floor(remaining))
    end
end

-- Apply timer color based on style
function T.AuraColor(fontString, style)
    if style == "Gold" then
        fontString:SetTextColor(1.0, 0.82, 0)
    else
        fontString:SetTextColor(1, 1, 1)
    end
end
