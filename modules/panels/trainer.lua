setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

local DF_GOLD = {1.00, 0.82, 0.00}        -- 标题金
local NAME_GUTTER_X = 22                   -- 技能行名字左缘距"行左缘"的留白(留出 header 的 +/− 折叠按钮位;调大=名字更靠右)
local RANK_GUTTER_X = 6                     -- 等级文字紧跟名字右侧的间隙(px)，游戏内可微调

DFUI:NewDefaults("Trainer", {
    enabled = {true},
})

DFUI:NewMod("Trainer", 5, function()
    -- ====== 滚动条遥控辅助（照搬 questlog.lua 范式：隐藏 vanilla 箭头/轨道，minimal 滑块驱动 vanilla offset）======
    local function KeepArrowsHideTrack(sbName)
        local sbar = getglobal(sbName)
        if not sbar then return end
        sbar._dfScrollSkinned = true          -- 抢占，挡 scrollbar.lua 青铜换肤
        sbar:Show(); sbar:SetAlpha(1)
        local top = getglobal(sbName .. "Top")
        local mid = getglobal(sbName .. "Middle")
        local bot = getglobal(sbName .. "Bottom")
        if top and top.SetTexture then top:SetTexture(nil); top:Hide() end
        if mid and mid.SetTexture then mid:SetTexture(nil); mid:Hide() end
        if bot and bot.SetTexture then bot:SetTexture(nil); bot:Hide() end
        local thumb = sbar.GetThumbTexture and sbar:GetThumbTexture()
        if thumb then thumb:SetTexture(nil) end
        local function hideArrow(btn)
            if not btn then return end
            btn._dfScrollSkinned = true
            btn:SetAlpha(0); btn:EnableMouse(false)
        end
        hideArrow(getglobal(sbName .. "ScrollUpButton"))
        hideArrow(getglobal(sbName .. "ScrollDownButton"))
    end

    -- FauxScrollFrame 列表：走 vanilla scrollbar Slider API 驱动 offset（SetValue 触发列表刷新）
    local function setFauxOffset(sbar, newOff, maxOff)
        if newOff < 0 then newOff = 0 elseif newOff > maxOff then newOff = maxOff end
        local lo, hi = sbar:GetMinMaxValues()
        sbar:SetValue((maxOff > 0) and (lo + newOff / maxOff * (hi - lo)) or lo)
    end
    local function fauxOffsetOf(sbar, maxOff)
        local lo, hi = sbar:GetMinMaxValues()
        if hi <= lo or maxOff <= 0 then return 0 end
        local o = math.floor((sbar:GetValue() - lo) / (hi - lo) * maxOff + 0.5)
        if o < 0 then return 0 elseif o > maxOff then return maxOff end
        return o
    end

    local function fullText(owner, value)
        if not value or value == "" then return end
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(value, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end
    local function clearTip()
        if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
    end

    -- 1.12 的行按钮会在表头和技能之间复用。保留原生加减号及其高亮。
    local function SkinRow(btn)
        if btn.dfTrainer then return btn.dfTrainer end
        local row = {header=DFUI.CreatePanelRowHeader(btn, 16)}
        btn.dfTrainer = row
        row.icon = btn:CreateTexture(nil, "ARTWORK")
        row.icon:SetPoint("LEFT", btn, "LEFT", 4, 0)
        row.icon:SetWidth(14)
        row.icon:SetHeight(14)
        row.state = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.state:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
        row.state:SetJustifyH("RIGHT")
        row.hover = btn:CreateTexture(nil, "HIGHLIGHT")
        row.hover:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight")
        row.hover:SetAllPoints(btn)
        row.hover:SetBlendMode("ADD")
        row.hover:SetVertexColor(1, .85, .45, .24)
        HookScript(btn, "OnEnter", function() fullText(btn, row.tip) end)
        HookScript(btn, "OnLeave", clearTip)
        return row
    end

    -- strip 一个 frame 的直属装饰纹理（只动 Texture，不碰 FontString/子 frame）
    local function StripRegionTextures(f)
        if not f then return end
        local regions = {f:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                r:SetTexture(nil); r:Hide()
            end
        end
    end

    local function SkinClassTrainerFrame()
        -- 守护用 frame 字段(跨 reload 持久)而非模块 local(reload 重置)，否则 reload 叠加重复 customBg/凹陷/滑块 + 累积 OnUpdate frame
        if not ClassTrainerFrame or ClassTrainerFrame._dfTrainerSkinned then return end
        ClassTrainerFrame._dfTrainerSkinned = true

        -- 1. 隐藏 vanilla ClassTrainer 专属背景纹理（精准按纹理名，避开头像 ClassTrainerFramePortrait 等动态 region）
        local regions = {ClassTrainerFrame:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local texture = region:GetTexture()
                if texture and string.find(texture, "ClassTrainer") then
                    region:Hide()
                end
            end
        end
        if ClassTrainerFrameCloseButton then ClassTrainerFrameCloseButton:Hide() end

        -- 2. DF 金属外框（CreatePaperDollFrame frameStyle=1）
        --    锚点对齐 SkinQuestStyleFrame 标准(闲聊/社交等)：TOPLEFT(12,-12) / 右边距 -32，
        --    使训练师框宽与其它 384 宽面板一致(ClassTrainerFrame 同为 vanilla 384)；底距保持 60 不动底部按钮布局。
        local customBg = DFUI.CreatePaperDollFrame("DFUI_TrainerBg", ClassTrainerFrame, 384, 512, 1, -1)
        customBg:SetPoint("TOPLEFT", ClassTrainerFrame, "TOPLEFT", 12, -12)
        customBg:SetPoint("BOTTOMRIGHT", ClassTrainerFrame, "BOTTOMRIGHT", -32, 60)

        -- 3. NPC 元素（对齐闲聊/接任务 SkinQuestStyleFrame 风格）：头像 reparent 进金属头像孔 + NPC 名居中金色
        DFUI.AttachPortrait(customBg, ClassTrainerFramePortrait)
        if ClassTrainerNameText then
            ClassTrainerNameText:SetParent(customBg)
            DFUI.StylePanelTitle(customBg, ClassTrainerNameText)
        end
        -- 头像右缘约为 53，过滤器从 52 附近开始。显式定宽，避免初次布局读到 384。
        local greeting = ClassTrainerGreetingText
        if greeting then
            greeting:SetParent(customBg)
            greeting:SetDrawLayer("OVERLAY", 1)
            greeting:ClearAllPoints()
            greeting:SetPoint("TOPLEFT", customBg, "TOPLEFT", 60, -23)
            greeting:SetWidth(268)
            greeting:SetHeight(31)
            greeting:SetJustifyH("LEFT")
            greeting:SetJustifyV("MIDDLE")
            local face, _, flags = greeting:GetFont()
            if face then greeting:SetFont(face, 12, flags) end
            local hit = CreateFrame("Frame", nil, ClassTrainerFrame)
            hit:SetAllPoints(greeting)
            hit:EnableMouse(true)
            hit:SetScript("OnEnter", function() fullText(hit, greeting:GetText()) end)
            hit:SetScript("OnLeave", clearTip)
        end
        -- 原生选择函数每次重设红/绿/灰。独立底纹跟随原生选择框的显隐和滚动位置。
        if ClassTrainerSkillHighlightFrame and ClassTrainerSkillHighlight then
            ClassTrainerSkillHighlight:SetAlpha(0)
            local bar = ClassTrainerSkillHighlightFrame:CreateTexture(nil, "BACKGROUND")
            bar:SetTexture(TEX.."panels\\df\\professions\\recipe\\row-active.tga")
            bar:SetAllPoints(ClassTrainerSkillHighlightFrame)
        end
        StripRegionTextures(ClassTrainerExpandButtonFrame)
        if ClassTrainerFrameFilterDropDown then
            ClassTrainerFrameFilterDropDown:ClearAllPoints()
            ClassTrainerFrameFilterDropDown:SetPoint("TOPRIGHT", ClassTrainerFrame, "TOPRIGHT", -26, -68)
        end

        -- 原生滚动区高度会在 10/11 行之间切换。首行和详情都跟随它，不改变行高和 offset。
        ClassTrainerListScrollFrame:ClearAllPoints()
        ClassTrainerListScrollFrame:SetPoint("TOPLEFT", customBg, "TOPLEFT", 13, -94)
        if ClassTrainerSkill1 then
            ClassTrainerSkill1:ClearAllPoints()
            ClassTrainerSkill1:SetPoint("TOPLEFT", ClassTrainerListScrollFrame, "TOPLEFT", 1, -4)
        end

        -- 5. 凹陷区（CreateRetailInset）
        --    parent=customBg + levelOffset=0 → inset.level = customBg.level(=ClassTrainerFrame-1) < 列表行/详情(挂 ClassTrainerFrame)，凹陷底沉底。
        --    左/顶/底跟 vanilla ScrollFrame(自适应真实列表/详情)，右缘锚 customBg 内沿铺满。
        local listInset = DFUI.CreateRetailInset(customBg, {
            name = "DFUI_TrainerListInset", levelOffset = 0,   -- 用工厂默认 marble 底填充(不再覆盖成岩石)
        })
        listInset:ClearAllPoints()
        listInset:SetPoint("TOPLEFT", ClassTrainerListScrollFrame, "TOPLEFT", -4, 4)
        listInset:SetPoint("BOTTOM",  ClassTrainerListScrollFrame, "BOTTOM", 0, -4)
        listInset:SetPoint("RIGHT",   customBg, "RIGHT", -9, 0)  -- 右铺满到金属框内沿(列表靠左,右侧 marble 填满)
        listInset:Show()

        local detailInset = DFUI.CreateRetailInset(customBg, {
            name = "DFUI_TrainerDetailInset", levelOffset = 0,
        })
        detailInset:ClearAllPoints()
        detailInset:SetPoint("TOPLEFT", ClassTrainerDetailScrollFrame, "TOPLEFT", -4, 0)
        detailInset:SetPoint("BOTTOM",  ClassTrainerDetailScrollFrame, "BOTTOM", 0, -4)
        detailInset:SetPoint("RIGHT",   customBg, "RIGHT", -9, 0)
        detailInset.bg:SetVertexColor(.7, .7, .7)
        detailInset:Show()

        -- 6. 按钮重定位 + DF 红色关闭按钮
        if ClassTrainerTrainButton then
            ClassTrainerTrainButton:ClearAllPoints()
            ClassTrainerTrainButton:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -90, 5)
        end
        if ClassTrainerCancelButton then
            ClassTrainerCancelButton:ClearAllPoints()
            ClassTrainerCancelButton:SetPoint("BOTTOMRIGHT", customBg, "BOTTOMRIGHT", -10, 5)
        end
        if ClassTrainerMoneyFrame then
            ClassTrainerMoneyFrame:ClearAllPoints()
            ClassTrainerMoneyFrame:SetPoint("LEFT", customBg, "BOTTOMLEFT", 10, 17)
        end

        local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(ClassTrainerFrame) end)
        closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
        closeButton:SetWidth(20)
        closeButton:SetHeight(20)
        closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

        -- 7. 滚动条改 DF minimal 滑块（遥控 vanilla scrollbar；列表=FauxScrollFrame, 详情=ScrollFrame）
        StripRegionTextures(ClassTrainerListScrollFrame)
        StripRegionTextures(ClassTrainerDetailScrollFrame)

        local listSB, detailSB
        if ClassTrainerListScrollFrame and ClassTrainerListScrollFrameScrollBar then
            KeepArrowsHideTrack("ClassTrainerListScrollFrameScrollBar")
            HookScript(ClassTrainerListScrollFrameScrollBar, "OnShow", function()
                KeepArrowsHideTrack("ClassTrainerListScrollFrameScrollBar")
            end)
            listSB = DFUI.CreateMinimalScrollbar(ClassTrainerListScrollFrame, ClassTrainerListScrollFrameScrollBar, {
                xOffset = 2, scale = 0.8, arrowTopPad = 0, arrowBotPad = 0, topInset = 4, botInset = 4, gap = 7,
                onScrollDelta = function(d)
                    local m = math.max(0, GetNumTrainerServices() - CLASS_TRAINER_SKILLS_DISPLAYED)
                    setFauxOffset(ClassTrainerListScrollFrameScrollBar, fauxOffsetOf(ClassTrainerListScrollFrameScrollBar, m) + d, m)
                end,
                onScrollAbs = function(r)
                    local m = math.max(0, GetNumTrainerServices() - CLASS_TRAINER_SKILLS_DISPLAYED)
                    setFauxOffset(ClassTrainerListScrollFrameScrollBar, math.floor(r * m + 0.5), m)
                end,
            })
        end

        if ClassTrainerDetailScrollFrame and ClassTrainerDetailScrollFrameScrollBar then
            KeepArrowsHideTrack("ClassTrainerDetailScrollFrameScrollBar")
            HookScript(ClassTrainerDetailScrollFrameScrollBar, "OnShow", function()
                KeepArrowsHideTrack("ClassTrainerDetailScrollFrameScrollBar")
            end)
            local function setDetailScroll(v)
                local sf = ClassTrainerDetailScrollFrame
                local range = sf:GetVerticalScrollRange()
                if v < 0 then v = 0 elseif v > range then v = range end
                sf:SetVerticalScroll(v)
            end
            detailSB = DFUI.CreateMinimalScrollbar(ClassTrainerDetailScrollFrame, ClassTrainerDetailScrollFrameScrollBar, {
                xOffset = 2, scale = 0.8, arrowTopPad = 0, arrowBotPad = 0, topInset = 4, botInset = 4, gap = 7,
                onScrollDelta = function(d)
                    setDetailScroll(ClassTrainerDetailScrollFrame:GetVerticalScroll() + d * 24)
                end,
                onScrollAbs = function(r)
                    setDetailScroll(r * ClassTrainerDetailScrollFrame:GetVerticalScrollRange())
                end,
            })
        end

        local function ShiftRow(btn, key, count, selection)
            if not btn or not btn:IsShown() then return end
            local id = btn:GetID()
            if not id or id < 1 or id > count then return end
            local name, rank, kind = GetTrainerServiceInfo(id)
            if not name then return end
            local row = SkinRow(btn)
            local header = kind == "header"
            for _, t in ipairs(row.header) do
                if header then t:Show() else t:Hide() end
            end
            local selected = selection == id
            if selected then row.hover:Hide() else row.hover:Show() end
            local icon = not header and GetTrainerServiceIcon(id)
            if icon and icon ~= 0 and icon ~= "" then
                row.icon:SetTexture(icon)
                row.icon:Show()
            else
                row.icon:Hide()
            end

            local state = ""
            if not header then
                if kind == "available" then
                    state = AVAILABLE or "可学习"
                    row.state:SetTextColor(.92, .87, .74)
                elseif kind == "used" then
                    state = USED or "已学习"
                    row.state:SetTextColor(.67, .67, .67)
                elseif kind == "unavailable" then
                    state = UNAVAILABLE or "条件不足"
                    local skill, need, met = GetTrainerServiceSkillReq(id)
                    if skill and need and not met then state = skill.." "..need end
                    row.state:SetTextColor(1, .47, .4)
                end
                if kind ~= "used" then btn:SetTextColor(1, .97, .9) end
            end
            local shortState = DFUI.TruncateToWidth(state, 96, row.state)
            row.state:SetText(shortState)
            -- 原版无滚动条时扩到 323，会盖到内框。保留 16 高和原生服务 ID。
            local width = math.min(btn:GetWidth(), 312)
            btn:SetWidth(width)
            if selected and ClassTrainerSkillHighlightFrame then
                ClassTrainerSkillHighlightFrame:SetWidth(width)
            end
            local room = width - NAME_GUTTER_X - 14 - (row.state:GetStringWidth() or 0)
            local sub = getglobal(key.."SubText")
            local suffix = ""
            if not header and sub and sub:IsShown() and rank and rank ~= "" then
                suffix = sub:GetText() or ""
                sub:SetText(DFUI.TruncateToWidth(suffix, 75, sub))
                room = room - RANK_GUTTER_X - sub:GetStringWidth()
            end
            local label = btn:GetFontString() or getglobal(key.."Text")
            local short = DFUI.TruncateToWidth(name, room, label)
            btn:SetText(short)
            row.tip = nil
            if short ~= name or shortState ~= state or (suffix ~= "" and sub:GetText() ~= suffix) then
                row.tip = name.." "..suffix.."  "..state
            end
            if label then
                label:ClearAllPoints()
                label:SetPoint("LEFT", btn, "LEFT", NAME_GUTTER_X, 0)
                if sub then
                    sub:ClearAllPoints()
                    sub:SetPoint("LEFT", label, "RIGHT", RANK_GUTTER_X, 0)
                end
            end
        end
        local function ShiftAllRows()
            local count = GetNumTrainerServices()
            local selection = ClassTrainerFrame.selectedService and GetTrainerSelectionIndex()
            for i = 1, CLASS_TRAINER_SKILLS_DISPLAYED do
                local key = "ClassTrainerSkill"..i
                ShiftRow(getglobal(key), key, count, selection)
            end
        end

        -- thumb 同步：独立节流 OnUpdate(0.1s)，读 vanilla 状态反推，不碰任何 update 链路
        if listSB or detailSB then
            local syncT = 0
            CreateFrame("Frame"):SetScript("OnUpdate", function()
                syncT = syncT + (arg1 or 0)
                if syncT < 0.1 then return end
                syncT = 0
                if not ClassTrainerFrame:IsVisible() then return end
                if listSB then
                    local total = GetNumTrainerServices()
                    local m = math.max(0, total - CLASS_TRAINER_SKILLS_DISPLAYED)
                    if m <= 0 then
                        listSB:Hide()
                    else
                        listSB:Show()
                        listSB.UpdateThumb(fauxOffsetOf(ClassTrainerListScrollFrameScrollBar, m), m, CLASS_TRAINER_SKILLS_DISPLAYED, total)
                    end
                end
                if detailSB then
                    local sf = ClassTrainerDetailScrollFrame
                    local range = sf:GetVerticalScrollRange()
                    if range <= 0 then
                        detailSB:Hide()
                    else
                        detailSB:Show()
                        local t, b = sf:GetTop(), sf:GetBottom()
                        local vis = (t and b and (t - b) > 0) and (t - b) or sf:GetHeight()
                        detailSB.UpdateThumb(sf:GetVerticalScroll(), range, vis, vis + range)
                    end
                end
            end)
        end

        -- 9. 详情区换皮：图标加 DF 边框 + 标题转金（不 reparent，保留 ScrollFrame 滚动）
        if ClassTrainerSkillIcon and not ClassTrainerSkillIcon._dfBorder then
            local b = ClassTrainerSkillIcon:CreateTexture(nil, "OVERLAY")
            DFUI.ItemArt.Border(b, 3)
            DFUI.ItemArt.FitBorder(b, ClassTrainerSkillIcon, ClassTrainerSkillIcon:GetWidth())
            ClassTrainerSkillIcon._dfBorder = b
        end
        if ClassTrainerSkillName and ClassTrainerSkillName.SetTextColor then
            ClassTrainerSkillName:SetTextColor(DF_GOLD[1], DF_GOLD[2], DF_GOLD[3])
        end

        DFUI.SkinActionButtons(ClassTrainerTrainButton, ClassTrainerCancelButton)
        CenterFrame(ClassTrainerFrame)
        HookScript(ClassTrainerFrame, "OnShow", function()
            customBg:Show()
            ShiftAllRows()
        end)

        -- 选中、翻页、折叠和筛选都由原生刷新重填行，同帧重新绑定图标、状态和名称。
        if _G.ClassTrainerFrame_Update then
            hooksecurefunc("ClassTrainerFrame_Update", ShiftAllRows, true)
        end
        if ClassTrainerFrame:IsVisible() then ShiftAllRows() end
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function()
        if arg1 == "Blizzard_TrainerUI" then
            SkinClassTrainerFrame()
        end
    end)

    if ClassTrainerFrame then
        SkinClassTrainerFrame()
    end

    -- 诊断：开训练师面板后 /trdump [行号]，dump 该行(默认1)的真实结构——
    --   regions(FontString 名字/Texture) 各自 类型/文字/边界/左缘 + 子 frame(如 +/− 折叠按钮) 左缘，
    --   用来精确量"名字 vs +/−"间距、确认名字是不是 button 的 FontString region。
    -- ⚠ setfenv 模块必须用 _G 注册斜杠命令(裸写 SLASH_xxx 落 DFUI env 表→_G 读不到→命令失效)，照 trainerdata.lua 范式
    _G.SLASH_DFTRDUMP1 = "/trdump"
    _G.SlashCmdList["DFTRDUMP"] = function(msg)
        local function p(s) DEFAULT_CHAT_FRAME:AddMessage(s) end
        local function n(v) return v and string.format("%.0f", v) or "?" end
        local function bounds(o)
            return "R="..n(o:GetRight()).." T="..n(o:GetTop()).." B="..n(o:GetBottom())
        end
        local idx = tonumber(msg) or 1
        local btn = getglobal("ClassTrainerSkill" .. idx)
        if not btn then p("ClassTrainerSkill" .. idx .. " 不存在(先开训练师面板)"); return end
        p("== ClassTrainerSkill" .. idx .. " vis=" .. tostring(btn:IsVisible())
          .. " L=" .. n(btn:GetLeft()) .. " w=" .. n(btn:GetWidth())
          .. " " .. bounds(btn) .. " text=" .. tostring(btn.GetText and btn:GetText()) .. " ==")
        local rs = {btn:GetRegions()}
        for i = 1, table.getn(rs) do
            local r = rs[i]
            local ot = (r.GetObjectType and r:GetObjectType()) or "?"
            local extra = ""
            if ot == "FontString" and r.GetText then extra = " '" .. tostring(r:GetText()) .. "'"
            elseif ot == "Texture" and r.GetTexture then extra = " " .. tostring(r:GetTexture()) end
            p("  reg[" .. i .. "] " .. ot .. " L=" .. n(r:GetLeft()) .. " " .. bounds(r) .. extra)
        end
        local ks = {btn:GetChildren()}
        for i = 1, table.getn(ks) do
            local c = ks[i]
            p("  kid[" .. i .. "] " .. ((c.GetObjectType and c:GetObjectType()) or "?")
              .. " " .. tostring((c.GetName and c:GetName()) or "?")
              .. " L=" .. n(c:GetLeft()) .. " " .. bounds(c))
        end
    end

    local callbacks = {}
    DFUI:NewCallbacks("Trainer", callbacks)
end)
