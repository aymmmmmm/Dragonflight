setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Social", {
    enabled = {true},
    classColors = {true,"checkbox",nil,nil,"社交",1,"好友、公会与查询职业色"},
})

-- DF Retail InsetFrame nineslice（复制自 tradeskill.lua:146-211，保持单文件零跨依赖）
local SOCIAL_PROF_TEX     = DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\"
local UIFRAME_CORNER_TEX  = SOCIAL_PROF_TEX .. "uiframe_corner.blp"
local UIFRAME_V_TEX       = SOCIAL_PROF_TEX .. "uiframe_v.blp"
local UIFRAME_H_TEX       = SOCIAL_PROF_TEX .. "uiframe_h.blp"
local UI_TC_CTL = {97/128, 103/128, 71/128, 77/128}
local UI_TC_CTR = {105/128, 111/128, 71/128, 77/128}
local UI_TC_CBL = {81/128, 87/128, 71/128, 77/128}
local UI_TC_CBR = {89/128, 95/128, 71/128, 77/128}
local UI_TC_L   = {31/64, 34/64, 0, 1}
local UI_TC_R   = {36/64, 39/64, 0, 1}
local UI_TC_T   = {0, 1, 116/128, 119/128}
local UI_TC_B   = {0, 1, 111/128, 114/128}

local function CreateInsetBackdrop(frame, bgAlpha)
    if bgAlpha and bgAlpha > 0 then
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        bg:SetAllPoints(frame)
        bg:SetVertexColor(0, 0, 0, bgAlpha)
    end
    local CSZ, EW = 5, 2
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
    local cBL = corner("BOTTOMLEFT",  UI_TC_CBL, -1)
    local cBR = corner("BOTTOMRIGHT", UI_TC_CBR, -1)
    local T = frame:CreateTexture(nil, "BORDER")
    T:SetTexture(UIFRAME_H_TEX); T:SetTexCoord(UI_TC_T[1], UI_TC_T[2], UI_TC_T[3], UI_TC_T[4])
    T:SetPoint("TOPLEFT", cTL, "TOPRIGHT", 0, 0)
    T:SetPoint("TOPRIGHT", cTR, "TOPLEFT", 0, 0)
    T:SetHeight(EW)
    local B = frame:CreateTexture(nil, "BORDER")
    B:SetTexture(UIFRAME_H_TEX); B:SetTexCoord(UI_TC_B[1], UI_TC_B[2], UI_TC_B[3], UI_TC_B[4])
    B:SetPoint("BOTTOMLEFT", cBL, "BOTTOMRIGHT", 0, 0)
    B:SetPoint("BOTTOMRIGHT", cBR, "BOTTOMLEFT", 0, 0)
    B:SetHeight(EW)
    local L = frame:CreateTexture(nil, "BORDER")
    L:SetTexture(UIFRAME_V_TEX); L:SetTexCoord(UI_TC_L[1], UI_TC_L[2], UI_TC_L[3], UI_TC_L[4])
    L:SetPoint("TOPLEFT", cTL, "BOTTOMLEFT", 0, 0)
    L:SetPoint("BOTTOMLEFT", cBL, "TOPLEFT", 0, 0)
    L:SetWidth(EW)
    local R = frame:CreateTexture(nil, "BORDER")
    R:SetTexture(UIFRAME_V_TEX); R:SetTexCoord(UI_TC_R[1], UI_TC_R[2], UI_TC_R[3], UI_TC_R[4])
    R:SetPoint("TOPRIGHT", cTR, "BOTTOMRIGHT", 0, 0)
    R:SetPoint("BOTTOMRIGHT", cBR, "TOPRIGHT", 0, 0)
    R:SetWidth(EW)
    -- 导出 {texture, 文件路径, UV表} 供 /dftexfix heal 重设（TGA 偶发缺图止血）
    frame.dfBorderTex = {
        {cTL, UIFRAME_CORNER_TEX, UI_TC_CTL}, {cTR, UIFRAME_CORNER_TEX, UI_TC_CTR},
        {cBL, UIFRAME_CORNER_TEX, UI_TC_CBL}, {cBR, UIFRAME_CORNER_TEX, UI_TC_CBR},
        {T, UIFRAME_H_TEX, UI_TC_T}, {B, UIFRAME_H_TEX, UI_TC_B},
        {L, UIFRAME_V_TEX, UI_TC_L}, {R, UIFRAME_V_TEX, UI_TC_R},
    }
end

DFUI:NewMod("Social", 5, function()
    DFUI_Libs.libunitscan:Start()
    -- Keep the entire window above MEDIUM chat controls even when KeepPanelOrder
    -- skips the native Raise. GuildControlPopupFrame is parented to UIParent.
    FriendsFrame:SetFrameStrata("HIGH")
    if GuildControlPopupFrame then GuildControlPopupFrame:SetFrameStrata("HIGH") end
    DFUI.KeepPanelOrder(FriendsFrame)
    local socialRefresh={}
    -- Register only the lists actually created by this client.
    local function refreshSocialColors()
        for _,refresh in ipairs(socialRefresh) do refresh() end
    end
    DFUI:NewCallbacks("Social",{classColors=refreshSocialColors})
    local key="Colors_colorRefresh_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],refreshSocialColors)

    -- 三页共享本地化职业名；跨语言好友缓存仍需识别中英文名。
    local classTokens = {
        ["战士"]="WARRIOR", ["法师"]="MAGE", ["猎人"]="HUNTER", ["盗贼"]="ROGUE",
        ["牧师"]="PRIEST", ["术士"]="WARLOCK", ["萨满祭司"]="SHAMAN",
        ["德鲁伊"]="DRUID", ["圣骑士"]="PALADIN",
        Warrior="WARRIOR", Mage="MAGE", Hunter="HUNTER", Rogue="ROGUE",
        Priest="PRIEST", Warlock="WARLOCK", Shaman="SHAMAN", Druid="DRUID", Paladin="PALADIN",
    }
    -- Old clients may lack the global class tables. The project dictionary
    -- is localized in the name -> token direction, while /who needs the reverse.
    local queryClasses={}
    if GetLocale()=="zhTW" then
        queryClasses={WARRIOR="戰士",MAGE="法師",HUNTER="獵人",ROGUE="盜賊",
            PRIEST="牧師",WARLOCK="術士",SHAMAN="薩滿",DRUID="德魯伊",PALADIN="聖騎士"}
        for id,name in pairs(queryClasses) do classTokens[name]=id end
        classTokens["薩滿祭司"]="SHAMAN"
    else
        for name,id in pairs(DFUI_Libs.class or {}) do queryClasses[id]=name end
    end
    for _,names in pairs({LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE}) do
        for token,name in pairs(names) do classTokens[name]=token end
    end
    local function getClassColor(class, friend)
        local token = classTokens[class] or (DFUI_Libs.class and DFUI_Libs.class[class]) or class
        local c = DFUI.Tweaks:SocialColor(token)
        if c then return c.r, c.g, c.b, c end
        if friend then return 1, 1, 1 end
        return unpack(DFUI.Typography.pale)
    end
    -- 包装 _G.UnitPopup_OnUpdate 加 nil unit 守卫
    -- 根因 1：vanilla UnitPopup_OnUpdate 内部 CheckInteractDistance(unit,...)，unit=nil 时报 Usage 错
    -- 根因 2：setfenv 后 `UnitPopup_OnUpdate = X` 只写到 DFUI.env 不写 _G（metatable 无 __newindex）
    --        必须显式 _G.UnitPopup_OnUpdate = X 才能替换 vanilla 全局函数
    if _G and _G.UnitPopup_OnUpdate then
        local _origOnUpdate = _G.UnitPopup_OnUpdate
        _G.UnitPopup_OnUpdate = function(elapsed)
            local menuName = UIDROPDOWNMENU_OPEN_MENU
            local menu = menuName and getglobal and getglobal(menuName)
            if not (menu and menu.unit) then return end  -- 无 unit 跳过距离检查
            _origOnUpdate(elapsed)
        end
        -- 把已注册的 OnUpdate handler 替换为新版（DropDownList1/2 之前可能引用旧 _origOnUpdate）
        if DropDownList1 and DropDownList1:GetScript("OnUpdate") == _origOnUpdate then
            DropDownList1:SetScript("OnUpdate", _G.UnitPopup_OnUpdate)
        end
        if DropDownList2 and DropDownList2:GetScript("OnUpdate") == _origOnUpdate then
            DropDownList2:SetScript("OnUpdate", _G.UnitPopup_OnUpdate)
        end
    end

    FriendsFrameTopLeft:Hide()
    FriendsFrameTopRight:Hide()
    FriendsFrameBottomLeft:Hide()
    FriendsFrameBottomRight:Hide()

    FriendsFrameTab1:Hide()
    FriendsFrameTab2:Hide()
    FriendsFrameTab3:Hide()
    FriendsFrameTab4:Hide()
    FriendsFrameCloseButton:Hide()

    FriendsFrame:SetWidth(504)
    FriendsFrame:SetHeight(662)
    local customBg = DFUI.CreatePaperDollFrame("DFUI_FriendsBg", FriendsFrame, 460, 575, 2)
    customBg:SetPoint("TOPLEFT", FriendsFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", FriendsFrame, "BOTTOMRIGHT", -32, 75)
    customBg:SetFrameLevel(FriendsFrame:GetFrameLevel() + 1)
    customBg.Bg:SetDrawLayer("BACKGROUND", -1)

    -- 老客户端可能尚未索引新 BLP。保留原生卷轴作底图，避免金环内只剩黑底。
    local scrollIcon="Interface\\FriendsFrame\\FriendsFrameScrollIcon"
    for _,region in ipairs({FriendsFrame:GetRegions()}) do
        if region:GetObjectType()=="Texture" and string.find(region:GetTexture() or "","FriendsFrameScrollIcon") then
            scrollIcon=region:GetTexture()
            region:Hide()
            region:SetAlpha(0)
        end
    end
    local emblem=CreateFrame("Frame",nil,customBg)
    emblem:SetWidth(70); emblem:SetHeight(70)
    -- 金环压住方形窗角，避免左上方露出金属尖角。
    emblem:SetPoint("CENTER",customBg,"TOPLEFT",26,-21)
    local disk=emblem:CreateTexture(nil,"BACKGROUND")
    disk:SetTexture(DFUI:GetInfoOrCons("media").."map\\circleraid.tga")
    disk:SetVertexColor(0,0,0)
    disk:SetAllPoints(emblem)
    emblem.fallback=emblem:CreateTexture(nil,"BORDER")
    emblem.fallback:SetTexture(scrollIcon)
    emblem.fallback:SetWidth(62); emblem.fallback:SetHeight(62)
    emblem.fallback:SetPoint("CENTER",emblem,"CENTER",0,0)
    emblem.icon=emblem:CreateTexture(nil,"ARTWORK")
    emblem.icon:SetAllPoints(emblem)
    emblem.ring=DFUI.AddPortraitRing(emblem.icon,emblem,78)
    customBg.dfEmblem=emblem

    if GuildInfoFrame then
        DFUI.StylePanelTitle(GuildInfoFrame, GuildInfoTitle, nil, {centerY = 21})
    end
    if FriendsFrameTitleText then FriendsFrameTitleText:Hide() end
    local title = customBg:CreateFontString(nil, "OVERLAY")
    DFUI.StylePanelTitle(customBg, title)
    title:SetText(DFUI.L("好友名单"))

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(FriendsFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    local friendsInset = DFUI.CreateRetailInset(customBg, {
        name         = "DFUI_FriendsInset",
        anchors      = {10, -102, -10, 103},
        followFrames = IgnoreListFrame and {FriendsListFrame, IgnoreListFrame} or {FriendsListFrame},
    })

    local whoInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_WhoInset",
        anchors     = {10, -68, -10, 112},
        followFrame = WhoFrame,
    })
    -- 仅接管本页提交的请求，保留聊天命令和其他插件的路由。
    local whoBtnRefresh, startQuery, lastWho, whoQueryButton
    local function remainingWho()
        local cooldown = tonumber(_G.DFUI_WHO_CD) or 5
        return lastWho and math.max(0, math.ceil(cooldown - (GetTime() - lastWho))) or 0
    end
    local shownSeconds
    local function updateWhoCooldown()
        local seconds = remainingWho()
        if seconds == shownSeconds and seconds > 0 then return end
        shownSeconds = seconds
        if whoQueryButton then whoQueryButton:SetEnabledDF(seconds == 0) end
        whoBtnRefresh:SetLabel(seconds > 0 and (DFUI.L("刷新").." "..seconds..DFUI.L("秒")) or DFUI.L("刷新"))
        whoBtnRefresh:SetEnabledDF(seconds == 0)
        if seconds == 0 then whoBtnRefresh:SetScript("OnUpdate", nil) end
    end
    local function dfuiTryWho(text)
        if not SendWho or not whoBtnRefresh or remainingWho() > 0 then return end
        lastWho = GetTime()
        if startQuery then startQuery() end
        if SetWhoToUI then SetWhoToUI(1) end
        SendWho(text)
        whoBtnRefresh:SetScript("OnUpdate", updateWhoCooldown)
        updateWhoCooldown()
    end
    if WhoFrameEditBox then WhoFrameEditBox:Hide() end

    local guildInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_GuildInset",
        anchors     = {10, -136, -10, 79},
        followFrame = GuildFrame,
    })
    local raidInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_RaidInset",
        anchors     = {10, -90, -10, 45},
        followFrame = RaidFrame,
    })

    -- Tab 切换显隐兜底：显式 Show 本页 inset / Hide 其余，不纯依赖 vanilla OnShow/OnHide hook 链
    -- （hook 前段报错或被其他插件覆盖时 inset 会滞留错误状态）。幂等、仅点 tab 时执行
    local socialInsets = {friendsInset, whoInset, guildInset, raidInset}
    local titles={"好友名单","名单列表","公会","团队"}
    local function setPage(index)
        title:SetText(DFUI.L(titles[index]))
        local art=index==4 and "ui-lfr-portrait" or "battlenet-portrait"
        if emblem.art~=art then
            emblem.icon:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\df\\social\\"..art..".blp")
            emblem.art=art
        end
    end
    setPage(1)
    for _,inset in ipairs(socialInsets) do
        inset.bg:SetVertexColor(.65,.74,.82)
    end
    for i,ins in ipairs(socialInsets) do
        local index=i
        HookScript(ins,"OnShow",function() setPage(index) end)
    end
    local function showOnlyInset(active)
        for i = 1, 4 do
            local ins = socialInsets[i]
            if ins then
                if ins == active then ins:Show(); setPage(i) else ins:Hide() end
            end
        end
    end
    local function reanchorScrollFrames()
        if FriendsFrameFriendsScrollFrame then
            FriendsFrameFriendsScrollFrame:ClearAllPoints()
            FriendsFrameFriendsScrollFrame:SetPoint("TOPLEFT",     friendsInset, "TOPLEFT",      6, -4)
            FriendsFrameFriendsScrollFrame:SetPoint("BOTTOMRIGHT", friendsInset, "BOTTOMRIGHT", -24,  4)
        end
        if FriendsFrameIgnoreScrollFrame then
            FriendsFrameIgnoreScrollFrame:ClearAllPoints()
            FriendsFrameIgnoreScrollFrame:SetPoint("TOPLEFT",     friendsInset, "TOPLEFT",      6, -4)
            FriendsFrameIgnoreScrollFrame:SetPoint("BOTTOMRIGHT", friendsInset, "BOTTOMRIGHT", -24,  4)
        end
        -- vanilla button 链锚保留（DFUI row 系统不依赖，留给共存插件 / fallback 路径）
        if FriendsFrameFriendButton1 then
            FriendsFrameFriendButton1:ClearAllPoints()
            FriendsFrameFriendButton1:SetPoint("TOPLEFT", FriendsFrameFriendsScrollFrame, "TOPLEFT", 0, 0)
        end
        if FriendsFrameIgnoreButton1 then
            FriendsFrameIgnoreButton1:ClearAllPoints()
            FriendsFrameIgnoreButton1:SetPoint("TOPLEFT", FriendsFrameIgnoreScrollFrame, "TOPLEFT", 0, 0)
        end
        if WhoListScrollFrame and whoInset then
            WhoListScrollFrame:ClearAllPoints()
            WhoListScrollFrame:SetPoint("TOPLEFT",     whoInset, "TOPLEFT",      6, -4)
            WhoListScrollFrame:SetPoint("BOTTOMRIGHT", whoInset, "BOTTOMRIGHT", -24,  4)
        end
        if GuildListScrollFrame and guildInset then
            GuildListScrollFrame:ClearAllPoints()
            GuildListScrollFrame:SetPoint("TOPLEFT",     guildInset, "TOPLEFT",      6,  -4)
            GuildListScrollFrame:SetPoint("BOTTOMRIGHT", guildInset, "BOTTOMRIGHT", -24, 24)
        end
    end
    reanchorScrollFrames()

    if FriendsFrameIgnorePlayerButton and FriendsFrameStopIgnoreButton then
        FriendsFrameIgnorePlayerButton:SetFrameLevel(friendsInset:GetFrameLevel()+3)
        FriendsFrameStopIgnoreButton:SetFrameLevel(friendsInset:GetFrameLevel()+3)
        FriendsFrameIgnorePlayerButton:ClearAllPoints()
        FriendsFrameIgnorePlayerButton:SetPoint("BOTTOMRIGHT", customBg, "BOTTOM", -4, 10)
        FriendsFrameStopIgnoreButton:ClearAllPoints()
        FriendsFrameStopIgnoreButton:SetPoint("BOTTOMLEFT", customBg, "BOTTOM", 4, 10)
    end
    -- 社交面板 4 条 vanilla 滚动条（好友/屏蔽/查找/公会）统一隐藏，视觉+交互全部交给
    -- DF minimal 滚动条（friendScrollbar / ignoreScrollbar / whoScrollbar / guildScrollbar）。
    -- 隐藏手法：alpha0 + EnableMouse(false) 保活，**不 Hide frame** ——
    -- 屏蔽页保留原生 FauxScrollFrame。箭头、滚轮和拖动都通过原生滑块的 SetValue 更新名单。
    local function hideVanillaSB(sbName)
        local sb = getglobal(sbName)
        if not sb then return end
        sb._dfScrollSkinned = true   -- 抢先占位，挡 scrollbar.lua 的 SkinScrollbar
        sb:SetAlpha(0); sb:EnableMouse(false)
        local up   = getglobal(sbName.."ScrollUpButton")
        local down = getglobal(sbName.."ScrollDownButton")
        if up   then up._dfScrollSkinned   = true; up:EnableMouse(false)   end
        if down then down._dfScrollSkinned = true; down:EnableMouse(false) end
    end
    local vanillaSBNames = {
        "FriendsFrameFriendsScrollFrameScrollBar",
        "FriendsFrameIgnoreScrollFrameScrollBar",
        "WhoListScrollFrameScrollBar",
        "GuildListScrollFrameScrollBar",
    }
    for i = 1, table.getn(vanillaSBNames) do
        local nm = vanillaSBNames[i]
        local sb = getglobal(nm)
        if sb and sb.GetScript then
            hideVanillaSB(nm)
            HookScript(sb, "OnShow", function() hideVanillaSB(nm) end)
        end
    end

    -- ScrollFrame 自身的边框/凹槽纹理（不在 ScrollBar 子树中），单独清掉
    local function nukeScrollFrameRegions(sf)
        if not sf then return end
        local regions = {sf:GetRegions()}
        for j = 1, table.getn(regions) do
            local r = regions[j]
            if r.SetTexture then r:SetTexture(nil) end
            if r.Hide then r:Hide() end
        end
    end
    nukeScrollFrameRegions(FriendsFrameFriendsScrollFrame)
    nukeScrollFrameRegions(FriendsFrameIgnoreScrollFrame)
    nukeScrollFrameRegions(WhoListScrollFrame)
    nukeScrollFrameRegions(GuildListScrollFrame)

    local function hideNativeMenu()
        -- 1.12 的一级菜单在各面板之间共用，快捷键切页不能关闭其他窗口的菜单。
        if HideDropDownMenu and UIDROPDOWNMENU_OPEN_MENU=="FriendsDropDown" then
            HideDropDownMenu(1)
        end
    end
    local guildChoices
    local function hideDropDown()
        if guildChoices then guildChoices:Hide() end
        hideNativeMenu()
    end
    HookScript(FriendsFrame,"OnHide",hideDropDown)

    -- 四页固定使用 460 × 575，原生控件仍以 FriendsFrame 为父级。
    local style = DFUI.Typography
    local art = SOCIAL_PROF_TEX
    local recipe = art.."recipe\\"
    local function place(f,parent,x,y,w,h)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        f:SetWidth(w)
        f:SetHeight(h)
        return f
    end
    local function text(parent,x,y,w,h,role,align,size)
        local fs=style.Apply(parent:CreateFontString(nil,"OVERLAY"),role,nil,nil,size)
        fs:SetJustifyH(align or "LEFT")
        fs:SetJustifyV("MIDDLE")
        if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(false) end
        return place(fs,parent,x,y,w,h)
    end
    -- Flatten only visible labels, never the stored note or the native drag data.
    local function singleLine(value)
        if value and string.find(value,"[\r\n\t]") then return (string.gsub(value,"[\r\n\t]+"," ")) end
        return value or ""
    end
    local function fit(fs,value,width)
        fs:SetText(DFUI.TruncateToWidth(singleLine(value),width,fs))
    end
    local function paint(parent,layer,r,g,b,a)
        local t=parent:CreateTexture(nil,layer)
        t:SetTexture(r,g,b,a)
        t:SetAllPoints(parent)
        return t
    end
    local function icon(parent,x,y,size)
        return place(parent:CreateTexture(nil,"ARTWORK"),parent,x,y,size,size)
    end
    -- Put the thin neutral trim on its own layer. Never crop the portrait or
    -- class atlas to the trim's texture coordinates.
    local function framedIcon(parent,x,y,size)
        local picture=icon(parent,x,y,size)
        local rim=place(parent:CreateTexture(nil,"OVERLAY"),parent,x-1,y-1,size+2,size+2)
        DFUI.ItemArt.Border(rim,1)
        rim:SetAlpha(.96)
        return picture,rim
    end
    local function display(obj,on)
        if on then obj:Show() else obj:Hide() end
    end
    local function mute(obj)
        if obj then obj:SetAlpha(0); obj:EnableMouse(false) end
    end
    local function matches(q,s)
        return q=="" or (s and string.find(string.lower(s),q,1,true))
    end
    local function trim(s)
        return (string.gsub(s or "","^%s*(.-)%s*$","%1"))
    end
    local function tip(owner,head,body,action,note)
        if GameTooltip then DFUI.tools.ShowPanelTip(owner,"ANCHOR_RIGHT",head,body,action,note) end
    end
    local function tooltip(b,show)
        HookScript(b,"OnEnter",function() b.socialHovered=true; show() end)
        local function leave()
            b.socialHovered=nil
            if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end
        HookScript(b,"OnLeave",leave)
        HookScript(b,"OnHide",leave)
        b.updateTip=function() if b.socialHovered then show() end end
    end

    -- Offline records and search history belong to this character, independent of profiles.
    local function socialDB()
        _G.DFUI_CharacterDB=_G.DFUI_CharacterDB or {}
        local db=_G.DFUI_CharacterDB
        if type(db.social)~="table" then db.social={} end
        for _,k in ipairs({"notes","stars","recent","queries","folded"}) do
            if type(db.social[k])~="table" then db.social[k]={} end
        end
        return db.social
    end
    local db=socialDB()
    local classes={"战士","法师","牧师","盗贼","猎人","圣骑士","德鲁伊","术士","萨满祭司"}
    local function token(class)
        return classTokens[class] or (DFUI_Libs.class and DFUI_Libs.class[class]) or class
    end
    local function classIcon(tex,class)
        -- The client has the square version of DFUI's class atlas, including shaman.
        local coords=DFUI_CLASS_ICON_COORDS[token(class)]
        if coords then
            tex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
            tex:SetTexCoord(unpack(coords))
        else
            tex:SetTexture("Interface\\CharacterFrame\\TempPortrait")
            tex:SetTexCoord(.055,.945,.055,.945)
        end
    end
    -- Friend and guild rosters do not include a portrait. Only draw a live
    -- portrait for a visible player with an exact name match.
    local function portrait(tex,name,class,online)
        if online and SetPortraitTexture and UnitIsPlayer and UnitIsVisible and GetNumRaidMembers and GetNumPartyMembers then
            local function matchesUnit(unit)
                return UnitExists(unit) and UnitIsPlayer(unit) and UnitName(unit)==name and UnitIsVisible(unit)
            end
            local unit
            if matchesUnit("target") then unit="target"
            elseif matchesUnit("player") then unit="player"
            else
                local raidCount=GetNumRaidMembers()
                local prefix=raidCount>0 and "raid" or "party"
                for i=1,(raidCount>0 and raidCount or GetNumPartyMembers()) do
                    local id=prefix..i
                    if matchesUnit(id) then unit=id; break end
                end
            end
            if unit then
                tex:SetTexCoord(0,1,0,1)
                SetPortraitTexture(tex,unit)
                return
            end
        end
        classIcon(tex,class)
    end
    local function classOptions()
        local a={"全部职业"}
        for _,cn in ipairs(classes) do table.insert(a,cn) end
        return a
    end
    local function action(parent,number,label,fn)
        local b=DFUI.CreateActionButton(parent,104,label,fn,27)
        b:SetPoint("BOTTOM",customBg,"BOTTOM",(number-2.5)*110,10)
        return b
    end
    -- These controls contain labels, chevrons or class icons. A highlight
    -- texture would draw over all three. Keep press feedback underneath.
    local function controlFeedback(b,area)
        local fill=area or paint(b,"BORDER",.8,.67,.3,.14)
        if area then
            fill:SetDrawLayer("BORDER")
            fill:SetAlpha(1)
            fill:SetTexture(.8,.67,.3,.14)
        end
        fill:SetBlendMode("BLEND")
        fill:Hide()
        b.dfFeedback=fill
        local function reset()
            fill:Hide()
            fill:SetTexture(.8,.67,.3,.14)
        end
        HookScript(b,"OnEnter",function() fill:Show() end)
        HookScript(b,"OnLeave",reset)
        HookScript(b,"OnHide",reset)
        HookScript(b,"OnMouseDown",function()
            if arg1=="LeftButton" then fill:SetTexture(.65,.44,.12,.36) end
        end)
        HookScript(b,"OnMouseUp",function() fill:SetTexture(.8,.67,.3,.14) end)
    end
    local function box(parent,name,x,y,w,h)
        local b=CreateFrame("Button",name,parent)
        place(b,customBg,x,y,w,h)
        CreateInsetBackdrop(b,.66)
        controlFeedback(b)
        b.label=text(b,4,0,w-8,h,"value","CENTER")
        return b
    end
    local function menu(owner,items,selected,choose,raw)
        hideDropDown()
        FriendsDropDown.displayMode="MENU"
        FriendsDropDown.initialize=function(level)
            local n=table.getn(items)
            local page=16
            local function add(value,i)
                UIDropDownMenu_AddButton({text=raw and value or DFUI.L(value),checked=selected==value,notCheckable=not selected and 1 or nil,
                    func=function() hideDropDown(); choose(value,i) end},level)
            end
            -- The 1.12 menu has only 40 buttons per level. Keep long zone lists on screen.
            if n<=page then
                for i,value in ipairs(items) do add(value,i) end
            elseif level==2 then
                local first=tonumber(UIDROPDOWNMENU_MENU_VALUE)
                if first then
                    for i=first,math.min(n,first+page-1) do add(items[i],i) end
                end
            else
                add(items[1],1)
                for i=2,n,page do
                    local last=math.min(n,i+page-1)
                    local label=items[i]
                    if last>i then label=label.." … "..items[last] end
                    UIDropDownMenu_AddButton({text=label,notCheckable=1,hasArrow=1,value=i},1)
                end
            end
        end
        ToggleDropDownMenu(1,nil,FriendsDropDown,owner:GetName(),0,0)
    end
    local function arrowFor(b,x)
        -- Use the same shallow chevron as the retail scrollbar, without its right padding.
        local arrow=place(b:CreateTexture(nil,"ARTWORK"),b,x,(b:GetHeight()-6)/2,10,6)
        arrow:SetTexture(DFUI:GetInfoOrCons("tex").."interface\\buttons\\minimal-sb-arrow-down.tga")
        arrow:SetTexCoord(0,29/32,0,1)
        b.arrow=arrow
    end
    local function choiceLabel(b,w,items,changed)
        b.label:SetJustifyH("LEFT")
        place(b.label,b,8,0,w-29,27)
        arrowFor(b,w-17)
        function b:Select(v,silent)
            self.value=v
            if self.popup then self.selectedValue=v end
            fit(self.label,DFUI.L(v),w-29)
            if self.updateTip then self.updateTip() end
            if not silent then changed(v) end
        end
        b:Select(items[1],true)
        tooltip(b,function()
            local label=DFUI.L(b.value)
            if b.label:GetText()~=label then tip(b,label)
            elseif GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end)
    end
    local function choice(parent,name,x,y,w,items,changed)
        local b=box(parent,name,x,y,w,27)
        choiceLabel(b,w,items,changed)
        b:SetScript("OnClick",function()
            if b.beforeOpen then b.beforeOpen() end
            menu(b,items,b.value,function(v) b:Select(v) end)
        end)
        return b
    end
    local function search(parent,name,x,y,w,hint,changed,h)
        h=h or 27
        local frame=place(CreateFrame("Frame",nil,parent),customBg,x,y,w,h)
        local edit=place(CreateFrame("EditBox",name,frame),frame,5,0,w-5,h)
        edit:SetAutoFocus(false)
        local ghost,clear=DFUI.StylePanelSearch(edit,style.body)
        edit:SetTextInsets(19,23,0,0)
        for _,part in ipairs({edit.capLeft,edit.center,edit.capRight}) do part:SetHeight(h) end
        edit.glass:SetWidth(13); edit.glass:SetHeight(13)
        ghost:ClearAllPoints()
        ghost:SetPoint("LEFT",edit,"LEFT",19,0)
        ghost:SetWidth(w-47)
        ghost:SetJustifyH("LEFT")
        fit(ghost,hint,w-47)
        local function clearSearch()
            if edit:GetText()~="" then edit:SetText("") end
            edit:ClearFocus()
        end
        clear:SetScript("OnClick",clearSearch)
        edit:SetScript("OnTextChanged",function()
            local q=edit:GetText() or ""
            display(ghost,q=="")
            display(clear,q~="")
            if changed then changed(string.lower(trim(q))) end
        end)
        edit:SetScript("OnEscapePressed",clearSearch)
        edit:SetScript("OnHide",function() edit:ClearFocus() end)
        return edit
    end
    local function selection(row,glow)
        glow:SetTexture(1,1,1,1)
        glow:SetBlendMode("BLEND")
        glow:SetDrawLayer("BORDER")
        glow:SetGradientAlpha("HORIZONTAL",.62,.46,.09,.66,.39,.32,.12,.46)
        local edge=row:CreateTexture(nil,"OVERLAY")
        edge:SetPoint("TOPLEFT",row,"TOPLEFT",0,0)
        edge:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0)
        edge:SetWidth(2)
        edge:SetTexture(1,.85,.35,.98)
        edge:Hide()
        return edge
    end
    -- HIGHLIGHT is above the text and the stock row uses ADD. A later alpha
    -- change can turn its white gradient into a solid wash on the 1.12 client.
    -- Keep both fills below ARTWORK and OVERLAY. Gold always wins over hover.
    local function hoverFill(row,fill,selected,child)
        fill:SetDrawLayer("BORDER")
        fill:SetBlendMode("BLEND")
        fill:SetAlpha(1)
        fill:SetTexture(.16,.30,.44,.62)
        fill:Hide()
        local hovered
        local function sync()
            local active=selected:IsShown()
            display(fill,hovered and not active)
            -- A filtered raid member must remain readable under the pointer
            -- and while targeted. Restore the current filter on leave.
            if row.dfRosterAlpha then
                row:SetAlpha((hovered or active or row==MOVING_RAID_MEMBER) and 1 or row.dfRosterAlpha)
            end
        end
        local function watch(owner)
            HookScript(owner,"OnEnter",function() hovered=owner; sync() end)
            local function leave()
                if hovered==owner then hovered=nil; sync() end
            end
            HookScript(owner,"OnLeave",leave)
            HookScript(owner,"OnHide",leave)
        end
        watch(row)
        if child then watch(child) end
        row.syncSocialHover=sync
        row.watchSocialHover=watch
    end
    local function nativeRowFeedback(b,child)
        local native=b:GetHighlightTexture()
        if native then native:SetAlpha(0) end
        b.dfHighlight=paint(b,"BORDER",1,1,1,1)
        b.dfHighlight:Hide()
        b.dfEdge=selection(b,b.dfHighlight)
        b.dfHover=b:CreateTexture(nil,"BORDER")
        b.dfHover:SetAllPoints(b)
        hoverFill(b,b.dfHover,b.dfHighlight,child)
    end
    local function skinRow(row)
        DFUI.GuardPanelPress(row,function(b) return b.name end)
        local stripe=paint(row,"BACKGROUND",.6,.68,.78,.027)
        row.stripe=stripe
        row.edge=selection(row,row.sel)
        hoverFill(row,row.hover,row.sel)
        tooltip(row,function()
            if not row.name or not GameTooltip then return end
            local detail=row.guildIdx and GuildMemberDetailFrame
            if detail and detail:IsVisible() then
                -- The open card already describes this member. A right-side
                -- tooltip otherwise covers the card again on every refresh.
                if row.sel:IsShown() then
                    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
                    return
                end
                if not detail.dfOnLeft then
                    DFUI.tools.ShowPanelTip(row,"ANCHOR_LEFT",row.name,row.detail,row.extra,row.hint)
                    return
                end
            end
            tip(row,row.name,row.detail,row.extra,row.hint)
        end)
    end
    local function finishRow(row,idx,selected)
        display(row.stripe,math.mod(idx,2)==0)
        row:SetSelected(selected)
        row.syncSocialHover()
        display(row.edge,selected)
        row:Show()
        row.updateTip()
    end
    local offlineAlpha=.8
    local function levelCell(fs,level,online)
        level=tonumber(level)
        fs:SetText(level and level>0 and level or "")
        -- A roster level is a player attribute, independent of quest difficulty.
        fs:SetTextColor(style.Color("rowSub",not online and "disabled" or nil))
    end
    local function titleCell(row,name,class,online,w,friend)
        local r,g,b=getClassColor(class,friend)
        classIcon(row.icon,class)
        row.icon:SetAlpha(online and 1 or .68)
        row.iconRim:SetAlpha(online and .96 or .55)
        if row.icon.SetDesaturated then row.icon:SetDesaturated(not online) end
        fit(row.title,name,w)
        row.title:SetTextColor(r,g,b,online and 1 or offlineAlpha)
        row.name,row.online=name,online
        return r,g,b
    end
    local function bindWheel(region,move)
        region:EnableMouseWheel(true)
        region:SetScript("OnMouseWheel",function() move(-(arg1 or 0)) end)
    end
    local function scrollSkin(parent,move)
        local bar=DFUI.CreateMinimalScrollbar(parent,parent,{
            -- 15 units remain after the row. Keep even the arrow hit box inside.
            xOffset=-1.5,width=17,arrowH=10,scale=.72,topInset=8,botInset=8,gap=7,arrowTopPad=0,arrowBotPad=0,
            onScrollDelta=function(d) move(d) end,onScrollAbs=function(r) move(nil,r) end,
        })
        bindWheel(bar,move)
        bar:Hide()
        return bar
    end
    local function newScrollbar(parent,move)
        local bar=scrollSkin(parent,move)
        bindWheel(parent,move)
        parent.scrollbar=bar
        return bar
    end
    local function pageOffset(old,d,r,max)
        return math.max(0,math.min(max,r and math.floor(r*max+.5) or old+(d or 0)))
    end
    local function headerLine(parent)
        local bar=place(CreateFrame("Frame",nil,parent),parent,3,2,434,25)
        paint(bar,"BACKGROUND",.13,.1,.07,.62)
        local edge=paint(bar,"BORDER",.57,.47,.27,.5)
        place(edge,bar,0,24,434,1)
    end
    local function caption(parent,txt)
        local right=text(parent,0,0,144,21,"note","RIGHT")
        right:ClearAllPoints()
        right:SetPoint("RIGHT",customBg,"TOPRIGHT",-30,-11)
        right:SetText(txt or "")
        return right
    end
    local function emptyMessage(parent)
        local msg=text(parent,0,0,393,40,"note","CENTER")
        msg:ClearAllPoints()
        msg:SetPoint("CENTER",parent,"CENTER",0,0)
        msg:Hide()
        parent.empty=msg
        local reset=CreateFrame("Button",nil,parent)
        reset:SetWidth(96); reset:SetHeight(24)
        reset:SetPoint("TOP",msg,"BOTTOM",0,0)
        reset:SetFrameLevel(parent:GetFrameLevel()+6)
        local label=text(reset,0,0,96,24,"subTab","CENTER")
        label:SetText(DFUI.L("重置筛选"))
        controlFeedback(reset)
        reset:Hide()
        parent.emptyReset=reset
        return msg
    end

    local guildTab
    customBg.tabInset=5
    customBg:AddTab(DFUI.L("好友"), function()
        hideDropDown()
        FriendsFrame.selectedTab = 1
        FriendsFrame_ShowSubFrame(FriendsFrame.showFriendsList and "FriendsListFrame" or "IgnoreListFrame")
        PanelTemplates_SetTab(FriendsFrame, 1)
        FriendsFrame_Update()
        showOnlyInset(friendsInset)
        -- 覆盖"重复点同一 Tab，inset 已 Show 不再触发 OnShow"路径
    end, 104, 10)

    customBg:AddTab(DFUI.L("查询"), function()
        hideDropDown()
        FriendsFrame.selectedTab = 2
        FriendsFrame_ShowSubFrame("WhoFrame")
        PanelTemplates_SetTab(FriendsFrame, 2)
        FriendsFrame_Update()
        showOnlyInset(whoInset)
    end, 104, 10)

    guildTab = customBg:AddTab(DFUI.L("公会"), function()
        hideDropDown()
        FriendsFrame.selectedTab = 3
        FriendsFrame_ShowSubFrame("GuildFrame")
        PanelTemplates_SetTab(FriendsFrame, 3)
        FriendsFrame_Update()
        showOnlyInset(guildInset)
    end, 104, 10)

    local function UpdateGuildTab()
        if IsInGuild() then
            guildTab:Enable()
        else
            guildTab:Disable()
        end
    end
    UpdateGuildTab()

    -- 公会 Tab 禁用时降级到好友 Tab，防止脚本调用绕过 EnableMouse(0)
    local function safeTabClick(tabIndex)
        if tabIndex == 3 and not IsInGuild() then tabIndex = 1 end
        local selectedTab = customBg.Tabs[tabIndex]
        if selectedTab then
            if selectedTab==customBg.selectedTab then selectedTab.dfActivate()
            else selectedTab:GetScript("OnClick")() end
        end
    end

    -- 公会名册更新时实时同步 Tab 禁用态（面板打开期间入退会场景）
    local guildEventFrame = CreateFrame("Frame")
    guildEventFrame:RegisterEvent("PLAYER_GUILD_UPDATE")
    guildEventFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
    guildEventFrame:SetScript("OnEvent", function()
        UpdateGuildTab()
        if FriendsFrame:IsVisible() and customBg.selectedTab == guildTab and not IsInGuild() then
            safeTabClick(1)
        end
    end)

    -- 原生 FauxScrollFrame 用 IGNORES_TO_DISPLAY 计算末页偏移，排版必须用相同行数。
    local function fitButtonHeights()
        local sf = FriendsFrameIgnoreScrollFrame
        if not sf or not IgnoreListFrame or not IgnoreListFrame:IsVisible() then return end
        local top, bottom = friendsInset:GetTop(), friendsInset:GetBottom()
        local height = top and bottom and top-bottom-8 or sf:GetHeight()
        local count = IGNORES_TO_DISPLAY or 20
        local selected=GetSelectedIgnore and GetSelectedIgnore() or FriendsFrame.selectedIgnore
        if not height or height <= 0 or count <= 0 then return end
        for i = 1, count do
            local b = _G["FriendsFrameIgnoreButton"..i]
            if b then
                if not b.dfHover then
                    nativeRowFeedback(b)
                    DFUI.GuardPanelPress(b,function(button) return GetIgnoreName(button:GetID()) end)
                    b:SetWidth(419)
                end
                -- FauxScrollFrame assigns the absolute ignore index to the ID.
                local active=selected and selected>0 and b:GetID()==selected
                display(b.dfHighlight,active)
                display(b.dfEdge,active)
                b.syncSocialHover()
                b:SetFrameLevel(friendsInset:GetFrameLevel()+2)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, -(i-1)*height/count)
                b:SetHeight(height/count)
            end
        end
    end

    -- 合并同一帧的事件、原生刷新与切页。滚动仍立即绘制。
    local function queueVisible(inset, refresh)
        local worker = CreateFrame("Frame", nil, inset)
        local function flush()
            worker:SetScript("OnUpdate", nil)
            if inset:IsVisible() then refresh() end
        end
        local function queue()
            if inset:IsVisible() then worker:SetScript("OnUpdate", flush) end
        end
        HookScript(inset, "OnShow", queue)
        return queue, worker
    end

    -- 行会被滚动复用，菜单动作只捕获打开菜单时的名字。
    local function invite(name)
        if InviteUnit then InviteUnit(name) elseif InviteByName then InviteByName(name) end
    end
    -- Native 1.12 passes the fourth argument of StaticPopup_Show to OnAccept.
    -- An open dialog owns the displayed name, never a scroll row or a roster index.
    StaticPopupDialogs.DFUI_SOCIAL_CONFIRM={
        text="%s",button1=DFUI.L("确认"),button2=DFUI.L("取消"),timeout=0,whileDead=1,hideOnEscape=1,
        OnAccept=function(data)
            if not data or not data.name then return end
            if data.action=="remove" then
                for i=1,GetNumFriends() do
                    if GetFriendInfo(i)==data.name then RemoveFriend(data.name); return end
                end
            elseif data.action=="ignore" then
                AddIgnore(data.name)
            elseif data.action=="allow" then
                for i=1,GetNumIgnores() do
                    if GetIgnoreName(i)==data.name then DelIgnore(data.name); return end
                end
            end
        end
    }
    local function confirm(action,name)
        if not name or name=="" then return end
        local question=action=="remove" and DFUI.L("删除好友") or action=="allow" and DFUI.L("解除屏蔽") or DFUI.L("屏蔽玩家")
        StaticPopup_Show("DFUI_SOCIAL_CONFIRM",question.."「"..name.."」？",nil,{name=name,action=action})
    end
    local function leaveGuild()
        StaticPopup_Show("CONFIRM_GUILD_LEAVE",GetGuildInfo("player"))
    end
    local function promoteLeader(name)
        local dialog=StaticPopup_Show("CONFIRM_GUILD_PROMOTE",name)
        if dialog then dialog.data=name end
    end
    local function playerMenu(name, online, friend, guild)
        if not name then return end
        hideDropDown()
        FriendsDropDown.displayMode = "MENU"
        FriendsDropDown.initialize = function()
            local function action(text, fn, disabled)
                UIDropDownMenu_AddButton({ text=text, notCheckable=1, disabled=disabled and 1 or nil,
                    func=function() if fn and not disabled then fn(name) end end })
            end
            -- 公会页沿用原生名单菜单的规则：自己只能离开公会，会长可以把职位转给他人。
            if guild and name==UnitName("player") then
                action(GUILD_LEAVE, leaveGuild)
                action(CANCEL or DFUI.L("取消"))
                return
            end
            action(WHISPER or DFUI.L("悄悄话"), ChatFrame_SendTell, not online)
            action(PARTY_INVITE or DFUI.L("邀请加入队伍"), invite, not online)
            if guild then
                action(TARGET, function(n) TargetByName(n,1) end, not online)
                if IsGuildLeader and IsGuildLeader() then action(GUILD_PROMOTE, promoteLeader) end
            end
            if not friend then action(ADD_FRIEND or DFUI.L("添加好友"), AddFriend) end
            action(IGNORE_PLAYER or DFUI.L("屏蔽玩家"), function(n) confirm("ignore",n) end)
            if friend then action(REMOVE_FRIEND or DFUI.L("移除好友"), function(n) confirm("remove",n) end) end
            action(CANCEL or DFUI.L("取消"))
        end
        ToggleDropDownMenu(1, nil, FriendsDropDown, "cursor")
    end

    -- Friends, recent group members and ignores share one toolbar. Only friend actions
    -- may use the live friends index. History is a snapshot, never an online signal.
    local ignoreScrollbar,moveIgnore
    do
        local parent=friendsInset
        local presenceTexture=DFUI:GetInfoOrCons("media").."map\\circleraid.tga"
        local recent,query,offset,maxOff=false,"",0,0
        local tabs,rows,groups,entries={},{},{},{}
        local selected,chosen,render,scroll,refresh,editor,friendWorker
        local initialSelection=true
        local count=caption(parent)
        place(count,customBg,345,33,99,28)
        local empty=emptyMessage(parent)
        local holder=CreateFrame("Frame",nil,parent)
        holder:SetAllPoints(parent)
        local card=place(CreateFrame("Frame",nil,parent),customBg,10,479,440,51)
        CreateInsetBackdrop(card,.48)
        local face,faceRim=framedIcon(card,10,6.5,38)
        local cardName=text(card,58,5,294,20,"groupTitle")
        local cardNote=text(card,58,26,254,18,"note")
        local editNote=box(card,"DFUI_EditFriendNote",372,491,68,27)
        editNote.label:SetText(DFUI.L("编辑备注"))
        style.Apply(editNote.label,"subTab")
        card.heading,card.note,card.face,card.faceRim=cardName,cardNote,face,faceRim
        parent.card=card
        local function ignoreMode() return IgnoreListFrame and IgnoreListFrame:IsShown() and not FriendsListFrame:IsShown() end
        for _,key in ipairs({"FriendsFrameToggleTab1","FriendsFrameToggleTab2","IgnoreFrameToggleTab1","IgnoreFrameToggleTab2",
            "FriendsFrameAddFriendButton","FriendsFrameRemoveFriendButton","FriendsFrameSendMessageButton","FriendsFrameGroupInviteButton"}) do
            mute(_G[key])
        end
        for i=1,(FRIENDS_TO_DISPLAY or 10) do mute(_G["FriendsFrameFriendButton"..i]) end

        local function findFriend(name)
            if not name then return end
            for i=1,GetNumFriends() do
                local n,_,_,_,online=GetFriendInfo(i)
                if n==name then return i,online end
            end
        end
        local function toggleStar(name)
            if not findFriend(name) then return end
            db.stars[name]=not db.stars[name] or nil
            offset=0
            refresh()
        end
        local function showEditor()
            if not findFriend(selected) then return end
            if not editor then
                editor=CreateFrame("Frame","DFUI_FriendNoteEditor",parent)
                place(editor,parent,40,118,360,120)
                DFUI.SetWindowLayer(editor)
                editor:EnableMouse(true)
                CreateInsetBackdrop(editor,1)
                editor.head=text(editor,10,9,340,22,"groupTitle","CENTER")
                local bg=place(CreateFrame("Frame",nil,editor),editor,15,38,330,30)
                CreateInsetBackdrop(bg,.9)
                local input=place(CreateFrame("EditBox","DFUI_FriendNoteInput",bg),bg,6,3,318,24)
                input:SetAutoFocus(false)
                input:SetMaxLetters(64)
                DFUI.Typography.SearchInput(input,style.face,style.style.input.size)
                editor.input=input
                local function cancel() editor:Hide() end
                local function save()
                    local n=editor.target
                    if findFriend(n) then
                        local v=trim(input:GetText())
                        db.notes[n]=v~="" and v or nil
                    end
                    cancel()
                    refresh()
                end
                input:SetScript("OnEscapePressed",cancel)
                input:SetScript("OnEnterPressed",save)
                editor:SetScript("OnHide",function() input:ClearFocus(); editor.target=nil end)
                DFUI.CreateActionButton(editor,110,DFUI.L("保存"),save,26):SetPoint("BOTTOMRIGHT",editor,"BOTTOM",-4,12)
                DFUI.CreateActionButton(editor,110,DFUI.L("取消"),cancel,26):SetPoint("BOTTOMLEFT",editor,"BOTTOM",4,12)
            end
            editor.target=selected
            editor.head:SetText(DFUI.L("编辑好友备注").."  ·  "..selected)
            editor:Show()
            editor.input:SetText(db.notes[selected] or "")
            editor.input:SetFocus()
            editor.input:HighlightText()
        end
        editNote:SetScript("OnClick",showEditor)
        HookScript(parent,"OnHide",function() if editor then editor:Hide() end end)

        local function primary(x,label,fn)
            local b=DFUI.CreateActionButton(holder,214,label,fn,27)
            b:SetPoint("BOTTOM",customBg,"BOTTOM",x,10)
            return b
        end
        local add=primary(-110,DFUI.L("添加好友"),function()
            if recent and selected then AddFriend(selected)
            elseif StaticPopup_Show then StaticPopup_Show("ADD_FRIEND") end
        end)
        local function contact(fn)
            if not chosen or chosen.name~=selected or not fn then return end
            if not recent then
                local _,online=findFriend(selected)
                if not online then return end
            end
            fn(selected)
        end
        local send=primary(110,DFUI.L("发送信息"),function() contact(ChatFrame_SendTell) end)
        local function contactTarget() return selected,recent,ignoreMode() end
        for _,control in ipairs({add,send,editNote}) do
            DFUI.GuardPanelPress(control,contactTarget)
        end
        local function selectEntry(row)
            local item=row.item
            if not item or item.group then return end
            if item.ignore then
                if GetIgnoreName(item.index)~=item.name then refresh(); return end
                SetSelectedIgnore(item.index)
                IgnoreList_Update()
            elseif not item.recent and GetFriendInfo(item.index)~=item.name then
                refresh()
                return
            end
            selected=item.name
            render()
            return true
        end
        local function context(row)
            local item=row.item
            if not item or item.ignore then return end
            if selectEntry(row) then playerMenu(item.name,item.online or item.recent,not item.recent) end
        end
        local function move(d,r)
            if ignoreMode() and query=="" then
                if moveIgnore then moveIgnore(d,r) end
                return
            end
            offset=pageOffset(offset,d,r,maxOff)
            render()
        end
        local function wheel() move(-(arg1 or 0)) end
        local rowH=36
        local function newRow(i)
            local row=DFUI.CreateSocialRow(parent,{name="DFUI_FriendRow"..i,frameLevel=parent:GetFrameLevel()+5,
                onLeftClick=selectEntry,onRightClick=context,onWheel=wheel,onDoubleClick=function(b)
                    if b.item and not b.item.ignore and selectEntry(b) then contact(ChatFrame_SendTell) end
                end})
            skinRow(row)
            row.icon,row.iconRim=framedIcon(row,7,4,28)
            row.title=text(row,44,0,151,19,"rowMain")
            row.lc=text(row,200,0,28,19,"rowSub")
            row.job=text(row,232,0,124,19,"rowSub")
            row.zoneText=text(row,44,18,151,17,"rowSub")
            row.note=text(row,200,18,156,17,"rowSub")
            -- Already round with an opaque centre and a dark rim. Keep the
            -- status glyphs on top without using the client's portrait renderer.
            row.dot=icon(row,395,11,14)
            row.dot:SetTexture(presenceTexture)
            local star=place(CreateFrame("Button","DFUI_FriendStar"..i,row),row,363,6,22,24)
            row.star=star
            row.watchSocialHover(star)
            row.clockV=place(row:CreateTexture(nil,"OVERLAY"),row,401,15,1,4)
            row.clockH=place(row:CreateTexture(nil,"OVERLAY"),row,401,18,4,1)
            row.clockV:SetTexture(.18,.1,0)
            row.clockH:SetTexture(.18,.1,0)
            star.pic=icon(star,2.5,3,17)
            star.pic:SetTexture(recipe.."favorite.tga")
            star.inside=place(star:CreateTexture(nil,"OVERLAY"),star,4.5,5,13,13)
            star.inside:SetTexture(recipe.."favorite.tga")
            star.inside:SetVertexColor(.08,.075,.06)
            star.inside:SetAlpha(.95)
            star:SetScript("OnClick",function() toggleStar(row.name) end)
            DFUI.GuardPanelPress(star,function() return row.name end)
            star:EnableMouseWheel(true)
            star:SetScript("OnMouseWheel",wheel)
            tooltip(star,function() tip(star,db.stars[row.name] and DFUI.L("取消星标") or DFUI.L("加入星标"),row.name,DFUI.L("星标好友会置顶。")) end)
            return row
        end
        local function group(key)
            local b=CreateFrame("Button","DFUI_FriendGroup"..key,parent)
            local function slice(k,x,w)
                local t=place(b:CreateTexture(nil,"BACKGROUND"),b,x,0,w,22)
                t:SetTexture(art.."hdr_"..k..".tga")
            end
            slice("left",0,14); slice("mid",14,392); slice("right",406,14)
            b.label=text(b,12,0,360,22,"groupTitle")
            b.glyph=icon(b,395,6.5,13)
            b.glyph:SetHeight(9)
            b:EnableMouseWheel(true)
            b:SetScript("OnMouseWheel",wheel)
            b:SetScript("OnClick",function()
                if query~="" then return end
                db.folded[key]=not db.folded[key] or nil
                refresh()
            end)
            controlFeedback(b)
            groups[key]=b
        end
        for _,key in ipairs({"star","online","offline","recent"}) do group(key) end
        local function append(key,label,items)
            if table.getn(items)==0 then return end
            table.insert(entries,{group=key,label=label.."  |cffc7bda6"..table.getn(items).."|r"})
            if query~="" or not db.folded[key] then
                for _,entry in ipairs(items) do table.insert(entries,entry) end
            end
        end
        -- The cache stores the last day we saw the player, not a server logout time.
        local function lastSeen(seen,today)
            if not seen or not today then return DFUI.L("离线") end
            if seen==today then return DFUI.L("离线 · 今天") end
            local _,_,month,day=string.find(seen,"^%d%d%-(%d%d)%-(%d%d)$")
            if not month then return DFUI.L("离线") end
            if string.sub(seen,1,2)==string.sub(today,1,2) then return DFUI.L("离线").." · "..month.."/"..day end
            return DFUI.L("离线").." · "..seen
        end
        local function renderFriend(row,item,i,y)
            place(row,parent,5,y,420,rowH)
            row.item,row.friendID=item,item.index
            local online=item.online or item.recent or item.ignore
            local r,g,b=titleCell(row,item.name,item.class,online,151,true)
            fit(row.job,item.class,124)
            if online then row.job:SetTextColor(r,g,b) else row.job:SetTextColor(.5, .5, .5) end
            display(row.star,not item.recent and not item.ignore)
            local marked=db.stars[item.name]
            display(row.star.inside,not marked)
            if marked then row.star.pic:SetVertexColor(1,.92,.55)
            else row.star.pic:SetVertexColor(.7,.69,.63) end
            levelCell(row.lc,item.level,online)
            local loc=item.zone or ""
            if not online then loc=item.lastSeen or DFUI.L("离线") end
            if item.recent and loc=="" then loc=DFUI.L("上次组队") end
            if item.ignore then loc=DFUI.L("已屏蔽") end
            fit(row.zoneText,loc,151)
            local same=online and DFUI.Tweaks:SocialMatch("zone",item.zone)
            local tone=same and style.blue or style.style.rowSub.color
            row.zoneText:SetTextColor(tone[1],tone[2],tone[3],online and 1 or offlineAlpha)
            local note=item.ignore and "" or item.recent and item.date or db.notes[item.name] or ""
            fit(row.note,note,156)
            display(row.dot,not item.recent and not item.ignore)
            local flag=item.status or ""
            local busy=(CHAT_FLAG_DND and flag==CHAT_FLAG_DND) or string.find(flag,"DND") or string.find(flag,"勿扰")
            local flagged=online and not item.recent and not item.ignore and flag~=""
            display(row.clockV,flagged and not busy)
            display(row.clockH,flagged)
            if not online then row.dot:SetVertexColor(.55,.55,.55)
            elseif flag=="" then row.dot:SetVertexColor(.16,.81,.16)
            elseif busy then
                row.dot:SetVertexColor(1,.22,.16)
                place(row.clockH,row,399,17,6,2)
            else
                row.dot:SetVertexColor(1,.75,.12)
                place(row.clockH,row,401,18,4,1)
            end
            row.detail=(item.class or "").."  "..(online and loc or DFUI.L("离线")).."  "..flag
            row.extra=nil
            if item.recent then row.extra=DFUI.L("上次组队").."  "..(item.date or "")
            elseif not item.ignore then row.extra=db.notes[item.name] end
            row.hint=item.recent and DFUI.L("历史记录，在线状态未知") or (item.seen and DFUI.L("上次见到").."  "..item.seen or nil)
            finishRow(row,i,item.name==selected)
            row.star.updateTip()
        end
        local function updateActions(blocked,native)
            chosen=nil
            for _,item in ipairs(entries) do
                if item.name and item.name==selected then chosen=item; break end
            end
            if not chosen then selected=nil end
            if blocked and FriendsFrameStopIgnoreButton then
                if chosen or (native and GetNumIgnores and GetNumIgnores()>0) then FriendsFrameStopIgnoreButton:Enable()
                else FriendsFrameStopIgnoreButton:Disable() end
            end
            local showProfile=chosen~=nil and not blocked and not recent
            if card.hasProfile~=showProfile then
                card.hasProfile=showProfile
                display(face,showProfile)
                display(faceRim,showProfile)
                display(editNote,showProfile)
                display(cardNote,showProfile)
                place(cardName,card,showProfile and 58 or 10,showProfile and 5 or 15.5,showProfile and 294 or 420,20)
                cardName:SetJustifyH(showProfile and "LEFT" or "CENTER")
            end
            display(card,showProfile)
            if showProfile then
                FriendsFrame.selectedFriend=chosen.index
                if SetSelectedFriend and (not GetSelectedFriend or GetSelectedFriend()~=chosen.index) then SetSelectedFriend(chosen.index) end
                if card.person~=chosen then
                    portrait(face,chosen.name,chosen.class,chosen.online)
                    if face.SetDesaturated then face:SetDesaturated(not chosen.online) end
                    faceRim:SetAlpha(chosen.online and .96 or .55)
                    card.person=chosen
                end
                local r,g,b=getClassColor(chosen.class,true)
                cardName:SetTextColor(r,g,b)
                local lvl=chosen.level and chosen.level>0 and chosen.level..DFUI.L(" 级") or ""
                local job=chosen.class or ""
                local detail=lvl..(lvl~="" and job~="" and " · " or "")..job
                local name=DFUI.TruncateToWidth(selected,166,cardName)
                local room=cardName:GetWidth()-DFUI.MeasureWidth(name.."   ",cardName)
                cardName:SetText(detail=="" and name or name.."   |cfffff5db"..DFUI.TruncateToWidth(detail,room,cardName).."|r")
                local state=chosen.online and (chosen.status~="" and chosen.status or DFUI.L("在线")) or DFUI.L("离线")
                local suffix="  ·  "..DFUI.TruncateToWidth(state,132,cardNote)
                room=cardNote:GetWidth()-DFUI.MeasureWidth(suffix,cardNote)
                cardNote:SetText(DFUI.TruncateToWidth(singleLine(db.notes[selected] or DFUI.L("暂无备注")),room,cardNote)..suffix)
            else
                card.person=nil
                cardName:SetText(DFUI.L("选择好友查看资料"))
                cardName:SetTextColor(.78, .74, .65)
                cardNote:SetText("")
            end
            local can=chosen and (chosen.online or chosen.recent)
            send:SetEnabledDF(can)
            add:SetEnabledDF(not recent or chosen)
        end
        render=function()
            local blocked=ignoreMode()
            local native=blocked and query==""
            local n=table.getn(entries)
            -- 屏蔽与近期没有资料卡。保留原生屏蔽页按实际视口计算的行数。
            local expanded=blocked or recent or n==0
            if parent.expanded~=expanded then
                parent.expanded=expanded
                parent:SetPoint("BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-10,expanded and 45 or 103)
                if native then fitButtonHeights() end
            end
            local visible=expanded and 11 or 10
            maxOff=math.max(0,n-visible)
            offset=math.min(offset,maxOff)
            for _,b in pairs(groups) do b:Hide() end
            local used=0
            local y=4
            for i=1,visible do
                local item=entries[i+offset]
                if item then
                    if item.group then
                        local b=groups[item.group]
                        place(b,parent,5,y+2,420,22)
                        b.label:SetText(DFUI.L(item.label))
                        b.glyph:SetTexture(recipe..((query=="" and db.folded[item.group]) and "expand" or "collapse")..".tga")
                        display(b.glyph,query=="")
                        b:Show()
                        y=y+26
                    else
                        used=used+1
                        if not rows[used] then rows[used]=newRow(used) end
                        renderFriend(rows[used],item,i,y)
                        y=y+rowH
                    end
                end
            end
            for i=used+1,table.getn(rows) do rows[i].item=nil; rows[i]:Hide() end
            display(scroll,not native and maxOff>0)
            if not native then scroll.UpdateThumb(offset,maxOff,visible,n) end
            if ignoreScrollbar then display(ignoreScrollbar,native and GetNumIgnores()>(IGNORES_TO_DISPLAY or 20)) end
            display(holder,not blocked)
            for i,b in ipairs(tabs) do
                local on=i==(blocked and 3 or recent and 2 or 1)
                b:SetSelected(on)
            end
            empty:SetText(query~="" and DFUI.L("没有符合条件的角色") or recent and DFUI.L("暂无最近队友") or DFUI.L("暂无好友"))
            if native then empty:SetText(DFUI.L("暂无屏蔽的角色")) end
            display(empty,(native and GetNumIgnores()==0) or (not native and n==0 and (query~="" or recent or blocked)))
            display(parent.emptyReset,query~="" and n==0)
            updateActions(blocked,native)
        end
        if FriendsFrameStopIgnoreButton then
            FriendsFrameStopIgnoreButton:SetScript("OnClick",function()
                if query=="" then
                    local i=GetSelectedIgnore and GetSelectedIgnore() or FriendsFrame.selectedIgnore
                    if i and i>0 then confirm("allow",GetIgnoreName(i)) end
                elseif chosen and chosen.ignore and GetIgnoreName(chosen.index)==chosen.name then
                    confirm("allow",chosen.name)
                end
            end)
        end
        scroll=newScrollbar(parent,move)
        refresh=function()
            if not parent:IsVisible() then return end
            -- A synchronous native update already covers the pending OnShow.
            if friendWorker then friendWorker:SetScript("OnUpdate",nil) end
            entries={}
            local blocked=ignoreMode()
            local stars,on,off={},{},{}
            local total=GetNumFriends and GetNumFriends() or 0
            local connected=0
            local today=date and date("%y-%m-%d")
            for i=1,total do
                local name,level,class,zone,online,status=GetFriendInfo(i)
                if online then connected=connected+1 end
                if name and not blocked and not recent and (matches(query,name) or matches(query,db.notes[name])) then
                    local seen
                    class,level,seen=DFUI_Libs.libunitscan:Friend(name,level,class,online)
                    -- Only discard client placeholders after trying the character's own cache.
                    if not online and (class==UNKNOWN or class==UNKNOWNOBJECT or class=="" or class=="未知"
                        or class=="Unknown" or class=="UNKNOWN" or class=="?") then class=nil end
                    table.insert(db.stars[name] and stars or online and on or off,
                        {name=name,index=i,level=tonumber(level),class=class,zone=zone,online=online,status=status or "",seen=seen,
                         lastSeen=not online and lastSeen(seen,today)})
                end
            end
            count:SetText(connected.." / "..total..DFUI.L(" 在线"))
            if blocked then
                fitButtonHeights()
                for i=1,(IGNORES_TO_DISPLAY or 20) do
                    local b=_G["FriendsFrameIgnoreButton"..i]
                    if b then
                        b:SetAlpha(query=="" and 1 or 0)
                        b:EnableMouse(query=="")
                        b:EnableMouseWheel(query=="")
                    end
                end
                if query~="" then
                    for i=1,GetNumIgnores() do
                        local name=GetIgnoreName(i)
                        if matches(query,name) then table.insert(entries,{name=name,index=i,ignore=true}) end
                    end
                end
            elseif recent then
                for _,record in ipairs(db.recent) do
                    if matches(query,record.name) then table.insert(on,record) end
                end
                append("recent",DFUI.L("最近一起组队"),on)
            else
                append("star",DFUI.L("星标好友"),stars)
                append("online",DFUI.L("在线"),on)
                append("offline",DFUI.L("离线"),off)
                -- Populate the card once. After removal or filtering, never silently
                -- transfer a pending action to the next row.
                if initialSelection and query=="" then
                    for _,item in ipairs(entries) do
                        if item.name then selected=item.name; initialSelection=false; break end
                    end
                end
            end
            render()
        end
        local find=search(parent,"DFUI_FriendSearchBox",86,33,254,DFUI.L("搜索姓名或备注"),function(q)
            query=q; offset=0; refresh()
        end)
        parent.emptyReset:SetScript("OnClick",find:GetScript("OnEscapePressed"))
        local function sub(i,label,x,w)
            local b=place(CreateFrame("Button","DFUI_FriendSub"..i,parent),customBg,x,72,w,30)
            b.label=text(b,0,0,w-6,18,"subTab","CENTER")
            b.label:SetText(label)
            DFUI.ApplyPanelTabSkin(b,b.label,"top")
            b:SetScript("OnClick",function()
                if b._dfSelState then return end
                hideDropDown()
                if editor then editor:Hide() end
                recent=i==2
                initialSelection=i==1
                selected=nil; offset=0
                FriendsFrame.showFriendsList=i~=3 and 1 or nil
                FriendsFrame_ShowSubFrame(i==3 and "IgnoreListFrame" or "FriendsListFrame")
                FriendsFrame_Update()
                find:SetText("")
                query=""
                refresh()
            end)
            tabs[i]=b
        end
        sub(1,DFUI.L("好友"),22,86); sub(3,DFUI.L("屏蔽"),114,86); sub(2,DFUI.L("最近队友"),206,107)
        local queue
        queue,friendWorker=queueVisible(parent,refresh)
        table.insert(socialRefresh,refresh)
        hooksecurefunc("FriendsList_Update",refresh,true)
        hooksecurefunc("IgnoreList_Update",queue,true)
        HookScript(FriendsListFrame,"OnShow",queue)
        if IgnoreListFrame then HookScript(IgnoreListFrame,"OnShow",queue) end

        -- Store only actual named party/raid companions, at most 40 per character.
        -- 已显示的行仍可能持有旧引用。按姓名复用记录，不能按新位置改写姓名。
        local recentByName,nextRecent,recentCount={},{},0
        local function addRecent(name,level,class,zone,player,stamp)
            if not name or name=="" or name==UNKNOWN or name==player then return end
            local entry=recentByName[name]
            if entry==true or recentCount>=40 then return end
            if not entry then entry={name=name,recent=true} end
            entry.level,entry.class,entry.zone,entry.date=tonumber(level),class,zone,stamp
            recentByName[name]=true
            recentCount=recentCount+1
            nextRecent[recentCount]=entry
        end
        local function remember()
            local nr=GetNumRaidMembers and GetNumRaidMembers() or 0
            local np=GetNumPartyMembers and GetNumPartyMembers() or 0
            local player=UnitName("player")
            local stamp=(nr>0 or np>0) and date and date("%m-%d %H:%M") or ""
            for name in pairs(recentByName) do recentByName[name]=nil end
            for key in pairs(nextRecent) do nextRecent[key]=nil end
            recentCount=0
            for _,old in ipairs(db.recent) do
                if type(old)=="table" and type(old.name)=="string" and old.recent==true then
                    recentByName[old.name]=old
                end
            end
            if nr>0 and GetRaidRosterInfo then
                for i=1,nr do
                    local name,_,_,lvl,c,_,z=GetRaidRosterInfo(i)
                    addRecent(name,lvl,c,z,player,stamp)
                end
            else
                for i=1,np do
                    local u="party"..i
                    addRecent(UnitName(u),UnitLevel(u),UnitClass(u),nil,player,stamp)
                end
            end
            for _,old in ipairs(db.recent) do
                if recentCount>=40 then break end
                local name=type(old)=="table" and old.name
                if type(name)=="string" and name~="" and name~=UNKNOWN and recentByName[name]~=true and name~=player then
                    recentByName[name]=true
                    old.recent=true
                    if type(old.class)~="string" then old.class=nil end
                    if type(old.zone)~="string" then old.zone=nil end
                    if type(old.date)~="string" then old.date=nil end
                    recentCount=recentCount+1
                    nextRecent[recentCount]=old
                end
            end
            db.recent,nextRecent=nextRecent,db.recent
            for name in pairs(recentByName) do recentByName[name]=nil end
            for key in pairs(nextRecent) do nextRecent[key]=nil end
            if recent then queue() end
        end
        local roster=CreateFrame("Frame")
        roster:RegisterEvent("PARTY_MEMBERS_CHANGED")
        roster:RegisterEvent("RAID_ROSTER_UPDATE")
        roster:RegisterEvent("PLAYER_ENTERING_WORLD")
        local function rememberOnUpdate()
            roster:SetScript("OnUpdate",nil); remember()
        end
        roster:SetScript("OnEvent",function() roster:SetScript("OnUpdate",rememberOnUpdate) end)
        remember()
    end

    do
        local sbIgnore = getglobal("FriendsFrameIgnoreScrollFrameScrollBar")
        if sbIgnore and friendsInset then
            -- thumb 同步：scrollOff/maxOff 用 vanilla 的像素值（比例等价，免推算 item 数）；
            -- visRows/totalRows 只决定 thumb 高度，用 valueStep 折算（FauxScrollFrame_Update 会 SetValueStep(itemHeight)）
            local function ignoreStep()
                local step=sbIgnore.GetValueStep and sbIgnore:GetValueStep()
                if step and step>0 then return step end
                return FRIENDS_FRAME_IGNORE_HEIGHT or 16
            end
            local function ignoreThumb()
                if not ignoreScrollbar then return end
                local step=ignoreStep()
                local _, maxV = sbIgnore:GetMinMaxValues()
                maxV = maxV or 0
                local total  = (GetNumIgnores and GetNumIgnores()) or 0
                local maxOff = math.floor(maxV / step + 0.5)
                local vis    = total - maxOff
                if vis < 1 then vis = 1 end
                ignoreScrollbar.UpdateThumb((sbIgnore:GetValue() or 0), maxV, vis, total)
            end
            moveIgnore=function(d,r)
                local _,maxV=sbIgnore:GetMinMaxValues()
                if not maxV or maxV<=0 then return end
                local value=r and r*maxV or (sbIgnore:GetValue() or 0)+d*ignoreStep()
                sbIgnore:SetValue(math.max(0,math.min(maxV,value)))
                ignoreThumb()
            end
            ignoreScrollbar=scrollSkin(friendsInset,moveIgnore)
            for i=1,(IGNORES_TO_DISPLAY or 20) do
                local b=_G["FriendsFrameIgnoreButton"..i]
                if b then bindWheel(b,moveIgnore) end
            end
            -- vanilla 侧任何路径改值（滚轮 / IgnoreList_Update 复位）都同步自制 thumb
            HookScript(sbIgnore, "OnValueChanged", ignoreThumb)
            local ignoreSbEvent = CreateFrame("Frame")
            ignoreSbEvent:RegisterEvent("IGNORELIST_UPDATE")
            local queueIgnore = queueVisible(friendsInset, function()
                fitButtonHeights()
                if IgnoreListFrame and IgnoreListFrame:IsVisible() then ignoreThumb() end
            end)
            ignoreSbEvent:SetScript("OnEvent", queueIgnore)
            if IgnoreListFrame then HookScript(IgnoreListFrame, "OnShow", queueIgnore) end
        end
    end

    do
        local parent=whoInset
        local factionText=caption(parent)
        HookScript(parent,"OnShow",function()
            local faction=UnitFactionGroup("player")
            factionText:SetText(faction=="Alliance" and DFUI.L("联盟") or faction=="Horde" and DFUI.L("部落") or faction or "")
        end)
        local rows,scroll,refresh={}
        local column,offset,maxOff,selected="zone",0,0,nil
        local empty=emptyMessage(parent)
        local receivedResults,pending=false,false
        local totals=text(parent,0,0,247,23,"note")
        place(totals,customBg,15,467,247,20)
        local hint=text(parent,0,0,183,23,"note","RIGHT")
        place(hint,customBg,262,467,183,20)
        parent.hint=hint
        local resultHint=DFUI.L("悬停查看资料 · 双击密语")
        hint:SetText("")
        if WhoFrameTotals then WhoFrameTotals:Hide() end
        -- Leave the stock lookup and selection state in place for /who and other addons.
        -- Keep native OnShow/selectedID for WhoList_Update. A pre-existing
        -- backdrop is a separate frame and can outlive the muted header.
        mute(WhoFrameDropDown); mute(WhoFrameDropDownButton)
        if WhoFrameDropDown and WhoFrameDropDown._dfBg then WhoFrameDropDown._dfBg:Hide() end
        mute(WhoFrameGroupInviteButton); mute(WhoFrameAddFriendButton); mute(WhoFrameWhoButton)
        for i=1,5 do mute(_G["WhoFrameColumnHeader"..i]) end
        for i=1,(WHOS_TO_DISPLAY or 17) do mute(_G["WhoFrameButton"..i]) end
        local searchBox=search(parent,"DFUI_WhoSearchBox",10,495,270,DFUI.L("查找玩家、地区或公会"),nil,30)
        local history=box(parent,"DFUI_WhoHistory",285,496.5,70,27)
        place(history.label,history,6,0,42,27)
        history.label:SetText(DFUI.L("历史"))
        arrowFor(history,53)
        local jobs=classOptions()
        local levels={"全部等级","60 级","50-59","40-49","30-39","20-29","10-19","1-9"}
        local zones={"全部地区"}
        local function addZone(z)
            if not z or z=="" then return end
            for _,v in ipairs(zones) do if v==z then return end end
            table.insert(zones,z)
        end
        if GetRealZoneText then addZone(GetRealZoneText()) end
        if GetMapContinents and GetMapZones then
            for i in ipairs({GetMapContinents()}) do
                for _,z in ipairs({GetMapZones(i)}) do addZone(z) end
            end
        end
        local function filtersChanged() hint:SetText(DFUI.L("点击查找应用筛选条件")) end
        local gap,resetWidth=5,52
        local filterWidth=(366-resetWidth-3*gap)/3
        local step=filterWidth+gap
        local job=choice(parent,"DFUI_WhoClass",84,33,filterWidth,jobs,filtersChanged)
        local level=choice(parent,"DFUI_WhoLevel",84+step,33,filterWidth,levels,filtersChanged)
        local zone=choice(parent,"DFUI_WhoZone",84+2*step,33,filterWidth,zones,filtersChanged)
        zone.beforeOpen=function() if GetRealZoneText then addZone(GetRealZoneText()) end end
        local reset=box(parent,"DFUI_WhoReset",84+3*step,33,resetWidth,27)
        reset.label:SetText(DFUI.L("重置"))
        local function clearFilters()
            job:Select(jobs[1],true); level:Select(levels[1],true); zone:Select(zones[1],true)
        end
        local function resetSearch()
            clearFilters()
            searchBox:SetText("")
            searchBox:ClearFocus()
            filtersChanged()
            if not pending and parent.emptyReset:IsShown() then
                hint:SetText("")
                receivedResults=false
                refresh()
            end
        end
        reset:SetScript("OnClick",resetSearch)
        parent.emptyReset:SetScript("OnClick",resetSearch)
        history:SetScript("OnClick",function()
            if table.getn(db.queries)==0 then hint:SetText(DFUI.L("暂无查找历史")); return end
            menu(history,db.queries,nil,function(v)
                clearFilters()
                searchBox:SetText(v)
                filtersChanged()
            end,true)
        end)
        local function submit()
            if remainingWho()>0 then return end
            local parts={trim(searchBox:GetText())}
            if job.value~=jobs[1] then
                local cls=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token(job.value)]
                if not cls and GetLocale()=="enUS" then
                    local id=token(job.value)
                    cls=string.sub(id,1,1)..string.lower(string.sub(id,2))
                end
                cls=cls or queryClasses[token(job.value)]
                table.insert(parts,(WHO_TAG_CLASS or "c-")..'"'..(cls or job.value)..'"')
            end
            if level.value~=levels[1] then table.insert(parts,level.value==levels[2] and "60-60" or level.value) end
            if zone.value~=zones[1] then table.insert(parts,(WHO_TAG_ZONE or "z-")..'"'..zone.value..'"') end
            local q=trim(table.concat(parts," "))
            if q~="" then
                for i=table.getn(db.queries),1,-1 do if db.queries[i]==q then table.remove(db.queries,i) end end
                table.insert(db.queries,1,q)
                if table.getn(db.queries)>10 then table.remove(db.queries) end
            end
            dfuiTryWho(q)
            searchBox:ClearFocus()
        end
        searchBox:SetScript("OnEnterPressed",submit)
        whoQueryButton=place(DFUI.CreateActionButton(parent,90,DFUI.L("查找"),submit,27),customBg,360,496.5,90,27)
        whoBtnRefresh=action(parent,1,DFUI.L("刷新"),submit)
        HookScript(parent,"OnShow",updateWhoCooldown)
        local function contact(fn)
            local idx=WhoFrame.selectedWho
            if selected and idx and GetWhoInfo(idx)==selected and fn then fn(selected) end
        end
        local add=action(parent,2,DFUI.L("添加好友"),function() contact(AddFriend) end)
        local tell=action(parent,3,DFUI.L("发送信息"),function() contact(ChatFrame_SendTell) end)
        local party=action(parent,4,DFUI.L("组队邀请"),function() contact(invite) end)
        local function selectWho(n,i)
            selected=n
            WhoFrame.selectedName,WhoFrame.selectedWho=n,i
            add:SetEnabledDF(n~=nil); tell:SetEnabledDF(n~=nil); party:SetEnabledDF(n~=nil)
        end
        selectWho(nil,nil)
        local function click(row)
            if pending or not row.whoIdx or GetWhoInfo(row.whoIdx)~=row.name then return end
            selectWho(row.name,row.whoIdx)
            refresh()
            return true
        end
        local function move(d,r)
            offset=pageOffset(offset,d,r,maxOff)
            refresh()
        end
        local function sortResults(field)
            if SortWho then SortWho(field) end
            -- Sorting changes result indices. Keep the same player selected,
            -- but never carry the selection into a newly received result set.
            if selected then
                local found
                for i=1,GetNumWhoResults() or 0 do
                    if GetWhoInfo(i)==selected then found=i; break end
                end
                selectWho(found and selected or nil,found)
            end
            offset=0
            refresh()
        end
        headerLine(parent)
        local function col(key,label,x,w)
            local b=place(CreateFrame("Button","DFUI_WhoHeader"..key,parent),parent,x,2,w,25)
            -- 列头和列表次文字同为 12，列宽才放得下
            b.label=text(b,0,0,w,25,"groupTitle",nil,style.dense)
            b.label:SetText(label)
            controlFeedback(b)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b:SetScript("OnClick",function()
                if key=="zone" and arg1=="RightButton" then
                    menu(b,{DFUI.L("地区"),DFUI.L("种族"),DFUI.L("公会")},nil,function(v,i)
                        column=({"zone","race","guild"})[i]
                        b.label:SetText(DFUI.L(v))
                        DFUI_WhoHeaderguild.label:SetText(column=="guild" and DFUI.L("地区") or DFUI.L("公会"))
                        sortResults(column)
                    end)
                else
                    sortResults(key=="zone" and column or key=="guild" and column=="guild" and "zone" or key)
                end
            end)
            if key=="zone" then
                arrowFor(b,30)
                tooltip(b,function() tip(b,DFUI.L("地区 / 种族 / 公会"),DFUI.L("左键排序，右键切换显示字段。")) end) end
        end
        col("name",DFUI.L("姓名"),13,84)
        local help=DFUI.tools.HelpButton(parent,DFUI.L("查找玩家"),DFUI.L("点击列名排序。悬停查看资料，双击密语。右键地区列可切换显示字段。"))
        help:SetPoint("LEFT",DFUI_WhoHeadername,"RIGHT",1,0)
        col("level",DFUI.L("等级"),134,40); col("class",DFUI.L("职业"),178,61)
        col("zone",DFUI.L("地区"),243,96); col("guild",DFUI.L("公会"),343,74)
        local visibleRowsWho=14
        local whoRowHeight=(395-30-5)/visibleRowsWho
        local function newWhoRow(i)
            local row=DFUI.CreateSocialRow(parent,{name="DFUI_WhoRow"..i,frameLevel=parent:GetFrameLevel()+5,
                onLeftClick=click,onRightClick=function(b) if click(b) then playerMenu(b.name,true) end end,
                onDoubleClick=function(b) if click(b) then contact(ChatFrame_SendTell) end end,
                onWheel=function() move(-(arg1 or 0)) end})
            rows[i]=row
            place(row,parent,5,30+(i-1)*whoRowHeight,420,whoRowHeight)
            skinRow(row)
            row.icon,row.iconRim=framedIcon(row,8,(whoRowHeight-20)/2,20)
            row.title=text(row,34,0,91,whoRowHeight,"rowMain")
            row.lvl=text(row,129,0,40,whoRowHeight,"rowSub")
            row.class=text(row,173,0,61,whoRowHeight,"rowSub")
            row.zoneText=text(row,238,0,96,whoRowHeight,"rowSub")
            row.guild=text(row,338,0,74,whoRowHeight,"rowSub")
            row:Hide()
        end
        scroll=newScrollbar(parent,move)
        refresh=function()
            if not parent:IsVisible() or not GetNumWhoResults then return end
            -- The client retains the previous result set until WHO_LIST_UPDATE.
            if pending then
                for _,row in ipairs(rows) do row.whoIdx=nil; row:Hide() end
                scroll:Hide()
                totals:SetText("")
                parent.emptyReset:Hide()
                empty:SetText(DFUI.L("等待查找结果，若无响应请刷新"))
                empty:Show()
                return
            end
            local n,total=GetNumWhoResults()
            n=n or 0
            if n>0 and hint:GetText()=="" then hint:SetText(resultHint)
            elseif n==0 and hint:GetText()==resultHint then hint:SetText("") end
            maxOff=math.max(0,n-visibleRowsWho)
            offset=math.min(offset,maxOff)
            if selected and (not WhoFrame.selectedWho or GetWhoInfo(WhoFrame.selectedWho)~=selected) then selectWho(nil,nil) end
            for i=table.getn(rows)+1,math.min(visibleRowsWho,n) do newWhoRow(i) end
            for i,row in ipairs(rows) do
                local idx=i+offset
                local name,guild,lvl,race,class,z
                if idx<=n then name,guild,lvl,race,class,z=GetWhoInfo(idx) end
                if name then
                    row.whoIdx=idx
                    local r,g,b=titleCell(row,name,class,true,91)
                    levelCell(row.lvl,lvl,true)
                    fit(row.class,class,58); row.class:SetTextColor(r,g,b)
                    local field,last=z,guild
                    if column=="race" then field=race
                    elseif column=="guild" then field,last=guild,z end
                    fit(row.zoneText,field and field~="" and field or (column=="guild" and DFUI.L("无公会") or "—"),96)
                    row.zoneText:SetTextColor(unpack(DFUI.Tweaks:SocialMatch(column,field) and style.blue or style.style.rowSub.color))
                    fit(row.guild,last and last~="" and last or (column=="guild" and "—" or DFUI.L("无公会")),74)
                    row.detail=(lvl or "")..DFUI.L(" 级").."  "..(race or "").."  "..(class or "")
                    row.extra=(z or "").."  "..(guild or "")
                    row.hint=DFUI.L("双击密语")
                    addZone(z)
                    finishRow(row,idx,name==selected)
                else row.whoIdx=nil; row:Hide() end
            end
            totals:SetText(DFUI.L("找到").." |cffffd46b"..(total or n).."|r "..DFUI.L("名玩家")..(total and total>n and ("  ·  "..DFUI.L("显示").." "..n) or ""))
            empty:SetText(receivedResults and DFUI.L("没有符合条件的玩家，试试其他条件") or DFUI.L("输入姓名、地区或公会，点击查找"))
            display(empty,n==0)
            display(parent.emptyReset,n==0 and receivedResults)
            display(scroll,maxOff>0)
            scroll.UpdateThumb(offset,maxOff,visibleRowsWho,n)
        end
        local queue=queueVisible(parent,refresh)
        hooksecurefunc("WhoList_Update",queue,true)
        table.insert(socialRefresh,refresh)
        startQuery=function()
            pending=true
            offset,maxOff=0,0
            selectWho(nil,nil)
            refresh()
            hint:SetText(DFUI.L("已提交查找"))
        end
        local events=CreateFrame("Frame")
        events:RegisterEvent("WHO_LIST_UPDATE")
        events:SetScript("OnEvent",function()
            receivedResults,pending=true,false
            offset=0
            selectWho(nil,nil)
            hint:SetText("")
            queue()
        end)
    end

    local refreshGuildRows
    do
        local sfGuild = GuildListScrollFrame
        if sfGuild then
            local GUILD_ROWS = GUILDMEMBERS_TO_DISPLAY or 24

            local function hideVanillaGuildBtn(i)
                local b = _G["GuildFrameButton"..i]
                if not b then return end
                b:SetAlpha(0); b:EnableMouse(false)
                local suffixes = {"Name", "Level", "Class", "Zone"}
                for j = 1, table.getn(suffixes) do
                    local fs = _G["GuildFrameButton"..i..suffixes[j]]
                    if fs then fs:SetAlpha(0); fs:SetText("") end
                end
            end
            for i = 1, GUILD_ROWS do hideVanillaGuildBtn(i) end

            local selectedGuildName
            local function resetGuildSelection()
                selectedGuildName = nil
                GuildFrame.selectedGuildMember, GuildFrame.selectedName = 0, nil
                if SetGuildRosterSelection then SetGuildRosterSelection(0) end
            end
            local function clearGuildSelection()
                resetGuildSelection()
                if GuildMemberDetailFrame then GuildMemberDetailFrame:Hide() end
            end
            local function selectMember(row)
                selectedGuildName = row.name
                GuildFrame.selectedGuildMember, GuildFrame.selectedName = row.guildIdx, row.name
                if SetGuildRosterSelection then SetGuildRosterSelection(row.guildIdx) end
                if GuildStatus_Update then GuildStatus_Update() end
            end
            -- The client resizes this frame and rewrites its fields on every roster update.
            -- Keep native buttons and note hit targets so permissions and popup scripts stay intact.
            local function skinMemberDetail(gmd)
                for _,r in ipairs({gmd:GetRegions()}) do
                    if r:GetObjectType()=="Texture" or r:GetObjectType()=="FontString" then r:Hide() end
                end
                gmd:SetBackdrop(nil)
                if GuildMemberDetailCloseButton then GuildMemberDetailCloseButton:Hide() end
                gmd:SetWidth(252)
                local panel=DFUI.CreatePaperDollFrame("DFUI_GuildMemberPanel",gmd,252,281,2)
                panel:SetAllPoints(gmd)
                local layer=panel:GetFrameLevel()+3
                local heading=panel:CreateFontString(nil,"OVERLAY")
                DFUI.StylePanelTitle(panel,heading)
                heading:SetText(DFUI.L("成员详情"))
                local close=DFUI.CreateRedButton(panel,"close",function() gmd:Hide() end)
                place(close,panel,230,1,20,20)
                close:SetFrameLevel(layer)

                local hero=place(CreateFrame("Frame",nil,panel),panel,10,33,232,54)
                CreateInsetBackdrop(hero,.5)
                paint(hero,"BACKGROUND",.08,.17,.28,.45)
                panel.face=framedIcon(hero,8,7,40)
                panel.member=text(hero,56,5,168,23,"groupTitle")
                panel.level=text(hero,56,28,168,19,"note")

                local info=place(CreateFrame("Frame",nil,panel),panel,10,93,232,76)
                CreateInsetBackdrop(info,.48)
                local function field(y,title,width)
                    local label=text(info,9,y,64,22,"note")
                    label:SetText(title)
                    return text(info,77,y,width,22,"body")
                end
                panel.zone=field(5,DFUI.L("地区"),146)
                panel.rank=field(27,DFUI.L("官阶"),98)
                panel.online=field(49,DFUI.L("最近上线"),146)
                local stripe=place(info:CreateTexture(nil,"BACKGROUND"),info,3,27,226,22)
                stripe:SetTexture(1,1,1,.04)
                local function rankButton(b,x)
                    if not b then return end
                    place(b,info,x,26,24,24)
                    b:SetFrameLevel(layer)
                end
                rankButton(GuildFramePromoteButton,177)
                rankButton(GuildFrameDemoteButton,203)

                local function noteBox(target,fs,y,title)
                    if not target or not fs then return end
                    local label=text(panel,14,y,220,20,"note")
                    label:SetText(title)
                    place(target,panel,10,y+21,232,43)
                    target:SetFrameLevel(layer)
                    target:SetBackdrop(nil)
                    CreateInsetBackdrop(target,.72)
                    place(fs,target,8,5,216,33)
                    style.Apply(fs,"body")
                    fs:SetJustifyH("LEFT")
                    fs:SetJustifyV("MIDDLE")
                    -- The native frame disables mouse input for read-only notes.
                    -- Only use the child hit area in that case, so editing stays native.
                    local reader=CreateFrame("Frame",nil,target)
                    reader:SetAllPoints(target)
                    reader:EnableMouse(true)
                    reader:Hide()
                    fs.dfReader=reader
                    local function watchNote(owner)
                        tooltip(owner,function()
                            if fs.dfFullNote then tip(owner,title,fs.dfFullNote)
                            elseif GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
                        end)
                    end
                    watchNote(reader)
                    watchNote(target)
                    return label
                end
                noteBox(GuildMemberNoteBackground,PersonalNoteText,173,DFUI.L("公开备注"))
                panel.officer=noteBox(GuildMemberOfficerNoteBackground,OfficerNoteText,242,DFUI.L("官员备注"))
                local function footer(b,x)
                    if not b then return end
                    b:ClearAllPoints()
                    b:SetPoint("BOTTOM",panel,"BOTTOM",x,9)
                    b:SetWidth(114); b:SetHeight(27)
                    b:SetFrameLevel(layer)
                end
                footer(GuildMemberRemoveButton,-59)
                footer(GuildMemberGroupInviteButton,59)
                HookScript(gmd,"OnHide",function()
                    -- The close button and the other native side panels also hide this card.
                    if selectedGuildName then
                        resetGuildSelection()
                        refreshGuildRows()
                    end
                    for _,fs in ipairs({PersonalNoteText,OfficerNoteText}) do
                        fs.dfFullNote=nil
                        if fs.dfReader then fs.dfReader:Hide() end
                        fs:SetText("")
                    end
                end)
                gmd.dfPanel=panel
                return panel
            end

            local function fillNote(fs,value,editable)
                if not fs then return end
                local canEdit=editable==true or editable==1
                fs.dfFullNote=value and value~="" and value or nil
                if fs.dfReader then
                    -- A roster event can change permissions before the native panel refreshes.
                    fs.dfReader:GetParent():EnableMouse(canEdit)
                    display(fs.dfReader,fs.dfFullNote and not canEdit)
                    fs.dfReader.updateTip()
                    fs.dfReader:GetParent().updateTip()
                end
                if fs.dfFullNote then
                    fs:SetText(value)
                    fs:SetTextColor(1, 1, 1)
                else
                    fs:SetText(canEdit and DFUI.L("点击添加备注") or DFUI.L("暂无备注"))
                    fs:SetTextColor(.78, .74, .65)
                end
            end
            local function updateMemberDetail()
                local gmd=GuildMemberDetailFrame
                if not gmd or not gmd:IsVisible() or not selectedGuildName then return end
                local idx=GetGuildRosterSelection and GetGuildRosterSelection() or GuildFrame.selectedGuildMember
                if not idx or idx<1 then clearGuildSelection(); return end
                local name,rank,_,level,class,zone,note,officerNote,online=GetGuildRosterInfo(idx)
                if name~=selectedGuildName then clearGuildSelection(); return end
                local panel=gmd.dfPanel or skinMemberDetail(gmd)
                local allowed=CanViewOfficerNote and CanViewOfficerNote()
                local canView=allowed==1 or allowed==true
                gmd:SetHeight(canView and 350 or 281)
                if GuildMemberDetailOfficerNoteLabel then GuildMemberDetailOfficerNoteLabel:Hide() end
                if panel.officer then display(panel.officer,canView) end
                if GuildMemberOfficerNoteBackground then display(GuildMemberOfficerNoteBackground,canView) end
                portrait(panel.face,name,class,online)
                fit(panel.member,name,168)
                local r,g,b=getClassColor(class)
                panel.member:SetTextColor(r,g,b)
                fit(panel.level,(level or "—")..DFUI.L(" 级").."   "..(class or ""),168)
                fit(panel.zone,zone and zone~="" and zone or "—",146)
                local controls=(GuildFramePromoteButton and GuildFramePromoteButton:IsShown())
                    or (GuildFrameDemoteButton and GuildFrameDemoteButton:IsShown())
                local rankWidth=controls and 98 or 146
                panel.rank:SetWidth(rankWidth)
                fit(panel.rank,rank,rankWidth)
                local last=GuildMemberDetailOnlineText and GuildMemberDetailOnlineText:GetText()
                fit(panel.online,online and DFUI.L("在线") or last and last~="" and last or DFUI.L("离线"),146)
                if online then panel.online:SetTextColor(.4, 1, .4)
                else panel.online:SetTextColor(style.Color("body","disabled")) end
                fillNote(PersonalNoteText,note,CanEditPublicNote and CanEditPublicNote())
                if canView then
                    fillNote(OfficerNoteText,officerNote,CanEditOfficerNote and CanEditOfficerNote())
                elseif OfficerNoteText then
                    fillNote(OfficerNoteText,nil,false)
                    OfficerNoteText:SetText("")
                end
            end
            local function onGuildLeftClick(row)
                if not row.guildIdx or GetGuildRosterInfo(row.guildIdx) ~= row.name then return end
                local gmd=GuildMemberDetailFrame
                if gmd and gmd:IsVisible() and selectedGuildName==row.name then
                    gmd:Hide()
                    return
                end
                selectMember(row)
                if gmd then
                    local scale=customBg:GetEffectiveScale()/UIParent:GetEffectiveScale()
                    local right,left=customBg:GetRight(),customBg:GetLeft()
                    gmd:ClearAllPoints()
                    gmd.dfOnLeft=right and left and (right+258)*scale>UIParent:GetWidth() and left>=258
                    if gmd.dfOnLeft then
                        gmd:SetPoint("TOPRIGHT",customBg,"TOPLEFT",-6,0)
                    else
                        gmd:SetPoint("TOPLEFT",customBg,"TOPRIGHT",6,0)
                    end
                    -- Match FriendsFrameGuildStatusButton_OnClick: one guild side window at a time.
                    if GuildControlPopupFrame then GuildControlPopupFrame:Hide() end
                    if GuildInfoFrame then GuildInfoFrame:Hide() end
                    gmd:Show()
                    updateMemberDetail()
                end
                refreshGuildRows()
            end
            local function onGuildRightClick(row)
                if not row.guildIdx then return end
                local name, _, _, _, _, _, _, _, online = GetGuildRosterInfo(row.guildIdx)
                if name ~= row.name then return end
                -- Keep native detail actions bound to the member opened with the left button.
                playerMenu(name, online, nil, true)
            end
            local guildOffset = 0
            local guildSearchText = ""
            local guildNumShown = 0  -- 过滤后成员数（refreshGuildRows 维护，onWheel 算 maxOff）
            local guildScrollbar  -- forward：sb 在 refreshGuildRows 后创建，refresh 末尾点调用 UpdateThumb
            -- Request the full roster for totals. The visible list has its own per-character filter.
            local guildShowOffline = db.guildOffline==1
            local offline
            local updateGuildButtons  -- forward decl：底部三按钮 enable 镜像，按钮创建后赋值
            local filtered, dirty = {}, true

            local visibleRowsGuild=13
            local guildRowHeight=(360-30-5)/visibleRowsGuild
            local guildCount=caption(guildInset)
            guildCount:SetTextColor(.4, 1, .4)
            local notice=emptyMessage(guildInset)
            local guildTotalsText=text(guildInset,0,0,307,27,"note")
            place(guildTotalsText,customBg,15,503,307,27)
            local banner=place(CreateFrame("Frame",nil,guildInset),customBg,84,33,366,58)
            CreateInsetBackdrop(banner,.5)
            paint(banner,"BACKGROUND",.05,.08,.12,.32)
            local crest=icon(banner,10,7,44)
            crest:SetTexture("Interface\\Icons\\INV_BannerPVP_0"..(UnitFactionGroup("player")=="Horde" and "1" or "2"))
            DFUI.ItemArt.Icon(crest)
            local guildName=text(banner,64,6,293,23,"groupTitle")
            local message=text(banner,64,30,293,20,"body")
            local function motd()
                return (GetGuildRosterMOTD and GetGuildRosterMOTD()) or CURRENT_GUILD_MOTD or ""
            end
            if GuildFrameNotesLabel then GuildFrameNotesLabel:Hide() end
            if GuildFrameNotesText then GuildFrameNotesText:Hide() end
            local motdHit=place(CreateFrame("Button","DFUI_GuildMOTD",banner),banner,58,0,308,58)
            mute(GuildMOTDEditButton)
            motdHit:SetScript("OnClick",function()
                if CanEditMOTD and CanEditMOTD() and GuildMOTDEditButton then GuildMOTDEditButton:Click() end
            end)
            tooltip(motdHit,function()
                tip(motdHit,DFUI.L("今日公告"),motd(),CanEditMOTD and CanEditMOTD() and DFUI.L("点击编辑公告") or nil)
            end)
            local function updateBanner()
                fit(guildName,GetGuildInfo and GetGuildInfo("player") or DFUI.L("公会"),293)
                local m=motd()
                fit(message,DFUI.L("今日公告").."    "..(m=="" and "暂无公告" or m),293)
            end
            local function changeFilter()
                guildOffset=0
                dirty=true
                refreshGuildRows()
            end
            local jobs=classOptions()
            -- Use an independent picker so the roster and its native player menu
            -- cannot receive a click or wheel event meant for the class list.
            local classFilter
            classFilter=DFUI.tools.CreateIndiDropDown(guildInset,nil,jobs,88,27,function(value)
                classFilter:Select(value)
            end)
            _G.DFUI_GuildClass=classFilter
            place(classFilter,customBg,281,100,88,27)
            classFilter:SetBackdrop(nil)
            CreateInsetBackdrop(classFilter,.66)
            classFilter.label=style.Apply(classFilter.text,"value")
            choiceLabel(classFilter,88,jobs,changeFilter)
            guildChoices=classFilter.popup
            CreateInsetBackdrop(guildChoices,1)
            HookScript(guildInset,"OnHide",function()
                guildChoices:Hide()
                if selectedGuildName then clearGuildSelection() end
            end)
            classFilter.choiceLabel=function(value)
                if value==classFilter.value then return "|cffffd46b"..value.."|r" end
                return value
            end
            if GuildFrameSearchBox then GuildFrameSearchBox:Hide() end
            local guildSearch=search(guildInset,"DFUI_GuildSearchBox",10,100,265,DFUI.L("成员、官阶或注释"),function(q)
                guildSearchText=q
                changeFilter()
            end)
            HookScript(guildChoices,"OnShow",function()
                hideNativeMenu()
                guildSearch:ClearFocus()
            end)
            guildInset.emptyReset:SetScript("OnClick",function()
                classFilter:Select(jobs[1],true)
                if guildSearch:GetText()~="" then
                    guildSearch:SetText("") -- OnTextChanged performs the one roster scan.
                else changeFilter() end
                guildSearch:ClearFocus()
            end)
            mute(GuildFrameGuildListToggleButton)
            local toggle=DFUI.CreateActionButton(guildInset,88,DFUI.L("玩家状态"),function()
                if GuildFrameGuildListToggleButton then GuildFrameGuildListToggleButton:Click() end
            end,27)
            toggle:SetPoint("TOPLEFT",customBg,"TOPLEFT",357,-503)
            _G.DFUI_GuildMode=toggle
            headerLine(guildInset)
            local function guildMove(d,r)
                guildOffset=pageOffset(guildOffset,d,r,math.max(0,guildNumShown-visibleRowsGuild))
                refreshGuildRows()
            end
            guildScrollbar=newScrollbar(guildInset,guildMove)
            local guildRows={}
            local function newGuildRow(i)
                local row=DFUI.CreateSocialRow(guildInset,{name="DFUI_GuildRow"..i,frameLevel=guildInset:GetFrameLevel()+5,
                    onLeftClick=onGuildLeftClick,onRightClick=onGuildRightClick,
                    onWheel=function() guildMove(-(arg1 or 0)) end})
                guildRows[i]=row
                place(row,guildInset,5,30+(i-1)*guildRowHeight,420,guildRowHeight)
                skinRow(row)
                row.icon,row.iconRim=framedIcon(row,8,(guildRowHeight-20)/2,20)
                row.title=text(row,34,0,104,guildRowHeight,"rowMain")
                row.lvl=text(row,142,0,42,guildRowHeight,"rowSub")
                row.class=text(row,188,0,75,guildRowHeight,"rowSub")
                row.zoneText=text(row,267,0,145,guildRowHeight,"rowSub")
                row:Hide()
            end

            -- 公会列表两 mode：玩家状态(职业/区域) ↔ 公会状态(注释/最后上线)
            -- vanilla 用两个互斥子 Frame：GuildPlayerStatusFrame / GuildStatusFrame，后者 IsShown 即公会状态
            local function isGuildStatusMode()
                return (GuildStatusFrame and GuildStatusFrame:IsShown()) and true or false
            end
            -- 「最后上线」中文格式化（retail 的 RecentTimeDate 在 1.12 不存在，自己写）
            local function guildLastOnlineText(idx)
                if not GetGuildRosterLastOnline then return DFUI.L("离线") end
                local y, mo, d, h = GetGuildRosterLastOnline(idx)
                y = y or 0; mo = mo or 0; d = d or 0; h = h or 0
                if y > 0 then return string.format(DFUI.L("%d 年前"),y)
                elseif mo > 0 then return string.format(DFUI.L("%d 个月前"),mo)
                elseif d > 0 then return string.format(DFUI.L("%d 天前"),d)
                elseif h > 0 then return string.format(DFUI.L("%d 小时前"),h)
                else return DFUI.L("刚刚") end
            end
            -- 压制整套 vanilla 公会状态视图 GuildStatusFrame：SetAlpha(0) 的 effective alpha 连其
            -- ~17 个子(列表 button + 自带列头)一并透明，保留 IsShown 作 mode 信号；EnableMouse(false)
            -- (含子)防透明子拦鼠标。自建 row 独立显示、接管公会状态数据。
            local function suppressGuildStatusFrame()
                if not GuildStatusFrame then return end
                GuildStatusFrame:SetAlpha(0)
                GuildStatusFrame:EnableMouse(false)
                local kids = { GuildStatusFrame:GetChildren() }
                for j = 1, table.getn(kids) do
                    if kids[j].EnableMouse then kids[j]:EnableMouse(false) end
                end
            end

            local function rebuildRoster()
                filtered = {}
                local found = false
                local total = (GetNumGuildMembers and GetNumGuildMembers()) or 0
                local q = (guildSearchText ~= "" and string.lower(guildSearchText)) or nil
                local numOnline = 0
                for gi = 1, total do
                    local nm, rank, _, _, cls, _, note, _, onl = GetGuildRosterInfo(gi)
                    if onl then numOnline = numOnline + 1 end  -- 在线数：不受搜索/显示离线过滤影响
                    if nm and (guildShowOffline or onl) and (classFilter.value==jobs[1] or token(cls)==token(classFilter.value))
                        and (not q or matches(q,nm) or matches(q,rank) or matches(q,note)) then
                        if nm == selectedGuildName then found = true end
                        table.insert(filtered, gi)
                    end
                end
                guildNumShown = table.getn(filtered)
                if guildTotalsText then
                    guildTotalsText:SetText(string.format(DFUI.L("成员").." |cffffd46b%d|r    "..DFUI.L("在线").." |cffffd46b%d|r    "..DFUI.L("显示").." |cffffd46b%d|r",total,numOnline,guildNumShown))
                    guildCount:SetText(numOnline.." / "..total..DFUI.L(" 在线"))
                    notice:SetText(DFUI.L("没有符合条件的成员"))
                    display(notice,guildNumShown==0)
                    display(guildInset.emptyReset,guildNumShown==0 and (q or classFilter.value~=jobs[1]))
                end
                if selectedGuildName and not found then clearGuildSelection() end
                dirty = false
            end

            -- 原生 GuildStatus_Update 改写区域列宽和切换按钮锚点，等它执行完再校正。
            local function alignGuildRow(row,mode)
                place(row.title,row,34,0,mode and 98 or 104,guildRowHeight)
                place(row.lvl,row,mode and 136 or 142,0,mode and 63 or 42,guildRowHeight)
                place(row.class,row,mode and 203 or 188,0,mode and 133 or 75,guildRowHeight)
                place(row.zoneText,row,mode and 340 or 267,0,mode and 72 or 145,guildRowHeight)
            end
            local function alignGuildHeader()
                local mode = isGuildStatusMode()
                local function column(h, x, width, label, key)
                    if not h then return end
                    h.sortType = key
                    h:ClearAllPoints()
                    h:SetPoint("BOTTOMLEFT", guildInset, "TOPLEFT", x, -26)
                    h:SetWidth(width); h:SetHeight(24)
                    local fs = h:GetFontString()
                    if fs then
                        style.Apply(fs,"groupTitle",nil,nil,style.dense)
                        fs:SetText(label)
                        fs:ClearAllPoints()
                        fs:SetPoint("LEFT", h, "LEFT", 0, 0)
                        fs:SetJustifyH("LEFT")
                    end
                end
                column(GuildFrameColumnHeader1, 13, mode and 124 or 130, DFUI.L("姓名"), "name")
                column(GuildFrameColumnHeader3, mode and 141 or 147, mode and 63 or 42, mode and DFUI.L("官阶") or DFUI.L("等级"), mode and "rank" or "level")
                column(GuildFrameColumnHeader4, mode and 208 or 193, mode and 133 or 75, mode and DFUI.L("注释") or DFUI.L("职业"), mode and "note" or "class")
                column(GuildFrameColumnHeader2, mode and 345 or 272, mode and 72 or 145, mode and DFUI.L("最后上线") or DFUI.L("区域"), mode and "online" or "zone")
                if toggle.statusMode~=mode then
                    -- Rank and public note need more room than level and class.
                    toggle.statusMode=mode
                    for _,row in ipairs(guildRows) do alignGuildRow(row,mode) end
                    toggle:SetLabel(mode and DFUI.L("公会状态") or DFUI.L("玩家状态"))
                end
            end

            refreshGuildRows = function()
                if not guildInset:IsVisible() then return end
                if dirty then
                    rebuildRoster()
                    updateMemberDetail()
                end
                updateBanner()
                local gMode = isGuildStatusMode()
                local off = guildOffset
                local maxOff = math.max(0, guildNumShown - visibleRowsGuild)
                if off > maxOff then off = maxOff end
                guildOffset = off
                for i=table.getn(guildRows)+1,math.min(visibleRowsGuild,guildNumShown) do
                    newGuildRow(i)
                    alignGuildRow(guildRows[i],gMode)
                end
                for i,row in ipairs(guildRows) do
                    local fidx = off + i
                    if fidx <= guildNumShown then
                        local idx = filtered[fidx]  -- 原始 roster idx（点选/详情用对索引）
                        local name, rank, rankIndex, level, class, zone, note, _, online = GetGuildRosterInfo(idx)
                        if name then
                            row.guildIdx = idx

                            local cr,cg,cb=titleCell(row,name,class,online,gMode and 98 or 104)
                            local alpha=online and 1 or offlineAlpha
                            row.detail=(level or "")..DFUI.L(" 级").."  "..(class or "").."   "..(rank or "")
                            local activity=online and DFUI.L("在线") or guildLastOnlineText(idx)
                        row.extra=(zone or "").."    "..activity
                            row.hint=note and note~="" and note or nil
                            if gMode then
                                fit(row.lvl,rank,63)
                                if DFUI.Tweaks:SocialMatch("rank",rankIndex) then row.lvl:SetTextColor(.6, .85, 1,alpha)
                                else row.lvl:SetTextColor(.78, .74, .65,alpha) end
                                fit(row.class,note,133)
                                row.class:SetTextColor(.78, .74, .65,alpha)
                                fit(row.zoneText,activity,72)
                                if online then row.zoneText:SetTextColor(.4, 1, .4)
                                else row.zoneText:SetTextColor(style.Color("rowSub","disabled")) end
                            else
                                levelCell(row.lvl,level,online)
                                fit(row.class,class,75); row.class:SetTextColor(cr,cg,cb,alpha)
                                fit(row.zoneText,online and zone or DFUI.L("离线"),145)
                                local tone=DFUI.Tweaks:SocialMatch("zone",zone) and style.blue or style.style.rowSub.color
                                row.zoneText:SetTextColor(tone[1],tone[2],tone[3],alpha)
                            end
                            finishRow(row,fidx,selectedGuildName==name)

                        else
                            row.guildIdx = nil; row:Hide()
                        end
                    else
                        row.guildIdx = nil; row:Hide()
                    end
                end
                if offline then offline:SetChecked(guildShowOffline and 1 or nil) end
                if updateGuildButtons then updateGuildButtons() end
                display(guildScrollbar,maxOff>0)
                guildScrollbar.UpdateThumb(guildOffset,maxOff,visibleRowsGuild,guildNumShown)
            end

            local queueGuild = queueVisible(guildInset, refreshGuildRows)
            local function invalidateRoster()
                dirty = true
                if not guildInset:IsVisible() then return end
                if selectedGuildName and GetGuildRosterSelection then
                    local idx = GetGuildRosterSelection()
                    if not idx or idx < 1 or GetGuildRosterInfo(idx) ~= selectedGuildName then
                        clearGuildSelection()
                    else
                        GuildFrame.selectedGuildMember = idx
                    end
                end
                queueGuild()
            end
            hooksecurefunc("GuildStatus_Update", function()
                if not guildInset:IsVisible() then return end
                suppressGuildStatusFrame()
                alignGuildHeader()
                updateMemberDetail()
                queueGuild()
            end, true)
            hooksecurefunc("SortGuildRoster", function()
                guildOffset = 0
                invalidateRoster()
            end, true)
            if GuildFrameGuildListToggleButton then
                HookScript(GuildFrameGuildListToggleButton, "OnClick", function()
                    guildOffset = 0
                    queueGuild()
                end)
            end
            local refreshFrameGuild = CreateFrame("Frame")
            refreshFrameGuild:RegisterEvent("GUILD_ROSTER_UPDATE")
            refreshFrameGuild:RegisterEvent("GUILD_MOTD")
            refreshFrameGuild:SetScript("OnEvent", function()
                if event=="GUILD_MOTD" then
                    if guildInset:IsVisible() then
                        updateBanner()
                        motdHit.updateTip()
                    end
                else invalidateRoster() end
            end)
            table.insert(socialRefresh, refreshGuildRows)
            HookScript(guildInset, "OnShow", function()
                suppressGuildStatusFrame()
                alignGuildHeader()
                if SetGuildRosterShowOffline then SetGuildRosterShowOffline(1) end
                if GuildRoster then GuildRoster() end
                invalidateRoster()
            end)
            if GuildFrameTotals then GuildFrameTotals:Hide() end
            if GuildFrameOnlineTotals then GuildFrameOnlineTotals:Hide() end

            -- 重锚 GuildFrameColumnHeader1..4 到 guildInset 内 + 列宽匹配 row
            if GuildFrameColumnHeader1 then
                local function nukeHdr(h)
                    if not h then return end
                    if h.SetNormalTexture then h:SetNormalTexture(nil) end
                    local rs = {h:GetRegions()}
                    for k = 1, table.getn(rs) do
                        local r = rs[k]
                        if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetTexture(nil) end
                    end
                    -- 列头 FontString 默认 CENTER → 改 LEFT 对齐与 row 文字一致
                    -- offset 0（非4）：header frame 本身已 +4 锚 inset，文字再 +4 会比 row 数据(只+4)多缩进4px
                    controlFeedback(h)
                    local fs = h.GetFontString and h:GetFontString()
                    if fs then
                        fs:ClearAllPoints()
                        fs:SetPoint("LEFT", h, "LEFT", 0, 0)
                        fs:SetJustifyH("LEFT")
                    end
                end
                nukeHdr(GuildFrameColumnHeader1); nukeHdr(GuildFrameColumnHeader2)
                nukeHdr(GuildFrameColumnHeader3); nukeHdr(GuildFrameColumnHeader4)
                -- 列头 parent=GuildPlayerStatusFrame，公会状态时会随之隐藏 → reparent guildInset 独立显示
                GuildFrameColumnHeader1:SetParent(guildInset); GuildFrameColumnHeader2:SetParent(guildInset)
                GuildFrameColumnHeader3:SetParent(guildInset); GuildFrameColumnHeader4:SetParent(guildInset)
                alignGuildHeader()
            end
            offline = GuildFrameLFGButton
            if GuildFrameLFGFrame then GuildFrameLFGFrame:Hide() end
            if not offline then
                offline = CreatePanelCheckbox(guildInset, DFUI.L("显示离线"))
            else
                offline:SetParent(guildInset)
                offline:Show()
            end
            offline:ClearAllPoints()
            offline:SetPoint("BOTTOMLEFT", guildInset, "TOPLEFT", 362, 12.5)
            local offlineLabel=GuildFrameLFGButtonText or offline.label
            if offlineLabel then
                offlineLabel:ClearAllPoints()
                offlineLabel:SetPoint("LEFT",offline,"RIGHT",3,0)
                style.Apply(offlineLabel,"check")
                offlineLabel:SetText(DFUI.L("显示离线"))
            end
            offline:SetWidth(20)
            offline:SetHeight(20)
            DFUI.tools.CheckboxArea(offline, 2, 56, 2)
            controlFeedback(offline,offline.areaGlow)
            offline:SetNormalTexture(recipe.."checkbox-up.tga")
            offline:SetPushedTexture(recipe.."checkbox-down.tga")
            -- The hit area already supplies hover feedback behind the label.
            local nativeGlow=offline:GetHighlightTexture()
            if nativeGlow then nativeGlow:SetAlpha(0) end
            offline:SetCheckedTexture(recipe.."checkbox-check.tga")
            offline:SetDisabledCheckedTexture(recipe.."checkbox-check-disabled.tga")
            offline:SetChecked(guildShowOffline and 1 or nil)
            guildInset.offline=offline
            offline:SetScript("OnClick", function()
                local value = offline:GetChecked()
                guildShowOffline = value == 1 or value == true
                db.guildOffline=guildShowOffline and 1 or 0
                guildOffset = 0
                dirty = true
                refreshGuildRows()
            end)

            -- 自建底部三按钮（公会信息/添加成员/公会控制）：DF 红金属风格，与好友/查找统一。
            -- 替代裸露的 vanilla 三按钮——vanilla 保留功能(透明+禁鼠标，不 Hide 以保 :Click 与 enable 态)，
            -- 自制按钮转发 vanilla:Click() 复用原逻辑；enable 镜像 vanilla 权限态。
            if GuildFrameGuildInformationButton and GuildFrameAddMemberButton and GuildFrameControlButton then
                local gVanilla = { GuildFrameGuildInformationButton, GuildFrameAddMemberButton, GuildFrameControlButton }
                for i = 1, table.getn(gVanilla) do
                    gVanilla[i]:SetAlpha(0); gVanilla[i]:EnableMouse(false)
                end
                local function clickVanilla(b) if b and b.Click then b:Click() end end
                -- 锚到 vanilla 三按钮原位+原尺寸：SetAllPoints 跟随（vanilla 即便后续重定位也同步）。
                -- 创建宽度随意(100)，SetAllPoints 双锚会覆盖为 vanilla 实际位置与尺寸。
                local gBtnInfo = DFUI.CreateActionButton(guildInset, 134,
                    (GuildFrameGuildInformationButton:GetText() or DFUI.L("公会信息")),
                    function() clickVanilla(GuildFrameGuildInformationButton) end, 27)
                gBtnInfo:SetPoint("BOTTOM", customBg, "BOTTOM", -140, 10)
                local gBtnAdd = DFUI.CreateActionButton(guildInset, 134,
                    (GuildFrameAddMemberButton:GetText() or DFUI.L("添加成员")),
                    function() clickVanilla(GuildFrameAddMemberButton) end, 27)
                gBtnAdd:SetPoint("BOTTOM", customBg, "BOTTOM", 0, 10)
                local gBtnControl = DFUI.CreateActionButton(guildInset, 134,
                    (GuildFrameControlButton:GetText() or DFUI.L("公会控制")),
                    function() clickVanilla(GuildFrameControlButton) end, 27)
                gBtnControl:SetPoint("BOTTOM", customBg, "BOTTOM", 140, 10)

                -- enable 镜像 vanilla 权限态（添加成员/公会控制按权限启用，公会信息一般常亮）
                local function vEnabled(b)
                    if not (b and b.IsEnabled) then return false end
                    local v = b:IsEnabled()
                    return (v == 1) or (v == true)
                end
                updateGuildButtons = function()
                    gBtnInfo:SetEnabledDF(vEnabled(GuildFrameGuildInformationButton))
                    gBtnAdd:SetEnabledDF(vEnabled(GuildFrameAddMemberButton))
                    gBtnControl:SetEnabledDF(vEnabled(GuildFrameControlButton))
                end
                updateGuildButtons()
            end
        end
    end

    -- Blizzard_RaidUI owns the slots, drag targets, group pullouts and permission checks.
    if RaidFrame then
        RaidFrame:SetFrameLevel(raidInset:GetFrameLevel()+1)
        local location=caption(raidInset)
        local summary=text(raidInset,0,0,285,20,"note")
        place(summary,customBg,15,67,285,18)
        local hint=place(text(raidInset,0,0,114,18,"note","RIGHT"),customBg,302,67,114,18)
        raidInset.hint=hint
        local help=DFUI.tools.HelpButton(raidInset)
        help:SetPoint("TOPLEFT",customBg,"TOPLEFT",421,-64)
        local filters,dead,raidClasses,raidConnected={},{},{},{}
        local filter,layoutRaid
        local raidNames,dropSlots={},{}
        local function updateSummary(total)
            local online,alive=0,0
            for i=1,total do
                if raidConnected[i] then
                    online=online+1
                    if not dead[i] then alive=alive+1 end
                end
            end
            if total==0 then summary:SetText(DFUI.L("团队").." |cffffd46b0 / 40|r"); return end
            summary:SetText(string.format(DFUI.L("团队").." |cffffd46b%d / 40|r   "..DFUI.L("在线").." |cffffd46b%d|r   "..DFUI.L("存活").." |cffffd46b%d|r",total,online,alive))
        end
        local function classButton(i,cn)
            local key=token(cn)
            local b=place(CreateFrame("Button","DFUI_RaidClass"..key,raidInset),customBg,84+(i-1)*41,33,40,29)
            b.icon=framedIcon(b,1,5.5,18)
            classIcon(b.icon,cn)
            b.count=text(b,20,0,20,29,"value","CENTER")
            b.mark=place(b:CreateTexture(nil,"ARTWORK"),b,1,27,38,2)
            b.mark:SetTexture(1,.8,.25)
            controlFeedback(b)
            b:SetScript("OnClick",function()
                if not b.hasMembers then return end
                if filter==key then filter=nil else filter=key end
                layoutRaid()
            end)
            tooltip(b,function()
                tip(b,cn,b.hasMembers and DFUI.L("点击突出显示该职业，再次点击取消。") or DFUI.L("团队中暂无该职业。"))
            end)
            filters[key]=b
        end
        for i,cn in ipairs(classes) do classButton(i,cn) end
        local function raidButton(b,x)
            if not b then return end
            b:ClearAllPoints()
            b:SetPoint("BOTTOM",customBg,"BOTTOM",x,10)
            b:SetWidth(134); b:SetHeight(27)
            DFUI.SkinActionButtons(b)
        end
        local groupWidth=(440-7)/2
        local slotWidth=groupWidth-8
        -- The late-loaded RaidUI treats hiding the window as a drop, and
        -- skips all cleanup if permissions change. Guard only member drags.
        local drag,hideGuard
        local function canArrange()
            return (IsRaidLeader and IsRaidLeader()) or (IsRaidOfficer and IsRaidOfficer())
        end
        local function clearDrop()
            -- Native hit testing can lock both sides of a shared pixel.
            if drag then
                for _,slot in ipairs(dropSlots) do slot:UnlockHighlight() end
            elseif TARGET_RAID_SLOT then TARGET_RAID_SLOT:UnlockHighlight() end
            _G.TARGET_RAID_SLOT=nil
        end
        local function finishDrag(restoreSlot)
            if not drag then return end
            local b=drag.button
            if MOVING_RAID_MEMBER==b then
                b:StopMovingOrSizing()
                _G.MOVING_RAID_MEMBER=nil
            end
            if restoreSlot and b.slot then
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",b.slot,"TOPLEFT",0,0)
            end
            clearDrop()
            b.dfDragBg:Hide()
            b:SetFrameLevel(drag.level)
            drag=nil
            b.syncSocialHover()
        end
        local function validDrag()
            if not canArrange() or MOVING_RAID_MEMBER~=drag.button or drag.count~=GetNumRaidMembers() then return false end
            -- Raid indices may be recycled mid-drag. Health, level and
            -- connectivity changes alone must not interrupt a valid drop.
            for i=1,drag.count do
                local name,_,group=GetRaidRosterInfo(i)
                if drag.names[i]~=name or drag.groups[i]~=group then return false end
            end
            return true
        end
        local function protectDrag(b)
            local start,stop=b:GetScript("OnDragStart"),b:GetScript("OnDragStop")
            if not start or not stop then return end
            if not hideGuard then
                local hide=RaidFrame:GetScript("OnHide")
                RaidFrame:SetScript("OnHide",function(...)
                    finishDrag(true)
                    if hide then hide(unpack(arg)) end
                end)
                hideGuard=true
            end
            b.dfDragBg=paint(b,"BACKGROUND",.05,.07,.10,.98)
            b.dfDragBg:Hide()
            b:SetScript("OnDragStart",function()
                if drag or MOVING_RAID_MEMBER or not canArrange() then return end
                local d={button=b,level=b:GetFrameLevel(),count=GetNumRaidMembers(),names={},groups={}}
                for i=1,d.count do
                    local name,_,group=GetRaidRosterInfo(i)
                    if not name or not group then return end
                    d.names[i],d.groups[i]=name,group
                end
                local id=b:GetID()
                if not b.name or b.name~=d.names[id] or b.subgroup~=d.groups[id] then return end
                clearDrop()
                start()
                if MOVING_RAID_MEMBER~=b then return end
                drag=d
                b:SetFrameLevel(d.level+3)
                b.dfDragBg:Show()
                b.syncSocialHover()
            end)
            b:SetScript("OnDragStop",function()
                if not drag or drag.button~=b then return end
                local slot=TARGET_RAID_SLOT
                if not slot or not MouseIsOver(slot) or not validDrag() then return finishDrag(true) end
                if b.name~=drag.names[b:GetID()] or b.subgroup~=drag.groups[b:GetID()] then return finishDrag(true) end
                local group=slot:GetParent()
                local dest=slot.button and _G[slot.button]
                if group:GetID()==b.subgroup or
                    (slot.button and (not dest or dest.name~=drag.names[dest:GetID()] or drag.groups[dest:GetID()]~=group:GetID())) or
                    (not slot.button and (not group.nextIndex or group.nextIndex>5)) then
                    return finishDrag(true)
                end
                stop()
                -- Native swaps leave the source floating until the server replies.
                finishDrag(dest~=nil)
            end)
            DFUI.GuardPanelPress(b,function() return b.name,b.subgroup end)
        end
        local function layoutGroup(i,n)
            local key="RaidGroup"..i
            local group=_G[key]
            if not group then return end
            if not group.dfSocialGrid then
                place(group,raidInset,math.mod(i-1,2)*(groupWidth+7),math.floor((i-1)/2)*111,groupWidth,107)
                for _,tex in ipairs({group:GetRegions()}) do
                    if tex:GetObjectType()=="Texture" then tex:Hide() end
                end
                local stone=group:CreateTexture(nil,"BACKGROUND")
                stone:SetTexture(DFUI:GetInfoOrCons("tex").."interface\\ui-background-marble.blp")
                stone:SetAllPoints(group)
                stone:SetVertexColor(.55,.55,.55)
                CreateInsetBackdrop(group)
                local label=_G[key.."Label"]
                if label then
                    place(label,group,2,1,212,18)
                    label:SetText(string.format(DFUI.L("第 %d 小队"),i))
                    tooltip(label,function() tip(label,DFUI.L("小队"),help.body) end)
                    DFUI.CreatePanelRowHeader(label,18)
                    local fs=label:GetFontString()
                    if fs then
                        place(fs,label,5,0,153,18)
                        style.Apply(fs,"groupTitle")
                        fs:SetJustifyH("LEFT")
                    end
                    label:SetTextColor(style.Color("groupTitle"))
                end
                group.dfCount=text(label or group,163,0,43,18,"note","RIGHT")
                for j=1,5 do
                    local slot=_G[key.."Slot"..j]
                    if slot then
                        table.insert(dropSlots,slot)
                        place(slot,group,4,20+(j-1)*17,slotWidth,17)
                        if math.mod(j,2)==0 then paint(slot,"BACKGROUND",.65,.68,.75,.06) end
                        -- Keep native LockHighlight but confine it to the lower edge.
                        local drop=slot:GetHighlightTexture()
                        if drop then
                            drop:SetBlendMode("BLEND")
                            drop:SetTexture(.28,.85,.73,.92)
                            drop:SetTexCoord(0,1,0,1)
                            drop:ClearAllPoints()
                            drop:SetPoint("BOTTOMLEFT",slot,"BOTTOMLEFT",1,0)
                            drop:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",-1,0)
                            drop:SetHeight(1)
                        end
                        for _,s in ipairs({slot:GetRegions()}) do
                            if s:GetObjectType()=="FontString" then
                                slot.dfEmpty=s
                                s:SetDrawLayer("OVERLAY")
                                style.Apply(s,"note")
                                s:SetText("+ "..DFUI.L("空位"))
                            end
                        end
                    end
                end
                group.dfSocialGrid=true
            end
            group.dfCount:SetText(n.." / 5")
            for j=1,5 do
                local slot=_G[key.."Slot"..j]
                if slot and slot.dfEmpty then display(slot.dfEmpty,not slot.button) end
            end
        end
        local function markTarget(b)
            if not b or not b.dfHighlight then return end
            local targeted=b.unit and UnitIsUnit and UnitIsUnit(b.unit,"target")
            display(b.dfHighlight,targeted)
            b.syncSocialHover()
            display(b.dfEdge,targeted)
        end
        local function member(i,cls,online,isDead)
            local key="RaidGroupButton"..i
            local b=_G[key]
            if not b then return end
            local name,level,job,rank=_G[key.."Name"],_G[key.."Level"],_G[key.."Class"],_G[key.."RankIcon"]
            if not b.dfIcon then
                b:SetFrameLevel(RaidFrame:GetFrameLevel()+3)
                b:SetWidth(slotWidth); b:SetHeight(17)
                b:SetNormalTexture(nil)
                b.dfIcon,b.dfIconRim=framedIcon(b,7,1.5,14)
                protectDrag(b)
                nativeRowFeedback(b,job)
                b.dfState=text(b,148,0,59,17,"rowSub","RIGHT")
                if name then place(name,b,26,0,82,17); DFUI.SetRoleFont(name,"rowMain") end
                if rank then place(rank,b,109,1,15,15) end
                if level then place(level,b,125,0,21,17); DFUI.SetRoleFont(level,"rowSub") end
                if job then
                    place(job,b,148,0,59,17)
                    local fs=job:GetFontString()
                    if fs then
                        place(fs,job,0,0,59,17)
                        fs:SetJustifyH("RIGHT")
                        DFUI.SetRoleFont(fs,"rowSub")
                    end
                end
            end
            -- Native menus use b.name, and class drag reads the full button text.
            -- Only shorten the visible labels. Rows may be reassigned after a swap.
            if name and b.name then
                fit(name,b.name,82)
                if rank then
                    local x=math.min(109,31+DFUI.MeasureWidth(name:GetText(),name))
                    if b.dfRankX~=x then
                        place(rank,b,x,1,15,15)
                        b.dfRankX=x
                    end
                end
            end
            classIcon(b.dfIcon,cls)
            if b.dfIcon.SetDesaturated then b.dfIcon:SetDesaturated(not online) end
            -- Native dark grey is barely visible at the offline row alpha.
            if not online then
                if name then name:SetTextColor(.78, .74, .65) end
                if level then level:SetTextColor(.78, .74, .65) end
            end
            b.dfRosterAlpha=filter and filter~=cls and .28 or online and 1 or .6
            markTarget(b)
            local state=not online and DFUI.L("离线") or isDead and DFUI.L("阵亡") or nil
            if job and not state then
                local full=job:GetText() or ""
                local short=DFUI.TruncateToWidth(full,59,b.dfState)
                if short~=full then state=short end
            end
            if job then job:SetAlpha(state and 0 or 1) end
            b.dfState:SetText(state or "")
            if online and isDead then b.dfState:SetTextColor(1, .4, .4)
            else b.dfState:SetTextColor(style.Color("rowSub")) end
        end
        layoutRaid=function()
            if not raidInset:IsVisible() then return end
            local total=GetNumRaidMembers and GetNumRaidMembers() or 0
            local ready=total>0 and RaidFrameReadyCheckButton and RaidFrameReadyCheckButton:IsShown()
            raidButton(RaidFrameConvertToRaidButton,-70)
            raidButton(RaidFrameAddMemberButton,ready and -140 or -70)
            raidButton(RaidFrameReadyCheckButton,0)
            raidButton(RaidFrameRaidInfoButton,ready and 140 or 70)
            if RaidFrameRaidDescription then
                place(RaidFrameRaidDescription,raidInset,16,14,408,404)
                style.Apply(RaidFrameRaidDescription,"body")
                RaidFrameRaidDescription:SetJustifyV("TOP")
                RaidFrameRaidDescription:SetJustifyH("LEFT")
                if RaidFrameRaidDescription.SetSpacing then RaidFrameRaidDescription:SetSpacing(4) end
            end
            fit(location,total>0 and GetRealZoneText and GetRealZoneText() or "",144)
            if drag and not validDrag() then finishDrag(true) end
            local canMove=canArrange()
            hint:SetText(total>0 and (canMove and DFUI.L("拖动成员调整小队") or DFUI.L("拖动组名创建框体")) or "")
            if total>0 then
                help:SetHelp(DFUI.L("团队"),canMove and DFUI.L("拖动成员调整小队。拖动组名创建框体。") or DFUI.L("拖动组名创建框体。"))
            else help:SetHelp() end
            local counts,sizes={},{}
            -- Count first so the last member leaving a class clears the highlight
            -- in the same frame. Reuse the roster snapshot for painting.
            if GetRaidRosterInfo then
                for i=1,total do
                    local name,_,group,_,cn,cls,_,up,down=GetRaidRosterInfo(i)
                    cls=cls or token(cn)
                    if cls then counts[cls]=(counts[cls] or 0)+1 end
                    if group then sizes[group]=(sizes[group] or 0)+1 end
                    raidNames[i]=name
                    dead[i]=down and true or false
                    raidClasses[i],raidConnected[i]=cls,up
                end
            end
            if filter and not counts[filter] then filter=nil end
            if GetRaidRosterInfo then
                for i=1,total do member(i,raidClasses[i],raidConnected[i],dead[i]) end
            end
            for cls,b in pairs(filters) do
                b.count:SetText(counts[cls] or 0)
                b.hasMembers=counts[cls]~=nil
                b:SetAlpha(b.hasMembers and 1 or .5)
                b.updateTip()
                display(b.mark,filter==cls)
            end
            updateSummary(total)
            if total>0 then for i=1,8 do layoutGroup(i,sizes[i] or 0) end end
        end
        local queueRaid=queueVisible(raidInset,layoutRaid)
        hooksecurefunc("RaidFrame_Update",queueRaid,true)
        local loader=CreateFrame("Frame")
        loader:RegisterEvent("ADDON_LOADED")
        loader:RegisterEvent("RAID_ROSTER_UPDATE")
        HookScript(raidInset,"OnShow",function()
            loader:RegisterEvent("UNIT_HEALTH")
            loader:RegisterEvent("PLAYER_TARGET_CHANGED")
        end)
        HookScript(raidInset,"OnHide",function()
            finishDrag(true)
            loader:UnregisterEvent("UNIT_HEALTH")
            loader:UnregisterEvent("PLAYER_TARGET_CHANGED")
        end)
        loader:SetScript("OnEvent",function()
            if event=="PLAYER_TARGET_CHANGED" then
                if not raidInset:IsVisible() then return end
                for i=1,GetNumRaidMembers() do markTarget(_G["RaidGroupButton"..i]) end
                return
            elseif event=="UNIT_HEALTH" then
                local _,_,id=string.find(arg1 or "","^raid(%d+)$")
                if not id or not GetRaidRosterInfo then return end
                local index=tonumber(id)
                if index<1 or index>GetNumRaidMembers() then return end
                local name,_,_,_,cn,cls,_,up,down=GetRaidRosterInfo(index)
                -- Only structural changes require reading and laying out all 40 rows.
                if name and name==raidNames[index] and (cls or token(cn))==raidClasses[index] then
                    down=down and true or false
                    if dead[index]~=down or raidConnected[index]~=up then
                        dead[index],raidConnected[index]=down,up
                        member(index,raidClasses[index],up,down)
                        updateSummary(GetNumRaidMembers())
                    end
                    return
                end
            elseif event=="ADDON_LOADED" and arg1~="Blizzard_RaidUI" then return end
            queueRaid()
        end)
    end

    DFUI.SkinActionButtons(
        FriendsFrameIgnorePlayerButton, FriendsFrameStopIgnoreButton,
        GuildMemberRemoveButton, GuildMemberGroupInviteButton,
        GuildControlPopupFrameCancelButton, GuildControlPopupAcceptButton,
        GuildInfoSaveButton, GuildInfoCancelButton
    )
    CenterFrame(FriendsFrame)
    HookScript(FriendsFrame, "OnShow", function()
        customBg:Show()
        UpdateGuildTab()
        -- 原生 OnShow 已调用 FriendsFrame_Update。有效页只恢复内容，不重放查询和切页。
        local index = FriendsFrame.selectedTab
        if not socialInsets[index] or (index == 3 and not IsInGuild()) then
            safeTabClick(1)
        else
            showOnlyInset(socialInsets[index])
        end
        reanchorScrollFrames()
    end)

    customBg:AddTab(DFUI.L("团队"), function()
        hideDropDown()
        FriendsFrame.selectedTab = 4
        FriendsFrame_ShowSubFrame("RaidFrame")
        PanelTemplates_SetTab(FriendsFrame, 4)
        FriendsFrame_Update()
        showOnlyInset(raidInset)
    end, 104, 10)

    -- 快捷键和 ShowWhoPanel 都会刷新原生页。只同步已生效的选择，
    -- 不重放点击、查询或音效，也不改变客户端拒绝的公会切页。
    hooksecurefunc("FriendsFrame_Update", function()
        if not FriendsFrame:IsVisible() then return end
        local index = FriendsFrame.selectedTab
        local tab = customBg.Tabs[index]
        if not tab or tab == customBg.selectedTab then return end
        hideDropDown()
        customBg.selectedTab:SetSelected(false)
        tab:SetSelected(true)
        customBg.selectedTab = tab
        showOnlyInset(socialInsets[index])
    end, true)

    local callbacks = {}
    DFUI:NewCallbacks("Social", callbacks)
end)
