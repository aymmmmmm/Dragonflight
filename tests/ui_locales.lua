-- Lua 5.0.3. All text metrics in this file are offline estimates, in UI units.
local log=print
local langs={"zhCN","zhTW","enUS","deDE","frFR","esES","ruRU","koKR"}
local function estimate(fs)
    local _,size=fs:GetFont()
    local s=string.gsub(fs.text or "","|c%x%x%x%x%x%x%x%x","")
    s=string.gsub(s,"|r","")
    local width=0
    for ch in string.gfind(s,"[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
DFUI_TEST_STRING_WIDTH=estimate
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local lang=GetLocale()
local missing={}
local function noHan(s,where,locale)
    locale=locale or lang
    if type(s)~="string" or locale=="zhCN" or locale=="zhTW" then return end
    if string.find(s,"[\228-\233][\128-\191][\128-\191]") then table.insert(missing,locale.." "..where.." "..s) end
end
for _,key in ipairs({"HEADER_DFUI_ASSIST","NAME_DFUI_ASSIST_CONFIG","NAME_DFUI_ASSIST_TOGGLE","HEADER_DFUI_UNITS",
    "NAME_DFUI_HOVER_CTRL","NAME_DFUI_HOVER_SHIFT","NAME_DFUI_HOVER_ALT","NAME_DFUI_ROLLS","NAME_DFUI_COMPARE_CYCLE"}) do
    local label=assert(_G["BINDING_"..key],key)
    noHan(label,key)
    assert(label~="" and not string.find(label,"%s",1,true),key)
end
for _,n in ipairs({4,5,9,14,17}) do S:EnsureSettingsTab(n) end
S:EnsureUnitSettings()
local total,plates,notes,options=0,0,0,0
local old=P.active.config.settingsLanguage
for id,r in pairs(S.entries) do
    total=total+1
    S:Describe(r)
    local title=S:Title(r)
    assert(title and title~="",id)
    noHan(title,id)
    noHan(DFUI.L(r.short),id)
    noHan(DFUI.L(r.group),id)
    noHan(DFUI.L(r.status),id)
    noHan(S:Detail(r),id)
    if r.note~="" then notes=notes+1 end
    if r.field then
        plates=plates+1
        for _,locale in ipairs(langs) do
            P.active.config.settingsLanguage=locale
            noHan(S:Title(r),id,locale)
            noHan(S:Detail(r),id,locale)
            assert(S:Detail(r)~="" and S:Title(r)~="",id)
        end
        P.active.config.settingsLanguage=old
    end
    if r.widget and r.widget.dfItems then
        for _,v in ipairs(r.widget.dfItems) do
            local caption=S:DisplayValue(r.m,r.k,v) or v
            noHan(caption,id)
            options=options+1
        end
    end
    if not r.action then
        noHan(S:ValueText(r),id)
        noHan(S:DefaultText(r),id)
        noHan(DFUI.L(S:Reason(r)),id)
    end
end
-- The optional final-second cooldown setting is not present on every branch.
local expected=698+(DFUI.defaults.Cooldowns.lastSecondTenths and 1 or 0)
assert(total>=expected and plates>=116 and options>50,"entries "..total.." plates "..plates.." options "..options)
for _,w in ipairs(frames) do
    if w.kind=="FontString" then noHan(w:GetText(),"initial panel") end
end
local result=S:Find("full.")
assert(table.getn(result)==plates)
local id="Player.frameScale"
local matched=false
for _,r in ipairs(S:Find(S:Title(S.entries[id]))) do if r.id==id then matched=true end end
assert(matched,"localized search")
local external=Bagshui
Bagshui={}
local reason,detail,owner=S:Conflict(S.entries["Bags.inventoryMode"])
assert(owner=="Bagshui" and string.find(reason,owner,1,true) and string.find(detail,owner,1,true))
noHan(reason,"provider")
noHan(detail,"provider help")
fire(S.conflictButton,"OnClick")
assert(S.edit:GetText()==DFUI.L("接管"))
local hasBag=false
for _,r in ipairs(S:Find(S.edit:GetText())) do
    assert(S:Conflict(r),r.id)
    if r.id=="Bags.inventoryMode" then hasBag=true end
end
assert(hasBag,"localized provider search")
Bagshui=external
S.edit:SetText("")
local sw,sh,scale
function GetCVar(k)
    if k=="gxResolution" then return sw.."x"..sh end
    if k=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return scale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end
local T=DFUI.tools
local probe=T.CreateButton(base.mainFrame,"",80,28)
local message=DFUI.L("搜索设置名称或设置键")
local function checkProbe()
    probe.text:SetText(message)
    local face=T.GUIFont()
    T.FitCaption(probe.text,56,face,T.ScaledSize(15),"")
    assert(probe.text.dfFullCaption==message and estimate(probe.text)<=56.01)
    fire(probe,"OnEnter")
    assert(GameTooltip:IsOwned(probe) and GameTooltip:GetText()==message)
    fire(probe,"OnLeave")
    assert(not GameTooltip:IsOwned(probe))
    T.FitCaption(probe.text,1200,face,T.ScaledSize(15),"")
    assert(probe.text:GetText()==message and not probe.text.dfClipped)
end
local db=DFUI.Tweaks.Clone(DFUI.tempDB)
for _,ui in ipairs({1,.8}) do
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        sw,sh,scale=size[1],size[2],ui
        W:Clamp(99999,99999)
        local main=base.mainFrame
        local factor=UIParent:GetEffectiveScale()*main:GetScale()
        assert((main.x+920)*factor<sw and (main.y+724)*factor<sh)
        W:Clamp(-90,-90)
        checkProbe()
        W:Open("玩家")
        local row=assert(W.rows[id])
        assert(row.label:GetText()==S:Title(S.entries[id]))
        W:Open("姓名板")
        for _,b in ipairs({W.modeButton,A.toggle,W.styles,W.historyButton}) do
            assert(b:GetHeight()==32 and b:GetWidth()>0)
            noHan(b.text:GetText(),"plate toolbar")
        end
        W:Open("概览")
        for _,b in ipairs(W.dashboard.links) do
            assert(estimate(b.text)<=b:GetWidth()-12.0,b.text:GetText())
            noHan(b.text:GetText(),"dashboard")
        end
        log("L10N",sw,sh,lang,arg[2],scale,main:GetScale(),factor,total,plates,notes,options)
    end
end
-- Exercise the shared preview canvas after opening a real workspace page.
W:Open("玩家")
local canvas=DFUI.gui.Samples
assert(canvas.shown and canvas.canvas)
local scenes={Raid=3,Unit=12,Cast=4,Bars=9,Plate=7}
for kind,info in pairs(canvas.pages) do scenes[kind]=table.getn(info.options) end
local ns=0
for kind,count in pairs(scenes) do
    for n=1,count do
        canvas:Select(kind,n)
        assert(canvas.kind==kind and canvas.mode==n,kind)
        local where=kind.."/"..n
        noHan(canvas.caption:GetText(),where)
        for i=1,canvas.nf do noHan(canvas.texts[i]:GetText(),where) end
        ns=ns+1
    end
end
log("SCENES",ns)
-- The default harness returns zero string widths. Exercise actual Fit and
-- TruncateToWidth decisions here with the same estimates as the workspace.
if arg[2]=="1.5" then
    local K=DFUI.Presets
    local total=0
    local function click(b)
        assert(b:IsShown() and b:GetScript("OnClick"))
        fire(b,"OnClick")
    end
    local function check(w)
        if w:IsShown() then
            local s=w:GetText()
            noHan(s,K.step)
            assert(not w.dfFullCaption,K.step.." clipped "..tostring(w.dfFullCaption))
        end
    end
    local function inspect()
        local f=K.frame
        total=total+1
        for _,w in ipairs({f.title,f.heading,f.environment,f.caption,f.hint,f.page,f.empty,f.emptyNote}) do check(w) end
        for _,w in ipairs(f.notes) do check(w) end
        for _,w in ipairs({f.go,f.skip,f.back,f.cancel,f.prev,f.next,f.more,f.extra,f.zoom,f.bags,f.compare}) do
            if w:IsShown() then check(w.text) end
        end
        if f.picker:IsShown() then
            check(f.picker.title)
            for _,b in ipairs(f.picker.items) do if b:IsShown() then check(b.text) end end
        end
        for _,b in ipairs(f.routes) do
            if b:IsShown() then check(b.text) check(b.detail) end
        end
        for _,r in ipairs(f.rows) do
            if r:IsShown() then
                check(r.section) check(r.label) check(r.value)
                if r.button:IsShown() then check(r.button.text) end
            end
        end
        for i=1,f.scene.nf do noHan(f.scene.texts[i]:GetText(),K.step) end
    end
    K:Open("welcome",true)
    local f=K.frame
    local function scan()
        inspect()
        while K.index<K.pages do click(f.next) inspect() end
    end
    local other=canvas.caption:GetText()
    inspect()
    click(f.zoom) inspect() click(f.bags) inspect() click(f.bags) click(f.zoom)
    click(f.routes[2]) inspect()
    click(f.rows[2].button) click(f.go) inspect()
    click(f.rows[1].button) inspect() click(f.picker.items[5])
    click(f.rows[3].button) click(f.rows[7].button) inspect() click(f.picker.items[3]) inspect()
    for i=1,6 do click(f.go) scan() end
    assert(K.step=="confirm")
    click(f.cancel)
    for _,id in ipairs({"library","import","export","save","restore","reset","module","compat"}) do
        K:Open(id) scan() click(f.cancel)
    end
    assert(canvas.shown and canvas.caption:GetText()==other)
    log("INSTALLER",lang,total)
end
assert(not missing[1],table.concat(missing," // "))
assert(W.SameSnapshot(db,DFUI.tempDB))
log("PASS locales",lang,total,plates,notes,options)
