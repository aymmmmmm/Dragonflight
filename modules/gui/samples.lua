-- Reusable drawing regions. No unit events, action buttons or live cast bindings.
-- One renderer per surface. A preset preview can be open over Settings.
-- Only the default instance reads live settings. Never swap DFUI.tempDB.
local function createSamples()
local P={textures={},texts={},spirals={}}
local function profile() return P.profile or DFUI.tempDB end
local Type=DFUI.Typography
local root=DFUI:GetInfoOrCons("tex")
local white="Interface\\Buttons\\WHITE8X8"
local tipPath=DFUI.Motion.edges.."tip.tga"
local icons={"Spell_Frost_FrostBolt02","Spell_Fire_FlameBolt","Spell_Holy_PowerWordShield",
    "Spell_Holy_Renew","Spell_Nature_Lightning","Spell_Arcane_Blink","Spell_Shadow_ShadowBolt",
    "Spell_Frost_FrostNova","Spell_Holy_HolyBolt","Spell_Nature_Rejuvenation","Spell_Fire_Immolation","Spell_Nature_Purge"}
local function icon(i) return "Interface\\Icons\\"..icons[i] end
local function place(t,x,y,w,h)
    t.previewX,t.previewY,t.previewW,t.previewH=x,y,w,h
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",P.canvas,"CENTER",x,y)
    t:SetWidth(math.max(.1,w)) t:SetHeight(math.max(.1,h))
end
-- Textures keep their parent for life. Keep the above-text raid signals in their own pool.
local tiles,signals={},{}
local function tile(x,y,w,h,path,layer)
    P.nt=P.nt+1
    local pool,index,parent=tiles,P.nt,P.canvas
    if layer=="RAID" then
        P.signalCount=P.signalCount+1
        pool,index,parent,layer=signals,P.signalCount,P.signalLayer,"OVERLAY"
    end
    local t=pool[index]
    if not t then
        t=parent:CreateTexture(nil,"ARTWORK")
        pool[index]=t
    end
    P.textures[P.nt]=t
    t:SetAlpha(1)
    t:SetBlendMode("BLEND")
    t:SetDrawLayer(layer or "ARTWORK")
    local missingTip=path==tipPath and not DFUI.TrySetTexture(t,path)
    if path~=tipPath then t:SetTexture(path or white) end
    t:SetVertexColor(1,1,1,1)
    t:SetTexCoord(0,1,0,1)
    place(t,x,y,w,h)
    if missingTip then t:Hide() else t:Show() end
    return t
end
-- The stock spark uses black for zero light. Match the live cast and energy bars.
local function sparkTile(x,y,w,h)
    local t=tile(x,y,w,h,"Interface\\CastingBar\\UI-CastingBar-Spark","OVERLAY")
    t:SetBlendMode("ADD")
    return t
end
local function box(x,y,w,h,r,g,b,a,layer)
    local t=tile(x,y,w,h,nil,layer)
    t:SetVertexColor(r,g,b,a or 1)
    return t
end
-- Composite samples contain quantities, color escapes and layout separators.
-- Restrict phrase expansion to mock text. Never process live unit or item names.
local native=GetLocale()=="zhCN"
function P:SampleText(s)
    if native or type(s)~="string" or not string.find(s,"[\228-\233]") then return s end
    local translated=DFUI.L(s)
    if translated~=s then return translated end
    local _,_,id=string.find(s,"^成员(%d+)$")
    if id then return string.format(DFUI.L("成员%d"),tonumber(id)) end
    _,_,id=string.find(s,"^第 (%d+) 小队$")
    if id then return string.format(DFUI.L("第 %d 小队"),tonumber(id)) end
    -- Frontiers keep punctuation and WoW color markup outside each phrase.
    s=string.gsub(s,"[\228-\233][\128-\191][\128-\191][\228-\233\128-\191]*",DFUI.L)
    if GetLocale()~="zhTW" then
        s=string.gsub(s,"，",", ")
        s=string.gsub(s,"。",".")
        s=string.gsub(s,"！","!")
        s=string.gsub(s,"？","?")
        s=string.gsub(s,"（","(")
        s=string.gsub(s,"）",")")
    end
    return s
end
local function text(s,x,y,w,h,size,font,align,flags,raw)
    P.nf=P.nf+1
    local f=P.texts[P.nf]
    if not f then
        f=DFUI.Typography.New(P.labels, nil,"OVERLAY", "GameFontNormalSmall")
        P.texts[P.nf]=f
    end
    -- A pooled timer may previously have been a name, and vice versa.
    f.dfSize,f.dfFont,f.barValue,f.barPercent=nil,nil,nil,nil
    if raw then f:SetShadowOffset(0,0) else Type.Shadow(f) end
    f:SetFont(font or Type.face,size,flags or "OUTLINE")
    f:SetAlpha(1)
    f:SetJustifyH(align or "CENTER")
    f:SetTextColor(1, 1, 1)
    place(f,x,y,w,h)
    f:SetText(DFUI.TruncateToWidth(P:SampleText(s),w,f))
    f:Show()
    return f
end
-- Live bars, cooldowns and unit timers are created without a FontObject template.
local function plainText(s,x,y,w,h,size,font,align,flags)
    return text(s,x,y,w,h,size,font,align,flags,true)
end
local function fit(w,h,scale)
    if P.static then return end
    P.requested=scale or 1
    P.factor=math.min(P.requested,(P.limit or 774)/w,(P.room or 104)/h)
    P.canvas:SetScale(P.factor)
end
-- Include all child regions, not just the base frame. Move the entire group
-- together so large aura offsets and multi-row layouts keep their geometry.
local function bounds(nt,nf)
    local l,r,t,b=1e6,-1e6,-1e6,1e6
    local function collect(pool,start,n)
        for i=start+1,n do
            local v=pool[i]
            if v:IsShown() then
                l=math.min(l,v.previewX) r=math.max(r,v.previewX+v.previewW)
                t=math.max(t,v.previewY) b=math.min(b,v.previewY-v.previewH)
            end
        end
    end
    collect(P.textures,nt,P.nt)
    collect(P.texts,nf,P.nf)
    return r-l,t-b,(l+r)/2,(t+b)/2
end

local function arrange(nt,nf,x,y,scale)
    local function move(pool,start,n)
        for i=start+1,n do
            local v=pool[i]
            if scale~=1 and pool==P.texts then
                local path,size,flags=v:GetFont()
                if path and size then v:SetFont(path,math.max(1,size*scale),flags) end
            end
            place(v,x+v.previewX*scale,y+v.previewY*scale,v.previewW*scale,v.previewH*scale)
        end
    end
    move(P.textures,nt,P.nt)
    move(P.texts,nf,P.nf)
end

-- Lay out one run of the same pooled regions inside a local rectangle. Use
-- actual extents so hotkey offsets, cooldowns and mirrored raid flows fit.
local function fitBlock(nt,nf,x,y,w,h,maxScale)
    local width,height,cx,cy=bounds(nt,nf)
    if width<=0 or height<=0 then return end
    local scale=math.min(w/width,h/height,maxScale or 10)
    arrange(nt,nf,x-cx*scale,y-cy*scale,scale)
    -- A static composition fits its XP frame as one piece, including the flare and labels.
    local xp=P.xpSample
    if xp and xp.slot and xp.slot>nt and xp.slot<=P.nt then
        xp.bar:SetScale(P.textures[xp.slot].previewW/xp.edge:GetWidth())
    end
end

-- The width measured on UIParent can differ by several pixels after the
-- sample is fitted to the sidebar. Measure unwrapped digits on that canvas
-- and leave room for rounding at both edges, without changing live bars.
local function fitBarDigits(value)
    local pct=value.barPercent
    local x,y=value.previewX,value.previewY
    local w,h=value.previewW,value.previewH
    if pct then
        w=w+x-pct.previewX
        x=pct.previewX
    end
    if not P.barMeasure then
        P.barMeasure=Type.New(P.labels,nil,"OVERLAY","GameFontNormalSmall")
        P.barMeasure:Hide()
    end
    local probe=P.barMeasure
    local pad=math.ceil(2/math.max(.1,P.canvas:GetEffectiveScale()))
    local function width(f)
        local path,size,flags=f:GetFont()
        probe:SetFont(path,size,flags)
        probe:SetText(f:GetText())
        return math.ceil(probe:GetStringWidth() or DFUI.MeasureWidth(f:GetText(),f))+pad
    end
    local path,size,flags=value:GetFont()
    local left=pct and width(pct)+2 or 0
    while size>6 and width(value)+left>w do
        size=math.max(6,size-1)
        value:SetFont(path,size,flags)
        if pct then
            pct:SetFont(path,math.min(size,Type.secondary),flags)
            left=width(pct)+2
        end
    end
    if pct then
        place(pct,x,y,left-2,h)
        place(value,x+left,y,w-left,h)
    end
end

function P:FitContent()
    local w,h,x,y=bounds(0,0)
    if w<=0 or h<=0 then return end
    local zoom=P.large and P.kind~="Plate" and 2 or 1
    fit(w,h,self.requested*zoom)
    arrange(0,0,-x,-y,1)
    for i=1,self.nf do
        local f=self.texts[i]
        if f.barValue then fitBarDigits(f) end
    end
end

local function outline(x,y,w,h)
    local function edge(x,y,w,h) box(x,y,w,h,1,.79,.25,1,"OVERLAY") end
    edge(x,y,w,1.5) edge(x,y-h+1.5,w,1.5)
    edge(x,y,1.5,h) edge(x+w-1.5,y,1.5,h)
end
local function heading(value,x,y,w)
    text(value,x,y,w,19,14,nil,nil,""):SetTextColor(unpack(Type.gold))
end

local function tint(t,rgb,dark)
    local v=1-dark
    t:SetVertexColor(rgb[1]*v,rgb[2]*v,rgb[3]*v)
end
local function bound(v,a,b) return math.max(a,math.min(b,v)) end
P.draw={tile=tile,box=box,text=text,tint=tint,root=root,place=place,bounds=bounds,fitBlock=fitBlock}
function P.draw.targetArrow(x,y,size,style)
    local icon=tile(x,y,size,size,DFUI.Assist.TargetArrowTexture(style),"OVERLAY")
    DFUI.Assist.PreviewTargetArrow(P.canvas,icon)
end

local classes={"WARRIOR","MAGE","PRIEST","ROGUE","DRUID","SHAMAN","PALADIN","HUNTER","WARLOCK"}
function P:Raid(mode)
    local card=DFUI.gui.Settings.raidCard
    local draft=not self.static and card and card.profile==profile().Raid and card.draft
    local d=draft or profile().Raid
    -- The small geometry inspector is a still. Do not freeze a transient
    -- combat number over a name. The full raid preview keeps its combat mode.
    local fighting=not self.inspector and (not self.docked or not self.raidCalm)
    local n=mode==1 and 1 or (mode==2 and 5 or 40)
    -- Show the wrap and growth direction in the inspector. Zoom in on a
    -- pair of members for the text and tracking controls.
    if self.inspector then
        local layout=self.editKey=="flow" or self.editKey=="gap" or self.editKey=="rows"
        n=layout and math.min(40,d.rows+5) or 2
    end
    local raid=DFUI.Raid
    local p=raid:Plan(d,raid:SampleGroups(n,d.partyMode and d.pets),d.compact,d.headers,mode==2)
    local w,h,hp=p.w,p.h,p.hp
    local watch=raid:CompileRules(d,p.aura)
    self.signalCount=0
    self.signalLayer=self.signalLayer or raid:IndicatorLayer(self.labels)
    local types,icons=table.getn(raid.dispelColors),table.getn(raid.buffIcons)
    local example
    local editing=self.editKey and string.find(self.editKey,"^track")
    local hint=""
    if editing or d.tracking then
        hint=(not d.tracking and "光环已关闭" or h<32 and "光环需高度不低于 32" or
            watch and "光环位置示例" or "尚未填写光环").." · "..d.trackSize.."  ·  "
    end
    if self.editKey=="combineGroups" or self.editKey=="sortBy" or self.editKey=="groupSortBy" then
        hint=d.combineGroups and "合并小队 · 按"..d.sortBy.."排序  ·  " or "分开小队 · 组内按"..d.groupSortBy.."排序  ·  "
    elseif self.editKey=="scale" then hint="团队缩放 "..math.floor(d.scale*100+.5).."%  ·  "
    elseif self.editKey=="dragon" then hint=d.dragon and "巨龙 10.1 样式  ·  " or "增强顶栏  ·  "
    elseif self.editKey=="greenHealth" then hint=d.greenHealth and "绿色生命条  ·  " or "职业色生命条  ·  "
    elseif self.editKey=="debuffs" then hint=d.debuffs and "显示减益  ·  " or "隐藏减益  ·  "
    elseif self.editKey=="rangeAlpha" then hint="超出 40 码时的不透明度 "..d.rangeAlpha.."%  ·  "
    elseif self.editKey=="healDisplay" then hint="治疗预读 · "..(DFUI.gui.Settings:DisplayValue("Raid","healDisplay",d.healDisplay) or d.healDisplay).."  ·  "
    elseif self.editKey=="smartCenter" then hint=d.smartCenter and "按满团居中  ·  " or "按锚点排列  ·  "
    elseif self.editKey=="powerSide" or self.editKey=="powerSize" then
        hint=(p.power and "资源条" or "资源条已隐藏 · ")..d.powerSide.." "..d.powerSize.."  ·  "
    end
    if d.dragon and not p.dragon then hint=hint.."增强顶栏  ·  " end
    local detail=self.detailView=="group" and mode==3
    local group=self.focusGroup or 2
    local only=detail and self.large
    if not detail then fit(p.width,p.height,d.scale) end
    if d.smartCenter and (p.dx>0 or p.dy>0) then
        box(-p.width/2,p.height/2,p.width,p.height,.35,.54,.69,.12,"BACKGROUND")
    end
    if not only then
        for _,t in pairs(p.titles) do
            local title=text(t.text,t.x-p.width/2,p.height/2-t.y,t.w,t.h,d.compact and Type.small or Type.style.barName.size,nil,nil,"")
            title:SetTextColor(unpack(Type.gold))
        end
    end
    local function member(i,cell,x,y,overview)
        i=cell.member.index or i
        local j=cell.slot
        local firstTexture,firstFont=self.nt+1,self.nf+1
        local class=classes[math.mod(i-1,9)+1]
        local c=DFUI:GetClassColor(class) or {r=.29,g=.58,b=.81}
        local flag=fighting and (i==15 and "离线" or i==32 and "死亡") or nil
        local active=fighting and not flag
        local pct=flag and 0 or active and (.51+math.mod((i-1)*17,50)/100) or 1
        local fx,fy=x+p.hx,y-p.hy
        local fw,fh=p.hw,hp
        if d.vertical then fh=hp*pct else fw=fw*pct end
        local bg
        if p.dragon then
            bg=tile(x,y,w,h,raid.art.."raid-bar-hp-bg.tga","BACKGROUND")
            bg:SetTexCoord(0,1,0,.53125)
            if i==1 then raid:Highlight(tile(x,y,w,h,nil,"OVERLAY"),true) end
        elseif i==1 then bg=box(x,y,w,h,1,.86,.22,1,"BACKGROUND")
        else bg=box(x,y,w,h,.06,.07,.08,1,"BACKGROUND") end
        if overview then self:Hit(bg,cell.group) end
        if p.dragon then
            if not flag then
                local hpBar=tile(fx,fy-hp+fh,fw,fh,raid.art.."raid-bar-hp-fill.tga")
                hpBar:SetTexCoord(0,fw/p.hw,1-fh/hp,1)
                if d.greenHealth then hpBar:SetVertexColor(0,1,0) else hpBar:SetVertexColor(c.r,c.g,c.b) end
            end
            if p.power then tile(x+p.mx,y-p.my,p.mw,p.mh,raid.art.."raid-bar-resource-background.tga","BORDER") end
        else
            box(x+1,y-1,w-2,h-2,.07,.08,.11,1,"BORDER")
            if not flag then box(fx,fy-hp+fh,fw,fh,c.r*.79,c.g*.79,c.b*.79) end
        end
        if p.power and not flag then
            local ratio=active and (.41+math.mod(i*13,60)/100) or 1
            local mh=p.mpVertical and p.mh*ratio or p.mh
            local power=DFUI.powerColors and DFUI.powerColors[class=="WARRIOR" and 1 or class=="ROGUE" and 3 or 0]
            local bar=box(x+p.mx,y-p.my-p.mh+mh,p.mpVertical and p.mw or p.mw*ratio,mh,.1,.38,.9)
            if p.dragon then
                bar:SetTexture(raid.art.."raid-bar-resource-fill.tga")
                bar:SetTexCoord(0,p.mpVertical and 1 or ratio,1-mh/p.mh,1)
            end
            if power then bar:SetVertexColor(power[1],power[2],power[3],1) end
        end
        local healing=active and d.prediction and profile().HealPredict.enabled and j<=2 and pct<=.82
        local healText
        if healing then
            local db=profile().HealPredict
            local rgb=db.predictColor
            if d.healDisplay~="仅数字" then
                if d.vertical then box(fx,fy-hp+fh+hp*.18,fw,hp*.18,rgb[1],rgb[2],rgb[3],db.predictAlpha)
                else box(fx+fw,fy,p.hw*.18,hp,rgb[1],rgb[2],rgb[3],db.predictAlpha) end
            end
            if d.healDisplay~="仅条" then
                local line=p.dragon and 10 or 11
                healText=plainText("+540",x+1,y-h+line,w-3,line,10,nil,"RIGHT")
                healText:SetTextColor(.4, 1, .4)
            end
        end
        if active and d.combat and j==2 then
            box(x+1,y-1,w-2,1,1,.22,.12,1,"OVERLAY") box(x+1,y-h+2,w-2,1,1,.22,.12,1,"OVERLAY")
            box(x+1,y-1,1,h-2,1,.22,.12,1,"OVERLAY") box(x+w-2,y-1,1,h-2,1,.22,.12,1,"OVERLAY")
        end
        if active and d.aggro and j==1 then
            if p.dragon then raid:Highlight(tile(x,y,w,h,nil,"RAID"),false)
            else box(x+w-6,y-1,5,5,1,.1,.08,1,"RAID") end
        end
        if active and d.lowMana>0 and j==3 then box(x+2,y-h+5,10,3,.22,.62,1,1,"OVERLAY") end
        local name=P:SampleText(cell.member.name)
        if active and pct*100<d.deficit then name="-"..math.floor(3000*(1-pct)+.5) end
        -- A still preview cannot fade a combat event. Use one member's
        -- text slot for the event instead of painting it over every group.
        local feedback=active and d.feedback and hp>=20 and i==(n==1 and 1 or 4)
        if feedback then name="+86" end
        local marked=active and j==1 and (d.buffs or d.dispel)
        local shown=active and d.dispel and (j==1 and types or j==3 and math.min(1,types)) or 0
        local amount=active and d.buffs and icons>0 and (j==1 and 6 or j==4 and 1) or 0
        if p.dragon then
            local harm=active and d.debuffs and (j==1 and 2 or j==3 and 1) or 0
            local plan=raid:DragonPlan(p,cell.member.role,marked,shown,amount,harm,d,healing and d.healDisplay~="仅条",flag)
            if j==1 then example=plan end
            if marked then DFUI.SetRaidMark(tile(x+plan.left,y-plan.top,11,11,nil,"RAID"),8) end
            if plan.role then raid:RoleArt(tile(x+plan.roleX,y-plan.top,12,12),plan.role) end
            local member=text("",x+plan.x,y-plan.top-1,plan.width,plan.display,plan.display,nil,"LEFT","")
            Type.RaidName(member,name,nil,plan.width)
            if feedback then member:SetTextColor(.4,1,.4) end
            if flag then
                local state=plainText("",x+3,y-plan.statusY,w-6,plan.statusH,math.min(plan.statusH,Type.style.barValue.size))
                state:SetText(Type.RaidStatus(flag,state,w-6))
                state:SetTextColor(.8, .8, .8)
            end
            for k=1,shown do
                raid:DispelArt(tile(x+plan.right-k*plan.ds,y-plan.top,plan.ds,plan.ds,nil,"RAID"),raid.dispelKinds[k])
            end
            local size=plan.size
            for k=1,harm do
                local ax,ay=x+plan.left+(k-1)*size,y-plan.ay
                tile(ax,ay,size,size,icon(k+6))
                raid:DebuffArt(tile(ax-1,ay+1,size+2,size+2,nil,"OVERLAY"),k==1 and "Magic" or "Poison")
            end
            for k=1,plan.count do
                tile(x+plan.right-k*size,y-plan.ay,size,size,raid.buffIcons[math.mod(k-1,icons)+1],"OVERLAY")
            end
        else
            local plan=raid:IndicatorPlan(w,h,p.font,watch,marked,shown,amount,d)
            if j==1 and not flag then example=plan end
            local line=math.min(h,plan.display+3)
            local width=plan.width
            -- Compact rows in the installer may have only one text line.
            if healText and plan.center+line/2>h-12 then
                local reserve=DFUI.MeasureWidth(healText:GetText(),healText)+4
                width=math.max(1,math.min(width,w-plan.x-reserve))
            end
            local member=text("",x+plan.x,y-plan.center+line/2,width,line,plan.display)
            Type.RaidName(member,name,flag,width)
            if feedback then member:SetTextColor(.4,1,.4) end
            if marked then DFUI.SetRaidMark(tile(x+1,y,11,11,nil,"RAID"),8) end
            for k=1,shown do
                local rgb=raid.dispelColors[k]
                box(x+plan.left+(k-1)*6,y-2,5,8,rgb[1],rgb[2],rgb[3],1,"RAID")
            end
            for k=1,plan.count do
                local dx,dy=raid:BuffPoint(plan,k)
                tile(x+dx,y-dy,plan.size,plan.size,raid.buffIcons[math.mod(k-1,icons)+1],"OVERLAY")
            end
        end
        if cell==p.cells[1] and p.aura then
            for i=1,8 do
                if (watch and watch.slots[i]~=nil) or (not watch and editing) then
                    local dx,dy,size=raid:WatchPoint(p.aura,i)
                    local rgb=d["trackTint"..i]
                    box(x+dx,y-dy,size,size,rgb[1],rgb[2],rgb[3],1,"OVERLAY")
                end
            end
        end
        if not flag and ((self.editKey=="rangeAlpha" and i==5) or (active and self.docked and (i==5 or i==23))) then
            for i=firstTexture,self.nt do self.textures[i]:SetAlpha(d.rangeAlpha/100) end
            for i=firstFont,self.nf do self.texts[i]:SetAlpha(d.rangeAlpha/100) end
        end
        return flag or math.floor(pct*100+.5).."%"
    end
    if not only then
        local left,right,top,bottom=1e6,-1e6,-1e6,1e6
        for i,cell in ipairs(p.cells) do
            local x,y=cell.x-p.width/2,p.height/2-cell.y
            member(i,cell,x,y,detail)
            if detail and cell.group==group then
                if d.combineGroups then outline(x-1,y+1,w+2,h+2) end
                left,right=math.min(left,x),math.max(right,x+w)
                top,bottom=math.max(top,y),math.min(bottom,y-h)
            end
        end
        if detail then
            if not d.combineGroups then outline(left-2,top+2,right-left+4,top-bottom+4) end
            fitBlock(0,0,-80,0,208,318,d.scale)
            box(37,117,1,234,.72,.58,.32,.45)
        end
    end
    if detail then
        local x=only and -24 or 46
        local width=only and 132 or 104
        heading("第 "..group.." 小队",x,128,width+42)
        for i,cell in ipairs(p.cells) do
            if cell.group==group then
                local y=82-(cell.slot-1)*46
                local nt,nf=self.nt,self.nf
                local status=member(i,cell,0,0)
                fitBlock(nt,nf,x+width/2,y,width,42)
                text(status,x+width+3,y+9,39,18,12,nil,"RIGHT",""):SetTextColor(unpack(Type.hint))
            end
        end
        hint="第 "..group.." 小队  ·  "..hint
    end
    if self.editKey=="ownHots" or self.editKey=="ownShield" then
        -- Show a sample duration without starting a real raid timer.
        local state=not d.buffs and "增益已关闭" or d[self.editKey] and "8s" or "已关闭"
        hint=DFUI.L(self.editKey=="ownShield" and "我的真言术：盾倒计时" or "我的持续治疗倒计时").." · "..DFUI.L(state).."  ·  "..hint
    end
    if example then
        if self.editKey=="buffLayout" or self.editKey=="buffs" or self.editKey=="dispel" then
            local mode=d.buffs and (d.buffLayout or "完整优先") or "增益已关闭"
            hint=mode.." · "..(fighting and ("增益 "..example.count.."/"..example.n.." · 驱散 "..example.shown) or "非战斗").."  ·  "
        end
        if example.conflict then hint="追踪点与姓名空间不足，建议增高  ·  "..hint
        elseif example.overlap then hint="增益可能遮名，建议加宽  ·  "..hint
        elseif example.width<2*p.font then hint="姓名不足两字宽  ·  "..hint end
    end
    return (draft and "预设未应用  ·  " or "")..hint..w.." × "..h.."  ·  "..(p.across and "每行 " or "每列 ")..p.rows.." 人  ·  "..(d.compact and "紧凑" or d.vertical and "纵向血条" or "横向血条")
end

function P:Cast(mode)
    local d=profile().Cast
    local target=mode==4
    local w,h=target and 126 or d.barWidth,target and 14 or d.barHeight
    local x=-w/2
    local media=root.."castbar\\"
    local reverse=mode==2
    local stopped=mode==3
    local direction=target and "left" or d.setFillDirection
    local font=DFUI.env.GetFontPath(d.castFont)
    local size=target and 11 or d.fontSize
    local extent=w+math.max(44,2*h+16)
    if d.showShadow and not target then tile(x,-h/2+5,w,h+9,media.."CastingBarFrameDropShadow.blp","BACKGROUND") end
    if target then box(x,h/2,w,h,.08,.08,.08,1,"BACKGROUND")
    else tint(tile(x,h/2,w,h,media.."CastingBarBackground.blp","BORDER"),d.castColor,d.castDarkMode) end
    local fill=tile(x,h/2,w,h,not target and DFUI.Motion.castBase or nil,"ARTWORK")
    if not target then
        DFUI.Motion.bindCastDetail(fill,tile(x,h/2,w,h,nil,"ARTWORK"))
    end
    local kind=stopped and "failed" or reverse and "channel" or "cast"
    if target then fill:SetVertexColor(.83,.48,.09) end
    local border
    if not target then
        border=tile(x,h/2,w,h,media.."CastingBarFrame.blp","OVERLAY")
        tint(border,d.castColor,d.castDarkMode)
    end
    if target then DFUI.ItemArt.Icon(tile(x-h-1,h/2,h,h,icon(1)))
    elseif d.showIcon then
        DFUI.ItemArt.Icon(tile(x-21,9,18,18,icon(reverse and 6 or 1)))
        tile(x-22,10,20,20,root.."actionbars\\border.blp","OVERLAY")
    end
    local spark,second,glow,tip
    local pipWidth=DFUI.Motion.pipWidth
    if not stopped then
        if not target then
            glow={host=border,layers={},preview=true}
            for i=1,(direction=="center" and 2 or 1) do
                local t=tile(0,0,1,1,nil,"ARTWORK")
                t.edgeKey=nil
                t.motionParent=border
                glow.layers[i]=t
            end
        else tip=tile(0,0,1,1,DFUI.Motion.edges.."tip.tga","ARTWORK") end
        spark=tile(x,h/2,pipWidth,h*1.25,nil,"OVERLAY")
        DFUI.Motion.bindPip(spark)
        if direction=="center" then
            second=tile(x,h/2,pipWidth,h*1.25,nil,"OVERLAY")
            DFUI.Motion.bindPip(second)
        end
    end
    local time
    local title=stopped and "已中断" or (reverse and "奥术飞弹" or "寒冰箭")
    if target then plainText(title,x+1,7,w-2,14,Type.secondary)
    else
        time=plainText("3.0",x,0,w,size+3,size,font,"RIGHT")
        local _,reserve,right,start,stop=DFUI.CastTextBounds(d,time,"3.0")
        local y=d.fontY+(size+3)/2
        -- Keep the animation centered on the bar while leaving room for
        -- text deliberately offset beyond either edge.
        if d.showTime then extent=math.max(extent,2*math.abs(x+right),2*math.abs(x+right-reserve)) end
        if d.showSpell then extent=math.max(extent,2*math.abs(x+start),2*math.abs(x+stop)) end
        if d.showPushback and d.showTime and mode==1 then
            local width=math.ceil(DFUI.MeasureWidth("+0.5",time))+3
            local limit=d.showSpell and math.max(start,0)+2*size+6 or 3
            if right<=w and right-reserve-width-6>=limit then
                plainText("+0.5",x+right-width,y,width,size+3,size,font,"RIGHT"):SetTextColor(unpack(Type.red))
                right=right-width-5
                stop=right-reserve-6
            end
        end
        place(time,x+right-reserve,y,reserve,size+3)
        if not d.showTime then time:Hide() end
        if d.showSpell then plainText(title,x+start,y,stop-start,size+3,size,font,d.textAlign) end
    end
    fit(extent,math.max(h+15,target and 0 or 2*math.abs(d.fontY)+size+3,d.showShadow and 3*h+8 or 0),self.large and 2 or 1)
    local elapsed,acc=0,0
    local function tick(dt)
        elapsed=math.mod(elapsed+dt,3)
        local f=stopped and .64 or elapsed/3
        if reverse then f=1-f end
        local left=direction=="center" and (1-f)/2 or direction=="right" and 1-f or 0
        place(fill,x+left*w,h/2,w*f,h)
        if target then fill:SetTexCoord(left,left+f,0,1)
        else DFUI.Motion.castFill(fill,left,left+f,kind) end
        if glow then DFUI.Motion.castGlow(glow,f,direction,kind) end
        if tip then
            local len=math.min(w*f,h*.5)
            place(tip,x+w*f-len,h/2,len,h)
        end
        if spark then
            place(spark,x+(direction=="right" and left or left+f)*w-pipWidth/2,h*.625,pipWidth,h*1.25)
        end
        if second then place(second,x+left*w-pipWidth/2,h*.625,pipWidth,h*1.25) end
        if time then time:SetText(string.format("%.1f",stopped and 1.1 or 3-elapsed)) end
    end
    tick(self.static and 1.86 or .03)
    if not stopped and not self.static then
        self.canvas:SetScript("OnUpdate",function()
            acc=acc+arg1
            if acc>=.035 then tick(acc) acc=0 end
        end)
    end
    if target then
        local cfg=profile().TargetCast
        local work=DFUI.gui.Base and DFUI.gui.Base.workspace
        local pending=not self.profile and work and work.pending and work.pending["TargetCast.enabled"]
        local caption=cfg.enabled and cfg.showBar and "目标施法" or "目标施法已关闭"
        if pending then caption=cfg.enabled and "重载后启用 DFUI" or "重载后停用 DFUI" end
        return w.." × "..h.."  ·  "..DFUI.L(caption)
    end
    return w.." × "..h.."  ·  模拟 3 秒施法"
end

local media=root.."unitframes\\"
local function swipe(texture,seconds)
    if P.static or not CooldownFrame_SetTimer then return end
    P.ns=P.ns+1
    local model=P.spirals[P.ns]
    if not model then
        model=CreateFrame("Model",nil,P.canvas,"CooldownFrameTemplate")
        P.spirals[P.ns]=model
        model.noCooldownCount=true
        model:EnableMouse(false)
    end
    model:ClearAllPoints()
    model:SetAllPoints(texture)
    CooldownFrame_SetTimer(model,math.max(.01,GetTime()+seconds-10),10,1)
end
local function classicPartyAuras(a,prefix)
    if prefix~="party" or a.partyEnhanced or not profile().Mini.enabled then return false end
    -- Let users inspect saved enhanced settings without changing live mode.
    local key=P.editKey or ""
    return not string.find(key,"^party") or key=="partyEnhanced" or key=="partyBuffs" or key=="partyDebuffs"
        or key=="partyFrameScale"
end
local function auraIcons(a,prefix)
    if not a.enabled then return 0 end
    local buff=prefix=="buffBar"
    local pos=buff and prefix or prefix.."Aura"
    local size=a[pos.."Size"]
    local gap=a[pos.."Spacing"]
    local per=buff and a.buffBarPerRow or a[prefix.."AurasPerRow"]
    local right=not buff and a[prefix.."GrowRight"]
    local stock=classicPartyAuras(a,prefix)
    if stock then size,gap,per,right=15,2,4,true end
    local target=prefix=="target"
    local x,y=0,0
    if not buff then
        -- Growth changes column direction, not the anchor of the first icon.
        x=(target and 128-size or (prefix=="player" and -128 or -64))+a[pos.."X"]
        y=(prefix=="player" or target) and 43+a[pos.."Y"] or -18+a[pos.."Y"]
        if prefix=="party" then
            local dx,dy,follow=DFUI.PartyArt.AuraPoint(a.partyAuraX,a.partyAuraY)
            local scale=follow and 1 or profile().Mini.partyFrameScale
            x,y=-60+dx/scale,-26.5+dy/scale
            if stock then x,y=-12,-16.5 end
        end
    end
    local count=0
    local fontSize=a[prefix.."TimerFontSize"]
    local outside=buff and not a.buffBarTimerInside
    local stepY=size+gap+(outside and fontSize+2 or 0)
    for group,kind in ipairs({"Buff","Debuff","Weapon"}) do
        if (buff or group<3) and (not stock or group==2) and a[prefix..(buff and "Show" or "")..kind.."s"] then
            local total=stock and 4 or group==3 and 2 or ((buff or group==1) and 6 or 3)
            if P.inspector and not stock and (group==1 or group==2 and not a[prefix..(buff and "Show" or "").."Buffs"]) then
                total=buff and 16 or 8
            end
            for i=1,total do
                local j=i
                if buff and a.buffBarSortOrder=="Duration ascending" then j=total+1-i
                elseif buff and a.buffBarSortOrder=="Default" then j=math.mod(i,total)+1 end
                local dx=x+(right and 1 or -1)*math.mod(i-1,per)*(size+gap)
                local dy=y-math.floor((i-1)/per)*stepY
                local index=math.mod(j-1+(group-1)*6,12)+1
                if group==2 then box(dx-1,dy+1,size+2,size+2,.83,.12,.09,1,"BORDER") end
                local art=tile(dx,dy,size,size,icon(index))
                local seconds=total-j+2
                if group==2 and (stock or a[prefix.."ShowSpiral"]) then swipe(art,seconds) end
                if stock and i==4 then plainText("3",dx+5,dy-size+10,size,10,10,nil,"RIGHT") end
                if buff or not stock and a[prefix.."Show"..kind.."Timer"] then
                    local style=a[prefix.."TimerStyle"]
                    local f=plainText("",dx,outside and dy-size or dy,size,outside and fontSize+2 or size,fontSize)
                    f:SetText(Type.AuraTime(seconds,style,not buff))
                    Type.AuraColor(f,style)
                end
                count=count+1
            end
            y=y-math.ceil(total/per)*stepY-(buff and a.buffBarFrameSpacing or math.max(0,5-gap))
        end
    end
    return count
end

-- The expanded aura view uses the unit's settings without changing live
-- anchors. Position edits still show the icons against the actual unit frame.
local auraExamples={
    {"奥术智慧","Spell_Holy_MagicalSentry",1620},{"霜甲术","Spell_Frost_FrostArmor02",840},
    {"真言术：盾",3,15},{"恢复",4,9},{"回春术",10,12},{"防护暗影","Spell_Shadow_AntiShadow",23},
    {"圣盾术","Spell_Holy_DivineIntervention",6},{"寒冰屏障","Spell_Frost_Frost",8},
    {"暗言术：痛","Spell_Shadow_ShadowWordPain",5},{"献祭",11,18},
    {"冰霜新星",8,3},{"破甲攻击","Ability_Warrior_Sunder",7},
}
local function auraIcon(i)
    local file=auraExamples[i][2]
    return type(file)=="number" and icon(file) or "Interface\\Icons\\"..file
end
local function auraPick(i) P.auraPick=i end
local function auraGroup(i) P.auraGroup=i P.auraPick=nil P.editKey=nil end
local function auraPanel(a,prefix)
    local size=a[prefix.."AuraSize"]
    local gap,per=a[prefix.."AuraSpacing"],a[prefix.."AurasPerRow"]
    local right=a[prefix.."GrowRight"]
    local stock=classicPartyAuras(a,prefix)
    if stock then size,gap,per,right=15,2,8,true end
    local font,style=a[prefix.."TimerFontSize"],a[prefix.."TimerStyle"]
    local tab=P.auraGroup or 3
    local width=per*(size+gap)-gap
    local span=math.max(218,width)
    local half=span/2
    for i,title in ipairs({"增益","减益","混合"}) do
        local x=(i-2)*72-34
        local hit=box(x,0,68,24,.26,.2,.11,i==tab and .95 or .4,"BACKGROUND")
        heading(title,x,-2,68)
        if i==tab then box(x,-23,68,1,1,.8,.22) end
        P:Hit(hit,i,auraGroup)
    end
    local y,selected,seconds=-35
    for group,key in ipairs({"Buff","Debuff"}) do
        if group==tab or tab==3 then
            local active=a.enabled and a[prefix..key.."s"]
            local title=group==1 and "增益" or "减益"
            if stock then title=group==1 and "增益（悬停）" or "减益（常驻最多 4 个）" end
            if not active then title=DFUI.L(title)..DFUI.L("（已关闭，示意）") end
            heading(title,-half,y,span)
            y=y-23
            local total=group==1 and 8 or 4
            local timer=not stock and a[prefix.."Show"..key.."Timer"]
            local step=size+gap+(timer and font+3 or 0)
            for k=1,total do
                local i=(group-1)*8+k
                local x=math.mod(k-1,per)*(size+gap)
                x=right and x-width/2 or width/2-size-x
                local top=y-math.floor((k-1)/per)*step
                local left=auraExamples[i][3]
                local pick=P.auraPick==i or not selected and (not P.auraPick or
                    (tab==1 and P.auraPick>8) or (tab==2 and P.auraPick<=8))
                if pick then selected,seconds=i,left end
                local art=tile(x,top,size,size,auraIcon(i))
                if not active then art:SetAlpha(.52) end
                if group==2 then
                    box(x-1,top+1,size+2,size+2,.83,.12,.09,1,"BORDER")
                    if stock or a[prefix.."ShowSpiral"] then swipe(art,math.min(10,left)) end
                    if stock and k==4 then
                        plainText("3",x+5,top-size+10,size,10,10,nil,"RIGHT")
                    elseif k==4 then
                        local _,cs=DFUI.DebuffSizes(size,font,Type.style.stack.size,timer)
                        cs=math.max(5,cs)
                        plainText("3",x,top,size,cs,cs,nil,"RIGHT")
                    end
                end
                if pick then outline(x-1,top+1,size+2,size+2) end
                if timer then
                    local fs=group==1 and Type.BuffTimerSize(font,left) or font
                    local f=plainText("",x-1,top-size,size+2,font+3,math.min(fs,size))
                    local value=Type.AuraTime(left,style,true)
                    if group==2 then
                        local ts=DFUI.DebuffSizes(size,font,Type.style.stack.size,k==4)
                        value,ts=DFUI.FitDebuffText(f,value,size,Type.face,ts,"OUTLINE")
                        if ts>0 then
                            place(f,x,top-size+ts,size,ts)
                            f:SetFont(Type.face,ts,"OUTLINE")
                        end
                    end
                    f:SetText(value)
                    Type.AuraColor(f,style)
                end
                P:Hit(art,i,auraPick)
            end
            y=y-math.ceil(total/per)*step-7
        end
    end
    if selected then
        box(-half,y,span,1,.55,.44,.26,.65)
        tile(-78,y-9,28,28,auraIcon(selected))
        text(auraExamples[selected][1],-40,y-7,130,17,13,nil,"LEFT",""):SetTextColor(unpack(Type.gold))
        local remaining=seconds>=60 and (seconds/60).." 分" or seconds.." 秒"
        text("剩余 "..remaining.."  ·  "..(selected==12 and 3 or 1).." 层",-40,y-24,140,17,12,nil,"LEFT",""):SetTextColor(unpack(Type.hint))
    end
    P.requested=1.16
    if stock then return "巨龙小队  ·  悬停最多 16 个增益、8 个减益" end
    if prefix=="party" and not a.partyEnhanced then return "增强预览（未开启）  ·  每行 "..per.." 个  ·  间距 "..gap end
    return "光环排列  ·  每行 "..per.." 个  ·  "..(right and "向右" or "向左").."  ·  间距 "..gap
end

local function portrait(x,y,size,unit)
    local t=tile(x,y,size,size,nil,"BORDER")
    local _,class=UnitClass("player")
    if P.static then class=unit=="target" and "MAGE" or P.actorClass or class end
    local classIcon=profile().hudPortrait
    if classIcon==nil then classIcon=P.static or profile().Player.classPortrait end
    if unit~="pet" and classIcon and DFUI.PortraitCoords[class] then
        t:SetTexture(root.."ui\\UI-Classes-Circles.tga")
        t:SetTexCoord(unpack(DFUI.PortraitCoords[class]))
    elseif SetPortraitTexture then SetPortraitTexture(t,"player")
    else t:SetTexture(icon(3)) end
end

local function barText(value,maximum,hidePercent,showMax,x,y,w,h,size,font,color,suffix,compact)
    local fmt=compact and DFUI.env.FormatNumber or tostring
    local s=fmt(value)..(showMax and "/"..fmt(maximum) or "")..(suffix or "")
    local percent=hidePercent and "" or math.floor(value/maximum*100).."%"
    local f=plainText("",x,y,w,h,size,font,hidePercent and "CENTER" or "RIGHT")
    local pct=not hidePercent and plainText("",x,y,w,h,size,font,"LEFT")
    local left=Type.Bar(f,pct,s,percent,w,h,size,font,true)
    f.barValue=true
    f.barPercent=left>0 and pct or nil
    if color then f:SetTextColor(unpack(color)) end
    if pct and left>0 then
        place(pct,x,y,math.max(left-2,1),h)
        place(f,x+left,y,w-left,h)
        if color then pct:SetTextColor(unpack(color)) end
    elseif pct then f:SetJustifyH("CENTER") end
end

local function health(x,y,w,h,unit,d,fraction,overflow,compact)
    local db=profile()
    local c={0,.9,.2}
    if d.classColor or (d.colorClass and unit~="pet" and unit~="focus") then
        local _,class=UnitClass("player")
        local rgb=DFUI:GetClassColor(P.static and (unit=="target" and "MAGE" or P.actorClass) or class)
        if rgb then c={rgb.r,rgb.g,rgb.b} end
    elseif (unit=="tot" or unit=="target") and d.colorReaction then c={1,.15,.1} end
    local fillPath=media..(compact and compact.file or "healthDF2.tga")
    local effectPath=fillPath
    if unit=="party" then
        local _,class=UnitClass("player")
        local path,r,g,b=DFUI.PartyArt.Health(d.colorClass and DFUI:GetClassColor(class))
        fillPath,c=path,{r,g,b}
        effectPath=DFUI.PartyArt.path.."health-tint.tga"
    end
    local fill=tile(x,y,w*fraction,h,fillPath,compact and compact.layer or "BORDER")
    fill:SetVertexColor(unpack(c))
    local uv=compact and compact.uv or unit=="party" and DFUI.PartyArt.HealthUV or DFUI.PlayerArt.HealthUV
    uv(fill,0,fraction)
    local effect=P.editKey
    if effect=="enablePulse" or effect=="pulseColor" or effect=="enableCutout" or effect=="cutoutColor"
        or effect=="shieldSuppressCutout" then
        local pulse=d.enablePulse and tile(x,y,w*fraction,h,effectPath,"ARTWORK")
        local suppressed=effect=="shieldSuppressCutout" and db.Shield.shieldSuppressCutout
        local lost=d.enableCutout and not suppressed and tile(x+w*fraction,y,w*.16,h,effectPath,compact and compact.layer or "BORDER")
        if pulse then
            uv(pulse,0,fraction)
            pulse:SetVertexColor(unpack(d.pulseColor)) pulse:SetBlendMode("ADD")
        end
        if lost then
            uv(lost,fraction,fraction+.16)
            lost:SetVertexColor(unpack(d.cutoutColor))
        end
        if pulse or lost then
            local timer=0
            P.canvas:SetScript("OnUpdate",function()
                timer=math.mod(timer+arg1,1.6)
                if pulse then pulse:SetAlpha(math.max(0,.55-timer)) end
                if lost then lost:SetAlpha(math.max(0,1-timer)) end
            end)
        end
        return
    end
    local predict=db.HealPredict
    local key=({player="showPlayer",target="showTarget",party="showParty",focus="showFocus"})[unit]
    local edge=x+w*fraction
    local top,fillH=DFUI.HealthFillBounds(h)
    if compact then top,fillH=0,h end
    local fillY=y-top
    if unit~="party" and fraction>0 and fraction<1 then
        local len=math.min(w*fraction,fillH*.5)
        tile(edge-len,fillY,len,fillH,DFUI.Motion.edges.."tip.tga","ARTWORK")
    end
    if predict.enabled and key and predict[key] and not overflow then
        local length=math.min(P.mode==12 and .4 or .16,1+predict.predictOverheal/100-fraction)*w
        local color=predict.predictColor
        if unit=="party" or compact then
            local gain=tile(edge,y,length,h,effectPath,compact and compact.layer or "BORDER")
            uv(gain,fraction,fraction+length/w)
            gain:SetVertexColor(color[1],color[2],color[3],predict.predictAlpha)
        else
            box(edge,fillY,length,fillH,color[1],color[2],color[3],predict.predictAlpha,"BORDER")
        end
        edge=edge+length
    end
    local sh=db.Shield
    if unit~="player" or not sh.enabled or not sh.shieldShowBar or P.mode==12 then return end
    local width=math.min(x+w-edge,w*.096)
    if width>0 then
        local t=tile(edge,fillY,width,fillH,media.."shield-fill.blp","BORDER")
        local v=sh.shieldTint
        t:SetVertexColor(v[1],v[2],v[3],sh.shieldAlpha)
        if sh.shieldOverlay then
            local stripe=tile(edge,fillY,width,fillH,media.."shield-overlay.blp","ARTWORK")
            stripe:SetTexCoord(0,width/32,0,fillH/32)
            stripe:SetAlpha(sh.shieldAlpha)
        end
        if not overflow and width>=1 and edge+width<x+w then
            local len=math.min(width,fillH*.5)
            tile(edge+width-len,fillY,len,fillH,DFUI.Motion.edges.."tip.tga","ARTWORK"):SetAlpha(sh.shieldAlpha)
        end
    end
    if overflow and sh.shieldGlow then
        local glow=tile(x+w+sh.shieldGlowOffset,fillY,sh.shieldGlowWidth,fillH,media.."shield-overshield.blp")
        glow:SetBlendMode("ADD")
        glow:SetAlpha(sh.shieldAlpha)
    end
end

local function mana(x,y,w,h,player,powerArt)
    local texture=powerArt and powerArt.file or "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Status.tga"
    local t=tile(x,y,w*.53,h,media..texture,powerArt and powerArt.layer or "BORDER")
    if powerArt then powerArt.uv(t,0,.53)
    else DFUI.PlayerArt.PowerUV(t,0,.53) end
    local power=0
    if P.static and player then
        power=P.actorClass=="WARRIOR" and 1 or P.actorClass=="ROGUE" and 3 or 0
    end
    t:SetVertexColor(DFUI.env.GetPowerColor(power))
end

local function partySample(d,font)
    local art=DFUI.PartyArt
    fit(120,53,d.partyFrameScale)
    portrait(-53,20.5,37,"party")
    local border=tile(-59,24.5,120,49,nil,"BORDER")
    art.Border(border)
    if type(UnitGroupRolesAssigned)=="function" then art.Role(tile(43,21.5,12,12),"HEALER") end
    tint(border,d.miniColor,d.miniDarkMode)
    health(-15,7.5,70,10,"party",d,.66)
    local path,r,g,b=art.Power(0)
    local power=tile(-19,-3.5,74*.53,7,path,"ARTWORK")
    art.PowerUV(power,0,.53)
    power:SetVertexColor(r,g,b)
    local label=text("队友",-14,26.5-art.nameY,57,12,art.nameSize,font,"LEFT","")
    local _,class=UnitClass("player")
    local color=DFUI.Tweaks:On(8) and DFUI:GetClassColor(class)
    if color then label:SetTextColor(color.r,color.g,color.b) else label:SetTextColor(unpack(Type.gold)) end
    if d.miniTextShow then
        local y=8.5+art.textY
        if d.noPartyPercent then barText(660,1000,true,d.miniPartyTextMaxShow,-14,y,68,12,art.textSize,font)
        else plainText("66%",-14,y,68,12,art.textSize,font) end
    end
end

local function mini(prefix)
    local d=profile().Mini
    local focus=prefix=="focus"
    local sizes=Type.mini
    local name=({pet="宠物",party="队友",tot="目标的目标",focus="焦点"})[prefix]
    local f=profile().Focus
    local font=focus and Type.face or DFUI.env.GetFontPath(d.frameFont)
    local scale=focus and f.focusFrameScale or d[prefix.."FrameScale"]
    if prefix=="party" then
        if not DFUI.PartyArt.Ready() then return DFUI.PartyArt.notice end
        partySample(d,font)
        local n=auraIcons(profile().Auras,prefix)
        return name.."  ·  缩放 "..string.format("%.0f%%",scale*100)..(n>0 and "  ·  "..n.." 个光环" or "")
    end
    local key=({pet="Pet",tot="Tot"})[prefix]
    local w=prefix=="tot" and 60 or 69
    local tot=prefix=="tot"
    local hp,mp=DFUI.MiniArt.Fills()
    local k=tot and DFUI.MiniArt.totScale or 1
    local ox,oy=-64*k,32*k
    local x=ox+(hp.x+hp.w/2)*k-w/2
    local hy,my=oy-hp.y*k,oy-mp.y*k
    fit(128,64,scale)
    local totArt=tot and DFUI.UnitFrameArt("ToT")
    if totArt and totArt.inset then tile(-56,28,112,56,media..totArt.inset,"BACKGROUND")
    else
        for _,p in ipairs({hp,mp}) do
            local bg=tile(ox+p.x*k,oy-p.y*k,p.w*k,p.h*k,media..p.file,"BACKGROUND")
            p.uv(bg,0,1)
            bg:SetVertexColor(.04,.05,.08,1)
        end
    end
    local healthTextY=hy+(13-hp.h*k)/2
    if tot then
        portrait(-50.5,22,32,prefix)
        tint(tile(-56,28,112,56,media..totArt.frame,"BORDER"),d.miniColor,d.miniDarkMode)
    else
        if prefix=="pet" then portrait(-57.5,26,36,prefix)
        else portrait(-57.5,25.75,35,prefix) end
        tint(tile(-64,32,128,64,media.."pet.blp","BORDER"),d.miniColor,d.miniDarkMode)
    end
    health(ox+hp.x*k,hy,hp.w*k,hp.h*k,prefix,d,.66,nil,hp)
    mana(ox+mp.x*k,my,mp.w*k,mp.h*k,false,mp)
    local label=(focus and plainText or text)(name,-20,30,focus and 42 or 67,13,sizes.name,font,nil,"")
    label:SetTextColor(unpack(Type.gold))
    if focus then
        plainText("60",22,30,17,12,sizes.level,font,nil,""):SetTextColor(unpack(Type.gold))
        plainText("66%",x,healthTextY,w,13,sizes.health,font)
        if f.focusShowDebuffs then
            local size=f.focusDebuffSize
            for i=1,4 do tile(x+(i-1)*(size+2),-13,size,size,icon(i+4)) end
        end
    elseif d.miniTextShow then
        local hide,max=d["no"..key.."Percent"],d["mini"..key.."TextMaxShow"]
        barText(660,1000,hide,max,x+3,healthTextY,w-6,13,sizes.health,font)
        barText(53,100,hide,max,x+3,my+(7-mp.h*k)/2,w-6,7,sizes.mana,font)
    end
    local n=prefix=="pet" and auraIcons(profile().Auras,prefix) or 0
    return name.."  ·  缩放 "..string.format("%.0f%%",scale*100)..(n>0 and "  ·  "..n.." 个光环" or "")
end

-- Read-only sample. No real unit frames or cast scripts in the settings panel.
local function dispelSample(db)
    local art=DFUI.ActionButtonArt
    local unit=DFUI.PartyArt
    local function sprite(x,y,w,h,u,v,sw,sh,layer)
        return DFUI.Dispel.Art(tile(x,y,w,h,root.."dispel.tga",layer),u,v,sw,sh)
    end
    local w,z=242,db.scale
    local slot=90+32*z
    local width=math.max(2*slot,w*z)
    local x=(width-2*slot)/2
    local left=(width-w*z)/2
    local top=30+32*math.max(1,z)
    fit(width,top+110*z,1)
    for i,k in ipairs({"solo","party"}) do
        local xx=x+(i-1)*slot
        local active=db.enabled and db[k]
        local lum=active and 1 or .38
        local d=(i==1 and 32 or 28)*z
        text(i==1 and "单人" or "五人队",xx,0,115,19,13):SetTextColor(unpack(Type.pale))
        local hp=tile(xx,-23,78,15,(unit.Health()))
        unit.HealthUV(hp,0,1)
        hp:SetVertexColor(lum,lum,lum)
        local path,r,g,b=unit.Power(0)
        local mp=tile(xx,-39,78,6,path)
        unit.PowerUV(mp,0,1)
        mp:SetVertexColor(r*lum,g*lum,b*lum)
        if active then
            sprite(xx+84,-20,d,d,420,248,58,58)
            tile(xx+84,-20,d,d,art.path,"OVERLAY"):SetTexCoord(unpack(art.normal))
        end
    end
    local y=-top
    tile(left,y,w*z,106*z,root.."interface\\ui-background-marble.blp","BACKGROUND")
    text("四十人团",left+8*z,y,119*z,26*z,13*z,nil,"LEFT"):SetTextColor(unpack(Type.pale))
    text(string.format(DFUI.L("可驱散 %d 人"),db.enabled and db.raid and 1 or 0),left+120*z,y,114*z,26*z,12*z,nil,"RIGHT")
    if db.enabled and db.raid then
        for i=1,2 do
            local yy=y-(27+39*(i-1))*z
            local c=DFUI.Dispel.school[i==1 and "Magic" or "Poison"]
            if i==1 then sprite(left+5*z,yy,232*z,38*z,300,404,72,36,"BORDER") end
            sprite(left+10*z,yy-5*z,28*z,28*z,i==1 and 192 or 64,160,58,58)
            sprite(left+10*z,yy-5*z,28*z,28*z,380,368,34,34,"OVERLAY"):SetVertexColor(c[2],c[3],c[4])
            text(string.format(DFUI.L("第 %d 队"),i),left+45*z,yy-3*z,86*z,16*z,12*z,nil,"LEFT")
            text(i==1 and "冰霜新星" or "中毒",left+45*z,yy-19*z,96*z,16*z,11*z,nil,"LEFT"):SetTextColor(c[2],c[3],c[4])
            text(i==1 and "优先驱散" or "禁止驱散",left+143*z,yy,86*z,38*z,11*z,nil,"RIGHT"):SetTextColor(unpack(i==1 and Type.pale or Type.red))
        end
    end
    return DFUI.L("驱散助手").."  ·  "..math.floor(100*z+.5).."%"
end
function P:Unit(mode)
    if mode==13 then return dispelSample(profile().Dispel) end
    local db=profile()
    local prefix=self.units[mode]
    if prefix=="colors" then
        for i,k in ipairs({"Warrior","Mage","Rogue","Druid","Hunter","Shaman","Priest","Warlock","Paladin","Mana","Rage","Focus","Energy"}) do
            local key="color"..k
            local x=math.mod(i-1,7)*92
            local y=-math.floor((i-1)/7)*36
            local color=db.Colors[key]
            box(x,y,86,26,.07,.09,.12,1,"BACKGROUND")
            box(x+3,y-3,20,20,unpack(color))
            text(DFUI.defaults.Colors[key][7],x+26,y,58,26,12):SetTextColor(unpack(color))
        end
        return db.Colors.colorScheme.."  ·  职业与资源颜色"
    end
    local a=db.Auras
    local page=DFUI.gui.Settings.topicPage
    local first=page and page.first and page.first[page.current]
    local key=self.editKey or ""
    local inAura=first and first.m=="Auras" or page and page.current=="全部" and self.auraView
    if self.pageKind=="Unit" and mode<=4 and inAura and not string.find(key,"Aura[XY]$") then
        if string.find(key,"Debuff") or string.find(key,"Spiral") then self.auraGroup=2
        elseif string.find(key,"Buff") then self.auraGroup=1 end
        return auraPanel(a,prefix)
    end
    if prefix=="buffBar" then
        if not a.enabled or a.buffBarMode=="Disabled" then return "独立增益栏已关闭" end
        if a.buffBarMode=="Default" then return "使用客户端默认增益栏" end
        if string.find(key,"^watch") then
            local title=DFUI.L(DFUI.defaults.Auras[key][7])
            if a.watchBars or key~="watchBars" then
                local function sample(y,empty)
                    box(0,y,176,22,.04,.07,.1,1,"BACKGROUND")
                    tile(1,y-1,20,20,icon(1))
                    if not empty then box(23,y-2,96,18,.11,.37,.63,1,"BORDER") end
                    text("×2",29,y,48,22,12)
                    text(empty and "—" or "12.5",119,y,52,22,12)
                end
                sample(0,false)
                if a.watchKeep then sample(-25,true) end
            end
            return title.."  ·  "..(a[key] and DFUI.L("开启") or DFUI.L("关闭"))
        end
        local n=auraIcons(a,prefix)
        return "独立增益栏  ·  "..n.." 个图标"
    end
    if mode>=3 and mode<=7 then return mini(prefix) end
    local player=mode~=2
    local overflow=mode==8
    prefix=player and "player" or "target"
    local d=player and db.Player or db.Target
    local scale=d.frameScale
    local font=DFUI.env.GetFontPath(d.frameFont)
    local x,y=-128,43
    local layout=DFUI.UnitFrameArt(player and "Player" or "Target",player and d.eliteBorder~="standard")
    local mirror=layout.mirror
    local bx,w=player and -28 or -101,player and 130 or 129
    local art=DFUI.PlayerArt
    local frameHeight=player and art.BorderHeight(d.eliteBorder) or 86
    fit(256,mode==9 and math.max(112,frameHeight) or frameHeight,scale)
    local bg=tile(x,y,256,86,media..layout.inset,"BACKGROUND")
    bg:SetTexCoord(0,1,0,86/128)
    local size=layout.size
    -- Native PlayerPortrait keeps its TOPLEFT anchor when its size changes.
    local cx,cy=player and 42+size/2 or layout.x,player and 12+size/2 or layout.y
    portrait(x+cx-size/2,y-cy+size/2,size,prefix)
    local fraction=overflow and 1 or mode==12 and .94 or .664
    local powerWidth=player and art.PowerWidth(d.eliteBorder)
    if player then
        local hp,mp=art.health,art.power
        health(x+hp.x,y-hp.y,hp.w,hp.h,prefix,d,fraction,overflow)
        mana(x+mp.right-powerWidth,y-mp.y,powerWidth,mp.h,true)
    else
        local hp,mp=DFUI.TargetArt.health,DFUI.TargetArt.Power()
        health(x+hp.x,y-hp.y,hp.w,hp.h,prefix,d,fraction,overflow)
        mana(x+mp.x,y-mp.y,mp.w,mp.h,false,mp)
    end
    local border=player and DFUI.PlayerBorderFile(d.eliteBorder) or layout.frame
    local frame=tile(x,y,256,frameHeight,media..border,"OVERLAY")
    frame:SetTexCoord(mirror and 1 or 0,mirror and 0 or 1,0,frameHeight/128)
    tint(frame,d[prefix.."Color"],d[prefix.."DarkMode"])
    local nx=bx+(player and 3 or 26)
    if DFUI.Tweaks:On(8) then
        local _,class=UnitClass("player")
        local c=DFUI:GetClassColor(self.static and (player and self.actorClass or "MAGE") or class)
        local a=c and DFUI.Tweaks:NameBackground(prefix)
        if a then
            local bg=tile(x+a.x,y-a.y,a.w,a.h,a.path,"BORDER")
            bg:SetTexCoord(unpack(a.uv))
            bg:SetVertexColor(c.r,c.g,c.b,1)
        end
    end
    text(player and "玩家" or "目标",nx,31,97,18,d.nameSize,font,nil,""):SetTextColor(unpack(Type.gold))
    text("60",player and bx+102 or bx+3,31,23,18,d.levelSize,font,nil,Type.LevelStyle()):SetTextColor(unpack(Type.gold))
    if d.textShow then
        local hr=fraction
        local hc=d.textColoringHealth and {1,hr,hr}
        local mc=d.textColoringResource and {1,.53,.53}
        if DFUI.Tweaks:On(22)=="生命渐变与资源色" then
            local r,g,b,mr,mg,mb=DFUI.Tweaks:StatusColors(hr,db.Colors.colorMana)
            hc,mc={r,g,b},{mr,mg,mb}
        end
        local sh=db.Shield
        local suffix
        if player and mode~=12 and sh.enabled and sh.shieldShowText then
            suffix=Type.ShieldSuffix(overflow and 12340 or 480,sh.shieldTextShort,sh.shieldTextFormat,
                self.editKey=="shieldUncertainMark" and sh.shieldUncertainMark,sh.shieldTextColor)
        end
        barText(overflow and 5000 or mode==12 and 4700 or 3320,5000,d.noPercent,d.textMaxShow,bx+5,10,w-10,20,d.healthSize,font,hc,suffix,not player)
        local short=self.static and player and (self.actorClass=="WARRIOR" or self.actorClass=="ROGUE")
        barText(short and 53 or 1590,short and 100 or 3000,d.noPercent,d.textMaxShow,bx+5,-10,w-10,12,d.manaSize,font,mc,nil,not player)
    end
    if player then
        local function part(p)
            local t=tile(x+cx+p.x,y-cy-p.y,p.w,p.h,nil,"OVERLAY")
            art.Texture(t,p)
            return t
        end
        local combat,resting=mode==9,mode==10
        local glow,rest
        local speed=combat and d.glowSpeed or d.restingSpeed
        local alpha=combat and d.glowAlpha or d.restingAlpha
        if (combat and d.combatGlow) or (resting and d.restingGlow) then
            glow=part(art.status)
            if combat then glow:SetVertexColor(1,0,0) else glow:SetVertexColor(unpack(d.restingColor)) end
            glow:SetAlpha(alpha)
        end
        part(combat and art.sword or art.corner)
        if combat and db.PVPIcon.enabled then
            local p=UnitFactionGroup("player")=="Alliance" and art.Alliance or art.Horde
            local badge=part(p)
            if db.PVPIcon.pvpDark then badge:SetVertexColor(.1,.1,.1) end
            local value=art.PvPTime(89)
            local w=math.ceil(DFUI.MeasureWidth(value,Type.face,Type.small,""))+2
            local left=x+cx+p.x+p.w/2-(w+art.estimateWidth)/2
            local top=y-cy-p.y-p.h+2
            text("≈",left,top,art.estimateWidth,13,Type.dense,art.estimateFont,"CENTER",""):SetTextColor(unpack(Type.gold))
            text(value,left+art.estimateWidth,top,w,13,Type.small,nil,"CENTER",""):SetTextColor(unpack(Type.gold))
        end
        if combat and d.energyTick then
            local sw,sh=DFUI.Motion.energySparkWidth,27
            sparkTile(x+art.power.right-(powerWidth+sw)/2,y-art.power.y+(sh-art.power.h)/2,sw,sh)
        end
        if resting then rest=part(art.rest) end
        if glow or rest then
            local elapsed,index=0,0
            self.canvas:SetScript("OnUpdate",function()
                elapsed=elapsed+arg1
                if rest then index=art.RestFrame(rest,elapsed,index) end
                if glow then glow:SetAlpha(alpha*art.Pulse(math.mod(elapsed*speed,1))) end
            end)
        end
    end
    local n=auraIcons(a,prefix)
    local label=mode==12 and ("过量治疗上限 "..db.HealPredict.predictOverheal.."%") or mode==9 and "战斗" or mode==10 and (d.frameHide and "休息 · 满血时隐藏" or "休息") or overflow and "满血护盾" or (player and "玩家" or "目标")
    return label.."  ·  "..n.." 个光环  ·  缩放 "..string.format("%.0f%%",scale*100)
end

local function decorations(d,width,height,media)
    if d.mainBarBG and d.mainBarGrid==1 then
        for j=1,2 do
            local w=width/2+6
            local t=tile(j==1 and -w or 0,height/2+6,w,height+12,media.."HDActionBar.tga","BACKGROUND")
            if j==2 then t:SetTexCoord(1,0,0,1) end
            tint(t,d.barsColor,d.barsDarkMode)
        end
    end
    if d.showGryphoon and (d~=DFUI.tempDB.Bars or DFUI:ControlValue("Bars","showGryphoon")) then
        local alliance=UnitFactionGroup("player")=="Alliance"
        local file=alliance and "GryphonNew" or "WyvernNew"
        if d.altGryphoon then file=alliance and "altGyph" or "altWyv" end
        local size=180*d.gryphoonScale
        for i=1,2 do
            local x=(i==1 and -1 or 1)*(width/2+d.gryphoonX+size/2)
            local t=tile(x-size*.32,d.gryphoonY+size*.44,size*.64,size*.77,media..file..".tga","BACKGROUND")
            if (i==1)==d.flipGryphoon then t:SetTexCoord(.82,.18,.06,.83) else t:SetTexCoord(.18,.82,.06,.83) end
            t:SetAlpha(d.gryphoonAlpha)
            tint(t,d.barsColor,d.barsDarkMode)
        end
    end
    if d.pagingShow then
        local s=d.pagingScale
        local x=d.pagingSwap and -width/2-d.pagingX-25*s or width/2+d.pagingX
        local y=(d.pagingSwap and -1 or 1)*(height-36)/2
        tile(x,y+32*s,25*s,25*s,media.."page_up_normal.tga")
        tile(x,y-7*s,25*s,25*s,media.."page_down_normal.tga")
        text("1",x,y+7*s,25*s,14*s,11*s)
    end
end

local spells={"寒冰箭","火焰冲击","真言术：盾","恢复","闪电链","闪现术",
    "暗影箭","冰霜新星","圣光术","回春术","献祭","净化术"}
local sampleKeys={"1","2","3","4","5","6","7","8","9","0","-","="}
local sampleDuration=10
local function cooldownText(x,y,size,left,cd)
    local lib=DFUI_Libs.libnameplate
    local full=lib:SharedTimerStyle()
    if full then
        if full.blizzardText and full.totalThreshold<=sampleDuration then
            lib:Timer(plainText("",x,y,size,size,full.blizzardSize),left,full,size,full.blizzardSize,nil,cd)
        end
    elseif cd.minDuration<=sampleDuration then
        lib:OrdinaryTimer(plainText("",x,y,size,size,cd.fontSize),left,cd)
    end
end

-- The compact bar and the skill close-up share the live indicator's
-- artwork, placement and 0.2 second fade at the simulated range boundary.
local function rangeMark(x,y,size,r)
    local v=r.indicatorDark and 0 or 1
    local mark
    if r.indicatorSimple then
        mark=plainText("●",x+size-14,y+3,14,14,12)
        mark:SetTextColor(v,v*.2,v*.2)
    else
        mark=tile(x,y,size,size,root.."actionbars\\indicator_.tga","OVERLAY")
        mark:SetVertexColor(v,0,0)
    end
    mark:SetAlpha(r.indicatorAlpha)
    return mark
end
local function fadeRange(marks,opacity,elapsed)
    local v=opacity*bound(math.min(elapsed,1.2-elapsed)/.2,0,1)
    for _,mark in ipairs(marks) do mark:SetAlpha(v) end
end

local skills={1,6,2,8,3,10}
local times={4,8,5,3,5,6}
local function focusSkill(i)
    P.skill=i
    P.coolTime,P.coolElapsed=times[i],0
    P.coolPlaying=nil
    if P.mode==3 then P:Select("Cooldown",1) return true end
end
local function playCooldown()
    if P.mode==3 then
        P:Select("Cooldown",1)
    end
    P.coolPlaying=not P.coolPlaying
end
function P:Cooldown(mode)
    if mode==4 then
        local c=profile().PersonalResource
        heading("个人战斗资源条",0,0,244)
        DFUI.DrawPersonalResourceSample(function(x,y,w,h,r,g,b,path,alpha)
            tile(122+x,-36-y,w,h,path):SetVertexColor(r,g,b,alpha or 1)
        end,c.combo,true)
        return c.combatOnly and "仅在战斗中显示" or "始终显示"
    end
    local cd,r=profile().Cooldowns,profile().RangeIndicator
    local focus=self.skill or 2
    local left=mode==3 and 0 or self.coolTime or times[focus]
    local faded={}
    local function draw(i,x,y,size)
        local selected=focus==i
        local n=selected and left or (i==3 or i==5) and 0 or i==6 and .5 or times[i]
        local far=selected and mode==2 or not selected and i==3
        local art=tile(x,y,size,size,icon(skills[i]),"BACKGROUND")
        DFUI.ItemArt.Icon(art)
        tile(x-2,y+2,size+4,size+4,root.."actionbars\\border.blp")
        if selected then outline(x-2,y+2,size+4,size+4) end
        if n>0 then
            box(x,y,size,size*n/sampleDuration,0,0,0,.4,"BORDER")
            if cd.enabled and cd.showText then cooldownText(x,y,size,n,cd) end
        end
        if r.enabled and far then table.insert(faded,rangeMark(x,y,size,r)) end
        text(tostring(i),x,y-size+13,size-2,13,11,nil,"RIGHT"):SetTextColor(unpack(Type.gold))
        self:Hit(art,i,focusSkill)
    end
    for i=1,6 do draw(i,(i-1)*50,0,39) end
    heading("技能特写",0,-66,289)
    draw(focus,38,-99,80)
    text(spells[skills[focus]],140,-106,144,22,16,nil,"LEFT",""):SetTextColor(unpack(Type.gold))
    text("按键 "..focus,140,-132,142,18,13,nil,"LEFT","")
    local status=mode==3 and "冷却结束" or mode==2 and (r.enabled and "距离过远" or "距离提示已关闭") or "剩余 "..left.." 秒"
    text(status,140,-155,149,19,13,nil,"LEFT",""):SetTextColor(unpack(mode==2 and Type.red or Type.green))
    box(35,-200,220,5,.22,.19,.13,1,"BORDER")
    box(35,-200,220*(1-left/sampleDuration),5,.95,.71,.25)
    local hit=box(81,-222,128,27,.27,.18,.09)
    heading(self.coolPlaying and "暂停" or mode==3 and "重新播放" or "播放倒计时",81,-226,128)
    self:Hit(hit,0,playCooldown)
    local fade=mode==2 and r.indicatorFade and r.enabled
    if not fade then self.rangeElapsed=nil end
    if self.coolPlaying or fade then
        if fade and self.rangeElapsed then fadeRange(faded,r.indicatorAlpha,self.rangeElapsed) end
        self.canvas:SetScript("OnUpdate",function()
            if fade then
                P.rangeElapsed=math.mod((P.rangeElapsed or 0)+arg1,2)
                fadeRange(faded,r.indicatorAlpha,P.rangeElapsed)
            end
            if not P.coolPlaying then return end
            -- Repainting replaces this script. Keep subsecond progress across
            -- redraws and pauses, independent of the range indicator's fade.
            P.coolElapsed=(P.coolElapsed or 0)+arg1
            local remaining=left-P.coolElapsed
            if remaining<=.000001 then
                P:Select("Cooldown",3)
            else
                local scale=cd.lastSecondTenths and remaining<1 and 10 or 1
                local nextTime=math.max(1,math.ceil(remaining*scale-.000001))/scale
                if nextTime~=left then
                    P.coolElapsed=math.max(0,nextTime-remaining)
                    P.coolTime=nextTime
                    P:Repaint()
                end
            end
        end)
    end
    if mode==2 then return "距离提示  ·  "..math.floor(r.indicatorAlpha*100+.5).."%" end
    if not cd.enabled or not cd.showText then return "冷却数字已关闭" end
    if DFUI_Libs.libnameplate:SharedTimerStyle() then return "使用姓名板共用冷却样式" end
    local threshold=cd.minDuration<=1.5 and "> 1.5" or "≥ "..cd.minDuration
    return cd.fontSize.." 号  ·  总冷却 "..threshold.." 秒  ·  "..(cd.lastSecondTenths and "末秒小数" or "整秒")
end

function P:Bars(mode)
    local db=profile()
    local d=db.Bars
    local key=self.bars[mode]
    local gryphon=key=="gryphon"
    if gryphon then mode,key=1,"mainBar" end
    if key=="combo" then
        local c=db.ComboPoints
        local step=30+(c.hudGap or 5)
        fit(30+4*step,30,c.scale)
        for i=1,5 do
            local path=root.."generic\\combo_"
            local x=(i-3)*step-15
            tile(x,15,30,30,path.."empty.blp","BORDER")
            if i<=3 then tile(x,15,30,30,path.."full.blp"):SetVertexColor(unpack(c.color)) end
        end
        return "连击点  ·  3 / 5  ·  屏幕 Y 偏移 "..c.yOffset
    end
    local grid=mode<=5 and DFUI.BarLayouts[bound(math.floor(d[key.."Grid"]+.5),1,6)] or {cols=10,rows=1}
    local size,spacing=mode<=5 and 36 or 30,d[key.."Spacing"]
    local step=size+spacing
    local width,height=grid.cols*step-spacing,grid.rows*step-spacing
    local media=root.."actionbars\\"
    local art=DFUI.ActionButtonArt
    local hasFrame=art and DFUI.HUDTextureReady(art.path)
    local font=DFUI.env.GetFontPath(d.hotkeyFont)
    local detail=self.detailView=="sideBar" and (mode==4 or mode==5)
    local focus=self.focusButton or 6
    if gryphon then
        local size=180*d.gryphoonScale
        local half=math.abs(width/2+d.gryphoonX+size/2)+size*.32
        fit(math.max(width,2*half)+16,math.max(height,2*math.abs(d.gryphoonY)+size*.88)+14,d.mainBarScale)
    elseif not detail then fit(width+16,height+14,d[key.."Scale"]) end
    local alpha=d[key.."Alpha"]
    if not detail and not self.static then self.canvas:SetAlpha(alpha) end
    local fading
    if mode==1 then decorations(d,width,height,media) end
    local function button(i,x,y)
        local nt,nf=self.nt,self.nf
        local keyLabel=detail and sampleKeys[i] or tostring(i)
        local image=tile(x,y,size,size,i==4 and not d.macroIcons and "Interface\\Icons\\INV_Misc_QuestionMark" or icon(self.static and math.mod(i-1+(mode-1)*5,12)+1 or i),"BORDER")
        if i~=4 then DFUI.ItemArt.Icon(image) end
        local rim=hasFrame and tile(x,y,size*46/45,size,art.path) or tile(x-2,y+2,size+4,size+4,media.."border.blp")
        if hasFrame then rim:SetTexCoord(unpack(art.normal)) end
        tint(rim,d.barsColor,d.barsDarkMode)
        if i==(detail and focus or 1) then
            local hover=hasFrame and tile(x,y,size*46/45,size,art.path) or tile(x,y,size,size,media.."uiactionbariconframehighlight.tga")
            if hasFrame then hover:SetTexCoord(unpack(art.hover)) end
            hover:SetVertexColor(unpack(d.highlightColor))
        end
        local cd=db.Cooldowns
        local countdown=(i==2 or i==6) and cd.enabled and cd.showText
        -- In the 30-unit pet and stance previews the key would obscure
        -- the remaining time. Still show the keys on the other examples.
        local showKey=d.hotkeyShow and not (size==30 and countdown)
        if showKey then
            local h=10*d.hotkeyScale+2
            plainText(keyLabel,x+d.hotkeyX,y-size+h+d.hotkeyY,size,h,h-2,font):SetTextColor(unpack(d.hotkeyColour))
        end
        if countdown then
            local left=i==2 and 8 or self.editKey=="lastSecondTenths" and .5 or 2
            cooldownText(x,y,size,left,cd)
        elseif i==3 and db.RangeIndicator.enabled then
            local r=db.RangeIndicator
            local indicator=rangeMark(x,y,size,r)
            if r.indicatorFade and self.editKey=="indicatorFade" then
                fading=fading or {}
                table.insert(fading,indicator)
            end
        elseif i==4 and d.macroShow then
            text("宏",x+d.macroX,y+d.macroY,size,9*d.macroScale+2,9*d.macroScale,font):SetTextColor(unpack(d.macroColour))
        elseif i==5 and d.reagentCount then plainText("5",x,y,size-2,14,Type.style.count.size,nil,"RIGHT") end
        if detail then
            -- Keep the preview instructions readable at minimum bar opacity.
            for j=nt+1,self.nt do
                local t=self.textures[j]
                t:SetAlpha(t:GetAlpha()*alpha)
            end
            for j=nf+1,self.nf do self.texts[j]:SetAlpha(self.texts[j]:GetAlpha()*alpha) end
            self:Hit(image,i)
            if i==focus then outline(x-2,y+2,size+4,size+4) end
        end
    end
    for i=1,math.min(d.hudButtons or 12,grid.cols*grid.rows) do
        local j=(mode==4 or mode==5) and 12-i or i-1
        local x=math.mod(j,grid.cols)*step-width/2
        local y=math.floor(j/grid.cols)*step-height/2+size
        button(i,x,y)
    end
    if detail then
        local stacked=grid.cols>grid.rows and not self.large
        local left=self.large and 60 or stacked and -77 or 4
        local top=self.large and 63 or stacked and 26 or 116
        if stacked then
            fitBlock(0,0,0,117,310,150,d[key.."Scale"])
        elseif self.large then
            fitBlock(0,0,-107,0,285,220,d[key.."Scale"])
        else
            fitBlock(0,0,-90,0,130,398,d[key.."Scale"])
        end
        local size=self.large and 80 or 53
        heading(self.large and "按钮特写" or "局部放大",left,top,size+95)
        local first=self.large and focus or bound(focus-1,1,10)
        for j=0,(self.large and 0 or 2) do
            local i=first+j
            local y=top-(self.large and 70 or 55)-j*62
            local nt,nf=self.nt,self.nf
            button(i,0,0)
            fitBlock(nt,nf,left+size/2,y,size,size)
            text(spells[i],left+size+10,y+18,87,18,13,nil,"LEFT","")
            text("按键 "..sampleKeys[i],left+size+10,y-2,87,17,12,nil,"LEFT",""):SetTextColor(unpack(Type.gold))
        end
        local hint=text("点击按钮切换特写",left,top-(self.large and 123 or 214),size+95,17,12,nil,nil,"")
        hint:SetTextColor(unpack(Type.hint))
    end
    if fading then
        local elapsed=0
        local opacity=db.RangeIndicator.indicatorAlpha*(detail and alpha or 1)
        self.canvas:SetScript("OnUpdate",function()
            elapsed=math.mod(elapsed+arg1,2)
            fadeRange(fading,opacity,elapsed)
        end)
    end
    if gryphon then
        return DFUI.L("狮鹫").."  ·  "..math.floor(d.gryphoonScale*100+.5).."%  ·  X "..d.gryphoonX.."  Y "..d.gryphoonY
    end
    local state=mode>=2 and mode<=5 and not d[key.."Show"] and "  ·  当前隐藏" or ""
    if detail then
        return grid.cols.." × "..grid.rows.."  ·  间距 "..spacing.."  ·  缩放 "..math.floor(d[key.."Scale"]*100+.5).."%  ·  按钮 "..focus..state
    end
    return grid.cols.." 列 × "..grid.rows.." 行  ·  间距 "..spacing.."  ·  缩放 "..string.format("%.0f%%",d[key.."Scale"]*100)..state
end

-- Fixed absolute values, formatted by the same code as a real plate.
local sampleHealth={GetMinMaxValues=function() return 0,5000 end,GetValue=function(self) return self.value end}
local sampleUnit={health=sampleHealth}
local plateKinds={"ENEMY_PLAYER","FRIENDLY_PLAYER","ENEMY_PLAYER","ENEMY_NPC","FRIENDLY_NPC","NEUTRAL_NPC","ENEMY_NPC"}
local plateNames={"敌对玩家","友方玩家","敌对玩家","敌对生物","友方生物","中立生物","精英生物"}
local plateLevels={60,60,60,58,60,12,62}
local plateHP={80,80,80,68,100,94,42}
local plateFilters={
    ["dfui.friendlyNameOnly"]=true,["dfui.nameOnlyThrough"]=true,
    ["nameplates.enemynpc"]=true,["nameplates.enemyplayer"]=true,["nameplates.neutralnpc"]=true,
    ["nameplates.friendlynpc"]=true,["nameplates.friendlyplayer"]=true,
}
local function platePick(mode)
    P:Select("Plate",mode)
    return true
end
-- The full editor needs the entire canvas for its exact offsets and scale.
local basicPlateStyle={borderColor={.2,.2,.2,1}}
local function plateGroup(scene,mode,lib,style)
    local w,h,x,y=bounds(1,0)
    local opacity=style and mode~=3 and style.inactiveAlpha or 1
    local top=y-h/2-23
    for i,id in ipairs({mode==5 and 4 or 5,mode==6 and 4 or 6}) do
        local kind=plateKinds[id]
        local visible=not style or lib:HealthVisible({kind=kind,target=false},{},style,plateHP[id]*50,5000)
        local c=lib:PlateColors(kind,false,style or basicPlateStyle)
        local left=x+(i==1 and -107 or -25)
        local row=top-(i-1)*43
        local hit=box(left,row,132,34,0,0,0,0)
        P:Hit(hit,id,platePick)
        text(plateNames[id].."  "..plateLevels[id],left,row,132,17,13):SetAlpha(opacity)
        if visible then
            box(left,row-18,132,12,.025,.025,.03,opacity,"BORDER")
            local fill=box(left+1,row-19,130*plateHP[id]/100,10,c[1],c[2],c[3],opacity)
            if style then
                fill:SetTexture(DFUI.PlateSettings:BarPath(style.healthTexture))
                if style.showHP then text(plateHP[id].."%",left,row-17,132,14,11):SetAlpha(opacity) end
            end
        end
    end
    place(scene,x-math.max(w+20,272)/2,y+h/2+32,math.max(w+20,272),h+150)
    scene:SetTexCoord(0,.89,.08,.65)
    scene:SetVertexColor(.28,.31,.39)
end
-- Reuse the renderer's edges and row packing. All sample units are local.
local function combatSample(lib,c,selected,columns,actor)
    local names=DFUI_Libs.plateData.dyndebuffs
    local sample={unit="preview",combatRows={
        {effect=names["Shadow Word: Pain"],texture="Interface\\Icons\\Spell_Shadow_ShadowWordPain",record={caster="player",start=0,duration=2}},
        {effect=names["Kidney Shot"],texture="Interface\\Icons\\Ability_Rogue_KidneyShot",record={caster="player",start=0,duration=5}},
    }}
    if actor and actor.effects=="mine" then sample.combatRows[2]=nil end
    local count=lib:SelectDebuffs(sample,c,0)
    if c.prioritizeDebuffs then count=math.min(count,columns*(selected and 2 or 1)) end
    return sample.sortedRows,count,sample.ranks
end
local function sampleMarker(x,y,font,fs,other,c)
    local size=math.min(Type.style.alert.size,fs)
    local state=c.attackMarker and (other and "attackOther" or "attackMe") or "controlled"
    local color=DFUI_Libs.libnameplate:AttackColor(c,state)
    local mark=c.controlMarker and DFUI_Libs.libnameplate:AttackColor(c,"controlled") or color
    local height=c.controlMarker and 6 or other and 4 or 8
    box(x,y+height/2,12-height,height,mark[1],mark[2],mark[3])
    local value=DFUI.PlateSettings:Text(GetLocale(),state)
    local width=math.max(size*2,DFUI.MeasureWidth(value,font,size,"OUTLINE"))+3
    plainText(value,x+10,y+size/2+1,width,size+2,size,font,"LEFT","OUTLINE")
        :SetTextColor(unpack(color))
end
local function sampleClass(actor)
    if actor then return DFUI:GetClassColor(actor.class) end
    return DFUI:GetClassColor("MAGE")
end
local function plateBorder(lib,c,actor,background,size,edge,alpha)
    if size<=0 then return end
    local outline
    if actor or P.compareSide then
        -- A second BarOutline call reanchors the frame. Each half needs its own.
        local key=P.compareSide or actor
        P.actorOutlines=P.actorOutlines or {}
        outline=P.actorOutlines[key] or CreateFrame("Frame",nil,P.canvas)
        P.actorOutlines[key]=outline
        outline:SetAlpha(P.compareAlpha or actor.target and 1 or c.inactiveAlpha)
    else
        outline=P.plateOutline or CreateFrame("Frame",nil,P.canvas)
        P.plateOutline=outline
    end
    local offset=lib:BarOutline(outline,background,size,c.blizzardBorder)
    outline:SetBackdropBorderColor(edge[1],edge[2],edge[3],alpha)
    outline:Show()
    -- Include the frame's outer bounds in the texture-based scene fit.
    box(background.previewX-offset,background.previewY+offset,background.previewW+2*offset,
        background.previewH+2*offset,0,0,0,0,"BORDER")
end
-- Both layouts sample the same instant. Channel bars drain, normal casts fill.
local function sampleCast(channel)
    if channel then return .4,"1.2" end
    return .6,"1.0"
end
local function sampleLevel(label,mode)
    local color=GetDifficultyColor and GetDifficultyColor(plateLevels[mode])
    if color then label:SetTextColor(DFUI.PlateSettings:LevelColor(color.r,color.g,color.b))
    end
end
local function classicSample(lib,c,mode,selected,visible,scale,actor)
    local kind=plateKinds[mode]
    local npc=mode==4 or mode==7
    local channel=actor and actor.channel or mode==3
    local cast=c.castbar and (selected or not c.castTargetOnly) and mode~=5 and mode~=6 and (not actor or actor.spell)
    local hp=actor and actor.hp or plateHP[mode]
    local font,fs,flags,ls,gs=DFUI.PlateSettings:TextStyle(c)
    local raid=actor and actor.raid or not actor and ((selected and npc) or (P.editKey and string.find(P.editKey,"raidicon")))
    local guild=c.guildName and mode<=3 and gs or false
    local combo=selected and c.comboPoints and 5 or 0
    local count=c.showDebuffs and (not actor or actor.effects) and 2 or 0
    local g={}
    local pixel=lib:PlatePixel(scale*(WorldFrame and WorldFrame:GetEffectiveScale() or 1))
    local important=cast and c.importantCasts and (actor and actor.major or not actor and mode==4) and not channel
    lib:ClassicGeometry(g,c,pixel,selected and c.targetZoom and 1 or 0,fs,visible,guild,raid,combo,false,important)
    local effects,ranks
    if (actor or c.prioritizeDebuffs) and count>0 then
        effects,count,ranks=combatSample(lib,c,selected,g.columns,actor)
    end
    lib:ClassicRows(g,cast,count)
    local w,h=g.width,g.height
    local base,edge,a=lib:PlateColors(kind,selected,c)
    if selected and c.targetGlow then
        local glow=c.glowColor
        tile(-w/2-30,15,w+60,h+30,DFUI.PlateSettings.media.."dot","BACKGROUND")
            :SetVertexColor(glow[1],glow[2],glow[3],c.glowColorAlpha)
    end
    if visible then
        local bg=c.backgroundColor
        local background=box(-w/2,0,w,h,bg[1],bg[2],bg[3],c.backgroundColorAlpha)
        plateBorder(lib,c,actor,background,lib:EdgeWidth(P.panel,c,pixel),edge,a)
        local fill=box(-w/2,c.verticalHealth and -h*(1-hp/100) or 0,c.verticalHealth and w or w*hp/100,
            c.verticalHealth and h*hp/100 or h,1,1,1,1,"OVERLAY")
        fill:SetTexture(DFUI.PlateSettings:BarPath(c.healthTexture))
        local class=mode<=3 and profile().Nameplates.classColor and sampleClass(actor)
        if class and ((mode==2 and c.friendlyClassColor) or (mode~=2 and c.enemyClassColor)) then
            fill:SetVertexColor(class.r,class.g,class.b)
        else fill:SetVertexColor(unpack(base)) end
        if c.showHP then
            local size=DFUI.PlateSettings:HealthTextSize(fs)
            local value=lib:HPText(sampleUnit,c)
            local width=math.max(w,DFUI.MeasureWidth(value,font,size,"OUTLINE")+2)
            local x=c.hpAlign=="LEFT" and -w/2 or c.hpAlign=="RIGHT" and w/2-width or -width/2
            text(value,x,g.hpTop,width,size+2,size,font,c.hpAlign)
        end
    end
    local name=text("",-w/2,g.nameTop,w,g.nameTop-g.nameBottom,fs,font,nil,flags)
    name:SetText(lib:PlateName(P:SampleText(actor and actor.name or plateNames[mode]),name,c,c.width))
    local ally=mode==2 and not selected and c.friendlyNameClass and profile().Nameplates.classColor and sampleClass(actor)
    if ally then name:SetTextColor(ally.r,ally.g,ally.b) end
    if not selected and c.combatName and mode~=2 and mode~=5 then name:SetTextColor(unpack(Type.red)) end
    local level=plateLevels[mode]..(mode==7 and "+" or "")
    local levelWidth=math.max(ls*1.5,DFUI.MeasureWidth(level,font,ls,flags))+2
    sampleLevel(text(level,g.sideX,g.levelY+(ls+2)/2,levelWidth,ls+2,ls,font,"LEFT",flags),mode)
    if guild then text("<公会名称>",-w/2,g.guildTop,w,gs+2,gs,font,nil,flags) end
    if (c.attackMarker or c.controlMarker) and mode==4 and (not actor or actor.victim) then
        sampleMarker(math.max(g.sideX+levelWidth+2,raid and g.raidCX+g.mark/2+4 or 0),g.levelY,font,fs,actor and actor.victim=="other",c)
    end
    if raid then
        tile(g.raidCX-g.mark/2,g.raidCY+g.mark/2,g.mark,g.mark,DFUI.PlateSettings.media.."raidicons","OVERLAY")
            :SetTexCoord(.75,1,.25,.5)
    end
    for i=1,combo do box((i-(combo+1)/2)*8-2.5,g.comboY+5,5,5,i<4 and 1 or .3,i>2 and 1 or .3,.3,.75) end
    if cast then
        local cy=-h-g.castGap
        local r,green,b=DFUI_Libs.libcast:BarColor(channel,true)
        box(-w/2,cy,w,g.castH,0,0,0,.85,"BORDER")
        local progressValue,timeLeft=sampleCast(channel)
        local progress=tile(-w/2,cy,w*progressValue,g.castH,DFUI.PlateSettings:BarPath(c.healthTexture))
        progress:SetVertexColor(r,green,b,1)
        local art=actor and actor.art or important and "Interface\\Icons\\Spell_Holy_Heal02" or icon(channel and 6 or 9)
        DFUI.ItemArt.Icon(tile(-w/2-g.castIconGap-g.icon,cy+(g.icon-g.castH)/2,g.icon,g.icon,art,"OVERLAY"))
        local size=g.castFont
        local y=cy+(size+2-g.castH)/2
        text(timeLeft,g.sideX,y,4*size,size+2,size,font,"LEFT")
        if important or selected and c.castSpellName then
            text(actor and actor.spell or mode==4 and "治疗术" or "寒冰箭",-g.labelWidth/2,y,g.labelWidth,size+2,size,font)
        end
    end
    for i=1,count do
        local x,y=lib:ClassicAura(g,i,count)
        local s=g.auraSize
        x,y=x-s/2,y+(g.above and s or 0)
        if ranks and ranks[i]<=2 then box(x-1,y+1,s+2,s+2,1,.78,.18,1,"BORDER") end
        tile(x,y,s,s,effects and effects[i].texture or icon(i+3)):SetTexCoord(.07,.93,.07,.93)
        if c.debuffTimers then lib:Timer(plainText("",x,y,s,s,c.timerSize),effects and effects[i].record.duration or i*3+3,c,s,nil,0) end
    end
    if selected and not P.hudPlate and DFUI.Assist:IsEnabled("uiTargetArrow") then
        local size,x,y=DFUI.Assist.TargetArrowLayout()
        P.draw.targetArrow(x-size/2,g.highest+y+size,size)
    end
    return g
end
-- Fixed actors only. No live unit, target, cast or aura lookups in a scene.
local healArt="Interface\\Icons\\Spell_Holy_Heal02"
local channelArt="Interface\\Icons\\Spell_Shadow_SiphonMana"
local plateScenes={
    dragonflight={
        {mode=4,name="敌人1",hp=64,target=true,raid=true,spell="治疗术",art=healArt,major=true,effects="both"},
        {mode=4,name="敌人2",hp=47,channel=true,spell="精神鞭笞",art=channelArt,effects="mine"},
    },
    sceneTank={
        {mode=4,name="敌人1",hp=83,victim="me",effects="mine"},
        {mode=4,name="敌人2",hp=64,target=true,raid=true,spell="治疗术",art=healArt,major=true,effects="both"},
        {mode=4,name="敌人3",hp=47,victim="other",channel=true,spell="精神鞭笞",art=channelArt},
    },
    sceneDamage={
        {mode=4,name="敌人1",hp=83,effects="mine"},
        {mode=4,name="敌人3",hp=47,target=true,raid=true,effects="both"},
        {mode=4,name="敌人2",hp=64,spell="治疗术",art=healArt,major=true,effects="mine"},
    },
    sceneHeal={
        {mode=2,name="队友1",hp=100,class="WARRIOR",raid=true},
        {mode=2,name="队友2",hp=43,class="PRIEST",effects="mine"},
        {mode=2,name="队友3",hp=100,class="WARLOCK",target=true},
        {mode=2,name="队友4",hp=100,class="DRUID"},
    },
    scenePvP={
        {mode=1,name="敌对玩家1",hp=83,class="WARRIOR",target=true,effects="both"},
        {mode=2,name="友方玩家",hp=64,class="PRIEST"},
        {mode=1,name="敌对玩家2",hp=47,spell="恐惧术",art="Interface\\Icons\\Spell_Shadow_Possession",major=true},
        {mode=4,name="根基图腾",hp=100,totem=true},
    },
}
local function plateText(key) return DFUI.PlateSettings:SceneText(key) end
local function sceneCaption(scene,style,draft)
    local db=profile().Nameplates
    local t=plateText
    local status=t(draft and (draft.compare and "original" or "preview") or "readonly")
    local hint
    if not db.enabled then hint=t("disabled")
    elseif db.renderMode~="full" or not DFUI.Plates.active then hint=t("inactive")
    elseif scene=="sceneHeal" then
        local shown=FRIENDNAMEPLATES_ON
        local clicks=style.clickThrough and "through" or style.nameOnlyThrough and style.friendlyNameOnly and "namesThrough" or "click"
        hint=t(shown and "friendsOn" or "friendsOff").." · "..t(clicks).." · "..t(style.showFriendly)
        if not shown then hint=hint.." · "..t("toggle") end
    elseif scene=="sceneTank" then
        hint=style.controlMarker and not style.attackMarker and t("controlled") or not style.attackMarker and t("markerOff") or SUPERWOW_VERSION and (t("attackMe").." / ? / "..t("attackOther")) or t("markerDemo")
    elseif scene=="scenePvP" and not db.classColor then hint=t("colorsOff")
    elseif not style.castbar or style.castTargetOnly then hint=t(style.castbar and "onlyCast" or "castOff")
    elseif not style.showDebuffs then hint=t("debuffOff")
    elseif not draft and not (DFUI_PlatesCharacter and DFUI_PlatesCharacter.pendingScene==scene) then hint=t("applyVia")
    else hint=style.width.." × "..style.healthHeight end
    local kept=draft and not draft.compare and DFUI.PlateSettings:Retained(draft)
    local title=t(scene).." · "..status
    if DFUI_PlatesCharacter and DFUI_PlatesCharacter.pendingScene==scene and not draft then
        title=t(scene).." · "..t("reload")
    elseif draft and not draft.compare and draft.rows[1] then
        local current=DFUI.PlateSettings.sceneOrder[DFUI.Plates:SceneIndex()]
        title=t("original").." "..t(current).." · "..t("preview").." "..t(scene)
    end
    return title.." · "..hint..(kept and " · "..kept or "")
end
local function renderScene(self,scene)
    local host=DFUI.Plates
    local draft=self.hoverScene and host:ScenePreview(scene) or self.classicPlan
    if draft and not host:SceneCurrent(draft) then
        draft=nil
    end
    local plan=draft or host:ScenePreview(scene)
    if not plan then plan=host:ScenePreview(scene,nil,nil,true) end
    local style=plan.compare and plan.original or plan.config
    local x=0
    for i,actor in ipairs(plateScenes[scene]) do
        local nt,nf=self.nt,self.nf
        if actor.totem and style.totemIcons then
            tile(-16,16,32,32,"Interface\\Icons\\Spell_Nature_GroundingTotem"):SetTexCoord(.07,.93,.07,.93)
        else
            self:Plate(actor.mode,actor,style)
        end
        local width,_,cx=bounds(nt,nf)
        arrange(nt,nf,x+width/2-cx,actor.target and 8 or 0,1)
        if not actor.target then
            for j=nt+1,self.nt do self.textures[j]:SetAlpha(style.inactiveAlpha) end
            for j=nf+1,self.nf do self.texts[j]:SetAlpha(style.inactiveAlpha) end
        end
        x=x+width+16
    end
    return sceneCaption(scene,style,draft)
end
-- Reuse fixed combat examples on both sides. A selected enemy cannot show
-- non-target casts/opacity, and a wounded ally cannot show name-only mode.
local function roleSample(actor,name)
    local sample={}
    for key,value in pairs(actor) do sample[key]=value end
    sample.name=name
    return sample
end
local roleSamples={
    sceneTank=roleSample(plateScenes.sceneTank[3],"暗影祭司"),
    sceneDamage=roleSample(plateScenes.sceneDamage[3],"战斗牧师"),
    sceneHeal=roleSample(plateScenes.sceneHeal[1],"友方战士"),
    scenePvP=roleSample(plateScenes.scenePvP[3],"敌方术士"),
}
function P:PlateView(mode,work)
    local host=DFUI.Plates
    local active=host.active
    if not active or DFUI_Libs.libnameplate:Mode()~="full" then return self:Plate(mode) end
    local current=active.config
    local plan=work.candidate
    local actor=plan and plan.groups and not work.manualSample and roleSamples[plan.scene]
    if actor then
        mode=actor.mode
        self.mode=mode
        self.classicGeometry=nil
    end
    local inactive=actor and not actor.target or not actor and (mode==3 or plateFilters[self.editKey])
    local offsetGuide=self.editKey=="nameplates.vertical_offset" or
        plan and plan.config.verticalOffset~=current.verticalOffset or
        work.draft and work.draft.config and work.draft.config.verticalOffset~=current.verticalOffset
    local function draw(cfg,side)
        local nt,nf=self.nt,self.nf
        self.compareSide=side
        self.compareAlpha=side and (inactive and cfg.inactiveAlpha or 1)
        self.styleOverride=cfg
        local caption=self:Plate(mode,actor,cfg)
        -- A small icon can leave the dynamic timer at its configured
        -- minimum. Show a second, explicitly sized example beside the plate.
        if (self.editKey=="appearance.cd.dynamicsize" or self.editKey=="appearance.cd.font_size")
            and cfg.showDebuffs and cfg.debuffTimers then
            local width,_,cx=bounds(nt,nf)
            local left=cx+width/2+16
            tile(left,24,40,40,icon(7))
            DFUI_Libs.libnameplate:Timer(plainText("",left,24,40,40,cfg.timerSize),8,cfg,40)
            text("40 × 40",left-5,-17,50,13,11)
        end
        if offsetGuide then
            -- Shift the artwork against a common fixed tick. Fitting only
            -- the shifted regions would recenter them and hide the change.
            arrange(nt,nf,0,cfg.verticalOffset,1)
            box(-cfg.width/2-16,0,12,1,1,.8,.3,1,"OVERLAY")
        end
        if side and inactive then
            for j=nt+1,self.nt do self.textures[j]:SetAlpha(cfg.inactiveAlpha) end
            for j=nf+1,self.nf do self.texts[j]:SetAlpha(cfg.inactiveAlpha) end
        end
        self.styleOverride,self.compareSide,self.compareAlpha=nil,nil,nil
        self.requested=self.large and 3 or work.actualSize and 1 or 1.7
        return caption
    end
    local function dimensions(cfg)
        local size=cfg.width.." × "..cfg.healthHeight
        if offsetGuide then size=size.." · Y "..cfg.verticalOffset end
        if plan and inactive and current.inactiveAlpha~=plan.config.inactiveAlpha then
            return size.." · "..plateText("other").." "..math.floor(cfg.inactiveAlpha*100+.5).."%"
        end
        return size
    end
    local function heading(label,cfg)
        local layout=plateText(cfg.plateLayout=="dragonflight" and "layoutOnly" or "legacyLayout")
        return label.."  ·  "..layout
    end
    if plan and work.single then
        draw(plan.config,"candidate")
        return "仅预览 · "..heading(plan.label,plan.config).." · "..dimensions(plan.config)
    end
    if plan then
        -- Align health bars on one baseline at a common scale. In the normal
        -- view, center the bars under their headings. At high zoom, slide
        -- each group only far enough to keep its outermost label in its half.
        draw(current,"current")
        local w,h,x,y=bounds(0,0)
        local nt,nf=self.nt,self.nf
        draw(plan.config,"candidate")
        local w2,h2,x2,y2=bounds(nt,nf)
        local left,right=math.min(x-w/2,x2-w2/2),math.max(x+w/2,x2+w2/2)
        local top,bottom=math.max(y+h/2,y2+h2/2),math.min(y-h/2,y2-h2/2)
        local column=self.panel:GetWidth()/2
        local room=self.panel:GetHeight()-100
        local span=2*math.max(-left,right)
        if self.large or work.actualSize then span=math.max(w,w2) end
        local scale=math.min(self.requested,(column-28)/math.max(1,span),room/math.max(1,top-bottom))
        local half=(column/2-14)/scale
        local function shift(center,width)
            return math.max(width/2-half-center,math.min(0,half-width/2-center))
        end
        -- The workspace canvas sits 6 units below the panel center. The
        -- comparison viewport runs from 68 below the top to 32 above the foot.
        local dy=-(top+bottom)/2-12/scale
        local gap=column/(2*scale)
        arrange(nt,nf,shift(x2,w2)+gap,dy,1)
        local endT,endF=self.nt,self.nf
        self.nt,self.nf=nt,nf
        arrange(0,0,shift(x,w)-gap,dy,1)
        self.nt,self.nf=endT,endF
        self.factor=scale
        self.canvas:SetScale(scale)
        self.canvas:SetAlpha(1)
        self:PlateColumns(work,heading(DFUI.L("当前生效"),current),heading(plan.label,plan.config),
            dimensions(current),dimensions(plan.config))
        return ""
    end
    local draft=work.draft
    local cfg=draft and draft.config or current
    local caption=draw(cfg)
    local friendly=mode==2 or mode==5
    local visible=friendly and cfg.showFriendly or cfg.showHostile
    -- Legacy scene IDs may have survived manual edits. Verify once per applied state.
    if self.plateSourceState~=active then
        local c=DFUI_PlatesCharacter
        local id=c.selectedScene or c.defaultScene
        local check=id and host:ScenePreview(id)
        self.plateSourceState=active
        self.plateSource=check and not check.rows[1] and id or nil
    end
    local source=self.plateSource and plateText(self.plateSource) or "自定义"
    return (draft and "未应用 · " or "当前生效 · "..source.." · ")..dimensions(cfg)
        ..((visible=="hide" or string.find(caption or "",plateText("hidden"),1,true)) and " · 已隐藏，仅示例" or "")
end
function P:Plate(mode,actor,style)
    local lib=DFUI_Libs.libnameplate
    if not actor then
        self.classicGeometry=nil
        if not self.static and lib:Mode()=="external" then
            return plateText("external")
        end
        if self.hoverScene then return renderScene(self,self.hoverScene) end
        if mode>=8 then return renderScene(self,DFUI.PlateSettings.sceneOrder[mode-7]) end
        style=self.styleOverride or not self.static and DFUI.Plates.active and DFUI.Plates.active.config
    end
    local d=profile().Nameplates
    local full=style
    local kind=plateKinds[mode]
    local friendly=mode==2 or mode==5
    local scene=not actor and self.pageKind=="Plate" and not DFUI.gui.Settings.detail and
        tile(0,0,1,1,root.."character\\doll-scene-nightelf.tga","BACKGROUND")
    local filter=style and plateFilters[self.editKey]
    local hp=actor and actor.hp or filter and 100 or plateHP[mode]
    sampleHealth.value=hp*50
    local selected=actor and actor.target or not actor and mode~=3 and not filter
    local w=style and style.width or 120
    local h=style and style.healthHeight or 10
    local state=plateText(full and "full" or "basic")
    if (d.renderMode=="full")~=(not not full) then state=state.."  ·  "..plateText("reload") end
    if not d.enabled then state=state.."  ·  "..plateText("disabled") end
    local caption=state.."  ·  "..w.." × "..h
    if not full and self.editKey=="matchScale" then caption=caption..(d.matchScale and "  ·  "..plateText("scaled") or "  ·  "..plateText("independent")) end
    local color,cast=d.classColor,d.castbar
    local font,fontSize,flags,levelSize,guildSize=nil,13,"OUTLINE",13,13
    if full then
        color=d.classColor and ((friendly and style.friendlyClassColor) or (not friendly and style.enemyClassColor))
        cast=style.castbar and (selected or not style.castTargetOnly) and (not actor or actor.spell)
        if (friendly and not FRIENDNAMEPLATES_ON) or (not friendly and not NAMEPLATES_ON) then caption=caption.."  ·  "..plateText("hidden") end
        if selected and style.targetZoom then
            local zoom=1+style.zoomBonus
            w,h=w*zoom,h*zoom*.9
        elseif not selected and not actor and not self.compareSide then self.canvas:SetAlpha(style.inactiveAlpha) end
        font,fontSize,flags,levelSize,guildSize=DFUI.PlateSettings:TextStyle(style)
    end
    local c=mode<=3 and color and sampleClass(actor)
    local scale=d.matchScale and UIParent:GetScale() or 1
    if style and lib:FriendlyNameOnly({kind=kind,target=selected},style,sampleHealth.value,5000) then
        local s=style.raidSize
        local name=text(actor and actor.name or plateNames[mode],-w/2,fontSize/2+1,w,fontSize+2,fontSize,font,nil,flags)
        local ally=style.friendlyNameClass and d.classColor and sampleClass(actor)
        if ally then name:SetTextColor(ally.r,ally.g,ally.b) end
        local right=string.find(style.raidAnchor,"RIGHT")
        local side=math.min(w,name:GetStringWidth())/2+3
        if not actor or actor.raid then
            tile((right and side or -side-s)+style.raidX,s/2+style.raidY,s,s,DFUI.PlateSettings.media.."raidicons","OVERLAY")
                :SetTexCoord(0,.25,0,.25)
        end
        fit(w+2*s,fontSize+4,scale*(self.large and 2 or 1))
        return state.."  ·  "..plateText("friendlyNameOnly").."  ·  "..plateText(style.clickThrough and "through" or style.nameOnlyThrough and "namesThrough" or "click")
    end
    if style and style.plateLayout=="dragonflight" then
        local visible=lib:HealthVisible({kind=kind,target=selected},{},style,sampleHealth.value,5000)
        local g=classicSample(lib,style,mode,selected,visible,scale,actor)
        if not actor or selected then self.classicGeometry=g end
        if scene then
            local sw,sh,sx,sy=bounds(1,0)
            place(scene,sx-sw/2-10,sy+sh/2+10,sw+20,sh+20)
            scene:SetVertexColor(.28,.31,.39)
        end
        fit(g.width,g.hitH,scale*(self.large and 2 or 1))
        -- A live layout can keep legacy dimensions, borders and aura placement.
        -- Only the scene picker names a preset. Here we show the current profile.
        return plateText("original").."  ·  "..caption..(visible and "" or "  ·  "..plateText("name"))
    end
    if self.large then scale=scale*2 end
    fit(w+64,h+40,scale)
    local size=style and lib:EdgeWidth(self.panel,style) or 1
    local base,edge,alpha
    local visible=true
    if style then
        visible=lib:HealthVisible({kind=kind,target=selected},{totemName=actor and actor.totem},style,sampleHealth.value,5000)
        if not visible then caption=caption.."  ·  "..plateText("name") end
        base,edge,alpha=lib:PlateColors(kind,selected,style)
        if selected and style.targetGlow then
            local gw,gh=style.width+60,style.healthHeight+30
            local glow=style.glowColor
            tile(-gw/2,(gh-h)/2,gw,gh,DFUI.PlateSettings.media.."dot","BORDER")
                :SetVertexColor(glow[1],glow[2],glow[3],style.glowColorAlpha)
        end
    else
        local v=selected and .9 or .2
        box(-w/2-size,size,w+size*2,h+size*2,v,v*.78,.2,1,"BORDER")
    end
    if visible then
        local background=box(-w/2,0,w,h,.04,.045,.055,1,"ARTWORK")
        if style then
            local rgb=style.backgroundColor
            background:SetVertexColor(rgb[1],rgb[2],rgb[3],style.backgroundColorAlpha)
            plateBorder(lib,style,actor,background,size,edge,alpha)
        end
        local vertical=style and style.verticalHealth
        local fill=box(-w/2,vertical and -h*(1-hp/100) or 0,vertical and w or w*hp/100,vertical and h*hp/100 or h,
            c and c.r or (friendly and .2 or .85),c and c.g or (friendly and .7 or mode==6 and .8 or .15),c and c.b or .2,1,"OVERLAY")
        if style then
            fill:SetTexture(DFUI.PlateSettings:BarPath(style.healthTexture))
            if not c then fill:SetVertexColor(unpack(base)) end
        end
    end
    local offset=style and style.healthOffset or -4
    local nameTop=visible and fontSize+3-offset or (fontSize+3-h)/2
    local title=actor and actor.name or plateNames[mode]
    local nameWidth=math.max(w,(mode==5 and 5 or 4)*fontSize)
    local name=text(title,-nameWidth/2,nameTop,nameWidth,fontSize+3,fontSize,font,nil,flags)
    if style and style.combatName and not friendly then name:SetTextColor(unpack(Type.red))
    elseif style and mode==2 and style.friendlyNameClass and d.classColor then
        local class=sampleClass(actor)
        if class then name:SetTextColor(class.r,class.g,class.b) end
    end
    local upper,lower=math.max(size,fontSize-offset),size
    if not visible then upper=math.max(size,(fontSize-h)/2) lower=upper end
    if style and style.guildName and mode<=3 then
        -- The friendly example represents a guildmate, the hostile one another guild.
        local guild=text("<公会名称>",-w/2,-h-4,w,guildSize+2,guildSize,font,nil,flags)
        guild:SetTextColor(DFUI.PlateSettings:GuildColor(friendly))
        if friendly then caption=caption.."  ·  "..plateText("guild") end
        lower=lower+guildSize+4
    end
    if style and style.comboPoints and selected then
        for i=1,3 do box(w/2-5-(i-1)*(5+3*size),-h-3*size,5,5,1,.55,.1) end
        lower=math.max(lower,5+3*size)
    end
    local levelWidth=math.max(24,(mode==7 and 3 or 2)*levelSize)
    local level=text(plateLevels[mode]..(mode==7 and "+" or ""),-(visible and w/2+5 or nameWidth/2+3)-levelWidth,(-h+levelSize+3)/2,levelWidth,levelSize+3,levelSize,font,"RIGHT",flags)
    if full then sampleLevel(level,mode) end
    if visible and style and style.showHP then
        text(lib:HPText(sampleUnit,style),-w/2+2,(fontSize-h)/2,w-4,fontSize,DFUI.PlateSettings:HealthTextSize(fontSize),font,style.hpAlign)
    end
    if style and (self.inspector or actor and actor.raid or self.editKey and string.find(self.editKey,"raidicon")) then
        local anchor,s=style.raidAnchor,style.raidSize
        local x=string.find(anchor,"LEFT") and -w/2 or string.find(anchor,"RIGHT") and w/2-s or -s/2
        local y=string.find(anchor,"TOP") and 0 or string.find(anchor,"BOTTOM") and s-h or (s-h)/2
        upper=math.max(upper,y+style.raidY)
        lower=math.max(lower,s-y-style.raidY-h)
        tile(x+style.raidX,y+style.raidY,s,s,DFUI.PlateSettings.media.."raidicons","OVERLAY"):SetTexCoord(.75,1,.25,.5)
    end
    local bottom=-h-lower
    if style and (style.attackMarker or style.controlMarker) and mode==4 and (not actor or actor.victim) then
        sampleMarker(nameWidth/2+4,nameTop-fontSize/2,font,fontSize,actor and actor.victim=="other",style)
    end
    if cast and mode~=5 and mode~=6 then
        local ch=style and style.castHeight or 12
        local important=style and style.importantCasts and (actor and actor.major or not actor and mode==4)
        if important then ch=math.max(ch,12) end
        local cy=-h-math.max(lower,size*3)
        box(-w/2,cy,w,ch,0,0,0,.85,"BORDER")
        local channel=mode==3 or actor and actor.channel
        local r,g,b=DFUI_Libs.libcast:BarColor(channel,full)
        local progressValue,timeLeft=sampleCast(channel)
        local progress=box(-w/2,cy,w*progressValue,ch,r,g,b)
        if full then
            local side=ch-cy
            progress:SetTexture(DFUI.PlateSettings:BarPath(style.healthTexture))
            progress:SetVertexColor(r,g,b,1)
            DFUI.ItemArt.Icon(tile(w/2+3*size,0,side,side,actor and actor.art or important and healArt or icon(1)))
            local timeWidth=math.max(fontSize*1.8,DFUI.MeasureWidth(timeLeft,font,fontSize,"OUTLINE"))+3
            text(timeLeft,-w/2-timeWidth-4,cy+(fontSize+2-ch)/2,timeWidth,fontSize+2,fontSize,font,"RIGHT")
        else DFUI.ItemArt.Icon(tile(-w/2-ch-2,cy,ch,ch,icon(1))) end
        if not full or important or style.castSpellName then
            local fs=full and fontSize or Type.secondary
            local height=math.max(ch,fs+2)
            text(actor and actor.spell or important and "治疗术" or channel and "奥术飞弹" or mode==7 and "熔岩冲击" or mode==4 and "火球术" or "寒冰箭",-w/2,cy+(height-ch)/2,w,height,fs,font)
        end
        bottom=cy-ch
    end
    if style and style.showDebuffs and (not actor or actor.effects) then
        local s=style.debuffSize
        local spacing=style.debuffSpacing or 1
        local per=math.max(1,math.floor((w+spacing)/(s+spacing)))
        local below=style.debuffPosition~="TOP"
        local gap=style.debuffOffset
        local effects,count,ranks=nil,4,nil
        if actor or style.prioritizeDebuffs then effects,count,ranks=combatSample(lib,style,selected,per,actor) end
        for i=0,count-1 do
            local x=-w/2+math.mod(i,per)*(s+spacing)
            local delta=math.floor(i/per)*(s+1)+gap
            local y=below and bottom-delta or upper+s+delta
            if ranks and ranks[i+1]<=2 then box(x-1,y+1,s+2,s+2,1,.78,.18,1,"BORDER") end
            tile(x,y,s,s,effects and effects[i+1].texture or icon(i+1)):SetTexCoord(.07,.93,.07,.93)
            local stacked=not effects and i==0 and style.debuffStacks
            local _,cs=DFUI.DebuffSizes(s,style.timerSize,fontSize,stacked and style.debuffTimers)
            if stacked and cs>=5 then
                plainText("3",x,y,s,cs,cs,font,"RIGHT",flags)
            end
            if style.debuffTimers then
                local timer=plainText("",x,y,s,s,style.timerSize)
                lib:Timer(timer,effects and effects[i+1].record.duration or 2+i*4,style,s,nil,stacked and fontSize or 0)
                if stacked and timer.dfSize then
                    place(timer,x,y-s+timer.dfSize,s,timer.dfSize)
                end
            end
        end
    end
    if scene then plateGroup(scene,mode,lib,style) end
    return caption
end

return P
end

local shared=createSamples()
DFUI.gui.Samples=shared
function shared:NewComposition(host)
    local v=createSamples()
    v.static=true
    v.units,v.bars=self.units,self.bars
    v.nt,v.nf,v.ns,v.signalCount,v.mapZoom=0,0,0,0,0
    v.panel=host
    v.canvas=CreateFrame("Frame",nil,host)
    v.labels=CreateFrame("Frame",nil,v.canvas)
    v.labels:SetAllPoints(v.canvas)
    v.Hit=function() end
    self.AttachPages(v)
    return v
end
