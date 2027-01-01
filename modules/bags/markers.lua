local I=DFUI.Inventory
I.glowing={}
-- Dragonflight 10.1, UiTextureAtlas 202. Spellbook already ships this whole sheet.
local sheet=DFUI:GetInfoOrCons("tex").."panels\\spellbook_retail_bags.tga"
local function glow(x,y) return {x/512,(x+39)/512,y/256,(y+39)/256} end
local glows={glow(209,133),glow(399,1),glow(358,1),glow(209,92),
             glow(93,214),glow(317,1),glow(440,1)}

-- Read indexed objectives without changing the player's selected quest.
local function objectives()
    local names={}
    if not (GetNumQuestLogEntries and GetQuestLogTitle and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard) then
        return names
    end
    for i=1,GetNumQuestLogEntries() do
        local title,_,_,header=GetQuestLogTitle(i)
        if title and not header then
            for j=1,GetNumQuestLeaderBoards(i) or 0 do
                local text,kind=GetQuestLogLeaderBoard(j,i)
                if text and (kind=="item" or kind=="object") then
                    text=string.gsub(text,"：",":")
                    local _,_,name=string.find(text,"^%s*(.-)%s*:%s*%d+%s*/%s*%d+%s*$")
                    if name and name~="" then names[name]=true end
                end
            end
        end
    end
    return names
end

function I:NewItemGlow(quality)
    return sheet,glows[quality] or glows[1]
end

local function overlay(btn,file,width,height,anchor,x,y)
    local tex=btn:CreateTexture(nil,"OVERLAY")
    if file then tex:SetTexture(I.art..file..".tga") end
    tex:SetWidth(width)
    tex:SetHeight(height)
    tex:SetPoint(anchor,btn,anchor,x,y)
    tex:Hide()
    return tex
end

function I:CreateMarkers(w,btn)
    if w==self.pack then
        btn.newGlow=overlay(btn,nil,39,39,"CENTER",0,0)
        btn.newGlow:SetBlendMode("ADD")
        btn.flash=overlay(btn,nil,90,90,"CENTER",0,0)
        btn.flash:SetTexture(sheet)
        btn.flash:SetTexCoord(1/512,91/512,1/256,91/256)
        btn.flash:SetBlendMode("ADD")
        btn.junk=overlay(btn,"junkcoin",20,18,"TOPLEFT",1,0)
    end
    btn.questFrame=overlay(btn,"quest-frame",36,36,"CENTER",0,0)
    btn.questFrame:SetVertexColor(1,.78,.13)
    btn.quest=overlay(btn,nil,18,18,"BOTTOMLEFT",0,0)
    btn.quest:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
end

-- 1.12 supplies localized tooltip lines instead of per-slot quest and
-- hasNoValue fields. Reuse one hidden scanner, never touch GameTooltip.
function I:ItemHints(item)
    if not item or not (ITEM_STARTS_QUEST or ITEM_UNSELLABLE) then return end
    self.hints=self.hints or {}
    local info=self.hints[item]
    if not info then
        local tip=DFUI_Libs.libtipscan:GetScanner("InventoryHints")
        tip:SetHyperlink(item)
        if (tip:NumLines() or 0)<1 then return end
        info={starter=ITEM_STARTS_QUEST and tip:FindText(ITEM_STARTS_QUEST,true),
            unsellable=ITEM_UNSELLABLE and tip:FindText(ITEM_UNSELLABLE,true)}
        self.hints[item]=info
    end
    return info
end

local function animate(btn,age)
    btn.newGlow:SetAlpha(.2+1.6*math.abs(math.mod(age,1)-.5))
    if age<.6 then
        btn.flash:SetAlpha(.66*(1-age/.6)^2)
        btn.flash:Show()
    else btn.flash:Hide() end
end

-- One clock for all visible highlights. Never rescan the inventory on a pulse.
function I:Pulse(dt)
    self.pulseTime=(self.pulseTime or 0)+dt
    if self.pulseTime<.033 then return end
    for btn,mark in pairs(self.glowing) do
        mark.age=(mark.age or 0)+self.pulseTime
        animate(btn,mark.age)
    end
    self.pulseTime=0
end

local function hideGlow(self,btn)
    self.glowing[btn]=nil
    btn.newGlow:Hide()
    btn.flash:Hide()
end

function I:DismissNewItem(btn)
    local s=btn.record
    local marks=self.fresh[s.id]
    local key=s.bag..":"..s.slot
    if marks and marks[key]==self.glowing[btn] then
        marks[key]=nil
        if not next(marks) then self.fresh[s.id]=nil end
    end
    hideGlow(self,btn)
end

function I:PaintMarkers(w,btn,s)
    if not w.archive and not self.questItems then self.questItems=objectives() end
    local active=s.icon and not w.archive and self.questItems[s.name]
    local hints=not w.archive and not s.unresolved and self:ItemHints(s.item)
    local starter=hints and hints.starter and not active
    if starter then btn.quest:Show() else btn.quest:Hide() end
    if not starter and (active or s.group==1) then btn.questFrame:Show() else btn.questFrame:Hide() end
    if w~=self.pack then return end
    local sell,unknown
    if s.quality==0 and s.id and MerchantFrame and MerchantFrame:IsVisible() then
        sell,unknown=self:CanSellJunk(s.link,s.bag)
    end
    btn.unknownPrice:SetText(unknown and "?" or "")
    if sell then btn.junk:Show() else btn.junk:Hide() end

    local marks=self:Option("markNew") and self.fresh[s.id]
    local mark=marks and marks[s.bag..":"..s.slot]
    if mark and mark.item==s.item then
        local path,uv=self:NewItemGlow(s.quality)
        if not btn.newGlowUV then btn.newGlow:SetTexture(path) end
        if uv~=btn.newGlowUV then
            btn.newGlowUV=uv
            btn.newGlow:SetTexCoord(unpack(uv))
        end
        self.glowing[btn]=mark
        btn.newGlow:Show()
        animate(btn,mark.age or 0)
    else
        hideGlow(self,btn)
    end
end
