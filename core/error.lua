local error_counts = {}
local error_keys, next_key = {}, 1
local MAX_THROTTLE_KEYS = 128
local max_errors = 2

-- 屏蔽来源：上游/客户端内置 bug 无法修复时，完全静默（聊天 + 缓冲都跳过）
local SOURCE_BLOCKLIST = {
    ['Turtle_GuildBankUI'] = true,
}

local function GetAddonName(msg)
    -- 标准插件路径：Interface\AddOns\X\...
    local start = string.find(msg, 'AddOns\\')
    if start then
        local path = string.sub(msg, start + 7)
        local end_pos = string.find(path, '\\')
        if end_pos then
            return string.sub(path, 1, end_pos - 1)
        end
    end
    -- Turtle 客户端把伪插件塞在 Interface\FrameXML\X\X.lua 里，识别一下子目录
    start = string.find(msg, 'FrameXML\\')
    if start then
        local path = string.sub(msg, start + 9)
        local end_pos = string.find(path, '\\')
        if end_pos then
            return string.sub(path, 1, end_pos - 1)
        end
    end
    return 'UNKNOWN'
end

local function FormatErrorMessage(addon, msg, throttled)
    if throttled then
        return '|cffff0000DFUI: Error: |cffffffff[|cffffffffSource: |cffff0000' .. addon .. '|cffffffff] : [|cffff0000ERROR SPAM THROTTLED|cffffffff]'
    else
        return '|cffff0000DFUI: Error: |cffffffff[|cffffffffSource: |cffff0000' .. addon .. '|cffffffff] : |cffffffff' .. (msg or 'nil')
    end
end

--=================
-- BUG 抓取缓冲（供"诊断"面板使用）
--=================
local MAX_ENTRIES = 50
local MAX_TEXT = 2048
local subscribers = {}
local toastFrame
DFUI = DFUI or {}
DFUI.errors = DFUI.errors or {}
DFUI.errors.list = {}
-- 内存镜像，真值存在档案 Errors.bugAutoToast / Errors.bugOnlyDFUI（见 syncPrefsFromDB）。
-- 这里的初值只是 tempDB 就绪前的兜底，本文件比 InitTempDB 先解析。
DFUI.errors.prefs = { autoToast = false, onlyDFUI = false }

-- 诊断页两个偏好改存进档案，从而能随配置导出串共享。
-- prefs 仍保留为内存表，showToast（本文件）与 gui/bugs.lua 的读取点因此一行不用改。
local function syncPrefsFromDB()
    if not (DFUI.tempDB and DFUI.tempDB.Errors) then return false end

    -- 一次性迁移：旧版把偏好存在账号级 DFUI_BUGS.prefs，搬进档案后清掉
    if type(DFUI_BUGS) == "table" and type(DFUI_BUGS.prefs) == "table" then
        if DFUI_BUGS.prefs.autoToast ~= nil then
            DFUI.tempDB.Errors.bugAutoToast = DFUI_BUGS.prefs.autoToast and true or false
        end
        if DFUI_BUGS.prefs.onlyDFUI ~= nil then
            DFUI.tempDB.Errors.bugOnlyDFUI = DFUI_BUGS.prefs.onlyDFUI and true or false
        end
        DFUI_BUGS.prefs = nil
    end

    DFUI.errors.prefs.autoToast = DFUI.tempDB.Errors.bugAutoToast and true or false
    DFUI.errors.prefs.onlyDFUI  = DFUI.tempDB.Errors.bugOnlyDFUI and true or false
    return true
end
DFUI.errors.SyncPrefs = syncPrefsFromDB

local function notifySubs()
    for i = 1, table.getn(subscribers) do
        local cb = subscribers[i]
        if cb then pcall(cb) end
    end
end

local function truncate(s, max)
    if not s then return "" end
    if string.len(s) <= max then return s end
    return string.sub(s, 1, max) .. "\n...[已截断]"
end

local function safeStack()
    if type(debugstack) == "function" then
        local ok, s = pcall(debugstack, 3)
        if ok and type(s) == "string" then return s end
    end
    return ""
end

local function timestamp()
    if type(date) == "function" then
        -- 带日期：历史条目从 SV 恢复后跨天显示，纯 HH:MM:SS 会被误当"刚刚发生"
        local ok, s = pcall(date, "%m-%d %H:%M:%S")
        if ok and s then return s end
    end
    return string.format("%.1fs", GetTime())
end

-- 只控制 DFUI 发出的提示。保留诊断记录，并让运行中的偏好修改立即生效。
local function hideErrors()
    local db = DFUI.tempDB and DFUI.tempDB.Errors
    return db and db.enabled ~= false and db.hideErrors
end

local function showToast(addon)
    if not DFUI.errors.prefs.autoToast or hideErrors() then return end
    if not toastFrame then
        toastFrame = CreateFrame("Frame", "DFUIBugToast", UIParent)
        toastFrame:SetWidth(360)
        toastFrame:SetHeight(50)
        toastFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
        toastFrame:SetFrameStrata("HIGH")
        toastFrame:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        toastFrame:SetBackdropColor(0, 0, 0, 0.8)
        toastFrame:SetBackdropBorderColor(1, 0.3, 0.3, 1)
        toastFrame.text = DFUI.Typography.New(toastFrame, nil, "OVERLAY", "GameFontNormal")
        toastFrame.text:SetPoint("CENTER", toastFrame, "CENTER", 0, 0)
        toastFrame.text:SetTextColor(1, .82, 0)
        toastFrame:Hide()
    end
    toastFrame.text:SetText("|cffff5555"..DFUI.L("发现新错误").."|r " .. (addon or "?") .. "    "..string.format(DFUI.L("输入 %s 查看"),"|cffffd100/dfbug|r"))
    toastFrame:SetAlpha(1)
    toastFrame:Show()
    toastFrame.expire = GetTime() + 3
    toastFrame:SetScript("OnUpdate", function()
        local left = this.expire - GetTime()
        if left <= 0 then
            this:Hide()
            this:SetScript("OnUpdate", nil)
        elseif left < 1 then
            this:SetAlpha(left)
        end
    end)
end

local function recordBug(addon, msg)
    msg = truncate(msg or "nil", MAX_TEXT)
    local list = DFUI.errors.list
    -- 同消息合并
    for i = 1, table.getn(list) do
        local b = list[i]
        if b.msg == msg then
            b.n = b.n + 1
            b.t = GetTime()
            b.date = timestamp()
            b.old = nil  -- 本会话复发，摘掉"上次会话遗留"标记
            -- 移到末尾（最新）
            table.remove(list, i)
            table.insert(list, b)
            notifySubs()
            return
        end
    end
    -- 新条目
    table.insert(list, {
        t = GetTime(),
        date = timestamp(),
        n = 1,
        src = addon or "UNKNOWN",
        msg = msg,
        stack = truncate(safeStack(), MAX_TEXT),
    })
    -- 容量裁剪
    while table.getn(list) > MAX_ENTRIES do
        table.remove(list, 1)
    end
    notifySubs()
    showToast(addon)
end

function DFUI.errors.Subscribe(cb)
    table.insert(subscribers, cb)
end

function DFUI.errors.Clear()
    DFUI.errors.list = {}
    error_counts, error_keys, next_key = {}, {}, 1
    if DFUI_BUGS then DFUI_BUGS.entries = {} end
    notifySubs()
end

function DFUI.errors.GetFiltered(onlyDFUI)
    if not onlyDFUI then return DFUI.errors.list end
    local out = {}
    local list = DFUI.errors.list
    for i = 1, table.getn(list) do
        if list[i].src == DFUI:GetInfoOrCons("name") or list[i].src == "DFUI" then
            table.insert(out, list[i])
        end
    end
    return out
end

-- 直接写入测试条目，绕过 seterrorhandler 链
function DFUI.errors.TestRecord(src, msg)
    recordBug(src or "DFUI-Test", msg or ("DFUI 自检测试条目 " .. GetTime()))
end

-- 返回当前注册的 seterrorhandler，让诊断面板判断是否被劫持
function DFUI.errors.GetHandler()
    return geterrorhandler and geterrorhandler() or nil
end

function DFUI.errors.Reclaim()
    if DFUI.errors._handler then
        seterrorhandler(DFUI.errors._handler)
    end
end

local function ErrorHandler(msg)
    local addon = GetAddonName(msg)

    if SOURCE_BLOCKLIST[addon] then return end

    if not hideErrors() then
        -- Variable details in errors can generate a new string every frame.
        -- Retain only a bounded set of keys, independent of the saved log.
        local key = truncate(msg, MAX_TEXT)
        if not error_counts[key] then
            local old = error_keys[next_key]
            if old then error_counts[old] = nil end
            error_keys[next_key] = key
            next_key = math.mod(next_key, MAX_THROTTLE_KEYS) + 1
        end
        local count = (error_counts[key] or 0) + 1
        error_counts[key] = count
        if count <= max_errors + 1 then
            DEFAULT_CHAT_FRAME:AddMessage(FormatErrorMessage(addon, msg, count > max_errors))
        end
    end

    -- 捕获到缓冲（聊天节流不影响这里）
    pcall(recordBug, addon, msg)
end

DFUI.errors._handler = ErrorHandler

local restored = false
local function restoreFromSV()
    if restored then return end
    if type(DFUI_BUGS) ~= "table" then DFUI_BUGS = {} end
    if type(DFUI_BUGS.entries) ~= "table" then DFUI_BUGS.entries = {} end
    syncPrefsFromDB()
    -- 恢复历史条目（放在最前），再附加本会话已收到的
    local session = DFUI.errors.list
    DFUI.errors.list = {}
    for i = math.max(1,table.getn(DFUI_BUGS.entries)-MAX_ENTRIES+1), table.getn(DFUI_BUGS.entries) do
        local entry = DFUI_BUGS.entries[i]
        if type(entry)=="table" and type(entry.msg)=="string" then
            entry.old = true
            entry.n = tonumber(entry.n) or 1
            if type(entry.src)~="string" then entry.src="UNKNOWN" end
            if type(entry.stack)~="string" then entry.stack="" end
            if type(entry.date)~="string" then entry.date="" end
            table.insert(DFUI.errors.list, entry)
        end
    end
    for i = 1, table.getn(session) do
        table.insert(DFUI.errors.list, session[i])
    end
    while table.getn(DFUI.errors.list) > MAX_ENTRIES do
        table.remove(DFUI.errors.list, 1)
    end
    restored = true
    notifySubs()
end

DFUI.errors.RestoreFromSV = restoreFromSV

local f = CreateFrame'Frame'
function DFUI.errors.Start()
    if f.started then return end
    restoreFromSV()
    seterrorhandler(ErrorHandler)
    f:RegisterEvent'PLAYER_LOGIN'
    f:RegisterEvent'PLAYER_ENTERING_WORLD'
    f:RegisterEvent'PLAYER_LOGOUT'
    f.started=true
end
f:SetScript('OnEvent', function()
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        syncPrefsFromDB()
    elseif event == "PLAYER_LOGOUT" then
        if type(DFUI_BUGS) ~= "table" then DFUI_BUGS = {} end
        DFUI_BUGS.entries = DFUI.errors.list
        -- prefs 不再写这里：已改存档案 Errors.bugAutoToast / bugOnlyDFUI，由 SaveTempDB 落盘
    end
end)

-- /dfbug：打开主面板并切到诊断 Tab
_G["SLASH_DFBUG1"] = "/dfbug"
_G.SlashCmdList["DFBUG"] = function()
    local Base = DFUI and DFUI.gui and DFUI.gui.Base
    if not Base or not Base.mainFrame then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000DFUI: 主面板尚未初始化|r")
        return
    end
    if Base.OpenConfig then return Base:OpenConfig(16) end
    if not Base.mainFrame:IsShown() then
        Base.mainFrame:Show()
    end
    -- 诊断 Tab 是 tabs 表最末一项
    local lastTab = table.getn(Base.tabs)
    for i = 1, lastTab do
        if Base.tabs[i] == "诊断" then
            Base:SelectTab(i)
            return
        end
    end
end
