-- Lua 5.0.3. Use the TOC and real window constructors with non-recursive frame levels.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local base=CreateFrame
function CreateFrame(kind,name,parent)
    local f=base(kind,name,parent)
    f.level=parent and parent:GetFrameLevel()+1 or 1
    local setPoint=f.SetPoint
    f.points={}
    function f:SetPoint(point,target,relative,x,y)
        self.lastAnchor=target
        self.points[point]={x,y}
        setPoint(self,point,target,relative,x,y)
    end
    function f:GetPoint() error("unexpected panel anchor read") end
    function f:GetLeft() return self.x end
    function f:GetTop() return self.y and 768+self.y end
    function f:GetParent() return self.parent end
    function f:GetFrameLevel() return self.level end
    function f:SetFrameLevel(n) assert(n>=0) self.level=n end
    function f:SetFrameStrata(s) self.strata=s end
    function f:GetFrameStrata() return self.strata or self.parent and self.parent:GetFrameStrata() or "MEDIUM" end
    function f:Raise() error("root-only raise: "..tostring(name)) end
    function f:CreateTexture(_,layer)
        local t=base("Texture",nil,self)
        t.layer,t.points=layer,{}
        function t:SetTexture(path) self.path=path end
        function t:SetPoint(point,target,relative,x,y) self.points[point]={x,y} end
        return t
    end
    return f
end
UIParent=CreateFrame("Frame","UIParent")
UIParent.x,UIParent.y=0,0
-- Exercise a collision: implicit talent root at 18 plus seven levels for the
-- node would draw over the old profession BACKGROUND at HIGH 25.
UIParent:SetFrameLevel(17)
DFUI_CUR_PROFILE={}
SpellBookFrame,GameTooltip,TalentMicroButton,LootFrame=CreateFrame(),CreateFrame(),CreateFrame(),CreateFrame()
PlaySound,UpdateMicroButtons,SetPortraitToTexture,GetTalentPrereqs=noop,noop,noop,noop
BOOKTYPE_SPELL,BOOKTYPE_PET="spell","pet"
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "Tab","icon",0,1 end
function GetSpellName() return "Smelting" end
function GetSpellTexture() return "icon" end
HasPetSpells=noop
function UnitCharacterPoints() return 0 end
function GetNumTalents() return 2 end
function GetTalentTabInfo(i) return "Tree"..i,"icon",0,"magefire" end
function GetTalentInfo(i,j) return "Node"..j,"icon",j,1,5,5,nil,1 end

SpellBookFrame=CreateFrame("Frame","SpellBookFrame")
TradeSkillFrame=CreateFrame("Frame","TradeSkillFrame")
UIPanelWindows={SpellBookFrame={area="left",pushable=1},TradeSkillFrame={area="left",pushable=3}}
function UpdateUIPanelPositions(x)
    SpellBookFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-104)
    TradeSkillFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x+UIPanelWindows.SpellBookFrame.width,-104)
end
run("SpellBook")
assert(UIPanelWindows.SpellBookFrame.width==518)
assert(UIPanelWindows.SpellBookFrame.pushable==1)
for _,name in ipairs(UISpecialFrames) do assert(name~="SpellBookFrame") end
run("TradeSkill")
do
    local book,prof=DFUI_SpellBookFrame,DFUI_ProfessionFrame
    assert(UIPanelWindows.TradeSkillFrame.width==855 and UIPanelWindows.TradeSkillFrame.pushable==3)
    SpellBookFrame:Show()
    for _,x in ipairs({0,384,0}) do
        UpdateUIPanelPositions(x)
        assert(math.abs(book.x*.9-x)<.01 and math.abs(book.y*.9+104)<.01)
        assert(math.abs(prof.x*.85-x-518-35)<.01 and math.abs(prof.y*.85+104)<.01)
        assert(SpellBookFrame.x==-10000 and TradeSkillFrame.x==-10000)
    end
    TradeSkillFrame:Hide()
    CraftFrame=CreateFrame("Frame","CraftFrame")
    UIPanelWindows.CraftFrame={area="doublewide",width=690}
    event="ADDON_LOADED"
    call(prof,"OnEvent","Blizzard_CraftUI")
    CraftFrame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,-104)
    call(CraftFrame,"OnShow")
    assert(UIPanelWindows.CraftFrame.width==855 and math.abs(prof.x*.85-35)<.01)
    call(book,"OnDragStart")
    book:SetPoint("TOPLEFT",UIParent,"TOPLEFT",45,-147)
    call(book,"OnDragStop")
    UpdateUIPanelPositions(384)
    assert(book.x==45 and book.y==-147 and SpellBookFrame.x==-10000)
    local stops=0
    function book:StopMovingOrSizing() stops=stops+1 end
    call(book,"OnDragStart")
    call(book,"OnHide")
    assert(stops==1,"closing a panel while dragging left it moving")
    call(book,"OnDragStop")
    assert(stops==1,"late mouse release repeated drag cleanup")
    log("PASS: UIPanel reflow, profession load order, offscreen controls and manual placement")
end
run("Talents")
ToggleTalentFrame()
local I=DFUI.Inventory
local vault,pack,archive=I:MakeVault(),I:MakePack(),I:MakeArchive()
function I:Combined() return true end
function I:Active() return true end
function I:Option() return true end
function GetContainerNumSlots() return 0 end
I:Open()
I:OpenHistory("bank")
run("Loot")
local events=frames[table.getn(frames)]
event="PLAYER_LOGIN"
call(events,"OnEvent")
event="PLAYER_ENTERING_WORLD"
call(events,"OnEvent")

local prof,book,talents=DFUI_ProfessionFrame,DFUI_SpellBookFrame,BLF_TalentFrame
function GetTradeSkillLine() return "Mining",40,75 end
function GetNumTradeSkills() return 1 end
function GetTradeSkillInfo() return "Smelt","easy",11 end
function GetTradeSkillIcon() return "Ore" end
function GetTradeSkillNumReagents() return 1 end
function GetTradeSkillReagentInfo() return "Ore","OreIcon",1,11 end
GetTradeSkillDescription,GetTradeSkillCooldown,GetItemInfo,IsShiftKeyDown=noop,noop,noop,noop
event="TRADE_SKILL_SHOW"
call(prof,"OnEvent")
local function button(label)
    for _,f in ipairs(frames) do
        if f.label and f.label.content==label then return f end
    end
    error(label)
end
call(button("追踪材料"),"OnClick")
local tracker=button("取消追踪").parent
local ranks={MEDIUM=1,HIGH=2,DIALOG=3}
local roots={book,talents,vault,pack,prof,archive,tracker,DFUILootFrame,DFUIRollFrame1,book.filterMenu,I.menu.cover}
local ranges={}
for i=1,11 do
    local root=assert(roots[i])
    ranges[root]={lo=root.level,hi=root.level,strata=assert(ranks[root:GetFrameStrata()])}
end
-- Include hidden controls that can become visible after switching pages. The
-- spell filter has its own strata even though the book is its parent.
local nodes,node=0,nil
for _,f in ipairs(frames) do
    if f.level then
        local p=f
        while p and not ranges[p] do p=p.parent end
        if p then
            local r=ranges[p]
            assert(ranks[f:GetFrameStrata()]==r.strata)
            r.lo=math.min(r.lo,f.level)
            r.hi=math.max(r.hi,f.level)
            if f.talentIndex then assert(p==talents) nodes=nodes+1 node=f end
        end
    end
end
assert(nodes==6 and ranks[talents:GetFrameStrata()]<ranks[prof:GetFrameStrata()])
for i,root in ipairs(roots) do
    local r=ranges[root]
    local prev=ranges[roots[i-1]]
    if prev then
        assert(prev.strata<r.strata or prev.strata==r.strata and prev.hi<r.lo,
            "overlap at "..i.." ("..prev.hi.." / "..r.lo..")")
    end
end
assert(ranges[talents].lo==talents.level-1 and ranges[talents].hi==talents.level+7)
assert(ranges[prof].hi>=prof.level+6 and ranges[book].hi>=book.level+10)
-- Check the complete trees, including hidden glows and the talent backing.
assert(ranges[book].hi+1==ranges[talents].lo, "unused levels between spellbook and talents")
assert(ranges[talents].hi<=44, "talent nodes raised the MEDIUM level ceiling")
log("PASS: disjoint window trees, including talent nodes, recipe columns, bags, roll and menus")
for _,level in ipairs({0,1,15}) do
    local parent=CreateFrame()
    parent:SetFrameLevel(level)
    for style=1,3 do
        local shell=DFUI.CreatePaperDollFrame(nil,parent,384,512,style,-1)
        assert(shell.level==math.max(0,level-1))
        local bg=shell.Bg
        assert(bg.layer=="BACKGROUND" and string.find(bg.path,"UI-Background-Rock.blp",1,true))
        local a,b=bg.points.TOPLEFT,bg.points.BOTTOMRIGHT
        assert(a[1]<=0 and a[2]>=-2 and b[1]>=-1 and b[2]<=2)
    end
end
log("PASS: rock backing reaches the metal borders at all three styles, including a level-zero owner")
do
    local inset=DFUI_SpellBookInset
    assert(inset.width==504 and inset.height==513 and inset.bg.layer=="BACKGROUND")
    assert(inset.edges.top.height==3 and inset.edges.bot.height==3)
    assert(inset.edges.left.width==2 and inset.edges.right.width==2)
    for _,corner in pairs(inset.corners) do
        assert(corner.layer=="OVERLAY" and corner.width==5 and corner.height==5)
    end
    local pages,columns={},{}
    for _,t in ipairs(frames) do
        if t.kind=="Texture" and type(t.path)=="string" then
            if t.parent==inset then
                for i=1,2 do
                    if string.find(t.path,"spellbook_retail_page"..i..".tga",1,true) then pages[i]=t end
                end
            elseif t.parent and t.parent.parent==prof and t.layer=="BACKGROUND"
                and (string.find(t.path,"summarylist_bg.tga",1,true) or string.find(t.path,"bg_",1,true)) then
                columns[t.parent]=t
            end
        end
    end
    assert(pages[1].width==472 and pages[2].width==41 and pages[2].points.TOPLEFT[1]==0)
    assert(pages[1].height==524 and pages[2].height==524)
    local count=0
    for column,art in pairs(columns) do
        local corners,edges=0,0
        for _,t in ipairs(frames) do
            if t.parent==column and t.kind=="Texture" then
                if t.layer=="BACKGROUND" then assert(t==art,"extra background hides profession art") end
                if t.layer=="BORDER" then
                    if t.width==5 and t.height==5 then corners=corners+1
                    elseif t.width==2 or t.height==2 then edges=edges+1 end
                end
            end
        end
        assert(corners==4 and edges==4)
        count=count+1
    end
    assert(count==2,"expected both profession columns")
    log("PASS: book parchment, inset edges and two transparent profession column trims")
end

-- A hit on the divider can include both a foreground background and a
-- rear OVERLAY. DrawLayer alone puts them in the wrong order.
local function hit(layer,path)
    return {
        GetObjectType=function() return "Texture" end, IsVisible=function() return true end,
        GetLeft=function() return 0 end, GetBottom=function() return 0 end,
        GetRight=function() return 100 end, GetTop=function() return 100 end,
        GetDrawLayer=function() return layer end, GetTexture=function() return path end,
    }
end
local column=CreateFrame("Frame",nil,prof)
local hidden=CreateFrame("Frame",nil,prof)
function hidden:GetAlpha() return 0 end
function hidden:GetRegions() return hit("OVERLAY","hidden") end
function column:GetRegions() return hit("BACKGROUND","column"),hit("BORDER","rim") end
function prof:GetRegions() return hit("BACKGROUND","rock") end
function node:GetRegions() return hit("OVERLAY","talent") end
function UIParent:GetChildren() return talents,prof end
function talents:GetChildren() return node end
function prof:GetChildren() return column,hidden end
function GetCursorPosition() return 10,10 end
local lines={}
function DEFAULT_CHAT_FRAME:AddMessage(s) table.insert(lines,s) end
SlashCmdList.DFTEX()
assert(table.getn(lines)==5)
for i,tag in ipairs({"rim","column","rock","talent"}) do
    assert(string.find(lines[i+1],"]|r "..tag.." ",1,true),lines[i+1])
end
assert(string.find(lines[2],"@DFUI_ProfessionFrame/匿名",1,true))
assert(string.find(lines[5],"@BLF_TalentFrame/匿名",1,true))
log("PASS: /dftex respects strata, level and layer, names anonymous owners and ignores invisible frames")
