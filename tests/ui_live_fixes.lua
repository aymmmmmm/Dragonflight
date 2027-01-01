-- Regression cases from the 2026-12-29 client screenshots. The mock cannot
-- paint, so check creation parents, not just the final IsShown flag.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    f.createdUnder=parent
    function f:SetMultiLine(v) self.multiline=v end
    function f:SetMaxLetters(n) self.maxLetters=n end
    function f:HighlightText(...) self.highlight=arg.n end
    return f
end
local function checkBox(id)
    local r=assert(S.entries[id],id)
    local row=assert(W.rows[id],id)
    local b=assert(row.input,id)
    assert(b~=r.widget and b.createdUnder==row and b:GetParent()==row,id)
    assert(row:IsShown() and b:IsShown() and b.dfCheck and not row.old,id)
    assert((not not b:GetChecked())==S:Values(r),id)
    assert(r.widget:GetParent()~=row,id)
    return b
end
W:Open("模块开关")
local n=0
for _,row in ipairs(W.visible) do
    if row.id then checkBox(row.id) n=n+1 end
end
assert(n==9,n)
local box=checkBox("Player.enabled")
local v=DFUI.tempDB.Player.enabled
for _,enabled in ipairs({not v,v}) do
    box:SetChecked(enabled)
    click(box)
    assert(DFUI.tempDB.Player.enabled==enabled and (not not S.entries["Player.enabled"].widget:GetChecked())==enabled)
end
for _,id in ipairs({"Errors.bugAutoToast","Errors.bugOnlyDFUI"}) do
    local r=S.entries[id]
    W:Open(W.routes[id].object.name)
    local w=checkBox(id)
    local old=S:Values(r)
    for _,value in ipairs({not old,old}) do
        w:SetChecked(value) click(w)
        assert(S:Values(r)==value and (not not r.widget:GetChecked())==value)
        assert(DFUI.errors.prefs[id=="Errors.bugOnlyDFUI" and "onlyDFUI" or "autoToast"]==value)
    end
end
W:Open("接受与交还任务")
local b=checkBox("Assist.autoQuestAccept")
assert(not b:GetChecked())
b:SetChecked(true) click(b)
assert(W.modal:IsShown() and not b:GetChecked() and not DFUI.tempDB.Assist.autoQuestAccept)
W:Escape()
assert(not W.modal:IsShown() and not DFUI.tempDB.Assist.autoQuestAccept)
W:Open("辅助功能") checkBox("Assist.masterOn")
W:Open("档案")
local profile=base.scrollChildren[3].profile
local serialize=DFUI.SerializeProfile
local encoded=string.rep("DFUI1#abc~",10500).."中文한"
function DFUI:SerializeProfile() return encoded end
click(profile.exportBtn)
DFUI.SerializeProfile=serialize
local sheet=assert(W.sheet)
assert(sheet.status:GetText()=="105003 "..DFUI.L("字符"))
local copy=sheet.editBox
assert(sheet.createdUnder==W.body and copy.createdUnder==sheet.inputBG)
assert(copy.multiline==false and copy.maxLetters==0 and copy:GetText()==encoded and copy.highlight==0)
local h=sheet:GetHeight()
W:Search("Player.healthSize") W:Escape()
assert(W.sheet==sheet and sheet.editBox==copy and copy:GetText()==encoded)
fire(copy,"OnEscapePressed")
click(profile.importBtn)
assert(W.sheet==sheet and sheet:GetHeight()>h and not copy:IsShown())
local edit=sheet.editBox
assert(edit~=copy and edit.multiline and edit:GetText()=="" and edit:GetParent().child==edit)
local old='DFUI1#5684~Auras:watchNames="真言术：韧||恢复"'
edit:SetText(old..old)
fire(edit,"OnTextChanged")
click(sheet.importBtn)
assert(not sheet.preview and sheet.status:GetText()==DFUI.L("分享码重复，请清空后只粘贴一次"))
edit:SetText(old)
fire(edit,"OnTextChanged")
click(sheet.importBtn)
assert(sheet.preview and sheet.preview.data.Auras.watchNames=="真言术：韧|恢复")
fire(edit,"OnEscapePressed")
click(profile.migrate)
local f=W.sheet
assert(f.createdUnder==W.body and f.apply.createdUnder==f and f.back.createdUnder==f)
assert(f.prev:IsShown() and f.next:IsShown() and f.back:IsShown() and f.apply:IsShown())
assert(f.pages>1)
click(f.next)
assert(f.page==2)
click(f.prev)
assert(f.page==1)
click(f.apply)
assert(W.modal:IsShown())
arg1=-1 fire(f,"OnMouseWheel") arg1=nil
assert(f.page==1)
W:Escape() click(f.back)
assert(not W.sheet)
CreateFrame=create

-- Force the canvas to measure wider glyphs than UIParent. A single failed
-- measurement would otherwise leave the last digits or the % clipped.
W:Open("目标的目标")
local probe=assert(A.barMeasure)
function probe:GetStringWidth()
    return string.len(self:GetText())*self.fontSize*.71
end
local function fits(value)
    for i=1,A.nf do
        local fs=A.texts[i]
        if fs:GetText()==value then
            local minWidth=math.ceil(string.len(value)*fs.fontSize*.71)+math.ceil(2/A.canvas:GetEffectiveScale())
            assert(fs.previewW>=minWidth,value)
            return
        end
    end
    error(value)
end
-- The mock only returns a frame's local scale. Include both real parents.
local getScale=A.canvas.GetEffectiveScale
function A.canvas:GetEffectiveScale()
    return self:GetScale()*base.mainFrame:GetScale()*UIParent:GetEffectiveScale()
end
for _,scale in ipairs({1,.8}) do
    for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        viewport(screen[1],screen[2],scale)
        W:Open("目标的目标")
        fits("660/1000") fits("53/100")
        click(A.resize) fits("660/1000")
        click(A.resize) fits("660/1000")
        DFUI.tempDB.Player.noPercent=false
        W:Open("玩家")
        fits("66%") fits("53%")
    end
end
A.canvas.GetEffectiveScale=getScale
viewport(1366,768,1)
probe.GetStringWidth=nil

-- A drag must keep the current slider until mouse-up, then update the
-- history in place in both the common and all-settings dashboard.
local key="Player.playerDarkMode"
S:Favorite(key,true)
for _,simple in ipairs({false,true}) do
    DFUI_CUR_PROFILE.__simple=simple
    S:RestoreHistory({})
    W:Open("概览")
    local r=S.entries[key]
    local input=assert(W.rows[key].input)
    local before=S:Values(r)
    local after=before==0 and .1 or 0
    local function hasChange()
        for _,row in ipairs(W.visible) do
            if row.text and string.find(row.text:GetText(),"→",1,true) then return true end
        end
    end
    assert(not hasChange())
    fire(input,"OnMouseDown")
    input:SetValue(after)
    fire(W.body,"OnUpdate")
    assert(not hasChange() and W.drag)
    fire(input,"OnMouseUp")
    fire(W.body,"OnUpdate")
    assert(hasChange() and S:HistoryCopy()[1]==key and W.current.name=="概览")
    W:Undo()
    assert(S:Values(r)==before)
end

local K=DFUI.Presets
DFUI.tempDB.Auras.buffBarSize=25
DFUI.tempDB.Auras.playerAuraSize=20
DFUI.tempDB.Auras.partyAuraSize=15
DFUI.tempDB.Auras.targetAuraSize=12
K:Open("scope",true)
local wizard=K.frame
K.options.layout="compact" K.options.role=K.roles[5] K:Go("review")
assert(K.step=="review")
local titles={}
for i,r in ipairs(K.plan.rows) do
    if r.m=="Auras" and string.find(r.k,"Size$") then
        local entry=K.entries[i]
        assert(string.find(entry.tip,"Auras."..r.k,1,true))
        assert(not titles[entry.name],entry.name)
        titles[entry.name]=r.k
        titles[r.k]=entry.name
    end
end
assert(titles.buffBarSize and titles.playerAuraSize and titles.targetAuraSize and titles.partyAuraSize)
if GetLocale()=="zhCN" then
    assert(titles.buffBarSize=="独立增益栏 · 图标大小")
    assert(titles.partyAuraSize=="队伍光环 · 图标大小")
    assert(titles.playerAuraSize=="玩家光环 · 图标大小")
    assert(titles.targetAuraSize=="目标光环 · 图标大小")
end
click(wizard.cancel)
log("PASS settings first visit, dialogs, 8 preview views, home history and aura labels",GetLocale(),arg[2])
