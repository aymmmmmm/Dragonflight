-- Additional effects use the same renderers in the real UI and in /dftest.
-- All texture regions are listed in tests/motion_art.py. No game actions here.
local M=DFUI.Motion
local P=M.preview
local style=DFUI.Typography
local function add(e,n,id,w,h,x,y,alpha,part)
    local t=M.sprite(e,n,id,w,h,x,y,alpha,0,part)
    t:SetBlendMode("ADD")
    return t
end

-- Dragonflight 10.1 LevelUpDisplay (character), not LevelUpDisplaySide.
-- Use the native strings when the client supplies both. 1.12 lacks this pair.
local levelLabels={
    enUS={"You have reached","Level %d"}, zhCN={"你已达到","%d级"}, zhTW={"你已達到","等級 %d"},
    deDE={"Ihr habt erreicht","Stufe %d"}, frFR={"Vous avez atteint le","Niveau %d"},
    esES={"Has alcanzado el","Nivel %d"}, ruRU={"Вы достигли","%d-го уровня"}, koKR={"레벨 달성","%d 레벨"},
}
local function levelText(f,n)
    local locale=GetLocale()
    local pair=levelLabels[locale] or levelLabels.enUS
    local title,format=pair[1],pair[2]
    if LEVEL_UP_YOU_REACHED and LEVEL_GAINED and string.find(LEVEL_GAINED,"%%d") then
        title,format=LEVEL_UP_YOU_REACHED,LEVEL_GAINED
    end
    f.reached:SetText(title)
    f.number:SetText(string.format(format,n))
end
function M.levelBanner(parent,n)
    local f=CreateFrame("Frame",nil,parent)
    f:SetWidth(418)
    f:SetHeight(72)
    f:EnableMouse(false)
    local locale=GetLocale()
    local size=locale=="zhCN" and 38 or locale=="zhTW" and 41 or locale=="koKR" and 36 or 32
    local small=(locale=="zhCN" or locale=="zhTW") and 17 or locale=="koKR" and 14 or 16
    local function line(role,height)
        local fs=style.Apply(f:CreateFontString(nil,"ARTWORK"),role,nil,nil,height)
        return DFUI.tools.TrackFont(fs)
    end
    f.number=line("windowTitle",size)
    f.number:SetPoint("BOTTOM",f,"BOTTOM",0,5)
    f.reached=line("body",small)
    f.reached:SetPoint("BOTTOM",f.number,"TOP",0,5)
    levelText(f,n)
    return f
end

-- Original LevelUpTex coordinates, in pixels on the 512x512 sheet.
-- The shadow grows up from the lower rule. The gold semicircle is side-only.
M.levelDuration=7.7
function P.level(e,t)
    local age=t-1.5
    local frameAlpha=M.unit(M.levelDuration-t)
    local textAlpha=M.unit(age/.7)*M.unit((6.7-t)/.5)
    e.host.reached:SetAlpha(textAlpha)
    e.host.number:SetAlpha(textAlpha)
    local shadow=M.unit((age-.25)/.15)
    local h=math.max(.1,103*shadow)
    local bg=M.sprite(e,1,397908,326,h,0,-36+h/2,shadow>0 and .6*frameAlpha or 0)
    bg:SetDrawLayer("BACKGROUND")
    bg:SetTexCoord(1/512,327/512,19/512,122/512)
    local w=math.max(.1,418*M.unit(age/.5))
    for i=2,3 do
        local bar=M.sprite(e,i,397908,w,7,0,i==2 and 32.5 or -32.5,age>0 and frameAlpha or 0)
        bar:SetDrawLayer("BORDER")
        bar:SetTexCoord(1/512,419/512,10/512,17/512)
    end
end

local banner,lastLevel
local notices={recipe={},skill={},item={},roll={}}
M.notices=notices
-- A simultaneous recipe and loot receipt used to occupy the same pixels.
-- Stack up to three rows, then split into two columns above the roll results.
function M.layoutNotices()
    local skills=notices.skill[1]
    local top=((banner and banner:IsShown()) or (skills and skills:IsShown())) and 310 or 80
    local visible={}
    for _,group in ipairs({notices.recipe,notices.item}) do
        for _,f in ipairs(group) do
            if f:IsShown() then table.insert(visible,f) end
        end
    end
    local n=table.getn(visible)
    for i,f in ipairs(visible) do
        local x=n<=3 and 0 or i<=3 and -160 or 160
        f:ClearAllPoints()
        f:SetPoint("TOP",UIParent,"TOP",x,-top-math.mod(i-1,3)*102)
    end
    local bottom=top+math.min(n,3)*102
    local high=0
    for i,f in ipairs(notices.roll) do
        if f:IsShown() then high=i end
    end
    local x=0
    if high>0 and UIParent:GetHeight()-160-(high-1)*122-82<bottom then
        x=-math.min(UIParent:GetWidth()/2-138,n>3 and 464 or 310)
    end
    for i,f in ipairs(notices.roll) do
        if f:IsShown() then
            f:ClearAllPoints()
            f:SetPoint("BOTTOM",UIParent,"BOTTOM",x,160+(i-1)*122)
        end
    end
end
local function hideBanner(e) e.host:Hide() end
function M.level(value)
    local n=tonumber(value)
    if not n or n<=1 or n==lastLevel then return end
    lastLevel=n
    if not M.enabled then return end
    if not banner then
        banner=M.levelBanner(UIParent,n)
        banner:SetFrameStrata("HIGH")
        banner:SetPoint("TOP",UIParent,"TOP",0,-190)
    else
        M.stop(banner,"level")
        levelText(banner,n)
    end
    banner:Show()
    M.layoutNotices()
    M.play(banner,"level",M.levelDuration,P.level,nil,hideBanner)
    return banner
end

function P.rank(e,t)
    local f=e.host
    local a=e.data
    if not e.preview and (ActionButton_GetPagedID(f)~=a.slot or GetActionTexture(a.slot)~=a.icon) then return true end
    local w=f:GetWidth()
    for i=1,4 do
        local icon=M.layer(e,i)
        if t==0 then icon:SetTexture(a.icon) end
        local p=M.unit((t-(4-i)*.048)/.68)
        local u=1-p
        local size=w*(.75+.25*p)
        M.place(icon,size,size,a.x*u*u,116*u+.5*w*math.sin(p*math.pi),
            i*.25*M.unit(p*6)*M.unit(7*u))
    end
    local glow=add(e,5,457293,w*1.45,w*1.45,0,0,1-math.abs(t-.82)/.26)
    glow:SetTexCoord(1/128,65/128,71/256,135/256)
end
function M.rank(slot)
    if not M.enabled then return end
    local actions=DFUI.Tweaks and DFUI.Tweaks.Actions
    if not actions or not actions.buttons or not ActionButton_GetPagedID then return end
    for f in pairs(actions.buttons) do
        if f:IsVisible() and ActionButton_GetPagedID(f)==slot then
            local icon=GetActionTexture(slot)
            local current=f.dfEffects and f.dfEffects.rank
            if icon and not (current and current.draw and current.data.slot==slot
                and current.data.icon==icon and GetTime()-current.start<.08) then
                local x=f:GetCenter()
                M.play(f,"rank",1.1,P.rank,{slot=slot,icon=icon,x=x and x<UIParent:GetWidth()/2 and 90 or -90})
            end
        end
    end
end

function P.mark(e,t)
    local w=e.host:GetWidth()
    local alpha=.55-.45*math.cos(2*math.pi*t/.7)
    local layer=add(e,1,15812,w*1.15,w*1.13,0,0,alpha)
    if e.data then layer:SetVertexColor(unpack(e.data)) end
end
local function resetMark(e)
    local glow=e.host.dfuiSpellBookGlow
    if glow then glow:SetAlpha(1) end
end
function M.mark(button,on,color)
    if not on then M.stop(button,"book") return end
    if M.enabled then
        M.stop(button,"book")
        button.dfuiSpellBookGlow:SetAlpha(0)
        M.play(button,"book",nil,P.mark,color,resetMark)
    end
end

-- A 1.12 reload can see new Lua before new files. Keep the original progress
-- texture underneath, even if the client accepts a path but draws no pixels.
M.castBase=DFUI:GetInfoOrCons("tex").."castbar\\CastingBarStandard3.tga"
function M.bindCastDetail(base,detail)
    base.castMode,base.castDetail=nil,nil
    detail:Hide()
    detail:ClearAllPoints()
    if not DFUI.TrySetTexture(detail,M.edges.."cast-fill.tga") then return end
    detail:SetAllPoints(base)
    base.castDetail=detail
    detail:Show()
end

-- 14234, 14233 and 14232 are optional. Never apply atlas UVs to the base.
local fillRows={cast=0,channel=1,craft=2,success=3,failed=3}
function M.castFill(t,left,right,mode)
    local detail=t.castDetail
    if t.castMode~=mode then
        t.castMode=mode
        local r,g,b=1,.82,0
        if mode=="channel" then r,g,b=.42,.88,.12
        elseif mode=="craft" then r,g,b=.32,.73,1
        elseif mode=="success" then r,g,b=0,1,0
        elseif mode=="failed" then r,g,b=1,0,0 end
        t:SetVertexColor(r,g,b)
        if detail then
            if fillRows[mode]==3 then detail:SetVertexColor(r,g,b)
            else detail:SetVertexColor(1,1,1) end
        end
    end
    t:SetTexCoord(left,right,0,1)
    if detail then
        local y=fillRows[mode]*16
        detail:SetTexCoord((1+209*left)/256,(1+209*right)/256,y/64,(y+15)/64)
    end
end

-- Keep the original overlap relative to the new marker width, mirrored for RTL.
local tails={cast="tail-cast",craft="tail-craft",channel="tail-channel"}
function M.castGlow(e,progress,direction,mode)
    if progress<=0 or progress>=1 or not (M.enabled or e.preview) then
        for _,layer in ipairs(e.layers) do layer:Hide() end
        return
    end
    local w,h=e.host:GetWidth(),e.host:GetHeight()
    local center=direction=="center"
    local span=center and w/2 or w
    local travel=span*progress
    local channel=mode=="channel"
    local length=channel and 11 or 37
    local gap=math.min(M.pipWidth*(channel and .375 or .25),travel*.5)
    local width=math.min(length,travel-gap)
    local x=(center and 0 or -w/2)+travel-gap-width/2
    local u,v=(127.5-127*width/length)/128,127.5/128
    local alpha=math.min(1,travel/6,(span-travel)/3)
    for i=1,(center and 2 or 1) do
        local reverse=direction=="right" or i==2
        local light=M.edge(e,i,tails[mode] or tails.cast)
        if not light then
            if e.layers[2] then e.layers[2]:Hide() end
            return
        end
        light:SetDrawLayer("ARTWORK")
        light:SetBlendMode(channel and "BLEND" or "ADD")
        light:SetTexCoord(reverse and v or u,reverse and u or v,.5/32,31.5/32)
        M.place(light,width,h*(channel and 11 or 12)/16,reverse and -x or x,0,alpha)
    end
    if not center and e.layers[2] then e.layers[2]:Hide() end
end

-- Each of the 32 cells already contains the moving glow and particles
-- clipped by the stationary border and the mode-specific inner mask.
local function finish(e,t,key)
    local light=M.edge(e,1,key)
    if not light then return end
    local n=math.min(31,math.floor(t*64))
    local x,y=math.mod(n,2)*256,math.floor(n/2)*16
    light:SetTexCoord((x+.5)/512,(x+255.5)/512,(y+.5)/256,(y+15.5)/256)
    light:SetDrawLayer("ARTWORK")
    light:SetBlendMode("ADD")
    M.place(light,e.host:GetWidth(),e.host:GetHeight()*.81)
end
function P.finish(e,t) finish(e,t,"finish-standard") end
function P.craft(e,t) finish(e,t,"finish-craft") end
function P.channel(e,t) finish(e,t,"finish-channel") end
function M.castOnTime(deadline)
    local now=GetTime()
    return deadline and now>=deadline-.1 and now<=deadline+1
end
function M.finish(bar,mode,deadline)
    if not M.castOnTime(deadline) then return end
    M.play(bar,"finish",.5,mode=="channel" and P.channel or mode=="craft" and P.craft or P.finish)
end

-- 10.1 CooldownFrameTemplate. The 1.12 star4 is byte-identical, but its
-- Model has no SetBlingTexture. Fade a single tinted region inside the icon.
M.cooldownDuration=.3
function P.cooldown(e,t)
    if not e.preview and (not M.cooldownOn or ActionButton_GetPagedID(e.host)~=e.data.slot) then return true end
    local star=e.layers[1]
    if not star then
        star=M.layer(e,1)
        star:SetTexture("Interface\\Cooldown\\star4")
        star:SetBlendMode("ADD")
        star:SetVertexColor(.3,.6,1)
    end
    local w=e.host:GetWidth()*39/45
    M.place(star,w,w,0,0,.8*(1-M.unit(t/e.duration)))
end

function P.mail(e,t)
    M.sprite(e,1,e.data,52,52,0,0,1,t/e.duration)
end
local function restoreMail(e)
    e.host.icon:SetAlpha(e.host.originalAlpha or 1)
end
function M.watchMail(parent,icon)
    if not HasNewMail or parent.dfMailWatcher then return end
    local f=CreateFrame("Frame",nil,parent)
    parent.dfMailWatcher=f
    f.icon=icon
    f:SetWidth(52)
    f:SetHeight(52)
    f:SetPoint("CENTER",icon,"CENTER",0,0)
    f:EnableMouse(false)
    local function reset()
        M.stop(f,"mail")
        f:SetScript("OnUpdate",nil)
    end
    local function show(id,duration)
        M.stop(f,"mail")
        f.originalAlpha=icon:GetAlpha()
        icon:SetAlpha(0)
        M.play(f,"mail",duration,P.mail,id,restoreMail)
    end
    local function remind()
        if GetTime()<f.remindAt then return end
        f:SetScript("OnUpdate",nil)
        if M.enabled and HasNewMail() then show(22446,.4) end
    end
    f.pending=HasNewMail() and true or false
    f:RegisterEvent("UPDATE_PENDING_MAIL")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:SetScript("OnEvent",function()
        local mail=HasNewMail() and true or false
        if event~="UPDATE_PENDING_MAIL" or not mail then
            reset()
        elseif not f.pending and M.enabled then
            show(22445,.5)
            f.remindAt=GetTime()+30
            f:SetScript("OnUpdate",remind)
        end
        f.pending=mail
    end)
end

-- FrameXML changes only the label on POI hover. Keep areaName intact for OnLeave.
function P.zone(e,t)
    local f=e.host
    local a=M.unit(t/.3)^2
    if e.preview then a=a*M.unit((e.duration-t)/.3)^2
    elseif e.outAt then a=e.outAlpha*(1-M.unit((t-e.outAt)/.3))^2 end
    local bg=M.sprite(e,1,5103,f:GetWidth(),f:GetHeight(),0,0,a)
    bg:SetDrawLayer("BACKGROUND")
    f.title:SetAlpha(a)
    e.alpha=a
end
local function restoreZone(e)
    if e.original then
        e.label:SetAlpha(e.original)
        e.original=nil
    end
end
local function clearZone(e)
    restoreZone(e)
    e.name,e.text,e.outAt=nil,nil,nil
    e.host:Hide()
end
function M.zone(map,label)
    local e=map.dfZoneFade
    local text=label and label:GetText()
    local name=map.poiHighlight and text or map.areaName
    if not M.enabled or not label
        or (text and text~="" and text~=name and (not name or name=="" or not string.find(text,name,1,true))) then
        if e and e.name then clearZone(e) end
        return
    end
    if not name or name=="" or not text or text=="" or not label:IsShown() then
        if not e or not e.name then return end
        if map.poiHighlight then clearZone(e) return end
        restoreZone(e)
        local t=GetTime()-e.start
        if not e.outAt then e.outAt,e.outAlpha=t,e.alpha end
        if t-e.outAt>=.3 then clearZone(e) else P.zone(e,t) end
        return
    end
    if not e then
        local f=CreateFrame("Frame",nil,label:GetParent())
        f:SetPoint("CENTER",label,"CENTER",0,0)
        f:EnableMouse(false)
        f.title=f:CreateFontString(nil,"OVERLAY")
        f.title:SetPoint("CENTER",f,"CENTER",0,0)
        e={host=f,label=label,layers={}}
        map.dfZoneFade=e
        f:SetScript("OnHide",function() if e.name then clearZone(e) end end)
    end
    if e.name~=name or e.text~=text or e.outAt then
        local f=e.host
        e.original=e.original or label:GetAlpha()
        e.name,e.text,e.start,e.outAt=name,text,GetTime(),nil
        f:SetWidth(math.max(240,label:GetStringWidth()+88))
        f:SetHeight(63)
        f.title:SetFont(label:GetFont())
        f.title:SetTextColor(label:GetTextColor())
        f.title:SetText(text)
        label:SetAlpha(0)
        f:Show()
        P.zone(e,0)
    elseif e.alpha<1 then P.zone(e,GetTime()-e.start) end
end

-- Draw the three original pandemic FX only in the four edge strips.
-- This avoids a rectangular wash across stack counts on clients without masks.
function M.auraAlpha(left)
    local alpha=.775+.225*math.cos((5-left)*math.pi*2/1.5)
    return alpha*M.unit(left/.2)
end
function P.expiry(e,t,player)
    if not e.preview then
        if not M.auraOn then return true end
        if e.data and (not e.host.dfTimedEnd or not e.host.timerStart or not e.host.timerDuration
            or math.abs(e.host.timerStart+e.host.timerDuration-e.data)>.15) then return true end
    end
    if player then
        -- Only fade the artwork. The border, stacks and timer stay legible.
        local left=e.duration-t
        e.host.icon:SetAlpha(M.auraAlpha(left))
        if left>3 then return end
        t=3-left
    end
    local w=e.host:GetWidth()
    local r=math.max(1,w*.08)
    local a=.7-.25*math.cos(t*math.pi*2)
    M.sprite(e,1,35433,w+4*r,w+4*r,0,0,.6*a)
    local layer=M.edge(e,2,"aura")
    if not layer then return end
    local n=math.mod(math.floor(t*20),60)
    local x,y=math.mod(n,8)*64,math.floor(n/8)*64
    layer:SetTexCoord((x+.5)/512,(x+63.5)/512,(y+.5)/512,(y+63.5)/512)
    layer:SetBlendMode("ADD")
    M.place(layer,w+4*r,w+4*r,0,0,a)
end
M.auraOn,M.cooldownOn=true,true
local function playerExpiry(e,t)
    return P.expiry(e,t,true)
end
local function restoreAura(e)
    e.host.icon:SetAlpha(1)
end
function M.expiry(btn,left,deadline,player)
    local e=btn.dfEffects and btn.dfEffects.expiry
    if not M.enabled or not M.auraOn or not left or left<=0 or left>(player and 5 or 3) then
        if e and e.draw then M.stop(btn,"expiry") end
        return
    end
    local draw=player and playerExpiry or P.expiry
    if e and e.draw==draw and math.abs(e.start+e.duration-GetTime()-left)<.15 then
        e.data=deadline
        return
    end
    M.play(btn,"expiry",left,draw,deadline,player and restoreAura or nil)
end

-- Full 10.1 skill-bar sheets, 24 cells per 512px page. The flare stays on page one.
local rankRoot=DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\recipe\\rank-"
function M.rankIndex(kit,t)
    local count=kit=="enchanting" and 74 or kit=="jewelcrafting" and 44 or 60
    return math.min(count-1,math.floor(M.unit(t/2)*count))
end
function M.rankPath(kit,page)
    return rankRoot..kit..(page>0 and "-"..(page+1) or "")..".tga"
end
-- Keep the measured width independent of animation page availability.
-- A failed page uses a whole frame from page one, never the missing page's UV.
function M.rankBounds(tex,kit,index)
    local page=math.floor(index/24)
    if tex.rankKit~=kit or tex.rankPage~=page then
        tex.rankKit,tex.rankPage=kit,page
        tex.rankStatic,tex.rankPlain=nil,nil
        if not DFUI.TrySetTexture(tex,M.rankPath(kit,page)) then
            tex.rankStatic=true
            if page==0 or not DFUI.TrySetTexture(tex,M.rankPath(kit,0)) then
                tex.rankPlain=true
                if not DFUI.TrySetTexture(tex,rankRoot.."default.tga") then
                    tex:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
                end
            end
        end
    end
    if tex.rankPlain then return 0,1 end
    local y=1+(tex.rankStatic and 0 or math.mod(index,24)*20)
    return y/512,(y+18)/512
end
-- Row-major cells of edges/rank.tga, built from each profession's own flare.
local flareCells={alchemy=0,blacksmithing=1,cooking=2,enchanting=3,engineering=4,
    fishing=5,herbalism=6,inscription=7,jewelcrafting=8,leatherworking=9,mining=10,skinning=11,tailoring=12}
function M.rankFlare(flare,kit,width)
    local w=math.min(width,53)
    local n=flareCells[kit]
    local u,v=math.mod(n,4)*64,math.floor(n/4)*32
    flare:SetWidth(w)
    flare:SetTexCoord((u+63.5-63*w/53)/256,(u+63.5)/256,(v+.5)/128,(v+31.5)/128)
end
function P.profession(e,t)
    local index=M.rankIndex(e.data,t)
    local tex=M.layer(e,1)
    local top,bottom=M.rankBounds(tex,e.data,index)
    local ratio=.42+.43*(1-(1-M.unit(t/.5))^2)
    local span=e.host:GetWidth()
    local width=span*ratio
    tex:SetTexCoord(0,ratio,top,bottom)
    tex:SetDrawLayer("BORDER")
    M.place(tex,width,18,(width-span)/2)
    M.tip(e.host,ratio,span,18,tex)
    local glow=M.edge(e,2,"rank")
    if not glow then return end
    M.rankFlare(glow,e.data,width)
    glow:SetBlendMode("ADD")
    glow:SetHeight(16)
    glow:ClearAllPoints()
    glow:SetPoint("RIGHT",tex,"RIGHT",0,0)
    glow:Show()
end

-- Hover only. No simulated page clicks or extra mouse regions.
function P.corner(e,t)
    local d=e.data
    local phase
    if e.preview then phase=math.min(M.unit(t/.25),M.unit((e.duration-t)/.25))
    else
        phase=M.unit(d.start+(d.open and 4 or -4)*t)
        if phase==0 and not d.open then return true end
        if d.phase==phase then return end
        d.phase=phase
    end
    local tex=M.sprite(e,1,27221,150,155,0,0,1,phase)
    tex:SetDrawLayer("BACKGROUND")
    if not e.preview then
        tex:ClearAllPoints()
        tex:SetPoint("BOTTOMRIGHT",e.host,"BOTTOMRIGHT",-15,6)
    end
end
function M.pageCorner(host,on)
    local prev=host.dfEffects and host.dfEffects.corner
    local phase=prev and prev.draw and prev.data.phase or 0
    if not on and phase==0 then M.stop(host,"corner") return end
    M.play(host,"corner",nil,P.corner,{open=on,start=phase})
end

-- MINIMAP_PING reports a point relative to the map center, not a combat intent.
function P.ping(e,t)
    local a=e.data
    local mark=M.sprite(e,1,23552,65*a.scale,75*a.scale,0,0,1,t/.7)
    mark:SetDrawLayer("ARTWORK")
    mark:ClearAllPoints()
    mark:SetPoint("CENTER",a.map,"CENTER",a.x,a.y)
end
function M.mapPing(host,map,x,y)
    M.stop(host,"ping")
    if not M.enabled or type(x)~="number" or type(y)~="number" or math.abs(x)>.5 or math.abs(y)>.5 then return end
    local w,h=map:GetWidth(),map:GetHeight()
    if w<=0 or h<=0 then return end
    M.play(host,"ping",.7,P.ping,{map=map,x=x*w,y=y*h,scale=math.min(1,w/220,h/220)})
end

-- Noninteractive alert hosts. Live and demo use the same artwork and timeline.
local captions={
    zhCN={"学会新配方","学会新技能"},zhTW={"學會新配方","學會新技能"},
    enUS={"New recipe learned","New skill learned"},koKR={"새 제조법 습득","새 기술 습득"},
    deDE={"Neues Rezept","Neue Fähigkeit"},frFR={"Nouvelle recette","Nouvelle compétence"},
    esES={"Nueva receta","Nueva habilidad"},ruRU={"Новый рецепт","Новый навык"},
}
-- Use the font actually applied to the region, including a user override.
-- The name is plain text from the receipt, never the item link markup.
function M.noticeText(fs,name,width)
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
    local cut=DFUI.TruncateToWidth(name,width,fs)
    if cut==name then fs:SetText(name) return end
    local first=string.gsub(string.gsub(cut,"…$",""),"%.%.%.$","")
    local _,_,word=string.find(first,"^(.*)%s+%S*$")
    if word and string.len(word)>string.len(first)/2 then first=word end
    local rest=string.gsub(string.sub(name,string.len(first)+1),"^%s+","")
    fs:SetText(first.."\n"..DFUI.TruncateToWidth(rest,width,fs))
end

function M.learnIcon(f,recipe,path)
    if recipe and DFUI.ItemArt.TryPortrait(f.icon,path) then return end
    f.icon:SetTexture(path)
    -- On clients without portrait support the toast art covers the corners.
    DFUI.ItemArt.Icon(f.icon)
end

function M.learnPanel(parent,recipe)
    local f=CreateFrame("Frame",nil,parent)
    f:SetWidth(recipe and 312 or 418)
    f:SetHeight(recipe and 89 or 72)
    f:EnableMouse(false)
    local locale=GetLocale()
    local cap=captions[locale] or captions.enUS
    if not recipe then
        -- FrameXML/EventToastManager.xml, EventToastWithIconNormalTemplate.
        local cn=locale=="zhCN" or locale=="zhTW"
        local text=CreateFrame("Frame",nil,f)
        text:EnableMouse(false)
        text:SetHeight(36)
        text:SetPoint("CENTER",f,"CENTER",0,0)
        f.content=text
        f.icon=text:CreateTexture(nil,"ARTWORK")
        f.icon:SetWidth(36)
        f.icon:SetHeight(36)
        f.icon:SetPoint("LEFT",text,"LEFT",0,-2)
        f.nameLine=DFUI.tools.TrackFont(style.Apply(text:CreateFontString(nil,"ARTWORK"),"groupTitle",
            nil,nil,cn and 17 or locale=="koKR" and 14 or 16))
        f.nameLine:SetJustifyH("LEFT")
        f.caption=DFUI.tools.TrackFont(style.Apply(text:CreateFontString(nil,"ARTWORK"),"body",nil,nil,cn and 15 or 12))
        local green=GREEN_FONT_COLOR
        if green then f.caption:SetTextColor(green.r,green.g,green.b)
        else f.caption:SetTextColor(unpack(style.green)) end
        f.caption:SetText(cap[2])
        f.caption:SetPoint("BOTTOMLEFT",f.nameLine,"TOPLEFT",0,1)
        return f
    end
    local title=DFUI.tools.TrackFont(style.Apply(f:CreateFontString(nil,"OVERLAY"),"body",nil,nil,style.section))
    title:SetWidth(200)
    title:SetJustifyH("CENTER")
    title:SetText(DFUI.TruncateToWidth(cap[1],200,title))
    title:SetPoint("TOP",f,"TOP",33,-15)
    f.icon=f:CreateTexture(nil,"BACKGROUND")
    f.icon:SetWidth(64)
    f.icon:SetHeight(64)
    f.icon:SetPoint("LEFT",f,"LEFT",18,0)
    f.nameLine=DFUI.tools.TrackFont(style.Apply(f:CreateFontString(nil,"OVERLAY"),"groupTitle"))
    f.nameLine:SetWidth(182)
    f.nameLine:SetHeight(38)
    f.nameLine:SetJustifyH("CENTER")
    f.nameLine:SetJustifyV("MIDDLE")
    f.nameLine:SetPoint("LEFT",f,"LEFT",98,-8.5)
    return f
end

function P.recipe(e,t)
    local f=e.host
    f:SetAlpha(M.unit(t/.2)*M.unit((5.55-t)/1.5))
    local bg=M.sprite(e,1,5518,312,89)
    bg:SetDrawLayer("BORDER")
    local glow=add(e,2,235399,400,171,0,0,M.unit(t/.2)*M.unit((.7-t)/.5))
    glow:SetTexCoord(0,400/512,0,171/256)
    local shine=add(e,3,235399,67,82,-122.5+240*M.unit((t-.2)/.65),-.5,M.unit(t/.2)*M.unit((.9-t)/.45))
    shine:SetTexCoord(400/512,467/512,0,72/256)
end
-- The main event toast is one centred icon and text block. The side display
-- is reserved for a level-up link, not automatic spellbook notifications.
local function bindSkill(f,entry)
    M.learnIcon(f,false,entry.icon)
    M.noticeText(f.nameLine,entry.name,272)
    local name=f.nameLine:GetText()
    local _,_,line1,line2=string.find(name,"^([^\n]+)\n(.+)$")
    local width=math.max(DFUI.MeasureWidth(f.caption:GetText(),f.caption),
        DFUI.MeasureWidth(line1 or name,f.nameLine),DFUI.MeasureWidth(line2,f.nameLine))
    f.content:SetWidth(36+10+width)
    f.nameLine:ClearAllPoints()
    f.nameLine:SetPoint("BOTTOMLEFT",f.icon,"BOTTOMRIGHT",10,line2 and -5 or 4)
end

-- 0.5 in, 1.8 end delay, 1.8 hide delay, 0.5 out, 0.5 frame fade.
M.skillDuration=5.1
function P.skill(e,t)
    local f,q=e.host,e.data
    if e.preview and t==0 then q.index,q.start,q.bound=1,0,nil end
    if not e.preview and banner and banner:IsShown() then
        -- Sharing the level-up anchor must not consume a notification.
        f:SetAlpha(0)
        q.waiting=true
        return
    end
    if q.waiting then q.start,q.waiting=t,nil end
    local age=t-q.start
    if age>=M.skillDuration then
        if not q[q.index+1] then f:SetAlpha(0) return true end
        q.index,q.start,age=q.index+1,t,0
    end
    if q.bound~=q.index then
        bindSkill(f,q[q.index])
        q.bound=q.index
    end
    f:SetAlpha(M.unit((M.skillDuration-age)/.5))
    f.content:SetAlpha(M.unit(age/.5)*M.unit((4.6-age)/.5))
    local h=math.max(.1,103*M.unit((age-.25)/.15))
    local shadow=M.sprite(e,1,12017,326,h,0,-36+h/2,age>.25 and .6 or 0)
    shadow:SetDrawLayer("BACKGROUND")
    local w=math.max(.1,418*M.unit(age/.5))
    for i=2,3 do
        local bar=M.sprite(e,i,12005,w,7,0,i==2 and 32.5 or -32.5,age>0 and 1 or 0)
        bar:SetDrawLayer("BORDER")
    end
end

local function learnedSkill(name,icon)
    local f=notices.skill[1]
    if not f then
        f=M.learnPanel(UIParent,false)
        notices.skill[1]=f
        f:SetFrameStrata("HIGH")
        f:SetPoint("TOP",UIParent,"TOP",0,-190)
    end
    local active=f.dfEffects and f.dfEffects.notice
    local q=active and active.data
    if q then
        for i=q.index,table.getn(q) do
            if q[i].name==name then return f end
        end
        table.insert(q,{name=name,icon=icon})
    else
        f:Show()
        M.layoutNotices()
        M.play(f,"notice",nil,P.skill,{index=1,start=0,{name=name,icon=icon}},hideBanner)
    end
    return f
end

function M.learned(kind,name,icon)
    if not M.enabled or not name or name=="" then return end
    icon=icon or "Interface\\Icons\\INV_Scroll_03"
    if kind=="skill" then return learnedSkill(name,icon) end
    local pool=notices.recipe
    local oldest,first
    for i=1,3 do
        local f=pool[i]
        if not f or not f:IsShown() then
            first=first or i
        elseif f.learnName==name then return f
        elseif not oldest or f.since<pool[oldest].since then oldest=i end
    end
    local slot=first or oldest
    local f=pool[slot]
    if not f then
        f=M.learnPanel(UIParent,true)
        pool[slot]=f
        f:SetFrameStrata("HIGH")
    end
    M.stop(f,"notice")
    f.learnName,f.since=name,GetTime()
    M.noticeText(f.nameLine,name,182)
    M.learnIcon(f,true,icon)
    f:Show()
    M.layoutNotices()
    M.play(f,"notice",5.55,P.recipe,nil,hideBanner)
    return f
end

-- 1.12 sends a localized CHAT_MSG_SYSTEM receipt. A recipe list refresh alone
-- cannot distinguish learning from search, expanding categories or switching tabs.
local recipeFormat,recipePattern
function M.recipeName(msg)
    local fmt=ERR_LEARN_RECIPE_S
    if not M.enabled or type(fmt)~="string" or type(msg)~="string" then return end
    if recipeFormat~=fmt then
        recipeFormat=fmt
        fmt=string.gsub(fmt,"%%1%$s","%%s")
        local first,last=string.find(fmt,"%s",1,true)
        if not first or fmt=="%s" then recipePattern=nil return end
        local function literal(s)
            return string.gsub(s,"([%%%(%)%.%+%-%*%?%[%]%^%$])","%%%1")
        end
        recipePattern="^"..literal(string.sub(fmt,1,first-1)).."(.+)"..literal(string.sub(fmt,last+1)).."$"
    end
    if not recipePattern then return end
    local _,_,name=string.find(msg,recipePattern)
    if not name then return end
    name=string.gsub(name,"|c%x%x%x%x%x%x%x%x","")
    name=string.gsub(name,"|r","")
    name=string.gsub(name,"|H.-|h%[(.-)%]|h","%1")
    if string.find(name,"%S") then return name end
end
