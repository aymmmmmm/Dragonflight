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
    local _,size=w:GetFont()
    assert(DFUI.MeasureWidth(s,w)<=w.w and size<=(w.h or w:GetParent().h),s)
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(s,"[\228-\233][\128-\191][\128-\191]"),s)
    end
end
local function bounds(parent,list)
    for i,a in ipairs(list) do
        assert(a.anchor=="TOPLEFT" and a.point=="TOPLEFT" and a.w>0 and a.h>0,i)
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

local function translated(key)
    local s=assert(DFUI.UIStrings[key],key)
    assert(s~="" and (GetLocale()=="zhCN" or GetLocale()=="zhTW" or s~=key),key)
    return s
end
local function fact(card,i,label,detail)
    local r=card.facts[i]
    caption(r.label,translated(label))
    caption(r.value,detail)
    assert(string.find(card.tip,detail,1,true),card.tip)
end
-- Independent reference: fill the profile from factory data, read the two
-- nameplate formats directly, and compare the displayed strings in order.
local factory=DFUI:ImportCandidate({},true)
local dragon=DFUI.PlateSettings.dragonflight[1]
local function checkCard(card,layout)
    assert(table.getn(card.facts)==5)
    local data=layout=="expedition" and DFUI.expedition.profile or layout=="compact" and K.compact or factory
    local bars,raid=data.Bars,data.Raid
    local n=0
    for _,id in ipairs({"One","Two","Three","Four"}) do
        local k="multiBar"..id.."Show"
        if bars[k] or (bars[k]==nil and factory.Bars[k]) then n=n+1 end
    end
    local plate=data.Plate or dragon
    local w,h=plate.width,plate.healthHeight
    if layout=="expedition" then
        local raw=DFUI.expedition.plates.nameplates
        w,h=tonumber(raw.width),tonumber(raw.heighthealth)
    end
    -- Check the stock pairs directly in UI units, measured from the bottom.
    local anchors=layout=="classic" and DFUI.defaultFramePos or data._FramePos
    local left,right=anchors.PlayerFrame,anchors.TargetFrame
    local height=768/scale
    local width=height*sw/sh
    assert(left.point=="LEFT" and (right.point=="RIGHT" or right.point=="BOTTOMRIGHT"))
    local ly=height/2+left.oy
    local ry=(right.point=="RIGHT" and height/2 or 0)+right.oy
    assert(ly>height*.2 and ly<height*.4 and ry>height*.2 and ry<height*.4)
    assert(left.ox<width/3 and -right.ox<width/3)
    local wide=math.max(left.ox,-right.ox)<width/6
    fact(card,1,"玩家 / 目标",translated(wide and "中下靠近两边" or "中下两侧"))
    fact(card,2,"主条 / 额外条",string.format("%.0f%% / %d",bars.mainBarScale*100,n))
    fact(card,3,"团框 / 每列人数",raid.width.." × "..raid.height.." / "..(raid.rows or factory.Raid.rows))
    fact(card,4,"姓名板宽 × 血条高",w.." × "..h)
    fact(card,5,"增益大小 / 小地图",data.Auras.buffBarSize.." / "..translated((data.Map or factory.Map).mapSquare and "方形" or "圆形"))
    for _,key in ipairs({"额外动作条数量","姓名板宽度 × 血条高度","增益图标大小"}) do
        assert(string.find(card.tip,translated(key),1,true),key)
    end
end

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
        local regions={panel,f.title,f.heading,f.environment,f.exit,f.caption,f.zoom,f.hud,f.hint,
            f.cancel,f.skip,f.extra,f.more,f.go}
        if f.bags:IsShown() then table.insert(regions,f.bags) caption(f.bags.text) end
        for _,r in ipairs(f.notes) do table.insert(regions,r) caption(r) end
        for _,r in ipairs({f.title,f.heading,f.environment,f.caption,f.zoom.text,f.hint,f.cancel.text,f.more.text}) do caption(r) end
        assert(not f.back:IsShown() and not f.compare:IsShown() and not f.next:IsShown() and not f.prev:IsShown())
        assert(table.getn(f.routes)==3)
        for i,r in ipairs(f.routes) do
            table.insert(regions,r)
            bounds(r,{r.icon,r.arrow,r.text,r.detail})
            caption(r.text,K.entries[i].caption) caption(r.detail,K.entries[i].name)
            assert(r:GetScript("OnClick") and not r.disabled)
        end
        bounds(f,regions)
        assert(table.getn(panel.cards)==3 and table.getn(panel.roles)==5)
        local controls={panel.heading,panel.more}
        for i,b in ipairs(panel.cards) do
            table.insert(controls,b)
            local parts={b.text}
            for j,r in ipairs(b.facts) do
                table.insert(parts,r.label) table.insert(parts,r.value)
                assert(r.label.y==panel.cards[1].facts[j].label.y and r.value.y==panel.cards[1].facts[j].value.y)
                assert(r.label.y>r.value.y and (j==1 or r.label.y<b.facts[j-1].value.y))
            end
            bounds(b,parts)
            caption(b.text,K:Text(K.layouts[i]))
            checkCard(b,K.layouts[i])
        end
        for i,b in ipairs(panel.roles) do
            table.insert(controls,b)
            bounds(b,{b.text})
            caption(b.text,K:Text(K.roles[i]))
        end
        bounds(panel,controls)
        caption(panel.heading) caption(panel.more.text)
        caption(f.routes[1].text,assert(DFUI.UIStrings["看看会改什么"]))
        caption(f.skip.text,assert(DFUI.UIStrings["跳过，保持现在的界面"]))
        caption(f.go.text,K.L("应用"))
        caption(f.extra.text,assert(DFUI.UIStrings["自动操作默认关闭"]))
        if arg[5]=="views" then log("VIEW",sw,sh,GetLocale(),arg[2],ui,f:GetScale(),effective) end
        click(f.cancel)
    end
end
assert(equal(original,saved()))
log("PASS welcome bounds",GetLocale(),arg[2],"4 resolutions","UI 1.0 / 0.8")

-- Mutate disposable copies only. Re-render the same widgets to catch stale text.
do
    local compact,expedition=K.compact,DFUI.expedition
    K.compact,DFUI.expedition=copy(compact),copy(expedition)
    local c,e=K.compact,DFUI.expedition
    K:Open("welcome",true)
    local classic,exp,small=unpack(panel.cards)
    local old=small.facts[3].value:GetText()
    c.Raid.width=68
    K:Render()
    assert(small.facts[3].value:GetText()~=old)
    checkCard(small,"compact")
    checkCard(classic,"classic") checkCard(exp,"expedition")

    -- Exercise each extra bar, including false overriding the default fourth bar.
    for i,id in ipairs({"One","Two","Three","Four"}) do
        e.profile.Bars["multiBar"..id.."Show"]=false
        K:Render()
        fact(exp,2,"主条 / 额外条","100% / "..(4-i))
    end
    c.Bars.mainBarScale=1.2
    c.Raid.height,c.Raid.rows=39,10
    c.Plate.width,c.Plate.healthHeight=97,7
    e.plates.nameplates.width,e.plates.nameplates.heighthealth="129","11"
    c.Auras.buffBarSize,c.Map=29,{mapSquare=true}
    e.profile.Map.mapSquare=false
    K:Render()
    checkCard(small,"compact") checkCard(exp,"expedition")
    fact(small,2,"主条 / 额外条","120% / 1")
    fact(small,3,"团框 / 每列人数","68 × 39 / 10")
    fact(small,4,"姓名板宽 × 血条高","97 × 7")
    fact(exp,4,"姓名板宽 × 血条高","129 × 11")
    fact(small,5,"增益大小 / 小地图","29 / "..translated("方形"))
    fact(exp,5,"增益大小 / 小地图","26 / "..translated("圆形"))

    -- The same anchors must yield different words when only offsets change.
    local pos=c._FramePos
    local r=small.facts[1]
    local function locations(player,target)
        K:Render()
        caption(r.label,translated("我").." "..translated(player))
        caption(r.value,K.L("目标").." "..translated(target))
    end
    pos.PlayerFrame.oy=180
    locations("左上","右下")
    pos.TargetFrame.oy=180
    locations("左上","右上")
    pos.PlayerFrame.oy,pos.TargetFrame.oy=0,0
    locations("左中","右中")
    pos.PlayerFrame={point="CENTER",ox=0,oy=0}
    pos.TargetFrame={point="BOTTOM",ox=0,oy=0}
    locations("正中","下中")
    pos.PlayerFrame.point="TOP"
    pos.TargetFrame.point="BOTTOMLEFT"
    locations("上中","左下")
    pos.PlayerFrame.ox=900
    locations("右上","左下")
    -- Missing groups, individual fields and one missing anchor use factory
    -- values, even though this character has different live settings.
    K.compact={_FramePos={PlayerFrame=pos.PlayerFrame},Raid={height=31},Plate={healthHeight=6}}
    locations("右上","右下")
    fact(small,3,"团框 / 每列人数",factory.Raid.width.." × 31 / "..factory.Raid.rows)
    fact(small,4,"姓名板宽 × 血条高",dragon.width.." × 6")
    K.compact={_FramePos={PlayerFrame={oy=170},TargetFrame={ox=-100}}}
    locations("左上","右下")
    K.compact={}
    K:Render()
    checkCard(small,"classic")
    caption(small.text,K:Text("compact"))
    K.compact,DFUI.expedition=compact,expedition
    K:Render()
    for i,card in ipairs(panel.cards) do checkCard(card,K.layouts[i]) end
    click(f.cancel)
    assert(equal(original,saved()) and reloads==0)
    log("PASS five facts, nine positions, preset edits, defaults and restore",GetLocale())
end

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
    checkCard(card,layout)
    local anchors=data._FramePos
    if layout=="classic" then anchors=DFUI.defaultFramePos end
    assert(equal(db._FramePos.PlayerFrame,anchors.PlayerFrame))
    assert(equal(db._FramePos.TargetFrame,anchors.TargetFrame))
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
