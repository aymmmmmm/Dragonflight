setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

local function stripe(parent,alpha)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetTexture(TEX.."character\\doll-line.tga")
    t:SetAllPoints(parent)
    t:SetAlpha(alpha)
    return t
end

-- Player and inspect use the same 10.1 art, even with Character disabled.
function DFUI.SkinHonorPage(prefix,inset)
    local frame=getglobal(prefix)
    if not frame or frame.dfHonor then return end
    -- The right tiles start at x=275 vs 22 on the left (253 pixel stride).
    -- Crop the overlap and the transparent right/bottom padding, leaving 319 x 363.
    local function quadrant(name,x,y,width,height)
        local t=frame:CreateTexture(nil,"BACKGROUND")
        t:SetTexture(TEX.."character\\honor-"..name..".tga")
        t:SetTexCoord(0,width/(x==0 and 256 or 128),0,height/(y==0 and 256 or 128))
        t:SetWidth(width)
        t:SetHeight(height)
        t:SetPoint("TOPLEFT",inset,"TOP",x-159.5,-2-y)
        return t
    end
    frame.dfHonor={
        quadrant("tl",0,0,253,256),quadrant("tr",253,0,66,256),
        quadrant("bl",0,256,253,107),quadrant("br",253,256,66,107),
    }
    local function part(key) return getglobal(prefix..key) end
    local function anchor(w,point,x,y)
        if not w then return end
        w:ClearAllPoints()
        w:SetPoint(point,inset,"TOP",x,-y)
    end
    local bar=part("ProgressBar")
    if bar then
        anchor(bar,"TOP",0,6)
        bar:SetWidth(311)
        bar:SetHeight(28)
        bar:SetStatusBarTexture(TEX.."character\\doll-skills-bar.tga")
    end
    anchor(part("CurrentHonor"),"RIGHT",143,-13)
    local function centerRank()
        local title,rank=part("CurrentPVPTitle"),part("CurrentPVPRank")
        if not title or not rank then return end
        local badge=part("PvPIcon")
        anchor(badge,"CENTER",-130,20)
        anchor(rank,"RIGHT",143,20)
        rank:SetTextColor(1,.85,.5)
        title:SetWidth(0)
        local reserve=math.max(60,rank:GetStringWidth()+6)
        title:SetWidth(math.min(math.max(1,title:GetStringWidth()),math.max(1,246-reserve)))
        anchor(title,"CENTER",math.min(0,(40-reserve)/2),20)
        for _,suffix in ipairs({"CurrentDKValue","LifeTimeDKValue"}) do
            local dk=part(suffix)
            if dk then
                if tonumber(dk:GetText())==0 then dk:SetTextColor(.85,.82,.78)
                else dk:SetTextColor(1,.42,.36) end
            end
        end
    end
    centerRank()
    local update=getglobal(prefix.."_Update")
    if update then
        setglobal(prefix.."_Update",function(all)
            update(all)
            centerRank()
        end)
    end
    local groups={
        {"CurrentSessionTitle","CurrentHK","CurrentDK"},
        {"YesterdayTitle","YesterdayHK","YesterdayContribution"},
        {"ThisWeekTitle","ThisWeekHK","ThisWeekContribution"},
        {"LastWeekTitle","LastWeekHK","LastWeekContribution","LastWeekStanding"},
        {"LifeTimeTitle","LifeTimeHK","LifeTimeDK","LifeTimeRank"},
    }
    -- The partitions are part of the art. Their heights are not uniform.
    local centers={53,106,161,214,292}
    for index,group in ipairs(groups) do
        local y=centers[index]
        local heading=part(group[1])
        anchor(heading,"LEFT",-140,y)
        if heading then heading:SetTextColor(1,.85,.5) end
        for i=2,table.getn(group) do
            local row=part(group[i])
            anchor(row,"CENTER",0,y+(i-1)*(index<4 and 14 or 15))
            if row then
                row:SetWidth(278)
                if math.mod(i,2)==0 then stripe(row,.23) end
                local label=part(group[i].."Text")
                if label then label:SetTextColor(.91,.87,.78) end
                local value=part(group[i].."Value")
                if value and not string.find(group[i],"[HD]K$") then value:SetTextColor(1,1,1) end
            end
        end
    end
end

local function winRate(details,period)
    local games=getglobal(details..period.."Games")
    local wins=getglobal(details..period.."Wins")
    local n=games and tonumber(games:GetText())
    local w=wins and tonumber(wins:GetText())
    if not n or n<=0 or not w or w<0 or w>n then return "—" end
    return math.floor(100*w/n+.5).."%"
end

-- Reflow label anchors only. Native wins, losses and ranks follow their columns.
local function arenaColumns(details,key,bracket)
    local week=getglobal(key.."WeekLabel")
    if week then
        week:SetWidth(49)
        if GetLocale()=="zhCN" then week:SetText("本周") end
    end
    local games=getglobal(key.."GamesLabel")
    local wl=getglobal(key.."WinLossLabel")
    local rank=getglobal(key.."RankLabel")
    if games and wl and rank then
        games:SetWidth(42)
        wl:SetWidth(68)
        rank:SetWidth(52)
        rank:ClearAllPoints()
        rank:SetPoint("LEFT",wl,"RIGHT",50,0)
        local label=details:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        label:SetTextColor(.84,.8,.74)
        label:SetText(GetLocale()=="zhCN" and "胜率" or "Win %")
        label:SetPoint("LEFT",wl,"RIGHT",0,0)
        label:SetWidth(50)
        local tint=details:CreateTexture(nil,"BACKGROUND")
        tint:SetTexture(TEX.."character\\doll-line.tga")
        tint:SetPoint("TOPLEFT",details,"TOPLEFT",16,-51)
        tint:SetWidth(268)
        tint:SetHeight(16)
        tint:SetAlpha(.25)
    end
    local kind=details:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    kind:SetPoint("TOP",details,"TOPLEFT",162,-16)
    kind:SetText(bracket)
    local rating=getglobal(key.."Rating")
    if rating then rating:SetTextColor(1,.95,.76) end
    local rates={}
    for _,period in ipairs({"Week","Season"}) do
        local sep=getglobal(key..period.."Separator")
        if sep and wl then
            local rate=details:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            rate:SetPoint("CENTER",sep,"CENTER",61,0)
            rates[period]=rate
        end
    end
    return rates
end

-- Both ArenaFrame.xml and InspectArenaFrame.xml inherit ArenaTeamTemplate.
-- Keep its UI-Character-PVP-Elements border, crest, roster and click scripts.
function DFUI.SkinArenaTeams(prefix,inset)
    local page=getglobal(prefix)
    if not page or page.dfArenaRows then return end
    local rows={}
    page.dfArenaRows=rows
    local inspecting=prefix=="InspectArenaFrame"
    if inspecting then
        -- Inspect has no honor/arena subtabs or personal points above the inset.
        local title=page:CreateFontString(nil,"OVERLAY","GameFontNormal")
        title:SetPoint("CENTER",inset,"TOP",0,13)
        title:SetText(GetLocale()=="zhCN" and "竞技场战队" or "Arena Teams")
    end
    local points=getglobal(prefix.."Points")
    if points then
        points:ClearAllPoints()
        points:SetPoint("RIGHT",inset,"TOPRIGHT",-9,13)
        points:SetWidth(76)
        points:SetHeight(22)
    end
    for i=1,3 do
        local name=prefix.."Team"..i
        local team=getglobal(name)
        if team then
            team:ClearAllPoints()
            -- 368 high inset: 12 margin, three 100-high rims, two 22 gaps.
            team:SetPoint("TOP",inset,"TOP",0,-12-(i-1)*122)
            for _,edge in ipairs({"Top","Left","Right","Bottom"}) do
                local t=getglobal(name..edge)
                if t then t:SetTexture(TEX.."character\\doll-pvp-elements.tga") end
            end
            local teamName=getglobal(name.."DetailsName")
            local teamDetails=getglobal(name.."Details")
            if teamDetails then
                local bracket=({"2v2","3v3","5v5"})[i]
                local key=name.."Details"
                table.insert(rows,{team=team,details=teamDetails,key=key,bracket=bracket,
                    empty=getglobal(name.."Text"),weekRank=getglobal(key.."WeekRank"),
                    rates=arenaColumns(teamDetails,key,bracket)})
            end
            if inspecting and teamName and teamDetails then
                -- InspectArenaFrame fills the name but never sets its anchor.
                teamName:ClearAllPoints()
                teamName:SetPoint("TOPLEFT",teamDetails,"TOPLEFT",18,-16)
                teamName:SetWidth(124)
            end
            local bg=getglobal(name.."Background")
            if bg then
                bg:SetTexture(TEX.."character\\doll-pvp-elements.tga")
                bg:SetTexCoord(15/512,350/512,11/512,106/512)
                bg:SetVertexColor(.72,.72,.72)
            end
        end
    end
    -- Run after Turtle resets details on inspect and populates them on S2C_INFO.
    local received=false
    local function syncTeams()
        local cn=GetLocale()=="zhCN"
        for _,row in ipairs(rows) do
            local occupied=row.details:IsShown()
            row.team:SetAlpha(occupied and 1 or .4)
            if occupied then
                local name=getglobal(row.key.."Name")
                local disband=getglobal(row.key.."DisbandButton")
                if name then name:SetWidth(disband and disband:IsShown() and 104 or 124) end
                for period,label in pairs(row.rates) do
                    local text=winRate(row.key,period)
                    label:SetText(text)
                    if text=="—" then label:SetTextColor(.8,.8,.8)
                    else label:SetTextColor(.52,.94,.62) end
                end
            elseif row.empty then
                local note=cn and "等待数据" or "Waiting"
                if received then
                    if inspecting then note=cn and "暂无战队记录" or "No team record"
                    else note=cn and "未加入战队" or "No team" end
                end
                row.empty:SetText(row.bracket.."  "..note)
                row.empty:SetTextColor(1,.95,.84)
            end
            -- Both native handlers write a literal 0 here. Leave actual ranks alone.
            if occupied and row.weekRank and tonumber(row.weekRank:GetText())==0 then
                row.weekRank:SetText("—")
            end
        end
    end
    HookScript(page,"OnShow",function()
        received=false
        syncTeams()
    end)
    HookScript(page,"OnEvent",function()
        if event~="CHAT_MSG_ADDON" or arg1~="TW_ARENA" or type(arg2)~="string" then return end
        local _,_,who,payload=string.find(arg2,"^S2C_INFO;([^;]+);(.*)$")
        if inspecting then
            if who and who==UnitName("target") and payload~="" then received=true end
        elseif not who and string.find(arg2,"^S2C_INFO;.+") then received=true end
        if string.sub(arg2,1,9)=="S2C_INFO;" then syncTeams() end
    end)
    syncTeams()
    local details=getglobal(prefix.."DetailsFrame")
    if details then
        details:ClearAllPoints()
        details:SetPoint("TOPLEFT",inset,"TOPRIGHT",12,38)
        details:SetBackdrop({bgFile=TEX.."interface\\UI-Background-Rock.blp"})
        DFUI.ApplyDiamondMetalBorder(details,{cornerSize=30})
        local heading=getglobal(prefix.."DetailsFrameTitle")
        if heading and not inspecting then
            local function rosterTitle()
                local team=page.currentTeam and getglobal(prefix.."Team"..page.currentTeam.."DetailsName")
                local title=team and team:GetText()
                local suffix=GetLocale()=="zhCN" and "成员" or "Members"
                heading:SetText(title and (DFUI.TruncateToWidth(title,108,heading).." · "..suffix) or suffix)
            end
            HookScript(details,"OnShow",rosterTitle)
            local updates={}
            for i=1,5 do
                local key=prefix.."DetailsFrameMember"..i
                local member=getglobal(key)
                local captain=getglobal(key.."CaptainIcon")
                local kick=getglobal(key.."KickButton")
                if member and captain and kick then
                    local label=member:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                    local name=getglobal(key.."Name")
                    label:SetPoint("RIGHT",kick,"LEFT",2,0)
                    if name then name:SetWidth(85) end
                    local function role()
                        if captain:IsShown() then
                            label:SetText(GetLocale()=="zhCN" and "队长" or "Leader")
                            label:SetTextColor(1,.85,.5)
                        elseif kick:IsShown() then
                            label:SetText(GetLocale()=="zhCN" and "移除" or "Remove")
                            label:SetTextColor(1,.52,.47)
                        else label:SetText("") end
                    end
                    table.insert(updates,role)
                end
            end
            HookScript(page,"OnEvent",function()
                if event=="CHAT_MSG_ADDON" and arg1=="TW_ARENA" and type(arg2)=="string"
                    and string.find(arg2,"^S2C_ROSTER;") then
                    rosterTitle()
                    for _,update in ipairs(updates) do update() end
                end
            end)
        end
    end
end

DFUI:NewDefaults("Character", {
    enabled = {true},
    showItemRarity = {true, "checkbox", nil, nil, "面板美化", 1, "角色与观察显示装备品质边框", nil, nil},
})

DFUI:NewMod("Character", 5, function()
    -- 通用：隐藏框架所有暴雪背景纹理，保留图标/按钮相关
    local function HideBlizzardTextures(frame)
        if not frame then return end
        local regions = {frame:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local name = region:GetName()
                local texture = region:GetTexture()
                local skip = false
                if name then
                    if string.find(name, "Icon") or string.find(name, "Portrait") or string.find(name, "Check") or string.find(name, "Highlight") then
                        skip = true
                    end
                end
                if texture and (string.find(texture, "Icon") or string.find(texture, "Portrait") or string.find(texture, "StatusBar")) then
                    skip = true
                end
                if not skip then
                    region:Hide()
                end
            end
        end
    end

    -- 隐藏子框体上的暴雪纹理
    local frames = {PaperDollFrame, PetPaperDollFrame, SkillFrame, ReputationFrame, HonorFrame}
    for _, frame in ipairs(frames) do
        if frame then
            local regions = {frame:GetRegions()}
            for i = 1, table.getn(regions) do
                local region = regions[i]
                if region:GetObjectType() == "Texture" then
                    local texture = region:GetTexture()
                    if texture and (string.find(texture, "UI%-Character%-") or string.find(texture, "PaperDoll")) then
                        region:Hide()
                    end
                end
            end
        end
    end

    -- 隐藏 CharacterFrame 自身的背景/边框纹理（用 SetAlpha(0) 防止 tab 切换时被 Show 恢复）
    local cfRegions = {CharacterFrame:GetRegions()}
    for i = 1, table.getn(cfRegions) do
        local region = cfRegions[i]
        if region:GetObjectType() == "Texture" then
            local name = region:GetName()
            if not (name and string.find(name, "Portrait")) then
                region:SetAlpha(0)
            end
        end
    end

    -- 通用隐藏：清除 SkillFrame / ReputationFrame 上不匹配特定模式的残余纹理
    HideBlizzardTextures(SkillFrame)
    HideBlizzardTextures(ReputationFrame)

    -- 彻底清掉 SkillFrame 原生滚动条（含轨道/边框/底纹/箭头/滑块），鼠标滚轮仍可滚
    local function NukeScrollBar(f)
        if not f then return end
        f:Hide()
        f:SetAlpha(0)
        local regions = {f:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.SetTexture then r:SetTexture(nil) end
            if r.Hide then r:Hide() end
        end
        local children = {f:GetChildren()}
        for i = 1, table.getn(children) do
            NukeScrollBar(children[i])
        end
    end

    -- 隐藏 vanilla 滚动条视觉（箭头/轨道/thumb），保留 frame；视觉由 DFUI.CreateMinimalScrollbar 接管
    local function KeepArrowsHideTrack(sbName)
        local sb = getglobal(sbName)
        if not sb then return end
        sb._dfScrollSkinned = true   -- 抢先占位，挡 scrollbar.lua 的 ChatIcon 换肤/青铜 thumb
        sb:Show(); sb:SetAlpha(1)
        local top = getglobal(sbName.."Top")
        local mid = getglobal(sbName.."Middle")
        local bot = getglobal(sbName.."Bottom")
        if top and top.SetTexture then top:SetTexture(nil); top:Hide() end
        if mid and mid.SetTexture then mid:SetTexture(nil); mid:Hide() end
        if bot and bot.SetTexture then bot:SetTexture(nil); bot:Hide() end
        local thumb = sb.GetThumbTexture and sb:GetThumbTexture()
        if thumb then thumb:SetTexture(nil) end
        -- 上下按钮隐藏（视觉改由 DFUI.CreateMinimalScrollbar 接管）；alpha0+EnableMouse(false) 保活，不 Hide frame
        local function hideArrow(btn)
            if not btn then return end
            btn._dfScrollSkinned = true
            btn:SetAlpha(0); btn:EnableMouse(false)
        end
        hideArrow(getglobal(sbName.."ScrollUpButton"))
        hideArrow(getglobal(sbName.."ScrollDownButton"))
    end

    -- 再扫一遍 SkillListScrollFrame 自身的装饰纹理（残留竖条/边框/小箭头来源）
    if SkillListScrollFrame then
        local regions = {SkillListScrollFrame:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                r:SetTexture(nil); r:Hide()
            end
        end
        -- nuke SkillListScrollFrame 上所有 child frame（除内容承载 ScrollChildFrame）
        local scrollChild = SkillListScrollFrame:GetScrollChild()
        local children = {SkillListScrollFrame:GetChildren()}
        local sb = SkillListScrollFrameScrollBar
        for i = 1, table.getn(children) do
            if children[i] ~= scrollChild and children[i] ~= sb then
                NukeScrollBar(children[i])
            end
        end
    end

    -- 强清 SkillFrame 自身所有 texture（绕过 HideBlizzardTextures 的过滤白名单）
    if SkillFrame then
        local regions = {SkillFrame:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                r:SetTexture(nil); r:Hide()
            end
        end
    end

    -- Keep the native ScrollChild and its text, status bar and buttons together.
    HideBlizzardTextures(SkillDetailScrollFrame)

    -- 声望 tab 跟技能 tab 同等处理：清 ReputationListScrollFrame regions/children
    if ReputationListScrollFrame then
        local regions = {ReputationListScrollFrame:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                r:SetTexture(nil); r:Hide()
            end
        end
        local scrollChild = ReputationListScrollFrame:GetScrollChild()
        local children = {ReputationListScrollFrame:GetChildren()}
        local sb = ReputationListScrollFrameScrollBar
        for i = 1, table.getn(children) do
            if children[i] ~= scrollChild and children[i] ~= sb then
                NukeScrollBar(children[i])
            end
        end
    end

    -- 声望 tab 强清 ReputationFrame regions（绕过 HideBlizzardTextures 白名单过滤）
    if ReputationFrame then
        local regions = {ReputationFrame:GetRegions()}
        for i = 1, table.getn(regions) do
            local r = regions[i]
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                r:SetTexture(nil); r:Hide()
            end
        end
    end

    CharacterFrameTab1:Hide()
    CharacterFrameTab2:Hide()
    CharacterFrameTab3:Hide()
    CharacterFrameTab4:Hide()
    CharacterFrameTab5:Hide()
    CharacterFrameCloseButton:Hide()
    PetPaperDollCloseButton:Hide()
    SkillFrameCancelButton:Hide()

    HideBlizzardTextures(SkillFrameExpandButtonFrame)

    local titlesDropdown = PaperDollFrameTitlesDropdown
    if titlesDropdown then
        -- 只隐藏暴雪背景纹理，不动位置、不动文字
        local regions = {titlesDropdown:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local name = region:GetName()
                -- 保留文字（FontString不会进这里）和箭头按钮纹理
                if not name or not string.find(name, "Button") then
                    region:SetTexture(nil)
                end
            end
        end

        -- 缩短宽度
        titlesDropdown:SetWidth(180)

        -- 重新定位箭头按钮到框体内
        local titleBtn = PaperDollFrameTitlesDropdownButton
        if titleBtn then
            titleBtn:ClearAllPoints()
            titleBtn:SetPoint("RIGHT", titlesDropdown, "RIGHT", -18, 2)
        end

        -- 重新定位称号文字到框体内
        local titleText = PaperDollFrameTitlesDropdownText
        if titleText then
            titleText:ClearAllPoints()
            titleText:SetPoint("LEFT", titlesDropdown, "LEFT", 24, 2)
            titleText:SetPoint("RIGHT", titleBtn or titlesDropdown, "LEFT", -4, 0)
        end

        -- 暗色背景框，和面板岩石背景融合
        local titleBg = CreateFrame("Frame", nil, titlesDropdown)
        titleBg:SetPoint("TOPLEFT", titlesDropdown, "TOPLEFT", 16, 0)
        titleBg:SetPoint("BOTTOMRIGHT", titlesDropdown, "BOTTOMRIGHT", -16, 4)
        titleBg:SetFrameLevel(titlesDropdown:GetFrameLevel())
        titleBg:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10,
            insets = {left = 2, right = 2, top = 2, bottom = 2},
        })
        titleBg:SetBackdropColor(0.06, 0.06, 0.06, 0.85)
        titleBg:SetBackdropBorderColor(0.35, 0.32, 0.28, 0.7)
    end


    local customBg = DFUI.CreatePaperDollFrame("DFUI_CharacterBg", CharacterFrame, 384, 512, 1)
    -- Only resize the shell. Other pages still use the 1.12 frame dimensions.
    local _, class = UnitClass("player")
    local coords = DFUI_CLASS_ICON_COORDS[class]
    if coords then
        customBg.portrait:SetTexture(TEX .. "ui\\UI-Classes-Circles.tga")
        customBg.portrait:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    end
    local function sizeBackground(width, height)
        customBg:ClearAllPoints()
        customBg:SetPoint("TOPLEFT", CharacterFrame, "TOPLEFT", 12, -12)
        if coords then
            if width then customBg.portrait:Show() else customBg.portrait:Hide() end
            CharacterFramePortrait:SetAlpha(width and 0 or 1)
        end
        if width then
            customBg:SetWidth(width)
            customBg:SetHeight(height)
            CharacterNameText:SetTextColor(1, 1, 1)
        else
            customBg:SetPoint("BOTTOMRIGHT", CharacterFrame, "BOTTOMRIGHT", -32, 75)
            local c = DFUI.PANEL_TITLE_COLOR
            CharacterNameText:SetTextColor(c.r, c.g, c.b)
        end
    end
    sizeBackground()
    DFUI.StylePanelTitle(customBg, CharacterNameText, nil, {leftInset=58})
    customBg.usePanelTabStates=true
    customBg:SetFrameLevel(CharacterFrame:GetFrameLevel() + 1)
    customBg.Bg:SetDrawLayer("BACKGROUND", -1)

    CharacterFramePortrait:SetParent(customBg)
    CharacterFramePortrait:SetDrawLayer("BORDER", 0)

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(CharacterFrame) end, customBg)

    -- 声望 Tab 凹陷容器（retail-style 9-slice + marble 底）
    local function place(widget,point,parent,relative,x,y,width,height)
        if not widget then return end
        widget:ClearAllPoints()
        widget:SetPoint(point,parent,relative,x,y)
        if width then widget:SetWidth(width) end
        if height then widget:SetHeight(height) end
    end

    local function textHeight(text)
        if not text or not text:IsShown() then return 0 end
        return math.max(text.GetStringHeight and text:GetStringHeight() or 0,text:GetHeight() or 0)
    end

    local petInset=DFUI.CreateRetailInset(customBg,{
        name="DFUI_PetInset", anchors={5,-60,-5,6}, followFrame=PetPaperDollFrame,
    })
    PetPaperDollFrame:SetFrameLevel(petInset:GetFrameLevel()+1)
    -- ChangeCharacterFrameEra uses the visible metal frame for these offsets.
    -- PetModelFrame keeps Model_OnUpdate and its original rotation buttons.
    place(PetNameText,"CENTER",customBg,"TOP",0,-11,216,14)
    place(PetLevelText,"TOP",customBg,"TOP",0,-27)
    place(PetLoyaltyText,"TOP",PetLevelText,"BOTTOM",0,-2)
    place(PetModelFrame,"TOPLEFT",customBg,"TOPLEFT",9,-66,318,224)
    place(PetModelFrameRotateLeftButton,"TOPLEFT",PetModelFrame,"TOPLEFT",0,0)
    place(PetModelFrameRotateRightButton,"TOPLEFT",PetModelFrameRotateLeftButton,"TOPRIGHT",0,0)
    place(PetResistanceFrame,"TOPRIGHT",PetModelFrame,"TOPRIGHT",0,0)
    -- 87 units between the model and XP. Keep the native stat frames and tooltips.
    local attributes=PetAttributesFrame
    place(attributes,"TOP",customBg,"TOP",0,-290,312,86)
    if attributes then
        HideBlizzardTextures(attributes)
        local cn=GetLocale()=="zhCN"
        local combat={"Attack","AttackPower","Damage","Defense","Armor"}
        for column,caption in ipairs({cn and "主属性" or "Attributes",cn and "战斗属性" or "Combat"}) do
            local x=(column-1)*158
            local art=attributes:CreateTexture(nil,"BACKGROUND")
            art:SetTexture(TEX.."character\\doll-title.tga")
            place(art,"TOPLEFT",attributes,"TOPLEFT",x,0,154,20)
            local title=attributes:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            title:SetTextColor(1,.85,.5)
            title:SetText(caption)
            title:SetPoint("CENTER",art,"CENTER",0,0)
            for i=1,5 do
                local key=column==1 and "PetStatFrame"..i or "Pet"..combat[i].."Frame"
                local stat=getglobal(key)
                if stat then
                    place(stat,"TOPLEFT",attributes,"TOPLEFT",x+6,-20-(i-1)*13,142,13)
                    if math.mod(i,2)==0 then stripe(stat,.27) end
                    local label=getglobal(key.."Label")
                    if label then label:SetTextColor(.91,.87,.78) end
                end
            end
        end
    end
    local xp=PetPaperDollFrameExpBar
    if xp then
        place(xp,"BOTTOM",customBg,"BOTTOM",0,36,312,11)
        for _,t in ipairs({xp:GetRegions()}) do
            if t:GetObjectType()=="Texture" and string.find(t:GetTexture() or "","UI%-MainMenuBar%-Dwarf") then
                t:Hide()
            end
        end
        xp:SetStatusBarTexture(TEX.."character\\fill-white.tga")
        local edge=xp:CreateTexture(nil,"ARTWORK")
        edge:SetTexture(TEX.."character\\atlas-professions.tga")
        edge:SetTexCoord(1364/2048,1806/2048,136/1024,155/1024)
        edge:SetPoint("TOPLEFT",xp,"TOPLEFT",-1,1)
        edge:SetPoint("BOTTOMRIGHT",xp,"BOTTOMRIGHT",1,-1)
    end
    -- Reuse the ThinGoldEdgeTemplate export used by the trade money frame.
    local training=PetPaperDollFrame:CreateTexture(nil,"BACKGROUND")
    training:SetTexture(TEX.."panels\\df\\trade\\money.tga")
    place(training,"BOTTOM",customBg,"BOTTOM",0,7,312,22)
    place(PetTrainingPointLabel,"LEFT",training,"LEFT",16,0)
    place(PetTrainingPointText,"RIGHT",training,"RIGHT",-16,0)
    if PetTrainingPointText then PetTrainingPointText:SetDrawLayer("OVERLAY") end
    if PetTrainingPointLabel then PetTrainingPointLabel:SetDrawLayer("OVERLAY") end
    local petIcon=PetPaperDollFrame:CreateTexture(nil,"OVERLAY")
    petIcon:SetWidth(18)
    petIcon:SetHeight(18)
    petIcon:Hide()
    local function syncPetXP()
        local hasPet,gainsXP=HasPetUI()
        local text=PetPaperDollFrameExpBarText
        if text and GetPetExperience then
            if hasPet and gainsXP then
                local value,maximum=GetPetExperience()
                if value and maximum and maximum>0 then
                    text:SetText((XP or "XP").."  "..value.." / "..maximum)
                    text:Show()
                    return
                end
            end
            text:Hide()
        end
    end
    local function syncPetFooter()
        local hasPet,gainsXP=HasPetUI()
        if hasPet and PetLevelText and SetPortraitTexture and UnitExists and UnitExists("pet") then
            SetPortraitTexture(petIcon,"pet")
            petIcon:SetPoint("RIGHT",PetLevelText,"LEFT",-4,0)
            petIcon:Show()
        else petIcon:Hide() end
        if hasPet and gainsXP then training:Show() else training:Hide() end
        syncPetXP()
    end
    if xp then
        HookScript(xp,"OnEvent",syncPetXP)
        HookScript(xp,"OnLeave",syncPetXP)
    end
    HookScript(PetPaperDollFrame,"OnShow",syncPetFooter)
    HookScript(PetPaperDollFrame,"OnEvent",syncPetFooter)
    syncPetFooter()

    local reputationInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_ReputationInset",
        anchors     = {3, -65, -6, 6},
        followFrame = ReputationFrame,
    })

    ReputationFrame:SetFrameLevel(reputationInset:GetFrameLevel()+1)
    -- 1.12 leaves existing XML children at their original levels when a
    -- parent is raised. Keep the native dialog and its controls above the page.
    local dialog=ReputationDetailFrame
    if dialog then
        dialog:SetFrameLevel(ReputationFrame:GetFrameLevel()+1)
        for _,key in ipairs({"AtWar","Inactive","MainScreen"}) do
            local box=getglobal("ReputationDetail"..key.."CheckBox")
            if box then box:SetFrameLevel(dialog:GetFrameLevel()+1) end
        end
        dialog:SetBackdrop(nil)
        for _,t in ipairs({dialog:GetRegions()}) do
            if t:GetObjectType()=="Texture" then t:Hide() end
        end
        -- Anchor the paper above the native controls. The rock backing and
        -- metal rim follow the entire dialog, including long descriptions.
        local rock=dialog:CreateTexture(nil,"BACKGROUND")
        rock:SetTexture(TEX.."interface\\UI-Background-Rock.blp")
        rock:SetAllPoints(dialog)
        rock:SetVertexColor(.55,.55,.55)
        local paper=DFUI.CreateParchment(dialog,{8,-10,-8,68})
        paper:SetDrawLayer("BORDER")
        local inset=DFUI.CreateRetailInset(dialog,{
            name="DFUI_ReputationDetailInset", anchors={6,-8,-6,68},
        })
        inset.bg:Hide()
        inset:Show()
        local rim=DFUI.ApplyDiamondMetalBorder(dialog,{
            name="DFUI_ReputationDetailBorder", cornerSize=30,
        })
        rim:ClearAllPoints()
        rim:SetPoint("TOPLEFT",dialog,"TOPLEFT",-1,1)
        rim:SetPoint("BOTTOMRIGHT",dialog,"BOTTOMRIGHT",1,-1)
        if ReputationDetailCloseButton then ReputationDetailCloseButton:Hide() end
        local close=DFUI.CreateRedButton(dialog,"close",function() dialog:Hide() end)
        place(close,"TOPRIGHT",dialog,"TOPRIGHT",-2,-2,20,20)
        close:SetFrameLevel(rim:GetFrameLevel()+1)
        ReputationDetailFactionName:SetTextColor(.28,.15,.06)
        ReputationDetailFactionDescription:SetTextColor(.21,.12,.05)
        dialog.dfProgress=dialog:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        dialog.dfProgress:SetTextColor(.34,.18,.06)
        place(dialog.dfProgress,"TOPLEFT",ReputationDetailFactionName,"BOTTOMLEFT",0,-2,170,14)
        dialog.dfProgress:SetJustifyH("LEFT")
        dialog.dfProgress:Hide()
    end
    place(ReputationFrameFactionLabel,"TOPLEFT",customBg,"TOPLEFT",70,-42)
    place(ReputationFrameStandingLabel,"TOPLEFT",customBg,"TOPLEFT",215,-42)
    -- 10.1 ReputationFrame.xml: a 20-unit row plus 2 units of spacing.
    -- Turtle uses a separate 26-unit logical scroll step; never change that global.
    place(ReputationListScrollFrame,"TOPLEFT",reputationInset,"TOPLEFT",4,-4,303,347)
    local dollTex=TEX.."character\\doll-"
    -- The native OnEnter temporarily replaces standing with exact values.
    local function refreshStanding(bar,standing)
        if not standing or not bar.standingText then return end
        if bar.dfHovered and bar.tooltip then
            standing:SetText(bar.tooltip)
            return
        end
        local text=bar.standingText
        standing:SetText(text)
        if not bar.dfSelected:IsShown() then return end
        local low,high=bar:GetMinMaxValues()
        if high and low and high>low then
            local percent=math.floor(100*(bar:GetValue()-low)/(high-low))
            standing:SetText(text.." · "..percent.."%")
            if standing:GetStringWidth()>98 then standing:SetText(text) end
        end
    end
    -- Keep the native fill and add a soft vertical shadow.
    local function styleProgress(bar)
        bar:SetStatusBarTexture(TEX.."character\\barfill-mid.tga")
        local shade=bar:CreateTexture(nil,"BORDER")
        shade:SetTexture("Interface\\Buttons\\WHITE8X8")
        shade:SetAllPoints(bar)
        shade:SetGradientAlpha("VERTICAL",0,0,0,.14,0,0,0,0)
    end
    for i=1,(NUM_FACTIONS_DISPLAYED or 15) do
        local key="ReputationBar"..i
        local bar=getglobal(key)
        local y=-10-(i-1)*22
        local header=getglobal("ReputationHeader"..i)
        place(header,"LEFT",ReputationListScrollFrame,"TOPLEFT",2,y,291,20)
        if header then stripe(header,.48) end
        local label=getglobal("ReputationHeader"..i.."NormalText")
        place(label,"LEFT",header,"LEFT",26,0,262,12)
        if bar then
            place(bar,"RIGHT",ReputationListScrollFrame,"TOPRIGHT",-12,y,101,13)
            bar:EnableMouse(true)
            styleProgress(bar)
            bar:SetHitRectInsets(-165,-3,-4,-4)
            -- Standalone 10.1 slices avoid sampling neighboring rows at fractional scale.
            local function piece(suffix,file,x,width)
                local tex=getglobal(key..suffix) or bar:CreateTexture(nil,"ARTWORK")
                tex:SetTexture(dollTex.."rep-"..file..".tga")
                tex:SetTexCoord(0,1,0,1)
                place(tex,"LEFT",bar,"LEFT",x,0,width,21)
                return tex
            end
            bar.dfName=piece("ReputationBarLeft","name",-165,165)
            bar.dfWatch=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
            bar.dfWatch:SetText(GetLocale()=="zhCN" and "追踪" or "Tracked")
            bar.dfWatch:SetTextColor(.58,.93,.69)
            bar.dfWatch:Hide()
            bar.dfSelected=bar:CreateTexture(nil,"OVERLAY")
            bar.dfSelected:SetTexture(1,.85,.5,1)
            place(bar.dfSelected,"LEFT",bar,"LEFT",-164,0,2,17)
            bar.dfSelected:Hide()
            bar.dfLeft=piece("RimLeft","left",0,62)
            bar.dfRight=piece("ReputationBarRight","right",62,42)
            local name=getglobal(key.."FactionName")
            local standing=getglobal(key.."FactionStanding")
            if name then
                place(name,"LEFT",bar,"LEFT",-155,0)
                name:SetDrawLayer("OVERLAY")
            end
            if standing then
                standing:SetDrawLayer("OVERLAY")
                HookScript(bar,"OnEnter",function() bar.dfHovered=true end)
                HookScript(bar,"OnLeave",function()
                    bar.dfHovered=nil
                    refreshStanding(bar,standing)
                end)
                HookScript(bar,"OnHide",function() bar.dfHovered=nil end)
            end
            -- Keep the native hover/selection scripts on these named textures.
            local h1,h2=getglobal(key.."Highlight1"),getglobal(key.."Highlight2")
            if h1 and h2 then
                h1:SetTexture(dollTex.."reputationbar-highlight.tga")
                h2:SetTexture(dollTex.."reputationbar-highlight.tga")
                h1:SetTexCoord(0,1,0,28/64)
                h2:SetTexCoord(0,17/256,28/64,56/64)
                place(h1,"LEFT",bar,"LEFT",-167,0,255,28)
                place(h2,"LEFT",h1,"RIGHT",0,0,17,28)
            end
            local war=getglobal(key.."AtWarCheck")
            if war then
                -- Keep Turtle's tooltip hit region clear of the scrollbar.
                place(war,"RIGHT",bar,"LEFT",-4,0,14,17)
                -- The tooltip now lies inside the row. The native handler reads
                -- this.id, which changes when the list recycles a faction row.
                if ReputationBar_OnClick and not war:GetScript("OnMouseUp") then
                    war:SetScript("OnMouseUp",function()
                        war.id=bar.id
                        ReputationBar_OnClick()
                    end)
                end
                for _,t in ipairs({war:GetRegions()}) do
                    if t:GetObjectType()=="Texture" then t:Hide() end
                end
                local function tint(x,width,l,r,top,bottom,alpha)
                    local t=war:CreateTexture(nil,"OVERLAY")
                    t:SetTexture(dollTex.."reputationbar.tga")
                    t:SetTexCoord(l/256,r/256,top/64,bottom/64)
                    place(t,"LEFT",bar,"LEFT",x,0,width,17)
                    t:SetBlendMode("ADD")
                    t:SetAlpha(alpha)
                end
                tint(-162,159,65,256,24,41,.2)
                tint(-3,103,0,103,47,64,1)
            end
        end
    end
    local function resizeReputation()
        local selected=dialog and dialog:IsShown() and GetSelectedFaction and GetSelectedFaction()
        local progress
        if selected and selected>0 and GetFactionInfo then
            local _,_,_,lo,hi,value,_,_,header=GetFactionInfo(selected)
            if not header and lo and hi and value and hi>lo then
                progress=string.format("%d / %d",value-lo,hi-lo)
            end
        end
        -- The client resets name widths and watch marks every time a row is recycled.
        for i=1,(NUM_FACTIONS_DISPLAYED or 15) do
            local key="ReputationBar"..i
            local name,check=getglobal(key.."FactionName"),getglobal(key.."Check")
            local bar=getglobal(key)
            if bar and name and check then
                local war=getglobal(key.."AtWarCheck")
                local width=war and war:IsShown() and 135 or 152
                if check:IsShown() then
                    local tag=bar.dfWatch
                    tag:Show()
                    place(tag,"RIGHT",bar,"LEFT",width-155,0)
                    width=math.max(1,width-17-tag:GetStringWidth())
                    place(check,"LEFT",name,"LEFT",width,0)
                else bar.dfWatch:Hide() end
                name:SetWidth(width)
                local standing=getglobal(key.."FactionStanding")
                local chosen=selected and selected>0 and bar.id==selected
                if chosen then bar.dfSelected:Show() else bar.dfSelected:Hide() end
                refreshStanding(bar,standing)
            end
        end
        if not dialog or not dialog:IsVisible() then return end
        if progress then
            dialog.dfProgress:SetText(progress)
            dialog.dfProgress:Show()
        else dialog.dfProgress:Hide() end
        local offset=progress and 18 or 2
        place(ReputationDetailFactionDescription,"TOPLEFT",ReputationDetailFactionName,"BOTTOMLEFT",0,-offset)
        local y=21+offset+math.max(12,textHeight(ReputationDetailFactionName))
        local h=math.max(203,y+textHeight(ReputationDetailFactionDescription)+79)
        dialog:SetHeight(h)
    end
    if dialog then
        place(dialog,"TOPLEFT",customBg,"TOPRIGHT",0,-28,212,203)
        place(ReputationDetailFactionName,"TOPLEFT",dialog,"TOPLEFT",20,-21,160,0)
        place(ReputationDetailFactionDescription,"TOPLEFT",ReputationDetailFactionName,"BOTTOMLEFT",0,-2,170,0)
        HookScript(dialog,"OnShow",resizeReputation)
        HookScript(dialog,"OnHide",resizeReputation)
    end

    local skillInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_SkillInset",
        anchors     = {3, -65, -6, 6},
        followFrame = SkillFrame,
    })
    -- 技能详情区独立凹陷框（下方第二个框）：与列表框分开，中间留缝 → 呈现两个框体
    -- 相对锚自适应布局：上框(skillInset)底收到技能列表底(岩石往上、凹槽缩短)，下框接其下方
    local skillDetailInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_SkillDetailInset",
        anchors     = {3, -65, -6, 6},   -- 占位，下面重锚
        followFrame = SkillFrame,
    })
    local emptySkill=skillDetailInset:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    emptySkill:SetPoint("CENTER",skillDetailInset,"CENTER",0,0)
    emptySkill:SetText(GetLocale()=="zhCN" and "选择一项技能查看详情" or "Select a skill to view details")
    emptySkill:Hide()
    -- 10.1 has no SkillFrame. Use the Era list dimensions with the 10.1
    -- UI-Character-Skills textures and retain the native arrow and click scripts.
    SkillFrame:SetFrameLevel(skillInset:GetFrameLevel()+1)
    if SkillFrameCollapseAllButton and SkillFrameExpandButtonFrame then
        local width=math.max(62,SkillFrameExpandButtonFrame:GetWidth())
        place(SkillFrameExpandButtonFrame,"TOPLEFT",customBg,"TOPLEFT",60,-35,width,24)
        DFUI.ApplySubTabSkin(SkillFrameExpandButtonFrame,width)
        SkillFrameExpandButtonFrame:SetSelected(false)
        place(SkillFrameCollapseAllButton,"TOPLEFT",SkillFrameExpandButtonFrame,"TOPLEFT",0,0,width,24)
        local text=SkillFrameCollapseAllButton.GetFontString and SkillFrameCollapseAllButton:GetFontString()
        place(text,"LEFT",SkillFrameCollapseAllButton,"LEFT",22,-1)
    end
    place(SkillListScrollFrame,"TOPLEFT",skillInset,"TOPLEFT",4,-4,300,220)
    place(SkillRankFrame1,"TOPLEFT",skillInset,"TOPLEFT",35,-13)
    place(SkillTypeLabel1,"LEFT",skillInset,"TOPLEFT",3,-21)
    if SkillListScrollFrame and SkillDetailScrollFrame then
        skillInset:ClearAllPoints()
        skillInset:SetPoint("TOPLEFT",customBg,"TOPLEFT",3,-65)
        skillInset:SetPoint("TOPRIGHT",customBg,"TOPRIGHT",-6,-65)
        skillInset:SetHeight(230)
        place(skillDetailInset,"TOPLEFT",skillInset,"BOTTOMLEFT",0,-8)
        skillDetailInset:SetPoint("BOTTOMRIGHT",customBg,"BOTTOMRIGHT",-6,6)
        place(SkillDetailScrollFrame,"TOPLEFT",skillDetailInset,"TOPLEFT",4,-6,300,104)
        place(SkillDetailStatusBar,"TOP",SkillDetailScrollChildFrame,"TOP",-4,-5,211,15)
        place(SkillDetailCostText,"TOP",SkillDetailScrollChildFrame,"TOP",0,-30,286)
        if SkillDetailDescriptionText then SkillDetailDescriptionText:SetWidth(286) end
        if SkillDetailStatusBarBorder then
            place(SkillDetailStatusBarBorder,"CENTER",SkillDetailStatusBar,"CENTER",0,0,220,32)
            SkillDetailStatusBarBorder:SetTexture(dollTex.."skills-barborder.tga")
        end
    end

    local honorInset = DFUI.CreateRetailInset(customBg, {
        name         = "DFUI_HonorInset",
        anchors      = {9, -51, -10, 6},
        followFrames = {HonorFrame, ArenaFrame},
    })

    -- 提升 HonorFrame / ArenaFrame FrameLevel 跨过 honorInset
    -- 让 vanilla 数据 FontString 浮在 honorInset (marble) 之上
    if HonorFrame then HonorFrame:SetFrameLevel(honorInset:GetFrameLevel() + 1) end
    if ArenaFrame then ArenaFrame:SetFrameLevel(honorInset:GetFrameLevel() + 1) end

    -- Rows and headings are siblings of the FauxScrollFrame in Turtle XML.
    -- The native parent wheel script just returns. Bind all hit regions and
    -- drive the logical offset even if SetValue produces no OnVerticalScroll.
    local function bindList(page,list,slider,count,rows,step,updateName,rowName,headingName,extra)
        if not list or not slider or not count then return function() end end
        KeepArrowsHideTrack(slider:GetName())
        -- A faux scroll view is a sibling of its rows. Only the rows should
        -- receive clicks, even when the list is shown again after a collapse.
        -- Rebase it first or the rows can tie the mouse-enabled full page.
        list:SetFrameLevel(page:GetFrameLevel()+1)
        list:EnableMouse(false)
        slider:EnableMouse(false)
        local function move(offset)
            local limit=math.max(0,count()-rows)
            local nextRow=math.max(0,math.min(limit,offset))
            if nextRow==FauxScrollFrame_GetOffset(list) then return end
            slider:SetValue(nextRow*step)
            if FauxScrollFrame_GetOffset(list)~=nextRow then
                FauxScrollFrame_SetOffset(list,nextRow)
                getglobal(updateName)()
            end
        end
        local function wheel() move((FauxScrollFrame_GetOffset(list) or 0)-arg1) end
        local function bind(w)
            if not w then return end
            w:EnableMouseWheel(true)
            w:SetScript("OnMouseWheel",wheel)
        end
        bind(page)
        bind(list)
        for i=1,rows do
            local row=getglobal(rowName..i)
            local heading=getglobal(headingName..i)
            local button=getglobal(rowName..i..extra)
            if row then row:SetFrameLevel(list:GetFrameLevel()+1) end
            if heading then heading:SetFrameLevel(list:GetFrameLevel()+1) end
            if row and button then button:SetFrameLevel(row:GetFrameLevel()+1) end
            bind(row)
            bind(button)
            bind(heading)
        end
        local isRep=list==ReputationListScrollFrame
        local mini=DFUI.CreateMinimalScrollbar(list,list,{
            slim=true,xOffset=isRep and 22 or 17,scale=.8,topInset=isRep and 2 or 4,botInset=4,gap=7,
            onScrollDelta=function(d) move((FauxScrollFrame_GetOffset(list) or 0)+d) end,
            onScrollAbs=function(r) move(math.floor(r*(count()-rows)+.5)) end,
        })
        bind(mini)
        return function()
            local total=count()
            local max=math.max(0,total-rows)
            if max>0 then
                -- The native 15/26-unit steps differ from the visible row
                -- pitch. Match the physical scroll range to the slider.
                local child=list:GetScrollChild()
                local height=list:GetHeight()+max*step
                if child and child:GetHeight()~=height then child:SetHeight(height) end
                mini:Show()
                mini.UpdateThumb(FauxScrollFrame_GetOffset(list),max,rows,total)
            else mini:Hide() end
        end
    end
    local syncRep=bindList(ReputationFrame,ReputationListScrollFrame,ReputationListScrollFrameScrollBar,
        GetNumFactions,NUM_FACTIONS_DISPLAYED,REPUTATIONFRAME_FACTIONHEIGHT,
        "ReputationFrame_Update","ReputationBar","ReputationHeader","AtWarCheck")
    local syncSkills=bindList(SkillFrame,SkillListScrollFrame,SkillListScrollFrameScrollBar,
        GetNumSkillLines,SKILLS_TO_DISPLAY,SKILLFRAME_SKILL_HEIGHT,
        "SkillFrame_UpdateSkills","SkillRankFrame","SkillTypeLabel","Border")
    -- SkillFrame populates rows *before* calling FauxScrollFrame_Update. Clamp before reuse.
    local function clampList(list,slider,count,rows,step)
        if not list or not slider or not count then return end
        local max=math.max(0,count()-rows)
        if FauxScrollFrame_GetOffset(list)>max then
            FauxScrollFrame_SetOffset(list,max)
            slider:SetValue(max*step)
        end
    end

    local FixSkillBarColors, FixSkillDetail

    -- Some builds list ArenaFrame even before its addon is available. The
    -- stock loop calls :Hide() unconditionally on every name in that list.
    if not ArenaFrame and CHARACTERFRAME_SUBFRAMES then
        local original=_G.CharacterFrame_ShowSubFrame
        _G.CharacterFrame_ShowSubFrame=function(name)
            if ArenaFrame then return original(name) end
            if name=="ArenaFrame" then name="HonorFrame" end
            for _,key in ipairs(CHARACTERFRAME_SUBFRAMES) do
                local page=getglobal(key)
                if page then
                    if key==name then page:Show() else page:Hide() end
                end
            end
        end
    end

    HideBlizzardTextures(HonorFrame)
    DFUI.SkinHonorPage("HonorFrame",honorInset)
    local honor=DFUI.CreateSubTab(customBg,"荣誉",50)
    local arena=DFUI.CreateSubTab(customBg,"竞技场",55)
    place(honor,"TOPLEFT",customBg,"TOPLEFT",55,-28)
    place(arena,"LEFT",honor,"RIGHT",2,0)
    -- All pages are mouse-enabled siblings of the metal frame. Keep the
    -- navigation and close button above both pages and their content.
    local navLevel=customBg:GetFrameLevel()+6
    honor:SetFrameLevel(navLevel)
    arena:SetFrameLevel(navLevel)
    closeButton:SetFrameLevel(navLevel)
    local function syncPage(index)
        local tab=customBg.Tabs[index]
        if customBg.selectedTab~=tab then
            if customBg.selectedTab then customBg.selectedTab:SetSelected(false) end
            customBg.selectedTab=tab
            tab:SetSelected(true)
        end
        if index==5 then
            local inArena=ArenaFrame and ArenaFrame:IsVisible() and not HonorFrame:IsVisible()
            honor:Show()
            honor:SetSelected(not inArena)
            if ArenaFrame then arena:Show() else arena:Hide() end
            arena:SetSelected(inArena and true or false)
            honorInset:Show()
        else
            honor:Hide()
            arena:Hide()
            if ArenaFrame then ArenaFrame:Hide() end
        end
    end
    local function addPage(index,label,page,width)
        local tab=customBg:AddTab(label,function()
            CharacterFrame_ShowSubFrame(page)
            PanelTemplates_SetTab(CharacterFrame,index)
        end,width)
        tab:SetFrameLevel(navLevel)
        -- Native hotkeys already switch pages and play a sound.
        HookScript(getglobal(page),"OnShow",function()
            syncPage(index)
            if index==4 and not SkillFrame_UpdateSkills and FixSkillBarColors then FixSkillBarColors() FixSkillDetail() end
            if index==3 and not ReputationFrame_Update then syncRep() resizeReputation() end
        end)
    end
    addPage(1,"角色","PaperDollFrame",60)
    addPage(2,"宠物","PetPaperDollFrame",60)
    addPage(3,"声望","ReputationFrame",60)
    addPage(4,"技能","SkillFrame",60)
    addPage(5,"荣誉","HonorFrame",60)
    honor:Hide()
    arena:Hide()
    honor:SetScript("OnClick",function()
        PlaySound("igCharacterInfoTab")
        if ArenaFrame then ArenaFrame:Hide() end
        HonorFrame:Show()
        syncPage(5)
    end)
    arena:SetScript("OnClick",function()
        if not ArenaFrame then arena:Hide() return end
        PlaySound("igCharacterInfoTab")
        HonorFrame:Hide()
        ArenaFrame:Show()
        syncPage(5)
    end)

    local function bindArena()
        for _,name in ipairs({"HonorFrameTab1","HonorFrameTab2","ArenaFrameTab1","ArenaFrameTab2"}) do
            local tab=getglobal(name)
            if tab and not tab.dfHidden then
                tab.dfHidden=true
                tab:Hide()
                HookScript(tab,"OnShow",function() this:Hide() end)
            end
        end
        if not ArenaFrame or ArenaFrame.dfBound then return end
        ArenaFrame.dfBound=true
        ArenaFrame:SetFrameLevel(honorInset:GetFrameLevel()+1)
        HideBlizzardTextures(ArenaFrame)
        DFUI.SkinArenaTeams("ArenaFrame",honorInset)
        HookScript(ArenaFrame,"OnShow",function() syncPage(5) end)
        HookScript(ArenaFrame,"OnHide",function()
            if not HonorFrame:IsVisible() then honorInset:Hide() end
        end)
        if HonorFrame:IsVisible() then syncPage(5) end
    end
    bindArena()
    function customBg:UpdatePetTab()
        local pet=self.Tabs[2]
        if HasPetUI() then pet:Show() else pet:Hide() end
        place(self.Tabs[3],"BOTTOMLEFT",pet:IsShown() and pet or self.Tabs[1],"BOTTOMRIGHT",4,0)
    end
    local updatePet=_G.PetTab_Update
    _G.PetTab_Update=function()
        if updatePet then updatePet() end
        CharacterFrameTab2:Hide()
        customBg:UpdatePetTab()
    end
    for _,ev in ipairs({"PET_UI_UPDATE","PET_BAR_UPDATE","PET_UI_CLOSE","UNIT_PET","ADDON_LOADED"}) do
        customBg:RegisterEvent(ev)
    end
    customBg:SetScript("OnEvent",function()
        if event=="ADDON_LOADED" then bindArena()
        elseif event~="UNIT_PET" or arg1=="player" then customBg:UpdatePetTab() end
    end)
    customBg:UpdatePetTab()
    CenterFrame(CharacterFrame)
    HookScript(CharacterFrame,"OnShow",function()
        customBg:Show()
        customBg:UpdatePetTab()
        bindArena()
    end)

    local info=DFUI.ItemInfo
    DFUI.CreateCharacterSidebar(customBg, sizeBackground)

    local GRAY_HEADERS = { ["护甲精通"]=true, ["护甲专精"]=true, ["职业技能"]=true, ["语言"]=true,
        ["Armor Proficiencies"]=true, ["Class Skills"]=true, ["Languages"]=true }

    -- Let the client's StatusBar crop the native texture. Retain the color
    -- applied by SkillFrame_SetStatusBar for purchases and temporary ranks.
    local function paintSkill(bar,silver,useNativeColor,selected,value,maximum,modifier)
        if not useNativeColor then
            if silver then bar:SetStatusBarColor(.62,.62,.62)
            else bar:SetStatusBarColor(.22,.48,.72) end
        end
        local rank=getglobal(bar:GetName().."SkillRank")
        local name=getglobal(bar:GetName().."SkillName")
        local detailBar=bar==SkillDetailStatusBar
        local capped=false
        if rank and not silver and not useNativeColor and value and maximum and maximum>1 then
            capped=value>=maximum
            if detailBar and (modifier or 0)==0 then
                local cn=GetLocale()=="zhCN"
                rank:SetText(capped and (cn and "已达上限" or "Max")
                    or string.format(cn and "距上限 %d 点" or "%d to max",maximum-value))
            end
            rank:SetTextColor(capped and .66 or 1,1,capped and .71 or 1)
        end
        if rank then
            place(rank,"RIGHT",bar,"RIGHT",-7,0)
            if capped and not detailBar then
                if not bar.dfMax then
                    bar.dfMax=bar:CreateTexture(nil,"OVERLAY")
                    bar.dfMax:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
                    bar.dfMax:SetVertexColor(.5,1,.6)
                    place(bar.dfMax,"RIGHT",rank,"LEFT",0,0,16,16)
                end
                bar.dfMax:Show()
            elseif bar.dfMax then bar.dfMax:Hide() end
            rank:SetJustifyH("RIGHT")
        end
        if name then
            if not useNativeColor then
                if selected then name:SetTextColor(1,.85,.5)
                else name:SetTextColor(.91,.87,.78) end
            end
            local reserved=rank and rank:GetText()~="" and math.min(128,rank:GetStringWidth()+6) or 0
            if capped and not detailBar then reserved=reserved+16 end
            name:SetWidth(math.max(1,bar:GetWidth()-reserved-14))
            name:SetJustifyH("LEFT")
        end
    end

    if type(ReputationFrame_Update) == "function" then
        local _origRepUpdate = ReputationFrame_Update
        setglobal("ReputationFrame_Update", function(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            clampList(ReputationListScrollFrame,ReputationListScrollFrameScrollBar,GetNumFactions,
                NUM_FACTIONS_DISPLAYED,REPUTATIONFRAME_FACTIONHEIGHT)
            _origRepUpdate(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            -- Only tint freshly assigned standing colors. Detail resizing also
            -- runs on its own and must never darken the same row twice.
            for i=1,(NUM_FACTIONS_DISPLAYED or 15) do
                local bar=getglobal("ReputationBar"..i)
                if bar and bar:IsShown() then
                    local r,g,b=bar:GetStatusBarColor()
                    local gray=(r*.30+g*.59+b*.11)*.30
                    bar:SetStatusBarColor((r*.70+gray)*.82,(g*.70+gray)*.82,(b*.70+gray)*.82)
                end
            end
            resizeReputation()
            syncRep()
        end)
    end

    -- SkillBar_OnClick, LockHighlight and UnlockHighlight stay on the native Border.
    for i=1,(SKILLS_TO_DISPLAY or 12) do
        local key="SkillRankFrame"..i
        local bar=getglobal(key)
        if bar then
            bar:SetWidth(260)
            styleProgress(bar)
            local border=getglobal(key.."Border")
            if border then
                border:SetWidth(270)
                border:SetNormalTexture(dollTex.."skills-barborder.tga")
                border:SetHighlightTexture(dollTex.."skills-barborderhighlight.tga")
            end
        end
        local header=getglobal("SkillTypeLabel"..i)
        if header then
            -- Era's header button owns the red +/- glyph and the collapse script.
            local function part(file)
                local t=header:CreateTexture(nil,"BACKGROUND")
                t:SetTexture(TEX.."panels\\df\\professions\\hdr_"..file..".tga")
                t:SetBlendMode("ADD")
                return t
            end
            local left,mid,right=part("left"),part("mid"),part("right")
            place(left,"LEFT",header,"LEFT",0,0,12,18)
            place(right,"RIGHT",header,"RIGHT",0,0,12,18)
            mid:SetPoint("TOPLEFT",left,"TOPRIGHT",0,0)
            mid:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT",0,0)
            header.dfHeader={left,mid,right}
            stripe(header,.48)
        end
    end
    if SkillDetailStatusBar then styleProgress(SkillDetailStatusBar) end
    -- 放弃/遗忘按钮（专业可放弃时 vanilla 按 isAbandonable 自动显隐）：轻换 DF 图标，不碰 OnClick(StaticPopup UNLEARN_SKILL)
    if SkillDetailStatusBarUnlearnButton and not SkillDetailStatusBarUnlearnButton._dfSkinned then
        local ub = SkillDetailStatusBarUnlearnButton
        ub:SetWidth(20); ub:SetHeight(20)
        if ub.SetHitRectInsets then ub:SetHitRectInsets(0, 0, 0, 0) end
        ub:ClearAllPoints()
        ub:SetPoint("LEFT", SkillDetailStatusBar, "RIGHT", 6, 0)  -- offset 待游戏内微调
        if ub.SetNormalTexture then ub:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up") end
        if ub.SetPushedTexture then ub:SetPushedTexture(nil) end
        if ub.SetHighlightTexture then
            ub:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
            local hl = ub.GetHighlightTexture and ub:GetHighlightTexture()
            if hl and hl.SetBlendMode then hl:SetBlendMode("ADD") end
        end
        ub._dfSkinned = true
    end
    local detail,child=SkillDetailScrollFrame,SkillDetailScrollChildFrame
    local mini,lastSkill,lastName
    local function scrollDetail(offset)
        local view=detail:GetHeight()
        local range=math.max(0,child:GetHeight()-view)
        local value=math.max(0,math.min(range,offset))
        detail:SetVerticalScroll(value)
        if SkillDetailScrollFrameScrollBar then SkillDetailScrollFrameScrollBar:SetValue(value) end
        if range>0 then
            mini:Show()
            mini.UpdateThumb(value,range,view,view+range)
        else mini:Hide() end
    end
    if detail and child then
        if SkillDetailScrollFrameScrollBar then
            KeepArrowsHideTrack("SkillDetailScrollFrameScrollBar")
            SkillDetailScrollFrameScrollBar:EnableMouse(false)
        end
        mini=DFUI.CreateMinimalScrollbar(SkillFrame,detail,{
            slim=true,scale=.8,xOffset=16,gap=5,
            onScrollDelta=function(d) scrollDetail((detail:GetVerticalScroll() or 0)+24*d) end,
            onScrollAbs=function(r) scrollDetail(r*(child:GetHeight()-detail:GetHeight())) end,
        })
        mini:Hide()
        detail:EnableMouseWheel(true)
        detail:SetScript("OnMouseWheel",function()
            scrollDetail((detail:GetVerticalScroll() or 0)-arg1*24)
        end)
    end
    local function skillIcon(name)
        if not (GetNumSpellTabs and GetSpellTabInfo and GetSpellName and GetSpellTexture) then return end
        for tab=1,(GetNumSpellTabs() or 0) do
            local _,_,offset,count=GetSpellTabInfo(tab)
            if offset and count then
                for i=offset+1,offset+count do
                    if GetSpellName(i,BOOKTYPE_SPELL)==name then return GetSpellTexture(i,BOOKTYPE_SPELL) end
                end
            end
        end
    end
    function FixSkillDetail()
        if not mini then return end
        local selected=GetSelectedSkill and GetSelectedSkill()
        local name,value,temp,modifier,maximum,step,price
        if selected and selected>0 then
            local _
            name,_,_,value,temp,modifier,maximum,_,step,price=GetSkillLineInfo(selected)
        end
        local bar=SkillDetailStatusBar
        local cost=SkillDetailCostText
        local desc=SkillDetailDescriptionText
        local height=0
        if name and name~="" and bar and bar:IsShown() then
            emptySkill:Hide()
            local purchase=(cost and cost:IsShown()) or step or price or (temp and temp>0)
            paintSkill(bar,SkillFrame.dfSilver,purchase,true,value,maximum,modifier)
            if selected~=lastSkill or name~=lastName then bar.dfIconPath=skillIcon(name) end
            if bar.dfIconPath and not purchase then
                if not bar.dfIcon then
                    bar.dfIcon=bar:CreateTexture(nil,"OVERLAY")
                    place(bar.dfIcon,"RIGHT",bar,"LEFT",-6,0,20,20)
                end
                bar.dfIcon:SetTexture(bar.dfIconPath)
                bar.dfIcon:Show()
            elseif bar.dfIcon then bar.dfIcon:Hide() end
            -- Native description anchors to the cost line. Never reparent it or strip color codes.
            height=30+textHeight(desc)+6
            if cost and cost:IsShown() then height=height+textHeight(cost)+10 end
        else
            emptySkill:Show()
            if cost then cost:Hide() end
        end
        local old=detail:GetVerticalScroll() or 0
        if selected~=lastSkill or name~=lastName then old=0 end
        lastSkill,lastName=selected,name
        child:SetWidth(detail:GetWidth())
        child:SetHeight(math.max(detail:GetHeight(),math.ceil(height)))
        detail:UpdateScrollChildRect()
        scrollDetail(old)
    end
    if detail then HookScript(detail,"OnSizeChanged",FixSkillDetail) end

    function FixSkillBarColors()  -- 赋值给前向声明的 local
        syncSkills()
        local numLines=GetNumSkillLines and GetNumSkillLines() or 0
        local selected=GetSelectedSkill and GetSelectedSkill()
        local offset=SkillListScrollFrame and FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(SkillListScrollFrame) or 0
        local silver
        SkillFrame.dfSilver=nil
        for idx=1,numLines do
            local nm,header,_,rank,temp,modifier,maximum,_,step,cost=GetSkillLineInfo(idx)
            if header then silver=GRAY_HEADERS[nm]
            else
                if idx==selected then SkillFrame.dfSilver=silver end
                local i=idx-offset
                if i>0 and i<=(SKILLS_TO_DISPLAY or 15) then
                    local bar=getglobal("SkillRankFrame"..i)
                    if bar and bar:IsShown() then
                        paintSkill(bar,silver,step or cost or (temp and temp>0),idx==selected,rank,maximum,modifier)
                    end
                end
            end
        end
    end
    if type(SkillFrame_UpdateSkills) == "function" then
        local _origUpdateSkills = SkillFrame_UpdateSkills
        setglobal("SkillFrame_UpdateSkills", function(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            clampList(SkillListScrollFrame,SkillListScrollFrameScrollBar,GetNumSkillLines,
                SKILLS_TO_DISPLAY,SKILLFRAME_SKILL_HEIGHT)
            _origUpdateSkills(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            FixSkillBarColors()
            if FixSkillDetail then FixSkillDetail() end
        end)
    end

    local callbacks = {}
    callbacks.showItemRarity = function(value)
        info.borders=value
        PaperDollFrame.dfEquipment:Update()
        if InspectPaperDollFrame and InspectPaperDollFrame.dfEquipment then
            InspectPaperDollFrame.dfEquipment:Update()
        end
    end
    callbacks.showItemLevel = function(value)
        info.showLevels=value
        PaperDollFrame.dfEquipment:Update()
        if InspectPaperDollFrame and InspectPaperDollFrame.dfEquipment then
            InspectPaperDollFrame.dfEquipment:Update()
        end
    end
    DFUI:NewCallbacks("Character", callbacks)
end)
