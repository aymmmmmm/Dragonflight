-- Drive the production wizard through its actual callbacks.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K=DFUI.Presets
local equal,copy=W.SameSnapshot,DFUI.Tweaks.Clone
local combat,reloads,steps=false,0,0
function UnitAffectingCombat() return combat end
function ReloadUI() reloads=reloads+1 end
local function click(b)
    assert(b and b:IsShown() and not b.disabled and b:GetScript("OnClick"),"missing button on "..tostring(K.step))
    steps=steps+1
    fire(b,"OnClick")
end
local function expect(id)
    assert(K.step==id,tostring(K.step).." expected "..id.." "..tostring(K.message))
end
local sw,sh,scale=1366,768,1
function GetCVar(k)
    if k=="gxResolution" then return sw.."x"..sh end
    if k=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return scale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end
local function saved()
    return {DFUI:ProfileSnapshot(),DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_MeterDB,DFUI_PlatesCharacter}
end
local original=copy(saved())
local f
local welcome={zhCN="欢迎使用 DFUI",enUS="Welcome to DFUI",zhTW="歡迎使用 DFUI",
    deDE="Willkommen bei DFUI",frFR="Bienvenue dans DFUI",esES="Te damos la bienvenida a DFUI",
    ruRU="Добро пожаловать в DFUI",koKR="DFUI에 오신 것을 환영합니다"}
local nonChinese=GetLocale()~="zhCN" and GetLocale()~="zhTW"
local function translated(s)
    -- UTF-8 Han block. Deliberately allow Hangul syllables.
    if nonChinese and s then assert(not string.find(s,"[\228-\233][\128-\191][\128-\191]"),s) end
end
local count=0
for key,v in pairs(DFUI.PresetLocale) do
    assert(type(v)=="string" and string.find(v,"%S"),key)
    translated(v)
    count=count+1
end
assert(count>=427 and K.L("欢迎使用 DFUI")==welcome[GetLocale()])
assert(W.objectTitle:GetText()==K.L("首页"))
assert(W.dashboard.links[1].text:GetText()==K.L("单位框体"))
for _,b in ipairs(W.dashboard.links) do translated(b.text:GetText()) end
for _,class in ipairs(K.classes) do
    assert(DFUI.PresetLocale[K.features[class][1]] and DFUI.PresetLocale[K.names[class][1]])
    for _,key in ipairs(K.Hints.keys[class]) do assert(DFUI.PresetLocale[key],key) end
end
log("LOCALE",GetLocale(),count)
local function inspect(v,all)
    assert(v~=A and v.textures~=A.textures and v.canvas~=A.canvas)
    assert(v.profile~=DFUI.tempDB and v.landscape.path and string.find(v.landscape.path,"doll%-scene"))
    local visible,styled,labels=0,0,0
    for key,a in pairs(v.parts) do
        for name,b in pairs(v.parts) do
            if key<name then
                local dx=math.abs(a.x-b.x)-(a.width+b.width)/2
                local dy=math.abs(a.y-b.y)-(a.height+b.height)/2
                assert(dx>=-.01 or dy>=-.01,key.."/"..name.." "..dx.." "..dy)
            end
        end
        local n=0
        for i=a[1],a[2] do
            local t=v.textures[i]
            if t:IsShown() and t:GetAlpha()>.04 and (not t.rgb or t.rgb[4]~=0) then
                assert(t.previewX>=-640.01 and t.previewX+t.previewW<=640.01 and
                    t.previewY<=360.01 and t.previewY-t.previewH>=-360.01,key)
                if t.path and not string.find(t.path,"WHITE8X8") then
                    n=n+1
                    if string.find(t.path,"Dragonflight") then styled=styled+1 end
                end
                visible=visible+1
            end
        end
        if key=="player" or key=="target" or key=="cast" or key=="map" or key=="meter" or key=="bars" then
            assert(n>=3,key.." lacks textures")
        end
    end
    for i=1,v.nf do
        local t=v.texts[i]
        if t:IsShown() and t:GetText()~="" then labels=labels+1 end
    end
    if all then
        for _,key in ipairs({"player","target","targetCast","map","chat","plate","bars","cast","raid","micro","meter"}) do
            assert(v.parts[key],"missing "..key)
        end
        assert(visible>75 and styled>30 and labels>20)
    end
    return visible,styled,labels
end
local function bounds()
    for _,r in ipairs(K.entries) do translated(r.name) translated(r.caption) end
    for _,r in ipairs(f.notes) do translated(r:GetText()) end
    translated(f.heading:GetText()) translated(f.hint:GetText())
    local effective=f:GetScale()*UIParent:GetEffectiveScale()
    assert(f:GetWidth()*effective<=sw and f:GetHeight()*effective<=sh)
    assert(f.heading:GetText()~="" and f.caption:GetText()~="" and f.scene.landscape:IsShown() and f.scene.nt>10)
    for _,w in ipairs({f.heading,f.hud,f.cancel,f.go,f.skip,f.next,f.prev,f.back,f.more,f.extra,f.notes[6]}) do
        if w:IsShown() then
            assert(w.x>=0 and w.y<=0 and w.x+w.w<=f.w and w.h-w.y<=f.h)
        end
    end
    for _,r in ipairs(f.rows) do
        if r:IsShown() then
            assert(-r.y+r.h<=546 and r.x+r.w<f.hud.x and r.label:GetText()~="")
            if r.button:IsShown() then assert(r.button.x+r.button.w<=r.w and r.label.x+r.label.w<r.button.x) end
        end
    end
    local v=f.scene
    assert(v.static and not v.canvas:GetScript("OnUpdate") and not next(v.spirals))
    assert(v.canvas:GetScale()==f.hud.w/1280 and v.canvas:GetScale()==f.hud.h/720)
    for key,part in pairs(v.parts) do
        assert(part.width>1 and part.height>1,key)
        assert(part.x>=part.width/2 and part.x+part.width/2<=1280,key)
        assert(part.y>=part.height/2 and part.y+part.height/2<=720,key)
    end
    for _,b in ipairs(f.routes) do
        if b:IsShown() then
            assert(b.text:GetText()~="" and b.detail:GetText()~="" and b.h-b.y<=546)
            translated(b.text:GetText()) translated(b.detail:GetText())
        end
    end
end
local function row(n)
    if f.routes[n] and f.routes[n]:IsShown() then click(f.routes[n])
    else click(f.rows[n].button) end
end
local function scene()
    row(7) assert(f.picker:IsShown())
    click(f.picker.items[3]) assert(K.options.scene=="raid" and not f.picker:IsShown())
end
for _,ui in ipairs({1,.8}) do
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        sw,sh,scale=size[1],size[2],ui
        K:Open("welcome",true)
        f=K.frame
        assert(f.heading:GetText()==welcome[GetLocale()],f.heading:GetText())
        assert(f.hint:GetText()~="")
        local env=K:Environment()
        assert(env.resolution==sw.."x"..sh and env.fonts==tonumber(arg[2]) and env.locale==arg[1])
        bounds() inspect(f.scene,true)
        row(1) expect("review") assert(K.plan,K.message)
        click(f.compare) assert(K.viewOriginal and f.hint:GetText()=="") bounds() click(f.compare) assert(not K.viewOriginal)
        bounds()
        click(f.go) expect("confirm")
        bounds()
        assert(K.pages==2)
        click(f.next) bounds() click(f.prev)
        click(f.cancel)
        assert(not f:IsShown() and not K.options and reloads==0 and equal(original,saved()))
        K:Open("welcome",true)
        row(2) expect("layout") row(3) bounds()
        click(f.go) expect("role") row(3) scene() bounds()
        click(f.go) expect("scope") bounds() click(f.next) bounds() click(f.prev)
        click(f.go) expect("modules") bounds()
        click(f.go) expect("compat") bounds()
        click(f.go) expect("auto") bounds()
        click(f.go) expect("review") bounds()
        assert(K.plan and K.plan.after.profile.Player.frameScale==.9 and K.plan.after.meter[1].mode=="healing")
        click(f.cancel)
        assert(equal(original,saved()))
        log("VIEW",sw,sh,GetLocale(),arg[2],scale,f:GetScale(),f:GetScale()*UIParent:GetEffectiveScale())
    end
end
-- Original field report, plus coverage of both small and enlarged stages.
sw,sh,scale=2560,1440,.87
K:Open("welcome",true)
bounds()
local painted,styled,labels=inspect(f.scene,true)
log("HUD",sw,sh,scale,GetLocale(),arg[2],painted,styled,labels)
click(f.bags)
assert(f.scene.parts.bags and not f.scene.parts.plate and not f.scene.bagFilter)
inspect(f.scene,false)
click(f.bags)
assert(not f.scene.parts.bags and f.scene.parts.plate)
-- Environment reports "bag" while persisted ownership uses "bags".
local staged=assert(K:Preview(K.options)).after
local providers={class="MAGE",bag=true,raid="Grid",meter=true,plates="ShaguPlates"}
staged.owners={}
DFUI.gui.PresetView:Draw(f.scene,staged,providers,tostring,true)
assert(not f.scene.parts.bags and not f.scene.parts.raid and not f.scene.parts.meter and not f.scene.parts.plate)
staged.owners={bags=true,raid=true,meter=true,plates=true}
DFUI.gui.PresetView:Draw(f.scene,staged,providers,tostring,true)
assert(f.scene.parts.bags and f.scene.parts.raid and f.scene.parts.meter and not f.scene.parts.plate)
K:Render()
local width=f.hud.w
click(f.zoom) assert(f.expanded and f.shade:IsShown() and f.hud.w>width)
assert(f.hud.w/f.hud.h==16/9 and f.scene.canvas:GetScale()==f.hud.w/1280)
click(f.zoom) assert(not f.expanded and not f.shade:IsShown() and f.hud.w==width)
assert(not f.rows[4].button:IsShown() and not f.rows[5].button:IsShown())
row(2) row(2) inspect(f.scene,true)
click(f.go) row(1)
assert(f.picker:IsShown() and f.blocker:IsShown())
click(f.picker.cancel) assert(not f.blocker:IsShown())
row(1) click(f.picker.items[5]) assert(K.options.class=="PRIEST" and f.scene.actorClass=="PRIEST")
row(3) scene() assert(f.scene.parts.raid.mode==3)
inspect(f.scene,true)
click(f.go) click(f.go)
local largeCount=f.scene.nt
row(1) row(1)
assert(not f.scene.parts.raid and f.scene.nt<largeCount)
row(2) row(2) assert(not f.scene.parts.plate and (not f.scene.plateOutline or not f.scene.plateOutline:IsShown()))
row(3) row(3) assert(not f.scene.parts.meter)
row(8) row(8) assert(not f.scene.parts.bars)
row(9) row(9) assert(not f.scene.parts.chat)
local now={}
for i=1,f.scene.nt do now[f.scene.textures[i]]=true end
for _,t in ipairs(f.scene.textures) do assert(not t:IsShown() or now[t]) end
for i=f.scene.nf+1,table.getn(f.scene.texts) do assert(not f.scene.texts[i]:IsShown()) end
click(f.zoom) click(f.compare) assert(K.viewOriginal and f.expanded)
click(f.compare) click(f.zoom) click(f.cancel)
assert(f.scene.nt==0 and not f.scene.profile and equal(original,saved()))
K:Open("library")
assert(f.empty:IsShown() and not f.go:IsShown() and f.routes[1]:IsShown())
row(2) expect("role") click(f.back) expect("library")
row(3) expect("import") click(f.back) expect("library")
row(1) expect("save") click(f.go) assert(K.message and f.field:IsShown()) click(f.back) click(f.cancel)
assert(equal(original,saved()))
K:Open("welcome",true)
row(3) click(f.skip) expect("welcome")
row(2) click(f.go) expect("role")
row(8) assert(K.options.skip.class and f.hint:GetText()=="")
row(8) assert(not K.options.skip.class and f.hint:GetText()~="")
K.options.class="ROGUE"
K:Render()
row(9) assert(K.options.comboDisplay=="center")
row(9) assert(K.options.comboDisplay=="plate")
row(9) assert(K.options.comboDisplay=="hints")
row(9) assert(not K.options.comboDisplay)
row(9) row(8) assert(not K.options.comboDisplay)
click(f.cancel)
assert(equal(original,saved()))
-- Check coverage on changes outside the default character and layout.
if arg[2]=="1.0" or arg[1]=="enUS" and arg[2]=="1.5" then
    local fields={}
    for i,c in ipairs(K.classes) do
        K:Open("role",true)
        local o=K.options
        o.class,o.layout=c,K.layouts[math.mod(i,3)+1]
        o.role,o.scene=K.roles[math.mod(i,5)+1],K.scenes[math.mod(i,4)+1]
        K:Go("review")
        assert(K.plan,K.message)
        bounds()
        for _,change in ipairs(K.plan.rows) do
            if change.m~="Plate" then
                local label=K:FieldLabel(change.m,change.k)
                translated(label)
                if GetLocale()=="zhCN" then
                    assert(label~=change.k,change.m.."."..change.k)
                end
                fields[change.m.."."..change.k]=true
            end
        end
        click(f.cancel)
    end
    local names={}
    for field in pairs(fields) do table.insert(names,field) end
    table.sort(names)
    log("FIELDS",table.getn(names))
end
-- Home shortcuts, beginner mode and direct advanced jumps.
click(W.lines[1].button) expect("role") click(f.cancel)
click(W.lines[2].button) expect("welcome") click(f.cancel)
click(W.lines[2].other) assert(DFUI_CUR_PROFILE.__simple)
click(W.dashboard.links[1]) assert(W.basicPage)
local advanced=W.lines[1].button
click(advanced) assert(not W.basicPage and W.current.name=="玩家")
W:Refresh() assert(not W.basicPage)
click(W.lines[1].button) assert(W.basicPage)
W:Open("概览") click(W.lines[2].other)
assert(not DFUI_CUR_PROFILE.__simple)
DFUI_CUR_PROFILE.__simple=nil
K:Open("welcome",true)
row(2) row(2) click(f.go) row(3) click(f.back)
expect("layout") assert(K.options.layout=="expedition")
click(f.skip) expect("role") assert(not K.options.base)
click(f.go) click(f.more)
assert(K.options.scopes.raid and K.options.scopes.plates and K.options.scopes.meter and not K.options.scopes.bars)
click(f.go) row(1) row(1) click(f.skip) expect("compat")
assert(K.options.switches.Raid==nil)
click(f.skip) expect("auto") row(1) row(3) click(f.go)
assert(K.plan.after.profile.Assist.autoSell and K.plan.after.profile.Loot.autoloot)
assert(not K.plan.after.profile.Assist.autoRepair)
click(f.go) click(f.back) expect("review")
click(f.cancel)
assert(reloads==0 and equal(original,saved()))
K:Open("welcome",true)
row(3) expect("import") f.box:SetText("bad")
click(f.go) expect("import") assert(K.message)
f.box:SetText(assert(K:Export()))
click(f.go) expect("scope") click(f.go) expect("review")
assert(K.plan.info.verified)
click(f.cancel)
K:Open("export")
assert(K:Import(f.box:GetText()))
click(f.go)
K:Open("role")
row(2) click(f.more) expect("review")
click(f.extra) expect("save") f.box:SetText("MyTank") click(f.go) expect("review")
assert(DFUI_CUR_PROFILE.__recipes.MyTank)
click(f.cancel)
K:Open("library")
assert(f.rows[1].pick.marker:IsShown() and K.libraryKey=="MyTank")
assert(f.scene.parts.meter and not f.empty:IsShown())
click(f.more) expect("export")
assert(f.box:GetText()==DFUI_CUR_PROFILE.__recipes.MyTank)
click(f.back) expect("library")
click(f.go) expect("scope") click(f.go) expect("review")
assert(K.plan.after.selection.role=="tank")
click(f.back) click(f.back) expect("library") assert(not K.options.code)
click(f.create) expect("save") f.box:SetText("MyTank") click(f.go) assert(K.message) click(f.back)
click(f.extra) assert(f.remove:IsShown() and f.remove.name:GetText()=="MyTank")
click(f.remove.no) assert(DFUI_CUR_PROFILE.__recipes.MyTank and not f.blocker:IsShown())
click(f.extra) click(f.remove.yes)
assert(not DFUI_CUR_PROFILE.__recipes.MyTank and f.empty:IsShown() and not f.blocker:IsShown())
click(f.cancel)
if arg[2]=="1.0" then
    local code=K:Export()
    for i=1,10 do DFUI_CUR_PROFILE.__recipes["Entry"..i]=code end
    K:Open("library")
    assert(K.pages==2)
    click(f.next) click(f.rows[3].pick)
    local chosen=K.libraryKey
    click(f.go) click(f.back)
    assert(K.index==2 and K.libraryKey==chosen)
    click(f.extra) click(f.remove.yes)
    assert(not DFUI_CUR_PROFILE.__recipes[chosen] and K.libraryKey~=chosen)
    click(f.cancel)
    DFUI_CUR_PROFILE.__recipes={}
end
K:Open("compat")
row(4) click(f.go) expect("review") assert(K.plan and not K.plan.after.profile.Meter.enabled)
click(f.cancel)
K:Open("restore") row(4) expect("module") row(1) expect("review") assert(K.plan)
click(f.cancel)
K:Open("welcome",true) row(2)
combat=true fire(f,"OnEvent")
assert(not f:IsShown() and K.welcome and not K.options)
K:Open("welcome",true) assert(not f:IsShown())
combat=false
K:Open("welcome",true) click(f.skip)
assert(DFUI_CUR_PROFILE.player_firstRun and reloads==0)
-- Recommended install, stale confirmation and recovery.
K:Open("welcome",true)
steps=0
row(1) click(f.go) click(f.go)
assert(reloads==1 and steps==3 and not f:IsShown(),tostring(K.message))
assert(K:State().install and DFUI_CUR_PROFILE.__simple)
K:Open("restore") row(1) expect("review") click(f.go)
DFUI.tempDB.Raid.width=76
click(f.go) assert(K.message and reloads==1)
click(f.cancel)
K:Open("welcome",false)
steps=0
row(2) row(3) click(f.go) row(3) scene()
click(f.go) click(f.go) click(f.go) click(f.go) click(f.go)
expect("review") click(f.go) click(f.go)
assert(reloads==2 and not f:IsShown() and K:State().selection.role=="healer",tostring(K.message))
log("PASS wizard",arg[1],arg[2],"recommended",3,"custom",steps)
