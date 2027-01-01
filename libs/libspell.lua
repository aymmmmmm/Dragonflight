-- ═══════════════════════════════════════════════════════════════
-- libspell - 法术信息查询库 (DFUI 移植版)
-- 来源: Dragonflight3 / credit to shagu v1.0
-- 提供 GetSpellMaxRank / GetSpellIndex / GetSpellInfo
-- ═══════════════════════════════════════════════════════════════

local scanner = DFUI_Libs.libtipscan:GetScanner('libspell')
local libspell = {}
-- The first lookup after a book change indexes all ranks. Never publish a
-- partially populated book during login or zoning: the next query must retry.
local spells
local spellinfo = {}

local function indexBook(visit)
    local tabs = GetNumSpellTabs()
    if not tabs or tabs < 1 then return end
    local names, previous, ranks = {}, {}, {}
    local complete = true
    for i = 1, tabs do
        local _, _, offset, count = GetSpellTabInfo(i)
        -- Overlapping ranges can appear while the client repopulates tabs.
        -- Never link the same slot twice or retain an incomplete snapshot.
        if type(offset) ~= "number" or type(count) ~= "number" or count < 0 or offset < 0 then
            complete = false
        else
            for id = offset + 1, offset + count do
                local label, rank = GetSpellName(id, BOOKTYPE_SPELL)
                if visit and label and label ~= "" then visit(id, label, i, tabs) end
                if not label or label == "" or ranks[id] ~= nil then
                    complete = false
                else
                    local key = string.lower(label)
                    if names[key] then previous[id] = names[key] end
                    names[key] = id
                    ranks[id] = rank or false
                end
            end
        end
    end
    local book = {names=names, previous=previous, ranks=ranks}
    if complete and next(names) then spells = book end
    return book
end

local resetcache = CreateFrame('Frame')
local function watchBook()
    if resetcache.started then return end
    resetcache.started=true
    resetcache:RegisterEvent('PLAYER_ENTERING_WORLD')
    resetcache:RegisterEvent('LEARNED_SPELL_IN_TAB')
    resetcache:RegisterEvent('SPELLS_CHANGED')
end

local function lookup(name, book)
    watchBook()
    if not name then return end
    book = book or spells or indexBook()
    if not book then return end
    local key = string.lower(name)
    local id = book.names[key]
    if not id or type(id) == "table" then return id end

    -- Parse only requested spells. The chain runs backwards, so equal ranks
    -- resolve to the first slot in book order, including unranked abilities.
    local entry = {id, nil, 0}
    while id do
        local rank = book.ranks[id] or nil
        local number = 0
        if type(rank) == "string" then
            entry[rank] = id
            local _, _, digits = string.find(rank, ' (%d+)$')
            number = tonumber(digits) or 0
        end
        if number >= entry[3] then
            entry[1], entry[2], entry[3] = id, rank, number
        end
        id = book.previous[id]
    end
    book.names[key] = entry
    return entry
end

-- Resolve every active name against the same scan, even when login has
-- left holes in the book. Only indexBook can publish a complete index.
function libspell:ActiveSpells()
    watchBook()
    local list, seen = {}, {}
    local book = indexBook(function(id, name, tab, tabs)
        if seen[name] then return end
        local passive = IsSpellPassive and IsSpellPassive(id, BOOKTYPE_SPELL)
        if passive and passive ~= 0 then return end
        seen[name] = true
        table.insert(list, {name=name, slot=id, general=tab==1 and tabs>1})
    end)
    for _, spell in ipairs(list) do
        local best = lookup(spell.name, book)
        if best then spell.slot = best[1] end
    end
    return list
end

function libspell:GetSpellMaxRank(name)
    local entry = lookup(name)
    if entry then return entry[2], entry[3] end
    return nil, 0
end

function libspell:GetSpellIndex(name, rank)
    local entry = lookup(name)
    if not entry then return nil end
    if rank and type(rank) ~= "string" then return nil end
    local id = entry[rank or 1]
    if id then return id, BOOKTYPE_SPELL end
    return nil
end

function libspell:GetSpellInfo(index, bookType)
    watchBook()
    -- 玩家和宠物法术书的格子号会重复, 按法术书类型分开缓存
    local book = bookType or BOOKTYPE_SPELL
    local cache = spellinfo[book] and spellinfo[book][index]
    if cache then return cache[1], cache[2], cache[3], cache[4], cache[5], cache[6], cache[7], cache[8] end

    local name, rank, id
    local icon = ''
    local castingTime = 0
    local minRange = 0
    local maxRange = 0

    if type(index) == 'string' then
        local _, _, sname, srank = string.find(index, '(.+)%((.+)%)')
        name = sname or index
        rank = srank or self:GetSpellMaxRank(name)
        id, bookType = self:GetSpellIndex(name, rank)
        if id and bookType then
            name = GetSpellName(id, bookType)
        end
    else
        name, rank = GetSpellName(index, bookType)
        id, bookType = self:GetSpellIndex(name, rank)
    end

    if name and id then
        icon = GetSpellTexture(id, bookType)
    end

    if id then
        scanner:SetSpell(id, bookType)
        local _, castTime = scanner:FindText('(%d+%.%d+) sec cast')
        local _, castTimeMin = scanner:FindText('(%d+%.%d+) min cast')
        local _, range = scanner:FindText('(%d+) yd range')

        castingTime = (tonumber(castTime) or tonumber(castTimeMin) or 0) * 1000
        if range then
            local _, _, min, max = string.find(range, '(%d+)%-(%d+)')
            if min and max then
                minRange = tonumber(min)
                maxRange = tonumber(max)
            else
                minRange = 0
                maxRange = tonumber(range)
            end
        end
    end

    if spells and id then
        spellinfo[book] = spellinfo[book] or {}
        spellinfo[book][index] = {name, rank, icon, castingTime, minRange, maxRange, id, bookType}
    end
    return name, rank, icon, castingTime, minRange, maxRange, id, bookType
end

resetcache:SetScript('OnEvent', function()
    spells, spellinfo = nil, {}
end)

DFUI_Libs = DFUI_Libs or {}
DFUI_Libs.libspell = libspell
