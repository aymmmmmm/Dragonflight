-- Lua 5.0.3, from the addon root. Exercise full panel callbacks, including the next frame.
local log = print
if arg[2]=="Dragonflight-Fix.toc" then DFUI_TEST_TOC=arg[2] end
local file = assert(io.open("tests/ui_interaction.lua", "r"))
local src = file:read("*a")
file:close()
local prefix = string.sub(src, 1, assert(string.find(src, "DFUI.gui.Base=", 1, true))-1)
local frames, run, call = assert(loadstring(prefix.."\nreturn frames,run,call"))()
-- Match the 1.12 quest/gossip XML and run the actual skin and panel callbacks.
do
    local oldParchment=DFUI.CreateParchment
    DFUI.CreateParchment=function(parent,anchors,opts)
        parent.paperBottom=anchors[4]
        local create=parent.CreateTexture
        function parent:CreateTexture(...)
            local tex=create(self,unpack(arg))
            function tex:SetTexture(path) self.path=path return true end
            function tex:SetTexCoord(...) self.uv=arg end
            return tex
        end
        parent.paper=oldParchment(parent,anchors,opts)
        parent.CreateTexture=create
        return parent.paper
    end
    local function action(name,width)
        local b=CreateFrame("Button",name)
        b:SetWidth(width)
        b:SetHeight(22)
        function b:GetFontString() return self.label end
        b.label=b:CreateFontString()
        return b
    end
    QuestFrame=CreateFrame("Frame","QuestFrame")
    QuestFrameDetailPanel=CreateFrame("Frame","QuestFrameDetailPanel")
    local title=CreateFrame("FontString","QuestTitleText",QuestFrameDetailPanel)
    local detail=CreateFrame("FontString","QuestDescription",QuestFrameDetailPanel)
    function detail:SetSpacing(value) self.spacing=value end
    QuestFrameProgressPanel=CreateFrame("Frame","QuestFrameProgressPanel")
    local corner=CreateFrame("Texture","QuestFrameProgressPanelMaterialBotRight")
    local progress=CreateFrame("FontString","QuestProgressText",QuestFrameProgressPanel)
    function progress:SetTextColor(r,g,b) self.ink=r+g+b end
    QuestFrameProgressPanel:SetScript("OnShow",function() corner:Show() progress:SetTextColor(1,1,1) end)
    local viewports={}
    for _,state in ipairs({"QuestDetail","QuestReward","QuestProgress","QuestGreeting","GossipGreeting"}) do
        table.insert(viewports,CreateFrame("ScrollFrame",state.."ScrollFrame"))
    end
    local continue=action("QuestFrameCompleteButton",120)
    local cancel=action("QuestFrameGoodbyeButton",78)
    GossipFrame=CreateFrame("Frame","GossipFrame")
    local goodbye=action("GossipFrameGreetingGoodbyeButton",78)
    local reward=CreateFrame("Button","QuestRewardItem1")
    local heading=CreateFrame("FontString","QuestRewardRewardTitleText",QuestRewardScrollFrame)
    local selected=CreateFrame("Frame","QuestRewardItemHighlight",QuestRewardScrollFrame)
    local glow=CreateFrame("Texture",nil,selected)
    function glow:GetObjectType() return "Texture" end
    function selected:GetRegions() return glow end
    local plate=CreateFrame("Texture","QuestRewardItem1NameFrame")
    local oldInfo,quality=GetQuestItemInfo,2
    function GetQuestItemInfo(kind,id)
        assert(kind=="choice" and id==2)
        return "Leggings","Icon",1,quality,nil
    end
    local rewardIcon=CreateFrame("Texture","QuestRewardItem1IconTexture")
    function rewardIcon:SetTexCoord(...) self.uv=arg end
    QuestFrameRewardPanel=CreateFrame("Frame","QuestFrameRewardPanel")
    local choices, submitted, confirmed=1
    function GetNumQuestChoices() return choices end
    function QuestRewardCompleteButton_OnClick(accept)
        submitted,confirmed=QuestFrameRewardPanel.itemChoice,accept
    end
    local complete=action("QuestFrameCompleteQuestButton",120)
    function complete:Click() QuestRewardCompleteButton_OnClick() end
    local oldUpdate,oldIcon,oldName=QuestFrameItems_Update,SetItemButtonTextureVertexColor,SetItemButtonNameFrameVertexColor
    local clicks=0
    reward:SetScript("OnClick",function() clicks=clicks+1 end)
    function QuestFrameItems_Update(state,kind)
        local b=getglobal(state.."Item1")
        b.rewardType=kind
        if kind=="item" then b.type="choice" b:SetID(2) b.tint=.9 b.nameTint=.9 end
    end
    function SetItemButtonTextureVertexColor(b,r,g,blue) assert(g==1 and blue==1) b.tint=r end
    function SetItemButtonNameFrameVertexColor(b,r,g,blue) assert(g==1 and blue==1) b.nameTint=r end
    run("QuestDialog")
    title:SetText("通缉：霍格")
    local function offer(input,expected)
        detail:SetText(input)
        call(QuestFrameDetailPanel,"OnShow")
        assert(detail:GetText()==expected and title:GetText()=="通缉：霍格")
    end
    offer("通缉：霍格\n\n巨型豺狼人霍格","巨型豺狼人霍格")
    offer("通缉：霍格\r\n正文\n\n下一段","正文\n\n下一段")
    offer("通缉：霍格\n\n","通缉：霍格\n\n")
    offer("通缉：霍格！\n正文","通缉：霍格！\n正文")
    offer("战士的训练","战士的训练")
    assert(detail.spacing==2 and detail:GetWidth()==265)
    assert(selected.dfCheck and selected.dfCheck.anchorTarget==selected and reward.dfQuestRim)
    assert(glow:GetWidth()*152/256-8<reward:GetWidth())
    assert(reward:GetWidth()==141 and reward:GetHeight()==45 and plate:GetWidth()==119)
    function reward.dfQuestRim:SetTexture(path) self.path=path end
    QuestFrameItems_Update("QuestReward","item")
    assert(heading.dfRewardLine:IsShown() and heading.dfRewardLine:GetHeight()==1)
    assert(string.find(reward.dfQuestRim.path,"slot_green.tga",1,true))
    quality=nil
    QuestFrameItems_Update("QuestReward","item")
    assert(string.find(reward.dfQuestRim.path,"slot_neutral.tga",1,true))
    quality=2
    heading:Hide()
    QuestFrameItems_Update("QuestReward","item")
    assert(not heading.dfRewardLine:IsShown())
    assert(reward.tint==.9 and reward.nameTint==.9)
    QuestFrameItems_Update("QuestReward","spell")
    assert(string.find(reward.dfQuestRim.path,"slot_neutral.tga",1,true))
    call(reward,"OnClick")
    assert(clicks==0 and not reward.type and reward:GetID()==0 and reward.tint==1 and reward.nameTint==1)
    do
        local chat,shift,spell=ChatFrameEditBox,IsShiftKeyDown,GetRewardSpell
        ChatFrameEditBox={IsVisible=function() return true end,Insert=function(s,text) s.link=text end}
        IsShiftKeyDown=function() return true end
        GetRewardSpell=function() return "tex","Fixture Spell",true end
        call(reward,"OnClick","LeftButton")
        assert(ChatFrameEditBox.link=="Fixture Spell" and clicks==0)
        ChatFrameEditBox,IsShiftKeyDown,GetRewardSpell=chat,shift,spell
    end
    call(reward,"OnMouseDown","LeftButton")
    QuestFrameItems_Update("QuestReward","item")
    call(reward,"OnClick","LeftButton")
    assert(clicks==0,"reward changed under the pointer")
    call(reward,"OnClick")
    assert(clicks==1 and reward.type=="choice" and reward:GetID()==2 and reward.tint==.9)
    GetQuestItemInfo=oldInfo
    QuestFrameItems_Update,SetItemButtonTextureVertexColor,SetItemButtonNameFrameVertexColor=oldUpdate,oldIcon,oldName
    log("PASS: quest heading deduplication, text spacing, card geometry and reward quality reset")
    log("PASS: reused quest spell resets tint and choice, next item remains clickable")
    QuestFrameRewardPanel.itemChoice=0
    complete:Click()
    assert(submitted==1 and not confirmed)
    choices=2
    QuestFrameRewardPanel.itemChoice=0
    complete:Click()
    assert(submitted==0)
    QuestFrameRewardPanel.itemChoice=2
    QuestRewardCompleteButton_OnClick(true)
    assert(submitted==2 and confirmed)
    local turnin=DFUI.Assist.modules.autoQuestTurnin.events.QUEST_COMPLETE
    local oldAlt=IsAltKeyDown
    IsAltKeyDown=noop
    submitted=nil
    turnin()
    assert(not submitted)
    choices=1
    turnin()
    assert(submitted==1 and not confirmed)
    choices=0
    turnin()
    assert(submitted==0 and not confirmed)
    do
        local assist=DFUI.Assist
        local oldEnabled=assist.IsEnabled
        local selection,clicked=0,nil
        local oldTitle,oldSize,oldGoals=GetQuestLogTitle,GetNumQuestLogEntries,GetNumQuestLeaderBoards
        local oldGet,oldSet,oldEvent=GetQuestLogSelection,SelectQuestLogEntry,event
        function assist:IsEnabled(key) return key=="autoQuestAccept" or key=="autoQuestTurnin" end
        function GetQuestLogSelection() return 2 end
        function SelectQuestLogEntry(i) selection=selection+1 end
        function GetNumQuestLogEntries() return 4 end
        function GetQuestLogTitle(i)
            if i==1 then return "Zone",0,nil,1 end
            if i==2 then return "Failed",12,nil,nil,nil,-1 end
            if i==3 then return "Working",12,nil,nil,nil,nil,1 end
            return "Ready",12,nil,nil,nil,1
        end
        function GetNumQuestLeaderBoards(i) return i<=2 and 0 or 2 end
        local mod=assist.modules.autoQuestAccept
        event="QUEST_LOG_UPDATE"
        mod.events[event](mod)
        assert(selection==0,"automatic turn-in moved the map and log selection")
        for i,name in ipairs({"Zone","Failed","Working","Ready","Hidden in collapsed log","New"}) do
            local b=CreateFrame("Button","QuestTitleButton"..i)
            b.isActive=i==6 and 0 or 1
            b:SetText(name)
            function b:Click() clicked=self:GetText() end
        end
        event="QUEST_GREETING"
        mod.events[event](mod)
        assert(clicked=="New")
        QuestTitleButton6:Hide()
        mod.events[event](mod)
        assert(clicked=="Ready","header, failed or incomplete quest was clicked")
        for i=1,6 do _G["QuestTitleButton"..i]=nil end
        assist.IsEnabled=oldEnabled
        GetQuestLogTitle,GetNumQuestLogEntries,GetNumQuestLeaderBoards=oldTitle,oldSize,oldGoals
        GetQuestLogSelection,SelectQuestLogEntry,event=oldGet,oldSet,oldEvent
    end
    IsAltKeyDown=oldAlt
    assert(rewardIcon.uv[1]==4/64 and rewardIcon.uv[4]==60/64)
    local oldGossip=GossipFrameUpdate
    local row,spacer,service=action("GossipTitleButton1",300),action("GossipTitleButton2",300),action("GossipTitleButton3",300)
    function row:GetTextHeight() return 32 end
    function service:GetTextHeight() return 14 end
    local hit
    service:SetScript("OnClick",function() hit=this:GetID() end)
    function GossipFrameUpdate()
        GossipFrame.buttonIndex=4
        spacer:SetHeight(60)
        spacer:Hide()
        service:SetID(1)
    end
    run("Gossip")
    GossipFrameUpdate()
    call(service,"OnClick")
    assert(row:GetHeight()==37 and spacer:GetHeight()==12 and service:GetHeight()==20 and hit==1)
    GossipFrameUpdate=oldGossip
    GossipTitleButton1,GossipTitleButton2,GossipTitleButton3=nil,nil,nil
    cancel:SetPoint("BOTTOMRIGHT",QuestFrame,"BOTTOMRIGHT",-39,73)
    call(QuestFrameProgressPanel,"OnShow")
    assert(not corner:IsShown() and progress.ink==0)
    for _,b in ipairs({continue,cancel,goodbye}) do
        assert(b._dfActionSkin and b.x==(b==continue and 6 or -6) and b.y==4)
        assert(b.y+b:GetHeight()==26)
    end
    for _,owner in ipairs({QuestFrame,GossipFrame}) do
        local bg=owner.dfCustomBg
        local inset=getglobal(bg:GetName().."Inset")
        assert(bg.paperBottom==27 and inset.y==26 and inset.x==-6)
        assert(owner:GetHeight()-70-12==496 and bg.x==-34)
        assert(bg.paper.path==DFUI:GetInfoOrCons("tex").."panels\\questlog_right_bg.blp")
        local uv=bg.paper.uv
        assert(uv[1]==0 and uv[2]==1 and uv[3]==0 and uv[4]*512==347.5)
        assert(bg.paperBottom>=inset.y and bg.paperBottom<=inset.y+3)
    end
    dofile("tests/panel_matrix.lua")(log,"quest dialogs",function(w,h,px)
        assert(384<=w and 104+578<=h)
        for _,sf in ipairs(viewports) do
            assert(sf:GetWidth()==300 and sf:GetHeight()==403 and sf.y==-65)
            assert(sf.x==(sf==GossipGreetingScrollFrame and 8 or 5))
            assert((496+sf.y-sf:GetHeight()-26)*px>=1)
        end
    end)
    local book=DFUI.SkinQuestStyleFrame(CreateFrame("Frame","DFTestBook"),{name="DFTestBookBg"})
    assert(book.paperBottom==6 and DFTestBookBgInset.y==12 and book.paper.uv[4]==.70)
    DFUI.CreateParchment=oldParchment
    log("PASS: Quest and Gossip footer, native re-anchoring, scroll clearance and unchanged book layout")
end

local function find(predicate)
    for _, f in ipairs(frames) do if predicate(f) then return f end end
    error("frame not found")
end
local function labeled(text)
    return find(function(f) return f.label and f.label.content == DFUI.L(text) end)
end
local function send(f, e, a)
    event = e
    call(f, "OnEvent", a)
end
local now = 10
function GetTime() return now end
local function tick(f, dt)
    now = now + dt
    if f:GetScript("OnUpdate") then call(f, "OnUpdate", dt) end
end
BOOKTYPE_SPELL, BOOKTYPE_PET = "spell", "pet"
SpellBookFrame, GameTooltip = CreateFrame(), CreateFrame()
-- Deterministic widths for the shared offscreen text measurement helper.
local makeFontString = UIParent.CreateFontString
function UIParent:CreateFontString()
    local f = makeFontString(self)
    function f:GetStringWidth()
        local _, n = string.gsub(self:GetText(), "[^\128-\191]", "")
        return n * 10
    end
    return f
end
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:IsOwned(owner) return self:IsShown() and self.owner == owner end
function GameTooltip:SetSpell(i,b) self.spell, self.book = i,b end
function GameTooltip:SetTradeSkillItem(i,j) self.recipe, self.material = i,j end
GameTooltip.SetCraftSpell, GameTooltip.SetCraftItem = GameTooltip.SetTradeSkillItem, GameTooltip.SetTradeSkillItem
PlaySound, IsShiftKeyDown, CloseTradeSkill, CloseCraft, GetItemInfo = noop, noop, noop, noop, noop
local pet, tabs, missing, rankMode = 3, 1
function GetNumSpellTabs() return tabs end
function GetSpellTabInfo(i)
    if i <= tabs and i ~= missing then return "Tab"..i, "tex", (i-1)*120, 120 end
end
function HasPetSpells() return pet end
function GetSpellName(i, b)
    if b == "pet" then return "Pet"..i end
    if i == 1 then return "Cooking" elseif i == 2 then return "Alchemy" end
    if rankMode and (i == 3 or i == 4) then return "Sample", "Rank "..(i-2) end
    return "Spell"..i
end
function GetSpellTexture(i,b) return b..i end
local actions, scans, cools, casts = 0, 0, 0, 0
function GetSpellCooldown() cools = cools+1; return 0,0,1 end
CooldownFrame_SetTimer = noop
function HasAction(i) return true end
function GetBindingKey(b) return b end
local scanner = {FindText=noop, NumLines=function() return 0 end}
function scanner:SetSpell(i,b) scans = scans+1 end
function scanner:SetAction(i) actions = actions+1; self.slot = i end
local rank
function scanner:GetLine()
    if rankMode and self.slot == 61 then return "Sample",rank end
    return "Slot"..self.slot
end
function DFUI_Libs.libtipscan:GetScanner() return scanner end
function CastSpell(i,b) casts = casts+1 end

-- Load the event receiver under the test frame registry, without using a real character database.
dofile("modules/panels/trainerdata.lua")
DFUI:WatchTrainer()
local trainer = find(function(f) return rawget(f,"TRAINER_SHOW") end)
send(trainer,"PLAYER_ENTERING_WORLD")
local db = DFUI_TrainerSpells.MAGE
db.example = {name="Example",rankNum=1,rank="Rank 1",levelReq=24,category="Tab1",icon="Icon"}
local services, fail = 0, false
function GetNumTrainerServices() return services end
function GetTrainerServiceInfo(i)
    if i == 1 then return "Tab1" end
    if i == 3 and fail then error("unavailable") end
    return "Future"..i,"Rank 1"
end
function GetTrainerServiceIcon(i) if i > 1 then return "Tex" end end
function GetTrainerServiceLevelReq() return 50 end
local rescan = SlashCmdList.DFTRAINER
rescan("rescan")
assert(db.example and not db._scanned)
services, fail = 3, true
rescan("scan")
assert(db.example and not db["Future2|Rank 1"] and not db._scanned)
fail = false
rescan("rescan")
assert(db.example and db["Future2|Rank 1"] and db["Future3|Rank 1"])
services = 4
rescan("rescan")
assert(db["Future4|Rank 1"] and db.example)
log("PASS: trainer closed, mid-scan failure, complete merge and forced rescan")

local actualUnlearned=DFUI.GetSpellbookUnlearned
do
    local oldTabs,oldTab,oldSpell=GetNumSpellTabs,GetSpellTabInfo,GetSpellName
    local oldTrees,oldTree,oldCount,oldTalent=GetNumTalentTabs,GetTalentTabInfo,GetNumTalents,GetTalentInfo
    local names={"综合","武器","狂怒","坐骑"}
    local empty
    function GetNumSpellTabs() return table.getn(names) end
    function GetSpellTabInfo(i) return names[i],"tex",i-1,i==empty and 0 or 1 end
    function GetSpellName(i) return "已学"..i,"1" end
    function GetNumTalentTabs() return 1 end
    function GetTalentTabInfo() return "防御" end
    function GetNumTalents() return 1 end
    function GetTalentInfo() return "破釜沉舟","icon",3,1,0,1 end
    local function sample(key,name,cat)
        db[key]={name=name,rankNum=2,rank="2",levelReq=12,category=cat,icon="Icon"}
    end
    sample("bash","盾击"," 防御 ")
    sample("known","已学1","防御")
    sample("general","通用技能","综合")
    sample("mount","收藏","坐骑")
    sample("unknown","未知",nil)
    local function verify(index)
        send(trainer,"SPELLS_CHANGED")
        local result=DFUI:GetSpellbookUnlearned()
        assert(result.nextRank["已学1"]==12 and db.bash.name=="盾击")
        local n=0
        for ti,list in pairs(result.byTab) do
            n=n+1
            if names[ti]=="综合" then
                assert(table.getn(list)==1 and list[1].name=="通用技能")
            else
                assert(ti==index and table.getn(list)==2 and list[1].name=="盾击")
                assert(list[2].isTalent and list[2].name=="破釜沉舟")
            end
        end
        assert(n==(index and 2 or 1))
    end
    verify()
    names[5],empty="防御",5
    verify()
    empty=nil
    verify(5)
    names={"武器","防御","综合","坐骑"}
    verify(2)
    names={"武器","综合","坐骑"}
    verify()
    db.bash,db.known,db.general,db.mount,db.unknown=nil,nil,nil,nil,nil
    GetNumSpellTabs,GetSpellTabInfo,GetSpellName=oldTabs,oldTab,oldSpell
    GetNumTalentTabs,GetTalentTabInfo,GetNumTalents,GetTalentInfo=oldTrees,oldTree,oldCount,oldTalent
    DFUI:InvalidateUnlearnedCache()
    log("PASS: unlearned trainer and talent entries require a populated matching page across reorder")
end
local function runWithTextures(module)
    -- Capture textures at construction, including art shared across spell types.
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent)
        if template=="SpellBookSkillLineTabTemplate" then
            assert(kind=="CheckButton")
            f:SetWidth(32)
            f:SetHeight(32)
            function f:SetNormalTexture(path) self.normalIcon=path end
            f:SetScript("OnEnter",function()
                GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
                GameTooltip:SetText(this.tooltip)
                GameTooltip:Show()
            end)
            f:SetScript("OnLeave",function() GameTooltip:Hide() end)
        end
        function f:SetHitRectInsets(...) self.hit=arg end
        local highlight=f.SetHighlightTexture
        function f:SetHighlightTexture(path)
            self.hoverPath=path
            if highlight then return highlight(self,path) end
        end
        function f:SetChecked(value) self.checked=value end
        local framePoint=f.SetPoint
        function f:SetPoint(side,anchor,relative,x,y)
            framePoint(self,side,anchor,relative,x,y)
            if side=="TOPLEFT" then self.topOffset=y end
            self.at,self.to,self.edge=side,anchor,relative
        end
        local font=f.CreateFontString
        function f:CreateFontString(...)
            local fs=font(self,unpack(arg))
            fs.parent=self
            function fs:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.fontPath,self.fontSize,self.fontFlags=path,size,flags end
            function fs:GetStringHeight() return self.measuredHeight or self.fontSize end
            local point=fs.SetPoint
            function fs:SetPoint(side,anchor,relative,x,y)
                point(self,side,anchor,relative,x,y)
                self.at,self.to,self.edge=side,anchor,relative
                if side=="LEFT" and relative=="TOPLEFT" then self.leftInset=x end
            end
            function fs:SetTextColor(r,g,b) self.r,self.g,self.b=r,g,b end
            function fs:SetShadowOffset(x,y) self.sx,self.sy=x,y end
            function fs:SetShadowColor(r,g,b,a) self.shadowAlpha=a; self.blackShadow=r==0 and g==0 and b==0 and a==1 end
            return fs
        end
        function f:CreateTexture(_,layer)
            local region=create("Texture",nil,self)
            region.layer=layer
            local anchor=region.SetPoint
            function region:SetPoint(side,target,edge,x,y)
                anchor(self,side,target,edge,x,y)
                if edge=="CENTER" and side=="TOPLEFT" then self.x1,self.y1=x,-y end
                if edge=="CENTER" and side=="BOTTOMRIGHT" then self.x2,self.y2=x,-y end
                self.to=target
            end
            function region:SetAlpha(a) self.opacity=a end
            function region:SetGradientAlpha(axis) self.gradient=axis end
            function region:SetTexture(path,g,b,a) self.texture,self.fillAlpha=path,a end
            function region:GetTexture() return self.texture end
            function region:SetBlendMode(mode) self.blend=mode end
            function region:SetVertexColor(r,g,b) self.tintRed=r; self.gold=r==1 and g==0.82 and b==0 end
            function region:SetTexCoord(l,r,t,b) self.uvTop,self.uvLeft,self.uvRight,self.uvBottom=t,l,r,b end
            return region
        end
        return f
    end
    if type(module)=="function" then module() else run(module) end
    local decorated=CreateFrame
    CreateFrame=create
    -- Keep the same texture and font instrumentation for lazily allocated rows.
    if module=="SpellBook" or module=="TradeSkill" then
        local owner=module=="SpellBook" and DFUI_SpellBookFrame or DFUI_ProfessionFrame
        function CreateFrame(kind,name,parent,template)
            local p=parent
            while p do
                if p==owner then return decorated(kind,name,parent,template) end
                p=p.parent
            end
            return create(kind,name,parent,template)
        end
    end
end
do
    local original=UnitClass
    UnitClass=function() return nil,nil end
    runWithTextures("SpellBook")
    local book=DFUI_SpellBookFrame
    local face=book.portrait
    assert(not string.find(face.texture or "","UI-Classes-Circles.tga",1,true))
    UnitClass=function() return "Mage","MAGE" end
    send(book,"PLAYER_ENTERING_WORLD")
    assert(string.find(face.texture,"INV_Misc_Book_09",1,true) and face.width==56/math.sqrt(2))
    UnitClass=original
    send(book,"PLAYER_ENTERING_WORLD")
    log("PASS spellbook: book artwork independent of class, square fallback fits socket")
end
local function checkPortrait(panel,size)
    local icon,corner=panel.portrait,panel.edges[1]
    assert(icon.to==corner and icon.layer=="ARTWORK" and corner.layer=="OVERLAY")
    assert(corner.width==75 and corner.height==75 and icon.width==size and icon.height==size)
    assert(icon.x==.75 and icon.y==-.75 and corner.x==-13 and corner.y==16)
end
do
    local center=CenterFrame
    CenterFrame=noop
    QuestLogFrame=CreateFrame("Frame","QuestLogFrame")
    QuestLogFrameCloseButton=CreateFrame("Button","QuestLogFrameCloseButton")
    QuestLogTitleText=QuestLogFrame:CreateFontString()
    ItemTextFrame=CreateFrame("Frame","ItemTextFrame")
    ItemTextScrollFrame=CreateFrame("ScrollFrame","ItemTextScrollFrame")
    runWithTextures("QuestLog")
    runWithTextures("ItemText")
    CenterFrame=center
    for _,panel in ipairs({assert(DFUI_QuestLogBg),assert(DFUI_ItemTextBg)}) do
        checkPortrait(panel,60)
        assert(panel.portrait.texture=="Interface\\QuestFrame\\UI-QuestLog-BookIcon")
    end
    log("PASS: quest and reading book icons share the centered 60-unit crop")
end
do
    local oldHeight,oldCount=CLASS_TRAINER_SKILL_HEIGHT,CLASS_TRAINER_SKILLS_DISPLAYED
    local oldWidth=UIDropDownMenu_SetWidth
    UIDropDownMenu_SetWidth=function(width,f) f:SetWidth(width+50) end
    runWithTextures(function()
        dofile("tests/trainer_fixture.lua")
        run("Trainer")
        assert(DFUI_TrainerBg.width==338 and DFUI_TrainerBg.height==424)
        assert(DFUI_TrainerListInset and not DFUI_TrainerDetailInset)
        assert(string.find(DFUI_TrainerListInset.bg.texture,"trainer.blp",1,true))
        assert(not ClassTrainerDetailScrollFrame:IsShown() and not ClassTrainerCancelButton:IsShown())
        assert(ClassTrainerTrainButton.anchorTarget==DFUI_TrainerBg and ClassTrainerMoneyFrame.anchorTarget==DFUI_TrainerBg)
        assert(ClassTrainerListScrollFrame.height==330 and ClassTrainerSkill1.to==ClassTrainerListScrollFrame)
    end)
    UIDropDownMenu_SetWidth=oldWidth
    CLASS_TRAINER_SKILL_HEIGHT,CLASS_TRAINER_SKILLS_DISPLAYED=oldHeight,oldCount
    log("PASS: trainer single inset, retained native footer and 10.1 list atlas")
end
local sb = assert(DFUI_SpellBookFrame)
checkPortrait(sb,56/math.sqrt(2))
assert(string.find(sb.portrait.texture,"INV_Misc_Book_09",1,true))
local function showBook()
    sb:Show()
    call(sb, "OnShow")
    -- The fixture does not propagate OnShow to the action-button tracker.
    for _,child in ipairs(frames) do
        if child.parent==sb and rawget(child,"ACTIONBAR_SLOT_CHANGED") and child:GetScript("OnShow") then
            call(child,"OnShow")
        end
    end
end
showBook()
sb:Hide()
-- Normal scenarios below inspect the page after the frame. Keep raw events
-- separate here to exercise notifications arriving before a single update.
do
    local build,paint=sb.CreateDynamicTabs,sb.UpdateSpellDisplay
    local rebuilds,paints=0,0
    function sb:CreateDynamicTabs(restore)
        rebuilds=rebuilds+1
        return build(self,restore)
    end
    function sb:UpdateSpellDisplay()
        paints=paints+1
        return paint(self)
    end
    tabs=2
    for i=1,20 do send(sb,"SPELLS_CHANGED") end
    assert(rebuilds==0 and paints==0,"hidden tab change must wait for open")
    showBook()
    assert(rebuilds==1 and paints==1 and sb.sideByIndex[2])
    local previous=sb.sideByIndex[2]
    tabs=1
    send(sb,"SPELLS_CHANGED")
    local current=this
    this=previous
    previous:GetScript("OnClick")()
    this=current
    assert(not sb.sideByIndex[2] and sb.selectedTabIndex~=2 and not sb:GetScript("OnUpdate"))
    tabs=2
    send(sb,"SPELLS_CHANGED")
    tick(sb,.016)
    rebuilds,paints=0,0
    for i=1,20 do
        tabs=1+math.mod(i,2)
        send(sb,"SPELLS_CHANGED")
        send(sb,"ACTIONBAR_SLOT_CHANGED",61)
    end
    tick(sb,.016)
    assert(rebuilds==1 and paints==1 and not sb.sideByIndex[2] and not sb:GetScript("OnUpdate"))
    rebuilds,paints=0,0
    for i=1,20 do send(sb,"SPELLS_CHANGED") end
    tick(sb,.016)
    assert(rebuilds==0 and paints==1,"same layout only refreshes the list once")
    local oldCast=IsCurrentCast
    IsCurrentCast=function(i) return i==1 end
    send(sb,"SPELLS_CHANGED")
    local before=cools
    send(sb,"SPELL_UPDATE_COOLDOWN")
    send(sb,"CURRENT_SPELL_CAST_CHANGED")
    assert(cools>before and sb.spellButtons[1].casting:IsShown())
    IsCurrentCast=noop
    send(sb,"CURRENT_SPELL_CAST_CHANGED")
    assert(not sb.spellButtons[1].casting:IsShown())
    send(sb,"PLAYER_REGEN_DISABLED")
    assert(paints==2 and not sb:GetScript("OnUpdate"))
    IsCurrentCast=oldCast
    tabs=2
    send(sb,"SPELLS_CHANGED")
    sb:Hide()
    tick(sb,.016)
    assert(rebuilds==0 and not sb:GetScript("OnUpdate"))
    showBook()
    assert(rebuilds==1 and sb.sideByIndex[2])
    local combat=UnitAffectingCombat
    UnitAffectingCombat=function() return true end
    tabs=1
    send(sb,"SPELLS_CHANGED")
    assert(rebuilds==2 and not sb.sideByIndex[2] and not sb:GetScript("OnUpdate"))
    UnitAffectingCombat=combat
    local previous,cast,wrong=GetSpellName,CastSpell,0
    GetSpellName=function(i,b)
        if i==1 then return "Replacement","Rank 3" end
        return previous(i,b)
    end
    CastSpell=function() wrong=wrong+1 end
    send(sb,"SPELLS_CHANGED")
    assert(DFUI_CUR_PROFILE.__spellBook.knownSpells.Replacement==3)
    call(sb.spellButtons[1].iconBtn,"OnClick","LeftButton")
    assert(wrong==0 and sb.spellButtons[1].rawName=="Replacement")
    GetSpellName,CastSpell=previous,cast
    send(sb,"SPELLS_CHANGED")
    sb:Hide()
    sb.CreateDynamicTabs,sb.UpdateSpellDisplay=build,paint
    log("PASS: hidden, reopen, 20 changing and 20 identical spell events, binding merge, close and combat")
end
local function spellsChanged()
    send(sb,"SPELLS_CHANGED")
    tick(sb,.016)
end
showBook()
do
    local function page(x)
        return find(function(f)
            return f.anchorPoint=="BOTTOMRIGHT" and f.anchorTarget==sb and f.x==x and f.y==26
        end)
    end
    local prev,nextPage=page(-66),page(-31)
    local host=nextPage.parent
    call(prev,"OnEnter")
    assert(not host.dfEffects or not host.dfEffects.corner)
    call(nextPage,"OnEnter")
    assert(host.dfEffects.corner.draw and host.dfEffects.corner.data.open)
    call(nextPage,"OnLeave")
    assert(not host.dfEffects.corner.draw)
    call(nextPage,"OnEnter")
    call(host,"OnHide")
    assert(not host.dfEffects.corner.draw and sb.currentPage==1)
end
assert(sb.actionBindMap.Slot61 == "MULTIACTIONBAR1BUTTON1" and not sb.actionBindMap.Slot73)
scans = 0
call(sb,"OnMouseWheel",-1)
assert(sb.currentPage == 2 and sb.spellButtons[1].spellIndex == 13 and scans == 0)
actions, scans = 0, 0
for i=1,10 do send(sb,"ACTIONBAR_SLOT_CHANGED",i) end
assert(actions == 0)
tick(sb,0.016)
assert(scans == 0 and actions == 10 and not sb:GetScript("OnUpdate"))
log("PASS: page 0 spell scans, 10 slots after flush",scans,actions)
send(sb,"ACTIONBAR_SLOT_CHANGED",1)
sb:Hide()
cools = 0
send(sb,"SPELL_UPDATE_COOLDOWN")
tick(sb,0.016)
assert(cools == 0 and actions == 10)
showBook()
assert(cools == 12)
call(sb.petTab,"OnClick")
local first = sb.spellButtons[1]
assert(first.spellName == "Pet1")
pet = nil
send(sb,"UNIT_PET","player")
assert(sb.bookType == "spell" and first.bookType == "spell" and first.spellName == "Cooking")
pet = 2
send(sb,"PET_BAR_UPDATE")
call(sb.petTab,"OnClick")
pet = 0
send(sb,"PET_BAR_UPDATE")
assert(first.bookType == "spell" and not sb.petTab:IsShown())
tabs = 0
spellsChanged()
assert(not first:IsShown() and not first.spellIndex and not first.bookType)
tabs = nil
spellsChanged()
assert(not first:IsShown() and not first.spellIndex)
tabs, missing = 2, 1
spellsChanged()
assert(sb.selectedTabIndex == 2 and first.spellIndex == 121)
missing = nil
spellsChanged()
call(sb.Tabs[1],"OnClick")
assert(first.spellName == "Cooking")
log("PASS: hidden cooldown 0, pet removal by both events, empty and partial spell data")
do
    local learn,original=DFUI.Motion.learned,GetSpellName
    local added={}
    DFUI.Motion.learned=function(kind,name,icon)
        assert(kind=="skill")
        table.insert(added,{name,icon})
    end
    local current,level="TestSpell","Rank 1"
    function GetSpellName(i,b)
        if i==10 and b=="spell" then return current,level end
        return original(i,b)
    end
    send(sb,"PLAYER_ENTERING_WORLD")
    spellsChanged()
    assert(not added[1])
    current="Learn A"
    send(sb,"LEARNED_SPELL_IN_TAB")
    spellsChanged()
    assert(added[1][1]==current and added[1][2]=="spell10" and not added[2])
    level="Rank 2"
    spellsChanged()
    send(sb,"LEARNED_SPELL_IN_TAB")
    assert(not added[2])
    current="Learn B"
    spellsChanged()
    send(sb,"LEARNED_SPELL_IN_TAB")
    assert(added[2][1]==current and not added[3])
    current="Unconfirmed"
    spellsChanged()
    assert(not added[3])
    DFUI.Motion.learned,GetSpellName=learn,original
    send(sb,"PLAYER_ENTERING_WORLD")
    spellsChanged()
end
rankMode, rank = true, "等级 1"
spellsChanged()
call(labeled("显示法术等级"),"OnClick")
local low, high = sb.spellButtons[3], sb.spellButtons[4]
assert(low.spellIndex == 3 and high.spellIndex == 4)
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
actions = 0
tick(sb,0.016)
assert(actions == 1 and low.bindKey:IsShown() and not high.bindKey:IsShown())
rank = "Rank 2"
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
tick(sb,0.016)
assert(not low.bindKey:IsShown() and high.bindKey:IsShown())
rank = nil
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
tick(sb,0.016)
assert(not low.bindKey:IsShown() and not high.bindKey:IsShown())
CURRENT_ACTIONBAR_PAGE = 2
send(sb,"ACTIONBAR_PAGE_CHANGED")
tick(sb,0.016)
assert(sb.actionBindMap.Slot13 == "ACTIONBUTTON1" and not sb.actionBindMap.Slot1)
CURRENT_ACTIONBAR_PAGE = 1
function GetBonusBarOffset() return 1 end
send(sb,"UPDATE_BONUS_ACTIONBAR")
tick(sb,0.016)
assert(sb.actionBindMap.Slot73 == "ACTIONBUTTON1")
do
    local savedLine, bonus, text = scanner.GetLine, GetBonusBarOffset, GetActionText
    function scanner:GetLine()
        if self.slot==88 then return "破釜沉舟" end
        return savedLine(self)
    end
    function GetActionText(slot) if slot==88 then return "" end end
    send(sb,"ACTIONBAR_SLOT_CHANGED",88)
    tick(sb,.016)
    assert(sb.placed["破釜沉舟"] and not sb.actionBindMap["破釜沉舟"])
    function GetBonusBarOffset() return 2 end
    send(sb,"UPDATE_BONUS_ACTIONBAR")
    tick(sb,.016)
    assert(sb.actionBindMap["破釜沉舟"]=="ACTIONBUTTON4")
    GetBonusBarOffset=bonus
    send(sb,"UPDATE_BONUS_ACTIONBAR")
    tick(sb,.016)
    assert(sb.placed["破釜沉舟"] and not sb.currentActions["破釜沉舟"] and not sb.actionBindMap["破釜沉舟"])
    scanner.GetLine,GetActionText=savedLine,text
    log("PASS spellbook: slot 88 remains placed across stances, binding only on active page")
end
BonusActionButton1 = CreateFrame()
function ActionButton_GetPagedID(btn) assert(btn == BonusActionButton1); return 85 end
send(sb,"UPDATE_BINDINGS")
tick(sb,0.016)
assert(sb.actionBindMap.Slot85 == "ACTIONBUTTON1" and not sb.actionBindMap.Slot73)
log("PASS: rank, duplicate slot events, ambiguous name, page, stance and native slot resolution")

local info, icons, cd, stock, profession = 0, 0, 0, 8, "Cooking"
local made, crafted
function GetTradeSkillLine() return profession,40,75 end
function GetNumTradeSkills() return 300 end
function GetTradeSkillInfo(i)
    info = info+1
    return "Recipe"..i, "easy", i == 2 and stock or 8
end
function GetTradeSkillIcon(i) icons = icons+1; return "Icon"..i end
function GetTradeSkillNumReagents() return 0 end
function GetTradeSkillCooldown() return cd end
function GetTradeSkillDescription() return "Description" end
function DoTradeSkill(i,count) made = i end
local crafts = {"Alpha","Beta","Gamma"}
local sub, kind, have = {}, "easy", nil
function GetCraftName() return "Enchanting" end
function GetNumCrafts() return table.getn(crafts) end
function GetCraftInfo(i) return crafts[i],sub[i] or "",kind,0 end
function GetCraftIcon(i) return "CraftIcon"..i end
function GetCraftNumReagents() return have and 1 or 0 end
function GetCraftReagentInfo() return "Dust","Icon",2,have end
GetCraftDescription, GetCraftCooldown = GetTradeSkillDescription, GetTradeSkillCooldown
function DoCraft(i) crafted = i end
function SetPortraitToTexture(icon, path) icon:SetTexture(path); icon.round=true; icon.roundPath=path end
runWithTextures("TradeSkill")
local prof = assert(DFUI_ProfessionFrame)
checkPortrait(prof,58)
do
    local fmt=ERR_LEARN_RECIPE_S
    ERR_LEARN_RECIPE_S="New recipe: %s."
    local stew=({zhCN="丛林大杂烩",deDE="Dschungeleintopf",esES="Estofado de la Selva",ruRU='Похлебка "Джунгли"'})[GetLocale()] or "Jungle Stew"
    assert(DFUI.RecipeProfession(stew)=="Cooking" and not DFUI.RecipeProfession(stew.." X"))
    send(prof,"CHAT_MSG_SYSTEM","New recipe: "..stew..".")
    local f=assert(DFUI.Motion.notices.recipe[1])
    local expected=GetLocale()=="esES" and "Estofado de la\nSelva" or stew
    assert(f:IsShown() and f.icon.roundPath=="Interface\\Icons\\INV_Misc_Food_15")
    assert(f.nameLine:GetText()==expected,f.nameLine:GetText())
    DFUI.Motion.stop(f,"notice")
    ERR_LEARN_RECIPE_S=fmt
end
send(prof,"TRADE_SKILL_SHOW")
do
    local learn,fmt=DFUI.Motion.learned,ERR_LEARN_RECIPE_S
    local count=0
    DFUI.Motion.learned=function(kind,name,icon)
        assert(kind=="recipe" and name=="Recipe1" and icon=="Interface\\Icons\\INV_Misc_Food_15",tostring(icon))
        count=count+1
    end
    ERR_LEARN_RECIPE_S="New recipe: %s."
    send(prof,"CHAT_MSG_SYSTEM","New item: Recipe1.")
    send(prof,"CHAT_MSG_SYSTEM","New recipe: Recipe1.")
    assert(count==1)
    local info=GetItemInfo
    function GetItemInfo(name) return name,nil,nil,nil,nil,nil,nil,nil,"cached" end
    DFUI.Motion.learned=function(kind,name,icon)
        assert(kind=="recipe" and name=="New potion" and icon=="cached")
        count=count+1
    end
    send(prof,"CHAT_MSG_SYSTEM","New recipe: New potion.")
    assert(count==2)
    GetItemInfo=info
    DFUI.Motion.learned,ERR_LEARN_RECIPE_S=learn,fmt
end
do
    local first,second=prof.Tabs[1],prof.Tabs[2]
    assert(first.x==22 and first.y==-30 and first.width==100 and second.x==1)
    assert(first.Left.width==35 and first.Right.width==37 and first.LeftActive.height==42)
    assert(prof.selectedTab.Text.y==-3)
    local book=sb.Tabs[1]
    assert(book.x==8 and book.y==-30 and book.Left.width==book.width/2 and book.Right.width==book.width/2)
    assert(book.LeftActive.height==39 and book.Left.height==36 and book.Text.y==2)
    log("PASS: profession TabSystem layout and preserved spellbook tabs")
    local num,line,spell,passive,cast,pick=GetNumSkillLines,GetSkillLineInfo,GetSpellName,IsSpellPassive,CastSpell,PickupSpell
    local mining=({zhCN={"采矿","熔炼"},zhTW={"採礦","熔煉"},enUS={"Mining","Smelting"},
        deDE={"Bergbau","Verhüttung"},frFR={"Minage","Fondre"},esES={"Minería","Fundición"},
        ruRU={"Горное дело","Выплавка металлов"},koKR={"채광","제련술"}})[GetLocale()]
    local lines={"生存","珠宝加工",mining[1],"生存技能","Cooking","Fishing"}
    local spells={"Cooking","珠宝",mining[2],"寻找矿物","生存","Fishing","Basic Campfire"}
    local level,clicked,dragged=225
    function GetNumSkillLines() return table.getn(lines) end
    function GetSkillLineInfo(i) return lines[i],nil,nil,level,0,0,i==1 and 1 or 300 end
    function GetSpellName(i) return spells[i] or "Spell"..i end
    function IsSpellPassive() return false end
    function CastSpell(i,b) assert(b=="spell"); clicked=i end
    function PickupSpell(i,b) assert(b=="spell"); dragged=i end
    local hide,oldIndex,oldPage,show=HideUIPanel,sb.selectedTabIndex,sb.currentPage,ShowUIPanel
    function HideUIPanel(frame) assert(frame==SpellBookFrame); sb:Hide() end
    function ShowUIPanel(frame) assert(frame==SpellBookFrame); sb:Show() end
    local prior=ToggleGameMenu
    runWithTextures(function() call(sb.professionTab,"OnClick") end)
    local page=assert(sb.professionPage)
    do
        local inset=DFUI_SpellBookInset
        assert(inset:IsVisible() and inset.width==517 and inset.height==473)
        for _,part in ipairs({"spellbook_retail_page1.tga","spellbook_retail_page2.tga"}) do
            local paper=find(function(t) return t.parent==inset and t.texture and string.find(t.texture,part,1,true) end)
            assert(not paper:IsShown())
        end
        assert(page.paperInset==inset and inset.corners.bl:IsVisible() and inset.edges.bot:IsVisible())
        for _,part in ipairs(page.paperParts) do
            assert(part.parent==inset and part.layer=="ARTWORK" and part:IsVisible())
        end
        local spine=find(function(t) return t.parent==inset and t.x==7 and t.y==-27 and t.width==64 end)
        assert(spine.height==424 and spine.uvTop==0 and spine.uvBottom==459/512)
        local strips,base=0,0
        for _,t in ipairs(frames) do
            if t.parent==inset and t.texture and string.find(t.texture,"professions-book-",1,true) then
                if t.y==-451 then
                    assert(t.uvTop==459/512 and t.uvBottom==494/512 and t.height-t.y==494)
                    base=base+t.width
                elseif t.x==71 then
                    assert(t.uvLeft==spine.uvRight)
                    assert(t.width+spine.width==493 and t.y~=-347)
                    strips=strips+t.height
                end
            end
        end
        local aid=find(function(t) return t.parent==inset and t.y==-347 and t.x==71 end)
        assert(string.find(aid.texture,"book-firstaid-source.blp",1,true) and aid.width==429 and aid.height==52)
        assert(aid.uvLeft==68/512 and aid.uvRight==1 and aid.uvTop==405/512 and aid.uvBottom==459/512)
        assert(strips+aid.height==spine.height and base==513)
        log("PASS: profession ribbon continuous, bottom transparent rows excluded")
    end
    assert(sb:IsShown() and sb.inProfessions and page.parent==sb and not prof:IsShown())
    call(sb,"OnMouseWheel",-1)
    assert(sb.currentPage==oldPage and not sb.quickBind:IsVisible())
    assert(sb.selectedTab==sb.professionTab and not sb.filterButton:IsShown() and not sb.searchBox.parent:IsShown())
    assert(not sb.selectedRightTab and not sb.sideByIndex[1]:IsShown())
    call(sb.bookTab,"OnClick")
    assert(DFUI_SpellBookInset:IsVisible())
    for _,part in ipairs(page.paperParts) do assert(not part:IsShown()) end
    for _,part in ipairs({"spellbook_retail_page1.tga","spellbook_retail_page2.tga"}) do
        local paper=find(function(t) return t.parent==DFUI_SpellBookInset and t.texture and string.find(t.texture,part,1,true) end)
        assert(paper:IsVisible())
    end
    assert(not page:IsShown() and sb.selectedTabIndex==oldIndex and sb.currentPage==oldPage and ToggleGameMenu==prior)
    assert(sb.filterButton:IsShown() and sb.searchBox.parent:IsShown() and sb.sideByIndex[1]:IsShown())
    call(sb.professionTab,"OnClick")
    send(prof,"TRADE_SKILL_CLOSE")
    send(prof,"CRAFT_CLOSE")
    assert(sb:IsShown() and not prof:IsShown())

    local rows=page.rows
    assert(page:IsShown() and not sb.filterButton:IsShown())
    runWithTextures(function()
        local original=DFUI.TrySetTexture
        for _,missing in ipairs({"professions-book-left.blp","professions-book-right.blp","professionsbook.blp","professions-progress-fill.blp"}) do
            function DFUI.TrySetTexture(region,path)
                if string.find(path,missing,1,true) then return false end
                return original(region,path)
            end
            local host=CreateFrame("Frame",nil,UIParent)
            local other=prof:BookPage(host)
            other:Show()
            other:Refresh()
            local first=other.rows[1]
            assert(first.main.hoverPath=="Interface\\Buttons\\ButtonHilight-Square")
            assert(other.fallback and first.fallback and first.value:GetText()=="225 / 300")
            assert(string.find(first.main.rim.texture,"overview2.tga",1,true) and first.main.rim.uvLeft==264/512)
            assert(string.find(first.fill.texture,"rank-jewelcrafting.tga",1,true) and first.fill.uvTop==1/512)
            assert(other.rows[3].name.blackShadow and other.rows[3].description.blackShadow)
            host:Hide()
        end
        function DFUI.TrySetTexture(region,path)
            if string.find(path,"book-firstaid-source.blp",1,true) then return false end
            return original(region,path)
        end
        local host=CreateFrame("Frame",nil,UIParent)
        local other=prof:BookPage(host)
        other:Show()
        other:Refresh()
        local aid=find(function(t) return t.parent==other and t.y==-347 and t.x==71 end)
        assert(not other.fallback and aid.width==429 and aid.uvLeft==68/512 and aid.uvRight==1)
        host:Hide()
        DFUI.TrySetTexture=original
        log("PASS: four missing book assets individually restore coherent legacy art and readable secondary rows")
    end)
    assert(rows[1].name:GetText()=="珠宝加工" and rows[2].name:GetText()==mining[1])
    assert(rows[6].name:GetText()=="生存技能" and not rows[5].bar:IsShown())
    for i,row in ipairs(rows) do
        local square="Interface\\Buttons\\ButtonHilight-Square"
        if i<=2 then assert(not row.main.hoverPath and row.main.icon.tintRed==.85)
        else assert(row.main.hoverPath==square) end
        assert(row.small.hoverPath==square and (not row.second or row.second.hoverPath==square))
    end
    local ring=rows[2].main.hoverRing
    assert(not ring:IsShown() and ring.blend=="ADD" and ring.layer=="OVERLAY")
    assert(string.find(ring.texture,"df_portrait_ring.tga",1,true) and not rows[2].small.hoverRing)
    call(rows[2].main,"OnEnter")
    assert(GameTooltip:IsOwned(rows[2].main) and GameTooltip.spell==3)
    assert(rows[2].main.icon.tintRed==1 and ring:IsVisible() and not rows[1].main.hoverRing:IsShown())
    page:Refresh()
    assert(rows[2].main.icon.tintRed==1 and ring:IsVisible() and not rows[1].main.hoverRing:IsShown())
    call(rows[2].main,"OnLeave")
    assert(not GameTooltip:IsShown())
    assert(not ring:IsShown() and rows[2].main.icon.tintRed==.85)
    call(rows[2].main,"OnEnter")
    call(rows[2].main,"OnHide")
    assert(not ring:IsShown() and rows[2].main.icon.tintRed==.85 and not GameTooltip:IsShown())
    log("PASS: profession round hover, square actions and tooltip leave")
    call(rows[2].main,"OnClick")
    call(rows[2].small,"OnDragStart")
    assert(clicked==3 and dragged==4)
    call(rows[2].small,"OnClick")
    assert(clicked==4)
    call(rows[2].second,"OnClick")
    assert(clicked==3 and rows[2].second.caption:IsShown())
    call(rows[3].small,"OnClick")
    assert(clicked==7)
    function IsSpellPassive(i) return i==3 end
    call(rows[2].main,"OnClick")
    call(rows[2].main,"OnDragStart")
    assert(clicked==7 and dragged==4)
    function IsSpellPassive() return false end
    spells[5]="wrong"
    call(rows[6].main,"OnClick")
    assert(clicked==7)
    spells[5]="生存"
    spellsChanged()
    send(prof,"SPELLS_CHANGED")
    assert(sb.selectedTab==sb.professionTab and page:IsShown())
    call(rows[6].main,"OnClick")
    assert(clicked==5)
    level=226
    send(prof,"SKILL_LINES_CHANGED")
    assert(rows[1].value:GetText()=="226 / 300")
    function GetSkillLineInfo() return "Secondary Skills",1,nil end
    page:Refresh()
    assert(not rows[1].bar:IsShown() and rows[1].main.action.name=="珠宝")
    function GetNumSkillLines() return 0 end
    function GetSpellName() return nil end
    page:Refresh()
    assert(not rows[1].small:IsShown() and not rows[2].main.action and not rows[6].bar:IsShown())
    lines={"Class Skills","Survival","Professions","炼金术","草药学"}
    function GetNumSkillLines() return table.getn(lines) end
    function GetSkillLineInfo(i) return lines[i],i==1 or i==3,1,275,0,5,300 end
    spells={"炼金术","寻找草药"}
    function GetSpellName(i) return spells[i] end
    send(prof,"LEARNED_SPELL_IN_TAB")
    assert(rows[1].value:GetText()=="275 (+5) / 300" and not rows[6].bar:IsShown())
    assert(rows[2].small.action.name=="寻找草药")
    call(rows[2].main,"OnClick")
    assert(clicked==2)
    local oldLine=GetSkillLineInfo
    function GetSkillLineInfo(i) if i==1 then return "Professions",1,nil end end
    page:Refresh()
    assert(rows[2].main.action and rows[2].main.action.index==2,"Folded Herbalism lost Find Herbs")
    assert(DFUI.SkillLineNames[rows[2].name:GetText()]=="Herbalism" and not rows[2].bar:IsShown())
    GetSkillLineInfo=oldLine
    page:Refresh()
    call(rows[1].main,"OnMouseDown")
    spells[1]="工程学"
    lines[4]="工程学"
    send(prof,"SKILL_LINES_CHANGED")
    call(rows[1].main,"OnClick")
    assert(clicked==2)
    -- Vanilla SkillFrame uses header, isExpanded (1/nil). Reproduce the live character.
    do
        local missing=({zhCN="尚未学习",zhTW="尚未學習",enUS="Not learned",deDE="Nicht erlernt",
            frFR="Non appris",esES="Sin aprender",ruRU="Не изучено",koKR="배우지 않음"})[GetLocale()]
        local skills={{"Professions",1,1},{"工程学",nil,nil,300,0,0,300},{"采矿",nil,nil,300,0,0,300},
            {"辅助技能",1,1},{"烹饪",nil,nil,279,0,0,300},{"急救",nil,nil,300,0,0,300},{"生存技能",nil,nil,1,0,0,75}}
        spells={"工程学","寻找矿物","熔炼","烹饪","急救","生存"}
        function GetNumSkillLines() return table.getn(skills) end
        function GetSkillLineInfo(i)
            local v=skills[i]
            return v[1],v[2],v[3],v[4],v[5],v[6],v[7]
        end
        function GetSpellName(i) return spells[i] or "Other"..i end
        send(prof,"SPELLS_CHANGED")
        for i,expected in ipairs({"300 / 300","300 / 300","279 / 300",false,"300 / 300","1 / 75"}) do
            local r=rows[i]
            if expected then
                assert(r.bar:IsShown() and r.value:GetText()==expected)
                local kit=({"engineering","mining","cooking","fishing","alchemy","inscription"})[i]
                assert(r.bar.kit==kit and string.find(r.fill.texture,"professions-progress-fill.blp",1,true))
                assert(r.bar:GetHeight()==20 and r.bar:GetWidth()==(i<=2 and 127 or 128))
                local w=r.bar:GetWidth()
                local left,right=r.bar.capLeft,r.bar.capRight
                assert(left.x+left.width==r.fill.x and left.uvTop==112/128)
                assert(right.x==w-16 and right.uvTop==98/128)
                local fraction=({1,1,279/300,0,1,1/75})[i]
                assert(r.fill.x==16 and r.fill.height==16 and r.fill.uvTop==0 and r.fill.uvBottom==1)
                if r.bar:GetScript("OnUpdate") then tick(r.bar,.6) end
                assert(left:IsShown() and (not not right:IsShown())==(fraction==1))
                assert(not r.bar:GetScript("OnUpdate") and math.abs(r.fill.width-(w-32)*fraction)<1e-6,kit..":"..tostring(r.fill.width)..":"..tostring(r.bar:GetScript("OnUpdate")))
            else
                assert(r.note:GetText()==missing and not r.bar:IsShown() and not r.main.action)
            end
        end
        assert(rows[1].main.rim.uvLeft==111/256 and rows[1].main.icon.round)
        for i=1,2 do
            assert(rows[i].main.icon.blend=="BLEND" and rows[i].main.icon.opacity==.68)
        end
        assert(rows[3].main.icon.opacity==1 and rows[4].main.icon.opacity==.55)
        assert(rows[6].y==-399 and rows[6].main.width==32)
        skills[4][3]=nil
        for i=7,5,-1 do table.remove(skills,i) end
        send(prof,"SKILL_LINES_CHANGED")
        local unknown=rows[4].note:GetText()
        assert(unknown and unknown~=missing and not rows[4].bar:IsShown())
        skills[4][3]=1
        spells[7]="钓鱼"
        send(prof,"SPELLS_CHANGED")
        assert(rows[4].note:GetText()==unknown and rows[4].main.action.index==7)
        table.insert(skills,{"钓鱼",nil,nil,0,0,0,75})
        send(prof,"SKILL_LINES_CHANGED")
        assert(not rows[4].bar.capLeft:IsShown() and not rows[4].bar.capRight:IsShown())
        assert(rows[4].bar:IsShown() and not rows[4].fill:IsShown() and rows[4].value:GetText()=="0 / 75")
        skills[5][4]=75
        send(prof,"SKILL_LINES_CHANGED")
        local fish=rows[4]
        assert(fish.bar.kit=="fishing" and fish.value:GetText()=="75 / 75")
        tick(fish.bar,.25)
        local fullWidth=128-32
        assert(fish.bar.capLeft:IsShown() and not fish.bar.capRight:IsShown())
        assert(fish.fill:IsShown() and fish.fill.width>0 and fish.fill.width<fullWidth)
        tick(fish.bar,.3)
        assert(fish.bar.capRight:IsShown() and math.abs(fish.fill.width-fullWidth)<1e-6 and not fish.bar.fading)
        page:Refresh()
        assert(not fish.bar.fading and not rows[1].bar:GetScript("OnUpdate"))
        tick(fish.bar,1.6)
        assert(not fish.bar.fading and not fish.bar:GetScript("OnUpdate"))
        table.remove(skills,5)
        spells[7]=nil
        send(prof,"SPELLS_CHANGED")
        assert(rows[4].note:GetText()==missing and not rows[4].bar:IsShown() and not rows[4].main.action)
        log("PASS: live profession ranks, expanded/closed headers, fishing learn, cap and removal")
    end
    -- An empty but fully readable book must remove the last obsolete recipe tab.
    function GetSpellName(i) return "Other"..i end
    function GetNumSkillLines() return 1 end
    function GetSkillLineInfo() return "Languages",1,nil end
    send(prof,"SPELLS_CHANGED")
    assert(sb.inProfessions and sb.selectedTab==sb.professionTab)
    assert(not rows[2].second:IsShown() and not rows[2].second.caption:IsShown())
    assert(not rows[1].main.action and not rows[1].bar:IsShown() and rows[5].note:IsShown())
    GetNumSkillLines,GetSkillLineInfo,GetSpellName,IsSpellPassive,CastSpell,PickupSpell=num,line,spell,passive,cast,pick
    send(prof,"TRADE_SKILL_SHOW")
    assert(not page:IsShown() and prof.recipeHost:IsShown() and prof.filterButton:IsShown())
    GetNumSkillLines,GetSkillLineInfo=function() return 1 end,function() return "Cooking",nil,nil,1,0,0,75 end
    assert(not prof.returnButton:IsShown() and prof.overviewTab:IsVisible() and not sb:IsShown() and prof:GetWidth()==964 and prof:GetHeight()==658)
    call(prof.overviewTab,"OnClick")
    assert(sb.inProfessions and page:IsVisible() and not prof:IsShown() and ToggleGameMenu==prior)
    send(prof,"CRAFT_SHOW")
    assert(not sb:IsShown() and prof:IsShown() and prof.recipeHost:IsVisible() and not prof.returnButton:IsShown() and prof.overviewTab:IsVisible())
    ToggleGameMenu()
    assert(sb.inProfessions and page:IsVisible() and not prof:IsShown())
    send(prof,"CRAFT_CLOSE")
    assert(sb.inProfessions and sb.selectedTab==sb.professionTab)
    send(prof,"TRADE_SKILL_SHOW")
    log("PASS: embedded profession page, manufacture return, enchant Escape and late close")
    for _,r in ipairs(rows) do assert(not r.bar:GetScript("OnUpdate") and r.fill.texture=="") end
    assert(prof.selectedTab==prof.Tabs[2])
    local previousClose,closed=CloseTradeSkill,0
    function CloseTradeSkill() closed=closed+1 end
    call(prof.overviewTab,"OnClick")
    assert(closed==1 and page:IsShown() and sb.selectedTab==sb.professionTab)
    send(prof,"TRADE_SKILL_CLOSE")
    assert(sb:IsShown() and rows[3].value:GetText()=="1 / 75")
    CloseTradeSkill=previousClose
    GetNumSkillLines,GetSkillLineInfo=num,line
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.recipeHost:IsShown() and not page:IsShown() and prof.selectedTab==prof.Tabs[2])
    HideUIPanel,ShowUIPanel=hide,show
    showBook()
    call(sb.Tabs[1],"OnClick")
    log("PASS: profession book, Turtle lines, stale spell, drag, folding and tab recovery")
    dofile("tests/panel_matrix.lua")(log,"spellbook-professions",function(w,h)
        for _,btn in ipairs(sb.spellButtons) do
            assert(math.abs(btn.name.fontSize*sb:GetScale()-13)<.01)
            for _,line in ipairs({btn.rank,btn.passive,btn.racial}) do
                assert(math.abs(line.fontSize*sb:GetScale()-10)<.01)
            end
        end
        for i,r in ipairs(rows) do
            assert(r.x>=16 and r.x+r:GetWidth()<=sb:GetWidth()-16 and -r.y+r:GetHeight()<=sb:GetHeight()-16)
            if i>1 then assert(-r.y > -rows[i-1].y+rows[i-1]:GetHeight()) end
            assert(r.bar.x+r.bar:GetWidth()<=r.small.x and -r.bar.y+r.bar:GetHeight()<=r:GetHeight())
            assert(r.main.x+r.main:GetWidth()<=r.name.x and r.small.x+r.small:GetWidth()<=r:GetWidth())
            if r.primary then
                assert(r.small.caption.x+r.small.caption:GetWidth()<=r:GetWidth())
                assert(r.small.x==r.second.x and -r.second.y+r.second.height<=-r.small.y)
                for _,btn in ipairs({r.small,r.second}) do
                    assert(btn.icon.uvLeft==4/64 and btn.icon.uvRight==60/64)
                    assert(string.find(btn.rim.texture,"slot_neutral.tga",1,true) and btn.rim.width==btn.width+4)
                end
            else
                for _,btn in ipairs({r.main,r.small}) do
                    assert(btn.icon.uvLeft==4/64 and btn.icon.uvRight==60/64)
                    assert(string.find(btn.rim.texture,"slot_neutral.tga",1,true) and btn.rim.width==btn.width+4)
                end
                assert(r.description:GetText()~="" and r.description.x+r.description:GetWidth()<=r.bar.x)
            end
        end
        for _,panel in ipairs({prof,sb}) do
            local scale=panel:GetScale()
            assert(panel:GetWidth()*scale<=w and (panel:GetHeight()+30)*scale<=h)
            local right=0
            for _,tab in ipairs(panel.Tabs) do
                if tab:IsShown() then right=right+tab.x+tab:GetWidth() end
            end
            assert(right>0 and right<=panel:GetWidth())
        end
    end)
end
local function row(i) return find(function(x) return x.recipeIndex == i end) end
local create = labeled("制作")
local search = find(function(x) return x.kind == "EditBox" and x ~= sb.searchBox and not rawget(x,"ClampCount") and x:GetScript("OnTextChanged") end)
local list = row(2).parent
do
    local b=row(2)
    local item,skill=b.recipeIcon,b.skillIcon
    local setItem,setSkill=item.SetTexture,skill.SetTexture
    local target,key=b._lastIcon,b._lastSkillKey
    local a,n=0,0
    assert(target and key)
    function item:SetTexture(path)
        if path==target then a=a+1 if a==1 then return 0 end end
        return setItem(self,path)
    end
    function skill:SetTexture(path)
        if path and string.find(path,key,1,true) then n=n+1 if n==1 then return 0 end end
        return setSkill(self,path)
    end
    item.texture,skill.texture="OldRecipe","OldDifficulty"
    b._lastIcon,b._lastSkillKey=nil,nil
    send(prof,"TRADE_SKILL_UPDATE")
    assert(not b._lastIcon and not b._lastSkillKey)
    assert(item.texture=="Interface\\Icons\\INV_Misc_QuestionMark" and not skill:IsShown() and not skill.texture)
    -- Advance past the 100 ms coalescing window between actual redraws.
    for i=1,2 do
        send(prof,"TRADE_SKILL_UPDATE")
        tick(prof,.15)
    end
    assert(a==2 and n==2 and b._lastIcon==target and b._lastSkillKey==key,
        "recipe/difficulty binds: "..a.."/"..n)
    assert(item.texture==target and skill:IsShown() and string.find(skill.texture,key,1,true))
    item.SetTexture,skill.SetTexture=setItem,setSkill
    local mask=SetPortraitToTexture
    SetPortraitToTexture=function() error("mask unavailable") end
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.portrait.width==58/math.sqrt(2) and prof.portrait.uvLeft==4/64)
    call(row(2),"OnClick","LeftButton")
    local out=find(function(t) return t.texture==target and t.x1==-23 and t.x2==23 end)
    assert(math.abs(out.uvLeft-5/64)<1e-7 and math.abs(out.uvRight-59/64)<1e-7)
    local pieces={}
    for _,part in ipairs(frames) do
        if part.parent==out.parent and part.layer=="BACKGROUND" then table.insert(pieces,part) end
    end
    assert(table.getn(pieces)==9)
    table.sort(pieces,function(a,b) return a.y1<b.y1 end)
    local bottom=-23
    for _,part in ipairs(pieces) do
        assert(part.texture==target and part.to==out.parent and part.x1==-part.x2 and part.y1==bottom)
        assert(part.uvLeft==.5+part.x1*(54/(64*46)) and part.uvRight==.5+part.x2*(54/(64*46)))
        assert(part.uvTop==.5+part.y1*(54/(64*46)) and part.uvBottom==.5+part.y2*(54/(64*46)))
        for y=part.y1,part.y2 do
            local r=math.sqrt(y*y+part.x2*part.x2)
            assert(r>=22.75 and r<=25.5)
        end
        bottom=part.y2
    end
    assert(bottom==23)
    local oldBind=pieces[5].SetTexture
    pieces[5].SetTexture=function(self,path)
        if path=="MissingRecipe" then return 0 end
        return oldBind(self,path)
    end
    out.parent:SetOutputIcon("MissingRecipe")
    for _,part in ipairs(pieces) do assert(string.find(part.texture,"QuestionMark",1,true)) end
    pieces[5].SetTexture=oldBind
    out.parent:SetOutputIcon(target)
    for _,part in ipairs(pieces) do assert(part.texture==target) end
    SetPortraitToTexture=mask
    send(prof,"TRADE_SKILL_SHOW")
    call(row(2),"OnClick","LeftButton")
    assert(prof.portrait.width==58 and out.texture==target and math.abs(out.uvLeft-5/64)<1e-7 and math.abs(out.uvRight-59/64)<1e-7)
    call(row(1),"OnClick","LeftButton")
    log("PASS recipes: stale item and difficulty, retry, successful cache and portrait recovery")
end
do
    for _,panel in ipairs({prof,sb}) do
        local close=find(function(f) return f.parent==panel and f.currentType=="close" end)
        assert(close.width==20 and close.height==20 and close.x==0 and close.y==-1)
        for i=1,4 do assert(close.hit[i]==-2) end
        if panel==sb then
            local title=find(function(f) return f.parent==sb and f.content==DFUI.L("法术书") and f.y==-11 end)
            assert(title.x==(sb.filterReset:IsShown() and -24 or 0) and sb:GetHeight()==502,tostring(title.x))
        else
            local title=find(function(f) return f.parent==panel and f.y==-11 and f.x==0 and f.content end)
            assert(title.content)
        end
    end
    log("PASS: profession and book title bounds, shared close art and mouse extent")
end
do
    local bar = find(function(f)
        return f.thumb and f.track and rawget(f,"UpdateThumb") and f.parent.parent==prof.recipeHost
    end)
    local thumb, firstRow = bar.thumb, row(1)
    function bar.track:GetTop() return 500 end
    function bar.track:GetBottom() return 80 end
    local cursor
    local renders, update = 0,bar.UpdateThumb
    function bar.UpdateThumb(a,b,c,d)
        renders=renders+1
        update(a,b,c,d)
    end
    function GetCursorPosition() return 100,cursor end
    assert(bar.track.width==8 and thumb.width==8 and thumb.hit[1]==-4 and thumb.hit[2]==-4)
    local folder=DFUI_TEST_TOC=="Dragonflight-Fix.toc" and "Dragonflight-Fix" or "Dragonflight"
    local stem="Interface\\AddOns\\"..folder.."\\media\\tex\\interface\\buttons\\minimal-sb-thumb"
    local function checkArt(suffix)
        for _,part in ipairs({"","-top","-bot"}) do
            local path=stem..part..suffix
            assert(find(function(w) return w.parent==thumb and w.texture==path end))
            local file=assert(io.open("media/tex/interface/buttons/minimal-sb-thumb"..part..suffix..".tga","rb"))
            local data=file:read("*a")
            file:close()
            assert(string.len(data)==274 and string.byte(data,3)==2 and string.byte(data,13)==8)
            assert(string.byte(data,15)==8 and string.byte(data,17)==32 and string.byte(data,18)==40)
        end
    end
    cursor=450
    bar.UpdateThumb(0,280,20,300)
    checkArt("")
    call(thumb,"OnEnter"); checkArt("-over")
    call(thumb,"OnMouseDown","LeftButton"); checkArt("-down")
    call(thumb,"OnLeave"); checkArt("-down")
    call(thumb,"OnMouseUp","LeftButton"); checkArt("")
    call(thumb,"OnEnter")
    call(thumb,"OnMouseDown","LeftButton")
    call(thumb,"OnMouseUp","LeftButton"); checkArt("-over")
    call(thumb,"OnMouseDown","LeftButton")
    bar.UpdateThumb(0,0,20,20)
    assert(not thumb:GetScript("OnUpdate")); checkArt("")
    bar.UpdateThumb(0,280,20,300); checkArt("-over")
    call(thumb,"OnMouseDown","LeftButton")
    call(thumb,"OnHide"); checkArt("")
    assert(not thumb:GetScript("OnUpdate"))
    log("PASS: slim track, thumb hit box, three complete texture states and drag cancellation")
    for _,scale in ipairs({1,0.85,0.85*0.8}) do
        bar.track:SetScale(scale)
        bar.UpdateThumb(0,280,20,300)
        local travel = (420 - thumb:GetHeight()) * scale
        for _,grab in ipairs({1, 0.5, 0}) do
            local start = (500 - grab * thumb:GetHeight()) * scale
            cursor = start
            call(thumb,"OnMouseDown","LeftButton")
            local baseline=renders
            call(thumb,"OnUpdate",0.01)
            cursor=start-0.01
            call(thumb,"OnUpdate",0.01)
            assert(renders==baseline, "sub-row drag must not redraw")
            assert(firstRow.recipeIndex == 1, "stationary grab")
            cursor = start - travel/2
            call(thumb,"OnUpdate",0.01)
            assert(firstRow.recipeIndex == 141, "midpoint")
            cursor = start - travel
            call(thumb,"OnUpdate",0.01)
            assert(firstRow.recipeIndex == 281, "last page")
            cursor = start
            call(thumb,"OnUpdate",0.01)
            assert(firstRow.recipeIndex == 1, "top")
            call(thumb,"OnMouseUp","LeftButton")
            assert(not thumb:GetScript("OnUpdate"))
        end
    end
    call(thumb,"OnMouseDown","LeftButton")
    call(thumb,"OnHide")
    assert(not thumb:GetScript("OnUpdate"))
    call(firstRow,"OnEnter")
    assert(GameTooltip.recipe == 1)
    call(list,"OnMouseWheel",0)
    assert(firstRow.recipeIndex==1)
    call(list,"OnMouseWheel",-1)
    assert(firstRow.recipeIndex == 4 and GameTooltip.recipe == 4)
    GameTooltip:SetOwner(UIParent)
    call(list,"OnMouseWheel",1)
    call(firstRow,"OnLeave")
    assert(GameTooltip:IsOwned(UIParent) and GameTooltip.recipe == 4)
    GameTooltip:Hide()
    log("PASS: 3 scales x 3 grab points, top/middle/bottom, hidden drag, scroll and foreign tooltip")
end
info, icons = 0,0
call(row(2),"OnClick","LeftButton")
assert(info == 1 and icons == 0)
info, icons = 0,0
call(list,"OnMouseWheel",-1)
call(list,"OnMouseWheel",1)
assert(info == 0 and icons == 0)
for _,str in ipairs({"R","Re","Rec"}) do search:SetText(str); call(search,"OnTextChanged") end
tick(prof,0.016)
assert(info == 0 and icons == 0)
log("PASS: 300 rows, selection 1/0, scroll 0/0, three matching keystrokes 0/0")
cd = 35
call(create,"OnClick")
assert(not made and create.disabled)
assert(find(function(x) return x.content == DFUI.L("冷却")..": 35s" end):IsShown())
cd = 0
tick(prof,1.1)
assert(not create.disabled)
call(labeled("有材料"),"OnClick")
stock = 0
send(prof,"TRADE_SKILL_UPDATE")
assert(create.disabled)
call(create,"OnClick")
tick(prof,0.2)
send(prof,"TRADE_SKILL_UPDATE")
assert(create.disabled and not made)
call(row(1),"OnClick","LeftButton")
call(create,"OnClick")
assert(made == 1)
casts = 0
call(prof.Tabs[3],"OnMouseDown","LeftButton")
prof.Tabs[3].spellIndex=1
call(prof.Tabs[3],"OnClick")
assert(casts==0)
prof.Tabs[3].spellIndex=2
call(prof.Tabs[3],"OnClick")
call(prof.Tabs[3],"OnClick")
assert(casts == 1 and prof.selectedTab.profName == "Cooking")
tick(prof,0.6)
call(prof.Tabs[3],"OnClick")
assert(casts == 2 and prof.selectedTab.profName == "Cooking")
profession = "Alchemy"
tick(prof,0.6)
made = nil
call(create,"OnClick")
assert(not made and create.disabled)
send(prof,"TRADE_SKILL_SHOW")
assert(prof.selectedTab.profName == "Alchemy" and not create.disabled)
local oldName = GetSpellName
function GetSpellName(i,b)
    if i == 1 then return "Other spell" end
    if i == 9 then return "Cooking" end
    return oldName(i,b)
end
call(prof.Tabs[2],"OnClick")
assert(casts == 2 and prof.selectedTab.profName == "Alchemy")
GetSpellName = oldName
log("PASS: live cooldown, expiry, lost selection stays blocked, manual recovery, failed and successful switch")

CloseTradeSkill=function() error("duplicate CloseTradeSkill on server close") end
send(prof,"TRADE_SKILL_CLOSE")
CloseTradeSkill=noop
send(prof,"CRAFT_SHOW")
call(row(2),"OnClick","LeftButton")
do
    local n=0
    for _,piece in ipairs(frames) do
        if piece.parent and rawget(piece.parent,"SetOutputIcon") and piece.layer=="BACKGROUND" then
            assert(piece.texture=="CraftIcon2")
            n=n+1
        end
    end
    assert(n==9)
end
send(prof,"CRAFT_UPDATE")
table.insert(crafts,1,"Inserted")
now = now+0.04
send(prof,"CRAFT_UPDATE")
assert(prof.pendingUpdate and row(2).recipeName == "Beta")
call(create,"OnClick")
assert(not crafted)
tick(prof,0.2)
call(create,"OnClick")
assert(crafted == 3 and crafts[crafted] == "Beta")
crafted = nil
crafts, sub = {"Bite","Bite"}, {"Rank 1","Rank 2"}
send(prof,"CRAFT_SHOW")
call(row(2),"OnClick","LeftButton")
sub[1], sub[2] = sub[2], sub[1]
call(create,"OnClick")
assert(not crafted)
call(create,"OnClick")
assert(crafted == 1)
crafted = nil
have = 1
call(create,"OnClick")
assert(not crafted and create.disabled)
have, kind = nil, "used"
send(prof,"CRAFT_SHOW")
assert(create.disabled)
kind, sub = "easy", {}
send(prof,"CRAFT_SHOW")
do
    local reset=labeled("清除筛选")
    local notice=find(function(w) return w.parent==reset.parent and w.heading and w.detail end)
    assert(notice:IsShown() and notice.heading.content==DFUI.L("存在同名同等级配方，无法确认制作目标。") and notice.detail.content=="")
    assert(not reset:IsShown() and not labeled("展开全部"):IsShown())
end
call(create,"OnClick")
assert(create.disabled and not crafted)
crafts = {"Vanished","Other"}
send(prof,"CRAFT_SHOW")
table.remove(crafts,1)
send(prof,"CRAFT_UPDATE")
assert(create.disabled and not crafted)
do
    local reset=labeled("清除筛选")
    local notice=find(function(w) return w.parent==reset.parent and w.heading and w.detail end)
    assert(notice:IsShown() and notice.heading.content==DFUI.L("原配方已不在列表中"))
    assert(notice.detail.content==DFUI.L("请从左侧重新选择配方。") and not reset:IsShown() and not labeled("展开全部"):IsShown())
end
call(row(1),"OnClick","LeftButton")
cd = 12
call(create,"OnClick")
assert(create.disabled and not crafted)
cd = 0
tick(prof,1.1)
call(create,"OnClick")
assert(crafted == 1)
log("PASS: Craft reorder inside throttle, rank identity, reagent check, used and ambiguous entries")

-- Additional event-order probes for both priority lists.
send(prof,"CRAFT_CLOSE")
profession = nil
send(prof,"TRADE_SKILL_SHOW")
profession = "Cooking"
send(prof,"TRADE_SKILL_UPDATE")
assert(not create.disabled and prof.selectedTab and prof.selectedTab.profName == "Cooking", "Trade: profession arriving on UPDATE instead of SHOW")
send(prof,"TRADE_SKILL_CLOSE")

local initialGetCraftName = GetCraftName
GetCraftName = function() return nil end
crafts = {"RecipeA","RecipeB"}
crafted = nil
send(prof,"CRAFT_SHOW")
GetCraftName = initialGetCraftName
if not create.disabled then call(create,"OnClick") end
assert(not crafted, "Craft: nil identity then different profession before click")
send(prof,"CRAFT_CLOSE")
send(prof,"CRAFT_SHOW")
crafted = nil
send(prof,"CRAFT_UPDATE")
table.insert(crafts,1,"RecipeA")
now = now+0.04
send(prof,"CRAFT_UPDATE")
if not create.disabled then call(create,"OnClick") end
assert(not crafted, "Craft: duplicate inserted during pending update")
tick(prof,0.2)
send(prof,"CRAFT_CLOSE")
crafts = {"Valid"}
send(prof,"CRAFT_SHOW")
crafted = nil
assert(not create.disabled)
local origN = GetCraftNumReagents
GetCraftNumReagents = function() return nil end
if not create.disabled then call(create,"OnClick") end
assert(not crafted and create.disabled, "Craft: missing reagent count before click")
GetCraftNumReagents = origN
send(prof,"CRAFT_CLOSE")
send(prof,"TRADE_SKILL_SHOW")

local all = find(function(f) return f.label and string.find(f.label.content or "",DFUI.L("全部").." (",1,true)==1 end)
local quantity = find(function(x) return x.kind == "EditBox" and rawget(x,"ClampCount") end)
local request
function DoTradeSkill(i,n) request = n end
stock = 8
send(prof,"TRADE_SKILL_UPDATE")
call(row(2),"OnClick","LeftButton")
quantity:SetText("7")
stock = 4
call(all,"OnClick")
assert(request == 4, "Trade: live Create All clamp")
request = nil
cd = 1
call(all,"OnClick")
assert(not request and all.disabled, "Trade: Create All cooldown checked")
cd = 0
tick(prof,1.1)
assert(not all.disabled, "Trade: Create All re-enabled after cooldown")
stock = 8
quantity:SetText("5")
send(prof,"TRADE_SKILL_UPDATE")
assert(quantity:GetText() == "5", "Trade: quantity retained on data refresh")
stock = 0
tick(prof,0.2)
send(prof,"TRADE_SKILL_UPDATE")
tick(prof,0.2)
assert(quantity:GetText()=="0" and create.disabled and all.disabled)
call(quantity,"OnEditFocusLost")
assert(quantity:GetText()=="0" and quantity.previewCount==1)
call(create,"OnClick")
call(all,"OnClick")
assert(not request)
stock=8
send(prof,"TRADE_SKILL_UPDATE")
tick(prof,0.2)
assert(quantity:GetText()=="1" and not create.disabled and not all.disabled)
quantity:SetText("5")
do
    local forge, hammer, reads = nil, 1, 0
    local savedDB,savedMap,savedDatabase=pfDB,pfMap,pfDatabase
    local position,zone=GetPlayerMapPosition,GetRealZoneText
    local x,y,lookups=0.638,0.597,0
    function GetPlayerMapPosition(unit) assert(unit=="player"); return x,y end
    function GetRealZoneText() return "Tirisfal Glades" end
    pfMap={minimap_sizes={[85]={4518.75,3012.5}},GetMapID=function() return 85 end,GetMapNameByID=GetRealZoneText}
    pfDB={objects={loc={[1743]="熔炉"},data={[1743]={coords={{63.8,59.7,85,900}}}}}}
    pfDatabase={GetIDByName=function(self,name,db)
        assert(name=="熔炉" and db=="objects")
        lookups=lookups+1
        return pfDB.objects.loc
    end}
    function GetTradeSkillTools(index)
        reads=reads+1
        if index==2 then return "熔炉",forge,"铁匠锤",hammer end
    end
    call(row(2),"OnClick","LeftButton")
    local line=find(function(f) return f.width==400 and type(f.content)=="string" and string.find(f.content,"熔炉",1,true) end)
    assert(create.disabled and all.disabled and line:IsShown())
    assert(line.content==DFUI.L("需要")..": |cffff6666熔炉|r, |cff66ff66铁匠锤|r")
    forge=true
    tick(prof,0.41)
    assert(not create.disabled and not all.disabled and quantity.content=="5")
    reads,info,icons=0,0,0
    tick(prof,0.2)
    assert(reads==0)
    tick(prof,0.21)
    assert(reads==1 and info==0 and icons==0,"unchanged tools rescanned recipes")
    request,forge=nil,0
    call(all,"OnClick")
    assert(not request and create.disabled and all.disabled,"left forge before bulk submit")
    forge,hammer=1,nil
    tick(prof,0.41)
    assert(line.content==DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（附近）").."|r, |cffff6666铁匠锤|r" and create.disabled)
    local footer=find(function(f) return f.content==string.format(DFUI.L("需要%s"),"铁匠锤") and f.edge=="BOTTOMLEFT" end)
    assert(footer:IsVisible())
    hammer=true
    tick(prof,0.41)
    assert(not create.disabled)
    forge=false
    call(create,"OnClick")
    assert(not request and create.disabled,"left forge before single submit")
    forge=1
    tick(prof,0.41)
    call(create,"OnClick")
    assert(request==5)
    local ready=DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（附近）").."|r, |cff66ff66铁匠锤|r"
    local unknown=DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（待确认）").."|r, |cff66ff66铁匠锤|r"
    local denied=DFUI.L("需要")..": |cffff6666熔炉|r, |cff66ff66铁匠锤|r"
    assert(line.content==ready)
    -- The old client keeps returning 1 for a forge even after walking away.
    x=0.65
    tick(prof,0.41)
    assert(line.content==unknown and not create.disabled and not all.disabled)
    assert(footer.content==string.format(DFUI.L("请在%s旁制作"),"熔炉"))
    x=0.639
    tick(prof,0.41)
    assert(line.content==ready and lookups==1)
    send(prof,"UI_ERROR_MESSAGE","需要铁匠锤")
    send(prof,"SPELLCAST_START","Recipe1")
    assert(line.content==ready)
    send(prof,"SPELLCAST_FAILED")
    send(prof,"UI_ERROR_MESSAGE","需要熔炉")
    tick(prof,0.41)
    assert(line.content==denied and create.disabled and all.disabled)
    assert(footer.content==string.format(DFUI.L("请靠近%s"),"熔炉") and footer:IsVisible())
    request=nil
    call(create,"OnClick")
    call(all,"OnClick")
    assert(not request)
    send(prof,"BAG_UPDATE")
    tick(prof,0.41)
    assert(line.content==denied and create.disabled)
    send(prof,"TRADE_SKILL_UPDATE")
    tick(prof,0.41)
    assert(line.content==denied and all.disabled, "stationary refresh lost server rejection")
    x=0.67
    tick(prof,0.41)
    assert(line.content==unknown and not create.disabled)
    x=0.638
    send(prof,"TRADE_SKILL_UPDATE")
    tick(prof,0.41)
    assert(line.content==ready and not create.disabled and not all.disabled)
    call(create,"OnClick")
    send(prof,"SPELLCAST_START","Recipe2")
    assert(line.content==DFUI.L("需要")..": |cff66ff66熔炉|r, |cff66ff66铁匠锤|r")
    assert(footer.content=="")
    send(prof,"SPELLCAST_STOP")
    assert(line.content==DFUI.L("需要")..": |cff66ff66熔炉|r, |cff66ff66铁匠锤|r", "keep confirmation between casts in a batch")
    call(all,"OnClick")
    send(prof,"UI_ERROR_MESSAGE","Requires 熔炉")
    assert(line.content==denied and all.disabled)
    forge=false
    tick(prof,0.41)
    assert(line.content==denied)
    forge=true
    tick(prof,0.41)
    assert(line.content==ready and not all.disabled)
    call(row(1),"OnClick","LeftButton")
    call(row(2),"OnClick","LeftButton")
    assert(line.content==ready)
    call(create,"OnClick")
    tick(prof,3.2)
    send(prof,"UI_ERROR_MESSAGE","需要熔炉")
    assert(line.content==ready)
    forge="0"
    tick(prof,0.41)
    assert(create.disabled and all.disabled and string.find(line.content,"|cffff6666熔炉",1,true))
    forge=1
    tick(prof,0.41)
    local tools=GetTradeSkillTools
    function GetTradeSkillTools() error("temporary failure") end
    tick(prof,0.41)
    assert(create.disabled and all.disabled)
    GetTradeSkillTools=tools
    tick(prof,0.41)
    assert(not create.disabled)
    call(row(1),"OnClick","LeftButton")
    reads=0
    tick(prof,1)
    assert(not line:IsShown() and not create.disabled and reads==0)
    GetTradeSkillTools=nil
    pfDB,pfMap,pfDatabase=savedDB,savedMap,savedDatabase
    GetPlayerMapPosition,GetRealZoneText=position,zone
end
send(prof,"TRADE_SKILL_CLOSE")
do
    local focus=true
    function GetCraftSpellFocus() return "Focus",focus end
    crafted=nil
    send(prof,"CRAFT_SHOW")
    assert(not create.disabled)
    focus=nil
    call(create,"OnClick")
    assert(not crafted and create.disabled)
    focus=1
    tick(prof,0.41)
    assert(not create.disabled)
    call(create,"OnClick")
    assert(crafted==1)
    send(prof,"CRAFT_CLOSE")
    GetCraftSpellFocus=nil
end
log("PASS: forge, multiple tools, missing focus, range changes, retry, click recheck and no idle list scan")
log("PASS: delayed profession, throttled duplicate, unknown cost, live bulk quantity and cooldown")

actions,scans = 0,0
send(sb,"UNIT_PET","party1")
tick(sb,0.016)
assert(actions == 0 and scans == 0, "Spell: unrelated party pet should not rescan")
actions,scans = 0,0
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
send(sb,"UPDATE_BINDINGS")
tick(sb,0.016)
assert(actions == 120 and scans == 0, "Spell: mixed update batch one full rescan")
assert(sb.actionBindMap.Sample)
HasAction = function(i) return i ~= 61 end
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
tick(sb,0.016)
assert(not sb.actionBindMap.Sample, "Spell: cleared action removes binding")
HasAction = function() return true end
actions,scans = 0,0
send(sb,"ACTIONBAR_SLOT_CHANGED",0)
tick(sb,0.016)
assert(actions == 120 and scans == 0, "Spell: all-slot update")
pet = 2
send(sb,"UNIT_PET","player")
call(sb.petTab,"OnClick")
sb:Hide()
pet = nil
send(sb,"UNIT_PET","player")
showBook()
assert(first.bookType == "spell" and first.spellName == "Cooking", "Spell: pet lost while closed")

local prior = GetSpellName
function GetSpellName(i,b)
    if i == 3 then return "Sample","Apprentice" end
    if i == 4 then return "Sample","Journeyman" end
    return prior(i,b)
end
rank = "Apprentice"
spellsChanged()
send(sb,"ACTIONBAR_SLOT_CHANGED",61)
tick(sb,0.016)
assert(low.bindKey:IsShown() and not high.bindKey:IsShown(), "Spell: same name nonnumeric subnames")
GetSpellName = prior
sb:Hide()
spellsChanged()
showBook()
services = 0
rescan("rescan")
assert(db["Future4|Rank 1"] ~= nil, "Trainer: closed rescan after success preserves previous records")
log("PASS: party pet, merged slot invalidation, cleared binding, text rank, hidden pet and trainer cache")

-- A stable nil name is normal for Turtle Survival. Do not allow a later cross-profession click.
local savedSpellName = GetSpellName
function GetSpellName(i,b)
    if i == 8 and b == "spell" then return "Survival" end
    return savedSpellName(i,b)
end
local announced = nil
function GetCraftName() return announced end
send(prof,"CRAFT_SHOW")
crafted = nil
if not create.disabled then call(create,"OnClick") end
assert(crafted == 1, "Craft: nil Survival identity with zero materials")
announced = "Survival"
send(prof,"CRAFT_UPDATE")
assert(not create.disabled, "Craft: late Survival identity confirms same fallback")
announced = "Enchanting"
crafted = nil
if not create.disabled then call(create,"OnClick") end
assert(not crafted, "Craft: fallback must reject unconfirmed profession change")
send(prof,"CRAFT_CLOSE")
GetSpellName = savedSpellName
announced = nil
send(prof,"CRAFT_SHOW")
announced = "Enchanting"
send(prof,"CRAFT_UPDATE")
assert(not create.disabled, "Craft: delayed Enchanting name after nil SHOW")
send(prof,"CRAFT_CLOSE")
log("PASS: Survival fallback, delayed confirmation, identity mismatch and Enchanting recovery")

-- zhCN exposes the skill line as 生存技能 but the spell that toggles the window is 生存.
do
    local old=profession
    local names={zhCN="烹饪",zhTW="烹飪",enUS="Cooking",deDE="Kochkunst",frFR="Cuisine",esES="Cocina",ruRU="Кулинария",koKR="요리"}
    profession=assert(names[GetLocale()])
    function GetSpellName(i,b)
        if i==1 then return profession end
        return savedSpellName(i,b)
    end
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.selectedTab and prof.selectedTab.profName==profession)
    send(prof,"TRADE_SKILL_CLOSE")
    local mining=({zhCN={"采矿","熔炼"},zhTW={"採礦","熔煉"},enUS={"Mining","Smelting"},
        deDE={"Bergbau","Verhüttung"},frFR={"Minage","Fondre"},esES={"Minería","Fundición"},
        ruRU={"Горное дело","Выплавка металлов"},koKR={"채광","제련술"}})[GetLocale()]
    profession=mining[1]
    function GetSpellName(i,b)
        if i==1 then return mining[2] end
        return savedSpellName(i,b)
    end
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.selectedTab and prof.selectedTab.profName==mining[2])
    send(prof,"TRADE_SKILL_CLOSE")
    profession,GetSpellName=old,savedSpellName
end
do
    local oldProfession, oldFav, before = profession, DFUI_CUR_PROFILE.TradeSkillFavorites, casts
    DFUI_CUR_PROFILE.TradeSkillFavorites = {["生存技能"]={Recipe1=true}, ["生存"]={Recipe2=true}}
    local learned = false
    function GetSpellName(i,b)
        if b == "spell" and i == 8 and learned then return "生存" end
        return savedSpellName(i,b)
    end
    profession = "Cooking"
    send(prof,"TRADE_SKILL_SHOW")
    local art = find(function(w)
        return type(w.texture)=="string" and string.find(w.texture,"bg_cooking.tga",1,true)
    end)
    learned = true
    send(prof,"LEARNED_SPELL_IN_TAB")
    local survival = prof.Tabs[4]
    assert(survival.profName=="生存")
    call(survival,"OnClick")
    assert(casts==before+1)
    profession = "生存技能"
    send(prof,"TRADE_SKILL_SHOW")
    call(survival,"OnClick")
    tick(prof,.6)
    call(survival,"OnClick")
    assert(casts==before+1 and prof.selectedTab==survival, "Survival: active tab recast")
    assert(prof.portrait.round and prof.portrait.texture=="spell8")
    assert(string.find(art.texture,"bg_inscription.tga",1,true), "Survival: missing art")
    assert(row(1).recipe.isFav and row(2).recipe.isFav and not create.disabled)
    call(row(1),"OnClick","RightButton")
    call(prof.recipeMenu.favorite,"OnClick")
    send(prof,"TRADE_SKILL_UPDATE")
    tick(prof,.2)
    assert(not row(1).recipe.isFav and row(2).recipe.isFav)
    call(prof.Tabs[2],"OnClick")
    assert(casts==before+2)
    profession = "Cooking"
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.selectedTab.profName=="Cooking" and string.find(art.texture,"bg_cooking.tga",1,true))
    send(prof,"TRADE_SKILL_CLOSE")
    announced = nil
    send(prof,"CRAFT_SHOW")
    announced = "生存技能"
    send(prof,"CRAFT_UPDATE")
    tick(prof,.2)
    assert(not create.disabled and prof.selectedTab.profName=="生存")
    call(prof.selectedTab,"OnClick")
    assert(casts==before+2 and string.find(art.texture,"bg_inscription.tga",1,true))
    send(prof,"CRAFT_CLOSE")
    GetSpellName, profession, DFUI_CUR_PROFILE.TradeSkillFavorites = savedSpellName, oldProfession, oldFav
    announced = "Enchanting"
    log("PASS: zhCN Survival background, selected tab, no recast, legacy favorites and late Craft name")
end

do
    local picked, toggles, auto, shift, checked = nil,0,false,false,0
    local initial = casts
    function PickupSpell(i,b) picked=i end
    function IsShiftKeyDown() return shift end
    function IsSpellPassive(i,b)
        checked=checked+1
        if i==2 then return 1 end
    end
    function GetSpellAutocast(i,b)
        assert(b=="pet")
        if i==1 then return 1,auto end
    end
    function ToggleSpellAutocast(i,b)
        assert(b=="pet" and i==1)
        toggles=toggles+1
        auto=not auto
    end
    tabs,pet,rankMode = 1,3,false
    spellsChanged()
    scans=0
    showBook()
    call(sb.Tabs[1],"OnClick")
    assert(checked>0 and scans==0 and sb.spellButtons[2].isPassive)
    sb:SetPoint("TOPLEFT",UIParent,"TOPLEFT",45,-147)
    sb:Hide()
    showBook()
    assert(sb.x==45 and sb.y==-147 and scans==0, "keep dragged position on reopen")
    do
        local prev,bound=DFUI.Raid
        DFUI.Raid={bindUntil=GetTime()+10,BindClick=function(self,b) bound=b end}
        call(sb.spellButtons[2].iconBtn,"OnClick","RightButton")
        assert(not bound)
        call(first.iconBtn,"OnClick","RightButton")
        assert(bound==first)
        DFUI.Raid=prev
    end
    call(sb.spellButtons[2].iconBtn,"OnClick","LeftButton")
    call(first.iconBtn,"OnClick","RightButton")
    shift=true
    call(first.iconBtn,"OnClick","LeftButton")
    assert(picked==1 and casts==initial)
    shift=false
    call(first.iconBtn,"OnEnter")
    call(sb,"OnMouseWheel",-1)
    assert(GameTooltip.spell==13 and GameTooltip.book=="spell")
    call(sb.petTab,"OnClick")
    assert(GameTooltip.spell==1 and GameTooltip.book=="pet")
    assert(first.autoBorder:IsShown() and not first.autoGlow:IsShown())
    call(first.iconBtn,"OnClick","RightButton")
    assert(toggles==1 and first.autoGlow:IsShown())
    call(sb.spellButtons[2].iconBtn,"OnClick","RightButton")
    call(sb.spellButtons[3].iconBtn,"OnClick","RightButton")
    local getName=GetSpellName
    GetSpellName=function() return "ChangedPetSpell" end
    call(first.iconBtn,"OnClick","RightButton")
    GetSpellName=getName
    assert(toggles==1 and casts==initial)
    auto=false
    send(sb,"PET_BAR_UPDATE")
    assert(not first.autoGlow:IsShown())
    call(first.iconBtn,"OnClick","LeftButton")
    assert(casts==initial+1)
    call(first.iconBtn,"OnLeave")
    call(sb.Tabs[1],"OnClick")
    assert(not first.autoBorder:IsShown() and not first.autoGlow:IsShown())
    tabs=2
    spellsChanged()
    assert(sb.Tabs[2]:GetWidth()==90 and sb.Tabs[2].Left:GetWidth()==45 and sb.petTab:GetWidth()==50)
    local reused=sb.Tabs[2]
    reused:Disable()
    assert(reused.Text.r==.5)
    tabs=8
    spellsChanged()
    local total=24
    for i,tab in ipairs(sb.Tabs) do total=total+tab:GetWidth()+(i>1 and tab.gap or 0) end
    assert(total<=sb:GetWidth() and first:GetWidth()==216 and sb.sideByIndex[8]:IsShown())
    assert(sb.Tabs[2]==reused and reused.Text.r==1 and reused.Text.b==(sb.selectedTab==reused and 1 or 0))
    tabs=1
    function IsSpellPassive() error("API unavailable") end
    scans=0
    spellsChanged()
    assert(scans>0 and sb.Tabs[1]:GetWidth()==90)
    sb:Hide()
    log("PASS: passive API and fallback, Shift pickup, tooltip paging, pet controls, reused and crowded tabs")
end

do
    local shift,ctrl,preview,equipped = true,false,nil,true
    local name = "Dust"
    function IsControlKeyDown() return ctrl end
    function IsShiftKeyDown() return shift end
    function GetItemInfo(id) return "Item",nil,1,1,nil,nil,1,equipped and "INVTYPE_HEAD" or "" end
    function DressUpItemLink(link) preview=link end
    ChatFrameEditBox=CreateFrame()
    local function material(i,j) assert(j==1); return name,"Icon",1,5 end
    GetTradeSkillReagentInfo,GetCraftReagentInfo=material,material
    function GetTradeSkillNumReagents() return 1 end
    function GetCraftNumReagents() return 1 end
    function GetTradeSkillItemLink(i) return "|Hitem:10|h[Trade"..i.."]|h" end
    function GetTradeSkillReagentItemLink(i,j) return "|Hitem:11|h[TradeMat"..j.."]|h" end
    function GetCraftItemLink(i) return "|Hitem:20|h[Craft"..i.."]|h" end
    function GetCraftReagentItemLink(i,j) return "|Hitem:21|h[CraftMat"..j.."]|h" end
    function GetTradeSkillTools() return "Tools",1 end
    cd,profession=35,"Cooking"
    send(prof,"TRADE_SKILL_SHOW")
    local output=find(function(f) return f.kind=="Button" and f.width==54 and f:GetScript("OnEnter") end)
    local mat=find(function(f) return f.reagentIndex==1 and f.kind=="Button" end)
    local desc=find(function(f) return f.content=="Description" and f.width==500 end)
    assert(desc.y-desc:GetHeight()>=-242 and desc:GetHeight()>0,"description covers materials")
    assert(quantity.parent.width>=48 and row(1).countText.content=="[8]")
    local function check(widget,link)
        shift,ctrl,preview=true,false,nil
        ChatFrameEditBox:SetText("")
        call(widget,"OnClick","LeftButton")
        assert(ChatFrameEditBox:GetText()==link and not preview)
        shift,ctrl=false,true
        call(widget,"OnClick","LeftButton")
        assert(preview==link)
        preview=nil
        equipped=false
        call(widget,"OnClick","LeftButton")
        assert(not preview)
        equipped=true
    end
    check(output,GetTradeSkillItemLink(1))
    check(mat,GetTradeSkillReagentItemLink(1,1))
    call(mat,"OnEnter")
    call(row(2),"OnClick","LeftButton")
    assert(GameTooltip.recipe==2 and GameTooltip.material==1)
    call(mat,"OnLeave")
    shift,ctrl=true,false
    ChatFrameEditBox:SetText("")
    name="Different"
    call(mat,"OnClick","LeftButton")
    profession="Alchemy"
    call(output,"OnClick","LeftButton")
    assert(ChatFrameEditBox:GetText()=="")
    send(prof,"TRADE_SKILL_CLOSE")
    cd,crafts,sub,kind=0,{"A","B"},{},"easy"
    send(prof,"CRAFT_SHOW")
    check(output,GetCraftItemLink(1))
    check(mat,GetCraftReagentItemLink(1,1))
    shift,ctrl=true,false
    ChatFrameEditBox:SetText("")
    ChatFrameEditBox:Hide()
    call(output,"OnClick","LeftButton")
    ChatFrameEditBox:Show()
    GetCraftItemLink=noop
    call(output,"OnClick","LeftButton")
    assert(ChatFrameEditBox:GetText()=="")
    send(prof,"CRAFT_CLOSE")
    log("PASS: Trade/Craft output and reagent shortcuts, stale targets, closed chat, non-equipment, detail bounds")
    crafts,sub={string.rep("测试",18)},{"Rank 2"}
    function GetCraftDescription() return string.rep("长说明",25) end
    send(prof,"CRAFT_SHOW")
    local short=row(1).nameText:GetText()
    assert(string.find(short,"…",1,true) and string.find(short,"("..DFUI.L("等级").." 2)",1,true))
    assert(row(1).recipeName==crafts[1] and desc:GetText()==GetCraftDescription())
    send(prof,"CRAFT_CLOSE")
    function GetTradeSkillInfo(i) return string.rep("LargeRecipe",4)..i,"optimal",999 end
    send(prof,"TRADE_SKILL_SHOW")
    assert(string.find(row(1).nameText:GetText(),"…",1,true) and row(1).countText:GetText()=="[999]")
    send(prof,"TRADE_SKILL_CLOSE")
    log("PASS: long UTF-8 names, rank suffix, long description and independent three-digit count")
end

do
    local function checkRows(headers, items, empty)
        local h,n = 0,0
        for _,f in ipairs(frames) do
            if f.parent==list and f:IsShown() and f.recipeIndex then
                if f.isHeader then h=h+1 else n=n+1 end
            end
        end
        assert(h==headers and n==items and labeled("清除筛选"):IsShown()==empty)
        if empty then assert(create.disabled) end
    end
    local function query(value)
        search:SetText(value)
        call(search,"OnTextChanged")
    end
    function GetNumTradeSkills() return 3 end
    function GetTradeSkillInfo(i)
        if i==1 then return "Expanded","header",0,true end
        if i==2 then return "Needle","easy",0 end
        return "Collapsed","header",0,false
    end
    function GetNumCrafts() return 3 end
    function GetCraftInfo(i)
        local name,kind,count,expanded=GetTradeSkillInfo(i)
        return name,"",kind,count,expanded
    end
    for _,mode in ipairs({"TRADE_SKILL","CRAFT"}) do
        send(prof,mode.."_SHOW")
        checkRows(2,1,false)
        query("miss")
        checkRows(0,0,true)
        query("still missing")
        checkRows(0,0,true)
        query("NEEDLE")
        checkRows(1,1,false)
        if mode=="TRADE_SKILL" then
            call(labeled("有材料"),"OnClick")
            checkRows(0,0,true)
            query("")
            checkRows(0,0,true)
        else
            query("miss")
        end
        call(labeled("清除筛选"),"OnClick","LeftButton")
        checkRows(2,1,false)
        assert(search:GetText()=="")
        send(prof,mode.."_CLOSE")
    end
    log("PASS: no orphan categories, combined filters, reset and folded category recovery")
end

do
    local reads, used, picked, onBar, rankText = 0,nil,nil,true,"等级 1"
    local name="Ice [Nova]"
    local rawRank=GetLocale()=="zhTW" and "等級 2" or "等级 2"
    function GetNumSpellTabs() return 3 end
    function GetSpellTabInfo(i)
        if i==1 then return "Fire","tex",0,16 end
        if i==2 then return "Frost","tex",16,5 end
        if i==3 then return "Mounts","tex",21,1 end
    end
    function GetSpellName(i,b)
        reads=reads+1
        if b=="pet" then return "Pet"..i end
        if i==17 then return name end
        if i==18 then return "Aura" end
        if i==19 or i==20 then return "Blast","Rank "..(i-18) end
        if i==21 then return "法术测试",rawRank end
        if i==22 then return "Horse" end
        return "Fire"..i
    end
    function DFUI:GetSpellbookUnlearned()
        return {nextRank={Blast=40,Renew=35,["法术测试"]=34}, byTab={[2]={{name="Future",tabIndex=2,isUnlearned=true,levelReq=30}}}}
    end
    function IsSpellPassive(i) return i==18 end
    function IsShiftKeyDown() return false end
    function CastSpell(i,b) used=i; assert(b=="spell") end
    function PickupSpell(i,b) picked=i; assert(b=="spell") end
    function GetBindingKey() return nil end
    function HasAction(i) return (i==61 and onBar) or i==62 or i==63 end
    function GetActionText(i) if i==63 then return "Fire1" end end
    function scanner:GetLine()
        if self.slot==61 then return name end
        if self.slot==62 then return "Blast",rankText end
        if self.slot==63 then error("macro treated as direct spell") end
    end
    local function query(value)
        sb.searchBox:SetText(value)
        call(sb.searchBox,"OnTextChanged")
    end
    local function toggle() call(sb.missingCheckbox,"OnClick","LeftButton") end
    local function refresh(slot) send(sb,"ACTIONBAR_SLOT_CHANGED",slot); tick(sb,0.016) end
    spellsChanged()
    showBook()
    call(sb.Tabs[1],"OnClick")
    call(sb,"OnMouseWheel",-1)
    assert(sb.currentPage==2)
    query("iCe [")
    assert(sb.learnedCount==1 and first.spellIndex==17 and first.category=="Frost")
    assert(first.rank:IsShown() and first.rank.content=="Frost")
    do
        local old,seen=GameTooltip.AddLine,{}
        function GameTooltip:AddLine(text) seen[text]=true end
        call(first.iconBtn,"OnEnter")
        assert(seen["Frost · "..DFUI.L("右键查看原页")] and not seen["右键定位到原页"])
        call(first.iconBtn,"OnLeave")
        query("Aura")
        seen={}
        call(first.iconBtn,"OnEnter")
        assert(not seen["右键定位到原页"] and first.isPassive and not first.placementHint and not first.rank:IsShown())
        call(first.iconBtn,"OnLeave")
        GameTooltip.AddLine=old
    end
    reads,actions,scans=0,0,0
    query("[Nova]")
    query("测试")
    assert(first.spellIndex==21 and first.spellRank==rawRank and first.sourceSpell.rank==rawRank)
    if GetLocale()=="zhCN" then assert(first.rank.content=="等级2 下一级需34级",first.rank.content) end
    if GetLocale()=="zhTW" then assert(first.rank.content=="等級2 下一級需34級",first.rank.content) end
    query("Horse")
    assert(first.spellIndex==22)
    query("ice")
    assert(reads==0 and actions==0 and scans==0)
    call(first.iconBtn,"OnClick","LeftButton")
    call(first.iconBtn,"OnDragStart")
    assert(used==17 and picked==17)
    call(sb.searchBox,"OnEscapePressed")
    assert(sb.currentPage==2 and first.spellIndex==13 and sb.searchBox:GetText()=="")
    query("ice")
    toggle()
    assert(not first:IsShown() and not first.spellIndex and not sb.actionBindMap[name])
    onBar=false
    refresh(61)
    assert(first.spellIndex==17 and actions==0)
    onBar=true
    refresh(61)
    assert(not first:IsShown() and actions==1)
    query("Blast")
    assert(first.spellIndex==20 and sb.learnedCount==1)
    rankText=nil
    refresh(62)
    assert(not first:IsShown(), "ambiguous rank")
    rankText="Rank 1"
    refresh(62)
    call(labeled("显示法术等级"),"OnClick")
    assert(not first:IsShown(), "folded ranks with a placed spell")
    query("Future")
    assert(not first:IsShown())
    query("Aura")
    assert(not first:IsShown())
    query("fire1")
    assert(first.spellIndex==1, "macros do not count")
    toggle()
    query("Future")
    assert(first.isUnlearned and not first.spellIndex)
    query("ice")
    name="Renew"
    spellsChanged()
    assert(not first:IsShown())
    query("renew")
    assert(first.spellIndex==17)
    call(sb.petTab,"OnClick")
    assert(sb.query=="" and not sb.missingCheckbox:IsShown())
    query("Pet2")
    assert(first.spellIndex==2 and first.bookType=="pet")
    assert(not first.placementHint)
    pet=nil
    send(sb,"UNIT_PET","player")
    assert(sb.query=="" and first.bookType=="spell" and sb.missingCheckbox:IsShown())
    query("renew")
    call(sb.rightTabs[1],"OnClick")
    assert(sb.query=="" and first.spellIndex==22)
    query("fire")
    toggle()
    sb:Hide()
    showBook()
    assert(sb.query=="fire" and sb.unplaced)
    toggle()
    query("")
    assert(first.spellIndex==22)
    local lastCast = used
    query("Fire13")
    assert(first.spellIndex==13)
    call(first.iconBtn,"OnClick","RightButton")
    assert(sb.selectedTabIndex==1 and sb.currentPage==2 and first.spellIndex==13 and sb.query=="")
    assert(sb.locator:IsShown() and used==lastCast)
    query("Future")
    assert(not sb.locator:IsShown() and first.isUnlearned)
    call(first.iconBtn,"OnClick","RightButton")
    assert(sb.selectedTabIndex==2 and sb.query=="" and sb.locator:IsShown() and used==lastCast)
    query("Horse")
    call(first.iconBtn,"OnClick","RightButton")
    assert(first.spellIndex==22 and sb.query=="" and sb.locator:IsShown() and used==lastCast)
    log("PASS: search result reveal across pages, future spells and side tabs without casting")
    log("PASS: cross-tab search, literal text, page restore, direct placement, ranks, slot updates and pet isolation")
end

do
    -- Simulate the active, passive and not-yet-learned entries in the same cell.
    local trim=sb.searchBox.parent
    assert(trim:IsShown() and trim.width==92 and trim.height==20 and trim.x==-7)
    call(sb.searchBox,"OnEditFocusGained")
    assert(trim.width==230 and sb.searchBox.center.width==214)
    call(sb.searchBox,"OnEditFocusLost")
    assert(trim.width==92)
    assert(search.parent.width==156 and search.parent.height==20)
    for _,input in ipairs({sb.searchBox,search}) do
        assert(input.width+5==input.parent.width and input.height==20 and input.x==0)
        assert(input.capLeft.x==-5 and input.capLeft.width==8 and input.capRight.width==8)
        assert(input.center.width==input.width-11 and input.center.height==20)
        assert(input.glass.width==10 and input.glass.height==10 and input.clearButton.width==17)
        assert(string.find(input.center.texture,"search-center.tga",1,true))
        assert(input.clearButton.parent==input and input.hint.parent==input)
    end
    local owner = first.iconBtn
    local function query(value)
        sb.searchBox:SetText(value)
        call(sb.searchBox,"OnTextChanged")
    end
    local function mouse(event) call(owner,event,"LeftButton") end
    local function ink(fs,role)
        local r,g,b=DFUI.Typography.Color(role)
        assert(fs.r==r and fs.g==g and fs.b==b,"unexpected spellbook text colour")
    end
    local function checkShadow()
        assert(first.name.shadowAlpha==1 and math.abs(first.name.fontSize-DFUI.Typography.style.rowMain.size/.9)<.01 and first.name.sx==1 and first.name.sy==-1)
        assert(first.textBg1.opacity==1 and first.textBg2.opacity==1)
    end
    function first.icon:SetWidth(w) error("hover resized the icon") end
    local slots={[61]="Renew",[62]="Blast",[63]="Renew",[64]="Renew"}
    local sub="等级 1"
    function HasAction(i) return slots[i]~=nil end
    function scanner:GetLine() return slots[self.slot], (self.slot==62 or self.slot==88) and sub or nil end
    local bars={}
    for i=1,4 do
        local button=CreateFrame("Button")
        _G["MultiBarBottomLeftButton"..i]=button
        button.slot=60+i
        bars[i]=button
    end
    function ActionButton_GetPagedID(button) return button.slot or 85 end
    local function marked(button) return button.dfuiSpellBookGlow and button.dfuiSpellBookGlow:IsShown() end
    local function dirty(i)
        send(sb,"ACTIONBAR_SLOT_CHANGED",i)
        tick(sb,0.01)
    end
    send(sb,"UPDATE_BINDINGS")
    tick(sb,0.01)
    query("Renew")
    actions=0
    mouse("OnEnter")
    assert(first.highlight:IsShown() and first.highlight.opacity==.65 and first.textBg2.opacity==1 and not first.pushedFlash:IsShown())
    assert(marked(bars[1]) and marked(bars[4]) and not marked(bars[3]) and actions==0)
    local glow=bars[1].dfuiSpellBookGlow
    assert(bars[1].dfEffects.book.draw and bars[4].dfEffects.book.draw)
    mouse("OnMouseDown")
    assert(not first.highlight:IsShown() and first.pushedFlash:IsShown())
    assert(first.border.x==1.5 and first.border.y==0 and owner:GetWidth()==37 and not first.activeRim:IsShown())
    mouse("OnMouseUp")
    assert(first.highlight:IsShown() and not first.pushedFlash:IsShown())
    mouse("OnMouseDown")
    mouse("OnLeave")
    assert(not first.highlight:IsShown() and not first.pushedFlash:IsShown())
    checkShadow()
    assert(not marked(bars[1]) and not marked(bars[4]) and not GameTooltip:IsOwned(owner))
    assert(not bars[1].dfEffects.book.draw and not bars[4].dfEffects.book.draw)
    mouse("OnMouseUp")
    assert(not first.highlight:IsShown())
    mouse("OnEnter")
    assert(bars[1].dfuiSpellBookGlow==glow)
    slots[61]=nil
    dirty(61)
    assert(not marked(bars[1]) and marked(bars[4]))
    mouse("OnMouseDown")
    mouse("OnDragStart")
    assert(not first.pushedFlash:IsShown() and not sb.hovered and not marked(bars[4]))
    mouse("OnEnter")
    query("Blast")
    assert(not marked(bars[4]) and not marked(bars[2]),"wrong rank marked")
    local rim=first.activeRim
    -- 10.1 SpellButtonMixin:OnLeave removes hover, not the missing-action rim.
    mouse("OnLeave")
    for i=1,2 do
        mouse("OnEnter")
        assert(rim:IsShown() and first.highlight:IsShown() and GameTooltip:IsOwned(owner))
        mouse("OnLeave")
        assert(rim:IsShown() and not first.highlight:IsShown() and not sb.hovered and not GameTooltip:IsOwned(owner))
    end
    mouse("OnEnter")
    assert(rim:IsShown() and rim.width==48 and rim.height==48 and rim.layer=="OVERLAY")
    assert(string.find(rim.texture,"spellbook_retail_bags.tga",1,true))
    assert(rim.uvLeft==209/512 and rim.uvRight==253/512 and rim.uvTop==46/256 and rim.uvBottom==90/256)
    do
        local count, info = GetNumShapeshiftForms, GetShapeshiftFormInfo
        function GetNumShapeshiftForms() return 1 end
        function GetShapeshiftFormInfo() return "icon", first.rawName end
        sb:UpdateSpellDisplay()
        assert(first.isForm and not first.isPassive and not first.activeRim:IsShown())
        GetNumShapeshiftForms, GetShapeshiftFormInfo = count, info
        sb:UpdateSpellDisplay()
        assert(first.activeRim:IsShown())
    end
    ink(first.rank,"inkBody")
    do
        local full="Rank 2 "..string.format(DFUI.L("下一级需%d级"),40)
        local expected=DFUI.MeasureWidth(full,first.rank)<=first.rank:GetWidth() and full or "Rank 2 · Frost"
        assert(first.rank.content==expected and first.sourceSpell.nextRankLevel==40,first.rank.content)
    end
    sub="等级 2"
    dirty(62)
    assert(marked(bars[2]) and first.spellIndex==20 and not first.activeRim:IsShown())
    mouse("OnLeave")
    assert(not rim:IsShown() and not first.highlight:IsShown())
    slots[62]=nil
    dirty(62)
    assert(rim:IsShown() and not first.highlight:IsShown() and first.canPlace)
    -- Changing stance must not make another page look empty or offer its key.
    slots[88],sub="Blast","等级 2"
    dirty(88)
    assert(not rim:IsShown() and not first.canPlace and not first.keyText, "missing off-page slot 88")
    assert(first.placementHint==DFUI.L("已放在其他动作条分页或姿态栏"))
    call(sb.missingCheckbox,"OnClick")
    assert(not first:IsShown())
    call(sb.missingCheckbox,"OnClick")
    slots[88]=nil
    dirty(88)
    assert(first.activeRim:IsShown())
    slots[62]="Blast"
    sub=nil
    dirty(62)
    assert(not rim:IsShown())
    log("PASS spellbook: hover exits twice, matching slot clears gold, removal restores gold, ambiguous rank stays quiet")
    mouse("OnEnter")
    assert(not marked(bars[2]),"ambiguous rank marked")
    query("Aura")
    assert(not first.activeRim:IsShown())
    assert(first.border:IsShown() and string.find(first.border.texture,"spellbook_retail_parts.blp",1,true))
    -- 已学会的技能名金色，可学未学的白色
    do local c=first.isUnlearned and DFUI.Typography.white or DFUI.Typography.gold
        assert(first.name.r==c[1] and first.name.g==c[2] and first.name.b==c[3],"unexpected spellbook name colour") end
    ink(first.passive,"inkBody")
    ink(first.racial,"inkBody")
    checkShadow()
    assert(first.border.width==70 and first.border.height==65 and first.border.layer=="ARTWORK")
    assert(first.border.x==1.5 and first.border.y==0 and first.border.uvTop==113/256 and first.border.uvLeft==1/256)
    assert(first.highlight.texture=="Interface\\Buttons\\ButtonHilight-Square" and first.textBg2.opacity==1)
    local oldCast, oldPickup, oldInsert = CastSpell, PickupSpell, DFUI.InsertSpellLink
    local function invalid() error("passive entry triggered a spell action") end
    CastSpell, PickupSpell, DFUI.InsertSpellLink=invalid,invalid,invalid
    mouse("OnClick")
    mouse("OnDragStart")
    call(owner,"OnClick","RightButton")
    assert(sb.query=="aura" and not sb.locator:IsShown() and GameTooltip:IsOwned(owner))
    CastSpell, PickupSpell, DFUI.InsertSpellLink=oldCast,oldPickup,oldInsert
    mouse("OnMouseDown")
    assert(first.highlight:IsShown() and first.highlight.opacity==.26 and not first.pushedFlash:IsShown())
    local oldLevel=UnitLevel
    function UnitLevel() return 29 end
    query("Future")
    assert(not first.highlight:IsShown() and not first.pushedFlash:IsShown())
    assert(first.textBg1.opacity==0 and first.textBg2.opacity==0)
    assert(first.rank.content==string.format(DFUI.L("未学 · 需%d级"),30))
    ink(first.name,"inkBody")
    ink(first.rank,"inkBody")
    assert(first.name.sx==0 and first.name.sy==0)
    assert(first.border:IsShown() and first.border.uvTop==180/256 and first.border.height==59 and not first.activeRim:IsShown() and first.border.layer=="ARTWORK")
    assert(first.border.x==1.5 and first.border.y==-3 and first.border.width==70 and GameTooltip:IsOwned(owner))
    assert(string.find(first.border.texture,"spellbook_retail_parts.blp",1,true))
    function UnitLevel() return 30 end
    assert(sb.UNIT_LEVEL)
    send(sb,"UNIT_LEVEL","player")
    -- 已学会的技能名金色，可学未学的白色
    do local c=first.isUnlearned and DFUI.Typography.white or DFUI.Typography.gold
        assert(first.name.r==c[1] and first.name.g==c[2] and first.name.b==c[3],"unexpected spellbook name colour") end
    ink(first.rank,"inkBody")
    checkShadow()
    assert(first.isUnlearned and not first.highlight:IsShown())
    assert(first.rank.content==DFUI.L("未学 · 等级已达标"))
    do
        local old,seen=GameTooltip.AddLine,{}
        function GameTooltip:AddLine(text) seen[text]=true end
        first:ShowTooltip()
        assert(seen[DFUI.L("向职业训练师确认学习条件")] and not seen["等级已达标"])
        GameTooltip.AddLine=old
    end
    first.sourceSpell.levelReq=0
    sb:UpdateSpellDisplay()
    assert(first.rank.content==DFUI.L("未学习"))
    ink(first.name,"inkBody")
    first.sourceSpell.levelReq=30
    UnitLevel=oldLevel
    query("Renew")
    -- 已学会的技能名金色，可学未学的白色
    do local c=first.isUnlearned and DFUI.Typography.white or DFUI.Typography.gold
        assert(first.name.r==c[1] and first.name.g==c[2] and first.name.b==c[3],"unexpected spellbook name colour") end
    ink(first.rank,"inkBody")
    assert(first.rank.content==string.format(DFUI.L("下一级需%d级"),35))
    checkShadow()
    log("PASS: Dragonflight spell text, paper shading, level transition and button reuse")
    assert(first.border.uvTop==113/256 and first.border.height==65 and first.border.x==1.5 and first.border.y==0 and first.border.layer=="ARTWORK")
    assert(first.textBg2.opacity==1)
    assert(first.highlight.texture=="Interface\\Buttons\\ButtonHilight-Square")
    assert(first.highlight:IsShown() and marked(bars[4]))
    query("does not exist")
    assert(not sb.hovered and not marked(bars[4]) and not GameTooltip:IsOwned(owner))
    log("PASS: single hover and press, leave while held, drag, reused art, duplicate actions, macros and ranks")

    query("Renew")
    UIParent:SetWidth(1200); UIParent:SetHeight(800)
    local left,top=0,700
    function sb:GetLeft() return left end
    function sb:GetRight() return left+self:GetWidth() end
    function owner:GetLeft() return left+120 end
    function owner:GetTop() return top end
    function GameTooltip:SetOwner(o,a) self.owner,self.anchor=o,a end
    function GameTooltip:SetPoint(point,parent,rel,x,y) self.rel,self.x,self.y=parent,x,y end
    GameTooltip:SetWidth(300); GameTooltip:SetHeight(240)
    for _,scale in ipairs({1,0.85}) do
        UIParent:SetScale(scale); sb:SetScale(scale*0.9); owner:SetScale(scale*0.9)
        GameTooltip:SetScale(0.95)
        left,top=0,900
        mouse("OnEnter")
        assert(GameTooltip.anchor=="ANCHOR_NONE" and GameTooltip.rel==UIParent)
        assert(GameTooltip.x*0.95>(sb:GetRight()+36)*scale*0.9 and (GameTooltip.y+240)*0.95<=800*scale)
        left,top=740,60
        mouse("OnEnter")
        assert((GameTooltip.x+300)*0.95<left*scale*0.9 and GameTooltip.y>=0)
        UIParent:SetWidth(760)
        left,top=150,450
        mouse("OnEnter")
        assert(GameTooltip.x>=0 and (GameTooltip.x+300)*0.95<=760*scale)
        assert(GameTooltip.y*0.95>top*scale*0.9 or (GameTooltip.y+240)*0.95<(top-48)*scale*0.9)
        UIParent:SetWidth(1200)
    end
    DFUI.tempDB.Tooltip.enabled,DFUI.tempDB.Tooltip.toolTipMouse=true,true
    GameTooltip.rel=nil
    mouse("OnEnter")
    assert(GameTooltip.anchor=="ANCHOR_RIGHT" and not GameTooltip.rel)
    GameTooltip:SetOwner(UIParent)
    mouse("OnLeave")
    assert(GameTooltip:IsOwned(UIParent))
    log("PASS: spell tooltip to either side, narrow fallback, scaled edges, follow-mouse and foreign ownership")

    pet=2
    PetActionButton1,PetActionButton2=CreateFrame(),CreateFrame()
    local petSlot="Pet1"
    function GetPetActionInfo(i)
        if i==1 then return petSlot,nil,"tex",false end
        if i==2 then return "Pet1",nil,"tex",true end
    end
    send(sb,"UNIT_PET","player")
    call(sb.petTab,"OnClick")
    mouse("OnEnter")
    assert(marked(PetActionButton1) and not marked(PetActionButton2) and not marked(bars[4]))
    assert(not first.activeRim:IsShown())
    petSlot="Pet2"
    send(sb,"PET_BAR_UPDATE")
    assert(first.activeRim:IsShown())
    assert(not marked(PetActionButton1))
    petSlot="Pet1"
    send(sb,"PET_BAR_UPDATE")
    assert(marked(PetActionButton1))
    sb:Hide()
    assert(not marked(PetActionButton1) and not sb.hovered)
    log("PASS: pet action token exclusion, pet bar refresh and close cleanup")
end

-- Verify the current trade and spellbook modules through their own event handlers.
do
    local paid, active, cost, level, points, petLevel, present = 0,"Beast Training",10,30,1,5,true
    function GetCraftName() return active end
    function GetNumCrafts() return 2 end
    function GetCraftInfo(i) return "Bite","Rank "..i,"easy",0,nil,cost,level end
    function GetPetTrainingPoints() return points,0 end
    function UnitLevel(unit) if unit=="pet" then return petLevel end return 60 end
    function UnitExists(unit) return unit~="pet" or present end
    function GetCraftNumReagents() return 0 end
    function GetCraftSpellFocus() end
    function GetCraftCooldown() return 0 end
    function GetCraftDescription() return "Training" end
    function DoCraft(i) paid=paid+1 end
    for _,name in ipairs({"Beast Training","宠物训练","野兽训练","训练野兽","宠物技能","Pet Training"}) do
        active=name
        send(prof,"CRAFT_SHOW")
        assert(create.label.content==DFUI.L("学习") and create.disabled)
        assert(not labeled("追踪配方"):IsVisible() and not labeled("已追踪"):IsShown())
        call(create,"OnClick")
        assert(paid==0)
        send(prof,"CRAFT_CLOSE")
    end
    send(prof,"CRAFT_SHOW")
    points=10
    send(prof,"UNIT_PET_TRAINING_POINTS")
    assert(create.disabled)
    petLevel=30
    send(prof,"UNIT_LEVEL","pet")
    assert(not create.disabled)
    present=false
    call(create,"OnClick")
    assert(paid==0 and create.disabled)
    present=true
    send(prof,"UNIT_PET","player")
    call(create,"OnClick")
    assert(paid==1)
    call(row(1),"OnClick","RightButton")
    assert(prof.recipeMenu:IsVisible() and not prof.recipeMenu.track:IsShown() and not row(1).recipe.isFav)
    ToggleGameMenu()
    assert(not prof.recipeMenu:IsShown() and prof:IsVisible())
    call(row(1),"OnClick","RightButton")
    call(prof.recipeMenu.favorite,"OnClick")
    assert(row(1).recipe.isFav and not row(2).recipe.isFav)
    local function query(text) search:SetText(text); call(search,"OnTextChanged") end
    query("等级 2")
    assert(row(2):IsShown() and create.label.content==DFUI.L("学习"))
    query("")
    assert(row(1).recipe.isFav)
    call(row(1),"OnClick","RightButton")
    call(prof.recipeMenu.favorite,"OnClick")
    assert(not row(1).recipe.isFav and row(2):IsShown())
    DFUI_CUR_PROFILE.TradeSkillFavorites[active].Bite=true
    send(prof,"CRAFT_UPDATE")
    tick(prof,0.2)
    assert(row(2).recipe.isFav)
    call(row(2),"OnClick","RightButton")
    call(prof.recipeMenu.favorite,"OnClick")
    assert(not row(2).recipe.isFav and row(1).recipe.isFav)
    send(prof,"CRAFT_CLOSE")
    log("PASS: pet aliases, level and TP, pet loss, legacy favorites, independent ranks and search")
end
do
    local have,attempts,forge,repeats=16,0,true,4
    function GetTradeSkillLine() return "Cooking",75,150 end
    function GetTradeSkillInfo(i)
        if i==2 then return "Grey","trivial",1 end
        return "Food","easy",8
    end
    function GetNumTradeSkills() return 2 end
    function GetTradeSkillNumReagents(i) return i==1 and 1 or 0 end
    local materialReads,materialName,required,quality=0,"Meat",2,""
    function GetTradeSkillReagentInfo()
        materialReads=materialReads+1
        return materialName,"icon",required,have
    end
    function GetTradeSkillReagentItemLink() return quality.."|Hitem:22:0:0|h[Meat]|h" end
    function GetTradeSkillTools(i) if i==1 then return "Forge",forge end end
    function GetTradeSkillCooldown() return 0 end
    function GetTradeskillRepeatCount() return repeats end
    function DoTradeSkill(i,n) attempts=attempts+1 end
    send(prof,"TRADE_SKILL_SHOW")
    local status=find(function(f) return f.content==DFUI.L("需要")..": |cffffd46bForge"..DFUI.L("（待确认）").."|r" end)
    assert(status:IsShown() and not create.disabled)
    assert(prof.filterButton.label.content==DFUI.L("筛选") and prof.filterButton.width==90)
    assert(prof.filterButton.x==4 and prof.filterButton.to==search.parent and not prof.filterMenu:IsShown())
    local function query(text) search:SetText(text); call(search,"OnTextChanged") end
    query("meat")
    assert(labeled("清除筛选"):IsShown())
    query("材料：meat")
    assert(row(1):IsShown() and not labeled("清除筛选"):IsShown())
    materialReads=0
    query("mat:mea")
    assert(materialReads==0)
    query("")
    log("PASS: shared recipe filter button and explicit cached reagent search")
    do
        local oldMade,oldLink=GetTradeSkillNumMade,GetTradeSkillItemLink
        local low,high=2,4
        function GetTradeSkillNumMade() return low,high end
        function GetTradeSkillItemLink() return quality.."|Hitem:23:0:0|h[Food]|h" end
        local function refresh()
            send(prof,"TRADE_SKILL_UPDATE")
            tick(prof,.2)
        end
        refresh()
        local output=find(function(w) return w.kind=="Button" and w.width==54 and w:GetScript("OnEnter") end)
        local count=find(function(w) return w.parent==output.parent and w.content=="×2-4" end)
        local heading=find(function(w) return w.parent==output.parent and w.width==440 and w.to==output end)
        for _,w in ipairs(frames) do
            assert(w.parent~=output or w.fillAlpha~=.82, "output count covers quality ring")
        end
        local edge=find(function(w) return w.parent==output and w.layer=="ARTWORK" and w.width==68 end)
        local icon=find(function(w) return w.parent==output and w.x1==-23 and w.x2==23 end)
        assert(icon.y1==-9 and icon.y2==9 and edge.height==68 and edge.to==output and edge.x==0 and edge.y==0)
        local glow=find(function(w) return w.parent==output and w.layer=="HIGHLIGHT" end)
        assert(glow.width==66 and glow.opacity==.2 and glow.blend=="ADD")
        local mat=find(function(w) return w.kind=="Button" and w.reagentIndex==1 end)
        local hover=mat.materialHover
        assert(count:IsVisible() and math.abs(count.fontSize-DFUI.Typography.style.value.size/.85)<.01 and count.fontFlags=="")
        assert(count.at=="TOPLEFT" and count.edge=="BOTTOMLEFT")
        assert(count.to.to==output and count.to.edge=="RIGHT" and count.x==0 and count.y==-3)
        assert(hover.layer=="BACKGROUND" and not hover.blend and hover.opacity==.5 and string.find(hover.texture,"row-hover.tga",1,true) and not hover:IsShown())
        assert(hover.width==180 and hover.height==40 and mat.width-mat.hit[2]==hover.width)
        assert(mat.width==39 and mat.height==39 and mat.hit[4]==-1)
        for _,case in ipairs({{"ffffff","neutral","white"},{"1eff00","green","green"},{"0070dd","blue","blue"},
            {"a335ee","epic","purple"},{"ff8000","legendary","orange"}}) do
            quality="|cff"..case[1]
            refresh()
            local art="slot_"..case[2]..".tga"
            local border=mat.parent.border
            assert(string.find(border.texture,art,1,true) and string.find(edge.texture,"output-"..case[3]..".tga",1,true))
            assert(border.width==40 and border.height==40 and border.x==0 and border.y==0)
            assert(mat.parent.icon.uvLeft==4/64 and mat.parent.icon.uvRight==60/64)
            assert(edge.uvLeft==0 and edge.uvRight==1 and edge.uvTop==0 and edge.uvBottom==1)
            assert(border.opacity==(case[2]=="neutral" and .65 or case[2]=="green" and .90 or 1))
            assert(edge.opacity==1,"output ring must hide crop edges for every quality")
            if case[2]=="green" then assert(heading.g==1 and heading.r<.2 and heading.b==0) end
            assert(border.uvLeft==12/64 and border.uvTop==12/64 and border.uvRight==52/64 and border.uvBottom==52/64)
        end
        quality=""
        low,high=100,120
        refresh()
        assert(count.content=="×100-120" and math.abs(count.fontSize-DFUI.Typography.style.value.size/.85)<.01 and count:IsVisible())
        low,high=3,3
        refresh()
        assert(count.content=="×3" and math.abs(count.fontSize-DFUI.Typography.style.value.size/.85)<.01 and count:IsVisible())
        low,high=1,1
        refresh()
        assert(not count:IsShown())
        low,high=2,4
        refresh()
        assert(count:IsVisible() and count.content=="×2-4")
        low,high=nil,nil
        refresh()
        assert(not count:IsShown())
        call(mat,"OnEnter")
        assert(hover:IsShown() and GameTooltip:IsOwned(mat))
        call(output,"OnEnter")
        assert(not hover:IsShown() and GameTooltip:IsOwned(output))
        call(mat,"OnLeave")
        assert(GameTooltip:IsOwned(output))
        call(mat,"OnEnter")
        GameTooltip:SetOwner(UIParent)
        call(mat,"OnHide")
        assert(not hover:IsShown() and GameTooltip:IsOwned(UIParent))
        call(mat,"OnEnter")
        call(row(2),"OnClick","LeftButton")
        assert(not mat.parent:IsShown() and not hover:IsShown() and not GameTooltip:IsOwned(mat))
        GetTradeSkillNumMade,GetTradeSkillItemLink=oldMade,oldLink
        call(row(1),"OnClick","LeftButton")
        assert(not count:IsShown() and not hover:IsShown() and mat.parent:IsShown())
        log("PASS: five profession borders, output ranges, hover bounds, ownership and row reuse")
    end
    do
        local oldDesc,oldTools,oldNum,oldMat,oldCd=GetTradeSkillDescription,GetTradeSkillTools,
            GetTradeSkillNumReagents,GetTradeSkillReagentInfo,GetTradeSkillCooldown
        local mats,fire,owned,seconds,desc=1,1,0,0,nil
        function GetTradeSkillDescription() return desc end
        function GetTradeSkillTools(i) if i==1 and fire~=nil then return "烹饪用火",fire end end
        function GetTradeSkillNumReagents(i) if i==1 then return mats end return 0 end
        function GetTradeSkillReagentInfo(i,j) return "配料"..j,"icon",1,owned end
        function GetTradeSkillCooldown(i) return i==1 and seconds or 0 end
        local function switch()
            call(row(2),"OnClick","LeftButton")
            call(row(1),"OnClick","LeftButton")
        end
        switch()
        local label=find(function(w) return w.content==DFUI.L("材料") and w.x==28 end)
        local divider=find(function(w) return w.to==label and w.gradient=="HORIZONTAL" end)
        local footer=find(function(w) return w.content==string.format(DFUI.L("还缺 %d 种材料"),1) and w.edge=="RIGHT" end)
        assert(label.y==-166 and divider:IsVisible() and divider.height==1 and divider.width==380 and footer.to==label)
        assert(status.content==DFUI.L("需要")..": |cffffd46b烹饪用火"..DFUI.L("（待确认）").."|r" and create.disabled)
        owned=1
        send(prof,"BAG_UPDATE"); tick(prof,.2)
        assert(footer.content==string.format(DFUI.L("请在%s旁制作"),"烹饪用火") and not create.disabled and footer.edge=="BOTTOMLEFT" and divider.width==502)
        fire=0
        tick(prof,.41)
        assert(footer.content==string.format(DFUI.L("请靠近%s"),"烹饪用火") and create.disabled and label.y==-166)
        fire,seconds=1,24
        switch()
        assert(label.y==-250 and footer.content==DFUI.L("冷却中").." · 24"..DFUI.L(" 秒") and create.disabled)
        owned=0
        send(prof,"BAG_UPDATE"); tick(prof,.2)
        assert(footer.content==string.format(DFUI.L("还缺 %d 种材料"),1))
        local disabled=find(function(w) return w.parent==create and rawget(w,"Sync") end)
        local add,lines=GameTooltip.AddLine,""
        function GameTooltip:AddLine(value) lines=lines..value end
        call(disabled,"OnEnter")
        assert(string.find(lines,"配料1 · "..DFUI.L("缺 ").."1",1,true) and string.find(lines,DFUI.L("冷却")..": 24s",1,true))
        call(disabled,"OnLeave")
        GameTooltip.AddLine=add
        owned=1
        send(prof,"BAG_UPDATE"); tick(prof,.2)
        assert(footer.content==DFUI.L("冷却中").." · 24"..DFUI.L(" 秒"))
        seconds=0
        tick(prof,1.1)
        assert(label.y==-250 and not create.disabled and footer.content==string.format(DFUI.L("请在%s旁制作"),"烹饪用火"))
        status.measuredHeight=50
        switch()
        assert(label.y==-250)
        status.measuredHeight=0
        switch()
        assert(label.y==-250)
        status.measuredHeight=nil
        function GetTradeSkillTools(i) if i==1 then return string.rep("长工具名",16),1 end end
        switch()
        assert(label.y==-250)
        function GetTradeSkillTools() end
        fire,desc,mats,owned=nil,string.rep("长描述",24),8,0
        switch()
        assert(label.y==-250 and footer.content==string.format(DFUI.L("还缺 %d 种材料"),8))
        local last=find(function(w) return w.reagentIndex==8 end)
        assert(last.parent.y==-62 and last.parent.x==380)
        desc,mats,owned=nil,3,8
        switch()
        assert(label.y==-166 and footer.content=="" and not last.parent:IsShown())
        local third=find(function(w) return w.reagentIndex==3 and w:IsVisible() end)
        assert(third.parent.x==0 and third.parent.y==-116)
        desc="使用：使你的生命值上限提高120点，持续1小时。CD: 3 sec"
        local effect=find(function(f) return f.parent==label.parent and f.width==500 and f.GetStringHeight end)
        effect.measuredHeight=0
        switch()
        assert(label.y==-166 and effect.height>0 and effect.height<50)
        effect.measuredHeight=nil
        desc="迟到的说明 30 秒"
        send(prof,"TRADE_SKILL_UPDATE"); tick(prof,.2)
        assert(label.y==-166 and label.parent.info.body==desc and label.parent.info:IsShown())
        desc=desc.."\n第二行"
        send(prof,"TRADE_SKILL_UPDATE"); tick(prof,.2)
        assert(label.y==-250 and label.parent.info.body==desc)
        desc=nil
        send(prof,"TRADE_SKILL_UPDATE"); tick(prof,.2)
        assert(label.y==-250 and not label.parent.info:IsShown())
        call(row(2),"OnClick","LeftButton")
        assert(not label:IsShown() and not divider:IsShown() and not labeled("追踪配方"):IsShown())
        assert(footer.edge=="BOTTOMLEFT" and footer.content=="")
        GetTradeSkillDescription,GetTradeSkillTools,GetTradeSkillNumReagents,GetTradeSkillReagentInfo,
            GetTradeSkillCooldown=oldDesc,oldTools,oldNum,oldMat,oldCd
        call(row(1),"OnClick","LeftButton")
        log("PASS: compact recipe, stable layout, fire evidence, cooldown, footer and 0/1/3/8 materials")
    end
    quantity:SetText("5")
    call(quantity,"OnTextChanged")
    call(quantity,"OnMouseWheel",-1)
    assert(quantity:GetText()=="4")
    call(quantity,"OnMouseWheel",1)
    assert(quantity:GetText()=="5" and attempts==0)
    local line=find(function(x) return x.content=="16/10" end)
    local slot=line.parent
    assert(slot.countText==line and not slot.shortage:IsShown() and not slot.shortageBg:IsShown())
    assert(string.find(slot.border.texture,"slot_neutral.tga",1,true))
    have=5
    call(create,"OnClick")
    call(all,"OnClick")
    assert(attempts==0 and line.content=="5/10" and create.disabled and all.disabled)
    local footer=find(function(w) return w.content==string.format(DFUI.L("还缺 %d 种材料"),1) and w.edge=="RIGHT" end)
    assert(footer:IsVisible() and footer.to.content==DFUI.L("材料") and footer.x==510)
    assert(slot.shortage.content==DFUI.L("缺 ").."5" and slot.shortage:IsShown() and slot.shortageBg:IsShown())
    assert(slot.nameText.r==1 and slot.shortage.r==1 and slot.shortage.g<.7)
    if DFUI.MeasureWidth(line.content,line)+DFUI.MeasureWidth(slot.shortage.content,slot.shortage)+12>slot:GetWidth()-52 then
        assert(slot.shortage.at=="TOPRIGHT" and slot.shortage.to==slot and slot.shortage.x==-6 and slot.shortage.y==-4)
    else
        assert(slot.shortage.at=="LEFT" and slot.shortage.to==line and slot.shortage.x==8)
    end
    call(slot.iconFrame,"OnEnter")
    assert(slot.iconFrame.materialHover:IsVisible() and slot.shortage:IsVisible() and slot.shortageBg:IsVisible())
    call(slot.iconFrame,"OnLeave")
    assert(not slot.iconFrame.materialHover:IsShown())
    local reason=find(function(x) return x.parent==create and rawget(x,"Sync") end)
    local previous,tip=GameTooltip.AddLine,""
    function GameTooltip:AddLine(value) tip=tip..value end
    assert(reason:IsShown())
    call(reason,"OnEnter")
    assert(string.find(tip,"Meat · "..DFUI.L("缺 ").."5",1,true))
    call(reason,"OnLeave")
    call(row(2),"OnEnter")
    assert(string.find(tip,DFUI.L("灰色 · 不再提升技能"),1,true))
    call(row(2),"OnLeave")
    GameTooltip.AddLine=previous
    quantity:SetText("2")
    call(quantity,"OnTextChanged")
    assert(not create.disabled and all.disabled)
    assert(footer.content==string.format(DFUI.L("请在%s旁制作"),"Forge"))
    quantity:SetText("5")
    call(quantity,"OnTextChanged")
    have=0
    send(prof,"BAG_UPDATE")
    send(prof,"BAG_UPDATE")
    tick(prof,0.2)
    assert(create.disabled and line.content=="0/10" and slot.shortage.content==DFUI.L("缺 ").."10" and slot.shortage:IsShown())
    have=16
    send(prof,"BAG_UPDATE")
    tick(prof,0.2)
    assert(not slot.shortage:IsShown() and not slot.shortageBg:IsShown() and line.content=="16/10")
    -- A wide shortage shares the name row. Reusing the slot must restore the full name and tint.
    materialName,required,quality="超长材料名称测试蓝宝石",2000,"|cff0070dd"
    send(prof,"BAG_UPDATE"); tick(prof,0.2)
    do
        local gap=DFUI.L("缺 ").."9984"
        if DFUI.MeasureWidth(gap,slot.shortage)+DFUI.MeasureWidth("M…",slot.nameText)+12>128 then gap="-9984" end
        assert(slot.shortage.x==-6 and slot.shortage.content==gap and line.content=="16/10000")
        assert(string.find(slot.nameText.content,"^超") and string.find(slot.nameText.content,"…",1,true) and slot.iconFrame.reagentName==materialName)
        assert(DFUI.MeasureWidth(slot.nameText.content,slot.nameText)+DFUI.MeasureWidth(gap,slot.shortage)+12<=128)
    end
    assert(string.find(slot.border.texture,"slot_blue.tga",1,true))
    materialName,required,quality,have="Meat",2,"",10
    send(prof,"BAG_UPDATE"); tick(prof,0.2)
    assert(line.content=="10/10" and not slot.shortage:IsShown() and not slot.shortageBg:IsShown())
    assert(slot.nameText.content=="Meat" and string.find(slot.border.texture,"slot_neutral.tga",1,true))
    have=16
    send(prof,"BAG_UPDATE"); tick(prof,0.2)
    call(create,"OnClick")
    assert(attempts==1)
    send(prof,"UPDATE_TRADESKILL_RECAST")
    local progress=find(function(x) return x.content==DFUI.L("剩余 ").."4"..DFUI.L(" 次") end)
    repeats=0
    send(prof,"UPDATE_TRADESKILL_RECAST")
    assert(not progress:IsShown())
    runWithTextures(function() call(labeled("追踪配方"),"OnClick") end)
    local close=labeled("取消追踪")
    local tracker=close.parent
    assert(tracker:IsShown() and tracker.entries[1].amount==5 and tracker.items[1].need==10)
    send(prof,"TRADE_SKILL_CLOSE")
    function GetContainerNumSlots(bag) return bag==1 and 2 or 0 end
    function GetContainerItemLink(bag,slot) return "|Hitem:22:0|h[Meat]|h" end
    function GetContainerItemInfo(bag,slot) return "Icon",3 end
    send(tracker,"BAG_UPDATE")
    tick(tracker,0.1)
    assert(tracker.items[1].have==6 and tracker.lines[1].count.content=="6/10" and tracker.lines[1].status.content==DFUI.L("缺 ").."4")
    call(close,"OnClick")
    assert(not tracker:IsShown() and not tracker.items)
    log("PASS: live material recheck, batch totals, recast progress and detached tracking across bag events")
end
do
    local live,rank,submitted="Review (Minor)","Rank 1",0
    function GetNumSpellTabs() return 2 end
    function GetSpellTabInfo(i)
        if i==1 then return "General","tex",0,12 end
        return "Utility","tex",12,1
    end
    function GetSpellName(i,b)
        if i==1 then return live,rank end
        if i==13 then return "Cooking" end
        return "Aux"..i
    end
    function IsSpellPassive() return false end
    function HasAction(i) return i==61 end
    function GetActionText() end
    function GetBindingKey() return "MOUSEWHEELUP","CTRL-1" end
    function GetBindingText(v) return v end
    local enabled,casting=0,false
    function GetSpellCooldown() return 0,0,enabled end
    function IsCurrentCast(i) return i==1 and casting end
    function DFUI:GetSpellbookUnlearned() return {nextRank={},byTab={}} end
    function DFUI:InsertSpellLink() return false end
    function IsShiftKeyDown() return false end
    function CastSpell() submitted=submitted+1 end
    function PickupSpell() submitted=submitted+1 end
    local brightness
    function first.icon:SetVertexColor(r,g,b) brightness=r end
    local tip={reads=0}
    function tip:SetSpell(i) self.i=i;self.reads=self.reads+1 end
    function tip:NumLines() return 2 end
    function tip:GetLine() if self.i==8 then return "Unusual effect" end return "Ordinary effect" end
    function scanner:GetLine() return live,rank end
    function DFUI_Libs.libtipscan:GetScanner(name)
        if name=="SpellBookDescription" then return tip end
        return scanner
    end
    spellsChanged()
    showBook()
    call(sb.Tabs[1],"OnClick")
    assert(string.find(first.newGlow.texture,"spellbook_retail_highlight.blp",1,true))
    assert(first.newGlow:IsShown() and brightness==0.4 and first.keyText=="MOUSEWHEELUP / CTRL-1")
    call(first.iconBtn,"OnEnter")
    assert(not DFUI_CUR_PROFILE.__spellBook.newSpells[live])
    call(first.iconBtn,"OnLeave")
    enabled,casting=1,true
    send(sb,"SPELL_UPDATE_COOLDOWN")
    send(sb,"CURRENT_SPELL_CAST_CHANGED")
    assert(brightness==1 and first.casting:IsShown())
    rank="Rank 2"
    spellsChanged()
    assert(first.newGlow:IsShown())
    live="Different"
    call(first.iconBtn,"OnClick","LeftButton")
    assert(submitted==0)
    live="Another"
    call(first.iconBtn,"OnDragStart")
    assert(submitted==0)
    call(first.iconBtn,"OnMouseDown","LeftButton")
    rank="Rank 3"
    spellsChanged()
    call(first.iconBtn,"OnDragStart")
    call(first.iconBtn,"OnMouseUp","LeftButton")
    call(first.iconBtn,"OnClick","LeftButton")
    assert(submitted==0,"release after cancelled drag cast the replacement spell")
    call(first.iconBtn,"OnClick","LeftButton")
    assert(submitted==1)
    call(first.iconBtn,"OnMouseDown","LeftButton")
    call(first.iconBtn,"OnHide")
    call(first.iconBtn,"OnClick","LeftButton")
    assert(submitted==1,"a press survived closing the spell page")
    log("PASS: rank and variant marks, stale clicks and drag, press during reorder, cast and dual wheel binding")
    local function query(text) sb.searchBox:SetText(text); call(sb.searchBox,"OnTextChanged") end
    query("unusual")
    assert(not first:IsShown() and tip.reads==0)
    local empty=find(function(w) return w.parent==sb.pageText.parent and w.heading and w.detail end)
    assert(empty:IsShown() and empty.heading.content==DFUI.L("没有匹配的技能") and not sb.pageText:IsShown())
    assert(math.abs(empty.heading.fontSize-DFUI.Typography.style.inkSection.size/.9)<.01 and math.abs(empty.detail.fontSize-DFUI.Typography.style.inkBody.size/.9)<.01 and string.find(empty.detail.content,DFUI.L("点搜索框内的 × 清空关键词，保留筛选。"),1,true))
    call(sb.descCheck,"OnClick")
    assert(empty.heading.content==DFUI.L("正在搜索技能说明…") and empty.detail.content=="")
    tick(sb.descriptionWorker,0.016)
    assert(tip.reads==6)
    tick(sb.descriptionWorker,0.016)
    tick(sb.descriptionWorker,0.016)
    assert(first.spellIndex==8 and tip.reads==13 and not sb.descriptionWorker:IsShown())
    assert(not empty:IsShown() and sb.pageText:IsShown())
    query("ordina")
    assert(sb.learnedCount==12 and tip.reads==13)
    sb:Hide()
    send(prof,"TRADE_SKILL_SHOW")
    assert(prof.Tabs[2].profName=="Cooking" and prof.Tabs[2].spellIndex==13)
    prof:Hide()
    log("PASS: incremental description search, cache reuse and profession discovery outside first tab")
    DFUI.GetSpellbookUnlearned=actualUnlearned
    -- This tooltip fixture belongs to the current book, which only has General and Utility.
    db.example.category="General"
    local hasPrereq, spent, free = nil,4,0
    function GetNumTalentTabs() return 1 end
    function GetTalentTabInfo() return "General","tex",spent end
    function GetNumTalents() return 2 end
    function GetTalentInfo(tab,i)
        if i==1 then return "Root","tex",1,2,1,2 end
        return "New talent","tex",2,2,0,1
    end
    function UnitCharacterPoints() return free end
    function GetTalentPrereqs() return 1,2,hasPrereq end
    function UnitLevel() return 60 end
    local lines={}
    function GameTooltip:AddLine(label,r,g,b) lines[label]=g end
    send(sb,"CHARACTER_POINTS_CHANGED")
    showBook()
    call(sb.Tabs[1],"OnClick")
    query("New talent")
    assert(first.talent and first.levelReq==15 and first.talent.pointsInTree==5)
    assert(first.rank.content==string.format(DFUI.L("本系还需投入%d点"),1) and not first.meetsLevel)
    assert(first.name.r==DFUI.Typography.style.inkBody.color[1] and first.name.g==DFUI.Typography.style.inkBody.color[2] and first.name.sx==0 and first.textBg1.opacity==0)
    call(first.iconBtn,"OnEnter")
    assert(lines[string.format(DFUI.L("先将「%s」加满"),'Root')] and not lines["可用天赋点 0"])
    hasPrereq=1
    lines={}
    send(sb,"CHARACTER_POINTS_CHANGED")
    assert(lines[string.format(DFUI.L("在「%s」再投入 %d 点"),'General',1)])
    spent,free,hasPrereq=5,0,1
    lines={}
    send(sb,"CHARACTER_POINTS_CHANGED")
    assert(first.rank.content==string.format(DFUI.L("天赋 · 最早%d级"),15) and lines[DFUI.L("还需 1 个天赋点")])
    assert(not lines[string.format(DFUI.L("先将「%s」加满"),'Root')])
    spent,free,hasPrereq=5,1,1
    lines={}
    send(sb,"CHARACTER_POINTS_CHANGED")
    assert(lines[string.format(DFUI.L("在「%s」天赋中学习"),'General')])
    assert(not lines[DFUI.L("还需 1 个天赋点")])
    spent,free=nil,nil
    lines={}
    send(sb,"CHARACTER_POINTS_CHANGED")
    assert(first.rank.content==string.format(DFUI.L("天赋 · 最早%d级"),15) and lines[DFUI.L("请在天赋面板查看学习条件")])
    query("Example")
    assert(first.isUnlearned and not first.talent and lines[DFUI.L("向职业训练师确认学习条件")])
    spent,free=5,1
    sb:Hide()
    assert(not sb.descriptionWorker:IsShown())
    log("PASS: trainer attribution, live points, named talent prerequisite and recycled tooltip")
end

do
    local function status(s) log("METRIC "..s) end
    function GetTradeskillRepeatCount() return 5 end
    local binding="F1"
    local oldAdd,oldSet=GameTooltip.AddLine,GameTooltip.SetSpell
    local tooltip,reads,added=nil,0,0
    function GetBindingKey() return binding end
    function GetBindingText(v) return v end
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "General","tex",0,3 end
    function GetSpellName(i)
        if i==1 then return "Cooking" end
        return "Sample","Rank "..(i-1)
    end
    function HasAction(i) return i==61 end
    function GetActionText() end
    function scanner:GetLine() return "Sample","Rank 1" end
    function DFUI:GetSpellbookUnlearned() return {nextRank={},byTab={}} end
    function GameTooltip:SetSpell(i,b) reads=reads+1; tooltip="none"; added=0; self.spell=i end
    function GameTooltip:AddLine(text)
        added=added+1
        assert(added==1,"duplicate spell tooltip: "..text)
        tooltip=text
    end
    spellsChanged()
    showBook()
    call(sb.Tabs[1],"OnClick")
    if sb.learnedCount==2 then call(labeled("显示法术等级"),"OnClick") end
    local low=sb.spellButtons[2]
    assert(low.spellIndex==2 and low.keyText=="F1")
    assert(low.rank.content=="Rank 1" and not low.placementHint)
    assert(not first.rank:IsShown() and first.placementHint==DFUI.L("拖动图标添加到动作条"))
    call(low.iconBtn,"OnEnter")
    binding="F2"
    reads=0
    send(sb,"UPDATE_BINDINGS");tick(sb,0.02)
    assert(reads==1 and low.keyText=="F2" and string.find(tooltip,"F2",1,true))
    status("hover rebind: label="..low.keyText.." tooltip="..tooltip.." tooltip redraws="..reads)
    binding=nil
    send(sb,"UPDATE_BINDINGS");tick(sb,0.02)
    assert(not low.keyText and low.placementHint==DFUI.L("未设置快捷键"))
    assert(low.rank:IsShown() and low.rank.content=="Rank 1" and not low.bindKey:IsShown())
    assert(labeled("锁定动作条").dfCheck)
    assert(sb.quickBind and sb.quickBind.dfFace and tooltip==DFUI.L("Alt + 左键设置快捷键"),tooltip)
    MultiBarBottomLeftButton1:Hide()
    low:ShowTooltip()
    assert(added==1 and tooltip==DFUI.L("未设置快捷键"))
    MultiBarBottomLeftButton1:Show()
    local singleSlot=HasAction
    function HasAction(i) return i==61 or i==62 end
    send(sb,"ACTIONBAR_SLOT_CHANGED",62);tick(sb,.02)
    low:ShowTooltip()
    assert(added==1 and tooltip==DFUI.L("Alt + 左键设置快捷键"),tooltip)
    binding="F3"
    send(sb,"UPDATE_BINDINGS");tick(sb,.02)
    assert(added==1 and tooltip==DFUI.L("快捷键").."  F3",tooltip)
    HasAction=singleSlot
    send(sb,"ACTIONBAR_SLOT_CHANGED",62);tick(sb,.02)
    log("PASS: one contextual spell hint for single, duplicate and rebound buttons")
    binding="F2"
    send(sb,"UPDATE_BINDINGS");tick(sb,0.02)
    call(low.iconBtn,"OnLeave")
    call(labeled("显示法术等级"),"OnClick")
    assert(low.spellIndex==3)
    call(low.iconBtn,"OnEnter")
    assert(not low.keyText and string.find(low.placementHint,"1"..DFUI.L(" 级"),1,true) and string.find(low.placementHint,"F2",1,true))
    assert(tooltip==low.placementHint)
    assert(low.rank.content=="Rank 2" and string.find(low.placementHint,DFUI.L("动作条上是"),1,true))
    assert(not low.bindKey:IsShown() and DFUI.MeasureWidth(low.rank.content,low.rank)<=120)
    local oldAction,oldLine=HasAction,scanner.GetLine
    local function refresh()
        send(sb,"ACTIONBAR_SLOT_CHANGED",61)
        tick(sb,.02)
    end
    HasAction=function() return false end
    refresh()
    assert(low.rank.content=="Rank 2" and low.placementHint==DFUI.L("拖动图标添加到动作条") and not low.keyText)
    local oldLock=LOCK_ACTIONBAR
    LOCK_ACTIONBAR="1"
    low:ShowTooltip()
    assert(added==1 and tooltip==DFUI.L("按住 Shift 拖到动作条"))
    LOCK_ACTIONBAR=oldLock
    HasAction=oldAction
    function scanner:GetLine() return "Sample",nil end
    refresh()
    assert(low.placementHint==DFUI.L("动作条上的技能等级未知") and not low.keyText)
    function scanner:GetLine() return "Sample","等级 2" end
    refresh()
    assert(low.keyText=="F2" and low.rank.content=="Rank 2" and not low.placementHint)
    scanner.GetLine=oldLine
    refresh()
    assert(string.find(low.placementHint,"1"..DFUI.L(" 级"),1,true) and not low.keyText)
    log("PASS: source and training advice, rank-safe placement, unbound key, search hints and reused cells")
    status("rank1 placed, ranks folded: shown="..low.spellRank.." keys="..tostring(low.keyText).." tooltip="..tooltip)
    call(low.iconBtn,"OnLeave")
    call(sb.missingCheckbox,"OnClick","LeftButton")
    status("rank1 placed, ranks folded, unplaced results="..sb.learnedCount.." first="..first.spellName)
    call(sb.missingCheckbox,"OnClick","LeftButton")
    -- Profession ranks stay visible with or without an action or shortcut.
    function GetSpellName(i)
        if i==1 then return "地精工程师","专业" end
        if i==2 then return "急救","大师级" end
        return "弓射击"
    end
    function scanner:GetLine() return "急救","大师级" end
    binding=nil
    call(low.iconBtn,"OnLeave")
    spellsChanged()
    send(sb,"ACTIONBAR_SLOT_CHANGED",61)
    tick(sb,.02)
    local checked=0
    for _,btn in ipairs(sb.spellButtons) do
        if btn:IsShown() and btn.rawName=="地精工程师" then
            assert(btn.rank:IsShown() and btn.rank.content=="专业" and btn.placementHint==DFUI.L("拖动图标添加到动作条"))
            checked=checked+1
        elseif btn:IsShown() and btn.rawName=="急救" then
            assert(btn.rank:IsShown() and btn.rank.content=="大师级" and btn.placementHint==DFUI.L("未设置快捷键"))
            checked=checked+1
        elseif btn:IsShown() and btn.rawName=="弓射击" then
            assert(not btn.rank:IsShown() and btn.placementHint==DFUI.L("拖动图标添加到动作条"))
            checked=checked+1
        end
    end
    assert(checked==3)
    sb:Hide()
    GameTooltip.AddLine,GameTooltip.SetSpell=oldAdd,oldSet
    local names,icons,mats,counts,submit=0,0,0,0,nil
    function GetTradeSkillLine() return "Cooking",40,75 end
    function GetNumTradeSkills() return 300 end
    function GetTradeSkillInfo(i) names=names+1; return "Dish"..i,"easy",6 end
    function GetTradeSkillIcon(i) icons=icons+1; return "Icon"..i end
    function GetTradeSkillTools(i) if i==1 then return "熔炉",1 end end
    function GetTradeSkillCooldown() return 0 end
    function GetTradeSkillNumReagents(i) counts=counts+1; return 3 end
    function GetTradeSkillReagentInfo(i,j) mats=mats+1; return "Meat"..j,"icon",2,12 end
    function DoTradeSkill(i,n) submit="Dish"..i.." x"..n end
    local function query(value) search:SetText(value);call(search,"OnTextChanged") end
    send(prof,"TRADE_SKILL_SHOW")
    local line=find(function(x) return x.width==400 and type(x.content)=="string" and string.find(x.content,"熔炉",1,true) end)
    assert(line.content==DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（待确认）").."|r" and not all.disabled)
    local cancel=labeled("取消")
    local stops=0
    function SpellStopCasting() stops=stops+1 end
    send(prof,"SPELLCAST_START","Hearthstone")
    call(cancel,"OnClick")
    assert(stops==0 and cancel.disabled,"profession cancel interrupted an unrelated spell")
    call(all,"OnClick")
    DFUI:SetTempDB("TradeSkill","craftProgress",true)
    arg2=1500
    send(prof,"SPELLCAST_START","Dish1")
    assert(prof.craftMeter:IsShown() and not prof.craftMeter.mouse)
    assert(DFUI.Motion.craftName=="Dish1" and DFUI.Motion.craftStart==GetTime())
    tick(prof.craftMeter,.5)
    assert(prof.craftMeter.fill.width>40 and prof.craftMeter.fill.width<50)
    assert(not cancel.disabled)
    submit=nil
    call(create,"OnClick")
    assert(not submit and not cancel.disabled,"a second submit replaced the active craft")
    local s1=line.content
    tick(prof.craftMeter,1)
    send(prof,"SPELLCAST_STOP")
    assert(not prof.craftMeter:IsShown())
    local sweep=assert(prof.craftMeter.sweep)
    assert(sweep.dfEffects.finish.draw==DFUI.Motion.preview.craft and not sweep.mouse)
    DFUI:SetTempDB("TradeSkill","craftProgress",false)
    send(prof,"UPDATE_TRADESKILL_RECAST")
    send(prof,"SPELLCAST_START","Dish1")
    assert(all.label.content==DFUI.L("全部").." (6)" and string.find(s1,"66ff66",1,true) and s1==line.content)
    status("bulk 1st="..s1.." 2nd="..line.content)
    send(prof,"SPELLCAST_INTERRUPTED")
    assert(cancel.disabled)
    call(create,"OnClick")
    send(prof,"SPELLCAST_START","Dish1")
    call(cancel,"OnClick")
    call(cancel,"OnClick")
    assert(stops==1 and cancel.disabled)
    assert(line.content==DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（待确认）").."|r")
    call(create,"OnClick")
    send(prof,"UI_ERROR_MESSAGE","需要熔炉")
    assert(create.disabled and all.disabled)
    tick(prof,3.2)
    assert(line.content==DFUI.L("需要")..": |cffffd46b熔炉"..DFUI.L("（待确认）").."|r" and not create.disabled and not all.disabled)
    local button=row(1)
    local initial=button.recipeName
    if button:GetScript("OnMouseDown") then call(button,"OnMouseDown","RightButton") end
    call(list,"OnMouseWheel",-1)
    call(button,"OnClick","RightButton")
    status("hold+wheel+release: pressed="..initial.." now="..button.recipeName.." nowFav="..tostring(button.recipe.isFav))
    assert(not button.recipe.isFav and not prof.recipeMenu:IsShown(), "recycled row took favorite")
    call(button,"OnClick","RightButton")
    assert(prof.recipeMenu:IsShown())
    call(list,"OnMouseWheel",-1)
    assert(not prof.recipeMenu:IsShown() and not button.recipe.isFav)
    call(list,"OnMouseWheel",1)
    call(list,"OnMouseWheel",1)
    call(button,"OnMouseDown","RightButton")
    button:Hide()
    button:Show()
    call(button,"OnClick","RightButton")
    assert(not button.recipe.isFav and not prof.recipeMenu:IsShown(),"a hidden recipe kept its pressed state")
    local function measure(label,work)
        names,icons,mats,counts=0,0,0,0
        work()
        status(label.." recipeInfo="..names.." icons="..icons.." numReagents="..counts.." reagentInfo="..mats)
    end
    local function bags()
        for i=1,5 do send(prof,"BAG_UPDATE",i-1) end
        tick(prof,0.15)
    end
    measure("5 bag events",bags)
    measure("material query",function() query("mat:me") end)
    measure("same cached query extended",function() query("mat:meat") end)
    measure("5 bag events during query",bags)
    assert(names==301 and icons==0 and counts==1 and mats==3)
    local stock,reverse=0,false
    function GetTradeSkillInfo(i)
        local k=(reverse and i<=2) and 3-i or i
        return "Dish"..k,"easy",k==1 and stock or 6
    end
    query("")
    call(labeled("有材料"),"OnClick")
    bags()
    assert(button.recipeName=="Dish2" and create.disabled and icons==0)
    stock=999
    bags()
    assert(button.recipeName=="Dish1" and button.recipe.countText=="[999]" and icons==0)
    call(button,"OnClick","LeftButton")
    assert(all.label.content==DFUI.L("全部").." (999)" and all.labelSize==14)
    call(button,"OnMouseDown","RightButton")
    reverse=true
    call(button,"OnClick","RightButton")
    assert(button.recipeName=="Dish2" and not button.recipe.isFav and row(2).selectedOverlay:IsShown())
    assert(not row(2).hoverOverlay:IsShown() and row(1).hoverOverlay:IsShown())
    icons=0
    reverse=false
    bags()
    assert(icons>0 and icons<=21 and button.recipeName=="Dish1" and button.selectedOverlay:IsShown())
    assert(not button.hoverOverlay:IsShown() and row(2).hoverOverlay:IsShown())
    icons=0
    send(prof,"BAG_UPDATE")
    send(prof,"TRADE_SKILL_UPDATE")
    send(prof,"BAG_UPDATE")
    tick(prof,0.15)
    assert(icons>0 and icons<=21)
    stock=6
    bags()
    call(labeled("有材料"),"OnClick")
    log("PASS: cached inventory filter, three-digit quantities, live reorder and profession priority")
    query("")
    call(row(1),"OnClick","LeftButton")
    submit=nil
    if create:GetScript("OnMouseDown") then call(create,"OnMouseDown","LeftButton") end
    query("Dish29")
    if create:GetScript("OnMouseUp") then call(create,"OnMouseUp","LeftButton") end
    call(create,"OnClick","LeftButton")
    status("create held while query changes: was=Dish1 submitted="..tostring(submit))
    assert(not submit, "changed search submitted wrong item")
    query("")
    assert(row(29).selectedOverlay:IsShown(), "clearing a search hid the selected recipe")
    for i=1,3 do call(list,"OnMouseWheel",1) end
    call(row(2),"OnClick","LeftButton")
    submit=nil
    if all:GetScript("OnMouseDown") then call(all,"OnMouseDown","LeftButton") end
    function GetTradeSkillLine() return "Alchemy",40,75 end
    function GetTradeSkillInfo(i) return "Potion"..i,"easy",6 end
    function DoTradeSkill(i,n) submit="Potion"..i.." x"..n end
    send(prof,"TRADE_SKILL_SHOW")
    if all:GetScript("OnMouseUp") then call(all,"OnMouseUp","LeftButton") end
    if not all.disabled then call(all,"OnClick","LeftButton") end
    status("bulk button held across profession SHOW: was=Dish2 submitted="..tostring(submit))
    assert(not submit, "new profession used previous mouse press")
    send(prof,"TRADE_SKILL_CLOSE")
    do
        local function up(fn,key)
            for i=1,60 do
                local name,v=debug.getupvalue(fn,i)
                if name==key then return v end
            end
            error("missing icon pool "..key)
        end
        local update=prof:GetScript("OnUpdate")
        local recipes=up(update,"recipes")
        local pool=up(recipes.WarmIcon,"warmSlots")
        local done=up(recipes.WarmIcon,"warmDone")
        local queue=up(update,"warmQueue")
        local oldLine,oldIcon=GetTradeSkillLine,GetTradeSkillIcon
        local school
        function GetTradeSkillLine() return school,40,75 end
        function GetTradeSkillIcon(i) return school..i end
        local function open(name)
            school=name
            send(prof,"TRADE_SKILL_SHOW")
            for i=1,90 do tick(prof,.016) end
            assert(table.getn(pool)==128 and not queue[1],"unbounded or unfinished warmup")
            for _,slot in ipairs(pool) do
                assert(done[slot.path] and string.sub(slot.path,1,string.len(name))==name)
            end
        end
        open("Cooking")
        local first=pool[1].texture
        open("Alchemy")
        assert(pool[1].texture==first,"warmup allocated a new pool")
        send(prof,"TRADE_SKILL_CLOSE")
        assert(not next(done) and not queue[1],"closed profession kept its icon queue")
        for _,slot in ipairs(pool) do assert(not slot.path and not slot.texture.path) end
        GetTradeSkillLine,GetTradeSkillIcon=oldLine,oldIcon
        log("PASS: bounded recipe warmup, switch, texture reuse and release")
    end
    log("PASS: recipe press ownership across scroll, search and changed profession")
end
do
    local profession, opened, submits = "Cooking", nil, 0
    local id, moved, ambiguous, missing, bags, shift = 22, false, false, false, 0, false
    local function link(i,name) return "|Hitem:"..i..":0|h["..name.."]|h" end
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "General","icon",0,2 end
    function GetSpellName(i) return i==1 and "Cooking" or "Alchemy" end
    function CastSpell(i,b) assert(b=="spell"); opened=GetSpellName(i) end
    function GetTradeSkillLine() return profession,40,75 end
    function GetNumTradeSkills() return 28 end
    function GetTradeSkillInfo(i)
        if profession=="Cooking" and not missing and (i==(moved and 27 or 1) or (ambiguous and i==2)) then
            return "Soup","easy",4
        end
        return "Dish"..i,"medium",8
    end
    function GetTradeSkillTools() end
    function GetTradeSkillCooldown() return 0 end
    function GetTradeSkillNumReagents(i) return i==6 and 8 or (i==5 and 2 or 1) end
    function GetTradeSkillReagentInfo(i,j)
        if j==1 then return "Meat","icon",i==2 and 3 or 2,6 end
        return "Extra"..(i==5 and 9 or j),"icon",1,0
    end
    function GetTradeSkillReagentItemLink(i,j)
        if j>1 then return link(i==5 and 49 or 40+j,"Extra"..(i==5 and 9 or j)) end
        if id then return link(id,"Meat") end
    end
    function GetContainerNumSlots(bag) return bag==0 and 2 or 0 end
    function GetContainerItemLink(bag,slot) bags=bags+1; return link(22,"Meat") end
    function GetContainerItemInfo() return "Icon",3 end
    function IsShiftKeyDown() return shift end
    function DoTradeSkill() submits=submits+1 end
    local function pin(i,n,label)
        call(row(i),"OnClick","LeftButton")
        quantity:SetText(tostring(n));call(quantity,"OnTextChanged")
        call(labeled(label or "追踪配方"),"OnClick","LeftButton")
    end
    send(prof,"TRADE_SKILL_SHOW")
    local close=labeled("取消追踪")
    local box=close.parent
    do
        local toggle, cover = prof.filterButton, prof.filterMenu
        local check, update = labeled("追踪配方"), labeled("更新追踪")
        local mats, favorite, tracked = labeled("有材料"), labeled("已收藏"), labeled("已追踪")
        local reset = labeled("重置筛选")
        local function click(button) call(button,"OnClick","LeftButton") end
        local function shiftClick(button)
            shift=true
            click(button)
            shift=false
        end
        local function query(text)
            search:SetText(text)
            call(search,"OnTextChanged")
        end
        local function visible()
            local n=0
            for _,f in ipairs(frames) do
                if f.isRecipeRow and f:IsVisible() and not f.isHeader then n=n+1 end
            end
            return n
        end
        assert(check.kind=="CheckButton" and check.at=="TOPRIGHT" and check.edge=="TOPRIGHT")
        assert(check.y==-16 and check.x+(-check.hit[2])==-20 and not check.checked and check:IsVisible())
        assert(check.width==26 and check.height==26 and check.areaGlow.width==28-check.hit[2])
        assert(update.at=="BOTTOMRIGHT" and not update:IsShown())
        assert(row(2).height==20 and row(2).topOffset==-4)
        local prior=ToggleGameMenu
        click(toggle)
        assert(cover:IsShown() and mats:IsVisible() and tracked:IsVisible() and favorite:IsVisible())
        assert(mats.y-favorite.y==27 and favorite.y-tracked.y==27 and mats.parent==reset.parent)
        ToggleGameMenu()
        assert(not cover:IsShown() and ToggleGameMenu==prior)
        click(toggle)
        click(cover)
        assert(not cover:IsShown() and ToggleGameMenu==prior)
        quantity:SetText("3"); call(quantity,"OnTextChanged")
        ChatFrameEditBox:Show()
        ChatFrameEditBox:SetText("")
        shiftClick(row(2))
        assert(ChatFrameEditBox:GetText()==GetTradeSkillItemLink(2) and not box:IsShown())
        DFUI:SetTempDB("TradeSkill","shareMaterials",true)
        ChatFrameEditBox:SetText("")
        shiftClick(row(2))
        assert(ChatFrameEditBox:GetText()==GetTradeSkillItemLink(2)..": "..GetTradeSkillReagentItemLink(2,1).." x3")
        ChatFrameEditBox:SetText("")
        ChatFrameEditBox.GetMaxBytes=function() return 20 end
        shiftClick(row(2))
        assert(ChatFrameEditBox:GetText()=="Dish2: Meat x3")
        ChatFrameEditBox:SetText("existing draft")
        shiftClick(row(2))
        assert(ChatFrameEditBox:GetText()=="existing draft" and not box:IsShown())
        ChatFrameEditBox.GetMaxBytes=nil
        DFUI:SetTempDB("TradeSkill","shareMaterials",false)
        log("PASS: profession progress, linked and plain materials, preserved draft")
        ChatFrameEditBox:Hide()
        shiftClick(row(2))
        assert(row(1).selectedOverlay:IsShown() and quantity:GetText()=="3" and not check.checked)
        assert(box.entries[1].amount==1 and box.entries[1].name=="Dish2" and box.items[1].need==3)
        assert(box.buttons[1].icon.texture=="Icon2" and box.buttons[1].text.x==28)
        assert(box.title.content==DFUI.L("追踪配方") and box.heading.content==DFUI.L("材料合计").."（1）")
        assert(box.lines[1].icon.texture=="icon" and box.lines[1].icon.width==18)
        assert(box.buttons[1].down.dfDisabled and not box.buttons[1].up.dfDisabled)
        click(box.buttons[1].down)
        assert(box.entries[1].amount==1)
        call(box.buttons[1].remove,"OnEnter")
        assert(GameTooltip.content==DFUI.L("移除此配方"))
        call(box.buttons[1].remove,"OnLeave")
        call(close,"OnEnter")
        assert(GameTooltip.content==DFUI.L("取消全部配方追踪"))
        call(close,"OnLeave")
        assert(close.at=="RIGHT" and close.edge=="BOTTOMRIGHT" and close.y==20)
        click(check)
        assert(check.checked and update:IsVisible() and box.items[1].need==9)
        quantity:SetText("2"); call(quantity,"OnTextChanged")
        click(update)
        assert(check.checked and table.getn(box.entries)==2 and box.items[1].need==7)
        click(check)
        assert(not check.checked and not update:IsShown() and box.items[1].need==3)
        click(row(2))
        assert(check.checked and update:IsVisible())
        shiftClick(row(2))
        assert(not box:IsShown() and not check.checked and not update:IsShown())
        local before=row(1)
        call(before,"OnMouseDown","LeftButton")
        call(list,"OnMouseWheel",-1)
        shiftClick(before)
        assert(not box:IsShown())
        call(list,"OnMouseWheel",1)
        click(row(1))
        call(check,"OnMouseDown","LeftButton")
        click(row(2))
        check.checked=true
        click(check)
        assert(not check.checked and not box:IsShown())
        local oldNum=GetTradeSkillNumReagents
        function GetTradeSkillNumReagents(i) if i==3 then return 0 end return oldNum(i) end
        shiftClick(row(3))
        assert(not box:IsShown() and row(2).selectedOverlay:IsShown())
        GetTradeSkillNumReagents=oldNum
        profession="Alchemy"
        shiftClick(row(2))
        assert(not box:IsShown())
        profession="Cooking"
        send(prof,"TRADE_SKILL_UPDATE")
        moved=true
        send(prof,"TRADE_SKILL_UPDATE")
        assert(prof.pendingUpdate)
        shiftClick(row(1))
        assert(not box:IsShown() and not prof.pendingUpdate and row(1).recipeName=="Dish1")
        moved,ambiguous=false,true
        send(prof,"TRADE_SKILL_UPDATE")
        shiftClick(row(1))
        assert(not box:IsShown() and row(1).recipe.ambiguous)
        shiftClick(row(2))
        assert(not box:IsShown())
        ambiguous=false
        send(prof,"TRADE_SKILL_UPDATE"); tick(prof,.2)
        click(row(2))
        if not row(2).recipe.isFav then
            call(row(2),"OnClick","RightButton")
            call(prof.recipeMenu.favorite,"OnClick")
        end
        call(row(2),"OnClick","RightButton")
        assert(prof.recipeMenu.track:IsVisible())
        click(prof.recipeMenu.track)
        shiftClick(row(3))
        query("Dish")
        click(toggle)
        click(mats); click(tracked)
        assert(cover:IsShown() and visible()==2 and check.checked)
        click(favorite)
        assert(visible()==1 and row(2).selectedOverlay:IsShown() and toggle.label.content==DFUI.L("筛选").." (3)")
        click(reset)
        assert(search:GetText()=="Dish" and visible()==20 and not cover:IsShown())
        assert(not favorite.checked and not tracked.checked and not mats.checked)
        click(toggle); click(favorite); click(tracked); click(cover)
        call(row(2),"OnClick","RightButton")
        click(prof.recipeMenu.favorite)
        assert(visible()==0 and labeled("清除筛选"):IsVisible())
        click(labeled("清除筛选"))
        assert(search:GetText()=="" and not favorite.checked and not tracked.checked)
        click(toggle); click(tracked); click(cover)
        click(box.buttons[1].remove)
        assert(visible()==1 and row(3).selectedOverlay:IsShown() and check.checked)
        click(update)
        assert(table.getn(box.entries)==1 and box.entries[1].name=="Dish3")
        click(close)
        assert(visible()==0 and labeled("清除筛选"):IsVisible() and not check:IsVisible())
        click(toggle)
        send(prof,"TRADE_SKILL_CLOSE")
        assert(not cover:IsShown() and ToggleGameMenu==prior and submits==0)
        send(prof,"TRADE_SKILL_SHOW")
        assert(toggle.label.content==DFUI.L("筛选") and not tracked.checked and not check.checked)
        log("PASS: recipe checkbox, Shift tracking without selection, chat, quantities, stale clicks, live multi-filters, reset and Escape")
    end
    -- A single tracked craft with five requirements, as in the engineering screenshot.
    do
        local oldN,oldInfo,oldLink=GetTradeSkillNumReagents,GetTradeSkillReagentInfo,GetTradeSkillReagentItemLink
        local parts={"黑色魔纹之靴","秘银管","重皮","地精火箭燃油","不牢固的扳机"}
        local need={1,2,4,2,1}
        function GetTradeSkillNumReagents(i) return i==7 and 5 or oldN(i) end
        function GetTradeSkillReagentInfo(i,j)
            if i~=7 then return oldInfo(i,j) end
            local icon
            if j<5 then icon="part"..j end
            return parts[j],icon,need[j],0
        end
        function GetTradeSkillReagentItemLink(i,j)
            if i~=7 then return oldLink(i,j) end
            if j==1 then return "|cff1eff00"..link(71,parts[j]).."|r" end
            return link(70+j,parts[j])
        end
        pin(7,1)
        assert(box.title.content==DFUI.L("追踪配方") and box.heading.content==DFUI.L("材料合计").."（5）" and box.height==258)
        for j=1,5 do
            local line=box.lines[j]
            assert(line.content==parts[j] and line.count.content=="0/"..need[j] and line.status.content==DFUI.L("缺 ")..need[j])
            assert(line.icon:IsVisible() and line.border:IsVisible() and line.icon.y==-24*j)
            assert(line.count.width==box.lines[1].count.width and line.status.width==box.lines[1].status.width)
            if j<5 then assert(line.icon.texture=="part"..j) end
        end
        assert(string.find(box.lines[1].border.texture,"slot_green.tga",1,true))
        assert(string.find(box.lines[5].icon.texture,"INV_Misc_QuestionMark",1,true))
        assert(box.height+box.heading.parent.y-box.heading.parent.height==44)
        assert(not box.lines[6].icon:IsShown())
        local originalInfo,originalLink=GetTradeSkillReagentInfo,GetTradeSkillReagentItemLink
        local loadedID=76
        GetTradeSkillReagentInfo=function(i,j)
            if i==7 and j==5 then return parts[j],"cached"..loadedID,need[j],0 end
            return originalInfo(i,j)
        end
        GetTradeSkillReagentItemLink=function(i,j)
            if i==7 and j==5 then return "|cff0070dd"..link(loadedID,parts[j]).."|r" end
            return originalLink(i,j)
        end
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.25)
        local last=box.lines[5]
        assert(string.find(last.icon.texture,"INV_Misc_QuestionMark",1,true))
        loadedID=75
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.25)
        assert(last.icon.texture=="cached75" and string.find(last.border.texture,"slot_blue.tga",1,true))
        send(box,"BAG_UPDATE") tick(box,.2)
        assert(last.icon.texture=="cached75" and last.count.content=="0/1" and box.entries[1].amount==1)
        log("PASS: delayed tracked material icon and rarity, same-name wrong ID ignored")
        call(close,"OnClick")
        GetTradeSkillNumReagents,GetTradeSkillReagentInfo,GetTradeSkillReagentItemLink=oldN,oldInfo,oldLink
        log("PASS: tracker with five materials, snapshot icons, quality, missing texture and footer spacing")
    end
    do
        local info,stock,bagLink=GetTradeSkillReagentInfo,GetContainerItemInfo,GetContainerItemLink
        local have=5
        function GetContainerItemInfo(_,slot) return "Icon",slot==1 and have-2 or 2 end
        function GetTradeSkillReagentInfo(i) return "Meat","icon",i==1 and 3 or 4,have end
        pin(1,1)
        call(close,"OnMouseDown","LeftButton")
        pin(2,1)
        call(close,"OnClick","LeftButton")
        local summary=assert(prof.materialSummary)
        assert(box.items[1].need==7 and box.items[1].have==5 and box.lines[1].status.content==DFUI.L("缺 ").."2")
        assert(string.find(summary.text:GetText(),"3 + 4 = 7",1,true))
        call(summary,"OnEnter")
        assert(GameTooltip:IsOwned(summary))
        call(summary,"OnLeave")
        local reagent=find(function(f) return f.kind=="Button" and f.reagentIndex==1 and f:IsVisible() end)
        local oldLine,detail=GameTooltip.AddLine
        function GameTooltip:AddLine(s)
            if string.find(s,"Soup",1,true) then detail=s end
        end
        call(reagent,"OnEnter")
        assert(detail and string.find(detail,"Dish2",1,true) and string.find(detail,"5 / 7",1,true))
        have=7
        send(box,"BAG_UPDATE") tick(box,.1)
        assert(string.find(detail,"7 / 7",1,true))
        call(reagent,"OnLeave")
        GameTooltip.AddLine=oldLine
        assert(box.lines[1].status.content==DFUI.L("足够") and string.find(summary.text:GetText(),DFUI.L("足够"),1,true))
        call(box.buttons[2].remove,"OnClick")
        assert(box.items[1].need==3 and box.items[1].have==7 and not summary:IsShown())
        have=5
        pin(2,1)
        call(box.buttons[1].up,"OnClick")
        assert(box.items[1].need==10 and box.items[1].have==5 and box.lines[1].status.content==DFUI.L("缺 ").."5")
        assert(string.find(summary.text:GetText(),"3×2 + 4 = 10",1,true))
        call(close,"OnClick")
        id=nil
        function GetContainerItemLink(_,slot) return link(21+slot,"Meat") end
        pin(1,1)
        assert(box.items[1].unknown and box.lines[1].count.content=="?/3")
        id=22
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.2)
        assert(box.items[1].id=="22" and box.items[1].have==3 and not box.items[1].unknown)
        function GetTradeSkillReagentInfo() return "Meat","icon",3,nil end
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.2)
        assert(create.disabled and box.items[1].have==3)
        call(create,"OnClick")
        assert(submits==0)
        call(close,"OnClick")
        GetTradeSkillReagentInfo,GetContainerItemInfo,GetContainerItemLink=info,stock,bagLink
        local desc=GetTradeSkillDescription
        function GetTradeSkillDescription() return string.rep("Long effect ",50) end
        pin(6,1)
        assert(summary:IsVisible() and summary.at=="LEFT" and summary.edge=="RIGHT" and summary.width==362)
        call(close,"OnClick")
        assert(not summary:IsShown())
        GetTradeSkillDescription=desc
        log("PASS: shared demand 3+4, bag 5/7, remove, double, late ID and stale clear")
    end
    pin(1,2)
    pin(2,1)
    assert(table.getn(box.entries)==2 and table.getn(box.items)==1)
    assert(box.items[1].need==7 and box.items[1].have==6 and box.lines[1].count.content=="6/7" and box.lines[1].status.content==DFUI.L("缺 ").."1")
    do
        local summary=assert(prof.materialSummary,"missing whole-list material summary")
        local old=GetContainerItemInfo
        local function have(n)
            GetContainerItemInfo=function(_,slot) return "Icon",slot==1 and n-2 or 2 end
            send(box,"BAG_UPDATE") tick(box,.1)
        end
        have(5)
        assert(summary:IsVisible() and string.find(summary.text:GetText(),DFUI.L("缺 ").."2",1,true))
        assert(box.lines[1].count.content=="5/7" and box.items[1].need==7)
        have(7)
        assert(string.find(summary.text:GetText(),DFUI.L("足够"),1,true))
        GetContainerItemInfo=function() return "Icon",nil end
        send(box,"BAG_UPDATE") tick(box,.1)
        assert(box.lines[1].count.content=="?/7" and string.find(summary.text:GetText(),DFUI.L("库存待确认"),1,true))
        assert(box.lines[1].content~="" and box.lines[1].content~="…")
        GetContainerItemInfo=old
        send(box,"BAG_UPDATE") tick(box,.1)
        assert(box.items[1].have==6 and submits==0)
    end
    do
        local item,line,row=box.items[1],box.lines[1],box.buttons[1]
        assert(box.width==350 and box.title.fontSize==DFUI.Typography.style.windowTitle.size and box.status.fontSize==DFUI.Typography.style.note.size)
        assert(line.fontSize==DFUI.Typography.style.rowMain.size and line.count.fontSize==DFUI.Typography.style.rowSub.size and line.status.fontSize==DFUI.Typography.style.rowSub.size)
        assert(line.count.at=="RIGHT" and line.count.to==line.status and line.count.edge=="LEFT")
        assert(box.title.content==DFUI.L("追踪配方").."（2）" and box.heading.content==DFUI.L("材料合计").."（1）")
        assert(row.count.at=="CENTER" and row.count.to==row.count.parent and row.count.parent.bg.fillAlpha==.85)
        assert(row.up.x-row.down.width-row.down.x==42 and row.remove.x+row.remove.width==row.width)
        assert(not row.down.dfDisabled and not row.up.dfDisabled)
        row.entry.amount=9999
        box:Render()
        assert(row.up.dfDisabled and not row.down.dfDisabled)
        call(row.up,"OnClick")
        assert(row.entry.amount==9999)
        row.entry.amount=2
        box:Render()
        local name,need,amount=item.name,item.need,row.entry.amount
        item.name,item.need,row.entry.amount=string.rep("材料",20),1200,1200
        box:Render()
        assert(row.count.content=="1200" and row.count.fontSize==10)
        assert(line.content~=item.name and line.count.content=="6/1200" and line.status.content==DFUI.L("缺 ").."1194")
        assert(line.content~="" and line.content~="…")
        assert(line.status.width>=60 and line.status.r>line.status.g and line.nameHit:IsVisible())
        call(line.nameHit,"OnEnter")
        assert(GameTooltip:IsOwned(line.nameHit) and GameTooltip.content==item.name)
        item.name=string.rep("新材料",18)
        call(line.nameHit,"OnMouseWheel",-1)
        assert(GameTooltip.content==item.name and line.nameHit:GetScript("OnDragStart")==box:GetScript("OnDragStart"))
        item.name,item.need,row.entry.amount=name,6,amount
        box:Render()
        assert(not line.nameHit:IsShown() and not GameTooltip:IsShown() and row.count.fontSize==DFUI.Typography.style.value.size)
        assert(line.status.content==DFUI.L("足够") and line.status.g>line.status.r and line.statusBg:IsShown())
        item.need=need
        box:Render()
        local old,lines=GameTooltip.AddLine,{}
        function GameTooltip:AddLine(s) table.insert(lines,s) end
        call(row.title,"OnEnter")
        assert(GameTooltip.content==row.entry.name and lines[1]==row.entry.profession and lines[2]==DFUI.L("点击定位配方"))
        call(row.title,"OnLeave")
        GameTooltip.AddLine=old
        log("PASS: tracker columns, four-digit fit, full names, recipe tooltip and stock transitions")
    end
    bags=0
    for i=1,5 do send(box,"BAG_UPDATE") end
    tick(box,0.1)
    assert(bags==2)
    local one,two=box.buttons[1],box.buttons[2]
    shift=true
    call(two.up,"OnClick")
    assert(box.items[1].need==37 and box.entries[1].amount==2 and bags==2)
    shift=false
    pin(2,2,"更新追踪")
    assert(table.getn(box.entries)==2 and box.items[1].need==10)
    id=23
    pin(3,1)
    assert(table.getn(box.items)==2 and box.items[2].have==0)
    id=nil
    pin(4,1)
    assert(box.lines[1].status.width==box.lines[3].status.width and box.lines[3].status.width>=58)
    assert(box.help:IsVisible() and box.help.body==DFUI.L("点击名称定位配方。加减按钮每次调整 1 次，按住 Shift 调整 10 次。叉号只移除该配方，取消追踪会清空全部。"))
    assert(string.find(box.status.content,DFUI.L("待确认").." 1",1,true))
    local stock=DFUI.L("库存待确认")
    if DFUI.MeasureWidth(stock,box.lines[3].status)+8+box.lines[3].count.width>210 then stock=DFUI.L("待确认") end
    assert(box.items[3].unknown and box.lines[3].status.content==stock and box.lines[3].count.content=="?/"..box.items[3].need)
    assert(box.lines[3].content~="" and box.lines[3].content~="…")
    call(box.buttons[3].remove,"OnClick")
    assert(table.getn(box.items)==1 and box.items[1].need==12)
    assert(box.lines[3].status.content=="" and not box.lines[3].statusBg:IsShown())
    assert(not box.lines[3].icon:IsShown() and not box.lines[3].border:IsShown())
    call(box.buttons[3].remove,"OnClick")
    call(two.remove,"OnClick")
    assert(box.items[1].need==4)
    id=22
    moved=true
    search:SetText("Dish4");call(search,"OnTextChanged")
    call(one.title,"OnClick")
    assert(not opened and search:GetText()=="" and row(27).selectedOverlay:IsShown())
    assert(prof.returnButton:IsVisible())
    call(prof.filterButton,"OnClick")
    ToggleGameMenu()
    assert(not prof.filterMenu:IsShown() and prof.returnButton:IsVisible() and search:GetText()=="")
    do
        local stop,cancel=SpellStopCasting,SpellStopTargeting
        function SpellStopCasting() return true end
        function SpellStopTargeting() error("must cancel the cast first") end
        ToggleGameMenu()
        function SpellStopCasting() return false end
        function SpellStopTargeting() return true end
        ToggleGameMenu()
        assert(prof.returnButton:IsVisible() and row(27).selectedOverlay:IsShown())
        SpellStopCasting,SpellStopTargeting=stop,cancel
    end
    ToggleGameMenu()
    assert(prof:IsShown() and search:GetText()=="Dish4" and row(4).selectedOverlay:IsShown())
    assert(not prof.returnButton:IsShown() and submits==0)
    do
        local read,expand,collapse=GetTradeSkillInfo,ExpandTradeSkillSubClass,CollapseTradeSkillSubClass
        local expanded=true
        function GetTradeSkillInfo(i)
            if i==1 then return "Lunch","header",0,expanded end
            return read(i)
        end
        function ExpandTradeSkillSubClass(i) assert(i==1); expanded=true end
        function CollapseTradeSkillSubClass(i) assert(i==1); expanded=false end
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.2)
        call(prof.filterButton,"OnClick")
        call(labeled("有材料"),"OnClick")
        call(prof.filterMenu,"OnClick")
        call(one.title,"OnClick")
        expanded=false
        call(one.title,"OnClick")
        call(prof.returnButton,"OnClick")
        assert(expanded and search:GetText()=="Dish4" and row(4).selectedOverlay:IsShown())
        assert(labeled("有材料").checked and not prof.returnButton:IsShown())
        call(labeled("重置筛选"),"OnClick")
        GetTradeSkillInfo,ExpandTradeSkillSubClass,CollapseTradeSkillSubClass=read,expand,collapse
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.2)
        search:SetText("") call(search,"OnTextChanged")
        call(list,"OnMouseWheel",-1)
        call(row(9),"OnClick","LeftButton")
        local oldTop=row(4)
        call(one.title,"OnClick")
        function GetTradeSkillInfo(i)
            if i==9 then return "Replaced","easy",1 end
            if i==4 then return read(5) end
            if i==5 then return read(4) end
            return read(i)
        end
        call(prof.returnButton,"OnClick")
        assert(create.disabled and not row(9).selectedOverlay:IsShown() and row(5)==oldTop)
        GetTradeSkillInfo=read
        send(prof,"TRADE_SKILL_UPDATE") tick(prof,.2)
        assert(create.disabled and submits==0)
        log("PASS: chained jumps preserve filters, expansion and scroll keys, removed source cannot craft")
    end
    call(one.title,"OnClick")
    assert(search:GetText()=="" and row(27).selectedOverlay:IsShown())
    send(prof,"TRADE_SKILL_CLOSE")
    assert(not prof.returnButton:IsShown())
    profession="Alchemy"
    send(prof,"TRADE_SKILL_SHOW")
    pin(1,1)
    call(one.title,"OnClick")
    assert(opened=="Cooking" and row(1).selectedOverlay:IsShown())
    send(prof,"TRADE_SKILL_CLOSE")
    profession=nil
    send(prof,"TRADE_SKILL_SHOW")
    profession="Cooking"
    send(prof,"TRADE_SKILL_UPDATE");tick(prof,0.2)
    assert(row(27).selectedOverlay:IsShown() and not box.message)
    assert(prof.returnButton:IsVisible())
    call(prof.returnButton,"OnClick")
    assert(opened=="Alchemy")
    send(prof,"TRADE_SKILL_CLOSE")
    profession="Alchemy"
    send(prof,"TRADE_SKILL_SHOW")
    assert(row(1).selectedOverlay:IsShown() and not prof.returnButton:IsShown() and not box.message)
    call(one.title,"OnClick")
    assert(opened=="Cooking")
    prof:Hide()
    profession="Cooking"
    send(prof,"TRADE_SKILL_SHOW")
    assert(row(1).selectedOverlay:IsShown() and not prof.returnButton:IsShown() and not box.message)
    send(prof,"TRADE_SKILL_CLOSE")
    call(one.title,"OnClick")
    send(prof,"TRADE_SKILL_SHOW")
    assert(row(27).selectedOverlay:IsShown() and prof.returnButton:IsVisible())
    call(prof.returnButton,"OnClick")
    assert(not prof:IsShown() and box:IsShown() and not box.message and submits==0)
    send(prof,"TRADE_SKILL_SHOW")
    log("PASS: Escape menu precedence, cross-profession return, explicit hide and detached tracker")
    call(two.title,"OnClick")
    assert(opened=="Alchemy")
    send(prof,"TRADE_SKILL_SHOW")
    assert(string.find(box.message,DFUI.L("无法打开对应专业，请重新点击配方"),1,true))
    ambiguous=true
    call(one.title,"OnClick")
    assert(string.find(box.message,DFUI.L("无法确定对应配方，请展开分类后重新选择"),1,true))
    ambiguous,missing=false,true
    call(one.title,"OnClick")
    assert(string.find(box.message,DFUI.L("无法确定对应配方，请展开分类后重新选择"),1,true))
    missing=false
    send(prof,"TRADE_SKILL_CLOSE")
    call(one.title,"OnClick")
    now=now+4
    send(prof,"TRADE_SKILL_SHOW")
    assert(row(1).selectedOverlay:IsShown() and not box.buttons[1].entry.index)
    for i=3,6 do pin(i,1) end
    assert(box.first==2 and table.getn(box.items)==9)
    call(one.title,"OnEnter")
    assert(GameTooltip.content=="Dish3")
    call(one.remove,"OnMouseDown","LeftButton")
    call(box,"OnMouseWheel",1)
    assert(GameTooltip.content=="Dish1")
    call(one.title,"OnLeave")
    call(one.remove,"OnClick","LeftButton")
    assert(box.first==1 and table.getn(box.entries)==6)
    assert(box.title.content==DFUI.L("追踪配方").."  2-5/6" and box.heading.content==DFUI.L("材料合计").."  1-8/9")
    call(find(function(x) return x.parent==box.body and x:GetScript("OnMouseWheel") end),"OnMouseWheel",-1)
    assert(box.heading.content==DFUI.L("材料合计").."  2-9/9" and string.find(box.status.content,DFUI.L("滚轮翻页"),1,true))
    assert(box.offset==1 and box.lines[8].content=="Extra8")
    call(close,"OnClick")
    assert(not box:IsShown() and not box.items and not box.entries[1] and submits==0)
    send(prof,"TRADE_SKILL_CLOSE")
    log("PASS: merged stock, missing links, independent amounts, wheel reuse and safe deferred profession reveal")
    local swapped=false
    function GetCraftName() return "Enchanting" end
    function GetNumCrafts() return 2 end
    function GetCraftInfo(i) return "Enchant","Rank "..(swapped and 3-i or i),"easy",0 end
    function GetCraftNumReagents() return 1 end
    function GetCraftReagentInfo(i,j) return "Dust","Icon",1,0 end
    function GetCraftReagentItemLink() return link(50,"Dust") end
    function DoCraft() submits=submits+1 end
    send(prof,"CRAFT_SHOW")
    call(labeled("追踪配方"),"OnClick")
    shift=true
    call(row(2),"OnClick","LeftButton")
    shift=false
    assert(row(1).selectedOverlay:IsShown() and labeled("追踪配方").checked)
    call(prof.filterButton,"OnClick")
    assert(not labeled("有材料"):IsShown() and labeled("已追踪"):IsVisible())
    call(prof.filterMenu,"OnClick")
    assert(table.getn(box.entries)==2 and box.entries[1].key~=box.entries[2].key and box.items[1].need==2)
    swapped=true
    call(one.title,"OnClick")
    assert(row(2).selectedOverlay:IsShown() and submits==0)
    call(two.remove,"OnClick")
    call(one.remove,"OnClick")
    assert(not box:IsShown() and not box.items)
    send(prof,"CRAFT_CLOSE")
    log("PASS: tracked Craft ranks remain distinct after list reorder and individual removal")
end

do
    local reversed, count, petCount = false, 26, 14
    function GetNumSpellTabs() return 3 end
    function GetSpellTabInfo(i)
        if i==3 then return "Mounts","tex",60,14 end
        if i==(reversed and 2 or 1) then return "Arcane","tex",0,count end
        return "Frost","tex",30,26
    end
    function HasPetSpells() return petCount end
    function GetSpellName(i,b)
        if b=="pet" then return "Pet"..i end
        if i==2 then return "Greater Rune" end
        if i==33 then return "Rune" end
        return "Ability"..i
    end
    function IsSpellPassive() return false end
    function HasAction() return false end
    function DFUI:GetSpellbookUnlearned() return {nextRank={},byTab={}} end
    local scanner={NumLines=function() return 2 end}
    function scanner:SetSpell(i) self.i=i end
    function scanner:GetLine() if self.i==1 then return "Rune effect" end end
    function DFUI_Libs.libtipscan:GetScanner() return scanner end
    function ShowUIPanel(frame)
        assert(frame==SpellBookFrame)
        frame:Show(); call(frame,"OnShow"); call(sb,"OnShow")
    end
    function HideUIPanel(frame) assert(frame==SpellBookFrame); frame:Hide() end
    SpellBookFrame:Hide()
    local grids, micro = 0, 0
    function MultiActionBar_ShowAllGrids() assert(grids==0); grids=1 end
    function MultiActionBar_HideAllGrids() assert(grids==1); grids=0 end
    function UpdateMicroButtons()
        assert(SpellBookFrame:IsShown()==sb:IsShown())
        micro=micro+1
    end
    spellsChanged()
    ToggleSpellBook("spell")
    assert(grids==1 and micro==1)
    assert(sb:IsShown() and first.spellIndex==1)
    assert(first.x==88 and first.y==-59 and sb.spellButtons[6].y==-379 and sb.spellButtons[7].x==304)
    assert(sb.sideByIndex[1].to==sb and sb.sideByIndex[1].y==-36 and sb.sideByIndex[1].checked)
    assert(sb.sideByIndex[2].y==-17 and sb.selectedTab==sb.bookTab)
    assert(first.x==sb.spellButtons[6].x and first.y==sb.spellButtons[7].y)
    assert(first.x+49+first.textBg1.width < sb.spellButtons[7].x)
    call(sb,"OnMouseWheel",-1)
    call(sb.sideByIndex[2],"OnClick")
    call(sb,"OnMouseWheel",-1)
    call(sb,"OnMouseWheel",-1)
    call(sb.sideByIndex[1],"OnClick")
    assert(first.spellIndex==13)
    if not sb.includeDescription then call(sb.descCheck,"OnClick") end
    if sb.currentPage==1 then call(sb,"OnMouseWheel",-1) end
    call(sb.missingCheckbox,"OnClick")
    ToggleSpellBook("spell")
    assert(grids==0 and micro==2)
    ToggleSpellBook("spell")
    assert(grids==1 and micro==3)
    assert(sb.unplaced)
    call(sb.missingCheckbox,"OnClick")
    assert(first.spellIndex==13 and not sb.unplaced)
    sb.searchBox:SetText("rune");call(sb.searchBox,"OnTextChanged")
    assert(first.spellIndex==33 and sb.spellButtons[2].spellIndex==2)
    for i=1,12 do if sb.descriptionWorker:IsShown() then tick(sb.descriptionWorker,0.01) end end
    assert(first.spellIndex==33 and sb.spellButtons[2].spellIndex==2 and sb.spellButtons[3].spellIndex==1)
    call(sb.sideByIndex[1],"OnMouseDown","LeftButton")
    reversed=true; spellsChanged()
    call(sb.searchBox,"OnEscapePressed")
    call(sb.sideByIndex[1],"OnClick")
    assert(first.spellIndex==13 and sb.selectedTabIndex==2)
    call(sb.sideByIndex[1],"OnClick")
    assert(first.spellIndex==55 and sb.currentPage==3)
    call(sb.rightTabs[1],"OnClick")
    call(sb,"OnMouseWheel",-1)
    ToggleSpellBook("pet")
    assert(sb:IsShown() and not sb.selectedRightTab and first.spellName=="Pet1" and SpellBookFrame.bookType=="pet")
    call(sb,"OnMouseWheel",-1)
    ToggleSpellBook("spell")
    assert(sb.selectedRightTab and first.spellIndex==73 and SpellBookFrame.bookType=="spell")
    ToggleSpellBook("pet")
    assert(first.spellName=="Pet13")
    ToggleSpellBook("pet")
    assert(not sb:IsShown())
    petCount=0
    send(sb,"UNIT_PET","player")
    assert(sb.bookType=="spell" and SpellBookFrame.bookType=="spell","hidden book retained the dismissed pet")
    petCount=20
    ToggleSpellBook("pet")
    ToggleSpellBook("pet")
    ToggleSpellBook("spell")
    assert(sb:IsShown() and first.spellIndex==73)
    petCount=0
    ToggleSpellBook("pet")
    assert(sb:IsShown() and first.spellIndex==73)
    count=4
    spellsChanged()
    call(sb.sideByIndex[2],"OnClick")
    assert(first.spellIndex==1 and sb.currentPage==1)
    local mount,companion,toy=unpack(sb.rightTabs)
    assert(mount:IsShown() and not companion:IsShown() and not toy:IsShown())
    assert(mount.to==sb.sideByIndex[2] and mount.edge=="BOTTOMLEFT" and mount.x==0 and mount.y==-45)
    assert(mount:GetWidth()==32 and mount:GetHeight()==32 and mount.normalIcon=="tex")
    local extras={{"玩具",nil,60,1},{"ZMounts","horse",61,1},{"小夥伴","cat",62,1}}
    function GetNumSpellTabs() return 4 end
    function GetSpellTabInfo(i)
        if i==1 then return "Arcane","tex",0,4 end
        local row=extras[i-1]
        return row[1],row[2],row[3],row[4]
    end
    spellsChanged()
    assert(table.getn(sb.Tabs)==3 and sb.Tabs[2]==sb.professionTab and sb.Tabs[3]==sb.petTab)
    assert(mount.normalIcon=="horse" and mount.tooltip=="Mounts")
    assert(companion.normalIcon=="cat" and companion.to==mount and companion.edge=="BOTTOMLEFT" and companion.y==-17)
    assert(toy.normalIcon=="Interface\\Icons\\INV_Misc_Gift_01" and toy.to==companion and toy.y==-17)
    call(companion,"OnEnter")
    assert(GameTooltip:IsOwned(companion) and GameTooltip:GetText()=="小夥伴")
    call(companion,"OnLeave")
    assert(not GameTooltip:IsShown())
    call(companion,"OnClick")
    assert(first.spellIndex==63 and companion.checked and not mount.checked)
    call(toy,"OnClick")
    assert(first.spellIndex==61 and toy.checked and not companion.checked)
    call(companion,"OnEnter")
    extras[3][4]=0
    extras[1][2]="bear"
    spellsChanged()
    assert(not companion:IsShown() and not GameTooltip:IsShown())
    assert(toy.to==mount and toy.normalIcon=="bear" and toy.checked and sb.selectedRightTab==toy)
    extras[2][4]=0
    spellsChanged()
    assert(toy.to==sb.sideByIndex[1] and toy.y==-45)
    call(sb.sideByIndex[1],"OnClick")
    assert(first.spellIndex==1 and not toy.checked and sb.selectedRightTab==sb.sideByIndex[1])
    log("PASS: Dragonflight spellbook icon tabs, compact anchors, tooltip, fallback and selection")
    ToggleSpellBook("spell")
    assert(not sb:IsShown())
    log("PASS: DF column order, tab page memory, reorder, player/pet toggles and exact/name/description priorities")
end

do
    for name,size in pairs({filter_up={128,32},filter_down={128,32},filter_highlight={128,32},
            filter_expand={16,16},filter_reset={64,64}}) do
        local f=assert(io.open("media/tex/panels/spellbook_"..name..".tga","rb"))
        local header=f:read(18)
        assert(string.byte(header,3)==2 and string.byte(header,17)==32)
        assert(string.byte(header,13)==size[1] and string.byte(header,15)==size[2])
        assert(string.len(f:read("*a"))==size[1]*size[2]*4)
        f:close()
    end
    log("PASS: Dragonflight silver filter button, arrow and reset texture headers and pixel sizes")
end

do
    local subtext = "Racial Passive"
    local oldEscape, esc = ToggleGameMenu, 0
    local function previous() esc=esc+1 end
    ToggleGameMenu=previous
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "Filter test","tex",0,4 end
    function GetSpellName(i,b)
        if b=="pet" then return "Pet"..i end
        if i==1 then return "Aura",subtext end
        if i==2 or i==3 then return "Ice","Rank "..(i-1) end
        return "Heal"
    end
    function IsSpellPassive(i,b) return b=="spell" and i==1 end
    function HasPetSpells() return 1 end
    local cover,button,reset=sb.filterMenu,sb.filterButton,sb.filterReset
    assert(button.width==90 and button.height==20 and button.label.content==DFUI.L("筛选"))
    assert(button.arrow.width==10 and button.arrow.height==12 and not button.gear and not button.badge)
    assert(reset.width==23 and reset.height==23 and reset.parent==button)
    assert(reset.at=="LEFT" and reset.to==button and reset.edge=="RIGHT" and reset.x==4 and reset.y==0)
    assert(button.x==(reset:IsShown() and -57 or -30) and button.y==-1 and math.abs(button.label.fontSize-DFUI.Typography.style.value.size/.9)<.01 and button.label.blackShadow)
    function reset:SetParent(parent) self.parent=parent end
    local cap=find(function(f) return f.parent==button and f.layer=="BACKGROUND" and f.x==0 and f.y==0 end)
    assert(cap.width==12 and cap.height==6 and string.find(cap.texture,"filter_up.tga",1,true))
    local passive,ranks=labeled("显示被动技能"),labeled("显示法术等级")
    local desc,missing=sb.descCheck,sb.missingCheckbox
    local menu=passive.parent
    assert(menu.parent==cover and ranks.parent==menu and desc.parent==menu and missing.parent==menu)
    do
        local mats=labeled("有材料")
        assert(mats.hit[2]==-122 and mats.hit[3]==-3 and mats.hit[4]==-3 and math.abs(mats.label.fontSize-DFUI.Typography.style.check.size/.85)<.01)
        assert(mats.areaGlow.width==148 and mats.areaGlow.height==26)
        for _,cb in ipairs({mats,passive}) do
            assert(cb.label.fontFlags=="" and cb.label.blackShadow and cb.label.sy==-1)
            cb:Disable()
            assert(cb.disabled and cb.label.r==.5 and cb.areaGlow.opacity==0)
            cb:Enable()
            assert(not cb.disabled and cb.label.r>.9 and cb.areaGlow.opacity==.38)
        end
    end
    for _,cb in ipairs({passive,ranks,desc,missing}) do
        assert(cb.areaGlow.width==192 and cb.areaGlow.height==26 and math.abs(cb.label.fontSize-DFUI.Typography.style.check.size/.9)<.01)
        function cb:SetChecked(value) self.checked=value end
    end
    spellsChanged()
    ToggleSpellBook("spell")
    assert(not cover:IsShown() and not passive:IsVisible() and button:IsVisible())
    call(button,"OnEnter")
    assert(GameTooltip:IsOwned(button))
    call(button,"OnMouseDown")
    assert(button.label.y==-2 and button.arrow.y==-1 and string.find(cap.texture,"filter_down.tga",1,true))
    call(button,"OnMouseUp")
    call(button,"OnClick")
    assert(button.arrow.y==0 and string.find(cap.texture,"filter_up.tga",1,true) and not GameTooltip:IsOwned(button))
    assert(cover:IsVisible() and missing:IsVisible() and desc.label.content==DFUI.L("同时搜索技能说明"))
    do
        local old,lines=GameTooltip.AddLine,{}
        function GameTooltip:AddLine(s) table.insert(lines,s) end
        call(missing,"OnEnter")
        assert(GameTooltip:IsOwned(missing) and lines[2]==DFUI.L("检查主动作条所有分页、姿态栏和附加动作条。") and lines[3]==DFUI.L("已放入的技能即使未设置快捷键也会排除。不检查宏内的技能。"))
        GameTooltip:SetOwner(button)
        call(missing,"OnHide")
        assert(GameTooltip:IsOwned(button))
        call(button,"OnLeave")
        assert(not GameTooltip:IsShown())
        GameTooltip.AddLine=old
        log("PASS: separate reset hit bounds, panel checkbox states and owned filter tips")
    end
    call(reset,"OnClick")
    assert(sb.learnedCount==3 and passive.checked and not ranks.checked and not desc.checked and not missing.checked)
    assert(not reset:IsShown() and menu.height==175)
    assert(first.spellIndex==1 and first.border.width==70 and first.border.layer=="ARTWORK")
    do
        local title=DFUI.L("被动").." · "..DFUI.L("种族技能")
        if DFUI.MeasureWidth(title,first.passive)>146 then title=DFUI.L("被动").."/"..DFUI.L("种族技能") end
        assert(first.textBg2.opacity==1 and first.highlight.opacity==.26 and not first.racial:IsShown())
        assert(first.passive.content==DFUI.TruncateToWidth(title,146,first.passive) and DFUI.MeasureWidth(first.passive.content,first.passive)<=146)
    end
    local learnedIcon=first.icon
    subtext="等级 2"
    spellsChanged()
    assert(first.passive.content==DFUI.TruncateToWidth(DFUI.L("被动").." · 等级2",146,first.passive) and not first.rank:IsShown())
    subtext="被动 · 等级 2"
    spellsChanged()
    assert(first.passive.content=="被动 · 等级2" and first.spellRank==subtext)
    subtext=string.rep("寒冰",14)
    spellsChanged()
    assert(string.find(first.passive.content,DFUI.L("被动").." · 寒冰",1,true) and string.find(first.passive.content,"…",1,true))
    assert(DFUI.MeasureWidth(first.passive.content,first.passive)<=146)
    for _,value in ipairs({"Passive","被动技能","被动"}) do
        subtext=value
        spellsChanged()
        assert(first.passive.content==DFUI.L("被动"))
    end
    subtext=nil
    spellsChanged()
    assert(first.passive.content==DFUI.L("被动"))
    call(passive,"OnClick")
    assert(sb.learnedCount==2 and not DFUI:GetTempDB("SpellBook","showPassive"))
    do
        local empty=find(function(w) return w.parent==sb.pageText.parent and w.heading and w.detail end)
        sb:UpdateSearchControls(0)
        assert(empty:IsShown() and string.find(empty.detail.content,DFUI.L("打开“筛选”，勾选“显示被动技能”。"),1,true))
        sb:UpdateSearchControls(sb.learnedCount)
        assert(not empty:IsShown() and sb.pageText:IsShown())
    end
    assert(first.icon==learnedIcon and first.border.width==70 and first.highlight.opacity==.65)
    assert(not first.passive:IsShown() and first.highlight.texture=="Interface\\Buttons\\ButtonHilight-Square")
    log("PASS: shared gold spell frames, passive input guard, explicit passive subtitles and hover recovery")
    call(ranks,"OnClick")
    assert(sb.learnedCount==3 and DFUI:GetTempDB("SpellBook","showRanks"))
    call(missing,"OnClick")
    do
        local empty=find(function(w) return w.parent==sb.pageText.parent and w.heading and w.detail end)
        sb:UpdateSearchControls(0)
        assert(string.find(empty.detail.content,DFUI.L("打开“筛选”，取消“未放入动作条”。"),1,true))
        sb.searchBox:SetText("zzzz")
        call(sb.searchBox,"OnTextChanged")
        assert(empty:IsShown() and empty.heading.content==DFUI.L("没有匹配的技能") and string.find(empty.detail.content,DFUI.L("点搜索框内的 × 清空关键词，保留筛选。"),1,true))
        call(sb.searchBox,"OnEscapePressed")
        assert(sb.query=="" and sb.unplaced and not passive.checked)
        sb:UpdateSearchControls(0)
        assert(string.find(empty.detail.content,DFUI.L("打开“筛选”，取消“未放入动作条”。"),1,true))
    end
    call(desc,"OnClick")
    assert(cover:IsShown() and missing.checked and desc.checked and reset:IsShown())
    assert(not passive.checked and ranks.checked and sb.unplaced and sb.includeDescription)
    assert(reset:IsVisible() and reset.parent==cover)
    ToggleGameMenu()
    assert(reset:IsVisible() and reset.parent==button)
    call(button,"OnEnter")
    assert(GameTooltip:IsOwned(button))
    call(button,"OnLeave")
    assert(not GameTooltip:IsOwned(button))
    assert(not cover:IsShown() and sb:IsShown() and ToggleGameMenu==previous and esc==0)
    call(button,"OnClick")
    call(cover,"OnClick","RightButton")
    assert(not cover:IsShown() and sb.unplaced and ToggleGameMenu==previous)
    ToggleSpellBook("pet")
    call(button,"OnClick")
    assert(menu.height==149 and not missing:IsShown() and desc:IsVisible() and sb.learnedCount==1)
    do
        local empty=find(function(w) return w.parent==sb.pageText.parent and w.heading and w.detail end)
        sb:UpdateSearchControls(0)
        assert(not string.find(empty.detail.content,DFUI.L("打开“筛选”，取消“未放入动作条”。"),1,true))
        sb.searchBox:SetText("zzzz")
        call(sb.searchBox,"OnTextChanged")
        for i=1,5 do if sb.descriptionWorker:IsShown() then tick(sb.descriptionWorker,.02) end end
        assert(empty:IsShown() and empty.heading.content==DFUI.L("没有匹配的宠物技能"))
        call(sb.searchBox,"OnEscapePressed")
        assert(sb.query=="" and not empty:IsShown() and sb.pageText:IsShown())
        log("PASS: spell notice priority, asynchronous matching, keyword clearing, filters and pet scope")
    end
    assert(reset:IsVisible())
    call(button,"OnClick")
    ToggleSpellBook("spell")
    call(button,"OnClick")
    assert(missing:IsVisible() and missing.checked and menu.height==175)
    sb.searchBox:SetText("Ice"); call(sb.searchBox,"OnTextChanged")
    assert(sb.descriptionWorker:IsShown())
    call(reset,"OnClick")
    assert(sb.query=="ice" and first.spellIndex==3 and sb.learnedCount==1)
    assert(not sb.descriptionWorker:IsShown() and not reset:IsShown())
    ToggleSpellBook("spell")
    assert(not cover:IsShown() and ToggleGameMenu==previous)
    ToggleGameMenu()
    assert(esc==1)
    ToggleGameMenu=oldEscape
    log("PASS: compact filters, multi-select, reset, search cancellation, pet layout and Escape ownership")
end

do
    local expanded,expands,submits,shift=false,0,0,false
    function GetTradeSkillLine() return "Cooking",50,75 end
    function GetCraftName() return "Enchanting" end
    function GetNumTradeSkills() return expanded and 4 or 3 end
    GetNumCrafts=GetNumTradeSkills
    function GetTradeSkillInfo(i)
        if i==1 then return "Dish","trivial",2 end
        if i==2 then return "Soup","easy",1 end
        if i==3 then return "Ingredients","header",0,expanded end
        return "Flour","optimal",5
    end
    function GetCraftInfo(i)
        local name,kind,qty,open=GetTradeSkillInfo(i)
        return name,"",kind,qty,open
    end
    function GetTradeSkillNumReagents() return 1 end
    function GetTradeSkillReagentInfo() return "Flour","icon",1,5 end
    function GetTradeSkillTools() end
    GetCraftNumReagents,GetCraftReagentInfo=GetTradeSkillNumReagents,GetTradeSkillReagentInfo
    function IsControlKeyDown() return false end
    function IsShiftKeyDown() return shift end
    function DoTradeSkill() submits=submits+1 end
    DoCraft=DoTradeSkill
    function ExpandTradeSkillSubClass(id) assert(id==0); expanded=true; expands=expands+1 end
    ExpandCraftSkillLine=ExpandTradeSkillSubClass
    ChatFrameEditBox:Hide()
    -- In Octo, programmatic EditBox:SetText also fires OnTextChanged.
    local original=search.SetText
    function search:SetText(value)
        if self:GetText()==value then return end
        original(self,value)
        call(self,"OnTextChanged")
    end
    for _,mode in ipairs({"TRADE_SKILL","CRAFT"}) do
        expanded,expands=false,0
        send(prof,mode.."_SHOW")
        local toggle=find(function(f) return f.parent==list and f.height==16 and f:GetScript("OnClick") end)
        assert(not row(1).skillIcon:IsShown() and row(2).skillIcon:IsShown()==(mode=="TRADE_SKILL"))
        assert(row(1).selectedOverlay.layer=="BORDER" and row(1).hoverOverlay.layer=="HIGHLIGHT")
        local sel,hover=row(1).selectedOverlay,row(1).hoverOverlay
        assert(hover.opacity==.5 and hover.uvRight==222/256 and not sel.blend)
        assert(string.find(sel.texture,"row-active.tga",1,true))
        assert(string.find(hover.texture,"row-hover.tga",1,true))
        local fold=row(3).collapseIcon
        assert(fold:IsShown() and fold.width==11 and fold.height==8 and fold.x==-10)
        assert(string.find(fold.texture,"expand.tga",1,true))
        assert(sel:IsShown() and not hover:IsShown() and row(2).hoverOverlay:IsShown())
        call(row(2),"OnClick","LeftButton")
        assert(not row(1).selectedOverlay:IsShown() and row(2).selectedOverlay:IsShown())
        assert(row(1).hoverOverlay:IsShown() and not row(2).hoverOverlay:IsShown())
        local mat=find(function(f) return f.kind=="Button" and f.reagentIndex==1 end)
        shift=true
        call(mat,"OnClick","LeftButton")
        shift=false
        assert(search:GetText()=="Flour" and search.clearButton:IsShown() and create.disabled)
        send(prof,mode.."_UPDATE"); tick(prof,0.2)
        local expand,reset,mats=labeled("展开全部"),labeled("清除筛选"),labeled("有材料")
        local notice=reset.to
        assert(expands==0 and toggle:IsShown() and reset:IsShown() and expand:IsShown())
        assert(notice:IsShown() and math.abs(notice.heading.fontSize-DFUI.Typography.style.groupTitle.size/.85)<.01 and math.abs(notice.detail.fontSize-DFUI.Typography.style.body.size/.85)<.01)
        assert(notice.detail.content==DFUI.L("展开全部分类，保留搜索词和筛选条件。") and reset.x-expand.x-expand.width==8)
        if mode=="TRADE_SKILL" then
            call(mats,"OnClick")
            call(expand,"OnClick","LeftButton")
        else
            call(expand,"OnMouseDown","LeftButton")
            call(toggle,"OnClick","LeftButton")
            call(expand,"OnMouseUp","LeftButton")
            call(expand,"OnClick","LeftButton")
        end
        assert(expands==1 and row(4).selectedOverlay:IsShown() and search:GetText()=="Flour")
        assert(string.find(row(3).collapseIcon.texture,"collapse.tga",1,true))
        assert(not notice:IsShown() and not expand:IsShown() and not reset:IsShown())
        search:SetText("missing")
        assert(notice:IsShown() and not expand:IsShown() and reset:IsShown() and reset.x==0)
        assert((string.find(notice.detail.content,DFUI.L("有材料"),1,true)~=nil)==(mode=="TRADE_SKILL"))
        call(expand,"OnClick","LeftButton")
        assert(expands==1 and search:GetText()=="missing" and submits==0)
        expanded=false
        send(prof,mode.."_UPDATE"); tick(prof,0.2)
        assert(expand:IsShown() and expands==1)
        call(expand,"OnClick","LeftButton")
        assert(expands==2 and not expand:IsShown() and reset:IsShown() and search:GetText()=="missing")
        call(reset,"OnClick","LeftButton")
        assert(search:GetText()=="" and not notice:IsShown() and not reset:IsShown())
        search:SetText("Flour")
        log("PASS: guarded expansion, disabled stale click, preserved filters and reset",mode)
        call(search.clearButton,"OnClick","LeftButton")
        assert(search:GetText()=="" and not search.clearButton:IsShown() and row(4).selectedOverlay:IsShown())
        search:SetText("missing")
        call(search,"OnEscapePressed")
        assert(search:GetText()=="" and not create.disabled and submits==0)
        send(prof,mode.."_CLOSE")
    end
    function GetNumCrafts() return 0 end
    function GetNumTradeSkills() return 0 end
    send(prof,"TRADE_SKILL_SHOW")
    assert(all:IsShown() and labeled("有材料"):IsShown() and create.disabled)
    send(prof,"CRAFT_SHOW")
    assert(not all:IsShown() and not labeled("有材料"):IsShown() and create.disabled)
    send(prof,"CRAFT_CLOSE")
    search.SetText=original
    log("PASS: blue hover, exclusive gold selection, grey skill indicator, Shift reagent search and explicit category recovery")
end

-- A bare FontString rejects SetText until a font is installed in the 1.12 client.
do
    local create=CreateFrame
    function CreateFrame(kind,name,parent)
        local f=create(kind,name,parent)
        function f:CreateFontString(id,layer,template)
            local fs=create("FontString",id,self)
            fs.font=template
            function fs:SetFont(path,size) self.font,self.fontSize=path,size end
            function fs:GetFont() return self.font,self.fontSize end
            function fs:SetFontObject(obj) self.font=obj end
            function fs:SetTextColor(r,g,b,a) self.r,self.g,self.b,self.a=r,g,b,a or 1 end
            function fs:SetText(text)
                assert(self.font,"SetText(): Font not set for "..tostring(text))
                self.content=text
            end
            return fs
        end
        return f
    end
    for _,name in ipairs({"FriendsFrame","FriendsListFrame","IgnoreListFrame","WhoFrame","GuildFrame","RaidFrame",
        "FriendsFrameTopLeft","FriendsFrameTopRight","FriendsFrameBottomLeft","FriendsFrameBottomRight",
        "FriendsFrameCloseButton","FriendsFrameFriendsScrollFrame","WhoListScrollFrame","GuildListScrollFrame"}) do
        CreateFrame("Frame",name)
    end
    for i=1,4 do CreateFrame("Button","FriendsFrameTab"..i) end
    for i=1,2 do
        CreateFrame("Button","FriendsFrameToggleTab"..i)
        CreateFrame("Button","IgnoreFrameToggleTab"..i)
    end
    local native=CreateFrame("Button","FriendsFrameFriendButton1")
    function native:SetAlpha(a) self.alpha=a end
    IsInGuild,FriendsList_Update,WhoList_Update,GuildStatus_Update=noop,noop,noop,noop
    function GetNumFriends() return 20 end
    function GetFriendInfo(i) return "Friend"..i,0,nil,nil,false end
    run("Colors")
    DFUI_CharacterDB=DFUI_CharacterDB or {}
    DFUI_CharacterDB.social={guildOffline=1}
    run("Social")
    assert(DFUI_WhoSearchBox and DFUI_GuildSearchBox and table.getn(DFUI_FriendsBg.Tabs)==4)
    DFUI_FriendsInset:SetHeight(370)
    FriendsList_Update()
    assert(native.alpha==0 and DFUI_FriendRow1.title:GetText()=="Friend1")
    assert(DFUI_FriendRow1.icon:IsShown() and DFUI_FriendRow1.iconRim:IsShown())
    assert(DFUI_FriendRow1.title:GetHeight()==19 and DFUI_FriendRow1.job:GetText()=="")
    assert(DFUI_FriendRow1.zoneText:GetText()==DFUI.L("离线"),tostring(DFUI_FriendRow1.zoneText:GetText()))
    assert(DFUI_FriendRow1.title.fontSize==DFUI.Typography.style.rowMain.size and DFUI_FriendRow1.zoneText.fontSize==DFUI.Typography.style.rowSub.size)
    assert(DFUI_FriendRow1.y==-30 and DFUI_FriendRow9:IsVisible() and not DFUI_FriendRow10)
    assert(-DFUI_FriendRow9.y+DFUI_FriendRow9:GetHeight()<=DFUI_FriendsInset:GetHeight()-4)
    for i=1,11 do call(DFUI_FriendRow1,"OnMouseWheel",-1) end
    assert(DFUI_FriendRow10.title:GetText()=="Friend20" and DFUI_FriendRow10:IsShown())
    log("PASS: Social search fonts, four tabs and uncached offline rows inside the inset")

    -- ShaguTweaks can colour chat and native buttons, but cannot see custom rows.
    local N=DFUI.Tweaks
    N.external[18]=true
    assert(not N:On(18))
    local online=true
    function date() return "26-12-13" end
    function GetDifficultyColor() return {r=0,g=1,b=0} end
    function GetRealZoneText() return "Town" end
    function GetNumFriends() return 1 end
    function GetFriendInfo() return "Friend",online and 52 or 0,online and "法师" or nil,"Town",online end
    function GetNumWhoResults() return 2 end
    function GetWhoInfo(i) return "Who"..i,"",35,"",i==1 and "猎人" or "Unknown","Town" end
    function GetNumGuildMembers() return 2 end
    function GetGuildRosterInfo(i) return "Guild"..i,"",0,52,"Mage","Town","","",i==1 end
    DFUI_FriendsBg:Show()
    for _,inset in ipairs({DFUI_FriendsInset,DFUI_WhoInset,DFUI_GuildInset}) do
        inset:SetHeight(267)
        inset:Show()
    end
    local function check(fs,token,alpha)
        local c=DFUI:GetClassColor(token)
        assert(fs.r==c.r and fs.g==c.g and fs.b==c.b and fs.a==(alpha or 1),fs:GetText())
    end
    N.state={pending=true,before={Chat={}},edits={}}
    DFUI.tempDB.Chat.playerColors=false
    DFUI:TriggerCallback("Social_classColors_changed",true)
    assert(not DFUI.tempDB.Chat.playerColors and not N:On(18))
    check(DFUI_FriendRow1.title,"MAGE")
    check(DFUI_WhoRow1.title,"HUNTER")
    check(DFUI_WhoRow1.class,"HUNTER")
    check(DFUI_GuildRow1.title,"MAGE")
    check(DFUI_GuildRow2.class,"MAGE",.8)
    assert(DFUI_WhoRow2.title.r==1 and DFUI_WhoRow2.title.g==.83 and DFUI_WhoRow1.lvl.r==DFUI.Typography.style.rowSub.color[1] and DFUI_WhoRow1.lvl.g==DFUI.Typography.style.rowSub.color[2])
    N.state.before.Chat.playerColors=false
    assert(N:SocialColorsEnabled())
    N.state.before.Chat.playerColors=nil
    DFUI:SetTempDB("Chat","playerColors",true)
    DFUI:SetTempDB("Colors","colorMage",{1,0,0})
    assert(tonumber(DFUI_FriendRow1.lc:GetText())==52 and DFUI_FriendRow1.icon:IsShown() and DFUI_FriendRow1.lc.r==DFUI.Typography.style.rowSub.color[1])
    check(DFUI_GuildRow1.class,"MAGE")
    online=false
    now=now+1
    FriendsList_Update()
    check(DFUI_FriendRow1.title,"MAGE",.8)
    assert(DFUI_FriendRow1.icon:IsShown() and DFUI_FriendRow1.zoneText:GetText()==DFUI.L("离线 · 今天"))
    DFUI:SetTempDB("Chat","playerColors",false)
    check(DFUI_WhoRow1.title,"HUNTER")
    DFUI:SetTempDB("Social","classColors",false)
    assert(DFUI_WhoRow1.title.g==.83 and DFUI_GuildRow1.class.g==.83 and DFUI_FriendRow1.title.g==1)
    assert(not N:On(18))
    DFUI:SetTempDB("Social","classColors",true)
    CreateFrame=create
    log("PASS: Social class colours with external chat, neutral levels, palette changes, offline friends and opt-out")
end

do
    local school,rank,cap="Alchemy",30,100
    function GetTradeSkillLine() return school,rank,cap end
    function GetNumTradeSkills() return 0 end
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "General","Icon",0,1 end
    function GetSpellName(i) return school end
    function GetSpellTexture(i) return "Icon-"..school end
    local bar=find(function(w) return w.parent==prof and w.width==451 and w.height==29 end)
    local fill=find(function(w) return w.parent==bar and w.layer=="BORDER" end)
    local flare=find(function(w) return w.parent==bar and w.blend=="ADD" end)
    local aliases={["First Aid"]="alchemy",["急救"]="alchemy",Survival="inscription",
        ["生存"]="inscription",["生存技能"]="inscription",["Beast Training"]="default"}
    for _,name in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering",
            "Fishing","Herbalism","Inscription","Jewelcrafting","Leatherworking","Mining",
            "Skinning","Tailoring","First Aid","Survival","急救","生存","Beast Training","生存技能"}) do
        school=name
        send(prof,"TRADE_SKILL_SHOW")
        local kit=aliases[name] or string.lower(name)
        assert(prof.portrait.round and prof.portrait.texture=="Icon-"..name)
        assert(string.find(fill.texture,"rank-"..kit..".tga",1,true))
        assert(fill:IsVisible() and fill.x==5 and math.abs(fill.width-441*.3)<.001 and fill.uvRight==.3)
        if kit=="default" then
            assert(not bar:GetScript("OnUpdate") and not flare:IsShown() and flare.texture=="")
        else
            assert(flare:IsVisible() and flare.texture==DFUI.Motion.edges.."rank.tga" and fill.uvTop==1/512)
            assert(flare.uvRight<=1 and flare.uvTop>0 and flare.uvBottom<1)
            local frames=kit=="enchanting" and 74 or kit=="jewelcrafting" and 44 or 60
            local path=flare.texture
            for i=0,frames-1 do
                tick(bar,(i==0 and .5 or 1)*2/frames)
                local page=math.floor(i/24)
                local suffix=page==0 and "" or "-"..(page+1)
                assert(string.find(fill.texture,"rank-"..kit..suffix..".tga",1,true))
                assert(flare.texture==path and fill.uvTop==(1+math.mod(i,24)*20)/512 and fill.uvBottom==fill.uvTop+18/512)
            end
            tick(bar,.1)
            assert(not bar:GetScript("OnUpdate"))
        end
    end
    school="Cooking"
    send(prof,"TRADE_SKILL_SHOW")
    local function update(value,max)
        rank,cap=value,max
        tick(prof,.15)
        send(prof,"TRADE_SKILL_UPDATE")
    end
    update(100,100)
    tick(bar,.25)
    assert(fill.width>441*.3 and fill.width<441)
    tick(bar,.3)
    assert(fill.width==441 and flare:IsVisible() and flare.opacity>0 and flare.opacity<1)
    tick(bar,.5)
    assert(not flare:IsShown())
    tick(bar,1)
    assert(not bar:GetScript("OnUpdate"))
    update(0,100)
    tick(bar,.6)
    assert(not fill:IsShown() and not bar:GetScript("OnUpdate"))
    update(0,0)
    assert(not bar:IsShown() and fill.texture=="")
    update(1,100)
    assert(flare:IsVisible() and flare.width==fill.width)
    send(prof,"TRADE_SKILL_CLOSE")
    assert(not bar:GetScript("OnUpdate") and fill.texture=="" and flare.texture=="")
    -- Old file index after /reload. Every later page must retain the real
    -- rank width and a valid page-one cell, including the final idle frame.
    local load=DFUI.TrySetTexture
    function DFUI.TrySetTexture(t,path)
        if string.find(path,"rank%-%a+%-%d%.tga$") or string.find(path,"edges\\rank.tga",1,true) then
            t:SetTexture(nil)
            return false
        end
        return load(t,path)
    end
    rank,cap=30,100
    for _,name in ipairs({"Alchemy","Blacksmithing","Cooking","Enchanting","Engineering",
            "Fishing","Herbalism","Inscription","Jewelcrafting","Leatherworking","Mining",
            "Skinning","Tailoring"}) do
        school=name
        send(prof,"TRADE_SKILL_SHOW")
        local kit=string.lower(name)
        local count=kit=="enchanting" and 74 or kit=="jewelcrafting" and 44 or 60
        for i=1,count do
            tick(bar,2/count)
            assert(fill:IsVisible() and math.abs(fill.width-441*.3)<.001 and fill.uvRight==.3)
            assert(string.find(fill.texture,"rank-"..kit..".tga",1,true) and not flare:IsShown())
            if i>=25 then assert(fill.uvTop==1/512 and fill.uvBottom==19/512) end
        end
        tick(bar,.1)
        assert(not bar:GetScript("OnUpdate") and fill:IsVisible() and fill.uvTop==1/512)
        send(prof,"TRADE_SKILL_CLOSE")
    end
    DFUI.TrySetTexture=load
    log("PASS: 13 profession rank sheets, spell portraits, one-shot playback, flare fade, fallback, bounds and cleanup")
end

-- MacroUI is load-on-demand. Newer clients allocate the icon picker on first show.
do
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local f=create(kind,name,parent)
        function f:GetRegions() return unpack(self.regions or {}) end
        function f:SetTexture(path)
            -- A failed load can leave the last valid selection on the detail button.
            if type(path)=="string" and (string.find(path,"^%d+$") or string.find(path,"\\%d+$")
                or path=="Interface\\Icons\\Missing") then return nil end
            self.path=path
            return 1
        end
        function f:GetFrameLevel() return self.level or 1 end
        function f:SetFrameLevel(level) self.level=level end
        function f:GetTexture() return self.path end
        function f:SetDrawLayer(layer) self.layer=layer end
        function f:EnableMouse(flag) self.mouse=flag end
        function f:Click() call(self,"OnClick") end
        function f:Show()
            if self.hidden then
                self.hidden=false
                if self:GetScript("OnShow") then call(self,"OnShow") end
            end
        end
        if template=="MacroPopupButtonTemplate" or template=="MacroButtonTemplate" then
            local icon=CreateFrame("Texture",name.."Icon",f)
            local empty=CreateFrame("Texture",nil,f)
            empty:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
            function empty:GetObjectType() return "Texture" end
            function icon:GetObjectType() return "Texture" end
            f.regions={icon,empty}
            CreateFrame("FontString",name.."Name",f)
        end
        return f
    end
    MAX_MACROS,NUM_MACRO_ICONS_SHOWN=18,20
    for _,name in ipairs({"MacroFrame","MacroPopupFrame","MacroFrameTextBackground","MacroFrameSelectedMacroBackground",
        "MacroFrameText","MacroFrameSelectedMacroName","MacroFrameCharLimitText","MacroFrameEnterMacroText",
        "MacroEditButton","MacroNewButton","MacroDeleteButton","MacroPopupCancelButton","MacroPopupEditBox",
        "MacroExitButton","MacroFrameScrollFrame","MacroFrameScrollFrameScrollBar",
        "MacroPopupScrollFrame","MacroPopupOkayButton","MacroFrameTab1","MacroFrameTab2"}) do
        CreateFrame("Frame",name,UIParent)
    end
    local counter=CreateFrame("Frame",nil,MacroFrame)
    function MacroFrameCharLimitText:GetParent() return counter end
    MacroPopupFrame:Hide()
    MacroFrame:Hide()
    for i=1,MAX_MACROS do
        CreateFrame("CheckButton","MacroButton"..i,MacroFrame,"MacroButtonTemplate"):SetID(i)
    end
    CreateFrame("CheckButton","MacroFrameSelectedMacroButton",MacroFrame,"MacroButtonTemplate")
    local account=3
    function GetNumMacros() return account,1 end
    local savedIcons={"Interface\\Icons\\24","11","Interface\\Icons\\Ability_BackStab"}
    function GetNumMacroIcons() return 30 end
    function GetMacroIconInfo(i)
        assert(i>=1 and i<=30)
        if i~=25 then return "Interface\\Icons\\Test"..i end
    end
    function GetMacroInfo(id)
        return "name"..id,savedIcons[id] or "Interface\\Icons\\Test"..id,"/example"..id
    end
    function MacroFrame_Update()
        local base=MacroFrame.macroBase
        local used=base==0 and account or 1
        for i=1,18 do
            local name,path=GetMacroInfo(base+i)
            getglobal("MacroButton"..i.."Icon"):SetTexture(i<=used and path or "")
            if i<=used and MacroFrame.selectedMacro==base+i then
                MacroFrameSelectedMacroButtonIcon:SetTexture(path)
                MacroPopupFrame.selectedIconTexture=string.upper(tostring(path))
            end
            getglobal("MacroButton"..i.."Name"):SetText(i<=used and name or "")
        end
    end
    MacroFrame.macroBase,MacroFrame.selectedMacro=0,1
    MacroFrame:SetScript("OnShow",function() MacroFrame_Update() end)
    MacroFrameTab2:SetScript("OnClick",function()
        MacroFrame.macroBase,MacroFrame.selectedMacro=18,19
        MacroFrame_Update()
    end)
    MacroPopupFrame:SetScript("OnShow",function()
        if not MacroPopupButton1 then
            CreateFrame("CheckButton","MacroPopupButton1",MacroPopupFrame,"MacroPopupButtonTemplate")
        end
    end)
    local cancelled=0
    MacroPopupCancelButton:SetScript("OnClick",function()
        cancelled=cancelled+1
        MacroPopupFrame:Hide()
        MacroFrame_Update()
    end)
    run("Macros")
    MacroFrame:Show()
    local editorInset=find(function(f) return f.parent==MacroFrameTextBackground and f.bg end)
    assert(editorInset and editorInset:IsShown(), "macro editor backdrop is hidden")
    assert(MacroButton1Icon.path=="Interface\\Icons\\Test24","legacy icon 24 missing")
    assert(MacroButton2Icon.path=="Interface\\Icons\\Test11","legacy icon 11 missing")
    assert(MacroButton3Icon.path==savedIcons[3])
    do
        local slot=MacroButton2Icon
        local orig=slot.SetTexture
        MacroFrame.selectedMacro=2
        for _,failure in ipairs({"zero","nil","false"}) do
            slot.path="OldMacro"
            function slot:SetTexture(path)
                if path=="11" or path=="Interface\\Icons\\Test11" then
                    if failure=="zero" then return 0 end
                    if failure=="false" then return false end
                    return nil
                end
                return orig(self,path)
            end
            MacroFrame_Update()
            assert(slot.path=="Interface\\Icons\\INV_Misc_QuestionMark" and slot:IsShown())
            assert(MacroFrameSelectedMacroButtonIcon.path==slot.path)
            slot.SetTexture=orig
            MacroFrame_Update()
            assert(slot.path=="Interface\\Icons\\Test11" and MacroFrameSelectedMacroButtonIcon.path==slot.path)
        end
        MacroFrame.selectedMacro=1
        log("PASS macro: zero, nil and false fallback, selection and recovery")
    end
    savedIcons[3]="Ability_BackStab"
    savedIcons[2]="INTERFACE\\ICONS\\11.blp"
    MacroFrame.selectedMacro=3
    MacroFrame_Update()
    assert(MacroFrameSelectedMacroButtonIcon.path=="Interface\\Icons\\Ability_BackStab")
    assert(MacroButton2Icon.path=="Interface\\Icons\\Test11")
    MacroFrame.selectedMacro=2
    MacroFrame_Update()
    assert(MacroFrameSelectedMacroButtonIcon.path==MacroButton2Icon.path and MacroPopupFrame.selectedIconTexture=="TEST11")
    for _,v in ipairs({0,25,"Interface\\Icons\\9999","","Interface\\Icons\\Missing"}) do
        savedIcons[2]=v
        MacroFrame_Update()
        assert(MacroButton2Icon.path=="Interface\\Icons\\INV_Misc_QuestionMark" and
            MacroFrameSelectedMacroButtonIcon.path==MacroButton2Icon.path,"bad texture retained for "..v)
    end
    savedIcons[2]=11
    MacroFrame.selectedMacro=1
    MacroFrame_Update()
    assert(MacroButton2Icon.path=="Interface\\Icons\\Test11")
    assert(editorInset:GetFrameLevel()>DFUI_MacroBg:GetFrameLevel() and editorInset:GetFrameLevel()<MacroFrameText:GetFrameLevel())
    assert(editorInset:GetFrameLevel()<counter:GetFrameLevel())
    assert(MacroButton1Icon.path==MacroFrameSelectedMacroButtonIcon.path)
    assert(MacroButton2Icon:IsShown() and not MacroButton4Icon:IsShown())
    assert(MacroButton2Icon.layer=="ARTWORK" and not MacroButton2.regions[2]:IsShown())
    assert(MacroButton1Name.y==-1 and MacroButton1Name.width==47)
    assert(MacroButton18.y==-178 and MacroButton18.x==287)
    local tabs=DFUI_MacroBg.Tabs
    assert(DFUI_MacroBg.selectedTab==tabs[1])
    assert(tabs[1].x==51 and tabs[1].y==-28 and tabs[1].height==32 and tabs[2].x==3)
    assert(tabs[1].Text.y==-4 and tabs[2].Text.y==-8 and tabs[1].LeftActive.height==31.5)
    MacroPopupFrame:Show()
    assert(tabs[2].mouse==0 and MacroPopupButton1.dfMacroRim)
    local rim=MacroPopupButton1.dfMacroRim
    tabs[2]:Click()
    assert(MacroFrame.macroBase==0 and DFUI_MacroBg.selectedTab==tabs[1])
    local cancel=find(function(f) return f.parent==DFUI_MacroPopupBg and f.currentType=="close" end)
    cancel:Click()
    assert(cancelled==1 and tabs[2].mouse==1 and not MacroPopupFrame:IsShown())
    MacroPopupFrame:Show()
    assert(rim==MacroPopupButton1.dfMacroRim)
    cancel:Click()
    tabs[2]:Click()
    assert(MacroFrame.macroBase==18 and DFUI_MacroBg.selectedTab==tabs[2])
    assert(MacroButton1Icon.path=="Interface\\Icons\\Test19" and not MacroButton2Icon:IsShown())
    assert(MacroFrameSelectedMacroButtonIcon.path==MacroButton1Icon.path)
    account=0
    MacroFrame.macroBase,MacroFrame.selectedMacro=0,nil
    MacroFrame_Update()
    assert(not MacroButton1Icon:IsShown() and DFUI_MacroBg.selectedTab==tabs[1])
    CreateFrame=create
    log("PASS: legacy macro indices, stale selection, editor layers, grid, character offset, empty slots, picker, cancel and tab locking")
end

for _,panel in ipairs({sb,prof}) do
    local moving
    function panel:StartMoving() moving=true end
    function panel:GetLeft() return moving and 330 or 0 end
    function panel:GetTop() return moving and 710 or 0 end
    function panel:StopMovingOrSizing() moving=false end
    call(panel,"OnDragStart")
    call(panel,"OnDragStop")
    assert(panel.dfMoved and not moving and panel.x==330 and panel.y==710,"native reanchor lost drop")
end
log("PASS: spellbook and profession panel drops survive native reanchoring")
