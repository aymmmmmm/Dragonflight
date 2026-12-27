setfenv(1, DFUI:GetEnv())

-- ═══════════════════════════════════════════════════════════════
-- 法术书「未学技能」数据层
--   1.12/Turtle API 无法凭空枚举未学法术或其可学等级，唯一来源 = 训练师窗口。
--   监听 TRAINER_SHOW，扫描职业训练师（vanilla 一次列出该职业 1-60 级全部可
--   训练法术，含等级不够的灰色项 + 各级 LevelReq），写入独立 SavedVariables
--   DFUI_TrainerSpells[class]（按职业共享，同职业小号复用）。
--   再与已学法术做差集 → 未学清单 + 已学法术的"下一等级所需等级"。
--   移植自 _dev/ModernSpellBook/Spellbook/MSB_TrainerData.lua，去掉 MSB 框架依赖。
-- ═══════════════════════════════════════════════════════════════

-- 内存引用，PLAYER_ENTERING_WORLD 时指向 DFUI_TrainerSpells[class]
local trainerDB = nil
-- 计算缓存，TRAINER_SHOW 采集 / SPELLS_CHANGED / 进世界 时失效
local unlearnedCache = nil

local function InvalidateCache()
    unlearnedCache = nil
end

local function Trim(s)
    if not s then return s end
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

-- rank 文本 → 数字（"Rank 5"/"等级 5"/"5" → 5；"Passive"/无 → 0）
local function RankNum(r)
    if not r then return 0 end
    local _, _, d = string.find(r, "(%d+)")
    return tonumber(d) or 0
end

-- tab/分类名归一化：去 Turtle 的 Zz 前缀 + 去 " Combat" + trim + 小写
local function NormName(s)
    if not s then return "" end
    s = string.gsub(s, "^[Zz]+(%u)", "%1")
    s = string.gsub(s, " Combat", "")
    s = Trim(s)
    return string.lower(s)
end

-- 右侧收藏 tab（坐骑/小伙伴/玩具）—— 不作为未学法术容器
local function IsRightSideTabName(name)
    if not name then return false end
    return string.find(name, "坐骑") or string.find(name, "坐騎") or string.find(name, "[Mm]ount")
        or string.find(name, "小伙伴") or string.find(name, "小夥伴") or string.find(name, "[Cc]ompanion")
        or string.find(name, "玩具") or string.find(name, "[Tt]oy")
end

-- =================== 过滤器 ===================================
-- 读取玩家当前的勾选，供采集后还原。没有读取接口时返回 vanilla 默认值（仅显示"可学"）。
local function SaveTrainerFilters()
    local saved = { available = 1 }
    if GetTrainerServiceTypeFilter then
        for _, kind in ipairs({"available", "unavailable", "used"}) do
            local on = GetTrainerServiceTypeFilter(kind)
            saved[kind] = on and on ~= 0 and 1 or nil
        end
    end
    return saved
end

-- 全部打开才能枚举完整列表。
local function OpenTrainerFilters()
    if not SetTrainerServiceTypeFilter then return end
    SetTrainerServiceTypeFilter("available", 1, 0)
    SetTrainerServiceTypeFilter("unavailable", 1, 0)
    SetTrainerServiceTypeFilter("used", 1, 0)
end

-- 关项必须传 nil（WoW C 端 lua_toboolean：0 也算真）。
local function RestoreTrainerFilters(saved)
    if not SetTrainerServiceTypeFilter then return end
    SetTrainerServiceTypeFilter("available", saved.available)
    SetTrainerServiceTypeFilter("unavailable", saved.unavailable)
    SetTrainerServiceTypeFilter("used", saved.used)
end

-- =================== 采集 =====================================
local function CaptureTrainerData(force)
    if not trainerDB then return end
    if not GetNumTrainerServices then return end
    -- 每个训练师只「首访扫一次」：不同训练师教的技能不同 → 各自首访扫一次，按 key=法术名|rank
    -- 幂等合并进 trainerDB 累积补全；已扫过的训练师再打开，完全不翻过滤器、不干预，原生窗口
    -- 保持纯净（不再每次显示已学/未学）。以 UnitName("target") 作训练师标识（开窗必选中该 NPC）。
    local who = UnitName and UnitName("target") or nil
    if not force and who and trainerDB._scanned and trainerDB._scanned[who] then return end
    local ready, num = pcall(GetNumTrainerServices)
    if not ready or not num or num == 0 then return end

    -- 职业分类集合：天赋树名 + 法术书 tab 名 + 通用 —— 用于判定"是否职业训练师"
    -- 及"哪些 service 表头是有效职业分类"（武器/防御等非职业表头会被排除）
    local classCats = {}
    if GetNumTalentTabs then
        for t = 1, GetNumTalentTabs() do
            local n = GetTalentTabInfo(t)
            if n then classCats[Trim(n)] = true end
        end
    end
    for i = 1, (GetNumSpellTabs() or 0) do
        local n = GetSpellTabInfo(i)
        if n then classCats[Trim(n)] = true end
    end
    classCats[GENERAL or "General"] = true

    -- 判定职业训练师：任一 service 表头匹配职业分类
    local isClass = false
    for i = 1, num do
        local ok, nm = pcall(GetTrainerServiceInfo, i)
        if ok and nm and classCats[Trim(nm)] then
            isClass = true
            break
        end
    end
    if not isClass then return end

    -- 只在完整读到职业训练师记录后合并。失败时不能破坏同职业角色共享的旧数据。
    local staged = {}
    local captured, newCount = 0, 0
    local filters = SaveTrainerFilters()
    local ok = pcall(function()
        OpenTrainerFilters()
        local category
        for i = 1, GetNumTrainerServices() do
            local name, rank = GetTrainerServiceInfo(i)
            name, rank = Trim(name), Trim(rank) or ""
            if not name or name == "" then error("incomplete trainer data") end
            local icon = GetTrainerServiceIcon(i)
            if not icon or icon == "" or icon == 0 then
                category = classCats[name] and name or nil
            elseif category then
                local key = name .. "|" .. rank
                if not trainerDB[key] and not staged[key] then newCount = newCount + 1 end
                staged[key] = {
                    name = name, rank = rank, rankNum = RankNum(rank),
                    levelReq = GetTrainerServiceLevelReq and GetTrainerServiceLevelReq(i) or 0,
                    icon = icon, category = category,
                }
                captured = captured + 1
            end
        end
    end)

    -- 读取失败也要还原，原生训练师窗口继续按玩家的勾选显示。
    pcall(RestoreTrainerFilters, filters)

    if not ok or captured == 0 then return end
    for key, entry in pairs(staged) do trainerDB[key] = entry end
    trainerDB._captured = true
    if who then
        trainerDB._scanned = trainerDB._scanned or {}
        trainerDB._scanned[who] = true
    end
    InvalidateCache()

    -- 只在本次真有「新」技能进库时提示，避免反复开同一训练师重复刷屏
    if newCount > 0 and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[DFUI 法术书]|r 新采集 " .. newCount .. " 条可学法术")
    end

    -- 法术书若开着，立即刷新
    if DFUI.RefreshSpellbookFromTrainer then DFUI.RefreshSpellbookFromTrainer() end
    return captured
end

-- =================== 计算未学 / 下一级 =========================
local function ComputeUnlearned()
    local result = { byTab = {}, nextRank = {}, captured = false }
    if not trainerDB then return result end
    result.captured = trainerDB._captured and true or false

    -- 1. 已学集合：每个法术名的最高已学 rank；同时建 spell tab 归一名 → index 映射
    local knownHighest = {}
    local tabByNorm = {}
    local numTabs = GetNumSpellTabs() or 0
    for ti = 1, numTabs do
        local tname, _, offset, num = GetSpellTabInfo(ti)
        if tname and type(offset) == "number" and type(num) == "number" then
            -- 与 CreateDynamicTabs 一致。低等级角色可能还没有对应的职业页。
            if num > 0 and tname ~= "" and not IsRightSideTabName(tname) then
                tabByNorm[NormName(tname)] = ti
            end
            for s = 1, num do
                local sn, sr = GetSpellName(offset + s, BOOKTYPE_SPELL)
                if sn then
                    local rn = RankNum(sr)
                    if not knownHighest[sn] or rn > knownHighest[sn] then
                        knownHighest[sn] = rn
                    end
                end
            end
        end
    end

    -- 2. 按法术名聚合训练师条目
    local byName = {}
    for key, e in pairs(trainerDB) do
        if type(e) == "table" and e.name then
            byName[e.name] = byName[e.name] or {}
            table.insert(byName[e.name], e)
        end
    end

    -- 3. 每法术折叠成"下一个可学 rank"（比当前已学最高 rank 高的最低 rank）
    --    addedUnlearned 记录已进未学列表的法术名，供 3.5 天赋扫描去重
    local addedUnlearned = {}
    for name, list in pairs(byName) do
        local highest = knownHighest[name]   -- nil = 完全未学
        local nextEntry = nil
        for _, e in ipairs(list) do
            if (not highest) or e.rankNum > highest then
                if not nextEntry or e.rankNum < nextEntry.rankNum then
                    nextEntry = e
                end
            end
        end
        if nextEntry then
            if highest then
                -- 已学但有更高 rank → 标注已学法术的"下一等级所需角色等级"
                result.nextRank[name] = nextEntry.levelReq
            else
                -- 缺页只暂缓展示，保留同职业共享的训练记录。
                local ti = tabByNorm[NormName(nextEntry.category)]
                if ti then
                    result.byTab[ti] = result.byTab[ti] or {}
                    table.insert(result.byTab[ti], {
                        index       = nil,
                        name        = name,
                        rank        = nextEntry.rank,
                        variant     = nil,
                        variantRank = 0,
                        texture     = nextEntry.icon,
                        isPassive   = false,
                        isRacial    = false,
                        tabIndex    = ti,
                        isUnlearned = true,
                        levelReq    = nextEntry.levelReq or 0,
                    })
                    addedUnlearned[name] = true
                end
            end
        end
    end

    -- 3.5 天赋树扫描：补回未点的主动天赋（训练师不列未点天赋 → 训练师单源会漏）
    --     移植自 MSB：currRank==0 且(单 rank 或 训练师有其 rank)视为主动 → 补入；
    --     多 rank 天赋视作被动（强化XX/专精类）跳过。等级 = 10+(tier-1)*5。
    if GetNumTalentTabs and GetNumTalents and GetTalentInfo then
        for t = 1, GetNumTalentTabs() do
            local talentTabName = GetTalentTabInfo(t)
            local ti = talentTabName and tabByNorm[NormName(talentTabName)]
            if ti then
                for i = 1, GetNumTalents(t) do
                    local tn, icon, tier, _, currRank, maxRank = GetTalentInfo(t, i)
                    if tn and currRank == 0 and not knownHighest[tn] and not addedUnlearned[tn] then
                        if maxRank == 1 or byName[tn] then
                            addedUnlearned[tn] = true
                            result.byTab[ti] = result.byTab[ti] or {}
                            table.insert(result.byTab[ti], {
                                index       = nil,
                                name        = tn,
                                rank        = "",
                                variant     = nil,
                                variantRank = 0,
                                texture     = icon,
                                isPassive   = false,
                                isRacial    = false,
                                tabIndex    = ti,
                                isUnlearned = true,
                                isTalent    = true,
                                talentTab   = t,
                                talentIndex = i,
                                pointsInTree = (tier - 1) * 5,
                                levelReq    = 10 + (tier - 1) * 5,
                            })
                        end
                    end
                end
            end
        end
    end

    -- 4. 每 tab 未学列表按可学等级升序
    for _, list in pairs(result.byTab) do
        table.sort(list, function(a, b) return (a.levelReq or 0) < (b.levelReq or 0) end)
    end

    return result
end

-- 供 spellbook.lua 调用：返回 { byTab = {[tabIndex]={伪记录...}}, nextRank = {[name]=lvl}, captured }
function DFUI:GetSpellbookUnlearned()
    if not unlearnedCache then unlearnedCache = ComputeUnlearned() end
    return unlearnedCache
end

-- 供 spellbook.lua 在 OnShow 调用：强制下次 Get 重算，杜绝用到早先空缓存
function DFUI:InvalidateUnlearnedCache()
    InvalidateCache()
end

-- =================== 诊断：/dftrainer ==========================
-- 在战士训练师窗口打开时运行，原样 dump 原始 service 列表 + 表头/有效判定，
-- 再 dump 已采集 trainerDB + 计算出的未学 byTab，定位某技能卡在哪一层。
local function Msg(s) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(s) end end
_G.SLASH_DFTRAINER1 = "/dftrainer"
_G.SlashCmdList["DFTRAINER"] = function(cmdArg)
    local raw = cmdArg and Trim(cmdArg) or ""
    if string.lower(raw) == "rescan" or string.lower(raw) == "scan" then
        local ok, count = pcall(CaptureTrainerData, true)
        if ok and count then
            Msg("|cff00ff00[DFTRAINER]|r 已合并 " .. count .. " 条记录，保留其他训练师数据")
        else
            Msg("|cffffcc00[DFTRAINER]|r 未取得完整数据，保留原记录。请打开职业训练师窗口后重试。")
        end
        return
    end
    local filter = raw ~= "" and string.lower(raw) or nil
    local function hit(name) return (not filter) or (name and string.find(string.lower(name), filter, 1, true)) end

    -- 1) 原始训练师列表（仅在训练师窗口开着时有数据）
    local num = GetNumTrainerServices and GetNumTrainerServices() or 0
    Msg("|cFF00FF00[DFTRAINER]|r 原始 service 数=" .. num)
    if num > 0 then
        -- 重建 classCats（与采集同口径）以标注每行判定
        local classCats = {}
        if GetNumTalentTabs then
            for t = 1, GetNumTalentTabs() do local n = GetTalentTabInfo(t); if n then classCats[Trim(n)] = true end end
        end
        for i = 1, (GetNumSpellTabs() or 0) do local n = GetSpellTabInfo(i); if n then classCats[Trim(n)] = true end end
        classCats[GENERAL or "General"] = true
        local filters = SaveTrainerFilters()
        pcall(OpenTrainerFilters)
        num = GetNumTrainerServices()
        local curValid = true
        local kept, skipped = 0, 0
        for i = 1, num do
            local ok, nm, rk = pcall(GetTrainerServiceInfo, i)
            local name = ok and nm and Trim(nm) or nil
            local rank = ok and rk and Trim(rk) or ""
            local icon = ""
            if GetTrainerServiceIcon then local iok, ic = pcall(GetTrainerServiceIcon, i); if iok then icon = ic or "" end end
            local isHeader = (not icon) or icon == "" or icon == 0
            local lv = 0
            if GetTrainerServiceLevelReq then local lok, l = pcall(GetTrainerServiceLevelReq, i); if lok then lv = l or 0 end end
            if isHeader then
                curValid = classCats[name] and true or false
                Msg("  #" .. i .. " |cffffd100[表头]|r '" .. (name or "?") .. "' valid=" .. tostring(curValid))
            else
                if curValid then kept = kept + 1 else skipped = skipped + 1 end
                -- 默认只打被跳过的(丢失项)；带 filter 时打命中项
                if (filter and hit(name)) or (not filter and not curValid) then
                    Msg("  #" .. i .. " '" .. (name or "?") .. "' rank='" .. rank .. "' lv=" .. lv
                        .. " icon=" .. (icon == "" and "|cffff0000空|r" or "有")
                        .. " 采集=" .. (curValid and "|cff00ff00是|r" or "|cffff0000否|r"))
                end
            end
        end
        Msg("  小计：采集=" .. kept .. " 跳过=" .. skipped)
        -- 诊断同样会打开全部过滤器，输出完按玩家原来的勾选还原
        pcall(RestoreTrainerFilters, filters)
    else
        Msg("  (不在训练师窗口，跳过原始列表)")
    end

    -- 2) 已采集 trainerDB
    if not trainerDB then Msg("|cFFff0000trainerDB=nil（未进世界?）|r"); return end
    local cnt = 0
    for k, e in pairs(trainerDB) do if type(e) == "table" and e.name then cnt = cnt + 1 end end
    Msg("|cFF00FF00[trainerDB]|r 条数=" .. cnt .. " captured=" .. tostring(trainerDB._captured))
    for k, e in pairs(trainerDB) do
        if type(e) == "table" and e.name and hit(e.name) then
            Msg("  '" .. (e.name or "?") .. "' rank='" .. (e.rank or "") .. "' lv=" .. (e.levelReq or 0) .. " cat='" .. (e.category or "") .. "'")
        end
    end

    -- 3) 计算出的未学 byTab
    InvalidateCache()
    local r = ComputeUnlearned()
    Msg("|cFF00FF00[ComputeUnlearned]|r:")
    for ti = 1, (GetNumSpellTabs() or 0) do
        local list = r.byTab[ti]
        local tn = GetSpellTabInfo(ti)
        local n = list and table.getn(list) or 0
        Msg("  tab" .. ti .. " '" .. (tn or "?") .. "' 未学=" .. n)
        if list then for _, u in ipairs(list) do Msg("     - '" .. u.name .. "' lv=" .. (u.levelReq or 0) .. " rank='" .. (u.rank or "") .. "'") end end
    end
end

-- =================== 事件 / 延迟 ==============================
-- 自建一次性延迟（1.12 无 C_Timer）：TRAINER_SHOW 瞬间 service 列表可能未就绪，延迟读
local delayer = CreateFrame("Frame")
delayer:Hide()
local delayElapsed = 0
delayer:SetScript("OnUpdate", function()
    delayElapsed = delayElapsed + arg1
    if delayElapsed >= 0.3 then
        delayer:Hide()
        CaptureTrainerData()
    end
end)

local ev = CreateFrame("Frame")
function DFUI:WatchTrainer()
    if ev.started then return end
    ev.started=true
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("TRAINER_SHOW")
    pcall(ev.RegisterEvent,ev,"TRAINER_CLOSED")
    ev:RegisterEvent("PLAYER_LEAVING_WORLD")
    ev:RegisterEvent("SPELLS_CHANGED")
end
ev:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" then
        -- 必须经 _G 写真实全局：本文件 setfenv 到 DFUI.env，其 metatable 只有 __index 无 __newindex，
        -- 裸写 DFUI_TrainerSpells=... 会落到 env 表而非 _G，导致 SavedVariables 永不落盘（reload 后丢失）
        if type(_G.DFUI_TrainerSpells)~="table" then _G.DFUI_TrainerSpells={} end
        local _, class = UnitClass("player")
        class = class or "UNKNOWN"
        if type(_G.DFUI_TrainerSpells[class])~="table" then _G.DFUI_TrainerSpells[class]={} end
        trainerDB = _G.DFUI_TrainerSpells[class]
        InvalidateCache()
    elseif event == "TRAINER_SHOW" then
        delayElapsed = 0
        delayer:Show()
    elseif event == "TRAINER_CLOSED" or event == "PLAYER_LEAVING_WORLD" then
        delayer:Hide()
        delayElapsed = 0
    elseif event == "SPELLS_CHANGED" then
        InvalidateCache()
    end
end)
