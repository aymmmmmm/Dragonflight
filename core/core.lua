-- mainframe
DFUI = CreateFrame("Frame", nil, UIParent)

-- tables
DFUI_PROFILES = {}
DFUI_DB_SETUP = {}
DFUI_CUR_PROFILE = {}
DFUI_FRAMEPOS = {}

DFUI.env = {}
DFUI.tools = {}
DFUI.hooks = setmetatable({}, {__mode="k"})
DFUI.tempDB = {}
DFUI.modules = {}
DFUI.defaults = {}
DFUI.profiles = {}
DFUI.callbacks = {}
DFUI.performance = {}
DFUI.activeScripts = {}
DFUI.gui = {}
-- Several modules capture L while their files load, before VARIABLES_LOADED.
-- Keep source labels and format placeholders usable if the locale file fails.
DFUI.UIStrings, DFUI.PresetLocale = {}, {}
local function sourceLabel(key)
    return DFUI.PresetLocale[key] or key
end
DFUI.L, DFUI.Lang, DFUI.LPath = sourceLabel, sourceLabel, sourceLabel
-- 各单位框体把自己的文字表(healthValue 等)注册到这里, 供护盾模块追加吸收量
-- (与 DFUI.predictBars 同性质: 这些都存在各模块 NewMod 闭包内的 local Setup 里)
DFUI.unitTexts = {}

-- These private data files are indexed by ID or title, never enumerated
-- during startup. Keep the original table identity even for early consumers
-- which captured it in a local. Drop both the loader and metatable after use.
function DFUI.DeferredData(build)
    return setmetatable({}, {__index=function(t,key)
        local values=build()
        for k,v in pairs(values) do
            if rawget(t,k)==nil then rawset(t,k,v) end
        end
        setmetatable(t,nil)
        return t[key]
    end})
end

-- db version
DFUI.DBversion = "2.0"

-- boot flag
local boot, profileReady, waitingForName = false, false, false

-- ============================================================
-- 框架位置条目（DFUI_FRAMEPOS / 档案里的 _FramePos）
--
-- 新格式 {point = "TOPRIGHT", ox, oy}：锚到离 frame 最近的那个屏幕角，
--   存相对该角的偏移。换 uiScale/分辨率时贴边元素恒贴同一条边，不会跑出屏幕。
-- 旧格式 {x, y}：绝对像素（左边缘 / 上边缘，相对屏幕左下角）。屏幕一变小就越界，
--   越界后 frame 的 IsShown/IsVisible 仍返回 1 却一个像素都画不出来。
--   仅作读取兼容，由 frames.lua 的 RestoreFramePositions 逐条迁移到新格式。
--
-- 拷贝/应用集中在这两个函数，避免档案存取各处硬编码字段名、格式升级时漏改。
-- ============================================================
local function IsFinite(n)
    -- Lua 5.0 没有 math.huge。NaN 和正负无穷减去自身都不是 0。
    return type(n) == "number" and n - n == 0
end

local anchors = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true,
    LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local function ValidFramePos(pos)
    if type(pos) ~= "table" then return false end
    if pos.point ~= nil then
        return anchors[pos.point] and IsFinite(pos.ox) and IsFinite(pos.oy)
    end
    return IsFinite(pos.x) and IsFinite(pos.y)
end

-- 可选模块可能还未建框。已有同名全局时，只允许可定位的界面对象。
function DFUI:IsFramePositionTarget(name)
    if type(name) ~= "string" or name == "_dump" or name == "UIParent" or name == "WorldFrame" then return false end
    local frame = _G[name]
    if frame == nil then return true end
    return (type(frame) == "table" or type(frame) == "userdata")
        and type(frame.SetPoint) == "function" and type(frame.GetEffectiveScale) == "function"
        and type(frame.GetLeft) == "function" and type(frame.ClearAllPoints) == "function"
end

function DFUI:CopyFramePos(pos)
    if not ValidFramePos(pos) then return nil end
    if pos.point then
        return { point = pos.point, ox = pos.ox, oy = pos.oy }
    end
    return { x = pos.x, y = pos.y }
end

-- SetPoint 的偏移量按"被摆放的 frame 自身坐标系"解释，而新格式的 ox/oy 存的是
-- UIParent 坐标系的量（见 frames.lua SaveFramePosition）。带 SetScale 的 frame
-- （PlayerFrame/TargetFrame/动作条/宠物条/焦点框…几乎全都有）两套坐标系不等，
-- 不换算就会整体按 scale 比例偏移。
function DFUI:UIParentToFrameScale(frame)
    local fs = frame:GetEffectiveScale()
    local us = UIParent:GetEffectiveScale()
    -- frame 没挂在 UIParent 链上时 GetEffectiveScale 可能给 0/nil，退回 1 等于旧行为
    if not fs or not us or fs <= 0 then return 1 end
    return us / fs
end

-- Compare resolved edges in the receiving frame's units without asking the
-- 1.12 client to materialize an anchor's potentially stale relative object.
local function edge(frame,point)
    local x,y
    if string.find(point,"RIGHT") then x=frame:GetRight()
    else x=frame:GetLeft() end
    if string.find(point,"BOTTOM") then y=frame:GetBottom()
    else y=frame:GetTop() end
    if not IsFinite(x) or not IsFinite(y) then return end
    if point=="LEFT" then y=y-frame:GetHeight()/2 end
    if point=="TOP" or point=="BOTTOM" then x=x+frame:GetWidth()/2 end
    return x,y
end
function DFUI:RelativeOffset(frame,relative,point,relativePoint)
    local x,y=edge(frame,point)
    if not x then return end
    local rx,ry=edge(relative,relativePoint or point)
    if not rx then return end
    local fs,rs=frame:GetEffectiveScale(),relative:GetEffectiveScale()
    if not fs or not rs or fs<=0 or rs<=0 then return end
    return x-rx*rs/fs,y-ry*rs/fs
end

function DFUI:ApplyFramePos(frame, pos)
    if not frame or not ValidFramePos(pos) then return false end
    if pos.point then
        local s = self:UIParentToFrameScale(frame)
        frame:ClearAllPoints()
        frame:SetPoint(pos.point, UIParent, pos.point, pos.ox * s, pos.oy * s)
        return true
    elseif pos.x and pos.y then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)
        return true
    end
    return false
end

-- 调整框体缩放。保存的偏移按屏幕坐标记录，缩放变化后要重新换算，否则框体会偏离保存的位置。
-- child 是跟着一起缩放、但可能另有保存位置的子框体。旧版 x/y 坐标由 Frames 登录时迁移，这里不处理。
function DFUI:ScaleFrame(frame, scale, child)
    frame:SetScale(scale)
    local frames = self.tempDB.Frames
    if not (frames and frames.enabled and DFUI_FRAMEPOS) then return end
    for _, f in ipairs({frame, child}) do
        local name = f:GetName()
        local pos = name and DFUI_FRAMEPOS[name]
        if type(pos) == "table" and pos.point then self:ApplyFramePos(f, pos) end
    end
end

-- utility
function DFUI:GetInfoOrCons(type)
    local name = self.addonName or "Dragonflight"
    if type == "name" then
        return name
    elseif type == "version" then
        return GetAddOnMetadata(name, "Version")
    elseif type == "author" then
        return GetAddOnMetadata(name, "Author")
    elseif type == "path" then
        return "Interface\\AddOns\\" .. name .. "\\"
    elseif type == "media" then
        return "Interface\\AddOns\\" .. name .. "\\media\\"
    elseif type == "tex" then
        return "Interface\\AddOns\\" .. name .. "\\media\\tex\\"
    elseif type == "font" then
        return "Interface\\AddOns\\" .. name .. "\\media\\fnt\\"
    end
end

function DFUI:CheckAddon(name)
    if name == "Bagshui" then
        self.addon3 = true
    elseif name == "Immersion" then
        self.addon4 = true
    end
end

local function print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DFUI: |r".. tostring(msg))
end

-- Errors in a subscriber, or even in an external error handler, must not
-- stop delivery to the next subscriber. Keep the existing error log/limits.
local reporting
local function deliver(context, err)
    local message = "[DFUI "..tostring(context).."] "..tostring(err)
    local handler = geterrorhandler and geterrorhandler()
    if handler and pcall(handler, message) then return end
    if DFUI.errors and DFUI.errors._handler and DFUI.errors._handler ~= handler then
        DFUI.errors._handler(message)
    else
        print(message)
    end
end
function DFUI:ReportError(context, err)
    if reporting then return end
    reporting = true
    pcall(deliver, context, err)
    reporting = nil
end

-- Only a missing character name needs a queue. Normal logins keep their
-- native event order. New listeners created during PLAYER_LOGIN cannot
-- rely on the client delivering the same event to them a second time.
function DFUI:RunLogin(fn)
    if self.loginQueue then
        table.insert(self.loginQueue,fn)
    elseif not waitingForName then
        local ok,err=pcall(fn)
        if not ok then self:ReportError("PLAYER_LOGIN",err) end
    end
end

-- 职业颜色工具：优先使用 DFUI.classColors，回退到 RAID_CLASS_COLORS
-- 返回 {r, g, b} 表或 nil
function DFUI:GetClassColor(class)
    if not class then return nil end
    local custom = self.classColors and self.classColors[class]
    if custom then return custom end
    if RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then
        return RAID_CLASS_COLORS[class]
    end
    return nil
end

-- environment
function DFUI:GetEnv()
    self.env._G = getfenv(0)
    self.env.T = self.tools
    return self.env
end

setmetatable(DFUI.env, {__index = getfenv(0)})

-- modules
function DFUI:NewDefaults(mod, defaults)
    if not self.defaults[mod] then
        self.defaults[mod] = {}
    end

    for key, value in pairs(defaults) do
        self.defaults[mod][key] = value
    end
end

function DFUI:NewMod(name, prio, func)
    if self.modules[name] then return end
    self.modules[name] = {func = func, priority = prio}
end

-- 档案、默认值与运行时独立持有嵌套设置（颜色、按钮顺序、快照等）。
local function Clone(value, copies)
    if type(value) ~= "table" then return value end
    copies = copies or {}
    if copies[value] then return copies[value] end
    local result = {}
    copies[value] = result
    for key, item in pairs(value) do result[key] = Clone(item, copies) end
    return result
end

local required = { ["Gui-base"]=true, ["Gui-home"]=true, ["Gui-prof"]=true, ["GUI-Dragonflight"]=true }
local function NormalizeProfile(profile, defaults)
    local changes = 0
    -- 旧档案的“仅获得经验后显示”改为悬停，避免删掉计时选项后文字变成常驻。
    local xp=profile.Xprep
    if type(xp)=="table" and xp.showXpOnGain~=nil then
        if xp.showXpOnGain==true and xp.hoverXP==false and xp.showXpText~=false then
            xp.hoverXP=true
            changes=changes+1
        end
        xp.showXpOnGain=nil
    end
    for name in pairs(required) do
        if defaults and defaults[name] then
            if type(profile[name]) ~= "table" then profile[name] = {} end
            if profile[name].enabled ~= true then
                profile[name].enabled = true
                changes = changes + 1
            end
        end
    end
    local order = type(profile.Collector)=="table" and profile.Collector.buttonOrder
    if type(order) == "table" then
        local clean, seen = {}, {}
        for _, name in ipairs(order) do
            if type(name) == "string" and name ~= "" and not seen[name] then
                seen[name] = true
                table.insert(clean, name)
            else
                changes = changes + 1
            end
        end
        profile.Collector.buttonOrder = clean
    end
    return changes
end

-- Lua 5.0.3 restores a smaller safety margin after a protected call
-- fails. Request room for one full Lua frame before the next large
-- initializer. unpack uses luaL_checkstack and we discard all results.
-- Only used on startup failure, and optional on clients with custom unpack.
local function reserveAfterFailure()
    unpack({n=256})
end

function DFUI:RunMods()
    NormalizeProfile(self.tempDB, self.defaults)
    -- 各模块创建文字前，先按存档确定界面字体
    if self.Typography then self.Typography.Sync() end
    -- 正常启动后由 homeb.lua 接管。基础界面初始化异常时仍可诊断。
    if SlashCmdList and not SlashCmdList["DFUI"] then
        SLASH_DFUI1 = "/dfui"
        SlashCmdList["DFUI"] = function()
            DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 设置页初始化失败，请检查首条加载错误，修复后输入 /reload。")
        end
    end
    local list = {}
    for name, data in pairs(self.modules) do
        tinsert(list, {name = name, func = data.func, priority = data.priority})
    end

    table.sort(list, function(a, b) return a.priority < b.priority end)

    -- 每次主动回收都会扫描整个 Lua 堆，包括原版界面和其他插件。步长太小时，
    -- 登录和重载会反复做这种扫描，却只回收很少内存。单位为 KiB，客户端的
    -- 自动回收阈值不变，全部模块初始化后仍会完整回收一次。
    local startupGCStepKiB = 8192
    local nextStep = startupGCStepKiB
    local baseline = gcinfo()
    for i = 1, table.getn(list) do
        local name = list[i].name
        local func = list[i].func
        local enabled = self.tempDB[name] and self.tempDB[name].enabled
        if enabled == true then
            local mem = gcinfo()
            if mem - baseline >= nextStep then
                local before = mem
                collectgarbage()
                local threshold
                mem,threshold = gcinfo()
                -- 首轮照常释放编译临时对象。大堆已收回至少 8 MiB 且还有
                -- 80 MiB 余量时，将下一次扫描推迟到增长 40 MiB 或初始化结束。
                -- 不改客户端自动阈值；小堆、低余量和回收无效时沿用原步长。
                if mem >= 98304 and type(threshold)=="number" and threshold-mem >= 65536 then
                    if before-mem >= startupGCStepKiB and threshold-mem >= startupGCStepKiB*10 then
                        nextStep = startupGCStepKiB*5
                    else
                        nextStep = startupGCStepKiB*3
                    end
                elseif before-mem >= before/32 then
                    nextStep = startupGCStepKiB
                elseif nextStep > startupGCStepKiB and type(threshold)=="number"
                    and threshold-mem >= startupGCStepKiB*4 then
                    nextStep = startupGCStepKiB*3
                else
                    nextStep = startupGCStepKiB*2
                end
                baseline = mem
            elseif mem < baseline then
                baseline = mem
                nextStep = startupGCStepKiB
            end
            local start = GetTime()
            setfenv(func, self:GetEnv())
            local success, err = pcall(func)
            local after = gcinfo()
            -- Automatic GC can reclaim earlier modules' allocations.
            if after < mem then baseline,nextStep = after,startupGCStepKiB end
            if success then
                self.performance[name] = {
                    time = GetTime() - start,
                    memory = math.max(0, after - mem)
                }
            else
                pcall(reserveAfterFailure)
                self:ReportError(name, err)
            end
        end
    end
    collectgarbage()
end

-- database

-- 同步所有档案的配置结构：合并新增项、修正类型不匹配。
-- 没有默认值声明的模块和键原样保留：同一模块的键可能由多个文件分别声明，
-- 某个文件漏拷或加载报错时，无法与已删除的设置区分，删除会丢失玩家设置。
-- 每次登录自动运行，幂等操作，无需手动改版本号
-- 旧版依赖控件在父项重新勾选时把 GetChecked() 的数字 1 写入存档。
-- 只修正这一种历史格式，其他布尔选项和导入值仍严格校验。
local function legacyChecked(def, value)
    return value == 1 and def and def[2] == "checkbox" and def[4] and type(def[1]) == "boolean"
end

-- 存档与导入共用基础校验。普通 NewDefaults 项不一定在 Tweaks.options，
-- 仅比较顶层类型会允许缺色、坏分量和无效尺寸进入框架构造函数。
local function ValidBaseSetting(mod, key, value, def)
    if type(value) ~= type(def[1]) or not DFUI.Tweaks:CheckValue(mod,key,value) then return false end
    if type(value) == "number" then
        if not IsFinite(value) then return false end
        -- 不按步长取整，保留旧档中仍在允许范围内的自定义缩放。
        if def[2] == "slider" then return value >= def[3][1] and value <= def[3][2] end
    elseif def[2] == "colour" then
        for i = 1, 3 do
            if not IsFinite(value[i]) or value[i] < 0 or value[i] > 1 then return false end
        end
    end
    return true
end

function DFUI:SyncProfiles()
    if not next(DFUI_PROFILES) then return 0, 0, 0 end

    local added, removed, fixed = 0, 0, 0

    -- 旧档案的法术缓存未区分角色。先留下当前档候选，待法术 API 就绪时核对。
    local active = DFUI_PROFILES[DFUI_CUR_PROFILE[UnitName("player")] or "Default"]
    local book = type(active) == "table" and active.SpellBook
    if type(book) == "table" and type(book.knownSpells) == "table" and type(book.newSpells) == "table" then
        self.legacySpellBook = { knownSpells = book.knownSpells, newSpells = book.newSpells }
    end

    -- The schema is fixed for this synchronous pass. Reuse successful
    -- validations for identical scalar values only, never for mutable tables.
    local first=next(DFUI_PROFILES)
    local checked=next(DFUI_PROFILES,first) and {}
    for profileName, profileData in pairs(DFUI_PROFILES) do
        if type(profileData) ~= "table" then
            profileData = {}
            DFUI_PROFILES[profileName] = profileData
            fixed = fixed + 1
        end
        local layout = profileData._FramePos
        if type(layout) == "table" then
            layout.__poslog = nil
            if type(layout._dump) == "table" and not next(layout._dump) then layout._dump = nil end
            if not next(layout) then profileData._FramePos = nil end
        elseif layout ~= nil then
            profileData._FramePos = nil
            fixed = fixed + 1
        end
        -- 旧 pwb 段的显示开关迁至 Map 后移除，不能丢掉 false。
        if type(profileData.pwb) == "table" and type(profileData.pwb.visible) == "boolean" then
            if type(profileData.Map) ~= "table" then profileData.Map = {} end
            if profileData.Map.pwbVisible == nil then profileData.Map.pwbVisible = profileData.pwb.visible end
            profileData.pwb = nil
            removed = removed + 1
        end

        -- 1) 合并新增模块和新增配置项
        for mod, def in pairs(self.defaults) do
            if type(profileData[mod]) ~= "table" then
                profileData[mod] = {}
                added = added + 1
            end
            local values=profileData[mod]
            local valid
            if checked then
                valid=checked[mod] or {}
                checked[mod]=valid
            end
            for key, val in pairs(def) do
                local defaultVal = val[1]
                local savedVal = values[key]
                if savedVal == nil then
                    values[key] = Clone(defaultVal)
                    added = added + 1
                elseif legacyChecked(val, savedVal) then
                    values[key] = true
                    fixed = fixed + 1
                elseif defaultVal ~= nil and not (valid and valid[key]==savedVal) then
                    local kind=type(savedVal)
                    if not ValidBaseSetting(mod,key,savedVal,val) then
                        values[key] = Clone(defaultVal)
                        fixed = fixed + 1
                    elseif valid and (kind=="boolean" or kind=="number" or kind=="string") then
                        valid[key]=savedVal
                    end
                end
            end
        end

        -- 2) 模块数据必须是表。其他类型不是设置，留下会使切换和复制档案失败。
        local invalid = {}
        for mod, data in pairs(profileData) do
            if type(data) ~= "table" then table.insert(invalid, mod) end
        end
        for _, mod in ipairs(invalid) do
            profileData[mod] = nil
            removed = removed + 1
        end
        fixed = fixed + NormalizeProfile(profileData, self.defaults)
    end

    return added, removed, fixed
end

-- Full plates and meter windows are normally shared by all profiles on
-- this character. Swap only at login, after the previous UI has saved them.
local function expeditionWindows(name)
    local record=DFUI_NameplateMigration and DFUI_NameplateMigration[name]
    -- A cached TOC may not yet include the template. Keep both window sets
    -- intact until it is available, even if this profile was already active.
    if not DFUI.expedition and record and record.expedition then return end
    local enabled=DFUI.expedition and name==DFUI.expedition.name and record and record.expedition
    local slot=DFUI_CUR_PROFILE.__expeditionWindows
    if type(slot)~="table" then slot=nil end
    if enabled then
        if slot and slot.active then return end
        local preset=slot or {}
        DFUI_CUR_PROFILE.__expeditionWindows={active=true,plates=DFUI_PlatesCharacter,meter=DFUI_MeterDB}
        DFUI_PlatesCharacter=preset.plates or {config=Clone(DFUI.expedition.plates)}
        DFUI_MeterDB=preset.meter or Clone(DFUI.expedition.meter)
        if not preset.meter and IsAddOnLoaded("ShaguDPS") then
            for _,cfg in ipairs(DFUI_MeterDB) do cfg.visibility=4 end
        end
    elseif slot and slot.active then
        DFUI_CUR_PROFILE.__expeditionWindows={plates=DFUI_PlatesCharacter,meter=DFUI_MeterDB}
        DFUI_PlatesCharacter,DFUI_MeterDB=slot.plates,slot.meter
    end
end

local function playerName()
    local char=UnitName("player")
    if type(char)=="string" and char~="" and char~=UNKNOWN and char~=UNKNOWNOBJECT then return char end
end

function DFUI:InitTempDB(char)
    char = char or playerName()
    if not char then return end
    self.profileCharacter = char
    if type(DFUI_NameplateMigration)~="table" then DFUI_NameplateMigration={} end
    if type(DFUI_SettingsHistory)~="table" then DFUI_SettingsHistory={} end
    if type(DFUI_CUR_PROFILE[char])~="string" or DFUI_CUR_PROFILE[char]=="" then
        DFUI_CUR_PROFILE[char]=nil
    end
    -- 旧版把角色诊断混在布局里。恢复账号档案前只迁移本角色的日志，
    -- 不把其他角色的诊断带进来，也不再让它参与布局判断和配置分享。
    local oldLog = DFUI_FRAMEPOS.__poslog
    if type(oldLog) == "table" and type(DFUI_CUR_PROFILE.__poslog) ~= "table" then
        local log = {}
        for _, entry in ipairs(oldLog) do
            if type(entry) == "string" then
                table.insert(log, entry)
                if table.getn(log) > 15 then table.remove(log, 1) end
            end
        end
        if next(log) then DFUI_CUR_PROFILE.__poslog = log end
    end
    DFUI_FRAMEPOS.__poslog = nil
    -- 另一角色可能已删除共享档案。回到默认档时，不把已删档布局写入默认档。
    local selected = DFUI_CUR_PROFILE[char]
    if selected and selected ~= "Default" and not DFUI_PROFILES[selected] then
        DFUI_FRAMEPOS = {}
        DFUI_CUR_PROFILE[char] = "Default"
    end

    -- 同步配置结构（自动检测变更，无需版本号）
    if self.PlateSettings then self.PlateSettings:BeforeSync() end
    self.Tweaks:BeforeSync()
    -- Migrate only saved values, after the legacy snapshot and before filling missing defaults.
    local sizes = self.Typography.UpgradeUnitSizes(DFUI_PROFILES, DFUI_DB_SETUP, DFUI_SettingsHistory,
        DFUI_CUR_PROFILE[char] or "Default")
    local added, removed, fixed = self:SyncProfiles()
    fixed = fixed + sizes
    if added + removed + fixed > 0 then
        local msg = "|cff00ccff[DFUI]|r 配置已同步"
        if added > 0 then msg = msg .. "  |cff00ff00+" .. added .. " 新增|r" end
        if removed > 0 then msg = msg .. "  |cffff6600-" .. removed .. " 清理|r" end
        if fixed > 0 then msg = msg .. "  |cffffff00~" .. fixed .. " 修正|r" end
        DEFAULT_CHAT_FRAME:AddMessage(msg)
    end

    -- set default profile if none exists
    if not DFUI_CUR_PROFILE[char] then
        DFUI_CUR_PROFILE[char] = "Default"
    end

    local cur = DFUI_CUR_PROFILE[char]

    -- ensure profile exists
    if not DFUI_PROFILES[cur] then
        DFUI_PROFILES[cur] = {}
    end

    expeditionWindows(cur)

    -- copy existing module settings from current profile
    for mod, tbl in pairs(DFUI_PROFILES[cur]) do
        if mod == "_FramePos" then
            -- Only replace a character's layout with a usable snapshot.
            -- Preserve a valid character position for a damaged entry.
            local layout = {}
            for fname, pos in pairs(tbl) do
                if type(fname)=="string" then
                    layout[fname] = self:CopyFramePos(pos) or self:CopyFramePos(DFUI_FRAMEPOS[fname])
                end
            end
            if next(layout) then DFUI_FRAMEPOS = layout end
        elseif type(tbl) == "table" then
            self.tempDB[mod] = self.tempDB[mod] or {}
            for key, value in pairs(tbl) do
                self.tempDB[mod][key] = Clone(value)
            end
        end
    end

    -- 档案没带布局、角色也没有历史位置（全新账号/角色/老档案）→
    -- 套用内置标准布局（core/layout.lua，aym 基准）。有任一已有数据则不碰。
    self.freshLayout=nil
    if self.defaultFramePos and not next(DFUI_FRAMEPOS) then
        -- Runtime provenance only. Never classify a matching old save as untouched.
        self.freshLayout=DFUI_FRAMEPOS
        for fname, pos in pairs(self.defaultFramePos) do
            DFUI_FRAMEPOS[fname] = self:CopyFramePos(pos)
        end
    end

    -- add missing defaults to tempDB
    for mod, def in pairs(self.defaults) do
        self.tempDB[mod] = self.tempDB[mod] or {}
        for key, val in pairs(def) do
            if self.tempDB[mod][key] == nil then
                self.tempDB[mod][key] = Clone(val[1])
            end
        end
    end
    NormalizeProfile(self.tempDB, self.defaults)
    if rawget(self,"Presets") then self.Presets:LocalActions(cur,self.tempDB) end
    if self.Assist and self.Assist.OnProfileChanged then self.Assist:OnProfileChanged() end
end

function DFUI:SetTempDB(mod, key, value)
    self:SetTempDBNoCallback(mod, key, value)
    return self:TriggerCallback(mod .. "_" .. key .. "_changed", self.tempDB[mod][key])
end

function DFUI:SetTempDBNoCallback(mod, key, value)
    if mod=="Bars" and key=="showGryphoon" and self.Presets then
        self.Presets.freshBar=nil
        local state=self.Presets:State()
        state.plainBar,state.autoBar=nil,nil
    end
    if self.PlateSettings then self.PlateSettings:Edited(mod,key) end
    self.Tweaks:Edited(mod,key)
    if not self.tempDB[mod] then self.tempDB[mod] = {} end
    if required[mod] and key == "enabled" then value = true end
    local old = self.tempDB[mod][key]
    self.tempDB[mod][key] = value
    -- 取消过期待执行动作是状态维护，无界面回调的写入也要执行。
    if old ~= value and self.Assist and self.Assist.OnSettingChanged then
        if mod == "Assist" then
            self.Assist:OnSettingChanged(key, old, value)
        elseif mod == "Items" and (key == "enabled" or key == "sellJunkButton") then
            -- 管理页静默切换物品增强也必须立即撤销已排队的手动出售。
            self.Assist:OnSettingChanged("sellJunkButton", old, value)
        end
    end
end

function DFUI:GetTempValue(name, key)
    if not self.tempDB[name] then
        return nil
    end

    return self.tempDB[name][key]
end

function DFUI:GetTempDB(mod, key)
    if not self.tempDB[mod] then return nil end
    return self.tempDB[mod][key]
end

-- Editors display effective visibility. Profiles and exports keep the explicit preference.
function DFUI:ControlValue(mod,key)
    if mod=="Bars" and key=="showGryphoon" and self.Presets and self.Presets:State().plainBar then return false end
    return self:GetTempDB(mod,key)
end

function DFUI:SaveTempDB()
    local char = self.profileCharacter or UnitName("player")
    if not char then return end
    local cur = DFUI_CUR_PROFILE[char] or "Default"

    -- 运行时布局单独维护。保存时另建档案外层，避免缓存上次保存的 _FramePos。
    local saved = {}
    for mod, data in pairs(self.tempDB) do
        if mod ~= "_FramePos" then saved[mod] = Clone(data) end
    end
    if DFUI_FRAMEPOS and next(DFUI_FRAMEPOS) then
        saved._FramePos = {}
        for name, pos in pairs(DFUI_FRAMEPOS) do
            if name ~= "__poslog" then saved._FramePos[name] = self:CopyFramePos(pos) end
        end
    end
    if rawget(self,"Presets") then self.Presets:LocalActions(cur,saved,true) end
    DFUI_PROFILES[cur] = saved
end

function DFUI:ResetDB()
    expeditionWindows("Default")
    DFUI_SettingsHistory = {}
    DFUI_NameplateMigration = {}
    DFUI_TweaksMigration = {}
    self.tempDB = {}
    if self.Assist and self.Assist.OnProfileChanged then self.Assist:OnProfileChanged() end
    DFUI_PROFILES = {}
    DFUI_DB_SETUP = {}
    DFUI_CUR_PROFILE = {}
    ReloadUI()
end

-- 编辑器的附加设置（小队框、关联和布局副本）按档案名存放在档案之外。
-- 取出独立副本供恢复点保存。
function DFUI:ProfileLayout(name)
    local all = DFUI_CUR_PROFILE.__layouts
    return type(all) == "table" and Clone(all[name]) or nil
end

function DFUI:SetProfileLayout(name, layout)
    local all = DFUI_CUR_PROFILE.__layouts
    if type(all) ~= "table" then
        if layout == nil then return end
        all = {}
        DFUI_CUR_PROFILE.__layouts = all
    end
    all[name] = Clone(layout)
end

-- profiles
function DFUI:CreateProfile(name)
    if type(name) ~= "string" or not string.find(name, "%S") then
        return false, "档案名不能为空"
    end
    if string.find(name, "[%c|]") or string.find(name, "^%s") or string.find(name, "%s$") then
        return false, "档案名不能包含控制符、竖线或首尾空格"
    end
    -- 按 UTF-8 字符而非字节计数，避免 EditBox 在中文字符中间截断。
    local _, length = string.gsub(name, "[^\128-\191]", "")
    if length > 10 then return false, "档案名最多 10 个字符" end
    if name ~= "Default" and string.lower(name) == "default" then return false, "该名称已保留" end
    if DFUI_PROFILES[name] ~= nil then return false, "档案名已存在" end
    self.Tweaks:ProfileUpdated(name)
    if self.PlateSettings then self.PlateSettings:NewProfile(name) end
    -- 同名旧档案可能由其他角色删除，本角色仍留有它的附加设置。
    self:SetProfileLayout(name, nil)
    if type(DFUI_CUR_PROFILE.__presets)=="table" then DFUI_CUR_PROFILE.__presets[name]=nil end
    DFUI_PROFILES[name] = {}
    for mod, def in pairs(self.defaults) do
        DFUI_PROFILES[name][mod] = {}
        for key, value in pairs(def) do
            DFUI_PROFILES[name][mod][key] = Clone(value[1])
        end
    end
    -- 新档案自带内置标准布局（aym 基准，core/layout.lua）
    if self.defaultFramePos then
        DFUI_PROFILES[name]["_FramePos"] = {}
        for fname, pos in pairs(self.defaultFramePos) do
            DFUI_PROFILES[name]["_FramePos"][fname] = self:CopyFramePos(pos)
        end
    end
    return true
end

-- Install a new account profile only on explicit confirmation. Never
-- identify an existing player profile by its display name alone.
function DFUI:CreateExpedition()
    if not self.expedition then return false,"巨龙远征模板未加载，请重启游戏。" end
    local name=self.expedition.name
    if DFUI_PROFILES[name]~=nil then return false,"同名档案已存在，请从左侧切换。" end
    local count=0
    for _ in pairs(DFUI_PROFILES) do count=count+1 end
    if count>=10 then return false,"已达到 10 个档案的上限。" end
    local profile=self:ImportCandidate(self.expedition.profile,true)
    local created,err=self:CreateProfile(name)
    if not created then return false,err end
    DFUI_PROFILES[name]=profile
    DFUI_NameplateMigration[name].expedition=true
    if not self:SwitchProfile(name,true) then
        DFUI_PROFILES[name],DFUI_NameplateMigration[name],DFUI_TweaksMigration[name]=nil,nil,nil
        return false,"切换失败，原档案已保留。"
    end
    -- A fresh installation must not reuse edits from a deleted copy.
    local slot=DFUI_CUR_PROFILE.__expeditionWindows
    if type(slot)=="table" and not slot.active then DFUI_CUR_PROFILE.__expeditionWindows=nil end
    return true
end

function DFUI:SwitchProfile(name, deferRefresh)
    local char = UnitName("player")
    if type(DFUI_PROFILES[name]) ~= "table" then return false end
    if name == DFUI_CUR_PROFILE[char] then return true end
    if self:SaveTempDB() == false then return false end
    if not self:LoadProfile(name, deferRefresh) then return false end
    DFUI_CUR_PROFILE[char] = name
    self.Tweaks.state = DFUI_TweaksMigration[name]
    -- 恢复框架位置
    if not deferRefresh and self.RestoreFramePositions then
        self:RestoreFramePositions()
    end
    return true
end

function DFUI:CopyProfile(from, tbl, keepEmptyLayout, deferRefresh, switching)
    local src = tbl or DFUI_PROFILES[from]
    if type(src) ~= "table" then return false end
    -- 主动切换/复制无布局的旧档案时回到内置布局，不能沿用上一份。
    local positions = src._FramePos or self.defaultFramePos or {}
    if type(positions) ~= "table" then return false end
    if not keepEmptyLayout and not next(positions) then positions = self.defaultFramePos or {} end
    local temp, layout = {}, {}
    for fname, pos in pairs(positions) do
        if fname ~= "__poslog" then layout[fname] = self:CopyFramePos(pos) end
    end
    for mod, data in pairs(src) do
        if mod ~= "_FramePos" then
            if type(data) ~= "table" then return false end
            temp[mod] = Clone(data)
        end
    end
    NormalizeProfile(temp, self.defaults)
    if switching and rawget(self,"Presets") then self.Presets:LocalActions(from,temp) end
    self.tempDB, DFUI_FRAMEPOS = temp, layout
    local workspace=self.gui.Base and self.gui.Base.workspace
    if workspace then workspace:ProfileChanged() end
    if self.PlateSettings then
        self.PlateSettings:Invalidate()
        if from and not switching then self.PlateSettings:Copied(src) end
    end
    if not deferRefresh and self.Assist and self.Assist.OnProfileChanged then self.Assist:OnProfileChanged() end
    return true
end

-- 构建独立候选档案，预览期间不写存档，也不触发设置回调。
function DFUI:ProfileSnapshot()
    local data = Clone(self.tempDB)
    data._FramePos = Clone(DFUI_FRAMEPOS)
    data._FramePos.__poslog = nil
    data._FramePos._dump = nil
    return data
end

function DFUI:ImportCandidate(source, replace)
    local target = self:ProfileSnapshot()
    local look = self.gui.GlobalLook
    if replace then
        target = { _FramePos = target._FramePos }
        for mod, settings in pairs(self.defaults) do
            target[mod] = {}
            for key, def in pairs(settings) do target[mod][key] = Clone(def[1]) end
        end
        if source._FramePos then target._FramePos = {} end
    end
    for mod, settings in pairs(source) do
        target[mod] = target[mod] or {}
        for key, value in pairs(settings) do
            if not (look and mod=="GUI-Dragonflight" and key=="globalLookOverrides") then
                target[mod][key] = Clone(value)
            end
        end
    end
    if look then look:MergeOverrides(target,source,source) end
    NormalizeProfile(target, self.defaults)
    return target
end

function DFUI:LoadProfile(name, deferRefresh)
    return self:CopyProfile(name, nil, nil, deferRefresh, true)
end

function DFUI:DeleteProfile(name, deferRefresh)
    if name == "Default" or not DFUI_PROFILES[name] then return false end
    if DFUI_CUR_PROFILE[UnitName("player")] == name then
        -- SwitchProfile 会保存当前档，先切换再删除，避免登出时将其写回。
        if not DFUI_PROFILES.Default and not self:CreateProfile("Default") then return false end
        if not self:SwitchProfile("Default", deferRefresh) then return false end
    end
    if type(DFUI_CUR_PROFILE.__importBackup) == "table" and DFUI_CUR_PROFILE.__importBackup.name == name then
        DFUI_CUR_PROFILE.__importBackup = nil
    end
    DFUI_PROFILES[name] = nil
    local workspace=self.gui.Base and self.gui.Base.workspace
    if workspace then workspace:Invalidate() end
    if type(DFUI_SettingsHistory)=='table' then DFUI_SettingsHistory[name]=nil end
    DFUI_TweaksMigration[name] = nil
    if DFUI_NameplateMigration then DFUI_NameplateMigration[name] = nil end
    self:SetProfileLayout(name, nil)
    if type(DFUI_CUR_PROFILE.__presets)=="table" then DFUI_CUR_PROFILE.__presets[name]=nil end
    return true
end

-- callbacks
function DFUI:NewCallbacks(mod, callbacks)
    local previous = {}
    -- Unit bars still have to commit their native anchors after initial values run.
    local function rollback()
        for name, old in pairs(previous) do self.callbacks[name] = old or nil end
    end
    for key, func in pairs(callbacks) do
        local cb = mod .. "_" .. key .. "_changed"
        previous[cb] = self.callbacks[cb] or false
        self.callbacks[cb] = {func}
        -- Initial values are part of construction. Do not publish callbacks
        -- for a half-built frame if one of them rejects its initial value.
        local ok, err = pcall(func, self.tempDB[mod] and self.tempDB[mod][key])
        if not ok then
            rollback()
            error(err, 0)
        end
    end
    return rollback
end

function DFUI:TriggerCallback(cb, value)
    if not self.callbacks[cb] then return end
    -- Keep notifying all listeners. Transactional callers also need to know
    -- that an update failed when the error reporter returns normally.
    local success = true
    for _, func in ipairs(self.callbacks[cb]) do
        local ok, err = pcall(func, value)
        if not ok then
            success = false
            self:ReportError(cb, err)
        end
    end
    return success
end

-- 模块名和键名都可能含下划线，按已有的设置项确定分界。
local function SplitCallbackName(name, settings)
    for mod, keys in pairs(settings) do
        local len = string.len(mod)
        if type(keys) == "table" and string.sub(name, 1, len + 1) == mod .. "_" then
            local key = string.sub(name, len + 2)
            if keys[key] ~= nil then return mod, key end
        end
    end
end

function DFUI:TriggerAllCallbacks()
    for cb in pairs(self.callbacks) do
        local name = string.gsub(cb, "_changed$", "")
        local mod, key = SplitCallbackName(name, self.defaults)
        if not mod then mod, key = SplitCallbackName(name, self.tempDB) end
        if not mod then
            local pos = string.find(name, "_[^_]*$")
            mod, key = string.sub(name, 1, pos - 1), string.sub(name, pos + 1)
        end
        local value = self.tempDB[mod] and self.tempDB[mod][key]

        self:TriggerCallback(cb, value)
    end
end

-- 档案序列化/反序列化（用于跨账号导入/导出配置）
do
    local function SerializeValue(val)
        local t = type(val)
        if t == "boolean" then
            return val and "T" or "F"
        elseif t == "number" then
            local s = string.format("%.4f", val)
            s = string.gsub(s, "%.?0+$", "")
            return s
        elseif t == "string" then
            local escaped = string.gsub(val, "([\"\\~,;{}=])", "\\%1")
            return "\"" .. escaped .. "\""
        elseif t == "table" then
            local isArray = true
            local maxn = 0
            for k, _ in pairs(val) do
                if type(k) == "number" and k == math.floor(k) and k > 0 then
                    if k > maxn then maxn = k end
                else
                    isArray = false
                    break
                end
            end
            if isArray and maxn > 0 then
                local parts = {}
                for i = 1, maxn do
                    table.insert(parts, SerializeValue(val[i]))
                end
                return "{" .. table.concat(parts, ";") .. "}"
            else
                local parts = {}
                for k, v in pairs(val) do
                    table.insert(parts, tostring(k) .. "=" .. SerializeValue(v))
                end
                table.sort(parts)
                return "{" .. table.concat(parts, ";") .. "}"
            end
        end
        return "nil"
    end

    local function Checksum(str)
        local sum = 0
        for i = 1, string.len(str) do
            sum = sum + string.byte(str, i)
        end
        return math.mod(sum, 65536)
    end

    -- EditBox doubles pipes on paste and the import dialog strips line breaks.
    -- Escape the whole payload (including frame names) only when necessary.
    -- "!1~" cannot start a valid module or a DFUI2 section length. Old readers
    -- reject it instead of silently applying escaped settings as literal text.
    local function EncodeBody(body)
        if not string.find(body, "[|%z\1-\31\127]") then return body end
        return "!1~" .. string.gsub(body, "[%%|%z\1-\31\127]", function(c)
            return string.format("%%%02X", string.byte(c))
        end)
    end

    local function DecodeBody(body)
        if string.sub(body, 1, 3) ~= "!1~" then return body end
        local plain = string.gsub(string.sub(body, 4), "%%(%x%x)", function(hex)
            return string.char(tonumber(hex, 16))
        end)
        if EncodeBody(plain) == body then return plain end
    end

    -- Old exports contain literal pipes. Undo exactly one complete EditBox
    -- escaping pass only if the original checksum confirms the result.
    local function VerifiedBody(body, expected, sep)
        if Checksum(body) == expected then return body end
        if sep == "|" then
            if string.sub(body, 1, 1) ~= "|" then return end
            body = string.sub(body, 2)
        elseif not string.find(body, "||", 1, true) then
            return
        end
        local plain = string.gsub(body, "||", "|")
        if Checksum(plain) == expected and string.gsub(plain, "|", "||") == body then
            return plain
        end
    end

    -- Only diagnose an exact repeat. Never silently choose one of two codes.
    function DFUI:IsRepeatedShareCode(code)
        if type(code) ~= "string" or not string.find(code, "^DFUI[12]#") then return false end
        local half = string.len(code) / 2
        return half == math.floor(half) and string.sub(code, 1, half) == string.sub(code, half + 1)
    end

    -- 只在引号和表外拆分，数组元素也使用同一套转义规则。
    local function SplitTopLevel(str, sep)
        local parts, depth, inQuote = {}, 0, false
        local start, i, len = 1, 1, string.len(str)
        while i <= len do
            local c = string.sub(str, i, i)
            if c == "\\" and inQuote then
                i = i + 1
            elseif c == "\"" then
                inQuote = not inQuote
            elseif not inQuote then
                if c == "{" then
                    depth = depth + 1
                    if depth > 8 then return nil end
                elseif c == "}" then
                    depth = depth - 1
                    if depth < 0 then return nil end
                elseif c == sep and depth == 0 then
                    if i == start or i == len then return nil end
                    table.insert(parts, string.sub(str, start, i - 1))
                    start = i + 1
                end
            end
            i = i + 1
        end
        if inQuote or depth ~= 0 then return nil end
        if start <= len then table.insert(parts, string.sub(str, start)) end
        return parts
    end

    local function DeserializeValue(str)
        if not str or str == "" or str == "nil" then return nil end
        if str == "T" then return true end
        if str == "F" then return false end
        if string.sub(str, 1, 1) == "\"" and string.sub(str, -1) == "\"" then
            local inner = string.sub(str, 2, -2)
            inner = string.gsub(inner, "\\(.)", "%1")
            return inner
        end
        local num = tonumber(str)
        if num then return num end
        if string.sub(str, 1, 1) == "{" and string.sub(str, -1) == "}" then
            local parts = SplitTopLevel(string.sub(str, 2, -2), ";")
            if not parts then return nil end
            local result = {}
            for idx, part in ipairs(parts) do
                local kv = SplitTopLevel(part, "=")
                if not kv or kv[3] then return nil end
                local key = kv[2] and kv[1] or idx
                local val = DeserializeValue(kv[2] or kv[1])
                if val == nil or result[key] ~= nil then return nil end
                result[key] = val
            end
            return result
        end
        return str
    end

    local function ValidSetting(mod, key, value, def)
        if not ValidBaseSetting(mod,key,value,def) then return false end
        if type(value) == "number" then
            if def[2] == "slider" then return true end
            if mod == "Assist" and string.find(key, "^roll") then
                return value == 0 or value == 1 or value == 2 or value == 3
            end
            if mod == "SuperWoW" and key == "fov" then return value >= 0.1 and value <= 3.14 end
            if mod == "SuperWoW" and key == "selectionCircleStyle" then
                return value >= 1 and value <= 4 and value == math.floor(value)
            end
        elseif type(value) == "table" then
            if mod == "Gui-shag" and key == "shaguSnapshot" then
                for name, v in pairs(value) do
                    if type(name) ~= "string" or (v ~= 0 and v ~= 1) then return false end
                end
            elseif mod == "Collector" and key == "buttonOrder" then
                for i, v in pairs(value) do
                    if type(i) ~= "number" or type(v) ~= "string" then return false end
                end
            end
        end
        return true
    end

    -- DFUI2 wraps an ordinary verified profile and a length-delimited settings
    -- extension. Both sections use the existing data-only codec.
    function DFUI:PackPreset(profile, extra)
        local section=SerializeValue(extra)
        local body=EncodeBody(string.len(section).."~"..section..self:SerializeProfile(nil,profile))
        return "DFUI2#"..Checksum(body).."~"..body
    end

    function DFUI:UnpackPreset(code)
        if type(code)~="string" or string.len(code)>131072 then return end
        code=string.gsub(string.gsub(code,"[\r\n]",""),"^%s*(.-)%s*$","%1")
        local extra
        if string.sub(code,1,6)=="DFUI2#" then
            local _,_,sum,body=string.find(code,"^DFUI2#(%d+)~(.+)$")
            body=body and VerifiedBody(body,tonumber(sum))
            body=body and DecodeBody(body)
            if not body then return end
            local _,_,len,tail=string.find(body,"^(%d+)~(.+)$")
            len=tonumber(len)
            if not len or len<2 or len>=string.len(tail) then return end
            extra=DeserializeValue(string.sub(tail,1,len))
            if type(extra)~="table" then return end
            code=string.sub(tail,len+1)
        end
        local profile,err,info=self:DeserializeProfile(code)
        if not profile or not info.verified then return end
        return profile,extra,info
    end

    function DFUI:SerializeProfile(profileName, candidate)
        local profile = candidate or DFUI_PROFILES[profileName]
        if not profile then return nil end
        local modules = {}
        local modNames = {}
        for mod in pairs(profile) do
            -- 存档可能保留未声明的旧数据。导入端不接受它，其中的特殊字符还会破坏整串。
            if mod ~= "Gui-shag" and (mod == "_FramePos" or self.defaults[mod]) then table.insert(modNames, mod) end
        end
        table.sort(modNames)
        for _, mod in ipairs(modNames) do
            local data = profile[mod]
            if type(data) == "table" then
                local kvPairs = {}
                local keys = {}
                for k in pairs(data) do
                    if mod == "_FramePos" then
                        if k ~= "__poslog" then table.insert(keys, k) end
                    elseif self.defaults[mod][k] or (mod=="GUI-Dragonflight" and self.gui.GlobalLook
                        and self.gui.GlobalLook:ValidMetadata(k,data[k])) then
                        table.insert(keys, k)
                    end
                end
                table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
                for _, key in ipairs(keys) do
                    table.insert(kvPairs, tostring(key) .. "=" .. SerializeValue(data[key]))
                end
                table.insert(modules, mod .. ":" .. table.concat(kvPairs, ","))
            end
        end
        local body = EncodeBody(table.concat(modules, "~"))
        local checksum = Checksum(body)
        return "DFUI1#" .. checksum .. "~" .. body
    end

    function DFUI:DeserializeProfile(str)
        if type(str) ~= "string" or str == "" then
            return nil, "空字符串"
        end
        str = string.gsub(str, "^%s+", "")
        str = string.gsub(str, "%s+$", "")
        str = string.gsub(str, "\n", "")
        str = string.gsub(str, "\r", "")
        if self:IsRepeatedShareCode(str) then return nil, "分享码重复，请清空后只粘贴一次" end
        local _, _, digits, sep, body = string.find(str, "^DFUI1#(%d+)([~|])(.*)$")
        -- 旧串首段正好是 RangeIndicator 时，分隔符本身也可能被客户端吞掉。
        if not digits then
            local _, _, prefix, tail = string.find(str, "^DFUI1#(%d+)(angeIndicator:.*)$")
            if prefix then digits, sep, body = prefix, "|", "R" .. tail end
        end
        local expected = tonumber(digits or "")
        if not expected or expected > 65535 then return nil, "无效格式或校验和" end
        local info = { skipped=0, repaired=0, fonts=0, verified=true, keys=0 }
        local verified = VerifiedBody(body, expected, sep)
        if verified then
            if verified ~= body then info.repaired = info.repaired + 1 end
            body = DecodeBody(verified)
            if not body then return nil, "配置格式错误" end
        else
            if sep ~= "|" then return nil, "校验和不匹配（数据可能被截断或损坏）" end
            -- 旧客户端可能吞掉模块边界的 |R。只接受唯一且校验通过的原文。
            local restored, matches = string.gsub(body, "([^R|])angeIndicator:", "%1|RangeIndicator:")
            if matches == 1 and Checksum(restored) == expected then
                body = restored
            elseif expected == 0 then
                -- 旧的零校验占位串只允许预览，禁止据此写入。
                info.verified = false
            else
                return nil, "旧版校验和不匹配"
            end
        end
        -- 兼容旧字段，只接受当前仍可识别的配置。校验完成前不触碰存档。
        local result, seen = {}, {}
        local moduleParts = SplitTopLevel(body, sep)
        if not moduleParts then return nil, "配置格式错误" end
        for _, modStr in ipairs(moduleParts) do
            local colonPos = string.find(modStr, ":")
            if not colonPos or colonPos == 1 then return nil, "无效配置段" end
            local mod = string.sub(modStr, 1, colonPos - 1)
            if seen[mod] then return nil, "重复的配置段" end
            seen[mod] = true
            local kvParts = SplitTopLevel(string.sub(modStr, colonPos + 1), ",")
            if not kvParts then return nil, "无效配置段" end
            for _, kv in ipairs(kvParts) do
                local eq = string.find(kv, "=")
                if not eq or eq == 1 then return nil, "无效配置项" end
                local key = string.sub(kv, 1, eq - 1)
                local name = mod
                if name == "pwb" and key == "visible" then name, key = "Map", "pwbVisible" end
                local def = self.defaults[name] and self.defaults[name][key]
                -- 仅在读旧分享串时保留此布尔值，整段读完后由 NormalizeProfile 处理。
                if name=="Xprep" and key=="showXpOnGain" then def={false} end
                local look = name=="GUI-Dragonflight" and self.gui.GlobalLook
                local metadata = look and look.metadata[key]
                -- 部分旧版档案含空诊断项，仅跳过这个占位值；真实框体仍须完整校验。
                local isFrame = name == "_FramePos" and key ~= "__poslog"
                    and not (key == "_dump" and string.sub(kv, eq + 1) == "{}")
                if def or isFrame or metadata then
                    local val = DeserializeValue(string.sub(kv, eq + 1))
                    if legacyChecked(def, val) then
                        val = true
                        info.repaired = info.repaired + 1
                    end
                    if isFrame then
                        if not self:IsFramePositionTarget(key) then return nil, "布局框体无效" end
                        if not ValidFramePos(val) then return nil, "布局坐标无效" end
                        val = self:CopyFramePos(val)
                    elseif not (metadata and look:ValidMetadata(key,val) or def and ValidSetting(name,key,val,def)) then
                        return nil, "配置值无效：" .. name .. "." .. key
                    end
                    if required[name] and key == "enabled" and not val then
                        val = true
                        info.repaired = info.repaired + 1
                    elseif def and def[2] == "dropdown" and type(def[3]) == "table"
                        and type(val) == "string" and string.find(string.lower(key), "font$") then
                        local known = false
                        for _, choice in ipairs(def[3]) do if choice == val then known = true end end
                        if not known then
                            val = def[1]
                            info.fonts = info.fonts + 1
                        end
                    end
                    result[name] = result[name] or {}
                    if result[name][key] ~= nil then return nil, "重复的配置项" end
                    result[name][key] = val
                    info.keys = info.keys + 1
                else
                    info.skipped = info.skipped + 1
                end
            end
        end
        if not next(result) then return nil, "没有可用的配置项" end
        if result.Raid then self.Tweaks:KeepRaidLayout(result) end
        info.repaired = info.repaired + NormalizeProfile(result)
        return result, nil, info
    end
end

-- A visible panel can promote unfinished work without forcing
-- the other panels to load or waiting for the background grace period.
local foreground = {}
local activePanelJob
local preparation, cursor, delay, lifetime = {}, 1, 4, 45
-- Some 1.12 clients expose raw counter ticks instead of milliseconds.
-- Measure across normal rendered frames, never busy-wait during login.
local ticksPerMS, sampleStart, sampleSeconds = 1, nil, 0
local function sampleClock(elapsed)
    if not debugprofilestop or sampleSeconds >= .25 then return end
    -- The first elapsed interval can include the loading screen even though
    -- the counter sample started after it. Ignore that partial interval.
    if not sampleStart or elapsed > .1 then
        sampleStart, sampleSeconds = debugprofilestop(), 0
        return
    end
    sampleSeconds = sampleSeconds + elapsed
    if sampleSeconds >= .25 then
        local rate = (debugprofilestop()-sampleStart)/(sampleSeconds*1000)
        if rate > 2 then ticksPerMS = rate end
    end
end
local inWorld, firstWorldFrame
local function finishPreparation()
    DFUI:SetScript("OnUpdate", nil)
    lifetime = 0
    preparation = {}
end

-- One visible panel per frame. Rotate simultaneous opens, e.g. bank and bags.
-- Even without a profiling clock the hard item cap bounds each batch.
local function advancePanel(job, elapsed)
    local slow = elapsed > .025 or (GetFramerate and GetFramerate() < 45)
        or (UnitAffectingCombat and UnitAffectingCombat("player"))
    local start = debugprofilestop and debugprofilestop()
    local limit = slow and 3 or 8
    local budget = (slow and .65 or 1.5)*ticksPerMS
    for i = 1, limit do
        if not job.owner:IsVisible() then return true end
        local done, yieldFrame = job.step()
        if done or job.replaced then return true end
        if yieldFrame or (start and debugprofilestop()-start >= budget) then break end
    end
end

local function prepareOne()
    local elapsed = arg1
    sampleClock(elapsed)
    -- Loading screens can account for the entire first interval. Preserve
    -- the real interval for the visible job cap, but not the idle timers.
    local live = firstWorldFrame and elapsed > .1 and 0 or elapsed
    firstWorldFrame = nil
    lifetime = lifetime - live
    delay = delay - live
    if foreground[1] then
        local job = table.remove(foreground, 1)
        activePanelJob = job
        local ok, done = pcall(advancePanel, job, elapsed)
        activePanelJob = nil
        if not ok then DFUI:ReportError("panel", done)
        elseif not done then table.insert(foreground, job) end
        return
    end
    if lifetime <= 0 then finishPreparation() return end
    if delay > 0 then return end
    if elapsed > .025 or (GetFramerate and GetFramerate() < 45)
        or (UnitAffectingCombat and UnitAffectingCombat("player"))
        or (IsMouselooking and IsMouselooking()) or (CursorHasItem and CursorHasItem()) then
        delay = .5
        return
    end
    local start = debugprofilestop and debugprofilestop()
    local ok, done = pcall(preparation[cursor])
    if start and debugprofilestop() - start > .6*ticksPerMS then delay = .25 end
    if not ok or done then
        table.remove(preparation, cursor)
    else
        cursor = cursor + 1
    end
    if cursor > table.getn(preparation) then cursor = 1 end
    if not preparation[1] then finishPreparation() end
    if not ok then DFUI:ReportError("panel", done) end
end

-- A cache invalidation may arrive after the original startup worker stopped.
-- Coalesce repeated notifications and never extend another job's deadline.
function DFUI:PreparePanel(step,refresh)
    if refresh then
        for _,pending in ipairs(preparation) do if pending==step then return end end
        if not preparation[1] and lifetime<=0 then
            cursor,lifetime=1,45
            if inWorld and not firstWorldFrame then delay=.5 end
        end
        if inWorld and not self:GetScript("OnUpdate") then self:SetScript("OnUpdate",prepareOne) end
    end
    table.insert(preparation,step)
end

-- Replace a pending snapshot when a panel is reopened or its data changes.
function DFUI:StagePanel(owner, step)
    -- The 45-second deadline applies to hidden work only. A cold first
    -- display can still borrow the worker, which detaches again when done.
    if inWorld and not self:GetScript("OnUpdate") then self:SetScript("OnUpdate", prepareOne) end
    if self:GetScript("OnUpdate") ~= prepareOne then return false end
    -- A step can synchronously refresh its owner while it is out of the queue.
    if activePanelJob and activePanelJob.owner == owner then activePanelJob.replaced = true end
    for _, job in ipairs(foreground) do
        if job.owner == owner then job.step = step return true end
    end
    table.insert(foreground, {owner=owner, step=step})
    return true
end

-- init handler
DFUI:RegisterEvent("PLAYER_ENTERING_WORLD")
DFUI:RegisterEvent("PLAYER_LEAVING_WORLD")
DFUI:RegisterEvent("ADDON_LOADED")
DFUI:RegisterEvent("VARIABLES_LOADED")
DFUI:RegisterEvent("PLAYER_LOGOUT")
DFUI:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" then
        inWorld, firstWorldFrame = true, true
        delay = 4
        sampleStart, sampleSeconds = nil, 0
        if preparation[1] or foreground[1] then DFUI:SetScript("OnUpdate", prepareOne)
        else finishPreparation() end
        return
    elseif event == "PLAYER_LEAVING_WORLD" then
        inWorld = nil
        DFUI:SetScript("OnUpdate", nil)
        return
    end
    if event == "ADDON_LOADED" and type(arg1)=="string" then
        DFUI:CheckAddon(arg1)
    end
    if event == "ADDON_LOADED" and type(arg1)=="string" and string.lower(arg1)==string.lower(DFUI:GetInfoOrCons("name"))
        or (event=="VARIABLES_LOADED" or event=="PLAYER_LOGIN") and waitingForName then
        if boot then return end
        -- Do not create a profile for a placeholder or run a first-install
        -- migration until the character's saved data can be addressed.
        local char=playerName()
        if not char then
            waitingForName=true
            if event=="PLAYER_LOGIN" then
                -- Never start half the UI after login, or save a placeholder
                -- profile. Keep the native controls until a clean reload.
                boot=true
                DFUI.loginQueue=nil
                DFUI:UnregisterEvent("PLAYER_LOGIN")
                print("角色名称暂不可用，已保留原档案。角色就绪后可用 /reload 重载。")
            elseif not DFUI.loginQueue then
                DFUI.loginQueue={}
                DFUI:RegisterEvent("PLAYER_LOGIN")
            end
            return
        end
        if waitingForName then
            DFUI:UnregisterEvent("PLAYER_LOGIN")
            if event~="PLAYER_LOGIN" then DFUI.loginQueue=nil end
        end
        waitingForName = false
        boot = true
        if DFUI.L == sourceLabel then
            print("data/ui_locale.lua 未载入，暂用原始文字。请检查插件文件后重载。")
        end

        -- Prefer each populated current section. An empty DFF table is not
        -- evidence that the older DFRL data can be discarded.
        local damaged
        local function migrate(current, newer, older)
            if type(current)~="table" then
                damaged=true
                current={}
            end
            if next(current) then return current end
            if type(newer)=="table" and next(newer) then return Clone(newer) end
            if type(older)=="table" and next(older) then return Clone(older) end
            if newer~=nil and type(newer)~="table" or older~=nil and type(older)~="table" then damaged=true end
            return current
        end
        DFUI_PROFILES=migrate(DFUI_PROFILES,DFF_PROFILES,DFRL_PROFILES)
        DFUI_DB_SETUP=migrate(DFUI_DB_SETUP,DFF_DB_SETUP,DFRL_DB_SETUP)
        DFUI_CUR_PROFILE=migrate(DFUI_CUR_PROFILE,DFF_CUR_PROFILE,DFRL_CUR_PROFILE)
        DFUI_FRAMEPOS=migrate(DFUI_FRAMEPOS,DFF_FRAMEPOS,DFRL_FRAMEPOS)
        -- Character panels, social notes, raid clicks and map navigation
        -- share this root. A bad scalar must not break every zone entry.
        if DFUI_CharacterDB~=nil and type(DFUI_CharacterDB)~="table" then
            DFUI_CharacterDB={}
            damaged=true
        end
        if damaged then print("存档部分字段无效，已保留可用配置。") end

        -- Detect addons that loaded before us (alphabetically earlier)
        for _, name in ipairs({"Bagshui", "Immersion"}) do
            if IsAddOnLoaded(name) then DFUI:CheckAddon(name) end
        end

        -- Resolve before filling defaults. Old accounts never consented to
        -- enabling vendor actions or replacing spell ranks on future alts.
        if rawget(DFUI,"Presets") and not damaged then DFUI.Presets:PrepareLogin(char) end
        DFUI:InitTempDB(char)
        profileReady = true
        DFUI.Tweaks:CheckOwners()
        DFUI:RunMods()
        if DFUI.gui.Base then DFUI.gui.Base.enableWorkspace=true end
        local queued=DFUI.loginQueue
        if queued then
            DFUI.loginQueue=nil
            for _,fn in ipairs(queued) do DFUI:RunLogin(fn) end
        end
        print("欢迎使用 |cffffd200Dragonflight|r。")
        print("输入 |cffdddddd/dfui|r 或按 |cffddddddEsc|r 选择「Dragonflight」打开设置。")
    end
    -- Never replace a valid profile with a partial table after failed startup.
    if event == "PLAYER_LOGOUT" and profileReady then
        DFUI:SaveTempDB()
    end
end)
