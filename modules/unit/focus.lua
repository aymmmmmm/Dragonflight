-- ═══════════════════════════════════════════════════════════════
-- Focus 焦点框体模块（1.12 无原生 focus API，全模拟）
-- 入口：玩家和队伍菜单、/dffocus、/dftargetfocus、/dfclearfocus。
-- 身份：SuperWoW GUID 优先（GUID 即合法 unit token，零扫描）；
--       无 SuperWoW 按名字扫 player/party/raid/target/mouseover
-- 刷新：焦点存在时跟随单位、阵容与光环事件，保留 0.2s 轮询和约 3s 头像复核。
-- debuff 计时：tooltip 刮名 → zhCN 时长表（提取自 FocusFrame/
--       SpellGlobals）→ 首次观测记时倒数；表 miss 只显示图标层数
-- ═══════════════════════════════════════════════════════════════

DFUI:NewDefaults("Focus", {
    enabled = {true},
    focusFrameScale  = {1, "slider", {0.7, 1.5, 0.1}, nil, "外观", 1, "调整焦点框架大小", nil, nil},
    focusShowDebuffs = {true, "checkbox", nil, nil, "外观", 2, "在焦点框架下方显示负面效果图标", nil, nil},
    focusDebuffSize  = {16, "slider", {12, 24, 1}, "focusShowDebuffs", "外观", 3, "负面效果图标大小", nil, nil},
})

DFUI:NewMod("Focus", 1, function()
    local path = DFUI:GetInfoOrCons("tex").."unitframes\\"

    -- ═══ A. debuff 类型边框色（同 auras.lua）+ zhCN 时长表 ═══
    local DEBUFF_COLORS = {
        none    = {0.8, 0.0, 0.0},
        Magic   = {0.2, 0.6, 1.0},
        Disease = {0.6, 0.4, 0.0},
        Poison  = {0.0, 0.6, 0.0},
        Curse   = {0.6, 0.0, 1.0},
    }

    -- 中文键名 debuff 时长表（秒），提取自 FocusFrame SpellGlobals.lua
    -- 只收"会出现在友方玩家身上"的减益/控制；连击点技能取最大值
    local ZH_DEBUFF_DURATIONS = {
        -- 通用/工程/杂项
        ["逃跑"] = 10, ["撒网器"] = 10, ["新近包扎"] = 60,
        ["闪光雷"] = 10, ["瑟银手榴弹"] = 3, ["铁皮手雷"] = 3,
        ["催眠术"] = 12, ["无畏冲锋"] = 12,
        -- 德鲁伊
        ["纠缠根须"] = 12, ["休眠"] = 20, ["月火术"] = 12, ["虫群"] = 12,
        ["挫志咆哮"] = 30, ["野性冲锋效果"] = 4, ["低吼"] = 3,
        ["血袭"] = 2, ["扫击"] = 9, ["撕扯"] = 12,
        -- 猎人
        ["震荡射击"] = 4, ["强化震荡射击"] = 3, ["反击"] = 5, ["胁迫"] = 3,
        ["献祭陷阱效果"] = 15, ["冰冻陷阱效果"] = 20, ["驱散射击"] = 4,
        ["恐吓野兽"] = 10, ["毒蝎钉刺"] = 20, ["毒蛇钉刺"] = 15,
        ["蝰蛇钉刺"] = 8, ["翼龙钉刺"] = 12, ["摔绊"] = 10, ["强化摔绊"] = 5,
        -- 法师
        ["冲击波"] = 6, ["冲击"] = 2, ["法术反制 - 沉默"] = 4,
        ["冰锥术"] = 10, ["冰冻"] = 7, ["霜寒刺骨"] = 5, ["冰霜新星"] = 8,
        ["寒冰箭"] = 10, ["火球术"] = 8, ["炎爆术"] = 12, ["深冬之寒"] = 15,
        ["变形术"] = 12, ["变形术：猪"] = 12, ["变形术：龟"] = 12,
        -- 圣骑士
        ["制裁之锤"] = 5, ["忏悔"] = 6, ["昏迷"] = 2, ["辩护"] = 10,
        ["十字军审判"] = 10, ["公正审判"] = 10, ["圣光审判"] = 10, ["智慧审判"] = 10,
        -- 牧师
        ["昏厥"] = 3, ["噬灵瘟疫"] = 24, ["精神鞭笞"] = 3, ["心灵尖啸"] = 8,
        ["暗影易伤"] = 15, ["暗言术：痛"] = 24, ["沉默"] = 5, ["虚弱灵魂"] = 15,
        -- 盗贼
        ["致盲"] = 10, ["偷袭"] = 4, ["致残毒药"] = 12, ["致命毒药 V"] = 12,
        ["破甲"] = 30, ["绞喉"] = 18, ["鬼魅攻击"] = 7, ["凿击"] = 5,
        ["出血"] = 15, ["脚踢 - 沉默"] = 2, ["麻痹毒药 III"] = 14,
        ["还击"] = 6, ["闷棍"] = 11, ["肾击"] = 6, ["致伤毒药 IV"] = 15,
        ["割裂"] = 16,
        -- 萨满
        ["地缚术"] = 5, ["烈焰震击"] = 12, ["冰霜震击"] = 8,
        -- 术士
        ["腐蚀术"] = 18, ["痛苦诅咒"] = 24, ["疲劳诅咒"] = 30, ["语言诅咒"] = 30,
        ["死亡缠绕"] = 3, ["吸取生命"] = 5, ["吸取法力"] = 5, ["吸取灵魂"] = 15,
        ["恐惧术"] = 15, ["献祭"] = 15, ["诱惑"] = 10, ["暗影灼烧"] = 5,
        -- 战士
        ["挑战怒吼"] = 6, ["冲锋"] = 1, ["震荡猛击"] = 5, ["重伤"] = 12,
        ["挫志怒吼"] = 30, ["缴械"] = 8, ["断筋"] = 15, ["强化断筋"] = 5,
        ["拦截昏迷"] = 3, ["破胆怒吼"] = 8, ["锤击昏迷效果"] = 3,
        ["致死打击"] = 10, ["撕裂"] = 21, ["反击风暴"] = 15,
        ["盾击 - 沉默"] = 3, ["雷霆一击"] = 30,
    }

    -- ═══ B. 状态 ═══
    -- guid：SuperWoW 身份主键（团队序号平移/同名免疫）；name：显示 + 降级匹配；
    -- token：最近解析出的真实 unit token（头像/tooltip 优先用它）
    local state = { guid = nil, name = nil, token = nil }
    local ui = {}               -- 所有子件引用收进单表（控 upvalue 数量）
    local debuffTimers = {}     -- [debuff名] = {start, duration}
    local slotCache = {}        -- [槽位i] = {tex, stacks, name}：贴图/层数没变不重刮名
    local curUnit = nil         -- 本 tick 解析出的查询 unit（token 或 GUID）
    local scanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("dfui_focus")

    local function IsGuidStr(u)
        return u and string.find(u, "^0x")
    end

    local function SameIdentity(t)
        if state.guid then
            return DFUI_Libs.libunitscan:Guid(t)==state.guid
        end
        if state.pet then return t=="pet" and UnitName(t)==state.name end
        return (not UnitIsPlayer or UnitIsPlayer(t)) and UnitName(t) == state.name
    end

    -- Guid 已核对 UnitExists。原版没有 GUID，仍需单独检查单位是否存在。
    local function matchesLive(t)
        return (state.guid or UnitExists(t)) and SameIdentity(t)
    end

    local extraUnits={"player","target","mouseover","pet"}
    local function ResolveUnit()
        local t = state.token
        if t and matchesLive(t) then return t end
        for i = 1, 4 do
            t = "party" .. i
            if matchesLive(t) then state.token = t; return t end
        end
        local n = GetNumRaidMembers()
        for i = 1, n do
            t = "raid" .. i
            if matchesLive(t) then state.token = t; return t end
        end
        for _, extra in ipairs(extraUnits) do
            if matchesLive(extra) then state.token = extra; return extra end
        end
        state.token = nil
        if state.guid and UnitExists(state.guid) then return state.guid end
        return nil
    end

    -- ═══ C. 框体构建（幂等，模块体=ADDON_LOADED 时建，绝不进 PEW） ═══
    local focusFrame = _G["DFUIFocusFrame"] or CreateFrame("Button", "DFUIFocusFrame", UIParent)

    if not focusFrame._dfFocusInit then
        focusFrame._dfFocusInit = true
        focusFrame:SetWidth(128)
        focusFrame:SetHeight(82)

        -- 边框/头像/文字载体，抬 2 级让金属边压住血蓝条两端（仿 mini 队友框层序）
        local art = CreateFrame("Frame", nil, focusFrame)
        art:SetWidth(128)
        art:SetHeight(64)
        art:SetPoint("TOP", focusFrame, "TOP", 0, 0)
        art:SetFrameLevel(focusFrame:GetFrameLevel() + 2)
        focusFrame._dfArt = art

        local border = art:CreateTexture(nil, "OVERLAY")
        border:SetTexture(path .. "pet")
        border:SetDrawLayer("BORDER", 1)
        border:SetPoint("CENTER", art, 0, 0)
        border:SetWidth(128)
        border:SetHeight(64)
        focusFrame._dfBorder = border

        local portrait = art:CreateTexture(nil, "BACKGROUND")
        portrait:SetWidth(35)
        portrait:SetHeight(35)
        portrait:SetDrawLayer("BACKGROUND", 1)
        portrait:SetPoint("CENTER", art, -40, 8.25)
        focusFrame._dfPortrait = portrait

        local nameText = art:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(nameText, "barName", nil, nil, DFUI.Typography.mini.name)
        -- 头像止于 x=42；名字、等级和关闭按钮分别占 43–85、87–103、106–126。
        nameText:SetPoint("LEFT", art, "LEFT", 43, 23)
        nameText:SetWidth(42)
        nameText:SetHeight(13)
        nameText:SetJustifyH("LEFT")
        focusFrame._dfName = nameText

        local levelText = art:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(levelText, "barName", nil, nil, DFUI.Typography.small)
        levelText:SetPoint("RIGHT", art, "RIGHT", -25, 23)
        levelText:SetWidth(16)
        levelText:SetJustifyH("RIGHT")
        focusFrame._dfLevel = levelText

        local hpBar = CreateStatusBar(focusFrame, 69, 18)
        hpBar:SetPoint("CENTER", art, "CENTER", 15, 10)
        hpBar:SetFrameLevel(focusFrame:GetFrameLevel() + 1)
        hpBar:SetTextures(path .. "healthDF2.tga")
        hpBar:SetFillColor(0, 1, 0)
        hpBar.max = 100
        focusFrame._dfHpBar = hpBar
        DFUI.predictBars.focus = hpBar

        local hpBg = hpBar:CreateTexture(nil, "BACKGROUND")
        hpBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        hpBg:SetVertexColor(0, 0, 0, 0.3)
        hpBg:SetAllPoints()

        local mpBar = CreateStatusBar(focusFrame, 69, 7)
        mpBar:SetPoint("CENTER", art, "CENTER", 15, 0.5)
        mpBar:SetFrameLevel(focusFrame:GetFrameLevel() + 1)
        mpBar:SetTextures(path .. "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp")
        mpBar:SetFillColor(0, 0, 1)
        mpBar.max = 100
        focusFrame._dfMpBar = mpBar

        local mpBg = mpBar:CreateTexture(nil, "BACKGROUND")
        mpBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        mpBg:SetVertexColor(0, 0, 0, 0.3)
        mpBg:SetAllPoints()

        local hpText = hpBar:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(hpText, "barValue", nil, nil, DFUI.Typography.mini.health)
        hpText:SetPoint("CENTER", 0, 0)
        focusFrame._dfHpText = hpText

        local offlineBg = focusFrame:CreateTexture(nil, "BACKGROUND")
        offlineBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        offlineBg:SetVertexColor(0, 0, 0, 0.5)
        offlineBg:SetPoint("CENTER", art, "CENTER", 15, 5.25)
        offlineBg:SetWidth(69)
        offlineBg:SetHeight(25)
        offlineBg:Hide()
        focusFrame._dfOfflineBg = offlineBg

        local offlineText = focusFrame:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(offlineText, "barValue", nil, nil, DFUI.Typography.small)
        offlineText:SetPoint("CENTER", art, "CENTER", 15, 5.25)
        offlineText:SetTextColor(.8, .8, .8)
        offlineText:SetText(FRIENDS_LIST_OFFLINE or (GetLocale() == "zhCN" and "离线" or "Offline"))
        offlineText:Hide()
        focusFrame._dfOfflineText = offlineText

        -- 取消焦点：系统模板红圆 X，抬高 level 防被 art 盖住
        local closeBtn = CreateFrame("Button", nil, focusFrame, "UIPanelCloseButton")
        closeBtn:SetWidth(20)
        closeBtn:SetHeight(20)
        closeBtn:SetPoint("TOPRIGHT", art, "TOPRIGHT", -2, -1)
        closeBtn:SetFrameLevel(focusFrame:GetFrameLevel() + 5)
        focusFrame._dfCloseBtn = closeBtn

        -- debuff 行：8 个图标，结构同 auras.lua CreateAuraButton 精简版
        focusFrame._dfDebuffs = {}
        for i = 1, 8 do
            local btn = CreateFrame("Button", nil, focusFrame)
            btn:SetWidth(16)
            btn:SetHeight(16)
            btn.icon = btn:CreateTexture(nil, "ARTWORK")
            btn.icon:SetAllPoints(btn)
            btn.border = btn:CreateTexture(nil, "OVERLAY")
            DFUI.StyleDebuffBorder(btn.border, btn)
            btn.timer = btn:CreateFontString(nil, "OVERLAY")
            DFUI.Typography.Apply(btn.timer, "stack")
            btn.timer:SetPoint("BOTTOM", btn, "BOTTOM", 0, 0)
            btn.timer:Hide()
            -- 层数抬独立子帧：1.12 同帧同层 FontString 绘制顺序无保证
            local countFrame = CreateFrame("Frame", nil, btn)
            countFrame:SetAllPoints(btn)
            countFrame:SetFrameLevel(btn:GetFrameLevel() + 2)
            btn.count = countFrame:CreateFontString(nil, "OVERLAY")
            DFUI.Typography.Apply(btn.count, "stack")
            btn.count:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
            btn.count:Hide()
            btn.debuffIndex = i
            btn:Hide()
            focusFrame._dfDebuffs[i] = btn
        end
    end

    -- reload 后子件引用从守护字段取回（frame 跨 reload 残留铁律）
    ui.art        = focusFrame._dfArt
    ui.border     = focusFrame._dfBorder
    ui.portrait   = focusFrame._dfPortrait
    ui.name       = focusFrame._dfName
    ui.level      = focusFrame._dfLevel
    ui.hpBar      = focusFrame._dfHpBar
    ui.mpBar      = focusFrame._dfMpBar
    ui.hpText     = focusFrame._dfHpText
    ui.offlineBg  = focusFrame._dfOfflineBg
    ui.offlineTxt = focusFrame._dfOfflineText
    ui.closeBtn   = focusFrame._dfCloseBtn
    ui.debuffs    = focusFrame._dfDebuffs

    local hud={scale=1,x=0,y=0}
    local function ApplyDebuffLayout(size)
        size = (size or 16)*hud.scale
        local k=DFUI:UIParentToFrameScale(focusFrame)
        local per,gap=hud.per or 8,hud.gap or 2
        for i = 1, 8 do
            local btn = ui.debuffs[i]
            btn:SetWidth(size)
            btn:SetHeight(size)
            btn:ClearAllPoints()
            if i == 1 then
                btn:SetPoint("TOPLEFT", ui.art, "BOTTOMLEFT", 44+hud.x*k, 12+hud.y*k)
            elseif math.mod(i-1,per)==0 then
                btn:SetPoint("TOPLEFT",ui.debuffs[i-per],"BOTTOMLEFT",0,-gap)
            else
                btn:SetPoint("LEFT", ui.debuffs[i - 1], "RIGHT", gap, 0)
            end
        end
        focusFrame:SetHeight(64 + size/hud.scale + 2)
    end

    local function hideDebuff(btn)
        btn.timer:Hide()
        btn.count:Hide()
        btn:Hide()
    end
    local function InvalidateNames()
        -- A fresh tooltip can identify the same icon. Keep the observed
        -- time unless the slot changes or a different name is confirmed.
        for _,cache in pairs(slotCache) do cache.dirty=true end
    end
    local function HideAllDebuffs()
        if next(debuffTimers) then debuffTimers={} end
        if next(slotCache) then slotCache={} end
        for i = 1, 8 do hideDebuff(ui.debuffs[i]) end
    end

    -- ═══ D. 公共 API（挂 DFUI 表，为将来 /castfocus、焦点读条留口） ═══
    DFUI.Focus = DFUI.Focus or {}

    function DFUI.Focus:HasFocus()
        return state.name ~= nil
    end

    -- 返回 (token, guid, name)：token 可能为 nil（失联），guid 仅 SuperWoW 下有
    function DFUI.Focus:GetFocus()
        return state.token, state.guid, state.name
    end

    function DFUI.Focus:PredictionUnit()
        if curUnit and state.name and matchesLive(curUnit) then return curUnit end
    end

    local function ResetPrediction()
        DFUI.predictFocus = nil
        if ui.hpBar.predict then ui.hpBar:SetPrediction(0) end
    end

    -- 同名队友与更换队伍位置都需要换图。GUID 只用于识别，不传给头像 API。
    local function ResetPortrait()
        state.portraitUnit, state.portraitID = nil, nil
        ui.portrait:Hide()
        ui.portrait:SetTexture(nil)
    end

    local function PaintPortrait(unit)
        if DFUI.hudParts and DFUI.hudParts:ClassIcon("DFUIFocusFrame",false) and UnitIsPlayer(unit) then
            local _,class=UnitClass(unit)
            local uv=DFUI.PortraitCoords and DFUI.PortraitCoords[class]
            if uv then
                ui.portrait:SetTexture(DFUI:GetInfoOrCons("tex").."ui\\UI-Classes-Circles.tga")
                ui.portrait:SetTexCoord(unpack(uv))
                return
            end
        end
        ui.portrait:SetTexCoord(0,1,0,1)
        SetPortraitTexture(ui.portrait,unit)
    end
    DFUI.refreshHudFocus=function()
        local unit=focusFrame._dfPreview and "player" or state.portraitUnit
        if unit then PaintPortrait(unit) end
    end
    local function RefreshPortrait(unit)
        if not unit or IsGuidStr(unit) then return end
        local id = state.guid or state.name
        if state.portraitUnit == unit and state.portraitID == id then return end
        PaintPortrait(unit)
        ui.portrait:Show()
        state.portraitUnit, state.portraitID = unit, id
    end

    local Refresh
    local events={"UNIT_PORTRAIT_UPDATE","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS","UNIT_AURA","PLAYER_TARGET_CHANGED",
        "PLAYER_AURAS_CHANGED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST",
        "PARTY_MEMBER_ENABLE","PARTY_MEMBER_DISABLE",
        "UPDATE_MOUSEOVER_UNIT","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_PET"}

    function DFUI.Focus:SetFocusUnit(unit)
        if not unit then return end
        local exists,guid=DFUI_Libs.libunitscan.UnitExists(unit)
        local name=exists and UnitName(unit)
        if not name or name=="" or name==UNKNOWN or name==UNKNOWNOBJECT then return end
        -- A same-name creature is not a reliable substitute for a lost GUID.
        if UnitIsPlayer and not UnitIsPlayer(unit) and unit~="pet" then
            if not (SUPERWOW_VERSION and guid) then
                DEFAULT_CHAT_FRAME:AddMessage("DFUI  无法可靠识别此单位，未更改焦点。")
                return
            end
        end
        ResetPrediction()
        ResetPortrait()
        -- Do not restart observed timers when reselecting a verified unit.
        -- Stock pet slots can be reused even by a namesake.
        local same=state.name==name and ((state.guid and state.guid==guid)
            or (not state.guid and not state.pet and UnitIsPlayer and UnitIsPlayer(unit)
                and curUnit and UnitExists(curUnit) and UnitIsUnit(curUnit,unit) and SameIdentity(curUnit)))
        if not same then HideAllDebuffs() end
        if not state.name then
            for _,e in ipairs(events) do focusFrame:RegisterEvent(e) end
        end
        state.pet = unit=="pet"
        state.binding=(state.binding or 0)+1
        state.name = name
        state.token = unit
        state.guid = SUPERWOW_VERSION and guid or nil
        curUnit = nil
        focusFrame._dfTick = GetTime()+.2
        focusFrame._dfColdTick = 0  -- 强制下个 tick 立即跑冷档
        focusFrame._dfPreview = nil
        focusFrame:SetAlpha(1)
        -- A click resolves the new identity immediately. Bind the visible
        -- name, health and predictions before accepting that first click.
        Refresh()
        focusFrame:Show()
    end

    function DFUI.Focus:ClearFocus()
        for _,e in ipairs(events) do focusFrame:UnregisterEvent(e) end
        state.deathHP=nil
        ResetPrediction()
        ResetPortrait()
        HideAllDebuffs()
        state.guid, state.name, state.token = nil, nil, nil
        curUnit = nil
        focusFrame:Hide()
    end

    ui.closeBtn:SetScript("OnClick", function()
        DFUI.Focus:ClearFocus()
    end)

    -- Rendering uses cached units. A click must resolve the saved identity again,
    -- including after a roster shuffle and before the next 0.2 s update.
    local function targetFocus()
        if not state.name then return end
        local unit=ResolveUnit()
        if unit and SameIdentity(unit) then
            TargetUnit(unit)
        elseif DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("DFUI  找不到原焦点，未切换目标。")
        end
    end
    local function clearFocus() DFUI.Focus:ClearFocus() end
    _G.SLASH_DFFOCUS1="/dffocus"
    _G.SLASH_DFTARGETFOCUS1="/dftargetfocus"
    _G.SLASH_DFCLEARFOCUS1="/dfclearfocus"
    SlashCmdList.DFFOCUS=function() DFUI.Focus:SetFocusUnit("target") end
    SlashCmdList.DFTARGETFOCUS=targetFocus
    SlashCmdList.DFCLEARFOCUS=clearFocus
    local menu
    focusFrame:RegisterForClicks("LeftButtonUp","RightButtonUp")
    focusFrame:SetScript("OnClick", function()
        if not state.name then return end
        if arg1~="RightButton" then return targetFocus() end
        if not menu then
            menu=CreateFrame("Frame","DFUIFocusMenu",UIParent,"UIDropDownMenuTemplate")
            menu.displayMode="MENU"
            menu.initialize=function()
                local binding=state.binding
                local function action(title,fn)
                    UIDropDownMenu_AddButton({text=title,notCheckable=1,func=function()
                        if state.name and binding==state.binding then fn() end
                    end})
                end
                action("选中焦点",targetFocus)
                action("取消焦点",clearFocus)
            end
        end
        ToggleDropDownMenu(1,nil,menu,"cursor")
    end)
    DFUI.GuardPanelPress(focusFrame,function() return state.name,state.binding end)

    local function SetFocusName(name)
        local displayed = DFUI.TruncateToWidth(name, ui.name:GetWidth(), ui.name)
        ui.name:SetText(displayed)
        focusFrame.fullName = displayed ~= name and name or nil
    end
    focusFrame:SetScript("OnEnter", function()
        if not focusFrame.fullName then return end
        GameTooltip:SetOwner(focusFrame, "ANCHOR_RIGHT")
        GameTooltip:SetText(focusFrame.fullName, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    focusFrame:SetScript("OnLeave", function()
        if GameTooltip:IsOwned(focusFrame) then GameTooltip:Hide() end
    end)

    -- debuff tooltip
    for i = 1, 8 do
        local btn = ui.debuffs[i]
        btn:SetScript("OnEnter", function()
            if not curUnit or not UnitExists(curUnit) or not SameIdentity(curUnit) then return end
            GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
            GameTooltip:SetUnitDebuff(curUnit, this.debuffIndex)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    -- ═══ E. 渲染 ═══
    local function FormatTimer(tl)
        return DFUI.Typography.AuraTime(tl, "White + Red", true)
    end

    local function UpdateDebuffRow(unit)
        if not DFUI:GetTempDB("Focus", "focusShowDebuffs") then
            HideAllDebuffs()
            return
        end
        local now = GetTime()
        local seen = {}
        for i = 1, 8 do
            local texture, stacks, dtype = UnitDebuff(unit, i)
            local btn = ui.debuffs[i]
            if texture then
                btn.icon:SetTexture(texture)
                local c = DEBUFF_COLORS[dtype] or DEBUFF_COLORS.none
                btn.border:SetVertexColor(c[1], c[2], c[3])
                local size = btn:GetWidth()
                local ts, cs = DFUI.DebuffSizes(size, DFUI.Typography.small, DFUI.Typography.small, stacks and stacks > 1)
                if stacks and stacks > 1 then
                    DFUI.Typography.CombatFont(btn.count, DFUI.Typography.face, cs)
                    btn.count:SetText(stacks)
                    btn.count:Show()
                else
                    btn.count:Hide()
                end
                -- A missing tooltip may recover without another aura event.
                -- Retry on the regular tick for one second, never re-date it.
                local cache = slotCache[i]
                if not cache or cache.tex ~= texture or cache.stacks ~= stacks then
                    cache = { tex = texture, stacks = stacks, firstSeen = now }
                    slotCache[i] = cache
                end
                if cache.dirty or (not cache.name and now<=(cache.retryUntil or cache.firstSeen+1)) then
                    cache.dirty=nil
                    local dname = nil
                    if scanner then
                        scanner:SetUnitDebuff(unit, i)
                        dname = scanner:GetLine(1)
                    end
                    if dname=="" or dname==UNKNOWN or dname==UNKNOWNOBJECT then dname=nil end
                    if dname then
                        if cache.known and dname~=cache.known then cache.firstSeen=now end
                        cache.known,cache.retryUntil=dname,nil
                    elseif cache.name then
                        cache.retryUntil=now+1
                    end
                    local dur = ZH_DEBUFF_DURATIONS[dname]
                    if dname and not dur and DFUI_Libs.libdebuff then
                        local known = DFUI_Libs.libdebuff:GetDuration(dname, nil, true)
                        if known and known > 0 then dur = known end
                    end
                    cache.name,cache.duration = dname,dur
                end
                -- 身份不变时沿用首次观测。到期后不能仅凭图标还在就重开一轮倒计时。
                local dname = cache.name
                if dname and dname ~= "" then
                    seen[dname] = true
                    local dur = cache.duration
                    if dur then
                        local rec = debuffTimers[dname]
                        if not rec then
                            rec = { start = cache.firstSeen, duration = dur }
                            debuffTimers[dname] = rec
                        end
                        cache.firstSeen=rec.start
                        local tl = rec.start + rec.duration - now
                        if tl>0 then
                            local value, fitted = DFUI.FitDebuffText(btn.timer, FormatTimer(tl), size, DFUI.Typography.face, ts, "OUTLINE")
                            DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, fitted)
                            btn.timer:SetText(value)
                            btn.timer:Show()
                        else btn.timer:Hide() end
                    else
                        btn.timer:Hide()
                    end
                else
                    btn.timer:Hide()
                end
                if i<=(hud.limit or 8) then btn:Show() else btn:Hide() end
            else
                slotCache[i] = nil
                hideDebuff(btn)
            end
        end
        -- 消失的 debuff 清计时，重新中招时从头起算
        for dname in pairs(debuffTimers) do
            if not seen[dname] then debuffTimers[dname] = nil end
        end
    end

    -- 冷档：名字/等级/职业色/头像（队友冷字段几乎不变，~3s 一刷）
    local function RenderCold(unit)
        local name = UnitName(unit) or state.name or ""
        SetFocusName(name)
        local lvl = UnitLevel(unit)
        ui.level:SetText((lvl and lvl > 0) and lvl or "")
        local _, classEng = UnitClass(unit)
        local cc = DFUI:GetClassColor(classEng)
        if cc and UnitIsPlayer(unit) then
            ui.hpBar:SetFillColor(cc.r, cc.g, cc.b)
        else
            ui.hpBar:SetFillColor(0, 1, 0)
        end
        RefreshPortrait(unit)
    end

    local function RenderLive(unit,healthOnly)
        focusFrame:SetAlpha(1)
        if UnitIsConnected(unit) or IsGuidStr(unit) then
            ui.offlineBg:Hide()
            ui.offlineTxt:Hide()
            ui.hpBar:Show()
            local maxHp = UnitHealthMax(unit) or 0
            local hp = UnitHealth(unit) or 0
            ui.hpBar.max = maxHp > 0 and maxHp or 1
            if DFUI_Libs.libunitscan.PendingDeath(state,unit) or UnitIsDead(unit) or UnitIsGhost(unit) then
                ResetPrediction()
                HideAllDebuffs()
                state.resetHealth=true
                healthOnly=true
                ui.hpBar:SetValue(0, true)
                ui.hpText:SetText(DFUI.L("死亡"))
            else
                ui.hpBar:SetValue(hp,state.resetHealth)
                if state.resetHealth then
                    healthOnly=nil
                    if DFUI.RefreshPrediction then DFUI.RefreshPrediction("focus") end
                end
                state.resetHealth=nil
                local pct = maxHp > 0 and math.floor(hp / maxHp * 100) or 0
                ui.hpText:SetText(pct .. "%")
            end
            ui.hpText:Show()
            local maxMp = UnitManaMax(unit) or 0
            if maxMp > 0 then
                local r, g, b = GetPowerColor(UnitPowerType(unit))
                ui.mpBar:SetFillColor(r, g, b)
                ui.mpBar.max = maxMp
                ui.mpBar:SetValue(UnitMana(unit) or 0)
                ui.mpBar:Show()
            else
                ui.mpBar:Hide()
            end
        else
            -- 离线：同 mini 队友框范式
            ResetPrediction()
            state.resetHealth=true
            ui.hpBar:Hide()
            ui.mpBar:Hide()
            ui.hpText:Hide()
            ui.offlineBg:Show()
            ui.offlineTxt:Show()
            HideAllDebuffs()
            return
        end
        if not healthOnly then UpdateDebuffRow(unit) end
    end

    -- 陈旧态：解析不到单位（跑远/退组），灰条降透明度，等玩家自己点 x
    local function RenderStale()
        focusFrame:SetAlpha(0.6)
        ui.offlineBg:Hide()
        ui.offlineTxt:Hide()
        ui.hpBar:Show()
        ui.hpBar:SetFillColor(0.5, 0.5, 0.5)
        ui.hpBar.max = 1
        ui.hpBar:SetValue(1, true)
        ui.hpText:SetText("?")
        ui.hpText:Show()
        ui.mpBar:Hide()
        HideAllDebuffs()
    end

    Refresh=function(healthOnly)
        local unit = ResolveUnit()
        if unit then
            if unit~=curUnit then
                InvalidateNames()
                state.resetHealth=true
                healthOnly=nil
            end
            if unit ~= curUnit or (focusFrame._dfColdTick or 0) <= GetTime() then
                focusFrame._dfColdTick = GetTime() + 3
                RenderCold(unit)
            end
            curUnit = unit
            DFUI.predictFocus = unit
            RenderLive(unit,healthOnly)
        else
            curUnit = nil
            RenderStale()
            ResetPrediction()
        end
    end
    focusFrame:SetScript("OnEvent",function()
        if not state.name or not focusFrame:IsShown() then return end
        if event=="PLAYER_AURAS_CHANGED" or DFUI_Libs.libunitscan.PlayerLife(state,event) then
            if not SameIdentity("player") then return end
            if event=="PLAYER_AURAS_CHANGED" then InvalidateNames() end
            Refresh()
            return
        end
        if event=="UNIT_PET" and state.pet and not state.guid then
            if arg1 and arg1~="player" and arg1~="pet" and not UnitIsUnit(arg1,"player") then return end
            -- A stock pet slot can change to a namesake in one event.
            state.binding=state.binding+1
            curUnit=nil
            ResetPrediction()
            ResetPortrait()
            HideAllDebuffs()
        end
        if event=="UNIT_PORTRAIT_UPDATE" then
            if arg1 and arg1==state.token and UnitExists(arg1) and SameIdentity(arg1) then
                state.portraitUnit=nil
                RefreshPortrait(arg1)
            end
            return
        end
        if event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_FLAGS" or event=="UNIT_AURA" then
            if arg1 and arg1~=state.token and arg1~=curUnit and not (curUnit and UnitIsUnit(curUnit,arg1)) then return end
            if event=="UNIT_AURA" then InvalidateNames() end
            Refresh(event~="UNIT_AURA")
            return
        end
        if event=="PLAYER_TARGET_CHANGED" and state.token and state.token~="target" then return end
        if event=="UPDATE_MOUSEOVER_UNIT" and state.token and state.token~="mouseover" then return end
        if event=="PLAYER_ENTERING_WORLD" then HideAllDebuffs() end
        Refresh()
    end)
    focusFrame:SetScript("OnUpdate", function()
        if not state.name or (this._dfTick or 0)>GetTime() then return end
        this._dfTick=GetTime()+.2
        Refresh()
    end)

    -- ═══ F. 右键菜单注入（pfUI chat/gm/loot.lua 范式） ═══
    local function MenuHas(menu, val)
        for i = 1, table.getn(menu) do
            if menu[i] == val then return true end
        end
        return false
    end

    local function InsertBeforeCancel(menu, val)
        if MenuHas(menu, val) then return end
        for i = 1, table.getn(menu) do
            if menu[i] == "CANCEL" then
                table.insert(menu, i, val)
                return
            end
        end
        table.insert(menu, val)
    end

    UnitPopupButtons["DFUI_SET_FOCUS"]   = { text = "设置焦点", dist = 0 }
    UnitPopupButtons["DFUI_CLEAR_FOCUS"] = { text = "取消焦点", dist = 0 }

    for _,kind in ipairs({"PARTY","RAID","PLAYER","SELF"}) do
        local list=UnitPopupMenus and UnitPopupMenus[kind]
        if list then
            InsertBeforeCancel(list,"DFUI_SET_FOCUS")
            InsertBeforeCancel(list,"DFUI_CLEAR_FOCUS")
        end
    end

    -- 点击处理（DFUI 版 hooksecurefunc 默认新先旧后，append=true 才是原函数先跑）
    hooksecurefunc("UnitPopup_OnClick", function()
        local value = this and this.value
        if value ~= "DFUI_SET_FOCUS" and value ~= "DFUI_CLEAR_FOCUS" then return end
        if value == "DFUI_CLEAR_FOCUS" then
            DFUI.Focus:ClearFocus()
            return
        end
        local dropdown = _G[UIDROPDOWNMENU_INIT_MENU]
        if not dropdown then return end
        local unit = dropdown.unit
        if (not unit or not UnitExists(unit)) and dropdown.name then
            -- 名册路径兜底：只有 name 时按名反查 raid token
            for i = 1, GetNumRaidMembers() do
                if UnitName("raid" .. i) == dropdown.name then
                    unit = "raid" .. i
                    break
                end
            end
        end
        if unit and UnitExists(unit) and (not dropdown.name or dropdown.name==UnitName(unit)) then
            DFUI.Focus:SetFocusUnit(unit)
        end
    end, true)

    -- "取消焦点"只在已设焦点时显示（原 HideButtons 会重置为显示，必须 append 在其后跑）
    hooksecurefunc("UnitPopup_HideButtons", function()
        if DFUI.Focus:HasFocus() then return end
        local dropdown = _G[UIDROPDOWNMENU_INIT_MENU]
        if not dropdown or not dropdown.which then return end
        local menu = UnitPopupMenus[dropdown.which]
        local shown=UnitPopupShown and UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL]
        if type(shown)~="table" then shown=UnitPopupShown end
        if not menu or not shown then return end
        for index = 1, table.getn(menu) do
            if menu[index] == "DFUI_CLEAR_FOCUS" then
                shown[index] = 0
            end
        end
    end, true)

    -- ═══ G. 布局模式预览（frames.lua Ctrl+Shift+Alt 钩子） ═══
    function DFUI.ShowFocusPreview()
        if state.name then return end  -- 有真焦点本来就显示
        focusFrame._dfPreview = true
        PaintPortrait("player")
        ui.portrait:Show()
        HideAllDebuffs()
        SetFocusName("焦点预览")
        ui.level:SetText("60")
        ui.hpBar:SetFillColor(0, 1, 0)
        ui.hpBar.max = 1
        ui.hpBar:SetValue(1, true)
        ui.hpText:SetText("100%")
        ui.hpText:Show()
        ui.mpBar:SetFillColor(0, 0, 1)
        ui.mpBar.max = 1
        ui.mpBar:SetValue(1, true)
        ui.mpBar:Show()
        ui.offlineBg:Hide()
        ui.offlineTxt:Hide()
        focusFrame:SetAlpha(1)
        focusFrame:Show()
    end

    function DFUI.HideFocusPreview()
        if focusFrame._dfPreview then
            focusFrame._dfPreview = nil
            if not state.name then
                ResetPortrait()
                focusFrame:Hide()
            end
        end
    end

    -- ═══ H. 初始化 + callbacks ═══
    focusFrame:SetScale(DFUI:GetTempDB("Focus", "focusFrameScale") or 1)
    if not DFUI_FRAMEPOS or not DFUI_FRAMEPOS["DFUIFocusFrame"] then
        -- Legacy profiles without anchors use LEFT +10 for the 120-wide party
        -- column. Leave it room at 150% and keep the offset in UIParent units.
        DFUI:ApplyFramePos(focusFrame,{point="LEFT",ox=210,oy=60})
    end
    ApplyDebuffLayout(DFUI:GetTempDB("Focus", "focusDebuffSize"))
    focusFrame:Hide()

    local callbacks = {}

    callbacks.focusFrameScale = function(value)
        DFUI:ScaleFrame(focusFrame, value)
    end

    callbacks.focusShowDebuffs = function(value)
        if not value then HideAllDebuffs() end
    end

    callbacks.focusDebuffSize = function(value)
        ApplyDebuffLayout(value)
    end

    DFUI:NewCallbacks("Focus", callbacks)
    if DFUI.hudParts then
        local function baseSize() return DFUI:GetTempDB("Focus","focusDebuffSize") or 16 end
        local function grid(v)
            local k=DFUI:UIParentToFrameScale(focusFrame)
            local n=0
            for i,btn in ipairs(ui.debuffs) do if btn:IsVisible() then n=i end end
            return n>0 and n or math.min(5,v.limit or 8),v.per or 8,baseSize()*v.scale/k,(v.gap or 2)/k
        end
        DFUI.hudParts:Bind({id="FocusDebuffs",short="减益",title=DFUI.L("焦点框体").." · "..DFUI.L("减益"),category=4,parent="DFUIFocusFrame",
            page="Focus.focusShowDebuffs",settings="Focus.focusShowDebuffs",
            fields={{"gap","图标间距",2,0,24},{"per","每行图标数",8,1,8},{"limit","显示上限",8,1,8}},
            texture="Interface\\Icons\\Spell_Shadow_ShadowWordPain",grid=grid,
            icons=function(a,get,z) return get("limit"),get("per"),baseSize()*z,get("gap") end,
            live=function() return ui.debuffs[1]:IsVisible() end,
            apply=function(x,y,s,v)
                hud=v
                ApplyDebuffLayout(baseSize())
                if focusFrame:IsVisible() then
                    local unit=ResolveUnit()
                    if unit then UpdateDebuffRow(unit) end
                end
            end,
            rect=function(v,selected,a)
                return DFUI.hudParts:GridRect(a,v,ui.debuffs[1],"TOPLEFT","TOPLEFT",0,0)
            end})
    end
end)
