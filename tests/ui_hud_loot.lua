-- Use the live Loot module instead of the generic editor fixture's empty frame.
DFUI_TEST_PARTS=true
local E,I,open,find,run,fire,click,frame,frames,screen=dofile("tests/ui_edit_panels.lua")
DFUI_TEST_PARTS=nil
DFUILootFrame,DFUI.lootFrame=nil,nil
LootFrame=CreateFrame()
UISpecialFrames=UISpecialFrames or {}
ITEM_QUALITY_COLORS={[0]={r=.5,g=.5,b=.5},{r=1,g=1,b=1},{r=0,g=1,b=0},{r=0,g=.44,b=1},{r=.6,g=.2,b=1}}
local function unexpected() error("editor touched live loot") end
GetNumLootItems,GetLootSlotInfo,LootSlot,CloseLoot=unexpected,unexpected,unexpected,unexpected
local n=table.getn(frames)
run("Loot")
event="PLAYER_ENTERING_WORLD" fire(frames[n+1],"OnEvent") event=nil
local id,loot="DFUILootFrame",assert(DFUI.lootFrame)
local base=frame(nil)
for _,key in ipairs({"GetPoint","GetEffectiveScale","GetRight","GetBottom","IsVisible"}) do loot[key]=base[key] end
local function fx(p) return string.find(p,"LEFT") and 0 or string.find(p,"RIGHT") and 1 or .5 end
local function fy(p) return string.find(p,"TOP") and 0 or string.find(p,"BOTTOM") and 1 or .5 end
function loot:GetLeft()
    local w=DFUI:GetScreenSizeFor(self)
    return w*fx(self.point)+self.x-self.w*fx(self.anchor)
end
function loot:GetTop()
    local _,h=DFUI:GetScreenSizeFor(self)
    return h*(1-fy(self.point))+self.y+self.h*fy(self.anchor)
end
local function near(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
local function check(a,s,z)
    assert(a==E.selected and s==loot.hudSample and s.parent==a.box and a.box:IsShown() and s:IsShown())
    assert(not loot:IsShown() and loot.h==60 and loot.w==220)
    near(s:GetScale(),z) near(a.box.w,s.w*z) near(a.box.h,s.h*z)
end
local mx,my=0,0
function GetCursorPosition() return mx,my end
DFUI.tempDB.Loot.quality_glow=true
DFUI.tempDB.Loot.glow_threshold=3
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({1,.8}) do
        screen(size[1],size[2],scale)
        local info=scale==1
        DFUI.tempDB.Loot.show_item_type=info
        I:Open("editor")
        local a=assert(E.byId[id])
        local b=E.listToggle
        assert(b.w>=160 and b.h>=32 and b.hit[1]<0 and b.hit[2]<0 and b.x+b.w-b.hit[2]<E.stepUndo.x)
        click(b) assert(E.list:IsShown())
        click(b) assert(not E.list:IsShown())
        click(b)
        E.search:SetText(a.name) E:Filter()
        for _,row in ipairs(E.rows) do if row:IsShown() and row.item==a then click(row) end end
        local s,z=assert(a.lootPreview),a.value
        check(a,s,z)
        assert(s.Bg and s.title:GetText()==DFUI.L("物品") and table.getn(s.rows)==4)
        for i,row in ipairs(s.rows) do
            local item=DFUI.gui.Samples.lootItems[i]
            assert(row.icon.path=="Interface\\Icons\\"..item[1] and row.name:GetText()==DFUI.L(item[2]))
            assert(row.quality==item[3] and row.h==(info and 52 or 40))
            local color=item[3]>=3 and ITEM_QUALITY_COLORS[item[3]] or ITEM_QUALITY_COLORS[1]
            assert(row.bg.rgb[1]==color.r and row.bg.rgb[2]==color.g and row.bg.rgb[3]==color.b)
            assert(row.bg.uv[3]==1/256 and row.stroke.uv[3]==79/256 and row.stroke:IsShown())
            assert((not not row.info:IsShown())==info)
            assert((not not row.count:IsShown())==(item[5]>1))
            if item[5]>1 then assert(tonumber(row.count:GetText())==item[5]) end
            assert(not row:GetScript("OnClick") and not row:GetScript("OnEvent"))
        end
        local x,y=a.x,a.y
        arg1="LeftButton" fire(a.box,"OnMouseDown")
        assert(E.drag)
        mx,my=mx+40/E.cursor,my-30/E.cursor
        fire(a.box,"OnMouseUp") arg1=nil
        assert(a.dirty and a.x~=x and a.y~=y)
        check(a,s,z)
        E:Undo() near(a.x,x) near(a.y,y)
        E.quick.IsVisible=E.quick.IsShown
        arg1=1 fire(a.box,"OnMouseWheel") arg1=nil
        check(a,s,z+.05)
        E:Undo() check(a,s,z)
        local slider=find(E.inspector,"Loot.scale",false).slider
        arg1="LeftButton" fire(slider,"OnMouseDown") slider:SetValue(z+.1)
        check(a,s,z+.1)
        fire(slider,"OnMouseUp") arg1=nil
        check(a,s,z+.1)
        I:Close()
        assert(not s:IsShown() and not loot:IsShown() and not DFUI_FRAMEPOS[id])
        near(loot:GetScale(),z)
    end
end
local a=open(id)
local s=assert(a.lootPreview)
a.pin="BOTTOMRIGHT"
E:Change(420,260)
local x,y=a.x,a.y
E:Commit()
assert(DFUI_FRAMEPOS[id] and DFUI_FRAMEPOS[id].point=="BOTTOMRIGHT",DEFAULT_CHAT_FRAME.last)
assert(not s:IsShown() and not loot:IsShown())
a=open(id)
near(a.x,x) near(a.y,y)
I:Close()
-- Opening the editor with a live window must not replace or hide the real loot.
loot:Show()
a=open(id)
assert(a.lootPreview==s and not s:IsShown() and loot:IsShown())
near(a.h,loot.h*loot:GetScale())
StaticPopup_Hide=noop
event="LOOT_CLOSED" fire(loot,"OnEvent") event=nil
arg1=.6 fire(E.view,"OnUpdate") arg1=nil
check(a,s,a.value)
loot:Show()
arg1=.6 fire(E.view,"OnUpdate") arg1=nil
assert(not s:IsShown() and loot:IsShown())
near(a.h,loot.h*loot:GetScale())
I:Close()
assert(loot:IsShown())
print("PASS real loot artwork, isolated rows, list toggle, drag, live scale, undo, cancel and saved anchor")

-- The roll window uses the existing per-frame zoom, independently of loot.
DFUI.InitLootRoll()
local roll=assert(DFUIRollAnchor)
for _,key in ipairs({"GetPoint","GetEffectiveScale","GetLeft","GetTop","GetRight","GetBottom","IsVisible"}) do roll[key]=loot[key] end
GetLootRollItemInfo,RollOnLoot=unexpected,unexpected
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({1,.8}) do
        screen(size[1],size[2],scale)
        I:Open("editor")
        local a=assert(E.byId.DFUIRollAnchor)
        assert(a.localScale and a.name=="投骰窗口")
        click(E.listToggle)
        local found
        for _,label in ipairs({"掷骰","roll",DFUI.L("投骰窗口"),"投骰"}) do
            E.search:SetText(label) E:Filter()
            found=nil
            for _,row in ipairs(E.rows) do if row:IsShown() and row.item==a then found=row end end
            assert(found,label)
        end
        fire(found,"OnEnter")
        assert(DFUIRollPreview:IsShown())
        fire(found,"OnLeave")
        assert(not DFUIRollPreview:IsShown())
        click(found)
        local sample=assert(DFUIRollPreview)
        assert(a==E.selected and sample:IsShown() and sample:GetParent()==roll and not sample.round)
        assert(sample.itemName:GetText()==DFUI.L("紫晶戒指") and sample.timer:GetValue()==21)
        assert(sample.needBtn.count:GetText()=="2" and sample.greedBtn.count:GetText()=="1")
        local function aligned()
            local z=roll:GetScale()
            fire(sample,"OnUpdate")
            local stack=sample.relative
            near(a.box.x,(roll:GetLeft()+stack.x-15)*z)
            near(-a.box.y,E.sh-(roll:GetBottom()+stack.y+88)*z)
            near(a.box.w,286*z) near(a.box.h,76*z)
        end
        aligned()
        E.quick.IsVisible=E.quick.IsShown
        arg1=1 fire(a.box,"OnMouseWheel") arg1=nil
        near(roll:GetScale(),1.05) aligned()
        E:Undo() near(roll:GetScale(),1) aligned()
        E.snap=false
        local x,y=a.x,a.y
        arg1="LeftButton" fire(a.box,"OnMouseDown")
        mx,my=mx+35/E.cursor,my+24/E.cursor
        fire(a.box,"OnMouseUp") arg1=nil
        near(a.x,x+35) near(a.y,y-24) aligned()
        I:Close()
        assert(not sample:IsShown() and not DFUI_FRAMEPOS.DFUIRollAnchor)
    end
end
I:Open("editor")
a=E.byId.DFUIRollAnchor
E:Select(a)
E:Adjust("value",1.25)
E:Change(380,215)
E:Commit()
assert(DFUI_FRAMEPOS.DFUIRollAnchor and not DFUIRollPreview:IsShown())
I:Open("editor")
a=E.byId.DFUIRollAnchor
E:Select(a)
near(a.value,1.25) near(a.x,380) near(a.y,215)
assert(DFUIRollPreview:IsShown())
I:Close()
print("PASS rolls via all frames, localized search, real item art, selection bounds, drag, zoom, cancel, save and reopen")
