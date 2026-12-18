-- Reusable drawing regions. No unit events, action buttons or live cast bindings.
local P={textures={},texts={},spirals={}}
local Type=DFUI.Typography
DFUI.gui.Samples=P
local root="Interface\\AddOns\\Dragonflight\\media\\tex\\"
local white="Interface\\Buttons\\WHITE8X8"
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
local function tile(x,y,w,h,path,layer)
    P.nt=P.nt+1
    local t=P.textures[P.nt]
    if not t then
        t=P.canvas:CreateTexture(nil,"ARTWORK")
        P.textures[P.nt]=t
    end
    t:SetAlpha(1)
    t:SetBlendMode("BLEND")
    t:SetDrawLayer(layer or "ARTWORK")
    t:SetTexture(path or white)
    t:SetVertexColor(1,1,1,1)
    t:SetTexCoord(0,1,0,1)
    place(t,x,y,w,h)
    t:Show()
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
local function text(s,x,y,w,h,size,font,align,flags,raw)
    P.nf=P.nf+1
    local f=P.texts[P.nf]
    if not f then
        f=P.labels:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        P.texts[P.nf]=f
    end
    -- A pooled timer may previously have been a name, and vice versa.
    f.dfSize,f.dfFont=nil,nil
    if raw then f:SetShadowOffset(0,0) else Type.Shadow(f) end
    f:SetFont(font or Type.face,size,flags or "OUTLINE")
    f:SetAlpha(1)
    f:SetJustifyH(align or "CENTER")
    f:SetTextColor(1,1,1)
    place(f,x,y,w,h)
    f:SetText(DFUI.TruncateToWidth(s,w,f))
    f:Show()
    return f
end
-- Live bars, cooldowns and unit timers are created without a FontObject template.
local function plainText(s,x,y,w,h,size,font,align,flags)
    return text(s,x,y,w,h,size,font,align,flags,true)
end
local function fit(w,h,scale)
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

function P:FitContent()
    local w,h,x,y=bounds(0,0)
    if w<=0 or h<=0 then return end
    local zoom=P.large and P.kind~="Plate" and 2 or 1
    fit(w,h,self.requested*zoom)
    arrange(0,0,-x,-y,1)
end

local function tint(t,rgb,dark)
    local v=1-dark
    t:SetVertexColor(rgb[1]*v,rgb[2]*v,rgb[3]*v)
end
local function bound(v,a,b) return math.max(a,math.min(b,v)) end
P.draw={tile=tile,box=box,text=text,tint=tint,root=root}

local classes={"WARRIOR","MAGE","PRIEST","ROGUE","DRUID","SHAMAN","PALADIN","HUNTER","WARLOCK"}
local names={"铁卫","霜语","晨曦","青禾","逐风","长夜","苍岚","暮雪","远山","星辰",
    "暗影","燎原","冰河","流萤","雾月","风歌","暖阳","白露","寒星","烁金",
    "冬青","疾风","雪落","观海","千叶","红枫","月白","洛川","星尘","黑石",
    "轻羽","霜狼","清泉","云游","余烬","碎星","听雨","追光","皓月","秋水"}
function P:Raid(mode)
    local card=DFUI.gui.Settings.raidCard
    local draft=card and card.profile==DFUI.tempDB.Raid and card.draft
    local d=draft or DFUI.tempDB.Raid
    local fighting=not self.docked or not self.raidCalm
    local n=mode==1 and 1 or (mode==2 and 5 or 40)
    local raid=DFUI.Raid
    local p=raid:Plan(d,raid:SampleGroups(n,d.partyMode and d.pets),d.compact,d.headers)
    local w,h,hp=p.w,p.h,p.hp
    local watch=raid:CompileRules(d,p.aura)
    local inset=watch and p.aura.inset or 2
    local editing=self.editKey and string.find(self.editKey,"^track")
    local hint=""
    if editing or d.tracking then
        hint=(not d.tracking and "光环已关闭" or h<32 and "光环需高度 ≥ 32" or
            watch and "光环位置示例" or "尚未填写光环").." · "..d.trackSize.."  ·  "
    end
    if self.editKey=="rangeAlpha" then hint="超出 40 码时的不透明度 "..d.rangeAlpha.."%  ·  "
    elseif self.editKey=="healDisplay" then hint="治疗预读 · "..(DFUI.gui.Settings:DisplayValue("Raid","healDisplay",d.healDisplay) or d.healDisplay).."  ·  "
    elseif self.editKey=="smartCenter" then hint=d.smartCenter and "按满团居中  ·  " or "按锚点排列  ·  "
    elseif self.editKey=="powerSide" or self.editKey=="powerSize" then
        hint=(p.power and "资源条" or "资源条已隐藏 · ")..d.powerSide.." "..d.powerSize.."  ·  "
    end
    fit(p.width,p.height,d.scale)
    if d.smartCenter and (p.dx>0 or p.dy>0) then
        box(-p.width/2,p.height/2,p.width,p.height,.35,.54,.69,.12,"BACKGROUND")
    end
    for _,t in pairs(p.titles) do
        local title=text(t.text,t.x-p.width/2,p.height/2-t.y,t.w,t.h,d.compact and 10 or Type.dense)
        title:SetTextColor(unpack(Type.gold))
    end
    for i,cell in ipairs(p.cells) do
        local j=cell.slot
        local x,y=cell.x-p.width/2,p.height/2-cell.y
        local firstTexture,firstFont=self.nt+1,self.nf+1
        local class=classes[math.mod(i-1,9)+1]
        local c=DFUI:GetClassColor(class) or {r=.29,g=.58,b=.81}
        local flag=fighting and (i==15 and "离线" or i==32 and "死亡") or nil
        local active=fighting and not flag
        local pct=flag and 0 or active and (.51+math.mod((i-1)*17,50)/100) or 1
        local fx,fy=x+p.hx,y-p.hy
        local fw,fh=p.hw,hp
        if d.vertical then fh=hp*pct else fw=fw*pct end
        if i==1 then box(x,y,w,h,1,.86,.22,1,"BACKGROUND")
        else box(x,y,w,h,.06,.07,.08,1,"BACKGROUND") end
        box(x+1,y-1,w-2,h-2,.07,.08,.11,1,"BORDER")
        if not flag then box(fx,fy-hp+fh,fw,fh,c.r*.79,c.g*.79,c.b*.79) end
        if p.power and not flag then
            local ratio=active and (.41+math.mod(i*13,60)/100) or 1
            local mh=p.mpVertical and p.mh*ratio or p.mh
            local power=DFUI.powerColors and DFUI.powerColors[class=="WARRIOR" and 1 or class=="ROGUE" and 3 or 0]
            local bar=box(x+p.mx,y-p.my-p.mh+mh,p.mpVertical and p.mw or p.mw*ratio,mh,.1,.38,.9)
            if power then bar:SetVertexColor(power[1],power[2],power[3],1) end
        end
        if active and d.prediction and DFUI.tempDB.HealPredict.enabled and j<=2 and pct<=.82 then
            local db=DFUI.tempDB.HealPredict
            local rgb=db.predictColor
            if d.healDisplay~="仅数字" then
                if d.vertical then box(fx,fy-hp+fh+hp*.18,fw,hp*.18,rgb[1],rgb[2],rgb[3],db.predictAlpha)
                else box(fx+fw,fy,p.hw*.18,hp,rgb[1],rgb[2],rgb[3],db.predictAlpha) end
            end
            if d.healDisplay~="仅条" then text("+540",x+1,y-h+11,w-3,11,9,nil,"RIGHT"):SetTextColor(.45,1,.48) end
        end
        if active and d.combat and j==2 then
            box(x+1,y-1,w-2,1,1,.22,.12) box(x+1,y-h+2,w-2,1,1,.22,.12)
            box(x+1,y-1,1,h-2,1,.22,.12) box(x+w-2,y-1,1,h-2,1,.22,.12)
        end
        if active and d.aggro and j==1 then box(x+w-6,y-1,5,5,1,.1,.08) end
        if active and d.lowMana>0 and j==3 then box(x+2,y-h+5,10,3,.22,.62,1) end
        local name=cell.group==9 and cell.member.name or names[i]
        if active and pct*100<d.deficit then name="-"..math.floor(3000*(1-pct)+.5) end
        local line=math.min(h,p.font+3)
        local member=text("",x+inset,y-(h-line)/2,w-2*inset,line,p.font)
        Type.RaidName(member,name,flag,w-2*inset)
        local dispel=active and d.dispel and (j==1 or j==3)
        if dispel then box(x+1,y-2,5,8,1,0,1) end
        if active and d.buffs and (j==1 or j==4) then tile(x+(dispel and 7 or 2),y-1,7,7,icon(4)) end
        if active and d.feedback and j==1 and hp>=20 then text("+86",x,y-1,w,9,8):SetTextColor(.3,1,.25) end
        if cell==p.cells[1] and p.aura then
            for i=1,8 do
                if (watch and watch.slots[i]~=nil) or (not watch and editing) then
                    local dx,dy,size=raid:WatchPoint(p.aura,i)
                    local rgb=d["trackTint"..i]
                    box(x+dx,y-dy,size,size,rgb[1],rgb[2],rgb[3])
                end
            end
        end
        if not flag and ((self.editKey=="rangeAlpha" and i==5) or (active and self.docked and (i==5 or i==23))) then
            for i=firstTexture,self.nt do self.textures[i]:SetAlpha(d.rangeAlpha/100) end
            for i=firstFont,self.nf do self.texts[i]:SetAlpha(d.rangeAlpha/100) end
        end
    end
    return (draft and "预设未应用  ·  " or "")..hint..w.." × "..h.."  ·  "..(p.across and "每行 " or "每列 ")..p.rows.." 人  ·  "..(d.compact and "紧凑" or d.vertical and "纵向血条" or "横向血条")
end

function P:Cast(mode)
    local d=DFUI.tempDB.Cast
    local target=mode==4
    local w,h=target and 126 or d.barWidth,target and 14 or d.barHeight
    local x=-w/2
    local media=root.."castbar\\"
    local reverse=mode==2
    local stopped=mode==3
    local direction=target and "left" or d.setFillDirection
    local font=DFUI.env.GetFontPath(d.castFont)
    local size=target and 11 or d.fontSize
    fit(w+math.max(44,2*h+16),math.max(h+15,target and 0 or 2*math.abs(d.fontY)+size+3,d.showShadow and 3*h+8 or 0),self.large and 2 or 1)
    if d.showShadow and not target then tile(x,-h/2+5,w,h+9,media.."CastingBarFrameDropShadow.blp","BACKGROUND") end
    if target then box(x,h/2,w,h,.08,.08,.08,1,"BACKGROUND")
    else tint(tile(x,h/2,w,h,media.."CastingBarBackground.blp","BACKGROUND"),d.castColor,d.castDarkMode) end
    local fill=tile(x,h/2,w,h,not target and media.."CastingBarStandard3.tga" or nil,"BORDER")
    if stopped then fill:SetVertexColor(.94,.16,.12)
    elseif target then fill:SetVertexColor(.83,.48,.09)
    else fill:SetVertexColor(1,.82,0) end
    if not target then tint(tile(x,h/2,w,h,media.."CastingBarFrame.blp"),d.castColor,d.castDarkMode) end
    if target then tile(x-h-1,h/2,h,h,icon(1))
    elseif d.showIcon then tile(x-20,8,16,16,icon(reverse and 6 or 1)) end
    local spark,second
    if not stopped and not target then
        spark=sparkTile(x,h/2,25,h+15)
        if direction=="center" then second=sparkTile(x,h/2,25,h+15) end
    end
    local time
    local title=stopped and "已中断" or (reverse and "奥术飞弹" or "寒冰箭")
    if target then text(title,x+1,7,w-2,14,Type.secondary)
    else
        time=plainText("3.0",x,0,w,size+3,size,font,"RIGHT")
        local _,reserve,right,start,stop=DFUI.CastTextBounds(d,time,"3.0")
        local y=d.fontY+(size+3)/2
        place(time,x+right-reserve,y,reserve,size+3)
        if not d.showTime then time:Hide() end
        if d.showSpell then plainText(title,x+start,y,stop-start,size+3,size,font,d.textAlign) end
    end
    local elapsed,acc=0,0
    local function tick(dt)
        elapsed=math.mod(elapsed+dt,3)
        local f=stopped and .64 or elapsed/3
        if reverse then f=1-f end
        local left=direction=="center" and (1-f)/2 or direction=="right" and 1-f or 0
        place(fill,x+left*w,h/2,w*f,h)
        fill:SetTexCoord(left,left+f,0,1)
        if spark then place(spark,x+(direction=="right" and left or left+f)*w-12.5,(h+15)/2,25,h+15) end
        if second then place(second,x+left*w-12.5,(h+15)/2,25,h+15) end
        if time then time:SetText(string.format("%.1f",stopped and 1.1 or 3-elapsed)) end
    end
    tick(.03)
    if not stopped then
        self.canvas:SetScript("OnUpdate",function()
            acc=acc+arg1
            if acc>=.035 then tick(acc) acc=0 end
        end)
    end
    return w.." × "..h..(target and (DFUI.tempDB.TargetCast.showBar and "  ·  目标施法" or "  ·  目标施法已关闭") or "  ·  模拟 3 秒施法")
end

local media=root.."unitframes\\"
local function swipe(texture,seconds)
    if not CooldownFrame_SetTimer then return end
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
local function auraIcons(a,prefix)
    if not a.enabled then return 0 end
    local buff=prefix=="buffBar"
    local pos=buff and prefix or prefix.."Aura"
    local size=a[pos.."Size"]
    local gap=a[pos.."Spacing"]
    local per=buff and a.buffBarPerRow or a[prefix.."AurasPerRow"]
    local right=not buff and a[prefix.."GrowRight"]
    local target=prefix=="target"
    local x,y=0,0
    if not buff then
        -- Growth changes column direction, not the anchor of the first icon.
        x=(target and 128-size or (prefix=="player" and -128 or -64))+a[pos.."X"]
        y=(prefix=="player" or target) and 43+a[pos.."Y"] or -18+a[pos.."Y"]
    end
    local count=0
    local fontSize=a[prefix.."TimerFontSize"]
    local outside=buff and not a.buffBarTimerInside
    local stepY=size+gap+(outside and fontSize+2 or 0)
    for group,kind in ipairs({"Buff","Debuff","Weapon"}) do
        if (buff or group<3) and a[prefix..(buff and "Show" or "")..kind.."s"] then
            local total=group==3 and 2 or ((buff or group==1) and 6 or 3)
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
                if group==2 and a[prefix.."ShowSpiral"] then swipe(art,seconds) end
                if buff or a[prefix.."Show"..kind.."Timer"] then
                    local style=a[prefix.."TimerStyle"]
                    local f=plainText("",dx,outside and dy-size or dy,size,outside and fontSize+2 or size,fontSize)
                    f:SetText(Type.AuraTime(seconds,style,not buff))
                    Type.AuraColor(f,style)
                end
                count=count+1
            end
            y=y-math.ceil(total/per)*stepY-(buff and a.buffBarFrameSpacing or 0)
        end
    end
    return count
end

local function portrait(x,y,size,unit)
    local t=tile(x,y,size,size,nil,"BORDER")
    local _,class=UnitClass("player")
    if unit~="pet" and DFUI.tempDB.Player.classPortrait and DFUI.PortraitCoords[class] then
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
    if color then f:SetTextColor(unpack(color)) end
    if pct and left>0 then
        place(pct,x,y,math.max(left-2,1),h)
        place(f,x+left,y,w-left,h)
        if color then pct:SetTextColor(unpack(color)) end
    elseif pct then f:SetJustifyH("CENTER") end
end

local function health(x,y,w,h,unit,d,fraction,overflow)
    local db=DFUI.tempDB
    local c={0,.9,.2}
    if d.classColor or (d.colorClass and unit~="pet" and unit~="focus") then
        local _,class=UnitClass("player")
        local rgb=DFUI:GetClassColor(class)
        if rgb then c={rgb.r,rgb.g,rgb.b} end
    elseif (unit=="tot" or unit=="target") and d.colorReaction then c={1,.15,.1} end
    local fill=tile(x,y,w*fraction,h,media.."healthDF2.tga","BORDER")
    fill:SetVertexColor(unpack(c))
    fill:SetTexCoord(0,fraction,0,1)
    local effect=P.editKey
    if effect=="enablePulse" or effect=="pulseColor" or effect=="enableCutout" or effect=="cutoutColor"
        or effect=="shieldSuppressCutout" then
        local pulse=d.enablePulse and tile(x,y,w*fraction,h,media.."healthDF2.tga","BORDER")
        local suppressed=effect=="shieldSuppressCutout" and db.Shield.shieldSuppressCutout
        local lost=d.enableCutout and not suppressed and tile(x+w*fraction,y,w*.16,h,media.."healthDF2.tga","BORDER")
        if pulse then pulse:SetVertexColor(unpack(d.pulseColor)) pulse:SetBlendMode("ADD") end
        if lost then lost:SetVertexColor(unpack(d.cutoutColor)) end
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
    if predict.enabled and key and predict[key] and not overflow then
        local length=math.min(P.mode==12 and .4 or .16,1+predict.predictOverheal/100-fraction)*w
        local color=predict.predictColor
        box(edge,y-h*.13,length,h*.7,color[1],color[2],color[3],predict.predictAlpha,"BORDER")
        edge=edge+length
    end
    local sh=db.Shield
    if unit~="player" or not sh.enabled or not sh.shieldShowBar or P.mode==12 then return end
    local width=math.min(x+w-edge,w*.096)
    if width>0 then
        local t=tile(edge,y-h*.13,width,h*.7,media.."shield-fill.blp","BORDER")
        local v=sh.shieldTint
        t:SetVertexColor(v[1],v[2],v[3],sh.shieldAlpha)
        if sh.shieldOverlay then
            local stripe=tile(edge,y-h*.13,width,h*.7,media.."shield-overlay.blp","BORDER")
            stripe:SetTexCoord(0,width/32,0,h*.7/32)
            stripe:SetAlpha(sh.shieldAlpha)
        end
    end
    if overflow and sh.shieldGlow then
        tile(x+w+sh.shieldGlowOffset,y,sh.shieldGlowWidth,h,media.."shield-overshield.blp"):SetAlpha(sh.shieldAlpha)
    end
end

local function mana(x,y,w,h,player)
    local texture=player and "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana-Status.tga" or "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp"
    local t=tile(x,y,w*.53,h,media..texture,"BORDER")
    t:SetTexCoord(0,.53,0,1)
    t:SetVertexColor(DFUI.env.GetPowerColor(0))
end

local function mini(prefix)
    local d=DFUI.tempDB.Mini
    local focus=prefix=="focus"
    local sizes=Type.mini
    local name=({pet="宠物",party="队友",tot="目标的目标",focus="焦点"})[prefix]
    local f=DFUI.tempDB.Focus
    local font=focus and Type.face or DFUI.env.GetFontPath(d.frameFont)
    local scale=focus and f.focusFrameScale or d[prefix.."FrameScale"]
    local key=({pet="Pet",party="Party",tot="Tot"})[prefix]
    local w=prefix=="tot" and 60 or 69
    local x=-19
    fit(128,64,scale)
    box(x,18,w,21,.04,.05,.08,1,"BACKGROUND")
    health(x,19,w,18,prefix,d,.66)
    mana(x,4,w,7,false)
    portrait(-57.5,25.75,35,prefix)
    tint(tile(-64,32,128,64,media.."pet.blp"),d.miniColor,d.miniDarkMode)
    local label=(focus and plainText or text)(name,-20,30,focus and 42 or 67,13,sizes.name,font,nil,"")
    local class=prefix=="party" and DFUI.Tweaks:On(8) and DFUI:GetClassColor("MAGE")
    if class then label:SetTextColor(class.r,class.g,class.b) else label:SetTextColor(unpack(Type.gold)) end
    if focus then
        plainText("60",22,30,17,12,sizes.level,font,nil,""):SetTextColor(unpack(Type.gold))
        plainText("66%",x,17,w,13,sizes.health,font)
        if f.focusShowDebuffs then
            local size=f.focusDebuffSize
            for i=1,4 do tile(x+(i-1)*(size+2),-13,size,size,icon(i+4)) end
        end
    elseif d.miniTextShow then
        local hide,max=d["no"..key.."Percent"],d["mini"..key.."TextMaxShow"]
        if prefix=="party" and not hide then plainText("66%",x,17,w,13,sizes.health,font)
        else barText(660,1000,hide,max,x+3,17,w-6,13,sizes.health,font) end
        if prefix~="party" then barText(53,100,hide,max,x+3,4,w-6,7,sizes.mana,font) end
    end
    local n=(prefix=="pet" or prefix=="party") and auraIcons(DFUI.tempDB.Auras,prefix) or 0
    return name.."  ·  缩放 "..string.format("%.0f%%",scale*100)..(n>0 and "  ·  "..n.." 个光环" or "")
end

function P:Unit(mode)
    local db=DFUI.tempDB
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
    if prefix=="buffBar" then
        if not a.enabled or a.buffBarMode=="Disabled" then return "独立增益栏已关闭" end
        if a.buffBarMode=="Default" then return "使用客户端默认增益栏" end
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
    local side=player and "" or "1"
    local bx,w=player and -28 or -101,player and 130 or 129
    fit(256,86,scale)
    -- The player background is already left-handed. The border alone uses
    -- PlayerFrameTexture's mirrored coordinates. Crop the transparent bottom.
    local bg=tile(x,y,256,86,media.."UI-TargetingFrameDF"..side.."-Background.blp","BACKGROUND")
    bg:SetTexCoord(0,1,0,86/128)
    portrait(player and -86 or 26,31,62,prefix)
    health(bx,14,w,30,prefix,d,overflow and 1 or mode==12 and .94 or .664,overflow)
    mana(bx,-10,w,12,player)
    local border=player and DFUI.PlayerBorderFile(d.eliteBorder) or "UI-TargetingFrameDF1.blp"
    local frame=tile(x,y,256,86,media..border)
    frame:SetTexCoord(player and 1 or 0,player and 0 or 1,0,86/128)
    tint(frame,d[prefix.."Color"],d[prefix.."DarkMode"])
    local nx=bx+(player and 3 or 26)
    if DFUI.Tweaks:On(8) then
        local _,class=UnitClass("player")
        local c=DFUI:GetClassColor(class)
        if c then box(nx-7,30,112,16,c.r,c.g,c.b,.48,"ARTWORK") end
    end
    text(player and "星辰" or "晨光",nx,31,97,18,d.nameSize,font,nil,""):SetTextColor(unpack(Type.gold))
    text("60",player and bx+102 or bx+3,31,23,18,d.levelSize,font,nil,""):SetTextColor(unpack(Type.gold))
    if d.textShow then
        local hr=overflow and 1 or mode==12 and .94 or .664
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
        barText(1590,3000,d.noPercent,d.textMaxShow,bx+5,-10,w-10,12,d.manaSize,font,mc,nil,not player)
    end
    if mode==9 or mode==10 then
        local combat=mode==9
        if combat and db.PVPIcon.enabled then
            local faction=UnitFactionGroup("player")=="Alliance" and "Alliance" or "Horde"
            local badge=tile(-105,-5,40,40,media.."UI-PVP-"..faction..".blp")
            if db.PVPIcon.pvpDark then badge:SetVertexColor(.1,.1,.1) end
        end
        if combat and d.energyTick then sparkTile(bx+58,-4,17,25) end
        if (combat and d.combatGlow) or (not combat and d.restingGlow) then
            local glow=tile(-92,35,200,76,media.."UI-Player-Status.blp")
            glow:SetTexCoord(0,200/256,0,76/128)
            glow:SetBlendMode("ADD")
            if combat then glow:SetVertexColor(1,0,0) else glow:SetVertexColor(unpack(d.restingColor)) end
            local speed=combat and d.glowSpeed or d.restingSpeed
            local alpha=combat and d.glowAlpha or d.restingAlpha
            local elapsed=0
            glow:SetAlpha(alpha*.5)
            self.canvas:SetScript("OnUpdate",function()
                elapsed=math.mod(elapsed+arg1*speed,1)
                glow:SetAlpha(alpha*(.5+.5*math.sin(elapsed*2*math.pi)))
            end)
        end
    end
    local n=auraIcons(a,prefix)
    local label=mode==12 and ("过量治疗上限 "..db.HealPredict.predictOverheal.."%") or mode==9 and "战斗" or mode==10 and (d.frameHide and "休息 · 满血时隐藏" or "休息") or overflow and "满血护盾" or (player and "玩家" or "目标")
    return label.."  ·  "..n.." 个光环  ·  缩放 "..string.format("%.0f%%",scale*100)
end

local function orbs()
    local d=DFUI.tempDB.Orbs
    local path=root.."orbs\\"
    local size=150*d.orbScale
    -- Keep an action bar reference so both offsets remain visible after fitting.
    box(-216,18,432,36,.11,.14,.18,1,"BACKGROUND")
    for i=1,12 do tile((i-7)*36+2,16,32,32,icon(i),"BACKGROUND") end
    if not d.showOrbs then return "血球与蓝球已隐藏" end
    for i,side in ipairs({"left","right"}) do
        local left=i==1
        local x=(left and -1 or 1)*(216+size/2-(45+d.orbXOffset)*d.orbScale)
        local y=(10+d.orbYOffset)*d.orbScale
        local pct=left and .22 or .53
        local function layer(file,s,dx,dy,level)
            local t=tile(x-s/2+dx,y+s/2+dy,s,s,path..file..".tga",level)
            t:SetAlpha(d.orbAlpha)
            return t
        end
        layer("orb_bg",size,0,0,"BORDER")
        local filling=tile(x-size/2,y+size*(pct-.5),size,size*pct,path.."orb_filling21.tga","BORDER")
        filling:SetTexCoord(0,1,1-pct,1)
        filling:SetAlpha(d.orbAlpha)
        if left then filling:SetVertexColor(.8,.1,.1) else filling:SetVertexColor(DFUI.env.GetPowerColor(0)) end
        layer("orb_innershadow",size,0,0)
        if d.showFrame then
            local key=left and "frameL" or "frameR"
            layer("orb_frame_"..side,size*d.frameScale,d[key.."X"]*d.orbScale,d[key.."Y"]*d.orbScale)
        end
        if d.showGloss then layer("orb_gloss",size,0,0) end
        if left and pct<d.lowHealthAlert then layer("orb_lowhp_glow",size*1.4,0,0) end
        if d.showText then
            local v=left and "1100" or "1590"
            if d.textFormat=="percent" then v=left and "22%" or "53%"
            elseif d.textFormat~="current" then v=v..(left and "/5000" or "/3000") end
            plainText(v,x-size/2,y+size/2,size,size,d.textSize*d.orbScale):SetAlpha(d.orbAlpha)
        end
    end
    return d.enabled and "血球与蓝球  ·  生命 22%  ·  法力 53%" or "血球与蓝球  ·  模块已关闭，示意布局"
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
    if d.showGryphoon then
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

function P:Bars(mode)
    local db=DFUI.tempDB
    local d=db.Bars
    local key=self.bars[mode]
    if key=="orbs" then return orbs() end
    if key=="combo" then
        local c=db.ComboPoints
        fit(170,30,c.scale)
        for i=1,5 do
            local path=root.."generic\\combo_"
            local x=(i-3)*35-15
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
    local font=DFUI.env.GetFontPath(d.hotkeyFont)
    fit(width+16,height+14,d[key.."Scale"])
    self.canvas:SetAlpha(d[key.."Alpha"])
    if mode==1 then decorations(d,width,height,media) end
    for i=1,grid.cols*grid.rows do
        local j=(mode==4 or mode==5) and 12-i or i-1
        local x=math.mod(j,grid.cols)*step-width/2
        local y=math.floor(j/grid.cols)*step-height/2+size
        tile(x,y,size,size,i==4 and not d.macroIcons and "Interface\\Icons\\INV_Misc_QuestionMark" or icon(i),"BORDER")
        tint(tile(x-2,y+2,size+4,size+4,media.."border.blp"),d.barsColor,d.barsDarkMode)
        if i==1 then
            tile(x,y,size,size,media.."uiactionbariconframehighlight.tga"):SetVertexColor(unpack(d.highlightColor))
        end
        if d.hotkeyShow then
            local h=10*d.hotkeyScale+2
            plainText(tostring(i),x+d.hotkeyX,y-size+h+d.hotkeyY,size,h,h-2,font):SetTextColor(unpack(d.hotkeyColour))
        end
        local cd=db.Cooldowns
        if (i==2 or i==6) and cd.enabled and cd.showText then
            local left=i==2 and 8 or 2
            local lib=DFUI_Libs.libnameplate
            local full=lib:SharedTimerStyle()
            if full then
                if full.blizzardText and full.totalThreshold<=10 then
                    lib:Timer(plainText("",x,y,size,size,full.blizzardSize),left,full,size,full.blizzardSize)
                end
            elseif cd.minDuration<=left then
                lib:OrdinaryTimer(plainText("",x,y,size,size,cd.fontSize),left,cd)
            end
        elseif i==3 and db.RangeIndicator.enabled then
            local r=db.RangeIndicator
            local v=r.indicatorDark and 0 or 1
            local indicator
            if r.indicatorSimple then
                indicator=plainText("●",x+size-14,y+3,14,14,12)
                indicator:SetTextColor(v,v*.2,v*.2)
            else
                indicator=tile(x,y,size,size,media.."indicator_.tga")
                indicator:SetVertexColor(v,0,0)
            end
            indicator:SetAlpha(r.indicatorAlpha)
            if r.indicatorFade and self.editKey=="indicatorFade" then
                local elapsed=0
                self.canvas:SetScript("OnUpdate",function()
                    elapsed=math.mod(elapsed+arg1,2)
                    indicator:SetAlpha(r.indicatorAlpha*bound(math.min(elapsed,1.2-elapsed)/.2,0,1))
                end)
            end
        elseif i==4 and d.macroShow then
            text("宏",x+d.macroX,y+d.macroY,size,9*d.macroScale+2,9*d.macroScale,font):SetTextColor(unpack(d.macroColour))
        elseif i==5 and d.reagentCount then text("5",x,y,size-2,12,10,font,"RIGHT") end
    end
    local state=mode>=2 and mode<=5 and not d[key.."Show"] and "  ·  当前隐藏" or ""
    return grid.cols.." 列 × "..grid.rows.." 行  ·  间距 "..spacing.."  ·  缩放 "..string.format("%.0f%%",d[key.."Scale"]*100)..state
end

-- Fixed absolute values, formatted by the same code as a real plate.
local sampleHealth={GetMinMaxValues=function() return 0,5000 end,GetValue=function(self) return self.value end}
local sampleUnit={health=sampleHealth}
local plateKinds={"ENEMY_PLAYER","FRIENDLY_PLAYER","ENEMY_PLAYER","ENEMY_NPC","FRIENDLY_NPC","NEUTRAL_NPC","ENEMY_NPC"}
local plateNames={"敌对玩家","友方玩家","敌对玩家","黑石斥候","暴风城卫兵","森林幼鹿","熔火巨人"}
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
local function sampleMarker(x,y,font,fs,other)
    local size=math.min(12,fs)
    local green=other and .5 or .9
    box(x,y+(other and 2 or 4),other and 8 or 4,other and 4 or 8,1,green,.22)
    text(DFUI.PlateSettings:Text(GetLocale(),other and "attackOther" or "attackMe"),x+10,y+size/2+1,5*size,size+2,size,font,"LEFT")
        :SetTextColor(1,green,.22)
end
local function sampleClass(actor)
    if actor then return DFUI:GetClassColor(actor.class) end
    return DFUI:GetClassColor("MAGE")
end
local function plateBorder(lib,c,actor,background,size,edge,alpha)
    if size<=0 then return end
    local outline
    if actor then
        P.actorOutlines=P.actorOutlines or {}
        outline=P.actorOutlines[actor] or CreateFrame("Frame",nil,P.canvas)
        P.actorOutlines[actor]=outline
        outline:SetAlpha(actor.target and 1 or c.inactiveAlpha)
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
        local class=mode<=3 and DFUI.tempDB.Nameplates.classColor and sampleClass(actor)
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
    name:SetText(lib:PlateName(actor and actor.name or mode==4 and "血色牧师" or plateNames[mode],name,c,c.width))
    local ally=mode==2 and not selected and c.friendlyNameClass and DFUI.tempDB.Nameplates.classColor and sampleClass(actor)
    if ally then name:SetTextColor(ally.r,ally.g,ally.b) end
    if not selected and c.combatName and mode~=2 and mode~=5 then name:SetTextColor(1,.4,.2) end
    text(plateLevels[mode]..(mode==7 and "+" or ""),g.sideX,g.levelY+(ls+2)/2,ls*4,ls+2,ls,font,"LEFT",flags)
        :SetTextColor(1,.82,0)
    if guild then text("<星辰>",-w/2,g.guildTop,w,gs+2,gs,font,nil,flags) end
    if c.attackMarker and mode==4 and (not actor or actor.victim) then
        sampleMarker(math.max(g.sideX+ls*2+5,raid and g.raidCX+g.mark/2+4 or 0),g.levelY,font,fs,actor and actor.victim=="other")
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
        local progress=tile(-w/2,cy,w*(channel and .35 or .65),g.castH,DFUI.PlateSettings:BarPath(c.healthTexture))
        progress:SetVertexColor(r,green,b,1)
        local art=actor and actor.art or important and "Interface\\Icons\\Spell_Holy_Heal02" or icon(channel and 6 or 9)
        DFUI.ItemArt.Icon(tile(-w/2-g.icon/2,cy+(g.icon-g.castH)/2,g.icon,g.icon,art,"OVERLAY"))
        local size=g.castFont
        local y=cy+(size+2-g.castH)/2
        text(channel and "2.3" or "1.6",g.sideX,y,4*size,size+2,size,font,"LEFT")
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
    if selected and DFUI.Assist:IsEnabled("uiTargetArrow") then
        tile(-25,g.highest+65,50,60,DFUI.Assist.TargetArrowTexture(),"OVERLAY")
    end
    return g
end
-- Fixed actors only. No live unit, target, cast or aura lookups in a scene.
local healArt="Interface\\Icons\\Spell_Holy_Heal02"
local channelArt="Interface\\Icons\\Spell_Shadow_SiphonMana"
local plateScenes={
    dragonflight={
        {mode=4,name="血色牧师",hp=64,target=true,raid=true,spell="治疗术",art=healArt,major=true,effects="both"},
        {mode=4,name="血色牧师",hp=47,channel=true,spell="精神鞭笞",art=channelArt,effects="mine"},
    },
    sceneTank={
        {mode=4,name="血色守卫",hp=83,victim="me",effects="mine"},
        {mode=4,name="血色牧师",hp=64,target=true,raid=true,spell="治疗术",art=healArt,major=true,effects="both"},
        {mode=4,name="血色暗法师",hp=47,victim="other",channel=true,spell="精神鞭笞",art=channelArt},
    },
    sceneDamage={
        {mode=4,name="血色守卫",hp=83,effects="mine"},
        {mode=4,name="血色暗法师",hp=47,target=true,raid=true,effects="both"},
        {mode=4,name="血色牧师",hp=64,spell="治疗术",art=healArt,major=true,effects="mine"},
    },
    sceneHeal={
        {mode=2,name="铁卫·山岚",hp=100,class="WARRIOR",raid=true},
        {mode=2,name="晨曦",hp=43,class="PRIEST",effects="mine"},
        {mode=2,name="暮影",hp=100,class="WARLOCK",target=true},
        {mode=2,name="松风",hp=100,class="DRUID"},
    },
    scenePvP={
        {mode=1,name="铁砧",hp=83,class="WARRIOR",target=true,effects="both"},
        {mode=2,name="白昼",hp=64,class="PRIEST"},
        {mode=1,name="夜鸦",hp=47,spell="恐惧术",art="Interface\\Icons\\Spell_Shadow_Possession",major=true},
        {mode=4,name="根基图腾",hp=100,totem=true},
    },
}
local function plateText(key) return DFUI.PlateSettings:SceneText(key) end
local function sceneCaption(scene,style,draft)
    local db=DFUI.tempDB.Nameplates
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
        hint=not style.attackMarker and t("markerOff") or SUPERWOW_VERSION and (t("attackMe").." / ? / "..t("attackOther")) or t("markerDemo")
    elseif scene=="scenePvP" and not db.classColor then hint=t("colorsOff")
    elseif not style.castbar or style.castTargetOnly then hint=t(style.castbar and "onlyCast" or "castOff")
    elseif not style.showDebuffs then hint=t("debuffOff")
    elseif not draft then hint=t("applyVia")
    else hint=style.width.." × "..style.healthHeight end
    local kept=draft and not draft.compare and DFUI.PlateSettings:Retained(draft)
    return t(scene).." · "..status.." · "..hint..(kept and " · "..kept or "")
end
local function renderScene(self,scene)
    local host=DFUI.Plates
    local draft=self.classicPlan
    if draft and not host:SceneCurrent(draft) then
        if host.cancelScene then host.cancelScene() end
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
function P:Plate(mode,actor,style)
    local lib=DFUI_Libs.libnameplate
    if not actor then
        self.classicGeometry=nil
        if lib:Mode()=="external" then
            if DFUI.Plates.cancelScene then DFUI.Plates.cancelScene() end
            return plateText("external")
        end
        if mode>=8 then return renderScene(self,DFUI.PlateSettings.sceneOrder[mode-7]) end
        style=DFUI.Plates.active and DFUI.Plates.active.config
    end
    local d=DFUI.tempDB.Nameplates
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
        elseif not selected and not actor then self.canvas:SetAlpha(style.inactiveAlpha) end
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
    if style and style.combatName and not friendly then name:SetTextColor(1,.4,.2)
    elseif style and mode==2 and style.friendlyNameClass and d.classColor then
        local class=sampleClass(actor)
        if class then name:SetTextColor(class.r,class.g,class.b) end
    end
    local upper,lower=math.max(size,fontSize-offset),size
    if not visible then upper=math.max(size,(fontSize-h)/2) lower=upper end
    if style and style.guildName and mode<=3 then
        -- The friendly example represents a guildmate, the hostile one another guild.
        local guild=text("<星辰>",-w/2,-h-4,w,guildSize+2,guildSize,font,nil,flags)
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
    local difficulty=full and GetDifficultyColor and GetDifficultyColor(plateLevels[mode])
    if difficulty then
        level:SetTextColor(DFUI.PlateSettings:LevelColor(difficulty.r,difficulty.g,difficulty.b))
    end
    if visible and style and style.showHP then
        text(lib:HPText(sampleUnit,style),-w/2+2,(fontSize-h)/2,w-4,fontSize,DFUI.PlateSettings:HealthTextSize(fontSize),font,style.hpAlign)
    end
    if style and (actor and actor.raid or self.editKey and string.find(self.editKey,"raidicon")) then
        local anchor,s=style.raidAnchor,style.raidSize
        local x=string.find(anchor,"LEFT") and -w/2 or string.find(anchor,"RIGHT") and w/2-s or -s/2
        local y=string.find(anchor,"TOP") and 0 or string.find(anchor,"BOTTOM") and s-h or (s-h)/2
        upper=math.max(upper,y+style.raidY)
        lower=math.max(lower,s-y-style.raidY-h)
        tile(x+style.raidX,y+style.raidY,s,s,DFUI.PlateSettings.media.."raidicons","OVERLAY"):SetTexCoord(.75,1,.25,.5)
    end
    local bottom=-h-lower
    if style and style.attackMarker and mode==4 and (not actor or actor.victim) then
        sampleMarker(nameWidth/2+4,nameTop-fontSize/2,font,fontSize,actor and actor.victim=="other")
    end
    if cast and mode~=5 and mode~=6 then
        local ch=style and style.castHeight or 12
        local important=style and style.importantCasts and (actor and actor.major or not actor and mode==4)
        if important then ch=math.max(ch,12) end
        local cy=-h-math.max(lower,size*3)
        box(-w/2,cy,w,ch,0,0,0,.85,"BORDER")
        local channel=mode==3 or actor and actor.channel
        local r,g,b=DFUI_Libs.libcast:BarColor(channel,full)
        local progress=box(-w/2,cy,w*.65,ch,r,g,b)
        if full then
            local side=ch-cy
            progress:SetTexture(DFUI.PlateSettings:BarPath(style.healthTexture))
            progress:SetVertexColor(r,g,b,1)
            DFUI.ItemArt.Icon(tile(w/2+3*size,0,side,side,actor and actor.art or important and healArt or icon(1)))
            text("1.2",-w/2-fontSize*3-4,cy+(fontSize+2-ch)/2,fontSize*3,fontSize+2,fontSize,font,"RIGHT")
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
        local per=math.max(1,math.floor((w+1)/(s+1)))
        local below=style.debuffPosition~="TOP"
        local gap=style.debuffOffset
        local effects,count,ranks=nil,4,nil
        if actor or style.prioritizeDebuffs then effects,count,ranks=combatSample(lib,style,selected,per,actor) end
        for i=0,count-1 do
            local x=-w/2+math.mod(i,per)*(s+1)
            local delta=math.floor(i/per)*(s+1)+gap
            local y=below and bottom-delta or upper+s+delta
            if ranks and ranks[i+1]<=2 then box(x-1,y+1,s+2,s+2,1,.78,.18,1,"BORDER") end
            tile(x,y,s,s,effects and effects[i+1].texture or icon(i+1)):SetTexCoord(.07,.93,.07,.93)
            local stacked=not effects and i==0 and style.debuffStacks
            local _,cs=DFUI.DebuffSizes(s,style.timerSize,fontSize,stacked and style.debuffTimers)
            if stacked and cs>=5 then
                plainText("3",x,y,s,cs,cs,font,"RIGHT",flags):SetTextColor(.2,1,.2)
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
