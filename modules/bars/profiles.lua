-- ActionBarProfiles.lua (WoW 1.12)
-- 经过Sunelgy优化的轻量版本：按需扫描 / 降低Tooltip与拾取操作 / 避免不必要表分配
-- 作者：Sunelgy在原作者基础上优化，武藤纯子酱修复宏逻辑

local A = {}
DFUI.ActionProfiles = A
-- Six action pages and four stance pages. Beyond 120 HasAction can
-- report phantom entries with no texture or tooltip on this client.
local MAX_ACTIONS = 120
local scan = DFUI_Libs.libtipscan:GetScanner("ActionProfiles")

-- Keep the original character + realm key. Never use the shared UI profile
-- name to select a character's actions.
function A.Profiles()
    local player, realm = UnitName("player"), GetCVar("realmName")
    if not player or not realm or realm == "" then return end
    local key = player.." of "..realm
    if type(DFUI_ActionLayouts)~="table" then DFUI_ActionLayouts={} end
    if type(DFUI_ActionLayouts[key])~="table" then DFUI_ActionLayouts[key]={} end
    return DFUI_ActionLayouts[key]
end

function A.DB()
    if type(DFUI_TalentBars)~="table" then DFUI_TalentBars={} end
    local db = DFUI_TalentBars
    if type(db.links)~="table" then db.links={} db.enabled=false end
    if type(db.points)~="table" then db.points={} end
    if db.enabled~=true then db.enabled=false end
    return db
end

function A.Message(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffcf57[动作条]|r "..msg) end
end

local function spellKey(name, rankText)
    if not name or name == "" then return nil end
    if rankText and rankText ~= "" then
        return name .. " " .. rankText
    end
    return name
end

function A.Blocked()
    return UnitAffectingCombat("player") or SpellIsTargeting() or
        CursorHasItem() or CursorHasSpell() or CursorHasMoney() or
        (CursorHasMacro and CursorHasMacro()) or (GetCursorInfo and GetCursorInfo())
end

local function bookMap()
    local map, unique = {}, {}
    for tab = 1, GetNumSpellTabs() or 0 do
        local name, _, offset, count = GetSpellTabInfo(tab)
        if not name or not offset or not count then return end
        for s = offset+1, offset+count do
            local spell, rank = GetSpellName(s, BOOKTYPE_SPELL)
            if not spell then return end
            local key = spellKey(spell, rank)
            map[key] = s
            if unique[spell] == nil then unique[spell] = {key=key,rank=rank,id=s}
            else unique[spell] = false end
        end
    end
    if next(map) then map.unique = unique return map end
end

-- The 1.18 client can retire an old rank completely. Never upgrade an
-- available lower rank or guess between multiple candidates.
local function replacement(book, name, rank)
    local only = book.unique[name]
    if not only then return end
    local _,_,prefix,old = string.find(rank or "", "^(.-)(%d+)$")
    local _,_,other,new = string.find(only.rank or "", "^(.-)(%d+)$")
    if old and new and prefix == other and tonumber(new)>tonumber(old) then return only end
end

local function readSlot(i, book)
    if not HasAction(i) then return "empty" end
    local macro = GetActionText(i)
    if macro and macro ~= "" then return "macros", macro end
    scan:SetAction(i)
    local name, rank = scan:GetLine(1)
    if not name or name == "" then return end
    local key = spellKey(name, rank)
    if book[key] then return "spells", key, {name=name, rank=rank} end
    local only = replacement(book,name,rank)
    if only and GetActionTexture(i)==GetSpellTexture(only.id,BOOKTYPE_SPELL) then
        return "spells", only.key, {name=name,rank=only.rank}
    end
    return "items", name
end

function A.Capture()
    local book = bookMap()
    if not book then return nil, "技能书未就绪" end
    local layout = {spells={}, macros={}, items={}}
    for i = 1, MAX_ACTIONS do
        local kind, key, spell = readSlot(i, book)
        if not kind then return nil, "无法读取动作槽 "..i end
        if kind ~= "empty" then layout[kind][i] = spell or key end
    end
    return layout, nil, book
end

function A.Save(profileName)
    local list = A.Profiles()
    if not list or not profileName or profileName == "" then return end
    if A.Blocked() then A.Message("战斗中或鼠标正忙，无法保存。") return end
    local layout, err = A.Capture()
    if not layout then A.Message(err) return end
    list[profileName] = layout
    if A.Refresh then A.Refresh() end
    A.Message("已保存动作条「"..profileName.."」。")
    return true
end

local function findEquipped(neededItems)
    local equipMap = {}
    if not neededItems or not next(neededItems) then return equipMap end

    local remaining = {}
    local leftCount = 0
    for name in pairs(neededItems) do remaining[name] = true; leftCount = leftCount + 1 end

    for slot = 1, 19 do
        local hasItem = scan:SetInventoryItem("player", slot)
        if hasItem then
            local itemName = scan:GetLine(1)
            if itemName and remaining[itemName] then
                equipMap[itemName] = slot
                remaining[itemName] = nil
                leftCount = leftCount - 1
                if leftCount == 0 then
                    break
                end
            end
        end
    end
    return equipMap
end

local function findBagItems(neededItems)
    local bagMap = {}
    if not neededItems or not next(neededItems) then return bagMap end

    local remaining = {}
    local leftCount = 0
    for name in pairs(neededItems) do remaining[name] = true; leftCount = leftCount + 1 end

    for bag = 0, NUM_BAG_SLOTS do
        local slots = GetContainerNumSlots(bag)
        if slots and slots > 0 then
            for slot = 1, slots do
                local texture = GetContainerItemInfo(bag, slot)
                if texture then
                    scan:SetBagItem(bag, slot)
                    local itemName = scan:GetLine(1)
                    if itemName and remaining[itemName] then
                        bagMap[itemName] = { bag = bag, slot = slot }
                        remaining[itemName] = nil
                        leftCount = leftCount - 1
                        if leftCount == 0 then
                            return bagMap
                        end
                    end
                end
            end
        end
    end
    return bagMap
end

local function target(layout, i)
    local s = layout.spells and layout.spells[i]
    local m = layout.macros and layout.macros[i]
    local item = layout.items and layout.items[i]
    if s then return "spells", spellKey(s.name, s.rank) end
    if m then return "macros", m end
    if item then return "items", item end
    return "empty"
end

-- Resolve everything before writing. Unavailable consumables must not
-- prevent an otherwise valid talent change, or substitute a different item.
local function prepare(layout, before, book)
    local items, changes, upgrades = {}, {}, {}
    for i = 1, MAX_ACTIONS do
        local kind, key = target(layout, i)
        local old, value = target(before, i)
        if kind == "spells" and not book[key] then
            local s=layout.spells[i]
            local alt=replacement(book,s.name,s.rank)
            if not alt then return nil, "技能未就绪："..tostring(key) end
            key=alt.key
            table.insert(upgrades,key)
        end
        if kind ~= old or key ~= value then
            local op = {slot=i, kind=kind, key=key}
            if kind == "spells" then
                op.spell = book[key]
            elseif kind == "macros" then
                if GetSuperMacroInfo and GetSuperMacroInfo(key, "texture") then
                    op.super = true
                else
                    op.macro = GetMacroIndexByName(key)
                    if not op.macro or op.macro <= 0 then return nil, "找不到宏："..key end
                end
            elseif kind == "items" then
                items[key] = true
            end
            table.insert(changes, op)
        end
    end
    local equip = findEquipped(items)
    for key in pairs(equip) do items[key] = nil end
    local bags = findBagItems(items)
    for _, op in ipairs(changes) do
        if op.kind == "items" then
            op.equip, op.bag = equip[op.key], bags[op.key]
        end
    end
    return changes, nil, table.concat(upgrades,"、")
end

function A.Ready(layout)
    local book = bookMap()
    if not book then return nil, "技能书未就绪" end
    if type(layout)~="table" or type(layout.spells or {})~="table" then return nil, "方案格式错误" end
    for _, s in pairs(layout.spells or {}) do
        if type(s)~="table" or type(s.name)~="string" or (s.rank and type(s.rank)~="string") then
            return nil, "技能格式错误"
        end
        if not book[spellKey(s.name,s.rank)] and not replacement(book,s.name,s.rank) then
            return nil, "技能未就绪："..tostring(s.name)
        end
    end
    return true
end

local function apply(changes, book)
    local missing = {}
    for _, op in ipairs(changes) do
        if A.Blocked() then return nil, "战斗中或鼠标正忙" end
        local i = op.slot
        if op.kind == "items" and not op.equip and not op.bag then
            table.insert(missing, i.." "..op.key)
        else
            if op.kind == "empty" then
                PickupAction(i)
            else
                if op.spell then PickupSpell(op.spell, BOOKTYPE_SPELL)
                elseif op.super then PickupMacro(0, op.key)
                elseif op.macro then PickupMacro(op.macro)
                elseif op.equip then PickupInventoryItem(op.equip)
                else PickupContainerItem(op.bag.bag, op.bag.slot) end
                if (op.spell and not CursorHasSpell()) or
                   (op.kind == "items" and not CursorHasItem()) then
                    ClearCursor()
                    return nil, "无法拾取动作槽 "..i.." 的内容"
                end
                PlaceAction(i)
            end
            ClearCursor()
            local kind, key = readSlot(i, book)
            if kind ~= op.kind or key ~= op.key then return nil, "动作槽 "..i.." 校验失败" end
        end
    end
    return true, table.concat(missing, "、")
end

function A.Restore(layout, name, backup)
    if A.Blocked() then return nil, "战斗中或鼠标正忙" end
    if type(layout) ~= "table" or not (layout.spells or layout.items or layout.macros) then
        return nil, "方案不存在或格式错误"
    end
    local populated = {}
    for _, group in ipairs({"spells","items","macros"}) do
        local data = layout[group] or {}
        if type(data) ~= "table" then return nil, "方案格式错误" end
        for slot, value in pairs(data) do
            if type(slot) ~= "number" or slot < 1 or slot > MAX_ACTIONS or
                math.floor(slot) ~= slot or populated[slot] then return nil, "方案槽位无效" end
            populated[slot] = true
            if group == "spells" then
                if type(value) ~= "table" or (value.rank and type(value.rank) ~= "string") then
                    return nil, "技能格式错误"
                end
                value = value.name
            end
            if type(value) ~= "string" or value == "" then return nil, "动作名称无效" end
        end
    end
    if backup and not next(populated) then return nil, "不自动加载空方案" end
    local before, err, book = A.Capture()
    if not before then return nil, err end
    local changes, reason, upgrades = prepare(layout, before, book)
    if not changes then return nil, reason end
    if A.Blocked() then return nil, "战斗中或鼠标正忙" end
    local db = A.DB()
    local previous = db.backup
    if next(changes) then db.backup = backup or before end
    local ok, done, warning = pcall(apply, changes, book)
    if not ok or not done then
        if not ok then ClearCursor() end
        local now = A.Capture()
        local undo = now and prepare(before, now, book)
        local rolled, restored, skipped
        if undo and not A.Blocked() then rolled, restored, skipped = pcall(apply, undo, book) end
        if rolled == false then ClearCursor() end
        if previous == layout then db.backup = previous end
        local status = rolled and restored and skipped == "" and "，已回滚" or "，请检查动作条，/abp 恢复备份"
        return nil, tostring(ok and warning or done)..status
    end
    A.Message("已加载动作条「"..name.."」。")
    if upgrades ~= "" then A.Message("旧等级已不可用，改用技能书中的唯一等级："..upgrades) end
    if warning ~= "" then A.Message("缺少物品，以下槽位保持原样："..warning) end
    return true
end

function A.Load(profileName, backup)
    local list = A.Profiles()
    local ok, err = A.Restore(list and list[profileName], profileName, backup)
    if not ok then A.Message("未完成加载："..err) return end
    -- The talent panel can be created after the switch, or after /reload.
    A.DB().lastLoaded = profileName
    if A.OnProfileLoaded then A.OnProfileLoaded(profileName) end
    return true
end

function A.Remove(name)
    local list = A.Profiles()
    if not list or not list[name] then A.Message("未找到动作条方案。") return end
    list[name] = nil
    if A.DB().lastLoaded == name then A.DB().lastLoaded = nil end
    A.Unbind(name)
    A.Message("已删除动作条「"..name.."」。")
end

function A.Command(msg)
    msg = string.gsub(msg or "", "^%s*(.-)%s*$", "%1")
    local _, _, cmd, name = string.find(msg, "^(%S+)%s+(.+)$")
    if msg == "恢复备份" then
        local ok, err = A.Restore(A.DB().backup, "上次备份")
        if not ok then A.Message(err) end
    elseif msg == "列表" then
        local list = A.Profiles()
        if not list or not next(list) then A.Message("暂无动作条方案。") return end
        for n in pairs(list) do A.Message(n) end
    elseif cmd == "保存" then A.Save(name)
    elseif cmd == "加载" then A.Load(name)
    elseif cmd == "删除" then A.Remove(name)
    else A.Message("/abp 保存、加载、删除 + 方案名，或 /abp 列表、/abp 恢复备份") end
end

DFUI.Tweaks:Login(function()
    DFUI.Tweaks:RegisterCommand("/abp","DFUIACTIONPROFILES",A.Command,true)
end)
