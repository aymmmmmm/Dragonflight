----------------------------------------------------------------------
-- DFUI.Assist  --  安全模块（呼吸 / 血量 / 精英目标 / 区域危险）
-- 逻辑参考 Hardcore.lua，但去掉 isHardcore 门控：改为每功能
-- 独立开关，任何角色都能用作安全提醒。UI 精简：共用 Core 红屏脉冲，
-- 呼吸沿用游戏原生 MirrorTimer 条，只追加阈值警报。
----------------------------------------------------------------------

local L, T = DFUI.Assist.L, DFUI.Typography

----------------------------------------------------------------------
-- 区域推荐等级表（英文区域名，源自 Hardcore.lua HC_ZONE_LEVELS）
----------------------------------------------------------------------
-- 地图和警报共用等级。地图别名、外部扩展和估算区域不能触发警报。
local ZONE = {}
DFUI.ZoneLevels=ZONE
do
    -- 5–10: localized map names. 11+: OCTO AreaTable variants (map only).
    local column=({zhTW=5,deDE=6,frFR=7,esES=8,ruRU=9,koKR=10})[GetLocale()]
    local list = {
        { "Dun Morogh", "丹莫罗", 1, 12, "丹莫洛", "Dun Morogh", "Dun Morogh", "Dun Morogh", "Дун Морог", "던 모로" },
        { "Elwynn Forest", "艾尔文森林", 1, 12, "艾爾文森林", "Wald von Elwynn", "Forêt d'Elwynn", "Bosque de Elwynn", "Элвиннский лес", "엘윈 숲",
            "Forêt d’Elwynn", "Элвиннский Лес" },
        { "Tirisfal Glades", "提瑞斯法林地", 1, 12, "提瑞斯法林地", "Tirisfal", "Clairières de Tirisfal", "Claros de Tirisfal", "Тирисфальские леса", "티리스팔 숲",
            "Тирисфальские Леса" },
        { "Westfall", "西部荒野", 10, 20, "西部荒野", "Westfall", "Marche de l'Ouest", "Páramos de Poniente", "Западный Край", "서부 몰락지대",
            "Marche de l'Ouest (Westfall)", "Páramos del Poniente" },
        { "Loch Modan", "洛克莫丹", 10, 20, "洛克莫丹", "Loch Modan", "Loch Modan", "Loch Modan", "Лок Модан", "모단 호수" },
        { "Silverpine Forest", "银松森林", 10, 20, "銀松森林", "Silberwald", "Forêt des Pins-Argentés", "Bosque de Argénteos", "Серебряный бор", "은빛소나무 숲",
            "Forêt des Pins argentés (Silverpine Forest)", "Серебряный Бор" },
        { "Darkshore", "黑海岸", 10, 20, "黑海岸", "Dunkelküste", "Sombrivage", "Costa Oscura", "Темные берега", "어둠해안",
            "Sombrivage (Darkshore)", "Темные Берега", "어둠의 해안" },
        { "Redridge Mountains", "赤脊山", 15, 25, "赤脊山", "Rotkammgebirge", "Les Carmines", "Montañas Crestagrana", "Красногорье", "붉은마루 산맥",
            "Les Carmines (Redridge Mts)" },
        { "Duskwood", "暮色森林", 18, 30, "暮色森林", "Dämmerwald", "Bois de la Pénombre", "Bosque del Ocaso", "Сумеречный лес", "그늘숲",
            "Bois de la Pénombre (Duskwood)", "Сумеречный Лес" },
        { "Hillsbrad Foothills", "希尔斯布莱德丘陵", 20, 30, "希爾斯布萊德丘陵", "Vorgebirge des Hügellands", "Contreforts de Hautebrande", "Laderas de Trabalomas", "Предгорья Хилсбрада", "힐스브래드 구릉지",
            "Contreforts d'Hillsbrad", "Vorgebirge von Hillsbrad" },
        { "Wetlands", "湿地", 20, 30, "濕地", "Sumpfland", "Les Paluns", "Los Humedales", "Болотина", "저습지",
            "Les Paluns (Wetlands)" },
        { "Ashenvale", "灰谷", 18, 30, "梣谷", "Eschental", "Orneval", "Vallefresno", "Ясеневый лес", "잿빛 골짜기",
            "Ясеневый Лес" },
        { "Stonetalon Mountains", "石爪山脉", 15, 27, "石爪山脈", "Steinkrallengebirge", "Les Serres-Rocheuses", "Sierra Espolón", "Когтистые горы", "돌발톱 산맥",
            "Les Serres-Rocheuses (Stonetalon Mts)", "Когтистые Горы", "Montañas de Colina Roca" },
        { "Thousand Needles", "千针石林", 25, 35, "千針石林", "Tausend Nadeln", "Mille pointes", "Las Mil Agujas", "Тысяча Игл", "버섯구름 봉우리",
            "Mille pointes (Thousand Needles)" },
        { "Alterac Mountains", "奥特兰克山脉", 30, 40, "奧特蘭克山脈", "Alteracgebirge", "Montagnes d'Alterac", "Montañas de Alterac", "Альтеракские горы", "알터랙 산맥",
            "Альтеракские Горы" },
        { "Arathi Highlands", "阿拉希高地", 30, 40, "阿拉希高地", "Arathihochland", "Hautes-terres Arathies", "Tierras Altas de Arathi", "Нагорье Арати", "아라시 고원",
            "Hautes-terres d'Arathi" },
        { "Desolace", "凄凉之地", 30, 40, "淒涼之地", "Desolace", "Désolace", "Desolace", "Пустоши", "잊혀진 땅" },
        { "Stranglethorn Vale", "荆棘谷", 30, 45, "荊棘谷", "Schlingendorntal", "Vallée de Strangleronce", "Vega de Tuercespina", "Тернистая долина", "가시덤불 골짜기",
            "Vallée de Strangleronce (Stranglethorn Vale)", "Тернистая Долина" },
        { "Badlands", "荒芜之地", 35, 45, "荒蕪之地", "Ödland", "Terres ingrates", "Tierras Inhóspitas", "Бесплодные земли", "황야의 땅",
            "Terres ingrates (Badlands)", "Бесплодные Земли" },
        { "Swamp of Sorrows", "悲伤沼泽", 35, 45, "悲傷沼澤", "Sümpfe des Elends", "Marais des Chagrins", "Pantano de las Penas", "Болото Печали", "슬픔의 늪",
            "Marais des Chagrins (Swamp of Sorrows)" },
        { "Dustwallow Marsh", "尘泥沼泽", 35, 45, "塵泥沼澤", "Düstermarschen", "Marécage d'Âprefange", "Marjal Revolcafango", "Пылевые топи", "먼지진흙 습지대",
            "Marécage d'Âprefange (Dustwallow Marsh)", "Пылевые Топи", "Marschen von Dustwallow" },
        { "The Hinterlands", "辛特兰", 40, 50, "辛特蘭", "Hinterland", "Les Hinterlands", "Tierras del Interior", "Внутренние земли", "동부 내륙지",
            "Внутренние Земли" },
        { "Feralas", "菲拉斯", 40, 50, "菲拉斯", "Feralas", "Féralas", "Feralas", "Фералас", "페랄라스" },
        { "Tanaris", "塔纳利斯", 40, 50, "塔納利斯", "Tanaris", "Tanaris", "Tanaris", "Танарис", "타나리스" },
        { "Searing Gorge", "灼热峡谷", 43, 50, "灼熱峽谷", "Sengende Schlucht", "Gorge des Vents brûlants", "La Garganta de Fuego", "Тлеющее ущелье", "이글거리는 협곡",
            "Gorge des Vents brûlants (Searing Gorge)", "Тлеющее Ущелье" },
        { "Azshara", "艾萨拉", 45, 55, "艾薩拉", "Azshara", "Azshara", "Azshara", "Азшара", "아즈샤라" },
        { "Blasted Lands", "诅咒之地", 45, 55, "詛咒之地", "Verwüstete Lande", "Terres foudroyées", "Las Tierras Devastadas", "Выжженные земли", "저주받은 땅",
            "Terres foudroyées (Blasted Lands)", "Выжженные Земли", "Tierras Devastadas" },
        { "Un'Goro Crater", "安戈洛环形山", 48, 55, "安戈洛環形山", "Krater von Un'Goro", "Cratère d'Un'Goro", "Cráter de Un'Goro", "Кратер Ун'Горо", "운고로 분화구",
            "Crater Un'Goro", "Un'Goro-Krater" },
        { "Felwood", "费伍德森林", 48, 55, "費伍德森林", "Teufelswald", "Gangrebois", "Frondavil", "Оскверненный лес", "악령의 숲",
            "Gangrebois (Felwood)", "Оскверненный Лес" },
        { "Burning Steppes", "燃烧平原", 50, 58, "燃燒平原", "Brennende Steppe", "Steppes ardentes", "Las Estepas Ardientes", "Пылающие степи", "불타는 평원",
            "Пылающие Степи" },
        { "Western Plaguelands", "西部瘟疫之地", 51, 58, "西瘟疫之地", "Westliche Pestländer", "Maleterres de l'ouest", "Tierras de la Peste del Oeste", "Западные Чумные земли", "서부 역병지대",
            "Maleterres de l'ouest (Western Plaguelands)", "Западные Чумные Земли", "西瘟疫之地" },
        { "Eastern Plaguelands", "东部瘟疫之地", 53, 60, "東瘟疫之地", "Östliche Pestländer", "Maleterres de l'est", "Tierras de la Peste del Este", "Восточные Чумные земли", "동부 역병지대",
            "Maleterres de l'est (Eastern Plaguelands)", "Восточные Чумные Земли", "东瘟疫之地" },
        { "Winterspring", "冬泉谷", 53, 60, "冬泉谷", "Winterquell", "Berceau-de-l'Hiver", "Cuna del Invierno", "Зимние Ключи", "여명의 설원",
            "Berceau-de-l'Hiver (Winterspring)" },
        { "Deadwind Pass", "逆风小径", 55, 60, "逆風小徑", "Gebirgspass der Totenwinde", "Défilé de Deuillevent", "Paso de la Muerte", "Перевал Мертвого Ветра", "죽음의 고개",
            "Défilé de Deuillevent (Deadwind Pass)" },
        { "Silithus", "希利苏斯", 55, 60, "希利蘇斯", "Silithus", "Silithus", "Silithus", "Силитус", "실리더스" },
        -- Kalimdor
        { "Durotar", "杜隆塔尔", 1, 12, "杜洛塔", "Durotar", "Durotar", "Durotar", "Дуротар", "듀로타" },
        { "Mulgore", "莫高雷", 1, 12, "莫高雷", "Mulgore", "Mulgore", "Mulgore", "Мулгор", "멀고어" },
        { "Teldrassil", "泰达希尔", 1, 12, "泰達希爾", "Teldrassil", "Teldrassil", "Teldrassil", "Тельдрассил", "텔드랏실" },
        { "The Barrens", "贫瘠之地", 10, 25, "貧瘠之地", "Brachland", "Les Tarides", "Los Baldíos", "Степи", "불모의 땅",
            "Les Tarides (the Barrens)" },
    }
    for i = 1, table.getn(list) do
        local z = list[i]
        local info = { min=z[3], max=z[4], en=z[1], zh=z[2], localized=column and z[column] }
        ZONE[info.en],ZONE[info.zh]=info,info
        if info.localized then ZONE[info.localized]=info end
        for j=11,table.getn(z) do ZONE[z[j]]=info end
    end
end

----------------------------------------------------------------------
-- 血量报警：自身 40% 警告 / 25% 危急(持续红屏)
----------------------------------------------------------------------
local hp = { crit = false, last40 = 0 }
local U=DFUI_Libs.libunitscan
local function stopHealth()
    hp.crit = false
    hp.away = nil
    DFUI.Assist.SetDangerFlash("health", false)
end

local function checkHealth()
    if hp.away then return end
    U.PlayerLife(hp,event)
    if U.PendingDeath(hp,"player") or UnitIsDeadOrGhost("player") then stopHealth() return end
    local cur, max = UnitHealth("player"), UnitHealthMax("player")
    if not cur or not max or max <= 0 then stopHealth() return end
    local pct = cur / max
    if pct <= 0.25 then
        if not hp.crit then
            hp.crit = true
            DFUI.Assist.SetDangerFlash("health", true)
            DFUI.Assist.Alert(L["aHP25"], T.red[1], T.red[2], T.red[3], "critical")
        end
        return
    end
    if hp.crit then stopHealth() end
    if pct <= 0.40 then
        local now = GetTime()
        if now - hp.last40 > 5 then
            hp.last40 = now
            DFUI.Assist.Alert(L["aHP40"], T.orange[1], T.orange[2], T.orange[3], "warning")
        end
    end
end

local function healthEvent()
    if arg1=="player" or (arg1 and UnitIsUnit(arg1,"player")) then checkHealth() end
end

DFUI.Assist:register({
    key = "safeHealth",
    cancel = function() hp.deathHP=nil stopHealth() end,
    title = L["safeHealth"],
    desc = L["safeHealthDesc"],
    events = {
        UNIT_HEALTH = healthEvent,
        UNIT_MAXHEALTH = healthEvent,
        UNIT_FLAGS = healthEvent,
        PLAYER_DEAD = checkHealth,
        PLAYER_LEAVING_WORLD = function() stopHealth() hp.away=true end,
        PLAYER_ENTERING_WORLD = function() hp.away=nil checkHealth() end,
        PLAYER_ALIVE = checkHealth,
        PLAYER_UNGHOST = checkHealth,
    },
})

----------------------------------------------------------------------
-- 呼吸 / 溺水监控：原生 MirrorTimer + 50% 警告 / 33% 危急(红屏)
----------------------------------------------------------------------
local br = { active = false, val = 0, max = 1, scale = -1, elapsed = 0, half = false, crit = false, critT = 0 }

local function stopBreath()
    br.active=false
    br.paused=false
    br.elapsed=0
    DFUI.Assist.SetDangerFlash("breath",false)
end

DFUI.Assist:register({
    key = "safeBreath",
    title = L["safeBreath"],
    desc = L["safeBreathDesc"],
    events = {
        MIRROR_TIMER_START = function(self)
            if arg1 == "BREATH" then
                br.active = true
                br.val = arg2 or 0
                br.max = math.max(1,arg3 or 1)
                br.scale = arg4 or -1
                br.paused = (tonumber(arg5) or 0)>0
                if br.val>=br.max*.33 then DFUI.Assist.SetDangerFlash("breath",false) end
                br.half = false
                br.crit = false
                br.critT = 0
                br.elapsed = 0
            end
        end,
        MIRROR_TIMER_STOP = function(self)
            if arg1 == "BREATH" then stopBreath() end
        end,
        PLAYER_ENTERING_WORLD = stopBreath,
    },
    cancel = stopBreath,
    onUpdate = function(self, dt)
        if not br.active then return end
        -- UIParent passes arg5 to MirrorTimer_Show. After START the stock
        -- frame owns pause/resume. Do not infer it from unrelated timers.
        for i=1,(MIRRORTIMER_NUMTIMERS or 3) do
            local timer=_G["MirrorTimer"..i]
            if timer and timer.timer=="BREATH" and timer:IsShown() then
                br.paused=timer.paused==1 or timer.paused==true
                break
            end
        end
        if br.paused then return end
        br.elapsed = br.elapsed + dt
        if br.elapsed < 0.1 then return end
        -- 按实际经过的时间扣减，超出 0.1 秒的部分也要计入。
        local passed = br.elapsed
        br.elapsed = 0

        br.val = br.val + br.scale * passed * 1000
        if br.val < 0 then br.val = 0 end
        if br.val > br.max then br.val = br.max end
        local pct = br.val / br.max

        if pct < 0.33 then
            if not br.crit then
                br.crit = true
                DFUI.Assist.Alert(L["aBreathCrit"], T.red[1], T.red[2], T.red[3], "critical")
                DFUI.Assist.SetDangerFlash("breath", true)
            end
            br.critT = br.critT + passed
            if br.critT >= 2 then
                br.critT = 0
                if PlaySound then PlaySound("RaidWarning") end
            end
        elseif pct < 0.5 then
            if not br.half then
                br.half = true
                DFUI.Assist.Alert(L["aBreathHalf"], T.gold[1], T.gold[2], T.gold[3], "warning")
            end
            DFUI.Assist.SetDangerFlash("breath", false)
        else
            DFUI.Assist.SetDangerFlash("breath", false)
        end
    end,
})

----------------------------------------------------------------------
-- 精英 / 骷髅目标警告
----------------------------------------------------------------------
local lastElite = 0

DFUI.Assist:register({
    key = "safeElite",
    title = L["safeElite"],
    desc = L["safeEliteDesc"],
    events = {
        PLAYER_TARGET_CHANGED = function(self)
            if not UnitExists("target") then return end
            if not UnitCanAttack("player", "target") then return end

            local cls = UnitClassification("target")
            if DFUI.Rares and DFUI.Rares:Enabled(cls) and not UnitIsDead("target")
                and (not UnitIsVisible or UnitIsVisible("target")) then return end
            local lvl = UnitLevel("target")
            local skull = (lvl == -1)
            local dangerous = (cls == "elite" or cls == "worldboss"
                or cls == "rareelite" or cls == "rare")

            if skull or dangerous then
                local now = GetTime()
                if now - lastElite > 10 then
                    lastElite = now
                    local tag
                    if skull then tag = L["tagSkull"]
                    elseif cls == "worldboss" then tag = L["tagWorldboss"]
                    elseif cls == "rareelite" then tag = L["tagRareElite"]
                    elseif cls == "rare" then tag = L["tagRare"]
                    else tag = L["tagElite"] end
                    DFUI.Assist.Alert(
                        string.format(L["aEliteFmt"], UnitName("target") or "?", tag),
                        T.orange[1], T.orange[2], T.orange[3], "warning")
                end
            end
        end,
    },
})

----------------------------------------------------------------------
-- 区域危险等级检查
----------------------------------------------------------------------
local lastZone = ""
local lastZoneAlert = 0

local function CheckZone()
    local zone = GetZoneText()
    if not zone or zone == "" or zone == lastZone then return end
    lastZone = zone

    local info = ZONE[zone]
    if not info or (zone~=info.en and zone~=info.zh and zone~=info.localized) then return end

    local lvl = UnitLevel("player") or 0
    if lvl < info.min then
        local now = GetTime()
        if now - lastZoneAlert < 10 then return end
        lastZoneAlert = now
        DFUI.Assist.Alert(
            string.format(L["aZoneFmt"], zone, info.min, info.max),
            T.orange[1], T.orange[2], T.orange[3], "warning")
    end
end

DFUI.Assist:register({
    key = "safeZone",
    title = L["safeZone"],
    desc = L["safeZoneDesc"],
    events = {
        ZONE_CHANGED_NEW_AREA = function(self) CheckZone() end,
        ZONE_CHANGED          = function(self) CheckZone() end,
        PLAYER_ENTERING_WORLD = function(self) CheckZone() end,
    },
})
