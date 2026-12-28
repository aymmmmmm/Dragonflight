-- 在仓库根目录用 Lua 5.0.3 运行，参数为语言，例如：lua tests/fix2_core.lua zhCN
-- 覆盖玩家存档：登录同步、删除和重置档案、迁移备份、编辑器框体尺寸、血球位置、字号升级。
-- 各用例互不中断，最后汇总失败项。
local log=print
local date=os.date
local function source(file,first,last)
    local handle=assert(io.open(file,"rb"))
    local text=handle:read("*a")
    handle:close()
    local start=assert(string.find(text,first,1,true),first)
    local stop=assert(string.find(text,last,start+1,true),last)
    return string.sub(text,start,stop-1)
end
local failed,total={},0
local function case(name,fn)
    total=total+1
    local ok,err=pcall(fn)
    if ok then log("PASS: "..name)
    else table.insert(failed,name) log("FAIL: "..name.."  "..tostring(err)) end
end
local function equal(got,want,label)
    if got~=want then error(label.."：得到 "..tostring(got).."，应为 "..tostring(want),2) end
end

---------------------------------------------------------------------------
-- 登录同步。每次 login 都重新加载插件，存档表沿用上一次登出的内容。
---------------------------------------------------------------------------
local loader=source("tests/native.lua","local log=print","local N=DFUI.Tweaks")
local saved={"DFUI_PROFILES","DFUI_CUR_PROFILE","DFUI_DB_SETUP","DFUI_FRAMEPOS","DFUI_TweaksMigration",
    "DFUI_NameplateMigration","DFUI_SettingsHistory"}
local function login(store,skip)
    local load=dofile
    -- 客户端中一个文件报错不影响后面的文件，依赖缺失文件的其他文件会各自报错。
    dofile=function(path)
        if not skip then return load(path) end
        if path~=skip then pcall(load,path) end
    end
    assert(loadstring(loader))()
    dofile=load
    for _,name in ipairs(saved) do if store[name] then _G[name]=store[name] end end
    local ok,err=pcall(DFUI.InitTempDB,DFUI)
    if not skip then assert(ok,err) end
    return ok
end
local function logout(store,failed)
    -- 初始化中断时插件登出不写档案，客户端仍会保存内存中的存档表。
    if not failed then DFUI:SaveTempDB() end
    for _,name in ipairs(saved) do store[name]=_G[name] end
end

-- 每个模块取一个布尔设置改成非默认值。
local function checkMissingFile(path,mod,key)
    local store={}
    login(store)
    assert(DFUI:CreateProfile("alt"))
    local want=not DFUI.defaults[mod][key][1]
    DFUI:SetTempDBNoCallback(mod,key,want)
    DFUI_PROFILES.alt[mod][key]=want
    logout(store)
    local ready=login(store,path)
    assert(not DFUI.defaults[mod] or not DFUI.defaults[mod][key],"本次登录不应注册 "..mod.."."..key)
    -- 缺文件期间切换档案、导出配置都要正常。
    if ready then
        assert(DFUI:SwitchProfile("alt",true) and DFUI:SwitchProfile("Default",true),"缺文件时无法切换档案")
        assert(DFUI:DeserializeProfile(DFUI:SerializeProfile("Default")),"缺文件时导出的配置无法导入")
    end
    logout(store,not ready)
    equal(DFUI_PROFILES.Default[mod][key],want,"缺文件的一次登录后当前档案 "..mod.."."..key)
    equal(DFUI_PROFILES.alt[mod][key],want,"缺文件的一次登录后其他档案 "..mod.."."..key)
    login(store)
    equal(DFUI.tempDB[mod][key],want,"文件恢复后生效的 "..mod.."."..key)
end
case("3 缺少整个模块的文件时保留该模块的设置",function()
    checkMissingFile("modules/loot/loot.lua","Loot","autoloot")
end)
case("3 同一模块只缺一个文件时保留该文件声明的设置",function()
    checkMissingFile("modules/bags/inventory.lua","Bags","mergeBank")
    checkMissingFile("modules/panels/iteminfo.lua","Character","showItemLevel")
end)
case("3 未声明的旧数据不影响登录、切换、复制和导出",function()
    local store={DFUI_PROFILES={
        Default={Removed={list={a={b={c={d={e={f={g={h={i=1}}}}}}}}},note="第一行\n第二行"},
            Bars={['old"{key']=3},version=7},
        alt={Removed={flag=false},pwb={visible=false}},
    }}
    login(store)
    equal(DFUI_PROFILES.Default.Removed.note,"第一行\n第二行","旧模块数据")
    equal(DFUI_PROFILES.Default.Bars['old"{key'],3,"旧键")
    -- 不是表的值不属于任何模块，留下会让 CopyProfile 失败。
    equal(DFUI_PROFILES.Default.version,nil,"非表数据")
    equal(DFUI_PROFILES.alt.Map.pwbVisible,false,"旧 pwb 开关")
    equal(DFUI_PROFILES.alt.pwb,nil,"已迁移的 pwb")
    assert(DFUI:SwitchProfile("alt",true) and DFUI:SwitchProfile("Default",true))
    local text=DFUI:SerializeProfile("Default")
    local data,err,info=DFUI:DeserializeProfile(text)
    assert(data,"导出后无法导入："..tostring(err))
    equal(info.skipped,0,"导出了导入端不接受的数据")
    logout(store)
    equal(DFUI_PROFILES.Default.Removed.list.a.b.c.d.e.f.g.h.i,1,"登出后的旧模块数据")
end)

---------------------------------------------------------------------------
-- 字号升级
---------------------------------------------------------------------------
case("28 字号升级只处理能确认的档案",function()
    local function old() return {Player={nameSize=9,manaSize=9,levelSize=9},Target={nameSize=9}} end
    login({DFUI_PROFILES={Default=old(),Edited=old(),Other=old()},DFUI_DB_SETUP={x=1},
        DFUI_SettingsHistory={Edited={"Player.nameSize"}}})
    equal(DFUI.tempDB.Player.nameSize,12,"当前档案")
    equal(DFUI_PROFILES.Edited.Player.nameSize,9,"有记录的手调值")
    equal(DFUI_PROFILES.Edited.Player.manaSize,11,"有记录的档案中未修改的值")
    for _,key in ipairs({"nameSize","manaSize","levelSize"}) do
        equal(DFUI_PROFILES.Other.Player[key],9,"其他角色的档案 "..key)
    end
    equal(DFUI_PROFILES.Other.Target.nameSize,9,"其他角色的档案目标姓名")
end)

---------------------------------------------------------------------------
-- 档案页：删除、重置、撤销，以及迁移备份
---------------------------------------------------------------------------
local click,accept=assert(loadstring(source("tests/ui_interaction.lua","local log=print","do\n    assert(DFUI:CreateProfile(\"Alt\"))")
    .."\nreturn click,function() popup.accept() end, run"))()
local function rebuild()
    local fn=DFUI.modules["Gui-prof"].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
local function partyLayout()
    return {meta={partyGrid={scale=1.5,width=120},partyPetLane=true},slots={{name="副本 1"}}}
end
local function layoutOf(name) return DFUI_CUR_PROFILE.__layouts and DFUI_CUR_PROFILE.__layouts[name] end
local E=DFUI.Interaction.editor

case("21 删除档案后新建同名档案不沿用小队框设置，撤销删除时还原",function()
    assert(DFUI:CreateProfile("Alt"))
    DFUI_CUR_PROFILE.__layouts={Alt=partyLayout(),Default={meta={partyGrid={scale=.8}}}}
    rebuild()
    click("删除","Alt")
    accept()
    equal(DFUI_PROFILES.Alt,nil,"档案")
    equal(layoutOf("Alt"),nil,"删除后的附加设置")
    equal(layoutOf("Default").meta.partyGrid.scale,.8,"其他档案的附加设置")
    rebuild()
    click("撤销上次档案操作")
    accept()
    assert(DFUI_PROFILES.Alt)
    equal(layoutOf("Alt").meta.partyGrid.width,120,"撤销后的小队框宽度")
    equal(layoutOf("Alt").slots[1].name,"副本 1","撤销后的布局副本")
    assert(DFUI:DeleteProfile("Alt",true) and DFUI:CreateProfile("Alt") and DFUI:SwitchProfile("Alt",true))
    equal(E:PartyOptions(),nil,"同名新档案的小队框设置")
    assert(DFUI:SwitchProfile("Default",true) and DFUI:DeleteProfile("Alt",true))
    -- 档案由其他角色删除时，本角色的附加设置在新建同名档案时清除。
    DFUI_CUR_PROFILE.__layouts.Alt=partyLayout()
    assert(DFUI:CreateProfile("Alt"))
    equal(layoutOf("Alt"),nil,"其他角色删除后新建的附加设置")
    assert(DFUI:DeleteProfile("Alt",true))
end)
case("21 重置档案清除小队框设置，撤销重置时还原",function()
    DFUI_CUR_PROFILE.__layouts={Default=partyLayout()}
    equal(E:PartyOptions().scale,1.5,"重置前")
    rebuild()
    click("重置为默认")
    accept()
    equal(layoutOf("Default"),nil,"重置后的附加设置")
    equal(E:PartyOptions(),nil,"重置后的小队框设置")
    rebuild()
    click("撤销上次档案操作")
    accept()
    equal(E:PartyOptions().scale,1.5,"撤销后的小队框缩放")
    -- 提交失败时连同附加设置一起回滚。
    rebuild()
    click("重置为默认")
    local save=DFUI.SaveTempDB
    DFUI.SaveTempDB=function() return false end
    accept()
    DFUI.SaveTempDB=save
    equal(E:PartyOptions().scale,1.5,"重置失败后的小队框缩放")
    -- 旧版恢复点没有附加设置，不能因此清除现有内容。
    rebuild()
    DFUI_CUR_PROFILE.__profileBackup={name="Default",data=DFUI:ProfileSnapshot(),state={native=true}}
    rebuild()
    click("撤销上次档案操作")
    accept()
    equal(DFUI_CUR_PROFILE.__profileBackup,nil,"旧版恢复点已使用")
    equal(E:PartyOptions().scale,1.5,"旧版恢复点还原后的小队框缩放")
    DFUI_CUR_PROFILE.__layouts=nil
end)

local clock=1700000000
time=function() return clock end
local N=DFUI.Tweaks
local function replace(width)
    return N:Commit({name="Default",rows={},data=DFUI:ImportCandidate({Raid={width=width}},true)})
end
case("7 恢复备份回到最近一次迁移或导入之前",function()
    DFUI_TweaksMigration.Default={native=true}
    N.state=DFUI_TweaksMigration.Default
    DFUI:SetTempDBNoCallback("Raid","width",81)
    assert(replace(90))
    equal(N.state.backup.Raid.width,81,"第一次备份")
    DFUI:SetTempDBNoCallback("Raid","width",100)
    DFUI:SetTempDBNoCallback("Chat","chatTimestamps",true)
    clock=clock+3600
    assert(replace(95))
    equal(DFUI_PROFILES.Default.Raid.width,95,"第二次导入写入的宽度")
    local stamp=DFUI_TweaksMigration.Default.backupAt
    assert(N:Restore())
    equal(DFUI_PROFILES.Default.Raid.width,100,"恢复后的宽度")
    equal(DFUI_PROFILES.Default.Chat.chatTimestamps,true,"两次操作之间修改的时间戳")
    equal(DFUI_TweaksMigration.Default.native,true,"恢复后的迁移状态")
    equal(stamp,clock,"备份时间")
end)
case("7 提交失败时设置和原备份都不变",function()
    DFUI:SetTempDBNoCallback("Raid","width",70)
    assert(replace(90))
    local state,saves=DFUI_TweaksMigration.Default,DFUI.SaveTempDB
    DFUI:SetTempDBNoCallback("Raid","width",75)
    DFUI.SaveTempDB=function() error("模拟写入失败") end
    local ok=replace(60)
    DFUI.SaveTempDB=saves
    assert(not ok)
    equal(DFUI.tempDB.Raid.width,75,"失败后的宽度")
    assert(DFUI_TweaksMigration.Default==state and N.state==state)
    equal(N.state.backup.Raid.width,70,"失败后的备份")
end)

---------------------------------------------------------------------------
-- 编辑模式的框体尺寸，和血球位置
---------------------------------------------------------------------------
local frames,call,run=assert(loadstring(source("tests/ui_interaction.lua","local log=print","local function click(label")
    .."\nreturn frames,call,run"))()
DFUI:InitTempDB()
local I=DFUI.Interaction
E=I.editor
GameTooltip=CreateFrame()
GameTooltip.AddLine=noop
GetCursorPosition=function() return 0,0 end
UnitAffectingCombat=noop
IsShiftKeyDown,IsAltKeyDown,IsControlKeyDown=noop,noop,noop
function GetCVar(k) return k=="gxResolution" and "1280x768" or "1" end
local function fire(frame,name)
    event=name
    call(frame,"OnEvent")
    event=nil
end
-- 按锚点计算边界的框体，编辑器保存时要用它核对位置。
local function spatial(p,w,h)
    if w then p:SetWidth(w) p:SetHeight(h) end
    local function fraction(point,low,high)
        if string.find(point,low) then return 0 end
        if string.find(point,high) then return 1 end
        return .5
    end
    function p:SetPoint(a,parent,b,x,y)
        self.pt,self.x,self.y={a,parent,b,x,y},x,y
    end
    function p:ClearAllPoints() self.pt=nil end
    function p:GetNumPoints() return self.pt and 1 or 0 end
    function p:GetPoint() return unpack(self.pt) end
    function p:GetLeft()
        local sw=DFUI:GetScreenSizeFor(self)
        return self.x+fraction(self.pt[1],"LEFT","RIGHT")*(sw-self.width)
    end
    function p:GetTop()
        local _,sh=DFUI:GetScreenSizeFor(self)
        return self.y+sh-fraction(self.pt[1],"TOP","BOTTOM")*(sh-self.height)
    end
    function p:GetRight() return self:GetLeft()+self.width end
    function p:GetBottom() return self:GetTop()-self.height end
    return p
end
local function frame(name,x,y,w,h)
    local p=spatial(CreateFrame("Frame",name,UIParent),w,h)
    p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
    return p
end
DFUI_CUR_PROFILE,DFUI_FRAMEPOS={},{}
local db=DFUI.tempDB.Raid
db.enabled,db.partyMode,db.scale=true,true,1
local R=DFUI.Raid
R.raidRoot=frame("DFUIRaidFrame",43,151,24,16)
R.partyRoot=frame("DFUIPartyGrid",43,451,24,16)
R.root=R.raidRoot
R.raidRoot:Hide() R.partyRoot:Hide()
frame("PlayerFrame",142,41,180,62)
local first=table.getn(frames)
run("Frames")
local framesEvent=frames[first+1]
fire(framesEvent,"PLAYER_ENTERING_WORLD")

local said
function I:Say(text) said=text end
local function sizeRow()
    for _,r in ipairs(E.sliders) do if r.def and r.def[1]=="scale" then return r end end
    error("没有框体尺寸滑条")
end
local function commit(label)
    said=nil
    E:Change(E.selected.x+40,E.selected.y+30)
    E:Commit()
    assert(I.mode~=E,label.."：未保存，提示「"..tostring(said).."」")
end
case("5 团队框体尺寸按 5% 一档，能保存",function()
    I:Open("editor")
    E:ChooseRaid(20)
    local row=sizeRow()
    call(row.more,"OnClick","LeftButton")
    equal(sizeRow().def[5],105,"点一次加号")
    commit("加号")
    equal(DFUI.tempDB.Raid.scale,1.05,"存档中的团队缩放")
    assert(DFUI_FRAMEPOS.DFUIRaidFrame,"团队框体位置未保存")
    I:Open("editor")
    E:ChooseRaid(20)
    row=sizeRow()
    call(row.less,"OnClick","LeftButton")
    equal(sizeRow().def[5],100,"点一次减号")
    -- 拖动滑条停在任意位置，都落在 5% 的档位上。滑轨 142 单位对应 50% 到 200%。
    local cursor=0
    GetCursorPosition=function() return cursor,0 end
    local function drag(n)
        row=sizeRow()
        function row:GetLeft() return 0 end
        cursor=4+(n-50)*142/150
        call(row,"OnMouseDown","LeftButton")
        call(row,"OnMouseUp","LeftButton")
    end
    for n=51,199,7 do
        drag(n)
        local value=E:TeamDB(E.selected).scale
        assert(DFUI.Tweaks:CheckValue("Raid","scale",value),"滑条位置 "..n.." 得到 "..value)
        assert(math.abs(value*100-n)<=2.5,"滑条位置 "..n.." 偏离过大："..value)
    end
    drag(113)
    commit("滑条")
    equal(DFUI.tempDB.Raid.scale,1.15,"滑条保存的团队缩放")
end)
if I.mode then I:Close() end
case("27 小队框体（团队样式）尺寸保存后生效",function()
    DFUI_CUR_PROFILE={}
    DFUI_FRAMEPOS={}
    DFUI.tempDB.Raid.scale=1
    I:Open("editor")
    E:Party(true,true)
    equal(E.selected.id,"DFUIPartyGrid","选中的框体")
    call(sizeRow().more,"OnClick","LeftButton")
    commit("小队框体")
    equal(DFUI_CUR_PROFILE.__layouts.Default.meta.partyGrid.scale,1.05,"存档中的小队缩放")
    equal(E:PartyOptions().scale,1.05,"生效的小队缩放")
    equal(DFUI.tempDB.Raid.scale,1,"团队缩放不受影响")
end)
if I.mode then I:Close() end

UnitPowerType=function() return 0 end
UnitHealth=function() return 1 end
UnitIsDeadOrGhost=function() return false end
UnitHealthMax,UnitMana,UnitManaMax=UnitHealth,UnitHealth,UnitHealth
local create=CreateFrame
CreateFrame=function(kind,name,parent)
    local f=create(kind,name,parent)
    if name=="DFUI_HealthOrb" or name=="DFUI_ManaOrb" then spatial(f) end
    return f
end
MainMenuBar=frame("MainMenuBar",361,680,498,36)
-- 模拟一次登录：Frames 与 Orbs 都运行并先后收到进入世界事件。
local function enter(orbsFirst)
    local from=table.getn(frames)
    run("Frames")
    local a=frames[from+1]
    run("Orbs")
    local b
    for i=from+1,table.getn(frames) do if rawget(frames[i],"UNIT_DISPLAYPOWER") then b=frames[i] end end
    assert(b)
    if orbsFirst then fire(b,"PLAYER_ENTERING_WORLD") fire(a,"PLAYER_ENTERING_WORLD")
    else fire(a,"PLAYER_ENTERING_WORLD") fire(b,"PLAYER_ENTERING_WORLD") end
    return b
end
local health={point="BOTTOM",ox=-333,oy=44}
local mana={point="BOTTOM",ox=333,oy=54}
local function at(orb,pos)
    local p=orb.pt
    local s=orb:GetScale()
    equal(p[2],UIParent,"球的参照框体")
    equal(p[1],pos.point,"球的锚点")
    assert(math.abs(p[4]*s-pos.ox)<.001 and math.abs(p[5]*s-pos.oy)<.001,"球的偏移 "..p[4].."，"..p[5])
end
local function reset(layouts)
    DFUI_FRAMEPOS={DFUI_HealthOrb=health,DFUI_ManaOrb=mana}
    DFUI_CUR_PROFILE={__layouts=layouts}
    DFUI.tempDB.Orbs.enabled=true
end
case("15 编辑器保存的血球位置每次进入世界都保留",function()
    for _,first in ipairs({false,true}) do
        reset()
        local b=enter(first)
        for zone=1,3 do
            fire(b,"PLAYER_ENTERING_WORLD")
            at(DFUI_HealthOrb,health)
            at(DFUI_ManaOrb,mana)
        end
        -- 缩放改变后仍在原来的屏幕位置。偏移滑条不移动已有保存位置的球。
        DFUI:SetTempDB("Orbs","orbScale",1.2)
        DFUI:SetTempDB("Orbs","orbXOffset",7)
        at(DFUI_HealthOrb,health)
        DFUI:SetTempDB("Orbs","orbScale",.6)
        DFUI:SetTempDB("Orbs","orbXOffset",0)
        DFUI:SaveTempDB()
        equal(DFUI_PROFILES.Default._FramePos.DFUI_HealthOrb.ox,-333,"存档中的生命球位置")
        equal(DFUI_PROFILES.Default._FramePos.DFUI_ManaOrb.oy,54,"存档中的法力球位置")
    end
end)
case("15 共享档案没有本角色的布局副本时保留坐标",function()
    reset()
    enter()
    at(DFUI_HealthOrb,health)
    at(DFUI_ManaOrb,mana)
end)
case("15 旧坐标由 Frames 迁移，无位置时跟随动作条",function()
    reset()
    DFUI_FRAMEPOS.DFUI_HealthOrb={x=10,y=20}
    DFUI_FRAMEPOS.DFUI_ManaOrb=nil
    enter()
    assert(DFUI_FRAMEPOS.DFUI_HealthOrb.point,"未完成旧坐标迁移")
    at(DFUI_HealthOrb,DFUI_FRAMEPOS.DFUI_HealthOrb)
    equal(DFUI_ManaOrb.pt[2],MainMenuBar,"未移动的法力球")
    equal(DFUI_ManaOrb.pt[4],-45,"默认水平偏移")
    reset({Default={positions={DFUI_HealthOrb={point="BOTTOM",ox=-333,oy=44}}}})
    enter()
    at(DFUI_HealthOrb,health)
    at(DFUI_ManaOrb,mana)
end)

---------------------------------------------------------------------------
-- 迁移窗口的恢复备份提示
---------------------------------------------------------------------------
case("7 恢复备份的确认文字写明备份时间",function()
    local widgets,N,fire=assert(loadstring(source("tests/ui_settings_v2.lua","","do\n    local savedReload")
        .."\nreturn frames,DFUI.Tweaks,fire"))()
    _G.date,_G.time=date,function() return clock end
    local reloads=0
    ReloadUI=function() reloads=reloads+1 end
    assert(N:Commit(N:Preview()))
    N:ShowMigration(N:Preview())
    local f=N.dialog
    local button
    for _,b in ipairs(widgets) do
        if b.parent==f and type(b.text)=="table" and b.text.GetText and b.text:GetText()==DFUI.L("恢复备份") then button=b end
    end
    assert(button,"没有恢复备份按钮")
    fire(button,"OnClick")
    local text=f.status:GetText()
    assert(string.find(text,date("%Y-%m-%d %H:%M",clock),1,true),"确认文字："..text)
    equal(reloads,0,"第一次点击不恢复")
    N.state.backupAt=nil
    f:Refresh()
    fire(button,"OnClick")
    assert(string.find(f.status:GetText(),DFUI.L("恢复到首次迁移或导入之前的设置（备份时间未记录）并重载"),1,true),
        "旧备份的确认文字："..f.status:GetText())
    fire(button,"OnClick")
    equal(reloads,1,"再次点击后重载")
end)

case("头像右键菜单不提供与布局冲突的解锁和重置位置",function()
    local old={UnitPopupMenus,UnitPopupShown,UnitPopup_HideButtons,UIDROPDOWNMENU_INIT_MENU,UIDROPDOWNMENU_MENU_LEVEL}
    local function native()
        local menu=UnitPopupMenus[_G[UIDROPDOWNMENU_INIT_MENU].which]
        for i=1,table.getn(menu) do UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL][i]=1 end
    end
    UIDROPDOWNMENU_MENU_LEVEL=1
    local function shown(which)
        UnitPopupShown={{},{},{}}
        PlayerFrameDropDown={which=which}
        UIDROPDOWNMENU_INIT_MENU="PlayerFrameDropDown"
        UnitPopup_HideButtons()
        local out=""
        for i,v in ipairs(UnitPopupMenus[which]) do if UnitPopupShown[1][i]==1 then out=out..v.." " end end
        return out
    end
    local ok,err=pcall(function()
        -- 其他客户端没有这个函数或菜单项
        UnitPopup_HideButtons=nil
        run("Frames")
        assert(UnitPopup_HideButtons==nil)
        UnitPopupMenus={SELF={"LEAVE","XP","MOVE","MOVE_RESET","CANCEL"},PLAYER={"TRADE","MOVE","MOVE_RESET","CANCEL"},PET={"PET_RENAME","CANCEL"}}
        UnitPopup_HideButtons=native
        equal(shown("SELF"),"LEAVE XP MOVE MOVE_RESET CANCEL ","模块未启用时的菜单")
        run("Frames")
        equal(shown("SELF"),"LEAVE XP CANCEL ","玩家菜单")
        equal(shown("PLAYER"),"TRADE CANCEL ","目标菜单")
        equal(shown("PET"),"PET_RENAME CANCEL ","没有移动项的菜单")
        PlayerFrameDropDown.which=nil
        UnitPopup_HideButtons=function() end
        run("Frames")
        UnitPopup_HideButtons()
        UIDROPDOWNMENU_INIT_MENU=nil
        UnitPopup_HideButtons()
    end)
    UnitPopupMenus,UnitPopupShown,UnitPopup_HideButtons,UIDROPDOWNMENU_INIT_MENU,UIDROPDOWNMENU_MENU_LEVEL=unpack(old,1,5)
    PlayerFrameDropDown=nil
    if not ok then error(err,0) end
end)

log(string.format("fix2_core: %d/%d",total-table.getn(failed),total))
if failed[1] then error("失败："..table.concat(failed,"；"),0) end
