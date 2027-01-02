setfenv(1, DFUI:GetEnv())

local function locked() return LOCK_ACTIONBAR=="1" or LOCK_ACTIONBAR==1 or LOCK_ACTIONBAR==true end

-- 法术书与动作条的悬停和拖放反馈。
if type(DFUI.Interaction)=="table" then
-- SpellBook owns rank matching and the current page. Observe the native cursor,
-- never replace action button scripts or place a spell on the user's behalf.
local I=DFUI.Interaction
local green,amber={.32,1,.54},{1,.56,.12}
local function same(book,btn,a)
    if not btn.spellIndex or btn.isPassive or btn.isUnlearned then return end
    if btn.bookType==BOOKTYPE_PET then
        if a.prefix~="PetActionButton" or not GetPetActionInfo then return end
        local name,rank,_,token=GetPetActionInfo(a.index)
        return name and not token and btn.spellName==name and (btn.spellRank or "")==(rank or "")
    end
    local id=book.actionButtons and book.actionButtons[a.button]
    return id and (btn.bindingID==id or btn.bindingFallback==id)
end
function I:Book(book,host)
    local worker=CreateFrame("Frame",nil,book)
    local actions,lookup,hovered,reverse,selected
    local drag,boxes,hit=nil,{}
    local function index()
        actions,lookup=I:Actions(),{}
        for _,a in ipairs(actions) do lookup[a.button]=a end
    end
    local skin, style = DFUI.gui.SettingsSkin, DFUI.Typography
    local bind=DFUI.tools.CreateButton(host,DFUI.L("快捷绑定"),102,26,true,style.gold)
    bind:SetPoint("BOTTOMLEFT",host,"BOTTOMLEFT",95,28)
    skin.Button(bind,false)
    bind:SetScript("OnClick",function()
        if selected and selected:IsShown() and book:BindAction(selected,true) then return end
        I:Open("binding")
    end)
    book.quickBind=bind
    local lock=CreatePanelCheckbox(host,DFUI.L("锁定动作条"),style.style.check.size/book:GetScale())
    lock:SetPoint("BOTTOMLEFT",host,"BOTTOMLEFT",207,31)
    skin.Checkbox(lock)
    DFUI.tools.CheckboxArea(lock,4,76,3)
    lock:SetScript("OnClick",function() _G.LOCK_ACTIONBAR=lock:GetChecked() and "1" or "0" end)
    local status=DFUI.tools.CreateDFUIFrame(UIParent,430,37,nil,.95)
    status:SetFrameStrata("TOOLTIP")
    status:SetPoint("TOP",UIParent,"TOP",0,-58)
    status:Hide()
    local hint=I:Text(status,"",9,11,412,"alert",nil,"CENTER")
    local function clear()
        for _,box in pairs(boxes) do box:Hide() end
        drag,hit,worker.flash=nil,nil,nil
        status:Hide()
    end
    local function mark(a,c,hover)
        local b=boxes[a.button]
        if not b then
            b=I:Box(a.button)
            b:SetAllPoints(a.button)
            b:EnableMouse(false)
            boxes[a.button]=b
        end
        I:Tint(b,c,hover and .38 or .14) b:Show()
    end
    local function resetReverse()
        if reverse then reverse:UpdateFeedback(false) reverse=nil end
        hovered=nil
    end
    function book:ResetActionHover()
        selected=nil
        resetReverse()
    end
    local function matches(btn)
        if not actions then index() end
        local list={}
        for _,a in ipairs(actions) do
            if a.button:IsVisible() and same(book,btn,a) then table.insert(list,a) end
        end
        return list
    end
    -- 这里只记录绑定目标。所有提示交给法术书统一显示，不逐格追加说明。
    function book:SelectAction(btn)
        selected=btn
        local list=matches(btn)
        if not list[1] then return end
        if btn.bookType==BOOKTYPE_PET then
            for _,a in ipairs(list) do
                local first,second=GetBindingKey(a.command)
                local key=first and first~="" and first or second
                if key and key~="" then return true,GetBindingText and GetBindingText(key,"KEY_") or key end
            end
        end
        return true
    end
    function book:BindAction(btn,quiet)
        local list=matches(btn)
        if not list[1] then
            if not quiet then I:Say(DFUI.L("请先把这个等级的技能拖到动作条上。")) end
            return
        end
        if list[2] then I:Open("binding",nil,list) else I:Open("binding",list[1].button) end
        return true
    end
    local function showTargets()
        clear() index() resetReverse()
        drag=true
        worker.outside=nil
        hint:SetText(DFUI.L("拖到动作条上，按 Esc 取消"))
        hint:SetTextColor(style.Color("alert"))
        status:Show()
        for _,a in ipairs(actions) do
            if a.slot and a.slot>0 and a.button:IsVisible() and not HasAction(a.slot) then mark(a,green) end
        end
    end
    function book:PickupAction(btn)
        if locked() and not IsShiftKeyDown() then
            I:Say(DFUI.L("动作条已锁定，按住 Shift 拖动。")) return
        end
        PickupSpell(btn.spellIndex,btn.bookType)
        if not CursorHasSpell or not CursorHasSpell() or btn.bookType==BOOKTYPE_PET then return end
        showTargets()
    end
    worker:SetScript("OnShow",function()
        index() lock:SetChecked(locked()) selected=nil
    end)
    worker:SetScript("OnHide",function() clear() resetReverse() selected=nil end)
    worker:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    worker:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    worker:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    worker:RegisterEvent("PLAYER_REGEN_DISABLED")
    worker:SetScript("OnEvent",function()
        if not worker:IsVisible() then return end
        if event=="PLAYER_REGEN_DISABLED" then
            clear() book:ResetActionHover()
        elseif event=="ACTIONBAR_SLOT_CHANGED" then
            if drag and hit and hit.slot==arg1 then
                local a=hit
                clear() mark(a,I.gold,true) worker.flash=GetTime()+.45
            end
        else
            book:ResetActionHover()
            if drag and CursorHasSpell and CursorHasSpell() then showTargets()
            else clear() index() end
        end
    end)
    worker:SetScript("OnUpdate",function()
        if book.inProfessions then return end
        local now=GetTime()
        if not drag and (worker.tick or 0)>now then return end
        worker.tick=now+.06
        if worker.flash and now>worker.flash then
            worker.flash=nil
            if not drag then clear() end
        end
        if not lookup then index() end
        local a=lookup[GetMouseFocus()]
        if drag then
            if not CursorHasSpell() then clear() return end
            if hit==a and (a or worker.outside) then return end
            worker.outside=not a
            if hit and boxes[hit.button] then
                if HasAction(hit.slot) then boxes[hit.button]:Hide() else mark(hit,green) end
            end
            hit=nil
            if a and a.slot and a.slot>0 then
                hit=a
                local name=I:ActionName(a)
                local color=name and amber or green
                mark(a,color,true)
                hint:SetTextColor(unpack(name and style.orange or style.green))
                if name then
                    hint:SetText(string.format(DFUI.L("松开将替换「%s」"),DFUI.TruncateToWidth(name,math.max(20,340-DFUI.MeasureWidth(string.format(DFUI.L("松开将替换「%s」"),""),hint)),hint)))
                else hint:SetText(a.label.."  ·  "..DFUI.L("松开放入技能")) end
            else
                hint:SetTextColor(style.Color("alert"))
                hint:SetText(DFUI.L("这里不是动作格，请拖到动作条或按 Esc 取消"))
            end
            return
        end
        if a==hovered then return end
        resetReverse()
        hovered=a
        if not a then return end
        for _,btn in ipairs(book.spellButtons) do
            if btn:IsShown() and same(book,btn,a) then
                reverse=btn selected=btn btn.highlight:Show()
                break
            end
        end
    end)
end
end

local TEX = DFUI:GetInfoOrCons("tex")



-- 文案集中表（未来迁移到 locales/ 时按此 key 移植）
local L = {
    TITLE = DFUI.L("法术书"),
    PASSIVE = DFUI.L("被动"),
    RACIAL = DFUI.L("种族技能"),
    PET = DFUI.L("宠物"),
    SHOW_PASSIVE = DFUI.L("显示被动技能"),
    SHOW_RANKS = DFUI.L("显示法术等级"),
    MOUNT = DFUI.L("坐骑"),
    COMPANION = DFUI.L("小伙伴"),
    TOY = DFUI.L("玩具"),
    ERR_PREFIX = "|cFFFF8800[DFUI 法术书]|r",
    ERR_PREFIX_RED = "|cFFFF0000[DFUI 法术书]|r",
    ERR_NO_RIGHT_TAB = " 服务端没有 %s SpellTab",
    ERR_RIGHT_TAB_FAIL = " 右侧 Tab 创建失败：",
    PAGE_FMT = DFUI.L("第 %d / %d 页"),
    LEARN_AT_LEVEL = DFUI.L("未学 · 需%d级"),
    LEVEL_MET = DFUI.L("未学 · 等级已达标"),
    LEARN_AT_LEVEL_TALENT = DFUI.L("天赋 · 最早%d级"),
    NEXT_RANK_AT = DFUI.L("下一级需%d级"),
    NEXT_RANK_REQUIREMENT = DFUI.L("下一级需角色达到 %d 级"),
    REQUIRES_LEVEL = DFUI.L("需要等级 %d"),
}

-- Turtle WoW Tab 名称清理
local function CleanTurtleTabName(name)
    if not name then return name end
    local cleaned = string.gsub(name, '^[Zz]+(%u)', '%1')
    return cleaned
end

-- 翻页按钮工厂：vanilla 原生 UI-SpellbookIcon 三态贴图
local function CreatePageButton(parent, direction)
    -- direction: "prev" 或 "next"
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(32)
    btn:SetHeight(32)
    -- 半透明深色底框，做"嵌进去"反差让箭头浮起来
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(TEX .. "interface\\chat_btn_bg.blp")
    bg:SetAllPoints(btn)
    bg:SetVertexColor(0, 0, 0, 0.5)
    -- 1.12 vanilla 客户端原生带 UI-SpellbookIcon-{Prev,Next}Page-*.blp
    local cap = direction == "prev" and "Prev" or "Next"
    btn:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Up")
    btn:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Down")
    btn:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. cap .. "Page-Disabled")
    btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    return btn
end

local CreateCheckbox = CreatePanelCheckbox

-- 右侧 Tab 名称匹配（坐骑/小伙伴/玩具）—— 全是 Turtle 服务端 SpellTab，内容由服务端提供
local RIGHT_TAB_KINDS = { "MOUNT", "COMPANION", "TOY" }
local function IsRightTabKind(name, kind)
    if not name then return false end
    if kind == "MOUNT"     then return string.find(name, "坐骑") or string.find(name, "坐騎") or string.find(name, "[Mm]ount") end
    if kind == "COMPANION" then return string.find(name, "小伙伴") or string.find(name, "小夥伴") or string.find(name, "[Cc]ompanion") end
    if kind == "TOY"       then return string.find(name, "玩具") or string.find(name, "[Tt]oy") end
end
local function IsRightSideTabName(name)
    for _, k in ipairs(RIGHT_TAB_KINDS) do
        if IsRightTabKind(name, k) then return true end
    end
end

DFUI:NewDefaults("SpellBook", {
    enabled = {true},
    showPassive = {true},
    showRanks = {false},
})

local initialized
DFUI:NewMod("SpellBook", 5, function()
    if initialized then return end
    DFUI:WatchTrainer()
    -- 1. 透明保活原生技能书：不 Hide，保留在 UIPanel 系统以参与 left 区互斥（与制造面板同机制）
    SoftHideFrame(SpellBookFrame)
    -- 清原生事件与 OnShow/OnHide：避免 vanilla 重复播放 igSpellBookOpen 及无谓的 SpellBookFrame_Update 开销
    SpellBookFrame:UnregisterAllEvents()
    SpellBookFrame:SetScript("OnShow", nil)
    SpellBookFrame:SetScript("OnHide", nil)

    -- 显式隐藏原生法术书子元素，防止残留纹理
    for i = 1, 8 do
        local tab = getglobal("SpellBookSkillLineTab" .. i)
        if tab then tab:Hide() end
    end
    for i = 1, 3 do
        local tab = getglobal("SpellBookFrameTabButton" .. i)
        if tab then tab:Hide() end
    end
    if SpellBookTitleText then SpellBookTitleText:Hide() end
    if SpellBookPageText then SpellBookPageText:Hide() end

    local BUTTONS_PER_PAGE = 12          -- 单页 6 行 × 2 列
    local COLUMN_SPACING, ROW_SPACING = 216, 64

    local spellbook = DFUI.CreatePaperDollFrame("DFUI_SpellBookFrame", UIParent, 527, 502, 1)
    spellbook:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -104)
    DFUI.SetWindowLayer(spellbook)
    spellbook:EnableMouse(true)
    spellbook:SetMovable(true)
    spellbook:SetClampedToScreen(true)
    spellbook:SetScale(.9)
    DFUI.FollowUIPanel(spellbook, SpellBookFrame, 575, 0) -- 10.1 布局宽度含右侧分类
    local style = DFUI.Typography
    -- 书页自带固定缩放，字号除以缩放后，屏幕上的大小才和其他面板一致。
    local bookScale = spellbook:GetScale()
    local function bookSize(role) return style.style[role].size / bookScale end

    -- 工具收进标题栏，书页从标题下沿延伸到底框。
    local inset = DFUI.CreateRetailInset(spellbook, {
        name    = "DFUI_SpellBookInset",
        bg      = "interface\\UI-Background-Rock.blp",  -- 必须 .blp，512² .tga 在 1.12 不加载会露黑
    })
    inset:ClearAllPoints()                               -- 覆盖工厂双锚，改固定尺寸 + TOPLEFT 固定锚
    inset:SetPoint("TOPLEFT", spellbook, "TOPLEFT", 5, -24)
    inset:SetWidth(517)
    inset:SetHeight(473)
    inset:Show()                                         -- 法术书常驻显示，不走 followFrame
    inset.bg:SetVertexColor(0.35, 0.32, 0.28)            -- 暗岩石凹槽底（与天赋/声望 inset 统一）

    -- 3b. 内容承载层：浮在 inset 之上，统一持有法术按钮/翻页/页码
    --（1.12 SetFrameLevel 不递归子 frame，逐个抬层级会漏 iconBtn/cooldown/newGlow，故用统一高层 host）
    local contentHost = CreateFrame("Frame", nil, spellbook)
    contentHost:SetAllPoints(spellbook)
    contentHost:SetFrameLevel(inset:GetFrameLevel() + 2)  -- inset=26 → 28，盖过凹槽底

    -- 两片共用高度和接缝锚点，右、下包含原图透明边。
    local mainPage = inset:CreateTexture(nil, "ARTWORK")
    mainPage:SetTexture(TEX .. "panels\\spellbook_retail_page1.tga")
    mainPage:SetDrawLayer("ARTWORK", 2)
    mainPage:SetPoint("TOPLEFT", inset, "TOPLEFT", 2, -3)  -- 贴左/顶内沿
    mainPage:SetWidth(484)
    mainPage:SetHeight(483)

    local rightStrip = inset:CreateTexture(nil, "ARTWORK")
    rightStrip:SetTexture(TEX .. "panels\\spellbook_retail_page2.tga")
    rightStrip:SetDrawLayer("ARTWORK", 2)
    rightStrip:SetPoint("TOPLEFT", mainPage, "TOPRIGHT", 0, 0)  -- 紧贴主页右
    rightStrip:SetWidth(42)
    rightStrip:SetHeight(483)

    -- 纸页已延伸至标题下沿，头像与外圈须在同一层一起盖过纸页。
    local emblem = CreateFrame("Frame",nil,spellbook)
    emblem:SetAllPoints(spellbook)
    emblem:SetFrameLevel(contentHost:GetFrameLevel()+1)
    spellbook.edges[1]:SetParent(emblem)
    spellbook.portrait:SetParent(emblem)
    local function RefreshBookIcon()
        local icon = spellbook.portrait
        local size = DFUI.ItemArt.Portrait(icon, "Interface\\Icons\\INV_Misc_Book_09", 56)
        icon:SetWidth(size)
        icon:SetHeight(size)
    end
    RefreshBookIcon()

    local title = spellbook:CreateFontString(nil, "OVERLAY")
    DFUI.StylePanelTitle(spellbook, title, spellbook:GetScale(), {centerY=11})
    spellbook.tabStyle = "book"
    title:SetText(L.TITLE)

    -- 5. 关闭按钮
    DFUI.CreateRedButton(spellbook, "close", function() HideUIPanel(SpellBookFrame) end, spellbook)

    -- Cache only tooltip reads. Resolve buttons, pages, bindings and placement
    -- from the current UI even when the spell book was prepared while hidden.
    local actions, passives = {}, {}
    local ready, filling, prepareBook, refreshBindings, preparePage
    local bookDirty, sameTabLayout
    local function syncTabs()
        if not spellbook.selectedTabIndex or not sameTabLayout() then
            spellbook:CreateDynamicTabs(true)
        end
    end
    local function finishOpen()
        local visiblePage = filling=="bindings"
        ready,filling=true,nil
        spellbook:RebuildActionBindMap(nil, true)
        if visiblePage then refreshBindings() else spellbook:UpdateSpellDisplay() end
    end
    local function fillBook()
        if not filling then return true end
        if filling=="spells" and not spellbook.unplaced then
            if not preparePage() then return end
            filling="bindings"
            spellbook:UpdateSpellDisplay()
        end
        if prepareBook() then finishOpen() return true end
    end
    local function stageBook()
        if not ready and DFUI:StagePanel(spellbook,fillBook) then
            -- Reverse hover and quick binding also consult these maps. A
            -- visible spell must never bind to the previous page or form.
            spellbook.actionBindMap,spellbook.actionKeys,spellbook.actionButtons={},{},nil
            spellbook.placed,spellbook.placedNames,spellbook.placedRanks={},{},nil
            spellbook.currentActions=nil
            if spellbook.ResetActionHover then spellbook:ResetActionHover() end
            spellbook:UpdateActionMarks()
            -- With native passive flags, spells are usable before the hotkeys arrive.
            if IsSpellPassive and not spellbook.unplaced then
                filling="bindings"
                spellbook:UpdateSpellDisplay()
            else
                filling="spells"
                for _,btn in ipairs(spellbook.spellButtons) do btn:Hide() end
                spellbook.pageText:SetText(DFUI.L("正在加载…"))
            end
            return true
        end
    end
    -- OnShow / OnHide 音效
    spellbook:SetScript("OnShow", function()
        PlaySound("igSpellBookOpen")
        spellbook.filtered = nil
        bookDirty=nil
        syncTabs()
        if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
        if not stageBook() then finishOpen() end
    end)
    spellbook:SetScript("OnHide", function()
        if DFUI.Raid then DFUI.Raid.bindUntil=nil end
        filling,bookDirty=nil,nil
        spellbook:LeaveProfessionPage()
        if spellbook.filterMenu then spellbook.filterMenu:Hide() end
        if spellbook.hovered then spellbook.hovered:LeaveSpell() end
        -- Keep the current tab, filtered page and query for this session.
        -- A deliberate book/tab switch still resets incompatible filters.
        spellbook.searchBox:ClearFocus()
        spellbook.filtered, spellbook.tabCache = nil, nil
        if spellbook.descriptionWorker then spellbook.descriptionWorker:Reset() end
        spellbook:SetScript("OnUpdate", nil)
        spellbook.dirtySlots = nil
        spellbook.refreshAllBindings = nil
        PlaySound("igSpellBookClose")
    end)
    DFUI.SetPanelDrag(spellbook)

    -- Octo 1.12 的翻页音效名包含两个连续的 i。
    local function TurnPage(delta)
        local page = spellbook.currentPage + delta
        if page < 1 or page > spellbook.maxPages then return end
        PlaySound("igAbiliityPageTurn")
        spellbook.currentPage = page
        spellbook:UpdateSpellDisplay()
    end
    spellbook:EnableMouseWheel(true)
    spellbook:SetScript("OnMouseWheel", function()
        if not spellbook.inProfessions and arg1 ~= 0 then TurnPage(arg1 > 0 and -1 or 1) end
    end)

    -- 6. 过滤状态（用 boolean 变量，不依赖 widget GetChecked）
    local filterShowPassive = DFUI:GetTempDB("SpellBook", "showPassive")
    if filterShowPassive == nil then filterShowPassive = true end
    local filterShowRanks = DFUI:GetTempDB("SpellBook", "showRanks")
    if filterShowRanks == nil then filterShowRanks = false end

    -- 状态初始化
    spellbook.selectedTabIndex = 1
    spellbook.currentPage = 1
    spellbook.maxPages = 1
    spellbook.spellButtons = {}
    spellbook.bookType = BOOKTYPE_SPELL
    spellbook.petTab = nil
    -- 按原始分类名记页，避免技能栏重排后把页码交给另一个分类。
    spellbook.pages = {}
    spellbook.tabNames = {}
    function spellbook:SelectBookPage(index)
        self:LeaveProfessionPage()
        self:ClearSearch()
        self.selectedTabIndex = index
        self.bookType = index == "pet" and BOOKTYPE_PET or BOOKTYPE_SPELL
        self:SyncBookTabs()
        self.currentPage = self.pages[self.tabNames[index]] or 1
        if self.bookType == BOOKTYPE_SPELL and self.unplaced then self.currentPage = 1 end
    end

    -- 已学表按原名记最高数字等级，无等级技能沿用 true，兼容原有角色存档。
    -- 由 UpdateSpellDisplay/SPELLS_CHANGED 首次触发时 lazy 建立 → 首次安装时所有 spell 都算"已知"不闪。
    -- Read every slot on every notification, including same-size upgrades.
    -- Repeated identical snapshots need neither rank parsing nor a new set.
    local lastNames,lastRanks,lastSlots,lastSet={},{},{},nil
    local function BuildKnownSpellSet()
        local total,changed=0,not lastSet
        for tab = 1, (GetNumSpellTabs() or 0) do
            local _, _, offset, num = GetSpellTabInfo(tab)
            if type(offset) ~= "number" or type(num) ~= "number" then lastSet=nil return {} end
            for i = 1, num do
                local n, rank = GetSpellName(offset + i, BOOKTYPE_SPELL)
                if not n then lastSet=nil return {} end
                total=total+1
                lastSlots[total]=offset+i
                if lastNames[total]~=n or lastRanks[total]~=rank then
                    changed=true
                    lastNames[total],lastRanks[total]=n,rank
                end
            end
        end
        if not changed and total==table.getn(lastNames) then return lastSet end
        for i=table.getn(lastNames),total+1,-1 do lastNames[i],lastRanks[i]=nil,nil end
        local set={}
        for i=1,total do
            local n=lastNames[i]
            local _,_,level=string.find(lastRanks[i] or "", "(%d+)%s*$")
            set[n]=level and math.max(tonumber(set[n]) or 0,tonumber(level)) or set[n] or true
        end
        lastSet=set
        return set
    end

    -- Either event may arrive first. A rank change and a stale saved set are
    -- never proof of a new skill. Only compare complete, in-session spell lists.
    local session,added,learnAt
    local function watchLearning(set,confirmed)
        if not DFUI.Motion or not DFUI.Motion.enabled then
            session,added,learnAt=set,nil,nil
            return
        end
        local now=GetTime()
        if confirmed then learnAt=now end
        if set and next(set) and set~=session then
            if session and next(session) then
                -- Several snapshots can precede one confirmation. Keep each
                -- addition's original deadline, but resolve slots afresh.
                local pending,byName={},{}
                for _,entry in ipairs(added or {}) do
                    if set[entry.name] and now-entry.at<=1 then
                        entry.slot=nil
                        table.insert(pending,entry)
                        byName[entry.name]=entry
                    end
                end
                for i,name in ipairs(lastNames) do
                    local entry=byName[name]
                    if not entry and not session[name] then
                        entry={name=name,at=now}
                        table.insert(pending,entry)
                        byName[name]=entry
                    end
                    if entry and not entry.slot then entry.slot=lastSlots[i] end
                end
                added=pending
            end
            session=set
        end
        if not added or not learnAt or now-learnAt>1 or not set or not next(set) then return end
        -- An expired snapshot must not consume a new confirmation that arrived first.
        if added[1] and now-added[table.getn(added)].at>1 then added=nil return end
        for _,entry in ipairs(added) do
            local slot=entry.slot
            if slot and now-entry.at<=1 and GetSpellName(slot,BOOKTYPE_SPELL)==entry.name then
                DFUI.Motion.learned("skill",entry.name,GetSpellTexture(slot,BOOKTYPE_SPELL))
            end
        end
        added,learnAt=nil,nil
    end

    -- 角色级数据不随共享档案、导出串或切换档案流转。
    if type(DFUI_CUR_PROFILE.__spellBook) ~= "table" then DFUI_CUR_PROFILE.__spellBook = {} end
    local charSpells = DFUI_CUR_PROFILE.__spellBook
    local knownSpells = type(charSpells.knownSpells) == "table" and charSpells.knownSpells or nil
    local newSpells = type(charSpells.newSpells) == "table" and charSpells.newSpells or {}
    charSpells.newSpells = newSpells

    local function SameSpellSet(a, b)
        for name in pairs(a) do if not b[name] then return false end end
        for name in pairs(b) do if not a[name] then return false end end
        return true
    end

    -- 仅在法术 API 就绪（扫得到法术）时建立基线；空表/nil 都视为"未建立"。
    -- 关键：ADDON_LOADED 阶段 API 未就绪会建出空集基线，导致随后 SPELLS_CHANGED 把全部法术
    -- 误判为"新学"全部点亮。这里用 next() 判有效，未就绪直接 return 留待下次重试；
    -- 首次成功建立时顺带清空 newSpells（此前累积的都是误判残留，不可信）。
    local function EnsureBaseline()
        if knownSpells and next(knownSpells) then return end
        local set = BuildKnownSpellSet()
        if not set or not next(set) then return end
        knownSpells = set
        newSpells = {}
        -- 旧缓存可能来自同档案的另一角色，仅在法术集合完全相同时保留有效标记。
        local old = DFUI.legacySpellBook
        DFUI.legacySpellBook = nil
        if old and SameSpellSet(set, old.knownSpells) then
            for name in pairs(set) do
                if old.newSpells[name] then newSpells[name] = true end
            end
        end
        charSpells.knownSpells = knownSpells
        charSpells.newSpells = newSpells
    end

    local function ClearNewSpellMark(spellName)
        if spellName and newSpells[spellName] then
            newSpells[spellName] = nil
        end
    end

    -- 实际按钮决定槽位，特别是翻页、姿态和奖励动作条。无原生按钮时按 1.12 页号回退。
    -- 1.12 的 6 个常规分页和 4 个奖励分页，各 12 格。
    -- 放置状态覆盖全部分页，快捷键和按钮高亮只从当前按钮解析。
    local ACTION_SLOTS = 120
    local actionRows = {
        {"ActionButton", 0}, {"MultiBarBottomLeftButton", 60}, {"MultiBarBottomRightButton", 48},
        {"MultiBarRightButton", 24}, {"MultiBarLeftButton", 36},
    }
    local function BindingID(name, rank)
        if not name or name == "" then return end
        if not rank or rank == "" then return name end
        -- 数字等级兼容中英文。初级、熟练等文字副名称必须分别匹配。
        local _, _, level = string.find(rank, "(%d+)%s*$")
        return name .. "\001" .. (level or rank)
    end

    local function MainButton()
        local page = CURRENT_ACTIONBAR_PAGE or 1
        local bonus = GetBonusBarOffset and GetBonusBarOffset() or 0
        if page == 1 and bonus > 0 then
            return "BonusActionButton", ((NUM_ACTIONBAR_PAGES or 6) + bonus - 1) * 12
        end
        return "ActionButton", (page - 1) * 12
    end

    spellbook.actionBindMap = {}
    spellbook.placed, spellbook.placedNames = {}, {}
    local actionNames = {}
    -- 只叠加自己的纹理，不改变动作按钮已有的按下、选中或鼠标高亮状态。
    local marked = {}
    local function MarkAction(button)
        if not button or not button:IsVisible() then return end
        local glow = button.dfuiSpellBookGlow
        if not glow then
            glow = button:CreateTexture(nil, "OVERLAY")
            glow:SetTexture(TEX .. "actionbars\\uiactionbariconframehighlight.tga")
            glow:SetAllPoints(button)
            glow:SetBlendMode("ADD")
            button.dfuiSpellBookGlow = glow
        end
        local color = DFUI:GetTempDB("Bars", "highlightColor")
        if color then glow:SetVertexColor(unpack(color)) else glow:SetVertexColor(1, 0.82, 0) end
        glow:Show()
        marked[glow] = button
        if DFUI.Motion then DFUI.Motion.mark(button,true,color) end
    end

    function spellbook:UpdateActionMarks()
        for glow, button in pairs(marked) do
            if DFUI.Motion then DFUI.Motion.mark(button,false) end
            glow:Hide()
            marked[glow] = nil
        end
        local btn = self.hovered
        if not btn or not btn.spellIndex or btn.isPassive or btn.isUnlearned then return end
        if btn.bookType == BOOKTYPE_PET then
            if not GetPetActionInfo then return end
            local key = BindingID(btn.spellName, btn.spellRank)
            for i = 1, (NUM_PET_ACTION_SLOTS or 10) do
                local name, rank, _, isToken = GetPetActionInfo(i)
                if name and not isToken and BindingID(name, rank) == key then
                    MarkAction(getglobal("PetActionButton" .. i))
                end
            end
        elseif not filling and self.actionButtons then
            for button, key in pairs(self.actionButtons) do
                if key == btn.bindingID or key == btn.bindingFallback then MarkAction(button) end
            end
        end
    end
    local function ActionSlot(prefix, base, i)
        local btn = getglobal(prefix .. i)
        local slot = btn and ActionButton_GetPagedID and ActionButton_GetPagedID(btn)
        if type(slot) ~= "number" or slot <= 0 then slot = base + i end
        return slot, btn
    end
    local function ReadAction(slot, reuse, scanner)
        local occupied = HasAction(slot)
        local macro = occupied and GetActionText and GetActionText(slot)
        if not occupied or (macro and macro ~= "") then
            actions[slot] = nil
            return
        end
        if reuse and actions[slot] then return actions[slot] end
        scanner = scanner or DFUI_Libs.libtipscan:GetScanner("SpellBookActionScan")
        scanner:SetAction(slot)
        local name, rank = scanner:GetLine(1)
        actions[slot] = BindingID(name, rank)
        return actions[slot]
    end
    function spellbook:RebuildActionBindMap(changed, reuse)
        local map, seen, placed, placedNames, buttons, keys = {}, {}, {}, {}, {}, {}
        local ranks, current = {}, {}
        local scanner = DFUI_Libs.libtipscan:GetScanner("SpellBookActionScan")
        local function record(slot)
            if seen[slot] then return actionNames[slot] end
            seen[slot] = true
            if not changed or changed[slot] then
                actionNames[slot] = ReadAction(slot, reuse, scanner)
            end
            local key = actionNames[slot]
            if not key or placed[key] then return key end
            local sep = string.find(key, "\001", 1, true)
            local name = sep and string.sub(key, 1, sep-1) or key
            if sep then
                ranks[name] = ranks[name] or {}
                table.insert(ranks[name], key)
            end
            placed[key], placedNames[name] = true, true
            return key
        end
        for row, spec in ipairs(actionRows) do
            local prefix, base = spec[1], spec[2]
            if row == 1 then prefix, base = MainButton() end
            local command = DFUI.ActionBindingCommands[prefix]
            for i = 1, 12 do
                local slot, btn = ActionSlot(prefix, base, i)
                local key = record(slot)
                if key then
                    current[key] = true
                    if btn then buttons[btn] = key end
                    local first, second = GetBindingKey(command .. i)
                    local function add(binding)
                        if not binding or binding == "" then return end
                        local label = GetBindingText and GetBindingText(binding, "KEY_") or binding
                        if not label or label == "" then label = binding end
                        if not map[key] then map[key] = label end
                        local list = keys[key] or {}
                        for _, text in ipairs(list) do if text == label then return end end
                        table.insert(list, label)
                        keys[key] = list
                    end
                    add(first)
                    add(second)
                end
            end
        end
        for slot = 1, ACTION_SLOTS do
            if not seen[slot] then record(slot) end
        end
        self.currentActions = current
        -- 动作换格时鼠标可能没有移动，原来的反向高亮仍需重新匹配。
        if self.ResetActionHover then self:ResetActionHover() end
        self.actionBindMap, self.actionButtons, self.actionKeys = map, buttons, keys
        self.placed, self.placedNames, self.placedRanks = placed, placedNames, ranks
    end

    -- 不把其他等级的按键当成当前技能的快捷键。
    local function PlacementHint(btn)
        if btn.bookType ~= BOOKTYPE_SPELL or not btn.spellIndex or btn.isPassive then return end
        local name, id = btn.rawName, btn.bindingID
        if spellbook.placed[id] or spellbook.placed[btn.bindingFallback] then
            local current = spellbook.currentActions
            if current and not current[id] and not current[btn.bindingFallback] then
                return DFUI.L("已放在其他动作条分页或姿态栏")
            end
            if not btn.keyText then return DFUI.L("未设置快捷键") end
            return
        end
        if spellbook.placed[name] then return DFUI.L("动作条上的技能等级未知") end
        local ranks = spellbook.placedRanks and spellbook.placedRanks[name]
        if not ranks then return DFUI.L("拖动图标添加到动作条"), true end
        if ranks[2] then return DFUI.L("动作条上有其他等级的技能") end
        local rank = string.sub(ranks[1], string.len(name)+2)
        if tonumber(rank) then rank = rank .. DFUI.L(" 级") end
        local keys = spellbook.actionKeys[ranks[1]]
        return DFUI.L("动作条上是").." " .. rank .. (keys and ("（" .. keys[1] .. "）") or "")
    end

    local function SpellHint(btn)
        local visible, petKey
        if not btn.isPassive and spellbook.SelectAction then
            visible, petKey = spellbook:SelectAction(btn)
        end
        local key = petKey or btn.keyText
        if key and not btn.isPassive then
            -- 多个位置、双键都在快捷绑定面板中查看，悬停只给出常用按键。
            local keys = spellbook.actionKeys[btn.bindingID] or spellbook.actionKeys[btn.bindingFallback]
            if keys and (keys[3] or DFUI.MeasureWidth(key,style.face,style.dense/bookScale)>160) then key=keys[1] end
            return DFUI.L("快捷键").."  " .. key
        end
        if visible then return DFUI.L("Alt + 左键设置快捷键") end
        if btn.placementHint and not btn.canPlace and not btn.category then return btn.placementHint end
        if btn.sourceSpell and btn.sourceSpell.nextRankLevel then
            return string.format(L.NEXT_RANK_REQUIREMENT, btn.sourceSpell.nextRankLevel)
        end
        if btn.category then
            if btn.bookType==BOOKTYPE_SPELL and not btn.isPassive then return btn.category .. " · "..DFUI.L("右键查看原页") end
            return btn.category
        end
        if btn.canPlace and spellbook.PickupAction and locked() then return DFUI.L("按住 Shift 拖到动作条") end
        return btn.placementHint
    end

    -- 只压紧显示用的中文等级，施法校验和快捷键匹配仍使用原始等级。
    local function SubtitleRank(rank)
        if not rank then return nil end
        rank = string.gsub(rank, "等级%s+(%d+)", "等级%1")
        rank = string.gsub(rank, "等級%s+(%d+)", "等級%1")
        return rank
    end

    -- 副标题只显示技能信息。动作条位置与快捷键状态留在悬停提示中。
    local function LearnedSubtitle(btn)
        local spell = btn.sourceSpell
        if spell.isPassive then return end
        if spell.variant then return spell.variant end
        local rank = SubtitleRank(spell.rank)
        if rank == "" or rank == "Passive" or rank == "Racial" or rank == "Racial Passive" then rank = nil end
        if spell.nextRankLevel then
            local nextLevel = string.format(L.NEXT_RANK_AT, spell.nextRankLevel)
            local text = rank and (rank .. " " .. nextLevel) or nextLevel
            if DFUI.MeasureWidth(text, btn.rank) <= COLUMN_SPACING - 70 then return text end
        end
        if btn.bookType ~= BOOKTYPE_SPELL then return rank end
        local tag = btn.category
        if not tag then return rank end
        if not rank then return tag end
        local text = rank .. " · " .. tag
        if DFUI.MeasureWidth(text, btn.rank) <= COLUMN_SPACING - 70 then return text end
        local _, _, number = string.find(rank, "(%d+)%s*$")
        if number then
            local short = number .. DFUI.L("级").." · " .. string.gsub(tag, " ", "")
            if DFUI.MeasureWidth(short, btn.rank) <= COLUMN_SPACING - 70 then return short end
        end
        return rank
    end

    local function UpdateLearnedSubtitle(btn)
        local text = LearnedSubtitle(btn)
        if not text then btn.rank:Hide(); return end
        if btn.sourceSpell.nextRankLevel or btn.sourceSpell.variant then
            btn.rank:SetText(text)
        else
            btn.rank:SetText(DFUI.TruncateToWidth(text, COLUMN_SPACING - 70, btn.rank))
        end
        btn.rank:Show()
    end

    -- 10.1 SpellButton_Update：综合与收藏不提示。跨页搜索按技能来源判断。
    local function NeedsBarHighlight(btn)
        if not btn.spellIndex or btn.isPassive or btn.isForm or btn.isUnlearned then return false end
        if btn.bookType == BOOKTYPE_PET then
            if not GetPetActionInfo then return false end
            local key = BindingID(btn.spellName, btn.spellRank)
            for i = 1, (NUM_PET_ACTION_SLOTS or 10) do
                local name, rank, _, token = GetPetActionInfo(i)
                if name and not token and BindingID(name, rank) == key then return false end
            end
            return true
        end
        local index = btn.sourceSpell.tabIndex
        local tab = spellbook.sideByIndex[index]
        if not tab or index == 1 or tab.dfuiKind then return false end
        return not (spellbook.placed[btn.bindingID] or spellbook.placed[btn.bindingFallback]
            or spellbook.placed[btn.rawName])
    end

    local function UpdateBinding(btn)
        if filling and btn.bookType~=BOOKTYPE_PET then
            btn.keyText,btn.placementHint,btn.canPlace=nil,nil,nil
            btn.bindKey:Hide()
            btn.activeRim:Hide()
            return
        end
        local map = spellbook.actionBindMap
        local key = map[btn.bindingID] or map[btn.bindingFallback]
        local bindings = spellbook.actionKeys or {}
        local list = bindings[btn.bindingID] or bindings[btn.bindingFallback]
        btn.keyText = list and table.concat(list, " / ") or key
        btn.placementHint, btn.canPlace = PlacementHint(btn)
        if NeedsBarHighlight(btn) then btn.activeRim:Show() else btn.activeRim:Hide() end
        if key then
            local compact = string.gsub(string.gsub(key, "MOUSEWHEELUP", DFUI.L("滚上")), "MOUSEWHEELDOWN", DFUI.L("滚下"))
            btn.bindKey:SetText(DFUI.TruncateToWidth(compact, 49, btn.bindKey))
            btn.bindKey:Show()
        else
            btn.bindKey:Hide()
        end
    end

    -- 一帧中可能有十几个换槽事件。只扫描变动槽，只刷新当前页的键位。
    local function FlushBindings()
        spellbook:SetScript("OnUpdate", nil)
        local changed = spellbook.dirtySlots
        if spellbook.refreshAllBindings then changed = nil end
        spellbook.dirtySlots, spellbook.refreshAllBindings = nil, nil
        if not spellbook:IsShown() then return end
        -- A new book snapshot also rebuilds the complete binding map.
        -- Consume both jobs together without touching the description worker.
        if bookDirty then
            bookDirty=nil
            syncTabs()
            if not stageBook() then finishOpen() end
            return
        end
        spellbook:RebuildActionBindMap(changed)
        refreshBindings()
    end
    refreshBindings = function()
        if spellbook.unplaced and spellbook.bookType == BOOKTYPE_SPELL then
            spellbook:UpdateSpellDisplay()
            return
        end
        local hovered = spellbook.hovered
        local oldKey, oldHint = hovered and hovered.keyText, hovered and hovered.placementHint
        for _, btn in ipairs(spellbook.spellButtons) do
            if btn:IsShown() then UpdateBinding(btn) end
        end
        if hovered then
            spellbook:UpdateActionMarks()
            if (oldKey ~= hovered.keyText or oldHint ~= hovered.placementHint)
                and GameTooltip:IsOwned(hovered.iconBtn) then hovered:ShowTooltip() end
        end
    end

    -- Octo returns nil for active spells. Only scan on missing or failing API.
    local function ReadPassive(spellIndex, bookType, rank, name)
        if not spellIndex then return false end
        if IsSpellPassive then
            local ok, passive = pcall(IsSpellPassive, spellIndex, bookType)
            if ok then return passive and passive ~= 0 or false end
        end
        if rank and (string.find(rank, "Passive") or string.find(rank, "被动")) then return true end
        local entry = name and passives[spellIndex]
        if entry and entry.name == name and entry.rank == rank then return entry.value end
        local scanner = DFUI_Libs.libtipscan:GetScanner("SpellPassive")
        scanner:SetSpell(spellIndex, bookType or BOOKTYPE_SPELL)
        local value = (scanner:FindText("被动") or scanner:FindText("Passive")) and true or false
        -- Never retain pet data or a tooltip which has not loaded yet.
        if name and (value or (scanner:NumLines() or 0) > 0) then
            passives[spellIndex] = {name=name, rank=rank, value=value}
        end
        return value
    end

    local function resolvePassive(spell)
        if spell.pendingPassive then
            spell.isPassive=ReadPassive(spell.index,BOOKTYPE_SPELL,spell.rank,spell.rawName)
            spell.pendingPassive=nil
        end
        return spell.isPassive
    end

    local warmSlot, index, scanningTab, completedTab = 1, 1
    local function prepareTab()
        -- The native passive API needs no tooltip warmup.
        if IsSpellPassive or type(spellbook.selectedTabIndex) ~= "number" or spellbook.bookType ~= BOOKTYPE_SPELL then return true end
        if completedTab==spellbook.selectedTabIndex then return true end
        if scanningTab ~= spellbook.selectedTabIndex then
            scanningTab, index = spellbook.selectedTabIndex, 1
        end
        local _, _, offset, count = GetSpellTabInfo(spellbook.selectedTabIndex)
        if not offset or not count then return true end
        while index<=count do
            local id = offset + index
            index = index + 1
            local name, rank = GetSpellName(id, BOOKTYPE_SPELL)
            local entry = passives[id]
            if name and not (entry and entry.name==name and entry.rank==rank) then
                ReadPassive(id, BOOKTYPE_SPELL, rank, name)
                return
            end
        end
        completedTab=scanningTab
        return true
    end
    -- The normal list is in book order. Only the visible page needs passive
    -- flags before it is clickable. Active-only filtering needs the entire tab.
    preparePage = function()
        if IsSpellPassive or spellbook.bookType==BOOKTYPE_PET then return true end
        if not filterShowPassive then return prepareTab() end
        local rows=spellbook:GetFilteredSpells()
        local page=math.min(spellbook.currentPage,math.max(1,math.ceil(table.getn(rows)/BUTTONS_PER_PAGE)))
        for i=(page-1)*BUTTONS_PER_PAGE+1,page*BUTTONS_PER_PAGE do
            local spell=rows[i]
            if spell and spell.pendingPassive then resolvePassive(spell) return end
        end
        return true
    end
    prepareBook = function()
        if filling and not prepareTab() then return end
        if warmSlot <= ACTION_SLOTS then
            ReadAction(warmSlot, true)
            warmSlot = warmSlot + 1
            return
        end
        return filling~=nil or prepareTab()
    end
    local function prepareHiddenBook()
        if spellbook:IsShown() then return true end
        if table.getn(spellbook.spellButtons)<BUTTONS_PER_PAGE then
            spellbook:AddPageButton()
            return
        end
        if prepareBook() then ready=true return true end
    end
    DFUI:PreparePanel(prepareHiddenBook)
    local function resetWarmup(spellsChanged)
        -- A page/form change invalidates bindings, never the passive scan.
        -- Restart the phased action walk instead of rescanning in finishOpen.
        warmSlot=1
        if spellsChanged then
            ready,index,completedTab=nil,1,nil
        end
        if not spellbook:IsShown() then
            ready=nil
            DFUI:PreparePanel(prepareHiddenBook,true)
        end
    end

    -- 收集技能数据
    function spellbook:CollectSpells(tabIndex, bookType)
        local spellData = {}
        bookType = bookType or BOOKTYPE_SPELL

        if bookType == BOOKTYPE_PET then
            local hasPetSpells, petToken = HasPetSpells()
            if type(hasPetSpells) == "number" then
                for i = 1, hasPetSpells do
                    local spellName, spellRank = GetSpellName(i, BOOKTYPE_PET)
                    if spellName then
                        table.insert(spellData, {
                            index = i,
                            name = spellName,
                            rank = spellRank,
                            variant = nil,
                            variantRank = 0,
                            texture = GetSpellTexture(i, BOOKTYPE_PET),
                            isPassive = ReadPassive(i, BOOKTYPE_PET, spellRank),
                            isRacial = false,
                            tabIndex = tabIndex
                        })
                    end
                end
            end
        elseif tabIndex then
            local name, texture, offset, numSpells = GetSpellTabInfo(tabIndex)
            if type(offset) ~= "number" or type(numSpells) ~= "number" then return spellData end
            spellData.category = CleanTurtleTabName(name)
            local unlearnedData = DFUI.GetSpellbookUnlearned and DFUI:GetSpellbookUnlearned() or nil
            local names = {}
            for i = 1, numSpells do
                local spellIndex = offset + i
                local spellName, spellRank = GetSpellName(spellIndex, BOOKTYPE_SPELL)
                if spellName then
                    local variant = nil
                    local cleanName = spellName
                    local variantStart, variantEnd = string.find(spellName, "%((.-)%)")
                    if variantStart then
                        variant = string.sub(spellName, variantStart + 1, variantEnd - 1)
                        cleanName = string.sub(spellName, 1, variantStart - 1)
                        -- 去除尾部空白
                        cleanName = string.gsub(cleanName, "%s+$", "")
                    end
                    local variantRank = 3
                    if variant == "Minor" then
                        variantRank = 1
                    elseif variant == "Lesser" then
                        variantRank = 2
                    elseif variant == "Greater" then
                        variantRank = 4
                    elseif variant == "Major" then
                        variantRank = 5
                    end
                    local isRacial = spellRank and string.find(spellRank, "Racial")
                    local duplicate = names[spellName]
                    local id = BindingID(spellName, spellRank)
                    if duplicate then
                        duplicate.bindingFallback = nil
                        if duplicate.bindingID == spellName then duplicate.bindingID = nil end
                        if id == spellName then id = nil end
                    end
                    local entry = {
                        bindingID = id,
                        bindingFallback = not duplicate and spellName or nil,
                        index = spellIndex,
                        name = cleanName,
                        rawName = spellName,
                        rank = spellRank,
                        variant = variant,
                        variantRank = variantRank,
                        texture = GetSpellTexture(spellIndex, BOOKTYPE_SPELL),
                        pendingPassive = true,
                        isRacial = isRacial,
                        tabIndex = tabIndex,
                        -- 已学法术若有更高未学 rank，标注其所需角色等级
                        nextRankLevel = unlearnedData and unlearnedData.nextRank[cleanName] or nil,
                    }
                    if not filling or IsSpellPassive or not filterShowPassive or self.unplaced then resolvePassive(entry) end
                    names[spellName] = entry
                    table.insert(spellData, entry)
                end
            end
            -- 追加该 tab 的未学法术（置灰伪记录，index=nil）
            if unlearnedData and unlearnedData.byTab[tabIndex] then
                for _, u in ipairs(unlearnedData.byTab[tabIndex]) do
                    table.insert(spellData, u)
                end
            end
        end
        -- Entries arrive in book order. Fold ranks within each tab only.
        local latest = {}
        for _, spell in ipairs(spellData) do
            if not spell.isUnlearned then
                local name = spell.rawName or spell.name
                spell.searchName = string.lower(name)
                if latest[name] then latest[name].lowerRank = true end
                latest[name] = spell
            end
        end
        return spellData
    end

    -- 7. 创建技能按钮
    local function UpdateAutocast(btn)
        local allowed, enabled
        if btn.bookType == BOOKTYPE_PET and btn.spellIndex and not btn.isPassive and GetSpellAutocast then
            allowed, enabled = GetSpellAutocast(btn.spellIndex, BOOKTYPE_PET)
        end
        if not allowed or allowed == 0 then
            if btn.autoBorder then btn.autoBorder:Hide(); btn.autoGlow:Hide() end
            return
        end
        if not btn.autoBorder then
            local border = btn.iconBtn:CreateTexture(nil, "OVERLAY")
            border:SetTexture("Interface\\Buttons\\UI-AutoCastableOverlay")
            border:SetWidth(64); border:SetHeight(64)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 0, 0)
            local glow = CreateFrame("Model", nil, btn.iconBtn)
            glow:SetModel("Interface\\Buttons\\UI-AutoCastButton.mdx")
            glow:SetWidth(38); glow:SetHeight(38)
            glow:SetScale(1.22)
            glow:SetPoint("CENTER", btn.iconBtn, "CENTER", 1, 1)
            btn.autoBorder, btn.autoGlow = border, glow
        end
        btn.autoBorder:Show()
        if enabled and enabled ~= 0 then btn.autoGlow:Show() else btn.autoGlow:Hide() end
    end

    -- Compare all edges in tooltip units. Keep the tooltip off the page when
    -- either side has room, including the protruding category tabs.
    local function PlaceSpellTip(owner)
        local tip = GameTooltip
        local left, right, top = spellbook:GetLeft(), spellbook:GetRight(), owner:GetTop()
        if not left or not right or not top then return end
        local scale = tip:GetEffectiveScale()
        local bookScale = spellbook:GetEffectiveScale() / scale
        local rootScale = UIParent:GetEffectiveScale() / scale
        local sw, sh = UIParent:GetWidth() * rootScale, UIParent:GetHeight() * rootScale
        local w, h = tip:GetWidth(), tip:GetHeight()
        if w <= 0 or h <= 0 or sw <= 0 or sh <= 0 then return end
        left, right = left * bookScale, right * bookScale
        for _, tab in ipairs(spellbook.rightTabs) do
            if tab:IsShown() then right = right + (tab:GetWidth() + 4) * bookScale; break end
        end
        local gap, pad = 10, 6
        local x = right + gap
        local y = top * owner:GetEffectiveScale() / scale - h
        if x + w > sw - pad then
            if left - gap - w >= pad then
                x = left - gap - w
            else
                -- Narrow screen: prefer the edge opposite the hovered entry.
                local iconX = (owner:GetLeft() or 0) * owner:GetEffectiveScale() / scale
                x = iconX < sw / 2 and sw - w - pad or pad
                local rowTop = y + h
                local rowBottom = rowTop - owner:GetHeight() * owner:GetEffectiveScale() / scale
                if rowTop + gap + h <= sh - pad then y = rowTop + gap
                elseif rowBottom - gap - h >= pad then y = rowBottom - gap - h end
            end
        end
        tip:ClearAllPoints()
        tip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT",
            math.max(pad, math.min(x, sw - w - pad)), math.max(pad, math.min(y, sh - h - pad)))
    end

    local SQUARE_GLOW = "Interface\\Buttons\\ButtonHilight-Square"

    local function PassiveSubtitle(spell,btn)
        local text = SubtitleRank(spell.rank)
        if text == "Racial Passive" or text == "Racial" then
            local title=L.PASSIVE.." · "..L.RACIAL
            if DFUI.MeasureWidth(title,btn.passive)>COLUMN_SPACING-70 then title=L.PASSIVE.."/"..L.RACIAL end
            return title
        elseif not text or text == "" or text == "Passive" or text == L.PASSIVE or text == "被动" or text == "被动技能" then
            text = spell.variant
        end
        if not text or text == "" or text == "Passive" or text == "被动技能" then return L.PASSIVE end
        if string.find(text,"被动",1,true) or string.find(text, L.PASSIVE, 1, true) or string.find(text, "Passive", 1, true) then return text end
        return L.PASSIVE .. " · " .. text
    end

    local function SetSpellArt(btn, texture)
        btn.icon:SetTexture(texture or "")
        -- 所有已学技能共用金花纹框。被动只限制操作，保留悬停提示。
        local state = btn.isUnlearned and "unlearned" or "learned"
        if btn.artState == state then return end
        btn.artState = state
        local border = btn.border
        border:ClearAllPoints()
        -- 10.1 SpellButtonTemplate 的 SlotFrame / UnlearnedSlotFrame 原始尺寸和锚点。
        border:SetWidth(70)
        if btn.isUnlearned then
            border:SetTexCoord(1/256, 71/256, 180/256, 239/256)
            border:SetHeight(59)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 1.5, -3)
        else
            border:SetTexCoord(1/256, 71/256, 113/256, 178/256)
            border:SetHeight(65)
            border:SetPoint("CENTER", btn.iconBtn, "CENTER", 1.5, 0)
        end
    end

    function spellbook:CreateSpellButton(parent)
        local container = CreateFrame("Frame", nil, parent)
        container:SetWidth(COLUMN_SPACING)
        container:SetHeight(60)

        local iconBtn = CreateFrame("Button", nil, container)
        iconBtn:SetWidth(37)
        iconBtn:SetHeight(37)
        iconBtn:SetPoint("LEFT", container, "LEFT", 5, 5)
        -- Include the label, leaving 5 UI units on either side of the column.
        iconBtn:SetHitRectInsets(0, 47 - COLUMN_SPACING, 0, 0)
        container.iconBtn = iconBtn

        iconBtn.cooldown = CreateFrame("Model", nil, iconBtn, "CooldownFrameTemplate")
        iconBtn.cooldown.dfuiSource = "dfui"
        iconBtn.cooldown:SetAllPoints(iconBtn)

        local icon = iconBtn:CreateTexture(nil, "BORDER")
        icon:SetAllPoints(iconBtn)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        container.icon = icon

        container.border = iconBtn:CreateTexture(nil, "ARTWORK")
        container.border:SetTexture(TEX .. "panels\\spellbook_retail_parts.blp")

        -- 10.1 UiTextureAtlasMember 2673，bags-newitem，原图 969828 仅转封装。
        local rim = iconBtn:CreateTexture(nil, "OVERLAY")
        rim:SetTexture(TEX .. "panels\\spellbook_retail_bags.tga")
        rim:SetTexCoord(209/512, 253/512, 46/256, 90/256)
        rim:SetBlendMode("ADD")
        rim:SetWidth(48)
        rim:SetHeight(48)
        rim:SetPoint("CENTER", iconBtn, "CENTER", 0, 0)
        rim:Hide()
        container.activeRim = rim

        local casting = iconBtn:CreateTexture(nil, "OVERLAY")
        casting:SetAllPoints(iconBtn)
        casting:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        casting:SetBlendMode("ADD")
        casting:Hide()
        container.casting = casting
        function container:SyncCast()
            if self.spellIndex and not self.isPassive and IsCurrentCast
                and IsCurrentCast(self.spellIndex, self.bookType) then casting:Show()
            else casting:Hide() end
        end
        function container:SyncCooldown()
            local start, duration, enable
            if self.spellIndex then
                start, duration, enable = GetSpellCooldown(self.spellIndex, self.bookType)
            end
            CooldownFrame_SetTimer(iconBtn.cooldown, start or 0, duration or 0, enable or 0)
            local color = (self.isUnlearned or enable == 0 or enable == false) and 0.4 or 1
            self.icon:SetVertexColor(color, color, color)
        end

        local highlight = iconBtn:CreateTexture(nil, "OVERLAY")
        highlight:SetTexture(SQUARE_GLOW)
        highlight:SetAllPoints(iconBtn)
        highlight:SetBlendMode("ADD")
        highlight:Hide()
        container.highlight = highlight

        -- Press replaces hover, without moving or enlarging the artwork.
        local pushedFlash = iconBtn:CreateTexture(nil, "OVERLAY")
        pushedFlash:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
        pushedFlash:SetAllPoints(iconBtn)
        pushedFlash:Hide()
        container.pushedFlash = pushedFlash

        -- 10.1 AbilityHighlight 原生蓝光，保留旧端新学提示的显隐时机。
        local newGlow = iconBtn:CreateTexture(nil, "OVERLAY")
        newGlow:SetTexture(TEX .. "panels\\spellbook_retail_highlight.blp")
        newGlow:SetBlendMode("ADD")
        newGlow:SetWidth(64)
        newGlow:SetHeight(64)
        newGlow:SetPoint("CENTER", iconBtn, "CENTER", 0, 0)
        newGlow:Hide()
        container.newGlow = newGlow

        -- 键位绑定提示（右下角小字，描边方便在任意图标底色上可读）
        local bindKey = container:CreateFontString(nil, "OVERLAY")
        style.Apply(bindKey, "stack", nil, bookScale)
        bindKey:SetJustifyH("RIGHT")
        bindKey:SetPoint("BOTTOMRIGHT", iconBtn, "BOTTOMRIGHT", -1, 2)
        bindKey:Hide()
        container.bindKey = bindKey

        -- 背板从列内 x=49 开始，止于本列文字右缘，避免跨列压到下一枚图标。
        for layer = 1, 2 do
            local textBg = container:CreateTexture(nil, "BACKGROUND")
            textBg:SetTexture(TEX .. "panels\\spellbook_retail_parts.blp")
            textBg:SetTexCoord(0.31250, 0.96484, 0.37109, 0.52344)
            textBg:SetWidth(155)
            textBg:SetHeight(39)
            textBg:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", -4, -1)
            container["textBg" .. layer] = textBg
        end

        local name = container:CreateFontString(nil, "OVERLAY")
        style.Apply(name, "rowMain", nil, bookScale)
        name:SetWidth(COLUMN_SPACING - 70)
        name:SetJustifyH("LEFT")
        name:SetHeight(18)
        container.name = name

        local passive = container:CreateFontString(nil, "OVERLAY")
        style.Apply(passive, "inkBody", nil, bookScale, style.small)
        passive:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        passive:Hide()
        container.passive = passive

        local racial = container:CreateFontString(nil, "OVERLAY")
        style.Apply(racial, "inkBody", nil, bookScale, style.small)
        racial:SetText(L.RACIAL)
        racial:Hide()
        container.racial = racial

        local rank = container:CreateFontString(nil, "OVERLAY")
        style.Apply(rank, "inkBody", nil, bookScale, style.small)
        rank:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        rank:SetWidth(COLUMN_SPACING - 70)
        rank:SetJustifyH("LEFT")
        rank:SetHeight(14)
        rank:Hide()
        container.rank = rank

        -- DF 10.1 的两层文字底纹常亮。翻页复用按钮时同步重置颜色、阴影和底纹。
        function container:UpdateSpellTextStyle(playerLevel)
            -- 训练师缓存只提供等级门槛，天赋和未知等级不按可训练处理。
            local meetsLevel = not self.talent and self.levelReq and self.levelReq > 0
                and playerLevel and playerLevel >= self.levelReq
            local locked = self.isUnlearned and not meetsLevel
            if locked then
                name:SetTextColor(style.Color("inkBody"))
                name:SetShadowOffset(0, 0)
            else
                -- 已学会的技能用金色，可以学习但还没学的用白色
                name:SetTextColor(unpack(self.isUnlearned and style.white or style.gold))
                style.Shadow(name)
            end
            self.textBg1:SetAlpha(locked and 0 or 1)
            self.textBg2:SetAlpha(locked and 0 or 1)
            return meetsLevel
        end

        function container:UpdateFeedback(pressed)
            local hover = spellbook.hovered == self and not self.isUnlearned
            if hover and not pressed then highlight:Show() else highlight:Hide() end
            if hover and pressed then pushedFlash:Show() else pushedFlash:Hide() end
        end

        function container:LeaveSpell()
            if spellbook.hovered == self then
                spellbook.hovered = nil
                spellbook:UpdateActionMarks()
            end
            self:UpdateFeedback(false)
            if GameTooltip:IsOwned(iconBtn) then GameTooltip:Hide() end
        end

        function container:IsCurrentEntry(locate)
            -- Never click through to a different spell between invalidation
            -- and paint. The player can act on the next, verified entry.
            if bookDirty then
                local name,rank,slot,kind=self.rawName,self.spellRank,self.spellIndex,self.bookType
                FlushBindings()
                if not self:IsShown() or not slot or name~=self.rawName or rank~=self.spellRank
                    or slot~=self.spellIndex or kind~=self.bookType then return false end
            end
            if locate and self.isUnlearned then return self.sourceSpell ~= nil end
            if self.isPassive or self.isUnlearned or not self.spellIndex then return false end
            local ok, name, rank = pcall(GetSpellName, self.spellIndex, self.bookType)
            if ok and self.bookType == spellbook.bookType and name and name == self.rawName and rank == self.spellRank then
                return true
            end
            self:LeaveSpell()
            spellbook.filtered = nil
            spellbook:UpdateSpellDisplay()
            return false
        end

        iconBtn:SetScript("OnMouseDown", function()
            if container.isPassive or container.isUnlearned then return end
            if arg1 == "RightButton" and container.bookType ~= BOOKTYPE_PET then return end
            container:UpdateFeedback(true)
        end)
        iconBtn:SetScript("OnMouseUp", function() container:UpdateFeedback(false) end)

        iconBtn:SetScript("OnClick", function()
            if arg1=="RightButton" and container.bookType==BOOKTYPE_SPELL and DFUI.Raid and DFUI.Raid.bindUntil then
                if GetTime()<=DFUI.Raid.bindUntil then
                    if container:IsCurrentEntry() then DFUI.Raid:BindClick(container) end
                    return
                end
                DFUI.Raid.bindUntil=nil
            end
            if arg1=="RightButton" and (IsShiftKeyDown() or (IsAltKeyDown and IsAltKeyDown())
                or (IsControlKeyDown and IsControlKeyDown())) then return end
            local locate = arg1 == "RightButton" and container.category and container.bookType == BOOKTYPE_SPELL
            if not container:IsCurrentEntry(locate) then return end
            if locate then
                spellbook:Locate(container.sourceSpell)
                return
            end
            if container.spellIndex and container.bookType then
                if arg1 == "RightButton" then
                    if container.bookType == BOOKTYPE_PET and GetSpellAutocast and ToggleSpellAutocast then
                        local index = container.spellIndex
                        local allowed = GetSpellAutocast(index, BOOKTYPE_PET)
                        if allowed and allowed ~= 0 then
                            ToggleSpellAutocast(index, BOOKTYPE_PET)
                            UpdateAutocast(container)
                        end
                    end
                    return
                end
                if spellbook.BindAction and IsAltKeyDown and IsAltKeyDown() and not IsShiftKeyDown() then
                    spellbook:BindAction(container)
                    return
                end
                if DFUI:InsertSpellLink(container.spellIndex, container.bookType) then return end
                if IsShiftKeyDown() then
                    if spellbook.PickupAction then spellbook:PickupAction(container) else PickupSpell(container.spellIndex, container.bookType) end
                    return
                end
                if (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown()) then return end
                CastSpell(container.spellIndex, container.bookType)
            end
            ClearNewSpellMark(container.markName)
            if container.newGlow then container.newGlow:Hide() end
        end)

        iconBtn:SetScript("OnDragStart", function()
            if not container:IsCurrentEntry() then return end
            container:LeaveSpell()
            if container.spellIndex and container.bookType then
                if spellbook.PickupAction then spellbook:PickupAction(container) else PickupSpell(container.spellIndex, container.bookType) end
            end
        end)

        iconBtn:SetScript("OnEnter", function()
            if spellbook.hovered and spellbook.hovered ~= container then spellbook.hovered:LeaveSpell() end
            spellbook.hovered = container
            container:UpdateFeedback(false)
            spellbook:UpdateActionMarks()
            container:ShowTooltip()
            ClearNewSpellMark(container.markName)
            if container.newGlow then container.newGlow:Hide() end
        end)
        function container:TalentCost()
            local data = self.talent
            if not data or not data.talentTab then return end
            local tree, _, spent = GetTalentTabInfo(data.talentTab)
            local gap = spent and data.pointsInTree and math.max(0, data.pointsInTree - spent)
            return tree, spent, gap
        end

        -- 只提示下一步。满足前置条件后，随天赋事件更新到下一项。
        function container:TalentHint()
            local data = self.talent
            if not data or not data.talentTab then return DFUI.L("请在天赋面板查看学习条件") end
            local tab, index = data.talentTab, data.talentIndex
            local tree, _, gap = self:TalentCost()
            if GetTalentPrereqs then
                local requirements = {GetTalentPrereqs(tab, index)}
                for pos = 1, table.getn(requirements), 3 do
                    local tier, column, complete = requirements[pos], requirements[pos+1], requirements[pos+2]
                    if tier and column and (not complete or complete == 0) then
                        for i = 1, GetNumTalents(tab) do
                            local name, _, row, col = GetTalentInfo(tab, i)
                            if row == tier and col == column and name then return string.format(DFUI.L("先将「%s」加满"),name) end
                        end
                        return string.format(DFUI.L("先加满第 %d 层第 %d 列的天赋"),tier,column)
                    end
                end
            end
            if gap and gap > 0 then return string.format(DFUI.L("在「%s」再投入 %d 点"),tree or DFUI.L("本系"),gap) end
            local free = UnitCharacterPoints and UnitCharacterPoints("player")
            if free == 0 then return DFUI.L("还需 1 个天赋点") end
            if not gap or not free or not GetTalentPrereqs then return DFUI.L("请在天赋面板查看学习条件") end
            return string.format(DFUI.L("在「%s」天赋中学习"),tree or DFUI.L("本系"))
        end
        function container:ShowTooltip()
            if not self.isUnlearned and (not self.spellIndex or not self.bookType) then return end
            local follow = DFUI:GetTempDB("Tooltip", "enabled") and DFUI:GetTempDB("Tooltip", "toolTipMouse")
            GameTooltip:SetOwner(iconBtn, follow and "ANCHOR_RIGHT" or "ANCHOR_NONE")
            if not follow then
                GameTooltip:ClearAllPoints()
                GameTooltip:SetPoint("TOPLEFT", spellbook, "TOPRIGHT", 10, 0)
            end
            local hint
            if container.isUnlearned then
                GameTooltip:SetText(container.spellName or "")
                local level = UnitLevel and UnitLevel("player")
                if container.levelReq and container.levelReq > 0 and (not level or level < container.levelReq) then
                    hint = string.format(L.REQUIRES_LEVEL, container.levelReq)
                elseif container.talent then
                    hint = container:TalentHint()
                else
                    hint = DFUI.L("向职业训练师确认学习条件")
                end
            else
                GameTooltip:SetSpell(container.spellIndex, container.bookType)
                hint = SpellHint(container)
                if SUPERWOW_VERSION and DFUI.Raid and DFUI.Raid.BindClick and not container.isPassive and container.bookType==BOOKTYPE_SPELL then
                    GameTooltip:AddLine(DFUI.L("/dfcast bind 设置团队点击施法"),.53,.92,.98,1)
                end
            end
            if hint then GameTooltip:AddLine(hint, .53, .92, .98, 1) end
            GameTooltip:Show()
            if not follow and GameTooltip:IsOwned(iconBtn) then PlaceSpellTip(iconBtn) end
        end

        local function LeaveSpell() container:LeaveSpell() end
        iconBtn:SetScript("OnLeave", LeaveSpell)
        iconBtn:SetScript("OnHide", LeaveSpell)
        DFUI.GuardPanelPress(iconBtn,function()
            return container.spellIndex,container.bookType,container.rawName,container.spellRank,
                container.isUnlearned,container.category
        end)
        iconBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        iconBtn:RegisterForDrag("LeftButton")

        return container
    end

    function spellbook:AddPageButton()
        local i=table.getn(self.spellButtons)+1
        local btn = self:CreateSpellButton(contentHost)
        btn:Hide()
        -- Dragonflight SpellButton1/2 的 ID 为 1/7，先向下读完左列再读右列。
        local row = math.mod(i - 1, BUTTONS_PER_PAGE / 2)
        local col = math.floor((i - 1) / (BUTTONS_PER_PAGE / 2))
        btn:SetPoint("TOPLEFT", spellbook, "TOPLEFT", 88 + col * COLUMN_SPACING, -59 - row * ROW_SPACING)
        table.insert(spellbook.spellButtons, btn)
    end

    -- 8. 翻页系统
    local pageText = style.Apply(contentHost:CreateFontString(nil, "OVERLAY"), "inkBody", nil, bookScale)
    pageText:SetJustifyH("RIGHT")
    pageText:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -110, 38)  -- retail 精确
    spellbook.pageText = pageText

    local prevBtn, nextBtn, hoveredPage

    -- Only scan learned entries on explicit description searches. Keep this worker
    -- separate from the OnUpdate used to coalesce action slot notifications.
    do
        local worker = CreateFrame("Frame", nil, spellbook)
        spellbook.descriptionWorker = worker
        worker:Hide()
        function worker:Reset()
            self:Hide()
            self.pending, self.pos = {}, 1
        end
        function worker:Queue(spell)
            table.insert(self.pending, spell)
            self:Show()
        end
        local function description(spell)
            local tip = DFUI_Libs.libtipscan:GetScanner("SpellBookDescription")
            tip:SetSpell(spell.index, spellbook.bookType)
            local lines = {}
            for i = 2, tip:NumLines() do
                local left, right = tip:GetLine(i)
                if left then table.insert(lines, left) end
                if right then table.insert(lines, right) end
            end
            return string.lower(table.concat(lines, "\n"))
        end
        worker:SetScript("OnUpdate", function()
            for i = 1, 6 do
                local spell = worker.pending[worker.pos]
                if not spell then
                    worker:Reset()
                    spellbook.cachedQuery = nil
                    spellbook:UpdateSpellDisplay()
                    return
                end
                local ok, text = pcall(description, spell)
                spell.description = ok and text or ""
                worker.pos = worker.pos + 1
            end
        end)
        function spellbook:MatchPriority(spell, name, query)
            if query == "" then return 1 end
            local text = spell.searchName or string.lower(name)
            if text == query then return 1 end
            if string.find(text, query, 1, true) then return 2 end
            if not self.includeDescription or not spell.index then return false end
            if spell.description == nil then worker:Queue(spell); return false end
            if string.find(spell.description, query, 1, true) then return 3 end
        end
    end

    -- Keep original spell indices and never mix the player and pet books.
    function spellbook:GetFilteredSpells()
        local query = self.query or ""
        local pet = self.bookType == BOOKTYPE_PET
        local onlyMissing = not pet and self.unplaced
        if not self.filtered then
            EnsureBaseline()
            self.tabCache = {}
        elseif self.cachedTab == self.selectedTabIndex and self.cachedBook == self.bookType
            and self.cachedPassive == filterShowPassive and self.cachedRanks == filterShowRanks
            and self.cachedQuery == query and self.cachedMissing == onlyMissing
            and (not onlyMissing or self.cachedPlacement == self.placed) then
            return self.filtered
        end

        self.descriptionWorker:Reset()
        -- 《无限》按全名、名称包含、说明分组。组内保持书中顺序，异步说明结果只追加。
        local matches = {{}, {}, {}}
        local future = {}
        self.learnedCount = 0
        local function appendTab(tab)
            if not tab then return end
            local rows = self.tabCache[tab]
            if not rows then
                rows = self:CollectSpells(tab, self.bookType)
                self.tabCache[tab] = rows
            end
            for _, spell in ipairs(rows) do
                local name = spell.rawName or spell.name
                if (filterShowPassive or not resolvePassive(spell)) and (filterShowRanks or not spell.lowerRank)
                    and (not onlyMissing or (not spell.isUnlearned and not resolvePassive(spell)
                        and not self.placed[name] and not self.placed[spell.bindingID]
                        and (filterShowRanks or not self.placedNames[name]))) then
                    local priority = self:MatchPriority(spell, name, query)
                    if priority then
                        if spell.isUnlearned then
                            future[priority] = future[priority] or {}
                            table.insert(future[priority], spell)
                        else
                            self.learnedCount = self.learnedCount + 1
                            table.insert(matches[priority], spell)
                        end
                    end
                end
            end
        end
        if not pet and query ~= "" then
            for i = 1, (GetNumSpellTabs() or 0) do appendTab(i) end
        else
            appendTab(self.selectedTabIndex)
        end
        local results = {}
        for i, group in ipairs(matches) do
            for _, spell in ipairs(group) do table.insert(results, spell) end
            if future[i] then
                for _, spell in ipairs(future[i]) do table.insert(results, spell) end
            end
        end
        self.filtered = results
        self.cachedTab, self.cachedBook = self.selectedTabIndex, self.bookType
        self.cachedPassive, self.cachedRanks = filterShowPassive, filterShowRanks
        self.cachedQuery, self.cachedMissing, self.cachedPlacement = query, onlyMissing, self.placed
        return results
    end

    -- 形态仍可施放、拖动，只收起亮金内缘。
    local formNames = {}
    function spellbook:UpdateSpellDisplay()
        if self.inProfessions then return end
        if filling and self.unplaced and self.bookType==BOOKTYPE_SPELL then
            filling="spells"
            for _,btn in ipairs(self.spellButtons) do btn:Hide() end
            self.pageText:SetText(DFUI.L("正在加载…"))
        end
        if filling=="spells" then return end
        if self.ResetActionHover then self:ResetActionHover() end
        if self.locator then self.locator:Hide() end
        for name in pairs(formNames) do formNames[name] = nil end
        if self.bookType == BOOKTYPE_SPELL and GetNumShapeshiftForms and GetShapeshiftFormInfo then
            for i = 1, (GetNumShapeshiftForms() or 0) do
                local _, name = GetShapeshiftFormInfo(i)
                if name then formNames[name] = true end
            end
        end
        local filteredSpells = self:GetFilteredSpells()
        self:UpdateSearchControls(table.getn(filteredSpells))
        spellbook.maxPages = math.ceil(table.getn(filteredSpells) / BUTTONS_PER_PAGE)
        if spellbook.maxPages < 1 then spellbook.maxPages = 1 end
        if _G.DFUI_SBDBG then
            DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[SBDBG]|r tab=" .. tostring(spellbook.selectedTabIndex)
                .. " 已学=" .. self.learnedCount
                .. " 未学=" .. (table.getn(filteredSpells) - self.learnedCount)
                .. " 合计=" .. table.getn(filteredSpells) .. " 页=" .. spellbook.maxPages
                .. " 当前页=" .. spellbook.currentPage .. " showRanks=" .. tostring(filterShowRanks))
        end
        if spellbook.currentPage > spellbook.maxPages then
            spellbook.currentPage = spellbook.maxPages
        end

        local key = self.tabNames[self.selectedTabIndex]
        if key and self.query == "" and (self.bookType == BOOKTYPE_PET or not self.unplaced) then
            self.pages[key] = self.currentPage
        end
        SpellBookFrame.bookType = self.bookType
        if self.bookType == BOOKTYPE_SPELL then self.playerTab = key end
        local startIndex = (spellbook.currentPage - 1) * BUTTONS_PER_PAGE + 1
        local playerLevel = UnitLevel("player")
        for i=table.getn(self.spellButtons)+1,BUTTONS_PER_PAGE do self:AddPageButton() end
        for i, btn in ipairs(spellbook.spellButtons) do
            local spell = filteredSpells[startIndex + i - 1]
            if spell then
                btn.name:SetText(DFUI.TruncateToWidth(spell.name, COLUMN_SPACING - 70, btn.name))
                btn.spellRank = spell.rank
                btn.spellIndex = spell.index
                btn.bookType = spellbook.bookType
                btn.spellName = spell.name
                btn.rawName = spell.rawName or spell.name
                btn.sourceSpell = spell
                local group = self.tabCache[spell.tabIndex]
                btn.category = self.query ~= "" and group and group.category or nil

                btn.isUnlearned = spell.isUnlearned
                btn.levelReq = spell.levelReq
                btn.talent = spell.isTalent and spell or nil
                btn.meetsLevel = btn:UpdateSpellTextStyle(playerLevel)

                -- Use the original name, including parenthesized variants. Only the highest rank owns the mark.
                btn.markName = spellbook.bookType == BOOKTYPE_SPELL and spell.index
                    and not spell.lowerRank and btn.rawName or nil
                if btn.markName and newSpells[btn.markName] then btn.newGlow:Show()
                else btn.newGlow:Hide() end

                btn.isPassive = resolvePassive(spell)
                btn.isForm = formNames[btn.rawName]
                -- 主动和被动共用金框，翻页复用时单独恢复悬停强度。
                btn.highlight:SetAlpha(btn.isPassive and .26 or .65)
                btn.bindingID, btn.bindingFallback = spell.bindingID, spell.bindingFallback
                UpdateBinding(btn)

                SetSpellArt(btn, spell.texture)
                btn:SyncCooldown()
                local lastAnchor = btn.name
                btn:SyncCast()
                btn:UpdateFeedback(false)
                UpdateAutocast(btn)
                if spell.isPassive then
                    btn.passive:SetText(DFUI.TruncateToWidth(PassiveSubtitle(spell,btn), COLUMN_SPACING - 70, btn.passive))
                    btn.passive:Show()
                else
                    btn.passive:Hide()
                end
                if spell.isRacial and not spell.isPassive then
                    btn.racial:ClearAllPoints()
                    btn.racial:SetPoint("TOPLEFT", lastAnchor, "BOTTOMLEFT", 0, -3)
                    btn.racial:Show()
                    lastAnchor = btn.racial
                else
                    btn.racial:Hide()
                end
                btn.rank:ClearAllPoints()
                btn.rank:SetPoint("TOPLEFT", lastAnchor, "BOTTOMLEFT", 0, -3)
                if spell.isUnlearned then
                    if not spell.levelReq or spell.levelReq <= 0 then
                        btn.rank:SetText(DFUI.L("未学习"))
                    elseif spell.isTalent then
                        local _, _, gap = btn:TalentCost()
                        if gap and gap > 0 and playerLevel and playerLevel >= spell.levelReq then
                            btn.rank:SetText(string.format(DFUI.L("本系还需投入%d点"),gap))
                        else
                            btn.rank:SetText(string.format(L.LEARN_AT_LEVEL_TALENT, spell.levelReq))
                        end
                    elseif btn.meetsLevel then
                        btn.rank:SetText(L.LEVEL_MET)
                    else
                        btn.rank:SetText(string.format(L.LEARN_AT_LEVEL, spell.levelReq))
                    end
                    btn.rank:Show()
                else
                    UpdateLearnedSubtitle(btn)
                end
                local offset = (btn.passive:IsShown() or btn.racial:IsShown() or btn.rank:IsShown()) and 8 or 0
                btn.name:ClearAllPoints()
                btn.name:SetPoint("LEFT", btn.iconBtn, "RIGHT", 7, offset)

                btn:Show()
                if self.hovered == btn then
                    self:UpdateActionMarks()
                    if GameTooltip:IsOwned(btn.iconBtn) then btn:ShowTooltip() end
                end
            else
                if self.hovered == btn then btn:LeaveSpell() end
                btn.sourceSpell, btn.category = nil, nil
                btn.spellIndex = nil
                btn.bookType = nil
                btn.bindingID, btn.bindingFallback = nil, nil
                btn.isPassive = nil
                btn.isUnlearned = nil
                btn.levelReq, btn.talent, btn.meetsLevel = nil, nil, nil
                btn.placementHint, btn.keyText, btn.canPlace = nil, nil, nil
                btn:Hide()
            end
        end

        pageText:SetText(string.format(L.PAGE_FMT, spellbook.currentPage, spellbook.maxPages))

        if spellbook.currentPage <= 1 then
            prevBtn:Disable()
        else
            prevBtn:Enable()
        end

        if spellbook.currentPage >= spellbook.maxPages then
            nextBtn:Disable()
        else
            nextBtn:Enable()
        end
        if (hoveredPage==prevBtn and self.currentPage<=1) or
            (hoveredPage==nextBtn and self.currentPage>=self.maxPages) then
            hoveredPage=nil
            DFUI.Motion.pageCorner(contentHost,false)
        end
    end

    -- 9. 动态 Tab 系统（池化复用，避免帧泄漏）
    local tabPool = {}
    local tabPoolSize = 0

    local function ReuseTab(tab, spacing)
        -- 重新定位
        tab:ClearAllPoints()
        local numTabs = table.getn(spellbook.Tabs)
        if numTabs == 0 then
            tab:SetPoint("BOTTOMLEFT", spellbook, "BOTTOMLEFT", 8, -30)
        else
            tab:SetPoint("BOTTOMLEFT", spellbook.Tabs[numTabs], "BOTTOMRIGHT", (spacing or 4), 0)
        end
        tab:SetSelected(false)
        tab:Enable()
        tab:Show()
        table.insert(spellbook.Tabs, tab)
        return tab
    end

    local function AcquireTab(text, onClick, tabWidth, spacing)
        tabPoolSize = tabPoolSize + 1
        local tab = tabPool[tabPoolSize]
        if tab then
            ReuseTab(tab, spacing)
        else
            tab = spellbook:AddTab(text, function()
                if tab.dfOnClick then tab.dfOnClick() end
            end, tabWidth, spacing)
            tabPool[tabPoolSize] = tab
            tab:SetScript("OnEnter", function()
                tab:PaintLabel(true)
                if this.fullLabel ~= this.Text:GetText() then
                    GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
                    GameTooltip:SetText(this.fullLabel)
                    GameTooltip:Show()
                end
            end)
            local function leave()
                tab:PaintLabel()
                if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
            end
            tab:SetScript("OnLeave", leave)
            tab:SetScript("OnHide", leave)
            DFUI.GuardPanelPress(tab,function(b) return b.fullLabel,b.dfOnClick end)
        end
        tab.dfOnClick = onClick
        tab.fullLabel, tab.gap = text, spacing or 4
        return tab
    end

    local function FitTabs()
        local petTab = spellbook.petTab
        local count = table.getn(spellbook.Tabs) - 1
        local room = spellbook:GetWidth() - 24
        for i, tab in ipairs(spellbook.Tabs) do
            if i > 1 and tab:IsShown() then room = room - tab.gap end
        end
        if petTab:IsShown() then room = room - 50 end
        local normal = math.min(90, math.floor(room / math.max(1, count)))
        for _, tab in ipairs(spellbook.Tabs) do
            local width = tab == petTab and 50 or normal
            if tab.fittedName ~= tab.fullLabel or tab:GetWidth() ~= width then
                tab:SetLabel(DFUI.TruncateToWidth(tab.fullLabel, width - 8, tab.Text), width)
                tab.fittedName = tab.fullLabel
            end
        end
    end

    local function ReleaseAllTabs()
        for i = 1, tabPoolSize do
            tabPool[i]:SetSelected(false)
            tabPool[i]:Hide()
        end
        spellbook.Tabs = {}
        spellbook.selectedTab = nil
        tabPoolSize = 0
    end

    local tabLayout={}
    sameTabLayout=function()
        local count=GetNumSpellTabs() or 0
        local pet,token=HasPetSpells()
        if count~=tabLayout.count or pet~=tabLayout.pet or token~=tabLayout.token
            or tabLayout.height~=spellbook:GetHeight()
            or tabLayout.profession~=(DFUI.CreateProfessionOverview and DFUI:GetTempDB("TradeSkill","enabled")~=false) then
            return false
        end
        for i=1,count do
            local name,icon,offset,n=GetSpellTabInfo(i)
            local prior=tabLayout[i]
            if not prior or name~=prior[1] or icon~=prior[2] or offset~=prior[3] or n~=prior[4] then return false end
        end
        return true
    end
    function spellbook:CreateDynamicTabs(restoreName)
        local prevSelectedIndex = spellbook.selectedTabIndex
        local prevBookType = spellbook.bookType
        local prevName = restoreName and self.tabNames[prevSelectedIndex]
        self.tabNames = {pet=BOOKTYPE_PET}

        ReleaseAllTabs()

        -- 重新构建右侧 Tab 索引映射（坐骑/小伙伴/玩具 → SpellTab index）
        spellbook.rightTabIndices = { MOUNT = nil, COMPANION = nil, TOY = nil }

        spellbook:SelectRightTab(nil)
        spellbook.firstTabIndex = nil
        local numTabs = GetNumSpellTabs() or 0
        tabLayout={count=numTabs,height=self:GetHeight(),
            profession=DFUI.CreateProfessionOverview and DFUI:GetTempDB("TradeSkill","enabled")~=false}
        local ordered, icons = {}, {}
        self.sideByIndex = {}
        for _, tab in ipairs(self.rightTabs) do
            tab:Hide()
            tab:ClearAllPoints()
            tab.bookIndex = nil
        end
        for index = 1, numTabs do
            local name, icon, offset, count = GetSpellTabInfo(index)
            tabLayout[index]={name,icon,offset,count}
            if name and type(offset) == "number" and type(count) == "number" and count > 0 then
                self.tabNames[index], icons[index] = name, icon
                if prevBookType == BOOKTYPE_SPELL and name == prevName then
                    if self.returnTab == self.selectedTabIndex then self.returnTab = index end
                    prevSelectedIndex = index
                end
                local special
                for _, kind in ipairs(RIGHT_TAB_KINDS) do
                    if IsRightTabKind(name, kind) then special = kind; break end
                end
                if special then
                    self.rightTabIndices[special] = index
                else
                    table.insert(ordered, index)
                    self.sideByIndex[index] = self:SideButton(table.getn(RIGHT_TAB_KINDS) + table.getn(ordered))
                end
            end
        end
        -- 固定收藏分类的按钮身份，视觉顺序始终跟在职业技能之后。
        for i, kind in ipairs(RIGHT_TAB_KINDS) do
            local index = self.rightTabIndices[kind]
            if index then
                table.insert(ordered, index)
                self.sideByIndex[index] = self.rightTabs[i]
            end
        end
        self.firstTabIndex = ordered[1]
        local previous
        local count = table.getn(ordered)
        -- 右侧第二组固定为坐骑、小伙伴、玩具。拥挤时优先减小组间留白。
        local room = self:GetHeight() - 78
        local gap = math.min(28, math.max(0, room - 49 * (count-1)))
        local step = math.min(49, math.floor(room / math.max(1,count-1)))
        for _, index in ipairs(ordered) do
            local tab = self.sideByIndex[index]
            tab.bookIndex = index
            tab.tooltip = CleanTurtleTabName(self.tabNames[index])
            tab:SetNormalTexture(icons[index] and icons[index] ~= "" and icons[index] or tab.fallbackIcon)
            if previous then
                local extra = tab.dfuiKind and not previous.dfuiKind and gap or 0
                tab:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, 32-step-extra)
            else
                tab:SetPoint("TOPLEFT", self, "TOPRIGHT", 0, -36)
            end
            tab:Show()
            previous = tab
        end
        self.bookTab = AcquireTab(L.TITLE, function()
            local index=spellbook:PlayerCategory()
            if spellbook.inProfessions and spellbook.bookType==BOOKTYPE_SPELL then
                index=spellbook.selectedTabIndex
            end
            spellbook:SelectBookPage(index)
            spellbook:UpdateSpellDisplay()
        end, 90, 2)

        local hasPetSpells, petToken = HasPetSpells()
        tabLayout.pet,tabLayout.token=hasPetSpells,petToken
        self.professionTab = nil
        if tabLayout.profession then
            self.professionTab = AcquireTab(DFUI.ProfessionEntryLabel, function()
                if DFUI.OpenProfessionOverview then DFUI.OpenProfessionOverview() end
            end, 90, 2)
        end
        local petTabText = L.PET
        if petToken then
            local petTypeName = getglobal("PET_TYPE_" .. petToken)
            if petTypeName then
                petTabText = petTypeName
            end
        end

        spellbook.petTab = AcquireTab(petTabText, function()
            spellbook:SelectBookPage("pet")
            spellbook:UpdateSpellDisplay()
        end, 50, 10)

        spellbook:UpdatePetTab()

        -- 恢复之前选中的标签页，找不到则回退到第一个
        if prevName and self.tabNames[prevSelectedIndex] ~= prevName then
            prevSelectedIndex = nil
            self.returnPage, self.returnTab = nil, nil
        end
        if prevBookType == BOOKTYPE_PET and self.petTab:IsShown() then
            self.selectedTabIndex = "pet"
        elseif prevBookType == BOOKTYPE_SPELL and self.sideByIndex[prevSelectedIndex] then
            self.selectedTabIndex = prevSelectedIndex
        else
            self.selectedTabIndex = self.firstTabIndex
            self.bookType, self.currentPage = BOOKTYPE_SPELL, 1
        end
        self:SyncBookTabs()
    end

    function spellbook:PlayerCategory()
        if self.bookType == BOOKTYPE_PET then
            for index, name in pairs(self.tabNames) do
                if type(index) == "number" and name == self.playerTab then return index end
            end
        end
        return self.firstTabIndex
    end

    function spellbook:SyncBookTabs()
        local selected = self.inProfessions and self.professionTab
            or (self.bookType == BOOKTYPE_PET and self.petTab or self.bookTab)
        if self.inProfessions then
            for _,tab in ipairs(self.rightTabs) do tab:Hide() end
        end
        if self.selectedTab and self.selectedTab ~= selected then self.selectedTab:SetSelected(false) end
        self.selectedTab = selected
        selected:SetSelected(true)
        local side = self.sideByIndex[self.selectedTabIndex]
        self:SelectRightTab(not self.inProfessions and side and side:GetID() or nil)
        SpellBookFrame.bookType = self.bookType
    end

    function spellbook:UpdatePetTab()
        if not spellbook.petTab then return end
        local hasPet, token = HasPetSpells()
        if type(hasPet) == "number" and hasPet > 0 then
            spellbook.petTab.fullLabel = (token and getglobal("PET_TYPE_" .. token)) or L.PET
            spellbook.petTab:Show()
        else
            spellbook.petTab:Hide()
            self.pages[BOOKTYPE_PET] = nil
            -- 如果当前正在查看宠物标签，切回第一个法术标签
            if spellbook.bookType == BOOKTYPE_PET then
                spellbook:ClearSearch()
                spellbook.selectedTabIndex = spellbook.firstTabIndex
                spellbook.bookType = BOOKTYPE_SPELL
                self:SyncBookTabs()
                spellbook.currentPage = 1
            end
        end
        FitTabs()
    end

    prevBtn = CreatePageButton(contentHost, "prev")
    prevBtn:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -66, 26)  -- retail 精确
    prevBtn:SetScript("OnClick", function() TurnPage(-1) end)

    nextBtn = CreatePageButton(contentHost, "next")
    nextBtn:SetPoint("BOTTOMRIGHT", spellbook, "BOTTOMRIGHT", -31, 26)  -- retail 精确
    nextBtn:SetScript("OnClick", function() TurnPage(1) end)
    if DFUI.Motion then
        for _,btn in ipairs({prevBtn,nextBtn}) do
            btn:SetScript("OnEnter",function()
                if this==prevBtn and spellbook.currentPage<=1 then return end
                if this==nextBtn and spellbook.currentPage>=spellbook.maxPages then return end
                hoveredPage=this
                DFUI.Motion.pageCorner(contentHost,true)
            end)
            btn:SetScript("OnLeave",function()
                if hoveredPage~=this then return end
                hoveredPage=nil
                DFUI.Motion.pageCorner(contentHost,false)
            end)
        end
        contentHost:SetScript("OnHide",function()
            hoveredPage=nil
            DFUI.Motion.stop(contentHost,"corner")
        end)
    end

    -- 空闲时收起搜索，编辑和显示结果时为长查询留足空间。
    spellbook.query = ""
    local searchTrim = CreateFrame("Frame", nil, spellbook)
    searchTrim:SetFrameLevel(spellbook:GetFrameLevel() + 4)
    searchTrim:SetWidth(230)
    searchTrim:SetHeight(20)
    local search = DFUI.tools.CreateEditBox(searchTrim, 225, 20, nil, nil, 64)
    spellbook.searchBox = search
    search:SetBackdrop(nil)
    search:SetPoint("RIGHT", searchTrim, "RIGHT", 0, 0)
    search:SetFrameLevel(spellbook:GetFrameLevel() + 5)
    local hint, clear = DFUI.StylePanelSearch(search, bookSize("input"))

    search:SetScript("OnEnter", function()
        DFUI.tools.ShowPanelTip(this, "ANCHOR_RIGHT", DFUI.L("搜索技能"),
            DFUI.L("默认按名称搜索。"), DFUI.L("在“筛选”中勾选“同时搜索技能说明”可查找已学技能的效果。"),
            DFUI.L("未学技能来自已访问的职业训练师及天赋树，可能不完整。"))
    end)
    search:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
    search:SetScript("OnHide", DFUI.tools.LeavePanelTip)

    -- 同一个菜单承载显示偏好、临时筛选和搜索范围。勾选后立即刷新，允许连续多选。
    do
        -- 标题栏为搜索框和筛选按钮留出 7 个 UI 单位的间距。
        local art = TEX .. "panels\\spellbook_filter_"
        local toggle, cover, menu = DFUI.CreatePanelFilter(spellbook, "SpellFilter", bookSize("value"), 210)
        searchTrim:SetPoint("RIGHT", toggle, "LEFT", -7, 0)

        local function heading(text, y)
            local label = style.Apply(menu:CreateFontString(nil, "OVERLAY"), "groupTitle", nil, bookScale)
            label:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, y)
            label:SetText(text)
            return label
        end
        heading(DFUI.L("技能显示"), -12)
        local scope = heading(DFUI.L("搜索范围"), -121)
        local divider = menu:CreateTexture(nil, "BORDER")
        divider:SetTexture("Interface\\Buttons\\WHITE8X8")
        divider:SetVertexColor(0.76, 0.61, 0.37, 0.38)
        divider:SetHeight(1)
        divider:SetWidth(182)

        local leave = DFUI.tools.LeavePanelTip
        local function option(text, y, tip, apply, action, note)
            local cb = CreateCheckbox(menu, text, bookSize("check"))
            cb:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, y)
            DFUI.tools.CheckboxArea(cb,6,166,3)
            cb:SetScript("OnEnter", function()
                DFUI.tools.ShowPanelTip(cb, "ANCHOR_LEFT", text, tip, action, note)
            end)
            cb:SetScript("OnLeave", leave)
            cb:SetScript("OnHide", leave)
            cb:SetScript("OnClick", function()
                local enabled = apply()
                PlaySound(enabled and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
                spellbook:UpdateSpellDisplay()
            end)
            return cb
        end
        local passive = option(L.SHOW_PASSIVE, -33, DFUI.L("显示不需要主动施放的技能。"), function()
            filterShowPassive = not filterShowPassive
            DFUI:SetTempDB("SpellBook", "showPassive", filterShowPassive)
            spellbook.currentPage = 1
            return filterShowPassive
        end)
        local ranks = option(L.SHOW_RANKS, -59, DFUI.L("展开同名法术的所有等级。关闭后只显示最高等级。"), function()
            filterShowRanks = not filterShowRanks
            DFUI:SetTempDB("SpellBook", "showRanks", filterShowRanks)
            spellbook.currentPage = 1
            return filterShowRanks
        end)
        local missing = option(DFUI.L("未放入动作条"), -85,
            DFUI.L("只显示尚未放入动作条的主动技能。"), function()
            spellbook.unplaced = not spellbook.unplaced
            spellbook.currentPage = 1
            if not spellbook.unplaced and spellbook.query == "" then
                spellbook.currentPage = spellbook.pages[spellbook.tabNames[spellbook.selectedTabIndex]] or 1
            end
            return spellbook.unplaced
        end, DFUI.L("检查主动作条所有分页、姿态栏和附加动作条。"), DFUI.L("已放入的技能即使未设置快捷键也会排除。不检查宏内的技能。"))
        local desc = option(DFUI.L("同时搜索技能说明"), -142,
            DFUI.L("搜索时也匹配已学技能的提示文字。例如，输入“减速”可以找到说明中含有“减速”的技能。"), function()
            spellbook.includeDescription = not spellbook.includeDescription
            if spellbook.query ~= "" then
                spellbook.cachedQuery = nil
                spellbook.currentPage = 1
            end
            return spellbook.includeDescription
        end)
        spellbook.missingCheckbox, spellbook.descCheck = missing, desc
        local reset = CreateFrame("Button", nil, toggle)
        reset:SetWidth(23); reset:SetHeight(23)
        -- 重置键出现时整组左移，避开关闭键。
        reset:SetPoint("LEFT", toggle, "RIGHT", 4, 0)
        reset:SetNormalTexture(art .. "reset.tga")
        local resetGlow = reset:CreateTexture(nil, "HIGHLIGHT")
        resetGlow:SetTexture(art .. "reset.tga")
        resetGlow:SetAllPoints(reset)
        resetGlow:SetBlendMode("ADD")
        resetGlow:SetAlpha(0.4)
        reset:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(reset, "ANCHOR_RIGHT", DFUI.L("恢复默认筛选"), "保留当前搜索词。")
        end)
        reset:SetScript("OnLeave", leave)
        reset:SetScript("OnHide", leave)
        reset:SetScript("OnClick", function()
            filterShowPassive, filterShowRanks = true, false
            DFUI:SetTempDB("SpellBook", "showPassive", true)
            DFUI:SetTempDB("SpellBook", "showRanks", false)
            spellbook.includeDescription, spellbook.unplaced = false, false
            spellbook.cachedQuery, spellbook.currentPage = nil, 1
            spellbook:UpdateSpellDisplay()
        end)
        spellbook.filterReset = reset

        toggle:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(toggle, "ANCHOR_RIGHT", DFUI.L("技能筛选"), "调整技能显示和搜索范围。")
        end)
        function cover:BeforeOpen()
            search:ClearFocus()
            if spellbook.hovered then spellbook.hovered:LeaveSpell() end
        end

        local focused, previousWidth, previousOffset
        local function LayoutHeader()
            local wide = focused or spellbook.query ~= ""
            local width = wide and 230 or 92
            local offset = reset:IsShown() and 57 or 30
            local moved = offset ~= previousOffset
            if moved then
                toggle:ClearAllPoints()
                toggle:SetPoint("TOPRIGHT", spellbook, "TOPRIGHT", -offset, -1)
                previousOffset = offset
            end
            if width ~= previousWidth or moved or title.professionTitle then
                title.professionTitle=nil
                searchTrim:SetWidth(width)
                search:SetWidth(width-5)
                search.center:SetWidth(width-16)
                title:ClearAllPoints()
                title:SetPoint("CENTER", spellbook, "TOP", wide and -166 or (offset == 57 and -24 or 0), -11)
                previousWidth = width
            end
            local pet = spellbook.bookType == BOOKTYPE_PET
            if not wide then hint:SetText(pet and DFUI.L("搜索宠物") or "搜索法术")
            elseif spellbook.includeDescription then hint:SetText(pet and DFUI.L("搜索宠物技能及说明") or DFUI.L("搜索全部分类及技能说明"))
            else hint:SetText(pet and DFUI.L("搜索宠物技能") or DFUI.L("搜索全部分类")) end
        end
        HookScript(search, "OnEditFocusGained", function() focused = true; LayoutHeader() end)
        HookScript(search, "OnEditFocusLost", function() focused = nil; LayoutHeader() end)

        function spellbook:SyncFilters()
            local pet = self.bookType == BOOKTYPE_PET
            if menu.pet ~= pet then
                menu.pet = pet
                local shift = pet and 26 or 0
                menu:SetHeight(175 - shift)
                if pet then missing:Hide() else missing:Show() end
                divider:ClearAllPoints()
                divider:SetPoint("TOP", menu, "TOP", 0, -111 + shift)
                scope:ClearAllPoints()
                scope:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -121 + shift)
                desc:ClearAllPoints()
                desc:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -142 + shift)
            end
            passive:SetChecked(filterShowPassive)
            ranks:SetChecked(filterShowRanks)
            missing:SetChecked(self.unplaced or false)
            desc:SetChecked(self.includeDescription or false)
            local onlyMissing = not pet and self.unplaced
            if not filterShowPassive or filterShowRanks or onlyMissing or self.includeDescription then
                reset:Show()
            else
                reset:Hide()
            end
            LayoutHeader()
        end
    end

    local empty = DFUI.CreatePanelNotice(contentHost, spellbook:GetScale(), true)
    empty:SetPoint("CENTER", spellbook, "CENTER", 36, 0)
    function spellbook:UpdateSearchControls(count)
        local pet = self.bookType == BOOKTYPE_PET
        self:SyncFilters()
        if self.query == "" then hint:Show(); clear:Hide() else hint:Hide(); clear:Show() end
        if count == 0 and (self.query ~= "" or (not pet and self.unplaced) or not filterShowPassive) then
            if self.descriptionWorker:IsShown() then
                empty:Display(DFUI.L("正在搜索技能说明…"))
            elseif self.query ~= "" then
                empty:Display(pet and DFUI.L("没有匹配的宠物技能") or DFUI.L("没有匹配的技能"),
                    DFUI.L("点搜索框内的 × 清空关键词，保留筛选。"))
            elseif not pet and self.unplaced then
                empty:Display(DFUI.L("没有符合条件的主动技能"), DFUI.L("打开“筛选”，取消“未放入动作条”。"))
            else
                empty:Display(DFUI.L("当前筛选下没有技能"), DFUI.L("打开“筛选”，勾选“显示被动技能”。"))
            end
            pageText:Hide()
        else
            empty:Hide()
            pageText:Show()
        end
    end

    function spellbook:ClearSearch(keepFocus)
        if self.returnTab == self.selectedTabIndex and self.returnPage then self.currentPage = self.returnPage end
        self.returnPage, self.returnTab, self.query = nil, nil, ""
        if search:GetText() ~= "" then search:SetText("") end
        if not keepFocus then search:ClearFocus() end
    end
    -- Right-click a player search result to reveal the original slot.
    -- Pet right-click remains reserved for autocast.
    function spellbook:Locate(entry)
        if not entry or self.bookType ~= BOOKTYPE_SPELL or not entry.tabIndex then return end
        self:ClearSearch()
        self.unplaced = false
        self.selectedTabIndex = entry.tabIndex
        self:CreateDynamicTabs()
        local rows = self:GetFilteredSpells()
        local position
        for i, item in ipairs(rows) do
            if item == entry then position = i; break end
        end
        self.currentPage = position and math.ceil(position/BUTTONS_PER_PAGE) or 1
        self:UpdateSpellDisplay()
        if not position then return end
        local cell = self.spellButtons[math.mod(position-1,BUTTONS_PER_PAGE)+1]
        if not self.locator then
            local pulse = CreateFrame("Frame", nil, contentHost)
            local glow = pulse:CreateTexture(nil, "OVERLAY")
            glow:SetAllPoints(pulse)
            glow:SetTexture(SQUARE_GLOW)
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(1,0.82,0.35)
            pulse:SetScript("OnUpdate", function()
                local remaining = pulse.untilTime-GetTime()
                if remaining <= 0 then pulse:Hide()
                else pulse:SetAlpha(math.min(1,remaining*1.8)) end
            end)
            self.locator = pulse
        end
        local pulse = self.locator
        pulse:ClearAllPoints()
        pulse:SetAllPoints(cell.iconBtn)
        pulse:SetFrameLevel(cell.iconBtn:GetFrameLevel()+1)
        pulse.untilTime = GetTime()+1.3
        pulse:SetAlpha(1)
        pulse:Show()
    end

    local function ClearAndRefresh()
        spellbook:ClearSearch()
        spellbook:UpdateSpellDisplay()
    end
    clear:SetScript("OnClick", ClearAndRefresh)
    search:SetScript("OnEscapePressed", ClearAndRefresh)
    search:SetScript("OnTextChanged", function()
        local query = string.lower(search:GetText() or "")
        if query == spellbook.query then return end
        if query == "" then
            spellbook:ClearSearch(true)
        else
            if spellbook.query == "" then
                spellbook.returnPage, spellbook.returnTab = spellbook.currentPage, spellbook.selectedTabIndex
            end
            spellbook.query = query
            spellbook.currentPage = 1
        end
        spellbook:UpdateSpellDisplay()
    end)

    function spellbook:ShowProfessionPage()
        local panel=DFUI_ProfessionFrame
        if not panel or not self.professionTab then return end
        if self.hovered then self.hovered:LeaveSpell() end
        self.filterMenu:Hide()
        self:ClearSearch()
        local page=panel:BookPage(self)
        page.paperInset=inset
        if self.ResetActionHover then self:ResetActionHover() end
        self.inProfessions=true
        self:SyncBookTabs()
        contentHost:Hide()
        -- 两页共用凹槽，只切换内部纸张，保留四边和角件。
        mainPage:Hide()
        rightStrip:Hide()
        for _,part in ipairs(page.paperParts) do part:Show() end
        self.filterButton:Hide()
        searchTrim:Hide()
        title:ClearAllPoints()
        title:SetPoint("CENTER",self,"TOP",0,-11)
        title.professionTitle=true
        title:SetText(DFUI.ProfessionEntryLabel)
        page:Show()
        page:Refresh()
    end

    function spellbook:LeaveProfessionPage()
        if not self.inProfessions then return end
        self.inProfessions=nil
        self.professionPage:Hide()
        for _,part in ipairs(self.professionPage.paperParts) do part:Hide() end
        title:SetText(L.TITLE)
        self.filterButton:Show()
        searchTrim:Show()
        mainPage:Show()
        rightStrip:Show()
        contentHost:Show()
        for _,tab in pairs(self.sideByIndex) do tab:Show() end
        self:SyncBookTabs()
        self:SyncFilters()
    end

    -- 9b. 客户端 SpellBookSkillLineTabTemplate 与巨龙共用 32×32 按钮、底纹、提示和高亮。
    spellbook.rightTabs = {}

    function spellbook:SelectRightTab(idx)
        for i, tab in ipairs(self.rightTabs) do
            tab:SetChecked(i == idx)
        end
        self.selectedRightTab = idx and self.rightTabs[idx] or nil
    end

    function spellbook:SideButton(i, kind, fallback)
        if self.rightTabs[i] then return self.rightTabs[i] end
        local tab = CreateFrame("CheckButton", nil, self, "SpellBookSkillLineTabTemplate")
        self.rightTabs[i] = tab
        tab:SetWidth(32)
        tab:SetHeight(32)
        tab:SetID(i)
        tab.dfuiKind = kind
        tab.fallbackIcon = fallback or "Interface\\Icons\\INV_Misc_Book_09"
        tab:SetScript("OnHide", function()
            if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
        end)
        tab:SetScript("OnClick", function()
            if not this.bookIndex then return end
            if bookDirty then
                local index,name=this.bookIndex,this.tooltip
                FlushBindings()
                if not this:IsShown() or this.bookIndex~=index or this.tooltip~=name then return end
            end
            PlaySound("igCharacterInfoTab")
            spellbook:SelectBookPage(this.bookIndex)
            spellbook:UpdateSpellDisplay()
        end)
        DFUI.GuardPanelPress(tab, function(b) return b.bookIndex, b.tooltip end)
        return tab
    end
    local fallback = {
        MOUNT = "Interface\\Icons\\Ability_Mount_RidingHorse",
        COMPANION = "Interface\\Icons\\Ability_Hunter_Pet_Cat",
        TOY = "Interface\\Icons\\INV_Misc_Gift_01",
    }
    for i, kind in ipairs(RIGHT_TAB_KINDS) do spellbook:SideButton(i, kind, fallback[kind]) end

    if type(DFUI.Interaction)=="table" and type(DFUI.Interaction.Book)=="function" then DFUI.Interaction:Book(spellbook,contentHost) end
    DFUI.ReadProfessionPassive = ReadPassive
    EnsureBaseline()
    session=lastSet or BuildKnownSpellSet()
    spellbook:CreateDynamicTabs()
    spellbook:Hide()

    -- 10. 事件注册
    spellbook:RegisterEvent("PLAYER_ENTERING_WORLD")
    spellbook:RegisterEvent("CHARACTER_POINTS_CHANGED")
    spellbook:RegisterEvent("UNIT_LEVEL")
    spellbook:RegisterEvent("CURRENT_SPELL_CAST_CHANGED")
    spellbook:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    spellbook:RegisterEvent("PET_BAR_UPDATE")
    spellbook:RegisterEvent("UNIT_PET")
    spellbook:RegisterEvent("SPELLS_CHANGED")
    spellbook:RegisterEvent("PLAYER_REGEN_DISABLED")
    spellbook:RegisterEvent("LEARNED_SPELL_IN_TAB")
    spellbook:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
    spellbook:RegisterEvent("UPDATE_BINDINGS")
    spellbook:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
    spellbook:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
    spellbook:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
    spellbook:SetScript("OnEvent", function()
        if event=="PLAYER_REGEN_DISABLED" then
            if bookDirty then FlushBindings() end
            return
        end
        -- Invalidate even while hidden, including changes queued just before closing.
        if event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" then
            actions, passives = {}, {}
            resetWarmup(true)
            if event == "PLAYER_ENTERING_WORLD" then
                session,added,learnAt=BuildKnownSpellSet(),nil,nil
                RefreshBookIcon()
                if spellbook:IsShown() then
                    spellbook.filtered=nil
                    bookDirty=true
                    FlushBindings()
                end
                return
            end
        elseif event == "ACTIONBAR_SLOT_CHANGED" then
            if type(arg1) == "number" and arg1 > 0 then
                actions[arg1] = nil
                if not ready and arg1<warmSlot then warmSlot=arg1 end
            else actions = {} resetWarmup() end
        elseif event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR"
            or event == "UPDATE_SHAPESHIFT_FORM" then
            actions = {}
            resetWarmup()
        end
        if event == "SPELL_UPDATE_COOLDOWN" or event == "CURRENT_SPELL_CAST_CHANGED" then
            if not spellbook:IsShown() then return end
            for _, btn in ipairs(spellbook.spellButtons) do
                if btn.spellIndex and btn:IsShown() then
                    if event == "SPELL_UPDATE_COOLDOWN" then btn:SyncCooldown() else btn:SyncCast() end
                end
            end
        elseif event == "UNIT_LEVEL" then
            if arg1 == "player" and spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
        elseif event == "LEARNED_SPELL_IN_TAB" then
            watchLearning(BuildKnownSpellSet(),true)
        elseif event == "CHARACTER_POINTS_CHANGED" then
            spellbook.filtered = nil
            if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
            if spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
        elseif event == "SPELLS_CHANGED" then
            spellbook.filtered = nil
            if DFUI.InvalidateUnlearnedCache then DFUI:InvalidateUnlearnedCache() end
            -- diff 出新学的 spell name 加入 newSpells；首次（基线尚未有效建立）只建立基线不闪
            if not (knownSpells and next(knownSpells)) then
                EnsureBaseline()
            else
                local currentSet = BuildKnownSpellSet()
                if currentSet~=knownSpells and next(currentSet) then  -- 仅 API 就绪时 diff，避免空集把全部误判为新学
                    for name in pairs(currentSet) do
                        local old, level = knownSpells[name], currentSet[name]
                        if not old or (type(old) == "number" and type(level) == "number" and level > old) then
                            newSpells[name] = true
                        end
                    end
                    knownSpells = currentSet
                    charSpells.knownSpells = knownSpells
                end
            end
            watchLearning(lastSet,false)
            -- The learned/rank diff and cache invalidation above are synchronous.
            -- Hidden books reconcile the live tabs on show, before restoring the page.
            if not spellbook:IsShown() then return end
            if not bookDirty then
                filling=nil
                spellbook.descriptionWorker:Reset()
                bookDirty=true
            end
            if UnitAffectingCombat and UnitAffectingCombat("player") then
                FlushBindings()
            else
                spellbook:SetScript("OnUpdate",FlushBindings)
            end
        elseif event == "PET_BAR_UPDATE" or event == "UNIT_PET" then
            if event == "UNIT_PET" and arg1 ~= "player" then return end
            local wasPet = spellbook.bookType == BOOKTYPE_PET
            if spellbook.tabCache then spellbook.tabCache.pet = nil end
            spellbook:UpdatePetTab()
            if wasPet then
                spellbook.filtered = nil
                if spellbook:IsShown() then
                    spellbook:UpdateSpellDisplay()
                end
            end
        elseif spellbook:IsShown() and not filling then
            if event == "ACTIONBAR_SLOT_CHANGED" and type(arg1) == "number" and arg1 > 0 then
                spellbook.dirtySlots = spellbook.dirtySlots or {}
                spellbook.dirtySlots[arg1] = true
            else
                spellbook.refreshAllBindings = true
            end
            spellbook:SetScript("OnUpdate", FlushBindings)
        end
    end)

    -- 11. 覆写全局 ToggleSpellBook：改走 vanilla ShowUIPanel/HideUIPanel，
    --     让透明保活的原生 SpellBookFrame 进入 left 区 UIPanel 互斥（与制造面板同机制）。
    _G.ToggleSpellBook = function(bookType)
        local shown = SpellBookFrame:IsShown()
        bookType = bookType or spellbook.bookType
        if bookType == BOOKTYPE_PET then
            local count = HasPetSpells()
            if type(count) ~= "number" or count <= 0 then return end
        end
        if shown and bookType == spellbook.bookType then
            HideUIPanel(SpellBookFrame)
            return
        end
        if bookType ~= spellbook.bookType then
            local index = "pet"
            if bookType ~= BOOKTYPE_PET then index = spellbook:PlayerCategory() end
            spellbook:SelectBookPage(index)
            spellbook:CreateDynamicTabs()
        end
        SpellBookFrame.bookType = spellbook.bookType
        if shown then
            PlaySound("igCharacterInfoTab")
            spellbook:UpdateSpellDisplay()
        else ShowUIPanel(SpellBookFrame) end
    end

    -- 11b. 可见 panel 跟随原生 SpellBookFrame 显隐（覆盖 toggle / close / ESC / 互斥自动关闭所有路径）
    -- 只在原生窗口实际显隐时配对操作动作条，切换玩家/宠物页不重复计数。
    HookScript(SpellBookFrame, "OnShow", function()
        RefreshBookIcon()
        spellbook:Show()
        if MultiActionBar_ShowAllGrids then MultiActionBar_ShowAllGrids() end
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)
    HookScript(SpellBookFrame, "OnHide", function()
        spellbook:Hide()
        if MultiActionBar_HideAllGrids then MultiActionBar_HideAllGrids() end
        if UpdateMicroButtons then UpdateMicroButtons() end
    end)

    -- 原生 UIPanel 由 CloseWindows 处理，避免 CloseSpecialWindows 绕过排位或忽略保留窗口。
    if not (UIPanelWindows and UIPanelWindows.SpellBookFrame) then
        local registered
        for _, name in ipairs(UISpecialFrames) do
            if name == "SpellBookFrame" then registered = true end
        end
        if not registered then table.insert(UISpecialFrames, "SpellBookFrame") end
    end

    -- 13. 调试 slash 命令：列出所有 SpellTab 名称，方便确认坐骑/小伙伴/玩具的实际 tab 名
    local function dumpTabs()
        local count = GetNumSpellTabs() or 0
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[DFUI]|r SpellTabs (" .. count .. "):")
        for i = 1, count do
            local n, _, off, ns = GetSpellTabInfo(i)
            DEFAULT_CHAT_FRAME:AddMessage("  " .. i .. ": '" .. (n or "?") .. "' offset=" .. (off or 0) .. " count=" .. (ns or 0))
        end
    end

    -- 调试：切换实时显示计数打印（开后切 tab 会打 [SBDBG] 已学/未学/页数）
    local function toggleDebug()
        _G.DFUI_SBDBG = not _G.DFUI_SBDBG
        DEFAULT_CHAT_FRAME:AddMessage("|cFF00FF00[DFUI]|r SBDBG=" .. tostring(_G.DFUI_SBDBG))
        if _G.DFUI_SBDBG and spellbook:IsShown() then spellbook:UpdateSpellDisplay() end
    end

    DFUI.Tweaks:Login(function()
        local owners=DFUI.Tweaks:CommandConflicts({"/dfsbtabs","/sbdbg"})
        DFUI.Tweaks:RegisterCommand("/dfsbtabs","DFSBTABS",dumpTabs,true,owners)
        DFUI.Tweaks:RegisterCommand("/sbdbg","DFSBDBG",toggleDebug,true,owners)
    end)

    -- 供 trainerdata.lua 采集后即时刷新（法术书开着时访问训练师）
    DFUI.RefreshSpellbookFromTrainer = function()
        spellbook.filtered = nil
        if spellbook:IsShown() then
            spellbook:UpdateSpellDisplay()
        end
    end

    local callbacks = {}
    DFUI:NewCallbacks("SpellBook", callbacks)
    initialized=true
end)
