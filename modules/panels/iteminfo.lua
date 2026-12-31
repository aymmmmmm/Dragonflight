-- Shared by paper doll, inspect and tooltip. Vanilla GetItemInfo field 4 is required level.
setfenv(1,DFUI:GetEnv())
local T=DFUI.ItemInfo
DFUI:NewDefaults("Character",{
    showItemLevel={true,"checkbox",nil,nil,"面板美化",2,"角色、观察和鼠标提示显示装等与评分","角色和观察窗口另显示附魔。鼠标提示只对玩家显示平均装等和装备评分。"},
})

function T:Level(id)
    if not id or id<=0 then return end
    local pending=false
    if type(GetItemStatsField)=="function" then
        local ok,n=pcall(GetItemStatsField,id,"itemLevel")
        if ok and type(n)=="number" and n>0 then return n end
        pending=true
    end
    if type(GetItemLevel)=="function" then
        local ok,n=pcall(GetItemLevel,id)
        if ok and type(n)=="number" and n>0 then return n end
        pending=true
    end
    -- An older LibItem_Level may still have the pre-OCTO value for this ID.
    local page=self.pages[math.floor(id/64)]
    local index=math.mod(id,64)*2+1
    local n=page and tonumber(string.sub(page,index,index+1),16)
    if (not n or n<=0) and type(LibItem_Level)=="table" then n=LibItem_Level[id] end
    if type(n)=="number" and n>0 then return n,pending end
    return nil,true
end

function T:Effect(link)
    local _,_,value=string.find(link or "","item:%d+:(%d+)")
    local id=tonumber(value)
    if id and id>0 then
        return self.enchants[id] or ("#"..id),self.stones[id],self.enchantOriginal[id]
    end
end

local colors={[0]={.62,.62,.62},{1,1,1},{.12,1,0},{0,.44,.87},{.64,.21,.93},{1,.5,0},{.9,.8,.5}}
function T:Color(q)
    if q and GetItemQualityColor then
        local r,g,b=GetItemQualityColor(q)
        if r and g and b then return r,g,b end
    end
    return unpack(colors[q] or colors[1])
end

-- S_ItemTip 1.2 ScanUnit weights. This score is not a mean of item levels.
local scale={[0]=1,.25,.6,.85,1,1.3}
local weights={1,.5625,.75,0,1,.5625,.75,.75,.75,.75,.5625,.5625,.5625,.5625,.5625}
local function weight(i,hunter,equip)
    if i==16 then
        if equip=="INVTYPE_2HWEAPON" then return hunter and 1 or 2.6836 end
        return hunter and .5 or 1.6836
    end
    if i==17 then return hunter and .5 or 1 end
    if i==18 then return hunter and 2 or .3164 end
    return weights[i]
end

function T:Scan(unit)
    local snap={unit=unit,count=0,total=0}
    local _,class=UnitClass(unit)
    local sum,score,unrated=0,0,false
    for i=1,19 do
        local link=GetInventoryItemLink(unit,i)
        local id=tonumber(DFUI.Inventory:ItemId(link))
        local q=GetInventoryItemQuality and GetInventoryItemQuality(unit,i)
        if id then
            local _,_,item=string.find(link,"(item:[^|]+)")
            local name,_,quality,_,_,_,_,equip=GetItemInfo(item)
            local _,_,label=string.find(link,"%[(.-)%]")
            local s={quality=q or quality,name=name or label}
            snap[i]=s
            if i~=4 and i~=19 then
                snap.total=snap.total+1
                s.effect,s.stone=self:Effect(link)
                local level,wait=self:Level(id)
                s.level=level
                if wait or not name or not s.quality then snap.pending=true end
                if not s.quality or (i==16 and (not equip or equip=="")) then
                    unrated=true
                    snap.pending=true
                end
                if level then
                    sum=sum+level
                    snap.count=snap.count+1
                    score=score+level*(scale[s.quality] or 1)*weight(i,class=="HUNTER",equip)
                end
            end
        elseif q or (GetInventoryItemTexture and GetInventoryItemTexture(unit,i)) then
            snap[i]={quality=q}
            if i~=4 and i~=19 then snap.pending=true snap.total=snap.total+1 end
        end
    end
    if snap.count>0 then
        snap.average=string.format("%.1f",sum/snap.count)
        if snap.count==snap.total and not unrated and class then
            snap.score=string.format("%.1f",score/17*1.355)
        end
    end
    return snap
end

-- Keep missing levels distinct from missing quality / weapon metadata.
function T:LevelText(snap,inspect)
    if snap.total==0 then return "" end
    if snap.count==0 then return inspect and "平均装等  —" or "—" end
    local value=snap.average
    if inspect then value="|cffffd46b平均装等|r "..value end
    if snap.count<snap.total then
        return value..(inspect and "    |cffffd46b已识别 " or " · ")..snap.count.."/"..snap.total..(inspect and "|r" or "")
    end
    if not inspect then return value end
    return value.."    |cffffd46b评分|r "..(snap.score or "—")
end

local function decorate(slot)
    local f=CreateFrame("Frame",nil,slot)
    f:SetAllPoints(slot)
    local text=f:CreateFontString(nil,"OVERLAY")
    DFUI.Typography.Count(text)
    text:SetPoint("BOTTOM",slot,"BOTTOM",0,3)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetTexture(0,0,0,.82)
    bg:SetPoint("TOPLEFT",text,"TOPLEFT",-2,0)
    bg:SetPoint("BOTTOMRIGHT",text,"BOTTOMRIGHT",2,0)
    local edge=f:CreateTexture(nil,"ARTWORK")
    edge:SetPoint("TOPLEFT",slot,"TOPLEFT",2,-2)
    edge:SetWidth(14)
    edge:SetHeight(14)
    edge:Hide()
    slot.dfEffectEdge=edge
    local effect=f:CreateTexture(nil,"OVERLAY")
    effect:SetWidth(12)
    effect:SetHeight(12)
    effect:SetPoint("CENTER",edge,"CENTER",0,0)
    slot.dfLevel,slot.dfLevelBG,slot.dfEffect=text,bg,effect
    text:Hide()
    bg:Hide()
    effect:Hide()
end

-- Empty equipment slots use full-size native artwork, even when quality is hidden.
local function slotIcon(button,equipped)
    local icon=button.dfDollIcon
    if not icon then return end
    if equipped then DFUI.ItemArt.Icon(icon) else icon:SetTexCoord(0,1,0,1) end
end

local function paint(button,s,show,border)
    slotIcon(button,s)
    local quality=s and s.quality
    local r,g,b=T:Color(quality)
    DFUI.ItemArt.Equipment(button,border and quality)
    if show and s and s.level then
        button.dfLevel:SetText(tostring(s.level))
        -- 只提亮稀有和史诗的装等数字，品质框及物品提示仍使用原色。
        if quality==3 or quality==4 then
            r,g,b=r+(1-r)*.52,g+(1-g)*.52,b+(1-b)*.52
        end
        button.dfLevel:SetTextColor(r,g,b)
        button.dfLevel:Show()
        button.dfLevelBG:Show()
    else
        button.dfLevel:Hide()
        button.dfLevelBG:Hide()
    end
    if show and s and s.effect then
        button.dfEffect:SetTexture(s.stone and "Interface\\Icons\\INV_Misc_Gem_Sapphire_02" or "Interface\\Icons\\Trade_Engraving")
        DFUI.ItemArt.Icon(button.dfEffect)
        if s.stone then button.dfEffectEdge:SetTexture(.58,.92,1,1)
        else button.dfEffectEdge:SetTexture(1,.87,.51,1) end
        button.dfEffectEdge:Show()
        button.dfEffect:Show()
    else
        button.dfEffectEdge:Hide()
        button.dfEffect:Hide()
    end
end

function T:Enabled()
    return self.showLevels~=false and DFUI:GetTempDB("Character","showItemLevel")~=false
end

function T:List(snap)
    if not snap then return end
    if snap.count==0 then GameTooltip:AddLine(DFUI.L("暂无可用的装备信息，无法计算平均物品等级。"),1,.82,0,1) end
    for i=1,19 do
        local s=snap[i]
        if s and s.name and i~=4 and i~=19 then
            local r,g,b=self:Color(s.quality)
            if s.quality==3 or s.quality==4 then
                r,g,b=r+(1-r)*.48,g+(1-g)*.48,b+(1-b)*.48
            end
            GameTooltip:AddDoubleLine(s.name,tostring(s.level or DFUI.L("未知")),r,g,b,1,.83,.42)
            if s.effect then
                GameTooltip:AddLine("    "..(s.stone and DFUI.L("宝石  ") or DFUI.L("附魔  "))..s.effect,.4,1,.4)
            end
        end
    end
    GameTooltip:Show()
end

function T:Bind(paper,inspect)
    if not paper or paper.dfEquipment then return end
    local f=CreateFrame("Frame",nil,paper)
    paper.dfEquipment=f
    local buttons={}
    for i,name in ipairs(DFUI.Equipment.slots) do
        local b=_G[(inspect and "Inspect" or "Character")..name.."Slot"]
        if b then decorate(b) buttons[i]=b end
    end
    if inspect then
        f.summary=f:CreateFontString(nil,"OVERLAY")
        DFUI.Typography.Apply(f.summary,"count")
        f:SetWidth(208)
        local shade=f:CreateTexture(nil,"BACKGROUND")
        shade:SetTexture(0,0,0,.16)
        shade:SetAllPoints(f)
        f.shade=shade
        f:SetHeight(18)
        if paper.dfLayout then f:SetPoint("CENTER",paper.dfLayout,"TOP",0,-51)
        else f:SetPoint("TOP",InspectFrame,"TOP",-10,-73) end
        f.summary:SetPoint("CENTER",f,"CENTER",0,0)
        f:SetFrameLevel(paper:GetFrameLevel()+4)
        f:SetScript("OnEnter",function()
            GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.L("已穿戴装备"),1,.82,0)
            T:List(f.snap)
        end)
        f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    local function refresh()
        local unit=inspect and (InspectFrame.unit or "target") or "player"
        local show=T:Enabled()
        local snap
        if not inspect or (UnitExists(unit) and UnitIsPlayer(unit)) then snap=T:Scan(unit) end
        snap=snap or {total=0,count=0}
        local borders=T.borders
        if borders==nil then borders=DFUI:GetTempDB("Character","showItemRarity")~=false end
        for i,b in pairs(buttons) do paint(b,snap[i],show,borders) end
        if inspect then
            if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
            f.snap=snap
            local visible=show and snap.total>0
            f:EnableMouse(visible)
            f.summary:SetText(visible and T:LevelText(snap,true) or "")
            if visible then f.shade:Show() else f.shade:Hide() end
        else
            T.player=snap
            if CharacterAmmoSlot and CharacterAmmoSlot.qualityBorder then
                local ammo=CharacterAmmoSlot
                local q=GetInventoryItemQuality("player",ammo:GetID())
                slotIcon(ammo,q or GetInventoryItemTexture("player",ammo:GetID()))
                DFUI.ItemArt.Equipment(ammo,borders and q)
            end
            if DFUI.Equipment.onLevels then DFUI.Equipment.onLevels() end
        end
        return snap.pending or (inspect and snap.total==0)
    end
    -- Re-read the current unit on each retry. Never reuse a previous target's rows.
    local delay,attempt
    function f:Update()
        attempt=0
        if not paper:IsVisible() then delay=nil return end
        local pending=refresh()
        delay=(pending or inspect) and .2 or nil
    end
    f:SetScript("OnUpdate",function()
        if not delay then return end
        delay=delay-arg1
        if delay<=0 then
            attempt=attempt+1
            local pending=refresh()
            delay=(pending or (inspect and attempt<2)) and attempt<5 and .4 or nil
        end
    end)
    HookScript(paper,"OnShow",function() f:Update() end)
    f:RegisterEvent("UNIT_INVENTORY_CHANGED")
    if inspect then
        f:RegisterEvent("PLAYER_TARGET_CHANGED")
        f:RegisterEvent("INSPECT_READY")
        HookScript(InspectFrame,"OnShow",function() f:Update() end)
    else f:RegisterEvent("PLAYER_ENTERING_WORLD") end
    f:SetScript("OnEvent",function()
        if event~="UNIT_INVENTORY_CHANGED" or arg1==(inspect and (InspectFrame.unit or "target") or "player") then
            f:Update()
        end
    end)
    f:Update()
end

DFUI.Tweaks:Login(function()
    if IsAddOnLoaded("S_ItemTip") or SlashCmdList["SITEMINSPECT"] then return end
    local function inspect(msg)
        if msg=="target" then
            if UnitExists("target") and UnitIsPlayer("target") then InspectUnit("target")
            else DFUI.Inventory:Message("请先选择要观察的玩家") end
        elseif not PaperDollFrame:IsVisible() then ToggleCharacter("PaperDollFrame") end
    end
    DFUI.Tweaks:RegisterCommand({"/si","/siteminspect"},"DFUIITEMINSPECT",inspect,true)
end)
