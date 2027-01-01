setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("QuestLogXP", {
    enabled = {true},
})

-- ===== Turtle 自定义经验衰减（源码 QuestDef.cpp Quest::XPValue）=====
-- 放宽到任务等级 +25 才衰减，保底 10%（永不归 0），向上取整
local function scaleXP(fullXP, pLevel, qLevel)
    if not fullXP or fullXP == 0 then return 0 end
    if not qLevel or qLevel <= 0 then return fullXP end -- 无等级特殊任务不衰减
    local diff = pLevel - qLevel
    if diff <= 25 then return fullXP
    elseif diff <= 27 then return math.ceil(fullXP * 0.8)
    elseif diff == 28 then return math.ceil(fullXP * 0.6)
    elseif diff == 29 then return math.ceil(fullXP * 0.4)
    elseif diff == 30 then return math.ceil(fullXP * 0.2)
    else return math.ceil(fullXP * 0.1) end
end

-- 任务列表与经验条共用只读奖励解析。只在实际读取时访问延迟构建的奖励表，
-- 即使关闭任务列表的经验文字，也不影响经验条。
local function byName(db,title,level,inline)
    local names=_G.DFUI_QuestXPNames
    local ids=names and names[title]
    if type(ids)=="number" then return ids end
    if type(ids)~="table" then return end
    local found
    for _,id in ipairs(ids) do
        local e=db[id]
        if e and e[2]==level then
            if inline then return id end -- 列表保留旧版首个候选回退，升级预测不猜奖励
            if found and found~=id then return end -- 同名同级仍无法确定是哪一条
            found=id
        end
    end
    return found or inline and ids[1]
end

-- 部分客户端支持按日志序号读取链接。和 pfQuest 一样只取任务链接，
-- 不调用会临时改变选中项的 GetQuestIDs。旧序号必须同时核对标题和等级。
local function linkedID(index,title,level)
    if type(GetQuestLink)~="function" then return end
    local ok,link=pcall(GetQuestLink,index)
    if not ok or type(link)~="string" then return end
    local _,_,id,lvl,name=string.find(link,"|Hquest:(%d+):(%-?%d+)|h%[(.-)%]|h")
    if name==title and tonumber(lvl)==level then return tonumber(id) end
end

local function resolve(index,title,level,lookup,playerLevel,inline)
    local db=_G.DFUI_QuestXPDB
    local id=DFUI.Tweaks.JournalID(index,title,lookup)
    level=tonumber(level)
    if db and not db[id] then
        local candidate=byName(db,title,level)
        if not id and candidate then
            id=candidate
        elseif not DFUI.Tweaks:SkipMapObjectives(id,title) then
            local linked=linkedID(index,title,level)
            if linked then id=linked
            elseif candidate and db[candidate] and db[candidate][2]==level then
                -- pfQuest 的 ID 不在奖励表时，仅接受名称、等级均匹配的唯一候选。
                id=candidate
            end
        end
        if inline and not db[id] then id=byName(db,title,level,true) end
    end
    -- The older turtle DB has a different chain at these six IDs.
    -- An ID by itself is insufficient evidence for an OCTO bounty reward.
    if type(id)=="number" and id>=41956 and id<=41961 and byName(db,title,level)~=id then
        return id
    end
    local entry=id and db and db[id]
    if not entry then return id end
    if playerLevel>=(MAX_PLAYER_LEVEL or 60) then
        return id,"money",entry[3] or 0
    end
    if type(entry[1])=="number" and entry[1]>=0 then
        local xp=scaleXP(entry[1],playerLevel,level or entry[2])
        if DFUI.XPTracker then xp=DFUI.XPTracker.QuestReward(xp,playerLevel) end
        if xp then return id,"xp",xp end
    end
    return id
end

-- 一次读取当前可见日志。禁止切换选中项、打开折叠区或借用任务详情/奖励 API。
-- 只返回有把握的经验，不把未知奖励当成零经验，也不把失败任务计入待交付。
local function totals()
    local playerLevel=UnitLevel("player")
    if not playerLevel or playerLevel<=0 or playerLevel>=(MAX_PLAYER_LEVEL or 60) then return end
    local n=GetNumQuestLogEntries()
    if not n or n<=0 then return end
    local N=DFUI.Tweaks
    local lookup=N:JournalIDs()
    local ready,count,pending,todo,unknownReady,unknownPending=0,0,0,0,0,0
    for i=1,n do
        local ok,title,level,_,header,_,done=pcall(N.JournalTitle,i)
        if ok and title and title~="" and not header and not (type(done)=="number" and done<0) then
            local _,kind,xp=resolve(i,title,level,lookup,playerLevel)
            if N.JournalComplete(done) then
                if kind=="xp" then ready,count=ready+xp,count+1
                else unknownReady=unknownReady+1 end
            elseif kind=="xp" then pending,todo=pending+xp,todo+1
            else unknownPending=unknownPending+1 end
        end
    end
    -- 保留本次汇总实际使用的索引，供经验条核对 pfQuest 延迟发布的 ID。
    return ready,count,pending,todo,unknownReady,unknownPending,lookup
end

function DFUI.XPQuestTotals()
    if GetNumQuestLogEntries and GetQuestLogTitle then
        local ok,a,b,c,d,e,f,lookup=pcall(totals)
        if ok and a then return a,b,c,d,e,f,lookup end
    end
    return 0,0,0,0,0,0
end

DFUI:NewMod("QuestLogXP", 6, function()
    -- 铜 -> "Xg Ys Zc"，0 返回 nil
    local function formatMoney(c)
        if not c or c <= 0 then return nil end
        local g = math.floor(c / 10000)
        local s = math.floor((c - g * 10000) / 100)
        local cc = c - g * 10000 - s * 100
        local cn=GetLocale()=="zhCN" or GetLocale()=="zhTW"
        local out = ""
        if g > 0 then out = out .. g .. (DFUI.L("金")) end
        if s > 0 then out = out .. (out ~= "" and " " or "") .. s .. (GetLocale()=="zhTW" and "銀" or DFUI.L("银")) end
        if cc > 0 then out = out .. (out ~= "" and " " or "") .. cc .. (GetLocale()=="zhTW" and "銅" or DFUI.L("铜")) end
        return out
    end

    local function resolveText(qlogid, title, level, lookup)
        local _,kind,value=resolve(qlogid,title,level,lookup,UnitLevel("player"),true)
        if kind == "money" then return formatMoney(value) end
        if value and value>0 then return value .. " XP" end
    end

    -- V2 行在绘制前为奖励和标签预留宽度。单独启用经验模块时仍支持原生列表。
    DFUI.QuestRewardText=resolveText
    if QuestLogFrame and QuestLogFrame.dfJournal then
        if QuestLogFrame:IsVisible() then QuestLogFrame.dfJournal:Refresh() end
        return
    end

    -- ===== 渲染 =====
    local function ensureFS(button)
        local fs = button.dfuiXP
        if not fs then
            fs = DFUI.Typography.Apply(button:CreateFontString(nil, "OVERLAY"), "rowSub")
            fs:SetJustifyH("LEFT")
            button.dfuiXP = fs
        end
        return fs
    end

    local function updateListXP()
        if not QuestLogFrame:IsVisible() or QuestLogFrame.dfJournal or not DFUI.Tweaks.JournalIDs then return end
        local n = GetNumQuestLogEntries()
        local lookup=DFUI.Tweaks:JournalIDs()
        local offset = FauxScrollFrame_GetOffset(QuestLogListScrollFrame)
        for i = 1, QUESTS_DISPLAYED do
            local button = _G["QuestLogTitle"..i]
            if button then
                local fs = ensureFS(button)
                local questIndex = i + offset
                local title, level, _, isHeader
                if questIndex <= n then
                    title, level, _, isHeader = GetQuestLogTitle(questIndex)
                end
                local nameFS = button:GetFontString()
                if questIndex > n or isHeader or not title or title == "" or not nameFS then
                    fs:Hide()
                else
                    local reward=resolveText(questIndex,title,level,lookup)
                    fs:SetText(reward and (" (+"..reward..")") or "")

                    -- 难度色（按任务等级）
                    local c = level and level > 0 and GetDifficultyColor and GetDifficultyColor(level)
                    if c then fs:SetTextColor(c.r, c.g, c.b) else fs:SetTextColor(1, .82, 0) end

                    -- 紧跟任务名结尾：锚到行文字 fontstring 的 LEFT + 文字宽 + 2px
                    fs:ClearAllPoints()
                    fs:SetPoint("LEFT", nameFS, "LEFT", (nameFS:GetStringWidth() or 0) + 2, 0)
                    fs:Show()
                end
            end
        end
    end

    hooksecurefunc("QuestLog_Update", updateListXP, true)
    HookScript(QuestLogFrame, "OnShow", updateListXP)
end)
