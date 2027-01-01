DFUI:NewDefaults("Chat", {
    enabled = {true},
    dockStyle = {true, "checkbox", nil, nil, "外观", 6, "巨龙风格页签、侧栏和滚动条"},
    dockOpacity = {0.25, "slider", {0, 1, 0.05}, "dockStyle", "外观", 7, "聊天底板不透明度，不改动角色原有聊天设置"},
    showLevels = {true, "checkbox", nil, nil, "聊天增强", 10, "在玩家名称前显示已知等级，ChatMOD 开启等级时由它处理"},
    doubleClick = {true, "checkbox", nil, nil, "聊天增强", 11, "双击聊天正文原位选取文字，拖选后按 Ctrl+C 复制，Esc 退出。开启时正文区域会接收鼠标点击。"},
    copyButton = {true, "checkbox", nil, nil, "聊天增强", 12, "在巨龙风格左侧栏显示复制按钮，临时保留每个页签最近 100 条消息。"},
    largeChat = {false, "checkbox", nil, nil, "外观", 11, "聊天文字放大两级，保留原字体"},
    showButtons = {true, "checkbox", nil, nil, "外观", 1, "显示或隐藏聊天按钮", "关闭后，巨龙风格的侧栏和滚动条也会隐藏。"},
    chatDarkMode = {0, "slider", {0, 1, 0.1}, "showButtons", "外观", 2, "调整深色模式强度", nil, nil},
    chatColor = {{1, 1, 1}, "colour", nil, "showButtons", "外观", 3, "更改聊天颜色", nil, nil},
    blizzardButtons = {false, "checkbox", nil, "showButtons", "聊天基础", 4, "使用暴雪原版聊天按钮", "开启后，不显示巨龙风格的侧栏、滚动条和复制按钮。"},
    fadeChat = {false, "checkbox", nil, nil, "聊天基础", 5, "聊天文字在 10 秒后淡出", "关闭时，聊天文字在 3 分钟后淡出。"},
    chatTimestamps = {false, "checkbox", nil, nil, "时间戳", 1, "显示时间戳", "只对新消息生效。"},
    chatTimestampColor = {{0.41, 0.8, 0.94}, "colour", nil, "chatTimestamps", "时间戳", 2, "时间戳颜色", "只对新消息生效。"},
    chatURLDetect = {true, "checkbox", nil, nil, "聊天增强", 3, "URL检测(可点击链接)", nil, nil},
    chatURLColor = {{1, 0.3, 0.3}, "colour", nil, "chatURLDetect", "聊天增强", 4, "URL链接颜色", "只对新消息生效。"},
    chatAbbreviate = {false, "checkbox", nil, nil, "聊天增强", 5, "缩写频道名称（G、P、R 等）", "缩写公会、官员、小队、团队、战场、说、喊和密语。综合等数字频道不缩写。只对新消息生效。"},
})

DFUI:NewMod("Chat", 1, function()
    DFUI_Libs.libunitscan:Start()
    local Setup = {
        tex = DFUI:GetInfoOrCons("tex"),
    }

    function Setup:ChatFrame()
        ChatFrame1Tab:SetClampedToScreen(true)
    end

    Setup:ChatFrame()

    -- 对按钮的 normal/pushed 纹理统一着色
    local function ColorButtonTextures(button, r, g, b)
        if not button then return end
        local normal = button:GetNormalTexture()
        if normal then normal:SetVertexColor(r, g, b) end
        local pushed = button:GetPushedTexture()
        if pushed then pushed:SetVertexColor(r, g, b) end
    end

    -- 统一着色所有聊天 UI 元素（标签页 + 按钮）
    local function ApplyChatButtonColor(r, g, b)
        for i = 1, NUM_CHAT_WINDOWS do
            local tabLeft = _G["ChatFrame"..i.."TabLeft"]
            local tabMiddle = _G["ChatFrame"..i.."TabMiddle"]
            local tabRight = _G["ChatFrame"..i.."TabRight"]
            if tabLeft then tabLeft:SetVertexColor(r, g, b) end
            if tabMiddle then tabMiddle:SetVertexColor(r, g, b) end
            if tabRight then tabRight:SetVertexColor(r, g, b) end

            ColorButtonTextures(_G["ChatFrame"..i.."UpButton"], r, g, b)
            ColorButtonTextures(_G["ChatFrame"..i.."DownButton"], r, g, b)
            ColorButtonTextures(_G["ChatFrame"..i.."BottomButton"], r, g, b)
        end
        ColorButtonTextures(ChatFrameMenuButton, r, g, b)
    end

    local callbacks = {}

    callbacks.chatDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Chat", "chatDarkMode")
        local chatColor = DFUI:GetTempDB("Chat", "chatColor")
        local r, g, b = chatColor[1] * (1 - intensity), chatColor[2] * (1 - intensity), chatColor[3] * (1 - intensity)
        if not value then r, g, b = 1, 1, 1 end
        ApplyChatButtonColor(r, g, b)
    end

    callbacks.chatColor = function(value)
        local intensity = DFUI:GetTempDB("Chat", "chatDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)
        ApplyChatButtonColor(r, g, b)
    end

    callbacks.showButtons = function(value)
        if ChatFrameMenuButton then
            if value then
                ChatFrameMenuButton:Show()
            else
                ChatFrameMenuButton:Hide()
            end
        end

        for i = 1, NUM_CHAT_WINDOWS do
            local upButton = _G["ChatFrame"..i.."UpButton"]
            local downButton = _G["ChatFrame"..i.."DownButton"]
            local bottomButton = _G["ChatFrame"..i.."BottomButton"]

            if upButton then
                if value then
                    upButton:Show()
                else
                    upButton:Hide()
                end
            end

            if downButton then
                if value then
                    downButton:Show()
                else
                    downButton:Hide()
                end
            end

            if bottomButton then
                if value then
                    bottomButton:Show()
                else
                    bottomButton:Hide()
                end
            end
        end
    end

    callbacks.blizzardButtons = function(value)
        local buttonScale = 0.8

        if value then
            if ChatFrameMenuButton then
                ChatFrameMenuButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
                ChatFrameMenuButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
                ChatFrameMenuButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Down")
                ChatFrameMenuButton:SetScale(buttonScale)
            end

            for i = 1, NUM_CHAT_WINDOWS do
                local upButton = _G["ChatFrame"..i.."UpButton"]
                local downButton = _G["ChatFrame"..i.."DownButton"]
                local bottomButton = _G["ChatFrame"..i.."BottomButton"]

                if upButton then
                    upButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up")
                    upButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
                    upButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Down")
                    upButton:SetScale(buttonScale)
                end

                if downButton then
                    downButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
                    downButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
                    downButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
                    downButton:SetScale(buttonScale)
                end

                if bottomButton then
                    bottomButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Up")
                    bottomButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
                    bottomButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Down")
                    bottomButton:SetScale(buttonScale)
                end
            end
        else
            local menuTexture = Setup.tex.."chat\\chat_menu"
            local upTexture = Setup.tex .. "chat\\chat_up"
            local downTexture = Setup.tex .. "chat\\chat_down"
            local downFullTexture = Setup.tex .. "chat\\chat_down_full"

            if ChatFrameMenuButton then
                ChatFrameMenuButton:SetNormalTexture(menuTexture)
                ChatFrameMenuButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
                ChatFrameMenuButton:SetPushedTexture(menuTexture)
                ChatFrameMenuButton:SetScale(buttonScale)
            end

            for i = 1, NUM_CHAT_WINDOWS do
                local upButton = _G["ChatFrame"..i.."UpButton"]
                local downButton = _G["ChatFrame"..i.."DownButton"]
                local bottomButton = _G["ChatFrame"..i.."BottomButton"]

                if upButton then
                    upButton:SetNormalTexture(upTexture)
                    upButton:SetHighlightTexture(upTexture)
                    upButton:SetPushedTexture(upTexture)
                    upButton:SetScale(buttonScale)
                end

                if downButton then
                    downButton:SetNormalTexture(downTexture)
                    downButton:SetHighlightTexture(downTexture)
                    downButton:SetPushedTexture(downTexture)
                    downButton:SetScale(buttonScale)
                end

                if bottomButton then
                    bottomButton:SetNormalTexture(downFullTexture)
                    bottomButton:SetHighlightTexture(downFullTexture)
                    bottomButton:SetPushedTexture(downFullTexture)
                    bottomButton:SetScale(buttonScale)
                end
            end
        end

        callbacks.chatDarkMode(DFUI:GetTempDB("Chat", "chatDarkMode"))
    end

    callbacks.fadeChat = function(value)
        for i = 1, NUM_CHAT_WINDOWS do
            local f = _G["ChatFrame"..i]
            if value then
                f:SetFadeDuration(0.1)
                f:SetTimeVisible(10)
            else
                f:SetFadeDuration(3)
                f:SetTimeVisible(180)
            end
        end
    end

    -- ═══════════════════════════════════════════════════════════════
    -- 聊天增强功能：URL检测、时间戳、频道缩写
    -- ═══════════════════════════════════════════════════════════════


    -- AddMessage Hook 系统：过滤器链
    local chatFilters = {}
    local origAddMessages = {}

    local function RebuildAddMessageHooks()
        for i = 1, NUM_CHAT_WINDOWS do
            local frame = _G['ChatFrame' .. i]
            if frame then
                if not origAddMessages[frame] then
                    origAddMessages[frame] = frame.AddMessage
                end
                local index=i
                frame.AddMessage = function(self, text, r, g, b, id, hold)
                    return DFUI.Tweaks.Chat:Display(origAddMessages[self],index,self,chatFilters,text,r,g,b,id,hold)
                end
            end
        end
    end

    -- URL 检测引擎（移植自 DF3）
    -- Match whole tokens once, keeping the original spacing and completed links.
    local urlPatterns = {
        '^www%d-%.[_A-Za-z0-9-]+%.%S+$',
        '^%a+://%S+$',
        '^[_A-Za-z0-9-%.:]+@[_A-Za-z0-9-]+%.[_A-Za-z0-9-]+%.?[_A-Za-z0-9-]*$',
        '^%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?:%d%d?%d?%d?%d?$',
        '^%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?$',
        '^%a+%.%a+/%S+$',
        '^[_A-Za-z0-9-]+%.[_A-Za-z0-9-]+%.%S+%:[_0-9-]+$',
        -- 域名后缀须以两个字母开头，排除 1.18.1、a.b.c 等版本号和缩写。
        '^[_A-Za-z0-9-]+%.[_A-Za-z0-9-][_A-Za-z0-9-%.]*%.%a%a%S*$',
    }
    local function linkToken(token)
        if not string.find(token, '.', 1, true) and not string.find(token, '://', 1, true) then return token end
        for _, pattern in ipairs(urlPatterns) do
            if string.find(token, pattern) then
                local c = DFUI.tempDB.Chat.chatURLColor or {1, .3, .3}
                local hex = string.format('|cff%02x%02x%02x', c[1] * 255, c[2] * 255, c[3] * 255)
                return hex .. '|Hurl:' .. token .. '|h[' .. token .. ']|h|r'
            end
        end
        return token
    end

    local function HandleURLs(text)
        return (string.gsub(text, '[^%s|]+', linkToken))
    end

    -- SetItemRef Hook：处理 url: 链接点击
    local origSetItemRef = _G.SetItemRef
    _G.SetItemRef = function(link, text, button)
        if string.sub(link, 1, 4) == 'url:' then
            local url = string.sub(link, 5)
            -- 创建复制弹窗
            if not DFUI_URLCopyDialog then
                local f = CreateFrame('Frame', 'DFUI_URLCopyDialog', UIParent)
                f:SetWidth(350)
                f:SetHeight(80)
                f:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
                f:SetBackdrop({bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background', edgeFile = 'Interface\\DialogFrame\\UI-DialogBox-Border', tile = true, tileSize = 32, edgeSize = 32, insets = {left = 11, right = 12, top = 12, bottom = 11}})
                DFUI.SetWindowLayer(f)
                f:EnableMouse(true)
                f:SetMovable(true)
                f:RegisterForDrag('LeftButton')
                f:SetScript('OnDragStart', function() this:StartMoving() end)
                f:SetScript('OnDragStop', function() this:StopMovingOrSizing() end)
                f:Hide()
                local title = DFUI.Typography.Apply(f:CreateFontString(nil, 'OVERLAY'), 'windowTitle')
                title:SetPoint('TOP', 0, -16)
                title:SetText(DFUI.L("按 Ctrl+C 复制链接"))
                local eb = CreateFrame('EditBox', 'DFUI_URLCopyEditBox', f, 'InputBoxTemplate')
                eb:SetWidth(310)
                eb:SetHeight(20)
                eb:SetPoint('BOTTOM', 0, 18)
                eb:SetAutoFocus(true)
                DFUI.Typography.SearchInput(eb, DFUI.Typography.face, DFUI.Typography.style.input.size)
                eb:SetScript('OnEscapePressed', function() f:Hide() end)
                f.editBox = eb
                if DFUI.StyleSmallURL then DFUI.StyleSmallURL(f) end
            end
            DFUI_URLCopyDialog.editBox:SetText(url)
            DFUI_URLCopyDialog.editBox:HighlightText()
            DFUI_URLCopyDialog:Show()
            return
        end
        if DFUI.Tweaks.Chat:Click(link,text) then return end
        return origSetItemRef(link, text, button)
    end

    -- 频道缩写系统
    local channelOriginals = {}
    local abbreviated

    local function AbbreviateChannels()
        -- 回调可能重复以开启状态触发，已缩写时不能把缩写当作原文保存。
        if abbreviated then return end
        abbreviated = true
        local left = '|r['
        local right = ']|r'
        local fmt = ' %s|r: '
        channelOriginals.CHAT_GUILD_GET = _G.CHAT_GUILD_GET
        channelOriginals.CHAT_OFFICER_GET = _G.CHAT_OFFICER_GET
        channelOriginals.CHAT_PARTY_GET = _G.CHAT_PARTY_GET
        channelOriginals.CHAT_RAID_GET = _G.CHAT_RAID_GET
        channelOriginals.CHAT_RAID_LEADER_GET = _G.CHAT_RAID_LEADER_GET
        channelOriginals.CHAT_RAID_WARNING_GET = _G.CHAT_RAID_WARNING_GET
        channelOriginals.CHAT_BATTLEGROUND_GET = _G.CHAT_BATTLEGROUND_GET
        channelOriginals.CHAT_BATTLEGROUND_LEADER_GET = _G.CHAT_BATTLEGROUND_LEADER_GET
        channelOriginals.CHAT_SAY_GET = _G.CHAT_SAY_GET
        channelOriginals.CHAT_YELL_GET = _G.CHAT_YELL_GET
        channelOriginals.CHAT_WHISPER_GET = _G.CHAT_WHISPER_GET
        channelOriginals.CHAT_WHISPER_INFORM_GET = _G.CHAT_WHISPER_INFORM_GET
        _G.CHAT_GUILD_GET = left .. 'G' .. right .. fmt
        _G.CHAT_OFFICER_GET = left .. 'O' .. right .. fmt
        _G.CHAT_PARTY_GET = left .. 'P' .. right .. fmt
        _G.CHAT_RAID_GET = left .. 'R' .. right .. fmt
        _G.CHAT_RAID_LEADER_GET = left .. 'RL' .. right .. fmt
        _G.CHAT_RAID_WARNING_GET = left .. 'RW' .. right .. fmt
        _G.CHAT_BATTLEGROUND_GET = left .. 'BG' .. right .. fmt
        _G.CHAT_BATTLEGROUND_LEADER_GET = left .. 'BL' .. right .. fmt
        _G.CHAT_SAY_GET = left .. 'S' .. right .. fmt
        _G.CHAT_YELL_GET = left .. 'Y' .. right .. fmt
        _G.CHAT_WHISPER_GET = left .. 'W' .. right .. fmt
        _G.CHAT_WHISPER_INFORM_GET = left .. '>W' .. right .. fmt
    end

    local function RestoreChannels()
        abbreviated = nil
        for k, v in pairs(channelOriginals) do
            _G[k] = v
        end
    end

    -- 构建 AddMessage Hook
    DFUI.Tweaks:Login(function()
        RebuildAddMessageHooks()
        DFUI.Tweaks.Chat:Setup(origAddMessages,chatFilters)
        -- FloatingChatFrameTemplate shows all three buttons again on every OnShow.
        -- Keep native handlers and dock ownership intact.
        local function restoreHiddenButtons()
            if DFUI:GetTempDB("Chat","showButtons") then return end
            local name=this:GetName()
            for _,suffix in ipairs({"UpButton","DownButton","BottomButton"}) do
                local b=_G[name..suffix]
                if b then b:Hide() end
            end
        end
        for i=1,NUM_CHAT_WINDOWS do
            local f=_G["ChatFrame"..i]
            if f then HookScript(f,"OnShow",restoreHiddenButtons) end
        end
        DFUI.ChatDock:Start()
    end)

    -- 时间戳
    callbacks.chatTimestamps = function(value)
        if value then
            chatFilters['timestamp'] = function(text,when)
                return DFUI.Tweaks.Chat:Stamp(text,when)
            end
        else
            chatFilters['timestamp'] = nil
        end
    end

    callbacks.chatTimestampColor = function()
        -- 重新应用时间戳过滤器以更新颜色
        if DFUI.tempDB.Chat.chatTimestamps then
            callbacks.chatTimestamps(true)
        end
    end

    -- URL 检测
    callbacks.chatURLDetect = function(value)
        if value then
            chatFilters['urls'] = function(text)
                return HandleURLs(text)
            end
        else
            chatFilters['urls'] = nil
        end
    end

    callbacks.chatURLColor = function()
        -- 颜色变更时无需重建，FormatURLLink 每次读取最新值
    end

    -- 频道缩写
    callbacks.chatAbbreviate = function(value)
        if value then
            AbbreviateChannels()
        else
            RestoreChannels()
        end
    end

    -- execute callbacks
    DFUI:NewCallbacks("Chat", callbacks)
    DFUI.ChatDock:Bind()
end)
