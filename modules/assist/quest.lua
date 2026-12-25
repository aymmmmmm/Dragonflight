----------------------------------------------------------------------
-- DFUI.Assist  --  自动任务（接受 / 交还，两个独立开关）
-- 借鉴 Automatonex/Modules/QuestAutomation.lua 的稳健做法：
--   用 GossipTitleButton.type / QuestTitleButton + button:Click()，
--   不解包 GetGossip*Quests 返回值。
-- 安全：只点“任务相关”按钮，绝不自动点普通 gossip 选项（避免误进
--   商人/飞行点/训练师）。多奖励任务保留给玩家手动选。
--
-- 拆成两个 mod：autoQuestAccept（接）/ autoQuestTurnin（交），共享
-- 下面的任务状态表。GOSSIP/GREETING 每次只处理一个动作即 return，
-- 靠对话窗自动重开驱动下一个（避免点击已失效的旧按钮）。
----------------------------------------------------------------------

local L = DFUI.Assist.L

local completed = {}     -- [questTitle] = true  可交

local function alt()
    return IsAltKeyDown and IsAltKeyDown()
end

-- 去色码 / 等级前缀 / 括号后缀，得到纯任务名
local function stripText(text)
    if not text then return "" end
    text = string.gsub(text, "|c%x%x%x%x%x%x%x%x(.-)|r", "%1")
    text = string.gsub(text, "%[.*%]%s*", "")
    text = string.gsub(text, "(.+) %(.+%)", "%1")
    return text
end

local function refreshQuestState()
    local n = GetNumQuestLogEntries()
    local getTitle = pfQuestCompat and pfQuestCompat.GetQuestLogTitle or GetQuestLogTitle
    completed = {}
    -- 与地图侧栏共用日志语义。索引查询不会改动玩家正在查看的任务。
    for i = 1, n or 0 do
        local title, _, _, header, _, state = getTitle(i)
        if title and not header then
            local key = stripText(title)
            local ready = state == 1 or state == true or (state ~= -1
                and not DFUI.Tweaks:SkipMapObjectives(nil,title) and GetNumQuestLeaderBoards(i) == 0)
            -- 同名目标不能凭标题确定交付哪一个。
            if completed[key] ~= nil then completed[key] = false
            else completed[key] = ready and true or false end
        end
    end
end

-- 交还领奖：单一/无奖励自动领，多奖励留给玩家
local function takeReward()
    local n = GetNumQuestChoices()
    if n > 1 then return end           -- 多选奖励：留给玩家手动选
    if QuestFrameCompleteQuestButton and QuestFrameRewardPanel then
        -- 即使关闭任务换肤，单选也须经过本机扣款确认。
        QuestFrameRewardPanel.itemChoice = n
        QuestFrameCompleteQuestButton:Click()
    end
end

-- 分发器分别检查两个开关。两者都开时由接任务模块处理共享事件，避免双扫、双击。
local function handleSharedEvent(self)
    local accept = DFUI.Assist:IsEnabled("autoQuestAccept")
    if self.key == "autoQuestTurnin" and accept then return end
    if event == "QUEST_LOG_UPDATE" then
        refreshQuestState()
        return
    end
    if alt() then return end

    local turnin = DFUI.Assist:IsEnabled("autoQuestTurnin")
    local gossip = event == "GOSSIP_SHOW"
    local prefix = gossip and "GossipTitleButton" or "QuestTitleButton"
    local ready
    for i = 1, 32 do
        local b = getglobal(prefix .. i)
        if b and b:IsVisible() then
            -- 保留原先先接后交的优先级，不触碰商店等非任务对话项。
            if gossip then
                if accept and b.type == "Available" then
                    b:Click()
                    return
                end
                if turnin and not ready and b.type == "Active" and completed[stripText(b:GetText())] then
                    ready = b
                end
            else
                -- 原生问候页用数字 0/1 区分可接和已接。折叠分类会隐藏日志里的已接任务。
                if accept and b.isActive == 0 then
                    b:Click()
                    return
                end
                if turnin and not ready and b.isActive == 1 and completed[stripText(b:GetText())] then ready = b end
            end
        end
    end
    if ready then ready:Click() end
end

----------------------------------------------------------------------
-- 接受任务
----------------------------------------------------------------------
DFUI.Assist:register({
    key = "autoQuestAccept",
    title = L["autoQuestAccept"],
    desc = L["autoQuestAcceptDesc"],
    default = false,
    events = {
        GOSSIP_SHOW = handleSharedEvent,
        QUEST_GREETING = handleSharedEvent,
        QUEST_LOG_UPDATE = handleSharedEvent,
        QUEST_DETAIL = function(self)
            -- 只接 NPC 给出的任务。队友共享时 npc 是玩家，物品触发时该单位不存在。
            if alt() or not UnitExists("npc") or UnitIsPlayer("npc") then return end
            AcceptQuest()
        end,
    },
})

----------------------------------------------------------------------
-- 交还任务
----------------------------------------------------------------------
DFUI.Assist:register({
    key = "autoQuestTurnin",
    title = L["autoQuestTurnin"],
    desc = L["autoQuestTurninDesc"],
    default = false,
    events = {
        GOSSIP_SHOW = handleSharedEvent,
        QUEST_GREETING = handleSharedEvent,
        QUEST_LOG_UPDATE = handleSharedEvent,
        QUEST_PROGRESS = function(self)
            if not alt() and IsQuestCompletable() then
                CompleteQuest()
            end
        end,
        QUEST_COMPLETE = function(self)
            if not alt() then takeReward() end
        end,
    },
})
