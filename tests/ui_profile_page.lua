-- Lua 5.0.3, disposable addon copy. Widths are estimates in UI units.
local log=print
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
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local panel=base.scrollChildren[3]
local p=panel.profile
local function click(b)
    assert(b:IsShown() and not b.disabled and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function check()
    assert(panel:IsShown() and panel:GetScale()==1 and panel.w==W.listWidth)
    assert(base.scrollFrame.child==panel and not panel:GetScript("OnMouseWheel"))
    local bounds={}
    for _,f in ipairs(frames) do
        if f.parent==panel and f:IsShown() and f.anchor=="TOPLEFT" then
            local x,y,w,h=f.x,-f.y,f.w,f.h
            if f.kind=="FontString" then
                h=f.fontSize+3
                assert(not f.dfFullCaption and DFUI.MeasureWidth(f:GetText(),f)<=w+.1,f:GetText())
            elseif f.kind=="Button" and f.text then
                assert(f.dfFace and h==32 and f.text.fontSize+3<=h)
                assert(not f.text.dfFullCaption and DFUI.MeasureWidth(f.text:GetText(),f.text)<=w-10,f.text:GetText())
            end
            assert(x>=0 and x+w<=panel.w and y>=0 and y+h<=panel.h)
            for _,r in ipairs(bounds) do
                assert(x+w<=r[1] or x>=r[3] or y+h<=r[2] or y>=r[4],"overlap at "..x..","..y)
            end
            table.insert(bounds,{x,y,x+w,y+h})
        end
    end
    assert(table.getn(bounds)>=12)
end
local player=UnitName("player")
local expedition=DFUI.expedition.name
assert(DFUI:CreateProfile(expedition))
DFUI_CUR_PROFILE[player]=expedition
DFUI_CUR_PROFILE.__profileBackup={name="Default",deleted=false}
W:Open("档案")
check()
assert(p.curText:IsShown() and p.texts[2]:GetText()==expedition and p.texts[2].y==p.curText.y)
assert(not p.expedition:IsShown() and p.switchBtns[1]:IsShown() and not p.switchBtns[2]:IsShown())
assert(not p.copyBtns[1]:IsShown() and p.delBtns[1].profName==expedition)
assert(p.undo:IsShown() and base.scrollRange==0 and not base.slider:IsShown())
assert(p.newProfileBtn.x==p.importBtn.x and p.importBtn.x==p.resetBtn.x and p.resetBtn.x==p.migrate.x)
assert(p.undo.x+p.undo.w==p.resetBtn.x+p.resetBtn.w)
local collapsed=panel.h
click(p.newProfileBtn)
check()
assert(p.editBox:IsShown() and panel.h>collapsed)
p.editBox:SetText("Default")
click(p.createBtn)
assert(p.error==DFUI.L("档案名已存在") and p.editBox:IsShown())
assert(GetLocale()=="zhCN" or p.error~="档案名已存在")
check()
click(p.cancelBtn)
assert(not p.editBox:IsShown() and panel.h==collapsed)
click(p.newProfileBtn)
p.editBox:SetText("Draft")
W:Open("我的收藏")
W:Open("档案")
assert(not p.editBox:IsShown() and not DFUI_PROFILES.Draft and panel.h==collapsed)
local first=p.switchBtns[2]
for i=1,8 do assert(DFUI:CreateProfile("A一二三四五六七八"..i)) end
DFUI_CUR_PROFILE.__profileBackup={name="一二三四五六七八九十",deleted=true}
base.RefreshProfileList()
assert(first==p.switchBtns[2] and first.profName=="A一二三四五六七八1")
local last=p.delBtns[9]
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({1,.8}) do
        viewport(size[1],size[2],scale)
        W:Open("档案")
        check()
        assert(last==p.delBtns[9] and last.profName==expedition and p.curText.y==p.texts[10].y)
        for i=2,10 do
            local name=p.texts[i]:GetText()
            assert(name==p.switchBtns[i].profName and name==p.delBtns[i-1].profName and name==p.copyBtns[i-1].profName)
        end
        assert(base.slider:IsShown() and base.scrollRange>0 and panel.h>W.viewportHeight)
        local previous=arg1
        arg1=-1
        fire(base.scrollFrame,"OnMouseWheel")
        arg1=previous
        assert(base.targetScroll>0)
        base:StopScroll()
        base:SetScrollPosition(base.scrollRange)
        assert(-p.undo.y+p.undo.h-base.scrollRange<=base.scrollFrame:GetHeight())
        base:SetScrollPosition(0)
        log("PROFILE",size[1],size[2],GetLocale(),arg[2],scale,base.mainFrame:GetScale(),UIParent:GetEffectiveScale())
    end
end
click(p.newProfileBtn)
assert(not p.editBox:IsShown())
for i=1,8 do DFUI_PROFILES["A一二三四五六七八"..i]=nil end
DFUI_CUR_PROFILE.__profileBackup=nil
W:Open("档案")
check()
assert(not last:IsShown() and not p.undo:IsShown() and base.scrollRange==0)
local reloads=0
function ReloadUI() reloads=reloads+1 end
click(p.newProfileBtn)
p.editBox:SetText("Raid")
click(p.createBtn)
assert(reloads==1 and DFUI_CUR_PROFILE[player]=="Raid" and DFUI_PROFILES.Raid)
log("PASS profile page",GetLocale(),arg[2])
