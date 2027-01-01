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

local function cast(e,t)
    if not valid(e) then return true end
    local a=e.data
    local w=e.host:GetWidth()
    local p=M.unit((e.preview and t or GetTime()-a.start)/a.length)
    if a.channel then p=1-p end
    M.sprite(e,1,22225,w,w,0,0,.85)
    local fill=M.sprite(e,2,22223,math.max(.1,w*p),w,(p-1)*w/2,0,.8)
    fill:SetTexCoord((1-p)*98/128,98/128,0,92/128)
end

local function result(e,t)
    if not valid(e) then return true end
    local w=e.host:GetWidth()
    if e.data.failed then
        M.sprite(e,1,22230,w,w,0,0,1-M.unit((t-.45)/.25))
    else
        local size=math.max(1,w*2.2*(1-(1-t/.5)^2))
        M.sprite(e,1,22224,size,size,0,0,1-M.unit((t-.26)/.24))
    end
end

local function reticle(e,t)
    if not valid(e) or (not e.preview and not SpellIsTargeting()) then return true end
    local w=e.host:GetWidth()
    M.sprite(e,1,22234,w,w)
    local tex=M.sprite(e,2,22235,w,w,0,0,.72)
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

M.preview.cast,M.preview.result,M.preview.proc,M.preview.reticle=cast,result,proc,reticle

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
    local current,aim,shadow,request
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
                    M.play(btn,"cooldown",.75,M.preview.cooldown,a)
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
        for btn,a in pairs(index) do
            M.stop(btn,"cooldown")
            pending[btn],a.ends=nil,nil
        end
        nextDue=nil
        clock:SetScript("OnUpdate",nil)
    end
    local function reset()
        M.resetCooldowns()
        for btn in pairs(index) do
            M.stop(btn,"cast") M.stop(btn,"proc") M.stop(btn,"reticle")
            index[btn],triggers[btn]=nil,nil
        end
        current,aim,request=nil,nil,nil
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
            local a=find(nil,slot)
            if a then request={action=a,time=GetTime()} end
        end
    end)
    N:After(_G,"UseAction",function(slot)
        local a=request and request.action
        if a and a.slot==slot and ground[a.name] and SpellIsTargeting() then
            aim=a
            M.play(a.btn,"reticle",nil,reticle,a)
        end
    end)
    local function begin(name,ms,channel)
        clearAim()
        if current then M.stop(current.btn,"cast") current=nil end
        local a=request and GetTime()-request.time<.75 and request.action
        request=nil
        if not a or a.name~=name then a=find(name) end
        if not a or not ms or ms<=0 then return end
        current=a
        a.channel,a.start,a.length,a.failed=channel,GetTime(),ms/1000,nil
        M.play(a.btn,"cast",a.length+1,cast,a)
    end
    local function finish(failed)
        local a=current
        current=nil
        if not a then return end
        M.stop(a.btn,"cast")
        if failed=="cancel" or GetTime()>a.start+a.length+1 then return end
        a.failed=failed
        M.play(a.btn,"cast",failed and .7 or .5,result,a)
    end
    local f=CreateFrame("Frame")
    for _,ev in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_DEAD","PLAYER_ALIVE",
        "ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","UPDATE_BONUS_ACTIONBAR","SPELLS_CHANGED",
        "ACTIONBAR_UPDATE_USABLE","ACTIONBAR_UPDATE_COOLDOWN","PLAYER_TARGET_CHANGED","PLAYER_AURAS_CHANGED",
        "SPELLCAST_START","SPELLCAST_CHANNEL_START","SPELLCAST_CHANNEL_UPDATE","SPELLCAST_DELAYED",
        "SPELLCAST_STOP","SPELLCAST_CHANNEL_STOP","SPELLCAST_INTERRUPTED","SPELLCAST_FAILED"}) do f:RegisterEvent(ev) end
    f:SetScript("OnEvent",function()
        if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_DEAD" then reset() return end
        if not M.enabled then return end
        if event=="SPELLCAST_START" then begin(arg1,tonumber(arg2),false)
        elseif event=="SPELLCAST_CHANNEL_START" then begin(arg2,tonumber(arg1),true)
        elseif event=="SPELLCAST_DELAYED" or event=="SPELLCAST_CHANNEL_UPDATE" then
            if current and tonumber(arg1) and tonumber(arg1)>0 then
                if event=="SPELLCAST_DELAYED" then current.length=current.length+arg1/1000
                else current.start=GetTime()+arg1/1000-current.length end
                M.play(current.btn,"cast",math.max(.1,current.start+current.length-GetTime()+1),cast,current)
            end
        elseif event=="SPELLCAST_INTERRUPTED" then finish(true)
        elseif event=="SPELLCAST_FAILED" then
            local p=DFUI_Libs.libpredict
            if current and not current.channel and not (p and p.IsRejectedRepeat and p:IsRejectedRepeat()) then finish("cancel") end
        elseif event=="SPELLCAST_STOP" or event=="SPELLCAST_CHANNEL_STOP" then
            if current and current.channel==(event=="SPELLCAST_CHANNEL_STOP") then
                finish(GetTime()+.12<current.start+current.length and "cancel" or nil)
            end
        elseif event=="ACTIONBAR_UPDATE_COOLDOWN" then cooldowns()
        elseif event=="PLAYER_AURAS_CHANGED" then aura() refresh()
        elseif event=="ACTIONBAR_UPDATE_USABLE" or event=="PLAYER_TARGET_CHANGED" then refresh()
        elseif event=="ACTIONBAR_SLOT_CHANGED" then rebuild(tonumber(arg1))
        else rebuild() end
    end)
    M.rebuildButtons=rebuild
    rebuild()
end)
