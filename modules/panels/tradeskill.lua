-- tradeskill.lua — 统一专业技能面板 (TradeSkill + Craft)
-- DF 风格，右侧专业背景画（DF retail 10.1 素材），964×658 大框体
-- 核心策略: 原生面板 SetAlpha(0)+EnableMouse(false) 保持 API 连接，自建面板覆盖其上

-- P0-#1 setfenv 守卫：core 未加载时给可读警告而非沉默崩溃
if not (DFUI and DFUI.GetEnv) then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff4040[DFUI-tradeskill]|r DFUI core not loaded, abort tradeskill panel")
    return
end
setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")
local PROF_TEX = TEX .. "panels\\df\\professions\\"

-- 图标兜底：Craft API 对某些专业(如 Turtle 自定义"生存")返回 nil 图标时，
-- 用 vanilla 问号占位，避免空白/隐藏导致"没图标"观感
local DEFAULT_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local ART = PROF_TEX .. "recipe\\"

-- API 专业名/法术名 → 背景画 key（PROF_BG_KEY）
local PROF_BG_KEY = {
    ["Alchemy"]="alchemy", ["炼金术"]="alchemy",
    ["Blacksmithing"]="blacksmithing", ["锻造"]="blacksmithing",
    ["Cooking"]="cooking", ["烹饪"]="cooking",
    ["Enchanting"]="enchanting", ["附魔"]="enchanting",
    ["Engineering"]="engineering", ["工程学"]="engineering",
    -- 急救→alchemy: retail DF 已废除 First Aid，且 bg_default（professionbackgroundart.blp 通用版）
    -- 解码后纹理细节比专业 BG 弱，视觉接近"无背景"。alchemy 药剂瓶台面与医疗治疗语义关联强。
    ["First Aid"]="alchemy", ["急救"]="alchemy",
    ["Fishing"]="fishing", ["钓鱼"]="fishing",
    ["Herbalism"]="herbalism", ["草药学"]="herbalism",
    ["Leatherworking"]="leatherworking", ["制皮"]="leatherworking",
    ["Mining"]="mining", ["采矿"]="mining",
    ["Smelting"]="mining", ["熔炼"]="mining",
    ["Skinning"]="skinning", ["剥皮"]="skinning",
    ["Tailoring"]="tailoring", ["裁缝"]="tailoring",
    ["Beast Training"]="default", ["宠物训练"]="default",
    ["野兽训练"]="default", ["宠物技能"]="default", ["训练野兽"]="default",
    -- 生存→inscription: Turtle 自定义专业无 DF 对应画，用 recipe 系铭文图（卷轴/羽毛笔）。
    -- 旧 bg_survival.tga(specialization 系铭文)素材天生近全黑，游戏里视觉≈无背景，弃用。
    ["Inscription"]="inscription", ["铭文"]="inscription",
    ["Survival"]="inscription", ["生存"]="inscription",
    ["Jewelcrafting"]="jewelcrafting", ["珠宝加工"]="jewelcrafting", ["珠宝"]="jewelcrafting",
}

local LAYOUT = {
    PANEL_SCALE         = 0.85,  -- 主面板缩放比例
    DETAIL_DESC_WIDTH   = 500,   -- 容纳旧服在药剂说明末尾追加的冷却时间
    -- 右侧详情区布局重构（固定分区 + 修对齐）
    DETAIL_INFO_Y       = -94,  -- 信息区从成品图标下方开始
    DETAIL_LINE_GAP     = -16,   -- 信息竖链各行间距（cooldown→require→desc）；间距扩大 5px（原 -11）
    DETAIL_DESC_MAXH    = 100,   -- 描述可视高上限(≈5 行)，超长裁掉防侵入材料区
    REAGENT_LABEL_X     = 28,    -- 材料区左边距（与 detailIconBtn 同 x）
    REAGENT_LABEL_Y     = -250,  -- 常规配方保留正文空间
    REAGENT_COMPACT_Y   = -166,  -- 无正文且条件不换行
    REAGENT_GRID_GAP_Y  = 8,     -- 材料标签→网格首行间距
    REAGENT_ROW_PITCH   = 54,    -- 50 高的材料格之间留 4，列间留 10
    REAGENT_COL_PITCH   = 190,   -- 材料列距（3 列均衡分布；右栏收窄后 222→190 防 3 列溢出 detailFrame 内宽 612）
    REAGENT_COL_X0      = 0,     -- 材料首列 x 偏移
    REAGENT_SLOT_W      = 180,   -- 材料格容器宽（右栏收窄后 200→180，配合列距 190 留 10px 间隙防格重叠）
}

-- 与筛选和追踪窗共用 DFUI 内框。专业画和列表底纹由父容器提供。
local function CreateInsetBackdrop(parent, dark)
    local inset = DFUI.CreateRetailInset(parent, {anchors={0,0,0,0}, levelOffset=0})
    if dark then inset.bg:SetTexture(0,0,0,.85) else inset.bg:Hide() end
    inset:Show()
end

local function SetRoundIcon(icon, texture, diameter)
    local size = DFUI.ItemArt.Portrait(icon, texture or DEFAULT_ICON, diameter)
    icon:SetWidth(size)
    icon:SetHeight(size)
end

local function StyleRecipeHover(tex)
    tex:SetTexture(ART.."row-hover.tga")
    tex:SetTexCoord(0,222/256,0,1)
    tex:SetVertexColor(.54,.78,1)
    tex:SetAlpha(.5)
end

local function StyleCheckbox(cb)
    cb:SetNormalTexture(ART.."checkbox-up.tga")
    cb:SetPushedTexture(ART.."checkbox-down.tga")
    cb:SetHighlightTexture(ART.."checkbox-highlight.tga", "ADD")
    cb:SetCheckedTexture(ART.."checkbox-check.tga")
    cb:SetDisabledCheckedTexture(ART.."checkbox-check-disabled.tga")
end

-- 10.1 ProfessionsRankBar。完整序列每页 24 格，切换或进度变化时播放两秒。
local function RankKit(name)
    local key=DFUI.SkillLineNames[name] or name
    -- 急救和生存沿用背景画对应的炼金、铭文动效。
    return PROF_BG_KEY[key] or PROF_BG_KEY[name] or "default"
end

local function CreateRankBar(panel, scale, width, book)
    local frame = CreateFrame("Frame", nil, panel)
    -- 书页用 10.1 绿色窄槽，制造页保留 451 宽的专业动效。
    local green=book and not panel.fallback
    local inset=green and 16 or book and 8 or width*5/451
    local trackWidth=width-2*inset
    frame:SetWidth(width)
    frame:SetHeight(book and 20 or 29)
    frame:SetFrameLevel(panel:GetFrameLevel()+2)
    if green then
        -- ProfessionsBook 原始三段槽，左右端保留 16 单位，绿色端帽独立于中段。
        local function part(x,w,l,r,t,b,cap)
            local p=frame:CreateTexture(nil,cap and "OVERLAY" or "BACKGROUND")
            p:SetTexture(PROF_TEX.."professionsbook.blp")
            p:SetPoint("LEFT",frame,"LEFT",x,0)
            p:SetWidth(w)
            p:SetHeight(cap and 12 or 16)
            p:SetTexCoord(l/256,r/256,t/128,b/128)
            return p
        end
        part(0,16,1,17,62,78)
        part(16,width-32,0,256,1,17)
        part(width-16,16,1,17,80,96)
        frame.capLeft=part(inset-12,12,1,13,112,124,true)
        frame.capRight=part(width-inset,12,1,13,98,110,true)
    else
        local bg=frame:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(frame)
        bg:SetTexture(ART.."rank-bg.tga")
    end
    -- Page one already existed before the multi-page animation. Keep its
    -- first frame underneath later pages even on a false-positive readback.
    local backing
    if not book then backing=frame:CreateTexture(nil,"BACKGROUND") backing:Hide() end
    local fill = frame:CreateTexture(nil,"BORDER")
    if backing then backing:SetAllPoints(fill) end
    fill:SetPoint("TOPLEFT",frame,"TOPLEFT",inset,book and -4 or -3)
    fill:SetHeight(green and 16 or book and 12 or 18) -- BLP 最后 4 行透明
    local flare = frame:CreateTexture(nil,"ARTWORK")
    flare:SetPoint("RIGHT",fill,"RIGHT",0,0)
    flare:SetHeight(16)
    flare:SetBlendMode("ADD")
    local edge = frame:CreateTexture(nil,"ARTWORK")
    edge:SetAllPoints(frame)
    if not green then edge:SetTexture(ART.."rank-frame.tga") end
    local text = frame:CreateFontString(nil,"OVERLAY")
    DFUI.Typography.Apply(text, "barValue", nil, scale)
    text:SetPoint("CENTER",frame,"TOP",0,book and -10 or -12)

    frame.fill,frame.value=fill,text
    local function draw()
        local now = GetTime()
        local elapsed = now-frame.start
        local animate=not book and frame.kit~="default" and DFUI.Motion and DFUI.Motion.enabled
        local finished = not animate or elapsed >= 2
        local index = animate and DFUI.Motion.rankIndex(frame.kit,elapsed) or 0
        if frame.fading then
            flare:SetAlpha(math.max(0,1-elapsed)^2)
            if elapsed >= 1 then
                frame.fading = nil
                flare:Hide()
            end
        end
        if frame.index == index and not frame.from and not finished then return end
        frame.index = index
        local ratio = frame.target
        if frame.from then
            local t = math.min(1,elapsed*2)
            ratio = ratio + (frame.from-ratio)*(1-t)*(1-t)
            if t >= 1 then frame.from = nil end
        end
        local top, bottom = 0, 1
        if not green and frame.kit ~= "default" then
            top,bottom=DFUI.Motion.rankBounds(fill,frame.kit,index)
            if backing then
                if ratio>0 and index>=24 and frame.backingReady then
                    backing:SetTexCoord(0,ratio,1/512,19/512)
                    backing:Show()
                else backing:Hide() end
            end
        end
        if frame.ratio ~= ratio then
            frame.ratio = ratio
            if green then
                if ratio>0 then frame.capLeft:Show() else frame.capLeft:Hide() end
                if ratio>=1 then frame.capRight:Show() else frame.capRight:Hide() end
            end
            local width = trackWidth*ratio
            if width > 0 then fill:SetWidth(width); fill:Show() else fill:Hide() end
            if not green then DFUI.Motion.tip(frame,ratio,trackWidth,book and 12 or 18,fill) end
            if frame.flareReady and width > 0 and (ratio < 1 or frame.fading) then
                DFUI.Motion.rankFlare(flare,frame.kit,width)
                flare:Show()
            else flare:Hide() end
        end
        if ratio > 0 then fill:SetTexCoord(0,ratio,top,bottom) end
        if not frame.from and not frame.fading and (finished or ratio == 0) then
            frame:SetScript("OnUpdate",nil)
        end
    end
    function frame:Reset()
        self:SetScript("OnUpdate",nil)
        self.kit, self.target, self.ratio, self.from, self.index = nil,nil,nil,nil,nil
        self.fading = nil
        fill.rankKit,fill.rankPage,self.flareReady=nil,nil,nil
        if backing then backing:Hide() self.backingReady=nil end
        if green then self.capLeft:Hide(); self.capRight:Hide() end
        fill:SetTexture("")
        flare:SetTexture("")
        if self.dfValueTip then self.dfValueTip:Hide() end
        self:Hide()
    end
    function frame:Update(profession, rank, maxRank, caption)
        local kit=RankKit(profession)
        local ratio = math.max(0,math.min(1,rank/maxRank))
        text:SetText(caption)
        if kit ~= self.kit then
            self:Reset()
            self.kit = kit
            if green then fill:SetTexture(PROF_TEX.."professions-progress-fill.blp")
            elseif kit=="default" then fill:SetTexture(ART.."rank-default.tga") end
            if not book and kit~="default" then
                self.backingReady=DFUI.TrySetTexture(backing,DFUI.Motion.rankPath(kit,0))
                self.flareReady=DFUI.TrySetTexture(flare,DFUI.Motion.edges.."rank.tga")
                if not self.flareReady then flare:Hide() end
            end
        elseif self.target == ratio then return
        else
            self.from = self.ratio
            self.fading = self.flareReady and ratio == 1
        end
        flare:SetAlpha(1)
        self.start = GetTime()
        self.target, self.index = ratio, nil
        self:SetScript("OnUpdate",draw)
        draw()
        self:Show()
    end
    frame:Hide()
    return frame
end

-- 难度颜色 (针对 DF 深色背景画优化对比度，文字全部加 OUTLINE 保证可读)
local DIFFICULTY_COLORS = {
    optimal  = DFUI.Typography.orange,   -- 橙（最高收益）
    medium   = DFUI.Typography.gold,   -- 金黄
    easy     = DFUI.Typography.green,   -- 亮绿
    trivial  = DFUI.Typography.light,   -- 银灰
    header   = DFUI.Typography.gold,   -- 纯金（对齐参考图，与 medium 同值；左侧分类头/「全部」/header 行共用）
    none     = DFUI.Typography.green,   -- 亮绿（未学）
    used     = DFUI.Typography.light,   -- 银灰（已学，同 trivial）
    default  = DFUI.Typography.soft,   -- 亮米色
}

local CreateCheckbox = CreatePanelCheckbox

-- Build the entire draft first. Never insert a partial link or lose a reagent.
local function shareRecipe(trade,index,recipe,output)
    local box=ChatFrameEditBox
    local count,info,link=GetCraftNumReagents,GetCraftReagentInfo,GetCraftReagentItemLink
    if trade then count,info,link=GetTradeSkillNumReagents,GetTradeSkillReagentInfo,GetTradeSkillReagentItemLink end
    local function fail() DFUI.Inventory:Message(DFUI.L("材料不全或消息过长，未插入。")) end
    local ok,n=pcall(count,index)
    if not ok or type(n)~="number" or n<0 or n>8 then return fail() end
    local available=255
    for _,method in ipairs({"GetMaxBytes","GetMaxLetters"}) do
        if box[method] then
            local cap=tonumber((box[method](box)))
            if cap and cap>0 then available=math.min(available,cap) end
        end
    end
    local previous=box:GetText() or ""
    if string.find(previous,"^%s*/") then return fail() end
    available=available-string.len(previous)
    local rich=type(output)=="string" and output~="" and output or recipe
    local plain=recipe
    for i=1,n do
        local valid,name,_,need=pcall(info,index,i)
        if not valid or type(name)~="string" or name=="" or type(need)~="number" or need<=0 then return fail() end
        local found,item=pcall(link,index,i)
        local sep=i==1 and ": " or ", "
        local qty=" x"..need
        rich=rich..sep..(found and type(item)=="string" and item~="" and item or name)..qty
        plain=plain..sep..name..qty
    end
    local text=string.len(rich)<=available and rich or plain
    if string.len(text)>available or string.find(text,"[%c]") then return fail() end
    box:Insert(text)
end

DFUI:NewDefaults("TradeSkill", {
    shareMaterials = {false,"checkbox",nil,nil,"专业技能",1,"分享配方材料","聊天框打开时，Shift 左键点击配方可插入成品、材料及数量。不会自动发送。"},
    craftProgress = {false,"checkbox",nil,nil,"专业技能",2,"制作进度条","在专业窗口的制作按钮旁显示进度与剩余时间。"},
    enabled = {true},
})

DFUI:NewMod("TradeSkill", 5, function()
    -- An incomplete upgrade must leave the native windows usable.
    if not DFUI.CreateProfessionOverview then return end

    -- ============================================================
    -- 状态变量
    -- ============================================================
    local currentMode = nil        -- "tradeskill" or "craft"
    local selectedIndex = nil      -- 当前选中的配方 index
    local recipeButtons = {}       -- 配方按钮池
    local reagentSlots = {}        -- 材料格池
    local MAX_RECIPE_BUTTONS = 20
    local MAX_REAGENTS = 8
    local scrollOffset = 0
    local recipeCache = {}         -- RebuildRecipeData 产出、RenderRecipeButtons 消费：滚动只读缓存不重扫全表
    local tradeSkillOpen = false   -- 事件状态标记
    local craftOpen = false
    local isClosing = false        -- OnHide 重入守卫
    local activeProfName = nil     -- 当前打开的专业名（用于 tab 防重复点击）

    -- 透明化原生面板（保持 API 连接，移出视野）
    -- 1.12 ScrollFrame 子 scrollbar 首次 OnShow 走 UpdateScrollChildRect 初始化时, alpha cascade
    -- 可能失效, 导致 scrollbar 在面板首开时短暂可见。显式 Hide 兜底, 关闭重开后状态稳定。
    local NATIVE_SCROLLBARS = {
        "TradeSkillListScrollFrameScrollBar",
        "TradeSkillDetailScrollFrameScrollBar",
        "CraftListScrollFrameScrollBar",
        "CraftDetailScrollFrameScrollBar",
    }
    local function hideNativeScrollbars()
        for i = 1, table.getn(NATIVE_SCROLLBARS) do
            local sb = getglobal(NATIVE_SCROLLBARS[i])
            if sb then sb:Hide() end
        end
    end

    -- 技能线与法术书名称不同。用法术名匹配标签和背景，原始 API 名保留给制作校验。
    local PROF_API_TO_SPELL = DFUI.ProfessionSpells

    -- Craft API 名可信任的专业；生存的 GetCraftName() 乱报（"烹饪"/nil），
    -- craft 模式下报了这表以外的名即视为误报，走 knownProfessions 兜底
    local CRAFT_CAPABLE = {
        ["附魔"]=true, ["Enchanting"]=true,
        ["训练野兽"]=true, ["宠物训练"]=true, ["野兽训练"]=true, ["宠物技能"]=true, ["Beast Training"]=true, ["Pet Training"]=true,
        ["生存"]=true, ["Survival"]=true,
        -- 珠宝若走 Craft API，GetCraftName() 报的是真名，必须在白名单里，
        -- 否则被判成"误报"→ 兜底强行认成生存（背景图/收藏 key 全错）
        ["珠宝加工"]=true, ["珠宝"]=true, ["Jewelcrafting"]=true,
    }

    -- 法术名 → 显示名（Tab / 标题显示用，仅宠物训练需要）
    local PROF_DISPLAY_NAME = {
        ["训练野兽"] = "宠物技能", ["野兽训练"] = "宠物技能", ["宠物训练"] = "宠物技能",
        ["Pet Training"] = "Beast Training",
    }

    -- 收藏机制：持久化到 DFUI_CUR_PROFILE.TradeSkillFavorites[专业名][配方名] = true
    local function GetFavTable(item, create)
        if not DFUI_CUR_PROFILE then return nil end
        if not DFUI_CUR_PROFILE.TradeSkillFavorites then
            DFUI_CUR_PROFILE.TradeSkillFavorites = {}
        end
        local db = DFUI_CUR_PROFILE.TradeSkillFavorites
        -- 两种名称下都可能有旧收藏。逐配方沿用原表，保留按等级取消收藏的记录。
        local fav = db[activeProfName]
        if activeProfName == "生存" and (not fav or (fav[item.key] == nil and fav[item.name] == nil)) then
            local old = db["生存技能"]
            if old and (old[item.key] ~= nil or old[item.name] ~= nil) then return old end
        end
        if create and not fav then
            fav = {}
            db[activeProfName] = fav
        end
        return fav
    end
    -- Legacy name-only favorites remain the default until a specific rank is toggled.
    local function IsFavorite(item)
        if not activeProfName or not item then return false end
        local fav = GetFavTable(item)
        if not fav then return false end
        if fav[item.key] ~= nil then return fav[item.key] end
        return fav[item.name] or false
    end
    local function ToggleFavorite(item)
        if not activeProfName or not item then return end
        local fav = GetFavTable(item, true)
        if not fav then return end
        if IsFavorite(item) then
            fav[item.key] = nil
            if fav[item.name] then fav[item.key] = false end
        else
            fav[item.key] = true
        end
    end

    -- ============================================================
    -- 1. 面板框架 (964×658，DFUI 双栏)
    -- ============================================================
    local panel = DFUI.CreatePaperDollFrame("DFUI_ProfessionFrame", UIParent, 964, 658, 1)
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -104)
    DFUI.SetWindowLayer(panel)
    panel.Bg:SetTexture(ART.."rock.tga")
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:SetScale(LAYOUT.PANEL_SCALE)
    local function follow(frame)
        if not frame or frame.dfProfessionHooked then return end
        frame.dfProfessionHooked = true
        DFUI.FollowUIPanel(panel, frame, panel:GetWidth(), 35)
        HookScript(frame, "OnShow", hideNativeScrollbars)
        if frame:IsShown() then hideNativeScrollbars() end
    end
    local style = DFUI.Typography
    -- 面板自带固定缩放，字号除以缩放后，屏幕上的大小才和其他面板一致。
    local function applyRole(fs, role) return style.Apply(fs, role, nil, LAYOUT.PANEL_SCALE) end
    local function panelSize(role) return style.style[role].size / LAYOUT.PANEL_SCALE end

    -- ============================================================
    -- 2. 左右分栏容器 + 右侧专业背景画
    --    leftColumn: 274 宽，放配方列表
    --    rightColumn: 650 宽，放详情，底图是专业背景画
    -- ============================================================
    -- Keep the recipe controls together so the overview cannot expose stale recipes.
    panel.recipeHost = CreateFrame("Frame",nil,panel)
    panel.recipeHost:SetAllPoints(panel)
    panel.recipeHost:SetFrameLevel(panel:GetFrameLevel())
    panel.overview = DFUI.CreateProfessionOverview(panel, CreateRankBar)
    -- 法术书启用时，专业页与技能页共用原生面板和底部标签。
    function panel:BookPage(book)
        if not book.professionPage then
            book.professionPage=DFUI.CreateProfessionOverview(book,CreateRankBar)
        end
        return book.professionPage
    end
    local leftColumn = CreateFrame("Frame", nil, panel.recipeHost)
    leftColumn:SetWidth(274)
    leftColumn:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -68)
    leftColumn:SetPoint("BOTTOM", panel, "BOTTOM", 0, 8)
    leftColumn:SetFrameLevel(panel:GetFrameLevel() + 1)
    -- professions-background-summarylist 独立底纹，内框留 4 像素。
    local leftColumnBg = leftColumn:CreateTexture(nil, "BACKGROUND")
    leftColumnBg:SetPoint("TOPLEFT",     leftColumn, "TOPLEFT",     4, -4)
    leftColumnBg:SetPoint("BOTTOMRIGHT", leftColumn, "BOTTOMRIGHT", -4, 4)
    leftColumnBg:SetTexture(PROF_TEX .. "summarylist_bg.tga")  -- summarylist 独立整图(atlas切片不显示,改整图);retail 暗皮革衬底
    CreateInsetBackdrop(leftColumn)

    local rightColumn = CreateFrame("Frame", nil, panel.recipeHost)
    rightColumn:SetPoint("TOPLEFT", leftColumn, "TOPRIGHT", 4, 0)
    rightColumn:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -8, 38)
    rightColumn:SetFrameLevel(panel:GetFrameLevel() + 1)
    -- 右栏裸 Frame，由内部 detailBg 专业背景画填充

    -- 右侧专业背景画（占满 rightColumn 内部）
    -- retail BLP 1024×1024 实际内容只在左上 676×549 (= recipe-background atlas region)，
    -- 降采样到 512×512 后内容 339×275。用 SetTexCoord 裁出有效区域再拉伸填满
    local detailBg = rightColumn:CreateTexture(nil, "BACKGROUND")
    detailBg:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 4, -4)
    detailBg:SetPoint("BOTTOMRIGHT", rightColumn, "BOTTOMRIGHT", -4, 4)
    detailBg:SetTexture(PROF_TEX .. "bg_default.tga")
    detailBg:SetTexCoord(0, 339/512, 0, 275/512)
    CreateInsetBackdrop(rightColumn)

    -- ============================================================
    -- 3. 专业图标 + 标题 + 关闭按钮
    -- ============================================================
    -- 使用法术书的专业图标，金属圆框保持在头像上方。
    local profIcon = panel.portrait
    -- 法术图标外侧有两像素银边。58 的圆图压入金圈内侧，避免露出方图的直边。
    profIcon:SetWidth(58)
    profIcon:SetHeight(58)

    local title = panel:CreateFontString(nil, "OVERLAY")
    DFUI.StylePanelTitle(panel, title, panel:GetScale(), {centerY=11})
    panel.tabStyle = "system"
    panel.tabInset = 22
    title:SetText(DFUI.L("专业技能"))
    panel.recipeHelp=DFUI.tools.HelpButton(panel,DFUI.L("专业技能"),DFUI.L("右键打开收藏和追踪菜单。Shift 点击配方可追踪，Shift 点击材料可查找来源配方。聊天框打开时优先插入链接。"),"page")
    panel.recipeHelp:SetPoint("TOPLEFT",panel,"TOPLEFT",57,-1)

    DFUI.CreateRedButton(panel, "close", function() panel:Hide() end, panel)

    -- ============================================================
    -- 4. 熟练度进度条
    -- ============================================================
    local rankBar = CreateRankBar(panel, LAYOUT.PANEL_SCALE, 451)
    rankBar:SetPoint("TOP",panel,"TOP",0,-32)

    -- ============================================================
    -- 5. 左页 — 配方列表
    -- ============================================================
    local listFrame = CreateFrame("Frame", nil, panel.recipeHost)
    -- 左栏内保留 20 行，行高 20、间隙 4，避开上方筛选和右侧滑块。
    listFrame:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 12, -48)
    listFrame:SetPoint("BOTTOMRIGHT", leftColumn, "BOTTOMRIGHT", -28, 24)
    listFrame:SetFrameLevel(panel:GetFrameLevel() + 3)

    local UpdateRecipeList  -- forward decl: 在 L1070+ 定义（拆为 Rebuild+Render+包装）
    local RebuildRecipeData    -- 数据层：全表扫描+过滤+图标预取
    local RenderRecipeButtons  -- 渲染层：仅读缓存（滚动热点路径）
    -- DF minimal 滚动条（整图皮肤，零 UV 切片；素材 media\tex\interface\buttons\minimal-sb-*）
    -- 根因复盘：旧 CreateMinimalScrollbar 对 tall-narrow atlas 做 SetTexCoord 切片，1.12/DXVK 渲染不出
    -- (箭头/thumb 中段空白)。现复用 DFUI.CreateRetailScrollbar 的整图范式（每部件独立小图、整张拉伸、零切片）。
    -- 复用 DFUI.CreateMinimalScrollbar 工厂(整图皮肤预设，core/tools.lua)；width/arrowH/pad 用默认
    local recipeScrollbar = DFUI.CreateMinimalScrollbar(leftColumn, listFrame, {
        slim = true, gap = 10,  -- 箭头与滑块间距 10px
        onScrollDelta = function(d)
            scrollOffset = scrollOffset + d * 3
            RenderRecipeButtons()
        end,
        onScrollAbs = function(r)
            local maxOff = math.max(0, table.getn(recipeCache) - MAX_RECIPE_BUTTONS)
            local nextOffset = math.floor(r * maxOff + 0.5)
            if nextOffset == scrollOffset then return end
            scrollOffset = nextOffset
            RenderRecipeButtons()
        end,
    })

    -- Layer C 图标常驻池: 每个唯一图标路径各建一个持久隐藏 1×1 纹理, **持有引用**防纹理缓存逐出。
    -- 根因(上滚卡/下滚不卡)：旧方案单一 warmTex 轮流 SetTexture 只持有最后一张引用，其余预热后变无引用→
    -- 进时间缓存。下滚(刚预热,时间缓存命中)顺；回头上滚时顶部图标的时间缓存已过期被逐出→需重新解码 BLP→卡。
    -- 实证：旧 warmTex 也是隐藏纹理而下滚不卡，证明隐藏 SetTexture 确实触发加载，问题仅在"没保住引用"。
    -- 持久池为每张图标常驻一个 Texture 引用→引用计数>0→永不逐出→双向滚动都命中常驻。可整层回退，零视觉/零每帧开销。
    local iconKeep = {}    -- [图标路径] = 持久隐藏 Texture (常驻引用，跨专业累积，面板生命周期内保留)
    local warmQueue = {}   -- 待建常驻纹理的图标路径 (分帧处理，避免打开瞬间集中解码造成单帧卡)
    local warmDone = {}    -- 去重: 已入队/已建池的路径

    -- 折叠全部按钮（模拟原版 "全部" header 行）
    local collapseAllBtn = CreateFrame("Button", nil, listFrame)
    collapseAllBtn:SetHeight(16)
    collapseAllBtn:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, 0)
    collapseAllBtn:SetPoint("RIGHT", listFrame, "RIGHT", -2, 0)  -- V21 listFrame 已收窄, 内边距 -2
    local collapseAllIcon = collapseAllBtn:CreateTexture(nil,"ARTWORK")
    collapseAllIcon:SetWidth(11)
    collapseAllIcon:SetHeight(8)
    collapseAllIcon:SetPoint("RIGHT",collapseAllBtn,"RIGHT",-10,0)
    local collapseAllLabel = collapseAllBtn:CreateFontString(nil, "OVERLAY")
    applyRole(collapseAllLabel, "groupTitle")
    collapseAllLabel:SetPoint("LEFT", collapseAllBtn, "LEFT", 10, 0)
    collapseAllLabel:SetPoint("RIGHT", collapseAllBtn, "RIGHT", -26, 0)
    collapseAllLabel:SetJustifyH("LEFT")
    collapseAllLabel:SetText(DFUI.L("全部"))

    -- 配方按钮工厂
    local function CreateRecipeButton(parent)
        local btn = CreateFrame("Button", nil, parent)
        btn:SetHeight(16)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        -- 收藏星标（左上角 12x11，普通行才显示）
        local favStar = btn:CreateTexture(nil, "OVERLAY")
        favStar:SetTexture(ART.."favorite.tga")
        favStar:SetWidth(12)
        favStar:SetHeight(11)
        favStar:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 1)
        favStar:Hide()
        btn.favStar = favStar

        -- Professions-recipe-header 三段直接拼接，保留纹理的暗色底。
        local headerLeft = btn:CreateTexture(nil, "BACKGROUND")
        headerLeft:SetTexture(PROF_TEX .. "hdr_left.tga")
        headerLeft:SetWidth(14); headerLeft:SetHeight(24)
        headerLeft:SetPoint("LEFT", btn, "LEFT", 0, 0)
        headerLeft:Hide()
        btn.headerLeft = headerLeft

        local headerRight = btn:CreateTexture(nil, "BACKGROUND")
        headerRight:SetTexture(PROF_TEX .. "hdr_right.tga")
        headerRight:SetWidth(14); headerRight:SetHeight(24)
        headerRight:SetPoint("RIGHT", btn, "RIGHT", 0, 0)
        headerRight:Hide()
        btn.headerRight = headerRight

        local headerMid = btn:CreateTexture(nil, "BACKGROUND")
        headerMid:SetTexture(PROF_TEX .. "hdr_mid.tga")
        headerMid:SetPoint("TOPLEFT", headerLeft, "TOPRIGHT", 0, 0)
        headerMid:SetPoint("BOTTOMRIGHT", headerRight, "BOTTOMLEFT", 0, 0)
        headerMid:Hide()
        btn.headerMid = headerMid

        -- 保留 DFUI 的金色选中与浅蓝悬停，用专业列表自己的渐变底纹。
        btn.hoverOverlay = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.selectedOverlay = btn:CreateTexture(nil, "BORDER")
        StyleRecipeHover(btn.hoverOverlay)
        btn.hoverOverlay:SetAllPoints(btn)
        btn.selectedOverlay:SetTexture(ART.."row-active.tga")
        btn.selectedOverlay:SetPoint("TOPLEFT",btn,"TOPLEFT",0,1)
        btn.selectedOverlay:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",0,-1)
        btn.selectedOverlay:Hide()

        -- 配方产物图标
        local recipeIcon = btn:CreateTexture(nil, "ARTWORK")
        recipeIcon:SetWidth(20)
        recipeIcon:SetHeight(20)
        recipeIcon:SetPoint("LEFT", btn, "LEFT", 10, 0)
        recipeIcon:Hide()
        btn.recipeIcon = recipeIcon

        -- 难度图标 (DF retail icon-skill-high/medium/low, 仅 tradeskill 模式)
        local skillIcon = btn:CreateTexture(nil, "ARTWORK")
        skillIcon:SetWidth(13)
        skillIcon:SetHeight(15)
        skillIcon:Hide()
        btn.skillIcon = skillIcon

        local collapseIcon = btn:CreateTexture(nil,"ARTWORK")
        collapseIcon:SetPoint("RIGHT",btn,"RIGHT",-10,0)
        collapseIcon:SetWidth(11)
        collapseIcon:SetHeight(8)
        btn.collapseIcon = collapseIcon

        local nameText = btn:CreateFontString(nil, "OVERLAY")
        applyRole(nameText, "rowMain")
        nameText:SetPoint("LEFT", btn, "LEFT", 18, 0)
        nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetHeight(20)
        btn.nameText = nameText
        local count = btn:CreateFontString(nil, "OVERLAY")
        applyRole(count, "rowSub")
        count:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        count:SetJustifyH("RIGHT")
        btn.countText = count

        btn.recipeIndex = nil
        btn.isHeader = false
        return btn
    end

    local function SetButtonSelected(btn, isSelected)
        if isSelected then
            btn.hoverOverlay:Hide()
            btn.selectedOverlay:Show()
        else
            btn.selectedOverlay:Hide()
            btn.hoverOverlay:Show()
        end
    end

    -- ============================================================
    -- 6. 右页 — 配方详情
    -- ============================================================
    local detailFrame = CreateFrame("Frame", nil, panel.recipeHost)
    detailFrame:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 2, -6)
    detailFrame:SetPoint("BOTTOMRIGHT", rightColumn, "BOTTOMRIGHT", -18, 48)
    detailFrame:SetFrameLevel(panel:GetFrameLevel() + 3)

    -- V5 detailFrame: 1.12 内置 SetBackdrop nineslice (替代 V4 textPanel + 自制 shadow)
    -- alpha 0.40 暗底, 让专业背景画局部透出, 同时为右侧内容提供凹陷容器边框
    -- V8.7 删除 detailFrame InsetFrame (右侧已有 rightColumn 单层 InsetFrame, 避免"框中框")

    -- CircularGiantItemButtonTemplate，按钮 54、图标 46、品质框 68。
    local detailIconBtn = CreateFrame("Button", nil, detailFrame)
    detailIconBtn:SetWidth(54)
    detailIconBtn:SetHeight(54)
    detailIconBtn:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", LAYOUT.REAGENT_LABEL_X, -18)

    -- 1.12 has no MaskTexture. The 68-unit quality ring is opaque at radii
    -- 23..25. Keep every step under that rim, with one continuous 5/64 crop.
    -- Both anchors use the same center so neighboring strips share pixel edges.
    do
        local slices={}
        local function slice(top,bottom,half)
            local part=detailIconBtn:CreateTexture(nil,"BACKGROUND")
            part:SetPoint("TOPLEFT",detailIconBtn,"CENTER",-half,-top)
            part:SetPoint("BOTTOMRIGHT",detailIconBtn,"CENTER",half,-bottom)
            local scale=54/(64*46)
            part:SetTexCoord(.5-half*scale,.5+half*scale,.5+top*scale,.5+bottom*scale)
            table.insert(slices,part)
        end
        slice(-9,9,23)
        for _,span in ipairs({{9,14,21},{14,18,18},{18,21,14},{21,23,9}}) do
            slice(span[1],span[2],span[3])
            slice(-span[2],-span[1],span[3])
        end
        local last
        function detailIconBtn:SetOutputIcon(path)
            path=path or DEFAULT_ICON
            if path==last then return end
            last=nil
            for _,part in ipairs(slices) do
                if not DFUI.TrySetTexture(part,path) then
                    -- Never leave pieces of the previously selected recipe visible.
                    for _,piece in ipairs(slices) do
                        piece:SetTexture(nil)
                        piece:SetTexture(DEFAULT_ICON)
                    end
                    return
                end
            end
            last=path
        end
    end
    local detailIconBorder = detailIconBtn:CreateTexture(nil, "ARTWORK")
    detailIconBorder:SetWidth(68)
    detailIconBorder:SetHeight(68)
    detailIconBorder:SetPoint("CENTER",detailIconBtn,"CENTER",0,0)
    do
        local highlight = detailIconBtn:CreateTexture(nil,"HIGHLIGHT")
        highlight:SetTexture(ART.."output-white.tga")
        highlight:SetWidth(66)
        highlight:SetHeight(66)
        highlight:SetBlendMode("ADD")
        highlight:SetAlpha(.2)
        highlight:SetPoint("CENTER",detailIconBtn,"CENTER",0,0)
    end

    local detailName = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(detailName, "groupTitle")
    detailName:SetPoint("LEFT", detailIconBtn, "RIGHT", 14, 0)  -- LEFT-LEFT 中线对齐图标中点（去手调 +17）
    detailName:SetWidth(440)
    detailName:SetHeight(24)
    detailName:SetJustifyH("LEFT")

    -- detail ☆ 收藏指示 (retail OutputText 旁的 favorite 标记)
    local detailFavStar = detailFrame:CreateTexture(nil, "OVERLAY")
    detailFavStar:SetTexture(ART.."favorite.tga")
    detailFavStar:SetWidth(20); detailFavStar:SetHeight(18)
    detailFavStar:Hide()

    -- 数量与标题左对齐，完整保留品质圈和收藏星标。
    local outputCount = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(outputCount, "value")
    outputCount:SetPoint("TOPLEFT", detailName, "BOTTOMLEFT", 0, -3)
    outputCount:SetJustifyH("LEFT")
    outputCount:Hide()

    -- 冷却和需求条件，冷却中改为红色
    local detailCooldown = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(detailCooldown, "note")
    detailCooldown:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", LAYOUT.REAGENT_LABEL_X, LAYOUT.DETAIL_INFO_Y)  -- retail风:下沉图标下方左缘 x=28 对齐材料(锚 detailFrame)
    detailCooldown:SetWidth(400)
    detailCooldown:SetJustifyH("LEFT")  -- 关键:SetWidth(400)后默认 CENTER 会把短文本居中右移,破坏与材料左对齐

    local detailRequire = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(detailRequire, "note")
    detailRequire:SetPoint("TOPLEFT", detailCooldown, "BOTTOMLEFT", 0, -6)
    detailRequire:SetWidth(400)
    detailRequire:SetJustifyH("LEFT")  -- 同上:补左对齐,否则"需要:xxx"在 400px 框内居中

    -- 配方正文与列表文字按同一面板缩放折算。
    local detailDesc = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(detailDesc, "body")
    detailDesc:SetPoint("TOPLEFT", detailRequire, "BOTTOMLEFT", 0, LAYOUT.DETAIL_LINE_GAP)  -- 跳过死字段 points
    detailDesc:SetWidth(LAYOUT.DETAIL_DESC_WIDTH)
    detailDesc:SetHeight(LAYOUT.DETAIL_DESC_MAXH)  -- 限高防长描述侵入固定材料区
    detailDesc:SetJustifyH("LEFT")
    detailDesc:SetJustifyV("TOP")
    local descHover = CreateFrame("Frame", nil, detailFrame)
    descHover:SetAllPoints(detailDesc)
    descHover:EnableMouse(true)
    descHover:Hide()
    detailFrame.info=DFUI.tools.HelpButton(detailFrame)

    -- reagentLabel (retail Reagents container Label, OUTLINE 保浮在背景画上可读)
    local reagentLabel = detailFrame:CreateFontString(nil, "OVERLAY")
    applyRole(reagentLabel, "groupTitle")
    reagentLabel:SetText(DFUI.L("材料"))
    local reagentRule = detailFrame:CreateTexture(nil, "BACKGROUND")
    reagentRule:SetTexture("Interface\\Buttons\\WHITE8X8")
    reagentRule:SetPoint("LEFT", reagentLabel, "RIGHT", 10, 0)
    reagentRule:SetHeight(1)
    local ruleWidth=2 * LAYOUT.REAGENT_COL_PITCH + LAYOUT.REAGENT_SLOT_W - 58
    reagentRule:SetWidth(ruleWidth)
    reagentRule:SetGradientAlpha("HORIZONTAL", .83,.68,.39,.65, .83,.68,.39,0)

    -- 材料格 180×50，图标 39×39，边框向右下延伸 1。
    local function CreateReagentSlot(parent)
        local slot = CreateFrame("Frame", nil, parent)
        slot:SetWidth(LAYOUT.REAGENT_SLOT_W)
        slot:SetHeight(50)

        local iconFrame = CreateFrame("Button", nil, slot)
        iconFrame:SetWidth(39)
        iconFrame:SetHeight(39)
        iconFrame:SetPoint("LEFT", slot, "LEFT", 0, 0)

        local icon = iconFrame:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(iconFrame)
        slot.icon = icon

        -- 独立 64×64 贴图中的金属边。初始用中性框，详情刷新时再按品质切换。
        local border = iconFrame:CreateTexture(nil, "OVERLAY")
        DFUI.ItemArt.Border(border, nil)
        border:SetPoint("TOPLEFT",iconFrame,"TOPLEFT",0,0)
        border:SetWidth(40)
        border:SetHeight(40)
        slot.border = border

        -- nameText (retail LEFT x=46 from slot LEFT, i.e. iconFrame RIGHT +7, 无 OUTLINE)
        local nameText = slot:CreateFontString(nil, "OVERLAY")
        applyRole(nameText, "rowMain")
        nameText:SetPoint("LEFT", iconFrame, "RIGHT", 8, 6)  -- LEFT 锚=文字中线对齐图标中点；+6 给下方 count 让位
        nameText:SetPoint("RIGHT", slot, "RIGHT", -5, 0)
        nameText:SetJustifyH("LEFT")
        slot.nameText = nameText

        -- countText (retail BOTTOMRIGHT 小字, 我们用 TOPLEFT 下方 -2 间距)
        local countText = slot:CreateFontString(nil, "OVERLAY")
        applyRole(countText, "rowSub")
        countText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -4)
        slot.countText = countText
        local shortage = slot:CreateFontString(nil, "OVERLAY")
        applyRole(shortage, "rowSub")
        shortage:SetTextColor(1, .4, .4)
        local shade = slot:CreateTexture(nil, "ARTWORK")
        shade:SetTexture(.22, .08, .05, .94)
        shade:SetPoint("TOPLEFT", shortage, "TOPLEFT", -3, 1)
        shade:SetPoint("BOTTOMRIGHT", shortage, "BOTTOMRIGHT", 3, -1)
        shortage:Hide()
        shade:Hide()
        slot.shortage, slot.shortageBg = shortage, shade

        -- 高亮与按钮扩展后的范围一致，放在父格底层，避免漂白品质框、数字和缺口。
        local hover = slot:CreateTexture(nil, "BACKGROUND")
        StyleRecipeHover(hover)
        hover:SetPoint("LEFT", slot, "LEFT", 0, 0)
        hover:SetWidth(LAYOUT.REAGENT_SLOT_W)
        hover:SetHeight(40)
        hover:Hide()
        iconFrame.materialHover = hover
        iconFrame:SetHitRectInsets(0, 39 - LAYOUT.REAGENT_SLOT_W, 0, -1)
        slot.iconFrame = iconFrame
        return slot
    end

    local OUTPUT_FRAME = {
        [1]=ART.."output-white.tga",
        [2]=ART.."output-green.tga", [3]=ART.."output-blue.tga",
        [4]=ART.."output-purple.tga", [5]=ART.."output-orange.tga",
    }
    -- 1.12 vanilla item quality 颜色头映射 (|cffXXXXXX prefix)
    -- 比 GetItemInfo 更可靠：itemLink 本身就带颜色码，不需要 itemCache
    local LINK_COLOR_TO_RARITY = {
        ["9d9d9d"] = 0,  -- 灰 poor
        ["ffffff"] = 1,  -- 白 common
        ["1eff00"] = 2,  -- 绿 uncommon
        ["0070dd"] = 3,  -- 蓝 rare
        ["a335ee"] = 4,  -- 紫 epic
        ["ff8000"] = 5,  -- 橙 legendary
    }
    -- 详情与追踪快照按同一规则选择品质框。滚动和背包刷新只读取快照。
    local function ItemQuality(link, name)
        if link then
            local _, _, color = string.find(link, "|cff(%x%x%x%x%x%x)")
            local quality = color and LINK_COLOR_TO_RARITY[string.lower(color)]
            if quality then return quality, true end
        end
        local _, _, _, quality = pcall(GetItemInfo, link or name)
        return quality
    end
    -- ============================================================
    -- 7. 底部操作区：复用公共红金按钮，保留各专业的操作和数量逻辑。
    -- ============================================================
    local createBtn = DFUI.CreateActionButton(panel.recipeHost, 130, DFUI.L("制作"), nil, nil, LAYOUT.PANEL_SCALE)
    createBtn:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -20, 8)

    local cancelBtn = DFUI.CreateActionButton(panel.recipeHost, 100, DFUI.L("取消"), nil, nil, LAYOUT.PANEL_SCALE)
    cancelBtn:SetPoint("RIGHT", createBtn, "LEFT", -14, 0)

    -- 训练点数显示（仅宠物训练模式，在取消按钮左侧）
    local trainingPointsText = panel.recipeHost:CreateFontString(nil, "OVERLAY")
    applyRole(trainingPointsText, "body")
    trainingPointsText:SetPoint("RIGHT", cancelBtn, "LEFT", -12, 0)
    trainingPointsText:Hide()

    local createAllBtn = DFUI.CreateActionButton(panel.recipeHost, 110, DFUI.L("全部"), nil, nil, LAYOUT.PANEL_SCALE)
    createAllBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -14, 0)

    local incrementBtn = DFUI.CreateActionButton(panel.recipeHost, 26, "+", nil, nil, LAYOUT.PANEL_SCALE)
    incrementBtn:SetPoint("RIGHT", createAllBtn, "LEFT", -12, 0)

    local inputBoxBg = CreateFrame("Frame", nil, panel.recipeHost)
    inputBoxBg:SetWidth(60)
    inputBoxBg:SetHeight(24)
    inputBoxBg:SetPoint("RIGHT", incrementBtn, "LEFT", -3, 0)
    inputBoxBg:SetFrameLevel(panel:GetFrameLevel() + 5)
    CreateInsetBackdrop(inputBoxBg, true)

    local inputBox = CreateFrame("EditBox", nil, inputBoxBg)
    inputBox:SetPoint("TOPLEFT", inputBoxBg, "TOPLEFT", 4, -3)
    inputBox:SetPoint("BOTTOMRIGHT", inputBoxBg, "BOTTOMRIGHT", -4, 3)
    inputBox:SetAutoFocus(false)
    applyRole(inputBox, "input")
    inputBox:SetJustifyH("CENTER")
    inputBox:SetText("1")
    inputBox:SetNumeric(true)
    inputBox:SetFrameLevel(inputBoxBg:GetFrameLevel() + 1)
    inputBox:SetScript("OnEscapePressed", function() inputBox:ClearFocus() end)
    inputBox:SetScript("OnEnterPressed", function() inputBox:ClearFocus() end)

    local decrementBtn = DFUI.CreateActionButton(panel.recipeHost, 26, "-", nil, nil, LAYOUT.PANEL_SCALE)
    decrementBtn:SetPoint("RIGHT", inputBoxBg, "LEFT", -3, 0)


    -- 搜索框 (Frame 容器承载 Backdrop + 裸 EditBox)
    local searchBg = CreateFrame("Frame", nil, panel.recipeHost)
    searchBg:SetWidth(156)
    searchBg:SetHeight(20)
    searchBg:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 12, -15)
    searchBg:SetFrameLevel(panel:GetFrameLevel() + 5)
    -- V5 搜索框: 1.12 内置 SetBackdrop nineslice
    local searchBox = CreateFrame("EditBox", nil, searchBg)
    searchBox:SetPoint("RIGHT", searchBg, "RIGHT", 0, 0)
    searchBox:SetWidth(151)  -- 左端盖向外延伸 5，控件总宽 156
    searchBox:SetHeight(20)
    searchBox:SetAutoFocus(false)
    searchBox:SetFrameLevel(searchBg:GetFrameLevel() + 1)
    local searchPlaceholder = DFUI.StylePanelSearch(searchBox, panelSize("input"))
    searchPlaceholder:SetText(DFUI.L("搜索配方..."))


    -- ============================================================
    -- 8. 数据函数 (全部定义在此，闭包安全引用)
    -- ============================================================

    local function UpdateRankBar()
        if not currentMode then return end
        local name, rank, maxRank
        if currentMode == "tradeskill" then
            name, rank, maxRank = GetTradeSkillLine()
        elseif currentMode == "craft" then
            if GetCraftDisplaySkillLine then
                name, rank, maxRank = GetCraftDisplaySkillLine()
            end
            if not name then
                name = GetCraftName and GetCraftName() or "Craft"
            end
        end
        -- 标题用显示名（Tab 上的名字），保证一致
        local displayName = activeProfName and (PROF_DISPLAY_NAME[activeProfName] or activeProfName)
        local caption = displayName or name
        if caption then
            title:SetText(DFUI.TruncateToWidth(caption, panel:GetWidth() - 180, title))
        end
        rank = rank or 0
        maxRank = maxRank or 0
        if maxRank > 0 then
            local rankName = "初级"
            if maxRank >= 300 then rankName = "大师"
            elseif maxRank >= 225 then rankName = "专家"
            elseif maxRank >= 150 then rankName = "熟练"
            end
            rankBar:Update(activeProfName,rank,maxRank,rankName .. "  " .. rank .. " / " .. maxRank)
        else
            rankBar:Reset()
        end
    end

    local UpdateDetail  -- 前向声明，供 UpdateRecipeList 内部引用

    -- 同一配方的材料变化、搜索及列表重排不应重置数量。界面展示和实际下单均校验可制作上限。
    function inputBox:ClampCount(value)
        local count = math.floor(tonumber(value or self:GetText()) or 1)
        count = math.min(self.available or 1, math.max(1, count))
        if self:GetText() ~= tostring(count) then self:SetText(tostring(count)) end
        if self.UpdateTotals then self:UpdateTotals() end
        return count
    end
    inputBox:EnableMouseWheel(true)
    inputBox:SetScript("OnMouseWheel", function()
        if currentMode=="tradeskill" and inputBox.ready and selectedIndex and arg1~=0 then
            local step=IsShiftKeyDown() and 10 or 1
            inputBox:ClampCount((tonumber(inputBox:GetText()) or 1)+(arg1>0 and step or -step))
        end
    end)
    inputBox:SetScript("OnEditFocusLost", function()
        if selectedIndex and currentMode == "tradeskill" then inputBox:ClampCount() end
    end)

    local function enableAction(btn, enabled)
        if enabled then btn:Enable() else btn:Disable() end
        btn:SetEnabledDF(enabled)
    end
    function inputBox:RefreshRecipe(name, available, blocked)
        local trade = currentMode == "tradeskill"
        self.available = math.max(0, tonumber(available) or 0)
        local ready = name and not blocked and (not trade or self.available > 0)
        self.ready = ready
        self.hasTarget = name ~= nil
        enableAction(createBtn, ready)
        enableAction(createAllBtn, trade and ready)
        enableAction(incrementBtn, trade and ready)
        enableAction(decrementBtn, trade and ready)
        self:EnableMouse(trade and ready and true or false)
        if not (trade and ready) then self:ClearFocus() end
        if trade and name then
            self:ClampCount(self.recipe == name and self.profession == activeProfName and self:GetText() or 1)
            self.recipe, self.profession = name, activeProfName
        elseif trade then
            self:ClampCount(0)
        end
        if not name then
            if self.UpdateHints then self:UpdateHints() end
            detailFrame.info:SetHelp()
            detailFrame:Hide()
            trainingPointsText:Hide()
        end
    end

    local recipes = {generation=0, filters={}}
    -- 行号只在本次快照中有效。两套 API 的副名称位置不同，读列表、详情和提交共用解析。
    local function ReadRecipe(i)
        if currentMode == "tradeskill" then
            local ok, name, kind, count, expanded = pcall(GetTradeSkillInfo, i)
            if ok then return name, kind, count, expanded, "" end
        elseif currentMode == "craft" then
            local ok, name, sub, kind, count, expanded = pcall(GetCraftInfo, i)
            if ok then return name, kind, count, expanded, sub or "" end
        end
    end

    -- A button may be recycled or a different profession may open between
    -- mouse down and click. Keep the normal action button's press artwork.
    function recipes:GuardPress(button, row)
        local down, click = button:GetScript("OnMouseDown"), button:GetScript("OnClick")
        local pressed
        DFUI.env.HookScript(button,"OnHide",function()
            if pressed then pressed.cancelled=true end
        end)
        local function target()
            if row then return button.recipe end
            return self.target
        end
        button:SetScript("OnMouseDown", function()
            local item = target()
            pressed = {generation=self.generation, profession=activeProfName,
                index=item and item.index, name=item and item.name, sub=item and item.subName,
                header=item and item.isHeader, expanded=item and item.isExpanded}
            if down then down() end
        end)
        button:SetScript("OnClick", function()
            local old = pressed
            pressed = nil
            if old then
                local item = target()
                if old.cancelled or old.generation ~= self.generation or old.profession ~= activeProfName
                    or not item or item.index ~= old.index or item.name ~= old.name
                    or item.subName ~= old.sub or item.isHeader ~= old.header
                    or (old.header and item.isExpanded ~= old.expanded) then
                    -- 原生复选框在触发 OnClick 前已自动切换。
                    if button == self.trackCheck then self:RefreshTrack() end
                    return
                end
                if row then
                    local name, kind, _, expanded, sub = ReadRecipe(old.index)
                    if name ~= old.name or sub ~= old.sub or (kind == "header") ~= old.header
                        or (old.header and old.expanded ~= expanded) then
                        UpdateRecipeList()
                        return
                    end
                end
            end
            click()
        end)
    end

    -- Resolve visible, selected and tracked recipes first. Other icons are
    -- fetched by the existing texture warmup, never by index across rebuilds.
    function recipes:Icon(item)
        if not item.icon and not item.isHeader then
            local iconFn = GetCraftIcon
            if currentMode == "tradeskill" then iconFn = GetTradeSkillIcon end
            local ok, tex = pcall(iconFn, item.index)
            if ok and tex then
                item.icon = tex
                if not warmDone[tex] then
                    table.insert(warmQueue, tex)
                    warmDone[tex] = true
                end
            end
        end
        return item.icon
    end

    local function ReadRows()
        local rows, seen = {}, {}
        local countFn = GetNumCrafts
        if currentMode == "tradeskill" then countFn = GetNumTradeSkills end
        local n = countFn() or 0
        for i = 1, n do
            local name, kind, count, expanded, sub = ReadRecipe(i)
            if name and kind then
                local item = {index=i, name=name, skillType=kind, numAvail=count, isExpanded=expanded,
                    subName=sub, isHeader=kind=="header"}
                if not item.isHeader then
                    item.key = name .. "\001" .. sub
                    item.searchName = string.lower(name.." "..sub.." "..string.gsub(sub,"^Rank ","等级 ").." "..string.gsub(sub,"^Rank ",DFUI.L("等级").." "))
                    if seen[item.key] then
                        seen[item.key].ambiguous = true
                        item.ambiguous = true
                    end
                    seen[item.key] = item
                    if sub ~= "" then item.suffix = " (" .. string.gsub(sub, "^Rank ", DFUI.L("等级").." ") .. ")" end
                    item.countText = item.numAvail and item.numAvail > 0 and ("[" .. item.numAvail .. "]") or ""
                    -- Layer A: 预计算难度图标文件名（仅 tradeskill 模式）
                    if currentMode == "tradeskill" then
                        if item.skillType == "optimal" then item.skillKey = "skill-high.tga"
                        elseif item.skillType == "medium" then item.skillKey = "skill-medium.tga"
                        elseif item.skillType == "easy" then item.skillKey = "skill-low.tga"
                        else item.skillKey = nil end
                    else
                        item.skillKey = nil
                    end
                    -- Layer A: 难度色（DIFFICULTY_COLORS 子表引用，零新建表）+ 收藏态
                    item.color = DIFFICULTY_COLORS[item.skillType] or DIFFICULTY_COLORS.default
                    item.isFav = IsFavorite(item)
                end
                table.insert(rows, item)
            end
        end
        return rows
    end

    -- BAG_UPDATE changes quantities independently of recipe artwork and names.
    -- Reject the whole snapshot on structural changes; never reuse a stale index.
    function recipes:RefreshCounts()
        local rows = self.rows
        if not rows or not activeProfName then return false end
        local count, profession = GetNumCrafts, GetCraftName
        if currentMode == "tradeskill" then count, profession = GetNumTradeSkills, GetTradeSkillLine end
        if not profession or profession() ~= self.apiName or count() ~= table.getn(rows) then return false end
        for i, item in ipairs(rows) do
            local name, kind, qty, expanded, sub = ReadRecipe(i)
            if not name or not kind or item.ambiguous or item.index ~= i or item.name ~= name
                or item.subName ~= sub or item.skillType ~= kind or item.isExpanded ~= expanded then
                return false
            end
            if not item.isHeader and qty ~= item.numAvail then
                item.numAvail = qty
                item.countText = qty and qty > 0 and ("[" .. qty .. "]") or ""
                item.shortName = nil
            end
        end
        return true
    end

    -- 后台刷新若丢失选中配方，禁止切到下一项。用户主动改筛选或首次打开才默认选首项。
    RebuildRecipeData = function(filterOnly)
        if not currentMode then return end
        if not filterOnly or not recipes.rows then recipes.rows = ReadRows() end
        if recipes.rows ~= recipes.warming then
            recipes.warming, recipes.nextIcon, recipes.nextMaterial = recipes.rows, 1, 1
        end
        local query = string.lower(searchBox:GetText() or "")
        local _, _, material = string.find(query, "^材料:%s*(.*)$")
        if not material then _, _, material = string.find(query, "^材料：%s*(.*)$") end
        if not material then _, _, material = string.find(query, "^mat:%s*(.*)$") end
        if material then query = material end
        local filters = recipes.filters
        local filtering = query ~= "" or filters.mats or filters.favorite or filters.tracked
        local previous = recipes.target
        local first, selected, selectedRow, header, anyCollapsed, hasHeaders
        local matches = 0
        local visible = {}
        for _, item in ipairs(recipes.rows) do
            if item.isHeader then
                hasHeaders = true
                header = item
                if not item.isExpanded then
                    anyCollapsed = true
                    if not filtering then table.insert(visible, item) end
                    header = nil
                end
            elseif (not filters.mats or (item.numAvail or 0) > 0)
                and (not filters.favorite or item.isFav)
                and (not filters.tracked or recipes:TrackedIndex(item))
                and (query == "" or string.find(material and recipes:MaterialNames(item) or item.searchName, query, 1, true)) then
                if header then table.insert(visible, header); header = nil end
                table.insert(visible, item)
                matches = matches + 1
                first = first or item
                if previous and item.key == previous.key and not item.ambiguous then
                    selected, selectedRow = item, table.getn(visible)
                end
            end
        end
        local manual = recipes.filterChanged
        recipes.filterChanged = nil
        if manual then
            recipes.needsSelection = nil
            -- 放宽筛选后保持选中配方可见。后台更新不抢用户的滚动位置。
            if selectedRow then scrollOffset = math.max(0, selectedRow - MAX_RECIPE_BUTTONS) end
        elseif previous and not selected then
            recipes.needsSelection = true
        end
        if not selected and not recipes.needsSelection then selected = first end
        recipes.target = selected
        selectedIndex = selected and selected.index
        recipeCache = visible
        recipes.noMatch = filtering and not first
        recipes.hasHeaders, recipes.anyCollapsed = hasHeaders, anyCollapsed
        recipes.matches = filtering and matches or nil
    end

    -- Octo 的 BuildColoredListString 按名称、满足标记成对读取。
    -- 保留中间和末尾的 nil，不能用 table.getn 判断工具个数。
    -- 旧客户端的场地标记可能恒为 1，不能据此判断距离。
    local stations = {
        ["熔炉"]=true, ["Forge"]=true, ["黑熔炉"]=true, ["Black Forge"]=true,
        ["铁砧"]=true, ["Anvil"]=true, ["黑铁砧"]=true, ["Black Anvil"]=true,
        ["烹饪用火"]=true, ["Cooking Fire"]=true, ["月亮井"]=true, ["Moonwell"]=true,
        ["炼金实验室"]=true, ["Alchemy Lab"]=true, ["织布机"]=true, ["Loom"]=true,
        ["冰怒铁砧"]=true, ["Icebellow Anvil"]=true,
    }
    -- pfQuest 的坐标单位是百分比，地图尺寸单位是码。只查当前地图，不切换玩家地图。
    -- 点位有舍入及缺漏，10 码估算只用于着色，不据此拦截制作。
    local stationPoints = {}
    local function NearStation(name)
        if not (GetPlayerMapPosition and GetRealZoneText
            and pfMap and pfMap.GetMapID and pfMap.GetMapNameByID and pfMap.minimap_sizes
            and pfDatabase and pfDatabase.GetIDByName and pfDB and pfDB.objects
            and pfDB.objects.data and pfDB.objects.loc) then return end
        local x, y = GetPlayerMapPosition("player")
        if not x or not y or (x == 0 and y == 0) then return end
        local zone = pfMap:GetMapID()
        local size = pfMap.minimap_sizes[zone]
        if not size or pfMap:GetMapNameByID(zone) ~= GetRealZoneText() then return end
        local points = stationPoints[name]
        if not points then
            points = {}
            for id in pairs(pfDatabase:GetIDByName(name, "objects")) do
                local obj = pfDB.objects.data[id]
                if obj and obj.coords then
                    for _, pos in ipairs(obj.coords) do
                        local map = pos[3]
                        points[map] = points[map] or {}
                        table.insert(points[map], pos)
                    end
                end
            end
            stationPoints[name] = points
        end
        if not points[zone] then return end
        for _, pos in ipairs(points[zone]) do
            local dx, dy = (x - pos[1]/100)*size[1], (y - pos[2]/100)*size[2]
            if dx*dx + dy*dy <= 10*10 then return true end
        end
    end

    local function RequirementStatus(attempt, ok, ...)
        if not ok then return "|cffff6666"..DFUI.L("制造条件不可用").."|r", true, nil, "制造条件不可用" end
        local text, missing, station, blockedHint, pendingHint
        for i = 1, arg.n, 2 do
            local name, met = arg[i], arg[i+1]
            if type(name) == "string" and name ~= "" then
                name = string.gsub(string.gsub(name, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
                name = string.gsub(name, "^%s*(.-)%s*$", "%1")
                local available = met and met ~= 0 and met ~= "0"
                local color = "|cff66ff66"
                local label = name
                -- 只有客户端明确缺失或本次提交被拒绝才拦截。地图只提供位置估算。
                if available and stations[name] then
                    station = name
                    if attempt and attempt.station == name and attempt.state == "rejected" then
                        available = false
                    elseif not (attempt and attempt.station == name and attempt.confirmed) then
                        color = "|cffffd46b"
                        if NearStation(name) then
                            label = name .. DFUI.L("（附近）")
                        else
                            label = name .. DFUI.L("（待确认）")
                            pendingHint = pendingHint or string.format(DFUI.L("请在%s旁制作"),name)
                        end
                    end
                end
                if not available then
                    missing, color = true, "|cffff6666"
                    blockedHint = blockedHint or string.format(stations[name] and DFUI.L("请靠近%s") or DFUI.L("需要%s"),name)
                end
                text = (text and text .. ", " or "") .. color .. label .. "|r"
            end
        end
        return text, missing, station, blockedHint or pendingHint
    end

    function recipes:IsTraining()
        return currentMode == "craft" and (activeProfName == "训练野兽" or activeProfName == "宠物训练"
            or activeProfName == "宠物技能" or activeProfName == "野兽训练"
            or activeProfName == "Pet Training" or activeProfName == "Beast Training")
    end

    function recipes:TrainingStatus(index)
        if UnitExists and not UnitExists("pet") then return "|cffff6666"..DFUI.L("请先召唤宠物").."|r", true end
        local ok, name, _, kind, _, _, cost, level = pcall(GetCraftInfo, index)
        if not ok or not name or not kind then return "|cffff6666"..DFUI.L("暂时无法读取学习条件").."|r", true end
        local needLevel, needPoints
        if level and level > 0 then needLevel = DFUI.L("宠物等级 ")..level end
        if cost and cost > 0 then needPoints = cost.." "..DFUI.L("训练点") end
        local total, spent
        if GetPetTrainingPoints then total, spent = GetPetTrainingPoints() end
        local petLevel = UnitLevel and UnitLevel("pet")
        return RequirementStatus(nil, true, needLevel, petLevel and level and petLevel >= level,
            needPoints, total and cost and total - (spent or 0) >= cost)
    end

    function recipes:HasMaterials(index, count)
        local num, info = GetCraftNumReagents, GetCraftReagentInfo
        if currentMode == "tradeskill" then num, info = GetTradeSkillNumReagents, GetTradeSkillReagentInfo end
        local ok, n = pcall(num, index)
        if not ok or type(n) ~= "number" or n < 0 then return false end
        for i = 1, n do
            local valid, name, _, need, have = pcall(info, index, i)
            if not valid or not name or type(need)~="number" or need<=0
                or type(have)~="number" or have < need * count then return false end
        end
        return true
    end

    function recipes:ReadRequirements(index)
        index = index or selectedIndex
        local api
        if currentMode == "tradeskill" then api = GetTradeSkillTools
        elseif currentMode == "craft" then api = GetCraftSpellFocus end
        local text, missing, station, hint
        local attempt = self.attempt
        if attempt and (not self.target or self.target.key ~= attempt.key or index ~= attempt.index) then
            self.attempt, attempt = nil, nil
        elseif attempt and attempt.state == "rejected" and attempt.x then
            local x, y = GetPlayerMapPosition("player")
            if x ~= attempt.x or y ~= attempt.y then self.attempt, attempt = nil, nil end
        end
        if api and index then text, missing, station, hint = RequirementStatus(attempt, pcall(api, index)) end
        if attempt and station ~= attempt.station then self.attempt = nil end
        if self:IsTraining() and index then
            local training, blocked = self:TrainingStatus(index)
            if training then text = text and text .. ", " .. training or training end
            missing = missing or blocked
        end
        return text, missing, station, hint
    end

    -- 场地判断随选择变化，已提交的制作则可在浏览其他配方时继续。
    -- Dock inside the existing count lane. The HUD anchor and the player's
    -- normal cast bar remain independent, including when this panel is closed.
    function recipes:StopMeter()
        if self.meter then self.meter:Hide() end
        if self.repeatCount and self.progress then self.progress:Show() end
    end
    function recipes:Meter(ms)
        local cast=self.cast
        if not DFUI.tempDB.TradeSkill.craftProgress or self:IsTraining()
            or not panel.recipeHost:IsVisible() or not ms or ms<=0 then return end
        if not self.meter then
            local m=CreateFrame("Frame",nil,panel.recipeHost)
            self.meter=m
            panel.craftMeter=m
            m:Hide()
            m:SetWidth(136) m:SetHeight(21)
            m:SetPoint("RIGHT",decrementBtn,"LEFT",-10,0)
            m:EnableMouse(false)
            local bg=m:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints(m)
            bg:SetTexture(.04,.07,.11,.95)
            m.fill=m:CreateTexture(nil,"ARTWORK")
            m.fill:SetPoint("LEFT",m,"LEFT",1,0)
            m.fill:SetHeight(19)
            m.fill:SetTexture(PROF_TEX.."rankbar_fill_blue.tga")
            m.text=applyRole(m:CreateFontString(nil,"OVERLAY"),"body")
            m.text:SetPoint("CENTER",m,"CENTER",0,0)
            m:SetScript("OnUpdate",function()
                local active=self.cast
                if not active or not active.running or not active.ends or not DFUI.tempDB.TradeSkill.craftProgress then
                    self:StopMeter() return
                end
                local left=math.max(0,active.ends-GetTime())
                if left==0 then self:StopMeter() return end
                local fraction=math.max(0,1-left/active.duration)
                m.fill:SetWidth(math.max(1,134*fraction))
                local t=string.format("%.1f",left)
                local count=self.repeatCount or active.left
                if count>1 then t="x"..count.."   "..t end
                if m.last~=t then
                    if DFUI.MeasureWidth(t,m.text)>132 then self:StopMeter() return end
                    m.text:SetText(t)
                    m.last=t
                end
            end)
        end
        if self.meter.sweep and DFUI.Motion then DFUI.Motion.stop(self.meter.sweep,"finish") end
        cast.duration=ms/1000
        cast.ends=GetTime()+cast.duration
        self.progress:Hide()
        self.meter:Show()
        self.meter:GetScript("OnUpdate")()
    end
    function recipes:ClearCast()
        self.repeatCount=nil
        self:StopMeter()
        if self.progress then self.progress:Hide() end
        self.cast = nil
        enableAction(cancelBtn, false)
    end

    function recipes:CastEvent(ev, name, ms)
        local cast = self.cast
        if not cast or ev == "UI_ERROR_MESSAGE" then return end
        if ev=="SPELLCAST_STOP" and cast.running and cast.ends and self.meter
            and DFUI.tempDB.TradeSkill.craftProgress and DFUI.Motion and DFUI.Motion.enabled then
            -- The meter hides immediately. Keep its effect on a non-interactive sibling.
            local meter=self.meter
            if not meter.sweep then
                local sweep=CreateFrame("Frame",nil,panel.recipeHost)
                sweep:SetWidth(meter:GetWidth())
                sweep:SetHeight(meter:GetHeight())
                sweep:SetPoint("CENTER",meter,"CENTER",0,0)
                sweep:EnableMouse(false)
                meter.sweep=sweep
            end
            DFUI.Motion.finish(meter.sweep,"craft",cast.ends)
        end
        if ev == "SPELLCAST_START" then
            if name ~= cast.name or GetTime() > cast.deadline then return self:ClearCast() end
            cast.running = true
            -- A matching request identifies this cast even when the optional meter is off.
            if DFUI.Motion then DFUI.Motion.craftName,DFUI.Motion.craftStart=name,GetTime() end
            self:Meter(tonumber(ms))
            enableAction(cancelBtn, true)
        elseif ev == "SPELLCAST_STOP" and cast.running and cast.left > 1 then
            self:StopMeter()
            cast.running, cast.left, cast.deadline = false, cast.left - 1, GetTime() + 3
            enableAction(cancelBtn, false)
        else
            self:ClearCast()
        end
    end

    function recipes:BeginAttempt(station, count)
        -- 先让点击处理刷新失效配方和材料，再拦截首次回包前与批量施法间隙的重复提交。
        if self.cast and (self.cast.running or GetTime() <= self.cast.deadline) then return false end
        self:ClearCast()
        self.cast = {name=self.target.name, left=count or 1, deadline=GetTime()+3}
        self.attempt = nil
        if station then
            self.attempt = {station=station, key=self.target.key, index=selectedIndex,
                name=self.target.name, deadline=GetTime()+3, state="pending", left=count or 1}
        end
        return true
    end

    function recipes:StationEvent(ev, message)
        local a = self.attempt
        if not a or a.state == "rejected" then return end
        if not self.target or a.key ~= self.target.key or a.index ~= selectedIndex or GetTime() > a.deadline then
            self.attempt = nil
            return
        end
        if ev == "UI_ERROR_MESSAGE" and a.state == "pending" and type(message) == "string" then
            -- Match the localized facility error exactly. Other cast errors do
            -- not tell us anything about distance.
            local expected = string.format(SPELL_FAILED_REQUIRES_SPELL_FOCUS or "Requires %s", a.station)
            if message ~= expected and message ~= ("需要" .. a.station) and message ~= ("Requires " .. a.station) then return end
            self:ClearCast()
            a.state = "rejected"
            if GetPlayerMapPosition then
                local x, y = GetPlayerMapPosition("player")
                if x and y and (x ~= 0 or y ~= 0) then a.x, a.y = x, y end
            end
        elseif ev == "SPELLCAST_START" and a.state == "pending" and message == a.name then
            a.state, a.confirmed = "casting", true
            a.deadline = GetTime() + (tonumber(arg2) or 0) / 1000 + 1
        elseif ev == "SPELLCAST_STOP" and a.state == "casting" and a.left > 1 then
            -- Allow a matching next cast within the submitted batch only.
            a.state, a.left, a.deadline = "pending", a.left-1, GetTime()+3
        elseif ev == "SPELLCAST_INTERRUPTED" or (a.state == "casting"
            and (ev == "SPELLCAST_STOP" or ev == "SPELLCAST_FAILED")) then
            self.attempt = nil
            self.progress:Hide()
        else return end
        -- 同一批次沿用已确认的场地，批次结束后重新按位置判断。
        local text, missing = self:ReadRequirements()
        if text ~= self.requirement or missing ~= self.missing then UpdateDetail() end
    end

    function recipes:MaterialNames(item)
        if item.materialNames then return item.materialNames end
        local num, info = GetCraftNumReagents, GetCraftReagentInfo
        if currentMode == "tradeskill" then num, info = GetTradeSkillNumReagents, GetTradeSkillReagentInfo end
        local ok, n = pcall(num, item.index)
        if not ok or type(n) ~= "number" then return "" end
        local names = {}
        for i = 1, n do
            local valid, name = pcall(info, item.index, i)
            if valid and name and name~="" then table.insert(names, name) end
        end
        local text = string.lower(table.concat(names, "\n"))
        if table.getn(names)==n then item.materialNames=text end
        return text
    end

    -- 节流期间列表可能已经重排。执行前和展示详情前都重新核对专业、配方、等级。
    function recipes:ReadLive(row)
        local target = row or self.target
        if not target or target.ambiguous or (not row and target.index ~= selectedIndex) then return end
        local trade = currentMode == "tradeskill"
        -- 服务端可能在 SHOW 之后才返回专业名。生存允许稳定的 nil，但不能跨专业沿用。
        if not activeProfName then return end
        local api = GetCraftName
        if trade then api = GetTradeSkillLine end
        if api or self.apiName then
            local ok, current = pcall(api)
            if not ok then return end
            if current == "" then current = nil end
            -- 允许服务器稍后确认已经由法术书识别的生存专业。
            if not trade and not self.apiName and (PROF_API_TO_SPELL[current] or current) == activeProfName then
                self.apiName = current
            end
            if current ~= self.apiName then return end
        end
        local name, kind, available, _, sub = ReadRecipe(target.index)
        if not kind or kind == "header" or name ~= target.name or sub ~= target.subName then return end
        local cooldownFn = GetCraftCooldown
        if trade then cooldownFn = GetTradeSkillCooldown end
        local cooldown
        if cooldownFn then
            local ok, cd = pcall(cooldownFn, target.index)
            if not ok then return end
            cooldown = cd
        end
        return name, kind, available, cooldown
    end

    -- Layer B layout mode 枚举：与 (isHeader, 有无产物图标, 有无难度图标) 一一对应；同 mode 锚点字节级相同 → 可跳过重锚
    local LMODE_HEADER       = 1
    local LMODE_ICON_SKILL   = 2
    local LMODE_ICON_ONLY    = 3
    local LMODE_NOICON_SKILL = 4
    local LMODE_NOICON       = 5

    RenderRecipeButtons = function()  -- 渲染层：仅读 recipeCache 按 scrollOffset 绘制 20 个按钮（滚动只调这个）
        -- clamp 必须在渲染层：滚动改了 scrollOffset 但不 Rebuild，缺它会越界
        local maxOffset = math.max(0, table.getn(recipeCache) - MAX_RECIPE_BUTTONS)
        if scrollOffset > maxOffset then scrollOffset = maxOffset end
        if scrollOffset < 0 then scrollOffset = 0 end

        recipes:EnsureRows(math.min(MAX_RECIPE_BUTTONS,table.getn(recipeCache)))
        local context = panel.recipeMenu
        for i,btn in ipairs(recipeButtons) do
            local item = recipeCache[scrollOffset + i]
            if context and context.row == btn and context.item ~= item then context:Hide() end
            btn.recipe = item
            if item then
                btn.recipeIndex = item.index
                btn.recipeName = item.name
                btn.isHeader = item.isHeader
                btn.isExpanded = item.isExpanded
                if item.isHeader then
                    btn.collapseIcon:SetTexture(ART .. (item.isExpanded and "collapse.tga" or "expand.tga"))
                    btn.collapseIcon:Show()
                    btn.recipeIcon:Hide()
                    btn.skillIcon:Hide()
                    btn.favStar:Hide()
                    if btn._lastLayoutMode ~= LMODE_HEADER then
                        btn.nameText:ClearAllPoints()
                        btn.nameText:SetPoint("LEFT", btn, "LEFT", 6, 0)
                        btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -26, 0)
                        btn._lastLayoutMode = LMODE_HEADER
                    end
                    btn.countText:Hide()
                    btn.nameText:SetTextColor(style.Color("groupTitle"))
                    -- B3 字号仅变化时 SetFont
                    if btn._lastFontSize ~= 17 then
                        applyRole(btn.nameText, "groupTitle")
                        btn._lastFontSize = 17
                    end
                    -- V24 3-slice retail header 背景
                    btn.nameText:SetText(DFUI.TruncateToWidth(item.name, 196, btn.nameText))
                    btn.headerLeft:Show()
                    btn.headerMid:Show()
                    btn.headerRight:Show()
                else
                    -- 配方行只在首次显示时补齐尚未预热的图标。
                    btn.collapseIcon:Hide()
                    btn.headerLeft:Hide()
                    btn.headerMid:Hide()
                    btn.headerRight:Hide()
                    local texture = recipes:Icon(item) or DEFAULT_ICON
                    local skillKey = item.skillKey  -- A: 难度图标文件名，预计算自 RebuildRecipeData
                    -- B2 难度图标: 仅在难度变化时更新贴图
                    if skillKey then
                        if btn._lastSkillKey ~= skillKey then
                            btn._lastSkillKey = nil
                            if DFUI.TrySetTexture(btn.skillIcon, ART..skillKey) then
                                btn.skillIcon:SetTexCoord(1/16,14/16,0,15/16)
                                btn._lastSkillKey = skillKey
                            else
                                btn.skillIcon:SetTexture(nil)
                                skillKey = nil
                            end
                        end
                        if skillKey then btn.skillIcon:Show() else btn.skillIcon:Hide() end
                    else
                        btn.skillIcon:Hide()
                    end
                    -- B1 产物图标: 仅纹理路径变化时 SetTexture (消除重复纹理绑定)
                    if texture then
                        if btn._lastIcon ~= texture then
                            if DFUI.TrySetTexture(btn.recipeIcon, texture) then
                                btn._lastIcon = texture
                            else
                                btn._lastIcon = nil
                                btn.recipeIcon:SetTexture(nil)
                                btn.recipeIcon:SetTexture(DEFAULT_ICON)
                            end
                            DFUI.ItemArt.Icon(btn.recipeIcon)
                        end
                        btn.recipeIcon:Show()
                    else
                        btn.recipeIcon:Hide()
                    end
                    -- B4 锚定: 5 种 layout mode，仅 mode 变化时重锚 (同 mode 锚点字节级相同)
                    local lmode
                    if texture then
                        lmode = skillKey and LMODE_ICON_SKILL or LMODE_ICON_ONLY
                    else
                        lmode = skillKey and LMODE_NOICON_SKILL or LMODE_NOICON
                    end
                    if btn._lastLayoutMode ~= lmode then
                        if lmode == LMODE_ICON_SKILL then
                            btn.skillIcon:ClearAllPoints()
                            btn.skillIcon:SetPoint("LEFT", btn.recipeIcon, "RIGHT", 2, 0)
                            btn.nameText:ClearAllPoints()
                            btn.nameText:SetPoint("LEFT", btn.skillIcon, "RIGHT", 2, 0)
                            btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                        elseif lmode == LMODE_ICON_ONLY then
                            btn.nameText:ClearAllPoints()
                            btn.nameText:SetPoint("LEFT", btn.recipeIcon, "RIGHT", 4, 0)
                            btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                        elseif lmode == LMODE_NOICON_SKILL then
                            btn.skillIcon:ClearAllPoints()
                            btn.skillIcon:SetPoint("LEFT", btn, "LEFT", 4, 0)
                            btn.nameText:ClearAllPoints()
                            btn.nameText:SetPoint("LEFT", btn.skillIcon, "RIGHT", 3, 0)
                            btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                        else  -- LMODE_NOICON
                            btn.nameText:ClearAllPoints()
                            btn.nameText:SetPoint("LEFT", btn, "LEFT", 20, 0)
                            btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                        end
                        btn._lastLayoutMode = lmode
                    end
                    if btn._lastFontSize ~= 16 then
                        applyRole(btn.nameText, "rowMain")
                        btn._lastFontSize = 16
                    end
                    -- 232 wide row. Reserve the count before fitting the name.
                    if not item.shortName then
                        local start = skillKey and 47 or 34
                        local reserve = item.countText ~= "" and DFUI.MeasureWidth(item.countText, btn.countText) + 6 or 0
                        local available = 232 - start - 5 - reserve
                        local suffix = item.suffix or ""
                        local nameWidth = available - DFUI.MeasureWidth(suffix, btn.nameText)
                        if nameWidth >= 40 then
                            item.shortName = DFUI.TruncateToWidth(item.name, nameWidth, btn.nameText) .. suffix
                        else
                            item.shortName = DFUI.TruncateToWidth(item.name .. suffix, available, btn.nameText)
                        end
                    end
                    btn.nameText:SetText(item.shortName)
                    btn.countText:SetText(item.countText)
                    btn.countText:SetTextColor(item.color[1], item.color[2], item.color[3])
                    btn.countText:Show()
                    btn.nameText:SetTextColor(item.color[1], item.color[2], item.color[3])
                    -- 收藏星标
                    if item.isFav then btn.favStar:Show() else btn.favStar:Hide() end
                end
                SetButtonSelected(btn, not item.isHeader and item.index == selectedIndex)
                btn:Show()
            else
                btn.recipeIndex = nil
                btn.recipeName = nil
                btn.isHeader = false
                btn.recipeIcon:Hide()
                btn.skillIcon:Hide()
                btn.headerLeft:Hide()
                btn.headerMid:Hide()
                btn.headerRight:Hide()
                btn.collapseIcon:Hide()
                btn.favStar:Hide()
                -- B 缓存失效: 空槽复位，避免下次复用此按钮时脏值跳过必要的 贴图和锚定
                btn._lastIcon = nil
                btn._lastSkillKey = nil
                btn._lastFontSize = nil
                btn._lastLayoutMode = nil
                btn:Hide()
            end
        end

        -- 同步 DF 滚动条 thumb 位置/高度 + 到顶/底箭头淡出（minimal 整图皮肤）
        if recipes.hovered and recipes.hovered.isRecipeRow then recipes:RefreshTip() end
        if recipeScrollbar then
            recipeScrollbar.UpdateThumb(scrollOffset, maxOffset, MAX_RECIPE_BUTTONS, table.getn(recipeCache))
        end
    end

    recipes.notice = DFUI.CreatePanelNotice(rightColumn, LAYOUT.PANEL_SCALE)
    recipes.notice:SetPoint("CENTER", rightColumn, "CENTER", 0, 12)

    -- 右侧入口只展开。按下后列表若已刷新，不反向折叠，也不清除条件。
    function recipes:ChangeCategories(expandOnly)
        if not self.hasHeaders then return end
        if expandOnly and (not self.noMatch or not self.anyCollapsed) then return end
        if currentMode == "tradeskill" then
            if self.anyCollapsed then ExpandTradeSkillSubClass(0) else CollapseTradeSkillSubClass(0) end
        elseif currentMode == "craft" then
            if self.anyCollapsed then ExpandCraftSkillLine(0) else CollapseCraftSkillLine(0) end
        else return end
        UpdateRecipeList()
    end
    recipes.expand = DFUI.CreateActionButton(rightColumn, 104, DFUI.L("展开全部"), function()
        recipes:ChangeCategories(true)
    end, nil, LAYOUT.PANEL_SCALE)
    recipes.expand:SetPoint("TOP", recipes.notice, "BOTTOM", -56, -8)
    recipes.expand:Hide()

    recipes.reset = DFUI.CreateActionButton(rightColumn, 104, DFUI.L("清除筛选"), function()
        recipes:ResetFilters()
        recipes.opening = true
        searchBox:SetText("")
        recipes.opening = nil
        searchBox:ClearFocus()
        searchPlaceholder:Show()
        scrollOffset, recipes.filterChanged = 0, true
        UpdateRecipeList(true)
    end, nil, LAYOUT.PANEL_SCALE)
    recipes.reset:Hide()

    function recipes:ShowNoMatch()
        self.reset:ClearAllPoints()
        self.reset:SetPoint("TOP", self.notice, "BOTTOM", self.anyCollapsed and 56 or 0, -8)
        if self.anyCollapsed then
            self.notice:Display(DFUI.L("已展开的分类中没有匹配配方"), DFUI.L("展开全部分类，保留搜索词和筛选条件。"))
            self.expand:Show()
        else
            local detail = DFUI.L("清除筛选会清空搜索词。")
            local active = {}
            if self.filters.mats then table.insert(active, DFUI.L("有材料")) end
            if self.filters.favorite then table.insert(active, DFUI.L("已收藏")) end
            if self.filters.tracked then table.insert(active, DFUI.L("已追踪")) end
            if active[1] then
                local fmt = searchBox:GetText() ~= "" and DFUI.L("清除筛选会清空搜索词并取消“%s”筛选。") or DFUI.L("清除筛选会取消“%s”筛选。")
                local cn=GetLocale()=="zhCN" or GetLocale()=="zhTW"
                detail = string.format(fmt,table.concat(active,cn and "、" or ", "))
            end
            self.notice:Display(DFUI.L("没有符合条件的配方"), detail)
        end
        self.reset:Show()
    end

    -- 折叠分类的配方不在原生快照内。只在用户点击时展开，避免 UPDATE 递归。
    function recipes:UpdateCategories()
        if not self.hasHeaders then collapseAllBtn:Hide(); return end
        local label = self.anyCollapsed and DFUI.L("展开全部") or DFUI.L("折叠全部")
        if self.matches then label = label .. "  ·  " .. string.format(DFUI.L("%d 项匹配"),self.matches) end
        collapseAllIcon:SetTexture(ART .. (self.anyCollapsed and "expand.tga" or "collapse.tga"))
        collapseAllLabel:SetText(label)
        collapseAllBtn:Show()
    end

    -- 搜索只在快照上过滤，选择未变化时不重复读取详情。
    UpdateRecipeList = function(filterOnly)
        local previous = recipes.target
        RebuildRecipeData(filterOnly)
        RenderRecipeButtons()
        recipes:UpdateCategories()
        if filterOnly ~= true or not recipes.target or previous ~= recipes.target then UpdateDetail() end
    end

    -- 使用当前专业快照组合筛选。菜单重置保留搜索，空结果页的“清除筛选”同时清空搜索。
    do
        local toggle, cover, menu = DFUI.CreatePanelFilter(panel, "RecipeFilter", panelSize("value"), 166)
        toggle:SetPoint("LEFT", searchBg, "RIGHT", 4, 0)
        local checks = {}
        local function option(key, title, hint)
            local cb = CreateCheckbox(menu, title, panelSize("check"))
            StyleCheckbox(cb)
            DFUI.tools.CheckboxArea(cb, 6, 122, 3)
            cb:SetScript("OnEnter", function() DFUI.tools.ShowPanelTip(cb, "ANCHOR_LEFT", title, hint) end)
            cb:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
            cb:SetScript("OnHide", DFUI.tools.LeavePanelTip)
            cb:SetScript("OnClick", function()
                local enabled = not recipes.filters[key]
                recipes.filters[key] = enabled
                menu.filters = nil
                PlaySound(enabled and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
                recipes:SyncFilters()
                scrollOffset, recipes.filterChanged = 0, true
                UpdateRecipeList(true)
            end)
            cb.filterKey = key
            table.insert(checks, cb)
        end
        option("mats", DFUI.L("有材料"), DFUI.L("只显示客户端报告可制作数量大于零的配方。"))
        option("favorite", DFUI.L("已收藏"), DFUI.L("右键点击配方可以收藏或取消收藏。"))
        option("tracked", DFUI.L("已追踪"), DFUI.L("Shift 点击配方可以追踪或取消追踪。"))
        local reset = DFUI.CreateActionButton(menu, 138, DFUI.L("重置筛选"), function()
            recipes:ResetFilters()
            scrollOffset, recipes.filterChanged = 0, true
            UpdateRecipeList(true)
        end, nil, LAYOUT.PANEL_SCALE)
        reset:SetPoint("BOTTOM", menu, "BOTTOM", 0, 10)
        function recipes:SyncFilters()
            local training = self:IsTraining()
            if menu.filters == self.filters and menu.mode == currentMode and menu.training == training then return end
            menu.filters, menu.mode, menu.training = self.filters, currentMode, training
            local n, y = 0, 12
            for _, cb in ipairs(checks) do
                local key = cb.filterKey
                if (key == "mats" and currentMode ~= "tradeskill") or (key == "tracked" and training) then
                    cb:Hide()
                else
                    cb:ClearAllPoints()
                    cb:SetPoint("TOPLEFT", menu, "TOPLEFT", 14, -y)
                    cb:Show()
                    y = y + 27
                end
                cb:SetChecked(self.filters[key] or false)
                if self.filters[key] then n = n + 1 end
            end
            menu:SetHeight(y + reset:GetHeight() + 16)
            toggle.label:SetText(n > 0 and (DFUI.L("筛选").." ("..n..")") or DFUI.L("筛选"))
        end
        function recipes:ResetFilters()
            cover:Hide()
            self.filters = {}
            self:SyncFilters()
        end
        function cover:BeforeOpen()
            searchBox:ClearFocus()
            if recipes.hovered then recipes:LeaveTip(recipes.hovered) end
        end
    end

    -- A separate scope keeps UpdateDetail under Lua 5.0's 32 upvalue limit.
    function recipes:LayoutInfo(numReagents)
        -- 少量材料沿左边纵排，保留右侧职业水印。材料多时按列扩展。
        self.reagentRows=math.min(numReagents,3)
        local y = LAYOUT.DETAIL_INFO_Y
        local function Place(line, height)
            if not line:IsShown() then return end
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", LAYOUT.REAGENT_LABEL_X, y)
            line:SetHeight(height)
            line:SetJustifyV("TOP")
            y = y - height + LAYOUT.DETAIL_LINE_GAP
        end
        Place(detailCooldown, 20)
        Place(detailRequire, 38)
        local text=detailDesc:IsShown() and detailDesc:GetText()
        local info=detailFrame.info
        local compact=false
        if text and text~="" then
            local plain=string.gsub(string.gsub(text,"|c%x%x%x%x%x%x%x%x",""),"|r","")
            local width=DFUI.MeasureWidth(plain,detailDesc)
            local height=detailDesc.GetStringHeight and detailDesc:GetStringHeight() or 0
            -- 部分旧端没有 GetStringHeight。仅在宽度确认单行时预留一个完整行高。
            if not height or height<=0 then height=math.ceil(panelSize("body"))+6 end
            -- Keep the entire effect. Never shorten a number, duration or requirement.
            compact=width>0 and width<=LAYOUT.DETAIL_DESC_WIDTH and height>0
                and not string.find(text,"[\r\n]") and y-height>=LAYOUT.REAGENT_COMPACT_Y+8
            local available=math.min(LAYOUT.DETAIL_DESC_MAXH,y-LAYOUT.REAGENT_LABEL_Y-8)
            Place(detailDesc,compact and height or available)
            info:ClearAllPoints()
            info:SetPoint("LEFT",detailName,"LEFT",math.min(390,DFUI.MeasureWidth(detailName:GetText(),detailName))+(detailFavStar:IsShown() and 28 or 0),0)
            if info.key~=self.target.key then DFUI.tools.CloseHelp(info) info.key=self.target.key end
            info:SetHelp(detailName:GetText(),text)
        else info:SetHelp() end
        if detailDesc:IsShown() and text and
            (string.find(text, "\n") or DFUI.MeasureWidth(text, detailDesc) > LAYOUT.DETAIL_DESC_WIDTH) then
            descHover:Show()
        else
            descHover:Hide()
        end

        -- 同一配方不因冷却结束、材料计数或场地确认而收起留白。迟到的正文仍可撑开。
        local key = self.target.key
        if self.layoutKey ~= key then
            self.layoutKey, self.materialY = key, LAYOUT.REAGENT_COMPACT_Y
        end
        if self.materialY == LAYOUT.REAGENT_COMPACT_Y then
            local multiple = detailRequire:IsShown() and detailCooldown:IsShown()
            local line = detailRequire:IsShown() and detailRequire or detailCooldown
            if (detailDesc:IsShown() and not compact) or multiple then
                self.materialY = LAYOUT.REAGENT_LABEL_Y
            elseif line:IsShown() then
                local plain = string.gsub(string.gsub(line:GetText(), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
                local height = line.GetStringHeight and line:GetStringHeight()
                local width = DFUI.MeasureWidth(plain, line)
                if not height or height <= 0 or height > line:GetHeight() or width <= 0
                    or width > line:GetWidth() or string.find(plain, "[\r\n]") then
                    self.materialY = LAYOUT.REAGENT_LABEL_Y
                end
            end
        end
        if numReagents > 0 then
            reagentLabel:ClearAllPoints()
            reagentLabel:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", LAYOUT.REAGENT_LABEL_X, self.materialY)
            reagentLabel:Show()
            reagentRule:Show()
        else
            reagentLabel:Hide()
            reagentRule:Hide()
        end
    end

    -- A detachable list owns a snapshot of the recipe, never its volatile row index.
    -- Listen to bag changes only while a list is pinned.
    do
        local track = CreateCheckbox(detailFrame, DFUI.L("追踪配方"), panelSize("check"))
        StyleCheckbox(track)
        track:SetWidth(26)
        track:SetHeight(26)
        recipes.trackCheck = track
        local labelWidth = math.ceil(DFUI.MeasureWidth(DFUI.L("追踪配方"), track.label)) + 5
        track:SetPoint("TOPRIGHT", rightColumn, "TOPRIGHT", -20-labelWidth, -16)
        DFUI.tools.CheckboxArea(track, 2, labelWidth, 2)
        track:SetScript("OnEnter", function()
            DFUI.tools.ShowPanelTip(track, "ANCHOR_RIGHT", DFUI.L("追踪配方"),
                DFUI.L("Shift 点击配方行也能切换追踪。取消勾选只移除这条配方。"))
        end)
        track:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
        track:SetScript("OnHide", DFUI.tools.LeavePanelTip)
        local update = DFUI.CreateActionButton(detailFrame, 114, DFUI.L("更新追踪"), nil, nil, LAYOUT.PANEL_SCALE)
        update:SetPoint("BOTTOMRIGHT", rightColumn, "BOTTOMRIGHT", -48, 13)
        local enter, leave = update:GetScript("OnEnter"), update:GetScript("OnLeave")
        update:SetScript("OnEnter", function()
            enter()
            DFUI.tools.ShowPanelTip(update, "ANCHOR_RIGHT", DFUI.L("更新追踪"), DFUI.L("按当前制作次数重新计算这条配方的材料。"))
        end)
        local function leaveUpdate() leave(); DFUI.tools.LeavePanelTip() end
        update:SetScript("OnLeave", leaveUpdate)
        update:SetScript("OnHide", leaveUpdate)
        update:Hide()
        local tip = applyRole(detailFrame:CreateFontString(nil, "OVERLAY"), "note")
        tip:SetJustifyH("LEFT")
        function recipes:UpdateFooter()
            -- 缺料总数与材料同行。工具、场地和冷却提示仍紧邻制造操作。
            local shortage=inputBox.hasTarget and reagentLabel:IsShown() and inputBox.shortages and inputBox.shortages>0
            tip:ClearAllPoints()
            if shortage then
                tip:SetPoint("RIGHT",reagentLabel,"RIGHT",510,0)
                reagentRule:SetWidth(ruleWidth-122)
            else
                tip:SetPoint("LEFT",rightColumn,"BOTTOMLEFT",30,13+update:GetHeight()/2)
                reagentRule:SetWidth(ruleWidth)
            end
            if not inputBox.hasTarget or self:IsTraining() then tip:Hide(); return end
            local reason = inputBox:ActionReason()
            if reason then tip:SetTextColor(1, .4, .4)
            elseif self.conditionHint then tip:SetTextColor(1, .6, .2)
            else tip:SetTextColor(style.Color("note")) end
            tip:SetText(DFUI.TruncateToWidth(reason or self.conditionHint or "", shortage and 110 or 390, tip))
            tip:Show()
        end
        local tracker
        -- A read-only view of the detached list. It never changes the craft count or availability.
        local summary=CreateFrame("Frame",nil,detailFrame)
        panel.materialSummary=summary
        summary:EnableMouse(true)
        summary.text=summary:CreateFontString(nil,"OVERLAY")
        applyRole(summary.text,"note")
        summary.text:SetJustifyH("LEFT")
        summary.text:SetAllPoints(summary)
        summary:Hide()
        function summary:Breakdown(slot,name)
            if not self.entry then return end
            local lines={}
            for i,part in ipairs(self.entry.parts) do
                if not slot or (i==slot and part.name==name) then
                    local item=part.total
                    table.insert(lines,item.name.."   "..(item.unknown and "?" or item.have).." / "..item.need)
                    for _,use in ipairs(item.uses) do
                        table.insert(lines,"  "..use.name.."   "..use.need.." × "..use.amount)
                    end
                end
            end
            if lines[1] then return table.concat(lines,"\n") end
        end
        function summary:Explain()
            if not self.entry then return end
            DFUI.tools.ShowPanelTip(self,"ANCHOR_RIGHT",DFUI.L("追踪清单 · 已有 / 需要"),self:Breakdown(),
                DFUI.L("仅统计随身背包，制作次数与追踪次数分别调整。"))
        end
        summary:SetScript("OnEnter",function() summary:Explain() end)
        summary:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
        summary:SetScript("OnHide",DFUI.tools.LeavePanelTip)
        function recipes:RefreshSummary()
            if reagentLabel:IsShown() then reagentRule:Show() end
            local index=self:TrackedIndex(self.target)
            local entry=index and tracker.entries[index]
            if not entry or not currentMode or not self.reagentRows or self.reagentRows==0
                or not detailFrame:IsShown() or not reagentLabel:IsShown() then
                summary.entry=nil
                summary:Hide()
                return
            end
            local focus,priority,missing,unknown=nil,0,0,0
            for _,part in ipairs(entry.parts) do
                local item=part.total
                local score=1
                if item.unknown then unknown=unknown+1; score=5
                elseif item.have<item.need then missing=missing+1; score=3 end
                if item.uses[2] then score=score+1 end
                if score>priority then focus,priority=item,score end
            end
            local status=focus.unknown and DFUI.L("库存待确认") or focus.have<focus.need and DFUI.L("缺 ")..(focus.need-focus.have) or DFUI.L("足够")
            local extra=missing+unknown>1 and "  ·  "..string.format(DFUI.L("%d 种待备"),missing+unknown) or ""
            local suffix="   "..(focus.unknown and "?" or focus.have).." / "..focus.need.."   "..status..extra
            local full=self.materialY-32-self.reagentRows*LAYOUT.REAGENT_ROW_PITCH>=-442
            local width=full and 554 or 362 -- 标题右侧预留缺料数量
            local prefix=DFUI.L("追踪清单").."  ·  "
            if full and focus.uses[2] and not focus.uses[5] then
                local terms={}
                for _,use in ipairs(focus.uses) do
                    table.insert(terms,use.amount==1 and tostring(use.need) or use.need.."×"..use.amount)
                end
                local calculation="   "..table.concat(terms," + ").." = "..focus.need.."   "..DFUI.L("背包").." "..(focus.unknown and "?" or focus.have).."   "..status..extra
                if DFUI.MeasureWidth(prefix..focus.name..calculation,summary.text)<=width then
                    suffix=calculation
                else
                    -- Keep the individual quantities when only decorative
                    -- spacing prevents the full calculation from fitting.
                    local compact=string.gsub(calculation,"   "," ")
                    if DFUI.MeasureWidth(prefix..focus.name..compact,summary.text)<=width then suffix=compact end
                end
            end
            local name=DFUI.TruncateToWidth(focus.name,width-DFUI.MeasureWidth(prefix..suffix,summary.text),summary.text)
            summary.entry=entry
            summary:ClearAllPoints()
            summary:SetWidth(width)
            summary:SetHeight(22)
            if full then
                summary:SetPoint("TOPLEFT",reagentLabel,"BOTTOMLEFT",0,-10-self.reagentRows*LAYOUT.REAGENT_ROW_PITCH)
            else
                reagentRule:Hide()
                summary:SetPoint("LEFT",reagentLabel,"RIGHT",22,0)
            end
            summary.text:SetText(prefix..name..suffix)
            if unknown>0 then summary.text:SetTextColor(1, .6, .2)
            elseif missing>0 then summary.text:SetTextColor(1, .4, .4)
            else summary.text:SetTextColor(.4, 1, .4) end
            summary:Show()
            if GameTooltip:IsOwned(summary) then summary:Explain() end
        end
        local function itemID(link)
            if type(link)~="string" then return end
            local _, _, id = string.find(link, "item:(%d+)")
            return id
        end
        local function createTracker()
            local width, margin, footer = 350, 18, 38
            local downX, upX, stepWidth = 188, 252, 22
            local inner = width-2*margin
            local box = DFUI.CreatePaperDollFrame(nil, UIParent, width, 258, 2)
            box.Bg:SetTexture(ART.."rock.tga")
            box:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -58, -180)
            DFUI.recipeTrackerFrame=box
            DFUI.SetWindowLayer(box, "RecipeTracker")
            box:EnableMouse(true)
            box:SetMovable(true)
            box:SetClampedToScreen(true)
            DFUI.SetPanelDrag(box)
            local body = DFUI.CreateRetailInset(box, {anchors={8,-28,-8,footer}})
            body.bg:SetVertexColor(.55,.55,.55)
            body:Show()
            box.body = body
            box.entries, box.lines, box.buttons = {}, {}, {}
            box.first, box.offset = 0, 0
            local visible, capacity = 4, 8
            local rowTop, rowPitch, materialPitch = 37, 28, 24
            local function sectionTitle(name, first, total, limit)
                if total > limit then
                    return name.."  "..(first+1).."-"..(first+limit).."/"..total
                end
                return name.."（"..total.."）"
            end
            local function label(parent, role, x, y)
                local text = style.Apply(parent:CreateFontString(nil, "OVERLAY"), role)
                if x then text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y) end
                return text
            end
            box.title = box:CreateFontString(nil, "OVERLAY")
            DFUI.StylePanelTitle(box, box.title)
            box.help=DFUI.tools.HelpButton(box,DFUI.L("追踪配方"),DFUI.L("点击名称定位配方。加减按钮每次调整 1 次，按住 Shift 调整 10 次。叉号只移除该配方，取消追踪会清空全部。"))
            box.help:SetPoint("TOPRIGHT",box,"TOPRIGHT",-10,-1)
            box.status = label(box,"note")
            box.status:SetPoint("LEFT",box,"BOTTOMLEFT",16,20)
            local materials = CreateFrame("Frame", nil, body)
            materials:SetWidth(inner)
            local heading = label(materials,"groupTitle",0,1)
            box.heading = heading
            local countTitle = label(materials,"note")
            local statusTitle = label(materials,"note")
            countTitle:SetText(DFUI.L("已有/需要"))
            statusTitle:SetText(DFUI.L("状态"))
            local function column(text)
                text:SetJustifyH("CENTER")
                text:SetHeight(17)
            end
            column(countTitle)
            column(statusTitle)
            statusTitle:SetPoint("RIGHT",materials,"TOPRIGHT",0,-8)
            countTitle:SetPoint("RIGHT",statusTitle,"LEFT",-12,0)
            local rule = materials:CreateTexture(nil,"ARTWORK")
            rule:SetTexture("Interface\\Buttons\\WHITE8X8")
            rule:SetGradientAlpha("HORIZONTAL", .83,.68,.39,.65, .83,.68,.39,0)
            rule:SetPoint("TOPLEFT",materials,"TOPLEFT",0,-18)
            rule:SetWidth(inner)
            rule:SetHeight(1)
            local function scrollMaterials()
                box.offset = box.offset - arg1
                box:Render()
            end
            local function showName()
                DFUI.tools.ShowPanelTip(this,"ANCHOR_RIGHT",this.fullName)
            end
            for i = 1, capacity do
                local line = label(materials,"rowMain",24,materialPitch*i+2)
                line.icon = materials:CreateTexture(nil,"BORDER")
                line.icon:SetPoint("TOPLEFT",materials,"TOPLEFT",0,-materialPitch*i)
                line.icon:SetWidth(18)
                line.icon:SetHeight(18)
                DFUI.ItemArt.Icon(line.icon)
                line.border = materials:CreateTexture(nil,"ARTWORK")
                line.border:SetAllPoints(line.icon)
                line.status = label(materials,"rowSub")
                line.status:SetPoint("RIGHT",materials,"TOPRIGHT",0,-materialPitch*i-9)
                column(line.status)
                line.statusBg = materials:CreateTexture(nil,"ARTWORK")
                line.statusBg:SetAllPoints(line.status)
                line.count = label(materials,"rowSub")
                column(line.count)
                line.count:SetPoint("RIGHT",line.status,"LEFT",-12,0)
                local hit = CreateFrame("Frame",nil,materials)
                hit:SetPoint("TOPLEFT",materials,"TOPLEFT",24,-materialPitch*i)
                hit:SetHeight(18)
                hit:EnableMouse(true)
                hit:EnableMouseWheel(true)
                hit:SetScript("OnMouseWheel",scrollMaterials)
                hit:RegisterForDrag("LeftButton")
                hit:SetScript("OnDragStart",box:GetScript("OnDragStart"))
                hit:SetScript("OnDragStop",box:GetScript("OnDragStop"))
                hit:SetScript("OnEnter",showName)
                hit:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
                hit:SetScript("OnHide",DFUI.tools.LeavePanelTip)
                line.nameHit = hit
                box.lines[i] = line
            end

            -- Resolve missing links by name only when there is one known ID.
            -- A shared stock belongs to one merged row, never to each recipe.
            function box:Merge()
                local ids, merged = {}, {}
                self.items = {}
                for _, entry in ipairs(self.entries) do
                    for _, part in ipairs(entry.parts) do
                        if part.id then
                            local id = ids[part.name]
                            if id == nil then ids[part.name] = part.id
                            elseif id ~= part.id then ids[part.name] = false end
                        end
                    end
                end
                for _, entry in ipairs(self.entries) do
                    for _, part in ipairs(entry.parts) do
                        local id = part.id or ids[part.name]
                        local bagID=self.bagIDs[part.name]
                        if not part.id and bagID~=nil and (not bagID or (id and bagID~=id)) then id=false end
                        local key = id and ("id:"..id) or ("name:"..part.name)
                        local item = merged[key]
                        if not item then
                            item = {name=part.name, need=0, have=part.have, id=id, uses={}}
                            if id == false or self.incomplete or (self.unread and self.unread[key]) then item.unknown = true
                            elseif self.totals then item.have = self.totals[key] or 0 end
                            if type(item.have)~="number" then item.unknown=true end
                            merged[key] = item
                            table.insert(self.items, item)
                        end
                        item.icon = item.icon or part.icon
                        if not item.quality or part.linkQuality then item.quality = part.quality end
                        item.need = item.need + part.need*entry.amount
                        part.total=item
                        table.insert(item.uses,{name=entry.name,need=part.need,amount=entry.amount})
                    end
                end
                recipes.trackedKeys=nil
                recipes:RefreshSummary()
                if recipes.hovered and recipes.hovered.reagentIndex then recipes:RefreshTip() end
            end
            function box:Render()
                local n, m = table.getn(self.entries), table.getn(self.items)
                self.first = math.max(0,math.min(self.first,n-visible))
                self.offset = math.max(0,math.min(self.offset,m-capacity))
                local r, h = math.min(n,visible), math.min(m,capacity)
                self.title:SetText(n==1 and DFUI.L("追踪配方") or sectionTitle(DFUI.L("追踪配方"),self.first,n,visible))
                local missing,unknown=0,0
                for _,item in ipairs(self.items) do
                    if item.unknown or not item.have then unknown=unknown+1
                    elseif item.have<item.need then missing=missing+1 end
                end
                local hint=missing>0 and string.format(DFUI.L("缺 %d 种材料"),missing) or ""
                if unknown>0 then hint=hint..(missing>0 and " · " or "")..DFUI.L("待确认").." "..unknown..DFUI.L(" 种") end
                if hint=="" then hint=m>0 and DFUI.L("材料齐全") or DFUI.L("无需材料") end
                local summaryHint=hint
                if n>visible or m>capacity then hint=hint.." · "..DFUI.L("滚轮翻页") end
                -- Never truncate the unknown count behind a long translated
                -- shortage. The material rows still carry the detailed labels.
                if unknown>0 and DFUI.MeasureWidth(hint,self.status)>width-132 then
                    hint=DFUI.L("待确认").." "..unknown..(missing>0 and " · -"..missing or "")
                end
                local statusColor=(missing>0 or unknown>0 or self.message) and style.pale or style.hint
                local status=DFUI.TruncateToWidth(self.message or hint, width-132, self.status)
                for i, row in ipairs(self.buttons) do
                    local entry = self.entries[self.first+i]
                    local changed = row.entry ~= entry
                    row.entry = entry
                    if changed and GameTooltip:IsOwned(row.title) then
                        if entry then row:ShowTip() else GameTooltip:Hide() end
                    end
                    if entry then
                        row.icon:SetTexture(entry.icon or DEFAULT_ICON)
                        DFUI.ItemArt.Icon(row.icon)
                        row.text:SetText(DFUI.TruncateToWidth(entry.name,row.title:GetWidth()-28,row.text))
                        row.down:SetEnabledDF(entry.amount>1)
                        row.up:SetEnabledDF(entry.amount<9999)
                        local amount = tostring(entry.amount)
                        row.count:SetFont(style.face,style.Fit(amount,38,style.face,style.style.value.size,"",10),"")
                        row.count:SetText(amount)
                        row:Show()
                    else row:Hide() end
                end
                local top = rowTop+r*rowPitch+5
                if materials.rowTop~=top then
                    materials.rowTop=top
                    materials:ClearAllPoints()
                    materials:SetPoint("TOPLEFT", self, "TOPLEFT", margin, -top)
                end
                if materials:GetHeight()~=materialPitch*(h+1) then materials:SetHeight(materialPitch*(h+1)) end
                local height=top+materials:GetHeight()+6+footer
                if self.placement then
                    self.placement:Content(height,n,summaryHint,status,statusColor)
                else
                    self:SetHeight(height)
                    self.status:SetTextColor(unpack(statusColor))
                    self.status:SetText(status)
                end
                heading:SetText(sectionTitle(DFUI.L("材料合计"),self.offset,m,capacity))
                -- 标题和数值共用列宽。先量整页，再按剩余宽度截断材料名。
                local statusWidth = math.max(48,DFUI.MeasureWidth(DFUI.L("状态"),statusTitle)+8)
                -- 两列已有独立间距，标题不再额外挤占材料名。长状态优先用短译文。
                local countWidth = math.max(60,math.ceil(DFUI.MeasureWidth(DFUI.L("已有/需要"),countTitle)))
                local columns = inner-24-12-8
                for i, line in ipairs(self.lines) do
                    local item = self.items[self.offset+i]
                    if item then
                        line.icon:SetTexture(item.icon or DEFAULT_ICON)
                        DFUI.ItemArt.Border(line.border,item.quality)
                        line.icon:Show()
                        line.border:Show()
                        local count = (item.unknown and "?" or item.have).."/"..item.need
                        local status
                        if item.unknown then
                            status = DFUI.L("库存待确认")
                            if DFUI.MeasureWidth(status,line.status)+8+countWidth>columns-60 then
                                status=DFUI.L("待确认")
                            end
                            line.status:SetTextColor(.78, .74, .65)
                            line.statusBg:SetTexture(.22,.17,.09,.65)
                        elseif item.need > item.have then
                            status = DFUI.L("缺 ")..(item.need-item.have)
                            line.status:SetTextColor(1, .4, .4)
                            line.statusBg:SetTexture(.27,.08,.06,.65)
                        else
                            status = DFUI.L("足够")
                            line.status:SetTextColor(.4, 1, .4)
                            line.statusBg:SetTexture(.06,.19,.11,.65)
                        end
                        line.count:SetText(count)
                        line.status:SetText(status)
                        line.statusBg:Show()
                        statusWidth = math.max(statusWidth,DFUI.MeasureWidth(status,line.status)+8)
                        countWidth = math.max(countWidth,DFUI.MeasureWidth(count,line.count))
                    else
                        line:SetText("")
                        line.count:SetText("")
                        line.status:SetText("")
                        line.statusBg:Hide()
                        line.icon:Hide()
                        line.border:Hide()
                    end
                end
                statusTitle:SetWidth(statusWidth)
                countTitle:SetWidth(countWidth)
                local nameWidth = math.max(1,columns-statusWidth-countWidth)
                for i, line in ipairs(self.lines) do
                    local item, hit = self.items[self.offset+i], line.nameHit
                    line.status:SetWidth(statusWidth)
                    line.count:SetWidth(countWidth)
                    local short = item and DFUI.TruncateToWidth(item.name,nameWidth,line)
                    if item then line:SetText(short) end
                    if item and short ~= item.name then
                        if hit.fullName ~= item.name then
                            hit.fullName = item.name
                            if GameTooltip:IsOwned(hit) then DFUI.tools.ShowPanelTip(hit,"ANCHOR_RIGHT",item.name) end
                        end
                        hit:SetWidth(math.max(1,nameWidth))
                        hit:Show()
                    else
                        hit.fullName = nil
                        hit:Hide()
                    end
                end
            end
            local function recount()
                box:SetScript("OnUpdate", nil)
                if not box.entries[1] then return end
                box.totals,box.incomplete,box.unread,box.bagIDs = nil,nil,{},{}
                if GetContainerNumSlots and GetContainerItemLink and GetContainerItemInfo then
                    local totals = {}
                    local function add(key,count)
                        if type(count)~="number" or count<1 then box.unread[key]=true
                        else totals[key]=(totals[key] or 0)+count end
                    end
                    for bag = 0, 4 do
                        local slots=GetContainerNumSlots(bag)
                        if not slots then box.incomplete=true end
                        for slot = 1, (slots or 0) do
                            local link = GetContainerItemLink(bag, slot)
                            local texture,count = GetContainerItemInfo(bag, slot)
                            if link then
                                local id = itemID(link)
                                local _, _, name = string.find(link, "%[(.-)%]")
                                if not id then box.incomplete=true end
                                if id then add("id:"..id,count) end
                                if name then
                                    local previous=box.bagIDs[name]
                                    if previous==nil then box.bagIDs[name]=id
                                    elseif previous~=id then box.bagIDs[name]=false end
                                    add("name:"..name,count)
                                end
                            elseif texture or (count and count>0) then
                                box.incomplete=true
                            end
                        end
                    end
                    box.totals = totals
                else
                    box.incomplete=true
                end
                box:Merge()
                box:Render()
            end
            box:SetScript("OnEvent", function() box:SetScript("OnUpdate", recount) end)
            local timer = CreateFrame("Frame",nil,UIParent)
            function box:Notice(message)
                self.message = message
                if self.items then self:Render() end
                if recipes.jump then timer:Show() else timer:Hide() end
            end
            timer:Hide()
            timer:SetScript("OnUpdate",function()
                if not recipes.jump then timer:Hide()
                elseif GetTime() > recipes.jump.deadline then
                    recipes.jump = nil
                    box:Notice(DFUI.L("定位超时，请重新点击配方"))
                end
            end)
            function box:Clear()
                self.revision=(self.revision or 0)+1
                recipes.jump = nil
                timer:Hide()
                self:UnregisterEvent("BAG_UPDATE")
                self:SetScript("OnUpdate",nil)
                self.entries, self.items, self.totals, self.message = {}, nil, nil, nil
                if self.placement then self.placement:Stop() end
                for _, row in ipairs(self.buttons) do row.entry = nil end
                self:Hide()
                recipes:TrackingChanged()
            end
            function box:Remove(index)
                self.revision=self.revision+1
                table.remove(self.entries, index)
                recipes.jump = nil
                if not self.entries[1] then self:Clear(); return end
                self.message = nil
                self:Merge()
                self:Render()
                recipes:TrackingChanged()
            end
            function box:Pin(entry, index)
                self.revision=(self.revision or 0)+1
                if index then self.entries[index] = entry
                else
                    table.insert(self.entries,entry)
                    index = table.getn(self.entries)
                end
                self.first, self.offset, self.message = index-1, 0, nil
                recipes.jump = nil
                recount()
                self:RegisterEvent("BAG_UPDATE")
                if not self.placement or not self.placement.parked then self:Show() end
            end
            local function wheel()
                box.first = box.first - arg1
                box:Render()
            end
            box:EnableMouseWheel(true)
            box:SetScript("OnMouseWheel",wheel)
            materials:EnableMouseWheel(true)
            materials:SetScript("OnMouseWheel",scrollMaterials)
            local function makeRow(i)
                local row = CreateFrame("Frame", nil, body)
                row:SetWidth(inner)
                row:SetHeight(24)
                row:SetPoint("TOPLEFT", box, "TOPLEFT", margin, -rowTop-(i-1)*rowPitch)
                local title = CreateFrame("Button", nil, row)
                title:SetWidth(downX-4)
                title:SetHeight(24)
                title:SetPoint("LEFT",row,"LEFT",0,0)
                row.title = title
                row.icon = title:CreateTexture(nil,"ARTWORK")
                row.icon:SetWidth(22)
                row.icon:SetHeight(22)
                row.icon:SetPoint("LEFT",title,"LEFT",0,0)
                local border = title:CreateTexture(nil,"OVERLAY")
                border:SetAllPoints(row.icon)
                DFUI.ItemArt.Border(border,nil)
                local hover = title:CreateTexture(nil,"HIGHLIGHT")
                StyleRecipeHover(hover)
                hover:SetAllPoints(title)
                row.text = label(title,"rowMain",28,5)
                local amount = DFUI.CreateRetailInset(row,{anchors={downX+stepWidth+2,-1,upX-inner-2,1}})
                amount.bg:SetTexture(0,0,0,.85)
                amount:Show()
                row.count = label(amount,"value")
                row.count:SetPoint("CENTER",amount,"CENTER",0,0)
                function row:ShowTip()
                    if not row.entry then return end
                    DFUI.tools.ShowPanelTip(title,"ANCHOR_RIGHT",row.entry.name,row.entry.profession,DFUI.L("点击定位配方"))
                end
                title:SetScript("OnEnter",function() row:ShowTip() end)
                title:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
                title:SetScript("OnHide",DFUI.tools.LeavePanelTip)
                local function guard(button, action)
                    button:SetScript("OnClick",function()
                        if row.entry and not button.dfDisabled then action(row.entry) end
                    end)
                    DFUI.GuardPanelPress(button,function() return row.entry,box.revision end)
                end
                guard(title,function(entry) recipes:LocateTracked(entry,box) end)
                local function control(text,x,delta)
                    local button = DFUI.CreateActionButton(row,stepWidth,text,nil,22)
                    button:SetPoint("LEFT",row,"LEFT",x,0)
                    DFUI.env.HookScript(button,"OnEnter",function()
                        DFUI.tools.ShowPanelTip(button,"ANCHOR_RIGHT",delta>0 and DFUI.L("增加制作次数") or DFUI.L("减少制作次数"),DFUI.L("按住 Shift 每次调整 10 次。"))
                    end)
                    DFUI.env.HookScript(button,"OnLeave",DFUI.tools.LeavePanelTip)
                    DFUI.env.HookScript(button,"OnHide",DFUI.tools.LeavePanelTip)
                    guard(button,function(entry)
                        box.revision=box.revision+1
                        entry.amount = math.max(1, math.min(math.max(9999,entry.amount),entry.amount + delta*(IsShiftKeyDown() and 10 or 1)))
                        box.message = nil
                        box:Merge()
                        box:Render()
                    end)
                    return button
                end
                row.down = control("-",downX,-1)
                row.up = control("+",upX,1)
                row.remove = DFUI.CreateRedButton(row,"close")
                row.remove:SetPoint("LEFT",row,"LEFT",inner-row.remove:GetWidth(),0)
                row.remove:SetScript("OnEnter",function()
                    DFUI.tools.ShowPanelTip(row.remove,"ANCHOR_RIGHT",DFUI.L("移除此配方"))
                end)
                row.remove:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
                row.remove:SetScript("OnHide",DFUI.tools.LeavePanelTip)
                guard(row.remove,function() box:Remove(box.first+i) end)
                box.buttons[i] = row
            end
            for i = 1, visible do makeRow(i) end
            local cancel = DFUI.CreateActionButton(box, 96, DFUI.L("取消追踪"), function() box:Clear() end)
            cancel:SetPoint("RIGHT",box,"BOTTOMRIGHT",-12,20)
            local enter, leave = cancel:GetScript("OnEnter"), cancel:GetScript("OnLeave")
            cancel:SetScript("OnEnter",function()
                enter()
                DFUI.tools.ShowPanelTip(cancel,"ANCHOR_RIGHT",DFUI.L("取消全部配方追踪"))
            end)
            cancel:SetScript("OnLeave",function() leave(); DFUI.tools.LeavePanelTip() end)
            cancel:SetScript("OnHide",DFUI.tools.LeavePanelTip)
            DFUI.GuardPanelPress(cancel,function() return box.revision end)
            if DFUI.AttachRecipeTracker then box.placement=DFUI.AttachRecipeTracker(box,panel,cancel,materials) end
            return box
        end
        -- 按专业和 API 模式隔离。筛选时只遍历一次清单，列表滚动不访问材料接口。
        local function trackedKeys()
            local keys = {}
            if tracker then
                for i, entry in ipairs(tracker.entries) do
                    if entry.profession == activeProfName and entry.mode == currentMode then
                        keys[entry.key] = i
                    end
                end
            end
            return keys
        end
        function recipes:TrackedIndex(item)
            if not tracker or not item or item.ambiguous then return end
            if not self.trackedKeys or self.trackedProfession ~= activeProfName or self.trackedMode ~= currentMode then
                self.trackedKeys = trackedKeys()
                self.trackedProfession, self.trackedMode = activeProfName, currentMode
            end
            return self.trackedKeys[item.key]
        end
        -- 链接颜色优先于缓存的临时品质，不改追踪数量或库存。
        function recipes:FillTrackedArt(link, icon, quality, linkQuality, slot, name, need)
            local index = self:TrackedIndex(self.target)
            local entry = index and tracker.entries[index]
            local id = entry and itemID(link)
            if not id then return end
            local saved=entry.parts[slot]
            if saved and not saved.id and saved.name==name and saved.need==need then
                saved.id,self.trackArtChanged=id,true
            end
            for _, part in ipairs(entry.parts) do
                if part.id == id then
                    if icon and icon ~= DEFAULT_ICON and (not part.icon or part.icon == DEFAULT_ICON) then
                        part.icon = icon
                        self.trackArtChanged = true
                    end
                    if quality and (not part.quality or (linkQuality and not part.linkQuality)) then
                        part.quality, part.linkQuality = quality, linkQuality
                        self.trackArtChanged = true
                    end
                end
            end
        end
        function recipes:RefreshTrack()
            if self.trackArtChanged then
                self.trackArtChanged = nil
                tracker:Merge()
                tracker:Render()
            end
            local pinned = self:TrackedIndex(self.target)
            self:RefreshSummary()
            track:SetChecked(pinned ~= nil)
            if not self.target or not reagentSlots[1] or not reagentSlots[1].need or self:IsTraining() then
                track:Hide()
                update:Hide()
                return
            end
            track:Show()
            if pinned then update:Show() else update:Hide() end
        end
        function recipes:TrackingChanged()
            self.trackedKeys = nil
            if currentMode and self.filters.tracked then
                self.filterChanged = true
                UpdateRecipeList(true)
            end
            self:RefreshTrack()
            if self.hovered and (self.hovered.isRecipeRow or self.hovered.reagentIndex) then self:RefreshTip() end
        end
        -- 非选中行直接读它自己的材料，不切换详情，也不借用正在编辑的制作次数。
        function recipes:ToggleTracking(item, replace, shortcut)
            if not item or not currentMode then return end
            if panel.pendingUpdate then
                local original = item
                self:FlushUpdate()
                item = self.rows and self.rows[original.index]
                if not item or item.index ~= original.index or item.key ~= original.key
                    or (not shortcut and item ~= self.target) then return end
            end
            local name = self:ReadLive(item)
            if not name then return end
            local trade = currentMode == "tradeskill"
            if shortcut and ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                local output = GetCraftItemLink
                if trade then output = GetTradeSkillItemLink end
                local ok, link = pcall(output, item.index)
                if DFUI.tempDB.TradeSkill.shareMaterials and not self:IsTraining() then
                    if item.ambiguous then return DFUI.Inventory:Message(DFUI.L("无法区分同名同等级配方，未更改收藏或追踪。")) end
                    return shareRecipe(trade,item.index,name,ok and link)
                end
                if ok and type(link) == "string" and link ~= "" then ChatFrameEditBox:Insert(link) end
                return
            end
            if self:IsTraining() then return end
            local pinned = self:TrackedIndex(item)
            if pinned and not replace then tracker:Remove(pinned); return end
            if replace and not pinned then return end
            local items = {}
            local info, link, num = GetCraftReagentInfo, GetCraftReagentItemLink, GetCraftNumReagents
            if trade then
                info, link, num = GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink, GetTradeSkillNumReagents
            end
            local selected = item == self.target
            local valid, count = pcall(num, item.index)
            if not valid or type(count) ~= "number" or count < 1 or count > MAX_REAGENTS then
                if selected then UpdateDetail() end
                return
            end
            for i = 1, count do
                local ok, material, icon, need, have = pcall(info, item.index, i)
                local slot = reagentSlots[i]
                if not ok or not material or type(need) ~= "number" or need <= 0
                    or (selected and (not slot or not slot.need or material ~= slot.iconFrame.reagentName)) then
                    if selected then UpdateDetail() end
                    return
                end
                local linked, value = pcall(link, item.index, i)
                local quality, linkQuality = ItemQuality(linked and value,material)
                table.insert(items, {name=material, icon=icon, quality=quality, linkQuality=linkQuality,
                    id=linked and itemID(value), need=need, have=have})
            end
            if not tracker then tracker = createTracker() end
            tracker:Pin({parts=items, profession=activeProfName, mode=currentMode, key=item.key,
                -- 制作栏的 0 表示当前不可制作，追踪仍按至少一份计算材料缺口。
                amount=trade and selected and math.min(9999,math.max(1, inputBox:ClampCount())) or 1,
                icon=recipes:Icon(item), name=name .. (item.suffix or "")}, pinned)
            self:TrackingChanged()
        end
        track:SetScript("OnClick", function()
            recipes:RefreshTrack()
            recipes:ToggleTracking(recipes.target)
        end)
        update:SetScript("OnClick", function() recipes:ToggleTracking(recipes.target, true) end)
        recipes:GuardPress(track)
        recipes:GuardPress(update)
    end

    -- Disabled buttons may not receive mouse events on 1.12. A child frame
    -- owns the explanation only while its button is disabled.
    do
        -- 底部只显示当前数量的首要原因。悬停时沿用同一组条件，附上对应按钮的完整缺口。
        function inputBox:ActionReason(tooltip, bulk)
            if not self.hasTarget then
                if tooltip then tooltip:AddLine(DFUI.L("请先选择有效配方。"), 1, .82, 0) end
                return
            end
            local reason=self.unknownStock and DFUI.L("库存待确认") or nil
            if not bulk and self.shortages and self.shortages > 0 then
                reason = string.format(DFUI.L("还缺 %d 种材料"),self.shortages)
            end
            if recipes.cooldownHint then
                if tooltip then tooltip:AddLine(detailCooldown:GetText(), 1, .6, .3) end
                reason = reason or recipes.cooldownHint
            end
            if recipes.target and recipes.target.skillType == "used" then
                if tooltip then tooltip:AddLine(DFUI.L("已学习此技能"), 1, .82, 0) end
                reason = reason or DFUI.L("已学习此技能")
            end
            if recipes.missing then
                if tooltip then tooltip:AddLine(detailRequire:GetText(), 1, 1, 1, 1) end
                reason = reason or recipes.conditionHint or DFUI.L("制作条件未满足")
            end
            if tooltip then
                local count = bulk and math.max(1,self.available) or self.previewCount or 1
                for _, slot in ipairs(reagentSlots) do
                    if slot.need and not slot.have then
                        tooltip:AddLine((slot.iconFrame.reagentName or DFUI.L("材料")) .. " · "..DFUI.L("库存待确认"), 1, .8, .4)
                    elseif slot.need and slot.have < slot.need*count then
                        tooltip:AddLine((slot.iconFrame.reagentName or DFUI.L("材料")) .. " · "..DFUI.L("缺").." " ..
                            (slot.need*count-slot.have), 1, .4, .4)
                        reason = reason or DFUI.L("材料不足")
                    end
                end
            end
            if not reason and (tooltip or not self.ready) then
                reason = DFUI.L("可制作数量不足或材料信息不全，请核对所需材料。")
                if tooltip then tooltip:AddLine(reason, 1, .82, 0, 1) end
            end
            return reason
        end

        local function reasonFrame(button, bulk)
            local frame = CreateFrame("Frame", nil, button)
            frame:SetAllPoints(button)
            frame:EnableMouse(true)
            frame:SetFrameLevel(button:GetFrameLevel()+2)
            frame:Hide()
            local function display()
                GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
                GameTooltip:SetText(bulk and DFUI.L("暂时无法全部制作") or "暂时无法操作")
                inputBox:ActionReason(GameTooltip, bulk)
                GameTooltip:Show()
            end
            local function leave() if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end end
            frame:SetScript("OnEnter", display)
            frame:SetScript("OnHide", leave)
            frame:SetScript("OnLeave", leave)
            function frame:Sync()
                if button.dfDisabled then
                    self:Show()
                    if GameTooltip:IsOwned(self) then display() end
                else self:Hide() end
            end
            return frame
        end
        local single, bulk = reasonFrame(createBtn, false), reasonFrame(createAllBtn, true)
        function inputBox:UpdateHints()
            recipes:UpdateFooter()
            single:Sync()
            bulk:Sync()
            local quantity = self.hasTarget and self.available or 0
            local size = quantity >= 1000 and 12 or (quantity >= 100 and 14 or 16)
            createAllBtn.labelSize = size
            createAllBtn:SetLabel(DFUI.L("全部").." (" .. quantity .. ")", size)
        end
    end

    -- 数量和缺口都保留完整数字。过宽时把缺口放到名称行末尾，避免挤进下一格。
    local function ShowReagentCount(slot, total)
        local width = LAYOUT.REAGENT_SLOT_W - 52
        local count = (slot.have or "?") .. "/" .. total
        slot.countText:SetText(count)
        local nameWidth = width
        if not slot.have or slot.have < total then
            local gap = slot.have and DFUI.L("缺 ") .. (total - slot.have) or DFUI.L("待确认")
            local reserved = DFUI.MeasureWidth(gap, slot.shortage) + 12
            slot.shortage:ClearAllPoints()
            if DFUI.MeasureWidth(count, slot.countText) + reserved > width then
                -- Keep space for an identifiable name next to four-digit gaps.
                if width-reserved<DFUI.MeasureWidth("M…",slot.nameText) then
                    gap=slot.have and "-"..(total-slot.have) or "?"
                    reserved=DFUI.MeasureWidth(gap,slot.shortage)+12
                end
                nameWidth = width - reserved
                slot.shortage:SetPoint("TOPRIGHT", slot, "TOPRIGHT", -6, -4)
            else
                slot.shortage:SetPoint("LEFT", slot.countText, "RIGHT", 8, 0)
            end
            slot.shortage:SetText(gap)
            slot.shortage:Show()
            slot.shortageBg:Show()
        else
            slot.shortage:Hide()
            slot.shortageBg:Hide()
        end
        slot.nameText:SetText(DFUI.TruncateToWidth(slot.iconFrame.reagentName, nameWidth, slot.nameText))
    end

    function inputBox:UpdateTotals()
        local amount = 1
        if currentMode == "tradeskill" then
            amount = math.max(1, math.min(math.floor(tonumber(self:GetText()) or 1), self.available or 1))
        end
        self.previewCount = amount
        local shortages, enoughAll = 0, true
        self.unknownStock=nil
        for _, slot in ipairs(reagentSlots) do
            if slot.need then
                if not slot.have or slot.have < slot.need * (self.available or 0) then enoughAll = false end
                local total = slot.need * amount
                if not slot.have then self.unknownStock=true
                elseif slot.have < total then shortages = shortages + 1 end
                ShowReagentCount(slot, total)
            end
        end
        self.shortages = shortages
        if currentMode == "tradeskill" and self.ready then
            enableAction(createBtn, not self.unknownStock and shortages == 0)
            enableAction(createAllBtn, enoughAll)
        end
        self:UpdateHints()
    end
    inputBox:SetScript("OnTextChanged", function() inputBox:UpdateTotals() end)
    recipes.progress = applyRole(panel.recipeHost:CreateFontString(nil, "OVERLAY"), "body")
    recipes.progress:SetPoint("RIGHT", decrementBtn, "LEFT", -10, 0)
    recipes.progress:Hide()

    function recipes:UpdateActions()
        if currentMode == "tradeskill" then
            createAllBtn:Show(); inputBoxBg:Show(); decrementBtn:Show(); incrementBtn:Show()
        else
            createAllBtn:Hide(); inputBoxBg:Hide(); decrementBtn:Hide(); incrementBtn:Hide()
        end
        local training = self:IsTraining()
        self:SyncFilters()
        createBtn:SetLabel(training and DFUI.L("学习") or DFUI.L("制作"))
        if training then cancelBtn:Hide() else cancelBtn:Show() end
    end

    UpdateDetail = function()
        recipes.nextCooldown, recipes.nextRequirement, recipes.requirement = nil, nil, nil
        recipes:UpdateActions()
        recipes.notice:Hide()
        recipes.reset:Hide()
        recipes.expand:Hide()
        if not selectedIndex or not currentMode then
            inputBox:RefreshRecipe(nil)
            if recipes.hovered and not recipes.hovered.isRecipeRow then recipes:LeaveTip(recipes.hovered) end
            if recipes.noMatch then
                recipes:ShowNoMatch()
            elseif recipes.needsSelection then
                recipes.notice:Display(DFUI.L("原配方已不在列表中"), DFUI.L("请从左侧重新选择配方。"))
            end
            return
        end

        local name, skillType, numAvail, cooldown = recipes:ReadLive()
        if not name then
            inputBox:RefreshRecipe(nil)
            if recipes.hovered and not recipes.hovered.isRecipeRow then recipes:LeaveTip(recipes.hovered) end
            recipes.notice:Display(recipes.target and recipes.target.ambiguous
                and DFUI.L("存在同名同等级配方，无法确认制作目标。") or DFUI.L("配方信息已变化，请重新选择。"))
            return
        end
        detailFrame:Show()
        local texture = recipes:Icon(recipes.target)
        local reagents, describe = GetCraftNumReagents, GetCraftDescription
        if currentMode == "tradeskill" then
            reagents, describe = GetTradeSkillNumReagents, GetTradeSkillDescription
        end
        local ok, numReagents = pcall(reagents, selectedIndex)
        local blocked = skillType == "used" or (cooldown and cooldown > 0)
        if not ok or type(numReagents) ~= "number" or numReagents < 0 then
            numReagents, blocked = 0, true
        end
        local description
        if describe then
            local descOk, desc = pcall(describe, selectedIndex)
            if descOk then description = desc end
        end

        -- 描述：1.12 无 GetTradeSkillDescription(已实证 nil)，原生取不到时从产物/法术 tooltip 扫描兜底
        -- 内联实现：只用全局 DFUI_Libs(非 upvalue) + 内部 local，避免新增 UpdateDetail upvalue(Lua5.0 limit=32)
        if (not description or description == "") and DFUI_Libs and DFUI_Libs.libtipscan then
            local scan = DFUI_Libs.libtipscan:GetScanner("DFUIProfDesc")
            local filled
            if currentMode == "tradeskill" then
                filled = pcall(scan.SetTradeSkillItem, scan, selectedIndex)
            else
                filled = pcall(scan.SetCraftSpell, scan, selectedIndex)
            end
            if filled then
                local parts = {}
                local total = scan:NumLines() or 0
                for li = 2, total do  -- 跳过第1行(产物名)
                    local lt = scan:GetLine(li)
                    -- 提取"使用"效果行(食物恢复/buff、药水效果);材料/属性行不含此前缀,自动跳过
                    if lt and lt ~= "" and (string.find(lt, "使用:") or string.find(lt, "使用：") or string.find(lt, "Use:")) then
                        table.insert(parts, lt)
                    end
                end
                if table.getn(parts) > 0 then description = table.concat(parts, "\n") end
            end
        end

        detailIconBtn:SetOutputIcon(texture)
        local subName = recipes.target.subName
        detailName:SetText(DFUI.TruncateToWidth(subName ~= "" and (name .. " (" .. subName .. ")") or name, description and 390 or 414, detailName))

        -- 产物使用圆形框，材料使用方形框。
        -- craft 模式（附魔等）产物非 inventory item 通常无 itemLink → outputRarity=nil → common(灰)
        if detailIconBorder then
            local outputLink
            if currentMode == "tradeskill" and GetTradeSkillItemLink then
                local lok, link = pcall(GetTradeSkillItemLink, selectedIndex)
                if lok then outputLink = link end
            elseif currentMode == "craft" and GetCraftItemLink then
                local lok, link = pcall(GetCraftItemLink, selectedIndex)
                if lok then outputLink = link end
            end
            local outputRarity = ItemQuality(outputLink,name)
            DFUI.ItemArt.Border(detailIconBorder, outputRarity, OUTPUT_FRAME)
            -- 无实物链接的附魔和训练技能不继承上一件产物的颜色。
            detailName:SetTextColor(DFUI.ItemInfo:Color(outputLink and outputRarity or 1))
            -- Dim the metal itself for common items without making the mask translucent.
            if not outputRarity or outputRarity<=1 then
                local shade=outputRarity==0 and .57 or .78
                detailIconBorder:SetVertexColor(shade,shade,shade)
                detailIconBorder:SetAlpha(1)
            end
        end

        -- ☆ 收藏指示 (跟随 IsFavorite 状态)
        -- 收藏星标跟随实际文字末尾。
        if name and IsFavorite(recipes.target) then
            detailFavStar:ClearAllPoints()
            detailFavStar:SetPoint("LEFT", detailName, "LEFT", (detailName:GetStringWidth() or 0) + 6, 0)
            detailFavStar:Show()
        else
            detailFavStar:Hide()
        end

        -- 单件和无产量信息的配方不显示数量。
        local minMade, maxMade
        if currentMode == "tradeskill" and GetTradeSkillNumMade then
            local nmOk, mn, mx = pcall(GetTradeSkillNumMade, selectedIndex)
            if nmOk then minMade, maxMade = mn, mx end
        end
        if minMade and maxMade and maxMade > 1 then
            local amount = minMade == maxMade and tostring(maxMade) or (minMade .. "-" .. maxMade)
            outputCount:SetText("×" .. amount)
            outputCount:Show()
        else
            outputCount:Hide()
        end

        -- 冷却
        if cooldown and cooldown > 0 then
            local seconds = math.ceil(cooldown)
            local h = math.floor(seconds / 3600)
            local m = math.floor(math.mod(seconds, 3600) / 60)
            local text = h > 0 and (h .. "h " .. m .. "m") or (m > 0 and (m .. "m") or (seconds .. "s"))
            detailCooldown:SetText(DFUI.L("冷却")..": " .. text)
            recipes.cooldownHint = DFUI.L("冷却中").." · " .. (seconds < 60 and (seconds .. DFUI.L(" 秒")) or text)
            recipes.nextCooldown = GetTime() + math.min(cooldown, seconds > 60 and 30 or 1)
            detailCooldown:SetTextColor(1, .4, .4)  -- 仅 CD 中才显示=当前不可制作, 红色
            detailCooldown:Show()
        else
            recipes.cooldownHint = nil
            detailCooldown:SetText("")
            detailCooldown:Hide()
        end

        local toolStr, missing, _, hint = recipes:ReadRequirements()
        recipes.missing, recipes.conditionHint = missing, hint
        if missing then blocked = true end
        if toolStr then
            recipes.requirement = toolStr
            recipes.nextRequirement = GetTime() + 0.4
            detailRequire:SetText(DFUI.L("需要")..": " .. toolStr)
            detailRequire:Show()
        else
            detailRequire:SetText("")
            detailRequire:Hide()
        end

        -- 描述
        if description and description ~= "" then
            detailDesc:SetText(description); detailDesc:Show()
        else
            detailDesc:SetText(""); detailDesc:Hide()
        end

        recipes:LayoutInfo(numReagents)

        recipes:EnsureMaterials(math.min(MAX_REAGENTS,numReagents))
        for i,slot in ipairs(reagentSlots) do
            slot.need, slot.have = nil, nil
            slot.iconFrame.reagentIndex, slot.iconFrame.reagentName = nil, nil
            if i <= numReagents then
                local fn = GetCraftReagentInfo
                if currentMode == "tradeskill" then fn = GetTradeSkillReagentInfo end
                local valid, rName, rTex, rCount, pCount = pcall(fn, selectedIndex, i)
                if valid and rName and type(rCount)=="number" and rCount>0 then
                    slot.icon:SetTexture(rTex or DEFAULT_ICON)
                    DFUI.ItemArt.Icon(slot.icon)
                    if type(pCount)~="number" or pCount<0 then pCount=nil end
                    slot.need, slot.have = rCount, pCount
                    local enough = pCount and pCount >= rCount
                    if not enough then blocked = true end
                    slot.nameText:SetTextColor(1, 1, 1)
                    slot.countText:SetTextColor(style.Color("rowSub"))
                    -- P1-D2 v4: 优先从 itemLink 颜色头解析 rarity（验证 OK：颜色头提取稳定）
                    -- fallback 链：itemLink 颜色头 → GetItemInfo(itemLink) → GetItemInfo(itemName)
                    if slot.border then
                        local itemLink
                        if currentMode == "tradeskill" and GetTradeSkillReagentItemLink then
                            local lok, link = pcall(GetTradeSkillReagentItemLink, selectedIndex, i)
                            if lok then itemLink = link end
                        elseif currentMode == "craft" and GetCraftReagentItemLink then
                            local lok, link = pcall(GetCraftReagentItemLink, selectedIndex, i)
                            if lok then itemLink = link end
                        end
                        local rarity, linkQuality = ItemQuality(itemLink,rName)
                        DFUI.ItemArt.Border(slot.border, rarity)
                        recipes:FillTrackedArt(itemLink, rTex, rarity, linkQuality, i, rName, rCount)
                    end
                    slot.iconFrame.reagentIndex, slot.iconFrame.reagentName = i, rName
                    slot:ClearAllPoints()
                    local col = math.floor((i - 1) / 3)
                    local row = math.mod(i - 1, 3)
                    slot:SetPoint("TOPLEFT", reagentLabel, "BOTTOMLEFT",
                        LAYOUT.REAGENT_COL_X0 + col * LAYOUT.REAGENT_COL_PITCH,
                        -LAYOUT.REAGENT_GRID_GAP_Y - row * LAYOUT.REAGENT_ROW_PITCH)
                    slot:Show()
                else
                    blocked = true
                    slot:Hide()
                end
            else
                slot:Hide()
            end
        end

        inputBox:RefreshRecipe(name, numAvail, blocked)
        inputBox:UpdateTotals()
        recipes:RefreshTrack()
        -- 训练点数文字（仅宠物训练显示在按钮左侧）
        if recipes:IsTraining() and GetPetTrainingPoints then
            local total, spent = GetPetTrainingPoints()
            if total and total > 0 then
                trainingPointsText:SetText(DFUI.L("训练点")..": " .. (total - (spent or 0)))
                trainingPointsText:Show()
            else
                trainingPointsText:Hide()
            end
        else
            trainingPointsText:Hide()
        end
        if recipes.hovered and not recipes.hovered.isRecipeRow then recipes:RefreshTip() end
    end

    function recipes:LeaveTip(widget)
        if widget.materialHover then widget.materialHover:Hide() end
        if self.hovered == widget then self.hovered = nil end
        if GameTooltip:IsOwned(widget) then GameTooltip:Hide() end
    end

    function recipes:RefreshTip(entering)
        local widget = self.hovered
        if not widget then return end
        local row = widget.isRecipeRow
        local reagent = widget.reagentIndex
        local index = row and widget.recipeIndex or selectedIndex
        if not currentMode or not widget:IsShown()
            or (row and not widget.recipeIndex)
            or (not row and (not selectedIndex or not detailFrame:IsShown()))
            or (not row and widget ~= detailIconBtn and widget ~= descHover and not reagent) then
            self:LeaveTip(widget)
            return
        end
        if not entering and not GameTooltip:IsOwned(widget) then return end
        if widget.materialHover then widget.materialHover:Show() end
        GameTooltip:SetOwner(widget, "ANCHOR_RIGHT")
        if widget == descHover then
            GameTooltip:SetText(detailName:GetText(), 1, 0.82, 0)
            GameTooltip:AddLine(detailDesc:GetText(), 1, 1, 1, 1)
        elseif widget.isHeader then
            GameTooltip:SetText(widget.recipeName)
        elseif currentMode == "tradeskill" then
            if reagent then GameTooltip:SetTradeSkillItem(index, reagent)
            else GameTooltip:SetTradeSkillItem(index) end
        elseif reagent then
            GameTooltip:SetCraftItem(index, reagent)
        else
            GameTooltip:SetCraftSpell(index)
        end
        if reagent then
            GameTooltip:AddLine(DFUI.L("Shift 点击查找制作此材料的配方，聊天框打开时插入链接。"), 1, 0.82, 0, 1)
            local breakdown=panel.materialSummary:Breakdown(reagent,widget.reagentName)
            if breakdown then
                GameTooltip:AddLine(DFUI.L("追踪清单 · 已有 / 需要"),1,.82,0)
                GameTooltip:AddLine(breakdown,1,1,1,1)
            end
        elseif row and widget.recipe and not widget.isHeader and currentMode == "tradeskill" then
            local difficulty = self.difficultyText[widget.recipe.skillType]
            if difficulty then GameTooltip:AddLine(difficulty, 1, 0.82, 0, 1) end
        end
        if row and widget.recipe and not widget.isHeader and not self:IsTraining() then
            local tip = self:TrackedIndex(widget.recipe) and DFUI.L("Shift 点击取消追踪") or DFUI.L("Shift 点击追踪配方")
            if ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                tip = DFUI.L(DFUI.tempDB.TradeSkill.shareMaterials and not self:IsTraining()
                    and "Shift 点击分享配方材料" or "Shift 点击插入物品链接")
            end
            GameTooltip:AddLine(tip, 1, .82, 0, 1)
            GameTooltip:AddLine(DFUI.L("右键打开收藏和追踪菜单"),1,.82,0,1)
        end
        GameTooltip:Show()
    end
    recipes.difficultyText = {
        optimal=DFUI.L("橙色 · 提升技能的机会最高"), medium=DFUI.L("黄色 · 有机会提升技能"),
        easy=DFUI.L("绿色 · 提升技能的机会较低"), trivial=DFUI.L("灰色 · 不再提升技能"),
    }

    local function BindTip(widget)
        widget:SetScript("OnEnter", function()
            if recipes.hovered and recipes.hovered ~= this then recipes:LeaveTip(recipes.hovered) end
            recipes.hovered = this
            recipes:RefreshTip(true)
        end)
        local function leave() recipes:LeaveTip(this) end
        widget:SetScript("OnLeave", leave)
        widget:SetScript("OnHide", leave)
    end

    local function ItemShortcut()
        local preview = IsControlKeyDown()
        if not preview and not IsShiftKeyDown() then return end
        local searchMaterial = not preview and not (ChatFrameEditBox and ChatFrameEditBox:IsVisible())
        if not detailFrame:IsShown() or not recipes:ReadLive() then return end
        local trade = currentMode == "tradeskill"
        local reagent = this.reagentIndex
        local ok, link
        if this == detailIconBtn then
            if searchMaterial then return end
            local output = GetCraftItemLink
            if trade then output = GetTradeSkillItemLink end
            if not output then return end
            ok, link = pcall(output, selectedIndex)
        elseif reagent then
            local info, item = GetCraftReagentInfo, GetCraftReagentItemLink
            if trade then info, item = GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink end
            if not info then return end
            local valid, name = pcall(info, selectedIndex, reagent)
            if not valid or not name or name ~= this.reagentName then return end
            if searchMaterial then
                searchBox:SetText(name)
                searchBox:ClearFocus()
                return
            end
            if not item then return end
            ok, link = pcall(item, selectedIndex, reagent)
        end
        if not ok or type(link) ~= "string" or link == "" then return end
        if preview then
            local _, _, id = string.find(link, "item:(%d+)")
            if not id or not DressUpItemLink then return end
            local _, _, _, _, _, _, _, equip = GetItemInfo(tonumber(id))
            if equip and equip ~= "" and equip ~= "INVTYPE_NON_EQUIP" then DressUpItemLink(link) end
        else
            ChatFrameEditBox:Insert(link)
        end
    end

    -- ============================================================
    -- 9. 绑定 OnClick/OnEvent 到已定义函数
    -- ============================================================

    -- 配方按钮点击 (WoW 1.12: 用 this 代替循环变量，避免闭包捕获问题)
    -- Anchor to the clicked row, without changing the selected recipe.
    function recipes:OpenActions(row)
        if not panel.recipeMenu then
            local toggle, cover, menu = DFUI.CreatePanelFilter(panel.recipeHost, "RecipeFilter", panelSize("value"), 166)
            toggle:Hide()
            panel.recipeMenu = cover
            function cover:BeforeOpen() end
            local function apply(track)
                local owner, current = cover.row, cover.item
                cover:Hide()
                if not current or not currentMode or not owner:IsVisible() or owner.recipe ~= current then return end
                if panel.pendingUpdate then recipes:FlushUpdate() end
                if owner.recipe ~= current or not recipes:ReadLive(current) then return end
                if track then
                    recipes:ToggleTracking(current, false)
                    return
                end
                ToggleFavorite(current)
                current.isFav = IsFavorite(current)
                if recipes.filters.favorite then
                    recipes.filterChanged = true
                    UpdateRecipeList(true)
                else
                    RenderRecipeButtons()
                    if recipes.target == current then UpdateDetail() end
                end
            end
            cover.favorite = DFUI.CreateActionButton(menu,150,DFUI.L("收藏"),function() apply(false) end)
            cover.favorite:SetPoint("TOP",menu,"TOP",0,-8)
            cover.track = DFUI.CreateActionButton(menu,150,DFUI.L("追踪配方"),function() apply(true) end)
            cover.track:SetPoint("TOP",cover.favorite,"BOTTOM",0,-4)
            cover.body = menu
            DFUI.env.HookScript(cover,"OnHide",function() cover.row,cover.item=nil,nil end)
        end
        local cover = panel.recipeMenu
        if cover:IsShown() then cover:Hide() end
        cover.row, cover.item = row, row.recipe
        cover.body:ClearAllPoints()
        cover.body:SetPoint("TOPLEFT",row,"TOPRIGHT",2,0)
        cover.favorite:SetLabel(row.recipe.isFav and DFUI.L("取消收藏") or DFUI.L("收藏"))
        local training = self:IsTraining()
        cover.body:SetHeight(training and 40 or 68)
        if training then cover.track:Hide()
        else
            cover.track:SetLabel(self:TrackedIndex(row.recipe) and DFUI.L("取消追踪") or DFUI.L("追踪配方"))
            cover.track:Show()
        end
        GameTooltip:Hide()
        cover:Open()
    end

    local function bindRecipe(btn)
        btn:SetScript("OnClick", function()
            if this.isHeader then
                if currentMode == "tradeskill" then
                    if this.isExpanded then
                        CollapseTradeSkillSubClass(this.recipeIndex)
                    else
                        ExpandTradeSkillSubClass(this.recipeIndex)
                    end
                    UpdateRecipeList()
                elseif currentMode == "craft" then
                    if this.isExpanded then
                        CollapseCraftSkillLine(this.recipeIndex)
                    else
                        ExpandCraftSkillLine(this.recipeIndex)
                    end
                    UpdateRecipeList()
                end
            else
                if not this.recipe then return end
                if arg1 == "RightButton" then
                    if this.recipe.ambiguous then
                        DFUI.Inventory:Message(DFUI.L("无法区分同名同等级配方，未更改收藏或追踪。"))
                        return
                    end
                    recipes:OpenActions(this)
                elseif IsShiftKeyDown() then
                    recipes:ToggleTracking(this.recipe, false, true)
                else
                    recipes.target, recipes.needsSelection = this.recipe, nil
                    selectedIndex = this.recipeIndex
                    for _, row in ipairs(recipeButtons) do
                        SetButtonSelected(row, row == this)
                    end
                    UpdateDetail()
                end
            end
        end)
        btn.isRecipeRow = true
        BindTip(btn)
        recipes:GuardPress(btn, true)
    end

    -- Grow these two pools only to the visible high-water mark. All handlers
    -- are installed before a row can be painted or receive input.
    function recipes:EnsureRows(count)
        for i=table.getn(recipeButtons)+1,count do
            local btn = CreateRecipeButton(listFrame)
            btn:SetHeight(20)
            if i == 1 then
                btn:SetPoint("TOPLEFT", collapseAllBtn, "BOTTOMLEFT", 0, -4)
            else
                btn:SetPoint("TOPLEFT", recipeButtons[i - 1], "BOTTOMLEFT", 0, -4)
            end
            btn:SetPoint("RIGHT", listFrame, "RIGHT", -2, 0)  -- V21 listFrame 已收窄, 内边距 -2
            bindRecipe(btn)
            recipeButtons[i]=btn
        end
    end

    function recipes:EnsureMaterials(count)
        for i=table.getn(reagentSlots)+1,count do
            local slot=CreateReagentSlot(detailFrame)
            slot:Hide()
            BindTip(slot.iconFrame)
            slot.iconFrame:SetScript("OnClick",ItemShortcut)
            reagentSlots[i]=slot
        end
    end
    BindTip(descHover)
    BindTip(detailIconBtn)
    detailIconBtn:SetScript("OnClick", ItemShortcut)

    -- 按按钮显示的动作展开或折叠，避免列表更新时反向执行。
    collapseAllBtn:SetScript("OnClick", function() recipes:ChangeCategories(false) end)

    -- 操作按钮
    local function makeTrade(all)
        if not selectedIndex or (recipes.cast and recipes.cast.running)
            or (recipes.switchUntil and GetTime() < recipes.switchUntil) then return end
        -- 消费已收到的更新后再提交，避免旧快照把刚出现的同名同级条目当成唯一目标。
        if panel and panel.pendingUpdate then
            local target = recipes.target
            recipes:FlushUpdate()
            local live = recipes.target
            if not live or not target or live.key ~= target.key or live.index ~= target.index
                or live.ambiguous or (all and createAllBtn or createBtn).dfDisabled then return end
        end
        local name, kind, available, cooldown = recipes:ReadLive()
        if not name or kind == "used" or (cooldown and cooldown > 0) then
            UpdateRecipeList()
            return
        end
        -- 离开熔炉后，按钮可能还没收到刷新，提交前再检查一次。
        local _, missing, station = recipes:ReadRequirements()
        if missing then UpdateDetail(); return end
        if currentMode == "tradeskill" then
            if name ~= inputBox.recipe or not available or available <= 0 then
                UpdateRecipeList()
                return
            end
            inputBox.available = available
            local count = all and available or inputBox:ClampCount()
            if not recipes:HasMaterials(selectedIndex, count) then UpdateRecipeList(); return end
            if recipes:BeginAttempt(station, count) then DoTradeSkill(selectedIndex, count) end
        elseif currentMode == "craft" then
            if not recipes:HasMaterials(selectedIndex, 1) then UpdateRecipeList(); return end
            if recipes:BeginAttempt(station) then DoCraft(selectedIndex) end
        end
    end
    createBtn:SetScript("OnClick", function() makeTrade(false) end)
    cancelBtn:SetScript("OnClick", function()
        if not recipes.cast or not recipes.cast.running then return end
        recipes:ClearCast()
        SpellStopCasting()
        recipes.attempt = nil
        if recipes.progress then recipes.progress:Hide() end
        if UpdateDetail then UpdateDetail() end
    end)
    createAllBtn:SetScript("OnClick", function()
        if not selectedIndex or currentMode ~= "tradeskill" then return end
        makeTrade(true)
    end)
    recipes:GuardPress(createBtn)
    recipes:GuardPress(createAllBtn)
    decrementBtn:SetScript("OnClick", function()
        local v = tonumber(inputBox:GetText()) or 1
        inputBox:ClampCount(v - 1)
    end)
    incrementBtn:SetScript("OnClick", function()
        local v = tonumber(inputBox:GetText()) or 1
        inputBox:ClampCount(v + 1)
    end)

    -- 搜索框
    searchBox:SetScript("OnTextChanged", function()
        scrollOffset = 0
        local t = searchBox:GetText() or ""
        if t == "" then searchPlaceholder:Show() else searchPlaceholder:Hide() end
        if t == "" then searchBox.clearButton:Hide() else searchBox.clearButton:Show() end
        if not currentMode or recipes.opening then return end
        recipes.filterChanged = true
        UpdateRecipeList(true)
    end)
    local function ClearRecipeSearch()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end
    searchBox:SetScript("OnEscapePressed", ClearRecipeSearch)
    searchBox.clearButton:SetScript("OnClick", ClearRecipeSearch)
    -- Start indexing as the player approaches the search box. Explicit
    -- queries still read all missing names, so results are never partial.
    searchBox:SetScript("OnEnter", function()
        recipes.searchActive = true
        DFUI.tools.ShowPanelTip(this, "ANCHOR_RIGHT", DFUI.L("搜索配方或等级"),
            DFUI.L("按材料搜索可输入“材料：秘银矿石”或“mat:Mithril”。"))
    end)
    searchBox:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
    searchBox:SetScript("OnHide", DFUI.tools.LeavePanelTip)

    -- 滚轮 (上限由 UpdateRecipeList 内部 clamp，此处只管方向)
    listFrame:EnableMouseWheel(true)
    listFrame:SetScript("OnMouseWheel", function()
        if not arg1 or arg1==0 then return end
        if arg1 > 0 then
            scrollOffset = math.max(0, scrollOffset - 3)
        else
            scrollOffset = scrollOffset + 3
        end
        RenderRecipeButtons()  -- 滚动不改数据，只重绘缓存（clamp 在 Render 内）
    end)

    -- ============================================================
    -- 10. Tab 系统
    -- ============================================================
    local tabPool = {}
    local tabPoolSize = 0
    local knownProfessions = {}
    local activeTab         -- 当前已激活的 tab 引用（防重复点击 → 避免对已开专业再施法 = toggle 关闭面板）

    local function ReleaseAllTabs()
        for i = 1, tabPoolSize do
            tabPool[i]:SetSelected(false)
            tabPool[i]:Hide()
        end
        panel.Tabs = {}
        panel.selectedTab = nil
        tabPoolSize = 0
        activeTab = nil
    end

    -- 排他选中：遍历全量 tab，只有目标亮（传 nil = 全灭）。
    -- 绝不能只反选 panel.selectedTab —— AddTab 工厂会自动选中第 1 个 tab
    -- (paperdoll.lua "自动选中第一个")，那个高亮不在 selectedTab 引用里，
    -- 单引用反选关不掉 → 两个 tab 同时高亮且整局残留。同 spellbook.lua SelectRightTab 范式。
    local function SelectTabExclusive(tab)
        for _, t in ipairs(panel.Tabs) do
            t:SetSelected(t == tab)
        end
        panel.selectedTab = tab
    end

    local function FindTabByProfName(name)
        if not name then return nil end
        for _, t in ipairs(panel.Tabs) do
            if t.profName == name then return t end
        end
        return nil
    end

    local function AcquireTab(text, onClick, tabWidth, spacing)
        tabPoolSize = tabPoolSize + 1
        local tab = tabPool[tabPoolSize]
        if tab then
            -- SetLabel 会连带重算 tab 宽度与六个边缘纹理宽度；裸 SetText 会留着上一个标签的宽度
            tab:Enable()
            tab:SetLabel(text,tabWidth)
            tab:ClearAllPoints()
            local n = table.getn(panel.Tabs)
            if n == 0 then tab:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", panel.tabInset, -30)
            else tab:SetPoint("BOTTOMLEFT", panel.Tabs[n], "BOTTOMRIGHT", spacing or 1, 0) end
            tab:Show()
            table.insert(panel.Tabs, tab)
        else
            -- onClick 传 nil：工厂的 OnClick 随后被本函数统一覆盖，两条路径行为一致
            tab = panel:AddTab(text, nil, tabWidth, spacing)
            tabPool[tabPoolSize] = tab
            tab:SetScript("OnClick", function()
                if this._dfSelState then return end
                PlaySound("igCharacterInfoTab")
                if this.dfOnClick then this.dfOnClick(this) end
            end)
            DFUI.GuardPanelPress(tab,function(b) return b.profName,b.spellIndex,b.spellRank end)
        end
        -- 两条路径统一绑点击 + 复位选中态（后者同时抵消工厂对第 1 个 tab 的自动选中）
        -- OnClick 内一律走 this（1.12 脚本处理器的当前 frame），绝不捕获调用方 for 循环体内的
        -- tab 局部变量 —— Lua 5.0 下那种捕获不可靠（见 docs/profession-panel-debug.md §1.10），
        -- 一旦串了，所有 tab 都会施同一个专业的法术 + 高亮同一个 tab。
        -- 业务回调挂在 tab 字段上按 this 取，同理避开捕获。
        tab.dfOnClick = onClick
        tab:SetSelected(false)
        if panel.selectedTab == tab then panel.selectedTab = nil end
        return tab
    end

    -- 复用角色技能列表的本地化别名，保留客户端原名作为标签与收藏键。
    local PROFESSION_SPELLS = {
        ["Alchemy"] = true, ["炼金术"] = true,
        ["Blacksmithing"] = true, ["锻造"] = true,
        ["Cooking"] = true, ["烹饪"] = true,
        ["Enchanting"] = true, ["附魔"] = true,
        ["Engineering"] = true, ["工程学"] = true,
        ["First Aid"] = true, ["急救"] = true,
        ["Leatherworking"] = true, ["制皮"] = true,
        ["Smelting"] = true, ["熔炼"] = true,
        ["Tailoring"] = true, ["裁缝"] = true,
        ["Beast Training"] = true, ["宠物训练"] = true,
        ["野兽训练"] = true, ["宠物技能"] = true, ["训练野兽"] = true, ["Pet Training"] = true,
        ["Survival"] = true, ["生存"] = true,
        ["Jewelcrafting"] = true, ["珠宝加工"] = true, ["珠宝"] = true,
    }

    for name,canonical in pairs(DFUI.SkillLineNames) do
        if PROF_BG_KEY[canonical] then PROF_BG_KEY[name]=PROF_BG_KEY[canonical] end
        if PROFESSION_SPELLS[canonical] then PROFESSION_SPELLS[name]=true end
        if CRAFT_CAPABLE[canonical] then CRAFT_CAPABLE[name]=true end
    end
    for line,spell in pairs(PROF_API_TO_SPELL) do
        if PROF_BG_KEY[line]=="mining" then
            PROF_BG_KEY[spell]="mining"
            PROFESSION_SPELLS[spell]=true
        end
    end

    -- Custom profession spells may live outside the General tab.
    local portraitIcons = {}
    PROF_BG_KEY["Fundiendo"]="mining"
    PROFESSION_SPELLS["Fundiendo"]=true
    -- Revalidate tab bounds and each actionable slot on reopen. Spell or
    -- skill changes, incomplete books and zone transitions force a full scan.
    local function sameProfessionBook()
        local tabs=panel.professionBook
        if not tabs or table.getn(tabs)~=GetNumSpellTabs() or not knownProfessions[1] then return end
        for i,tab in ipairs(tabs) do
            local _,_,offset,count=GetSpellTabInfo(i)
            if offset~=tab.offset or count~=tab.count then return end
        end
        for _,p in ipairs(knownProfessions) do
            if not DFUI.IsActiveProfessionSpell(p.spellIndex,p.name,p.rank)
                or not p.texture or p.texture~=GetSpellTexture(p.spellIndex,BOOKTYPE_SPELL) then return end
        end
        return true
    end
    local function ScanSpellbookForProfessions()
        knownProfessions = {}
        portraitIcons = {}
        local seen = {}
        local total = GetNumSpellTabs() or 0
        local ready = total>0
        local tabs={}
        for tab = 1, total do
            local _, _, offset, count = GetSpellTabInfo(tab)
            if offset and count then
                tabs[tab]={offset=offset,count=count}
                for si = offset + 1, offset + count do
                    local name,rank = GetSpellName(si, BOOKTYPE_SPELL)
                    if not name then ready=false end
                    -- 采集等技能可提供头像，但不应额外生成能打开制造窗的标签。
                    if name and PROF_BG_KEY[name] and not portraitIcons[name] then
                        portraitIcons[name] = GetSpellTexture(si, BOOKTYPE_SPELL)
                    end
                    if name and PROFESSION_SPELLS[name] and not seen[name] and DFUI.IsActiveProfessionSpell(si,name,rank) then
                        if name=="Fundiendo" or name=="Fundición" then PROF_API_TO_SPELL["Minería"]=name end
                        seen[name] = true
                        table.insert(knownProfessions, {
                            name = name, rank=rank, spellIndex = si, texture = portraitIcons[name] or GetSpellTexture(si, BOOKTYPE_SPELL),
                        })
                    end
                end
            else ready=false end
        end
        panel.professionBook=ready and tabs or nil
        return ready
    end

    local RefreshProfessionTabs
    local function CreateProfessionTabs()
        ReleaseAllTabs()
        local currentName
        if currentMode == "tradeskill" then currentName = GetTradeSkillLine()
        elseif currentMode == "craft" then currentName = GetCraftName and GetCraftName() or nil end
        currentName = PROF_API_TO_SPELL[currentName] or currentName

        local matched
        local count = table.getn(knownProfessions)+1
        local tabWidth = math.min(100, math.floor((panel:GetWidth()-panel.tabInset-6-count)/math.max(1,count)))
        panel.overviewTab = AcquireTab(panel.overview.tabLabel, DFUI.OpenProfessionOverview, tabWidth, 1)
        for i, prof in ipairs(knownProfessions) do
            local captured = prof
            local displayName = PROF_DISPLAY_NAME[prof.name] or prof.name
            local tab
            -- self = AcquireTab 传进来的 this（被点的那个 tab）。绝不引用外层循环的 tab 局部变量：
            -- Lua 5.0 闭包捕获循环体 local 不可靠（§1.10），串了会所有 tab 点出同一个专业
            tab = AcquireTab(displayName, function(self)
                -- 只在 SHOW 到达后提交高亮。短时间去重，施法失败也允许重试。
                if activeTab == self or (recipes.switchUntil and GetTime() < recipes.switchUntil) then return end
                local index = self.spellIndex
                if not DFUI.IsActiveProfessionSpell(index,self.profName,self.spellRank) then
                    RefreshProfessionTabs()
                    return
                end
                recipes:CancelJump()
                recipes.returnView=nil
                recipes:UpdateReturn()
                recipes.switchUntil = GetTime() + 0.5
                CastSpell(index, BOOKTYPE_SPELL)
            end, tabWidth, 1)
            tab.profName = captured.name
            tab.spellIndex = captured.spellIndex
            tab.spellRank = captured.rank
            if currentName and prof.name == currentName then
                matched = tab
                activeTab = tab
            end
        end
        -- 建完再统一排他选中（matched 可为 nil = 全灭）：
        -- 循环里逐个 SetSelected(true) 会与工厂自动选中的第 1 个 tab 叠加成双高亮
        SelectTabExclusive(panel.overview:IsShown() and panel.overviewTab or matched)
    end

    local function ProfListKey()
        local parts = {}
        for _, p in ipairs(knownProfessions) do table.insert(parts, p.name) end
        return table.concat(parts, "|")
    end

    -- 重扫法术书。专业集合没变 → 只同步位移的 spellIndex（不重建，保住 tab 引用）；
    -- 学会或遗忘专业后重建，按名字恢复选中状态。
    RefreshProfessionTabs = function()
        local oldKey = ProfListKey()
        local prev = knownProfessions
        local ready = ScanSpellbookForProfessions()   -- 内部整表重建，prev 仍持有旧表
        -- 法术书数据没就绪（GetSpellTabInfo(1) 返回 nil）时扫描结果为空，
        -- 不能拿它去重建 tab —— 会把已建好的专业 tab 全洗掉
        if not ready and table.getn(knownProfessions) == 0 and table.getn(prev) > 0 then
            knownProfessions = prev
            return
        end

        if table.getn(panel.Tabs) > 0 and ProfListKey() == oldKey then
            for _, t in ipairs(panel.Tabs) do
                for _, p in ipairs(knownProfessions) do
                    if p.name == t.profName then t.spellIndex,t.spellRank = p.spellIndex,p.rank end
                end
            end
            return
        end

        local activeName = activeTab         and activeTab.profName
        local selName    = panel.selectedTab and panel.selectedTab.profName
        CreateProfessionTabs()   -- 内含 ReleaseAllTabs
        activeTab  = FindTabByProfName(activeName) or activeTab
        local sel = FindTabByProfName(selName)
        if panel.overview:IsShown() then SelectTabExclusive(panel.overviewTab)
        elseif sel then SelectTabExclusive(sel) end
    end

    -- ============================================================
    -- 11. 面板打开/关闭
    -- ============================================================

    local function UpdatePortrait()
        for _, prof in ipairs(knownProfessions) do
            if prof.name == activeProfName and prof.texture then
                SetRoundIcon(profIcon, prof.texture, 58)
                return
            end
        end
        SetRoundIcon(profIcon, portraitIcons[activeProfName] or portraitIcons[recipes.apiName], 58)
    end

    local function SyncProfession(mode)
        -- 记录当前专业名（转换为 Tab 上显示的法术名）
        local apiName
        if mode == "tradeskill" then apiName = GetTradeSkillLine()
        elseif mode == "craft" then apiName = GetCraftName and GetCraftName() or nil end
        -- 优先相信本次 SHOW 对应的 API，生存的 Craft 名可能误报烹饪或 nil。
        if apiName == "" then apiName = nil end
        recipes.apiName = apiName
        local profName = PROF_API_TO_SPELL[apiName] or apiName
        if mode == "craft" and not CRAFT_CAPABLE[profName] then
            -- 外部施法打开 + API 名不在 craft 信任表 = 误报，回退到法术书里已知的生存
            for _, prof in ipairs(knownProfessions) do
                if prof.name == "生存" or prof.name == "Survival" then
                    profName = prof.name
                    break
                end
            end
        end
        activeProfName = profName
        UpdatePortrait()

        -- 切换右侧专业背景画（按需加载：只在 Open 时切一次，OnHide 释放）
        -- SetTexCoord 重设保险 (1.12 SetTexture 通常不重置 TexCoord, 但保险起见)
        local bgKey = PROF_BG_KEY[activeProfName] or PROF_BG_KEY[apiName] or "default"
        detailBg:SetTexture(PROF_TEX .. "bg_" .. bgKey .. ".tga")
        -- 全部取自 recipe-background 系列(1024² BLP 半缩成 512² TGA)，内容区 676×549→339×275
        detailBg:SetTexCoord(0, 339/512, 0, 275/512)
        detailBg:SetVertexColor(1, 1, 1, 1)

        local activeDisplay = activeProfName and (PROF_DISPLAY_NAME[activeProfName] or activeProfName)
        activeTab = FindTabByProfName(activeProfName)
        if not activeTab then
            for _, tab in ipairs(panel.Tabs) do
                if tab.fullLabel == activeDisplay then activeTab = tab; break end
            end
        end
        SelectTabExclusive(activeTab)
    end

    -- Keep one origin, even when the player follows several tracked links.
    -- Never restore a numerical recipe index from an old API generation.
    function recipes:SaveView(box)
        if self.returnView then return self.returnView end
        local view={box=box,mode=currentMode,profession=activeProfName,book=self.book,
            viaOverview=self.viaOverview,overview=panel.overview:IsVisible()}
        if not currentMode or not activeProfName then return view end
        view.query,view.filters=searchBox:GetText(),{}
        for k,v in pairs(self.filters) do view.filters[k]=v end
        view.selected=self.target and not self.target.ambiguous and self.target.key
        local first=recipeCache[scrollOffset+1]
        view.top=first and not first.ambiguous and first.key
        view.header=first and first.isHeader and first.name
        view.offset=scrollOffset
        view.groups={}
        for _,item in ipairs(self.rows or {}) do
            if item.isHeader then
                -- Duplicate header names cannot safely identify a group after a rebuild.
                if view.groups[item.name]~=nil then view.groups[item.name]="duplicate"
                else view.groups[item.name]=item.isExpanded and true or false end
            end
        end
        return view
    end

    function recipes:RestoreView(view)
        local rows,seen,changed=ReadRows(),{}
        for _,row in ipairs(rows) do
            if row.isHeader then seen[row.name]=(seen[row.name] or 0)+1 end
        end
        -- Work bottom-up so changing a group cannot shift the indices above it.
        for i=table.getn(rows),1,-1 do
            local row=rows[i]
            local expanded=view.groups[row.name]
            if row.isHeader and seen[row.name]==1 and type(expanded)=="boolean"
                and expanded~=(row.isExpanded and true or false) then
                local name,kind=ReadRecipe(row.index)
                if name==row.name and kind=="header" then
                    if currentMode=="tradeskill" then
                        if expanded then ExpandTradeSkillSubClass(row.index) else CollapseTradeSkillSubClass(row.index) end
                    else
                        if expanded then ExpandCraftSkillLine(row.index) else CollapseCraftSkillLine(row.index) end
                    end
                    changed=true
                end
            end
        end
        self.rows=changed and ReadRows() or rows
        self.returnView,self.book,self.viaOverview=nil,view.book,view.viaOverview
        self.opening=true
        searchBox:SetText(view.query or "")
        self.opening,self.filterChanged=nil,nil
        self.filters=view.filters
        self:SyncFilters()
        self.target,self.needsSelection=nil,true
        RebuildRecipeData(true)
        scrollOffset=view.offset
        for i,row in ipairs(recipeCache) do
            if (view.top and row.key==view.top and not row.ambiguous) or
                (row.isHeader and row.name==view.header and seen[row.name]==1) then scrollOffset=i-1 end
            if view.selected and row.key==view.selected and not row.ambiguous and self:ReadLive(row) then
                self.target,selectedIndex,self.needsSelection=row,row.index,nil
            end
        end
        RenderRecipeButtons()
        self:UpdateCategories()
        UpdateDetail()
        self:UpdateReturn()
    end

    function recipes:CancelJump()
        local pending=self.jump
        self.jump=nil
        if pending then pending.box:Notice(nil) end
    end

    function recipes:Return()
        if not panel:IsShown() then return end
        if panel.recipeMenu and panel.recipeMenu:IsShown() then panel.recipeMenu:Hide(); return end
        if panel.filterMenu:IsShown() then panel.filterMenu:Hide(); return end
        self:CancelJump()
        local view=self.returnView
        if view then
            if view.overview then
                self.book=view.book
                DFUI.OpenProfessionOverview()
            elseif not view.profession then
                panel:Hide()
            elseif view.mode==currentMode and view.profession==activeProfName then
                local api,ok,live=GetCraftName,true
                if currentMode=="tradeskill" then api=GetTradeSkillLine end
                if api then ok,live=pcall(api) end
                if not ok or (live~="" and live or nil)~=self.apiName then
                    view.box:Notice(DFUI.L("专业信息已变化，请重新选择。"))
                    return
                end
                self:RestoreView(view)
            else
                self:LocateTracked(view,view.box,true)
            end
        elseif self.viaOverview then
            DFUI.OpenProfessionOverview()
        elseif self.book and panel.overview:IsShown() then
            local reopen=self.book
            panel:Hide()
            reopen()
        end
    end

    -- The filter menu installs its own short-lived Escape handler above this one.
    -- OnHide (including server CLOSE and panel eviction) only releases ownership.
    function recipes:UpdateReturn()
        local view=self.returnView
        -- 总览固定在底部第一页。保留 Esc 返回路径，右上按钮只用于不同的目的地。
        local overview=view and view.overview or (not view and self.viaOverview)
        local label
        if not overview then
            if view then label=view.profession and DFUI.L("返回筛选结果") or DFUI.L("返回追踪窗")
            elseif self.book and panel.overview:IsShown() then label=DFUI.L("返回法术书") end
        end
        if label then
            panel.returnButton:SetLabel(label)
            panel.returnButton:Show()
        else panel.returnButton:Hide() end
        if not label and not overview then
            if self.escape and _G.ToggleGameMenu==self.escape then _G.ToggleGameMenu=self.previousEscape end
            self.escape,self.previousEscape=nil,nil
            return
        end
        if self.escape then return end
        local prior=_G.ToggleGameMenu
        local function escape(clicked)
            if self.escape==escape and panel:IsVisible() and not clicked then
                if StaticPopup_EscapePressed and StaticPopup_EscapePressed() then return end
                if (OptionsFrame and OptionsFrame:IsVisible()) or (GameMenuFrame and GameMenuFrame:IsVisible()) then
                    if prior then return prior(clicked) end
                    return
                end
                -- Keep UIParent's combat cancellation order before consuming a window close.
                if CloseMenus and CloseMenus() then return end
                if SpellStopCasting and SpellStopCasting() then return end
                if SpellStopTargeting and SpellStopTargeting() then return end
                self:Return()
            elseif prior then return prior(clicked) end
        end
        self.escape,self.previousEscape=escape,prior
        _G.ToggleGameMenu=escape
    end
    panel.returnButton=DFUI.CreateActionButton(panel,130,DFUI.L("返回筛选结果"),function() recipes:Return() end,24,LAYOUT.PANEL_SCALE)
    panel.returnButton:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-22,-30)
    panel.returnButton:SetFrameLevel(panel:GetFrameLevel()+5)
    panel.returnButton:Hide()
    DFUI.GuardPanelPress(panel.returnButton,function()
        return recipes.generation,recipes.returnView,recipes.book,recipes.viaOverview
    end)

    -- A pin has no live index. Only a matching SHOW can complete a switch.
    function recipes:FinishJump(opened)
        local jump = self.jump
        if not jump then return end
        local entry, box = jump.entry, jump.box
        if opened then jump.opened = true end
        if not jump.opened then return end
        if GetTime() > jump.deadline or entry.mode ~= currentMode
            or (activeProfName and entry.profession ~= activeProfName) then
            self.jump = nil
            box:Notice(DFUI.L("无法打开对应专业，请重新点击配方"))
            return
        end
        if not activeProfName or not self.rows or not self.rows[1] then return end
        self.jump = nil
        if jump.returning then
            self:RestoreView(entry)
            box:Notice(nil)
            return
        end
        if opened or jump.switched then
            self.returnView=jump.origin
            self:UpdateReturn()
        end
        for _, item in ipairs(self.rows) do
            if item.key == entry.key and not item.ambiguous then
                local previous, index = self.target, selectedIndex
                self.target, selectedIndex = item, item.index
                if not self:ReadLive() then
                    self.target, selectedIndex = previous, index
                    break
                end
                self.opening = true
                searchBox:SetText("")
                self.opening, self.needsSelection, self.filterChanged = nil, nil, nil
                self:ResetFilters()
                RebuildRecipeData(true)
                for i, row in ipairs(recipeCache) do
                    if row == item then scrollOffset = i-1; break end
                end
                RenderRecipeButtons()
                self:UpdateCategories()
                UpdateDetail()
                self.returnView=jump.origin
                self:UpdateReturn()
                box:Notice(nil)
                return
            end
        end
        box:Notice(DFUI.L("无法确定对应配方，请展开分类后重新选择"))
    end

    function recipes:LocateTracked(entry, box, returning)
        if not returning and self.switchUntil and GetTime() < self.switchUntil then return end
        self:CancelJump()
        local jump={entry=entry,box=box,deadline=GetTime()+3,returning=returning}
        if not returning then jump.origin=self:SaveView(box) end
        if panel.recipeMenu then panel.recipeMenu:Hide() end
        panel.filterMenu:Hide()
        searchBox:ClearFocus()
        inputBox:ClearFocus()
        if panel:IsShown() and currentMode == entry.mode and activeProfName == entry.profession then
            jump.opened=true
            self.jump=jump
            box:Notice(DFUI.L("正在定位配方…"))
            self.bagsOnly = nil
            self:FlushUpdate()
            return
        end
        RefreshProfessionTabs()
        for _, prof in ipairs(knownProfessions) do
            if prof.name == entry.profession and DFUI.IsActiveProfessionSpell(prof.spellIndex,prof.name,prof.rank) then
                jump.switched=true
                self.jump=jump
                box:Notice(DFUI.L("正在打开专业…"))
                self.switchUntil = GetTime()+0.5
                CastSpell(prof.spellIndex, BOOKTYPE_SPELL)
                return
            end
        end
        box:Notice(DFUI.L("技能书中找不到该专业"))
    end

    function recipes:FlushUpdate()
        panel.lastUpdate, panel.pendingUpdate = GetTime(), false
        local inventory = self.bagsOnly
        self.bagsOnly = nil
        if not panel:IsShown() or not currentMode then return end
        -- 只补全未就绪的身份。已经确认的专业必须等下次 SHOW 才切换。
        if not activeProfName then SyncProfession(currentMode) end
        if inventory and self:RefreshCounts() then
            UpdateRecipeList("inventory")
        else
            UpdateRankBar()
            UpdateRecipeList()
        end
        self:FinishJump()
    end

    function panel:ShowRecipes()
        self.overview:Hide()
        self.recipeHost:Show()
        self.filterButton:Show()
        self.recipeHelp:Show()
    end

    function DFUI.OpenProfessionOverview(reopen)
        local sb=DFUI_SpellBookFrame
        if sb and sb.professionTab and sb.ShowProfessionPage then
            recipes:CancelJump()
            if panel:IsShown() then panel:Hide() end
            if not sb:IsShown() then ShowUIPanel(SpellBookFrame) end
            if sb:IsShown() then sb:ShowProfessionPage() end
            return
        end
        local book=type(reopen)=="function" and reopen or recipes.book
        recipes:CancelJump()
        if currentMode then panel:Hide() end
        recipes.book,recipes.viaOverview,recipes.returnView=book,nil,nil
        if panel.recipeMenu then panel.recipeMenu:Hide() end
        panel.filterMenu:Hide()
        panel.filterButton:Hide()
        panel.recipeHelp:Hide()
        panel.recipeHost:Hide()
        rankBar:Reset()
        title:SetText(panel.overview.heading)
        SetRoundIcon(profIcon, "Interface\\Icons\\Trade_BlackSmithing", 58)
        panel.overview:Show()
        RefreshProfessionTabs()
        SelectTabExclusive(panel.overviewTab)
        panel.overview:Refresh()
        panel:Show()
        recipes:UpdateReturn()
    end

    local function OpenProfession(mode)
        local sb=DFUI_SpellBookFrame
        local fromBook=sb and sb.professionPage and sb.professionPage:IsVisible()
        recipes.viaOverview=fromBook or panel.overview:IsVisible() or recipes.viaOverview
        if fromBook then HideUIPanel(SpellBookFrame) end
        if not recipes.jump then recipes.returnView=nil end
        if panel.recipeMenu then panel.recipeMenu:Hide() end
        panel.filterMenu:Hide()
        panel:ShowRecipes()
        recipes.layoutKey = nil
        recipes.generation = recipes.generation + 1
        recipes.bagsOnly = nil
        recipes:ClearCast()
        recipes.attempt = nil
        currentMode = mode
        selectedIndex = nil
        scrollOffset = 0
        panel.pendingUpdate, panel.lastUpdate = nil, nil
        recipes.rows, recipes.target, recipes.needsSelection = nil, nil, nil
        recipes.filterChanged, recipes.nextCooldown, recipes.switchUntil = nil, nil, nil
        recipes.opening = true
        searchBox:SetText("")
        recipes.opening = nil
        recipes:ResetFilters()

        -- 不 Hide 原生面板! 用 SetAlpha(0) 保持 API 连接
        -- ADDON_LOADED hook 已处理原生面板透明化

        -- Survival may have no reliable API identity. Always rescan Craft.
        if mode=="craft" or not sameProfessionBook() then RefreshProfessionTabs() end

        SyncProfession(mode)
        recipes.progress:Hide()
        UpdateRankBar()
        if recipes.jump and recipes.jump.entry.mode == mode
            and recipes.jump.deadline >= GetTime() and (not activeProfName or activeProfName == recipes.jump.entry.profession) then
            recipes.needsSelection = true
        end
        UpdateRecipeList()
        recipes:FinishJump(true)
        panel:Show()
        recipes:UpdateReturn()
    end

    panel:SetScript("OnShow", function() PlaySound("igSpellBookOpen") end)
    panel:SetScript("OnHide", function()
        if isClosing then return end
        isClosing = true
        if panel.recipeMenu then panel.recipeMenu:Hide() end
        panel.filterMenu:Hide()
        recipes.book,recipes.viaOverview,recipes.returnView=nil,nil,nil
        recipes:UpdateReturn()
        if not recipes.closingForSwitch then recipes:CancelJump() end
        panel.overview:Hide()
        recipes:ClearCast()
        if recipes.hovered then recipes:LeaveTip(recipes.hovered) end
        recipes.progress:Hide()
        PlaySound("igSpellBookClose")
        -- 服务器关闭事件也会隐藏面板，只有主动关窗才需再通知客户端。
        if currentMode == "tradeskill" and tradeSkillOpen then CloseTradeSkill()
        elseif currentMode == "craft" and craftOpen then CloseCraft() end
        currentMode = nil
        activeProfName = nil
        inputBox.recipe, inputBox.profession = nil, nil
        recipes.rows, recipes.target, recipes.apiName, recipes.attempt = nil, nil, nil, nil
        recipes.nextCooldown, recipes.switchUntil = nil, nil
        recipes.nextRequirement, recipes.requirement = nil, nil
        panel.pendingUpdate, panel.lastUpdate = nil, nil
        recipeCache = {}
        activeTab = nil
        -- P0-#2 完整复位 UI 状态：避免重开继承前次过滤/选中/滚动位置
        selectedIndex = nil
        scrollOffset = 0
        recipes:ResetFilters()
        if searchBox and searchBox.SetText then
            searchBox:SetText("")
        end
        recipes.warming, recipes.searchActive = nil, nil
        -- 释放背景画显存引用
        detailBg:SetTexture("")
        rankBar:Reset()
        -- B 缓存失效: 重开绝不脏值 (Layer C 的 iconKeep/warmDone/warmQueue 跨开关持久保留，使图标常驻不重复解码)
        for _,b in ipairs(recipeButtons) do
            b._lastIcon = nil; b._lastSkillKey = nil; b._lastFontSize = nil; b._lastLayoutMode = nil
        end
        isClosing = false
    end)
    DFUI.SetPanelDrag(panel)

    -- P0-#3 OnUpdate 兜底：flush 节流期间累积的 pendingUpdate（避免最后一次 update 丢失）
    panel:SetScript("OnUpdate", function()
        if recipes.switchUntil and GetTime() >= recipes.switchUntil then
            recipes.switchUntil = nil
        end
        if recipes.nextCooldown and GetTime() >= recipes.nextCooldown and not panel.pendingUpdate then
            UpdateDetail()
        end
        -- 移动不一定触发专业事件。仅检查当前有要求的配方，状态不变时不重绘。
        if recipes.nextRequirement and GetTime() >= recipes.nextRequirement and not panel.pendingUpdate then
            recipes.nextRequirement = GetTime() + 0.4
            local a = recipes.attempt
            -- 无定位时不能等坐标变化来解除拒绝，过了本次提交窗口即可重试。
            if a and not a.x and GetTime() > a.deadline then recipes.attempt = nil end
            local text, missing = recipes:ReadRequirements()
            if text ~= recipes.requirement or missing ~= recipes.missing then UpdateDetail() end
        end
        if panel.pendingUpdate and panel.lastUpdate and (GetTime() - panel.lastUpdate) >= 0.1 then
            recipes:FlushUpdate()
        end
        if panel.pendingUpdate or not currentMode or (UnitAffectingCombat and UnitAffectingCombat("player"))
            or (arg1 and type(arg1)=="number" and arg1>0.04) then return end
        local rows=recipes.warming
        if rows and rows==recipes.rows then
            for step=1,6 do
                local row=rows[recipes.nextIcon]
                if not row then break end
                recipes:Icon(row)
                recipes.nextIcon=recipes.nextIcon+1
            end
            if recipes.searchActive then
                for step=1,6 do
                    local row=rows[recipes.nextMaterial]
                    if not row then break end
                    if not row.isHeader then recipes:MaterialNames(row) end
                    recipes.nextMaterial=recipes.nextMaterial+1
                end
            end
        end
        -- Layer C: 分帧为图标建持久常驻纹理 (每帧最多 6 张)，各保留一个引用防逐出 → 上滚回看也命中常驻
        if table.getn(warmQueue) > 0 then
            local budget = 6
            while budget > 0 and table.getn(warmQueue) > 0 do
                local ic = table.remove(warmQueue)
                if not iconKeep[ic] then
                    local t = listFrame:CreateTexture(nil, "BACKGROUND")
                    t:SetWidth(1); t:SetHeight(1)
                    t:SetPoint("BOTTOMLEFT", listFrame, "BOTTOMLEFT", 0, 0)
                    t:SetTexture(ic)   -- 触发解码+载入；隐藏但持有引用 → 常驻
                    t:Hide()
                    iconKeep[ic] = t
                end
                budget = budget - 1
            end
        end
    end)

    -- ============================================================
    -- 12. 事件系统
    -- ============================================================
    panel:RegisterEvent("ADDON_LOADED")
    panel:RegisterEvent("TRADE_SKILL_SHOW")
    panel:RegisterEvent("TRADE_SKILL_CLOSE")
    panel:RegisterEvent("TRADE_SKILL_UPDATE")
    panel:RegisterEvent("BAG_UPDATE")
    panel:RegisterEvent("UPDATE_TRADESKILL_RECAST")
    panel:RegisterEvent("UI_ERROR_MESSAGE")
    panel:RegisterEvent("SPELLCAST_START")
    panel:RegisterEvent("SPELLCAST_STOP")
    panel:RegisterEvent("SPELLCAST_FAILED")
    panel:RegisterEvent("SPELLCAST_INTERRUPTED")
    panel:RegisterEvent("UNIT_PET")
    panel:RegisterEvent("UNIT_LEVEL")
    panel:RegisterEvent("CRAFT_SHOW")
    panel:RegisterEvent("CRAFT_CLOSE")
    panel:RegisterEvent("CRAFT_UPDATE")
    panel:RegisterEvent("UNIT_PET_TRAINING_POINTS")
    -- 学会新专业时刷新 tab（面板没开时不做事，下次 OpenProfession 自然会重扫）
    -- 只听 LEARNED_SPELL_IN_TAB：学专业必然往法术书加条目，必发此事件。
    -- 不听 SKILL_LINES_CHANGED —— 那是技能点上升就发，面板开着制造时高频连发，白扫法术书。
    panel:RegisterEvent("LEARNED_SPELL_IN_TAB")
    panel:RegisterEvent("PLAYER_ENTERING_WORLD")
    panel:RegisterEvent("CHAT_MSG_SYSTEM")
    panel:RegisterEvent("SPELLS_CHANGED")
    panel:RegisterEvent("SKILL_LINES_CHANGED")

    panel:SetScript("OnEvent", function()
        if event=="PLAYER_ENTERING_WORLD" or event=="SPELLS_CHANGED" or event=="LEARNED_SPELL_IN_TAB"
            or event=="SKILL_LINES_CHANGED" then panel.professionBook=nil end
        if event == "CHAT_MSG_SYSTEM" then
            local name=DFUI.Motion and DFUI.Motion.recipeName(arg1)
            if name then
                local icon,profession
                if (tradeSkillOpen or craftOpen) and recipes.rows then
                    for _,item in ipairs(recipes.rows) do
                        if item.name==name and not item.isHeader then
                            profession=DFUI.SkillLineNames[activeProfName] or DFUI.SkillLineNames[recipes.apiName]
                            icon=recipes:Icon(item)
                            break
                        end
                    end
                end
                -- The trainer can issue a receipt with no open profession, or
                -- before the recipe list refreshes. Never guess from the tab.
                profession=profession or DFUI.RecipeProfession(name)
                local badge=profession and DFUI.SkillLineIcons[profession]
                if badge then icon="Interface\\Icons\\"..badge end
                if not icon then
                    local ok,item,_,_,_,_,_,_,_,texture=pcall(GetItemInfo,name)
                    if ok and item==name then icon=texture end
                end
                DFUI.Motion.learned("recipe",name,icon)
            end
        elseif event == "TRADE_SKILL_SHOW" then
            tradeSkillOpen = true
            craftOpen = false
            OpenProfession("tradeskill")
        elseif event == "CRAFT_SHOW" then
            craftOpen = true
            tradeSkillOpen = false
            OpenProfession("craft")
        elseif event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" then
            if event=="TRADE_SKILL_CLOSE" then tradeSkillOpen=false else craftOpen=false end
            if not isClosing and not panel.overview:IsShown() and not craftOpen and not tradeSkillOpen and panel:IsShown() then
                -- A server CLOSE may precede the requested SHOW. Explicit hides cancel the request.
                local jump=recipes.jump
                recipes.closingForSwitch=jump and jump.switched and not jump.opened and GetTime()<=jump.deadline
                panel:Hide()
                recipes.closingForSwitch=nil
            end
        elseif event == "TRADE_SKILL_UPDATE" or event == "CRAFT_UPDATE" then
            -- P0-#3 100ms 节流：合并 BAG_UPDATE/SkillUp/CRAFT_UPDATE 高频连发，避免帧卡顿
            local validMode = (event == "TRADE_SKILL_UPDATE" and currentMode == "tradeskill")
                           or (event == "CRAFT_UPDATE"       and currentMode == "craft")
            if validMode and panel:IsShown() then
                -- 专业刷新不代表玩家已经移动，保留当前位置的场地拒绝。
                recipes.bagsOnly = nil
                local now = GetTime()
                if panel.lastUpdate and (now - panel.lastUpdate) < 0.1 then
                    panel.pendingUpdate = true
                else
                    recipes:FlushUpdate()
                end
            end
        elseif event == "UI_ERROR_MESSAGE" or event == "SPELLCAST_START" or event == "SPELLCAST_STOP"
            or event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
            recipes:CastEvent(event, arg1, arg2)
            if recipes.attempt and panel:IsShown() then recipes:StationEvent(event, arg1) end
        elseif event == "UPDATE_TRADESKILL_RECAST" and currentMode == "tradeskill" and GetTradeskillRepeatCount then
            local remaining = GetTradeskillRepeatCount()
            if remaining and remaining > 0 then
                recipes.progress:SetText(DFUI.L("剩余 ") .. remaining .. DFUI.L(" 次"))
                recipes.repeatCount=remaining
                if not recipes.meter or not recipes.meter:IsShown() then recipes.progress:Show() end
            else
                recipes.repeatCount=nil
                recipes.progress:Hide()
                if recipes.attempt and recipes.attempt.state == "pending" then recipes.attempt = nil end
            end
        elseif event == "BAG_UPDATE" then
            if currentMode and panel:IsShown() then
                if not panel.pendingUpdate then panel.lastUpdate, recipes.bagsOnly = GetTime(), true end
                panel.pendingUpdate = true
            end
        elseif event == "UNIT_PET_TRAINING_POINTS" or (event == "UNIT_PET" and arg1 == "player")
            or (event == "UNIT_LEVEL" and arg1 == "pet") then
            if recipes:IsTraining() and panel:IsShown() then
                UpdateDetail()
            end
        elseif event == "LEARNED_SPELL_IN_TAB" or event == "SPELLS_CHANGED" or event == "SKILL_LINES_CHANGED" then
            local sb=DFUI_SpellBookFrame
            if sb and sb.professionPage and sb.professionPage:IsVisible() then
                sb.professionPage:Refresh()
            end
            if panel:IsShown() and panel.overview:IsShown() then
                if event ~= "SKILL_LINES_CHANGED" then RefreshProfessionTabs() end
                panel.overview:Refresh()
            elseif event == "LEARNED_SPELL_IN_TAB" and panel:IsShown() then
                RefreshProfessionTabs()
                UpdatePortrait()
            end
        elseif event == "ADDON_LOADED" then
            -- 透明化原生面板 (保持 API 连接，不 Hide)
            if arg1 == "Blizzard_TradeSkillUI" then follow(TradeSkillFrame) end
            if arg1 == "Blizzard_CraftUI" then follow(CraftFrame) end
        end
    end)

    -- 竞态修复: 若原生面板在本模块加载前已存在，立即 hook
    follow(TradeSkillFrame)
    follow(CraftFrame)

    panel:Hide()
    table.insert(UISpecialFrames, panel:GetName())

    local callbacks = {}
    callbacks.craftProgress=function(on)
        if not on then
            recipes:StopMeter()
            if recipes.meter and recipes.meter.sweep and DFUI.Motion then
                DFUI.Motion.stop(recipes.meter.sweep,"finish")
            end
        end
    end
    DFUI:NewCallbacks("TradeSkill", callbacks)
end)
