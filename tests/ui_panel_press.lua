-- Offline Lua 5.0.3. Reuse the TOC loader and the frame mock only.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
-- Frame ownership and drag cancellation apply to all reusable panel buttons.
local button=CreateFrame("Button")
local clicks,drags,doubles,stops=0,0,0,0
button:SetScript("OnClick",function() clicks=clicks+1 end)
button:SetScript("OnDragStart",function() drags=drags+1 end)
button:SetScript("OnDoubleClick",function() doubles=doubles+1 end)
DFUI.GuardPanelPress(button,function(b) return b.item,b.count,b.page end)
button.item,button.count="A",2
call(button,"OnMouseDown")
button.page=1
call(button,"OnDragStart")
call(button,"OnClick")
assert(drags==0 and clicks==0)
call(button,"OnMouseDown")
button.page=nil
call(button,"OnDoubleClick")
assert(doubles==0)
call(button,"OnMouseDown")
button:Hide()
button:Show()
call(button,"OnClick")
assert(clicks==0)
call(button,"OnMouseDown")
call(button,"OnDragStart")
call(button,"OnClick")
assert(drags==1 and clicks==0)
call(button,"OnMouseDown")
call(button,"OnDoubleClick")
call(button,"OnClick")
assert(doubles==1 and clicks==1)
local window=CreateFrame()
local starts,hides=0,0
function window:StartMoving() starts=starts+1 end
function window:GetLeft() return self.x end
function window:GetTop() return self.y end
function window:StopMovingOrSizing() stops=stops+1 self.x,self.y=0,0 end
window:SetScript("OnHide",function() hides=hides+1 end)
DFUI.SetPanelDrag(window)
for i=1,30 do
    call(window,"OnDragStart")
    call(window,"OnDragStart")
    window.x,window.y=741,603
    window:Hide()
    window:Show()
    call(window,"OnDragStop")
    assert(starts==i and stops==i and hides==i)
    assert(window.x==741 and window.y==603,"interrupted panel drag lost drop")
end
log("PASS: reused panel presses, sparse identities, double clicks and 30 interrupted drags")
