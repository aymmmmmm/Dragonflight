-- Offline Lua 5.0.3. Reuse the TOC loader and the frame mock only.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local file=assert(io.open("modules/ui/itemcompare.lua","r"))
for key in string.gfind(file:read("*a"),"INVTYPE_[A-Z0-9]+") do setglobal(key,key) end
file:close()
local shift,slot,side,missing=true,INVTYPE_FINGER,20
function IsShiftKeyDown() return shift end
function GetCursorPosition() return side,0 end
function GetScreenWidth() return 1366 end
function GetInventorySlotInfo(name) return name end
local function tip(name)
    local t=CreateFrame("GameTooltip",name)
    local text=CreateFrame("FontString",name.."TextLeft1")
    function text:GetText() return slot end
    function t:NumLines() return 1 end
    function t:GetPoint() return "TOPLEFT",UIParent end
    function t:SetInventoryItem(unit,id)
        assert(unit=="player")
        self.slot=id
        return id~=missing
    end
    return t
end
GameTooltip=tip("GameTooltip")
ShoppingTooltip1,ShoppingTooltip2=tip("ShoppingTooltip1"),tip("ShoppingTooltip2")
run("ItemCompare")
local worker=frames[table.getn(frames)]
local a,b=ShoppingTooltip1,ShoppingTooltip2
local function step() call(worker,"OnUpdate",.11) end
step()
assert(a.slot=="Finger0Slot" and b.slot=="Finger1Slot" and b.anchorTarget==a)
side,slot=1290,INVTYPE_WEAPON
step()
assert(a.slot=="MainHandSlot" and b.slot=="SecondaryHandSlot" and a.anchorPoint=="BOTTOMRIGHT")
slot=INVTYPE_HEAD
step()
assert(a.slot=="HeadSlot" and not b:IsShown())
GameTooltip:Hide()
AtlasLootTooltip2=tip("AtlasLootTooltip2")
slot,missing=INVTYPE_TRINKET,"Trinket0Slot"
step()
assert(not a:IsShown() and b:IsShown() and b.anchorTarget==AtlasLootTooltip2)
shift=false
step()
assert(not a:IsShown() and not b:IsShown())
log("PASS: equipment comparison, rings, weapons, single slots, missing items and Shift release")
