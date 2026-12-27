-- questskin.lua — 接任务/闲聊面板共享换皮 helper
-- 完全照任务日志面板(questlog.lua)：青铜金属框 CreatePaperDollFrame + 岩石底 + 羊皮纸
--   + RetailInset 凹陷槽 + 头像金环 + 红关闭 + minimal 滚动条。三面板视觉统一。
-- 铁律：复用 questlog 现成工厂，零自创；reload 不销毁 frame，建素材必守护

setfenv(1, DFUI:GetEnv())

-- 纹理隐藏/羊皮纸/头像 复用 paperdoll.lua 工厂（DFUI.HidePanelTextures/CreateParchment/AttachPortrait）

-- 书本自带透明留白。沿用金属角圆心，只放大书本，不改变其他面板的头像。
function DFUI.SetQuestBookIcon(icon)
    icon:SetTexture("Interface\\QuestFrame\\UI-QuestLog-BookIcon")
    icon:SetWidth(60)
    icon:SetHeight(60)
end

function DFUI.StyleQuestItem(item)
    local icon = getglobal(item:GetName() .. "IconTexture")
    if not icon or item.dfQuestRim then return end
    -- 两列共用原生 UI-QuestItemNameFrame，保留客户端不可用时给底板和图标的红色。
    -- 原生按前一格右沿 +1、上行底沿 +2 排版，额外的高度留在图标下方。
    item:SetWidth(141)
    item:SetHeight(45)
    DFUI.ItemArt.Icon(icon)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", item, "TOPLEFT", 2, -2)
    icon:SetWidth(35)
    icon:SetHeight(35)
    local rim = item:CreateTexture(nil, "BORDER")
    item.dfQuestRim = rim
    DFUI.ItemArt.FitBorder(rim, icon, 35)
    DFUI.ItemArt.Border(rim, 1)
    local plate = getglobal(item:GetName() .. "NameFrame")
    if plate then
        -- 两张贴图的实线中心分别在 11.5、51.5 和 13.5、49.5。
        -- 品质框采样第 12 到 52 像素。让底板的实线落在相同高度，保留两端阴影。
        local span = 40 * (51.5 - 11.5) / (49.5 - 13.5)
        local top = 11.5 - (13.5 - 12) * span / 40
        plate:SetTexCoord(0, 1, top/64, (top + span)/64)
        plate:SetWidth(119)
        plate:SetHeight(rim:GetHeight())
        plate:ClearAllPoints()
        plate:SetPoint("LEFT", rim, "RIGHT", -12.5, 0)
    end
    local label = getglobal(item:GetName() .. "Name")
    if label then
        label:SetWidth(89)
        DFUI.Typography.Apply(label, "rowMain")
    end
end

-- 原生物品与法术共用奖励格，法术分支不重置物品的红色和选择状态。
function DFUI.ResetQuestSpellArt(state)
    for i = 1, MAX_NUM_ITEMS or 10 do
        local button = getglobal(state .. "Item" .. i)
        if button and button:IsShown() and button.rewardType == "spell" then
            button.type = nil
            button:SetID(0)
            SetItemButtonTextureVertexColor(button, 1, 1, 1)
            SetItemButtonNameFrameVertexColor(button, 1, 1, 1)
        end
    end
end

-- 羊皮纸底上的文字。role 取角色表的 inkTitle、inkSection、inkBody、inkState，缺省为正文。
function DFUI.StyleQuestInk(text, role)
    if text then DFUI.Typography.Apply(text, role or "inkBody") end
end

-- 两种问候页沿用原生按钮、图标、选项顺序和点击脚本。先定字宽，再由客户端量行。
function DFUI.StyleQuestOptions(prefix, iconSuffix, count)
    for i = 1, count do
        local button = getglobal(prefix .. i)
        if button then
            local label = button:GetFontString()
            if label then
                DFUI.StyleQuestInk(label)
                label:SetWidth(275)
                label:ClearAllPoints()
                label:SetPoint("TOPLEFT", button, "TOPLEFT", 20, -2)
            end
            local icon = getglobal(prefix .. i .. iconSuffix)
            if icon then
                icon:ClearAllPoints()
                icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -1)
            end
            button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        end
    end
end

-- 原生 SetMaterial 在每次 OnShow 时都可能重新铺回 1.12 的四角。
local materialCorners = {"MaterialTopLeft", "MaterialTopRight", "MaterialBotLeft", "MaterialBotRight"}
function DFUI.HideQuestMaterial(panel)
    if not panel then return end
    for _, suffix in ipairs(materialCorners) do
        local tex = getglobal(panel:GetName() .. suffix)
        if tex then tex:Hide() end
    end
end

-- 共通换皮，返回 customBg（caller 用来接 minimal 滚动条 / 定位底部按钮）
function DFUI.SkinQuestStyleFrame(frame, opts)
    if not frame then return nil end
    opts = opts or {}
    if frame._dfQuestSkinned then return frame.dfCustomBg end

    -- 1. 隐藏 vanilla 纹理 + 原生关闭按钮
    local panels = opts.panels or {frame}
    for i = 1, table.getn(panels) do
        DFUI.HidePanelTextures(panels[i], {match = opts.hideMatch or "Quest"})
    end
    local vClose = getglobal(frame:GetName() .. "CloseButton")
    if vClose then vClose:Hide() end

    -- 2. 青铜金属框 + 岩石底（frameStyle=1，同任务日志）
    local bar = opts.buttonBar
    -- 保留 1.12 的 384 宽面板槽和底部 70 的命中留白，金属框实际为 338×496。
    if bar then frame:SetHeight(12 + 496 + 70) end
    local customBg = DFUI.CreatePaperDollFrame(opts.name, frame, opts.width or 384, opts.height or 384, 1, -1)
    customBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", bar and -34 or -32, 70)
    frame.dfCustomBg = customBg
    HookScript(frame, "OnShow", function() customBg:Show() end)

    -- 任务与闲聊按 DF ButtonFrameTemplate 留 26 高的岩石底栏。
    -- 正文右侧仍留出原生滚动条的宽度，凹槽包住整个内容区。
    if not opts.skipParchment then
        -- questlog_right_bg 高 512，纸边止于第 347 行（从 0 起）。
        -- 取末行中心，避免线性采样混入下方透明区，露出底栏上方的黑带。
        DFUI.CreateParchment(customBg, bar and {7, -62, -32, 27} or {6, -60, -24, 6},
            bar and {texcoord = {0, 1, 0, 347.5/512}})
    end

    local inset = DFUI.CreateRetailInset(customBg, {
        name        = (opts.name or "DFUI_Quest") .. "Inset",
        anchors     = bar and {4, -60, -6, 26} or {6, -60, -24, 12},
        levelOffset = opts.insetLevelOffset,   -- nil → CreateRetailInset 内 or 1，与不传等价；taxi 传 8 浮于地图上
        followFrame = frame,
    })
    if inset and inset.bg then inset.bg:Hide() end

    -- 5. 头像（复用工厂，青铜框当圆环）
    -- portraitUnit（如 taxi="player"）：单位头像填进工厂自有 portrait 槽，几何微调由调用方事后调（taxi ApplyTaxiTweaks）；
    -- 否则走原路径，把传入的 vanilla NPC 头像 opts.portrait 塞进圆环（quest/gossip）
    if opts.portraitUnit and customBg.portrait then
        SetPortraitTexture(customBg.portrait, opts.portraitUnit)
        customBg.portrait:SetWidth(60)
        customBg.portrait:SetHeight(60)
        DFUI.AttachPortrait(customBg, customBg.portrait)
    else
        DFUI.AttachPortrait(customBg, opts.portrait)
    end

    -- 6. NPC 名字在头像与关闭按钮之间居中。
    if opts.nameText then
        opts.nameText:SetParent(customBg)
        DFUI.StylePanelTitle(customBg, opts.nameText, nil, bar and {leftInset=60})
    end

    -- 7. 红关闭
    local closeButton = DFUI.CreateRedButton(customBg, "close", opts.onClose or function() HideUIPanel(frame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 5)

    CenterFrame(frame)
    frame._dfQuestSkinned = true
    return customBg
end

-- minimal 滚动条接管一组普通 ScrollFrame（照 questlog 详情页范式）
-- specs = { {sf="ScrollFrameName", sb="...ScrollBar", xOffset=2}, ... }
local function keepArrowsHideTrack(sbName)
    local sbar = getglobal(sbName)
    if not sbar then return end
    sbar._dfScrollSkinned = true   -- 抢占，挡 scrollbar.lua 青铜换肤
    sbar:Show(); sbar:SetAlpha(1)
    local top = getglobal(sbName .. "Top")
    local mid = getglobal(sbName .. "Middle")
    local bot = getglobal(sbName .. "Bottom")
    if top and top.SetTexture then top:SetTexture(nil); top:Hide() end
    if mid and mid.SetTexture then mid:SetTexture(nil); mid:Hide() end
    if bot and bot.SetTexture then bot:SetTexture(nil); bot:Hide() end
    local thumb = sbar.GetThumbTexture and sbar:GetThumbTexture()
    if thumb then thumb:SetTexture(nil) end
    local up = getglobal(sbName .. "ScrollUpButton")
    local dn = getglobal(sbName .. "ScrollDownButton")
    if up then up._dfScrollSkinned = true; up:SetAlpha(0); up:EnableMouse(false) end
    if dn then dn._dfScrollSkinned = true; dn:SetAlpha(0); dn:EnableMouse(false) end
end

function DFUI.AttachMinimalScrolls(ownerFrame, specs, dialog)
    if ownerFrame._dfMinimalScrolls then return end   -- 守护：reload 不重建滚动条/OnUpdate frame
    ownerFrame._dfMinimalScrolls = true
    local minis = {}
    local dialogX = ownerFrame == GossipFrame and 8 or 5
    for i = 1, table.getn(specs) do
        local sf = getglobal(specs[i].sf)
        local sb = getglobal(specs[i].sb)
        if dialog and sf then
            -- 10.1 QuestScrollFrameTemplate / GossipFrame.GreetingPanel.ScrollBox
            sf:ClearAllPoints()
            sf:SetPoint("TOPLEFT", dialog, "TOPLEFT", dialogX, -65)
            sf:SetWidth(300)
            sf:SetHeight(403)
        end
        if sf and sb then
            keepArrowsHideTrack(specs[i].sb)
            local sbName = specs[i].sb
            HookScript(sb, "OnShow", function() keepArrowsHideTrack(sbName) end)
            local thisSf = sf
            local function setScroll(v)
                local range = thisSf:GetVerticalScrollRange()
                if v < 0 then v = 0 elseif v > range then v = range end
                thisSf:SetVerticalScroll(v)
            end
            -- 原生滑轨上下已各缩进 16，直接相对正文定位可避免二次缩进。
            local mini = DFUI.CreateMinimalScrollbar(sf, dialog and sf or sb, {
                xOffset = dialog and (338 - 9 - 300 - dialogX) or specs[i].xOffset or 2, scale = 0.8,
                topInset = 8, botInset = 8, gap = 7, slim = dialog ~= nil,
                onScrollDelta = function(d) setScroll(thisSf:GetVerticalScroll() + d * 24) end,
                onScrollAbs   = function(r) setScroll(r * thisSf:GetVerticalScrollRange()) end,
            })
            table.insert(minis, {sf = thisSf, mini = mini})
        end
    end

    if table.getn(minis) > 0 then
        local syncT = 0
        CreateFrame("Frame"):SetScript("OnUpdate", function()
            syncT = syncT + (arg1 or 0)
            if syncT < 0.1 then return end
            syncT = 0
            if not ownerFrame:IsVisible() then return end
            for i = 1, table.getn(minis) do
                local e = minis[i]
                if e.sf:IsVisible() then
                    -- 箭头+滑块常显（range=0 时滑块占满、箭头变暗，不整条隐藏）
                    e.mini:Show()
                    local range = e.sf:GetVerticalScrollRange()
                    local t, b = e.sf:GetTop(), e.sf:GetBottom()
                    local vis = (t and b and (t - b) > 0) and (t - b) or e.sf:GetHeight()
                    e.mini.UpdateThumb(e.sf:GetVerticalScroll(), range, vis, vis + range)
                else
                    e.mini:Hide()
                end
            end
        end)
    end
end
