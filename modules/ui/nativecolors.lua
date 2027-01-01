local N=DFUI.Tweaks
function N:StatusColors(hp, power)
    local r,g=.5+.5*math.min(1,2-2*hp),.5+.5*math.min(1,2*hp)
    if power then return r,g,.5,(2+power[1])/3,(2+power[2])/3,(2+power[3])/3 end
    return r,g,.5
end

-- Report which pairs were painted so unknown power types keep their local color.
function N:TextColors(unit,texts,health,maximum)
    if self:On(22)~="生命渐变与资源色" then return end
    local hp=(health or UnitHealth(unit))/math.max(1,maximum or UnitHealthMax(unit))
    local power=DFUI.powerColors and DFUI.powerColors[UnitPowerType(unit)]
    local r,g,b,mr,mg,mb=self:StatusColors(hp,power)
    texts.healthValue:SetTextColor(r,g,b)
    texts.healthPercent:SetTextColor(r,g,b)
    if mr then
        texts.manaValue:SetTextColor(mr,mg,mb)
        texts.manaPercent:SetTextColor(mr,mg,mb)
    end
    return true,mr~=nil
end

-- 10.1 TargetFrame.ReputationColor, relative to the 256 x 128 frame texture.
-- The player's rounded outer edge is one unit inside the mirrored target edge.
local nameArt=DFUI:GetInfoOrCons("tex").."unitframes\\UI-HUD-UnitFrame-Target-PortraitOn-Type.tga"
local nameBars={
    target={x=28,y=19,w=135,h=18,path=nameArt,uv={1/256,136/256,1/32,19/32}},
    player={x=92,y=19,w=135,h=18,path=nameArt,uv={136/256,1/256,1/32,19/32}},
}
function N:NameBackground(unit)
    return DFUI.HUDTextureReady(nameArt) and nameBars[unit]
end

local function createNameBackground(unit,parent,name)
    local a=N:NameBackground(unit)
    if not a then return end
    local kind=unit=="player" and "Player" or "Target"
    local frame=_G[kind.."FrameTexture"]
    local bg=parent:CreateTexture(nil,"BORDER")
    bg:SetTexture(a.path)
    bg:SetTexCoord(unpack(a.uv))
    if frame and DFUI.tempDB[kind].enabled then
        bg:SetPoint("TOPLEFT",frame,"TOPLEFT",a.x,-a.y)
        bg:SetWidth(a.w) bg:SetHeight(a.h)
    else
        -- Preserve the original name anchor on unskinned unit frames.
        bg:SetPoint("CENTER",name,"CENTER",0,0)
        bg:SetWidth(112) bg:SetHeight(16)
    end
    return bg
end

local names,originals={},{}
local function colorName(unit,parent,name,party)
    if not parent or not name then return end
    local c
    if N:On(8) and UnitIsPlayer(unit) then
        local _,class=UnitClass(unit)
        c=DFUI:GetClassColor(class)
    end
    if party then
        if c then
            if not originals[name] then originals[name]={name:GetTextColor()} end
            name:SetTextColor(c.r,c.g,c.b)
        elseif originals[name] then name:SetTextColor(unpack(originals[name])) originals[name]=nil end
    else
        local bg=names[parent]
        if c then
            if not bg then
                bg=createNameBackground(unit,parent,name)
                if not bg then return end
                names[parent]=bg
            end
            bg:SetVertexColor(c.r,c.g,c.b,1)
            bg:Show()
        elseif bg then bg:Hide() end
    end
end
local function refresh()
    colorName("player",PlayerFrame,PlayerFrame and PlayerFrame.name or PlayerName)
    colorName("target",TargetFrame,TargetFrame and TargetFrame.name or TargetName)
    for i=1,4 do
        local base="PartyMemberFrame"..i
        colorName("party"..i,_G[base],_G[base.."Name"],true)
    end
end

-- Only tint known chrome. Track both the underlying module colour and our last
-- output so another skin's later change isn't mistaken for our own input.
local saved={}
local borders={"PlayerFrameTexture","TargetFrameTexture","PetFrameTexture","MinimapBorder",
    "MinimapBorderTop","MainMenuBarLeftEndCap","MainMenuBarRightEndCap","CastingBarFrameBorder",
    "PartyMemberFrame1Texture","PartyMemberFrame2Texture","PartyMemberFrame3Texture","PartyMemberFrame4Texture"}
for _,panel in ipairs({"CharacterFrame","FriendsFrame","MerchantFrame","BankFrame","QuestLogFrame","TradeFrame",
    "GossipFrame","AuctionFrame","MailFrame","SpellBookFrame","InspectFrame","ClassTrainerFrame","TradeSkillFrame",
    "QuestFrame","LootFrame","TalentFrame","CraftFrame","TaxiFrame","PaperDollFrame","DressUpFrame","AuctionDressUpFrame",
    "InspectPaperDollFrame","InspectHonorFrame","MacroFrame","MacroPopupFrame","ReadyCheckFrame","WorldMapFrame",
    "TimeManagerClockButton","DropDownList1","DropDownList2","DropDownList3"}) do
    for _,part in ipairs({"TopLeft","TopRight","BotLeft","BotRight","BottomLeft","BottomRight","MiddleLeft","MiddleRight"}) do
        table.insert(borders,panel..part)
        table.insert(borders,panel..part.."Texture")
    end
end
for i=1,12 do
    for _,side in ipairs({"Top","Middle1","Middle2","Bottom"}) do table.insert(borders,"ContainerFrame"..i.."Background"..side) end
end
for _,prefix in ipairs({"Action","BonusAction","MultiBarRight","MultiBarLeft","MultiBarBottomLeft","MultiBarBottomRight","Shapeshift","PetAction"}) do
    for i=1,12 do table.insert(borders,prefix.."Button"..i.."NormalTexture") end
end
for i=1,8 do
    table.insert(borders,"BrowseButton"..i.."Left")
    table.insert(borders,"BrowseButton"..i.."Right")
end

local function restore(t,s)
    local r,g,b,a=t:GetVertexColor()
    if r==s.r and g==s.g and b==s.b then t:SetVertexColor(s[1],s[2],s[3],a or 1) end
    saved[t]=nil
end
local function shade(t,color,offset)
    if not t or not t.GetVertexColor or not t.SetVertexColor then return end
    local r,g,b,a=t:GetVertexColor()
    if not r or not g or not b then return end
    local s=saved[t]
    if not s or r~=s.r or g~=s.g or b~=s.b then
        s={r,g,b}
        saved[t]=s
    end
    offset=offset or 0
    t:SetVertexColor(s[1]*math.min(1,color[1]+offset),s[2]*math.min(1,color[2]+offset),
        s[3]*math.min(1,color[3]+offset),a or 1)
    s.r,s.g,s.b=t:GetVertexColor()
    s.used=true
end

-- The map and the unit frame borders can change their base color while global shading is active.
function N:TintMapTexture(t,r,g,b,offset)
    if not t then return end
    saved[t]=nil
    t:SetVertexColor(r,g,b)
    if self:On(1) then shade(t,DFUI.tempDB.Ui.darkTint,offset) end
end

-- Refresh only known chrome. The same texture may appear under several names.
local function tint()
    for _,s in pairs(saved) do s.used=false end
    if N:On(1) then
        local color=DFUI.tempDB.Ui.darkTint
        for _,key in ipairs(borders) do shade(_G[key],color) end
        for _,button in pairs({MinimapZoomIn,MinimapZoomOut}) do
            for _,method in ipairs({"GetNormalTexture","GetDisabledTexture","GetPushedTexture"}) do
                if button[method] then shade(button[method](button),color,.2) end
            end
        end
        for i=1,15 do
            local button=_G["AuctionFilterButton"..i]
            if button and button.GetNormalTexture then shade(button:GetNormalTexture(),color) end
        end
    end
    -- A load-on-demand panel may have replaced a texture since the last pass.
    for t,s in pairs(saved) do if not s.used then restore(t,s) end end
end
N:Login(function()
    local colors,ui=DFUI.tempDB.Colors.enabled,DFUI.tempDB.Ui.enabled
    if not colors and not ui then return end
    local function update()
        refresh()
        for _,m in ipairs({"Player","Target"}) do
            DFUI:TriggerCallback(m.."_textColoringHealth_changed",DFUI.tempDB[m].textColoringHealth)
            DFUI:TriggerCallback(m.."_textColoringResource_changed",DFUI.tempDB[m].textColoringResource)
        end
    end
    local f=CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    if ui then f:RegisterEvent("ADDON_LOADED") end
    if colors then
        for _,e in ipairs({"PLAYER_TARGET_CHANGED","PARTY_MEMBERS_CHANGED","UNIT_NAME_UPDATE","UNIT_DISPLAYPOWER"}) do f:RegisterEvent(e) end
    end
    f:SetScript("OnEvent",function()
        if ui and (event=="ADDON_LOADED" or event=="PLAYER_ENTERING_WORLD") then tint() end
        if not colors then return end
        if event=="UNIT_DISPLAYPOWER" then update() else refresh() end
    end)
    if ui then DFUI:NewCallbacks("Ui",{darkFrames=tint,darkTint=tint}) end
    if not colors then return end
    DFUI:NewCallbacks("Colors",{statusTextMode=update,unitNameClass=refresh})
    local key="Colors_colorRefresh_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],update)
end)
