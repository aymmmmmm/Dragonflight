-- Offline Lua 5.0.3. Reuse the TOC loader and the frame mock only.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local x,y
local button=DFUI.tools.HelpButton(UIParent,"Panel", "A short tip")
function button:GetLeft() return x end
function button:GetBottom() return y end
function button:GetEffectiveScale() return UIParent:GetEffectiveScale() end
local function previous() error("Escape leaked to the game menu") end
ToggleGameMenu=previous
GameTooltip=CreateFrame()
function GameTooltip:IsOwned() return false end
local first=table.getn(frames)+1
dofile("tests/panel_matrix.lua")(log,"help",function(w,h)
    for _,corner in ipairs({{0,0},{w-24,h-24}}) do
        x,y=unpack(corner)
        call(button,"OnClick")
        local pin=frames[first]
        assert(pin:IsShown() and pin.owner==button)
        assert(pin.x>=0 and pin.y>=0 and pin.x+pin.width<=w and pin.y+pin.height<=h)
        if x==0 then
            ToggleGameMenu()
        else
            x=x-1
            call(pin,"OnUpdate")
        end
        assert(not pin:IsShown() and ToggleGameMenu==previous)
        call(button,"OnClick")
        button:Hide()
        assert(not pin:IsShown() and ToggleGameMenu==previous)
        button:Show()
    end
end)
