setfenv(1, DFUI:GetEnv())

local root=DFUI:GetInfoOrCons("tex").."panels\\"
local art=root.."df\\professions\\"
-- C60 artwork is separate from the continuous card background. Each sheet
-- contains five 244x126 illustrations and a spare cell for shared UI textures.
local sheet1,sheet2=art.."overview.tga",art.."overview2.tga"
local cards={Alchemy=0,Blacksmithing=1,Enchanting=2,Engineering=3,Herbalism=4,
    Leatherworking=5,Mining=6,Skinning=7,Tailoring=8,Jewelcrafting=9}
local secondary={"Cooking","Fishing","First Aid","Survival"}
local supported={}
for _,key in ipairs(secondary) do supported[key]=true end
for key in pairs(cards) do supported[key]=true end
local labels={
    zhCN={"专业","专业技能","次要专业","主专业","尚未学习","烹饪","钓鱼","急救","生存技能","熟练度未知"},
    zhTW={"專業","專業技能","次要專業","主專業","尚未學習","烹飪","釣魚","急救","生存技能","熟練度未知"},
    enUS={"Professions","Professions","Secondary skills","Primary profession","Not learned","Cooking","Fishing","First Aid","Survival","Rank unknown"},
    deDE={"Berufe","Berufe","Nebenberufe","Hauptberuf","Nicht erlernt","Kochkunst","Angeln","Erste Hilfe","Überlebenskunst","Rang unbekannt"},
    frFR={"Métiers","Métiers","Métiers secondaires","Métier principal","Non appris","Cuisine","Pêche","Secourisme","Survie","Rang inconnu"},
    esES={"Profesiones","Profesiones","Habilidades secundarias","Profesión principal","Sin aprender","Cocina","Pesca","Primeros auxilios","Supervivencia","Rango desconocido"},
    ruRU={"Профессии","Профессии","Вторичные навыки","Основная профессия","Не изучено","Кулинария","Рыбная ловля","Первая помощь","Выживание","Уровень неизвестен"},
    koKR={"전문 기술","전문 기술","보조 기술","주 전문 기술","배우지 않음","요리","낚시","응급치료","생존","숙련도 미확인"},
}
local L=labels[GetLocale()] or labels.enUS
DFUI.ProfessionEntryLabel=L[1]
local captions={
    zhCN={"总览","主要专业","学徒","熟练工","专家","大师","宗师","打开"},
    zhTW={"總覽","主要專業","學徒","熟練工","專家","大師","宗師","開啟"},
    enUS={"Overview","Primary professions","Apprentice","Journeyman","Expert","Artisan","Master"},
    frFR={"Aperçu","Métiers principaux","Apprenti","Compagnon","Expert","Artisan","Maître"},
    deDE={"Übersicht","Hauptberufe","Lehrling","Geselle","Experte","Fachmann","Meister"},
    esES={"Resumen","Profesiones principales","Aprendiz","Oficial","Experto","Artesano","Maestro"},
    ruRU={"Обзор","Основные профессии","Ученик","Подмастерье","Умелец","Мастер","Мастер"},
    koKR={"개요","주 전문 기술","초급","수습","숙련","전문","대가"},
}
local C=captions[GetLocale()] or captions.enUS
local gatherNames={
    zhCN={"草药学","采矿"},zhTW={"草藥學","採礦"},enUS={"Herbalism","Mining"},
    deDE={"Kräuterkunde","Bergbau"},frFR={"Herboristerie","Minage"},esES={"Herboristería","Minería"},
    ruRU={"Травничество","Горное дело"},koKR={"약초 채집","채광"},
}
local gather=gatherNames[GetLocale()] or gatherNames.enUS
local extra={["Basic Campfire"]="Cooking",["基础营火"]="Cooking",["基础篝火"]="Cooking",["基礎篝火"]="Cooking",
    ["Disenchant"]="Enchanting",["分解"]="Enchanting"}
local smelt={Fundiendo=true}
for line,name in pairs(DFUI.ProfessionSpells) do
    if DFUI.SkillLineNames[line]=="Mining" then smelt[name]=true end
end

local function passive(i,book,rank,name)
    if DFUI.ReadProfessionPassive then
        local ok,value=pcall(DFUI.ReadProfessionPassive,i,book,rank,name)
        -- A tooltip reader can be unavailable during login. Retry on the next spell refresh.
        return not ok or value
    end
    if IsSpellPassive then
        local ok,value=pcall(IsSpellPassive,i,book)
        if ok then return value and value~=0 end
    end
    return string.find(rank or "","Passive") or string.find(rank or "","被动")
end

function DFUI.IsActiveProfessionSpell(i,expected,expectedRank)
    if not i or not expected then return end
    local ok,name,rank=pcall(GetSpellName,i,BOOKTYPE_SPELL)
    return ok and name==expected and rank==expectedRank and not passive(i,BOOKTYPE_SPELL,rank,name)
end

local function collect()
    local primary,skills,actions,other={},{},{},{}
    local function add(key,name)
        if not skills[key] then
            skills[key]={key=key,name=name}
            if cards[key] then table.insert(primary,skills[key]) end
        end
        return skills[key]
    end
    -- Never expand the user's collapsed skill headers. A known spell can still open its panel.
    local foldedPrimary,foldedSecondary,group
    for i=1,GetNumSkillLines() do
        local name,header,isExpanded,rank,_,bonus,cap=GetSkillLineInfo(i)
        local key=DFUI.SkillLineNames[name]
        if header then
            group=DFUI.SkillGroups[name]
            -- Stock SkillFrame.lua uses 1 for expanded and nil for collapsed.
            if group==9 or name==SECONDARY_SKILLS or name==L[3] then
                group=9
                foldedSecondary=not isExpanded
            elseif name==TRADE_SKILLS or name==L[2] or name=="Professions" or name=="专业" or name=="專業" then
                foldedPrimary=not isExpanded
            end
        elseif supported[key] and group~=7 and (key~="Survival" or group==9 or (cap and cap>1)) then
            local entry=add(key,name)
            entry.rank,entry.bonus,entry.cap=rank,bonus,cap
        end
    end
    for tab=1,GetNumSpellTabs() or 0 do
        local _,_,offset,count=GetSpellTabInfo(tab)
        if offset and count then
            for i=offset+1,offset+count do
                local name,rank=GetSpellName(i,BOOKTYPE_SPELL)
                local tracking=DFUI.TrackingSpellIDs[name]
                local key=smelt[name] and "Mining" or DFUI.SkillLineNames[name]
                local aux=extra[name]
                if tracking==2383 then aux="Herbalism"
                elseif tracking==2580 then aux="Mining"
                elseif tracking==123 then aux="Fishing" end
                if (aux or supported[key]) and not passive(i,BOOKTYPE_SPELL,rank,name) then
                    local action={name=name,index=i,icon=GetSpellTexture(i,BOOKTYPE_SPELL),rank=rank}
                    if aux then other[aux]=action
                    else
                        if not skills[key] and (key~="Survival" or foldedSecondary) then
                            add(key,key=="Mining" and gather[2] or name)
                        end
                        if not actions[key] or smelt[name] then actions[key]=action end
                    end
                end
            end
        end
    end
    -- Tracking can be the only active spell when the profession header is folded.
    if foldedPrimary then
        if other.Herbalism then add("Herbalism",gather[1]) end
        if other.Mining then add("Mining",gather[2]) end
    end
    for key,entry in pairs(skills) do
        entry.action=actions[key] or other[key]
        entry.shortcut=other[key] or actions[key]
        if other[key] and actions[key] then entry.second=actions[key] end
    end
    return primary,skills,foldedPrimary,foldedSecondary
end

local function place(widget,parent,x,y,w,h)
    widget:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    widget:SetWidth(w)
    widget:SetHeight(h)
    return widget
end

local function label(parent,x,y,width,size,dark)
    local fs=place(parent:CreateFontString(nil,"OVERLAY"),parent,x,y,width,math.ceil(size/parent.bookScale)+6)
    fs:SetFont(DFUI.Typography.face,DFUI.Typography.PanelSize(size,parent.bookScale),"")
    fs:SetJustifyH("LEFT")
    if dark then fs:SetTextColor(.87,.81,.71) else fs:SetTextColor(1,.83,.28) end
    DFUI.Typography.Shadow(fs)
    return fs
end

local function makeButton(parent,x,y,size)
    local b=place(CreateFrame("Button",nil,parent),parent,x,y,size,size)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetAllPoints(b)
    b.icon:SetTexCoord(.07,.93,.07,.93)
    local edge=b:CreateTexture(nil,"OVERLAY")
    edge:SetTexture(sheet2)
    edge:SetTexCoord(264/512,384/512,338/512,458/512)
    local rim=size>=50 and 6 or 4
    edge:SetWidth(size+2*rim)
    edge:SetHeight(size+2*rim)
    b.rim=edge
    edge:SetPoint("CENTER",b,"CENTER",0,0)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    b:RegisterForDrag("LeftButton")
    local function valid()
        local a=b.action
        if a and b:IsVisible() then
            if DFUI.IsActiveProfessionSpell(a.index,a.name,a.rank) then return a.index end
            DFUI.tools.ShowPanelTip(b,"ANCHOR_RIGHT","无法确认专业技能","请重新选择当前技能。")
        end
    end
    b:SetScript("OnClick",function()
        local index=valid()
        if index then CastSpell(index,BOOKTYPE_SPELL) end
    end)
    b:SetScript("OnDragStart",function()
        local index=valid()
        if index then PickupSpell(index,BOOKTYPE_SPELL) end
    end)
    b:SetScript("OnEnter",function()
        local index=valid()
        if index then
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetSpell(index,BOOKTYPE_SPELL)
            GameTooltip:Show()
        end
    end)
    local function leave() if GameTooltip:IsOwned(b) then GameTooltip:Hide() end end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    DFUI.GuardPanelPress(b,function() return valid(),b.action and b.action.name,b.action and b.action.rank end)
    return b
end

local function makeRow(page,i)
    local main=i<=2
    local x=26+math.mod(i-1,2)*463
    local y=main and 94 or (i<=4 and 384 or 510)
    local row=place(CreateFrame("Frame",nil,page),page,x,y,449,main and 232 or 114)
    row.bookScale=page.bookScale
    row.primary=main
    row.bg=row:CreateTexture(nil,"BACKGROUND")
    row.bg:SetAllPoints(row)
    if main then
        row.bg:SetTexture(sheet1)
        row.bg:SetTexCoord(260/512,508/512,338/512,492/512)
        row.illustration=place(row:CreateTexture(nil,"BORDER"),row,193,15,244,126)
    else
        local top=2+(i-3)*128
        row.bg:SetTexture(art.."overview-secondary.tga")
        row.bg:SetTexCoord(2/512,452/512,top/512,(top+114)/512)
    end
    row.main=makeButton(row,main and 32 or 24,32,main and 66 or 50)
    local left=main and 118 or 92
    row.name=label(row,left,main and 29 or 25,main and 298 or 215,main and 23 or 17,not main)
    row.note=label(row,left,main and 68 or 58,main and 298 or 215,15,true)
    row.small=makeButton(row,main and 36 or 379,main and 176 or 39,main and 38 or 34)
    if main then
        row.second=makeButton(row,242,176,38)
        row.small:SetHitRectInsets(-3,-149,-4,-4)
        row.second:SetHitRectInsets(-3,-149,-4,-4)
        row.small.caption=label(row,87,183,146,14)
        row.second.caption=label(row,294,183,137,14)
    end
    local bar=page.createRankBar(row,DFUI.Typography.PanelSize(13,page.bookScale),main and 394 or 208)
    bar:SetPoint("TOPLEFT",row,"TOPLEFT",main and 27 or 90,main and -123 or -60)
    row.bar,row.fill,row.value=bar,bar.fill,bar.value
    return row
end

local function bind(btn,action,caption)
    if GameTooltip:IsOwned(btn) and (not action or not btn.action or action.name~=btn.action.name) then
        GameTooltip:Hide()
    end
    btn.action=action
    if action then
        btn.icon:SetTexture(action.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        btn:Show()
        if btn.caption then
            btn.caption:SetText(DFUI.TruncateToWidth(caption or action.name,136,btn.caption))
            btn.caption:Show()
        end
    else
        btn:Hide()
        if btn.caption then btn.caption:Hide() end
    end
end

local function render(row,entry,key,name,collapsed)
    local main=row.primary
    if main then
        local card=cards[key] or 9
        local slot=math.mod(card,5)
        local x,y=6+math.mod(slot,2)*256,6+math.floor(slot/2)*166
        row.illustration:SetTexture(card<5 and sheet1 or sheet2)
        row.illustration:SetTexCoord(x/512,(x+244)/512,y/512,(y+126)/512)
        if entry then row.illustration:Show() else row.illustration:Hide() end
    end
    row.name:SetText(DFUI.TruncateToWidth(name,main and 298 or 215,row.name))
    local action=entry and entry.action
    if GameTooltip:IsOwned(row.main) and (not action or not row.main.action or action.name~=row.main.action.name) then GameTooltip:Hide() end
    row.main.action=action
    row.main.icon:SetTexture("Interface\\Icons\\"..(DFUI.SkillLineIcons[key] or "INV_Misc_QuestionMark"))
    row.main.icon:SetAlpha(entry and 1 or .55)
    row.main.rim:SetAlpha(entry and 1 or .65)
    row.main:EnableMouse(action~=nil)
    local shortcut=entry and entry.shortcut
    local caption
    if main and shortcut and shortcut.name==name and C[8] and key~="Skinning" and key~="Herbalism" then
        caption=C[8]..name
    end
    bind(row.small,shortcut,caption)
    if main then bind(row.second,entry and entry.second) end
    if entry and entry.rank and entry.cap and entry.cap>0 then
        local tier=math.ceil(entry.cap/75)
        if main and tier>=1 and tier<=5 and math.mod(entry.cap,75)==0 then
            row.note:SetText(C[tier+2])
            row.note:Show()
        else row.note:Hide() end
        local bonus=entry.bonus or 0
        local caption=entry.rank..(bonus~=0 and string.format(" (%+d)",bonus) or "").." / "..entry.cap
        row.bar:Update(key,entry.rank,entry.cap,caption)
    else
        row.bar:Reset()
        row.note:SetText((entry or collapsed) and L[10] or L[5])
        row.note:Show()
    end
end

function DFUI.CreateProfessionOverview(panel,createRankBar)
    local page=CreateFrame("Frame",nil,panel)
    page.bookScale=panel:GetScale()
    page:SetAllPoints(panel)
    page:SetFrameLevel(panel:GetFrameLevel()+2)
    page.tabLabel,page.heading=C[1],L[2]
    page:Hide()
    page.rows={}
    page.createRankBar=createRankBar
    page:SetScript("OnHide",function()
        for _,row in ipairs(page.rows) do row.bar:Reset() end
    end)
    local function section(text,y)
        local heading=label(page,312,y,340,18)
        heading:SetText(text)
        heading:SetJustifyH("CENTER")
        -- Both rules clear the return button vertically, including at its full width.
        local width=230
        for _,x in ipairs({307-width,657}) do
            local rule=place(page:CreateTexture(nil,"ARTWORK"),page,x,y+14,width,1)
            rule:SetTexture(.82,.61,.28,.65)
        end
    end
    section(C[2],52)
    section(L[3],341)
    function page:Refresh()
        local primary,skills,foldedPrimary,foldedSecondary=collect()
        for i=1,6 do
            local row=self.rows[i]
            if not row then row=makeRow(self,i); self.rows[i]=row end
            local entry,key
            if i<=2 then
                entry=primary[i]
                key=entry and entry.key
            else
                key=secondary[i-2]
                entry=skills[key]
            end
            local name=entry and entry.name or (i<=2 and L[4].." "..i or L[i+3])
            local folded=(i<=2 and foldedPrimary) or (i>2 and foldedSecondary)
            render(row,entry,key,name,folded)
        end
    end
    return page
end
