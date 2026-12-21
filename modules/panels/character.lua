setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")
local professionAtlas = TEX.."panels\\df\\professions\\atlas_main.tga"
local T = DFUI.Typography
local characterText=T.Character.Apply
local normalSize,smallSize,detailSize=T.Character.normal,T.Character.small,T.Character.detail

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
        characterText(rank,smallSize,T.gold)
        characterText(title,normalSize,T.white)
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
        characterText(heading,normalSize,T.gold)
        for i=2,table.getn(group) do
            local row=part(group[i])
            anchor(row,"CENTER",0,y+(i-1)*(index<4 and 14 or 15))
            if row then
                row:SetWidth(278)
                if math.mod(i,2)==0 then stripe(row,.23) end
                local label=part(group[i].."Text")
                characterText(label,math.min(smallSize,13),T.gold)
                local value=part(group[i].."Value")
                characterText(value,math.min(smallSize,13))
                if value and not string.find(group[i],"[HD]K$") then value:SetTextColor(unpack(T.white)) end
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

-- Keep the two lists on the same grid, independent of the native scroll steps.
local dollTex=TEX.."character\\doll-"
local ivory=T.Character.ivory
local cn=GetLocale()=="zhCN"
-- Only these two pages use the compact list and illustrated headers.
local groupSize=math.min(normalSize,12)
local rowSize=cn and 11 or detailSize
local subSize=cn and 10 or detailSize
local colors={
    name={247/255,242/255,231/255}, selected={1,226/255,117/255},
    title={1,218/255,70/255}, sub={237/255,225/255,197/255},
    body={241/255,233/255,218/255}, tracked={244/255,220/255,138/255},
    learned={166/255,223/255,171/255}, learnedActive={247/255,223/255,155/255},
    muted={200/255,191/255,171/255}, blue={52/255,117/255,169/255},
}
local function wash(parent,layer,axis,r,g,b,a,r2,g2,b2,a2)
    local t=parent:CreateTexture(nil,layer)
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    t:SetGradientAlpha(axis,r,g,b,a,r2,g2,b2,a2)
    return t
end
local function spaceDescription(text)
    if text and text.SetSpacing then text:SetSpacing(cn and 8 or 5) end
end
local function place(widget,point,parent,relative,x,y,width,height)
    if not widget then return end
    widget:ClearAllPoints()
    widget:SetPoint(point,parent,relative,x,y)
    if width then widget:SetWidth(width) end
    if height then widget:SetHeight(height) end
end

local function caption(parent,x,y,width,size,color,align)
    local label=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    characterText(label,size or detailSize,color or ivory)
    place(label,"TOPLEFT",parent,"TOPLEFT",x,-y,width,19)
    label:SetJustifyH(align or "LEFT")
    return label
end

local function section(parent,y)
    local art=parent:CreateTexture(nil,"BORDER")
    art:SetTexture(dollTex.."title.tga")
    place(art,"TOP",parent,"TOP",0,-y,208,29)
    local light=parent:CreateTexture(nil,"ARTWORK")
    light:SetTexture(dollTex.."title.tga")
    light:SetBlendMode("ADD")
    light:SetVertexColor(.35,.46,.60,.92)
    light:SetAllPoints(art)
    local title=caption(parent,0,0,178,groupSize,T.gold,"CENTER")
    place(title,"CENTER",art,"CENTER",0,1)
    title.dfArt=art
    return title
end

local function icon(parent,size,x,y)
    local image=parent:CreateTexture(nil,"ARTWORK")
    image:SetTexCoord(4/64,60/64,4/64,60/64)
    place(image,"CENTER",parent,"TOPLEFT",x,y,size,size)
    local trim=parent:CreateTexture(nil,"OVERLAY")
    trim:SetTexture(dollTex.."trim.tga")
    place(trim,"CENTER",image,"CENTER",0,0,size+3,size+3)
    if size==32 then
        local glint=parent:CreateTexture(nil,"OVERLAY")
        glint:SetTexture(dollTex.."trim.tga")
        glint:SetBlendMode("ADD")
        glint:SetVertexColor(.65,.55,.32,.8)
        glint:SetAllPoints(trim)
        trim.dfGlint=glint
    end
    return image,trim
end

local recipe=TEX.."panels\\df\\professions\\recipe\\"
local paleGold,positive={240/255,223/255,186/255},{158/255,223/255,174/255}
local function percent(n,d)
    return math.max(0,math.min(100,math.floor(n*100/d+.5))).."%"
end

-- ReloadUI may run before the 1.12 client can see a newly added atlas.
-- A failed SetTexture can leave the previous image bound.
local function bindScene(image,path)
    -- Only DFUI-owned regions use this cache. A failed bind may replace
    -- the texture, so invalidate both the old path and its crop first.
    if image.dfBoundPath==path then return true end
    image.dfBoundPath,image.dfCrop=nil,nil
    if DFUI.TrySetTexture(image,path) then
        image.dfBoundPath=path
        return true
    end
    return false
end
local function crop(image,slot,left,right,top,bottom)
    if image.dfCrop==slot then return end
    image:SetTexCoord(left,right,top,bottom)
    image.dfCrop=slot
end
local function atlas(image,file)
    return bindScene(image,dollTex..file)
end

-- Both panels use 512px pages. The first three have four tall rows,
-- later pages have two columns and four rows. Stay inside the gutters.
local function panelScene(image,prefix,id)
    local page,x,y,w,h
    if id<12 then
        page=1+math.floor(id/4)
        x,y,w,h=0,math.mod(id,4)*120,336,116
    else
        id=id-12
        page=4+math.floor(id/8)
        x,y,w,h=math.mod(id,2)*256,math.mod(math.floor(id/2),4)*90,252,86
    end
    if image.dfPage~=page then
        image.dfPage=nil
        -- The backup uses the same pixels and coordinates in DFUI's talent
        -- texture format. Never cache a failed load or reuse the old page.
        if not atlas(image,prefix..page..".tga")
            and not atlas(image,string.sub(prefix,1,1)..page..".blp") then return false end
        image.dfPage=page
    end
    crop(image,id,(x+2.5)/512,(x+w+1.5)/512,(y+2.5)/512,(y+h+1.5)/512)
    return true
end

local function banner(parent,width,prefix)
    local base=wash(parent,"BACKGROUND","HORIZONTAL",.04,.05,.067,.94,.14,.115,.085,.5)
    place(base,"TOP",parent,"TOP",0,-2,width,75)
    local landscape=parent:CreateTexture(nil,"BORDER")
    local sheet=parent:CreateTexture(nil,"BORDER")
    landscape:SetAllPoints(base)
    sheet:SetAllPoints(base)
    landscape:Hide()
    sheet:Hide()
    parent.dfScene=landscape
    local ready,lastID
    local function paint(id,row)
        if row and parent.dfScene==landscape and landscape.dfCrop==row and landscape:IsShown() then return end
        if not row and parent.dfScene==sheet and lastID==id and sheet:IsShown() then return end
        parent.dfScene:Hide()
        if row then
            ready=ready or atlas(landscape,"landscapes.tga") or atlas(landscape,"orig.blp")
            if ready then
                parent.dfScene=landscape
                crop(landscape,row,.001,.999,(row*170+1.5)/512,(row*170+168.5)/512)
                base:Hide()
                landscape:Show()
                return
            end
        end
        parent.dfScene=sheet
        lastID=nil
        if not id or not panelScene(sheet,prefix,id) then base:Show() return end
        lastID=id
        base:Hide()
        sheet:Show()
    end
    return paint,base
end

local function reputationBanner(parent)
    local paint=banner(parent,217,"rep")
    return function(id)
        -- Slot 4 holds the survey map for unrecognised factions.
        paint(id or 4,id==4 and 0)
    end
end

local function tile(image,index)
    local x,y=math.mod(index,4)*64,math.floor(index/4)*64
    local edge=index==4 and 1 or 3
    if not atlas(image,"factions.tga") then return false end
    crop(image,index,(x+edge)/256,(x+64-edge)/256,(y+edge)/256,(y+64-edge)/256)
    return true
end

local function styleProgress(bar,detail)
    if bar.SetStatusBarTexture then bar:SetStatusBarTexture(TEX.."character\\barfill-mid.tga") end
    -- Only the filled portion catches light. The track stays dark at 0%.
    local rim=wash(bar,"ARTWORK","VERTICAL",0,.09,bar==SkillDetailStatusBar and .24 or .06,.51,0,.02,.04,0)
    rim:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0)
    local shine=wash(bar,"ARTWORK","VERTICAL",1,1,1,.14,1,1,1,.21)
    shine:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0)
    rim:Hide()
    shine:Hide()
    bar.dfShine=shine
    function bar:ShadeProgress(value,max)
        if not max or max<=0 or not value or value<=0 then
            rim:Hide()
            shine:Hide()
            if self.dfFill then self.dfFill:Hide() end
            return
        end
        local width=self:GetWidth()*math.min(1,value/max)
        if self.dfFill then
            self.dfFill:SetWidth(width)
            self.dfFill:SetHeight(self:GetHeight())
            self.dfFill:Show()
        end
        rim:SetWidth(width)
        rim:SetHeight(self:GetHeight())
        shine:SetWidth(width)
        shine:SetHeight(self:GetHeight()*.24)
        rim:Show()
        shine:Show()
    end
    local track=bar
    if not detail then
        track=CreateFrame("Frame",nil,bar:GetParent())
        track:SetFrameLevel(math.max(0,bar:GetFrameLevel()-1))
        track:SetAllPoints(bar)
    end
    -- XML status bars draw their fill on BACKGROUND. Put the empty track
    -- above the row tint but below the bar, including on recycled rows.
    local layer=detail and "BACKGROUND" or "ARTWORK"
    local edge=track:CreateTexture(nil,layer)
    edge:SetTexture(8/255,7/255,6/255,1)
    edge:SetPoint("TOPLEFT",track,"TOPLEFT",-1.5,1.5)
    edge:SetPoint("BOTTOMRIGHT",track,"BOTTOMRIGHT",1.5,-1.5)
    local border=track:CreateTexture(nil,layer)
    border:SetTexture(112/255,106/255,93/255,1)
    border:SetPoint("TOPLEFT",track,"TOPLEFT",-.67,.67)
    border:SetPoint("BOTTOMRIGHT",track,"BOTTOMRIGHT",.67,-.67)
    local bg=wash(track,detail and "BORDER" or "OVERLAY","VERTICAL",.082,.098,.118,1,.031,.043,.055,1)
    bg:SetAllPoints(track)
    bar.dfTrough=bg
    function bar:ShowProgress(visible)
        if visible then edge:Show() border:Show() bg:Show()
        else edge:Hide() border:Hide() bg:Hide() rim:Hide() shine:Hide() end
    end
    if detail then
        -- Draw both detail fills explicitly, below the highlight and rank.
        -- A new 1.12 StatusBar can otherwise draw over the gradient.
        local fill=bar:CreateTexture(nil,"ARTWORK")
        fill:SetTexture(TEX.."character\\barfill-mid.tga")
        fill:SetPoint("LEFT",bar,"LEFT",0,0)
        fill:Hide()
        bar.dfFill=fill
        rim:SetDrawLayer("OVERLAY")
        shine:SetDrawLayer("OVERLAY")
        return
    end
    HookScript(bar,"OnShow",function() track:Show() end)
    HookScript(bar,"OnHide",function() track:Hide() end)
    if not bar:IsShown() then track:Hide() end
    return track
end

local function stripeRow(bar,left,width,height,index)
    local track=styleProgress(bar)
    track:SetFrameLevel(bar:GetParent():GetFrameLevel()+1)
    local bg=track:CreateTexture(nil,"BACKGROUND")
    bg:SetTexture(.64,.72,.82,math.mod(index,2)==1 and .044 or 0)
    place(bg,"LEFT",bar,"LEFT",left,0,width,height)
    local activeWash=wash(track,"BACKGROUND","HORIZONTAL",.573,.38,.027,.23,.486,.337,.051,.08)
    activeWash:SetAllPoints(bg)
    local hoverWash=track:CreateTexture(nil,"BACKGROUND")
    hoverWash:SetTexture(.392,.498,.667,.133)
    hoverWash:SetAllPoints(bg)
    local selected=track:CreateTexture(nil,"BORDER")
    selected:SetTexture(recipe.."row-active.tga")
    selected:SetAllPoints(bg)
    local glow=track:CreateTexture(nil,"BORDER")
    glow:SetTexture(recipe.."row-hover.tga")
    glow:SetVertexColor(.54,.78,1)
    place(glow,"CENTER",bg,"CENTER",0,0,width,height*.9)
    glow:SetAlpha(.5)
    local function hover(on)
        if on and not selected:IsShown() then glow:Show() hoverWash:Show()
        else glow:Hide() hoverWash:Hide() end
    end
    bar.dfSelected=selected
    bar.dfGlow=glow
    function bar:SelectRow(chosen)
        if chosen then selected:Show() activeWash:Show()
        else selected:Hide() activeWash:Hide() end
        hover(self.dfHovered)
        if self.dfIconBorder then
            if chosen then self.dfIconBorder:SetVertexColor(1,.81,.38)
            else self.dfIconBorder:SetVertexColor(.83,.8,.75) end
        end
    end
    bar:SelectRow(false)
    local target=getglobal(bar:GetName().."Border") or bar
    HookScript(target,"OnEnter",function()
        bar.dfHovered=true
        hover(true)
    end)
    local function leave() bar.dfHovered=nil hover(false) end
    HookScript(target,"OnLeave",leave)
    HookScript(target,"OnHide",leave)
end

local groupTex=TEX.."panels\\df\\professions\\"
local function headerGlyph(header,expanded)
    -- FrameXML replaces the button texture on every scroll and toggle.
    local normal=header.GetNormalTexture and header:GetNormalTexture()
    local highlight=header.GetHighlightTexture and header:GetHighlightTexture()
    if normal then normal:SetAlpha(0) end
    if highlight then highlight:SetAlpha(0) end
    bindScene(header.dfGlyph,recipe..(expanded and "collapse.tga" or "expand.tga"))
end

local function listHeader(header,label,list,y)
    if not header then return end
    place(header,"LEFT",list,"TOPLEFT",0,y,278,21)
    characterText(label,groupSize,T.gold)
    place(label,"LEFT",header,"LEFT",10,0,240,19)
    local function part(name)
        local t=header:CreateTexture(nil,"BACKGROUND")
        t:SetTexture(groupTex.."hdr_"..name..".tga")
        return t
    end
    local left,mid,right=part("left"),part("mid"),part("right")
    place(left,"LEFT",header,"LEFT",0,0,14,21)
    place(right,"RIGHT",header,"RIGHT",0,0,14,21)
    mid:SetPoint("TOPLEFT",left,"TOPRIGHT",0,0)
    mid:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT",0,0)
    local tint=wash(header,"BORDER","HORIZONTAL",.443,.376,.282,.17,.443,.376,.282,0)
    place(tint,"CENTER",header,"CENTER",0,0,266,15)
    header.dfHeader={left,mid,right}
    header.dfGlyph=header:CreateTexture(nil,"OVERLAY")
    place(header.dfGlyph,"RIGHT",header,"RIGHT",-7,0,11,8)
    local hover=header:CreateTexture(nil,"HIGHLIGHT")
    hover:SetTexture(.65,.82,1,.09)
    hover:SetAllPoints(header)
end

local function dualInsets(bg,page,key)
    local top=-27
    local list=DFUI.CreateRetailInset(bg,{name="DFUI_"..key.."Inset",anchors={7,top,-234,11},followFrame=page})
    local detail=DFUI.CreateRetailInset(bg,{name="DFUI_"..key.."DetailInset",anchors={312,top,-7,11},followFrame=page,
        bg="interface\\UI-Background-Rock.blp"})
    local listTint=wash(list,"BORDER","VERTICAL",.043,.055,.075,.63,.063,.075,.086,.50)
    listTint:SetAllPoints(list.bg)
    -- A warm wash compensates for the darker in-game rock and class shadow.
    local detailTint=wash(detail,"ARTWORK","VERTICAL",.11,.096,.086,.56,.17,.155,.14,.39)
    if page==SkillFrame then
        DFUI.StyleCharacterInset(detail)
        detail.bg:SetVertexColor(.85,.87,.9)
        local rock=detail:CreateTexture(nil,"BORDER")
        rock:SetTexture(TEX.."interface\\UI-Background-Rock.blp")
        place(rock,"CENTER",detail,"CENTER",0,0,215,380)
        rock:SetVertexColor(1,1,1,.72)
    else
        detail.bg:SetVertexColor(1,1,1)
    end
    place(detailTint,"CENTER",detail,"CENTER",0,0,215,380)
    page:SetFrameLevel(list:GetFrameLevel()+1)
    return list,detail
end

local factionColors={
    {.68,.24,.2},{.68,.3,.22},{.7,.42,.2},{.57,.50,.29},
    {.467,.537,.325},{.263,.506,.373},{.27,.49,.48},{.25,.58,.55},
}
-- Faction.dbc labels in client order, excluding group headers. The first
-- argument is the scene slot, not the faction ID or the visible row number.
local factionScenes={
    ["诺莫瑞根复兴城"]=5,["银翼哨兵"]=9,["蛮锤部落"]=31,["The Syndicate"]=29,
    ["战歌侦察骑兵"]=19,["时间守护者"]=38,["Blood Ring"]=39,
}
local factionFallback={}
do
    local function faction(id,icon,cnName,enName,ko,fr,de,ru,es)
        factionFallback[id]="Interface\\Icons\\"..icon
        factionScenes[cnName],factionScenes[enName]=id,id
        factionScenes[ko],factionScenes[fr],factionScenes[de]=id,id,id
        factionScenes[ru],factionScenes[es]=id,id
    end
    faction(0,"INV_Misc_Coin_01","加基森","Gadgetzan","가젯잔","Gadgetzan","Gadgetzan","Прибамбасск","Gadgetzan")
    faction(1,"INV_Misc_Coin_02","棘齿城","Ratchet","톱니항","Cabestan","Ratschet","Кабестан","Trinquete")
    faction(2,"INV_Misc_PocketWatch_02","永望镇","Everlook","눈망루 마을","Long-guet","Ewige Warte","Круговзор","Vista Eterna")
    faction(3,"INV_Misc_Gem_Stone_01","藏宝海湾","Booty Bay","무법항","Baie-du-Butin","Beutebucht","Пиратская Бухта","Bahía del Botín")
    faction(4,"INV_Shield_06","暴风城","Stormwind","스톰윈드","Hurlevent","Sturmwind","Штормград","Ventormenta")
    faction(5,"INV_Misc_Gear_01","诺莫瑞根流亡者","Gnomeregan Exiles","놈리건","Exilés de Gnomeregan","Exilanten von Gnomeregan","Изгнанники Гномрегана","Exiliados de Gnomeregan")
    faction(6,"Ability_Racial_ShadowMeld","达纳苏斯","Darnassus","다르나서스","Darnassus","Darnassus","Дарнас","Darnassus")
    faction(7,"INV_Mace_01","铁炉堡","Ironforge","아이언포지","Forgefer","Eisenschmiede","Стальгорн","Forjaz")
    faction(8,"INV_Misc_Book_08","银月幸存者","Silvermoon Remnant","실버문 생존자","Survivants de Lune-d'argent","Überreste von Silbermond","Дети Луносвета","Lunargenta Despogiz")
    faction(9,"INV_Sword_04","银翼要塞","Silverwing Sentinels","은빛날개 파수대","Sentinelles d'Aile-argent","Schildwachen der Silberflügel","Среброкрылые Часовые","Centinelas Ala de Plata")
    faction(10,"INV_Banner_02","阿拉索联军","The League of Arathor","아라소르 연맹","La Ligue d'Arathor","Die Liga von Arathor","Лига Аратора","Liga de Arathor")
    faction(11,"Ability_Racial_Avatar","雷矛卫队","Stormpike Guard","스톰파이크 경비대","Garde Stormpike","Sturmlanzengarde","Стража Грозовой Вершины","Guardia Pico Tormenta")
    faction(12,"Spell_Fire_SealOfFire","银色黎明","Argent Dawn","은빛 여명회","Aube d'argent","Argentumdämmerung","Серебряный Рассвет","El Alba Argenta")
    faction(13,"Spell_Nature_Tranquility","塞纳里奥议会","Cenarion Circle","세나리온 의회","Cercle cénarien","Zirkel des Cenarius","Круг Кенария","Círculo Cenarion")
    faction(14,"INV_Ingot_Iron","瑟银兄弟会","Thorium Brotherhood","토륨 대장조합","Confrérie du thorium","Thorium-Bruderschaft","Братство Тория","Hermandad del Torio")
    faction(15,"Ability_Warrior_WarCry","奥格瑞玛","Orgrimmar","오그리마","Orgrimmar","Orgrimmar","Оргриммар","Orgrimmar")
    faction(16,"INV_Misc_Head_Troll_01","暗矛巨魔","Darkspear Trolls","검은창 트롤","Trolls Darkspear","Dunkelspeertrolle","Племя Черного Копья","Trols Lanza Negra")
    faction(17,"INV_Misc_Head_Tauren_01","雷霆崖","Thunder Bluff","썬더 블러프","Pitons-du-Tonnerre","Donnerfels","Громовой Утес","Cima del Trueno")
    faction(18,"Spell_Shadow_RaiseDead","幽暗城","Undercity","언더시티","Fossoyeuse","Unterstadt","Подгород","Enterracielo")
    faction(19,"INV_Banner_01","战歌氏族","Warsong Outriders","전쟁노래 정찰대","Voltigeurs Warsong","Vorhut des Kriegshymnenklans","Всадники Песни Войны","Escoltas Grito de Guerra")
    faction(20,"Spell_Shadow_UnholyFrenzy","污染者","The Defilers","포세이큰 파멸단","Les Profanateurs","Die Entweihten","Осквернители","Los Rapiñadores")
    faction(21,"Spell_Nature_SpiritWolf","霜狼氏族","Frostwolf Clan","서리늑대 부족","Clan Frostwolf","Frostwolfklan","Азеротский Клан Северного Волка","Clan Lobo Gélido")
    faction(22,"INV_Misc_Idol_03","赞达拉部族","Zandalar Tribe","잔달라 부족","Tribu Zandalar","Stamm der Zandalar","Племя Зандалари","Tribu Zandalar")
    faction(23,"INV_Misc_MonsterFang_01","木喉要塞","Timbermaw Hold","나무구렁 요새","Les Grumegueules","Holzschlundfeste","Древобрюхи","Bastión Fauces de Madera")
    faction(24,"INV_Helmet_45","血帆海盗","Bloodsail Buccaneers","붉은해적단","La Voile sanglante","Blutsegelbukaniere","Пираты Кровавого Паруса","Bucaneros Velasangre")
    faction(25,"INV_Misc_Eye_01","暗月马戏团","Darkmoon Faire","다크문 유랑단","Foire de Sombrelune","Dunkelmond-Jahrmarkt","Ярмарка Новолуния","Feria de la Luna Negra")
    faction(26,"INV_Misc_Head_Dragon_01","诺兹多姆的子嗣","Brood of Nozdormu","노즈도르무 혈족","Progéniture de Nozdormu","Brut von Nozdormu","Род Ноздорму","Linaje de Nozdormu")
    faction(27,"Spell_Frost_SummonWaterElemental","海达希亚水元素","Hydraxian Waterlords","히드락시안 물의 군주","Les Hydraxiens","Hydraxianer-Wasserfürsten","Гидраксианские Повелители Вод","Srs. del Agua de Hydraxis")
    faction(28,"Ability_Stealth","拉文霍德","Ravenholdt","라벤홀트 암살단","Ravenholdt","Rabenholdt","Черный Ворон","Ravenholdt")
    faction(29,"INV_Misc_Bandana_03","辛迪加","Syndicate","비밀결사대","Syndicat","Syndikat","Синдикат","La Hermandad")
    faction(30,"INV_Misc_Book_07","辛德拉","Shen'dralar","셴드랄라","Shen’dralar","Shen'dralar","Шен'дралар","Shen'dralar")
    faction(31,"INV_Axe_04","蛮锤部族","Wildhammer Clan","와일드해머 드워프","Clan Wildhammer","Wildhammer-Klan","Клан Громового Молота","Clan Martillo Salvaje")
    faction(32,"Ability_Mount_WhiteTiger","冬刃豹训练师","Wintersaber Trainers","눈호랑이 조련사","Éleveurs de sabres-d'hiver","Wintersäbler-Ausbilder","Укротители Ледопардов","Instructores de Sableinvernales")
    faction(33,"INV_Misc_Head_Centaur_01","吉尔吉斯半人马","Gelkis Clan Centaur","켄타우로스 - 겔키스일족","Centaures (Gelkis)","Zentauren des Gelkis Klans","Кентавры из Племени Гелкис","Centauros del Clan Gelkis")
    faction(34,"INV_ThrowingAxe_03","玛格拉姆半人马","Magram Clan Centaur","켄타우로스 - 마그람일족","Centaures (Magram)","Zentauren des Magram Klans","Кентавры из Племени Маграм","Centauros del Clan Magram")
    faction(35,"INV_Misc_Book_04","达拉然","Dalaran","달라란","Dalaran","Dalaran","Даларан","Dalaran")
    faction(36,"INV_Banner_03","库尔提拉斯","Kul Tiras","쿨 티라스","Kul Tiras","Kul Tiras","Кул-Тирас","Kul Tiras")
    faction(37,"INV_Misc_Gem_Amethyst_02","德莱尼流亡者","Draenei Exiles","드레나이 망명자","Exilés draeneï","Verbannte Draenei","Дренеи-изгнанники","Exiliados Draenei")
    faction(38,"INV_Misc_PocketWatch_01","时光守护者","Wardens of Time","시간의 감시자들","Gardiens du temps","Wächter der Zeit","Стражи Времени","Guardianes del Tiempo")
    faction(39,"Ability_Racial_BloodRage","热砂血环","Steamwheedle Blood Ring","스팀휘들 피의 투기장","Anneau de sang de Gentepression","Dampfdruck-Blutring","Кровавое Кольцо Хитрой Шестеренки","Anillo de Sangre Bonvapor")
    faction(40,"INV_Pick_02","杜隆塔尔工会","Durotar Labor Union","듀로타 노동조합","Syndicat des travailleurs de Durotar","Arbeitsunion von Durotar","Профсоюз Дуротара","Sindicato de Trabajadores de Durotar")
    faction(41,"INV_Misc_Head_Troll_02","恶齿巨魔","Revantusk Trolls","레반터스크 트롤","Trolls Revantusk","Bruchhauer Trolle","Тролли Сломанного Клыка","Trols Sañadiente")
    faction(42,"INV_Misc_Book_11","塞拉摩","Theramore","테라모어","Theramore","Theramore","Терамор","Theramore")
    faction(43,"INV_Misc_Idol_01","断矛巨魔","Shatterspear Trolls","트롤 - 뾰족창부족","Trolls Shatterspear","Schattenspeer-Trolle","Тролли из племени Пронзающего Копья","Trols Rompelanzas")
    faction(44,"Ability_Mount_Raptor","暴掠龙训练师","Ravasaur Trainers","라바사우루스 조련사","Eleveurs de ravasaures","Ravasaurus-Ausbilder","Дрессировщики Равазавров","Instructores de Ravasaurios")
    faction(45,"INV_Misc_Rune_01","莫洛加","Moro'gai","모로가이","Moro'gai","Moro'gai","Моро'гай","Moro'gan")
    faction(46,"INV_Misc_Bone_01","石槌部族","Stonemaul Tribe","돌망치 부족","Tribu Cognepierre","Stamm der Steinschläger","Stonemaul Tribe","Tribu Quebrantarocas")
    faction(47,"Spell_Nature_EarthQuake","大地之环","Earthen Ring","대지 고리회","Cercle terrestre","Der Irdene Ring","Кольцо земли","Anillo de la Tierra")
end

local function factionBadge(image,id)
    -- Cell 15 in the original sheet belongs to the cooking hint.
    if id and id<15 then return tile(image,id) end
    if not atlas(image,"fx.tga") then return false end
    local slot=id and id-15 or 33
    local x,y=math.mod(slot,8)*64,math.floor(slot/8)*64
    crop(image,slot,(x+3)/512,(x+61)/512,(y+3)/512,(y+61)/512)
    return true
end
local function factionArt(image,trim,name)
    local id=factionScenes[name]
    if not factionBadge(image,id) then
        bindScene(image,factionFallback[id] or "Interface\\Icons\\INV_Misc_Book_09")
        image:SetTexCoord(4/64,60/64,4/64,60/64)
        id=nil
    end
    if id==4 then trim:Hide() else trim:Show() end
    if trim.dfGlint then
        if id==4 then trim.dfGlint:Hide() else trim.dfGlint:Show() end
    end
    return id
end
local function reaction(id)
    if id and GetText and UnitSex then return GetText("FACTION_STANDING_LABEL"..id,UnitSex("player")) end
end
local function factionGroup(index)
    for i=index-1,1,-1 do
        local name,_,_,_,_,_,_,_,header=GetFactionInfo(i)
        if header then return name end
    end
end

local function progressNumber(n)
    if n<1000 then return tostring(n) end
    return string.format("%d,%03d",math.floor(n/1000),math.mod(n,1000))
end
local function reputationPanel(bg)
    local inset,right=dualInsets(bg,ReputationFrame,"Reputation")
    local dialog=ReputationDetailFrame
    local prompt=caption(right,0,183,221,rowSize,T.hint,"CENTER")
    prompt:SetText(cn and "选择一个阵营查看详情" or "Select a faction")
    if ReputationFrameFactionLabel then ReputationFrameFactionLabel:Hide() end
    if ReputationFrameStandingLabel then ReputationFrameStandingLabel:Hide() end
    if FactionMouseOver then FactionMouseOver:Hide() end
    if StandingMouseOver then StandingMouseOver:Hide() end
    local list=ReputationListScrollFrame
    place(list,"TOPLEFT",inset,"TOPLEFT",6,-5,278,375)
    for i=1,(NUM_FACTIONS_DISPLAYED or 15) do
        local key="ReputationBar"..i
        local bar=getglobal(key)
        local y=-12-(i-1)*25
        local header=getglobal("ReputationHeader"..i)
        listHeader(header,getglobal("ReputationHeader"..i.."NormalText"),list,y)
        if bar then
            place(bar,"LEFT",list,"TOPLEFT",159,y,111,14)
            bar:EnableMouse(true)
            bar:SetHitRectInsets(-159,-8,-5,-5)
            for _,suffix in ipairs({"ReputationBarLeft","ReputationBarRight","Highlight1","Highlight2"}) do
                local tex=getglobal(key..suffix)
                if tex then tex:SetAlpha(0) end
            end
            stripeRow(bar,-159,278,24,i)
            bar.dfIcon,bar.dfIconBorder=icon(bar,17,-142,-7)
            local name=getglobal(key.."FactionName")
            characterText(name,rowSize,colors.name)
            place(name,"LEFT",bar,"LEFT",-125,0,119,18)
            name:SetJustifyH("LEFT")
            name:SetDrawLayer("OVERLAY")
            local standing=getglobal(key.."FactionStanding")
            characterText(standing,subSize,T.white)
            place(standing,"CENTER",bar,"CENTER",0,0,0,19)
            standing:SetJustifyH("CENTER")
            standing:SetDrawLayer("OVERLAY")
            bar.dfWatch=caption(bar,0,0,0,subSize,colors.tracked)
            bar.dfWatch:SetText(cn and "追踪中" or "Tracked")
            bar.dfWatch:Hide()
            local check=getglobal(key.."Check")
            check:SetAlpha(0)
            local war=getglobal(key.."AtWarCheck")
            if war then
                place(war,"RIGHT",bar,"LEFT",-4,0,14,17)
                for _,tex in ipairs({war:GetRegions()}) do
                    if tex:GetObjectType()=="Texture" then tex:Hide() end
                end
                local sword=war:CreateTexture(nil,"ARTWORK")
                sword:SetTexture("Interface\\Buttons\\UI-CheckBox-SwordCheck")
                sword:SetAllPoints(war)
                if ReputationBar_OnClick and not war:GetScript("OnMouseUp") then
                    war:SetScript("OnMouseUp",function()
                        war.id=bar.id
                        ReputationBar_OnClick()
                    end)
                end
            end
            function bar:UpdateStanding()
                if not self.standingText then return end
                standing:SetText(self.dfHovered and self.tooltip or self.standingText)
            end
            HookScript(bar,"OnLeave",function() bar:UpdateStanding() end)
        end
    end

    if not dialog then return function() end end
    dialog:SetFrameLevel(ReputationFrame:GetFrameLevel()+1)
    place(dialog,"TOPLEFT",right,"TOPLEFT",0,0,221,386)
    dialog:SetBackdrop(nil)
    for _,tex in ipairs({dialog:GetRegions()}) do
        if tex:GetObjectType()=="Texture" then tex:Hide() end
    end
    if ReputationDetailCloseButton then ReputationDetailCloseButton:Hide() end
    local paintScene=reputationBanner(dialog)
    local image,trim=icon(dialog,32,31,-39)
    dialog.dfIcon,dialog.dfIconBorder=image,trim
    local title=ReputationDetailFactionName
    characterText(title,normalSize,colors.title)
    place(title,"TOPLEFT",dialog,"TOPLEFT",58,-14,149,32)
    local subtitle=caption(dialog,58,41,149,subSize,colors.sub)
    local rankLabel=caption(dialog,14,81,132,detailSize,colors.name)
    local fraction=caption(dialog,149,81,58,rowSize,paleGold,"RIGHT")
    dialog.dfPercent,dialog.dfRank=fraction,rankLabel
    local progress=CreateFrame("Frame",nil,dialog)
    place(progress,"TOPLEFT",dialog,"TOPLEFT",15,-107,191,17)
    styleProgress(progress,true)
    dialog.dfProgress=caption(progress,0,0,191,rowSize,T.white,"CENTER")
    place(dialog.dfProgress,"CENTER",progress,"CENTER",0,0)
    local remaining=caption(dialog,124,132,83,rowSize,positive,"RIGHT")
    local nextLabel=caption(dialog,14,132,109,rowSize,colors.name)
    dialog.dfNextLabel=nextLabel
    dialog.dfRemaining=remaining
    section(dialog,164):SetText(cn and "阵营介绍" or "Description")
    -- Keep the original XML text as the native update target. The copy scrolls
    -- independently of the fixed action area, including off-screen factions.
    characterText(ReputationDetailFactionDescription,rowSize,colors.body)
    ReputationDetailFactionDescription:Hide()
    local scroll=CreateFrame("ScrollFrame",nil,dialog)
    place(scroll,"TOPLEFT",dialog,"TOPLEFT",14,-205,193,81)
    local child=CreateFrame("Frame",nil,scroll)
    child:SetWidth(193)
    child:SetHeight(81)
    scroll:SetScrollChild(child)
    local body=caption(child,0,0,193,rowSize,colors.body)
    body:SetHeight(0)
    body:SetJustifyV("TOP")
    spaceDescription(body)
    dialog.dfBody=body
    local slider,limit,offset,last= nil,0,0,nil
    local function move(value)
        offset=math.max(0,math.min(limit,value))
        scroll:SetVerticalScroll(offset)
        if limit>0 then
            slider:Show()
            slider.UpdateThumb(offset,limit,scroll:GetHeight(),limit+scroll:GetHeight())
        else slider:Hide() end
    end
    slider=DFUI.CreateMinimalScrollbar(dialog,scroll,{slim=true,scale=.8,width=14,xOffset=9,
        onScrollDelta=function(d) move(offset+d*22) end,onScrollAbs=function(r) move(limit*r) end})
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function() move(offset-arg1*22) end)
    local rule=dialog:CreateTexture(nil,"ARTWORK")
    rule:SetTexture(.78,.74,.65,.32)
    place(rule,"BOTTOMLEFT",dialog,"BOTTOMLEFT",14,94,193,1)
    for i,key in ipairs({"Inactive","AtWar","MainScreen"}) do
        local box=getglobal("ReputationDetail"..key.."CheckBox")
        local text=getglobal("ReputationDetail"..key.."CheckBoxText")
        characterText(text,rowSize,colors.name)
        box:SetFrameLevel(dialog:GetFrameLevel()+1)
        if i==3 then box:Hide() text:Hide()
        else
            if cn then text:SetText(i==1 and "移至非活跃" or "交战状态") end
            place(box,"BOTTOMLEFT",dialog,"BOTTOMLEFT",11,89-22*i,20,20)
            place(text,"LEFT",box,"RIGHT",3,0,166,19)
            text:SetJustifyH("LEFT")
            box:SetNormalTexture(recipe.."checkbox-up.tga")
            box:SetPushedTexture(recipe.."checkbox-down.tga")
            box:SetHighlightTexture(recipe.."checkbox-highlight.tga","ADD")
            box:SetCheckedTexture(recipe.."checkbox-check.tga")
            box:SetDisabledCheckedTexture(recipe.."checkbox-check-disabled.tga")
            DFUI.tools.CheckboxArea(box,1,167,1)
        end
    end
    local watch=DFUI.CreateActionButton(dialog,121,cn and "追踪声望" or "Track",function()
        local id=GetSelectedFaction()
        if not id or id<1 or id>GetNumFactions() then return end
        local name,_,_,_,_,_,_,_,header,_,watched=GetFactionInfo(id)
        if not name or header or name~=last then return end
        SetWatchedFactionIndex(watched and 0 or id)
        ReputationFrame_Update()
    end,22)
    place(watch,"BOTTOM",dialog,"BOTTOM",0,16)
    dialog.dfTrack=watch
    local function update()
        local selected=GetSelectedFaction and GetSelectedFaction()
        local valid=selected and selected>0 and selected<=GetNumFactions() and GetFactionInfo
        local name,desc,standing,lo,hi,value,war,toggle,header,_,watched
        if valid then
            name,desc,standing,lo,hi,value,war,toggle,header,_,watched=GetFactionInfo(selected)
        end
        local active=name and not header and dialog:IsShown()
        for i=1,(NUM_FACTIONS_DISPLAYED or 15) do
            local key="ReputationBar"..i
            local bar=getglobal(key)
            local h=getglobal("ReputationHeader"..i)
            if h and h:IsShown() then headerGlyph(h,not h.isCollapsed) end
            if bar and bar:IsShown() then
                local label=getglobal(key.."FactionName")
                local atWar=getglobal(key.."AtWarCheck")
                local width=atWar and atWar:IsShown() and 103 or 119
                local tag=bar.dfWatch
                local chosen=active and bar.id==selected
                bar:SelectRow(chosen)
                label:SetTextColor(unpack(chosen and colors.selected or colors.name))
                local rowName,rank
                if valid and bar.id==selected then
                    rowName,rank=name,standing
                elseif bar.id and GetFactionInfo then
                    local n,_,r=GetFactionInfo(bar.id)
                    rowName,rank=n,r
                end
                if factionColors[rank] then bar:SetStatusBarColor(unpack(factionColors[rank])) end
                local lo,hi=bar:GetMinMaxValues()
                bar:ShadeProgress((bar:GetValue() or 0)-(lo or 0),hi and lo and hi-lo)
                factionArt(bar.dfIcon,bar.dfIconBorder,rowName)
                if getglobal(key.."Check"):IsShown() then
                    tag:SetText(cn and "追踪中" or "Tracked")
                    label:SetWidth(0)
                    local full=label:GetStringWidth()
                    if full+tag:GetStringWidth()+5>width then tag:SetText("◆") end
                    width=math.max(1,width-tag:GetStringWidth()-5)
                    place(tag,"LEFT",bar,"LEFT",-125+math.min(width,full)+5,0)
                    tag:Show()
                else tag:Hide() end
                label:SetWidth(width)
                if rowName then label:SetText(DFUI.TruncateToWidth(rowName,width,label)) end
                bar:UpdateStanding()
            end
        end
        if not active then
            prompt:Show()
            if GetSelectedFaction and dialog:IsShown() then dialog:Hide() end
            return
        end
        prompt:Hide()
        title:SetText(DFUI.TruncateToWidth(name,149,title))
        local cell=factionArt(image,trim,name)
        image:SetWidth(cell==4 and 44 or 32)
        image:SetHeight(cell==4 and 44 or 32)
        paintScene(factionScenes[name])
        local group=factionGroup(selected)
        local rank=reaction(standing) or ""
        subtitle:SetText(group or "")
        rankLabel:SetText(rank)
        fraction:SetText("")
        if hi and lo and value and hi>lo then
            fraction:SetText(percent(value-lo,hi-lo))
            progress.dfFill:SetVertexColor(unpack(factionColors[standing] or T.hint))
            progress:ShadeProgress(value-lo,hi-lo)
            progress:Show()
            dialog.dfProgress:SetText(progressNumber(value-lo).." / "..progressNumber(hi-lo))
            dialog.dfProgress:Show()
            local nextRank=standing and standing<8 and reaction(standing+1)
            nextLabel:SetText(nextRank and ((cn and "距" or "To ")..nextRank..(cn and "还差" or "")) or "")
            remaining:SetText(nextRank and (progressNumber(math.max(0,hi-value))..(cn and " 点" or "")) or "")
        else
            progress:ShadeProgress(nil)
            progress:Hide()
            dialog.dfProgress:Hide()
            nextLabel:SetText("")
            remaining:SetText("")
        end
        body:SetWidth(193)
        body:SetText(desc or "")
        if body.GetStringHeight and body:GetStringHeight()>scroll:GetHeight() then body:SetWidth(183) end
        local height=math.max(scroll:GetHeight(),body.GetStringHeight and body:GetStringHeight() or 0,body:GetHeight() or 0)
        child:SetHeight(height)
        scroll:UpdateScrollChildRect()
        limit=height-scroll:GetHeight()
        move(last==name and offset or 0)
        last=name
        ReputationDetailAtWarCheckBox:SetChecked(war)
        if toggle then ReputationDetailAtWarCheckBox:Enable() else ReputationDetailAtWarCheckBox:Disable() end
        ReputationDetailAtWarCheckBoxText:SetTextColor(unpack(toggle and colors.name or T.disabled))
        if IsFactionInactive then ReputationDetailInactiveCheckBox:SetChecked(IsFactionInactive(selected)) end
        watch:SetLabel(watched and (cn and "取消追踪" or "Untrack") or (cn and "追踪声望" or "Track"),cn and 10 or nil)
    end
    HookScript(dialog,"OnShow",update)
    HookScript(dialog,"OnHide",update)
    return update
end

-- SkillLine and TalentTab use different names for several skills. Keep
-- aliases, native icon and scene together for both list and detail regions.
local skillLines,skillTrees={},{}
DFUI.ProfessionSpells = {
    ["Mining"] = "Smelting", ["采矿"] = "熔炼", ["採礦"] = "熔煉",
    ["Bergbau"] = "Verhüttung", ["Minage"] = "Fondre", ["Minería"] = "Fundición",
    ["Горное дело"] = "Выплавка металлов", ["채광"] = "제련술",
    ["生存技能"] = "生存",
}

DFUI.SkillLineNames={}
DFUI.SkillLineIcons={}
local skillGroups={
    ["Weapon Skills"]=6,["무기 숙련"]=6,["Compétences d'armes"]=6,["Waffenfertigkeiten"]=6,["武器技能"]=6,["Оружейные навыки"]=6,["Habilidades de Arma"]=6,
    ["職業技能"]=7,["Class Skills"]=7,["직업 기술"]=7,["Compétences de classe"]=7,["Klassenfertigkeiten"]=7,["职业技能"]=7,["Классовые навыки"]=7,["Habilidades de Clase"]=7,
    ["輔助技能"]=9,["Secondary Skills"]=9,["보조 기술"]=9,["Compétences secondaires"]=9,["Sekundäre Fertigkeiten"]=9,["辅助技能"]=9,["Разное"]=9,["Habilidades Secundarias"]=9,
}
DFUI.SkillGroups=skillGroups
do
    -- Scene indices are local to the banner sheets. Badge indices are
    -- independent slots in doll-sym; every line has a native fallback.
    local function line(scene,icon,kind,badge,...)
        local art={scene=scene,icon=icon,kind=kind,badge=badge}
        if not kind and arg[2] then DFUI.SkillLineIcons[arg[2]]=icon end
        for _,name in ipairs(arg) do
            skillLines[name]=art
            if not kind and arg[2] then DFUI.SkillLineNames[name]=arg[2] end
        end
    end
    line(0,"INV_Mace_01","melee",nil,"单手锤","Maces","둔기류","Masse","Streitkolben","Дробящее оружие","Mazas")
    line(1,"INV_Hammer_04","melee",nil,"双手锤","Two-Handed Maces","양손 둔기류","Masses à deux mains","Zweihandstreitkolben","Двуручное дробящее оружие","Mazas de Dos Manos")
    line(2,"INV_Sword_04","melee",nil,"单手剑","Swords","도검류","Epées","Schwerter","Мечи","Espadas")
    line(3,"INV_Sword_20","melee",nil,"双手剑","Two-Handed Swords","양손 도검류","Epées à deux mains","Zweihandschwerter","Двуручные мечи","Espadas de Dos Manos")
    line(4,"INV_Axe_01","melee",nil,"单手斧","Axes","도끼류","Haches","Äxte","Топоры","Hachas")
    line(5,"INV_Axe_09","melee",nil,"双手斧","Two-Handed Axes","양손 도끼류","Haches à deux mains","Zweihandäxte","Двуручные топоры","Hachas de Dos Manos")
    line(6,"INV_Weapon_ShortBlade_01","melee",nil,"匕首","Daggers","단검류","Dagues","Dolche","Кинжалы","Dagas")
    line(7,"INV_Staff_08","melee",nil,"法杖","Staves","지팡이류","Bâtons","Stäbe","Посохи","Bastones")
    line(8,"INV_Weapon_Halberd_02","melee",nil,"长柄武器","Polearms","장창류","Armes d'hast","Stangenwaffen","Древковое оружие","Armas de Asta")
    line(9,"INV_Shield_06","defense",nil,"防御","Defense","防御技能","방어","Défense","Verteidigung","Защита","Defensa")
    line(10,"Ability_Rogue_KidneyShot","melee",nil,"徒手战斗","Unarmed","徒手","맨손 전투","Mains nues","Unbewaffnet","Рукопашный бой","Desarmado")
    line(11,"INV_Gauntlets_04","melee",0,"拳套","Fist Weapons","장착 무기류","Armes de pugilat","Faustwaffen","Кистевое оружие","Armas de Puño")
    line(12,"INV_Weapon_Bow_07","ranged",nil,"弓","Bows","활류","Arcs","Bogen","Луки","Arcos")
    line(13,"INV_Weapon_Rifle_01","ranged",nil,"枪械","Guns","총기류","Armes à feu","Schusswaffen","Огнестрельное оружие","Armas de Fuego")
    line(14,"INV_Weapon_Crossbow_01","ranged",nil,"弩","Crossbows","석궁류","Arbalètes","Armbrüste","Арбалеты","Ballestas")
    line(15,"INV_ThrowingKnife_02","ranged",nil,"投掷武器","Thrown","投掷","투척 무기류","Armes de jet","Wurfwaffen","Метательное оружие","Arrojadizas")
    line(16,"INV_Wand_01","ranged",nil,"魔杖","Wands","마법봉류","Baguettes","Zauberstäbe","Жезлы","Varitas")
    line(17,"Spell_Holy_SealOfSacrifice",nil,nil,"急救","First Aid","응급치료","Secourisme","Erste Hilfe","Первая помощь","Primeros Auxilios","Primeros auxilios","Premiers soins")
    line(18,"INV_Torch_Lit",nil,1,"生存技能","Survival","生存","Survival Skills","생존","Survie","Überlebenskunst","Выживание","Supervivencia")
    line(19,"Ability_Mount_RidingHorse",nil,nil,"骑术","Riding","骑乘","타기","Monte","Reiten","Верховая езда","Montar")
    line(20,"Trade_Fishing",nil,nil,"钓鱼","Fishing","釣魚","낚시","Pêche","Angeln","Рыбная ловля","Pesca")
    line(21,"Spell_Nature_MoonKey",nil,nil,"开锁","Lockpicking","Pick Lock","자물쇠 따기","Crochetage","Schlossknacken","Вскрытие замков","Forzar Cerraduras")
    line(22,"Trade_BrewPoison",nil,nil,"毒药","Poisons","독","Gifte","Яды","Venenos")
    -- 23 is the generic book banner for unknown extensions.
    line(24,"Trade_Alchemy",nil,nil,"炼金术","Alchemy","연금술","Alchimie","Алхимия","Alquimia","Alchemie","鍊金術","煉金術")
    line(25,"Trade_BlackSmithing",nil,nil,"锻造","Blacksmithing","대장기술","Forge","Schmiedekunst","Кузнечное дело","Herrería","鍛造")
    line(26,"Trade_Engraving",nil,nil,"附魔","Enchanting","마법부여","Enchantement","Verzauberkunst","Наложение чар","Encantamiento")
    line(27,"Trade_Engineering",nil,nil,"工程学","Engineering","기계공학","Ingénierie","Ingenieurskunst","Инженерное дело","Ingeniería","工程學")
    line(28,"Spell_Nature_NatureTouchGrow",nil,nil,"草药学","Herbalism","草藥學","약초 채집","Herboristerie","Kräuterkunde","Травничество","Herboristería")
    line(29,"INV_Scroll_03",nil,2,"铭文","Inscription")
    line(30,"INV_Misc_Gem_01",nil,nil,"珠宝加工","Jewelcrafting","珠宝","보석세공","Joaillerie","Juwelenschleifen","Ювелирное дело","Joyería")
    line(31,"Trade_LeatherWorking",nil,nil,"制皮","Leatherworking","가죽 세공","Travail du cuir","Lederverarbeitung","Кожевничество","Peletería","製皮")
    line(32,"INV_Pick_02",nil,nil,"采矿","Mining","채광","Minage","Bergbau","Горное дело","Minería","採礦")
    line(33,"INV_Misc_Pelt_Wolf_01",nil,nil,"剥皮","Skinning","剝皮","무두질","Dépeçage","Kürschnerei","Снятие шкур","Desuello")
    line(34,"Trade_Tailoring",nil,nil,"裁缝","Tailoring","재봉술","Couture","Schneiderei","Портняжное дело","Sastrería","裁縫")
    line(35,"Ability_Hunter_BeastCall",nil,nil,"训练野兽","Beast Training","宠物训练","野兽训练","宠物技能","동물 훈련","Dressage des bêtes","Bestienausbildung","Воспитание питомца","Adiestramiento de Bestias",
        "訓練野獸","야수 조련","Apprivoisement","Wildtierausbildung","Дрессировка","Doma de bestias")
    line(36,"INV_Chest_Cloth_21",nil,nil,"布甲","Cloth","천","Tissu","Stoff","Тканевые доспехи","Paño")
    line(37,"INV_Chest_Leather_01",nil,nil,"皮甲","Leather","가죽","Cuir","Leder","Кожаные доспехи","Cuero")
    line(38,"INV_Chest_Chain",nil,nil,"锁甲","Mail","사슬","Mailles","Schwere Rüstung","Кольчужные доспехи","Malla")
    line(39,"INV_Chest_Plate01",nil,nil,"板甲","Plate Mail","板甲精通","Plate","판금 갑옷","Armure en plaques","Plattenrüstung","Латы","Malla de Placas")
    line(40,"INV_Shield_05",nil,nil,"盾牌","Shield","Shields","방패","Bouclier","Schild","Щит","Escudo")
    line(41,"INV_Spear_04","melee",nil,"长矛","Spears","창류","Lances","Speere","Копья","Lanzas")
    line(42,"Ability_DualWield",nil,nil,"双武器","Dual Wield","双持","쌍수 무기","Ambidextrie","Beidhändigkeit","Бой двумя руками","Doble Empuñadura")
    line(43,"INV_Ingot_Mithril",nil,nil,"熔炼","Smelting")
    line(44,"Ability_Hunter_Pet_Cat",nil,3,"小伙伴","Companions","小宠物","애완동물","Compagnons","Спутники","Compañeros")
    line(45,"Ability_Mount_WhiteDireWolf",nil,nil,"坐骑","Mounts","탈것","Montures","Верховые животные","Monturas")
    line(46,"INV_Misc_Rune_02",nil,4,"雕文","Glyphs","문양","Glyphes","Символы","Glifos")
    line(47,"INV_Misc_Bell_01",nil,5,"玩具","Toys","장난감","Jouets","Игрушки","Juguetes")
    line(48,"INV_Misc_Book_01",nil,6,"语言：通用语","Language: Common","언어: 공용어","Langue : commun","Sprache: Gemeinsprache","Язык: всеобщий","Idioma: Común","通用语","Common")
    line(49,"INV_Misc_Book_02",nil,7,"语言：兽人语","Language: Orcish","언어: 오크어","Langue : orc","Sprache: Orcisch","Язык: орочий","Idioma: Orc","兽人语","Orcish")
    line(50,"INV_Misc_Book_03",nil,8,"语言：矮人语","Language: Dwarven","언어: 드워프어","Langue : nain","Sprache: Zwergisch","Язык: дворфийский","Idioma: Enano","矮人语","Dwarven")
    line(51,"INV_Misc_Book_04",nil,9,"语言：达纳苏斯语","Language: Darnassian","언어: 나이트 엘프어","Langue : darnassien","Sprache: Darnassisch","Язык: дарнасский","Idioma: Darnassiano","达纳苏斯语","Darnassian")
    line(52,"INV_Misc_Book_05",nil,10,"语言：牛头人语","Language: Taurahe","언어: 타우렌어","Langue : taurahe","Sprache: Taurisch","Язык: таурахэ","Idioma: Taurahe","牛头人语","Taurahe")
    line(53,"INV_Misc_Book_07",nil,11,"语言：萨拉斯语","Language: Thalassian","언어: 하이엘프어","Langue : thalassien","Sprache: Thalassisch","Язык: талассийский","Idioma: Thalassiano","萨拉斯语","Thalassian")
    line(54,"INV_Misc_Head_Dragon_01",nil,12,"语言：龙语","Language: Draconic","언어: 용언","Langue : draconique","Sprache: Drachisch","Язык: драконий","Idioma: Dracónico","龙语","Draconic")
    line(55,"Spell_Shadow_Metamorphosis",nil,13,"语言：恶魔语","Language: Demon Tongue","언어: 악마어","Langue : démoniaque","Sprache: Dämonisch","Язык: наречие демонов","Idioma: Lengua Demoníaca","恶魔语","Demon Tongue")
    line(56,"INV_Misc_StoneTablet_03",nil,14,"语言：泰坦语","Language: Titan","언어: 티탄어","Langue : titan","Sprache: Titanisch","Язык: наречие титанов","Idioma: Titán","泰坦语","Titan")
    line(57,"INV_Misc_Book_11",nil,15,"语言：古代语","Language: Old Tongue","언어: 고대어","Langue : langue ancienne","Sprache: Alte Sprache","Язык: древний","Idioma: Lengua Antigua","古代语","Old Tongue")
    line(58,"INV_Misc_Book_08",nil,16,"语言：侏儒语","Language: Gnomish","언어: 노움어","Langue : gnome","Sprache: Gnomisch","Язык: гномий","Idioma: Gnómico","侏儒语","Gnomish")
    line(59,"INV_Misc_Book_06",nil,17,"语言：巨魔语","Language: Troll","언어: 트롤어","Langue : troll","Sprache: Trollisch","Язык: наречие троллей","Idioma: Troll","巨魔语","Troll")
    line(60,"INV_Misc_Book_10",nil,18,"语言：亡灵语","Language: Gutterspeak","언어: 언데드어","Langue : bas-parler","Sprache: Gossensprache","Язык: наречие нежити","Idioma: Viscerálico","亡灵语","Gutterspeak")
    line(61,"INV_Misc_Gear_01",nil,19,"语言：地精语","Language: Goblin","언어: 고블린어","Langue : gobelin","Sprache: Goblisch","Язык: гоблинский","Idioma: Goblin","地精语","Goblin")
    line(62,"Spell_Nature_Invisibilty",nil,20,"种族特长 - 人类","Racial - Human","인간 종족 특성","Racial - humain","Volk - Menschen","Расовый: люди","Racial - Humano")
    line(63,"Ability_Racial_BloodRage",nil,21,"兽人种族特长","Orc Racial","오크 종족 특성","Raciale orc","Orcvolk","Расовый навык орков","Racial de Orco")
    line(64,"Ability_Racial_Avatar",nil,22,"矮人种族特长","Dwarven Racial","드워프 종족 특성","Raciale nain","Zwergenvolk","Расовый навык дворфов","Racial Enana")
    line(65,"Ability_Racial_ShadowMeld",nil,23,"暗夜精灵种族特长","Night Elf Racial","나이트 엘프 족종 특성","Raciale elfe de la nuit","Nachtelfenvolk","Расовый навык ночных эльфов","Racial Elfo Nocturno")
    line(66,"Ability_WarStomp",nil,24,"牛头人种族特长","Tauren Racial","타우렌 종족 특성","Raciale tauren","Taurenvolk","Расовый навык тауренов","Racial Tauren")
    line(67,"Spell_Holy_MindSooth",nil,25,"种族-精灵","Racial - Elf","엘프 종족 특성","Racial - elfe","Volk - Elfen","Расовый навык эльфов","Racial - Elfo")
    line(68,"Ability_Rogue_Trip",nil,26,"种族特长 - 侏儒","Racial - Gnome","노움 종족 특성","Racial - gnome","Volk - Gnome","Расовый навык гномов","Racial - Gnomo")
    line(69,"Racial_Troll_Berserk",nil,27,"种族特长 - 巨魔","Racial - Troll","트롤 종족 특성","Racial - troll","Volk - Trolle","Расовый навык троллей","Racial: trol")
    line(70,"Ability_Racial_Cannibalize",nil,28,"亡灵种族特长","Racial - Undead","언데드 종족 특성","Racial - morts-vivants","Volk - Untote","Расовый навык нежити","Racial - No Muerto")
    line(71,"INV_Misc_Coin_01",nil,29,"种族-地精","Racial - Goblin","고블린 종족 특성","Racial - gobelin","Volk - Goblins","Расовый навык гоблинов")
    line(72,"Ability_Mount_NightmareHorse",nil,30,"骑术：马","Horse Riding","말 타기","Equitation","Pferdreiten","Езда на лошадях","Equitación")
    line(73,"Ability_Mount_BlackDireWolf",nil,nil,"骑术：狼","Wolf Riding","늑대 타기","Monte de loup","Wolfreiten","Езда на волках","Montar Lobo")
    line(74,"Ability_Mount_JungleTiger",nil,nil,"骑术：豹","Tiger Riding","호랑이 타기","Monte de tigre","Tigerreiten","Езда на тиграх","Montar Tigre")
    line(75,"Ability_Mount_MountainRam",nil,nil,"骑术：羊","Ram Riding","산양 타기","Monte de bélier","Widderreiten","Езда на баранах","Montar Carnero")
    line(76,"Ability_Mount_Raptor",nil,nil,"骑术：迅猛龙","Raptor Riding","랩터 타기","Monte de raptor","Raptorreiten","Езда на рапторах","Cabalgar Raptor")
    line(77,"Ability_Mount_MechaStrider",nil,nil,"骑术：机械陆行鸟","Mechanostrider Piloting","기계타조 조종","Pilotage de mécanotrotteur","Roboschreiterlenken","Вождение механострауса","Pilotaje de Mecazancudo")
    line(78,"Ability_Mount_Undeadhorse",nil,nil,"骑术：骸骨战马","Undead Horsemanship","언데드 승마술","Monte de cheval squelette","Untoten-Reitkunst","Верховая езда нежити","Adiestrador de Caballos No-muerto")
    line(79,"INV_Misc_Foot_Kodo",nil,31,"骑术：科多兽","Kodo Riding","코도 타기","Monte de kodo","Kodoreiten","Езда на кодо","Montar Kodo")
    line(80,"INV_Misc_Fish_02",nil,nil,"游泳","Swimming","수영","Natation","Schwimmen","Плавание","Nadar")
    line(81,"Spell_Nature_ChainLightning",nil,nil,"视觉特效","VFX","시각 효과","Визуальные эффекты")
    line("cooking","INV_Misc_Food_15",nil,nil,"烹饪","Cooking","요리","Cuisine","Kochkunst","Кулинария","Cocina","烹飪")
    if DEFENSE then skillLines[DEFENSE]=skillLines.Defense end

    -- Vertical crop of each DFUI portrait, followed by its localized labels.
    local function tree(slug,top,icon,...)
        skillTrees[slug]={slug=slug,top=top,icon=icon,names=arg}
    end
    tree("warriorarms",.32,"INV_Sword_27","武器","Arms","무기","Armes","Waffen","Оружие","Armas")
    tree("warriorfury",.10,"Ability_Warrior_BattleShout","狂怒","Fury","분노","Fureur","Furor","Неистовство","Furia")
    tree("warriorprotection",.09,"Ability_Warrior_DefensiveStance","防护","Protection","방어","Schutz","Защита","Protección")
    tree("druidbalance",.11,"Spell_Nature_Lightning","平衡","Balance","조화","Equilibre","Gleichgewicht","Баланс","Equilibrio","Équilibre")
    tree("druidferalcombat",.18,"Ability_Physical_Taunt","野性战斗","Feral Combat","야성","Combat farouche","Wilder Kampf","Сила зверя","Combate Feral")
    tree("druidrestoration",.20,"Spell_Nature_HealingTouch","恢复","Restoration","회복","Restauration","Wiederherstellung","Исцеление","Restauración","복원")
    tree("hunterbeastmastery",.08,"Ability_Hunter_BeastTaming","野兽控制","Beast Mastery","야수","Maîtrise des bêtes","Tierherrschaft","Чувство зверя","Maestría en Bestias","야수 숙련","Повелитель зверей","Maestría de Bestias","野兽掌握")
    tree("huntermarksmanship",.11,"Ability_Marksmanship","射击","Marksmanship","사격","Précision","Treffsicherheit","Стрельба","Puntería")
    tree("huntersurvival",.12,"Ability_Hunter_SwiftStrike","生存","Survival","생존","Survie","Überleben","Выживание","Supervivencia")
    tree("magearcane",.12,"Spell_Nature_WispSplode","奥术","Arcane","비전","Arcanes","Arkan","Тайная магия","Arcano")
    tree("magefire",.18,"Spell_Fire_Fire","火焰","Fire","화염","Feu","Feuer","Огонь","Fuego")
    tree("magefrost",.07,"Spell_Frost_FreezingBreath","冰霜","Frost","냉기","Givre","Лед","Escarcha")
    tree("paladincombat",.16,"Spell_Holy_AuraOfLight","惩戒","Retribution","징벌","Vindicte","Vergeltung","Воздаяние","Retribucion")
    tree("paladinholy",.07,"Spell_Holy_HolyBolt","神圣","Holy","신성","Sacré","Heilig","Свет","Sagrado")
    tree("paladinprotection",.10,"Spell_Holy_DevotionAura","防护","Protection","방어","Schutz","Защита","Protección")
    tree("priestdiscipline",.12,"Spell_Holy_WordFortitude","戒律","Discipline","수양","Disziplin","Послушание","Disciplina")
    tree("priestholy",.12,"Spell_Holy_LayOnHands","神圣","Holy","신성","Sacré","Heilig","Свет","Sagrado")
    tree("priestshadow",.11,"Spell_Shadow_Possession","暗影","Shadow","Shadow Magic","암흑","Magie de l'ombre","Schattenmagie","暗影魔法","Темная магия","Magia de las Sombras","Ombre","Schatten","Тьма","Sombras")
    tree("rogueassassination",.12,"Ability_Rogue_Garrote","刺杀","Assassination","암살","Assassinat","Meucheln","Ликвидация","Asesinato")
    tree("roguecombat",.08,"INV_Weapon_ShortBlade_14","战斗","Combat","전투","Kampf","Бой","Combate")
    tree("roguesubtlety",.10,"Ability_Ambush","敏锐","Subtlety","잠행","Finesse","Täuschung","Скрытность","Sutileza")
    tree("shamanelementalcombat",.21,"Spell_Fire_Volcano","元素","Elemental","Elemental Combat","정기","Combat élémentaire","Elementarkampf","元素战斗","Стихии","Combate Elemental","Élémentaire","Elementar")
    tree("shamanenhancement",.14,"Spell_Nature_UnyeildingStamina","增强","Enhancement","고양","Amélioration","Verstärkung","Совершенствование","Mejora","Verstärker")
    tree("shamanrestoration",.15,"Spell_Nature_HealingWaveGreater","恢复","Restoration","회복","Restauration","Wiederherstellung","Исцеление","Restauración","복원")
    tree("warlockcurses",.13,"Spell_Shadow_UnsummonBuilding","痛苦","Affliction","고통","Gebrechen","Колдовство","Aflicción")
    tree("warlockdestruction",.11,"Spell_Fire_Incinerate","毁灭","Destruction","파괴","Zerstörung","Разрушение","Destrucción")
    tree("warlocksummoning",.16,"Spell_Shadow_CurseOfTounges","恶魔学识","Demonology","악마","Démonologie","Dämonologie","Демонология","Demonología")
end

local function skillTreeNames()
    local names={}
    local _,class=UnitClass("player")
    local prefix=string.lower(class or "")
    for slug,tree in pairs(skillTrees) do
        if prefix~="" and string.sub(slug,1,string.len(prefix))==prefix then
            for _,name in ipairs(tree.names) do names[name]=tree end
        end
    end
    if GetNumTalentTabs and GetTalentTabInfo then
        for i=1,(GetNumTalentTabs() or 0) do
            local title,_,_,file=GetTalentTabInfo(i)
            local tree=file and skillTrees[string.lower(file)]
            if title and tree then names[title]=tree end
        end
    end
    return names
end

-- SkillLine uses Eviscerate for both Arms and Assassination. Other
-- spellbook entries can point at another line's icon (Survival / Fire).
local skillIconOwners={ability_rogue_eviscerate=false}
for _,art in pairs(skillLines) do skillIconOwners[string.lower(art.icon)]=art end
for _,art in pairs(skillTrees) do skillIconOwners[string.lower(art.icon)]=art end
local function usableSkillIcon(path,art)
    if not path or path=="" then return false end
    local file=string.lower(string.gsub(path,"^.*[\\/]",""))
    file=string.gsub(file,"%.blp$","")
    if file=="temp" or file=="inv_misc_questionmark" or file=="inv_misc_book_09" then return false end
    local owner=skillIconOwners[file]
    return not art or owner==nil or owner==art
end

-- Spellbook positions are valid until SPELLS_CHANGED. Resolve textures only
-- for visible skills and the first three related abilities on each tab.
local function spellIcon(spells,name)
    local path=spells[name]
    if type(path)=="number" then
        path=GetSpellTexture(path,BOOKTYPE_SPELL)
        spells[name]=path
    end
    return path
end

local function skillArt(image,name,spells,trees,group,maximum)
    local category=skillGroups[group]
    local art=skillLines[name]
    if name=="铭文" and category==7 then art=skillLines.Glyphs end
    -- Survival shares a name with camping. Some clients also call both
    -- Protection and Defense by the same name. Use the actual row's group.
    local tree=trees[name]
    if not tree and (name=="武器" or name=="Arms") then tree=skillTrees.warriorarms end
    if tree and art and (category==6 or category==9 or (maximum and maximum>1)) then tree=nil end
    art=tree or art
    local path
    if art and art.scene==18 then
        path=spellIcon(spells,name) or (name=="生存技能" and spellIcon(spells,"生存"))
    elseif not art or not (art.kind or art.badge or art.scene==19) then
        path=spells.tabs[name] or spellIcon(spells,name)
    end
    if usableSkillIcon(path,art) and bindScene(image,path) then
        crop(image,"icon",4/64,60/64,4/64,60/64)
    elseif art and art.badge and atlas(image,"sym.tga") then
        local badge=art.badge
        local x,y=math.mod(badge,8)*64,math.floor(badge/8)*64
        crop(image,badge,(x+4)/512,(x+60)/512,(y+4)/256,(y+60)/256)
    else
        bindScene(image,"Interface\\Icons\\"..(art and art.icon or "INV_Misc_Book_09"))
        crop(image,"icon",4/64,60/64,4/64,60/64)
    end
    return art and art.kind,art and art.scene,tree
end

local function skillBanner(parent)
    local paint,base=banner(parent,216,"skl")
    local illustration=parent:CreateTexture(nil,"BACKGROUND")
    illustration:SetAllPoints(base)
    illustration:Hide()
    base:SetDrawLayer("BORDER")
    base:SetGradientAlpha("HORIZONTAL",.035,.047,.063,.98,.035,.047,.063,.04)
    local fade=wash(parent,"BORDER","VERTICAL",.115,.11,.11,1,.115,.11,.11,0)
    place(fade,"BOTTOM",base,"BOTTOM",0,0,216,25)
    fade:Hide()
    local bound
    return function(scene,tree)
        local slug=tree and tree.slug
        local row=scene=="cooking" and 1 or slug=="warriorarms" and 2
        if slug and not row then
            if bound==slug and parent.dfScene==illustration and illustration:IsShown() then return end
            if bound~=slug then
                local path=TEX.."talents\\dfbg_"..slug..".blp"
                bound=bindScene(illustration,path) and slug
            end
            if bound then
                parent.dfScene:Hide()
                crop(illustration,slug,.03,.97,tree.top,tree.top+.30)
                parent.dfScene=illustration
                base:Show()
                fade:Show()
                illustration:Show()
                return
            end
        end
        fade:Hide()
        if row then paint(nil,row) else paint(scene or 23) end
    end
end

local function skillAnalysis(child)
    local layer=CreateFrame("Frame",nil,child)
    place(layer,"TOP",child,"TOP",0,0,192)
    layer:SetPoint("BOTTOM",child,"BOTTOM",0,0)
    local heading=section(layer,163)
    local fields={}
    local function field(index,x,y,width,align,color)
        local fs=caption(layer,x,y,width,index=="progressLabel" and detailSize or rowSize,color or colors.name,align)
        fields[index]=fs
        return fs
    end
    field("effectiveLabel",0,80,116)
    field("effective",118,80,74,"RIGHT",{.68,1,.72})
    field("limitLabel",0,131,110)
    field("limit",110,131,82,"RIGHT",positive)
    local grid=CreateFrame("Frame",nil,layer)
    grid:SetAllPoints(layer)
    local sameLabel=caption(grid,0,199,110,rowSize,colors.name)
    sameLabel:SetText(cn and "同级怪物" or "Same level")
    local same=caption(grid,110,199,82,rowSize,T.white,"RIGHT")
    local higherLabel=caption(grid,0,222,110,rowSize,colors.name)
    local higher=caption(grid,110,222,82,rowSize,T.white,"RIGHT")
    local note=caption(grid,0,249,192,rowSize,colors.muted)
    note:SetHeight(0)
    note:SetJustifyV("TOP")
    spaceDescription(note)
    local progress=field("progress",102,80,90,"RIGHT",paleGold)
    local progressLabel=field("progressLabel",0,80,102)
    progressLabel:SetText(cn and "熟练度" or "Proficiency")
    local help=DFUI.tools.HelpButton(grid)
    help:SetPoint("RIGHT",heading.dfArt,"RIGHT",-10,0)
    child.dfAnalysis={help=help,grid=grid,heading=heading,same=same,higher=higher,higherLabel=higherLabel,note=note,fields=fields}
    return function(kind,value,maximum,modifier,purchase)
        if purchase or not value or not maximum or maximum<=1 then help:SetHelp() layer:Hide() return 135 end
        layer:Show()
        local effective=value+(modifier or 0)
        local defense=kind=="defense"
        fields.effectiveLabel:SetText(defense and (cn and "总防御" or "Total defense")
            or kind and (cn and "武器技能" or "Weapon skill") or (cn and "当前等级" or "Current rank"))
        fields.effective:SetText(effective)
        fields.effective:SetTextColor(unpack((modifier or 0)>0 and {.68,1,.72} or T.white))
        local trained=value>=maximum
        fields.limitLabel:SetText(trained and (cn and "练习进度" or "Training") or (cn and "距上限还差" or "To skill cap"))
        fields.limit:SetText(trained and (cn and "已练满" or "Max")
            or string.format(cn and "%d 点" or "%d",maximum-value))
        if not kind and (modifier or 0)==0 then
            fields.effectiveLabel:Hide()
            fields.effective:Hide()
            progress:Show()
            progressLabel:Show()
            progress:SetText(percent(value,maximum))
        else
            fields.effectiveLabel:Show()
            fields.effective:Show()
            progress:Hide()
            progressLabel:Hide()
        end
        local a,b
        if kind=="melee" then a,b=DFUI.Equipment:MeleeHitNeeded(effective) end
        if defense then
            local level=UnitLevel("player")
            a=DFUI.Equipment:DefenseCrit(effective,level)
            b=DFUI.Equipment:DefenseCrit(effective,level+3)
            local need=math.max(0,(level+3)*5+125-effective)
            local summary=need==0 and (cn and "防御已达免暴要求。" or "Defense cap reached.")
                or string.format(cn and "对高三级敌人免暴还差 %d 点防御。" or "Need %d more defense vs +3.",need)
            note:SetText(summary)
            help:SetHelp(cn and "基础被暴击几率" or "Base crit taken",
                cn and "按当前总防御估算同级与高三级敌人的基础被暴击几率。正面普攻的实际暴击和碾压几率见角色属性。"
                or "Estimated from total defense against equal level and +3 enemies. See character stats for crit and crush risk.")
        elseif a then
            note:SetText(cn and "双持普攻另算" or "Dual-wield swings excluded")
            help:SetHelp(cn and "所需近战命中" or "Melee hit needed",
                cn and "这是使用该武器所需的总命中加成。双持普通攻击另算。"
                or "Total hit needed with this weapon. Dual-wield auto-attacks are excluded.")
        end
        if not a then
            help:SetHelp()
            grid:Hide()
            heading:SetText(defense and (cn and "防御说明" or "Defense") or (cn and "技能说明" or "Description"))
            return 204
        end
        grid:Show()
        heading:SetWidth(148)
        heading:ClearAllPoints()
        heading:SetPoint("CENTER",heading.dfArt,"CENTER",-10,1)
        heading:SetText(defense and (cn and "基础被暴击几率" or "Base crit taken") or (cn and "所需近战命中" or "Melee hit needed"))
        higherLabel:SetText(UnitLevel("player")==60 and (cn and "团本首领" or "Raid boss")
            or (cn and "高三级怪物" or "3 levels higher"))
        same:SetText(string.format(defense and "%.2f%%" or "%.1f%%",a))
        higher:SetText(string.format(defense and "%.2f%%" or "%.1f%%",b))
        local measured=math.max(note.GetStringHeight and note:GetStringHeight() or 0,note:GetHeight() or 0)
        return 249+(measured>0 and measured or 48)+12
    end
end

-- Per-selection content lives in the native scroll child, never over the wheel.
local function skillExtras(child)
    local learned=CreateFrame("Frame",nil,child)
    place(learned,"TOP",child,"TOP",0,-111,192,32)
    section(learned,0):SetText(cn and "技能说明" or "Description")
    local check=learned:CreateTexture(nil,"ARTWORK")
    check:SetTexture(recipe.."checkbox-check.tga")
    place(check,"LEFT",learned,"TOPLEFT",0,20,16,16)
    local related=CreateFrame("Frame",nil,child)
    section(related,0):SetText(cn and "相关技能" or "Related abilities")
    local rows={}
    for i=1,3 do
        local row=CreateFrame("Frame",nil,related)
        place(row,"TOPLEFT",related,"TOPLEFT",0,-35-(i-1)*31,188,30)
        row.image=icon(row,21,12,-15)
        row.label=caption(row,32,5,154,rowSize,colors.name)
        rows[i]=row
    end
    local hint=CreateFrame("Frame",nil,child)
    local rule=hint:CreateTexture(nil,"ARTWORK")
    rule:SetTexture(.78,.74,.65,.32)
    place(rule,"TOP",hint,"TOP",0,0,192,1)
    local fire=icon(hint,23,12,-25)
    caption(hint,32,6,156,rowSize,colors.tracked):SetText(cn and "烹饪条件" or "Cooking")
    local tip=caption(hint,32,24,156,subSize,colors.muted)
    tip:SetText(cn and "需营火或炉火" or "Requires a cooking fire.")
    child.dfRelated,child.dfCooking,child.dfLearned=related,hint,learned
    return function(single,entries,cooking,y,view)
        related:Hide()
        learned:Hide()
        hint:Hide()
        if single then
            learned:Show()
            local n=entries and table.getn(entries) or 0
            if n>0 then
                y=y+12
                place(related,"TOP",child,"TOP",0,-y,188,35+31*n)
                related:Show()
                for i,row in ipairs(rows) do
                    local entry=entries[i]
                    if entry then
                        bindScene(row.image,entry.path)
                        row.label:SetText(DFUI.TruncateToWidth(entry.name,154,row.label))
                        row:Show()
                    else row:Hide() end
                end
                y=y+related:GetHeight()+6
            end
        elseif cooking then
            if not tile(fire,15) then bindScene(fire,"Interface\\Icons\\Spell_Fire_Fire") end
            local top=math.max(y+6,view-55)
            place(hint,"TOP",child,"TOP",0,-top,188,50)
            hint:Show()
            y=top+52
        end
        return y
    end
end

-- A class skill can report rank 0 even when its spellbook tab contains
-- learned spells. Never treat a tab icon alone as evidence of training.
local function learnedSkill(value,maximum,entries)
    return maximum==1 and ((value or 0)>0 or (entries and table.getn(entries)>0))
end

local function paintSkill(bar,silver,purchase,selected,value,maximum,modifier,learned)
    local key=bar:GetName()
    local rank,name=getglobal(key.."SkillRank"),getglobal(key.."SkillName")
    local detail=bar==SkillDetailStatusBar
    local single=not purchase and maximum==1
    local ranked=not purchase and value and maximum and maximum>1
    bar:ShowProgress(not single and (not detail or ranked))
    bar:ShadeProgress(ranked and value or nil,maximum)
    if not purchase then
        local r,g,b=unpack(colors.blue)
        if silver then r,g,b=.46,.47,.48 end
        bar:SetStatusBarColor(r,g,b,single and 0 or 1)
        name:SetTextColor(unpack(detail and colors.title or selected and colors.selected or colors.name))
        rank:SetTextColor(unpack(single and (detail and colors.learned or selected and colors.learnedActive or colors.muted) or T.white))
        if single then
            rank:SetText(learned and (cn and "已学会" or "Learned") or "")
        end
        if detail and ranked then bar.dfFill:SetVertexColor(r,g,b) end
        if ranked then
            local extra=""
            if modifier and modifier~=0 then
                extra=string.format(modifier>0 and " |cffaaffbb+%d|r" or " |cffff796b%d|r",modifier)
            end
            local trained=value>maximum and tostring(value) or value.." / "..maximum
            rank:SetText(trained..extra)
        end
    end
    if not detail then
        bar:SelectRow(selected)
        place(name,"LEFT",bar,"LEFT",-125,0,119,18)
        if not purchase and maximum and maximum>1 and value and value>=maximum then bar.dfMax:Show()
        else bar.dfMax:Hide() end
    end
    name:SetJustifyH("LEFT")
    rank:SetJustifyH("CENTER")
    characterText(rank,detail and rowSize or subSize)
    rank:SetWidth(0)
    local width,x=bar:GetWidth()-2,0
    if not detail and bar.dfMax:IsShown() and rank:GetStringWidth()>width-29 then
        width,x=width-15,-7
    end
    if rank:GetStringWidth()>width then characterText(rank,math.max(9,subSize-1)) end
    if x~=0 and rank:GetStringWidth()>width then
        bar.dfMax:Hide()
        width,x=bar:GetWidth()-2,0
    end
    place(rank,"CENTER",bar,"CENTER",x,0,width,19)
end

DFUI:NewDefaults("Character", {
    enabled = {true},
    showItemRarity = {true, "checkbox", nil, nil, "面板美化", 1, "角色与观察显示装备品质边框", nil, nil},
})

DFUI:NewMod("Character", 5, function()
    DFUI.KeepPanelOrder(CharacterFrame)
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
    customBg.tabStyle = "character"
    -- Only resize the shell. Other pages still use the 1.12 frame dimensions.
    local _, class = UnitClass("player")
    local coords = DFUI_CLASS_ICON_COORDS[class]
    local compact
    if coords then
        customBg.portrait:SetTexture(TEX .. "ui\\UI-Classes-Circles.tga")
        customBg.portrait:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
        -- The large paper-doll portrait would be clipped by the top of the lists.
        compact=CreateFrame("Frame",nil,customBg)
        place(compact,"CENTER",customBg,"TOPLEFT",15,-11,36,36)
        local face=compact:CreateTexture(nil,"ARTWORK")
        face:SetTexture(TEX.."ui\\UI-Classes-Circles.tga")
        face:SetTexCoord(coords[1],coords[2],coords[3],coords[4])
        face:SetAllPoints(compact)
        DFUI.AddPortraitRing(face,compact,40)
        customBg.dfCompact=compact
    end
    local pageTitle=caption(customBg,0,0,112,T.title,T.gold,"CENTER")
    place(pageTitle,"CENTER",customBg,"TOP",0,-11)
    customBg.dfPageTitle=pageTitle
    local compactFonts=false
    local function sizeBackground(width, height)
        customBg:ClearAllPoints()
        customBg:SetPoint("TOPLEFT", CharacterFrame, "TOPLEFT", 12, -12)
        local dual=compact and (ReputationFrame:IsVisible() or SkillFrame:IsVisible())
        -- The shared tabs keep their original hit areas and selection colours.
        local useCompact=cn and dual and true or false
        if useCompact~=compactFonts then
            compactFonts=useCompact
            characterText(pageTitle,useCompact and T.section or T.title)
        end
        if coords then
            if dual then
                customBg.edges[1]:SetTexCoord(1/512,151/512,1/512,151/512)
                compact:Show()
            else
                customBg.edges[1]:SetTexCoord(1/512,151/512,153/512,303/512)
                compact:Hide()
            end
            if width and not dual then customBg.portrait:Show() else customBg.portrait:Hide() end
            CharacterFramePortrait:SetAlpha(width and 0 or 1)
        end
        if width then
            customBg:SetWidth(width)
            customBg:SetHeight(height)
            if not dual and PaperDollFrame:IsVisible() then
                -- Keep the native name (including titles) in the shared top beam.
                DFUI.StylePanelTitle(customBg,CharacterNameText,nil,{centerY=11})
                CharacterNameText:SetWidth(width-120)
                characterText(CharacterNameText,T.Character.normal,T.white)
                pageTitle:Hide()
            else
                place(CharacterNameText,"LEFT",customBg,"TOPLEFT",dual and 40 or 50,-11,width/2-105,19)
                CharacterNameText:SetJustifyH("LEFT")
                characterText(CharacterNameText,useCompact and rowSize or smallSize,ivory)
                pageTitle:Show()
            end
        else
            customBg:SetPoint("BOTTOMRIGHT", CharacterFrame, "BOTTOMRIGHT", -32, 75)
            pageTitle:Hide()
            CharacterNameText:SetWidth(0)
            DFUI.StylePanelTitle(customBg, CharacterNameText, nil, {leftInset=58})
            characterText(CharacterNameText,T.title)
        end
    end
    sizeBackground()
    characterText(CharacterLevelText,T.Character.level,T.gold)
    customBg:SetFrameLevel(CharacterFrame:GetFrameLevel() + 1)
    if compact then compact:SetFrameLevel(customBg:GetFrameLevel()+2) end
    customBg.Bg:SetDrawLayer("BACKGROUND", -1)

    DFUI.AttachPortrait(customBg, CharacterFramePortrait)

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(CharacterFrame) end, customBg)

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
            characterText(title,normalSize,T.gold)
            title:SetText(caption)
            title:SetPoint("CENTER",art,"CENTER",0,0)
            for i=1,5 do
                local key=column==1 and "PetStatFrame"..i or "Pet"..combat[i].."Frame"
                local stat=getglobal(key)
                if stat then
                    place(stat,"TOPLEFT",attributes,"TOPLEFT",x+6,-20-(i-1)*13,142,13)
                    if math.mod(i,2)==0 then stripe(stat,.27) end
                    local label=getglobal(key.."Label")
                    characterText(label,math.min(smallSize,T.dense),T.gold)
                    characterText(getglobal(key.."Value"),math.min(smallSize,T.dense))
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
        edge:SetTexture(professionAtlas)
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

    local resizeReputation=reputationPanel(customBg)
    local skillInset,skillDetailInset=dualInsets(customBg,SkillFrame,"Skill")
    local emptySkill=skillDetailInset:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    characterText(emptySkill,smallSize,T.gold)
    emptySkill:SetPoint("CENTER",skillDetailInset,"CENTER",0,0)
    emptySkill:SetText(GetLocale()=="zhCN" and "选择一项技能查看详情" or "Select a skill to view details")
    emptySkill:Hide()
    if SkillFrameCollapseAllButton and SkillFrameExpandButtonFrame then
        local text=SkillFrameCollapseAllButton.GetFontString and SkillFrameCollapseAllButton:GetFontString()
        -- Preserve the native expand-all action without consuming a separate row.
        characterText(text,subSize,colors.sub)
        local width=math.min(136,math.max(50,text and text:GetStringWidth()+22 or 50))
        SkillFrameExpandButtonFrame:SetFrameLevel(SkillFrame:GetFrameLevel()+1)
        SkillFrameCollapseAllButton:SetFrameLevel(SkillFrame:GetFrameLevel()+2)
        place(SkillFrameExpandButtonFrame,"RIGHT",customBg,"TOPRIGHT",-27,-11,width,19)
        place(SkillFrameCollapseAllButton,"TOPLEFT",SkillFrameExpandButtonFrame,"TOPLEFT",0,0,width,19)
        place(text,"LEFT",SkillFrameCollapseAllButton,"LEFT",19,0,width-19,18)
        local all=SkillFrameCollapseAllButton
        all.dfGlyph=all:CreateTexture(nil,"OVERLAY")
        place(all.dfGlyph,"LEFT",all,"LEFT",4,0,11,8)
        headerGlyph(all,all.isExpanded)
        local hover=all:CreateTexture(nil,"HIGHLIGHT")
        hover:SetTexture(.65,.82,1,.09)
        hover:SetAllPoints(all)
    end
    place(SkillListScrollFrame,"TOPLEFT",skillInset,"TOPLEFT",6,-5,278,372)
    if SkillDetailScrollFrame then SkillDetailScrollFrame:SetFrameLevel(SkillFrame:GetFrameLevel()+1) end
    place(SkillDetailScrollFrame,"TOPLEFT",skillDetailInset,"TOPLEFT",2,-1,216,378)
    place(SkillDetailCostText,"TOP",SkillDetailScrollChildFrame,"TOP",0,-90,188)
    characterText(SkillDetailCostText,detailSize,T.gold)
    characterText(SkillDetailDescriptionText,rowSize,colors.body)
    spaceDescription(SkillDetailDescriptionText)
    if SkillDetailDescriptionText then SkillDetailDescriptionText:SetWidth(192) end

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
        local mini=DFUI.CreateMinimalScrollbar(list,list,{
            slim=true,xOffset=13,width=15,scale=.8,topInset=5,botInset=5,gap=7,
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
    local honor=DFUI.CreateSubTab(customBg,"荣誉",72)
    local arena=DFUI.CreateSubTab(customBg,"竞技场",72)
    honor:SetHeight(32)
    arena:SetHeight(32)
    place(honor,"TOPLEFT",customBg,"TOPLEFT",55,-19)
    place(arena,"LEFT",honor,"RIGHT",3,0)
    -- All pages are mouse-enabled siblings of the metal frame. Keep the
    -- navigation and close button above both pages and their content.
    local navLevel=customBg:GetFrameLevel()+6
    honor:SetFrameLevel(navLevel)
    arena:SetFrameLevel(navLevel)
    closeButton:SetFrameLevel(navLevel)
    local function syncPage(index)
        local tab=customBg.Tabs[index]
        pageTitle:SetText(tab.fullLabel or tab.Text:GetText())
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
    -- Pick an initial detail on entry only. Do not override the user's selection
    -- during scrolling, folding or a server update, or change the watched faction.
    local function initialDetail(index)
        if index==3 and GetSelectedFaction and SetSelectedFaction and ReputationDetailFrame then
            local selected=GetSelectedFaction() or 0
            if selected>0 and selected<=GetNumFactions() then
                local name,_,_,_,_,_,_,_,header=GetFactionInfo(selected)
                -- A second click on the current faction deliberately closes its details.
                if name and not header then return end
            end
            local first
            for i=1,GetNumFactions() do
                local name,_,_,_,_,_,_,_,header,_,watched=GetFactionInfo(i)
                if name and not header then
                    first=first or i
                    if watched then first=i break end
                end
            end
            if first then
                SetSelectedFaction(first)
                ReputationDetailFrame:Show()
                ReputationFrame_Update()
            end
        elseif index==4 and SetSelectedSkill and GetSelectedSkill and (GetSelectedSkill() or 0)==0 then
            for i=1,GetNumSkillLines() do
                local name,header=GetSkillLineInfo(i)
                if name and name~="" and not header then
                    SetSelectedSkill(i)
                    SkillFrame.statusBarClickedID=i
                    SkillFrame.showSkillDetails=1
                    SkillFrame_UpdateSkills()
                    break
                end
            end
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
            initialDetail(index)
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
        if honor._dfSelState then return end
        PlaySound("igCharacterInfoTab")
        if ArenaFrame then ArenaFrame:Hide() end
        HonorFrame:Show()
        syncPage(5)
    end)
    arena:SetScript("OnClick",function()
        if arena._dfSelState then return end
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
        -- 收起属性栏时框宽 338，五个本服页面要一起放得下。
        local width=pet:IsShown() and 62 or 72
        for _,t in ipairs(self.Tabs) do t:SetLabel(t.fullLabel,width) end
        place(self.Tabs[3],"BOTTOMLEFT",pet:IsShown() and pet or self.Tabs[1],"BOTTOMRIGHT",3,0)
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

    if type(ReputationFrame_Update) == "function" then
        local _origRepUpdate = ReputationFrame_Update
        setglobal("ReputationFrame_Update", function(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            clampList(ReputationListScrollFrame,ReputationListScrollFrameScrollBar,GetNumFactions,
                NUM_FACTIONS_DISPLAYED,REPUTATIONFRAME_FACTIONHEIGHT)
            _origRepUpdate(a1, a2, a3, a4, a5, a6, a7, a8, a9)
            resizeReputation()
            syncRep()
        end)
    end

    local function styleSkill(bar)
        local key=bar:GetName()
        characterText(getglobal(key.."SkillName"),bar==SkillDetailStatusBar and normalSize or rowSize,colors.title)
        local rank=getglobal(key.."SkillRank")
        characterText(rank,detailSize,T.white)
        rank:SetDrawLayer("OVERLAY")
        local bg=getglobal(key.."Background")
        if bg then bg:Hide() end
    end
    -- The native border owns clicks and LockHighlight. Keep its full-row hit
    -- area but draw the selection below the text and the narrower progress bar.
    for i=1,(SKILLS_TO_DISPLAY or 12) do
        local key="SkillRankFrame"..i
        local bar=getglobal(key)
        local y=-15-(i-1)*31
        if bar then
            place(bar,"LEFT",SkillListScrollFrame,"TOPLEFT",159,y,111,14)
            styleSkill(bar)
            stripeRow(bar,-159,278,30,i)
            bar.dfIcon,bar.dfIconBorder=icon(bar,19,-142,-7)
            bar.dfMax=bar:CreateTexture(nil,"OVERLAY")
            bar.dfMax:SetTexture(recipe.."checkbox-check.tga")
            place(bar.dfMax,"RIGHT",bar,"RIGHT",-2,0,13,13)
            bar.dfMax:Hide()
            local border=getglobal(key.."Border")
            if border then
                place(border,"LEFT",bar,"LEFT",-159,0,278,30)
                border:SetHitRectInsets(0,0,0,0)
                border:SetAlpha(0)
            end
        end
        local header=getglobal("SkillTypeLabel"..i)
        if header then
            listHeader(header,header:GetFontString(),SkillListScrollFrame,y)
            headerGlyph(header,header.isExpanded)
        end
    end
    if SkillDetailStatusBar then
        styleSkill(SkillDetailStatusBar)
        styleProgress(SkillDetailStatusBar,true)
        SkillDetailStatusBar.dfIcon,SkillDetailStatusBar.dfIconBorder=icon(SkillDetailStatusBar,32,18,30)
        -- Left/right training arrows still anchor to this XML region.
        if SkillDetailStatusBarBorder then
            SkillDetailStatusBarBorder:SetAlpha(0)
            SkillDetailStatusBarBorder:ClearAllPoints()
            SkillDetailStatusBarBorder:SetAllPoints(SkillDetailStatusBar)
        end
    end
    -- Preserve the XML's CancelButton up/down/highlight and UNLEARN_SKILL handler.
    local unlearn=SkillDetailStatusBarUnlearnButton
    if unlearn then
        place(unlearn,"LEFT",SkillDetailStatusBar,"RIGHT",4,0,24,24)
        unlearn:SetHitRectInsets(2,2,2,2)
    end
    local detail,child=SkillDetailScrollFrame,SkillDetailScrollChildFrame
    local mini,lastSkill,lastName
    local function scrollDetail(offset)
        local view=detail:GetHeight()
        local range=math.max(0,child:GetHeight()-view)
        local value=math.max(0,math.min(range,offset))
        if child.dfAnalysis and detail:GetVerticalScroll()~=value then DFUI.tools.CloseHelp(child.dfAnalysis.help) end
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
            slim=true,scale=.7,width=12,xOffset=0,gap=5,
            onScrollDelta=function(d) scrollDetail((detail:GetVerticalScroll() or 0)+24*d) end,
            onScrollAbs=function(r) scrollDetail(r*(child:GetHeight()-detail:GetHeight())) end,
        })
        mini:Hide()
        detail:EnableMouseWheel(true)
        detail:SetScript("OnMouseWheel",function()
            scrollDetail((detail:GetVerticalScroll() or 0)-arg1*24)
        end)
    end
    local analyze=child and skillAnalysis(child)
    local category=child and caption(child,54,40,145,subSize,colors.sub)
    local paintScene=child and skillBanner(child)
    local extras=child and skillExtras(child)
    local spells,related,trees
    local function scanSpells()
        spells,related,trees={tabs={}},{},skillTreeNames()
        if not (GetNumSpellTabs and GetSpellTabInfo and GetSpellName and GetSpellTexture) then return end
        for tab=1,(GetNumSpellTabs() or 0) do
            local title,texture,offset,count=GetSpellTabInfo(tab)
            if title and texture then spells.tabs[title]=texture end
            if title and offset and count then
                local entries,seen={},{}
                related[title]=entries
                for i=offset+1,offset+count do
                    local name=GetSpellName(i,BOOKTYPE_SPELL)
                    if name and not spells[name] then spells[name]=i end
                    if name and name~=title and not seen[name] and table.getn(entries)<3 and spellIcon(spells,name) then
                        table.insert(entries,{name=name,path=spells[name]})
                        seen[name]=true
                    end
                end
            end
        end
    end
    customBg:RegisterEvent("SPELLS_CHANGED")
    HookScript(customBg,"OnEvent",function()
        if event=="SPELLS_CHANGED" then
            spells=nil
            if SkillFrame:IsVisible() then FixSkillBarColors() FixSkillDetail() end
        end
    end)
    function FixSkillDetail()
        if not mini then return end
        if not spells then scanSpells() end
        local selected=GetSelectedSkill and GetSelectedSkill()
        local name,header,value,temp,modifier,maximum,abandon,step,price
        if selected and selected>0 and selected<=GetNumSkillLines() then
            local _
            name,header,_,value,temp,modifier,maximum,abandon,step,price=GetSkillLineInfo(selected)
        end
        local bar=SkillDetailStatusBar
        local cost=SkillDetailCostText
        local desc=SkillDetailDescriptionText
        local height=0
        if name and name~="" and not header and bar and bar:IsShown() then
            emptySkill:Hide()
            child:Show()
            local purchase=(cost and cost:IsShown()) or step or price or (temp and temp>0)
            local kind,scene,tree=skillArt(bar.dfIcon,name,spells,trees,SkillFrame.dfGroup,maximum)
            local single=not purchase and learnedSkill(value,maximum,related[name])
            local cooking=scene=="cooking"
            paintScene(scene,tree)
            local width=purchase and 122 or abandon and 160 or 192
            place(bar,"TOP",child,"TOP",abandon and not purchase and -13 or 0,single and -82 or -106,width,17)
            paintSkill(bar,SkillFrame.dfSilver or kind=="defense",purchase,true,value,maximum,modifier,single)
            place(SkillDetailStatusBarSkillName,"TOPLEFT",child,"TOPLEFT",54,-13,145,32)
            if not purchase then
                SkillDetailStatusBarSkillName:SetText(DFUI.TruncateToWidth(name,145,SkillDetailStatusBarSkillName))
            end
            if single then
                place(SkillDetailStatusBarSkillRank,"LEFT",child,"TOPLEFT",33,-91,150,19)
                SkillDetailStatusBarSkillRank:SetJustifyH("LEFT")
            end
            place(bar.dfIcon,"CENTER",child,"TOPLEFT",28,-38,32,32)
            local group=SkillFrame.dfGroup or ""
            if kind=="melee" or kind=="ranged" then
                local typeName=kind=="melee" and (cn and "近战" or "Melee") or (cn and "远程" or "Ranged")
                group=group~="" and group.." · "..typeName or typeName
            end
            category:SetText(DFUI.TruncateToWidth(group,145,category))
            if unlearn then
                place(unlearn,"TOPRIGHT",child,"TOPRIGHT",-12,purchase and -15 or single and -79 or -103,24,24)
                if purchase and abandon then SkillDetailStatusBarSkillName:SetWidth(119) end
            end
            local y=analyze(kind,value,maximum,modifier,purchase)
            if single then y=152 end
            place(cost,"TOP",child,"TOP",0,-y,186)
            if cost and cost:IsShown() then y=y+textHeight(cost)+10 end
            place(desc,"TOP",child,"TOP",0,-y,192)
            if desc then
                desc:SetJustifyH("LEFT")
                -- SKILL_DESCRIPTION can leave a space for an empty skill type.
                local body=desc:GetText()
                if body and string.find(body,"^ +") then desc:SetText((string.gsub(body,"^ +",""))) end
            end
            height=y+textHeight(desc)+6
            height=extras(single,related[name],cooking and not purchase,height,detail:GetHeight())
        else
            emptySkill:Show()
            child.dfAnalysis.help:SetHelp()
            child:Hide()
            if cost then cost:Hide() end
        end
        local old=detail:GetVerticalScroll() or 0
        if selected~=lastSkill or name~=lastName then
            DFUI.tools.CloseHelp(child.dfAnalysis.help)
            old=0
        end
        lastSkill,lastName=selected,name
        child:SetWidth(detail:GetWidth())
        child:SetHeight(math.max(detail:GetHeight(),math.ceil(height)))
        detail:UpdateScrollChildRect()
        scrollDetail(old)
    end
    if detail then HookScript(detail,"OnSizeChanged",function()
        if SkillFrame:IsVisible() then FixSkillDetail() end
    end) end

    local function precedingGroup(index,first,prior)
        for i=index-1,first,-1 do
            local name,header=GetSkillLineInfo(i)
            if header then return name end
        end
        return prior
    end

    function FixSkillBarColors()  -- 赋值给前向声明的 local
        syncSkills()
        local all=SkillFrameCollapseAllButton
        if all and all.dfGlyph then headerGlyph(all,all.isExpanded) end
        local numLines=GetNumSkillLines and GetNumSkillLines() or 0
        local selected=GetSelectedSkill and GetSelectedSkill()
        local offset=SkillListScrollFrame and FauxScrollFrame_GetOffset and FauxScrollFrame_GetOffset(SkillListScrollFrame) or 0
        if not spells then scanSpells() end
        local last=math.min(numLines,offset+(SKILLS_TO_DISPLAY or 12))
        local silver,group
        SkillFrame.dfSilver,SkillFrame.dfGroup=nil,nil
        -- The native panel already scans all lines for the collapse button.
        -- Only style visible rows; the selection may be outside the viewport.
        local first=1
        if selected and selected>0 and selected<=offset then
            SkillFrame.dfGroup=precedingGroup(selected,1)
            first=selected
        end
        for idx=offset+1,last do
            local nm,header,_,rank,temp,modifier,maximum,_,step,cost=GetSkillLineInfo(idx)
            local i=idx-offset
            if header then
                group,silver=nm,GRAY_HEADERS[nm]
                local button=getglobal("SkillTypeLabel"..i)
                if button then headerGlyph(button,button.isExpanded) end
            else
                if i==1 and offset>0 then
                    group=precedingGroup(idx,first,SkillFrame.dfGroup)
                    silver=GRAY_HEADERS[group]
                end
                if idx==selected then SkillFrame.dfGroup=group end
                local bar=getglobal("SkillRankFrame"..i)
                if bar and bar:IsShown() then
                    local kind=skillArt(bar.dfIcon,nm,spells,trees,group,maximum)
                    if not step then
                        local label=getglobal(bar:GetName().."SkillName")
                        label:SetText(DFUI.TruncateToWidth(nm,119,label))
                    end
                    paintSkill(bar,silver or kind=="defense",step or cost or (temp and temp>0),
                        idx==selected,rank,maximum,modifier,learnedSkill(rank,maximum,related[nm]))
                end
            end
        end
        if selected and selected>last and selected<=numLines then
            SkillFrame.dfGroup=precedingGroup(selected,last+1,group)
        end
        SkillFrame.dfSilver=GRAY_HEADERS[SkillFrame.dfGroup]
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
