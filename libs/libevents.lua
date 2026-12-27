-- ═══════════════════════════════════════════════════════════════
-- libevents - 自定义事件库 (DFUI 简化版)
-- 提供延迟自定义事件触发，不 Hook 全局 CreateFrame
-- ═══════════════════════════════════════════════════════════════

local libevents = CreateFrame('Frame', 'DFUI_LibEvents', UIParent)
DFUI_Libs = DFUI_Libs or {}
DFUI_Libs.libevents = libevents

-- 已注册的帧: [事件名] = { frame1, frame2, ... }
local registeredFrames = {}

-- 自定义事件定义
local customEvents = {
    ['PLAYER_AFTER_ENTERING_WORLD'] = {
        triggerEvent = 'PLAYER_ENTERING_WORLD',
        delay = 0.05,
        fired = false,
        active = false,
        startTime = 0,
    },
    ['SYNC_READY'] = {
        triggerEvent = 'PLAYER_ENTERING_WORLD',
        delay = 2.0,
        fired = false,
        active = false,
        startTime = 0,
    },
}

-- 都是每次登录只触发一次的事件。无订阅时不注册游戏事件，也不执行逐帧脚本。
local function update()
    local waiting
    for name, ce in pairs(customEvents) do
        if ce.active and GetTime()-ce.startTime >= ce.delay then
            ce.active,ce.fired = false,true
            local frames = registeredFrames[name]
            registeredFrames[name] = nil
            for _,frame in ipairs(frames) do
                local handler = frame:GetScript("OnEvent")
                if handler then
                    local oldEvent,oldThis = event,this
                    event,this = name,frame
                    local ok,err = pcall(handler)
                    event,this = oldEvent,oldThis
                    if not ok then DFUI:ReportError(name,err) end
                end
            end
        end
        if ce.active then waiting = true end
    end
    if not waiting then libevents:SetScript("OnUpdate",nil) end
end

function libevents:RegisterCustomEvent(frame, eventName)
    local ce=customEvents[eventName]
    if not frame or not ce or ce.fired then return end
    local frames=registeredFrames[eventName]
    if not frames then
        frames={}
        registeredFrames[eventName]=frames
        libevents:RegisterEvent(ce.triggerEvent)
    end
    for _,other in ipairs(frames) do if frame==other then return end end
    table.insert(frames,frame)
end

libevents:SetScript("OnEvent",function()
    for name,ce in pairs(customEvents) do
        if registeredFrames[name] and ce.triggerEvent==event then
            ce.startTime,ce.active=GetTime(),true
        end
    end
    libevents:UnregisterEvent(event)
    libevents:SetScript("OnUpdate",update)
end)
