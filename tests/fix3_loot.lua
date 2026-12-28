-- 在仓库根目录用 Lua 5.0.3 运行，参数为语言，例如：lua tests/fix3_loot.lua zhCN
-- 覆盖队长分配菜单的团队名单、菜单打开时改选物品，以及投骰框换成新物品后的误点保护。
local log=print
do
    -- 复用 fix_modules.lua 的框体替身和加载流程，不运行其中的用例。
    local handle=assert(io.open("tests/fix_modules.lua","r"))
    local text=handle:read("*a")
    handle:close()
    local stop=assert(string.find(text,"-- 动作条、经验声望条、血球",1,true))
    text=string.gsub(string.sub(text,1,stop-1),"%-%-%-%-%-%-%-%-%-%-+%s*$","")
    H=assert(loadstring(text.."\nreturn {run=run,call=call,fire=fire,case=case,"
        .."advance=function(d) now=now+d end,result=function() return failed,passed end}"))()
end
local run,call,fire,case,advance,getResult=H.run,H.call,H.fire,H.case,H.advance,H.result
H=nil
local function same(got,want,what)
    if got~=want then error((what or "").." 得到 "..tostring(got).."，应为 "..tostring(want),2) end
end
local function none() end
GetItemInfo,IsShiftKeyDown,IsControlKeyDown,IsAltKeyDown=none,none,none,none
StaticPopup_Hide,ResetCursor=none,none
ITEM_QUALITY_COLORS={}
for i=0,6 do ITEM_QUALITY_COLORS[i]={r=1,g=1,b=1,hex="|cffffffff"} end

---------------------------------------------------------------------------
-- 队长分配
---------------------------------------------------------------------------
do
    -- 名单和菜单的替身沿用 Turtle 1.18.1 的 LootFrame.lua 和 UIDropDownMenu.lua：
    -- 团队菜单只读 LootFrame_UpdateRoster 填好的名单，小队菜单直接读候选人；
    -- ToggleDropDownMenu 遇到同一个已打开的菜单时只关闭。
    local raid,roster,updates={"甲","乙"},{},0
    local menu,anchor
    function GetNumRaidMembers() return table.getn(raid) end
    function LootFrame_UpdateRoster()
        updates=updates+1
        roster={}
        for _,name in ipairs(raid) do table.insert(roster,name) end
    end
    LootFrame=LootFrame or CreateFrame("Frame","LootFrame")
    GroupLootDropDown=CreateFrame("Frame","GroupLootDropDown")
    DropDownList1=CreateFrame("Frame","DropDownList1")
    DropDownList1:Hide()
    local open
    function ToggleDropDownMenu(level,value,dropdown,relative)
        if DropDownList1:IsVisible() and open==dropdown then DropDownList1:Hide() return end
        UIDROPDOWNMENU_OPEN_MENU="GroupLootDropDown"
        open,anchor=dropdown,relative
        menu=table.concat(GetNumRaidMembers()>0 and roster or {"小队候选人"}," ")
        DropDownList1:Show()
    end
    function CloseDropDownMenus() DropDownList1:Hide() end
    function GetNumLootItems() return 2 end
    local candidates,dialog,given={"甲","乙"},nil,{}
    MASTER_LOOT_THREHOLD,FONT_COLOR_CODE_CLOSE=4,"|r"
    function GetMasterLootCandidate(i) return candidates[i] end
    function GiveMasterLoot(i,n) table.insert(given,i..":"..candidates[n]) end
    StaticPopupDialogs={CONFIRM_LOOT_DISTRIBUTION={OnAccept=function(n) GiveMasterLoot(LootFrame.selectedSlot,n) end}}
    function StaticPopup_Show(key,item,name,data)
        dialog={key=key,name=name,data=data,accept=StaticPopupDialogs[key].OnAccept}
        return dialog
    end
    function StaticPopup_Hide(key) if dialog and key==dialog.key then dialog=nil end end
    function GroupLootDropDown_GiveLoot()
        if LootFrame.selectedQuality>=MASTER_LOOT_THREHOLD then
            StaticPopup_Show("CONFIRM_LOOT_DISTRIBUTION","",this:GetText(),this.value)
        else GiveMasterLoot(LootFrame.selectedSlot,this.value) end
        CloseDropDownMenus()
    end
    local originalGive=GroupLootDropDown_GiveLoot
    local function selectPlayer(callback)
        local old=this
        this={value=2,GetText=function() return "乙" end}
        local give=callback or GroupLootDropDown_GiveLoot
        give()
        this=old
    end
    function GetLootSlotInfo(i) return "icon","剑"..i,1,i==1 and 4 or 3 end
    function GetLootSlotLink() return "|cffffffff|Hitem:1:0:0:0|h[剑]|h|r" end
    function LootSlotIsItem() return true end
    function LootSlotIsCoin() return false end
    function IsFishingLoot() return false end
    function GetCursorPosition() return 1,1 end
    function LootSlot() fire("OPEN_MASTER_LOOT_LIST") end
    -- 框体替身没有编号，物品按钮要按编号找到选中的物品。
    local create=CreateFrame
    function CreateFrame(kind,name,parent)
        local f=create(kind,name,parent)
        function f:SetID(id) self.number=id end
        function f:GetID() return self.number or 0 end
        return f
    end
    DFUI.tempDB.Loot.autoloot=false
    run("Loot")
    fire("PLAYER_ENTERING_WORLD")
    fire("LOOT_OPENED",0)
    local function click(i) call(_G["DFUILootSlot"..i],"OnClick","LeftButton") end
    case("3 团队分配菜单列出团队成员",function()
        click(1)
        assert(DropDownList1:IsVisible(),"菜单没有打开")
        same(menu,"甲 乙","菜单内容")
        same(anchor,DFUILootSlot1,"菜单位置")
    end)
    case("3 菜单打开时点另一件物品直接换过去，再点同一件则关闭",function()
        click(2)
        assert(DropDownList1:IsVisible(),"换物品时菜单只被关掉")
        same(anchor,DFUILootSlot2,"菜单位置")
        click(2)
        assert(not DropDownList1:IsVisible(),"再点同一件没有关闭菜单")
        click(2)
        assert(DropDownList1:IsVisible(),"关闭后不能重新打开")
    end)
    case("3 团队成员变化时更新名单",function()
        raid={"甲","乙","丙"}
        fire("RAID_ROSTER_UPDATE")
        same(table.concat(roster," "),"甲 乙 丙","名单")
    end)
    case("3 小队分配不经过团队名单，客户端没有名单函数时也不报错",function()
        CloseDropDownMenus()
        raid,updates={},0
        fire("RAID_ROSTER_UPDATE")
        click(1)
        same(menu,"小队候选人","菜单内容")
        same(updates,0,"小队里更新名单的次数")
        raid={"甲"}
        LootFrame_UpdateRoster=nil
        click(2)
        fire("RAID_ROSTER_UPDATE")
        assert(DropDownList1:IsVisible(),"菜单没有打开")
    end)
    case("候选重排时关闭菜单，直接分配前也复核名字",function()
        local late=GroupLootDropDown_GiveLoot
        candidates={"乙","甲"}
        fire("PARTY_MEMBERS_CHANGED")
        assert(not DropDownList1:IsVisible())
        same(GroupLootDropDown_GiveLoot,originalGive)
        candidates={"甲","乙"} click(2)
        selectPlayer(late)
        candidates={"乙","甲"} selectPlayer()
        same(table.getn(given),0)
        candidates={"甲","乙"} click(2) selectPlayer()
        same(table.concat(given," "),"2:乙")
    end)
    case("紫装确认时复核接收者、物品和会话",function()
        click(1) selectPlayer()
        local old=assert(dialog)
        same(old.name,"乙")
        candidates={"乙","甲"} fire("UPDATE_MASTER_LOOT_LIST")
        assert(not dialog)
        candidates={"甲","乙"} click(1) selectPlayer()
        old.accept(old.data)
        candidates={"乙","甲"} dialog.accept(dialog.data)
        candidates={"甲","乙"} click(1) selectPlayer()
        local link=GetLootSlotLink
        GetLootSlotLink=function() return "item:2" end
        dialog.accept(dialog.data)
        GetLootSlotLink=link
        click(1) selectPlayer()
        fire("RAID_ROSTER_UPDATE")
        assert(dialog) dialog.accept(dialog.data)
        same(table.concat(given," "),"2:乙 1:乙")
        click(1) selectPlayer()
        old=assert(dialog)
        fire("LOOT_SLOT_CLEARED",1)
        assert(not dialog) old.accept(old.data)
        same(table.getn(given),2)
    end)
    fire("LOOT_CLOSED")
end

---------------------------------------------------------------------------
-- 投骰框换成新物品
---------------------------------------------------------------------------
do
    local rolls,sent=DFUI.LootRoll,{}
    local bound={}
    function GetLootRollTimeLeft() return 30000 end
    function GetLootRollItemInfo(id) return "icon","剑"..id,1,3,bound[id] or false end
    function GetLootRollItemLink(id) return "|Hitem:"..id..":0:0:0|h[剑]|h" end
    LOOT_ROLL_NEED,LOOT_ROLL_GREED,LOOT_ROLL_PASSED,LOOT_ROLL_ALL_PASSED="%s1%s","%s2%s","%s3%s","4%s"
    -- 与 1.12 一致：请求发出时客户端立即触发 CANCEL_LOOT_ROLL。
    function RollOnLoot(id,mode)
        table.insert(sent,id..":"..mode)
        fire("CANCEL_LOOT_ROLL",id)
    end
    DFUI.InitLootRoll()
    local row=DFUIRollFrame1
    local function open(from,to)
        rolls:Reset()
        advance(5)
        sent={}
        for id=from,to do GroupLootFrame_OpenNewFrame(id,60000) end
        same(row.rollID,from,"第一格的物品")
    end
    local function down(b) if b:GetScript("OnMouseDown") then call(b,"OnMouseDown","LeftButton") end end
    local function up(b) call(b,"OnClick","LeftButton") end
    local function press(b) down(b) up(b) end
    local function check(want) same(table.concat(sent," "),want,"提交的请求") end
    case("临期补位保留最后一次手动选择机会",function()
        local left=GetLootRollTimeLeft
        GetLootRollTimeLeft=function(id) return id==305 and 400 or 30000 end
        open(301,305)
        press(row.needBtn)
        advance(.25)
        press(row.needBtn)
        GetLootRollTimeLeft=left
        check("301:1 305:1")
    end)
    case("3 连点两次不会对补上来的物品投骰",function()
        for _,name in ipairs({"needBtn","greedBtn","passBtn"}) do
            open(1,5)
            local mode=({needBtn=1,greedBtn=2,passBtn=0})[name]
            press(row[name])
            same(row.rollID,5,"补上来的物品")
            advance(.2)
            press(row[name])
            check("1:"..mode)
            -- 保护时间内按下、过后才松开，仍是连点的一部分。
            advance(.25) down(row[name]) advance(.1) up(row[name])
            check("1:"..mode)
            advance(.1)
            press(row[name])
            check("1:"..mode.." 5:"..mode)
        end
    end)
    case("3 按下后物品被换掉，松开时不提交",function()
        open(11,15)
        down(row.needBtn)
        fire("CANCEL_LOOT_ROLL",11)
        same(row.rollID,15,"补上来的物品")
        advance(1)
        up(row.needBtn)
        check("")
        press(row.needBtn)
        check("15:1")
    end)
    case("3 刚空出的格子稍后被新投骰占用，连点同样不提交",function()
        open(21,21)
        press(row.needBtn)
        assert(not row:IsShown(),"没有排队物品时窗口仍显示")
        advance(.3)
        GroupLootFrame_OpenNewFrame(22,60000)
        advance(.1)
        press(row.needBtn)
        check("21:1")
        advance(.5)
        press(row.needBtn)
        check("21:1 22:1")
    end)
    case("3 空闲格子里的新物品和其他格子可以立即点击",function()
        open(31,35)
        press(row.needBtn)
        press(DFUIRollFrame2.greedBtn)
        check("31:1 32:2")
    end)
    case("3 取消拾取绑定确认后可以立即重新选择",function()
        open(41,41)
        local vote=RollOnLoot
        RollOnLoot=function(id,mode)
            if mode==0 then vote(id,mode) else fire("CONFIRM_LOOT_ROLL",id) end
        end
        press(row.needBtn)
        check("")
        press(row.passBtn)
        check("41:0")
        RollOnLoot=vote
    end)
end

local failed,passed=getResult()
if table.getn(failed)>0 then error(table.getn(failed).." 个用例失败，"..passed.." 个通过",0) end
log("PASS: "..passed.." 个用例，队长分配菜单和投骰误点保护 "..GetLocale())
