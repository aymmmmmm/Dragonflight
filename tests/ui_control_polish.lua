-- Exercise the shared popup, including the controls that live outside the
-- scroll frame. Glyph widths are estimates in UI units, not client pixels.
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    for ch in string.gfind(fs.text or "","[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local T,skin=DFUI.tools,DFUI.gui.SettingsSkin
local function click(b) fire(b,"OnClick") end
local called,hover={},nil
local list={}
for i=1,96 do list[i]="option"..i end
local b=T.CreateIndiDropDown(base.mainFrame,nil,list,128,32,function(v) table.insert(called,v) end)
local p=b.popup
assert(b.dfSettingsPopup)
skin.MenuArrow(b)
b.searchGroups=true
b:SetChoiceHover(function(v) hover=v end)
local long=string.rep(DFUI.L("文字与缩放").." ",35).."Needle"
b.choiceLabel=function(v) return v=="option50" and long or DFUI.L("显示").." "..v end
b.isItemEnabled=function(v) return v~="option51" end
b.selectedValue=list[50]
local rows={}
for _,f in ipairs(frames) do
    if f.parent==p and f.itemText then rows[f.itemText]=f end
end
local selected,disabled=rows.option50,rows.option51
local function filter(word)
    p.query:SetText(word)
    fire(p.query,"OnTextChanged")
end
local size,ui
function GetCVar(k)
    if k=="gxResolution" then return size[1].."x"..size[2] end
    if k=="uiScale" then return tostring(ui) end
    return "1"
end
function UIParent:GetEffectiveScale() return size[2]/768*ui end
local cases=0
for _,pixels in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    size=pixels
    for _,zoom in ipairs({.8,1}) do
        ui=zoom
        for _,ratio in ipairs({.85,1}) do
            b:SetScale(UIParent:GetEffectiveScale()*ratio)
            local sw,sh=DFUI:GetScreenSizeFor(b)
            for _,left in ipairs({0,sw-b.w}) do
                for _,bottom in ipairs({8,sh-b.h-8}) do
                    b.x,b.y=left,bottom
                    click(b)
                    local center=left+b.w/2+p.x
                    assert(p:IsShown() and p.w<=560 and center-p.w/2>=7.99 and center+p.w/2<=sw-7.99)
                    assert(math.abs(p.scale-ratio)<.0001)
                    if p.anchor=="TOP" then assert(bottom>sh/2 and p.h+2<=bottom)
                    else assert(p.anchor=="BOTTOM" and bottom<sh/2 and p.h+2<=sh-bottom-b.h) end
                    local title=p.queryTitle
                    assert(title.x+DFUI.MeasureWidth(title:GetText(),title)+8<=p.query.x)
                    assert(p.query.x+p.query.w+8<=p.w)
                    assert(selected:IsShown() and selected.dfMenuCheck:IsShown() and selected.dfMenuBand:IsShown())
                    assert(selected.text.x>=21 and selected.text.justification=="LEFT")
                    assert(selected.text.dfFullCaption==long and selected.text:GetText()~=long)
                    assert(DFUI.MeasureWidth(selected.text:GetText(),selected.text)+selected.text.x+8<=selected.w)
                    assert(disabled:IsShown() and disabled.dfOff and not disabled.dfMenuCheck:IsShown())
                    fire(selected,"OnEnter")
                    assert(GameTooltip:IsOwned(selected) and GameTooltip:GetText()==long and hover==list[50])
                    click(disabled)
                    assert(p:IsShown() and not called[1])
                    local height=p.h
                    filter("needle")
                    assert(selected:IsShown() and not disabled:IsShown() and p.h<height)
                    assert(not GameTooltip:IsOwned(selected) and not hover)
                    fire(selected,"OnEnter")
                    assert(hover==list[50])
                    filter("zzz")
                    assert(not hover)
                    fire(p.query,"OnEnterPressed")
                    assert(p.empty:IsShown() and p:IsShown() and not selected:IsShown())
                    click(selected)
                    assert(not called[1])
                    filter("option51")
                    fire(p.query,"OnEnterPressed")
                    assert(p:IsShown() and not called[1])
                    W:Escape()
                    assert(not p:IsShown() and not T.DropDownOpen())
                    cases=cases+1
                end
            end
        end
    end
end
click(b)
fire(p.query,"OnEnterPressed")
assert(not p:IsShown() and b.selectedValue=="option50" and not called[1])
click(b)
filter("needle")
fire(p.query,"OnEnterPressed")
assert(not p:IsShown() and called[1]=="option50" and b.selectedValue=="option50")
click(selected)
assert(not called[2])
click(b)
local prev,nextPage
for _,f in ipairs(frames) do
    if f.parent==p and f.kind=="Button" then
        if f.anchor=="BOTTOMLEFT" then prev=f elseif f.anchor=="BOTTOMRIGHT" then nextPage=f end
    end
end
for i=1,12 do click(prev) end
assert(prev.dfOff and not nextPage.dfOff and rows.option1:IsShown())
for i=1,12 do click(nextPage) end
assert(not prev.dfOff and nextPage.dfOff and rows.option96:IsShown())
arg1=1 fire(rows.option96,"OnMouseWheel")
assert(not rows.option96:IsShown() and not nextPage.dfOff)
b:Disable()
assert(not T.DropDownOpen() and b.dfMenuArrow:GetAlpha()<1)
click(b) b:StepChoice(2)
assert(not p:IsShown() and not called[2])
b:Enable()
assert(b.dfMenuArrow:GetAlpha()==1)
-- A custom tooltip takes precedence over a clipped caption. A later reflow
-- must still recover the original text without changing the choice key.
skin.ChoiceLabel(b,long)
local clipped=b.text:GetText()
b:SetScript("OnEnter",function() T.ShowPanelTip(b,"ANCHOR_LEFT","Own tip") end)
b:SetScript("OnLeave",T.LeavePanelTip)
fire(b,"OnEnter")
assert(GameTooltip:IsOwned(b) and GameTooltip:GetText()=="Own tip")
fire(b,"OnLeave")
assert(not GameTooltip:IsOwned(b))
b:SetWidth(DFUI.MeasureWidth(long,b.text)*3+64)
skin.ChoiceLabel(b,clipped)
assert(b.text:GetText()==long and not b.text.dfFullCaption and b.selectedValue=="option50")

-- Enter after paging selects the first visible option if the original one
-- has left the viewport. A stale key event must not select a second item.
b:SetWidth(128)
click(b)
for i=1,12 do click(nextPage) end
assert(rows.option96:IsShown() and not selected:IsShown())
local first
for _,item in ipairs(list) do if rows[item]:IsShown() then first=item break end end
fire(p.query,"OnEnterPressed")
fire(p.query,"OnEnterPressed")
assert(not p:IsShown() and called[2]==first and not called[3])

-- Reflowing a search via the preview toolbar must keep the selected shortcut.
DFUI_CUR_PROFILE.__simple=true
IsShiftKeyDown=function() return false end
W:Open("玩家")
W:Search("界面字体")
-- A cross-page search must not inherit the player preview.
assert(not A.shown and not A.panel:IsShown() and S.results[1].id=="open.appearance.font" and S.results[2])
fire(S.edit,"OnTabPressed")
W:Results(true)
assert(W.resultIndex==1 and W.resultHighlight:IsShown() and not A.shown)
-- With a single owner the toolbar is usable again, including after a
-- cross-page search. Exercise the actual resize handler with multiple rows.
W:Search("Player.text")
assert(A.shown and A.kind=="Unit" and A.resize:IsShown() and S.results[2])
fire(S.edit,"OnTabPressed")
assert(W.resultIndex==1 and W.resultHighlight:IsShown())
local oldSize=A.large
click(A.resize)
assert(A.large~=oldSize)
assert(W.resultIndex==1 and W.resultHighlight:IsShown())
fire(S.edit,"OnTabPressed")
assert(W.resultIndex==2)

-- Deliver the end of a drag or a delayed click after a dependency changed.
-- The value, the displayed control and the latest edit must remain consistent.
W:Open("玩家")
W:Search("Player.healthSize")
local function textOn(enabled)
    local master=W.rows["Player.textShow"].input
    master:SetChecked(enabled)
    click(master)
    fire(W.body,"OnUpdate")
end
textOn(false)
local number=W.rows["Player.healthSize"].input
local initial=number:GetValue()
assert(number.isDisabled and initial==DFUI:GetTempDB("Player","healthSize"))
number:SetValue(initial+1)
assert(number:GetValue()==initial and initial==DFUI:GetTempDB("Player","healthSize"))
W:Search("Player.textMaxShow")
local child=W.rows["Player.textMaxShow"].input
local checked=DFUI:GetTempDB("Player","textMaxShow")
assert(child.isDisabled)
child:SetChecked(not checked)
click(child)
assert((child:GetChecked() and true or false)==checked and DFUI:GetTempDB("Player","textMaxShow")==checked)
assert(S:HistoryCopy()[1]=="Player.textShow")
textOn(true)
assert(not child.isDisabled)
child:SetChecked(not checked)
click(child)
assert(DFUI:GetTempDB("Player","textMaxShow") == (not checked))

-- A sync while another addon owns plates must keep the live selector locked.
W:Search("Nameplates.renderMode")
local mode=S.entries["Nameplates.renderMode"]
local selector=W.rows[mode.id].input
local owner=ShaguPlates
ShaguPlates={}
S:Sync(mode)
click(selector)
assert(selector.dfExternal and selector.dfChoiceDisabled and not selector.popup:IsShown())
ShaguPlates=owner
S:Sync(mode)
click(selector)
assert(not selector.dfExternal and not selector.dfChoiceDisabled and selector.popup:IsShown())
W:Escape()

-- An inactive colour control must neither consume Shift-wheel nor save a
-- partial drag when the parent switches off before the event is delivered.
W:Search("Chat.chatColor")
local colour=W.rows["Chat.chatColor"].input
local old=colour:GetValue()
local rgb=DFUI:GetTempDB("Chat","chatColor")
colour.dfParentOff=true
local wheel
function base:ScrollByWheel(delta) wheel=delta end
IsShiftKeyDown=function() return true end
arg1=1 fire(colour,"OnMouseWheel")
assert(wheel==1 and colour:GetValue()==old)
colour:SetValue(old+1)
assert(colour:GetValue()==old and DFUI:GetTempDB("Chat","chatColor")==rgb)
print("PASS popup layout, clipping, hover, paging, filtering and disabled choices",GetLocale(),arg[2],cases)
