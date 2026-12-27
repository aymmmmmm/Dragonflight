-- Lua 5.0.3. Unlike the linked-item checks, these tooltips contain only a
-- translated slot label. Exercise the renderer's plain-text fallback too.
local log=print
local file=assert(io.open("tests/ui_itemcompare.lua","r"))
local src=file:read("*a")
file:close()
local cut=assert(string.find(src,"local x,y,z=g:SetBagItem",1,true))
INVTYPE_HEAD,INVTYPE_WEAPON="Head","One-Hand"
local g,a,b,worn,item,tip,tick,shift=assert(loadstring(string.sub(src,1,cut-1)
    .."\nreturn g,a,b,worn,item,tip,tick,function(v) shift=v end"))()
local function show(t,label,x)
    t.left=x
    t:ClearLines()
    t:AddLine(label)
    t:Show()
    tick()
end
show(g,INVTYPE_FINGER,20)
assert(a.lines[1][1]=="星辉指环" and b.lines[1][1]=="月影指环")
assert(a.point[2]==g and b.point[2]==g and b.point[4]>a.point[4])
show(g,INVTYPE_WEAPON,810)
assert(a.lines[1][1]=="单手剑" and b.lines[1][1]=="盾牌")
assert(a.point[1]=="TOPRIGHT" and b.point[4]<a.point[4])
worn[1]=item(1001,"HEAD","Helm")
show(g,INVTYPE_HEAD,20)
assert(a.lines[1][1]=="Helm" and not b:IsShown())
g:Hide()
local atlas=tip("AtlasLootTooltip2")
worn[14]=item(1002,"TRINKET","Token")
tick("ADDON_LOADED","AtlasLoot")
show(atlas,INVTYPE_TRINKET,80)
assert(not a:IsShown() and b:IsShown() and b.point[2]==atlas and b.lines[1][1]=="Token")
shift(false)
tick()
assert(not a:IsShown() and not b:IsShown())
-- The fallback dictionary belongs to the module, never to FrameXML.
assert(not INVTYPE_WAND and not INVTYPE_GUN and not INVTYPE_PROJECTILE)
if GetLocale()=="enUS" then
    shift(true)
    worn[18]=item(1003,"RANGED","Ranged")
    show(atlas,"Wand",80)
    assert(a:IsShown() and a.lines[1][1]=="Ranged")
end
log("PASS: equipment comparison, rings, weapons, single slots, missing items and Shift release")
