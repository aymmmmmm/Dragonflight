-- Inert composite. All regions belong to the viewer, never the live HUD or
-- the Settings sample pool. Coordinates are UI units on a 1280 x 720 stage.
local K=DFUI.Presets
local V={}
DFUI.gui.PresetView=V
local root=DFUI:GetInfoOrCons("tex")
local function meter(v,windows,label)
    local d,M=v.draw,DFUI.Meter
    local y=0
    for i,saved in ipairs(windows) do
        local c=M:Config(i,saved)
        if c.visibility~=4 then
            local width=math.max(155,math.min(336,c.width*c.hudScale))
            local h=math.min(28,c.bar)
            local x=-width/2
            local size=math.min(c.font,h-3)
            local alpha=c.alpha/100
            local function skin(name,left,top,w,h,layer)
                local t=d.tile(left,top,w,h,nil,layer)
                M:Skin(t,name)
                t:SetAlpha(alpha)
                return t
            end
            skin("header",x,y,width,25,"BORDER")
            d.text(label("mode",c.mode),x+8,y,width-16,24,c.titleSize,M:TitleFont(c),"LEFT"):SetTextColor(unpack(DFUI.Typography.gold))
            y=y-25
            if not c.mini then
                local count=math.min(3,math.max(1,math.floor((c.height-25)/(h+c.gap))))
                skin("background",x,y,width,count*(h+c.gap),"BACKGROUND"):SetAlpha(c.background/100*alpha)
                for j,class in ipairs({v.actorClass,"MAGE","DRUID"}) do
                    if j>count then break end
                    local color=c.colors and DFUI:GetClassColor(class) or DFUI.Typography.gold
                    local indent=c.icons and h+3 or 0
                    local length=width-indent
                    if c.icons then
                        d.tile(x,y,h,h,root.."ui\\UI-Classes-Circles.tga"):SetTexCoord(unpack(DFUI.PortraitCoords[class]))
                    end
                    local bar=c.style==2 and math.max(2,h-size-2) or h-2
                    local fraction=1-(j-1)*.23
                    skin(c.style==3 and "bordered" or "rail",x+indent,y-h+bar+2,length,bar+2,"BORDER")
                    skin("fill",x+indent,y-h+bar+1,(length-1)*fraction,bar,"ARTWORK"):SetVertexColor(color.r or color[1],color.g or color[2],color.b or color[3],1)
                    local value=M:Value(c.mode,{value=math.floor(fraction*12000),percent=math.floor(fraction*100)},30,27720,c.numbers)
                    d.text(j..".  "..K:Text(class),x+indent+4,y,length*.48-4,h,size,nil,"LEFT")
                    d.text(value,x+indent+length*.48,y,length*.52-4,h,size,nil,"RIGHT")
                    y=y-h-c.gap
                end
            end
            y=y-6
        end
    end
end
-- A quiet alignment grid behind the actual HUD samples. Keep it outside the
-- sample pool so it cannot change bounds or participate in hit testing.
local function guides(host)
    local bg=host:CreateTexture(nil,"BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetGradientAlpha("VERTICAL",.055,.06,.075,1,.145,.175,.205,1)
    bg:SetPoint("CENTER",host,"CENTER",0,0)
    local lines={}
    for i=1,15 do
        local t=host:CreateTexture(nil,"BORDER")
        t:SetTexture(.8,.87,1,i==8 and .15 or .052)
        lines[i]=t
    end
    for i=1,9 do
        local t=host:CreateTexture(nil,"BORDER")
        t:SetTexture(.8,.87,1,i==5 and .15 or .052)
        lines[15+i]=t
    end
    return bg,lines
end
function V:Attach(host)
    local scene=DFUI.gui.Samples:NewComposition(host)
    scene.background,scene.guides=guides(host)
    scene.canvas:SetWidth(1280)
    scene.canvas:SetHeight(720)
    scene.canvas:SetPoint("CENTER",host,"CENTER",0,0)
    return scene
end
function V:Resize(v)
    local scale=math.min(v.panel:GetWidth()/1280,v.panel:GetHeight()/720)
    v.canvas:SetScale(scale)
    -- Preserve screen aspect on ultrawide displays and when magnifying.
    local bg=v.background
    local w,h=(v.screenW or 1280)*scale,(v.screenH or 720)*scale
    bg:SetWidth(w) bg:SetHeight(h)
    local pixel=1/v.panel:GetEffectiveScale()
    local step=w/16
    for i,t in ipairs(v.guides) do
        local vertical=i<=15
        local offset=(i-(vertical and 8 or 20))*step
        if math.abs(offset)+pixel/2<(vertical and w or h)/2 then
            t:ClearAllPoints()
            t:SetPoint("CENTER",bg,"CENTER",vertical and offset or 0,vertical and 0 or offset)
            t:SetWidth(vertical and pixel or w)
            t:SetHeight(vertical and h or pixel)
            t:Show()
        else t:Hide() end
    end
end
function V:Clear(v)
    if v.canvas and v.canvas.dfArrowPreview then DFUI.Assist.PreviewTargetArrow(v.canvas,nil) end
    if v.xpSample then v:ClearXPSample() end
    for i=1,v.nt do v.textures[i]:Hide() end
    for i=1,v.nf do v.texts[i]:Hide() end
    if v.plateOutline then v.plateOutline:Hide() end
    v.nt,v.nf,v.ns,v.signalCount=0,0,0,0
    v.parts,v.profile,v.styleOverride={},nil,nil
end
-- Normalized screen coordinates before the preview constrains its slots.
-- Anchors use UIParent units, positive Y upwards. The stage starts at the top.
function V:Anchor(p,sw,sh)
    local left=string.find(p.point,"LEFT")
    local right=string.find(p.point,"RIGHT")
    local top=string.find(p.point,"TOP")
    local bottom=string.find(p.point,"BOTTOM")
    return (left and 0 or right and 1 or .5)+p.ox/sw,
        (top and 0 or bottom and 1 or .5)-p.oy/sh
end
function V:Draw(v,a,env,display,bags,layout)
    self:Clear(v)
    local db,s=a.profile,a.selection or {}
    if layout and layout.plainBar then
        db=DFUI.Tweaks.Clone(db)
        db.Bars.showGryphoon=false
    end
    v.profile,v.actorClass=db,layout and env.class or s.class or env.class
    v.canvas:SetAlpha(1)
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local k=math.min(1280/sw,720/sh)
    v.screenW,v.screenH=layout and sw*k or 1280,layout and sh*k or 720
    self:Resize(v)
    local left,top=(1280-v.screenW)/2,(720-v.screenH)/2
    local factor=math.min(v.screenW/1280,v.screenH/720)
    -- The preview is a composition, not a mover. Constrain authored anchors to
    -- non-overlapping slots in this small viewport. Never write a corrected
    -- position back to the plan. A bar run includes both of its end caps.
    local slots={
        DFUIRaidFrame={18,20,447,312},PlayerFrame={298,325,626,469},
        TargetFrame={654,325,982,469},DFUICastbar={440,506,840,554},
        DFUI_MainBar={318,630,962,713}
    }
    local function center(pos,x,y,w,h)
        local p=pos and db._FramePos and db._FramePos[pos]
        if p and p.point and p.ox and p.oy then
            local u,t=V:Anchor(p,sw,sh)
            x,y=1280*u,720*t
        end
        local slot=slots[pos]
        if slot then
            x=math.max(slot[1]+w/2,math.min(slot[3]-w/2,x))
            y=math.max(slot[2]+h/2,math.min(slot[4]-h/2,y))
        end
        return math.max(6+w/2,math.min(1274-w/2,x)),math.max(6+h/2,math.min(714-h/2,y))
    end
    -- A layout preview projects the actual anchor, including the offset
    -- between the unit art and its auras. Never snap it to a recipe slot.
    local frames={player="PlayerFrame",target="TargetFrame",raid="DFUIPartyGrid",cast="DFUICastbar",
        bars="DFUI_MainBar",experience="DFUI_XPBar",reputation="DFUI_RepBar",multiBarOne="MultiBarBottomLeft",
        multiBarTwo="MultiBarBottomRight",multiBarThree="MultiBarLeft",multiBarFour="MultiBarRight"}
    local function project(key,kind,mode,bw,bh,cx,cy)
        local unit=key=="player" or key=="target"
        local frame=frames[key]
        local p=frame and db._FramePos[frame]
        if key=="raid" and not p then p=db._FramePos.DFUIRaidFrame end
        if key=="chat" and layout.chat then
            local c=layout.chat
            return left+(c.x+c.w/2)*k,top+(c.y+c.h/2)*k,math.min(c.w*k/bw,c.h*k/bh)
        end
        if not p or not p.point then return end
        local scale,w,h=1,bw,bh
        if unit then
            scale=mode==1 and db.Player.frameScale or db.Target.frameScale
            w,h=232,100
            cx,cy=cx+(mode==1 and 12 or -12),cy+7
        elseif kind=="Bars" then
            local bar=v.bars[mode]
            scale=db.Bars[bar.."Scale"]
            local grid=DFUI.BarLayouts[db.Bars[bar.."Grid"]]
            local gap=db.Bars[bar.."Spacing"]
            w,h=grid.cols*(36+gap)-gap,grid.rows*(36+gap)-gap
        elseif key=="cast" then w,h=db.Cast.barWidth,db.Cast.barHeight
        elseif key=="experience" then w,h=db.Xprep.xpBarWidth,db.Xprep.xpBarHeight
        elseif key=="reputation" then w,h=db.Xprep.repBarWidth,db.Xprep.repBarHeight
        elseif key=="raid" then scale=db.Raid.scale end
        local x,y=V:Anchor(p,sw,sh)
        local dx=string.find(p.point,"LEFT") and .5 or string.find(p.point,"RIGHT") and -.5 or 0
        local dy=string.find(p.point,"TOP") and .5 or string.find(p.point,"BOTTOM") and -.5 or 0
        local m=k*scale
        x,y=left+x*v.screenW+dx*w*m,top+y*v.screenH+dy*h*m
        local hit
        if kind=="Bars" then hit={x=x,y=y,width=w*m,height=h*m} end
        if unit or kind=="Bars" then x,y=x+cx*m,y-cy*m end
        return x,y,m,hit
    end
    local function part(key,kind,mode,x,y,w,h,scale,pos,opacity)
        local nt,nf=v.nt,v.nf
        v.kind,v.mode=kind,mode
        if kind=="Meter" then meter(v,a.meter,display) else v[kind](v,mode) end
        if nt==v.nt and nf==v.nf then return end
        local bw,bh,cx,cy=v.draw.bounds(nt,nf)
        if bw<=0 or bh<=0 then return end
        local m=math.min(w/bw,h/bh,scale or 1.4)
        local hit
        if layout then
            local px,py,ratio
            px,py,ratio,hit=project(key,kind,mode,bw,bh,cx,cy)
            if px then
                m=math.min(ratio,(v.screenW-1)/bw,(v.screenH-1)/bh)
                w,h=1280,720
                x,y=px,py
            else
                m=m*factor
                if key~="targetCast" then
                    x=left+x*v.screenW/1280
                    y=top+y*v.screenH/720
                end
            end
            x=math.max(left+bw*m/2,math.min(1280-left-bw*m/2,x))
            y=math.max(top+bh*m/2,math.min(720-top-bh*m/2,y))
        else x,y=center(pos,x,y,bw*m,bh*m) end
        v.draw.fitBlock(nt,nf,x-640,360-y,w,h,m)
        if opacity and opacity<1 then
            local function fade(t) t:SetAlpha((t:GetAlpha() or 1)*opacity) end
            for i=nt+1,v.nt do fade(v.textures[i]) end
            for i=nf+1,v.nf do fade(v.texts[i]) end
        end
        v.parts[key]={nt+1,v.nt,nf+1,v.nf,x=x,y=y,width=bw*m,height=bh*m,mode=mode,hit=hit}
    end
    local function owned(key)
        return not env[key] or a.owners and a.owners[key]==true
    end
    if db.Raid.enabled and owned("raid") then
        local raid=not layout and s.scene=="raid"
        part("raid","Raid",raid and 3 or 2,raid and 230 or 114,178,raid and 428 or 198,292,1.5*db.Raid.scale,"DFUIRaidFrame")
    end
    if db.Map.enabled then part("map","Map",1,1160,116,210,212,1.2,nil,db.Map.mapAlpha) end
    if bags and db.Bags.enabled and (not env.bag or a.owners and a.owners.bags==true) then
        part("bags","Bags",1,640,161,356,296,1.3*db.Bags.inventoryScale)
    elseif db.Nameplates.enabled and owned("plates") then
        if db.Nameplates.renderMode=="full" then v.styleOverride=DFUI.Plates:Read(a.plate).config end
        part("plate","Plate",s.scene=="arena" and 1 or 4,640,167,362,210,1.65)
    end
    if db.Meter.enabled and owned("meter") then
        part("meter","Meter",1,layout and 1160 or 1145,layout and 382 or 432,layout and 211 or 245,layout and 222 or 345,1.19)
    end
    if layout and db.Xprep.enabled then
        if db.Xprep.showXpBar and (UnitLevel("player") or 1)<60 then part("experience","Xprep",1,640,670,534,18,1) end
        if GetWatchedFactionInfo and GetWatchedFactionInfo() then part("reputation","Xprep",5,640,690,534,12,1) end
    elseif not bags and db.Xprep.enabled and db.Xprep.showXpBar and s.scene=="level" then
        part("experience","Xprep",1,640,294,348,30,1)
    end
    if db.Chat.enabled then part("chat","Chat",2,layout and 115 or 151,layout and (layout.layout=="compact" and 428 or 559) or 572,layout and 213 or 282,layout and 154 or 218,1) end
    if db.Micro.enabled then part("micro","Micro",1,layout and 1140 or 1110,layout and 689 or 675,layout and 238 or 312,layout and 46 or 72,1.2) end
    if db.Player.enabled and not db.Player.frameHide then
        part("player","Unit",1,454,411,326,142,1.24*db.Player.frameScale,"PlayerFrame")
    end
    if db.Target.enabled and not db.Target.frameHide then
        part("target","Unit",2,826,411,326,142,1.24*db.Target.frameScale,"TargetFrame")
        local t=v.parts.target
        if t and db.TargetCast.enabled and db.TargetCast.showBar then
            local above=layout and db.Auras.enabled and db.Auras.targetAuraY>0
            part("targetCast","Cast",4,t.x,t.y+(above and -1 or 1)*(t.height/2+15*factor),layout and 144 or 206,26,1.35)
        end
    end
    if db.Cast.enabled then part("cast","Cast",1,640,530,350,48,1.3,"DFUICastbar") end
    if db.Bars.enabled then
        local b=db.Bars
        part("bars","Bars",1,640,672,630,82,1.16*b.mainBarScale,"DFUI_MainBar",b.mainBarAlpha)
        for i=2,5 do
            local key=v.bars[i]
            if b[key.."Show"] then
                local side=i>=4
                part(key,"Bars",i,side and 953+(i-4)*44 or 640,side and 162 or 611-(i-2)*36,
                    side and 38 or 479,side and 298 or 34,b[key.."Scale"],nil,b[key.."Alpha"])
            end
        end
    end
    v.canvas:SetScript("OnUpdate",nil)
end
