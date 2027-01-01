-- Lua 5.0.3. Load the settings widget fixture without the unrelated suites.
local log=print
local f=assert(io.open("tests/ui_settings.lua"))
local src=f:read("*a")
f:close()
local stop=assert(string.find(src,'    local card=assert(DFUI.gui.Settings.raidCard)',1,true))
assert(loadstring(string.sub(src,1,stop-1).."\nend"))()
local P=DFUI.gui.Samples
local base=DFUI.gui.Base
base.mainFrame:Show()
base:SelectTab(14)
if not P.shown then P:Toggle() end
local cvar=GetCVar
local cases=0
local font=tonumber(arg[2]) or 1
assert(DFUI.tempDB["GUI-Dragonflight"].guiFontScale==font)
local function checkNameBackground(mode,enabled)
    DFUI.tempDB.Colors.unitNameClass=enabled
    P:Select("Unit",mode)
    local frame,tint,hp,mp
    for i=1,P.nt do
        local t=P.textures[i]
        if type(t.path)=="string" then
            if string.find(t.path,mode==2 and "TargetPortrait.tga" or "PlayerPortrait.tga",1,true) then frame=t end
            if string.find(t.path,"UI-HUD-UnitFrame-Target-PortraitOn-Type.tga",1,true) then tint=t end
            if string.find(t.path,"healthDF2.tga",1,true) then hp=t end
            if string.find(t.path,"Player-PortraitOn-Bar-Mana-Status.tga",1,true) then mp=t end
            if string.find(t.path,"TargetPower.tga",1,true) then mp=t end
        end
    end
    assert(frame and (tint~=nil)==enabled)
    if mode==1 then
        assert(hp.x==frame.x+103 and hp.y==frame.y-29 and hp.w==124*.664 and hp.h==30)
        assert(mp.x==hp.x and mp.y==frame.y-54 and mp.w==124*.53 and mp.h==10)
        assert(hp.uv[1]==2/128 and hp.uv[2]==(2+hp.w)/128 and hp.uv[3]==0 and hp.uv[4]==1)
        assert(mp.uv[1]==2/128 and mp.uv[2]==(2+mp.w)/128 and mp.uv[3]==3/16 and mp.uv[4]==13/16)
    else
        assert(hp.x==frame.x+29 and hp.y==frame.y-29 and hp.w==126*.664 and hp.h==30)
        assert(mp.x==hp.x and mp.y==frame.y-54 and mp.w==134*.53 and mp.h==10)
        assert(mp.uv[1]==61/256 and mp.uv[2]==(61+mp.w)/256 and mp.uv[3]==3/16 and mp.uv[4]==13/16)
    end
    if not tint then return end
    assert(tint.x-frame.x==(mode==2 and 28 or 92) and frame.y-tint.y==19)
    assert(tint.w==135 and tint.h==18 and tint.drawLayer=="BORDER" and tint.rgb[4]==1)
    assert(tint.uv[1]==(mode==2 and 1 or 136)/256 and tint.uv[2]==(mode==2 and 136 or 1)/256)
    assert(tint.uv[3]==1/32 and tint.uv[4]==19/32)
end
local function checkMini(mode)
    P:Select("Unit",mode)
    local k=mode==6 and 112/128 or 1
    local frame,hp,mp
    local file=mode==6 and "ToTPortrait.tga" or mode==4 and "party\\frame.tga" or "pet.blp"
    for i=1,P.nt do
        local t=P.textures[i]
        if type(t.path)=="string" then
            if string.find(t.path,file,1,true) then frame=t end
            if string.find(t.path,"party\\",1,true) then
                if t.w==70*k*.66 then hp=t end
                if t.w==74*k*.53 then mp=t end
            end
        end
    end
    assert(frame and hp and mp,P.units[mode])
    assert(hp.x==frame.x+44*k and hp.y==frame.y-17*k and hp.h==10*k)
    assert(mp.x==frame.x+40*k and mp.y==frame.y-28*k and mp.h==7*k)
    assert(hp.uv[1]==29/128 and hp.uv[2]==(29+70*.66)/128 and hp.uv[3]==3/16 and hp.uv[4]==13/16)
    assert(mp.uv[1]==27/128 and mp.uv[2]==(27+74*.53)/128 and mp.uv[3]==4/16 and mp.uv[4]==11/16)
end
for _,screen in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
    for _,scale in ipairs({.8,1}) do
        GetCVar=function(k)
            if k=="gxResolution" then return screen end
            if k=="uiScale" then return tostring(scale) end
            if k=="useUiScale" then return "1" end
            return cvar(k)
        end
        function UIParent:GetEffectiveScale() return scale end
        for _,mode in ipairs({3,4,6,7}) do checkMini(mode) end
        checkNameBackground(2,true)
        checkNameBackground(2,false)
        checkNameBackground(1,true)
        for _,side in ipairs({"Alliance","Horde"}) do
            UnitFactionGroup=function() return side end
            for _,mode in ipairs({1,9,10}) do
                P:Select("Unit",mode)
                local badge,corner,sword,rest,glow,timer,marker
                for i=1,P.nt do
                    local t=P.textures[i]
                    if t.path and string.find(t.path,"PlayerStates.tga",1,true) then
                        if t.uv[3]==78/128 then badge=t
                        elseif t.w==23 then corner=t
                        elseif t.w==16 then sword=t
                        elseif t.w==196 then glow=t end
                    elseif t.path and string.find(t.path,"PlayerRest.tga",1,true) then rest=t end
                end
                for i=1,P.nf do
                    local t=P.texts[i]
                    if t:GetText()==DFUI.PlayerArt.PvPTime(89) then timer=t end
                    if t:GetText()=="≈" then marker=t end
                end
                local function bounds(t)
                    if not t then return end
                    assert(t.w>0 and t.h>0 and t.y*P.factor<=P.room/2+.01 and (t.y-t.h)*P.factor>=-P.room/2-.01)
                    assert(t.x*P.factor>=-P.limit/2-.01 and (t.x+t.w)*P.factor<=P.limit/2+.01)
                end
                if mode==9 then
                    assert(sword and badge and glow and timer and not corner and not rest)
                    assert(badge.w==(side=="Alliance" and 28 or 44))
                    assert(marker and marker.fontPath==DFUI.env.DFUI_FONT_PATHS.RobotoMono)
                    assert(marker.x+marker.w==timer.x and marker.y==timer.y)
                    assert((marker.x+timer.x+timer.w)/2==badge.x+badge.w/2 and timer.y==badge.y-badge.h+2)
                else
                    assert(corner and not sword and not badge and not timer and not marker)
                    assert((rest~=nil)==(mode==10) and (glow~=nil)==(mode==10))
                end
                bounds(badge) bounds(marker) bounds(timer) bounds(corner) bounds(rest) bounds(glow) bounds(sword)
            end
        end
        cases=cases+1
    end
end
log("PASS player preview:",GetLocale(),font,cases)
