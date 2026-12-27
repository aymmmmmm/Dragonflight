-- ═══════════════════════════════════════════════════════════════
-- libguid - GUID 追踪系统 (DFUI 移植版)
-- 为 WoW 1.12.1 提供伪 GUID 生成与追踪功能
-- 在 Turtle WoW 有 SuperWoW 时优先使用原生 UnitGUID
-- ═══════════════════════════════════════════════════════════════

local libguid = CreateFrame('Frame', 'DFUI_LibGUIDFrame', UIParent)

-- 正向映射: GUID -> 单位信息 { unit, name, level, class, subzone, time }
libguid.guidMap = {}
-- 反向映射: unit token -> GUID（仅维护最近的映射）
libguid.reverseMap = {}

-- GUID 有效期（秒），超过此时间的映射视为过期
local GUID_EXPIRY = 120
local nextCleanup = 0

-- 自增 ID，用于在同名同级单位间区分
local guidCounter = 0

-- 同时支持客户端 UnitGUID 和扩展的 UnitExists 第二返回值。
local function native(unit)
    return DFUI_Libs.libunitscan:Guid(unit)
end

-- ═══════════════════════════════════════════════════════════════
-- 伪 GUID 生成
-- 基于 名称 + 等级 + 职业 + 子区域 + 自增ID 生成唯一标识
-- 格式: "pGUID-名称-等级-职业-区域-计数器"
-- ═══════════════════════════════════════════════════════════════

local function GeneratePseudoGUID(unit)
    local name = UnitName(unit)
    if not name then return nil end

    local level = UnitLevel(unit) or 0
    local _, class = UnitClass(unit)
    class = class or 'UNKNOWN'
    local subzone = GetSubZoneText() or 'unknown'

    guidCounter = guidCounter + 1

    return 'pGUID-' .. name .. '-' .. level .. '-' .. class .. '-' .. subzone .. '-' .. guidCounter
end

-- ═══════════════════════════════════════════════════════════════
-- 核心映射维护
-- ═══════════════════════════════════════════════════════════════

-- 为指定单位创建或更新 GUID 映射
local function forget(unit)
    local guid = libguid.reverseMap[unit]
    local row = guid and libguid.guidMap[guid]
    if row and row.unit==unit then libguid.guidMap[guid]=nil end
    libguid.reverseMap[unit]=nil
end

-- 无消费者时不扫描单位。普通端同名同级也不能跨目标沿用临时 ID。
local function changed()
    if event=="PLAYER_TARGET_CHANGED" then forget("target")
    elseif event=="UPDATE_MOUSEOVER_UNIT" then forget("mouseover")
    else libguid.guidMap,libguid.reverseMap={},{} end
end

function libguid:IsValidGUID(guid)
    local row = guid and self.guidMap[guid]
    if not row or GetTime()-row.time>GUID_EXPIRY then return false end
    local unit=row.unit
    if self.reverseMap[unit]~=guid or not UnitExists(unit) then return false end
    local actual=native(unit)
    if row.native or actual then return actual==guid end
    return UnitName(unit)==row.name and (UnitLevel(unit) or 0)==row.level
end

function libguid:GetGUID(unit)
    if not unit or not UnitExists(unit) then return end
    if not self.started then
        self.started=true
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:SetScript("OnEvent",changed)
    end
    local now=GetTime()
    if now>=nextCleanup then
        nextCleanup=now+30
        for id,row in pairs(self.guidMap) do
            if now-row.time>GUID_EXPIRY then forget(row.unit) end
        end
    end
    local guid=self.reverseMap[unit]
    if self:IsValidGUID(guid) then
        self.guidMap[guid].time=now
        return guid
    end
    forget(unit)
    local actual=native(unit)
    guid=actual or GeneratePseudoGUID(unit)
    if not guid then return end
    local old=self.guidMap[guid]
    if old then forget(old.unit) end
    local _,class=UnitClass(unit)
    self.guidMap[guid]={unit=unit,name=UnitName(unit),level=UnitLevel(unit) or 0,
        class=class or "UNKNOWN",subzone=GetSubZoneText() or "unknown",time=now,native=actual}
    self.reverseMap[unit]=guid
    return guid
end

function libguid:GetUnitByGUID(guid)
    if self:IsValidGUID(guid) then return self.guidMap[guid].unit end
end

-- 注册到 DFUI 库命名空间
DFUI_Libs = DFUI_Libs or {}
DFUI_Libs.libguid = libguid
