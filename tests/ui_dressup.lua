-- Lua 5.0.3. Optional second argument: the client's original DressUpFrame.lua.
local log=print
local f=assert(io.open("tests/ui_interaction.lua","r"))
local src=f:read("*a")
f:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local root=CreateFrame("Frame","DressUpFrame",UIParent)
root:Hide()
for _,name in ipairs({"TitleText","Portrait","DescriptionText","ResetButton","CancelButton","CloseButton"}) do
    CreateFrame("Button","DressUpFrame"..name,root)
end
GameTooltip=CreateFrame("Frame")
local model=CreateFrame("DressUpModel","DressUpModel",root)
local left=CreateFrame("Button","DressUpModelRotateLeftButton",model)
CreateFrame("Button","DressUpModelRotateRightButton",model)
local function rotate() end
left:SetScript("OnClick",rotate)
model:SetScript("OnUpdate",rotate)
model:SetWidth(434)
model.rotation=.61
function model:GetFacing() return self.rotation end
function model:SetFacing(angle) self.rotation=angle end
function model:SetPosition(x) self.zoom=x end
function model:SetUnit(unit) assert(unit=="player") end
function model:TryOn(item) self.tried=item return "native" end
function model:Dress() self.tried=nil end
DressUpFrameResetButton:SetScript("OnClick",function() model:Dress() end)
local other=CreateFrame("Frame")
other:Hide()
function GetUIPanel(area)
    if area=="left" then return root end
    if area=="center" then return other end
end
UpdateUIPanelPositions=noop
function ShowUIPanel(w) w:Show() call(w,"OnShow") end
function UnitClass() return "Warrior","WARRIOR" end
function MouseIsOver() return false end
function GetInventoryItemLink(unit,id)
    assert(unit=="player")
    if id==16 or id==17 then return "|cffffffff|Hitem:"..id..":0:0:0|h[Test]|h|r" end
end
local slots={[16]="INVTYPE_WEAPON",[17]="INVTYPE_SHIELD",[20]="INVTYPE_2HWEAPON",[21]="INVTYPE_CHEST"}
local ready=false
function GetItemInfo(item)
    local id=tonumber(item) or tonumber(DFUI.Inventory:ItemId(item))
    if not slots[id] or (id==21 and not ready) then return end
    return "Item"..id,"item:"..id,2,1,"",nil,1,slots[id],"Icon"..id
end
if arg[2] then
    strfind,gsub=string.find,string.gsub
    dofile(arg[2])
end
run("DressUp")
local bg,side,toggle=DFUI_DressUpBg,DFUI_DressUpDetails,DFUI_DressUpToggle
-- The generic frame stub toggles visibility without dispatching OnShow.
local show=side.Show
function side:Show()
    local visible=self:IsVisible()
    show(self)
    if not visible and self:IsVisible() then call(self,"OnShow") end
end
local right=462
function bg:GetRight() return right end
UIParent:SetWidth(1366)
local function has(key)
    for _,row in ipairs(frames) do
        if row.parent==side and row.item==key then return row end
    end
end
if arg[2] then DressUpItemLink("|cff00ff00|Hitem:20:0:0:0|h[Test]|h|r")
else ShowUIPanel(root) assert(model:TryOn(20)=="native") end
assert(model.tried and tonumber(model.tried)==20)
assert(bg.width==450 and bg.height==545 and side.width==313 and side.height==473)
local help=DressUpFrameDescriptionText:GetText()
assert(help~="" and not string.find(help,"\n") and DressUpFrameDescriptionText.height==20)
if GetLocale()=="zhCN" then assert(help=="Ctrl + 左键点击物品试穿") end
assert(side:IsVisible() and side.relativePoint=="TOPRIGHT" and side.x==-9)
assert(has("item:20") and not has("item:16") and not has("item:17"))
assert(has("item:20").preview:IsShown())
assert(not left:IsShown() and left:GetScript("OnClick")==rotate and model:GetScript("OnUpdate")==rotate)
call(model,"OnEnter")
assert(left:IsShown())
call(model,"OnLeave")
assert(not left:IsShown())
call(model,"OnMouseWheel",1)
assert(model.zoom>0)
call(DressUpFrameResetButton,"OnClick","LeftButton")
assert(model.zoom==0 and model.rotation==0 and not model.tried)
assert(has("item:16") and has("item:17") and not has("item:20"))
local main,off=has("item:16"),has("item:17")
assert(not main.preview:IsShown() and not off.preview:IsShown())
model:TryOn("20")
assert(main.preview:IsShown() and off.preview:IsShown() and not off.item)
model:TryOn("item:17:0:0:0")
assert(not main.item and main.preview:IsShown() and not off.preview:IsShown())
model:TryOn(16)
assert(has("item:16")==main and not main.preview:IsShown())
model:TryOn(21)
assert(side:GetScript("OnUpdate") and not has("item:21"))
ready=true
call(side,"OnUpdate",.4)
assert(not side:GetScript("OnUpdate") and has("item:21"))
assert(has("item:21").preview:IsShown() and not main.preview:IsShown())
other:Show()
UpdateUIPanelPositions()
assert(not side:IsShown() and other:IsShown())
model:TryOn(20)
other:Hide()
right=1250
UpdateUIPanelPositions()
assert(not side:IsShown())
call(toggle,"OnClick")
assert(side:IsShown() and side.relativePoint=="TOPRIGHT" and side.anchorPoint=="TOPRIGHT")
assert(has("item:20").preview:IsShown() and has("item:21").preview:IsShown())
assert((side.height-side.y)*side:GetScale()<bg.height-26)
root:Hide()
right=462
ShowUIPanel(root)
assert(side:IsShown() and not has("item:21"))
assert(not main.preview:IsShown() and not off.preview:IsShown())
dofile("tests/panel_matrix.lua")(log,"dressup",function(w,h)
    UpdateUIPanelPositions()
    assert(bg.width+side.width-9+12<=w and bg.height+12<=h)
    assert(side:IsShown() and side.anchorPoint=="TOPLEFT" and side:GetScale()==1)
    assert(DressUpFrameCancelButton.x==-7 and DressUpFrameResetButton.x==-87)
end)
log("PASS: dress-up native preview, reset, delayed cache, side panel, hover and reopen")
