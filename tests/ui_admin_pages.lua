-- Lua 5.0.3, disposable addon copy. Widths are estimates in UI units.
local log=print
date=os.date
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    local text=string.gsub(fs.text or "","|c%x%x%x%x%x%x%x%x","")
    text=string.gsub(text,"|r","")
    for ch in string.gfind(text,"[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil

run("Gui-info")
local N=DFUI.Tweaks
local function click(b)
    assert(b:IsShown() and not b.disabled and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function page(name)
    W:Open(name)
    local f=base.scrollFrame.child
    assert(f.layoutSettings and f:IsShown() and f:GetScale()==1 and f.w==W.listWidth,name)
    return f
end
local function button(b,parent)
    assert(b.dfFace and b.x>=0 and b.x+b.w<=parent.w and b.text.fontSize+3<=b.h,b.text:GetText())
    assert(DFUI.MeasureWidth(b.text:GetText(),b.text)<=b.w-8,b.text:GetText())
end
local function checkMigration(f)
    assert(f.w<=W.listWidth and f:GetScale()==1 and f.h<=500)
    assert(table.getn(f.lines)==8 and f.lines[1].y==96)
    for _,line in ipairs(f.lines) do
        button(line.button,f)
        if line.row then
            assert(line.group:GetText()~="" and line.name:GetText()~="")
            assert(line.group.x+DFUI.MeasureWidth(line.group:GetText(),line.group)<line.name.x)
        end
        assert(line.change.x<line.button.x and line.hits[2].x+line.hits[2].w==line.button.x)
    end
    for _,b in ipairs({f.apply,f.copy,f.saveGrid,f.restore,f.clean,f.back,f.prev,f.next}) do button(b,f) end
    assert(f.status.x+f.status.w<f.prev.x)
    if f.pages>1 then click(f.next) assert(f.page==2) click(f.prev) assert(f.page==1) end
end
local function errors()
    local d=page("错误列表").diagnostics
    assert(d.settings:IsShown() and d.detailFrame.x+d.detailFrame.w==d.toolbarFrame.w)
    local a,b=d.cbOnlyDFUI,d.cbAutoToast
    assert(a.x+a.areaGlow.w<b.x and b.x+b.areaGlow.w<d.settings.x)
    for _,btn in ipairs(d.tools) do button(btn,d.toolbarFrame) end
    d.page=1
    d:RefreshList()
    click(d.next)
    click(d.rowPool[1])
    assert(d.selected.n==40 and string.find(d.detailEdit:GetText(),"trace"))
    click(d.prev)
    return b.x-a.x-a.areaGlow.w,d.settings.x-b.x-b.areaGlow.w
end
local function modules()
    local f=page("批量管理")
    local n=0
    for _,r in pairs(S.entries) do
        if r.tab==4 then
            local cb=assert(r.widget,r.m)
            local group=cb.parent
            assert(group:IsShown() and group.x+group.w<=f.w and -group.y+group.h<=f.h,r.m)
            assert(cb.dfCheck and cb.x+cb.areaGlow.w<=group.w and cb.areaGlow.w<=cb.labelLimit+26,r.m)
            assert(DFUI.MeasureWidth(cb.label:GetText(),cb.label)<=cb.labelLimit,r.m)
            n=n+1
        end
    end
    assert(n>20)
end
local function raid()
    local f=page("团队工具")
    local c=S.raidCard
    assert(c.width==f.w-20 and c.nav.w==c.width)
    for _,k in ipairs({"width","height","gap"}) do
        local w=c.quick[k]
        assert(DFUI.MeasureWidth(w.label:GetText(),w.label)+17<c.width-w.w-61,k)
    end
    click(c.tabs.more)
    for _,b in pairs(c.tabs) do
        if b:IsShown() then assert(b.tabLeft and b.x+b.w<=c.nav.w) end
    end
    click(c.tabs["八向光环"])
    for _,r in ipairs(S.raidRules) do
        assert(r.label.x+DFUI.MeasureWidth(r.label:GetText(),r.label)<r.input.x and r.input.x+r.input.w<=c.width)
        assert(r.missing.x+r.missing.areaGlow.w<r.color.x)
    end
    click(c.tabs["小队与交互"])
end
local function share()
    local p=page("档案").profile
    click(p.exportBtn)
    local f=assert(W.sheet)
    assert(f:GetScale()==1 and f.h==192 and not f.importBtn:IsShown() and not f.inputBar:IsShown())
    local code=f.editBox:GetText()
    assert(string.len(code)>0)
    click(f.closeBtn)
    click(p.importBtn)
    assert(W.sheet==f and f:GetScale()==1 and f.h==440 and f.w<=W.listWidth)
    for _,b in ipairs({f.modeBtn,f.syncBtn,f.undoBtn,f.importBtn}) do button(b,f) end
    f.editBox:SetText(code)
    click(f.importBtn)
    assert(f.preview and f.status:GetText()~="")
    click(f.closeBtn)
    assert(not W.sheet and not f.preview)
    local backup,at=N.state.backup,N.state.backupAt
    N.state.backup,N.state.backupAt={},1234567890
    W:Open("迁移与恢复")
    checkMigration(assert(W.sheet))
    click(W.sheet.restore)
    local status=W.sheet.status
    assert(string.find(status:GetText(),DFUI.L("再点确认"),1,true))
    assert(string.find(status:GetText(),date("%Y-%m-%d %H:%M",N.state.backupAt),1,true))
    assert(W:TextHeight(status,status.w)<=70,status:GetText())
    N.state.backup,N.state.backupAt=backup,at
    click(W.sheet.back)
    NotGridOptions={unitwidth=DFUI.tempDB.Raid.width==90 and 80 or 90}
    N:ShowMigration(assert(N:GridPreview()))
    checkMigration(N.gridDialog)
    assert(N.gridDialog.saveGrid:IsShown() and not N.gridDialog.apply:IsShown())
    click(N.gridDialog.back)
    NotGridOptions=nil
end
DFUI.errors.prefs.onlyDFUI=false
DFUI.errors.list={}
for i=1,50 do DFUI.errors.list[i]={src="DFUI",msg="记录"..i,date="15:29:59",n=i,stack="trace"} end
DFUI.performance["Gui-base"]={time=.03,memory=1}
DFUI.activeScripts["GUI Example"]=true
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({1,.8}) do
        DFUI_CUR_PROFILE.__simple=scale==1
        viewport(size[1],size[2],scale)
        local left,right=errors()
        modules()
        raid()
        assert(page("关于").h>=300 and base.homeControls.timeText)
        local info=page("信息").info
        assert(info.performance.n>=2)
        click(info.scripts.tab)
        assert(info.scripts.tab.tabLeft and info.scripts.n>=2 and not info.performance:IsShown())
        click(info.performance.tab)
        assert(info.performance:IsShown() and not info.scripts:IsShown())
        share()
        log("ADMIN",size[1],size[2],GetLocale(),arg[2],scale,base.mainFrame:GetScale(),UIParent:GetEffectiveScale(),left,right)
    end
end
log("PASS admin pages",GetLocale(),arg[2])
