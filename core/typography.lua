-- Shared text rules. All measurements are in the owning frame's coordinates.
setfenv(1, DFUI:GetEnv())
local T = {
    -- 插件文字统一使用“界面字体”设置，存档载入后由 T.Sync 写入。
    -- 载入前先用随附的含中文字体，不依赖客户端或汉化包的字体文件。
    face = GetFontPath and GetFontPath("BigNoodleTitling") or DFUI_FONT_PATHS.BigNoodleTitling,
    -- 写死的文字颜色只能取 T.palette 中的值，tests/ui_typography.lua 会检查源码。
    rollCount = {1, .886, .596}, legendary = {1, .5, 0},
    gold = {1, .82, 0}, selected = {1, .82, .24},
    questTitle = {.75, .61, 0}, questDone = {.6, .6, .6},
    rewardTitle = {.902, .788, .671},
    previewTitle = {.91, .86, .73}, previewNote = {.86, .81, .71},
    white = {1, 1, 1}, disabled = {.5, .5, .5}, hint = {.78, .74, .65},
    pale = {1, .83, .42}, warm = {1, .96, .86}, soft = {.93, .88, .76},
    light = {.8, .8, .8}, ink = {.25, .12, 0}, black = {0, 0, 0},
    red = {1, .4, .4}, orange = {1, .6, .2}, green = {.4, 1, .4}, blue = {.6, .85, 1},
    auraWarning = {{1, .89, .25}, {1, .55, .12}, {1, .24, .18}},
    moss = {.12, .32, .07}, crimson = {.58, .05, .02}, -- 羊皮纸底上的已完成项和失败项
    -- Logical sizes before user zoom. Only cancel a panel's built-in scale.
    -- 固定字号只取这六档；可由用户设置的字号和按宽度缩放的字号除外。
    title = 16, section = 14, body = 13, dense = 12, secondary = 11, small = 10, number = 12,
    -- Forever UserScaledFontHeader / Body for settings cards with wrapping rows.
    reading = {header = 16, body = 14},
    unit = {healthSize = 15, nameSize = 12, manaSize = 11, levelSize = 10},
    mini = {name = 11, health = 10, level = 9, mana = 7},
}
DFUI.Typography = T
T.palette = {T.gold, T.selected, T.white, T.disabled, T.hint, T.pale, T.warm, T.soft, T.questTitle, T.questDone,
    T.rewardTitle, T.previewTitle, T.previewNote,
    T.auraWarning[1], T.auraWarning[2], T.auraWarning[3],
    T.light, T.ink, T.black, T.red, T.orange, T.green, T.blue, T.moss, T.crimson, T.rollCount, T.legendary}
T.roles = {T.small, T.secondary, T.dense, T.body, T.section, T.title}

function T.Sync()
    T.face = DFUI.tools.GUIFont()
end

-- 客户端字体模板的字号随补丁和汉化包变化（同一模板有 10、13、15 三种）。
-- 这里给出固定的字号、颜色和字效，插件文字不再继承模板。
local native = {
    GameFontNormalSmall = {T.body, T.gold},
    GameFontHighlightSmall = {T.body, T.white},
    GameFontNormal = {T.section, T.gold},
    GameFontWhite = {T.section, T.white},
    GameFontBlack = {T.section, T.black},
    NumberFontNormal = {T.number, T.white, "OUTLINE"},
    QuestFontNormalSmall = {T.body, T.ink},
}
function T.New(parent, name, layer, template)
    local fs = parent:CreateFontString(name, layer)
    local spec = native[template] or native.GameFontNormal
    fs:SetFont(T.face, spec[1], spec[3] or "")
    fs:SetTextColor(spec[2][1], spec[2][2], spec[2][3])
    -- 深色字用在浅色底上，不加黑色阴影
    if not spec[3] and spec[2] ~= T.black and spec[2] ~= T.ink then T.Shadow(fs) end
    return fs
end

-- 文字角色表：同一类文字在所有面板用同一组字号、字效和颜色。
-- effect: "shadow" 用于有底板的面板文字，"outline" 用于叠在游戏画面或图标上的文字，
-- "both" 只用于按钮，"none" 用于浅色底上的深色字。
-- hover、selected、disabled 缺省时表示该状态下文字颜色不变。
-- 例外：设置窗口内的按钮统一用 13 号阴影（modules/gui/tools.lua 的 CreateButton），颜色和状态仍按 button、danger。
T.style = {
    windowTitle = {size = T.title, effect = "shadow", color = T.gold},
    headline    = {size = 20, effect = "shadow", color = T.white},      -- 设置窗口的页面大标题
    groupTitle  = {size = T.section, effect = "shadow", color = T.gold},
    body        = {size = T.body, effect = "shadow", color = T.white, disabled = T.disabled},
    note        = {size = T.dense, effect = "shadow", color = T.hint, disabled = T.disabled},
    button      = {size = T.section, effect = "both", color = T.gold, hover = T.white, disabled = T.disabled},
    danger      = {size = T.section, effect = "both", color = T.red, hover = T.white, disabled = T.disabled},
    tab         = {size = T.dense, effect = "shadow", color = T.gold, hover = T.white, selected = T.white, disabled = T.disabled},
    subTab      = {size = T.body, effect = "shadow", color = T.gold, hover = T.white, selected = T.white, disabled = T.disabled},
    check       = {size = T.body, effect = "shadow", color = T.white, disabled = T.disabled},
    value       = {size = T.body, effect = "shadow", color = T.white, disabled = T.disabled},   -- 下拉框当前值、滑块数值
    option      = {size = T.body, effect = "shadow", color = T.hint, selected = T.white, disabled = T.disabled},
    input       = {size = T.body, effect = "shadow", color = T.white},
    placeholder = {size = T.body, effect = "shadow", color = T.hint},
    rowMain     = {size = T.body, effect = "shadow", color = T.white, selected = T.white, disabled = T.disabled},
    rowSub      = {size = T.dense, effect = "shadow", color = T.hint, disabled = T.disabled},
    count       = {size = T.number, effect = "outline", color = T.white},    -- 图标上的数量
    stack       = {size = T.small, effect = "outline", color = T.white},     -- 层数和小图标上的数字
    barValue    = {size = T.dense, effect = "outline", color = T.white},     -- 状态条上的数值
    barName     = {size = T.dense, effect = "shadow", color = T.gold},       -- 状态条上的名字
    alert       = {size = T.body, effect = "outline", color = T.gold},
    inkTitle    = {size = T.title, effect = "none", color = T.black},
    inkSection  = {size = T.section, effect = "none", color = T.black},
    inkBody     = {size = T.body, effect = "none", color = T.black},
    inkState    = {size = T.body, effect = "none", color = T.ink},
}

-- state: nil、"hover"、"selected"、"disabled"
function T.Color(role, state)
    local spec = T.style[role]
    local c = state and spec[state] or spec.color
    return c[1], c[2], c[3]
end

-- size 可覆盖角色字号（按钮按高度取值、状态条等）；scale 是面板自带的固定缩放，用来折算。
function T.Apply(fs, role, state, scale, size)
    local spec = T.style[role]
    local effect = spec.effect
    local outline = effect == "outline" or (effect == "both" and state ~= "disabled")
    fs:SetFont(T.face, (size or spec.size) / (scale or 1), outline and "OUTLINE" or "")
    if effect == "shadow" or effect == "both" then T.Shadow(fs) else fs:SetShadowOffset(0, 0) end
    fs:SetTextColor(T.Color(role, state))
    return fs
end

-- Account setup is outside the shareable profile. Run once even on a new
-- account, so a later manual choice of 9 or an imported preset stays intact.
-- 修改记录按角色保存。只处理本角色正在使用或有修改记录的档案，
-- 其余档案可能由其他角色主动设为 9 号，无法确认，保持原值。
function T.UpgradeUnitSizes(profiles, setup, history, current)
    if setup.unitSizesV1 then return 0 end
    local changed = 0
    local keys = {"nameSize", "manaSize", "levelSize"}
    for name, profile in pairs(profiles) do
        local recent = type(history) == "table" and history[name]
        local edited = {}
        if type(recent) == "table" then
            for _, id in ipairs(recent) do edited[id] = true end
        end
        local known = name == current or type(recent) == "table"
        for _, mod in ipairs({"Player", "Target"}) do
            local unit = known and type(profile) == "table" and profile[mod]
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

-- Preserve the status IDs used by roster events. Deaths in the meter and
-- Spirit on a character sheet have different translations from raid states.
function T.RaidStatus(flag, fs, width)
    local label=flag
    if DFUI.L and GetLocale()~="zhCN" then
        label=DFUI.L(flag=="死亡" and "阵亡" or flag=="灵魂" and "鬼魂" or flag)
        if flag=="离线" and DFUI.MeasureWidth(label,fs)>width then label=DFUI.L("断线") end
    end
    return DFUI.TruncateToWidth(label,width,fs)
end

function T.RaidName(fs, name, flag, width)
    local label = flag and T.RaidStatus(flag,fs,width) or ""
    local prefix = flag and (label .. " ") or ""
    local budget = width - DFUI.MeasureWidth(prefix, fs)
    local visible = DFUI.TruncateToWidth(name, budget, fs)
    -- 同行显示时，完整状态可能刚好放得下，却挤掉整个名字。
    -- 只有短标签能腾出至少一个完整字符时才换用它，独立状态行仍用原宽度。
    if flag=="离线" and visible=="" and name and name~="" and DFUI.L then
        local short=DFUI.L("断线")
        if short~=label then
            local room=width-DFUI.MeasureWidth(short.." ",fs)
            local abbreviated=DFUI.TruncateToWidth(name,room,fs)
            if abbreviated~="" then label,visible=short,abbreviated end
        end
    end
    -- Measure plain text. Reset the prefix color before the white member name.
    if flag == "离线" then label = "|cff999999"..label.."|r" end
    if flag then prefix = label .. (visible~="" and " " or "") end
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
        d = "|cffff6666d|r"
        h = "|cffff6666h|r"
        m = "|cffff6666m|r"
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
function T.AuraColor(fontString, style, level)
    local color = style == "Gold" and T.gold or T.auraWarning[level] or T.white
    fontString:SetTextColor(color[1], color[2], color[3])
end
