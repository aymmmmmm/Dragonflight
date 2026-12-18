-- tradeskill.lua — 统一专业技能面板 (TradeSkill + Craft)
-- DF 风格，右侧专业背景画（DF retail 10.1 素材），1069x658 大框体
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

local CLASS_ICON_COORDS = DFUI_CLASS_ICON_COORDS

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
    ["Survival"]="inscription", ["生存"]="inscription",
    ["Jewelcrafting"]="jewelcrafting", ["珠宝加工"]="jewelcrafting", ["珠宝"]="jewelcrafting",
}

-- ============================================================
-- DF retail Atlas 切片表 (来自 _references/dragonflight_ui/db2_csv 三表 join)
-- 用法: ApplyAtlas(tex, "icon-skill-high") → SetTexture + SetTexCoord
-- TGA 资源: atlas_main.tga ← interface/professions/professions.blp (2048×1024 ARGB8888)
-- 经 _tools/blp2_to_tga_512.js 解码，WoW 1.12 原生支持 BGRA32 TGA
-- ============================================================
local ATLAS_MAIN       = PROF_TEX .. "atlas_main.tga"          -- 2048×1024 (retail professions.blp)
local RANKBAR_FILL     = PROF_TEX .. "rankbar_fill_blue.tga"   -- 256×16 POT (retail uiframebars.blp ui-frame-bar-fill-blue 切片, T88-B103 蓝色 gradient)

local ATLAS_SIZE = {
    [ATLAS_MAIN]       = {2048, 1024},
}

-- P2-#11 布局常量（散落的魔术数字集中管理，便于调优）
local LAYOUT = {
    PANEL_SCALE         = 0.85,  -- 主面板缩放比例
    DETAIL_DESC_WIDTH   = 460,   -- 详情区描述文本宽度（retail SchematicForm 标准）
    -- 右侧详情区布局重构（固定分区 + 修对齐）
    DETAIL_INFO_Y       = -103,  -- 第一条信息行 Y（detailFrame 顶下方；锚 detailFrame 避免新增 upvalue）；整块下移 10px（原 -93）
    DETAIL_LINE_GAP     = -16,   -- 信息竖链各行间距（cooldown→require→desc）；间距扩大 5px（原 -11）
    DETAIL_DESC_MAXH    = 100,   -- 描述可视高上限(≈5 行)，超长裁掉防侵入材料区
    REAGENT_LABEL_X     = 28,    -- 材料区左边距（与 detailIconBtn 同 x）
    REAGENT_LABEL_Y     = -250,  -- 常规配方保留正文空间
    REAGENT_COMPACT_Y   = -166,  -- 无正文且条件不换行
    REAGENT_GRID_GAP_Y  = 8,     -- 材料标签→网格首行间距
    REAGENT_ROW_PITCH   = 58,    -- 材料行距（slot 50 + 间距 8）
    REAGENT_COL_PITCH   = 190,   -- 材料列距（3 列均衡分布；右栏收窄后 222→190 防 3 列溢出 detailFrame 内宽 612）
    REAGENT_COL_X0      = 0,     -- 材料首列 x 偏移
    REAGENT_SLOT_W      = 180,   -- 材料格容器宽（右栏收窄后 200→180，配合列距 190 留 10px 间隙防格重叠）
}

local ATLAS = {
    -- key = {left, right, top, bottom, file, width, height}  (px on retail atlas)
    -- V23 retail 真 3-slice header 横条 (替代项目自制纯色)
    ["recipe-header-left"]     = { 885,  899,  28,  54, ATLAS_MAIN,  14,  26 },
    ["recipe-header-middle"]   = { 709,  710,  43,  69, ATLAS_MAIN,   1,  26 },
    ["recipe-header-right"]    = { 932,  946,  46,  72, ATLAS_MAIN,  14,  26 },
    -- V24 retail header 折叠图标 (右侧 22×16, expand=已折叠态/collapse=已展开态)
    ["recipe-header-expand"]   = { 619,  641,  55,  71, ATLAS_MAIN,  22,  16 },
    ["recipe-header-collapse"] = { 554,  576,  55,  71, ATLAS_MAIN,  22,  16 },
    ["icon-skill-high"]        = { 539,  552,  55,  70, ATLAS_MAIN,  13, 15 },
    ["icon-skill-medium"]      = { 604,  617,  55,  70, ATLAS_MAIN,  13, 15 },
    ["icon-skill-low"]         = { 524,  537,  55,  70, ATLAS_MAIN,  13, 15 },
    -- DF 摘要列表背景 (professions-background-summarylist, 268×572 深色皮革衬底, ATLAS_MAIN 中等区域切片可靠)
    ["background-summarylist"] = {   1,  269,  79, 651, ATLAS_MAIN, 268, 572 },
}

-- ApplyAtlas: 把 atlas 元素切片到 tex 上
--   tex       Texture 对象
--   key       ATLAS 表的 key
--   applySize false 跳过 SetWidth/SetHeight (调用方手动控制尺寸时用)
local function ApplyAtlas(tex, key, applySize)
    local a = ATLAS[key]
    if not a then return end
    local l, r, t, b, file = a[1], a[2], a[3], a[4], a[5]
    local sz = ATLAS_SIZE[file] or {2048, 1024}
    local aw, ah = sz[1], sz[2]
    if tex.atlasFile ~= file then
        tex:SetTexture(file)
        tex.atlasFile = file
    end
    tex:SetTexCoord(l / aw, r / aw, t / ah, b / ah)
    if applySize ~= false then
        tex:SetWidth(a[6])
        tex:SetHeight(a[7])
    end
end

-- P0-#4 ATLAS 表 sanity 校验：坐标错误或 ATLAS_SIZE 缺失时给警告，避免静默失真
for k, e in pairs(ATLAS) do
    local size = ATLAS_SIZE[e[5]]
    if not size or e[2] <= e[1] or e[4] <= e[3] then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff8800[DFUI-tradeskill]|r ATLAS["..tostring(k).."] invalid (坐标错误或 ATLAS_SIZE 缺失)")
    end
end

-- ============================================================
-- CreateInsetBackdrop helper — V8.1 完整 retail InsetFrame 8 元素 (零自制)
-- 按 retail nineslicelayouts.lua InsetFrameTemplate 完整 XML 翻译为 1.12 Lua:
--   4 corner @ uiframe.blp (atlas 948, FileDataID 1723831):
--     UI-Frame-InnerTopLeft       (97-103, 71-77)
--     UI-Frame-InnerTopRight      (105-111, 71-77)
--     UI-Frame-InnerBotLeftCorner (81-87, 71-77, y offset -1)
--     UI-Frame-InnerBotRight      (89-95, 71-77, y offset -1)
--   2 vertical edge @ uiframevertical.blp (atlas 949, FileDataID 1723832):
--     !UI-Frame-InnerLeftTile  (31-34, 0-256)
--     !UI-Frame-InnerRightTile (36-39, 0-256)
--   2 horizontal edge @ uiframehorizontal.blp (atlas 950, FileDataID 1723833):
--     _UI-Frame-InnerTopTile (0-256, 116-119)
--     _UI-Frame-InnerBotTile (0-256, 111-114)
-- 暖灰金属 RGB 16-107 自然渐变 = retail "暗内陷"凹陷视觉 (零染色)
-- 数据源: 用户提供 _references/dragonflight_ui/_html_dict/data/dict.json
-- ============================================================
local UIFRAME_CORNER_TEX = PROF_TEX .. "uiframe_corner.blp"
local UIFRAME_V_TEX      = PROF_TEX .. "uiframe_v.blp"
local UIFRAME_H_TEX      = PROF_TEX .. "uiframe_h.blp"
local UI_TC_CTL = {97/128, 103/128, 71/128, 77/128}
local UI_TC_CTR = {105/128, 111/128, 71/128, 77/128}
local UI_TC_CBL = {81/128, 87/128, 71/128, 77/128}
local UI_TC_CBR = {89/128, 95/128, 71/128, 77/128}
local UI_TC_L   = {31/64, 34/64, 0, 1}
local UI_TC_R   = {36/64, 39/64, 0, 1}
local UI_TC_T   = {0, 1, 116/128, 119/128}
local UI_TC_B   = {0, 1, 111/128, 114/128}

local function CreateInsetBackdrop(frame, bgAlpha)
    -- V25.2 bgAlpha=0 时完全跳过 bg 创建, 避免占用 BACKGROUND 层覆盖外部木纹底
    if bgAlpha and bgAlpha > 0 then
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetAllPoints(frame)
        bg:SetVertexColor(0, 0, 0, bgAlpha)
    end
    -- V11: corner 5px 可见 (picture frame 4 角凸出) + edge 2px 细薄
    local CSZ = 5  -- corner 物理尺寸
    local EW  = 2  -- edge 厚度
    -- 4 corner (retail uiframe.blp atlas 真 6×6 → 渲染 5×5)
    local function corner(point, tc, oy)
        local c = frame:CreateTexture(nil, "BORDER")
        c:SetTexture(UIFRAME_CORNER_TEX)
        c:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
        c:SetWidth(CSZ); c:SetHeight(CSZ)
        c:SetPoint(point, frame, point, 0, oy or 0)
        return c
    end
    local cTL = corner("TOPLEFT",     UI_TC_CTL)
    local cTR = corner("TOPRIGHT",    UI_TC_CTR)
    local cBL = corner("BOTTOMLEFT",  UI_TC_CBL, -1)  -- retail XML y=-1 微调
    local cBR = corner("BOTTOMRIGHT", UI_TC_CBR, -1)
    -- 4 edge tile (EW 厚, 单边锚定让 edge 比 corner 薄)
    -- Top: 顶部锚到 cTL.TR 和 cTR.TL, 高 EW
    local T = frame:CreateTexture(nil, "BORDER")
    T:SetTexture(UIFRAME_H_TEX)
    T:SetTexCoord(UI_TC_T[1], UI_TC_T[2], UI_TC_T[3], UI_TC_T[4])
    T:SetPoint("TOPLEFT", cTL, "TOPRIGHT", 0, 0)
    T:SetPoint("TOPRIGHT", cTR, "TOPLEFT", 0, 0)
    T:SetHeight(EW)
    -- Bot: 底部锚到 cBL.BR 和 cBR.BL, 高 EW
    local B = frame:CreateTexture(nil, "BORDER")
    B:SetTexture(UIFRAME_H_TEX)
    B:SetTexCoord(UI_TC_B[1], UI_TC_B[2], UI_TC_B[3], UI_TC_B[4])
    B:SetPoint("BOTTOMLEFT", cBL, "BOTTOMRIGHT", 0, 0)
    B:SetPoint("BOTTOMRIGHT", cBR, "BOTTOMLEFT", 0, 0)
    B:SetHeight(EW)
    -- Left: 左侧锚到 cTL.BL 和 cBL.TL, 宽 EW
    local L = frame:CreateTexture(nil, "BORDER")
    L:SetTexture(UIFRAME_V_TEX)
    L:SetTexCoord(UI_TC_L[1], UI_TC_L[2], UI_TC_L[3], UI_TC_L[4])
    L:SetPoint("TOPLEFT", cTL, "BOTTOMLEFT", 0, 0)
    L:SetPoint("BOTTOMLEFT", cBL, "TOPLEFT", 0, 0)
    L:SetWidth(EW)
    -- Right: 右侧锚到 cTR.BR 和 cBR.TR, 宽 EW
    local R = frame:CreateTexture(nil, "BORDER")
    R:SetTexture(UIFRAME_V_TEX)
    R:SetTexCoord(UI_TC_R[1], UI_TC_R[2], UI_TC_R[3], UI_TC_R[4])
    R:SetPoint("TOPRIGHT", cTR, "BOTTOMRIGHT", 0, 0)
    R:SetPoint("BOTTOMRIGHT", cBR, "TOPRIGHT", 0, 0)
    R:SetWidth(EW)
end

-- 注: 旧 CreateMinimalScrollbar 已移除。它对 tall-narrow atlas (64×1024/256×1024) 做 SetTexCoord
-- 切片，1.12/DXVK 渲染失败（箭头与 thumb 中段空白）。现复用 DFUI.CreateRetailScrollbar 的整图范式
-- (每部件独立小 POT 整图、整张拉伸、零切片)，接线见下方 recipeScrollbar 创建处。

-- 难度颜色 (针对 DF 深色背景画优化对比度，文字全部加 OUTLINE 保证可读)
local DIFFICULTY_COLORS = {
    optimal  = {1.00, 0.50, 0.25},   -- 橙（最高收益）
    medium   = {1.00, 0.82, 0.00},   -- 金黄
    easy     = {0.40, 0.90, 0.40},   -- 亮绿
    trivial  = {0.75, 0.75, 0.75},   -- 银灰
    header   = {1.00, 0.82, 0.00},   -- 纯金（对齐参考图，与 medium 同值；左侧分类头/「全部」/header 行共用）
    none     = {0.40, 0.90, 0.40},   -- 亮绿（未学）
    used     = {0.75, 0.75, 0.75},   -- 银灰（已学，同 trivial）
    default  = {0.90, 0.86, 0.76},   -- 亮米色
}

local CreateCheckbox = CreatePanelCheckbox

DFUI:NewDefaults("TradeSkill", {
    enabled = {true},
})

DFUI:NewMod("TradeSkill", 5, function()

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
    local filterHasMats = false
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
    local PROF_API_TO_SPELL = {
        ["Mining"] = "Smelting", ["采矿"] = "熔炼", ["採礦"] = "熔煉",
        ["Bergbau"] = "Verhüttung", ["Minage"] = "Fondre", ["Minería"] = "Fundición",
        ["Горное дело"] = "Выплавка металлов", ["채광"] = "제련술",
        ["生存技能"] = "生存",
    }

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
    -- 1. 面板框架 (1069x658，DF retail Professions 等比)
    -- ============================================================
    local panel = DFUI.CreatePaperDollFrame("DFUI_ProfessionFrame", UIParent, 964, 658, 1)
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -104)
    DFUI.SetWindowLayer(panel)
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
    local function panelSize(size) return style.PanelSize(size, LAYOUT.PANEL_SCALE) end

    -- ============================================================
    -- 2. 左右分栏容器 + 右侧专业背景画
    --    leftColumn: 274 宽，放配方列表
    --    rightColumn: 763 宽，放详情，底图是专业背景画
    -- ============================================================
    local leftColumn = CreateFrame("Frame", nil, panel)
    leftColumn:SetWidth(274)
    leftColumn:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -68)
    leftColumn:SetPoint("BOTTOM", panel, "BOTTOM", 0, 16)
    leftColumn:SetFrameLevel(panel:GetFrameLevel() + 1)
    -- V25 左栏底色: 程序化生成的暗棕渐变木纹 + 交叉锤子 (模仿 retail craftingorders-categories-background)
    -- DF retail 摘要列表背景 professions-background-summarylist：ATLAS_MAIN 切 268×572 深色皮革衬底
    -- 铺满 leftColumn 含滚动条区；滚动条 level=panel+6 在其上，listFrame=panel+3 在其上，故背景在最底
    local leftColumnBg = leftColumn:CreateTexture(nil, "BACKGROUND")
    leftColumnBg:SetPoint("TOPLEFT",     leftColumn, "TOPLEFT",     4, -4)
    leftColumnBg:SetPoint("BOTTOMRIGHT", leftColumn, "BOTTOMRIGHT", -4, 4)
    leftColumnBg:SetTexture(PROF_TEX .. "summarylist_bg.tga")  -- summarylist 独立整图(atlas切片不显示,改整图);retail 暗皮革衬底
    -- InsetFrame 金属外框保留, bg 透明让木纹底层显出 (CreateInsetBackdrop bgAlpha=0 已跳过 bg 创建)
    CreateInsetBackdrop(leftColumn, 0)  -- V8 retail InsetFrame 真 edge tile 凹陷

    local rightColumn = CreateFrame("Frame", nil, panel)
    rightColumn:SetPoint("TOPLEFT", leftColumn, "TOPRIGHT", 8, 0)
    rightColumn:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 50)  -- V9 底部上移 34px 让出按钮区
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
    -- V5 右栏: 透明 bg (不挡 detailBg 专业画) + 仅 nineslice 边框
    CreateInsetBackdrop(rightColumn, 0)  -- V8 retail InsetFrame (透明 bg + 真 edge tile)

    -- ============================================================
    -- 3. 专业图标 + 标题 + 关闭按钮
    -- ============================================================
    -- 左上角职业图标 (圆形 UI-Classes-Circles atlas)
    local profIcon = panel:CreateTexture(nil, "ARTWORK")
    profIcon:SetTexture(TEX .. "ui\\UI-Classes-Circles.tga")
    local _, playerClass = UnitClass("player")
    local coords = CLASS_ICON_COORDS[playerClass]
    if coords then
        profIcon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    end
    profIcon:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 3)
    profIcon:SetWidth(52)
    profIcon:SetHeight(52)

    local title = panel:CreateFontString(nil, "OVERLAY")
    local titleLayout = {leftInset=58}
    DFUI.StylePanelTitle(panel, title, panel:GetScale(), titleLayout)
    panel.usePanelTabStates = true
    title:SetText("专业技能")

    DFUI.CreateRedButton(panel, "close", function() panel:Hide() end, panel)

    -- ============================================================
    -- 4. 熟练度进度条
    -- ============================================================
    -- 熟练度条: StatusBar + atlas_main 切片 qualitybar-bg (185×25 实心黑 mask) + VertexColor 金色染色
    -- 替代之前的项目自制 rankbar_fill.tga, 全 retail 数据
    local rankBarBg = CreateFrame("Frame", nil, panel)
    rankBarBg:SetPoint("TOPLEFT", panel, "TOPLEFT", 60, -38)
    rankBarBg:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -60, -38)
    rankBarBg:SetHeight(18)
    rankBarBg:SetFrameLevel(panel:GetFrameLevel() + 2)
    -- V5 熟练度条: 1.12 内置 SetBackdrop nineslice
    CreateInsetBackdrop(rankBarBg, 0.85)

    local rankBar = CreateFrame("StatusBar", nil, rankBarBg)
    rankBar:SetPoint("TOPLEFT", rankBarBg, "TOPLEFT", 3, -3)
    rankBar:SetPoint("BOTTOMRIGHT", rankBarBg, "BOTTOMRIGHT", -3, 3)
    -- StatusBar fill 用独立 TGA 文件路径而非 Texture 对象。
    -- Why: 1.12 StatusBar 引擎接管 Texture 对象后, SetValue 会重写 SetTexCoord 做横向 mask, 同时
    -- 覆盖预设 VertexColor; 因此 atlas 子区域切片 + SetStatusBarTexture(texObj) 组合在 1.12 不显示填充。
    -- 解法: 从 retail uiframebars.blp atlas 取 ui-frame-bar-fill-blue 区域 (L0 R256 T88 B103, 截到 16
    -- 行满足 1.12 POT 要求) 预切为独立 256×16 蓝色 TGA, 用文件路径 SetStatusBarTexture 让引擎当整张图吃。
    rankBar:SetStatusBarTexture(RANKBAR_FILL)
    rankBar:SetStatusBarColor(1, 1, 1, 0.6)  -- alpha 0.6 让暗底透出, 稀释饱和蓝
    rankBar:SetMinMaxValues(0, 300)
    rankBar:SetValue(0)

    local rankText = rankBar:CreateFontString(nil, "OVERLAY")
    rankText:SetFont(style.face, panelSize(style.dense))
    rankText:SetPoint("CENTER", rankBar, "CENTER", 0, 0)
    rankText:SetTextColor(1, 1, 1)


    -- ============================================================
    -- 5. 左页 — 配方列表
    -- ============================================================
    local listFrame = CreateFrame("Frame", nil, panel)
    -- listFrame 顶移 28px 让出顶部 checkbox 区域 (-10 → -38)
    -- bottom 也调整 (原 72 = checkbox 14px + 下间距 58, 现 checkbox 上移后底部不需要 = 14)
    listFrame:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 12, -60)  -- V17 -38→-60 下移 22px
    listFrame:SetPoint("BOTTOMRIGHT", leftColumn, "BOTTOMRIGHT", -28, 36)  -- 右缩 28 让出 DF minimal 滚动条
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
    -- collapseAllBtn 锚到 listFrame 顶部 (在 checkbox 下方, listFrame TOPLEFT 已下移到 -38)
    collapseAllBtn:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, 0)
    collapseAllBtn:SetPoint("RIGHT", listFrame, "RIGHT", -2, 0)  -- V21 listFrame 已收窄, 内边距 -2
    local collapseAllText = collapseAllBtn:CreateFontString(nil, "OVERLAY")
    collapseAllText:SetFont("Fonts\\FRIZQT__.TTF", 14)
    collapseAllText:SetPoint("LEFT", collapseAllBtn, "LEFT", 2, 0)
    collapseAllText:SetWidth(14)
    collapseAllText:SetTextColor(0.98, 0.91, 0.58)
    collapseAllText:SetText("-")
    local collapseAllLabel = collapseAllBtn:CreateFontString(nil, "OVERLAY")
    collapseAllLabel:SetFont(style.face, panelSize(style.section))
    collapseAllLabel:SetPoint("LEFT", collapseAllBtn, "LEFT", 18, 0)
    collapseAllLabel:SetPoint("RIGHT", collapseAllBtn, "RIGHT", -5, 0)
    collapseAllLabel:SetJustifyH("LEFT")
    collapseAllLabel:SetText("全部")
    local hc = DIFFICULTY_COLORS.header
    collapseAllLabel:SetTextColor(hc[1], hc[2], hc[3])

    -- 配方按钮工厂
    local function CreateRecipeButton(parent)
        local btn = CreateFrame("Button", nil, parent)
        btn:SetHeight(16)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        -- 收藏星标（左上角 8x8，普通行才显示）
        local favStar = btn:CreateTexture(nil, "OVERLAY")
        favStar:SetTexture("Interface\\COMMON\\ReputationStar")
        favStar:SetTexCoord(0, 0.25, 0, 0.5)
        favStar:SetWidth(10)
        favStar:SetHeight(10)
        favStar:SetPoint("LEFT", btn, "LEFT", -1, 4)
        favStar:SetVertexColor(1.0, 0.82, 0.0)
        favStar:Hide()
        btn.favStar = favStar

        -- V24 Header 3-slice (retail Professions-recipe-header-left/middle/right)
        -- atlas 原像素 BGR(24,26,29) 暗灰, ADD blend 叠加到亮色 marble 背景 → 视觉变亮
        local headerLeft = btn:CreateTexture(nil, "BACKGROUND")
        headerLeft:SetTexture(PROF_TEX .. "hdr_left.tga")  -- recipe-header-left 独立整图(atlas切片1.12不显示,改整图)
        headerLeft:SetBlendMode("ADD")  -- 暗横条 ADD 到暗背景→变亮，深背景上更醒目(vertexColor 不能>1 提亮，故用 ADD)
        headerLeft:SetWidth(14); headerLeft:SetHeight(20)
        headerLeft:SetPoint("LEFT", btn, "LEFT", 0, 0)
        headerLeft:Hide()
        btn.headerLeft = headerLeft

        local headerRight = btn:CreateTexture(nil, "BACKGROUND")
        headerRight:SetTexture(PROF_TEX .. "hdr_right.tga")
        headerRight:SetBlendMode("ADD")
        headerRight:SetWidth(14); headerRight:SetHeight(20)
        headerRight:SetPoint("RIGHT", btn, "RIGHT", 0, 0)
        headerRight:Hide()
        btn.headerRight = headerRight

        local headerMid = btn:CreateTexture(nil, "BACKGROUND")
        headerMid:SetTexture(PROF_TEX .. "hdr_mid.tga")
        headerMid:SetBlendMode("ADD")
        headerMid:SetPoint("TOPLEFT", headerLeft, "TOPRIGHT", 0, 0)
        headerMid:SetPoint("BOTTOMRIGHT", headerRight, "BOTTOMLEFT", 0, 0)
        headerMid:Hide()
        btn.headerMid = headerMid

        -- 与换装侧栏共用金色选中、淡蓝悬停。难度色仍由文字和技能图标表示。
        btn.hoverOverlay = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.selectedOverlay = btn:CreateTexture(nil, "BORDER")
        btn.hoverOverlay:SetTexture(TEX .. "character\\doll-hover.tga")
        btn.selectedOverlay:SetTexture(TEX .. "character\\doll-selected.tga")
        for _, overlay in ipairs({btn.hoverOverlay, btn.selectedOverlay}) do
            overlay:SetAllPoints(btn)
            overlay:SetBlendMode("ADD")
            overlay:SetAlpha(.4)
        end
        btn.selectedOverlay:Hide()

        -- 配方产物图标
        local recipeIcon = btn:CreateTexture(nil, "ARTWORK")
        recipeIcon:SetWidth(20)
        recipeIcon:SetHeight(20)
        recipeIcon:SetPoint("LEFT", btn, "LEFT", 2, 0)
        recipeIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        recipeIcon:Hide()
        btn.recipeIcon = recipeIcon

        -- 难度图标 (DF retail icon-skill-high/medium/low, 仅 tradeskill 模式)
        local skillIcon = btn:CreateTexture(nil, "ARTWORK")
        skillIcon:SetWidth(13)
        skillIcon:SetHeight(15)
        skillIcon:Hide()
        btn.skillIcon = skillIcon

        -- V26 回退 V24 atlas Texture → FontString +/- (atlas 在游戏内不显示, 文字稳定)
        local collapseIcon = btn:CreateFontString(nil, "OVERLAY")
        collapseIcon:SetFont("Fonts\\FRIZQT__.TTF", 14)
        collapseIcon:SetPoint("LEFT", btn, "LEFT", 2, 0)
        collapseIcon:SetWidth(14)
        collapseIcon:SetTextColor(0.98, 0.91, 0.58)
        btn.collapseIcon = collapseIcon

        local nameText = btn:CreateFontString(nil, "OVERLAY")
        nameText:SetFont(style.face, panelSize(style.body))
        nameText:SetPoint("LEFT", btn, "LEFT", 18, 0)
        nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetHeight(20)
        btn.nameText = nameText
        local count = btn:CreateFontString(nil, "OVERLAY")
        count:SetFont(style.face, panelSize(style.dense))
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

    for i = 1, MAX_RECIPE_BUTTONS do
        local btn = CreateRecipeButton(listFrame)
        btn:SetHeight(20)
        if i == 1 then
            btn:SetPoint("TOPLEFT", collapseAllBtn, "BOTTOMLEFT", 0, -4)
        else
            btn:SetPoint("TOPLEFT", recipeButtons[i - 1], "BOTTOMLEFT", 0, -3)  -- V13 行间距 0→-3 适配大字
        end
        btn:SetPoint("RIGHT", listFrame, "RIGHT", -2, 0)  -- V21 listFrame 已收窄, 内边距 -2
        table.insert(recipeButtons, btn)
    end

    -- ============================================================
    -- 6. 右页 — 配方详情
    -- ============================================================
    local detailFrame = CreateFrame("Frame", nil, panel)
    detailFrame:SetPoint("TOPLEFT", rightColumn, "TOPLEFT", 20, -18)
    detailFrame:SetPoint("BOTTOMRIGHT", rightColumn, "BOTTOMRIGHT", -18, 48)
    detailFrame:SetFrameLevel(panel:GetFrameLevel() + 3)

    -- V5 detailFrame: 1.12 内置 SetBackdrop nineslice (替代 V4 textPanel + 自制 shadow)
    -- alpha 0.40 暗底, 让专业背景画局部透出, 同时为右侧内容提供凹陷容器边框
    -- V8.7 删除 detailFrame InsetFrame (右侧已有 rightColumn 单层 InsetFrame, 避免"框中框")

    -- 主产物图标 (retail OutputIcon 规格: 47×47 at TOPLEFT 28,-33)
    local detailIconBtn = CreateFrame("Button", nil, detailFrame)
    detailIconBtn:SetWidth(47)
    detailIconBtn:SetHeight(47)
    detailIconBtn:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 28, -33)

    local detailIcon = detailIconBtn:CreateTexture(nil, "BACKGROUND")
    detailIcon:SetAllPoints(detailIconBtn)
    detailIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- 数量底片在产物图标上方、品质框下方。单件与无产量信息的配方不显示。
    do
        local count = detailIconBtn:CreateFontString(nil, "OVERLAY")
        local size = panelSize(style.number)
        count:SetFont(style.face, size, "OUTLINE")
        count:SetPoint("BOTTOMRIGHT", detailIconBtn, "BOTTOMRIGHT", -3, 2)
        count:SetJustifyH("RIGHT")
        count:SetTextColor(1, 1, 1)
        local shade = detailIconBtn:CreateTexture(nil, "ARTWORK")
        shade:SetTexture(0, 0, 0, .82)
        shade:SetPoint("TOPLEFT", count, "TOPLEFT", -2, 0)
        shade:SetPoint("BOTTOMRIGHT", count, "BOTTOMRIGHT", 2, 0)
        count:Hide()
        shade:Hide()
        function detailIconBtn:ShowOutputCount(low, high)
            if not low or not high or (low <= 1 and high <= 1) then
                count:Hide()
                shade:Hide()
                return
            end
            local text = low == high and tostring(low) or (low .. "-" .. high)
            local width = self:GetWidth() - 7
            local fitted = style.Fit(text, width, style.face, size, "OUTLINE", 10)
            if low ~= high and fitted == 10 and DFUI.MeasureWidth(text, style.face, fitted, "OUTLINE") > width then
                text = low .. "-\n" .. high
            end
            count:SetFont(style.face, fitted, "OUTLINE")
            count:SetText(text)
            count:Show()
            shade:Show()
        end
    end

    -- 主图标边框 (retail Slot-Frame, 按产物品质动态切换 - 见 UpdateDetail)
    -- TGA 64×64 但实际边框内容在 (12,12)-(50,50)，用 TexCoord 裁掉外围透明 padding
    -- v5: 比 detailIconBtn 外扩 4px（每边），边框更粗 + 包图标外留间距
    local detailIconBorder = detailIconBtn:CreateTexture(nil, "OVERLAY")
    detailIconBorder:SetTexture(PROF_TEX .. "slot_blue.tga")
    detailIconBorder:SetTexCoord(12/64, 51/64, 12/64, 51/64)
    detailIconBorder:SetPoint("TOPLEFT",     detailIconBtn, "TOPLEFT",     -4,  4)
    detailIconBorder:SetPoint("BOTTOMRIGHT", detailIconBtn, "BOTTOMRIGHT",  4, -4)

    -- detailName (retail GameFontHighlightMed2 ≈ 14pt, LEFT icon RIGHT +14,+17)
    -- 加 OUTLINE 因为浮在专业背景画上 (无暗底)
    local detailName = detailFrame:CreateFontString(nil, "OVERLAY")
    detailName:SetFont(style.face, panelSize(style.section))
    detailName:SetPoint("LEFT", detailIconBtn, "RIGHT", 14, 0)  -- LEFT-LEFT 中线对齐图标中点（去手调 +17）
    detailName:SetWidth(440)
    detailName:SetHeight(24)
    detailName:SetJustifyH("LEFT")
    detailName:SetTextColor(1.00, 1.00, 1.00)  -- 对齐参考图：配方标题白字（原金 1.0,0.82,0）

    -- detail ☆ 收藏指示 (retail OutputText 旁的 favorite 标记)
    local detailFavStar = detailFrame:CreateTexture(nil, "OVERLAY")
    detailFavStar:SetTexture("Interface\\COMMON\\ReputationStar")
    detailFavStar:SetTexCoord(0, 0.25, 0, 0.5)
    detailFavStar:SetWidth(14); detailFavStar:SetHeight(14)
    detailFavStar:SetPoint("LEFT", detailName, "RIGHT", 4, 0)
    detailFavStar:SetVertexColor(1.0, 0.82, 0.0)
    detailFavStar:Hide()

    -- detailSubText (12pt OUTLINE, -5 间距)
    local detailSubText = detailFrame:CreateFontString(nil, "OVERLAY")
    detailSubText:SetFont(style.face, panelSize(style.secondary))
    detailSubText:SetPoint("TOPLEFT", detailName, "BOTTOMLEFT", 0, -8)
    detailSubText:SetWidth(400)
    detailSubText:SetJustifyH("LEFT")
    detailSubText:SetTextColor(1.00, 0.82, 0.00)  -- 对齐参考图：纯金（原暖金 0.98,0.91,0.58）

    -- detailCooldown / Require / Points: -3 间距统一, OUTLINE 保可读
    local detailCooldown = detailFrame:CreateFontString(nil, "OVERLAY")
    detailCooldown:SetFont(style.face, panelSize(style.dense), "OUTLINE")
    detailCooldown:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", LAYOUT.REAGENT_LABEL_X, LAYOUT.DETAIL_INFO_Y)  -- retail风:下沉图标下方左缘 x=28 对齐材料(锚 detailFrame)
    detailCooldown:SetWidth(400)
    detailCooldown:SetJustifyH("LEFT")  -- 关键:SetWidth(400)后默认 CENTER 会把短文本居中右移,破坏与材料左对齐
    detailCooldown:SetTextColor(1.00, 1.00, 1.00)  -- 默认基底白（CD 中由 L1393 红色覆盖作不可制作警示）

    local detailRequire = detailFrame:CreateFontString(nil, "OVERLAY")
    detailRequire:SetFont(style.face, panelSize(style.dense), "OUTLINE")
    detailRequire:SetPoint("TOPLEFT", detailCooldown, "BOTTOMLEFT", 0, -6)
    detailRequire:SetWidth(400)
    detailRequire:SetJustifyH("LEFT")  -- 同上:补左对齐,否则"需要:xxx"在 400px 框内居中
    detailRequire:SetTextColor(1.00, 1.00, 1.00)  -- 需要:xxx 白字

    -- 配方正文与列表文字按同一面板缩放折算。
    local detailDesc = detailFrame:CreateFontString(nil, "OVERLAY")
    detailDesc:SetFont(style.face, panelSize(style.body), "")
    DFUI.Typography.Shadow(detailDesc)
    detailDesc:SetPoint("TOPLEFT", detailRequire, "BOTTOMLEFT", 0, LAYOUT.DETAIL_LINE_GAP)  -- 跳过死字段 points
    detailDesc:SetWidth(LAYOUT.DETAIL_DESC_WIDTH)
    detailDesc:SetHeight(LAYOUT.DETAIL_DESC_MAXH)  -- 限高防长描述侵入固定材料区
    detailDesc:SetJustifyH("LEFT")
    detailDesc:SetJustifyV("TOP")
    local descHover = CreateFrame("Frame", nil, detailFrame)
    descHover:SetAllPoints(detailDesc)
    descHover:EnableMouse(true)
    descHover:Hide()
    detailDesc:SetTextColor(1.00, 1.00, 1.00)  -- 描述白字

    -- reagentLabel (retail Reagents container Label, OUTLINE 保浮在背景画上可读)
    local reagentLabel = detailFrame:CreateFontString(nil, "OVERLAY")
    reagentLabel:SetFont(style.face, panelSize(style.section))
    reagentLabel:SetText("材料")
    reagentLabel:SetTextColor(1.00, 0.82, 0.00)
    local reagentRule = detailFrame:CreateTexture(nil, "BACKGROUND")
    reagentRule:SetTexture("Interface\\Buttons\\WHITE8X8")
    reagentRule:SetPoint("LEFT", reagentLabel, "RIGHT", 10, 0)
    reagentRule:SetHeight(1)
    reagentRule:SetWidth(LAYOUT.DETAIL_DESC_WIDTH)
    reagentRule:SetGradientAlpha("HORIZONTAL", .83,.68,.39,.65, .83,.68,.39,0)

    -- 材料格工厂 (retail ProfessionsReagentSlotBaseTemplate: 180×50 容器 + 40×40 按钮)
    local function CreateReagentSlot(parent)
        local slot = CreateFrame("Frame", nil, parent)
        slot:SetWidth(LAYOUT.REAGENT_SLOT_W)
        slot:SetHeight(50)

        local iconFrame = CreateFrame("Button", nil, slot)
        iconFrame:SetWidth(40)   -- V14: 39→40 匹配 retail professions-slot-frame 真尺寸
        iconFrame:SetHeight(40)
        iconFrame:SetPoint("LEFT", slot, "LEFT", 0, 0)

        local icon = iconFrame:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(iconFrame)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        slot.icon = icon

        -- 独立 64×64 贴图中的金属边。初始用中性框，详情刷新时再按品质切换。
        local border = iconFrame:CreateTexture(nil, "OVERLAY")
        border:SetTexture(PROF_TEX .. "slot_neutral.tga")
        border:SetTexCoord(12/64, 51/64, 12/64, 51/64)
        border:SetPoint("TOPLEFT",     iconFrame, "TOPLEFT",     -4,  4)
        border:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT",  4, -4)
        slot.border = border

        -- nameText (retail LEFT x=46 from slot LEFT, i.e. iconFrame RIGHT +7, 无 OUTLINE)
        local nameText = slot:CreateFontString(nil, "OVERLAY")
        nameText:SetFont(style.face, panelSize(style.body))
        nameText:SetPoint("LEFT", iconFrame, "RIGHT", 7, 6)  -- LEFT 锚=文字中线对齐图标中点；+6 给下方 count 让位
        nameText:SetPoint("RIGHT", slot, "RIGHT", -5, 0)
        nameText:SetJustifyH("LEFT")
        slot.nameText = nameText

        -- countText (retail BOTTOMRIGHT 小字, 我们用 TOPLEFT 下方 -2 间距)
        local countText = slot:CreateFontString(nil, "OVERLAY")
        countText:SetFont(style.face, panelSize(style.number), "OUTLINE")
        countText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -4)
        slot.countText = countText
        local shortage = slot:CreateFontString(nil, "OVERLAY")
        shortage:SetFont(style.face, panelSize(style.secondary), "OUTLINE")
        shortage:SetTextColor(1, .61, .52)
        local shade = slot:CreateTexture(nil, "ARTWORK")
        shade:SetTexture(.22, .08, .05, .94)
        shade:SetPoint("TOPLEFT", shortage, "TOPLEFT", -3, 1)
        shade:SetPoint("BOTTOMRIGHT", shortage, "BOTTOMRIGHT", 3, -1)
        shortage:Hide()
        shade:Hide()
        slot.shortage, slot.shortageBg = shortage, shade

        -- 高亮与按钮扩展后的范围一致，放在父格底层，避免漂白品质框、数字和缺口。
        local hover = slot:CreateTexture(nil, "BACKGROUND")
        hover:SetTexture(TEX .. "character\\doll-hover.tga")
        hover:SetPoint("LEFT", slot, "LEFT", 0, 0)
        hover:SetWidth(LAYOUT.REAGENT_SLOT_W)
        hover:SetHeight(iconFrame:GetHeight())
        hover:SetBlendMode("ADD")
        hover:SetAlpha(.4)
        hover:Hide()
        iconFrame.materialHover = hover
        iconFrame:SetHitRectInsets(0, 40 - LAYOUT.REAGENT_SLOT_W, 0, 0)
        slot.iconFrame = iconFrame
        return slot
    end

    -- P1-D2 v4: 修正品质→边框映射（retail Professions 真实约定）
    -- 关键：slot_blue.tga 实际是 retail "rare(3) 蓝色"边框，不是 common 默认；slot_green 是 uncommon(2)
    -- 1.12 大部分材料是 common(1)，之前误映射到 slot_blue 导致全蓝
    local QUALITY_TGA = {
        common    = PROF_TEX .. "slot_neutral.tga",    -- common(0/1) 灰色 neutral
        uncommon  = PROF_TEX .. "slot_green.tga",      -- uncommon(2) 绿色
        rare      = PROF_TEX .. "slot_blue.tga",       -- rare(3) 蓝色（retail "blue" 的本意）
        epic      = PROF_TEX .. "slot_epic.tga",       -- epic(4) 紫色
        legendary = PROF_TEX .. "slot_legendary.tga",  -- legendary(5) 橙色
    }
    local function RarityToQuality(rarity)
        if rarity == 5 then return "legendary"
        elseif rarity == 4 then return "epic"
        elseif rarity == 3 then return "rare"
        elseif rarity == 2 then return "uncommon"
        else return "common" end  -- 0/1/nil → common (灰色)
    end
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
    for i = 1, MAX_REAGENTS do
        local slot = CreateReagentSlot(detailFrame)
        slot:Hide()
        -- P1-D2: 不再按 slot index 硬编码循环色 (与材料品质无关), 由 UpdateDetail 动态切换
        table.insert(reagentSlots, slot)
    end


    -- ============================================================
    -- 7. 底部操作区：复用公共红金按钮，保留各专业的操作和数量逻辑。
    -- ============================================================
    local createBtn = DFUI.CreateActionButton(panel, 160, "制作")
    createBtn:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -36, 16)  -- V9 锚 panel 底部固定位置 (不随 rightColumn 上移)

    local cancelBtn = DFUI.CreateActionButton(panel, 70, "取消")
    cancelBtn:SetPoint("RIGHT", createBtn, "LEFT", -10, 0)

    -- 训练点数显示（仅宠物训练模式，在取消按钮左侧）
    local trainingPointsText = panel:CreateFontString(nil, "OVERLAY")
    trainingPointsText:SetFont(style.face, panelSize(style.body))
    trainingPointsText:SetPoint("RIGHT", cancelBtn, "LEFT", -12, 0)
    trainingPointsText:SetTextColor(0.98, 0.91, 0.58)
    trainingPointsText:Hide()

    local createAllBtn = DFUI.CreateActionButton(panel, 80, "全部")
    createAllBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -10, 0)

    local incrementBtn = DFUI.CreateActionButton(panel, 20, "+")
    incrementBtn:SetPoint("RIGHT", createAllBtn, "LEFT", -12, 0)

    local inputBoxBg = CreateFrame("Frame", nil, panel)
    inputBoxBg:SetWidth(60)
    inputBoxBg:SetHeight(24)
    inputBoxBg:SetPoint("RIGHT", incrementBtn, "LEFT", -3, 0)
    inputBoxBg:SetFrameLevel(panel:GetFrameLevel() + 5)
    -- V5 数量输入框: 1.12 内置 SetBackdrop nineslice
    CreateInsetBackdrop(inputBoxBg, 0.85)

    local inputBox = CreateFrame("EditBox", nil, inputBoxBg)
    inputBox:SetPoint("TOPLEFT", inputBoxBg, "TOPLEFT", 4, -3)
    inputBox:SetPoint("BOTTOMRIGHT", inputBoxBg, "BOTTOMRIGHT", -4, 3)
    inputBox:SetAutoFocus(false)
    inputBox:SetFont("Fonts\\FRIZQT__.TTF", 15)
    inputBox:SetJustifyH("CENTER")
    inputBox:SetText("1")
    inputBox:SetTextColor(0.95, 0.90, 0.80)
    inputBox:SetNumeric(true)
    inputBox:SetFrameLevel(inputBoxBg:GetFrameLevel() + 1)
    inputBox:SetScript("OnEscapePressed", function() inputBox:ClearFocus() end)
    inputBox:SetScript("OnEnterPressed", function() inputBox:ClearFocus() end)

    local decrementBtn = DFUI.CreateActionButton(panel, 20, "-")
    decrementBtn:SetPoint("RIGHT", inputBoxBg, "LEFT", -3, 0)


    -- 搜索框 (Frame 容器承载 Backdrop + 裸 EditBox)
    local searchBg = CreateFrame("Frame", nil, panel)
    searchBg:SetWidth(156)
    searchBg:SetHeight(20)
    searchBg:SetPoint("TOPLEFT", leftColumn, "TOPLEFT", 10, -15)  -- V26 搬到顶部跟 checkbox 同行
    searchBg:SetFrameLevel(panel:GetFrameLevel() + 5)
    -- V5 搜索框: 1.12 内置 SetBackdrop nineslice
    local searchBox = CreateFrame("EditBox", nil, searchBg)
    searchBox:SetPoint("RIGHT", searchBg, "RIGHT", 0, 0)
    searchBox:SetWidth(151)  -- 左端盖向外延伸 5，控件总宽 156
    searchBox:SetHeight(20)
    searchBox:SetAutoFocus(false)
    searchBox:SetFrameLevel(searchBg:GetFrameLevel() + 1)
    local searchPlaceholder = DFUI.StylePanelSearch(searchBox, panelSize(style.body))
    searchPlaceholder:SetText("搜索配方...")

    -- 过滤器移到 leftColumn 顶部 (retail 风格, "过滤器" 区在列表上方)
    local matsCheckbox = CreateCheckbox(panel, "有材料", panelSize(style.body))
    matsCheckbox:SetPoint("LEFT", searchBg, "RIGHT", 12, 0)
    DFUI.tools.CheckboxArea(matsCheckbox,0,54,2)
    matsCheckbox:SetFrameLevel(panel:GetFrameLevel() + 5)
    matsCheckbox:SetChecked(false)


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
            title:SetText(DFUI.TruncateToWidth(caption, panel:GetWidth() - titleLayout.leftInset - 24, title))
        end
        rank = rank or 0
        maxRank = maxRank or 0
        rankBar:Show()
        rankBar:SetMinMaxValues(0, math.max(maxRank, 1))
        rankBar:SetValue(rank)
        if maxRank > 0 then
            local rankName = "初级"
            if maxRank >= 300 then rankName = "大师"
            elseif maxRank >= 225 then rankName = "专家"
            elseif maxRank >= 150 then rankName = "熟练"
            end
            rankText:SetText(rankName .. "  " .. rank .. " / " .. maxRank)
            rankBarBg:Show()
        else
            rankText:SetText("")
            rankBarBg:Hide()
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
            detailFrame:Hide()
            trainingPointsText:Hide()
        end
    end

    local recipes = {generation=0}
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
                    or (old.header and item.isExpanded ~= old.expanded) then return end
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

    local function ReadRows()
        local rows, seen = {}, {}
        local trade = currentMode == "tradeskill"
        local countFn, iconFn = GetNumCrafts, GetCraftIcon
        if trade then countFn, iconFn = GetNumTradeSkills, GetTradeSkillIcon end
        local n = countFn() or 0
        for i = 1, n do
            local name, kind, count, expanded, sub = ReadRecipe(i)
            if name and kind then
                local item = {index=i, name=name, skillType=kind, numAvail=count, isExpanded=expanded,
                    subName=sub, isHeader=kind=="header"}
                if not item.isHeader then
                    item.key = name .. "\001" .. sub
                    item.searchName = string.lower(name .. " " .. sub .. " " .. string.gsub(sub, "^Rank ", "等级 "))
                    if seen[item.key] then
                        seen[item.key].ambiguous = true
                        item.ambiguous = true
                    end
                    seen[item.key] = item
                    local ok, tex = pcall(iconFn, i)
                    if ok then item.icon = tex end
                    if item.icon and not warmDone[item.icon] then
                        table.insert(warmQueue, item.icon)
                        warmDone[item.icon] = true
                    end
                    if sub ~= "" then item.suffix = " (" .. string.gsub(sub, "^Rank ", "等级 ") .. ")" end
                    item.countText = item.numAvail and item.numAvail > 0 and ("[" .. item.numAvail .. "]") or ""
                    -- Layer A: 预计算难度 atlas key（仅 tradeskill 模式）
                    if currentMode == "tradeskill" then
                        if item.skillType == "optimal" then item.skillKey = "icon-skill-high"
                        elseif item.skillType == "medium" then item.skillKey = "icon-skill-medium"
                        elseif item.skillType == "easy" then item.skillKey = "icon-skill-low"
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
        local query = string.lower(searchBox:GetText() or "")
        local _, _, material = string.find(query, "^材料:%s*(.*)$")
        if not material then _, _, material = string.find(query, "^材料：%s*(.*)$") end
        if not material then _, _, material = string.find(query, "^mat:%s*(.*)$") end
        if material then query = material end
        local filtering = query ~= "" or filterHasMats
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
            elseif (not filterHasMats or (item.numAvail or 0) > 0)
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
        collapseAllText:SetText(anyCollapsed and "+" or "-")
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
        if not ok then return "|cffff4040制造条件不可用|r", true, nil, "制造条件不可用" end
        local text, missing, station, blockedHint, pendingHint
        for i = 1, arg.n, 2 do
            local name, met = arg[i], arg[i+1]
            if type(name) == "string" and name ~= "" then
                name = string.gsub(string.gsub(name, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
                name = string.gsub(name, "^%s*(.-)%s*$", "%1")
                local available = met and met ~= 0 and met ~= "0"
                local color = "|cff40ff40"
                local label = name
                -- 只有客户端明确缺失或本次提交被拒绝才拦截。地图只提供位置估算。
                if available and stations[name] then
                    station = name
                    if attempt and attempt.station == name and attempt.state == "rejected" then
                        available = false
                    elseif not (attempt and attempt.station == name and attempt.confirmed) then
                        color = "|cffffce73"
                        if NearStation(name) then
                            label = name .. "（附近）"
                        else
                            label = name .. "（待确认）"
                            pendingHint = pendingHint or ("请在" .. name .. "旁制作")
                        end
                    end
                end
                if not available then
                    missing, color = true, "|cffff4040"
                    blockedHint = blockedHint or ((stations[name] and "请靠近" or "需要") .. name)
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
        if UnitExists and not UnitExists("pet") then return "|cffff4040请先召唤宠物|r", true end
        local ok, name, _, kind, _, _, cost, level = pcall(GetCraftInfo, index)
        if not ok or not name or not kind then return "|cffff4040暂时无法读取学习条件|r", true end
        local needLevel, needPoints
        if level and level > 0 then needLevel = "宠物等级 "..level end
        if cost and cost > 0 then needPoints = cost.." 训练点" end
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
            if not valid or not name or not need or (have or 0) < need * count then return false end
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
    function recipes:ClearCast()
        self.cast = nil
        enableAction(cancelBtn, false)
    end

    function recipes:CastEvent(ev, name)
        local cast = self.cast
        if not cast or ev == "UI_ERROR_MESSAGE" then return end
        if ev == "SPELLCAST_START" then
            if name ~= cast.name or GetTime() > cast.deadline then return self:ClearCast() end
            cast.running = true
            enableAction(cancelBtn, true)
        elseif ev == "SPELLCAST_STOP" and cast.running and cast.left > 1 then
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
            if valid and name then table.insert(names, name) end
        end
        item.materialNames = string.lower(table.concat(names, "\n"))
        return item.materialNames
    end

    -- 节流期间列表可能已经重排。执行前和展示详情前都重新核对专业、配方、等级。
    function recipes:ReadLive()
        local target = self.target
        if not target or target.index ~= selectedIndex or target.ambiguous then return end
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
        local name, kind, available, _, sub = ReadRecipe(selectedIndex)
        if not kind or kind == "header" or name ~= target.name or sub ~= target.subName then return end
        local cooldownFn = GetCraftCooldown
        if trade then cooldownFn = GetTradeSkillCooldown end
        local cooldown
        if cooldownFn then
            local ok, cd = pcall(cooldownFn, selectedIndex)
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

        for i = 1, MAX_RECIPE_BUTTONS do
            local btn = recipeButtons[i]
            local item = recipeCache[scrollOffset + i]
            btn.recipe = item
            if item then
                btn.recipeIndex = item.index
                btn.recipeName = item.name
                btn.isHeader = item.isHeader
                btn.isExpanded = item.isExpanded
                if item.isHeader then
                    -- V26 +/- FontString (回退 V24 atlas, 文字稳定显示)
                    btn.collapseIcon:SetText(item.isExpanded and "-" or "+")
                    btn.collapseIcon:Show()
                    btn.recipeIcon:Hide()
                    btn.skillIcon:Hide()
                    btn.favStar:Hide()
                    -- B4 名称锚定 LEFT 18 (留出左侧 +/- 14px + 间距 4)；仅 layout mode 变化时重锚
                    if btn._lastLayoutMode ~= LMODE_HEADER then
                        btn.nameText:ClearAllPoints()
                        btn.nameText:SetPoint("LEFT", btn, "LEFT", 18, 0)
                        btn.nameText:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
                        btn._lastLayoutMode = LMODE_HEADER
                    end
                    btn.countText:Hide()
                    local hc = DIFFICULTY_COLORS.header
                    btn.nameText:SetTextColor(hc[1], hc[2], hc[3])
                    -- B3 字号仅变化时 SetFont
                    if btn._lastFontSize ~= 17 then
                        btn.nameText:SetFont(style.face, panelSize(style.section))
                        btn._lastFontSize = 17
                    end
                    -- V24 3-slice retail header 背景
                    btn.nameText:SetText(DFUI.TruncateToWidth(item.name, 209, btn.nameText))
                    btn.headerLeft:Show()
                    btn.headerMid:Show()
                    btn.headerRight:Show()
                else
                    -- 配方行: 产物图标 + 名称（Render 仅读 Rebuild 预计算字段，不再拼字符串/查表/跨 C 边界）
                    btn.collapseIcon:Hide()
                    btn.headerLeft:Hide()
                    btn.headerMid:Hide()
                    btn.headerRight:Hide()
                    local texture = item.icon or DEFAULT_ICON  -- A: 预取自 RebuildRecipeData；nil 兜底问号
                    local skillKey = item.skillKey  -- A: 难度 atlas key，预计算自 RebuildRecipeData
                    -- B2 难度图标: 仅 skillKey 变化时 ApplyAtlas (同 key 纹理/尺寸不变)
                    if skillKey then
                        if btn._lastSkillKey ~= skillKey then
                            ApplyAtlas(btn.skillIcon, skillKey, false)
                            btn.skillIcon:SetWidth(13); btn.skillIcon:SetHeight(15)
                            btn._lastSkillKey = skillKey
                        end
                        btn.skillIcon:Show()
                    else
                        btn.skillIcon:Hide()
                    end
                    -- B1 产物图标: 仅纹理路径变化时 SetTexture (消除重复纹理绑定)
                    if texture then
                        if btn._lastIcon ~= texture then
                            btn.recipeIcon:SetTexture(texture)
                            btn._lastIcon = texture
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
                        btn.nameText:SetFont(style.face, panelSize(style.body))
                        btn._lastFontSize = 16
                    end
                    -- 232 wide row. Reserve the count before fitting the name.
                    if not item.shortName then
                        local start = skillKey and 39 or 26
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
                -- B 缓存失效: 空槽复位，避免下次复用此按钮时脏值跳过必要的 SetTexture/ApplyAtlas/锚定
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
    recipes.expand = DFUI.CreateActionButton(rightColumn, 104, "展开全部", function()
        recipes:ChangeCategories(true)
    end)
    recipes.expand:SetPoint("TOP", recipes.notice, "BOTTOM", -56, -8)
    recipes.expand:Hide()

    recipes.reset = DFUI.CreateActionButton(rightColumn, 104, "清除筛选", function()
        filterHasMats = false
        matsCheckbox:SetChecked(false)
        recipes.opening = true
        searchBox:SetText("")
        recipes.opening = nil
        searchBox:ClearFocus()
        searchPlaceholder:Show()
        scrollOffset, recipes.filterChanged = 0, true
        UpdateRecipeList(true)
    end)
    recipes.reset:Hide()

    function recipes:ShowNoMatch()
        self.reset:ClearAllPoints()
        self.reset:SetPoint("TOP", self.notice, "BOTTOM", self.anyCollapsed and 56 or 0, -8)
        if self.anyCollapsed then
            self.notice:Display("已展开的分类中没有匹配配方", "展开全部分类，保留搜索词和筛选条件。")
            self.expand:Show()
        else
            local detail = "清除筛选会清空搜索词。"
            if filterHasMats then
                detail = searchBox:GetText() == "" and "清除筛选会取消“有材料”。" or "清除筛选会清空搜索词、取消“有材料”。"
            end
            self.notice:Display("没有符合条件的配方", detail)
        end
        self.reset:Show()
    end

    -- 折叠分类的配方不在原生快照内。只在用户点击时展开，避免 UPDATE 递归。
    function recipes:UpdateCategories()
        if not self.hasHeaders then collapseAllBtn:Hide(); return end
        local label = self.anyCollapsed and "展开全部" or "折叠全部"
        if self.matches then label = label .. "  ·  " .. self.matches .. " 项匹配" end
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

    -- A separate scope keeps UpdateDetail under Lua 5.0's 32 upvalue limit.
    function recipes:LayoutInfo(numReagents)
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
        Place(detailDesc, math.min(LAYOUT.DETAIL_DESC_MAXH, y - LAYOUT.REAGENT_LABEL_Y - 8))
        local text = detailDesc:GetText()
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
            if detailDesc:IsShown() or multiple then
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
        local track = DFUI.CreateActionButton(detailFrame, 114, "追踪材料")
        track:SetPoint("BOTTOMLEFT", rightColumn, "BOTTOMLEFT", 42, 13)
        local tip = detailFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tip:SetJustifyH("LEFT")
        function recipes:UpdateFooter()
            if not inputBox.hasTarget or self:IsTraining() then tip:Hide(); return end
            tip:ClearAllPoints()
            if reagentSlots[1].need then
                tip:SetPoint("LEFT", track, "RIGHT", 10, 0)
            else
                tip:SetPoint("LEFT", rightColumn, "BOTTOMLEFT", 42, 13 + track:GetHeight()/2)
            end
            local reason = inputBox:ActionReason()
            if reason then tip:SetTextColor(1,.68,.53)
            elseif self.conditionHint then tip:SetTextColor(1,.81,.45)
            else tip:SetTextColor(1,1,1) end
            tip:SetText(DFUI.TruncateToWidth(reason or self.conditionHint or "右键配方可收藏", 390, tip))
            tip:Show()
        end
        local tracker
        local function itemID(link)
            if not link then return end
            local _, _, id = string.find(link, "item:(%d+)")
            return id
        end
        local function createTracker()
            local box = DFUI.CreateRetailInset(UIParent, {})
            box:ClearAllPoints()
            box:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -58, -180)
            box:SetWidth(350)
            DFUI.SetWindowLayer(box, "RecipeTracker")
            box:EnableMouse(true)
            box:SetMovable(true)
            box:SetClampedToScreen(true)
            DFUI.SetPanelDrag(box)
            box.bg:SetVertexColor(0.22, 0.19, 0.17)
            box.entries, box.lines, box.buttons = {}, {}, {}
            box.first, box.offset = 0, 0
            local visible, capacity = 4, 8
            local function label(parent, size, x, y, color)
                local text = parent:CreateFontString(nil, "OVERLAY")
                text:SetFont(style.face,size,"")
                style.Shadow(text)
                text:SetTextColor(unpack(color or style.white))
                if x then text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y) end
                return text
            end
            box.title = label(box,style.section,12,12,style.gold)
            box.status = label(box,style.secondary,12,37,style.hint)
            local materials = CreateFrame("Frame", nil, box)
            materials:SetWidth(350)
            local heading = label(materials,style.section,12,0,style.gold)
            local rule = materials:CreateTexture(nil,"ARTWORK")
            rule:SetTexture(.7,.58,.36,.45)
            rule:SetPoint("TOPLEFT",materials,"TOPLEFT",12,-18)
            rule:SetWidth(326)
            rule:SetHeight(1)
            local function scrollMaterials()
                box.offset = box.offset - arg1
                box:Render()
            end
            local function showName()
                DFUI.tools.ShowPanelTip(this,"ANCHOR_RIGHT",this.fullName)
            end
            for i = 1, capacity do
                local line = label(materials,style.body,12,22*i)
                line.status = label(materials,style.secondary)
                line.status:SetPoint("RIGHT",materials,"TOPRIGHT",-12,-22*i-7)
                line.status:SetHeight(17)
                line.status:SetJustifyH("CENTER")
                line.statusBg = materials:CreateTexture(nil,"ARTWORK")
                line.statusBg:SetAllPoints(line.status)
                line.count = label(materials,style.number)
                line.count:SetPoint("RIGHT",line.status,"LEFT",-12,0)
                local hit = CreateFrame("Frame",nil,materials)
                hit:SetPoint("TOPLEFT",materials,"TOPLEFT",12,-22*i)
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
                        local key = id and ("id:"..id) or ("name:"..part.name)
                        local item = merged[key]
                        if not item then
                            item = {name=part.name, need=0, have=part.have, id=id}
                            if id == false then item.unknown = true
                            elseif self.totals then item.have = self.totals[key] or 0 end
                            merged[key] = item
                            table.insert(self.items, item)
                        end
                        item.need = item.need + part.need*entry.amount
                    end
                end
            end
            function box:Render()
                local n, m = table.getn(self.entries), table.getn(self.items)
                self.first = math.max(0,math.min(self.first,n-visible))
                self.offset = math.max(0,math.min(self.offset,m-capacity))
                local r, h = math.min(n,visible), math.min(m,capacity)
                self.title:SetText("追踪配方  "..(self.first+1).."-"..(self.first+r).."/"..n..(n>visible and "  滚轮翻阅" or ""))
                self.status:SetText(self.message or "点击配方定位，Shift 加减 10 次")
                for i, row in ipairs(self.buttons) do
                    local entry = self.entries[self.first+i]
                    local changed = row.entry ~= entry
                    row.entry = entry
                    if changed and GameTooltip:IsOwned(row.title) then
                        if entry then row:ShowTip() else GameTooltip:Hide() end
                    end
                    if entry then
                        row.text:SetText(DFUI.TruncateToWidth(entry.name,196,row.text))
                        local amount = tostring(entry.amount)
                        row.count:SetFont(style.face,style.Fit(amount,38,style.face,style.number,"",10),"")
                        row.count:SetText(amount)
                        row:Show()
                    else row:Hide() end
                end
                materials:ClearAllPoints()
                materials:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -64-r*27)
                materials:SetHeight(22*(h+1))
                self:SetHeight(97+r*27+h*22)
                heading:SetText("合计材料  "..(self.offset+1).."-"..(self.offset+h).."/"..m..(m>capacity and "  滚轮翻阅" or ""))
                -- Size both columns against the whole page before shortening any names.
                local statusWidth, countWidth = 47, 0
                for i, line in ipairs(self.lines) do
                    local item = self.items[self.offset+i]
                    if item then
                        local count = (item.unknown and "?" or item.have).."/"..item.need
                        local status
                        if item.unknown then
                            status = "库存待确认"
                            line.status:SetTextColor(.93,.83,.65)
                            line.statusBg:SetTexture(.22,.17,.09,.94)
                        elseif item.need > item.have then
                            status = "缺 "..(item.need-item.have)
                            line.status:SetTextColor(1,.61,.52)
                            line.statusBg:SetTexture(.27,.08,.06,.94)
                        else
                            status = "足够"
                            line.status:SetTextColor(.6,.9,.65)
                            line.statusBg:SetTexture(.06,.19,.11,.94)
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
                    end
                end
                local nameWidth = math.min(168,326-statusWidth-countWidth-12-8)
                for i, line in ipairs(self.lines) do
                    local item, hit = self.items[self.offset+i], line.nameHit
                    line.status:SetWidth(statusWidth)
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
                box.totals = nil
                if GetContainerNumSlots and GetContainerItemLink and GetContainerItemInfo then
                    local totals = {}
                    local function add(key,count) totals[key] = (totals[key] or 0) + (count or 1) end
                    for bag = 0, 4 do
                        for slot = 1, (GetContainerNumSlots(bag) or 0) do
                            local link = GetContainerItemLink(bag, slot)
                            if link then
                                local id = itemID(link)
                                local _, _, name = string.find(link, "%[(.-)%]")
                                local _, count = GetContainerItemInfo(bag, slot)
                                if id then add("id:"..id,count) end
                                if name then add("name:"..name,count) end
                            end
                        end
                    end
                    box.totals = totals
                end
                box:Merge()
                box:Render()
            end
            box:SetScript("OnEvent", function() box:SetScript("OnUpdate", recount) end)
            local timer = CreateFrame("Frame",nil,box)
            function box:Notice(message)
                self.message = message
                self:Render()
                if recipes.jump then timer:Show() else timer:Hide() end
            end
            timer:Hide()
            timer:SetScript("OnUpdate",function()
                if not recipes.jump then timer:Hide()
                elseif GetTime() > recipes.jump.deadline then
                    recipes.jump = nil
                    box:Notice("定位超时，请重新点击配方")
                end
            end)
            function box:Clear()
                recipes.jump = nil
                self:UnregisterEvent("BAG_UPDATE")
                self:SetScript("OnUpdate",nil)
                self.entries, self.items, self.totals, self.message = {}, nil, nil, nil
                for _, row in ipairs(self.buttons) do row.entry = nil end
                self:Hide()
                recipes:RefreshTrack()
            end
            function box:Find()
                for i, entry in ipairs(self.entries) do
                    if entry.profession == activeProfName and entry.mode == currentMode
                        and recipes.target and entry.key == recipes.target.key then return i end
                end
            end
            function box:Pin(entry)
                local index = self:Find()
                if index then self.entries[index] = entry
                else
                    table.insert(self.entries,entry)
                    index = table.getn(self.entries)
                end
                self.first, self.offset, self.message = index-1, 0, nil
                recipes.jump = nil
                recount()
                self:RegisterEvent("BAG_UPDATE")
                self:Show()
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
                local row = CreateFrame("Frame", nil, box)
                row:SetWidth(326)
                row:SetHeight(24)
                row:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -54-(i-1)*27)
                local title = CreateFrame("Button", nil, row)
                title:SetWidth(196)
                title:SetHeight(24)
                title:SetPoint("LEFT",row,"LEFT",0,0)
                row.title = title
                row.text = label(title,style.body,0,5)
                row.count = label(row,style.number)
                row.count:SetPoint("CENTER",row,"TOPLEFT",245,-12)
                function row:ShowTip()
                    if not row.entry then return end
                    DFUI.tools.ShowPanelTip(title,"ANCHOR_RIGHT",row.entry.name,row.entry.profession,"点击定位配方")
                end
                title:SetScript("OnEnter",function() row:ShowTip() end)
                title:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
                title:SetScript("OnHide",DFUI.tools.LeavePanelTip)
                local function guard(button, action)
                    local down, held = button:GetScript("OnMouseDown")
                    button:SetScript("OnMouseDown",function()
                        held = row.entry
                        if down then down() end
                    end)
                    button:SetScript("OnClick",function()
                        local old = held
                        held = nil
                        if row.entry and (not old or old == row.entry) then action(row.entry) end
                    end)
                end
                guard(title,function(entry) recipes:LocateTracked(entry,box) end)
                local function control(text,x,delta)
                    local button = DFUI.CreateActionButton(row,24,text,nil,22)
                    button:SetPoint("LEFT",row,"LEFT",x,0)
                    guard(button,function(entry)
                        if delta then
                            entry.amount = math.max(1, math.min(math.max(9999,entry.amount),entry.amount + delta*(IsShiftKeyDown() and 10 or 1)))
                        else
                            table.remove(box.entries,box.first+i)
                            recipes.jump = nil
                            if not box.entries[1] then box:Clear(); return end
                            recipes:RefreshTrack()
                        end
                        box.message = nil
                        box:Merge()
                        box:Render()
                    end)
                    return button
                end
                row.down = control("-",200,-1)
                row.up = control("+",266,1)
                row.remove = control("×",302)
                box.buttons[i] = row
            end
            for i = 1, visible do makeRow(i) end
            local cancel = DFUI.CreateActionButton(box, 96, "取消追踪", function() box:Clear() end)
            cancel:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -7)
            return box
        end
        function recipes:RefreshTrack()
            if not reagentSlots[1].need then track:Hide(); return end
            local pinned = tracker and tracker:Find()
            track:SetLabel(pinned and "更新追踪" or "追踪材料")
            track:Show()
        end
        track:SetScript("OnClick", function()
            if panel.pendingUpdate then
                local original = recipes.target
                recipes:FlushUpdate()
                if not original or not recipes.target or original.key ~= recipes.target.key then return end
            end
            local name = recipes:ReadLive()
            if not name or not reagentSlots[1].need then return end
            local items = {}
            local info, link, num = GetCraftReagentInfo, GetCraftReagentItemLink, GetCraftNumReagents
            if currentMode == "tradeskill" then
                info, link, num = GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink, GetTradeSkillNumReagents
            end
            local valid, count = pcall(num, selectedIndex)
            if not valid or type(count) ~= "number" or count < 1 or count > MAX_REAGENTS then
                UpdateDetail()
                return
            end
            for i = 1, count do
                local slot = reagentSlots[i]
                if not slot.need then UpdateDetail(); return end
                local ok, material, _, need, have = pcall(info, selectedIndex, i)
                if not ok or not material or material ~= slot.iconFrame.reagentName or not need then
                    UpdateDetail()
                    return
                end
                local linked, value = pcall(link, selectedIndex, i)
                table.insert(items, {name=material, id=linked and itemID(value), need=need, have=have or 0})
            end
            if not tracker then tracker = createTracker() end
            tracker:Pin({parts=items, profession=activeProfName, mode=currentMode, key=recipes.target.key,
                amount=currentMode == "tradeskill" and inputBox:ClampCount() or 1,
                name=name .. (recipes.target.suffix or "")})
            recipes:RefreshTrack()
        end)
        recipes:GuardPress(track)
    end

    -- Disabled buttons may not receive mouse events on 1.12. A child frame
    -- owns the explanation only while its button is disabled.
    do
        -- 底部只显示当前数量的首要原因。悬停时沿用同一组条件，附上对应按钮的完整缺口。
        function inputBox:ActionReason(tooltip, bulk)
            if not self.hasTarget then
                if tooltip then tooltip:AddLine("请先选择有效配方。", 1, .82, 0) end
                return
            end
            local reason
            if not bulk and self.shortages and self.shortages > 0 then
                reason = "还缺 " .. self.shortages .. " 种材料"
            end
            if recipes.cooldownHint then
                if tooltip then tooltip:AddLine(detailCooldown:GetText(), 1, .6, .3) end
                reason = reason or recipes.cooldownHint
            end
            if recipes.target and recipes.target.skillType == "used" then
                if tooltip then tooltip:AddLine("已学习此技能", 1, .82, 0) end
                reason = reason or "已学习此技能"
            end
            if recipes.missing then
                if tooltip then tooltip:AddLine(detailRequire:GetText(), 1, 1, 1, 1) end
                reason = reason or recipes.conditionHint or "制作条件未满足"
            end
            if tooltip then
                local count = bulk and math.max(1,self.available) or self.previewCount or 1
                for _, slot in ipairs(reagentSlots) do
                    if slot.need and slot.have < slot.need*count then
                        tooltip:AddLine((slot.iconFrame.reagentName or "材料") .. " · 缺 " ..
                            (slot.need*count-slot.have), 1, .4, .4)
                        reason = reason or "材料不足"
                    end
                end
            end
            if not reason and (tooltip or not self.ready) then
                reason = "可制作数量不足或材料信息不全，请核对所需材料。"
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
                GameTooltip:SetText(bulk and "暂时无法全部制作" or "暂时无法操作")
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
            createAllBtn:SetLabel("全部 (" .. quantity .. ")", size)
        end
    end

    -- 数量和缺口都保留完整数字。过宽时把缺口放到名称行末尾，避免挤进下一格。
    local function ShowReagentCount(slot, total)
        local width = LAYOUT.REAGENT_SLOT_W - 52
        local count = slot.have .. "/" .. total
        slot.countText:SetText(count)
        local nameWidth = width
        if slot.have < total then
            local gap = "缺 " .. (total - slot.have)
            local reserved = DFUI.MeasureWidth(gap, slot.shortage) + 12
            slot.shortage:ClearAllPoints()
            if DFUI.MeasureWidth(count, slot.countText) + reserved > width then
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
        for _, slot in ipairs(reagentSlots) do
            if slot.need then
                if slot.have < slot.need * (self.available or 0) then enoughAll = false end
                local total = slot.need * amount
                if slot.have < total then shortages = shortages + 1 end
                ShowReagentCount(slot, total)
            end
        end
        self.shortages = shortages
        if currentMode == "tradeskill" and self.ready then
            enableAction(createBtn, shortages == 0)
            enableAction(createAllBtn, enoughAll)
        end
        self:UpdateHints()
    end
    inputBox:SetScript("OnTextChanged", function() inputBox:UpdateTotals() end)
    recipes.progress = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    recipes.progress:SetPoint("RIGHT", decrementBtn, "LEFT", -10, 0)
    recipes.progress:Hide()

    function recipes:UpdateActions()
        if currentMode == "tradeskill" then
            createAllBtn:Show(); inputBoxBg:Show(); decrementBtn:Show(); incrementBtn:Show(); matsCheckbox:Show()
        else
            createAllBtn:Hide(); inputBoxBg:Hide(); decrementBtn:Hide(); incrementBtn:Hide(); matsCheckbox:Hide()
        end
        local training = self:IsTraining()
        createBtn:SetLabel(training and "学习" or "制作")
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
                recipes.notice:Display("原配方已不在列表中", "请从左侧重新选择配方。")
            end
            return
        end

        local name, skillType, numAvail, cooldown = recipes:ReadLive()
        if not name then
            inputBox:RefreshRecipe(nil)
            if recipes.hovered and not recipes.hovered.isRecipeRow then recipes:LeaveTip(recipes.hovered) end
            recipes.notice:Display(recipes.target and recipes.target.ambiguous
                and "存在同名同等级配方，无法确认制作目标。" or "配方信息已变化，请重新选择。")
            return
        end
        detailFrame:Show()
        local texture = recipes.target.icon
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

        detailIcon:SetTexture(texture or DEFAULT_ICON)
        local subName = recipes.target.subName
        detailName:SetText(DFUI.TruncateToWidth(subName ~= "" and (name .. " (" .. subName .. ")") or name, 440, detailName))
        detailSubText:SetText(""); detailSubText:Hide()

        -- v5: 主产物图标边框按产物品质动态切换（与 reagent slot 同套 QUALITY_TGA）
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
            local outputRarity
            if outputLink then
                local _, _, colorHex = string.find(outputLink, "|cff(%x%x%x%x%x%x)")
                if colorHex then outputRarity = LINK_COLOR_TO_RARITY[string.lower(colorHex)] end
            end
            if not outputRarity then
                local _, _, _, q = pcall(GetItemInfo, outputLink or name)
                outputRarity = q
            end
            local outputTga = QUALITY_TGA[RarityToQuality(outputRarity)]
            if outputTga then
                detailIconBorder:SetTexture(outputTga)
                detailIconBorder:SetTexCoord(12/64, 51/64, 12/64, 51/64)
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

        -- Count 徽章 (retail OutputIcon Count)
        local minMade, maxMade
        if currentMode == "tradeskill" and GetTradeSkillNumMade then
            local nmOk, mn, mx = pcall(GetTradeSkillNumMade, selectedIndex)
            if nmOk then minMade, maxMade = mn, mx end
        end
        detailIconBtn:ShowOutputCount(minMade, maxMade)

        -- 冷却
        if cooldown and cooldown > 0 then
            local seconds = math.ceil(cooldown)
            local h = math.floor(seconds / 3600)
            local m = math.floor(math.mod(seconds, 3600) / 60)
            local text = h > 0 and (h .. "h " .. m .. "m") or (m > 0 and (m .. "m") or (seconds .. "s"))
            detailCooldown:SetText("冷却: " .. text)
            recipes.cooldownHint = "冷却中 · " .. (seconds < 60 and (seconds .. " 秒") or text)
            recipes.nextCooldown = GetTime() + math.min(cooldown, seconds > 60 and 30 or 1)
            detailCooldown:SetTextColor(1, 0.1, 0.1)  -- 仅 CD 中才显示=当前不可制作, 红色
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
            detailRequire:SetText("需要: " .. toolStr)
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

        for i = 1, MAX_REAGENTS do
            local slot = reagentSlots[i]
            slot.need, slot.have = nil, nil
            slot.iconFrame.reagentIndex, slot.iconFrame.reagentName = nil, nil
            if i <= numReagents then
                local fn = GetCraftReagentInfo
                if currentMode == "tradeskill" then fn = GetTradeSkillReagentInfo end
                local valid, rName, rTex, rCount, pCount = pcall(fn, selectedIndex, i)
                if valid and rName and rCount then
                    slot.icon:SetTexture(rTex or DEFAULT_ICON)
                    pCount = pCount or 0
                    slot.need, slot.have = rCount, pCount
                    local enough = pCount >= rCount
                    if not enough then blocked = true end
                    slot.nameText:SetTextColor(1, .98, .92)
                    slot.countText:SetTextColor(.91, .89, .84)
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
                        local rarity
                        if itemLink then
                            local _, _, colorHex = string.find(itemLink, "|cff(%x%x%x%x%x%x)")
                            if colorHex then rarity = LINK_COLOR_TO_RARITY[string.lower(colorHex)] end
                        end
                        if not rarity then
                            local _, _, _, q = pcall(GetItemInfo, itemLink or rName)
                            rarity = q
                        end
                        local tga = QUALITY_TGA[RarityToQuality(rarity)]
                        if tga then
                            slot.border:SetTexture(tga)
                            slot.border:SetTexCoord(12/64, 51/64, 12/64, 51/64)
                        end
                    end
                    slot.iconFrame.reagentIndex, slot.iconFrame.reagentName = i, rName
                    slot:ClearAllPoints()
                    -- retail 网格: 3 列 × 3 行 (适配 detailFrame 612 宽)，列距/行距均衡见 LAYOUT
                    local col = math.mod(i - 1, 3)
                    local row = math.floor((i - 1) / 3)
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
                trainingPointsText:SetText("训练点: " .. (total - (spent or 0)))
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
            GameTooltip:AddLine("Shift 点击查找制作此材料的配方，聊天框打开时插入链接。", 1, 0.82, 0, 1)
        elseif row and widget.recipe and not widget.isHeader and currentMode == "tradeskill" then
            local difficulty = self.difficultyText[widget.recipe.skillType]
            if difficulty then GameTooltip:AddLine(difficulty, 1, 0.82, 0, 1) end
        end
        GameTooltip:Show()
    end
    recipes.difficultyText = {
        optimal="橙色 · 提升技能的机会最高", medium="黄色 · 有机会提升技能",
        easy="绿色 · 提升技能的机会较低", trivial="灰色 · 不再提升技能",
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
    for _, btn in ipairs(recipeButtons) do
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
                    local current = this.recipe
                    ToggleFavorite(current)
                    current.isFav = IsFavorite(current)
                    RenderRecipeButtons()
                    if recipes.target == current then UpdateDetail() end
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

    for _, slot in ipairs(reagentSlots) do
        BindTip(slot.iconFrame)
        slot.iconFrame:SetScript("OnClick", ItemShortcut)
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
    searchBox:SetScript("OnEnter", function()
        DFUI.tools.ShowPanelTip(this, "ANCHOR_RIGHT", "搜索配方或等级",
            "按材料搜索可输入“材料：秘银矿石”或“mat:Mithril”。")
    end)
    searchBox:SetScript("OnLeave", DFUI.tools.LeavePanelTip)
    searchBox:SetScript("OnHide", DFUI.tools.LeavePanelTip)

    -- 有材料过滤
    matsCheckbox:SetScript("OnClick", function()
        scrollOffset = 0
        filterHasMats = not filterHasMats
        matsCheckbox:SetChecked(filterHasMats)
        recipes.filterChanged = true
        UpdateRecipeList(true)
    end)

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
            if tab.SetLabel then tab:SetLabel(text) else tab.Text:SetText(text) end
            tab:ClearAllPoints()
            local n = table.getn(panel.Tabs)
            if n == 0 then tab:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 8, -30)
            else tab:SetPoint("BOTTOMLEFT", panel.Tabs[n], "BOTTOMRIGHT", spacing or 4, 0) end
            tab:Show()
            table.insert(panel.Tabs, tab)
        else
            -- onClick 传 nil：工厂的 OnClick 随后被本函数统一覆盖，两条路径行为一致
            tab = panel:AddTab(text, nil, tabWidth, spacing)
            tabPool[tabPoolSize] = tab
            tab:SetScript("OnClick", function()
                if panel.selectedTab == this then return end
                PlaySound("igCharacterInfoTab")
                if this.dfOnClick then this.dfOnClick(this) end
            end)
            DFUI.GuardPanelPress(tab,function(b) return b.profName,b.spellIndex end)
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

    -- 已知能打开专业面板的法术名（中英文）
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

    -- Keep the client spell name as the tab and favorite key.
    local aliases = {
        ["First Aid"] = {"응급치료", "Secourisme", "Erste Hilfe", "Первая помощь", "Primeros Auxilios", "Primeros auxilios", "Premiers soins"},
        ["Alchemy"] = {"연금술", "Alchimie", "Алхимия", "Alquimia", "Alchemie", "鍊金術", "煉金術"},
        ["Blacksmithing"] = {"대장기술", "Forge", "Schmiedekunst", "Кузнечное дело", "Herrería", "鍛造"},
        ["Enchanting"] = {"마법부여", "Enchantement", "Verzauberkunst", "Наложение чар", "Encantamiento"},
        ["Engineering"] = {"기계공학", "Ingénierie", "Ingenieurskunst", "Инженерное дело", "Ingeniería", "工程學"},
        ["Jewelcrafting"] = {"珠宝", "보석세공", "Joaillerie", "Juwelenschleifen", "Ювелирное дело", "Joyería"},
        ["Leatherworking"] = {"가죽 세공", "Travail du cuir", "Lederverarbeitung", "Кожевничество", "Peletería", "製皮"},
        ["Mining"] = {"채광", "Minage", "Bergbau", "Горное дело", "Minería", "採礦"},
        ["Tailoring"] = {"재봉술", "Couture", "Schneiderei", "Портняжное дело", "Sastrería", "裁縫"},
        ["Beast Training"] = {"宠物训练", "野兽训练", "宠物技能", "동물 훈련", "Dressage des bêtes", "Bestienausbildung", "Воспитание питомца", "Adiestramiento de Bestias"},
        ["Cooking"] = {"요리", "Cuisine", "Kochkunst", "Кулинария", "Cocina", "烹飪"},
    }
    for canonical,names in pairs(aliases) do
        for _,name in ipairs(names) do
            if PROF_BG_KEY[canonical] then PROF_BG_KEY[name]=PROF_BG_KEY[canonical] end
            if PROFESSION_SPELLS[canonical] then PROFESSION_SPELLS[name]=true end
            if CRAFT_CAPABLE[canonical] then CRAFT_CAPABLE[name]=true end
        end
    end
    for line,spell in pairs(PROF_API_TO_SPELL) do
        if PROF_BG_KEY[line]=="mining" then
            PROF_BG_KEY[spell]="mining"
            PROFESSION_SPELLS[spell]=true
        end
    end
    PROF_BG_KEY["Fundiendo"]="mining"
    PROFESSION_SPELLS["Fundiendo"]=true

    -- Custom profession spells may live outside the General tab.
    local function ScanSpellbookForProfessions()
        knownProfessions = {}
        local seen = {}
        for tab = 1, (GetNumSpellTabs() or 0) do
            local _, _, offset, count = GetSpellTabInfo(tab)
            if offset and count then
                for si = offset + 1, offset + count do
                    local name = GetSpellName(si, BOOKTYPE_SPELL)
                    if name and PROFESSION_SPELLS[name] and not seen[name] then
                        if name=="Fundiendo" or name=="Fundición" then PROF_API_TO_SPELL["Minería"]=name end
                        seen[name] = true
                        table.insert(knownProfessions, {
                            name = name, spellIndex = si, texture = GetSpellTexture(si, BOOKTYPE_SPELL),
                        })
                    end
                end
            end
        end
    end

    local RefreshProfessionTabs
    local function CreateProfessionTabs()
        ReleaseAllTabs()
        local currentName
        if currentMode == "tradeskill" then currentName = GetTradeSkillLine()
        elseif currentMode == "craft" then currentName = GetCraftName and GetCraftName() or nil end
        currentName = PROF_API_TO_SPELL[currentName] or currentName

        local matched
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
                if not index or GetSpellName(index, BOOKTYPE_SPELL) ~= self.profName then
                    RefreshProfessionTabs()
                    return
                end
                if recipes.jump then
                    local box = recipes.jump.box
                    recipes.jump = nil
                    box:Notice(nil)
                end
                recipes.switchUntil = GetTime() + 0.5
                CastSpell(index, BOOKTYPE_SPELL)
            end, nil, (i == 1 and 2 or 4))
            tab.profName = captured.name
            tab.spellIndex = captured.spellIndex
            if currentName and prof.name == currentName then
                matched = tab
                activeTab = tab
            end
        end
        -- 建完再统一排他选中（matched 可为 nil = 全灭）：
        -- 循环里逐个 SetSelected(true) 会与工厂自动选中的第 1 个 tab 叠加成双高亮
        SelectTabExclusive(matched)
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
        ScanSpellbookForProfessions()   -- 内部整表重建，prev 仍持有旧表
        -- 法术书数据没就绪（GetSpellTabInfo(1) 返回 nil）时扫描结果为空，
        -- 不能拿它去重建 tab —— 会把已建好的专业 tab 全洗掉
        if table.getn(knownProfessions) == 0 and table.getn(prev) > 0 then
            knownProfessions = prev
            return
        end

        if table.getn(panel.Tabs) > 0 and ProfListKey() == oldKey then
            for _, t in ipairs(panel.Tabs) do
                for _, p in ipairs(knownProfessions) do
                    if p.name == t.profName then t.spellIndex = p.spellIndex end
                end
            end
            return
        end

        local activeName = activeTab         and activeTab.profName
        local selName    = panel.selectedTab and panel.selectedTab.profName
        CreateProfessionTabs()   -- 内含 ReleaseAllTabs
        activeTab  = FindTabByProfName(activeName) or activeTab
        local sel = FindTabByProfName(selName)
        if sel then SelectTabExclusive(sel) end
    end

    -- ============================================================
    -- 11. 面板打开/关闭
    -- ============================================================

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
                if tab.Text and tab.Text:GetText() == activeDisplay then activeTab = tab; break end
            end
        end
        SelectTabExclusive(activeTab)
    end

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
            box:Notice("无法打开对应专业，请重新点击配方")
            return
        end
        if not activeProfName or not self.rows or not self.rows[1] then return end
        self.jump = nil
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
                filterHasMats = false
                matsCheckbox:SetChecked(false)
                RebuildRecipeData(true)
                for i, row in ipairs(recipeCache) do
                    if row == item then scrollOffset = i-1; break end
                end
                RenderRecipeButtons()
                self:UpdateCategories()
                UpdateDetail()
                box:Notice(nil)
                return
            end
        end
        box:Notice("无法确定对应配方，请展开分类后重新选择")
    end

    function recipes:LocateTracked(entry, box)
        if self.switchUntil and GetTime() < self.switchUntil then return end
        self.jump = nil
        if panel:IsShown() and currentMode == entry.mode and activeProfName == entry.profession then
            self.jump = {entry=entry, box=box, deadline=GetTime()+3, opened=true}
            box:Notice("正在定位配方…")
            self.bagsOnly = nil
            self:FlushUpdate()
            return
        end
        RefreshProfessionTabs()
        for _, prof in ipairs(knownProfessions) do
            if prof.name == entry.profession and GetSpellName(prof.spellIndex, BOOKTYPE_SPELL) == prof.name then
                self.jump = {entry=entry, box=box, deadline=GetTime()+3}
                box:Notice("正在打开专业…")
                self.switchUntil = GetTime()+0.5
                CastSpell(prof.spellIndex, BOOKTYPE_SPELL)
                return
            end
        end
        box:Notice("技能书中找不到该专业")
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

    local function OpenProfession(mode)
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
        filterHasMats = false
        matsCheckbox:SetChecked(false)

        -- 不 Hide 原生面板! 用 SetAlpha(0) 保持 API 连接
        -- ADDON_LOADED hook 已处理原生面板透明化

        -- 重扫法术书 + 按需重建 tab（必须早于下面的专业身份判定：craft 误报兜底要查 knownProfessions）
        -- 每次打开都重扫：新学的专业（如生存）当场出 tab，不必 /reload
        RefreshProfessionTabs()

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
    end

    panel:SetScript("OnShow", function() PlaySound("igSpellBookOpen") end)
    panel:SetScript("OnHide", function()
        if isClosing then return end
        isClosing = true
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
        filterHasMats = false
        if matsCheckbox and matsCheckbox.SetChecked then
            matsCheckbox:SetChecked(false)
        end
        if searchBox and searchBox.SetText then
            searchBox:SetText("")
        end
        -- 释放背景画显存引用
        detailBg:SetTexture("")
        -- B 缓存失效: 重开绝不脏值 (Layer C 的 iconKeep/warmDone/warmQueue 跨开关持久保留，使图标常驻不重复解码)
        for i = 1, MAX_RECIPE_BUTTONS do
            local b = recipeButtons[i]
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

    panel:SetScript("OnEvent", function()
        if event == "TRADE_SKILL_SHOW" then
            tradeSkillOpen = true
            craftOpen = false
            OpenProfession("tradeskill")
        elseif event == "CRAFT_SHOW" then
            craftOpen = true
            tradeSkillOpen = false
            OpenProfession("craft")
        elseif event == "TRADE_SKILL_CLOSE" then
            tradeSkillOpen = false
            if not isClosing and not craftOpen and panel:IsShown() then panel:Hide() end
        elseif event == "CRAFT_CLOSE" then
            craftOpen = false
            if not isClosing and not tradeSkillOpen and panel:IsShown() then panel:Hide() end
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
            recipes:CastEvent(event, arg1)
            if recipes.attempt and panel:IsShown() then recipes:StationEvent(event, arg1) end
        elseif event == "UPDATE_TRADESKILL_RECAST" and currentMode == "tradeskill" and GetTradeskillRepeatCount then
            local remaining = GetTradeskillRepeatCount()
            if remaining and remaining > 0 then
                recipes.progress:SetText("剩余 " .. remaining .. " 次")
                recipes.progress:Show()
            else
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
        elseif event == "LEARNED_SPELL_IN_TAB" then
            if panel:IsShown() then RefreshProfessionTabs() end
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
    DFUI:NewCallbacks("TradeSkill", callbacks)
end)
