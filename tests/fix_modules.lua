-- 在仓库根目录用 Lua 5.0.3 运行，参数为语言，例如：lua tests/fix_modules.lua zhCN
-- 覆盖动作条、菜单、微型菜单、聊天网址、低血量提示、自动释放和投骰统计的行为。
-- 各用例互不中断，最后汇总失败项。
local log=print
local function read(file)
    local handle=assert(io.open(file,"r"))
    local text=handle:read("*a")
    handle:close()
    return text
end
local function source(file,first,last)
    local text=read(file)
    local start=assert(string.find(text,first,1,true),first)
    local stop=assert(string.find(text,last,start+1,true),last)
    return string.sub(text,start,stop-1)
end

-- 带显隐、透明度、锚点和事件状态的框体。加载插件前替换 CreateFrame。
local frames={}
local function enrich(f,kind,parent)
    f.kind,f.parent,f.events,f.shown,f.alpha,f.points=kind,parent,{},true,1,{}
    function f:RegisterEvent(e) self.events[e]=true end
    function f:UnregisterEvent(e) self.events[e]=nil end
    function f:UnregisterAllEvents() self.events={} end
    function f:Show()
        if self.shown then return end
        self.shown=true
        if self._scripts.OnShow then local old=this this=self self._scripts.OnShow() this=old end
    end
    function f:Hide()
        if not self.shown then return end
        self.shown=false
        if self._scripts.OnHide then local old=this this=self self._scripts.OnHide() this=old end
    end
    function f:IsShown() return self.shown end
    f.IsVisible=f.IsShown
    function f:SetAlpha(v) self.alpha=v end
    function f:GetAlpha() return self.alpha end
    function f:EnableMouse(v) self.mouse=v end
    function f:ClearAllPoints() self.points={} end
    function f:SetPoint(...) self.points[arg[1]]=arg end
    function f:SetParent(p) self.parent=p end
    function f:GetParent() return self.parent end
    function f:SetWidth(v) self.width=v end
    function f:GetWidth() return self.width or 0 end
    function f:SetHeight(v) self.height=v end
    function f:GetHeight() return self.height or 0 end
    function f:GetFrameLevel() return 1 end
    function f:GetScale() return 1 end
    f.GetEffectiveScale=f.GetScale
    function f:SetText(v) self.content=v end
    function f:GetText() return self.content or "" end
    function f:GetStringWidth() return 50 end
    function f:GetFont() return "Fonts/FRIZQT__.TTF",12,"" end
    function f:SetGradientAlpha(...) self.gradient=arg end
    function f:CreateTexture(name) return CreateFrame("Texture",name,self) end
    function f:CreateFontString(name) return CreateFrame("FontString",name,self) end
    for _,state in ipairs({"Normal","Pushed","Highlight","Checked"}) do
        local key="art"..state
        f["Get"..state.."Texture"]=function(self)
            if not rawget(self,key) then rawset(self,key,CreateFrame("Texture",nil,self)) end
            return rawget(self,key)
        end
    end
    return f
end
function FIX_TRACK_FRAMES()
    local create=CreateFrame
    function CreateFrame(kind,name,parent)
        local f=enrich(create(kind,name),kind,parent)
        table.insert(frames,f)
        return f
    end
    UIParent=CreateFrame("Frame","UIParent")
    GameTooltip=CreateFrame("GameTooltip","GameTooltip")
end
-- 复用 native.lua 的接口替身和 TOC 加载流程，不运行其中的用例。
local prefix=source("tests/native.lua","local log=print","for line in io.lines(")
local loader=source("tests/native.lua","for line in io.lines(","local N=DFUI.Tweaks")
assert(loadstring(prefix.."\nFIX_TRACK_FRAMES()\n"..loader))()
FIX_TRACK_FRAMES=nil
DFUI:InitTempDB()

local now,level=100,60
function GetTime() return now end
function UnitLevel() return level end
local function make(names)
    for name in string.gfind(names,"%S+") do
        if not rawget(_G,name) then CreateFrame("Frame",name) end
    end
end
local function run(name)
    local fn=DFUI.modules[name].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
local function call(f,script,a1,a2)
    local oldThis,old1,old2=this,arg1,arg2
    this,arg1,arg2=f,a1,a2
    f:GetScript(script)()
    this,arg1,arg2=oldThis,old1,old2
end
-- 按创建顺序派发，与客户端按注册顺序派发一致。only 限定从第几个框体开始。
local function fire(e,a1,from)
    event=e
    for i=from or 1,table.getn(frames) do
        local f=frames[i]
        if f.events[e] and f:GetScript("OnEvent") then call(f,"OnEvent",a1) end
    end
end
local function count() return table.getn(frames) end

local failed,passed={},0
local function case(name,fn)
    local ok,err=pcall(fn)
    if ok then passed=passed+1
    else
        table.insert(failed,name)
        log("FAIL: "..name.." -> "..tostring(err))
    end
end

---------------------------------------------------------------------------
-- 动作条、经验声望条、血球
---------------------------------------------------------------------------
make("MainMenuBar MainMenuBarArtFrame PetActionBarFrame SlidingActionBarTexture0 SlidingActionBarTexture1 "
    .."BonusActionBarTexture0 BonusActionBarTexture1 ShapeshiftBarLeft ShapeshiftBarMiddle ShapeshiftBarRight "
    .."ShapeshiftBarFrame ActionBarDownButton ActionBarUpButton MainMenuBarPageNumber MultiBarBottomLeft "
    .."MultiBarBottomRight MultiBarLeft MultiBarRight BonusActionBarFrame ExhaustionTick Minimap "
    .."MainMenuBarPerformanceBarFrame MainMenuExpBar ReputationWatchBar")
for _,name in ipairs({"Action","BonusAction","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","Shapeshift","PetAction"}) do
    for i=1,12 do make(name.."Button"..i) _G[name.."Button"..i].DFUI_BorderOverlay=false end
end
UIPARENT_MANAGED_FRAME_POSITIONS={}
GetBindingKey,GetActionText,GetPetActionInfo,GetShapeshiftFormInfo=noop,noop,noop,noop
ActionButton_GetPagedID=function() return 1 end
ActionButton_Update,ShapeshiftBar_UpdateState,PetActionBar_Update=noop,noop,noop
local offset=0
function GetBonusBarOffset() return offset end
UnitXP,UnitXPMax=function() return 0 end,function() return 100 end
GetXPExhaustion,GetWatchedFactionInfo=noop,noop
GetNumFactions=function() return 0 end
UnitPowerType=function() return 0 end
UnitMana,UnitManaMax=function() return 50 end,function() return 100 end
local hp,dead,maxHP=100,false,100
UnitHealth,UnitHealthMax=function() return hp end,function() return maxHP end
UnitIsDeadOrGhost=function() return dead end
UnitIsGhost=noop

-- 与原生 ReputationWatchBar_Update 在满级且未追踪声望时的处理一致。
local function nativeMaxLevel()
    MainMenuExpBar:Hide()
    MainMenuBarMaxLevelBar:Show()
end
local function maxLevelBar(name)
    MainMenuBarMaxLevelBar=nil
    local from=count()+1
    run(name)
    fire("PLAYER_ENTERING_WORLD",nil,from)
    make("MainMenuBarMaxLevelBar")
    from=count()+1
    run(name)
    fire("PLAYER_ENTERING_WORLD",nil,from)
    assert(not MainMenuBarMaxLevelBar:IsShown(),"满级条在进入世界后仍显示")
    nativeMaxLevel()
    assert(not MainMenuBarMaxLevelBar:IsShown(),"原生声望条刷新后满级条重新显示")
end
case("1 满级条：只启用 Xprep",function() maxLevelBar("Xprep") end)
case("1 满级条：只启用 Bars",function() maxLevelBar("Bars") end)
case("14 升到 60 级时以事件参数隐藏经验条",function()
    local was=level
    level=59
    local from=count()+1
    run("Xprep")
    fire("PLAYER_ENTERING_WORLD",nil,from)
    assert(DFUI.xpBar:IsShown(),"59 级时经验条应显示")
    -- UnitLevel 此时仍返回 59。
    fire("PLAYER_LEVEL_UP",60,from)
    assert(not DFUI.xpBar:IsShown(),"升到 60 级后经验条仍显示")
    level=was
end)

case("6 血球锚定到 DFUI 动作条",function()
    DFUI_ActionBar=nil
    local from=count()+1
    run("Bars")
    run("Orbs")
    assert(DFUI_HealthOrb.points.RIGHT[2]==MainMenuBar)
    fire("PLAYER_ENTERING_WORLD",nil,from)
    assert(DFUI_ActionBar and DFUI_HealthOrb.points.RIGHT[2]==DFUI_ActionBar,"血球未锚定到 DFUI_ActionBar")
    assert(DFUI_ManaOrb.points.LEFT[2]==DFUI_ActionBar,"蓝球未锚定到 DFUI_ActionBar")
    DFUI:SetTempDB("Orbs","orbXOffset",7)
    assert(DFUI_HealthOrb.points.RIGHT[2]==DFUI_ActionBar and DFUI_HealthOrb.points.RIGHT[4]==52)
end)
case("翻页按钮换边和登录后沿用已保存的距离，缩放同时作用于箭头和页码",function()
    local d=DFUI.tempDB.Bars
    local swap,x,scale=d.pagingSwap,d.pagingX,d.pagingScale
    local function at(left,distance)
        local point=DFUI_PagingContainer.points[left and "RIGHT" or "LEFT"]
        assert(point and point[2]==(left and ActionButton1 or ActionButton12)
            and point[4]==(left and -distance or distance),"翻页按钮距离 "..tostring(point and point[4]))
    end
    DFUI:SetTempDB("Bars","pagingX",60)
    DFUI:SetTempDB("Bars","pagingSwap",false) at(false,60)
    DFUI:SetTempDB("Bars","pagingSwap",true) at(true,60)
    for _,left in ipairs({true,false}) do
        d.pagingSwap,d.pagingX=left,100
        local from=count()+1
        run("Bars")
        fire("PLAYER_ENTERING_WORLD",nil,from)
        at(left,100)
    end
    for _,f in ipairs({ActionBarUpButton,ActionBarDownButton,MainMenuBarPageNumber}) do
        assert(f:GetParent()==DFUI_PagingContainer,"翻页箭头或页码不随容器缩放")
    end
    assert(math.abs(ActionBarUpButton:GetWidth()*DFUI.defaults.Bars.pagingScale[1]-25)<.001)
    DFUI:SetTempDB("Bars","pagingSwap",swap)
    DFUI:SetTempDB("Bars","pagingX",x)
    DFUI:SetTempDB("Bars","pagingScale",scale)
end)
case("血球同帧低谷可见，回升、死亡、无最大值和隐藏后停用脉冲",function()
    local orb=DFUI_HealthOrb
    local db=DFUI.tempDB.Orbs
    local was=db.showOrbs
    DFUI:SetTempDB("Orbs","showOrbs",true)
    local driver
    for _,f in ipairs(frames) do
        if f.events.UNIT_FOCUS and f.events.UNIT_HEALTH then driver=f end
    end
    local function health(value)
        hp=value
        event="UNIT_HEALTH"
        call(driver,"OnEvent","player")
    end
    health(80) health(15) health(65)
    assert(orb.lowGlow:IsShown() and driver:GetScript("OnUpdate"))
    now=now+.5
    call(driver,"OnUpdate",.5)
    assert(not orb.lowGlow:IsShown() and not driver:GetScript("OnUpdate"))
    health(15)
    dead=true health(0)
    assert(not orb.lowGlow:IsShown() and not driver:GetScript("OnUpdate"))
    dead=false maxHP=0 health(0)
    assert(not orb.lowGlow:IsShown())
    maxHP=100 health(15)
    assert(orb.lowGlow:IsShown())
    event="PLAYER_DEAD" call(driver,"OnEvent")
    health(15)
    assert(not orb.lowGlow:IsShown() and string.find(orb.tipValue,"^0 / 100 "),"死亡后血球读取了过期生命值")
    event="PLAYER_ALIVE" call(driver,"OnEvent")
    assert(orb.lowGlow:IsShown() and string.find(orb.tipValue,"^15 / 100 "),"复活后血球未恢复")
    DFUI:SetTempDB("Orbs","showOrbs",false)
    health(10)
    assert(not orb.lowGlow:IsShown() and not driver:GetScript("OnUpdate"))
    hp=100
    DFUI:SetTempDB("Orbs","showOrbs",was)
end)

case("4 姿态条与主条透明度",function()
    local function check(main,bonus,why)
        for i=1,12 do
            assert(_G["ActionButton"..i].alpha==main,why.."："..tostring(_G["ActionButton"..i].alpha))
            assert(_G["BonusActionButton"..i].alpha==bonus,why)
        end
    end
    DFUI:SetTempDB("Bars","mainBarAlpha",.4)
    check(.4,.4,"普通状态应用设置")
    offset=1 fire("UPDATE_BONUS_ACTIONBAR")
    check(0,.4,"进入姿态时隐藏主条")
    DFUI:SetTempDB("Bars","mainBarAlpha",.6)
    check(0,.6,"姿态期间修改透明度")
    offset=0 fire("UPDATE_BONUS_ACTIONBAR")
    check(.6,.6,"离开姿态时恢复设置值")
    IsAddOnLoaded=function(name) return name=="Immersion" end
    local from=count()+1
    run("Bars")
    fire("PLAYER_ENTERING_WORLD",nil,from)
    ActionButton1:SetAlpha(.2)
    fire("UPDATE_BONUS_ACTIONBAR",nil,from)
    IsAddOnLoaded=noop
    assert(ActionButton1.alpha==.2,"Immersion 加载时仍强制透明度")
end)

case("5 定位事件框体只创建一次",function()
    -- 有自定义位置的动作条不参与自动定位。
    DFUI_FRAMEPOS.MultiBarBottomRight=nil
    local before=count()
    for i=1,10 do
        DFUI:SetTempDB("Bars","multiBarOneShow",math.mod(i,2)==1)
        DFUI:SetTempDB("Bars","multiBarTwoShow",math.mod(i,2)==1)
    end
    assert(count()==before,"新增框体 "..(count()-before).." 个")
    -- 第二条直接跟随第一条的显隐，且 CVAR_UPDATE 一秒后仍会重新定位。
    assert(MultiBarBottomRight.points.BOTTOM[2]==DFUI.actionBarFrame)
    DFUI:SetTempDBNoCallback("Bars","multiBarOneShow",true)
    local from
    for i,f in ipairs(frames) do if f.events.CVAR_UPDATE then from=i end end
    fire("CVAR_UPDATE",nil,from)
    call(frames[from],"OnUpdate",.5)
    assert(MultiBarBottomRight.points.BOTTOM[2]==DFUI.actionBarFrame)
    call(frames[from],"OnUpdate",.6)
    assert(MultiBarBottomRight.points.BOTTOM[2]==MultiBarBottomLeft,"CVAR_UPDATE 后未重新定位")
    assert(not frames[from]:GetScript("OnUpdate"))
    DFUI:SetTempDB("Bars","multiBarOneShow",false)
end)

case("5 进入世界时原生开关不影响动作条定位",function()
    DFUI_FRAMEPOS.MultiBarBottomRight,DFUI_FRAMEPOS.DFUI_PetBar,DFUI_FRAMEPOS.DFUI_ShapeshiftBar=nil,nil,nil
    local from
    for i,f in ipairs(frames) do if f.events.CVAR_UPDATE then from=i end end
    -- 原生 UIParent 每次进入世界都用游戏保存的开关覆盖这四个全局变量。
    local function world(...)
        SHOW_MULTI_ACTIONBAR_1,SHOW_MULTI_ACTIONBAR_2,SHOW_MULTI_ACTIONBAR_3,SHOW_MULTI_ACTIONBAR_4=unpack(arg,1,4)
        MultiActionBar_Update()
        fire("CVAR_UPDATE",nil,from)
        call(frames[from],"OnUpdate",1.1)
    end
    local main,one,two,pet=DFUI.actionBarFrame,MultiBarBottomLeft,MultiBarBottomRight,DFUI.newPetBar
    for _,t in ipairs({{true,true,one,two},{true,false,one,one},{false,true,main,two},{false,false,main,main}}) do
        DFUI:SetTempDB("Bars","multiBarOneShow",t[1])
        DFUI:SetTempDB("Bars","multiBarTwoShow",t[2])
        for state=0,2 do
            if state==1 then world() elseif state==2 then world(1,1,1,1) end
            local why=tostring(t[1]).."/"..tostring(t[2]).."，原生状态 "..state
            assert(one:IsShown()==t[1] and two:IsShown()==t[2],why.." 显隐")
            assert(two.points.BOTTOM[2]==t[3],why.." 多功能条 2 的位置")
            assert(pet.points.BOTTOM[2]==t[4],why.." 宠物条的位置")
            assert(DFUI.newShapeshiftBar.points.BOTTOM[2]==pet,why.." 姿态条的位置")
        end
    end
    -- 覆盖之后再改另一条的设置，也按 DFUI 设置定位。
    DFUI:SetTempDB("Bars","multiBarOneShow",true)
    world()
    DFUI:SetTempDB("Bars","multiBarTwoShow",true)
    assert(two.points.BOTTOM[2]==one and pet.points.BOTTOM[2]==two)
    DFUI:SetTempDB("Bars","multiBarOneShow",false)
    DFUI:SetTempDB("Bars","multiBarTwoShow",false)
end)

---------------------------------------------------------------------------
-- 游戏菜单
---------------------------------------------------------------------------
make("GameMenuFrame OptionsFrame OptionsFrameCancel")
OptionsFrame:Hide()
local state,calls
function OptionsFrameCancel:Click() table.insert(calls,"options") OptionsFrame:Hide() end
local function step(name)
    return function()
        table.insert(calls,name)
        local hit=state[name]
        state[name]=nil
        return hit
    end
end
StaticPopup_EscapePressed,CloseMenus,CloseAllWindows=step("popup"),step("menus"),step("windows")
SpellStopCasting,SpellStopTargeting=step("cast"),step("aim")
UnitExists=function(unit) return unit=="target" and state.target end
ClearTarget=step("target")
UpdateMicroButtons,PlaySound,ShowUIPanel=noop,noop,noop
run("Menu")
local menu=DFUI.menuframe
local function escape(active,clicked)
    state,calls=active,{}
    ToggleGameMenu(clicked)
    return table.concat(calls,",")
end
case("2 ESC 按原生顺序逐级处理",function()
    local function all() return {popup=1,menus=1,cast=1,aim=1,windows=1,target=1} end
    local s=all()
    local want={"popup","popup,menus","popup,menus,cast","popup,menus,cast,aim",
        "popup,menus,cast,aim,windows","popup,menus,cast,aim,windows,target"}
    for i,expected in ipairs(want) do
        local got=escape(s)
        assert(got==expected and not menu:IsShown(),"第 "..i.." 次按键："..got)
    end
    assert(escape(s)=="popup,menus,cast,aim,windows" and menu:IsShown())
    assert(escape(all())=="popup")
    menu:Show()
    assert(escape({cast=1})=="popup" and not menu:IsShown() and state.cast,"关闭菜单时打断了读条")
    OptionsFrame:Show()
    assert(escape({cast=1})=="popup,options" and not OptionsFrame:IsShown() and not menu:IsShown())
end)
case("2 微型菜单按钮直接开关菜单",function()
    menu:Hide()
    local got=escape({popup=1,cast=1,aim=1,target=1,windows=1},1)
    assert(got=="menus,windows" and menu:IsShown(),got)
    assert(state.cast and state.aim and state.target)
    assert(escape({cast=1},1)=="" and not menu:IsShown())
end)
case("3 商城函数不存在时点击捐赠奖励",function()
    local button
    for _,f in ipairs(frames) do
        if f.kind=="Button" and rawget(f,"text") and f.text:GetText()==DFUI.L("捐赠奖励") then button=f end
    end
    assert(button,"找不到捐赠奖励按钮")
    ShopFrame_Toggle=nil
    menu:Show()
    call(button,"OnClick")
    assert(not menu:IsShown())
    local opened=0
    ShopFrame_Toggle=function() opened=opened+1 end
    call(button,"OnClick")
    assert(opened==1)
end)

---------------------------------------------------------------------------
-- 微型菜单
---------------------------------------------------------------------------
make("CharacterMicroButton SpellbookMicroButton TalentMicroButton QuestLogMicroButton SocialsMicroButton "
    .."WorldMapMicroButton MainMenuMicroButton HelpMicroButton FramerateLabel FramerateText")
ToggleFramerate=function() if FramerateLabel:IsShown() then FramerateLabel:Hide() else FramerateLabel:Show() end end
GetNetStats=function() return 0,0,50 end
GetFramerate=function() return 60 end
FramerateLabel:Hide()
level=9
local microFrom=count()+1
run("Micro")
case("8 升到 10 级时以事件参数解锁天赋按钮",function()
    assert(DFUI.MicroTalentLocked() and DFUILowLevelTalentsButton:IsShown())
    fire("PLAYER_ENTERING_WORLD",nil,microFrom)
    assert(DFUILowLevelTalentsButton:IsShown(),"进入世界时应按 UnitLevel 判断")
    fire("PLAYER_LEVEL_UP",9,microFrom)
    assert(DFUILowLevelTalentsButton:IsShown())
    -- UnitLevel 此时仍返回 9。
    fire("PLAYER_LEVEL_UP",10,microFrom)
    assert(not DFUILowLevelTalentsButton:IsShown() and TalentMicroButton:IsShown(),"天赋按钮仍为锁定状态")
    level=60
end)
case("7 帧率开关复用计时框体",function()
    local before=count()
    for i=1,6 do
        ToggleFramerate()
        now=now+1
        for j=microFrom,count() do
            local f=frames[j]
            if f:GetScript("OnUpdate") and f~=DFUI_NetStatsFrame and f~=DFUI_LatencyIndicator then call(f,"OnUpdate",.1) end
        end
        assert(DFUI_NetStatsFrame:IsShown()==FramerateLabel:IsShown(),"第 "..i.." 次切换后显示状态不一致")
    end
    assert(count()==before,"新增框体 "..(count()-before).." 个")
end)

---------------------------------------------------------------------------
-- 聊天网址。识别函数是模块内的局部函数，取出原代码段执行。
---------------------------------------------------------------------------
case("9 网址识别",function()
    local body=source("modules/chat/chat.lua","    local urlPatterns = {","    -- SetItemRef Hook")
    local handle=assert(loadstring(body.."\nreturn HandleURLs"))()
    for _,url in ipairs({"a.b.com","a.b.c.com","wiki.turtle-wow.org/x","wiki.turtle-wow.org","www.example.com",
        "https://a.b/c","turtle.org/x","me@example.com","127.0.0.1","127.0.0.1:8080","host.example.com:3724"}) do
        assert(string.find(handle("看 "..url.." 吧"),"|Hurl:"..url.."|h",1,true),"未识别 "..url)
    end
    for _,text in ipairs({"1.18.1","12.5.3","a.b.c","e.g.x","v1.2.3,","v1.2.3","1.18.1版本","wait...what","hello."}) do
        assert(handle("看 "..text.." 吧")=="看 "..text.." 吧","误识别 "..text)
    end
end)

---------------------------------------------------------------------------
-- 低血量红框
---------------------------------------------------------------------------
make("UIErrorsFrame QuestTimerFrame")
UIParent_ManageFramePositions,SetCVar=noop,noop
DFUI_Libs.libnameplate.WatchVisibility=noop
run("Ui")
local function glow(value)
    hp,now=value,now+1
    DFUI.lowHpWarnFrame.pulseTime=0
    call(DFUI.healthCheckFrame,"OnUpdate",0)
    return DFUI.lowHpWarnFrame.textures[1].gradient[9]
end
case("10 死亡或灵魂状态不显示低血量红框",function()
    DFUI:SetTempDB("Ui","lowHpThreshold",70)
    glow(30) assert(DFUI.lowHpWarnFrame:IsShown())
    dead=true
    glow(0) assert(not DFUI.lowHpWarnFrame:IsShown(),"死亡后仍显示")
    glow(1) assert(not DFUI.lowHpWarnFrame:IsShown(),"灵魂状态仍显示")
    dead=false
    glow(30) assert(DFUI.lowHpWarnFrame:IsShown())
    glow(71) assert(not DFUI.lowHpWarnFrame:IsShown())
end)
case("10 红框亮度从阈值起渐变",function()
    -- 脉冲时间为 0 时系数是 0.65，贴图最大透明度是 0.7。
    local function near(value,multiplier)
        local got,want=glow(value),.7*.65*(.1+.9*multiplier)
        assert(math.abs(got-want)<1e-6,"血量 "..value.."%："..got.."，应为 "..want)
    end
    dead=false
    near(70,0) near(66.5,.05) near(35,.5) near(0,1)
end)
case("10 同帧最低血量报警，死亡、无上限、关闭时立即清除",function()
    local frame=DFUI.healthCheckFrame
    local function health(n)
        hp=n event="UNIT_HEALTH" call(frame,"OnEvent","player")
    end
    local function draw()
        now=now+.02 call(frame,"OnUpdate",0)
        return DFUI.lowHpWarnFrame:IsShown()
    end
    DFUI:SetTempDB("Ui","lowHpThreshold",25)
    health(80) health(15) health(65)
    assert(draw(),"丢失同帧的低血量")
    assert(not draw(),"恢复后滞留")
    health(15) health(65) event="PLAYER_DEAD" call(frame,"OnEvent")
    assert(not draw())
    health(15)
    assert(draw())
    maxHP=0
    assert(not draw())
    maxHP=100
    health(15) health(65)
    DFUI:SetTempDB("Ui","lowHpWarn",false)
    assert(not next(frame.events) and not frame:GetScript("OnUpdate") and not DFUI.lowHpWarnFrame:IsShown())
    DFUI:SetTempDB("Ui","lowHpWarn",true)
    assert(frame.events.UNIT_HEALTH and not draw())
    DFUI:SetTempDB("Ui","lowHpThreshold",70)
end)

---------------------------------------------------------------------------
-- 安全提醒与自动释放
---------------------------------------------------------------------------
DFUI.tempDB.Assist.enabled,DFUI.tempDB.Assist.masterOn=true,true
run("Assist")
DFUI:SetTempDB("Assist","safeHealth",true)
DFUI:SetTempDB("Assist","autoRelease",true)
local dispatch
for _,f in ipairs(frames) do
    if f.events.PLAYER_DEAD and f.events.UNIT_HEALTH and f.events.RESURRECT_REQUEST then dispatch=f end
end
assert(dispatch,"找不到 Assist 事件框体")
local function assist(e,a1) event=e call(dispatch,"OnEvent",a1) end
case("11 死亡或灵魂状态不触发血量警报",function()
    local alerts,show=0,DFUI.Assist.Alert
    DFUI.Assist.Alert=function() alerts=alerts+1 end
    local function health(value,isDead) hp,dead=value,isDead assist("UNIT_HEALTH","player") end
    health(20,false)
    assert(alerts==1 and DFUIAssistDangerFlash:IsShown())
    health(0,true)
    assert(alerts==1 and not DFUIAssistDangerFlash:IsShown(),"死亡后红屏未清除")
    assist("PLAYER_DEAD")
    health(1,true)
    assert(alerts==1 and not DFUIAssistDangerFlash:IsShown(),"灵魂状态重新打开红屏")
    -- 复活后再次危急仍要报警。
    health(20,false)
    assert(alerts==2 and DFUIAssistDangerFlash:IsShown())
    DFUI:SetTempDBNoCallback("Assist","safeHealth",false)
    assert(not DFUIAssistDangerFlash:IsShown() and not dispatch.events.UNIT_HEALTH)
    DFUI:SetTempDBNoCallback("Assist","safeHealth",true)
    assert(dispatch.events.UNIT_HEALTH)
    health(20,false)
    assert(alerts==3 and DFUIAssistDangerFlash:IsShown())
    health(100,false)
    assert(not DFUIAssistDangerFlash:IsShown())
    DFUI.Assist.Alert=show
end)
case("12 可自我复活时不自动释放",function()
    local released=0
    RepopMe=function() released=released+1 end
    local function die()
        dead=true
        assist("PLAYER_DEAD")
        now=now+1 call(dispatch,"OnUpdate",1)
        assert(released==0)
        now=now+2 call(dispatch,"OnUpdate",2)
        now=now+9 call(dispatch,"OnUpdate",9)
        local result=released
        released=0
        return result
    end
    HasSoulstone=function() return "使用灵魂石" end
    assert(die()==0,"有灵魂石仍自动释放")
    HasSoulstone=noop
    assert(die()==1)
    HasSoulstone=nil
    assert(die()==1)
    assist("PLAYER_DEAD")
    assist("RESURRECT_REQUEST")
    assert(die()==0,"同一次死亡的重复通知不应覆盖复活邀请")
    DFUI:SetTempDB("Assist","autoRelease",false)
    DFUI:SetTempDB("Assist","autoRelease",true)
    assert(die()==0,"重新开启功能不应覆盖复活邀请")
    dead=false
    assist("PLAYER_ALIVE")
    assert(die()==1,"新一次死亡仍应正常释放")
    dead=false
end)

---------------------------------------------------------------------------
-- 投骰统计
---------------------------------------------------------------------------
do
    local link="|cff1eff00|Hitem:7:0:0:0|h[测试剑]|h|r"
    ITEM_QUALITY_COLORS={}
    for i=0,6 do ITEM_QUALITY_COLORS[i]={r=1,g=1,b=1,hex="|cffffffff"} end
    GetItemInfo=function(id) if id=="item:7:0:0:0" then return "测试剑" end end
    YOU="你"
    local function track(formats,need,greed,pass,everyone)
        LOOT_ROLL_NEED,LOOT_ROLL_GREED,LOOT_ROLL_PASSED,LOOT_ROLL_ALL_PASSED=unpack(formats)
        DFUI.rollAnchor=nil
        now=now+100
        local from=count()+1
        DFUI.InitLootRoll()
        GetLootRollItemInfo=function() return "texture","测试剑",1,2,false end
        GetLootRollItemLink=function() return link end
        GetLootRollTimeLeft=function() return 20000 end
        GroupLootFrame_OpenNewFrame(from,30000)
        local row=DFUIRollFrame1
        assert(row.round and row.rollID==from and row:IsShown())
        for _,message in ipairs({need,greed,pass,everyone}) do fire("CHAT_MSG_LOOT",message,from) end
        for _,button in ipairs({row.needBtn,row.greedBtn,row.passBtn}) do
            assert(button.count:GetText()==1,"统计人数 "..tostring(button.count:GetText()))
            local names={}
            GameTooltip.AddLine=function(_,text) table.insert(names,text) end
            call(button,"OnEnter")
            GameTooltip.AddLine=nil
            assert(table.getn(names)==2 and string.find(names[1],"/dfrolls",1,true) and names[2]=="鲍勃",
                "玩家名 "..table.concat(names,","))
        end
        DFUI.LootRoll:Cancel(from)
    end
    local item="%s|Hitem:%d:%d:%d:%d|h[%s]|h%s"
    local numbered="%2$s|Hitem:%3$d:%4$d:%5$d:%6$d|h[%7$s]|h%8$s"
    case("13 投骰文本：普通占位符",function()
        track({"%s需求了："..item,"%s贪婪了："..item,"%s放弃了："..item,"所有人放弃了："..item},
            "鲍勃需求了："..link,"鲍勃贪婪了："..link,"鲍勃放弃了："..link,"所有人放弃了："..link)
    end)
    case("13 投骰文本：位置参数",function()
        local all="所有人放弃了：%1$s|Hitem:%2$d:%3$d:%4$d:%5$d|h[%6$s]|h%7$s"
        track({"%1$s需求了："..numbered,"%1$s贪婪了："..numbered,"%1$s放弃了："..numbered,all},
            "鲍勃需求了："..link,"鲍勃贪婪了："..link,"鲍勃放弃了："..link,"所有人放弃了："..link)
    end)
    case("13 投骰文本：物品写在玩家之前",function()
        local all="%1$s|Hitem:%2$d:%3$d:%4$d:%5$d|h[%6$s]|h%7$s 被放弃，玩家：所有人"
        track({numbered.." 被需求，玩家：%1$s",numbered.." 被贪婪，玩家：%1$s",numbered.." 被放弃，玩家：%1$s",all},
            link.." 被需求，玩家：鲍勃",link.." 被贪婪，玩家：鲍勃",link.." 被放弃，玩家：鲍勃",link.." 被放弃，玩家：所有人")
    end)
end

if table.getn(failed)>0 then error(table.getn(failed).." 个用例失败，"..passed.." 个通过",0) end
log("PASS: "..passed.." 个用例，动作条、菜单、微型菜单、网址、低血量、自动释放和投骰统计 "..GetLocale())
