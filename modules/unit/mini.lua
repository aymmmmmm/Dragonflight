DFUI:NewDefaults("Mini", {
    enabled = {true},
    miniDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", nil, nil},
    miniColor = {{1, 1, 1}, "colour", nil, nil, "外观", 2, "更改迷你框架颜色", nil, nil},
    petFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 3, "调整宠物框架大小", nil, nil},
    totFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 4, "调整目标的目标框架大小", nil, nil},
    partyFrameScale = {1, "slider", {0.7, 1.3, 0.1}, nil, "外观", 5, "调整队伍框架大小", nil, nil},
    miniTextShow = {true, "checkbox", nil, nil, "文字", 6, "显示宠物/目标的目标/队伍生命值和法力值文字", "队伍成员显示生命值。宠物与「目标的目标」同时显示生命值和资源值。", nil},
    frameFont = {"BigNoodleTitling", "dropdown", DFUI.tools.FontOptions(), nil, "文字", 7, "更改所有小型框架使用的字体", nil, nil},
    noPetPercent = {true, "checkbox", nil, "miniTextShow", "宠物文字", 8, "隐藏宠物生命值和法力值百分比文字", nil, nil},
    miniPetTextMaxShow = {true, "checkbox", nil, "miniTextShow", "宠物文字", 9, "显示宠物最大生命值和法力值文字", nil, nil},
    noTotPercent = {true, "checkbox", nil, "miniTextShow", "目标的目标文字", 10, "隐藏目标的目标生命值和法力值百分比文字", "只能取得生命值百分比的目标仍显示百分比。", nil},
    miniTotTextMaxShow = {true, "checkbox", nil, "miniTextShow", "目标的目标文字", 11, "显示目标的目标最大生命值和法力值文字", "只能取得生命值百分比的目标不显示最大生命值。", nil},
    noPartyPercent = {true, "checkbox", nil, "miniTextShow", "队伍文字", 12, "隐藏队伍生命值和法力值百分比文字", "取消勾选时只显示百分比，不显示生命值数字。", nil},
    miniPartyTextMaxShow = {true, "checkbox", nil, "miniTextShow", "队伍文字", 13, "显示队伍最大生命值和法力值文字", nil, nil},
    colorReaction = {true, "checkbox", nil, nil, "生命值条", 14, "根据目标的目标反应着色生命值条", nil, nil},
    colorClass = {false, "checkbox", nil, nil, "生命值条", 15, "根据职业着色目标的目标和队伍生命值条", nil, nil},
    enablePulse = {true, "checkbox", nil, nil, "生命值条", 16, "启用所有迷你框架低血量脉冲动画", nil, nil},
    pulseColor = {{1, 1, 1}, "colour", nil, "enablePulse", "生命值条", 17, "所有迷你框架脉冲动画颜色", nil, nil},
    enableCutout = {true, "checkbox", nil, nil, "生命值条", 18, "在迷你框架显示生命值损失动画", nil, nil},
    cutoutColor = {{1, 0, 0}, "colour", nil, "enableCutout", "生命值条", 19, "迷你框架生命值损失动画颜色", nil, nil},
})

-- Dragonflight 10.1.0.50000 PartyMemberFrameTemplate. Keep the live buttons,
-- settings sample and edit overlay on the same portrait-on geometry.
local locale = GetLocale()
local chinese = locale=="zhCN" or locale=="zhTW"
local party = {
    path=DFUI:GetInfoOrCons("tex").."unitframes\\party\\",
    nameY=chinese and 4 or 6, nameSize=chinese and DFUI.Typography.section or locale=="koKR" and 11 or 10,
    textY=locale=="zhCN" and 2 or locale=="koKR" and 1 or 0,
    textSize=chinese and 12 or 10,
}
DFUI.PartyArt=party
-- Offsets in existing profiles are measured from BOTTOMLEFT. The original
-- Expedition pair put icons on the new power bar. Resolve only that pair
-- and its replacement to the 10.1 DebuffFrameContainer anchor (48, -43).
function party.AuraPoint(x,y)
    if (x==41 and y==20) or (x==48 and y==10) then return 48,10,true end
    return x,y,false
end
-- A running 1.12 client can read the new Lua while its file index still
-- lacks the new art. Probe before hiding any part of the native party.
local sheets={"frame","health","mana","rage","energy","focus","health-tint","power-tint","icons","disconnect"}
function party.Ready()
    if party.ready~=nil then return party.ready end
    local probe=UIParent:CreateTexture(nil,"BACKGROUND")
    probe:Hide()
    for _,sheet in ipairs(sheets) do
        local file=sheet..".tga"
        if not DFUI.TrySetTexture(probe,party.path..file) then
            party.missing=file
            break
        end
    end
    probe:SetTexture(nil)
    party.ready=not party.missing
    return party.ready
end
party.notice=chinese and "小队贴图未加载，请完全退出并重启游戏。" or "Party textures unavailable. Exit and restart the game."
local tiny={TANK=37,HEALER=19,DAMAGER=1}
function party.Role(tex,role)
    local x=tiny[role]
    if not x or not DFUI.TrySetTexture(tex,DFUI:GetInfoOrCons("tex").."unitframes\\raid\\roleicons.tga") then tex:Hide() return end
    tex:SetTexCoord(x/64,(x+16)/64,1/32,17/32)
    tex:Show()
end
function party.Border(tex)
    tex:SetTexture(party.path.."frame.tga")
    tex:SetTexCoord(123/256,243/256,57/256,106/256)
end
-- 10.1 bars relative to their 128 x 16 masks. Preserve one atlas texel
-- per UI unit, including the cropped ends of partial fills.
function party.HealthUV(tex,a,b)
    tex:SetTexCoord((29+70*a)/128,(29+70*b)/128,3/16,13/16)
end
function party.PowerUV(tex,a,b)
    tex:SetTexCoord((27+74*a)/128,(27+74*b)/128,4/16,11/16)
end
local powerKeys={[0]="colorMana","colorRage","colorFocus","colorEnergy"}
local fills={[0]="mana","rage","focus","energy"}
function party.Power(kind)
    local key=powerKeys[kind]
    local color=DFUI.powerColors and DFUI.powerColors[kind]
    local def=key and DFUI.defaults.Colors and DFUI.defaults.Colors[key]
    local base=def and def[1]
    if color and base and (color[1]~=base[1] or color[2]~=base[2] or color[3]~=base[3]) then
        return party.path.."power-tint.tga",color[1],color[2],color[3]
    end
    return party.path..(fills[kind] or "mana")..".tga",1,1,1
end
function party.Health(color)
    if color then return party.path.."health-tint.tga",color.r,color.g,color.b end
    return party.path.."health.tga",1,1,1
end

-- 10.1 的 PetFrame 和 TargetofTargetFrame 明确复用小队遮罩。
-- 以外框左上角为原点，资源条左侧多出的 4 个单位贴着头像下沿。
local small={totScale=112/128}
DFUI.MiniArt=small
local unitPath=DFUI:GetInfoOrCons("tex").."unitframes\\"
local health={x=44,y=17,w=70,h=10}
local power={x=40,y=28,w=74,h=7}
local function oldHealthUV(t,a,b)
    t:SetTexCoord((2+124*a)/128,(2+124*b)/128,5/32,25/32)
end
local function oldPowerUV(t,a,b)
    t:SetTexCoord(a,b,2/16,14/16)
end
function small.Fills()
    if not health.file then
        if DFUI.HUDTextureReady(party.path.."health-tint.tga") then
            health.file,health.uv,health.layer="party\\health-tint.tga",party.HealthUV,"ARTWORK"
        else
            health.file,health.uv="healthDF2.tga",oldHealthUV
        end
        if DFUI.HUDTextureReady(party.path.."power-tint.tga") then
            power.file,power.uv,power.layer="party\\power-tint.tga",party.PowerUV,"ARTWORK"
        else
            power.file,power.uv="UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana-Status.blp",oldPowerUV
        end
    end
    return health,power
end
function small.Bar(parent,frame,p,k,shade)
    local bar=DFUI.env.CreateStatusBar(parent,p.w*k,p.h*k)
    bar:SetPoint("TOPLEFT",frame,"TOPLEFT",p.x*k,-p.y*k)
    bar.fillUV=p.uv
    bar.miniHealth=p==health
    bar.textOffset=(health.x-p.x)*k/2
    -- 宠物和焦点的外框在父框第 2 层。带遮罩的条画在上面，避免重复压暗两端。
    -- 旧贴图没有左侧弧线，仍需外框压住边缘。
    if p.layer=="ARTWORK" then
        bar:SetFrameLevel(parent:GetFrameLevel()+3)
    end
    local path=unitPath..p.file
    bar:SetTextures(path,shade and path)
    if shade then
        p.uv(bar.bg,0,1)
        bar.bg:SetVertexColor(0,0,0,shade)
    end
    bar.max=100
    return bar
end

DFUI:NewMod("Mini", 1, function()
    local U=DFUI_Libs.libunitscan
    DFUI.libhealth:Start()
    local mini = DFUI.Typography.mini
    local useParty=party.Ready()
    if not useParty and DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffcc00DFUI|r "..party.notice.." ("..party.missing..")")
    end
    local configCache = {
        noPetPercent = DFUI:GetTempDB("Mini", "noPetPercent"),
        miniPetTextMaxShow = nil,
        noTotPercent = DFUI:GetTempDB("Mini", "noTotPercent"),
        miniTotTextMaxShow = nil,
        noPartyPercent = nil,
        miniPartyTextMaxShow = nil,
        lastUpdate = 0
    }

    -- setup
    local Setup = {
        path = DFUI:GetInfoOrCons("tex").."unitframes\\",
        healthPercentText = nil,
        healthValueText = nil,
        manaPercentText = nil,
        manaValueText = nil,
        partyHealthPercentTexts = {},
        partyCustomBorders = {},
        partyFlash = {}, partyOfflineTexts = {}, partyOfflineBgs = {},
        totHealthPercentText = nil,
        totHealthValueText = nil,
        totManaPercentText = nil,
        totManaValueText = nil,
        petHealthBar = nil,
        petManaBar = nil,
        totHealthBar = nil,
        totManaBar = nil,
        partyHealthBars = {},
        partyManaBars = {},
        framesState = {
            colorReaction = false,
            colorClass = false,
        },
        UpdatePetTexts = nil,
    }

    function Setup:KillBlizz()

        -- Hard-disable vanilla pet bars/texts so they can never reappear under DFUI
        if PetFrameHealthBar then
            PetFrameHealthBar:Hide()
            PetFrameHealthBar.Show = function() end
        end
        if PetFrameManaBar then
            PetFrameManaBar:Hide()
            PetFrameManaBar.Show = function() end
        end

        -- Vanilla pet health texts (optional, but prevents pop-back / overlap)
        if PetFrameHealthBarText then
            PetFrameHealthBarText:Hide()
            PetFrameHealthBarText.Show = function() end
        end
        if PetFrameHealthBarTextLeft then
            PetFrameHealthBarTextLeft:Hide()
            PetFrameHealthBarTextLeft.Show = function() end
        end
        if PetFrameHealthBarTextRight then
            PetFrameHealthBarTextRight:Hide()
            PetFrameHealthBarTextRight.Show = function() end
        end

        -- Vanilla pet mana texts (optional, but prevents pop-back / overlap)
        if PetFrameManaBarText then
            PetFrameManaBarText:Hide()
            PetFrameManaBarText.Show = function() end
        end
        if PetFrameManaBarTextLeft then
            PetFrameManaBarTextLeft:Hide()
            PetFrameManaBarTextLeft.Show = function() end
        end
        if PetFrameManaBarTextRight then
            PetFrameManaBarTextRight:Hide()
            PetFrameManaBarTextRight.Show = function() end
        end
        TargetofTargetHealthBar:Hide()
        TargetofTargetManaBar:Hide()
    end

    function Setup:PetFrameTexts()
        self.healthPercentText = self.petHealthBar:CreateFontString(nil, "OVERLAY")
        self.healthPercentText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.healthPercentText:SetPoint("LEFT", 3, 0)
        self.healthPercentText:SetTextColor(1, 1, 1)
        self.healthValueText = self.petHealthBar:CreateFontString(nil, "OVERLAY")
        self.healthValueText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.healthValueText:SetPoint("RIGHT", -5, 0)
        self.healthValueText:SetTextColor(1, 1, 1)
        self.manaPercentText = self.petManaBar:CreateFontString(nil, "OVERLAY")
        self.manaPercentText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.manaPercentText:SetPoint("LEFT", 3+2*self.petManaBar.textOffset, 0)
        self.manaPercentText:SetTextColor(1, 1, 1)
        self.manaValueText = self.petManaBar:CreateFontString(nil, "OVERLAY")
        self.manaValueText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.manaValueText:SetPoint("RIGHT", -5, 0)
        self.manaValueText:SetTextColor(1, 1, 1)
    end

    function Setup:PetFrameSetup()
        local hp,mp=small.Fills()
        self.petHealthBar = small.Bar(PetFrame,PetFrameTexture,hp,1)
        self.petHealthBar:SetFillColor(0, 1, 0)
        self.petManaBar = small.Bar(PetFrame,PetFrameTexture,mp,1)
        self.petManaBar:SetFillColor(0, 0, 1)

        local petEventFrame = CreateFrame('Frame')
        petEventFrame:RegisterEvent('PLAYER_ENTERING_WORLD')
        petEventFrame:RegisterEvent('UNIT_PET')
        petEventFrame:RegisterEvent('UNIT_FLAGS')
        petEventFrame:RegisterEvent('UNIT_DISPLAYPOWER')
        petEventFrame:RegisterEvent('UNIT_HEALTH')
        petEventFrame:RegisterEvent('UNIT_MANA')
        petEventFrame:RegisterEvent('UNIT_ENERGY')
        petEventFrame:RegisterEvent('UNIT_RAGE')
        petEventFrame:RegisterEvent('UNIT_FOCUS')
        -- 只有上限变化时不会触发当前值事件
        petEventFrame:RegisterEvent('UNIT_MAXHEALTH')
        petEventFrame:RegisterEvent('UNIT_MAXMANA')
        petEventFrame:RegisterEvent('UNIT_MAXFOCUS')
        local inactive=true
        function Setup.RefreshPet(rebind)
            local hp,mp=Setup.petHealthBar,Setup.petManaBar
            local exists=UnitExists("pet")
            local dead=not exists or UnitIsDeadOrGhost("pet")
            local maximum=exists and UnitHealthMax("pet") or 0
            local current=not dead and UnitHealth("pet") or 0
            local maxMP=not dead and UnitManaMax("pet") or 0
            local mana=maxMP>0 and UnitMana("pet") or 0
            local instant=rebind or inactive or dead or maximum<=0
            inactive=dead or maximum<=0
            hp.max=maximum
            hp:SetValue(current,instant)
            if maximum>0 then hp:Show() else hp:Hide() end
            mp.max=maxMP
            if maxMP>0 then
                mp:Show()
                mp:SetValue(mana>0 and mana or .001,instant)
                if instant or event=="UNIT_DISPLAYPOWER" then
                    local r,g,b=GetPowerColor(UnitPowerType("pet"))
                    mp:SetFillColor(r,g,b)
                end
            else
                mp:SetValue(0,true)
                mp:Hide()
            end
            Setup.UpdatePetTexts(current,maximum,mana,maxMP)
        end
        petEventFrame:SetScript('OnEvent', function()
            if event=="PLAYER_ENTERING_WORLD" or (event=="UNIT_PET" and
                (not arg1 or arg1=="player" or UnitIsUnit(arg1,"player"))) then
                Setup.RefreshPet(true)
            elseif arg1=="pet" or (arg1 and (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH"
                or event=="UNIT_FLAGS") and UnitIsUnit(arg1,"pet")) then
                Setup.RefreshPet()
            end
        end)

        -- pet.blp 的内孔中心在 (24.5,24)，原生边框顶部向下偏 2。
        PetFrameTexture:SetTexture(self.path .. "pet")
        PetFrameTexture:SetTexCoord(0, 1, 0, 1)
        PetFrameTexture:SetDrawLayer("BACKGROUND")
        if PetPortrait then
            PetPortrait:ClearAllPoints()
            PetPortrait:SetPoint("CENTER", PetFrameTexture, "TOPLEFT", 24.5, -24)
            PetPortrait:SetWidth(36)
            PetPortrait:SetHeight(36)
        end
        hooksecurefunc("PetFrame_Update",function()
            PetFrameHealthBar:SetWidth(0)
            PetFrameHealthBar:SetHeight(0)
            PetFrameHealthBar:SetAlpha(0)
            PetFrameHealthBar:Hide()
            PetFrameManaBar:SetWidth(0)
            PetFrameManaBar:SetHeight(0)
            PetFrameManaBar:SetAlpha(0)
            PetFrameManaBar:Hide()
            PetFrameTexture:SetTexture(Setup.path .. "pet")
            PetFrameTexture:SetTexCoord(0, 1, 0, 1)
            if not DFUI_FRAMEPOS or not DFUI_FRAMEPOS["PetFrame"] then
                PetFrame:ClearAllPoints()
                PetFrame:SetPoint("BOTTOM", PlayerFrame, -10, -30)
            end
            PetName:ClearAllPoints()
            PetName:SetPoint("CENTER", PetFrame, "CENTER", 5, 16)

            Setup.RefreshPet()
        end,true)
    end

    function Setup:TargetOfTargetSetup()
        local hp,mp=small.Fills()
        self.totHealthBar = small.Bar(TargetofTargetFrame,TargetofTargetTexture,hp,small.totScale)
        self.totHealthBar:SetFillColor(0, 1, 0)
        self.totManaBar = small.Bar(TargetofTargetFrame,TargetofTargetTexture,mp,small.totScale)
        self.totManaBar:SetFillColor(0, 0, 1)

        -- 16121 使用独立的前景和条槽，宠物及焦点继续用自己的外框。
        local frameArt=DFUI.UnitFrameArt("ToT")
        TargetofTargetTexture:SetTexture(self.path .. frameArt.frame)

        -- mana/rage hook
        hooksecurefunc("TargetofTarget_Update", function()
            TargetofTargetHealthBar:Hide()
            TargetofTargetManaBar:Hide()
            Setup:RefreshTargetOfTarget()
        end)

        TargetofTargetTexture:SetTexCoord(0, 1, 0, 1)
        -- 128×64 等比缩到 112×56，内孔中心 (21.94,22) 对齐原生头像。
        TargetofTargetTexture:ClearAllPoints()
        TargetofTargetTexture:SetWidth(112)
        TargetofTargetTexture:SetHeight(56)
        TargetofTargetTexture:SetPoint("TOPLEFT", TargetofTargetFrame, "TOPLEFT", .5, -1)
        TargetofTargetFrame:ClearAllPoints()
        TargetofTargetFrame:SetPoint("TOPLEFT", TargetFrame, "BOTTOM", 0, 20)
        TargetofTargetPortrait:SetHeight(32)
        TargetofTargetPortrait:SetWidth(32)
        TargetofTargetFrameDebuff1:ClearAllPoints()
        TargetofTargetFrameDebuff1:SetPoint("TOPLEFT", TargetofTargetFrame, "BOTTOMLEFT", 40, 5)
        TargetofTargetBackground:ClearAllPoints()
        if frameArt.inset then
            TargetofTargetBackground:SetTexture(self.path .. frameArt.inset)
            TargetofTargetBackground:SetTexCoord(0, 1, 0, 1)
            TargetofTargetBackground:SetAllPoints(TargetofTargetTexture)
            TargetofTargetBackground:SetDrawLayer("BACKGROUND")
        else
            TargetofTargetBackground:SetWidth(60)
            TargetofTargetBackground:SetPoint("LEFT", TargetofTargetFrame, "LEFT", 40, -2)
        end

        TargetofTargetFrame.name:SetPoint("TOPLEFT", TargetofTargetFrame, "TOPLEFT", 40, 25)
    end

    function Setup:TargetOfTargetTexts()
        local textFrame = CreateFrame('Frame', nil, TargetofTargetFrame)
        textFrame:SetFrameLevel(TargetofTargetFrame:GetFrameLevel() + 10)
        textFrame:SetAllPoints(TargetofTargetFrame)

        self.totHealthPercentText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totHealthPercentText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.totHealthPercentText:SetPoint('LEFT', self.totHealthBar, 'LEFT', 3, 0)
        self.totHealthPercentText:SetTextColor(1, 1, 1)
        self.totHealthValueText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totHealthValueText:SetFont(DFUI.Typography.face, mini.health, "OUTLINE")
        self.totHealthValueText:SetPoint('RIGHT', self.totHealthBar, 'RIGHT', -5, 0)
        self.totHealthValueText:SetTextColor(1, 1, 1)
        self.totManaPercentText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totManaPercentText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.totManaPercentText:SetPoint('LEFT', self.totManaBar, 'LEFT', 3+2*self.totManaBar.textOffset, 0)
        self.totManaPercentText:SetTextColor(1, 1, 1)
        self.totManaValueText = textFrame:CreateFontString(nil, 'OVERLAY')
        self.totManaValueText:SetFont(DFUI.Typography.face, mini.mana, "OUTLINE")
        self.totManaValueText:SetPoint('RIGHT', self.totManaBar, 'RIGHT', -5, 0)
        self.totManaValueText:SetTextColor(1, 1, 1)
    end

    local function place(region,frame,x,y,w,h)
        region:ClearAllPoints()
        region:SetPoint("TOPLEFT",frame,"TOPLEFT",x,-y)
        region:SetWidth(w)
        region:SetHeight(h)
    end

    local function symbol(tex,x,w,h)
        tex:SetTexture(party.path.."icons.tga")
        tex:SetTexCoord(x/128,(x+w)/128,1/64,(1+h)/64)
    end
    local function pvp(frame)
        if not frame or not frame.unit then return end
        local icon=_G[frame:GetName().."PVPIcon"]
        if not icon or not icon:IsShown() then return end
        local x,w,h=19,28,41
        if UnitIsPVPFreeForAll(frame.unit) then x,h=95,44
        elseif UnitFactionGroup(frame.unit)=="Horde" then x,w,h=49,44,44 end
        symbol(icon,x,w,h)
        icon:SetWidth(w*.6) icon:SetHeight(h*.6)
    end

    local function setBarArt(bar,path,r,g,b)
        if bar.partyPath~=path then
            bar.partyPath=path
            -- Keep cutout and prediction neutral so their user-selected tints survive.
            bar.fill:SetTexture(path)
            bar.fillUV(bar.fill,0,bar.max>0 and bar.val_/bar.max or 0)
        end
        local c=bar.baseColor
        if c[1]~=r or c[2]~=g or c[3]~=b then bar:SetFillColor(r,g,b,1) end
    end

    local function guardPartyButton(button,unit)
        if not button then return end
        button.dfuiCancelPartyPress=DFUI.GuardUnitPress(button,function()
            if not DFUI.editorHidesParty and not DFUI.raidHidesParty then return unit end
        end)
    end
    function Setup:PartyFramesSetup()
        PartyMemberFrame1:ClearAllPoints()
        PartyMemberFrame1:SetPoint("LEFT", UIParent, "LEFT", 10, 220)
        for i=1,4 do
            local base="PartyMemberFrame"..i
            local frame=_G[base]
            -- Native 1.12 already links each subsequent slot to the preceding
            -- pet (27 + 26 + 10 when hidden). Saved anchors are restored by Frames.
            guardPartyButton(frame,"party"..i)
            guardPartyButton(_G[base.."PetFrame"],"partypet"..i)
            frame:SetWidth(120) frame:SetHeight(53)
            frame:SetHitRectInsets(2,3,2,4)
            local border=frame:CreateTexture(nil,"ARTWORK")
            party.Border(border)
            place(border,frame,1,2,120,49)
            self.partyCustomBorders[i]=border
            local portrait=_G[base.."Portrait"]
            if portrait then place(portrait,frame,7,6,37,37) end
            local name=_G[base.."Name"]
            if name then
                place(name,frame,46,party.nameY,57,12)
                name:SetJustifyH("LEFT")
                name:SetDrawLayer("ARTWORK")
            end
            if type(UnitGroupRolesAssigned)=="function" then
                local role=frame:CreateTexture(nil,"OVERLAY")
                place(role,frame,103,5,12,12)
                role:Hide()
                frame.dfPartyRole=role
            end
            local leader=_G[base.."LeaderIcon"]
            if leader then
                symbol(leader,1,16,16)
                place(leader,frame,42,-10,16,16)
            end
            local master=_G[base.."MasterIcon"]
            if master then place(master,frame,24,-7,16,16) end
            local badge=_G[base.."PVPIcon"]
            if badge then
                badge:ClearAllPoints()
                badge:SetPoint("CENTER",frame,"TOPLEFT",14.4,-40.8)
                pvp(frame)
            end
            local disconnect=_G[base.."Disconnect"]
            if disconnect then
                disconnect:SetTexture(party.path.."disconnect.tga")
                place(disconnect,frame,-7,-5.5,64,64)
            end
            local status=_G[base.."Status"]
            if status then
                status:SetTexture(party.path.."frame.tga")
                status:SetTexCoord(1/256,121/256,116/256,165/256)
                place(status,frame,1,2,120,49)
            end
            local flash=frame:CreateTexture(nil,"ARTWORK")
            flash:SetTexture(party.path.."frame.tga")
            flash:SetTexCoord(123/256,237/256,116/256,163/256)
            flash:SetVertexColor(1,73/255,56/255)
            place(flash,frame,1,2,114,47)
            flash:Hide()
            self.partyFlash[i]=flash

            local hp=CreateStatusBar(frame,70,10)
            hp.fillUV=party.HealthUV
            hp:SetPoint("TOPLEFT",frame,"TOPLEFT",45,-19)
            hp:SetTextures(party.path.."health-tint.tga")
            setBarArt(hp,party.Health())
            hp.max=100
            self.partyHealthBars[i]=hp
            DFUI.predictBars["party"..i]=hp
            local mp=CreateStatusBar(frame,74,7)
            mp.fillUV=party.PowerUV
            mp:SetPoint("TOPLEFT",frame,"TOPLEFT",41,-30)
            mp:SetTextures(party.path.."power-tint.tga")
            setBarArt(mp,party.Power(0))
            mp.max=100
            self.partyManaBars[i]=mp

            local text=hp:CreateFontString(nil,"OVERLAY")
            text:SetFont(DFUI.Typography.face,party.textSize,"OUTLINE")
            text:SetPoint("CENTER",hp,"CENTER",0,party.textY)
            text:SetTextColor(1, 1, 1)
            self.partyHealthPercentTexts[i]=text

            local offline=frame:CreateTexture(nil,"ARTWORK")
            offline:SetTexture(party.path.."health-tint.tga")
            party.HealthUV(offline,0,1)
            offline:SetVertexColor(.78,.78,.78)
            place(offline,frame,45,19,70,10)
            offline:Hide()
            self.partyOfflineBgs[i]=offline
            local label=frame:CreateFontString(nil,"OVERLAY")
            label:SetFont(GetFontPath(DFUI:GetTempDB("Mini","frameFont")),party.textSize,"OUTLINE")
            label:SetPoint("CENTER",offline,"CENTER",0,party.textY)
            label:SetTextColor(.8, .8, .8)
            label:Hide()
            self.partyOfflineTexts[i]=label
        end
        -- Commit the swap only after all four replacements have been built.
        for i=1,4 do
            local base="PartyMemberFrame"..i
            _G[base.."HealthBar"]:Hide()
            _G[base.."ManaBar"]:Hide()
            if _G[base.."Texture"] then _G[base.."Texture"]:SetAlpha(0) end
        end
        -- FrameXML selects the correct faction and visibility, then we supply the atlas.
        hooksecurefunc("PartyMemberFrame_UpdatePvPStatus",function() pvp(this) end,true)
    end

    local fontPath = GetFontPath(DFUI:GetTempDB("Mini", "frameFont"))
    local function miniBar(bar, value, percent, current, maximum, hide, showMax, percentOnly, size, width, height)
        local pct = maximum > 0 and math.floor(current / maximum * 100) .. "%" or ""
        local text = maximum > 0 and (current .. (showMax and "/" .. maximum or "")) or ""
        if percentOnly then text, hide = pct, true end
        local left = DFUI.Typography.Bar(value, percent, text, hide and "" or pct,
            width - 6, height, size, fontPath)
        local centered = left == 0
        if value.dfCentered ~= centered then
            value.dfCentered = centered
            value:ClearAllPoints()
            if centered then value:SetPoint("CENTER", bar, "CENTER", bar.textOffset, 0)
            else value:SetPoint("RIGHT", bar, "RIGHT", -3, 0) end
        end
    end

    function Setup.UpdatePetTexts(hp,maxHP,mp,maxMP)
        local hide, showMax = configCache.noPetPercent, configCache.miniPetTextMaxShow
        miniBar(Setup.petHealthBar, Setup.healthValueText, Setup.healthPercentText,
            hp, maxHP, hide, showMax, false, mini.health, 69, 19)
        miniBar(Setup.petManaBar, Setup.manaValueText, Setup.manaPercentText,
            mp, maxMP, hide, showMax, false, mini.mana, 69, 7)
    end

    function Setup:RefreshTargetOfTarget(rebind)
        local hp, maxHP, status, mana, maxMana = 0, 0, "none", 0, 0
        if UnitExists("targettarget") and not U.PendingDeath(self,"targettarget")
            and not UnitIsDead("targettarget") and not UnitIsGhost("targettarget") then
            hp, maxHP, status = GetUnitRealHealth("targettarget")
            if status == "none" then hp, maxHP = 0, 0
            else mana, maxMana = UnitMana("targettarget"), UnitManaMax("targettarget") end
        end
        local health,power=self.totHealthBar,self.totManaBar
        if maxHP>0 then
            local instant=rebind or not health:IsShown()
            health:Show()
            health.max=maxHP
            health.val_=hp
            health:SetValue(hp,instant)
        else
            health:SetValue(0,true)
            health:Hide()
        end
        if maxMana>0 then
            local instant=rebind or not power:IsShown()
            power:Show()
            power.max=maxMana
            power.val_=mana
            power:SetValue(mana>0 and mana or .001,instant)
            local r,g,b=GetPowerColor(UnitPowerType("targettarget"))
            power:SetFillColor(r,g,b)
        else
            power:SetValue(0,true)
            power:Hide()
        end
        local hide, showMax = configCache.noTotPercent, configCache.miniTotTextMaxShow
        miniBar(self.totHealthBar, self.totHealthValueText, self.totHealthPercentText,
            hp, maxHP, hide, showMax, status == "percent", mini.health, 60, 13)
        miniBar(self.totManaBar, self.totManaValueText, self.totManaPercentText,
            mana, maxMana, hide, showMax, false, mini.mana, 60, 7)
    end

    local function partyText(fs, hp, maximum, hide)
        local text = ""
        if maximum > 0 then
            text = hide and (hp .. (configCache.miniPartyTextMaxShow and "/" .. maximum or ""))
                or math.floor(hp / maximum * 100) .. "%"
        end
        DFUI.Typography.Bar(fs, nil, text, "", 68, 12, party.textSize, fontPath)
    end

    function Setup:StateManagement()
        local function IsTargetOfTargetTaggedByOther()
            if not UnitExists("targettarget") or UnitIsPlayer("targettarget") then
                return false
            end
            return UnitIsTapped("targettarget") and not UnitIsTappedByPlayer("targettarget")
        end
        self.framesState.updateToTColor = function(self)
            if not UnitExists("targettarget") then
                Setup.totHealthBar:SetFillColor(0, 1, 0)
                return
            end
            if IsTargetOfTargetTaggedByOther() then
                Setup.totHealthBar:SetFillColor(0.5, 0.5, 0.5)
                return
            end
            if self.colorClass and UnitIsPlayer("targettarget") then
                local _, class = UnitClass("targettarget")
                local color = DFUI:GetClassColor(class)
                if color then
                    Setup.totHealthBar:SetFillColor(color.r, color.g, color.b)
                    return
                end
            end

            if self.colorReaction then
                local reaction = UnitReaction("player", "targettarget")
                if reaction then
                    if reaction >= 5 then
                        -- friendly (5+) - green
                        Setup.totHealthBar:SetFillColor(0, 1, 0)
                    elseif reaction >= 3 then
                        -- unfriendly and neutral (3-4) - yellow, same as the target frame
                        Setup.totHealthBar:SetFillColor(1, 1, 0)
                    else
                        -- hostile (1-2) - red
                        Setup.totHealthBar:SetFillColor(1, 0, 0)
                    end
                    return
                end
            end
            Setup.totHealthBar:SetFillColor(0, 1, 0)
        end

        self.framesState.updatePartyColors = function(self, index)
            for i = index or 1, index or 4 do
                if UnitExists("party" .. i) and Setup.partyHealthBars[i] then
                    local color
                    if self.colorClass then
                        local _,class=UnitClass("party"..i)
                        color=DFUI:GetClassColor(class)
                    end
                    setBarArt(Setup.partyHealthBars[i],party.Health(color))
                end
            end
        end
        self.framesState.updateAllColors = function(self)
            self:updateToTColor()
            self:updatePartyColors()
        end
    end

    function Setup:HookEvents()
        hooksecurefunc("TargetofTarget_Update", function()
            Setup.framesState:updateToTColor()
            if UnitExists("targettarget") then
                local fs = TargetofTargetFrame.name
                fs:SetText(AbbreviateName(UnitName("targettarget"), fs))
            end
        end, true)
    end

    function Setup:Run()
        self:KillBlizz()
        self:PetFrameSetup()
        self:PetFrameTexts()
        self:TargetOfTargetSetup()
        self:TargetOfTargetTexts()
        if useParty then
            self:PartyFramesSetup()
            party.active=true
        end
        self:StateManagement()
        self:HookEvents()
        self.RefreshPet(true)
        self:RefreshTargetOfTarget(true)
    end

    Setup:Run()

    -- callbacks
    local callbacks = {}

    callbacks.miniTextShow = function(value)
        if value then
            Setup.healthPercentText:Show()
            Setup.healthValueText:Show()
            Setup.manaPercentText:Show()
            Setup.manaValueText:Show()

            Setup.totHealthPercentText:Show()
            Setup.totHealthValueText:Show()
            Setup.totManaPercentText:Show()
            Setup.totManaValueText:Show()

            for _,label in ipairs(Setup.partyHealthPercentTexts) do label:Show() end
        else
            Setup.healthPercentText:Hide()
            Setup.healthValueText:Hide()
            Setup.manaPercentText:Hide()
            Setup.manaValueText:Hide()

            Setup.totHealthPercentText:Hide()
            Setup.totHealthValueText:Hide()
            Setup.totManaPercentText:Hide()
            Setup.totManaValueText:Hide()

            for _,label in ipairs(Setup.partyHealthPercentTexts) do label:Hide() end
        end
    end

    callbacks.miniDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Mini", "miniDarkMode")
        local miniColor = DFUI:GetTempDB("Mini", "miniColor")
        local r, g, b = miniColor[1] * (1 - intensity), miniColor[2] * (1 - intensity), miniColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        DFUI.Tweaks:TintMapTexture(PetFrameTexture, color[1], color[2], color[3])
        TargetofTargetTexture:SetVertexColor(color[1], color[2], color[3])

        for _,border in ipairs(Setup.partyCustomBorders) do
            border:SetVertexColor(color[1], color[2], color[3])
        end
    end

    callbacks.miniColor = function(value)
        local intensity = DFUI:GetTempDB("Mini", "miniDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        DFUI.Tweaks:TintMapTexture(PetFrameTexture, r, g, b)
        TargetofTargetTexture:SetVertexColor(r, g, b)

        for _,border in ipairs(Setup.partyCustomBorders) do
            border:SetVertexColor(r, g, b)
        end
    end

    callbacks.miniPetTextMaxShow = function(value)
        configCache.miniPetTextMaxShow = value
        configCache.lastUpdate = GetTime()
        Setup.RefreshPet()
    end

    callbacks.miniTotTextMaxShow = function(value)
        configCache.miniTotTextMaxShow = value
        configCache.lastUpdate = GetTime()
        Setup:RefreshTargetOfTarget()
    end

    callbacks.miniPartyTextMaxShow = function(value)
        configCache.miniPartyTextMaxShow = value
        configCache.lastUpdate = GetTime()
        for i = 1, 4 do
            if UnitExists('party' .. i) and Setup.partyHealthBars[i] then
                local health = UnitHealth('party' .. i)
                local maxHealth = UnitHealthMax('party' .. i)
                local noPartyPercentEnabled = DFUI:GetTempDB('Mini', 'noPartyPercent')
                partyText(Setup.partyHealthPercentTexts[i], health, maxHealth, noPartyPercentEnabled)
            end
        end
    end

    callbacks.noPetPercent = function(value)
        configCache.noPetPercent = value
        configCache.lastUpdate = GetTime()
        Setup.RefreshPet()
    end

    callbacks.noTotPercent = function(value)
        configCache.noTotPercent = value
        configCache.lastUpdate = GetTime()
        Setup:RefreshTargetOfTarget()
    end

    callbacks.noPartyPercent = function(value)
        configCache.noPartyPercent = value
        for i = 1, 4 do
            if UnitExists("party" .. i) and Setup.partyHealthBars[i] then
                local health = UnitHealth("party" .. i)
                local maxHealth = UnitHealthMax("party" .. i)
                Setup.partyHealthBars[i].max = maxHealth
                Setup.partyHealthBars[i]:SetValue(health)

                partyText(Setup.partyHealthPercentTexts[i], health, maxHealth, value)
            end
        end
    end

    callbacks.colorReaction = function(value)
        Setup.framesState.colorReaction = value
        Setup.framesState:updateAllColors()
    end

    callbacks.colorClass = function(value)
        Setup.framesState.colorClass = value
        Setup.framesState:updateAllColors()
    end

    -- 名字的字体由玩家设置，字效和颜色按角色表，不沿用客户端。
    local function nameText(label, size)
        label:SetFont(fontPath, size, "")
        DFUI.Typography.Shadow(label)
        label:SetTextColor(DFUI.Typography.Color("barName"))
    end

    callbacks.frameFont = function(value)
        fontPath = GetFontPath(value)
        Setup.RefreshPet()
        Setup:RefreshTargetOfTarget()
        callbacks.miniPartyTextMaxShow(configCache.miniPartyTextMaxShow)
        nameText(PetName, mini.name)
        nameText(TargetofTargetName, mini.name)
        for i,label in ipairs(Setup.partyOfflineTexts) do
            local partyName = getglobal("PartyMemberFrame" .. i .. "Name")
            if partyName then
                nameText(partyName, party.nameSize)
            end
            if label:IsShown() then
                DFUI.Typography.Bar(label,nil,label:GetText(),"",68,12,party.textSize,fontPath)
            end
        end
    end

    callbacks.petFrameScale = function(value)
        DFUI:ScaleFrame(PetFrame, value)
    end

    callbacks.partyFrameScale = function(value)
        for i = 1, 4 do
            DFUI:ScaleFrame(_G['PartyMemberFrame' .. i], value)
        end
    end

    callbacks.totFrameScale = function(value)
        DFUI:ScaleFrame(TargetofTargetFrame, value)
    end

    callbacks.cutoutColor = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.petManaBar then Setup.petManaBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.totHealthBar then Setup.totHealthBar:SetCutoutColor(value[1], value[2], value[3]) end
        if Setup.totManaBar then Setup.totManaBar:SetCutoutColor(value[1], value[2], value[3]) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetCutoutColor(value[1], value[2], value[3]) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetCutoutColor(value[1], value[2], value[3]) end
        end
    end

    callbacks.pulseColor = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.petManaBar then Setup.petManaBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.totHealthBar then Setup.totHealthBar:SetPulseColor(value[1], value[2], value[3]) end
        if Setup.totManaBar then Setup.totManaBar:SetPulseColor(value[1], value[2], value[3]) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetPulseColor(value[1], value[2], value[3]) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetPulseColor(value[1], value[2], value[3]) end
        end
    end

    callbacks.enablePulse = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetPulseAnimation(value) end
        if Setup.petManaBar then Setup.petManaBar:SetPulseAnimation(value) end
        if Setup.totHealthBar then Setup.totHealthBar:SetPulseAnimation(value) end
        if Setup.totManaBar then Setup.totManaBar:SetPulseAnimation(value) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetPulseAnimation(value) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetPulseAnimation(value) end
        end
    end

    callbacks.enableCutout = function(value)
        if Setup.petHealthBar then Setup.petHealthBar:SetCutoutAnimation(value) end
        if Setup.petManaBar then Setup.petManaBar:SetCutoutAnimation(value) end
        if Setup.totHealthBar then Setup.totHealthBar:SetCutoutAnimation(value) end
        if Setup.totManaBar then Setup.totManaBar:SetCutoutAnimation(value) end
        for i = 1, 4 do
            if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SetCutoutAnimation(value) end
            if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SetCutoutAnimation(value) end
        end
    end

    -- ═══ 小队刷新 ═══
    -- 抽成独立函数: 事件处理器和延迟重试帧共用。1.12 里 reload/进图后
    -- UnitExists("partyN") 可能已 true 而 UnitHealth/UnitHealthMax 仍返回 0,
    -- 只在 PLAYER_ENTERING_WORLD 跑一次且无重试, 会让"满血站桩的队友"血条永久消失。
    local pendingParty = {}
    local function PaintParty(index)
        if not index then
            for i in pairs(pendingParty) do pendingParty[i] = nil end
        end
        if not useParty or DFUI.raidHidesParty then return end
        local now = GetTime()
        if configCache.noPartyPercent == nil or (now - configCache.lastUpdate > 1) then
            configCache.noPartyPercent = DFUI:GetTempDB("Mini", "noPartyPercent")
            configCache.lastUpdate = now
        end
        local value = configCache.noPartyPercent
        for i = index or 1, index or 4 do
            local hpBar = Setup.partyHealthBars[i]
            local mpBar = Setup.partyManaBars[i]
            local pctText = Setup.partyHealthPercentTexts[i]
            local offBg,offText=Setup.partyOfflineBgs[i],Setup.partyOfflineTexts[i]
            local unit="party"..i
            local base="PartyMemberFrame"..i
            local exists,guid=DFUI_Libs.libunitscan.UnitExists(unit)
            local badge=_G[base].dfPartyRole
            if badge then
                local role=exists and DFUI_Libs.libunitscan.GroupRole(unit) or "NONE"
                if badge.dfRole~=role then party.Role(badge,role) badge.dfRole=role end
            end
            -- UnitExists also returns a GUID on supported clients. On stock
            -- 1.12 use the party member's name to detect a replacement.
            local member=exists and (guid or UnitName(unit))
            local replaced=member~=hpBar.partyMember
            hpBar.partyMember=member
            local offline=exists and not UnitIsConnected(unit)
            local ghost=exists and not offline and UnitIsGhost(unit)
            local dead=exists and not offline and (ghost or UnitIsDead(unit))
            local alive=exists and not offline and not dead
            local flash=Setup.partyFlash[i]
            if alive and UnitAffectingCombat and UnitAffectingCombat(unit) then flash:Show() else flash:Hide() end
            local lost=_G[base.."Disconnect"]
            if lost then
                if offline then lost:Show() else lost:Hide() end
            end
            if offline then offBg:Show() else offBg:Hide() end
            if offline or dead then
                local label=offline and (FRIENDS_LIST_OFFLINE or (chinese and "离线" or "Offline"))
                    or ghost and (GHOST or (chinese and "灵魂" or "Ghost"))
                    or DEAD or (chinese and "死亡" or "Dead")
                DFUI.Typography.Bar(offText,nil,label,"",68,12,party.textSize,fontPath)
                offText:Show()
            else offText:Hide() end

            local health=alive and UnitHealth(unit) or 0
            local maximum=alive and UnitHealthMax(unit) or 0
            -- Clear damage trails and incoming heals only for a replacement
            -- or invalid slot. A roster notification can leave the unit intact.
            if replaced or maximum<=0 then
                hpBar:SuppressCutout()
                if hpBar.predict then hpBar:SetPrediction(0) end
            end
            local portrait=_G[base.."Portrait"]
            if portrait then
                if SetDesaturation and portrait.dfPartyOffline~=offline then
                    SetDesaturation(portrait,offline and 1 or nil)
                    portrait.dfPartyOffline=offline
                end
                _G[base].unitHPPercent=maximum>0 and health/maximum or 0
                if health<=0 or health*5>maximum then portrait:SetAlpha(1) end
                if ghost then portrait:SetVertexColor(.2,.2,.75)
                elseif dead then portrait:SetVertexColor(.35,.35,.35)
                elseif health>0 and health*5<=maximum then portrait:SetVertexColor(1,0,0)
                else portrait:SetVertexColor(1,1,1) end
            end
            if maximum>0 then
                local fresh=replaced or not hpBar:IsShown()
                hpBar:Show()
                hpBar.max=maximum
                hpBar:SetValue(health,fresh or health==0)
                if fresh and DFUI.RefreshPrediction then DFUI.RefreshPrediction(unit) end
                local maxMana=UnitManaMax(unit)
                if maxMana>0 then
                    local kind=UnitPowerType(unit)
                    local changed=replaced or mpBar.partyPower~=kind or not mpBar:IsShown()
                    if changed then mpBar:SuppressCutout() end
                    mpBar.partyPower=kind
                    setBarArt(mpBar,party.Power(kind))
                    mpBar:Show()
                    mpBar.max=maxMana
                    mpBar:SetValue(UnitMana(unit),changed)
                else mpBar:Hide() end
                partyText(pctText,health,maximum,value)
            else
                hpBar:Hide() mpBar:Hide()
                partyText(pctText,0,0,value)
            end
        end
    end

    local f = CreateFrame("Frame")
    local painting, FlushParty
    local function RefreshParty(index)
        -- Only a recursive event raised by a paint hook needs a later pass.
        if painting then
            pendingParty[index or "all"] = true
            f:SetScript("OnUpdate", FlushParty)
            return
        end
        painting = true
        local ok,err = pcall(PaintParty,index)
        painting = nil
        if not ok then error(err,0) end
    end
    DFUI.RefreshMiniParty=function()
        RefreshParty()
        Setup.framesState:updatePartyColors()
    end

    -- 在场队友的 UnitHealthMax 是否已经就绪(没组队 = 天然就绪)
    local function PartyDataReady()
        for i = 1, 4 do
            if UnitExists("party" .. i) and UnitHealthMax("party" .. i) <= 0 then
                return false
            end
        end
        return true
    end

    -- 延迟重试帧: 每 0.5s 补跑一次 RefreshParty, 直到数据就绪或超过 8s 放弃。
    -- 不能只跑固定几轮: 站桩时队友血量数值不变, 不会有任何 UNIT_HEALTH 来兜底,
    -- 一旦 PEW 那一次撞上"数据没就绪"就永久空条 —— 这正是"站桩 rl 才出问题、
    -- 战斗中 rl 没事(数值在变, 会自己冲掉错误状态)"的由来。
    local partyRetry = CreateFrame("Frame")
    partyRetry:Hide()
    partyRetry.elapsed = 0
    partyRetry.nextAt = 0.5
    partyRetry:SetScript("OnUpdate", function()
        this.elapsed = this.elapsed + (arg1 or 0)   -- 1.12: OnUpdate 的 elapsed 在全局 arg1
        if this.elapsed < this.nextAt then return end
        this.nextAt = this.elapsed + 0.5

        RefreshParty()
        if Setup.framesState then Setup.framesState:updatePartyColors() end

        if PartyDataReady() or this.elapsed > 8 then
            this:Hide()
            DFUI.activeScripts["MiniPartyRetry"] = false
        end
    end)
    local function ArmPartyRetry()
        partyRetry.elapsed = 0
        partyRetry.nextAt = 0.5
        partyRetry:Show()
        DFUI.activeScripts["MiniPartyRetry"] = true
    end
    DFUI.activeScripts["MiniPartyRetry"] = false

    local partyIndex = {party1=1, party2=2, party3=3, party4=4}
    local leavingWorld
    local batch = {}
    FlushParty = function()
        f:SetScript("OnUpdate", nil)
        if pendingParty.all then
            RefreshParty()
            if Setup.framesState then Setup.framesState:updatePartyColors() end
            return
        end
        if pendingParty.colors then
            pendingParty.colors = nil
            if Setup.framesState then Setup.framesState:updatePartyColors() end
        end
        -- Drain before painting. A hook can queue the very same unit again.
        for i=1,4 do batch[i],pendingParty[i]=pendingParty[i],nil end
        for index=1,4 do
            if batch[index] and not DFUI.raidHidesParty then
                RefreshParty(index)
                Setup.framesState:updatePartyColors(index)
            end
        end
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    -- 上限事件不能少: reload 后 UnitHealthMax 先返回 0、稍后才补真值, 而补真值时
    -- 发的是 UNIT_MAXHEALTH 而不是 UNIT_HEALTH。不听就没有重绘时机, 条会停在 0 宽。
    -- 注意能量/怒气的上限走各自独立的事件, 不会发 UNIT_MAXMANA
    local resources = {
        UNIT_HEALTH=true, UNIT_MANA=true, UNIT_ENERGY=true, UNIT_RAGE=true, UNIT_FOCUS=true,
        UNIT_MAXHEALTH=true, UNIT_MAXMANA=true, UNIT_MAXRAGE=true, UNIT_MAXENERGY=true,
        UNIT_MAXFOCUS=true, UNIT_DISPLAYPOWER=true, UNIT_FLAGS=true
    }
    for name in pairs(resources) do f:RegisterEvent(name) end
    f:RegisterEvent("PARTY_MEMBERS_CHANGED")
    if useParty and type(UnitGroupRolesAssigned)=="function" then
        pcall(f.RegisterEvent,f,"PLAYER_ROLES_ASSIGNED")
        pcall(f.RegisterEvent,f,"ROLE_CHANGED_INFORM")
    end
    f:RegisterEvent("PARTY_MEMBER_ENABLE")
    f:RegisterEvent("PARTY_MEMBER_DISABLE")
    f:RegisterEvent("PLAYER_TARGET_CHANGED")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_ALIVE")
    f:RegisterEvent("PLAYER_UNGHOST")
    f:RegisterEvent("UNIT_TARGET")
    f:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
    f:SetScript("OnEvent", function()
        if event == "PLAYER_LEAVING_WORLD" then
            leavingWorld = true
            f:SetScript("OnUpdate", nil)
            for i in pairs(pendingParty) do pendingParty[i] = nil end
            partyRetry:Hide()
            DFUI.activeScripts["MiniPartyRetry"] = false
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then leavingWorld = nil end
        if event == "PLAYER_TARGET_CHANGED" then
            if Setup.totHealthBar then Setup.totHealthBar:SuppressCutout() end
            if Setup.totManaBar then Setup.totManaBar:SuppressCutout() end
        elseif event == "UPDATE_SHAPESHIFT_FORMS" then
            if Setup.totHealthBar then Setup.totHealthBar:SuppressCutout() end
            if Setup.totManaBar then Setup.totManaBar:SuppressCutout() end
            for i = 1, 4 do
                if Setup.partyHealthBars[i] then Setup.partyHealthBars[i]:SuppressCutout() end
                if Setup.partyManaBars[i] then Setup.partyManaBars[i]:SuppressCutout() end
            end
        end

        if leavingWorld then return end
        if useParty and (event == "PLAYER_ENTERING_WORLD" or event == "PARTY_MEMBERS_CHANGED") then
            local changed = event == "PARTY_MEMBERS_CHANGED"
            RefreshParty()
            if changed then
                -- Class tokens may still refer to the old roster until the next frame.
                pendingParty.colors = true
                f:SetScript("OnUpdate", FlushParty)
            elseif Setup.framesState then
                Setup.framesState:updatePartyColors()
            end
            ArmPartyRetry()
        elseif useParty and (event=="PLAYER_ROLES_ASSIGNED" or event=="ROLE_CHANGED_INFORM") then
            RefreshParty()
        elseif useParty and (event=="PARTY_MEMBER_ENABLE" or event=="PARTY_MEMBER_DISABLE") then
            local index=partyIndex[arg1] or tonumber(arg1)
            if not partyIndex["party"..tostring(index)] then index=nil end
            RefreshParty(index)
            Setup.framesState:updatePartyColors(index)
        elseif useParty and resources[event] and not DFUI.raidHidesParty then
            local index = partyIndex[arg1]
            if arg1=="target" and (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_FLAGS")
                and GetNumPartyMembers()>0 then
                index=partyIndex[DFUI.ResolveToTrueUnit("target")]
            end
            if index then
                RefreshParty(index)
                if Setup.framesState then Setup.framesState:updatePartyColors(index) end
            end
        end
        local life=U.PlayerLife(Setup,event)
        local rebind=event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_TARGET_CHANGED"
            or (event=="UNIT_TARGET" and arg1=="target")
        if rebind or (life and UnitIsUnit("player","targettarget")) or (resources[event] and (arg1=="targettarget" or (arg1 and
            (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_FLAGS")
            and UnitIsUnit(arg1,"targettarget")))) then
            Setup:RefreshTargetOfTarget(rebind)
            Setup.framesState:updateToTColor()
        end
        -- 不再 UnregisterEvent("PLAYER_ENTERING_WORLD"):
        -- 每次进图/切实例都要重刷一遍, 单次机会正是 reload 后条丢失的直接原因
    end)

    -- execute callbacks
    DFUI:NewCallbacks("Mini", callbacks)
    local key="Colors_colorRefresh_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],function()
        RefreshParty()
        Setup.framesState:updatePartyColors()
    end)
end)
