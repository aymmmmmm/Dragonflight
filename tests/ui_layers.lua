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
    f.children={}
    if parent and parent.children then table.insert(parent.children,f) end
    function f:GetChildren() return unpack(self.children) end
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
    function f:CreateFontString(n,_,template)
        local fs=base("FontString",n,self)
        fs._needsFont=template==nil or template==""
        return fs
    end
    function f:CreateTexture(_,layer)
        local t=base("Texture",nil,self)
        t.layer,t.points=layer,{}
        if layer=="HIGHLIGHT" then self.highlightRegion=t end
        function t:SetTexture(path) self.path=path end
        function t:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
        function t:SetVertexColor(r,g,b) self.color={r,g,b} end
        function t:SetAlpha(a) self.alpha=a end
        function t:SetPoint(point,target,relative,x,y) self.points[point]={x,y,target,relative} end
        return t
    end
    return f
end
UIParent=CreateFrame("Frame","UIParent")
UIParent.x,UIParent.y=0,0
do
    local panel=CreateFrame("Frame",nil,UIParent)
    local calls=0
    function panel:Raise() calls=calls+1 end
    panel.top=true
    function panel:SetToplevel(v) self.top=v end
    function panel:IsToplevel() return self.top end
    function panel:Show() self.wasTop=self.top end
    panel:Hide()
    DFUI.KeepPanelOrder(panel)
    DFUI.KeepPanelOrder(panel)
    UIParent.updatingPanels,UIParent.left=true,panel
    panel:Raise()
    assert(calls==0)
    panel:Show()
    assert(not panel.wasTop and panel.top)
    UIParent.center=CreateFrame()
    panel:Show()
    assert(panel.wasTop and panel.top)
    panel:Raise()
    assert(calls==1)
    UIParent.center,UIParent.updatingPanels=nil,nil
    panel:Raise()
    assert(calls==2)
    UIParent.left=nil
end
do
    local button=DFUI.CreateRedButton(UIParent,"close")
    local function check(t,x,y)
        assert(t.uv[1]==x/256 and t.uv[2]==(x+36)/256)
        assert(t.uv[3]==y/128 and t.uv[4]==(y+38)/128)
    end
    check(button.pushedTex,39,81)
    for kind,x in pairs({close=39,minimize=1,maximize=77}) do
        button:SwitchType(kind)
        check(button.normalTex,x,1)
        check(button.pushedTex,x,81)
        check(button.highlightRegion,115,1)
    end
end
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
do
    local first=table.getn(frames)+1
    run("SpellBook")
    assert(not SlashCmdList.DFSBDBG and not SlashCmdList.DFSBTABS)
    event="PLAYER_LOGIN"
    for i=first,table.getn(frames) do
        if rawget(frames[i],event) then call(frames[i],"OnEvent") end
    end
end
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
local vault,pack
do
    -- 旧客户端整理 HIGH 空级后，首次打开银行才构造整合窗口。
    -- 模拟专业根层降到 7，旧银行底图 10 与格子 12 会夹住配方行 11。
    local prof=DFUI_ProfessionFrame
    local saved={}
    local shift=prof:GetFrameLevel()-7
    for _,f in ipairs(frames) do
        local p=f
        while p and p~=prof do p=p.parent end
        if p and f.level and f:GetFrameStrata()==prof:GetFrameStrata() then
            saved[f]=f.level
            f:SetFrameLevel(f.level-shift)
        end
    end
    vault=I:MakeVault()
    local name=vault:GetName().."Bag0Item1"
    _G[name.."Count"]=vault:CreateFontString(nil,"OVERLAY","GameFontNormal")
    _G[name.."IconTexture"]=vault:CreateTexture(nil,"ARTWORK")
    local slot=I:Slot(vault,{bag=-1,slot=1},1)
    assert(prof.level==7 and vault.rockBackdrop.level==vault.level)
    assert(slot.level==vault.level+2 and slot:GetFrameStrata()==vault:GetFrameStrata())
    assert(vault:GetFrameStrata()~=prof:GetFrameStrata(),
        "late bank shares the compacted profession strata")
    -- 背包尚未预建，专业树已被压缩。后建背包必须保持专业整窗在前。
    local menuLevel=prof.filterMenu.level
    pack=I:MakePack()
    assert(prof.level>pack.level+6, "late pack crossed profession controls")
    for f,level in pairs(saved) do
        assert(f.level-prof.level==level-7-shift, "profession child lost its offset")
    end
    for f,level in pairs(saved) do f:SetFrameLevel(level) end
    assert(prof.filterMenu.level==menuLevel, "profession move touched the DIALOG menu")
    log("PASS: first bank slot and backing stay separate from compacted profession controls")
end
local archive=I:MakeArchive()
function I:Combined() return true end
function I:Active() return true end
function I:Option() return true end
function GetContainerNumSlots() return 0 end
I:Open()
I:OpenHistory("bank")
LOOT_ROLL_NEED="%s needs %s"
run("Loot")
local events=frames[table.getn(frames)]
event="PLAYER_LOGIN"
call(events,"OnEvent")
event="PLAYER_ENTERING_WORLD"
call(events,"OnEvent")

-- Exercise the real roll hook, including release and reuse with a new quality.
do
    local oldColors,oldInfo=ITEM_QUALITY_COLORS,GetLootRollItemInfo
    local settings=DFUI.tempDB.Loot
    local border,glow=settings.quality_border,settings.quality_glow
    settings.quality_border,settings.quality_glow=false,false
    ITEM_QUALITY_COLORS={[0]={r=.6,g=.6,b=.6},[1]={r=1,g=1,b=1},[4]={r=.64,g=.21,b=.93},
        [6]={r=.9,g=.8,b=.5}}
    local q
    function GetLootRollItemInfo(id) return "icon","item",1,q,false end
    local roll=DFUIRollFrame1
    do
        local old,link,info=GetLootRollItemInfo,GetLootRollItemLink,GetItemInfo
        local scan
        for _,f in ipairs(frames) do
            if rawget(f,"CHAT_MSG_LOOT") and f:GetScript("OnEvent") then scan=f end
        end
        q=4
        function GetLootRollItemInfo() return "icon","Gloves",1,q,false end
        function GetItemInfo() return "Gloves" end
        local function read(b) return tostring(b.needBtn.count:GetText()) end
        for mode=1,3 do
            local first=150+mode*2
            function GetLootRollItemLink(id)
                if mode==1 then return nil end
                return "|Hitem:"..((id==first or mode==2) and 100 or 200)..":0:0:0|h[Gloves]|h"
            end
            GroupLootFrame_OpenNewFrame(first,30000)
            GroupLootFrame_OpenNewFrame(first+1,30000)
            event="CHAT_MSG_LOOT"
            for i=1,2 do call(scan,"OnEvent","Alice needs |Hitem:100:0:0:0|h[Gloves]|h") end
            assert(read(roll)==(mode==3 and "1" or "?") and read(DFUIRollFrame2)==(mode==3 and "" or "?"))
            DFUI.LootRoll:Cancel(first)
            DFUI.LootRoll:Cancel(first+1)
        end
        local chat,lines=DEFAULT_CHAT_FRAME,{}
        DEFAULT_CHAT_FRAME={AddMessage=function(_,s) table.insert(lines,s) end}
        assert(SLASH_DFROLLS1=="/dfrolls")
        SlashCmdList.DFROLLS()
        assert(table.getn(lines)==7 and string.find(lines[3],"Alice") and string.find(lines[4],DFUI.L("同物品多轮投骰，无法区分"),1,true))
        DEFAULT_CHAT_FRAME=chat
        GetLootRollItemInfo,GetLootRollItemLink,GetItemInfo=old,link,info
        log("PASS: ambiguous rolls, identical names with different links, duplicate loot messages")
    end
    for _,quality in ipairs({4,6,1,4}) do
        q=quality
        GroupLootFrame_OpenNewFrame(77,30000)
        local edge=roll.iconBorder
        assert(roll:IsShown() and edge.parent==roll.iconBtn and edge.layer=="OVERLAY")
        assert(edge.points.CENTER[1]==0 and edge.points.CENTER[2]==0)
        assert(edge.width==42 and edge.height==42 and roll.iconBtn.width==34 and roll.icon.uv[1]==0 and roll.icon.uv[2]==1)
        assert(string.find(edge.path,"roll-rings-512.tga",1,true))
        local x=q==4 and 121 or q==6 and 241 or 1
        assert(edge.uv[1]==x/512 and edge.uv[2]==(x+58)/512 and edge.uv[3]==1/64 and edge.uv[4]==59/64)
        assert(roll.border.color[1]==ITEM_QUALITY_COLORS[q].r)
        DFUI.LootRoll:Cancel(77)
        assert(not roll:IsShown())
    end
    assert(roll.width==277 and roll.height==67 and not roll.closeBtn and not DFUIRollFrame5)
    assert(roll.border.width==286 and roll.border.height==76 and roll.border.uv[1]==1/512)
    assert(roll.itemName.width==125 and roll.itemName.height==18 and roll.itemName.x==60 and roll.itemName.y==-13)
    assert(roll.bindText.x==60 and roll.bindText.y==-32 and roll.bindText.height==13)
    assert(roll.timer.width==190 and roll.timer.height==8 and roll.timer.x==3 and roll.timer.y==2 and roll.timer.level==roll.level-1)
    local function button(b,x,y,upX,upY,overX,overY,downX,downY)
        assert(b.width==32 and b.height==32 and b.x==x and b.y==-y and b.light==b.highlightRegion)
        local function slice(t,l,top)
            assert(string.find(t.path,"roll-buttons.tga",1,true))
            assert(t.uv[1]==l/512 and t.uv[2]==(l+32)/512 and t.uv[3]==top/512 and t.uv[4]==(top+32)/512)
        end
        slice(b.normal,upX,upY)
        slice(b.light,overX,overY)
        slice(b.pushed,downX,downY)
    end
    button(roll.needBtn,201,6,65,237,65,203,1,465)
    button(roll.greedBtn,201,33,1,431,1,397,1,363)
    button(roll.passBtn,239,4,65,339,65,305,65,271)
    local oldTime=GetLootRollTimeLeft
    local ready,reads,left=false,0,30000
    function GetLootRollTimeLeft() return left end
    function GetLootRollItemInfo()
        reads=reads+1
        if ready then return "loaded","epic",2,4,true end
    end
    GroupLootFrame_OpenNewFrame(78,30000)
    assert(roll.bindText:GetText()=="" and string.find(roll.icon.path,"QuestionMark"))
    assert(roll.itemName.y==-14 and roll.itemName.height==30)
    roll.needBtn:Disable()
    ready,left=true,29500
    call(roll.timer,"OnUpdate",.25)
    assert(roll.icon.path=="loaded" and roll.iconBorder.uv[1]==121/512 and roll.iconBorder.uv[3]==1/64)
    assert(roll.itemName:GetText()=="epic" and tostring(roll.quantity:GetText())=="2")
    assert(roll.bindText:GetText()==DFUI.L("拾取绑定") and roll.needBtn.disabled and roll.timer.value==29500)
    assert(roll.itemName.y==-13 and roll.bindText.y==-32)
    GroupLootFrame_OpenNewFrame(78,30000)
    call(roll.timer,"OnUpdate",.25)
    assert(reads==2 and roll.timer.value==29500)
    DFUI.LootRoll:Cancel(78)
    ready=false
    GroupLootFrame_OpenNewFrame(79,30000)
    for i=1,25 do call(roll.timer,"OnUpdate",.25) end
    assert(reads==23 and not roll.artRetries)
    DFUI.LootRoll:Cancel(79)
    GroupLootFrame_OpenNewFrame(80,30000)
    DFUI.LootRoll:Cancel(80)
    call(roll.timer,"OnUpdate",.25)
    assert(reads==24 and not roll:IsShown())
    function GetLootRollItemInfo()
        if ready then return "resolved","item",1,3,false end
        return "","",1,3,false
    end
    GroupLootFrame_OpenNewFrame(81,30000)
    assert(string.find(roll.icon.path,"QuestionMark") and roll.artRetries)
    ready=true
    call(roll.timer,"OnUpdate",.25)
    assert(roll.icon.path=="resolved" and not roll.artRetries and roll.bindText:GetText()==DFUI.L("装备绑定"))
    assert(roll.quantity:GetText()=="")
    DFUI.LootRoll:Cancel(81)
    GetLootRollTimeLeft=oldTime
    log("PASS: delayed roll art, preserved time and controls, bounded retries, release and pass highlight")
    settings.quality_border,settings.quality_glow=border,glow
    ITEM_QUALITY_COLORS,GetLootRollItemInfo=oldColors,oldInfo
    log("PASS: recycled roll rim, custom quality tint reset, independent loot toggles")
end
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
        if f.label and f.label.content==DFUI.L(label) then return f end
    end
    error(label)
end
call(button("追踪配方"),"OnClick")
local tracker=button("取消追踪").parent
assert(string.find(tracker.Bg.path,"recipe\\rock.tga",1,true) and table.getn(tracker.edges)==8)
assert(tracker.body.parent==tracker and tracker.body:IsShown() and tracker.body.level>tracker.level)
assert(tracker.body.points.TOPLEFT[2]==-28 and tracker.body.points.BOTTOMRIGHT[2]==38)
assert(tracker.buttons[1].parent==tracker.body and tracker.lines[1].border.layer=="ARTWORK")
assert(tracker.buttons[1].remove.currentType=="close" and tracker.buttons[1].remove.width==21)
log("PASS: recipe tracker metal shell, retail content inset, framed items and single removal button")
local ranks={MEDIUM=1,HIGH=2,DIALOG=3}
local roots={book,talents,vault,pack,prof,archive,tracker,DFUILootFrame,DFUIRollFrame1,book.filterMenu,I.menu.cover,prof.filterMenu}
local ranges={}
for i=1,table.getn(roots) do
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
assert(ranges[prof].hi>=prof.level+6 and ranges[book].hi>=book.level+6)
for root,offset in pairs({[book]=10,[vault]=6,[pack]=6,[prof]=8,[archive]=6,[tracker]=7,
        [DFUILootFrame]=7,[DFUIRollFrame1]=2,[book.filterMenu]=3,[I.menu.cover]=6,[prof.filterMenu]=7}) do
    assert(ranges[root].hi<=root.level+offset,
        (root:GetName() or "menu").." exceeds layer range: "..(ranges[root].hi-root.level))
end
-- Check the complete trees, including hidden glows and the talent backing.
-- 法术书的新学光圈是图标按钮上的贴图，不另占层级；最高的子框体低于天赋底框。
assert(ranges[book].hi<ranges[talents].lo, "spellbook reaches the talent backing")
assert(ranges[talents].hi<=44, "talent nodes raised the MEDIUM level ceiling")
log("PASS: disjoint window trees, including talent nodes, recipe columns, bags, roll and menus")
for _,level in ipairs({0,1,15}) do
    local parent=CreateFrame()
    parent:SetFrameLevel(level)
    for _,style in ipairs({1,2,3,"HeldBagLayout"}) do
        local shell=DFUI.CreatePaperDollFrame(nil,parent,384,512,style,-1)
        assert(shell.level==math.max(0,level-1))
        local bg=shell.Bg
        assert(bg.layer=="BACKGROUND" and string.find(bg.path,"UI-Background-Rock.blp",1,true))
        local a,b=bg.points.TOPLEFT,bg.points.BOTTOMRIGHT
        local left=style==2 and -8 or -13
        assert(a[1]==left+13 and a[2]>=-2 and b[1]>=-1 and b[2]<=2)
        for i=1,20 do
            shell:Show() shell:Hide()
            local edges=shell.edges
            assert(edges[1].points.TOPLEFT[1]==left and edges[3].points.BOTTOMLEFT[1]==left)
            local upper,lower=edges[8].points.TOPRIGHT,edges[8].points.BOTTOMRIGHT
            assert(upper[3]==edges[2] and upper[4]=="BOTTOMRIGHT" and upper[1]==0 and upper[2]==0)
            assert(lower[3]==edges[4] and lower[4]=="TOPRIGHT" and lower[1]==0 and lower[2]==0)
        end
    end
end
log("PASS: rock backing reaches the metal borders at all four styles, including a level-zero owner")
do
    local inset=DFUI_SpellBookInset
    assert(inset.width==517 and inset.height==473 and inset.bg.layer=="BACKGROUND")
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
            elseif t.parent and t.parent.parent==prof.recipeHost and t.layer=="BACKGROUND"
                and (string.find(t.path,"summarylist_bg.tga",1,true) or string.find(t.path,"bg_",1,true)) then
                columns[t.parent]=t
            end
        end
    end
    assert(pages[1].width==484 and pages[2].width==42 and pages[2].points.TOPLEFT[1]==0)
    assert(pages[1].height==483 and pages[2].height==483)
    local count=0
    for column,art in pairs(columns) do
        local trim
        for _,f in ipairs(frames) do
            if f.parent==column and f.kind=="Texture" and f.layer=="BACKGROUND" then
                assert(f==art,"extra background hides profession art")
            end
            if f.parent==column and f.edges and f.corners then trim=f end
        end
        assert(trim and trim:IsShown() and not trim.bg:IsShown() and trim.level==column.level)
        assert(trim.edges.top.height==tracker.body.edges.top.height and trim.edges.bot.height==3)
        assert(trim.edges.left.width==2 and trim.edges.right.width==tracker.body.edges.right.width)
        for key,corner in pairs(trim.corners) do
            assert(corner.layer=="OVERLAY" and corner.width==5 and corner.height==5)
            assert(corner.path==tracker.body.corners[key].path)
        end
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

-- 模拟每次首开前同组空级已被整理，按正序、逆序和交错顺序构造。
-- 每个角色都带隐藏的最上层孙框体，以及独立层组的提示框。
local function checkOrder(specs,order)
    dofile("modules/panels/paperdoll.lua")
    local built={}
    for _,id in ipairs(order) do
        local baseLevel=1
        for i=1,table.getn(specs) do
            local item=built[i]
            if item then
                local low=specs[i][3] or 0
                item.root:SetFrameLevel(baseLevel-low)
                item.bottom:SetFrameLevel(baseLevel)
                item.top:SetFrameLevel(item.root.level+specs[i][2])
                baseLevel=item.top.level+1
            end
        end
        local spec=specs[id]
        local root=CreateFrame("Frame",nil,UIParent)
        DFUI.SetWindowLayer(root,spec[1])
        local bottom=CreateFrame("Frame",nil,root)
        bottom:SetFrameLevel(root.level+(spec[3] or 0))
        local top=CreateFrame("Button",nil,bottom)
        top:SetFrameLevel(root.level+spec[2])
        top:Hide()
        local tip=CreateFrame("Frame",nil,root)
        tip:SetFrameStrata("TOOLTIP")
        tip:SetFrameLevel(3)
        built[id]={root=root,bottom=bottom,top=top,tip=tip}
        local prev=-1
        for i=1,table.getn(specs) do
            local item=built[i]
            if item then
                assert(item.bottom.level>prev,"overlap at "..specs[i][1])
                assert(item.bottom.level-item.root.level==(specs[i][3] or 0))
                assert(item.top.level-item.root.level==specs[i][2] and not item.top:IsShown())
                assert(item.tip.level==3)
                prev=item.top.level
            end
        end
    end
end
for _,specs in ipairs({
    {{"DFUI_SpellBookFrame",10},{"BLF_TalentFrame",7,-1},{"DFUIInventoryVault",6}},
    {{"DFUIInventory",6},{"DFUI_EquipmentFlyout",4},{"DFUI_ProfessionFrame",8},
        {"DFUIInventoryArchive",6},{"RecipeTracker",7}},
    {{"DFUIItemSearch",1},{"DFUI_ChatCopy",8},{"DFUILootFrame",7},{"LootRoll",2,-1},
        {"DFUICombatDemo",5},{"DFUI_URLCopyDialog",2},{"DFUI_FriendNoteEditor",5},
        {"SpellFilter",3},{"InventoryMenu",6},{"RecipeFilter",7},{"DFUIProfiler",5}},
}) do
    local forward,backward,mixed={},{},{}
    for i=1,table.getn(specs) do
        table.insert(forward,i)
        table.insert(backward,1,i)
        table.insert(mixed,math.mod(i,2)==0 and 1 or table.getn(mixed)+1,i)
    end
    checkOrder(specs,forward)
    checkOrder(specs,backward)
    checkOrder(specs,mixed)
end
log("PASS: late windows preserve ordering, negative offsets, hidden children and independent strata")

