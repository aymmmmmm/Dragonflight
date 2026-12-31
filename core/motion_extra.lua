-- Additional effects use the same renderers in the real UI and in /dftest.
-- All texture regions are listed in tests/motion_art.py. No game actions here.
local M=DFUI.Motion
local P=M.preview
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
    local face=DFUI.Typography and DFUI.Typography.face or STANDARD_TEXT_FONT
    local function line(height)
        local fs=f:CreateFontString(nil,"ARTWORK","GameFontNormalLarge")
        if face then fs:SetFont(face,height,"") end
        fs:SetShadowColor(0,0,0,1)
        fs:SetShadowOffset(1,-1)
        return fs
    end
    f.number=line(size)
    f.number:SetTextColor(1,.82,0)
    f.number:SetPoint("BOTTOM",f,"BOTTOM",0,5)
    f.reached=line(small)
    f.reached:SetTextColor(1,1,1)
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

-- A 1.12 texture has no mask. Move a narrow sampling window over the original
-- artwork, clipping it to the bar, including the join of the two crafting tiles.
local function wipe(e,t,craft)
    local w,h=e.host:GetWidth(),e.host:GetHeight()
    local count=craft and 2 or 1
    local p=M.unit(t/.5)
    local id=craft and 14352 or 14364
    local a=DFUI.MotionArt[id]
    local slice=math.min(a[2],math.max(5,h*2))
    local y=(a[2]-slice)*p
    for i=1,count do
        local layer=add(e,i,id,w/count,h,(i-(count+1)/2)*w/count,0,.95*(1-p^4),i-1)
        layer:SetTexCoord(.5/a[6],(a[1]-.5)/a[6],(y+.5)/a[7],(y+slice-.5)/a[7])
    end
end
function P.finish(e,t)
    wipe(e,t,false)
    local w=e.host:GetWidth()
    local p=M.unit(t/.5)
    add(e,2,14359,w*.55,23,-w*.18,38*p*p,1-p)
    add(e,3,14360,w*.61,37,w*.16,34*p*(2-p),1-p)
    add(e,4,14361,w*.52,18,0,14*p,M.unit((t-.22)/.08)*(1-p))
end
function P.craft(e,t) wipe(e,t,true) end
function P.channel(e,t)
    local w,h=e.host:GetWidth(),e.host:GetHeight()
    local p=M.unit(t/.5)
    local a=1-p*p
    add(e,1,14366,(.32+.68*p)*w,h+6,0,0,.75*a)
    add(e,2,14350,w*.52,h+9,(p-.5)*w*.44,0,a)
    for i=1,2 do
        local k=i==1 and 1 or -1
        local angle=k*p*math.pi/4
        local x,y=math.cos(angle)*.32,math.sin(angle)*.32
        local layer=add(e,i+2,14347+i,w*.36,h+9,k*w*(.24-.16*p),0,a)
        local r=DFUI.MotionArt[14347+i]
        local u,v=r[1]/r[6],r[2]/r[7]
        layer:SetTexCoord((.5-x+y)*u,(.5-x-y)*v,(.5-x-y)*u,(.5+x-y)*v,
            (.5+x+y)*u,(.5-x+y)*v,(.5+x-y)*u,(.5+x+y)*v)
    end
end
function M.finish(bar,mode,deadline)
    if not deadline or GetTime()<deadline-.1 or GetTime()>deadline+1 then return end
    M.play(bar,"finish",.5,mode=="channel" and P.channel or mode=="craft" and P.craft or P.finish)
end

function P.cooldown(e,t)
    if not e.preview and (not M.cooldownOn or ActionButton_GetPagedID(e.host)~=e.data.slot) then return true end
    local w=e.host:GetWidth()
    M.sprite(e,1,22210,w,w,0,0,1,t/.75):SetBlendMode("ADD")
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

-- Keep areaName and the native label text untouched. A transient copy carries
-- the last string only while the cursor leaves a region, never over a POI.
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
    local name=map.areaName
    if not M.enabled or not label or map.poiHighlight
        or (text and text~="" and (not name or name=="" or not string.find(text,name,1,true))) then
        if e and e.name then clearZone(e) end
        return
    end
    if not name or name=="" or not text or text=="" or not label:IsShown() then
        if not e or not e.name then return end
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
function P.expiry(e,t)
    if not e.preview then
        if not M.auraOn then return true end
        if e.data and (not e.host.dfTimedEnd or not e.host.timerStart or not e.host.timerDuration
            or math.abs(e.host.timerStart+e.host.timerDuration-e.data)>.15) then return true end
    end
    local w=e.host:GetWidth()
    local r=math.max(1,w*.08)
    local d=(w+r)/2
    local p=math.mod(t,1)
    local a=.7-.25*math.cos(t*math.pi*2)
    M.sprite(e,1,35433,w+4*r,w+4*r,0,0,.6*a)
    local id=35435+math.mod(math.floor(t),3)
    local x=.02+.68*p
    for i=1,4 do
        local k=math.mod(i,2)==1 and 1 or -1
        local side=i>2
        local layer=add(e,i+1,id,side and r or w+2*r,side and w or r,
            side and k*d or 0,side and 0 or k*d,a)
        if side then layer:SetTexCoord(.43,.57,1-x,1-x-.28)
        else layer:SetTexCoord(x,x+.28,.43,.57) end
    end
end
M.auraOn,M.cooldownOn=true,true
function M.expiry(btn,left,deadline)
    local e=btn.dfEffects and btn.dfEffects.expiry
    if not M.enabled or not M.auraOn or not left or left<=0 or left>3 then
        if e and e.draw then M.stop(btn,"expiry") end
        return
    end
    if e and e.draw and math.abs(e.start+e.duration-GetTime()-left)<.15 then
        e.data=deadline
        return
    end
    M.play(btn,"expiry",left,P.expiry,deadline)
end
