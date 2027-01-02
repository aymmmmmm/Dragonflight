-- Use the real editor. The fixture models top-left coordinates in UI units.
DFUI_TEST_PARTS=true
local E,I,open,find,run,fire,click,frame=dofile("tests/ui_edit_panels.lua")
DFUI_TEST_PARTS=nil
local spatial=frame(nil)
run("PersonalResource")
local root=DFUIPersonalResource
assert(root.anchor=="TOP" and root.y==-80)
for _,key in ipairs({"GetPoint","GetEffectiveScale","GetTop","GetBottom","GetRight","IsVisible"}) do
    root[key]=spatial[key]
end
root:SetPoint("TOPLEFT",UIParent,"TOPLEFT",600,-430)
I:Open("editor")
local a=assert(E.byId.DFUIPersonalResource)
assert(not root:IsShown() and a.box:IsShown() and a.box.example:IsShown())
assert(a.box.example.art.used==8 and a.localScale)
assert(string.find(a.box.example.art[6].path,"barfill.tga",1,true))
local x,y=0,0
GetCursorPosition=function() return x,y end
E.snap=false
E:BeginDrag(a)
x,y=20/E.cursor,-12/E.cursor
E:Drag() E:EndDrag(false)
assert(a.x==620 and a.y==442)
E:Zoom(1)
assert(root:GetScale()>1)
E:Undo()
assert(root:GetScale()==1)
E:Commit()
assert(not I.mode and DFUI_FRAMEPOS.DFUIPersonalResource and not root:IsShown())
print("PASS personal resource editor drag, zoom, undo and save")
