-- 在仓库根目录用 Lua 5.0.3 运行，参数为语言，例如：lua tests/fix2_misc.lua zhCN
-- 覆盖投骰确认、拾取窗口位置、呼吸提醒、聊天插入玩家名、放弃任务、动作条替换、频道缩写、
-- 自动攻击、自动接任务，以及只有 1.12 原版面板函数时的窗口排位。
local log=print
do
    -- 复用 fix_modules.lua 的框体替身和加载流程，不运行其中的用例。
    local handle=assert(io.open("tests/fix_modules.lua","r"))
    local text=handle:read("*a")
    handle:close()
    local stop=assert(string.find(text,"-- 动作条、经验声望条、血球",1,true))
    text=string.gsub(string.sub(text,1,stop-1),"%-%-%-%-%-%-%-%-%-%-+%s*$","")
    H=assert(loadstring(text.."\nreturn {source=source,run=run,call=call,fire=fire,count=count,case=case,"
        .."advance=function(d) now=now+d end,result=function() return failed,passed end}"))()
end
local source,run,call,fire,count,case,advance=H.source,H.run,H.call,H.fire,H.count,H.case,H.advance
local getResult=H.result
H=nil
local function same(got,want,what)
    if got~=want then error((what or "").." 得到 "..tostring(got).."，应为 "..tostring(want),2) end
end
-- 带两个参数派发事件。框体替身的 fire 只传 arg1。
local function fire2(e,a,b)
    arg2=b
    fire(e,a)
    arg2=nil
end

---------------------------------------------------------------------------
-- 投骰
---------------------------------------------------------------------------
do
    local rolls=DFUI.LootRoll
    local bound,sent,dialog,quality={},{},nil,3
    GetLootRollTimeLeft=function() return 30000 end
    ITEM_QUALITY_COLORS={}
    for i=0,6 do ITEM_QUALITY_COLORS[i]={r=1,g=1,b=1,hex="|cffffffff"} end
    GetLootRollItemInfo=function(id) return "icon","测试剑",1,quality,bound[id] and 1 or false end
    -- 与 1.12 一致：绑定物品点需求或贪婪时只弹确认框，点确定后请求才发出。
    -- 请求发出时客户端立即触发 CANCEL_LOOT_ROLL。
    local function vote(id,mode)
        table.insert(sent,id..":"..mode)
        fire("CANCEL_LOOT_ROLL",id)
    end
    RollOnLoot=function(id,mode)
        if bound[id] and mode~=0 then
            dialog={id,mode}
            fire2("CONFIRM_LOOT_ROLL",id,mode)
        else vote(id,mode) end
    end
    ConfirmLootRoll=vote
    LOOT_ROLL_NEED,LOOT_ROLL_GREED,LOOT_ROLL_PASSED,LOOT_ROLL_ALL_PASSED="%s1%s","%s2%s","%s3%s","4%s"
    DFUI.InitLootRoll()
    local function row(id)
        -- 同一格 0.5 秒内换成新物品时会忽略点击，各次投骰之间隔开 1 秒。
        advance(1)
        GroupLootFrame_OpenNewFrame(id,60000)
        for i=1,4 do
            local f=_G["DFUIRollFrame"..i]
            if f.rollID==id and f.round then return f end
        end
        error("没有投骰窗口")
    end
    local function click(b) call(b,"OnClick","LeftButton") end
    case("2 绑定物品取消确认后可重新选择",function()
        bound[7]=true
        local f=row(7)
        click(f.needBtn)
        same(table.getn(sent),0,"未确认时发出的请求数")
        same(dialog and dialog[2],1,"确认框的投骰类型")
        dialog=nil
        click(f.greedBtn)
        same(dialog and dialog[2],2,"取消后点贪婪弹出的确认框")
        dialog=nil
        click(f.passBtn)
        same(table.concat(sent," "),"7:0","取消后点放弃")
        click(f.passBtn) click(f.needBtn)
        same(table.concat(sent," "),"7:0","放弃发出后重复点击")
        assert(not f:IsShown(),"轮次结束后窗口仍显示")
    end)
    case("2 普通物品只能提交一次",function()
        sent={}
        local f=row(8)
        click(f.needBtn) click(f.greedBtn) click(f.passBtn)
        same(table.concat(sent," "),"8:1")
    end)
    case("2 自动投骰遇到确认框后停止，玩家仍可手动选",function()
        sent,dialog={},nil
        local auto=DFUI.Assist.modules.autoRoll
        DFUI.tempDB.Assist.rollBlue=2
        bound[9]=true
        local shown=0
        local roll=RollOnLoot
        RollOnLoot=function(id,mode) shown=shown+1 roll(id,mode) end
        for i=1,5 do
            arg1,arg2=9,60000
            auto.events.START_LOOT_ROLL(auto)
            advance(1)
            auto.onUpdate(auto,1)
        end
        RollOnLoot=roll
        same(shown,1,"确认框弹出次数")
        local f=row(9)
        click(f.passBtn)
        same(table.concat(sent," "),"9:0","取消后手动放弃")
        -- 不绑定的物品仍自动投骰。
        sent={}
        arg1,arg2=10,60000
        auto.events.START_LOOT_ROLL(auto)
        advance(1)
        auto.onUpdate(auto,1)
        same(table.concat(sent," "),"10:2","普通物品自动投骰")
    end)
    case("2 点确定后轮次结束，不会重复投骰",function()
        sent={}
        bound[11]=true
        local f=row(11)
        click(f.needBtn)
        ConfirmLootRoll(11,1)
        assert(not f:IsShown(),"确定后窗口仍显示")
        click(f.greedBtn) click(f.passBtn)
        same(table.concat(sent," "),"11:1")
    end)
end

---------------------------------------------------------------------------
-- 拾取窗口位置
---------------------------------------------------------------------------
case("4 登录和切换档案保留拾取窗口位置，手动开启时清除",function()
    local function saved() return {DFUILootFrame={point="LEFT",ox=10,oy=20},PlayerFrame={point="LEFT",ox=1,oy=2}} end
    DFUI_FRAMEPOS=saved()
    DFUI.tempDB.Loot.mousecursor=true
    run("Loot")
    assert(DFUI_FRAMEPOS.DFUILootFrame,"登录时位置被清除")
    DFUI:TriggerAllCallbacks()
    assert(DFUI_FRAMEPOS.DFUILootFrame,"刷新设置时位置被清除")
    DFUI:SetTempDB("Loot","mousecursor",false)
    assert(DFUI_FRAMEPOS.DFUILootFrame,"关闭选项时位置被清除")
    -- 从关闭该选项的档案切换到开启的档案，位置表同时换成新档案的。
    DFUI_FRAMEPOS=saved()
    DFUI.tempDB.Loot.mousecursor=true
    DFUI:TriggerCallback("Loot_mousecursor_changed",true)
    assert(DFUI_FRAMEPOS.DFUILootFrame,"切换档案时位置被清除")
    DFUI:SetTempDB("Loot","mousecursor",false)
    DFUI:SetTempDB("Loot","mousecursor",true)
    assert(not DFUI_FRAMEPOS.DFUILootFrame,"手动开启后仍不跟随光标")
    assert(DFUI_FRAMEPOS.PlayerFrame)
end)

---------------------------------------------------------------------------
-- 呼吸提醒
---------------------------------------------------------------------------
case("9 呼吸提醒时刻不受帧率影响",function()
    local m=DFUI.Assist.modules.safeBreath
    local alert,flash,sound=DFUI.Assist.Alert,DFUI.Assist.SetDangerFlash,PlaySound
    DFUI.Assist.SetDangerFlash=noop
    for _,fps in ipairs({15,20,30,60,100,144}) do
        local t,at,beeps=0,{},0
        DFUI.Assist.Alert=function(_,_,_,_,kind) at[kind]=t end
        PlaySound=function() beeps=beeps+1 end
        arg1,arg2,arg3,arg4,arg5="BREATH",60000,60000,-1,0
        m.events.MIRROR_TIMER_START(m)
        while t<60 do t=t+1/fps m.onUpdate(m,1/fps) end
        -- 每满 0.1 秒检查一次，所以最多晚 0.1 秒加一帧。
        local late=.1+1/fps+.001
        for kind,want in pairs({warning=30,critical=40.2}) do
            assert(at[kind] and at[kind]>=want-.001 and at[kind]-want<=late,
                fps.." 帧 "..kind.." 在 "..tostring(at[kind]).." 秒，应为 "..want)
        end
        -- 危急后约 19.8 秒，每 2 秒响一次。每次最多晚一个检查间隔。
        assert(beeps>=8 and beeps<=9,fps.." 帧危急提示音 "..beeps.." 次")
    end
    local saved,critical=MirrorTimer1,0
    DFUI.Assist.Alert=function(_,_,_,_,kind) if kind=="critical" then critical=critical+1 end end
    arg1,arg2,arg3,arg4,arg5="BREATH",34000,100000,-1,1
    m.events.MIRROR_TIMER_START(m)
    m.onUpdate(m,2)
    assert(critical==0,"paused start advanced")
    MirrorTimer1={timer="BREATH",paused=1,IsShown=function() return true end}
    arg5=0 m.events.MIRROR_TIMER_START(m)
    m.onUpdate(m,2)
    assert(critical==0,"native pause advanced")
    MirrorTimer1.paused=nil
    m.onUpdate(m,2)
    assert(critical==1,"resume did not cross threshold")
    m.events.PLAYER_ENTERING_WORLD(m)
    MirrorTimer1=saved
    arg5=nil
    DFUI.Assist.Alert,DFUI.Assist.SetDangerFlash,PlaySound=alert,flash,sound
    arg1,arg2,arg3,arg4=nil,nil,nil,nil
end)

---------------------------------------------------------------------------
-- 聊天
---------------------------------------------------------------------------
case("10 Shift 点击玩家名插入纯名字",function()
    local shift,visible=1,1
    local typed
    IsShiftKeyDown=function() return shift end
    ChatFrameEditBox=CreateFrame("EditBox","ChatFrameEditBox")
    ChatFrameEditBox.IsVisible=function() return visible end
    ChatFrameEditBox.Insert=function(_,t) typed=typed..t end
    ChatFrameEditBox.GetText=function() return typed end
    local C=DFUI.Tweaks.Chat
    for link,name in pairs({["player:Bob"]="Bob",["player:Alice:99"]="Alice",["player:小明"]="小明"}) do
        typed="/invite "
        assert(C:Click(link,"["..name.."]"))
        same(typed,"/invite "..name)
        typed="hello "
        assert(C:Click(link,"["..name.."]"))
        same(typed,"hello |cffffffff|Hplayer:"..name.."|h["..name.."]|h|r")
    end
    -- 物品链接、未按 Shift 和输入框关闭时交给原版处理。
    typed=""
    assert(not C:Click("item:19019:0:0:0","[雷霆之怒]"))
    shift=nil
    assert(not C:Click("player:Bob","[Bob]"))
    shift,visible=1,nil
    assert(not C:Click("player:Bob","[Bob]"))
    same(typed,"")
    IsShiftKeyDown=noop
end)
case("24 频道缩写可还原，收发密语可区分",function()
    local part=source("modules/chat/chat.lua","    local channelOriginals = {}","    -- 构建 AddMessage Hook")
    local on,off=assert(loadstring(part.."\nreturn AbbreviateChannels,RestoreChannels"))()
    CHAT_GUILD_GET,CHAT_WHISPER_GET,CHAT_WHISPER_INFORM_GET="[公会] %s：","%s悄悄地说：","你悄悄地对%s说："
    on() on()
    same(string.format(CHAT_GUILD_GET,"Bob"),"|r[G]|r Bob|r: ")
    same(string.format(CHAT_WHISPER_GET,"Bob"),"|r[W]|r Bob|r: ")
    same(string.format(CHAT_WHISPER_INFORM_GET,"Bob"),"|r[>W]|r Bob|r: ")
    off()
    same(CHAT_GUILD_GET,"[公会] %s：")
    same(CHAT_WHISPER_GET,"%s悄悄地说：")
    same(CHAT_WHISPER_INFORM_GET,"你悄悄地对%s说：")
    on()
    same(string.format(CHAT_GUILD_GET,"Bob"),"|r[G]|r Bob|r: ","再次开启")
    off() off()
    same(CHAT_GUILD_GET,"[公会] %s：")
end)

---------------------------------------------------------------------------
-- 放弃任务
---------------------------------------------------------------------------
case("13 放弃带任务物品的任务时列出物品",function()
    -- 从已加载的追踪菜单进入，走地图共用的真实选中、身份核对和确认逻辑。
    local N=DFUI.Tweaks
    local q={name="失落的护符",index=1,level=20}
    local selected=1
    local old=pfQuest
    pfQuest=nil
    function IsQuestWatched(i) return i==1 or i==2 end
    function GetNumQuestLogEntries() return 2 end
    function GetQuestLogTitle(i) return i==1 and q.name or "其他任务",20 end
    function GetQuestLogSelection() return selected end
    function SelectQuestLogEntry() end
    local items,shown,prepared
    local texts={ABANDON_QUEST="放弃“%s”？",ABANDON_QUEST_WITH_ITEMS="放弃“%s”？将会摧毁：%s"}
    SetAbandonQuest=function() prepared=true end
    GetAbandonQuestName=function() return "失落的护符" end
    StaticPopup_Show=function(which,a,b) shown=string.format(texts[which],a,b) end
    GetAbandonQuestItems=function() return items end
    N:TrackerAction("abandon",{name="其他任务",index=2})
    assert(not prepared and not shown,"选中项未切换时仍放弃了原任务")
    N:TrackerAction("abandon",q)
    assert(prepared)
    same(shown,"放弃“失落的护符”？")
    items="破损的护符"
    N:TrackerAction("abandon",q)
    same(shown,"放弃“失落的护符”？将会摧毁：破损的护符")
    GetAbandonQuestItems=nil
    N:TrackerAction("abandon",q)
    same(shown,"放弃“失落的护符”？")
    prepared,shown=nil,nil
    local function reindex() pfQuest={questlog={[42]={qlogid=1,title=q.name}}} end
    reindex()
    N:TrackerAction("abandon",q)
    assert(not prepared and not shown,"追踪菜单打开后身份已变化")
    selected,pfQuest=2,nil
    function SelectQuestLogEntry(i) selected=i reindex() end
    N:TrackerAction("abandon",q)
    assert(selected==1 and not prepared and not shown,"切换任务期间身份已变化")
    q.id=42
    N:TrackerAction("abandon",q)
    assert(prepared and shown,"刷新任务身份后未恢复")
    local count,pushable,push=GetNumPartyMembers,GetQuestLogPushable,QuestLogPushQuest
    local shared=0
    function GetNumPartyMembers() return 1 end
    function GetQuestLogPushable() return true end
    function QuestLogPushQuest() shared=shared+1 end
    q.id=nil
    N:TrackerAction("share",q)
    assert(shared==0,"旧任务菜单仍能共享新任务")
    q.id=42
    N:TrackerAction("share",q)
    assert(shared==1)
    GetNumPartyMembers,GetQuestLogPushable,QuestLogPushQuest=count,pushable,push
    pfQuest=old
end)

---------------------------------------------------------------------------
-- 学会法术后替换动作条
---------------------------------------------------------------------------
case("14 只替换学习前最高等级的按钮",function()
    local book={{"治疗术","等级 1"},{"治疗术","等级 2"},{"治疗术","等级 3"},{"惩击","等级 1"}}
    local bar,cursor={[1]=3,[2]=1,[3]=4,[4]=3},nil
    BOOKTYPE_SPELL="spell"
    GetNumSpellTabs=function() return 1 end
    GetSpellTabInfo=function() return "神圣","",0,table.getn(book) end
    GetSpellName=function(i) if book[i] then return book[i][1],book[i][2] end end
    HasAction=function(b) return bar[b] and 1 end
    GetActionText=noop
    PickupSpell=function(i) cursor=i end
    PlaceAction=function(b) bar[b],cursor=cursor,bar[b] end
    CursorHasSpell=function() return cursor end
    CursorHasItem=noop
    ClearCursor=function() cursor=nil end
    UnitAffectingCombat=noop
    local scanner=DFUI_Libs.libtipscan:GetScanner("DFUIAssistLearn")
    scanner.SetAction=function(self,b) self.b=b end
    scanner.GetLine=function(self) local s=book[bar[self.b]] return s[1],s[2] end
    local m=DFUI.Assist.modules.autoLearnReplace
    DFUI.tempDB.Assist.enabled,DFUI.tempDB.Assist.masterOn=true,true
    DFUI:SetTempDB("Assist","autoLearnReplace",true)
    m:load()
    table.insert(book,{"治疗术","等级 4"})
    m.events.LEARNED_SPELL_IN_TAB(m)
    same(book[bar[1]][2],"等级 4","原最高等级的按钮")
    same(book[bar[4]][2],"等级 4","另一个原最高等级的按钮")
    same(book[bar[2]][2],"等级 1","玩家特意放的低等级按钮")
    same(book[bar[3]][1],"惩击")
    table.insert(book,{"治疗术","等级 5"})
    m.events.LEARNED_SPELL_IN_TAB(m)
    same(book[bar[1]][2],"等级 5","再次学习后的按钮")
    same(book[bar[2]][2],"等级 1","再次学习后的低等级按钮")
    local function learn(n)
        table.insert(book,{"治疗术","等级 "..n})
        m.events.LEARNED_SPELL_IN_TAB(m)
    end
    DFUI:SetTempDB("Assist","autoLearnReplace",false)
    table.insert(book,{"治疗术","等级 6"})
    DFUI:SetTempDB("Assist","autoLearnReplace",true)
    bar[4]=7
    learn(7)
    same(bar[1],6,"停用期间保留的低级法术")
    same(bar[4],8,"恢复后新基准")
    UnitAffectingCombat=function() return true end
    learn(8)
    UnitAffectingCombat=noop
    same(bar[4],8,"战斗期间不写入")
    m.events.PLAYER_REGEN_ENABLED(m)
    bar[1]=9
    learn(9)
    same(bar[4],8,"战斗中漏学后原低级法术")
    same(bar[1],10,"脱战后新基准")
    cursor=4
    learn(10)
    same(cursor,4,"不清除玩家光标")
    same(bar[1],10,"不覆盖原按钮")
    cursor=nil
    bar[1]=11
    PickupSpell=noop
    learn(11)
    same(bar[1],11,"拾取失败不写入")
    bar[1]=12
    PickupSpell=function(i) cursor=i end
    PlaceAction=noop
    learn(12)
    same(bar[1],12,"放置失败保留原按钮")
    same(cursor,nil,"回收本次拾取的技能")
    DFUI:SetTempDB("Assist","autoLearnReplace",false)
end)

---------------------------------------------------------------------------
-- 自动攻击、自动接任务
---------------------------------------------------------------------------
case("25 只自动攻击战斗中的敌对目标",function()
    local target,attacks={},0
    UnitExists=function() return 1 end
    UnitIsDeadOrGhost=noop
    UnitCanAttack=function() return 1 end
    UnitAffectingCombat=function(u) return u=="player" and 1 or target.combat end
    UnitIsEnemy=function() return target.enemy end
    AttackTarget=function() attacks=attacks+1 end
    DFUI.Assist.IsMounted=noop
    local m=DFUI.Assist.modules.autoAttack
    local function switch(enemy,combat)
        target={enemy=enemy,combat=combat}
        attacks=0
        advance(1)
        m.events.PLAYER_TARGET_CHANGED(m)
        return attacks
    end
    same(switch(nil,1),0,"战斗中的中立目标")
    same(switch(nil,nil),0,"中立目标")
    same(switch(1,nil),0,"未进战斗的敌对目标")
    same(switch(1,1),1,"战斗中的敌对目标")
    -- 右键姓名板是明确操作，中立目标照旧开打。
    target,attacks={},0
    advance(1)
    DFUI.Assist.EnsureAttack()
    same(attacks,1,"右键姓名板攻击中立目标")
end)
case("26 只自动接受 NPC 的任务",function()
    local giver,accepted
    UnitExists=function(u) return u=="npc" and giver and 1 end
    UnitIsPlayer=function(u) return u=="npc" and giver=="player" and 1 end
    AcceptQuest=function() accepted=true end
    IsAltKeyDown=noop
    local m=DFUI.Assist.modules.autoQuestAccept
    local function detail(who) giver,accepted=who,false m.events.QUEST_DETAIL(m) return accepted end
    same(detail("npc"),true,"NPC 的任务")
    same(detail("player"),false,"队友共享的任务")
    same(detail(nil),false,"物品触发的任务")
end)

---------------------------------------------------------------------------
-- 窗口排位。框体按锚点计算边界。
---------------------------------------------------------------------------
do
    local create,screen=CreateFrame,1366
    local function geometry(f)
        local function anchor(self)
            local p=self.points.TOPLEFT
            if not p then return 0,0 end
            local rel=p[2]
            if type(rel)=="string" then rel=_G[rel] end
            local right=string.find(p[3],"RIGHT") and rel:GetRight() or rel:GetLeft()
            local top=string.find(p[3],"BOTTOM") and 0 or rel:GetTop()
            return right+(p[4] or 0),top+(p[5] or 0)
        end
        function f:GetLeft() if self.atX then return self.atX end local x=anchor(self) return x end
        function f:GetTop() if self.atY then return self.atY end local _,y=anchor(self) return y end
        function f:GetRight() return self:GetLeft()+self:GetWidth() end
        function f:GetBottom() return self:GetTop()-self:GetHeight() end
        return f
    end
    function CreateFrame(kind,name,parent) return geometry(create(kind,name,parent)) end
    function UIParent:GetLeft() return 0 end
    function UIParent:GetRight() return screen end
    function UIParent:GetWidth() return screen end
    function UIParent:GetTop() return 768 end
    function UIParent:GetBottom() return 0 end

    -- 1.12.1 UIParent.lua 的左、中面板管理，保留先 Show 再定位等顺序。没有
    -- UpdateUIPanelPositions 和 GetUIPanel。
    local function native()
        UpdateUIPanelPositions,GetUIPanel=nil,nil
        UIParent.left,UIParent.center,UIParent.doublewide,UIParent.right=nil,nil,nil,nil
        UIParent.updatingPanels=nil
        function GetLeftFrame() return UIParent.left end
        function GetCenterFrame() return UIParent.center end
        function SetLeftFrame(f)
            local old=UIParent.left
            UIParent.left=f
            if old then old:Hide() end
            if f then f:SetPoint("TOPLEFT","UIParent","TOPLEFT",0,-104) f:Show() end
        end
        function SetCenterFrame(f)
            local old=UIParent.center
            UIParent.center=f
            if old then old:Hide() end
            if f then f:Show() f:SetPoint("TOPLEFT","UIParent","TOPLEFT",384,-104) end
        end
        function MovePanelToLeft()
            SetLeftFrame(nil)
            UIParent.center:SetPoint("TOPLEFT","UIParent","TOPLEFT",0,-104)
            UIParent.left,UIParent.center=UIParent.center,nil
        end
        function MovePanelToCenter()
            SetCenterFrame(nil)
            UIParent.left:SetPoint("TOPLEFT","UIParent","TOPLEFT",384,-104)
            UIParent.center,UIParent.left=UIParent.left,nil
        end
        function HideUIPanel(f)
            if f==UIParent.center then SetCenterFrame(nil)
            elseif f==UIParent.left then if UIParent.center then MovePanelToLeft() else SetLeftFrame(nil) end
            else f:Hide() end
        end
        SetDoublewideFrame=noop
    end
    -- 有 UpdateUIPanelPositions 的客户端：由它统一重排，GetUIPanel 查询各位置。
    local function managed()
        native()
        GetLeftFrame,GetCenterFrame=nil,nil
        function GetUIPanel(area) return UIParent[area] end
        function UpdateUIPanelPositions()
            if UIParent.left then UIParent.left:SetPoint("TOPLEFT","UIParent","TOPLEFT",0,-104) end
            if UIParent.center then UIParent.center:SetPoint("TOPLEFT","UIParent","TOPLEFT",384,-104) end
        end
        for _,name in ipairs({"SetLeftFrame","SetCenterFrame","MovePanelToLeft","MovePanelToCenter"}) do
            local old=_G[name]
            _G[name]=function(f) old(f) UpdateUIPanelPositions() end
        end
    end
    local function window(name)
        local f=CreateFrame("Frame",name,UIParent)
        f:SetWidth(384)
        f:Hide()
        return f
    end

    -- 每种客户端各加载一次。FollowUIPanel 的挂接状态是文件级变量，所以重新加载 paperdoll.lua。
    for _,client in ipairs({{"1.12 原版函数",native},{"有 UpdateUIPanelPositions",managed}}) do
        local name,setup=client[1],client[2]
        case("8 面板跟随原生窗位置："..name,function()
            setup()
            dofile("modules/panels/paperdoll.lua")
            local first,second=window("TestLeft"),window("TestSecond")
            local panel=CreateFrame("Frame",nil,UIParent)
            UIPanelWindows={TestLeft={area="left",pushable=1},TestSecond={area="left",pushable=3}}
            DFUI.FollowUIPanel(panel,second,384,0)
            SetLeftFrame(first)
            SetCenterFrame(second)
            same(panel:GetLeft(),384,"打开在中间位置时")
            HideUIPanel(first)
            same(panel:GetLeft(),0,"左侧窗口关闭后")
            HideUIPanel(second)
        end)
        case("8 任务日志恢复手动落点："..name,function()
            setup()
            local log=window("QuestLogFrame")
            for _,key in ipairs({"QuestLogFrameCloseButton","QuestLogTitleText","QuestLogFrameAbandonButton",
                "QuestFramePushQuestButton","QuestFrameExitButton"}) do CreateFrame("Button",key,log) end
            log.GetRegions=noop
            local drag
            local set=DFUI.SetPanelDrag
            DFUI.SetPanelDrag=function(f,handle,fn) drag=handle return set(f,handle,fn) end
            local ok,err=pcall(run,"QuestLog")
            DFUI.SetPanelDrag=set
            assert(ok,err)
            SetLeftFrame(log)
            call(drag,"OnDragStart")
            log.atX,log.atY=155,620
            call(drag,"OnDragStop")
            log.atX,log.atY=nil,nil
            local other=window("TestOther")
            MovePanelToCenter()
            SetLeftFrame(other)
            same(log:GetLeft(),155,"另一个窗口打开后")
            HideUIPanel(other)
            same(log:GetLeft(),155,"另一个窗口关闭后")
            HideUIPanel(log)
            SetLeftFrame(other)
            SetCenterFrame(log)
            same(log:GetLeft(),155,"在中间位置重新打开后")
            same(log:GetTop(),620)
        end)
        case("8 试穿清单避让相邻窗口和屏幕边："..name,function()
            setup()
            GetInventoryItemLink,GetItemInfo,MouseIsOver=noop,noop,noop
            DFUI_CLASS_ICON_COORDS=DFUI_CLASS_ICON_COORDS or {MAGE={0,1,0,1}}
            local root=window("DressUpFrame")
            for _,key in ipairs({"TitleText","Portrait","DescriptionText","ResetButton","CancelButton","CloseButton"}) do
                CreateFrame("Button","DressUpFrame"..key,root)
            end
            local model=CreateFrame("DressUpModel","DressUpModel",root)
            CreateFrame("Button","DressUpModelRotateLeftButton",model)
            CreateFrame("Button","DressUpModelRotateRightButton",model)
            model.TryOn,model.Dress=noop,noop
            model.GetFacing=function() return 0 end
            screen=1366
            run("DressUp")
            local side=DFUI_DressUpDetails
            SetLeftFrame(root)
            assert(side:IsShown() and side.points.TOPLEFT,"单独打开时清单应在窗口右侧")
            local other=window("TestOther")
            SetCenterFrame(other)
            assert(not side:IsShown(),"清单挡住中间位置的窗口")
            HideUIPanel(other)
            assert(side:IsShown() and side.points.TOPLEFT,"相邻窗口关闭后清单未恢复")
            HideUIPanel(root)
            -- 4:3 屏幕，打开在中间位置时右侧放不下清单。
            screen=1024
            SetLeftFrame(other)
            SetCenterFrame(root)
            assert(not side:IsShown() or side:GetRight()<=screen,
                "清单右边缘 "..side:GetRight().." 超出屏幕宽 "..screen)
            HideUIPanel(other)
            assert(side:IsShown() and side:GetRight()<=screen,"移回左侧后清单未恢复")
            HideUIPanel(root)
            screen=1366
        end)
    end
end

local failed,passed=getResult()
if table.getn(failed)>0 then error(table.getn(failed).." 个用例失败，"..passed.." 个通过",0) end
log("PASS: "..passed.." 个用例，投骰、拾取窗口、呼吸、聊天、任务、动作条、自动攻击和面板排位 "..GetLocale())
