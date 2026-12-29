setfenv(1,DFUI:GetEnv())
-- Dragonflight metal frame + C60 artwork. All sizes are UI units.
local XP, art = DFUI.XPTracker, DFUI.XPArt
local T = DFUI.Typography
local L, number, pct, fmt = XP.labels, XP.Number, XP.Percent, string.format

local function point(node, edge, relative, anchor, x, y)
    node:ClearAllPoints()
    node:SetPoint(edge, relative, anchor, x, y)
end

local function place(node, parent, x, y, width, height)
    node:SetWidth(width)
    node:SetHeight(height)
    point(node, "TOPLEFT", parent, "TOPLEFT", x, -y)
    return node
end

local function sprite(parent, layer, id, top, bottom)
    local a = art[id]
    local tex = parent:CreateTexture(nil, layer)
    tex:SetTexture(a[1])
    local dv = a[5] - a[4]
    tex:SetTexCoord(a[2], a[3], a[4] + dv*(top or 0), a[4] + dv*(bottom or 1))
    return tex
end

local function backing(parent, x, y, w, h, r, g, b, a)
    local node = parent:CreateTexture(nil,"BACKGROUND")
    node:SetTexture("Interface\\Buttons\\WHITE8X8")
    node:SetVertexColor(r,g,b,a)
    return place(node,parent,x,y,w,h)
end

-- Keep the original atlas span under every segment, including the rounded
-- end caps. A turn-in and rested XP must never paint over the current value.
local function segment(tex, id, bar, w, from, to, cap)
    local x, width = w * from / cap, w * (to-from) / cap
    if width < 1 then tex:Hide() return end
    point(tex,"TOPLEFT",bar,"TOPLEFT",x,0)
    tex:SetPoint("BOTTOMLEFT",bar,"BOTTOMLEFT",x,0)
    tex:SetWidth(width)
    if id then
        local a = art[id]
        local du = (a[3]-a[2])/cap
        tex:SetTexCoord(a[2]+from*du,a[2]+to*du,a[4],a[5])
    end
    tex:Show()
end

function XP.Bar(bar)
    local s = {bar=bar, ready=0, count=0, pending=0, todo=0, unknown=0, missing=0, ticks={}}
    -- Native value is still exposed to the layout editor. Atlas regions are
    -- drawn separately because StatusBar cannot crop a subtexture on 1.12.
    bar:SetStatusBarColor(0,0,0,0)
    s.bg = sprite(bar,"BACKGROUND",39223)
    s.bg:SetAllPoints(bar)
    s.gain = bar:CreateTexture(nil,"BORDER")
    s.gain:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    s.gain:SetVertexColor(.95,.68,1)
    s.rested = sprite(bar,"BORDER",39235)
    s.fill = sprite(bar,"ARTWORK",39226)
    s.turnin = sprite(bar,"ARTWORK",39231)
    for i=1,19 do
        local tick=sprite(bar,"ARTWORK",39224)
        tick:SetVertexColor(1,1,1,.66)
        s.ticks[i]=tick
    end
    s.edge = sprite(bar,"OVERLAY",39236)
    s.edge:SetAllPoints(bar)
    s.pip = sprite(bar,"OVERLAY",39238)
    bar.xpDisplay=s
    return s
end

function XP.Resize(s)
    local db=DFUI.tempDB.Xprep
    local w,h=db.xpBarWidth,db.xpBarHeight
    s.width,s.height=w,h
    s.bar:SetWidth(w)
    s.bar:SetHeight(h)
    for i,tick in ipairs(s.ticks) do
        tick:SetWidth(math.max(1,math.floor(h*2/9+.5)))
        tick:SetHeight(math.max(2,math.floor(h*5/9+.5)))
        point(tick,"CENTER",s.bar,"LEFT",w*i/20,0)
    end
    s.pip:SetWidth(math.max(8,h*17/18))
    s.pip:SetHeight(math.max(10,h*21/18))
end

function XP.Paint(s)
    local cap,cur,w=s.cap,s.value,s.width
    local done=math.min(cap,cur+s.ready)
    segment(s.fill,39226,s.bar,w,0,s.gainFrom or cur,cap)
    segment(s.gain,nil,s.bar,w,s.gainFrom or cur,cur,cap)
    segment(s.turnin,39231,s.bar,w,cur,done,cap)
    segment(s.rested,39235,s.bar,w,done,math.min(cap,done+s.rest),cap)
    point(s.pip,"CENTER",s.bar,"LEFT",w*cur/cap,0)
end

local function font(parent, face, size, r, g, b)
    local fs=parent:CreateFontString(nil,"OVERLAY")
    fs:SetFont(face,size,"OUTLINE")
    if r then fs:SetTextColor(r,g,b) else fs:SetTextColor(unpack(T.warm)) end
    fs:SetShadowColor(0,0,0,1)
    fs:SetShadowOffset(1,-1)
    return fs
end

local function length(fs)
    return fs:GetStringWidth() or 0
end
local function put(fs, text)
    if fs.xpLast ~= text then
        fs:SetText(text)
        fs.xpLast=text
        if fs.xpWidth then
            if fs.xpSmall then fs:SetFont(fs.xpFace,fs.xpSize,"OUTLINE") fs.xpSmall=nil end
            local w=length(fs)
            if w>fs.xpWidth then
                fs:SetFont(fs.xpFace,math.max(9,math.floor(fs.xpSize*fs.xpWidth/w)),"OUTLINE")
                fs.xpSmall=true
            end
        end
    end
end

local function duration(minutes)
    if not minutes then return "—" end
    if minutes<60 then return fmt(L.minutes,minutes) end
    return fmt(L.hours,math.floor(minutes/60),math.mod(minutes,60))
end

local function spaceAbove(s)
    local top=s.bar:GetTop()
    if not top then return 500 end
    local unit=(s.bar:GetEffectiveScale() or 1)/(UIParent:GetEffectiveScale() or 1)
    return (UIParent:GetHeight() or 768)-top*unit
end

function XP.Caption(s)
    local h=CreateFrame("Frame",nil,s.bar)
    h:Hide()
    h:SetAllPoints(s.bar)
    s.caption=h
    h.progress=font(h,DFUI.Typography.face,12)
    h.bonus=font(h,DFUI.Typography.face,12,unpack(T.blue))
    h.eta=font(h,DFUI.Typography.face,12)
    h.mobs=font(h,DFUI.Typography.face,12)
    h.clock=sprite(h,"OVERLAY",37849)
    h.skull=sprite(h,"OVERLAY",39469)
    h.fields={h.progress,h.bonus,h.eta,h.mobs}
end

function XP.Font(s)
    local db=DFUI.tempDB.Xprep
    local h,face,size=s.caption,GetFontPath(db.barFont),db.xpBarTextSize
    for _,f in ipairs(h.fields) do f:SetFont(face,size,"OUTLINE") end
    h.clock:SetWidth(size*1.28) h.clock:SetHeight(size*1.4)
    h.skull:SetWidth(size*1.5) h.skull:SetHeight(size*1.5)
    point(h.bonus,"LEFT",h.progress,"RIGHT",9,0)
    point(h.clock,"RIGHT",h.eta,"LEFT",-3,0)
    point(h.skull,"RIGHT",h.mobs,"LEFT",-2,0)
end

local function header(s, eta)
    local h,size=s.caption,DFUI.tempDB.Xprep.xpBarTextSize
    local edge,y="TOP",size*.65+4
    if spaceAbove(s)<size*1.6+5 then edge,y="BOTTOM",-y end
    point(h.progress,"LEFT",s.bar,edge.."LEFT",3,y)
    point(h.eta,"RIGHT",s.bar,edge.."RIGHT",-3,y)
    put(h.progress,"|cffffd46b"..fmt(L.level,s.level).."|r  "..pct(s.value,s.cap))
    put(h.bonus,s.rest>=s.left and L.full or L.rested)
    put(h.mobs,number(s.kills))
    put(h.eta,duration(eta))
    -- Preserve current progress first on narrow bars, then kills and ETA.
    local room=s.width-16-length(h.progress)
    local killWidth=length(h.mobs)+size*1.5+6
    local etaWidth=length(h.eta)+size*1.28+14
    if eta and room>=etaWidth+killWidth then
        h.eta:Show() h.clock:Show()
        point(h.mobs,"RIGHT",h.clock,"LEFT",-10,0)
        room=room-etaWidth
    else
        h.eta:Hide() h.clock:Hide()
        point(h.mobs,"RIGHT",s.bar,edge.."RIGHT",-3,y)
    end
    if room>=killWidth then
        h.mobs:Show() h.skull:Show()
        room=room-killWidth
    else
        h.mobs:Hide() h.skull:Hide()
        room=0
    end
    if s.rest>0 and room>=length(h.bonus)+10 then h.bonus:Show() else h.bonus:Hide() end
end

local gold,blue,green,muted,rowColor=T.pale,T.blue,T.green,T.hint,T.warm
local violet={.87,.63,1}
local function label(p,x,y,size,color,text,width,right)
    local face=DFUI.Typography.face
    local fs=font(p,face,size,unpack(color or rowColor))
    fs.xpFace,fs.xpSize,fs.xpWidth=face,size,width
    fs:SetPoint(right and "RIGHT" or "LEFT",p,"TOPLEFT",x,-y)
    if text then put(fs,text) end
    return fs
end
local function icon(p,id,x,y,w,h)
    return place(sprite(p,"ARTWORK",id),p,x,y,w,h)
end
local function divider(p,y)
    return icon(p,39631,26,y-6,368,12)
end
local function entry(p,y,name,color,per)
    label(p,26,y,16,rowColor,name,133)
    local n=label(p,per and 324 or 394,y,17,color,nil,per and 161 or 213,true)
    if per then n.share=label(p,394,y,16,per,nil,65,true) end
    return n
end

-- Only allocate the extra turn-in block the first time it is needed.
local function tasks(p)
    local q=CreateFrame("Frame",nil,p)
    place(q,p,0,283,420,114)
    for _,v in ipairs({{19,28075},{50,25059}}) do
        icon(q,v[2],24,v[1]-12,24,24)
    end
    q.readyText=label(q,51,19,16,rowColor,nil,185)
    q.pendingText=label(q,51,50,16,muted,nil,185)
    q.ready=label(q,324,19,17,green,nil,87,true)
    q.pending=label(q,324,50,17,rowColor,nil,87,true)
    q.readyPct=label(q,394,19,16,green,nil,68,true)
    q.pendingPct=label(q,394,50,16,rowColor,nil,68,true)
    backing(q,26,66,368,31,.18,.34,.12,.24)
    label(q,26,81,16,rowColor,L.after,140)
    q.result=label(q,394,81,16,rowColor,nil,224,true)
    divider(q,109)
    p.quests=q
    return q
end

local function createPanel(s)
    local p=CreateFrame("Frame",nil,UIParent)
    p:Hide()
    p:SetFrameStrata("DIALOG")
    p:SetMovable(true)
    p:SetClampedToScreen(true)
    p:SetWidth(420)
    p:RegisterForDrag("LeftButton")
    s.panel=p
    local bg=backing(p,2,2,416,428,.025,.037,.055,.98)
    local grain=sprite(p,"BORDER",16934)
    grain:SetAllPoints(bg) grain:SetVertexColor(.8,.9,1,.6)
    local cloud=sprite(p,"BORDER",23534)
    cloud:SetAllPoints(bg) cloud:SetVertexColor(1,1,1,.23)
    p.bg=bg
    local edge=DFUI.ApplyDiamondMetalBorder(p,{cornerSize=33,overhang=3,levelOffset=1})
    place(sprite(edge,"OVERLAY",16797),edge,48,-21,324,49)
    local footer=sprite(edge,"OVERLAY",16796)
    footer:SetWidth(324) footer:SetHeight(49) footer:SetPoint("CENTER",edge,"BOTTOM",0,2)
    local banner=sprite(p,"BORDER",27210,.305,.628)
    place(banner,p,6,6,408,73)
    banner:SetVertexColor(.73,.77,.8,.42)
    icon(p,18095,18,15,55,55)
    p.level=label(p,81,43,21,gold,nil,151)
    label(p,394,28,14,rowColor,L.eta,150,true)
    p.eta=label(p,394,52,18,gold,nil,132,true)
    local clock=sprite(p,"ARTWORK",37849)
    clock:SetPoint("RIGHT",p.eta,"LEFT",-5,0)
    clock:SetWidth(22) clock:SetHeight(24)
    divider(p,79)
    p.current=entry(p,104,L.current,nil,violet)
    p.left=entry(p,135,L.left,gold,gold)
    p.reserve=entry(p,166,L.reserve,blue,blue)
    divider(p,196)
    label(p,26,225,18,gold,L.mobs,220)
    p.kills=label(p,394,225,21,gold,nil,115,true)
    local skull=sprite(p,"ARTWORK",39469)
    skull:SetWidth(27) skull:SetHeight(27) skull:SetPoint("RIGHT",p.kills,"LEFT",-5,0)
    p.each=label(p,26,257,14,muted,nil,190)
    p.coverage=label(p,394,257,14,blue,nil,170,true)
    divider(p,283)

    local stats=CreateFrame("Frame",nil,p)
    stats:SetWidth(420) stats:SetHeight(150)
    stats:SetPoint("BOTTOM",p,"BOTTOM",0,0)
    p.rate=entry(stats,23,L.rate)
    p.earned=entry(stats,53,L.earned)
    p.duration=entry(stats,83,L.duration)
    backing(stats,26,107,368,1,.7,.58,.37,.34)
    icon(stats,10557,60,118,15,20)
    icon(stats,10362,284,118,15,20)
    p.pin=label(stats,79,128,14,muted,nil,93)
    label(stats,186,128,14,muted,L.drag,90)
    label(stats,303,128,14,muted,L.settings,90)
    backing(stats,174,127,3,3,.66,.53,.33,1)
    backing(stats,272,127,3,3,.66,.53,.33,1)
    p:SetScript("OnMouseDown",function()
        p.dragged=nil
        if arg1=="RightButton" then s.click() end
    end)
    p:SetScript("OnMouseUp",function()
        if arg1=="LeftButton" and not p.dragged and s.pinned then s.close() end
    end)
    p:SetScript("OnDragStart",function()
        if s.pinned and not s.fighting then
            p.moving,p.dragged=true,true
            p:StartMoving()
        end
    end)
    local function finish()
        if p.moving then
            p:StopMovingOrSizing()
            p.moving=nil
            p.placed=true
        end
    end
    p:SetScript("OnDragStop",finish)
    p:SetScript("OnHide",finish)
    p.finish=finish
    return p
end

local function anchor(s, height)
    local p=s.panel
    local scale=math.min(1,((UIParent:GetHeight() or 768)-22)/height,((UIParent:GetWidth() or 1024)-22)/420)
    if scale<=0 then scale=1 end
    p:SetScale(scale)
    if p.placed or p.moving then return end
    local above=spaceAbove(s)
    local gap=DFUI.tempDB.Xprep.xpBarTextSize+16
    if above>=height*scale+gap or above>(UIParent:GetHeight() or 768)*.5 then
        point(p,"BOTTOM",s.bar,"TOP",0,gap/scale)
    else
        point(p,"TOP",s.bar,"BOTTOM",0,-gap/scale)
    end
end

local function preview(s, q)
    local cap=s.cap
    local count,pending=s.count+s.unknown,s.todo+s.missing
    put(q.readyText,L.ready.."  "..fmt(L.count,count))
    put(q.pendingText,L.pending.."  "..fmt(L.count,pending))
    put(q.ready,s.unknown>0 and L.unknown or "+"..number(s.ready))
    put(q.pending,s.missing>0 and L.unknown or number(s.pending))
    put(q.readyPct,s.unknown>0 and "" or "+"..pct(s.ready,cap))
    put(q.pendingPct,s.missing>0 and "" or pct(s.pending,cap))
    if s.unknown>0 then
        put(q.result,L.unknown)
    elseif s.ready>=s.left then
        put(q.result,"|cff66ff66"..L.ding.."|r")
    else
        local mobs=XP.Kills(s.level,s.left-s.ready,s.rest)
        put(q.result,"|cff66ff66"..pct(s.value+s.ready,cap).."|r  ·  "..fmt(L.more,number(mobs)))
    end
end

local function detail(s)
    local p=s.panel
    local expanded=s.count+s.unknown>0
    local height=expanded and 548 or 434
    if p.expanded~=expanded then
        p.expanded=expanded
        p:SetHeight(height)
        p.bg:SetHeight(height-4)
        if p.quests then if expanded then p.quests:Show() else p.quests:Hide() end end
    end
    if expanded then preview(s,p.quests or tasks(p)) end
    anchor(s,height)
    p:EnableMouse(s.pinned and not s.fighting or false)
    put(p.pin,s.pinned and L.unpin or L.pin)
    put(p.level,fmt(L.level,s.level).." → "..fmt(L.level,s.level+1))
    put(p.current,number(s.value).." / "..number(s.cap))
    put(p.current.share,pct(s.value,s.cap))
    put(p.left,number(s.left))
    put(p.left.share,pct(s.left,s.cap))
    put(p.reserve,number(s.rest))
    put(p.reserve.share,pct(s.rest,s.cap))
    put(p.kills,fmt(L.kills,number(s.kills)))
    local each=number(s.normal)
    local bonus=L.none
    if s.rest>0 then
        if s.rest>=s.left then
            each=each.." × 2 = |cff99d9ff"..number(2*s.normal).."|r"
            bonus=fmt(L.through,s.level+1)
        else
            each=each.." / "..number(s.normal*2)
            bonus=L.partial
        end
    end
    put(p.each,fmt(L.per,each))
    put(p.coverage,bonus)
    put(p.earned,number(s.earned))
end

function XP.Draw(s, clockOnly)
    if not s.visible or not s.start then return end
    local elapsed,rate,eta=XP.Clock(s)
    if s.caption:IsShown() and (not clockOnly or eta~=s.lastEta) then header(s,eta) end
    s.lastEta=eta
    if s.open then
        local p=s.panel or createPanel(s)
        if not clockOnly then detail(s) end
        put(p.eta,duration(eta))
        put(p.rate,rate>0 and number(rate).." / "..L.hour or "—")
        put(p.duration,elapsed<60 and fmt(L.seconds,math.floor(elapsed)) or duration(math.floor(elapsed/60)))
        if not p:IsShown() then p:Show() end
    end
end
