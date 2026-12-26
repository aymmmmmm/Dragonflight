-- Octo's LFT owns the records, permissions, scrolling and network requests.
-- Stage the art with largewindows before touching any native widgets.
setfenv(1,DFUI:GetEnv())
local T=DFUI.Typography
local keys={"fRoleT","fRoleH","fRoleD"}
local locale=GetLocale()
local function messages(loading,prompt,none,create,noMatch,retry,queued,selected,dungeons,roles)
    return {loading=loading,prompt=prompt,none=none,create=create,noMatch=noMatch,retry=retry,
        queued=queued,selected=selected,dungeons=dungeons,roles=roles}
end
local text
if locale=="zhCN" then
    text=messages("正在刷新…","刷新列表以查找队伍","暂时没有队伍",
        "刷新列表，或创建一支新队伍。","未找到匹配的队伍","试试其他关键词",
        "已加入队列","已选择地下城","请选择地下城","请选择职责和地下城")
elseif locale=="zhTW" then
    text=messages("正在重新整理…","重新整理清單以尋找隊伍","目前沒有隊伍",
        "重新整理清單，或建立新隊伍。","找不到符合的隊伍","試試其他關鍵字",
        "已加入佇列","已選擇地城","請選擇地城","請選擇職責和地城")
elseif locale=="deDE" then
    text=messages("Aktualisierung…","Zum Suchen Liste aktualisieren","Keine Gruppen verfügbar",
        "Liste aktualisieren oder Gruppe erstellen.","Keine passende Gruppe","Andere Suchbegriffe versuchen",
        "In der Warteschlange","Dungeon ausgewählt","Dungeons auswählen","Rollen und Dungeons wählen")
elseif locale=="frFR" then
    text=messages("Actualisation…","Actualisez la liste des groupes","Aucun groupe disponible",
        "Actualisez la liste ou créez un groupe.","Aucun groupe correspondant","Essayez une autre recherche",
        "En file d’attente","Donjon sélectionné","Choisissez les donjons","Choisissez rôles et donjons")
elseif locale=="esES" then
    text=messages("Actualizando…","Actualiza para ver los grupos","No hay grupos disponibles",
        "Actualiza la lista o crea un grupo.","No hay coincidencias","Prueba con otra búsqueda",
        "En cola","Mazmorra seleccionada","Elige mazmorras","Elige roles y mazmorras")
elseif locale=="ruRU" then
    text=messages("Обновление…","Обновите список групп","Нет доступных групп",
        "Обновите список или создайте группу.","Нет подходящих групп","Измените запрос",
        "В очереди","Подземелье выбрано","Выберите подземелья","Выберите роли и подземелья")
elseif locale=="koKR" then
    text=messages("새로고침 중…","목록을 새로고침하세요","현재 파티가 없습니다",
        "새로고침하거나 파티를 만드세요.","일치하는 파티가 없습니다","다른 검색어를 입력하세요",
        "대기 중","던전 선택됨","던전을 선택하세요","역할과 던전을 선택하세요")
else
    text=messages("Refreshing...","Refresh to browse groups","No groups available",
        "Refresh the list or create a group.","No matching groups","Try another search",
        "In queue","Dungeon selected","Select dungeons","Select roles and dungeons")
end
local function place(o,p,x,y,w,h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    if w then o:SetWidth(w) end
    if h then o:SetHeight(h) end
end
local function visible(o,on)
    if on then o:Show() else o:Hide() end
end
local function label(p,role,x,y,w,h,text)
    local t=T.Apply(p:CreateFontString(nil,"OVERLAY"),role)
    place(t,p,x,y,w,h)
    t:SetJustifyH("CENTER")
    if text then t:SetText(text) end
    return t
end
local function mute(o)
    if o then o:SetAlpha(0) end
end
local function field(p,w,h)
    local root=DFUI:GetInfoOrCons("tex").."bags\\search-"
    for i,k in ipairs({"left","center","right"}) do
        local t=p:CreateTexture(nil,"BACKGROUND")
        t:SetTexture(root..k..".tga")
        place(t,p,i==1 and 0 or i==2 and 8 or w-8,0,i==2 and w-16 or 8,h)
    end
end
local function check(b)
    local function skin(t,k)
        if not t then return end
        local a=DFUI.SmallWindowArt[k]
        if DFUI.TrySetTexture(t,DFUI:GetInfoOrCons("tex").."small\\"..a[1]..".tga") then
            t:SetTexCoord(a[2],a[3],a[4],a[5])
        end
    end
    skin(b:GetNormalTexture(),"square")
    skin(b:GetPushedTexture(),"checkDown")
    skin(b:GetHighlightTexture(),"checkOver")
    if b.GetCheckedTexture then skin(b:GetCheckedTexture(),"check") end
    if b.GetDisabledCheckedTexture then skin(b:GetDisabledCheckedTexture(),"checkOff") end
end
local function refreshButton(b)
    local path=DFUI:GetInfoOrCons("tex").."large\\refresh.tga"
    local function apply(t,x,y)
        if t and DFUI.TrySetTexture(t,path) then t:SetTexCoord(x,x+.5,y,y+.5) end
    end
    apply(b:GetNormalTexture(),0,0)
    apply(b:GetPushedTexture(),.5,0)
    apply(b:GetHighlightTexture(),0,.5)
    local disabled=b:CreateTexture(nil,"ARTWORK")
    disabled:SetAllPoints(b)
    if DFUI.TrySetTexture(disabled,path) then
        disabled:SetTexCoord(.5,1,.5,1)
        b:SetDisabledTexture(disabled)
    else
        disabled:Hide()
    end
end
local function dropdown(d,parent,x,y,w)
    local n=d:GetName()
    -- Keep the named native button, including list anchoring and category IDs.
    place(d,parent,x,y,w,24)
    for _,side in ipairs({"Left","Middle","Right"}) do mute(_G[n..side]) end
    field(d,w,24)
    local b=_G[n.."Button"]
    place(b,d,w-23,1,22,22)
    local t=_G[n.."Text"]
    place(t,d,7,0,w-30,24)
    t:SetJustifyH("LEFT")
    T.Apply(t,"body",nil,nil,12)
end
local function editor(f,b,bind)
    -- Native OnShow adds width - 30 to UIPanelWindows. The editor starts
    -- exactly 30 units inside LFTFrame's transparent right margin.
    place(b,f,354,16)
    local title=label(b,"windowTitle",23,2,244,21,LFT_NEW_GROUP)
    HookScript(b,"OnShow",function() title:SetText(b.mode=="edit" and LFT_EDIT_GROUP or LFT_NEW_GROUP) end)
    for _,text in ipairs({LFTNewGroupLabelTitle,LFTNewGroupLabelDescription,LFTNewGroupLabelRoles}) do
        if text.SetDrawLayer then text:SetDrawLayer("OVERLAY") end
        T.Apply(text,"body")
        text:SetTextColor(unpack(T.gold))
    end
    local close=DFUI.CreateRedButton(b,"close",function() b:Hide() end,b)
    place(close,b,266,3,19,19)
    dropdown(LFTNewGroupFramePresetDropDown,b,12,29,162)
    place(LFTNewGroupFrameSavePresetButton,b,180,29,73,23)
    place(LFTNewGroupFrameDeletePresetButton,b,254,28,25,25)
    place(LFTNewGroupLabelTitle,b,14,58)
    place(LFTNewGroupTitleBackground,b,12,75,266,27)
    place(LFTNewGroupTitleText,b,15,76,260,25)
    LFTNewGroupTitleText:SetTextInsets(5,5,0,0)
    LFTNewGroupTitleBackground:SetBackdropColor(0,0,0,0)
    LFTNewGroupTitleBackground:SetBackdropBorderColor(0,0,0,0)
    field(LFTNewGroupTitleBackground,266,27)
    place(LFTNewGroupLabelDescription,b,14,108)
    place(LFTNewGroupDescriptionBackground,b,12,126,266,95)
    LFTNewGroupDescriptionBackground:SetBackdropColor(0,0,0,0)
    LFTNewGroupDescriptionBackground:SetBackdropBorderColor(0,0,0,0)
    place(LFTNewGroupDescription,b,15,129,239,89)
    LFTNewGroupDescriptionText:SetWidth(239)
    LFTNewGroupDescriptionText:SetTextInsets(6,4,4,0)
    LFTNewGroupDescriptionText:SetHeight(89)
    place(LFTNewGroupUseRolesButton,b,11,229,21,21)
    check(LFTNewGroupUseRolesButton)
    place(LFTNewGroupLabelRoles,b,36,231)
    for i=1,3 do
        local n="LFTNewGroupRole"..i.."EditBox"
        local box,icon=_G[n],_G[n.."Icon"]
        place(box,b,44+(i-1)*99,258,36,24)
        for _,side in ipairs({"Left","Middle","Right"}) do mute(_G[n..side]) end
        field(box,36,24)
        box:SetJustifyH("CENTER")
        box:SetTextInsets(2,2,0,0)
        bind(icon,keys[i])
        place(icon,box,-31,-2,28,28)
    end
    place(LFTNewGroupFrameRoleCheckButton,b,87,292,116,22)
    place(LFTNewGroupFrameDeleteButton,b,12,319,82,23)
    place(LFTNewGroupOkButton,b,116,319,78,23)
    place(LFTNewGroupCancelButton,b,200,319,78,23)
    DFUI.SkinActionButtons(LFTNewGroupFrameSavePresetButton,LFTNewGroupOkButton,LFTNewGroupCancelButton,
        LFTNewGroupFrameRoleCheckButton,LFTNewGroupFrameDeleteButton)
end

local function skinTab(tab,f,i)
    local text=tab:GetFontString()
    for _,v in ipairs({tab:GetRegions()}) do
        if v:GetObjectType()=="Texture" then mute(v) end
    end
    local function position()
        place(tab,f,22+(i-1)*80,445,73,28)
        tab:SetSelected(f.selectedTab==i)
    end
    tab:SetWidth(73)
    DFUI.ApplyPanelTabSkin(tab,text,"system")
    HookScript(tab,"OnShow",position) -- PanelTemplates_TabResize runs first.
    position()
end
local function rowShade(row)
    local t=row:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints(row)
    t:SetTexture(1,1,1,.035)
end
local function layoutRows(f,bind)
    for i=1,12 do
        local row=_G["LFTFrameInstanceEntry"..i]
        place(row,f,21,116+(i-1)*24,305,24)
        if math.mod(i,2)==0 then rowShade(row) end
        local b=row.checkButton
        place(b,row,1,2,20,20)
        b:SetHitRectInsets(-1,-284,-2,-2)
        check(b)
        T.Apply(row.name,"body")
        T.Apply(row.levels,"body")
        place(row.name,row,25,0,195,24)
        place(row.levels,row,221,0,81,24)
        row.levels:SetJustifyH("RIGHT")
    end
    for i=1,8 do
        local n="LFTFrameGroupEntry"..i
        local row=_G[n]
        place(row,f,23,83+(i-1)*40,303,40)
        if math.mod(i,2)==0 then rowShade(row) end
        row:SetBackdropColor(0,0,0,0)
        row:SetTextColor(unpack(T.white))
        T.Apply(_G[n.."Text"],"body")
        T.Apply(_G[n.."SubText"],"note")
        T.Apply(_G[n.."LeaderText"],"note")
        place(_G[n.."Text"],row,4,2,175,17)
        place(_G[n.."SubText"],row,4,20,194,16)
        place(_G[n.."LeaderIcon"],row,290,22,12,12)
        place(_G[n.."LeaderText"],row,200,20,88,16)
        for r=1,3 do
            local icon=_G[n.."Role"..r.."Icon"]
            T.Apply(_G[n.."Role"..r.."Number"],"body",nil,nil,T.secondary)
            bind(icon,keys[r])
            icon:SetWidth(13) icon:SetHeight(13)
        end
    end
end

-- FauxScrollFrame uses the native 31/21-unit steps and the scroll child's
-- range. Only scale the empty wheel receiver. Rows are siblings, not children.
local function scrolling(f)
    local receiver,slider=LFTFrameScrollFrame,LFTFrameScrollFrameScrollBar
    local area=CreateFrame("Frame",nil,f)
    local step,count
    local function move(delta,ratio)
        local _,high=slider:GetMinMaxValues()
        local n=ratio and math.floor(high*ratio/step+.5)*step or slider:GetValue()+delta*step
        slider:SetValue(math.min(high,math.max(0,n)))
    end
    local bar=DFUI.CreateMinimalScrollbar(f,area,{width=15,slim=true,xOffset=16,
        onScrollDelta=function(d) move(d) end,onScrollAbs=function(r) move(nil,r) end})
    slider:SetAlpha(0)
    slider:EnableMouse(false)
    LFTFrameScrollFrameScrollBarScrollUpButton:EnableMouse(false)
    LFTFrameScrollFrameScrollBarScrollDownButton:EnableMouse(false)
    return function(queue,changed)
        if changed then
            step,count=queue and 21 or 31,queue and 12 or 8
            local height=queue and 288 or 320
            local scale=height/(count*step)
            place(area,f,21,queue and 116 or 83,305,height)
            receiver:SetScale(scale)
            place(receiver,area,0,0,305/scale,count*step)
        end
        local _,high=slider:GetMinMaxValues()
        -- FauxScrollFrame keeps the previous range if it hides during Update.
        local more=LFTFrameScrollFrameScrollBarThumbTexture:IsShown()
            and (queue and LFTFrameInstanceEntry12:IsShown() or not queue and LFTFrameGroupEntry8:IsShown())
        visible(bar,more and high>0)
        if more and high>0 then bar.UpdateThumb(slider:GetValue(),high,count,count+high/step) end
    end
end

local function decorate(f,b,bind,queueArt,browseArt,divider)
    local search=LFTFrameSearch
    -- Leave room for the compact portrait and a gap on each side of refresh.
    place(search,f,89,47,109,24)
    for _,suffix in ipairs({"Left","Middle","Right"}) do mute(_G["LFTFrameSearch"..suffix]) end
    field(search,109,24)
    search:SetTextInsets(21,18,0,0)
    if LFTFrameSearchIcon then
        LFTFrameSearchIcon:SetTexture(DFUI:GetInfoOrCons("tex").."bags\\search-glass.tga")
        place(LFTFrameSearchIcon,search,5,5,14,14)
    end
    if LFTFrameSearchLabel then place(LFTFrameSearchLabel,search,21,0,69,24) end
    dropdown(LFTFrameDropDown,f,204,47,141)
    place(LFTFrameRefreshButton,f,60,47,24,24)
    refreshButton(LFTFrameRefreshButton)
    place(LFTFrameMainButton,f,238,414,107,23)
    place(LFTFrameNewGroupButton,f,18,414,106,23)
    place(LFTFrameSendMessageButton,f,238,414,107,23)
    place(LFTFrameWarningText,f,25,120,310,270)
    DFUI.SkinActionButtons(LFTFrameMainButton,LFTFrameNewGroupButton,LFTFrameSendMessageButton)
    for _,v in ipairs({f:GetRegions()}) do
        if v:GetObjectType()=="FontString" and v~=LFTFrameWarningText and v:GetText()==LFT_MINIMAP_TOOLTIP_LINE_1 then
            place(v,f,65,18,238,21)
            T.Apply(v,"windowTitle")
        end
    end
    for _,v in ipairs({f:GetChildren()}) do
        if v:GetObjectType()=="Button" and not v:GetName() then
            local t=v:GetNormalTexture()
            local path=t and t:GetTexture()
            if type(path)=="string" and string.find(string.lower(path),"ui-panel-minimizebutton",1,true) then
                v:Hide()
                local close=DFUI.CreateRedButton(f,"close",function() LFT_Toggle() end)
                place(close,f,333,19,19,19)
                break
            end
        end
    end
    skinTab(LFTFrameTab1,f,1)
    skinTab(LFTFrameTab2,f,2)
    local roles={}
    for i=1,3 do
        local n="LFTFrameRole"..i
        local button=_G[n]
        place(button,f,70+(i-1)*90,57,36,36)
        bind(_G[n.."Icon"],keys[i])
        mute(_G[n.."Background"])
        local cb=_G[n.."CheckButton"]
        place(cb,button,-4,21,19,19)
        check(cb)
        local caption=locale=="zhCN" and ({"坦克","治疗","输出"})[i] or _G["LFT_ROLE_"..i]
        roles[i]=label(button,"body",37,0,49,36,caption)
    end
    layoutRows(f,bind)
    editor(f,b,bind)

    local empty=label(f,"groupTitle",31,195,300,22)
    local hint=label(f,"note",31,228,300,40)
    local status=label(f,"note",22,414,209,23)
    status:SetJustifyH("LEFT")
    local scroll=scrolling(f)
    local prev,ready,waiting
    local function update()
        if not f:IsShown() then return end
        -- IsShown can return nil on the 1.12 client, including the first pass.
        local queue=not not LFTFrameMainButton:IsShown()
        local changed=prev~=queue
        if changed then
            prev=queue
            for _,t in ipairs(queueArt) do visible(t,queue) end
            for _,t in ipairs(browseArt) do visible(t,not queue) end
            for i=1,3 do visible(_G["LFTFrameRole"..i],queue) end
            LFTFrameTab1:SetSelected(not queue)
            LFTFrameTab2:SetSelected(queue)
        end
        scroll(queue,changed)
        local warning=(LFTFrameWarningText:GetText() or "")~=""
        visible(status,queue and not warning)
        if queue then
            for i=1,3 do
                local cb=_G["LFTFrameRole"..i.."CheckButton"]
                local color=cb:IsEnabled()==0 and T.disabled or cb:GetChecked() and T.gold or T.warm
                roles[i]:SetTextColor(unpack(color))
            end
            if LFTFrameMainButton:GetID()==2 then
                status:SetText(text.queued)
            elseif LFTFrameMainButton:IsEnabled()==1 then
                status:SetText(text.selected)
            else
                status:SetText("")
                if GetNumPartyMembers()==0 and not warning and LFTFrameRole3CheckButton:IsEnabled()==1 then
                    local selected=LFTFrameRole1CheckButton:GetChecked() or LFTFrameRole2CheckButton:GetChecked()
                        or LFTFrameRole3CheckButton:GetChecked()
                    if selected then status:SetText(text.dungeons)
                    else status:SetText(text.roles) end
                end
            end
        else
            -- LFT repacks role numbers on each update. Bound the title to
            -- the actual composition and leave the native tooltip intact.
            for i=1,8 do
                local n="LFTFrameGroupEntry"..i
                local row=_G[n]
                if row:IsShown() and row.data then
                    local width=293
                    for j=1,3 do
                        if row.data.limit[j]>0 then
                            width=width-22-_G[n.."Role"..j.."Number"]:GetStringWidth()
                        end
                    end
                    _G[n.."Text"]:SetWidth(math.max(90,width))
                end
            end
        end
        local blank=not queue and not warning and not LFTFrameGroupEntry1:IsShown()
        visible(empty,blank)
        visible(hint,blank and ready and not waiting)
        for _,t in ipairs(divider) do visible(t,blank and ready and not waiting) end
        if blank then
            if waiting then empty:SetText(text.loading)
            elseif not ready then empty:SetText(text.prompt)
            elseif (search:GetText() or "")~="" then
                empty:SetText(text.noMatch)
                hint:SetText(text.retry)
            else
                empty:SetText(text.none)
                hint:SetText(text.create)
            end
        end
    end
    local N=DFUI.Tweaks
    for _,name in ipairs({"LFT_UpdateGroupsList","LFT_UpdateInstances","LFT_CheckIfCanQueue","LFT_Toggle"}) do
        N:After(_G,name,update)
    end
    N:After(_G,"LFT_RefreshButton_OnClick",function() waiting=true update() end)
    HookScript(LFTFrameRefreshButton,"OnUpdate",function()
        if waiting and LFTFrameRefreshButton:IsEnabled()==1 then waiting=false ready=false update() end
    end)
    -- Observe only the existing list boundaries. Never parse or send records.
    HookScript(f,"OnEvent",function()
        if event~="CHAT_MSG_ADDON" or (arg1~=LFT_ADDON_PREFIX and arg1~="TW_CHAT_MSG_WHISPER") then return end
        local prefix="S2C_GROUPS_LIST_UPDATE"..LFT_ADDON_FIELD_DELIMITER
        if string.find(arg2 or "",prefix.."end",1,true)==1 then ready=true waiting=false update()
        elseif string.find(arg2 or "",prefix.."start",1,true)==1 then ready=false update() end
    end)
    HookScript(f,"OnShow",update)
    update()
end

-- LFT.xml uses unnamed regions. Resolve by asset first, then by the unique
-- native dimensions when the client does not return a usable texture path.
local function original(frame,asset,w,h)
    local candidate
    for _,t in ipairs({frame:GetRegions()}) do
        if t:GetObjectType()=="Texture" then
            local path=t:GetTexture()
            local id=type(path)=="string" and string.lower(path) or ""
            id=string.gsub(id,"\\","/")
            id=string.gsub(id,"%.blp$","")
            id=string.gsub(id,"%.tga$","")
            if id==asset or string.sub(id,-1-string.len(asset))=="/"..asset then return t end
            if id=="" and not t:GetName() and math.abs(t:GetWidth()-w)<.1 and math.abs(t:GetHeight()-h)<.1 then
                if candidate then return nil end
                candidate=t
            end
        end
    end
    return candidate
end

function DFUI.ApplyGroupFinder(f,piece,pane,border,bind)
    local b=LFTNewGroupFrame
    if not b or not LFTFrameTab2 or not LFTNewGroupFramePresetDropDown or not LFTFrameSearch
        or not LFTFrameRole3CheckButton or not LFTFrameScrollFrameScrollBar
        or not LFT_ADDON_FIELD_DELIMITER or not LFT_Tab_OnClick or not LFT_Toggle then
        return "missing Octo controls"
    end
    for i=1,12 do
        local row=_G["LFTFrameInstanceEntry"..i]
        if not row or not row.checkButton or not row.name or not row.levels then return "instance row "..i end
    end
    for i=1,8 do
        local n="LFTFrameGroupEntry"..i
        if not _G[n] or not _G[n.."Text"] or not _G[n.."LeaderText"] or not _G[n.."Role3Number"] then return n end
    end
    local portrait=original(f,"ui-lfg-portrait",64,64)
    local wall=original(f,"ui-lfg-background-dungeonwall",512,256)
    local rim=original(f,"ui-lfg-frame",512,512)
    local sheet=original(b,"newgroupframe",512,512)
    if not portrait or not wall or not rim or not sheet then
        return "unrecognized art: "..(not portrait and "portrait" or not wall and "wall" or not rim and "rim" or "editor")
    end
    -- A 1.12 client may batch same-layer regions by texture. Never rely on
    -- insertion order between rock.blp, the two TGA pages and the portrait.
    local layers={rock="BACKGROUND",lfg="BORDER",dungeon="BORDER",dark="BORDER",
        default="ARTWORK"}
    local c={frame=f,parts={},layers=layers}
    piece(c,"rock",16,20,335,426)
    local function parts(start)
        local list={}
        for i=start,table.getn(c.parts) do table.insert(list,c.parts[i]) end
        return list
    end
    local start=table.getn(c.parts)+1
    pane(c,"dungeon",17,41,329,66)
    pane(c,"lfg",17,112,329,296)
    local queue=parts(start)
    start=table.getn(c.parts)+1
    pane(c,"lfg",17,79,329,329)
    local browse=parts(start)
    start=table.getn(c.parts)+1
    piece(c,"fLine",112,222,138,3,"ARTWORK")
    local divider=parts(start)
    local side={frame=b,parts=c.parts,layers=layers}
    piece(side,"rock",3,4,283,342)
    border(side,-12,-16,303,367)
    pane(side,"dark",12,126,266,95)
    piece(side,"fLine",12,286,266,3)
    border(c,1,0,357,451)

    -- Keep the original visible until the entire set of replacement art binds.
    -- Use the compact social-panel ring above both the title and banner edges.
    -- The native eye occupies the first 61 pixels of its 64px square texture.
    local holder=CreateFrame("Frame",nil,f)
    place(holder,f,12,11,44,44)
    holder:EnableMouse(false)
    if portrait.SetParent and portrait.SetDrawLayer then
        DFUI.AttachPortrait(holder,portrait,0,0)
    else
        local icon=holder:CreateTexture(nil,"BORDER")
        icon:SetTexture(portrait:GetTexture() or "Interface\\FrameXML\\LFT\\images\\ui-lfg-portrait")
        portrait:Hide()
        portrait=icon
    end
    portrait:SetTexCoord(0,61/64,0,61/64)
    portrait:SetAllPoints(holder)
    DFUI.AddPortraitRing(portrait,holder,51)
    wall:Hide()
    rim:Hide()
    sheet:Hide()
    for _,t in ipairs(c.parts) do t:Show() end
    decorate(f,b,bind,queue,browse,divider)
end
