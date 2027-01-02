-- 1.12 has no AnimationGroup. A single clock owns only active visual layers.
-- Callers publish state first. Effects never defer clicks, combat events or data.
local M={enabled=true}
DFUI.Motion=M
local root=DFUI:GetInfoOrCons("tex").."motion\\"
M.edges=DFUI:GetInfoOrCons("tex").."edges\\"
-- The cast marker is centred on the measured value. The stock energy
-- spark has wide black margins, so its additive texture needs a wider box.
M.pipWidth=3
M.energySparkWidth=8
-- Bind once when the region is created. A reload can see the Lua files
-- before the client can resolve a new texture name.
function M.bindPip(t)
    t:SetWidth(M.pipWidth)
    if DFUI.TrySetTexture(t,M.edges.."pip.tga") then
        t:SetTexCoord(0,1,0,1)
        t:SetAlpha(.82)
        t:SetBlendMode("BLEND")
    else
        t:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        t:SetTexCoord(.25,.75,0,1)
        t:SetAlpha(1)
        t:SetBlendMode("ADD")
    end
end
-- LootFrame.xml uses one quality-tinted NameFrame under a neutral stroke.
local cardPath=M.edges.."loot-card.tga"
function M.rowPath()
    return DFUI.HUDTextureReady(cardPath) and cardPath or "Interface\\Buttons\\WHITE8X8"
end
-- Three 298x76 members, each with a one-pixel gutter. Shared by the real
-- window, HUD and settings samples. On a warm reload avoid a solid white stroke.
function M.lootCard(t,path,part)
    if path==cardPath then
        local y=1+78*part
        t:SetTexCoord(1/512,299/512,y/256,(y+76)/256)
    elseif part==1 then
        t:Hide()
    elseif part==2 then
        t:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    end
    if part==2 then
        t:SetBlendMode("ADD")
        t:SetAlpha(path==cardPath and .7 or .15)
    end
end
function M.lootTint(t,path,r,g,b)
    if path==cardPath then
        t:SetVertexColor(r or 1,g or 1,b or 1)
    elseif r then
        t:SetVertexColor(r,g,b,.12)
    else
        t:SetVertexColor(.06,.06,.06,.35)
    end
end
local driver=CreateFrame("Frame")
local playing={}
local function stop(e)
    playing[e]=nil
    for _,t in ipairs(e.layers) do t:Hide() end
    if e.cleanup then e.cleanup(e) end
    e.draw,e.cleanup,e.data=nil,nil,nil
    if not next(playing) then driver:SetScript("OnUpdate",nil) end
end

function M.stop(host,key)
    local e=host and host.dfEffects and host.dfEffects[key]
    if e and playing[e] then stop(e) end
end

local function render(e,age)
    local ok,done=pcall(e.draw,e,age)
    if not ok or done then
        stop(e)
        if not ok and DFUI.ReportError then DFUI:ReportError("Motion",done) end
    end
end

local function tick()
    local now=GetTime()
    for e in pairs(playing) do
        local age=now-e.start
        if (e.duration and age>=e.duration) or not e.host:IsVisible() then stop(e)
        else render(e,age) end
    end
end

function M.play(host,key,duration,draw,data,cleanup)
    if not host or not M.enabled then return end
    if not host.dfEffects then host.dfEffects={} end
    local e=host.dfEffects[key]
    if not e then
        e={host=host,layers={}}
        host.dfEffects[key]=e
    elseif playing[e] then stop(e) end
    e.duration,e.draw,e.data,e.cleanup=duration,draw,data,cleanup
    e.start=GetTime()
    if not next(playing) then driver:SetScript("OnUpdate",tick) end
    playing[e]=true
    render(e,0)
    return e
end

function M.clear()
    for e in pairs(playing) do stop(e) end
end
local targetEpoch=0
driver:RegisterEvent("PLAYER_LEAVING_WORLD")
driver:RegisterEvent("PLAYER_TARGET_CHANGED")
driver:SetScript("OnEvent",function()
    targetEpoch=targetEpoch+1
    if event=="PLAYER_LEAVING_WORLD" then M.clear() end
end)

function M.unit(x) return math.min(1,math.max(0,x)) end

-- Shade only the inside of the moving edge. Never resize the measured fill,
-- or put an opaque cap past the actual amount (especially absorbs and casts).
function M.tip(host,ratio,width,height,track,offsetY)
    local tip=host.dfValueTip
    if not ratio or ratio<=0 or ratio>=1 then
        if tip then tip:Hide() end
        return
    end
    local w,h=width or host:GetWidth(),height or host:GetHeight()
    if not w or not h then return end
    local x=w*ratio
    if x<1 or h<2 then
        if tip then tip:Hide() end
        return
    end
    if not tip then
        tip=host:CreateTexture(nil,"ARTWORK")
        tip.unavailable=not DFUI.TrySetTexture(tip,M.edges.."tip.tga")
        host.dfValueTip=tip
        if tip.unavailable then tip:Hide() end
    end
    if tip.unavailable then return end
    if tip.edgeX~=x or tip.edgeHeight~=h or tip.edgeWidth~=w or tip.edgeY~=offsetY then
        tip.edgeY=offsetY
        tip.edgeX,tip.edgeHeight,tip.edgeWidth=x,h,w
        tip:ClearAllPoints()
        tip:SetPoint("RIGHT",track or host,"LEFT",x,offsetY or 0)
        tip:SetWidth(math.min(x,h*.5))
        tip:SetHeight(h)
        tip:SetAlpha(math.min(1,x/3,(w-x)/2))
    end
    tip:Show()
end

-- Edge pages are precomposited through masks by tests/motion_edges.py.
function M.edge(e,n,key)
    local tex=M.layer(e,n)
    if tex.edgeKey~=key then
        tex.edgeMissing=not DFUI.TrySetTexture(tex,M.edges..key..".tga")
        if tex.edgeMissing then tex:Hide() end
        tex.edgeKey=key
        tex.motionID=nil
    end
    if not tex.edgeMissing then return tex end
end

-- Texture regions, never additional clickable frames. Reuse layers on replay.
function M.layer(e,n)
    local t=e.layers[n]
    if not t then
        t=e.host:CreateTexture(nil,"OVERLAY")
        t.motionParent=e.host
        e.layers[n]=t
    end
    return t
end

function M.place(t,w,h,x,y,alpha)
    t:SetWidth(w)
    t:SetHeight(h)
    t:ClearAllPoints()
    t:SetPoint("CENTER",t.motionParent,"CENTER",x or 0,y or 0)
    t:SetAlpha(M.unit(alpha or 1))
    t:Show()
    return t
end

-- Only the newly paged art needs a compatibility path. Clear a rejected
-- page explicitly, otherwise a recycled region may retain the last sprite.
local paged={[12005]=true,[12017]=true,[20885]=true,[20886]=true,[20887]=true,[20888]=true,
    [235399]=true,[23552]=true,[27221]=true,[5518]=true,[609618]=true}
function M.sprite(e,n,id,w,h,x,y,alpha,phase,part)
    local t=M.layer(e,n)
    local a=DFUI.MotionArt[id]
    part=part or 0
    local index=math.floor(M.unit(phase or 0)*a[5])
    if index>=a[5] then index=a[5]-1 end
    if t.motionID~=id or t.motionIndex~=index or t.motionPart~=part then
        local page=math.floor(index/a[4])
        if t.motionID~=id or t.motionPage~=page or t.motionPart~=part then
            local path=root..id.."-"..part.."-"..page..".tga"
            t.pageMissing=nil
            if not paged[id] then t:SetTexture(path)
            elseif not DFUI.TrySetTexture(t,path) then
                t.pageMissing=true
                if id==12005 or id==12017 then t:SetTexture(root.."397908-0-0.tga")
                elseif id==5518 or id==609618 then t:SetTexture(.055,.038,.02,.93)
                elseif id==23552 then t:SetTexture("Interface\\Cooldown\\star4")
                else t:SetTexture(nil) end
            end
            t.edgeKey=nil
        end
        t.motionID,t.motionPage,t.motionIndex,t.motionPart=id,page,index,part
        local cell=math.mod(index,a[4])
        local left,top=math.mod(cell,a[3])*a[1],math.floor(cell/a[3])*a[2]
        -- Sample inside the original cell to avoid the adjacent flipbook frame.
        t:SetTexCoord((left+.5)/a[6],(left+a[1]-.5)/a[6],(top+.5)/a[7],(top+a[2]-.5)/a[7])
    end
    if t.pageMissing then
        -- A warm reload can still see only the older level-up sheet.
        if id==12005 or id==12017 then
            if id==12005 then t:SetTexCoord(1/512,419/512,10/512,17/512)
            else t:SetTexCoord(1/512,327/512,19/512,122/512) end
            return M.place(t,w,h,x,y,alpha)
        end
        if id==5518 then return M.place(t,216,60,42,0,alpha) end
        if id==609618 then return M.place(t,258,70,0,0,alpha) end
        if id==23552 then
            t:SetTexCoord(0,1,0,1)
            t:SetBlendMode("ADD")
            return M.place(t,w*.52,h*.45,x,y,alpha)
        end
        t:Hide()
        return t
    end
    if id==23552 then t:SetBlendMode("BLEND") end
    return M.place(t,w,h,x,y,alpha)
end

local function outline(e,t)
    local b=e.host
    if t>0 and b.cast~=e.data then b.dfHighlightedCast=nil return true end
    M.sprite(e,1,32758,b:GetWidth()+40,b:GetHeight()+6,0,0,.58+.37*math.cos(t*math.pi))
end
function M.important(b,cast,on)
    if on and cast and b.dfHighlightedCast==cast then return end
    if b.dfHighlightedCast then M.stop(b,"important") end
    b.dfHighlightedCast=on and cast or nil
    if b.dfHighlightedCast then M.play(b,"important",nil,outline,cast) end
end

local function slash(e,t)
    local cat=e.data==19523
    M.sprite(e,1,e.data,cat and 31 or 52,cat and 49 or 52,0,0,1,t/e.duration)
end
function M.combo(frame)
    local _,class=UnitClass("player")
    M.play(frame,"combo",class=="DRUID" and 1 or .57,slash,class=="DRUID" and 19523 or 19975)
end

-- When the independent HUD counter is disabled, animate the newest
-- point on the target plate instead. Never infer a gain across targets.
local function plateSlash(e,t)
    local s=e.data
    if targetEpoch~=s.epoch or s.unit.serial~=s.serial or not s.unit.target then return true end
    local icon=M.sprite(e,1,s.id,16,16,0,0,1,t/e.duration)
    icon:ClearAllPoints()
    icon:SetPoint("CENTER",s.point,"CENTER",0,0)
end
function M.plateCombo(d,v,before)
    local same=d.target and v.dfPointEpoch==targetEpoch and v.dfPointSerial==d.serial
    v.dfPointEpoch,v.dfPointSerial=d.target and targetEpoch or nil,d.serial
    if not same or not before or v.comboCount<before then M.stop(v.markers,"slash")
    elseif v.comboCount>before and not (DFUI_ComboPoints and DFUI_ComboPoints:IsVisible()) then
        local _,class=UnitClass("player")
        local cat=class=="DRUID"
        M.play(v.markers,"slash",cat and 1 or .57,plateSlash,{unit=d,serial=d.serial,epoch=targetEpoch,
            point=v.points[v.comboCount],id=cat and 19523 or 19975})
    end
end

local function interrupt(e,t)
    -- Move only the highlight and spark. The live bar, its text and HUD anchor stay put.
    local x,y=0,0
    if t>=.15 and t<.20 then x,y=-1,1
    elseif t>=.20 and t<.25 then x,y=0,-1
    elseif t>=.25 and t<.30 then x,y=1,0 end
    M.sprite(e,1,14358,e.host:GetWidth()+24,e.host:GetHeight()+12,x,y,.72*(1-t)):SetDrawLayer("ARTWORK")
    local spark=M.layer(e,2)
    if t<.1 then
        M.sprite(e,2,18574,6,e.host:GetHeight()+12,e.data or 0,0,1-t*10):SetBlendMode("ADD")
    else spark:Hide() end
end
function M.interrupt(bar,x) M.play(bar,"interrupt",1,interrupt,x) end

local function complete(e,t)
    local row=e.host
    local k=math.max(0,1-math.abs(t/.15-1))
    local size=16*(1+.2*k)
    row.check:SetWidth(size)
    row.check:SetHeight(size)
    local glow=M.sprite(e,1,24236,size,size,0,0,k)
    glow:ClearAllPoints()
    glow:SetPoint("CENTER",row.check,"CENTER",0,0)
    local expansion=1-M.unit((t-.1)/.66)
    local w=math.max(1,math.min(180,row:GetWidth())*(1-expansion*expansion))
    local strip=M.sprite(e,2,23720,w,row:GetHeight()+4,0,0,.52*(1-M.unit((t-.33)/.58)))
    strip:ClearAllPoints()
    strip:SetPoint("LEFT",row.text,"LEFT",-2,0)
end
local function resetCheck(e)
    e.host.check:SetWidth(16)
    e.host.check:SetHeight(16)
end
function M.quest(row,quest,done)
    local id=quest.id and quest.id~=0 and quest.id or quest.name
    local same=row.dfQuest==id and row:IsVisible()
    if not same or not done then M.stop(row,"quest")
    elseif not row.dfDone or (quest.ready and not row.dfReady) then M.play(row,"quest",.91,complete,nil,resetCheck) end
    row.dfQuest,row.dfDone,row.dfReady=id,done,quest.ready
end

local function sweep(e,t)
    -- The 1128px source is split horizontally for 512px clients.
    local xp=e.host.xpDisplay
    local w,h=e.host:GetWidth()/3,e.host:GetHeight()
    if xp then h=h*9/13 end
    for i=1,3 do
        local light=M.sprite(e,i,e.data,w,h,(i-2)*w,0,.88*(1-M.unit((t-1)*2)),t,i-1)
        light:SetDrawLayer("ARTWORK")
        light:SetBlendMode("ADD")
    end
end
function M.sweep(bar,id) M.play(bar,"sweep",1.5,sweep,id) end

local function gain(e,t)
    local bar=e.host
    local id=e.data.id
    local w,h=bar:GetWidth(),bar:GetHeight()
    local right=math.min(w,w*e.data.ratio+1)
    local width=math.min(32.5,right)
    local light=M.sprite(e,1,id,width,h,right-width/2-w/2,0,1,t/.9)
    light:SetDrawLayer("ARTWORK")
    light:SetBlendMode("ADD")
    local n=light.motionIndex
    local x,y=math.mod(n,4)*114,math.floor(n/4)*20
    light:SetTexCoord((x+113.5-113*width/32.5)/512,(x+113.5)/512,(y+.5)/256,(y+19.5)/256)
end
-- Retail ReputationBar uses separate flares and fill sheets for ranks 1-3, 4 and 5-8.
function M.reputationArt(standing)
    if standing and standing>=1 and standing<=3 then return 20886,20885 end
    if standing==4 then return 20888,20887 end
    return 20882,20881
end
function M.reputation(bar,changed,standing,value,low,high)
    local flare,fill=M.reputationArt(standing)
    local last,rank=bar.dfWatchedValue,bar.dfStanding
    bar.dfWatchedValue,bar.dfStanding=value,standing
    if changed or not last or value<last then
        M.stop(bar,"sweep")
        M.stop(bar,"gain")
    elseif rank and standing and standing>rank then
        M.stop(bar,"gain")
        M.sweep(bar,fill)
    elseif value>last and high>low then
        M.play(bar,"gain",.9,gain,{id=flare,ratio=M.unit((value-low)/(high-low))})
    end
end

local classes={DRUID=17718,HUNTER=17722,MAGE=17723,PALADIN=17725,PRIEST=17726,
    ROGUE=17727,SHAMAN=17728,WARLOCK=17729,WARRIOR=17730}
local function commit(e,t)
    local size=e.host:GetWidth()*(1.8+M.unit(t/.5))
    M.sprite(e,1,e.data,size,size,0,0,(1-t/1.2)^2)
end
function M.talent(button)
    local _,class=UnitClass("player")
    if classes[class] then M.play(button,"talent",1.2,commit,classes[class]) end
end

-- Renderers shared with /dftest all. The demo owns its clock and hosts.
M.preview={outline=outline,slash=slash,interrupt=interrupt,complete=complete,
    sweep=sweep,gain=gain,commit=commit}

function M.lootOffset(row,remaining)
    local delay=math.min(.45,(row-1)*.09)
    local t=math.max(0,(1-remaining-delay)/(1-delay))
    return 100*t*t
end

-- Temporary accessibility switch, deliberately outside the saved profile.
if SlashCmdList then
    SLASH_DFUIMOTION1="/dfmotion"
    SlashCmdList.DFUIMOTION=function(msg)
        if msg=="aura on" or msg=="aura off" then
            M.auraOn=msg=="aura on"
        elseif msg=="cooldown on" or msg=="cooldown off" then
            M.cooldownOn=msg=="cooldown on"
            if M.resetCooldowns then M.resetCooldowns() end
        elseif msg=="off" or msg=="on" then
            M.enabled=msg=="on"
            if not M.enabled then M.clear() end
            if M.rebuildButtons then M.rebuildButtons() end
        end
        DEFAULT_CHAT_FRAME:AddMessage("DFUI  /dfmotion on | off   ["..(M.enabled and "ON" or "OFF")
            .."]   aura ["..(M.auraOn and "ON" or "OFF").."]   cooldown ["..(M.cooldownOn and "ON" or "OFF").."]")
    end
end
