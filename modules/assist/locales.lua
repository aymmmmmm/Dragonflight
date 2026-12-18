----------------------------------------------------------------------
-- DFUI.Assist  --  Locales (enUS / zhCN)
----------------------------------------------------------------------

local enUS = {
    ["panelTitle"]    = "Assist",
    ["close"]         = "Close",
    ["enabled"]       = "Enabled",
    ["masterOn"]      = "Assist Master Switch (enable checked)",

    -- group titles
    ["grpAuto"]       = "Automation",
    ["grpSafety"]     = "Safety",
    ["grpUI"]         = "Interface",
    ["grpLink"]       = "Links",
    ["grpGuild"]      = "Guild Broadcast",

    -- automation
    ["autoQuestAccept"]    = "Auto Accept Quests",
    ["autoQuestAcceptDesc"]= "Automatically accept available quests at NPCs. Hold Alt to suspend.",
    ["autoQuestTurnin"]    = "Auto Turn-In Quests",
    ["autoQuestTurninDesc"]= "Automatically turn in completed quests. Multi-reward quests are left for you to pick. Hold Alt to suspend.",
    ["autoStand"]     = "Auto Stand",
    ["autoStandDesc"] = "Stand up automatically when an action requires standing.",
    ["autoBag"]       = "Auto Open Bags",
    ["autoBagDesc"]   = "Open bags at vendor / mailbox / trade, and close them afterwards.",
    ["autoBoP"]       = "Auto Confirm Bind-on-Pickup",
    ["autoBoPDesc"]   = "Automatically confirm the bind-on-pickup loot dialog.",
    ["autoAttack"]    = "Auto Attack (in combat only)",
    ["autoAttackDesc"]= "Start melee on an attackable target only while already in combat.",
    ["autoStance"]    = "Switch stance automatically",
    ["autoStanceDesc"]= "Try a matching stance or form once after a warrior or druid stance error.",
    ["autoRoll"]      = "Auto Roll",
    ["autoRollDesc"]  = "Auto-roll on group loot; set a mode per item quality below.",
    ["autoRelease"]   = "Auto Release Spirit",
    ["autoReleaseDesc"]= "Release to graveyard after death (delayed). Off by default; unsafe for HC.",
    ["autoDismount"]  = "Auto Dismount / Unshift",
    ["autoDismountDesc"]= "Dismount and cancel druid/shaman/priest forms when casting or interacting requires it.",
    ["autoLearnReplace"]= "Auto Upgrade Action Bars",
    ["autoLearnReplaceDesc"]= "After learning a higher spell rank, replace the old rank on your action bars with the new one.",
    ["autoUnlock"]    = "Auto Lockpick (Rogue)",
    ["autoUnlockDesc"]= "Right-click a locked item in your bags to pick its lock. Rogue only.",
    ["autoSell"]      = "Auto Sell Grays",
    ["autoSellDesc"]  = "Sell all grey (junk) items at vendors. Throttled to avoid disconnects.",
    ["autoRepair"]    = "Auto Repair",
    ["autoRepairDesc"]= "Repair all gear at vendors and report the cost.",

    -- safety
    ["safeHealth"]    = "Low-Health Alert",
    ["safeHealthDesc"]= "Warn at 40% HP; flash + critical alarm at 25%.",
    ["safeBreath"]    = "Breath / Drowning Monitor",
    ["safeBreathDesc"]= "Warn when breath drops below half, critical alarm below a third.",
    ["safeElite"]     = "Elite Target Warning",
    ["safeEliteDesc"] = "Warn when targeting elite / rare / world-boss / skull units.",
    ["safeZone"]      = "Zone Danger Check",
    ["safeZoneDesc"]  = "Warn when entering a zone whose recommended level is above yours.",

    -- alert texts
    ["aHP40"]         = "|cffff4444[Safety] Health below 40%!|r",
    ["aHP25"]         = "|cffff0000[Safety] Health CRITICAL — below 25%!|r",
    ["aBreathHalf"]   = "|cffffcc00[Safety] Breath below half — surface!|r",
    ["aBreathCrit"]   = "|cffff3300[Safety] Breath CRITICAL — surface now!|r",
    ["aEliteFmt"]     = "|cffff6600[Safety] Target [%s] is %s — be careful!|r",
    ["aZoneFmt"]      = "|cffff8800[Safety] Zone [%s] is for level %d-%d, you're underleveled!|r",
    ["tagSkull"]      = "a Skull (??) mob",
    ["tagWorldboss"]  = "a World Boss",
    ["tagRareElite"]  = "Rare Elite",
    ["tagRare"]       = "Rare",
    ["tagElite"]      = "Elite",

    -- interface
    ["uiAttackBar"]   = "Attack Swing Timer",
    ["uiAttackBarDesc"]= "Main / off-hand + ranged swing timer bars. Press Ctrl+Shift+Alt to enter Edit Mode.",
    ["uiQuickMark"]   = "Quick Mark",
    ["uiQuickMarkDesc"]= "Double-click the target frame to open a radial raid-marker wheel.",
    ["uiCombatAlert"] = "Combat Banner",
    ["uiCombatAlertDesc"]= "Show a fading banner at the top of the screen when entering / leaving combat.",
    ["combatEnter"]   = "Entering Combat",
    ["combatLeave"]   = "Leaving Combat",
    ["uiMarkKnown"]   = "Mark Known Recipes",
    ["uiMarkKnownDesc"]= "Tint already-learned recipes/plans green at vendors and the auction house (dimmed when out of stock); quest items turn yellow.",
    ["uiTargetArrow"] = "Target Arrow Marker",
    ["uiTargetArrowDesc"]= "Show an arrow above your current target's nameplate. Works with default, DFUI and pfUI nameplates.",
    ["taStyle"]       = "Target arrow style",
    ["uiMobInfo"]     = "Mob Attributes Tooltip",
    ["uiMobInfoDesc"] = "On mouseover of a hostile/neutral creature, append its armor, resistances, damage range and attack speed. Requires the server to expose these values (works on Turtle).",
    ["tipArmor"]      = "Armor",
    ["tipResist"]     = "Resist",
    ["tipDamage"]     = "Damage",
    ["tipSpeed"]      = "Speed",

    -- links
    ["linkItemEnUS"]  = "Alt-Click Item -> English",
    ["linkItemEnUSDesc"]= "Alt+Left-click an item (gear/bag/vendor/loot/chat) to insert its English-name link into chat.",
    ["linkPfQuest"]   = "Ctrl-Click Quest -> English",
    ["linkPfQuestDesc"]= "Ctrl+click a quest in the quest log to insert its English-name link into chat. Requires pfQuest.",

    -- guild broadcast
    ["guildCombatAlert"]    = "Guild Combat Broadcast",
    ["guildCombatAlertDesc"]= "Auto-post meme-style alerts to guild chat at 20%/10% HP, on death, and after surviving a dangerous fight. Works for any character.",
    ["guildSimMode"]        = "Simulation Mode (preview only)",
    ["guildSimModeDesc"]    = "Enable simulation before using /dfgb for a local preview. With simulation off, samples are sent to guild chat.",
    ["gbTestOn"]            = "Samples queued for guild chat.",
    ["gbTestLocal"]         = "Samples queued for local preview only.",
    ["gbTestOff"]           = "Enable 'Guild Combat Broadcast' first (Assist panel).",

    -- messages
    ["learnReplaceFmt"]= "Slot #%s updated to %s (%s)",
    ["sellIncome"]    = "Sold junk for",
    ["repairCost"]    = "Repaired for",
    ["repairNoMoney"] = "|cffff0000Not enough money to repair!|r",
    ["linkNoItemDB"]  = "English item DB (!Libs) not loaded; this feature is unavailable.",
    ["linkNoPfQuest"] = "pfQuest data not found; English quest links are unavailable.",

    -- roll
    ["rollMode"]      = "Roll Mode",
    ["rollNeed"]      = "Need",
    ["rollGreed"]     = "Greed",
    ["rollPass"]      = "Pass",
    ["rollSkip"]      = "Manual",
    ["rollQGray"]     = "Junk",
    ["rollQGreen"]    = "Green",
    ["rollQBlue"]     = "Blue",
    ["rollQEpic"]     = "Epic+",
}

local zhCN = {
    ["panelTitle"]    = "辅助功能",
    ["masterOn"]      = "启用已勾选的辅助功能",
    ["close"]         = "关闭",
    ["enabled"]       = "启用",

    -- group titles
    ["grpAuto"]       = "自动化",
    ["grpSafety"]     = "危险警报",
    ["grpUI"]         = "战斗提示与标记",
    ["grpLink"]       = "英文链接",
    ["grpGuild"]      = "公会播报",

    -- automation
    ["autoQuestAccept"]    = "自动接受任务",
    ["autoQuestAcceptDesc"]= "在 NPC 处自动接受可接任务。按住 Alt 暂停。",
    ["autoQuestTurnin"]    = "自动交还任务",
    ["autoQuestTurninDesc"]= "与 NPC 对话时自动交还已完成的任务。有多项奖励时由你选择。按住 Alt 可暂停。",
    ["autoStand"]     = "自动站立",
    ["autoStandDesc"] = "操作需要站立时自动起身。",
    ["autoBag"]       = "自动打开背包",
    ["autoBagDesc"]   = "打开商人、邮箱或交易窗口时自动打开背包，关闭窗口时收起背包。",
    ["autoBoP"]       = "自动确认拾取绑定（含组队）",
    ["autoBoPDesc"]   = "单人和组队时均自动确认拾取绑定，优先于单人选项。",
    ["autoAttack"]    = "自动攻击（仅战斗中）",
    ["autoAttackDesc"]= "仅在战斗中对可攻击的目标开始普通攻击。",
    ["autoStance"]    = "自动切换姿态",
    ["autoStanceDesc"]= "战士或德鲁伊因姿态或形态不符而无法使用技能时，自动尝试切换一次。",
    ["autoRoll"]      = "自动投骰",
    ["autoRollDesc"]  = "按物品品质设置投骰方式。选择「手动」时由你决定，选择「放弃」时自动放弃该物品。",
    ["autoRelease"]   = "死亡后自动释放灵魂",
    ["autoReleaseDesc"]= "死亡 2 秒后自动释放灵魂。期间收到复活请求则取消本次自动释放。默认关闭，硬核角色请勿开启。",
    ["autoDismount"]  = "自动下马或解除形态",
    ["autoDismountDesc"]= "施法或交互需要时自动下马，并解除德鲁伊/萨满/牧师形态。",
    ["autoLearnReplace"]= "自动更新动作条技能等级",
    ["autoLearnReplaceDesc"]= "学到更高等级法术后，把动作条上的旧等级自动替换为新学的最高等级。",
    ["autoUnlock"]    = "自动开锁（盗贼）",
    ["autoUnlockDesc"]= "右键背包中的锁定物品即可开锁。仅盗贼可用。",
    ["autoSell"]      = "自动出售灰色物品",
    ["autoSellDesc"]  = "打开商人窗口时自动出售可售的灰色物品，跳过受保护的物品和包位。手动出售按钮可在背包设置中单独开启。",
    ["autoRepair"]    = "自动修理",
    ["autoRepairDesc"]= "与可修理装备的商人交谈时，自动修理全部装备并显示费用。",

    -- safety
    ["safeHealth"]    = "低生命值警报",
    ["safeHealthDesc"]= "生命值降至 40% 或以下时发出警告，降至 25% 或以下时屏幕闪红并发出危急警报。",
    ["safeBreath"]    = "呼吸/溺水监控",
    ["safeBreathDesc"]= "呼吸不足一半时警告，不足三分之一时红屏危急警报。",
    ["safeElite"]     = "精英目标警告",
    ["safeEliteDesc"] = "选中精英、稀有、世界首领或骷髅级目标时发出警告。",
    ["safeZone"]      = "区域危险检查",
    ["safeZoneDesc"]  = "进入推荐等级高于自身的区域时警告。",

    -- alert texts
    ["aHP40"]         = "|cffff4444[安全] 生命值已降至 40% 或以下！|r",
    ["aHP25"]         = "|cffff0000[安全] 生命值危急，已降至 25% 或以下！|r",
    ["aBreathHalf"]   = "|cffffcc00[安全] 呼吸不足一半！注意上浮！|r",
    ["aBreathCrit"]   = "|cffff3300[安全] 呼吸危急！快上浮！|r",
    ["aEliteFmt"]     = "|cffff6600[安全] 目标 [%s] 为%s，注意安全！|r",
    ["aZoneFmt"]      = "|cffff8800[安全] 当前区域 [%s] 推荐等级 %d-%d，你的等级偏低！|r",
    ["tagSkull"]      = "骷髅级",
    ["tagWorldboss"]  = "世界首领",
    ["tagRareElite"]  = "稀有精英",
    ["tagRare"]       = "稀有",
    ["tagElite"]      = "精英",

    -- interface
    ["uiAttackBar"]   = "攻击计时条",
    ["uiAttackBarDesc"]= "显示主手、副手和远程攻击计时条。按 Ctrl+Shift+Alt 进入编辑模式后可移动计时条。",
    ["uiQuickMark"]   = "快速标记",
    ["uiQuickMarkDesc"]= "双击目标框打开径向团队标记轮盘。",
    ["uiCombatAlert"] = "战斗状态提示",
    ["uiCombatAlertDesc"]= "进入或脱离战斗时，在屏幕顶部显示提示。",
    ["combatEnter"]   = "进入战斗",
    ["combatLeave"]   = "脱离战斗",
    ["uiMarkKnown"]   = "标记已学配方",
    ["uiMarkKnownDesc"]= "在商人和拍卖行窗口中，已学配方和图纸显示为绿色，任务物品显示为黄色。商人缺货时图标变暗。",
    ["uiTargetArrow"] = "目标箭头标记",
    ["uiTargetArrowDesc"]= "在当前目标的姓名板上方显示一个箭头，方便辨认。兼容原版、DFUI 与 pfUI 姓名板。右侧按钮切换箭头样式。",
    ["taStyle"]       = "目标箭头样式",
    ["uiMobInfo"]     = "怪物属性提示",
    ["uiMobInfoDesc"] = "鼠标悬停敌对/中立怪物时，在提示中追加护甲、抗性、伤害范围与攻击速度。数据需服务器支持（Turtle 可用）。",
    ["tipArmor"]      = "护甲",
    ["tipResist"]     = "抗性",
    ["tipDamage"]     = "伤害",
    ["tipSpeed"]      = "攻速",

    -- links
    ["linkItemEnUS"]  = "插入英文物品链接",
    ["linkItemEnUSDesc"]= "按住 Alt 并左键点击物品，在聊天输入框中插入英文物品链接。适用于装备、背包、商人、拾取和聊天窗口。",
    ["linkPfQuest"]   = "插入英文任务链接",
    ["linkPfQuestDesc"]= "在任务日志中按住 Ctrl 点击任务，在聊天输入框中插入英文任务链接。需要 pfQuest。",

    -- 公会播报
    ["guildCombatAlert"]    = "公会战斗播报",
    ["guildCombatAlertDesc"]= "生命值降至 20% 或 10%、阵亡或脱险时，自动向公会频道发送幽默战报。",
    ["guildSimMode"]        = "模拟模式（仅自己可见）",
    ["guildSimModeDesc"]    = "如需仅在本地预览，请先开启模拟模式，再输入 /dfgb。关闭模拟模式时，样例也会发送到公会频道。",
    ["gbTestOn"]            = "样例已加入公会播报队列。",
    ["gbTestLocal"]         = "样例仅在本地预览，不会发送到公会频道。",
    ["gbTestOff"]           = "请先在「辅助功能」中开启「公会战斗播报」。",

    -- messages
    ["learnReplaceFmt"]= "动作条第 %s 格已更新为 %s（%s）",
    ["sellIncome"]    = "本次售卖收入",
    ["repairCost"]    = "修理花费",
    ["repairNoMoney"] = "|cffff0000没有足够的资金修理！|r",
    ["linkNoItemDB"]  = "英文物品库（!Libs）未加载，该功能不可用。",
    ["linkNoPfQuest"] = "未找到 pfQuest 数据，英文任务链接不可用。",

    -- roll
    ["rollMode"]      = "Roll 模式",
    ["rollNeed"]      = "需求",
    ["rollGreed"]     = "贪婪",
    ["rollPass"]      = "放弃",
    ["rollSkip"]      = "手动",
    ["rollQGray"]     = "粗糙与普通",
    ["rollQGreen"]    = "优秀",
    ["rollQBlue"]     = "精良",
    ["rollQEpic"]     = "史诗及以上",
}

local loc = GetLocale()
local L = enUS
if loc == "zhCN" or loc == "zhTW" then
    L = zhCN
end

-- 缺失键回退英文，再回退键名本身
setmetatable(L, { __index = function(_, k)
    if enUS[k] ~= nil then return enUS[k] end
    return tostring(k)
end })

DFUI.Assist.L = L
