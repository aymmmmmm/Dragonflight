-- Run upstream modules and the DFUI-only TOC in separate Lua 5.0 processes.
local oracle=arg[2]=="original"
local out=print
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a")
f:close()
local cut=assert(string.find(src,"for line in io.lines",1,true))
assert(loadstring(string.sub(src,1,cut-1)))()
local errors={"SPELL_FAILED_NOT_MOUNTED","ERR_ATTACK_MOUNTED","ERR_TAXIPLAYERALREADYMOUNTED",
    "SPELL_FAILED_NOT_SHAPESHIFT","SPELL_FAILED_NO_ITEMS_WHILE_SHAPESHIFTED","SPELL_NOT_SHAPESHIFTED",
    "SPELL_NOT_SHAPESHIFTED_NOSPACE","ERR_CANT_INTERACT_SHAPESHIFTED","ERR_NOT_WHILE_SHAPESHIFTED",
    "ERR_NO_ITEMS_WHILE_SHAPESHIFTED","ERR_TAXIPLAYERSHAPESHIFTED","ERR_MOUNT_SHAPESHIFTED"}
for _,key in ipairs(errors) do _G[key]=key end
local text,cancel,clock="",0,10
local function find(_,pattern) return string.find(text,pattern) end
GetPlayerBuffTexture=function(i) if i==0 then return "mount" end end
CancelPlayerBuff=function(i) assert(i==0) cancel=cancel+1 end
GetTime=function() return clock end
UnitClass=function() return "Paladin","PALADIN" end
local components={}
local function loadUnit(path)
    local m
    ShaguTweaks.register=function(_,config) m=config return m end
    dofile(path)
    m:enable()
end
local eventHandler,R
if oracle then
    ShaguTweaks={GetGlobalEnv=function() return _G end,T={},DarkenFrame=noop,
        libtipscan={GetScanner=function() return {SetPlayerBuff=noop,Find=find} end},
        UnitFrame_NewComponent=function(k,c) components[k]=c end}
    loadUnit("ShaguTweaks/mods/auto-dismount.lua")
    eventHandler=ShaguTweaks.dismount:GetScript("OnEvent")
    loadUnit("ShaguTweaks-extras/mods/raid-dispel-indicators.lua")
    loadUnit("ShaguTweaks-extras/mods/raid-aggro-indicator.lua")
    loadUnit("tests/local_buffs.lua")
else
    IsAddOnLoaded=function(name) if name=="Dragonflight" then return 1 end end
    LoadAddOn=function(name) error("unexpected LoadAddOn "..name) end
    assert(loadstring(string.sub(src,cut,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
    DFUI:InitTempDB()
    local n=DFUI.Tweaks
    n:CheckOwners()
    for i,s in ipairs(n.sources) do
        assert(n:Own(i),s[1])
        local db=DFUI.tempDB[s[3]]
        local saved,enable=db[s[4]],db.enabled
        db.enabled=true
        db[s[4]]=true
        assert(n:On(i),s[1])
        db[s[4]]=false
        assert(not n:On(i),s[1])
        db[s[4]],db.enabled=saved,enable
    end
    assert(not ShaguTweaks and not ShaguPlates and not pfUI and not pfQuest and not SUPERWOW_VERSION)
    R=DFUI.Raid
    DFUI.tempDB.Raid.enabled=true
    eventHandler=DFUI.Assist.modules.autoDismount.events.UI_ERROR_MESSAGE
    local scan=DFUI_Libs.libtipscan:GetScanner("DFUIAssistDismount")
    function scan:NumLines() return 1 end
    _G[scan:GetName().."TextLeft1"]={IsVisible=function() return true end,GetText=function() return text end}
end
local failed={}
local function check(ok,label)
    if not ok then table.insert(failed,label) end
end
for _,s in ipairs({"Increases speed by 60%","速度提高60%","Erhöht Tempo um 60%","Aumenta la velocidad en un 60%",
        "Augmente la vitesse de 60%","Скорость увеличена на 60%","이동 속도 60%만큼 증가",
        "Lento y constante...","Aumenta la velocidad según tu habilidad de Montar.","根据骑术技能提高速度。","Slow and steady..."}) do
    text,arg1,cancel=s,ERR_ATTACK_MOUNTED,0
    eventHandler()
    check(cancel==1,"23 "..s)
end
text="Increases speed by 60%"
for _,key in ipairs(errors) do
    arg1,cancel=key,0
    eventHandler()
    check(cancel==1,"23 "..key)
end
arg1,cancel="irrelevant",0
eventHandler()
check(cancel==0,"23 unrelated")
local base=CreateFrame
function CreateFrame(...)
    local obj=base(unpack(arg))
    function obj:Hide() self.visible=false end
    function obj:Show() self.visible=true end
    function obj:IsShown() return self.visible end
    function obj:SetPoint(anchor,parent,relative,x,y) self.x,self.y=x,y end
    function obj:SetHeight(h) self.height=h end
    function obj:SetTexture(path) self.path=path end
    function obj:SetWidth(w) self.width=w end
    function obj:GetWidth() return self.width or 64 end
    function obj:GetHeight() return self.height or 32 end
    function obj:GetFrameLevel() return 1 end
    -- RangeThreat compares the live frame opacity before writing to it.
    function obj:GetAlpha() return self.alpha or 1 end
    function obj:SetAlpha(value) self.alpha=value end
    return obj
end
local b=CreateFrame()
b.unit,b.unitstr,b.member,b.bar,b.hp="raid1","raid1","healer",CreateFrame(),{}
local names={raid1="healer",player="healer"}
UnitName=function(u) return names[u] end
UnitExists=function(u) return names[u]~=nil end
UnitIsFriend=function(u) return names[u]=="healer" end
UnitIsConnected=UnitExists
UnitIsPlayer=UnitIsFriend
UnitIsDeadOrGhost=noop
UnitIsUnit=function(u,v) return names[u] and names[u]==names[v] end
UnitCanAttack=function(u,v) return names[u] and names[v] and (names[u]=="enemy")~=(names[v]=="enemy") end
UnitBuff=noop
local d,a=components["dispel indicator"],components["aggro indicator"]
if oracle then d.create(b) a.create(b)
else
    R.active=true
    R.units.raid1=b
    R:Indicators(b)
end
this,arg1=b,"raid1"
for _,types in ipairs({{"Magic","Magic","Poison","Disease","Curse"},{"Disease","Poison"},{"Curse"},{}}) do
    UnitDebuff=function(u,i) if types[i] then return "icon",1,types[i] end end
    if oracle then d.update(b,"UNIT_AURA") else R:Auras(b) end
    local count=0
    if oracle then
        for _,k in ipairs({"Magic","Disease","Poison"}) do
            if b.dispel[k].visible then count=count+1 end
        end
    else
        for _,tex in ipairs(b.dispels or {b.dispel}) do if tex.visible then count=count+1 end end
    end
    local n=table.getn(types)
    check(count==(n==5 and 3 or n==2 and 2 or 0),"54 "..n.." debuffs")
end
do
    UnitDebuff=noop
    local module=components["buff indicator"]
    if oracle then module.create(b) end
    local first="Interface\\Icons\\Spell_Holy_SealOfWisdom"
    local second="Interface\\Icons\\Spell_Holy_SealOfSalvation"
    local list={}
    for i=1,29 do list[i]="unrelated" end
    list[30],list[31],list[32]=first,second,first
    UnitBuff=function(_,i) return list[i] end
    for _,expected in ipairs({{first,second,first},{second},{}}) do
        if oracle then module.update(b,"UNIT_AURASTATE") else R:Auras(b) end
        for i=1,6 do
            local icon=oracle and b.buffindicator.icons[i] or b.buffs[i]
            local texture=oracle and icon.tex or icon
            check((not icon.visible and not expected[i]) or (icon.visible and texture.path==expected[i]),"55 slot "..i)
        end
        if list[32] then list={second} else list={} end
    end
end
if not oracle then
    b:SetWidth(48)
    b.mark:Show()
    local types={"Magic","Poison","Disease"}
    UnitDebuff=function(u,i) if types[i] then return "icon",1,types[i] end end
    UnitBuff=function(u,i) return DFUI_Libs.raidBuffs.PALADIN[i] end
    R:Auras(b)
    assert(b.dispels[1].x>=12 and b.dispels[3].x+5<=b.buffs[1].x)
    assert(b.buffs[6].visible and b.buffs[6].x+b.buffs[6].width<=42)
    for width=48,160 do
        b:SetWidth(width)
        R:Auras(b)
        for i,icon in ipairs(b.buffs) do
            assert(icon.visible and icon.width==icon.height and icon.width>=4)
            assert(icon.x>=30 and icon.x+icon.width<=width-6 and icon.height-icon.y<=12)
            for j=1,i-1 do
                local prior=b.buffs[j]
                assert(math.abs(icon.x-prior.x)>=icon.width or math.abs(icon.y-prior.y)>=icon.height)
            end
        end
    end
    local db=DFUI.tempDB.Raid
    local mode,font=db.buffLayout,db.nameSize
    db.nameSize=11
    for _,case in ipairs({
        {64,32,"完整优先",6,5,3,6},{48,32,"完整优先",6,4,3,4},
        {64,12,"完整优先",6,4,6,4},{64,12,"姓名优先",1,7,1,7},
        {48,12,"姓名优先",0},{96,40,"姓名优先",6,7,6,8},
    }) do
        b:SetWidth(case[1]) b:SetHeight(case[2])
        db.buffLayout=case[3]
        R:Auras(b)
        local plan=b.indicatorPlan
        assert(plan.count==case[4] and plan.start==30)
        if case[5] then assert(plan.size==case[5] and plan.cols==case[6] and plan.dx==case[7]) end
        for i=1,6 do assert(b.buffs[i].visible==(i<=case[4])) end
        for i=1,3 do assert(b.dispels[i].visible and b.dispels[i].x==6+i*6) end
        R:Auras(b)
        assert(plan==b.indicatorPlan)
    end
    -- At zero drawing capacity, keep scanning the last debuff and named buff.
    b:SetWidth(48) b:SetHeight(12)
    local area={left=2,right=46,top=11,bottom=27,size=5,inset=8}
    local scanner=DFUI_Libs.libtipscan.GetScanner
    local last
    DFUI_Libs.libtipscan.GetScanner=function() return {
        SetUnitBuff=function(_,u,i) last=i end,SetUnitDebuff=function(_,u,i) last=-i end,
        GetLine=function() return last==32 and "Final" or "Other" end} end
    R.watch={names={final={[1]=true}},types={Disease={[2]=true}},slots={[1]=false,[2]=false},area=area}
    b.front=b
    UnitDebuff=function(u,i) return "icon",1,i==16 and "Disease" or i==1 and "Magic" or "Poison" end
    UnitBuff=function(u,i) return DFUI_Libs.raidBuffs.PALADIN[1] end
    R:Auras(b)
    assert(last==32 and b.dots[1].visible and b.dots[2].visible and b.dispels[3].visible)
    assert(not b.buffs[1].visible and b.indicatorPlan.n==6)
    DFUI_Libs.libtipscan.GetScanner=scanner
    R.watch=nil
    db.buffs=false
    R:Auras(b)
    assert(b.dispels[3].visible and not b.buffs[1].visible and not b.dots[1].visible)
    db.buffs,db.buffLayout,db.nameSize=true,mode,font
    b:SetHeight(32)
    DFUI.tempDB.Raid.dispel=false
    b.mark:Hide()
    b:SetWidth(64)
    R:Auras(b)
    assert(not b.dispels[1].visible and not b.dispels[3].visible and b.buffs[1].x==2 and b.buffs[1].width==7)
end
local function threat(want,label)
    clock=clock+2
    if oracle then a.update(b,"FRAME_TICK_250") else R:RangeThreat() end
    check((b.aggro or b.threat).visible==want,"56 "..label)
end
for _,unit in ipairs({"player","pet","raid1","raidpet1","partypet1","party1","mouseover","target"}) do
    local key=unit.."target"
    names[key],names[key.."target"]="enemy","healer"
    threat(true,unit)
    names[key],names[key.."target"]=nil,nil
    threat(false,unit.." clear")
end
if not oracle then assert(not ShaguTweaks and not ShaguPlates and not ShaguTweaks_config) end
-- The original classifies combat logs by message groups, not window number.
NUM_CHAT_WINDOWS=3
local replay={}
for i=1,3 do
    local id=i
    local cf=CreateFrame(nil,"ChatFrame"..i)
    if oracle then cf.ShaguTweaksChatHistoryAddMessage=false end -- exclude this key from the frame method stub
    function cf:GetID() return id end
    function cf:AddMessage(msg) if msg=="saved" then replay[id]=true end end
    cf.messageTypeList={"SAY","COMBAT_A","SPELL_B","SPELL_C","COMBAT_D","COMBAT_E"}
end
table.insert(ChatFrame3.messageTypeList,"SPELL_F")
local history
if oracle then
    ShaguTweaks_cache={chathistory={test={healer={{"saved"},{"saved"},{"saved"}}}}}
    loadUnit("ShaguTweaks-extras/mods/chat-history.lua")
    for i=1,3 do _G["ChatFrame"..i]:AddMessage("new") end
    history=ShaguTweaks_cache.chathistory.test.healer
else
    local chat=DFUI.Tweaks.Chat
    DFUI.tempDB.Chat.history=true
    ChatTypeInfo={}
    ChatFrameEditBox=CreateFrame()
    function ChatFrameEditBox:GetNumPoints() return 0 end
    time=GetTime
    DFUI_ChatHistory={}
    local originals={}
    for i=1,3 do
        local cf=_G["ChatFrame"..i]
        originals[cf]=cf.AddMessage
        DFUI_ChatHistory[i]={{text="saved",when=1}}
    end
    chat:Setup(originals,{})
    for i=1,3 do
        local cf=_G["ChatFrame"..i]
        chat:Display(originals[cf],i,cf,{},"new")
    end
    history=DFUI_ChatHistory
end
check(replay[1] and replay[2] and not replay[3],"47 combat log replay")
check(table.getn(history[1])==2 and table.getn(history[2])==2 and table.getn(history[3])==1,"47 combat log capture")
-- Equal inputs through the original AddMessage hooks or the DFUI display chain.
-- Five groups still allow history, but links and colours require fewer than five.
local logLines={}
local shift=false
ChatTypeInfo={WHISPER={},OFFICER={},RAID_WARNING={},CHANNEL={}}
ChatFrameEditBox=CreateFrame()
function ChatFrameEditBox:GetNumPoints() return 0 end
function ChatFrameEditBox:SetAltArrowKeyMode(b) self.alt=b end
IsShiftKeyDown=function() return shift end
local originals={}
for i=1,3 do
    local id=i
    local cf=_G["ChatFrame"..i]
    function cf:AddMessage(msg) logLines[id]=msg end
    function cf:GetFont() return "face",13 end
    function cf:SetFont(path,size,flag) self.flag=flag end
    function cf:ScrollToTop() self.top=true end
    function cf:ScrollDown() self.down=true end
    cf.HookAddMessage=false
    originals[cf]=cf.AddMessage
end
ChatFrame2.messageTypeList={"SAY","SPELL_A","SPELL_B","SPELL_C","COMBAT_D"}
date=function() return "12:34:56" end
if oracle then
    gsub=string.gsub
    ShaguTweaks.rgbhex=function() return "|cffffffff" end
    loadUnit("ShaguTweaks/mods/chat-tweaks.lua")
    loadUnit("ShaguTweaks/mods/chat-links.lua")
    -- Lua 5.0 shares the loop index across the original closures. Route the
    -- final forwarding call by receiver so mixed eligibility cannot call false.
    ChatFrame3.HookAddMessage=function(frame,msg) originals[frame](frame,msg) end
    loadUnit("ShaguTweaks-extras/mods/chat-text-shadow.lua")
    loadUnit("ShaguTweaks-extras/mods/chat-timestamps.lua")
else
    local chat=DFUI.Tweaks.Chat
    local db=DFUI.tempDB.Chat
    db.shortcuts,db.richLinks,db.outline,db.history=true,true,true,false
    db.timestampBrackets,db.timestampFormat="[]","时分秒"
    local filters={timestamp=function(text) return chat:Stamp(text) end}
    chat:Setup(originals,filters)
    for i=1,3 do
        local id=i
        local cf=_G["ChatFrame"..i]
        function cf:AddMessage(text) chat:Display(originals[self],id,self,filters,text) end
    end
end
for key,v in pairs(ChatTypeInfo) do check(v.sticky==1,"27 "..key) end
check(ChatFrameEditBox.alt==false,"27 arrow keys")
for i=1,3 do
    this=_G["ChatFrame"..i]
    shift,arg1=true,1 this:GetScript("OnMouseWheel")()
    shift,arg1=false,-1 this:GetScript("OnMouseWheel")()
    check(this.top and this.down,"27 wheel "..i)
    check(this.flag=="OUTLINE","48 outline "..i)
    this:AddMessage("{CLINK:quest:ffffff00:123:6:Test}")
    local msg=logLines[i]
    check(string.find(msg,"[12:34:56]",1,true),"49 stamp "..i)
    check(string.find(msg,i==2 and "|Hquest:123:6|h[Test]|h" or "{CLINK:",1,true),"20 links "..i)
end
-- Compare user-visible prediction state, without forcing a 62px DFUI bar.
do
    local amount,res=175,false
    local lib={UnitGetIncomingHeals=function() return amount end,UnitHasIncomingResurrection=function() return res end}
    UnitHealth=function() return 400 end
    UnitHealthMax=function() return 500 end
    UnitIsDeadOrGhost=function() return res end
    local predict
    if oracle then
        ShaguTweaks.libpredict=lib
        loadUnit("ShaguTweaks-extras/mods/raid-healing-predictions.lua")
        predict=components["healing predictions"]
        predict.create(b)
    else
        function b.incoming:SetText(s) self.text=s end
        function b.incoming:GetText() return self.text end
    end
    local function value()
        this=b
        if oracle then
            b.info=""
            predict.update(b,"FRAME_TICK_250")
            return b.info
        end
        R:Predict(lib,noop)
        return b.incoming.text
    end
    check(string.find(value(),"+175",1,true),"57 incoming heal")
    amount,res=0,true
    check(string.find(value(),oracle and "Resurrecting" or DFUI.L("复活中"),1,true),"57 resurrection")
    res=false
    check(value()=="","57 clear")
end
do
    local old,handler=CreateFrame
    SpellInfo=function(id) return "spell"..id,"Rank","icon"..id end
    if oracle then
        GetPlayerBuffID,CombatLogAdd=noop,noop
        ShaguTweaks.libcast={db={}}
        function CreateFrame(...)
            handler=old(unpack(arg))
            return handler
        end
        loadUnit("ShaguTweaks/mods/superwow.lua")
        CreateFrame=old
    end
    for _,kind in ipairs({"START","CHANNEL","FAIL"}) do
        local name,icon,channel
        if oracle then
            event,arg1,arg2,arg3,arg4,arg5="UNIT_CASTEVENT","guid",nil,kind,9,3000
            handler:GetScript("OnEvent")()
            local record=ShaguTweaks.libcast.db.guid
            name,icon,channel=record.cast,record.icon,record.channel
        else
            local cast=DFUI_Libs.libcast
            cast:Event("guid",kind,9,3000)
            local record=cast:Get("guid","mage") or {}
            name,icon,channel=record.name,record.icon,record.channel
        end
        if kind=="FAIL" then check(not name,"34 failed cast")
        else check(name=="spell9" and icon=="icon9" and channel==(kind=="CHANNEL"),"34 "..kind) end
    end
end
-- Prat owns player link colour when present. Use a single chat window so
-- the vanilla Lua 5.0 closure captures the intended destination.
do
    local link="|Hplayer:healer:1|h[healer]|h: hello"
    local cf=ChatFrame1
    NUM_CHAT_WINDOWS=1
    cf.messageTypeList={"SAY"}
    local render
    if oracle then
        FRIENDS_LEVEL_TEMPLATE="Level %d %s"
        ShaguTweaks.GetExpansion=function() return "vanilla" end
        ShaguTweaks.GetUnitData=function() return "MAGE" end
        ShaguTweaks.hooksecurefunc=noop
        ShaguTweaks.strsplit=function(_,s) return string.gsub(s,":.*","") end
        ShaguTweaks.rgbhex=function() return "|cffffffff" end
        render=function()
            cf.HookAddMessageColor=false
            cf.AddMessage=originals[cf]
            loadUnit("ShaguTweaks/mods/social-colors.lua")
            cf:AddMessage(link)
            return logLines[1]
        end
    else
        DFUI.tempDB.Chat.playerColors=true
        DFUI_Libs.libunitscan:Remember("healer","MAGE")
        render=function() return DFUI.Tweaks.Chat:Transform(link,{}) end
    end
    check(string.find(render(),"|cff",1,true),"18 known player colour")
    Prat={}
    check(render()==link,"18 delegate to Prat")
    Prat=nil
end
assert(table.getn(failed)==0,table.concat(failed,", "))
out("PASS: 18 social, 20 links, 23 mounts, 27 shortcuts, 34 GUID casts, 47 history, 48 outline, 49 stamps, 54 simultaneous dispels, 55 local aura order, 56 threat, 57 heal/resurrection",arg[2])
