-- Direct spell buttons only. A macro, an item or a matching icon alone
-- cannot tell us what the player is casting.
local M,N=DFUI.Motion,DFUI.Tweaks
local labels={
    enUS={"Overpower","Revenge","Execute","Riposte","Mongoose Bite","Counterattack","Hammer of Wrath","Shadow Trance","Shadow Bolt","Blizzard","Flamestrike","Volley","Rain of Fire","Hurricane","Distract","Flare"},
    zhCN={"压制","复仇","斩杀","还击","猫鼬撕咬","反击","愤怒之锤","暗影冥思","暗影箭","暴风雪","烈焰风暴","乱射","火焰之雨","飓风","扰乱","照明弹"},
    zhTW={"壓制","復仇","斬殺","還擊","貓鼬撕咬","反擊","憤怒之錘","暗影冥思","暗影箭","暴風雪","烈焰風暴","亂射","火焰之雨","颶風","擾亂","照明彈"},
    deDE={"Überwältigen","Rache","Hinrichten","Riposte","Mungobiss","Gegenangriff","Hammer des Zorns","Schattentrance","Schattenblitz","Blizzard","Flammenstoß","Salve","Feuerregen","Hurrikan","Ablenken","Leuchtfeuer"},
    esES={"Ultrapoder","Revancha","Ejecutar","Estocada","Mordedura de mangosta","Contraataque","Martillo de cólera","Trance de las Sombras","Descarga de las Sombras","Ventisca","Fogonazo","Lluvia","Lluvia de Fuego","Huracán","Distraer","Bengala"},
    frFR={"Fulgurance","Vengeance","Exécution","Riposte","Morsure de la mangouste","Contre-attaque","Marteau de courroux","Transe de l'ombre","Trait de l'ombre","Blizzard","Choc de flammes","Salve","Pluie de feu","Ouragan","Distraction","Fusée éclairante"},
    ruRU={"Превосходство","Реванш","Казнь","Ответный удар","Укус мангуста","Контратака","Молот гнева","Теневой транс","Стрела Тьмы","Снежная буря","Огненный столб","Град стрел","Огненный ливень","Гроза","Отвлечение","Осветительная ракета"},
    koKR={"제압","복수","마무리 일격","반격","살쾡이의 이빨","역습","천벌의 망치","어둠의 무아지경","어둠의 화살","눈보라","불기둥","연발 사격","불의 비","허리케인","혼란","섬광"},
}
local names=labels[GetLocale()] or labels.enUS
local reactive,ground={},{}
for i=1,7 do reactive[names[i]]=true end
-- Spanish clients use both Babble's Ultrapoder and the later Abrumar.
if GetLocale()=="esES" then reactive["Abrumar"]=true end
for i=10,16 do ground[names[i]]=true end
if GetLocale()=="zhCN" then ground["烈焰冲击"]=true end

local function valid(e)
    return e.preview or ActionButton_GetPagedID(e.host)==e.data.slot
end

-- 10.1 ActionButtonTemplate uses IconFrame-Mouseover for CheckedTexture.
-- The native button owns the checked state, including auto-repeat and paging.
local checkedPath=DFUI:GetInfoOrCons("tex").."motion\\15812-0-0.tga"
local function checked(texture,button)
    texture:SetTexture(checkedPath)
    -- The 46x45 region starts at the top left of a 45x45 button (2x atlas).
    texture:SetTexCoord(.5/128,89.5/128,.5/128,89.5/128)
    texture:SetBlendMode("BLEND")
    texture:ClearAllPoints()
    texture:SetAllPoints(button)
end

-- 15812 has a six-texel bevel from (5,11) to (11,5) on its 90px crop.
-- Follow that diagonal instead of cutting across it with a wide arc.
local function perimeter(p)
    local r=6/35
    local straight=1-r
    local side=straight*2+r*math.sqrt(2)
    local q=math.floor(p*4)
    local d=(p*4-q)*side
    local x,y
    if d<straight then x,y=d,1
    elseif d>side-straight then x,y=1,side-d
    else
        local step=(d-straight)/math.sqrt(2)
        x,y=straight+step,1-step
    end
    if q==1 then return y,-x end
    if q==2 then return -x,-y end
    if q==3 then return -y,x end
    return x,y
end

function M.preview.cast(e,t)
    if not valid(e) then return true end
    local a=e.data
    local length=a.length
    local elapsed=e.preview and t or GetTime()-a.start
    local p=M.unit(elapsed/length)
    local fade=a.finished and t or e.preview and math.max(0,t-length) or 0
    if a.finished then p=1 end
    if a and a.channel then p=1-p end
    local rim=M.layer(e,1)
    if not e.ready then
        checked(rim,e.host)
        local light=M.layer(e,2)
        light:SetTexture("Interface\\Cooldown\\star4")
        light:SetBlendMode("ADD")
        light:SetVertexColor(1,.8,.35)
        e.ready=true
    end
    local alpha=1-M.unit(fade/M.castFade)
    rim:SetAlpha((.7+.3*math.cos(4*math.pi*p))*alpha)
    rim:Show()
    local w=e.host:GetWidth()
    local x,y=perimeter(p)
    M.place(e.layers[2],w*.5,w*.5,x*w*.39,y*w*.39,alpha)
end
M.castFade=.24

local function reticle(e,t)
    if not valid(e) or (not e.preview and not SpellIsTargeting()) then return true end
    local w=e.host:GetWidth()
    M.sprite(e,1,22234,w,w)
    local tex=M.edge(e,2,"target")
    if not tex then return end
    M.place(tex,w,w,0,0,.72)
    -- Rotate the sampling window within the 130px highlight, not the button.
    local angle=t*2*math.pi/5
    local a,b=math.cos(angle)*43/256,math.sin(angle)*43/256
    local mid=65/256
    tex:SetTexCoord(mid-a+b,mid-a-b,mid-a-b,mid+a-b,mid+a+b,mid-a+b,mid+a-b,mid+a+b)
end

local function unlight(e) e.data.lit=nil end
local function proc(e,t)
    if not valid(e) then return true end
    local w=e.host:GetWidth()
    if t<.5 then
        local glow=M.sprite(e,1,457293,w*1.32,w*1.32,0,0,1-t/.5)
        glow:SetTexCoord(1/128,65/128,71/256,135/256)
        local spark=M.sprite(e,2,457293,w*(1+t),w*(1+t),0,0,1-t/.5)
        spark:SetTexCoord(1/128,79/128,1/256,69/256)
    elseif e.layers[1]:IsShown() then e.layers[1]:Hide() e.layers[2]:Hide() end
    local ants=M.sprite(e,3,457294,w*1.25,w*1.25,0,0,M.unit(t/.3))
    local frame=math.mod(math.floor(t/.01),22)
    local x,y=math.mod(frame,5)*48,math.floor(frame/5)*48
    ants:SetTexCoord(x/256,(x+48)/256,y/256,(y+48)/256)
end

M.preview.proc,M.preview.reticle=proc,reticle

-- The independent tracker also needs the same direct-spell identity check.
function M.inspectSpellButton(btn,scan)
    local slot=ActionButton_GetPagedID(btn)
    if not slot or slot<=0 or not HasAction(slot) or IsConsumableAction(slot) then return end
    local macro=GetActionText(slot)
    if macro and macro~="" then return end
    local icon=GetActionTexture(slot)
    if not icon then return end
    scan:SetAction(slot)
    local name,rank=scan:GetLine(1)
    if not name or name=="" then return end
    local id,book=DFUI_Libs.libspell:GetSpellIndex(name,rank)
    if id and GetSpellTexture(id,book)==icon then
        local _,_,prefix,digits=string.find(rank or "","^(.-)(%d+)$")
        return {btn=btn,slot=slot,name=name,icon=icon,prefix=prefix,rank=tonumber(digits),bookSlot=id}
    end
end
function M.reactiveSpell(name,shadow)
    return reactive[name] or name==names[9] and shadow
end
M.shadowTrance=names[8]

N:Login(function()
    if not DFUI.tempDB.Bars.enabled then return end
    local scan=DFUI_Libs.libtipscan:GetScanner("motion")
    local index,buttons={},N.Actions.buttons
    local aim,shadow,request,requestedAt,current
    -- Vanilla starts the model's white star in sequence 1. Keep the original
    -- swipe update, then retire only that final sequence on action buttons.
    local function endSwipe()
        local cd=this
        if cd.stopping~=1 then return end
        cd:Hide()
        -- Direct spells already have a deadline tracker. For items and macros
        -- only replace an actual native completion, never infer a spell.
        if not M.enabled or not M.cooldownOn or not cd.duration or cd.duration<=1.5 then return end
        local btn=cd:GetParent()
        if not buttons[btn] or index[btn] or not btn:IsVisible() then return end
        local slot=ActionButton_GetPagedID(btn)
        if not slot or slot<=0 or not HasAction(slot) then return end
        local start,length=GetActionCooldown(slot)
        if start and length and (length<=1.5 or start+length<=GetTime()) then
            M.play(btn,"cooldown",M.cooldownDuration,M.preview.cooldown,{slot=slot})
        end
    end
    for btn in pairs(buttons) do
        local t=btn:GetCheckedTexture()
        if t then checked(t,btn) end
        local name=btn:GetName()
        local cd=name and _G[name.."Cooldown"]
        if cd and cd:GetScript("OnUpdateModel") then
            DFUI.env.HookScript(cd,"OnUpdateModel",endSwipe)
        end
    end
    local triggers={}
    local function inspect(btn)
        return M.inspectSpellButton(btn,scan)
    end
    local function find(name,slot)
        local found
        for btn,a in pairs(index) do
            if (not slot or slot==a.slot) and (not name or name==a.name) and btn:IsVisible()
                and ActionButton_GetPagedID(btn)==a.slot then
                if found then return end
                found=a
            end
        end
        return found
    end
    local function light(a)
        local on=M.enabled and a.btn:IsVisible() and IsUsableAction(a.slot)
            and M.reactiveSpell(a.name,shadow)
        if on and not a.lit then M.play(a.btn,"proc",nil,proc,a,unlight)
        elseif not on and a.lit then M.stop(a.btn,"proc") end
        a.lit=on
    end
    local function aura()
        shadow=nil
        if not next(triggers) or not find(names[9]) then return end
        for i=1,32 do
            if not UnitBuff("player",i) then break end
            scan:SetUnitBuff("player",i)
            if scan:GetLine(1)==names[8] then shadow=true return end
        end
    end
    local function refresh()
        for _,a in pairs(triggers) do light(a) end
    end
    -- Track independent spell cooldowns only. A reset or a replaced slot is
    -- not a completion. Re-read the real cooldown when crossing its deadline.
    local pending,clock={},CreateFrame("Frame")
    local nextDue
    local function tickCooldowns()
        local now=GetTime()
        if nextDue and now<nextDue then return end
        nextDue=nil
        for btn,a in pairs(pending) do
            if now>=a.ends then
                local start,length=GetActionCooldown(a.slot)
                if now-a.ends<.5 and index[btn]==a and btn:IsVisible()
                    and ActionButton_GetPagedID(btn)==a.slot and GetActionTexture(a.slot)==a.icon
                    and start and length and (length<=1.5 or start+length<=now) then
                    M.play(btn,"cooldown",M.cooldownDuration,M.preview.cooldown,a)
                end
                pending[btn],a.ends=nil,nil
            elseif not nextDue or a.ends<nextDue then nextDue=a.ends end
        end
        if not nextDue then clock:SetScript("OnUpdate",nil) end
    end
    local function cooldowns()
        if not M.cooldownOn or not GetActionCooldown then return end
        local now=GetTime()
        for btn,a in pairs(index) do
            local start,length,enabled=GetActionCooldown(a.slot)
            if start and start>0 and length and length>1.5 and enabled==1 and start+length>now then
                M.stop(btn,"cooldown")
                a.ends=start+length
                pending[btn]=a
            elseif a.ends and now<a.ends-.04 then
                pending[btn],a.ends=nil,nil
            end
        end
        nextDue=nil
        tickCooldowns()
        if nextDue then clock:SetScript("OnUpdate",tickCooldowns) end
    end
    function M.resetCooldowns()
        for btn in pairs(buttons) do
            M.stop(btn,"cooldown")
            if pending[btn] then pending[btn].ends=nil pending[btn]=nil end
        end
        nextDue=nil
        clock:SetScript("OnUpdate",nil)
    end
    local function stopCast()
        if current then M.stop(current.btn,"cast") current=nil end
    end
    local function reset()
        stopCast()
        M.resetCooldowns()
        for btn in pairs(index) do
            M.stop(btn,"proc") M.stop(btn,"reticle")
            index[btn],triggers[btn]=nil,nil
        end
        aim,request=nil,nil
    end
    local function rebuild(changedSlot)
        local old=changedSlot and changedSlot>0 and find(nil,changedSlot)
        reset()
        if not M.enabled then return end
        for btn in pairs(buttons) do
            local a=inspect(btn)
            index[btn]=a
            -- Also cover a manual, in-place rank upgrade when automatic replacement is off.
            if old and old.btn==btn and a and a.slot==old.slot and a.name==old.name
                and a.prefix==old.prefix and a.rank and old.rank and a.rank>old.rank then
                M.rank(a.slot)
            end
            if a and (reactive[a.name] or a.name==names[9]) then triggers[btn]=a end
        end
        aura()
        refresh()
        cooldowns()
    end
    local function clearAim()
        if aim then M.stop(aim.btn,"reticle") aim=nil end
    end
    N:Before(_G,"UseAction",function(slot)
        request=nil
        clearAim()
        if M.enabled and not SpellIsTargeting() then
            request=find(nil,slot)
            requestedAt=GetTime()
        end
    end)
    N:After(_G,"UseAction",function(slot)
        local a=request
        if a and a.slot==slot and ground[a.name] and SpellIsTargeting() then
            aim=a
            M.play(a.btn,"reticle",nil,reticle,a)
        end
    end)
    local function beginCast(name,ms,channel)
        clearAim()
        stopCast()
        local a=request
        request=nil
        if not ms or ms<=0 or not name or name=="" then return end
        if not a or a.name~=name or GetTime()-requestedAt>.75 or not a.btn:IsVisible()
            or ActionButton_GetPagedID(a.btn)~=a.slot then a=find(name) end
        if not a then return end
        current=a
        a.start,a.length,a.channel,a.finished=GetTime(),ms/1000,channel,nil
        M.play(a.btn,"cast",a.length+1,M.preview.cast,a)
    end
    local function adjustCast(ms,channel)
        local a=current
        if not a or a.finished or a.channel~=channel or not ms or ms<0 then return end
        if channel then
            if ms==0 then stopCast() return end
            a.start=GetTime()+ms/1000-a.length
        else
            a.start=a.start+ms/1000
        end
        M.play(a.btn,"cast",math.max(.1,a.start+a.length-GetTime()+1),M.preview.cast,a)
    end
    local function endCast(channel)
        local a=current
        if not a or a.finished or a.channel~=channel then return end
        if not M.castOnTime(a.start+a.length) then stopCast() return end
        a.finished=true
        M.play(a.btn,"cast",M.castFade,M.preview.cast,a,function() current=nil end)
    end
    local f=CreateFrame("Frame")
    for _,ev in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_DEAD","PLAYER_ALIVE",
        "ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","UPDATE_BONUS_ACTIONBAR","SPELLS_CHANGED",
        "ACTIONBAR_UPDATE_USABLE","ACTIONBAR_UPDATE_COOLDOWN","PLAYER_TARGET_CHANGED","PLAYER_AURAS_CHANGED",
        "SPELLCAST_START","SPELLCAST_CHANNEL_START","SPELLCAST_DELAYED","SPELLCAST_CHANNEL_UPDATE",
        "SPELLCAST_STOP","SPELLCAST_CHANNEL_STOP","SPELLCAST_FAILED","SPELLCAST_INTERRUPTED"}) do f:RegisterEvent(ev) end
    f:SetScript("OnEvent",function()
        if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_DEAD" then reset() return end
        if not M.enabled then return end
        if event=="SPELLCAST_START" then beginCast(arg1,tonumber(arg2),false)
        elseif event=="SPELLCAST_CHANNEL_START" then beginCast(arg2,tonumber(arg1),true)
        elseif event=="SPELLCAST_DELAYED" then adjustCast(tonumber(arg1),false)
        elseif event=="SPELLCAST_CHANNEL_UPDATE" then adjustCast(tonumber(arg1),true)
        elseif event=="SPELLCAST_STOP" or event=="SPELLCAST_CHANNEL_STOP" then
            endCast(event=="SPELLCAST_CHANNEL_STOP")
        elseif event=="SPELLCAST_INTERRUPTED" then stopCast()
        elseif event=="SPELLCAST_FAILED" then
            local predictor=DFUI_Libs.libpredict
            if current and not current.channel and not (predictor and predictor.IsRejectedRepeat
                and predictor:IsRejectedRepeat()) then stopCast() end
        elseif event=="ACTIONBAR_UPDATE_COOLDOWN" then cooldowns()
        elseif event=="PLAYER_AURAS_CHANGED" then aura() refresh()
        elseif event=="ACTIONBAR_UPDATE_USABLE" or event=="PLAYER_TARGET_CHANGED" then refresh()
        elseif event=="ACTIONBAR_SLOT_CHANGED" then rebuild(tonumber(arg1))
        else rebuild() end
    end)
    M.rebuildButtons=rebuild
    rebuild()
end)
