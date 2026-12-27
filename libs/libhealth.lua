-- ═══════════════════════════════════════════════════════════════
-- libhealth - 怪物血量估算库 (置信加权收敛版 v2)
-- 算法:全程累计 accDmg/accPerc,切目标 finalize 时按置信加权合并进 DB
--   - 保留:overkill 丢弃 / 回血 reset / round 取整 / 跳过无伤害窗口(抗组队偏小)
--   - 改掉旧"累计 10% 一锤定音、永不覆盖"——改为越打越准 + 跨击杀收敛 + 饱和上限
--   - 整次击杀级离群门控(仅在已有可信先验时启用,剔除组队污染的偏小估算)
--   - conf < REQ_CONF 时 GetUnitHealth 返回 found=false → UI 回退百分比,
--     绝不显示没把握的错绝对值
-- 数据源:仅 UNIT_COMBAT.arg4(近战/物理;法术/DoT 是否覆盖待真机确认)
-- 独立 SavedVariables: DFUI_HealthDB (schema v2: {est, conf, kills})
-- ═══════════════════════════════════════════════════════════════

DFUI = DFUI or {}
DFUI.libhealth = DFUI.libhealth or {}

local lib = DFUI.libhealth
lib.PRECISION  = 5        -- 单次击杀累计掉血 ≥ 该% 才允许 finalize 落地
lib.REQ_CONF   = 12       -- 读取要求 conf ≥ 该值才 found=true,否则回退百分比
lib.CONF_CAP   = 200      -- conf 饱和上限,保证 DB 始终可被新数据修正(防"打多了改不动")
lib.OUTLIER_LO = 0.55     -- 整次 fightEst < est*该值 → 组队污染偏小,拒绝合并
lib.OUTLIER_HI = 1.80     -- 整次 fightEst > est*该值 → 脏数据偏大,拒绝合并
lib.BEAST_CONF = 100000   -- Beast Lore 等真值标记 = 等价 locked,估算不可覆盖
lib.SEED_CONF  = 1        -- 迁移弱先验权重:远低于一次真实 finalize 的 w(数十~95),仅占位,真实数据一到即被冲掉
lib.MAX_FIGHT_W = 100     -- 单场合并权重上限:单怪满血至多掉 100%,>100 必是回血叠加,不应额外加权

local DB_VERSION = 2

-- 内存数据库(运行时操作的对象,PLAYER_ENTERING_WORLD 时指向 DFUI_HealthDB)
local mobdb = {}

-- 当前目标累计状态
local target    = nil   -- "Name:Level" 索引
local sampleGUID,sampleName,sampleLevel
local lastPerc  = 100   -- 最新 UNIT_HEALTH 看到的血量百分比(总跟最新值,供回血检测)
local commitPerc= 100   -- 上次"提交"伤害时的血量%基线(与 lastPerc 解耦,容忍事件乱序)
local recentDmg = 0     -- 两次提交之间累加的伤害
local accDmg    = 0     -- 自切目标累计伤害(仅计入"看到伤害"的窗口)
local accPerc   = 0     -- 自切目标累计百分比降(仅计入"看到伤害"的窗口)

-- ═══════════════════════════════════════════════════════════════
-- 目标合法性检查
-- 排除:玩家、友方、死尸、玩家控制的单位(宠物等)
-- ═══════════════════════════════════════════════════════════════
local function IsValidEstimateTarget(unit)
    local exists,id=DFUI_Libs.libunitscan.UnitExists(unit)
    if not exists then return false end
    if not UnitCanAttack("player", unit) then return false end
    if UnitIsDead(unit) then return false end
    if UnitIsFriend("player", unit) then return false end
    if UnitIsPlayer(unit) then return false end   -- 玩家血变化大,不可靠
    if UnitPlayerControlled(unit) then return false end   -- 玩家宠物等受控单位,跳过
    return true,id
end

-- ═══════════════════════════════════════════════════════════════
-- 启动迁移 (→v2):旧 v1 条目 {maxHP,perc,hits} 与外部 cache 一律降级为弱先验
--   { maxHP, REQ_CONF-1, 0 } —— conf 故意低于阈值:默认显示%,
--   被真实游玩首次 finalize 即覆盖确认。旧 perc 是单窗口 diff,与新 conf 含义不同,
--   不能直接当置信,故不盲信也不硬删。
-- ═══════════════════════════════════════════════════════════════
local function SeedWeak(key, maxHP)
    if type(key) ~= "string" then return end
    if type(maxHP) ~= "number" or maxHP <= 0 then return end
    if not mobdb[key] then
        mobdb[key] = { maxHP, lib.SEED_CONF, 0 }
    end
end

local function ImportFrom(src)
    if type(src) ~= "table" then return end
    for key, entry in pairs(src) do
        if type(entry) == "number" then
            SeedWeak(key, entry)
        elseif type(entry) == "table" and entry[1] then
            SeedWeak(key, entry[1])
        end
    end
end

local function ImportFromMH3()
    -- MobHealth3 格式:MH3Cache[key] = maxHP (单一数字)
    if type(GetMH3Cache) ~= "function" then return end
    local ok,mh3 = pcall(GetMH3Cache)
    if not ok or type(mh3) ~= "table" then return end
    for key, maxHP in pairs(mh3) do
        SeedWeak(key, maxHP)
    end
end

local function estimate(key)
    local e=mobdb[key]
    if type(e)=="table" and type(e[1])=="number" and e[1]>0 and type(e[2])=="number" and e[2]>=0 then
        return e
    end
end

local function PerformMigration()
    if type(mobdb._ver)=="number" and mobdb._ver >= DB_VERSION then return end

    -- 1. 现存条目(v1 残留)一律降级为弱先验(Beast 真值除外)
    for key, entry in pairs(mobdb) do
        if type(key) == "string" and string.sub(key, 1, 1) ~= "_"
           and type(entry) == "table" and entry[1] then
            if (entry[2] or 0) ~= lib.BEAST_CONF then
                entry[2] = lib.SEED_CONF
                entry[3] = 0
            end
        end
    end

    -- 2. 从其他库 cache 导入历史 maxHP(弱先验,不覆盖已存在)
    if type(ShaguTweaks_cache)=="table" then ImportFrom(ShaguTweaks_cache["libhealth"]) end
    if type(pfUI_cache)=="table" then ImportFrom(pfUI_cache["libhealth"]) end
    ImportFromMH3()

    mobdb._migrated = true
    mobdb._ver = DB_VERSION
end

-- ═══════════════════════════════════════════════════════════════
-- finalize:把当前目标这一场累计的干净数据按置信加权合并进 DB
-- 时机 = 切目标(含目标死亡后框架清空触发的 PLAYER_TARGET_CHANGED),
--        同时覆盖"打死"与"中途换目标"。战斗中不写 DB → 显示恒定不跳变。
-- ═══════════════════════════════════════════════════════════════
local function FinalizeCurrentFight()
    if not target then return end
    if accPerc < lib.PRECISION or accDmg <= 0 then return end   -- 数据太少 → 丢弃,不污染

    local fightEst = math.floor(accDmg / accPerc * 100 + 0.5)   -- round,不是 ceil(抗偏大)
    if fightEst <= 0 then return end

    local e = estimate(target)
    if e and e[2] and e[2] >= lib.BEAST_CONF then return end     -- 真值不可被估算覆盖

    -- 单场权重封顶:回血/自愈怪会让 accPerc 远超 100,不能让一场嘈杂数据以超大权重压过历史先验
    local w = math.min(accPerc, lib.MAX_FIGHT_W)

    if not e then
        -- bootstrap:首次无先验,直接采纳,离群门控不启用
        mobdb[target] = { fightEst, math.min(w, lib.CONF_CAP), 1 }
    else
        local est, conf = e[1], e[2] or 0
        if conf >= lib.REQ_CONF then                            -- 离群门控仅在有可信先验时启用
            if fightEst < est * lib.OUTLIER_LO or fightEst > est * lib.OUTLIER_HI then
                return                                          -- 组队污染/脏数据,拒绝合并
            end
        end
        local newEst  = math.floor((est * conf + fightEst * w) / (conf + w) + 0.5)
        local newConf = math.min(conf + w, lib.CONF_CAP)
        mobdb[target] = { newEst, newConf, (tonumber(e[3]) or 0) + 1 }
    end
end

-- ═══════════════════════════════════════════════════════════════
-- 切换目标:先 finalize 上个目标,再重置累计状态
-- ═══════════════════════════════════════════════════════════════
-- Plate estimates use improvements to the largest observed drop, not v2 confidence.
-- Keep the two models independent while sharing paired damage/health events.
local plateKey
local function species(unit)
    return (UnitClassification and UnitClassification(unit) or "").."|"..(UnitCreatureType and UnitCreatureType(unit) or "")
end

local function validDrop(row)
    return type(row)=="table" and type(row.drop)=="number" and row.drop>0 and row.drop<=100
        and type(row.maximum)=="number" and row.maximum>0 and type(row.improvements)=="number"
end
local function recordDrop(drop,damage)
    if not plateKey or drop<=0 or drop>100 then return end
    local c=DFUI.Plates and DFUI.Plates.active and DFUI.Plates.active.config or DFUI.tempDB and DFUI.tempDB.Nameplates
    if not c or not c.enabled or not c.estimateHP or c.renderMode~="full" then return end
    if DFUI_Libs.libnameplate:Mode()~="full" then return end
    local db=mobdb._plates
    if type(db)~="table" or db.version~=1 then
        db={version=1}
        mobdb._plates=db
    end
    local bucket=type(db[target])=="table" and db[target] or {}
    db[target]=bucket
    local row=bucket[plateKey]
    if not validDrop(row) then row=nil end
    if not row or drop>row.drop then
        bucket[plateKey]={maximum=math.ceil(damage*100/drop),drop=drop,
            improvements=(row and row.improvements or 0)+1}
    end
end

function lib:PlateMaximum(unit,name,level,c)
    if not name or not level or level<=0 then return end
    if unit and (UnitIsPlayer(unit) or (UnitPlayerControlled and UnitPlayerControlled(unit))) then return end
    local key=string.format("%s:%d",name,level)
    local verified=estimate(key)
    if unit and verified and verified[2]==self.BEAST_CONF then return verified[1] end
    local db=mobdb._plates
    if not c.estimateHP or type(db)~="table" or db.version~=1 then return end
    local bucket=db[key]
    if type(bucket)~="table" then return end
    local row
    if unit then row=bucket[species(unit)]
    else
        -- Never choose between known variants on a name-only plate.
        local variant
        variant,row=next(bucket)
        if variant and next(bucket,variant) then return end
    end
    if validDrop(row) and row.improvements>(c.minImprovements or 4)
        and row.drop/100>(c.minDamageFraction or .05) then return row.maximum end
end

local function finishSample()
    FinalizeCurrentFight()
    target, plateKey = nil, nil
    sampleGUID,sampleName,sampleLevel=nil,nil,nil
    recentDmg, accDmg, accPerc = 0, 0, 0
    lastPerc, commitPerc = 100, 100
end

local function OnTargetChanged()
    finishSample()
    local valid,id=IsValidEstimateTarget("target")
    if not valid then return end

    -- ?? 怪(UnitLevel 返回 -1)不学习:同名不同真实等级会塌进 "Name:-1" 一桶污染估值
    local name, level = UnitName("target"), UnitLevel("target")
    if not name or not level or level <= 0 then return end

    local rawMax = UnitHealthMax("target")

    -- Beast Lore / 别的库接管 API:max 不是 100 → 信任原生(真值由 GetUnitRealHealth 分支4直显,无需入库)
    if rawMax ~= 100 then
        if type(rawMax)=="number" and rawMax > 100 then
            mobdb[string.format("%s:%d", name, level)] = { rawMax, lib.BEAST_CONF, 999 }
        end
        return
    end

    local hp=UnitHealth("target")
    if type(hp)~="number" or hp<=0 or hp>100 then return end
    target = string.format("%s:%d", name, level)
    sampleGUID,sampleName,sampleLevel=id,name,level
    plateKey=species("target")
    lastPerc = hp   -- 开局可能 <100%(低血怪),只累加后续掉血,无妨
    commitPerc = lastPerc
end

-- ═══════════════════════════════════════════════════════════════
-- 累加伤害到 recentDmg(UNIT_HEALTH 触发时整合到 accDmg)
-- ═══════════════════════════════════════════════════════════════
local function AddDamage(dmg)
    if target and type(dmg)=="number" and dmg > 0 and dmg < 1000000 then
        recentDmg = recentDmg + dmg
    end
end

-- ═══════════════════════════════════════════════════════════════
-- UNIT_HEALTH:累加配对窗口(看到伤害的窗口才计),不在此写 DB
-- ═══════════════════════════════════════════════════════════════
-- The token may have changed before PLAYER_TARGET_CHANGED. Beast Lore and
-- external providers can also replace percentages with raw HP mid-fight.
-- Only the estimator needs this check. Live bars still read every event.
local function sameSample()
    if UnitHealthMax("target")~=100 or UnitPlayerControlled("target") then return end
    local exists,id=DFUI_Libs.libunitscan.UnitExists("target")
    -- A transformed NPC can keep its GUID while changing the database key.
    return exists and id==sampleGUID and UnitName("target")==sampleName and UnitLevel("target")==sampleLevel
end

local function OnTargetHealth()
    if not target then return end
    local e = estimate(target)
    if e and e[2] and e[2] >= lib.BEAST_CONF then return end    -- 真值锁定,不再估算

    local cur = UnitHealth("target")
    if type(cur)~="number" or cur<=0 or cur>100 or not sameSample() then
        -- Keep confirmed damage, excluding overkill and any unpaired hit
        -- at a change of identity or scale. Never commit it a second time.
        finishSample()
        return
    end

    -- Healed:目标回血了,丢弃未提交的挂起跌幅并重设基线,保留已采纳的 accDmg/accPerc 前缀
    if cur > lastPerc then
        recentDmg = 0
        lastPerc = cur
        commitPerc = cur
        return
    end

    if cur == lastPerc then return end   -- 没掉血,不算

    -- 下降:仅在看到伤害时提交,用 commitPerc 算"自上次提交以来的完整跌幅"。
    -- 这样 UNIT_HEALTH 先于 UNIT_COMBAT 到达(1.12 混合乱序)时,晚到的伤害仍与其完整%配对,
    -- 不会像旧版那样把该%丢弃(那会吃掉 accPerc → accDmg/accPerc 被抬高 → solo 高估)。
    if recentDmg > 0 then
        recordDrop(commitPerc-cur,recentDmg)
        accDmg  = accDmg  + recentDmg
        accPerc = accPerc + (commitPerc - cur)
        recentDmg = 0
        commitPerc = cur
    end
    lastPerc = cur   -- 总是推进(供回血检测);未见伤害的跌幅留在 commitPerc 挂起,不丢
end

-- ═══════════════════════════════════════════════════════════════
-- 事件分发
-- ═══════════════════════════════════════════════════════════════
local frame = CreateFrame("Frame", "DFUI_LibHealthFrame", UIParent)
local owners={}
function lib:Start(owner)
    owners[owner or true]=true
    if self.started then return end
    self.started=true
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("UNIT_COMBAT")
    frame:RegisterEvent("UNIT_HEALTH")
    frame:RegisterEvent("UNIT_MAXHEALTH")
end

function lib:Stop(owner)
    if not owners[owner] then return end
    owners[owner]=nil
    if next(owners) then return end
    frame:UnregisterAllEvents()
    self.started,target,plateKey=nil,nil,nil
    sampleGUID,sampleName,sampleLevel=nil,nil,nil
end

frame:SetScript("OnEvent", function()
    if event == "PLAYER_ENTERING_WORLD" then
        if type(DFUI_HealthDB)~="table" then DFUI_HealthDB={} end
        target=nil
        mobdb = DFUI_HealthDB
        PerformMigration()
        OnTargetChanged()
        return
    end

    if event == "PLAYER_TARGET_CHANGED" then
        OnTargetChanged()
        return
    end

    if event == "UNIT_COMBAT" and arg1 == "target" and target then
        -- arg2: 动作类型 (WOUND/HEAL/MISS/PARRY/...) arg4: 伤害数值
        if arg2 == "HEAL" then return end
        AddDamage(arg4)
        return
    end

    if event == "UNIT_HEALTH" and arg1 == "target" then
        OnTargetHealth()
        return
    end

    -- A source change need not produce a matching current-health event.
    if event=="UNIT_MAXHEALTH" and arg1=="target" and target and not sameSample() then
        finishSample()
    end
end)

-- ═══════════════════════════════════════════════════════════════
-- 对外 API
-- ═══════════════════════════════════════════════════════════════
function lib:GetUnitHealth(unit)
    if not UnitExists(unit) then return 0, 0, false end
    local cur = UnitHealth(unit)
    local max = UnitHealthMax(unit)

    -- 其他插件接管了 API(SuperWoW 不接管,但 Decursive/某些插件会)
    if max > 100 then return cur, max, true end
    if max < 100 and max > 0 then return cur, max, true end
    if max == 0 then return 0, 0, false end

    -- 玩家宠物等受控单位不参与学习, 也不能套用同名同级野怪的估算值
    if UnitPlayerControlled and UnitPlayerControlled(unit) then return cur, max, false end

    -- max == 100 → 走估算
    local name, level = UnitName(unit), UnitLevel(unit)
    if not name or not level or level <= 0 then return cur, max, false end   -- ?? 怪不给绝对值,回退%

    local entry = estimate(string.format("%s:%d", name, level))
    if entry and entry[1] and entry[2] and entry[2] >= self.REQ_CONF then
        return math.ceil(entry[1] / 100 * cur), entry[1], true
    end

    return cur, max, false   -- conf 不足 → UI 显示百分号
end

-- 仅供调试/测试
function lib:GetDB() return mobdb end
function lib:ResetDB()
    for k in pairs(mobdb) do mobdb[k] = nil end
    -- 标记已迁移当前版本:/dfhp reset 后重进世界不再从 ShaguTweaks/pfUI/MH3 cache 重新导入污染弱先验
    mobdb._migrated = true
    mobdb._ver = DB_VERSION
end

-- ═══════════════════════════════════════════════════════════════
-- 调试/手动维护命令:组队污染或数据异常时可手动清库
--   /dfhp        查看已学习怪物数
--   /dfhp reset  清空估算库
-- ═══════════════════════════════════════════════════════════════
SLASH_DFHP1 = "/dfhp"
SlashCmdList["DFHP"] = function(msg)
    msg = string.lower(msg or "")
    if msg == "reset" then
        lib:ResetDB()
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99DFUI libhealth|r: 血量估算库已清空。")
    else
        local n = 0
        for k, v in pairs(mobdb) do
            if type(k) == "string" and string.sub(k, 1, 1) ~= "_" and type(v) == "table" then
                n = n + 1
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99DFUI libhealth|r: 已学习 " .. n .. " 个怪物。输入 /dfhp reset 清空。")
    end
end
