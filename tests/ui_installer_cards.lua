-- Drive the welcome controls in the real wizard. Widths are estimates in UI units.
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
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
-- Until the shared manifests are merged, load the same file at the end of the fixture.
if not DFUI.UIStrings["看看会改什么"] then dofile("data/installer_locale.lua") end
local K=DFUI.Presets
local equal,copy=W.SameSnapshot,DFUI.Tweaks.Clone
local reloads=0
function ReloadUI() reloads=reloads+1 end
local function click(b)
    assert(b:IsShown() and not b.disabled and b:GetScript("OnClick"),tostring(K.step))
    fire(b,"OnClick")
end
local function saved()
    return {DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_PlatesCharacter,DFUI_MeterDB,
        DFUI_TweaksMigration,DFUI_NameplateMigration}
end
local function caption(w,expected)
    local s=w:GetText()
    assert(s and s~="" and not w.dfFullCaption,tostring(w.dfFullCaption or s))
    if expected then assert(s==expected,s.." expected "..expected) end
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(s,"[\228-\233][\128-\191][\128-\191]"),s)
    end
end
local function bounds(parent,list)
    for i,a in ipairs(list) do
        assert(a:IsShown() and a.x>=0 and a.y<=0 and a.x+a.w<=parent.w and a.h-a.y<=parent.h,i)
        for j=1,i-1 do
            local b=list[j]
            assert(a.x+a.w<=b.x or b.x+b.w<=a.x or a.y-a.h>=b.y or b.y-b.h>=a.y,i.."/"..j)
        end
    end
end
local sw,sh,scale
function GetCVar(k)
    if k=="gxResolution" then return sw.."x"..sh end
    if k=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return scale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end

-- Make both the default and sparse layouts observable in the diff.
DFUI.tempDB.Bars.mainBarScale=1.1
DFUI.tempDB.Auras.buffBarSize=30
local original=copy(saved())
local f,panel
for _,ui in ipairs({1,.8}) do
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        sw,sh,scale=size[1],size[2],ui
        K:Open("welcome",true)
        f=K.frame
        panel=f.welcome
        local effective=f:GetScale()*UIParent:GetEffectiveScale()
        assert(f.w*effective<=sw and f.h*effective<=sh and K.pages==1)
        assert(K:Environment().fonts==tonumber(arg[2]))
        bounds(f,{panel,f.routes[1],f.routes[2],f.routes[3],f.hud,f.notes[6],f.cancel,f.skip,f.extra,f.more,f.go})
        assert(table.getn(panel.cards)==3 and table.getn(panel.roles)==5)
        local controls={panel.heading,panel.more}
        for i,b in ipairs(panel.cards) do
            table.insert(controls,b)
            bounds(b,{b.text,b.barLabel,b.bar,b.buffLabel,b.buff})
            caption(b.text,K:Text(K.layouts[i]))
            caption(b.barLabel) caption(b.buffLabel,assert(DFUI.UIStrings["增益图标大小"]))
        end
        for i,b in ipairs(panel.roles) do
            table.insert(controls,b)
            caption(b.text,K:Text(K.roles[i]))
        end
        bounds(panel,controls)
        caption(panel.heading) caption(panel.more.text)
        caption(f.routes[1].text,assert(DFUI.UIStrings["看看会改什么"]))
        caption(f.skip.text,assert(DFUI.UIStrings["跳过，保持现在的界面"]))
        caption(f.go.text,K.L("应用"))
        caption(f.extra.text,assert(DFUI.UIStrings["自动操作默认关闭"]))
        click(f.cancel)
    end
end
assert(equal(original,saved()))
log("PASS welcome bounds",GetLocale(),arg[2],"4 resolutions","UI 1.0 / 0.8")

-- Reopening the wizard must not opt a returning player into a base layout.
K:Open("welcome",false)
assert(not K.first and not K.options.base and not next(K.options.auto))
for _,b in ipairs(panel.cards) do assert(not b.marker:IsShown()) end
click(panel.cards[3]) click(panel.roles[2])
assert(K.options.scopes.layout and K.options.scopes.units and K.options.scopes.bars)
for _,route in ipairs({{panel.more,"role"},{f.extra,"auto"},{f.more,"library"},
    {f.routes[2],"layout"},{f.routes[3],"import"},{f.go,"confirm"}}) do
    click(route[1])
    assert(K.step==route[2] and not panel:IsShown())
    click(f.back)
    assert(K.step=="welcome" and panel.cards[3].marker:IsShown() and panel.roles[2].marker:IsShown())
end
click(f.skip)
assert(not f:IsShown() and reloads==0 and equal(original,saved()))
-- Direct confirmation must also respect draft and stale-plan guards.
W.draft={}
K:Open("welcome",true)
assert(f.go.disabled and not f.go:GetScript("OnClick"))
click(f.cancel)
W.draft=nil
K:Open("welcome",true)
click(panel.cards[2]) click(f.go)
assert(K.step=="confirm" and K.plan.canFork)
click(f.rows[2].button)
assert(K.step=="review" and not K.plan.options.fork)
click(f.back)
assert(K.step=="welcome" and panel.cards[2].marker:IsShown())
click(f.go)
local width=DFUI.tempDB.Raid.width
DFUI.tempDB.Raid.width=width+1
click(f.go)
assert(K.step=="confirm" and K.message and reloads==0)
DFUI.tempDB.Raid.width=width
click(f.cancel)
assert(equal(original,saved()))
DFUI_CUR_PROFILE.__setupPending=DFUI.profileCharacter
K:Open("welcome")
assert(K.first)
click(panel.cards[2]) click(panel.roles[1]) click(f.skip)
-- Only the two existing onboarding flags may change on a first-run dismissal.
local dismissed=copy(original)
dismissed[4][DFUI.profileCharacter.."_firstRun"]=true
assert(equal(dismissed,saved()) and reloads==0 and not f:IsShown())
log("PASS navigation, confirmation guards and skip",GetLocale())

local function off(db)
    for _,k in ipairs(K.automatic) do
        local m=k=="autoloot" and "Loot" or "Assist"
        assert(db[m][k]==false,k)
    end
    assert(not db.SuperWoW.autoloot and not db.SuperWoW.shiftloot)
end
local function verify(plan,layout,role,card)
    local a=plan.after
    local db=a.profile
    assert(a.selection.layout==layout and a.selection.role==role)
    local data=layout=="expedition" and DFUI.expedition.profile or
        layout=="compact" and K.compact or DFUI:ImportCandidate({},true)
    assert(db.Bars.mainBarScale==data.Bars.mainBarScale and db.Auras.buffBarSize==data.Auras.buffBarSize)
    caption(card.bar,string.format("%.0f%%",data.Bars.mainBarScale*100))
    caption(card.buff,tostring(data.Auras.buffBarSize))
    local anchors=data._FramePos
    if layout=="classic" then anchors=DFUI.defaultFramePos end
    assert(equal(db._FramePos.PlayerFrame,anchors.PlayerFrame))
    local layer=K.roleLayer[role]
    assert(db.Raid.width==(layer.Raid.width or data.Raid.width))
    assert(db.Raid.compact==layer.Raid.compact)
    if layer.mode then assert(a.meter[1].mode==layer.mode) end
    if layout=="expedition" then assert(a.meter[1].width==DFUI.expedition.meter[1].width) end
    off(db)
    local found={}
    for i,r in ipairs(plan.rows) do
        local id=r.m.."."..r.k
        assert(string.find(K.entries[i].tip,id,1,true),id)
        found[id]=r.new
    end
    assert(found["Bars.mainBarScale"]==data.Bars.mainBarScale and found["Auras.buffBarSize"]==data.Auras.buffBarSize)
end

-- Build the reference from the preset service independently of UI callbacks.
local count=0
for i,layout in ipairs(K.layouts) do
    for j,role in ipairs(K.roles) do
        -- Each simulated reload starts from the same untouched character.
        local start=copy(original)
        DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PROFILES,DFUI_CUR_PROFILE=start[1],start[2],start[3],start[4]
        DFUI_PlatesCharacter,DFUI_MeterDB=start[5],start[6]
        DFUI_TweaksMigration,DFUI_NameplateMigration=start[7],start[8]
        DFUI.Tweaks.state=DFUI_TweaksMigration[DFUI_CUR_PROFILE.player]
        local opts=K:Options(true)
        opts.layout,opts.role,opts.compatOnly=layout,role,false
        local expected=assert(K:Preview(opts))
        local before=copy(saved())
        K:Open("welcome",true)
        click(panel.cards[i]) click(panel.roles[j])
        for n,b in ipairs(panel.cards) do assert(b.marker:IsShown()==(n==i)) end
        for n,b in ipairs(panel.roles) do assert(b.marker:IsShown()==(n==j)) end
        assert(equal(f.scene.profile,expected.after.profile))
        click(f.routes[1])
        assert(K.step=="review" and equal(K.plan.rows,expected.rows) and equal(K.plan.after,expected.after))
        verify(K.plan,layout,role,panel.cards[i])
        click(f.back)
        assert(K.step=="welcome" and panel.cards[i].marker:IsShown() and panel.roles[j].marker:IsShown())
        click(f.go)
        assert(K.step=="confirm" and equal(K.plan,expected) and equal(before,saved()) and reloads==count)
        click(f.go)
        count=count+1
        assert(reloads==count and not f:IsShown(),tostring(K.message))
        assert(equal(DFUI:ProfileSnapshot(),expected.after.profile),layout.."/"..role)
        assert(equal(DFUI_MeterDB,expected.after.meter) and equal(DFUI_PlatesCharacter.config,expected.after.plate))
        assert(equal(K:State().selection,expected.after.selection))
        off(DFUI.tempDB)
    end
end
assert(count==15)
log("PASS installer cards",GetLocale(),arg[2],count,"previews and confirmed applications")
