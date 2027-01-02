local A,M=DFUI.SkillAlerts,DFUI.Motion
local tex=DFUI:GetInfoOrCons("tex")
local question="Interface\\Icons\\INV_Misc_QuestionMark"
local colors={{1,.83,.3},{.25,1,1},{1,.32,.22},{.4,1,.35},{.4,.65,1}}
local sounds={bell="RaidWarning",warning="igQuestFailed",note="igQuestLogAbandonQuest"}
local function layer(e,key,alpha)
    local a=M.layer(e,1)
    if a.alertKey~=key then
        a.useStock=not DFUI.TrySetTexture(a,tex.."skill\\"..key..".tga")
        if a.useStock then
            a:SetTexture(tex.."motion\\"..(key=="ants" and "457294" or "35433").."-0-0.tga")
        end
        a.alertKey=key
    end
    -- Size by the distance between luminous edges, excluding transparent
    -- padding. Measure X and Y independently for bars and square icons.
    local scale=key=="flash" and 60/44 or (a.useStock and 47/37 or 54/41)
    M.place(a,e.host:GetWidth()*scale,e.host:GetHeight()*scale,0,0,alpha)
    a:SetBlendMode("ADD")
    a:SetVertexColor(unpack(colors[e.data]))
    return a
end
local function flash(e,t)
    local a=layer(e,"flash",.625-.375*math.cos(t*2*math.pi))
    a:SetTexCoord(.5/64,60.5/64,.5/64,60.5/64)
end
local function ants(e,t)
    local a=layer(e,"ants",1)
    if a.useStock then
        local i=math.mod(math.floor(t*30),22)
        local x,y=math.mod(i,5)*48,math.floor(i/5)*48
        a:SetTexCoord((x+.5)/256,(x+47.5)/256,(y+.5)/256,(y+47.5)/256)
        return
    end
    local k=math.mod(math.floor(t*30),30)
    -- Measured alpha centre, not the nominal centre of the padded cell.
    local x,y=33+math.mod(k,5)*333/5,33.4+math.floor(k/5)*400/6
    a:SetTexCoord((x-27)/512,(x+27)/512,(y-27)/512,(y+27)/512)
end
function A:StopVisuals(host)
    local preview=self.centers.preview
    if preview and preview.source==host then M.stop(preview,"center") end
    if not host or not host.dfEffects then return end
    for k,e in pairs(host.dfEffects) do
        if e.draw and string.sub(k,1,5)=="alert" then M.stop(host,k) end
    end
end
function A:Play(host,rule,item)
    if rule.effect=="center" then
        if host and item then self:ShowCenter(item,rule.trigger,nil,host) end
        return
    end
    local file=self.soundFiles[rule.effect]
    if rule.effect=="voice" then
        -- Optional split packages must never leave an existing voice rule silent.
        if self.voiceMissing then
            if PlaySound then PlaySound(sounds.bell) end
            return
        end
        local id=item and self.voiceIDs[item.name]
        if id then file=DFUI:GetInfoOrCons("media").."sound\\skill\\"..GetLocale().."\\"..id..".mp3" end
    end
    if file and PlaySoundFile then PlaySoundFile(file)
    elseif sounds[rule.effect] then
        if PlaySound then PlaySound(sounds[rule.effect]) end
    elseif host and (rule.effect=="ants" or rule.effect=="flash") then
        local suffix=(rule.color or 1)==1 and "" or tostring(rule.color)
        M.play(host,"alert"..rule.effect..suffix,2,rule.effect=="flash" and flash or ants,rule.color or 1)
    end
end
-- Shared by DFUI party and compact raid frames. Keep the observation on
-- the bound unit, not the recycled icon cell or the player's own HUD.
function A:UpdateTeam(suspend)
    local rules,icons={},{}
    if self.db.enabled and not suspend then
        for _,id in ipairs((self.catalog and self.catalog[4]) or {}) do
            local ref=self.spells[id]
            if ref.name then rules[ref.name]={name=ref.name,hidden=self.defaultTeamHidden[id],rules={}} end
            icons[string.lower(ref.icon)]=true
        end
        for _,item in ipairs(self.db.items) do
            if item.team then
                rules[item.name]=item
                if item.icon then icons[string.lower(item.icon)]=true end
            end
        end
        for child,parent in pairs(self.teamLinks or {}) do
            if not rules[child] then rules[child]=rules[parent] end
        end
        for _,ref in pairs(self.spells or {}) do
            if ref.name and rules[ref.name] then icons[string.lower(ref.icon)]=true end
        end
    end
    local previous=self.teamRules
    self.teamRules,self.teamIcons=next(rules) and rules or nil,icons
    if not self.teamRules and not previous then return end
    local raid=DFUI.Raid
    if raid and raid.active then
        for _,b in pairs(raid.units) do raid.dirty[b]=true end
    end
    if DFUI.RefreshPartyAuras and GetNumPartyMembers and GetNumPartyMembers()>0 then DFUI.RefreshPartyAuras() end
end
function A:TeamRule(unit,index,path)
    if not self.teamRules or not path or not self.teamIcons[string.lower(path)] then return end
    local tip=DFUI_Libs.libtipscan:GetScanner("SkillGroupBuff")
    tip:SetUnitBuff(unit,index)
    return self.teamRules[tip:GetLine(1)]
end
function A:ClearTeam(owner)
    for _,fx in pairs(owner.skillFX or {}) do self:StopVisuals(fx) fx:Hide() end
    owner.skillIdentity,owner.skillPresent,owner.skillPolicy=nil,nil,nil
end
function A:DrawTeam(owner,icons,slots,identity)
    if not identity or not slots then
        if owner.skillPresent then self:ClearTeam(owner) end
        return
    end
    local old=owner.skillIdentity==identity and owner.skillPolicy==self.teamRules and owner.skillPresent
    if not old then self:ClearTeam(owner) end
    local current={}
    for i,item in pairs(slots) do
        local t=icons[i]
        if item and not item.hidden and t and t:IsShown() then
            local name=item.name
            if not current[name] and item.rules[1] then
                owner.skillFX=owner.skillFX or {}
                local fx=owner.skillFX[name]
                if not fx then
                    fx=CreateFrame("Frame",nil,t:GetParent())
                    fx:EnableMouse(false)
                    owner.skillFX[name]=fx
                end
                fx:ClearAllPoints()
                fx:SetAllPoints(t)
                fx:Show()
                if old and not old[name] then self:Play(fx,item.rules[1],item) end
            end
            current[name]=true
        end
    end
    for name,fx in pairs(owner.skillFX or {}) do
        if not current[name] then self:StopVisuals(fx) fx:Hide() end
    end
    owner.skillIdentity,owner.skillPresent,owner.skillPolicy=identity,current,self.teamRules
end
-- Eligibility is separate from preview and from aura presence. Only the
-- real observation path can deliver notifications.
local function inContext(g,item,now,combat)
    local mode=item.view or g.view
    if mode==3 then return false end
    if g.mount then
        local mounted=A.mounted
        if (A.moving or A.hudOwner) and not A.need.mount then mounted=A.previewMounted end
        if mounted then return false end
    end
    if mode==2 then return combat or (A.leftCombat and now<A.leftCombat+(g.delay or 0)) end
    if mode==7 then
        if (A.moving or A.hudOwner) and not A.need.hostile then return A:HasEnemy() end
        return A.hostile
    end
    return true
end
-- A cooldown edge is independent of usability. A player out of range or
-- power still needs the sound, even when a ready-only icon stays hidden.
local function showIcon(mode,s,now,event)
    if mode==4 then return s.ends or event=="ready" or (s.hold and s.hold>now) end
    if mode==5 then return s.valid and not s.ends and not s.unusable and not s.power and not s.far end
    return true
end
function A:Notify(item,event,s)
    local g=self.db.groups[item.group]
    local now=GetTime()
    if (self.moving or self.hudOwner) and not self.combat then return end
    if not inContext(g,item,now,self.combat) then return end
    local visual=M.enabled and showIcon(item.view or g.view,s,now,event)
    if event=="ready" and g.pop and visual then
        s.pop=true
        s.hold=now+.65
    end
    for _,rule in ipairs(item.rules) do
        if rule.trigger==event then
            if rule.effect=="center" then
                if visual then self:ShowCenter(item,event,s) end
            elseif rule.effect~="ants" and rule.effect~="flash" then self:Play(nil,rule,item)
            elseif visual then
                s.pending=s.pending or {}
                table.insert(s.pending,rule)
                s.hold=now+2
            end
        end
    end
end
local function stop(f)
    A:StopVisuals(f)
    M.stop(f,"active")
    f.proc=nil
end
function A:Cancel(item)
    M.stop(self.centers[item],"center")
    local f=self.bound and self.bound[item]
    if f then stop(f.fx) if f.bar then stop(f.bar) end end
end
function A:Clear()
    for _,popup in ipairs(self.centerPool) do M.stop(popup,"center") end
    self.bound={}
    for _,row in pairs(self.groups) do
        row:EnableMouse(false)
        row:SetScript("OnUpdate",nil)
        row.hover=nil
        for _,f in ipairs(row.pool) do
            stop(f.fx)
            if f.bar then stop(f.bar) end
            f:Hide()
            f.item=nil
        end
        row:Hide()
    end
end
local function label(parent,anchor,x,y)
    local text=parent:CreateFontString(nil,"OVERLAY")
    text:SetFont(DFUI.Typography.face,13,"OUTLINE")
    text:SetPoint(anchor,parent,anchor,x,y)
    return text
end
-- border.blp is 128 square. Its metal edge begins at 4 and the solid
-- diagonal crosses (6,13). In 1.12 use three contiguous pieces of the
-- same image, all measured from the rim's centre. No square corners.
local cuts={{-58,-51,58,51},{-51,-58,51,-51},{-51,51,51,58}}
local function rect(t,parent,k,l,u,r,b)
    t:ClearAllPoints()
    t:SetWidth((r-l)*k)
    t:SetHeight((b-u)*k)
    t:SetPoint("CENTER",parent,"CENTER",(l+r)*k/2,-(u+b)*k/2)
end
function A:FitIcon(f,box,overlay,size)
    local k=size/120
    if not f.slices then
        f.slices={}
        for i,c in ipairs(cuts) do
            local t=box:CreateTexture(nil,"ARTWORK")
            local uv=(56/64)/116
            t:SetTexCoord(.5+c[1]*uv,.5+c[3]*uv,.5+c[2]*uv,.5+c[4]*uv)
            f.slices[i]=t
        end
        f.icon=f.slices[1]
        f.border=overlay:CreateTexture(nil,"OVERLAY")
        f.border:SetTexture(tex.."actionbars\\border.blp")
    end
    for i,c in ipairs(cuts) do rect(f.slices[i],box,k,unpack(c)) end
    rect(f.border,box,k,-64,-64,64,64)
    if f.swipe and f.swipe.parts then
        for _,p in ipairs(f.swipe.parts) do rect(p.t,box,k,p.l,p.u,p.r,p.b) end
    end
end
function A:IconImage(f,path,gray)
    if f.iconPath==path and f.gray==gray then return end
    for _,t in ipairs(f.slices) do
        if f.iconPath~=path then t:SetTexture(path) end
        if t.SetDesaturated then t:SetDesaturated(gray) end
    end
    f.iconPath,f.gray=path,gray
end
function A:IconColor(f,r,g,b)
    if f.red==r and f.green==g and f.blue==b then return end
    for _,t in ipairs(f.slices) do t:SetVertexColor(r,g,b) end
    f.red,f.green,f.blue=r,g,b
end

-- Each quadrant shares the exact same local (0,0). Only the two pieces
-- intersecting the moving radius change UVs between quarter turns.
local function makeSweep(f)
    local sweep=f.swipe
    local parts={}
    local function part(q,l,u,r,b)
        local t=sweep:CreateTexture(nil,"ARTWORK")
        if not DFUI.TrySetTexture(t,tex.."skill\\sweep.tga") then t:Hide() return false end
        t:SetAlpha(.58)
        rect(t,f.box,f.size/120,l,u,r,b)
        table.insert(parts,{t=t,q=q,l=l,u=u,r=r,b=b})
        return true
    end
    for q=0,3 do
        local right=q<2
        local lower=q==1 or q==2
        local y=lower and 0 or -51
        local cap=lower and 51 or -58
        if not part(q,right and 0 or -58,y,right and 58 or 0,y+51)
            or not part(q,right and 0 or -51,cap,right and 51 or 0,cap+7) then
            for _,p in ipairs(parts) do p.t:Hide() end
            sweep.missing=true
            return
        end
    end
    sweep.parts=parts
    return parts
end
local function sweepTime(f,left)
    local sweep=f.swipe
    if not left or left<=0 or not f.duration or f.duration<=0 then
        if sweep.phase then sweep.phase,sweep.quarter=nil,nil sweep:Hide() end
        return
    end
    if sweep.missing then return end
    local phase=math.max(0,1-left/f.duration)
    if sweep.phase and math.abs(phase-sweep.phase)<.0005 then return end
    local parts=sweep.parts or makeSweep(f)
    if not parts then return end
    local q=math.min(3,math.floor(phase*4))
    if sweep.quarter~=q then
        for _,p in ipairs(parts) do
            if p.q<q then p.t:Hide() else
                p.t:Show()
                if p.q>q then p.t:SetTexCoord(.7,.9,.25,.75) end
            end
        end
        sweep.quarter=q
    end
    local angle=phase*2*math.pi
    local dx,dy=math.cos(angle)/168,math.sin(angle)/168
    for i=q*2+1,q*2+2 do
        local p=parts[i]
        local l,r=.5+p.l*dx,.5+p.r*dx
        local u,b=p.u*dy,p.b*dy
        p.t:SetTexCoord(l+u,.25,l+b,.75,r+u,.25,r+b,.75)
    end
    if not sweep.phase then sweep:Show() end
    sweep.phase=phase
end
-- Preserve the visible height of the old padded texture in automatic mode.
local _,fillRatio=DFUI.HealthFillBounds(1)
function A:BarHeight(g)
    return g.barHeight or math.floor(g.size*.64+.5)*fillRatio
end
function A:BarRGB(g)
    local rgb=g.barColor
    if not rgb then return 1,.5,.25 end
    return math.floor(rgb/65536)/255,math.mod(math.floor(rgb/256),256)/255,math.mod(rgb,256)/255
end
-- A full-bleed Dragonflight fill keeps the moving edge sharp at any width.
-- Draw the four rim segments outside the track, leaving the corners open.
local barFill=tex.."character\\fill-white.tga"
local barTrack=tex.."unitframes\\personal\\barfill.tga"
local function rim(bar,anchor,side)
    local t=bar:CreateTexture(nil,"BACKGROUND")
    t:SetPoint(anchor,bar,side,0,0)
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    return t
end
function A:CreateTimerBar(parent,preview)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(DFUI.HUDTextureReady(barFill) and barFill or "Interface\\TargetingFrame\\UI-StatusBar")
    local track=bar:CreateTexture(nil,"BACKGROUND")
    track:SetAllPoints(bar)
    if DFUI.TrySetTexture(track,barTrack) then track:SetVertexColor(.15,.18,.21)
    else track:SetTexture(.08,.10,.12,1) end
    bar.topRim=rim(bar,"BOTTOM","TOP")
    bar.bottomRim=rim(bar,"TOP","BOTTOM")
    bar.leftRim=rim(bar,"RIGHT","LEFT")
    bar.rightRim=rim(bar,"LEFT","RIGHT")
    bar.topRim:SetVertexColor(.58,.53,.42)
    bar.bottomRim:SetVertexColor(.26,.23,.18)
    for _,t in ipairs({bar.leftRim,bar.rightRim}) do
        t:SetGradientAlpha("VERTICAL",.26,.23,.18,1,.58,.53,.42,1)
    end
    if preview then
        bar:SetMinMaxValues(0,1)
        bar:SetValue(1)
    else
        local line=bar:CreateTexture(nil,"OVERLAY")
        line:SetTexture("Interface\\Buttons\\WHITE8X8")
        line:SetGradientAlpha("VERTICAL",1,.89,.68,.52,1,1,.94,.95)
        line:Hide()
        local glow=bar:CreateTexture(nil,"OVERLAY")
        glow:SetTexture("Interface\\Buttons\\WHITE8X8")
        glow:SetGradientAlpha("HORIZONTAL",1,1,1,0,1,1,1,.22)
        glow:SetPoint("RIGHT",line,"LEFT",0,0)
        glow:Hide()
        bar.line,bar.glow=line,glow
    end
    return bar
end
function A:FitTimerBar(bar,g,x,width,height)
    local pixel=DFUI_Libs.libnameplate:PlatePixel(bar:GetEffectiveScale())
    local w=math.max(pixel,width-2*pixel)
    if bar.barPixel~=pixel or bar.trackWidth~=w or bar.trackHeight~=height or bar.offsetX~=x then
        bar.barPixel,bar.trackWidth,bar.trackHeight,bar.offsetX=pixel,w,height,x
        bar:ClearAllPoints()
        bar:SetPoint("LEFT",bar:GetParent(),"LEFT",x+pixel,0)
        bar:SetWidth(w) bar:SetHeight(height)
        bar.topRim:SetWidth(w) bar.topRim:SetHeight(pixel)
        bar.bottomRim:SetWidth(w) bar.bottomRim:SetHeight(pixel)
        bar.leftRim:SetWidth(pixel) bar.leftRim:SetHeight(height)
        bar.rightRim:SetWidth(pixel) bar.rightRim:SetHeight(height)
        if bar.line then
            bar.line:SetWidth(pixel) bar.line:SetHeight(height)
            bar.glow:SetHeight(height)
            bar.edgeX=nil
            bar.line:Hide() bar.glow:Hide()
        end
    end
    if bar.appliedColor~=(g.barColor or -1) then
        bar:SetStatusBarColor(self:BarRGB(g))
        bar.appliedColor=g.barColor or -1
    end
end
local function barEdge(bar,ratio)
    local pixel=bar.barPixel
    local x=bar.trackWidth*ratio
    if x<pixel or ratio>=1 then
        if bar.edgeX then bar.line:Hide() bar.glow:Hide() end
        bar.edgeX=nil
        return
    end
    if bar.edgeX==x then return end
    bar.line:ClearAllPoints()
    bar.line:SetPoint("RIGHT",bar,"LEFT",x,0)
    if not bar.edgeX then bar.line:Show() end
    -- Only resize the highlight in the last few pixels of the countdown.
    if not bar.edgeX or bar.edgeX<6*pixel or x<6*pixel then
        local width=math.min(5*pixel,x-pixel)
        if width>=pixel then bar.glow:SetWidth(width) bar.glow:Show() else bar.glow:Hide() end
    end
    bar.edgeX=x
end
local function makeSlot(row)
    local f=CreateFrame("Frame",nil,row)
    local icon=CreateFrame("Frame",nil,f)
    f.box=icon
    if row.group==4 then icon:SetPoint("LEFT",f,"LEFT",0,0)
    else icon:SetPoint("CENTER",f,"CENTER",0,0) end
    f.swipe=CreateFrame("Frame",nil,icon)
    f.swipe:SetAllPoints(icon)
    f.swipe:EnableMouse(false)
    f.swipe:Hide()
    f.fx=CreateFrame("Frame",nil,icon)
    f.fx:SetAllPoints(icon)
    f.fx:SetFrameLevel(f.swipe:GetFrameLevel()+1)
    f.count=label(f.fx,"BOTTOMRIGHT",-1,1)
    if row.group==4 then
        local bar=A:CreateTimerBar(f)
        f.name=label(bar,"LEFT",6,0)
        f.name:SetJustifyH("LEFT")
        f.time=label(bar,"RIGHT",-6,0)
        f.bar=bar
    else
        f.time=label(f.fx,"CENTER",0,0)
    end
    f:SetScript("OnEnter",function()
        if f.item then DFUI.tools.ShowPanelTip(f,"ANCHOR_RIGHT",f.display or f.item.name) end
    end)
    f:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    table.insert(row.pool,f)
    return f
end
local function rowFrame(id)
    local row=CreateFrame("Frame",nil,UIParent)
    row.group,row.pool=id,{}
    row:SetFrameStrata("MEDIUM")
    row:SetClampedToScreen(true)
    row:EnableMouse(false)
    row.caption=label(row,"CENTER",0,0)
    row.shade=row:CreateTexture(nil,"BACKGROUND")
    row.shade:SetAllPoints(row)
    row.shade:SetTexture(.2,.57,.82,.52)
    A.groups[id]=row
    return row
end
local function textTime(left)
    if left>=60 then return string.format("%d:%02d",math.floor(left/60),math.mod(math.floor(left),60)) end
    return tostring(math.ceil(left))
end
-- Keep the real slot in its group. Each alert owns a separate non-interactive
-- icon, keyed by its tracked item rather than the reusable slot or spell name.
A.centers,A.centerPool={},{}
local centerOffsets={0,-68,68,-136,136}
local function clearCenter(e)
    local f=e.host
    e.entered=nil
    A.centers[f.key]=nil
    f.key,f.deadline,f.event,f.last,f.source=nil,nil,nil,nil,nil
    f:Hide()
end
local function drawCenter(e,t)
    local f=e.host
    if f.source and (A.combat or not f.source:IsVisible()) then return true end
    if not e.entered then
        local enter=M.unit(t/.15)
        f.image:SetScale(1-.24*(1-enter)^3)
        f:SetAlpha(enter)
        e.entered=enter==1
    end
    if e.duration-t<.2 then f:SetAlpha(M.unit((e.duration-t)/.2)) end
    local left=f.deadline and f.deadline-GetTime()
    local seconds=left and left>0 and math.ceil(left) or 0
    if f.last~=seconds then
        f.last=seconds
        f.time:SetText(seconds>0 and textTime(seconds) or "")
    end
end
local function centerSlot(key)
    if A.centers[key] then return A.centers[key] end
    local first
    for i,x in ipairs(centerOffsets) do
        local f=A.centerPool[i]
        if not f then
            f=CreateFrame("Frame",nil,UIParent)
            f:SetFrameStrata("DIALOG")
            f:SetFrameLevel(200)
            f:EnableMouse(false)
            f:SetWidth(56) f:SetHeight(56)
            f:SetPoint("CENTER",UIParent,"CENTER",x,106)
            f.image=CreateFrame("Frame",nil,f)
            f.image:EnableMouse(false)
            f.image:SetWidth(56) f.image:SetHeight(56)
            f.image:SetPoint("CENTER",f,"CENTER",0,0)
            A:FitIcon(f,f.image,f.image,56)
            f.time=label(f.image,"CENTER",0,0)
            f.time:SetFont(DFUI.Typography.face,23,"OUTLINE")
            A.centerPool[i]=f
        end
        if not f.key then return f end
        if not first or f.finish<first.finish then first=f end
    end
    if key~="preview" then return first end
end
function A:ShowCenter(item,event,s,source)
    if not M.enabled or item.team or (not s and self.combat) then return end
    if s then M.stop(self.centers.preview,"center") end
    local key=s and item or "preview"
    local now=GetTime()
    local deadline
    if event=="soon" then
        if s then deadline=s.ends else deadline=now+2 end
        if not deadline or deadline<=now then return end
    end
    local f=centerSlot(key)
    if not f then return end
    M.stop(f,"center")
    local src=s or self.states[item] or (item.equipSlot and self.bySlot and self.bySlot[item.equipSlot])
    self:IconImage(f,src and src.icon or item.icon or question,false)
    f.key,f.event,f.deadline,f.source=key,event,deadline,source
    f.finish=(deadline or now+1.3)+.2
    self.centers[key]=f
    f:Show()
    M.play(f,"center",f.finish-now,drawCenter,nil,clearCenter)
end
function A:CheckCenter(item,s,now)
    local f=self.centers[item]
    local invalid=not inContext(self.db.groups[item.group],item,now,self.combat)
    if f.deadline then
        -- Only natural expiration owns the short fade. Refreshes, dispels
        -- and ambiguous timers must retract the old countdown immediately.
        invalid=invalid or (s.ends and math.abs(s.ends-f.deadline)>.15)
            or (not s.ends and now<f.deadline)
    elseif f.event=="gain" then invalid=invalid or not s.present
    elseif f.event=="loss" then invalid=invalid or s.present
    elseif f.event=="ready" then invalid=invalid or s.ends or not s.valid
    elseif f.event=="start" then invalid=invalid or not s.ends
    elseif f.event=="proc" then invalid=invalid or not s.proc end
    if invalid then M.stop(f,"center") end
end
local function timer(f,s,now)
    local left=s.ends and math.max(0,s.ends-now)
    if not f.bar then sweepTime(f,left) end
    local value=left and f.timer and textTime(left) or ""
    if f.last~=value then f.last=value f.time:SetText(value) end
    if f.bar then
        local amount=left or (s.present and 1 or 0)
        f.bar:SetValue(amount)
        barEdge(f.bar,amount/math.max(.1,s.total or 1))
    end
end
local function tint(f,s)
    if not s.present then A:IconColor(f,.36,.36,.36)
    elseif s.far then A:IconColor(f,1,.35,.35)
    elseif s.power then A:IconColor(f,.4,.55,1)
    elseif s.unusable or (s.ends and s.valid) then A:IconColor(f,.62,.62,.62)
    else A:IconColor(f,1,1,1) end
end
-- Movement has no event on 1.12. Do not retain the previous range colour.
function A:CheckRanges()
    local redraw
    for _,item in ipairs(self.rangeItems) do
        local s=self.states[item]
        if s and s.slot then
            local far=IsActionInRange(s.slot)==0
            if s.far~=far then
                s.far=far
                local f=self.bound[item]
                if (item.view or self.db.groups[item.group].view)==5 or self.moving then redraw=true
                elseif f and not self.simEnd then tint(f,s) end
            end
        end
    end
    if redraw then self:Render(GetTime()) end
end
local function pulse(e,t)
    e.data:SetScale(1+.16*math.sin(math.pi*t/.55))
end
local function resetPulse(e) e.data:SetScale(1) end
local function readyEffect(f)
    M.play(f.fx,"alertpop",.55,pulse,f.box,resetPulse)
    A:Play(f.fx,{effect="flash"})
end
local function paint(f,item,s,g,w,rowHeight,now)
    if f.item~=item then
        stop(f.fx)
        if f.bar then stop(f.bar) end
        f.item=item
    end
    f.display=s.display
    f:EnableMouse(g.tooltip and not A.moving or false)
    f:Show()
    local size=g.size
    f:SetWidth(w)
    f:SetHeight(rowHeight)
    f.box:SetWidth(size)
    f.box:SetHeight(size)
    if f.size~=size then
        A:FitIcon(f,f.box,f.fx,size)
        if not f.bar then
            f.fx:ClearAllPoints()
            f.fx:SetPoint("CENTER",f.box,"CENTER",0,0)
            f.fx:SetWidth(size)
            f.fx:SetHeight(size)
        end
    end
    local cd=not A:IsAura(item) and s.ends~=nil
    A:IconImage(f,s.icon or question,cd or not s.present)
    tint(f,s)
    f.count:SetText(s.count and s.count>1 and s.count or "")
    f.timer=g.timer
    if f.size~=size then
        f.size=size
        f.time:SetFont(DFUI.Typography.face,f.bar and 13 or math.min(20,math.max(10,math.floor(size*.37))),"OUTLINE")
        f.count:SetFont(DFUI.Typography.face,math.min(14,math.max(9,math.floor(size*.27))),"OUTLINE")
    end
    if f.bar then
        local textOnly=g.content==3
        local pad=textOnly and 0 or size+5
        A:FitTimerBar(f.bar,g,pad,w-pad,A:BarHeight(g))
        local labelWidth=math.max(12,f.bar:GetWidth()-(g.timer and 52 or 12))
        if textOnly then f.box:Hide() else f.box:Show() end
        f.name:SetWidth(labelWidth)
        f.name:SetText(g.content==2 and "" or DFUI.TruncateToWidth(item.name,labelWidth,f.name))
        f.bar:SetMinMaxValues(0,math.max(.1,s.total or 1))
    end
    f.ends,f.duration=s.ends,s.total
    timer(f,s,now)
    if s.proc and not f.fx.proc then
        f.fx.proc=M.play(f.fx,"active",nil,ants,1,function(e) e.host.proc=nil end)
    elseif not s.proc and f.fx.proc then M.stop(f.fx,"active") end
    if s.pop then readyEffect(f) s.pop=nil end
    if s.pending then
        for _,rule in ipairs(s.pending) do A:Play(f.bar and g.content==3 and f.bar or f.fx,rule) end
        s.pending=nil
    end
end
function A:Tick(now)
    if self.simEnd or not self.running then return end
    for item,f in pairs(self.bound) do
        local s=self.states[item]
        if s.ends then timer(f,s,now) end
    end
end
-- Reserve the bar even while idle, so an attack or cast cannot make
-- cooldowns jump. Both rectangles are measured in UIParent units.
local function aboveBar(bar,x,bottom,width,height)
    if not bar then return bottom end
    local left,low=bar:GetLeft(),bar:GetBottom()
    if not left or not low then return bottom end
    local scale=bar:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local right,top=(left+bar:GetWidth())*scale,(low+bar:GetHeight())*scale
    local center=UIParent:GetWidth()/2+x
    if right+10<=center-width/2 or left*scale>=center+width/2+10 or
        top+10<=bottom or low*scale>=bottom+height+10 then return bottom end
    return math.ceil(top+10)
end
local defaultGroups=A:Defaults().groups
local function place(row,g,count,w,rowHeight,limit,bottom,stacked)
    local len=math.min(math.max(1,count),limit)
    local lines=math.ceil(math.max(1,count)/limit)
    local cols,rows=len,lines
    if g.vertical then cols,rows=lines,len end
    local width=cols*(w+g.gap)-g.gap
    local height=rows*(rowHeight+g.gap)-g.gap
    -- Empty icon groups keep their original edit footprint at the default
    -- size. A timer placeholder already has the width of one real bar.
    if count==0 and row.group~=4 then
        width=math.floor(155*g.size/defaultGroups[row.group].size+.5)
    end
    if stacked then
        local assist=DFUI.Assist
        local attack=assist and assist.AttackBarFrame
        if attack and not (attack:IsShown() or assist:IsEnabled("uiAttackBar")) then attack=nil end
        bottom=aboveBar(DFUI.castbar,g.x,bottom,width,height)
        local nextY=aboveBar(attack,g.x,bottom,width,height)
        -- An attack timer below the cast bar can push this row into it.
        if nextY~=bottom then bottom=aboveBar(DFUI.castbar,g.x,nextY,width,height) end
    end
    row:SetWidth(width)
    row:SetHeight(height)
    row:ClearAllPoints()
    row:SetPoint("BOTTOM",UIParent,"BOTTOM",g.x,bottom)
    if A.hudOwner then row.hudBottom=bottom end
    local opacity=g.alpha/100
    if not A.combat and not A.simCombat then opacity=opacity*(g.idle or 100)/100 end
    row:SetAlpha((A.moving and not A.simCombat or A.hudOwner and not A.moving) and 1 or opacity)
    row:Show()
    return bottom
end
-- Compatibility for saved mode 6 only. New layouts never install this handler.
local function hoverRow(row)
    local over=MouseIsOver(row) and true or false
    if over==row.over then return end
    row.over=over
    for _,f in ipairs(row.pool) do
        if f.item and f.hoverOnly then
            f:SetAlpha(over and 1 or 0)
            f:EnableMouse(over and row.hints or false)
        end
    end
end
local function hoverUpdate() hoverRow(this) end
local function stopHover(row)
    if row.hover then row:SetScript("OnUpdate",nil) row.hover=nil end
end
-- Preview rows also work with the manager off. Never create an observation
-- or change the saved tracking list for a placeholder or a simulated timer.
local function previewItems()
    local list,states={},{}
    for _,v in ipairs(A.db.items) do
        if not v.hidden and not v.team then
            table.insert(list,v)
            states[v]={icon=v.icon}
        end
    end
    A:SortByLayout(list,false)
    return list,states
end
function A:BarWidth(g)
    return math.max(g.size+75,g.width or g.size+190)
end
function A:Render(now)
    local editing=self.moving or self.hudOwner
    local inspect=(editing or (self.panel and self.panel:IsShown())) and not self.simCombat
    local groups=self.preview or (self.hudOwner and self.hudOwner.skillDraft) or self.db.groups
    local list,states=self.items,self.states
    if editing and not self.running then list,states=previewItems() end
    if editing and not self.need.mount then
        for _,g in ipairs(groups) do
            if g.mount then self.previewMounted=self:Mounted() break end
        end
    end
    self.bound={}
    local baseline
    for _,id in ipairs({2,1,3,4}) do
        local g=groups[id]
        local row=self.groups[id] or rowFrame(id)
        local w=id==4 and self:BarWidth(g) or g.size
        local rowHeight=g.size
        if id==4 and g.barHeight then
            local pixel=DFUI_Libs.libnameplate:PlatePixel(row:GetEffectiveScale())
            rowHeight=math.max(g.content==3 and 15 or g.size,math.ceil(g.barHeight+2*pixel))
        end
        local available=g.vertical and UIParent:GetHeight() or UIParent:GetWidth()
        local limit=math.min(g.limit,math.max(1,math.floor((available+g.gap)/((g.vertical and rowHeight or w)+g.gap))))
        local count=0
        stopHover(row)
        if editing then
            row.caption:ClearAllPoints()
            row.caption:SetPoint("RIGHT",row,"LEFT",-8,0)
            row.caption:SetText(self.L.groups[id])
            row.caption:Show()
            row.shade:SetTexture(.2,.57,.82,self.simCombat and .12 or .32)
            if (self.owner or self.hudOwner) and not self.simCombat then row.shade:Hide() else row.shade:Show() end
        else
            row.caption:Hide()
            row.shade:Hide()
        end
        -- Count once and position by the actual length of each reversed row.
        local hover
        for _,item in ipairs(list) do
            if item.group==id then
                local s=states[item]
                local mode=item.view or g.view
                local active=s.present or (s.hold and s.hold>now) or not g.inactive
                local visible=active and inContext(g,item,now,self.simCombat or self.combat) and showIcon(mode,s,now)
                if inspect or visible then
                    count=count+1
                    local f=row.pool[count] or makeSlot(row)
                    self.bound[item]=f
                    if self.simEnd then
                        local left=self.simEnd-now
                        s={icon=s.icon or item.icon,present=true,valid=id<3,ends=left>0 and self.simEnd or nil,total=5}
                        f.sample=s
                    else f.sample=nil end
                    paint(f,item,s,g,w,rowHeight,now)
                    f.hoverOnly=mode==6 and not inspect
                    if f.hoverOnly then hover=true end
                    if editing then f:EnableMouse(false) end
                    f:SetAlpha((not inspect or self.simEnd or visible and mode~=6) and 1 or .38)
                end
            end
        end
        for i=1,count do
            local f=row.pool[i]
            local col,line=math.mod(i-1,limit),math.floor((i-1)/limit)
            if g.reverse then col=math.min(limit,count-line*limit)-col-1 end
            if g.vertical then col,line=line,col end
            f:ClearAllPoints()
            f:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",col*(w+g.gap),line*(rowHeight+g.gap))
        end
        for i=count+1,table.getn(row.pool) do
            local f=row.pool[i]
            if f.item then
                stop(f.fx)
                if f.bar then stop(f.bar) end
                f.item,f.sample=nil,nil
                f:Hide()
            end
        end
        if count>0 or (editing and inspect) then
            local stacked=not g.moved and id~=4
            local y=stacked and baseline or g.y
            y=place(row,g,count,w,rowHeight,limit,y,stacked)
            if stacked then baseline=y+row:GetHeight()+10 end
            if hover then
                row.over,row.hover,row.hints=nil,true,g.tooltip and not editing
                hoverRow(row)
                row:SetScript("OnUpdate",hoverUpdate)
            end
        else row:Hide() end
    end
    if self.hudOwner then self.hudOwner:SyncSkillRows(self) end
end
function A:StopSimulation()
    if self.simEnd then
        self.done.clock:SetScript("OnUpdate",nil)
        for _,f in pairs(self.bound) do stop(f.fx) f.sample=nil end
    end
    self.simEnd,self.simReady,self.simCombat=nil,nil,nil
end
function A:Simulate(mode)
    if not self.moving then return end
    local start=mode=="combat" and not self.simCombat or mode=="cooldown" and not self.simEnd
    self:StopSimulation()
    if start and mode=="combat" then self.simCombat=true
    elseif start then
        self.simEnd=GetTime()+5
        self.done.clock:SetScript("OnUpdate",function()
            local now=GetTime()
            if now>=A.simEnd+2 then
                A:StopSimulation()
                A.done:Refresh()
            elseif now>=A.simEnd then
                if not A.simReady then
                    A.simReady=true
                    A:Render(now)
                    for item,f in pairs(A.bound) do
                        if item.group<=2 then readyEffect(f) end
                    end
                end
            else
                for _,f in pairs(A.bound) do if f.sample then timer(f,f.sample,now) end end
            end
        end)
    end
    self.done:Refresh()
end
function A:HUDPreview(owner)
    self.hudOwner=owner
    if self.db and (self.running or owner) then self:Render(GetTime())
    else self:Clear() end
end
