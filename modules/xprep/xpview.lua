setfenv(1,DFUI:GetEnv())
-- Dragonflight metal frame + C60 artwork. All sizes are UI units.
local XP = DFUI.XPTracker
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

local function sprite(parent, layer, a)
    local tex = parent:CreateTexture(nil, layer)
    tex:SetTexture(a[1])
    tex:SetTexCoord(a[2],a[3],a[4],a[5])
    return tex
end

local function backing(parent, x, y, w, h, r, g, b, a)
    local node = parent:CreateTexture(nil,"BACKGROUND")
    node:SetTexture("Interface\\Buttons\\WHITE8X8")
    node:SetVertexColor(r,g,b,a)
    return place(node,parent,x,y,w,h)
end

-- Keep the original atlas span under every segment, including the rounded caps.
local function segment(tex, a, bar, w, from, to, cap)
    local x, width = w * from / cap, w * (to-from) / cap
    if width < 1 then tex:Hide() return end
    point(tex,"TOPLEFT",bar,"TOPLEFT",x,0)
    tex:SetPoint("BOTTOMLEFT",bar,"BOTTOMLEFT",x,0)
    tex:SetWidth(width)
    local du = (a[3]-a[2])/cap
    tex:SetTexCoord(a[2]+from*du,a[2]+to*du,a[4],a[5])
    tex:Show()
end

-- 10.1 GradualAnimatedStatusBar: 8 ms per UI unit, 28 flare frames in 0.9 s.
-- Keep the actual XP and rested boundary current underneath the moving light.
local FLARE,FRAMES,PEAK=.9,28,16
local function gainPosition(s,now)
    local t=math.min(1,(now-s.moveStart)/s.moveDuration)
    return s.gainTo-(s.gainTo-s.gainFrom)*(1-t)*(1-t)
end

function XP.StartGain(s,from)
    local now=GetTime()
    local phase=0
    if s.gainStart then
        -- Continue from the moving edge. Mirror a fading flare into its
        -- attack instead of blinking back to the first frame on every kill.
        from=gainPosition(s,now)
        local age=now-s.gainStart
        phase=math.max(0,math.min(age,(FLARE-age)*PEAK/(FRAMES-PEAK)))
    end
    s.gainFrom,s.gainTo=from,s.value
    s.moveStart=now
    s.moveDuration=math.max(.08,math.min(.38,.008*s.width*(s.value-from)/s.cap))
    s.gainStart=now-phase
    s.gainArt=s.atlas[s.rest>0 and 20879 or 20884]
    s.gainFrame=nil
    if s.driver then DFUI.activeScripts.XpGainSegmentScript=true end
end

function XP.StopGain(s)
    if not s.gainStart then return end
    s.gainStart,s.gainFrame=nil,nil
    s.shade:Hide()
    s.gain:Hide()
    if s.driver then DFUI.activeScripts.XpGainSegmentScript=false end
end

function XP.AnimateGain(s)
    local now=GetTime()
    if now>=s.gainStart+FLARE then XP.StopGain(s) return end
    local index=math.min(FRAMES-1,math.floor((now-s.gainStart)*FRAMES/FLARE))
    local pos=gainPosition(s,now)
    local h=s.height*9/13
    local x=s.width*pos/s.cap
    local a=s.gainArt
    local crop=s.gainCrop
    if not s.gainFrame or s.gainX~=x or s.gainHeight~=h then
        segment(s.shade,s.atlas[17145],s.bg,s.width,pos,s.gainTo,s.cap)
        -- Crop the 32.5 x 10 flare at the left edge, never stretch it.
        local right=math.min(s.width,x+1)
        local w=h*3.25
        local width=math.min(w,right)
        crop=(1-width/w)*(a[3]-a[2])
        place(s.gain,s.bg,right-width,0,width,h)
        s.gainX,s.gainHeight=x,h
        if not s.gainFrame then s.gain:Show() end
    end
    if s.gainFrame~=index or s.gainCrop~=crop then
        local u=math.mod(index,4)*s.atlas.flareStepX
        local v=math.floor(index/4)*s.atlas.flareStepY
        s.gain:SetTexCoord(a[2]+u+crop,a[3]+u,a[4]+v,a[5]+v)
        s.gainFrame,s.gainCrop=index,crop
    end
end

function XP.Bar(bar)
    local s = {bar=bar, ready=0, count=0, pending=0, todo=0, unknown=0, missing=0}
    -- Native value is still exposed to the layout editor. Atlas regions are
    -- drawn separately because StatusBar cannot crop a subtexture on 1.12.
    bar:SetStatusBarColor(0,0,0,0)
    s.bg = bar:CreateTexture(nil,"BACKGROUND")
    s.atlas = DFUI.LoadXPHud(s.bg)
    local background = s.atlas[17112]
    s.bg:SetTexCoord(background[2],background[3],background[4],background[5])
    s.join=bar:CreateTexture(nil,"ARTWORK")
    s.joinReady=DFUI.TrySetTexture(s.join,DFUI.Motion.edges.."xp.tga")
    s.join:Hide()
    s.shade = sprite(bar,"ARTWORK",s.atlas[17145])
    -- Keep the new section visibly purple even ahead of a large gain.
    s.shade:SetGradientAlpha("HORIZONTAL",.85,.85,1,.25,.52,.52,.8,.7)
    s.shade:Hide()
    s.gain = bar:CreateTexture(nil,"ARTWORK")
    s.gain:SetTexture(s.atlas[20884][1])
    s.gain:SetBlendMode("ADD")
    s.gain:Hide()
    s.rested = sprite(bar,"BORDER",s.atlas[17148])
    s.fill = sprite(bar,"BORDER",s.atlas[17145])
    s.edge = sprite(bar,"OVERLAY",s.atlas[17117])
    bar.xpDisplay=s
    return s
end

function XP.Resize(s,profile)
    local db=profile or DFUI.tempDB.Xprep
    local w,h=db.xpBarWidth,db.xpBarHeight
    local heightChanged=s.height~=h
    s.width,s.height=w,h
    s.gainX=nil
    s.bar:SetWidth(w)
    s.bar:SetHeight(h)
    if s.caption and (heightChanged or profile) then XP.Font(s,db) end
    -- The 571x17 frame includes its own ticks. Its 563x9 opening starts
    -- at (2,2). Keep the four shadow rows below the configured bar height.
    place(s.bg,s.bar,0,h*2/13,w,h*9/13)
    place(s.edge,s.bar,-w*2/563,0,w*571/563,h*17/13)
end

function XP.Paint(s)
    local cap,cur,w=s.cap,s.value,s.width
    segment(s.fill,s.atlas[17145],s.bg,w,0,cur,cap)
    local stop=math.min(cap,cur+s.rest)
    segment(s.rested,s.atlas[17148],s.bg,w,cur,stop,cap)
    -- Both source fills keep their exact values. Blend across the seam only
    -- where both are visible and never paint beyond the rested amount.
    local h=s.height*9/13
    local x=w*cur/cap
    local half=math.min(h*.39,x,w*(stop-cur)/cap)
    if s.joinReady and half>=1 then
        local n=math.floor(cur/cap*31+.5)
        local u,v=math.mod(n,8)*32,math.floor(n/8)*32
        place(s.join,s.bg,x-half,0,2*half,h)
        s.join:SetTexCoord((u+.5)/256,(u+31.5)/256,(v+.5)/128,(v+31.5)/128)
        s.join:Show()
    else s.join:Hide() end
    DFUI.Motion.tip(s.bar,stop/cap,w,h,s.bg)
    if s.gainStart then XP.AnimateGain(s) end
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

-- Crop the transparent padding of the two C60 icons so the visible art,
-- not the empty margin of the nameplate skull, fits inside the bar.
local function icon(parent,a,l,r,t,b)
    local u,v=a[3]-a[2],a[5]-a[4]
    local tex=sprite(parent,"OVERLAY",a)
    tex:SetTexCoord(a[2]+l*u,a[2]+r*u,a[4]+t*v,a[4]+b*v)
    return tex
end

function XP.Caption(s)
    local h=CreateFrame("Frame",nil,s.bar)
    h:Hide()
    h:SetAllPoints(s.bar)
    s.caption=h
    h.progress=font(h,T.face,12)
    h.bonus=font(h,T.face,12,unpack(T.blue))
    h.eta=font(h,T.face,12)
    h.mobs=font(h,T.face,12)
    h.clock=icon(h,s.atlas[37849],3/59,56/59,1/64,63/64)
    h.skull=icon(h,s.atlas[39469],13/52,42/52,6/52,44/52)
    point(h.progress,"LEFT",s.bar,"LEFT",6,0)
    point(h.bonus,"LEFT",h.progress,"RIGHT",11,0)
    point(h.clock,"RIGHT",h.eta,"LEFT",-2.5,0)
    point(h.skull,"RIGHT",h.mobs,"LEFT",-3,0)
end

function XP.Font(s,profile)
    local db=profile or DFUI.tempDB.Xprep
    local h,face=s.caption,GetFontPath(db.barFont)
    -- The saved font size is an upper bound. Never grow the player's bar.
    local size=math.min(db.xpBarTextSize,math.floor(s.height*.8+.5))
    local small=math.min(size,s.height*.75)
    h.progress:SetFont(face,size,"OUTLINE")
    h.bonus:SetFont(face,size,"OUTLINE")
    h.eta:SetFont(face,small,"OUTLINE")
    h.mobs:SetFont(face,small,"OUTLINE")
    local scale=size/14
    h.clockWidth,h.skullWidth=12.5*scale,10.3*scale
    h.clock:SetWidth(h.clockWidth) h.clock:SetHeight(13.8*scale)
    h.skull:SetWidth(h.skullWidth) h.skull:SetHeight(13.8*scale)
end

local function estimate(bar,fs,tex,inset)
    if not inset then fs:Hide() tex:Hide() return end
    if fs.xpInset~=inset then
        point(fs,"RIGHT",bar,"RIGHT",-inset,0)
        fs.xpInset=inset
    end
    fs:Show() tex:Show()
end

-- A calibrated count is still a forecast. The tag describes the XP per kill
-- used by all three views, including the post-quest forecast.
local function killText(s,kills,after)
    if not kills then return "—" end
    if s.tentative then return fmt(L.tagged,L.tentative,number(kills)) end
    return fmt(after and L.more or L.kills,number(kills))
end

function XP.Header(s,eta)
    local h=s.caption
    put(h.progress,pct(s.value,s.cap))
    if s.rest>0 then put(h.bonus,L.rested.." "..pct(s.rest,s.cap)) end
    local source=s.tentative and L.tentative or s.measured and L.measured
    local mobs=s.kills and number(s.kills) or "—"
    put(h.mobs,source and source.." "..mobs or mobs)
    put(h.eta,eta and eta>=60 and fmt("%.1fh",eta/60) or duration(eta))

    -- Center the estimates in the final two divisions when they fit.
    -- Pack longer values from the right, keeping a real ETA ahead of kills.
    local cell=s.width/10
    local room=s.width-6-length(h.progress)-6
    local time=length(h.eta)+h.clockWidth+2.5
    local kills=length(h.mobs)+h.skullWidth+3
    if source and room<6+time+8+kills then
        -- Keep time and count legible on narrow bars. The panel retains the full source.
        put(h.mobs,s.tentative and "≈"..mobs or mobs)
        kills=length(h.mobs)+h.skullWidth+3
    end
    local timeInset,killInset
    if math.max(time,kills)+7<=cell and room>=cell*2 then
        timeInset=(cell-time)/2+1
        killInset=cell+(cell-kills)/2
        room=room-cell*2
    else
        local inset=6
        if room>=inset+time and (eta or room>=inset+time+8+kills) then
            timeInset=inset
            inset=inset+time+8
        end
        if room>=inset+kills then
            killInset=inset
            inset=inset+kills
        end
        room=room-inset
    end
    estimate(s.bar,h.eta,h.clock,timeInset)
    estimate(s.bar,h.mobs,h.skull,killInset)
    if s.rest>0 and room>=11+length(h.bonus) then h.bonus:Show() else h.bonus:Hide() end
end

-- A log with only unfinished quests needs one row, without a turn-in forecast.
local WIDTH, COMPACT, PENDING, EXPANDED = 364, 239, 273, 317
local PAD, RIGHT, VALUE = 16, WIDTH-16, WIDTH-78
local gold,blue,green,muted=T.pale,T.blue,T.green,T.hint
local function label(p,x,y,size,color,text,width,right)
    local fs=font(p,T.face,size,unpack(color or T.warm))
    fs.xpFace,fs.xpSize,fs.xpWidth=T.face,size,width
    fs:SetPoint(right and "RIGHT" or "LEFT",p,"TOPLEFT",x,-y)
    if text then put(fs,text) end
    return fs
end
local function rule(p,y)
    backing(p,PAD,y,WIDTH-PAD*2,1,.68,.59,.42,.31)
end
local function entry(p,y,name,color,share)
    local title=label(p,PAD,y,14,T.soft,name,share and 112 or 170)
    local n=label(p,share and VALUE or RIGHT,y,14,color,nil,share and 151 or 155,true)
    n.title=title
    if share then n.share=label(p,RIGHT,y,13,share,nil,56,true) end
    return n
end

local function tasks(p)
    local q=CreateFrame("Frame",nil,p)
    place(q,p,0,156,WIDTH,EXPANDED-COMPACT)
    local turnin=CreateFrame("Frame",nil,q)
    turnin:SetAllPoints(q)
    q.turnin=turnin
    q.readyText=label(turnin,PAD,17,14,T.soft,nil,172)
    q.ready=label(turnin,VALUE,17,14,green,nil,92,true)
    q.readyPct=label(turnin,RIGHT,17,13,green,nil,56,true)
    label(turnin,PAD,61,14,T.soft,L.after,115)
    q.result=label(turnin,RIGHT,61,14,T.warm,nil,210,true)
    q.row=CreateFrame("Frame",nil,q)
    q.row:SetWidth(WIDTH) q.row:SetHeight(22)
    q.pendingText=label(q.row,PAD,11,14,muted,nil,172)
    q.pending=label(q.row,VALUE,11,14,T.warm,nil,92,true)
    q.pendingPct=label(q.row,RIGHT,11,13,muted,nil,56,true)
    local line=backing(q,PAD,0,WIDTH-PAD*2,1,.68,.59,.42,.31)
    point(line,"TOPLEFT",q,"BOTTOMLEFT",PAD,0)
    p.quests=q
    return q
end

local function clamp(x,lo,hi)
    return math.max(lo,math.min(x,hi))
end

-- The caption stays inside the bar. Its visibility cannot move a pinned panel.
local function anchor(s,height)
    local p,bar=s.panel,s.bar
    if p.moving then return end
    local sh=UIParent:GetHeight() or 768
    local top=bar:GetTop()
    local unit=1/DFUI:UIParentToFrameScale(bar)
    local by=sh-(top or (25+s.height))*unit
    local sw=UIParent:GetWidth() or 1024
    local bw,bh=s.width*unit,s.height*unit
    local left=bar:GetLeft()
    local bx=left and left*unit or (sw-bw)/2
    local margin=8
    local gapX,gapY=10+10*unit,10+12*unit
    local l,r=bx-gapX,bx+bw+gapX
    local t,b=by-gapY,by+bh+gapY

    local above,below=t-margin,sh-margin-b
    local west,east=l-margin,sw-margin-r
    local vertical=math.max(above,below)
    local horizontal=math.max(west,east)
    local fitY=math.min(1,vertical/height,(sw-2*margin)/WIDTH)
    local fitX=math.min(1,horizontal/WIDTH,(sh-2*margin)/height)
    local scale=math.max(fitY,fitX)
    if scale<=0 then return end
    local w,h=WIDTH*scale,height*scale
    local side,x,y
    -- Respect a dragged position if it remains safe after resizing or
    -- a quest transition. A manual placement lasts until the panel closes.
    if p.placed and p.dragX then
        x=clamp(p.dragX,margin,sw-margin-w)
        y=clamp(p.dragY,margin,sh-margin-h)
        if x+w<=l or x>=r or y+h<=t or y>=b then side="manual" end
    end
    if not side then
        -- Keep top/bottom bars opening inward. In the middle use a free
        -- lateral lane so the panel doesn't jump sides when tasks appear.
        local centre=by+bh/2
        local nearEdge=centre<sh*.25 or centre>sh*.75
        if fitY>fitX or (fitY==fitX and nearEdge) then
            side=above>=below and "top" or "bottom"
            x=clamp(bx+(bw-w)/2,margin,sw-margin-w)
            y=side=="top" and t-h or b
        else
            side=west>east and "left" or "right"
            x=side=="left" and l-w or r
            y=clamp(centre-h/2,margin,sh-margin-h)
        end
    end
    if p.side==side and p.posX==x and p.posY==y and p.zoom==scale then return end
    p.side,p.posX,p.posY,p.zoom=side,x,y,scale
    p:SetScale(scale)
    point(p,"TOPLEFT",UIParent,"TOPLEFT",x/scale,-y/scale)
end

local function createPanel(s)
    local p=CreateFrame("Frame",nil,UIParent)
    p:Hide()
    p:SetFrameStrata("DIALOG")
    p:SetMovable(true)
    p:SetClampedToScreen(true)
    p:SetWidth(WIDTH)
    p:RegisterForDrag("LeftButton")
    s.panel=p
    p.bg=backing(p,0,0,WIDTH,COMPACT,1,1,1,1)
    p.bg:SetGradientAlpha("VERTICAL",.014,.020,.032,.58,.022,.032,.048,.72)
    p.level=label(p,PAD,23,16,gold,nil,116)
    p.eta=label(p,RIGHT,23,14,gold,nil,92,true)
    local etaLabel=label(p,0,0,13,muted,L.eta,92,true)
    point(etaLabel,"RIGHT",p.eta,"LEFT",-6,0)
    p.close=DFUI.CreateRedButton(p,"close",s.close)
    p.close:SetPoint("TOPRIGHT",p,"TOPRIGHT",-9,-12)
    p.close:Hide()
    rule(p,39)
    p.current=entry(p,54,L.current,nil,T.warm)
    p.left=entry(p,76,L.left,gold,gold)
    p.reserve=entry(p,98,L.reserve,blue,blue)
    p.kills=entry(p,120,L.mobs,T.warm)
    p.each=label(p,PAD,140,12,muted,nil,174)
    p.coverage=label(p,RIGHT,140,12,muted,nil,152,true)
    rule(p,156)

    local stats=CreateFrame("Frame",nil,p)
    stats:SetWidth(WIDTH) stats:SetHeight(COMPACT-156)
    stats:SetPoint("BOTTOM",p,"BOTTOM",0,0)
    p.rate=entry(stats,17,L.rate)
    p.earned=entry(stats,39,L.earned)
    p.duration=entry(stats,61,L.duration)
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
        if not p.moving then return end
        p:StopMovingOrSizing()
        p.moving,p.placed,p.side=nil,true,nil
        local x,y=p:GetLeft(),p:GetTop()
        if x and y then
            local unit=1/DFUI:UIParentToFrameScale(p)
            p.dragX,p.dragY=x*unit,UIParent:GetHeight()-y*unit
        end
        if p:IsShown() then anchor(s,p.detailHeight) end
    end
    p:SetScript("OnDragStop",finish)
    p:SetScript("OnHide",function()
        finish()
        p.dragX,p.dragY,p.placed=nil,nil,nil
    end)
    p.finish=finish
    return p
end

function XP.PanelMouse(s)
    local p=s.panel
    local active=s.pinned and not s.fighting or false
    if p.interactive==active then return end
    p.interactive=active
    p:EnableMouse(active)
    if active then p.close:Show() else p.close:Hide() end
    point(p.eta,"RIGHT",p,"TOPLEFT",active and RIGHT-24 or RIGHT,-23)
end

local function reward(value,missing,sign)
    if missing==0 then return sign..number(value) end
    if value>0 then return sign..number(value).." + ?" end
    return L.unknown
end

local function preview(s, q)
    local cap=s.cap
    local count,pending=s.count+s.unknown,s.todo+s.missing
    put(q.pendingText,L.pending.."  "..fmt(L.count,pending))
    put(q.pending,reward(s.pending,s.missing,""))
    put(q.pendingPct,s.missing>0 and "" or pct(s.pending,cap))
    if count==0 then return end
    put(q.readyText,L.ready.."  "..fmt(L.count,count))
    put(q.ready,reward(s.ready,s.unknown,"+"))
    put(q.readyPct,s.unknown>0 and "" or "+"..pct(s.ready,cap))
    if s.ready>=s.left then
        put(q.result,"|cff66ff66"..L.ding.."|r")
    elseif s.unknown>0 then
        put(q.result,s.ready>0 and fmt("≥ %.1f%%",math.floor((s.value+s.ready)*1000/cap)/10) or L.unknown)
    else
        local mobs=XP.Kills(s.level,s.left-s.ready,s.rest,s.modes,s.mult,s.measured)
        local progress="|cff66ff66"..pct(s.value+s.ready,cap).."|r"
        put(q.result,mobs and progress.."  ·  "..killText(s,mobs,true) or progress)
    end
end

local function detail(s)
    local p=s.panel
    local ready=s.count+s.unknown>0
    local height=ready and EXPANDED or (s.todo+s.missing>0 and PENDING or COMPACT)
    if p.detailHeight~=height then
        p.detailHeight=height
        p:SetHeight(height)
        p.bg:SetHeight(height)
        if height>COMPACT then
            local q=p.quests or tasks(p)
            q:SetHeight(height-COMPACT)
            if ready then q.turnin:Show() else q.turnin:Hide() end
            point(q.row,"TOPLEFT",q,"TOPLEFT",0,ready and -28 or -6)
            q:Show()
        elseif p.quests then p.quests:Hide() end
    end
    if height>COMPACT then preview(s,p.quests) end
    XP.PanelMouse(s)
    -- Gains change progress immediately. The cap, reserve and per-kill
    -- breakdown can stay unchanged for hundreds of gains.
    if p.cap~=s.cap or p.rest~=s.rest then
        p.cap,p.rest=s.cap,s.rest
        p.capText=number(s.cap)
        put(p.reserve,number(s.rest))
        put(p.reserve.share,pct(s.rest,s.cap))
    end
    put(p.current,number(s.value).." / "..p.capText)
    put(p.current.share,pct(s.value,s.cap))
    put(p.left,number(s.left))
    put(p.left.share,pct(s.left,s.cap))
    local m=s.modes
    put(p.reserve.title,m.exhausted and L.exhausted or L.reserve)
    put(p.kills.title,m.war and (m.slow and L.both or L.outdoor) or (m.slow and L.slow or L.mobs))
    put(p.kills,killText(s,s.kills))
    local bonus=s.rest<=0 and L.none or (s.rest>=s.left and L.through or L.partial)
    local samples=s.samples and s.samples.count or 0
    if p.lvl~=s.level or p.bonus~=bonus or p.normal~=s.normal or p.mult~=s.mult
        or p.measured~=s.measured or p.samples~=samples or p.tentative~=s.tentative then
        p.measured,p.samples,p.tentative=s.measured,samples,s.tentative
        p.lvl,p.bonus,p.normal,p.mult=s.level,bonus,s.normal,s.mult
        put(p.level,fmt(L.level,s.level).." → "..fmt(L.level,s.level+1))
        local each=s.normal and tostring(s.normal)
        if s.measured and each then
            local total=s.measured.total
            if s.measured.extra>0 then each=each.." → "..number(total) end
            each=L.measured.." "..each.." ("..pct(total,XP.BaseKill(s.level))..")"
            if bonus==L.through then bonus=fmt(L.through,s.level+1) end
        elseif not each then
            bonus=L.unknown
        elseif bonus==L.through then
            local total=s.normal*s.mult
            local op=total==math.floor(total) and " = " or " ≈ "
            each=each.." × "..s.mult..op.."|cff99d9ff"..number(total).."|r"
            bonus=fmt(L.through,s.level+1)
        elseif bonus==L.partial then
            each=each.." / "..number(s.normal*s.mult)
        end
        if s.tentative then bonus=L.sampling.." "..samples.."/3" end
        put(p.each,each and (s.measured and each or fmt(L.per,each)) or "—")
        put(p.coverage,bonus)
    end
    local net=XP.Net(s)
    put(p.earned.title,(s.lost or 0)>0 and L.net or L.earned)
    put(p.earned,net<0 and "-"..number(-net) or number(net))
end

function XP.Draw(s, clockOnly)
    if not s.visible or not s.start then return end
    local shown=s.caption:IsShown()
    if not shown and not s.open then return end
    local elapsed,rate,eta=XP.Clock(s)
    if shown and (not clockOnly or eta~=s.lastEta) then XP.Header(s,eta) end
    s.lastEta=eta
    if s.open then
        local p=s.panel or createPanel(s)
        if not clockOnly then detail(s) end
        anchor(s,p.detailHeight)
        put(p.eta,duration(eta))
        put(p.rate,rate>0 and number(rate).." / "..L.hour or "—")
        put(p.duration,elapsed<60 and fmt(L.seconds,math.floor(elapsed)) or duration(math.floor(elapsed/60)))
        if not p:IsShown() then p:Show() end
    end
end
