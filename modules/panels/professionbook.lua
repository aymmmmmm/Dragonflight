setfenv(1, DFUI:GetEnv())

local root=DFUI:GetInfoOrCons("tex").."panels\\"
local art=root.."df\\professions\\"
local sheet2=art.."overview2.tga"
local atlas=art.."professionsbook.blp"
local primaryKeys={Alchemy=true,Blacksmithing=true,Enchanting=true,Engineering=true,Herbalism=true,
    Leatherworking=true,Mining=true,Skinning=true,Tailoring=true,Jewelcrafting=true}
local secondary={"Cooking","Fishing","First Aid","Survival"}
local descriptions={
    zhCN={"制作食物","使用鱼竿钓鱼","制作绷带","学习野外生存技巧"},
    zhTW={"製作食物","使用釣竿釣魚","製作繃帶","學習野外生存技巧"},
    enUS={"Prepare food","Catch fish","Make bandages","Learn wilderness skills"},
    deDE={"Essen zubereiten","Fische fangen","Verbände herstellen","In der Wildnis überleben"},
    frFR={"Préparer des repas","Pêcher du poisson","Créer des bandages","Survivre en pleine nature"},
    esES={"Preparar comida","Pescar con caña","Fabricar vendas","Sobrevivir en la naturaleza"},
    ruRU={"Приготовление пищи","Ловля рыбы","Создание бинтов","Выживание в дикой природе"},
    koKR={"음식 만들기","물고기 낚기","붕대 만들기","야외 생존 기술 배우기"},
}
local notes=descriptions[GetLocale()] or descriptions.enUS
local supported={}
for _,key in ipairs(secondary) do supported[key]=true end
for key in pairs(primaryKeys) do supported[key]=true end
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
            if primaryKeys[key] then table.insert(primary,skills[key]) end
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

-- ink 是羊皮纸底上的角色，缺少书页贴图时底色较深，改用 role。
local function label(parent,x,y,width,role,ink,size)
    local style=DFUI.Typography
    if ink and not parent.fallback then role=ink end
    local fs=place(parent:CreateFontString(nil,"OVERLAY"),parent,x,y,width,
        math.ceil((size or style.style[role].size)/parent.bookScale)+6)
    fs:SetJustifyH("LEFT")
    return style.Apply(fs,role,nil,parent.bookScale,size)
end

local function makeButton(parent,x,y,size)
    local b=place(CreateFrame("Button",nil,parent),parent,x,y,size,size)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetAllPoints(b)
    -- ProfessionButtonTemplate displays the complete icon, including its own bevel.
    if parent.fallback or size>=50 then
        b.icon:SetTexCoord(.07,.93,.07,.93)
        local edge=b:CreateTexture(nil,"OVERLAY")
        if parent.fallback then
            edge:SetTexture(sheet2)
            edge:SetTexCoord(264/512,384/512,338/512,458/512)
            local rim=size>=50 and 6 or 4
            edge:SetWidth(size+2*rim)
            edge:SetHeight(size+2*rim)
        else
            edge:SetTexture(atlas)
            edge:SetTexCoord(111/256,185/256,19/128,93/128)
            edge:SetWidth(70)
            edge:SetHeight(70)
        end
        b.rim=edge
        edge:SetPoint("CENTER",b,"CENTER",0,0)
    else
        -- 旧端快捷与副业图标自带的边缘样式不一，沿用专业材料格的中性金属框。
        DFUI.ItemArt.Icon(b.icon)
        b.rim=b:CreateTexture(nil,"OVERLAY")
        DFUI.ItemArt.Border(b.rim,1)
        DFUI.ItemArt.FitBorder(b.rim,b,size)
    end
    -- 旧端的圆形高亮仍带方形内沿。只调圆章自身的色调，沿用头像遮罩。
    if parent.primary and not parent.fallback and size>=50 then
        -- 复用角色头像的透明金环，独立于旧端头像的去色和颜色调制。
        local ring=b:CreateTexture(nil,"OVERLAY")
        ring:SetTexture(DFUI:GetInfoOrCons("tex").."unitframes\\df_portrait_ring.tga")
        ring:SetAllPoints(b)
        ring:SetBlendMode("ADD")
        ring:SetAlpha(.85)
        ring:Hide()
        b.hoverRing=ring
        function b:TintStamp(hover)
            self.stampHovered=hover
            if hover then ring:Show() else ring:Hide() end
            if hover then self.icon:SetVertexColor(1,.84,.59)
            else self.icon:SetVertexColor(.85,.65,.46) end
        end
    else
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    end
    b:RegisterForDrag("LeftButton")
    local function valid()
        local a=b.action
        if a and b:IsVisible() then
            if DFUI.IsActiveProfessionSpell(a.index,a.name,a.rank) then return a.index end
            DFUI.tools.ShowPanelTip(b,"ANCHOR_RIGHT",DFUI.L("无法确认专业技能"),DFUI.L("请重新选择当前技能。"))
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
            if b.TintStamp then b:TintStamp(true) end
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            GameTooltip:SetSpell(index,BOOKTYPE_SPELL)
            GameTooltip:Show()
        end
    end)
    local function leave()
        if b.stampHovered then b:TintStamp(false) end
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    DFUI.GuardPanelPress(b,function() return valid(),b.action and b.action.name,b.action and b.action.rank end)
    return b
end

-- Keep the 10.1 spine and primary panels continuous across the four secondary rows.
local warned
local function paper(page)
    -- 1.12 热重载可能看不到进程启动后新增的文件。整套验证后才切换 UV。
    -- 与技能页使用同一个工厂内框和 ARTWORK 层，四角的 OVERLAY 始终在纸张前面。
    local function sheet(x,y,w,h)
        local host=page.paperInset or page
        local part=host:CreateTexture(nil,page.paperInset and "ARTWORK" or "BACKGROUND")
        if page.paperInset then part:SetDrawLayer("ARTWORK",2) end
        table.insert(page.paperParts,part)
        return place(part,page,x,y,w,h)
    end
    local probe=page:CreateTexture(nil,"BACKGROUND")
    probe:Hide()
    for _,file in ipairs({"professions-book-left.blp","professions-book-right.blp",
        "professionsbook.blp","professions-progress-fill.blp"}) do
        probe:SetTexture(nil)
        if not DFUI.TrySetTexture(probe,art..file) then
            page.fallback=true
            if not warned and DEFAULT_CHAT_FRAME then
                warned=true
                DEFAULT_CHAT_FRAME:AddMessage("DFUI 专业书页未加载 "..file.."，已使用备用外观。请完全退出游戏后重启客户端。")
            end
            sheet(7,27,484,483):SetTexture(root.."spellbook_retail_page1.tga")
            sheet(491,27,42,483):SetTexture(root.."spellbook_retail_page2.tga")
            return
        end
    end
    probe:SetTexture(nil)
    -- 左图前 68 像素含书脊和绿书签，单独连续采样。仅中间的副业纸纹重复。
    -- 两片均为 512 高，底部 18 行透明。右片有效宽度为 21 / 32。
    local left=art.."professions-book-left.blp"
    local right=art.."professions-book-right.blp"
    local function piece(path,x,y,w,h,u,v,top,bottom)
        local t=sheet(x,y,w,h)
        t:SetTexture(path)
        t:SetTexCoord(u,v,top/512,bottom/512)
    end
    local split=68/512
    piece(left,7,27,64,424,0,split,0,459)
    piece(right,500,27,20,424,0,21/32,0,459)
    local function strip(y,h,top,bottom)
        piece(left,71,y,429,h,split,1,top,bottom)
    end
    strip(27,216,0,235)
    strip(243,52,235,311)
    strip(295,52,311,387)
    -- 10.1 已移除急救。旧版书页底行保留血滴图案，横向一次采样，避免跨列拼接。
    local firstAid=art.."book-firstaid-source.blp"
    if DFUI.TrySetTexture(probe,firstAid) then
        piece(firstAid,71,347,429,52,split,1,405,459)
    else
        -- 热重载未识别新文件时，保留完整行与边线。
        strip(347,52,311,387)
    end
    probe:SetTexture(nil)
    strip(399,52,387,459)
    -- 与法术书共用 inset，底边在 24 + 473 - 3 = 494 处开始。
    piece(left,7,451,493,43,0,1,459,494)
    piece(right,500,451,20,43,0,21/32,459,494)
end

local function makeRow(page,i)
    local main=i<=2
    local y=main and (64+(i-1)*86) or (243+(i-3)*52)
    local row=place(CreateFrame("Frame",nil,page),page,74,y,424,main and 80 or 50)
    row.bookScale=page.bookScale
    row.primary=main
    row.fallback=page.fallback
    if row.fallback then
        local bg=row:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(row)
        if main then
            bg:SetTexture(art.."overview.tga")
            bg:SetTexCoord(260/512,508/512,338/512,492/512)
        else
            local top=2+(i-3)*128
            bg:SetTexture(art.."overview-secondary.tga")
            bg:SetTexCoord(2/512,452/512,top/512,(top+114)/512)
        end
    end
    row.main=makeButton(row,main and 7 or 14,main and 7 or 10,main and 68 or 32)
    if main and not row.fallback then
        row.main.icon:SetBlendMode("BLEND")
    end
    row.name=label(row,main and 98 or 62,main and 0 or 3,main and 175 or 168,"groupTitle",not main and "inkSection")
    row.note=label(row,main and 98 or 235,main and 40 or 16,main and 144 or 145,"note",not main and "inkState",DFUI.Typography.dense)
    if main then
        -- PrimaryProfessionTemplate stacks both actions in one right-hand column.
        local function actionButton(y)
            local btn=makeButton(row,278,y,38)
            btn:SetHitRectInsets(0,-104,0,0)
            btn.caption=label(row,321,y+3,98,"rowMain",nil,DFUI.Typography.dense)
            btn.nameFrame=place(row:CreateTexture(nil,"BORDER"),row,317,y,103,39)
            if not row.fallback then btn.nameFrame:SetTexture(atlas) end
            btn.nameFrame:SetTexCoord(1/256,109/256,19/128,60/128)
            btn.nameFrame:SetAlpha(.8)
            return btn
        end
        row.second=actionButton(2)
        row.small=actionButton(41)
    else
        row.small=makeButton(row,378,10,32)
        row.description=label(row,62,26,171,"note","inkBody",DFUI.Typography.dense)
        row.description:SetText(DFUI.TruncateToWidth(notes[i-2],171,row.description))
        row.note:SetJustifyH("RIGHT")
    end
    local bar=page.createRankBar(row,page.bookScale,main and 127 or 128,true)
    bar:SetPoint("TOPLEFT",row,"TOPLEFT",main and 97 or 237,main and -60 or -16)
    row.bar,row.fill,row.value=bar,bar.fill,bar.value
    return row
end

local function bind(btn,action)
    if GameTooltip:IsOwned(btn) and (not action or not btn.action or action.name~=btn.action.name) then
        GameTooltip:Hide()
    end
    btn.action=action
    if action then
        btn.icon:SetTexture(action.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        btn:Show()
        if btn.caption then
            btn.nameFrame:Show()
            btn.caption:SetText(DFUI.TruncateToWidth(action.name,btn.caption:GetWidth(),btn.caption))
            btn.caption:Show()
        end
    else
        btn:Hide()
        if btn.caption then btn.caption:Hide(); btn.nameFrame:Hide() end
    end
end

local function render(row,entry,key,name,collapsed)
    local main=row.primary
    row.name:SetText(DFUI.TruncateToWidth(name,row.name:GetWidth(),row.name))
    local action=entry and entry.action
    if GameTooltip:IsOwned(row.main) and (not action or not row.main.action or action.name~=row.main.action.name) then GameTooltip:Hide() end
    row.main.action=action
    local texture="Interface\\Icons\\"..(DFUI.SkillLineIcons[key] or "INV_Misc_QuestionMark")
    if main and not row.fallback then
        local size=DFUI.ItemArt.Portrait(row.main.icon,texture,68)
        -- 旧端职业图标为彩色，直接 ADD 会使图章高光过曝。
        if row.main.icon.SetDesaturated then row.main.icon:SetDesaturated(true) end
        row.main:TintStamp(action~=nil and row.main.stampHovered)
        row.main.icon:ClearAllPoints()
        row.main.icon:SetWidth(size)
        row.main.icon:SetHeight(size)
        row.main.icon:SetPoint("CENTER",row.main,"CENTER",0,0)
    else row.main.icon:SetTexture(texture) end
    -- 普通混合保留图标明暗，不把皮革底色累加到高光。
    local stampAlpha=main and not row.fallback and .68 or 1
    row.main.icon:SetAlpha(stampAlpha*(entry and 1 or .55))
    if main or row.fallback then row.main.rim:SetAlpha(entry and 1 or .65)
    else row.main.rim:SetAlpha(entry and .65 or .40) end
    row.main:EnableMouse(action~=nil)
    local shortcut=entry and entry.shortcut
    if main then
        bind(row.small,shortcut)
        bind(row.second,entry and entry.second)
    else
        bind(row.small,shortcut~=action and shortcut or nil)
    end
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
        row.note:SetText(DFUI.TruncateToWidth((entry or collapsed) and L[10] or L[5],row.note:GetWidth(),row.note))
        row.note:Show()
    end
end

function DFUI.CreateProfessionOverview(panel,createRankBar)
    local page=CreateFrame("Frame",nil,panel)
    page.bookScale=panel:GetScale()
    page:SetWidth(527)
    page:SetHeight(502)
    page:SetPoint("CENTER",panel,"CENTER",0,0)
    page:SetFrameLevel(panel:GetFrameLevel()+2)
    page.tabLabel,page.heading=C[1],L[2]
    page:Hide()
    page.rows={}
    page.paperParts={}
    page.createRankBar=createRankBar
    page:SetScript("OnHide",function()
        for _,row in ipairs(page.rows) do row.bar:Reset() end
    end)
    function page:Refresh()
        if not self.rows[1] then paper(self) end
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
