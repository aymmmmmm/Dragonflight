-- Run from Dragonflight with Lua 5.0.3: lua tests/fix_panels.lua <locale>
-- 每节复用一个现有测试的模拟环境，截取到指定标记之前，再追加导出语句。
local log=print
local function read(path)
    local f=assert(io.open(path,"rb"))
    local s=f:read("*a")
    f:close()
    return s
end
local function harness(path,mark,tail)
    local src=read(path)
    local cut=assert(string.find(src,mark,1,true),path..": "..mark)
    return assert(loadstring(string.sub(src,1,cut-1).."\n"..tail,path))()
end

-- 训练师采集和 /dftrainer 诊断结束后，过滤器保持玩家原来的勾选。
do
    local frames=harness("tests/native.lua","local N=DFUI.Tweaks","return frames")
    local filter={}
    local rows={{"Tab1","",nil},{"Known","used"},{"Ready","available"},{"Later","unavailable"}}
    local function visible(i)
        local n=0
        for _,row in ipairs(rows) do
            if row[2]=="" or filter[row[2]] then n=n+1 end
            if n==i then return row end
        end
    end
    local broken
    -- 客户端按 lua_toboolean 读第二个参数，0 也算勾选。
    function SetTrainerServiceTypeFilter(kind,on) filter[kind]=on and 1 or nil end
    local function current(kind) return filter[kind] end
    function GetNumTrainerServices()
        local n=1
        for _,on in pairs(filter) do if on then n=n+1 end end
        return n
    end
    function GetTrainerServiceInfo(i)
        local row=visible(i)
        if broken and row[1]=="Later" then error("not ready") end
        return row[1],row[2]=="" and "" or "Rank 1"
    end
    function GetTrainerServiceIcon(i) if visible(i)[2]~="" then return "Tex" end end
    function GetTrainerServiceLevelReq() return 10 end
    function GetNumSpellTabs() return 1 end
    function GetSpellTabInfo() return "Tab1","",0,0 end
    function GetNumTalentTabs() return 0 end
    DFUI:WatchTrainer()
    local trainer
    for _,f in ipairs(frames) do if rawget(f,"TRAINER_SHOW") and f.source=="modules/panels/trainerdata.lua" then trainer=f end end
    this,event=assert(trainer),"PLAYER_ENTERING_WORLD"
    trainer:GetScript("OnEvent")()
    local db=assert(DFUI_TrainerSpells.MAGE)
    local function check(a,u,k,command,label)
        filter={available=a,unavailable=u,used=k}
        SlashCmdList.DFTRAINER(command)
        assert(filter.available==a and filter.unavailable==u and filter.used==k,label..": trainer filters were not restored")
    end
    for _,command in ipairs({"rescan",""}) do
        for bits=0,7 do
            GetTrainerServiceTypeFilter=current
            check(math.mod(bits,2)>0 and 1 or nil,math.mod(math.floor(bits/2),2)>0 and 1 or nil,
                bits>3 and 1 or nil,command,command.." "..bits)
        end
        -- 没有读取接口的客户端回到只看可学的默认过滤。
        GetTrainerServiceTypeFilter=nil
        filter={available=1,unavailable=1,used=1}
        SlashCmdList.DFTRAINER(command)
        assert(filter.available==1 and not filter.unavailable and not filter.used)
    end
    assert(db["Known|Rank 1"] and db["Ready|Rank 1"] and db["Later|Rank 1"],"scan must still read every filter")
    GetTrainerServiceTypeFilter,broken=current,true
    check(nil,1,1,"rescan","failed scan")
    log("PASS: trainer filters restored after scan, failed scan and diagnostics")
end

-- 光标物品与记录的背包格不一致时，不能把记录的那组加入寄信队列。
do
    local box=harness("tests/ui_mail.lua","DFUI.modules.Mail.func()",[[
        return {inventory=inventory,slots=slots,hold=function(v) cursor=v end}]])
    local bag,origin=box.inventory,nil
    local function item(i,count)
        return {name="Item"..i,texture="t"..i,count=count,link="|Hitem:"..i.."|h[Item"..i.."]|h"}
    end
    bag[1],bag[2],bag[3]=item(1,1),item(2,20),item(3,20)
    -- 物品在光标上时原背包格处于锁定状态，放回后解锁。
    local function lift(i,held)
        origin=bag[i]
        origin.locked=true
        box.hold(held or origin)
    end
    function PickupContainerItem(_,i) lift(i) end
    function SplitContainerItem(_,i,count) lift(i,item(i,count)) end
    function PickupInventoryItem() box.hold(item(99,1)) end
    local clear=ClearCursor
    function ClearCursor()
        clear()
        if origin then origin.locked=nil origin=nil end
    end
    local said
    function DEFAULT_CHAT_FRAME:AddMessage(text) said=text end
    DFUI.modules.Mail.func()
    PickupContainerItem(0,1)
    ClickSendMailItemButton()
    assert(GetSendMailItem()=="Item1")
    origin=nil
    local function queued() return SendMailMailButton:GetText()==DFUI.L("批量寄送") end
    local function refused(label)
        said=nil
        ClickSendMailItemButton()
        assert(not queued(),label..": the previous stack was queued")
        assert(said and string.find(said,DFUI.L("请从背包拖入完整的一组物品。"),1,true),label)
        ClearCursor()
    end
    PickupContainerItem(0,2) ClearCursor()
    SplitContainerItem(0,3,5)
    refused("split another stack")
    PickupContainerItem(0,2) ClearCursor()
    PickupInventoryItem(16)
    refused("equipped item")
    -- 从同一格拆分时要靠拆分时清除记录识别。
    PickupContainerItem(0,2) ClearCursor()
    SplitContainerItem(0,2,5)
    refused("split the same stack")
    -- 换装请求未完成时，原背包格仍可能锁定。
    PickupContainerItem(0,2)
    PickupInventoryItem(16)
    refused("equipped item while the bag slot is locked")
    PickupContainerItem(0,2)
    ClickSendMailItemButton()
    assert(queued() and box.slots[1].count.text==20,"a complete stack must still be queued")
    log("PASS: mail queue follows the item on the cursor")
end

-- 设置界面：空收藏提示，以及合并迁移后的姓名板备份。
do
    local base,W,S,N,fire=harness("tests/ui_settings_v2.lua","do\n    local savedReload",
        "return base,W,S,DFUI.Tweaks,fire")
    local hint=DFUI.L("还没有收藏。点击设置左侧的星标即可收藏。")
    local function shown()
        for _,row in ipairs(W.lines) do
            if row:IsShown() and row.text:GetText()==hint then return true end
        end
    end
    W:Open("我的收藏")
    assert(shown(),"empty favorites hint is missing")
    local key="Chat.enabled"
    assert(S.entries[key])
    S:Favorite(key,true)
    W:Open("概览") W:Open("我的收藏")
    assert(S:Favorite(key) and not shown(),"favorites hint must hide once an entry exists")
    S:Favorite(key,true)
    W:Open("概览") W:Open("我的收藏")
    assert(shown())
    log("PASS: empty favorites hint")

    local plan=N:Preview({["Gui-shag"]={shaguSnapshot={["Vendor Values"]=0}}})
    local record={version=1,present={enabled=true}}
    DFUI_NameplateMigration[plan.name]=record
    plan.isCurrent=function() return true end
    plan.plateSource={Nameplates={renderMode="full"}}
    N:ShowMigration(plan)
    local f=assert(N.dialog)
    assert(f.plan==plan)
    local reload,count=ReloadUI,0
    ReloadUI=function() count=count+1 end
    fire(f.apply,"OnClick")
    fire(W.modal.yes,"OnClick")
    ReloadUI=reload
    assert(count==1,f.status:GetText())
    local backup=assert(DFUI_CUR_PROFILE.__importBackup)
    assert(DFUI_NameplateMigration[plan.name].present.renderMode,"merge must record imported fields")
    assert(backup.plate.version==1 and backup.plate.present.enabled)
    assert(not backup.plate.present.renderMode,"backup shares the live nameplate record")
    log("PASS: nameplate backup is independent of the merged record")
end

-- 法术书的两个调试命令要登记到真实全局，客户端才能识别。
do
    harness("tests/ui_layers.lua","local ranks={MEDIUM","return true")
    assert(rawget(_G,"SLASH_DFSBTABS1")=="/dfsbtabs","/dfsbtabs is not registered")
    assert(rawget(_G,"SLASH_DFSBDBG1")=="/sbdbg","/sbdbg is not registered")
    assert(type(SlashCmdList.DFSBTABS)=="function" and type(SlashCmdList.DFSBDBG)=="function")
    log("PASS: spellbook slash commands")
end

-- 按键设置的红色关闭按钮与原生「取消」一致，先撤销未保存的改动。
do
    print=function() end
    local frames=harness("tests/p0_boot.lua",'repeatSetup()\nemit("PLAYER_LOGOUT")',"return frames")
    print=log
    for _,name in ipairs({"KeyBindingFrame","KeyBindingFrameHeaderText","KeyBindingFrameCharacterButton","KeyBindingFrameDefaultButton",
        "KeyBindingFrameUnbindButton","KeyBindingFrameOkayButton","KeyBindingFrameCancelButton"}) do CreateFrame("Button",name,UIParent) end
    local cancelled,hidden=0,0
    KeyBindingFrameCancelButton.Click=function() cancelled=cancelled+1 end
    HideUIPanel=function() hidden=hidden+1 end
    local first=table.getn(frames)
    for i=1,first do
        local f=frames[i]
        if f.source=="KeyBinding" and f.events and f.events.ADDON_LOADED then
            event,arg1,this="ADDON_LOADED","Blizzard_BindingUI",f
            f:GetScript("OnEvent")()
        end
    end
    local close
    for i=first+1,table.getn(frames) do
        local f=frames[i]
        if f.parent==DFUI_KeyBindingBg and f.kind=="Button" and f:GetScript("OnClick") then close=close or f end
    end
    assert(close,"red close button is missing")
    this,arg1=close,"LeftButton"
    close:GetScript("OnClick")()
    assert(cancelled==1 and hidden==0,"the red close button kept unsaved bindings")
    KeyBindingFrameCancelButton=nil
    close:GetScript("OnClick")()
    assert(hidden==1)
    log("PASS: key binding close button")
end

-- 检查打包清单。
do
    -- 客户端单独加载快捷键。作为界面 XML 再加载会把 Binding 当成未知框体。
    for _,toc in ipairs({"Dragonflight.toc","Dragonflight-Fix.toc"}) do
        for line in string.gfind(read(toc),"[^\r\n]+") do
            assert(not string.find(string.lower(line),"^%s*bindings%.xml%s*$"),toc)
        end
    end
    local _,_,list=string.find(read("tests/package_addon.py"),"files = scripts %+ sorted%(media%) %+ (%b[])")
    local _,count=string.gsub(assert(list),"Bindings%.xml","")
    assert(count==1,"Bindings.xml must be packaged exactly once")
    assert(string.len(read("Bindings.xml"))>0)
    log("PASS: package list")
end
log("PASS: panel fixes for trainer, mail, favorites, migration, spellbook commands and packaging on "..GetLocale())
