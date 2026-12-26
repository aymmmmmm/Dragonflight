setfenv(1, DFUI:GetEnv())

local N=DFUI.Tweaks
local bothRaidFrames="ShaguTweaks-extras + NotGrid"
-- Raid indicators are components of a single roster, never independent owners.
-- Store the same source for the whole group so migration, diagnostics and hooks agree.
function N:CheckRaidOwner()
    local title=self:Title(self.sources[50])
    local shagu=title and (type(ShaguTweaks_config)~="table" or ShaguTweaks_config[title]~=0)
    -- AceAddon creates the container and raid buttons in OnInitialize, before PLAYER_LOGIN.
    local grid=type(NotGrid)=="table" and NotGrid.Container and type(NotGrid.UnitFrames)=="table"
        and NotGrid.UnitFrames.raid1 and (type(NotGrid.IsActive)~="function" or NotGrid:IsActive())
    local owner
    if shagu and grid then owner=bothRaidFrames
    elseif shagu then owner="ShaguTweaks-extras"
    elseif grid then owner="NotGrid" end
    for id=50,59 do self.external[id]=owner end
end

function N:RaidOwner()
    local owner=self.external[50]
    return owner,owner==bothRaidFrames
end

-- Read-only conflict guard. A saved delegation flag cannot select an implementation.
function N:CheckOwners()
    self.external={}
    self:CheckRaidOwner()
    if not ShaguTweaks then return end
    for id,src in ipairs(self.sources) do
        if src[3]~="Raid" and not src[5] and id~=2 and id~=20 and id~=49 then
            local title=self:Title(src)
            if title then
                if type(ShaguTweaks_config)~="table" or ShaguTweaks_config[title]~=0 then
                    self.external[id]=true
                end
            elseif (id<=35 or IsAddOnLoaded("ShaguTweaks-extras")) and id~=33 and id~=34 then
                self.external[id]=true
            end
        end
    end
end

local compat=CreateFrame("Frame")
compat:RegisterEvent("ADDON_LOADED")
compat:RegisterEvent("PLAYER_ENTERING_WORLD")
compat:SetScript("OnEvent", function()
    if event=="ADDON_LOADED" then
        if arg1=="ShaguTweaks" or arg1=="ShaguTweaks-extras" then N:CheckOwners() end
    else
        compat:UnregisterAllEvents()
        -- 旧版电台没有曲目显示，客户端仍会收到 OctoRadio 广播。
        -- 等原生电台初始化后再补注册。AIO 对已注册的名称会抛错并保留原处理函数。
        local aio = _G.AIO
        if not _G.OCTO_UI_RADIO_NOW_PLAYING and type(aio) == "table"
            and type(aio.RegisterEvent) == "function" then
            pcall(aio.RegisterEvent, "OctoRadio", function() end)
        end
    end
end)

--=================
-- VANILLA 1.17 FRAMEXML PATCHES
-- 1.17 客户端降级后部分 FrameXML 全局未初始化 / 内置 addon 行为异常。
-- DFUI.env 的 metatable 没有 __newindex，必须显式 _G.XXX 写全局。
--=================
do
    -- Turtle_General 只在 VARIABLES_LOADED 初始化当时的服务器。
    -- patch-9 查询和回包均直接索引两层缓存，保留原生版本号、请求去重及挑战数据。
    local function guardChallenges(name)
        local original = _G[name]
        if type(original) ~= "function" then return end
        _G[name] = function(value)
            local realm = GetRealmName()
            if type(realm) ~= "string" or realm == "" then return end
            local cache = _G.Turtle_ChallengesCache
            if cache == nil then
                cache = {}
                _G.Turtle_ChallengesCache = cache
            end
            if type(cache) ~= "table" then return end
            if cache[realm] == nil then cache[realm] = {} end
            if type(cache[realm]) ~= "table" then return end
            return original(value)
        end
    end
    guardChallenges("TargetFrame_CheckChallenges")
    guardChallenges("TargetFrame_HandleChallenges")
end

do
    -- 当前生效的 patch-9（最高优先级，覆盖 patch-8/patch/interface）UIDropDownMenu 的模板
    -- 静态建有限个按钮（$parentButtonN，实测约 38，随 patch 版本浮动），且无 CreateFrames
    -- 不能动态扩建。Atlas（Atlas.lua:35）却把全局 UIDROPDOWNMENU_MAXBUTTONS 顶到 48 且不还原，
    -- 48 > 静态按钮数，于是任何
    --   `for i=1,MAXBUTTONS do _G["DropDownList"..lvl.."Button"..i]:XXX() end`
    -- 循环跑到第一个不存在的按钮时即 nil → 崩（隐藏循环 :44 的 button:Hide()、
    -- ClearAll:760 的 button:UnlockHighlight()）。任何把上限顶过静态按钮数的插件同理。
    --
    -- 修复：进 Initialize/Refresh/ClearAll 前，把上限临时钳到“所有 level 实际连续按钮数的最小值”
    -- （运行时实测，不硬编码——按钮数随 patch 变；隐藏循环遍历所有 level，取最小才对每个都安全），
    -- pcall 兜底，调用后立即还原。⚠️ 但 OnShow 等 XML 内联脚本绑在 frame 上、frame:Show() 时 C 层
    -- 直接触发，没有全局函数可 hook，临时钳位够不着（本次 DropDownList1:OnShow:4 即此）→ 见下方 ddlPin，
    -- 改在 PLAYER_LOGIN 把 MAXBUTTONS **永久**钳到实测真值。永久钳安全（旧注释"会污染分页"判断有误）：
    -- 第 39+ 号按钮本就不存在、48 是虚高错值，Atlas 33≤真值不受影响，Bagshui 按真值分页（多翻页不填 nil）。
    -- Preserve FrameXML's nil until a real menu opens. AddButton reads
    -- _G[UIDROPDOWNMENU_OPEN_MENU] before falling back to INIT_MENU. An
    -- empty string forced a global empty-key lookup during /reload (#132).
    local function normalizeMenuOwner()
        if _G.UIDROPDOWNMENU_OPEN_MENU == "" then
            _G.UIDROPDOWNMENU_OPEN_MENU = nil
        end
    end
    normalizeMenuOwner()

    local function ddlGetLevels()
        local n = _G.UIDROPDOWNMENU_MAXLEVELS
        if type(n) == "number" and n >= 1 then return n end
        return 3
    end

    -- 所有“已存在 level”的最小连续按钮数（遇第一个不存在的即停）—— 隐藏循环遍历所有 level，取最小才对每个都安全
    local function ddlSafeMax(cap)
        local minCount = nil
        for level = 1, ddlGetLevels() do
            if _G["DropDownList" .. level] then
                local c = 0
                for j = 1, cap do
                    if _G["DropDownList" .. level .. "Button" .. j] then c = j else break end
                end
                if minCount == nil or c < minCount then minCount = c end
            end
        end
        return minCount
    end

    local function ddlGuardBefore()
        normalizeMenuOwner()
        local savedMax = _G.UIDROPDOWNMENU_MAXBUTTONS
        if type(savedMax) == "number" and savedMax > 1 then
            local safe = ddlSafeMax(savedMax)
            if safe and safe >= 1 and safe < savedMax then
                _G.UIDROPDOWNMENU_MAXBUTTONS = safe
            end
        end
        return savedMax
    end

    if type(_G.UIDropDownMenu_Initialize) == "function" then
        local _origInit = _G.UIDropDownMenu_Initialize
        _G.UIDropDownMenu_Initialize = function(frame, initFunc, displayMode, level)
            local savedMax = ddlGuardBefore()
            local ok, err = pcall(_origInit, frame, initFunc, displayMode, level)
            _G.UIDROPDOWNMENU_MAXBUTTONS = savedMax
            if not ok then
                return nil, err
            end
        end
    end

    -- Refresh 内部也有 1..MAXBUTTONS 循环（如 UIOptionsFrameTargetofTargetDropDown 的 OnLoad）；
    -- 第三参 dropdownLevel 透传以兼容带该参的版本。
    if type(_G.UIDropDownMenu_Refresh) == "function" then
        local _origRefresh = _G.UIDropDownMenu_Refresh
        _G.UIDropDownMenu_Refresh = function(frame, useValue, dropdownLevel)
            local savedMax = ddlGuardBefore()
            local ok, err = pcall(_origRefresh, frame, useValue, dropdownLevel)
            _G.UIDROPDOWNMENU_MAXBUTTONS = savedMax
            if not ok then return nil, err end
        end
    end

    -- ClearAll 内部同样有 1..MAXBUTTONS 静态循环（line 758: button:UnlockHighlight()）；
    -- WorldMap 的 SetMapToCurrentZone → WorldMap_UpdateZoneDropDownText 会直接调它，
    -- 绕过 Initialize/Refresh，故 Atlas 顶到 48 时第 39+ 个按钮 nil 崩。同样钳位兜底。
    if type(_G.UIDropDownMenu_ClearAll) == "function" then
        local _origClearAll = _G.UIDropDownMenu_ClearAll
        _G.UIDropDownMenu_ClearAll = function(frame)
            local savedMax = ddlGuardBefore()
            local ok, err = pcall(_origClearAll, frame)
            _G.UIDROPDOWNMENU_MAXBUTTONS = savedMax
            if not ok then return nil, err end
        end
    end

    -- 治本：OnShow 等 XML 内联脚本（frame:Show() 时 C 层触发，无全局函数可 hook）够不着上面的
    -- 临时钳位——右键头像 BCS ToggleDropDownMenu → DropDownList1:Show → OnShow:4
    -- `_G[..Button..i]:SetWidth` 撞 nil 即此；GetSelectedID(:466) 等也未 hook。故按 ddlSafeMax
    -- 实测真值把 MAXBUTTONS **永久**钳定，一次兜住全部入口（Initialize/Refresh/ClearAll/
    -- GetSelectedID/OnShow 内联脚本）。幂等：钳到真值后 real<cur 不再成立，重入不会误降。
    local function ddlPinNow()
        local cur = _G.UIDROPDOWNMENU_MAXBUTTONS
        if type(cur) == "number" and cur > 1 then
            local real = ddlSafeMax(cur)
            if real and real >= 1 and real < cur then
                _G.UIDROPDOWNMENU_MAXBUTTONS = real
            end
        end
    end

    -- (a) 文件级立即钳一次：Atlas(A) 必早于 Dragonflight(D) 加载，此刻 48 已就位，
    --     DropDownList1/2/3 及其按钮（FrameXML 早于所有 addon 创建）已存在，ddlSafeMax 可立即测真值。
    --     不依赖任何事件——避免 /reload 不触发 PLAYER_LOGIN 导致 reload 后停在 48 的缺口。
    ddlPinNow()

    -- (b) PLAYER_ENTERING_WORLD（登录与 /reload 都触发）再钳一次作防御：
    --     防某插件在 DFUI 文件级之后再把上限顶高。
    local ddlPin = CreateFrame("Frame")
    ddlPin:RegisterEvent("PLAYER_ENTERING_WORLD")
    ddlPin:SetScript("OnEvent", ddlPinNow)

    -- (4) Turtle_ShopUI patch-Z 滞后服务器：
    --   - Shop_ProcessEntries:285 调 SetHyperlink，但服务器返回了 patch-Z 不认识的新链接类型 → Unknown link type
    --   - Shop_ProcessCategories:159 在某 nil 字段上做数字比较
    -- pcall 包裹避免刷屏。商城功能本来就因为版本不匹配半残，这里只是止血。
    for _, fn in pairs({"Shop_ProcessEntries", "Shop_ProcessCategories"}) do
        if type(_G[fn]) == "function" then
            local _orig = _G[fn]
            _G[fn] = function(a, b, c, d, e, f, g, h)
                pcall(_orig, a, b, c, d, e, f, g, h)
            end
        end
    end

    -- (2) 内置 HardcoreTooltips (patch-7.mpq) 在 1.17 下:
    -- TargetFrameDebuff17+ 的 OnEnter 调用 HardcoreTooltips:SetUnitDebuff(命名空间方法)，
    -- 进而触发 vanilla TargetFrame.lua:56 nil 比较。
    -- 多时机 hook 按钮 OnEnter，防止被后加载的 addon 覆盖。
    local function patchAuraButtons()
        for i = 1, 32 do
            local debuffBtn = _G["TargetFrameDebuff" .. i]
            if debuffBtn and not debuffBtn._dfui_patched then
                local oldScript = debuffBtn:GetScript("OnEnter")
                debuffBtn:SetScript("OnEnter", function()
                    local idx = this and this:GetID()
                    if not idx or not UnitDebuff("target", idx) then return end
                    if oldScript then oldScript() end
                end)
                debuffBtn._dfui_patched = true
            end
            local buffBtn = _G["TargetFrameBuff" .. i]
            if buffBtn and not buffBtn._dfui_patched then
                local oldScript = buffBtn:GetScript("OnEnter")
                buffBtn:SetScript("OnEnter", function()
                    local idx = this and this:GetID()
                    if not idx or not UnitBuff("target", idx) then return end
                    if oldScript then oldScript() end
                end)
                buffBtn._dfui_patched = true
            end
        end
    end

    local vc = CreateFrame("Frame")
    vc:RegisterEvent("PLAYER_LOGIN")
    vc:RegisterEvent("PLAYER_ENTERING_WORLD")
    vc:RegisterEvent("PLAYER_TARGET_CHANGED")
    vc:SetScript("OnEvent", patchAuraButtons)
    -- 立即尝试一次（按钮在 FrameXML 加载阶段就已创建）
    patchAuraButtons()

    -- (3) 兜底：全局 SetUnitDebuff 加 nil 守卫
    if type(_G.SetUnitDebuff) == "function" then
        local _orig = _G.SetUnitDebuff
        _G.SetUnitDebuff = function(unit, index)
            if not unit or not index then return end
            if not UnitDebuff(unit, index) then return end
            return _orig(unit, index)
        end
    end
end

-- Local status only. No network messages and no character names.
N:Login(function()
    -- Recheck after all ADDON_LOADED handlers, before Raid installs its event driver.
    N:CheckRaidOwner()
    local owner,both=N:RaidOwner()
    if both then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff9c38DFUI|r "..owner.." 同时启用了团队框架。请只保留一套，重载后生效。")
    end
    if ShaguTweaks or ShaguPlates then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd200DFUI|r 检测到旧版增强或姓名板插件。请在角色选择界面停用旧插件，避免重复加载。")
    end
    if N.state.pending and (not N.state.fresh or ShaguTweaks) then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd200DFUI|r 可在 /dfui → 档案 → 迁移与恢复 核对旧选项并启用原生功能。")
    end
    if SlashCmdList.DFUINATIVE then return end
    _G.SLASH_DFUINATIVE1="/dfnative"
    SlashCmdList.DFUINATIVE=function()
        local out=DEFAULT_CHAT_FRAME
        local other=0
        for _ in pairs(N.external) do other=other+1 end
        out:AddMessage("DFUI 原生功能 "..(61-other).."  因插件冲突暂停 "..other.."（开关另计）")
        local raid,duplicate=N:RaidOwner()
        if raid then out:AddMessage("团队框架  "..raid..(duplicate and "（重复启用）" or "（DFUI 暂停）")) end
        if DFUI_Libs.libnameplate:External() then out:AddMessage("姓名板由第三方插件管理") end
        if Bagshui then out:AddMessage("背包格由 Bagshui 管理") end
        if N:On(57) and not DFUI.tempDB.HealPredict.enabled then out:AddMessage("团队预读需要启用治疗预读模块") end
        for cmd,source in pairs(N.commandOwners or {}) do out:AddMessage(cmd.."  "..source) end
        for id in pairs(N.external) do
            if N.sources[id][3]~="Raid" then out:AddMessage("暂停重复挂钩  "..N.sources[id][2]) end
        end
    end
end)
