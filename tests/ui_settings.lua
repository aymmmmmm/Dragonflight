-- Run from the addon root with Lua 5.0.3, passing zhCN or enUS.
-- Reuse only the isolated TOC/bootstrap section of native.lua.
local log = print
local fontScale = tonumber(arg[2]) or 1.5
local enableOrbs = arg[3]=="orbs"
local file = assert(io.open("tests/native.lua"))
local src = file:read("*a")
file:close()
local stop = assert(string.find(src, "local N=DFUI.Tweaks", 1, true))
assert(loadstring(string.sub(src, 1, stop-1)))()
DFUI:InitTempDB()
local rawCreate, controls, frames = CreateFrame, {}, {}
if DFUI_TEST_STRING_WIDTH then
    local create=UIParent.CreateFontString
    function UIParent:CreateFontString(name,layer,template)
        local fs=create(self,name,layer,template)
        fs.GetStringWidth=DFUI_TEST_STRING_WIDTH
        return fs
    end
end
local makeWidget
local nativeSliderMethods=false
function UIParent:GetEffectiveScale() return 1 end
local function fire(widget, script)
    local was = this
    this = widget
    if widget:GetScript(script) then widget:GetScript(script)() end
    this = was
end
function makeWidget(kind, name, parent)
    local f = rawCreate(kind,name)
    table.insert(frames,f)
    f.kind, f.parent = kind, parent
    function f:SetAllPoints(region) self.allPointsTarget=region end
    function f:SetWidth(w) self.w=w end
    function f:SetHeight(h) self.h=h end
    function f:GetWidth() return self.w or 0 end
    function f:GetHeight()
        if self.child then return 590+(self.topOffset or -60) end
        return self.h or 0
    end
    function f:GetFrameLevel() return 1 end
    function f:GetFontString() return self end
    function f:GetAlpha() return self.opacity or 1 end
    function f:SetAlpha(a) self.opacity=a end
    function f:SetTexture(path) self.path=path end
    function f:GetTexture() return self.path end
    -- Clearing a button texture invalidates the client's old region handle.
    function f:SetNormalTexture(t)
        if t==nil and type(self.normal)=="table" then
            self.normal.Hide=nil
            setmetatable(self.normal,nil)
        end
        self.normal=t
    end
    function f:SetBlendMode(v) self.blend=v end
    function f:SetDrawLayer(v) self.drawLayer=v end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetVertexColor(...) self.rgb=arg end
    function f:SetBackdropColor(...) self.bgColor=arg end
    function f:SetBackdropBorderColor(...) self.borderColor=arg end
    function f:CreateFontString(n,_,template)
        local fs=makeWidget("FontString",n,self)
        fs._needsFont=template==nil or template==""
        return fs
    end
    function f:SetText(s)
        if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
        self.text=s
    end
    function f:GetText() return self.text or "" end
    function f:SetTextColor(...) self.rgb=arg end
    function f:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.fontPath,self.fontSize,self.flags=path,size,flags end
    function f:SetFontObject(o) if o~=nil then self._needsFont=false end end
    function f:GetFont() return self.fontPath,self.fontSize,self.flags end
    function f:SetShadowOffset(x,y) self.shadowX,self.shadowY=x,y end
    function f:SetShadowColor(...) self.shadowColor=arg end
    function f:SetJustifyH(v) self.justification=v end
    function f:IsShown() return not self.hidden end
    function f:GetParent() return self.parent end
    function f:SetParent(v) self.parent=v end
    function f:GetPoint() error("unexpected settings anchor read") end
    function f:GetNumPoints() return self.anchor and 1 or 0 end
    function f:SetHitRectInsets(...) self.hit=arg end
    function f:GetHitRectInsets() return unpack(self.hit or {}) end
    function f:Show() self.hidden=false end
    function f:Hide()
        if not self.hidden then self.hidden=true fire(self,"OnHide") end
    end
    function f:SetScale(v) self.scale=v end
    function f:GetScale() return self.scale or 1 end
    function f:GetEffectiveScale() return self:GetScale() end
    function f:SetPoint(p,rel,rp,x,y)
        self.anchor=p self.relative=rel self.point=rp self.x=x self.y=y
        if p=="TOPLEFT" then self.topOffset=y end
    end
    function f:GetLeft() return self.x or 0 end
    function f:GetBottom() return self.y or 0 end
    function f:GetTop() return self:GetBottom()+self:GetHeight() end
    function f:SetScrollChild(child) self.child=child end
    function f:SetVerticalScroll(v) self.scroll=v end
    function f:GetVerticalScroll() return self.scroll or 0 end
    function f:GetVerticalScrollRange() return self.child and math.max(0,self.child:GetHeight()-self:GetHeight()) or 0 end
    function f:SetMinMaxValues(a,b) self.low=a self.high=b end
    function f:GetMinMaxValues() return self.low,self.high end
    function f:SetValue(v)
        if self.v ~= v then self.v=v fire(self,"OnValueChanged") end
    end
    function f:GetValue() return self.v end
    function f:SetText(t)
        if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
        self.textValue=t
    end
    function f:GetText() return self.textValue end
    function f:SetChecked(v) if v then self.checked=1 else self.checked=nil end end
    function f:GetChecked() return self.checked end
    if kind=="Slider" and not nativeSliderMethods then
        -- The stock client has EnableMouse but no button-style slider methods.
        -- Bypass native.lua's catch-all no-op for those two names.
        local inherited=getmetatable(f).__index
        setmetatable(f,{__index=function(obj,key)
            if key~="Enable" and key~="Disable" then return inherited(obj,key) end
        end})
        function f:EnableMouse(on) self.mouseEnabled=on end
    else
        function f:Disable() self.disabled=true end
        function f:Enable() self.disabled=false end
    end
    return f
end
CreateFrame = makeWidget
local function run(name)
    local fn = DFUI.modules[name].func
    setfenv(fn,DFUI:GetEnv())
    fn()
end
for _,name in ipairs({"CreateCheckbox","CreateSlider","CreateDropDown","CreateColour"}) do
    local factory = DFUI.tools[name]
    DFUI.tools[name] = function(parent,n,m,k,...)
        local w = factory(parent,n,m,k,unpack(arg))
        controls[m.."."..k] = w
        return w
    end
end
DFUI.tempDB["GUI-Dragonflight"].guiFontScale=fontScale
if enableOrbs then DFUI.tempDB.Orbs.enabled=true end
DFUI.tempDB.Shield.shieldAlpha=.75
run("Gui-base")
local base=DFUI.gui.Base
run("Gui-mods")
do
    -- Upgraded profiles can start with Raid disabled before Extras has registered.
    local enabled=DFUI.tempDB.Raid.enabled
    if not enableOrbs then DFUI.tempDB.Raid.enabled=false end
    run("Gui-elem")
    local card=assert(DFUI.gui.Settings.raidCard)
    assert(DFUI.gui.Settings.elements and card.classic.tabLeft and not card.classic.normal)
    assert(not card.extra:IsShown() and controls["Raid.width"] and controls["Raid.prediction"])
    assert((card.master:GetChecked() and true or false)==DFUI.tempDB.Raid.enabled)
    DFUI.tempDB.Raid.enabled=enabled
    card:SyncMaster()
    assert(card.quick.width.mouseEnabled and card.quick.gap.mouseEnabled)
    nativeSliderMethods=true
    local slider=DFUI.tools.CreateIndiSlider(base.mainFrame,nil,"native",0,10,1)
    nativeSliderMethods=false
    slider:Disable()
    assert(slider.disabled and slider.isDisabled)
    slider:Enable()
    assert(not slider.disabled and not slider.isDisabled)
    log("PASS: raid startup without Slider.Enable/Disable and native slider toggles")
end
do
    local index=DFUI.gui.Settings
    local master=index.raidCard.master
    local enabled=DFUI.tempDB.Raid.enabled
    for _,value in ipairs({not enabled,enabled}) do
        master:SetChecked(value)
        fire(master,"OnClick")
        assert(DFUI.tempDB.Raid.enabled==value and not controls["Raid.enabled"])
    end
    local r=assert(index.entries["GuildRegistrar.enabled"])
    assert(r.topic=="面板皮肤" and r.pendingKind and not r.widget and not controls[r.id])
    index:EnsureSettingsTab(4)
    local widget=assert(r.widget)
    assert((not not controls["Raid.enabled"]:GetChecked())==enabled)
    index:EnsureSettingsTab(4)
    assert(widget==r.widget and not r.pendingKind)
end
-- Enumerate the actual generated controls, including opt-in modules.
local function auditSettings()
    local modules, active, hidden = 0, 0, 0
    local kinds = {checkbox=true, slider=true, dropdown=true, colour=true}
    for name in pairs(DFUI.modules) do
        if not string.find(string.upper(name),"^GUI%-") then
            assert(controls[name..".enabled"],"no module switch: "..name)
            modules=modules+1
        end
    end
    for m,defs in pairs(DFUI.defaults) do
        for k,def in pairs(defs) do
            if k~="enabled" and kinds[def[2]] then
                local key = m.."."..k
                local w = controls[key]
                if DFUI.tempDB[m].enabled then
                    assert(w,"unreachable setting: "..key)
                    if def[4] then assert(controls[m.."."..def[4]],"missing parent for "..key) end
                    if def[2]=="dropdown" then
                        local found=false
                        for _,choice in ipairs(DFUI.tools.FontChoices(def[3],k)) do
                            if w.selectedValue==choice then
                                found=true
                                assert(w.text:GetText()==w.choiceLabel(choice),key)
                            end
                        end
                        assert(found,"no selectable default: "..key)
                    end
                    if m=="Raid" then
                        local settings=DFUI.gui.Settings
                        settings.raidCard:Select(settings.entries[key].raidPage,k)
                        assert(w.parent:IsShown() and -w.y+w:GetHeight()<=w.parent:GetHeight(),key)
                    end
                    assert(-w.parent.y-w.y+w:GetHeight()<=w.parent.parent:GetHeight(),key)
                    active=active+1
                else
                    assert(not w,"disabled module still rendered: "..key)
                    hidden=hidden+1
                end
            end
        end
    end
    assert(modules>=63 and active+hidden>=422)
    if enableOrbs then assert(active>=422 and hidden==0) end
    log("PASS: switches, rendered settings, intentionally hidden settings",modules,active,hidden)
    return modules+active+hidden,hidden
end
-- The exhaustive widget audit runs after the first visit. Check the cold
-- index first, including the distinction between hidden and deferred rows.
do
    local settings=DFUI.gui.Settings
    local player=settings.entries["Player.healthSize"]
    assert(player.pendingKind=="slider" and not player.widget and not settings:LocalReason(player))
    assert(not settings:Prerequisite(player) and not settings.elements.sizeButtons)
    assert(settings:Find("玩家血量字号")[1]==player and not player.widget)
    if not enableOrbs then
        for _,r in pairs(settings.entries) do
            if r.m=="Orbs" and r.tab~=4 then
                assert(not r.pendingKind and not r.widget and settings:Prerequisite(r)=="Orbs.enabled")
            end
        end
    end
    local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
    local cold={}
    for id,r in pairs(settings.entries) do
        if r.tab>=7 and r.tab<=15 and DFUI.tempDB[r.m].enabled then
            assert(r.pendingKind and not r.widget,id)
            settings:Describe(r)
            cold[id]={r.path,r.search,settings:LocalReason(r),settings:Prerequisite(r)}
        end
    end
    settings:EnsureUnitSettings()
    assert(player.widget and not player.pendingKind and settings.elements.sizeButtons.Player)
    assert(not controls["Chat.history"] and not controls["Bags.bagScale"])
    for _,tab in ipairs({11,13,7,9,8,12,10,15}) do
        settings:EnsureSettingsTab(tab)
        for id,old in pairs(cold) do
            local r=settings.entries[id]
            if r.tab==tab then
                assert(r.widget and not r.pendingKind and r.widget.parent.parent==base.scrollChildren[tab],id)
                r.search=nil
                settings:Describe(r)
                assert(old[1]==r.path and old[2]==r.search and old[3]==settings:LocalReason(r)
                    and old[4]==settings:Prerequisite(r),id)
            end
        end
    end
    local count=table.getn(frames)
    for tab=7,15 do settings:EnsureSettingsTab(tab) end
    assert(count==table.getn(frames) and DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
    log("PASS: cold index, disabled modules, single construction, no configuration changes")
end
local normal,hiddenCount=auditSettings()
local fullCount=109+1+6 -- original editor, layout and combat options
local indexed=normal+33+13+2+fullCount -- Assist, SuperWoW, diagnostics and the full editor
local function click(key,on)
    local w = assert(controls[key],key)
    w:SetChecked(on)
    fire(w,"OnClick")
end
local function roundtrip()
    DFUI:SaveTempDB()
    return assert(DFUI:DeserializeProfile(DFUI:SerializeProfile("Default")))
end
local parents, n, groups = {}, 0, 0
for m,defs in pairs(DFUI.defaults) do
    for k,def in pairs(defs) do
        if def[4] and def[2]=="checkbox" and controls[m.."."..k] then
            local id=m.."."..def[4]
            parents[id]=parents[id] or {}
            table.insert(parents[id],{m,k})
        end
    end
end
for id, children in pairs(parents) do
    click(id,true)
    for _,key in ipairs(children) do click(key[1].."."..key[2],true) end
    roundtrip()
    click(id,false)
    click(id,true)
    local data=roundtrip()
    for _,key in ipairs(children) do
        assert(data[key[1]][key[2]]==true, id)
        n=n+1
    end
    groups=groups+1
end
assert(n>=32 and groups>=16)
click("Shield.shieldShowBar",false)
assert(controls["Shield.shieldGlowWidth"].isDisabled)
click("Shield.shieldShowBar",true)
assert(not controls["Shield.shieldGlowWidth"].isDisabled)
assert(roundtrip().Shield.shieldAlpha==.75)
-- Non-boolean dependencies must survive both the visual refresh and an export.
DFUI:SetTempDB("Shield","shieldTint",{.3,.4,.5})
DFUI:SetTempDB("Shield","shieldTextFormat","(N)")
base:UpdateHandler()
for i=1,5 do
    click("Shield.shieldShowText",false)
    click("Shield.shieldShowBar",false)
    assert(controls["Shield.shieldTextFormat"].isDisabled and controls["Shield.shieldTint"].isDisabled)
    click("Shield.shieldShowText",true)
    click("Shield.shieldShowBar",true)
end
local copy=roundtrip()
assert(copy.Shield.shieldTextFormat=="(N)" and copy.Shield.shieldTint[3]==.5)
assert(copy.Shield.shieldAlpha==.75 and controls["Shield.shieldTextFormat"].text:GetText()=="(N)")
DFUI.tempDB={}
DFUI:InitTempDB()
assert(DFUI.tempDB.Shield.shieldTextShort==true)
DFUI_PROFILES.Default.Shield.shieldTextShort=1
local repaired,_,info=DFUI:DeserializeProfile(DFUI:SerializeProfile("Default"))
assert(repaired.Shield.shieldTextShort==true and info.repaired==1)
DFUI_PROFILES.Default.Loot.autopickup_bop=1
assert(not DFUI:DeserializeProfile(DFUI:SerializeProfile("Default")))
DFUI.tempDB={}
DFUI:InitTempDB()
assert(DFUI.tempDB.Shield.shieldTextShort==true and not DFUI.tempDB.Loot.autopickup_bop)
log("PASS: dependency toggles, export, restore and nested controls", groups,n)

for _,pair in ipairs({{"Loot","scale"},{"Shield","shieldAlpha"},{"HealPredict","predictAlpha"}}) do
    local m,k = unpack(pair)
    local w = controls[m.."."..k]
    local a,b,step = unpack(DFUI.defaults[m][k][3])
    for i=0,math.floor((b-a)/step+.5) do
        local v=a+i*step
        w:SetValue(v)
        assert(math.abs(DFUI.tempDB[m][k]-v)<.000001,k)
        assert(w.valueText:GetText()==string.format("%.0f%%",v*100))
    end
end
log("PASS: all 55 slider positions")

local panel=base.scrollChildren[4]
assert(controls["GuildRegistrar.enabled"])
for key,w in pairs(controls) do
    if w.parent.parent==panel then
        assert(-w.parent.y-w.y+w:GetHeight()<=panel:GetHeight(),key)
    end
end
base:SelectTab(14)
assert(base.panelTitle:GetText()==DFUI.L(base.tabs[14]) and base.panelTitle.x==23 and base.panelTitle.y==-33)
local slider=controls["Shield.shieldAlpha"]
local shift=false
IsShiftKeyDown=function() return shift end
arg1=-1
fire(slider,"OnMouseWheel")
assert(base.isScrolling and base.targetScroll>0 and DFUI.tempDB.Shield.shieldAlpha==1)
fire(base.fadeFrame,"OnUpdate")
assert(base.isScrolling and base.currentScroll>0)
base.slider:SetValue(418)
assert(not base.isScrolling and base.scrollFrame:GetVerticalScroll()==418)
shift=true
fire(slider,"OnMouseWheel")
assert(DFUI.tempDB.Shield.shieldAlpha==.95)
base:SelectTab(7)
assert(base.scrollFrame:GetVerticalScroll()==0)
base:SelectTab(14)
assert(base.scrollFrame:GetVerticalScroll()==418)
-- Shrinking content must not leave a perpetual OnUpdate aiming outside the viewport.
local child=base.scrollChildren[14]
local oldHeight=child:GetHeight()
fire(base.slider.down,"OnClick")
assert(base.isScrolling and base.targetScroll>418)
fire(base.slider.up,"OnClick")
assert(base.targetScroll==math.min(418,base.scrollRange-base.CONSTANTS.SCROLL_STEP_SIZE))
base:ScrollByWheel(-3)
child:SetHeight(650)
fire(base.scrollFrame,"OnScrollRangeChanged")
assert(base.currentScroll<=120 and base.targetScroll<=120,"range change left scroll out of bounds")
assert(not base.isScrolling and base.slider:GetValue()==base.scrollFrame:GetVerticalScroll())
child:SetHeight(oldHeight)
fire(base.scrollFrame,"OnScrollRangeChanged")
base.mainFrame:Show()
base:ScrollByWheel(-1)
base.mainFrame:Hide()
assert(not base.isScrolling and not DFUI.activeScripts["GUI SmoothScroll"],"scroll still running while closed")
base.mainFrame:Show()
log("PASS: module coverage, wheel, drag, dynamic ranges, hidden window and tab restoration")

local choices={}
for i=1,40 do choices[i]=tostring(i) end
local btn=DFUI.tools.CreateIndiDropDown(base.mainFrame,"1",choices,140,25)
btn.y=20
btn:SetScale(.85)
fire(btn,"OnClick")
assert(btn.popup.anchor=="BOTTOM" and btn.popup.scale==.85)
assert(btn.popup.h < 768/.85-45 and not btn.popup.hidden)
for i=1,40 do fire(btn.popup,"OnMouseWheel") end
local last
for _,f in ipairs(frames) do
    if f.parent==btn.popup and f.itemText=="40" then last=f end
end
assert(last and not last.hidden)
fire(last,"OnClick")
assert(btn.selectedValue=="40" and btn.popup.hidden and DFUIChoiceDismiss.hidden)
btn.y=700
fire(btn,"OnClick")
assert(btn.popup.anchor=="TOP")
fire(DFUIChoiceDismiss,"OnMouseDown")
assert(btn.popup.hidden)
fire(btn,"OnClick")
base:SelectTab(4)
assert(base.panelTitle:GetText()==DFUI.L("模块管理"))
assert(btn.popup.hidden)
fire(btn,"OnClick")
DFUIChoiceDismiss:Hide()
assert(btn.popup.hidden)
fire(btn,"OnClick")
base.mainFrame:Show()
base.mainFrame:Hide()
assert(btn.popup.hidden)
log("PASS: above/below, last choice, scale, outside click, tab, Escape and hide")

local main=base.mainFrame
local function checkDrop(handle)
    local stop=main.StopMovingOrSizing
    function main:StopMovingOrSizing() self.x,self.y=-500,-500 end
    fire(handle,"OnMouseDown")
    main.x,main.y=4000,4000
    fire(handle,"OnMouseUp")
    local x,y=main.x,main.y
    main.StopMovingOrSizing=stop
    main.x,main.y=4000,4000
    base:ClampWindow()
    assert(main.x==x and main.y==y,"settings lost top right drop")
end
checkDrop(main)
checkDrop(base.titleFrame)
local cvar=GetCVar
for _,screen in ipairs({"1024x768","1366x768","1920x1080","2560x1440","3440x1440"}) do
    for _,scale in ipairs({1,.87,.83}) do
        GetCVar=function(k)
            if k=="gxResolution" then return screen end
            if k=="uiScale" then return tostring(scale) end
            if k=="useUiScale" then return "1" end
            return cvar(k)
        end
        for _,small in ipairs({false,true}) do
            DFUI.tempDB["GUI-Dragonflight"].smallerFrame=small
            for _,x in ipairs({-400,2000}) do
                for _,y in ipairs({-400,2000}) do
                    main.x=x main.y=y
                    fire(main,"OnMouseUp")
                    local w,h=DFUI:GetScreenSizeFor(main)
                    assert(main.x>=base.tabFrame.w and main.y>=base.subFrame.h)
                    assert(main.x+main.w<=w and main.y+main.h+base.titleFrame.h<=h)
                    assert(base.titleFrame.scale==main.scale)
                end
            end
        end
    end
end
GetCVar=cvar
log("PASS: 4:3, 16:9 and ultrawide, UI scales 1, .87 and .83, four corners",GetLocale())

-- Open search before the delayed controls exist. Also used by plate_release.py.
local S=DFUI.gui.Settings
GameTooltip=CreateFrame()
function GameTooltip:IsOwned(f) return self.owner==f and self:IsShown() end
function GameTooltip:SetOwner(f) self.owner=f end
S:Open("Assist.masterOn")
assert(not S.rows[1].entry)
-- The open search picks up the cold index, without a timer or any widgets.
do
    run("Gui-assist")
    local master=assert(S.entries["Assist.masterOn"])
    assert(S.rows[1].entry==master and not master.widget and master.pendingKind=="custom")
    assert(not S.rows[1].toggle:IsShown() and not DFUI.Assist.guiBuilt)
    local function order()
        local ids={}
        for _,r in ipairs(S:Find("")) do
            if r.tab==17 then table.insert(ids,r.id) end
        end
        assert(table.getn(ids)==33)
        return table.concat(ids,",")
    end
    local cold=order()
    S:EnsureSettingsTab(17)
    assert(cold==order(),"assist search order changed on first visit")
    assert(master.widget and not master.pendingKind and DFUI.Assist.guiBuilt)
    local count=table.getn(frames)
    S:EnsureSettingsTab(17)
    assert(count==table.getn(frames))
end
do
    local reload,close=base.reloadBtn,base.closeButton
    assert(reload.parent==base.subFrame and reload.relative==close and reload.point=="LEFT" and reload.x<0)
    assert(reload.w==close.w and reload.h==close.h and reload.text:GetText()==DFUI.L("重载"))
    local original,calls=ReloadUI,0
    ReloadUI=function() calls=calls+1 end
    fire(reload,"OnClick")
    ReloadUI=original
    assert(calls==1)
    log("PASS: settings footer reload beside close",arg[1],fontScale)
end
-- Identify all four controls by their settings keys across localized punctuation.
do
    local right
    for _,key in ipairs({"rollGray","rollGreen","rollBlue","rollEpic"}) do
        local f=assert(S.entries["Assist."..key].widget)
        assert(f.kind=="Button" and f.parent.parent==base.scrollChildren[17] and f.text:GetText()~="")
        assert(f.w>=150 and f.w<200 and f.x-f.w>=-f.parent.w and -f.y+f.h<=f.parent.h)
        if right then assert(f.x-f.w>right) end
        right=f.x
    end
end
assert(not controls["Shield.shieldGlow"].label and not controls["Loot.scale"].label)
assert(controls["GUI-Dragonflight.globalFont"].w>=230)
log("PASS: localized labels, font control and four separate roll actions at font scale",fontScale)

-- Search, including delayed panels and modules with no detail page.
assert(S.rows[1].entry==S.entries["Assist.masterOn"],"stale delayed search")
do
    local tools,style=DFUI.tools,DFUI.Typography
    local box,result=S.edit,S.rows[1]
    assert(box.flags=="" and box.fontSize==tools.ScaledSize(style.body))
    assert(box.hint.fontPath==box.fontPath and box.hint.fontSize==box.fontSize and box.hint.flags=="")
    assert(box.hint.shadowY==-1 and box.hint.rgb[1]==style.hint[1])
    assert(box.shadowX==1 and box.shadowY==-1 and box.shadowColor[1]==0)
    assert(result.marker:IsShown() and result.title.rgb[3]==style.white[3] and result.path.rgb[3]==style.hint[3])
    assert(result.value:GetText()==S:ValueText(result.entry))
    assert(result.title.fontSize==box.fontSize and result.path.fontSize==tools.ScaledSize(style.style.rowSub.size))
    local cfg=DFUI.tempDB["GUI-Dragonflight"]
    local saved=cfg.globalFont
    cfg.globalFont="BigNoodleTitling"
    tools.RefreshFonts()
    assert(box.fontPath==tools.GUIFont() and box.flags=="" and box.fontSize==result.title.fontSize)
    assert(box.hint.fontPath==box.fontPath and box.hint.fontSize==box.fontSize)
    cfg.globalFont=saved
    tools.RefreshFonts()
    local row=S.entries["Raid.width"]
    local roles=style.style
    assert(row.desc.rgb[1]==roles.body.color[1] and row.desc.rgb[3]==roles.body.color[3])
    assert(row.desc.fontSize==tools.ScaledSize(roles.body.size))
    assert(row.desc.fontSize==box.fontSize and row.desc.flags=="" and row.desc.shadowY==-1)
    local value=row.widget.valueText
    assert(value.fontSize==tools.ScaledSize(roles.value.size) and value.fontSize>result.path.fontSize)
    assert(value.flags=="" and value.shadowY==-1)
end
run("Gui-bugs")
run("Gui-superwow")
do
    local sw=DFUI.gui.SuperWoW
    local fov=S.entries["SuperWoW.fov"]
    assert(S:Reason(fov) and fov.pendingKind and not fov.widget)
    local trigger=frames[table.getn(frames)]
    fire(trigger,"OnEvent")
    local timer=frames[table.getn(frames)]
    local oldCvar,oldClick,oldLoot,oldRef=SetCVar,Clickthrough,SetAutoloot,SetItemRef
    local calls,cv,click,loot=0,{}
    SetCVar=function(k,v) calls=calls+1 cv[k]=v end
    Clickthrough=function(v) click=v end
    SetAutoloot=function(v) loot=v end
    SetItemRef=function(link) return link end
    arg1=.3
    fire(timer,"OnUpdate")
    assert(not sw.init and not click and not loot and calls==0)
    SUPERWOW_VERSION=1
    fire(timer,"OnUpdate")
    assert(not timer:GetScript("OnUpdate") and not sw.init and not fov.widget)
    assert(calls==0 and not click and not loot and SetItemRef("spell:1")=="enchant:1")
    S:Sync(S.entries["SuperWoW.backgroundsound"])
    assert(calls==0)
    local prefs=DFUI.tempDB.SuperWoW
    S:Write("SuperWoW","fov",1.8)
    S:Write("SuperWoW","fov",1.5)
    sw:ApplySavedSettings()
    assert(calls==0 and not prefs.resetFov)
    prefs.fov=1.85
    sw:ApplySavedSettings()
    assert(calls==1 and cv.FoV==1.85 and not click and not loot)
    S:Write("SuperWoW","fov",1.5)
    assert(calls==1 and prefs.resetFov)
    sw:ApplySavedSettings()
    sw:ApplySavedSettings()
    assert(calls==2 and cv.FoV==1.5 and not prefs.resetFov)
    local get=GetCVar
    GetCVar=function(key) return cv[key] end
    cv.SoundSoftwareChannels,cv.SoundMaxHardwareChannels="24","32"
    S:Shortcut("SuperWoW","uncapSounds",true)
    assert(cv.SoundSoftwareChannels=="64" and cv.SoundMaxHardwareChannels=="64")
    sw:ApplySavedSettings()
    S:Shortcut("SuperWoW","uncapSounds",false)
    assert(cv.SoundSoftwareChannels=="24" and cv.SoundMaxHardwareChannels=="32")
    GetCVar=get
    log("PASS: SuperWoW respects client defaults, selective startup and sound channel restore")
    S:Shortcut("SuperWoW","clickthrough",true)
    assert(click==1 and not sw.init)
    assert(S:ResetOne(S.entries["SuperWoW.clickthrough"]) and click==0 and not sw.init)
    local saved,ref=DFUI.Tweaks.Clone(DFUI.tempDB),SetItemRef
    calls=0
    S:EnsureSettingsTab(6)
    assert(fov.widget and sw.init and not fov.pendingKind and SetItemRef==ref and calls==0)
    local count=table.getn(frames)
    sw:BuildPanel()
    assert(count==table.getn(frames) and DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
    SetCVar,Clickthrough,SetAutoloot,SetItemRef=oldCvar,oldClick,oldLoot,oldRef
    log("PASS: SuperWoW runtime before first visit, cold reset and single panel build")
end
local function has(word,id)
    for _,r in ipairs(S:Find(word)) do if r.id==id then return true end end
    error("missing "..word.." / "..id)
end
assert(table.getn(S:Find(""))==indexed,table.getn(S:Find("")))
assert(table.getn(S:Find("[.%"))==0)
has("目标 图标大小","Auras.targetAuraSize")
has("姓名板 宽度","full.nameplates.width")
has("短按阈值","full.nameplates.clickthreshold")
has("Short right-click threshold","full.nameplates.clickthreshold")
has("变形条缩放","Bars.shapeshiftScale")
has("自动卖灰","Assist.autoSell")
for key,title in pairs({vendorPrice="物品售价",itemDetails="物品详情",stockDetails="物品库存",professionDetails="专业用途"}) do
    local id="Items."..key
    local row=assert(S.entries[id])
    assert(row.topic=="物品提示" and row.title==title and S:Title(row)==DFUI.L(title),id)
    has(title,id)
    has(DFUI.defaults.Items[key][7],id)
end
assert(table.getn(S:Find("战斗统计"))==1 and S:Find("战斗统计")[1].id=="Meter.enabled")
do
    local count=0
    for _,r in pairs(S.entries) do
        if r.m=="full" then
            count=count+1
            assert(r.note~="" and not string.find(r.note,"^[A-Za-z]") and r.note~=r.title,r.id)
        end
    end
    assert(count==fullCount and S.entries["full.dfui.plateLayout"])
end
has("Shiftloot","Loot.autoloot")
has("自动拾取","Loot.autoloot")
has("拾取动画","Loot.no_animation")
has("拾取动画","Loot.fade_time")
has("拾取停留","Loot.hold_time")
has("拾取动画","Loot.extend_quality")
has("拾取绑定","Loot.autopickup_bop")
has("collector", "Collector.enabled")
local function browse()
    S:Open("")
    for i=1,indexed,S.pageSize do
        assert(S.offset==i-1)
        for j,b in ipairs(S.rows) do
            assert(b.entry==S.results[i+j-1] and b:IsShown()==(b.entry~=nil))
        end
        fire(S.nextPage,"OnClick")
    end
    S:Open("full.")
    assert(table.getn(S.results)==fullCount)
    S:Open("SuperWoW.")
    assert(table.getn(S.results)==13)
    fire(S.rows[1],"OnEnter")
    fire(S.nextPage,"OnClick")
    assert(S.offset==8 and not S.rows[8].entry,"overlapping final page")
    assert(GameTooltip:GetText()==S:Title(S.results[9]),"stale hover")
    fire(S.prevPage,"OnClick")
    assert(S.offset==0 and GameTooltip:GetText()==S:Title(S.results[1]))
    arg1=-1 fire(S.panel,"OnMouseWheel")
    assert(S.offset==3 and GameTooltip:GetText()==S:Title(S.results[4]))
    S.panel:Hide()
    assert(GameTooltip.hidden)
    log("PASS: delayed search, partial page and hover, rows",indexed)
end
browse()
S:Open("Auras.targetAuraSize")
assert(S.rows[1].entry.id=="Auras.targetAuraSize")
fire(S.edit,"OnEnterPressed")
assert(base.selectedTab==14 and S.panel.hidden)
local writes=0
local oldSetter=DFUI.SetTempDBNoCallback
function DFUI:SetTempDBNoCallback(m,k,v) writes=writes+1 oldSetter(self,m,k,v) end
-- Natural-language searches should locate controls without changing values.
do
    local count=0
    for id,queries in pairs({
        ["Player.frameScale"]="头像大小 玩家头像大小 头像缩放",
        ["Target.frameScale"]="目标头像大小 目标头像缩放",
        ["full.nameplates.width"]="改血条大小 血条大小 头顶血条大小 血条宽度 姓名板大小",
        ["Nameplates.renderMode"]="敌人血条",
        ["Auras.targetAuraSize"]="目标buff大小 目标图标大小",
        ["Auras.targetDebuffs"]="目标debuff",
        ["Raid.width"]="团队框架大小 团框血条",
        ["Mini.partyFrameScale"]="小队头像",
        ["Mini.petFrameScale"]="宠物血条",
        ["Mini.totFrameScale"]="目标的目标",
        ["Cast.barWidth"]="施法条大小 施法条宽度",
        ["TargetCast.showBar"]="目标读条",
        ["Bars.mainBarScale"]="技能栏大小",
        ["Cooldowns.showText"]="技能冷却 倒计时",
        ["Bars.hotkeyShow"]="隐藏快捷键 动作条快捷键",
        ["Loot.autoloot"]="关闭自动拾取 自动拾取 自动捡东西",
        ["Assist.autoSell"]="自动卖垃圾",
        ["Items.sellJunkButton"]="一键卖灰",
        ["Assist.autoRepair"]="自动修理 自动修装备",
        ["Bags.inventoryScale"]="背包大小",
        ["Bags.inventoryMode"]="背包合并",
        ["Items.bagSearch"]="背包搜索",
        ["ItemCompare.enableItemCompare"]="物品对比 装备对比",
        ["Character.showItemLevel"]="装等 物品等级",
        ["Meter.enabled"]="伤害统计",
        ["Assist.autoQuestTurnin"]="自动交任务",
        ["Chat.chatTimestamps"]="聊天时间",
        ["WorldMap.coordinates"]="地图坐标 世界地图坐标",
        ["Map.mapSize"]="小地图大小",
        ["Ui.cameraDistanceFactor"]="镜头距离",
        ["Xprep.showXpBar"]="经验条",
        ["Xprep.xpBarWidth"]="经验条大小 经验条宽度",
        ["Errors.hideErrors"]="关掉报错",
        ["GUI-Dragonflight.guiFontScale"]="插件设置字体大小",
        ["Target.healthSize"]="目标血量字体 目标生命值字号",
        ["Player.healthSize"]="玩家血量字号",
        ["Player.textColoringHealth"]="头像文字颜色",
        ["Player.frameFont"]="头像字体",
        ["Auras.partyAuraSize"]="小队buff大小",
        ["Auras.playerShowBuffTimer"]="自己buff时间",
        ["Auras.playerAuraSize"]="debuff大小",
        ["Cast.barHeight"]="施法条高度",
        ["Cast.showTime"]="读条时间",
        ["full.nameplates.notargalpha"]="姓名板透明度",
        ["full.global.font_unit"]="姓名板字体",
        ["Nameplates.classColor"]="姓名板职业色",
        ["full.nameplates.clickthrough"]="姓名板点击穿透",
        ["Cooldowns.fontSize"]="冷却字体 冷却字号",
        ["ComboPoints.scale"]="连击点大小",
        ["RangeIndicator.indicatorDark"]="距离提示",
        ["Bars.mainBarAlpha"]="动作条透明度",
        ["Bars.mainBarSpacing"]="动作条间距",
        ["Bars.mainBarGrid"]="动作条布局",
        ["Bars.macroShow"]="隐藏宏文字",
        ["Map.mapAlpha"]="地图透明度",
        ["Xprep.repBarWidth"]="声望条宽度",
        ["Bags.bagAlpha"]="背包按钮透明度",
        ["Chat.history"]="聊天记录",
        ["Chat.chatTimestampColor"]="聊天时间颜色",
        ["Chat.timestampFormat"]="聊天时间格式",
        ["ItemCompare.showDelta"]="装备属性变化 属性变化 装备差值",
        ["ItemCompare.alwaysCompare"]="自动对比 不按Shift对比",
        ["SuperWoW.fov"]="FOV 视角范围",
        ["SuperWoW.backgroundsound"]="后台声音",
        ["SuperWoW.macroExtend"]="宏字数",
        ["SuperWoW.chatBubbles"]="聊天气泡",
        ["Assist.uiMarkKnown"]="已学配方 配方染色",
        ["Assist.autoLearnReplace"]="自动升级技能",
        ["Micro.microScale"]="菜单栏大小",
        ["Micro.smallFPS"]="帧率 延迟 FPS",
        ["Raid.hidePower"]="团框蓝条",
        ["Raid.rangeAlpha"]="团框距离",
        ["Raid.tracking"]="团框光环",
        ["Xprep.autoTrack"]="自动切换声望",
        ["full.nameplates.showhp"]="姓名板血量",
        ["full.nameplates.debuffsize"]="姓名板减益大小",
        ["full.dfui.debuffSpacing"]="姓名板图标间距 姓名板减益横向间距",
        ["full.nameplates.barcombatstate"]="仇恨变色",
        ["Items.itemDetails"]="显示物品ID",
        ["Tooltip.toolTipMouse"]="鼠标提示跟随鼠标",
    }) do
        for query in string.gfind(queries,"%S+") do
            local first=S:Find(query)[1]
            assert(first and first.id==id,query.." -> "..(first and first.id or "none"))
            count=count+1
        end
    end
    assert(S:Find("目标 BUFF 大小")[1].id=="Auras.targetAuraSize")
    assert(S:Find("装备对比")[1].tab~=4 and S:Find("ItemCompare.enabled")[1].tab==4)
    assert(not next(S:Find("自动拾取 no_such_option")))
    S:Open("小地图坐标")
    assert(S.empty:IsShown() and string.find(S.empty:GetText(),"世界地图",1,true))
    S:Open("聊天字体")
    assert(S.results[1].id=="Chat.largeChat" and S.results[2].id=="Chat.outline")
    local right=0
    for _,b in ipairs(S.quickButtons) do
        assert(b.x>=right and b.x+b.w<S.panel.w)
        right=b.x+b.w
        fire(b,"OnClick")
        fire(S.edit,"OnTextChanged")
        if b~=S.conflictButton then assert(S.rows[1].entry,b.text:GetText()) end
    end
    S:Dismiss()
    assert(writes==0)
    log("PASS: player search phrases, first results, unavailable control and quick links",count)
end
local function topicTests()
    local links,total=0,0
    base:SelectTab(1)
    base:ScrollByWheel(-1)
    assert(base.scrollRange==0 and not base.isScrolling and base.currentScroll==0,"home scrolled past quick links")
    local slots={}
    for id,button in pairs(S.homeLinks) do
        local slot=button.x.."/"..button.y
        assert(not slots[slot] and button.x>=0 and button.x+button.w<=base.scrollChildren[1]:GetWidth(),id)
        assert(-button.y>=38 and -button.y+button.h<=150,"home link overlaps title or logo: "..id)
        slots[slot]=true
        base:SelectTab(1)
        fire(button,"OnEnter")
        assert(GameTooltip:IsOwned(button) and GameTooltip:GetText()==S:Title(S.entries[id]),id)
        fire(button,"OnLeave")
        assert(not S.topicPage)
        fire(button,"OnClick")
        local r=assert(S.entries[id])
        assert(S.selected==r and r.widget.parent:IsShown(),id)
        links=links+1
    end
    assert(links==8)
    for id,topic in pairs({["Items.bagSearch"]="背包与银行",["Items.sellJunkButton"]="交易与商人",
        ["Items.itemDetails"]="物品提示",["Ui.cameraDistanceFactor"]="镜头与外观",["Ui.lowHpWarn"]="错误与警报",
        ["ItemCompare.enableItemCompare"]="装备与对比",["Tooltip.toolTipMouse"]="鼠标提示",
        ["Cooldowns.showText"]="冷却数字",["ComboPoints.scale"]="连击点",["Chat.chatTimestamps"]="时间戳"}) do
        assert(S.entries[id].topic==topic,id)
    end
    for _,tab in ipairs({4,6,7,8,9,10,11,12,13,14,15,17}) do
        base:SelectTab(tab)
        local page=assert(S.topicPage)
        assert(page.tab==tab and page.header:IsShown())
        if tab==8 then assert(page.names[1]=="背包与银行") end
        if tab==6 or tab==8 or tab==9 or tab==10 or tab==12 or tab==13 or tab==15 then
            assert(page.buttons and not page.picker and page.header.w<=422)
            for _,name in ipairs(page.names) do
                local b=assert(page.buttons[name])
                assert(b.x+b.w<=page.toggle.x and (b.text.dfFullCaption or b.text:GetText())==DFUI.L(name))
            end
        end
        if tab==15 then assert(page.names[1]=="经验条") end
        fire(base.tabButtons[tab],"OnEnter")
        assert(GameTooltip:IsOwned(base.tabButtons[tab]))
        fire(base.tabButtons[tab],"OnLeave")
        if page.picker then
            fire(page.picker,"OnClick")
            assert(page.picker.popup:IsShown())
            assert(page.toggle.parent==page.picker.popup and page.toggle==page.picker.popup.topicToggle)
            local previous=page.current
            fire(page.toggle,"OnClick")
            assert(page.current=="全部" and not page.picker.popup:IsShown())
            fire(page.picker,"OnClick")
            fire(page.toggle,"OnClick")
            assert(page.current==previous and not page.picker.popup:IsShown())
        end
        local seen={}
        for i=1,table.getn(page.names) do
            if page.picker then page.picker:StepChoice(1)
            else fire(page.buttons[page.names[i]],"OnClick") end
            local topic=page.current
            assert(not seen[topic] and topic~="其他" and topic~="全部",topic)
            seen[topic]=true
            local n=0
            for _,r in pairs(S.entries) do
                if r.id=="Assist.masterOn" then assert(r.widget:IsShown())
                elseif r.tab==tab and r.widget then
                    local visible=r.topic==topic
                    assert(r.widget.parent:IsShown()==visible,r.id)
                    if visible then
                        assert(r.top==r.cardOffset-r.widget.parent.y and r.top<page.child:GetHeight(),r.id)
                        if r.dep and r.dep~="masterOn" then assert(S.entries[r.m.."."..r.dep].topic==topic,r.id) end
                        n=n+1
                    end
                end
            end
            if tab==9 then assert(S.plateButton:IsShown()==(topic=="姓名板")) end
            if tab==4 and topic=="面板皮肤" then
                assert(n==27 and S.entries["Battlegrounds.enabled"].topic==topic)
            else
                assert(n<=(tab==4 and 26 or 22),topic)
            end
            assert(n==page.counts[topic],topic)
            assert(base.slider:IsShown()==(base.scrollRange>0),"category scroll thumb: "..topic)
            -- A short page may scroll by less than the inset above its first card.
            local pos=math.min(7,base.scrollRange)
            base:SyncScrollRange(pos)
            fire(page.toggle,"OnClick")
            fire(page.toggle,"OnClick")
            assert(page.current==topic and base.currentScroll==pos,"lost category inset: "..topic)
            total=total+n
        end
        local previous=page.current
        fire(page.toggle,"OnClick")
        assert(page.current=="全部")
        for _,card in ipairs(page.cards) do assert(card.panel:IsShown()) end
        S:Jump(page.first[page.names[1]])
        assert(page.current=="全部")
        fire(page.toggle,"OnClick")
        assert(page.current==previous)
    end
    local raidRows=0
    for _,r in pairs(S.entries) do if r.raidPage then raidRows=raidRows+1 end end
    assert(raidRows==38 and total==indexed-fullCount-raidRows-2-1-hiddenCount,"missing topic assignment: "..total.." raid "..raidRows)
    base:SelectTab(8)
    local bags=S.topicPage
    for i,id in ipairs({"Assist.autoSell","Assist.autoRepair","ItemCompare.enableItemCompare"}) do
        base:SelectTab(8)
        fire(bags.buttons["背包与银行"],"OnClick")
        local link=bags.links.buttons[i]
        assert(link:IsShown() and link.entry.id==id and link.x+link.w<=bags.links.w,id)
        fire(link,"OnClick")
        assert(S.selected.id==id and S.topicPage.current==S.selected.topic,id)
    end
    assert(DFUI.gui.Samples.mode==3 and DFUI.gui.Samples.kind=="Tooltip")
    S:Open("血条大小")
    assert(table.getn(S.results)==6)
    for i,heading in pairs({[1]="头顶姓名板",[3]="玩家和目标框体",[5]="团队框体"}) do
        assert(S.rows[i].section:IsShown() and S.rows[i].section:GetText()==DFUI.L(heading),heading)
    end
    assert(S.rows[6].go:IsShown() and -S.rows[6].y+S.rows[6].h<551)
    fire(S.rows[5],"OnClick")
    assert(S.raidCard.page=="团队布局" and S.backToResults:IsShown() and not base.wheelHint:IsShown())
    fire(S.backToResults,"OnClick")
    assert(S.panel:IsShown() and S.edit:GetText()=="血条大小" and S.cursor==5)
    S:Open("SuperWoW.")
    fire(S.nextPage,"OnClick")
    local id=S.rows[2].entry.id
    fire(S.rows[2],"OnClick")
    assert(S.selected.id==id and S.topicPage.current==S.selected.topic)
    fire(S.backToResults,"OnClick")
    assert(S.offset==8 and S.cursor==10 and S.rows[2].entry.id==id)
    assert(not S.rows[1].section:IsShown() and S.rows[1].y==-102)
    S:Dismiss()
    -- Use the same clickable popup entry the player sees, starting from the top inset.
    base:SelectTab(14)
    local picker=S.topicPage.picker
    fire(picker,"OnClick")
    local entry
    for _,f in ipairs(frames) do
        if f.parent==picker.popup and f.itemText=="目标光环" then entry=f end
    end
    assert(entry and entry:IsShown() and string.find(entry.text:GetText(),"(13)",1,true))
    fire(entry,"OnClick")
    local first=S.entries["Auras.targetBuffs"]
    local initial=first.top
    assert(not picker.popup:IsShown() and S.topicPage.current=="目标光环" and base.currentScroll==0)
    fire(S.topicPage.toggle,"OnClick")
    assert(S.topicPage.current=="全部" and first.top-base.currentScroll==initial,"lost first card in full list")
    fire(S.topicPage.toggle,"OnClick")
    assert(S.topicPage.current=="目标光环" and base.currentScroll==0)
    has("常驻UI","Map.enabled")
    has("头顶血条","Nameplates.renderMode")
    has("团框大小","Raid.width")
    has("自动交任务","Assist.autoQuestTurnin")
    has("卖灰","Items.sellJunkButton")
    has("卖灰","Assist.autoSell")
    fire(S.topicPage.toggle,"OnClick")
    assert(S.topicPage.current=="全部")
    S:Open("目标 图标大小")
    assert(S.rows[1].entry.path=="单位框体 / 目标光环")
    assert(S.rows[1].entry.id=="Auras.targetAuraSize" and string.find(S.rows[1].title:GetText(),DFUI.L("目标光环"),1,true))
    S:Jump(S.rows[1].entry)
    assert(S.topicPage.current=="目标光环" and writes==0)
    local page=S.topicPage
    local r=S.entries["Auras.targetAuraSize"]
    base:SyncScrollRange(80)
    local y=r.top-base.currentScroll
    fire(page.toggle,"OnClick")
    assert(r.top-base.currentScroll==y and page.current=="全部")
    fire(page.toggle,"OnClick")
    assert(r.top-base.currentScroll==y and page.current=="目标光环")
    log("PASS: home links, category menus, parent switches, all settings and search",links,total)
end
topicTests()
local reached=0
for _,r in pairs(S.entries) do
    if r.m~="full" then
        S:Jump(r)
        if r.widget then
            assert(base.selectedTab==r.tab,r.id)
            if r.topic then assert(S.topicPage.current==r.topic and r.widget.parent:IsShown(),r.id) end
            if r.raidPage then assert(r.widget.parent:IsShown() and S.raidCard.page==r.raidPage,r.id) end
            local y=r.top-base.currentScroll
            assert(y>=0 and y<=515,r.id.." "..y)
            reached=reached+1
        else
            assert(r.m=="Orbs" and not enableOrbs and base.selectedTab==4,r.id)
        end
    end
end
assert(reached==indexed-fullCount-hiddenCount and writes==0)
DFUI.SetTempDBNoCallback=oldSetter
S:Jump(S.entries["full.nameplates.width"])
assert(base.selectedTab==9 and not DFUI.Plates.active)
click("Raid.compact",true)
assert(controls["Raid.rows"].isDisabled and controls["Raid.height"].isDisabled and not controls["Raid.width"].isDisabled)
click("Raid.compact",false)
assert(not controls["Raid.rows"].isDisabled)
do
    local d=DFUI.tempDB.Raid
    local combine,headers,order=d.combineGroups,d.headers,d.sortBy
    click("Raid.combineGroups",false)
    assert(not controls["Raid.groupSortBy"].isDisabled and d.groupSortBy=="姓名")
    assert(controls["Raid.sortBy"].isDisabled and not controls["Raid.headers"].isDisabled)
    click("Raid.combineGroups",true)
    assert(controls["Raid.groupSortBy"].isDisabled and d.groupSortBy=="姓名")
    assert(not controls["Raid.sortBy"].isDisabled and controls["Raid.headers"].isDisabled)
    assert(d.headers==headers and d.sortBy==order)
    click("Raid.combineGroups",combine)
    -- 原小队框被团队框体取代时，它的设置置灰并指向团队开关，恢复后可直接使用。
    do
        local names={"partyFrameScale","noPartyPercent","miniPartyTextMaxShow"}
        local party,hide,percent=d.partyMode,d.hideParty,DFUI.tempDB.Mini.noPartyPercent
        local function state(key,off,link)
            local r=S.entries["Mini."..key]
            local w=r.widget
            local gray=w.isDisabled or w.slider and w.slider.isDisabled
            assert((not not gray)==off,key.." disabled "..tostring(gray))
            assert((not not S:ModeReason("Mini",key))==off and S:Prerequisite(r)==link,key)
            assert(not off or DFUI.UIStrings[S:LocalReason(r)],key.." reason")
        end
        S:Write("Mini","noPartyPercent",true)
        S:Write("Raid","hideParty",true) S:Write("Raid","partyMode",false)
        for _,k in ipairs(names) do state(k,false) end
        S:Write("Raid","partyMode",true)
        for _,k in ipairs(names) do state(k,true,"Raid.partyMode") end
        S:Write("Raid","hideParty",false)
        for _,k in ipairs(names) do state(k,false) end
        S:Write("Raid","partyMode",false)
        S:Write("Mini","noPartyPercent",false)
        state("miniPartyTextMaxShow",true,"Mini.noPartyPercent") state("noPartyPercent",false)
        S:Write("Mini","noPartyPercent",percent)
        S:Write("Raid","hideParty",hide) S:Write("Raid","partyMode",party)
        for id,title in pairs({["Mini.enablePulse"]="小型框体的生命值或资源减少时闪一下",
            ["Player.combatGlow"]="近战自动攻击时头像框闪红光",["PVPIcon.pvpDark"]="玩家和目标使用深色 PvP 图标",
            ["Player.frameHide"]="非战斗时满血隐藏玩家框体（宠物框体一起隐藏）"}) do
            assert(S.entries[id].title==title and S:Title(S.entries[id])==DFUI.L(title),id)
        end
    end
    log("PASS: raid sort controls and retained headers")
end
log("PASS search, navigation, compact layout and zero writes",reached)

DFUI_SettingsHistory={}
do
    local auto,bind=S.entries["Loot.autoloot"],S.entries["Loot.autopickup_bop"]
    local original,oldSet,oldShift=DFUI.tempDB,SetAutoloot,IsShiftKeyDown
    local db=DFUI.Tweaks.Clone(original)
    DFUI.tempDB=db
    local calls,setting,shift=0,nil,false
    SetAutoloot=function(v) calls=calls+1 setting=v end
    IsShiftKeyDown=function() return shift end
    local function step(r,delta,confirm)
        r.widget:StepChoice(delta)
        if confirm~=nil then
            assert(S.confirm:IsShown(),r.id)
            fire(confirm and S.confirm.yes or S.confirm.no,"OnClick")
        end
        assert(not S.confirm:IsShown() and r.widget.selectedValue==S:Values(r),r.id)
    end
    db.Loot.autoloot,db.SuperWoW.autoloot,db.SuperWoW.shiftloot=true,true,true
    S:Sync(auto)
    S:Jump(auto)
    assert(S:Values(auto)=="自动，Shift 手动" and calls==0 and db.SuperWoW.autoloot and db.Loot.autoloot)
    step(auto,-1,false)
    assert(db.SuperWoW.shiftloot and calls==0)
    step(auto,-1,true)
    assert(not db.SuperWoW.shiftloot and db.SuperWoW.autoloot and db.Loot.autoloot and calls==1 and setting==1)
    step(auto,1,true)
    assert(db.SuperWoW.shiftloot and not db.SuperWoW.autoloot and not db.Loot.autoloot and calls==2)
    shift=true
    assert(not DFUI:ShouldAutoLoot(false,1))
    shift=false
    step(auto,1)
    assert(setting==0 and not DFUI:ShouldAutoLoot(false,0) and not S:Different(auto))
    SetAutoloot=nil
    step(auto,1,true)
    assert(db.Loot.autoloot and not db.SuperWoW.autoloot and DFUI:ShouldAutoLoot(false,0))
    step(auto,1)
    assert(not db.SuperWoW.shiftloot and db.Loot.autoloot)
    assert(S:ResetOne(auto,true) and not db.Loot.autoloot)
    db.SuperWoW.autoloot=true
    S:Sync(auto)
    assert(string.find(S:Reason(auto),"SuperWoW 不可用",1,true))
    assert(S:GuardChoice("Loot","autoloot","自动拾取") and S.confirm:IsShown())
    fire(S.confirm.yes,"OnClick")
    assert(db.Loot.autoloot and not db.SuperWoW.autoloot and DFUI:ShouldAutoLoot(false,0))
    db.Loot.enabled=false
    assert(S:Prerequisite(auto)=="Loot.enabled")
    db.Loot.enabled=true
    assert(S:ResetOne(auto,true))
    db.Assist.enabled,db.Assist.masterOn=true,true
    S:Jump(bind)
    step(bind,1,true)
    assert(db.Loot.autopickup_bop and not db.Assist.autoBoP)
    step(bind,1,false)
    assert(db.Loot.autopickup_bop and not db.Assist.autoBoP)
    step(bind,1,true)
    assert(not db.Loot.autopickup_bop and DFUI.Assist:IsEnabled("autoBoP"))
    db.Assist.masterOn=false
    assert(S:Prerequisite(bind)=="Assist.masterOn" and not DFUI.Assist:IsEnabled("autoBoP"))
    assert(S:ResetOne(bind,true) and not db.Assist.autoBoP and not db.Loot.autopickup_bop)
    DFUI.tempDB,SetAutoloot,IsShiftKeyDown=original,oldSet,oldShift
    S:Sync(auto) S:Sync(bind)
    DFUI_SettingsHistory={}
    log("PASS: unified pickup and bind modes, legacy overlap, Shift, confirmation and reset")
end
local function checkReset(id,value)
    local r=assert(S.entries[id])
    S:Write(r.m,r.k,value,r.tab==4)
    assert(S:Different(r),id)
    assert(S:ResetOne(r,true) and not S:Different(r),id)
    local v,d=S:Values(r)
    if type(v)=="table" then assert(v~=d and v[1]==d[1]) end
end
checkReset("Shield.shieldTint",{.111,.234,.456})
checkReset("Shield.shieldShowBar",not DFUI.defaults.Shield.shieldShowBar[1])
checkReset("Micro.microScale",1)
checkReset("Shield.shieldTextFormat","(N)")
checkReset("Errors.bugOnlyDFUI",true)
assert(not DFUI.errors.prefs.onlyDFUI)
checkReset("Assist.rollEpic",2)
checkReset("SuperWoW.fov",1.8)
checkReset("Orbs.lowHealthAlert",.4)
checkReset("Menu.enabled",false)
DFUI_SettingsHistory={}
DFUI:SetTempDB("Raid","scale",1.5)
local r=S.entries["Raid.scale"]
S.recent,S.changed=true,true
assert(not next(S:Find("")))
for i=1,9 do controls["Raid.scale"]:SetValue(1+i*.05) end
assert(table.getn(S:Find(""))==1 and S:Find("")[1]==r)
assert(S:ResetOne(r) and not next(S:Find("")))
S.changed=false
assert(S:Find("")[1]==r and controls["Raid.scale"]:GetValue()==1)
assert(DFUI:CreateProfile("Other") and DFUI:SwitchProfile("Other",true))
assert(not next(S:Find("")))
S:Write("Raid","width",145)
assert(S:Find("")[1]==S.entries["Raid.width"])
assert(DFUI:SwitchProfile("Default",true) and S:Find("")[1]==r)
assert(DFUI:DeleteProfile("Other",true) and not DFUI_SettingsHistory.Other)
S.recent=false
for i=1,23 do S:Remember("test"..i) end
S:Remember("test14")
assert(table.getn(DFUI_SettingsHistory.Default)==20 and DFUI_SettingsHistory.Default[1]=="test14")
S:Write("Chat","history",true)
local ok,warning=S:ResetOne(S.entries["Chat.history"])
assert(not ok and warning and DFUI.tempDB.Chat.history)
S:Open("Chat.history")
local reset=S.rows[1].reset
fire(reset,"OnClick")
assert(S.confirm.pending==S.entries["Chat.history"])
fire(S.panel,"OnHide")
assert(not S.confirm.pending and DFUI.tempDB.Chat.history)
S:Open("Chat.history")
fire(reset,"OnClick")
assert(DFUI:CopyProfile(nil,DFUI:ProfileSnapshot(),true,true))
fire(S.confirm.yes,"OnClick")
assert(DFUI.tempDB.Chat.history,"stale confirmation modified replacement profile")
fire(reset,"OnClick")
fire(S.confirm.yes,"OnClick")
assert(not DFUI.tempDB.Chat.history and not S.confirm.pending)
assert(not roundtrip().DFUI_SettingsHistory)
local function shortcutTests()
    for word,kind in pairs({["编辑模式"]="editor",["拖拽"]="editor",["微调"]="editor",
        ["快捷绑定"]="binding",["按键设置"]="native",["移动框体"]="editor",["锁定动作条"]="book"}) do
        S:Open(word)
        assert(S.rows[1].entry.action==kind and not S.rows[1].reset:IsShown() and not DFUI.Interaction.mode)
    end
    S:Dismiss()
    S:Shortcut("WorldMap","reveal",false)
    S.recent=true
    S:Open("WorldMap.reveal")
    S:Shortcut("WorldMap","reveal",true)
    assert(S.rows[1].entry==S.entries["WorldMap.reveal"] and controls["WorldMap.reveal"]:GetChecked())
    S:Shortcut("Bags","inventoryMode","分类")
    assert(controls["Bags.inventoryMode"].text:GetText()==DFUI.L("分类"))
    S:Shortcut("Items","bagSearch",false)
    assert(not controls["Items.bagSearch"]:GetChecked() and S:Find("")[1].id=="Items.bagSearch")
    S.recent=false
    S.panel:Hide()
end
shortcutTests()
log("PASS: single reset, hidden settings, recent edits, profile isolation, confirmation and export")

local function previewTests()
    local P=DFUI.gui.Samples
    function CooldownFrame_SetTimer(model,start,duration,enable)
        assert(model.noCooldownCount and start>0 and duration>0 and enable==1)
        model:Show()
    end
    local samples={Unit=12,Raid=3,Cast=4,Bars=9,Plate=7+table.getn(DFUI.PlateSettings.sceneOrder)}
    local function chooseMode(i)
        if P.object:IsShown() then
            local picker=P.pickers[P.kind]
            assert(picker:IsShown() and not P.pageDock.buttons[1]:IsShown())
            picker:StepChoice(i-P.mode)
        else
            local b=P.pageDock.buttons[i]
            assert(b:IsShown())
            fire(b,"OnClick")
        end
        assert(P.mode==i)
    end
    local function openSample(kind)
        base:SelectTab(({Unit=14,Bars=7,Raid=5,Cast=9,Plate=9})[kind])
        if kind=="Cast" or kind=="Plate" then
            fire(S.topicPage.buttons[kind=="Cast" and "施法条" or "姓名板"],"OnClick")
        end
        assert(P.shown and P.kind==kind and P.toggle:IsShown(),kind)
    end
    local function checkBounds(where)
        local function check(pool,n)
            for i=1,n do
                local t=pool[i]
                if t:IsShown() then
                    local w=(P.limit or 774)/2+.01
                    local h=P.room/2+.01
                    local label=where.." / "..tostring(t.path or t.textValue or i)
                    assert(t.w>0 and t.h>0 and (t.x+t.w)*P.factor<=w and t.x*P.factor>=-w,label.." width")
                    assert(t.y*P.factor<=h and (t.y-t.h)*P.factor>=-h,label.." height")
                end
            end
        end
        check(P.textures,P.nt)
        check(P.texts,P.nf)
    end
    local function findTexture(path)
        for i=1,P.nt do
            local t=P.textures[i]
            if t.path and string.find(t.path,path,1,true) then return t end
        end
    end
    local function hasText(s)
        s=P:SampleText(s)
        for i=1,P.nf do
            local f=P.texts[i]
            if f:IsShown() and f:GetText()==s then return f end
        end
    end
    local function sparks()
        local d=DFUI.tempDB.Cast
        local old=d.setFillDirection
        local function verify(n)
            local seen=0
            for i=1,P.nt do
                local t=P.textures[i]
                if t.path=="Interface\\CastingBar\\UI-CastingBar-Spark" then
                    seen=seen+1
                    assert(t.blend=="ADD" and t.drawLayer=="OVERLAY","opaque spark: "..P.kind.." "..P.mode)
                end
            end
            assert(seen==n,"unexpected spark count")
        end
        for _,dir in ipairs({"left","right","center"}) do
            d.setFillDirection=dir
            for mode=1,4 do
                P:Select("Cast",mode)
                if mode<=2 then arg1=.27 fire(P.canvas,"OnUpdate") end
                verify(mode<=2 and (dir=="center" and 2 or 1) or 0)
                if mode==4 or d.showIcon then
                    local pic=assert(findTexture(mode==2 and "Spell_Arcane_Blink" or "Spell_Frost_FrostBolt02"))
                    assert(pic.uv[1]==4/64 and pic.uv[4]==60/64)
                    if mode~=4 then
                        local rim=assert(findTexture("actionbars\\border.blp"))
                        assert(rim.w==20 and rim.h==20 and pic.w==18 and pic.h==18)
                        assert(pic.previewX-rim.previewX==1 and rim.previewY-pic.previewY==1)
                    end
                end
                if mode~=4 then
                    local bar=assert(findTexture("CastingBarStandard3.tga"))
                    assert(bar.blend=="BLEND" and bar.w>0 and bar.rgb[1]>.9)
                end
            end
        end
        d.setFillDirection=old
        local p=DFUI.tempDB.Player
        for _,mode in ipairs({10,9}) do
            P:Select("Unit",mode)
            local border=assert(findTexture(DFUI.PlayerBorderFile(p.eliteBorder)))
            local function part(u,v)
                for i=1,P.nt do
                    local t=P.textures[i]
                    if t.path and string.find(t.path,"PlayerStates.tga",1,true) and t.uv[1]==u/512 and t.uv[3]==(v or 2)/128 then return t end
                end
            end
            local state=assert(mode==9 and part(430) or findTexture("PlayerRest.tga"))
            local size=mode==9 and 16 or 20
            assert(state.w==size and state.h==size and state.x==border.x+(mode==9 and 83 or 86))
            assert(state.y==border.y-(mode==9 and 56 or 0))
            assert((part(400)~=nil)==(mode==10))
            local badge=part(2,78)
            if mode==9 and DFUI.tempDB.PVPIcon.enabled then
                assert(badge and badge.w==28 and badge.h==41 and badge.x==border.x+30 and badge.y==border.y-44)
            else assert(not badge) end
            checkBounds("player status")
        end
        verify(DFUI.tempDB.Player.energyTick and 1 or 0)
        P:Select("Raid",3)
        for i=1,P.nt do assert(P.textures[i].blend=="BLEND","spark blend leaked into raid") end
        log("PASS: additive cast and energy sparks, center pair, interrupted and target casts, pooled blend reset")
    end
    local function geometry()
        base:SelectTab(14)
        local db=DFUI.tempDB
        local original=db
        DFUI.tempDB=DFUI.Tweaks.Clone(db)
        db=DFUI.tempDB
        local a=db.Auras
        a.enabled,a.playerBuffs,a.playerDebuffs=true,true,true
        a.playerAurasPerRow=6
        do
            local mini=db.Mini
            local ax,ay,show=a.partyAuraX,a.partyAuraY,a.partyBuffs
            local enhanced,debuffs=a.partyEnhanced,a.partyDebuffs
            a.partyEnhanced,a.partyDebuffs=false,true
            a.partyAuraX,a.partyAuraY,a.partyBuffs=41,20,true
            db.HealPredict.enabled,db.HealPredict.showParty=true,true
            mini.miniTextShow,mini.noPartyPercent,mini.miniPartyTextMaxShow=true,true,true
            mini.colorClass=false
            P:Select("Unit",4)
            local negative=assert(findTexture("Spell_Shadow_ShadowBolt"))
            assert(negative.previewW==15 and negative.previewH==15 and not findTexture("Spell_Frost_FrostBolt02"))
            a.partyEnhanced=true
            P:Select("Unit",4)
            local border=assert(findTexture("party\\frame.tga"))
            local hp=assert(findTexture("party\\health.tga"))
            local gain=assert(findTexture("party\\health-tint.tga"))
            assert(gain.previewH==10 and gain.previewY==hp.previewY and gain.uv[1]==hp.uv[2])
            assert(hp.uv[1]==29/128 and hp.uv[2]==(29+.66*70)/128 and hp.uv[3]==3/16 and hp.uv[4]==13/16)
            local power=assert(findTexture("party\\mana.tga") or findTexture("party\\power-tint.tga"))
            assert(not findTexture("pet.blp") and border.previewW==120 and border.previewH==49)
            assert(border.uv[1]==123/256 and border.uv[3]==57/256)
            assert(hp.previewX-border.previewX==44 and hp.previewY-border.previewY==-17 and hp.previewH==10)
            assert(power.previewX-border.previewX==40 and power.previewY-border.previewY==-28 and power.previewH==7)
            assert(power.uv[1]==27/128 and power.uv[2]==(27+.53*74)/128 and power.uv[3]==4/16 and power.uv[4]==11/16)
            local firstAura=assert(findTexture("Spell_Frost_FrostBolt02"))
            assert(firstAura.previewX-power.previewX==7 and power.previewY-firstAura.previewY==13)
            assert(power.previewY-power.previewH-firstAura.previewY==6)
            a.partyAuraX,a.partyAuraY,a.partyBuffs=ax,ay,show
            a.partyEnhanced,a.partyDebuffs=enhanced,debuffs
            assert(hasText("660/1000"))
            mini.noPartyPercent=false
            P:Select("Unit",4) assert(hasText("66%"))
            mini.miniTextShow=false
            P:Select("Unit",4) assert(not hasText("66%"))
            checkBounds("party portrait")
            db.Mini=DFUI.Tweaks.Clone(original.Mini)
            db.HealPredict=DFUI.Tweaks.Clone(original.HealPredict)
            log("PASS: party preview atlas, bar offsets and text options")
        end
        local d=db.Player
        d.textShow,d.textMaxShow,d.noPercent=true,true,false
        db.Shield.enabled,db.Shield.shieldShowText=true,true
        local suffix=DFUI.Typography.ShieldSuffix(480,false,"+N",false,db.Shield.shieldTextColor)
        local hpText="3320/5000"..suffix
        db.Shield.shieldTextFormat="+N"
        db.Colors.unitNameClass=false
        db.Colors.statusTextMode="生命渐变与资源色"
        d.manaSize=18
        P:Select("Unit",1)
        local name=assert(hasText("玩家"))
        assert(name.flags=="" and name.rgb[2]==.82)
        local level=assert(hasText("60"))
        local chinese=GetLocale()=="zhCN" or GetLocale()=="zhTW"
        assert(level.flags==(chinese and "OUTLINE" or "") and level.shadowY==(chinese and 0 or -1))
        assert(level.rgb[2]==.82 and level.fontSize==d.levelSize)
        assert(hasText("1590/3000").fontSize==12 and d.manaSize==18)
        assert(hasText("1590/3000").shadowY==0 and name.shadowY==-1)
        local tint=hasText(hpText).rgb
        assert(math.abs(tint[1]-.836)<.001 and tint[2]==1 and tint[3]==.5)
        assert(hasText("1590/3000").rgb[1]==(2+db.Colors.colorMana[1])/3)
        assert(hasText("3").rgb[2]==1 and hasText("2").rgb[3]==1)
        local external=DFUI.Tweaks.external[22]
        DFUI.Tweaks.external[22]=true
        d.textColoringHealth=false
        P:Select("Unit",1)
        assert(hasText(hpText).rgb[1]==1 and hasText(hpText).rgb[3]==1)
        DFUI.Tweaks.external[22]=external
        do
            local orb=db.Orbs
            orb.showOrbs,orb.showText,orb.textFormat=true,true,"percent"
            orb.orbScale,orb.textSize=.3,8
            local oldPower,colors=UnitPowerType,DFUI.powerColors
            UnitPowerType=function() return 3 end
            DFUI.powerColors={[3]={.7,.6,.3}}
            P:Select("Bars",8)
            UnitPowerType,DFUI.powerColors=oldPower,colors
            local gloss,glow=findTexture("orb_gloss"),findTexture("orb_lowhp_glow")
            assert(gloss.opacity==orb.orbAlpha*.35 and glow.drawLayer=="BACKGROUND")
            assert(math.abs(glow.opacity-orb.orbAlpha*.6)<.0001)
            local fills=0
            for n=1,P.nt do
                local t=P.textures[n]
                if t.path and string.find(t.path,"orb_filling21",1,true) then
                    fills=fills+1
                    local pct=fills==1 and .22 or .53
                    local height=(15+226*pct)/256
                    assert(t.uv[3]==1-height and math.abs(t.previewH-45*height)<.001)
                    if fills==2 then assert(t.rgb[1]==.7 and t.rgb[2]==.6 and t.rgb[3]==.3) end
                end
            end
            assert(fills==2)
            for _,value in ipairs({"22%","53%"}) do
                local number=assert(hasText(value))
                assert(number.shadowY==0 and number.flags=="OUTLINE" and number.fontSize==.3*8)
            end
            P:Select("Unit",1)
            assert(hasText("玩家").shadowY==-1)
        end
        db.Cooldowns.enabled,db.Cooldowns.showText=true,true
        db.Bars.hotkeyShow=true
        P:Select("Bars",1)
        local spell=assert(findTexture("Spell_Frost_FrostBolt02"))
        assert(spell.uv[1]==4/64 and spell.uv[2]==60/64)
        local key=assert(hasText("5"))
        assert(key.shadowY==0 and key.flags=="OUTLINE" and key.fontSize==10*db.Bars.hotkeyScale)
        local red=0
        for i=1,P.nf do
            local label=P.texts[i]
            if (label:GetText()=="8" or label:GetText()=="2") and label.rgb[2]==DFUI.Typography.red[2] then
                assert(label.flags=="OUTLINE" and label.fontSize==db.Cooldowns.fontSize)
                red=red+1
            end
        end
        assert(red==2)
        db.Shield.shieldShowBar,db.Shield.shieldOverlay,db.Shield.shieldGlow=true,true,true
        for _,style in ipairs(DFUI.defaults.Player.eliteBorder[3]) do
            d.eliteBorder=style
            P:Select("Unit",1)
            local frame=assert(findTexture(DFUI.PlayerBorderFile(style)))
            local bg=assert(findTexture("DF-Background.blp"))
            local portrait=P.textures[2]
            local hp=assert(findTexture("healthDF2.tga"))
            assert(frame.uv[1]==1 and frame.uv[2]==0 and bg.uv[1]==0 and bg.uv[2]==1,style)
            local tall=style=="dfui nebula" or style=="dfui evolved"
            assert(frame.h==(tall and 104 or 86) and frame.uv[4]==frame.h/128,style)
            -- Stock art: portrait ring is at u=183/256, v=43/128.
            assert(math.abs(portrait.x+portrait.w/2-(frame.x+73))<=2 and math.abs(portrait.y-portrait.h/2-(frame.y-43))<=2)
            assert(hp.x==frame.x+100 and hp.y==frame.y-29)
            local shield=assert(findTexture("shield-fill"))
            local stripe=assert(findTexture("shield-overlay"))
            assert(shield.y==hp.y-hp.h*5/32 and shield.h==hp.h*20/32)
            assert(stripe.y==shield.y and stripe.h==shield.h and stripe.uv[4]==shield.h/32)
            assert(hasText("66%") and hasText("53%") and hasText("1590/3000") and hasText(hpText) and not hasText("+480"))
            local first=findTexture("FrostBolt02")
            local fourth=findTexture("ShadowBolt")
            assert(first.x==fourth.x and fourth.y==first.y-math.max(5,a.playerAuraSpacing)-a.playerAuraSize)
            checkBounds(style)
        end
        P:Select("Unit",8)
        local full=assert(findTexture("healthDF2.tga"))
        local glow=assert(findTexture("shield-overshield"))
        assert(glow.blend=="ADD" and not findTexture("shield-fill"))
        assert(glow.y==full.y-full.h*5/32 and glow.h==full.h*20/32)
        P:Select("Unit",2)
        assert(findTexture("FrameDF1.blp").uv[1]==0 and not findTexture("shield-fill") and not hasText(hpText) and hasText("3.3k/5.0k"))
        assert(math.abs(P.textures[2].x+31-(findTexture("FrameDF1.blp").x+185))<2)
        fire(P.pickers.Unit,"OnClick")
        for _,b in ipairs(frames) do
            if b.parent==P.pickers.Unit.popup and b.itemText=="焦点" then fire(b,"OnClick") break end
        end
        assert(P.mode==7 and P.copy.hidden and P.pickers.Unit.popup.hidden)
        fire(P.previous,"OnClick")
        assert(P.mode==6 and S.selected.id=="Mini.totFrameScale")
        base:SelectTab(5)
        P:Select("Raid",3)
        assert(P.docked and P.room==324 and P.limit==384 and base.scrollFrame:GetHeight()==530)
        checkBounds("docked raid")
        base:SelectTab(14)
        P:Select("Unit",1)
        local small=P.factor
        fire(P.resize,"OnClick")
        assert(P.large and P.room>200 and P.factor>=small and base.scrollFrame:GetHeight()==205)
        checkBounds("expanded unit")
        fire(P.resize,"OnClick")
        assert(not P.large and P.pageSide and base.scrollFrame:GetHeight()==530)
        -- Exercise the actual configured limits in both directions, including
        -- layouts whose icon and text extents exceed the base frame.
        for _,edge in ipairs({1,2}) do
            for _,r in pairs(S.entries) do
                if r.tab==14 or r.tab==7 or r.tab==9 or r.tab==5 then
                    local def=DFUI.defaults[r.m][r.k]
                    if def[2]=="slider" then db[r.m][r.k]=def[3][edge] end
                end
            end
            for kind,n in pairs(samples) do
                openSample(kind)
                for i=1,n do
                    P:Select(kind,i)
                    if P.canvas:GetScript("OnUpdate") then arg1=1.2 fire(P.canvas,"OnUpdate") end
                    checkBounds(kind..i.." edge "..edge)
                end
            end
        end
        DFUI.tempDB=original
        for _,spec in ipairs({{"Mini.totFrameScale","Unit",6},{"Focus.focusDebuffSize","Unit",7},
            {"Shield.shieldGlowWidth","Unit",8},{"HealPredict.showParty","Unit",4},{"Player.restingAlpha","Unit",10},
            {"Bars.petbarScale","Bars",6},{"Bars.shapeshiftSpacing","Bars",7},{"ComboPoints.scale","Bars",9},
            {"TargetCast.showBar","Cast",4},{"Nameplates.renderMode","Plate",samples.Plate}}) do
            S:Jump(S.entries[spec[1]])
            assert(P.kind==spec[2] and P.mode==spec[3],spec[1])
        end
        log("PASS: unit and plate samples, seven mirrored player borders, aura rows, dropdown, enlarged view, min/max bounds and routing")
    end
    -- Compare actual drawing commands on a throwaway profile. The four
    -- nonvisual shield settings depend on combat events or debug output.
    local function sweep()
        local original=DFUI.tempDB
        local oldClass=RAID_CLASS_COLORS.MAGE
        RAID_CLASS_COLORS.MAGE={r=.25,g=.78,b=.92}
        DFUI.tempDB=DFUI.Tweaks.Clone(original)
        local db=DFUI.tempDB
        local skipped={shieldTalentFix=true,shieldTrackWards=true,shieldAutoCalibrate=true,shieldDebug=true}
        local function draw(r)
            S:Follow(r)
            if P.canvas:GetScript("OnUpdate") then arg1=.11 fire(P.canvas,"OnUpdate") end
            checkBounds(r.id)
            local signature={P.kind,P.mode,P.factor,P.ns,P.caption:GetText(),P.canvas:GetAlpha()}
            local function add(pool,n)
                for i=1,n do
                    local v=pool[i]
                    if v:IsShown() then
                        table.insert(signature,table.concat({v.path or v.textValue or "",v.x,v.y,v.w,v.h,
                            v.fontPath or "",v.fontSize or "",v.flags or "",v.justification or "",v:GetAlpha(),
                            table.concat(v.uv or {}," "),table.concat(v.rgb or {}," ")}," "))
                    end
                end
            end
            add(P.textures,P.nt)
            add(P.texts,P.nf)
            return table.concat(signature,"\n")
        end
        local count=0
        for id,r in pairs(S.entries) do
            if (r.tab==5 or r.tab==7 or r.tab==9 or r.tab==14) and not (r.m=="Shield" and skipped[r.k]) then
                if base.selectedTab~=r.tab then base:SelectTab(r.tab) end
                -- Disabled module rows have no topic. Select their owning
                -- preview explicitly instead of inheriting a random prior topic.
                if r.m=="Orbs" and not r.topic then S:RevealTopic(S.entries["Bars.mainBarGrid"])
                else S:RevealTopic(r) end
                local def=DFUI.defaults[r.m][r.k]
                local orig=db[r.m][r.k]
                if id=="Raid.sortBy" then db.Raid.combineGroups=true end
                local options
                if def[2]=="checkbox" then options={false,true}
                elseif def[2]=="slider" then options={def[3][1],def[3][2]}
                elseif def[2]=="dropdown" then options=def[3]
                else options={{.1,.4,.5},{.7,.9,.2}} end
                local last,changed
                for _,v in ipairs(options) do
                    db[r.m][r.k]=v
                    local current=draw(r)
                    if last and current~=last then changed=true end
                    last=current
                end
                db[r.m][r.k]=orig
                if id=="Raid.sortBy" then db.Raid.combineGroups=original.Raid.combineGroups end
                assert(changed,"no preview feedback: "..id)
                count=count+1
            end
        end
        DFUI.tempDB=original
        RAID_CLASS_COLORS.MAGE=oldClass
        log("PASS: preview drawing or caption changed across settings",count)
    end
    local function pageTests()
        local original,before,count=DFUI.tempDB,DFUI:ProfileSnapshot(),writes
        DFUI.tempDB=DFUI.Tweaks.Clone(original)
        local db=DFUI.tempDB
        db.Items.enabled,db.Items.bagSearch,db.Items.qualityBorders=true,true,true
        db.Map.showZoom=true
        db.Assist.enabled,db.Assist.masterOn,db.Assist.uiTargetArrow=true,true,true
        do
            local a=db.Assist
            local prev,alert,attack=a.targetArrowStyle,a.uiCombatAlert,a.uiAttackBar
            a.uiCombatAlert,a.uiAttackBar=true,true
            local banner,art=DFUI.Assist.CombatAlertArt,DFUI.Assist.AttackBarArt
            for _,style in ipairs(DFUI.Assist.TargetArrowStyles) do
                a.targetArrowStyle=style.name
                P:Select("Assist",1)
                local icon=assert(findTexture(DFUI.Assist.TargetArrowTexture()))
                local size,x,y=DFUI.Assist.TargetArrowLayout()
                local bg=assert(findTexture(banner.texture))
                assert(bg.w==200 and bg.h==70 and bg.drawLayer=="BACKGROUND")
                assert(icon.w==size and icon.h==size and icon.drawLayer=="OVERLAY")
                assert(math.abs(icon.x+size/2-x-bg.x-100)<.001)
                assert(math.abs(icon.y-size-y-bg.y+121)<.001)
                local edge=assert(findTexture(art.border))
                local fill=assert(findTexture(art.fill))
                assert(edge.w==200 and edge.h==16 and edge.w==findTexture(art.background).w)
                assert(math.abs(fill.uv[2]-1.6/2.6)<.001 and findTexture(art.spark).blend=="ADD")
                checkBounds("Assist "..style.name)
            end
            P:Select("Assist",2)
            assert(findTexture(banner.texture) and not findTexture(art.border))
            a.uiTargetArrow,a.uiCombatAlert,a.uiAttackBar=false,false,false
            P:Select("Assist",1)
            assert(not findTexture(banner.texture) and not findTexture(DFUI.Assist.TargetArrowTexture()))
            assert(not findTexture(art.border) and not findTexture(art.spark))
            a.targetArrowStyle,a.uiCombatAlert,a.uiAttackBar,a.uiTargetArrow=prev,alert,attack,true
            log("PASS: 8 combat arrows, centered bounds, alert, attack frame, spark and clearing")
        end
        local cases={
            {"Items.itemDetails","Tips",3},{"Cooldowns.showText","Cooldown",3},
            {"Bags.inventoryScale","Bags",2},{"Map.mapSize","Map",2},{"Xprep.xpBarWidth","Xprep",5,false},
            {"Chat.chatTimestamps","Chat",3},{"Loot.scale","Loot",2},{"Tooltip.toolTipMouse","Tooltip",2},
            {"Micro.switchColor","Micro",2,true},{"Assist.uiTargetArrow","Assist",6},
        }
        local function choose(id)
            local r=assert(S.entries[id],id)
            base:SelectTab(r.tab)
            if S.topicPage and S.topicPage.current=="全部" then fire(S.topicPage.toggle,"OnClick") end
            S:Jump(r)
            assert(r.widget.parent:IsShown() and r.top-base.currentScroll<base.scrollFrame:GetHeight(),id)
        end
        local function cycle()
            for _,spec in ipairs(cases) do
                local id,name,n,wide=unpack(spec)
                choose(id)
                assert(P.shown and P.kind==name and P.pageKind==name and P.pageSide==not wide,id)
                assert(not P.docked and P.resize:IsShown() and P.pageDock:IsShown(),name)
                if not wide then
                    assert(S.topicPage.child:GetWidth()==(name=="Assist" and 470 or 500) and base.scrollFrame.x==-414)
                    assert(S.entries[id].widget.parent:GetWidth()<=475)
                end
                for i=1,n do
                    chooseMode(i)
                    local fade=name=="Cooldown" and i==2 and db.RangeIndicator.indicatorFade and db.RangeIndicator.enabled
                    local gain=name=="Xprep" and i==3 and db.Xprep.showXpBar
                    assert(P.mode==i and P.nt>0 and P.nf>0 and (not not P.canvas:GetScript("OnUpdate"))==(not not (fade or gain)),name)
                    checkBounds(name..i)
                end
                fire(P.toggle,"OnClick")
                assert(not P.shown and not P.pageKind and base.scrollFrame.x==-54 and not P.pageDock:IsShown())
                if not wide then
                    assert(S.topicPage.child:GetWidth()==(name=="Assist" and 800 or 633))
                    assert(S.entries[id].widget.parent:GetWidth()==(name=="Assist" and 680 or 608))
                end
                base:SelectTab(1)
                base:SelectTab(S.entries[id].tab)
                assert(not P.shown,id.." reopened by tab")
                fire(P.toggle,"OnClick")
                assert(P.shown and P.kind==name and P.mode==n,id.." lost selected mode")
            end
        end
        base.mainFrame:Show()
        local previewBefore=DFUI.Tweaks.Clone(db)
        cycle()
        local frameCount=table.getn(frames)
        cycle()
        assert(DFUI.gui.Workspace.SameSnapshot(previewBefore,db),"preview controls modified tempDB")
        assert(table.getn(frames)==frameCount,"new page preview allocated duplicate frames")
        local function click(i)
            local hit=assert(P.hits[i])
            assert(hit:IsShown())
            fire(hit,"OnClick")
        end
        db.Items.itemDetails,db.Items.vendorPrice,db.Items.professionDetails,db.Items.stockDetails=true,true,true,true
        choose("Items.professionDetails")
        assert(P.kind=="Tips" and P.mode==2 and hasText("银叶草") and hasText("炼金术"))
        assert(hasText("库存合计") and hasText("10 铜") and not P.bagFilter:IsShown())
        click(1)
        assert(hasText("装备等级") and hasText("附魔") and not hasText("材料用途"))
        click(3)
        assert(hasText("强效治疗药水") and hasText("堆叠上限"))
        db.Items.itemDetails=false
        S:OnEdit("Items","itemDetails")
        assert(not hasText("物品 ID") and hasText("单件售价"))
        local previousTenths=db.Cooldowns.lastSecondTenths
        db.Cooldowns.lastSecondTenths=false
        choose("Cooldowns.showText")
        assert(P.kind=="Cooldown" and P.hitCount==8)
        click(2)
        click(8)
        assert(P.coolPlaying and hasText("暂停"))
        arg1=1.75 fire(P.canvas,"OnUpdate")
        assert(P.coolTime==7 and hasText("剩余 7 秒"))
        fire(P.resize,"OnClick")
        arg1=.25 fire(P.canvas,"OnUpdate")
        assert(P.coolTime==6 and hasText("剩余 6 秒"),"cooldown lost fractional time on redraw")
        fire(P.resize,"OnClick")
        click(8)
        assert(not P.canvas:GetScript("OnUpdate") and not P.coolPlaying)
        click(8)
        arg1=.75 fire(P.canvas,"OnUpdate")
        fire(P.toggle,"OnClick")
        fire(P.toggle,"OnClick")
        assert(not P.coolPlaying and not P.canvas:GetScript("OnUpdate"))
        click(8)
        arg1=.25 fire(P.canvas,"OnUpdate")
        assert(P.coolTime==5,"fold dropped fractional cooldown progress")
        arg1=4.25 fire(P.canvas,"OnUpdate")
        assert(P.coolTime==1 and hasText("剩余 1 秒"))
        db.Cooldowns.lastSecondTenths=true
        arg1=.25 fire(P.canvas,"OnUpdate")
        assert(P.coolTime==.5 and hasText("0.5") and hasText("剩余 0.5 秒"))
        arg1=.5 fire(P.canvas,"OnUpdate")
        assert(P.mode==3 and not P.coolPlaying and hasText("冷却结束"))
        db.Cooldowns.lastSecondTenths=previousTenths
        choose("RangeIndicator.indicatorAlpha")
        assert(P.kind=="Cooldown" and P.mode==2)
        do
            local r=db.RangeIndicator
            local simple,fade,alpha=r.indicatorSimple,r.indicatorFade,r.indicatorAlpha
            r.indicatorSimple,r.indicatorFade,r.indicatorAlpha=true,true,.6
            S:OnEdit("RangeIndicator","indicatorSimple")
            assert(string.find(S.entries["RangeIndicator.indicatorSimple"].title,"圆点",1,true))
            arg1=.1 fire(P.canvas,"OnUpdate")
            assert(math.abs(hasText("●"):GetAlpha()-.3)<.001)
            fire(P.resize,"OnClick")
            assert(math.abs(hasText("●"):GetAlpha()-.3)<.001)
            fire(P.resize,"OnClick")
            arg1=.1 fire(P.canvas,"OnUpdate")
            assert(math.abs(hasText("●"):GetAlpha()-.6)<.001)
            r.indicatorFade=false
            S:OnEdit("RangeIndicator","indicatorFade")
            assert(not P.canvas:GetScript("OnUpdate"))
            r.indicatorSimple,r.indicatorFade,r.indicatorAlpha=simple,fade,alpha
            S:OnEdit("RangeIndicator","indicatorSimple")
        end
        click(8)
        fire(P.toggle,"OnClick")
        assert(not P.coolPlaying and not P.canvas:GetScript("OnUpdate"))
        fire(P.toggle,"OnClick")
        fire(S.topicPage.toggle,"OnClick")
        S:OnEdit("Bars","mainBarGrid")
        assert(P.kind=="Bars" and not P.pageSide)
        S:OnEdit("Cooldowns","fontSize")
        assert(P.kind=="Cooldown" and P.pageSide and P.mode==1)
        choose("Bars.mainBarGrid")
        assert(P.kind=="Bars" and not P.pageSide)
        choose("Auras.targetAuraSize")
        click(3)
        assert(P.mode==2 and P.hitCount==15)
        click(5)
        assert(hasText("霜甲术") and hasText("剩余 14 分  ·  1 层"))
        click(15)
        assert(P.auraPick==12 and hasText("剩余 7 秒  ·  3 层"))
        click(1)
        assert(P.hitCount==11)
        click(2)
        assert(P.hitCount==7)
        click(3)
        S:OnEdit("Auras","targetAuraX")
        assert(P.hitCount==0)
        fire(P.toggle,"OnClick")
        fire(P.toggle,"OnClick")
        assert(P.mode==2 and P.hitCount==0,"fold lost aura anchor preview")
        base:SelectTab(10)
        base:SelectTab(14)
        assert(P.mode==2 and P.hitCount==0 and P.editKey=="targetAuraX","tab lost aura offset preview")
        S:OnEdit("Auras","targetAuraSize")
        assert(P.hitCount==15,"aura grid did not return after editing offsets")
        fire(S.topicPage.toggle,"OnClick")
        S:OnEdit("Player","frameScale")
        assert(P.mode==1 and P.hitCount==0)
        fire(P.toggle,"OnClick")
        S:OnEdit("Auras","targetDebuffs")
        fire(P.toggle,"OnClick")
        assert(P.mode==2 and P.hitCount==7,"folded edit lost debuff selection in all settings")
        click(3)
        S:OnEdit("Auras","playerAuraSize")
        assert(P.mode==1 and P.hitCount==15)
        click(2)
        assert(P.hitCount==7)
        click(3)
        choose("Player.frameScale")
        assert(P.hitCount==0)
        choose("Nameplates.renderMode")
        assert(P.kind=="Plate" and P.hitCount==2)
        click(1)
        assert(P.mode==5 and hasText("友方生物"))
        click(2)
        assert(P.mode==6 and hasText("中立生物"))
        click(2)
        assert(P.mode==4 and hasText("敌对生物"))
        chooseMode(7)
        assert(hasText("精英生物") and hasText("62+"))
        chooseMode(8)
        assert(P.classicGeometry and P.classicGeometry.w==86 and not DFUI.Plates.active)
        checkBounds("read-only Dragonflight preview")
        do
            local char=DFUI_PlatesCharacter
            chooseMode(9)
            local catalog=DFUI.PlateSettings
            assert(hasText(catalog:Text(GetLocale(),"attackMe")) and hasText(catalog:Text(GetLocale(),"attackOther")))
            assert(hasText("敌人1") and hasText("敌人2") and hasText("敌人3"))
            checkBounds("three tank targets")
            chooseMode(10)
            assert(hasText("治疗术") and findTexture("Spell_Shadow_ShadowWordPain") and findTexture("Ability_Rogue_KidneyShot"))
            checkBounds("non-target heal and own effects")
            chooseMode(11)
            assert(hasText("队友2") and hasText("队友3") and hasText("队友4") and hasText("43%") and findTexture("raidicons"))
            checkBounds("four allies")
            chooseMode(12)
            assert(hasText("敌对玩家1") and hasText("友方玩家") and hasText("敌对玩家2") and findTexture("GroundingTotem"))
            assert(hasText("恐惧术") and DFUI_PlatesCharacter==char and not DFUI.Plates.active)
            checkBounds("PvP players, unknown class and totem")
            chooseMode(8)
        end
        assert(S:PlateMode("nameplates.friendlynpc")==5 and S:PlateMode("nameplates.neutralnpc")==6)
        choose("Bags.markNew")
        assert(P.mode==1 and P.bagFilter:IsShown())
        do
            local function rim(name,side)
                local t=assert(findTexture("slot_"..name..".tga"),name)
                assert(t.uv[1]==12/64 and t.uv[2]==52/64 and t.uv[3]==12/64 and t.uv[4]==52/64)
                assert(t.blend=="BLEND" and t.drawLayer=="OVERLAY" and t.previewW==side)
                assert(t.opacity==(name=="neutral" and .65 or name=="green" and .90 or 1))
                assert(t.rgb[1]==1 and t.rgb[2]==(name=="green" and .80 or 1) and t.rgb[3]==1)
            end
            local function backgrounds()
                local n=0
                for j=1,P.nt do
                    local t=P.textures[j]
                    if t.previewW==242 and t.previewH==49 and t.rgb[4]==.12 then n=n+1 end
                end
                return n
            end
            local fresh=db.Bags.markNew
            db.Bags.markNew=true
            P:Select("Bags",1)
            local function checkSlots(used)
                local surface=P.textures[1]
                assert(surface.drawLayer=="BACKGROUND" and surface.rgb[1]<.1 and surface.previewH==253)
                local icons,empty=0,0
                for i=1,P.nt do
                    local t=P.textures[i]
                    if t.previewH>=250 and t.previewW>=310 then
                        assert(t==surface,"bag outline covers the inventory")
                    elseif math.abs(t.previewW-35*34/37)<.001 then
                        if string.find(t.path,"Interface\\Icons\\",1,true) then
                            assert(t.drawLayer=="BORDER")
                            icons=icons+1
                        elseif string.find(t.path,"empty.tga",1,true) then empty=empty+1 end
                    end
                end
                assert(icons==used and empty==40-used,"missing preview slots")
                assert(findTexture("gold.tga") and findTexture("silver.tga") and findTexture("copper.tga"))
                checkBounds("inventory")
            end
            checkSlots(34)
            do
                local old=DFUI.tempDB.Bags
                local b=setmetatable({showBags=true,toggleBags=true,showToggle=true,bagAlpha=.6,
                    bagScale=1.5,bagColor={.8,.6,.4},bagDarkMode=.5},{__index=old})
                DFUI.tempDB.Bags=b
                local mask,applied=SetPortraitToTexture,0
                SetPortraitToTexture=function(t,path) applied=applied+1 t:SetTexture(path) end
                P:Select("Bags",1)
                local main=assert(findTexture("bigbag.blp"))
                local rim=assert(findTexture("bagslotCutout.blp"))
                local arrow=assert(findTexture("expand.tga"))
                assert(main.rgb[1]==1 and rim.rgb[1]==.4 and arrow.rgb[1]==.4)
                assert(rim.drawLayer=="OVERLAY" and rim:GetAlpha()==.6 and applied==4)
                local edges,pics=0,0
                for i=1,P.nt do
                    local t=P.textures[i]
                    if t.path and string.find(t.path,"bagslots2x.blp",1,true) then
                        edges=edges+1
                        assert(t.uv[1]==295/512 and t.rgb[1]==.4 and t:GetAlpha()==.6)
                        assert((t.drawLayer=="BACKGROUND" and t.uv[3]==64/128) or
                               (t.drawLayer=="OVERLAY" and t.uv[3]==1/128))
                    elseif t.path and string.find(t.path,"INV_Misc_Bag_10",1,true) then
                        pics=pics+1
                        assert(t.rgb[1]==1 and t.uv[1]==0 and t.uv[2]==1 and t:GetAlpha()==.6)
                    end
                end
                assert(edges==8 and pics==4)
                b.toggleBags=false
                P:Select("Bags",1)
                assert(not findTexture("bagslots2x.blp") and findTexture("expand.tga").uv[1]==1)
                b.showBags=false
                P:Select("Bags",1)
                assert(not findTexture("bagslotCutout.blp") and not findTexture("expand.tga"))
                SetPortraitToTexture=mask
                DFUI.tempDB.Bags=old
                P:Select("Bags",1)
                log("PASS bag preview: round icons, separate tinted rims, alpha, collapse and hide")
            end
            local icon=assert(findTexture("INV_Jewelry_Ring_15"))
            assert(icon.uv[1]==4/64 and icon.uv[2]==60/64 and math.abs(icon.previewW-35*34/37)<.001)
            rim("epic",34) rim("green",34) rim("neutral",34)
            assert(findTexture("AvailableQuestIcon") and findTexture("empty.tga") and findTexture("glow-").blend=="ADD")
            db.Items.enabled=false
            db.Bags.markNew=false
            P:Select("Bags",1)
            rim("neutral",34)
            assert(not findTexture("slot_epic") and not findTexture("glow-"))
            db.Items.enabled=true
            db.Bags.markNew=fresh
            P:Select("Bags",2)
            checkSlots(26)
            assert(findTexture("bank-empty.tga") and not findTexture("AvailableQuestIcon"))
            local loot=db.Loot
            local border,glow,threshold=loot.quality_border,loot.quality_glow,loot.glow_threshold
            loot.quality_border,loot.quality_glow,loot.glow_threshold=true,true,3
            P:Select("Loot",1)
            rim("blue",40)
            assert(backgrounds()==2 and findTexture("INV_Jewelry_Ring_15").previewW==36)
            loot.quality_border=false
            P:Select("Loot",1)
            rim("neutral",40)
            assert(not findTexture("slot_epic") and backgrounds()==2)
            P:Select("Loot",2)
            local ring=assert(findTexture("roll-rings-512.tga"))
            assert(ring.previewW==42 and ring.uv[1]==121/512 and ring.uv[3]==1/64)
            assert(backgrounds()==0 and findTexture("INV_Jewelry_Ring_15").previewW==34)
            local count=0
            for j=1,P.nt do
                local t=P.textures[j]
                assert(t.blend=="BLEND","bag glow leaked into roll preview")
                if t.path==DFUI.LootRoll.art.buttons then
                    count=count+1
                    assert(t.previewW==32 and t.previewH==32 and t.uv[2]-t.uv[1]==32/512)
                end
            end
            assert(count==6 and findTexture("roll-bar.tga").previewH==8)
            loot.quality_border,loot.quality_glow,loot.glow_threshold=border,glow,threshold
            P:Select("Bags",1)
            log("PASS: item preview crop, glow, empty bags, quality toggles and independent roll state")
        end
        local nt=P.nt
        P.bagFilter:SetText("药水") fire(P.bagFilter,"OnTextChanged")
        assert(P.nt>nt and P.bagFilter.clearButton:IsShown() and not P.bagFilter.hint:IsShown())
        fire(P.bagFilter.clearButton,"OnClick") fire(P.bagFilter,"OnTextChanged")
        assert(P.bagFilter:GetText()=="" and P.bagFilter.hint:IsShown() and P.nt==nt)
        P.bagFilter:SetText("药水") fire(P.bagFilter,"OnTextChanged")
        fire(P.bagFilter,"OnEscapePressed")
        assert(P.bagFilter:GetText()=="")
        S:OnEdit("Bags","mergeBank")
        assert(P.mode==2)
        choose("Map.mapSquare")
        assert(not P.bagFilter:IsShown() and P.mapButtons[1]:IsShown())
        fire(P.toggle,"OnClick")
        assert(base.titleFrame.w==920 and S.topicPage.child.w==633)
        choose("WorldMap.reveal")
        assert(not P.toggle:IsShown() and base.titleFrame.w==1150)
        assert(S.topicPage.child.w==800 and S.entries["WorldMap.reveal"].widget.parent.w==800,
            "leaving a folded preview kept the narrow settings column")
        choose("Map.mapSquare")
        assert(not P.shown and base.titleFrame.w==920 and S.topicPage.child.w==633)
        fire(P.toggle,"OnClick")
        assert(P.pageSide and base.titleFrame.w==1150 and S.topicPage.child.w==500)
        do
            local m=db.Map
            m.showTopPanel,m.mapShadow=true,true
            m.headerBelow,m.trackWaypoint=false,true
            for _,square in ipairs({false,true}) do
                m.mapSquare=square
                for mode=1,2 do
                    P:Select("Map",mode)
                    local n=0
                    for j=1,P.nt do
                        local t=P.textures[j]
                        if string.find(t.path,"Textures\\Minimap\\",1,true) then
                            assert(t.drawLayer=="BACKGROUND")
                            n=n+1
                        end
                    end
                    assert((square and n==1 or not square and n>1) and not findTexture("WorldMap"))
                    local caps=0
                    for j=1,P.nt do
                        local t=P.textures[j]
                        if t.path and string.find(t.path,"circleraid",1,true) then
                            assert(t.drawLayer=="BACKGROUND")
                            caps=caps+1
                        end
                    end
                    assert(caps==4)
                    local top=findTexture("uiminimap_toppanel")
                    assert(top.drawLayer=="BACKGROUND" and findTexture("navigation.tga"))
                    local topY=top.y
                    m.headerBelow,m.trackWaypoint=true,false
                    P:Select("Map",mode)
                    assert(findTexture("uiminimap_toppanel").y<topY,topY.." -> "..findTexture("uiminimap_toppanel").y)
                    assert(not findTexture("navigation.tga"))
                    checkBounds("lower minimap header")
                    m.headerBelow,m.trackWaypoint=false,true
                    P:Select("Map",mode)
                    assert(findTexture(square and "map_dragonflight_square_shadow" or "uiminimapshadow").drawLayer=="BORDER")
                    assert(findTexture(square and "map_dragonflight_square2" or "uiminimapborder").drawLayer=="ARTWORK")
                    assert(findTexture("MinimapArrow.blp").drawLayer=="OVERLAY")
                    local zoom=findTexture("ZoomIn32.tga")
                    assert(zoom.drawLayer=="OVERLAY" and P.mapButtons[1].allPointsTarget==zoom)
                    checkBounds("minimap terrain")
                end
            end
        end
        fire(P.mapButtons[1],"OnClick")
        assert(P.mapZoom==1)
        assert(findTexture("Textures\\Minimap\\").uv[1]>0)
        db.Map.showZoom=false
        S:OnEdit("Map","showZoom")
        assert(P.mapZoom==0 and not P.mapButtons[1]:IsShown() and findTexture("Textures\\Minimap\\").uv[1]==0)
        db.Map.showZoom=true
        db.Map.mapSize,db.Map.topPanelWidth,db.Map.zoomY=350,600,-100
        S:OnEdit("Map","mapSize")
        assert(P.factor<1)
        checkBounds("large minimap")
        choose("Xprep.showRepOnGain")
        assert(P.mode==4 and P.mapZoom==0 and not P.mapButtons[1]:IsShown())
        assert(not S.entries["Xprep.showXpOnGain"])
        S:OnEdit("Xprep","hoverXP")
        assert(P.mode==2)
        local d=db.Xprep
        d.showXpBar,d.showXpText,d.showRepText=true,true,true
        local function checkBars(xp)
            local count=0
            for j=1,P.nt do
                local t=P.textures[j]
                if t.path==DFUI.XprepArt.edge then
                    count=count+1
                    local w,h=DFUI.XprepArt.Layout(d.repBarWidth,d.repBarHeight)
                    assert(t.w==w and t.h==h and t.drawLayer=="OVERLAY")
                    assert(t.uv[1]==(math.mod(count,2)==0 and 509/512 or 0))
                end
            end
            assert(count==2 and findTexture(DFUI.XprepArt.fill))
            local s=P.xpSample
            assert(s.bar:IsShown()==xp and not s.driver and not s.turnin)
            if xp then
                assert(s.edge.path==s.atlas[17117][1] and s.edge.w==s.width*571/563)
                assert(s.rested.x==s.fill.w and s.rested.w==s.width*11200/56000)
                assert(s.gain:IsShown()==(P.mode==3))
                assert(s.bar.relative==P.textures[s.slot])
            end
        end
        for _,hover in ipairs({true,false}) do
            for _,timed in ipairs({true,false}) do
                d.hoverXP,d.hoverRep=hover,hover
                d.showRepOnGain=timed
                local always=not hover and not timed
                for i=1,4 do
                    chooseMode(i)
                    checkBars(true)
                    local xp=P.xpSample.caption
                    local rep=hasText(i==4 and "4820 / 12000" or "4320 / 12000")
                    assert(xp:IsShown()==(not hover or i==2),"experience conditions")
                    if xp:IsShown() then assert(xp.progress:GetText()==(i==3 and "70.0%" or "65.7%")) end
                    assert((rep~=nil)==(always or (i==2 and hover) or (i==4 and timed)),"reputation conditions")
                end
            end
        end
        chooseMode(5)
        checkBars(false)
        assert(hasText("已满级") and not hasText("36800 / 56000") and not hasText("休息奖励 11200"))
        d.hoverXP=true
        chooseMode(3)
        assert(hasText("休息奖励 11200") and hasText("距下一级 16800"))
        do
            local s=P.xpSample
            assert(s.gain:IsShown() and s.shade:IsShown() and not s.caption:IsShown())
            assert(s.gain.blend=="ADD" and not DFUI.activeScripts.XpGainSegmentScript)
            local old=GetTime
            local time=s.gainStart
            GetTime=function() return time end
            local x=s.gain.x
            time=time+.12 fire(P.canvas,"OnUpdate")
            assert(s.gain.x>x and not s.caption:IsShown())
            time=time+1 fire(P.canvas,"OnUpdate")
            assert(not s.gain:IsShown() and not s.shade:IsShown() and not P.canvas:GetScript("OnUpdate"))
            GetTime=old
            P:Select("Xprep",3)
            assert(s.gain:IsShown() and s==P.xpSample)
        end
        choose("Chat.chatTimestamps")
        assert(not P.xpSample.bar:IsShown() and not P.xpSample.gainStart)
        db.Chat.richLinks,db.Chat.chatURLDetect=true,true
        db.Chat.chatTimestamps=true
        db.Chat.timestampFormat="时分秒"
        db.Chat.showButtons,db.Chat.blizzardButtons=true,false
        S:OnEdit("Chat","timestampFormat")
        chooseMode(1)
        do
            local function line(part)
                for i=1,P.nf do
                    local f=P.texts[i]
                    if f:IsShown() and string.find(f:GetText(),part,1,true) then return f end
                end
                error("missing chat text "..part)
            end
            line("20:36:12")
            assert(line(DFUI.L("路线发在这里")).y==line("example.org").y and line(DFUI.L("这件装备有人要吗")).y==line(P:SampleText("[紫晶戒指]")).y)
            assert(findTexture("chat_menu.tga") and findTexture("dock.tga") and findTexture("minimal-sb-arrow-up.tga"))
            local color,dark=db.Chat.chatColor,db.Chat.chatDarkMode
            db.Chat.chatColor,db.Chat.chatDarkMode={.8,.5,.3},.5
            S:OnEdit("Chat","chatColor")
            local sound
            for j=1,P.nt do
                local t=P.textures[j]
                if t.path and string.find(t.path,"dock.tga",1,true) and t.uv[1]==174/256 then sound=t end
            end
            assert(sound and sound.rgb[1]==.4 and sound.rgb[2]==.25 and sound.rgb[3]==.15)
            db.Chat.chatColor,db.Chat.chatDarkMode=color,dark
            assert(not findTexture("UI-GroupLoot-Dice-Up"),"unexpected roll button in chat preview")
            db.Chat.dockStyle=false
            S:OnEdit("Chat","dockStyle")
            assert(findTexture("chat_up.tga") and findTexture("chat_down_full.tga"))
            db.Chat.dockStyle=true
            S:OnEdit("Chat","dockStyle")
            local input
            for i=1,P.nt do
                local t=P.textures[i]
                if t.previewW>=306 and t.previewH>=27 then
                    assert(t.rgb[1]<.1 and t.rgb[2]<.1,"solid chat border obscures text")
                    if t.previewH==27 then input=t end
                end
            end
            assert(input and input.drawLayer=="BORDER")
            -- Force a wrap at the message boundary, including the space for
            -- the inline link. The default test font reports zero width.
            local measure=DFUI.MeasureWidth
            DFUI.MeasureWidth=function(value)
                if string.find(value,"20:34",1,true) and string.find(value,DFUI.L("路线发在这里"),1,true) then return 230 end
                return 68
            end
            db.Chat.blizzardButtons=true
            S:OnEdit("Chat","blizzardButtons")
            DFUI.MeasureWidth=measure
            local body,url=line(DFUI.L("路线发在这里")),line("example.org")
            assert(line("20:34").y>body.y and url.y==body.y and url.x>=body.x+68)
            assert(P.hits[4].allPointsTarget==url and url.w>=68)
            assert(findTexture("UI-ChatIcon-ScrollUp-Up") and not findTexture("chat_up.tga"))
            checkBounds("chat")
            log("PASS: preview surfaces, bag slots and search, minimap layers and zoom, inline chat links and button art")
        end
        click(2)
        assert(P.mode==2)
        click(4)
        assert(hasText("网址示例    https://example.org"))
        click(5)
        assert(hasText("紫晶戒指    智力 +12    耐力 +8"))
        db.Chat.centerInput=true
        S:OnEdit("Chat","centerInput")
        assert(P.texts[P.nf].justification=="CENTER")
        choose("Micro.microSpacing")
        local oldClass=UnitClass
        UnitClass=function() return "Hunter","HUNTER" end
        local x=P.textures[1].x
        db.Micro.microSpacing=15
        S:OnEdit("Micro","microSpacing")
        assert(P.textures[1].x~=x)
        db.Micro.microScale=1.5
        S:OnEdit("Micro","microScale")
        local first=P.textures[1]
        assert(first.previewW==30 and first.previewH==45)
        assert(string.find(first.path,"player-classes.tga",1,true))
        assert(first.uv[1]==226/512 and first.uv[2]==277/512)
        local oldColor=db.Micro.switchColor
        db.Micro.switchColor=false
        P:Select("Micro",2)
        assert(P.textures[1].uv[3]==245/512)
        local quest=P.textures[4]
        assert(string.find(quest.path,"uimicromenu2x.tga",1,true))
        assert(quest.uv[1]==41/256 and quest.uv[2]==79/256 and quest.uv[3]==433/512 and quest.uv[4]==485/512)
        db.Micro.switchColor=true
        P:Select("Micro",2)
        assert(P.textures[1].uv[3]==5/512)
        quest=P.textures[4]
        assert(string.find(quest.path,"quest-highlight.tga",1,true))
        assert(quest.uv[1]==37/128 and quest.uv[2]==88/128 and quest.uv[3]==29/128 and quest.uv[4]==99/128)
        do
            local p,l,e,s,level=ShowTWBGQueueMenu,LFT_Toggle,EBCMinimapDropdown,ShowEBCMinimapDropdown,UnitLevel
            UnitLevel=function() return 9 end
            db.Micro.switchColor=false
            for mask=0,7 do
                ShowTWBGQueueMenu=math.mod(mask,2)==1 and noop or nil
                LFT_Toggle=math.mod(math.floor(mask/2),2)==1 and noop or nil
                EBCMinimapDropdown={}
                ShowEBCMinimapDropdown=mask>=4 and noop or nil
                P:Select("Micro",1)
                local count=8+(ShowTWBGQueueMenu and 1 or 0)+(LFT_Toggle and 1 or 0)+(ShowEBCMinimapDropdown and 1 or 0)
                assert(P.nt==count and string.find(P.textures[3].path,"talents-disabled.tga",1,true))
                assert(P.textures[count].uv[1]==201/256)
                assert(math.abs(P.textures[1].previewX+P.textures[count].previewX+30)<.001)
            end
            UnitLevel=function() return 10 end
            P:Select("Micro",1)
            assert(P.textures[3].uv[1]==161/256)
            ShowTWBGQueueMenu,LFT_Toggle,EBCMinimapDropdown,ShowEBCMinimapDropdown,UnitLevel=p,l,e,s,level
            log("PASS micro preview: eight optional button combinations, centering and level threshold")
        end
        db.Micro.switchColor=oldColor
        P:Select("Micro",1)
        UnitClass=oldClass
        checkBounds("large micro menu")
        choose("Loot.roll_rarity_timer")
        assert(P.mode==2)
        fire(S.topicPage.toggle,"OnClick")
        fire(P.toggle,"OnClick")
        fire(P.toggle,"OnClick")
        assert(S.topicPage.current=="全部" and P.pageKind=="Loot" and P.mode==2)
        fire(P.toggle,"OnClick")
        assert(not P.shown)
        S:Jump(S.entries["Tooltip.showDistance"])
        assert(P.pageKind=="Tooltip" and P.mode~=3)
        S:OnEdit("Loot","roll_rarity_timer")
        assert(not P.shown,"loot fold choice lost")
        fire(P.toggle,"OnClick")
        assert(P.pageKind=="Loot" and P.mode==2)
        fire(S.topicPage.toggle,"OnClick")
        choose("ItemCompare.enableItemCompare")
        assert(P.kind=="Tooltip" and P.mode==3)
        db.Tooltip.toolTipX,db.Tooltip.toolTipY=-400,200
        S:OnEdit("Tooltip","toolTipX")
        checkBounds("tooltip offsets")
        choose("Assist.safeHealth")
        assert(P.mode==3)
        db.Assist.safeHealth=true
        S:OnEdit("Assist","safeHealth")
        assert(string.find(P.caption:GetText(),DFUI.L("血量报警"),1,true))
        local slider=P.alertSlider
        assert(slider:IsShown() and hasText("生命垂危"))
        slider:SetValue(26)
        assert(hasText("生命值过低"))
        slider:SetValue(41)
        assert(hasText("状态正常"))
        slider:SetValue(25)
        assert(hasText("生命垂危"))
        db.Assist.safeBreath=true
        choose("Assist.safeBreath")
        assert(P.mode==4 and slider==P.alertSlider)
        slider:SetValue(50)
        assert(hasText("状态正常"))
        slider:SetValue(32)
        assert(hasText("呼吸报警"))
        choose("Assist.safeElite")
        assert(P.mode==5 and not slider:IsShown())
        choose("Assist.safeZone")
        assert(P.mode==6 and not slider:IsShown())
        choose("Assist.autoSell")
        assert(not P.shown and not P.pageKind and not P.toggle:IsShown())
        fire(P.toggle,"OnClick")
        assert(not P.shown and base.selectedTab==17)
        choose("Assist.uiTargetArrow")
        assert(P.shown and P.kind=="Assist" and base.selectedTab==17)
        base.mainFrame:Hide()
        assert(not P.shown and not P.pageKind)
        base.mainFrame:Show()
        base:SelectTab(17)
        assert(P.shown and P.kind=="Assist")
        base:SelectTab(5)
        assert(P.docked and P.kind=="Raid" and P.pageDock:IsShown())
        base:SelectTab(1)
        assert(not P.shown)
        DFUI.tempDB=original
        assert(writes==count and DFUI.gui.Workspace.SameSnapshot(before,DFUI:ProfileSnapshot()))
        log("PASS: ten page previews, category-specific modes, search, local zoom, topic/raid transitions, fold, bounds, pooling and isolation")
    end
    pageTests()
    local function unifiedTests()
        local panel,dock=P.panel,P.pageDock
        local before,count=DFUI.Tweaks.Clone(DFUI.tempDB),writes
        local cases={
            {5,"Raid",3},{7,"Bars",9,true},{8,"Bags",2},
            {9,"Cast",4,true,"Cast.barWidth"},{9,"Plate",8,false,"Nameplates.renderMode"},
            {10,"Chat",3},{11,"Tooltip",2,false,"Tooltip.toolTipMouse"},
            {11,"Loot",2,false,"Loot.scale"},{12,"Micro",2,true},{13,"Map",2,false,"Map.mapSize"},
            {14,"Unit",12},{15,"Xprep",5,false},{17,"Assist",6,false,"Assist.uiTargetArrow"}
        }
        for _,spec in ipairs(cases) do
            local tab,kind,n,wide,id=unpack(spec)
            base:SelectTab(tab)
            if id then S:Jump(S.entries[id]) end
            assert(P.panel==panel and P.pageDock==dock and P.shown and P.pageKind==kind,kind)
            assert(P.toggle:IsShown() and P.toggle.text:GetText()==DFUI.L("收起预览") and P.pageSide==not wide,kind)
            assert(P.resize:IsShown() and P.resize.text:GetText()==DFUI.L(kind=="Raid" and P.mode==3 and "只看小队" or "放大"))
            assert((P.previous:IsShown() and true or false)==(n>3))
            for i=1,n do
                chooseMode(i)
                checkBounds(kind..i)
                local scale=P.factor
                fire(P.resize,"OnClick")
                assert(P.large and not P.pageSide and P.resize.text:GetText()==DFUI.L("还原") and P.mode==i,kind)
                assert(panel:GetWidth()==840 and base.scrollFrame.x==-54 and base.scrollFrame:GetHeight()>=100)
                assert(P.factor>scale or P.nt==0,kind..i.." did not enlarge "..scale.." -> "..P.factor)
                checkBounds(kind..i.." enlarged")
                if i<n then fire(P.resize,"OnClick") end
            end
            base:SelectTab(16)
            assert(not P.toggle:IsShown() and not P.shown and not P.canvas:GetScript("OnUpdate"))
            P:Toggle()
            assert(base.selectedTab==16 and not P.shown)
            base:SelectTab(tab)
            assert(P.kind==kind and P.shown and P.large and P.mode==n,kind.." lost zoom or scene")
            fire(P.toggle,"OnClick")
            assert(not P.shown and P.toggle.text:GetText()==DFUI.L("展开预览") and base.scrollFrame:GetHeight()==530)
            base:SelectTab(1)
            base:SelectTab(tab)
            assert(not P.shown and P.toggle:IsShown(),kind)
            fire(P.toggle,"OnClick")
            assert(P.kind==kind and P.large and P.mode==n and P.shown,kind)
            fire(P.resize,"OnClick")
            assert(not P.large and P.pageSide==not wide and P.mode==n,kind)
        end
        -- Switching owners inside one tab must not copy zoom, fold or sample state.
        openSample("Cast")
        chooseMode(2)
        fire(P.resize,"OnClick")
        fire(P.toggle,"OnClick")
        fire(S.topicPage.buttons["姓名板"],"OnClick")
        assert(P.shown and P.kind=="Plate" and P.pageSide and not P.large)
        chooseMode(3)
        fire(S.topicPage.toggle,"OnClick")
        S:OnEdit("Cast","barWidth")
        assert(not P.shown and P.toggle.text:GetText()==DFUI.L("展开预览"))
        fire(P.toggle,"OnClick")
        assert(P.kind=="Cast" and P.large and P.mode==2)
        fire(P.resize,"OnClick")
        S:Jump(S.entries["Nameplates.renderMode"])
        assert(P.kind=="Plate" and P.mode==3 and P.pageSide)
        fire(S.topicPage.buttons["施法条"],"OnClick")
        assert(P.kind=="Cast" and P.mode==2 and not P.large)
        -- Folded search and edits must use the same player/target rules as a visible sample.
        for _,mode in ipairs({2,3,4}) do
            chooseMode(mode)
            fire(P.toggle,"OnClick")
            S:Jump(S.entries["Cast.barWidth"])
            assert(not P.shown)
            fire(P.toggle,"OnClick")
            assert(P.kind=="Cast" and P.mode==(mode==4 and 1 or mode),"wrong cast sample after folded search")
        end
        fire(P.toggle,"OnClick")
        S:OnEdit("TargetCast","showBar")
        S:OnEdit("Cast","barWidth")
        fire(P.toggle,"OnClick")
        assert(P.mode==1,"folded edits used stale target cast")
        -- In the shortest settings viewport, a found control must remain editable.
        local target=S.entries["Raid.rangeAlpha"]
        S:Jump(target)
        fire(P.resize,"OnClick")
        S:Jump(target)
        local function visible()
            local y=target.top-base.scrollFrame:GetVerticalScroll()
            assert(P.large and P.shown and y>=0 and y+30<=base.scrollFrame:GetHeight(),target.id)
        end
        visible()
        P:Toggle() P:Toggle()
        visible()
        fire(P.resize,"OnClick")
        fire(dock.buttons[3],"OnClick")
        for _,tab in ipairs({1,2,3,4,6,16}) do
            base:SelectTab(tab)
            assert(not P.toggle:IsShown() and not P.shown and base.scrollFrame.x==-54)
        end
        assert(writes==count and DFUI.gui.Workspace.SameSnapshot(before,DFUI.tempDB))
        log("PASS: unified dock, 13 independent previews, category-specific zoom, per-scene memory and hidden controls")
    end
    unifiedTests()
    local function detailTests()
        local original,count=DFUI.tempDB,writes
        local db=DFUI.Tweaks.Clone(original)
        DFUI.tempDB=db
        db.ItemCompare.enabled,db.ItemCompare.enableItemCompare,db.ItemCompare.showDelta=true,true,true
        db.Character.enabled,db.Character.showItemLevel,db.Character.showItemRarity=true,true,true
        db.Raid.width,db.Raid.height,db.Raid.rows,db.Raid.scale,db.Raid.compact=64,32,10,1,false
        db.Raid.deficit=0
        db.Bars.hotkeyX,db.Bars.hotkeyY=0,-2
        local function jump(id) S:Jump(assert(S.entries[id],id)) end
        local function press(b) assert(b:IsShown()) fire(b,"OnClick") end
        local function selectTopic(topic)
            local page=S.topicPage
            local delta=0
            for i,v in ipairs(page.names) do
                if v==topic then delta=delta+i end
                if v==page.current then delta=delta-i end
            end
            page.picker:StepChoice(delta)
            assert(page.current==topic,topic)
        end
        jump("Tooltip.showDistance")
        if S.topicPage.current=="全部" then press(S.topicPage.toggle) jump("Tooltip.showDistance") end
        chooseMode(2)
        selectTopic("装备与对比")
        assert(P.mode==3 and P.pageSide and hasText("紫晶戒指") and hasText("星辉指环") and hasText("月影指环"))
        assert(hasText("+4 智力") and hasText("-2 智力") and hasText("+3 耐力") and hasText("+2 耐力"))
        assert(hasText("紫晶戒指").y>hasText("月影指环").y)
        assert(findTexture("Ring_15") and findTexture("Ring_20") and findTexture("Ring_36"))
        checkBounds("ring cards")
        press(P.resize)
        assert(P.large and hasText("紫晶戒指").y==hasText("月影指环").y)
        checkBounds("expanded rings")
        press(P.resize)
        press(P.pageDock.buttons[2])
        assert(P.mode==4 and hasText("装等 66") and hasText("肩部") and findTexture("slot_epic"))
        assert(P.hitCount==23 and P.gearModel:IsShown())
        press(P.hits[4+17])
        assert(hasText("主手") and hasText("附魔  +30 法术强度"))
        checkBounds("character slots")
        press(P.resize)
        assert(P.large and P.factor>1 and hasText("主手"))
        checkBounds("expanded slots")
        press(P.resize)
        db.Character.showItemRarity=false
        S:OnEdit("Character","showItemRarity")
        assert(not findTexture("slot_epic") and findTexture("slot_neutral"))
        db.Character.showItemLevel=false
        S:OnEdit("Character","showItemLevel")
        assert(not hasText("装等 66") and hasText("已装备") and not hasText("装备评分 386"))
        db.ItemCompare.showDelta=false
        S:OnEdit("ItemCompare","showDelta")
        assert(P.mode==3 and not P.gearModel:IsShown() and hasText("月影指环") and not hasText("-2 智力"))
        db.ItemCompare.enableItemCompare=false
        S:OnEdit("ItemCompare","enableItemCompare")
        assert(not hasText("星辉指环") and string.find(P.caption:GetText(),DFUI.L("已关闭")))
        selectTopic("鼠标提示")
        assert(P.mode==2 and hasText("敌对生物"))
        press(P.toggle)
        jump("Character.showItemLevel")
        assert(not P.shown)
        press(P.toggle)
        assert(P.mode==4 and hasText("主手"))
        press(P.toggle)
        jump("ItemCompare.showDelta")
        press(P.toggle)
        assert(P.mode==3)
        for mode=4,5 do
            local key=P.bars[mode]
            db.Bars[key.."Grid"],db.Bars[key.."Spacing"],db.Bars[key.."Scale"]=6,6,.8
            jump("Bars."..key.."Grid")
            assert(P.pageSide and P.mode==mode and P.hitCount==15 and base.scrollFrame.x==-414)
            local function slot(i) return P.hits[i].allPointsTarget end
            assert(slot(1).y>slot(12).y and slot(1).w*P.factor>24 and slot(14).w*P.factor>40)
            press(P.hits[1])
            assert(P.focusButton==1 and P.hits[13].index==1 and hasText("寒冰箭"))
            assert(P.hits[12].hint=="点击按钮切换特写")
            fire(P.hits[12],"OnEnter") assert(GameTooltip:IsOwned(P.hits[12]))
            fire(P.hits[12],"OnLeave") assert(not GameTooltip:IsOwned(P.hits[12]))
            press(P.hits[12])
            assert(P.focusButton==12 and P.hits[15].index==12 and hasText("净化术"))
            press(P.hits[14])
            assert(P.focusButton==11 and hasText("献祭"))
            for grid=1,6 do
                db.Bars[key.."Grid"]=grid
                S:OnEdit("Bars",key.."Grid")
                local cols=DFUI.BarLayouts[grid].cols
                if cols>1 then assert(slot(1).x>slot(2).x) end
                if cols<12 then assert(slot(1).y>slot(1+cols).y) end
                checkBounds("side grid "..grid)
            end
            db.RangeIndicator.enabled,db.RangeIndicator.indicatorSimple,db.RangeIndicator.indicatorFade=true,false,true
            db.RangeIndicator.indicatorAlpha,db.Bars[key.."Alpha"]=.5,.6
            press(P.hits[3])
            S:OnEdit("RangeIndicator","indicatorFade")
            assert(P.mode==mode and P.canvas:GetScript("OnUpdate"))
            arg1=.1 fire(P.canvas,"OnUpdate")
            local indicators=0
            for i=1,P.nt do
                local t=P.textures[i]
                if string.find(t.path or "","indicator_.tga",1,true) then
                    assert(math.abs(t:GetAlpha()-.15)<.001)
                    indicators=indicators+1
                end
            end
            assert(indicators==2)
            db.RangeIndicator.indicatorSimple=true
            S:OnEdit("RangeIndicator","indicatorSimple")
            assert(math.abs(hasText("●"):GetAlpha()-.3)<.001)
            db.RangeIndicator.indicatorSimple=false
            S:OnEdit("RangeIndicator","indicatorSimple")
            press(P.hits[6])
            local w=slot(14).w*P.factor
            press(P.resize)
            assert(not P.pageSide and P.hitCount==13 and P.focusButton==6 and slot(13).w*P.factor>w*1.8)
            checkBounds("side close-up")
            press(P.resize)
            press(P.toggle)
            assert(P.hitCount==0 and not P.hits[14]:IsShown())
            press(P.toggle)
            assert(P.mode==mode and P.pageSide and P.focusButton==6)
        end
        jump("Bars.mainBarGrid")
        assert(not P.pageSide and P.hitCount==0 and not P.hits[1]:IsShown())
        base:SelectTab(5)
        press(P.pageDock.buttons[3])
        local dock=P.raidDock
        local flow=db.Raid.flow
        for _,v in ipairs(DFUI.Tweaks.raidFlows) do
            db.Raid.flow=v
            S:OnEdit("Raid","flow")
            for i=1,40 do
                assert(P.hits[i].index==math.ceil(i/5) and P.hits[i].allPointsTarget:IsShown())
            end
            checkBounds(v)
        end
        db.Raid.flow=flow
        do
            local order,merge=db.Raid.sortBy,db.Raid.combineGroups
            local grouped=db.Raid.groupSortBy
            db.Raid.combineGroups=false
            for _,v in ipairs(DFUI.Tweaks.raidGroupSorts) do
                db.Raid.groupSortBy=v
                S:OnEdit("Raid","groupSortBy")
                assert(P.hitCount==40 and db.Raid.sortBy==order)
                for i=1,40 do assert(P.hits[i].index==math.ceil(i/5)) end
                checkBounds("grouped "..v)
            end
            db.Raid.groupSortBy=grouped
            db.Raid.combineGroups=true
            for _,v in ipairs(DFUI.Tweaks.raidSorts) do
                db.Raid.sortBy=v
                S:OnEdit("Raid","sortBy")
                assert(P.hitCount==40)
                local totals={}
                for i=1,40 do
                    local g=P.hits[i].index
                    totals[g]=(totals[g] or 0)+1
                end
                for g=1,8 do assert(totals[g]==5) end
                if v=="职责" then assert(P.hits[1].index~=P.hits[2].index) end
                checkBounds("combined "..v)
            end
            db.Raid.sortBy,db.Raid.combineGroups=order,merge
        end
        S:OnEdit("Raid","flow")
        local snapshot=DFUI.Tweaks.Clone(db)
        for group=1,8 do
            assert(P.hitCount==40 and P.hits[group*5].index==group)
            press(P.hits[group*5])
            assert(P.focusGroup==group and hasText("第 "..group.." 小队"))
            checkBounds("focus group "..group)
        end
        press(dock.next)
        assert(P.focusGroup==1)
        press(dock.prev)
        assert(P.focusGroup==8)
        press(P.hits[6])
        local size=hasText("第 2 小队").fontSize*P.factor
        press(P.resize)
        assert(P.large and P.hitCount==0 and not P.hits[1]:IsShown())
        assert(hasText("第 2 小队").fontSize*P.factor>size*1.1 and hasText("成员6") and not hasText("成员1"))
        checkBounds("isolated squad")
        press(dock.next)
        assert(P.focusGroup==3 and hasText("离线"))
        dock.combat:SetChecked(false)
        press(dock.combat)
        assert(not hasText("离线") and hasText("100%"))
        dock.combat:SetChecked(true)
        press(dock.combat)
        press(P.resize)
        assert(P.focusGroup==3 and P.hitCount==40)
        press(P.pageDock.buttons[2])
        assert(P.hitCount==0 and not dock.next:IsShown() and not dock.group:IsShown())
        press(P.pageDock.buttons[3])
        assert(dock.next:IsShown() and P.focusGroup==3)
        assert(DFUI.gui.Workspace.SameSnapshot(snapshot,db) and count==writes)
        DFUI.tempDB=original
        log("PASS: preview topic routing, gear, both side bars, 6 grids, 8 groups, focus, fold and safe clicks")
    end
    detailTests()
    local function visit()
        for kind,n in pairs(samples) do
            openSample(kind)
            if n>3 then chooseMode(1) end
            for mode=1,n do
                if n<=3 then chooseMode(mode) end
                assert(P.mode==mode and P.nt>0 and P.factor>0,kind..mode)
                if (kind=="Cast" and mode~=3) or (kind=="Unit" and (mode==9 or mode==10)) then
                    assert(P.canvas:GetScript("OnUpdate"))
                    arg1=.1 fire(P.canvas,"OnUpdate")
                else assert(not P.canvas:GetScript("OnUpdate"),kind) end
                checkBounds(kind..mode)
                if n>3 then fire(P.object,"OnClick") end
            end
            assert(P.mode==(n<=3 and n or 1),"mode count: "..kind)
        end
    end
    base.mainFrame:Show()
    base:SelectTab(5)
    local saved=DFUI.SetTempDBNoCallback
    DFUI.SetTempDBNoCallback=function() error("preview wrote profile data") end
    assert(P.kind=="Raid" and P.docked and P.raidDock:IsShown())
    base:SelectTab(14)
    if not P.shown then fire(P.toggle,"OnClick") end
    visit()
    sparks()
    geometry()
    sweep()
    local n=table.getn(frames)
    visit()
    assert(table.getn(frames)==n,"second visit allocated regions")
    S:Open("Auras.targetAuraSize")
    S:Jump(S.rows[1].entry)
    assert(P.kind=="Unit" and P.mode==2)
    P.pickers.Unit:StepChoice(1)
    assert(P.mode==3 and S.topicPage.current=="宠物光环")
    P.pickers.Unit:StepChoice(-1)
    assert(P.mode==2 and S.topicPage.current=="目标光环")
    local bottom=S.rows[1].entry
    for _,entry in pairs(S.entries) do
        if entry.tab==14 and entry.widget and entry.top>bottom.top then bottom=entry end
    end
    P:Close()
    S:Jump(bottom)
    if P.shown then P:Toggle() end
    P:Toggle()
    assert(P.shown and bottom.top-base.currentScroll<base.scrollFrame:GetHeight(),"preview hid search target")
    base:SelectTab(10)
    assert(P.shown and P.kind=="Chat" and P.pageSide and not P.canvas:GetScript("OnUpdate"))
    base:SelectTab(9)
    if S.topicPage and S.topicPage.current=="姓名板" then
        assert(P.kind=="Plate" and P.shown)
        S:Jump(S.entries["Cast.barWidth"])
    end
    assert(P.kind=="Cast" and P.shown and not S.plateButton:IsShown())
    fire(S.topicPage.buttons["姓名板"],"OnClick")
    assert(S.plateButton:IsShown() and S.topicPage.current=="姓名板")
    fire(S.topicPage.buttons["施法条"],"OnClick")
    assert(P.kind=="Cast" and S.topicPage.current=="施法条")
    DFUI.SetTempDBNoCallback=saved
    controls["Cast.barWidth"]:SetValue(333)
    assert(string.find(P.caption:GetText(),"333",1,true))
    base.mainFrame:Hide()
    assert(not P.shown and not P.pageKind and not P.canvas:GetScript("OnUpdate"))
    base.mainFrame:Show()
    base:SelectTab(7)
    assert(P.shown and P.kind=="Bars")
    for i=1,6 do
        S:Write("Bars","mainBarGrid",i)
        assert(P.kind=="Bars" and P.mode==1)
        assert(string.find(P.caption:GetText(),DFUI.BarLayouts[i].cols.." "..DFUI.L("列"),1,true))
    end
    S:Write("Bars","multiBarOneSpacing",17)
    local show=DFUI.tempDB.Bars.multiBarTwoShow
    fire(P.copy,"OnClick")
    fire(P.object,"OnClick")
    assert(P.source==2 and P.mode==3)
    P:Copy()
    assert(DFUI.tempDB.Bars.multiBarTwoSpacing==17 and DFUI.tempDB.Bars.multiBarTwoShow==show)
    base:SelectTab(14)
    S:Write("Auras","playerAuraSize",29)
    local x=DFUI.tempDB.Auras.targetAuraX
    fire(P.copy,"OnClick")
    fire(P.object,"OnClick")
    P:Copy()
    assert(DFUI.tempDB.Auras.targetAuraSize==29 and DFUI.tempDB.Auras.targetAuraX==x)
    base:SelectTab(5)
    S:Write("Raid","height",64)
    S:Write("Raid","width",160)
    S:Write("Raid","scale",2)
    P:Select("Raid",3)
    assert(P.hitCount==40 and P.hits[1].allPointsTarget.w*P.factor<160 and P.hits[1].hint=="点击成员查看所在小队")
    checkBounds("wide raid overview and detail")
    click("Raid.compact",true)
    assert(string.find(P.caption:GetText(),"160 × 12",1,true))
    base:SelectTab(14)
    S:Write("Auras","buffBarSize",50)
    S:Write("Auras","buffBarSpacing",20)
    S:Write("Auras","buffBarPerRow",4)
    assert(P.mode==5 and P.factor<1)
    local function bounds()
        checkBounds(P.kind.." preview")
    end
    bounds()
    local button=assert(S.plateButton)
    local mode=DFUI.tempDB.Nameplates.renderMode
    S:Write("Nameplates","renderMode","basic")
    fire(button,"OnShow")
    assert(button.disabled and button.text:GetText()==DFUI.L("请选择「完整」模式并重载界面"))
    S:Write("Nameplates","renderMode","full")
    assert(button.disabled and button.text:GetText()==DFUI.L("重载后可打开完整姓名板设置"))
    local external=ShaguPlates
    ShaguPlates={}
    fire(button,"OnShow")
    assert(button.disabled and button.text:GetText()==DFUI.L("外部插件已接管姓名板"))
    P:Select("Plate",1)
    assert(P.factor==1 and P.nt==0 and string.find(P.caption:GetText(),DFUI.PlateSettings:SceneText("external"),1,true))
    assert(string.find(S:Reason(S.entries["Ui.showPlates"]),string.format(DFUI.L("%s 接管 · DFUI 暂停"),"ShaguPlates"),1,true))
    ShaguPlates=external
    local old,config=DFUI.Plates.active,DFUI_PlatesCharacter
    local host=DFUI.Plates
    DFUI_PlatesCharacter={config={nameplates={width="590",heighthealth="40",heightcast="24",
        showcastbar="1",showdebuffs="1",debuffsize="26",targetzoom="1",targetzoomval=".4"}}}
    host:Login()
    host.active.config=dofile("tests/plate_trace.lua")(host.active.config)
    base:SelectTab(9)
    base:SyncScrollRange(180)
    local before=base.scrollFrame:GetVerticalScroll()
    assert(not button.disabled and button.text:GetText()==DFUI.L("DFUI 完整姓名板设置"))
    fire(button,"OnClick")
    local gui=assert(host.active.gui)
    local function checkDetail()
        assert(not S.topicPage)
        assert(S.detail==gui and gui:IsShown() and gui.parent==base.mainFrame and base.selectedTab==9)
        assert(base.scrollFrame.hidden and base.slider.hidden and P.canvas.parent==P.panel)
        assert(-gui.y+gui.h==590 and gui.w<=base.mainFrame:GetWidth())
        if P.shown then assert(P.kind=="Plate" and -gui.y>=55+P.panel.h) end
        for _,row in pairs(gui.controls) do
            if row:IsShown() then
                local limit=gui.h-12-(gui.footer:IsShown() and gui.footer.h or 0)
                assert(-row.y+row.h<=limit and -row.y>=53)
                assert(row.input.h<=row.h and row.reset.h<=row.h and row.label.fontSize<=row.h)
                assert(row.input.x+row.input.w<row.reset.x and row.reset.x+row.reset.w<=row.w)
            end
        end
    end
    checkDetail()
    assert(P.factor<1)
    bounds()
    assert(gui.rows==8 and gui.pages==1 and not gui.footer:IsShown())
    assert(gui.prev.disabled and gui.next.disabled)
    fire(gui.styles,"OnClick") checkDetail()
    assert(gui.footer:IsShown() and gui.rows>=5)
    fire(gui.styles,"OnClick") checkDetail()
    assert(not gui.footer:IsShown() and gui.rows==8)
    S:Open("姓名板减益大小")
    fire(S.edit,"OnEnterPressed")
    assert(gui.controls[S.entries["full.nameplates.debuffsize"].field]:IsShown() and S.backToResults:IsShown())
    fire(S.backToResults,"OnClick")
    assert(S.panel:IsShown() and S.edit:GetText()=="姓名板减益大小")
    S:Dismiss()
    local plateSections={}
    for _,field in ipairs(host.fields) do
        plateSections[field.record.group]=(plateSections[field.record.group] or 0)+1
        S:LocatePlate(field.record)
        local row=gui.controls[field]
        assert(row:IsShown() and row.input and S:Values(field.record)~=nil,field.path)
    end
    assert(plateSections["施法条"]==5 and plateSections["减益与名单"]==12 and plateSections["血量与估算"]==7)
    assert(plateSections["共用冷却样式"]==7 and plateSections["减益倒计时"]==10)
    local language=S.entries["full.global.language"]
    local fontSize=S.entries["full.global.font_size"]
    S:LocatePlate(language)
    assert(host:Edit(language.field,"enUS"))
    fire(gui.picker,"OnClick")
    local choice
    for _,widget in ipairs(frames) do
        if widget.parent==gui.picker.popup and widget.itemText==DFUI.PlateSettings:Text("zhCN",2) then choice=widget end
    end
    assert(choice and choice.text:GetText()==DFUI.PlateSettings:Text("enUS",2))
    fire(choice,"OnClick")
    assert(gui.group==2)
    local hostile=S.entries["full.nameplates.showhostile"]
    S:LocatePlate(hostile)
    local box=gui.controls[hostile.field].input
    fire(box,"OnClick")
    local hide
    for _,widget in ipairs(frames) do
        if widget.parent==box.popup and widget.itemText=="hide" then hide=widget end
    end
    assert(hide and hide.text:GetText()=="Hide")
    fire(hide,"OnClick")
    assert(host.active.config.showHostile=="hide" and box.text:GetText()=="Hide")
    assert(gui.controls[hostile.field].reset:IsShown())
    fire(gui.controls[hostile.field].reset,"OnClick")
    assert(not gui.controls[hostile.field].reset:IsShown())
    assert(S:ResetPlate(language))
    S:LocatePlate(fontSize)
    assert(host:Edit(fontSize.field,"64"))
    checkDetail()
    assert(gui.controls[fontSize.field].label.fontSize==64 and gui.rows==3)
    fire(P.resize,"OnClick") checkDetail()
    assert(gui.rows==2 and gui.controls[fontSize.field]:IsShown())
    fire(gui.styles,"OnClick") checkDetail()
    assert(gui.rows==1 and gui.controls[fontSize.field]:IsShown())
    fire(gui.styles,"OnClick") checkDetail()
    fire(P.resize,"OnClick")
    assert(S:ResetPlate(fontSize))
    local glow=S.entries["full.nameplates.glowcolor"]
    S:LocatePlate(glow)
    local previousPicker,previousOpacity,previousShow=ColorPickerFrame,OpacitySliderFrame,ShowUIPanel
    ColorPickerFrame=CreateFrame("Frame") ColorPickerFrame:Hide()
    function ColorPickerFrame:GetColorRGB() return .3,.4,.5 end
    OpacitySliderFrame={GetValue=function() return .6 end}
    ShowUIPanel=function(frame) frame:Show() end
    fire(gui.controls[glow.field].chip,"OnClick")
    ColorPickerFrame.func()
    assert(host.active.config.glowColorAlpha==.4 and host.active.config.glowColor[2]==.4)
    ColorPickerFrame.cancelFunc()
    assert(not S:Different(glow))
    ColorPickerFrame,OpacitySliderFrame,ShowUIPanel=previousPicker,previousOpacity,previousShow
    local width=S.entries["full.nameplates.width"]
    S:Jump(width)
    local edit=gui.controls[width.field].input
    edit:SetText("-8") fire(edit,"OnEnterPressed")
    assert(host.active.config.width==590 and edit:GetText()=="590")
    assert(S:ResetPlate(width) and host.active.config.width==120 and not S:Different(width))
    edit:SetText("144") fire(edit,"OnEnterPressed")
    assert(S:Different(width) and DFUI_PlatesCharacter.config.nameplates.width=="144")
    assert(string.find(P.caption:GetText(),"144",1,true))
    local function set(key,value) assert(host:Edit(S.entries["full.nameplates."..key].field,value)) end
    assert(host:Edit(S.entries["full.unitframes.abbrevnum"].field,"0"))
    set("showhp","1") set("hptextformat","curperc") set("hptextpos","LEFT")
    set("debuffs.position","BOTTOM") set("debuffs.showstacks","1") set("verticalhealth","1")
    P:Select("Plate",1)
    local health=assert(hasText("4000 | 80%"))
    assert(health.justification=="LEFT" and hasText("3") and hasText("6"))
    set("showguildname","1")
    do
        local original=GetDifficultyColor
        GetDifficultyColor=function(level) assert(level==60) return {r=.3,g=.8,b=.2} end
        P:Select("Plate",2)
        local level,guild=hasText("60"),hasText("<公会名称>")
        assert(math.abs(level.rgb[1]-.6)<.001 and level.rgb[2]==1 and level.rgb[3]==.5)
        assert(guild.rgb[1]==0 and guild.rgb[2]==.9)
        GetDifficultyColor=nil
        P:Select("Plate",1)
        assert(hasText("<公会名称>").rgb[1]==.8 and hasText("60").rgb[3]==1)
        GetDifficultyColor=original
    end
    do
        local unitSize=S.entries["full.global.font_unit_size"]
        set("use_unitfonts","1") set("name.fontstyle","NONE")
        assert(host:Edit(unitSize.field,"6"))
        P:Select("Plate",1)
        local name,guild=hasText("敌对玩家"),hasText("<公会名称>")
        assert(name.fontSize==6 and name.flags=="" and guild.fontSize==6 and guild.flags=="")
        assert(guild.previewY<name.previewY and hasText("60").flags=="")
        assert(hasText("3").flags=="" and hasText("3").rgb[1]==DFUI.Typography.style.stack.color[1] and hasText("3").rgb[3]==DFUI.Typography.style.stack.color[3])
        local hp=hasText("4000 | 80%")
        assert(hp.fontSize==6 and hp.flags=="OUTLINE")
        set("name.fontstyle","THICKOUTLINE")
        assert(host:Edit(unitSize.field,"32"))
        P:Select("Plate",1)
        assert(hasText("60").fontSize==31 and hasText("60").flags=="THICKOUTLINE")
        assert(hasText("<公会名称>").fontSize==30)
        assert(S:ResetPlate(unitSize))
        set("name.fontstyle","OUTLINE")
        P:Select("Plate",1)
    end
    assert(host:Edit(S.entries["full.unitframes.abbrevnum"].field,"1"))
    assert(hasText("4k | 80%"))
    local below=findTexture("FlameBolt").y
    set("debuffs.position","TOP")
    P:Select("Plate",1)
    assert(findTexture("FlameBolt").y>below)
    set("friendclassc","1")
    assert(P.mode==2 and S.detail==gui)
    P:Toggle() P:Toggle() checkDetail()
    assert(P.mode==2 and P.kind=="Plate")
    checkBounds("plate settings")
    fire(P.resize,"OnClick") checkDetail()
    assert(gui.rows==6 and P.panel.h==240)
    fire(gui.styles,"OnClick") checkDetail()
    assert(gui.rows==4 and gui.footer:IsShown())
    S:Jump(width)
    assert(not gui.footer:IsShown() and gui.rows==6)
    local oldWidth=host.active.config.width
    assert(host:Edit(width.field,"120"))
    P:Select("Plate",4)
    local enlarged=P.factor
    checkBounds("enlarged plate")
    fire(P.resize,"OnClick") checkDetail()
    assert(P.factor<enlarged and gui.rows==8)
    assert(host:Edit(width.field,tostring(oldWidth)))
    fire(P.resize,"OnClick") checkDetail()
    S:Jump(width)
    assert(gui.controls[width.field]:IsShown())
    P:Toggle() checkDetail()
    assert(not P.shown and gui.rows==12)
    P:Toggle() checkDetail()
    fire(P.resize,"OnClick") checkDetail()
    local wasSW=SUPERWOW_VERSION
    SUPERWOW_VERSION=nil
    local combat=S.entries["full.nameplates.combatthreat"]
    S:LocatePlate(S.entries["full.nameplates.showhp"])
    assert(not gui.controls[combat.field]:IsShown())
    S:Jump(combat)
    assert(gui.controls[combat.field]:IsShown() and S:Reason(combat)=="需要 SuperWoW")
    SUPERWOW_VERSION=wasSW
    do
        fire(gui.styles,"OnClick") checkDetail()
        local name,actions=nil,{}
        for _,w in ipairs(frames) do
            if w.parent==gui.footer then
                if w.kind=="EditBox" then name=w end
                if w.kind=="Button" then actions[w.text:GetText()]=w end
            end
        end
        name:SetText("panel-check")
        local current=host.active.config.width
        fire(actions[DFUI.PlateSettings:SceneText("save")],"OnClick")
        assert(DFUI_PlatesAccount.profiles["panel-check"])
        fire(actions[DFUI.PlateSettings:SceneText("save")],"OnClick")
        assert(gui.confirm=="panel-check")
        fire(actions[DFUI.PlateSettings:SceneText("next")],"OnClick")
        assert(not gui.confirm)
        name:SetText("panel-check")
        assert(host:Edit(width.field,"222"))
        fire(actions[DFUI.PlateSettings:SceneText("useStyle")],"OnClick") checkDetail()
        assert(host.active.config.width==current and gui.footer:IsShown())
        fire(actions[DFUI.PlateSettings:SceneText("undo")],"OnClick") checkDetail()
        assert(host.active.config.width==222)
        local footer=gui.footer
        local before,backup=DFUI_PlatesCharacter.config,DFUI_PlatesCharacter.previous
        local char=DFUI_PlatesCharacter
        assert(not footer.preview and not footer.classic)
        P:Select("Plate",4)
        for i,key in ipairs(DFUI.PlateSettings.sceneOrder) do
            fire(footer.picker,"OnClick")
            assert(footer.picker.popup:IsShown())
            local entry
            for _,widget in ipairs(frames) do
                if widget.parent==footer.picker.popup and widget.itemText==key then entry=widget end
            end
            local priorMode=P.mode
            assert(entry and entry:IsShown())
            fire(entry,"OnEnter")
            assert(P.hoverScene==key and not P.classicGeometry and not char.pendingScene)
            checkBounds("hover "..key)
            fire(entry,"OnLeave")
            assert(not P.hoverScene and P.mode==priorMode)
            fire(entry,"OnClick")
            assert((char.pendingScene or host.active.scene)==key and footer.picker.selectedValue==key)
            assert(char.config==before and char.previous==backup and host.active.config.width==222)
            fire(actions[DFUI.PlateSettings:SceneText("undo")],"OnClick")
            assert(not char.pendingScene and char.config==before and char.previous==backup)
        end
        footer.selectScene(2)
        local editor=host.active.gui
        host.active=nil host:Login()
        host.active.gui=editor
        assert(not char.pendingScene and char.previous==before)
        assert(host.active.config.width==222 and host.active.config.plateLayout=="legacyLayout")
        assert(host.active.scene=="sceneTank" and host.active.config.attackMarker and not host.active.config.castTargetOnly)
        assert(S:PlateMode("dfui.friendlyNameOnly")==2 and S:PlateMode("dfui.nameOnlyThrough")==2)
        assert(S:PlateMode("dfui.importantCasts")==4 and S:PlateMode("dfui.attackMarker")==4)
        assert(host:Edit(S.entries["full.dfui.friendlyNameOnly"].field,"1"))
        assert(host:Edit(S.entries["full.dfui.nameOnlyThrough"].field,"1"))
        P:Select("Plate",2,"dfui.nameOnlyThrough")
        assert(not P.classicGeometry and string.find(P.caption:GetText(),DFUI.PlateSettings:SceneText("namesThrough"),1,true))
        checkBounds("friendly name only")
        fire(actions[DFUI.PlateSettings:SceneText("undo")],"OnClick")
        assert(host.active.config.width==222 and host.active.config.plateLayout=="legacyLayout")
        log("PASS: Plate hover, pending selection, reload and undo")
        -- Applying a profile replaces the live configuration, including its test-only read proxy.
        host.active.config=dofile("tests/plate_trace.lua")(host.active.config)
        assert(host:Edit(width.field,tostring(current)))
        log("PASS: plate editor 12/8/6 rows, zoom, 64pt labels, conditional resets, save, apply and undo")
    end
    fire(gui.back,"OnClick")
    assert(gui.hidden and not S.detail and base.scrollFrame:IsShown() and base.slider:IsShown())
    assert(base.scrollFrame:GetVerticalScroll()==before)
    S:Write("Nameplates","renderMode","basic")
    assert(button.disabled and button.text:GetText()==DFUI.L("请选择「完整」模式并重载界面"))
    S:Write("Nameplates","renderMode","full")
    assert(host:Edit(S.entries["full.gui.reloadmarker"].field,"1"))
    S:Write("Nameplates","renderMode","basic")
    assert(button.disabled and string.find(button.text:GetText(),"!",1,true))
    S:Write("Nameplates","renderMode","full")
    base:SelectTab(7)
    S:Jump(width) checkDetail()
    base:SelectTab(14)
    assert(not S.detail and gui.hidden and base.scrollFrame:IsShown())
    host:Open() checkDetail()
    base.mainFrame:Hide()
    assert(not S.detail and gui.hidden and not P.shown)
    local originalOpen=base.OpenConfig
    base.OpenConfig=function(self) self.mainFrame:Show() self.titleFrame:Show() end
    host:Open() checkDetail()
    assert(base.mainFrame:IsShown() and base.titleFrame:IsShown())
    host:Open()
    assert(not S.detail and gui.hidden and base.scrollFrame:IsShown())
    base.OpenConfig=originalOpen
    log("PASS: inline plate editor, shared preview, resizing, close, search, tabs and scroll return")
    DFUI.Plates.active,DFUI_PlatesCharacter=old,config
    S:Write("Nameplates","renderMode",mode)
    log("PASS: 116 native settings, validation, reset, search, nameplate editor entry, basic, reload pending, external and active states")
    P:Close()
    log("PASS: preview switching, all modes, 6 grids, isolation, reuse, copy, compact, stop on hide")
end
previewTests()

-- Exercise the live callback path with one mock action button. The module's
-- global hooks, event inputs and settings stay inside this test environment.
do
    local settings={indicatorFade=false,indicatorSimple=false,indicatorAlpha=.6,indicatorDark=false}
    local addon=setmetatable({tempDB={RangeIndicator=settings},callbacks={},activeScripts={}},{__index=DFUI})
    local button=CreateFrame("Button")
    function button:IsVisible() return true end
    local range,driver=0,nil
    local buttons={ActionButton1=button}
    for i=2,12 do
        local b=CreateFrame("Button")
        b.IsVisible=button.IsVisible
        buttons["ActionButton"..i]=b
    end
    local target,checks,slots=true,0,0
    local env=setmetatable({
        DFUI=addon,
        event="PLAYER_TARGET_CHANGED",
        CreateFrame=function(kind) driver=CreateFrame(kind) return driver end,
        getglobal=function(name) return buttons[name] end,
        ActionButton_GetPagedID=function() slots=slots+1 return 1 end,
        UnitExists=function() checks=checks+1 return target end,UnitCanAttack=function() return true end,
        IsActionInRange=function() return range end,
        UIFrameFadeIn=function(f) f:Show() f.fadeInfo={dir="in"} end,
        UIFrameFadeOut=function(f) f.fadeInfo={dir="out"} end,
        UIFrameFadeRemoveFrame=function(f) f.fadeInfo=nil end,
    },{__index=DFUI:GetEnv()})
    env._G=env
    local fn=DFUI.modules.RangeIndicator.func
    local original=getfenv(fn)
    setfenv(fn,env)
    fn()
    setfenv(fn,original)
    local function change(k,v)
        settings[k]=v
        addon:TriggerCallback("RangeIndicator_"..k.."_changed",v)
    end
    fire(driver,"OnEvent")
    local image=button.rangeIndicator
    assert(image:IsShown() and image:GetAlpha()==.6 and not image.fadeInfo)
    change("indicatorSimple",true)
    local dot=button.rangeIndicator
    assert(not dot.useFade,"switching range style reset disabled fades")
    assert(dot:IsShown() and dot:GetText()=="●" and dot:GetAlpha()==.6 and not image:IsShown())
    local n=table.getn(frames)
    change("indicatorDark",true)
    change("indicatorSimple",false)
    assert(button.rangeIndicator==image and image.rgb[1]==0 and not dot:IsShown())
    change("indicatorFade",true)
    range=1
    fire(driver,"OnEvent")
    assert(image.fadeInfo.dir=="out")
    change("indicatorAlpha",.3)
    assert(not image:IsShown() and not image.fadeInfo,"alpha restored an in-range mark")
    change("indicatorSimple",true)
    assert(button.rangeIndicator==dot and not dot:IsShown() and table.getn(frames)==n)
    range=0
    fire(driver,"OnEvent")
    assert(dot.fadeInfo.dir=="in")
    change("indicatorFade",false)
    assert(not dot.fadeInfo and dot:IsShown() and dot:GetAlpha()==.3)
    target,checks,slots=false,0,0
    fire(driver,"OnEvent")
    assert(not dot:IsShown() and checks==1 and slots==0)
    env.arg1=.1
    fire(driver,"OnUpdate")
    assert(checks==2 and slots==0)
    target,env.event,env.arg1=true,"ACTIONBAR_SLOT_CHANGED",.016
    fire(driver,"OnEvent")
    assert(dot:IsShown() and checks==3 and slots==12)
    range,env.event=1,"SPELLS_CHANGED"
    fire(driver,"OnEvent")
    assert(not dot:IsShown() and checks==4 and slots==24)
    range,env.event=0,"ACTIONBAR_SLOT_CHANGED"
    fire(driver,"OnEvent")
    assert(dot:IsShown() and checks==5 and slots==36)
    fire(driver,"OnUpdate")
    assert(checks==5 and slots==36)
    log("PASS: immediate range updates on slots and spells, single target check and idle target loss")
    log("PASS: live range settings retain fade, opacity, visibility and pooled marks")
end

do
    local sizes=DFUI.Typography.unit
    assert(sizes.healthSize==15 and sizes.nameSize==12 and sizes.manaSize==11 and sizes.levelSize==10)
    for _,mod in ipairs({"Player","Target"}) do
        local button=assert(controls[mod..".healthSize"].parent.sizePreset)
        local other=DFUI.tempDB[mod=="Target" and "Player" or "Target"]
        local unchanged=other.healthSize
        local db=DFUI.tempDB[mod]
        local font=db.frameFont
        S:Shortcut(mod,"healthSize",16)
        S:Shortcut(mod,"nameSize",9)
        S:Shortcut(mod,"manaSize",9)
        S:Shortcut(mod,"levelSize",9)
        fire(button,"OnClick")
        for key,n in pairs(sizes) do
            assert(db[key]==n and controls[mod.."."..key]:GetValue()==n)
        end
        assert(button.text:GetText()==DFUI.L("撤销推荐") and db.frameFont==font and other.healthSize==unchanged)
        S:Shortcut(mod,"levelSize",8)
        fire(button,"OnClick")
        assert(db.healthSize==16 and db.nameSize==9 and db.manaSize==9 and db.levelSize==8)
        assert(button.text:GetText()==DFUI.L("推荐字号"))
    end
    log("PASS: per-frame recommended sizes, slider sync, manual edits and undo")
end

-- The shipped entry and the experimental workspace have different lifecycles.
local function publicEntryTests()
    GameMenuFrame=CreateFrame("Frame")
    run("Gui-home")
    run("GUI-Dragonflight")
    base:OpenConfig()
    assert(not base.workspace and table.getn(base.tabs)==17 and base.mainFrame:IsShown())
    base:OpenConfig(10)
    assert(base.selectedTab==10)
    base.mainFrame:Hide()
    base:OpenConfig()
    assert(DFUI.gui.Samples.shown and DFUI.gui.Samples.kind=="Chat")
    log("PASS: public /dfui opens the original 17 tabs")
    do
        local p=DFUI.gui.Samples
        assert(base.leftTex and base.titleFill and not base.rightTex)
        p:StylePanel(p.panel,.6)
        assert(p.panel.bgColor[4]==.6 and p.panel.bgColor[1]>p.panel.bgColor[3])
        for _,fill in ipairs({base.leftTex,base.titleFill}) do
            local c=fill.rgb
            assert(c[1]==9/255 and c[2]==5/255 and c[3]==3/255 and c[4]==1)
        end
        p:StylePanel(p.panel)
        assert(p.panel.bgColor[4]==DFUI.tempDB["GUI-Dragonflight"].sideView)
        fire(p.resize,"OnMouseDown")
        assert(string.find(p.resize.dfFace.path,"button-down",1,true))
        fire(p.resize,"OnMouseUp")
        assert(string.find(p.resize.dfFace.path,"button$"))
        fire(base.slider,"OnEnter")
        assert(string.find(base.slider.dfThumb.path,"thumb-over",1,true))
        fire(base.slider,"OnMouseDown")
        assert(string.find(base.slider.dfThumb.path,"thumb-down",1,true))
        fire(base.slider,"OnMouseUp")
        fire(base.slider,"OnLeave")
        assert(string.find(base.slider.dfThumb.path,"thumb$"))
        log("PASS: opaque warm panel, independent preview opacity, button and scrollbar art states")
    end
    do
        local p=DFUI.gui.Samples
        local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
        -- Emulate the interrupted transition seen on the client, then retry.
        base:SelectTab(12)
        if not p.shown then fire(p.toggle,"OnClick") end
        local resize=S.elements.ResizeCard
        S.elements.ResizeCard=function() error("interrupted column layout") end
        local ok,reason=pcall(function() base:SelectTab(14) end)
        S.elements.ResizeCard=resize
        assert(not ok and string.find(reason,"interrupted column layout",1,true))
        assert(base.panelTitle:GetText()==DFUI.L(base.tabs[14]) and not p.panel:IsShown())
        base:SelectTab(14)
        assert(p.panel:IsShown() and p.kind=="Unit" and S.topicPage.width==500)
        for _,pair in ipairs({{12,14},{7,13}}) do
            fire(base.tabButtons[pair[1]],"OnClick")
            if not p.shown then fire(p.toggle,"OnClick") end
            assert(p.shown and not p.pageSide)
            local old=p.kind
            local id=pair[2]==14 and "Player.frameScale" or "Map.mapSize"
            local dest=S.entries[id]
            S:Jump(dest)
            if not p.shown then fire(p.toggle,"OnClick") end
            if p.large then fire(p.resize,"OnClick") end
            assert(base.panelTitle:GetText()==DFUI.L(base.tabs[pair[2]]) and p.kind~=old and p.kind==p.pageKind)
            assert(p.pageSide and p.nt>0 and base.scrollFrame.topOffset==-60 and base.scrollFrame.x==-414)
            assert(dest.widget.parent.w==475 and dest.widget.x+dest.widget.w<475)
            assert(dest.desc.rgb[2]==DFUI.Typography.style.body.color[2] and dest.desc.rgb[3]==DFUI.Typography.style.body.color[3])
            assert(base.mainFrame.w+base.scrollFrame.x+14 < base.mainFrame.w+p.panel.x-p.panel.w)
        end
        assert(DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
        base:OpenConfig(10)
        log("PASS: top to side preview transitions keep the title, settings, scrollbar and sample in sync")
    end
    do
        local tab,before=base.selectedTab,writes
        shift=false
        local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
        fire(S.edit,"OnEditFocusGained")
        assert(not S.panel:IsShown())
        S.edit:SetText("Player.")
        fire(S.edit,"OnTextChanged")
        assert(S.panel:IsShown() and table.getn(S.results)>S.pageSize)
        for i=1,S.pageSize do fire(S.edit,"OnTabPressed") end
        assert(S.offset==S.pageSize and S.cursor==S.pageSize+1 and S.rows[1].marker:IsShown())
        shift=true
        fire(S.edit,"OnTabPressed")
        shift=false
        assert(S.offset==0 and S.cursor==S.pageSize and S.rows[S.pageSize].marker:IsShown())
        S.edit:SetText("")
        fire(S.edit,"OnTextChanged")
        assert(not S.panel:IsShown() and base.selectedTab==tab)
        S:Open("missing.setting.no.match")
        fire(S.edit,"OnTabPressed")
        fire(S.edit,"OnEnterPressed")
        assert(S.empty:IsShown() and S.panel:IsShown() and base.selectedTab==tab)
        fire(S.edit,"OnEscapePressed")
        S:Open("Player.")
        local target=S.results[2]
        fire(S.edit,"OnTabPressed")
        fire(S.edit,"OnEnterPressed")
        assert(S.selected==target and not S.panel:IsShown())
        local old=DFUI.tempDB.Player.textShow
        DFUI.tempDB.Player.textShow=false
        S.elements:RefreshDependencies()
        S:Open("Player.healthSize")
        local link=S.rows[1].parentLink
        assert(link:IsShown() and link.entry==S.entries["Player.textShow"])
        fire(link,"OnEnter")
        assert(GameTooltip:IsOwned(link))
        fire(link,"OnClick")
        assert(not GameTooltip:IsOwned(link) and S.selected==S.entries["Player.textShow"] and not DFUI.tempDB.Player.textShow)
        DFUI.tempDB.Player.textShow=old
        S.elements:RefreshDependencies()
        local w=S.entries["Player.frameScale"].widget
        local add,lines=GameTooltip.AddLine,""
        GameTooltip.AddLine=function(self,text) lines=lines..text end
        fire(w,"OnEnter")
        assert(GameTooltip:IsOwned(w) and string.find(lines,DFUI.L("当前值"),1,true) and string.find(lines,DFUI.L("默认值"),1,true))
        fire(w,"OnLeave")
        GameTooltip.AddLine=add
        assert(not GameTooltip:IsOwned(w) and S:DefaultText(S.entries["Player.playerColor"])=="#FFFFFF")
        assert(S:Find("玩家 文字")[1].id=="Player.textShow")
        assert(S:Find("按资源比例调整文字颜色")[1].k=="textColoringResource")
        assert(S:DisplayValue("Player","frameFont","FRIZQT__.TTF")==DFUI.L("游戏默认字体"))
        assert(writes==before and DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
        base:OpenConfig(10)
        log("PASS: search navigation, prerequisites and tooltips leave settings untouched")
    end
    do
        local saved,history=DFUI.Tweaks.Clone(DFUI.tempDB),S:HistoryCopy()
        local master,child=S.entries["Player.textShow"],S.entries["Player.textMaxShow"]
        local row=S.rows[1]
        S:Shortcut("Player","textShow",true)
        S:Open(child.id)
        assert(row.toggle:IsShown() and not row.value:IsShown() and row.parentLink.entry==master)
        fire(row.toggle,"OnEnter")
        assert(GameTooltip:IsOwned(row.toggle))
        local value=S:Values(child)
        row.toggle:SetChecked(not value)
        fire(row.toggle,"OnClick")
        assert(S:Values(child)==not value and (not not child.widget:GetChecked())==not value)
        assert(S.panel:IsShown() and S.edit:GetText()==child.id and S:HistoryCopy()[1]==child.id)
        row.toggle:SetChecked(value)
        fire(row.toggle,"OnClick")
        S:Open("玩家 文字")
        assert(row.entry==master and not S.rows[2].parentLink:IsShown())
        local second=S.rows[2]
        assert(second.entry==child and second.toggle:IsShown())
        second.toggle:SetChecked(not value)
        fire(second.toggle,"OnClick")
        assert(second.marker:IsShown() and S.results[S.cursor]==child and S:Values(child)==not value)
        second.toggle:SetChecked(value)
        fire(second.toggle,"OnClick")
        row.toggle:SetChecked(false)
        fire(row.toggle,"OnClick")
        assert(not S:Values(master) and not S.rows[2].toggle:IsShown() and S.rows[2].parentLink.entry==master)
        fire(S.rows[2].toggle,"OnClick")
        assert(S:Values(child)==value and S.rows[2].value:IsShown())
        S:Shortcut("Player","textShow",saved.Player.textShow)
        S:Shortcut("Chat","history",true)
        S:Open("Chat.history")
        assert(row.toggle:IsShown())
        row.toggle:SetChecked(false)
        fire(row.toggle,"OnClick")
        assert(S.confirm:IsShown() and row.toggle:GetChecked() and DFUI.tempDB.Chat.history)
        fire(S.confirm.no,"OnClick")
        assert(DFUI.tempDB.Chat.history and S.panel:IsShown() and S.edit:GetText()=="Chat.history")
        row.toggle:SetChecked(false)
        fire(row.toggle,"OnClick")
        fire(S.confirm.yes,"OnClick")
        assert(not DFUI.tempDB.Chat.history and S.panel:IsShown() and not row.toggle:GetChecked())
        S:Shortcut("Chat","history",saved.Chat.history)
        S:Open("Player.frameScale")
        assert(not row.toggle:IsShown() and row.value:IsShown() and not GameTooltip:IsOwned(row.toggle))
        for _,folded in ipairs({true,false}) do
            base:FitContent(folded)
            assert(S.panel.w==base.mainFrame.w-20 and row.w==S.panel.w-32)
        end
        S:Dismiss()
        S:RestoreHistory(history)
        assert(DFUI.gui.Workspace.SameSnapshot(saved,DFUI.tempDB))
        log("PASS: editing search checkboxes, disabled dependencies, confirmation and resizing")
    end
    local original=S:HistoryCopy()
    do
        local db=DFUI.Tweaks.Clone(DFUI.tempDB)
        local sample=DFUI.gui.Samples
        assert(S.changedButton.text:GetText()==DFUI.L("仅显示已更改项"))
        assert(S.clearButton.text:GetText()==DFUI.L("清除筛选") and S.conflictButton.text:GetText()==DFUI.L("插件接管"))
        for _,b in ipairs({S.recentButton,S.changedButton,S.clearButton}) do
            fire(b,"OnEnter")
            assert(GameTooltip:IsOwned(b) and GameTooltip:GetText()==b.text:GetText())
            fire(b,"OnLeave")
            assert(not GameTooltip:IsOwned(b))
        end
        assert(S:DisplayValue("Raid","healDisplay","仅条")==DFUI.L("仅显示治疗条"))
        assert(S:DisplayValue("Map","trackCycle","仅职业")==DFUI.L("仅限职业追踪"))
        fire(S.recentButton,"OnClick")
        assert(S.panel:IsShown() and S.recent and not S.changed)
        fire(S.changedButton,"OnClick")
        assert(S.recent and S.changed)
        for _,r in ipairs(S.results) do assert(r.order and S:Different(r)) end
        fire(S.settingsTab,"OnClick")
        assert(not S.panel:IsShown() and not S.recent and not S.changed)
        fire(S.edit,"OnEditFocusGained")
        S.edit:SetText("Player.frameScale")
        fire(S.edit,"OnTextChanged")
        assert(S.panel:IsShown() and S.edit.clearButton:IsShown() and S.rows[1].entry.id=="Player.frameScale")
        fire(S.edit,"OnEnterPressed")
        assert(base.selectedTab==14 and not S.panel:IsShown() and S.edit:GetText()=="")
        if not sample.shown then fire(sample.toggle,"OnClick") end
        if sample.large then fire(sample.resize,"OnClick") end
        assert(sample.pageSide and sample.panel.w==313 and base.titleFrame.w==1150)
        do
            local picker=S.topicPage.picker
            local id=picker.selectedValue
            local originalText=picker.text:GetText()
            assert(picker.dfMenuArrow and sample.pageDock.title.flags=="")
            local truncate=DFUI.TruncateToWidth
            DFUI.TruncateToWidth=function(label,width,fs)
                assert(fs==picker.text and width<=picker.w-40)
                return "..."
            end
            DFUI.gui.SettingsSkin.ChoiceLabel(picker,DFUI.L(id))
            DFUI.TruncateToWidth=truncate
            assert(picker.text:GetText()=="..." and picker.selectedValue==id)
            DFUI.gui.SettingsSkin.ChoiceLabel(picker,DFUI.L(id))
            assert(picker.text:GetText()==originalText,table.concat({id,originalText,picker.text:GetText()}," => "))
            fire(picker,"OnClick")
            assert(picker.popup:IsShown() and picker.dfMenuArrow.uv[3]==1)
            assert(string.find(picker.dfFace.path,"dropdown-open",1,true))
            DFUI.tools.CloseDropDown()
            assert(picker.dfMenuArrow.uv[3]==0 and string.find(picker.dfFace.path,"dropdown$"))
            local pos=base.currentScroll
            assert(base.scrollRange>0)
            base:SetScrollPosition(base.scrollRange)
            assert(base.slider.down.disabled and not base.slider.up.disabled)
            base:SetScrollPosition(0)
            assert(base.slider.up.disabled and not base.slider.down.disabled)
            base:SetScrollPosition(pos)
            local parent=S.entries["Player.textShow"]
            local sub=S.entries["Player.textMaxShow"]
            local heading=parent.widget.parent.heading
            assert(heading.fontSize==DFUI.tools.ScaledSize(DFUI.Typography.style.groupTitle.size) and heading.flags=="" and heading.shadowY==-1)
            assert(parent.desc.fontSize==DFUI.tools.ScaledSize(DFUI.Typography.style.body.size) and heading.fontSize>parent.desc.fontSize)
            assert(10+parent.widget.parent.x==base.panelTitle.x)
            assert(sub.desc.x==parent.desc.x+15 and sub.desc.fontSize==DFUI.tools.ScaledSize(DFUI.Typography.style.body.size))
            assert(sub.desc.fontSize==parent.desc.fontSize)
            local slider=S.entries["Player.healthSize"].widget
            local tip=S.elements.controls["Player.healthSize"].reason
            local enabled=DFUI.tempDB.Player.textShow
            DFUI.tempDB.Player.textShow=true
            S.elements:RefreshDependencies()
            fire(tip,"OnEnter")
            assert(slider.dfRowGlow:IsShown())
            DFUI.tempDB.Player.textShow=false
            S.elements:RefreshDependencies()
            assert(not slider.dfRowGlow:IsShown() and slider.dfThumb:GetAlpha()==.7)
            assert(slider.dfSteps[1].disabled and slider.dfSteps[2].disabled)
            assert(sub.widget.areaGlow:GetAlpha()==0)
            fire(sample.toggle,"OnClick")
            assert(sub.widget.areaGlow:GetAlpha()==0 and slider.dfThumb:GetAlpha()==.7)
            fire(sample.toggle,"OnClick")
            assert(sub.widget.areaGlow:GetAlpha()==0 and slider.dfThumb:GetAlpha()==.7)
            DFUI.tempDB.Player.textShow=enabled
            S.elements:RefreshDependencies()
            local scale=S.entries["Player.frameScale"]
            local h=scale.desc.h
            scale.desc:SetHeight(52)
            fire(sample.toggle,"OnClick")
            assert(scale.rowHeight>=68 and scale.widget.dfRowGlow.h==scale.rowHeight-6)
            assert(S.elements.controls[scale.id].reason.h==scale.widget.dfRowGlow.h)
            scale.desc.h=h
            fire(sample.toggle,"OnClick")
            assert(scale.widget.dfRowGlow.h==scale.rowHeight-6 and scale.rowHeight<68)
            log("PASS: menu clearance, edge arrows, nested labels, hover and wrapping across preview widths")
        end
        assert(base.tabButtons[14].marker:IsShown() and base.tabButtons[14].label.rgb[3]==1)
        assert(S.entries["Player.frameScale"].widget.dfThumb.path and S.entries["Player.textShow"].widget.dfCheck)
        assert(S.entries["Player.frameScale"].desc:GetText()==DFUI.L("框架大小"))
        assert(S:DisplayValue("Player","frameScale",1)=="100%")
        assert(S:DisplayValue("Target","frameScale",1)=="100%")
        assert(S:DisplayValue("Bars","mainBarScale",.85)=="85%")
        assert(S:DisplayValue("Raid","rangeAlpha",48)=="48%")
        assert(S:DisplayValue("Map","alphaShadow",.3)=="30%")
        assert(S.entries["Player.textShow"].desc:GetText()==S:Title(S.entries["Player.textShow"]))
        local color=S.entries["Player.playerColor"].widget
        assert(color.dfChip and color.dfChip:IsShown() and not color:IsShown() and not color.dfSteps[1]:IsShown())
        fire(color.dfChip,"OnEnter")
        assert(color.dfChip.borderColor[2]==.82 and color.dfRowGlow:IsShown())
        fire(color.dfChip,"OnLeave")
        assert(color.dfChip.borderColor[2]==1 and not color.dfRowGlow:IsShown())
        fire(color.dfChip,"OnClick")
        assert(color:IsShown() and color.dfSteps[1]:IsShown() and color.x+color.w+65<=color.parent.w)
        fire(color.dfChip,"OnClick")
        assert(not color:IsShown() and not color.dfSteps[2]:IsShown())
        fire(sample.toggle,"OnClick")
        assert(not sample.shown and base.titleFrame.w==920)
        fire(S.edit,"OnEditFocusGained")
        assert(not S.panel:IsShown())
        S.edit:SetText("Player.frameScale")
        fire(S.edit,"OnTextChanged")
        assert(S.panel:IsShown() and S.panel.w==base.mainFrame.w-20)
        fire(S.edit,"OnEscapePressed")
        fire(sample.toggle,"OnClick")
        assert(sample.pageSide and base.titleFrame.w==1150)
        assert(DFUI.gui.Workspace.SameSnapshot(db,DFUI.tempDB))
        local initial=color:GetValue()
        shift=true
        arg1=1
        fire(color.dfChip,"OnMouseWheel")
        assert(color:GetValue()==initial+1 and color.dfChip.fill.rgb[2]==DFUI.tempDB.Player.playerColor[2])
        arg1=-1
        fire(color.dfChip,"OnMouseWheel")
        shift=false
        -- Choosing the old RGB manually keeps the personal override.
        local gui=db["GUI-Dragonflight"]
        gui.globalLookOverrides=gui.globalLookOverrides or {}
        gui.globalLookOverrides["Player.playerColor"]=true
        assert(DFUI.gui.Workspace.SameSnapshot(db,DFUI.tempDB))
        for _,key in ipairs({"frameScale","eliteBorder"}) do
            local w=S.entries["Player."..key].widget
            local value=DFUI.tempDB.Player[key]
            assert(w.dfSteps and not w.isDisabled)
            fire(w,"OnEnter")
            assert(w.dfRowGlow:IsShown())
            fire(w,"OnLeave")
            assert(not w.dfRowGlow:IsShown())
            for i=1,2 do
                if w.dfItems then
                    w:RefreshChoice(w.dfItems[i==1 and 1 or table.getn(w.dfItems)])
                    fire(w,"OnClick")
                    local marked=0
                    for _,entry in ipairs(frames) do
                        if entry.parent==w.popup and entry.itemText and entry.dfMenuCheck:IsShown() then
                            assert(entry.itemText==w.selectedValue)
                            marked=marked+1
                        end
                    end
                    assert(marked==1)
                    DFUI.tools.CloseDropDown()
                else
                    local low,high=w:GetMinMaxValues()
                    w:RefreshValue(i==1 and low or high)
                end
                assert(w.dfSteps[i].disabled and w.dfSteps[i]:GetAlpha()==.5)
                assert(not w.dfSteps[3-i].disabled)
                fire(w.dfSteps[i],"OnClick")
                assert(DFUI.tempDB.Player[key]==value)
            end
            S:Sync(S.entries["Player."..key])
            w.isDisabled=true
            fire(w.dfSteps[2],"OnClick")
            assert(DFUI.tempDB.Player[key]==value)
            w.isDisabled=nil
            fire(w.dfSteps[2],"OnClick")
            assert(DFUI.tempDB.Player[key]~=value)
            fire(w.dfSteps[1],"OnClick")
            assert(DFUI.tempDB.Player[key]==value)
        end
        S:RestoreHistory(original)
        base:OpenConfig(10)
        log("PASS: public filters, keyboard search, both window widths and guarded step buttons")
    end
    S:Shortcut("Chat","history",true)
    local before=writes
    click("Chat.history",false)
    assert(S.confirm:IsShown() and controls["Chat.history"]:GetChecked() and DFUI.tempDB.Chat.history)
    fire(S.confirm.no,"OnClick")
    assert(not S.panel:IsShown() and writes==before and DFUI.tempDB.Chat.history)
    click("Chat.history",false)
    fire(S.edit,"OnEscapePressed")
    assert(not S.confirm.pending and DFUI.tempDB.Chat.history and writes==before)
    click("Chat.history",false)
    local db=DFUI.tempDB
    DFUI.tempDB=DFUI.Tweaks.Clone(db)
    fire(S.confirm.yes,"OnClick")
    assert(DFUI.tempDB.Chat.history and writes==before)
    DFUI.tempDB=db
    click("Chat.history",false)
    fire(S.confirm.yes,"OnClick")
    assert(not DFUI.tempDB.Chat.history and not controls["Chat.history"]:GetChecked())
    local scheme=controls["Colors.colorScheme"]
    local saved=DFUI.tempDB.Colors.colorScheme
    scheme:StepChoice(1)
    assert(S.confirm:IsShown() and DFUI.tempDB.Colors.colorScheme==saved and scheme.selectedValue==saved)
    fire(S.confirm.no,"OnClick")
    assert(DFUI.tempDB.Colors.colorScheme==saved)
    scheme:StepChoice(1)
    fire(S.confirm.yes,"OnClick")
    assert(DFUI.tempDB.Colors.colorScheme~=saved and scheme.selectedValue==DFUI.tempDB.Colors.colorScheme)
    S:Shortcut("Colors","colorScheme",saved)
    S:RestoreHistory(original)
    log("PASS: direct confirmation, cancellation, escape, stale profile and preset selection")

    local function toggles(m,key,children)
        local parent=m.."."..key
        local old=DFUI.tempDB[m][key]
        for name in string.gfind(children,"%S+") do
            local id=m.."."..name
            local v=DFUI.tempDB[m][name]
            click(parent,false)
            assert(controls[id].isDisabled and S:Reason(S.entries[id]),id)
            click(parent,true)
            assert(not controls[id].isDisabled and DFUI.tempDB[m][name]==v,id)
        end
        click(parent,old)
    end
    toggles("Xprep","showRepText","hoverRep showRepOnGain repBarTextSize")
    toggles("Xprep","showXpText","hoverXP xpBarTextSize")
    toggles("Xprep","showXpBar","showXpText")
    for _,bar in ipairs({"One","Two","Three","Four"}) do
        local key="multiBar"..bar
        toggles("Bars",key.."Show",key.."Scale "..key.."Spacing "..key.."Alpha "..key.."Grid")
    end
    toggles("Bars","showGryphoon","altGryphoon flipGryphoon gryphoonScale gryphoonX gryphoonY gryphoonAlpha")
    toggles("Bars","pagingShow","pagingSwap pagingX pagingScale")
    toggles("Bars","hotkeyShow","hotkeyColour hotkeyScale hotkeyX hotkeyY")
    toggles("Bars","macroShow","macroColour macroScale macroX macroY")
    -- 字体由快捷键和宏名共用，关闭其中一项时仍可调整。
    click("Bars.hotkeyShow",false)
    assert(not controls["Bars.hotkeyFont"].isDisabled)
    click("Bars.hotkeyShow",true)
    -- 长条底板只在单行布局出现；血球偏移在两个球都保存过位置后不起作用。
    do
        local grid,saved=DFUI.tempDB.Bars.mainBarGrid,DFUI_FRAMEPOS
        S:Shortcut("Bars","mainBarGrid",2)
        assert(controls["Bars.mainBarBG"].isDisabled and S:Prerequisite(S.entries["Bars.mainBarBG"])=="Bars.mainBarGrid")
        S:Shortcut("Bars","mainBarGrid",1)
        assert(not controls["Bars.mainBarBG"].isDisabled)
        S:Shortcut("Bars","mainBarGrid",grid)
        DFUI_FRAMEPOS={DFUI_HealthOrb={}}
        assert(not S:ModeReason("Orbs","orbXOffset"))
        DFUI_FRAMEPOS.DFUI_ManaOrb={}
        assert(S:ModeReason("Orbs","orbXOffset") and S:ModeReason("Orbs","orbYOffset"))
        assert(not S:ModeReason("Orbs","orbScale"))
        DFUI_FRAMEPOS=saved
    end
    toggles("Chat","chatTimestamps","timestampFormat timestampBrackets chatTimestampColor")
    toggles("Map","showTopPanel","headerBelow")
    toggles("Map","mapTime","timeSize timeX timeY timeFormat12h")
    toggles("Ui","lowHpWarn","lowHpThreshold")
    toggles("Cooldowns","showText","fontSize minDuration lastSecondTenths")
    toggles("WorldMap","reveal","markers")
    local mode=DFUI.tempDB.Auras.buffBarMode
    for _,v in ipairs({"Disabled","Default","Buff Bar"}) do
        S:Shortcut("Auras","buffBarMode",v)
        local n=0
        for id,w in pairs(controls) do
            if string.find(id,"^Auras%.buffBar") and id~="Auras.buffBarMode" then
                assert(w.isDisabled==(v~="Buff Bar"),id)
                n=n+1
            end
        end
        assert(n==12)
    end
    S:Shortcut("Auras","buffBarMode",mode)
    local palette=DFUI.tempDB.Colors.statusTextMode
    for _,v in ipairs({"生命渐变与资源色","原样"}) do
        S:Shortcut("Colors","statusTextMode",v)
        for _,id in ipairs({"Player.textColoringHealth","Player.textColoringResource","Target.textColoringHealth","Target.textColoringResource"}) do
            assert(controls[id].isDisabled==(v=="生命渐变与资源色"),id)
        end
    end
    S:Shortcut("Colors","statusTextMode",palette)
    log("PASS: derived states, mode changes and preservation of inactive settings")

    for _,id in ipairs({"Cast.textAlign","Cast.setFillDirection","Nameplates.renderMode","Auras.buffBarMode","Player.eliteBorder"}) do
        local r=S.entries[id]
        local w=r.widget
        local initial=S:Values(r)
        for _,item in ipairs(DFUI.defaults[r.m][r.k][3]) do
            w:StepChoice(1)
            assert(w.selectedValue==S:Values(r) and w.text:GetText()==w.choiceLabel(w.selectedValue),id)
        end
        assert(S:Values(r)==initial,id)
    end
    assert(S:Find("自动投骰")[1].id=="Assist.autoRoll")
    assert(S:Find("自动 Roll")[1].id=="Assist.autoRoll")
    has("制造","TradeSkill.enabled")
    has("鼠标提示","Tooltip.enabled")
    has("背包搜索","Items.bagSearch")
    has("自动出售","Assist.autoSell")
    has("伤害统计","Meter.enabled")
    has("最小显示时长","Cooldowns.minDuration")
    has("冷却小数","Cooldowns.lastSecondTenths")
    has("自动切换姿态","Assist.autoStance")
    assert(S.entries["Ui.showPlates"].tab==9)
    assert(S.entries["Chat.timestampFormat"].group==S.entries["Chat.chatTimestamps"].group)
    for _,key in ipairs({"rollGray","rollGreen","rollBlue","rollEpic","targetArrowStyle"}) do
        local w=S.entries["Assist."..key].widget
        local initial=DFUI.tempDB.Assist[key]
        local n=key=="targetArrowStyle" and table.getn(DFUI.Assist.TargetArrowStyles) or 4
        for i=1,n do
            local previous=DFUI.tempDB.Assist[key]
            w:StepChoice(1)
            assert(previous~=DFUI.tempDB.Assist[key] and tostring(DFUI.tempDB.Assist[key])==w.selectedValue,key)
        end
        assert(DFUI.tempDB.Assist[key]==initial)
    end
    for i,layout in ipairs(DFUI.BarLayouts) do
        assert(S:DisplayValue("Bars","mainBarGrid",i)==layout.rows.."×"..layout.cols)
    end
    assert(S:DisplayValue("Orbs","lowHealthAlert",.25)=="25%")
    assert(S:DisplayValue("Loot","glow_threshold",4)==DFUI.L("史诗"))
    assert(S:DisplayValue("Loot","hold_time",.5)=="0.5 "..DFUI.L("秒"))
    assert(S:DisplayValue("Loot","fade_time",.3)=="0.3 "..DFUI.L("秒"))
    assert(controls["Chat.history"].hit[1]<0 and S.entries["Assist.autoRoll"].widget.hit[2]<0)
    log("PASS: legacy terms, search aliases, hit areas, grid/quality labels and all assist selector values")
end
publicEntryTests()
do
    local N=DFUI.Tweaks
    local oldBags,oldTips,oldPlates,oldOwners=Bagshui,DFUI.ItemInfo.externalTips,ShaguPlates,N.external
    local oldTweaks,oldConfig=ShaguTweaks,ShaguTweaks_config
    local oldPf,oldPrat=pfUI,Prat
    local before=writes
    assert(not next(S:Find("冲突")))
    pfUI,Prat={nameplates={}},{}
    assert(string.find(S:Conflict(S.entries["Ui.showPlates"]),"pfUI"))
    assert(not S:Conflict(S.entries["Assist.uiTargetArrow"]) and not S:Conflict(S.entries["Assist.targetArrowStyle"]))
    has("冲突 Prat","Chat.playerColors")
    assert(string.find(S:Conflict(S.entries["Chat.showLevels"]),"Prat"))
    Bagshui,DFUI.ItemInfo.externalTips,ShaguPlates={},true,{}
    ShaguTweaks,ShaguTweaks_config={mods={}},{}
    for id,src in ipairs(N.sources) do
        ShaguTweaks.mods[src[1]]=true
        ShaguTweaks_config[src[1]]=0
    end
    for _,id in ipairs({16,23,45,47,50}) do ShaguTweaks_config[N.sources[id][1]]=1 end
    N:CheckOwners()
    S:Open("")
    fire(S.conflictButton,"OnClick")
    S:Refresh()
    assert(S.edit:GetText()==DFUI.L("接管") and S.rows[1].path.rgb[1]==1)
    local found={}
    for _,r in ipairs(S.results) do
        assert(r.m~="full" and S:Conflict(r),r.id)
        found[r.id]=true
    end
    for _,id in ipairs({"Bags.inventoryMode","Bags.inventoryScale","Items.bagSearch","Assist.autoBag",
        "Items.itemDetails","Items.stockDetails","Items.professionDetails","Nameplates.renderMode","Ui.showPlates",
        "TargetCast.showBar","Assist.autoStand","WorldMap.markers","Chat.history","Raid.width"}) do
        assert(found[id],id)
    end
    for _,id in ipairs({"Bags.rememberStock","Items.vendorPrice","Items.sellJunkButton","Assist.autoSell","Assist.autoStance"}) do
        assert(not found[id],id)
    end
    has("冲突 bagshui","Assist.autoBag")
    has("接管 bagshui","Bags.inventoryMode")
    S:Jump(S.entries["Bags.inventoryMode"])
    assert(string.find(S.entries["Bags.inventoryMode"].desc:GetText(),string.format(DFUI.L("%s 接管"),"Bagshui"),1,true))
    has("s_itemtip","Items.itemDetails")
    has("ShaguPlates","Ui.showPlates")
    has("冲突 ShaguPlates","Assist.uiTargetArrow")
    has("冲突 ShaguPlates","Assist.targetArrowStyle")
    has("ShaguTweaks-extras","Chat.history")
    has("full.nameplates.width","full.nameplates.width")
    S:Open("Bags.rememberStock")
    assert(S.rows[1].path.rgb[1]~=1)
    for _,id in ipairs({"Raid.enabled","Assist.autoBag","Assist.targetArrowStyle","Bags.inventoryScale","Items.itemDetails","Bags.inventoryMode"}) do
        local r=S.entries[id]
        local w=r.widget
        local click=w:GetScript("OnClick")
        S:Jump(r)
        assert(r.band:IsShown() and r.stripe:IsShown() and r.band:GetHeight()>0,id)
        if w.labelLimit then assert(r.band:GetWidth()<=w.labelLimit+26) end
        local band,enter=r.band,w:GetScript("OnEnter")
        base:OpenConfig()
        assert(r.band==band and w:GetScript("OnEnter")==enter and w:GetScript("OnClick")==click)
        fire(w,"OnEnter")
        assert(GameTooltip:IsOwned(w) and GameTooltip:GetText()==S:Reason(r),id)
        fire(w,"OnLeave")
        assert(not GameTooltip:IsOwned(w))
    end
    Bagshui,DFUI.ItemInfo.externalTips,ShaguPlates,N.external=oldBags,oldTips,oldPlates,oldOwners
    ShaguTweaks,ShaguTweaks_config=oldTweaks,oldConfig
    pfUI,Prat=oldPf,oldPrat
    base:OpenConfig()
    assert(not S.entries["Bags.inventoryMode"].band:IsShown())
    S:Jump(S.entries["Bags.inventoryMode"])
    assert(not string.find(S.entries["Bags.inventoryMode"].desc:GetText(),string.format(DFUI.L("%s 接管"),"Bagshui"),1,true))
    assert(not next(S:Find("冲突")) and writes==before)
    for _,r in pairs(S.entries) do
        if r.band then
            base:SelectTab(r.tab)
            assert(not r.band:IsShown() and not r.stripe:IsShown(),r.id)
        end
    end
    log("PASS: external owners, conflict search, hover, safe controls and clearing highlights without writes")
end
local function raidOptionsTests()
    local N,card=DFUI.Tweaks,S.raidCard
    local old,config,owners,dialog=ShaguTweaks,ShaguTweaks_config,N.external,AdvancedSettingsGUI
    local history=S:HistoryCopy()
    local enabled=DFUI.tempDB.Raid.enabled
    card:Select("小队与交互")
    local top=S.entries["Raid.width"].top
    local child=base.scrollChildren[5]
    local height=child:GetHeight()
    local function toggle(cb)
        cb:SetChecked(not cb:GetChecked())
        fire(cb,"OnClick")
    end
    local function checkDock()
        local p=DFUI.gui.Samples
        p:Close()
        local before=DFUI:ProfileSnapshot()
        local count=writes
        base:OpenConfig(5)
        local dock=assert(p.raidDock)
        assert(p.shown and p.docked and p.kind=="Raid" and p.mode==3)
        assert(dock:IsShown() and p.resize:IsShown() and not p.previous:IsShown())
        assert(p.panel.parent==base.mainFrame and p.panel.anchor=="TOPRIGHT" and p.panel:GetWidth()==424)
        local panelLeft=base.mainFrame:GetWidth()+p.panel.x-p.panel:GetWidth()
        assert(panelLeft>base.mainFrame:GetWidth()+base.scrollFrame.x+30 and base.scrollFrame:GetHeight()==530)
        assert(child:GetWidth()==406 and card.presets:GetWidth()==396 and not card.tabs.preview)
        for _,panel in pairs(card.panels) do
            assert(panel.x+panel:GetWidth()<=child:GetWidth() and panel:GetWidth()==396)
        end
        for _,r in pairs(S.entries) do
            if r.raidPage then
                local w=r.widget
                local right=w.parent:GetWidth()+w.x
                assert(right<=396 and right-w:GetWidth()>=0,r.id)
                if w.hit then
                    assert(right-w:GetWidth()+w.hit[1]>=0 and right-w.hit[2]<=396,r.id)
                end
            end
        end
        local function status(value)
            for i=1,p.nf do
                if string.find(p.texts[i]:GetText(),DFUI.L(value),1,true) then return true end
            end
        end
        -- A member is dead ("Dead"). "Deaths" belongs to the meter.
        local dead=GetLocale()=="zhCN" and "死亡" or "阵亡"
        assert(status("离线") and status(dead))
        toggle(dock.combat)
        assert(p.raidCalm and not status("离线") and not status(dead) and not status("+540"))
        toggle(dock.combat)
        assert(status("离线") and not p.canvas:GetScript("OnUpdate"))
        fire(p.pageDock.buttons[2],"OnClick")
        fire(card.tabs.more,"OnClick")
        base:SyncScrollRange(500)
        assert(p.mode==2 and p.panel.anchor=="TOPRIGHT" and p.panel.y==-70)
        fire(p.toggle,"OnClick")
        assert(not p.shown and not p.docked and not dock:IsShown() and child:GetWidth()==800)
        assert(base.scrollFrame.x==-54 and card.page=="团队布局")
        fire(p.toggle,"OnClick")
        assert(p.mode==2 and p.docked and p.raidDock==dock)
        base.mainFrame:Hide()
        assert(not p.shown and not p.docked)
        base:OpenConfig()
        assert(p.docked and p.mode==2)
        base:SelectTab(14)
        assert(p.shown and p.kind=="Unit" and not p.docked and not dock:IsShown() and base.scrollFrame.x==-414)
        base:SelectTab(5)
        fire(p.toggle,"OnClick")
        assert(p.toggle.text:GetText()==DFUI.L("展开预览") and not p.shown)
        base:SelectTab(14)
        base:SelectTab(5)
        assert(not p.shown and p.toggle:IsShown(),"ordinary tab switch should preserve collapse")
        base:SelectTab(14)
        assert(p.shown and p.kind=="Unit")
        base:SelectTab(5)
        fire(p.toggle,"OnClick")
        assert(p.shown and p.docked and p.toggle.text:GetText()==DFUI.L("收起预览"),"explicit raid preview should reopen the dock")
        assert(p.mode==2,"explicit raid preview lost party size")
        fire(p.toggle,"OnClick")
        base.mainFrame:Hide()
        fire(p.toggle,"OnClick")
        assert(base.mainFrame:IsShown() and p.shown and p.docked and p.mode==2,"restore folded raid preview from title")
        log("PASS: folded raid preview, explicit reopen after switching tabs and minimized window")
        fire(card.tabs["小队与交互"],"OnClick")
        fire(p.pageDock.buttons[3],"OnClick")
        assert(writes==count and DFUI.gui.Workspace.SameSnapshot(before,DFUI:ProfileSnapshot()))
        log("PASS: right raid preview, fixed while scrolling, combat toggle, collapse, reopen and tab isolation")
    end
    checkDock()
    base:SelectTab(5)
    toggle(card.master)
    assert(DFUI.tempDB.Raid.enabled~=enabled and controls["Raid.enabled"]:GetChecked()==card.master:GetChecked())
    click("Raid.enabled",enabled)
    assert((card.master:GetChecked() and true or false)==enabled)
    S:RestoreHistory(history)
    local before=writes
    ShaguTweaks,ShaguTweaks_config={mods={},T={}},{other=1}
    local keys={}
    for id=50,59 do
        local src=N.sources[id]
        local title=src[GetLocale()=="zhCN" and 2 or 1]
        keys[id]=title
        ShaguTweaks.T[src[1]]=title
        ShaguTweaks.mods[title]={description=src[1]}
        ShaguTweaks_config[title]=(id==51 or id==52 or id==58) and 0 or 1
    end
    N:CheckOwners()
    base:OpenConfig(5)
    assert(card.extra:IsShown() and card.checks[50].disabled)
    assert(card.page=="Shagu" and not card.presets:IsShown() and child:GetHeight()<530)
    assert(DFUI.gui.Samples.docked and string.find(DFUI.gui.Samples.pageDock.title:GetText(),DFUI.L("DFUI 模拟预览"),1,true))
    assert(not card.master:IsShown() and not card.review:IsShown() and not card.reset:IsShown())
    assert(S.entries["Raid.width"].top==top and card.tabs.manage:IsShown() and card.tabs.try:IsShown())
    assert(not card.tabs.Shagu:IsShown() and not card.tabs.more:IsShown())
    local gui=CreateFrame("Frame")
    AdvancedSettingsGUI=gui
    gui:Hide()
    gui.entries,gui.okay,gui.load={},{},noop
    function gui:Show()
        self.hidden=false
        for id,title in pairs(keys) do
            local b=CreateFrame("CheckButton",nil,self)
            b:SetChecked(ShaguTweaks_config[title]==1)
            function b:Click() self:SetChecked(not self:GetChecked()) end
            self.entries[title]=b
        end
    end
    base:OpenConfig(5)
    for id=50,59 do
        local cb=card.checks[id]
        assert(not cb.disabled and cb.title==keys[id] and (cb:GetChecked() and 1 or 0)==ShaguTweaks_config[cb.title])
    end
    toggle(card.checks[58])
    toggle(card.checks[50])
    assert(card.review:IsShown() and card.reset:IsShown())
    assert(card.review.disabled)
    fire(card.reset,"OnClick")
    assert(card.checks[50]:GetChecked() and not card.checks[58]:GetChecked() and not next(card.pending))
    toggle(card.checks[51])
    toggle(card.checks[53])
    fire(card.tabs.try,"OnClick")
    assert(card.presets:IsShown() and DFUI.gui.Samples.shown and card.tabs.more:IsShown())
    DFUI.gui.Samples:Close()
    fire(card.tabs.more,"OnClick")
    assert(card.tabs["团队指示器"]:IsShown())
    fire(card.tabs["团队指示器"],"OnClick")
    assert(not card.extra:IsShown() and card.panels["团队指示器"]:IsShown())
    assert(card.pending[51]==1 and string.find(card.tabs.Shagu.text:GetText(),"*",1,true))
    fire(card.tabs["小队与交互"],"OnClick")
    fire(card.tabs.manage,"OnClick")
    assert(card.tabs.Shagu:IsShown() and card.importShagu:IsShown())
    fire(card.tabs.Shagu,"OnClick")
    base:SelectTab(4)
    base:SelectTab(5)
    assert(not card.review.disabled and card.pending[51]==1 and card.pending[53]==0)
    fire(card.review,"OnClick")
    assert(gui:IsShown() and gui.entries[keys[51]]:GetChecked() and not gui.entries[keys[53]]:GetChecked())
    assert(ShaguTweaks_config[keys[51]]==0 and ShaguTweaks_config[keys[53]]==1 and ShaguTweaks_config.other==1)
    gui:Hide()
    base:OpenConfig(5)
    assert(not card.checks[51]:GetChecked() and card.checks[53]:GetChecked() and not next(card.pending))
    -- The same six child switches remain saved when the user turns off Extras.
    local oldGrid=NotGrid
    local prediction=S.entries["Raid.prediction"]
    assert(S:Conflict(prediction) and not prediction.band and string.find(card.note:GetText(),"ShaguTweaks",1,true))
    ShaguTweaks_config[keys[50]]=0
    N:CheckOwners()
    base:OpenConfig(5)
    assert(not S:Conflict(prediction) and not next(S:Find("冲突 Raid.")) and card.presets:IsShown())
    for _,id in ipairs({53,54,55,56,57,59}) do
        assert(card.checks[id]:GetChecked() and N:Own(id) and ShaguTweaks_config[keys[id]]==1)
    end
    NotGrid={Container={},UnitFrames={raid1={}}}
    N:CheckOwners()
    base:OpenConfig(5)
    has("冲突 NotGrid","Raid.prediction")
    assert(string.find(card.note:GetText(),"NotGrid") and card.panels.manage:IsShown() and card.importGrid:IsShown())
    assert(DFUI.gui.Samples.docked and not card.presets:IsShown())
    local gridSettings,width=NotGridOptions,UIParent.GetWidth
    function UIParent:GetWidth() return 1280 end
    local original=DFUI:ProfileSnapshot()
    NotGridOptions={unitwidth=original.Raid.width==90 and 80 or 90}
    fire(card.importGrid,"OnClick")
    local sheet=assert(N.gridDialog)
    assert(sheet:IsShown() and not sheet.apply:IsShown() and not sheet.copy:IsShown() and sheet.saveGrid.disabled)
    fire(sheet.lines[1].button,"OnClick")
    assert(not sheet.saveGrid.disabled)
    fire(sheet.saveGrid,"OnClick")
    assert(not sheet.plan.saved and string.find(sheet.status:GetText(),DFUI.L("再点确认"),1,true))
    fire(sheet.back,"OnClick")
    assert(not sheet.plan and not sheet:IsShown())
    fire(card.importGrid,"OnClick")
    fire(sheet.lines[1].button,"OnClick")
    fire(sheet.saveGrid,"OnClick")
    fire(sheet.saveGrid,"OnClick")
    local copy=assert(sheet.plan.saved)
    assert(DFUI_PROFILES[copy].Raid.width==NotGridOptions.unitwidth and not sheet.saveGrid:IsShown())
    assert(DFUI.gui.Workspace.SameSnapshot(original,DFUI:ProfileSnapshot()))
    fire(sheet.back,"OnClick")
    assert(DFUI:DeleteProfile(copy))
    NotGridOptions,UIParent.GetWidth=gridSettings,width
    log("PASS: NotGrid dialog, cancel, explicit confirmation, new profile only")
    fire(card.tabs.Shagu,"OnClick")
    toggle(card.checks[50])
    assert(card.review.disabled and string.find(card.hint:GetText(),"NotGrid"))
    fire(card.reset,"OnClick")
    ShaguTweaks_config[keys[50]]=1
    N:CheckOwners()
    base:OpenConfig(5)
    has("冲突 NotGrid ShaguTweaks","Raid.width")
    assert(string.find(card.note:GetText(),DFUI.L("Shagu 与 NotGrid 同时启用，DFUI 暂停"),1,true))
    assert(card.panels.manage:IsShown())
    fire(card.tabs.Shagu,"OnClick")
    toggle(card.checks[50])
    assert(not card.review.disabled and card.pending[50]==0)
    fire(card.reset,"OnClick")
    NotGrid=oldGrid
    ShaguTweaks,ShaguTweaks_config,N.external,AdvancedSettingsGUI=old,config,owners,dialog
    base:OpenConfig(5)
    assert(not card.extra:IsShown() and child:GetHeight()==height and S.entries["Raid.width"].top==top)
    assert(not card.tabs.Shagu:IsShown() and card.presets:IsShown() and card.master:IsShown() and child:GetHeight()<=645)
    assert(not card.tabs.manage:IsShown() and not card.tabs["团队布局"]:IsShown())
    assert(writes==before)
    local partyMode=DFUI.tempDB.Raid.partyMode
    click("Raid.partyMode",false)
    assert(not controls["Raid.pets"]:IsShown())
    local petTip=assert(S.elements.controls["Raid.pets"].reason)
    assert(not petTip:IsShown(),"hidden pet row still has a mouse target")
    S:Jump(S.entries["Raid.pets"])
    assert(controls["Raid.pets"]:IsShown() and controls["Raid.pets"].isDisabled)
    assert(petTip:IsShown(),"search should expose the pet dependency")
    fire(card.tabs.more,"OnClick")
    fire(card.tabs["小队与交互"],"OnClick")
    assert(not petTip:IsShown())
    click("Raid.partyMode",true)
    assert(controls["Raid.pets"]:IsShown() and not controls["Raid.pets"].isDisabled)
    click("Raid.partyMode",partyMode)
    for mode=1,3 do
        fire(DFUI.gui.Samples.pageDock.buttons[mode],"OnClick")
        assert(DFUI.gui.Samples.kind=="Raid" and DFUI.gui.Samples.mode==mode)
    end
    DFUI.gui.Samples:Close()
    log("PASS: raid tab, disabled profiles, late Extras, 10 localized switches, draft, review, cancel and scroll bounds")
    local profile,original=DFUI_PROFILES.Default,DFUI.tempDB.Raid
    local d=N.Clone(original)
    DFUI.tempDB.Raid=d
    d.width,d.height,d.rows,d.compact=77,36,15,false
    local P=DFUI.gui.Samples
    local wasOpen=P.shown
    base:OpenConfig(5)
    local quick=card.quick
    local oldPower,oldHeads,oldPrediction=d.hidePower,d.headers,d.prediction
    quick.width:SetValue(81)
    assert(d.width==81 and controls["Raid.width"]:GetValue()==81 and string.find(P.caption:GetText(),"81 × 36"))
    S:Shortcut("Raid","width",77)
    assert(quick.width:GetValue()==77)
    toggle(quick.hidePower)
    assert(d.hidePower~=oldPower and (not quick.hidePower:GetChecked())==d.hidePower)
    toggle(quick.hidePower)
    local unchanged=writes
    fire(card.healer,"OnClick")
    quick.height:SetValue(50)
    quick.gap:SetValue(3)
    toggle(quick.headers)
    toggle(quick.prediction)
    assert(card.draft.height==50 and card.draft.gap==3 and string.find(P.caption:GetText(),"52 × 50"))
    assert(card.draft.headers~=oldHeads and card.draft.prediction~=oldPrediction)
    assert(writes==unchanged and d.height==36 and d.headers==oldHeads)
    fire(card.apply,"OnClick")
    assert(d.height==50 and d.gap==3 and d.headers~=oldHeads and d.prediction~=oldPrediction)
    fire(card.revert,"OnClick")
    assert(d.headers==oldHeads and d.prediction==oldPrediction and d.height==36 and quick.height:GetValue()==36)
    fire(card.compact,"OnClick")
    assert(quick.height.isDisabled and quick.height:GetValue()==12 and quick.hidePower.isDisabled)
    assert(quick.height.mouseEnabled==false and quick.width.mouseEnabled and quick.gap.mouseEnabled)
    local beforeHeight=card.draft.height
    local savedShift,savedDelta=IsShiftKeyDown,arg1
    IsShiftKeyDown=function() return true end
    arg1=1
    fire(quick.height,"OnMouseWheel")
    IsShiftKeyDown,arg1=savedShift,savedDelta
    assert(quick.height:GetValue()==12 and card.draft.height==beforeHeight and d.height==36)
    fire(card.revert,"OnClick")
    assert(quick.height.mouseEnabled and not quick.height.isDisabled and quick.height:GetValue()==36)
    log("PASS: raid quick controls, mirrored values, draft editing, apply, undo and compact locks")
    d.powerSide,d.powerSize,d.smartCenter="右侧",6,true
    fire(card.classic,"OnClick")
    assert(card.draft.powerSide=="底部" and card.draft.powerSize==4 and not card.draft.smartCenter,
        "classic preview retained custom resource layout")
    assert(d.powerSide=="右侧" and d.powerSize==6 and d.smartCenter)
    fire(card.apply,"OnClick")
    assert(d.powerSide=="底部" and d.powerSize==4 and not d.smartCenter)
    S:Shortcut("Raid","powerSize",5)
    fire(card.revert,"OnClick")
    assert(d.powerSide=="右侧" and d.powerSize==5 and d.smartCenter and d.width==77)
    log("PASS: classic resource defaults, manual overrides, undo and hidden pet hit area")
    local oldSkin=d.dragon
    fire(card.dragon,"OnClick")
    assert(card.draft.dragon and card.draft.width==72 and card.draft.height==36 and card.draft.powerSize==8)
    assert(card.draft.rows==5 and card.draft.gap==0 and d.width==77 and d.powerSize==5)
    fire(card.apply,"OnClick")
    assert(d.dragon and d.width==72 and d.height==36 and d.gap==0 and d.powerSize==8)
    fire(card.revert,"OnClick")
    assert(d.dragon==oldSkin and d.width==77 and d.powerSide=="右侧" and d.powerSize==5)
    log("PASS: 10.1 preview, apply and selective undo")
    local initial=writes
    fire(card.healer,"OnClick")
    assert(card.draft and card.draft.vertical and P.shown and P.kind=="Raid" and P.mode==3)
    assert(card.apply:IsShown() and card.revert:IsShown())
    fire(P.pageDock.buttons[1],"OnClick")
    assert(card.draft and card.presets:IsShown() and P.mode==1)
    assert(writes==initial and d.width==77 and string.find(P.caption:GetText(),DFUI.L("预设未应用")))
    fire(card.revert,"OnClick")
    assert(not card.draft and d.width==77 and writes==initial)
    assert(not card.apply:IsShown() and not card.revert:IsShown())
    fire(card.healer,"OnClick")
    fire(card.apply,"OnClick")
    assert(d.width==52 and d.height==52 and d.vertical and d.hidePower and d.deficit==90 and d.lowMana==20)
    assert(controls["Raid.powerSide"].isDisabled and controls["Raid.powerSize"].isDisabled)
    S:Shortcut("Raid","width",80)
    fire(card.revert,"OnClick")
    assert(d.width==80 and d.height==36 and d.rows==15 and d.vertical==original.vertical)
    fire(card.compact,"OnClick")
    fire(card.apply,"OnClick")
    assert(d.compact and d.height==36 and d.rows==15)
    assert(controls["Raid.hidePower"].isDisabled and controls["Raid.powerSide"].isDisabled)
    fire(card.revert,"OnClick")
    assert(not d.compact)
    fire(card.custom,"OnClick")
    assert(S.selected==S.entries["Raid.width"])
    assert(card.page=="团队布局" and card.panels["团队布局"]:IsShown() and not card.presets:IsShown())
    do
        local entry=S.entries["Raid.buffLayout"]
        S:Jump(entry)
        assert(card.page=="团队指示器" and card.tabs[card.page].text:GetText()==DFUI.L("状态"),entry.path)
        assert(string.find(entry.path,"更多设置 / 状态",1,true),entry.path)
        click("Raid.buffs",true)
        local widget=controls["Raid.buffLayout"]
        assert(not widget.isDisabled)
        S:Write("Raid","buffLayout","姓名优先")
        assert(P.editKey=="buffLayout" and P.kind=="Raid","automatic preview did not follow the actual control")
        assert(string.find(P.caption:GetText(),DFUI.L("姓名优先"),1,true),P.caption:GetText())
        click("Raid.buffs",false)
        assert(widget.isDisabled and d.buffLayout=="姓名优先")
        click("Raid.buffs",true)
        assert(not widget.isDisabled and roundtrip().Raid.buffLayout=="姓名优先")
        S:Write("Raid","buffLayout","完整优先")
        log("PASS: raid status page, preview policy, buff dependency and saved choice")
    end
    S:Jump(S.entries["Raid.trackSize"])
    local aura=card.panels["八向光环"]
    assert(card.page=="八向光环" and aura:IsShown() and not aura.editor:IsShown())
    local closed=child:GetHeight()
    click("Raid.tracking",true)
    assert(aura.editor:IsShown() and child:GetHeight()==closed+aura.editor:GetHeight())
    assert(table.getn(S.raidRules)==8)
    for i,row in ipairs(S.raidRules) do
        row.input:SetText(" 恢复 / 愈合"..i.." ")
        fire(row.input,"OnEnterPressed")
        toggle(row.missing)
        row.color:SetValue(2)
        fire(row.color,"OnValueChanged")
        assert(d["trackSpell"..i]=="恢复 / 愈合"..i and d["trackMissing"..i] and d["trackTint"..i][2]==.6)
        row.input:SetText("取消")
        fire(row.input,"OnEscapePressed")
        assert(row.input:GetText()==d["trackSpell"..i])
    end
    assert(not N:CheckValue("Raid","trackTint8",{1,2,0}) and not N:CheckValue("Raid","trackSpell8","|c"))
    local saved=roundtrip().Raid
    assert(saved.tracking and saved.trackMissing8 and saved.trackTint1[2]==.6 and saved.trackSpell7=="恢复 / 愈合7")
    assert(saved.width==80 and saved.enabled==original.enabled)
    click("Raid.tracking",false)
    assert(child:GetHeight()==closed and not aura.editor:IsShown() and d.trackSpell7==saved.trackSpell7)
    assert(base.currentScroll<=base.scrollRange)
    fire(card.tabs["小队与交互"],"OnClick")
    assert(card.presets:IsShown() and not aura:IsShown() and base.currentScroll==0)
    log("PASS: raid sections, provider routing, search, pending changes and collapsed aura editor")
    if not wasOpen then P:Toggle() end
    DFUI_PROFILES.Default,DFUI.tempDB.Raid=profile,original
    S:RestoreHistory(history)
    S.elements:UpdateHandler()
    assert(not card.draft and not card.undo and S.raidRules[1].input:GetText()==original.trackSpell1)
    log("PASS: raid layout draft, apply, selective undo, compact toggle, custom jump and eight aura rows round trip")
end
raidOptionsTests()
-- Use the tabs argument to run only the public entry. The default still exercises both.
if arg[4]=="tabs" then return end

local function workspaceTests()
    -- Exercise the optional workspace separately, without changing the public entry.
    function UIParent:GetWidth() return 1280 end
    function UIParent:GetHeight() return 720 end
    DFUI.gui.Workspace:Attach(base,base.homeControls)
    local W=assert(base.workspace)
    assert(W.placeholder.fontSize==S.edit.fontSize and W.placeholder.fontPath==S.edit.fontPath)
    local count,groups,n=0,0,0
    assert(W.current.name=="概览" and table.getn(W.names)==9)
    local initial=writes
    function DFUI:SetTempDBNoCallback(m,k,v) writes=writes+1 oldSetter(self,m,k,v) end
    local seen={}
    for _,spec in ipairs(DFUI.gui.SettingsGroups) do
        groups=groups+1
        for key in string.gfind(spec[4],"%S+") do
            assert(S.entries[key] and not seen[key],key)
            assert(W.routes[key].object.name==spec[2])
            seen[key]=true
            count=count+1
        end
    end
    for key in pairs(S.entries) do n=n+1 assert(seen[key],key) end
    assert(count==n and count==indexed and groups==109)
    do
        local id="Map.trackWaypoint"
        local route=assert(W.routes[id],id)
        assert(route.object.name=="小地图" and route.name=="按钮与扩展",id)
        local waypoint=assert(S.entries[id],id)
        has("追踪世界地图标点",id)
        local value=DFUI.tempDB.Map.trackWaypoint
        S:Jump(waypoint)
        assert(W.current==route.object and W.rows[id] and waypoint.widget:GetParent()==W.rows[id],id)
        assert(DFUI.tempDB.Map.trackWaypoint==value and writes==initial,id)
    end
    assert(not S.entries["Chat.quickBar"] and not S.entries["Chat.cycleChannels"])
    assert(W.routes["Chat.showLevels"].object.name=="聊天")
    for _,key in ipairs({"Chat.doubleClick","Chat.copyButton"}) do
        assert(W.routes[key].object.name=="聊天" and S.entries[key].group==S.entries["Chat.showLevels"].group)
    end
    local rec=S.entries["Auras.targetAuraSize"]
    local original=rec.widget:GetParent()
    local home=rec.widget.dfHome
    assert(home and home[2]==original and rec.widget.valueText)
    local offset=rec.widget.valueText.x
    S:Jump(rec)
    assert(W.current.name=="目标" and rec.widget:GetParent()==W.rows[rec.id])
    assert(base.scrollFrame.child==W.content)
    base:SelectTab(8)
    assert(W.current.name=="背包" and rec.widget:GetParent()==original)
    assert(rec.widget.anchor==home[1] and rec.widget.relative==home[2] and rec.widget.point==home[3])
    assert(rec.widget.x==home[4] and rec.widget.y==home[5] and rec.widget.valueText.x==offset)
    base:SelectTab(17)
    assert(W.current.name=="辅助功能")
    W:Open("档案")
    assert(base.scrollFrame.child==base.scrollChildren[3])
    for name in pairs(W.objects) do W:Open(name) end
    assert(initial==writes)
    S:Write("Nameplates","renderMode","full")
    DFUI_PlatesCharacter={config={}}
    DFUI.Plates:Login()
    local width=S.entries["full.nameplates.width"]
    assert(DFUI.Plates.active.config.width==86 and not S:Different(width) and not DFUI_PlatesCharacter.previous)
    -- Keep the legacy preview, imported styling and undo scenarios below.
    DFUI.Plates.active=nil
    DFUI_PlatesCharacter={config={dfui={plateLayout="legacyLayout"}}}
    DFUI.Plates:Login()
    assert(DFUI.Plates.active.config.width==120 and not S:Different(width))
    S:Jump(width)
    assert(W.current.name=="完整姓名板" and W.rows[width.id].input)
    local edit=W.rows[width.id].input
    edit:SetText("167") fire(edit,"OnEnterPressed")
    assert(DFUI.Plates.active.config.width==167 and edit:GetText()=="167")
    local before=writes
    for name,obj in pairs(W.objects) do
        local b=W.objectButtons[name] or W.buttons[name]
        assert(b and b.navTop and b:GetParent()==W.navScroll.child,name)
        fire(b,"OnClick")
        assert(W.current==obj and b.marker:IsShown() and W.objectTitle:GetText()==DFUI.L(name),name)
        assert(b.navTop>=W.navSlider:GetValue() and b.navTop+b:GetHeight()<=W.navSlider:GetValue()+W.navHeight,name)
    end
    assert(W.navMax>0 and W.titleBand.path and S.edit.x>W.back.x+W.back.w)
    assert(W.closeBtn.dfFace.path and W.headerHeight==base.titleFrame.h)
    for i=1,2 do
        for name,obj in pairs(W.objects) do
            W:Open(name)
            for _,g in ipairs(obj.groups) do
                W:Go(g)
                for _,id in ipairs(g.ids) do
                    local row=assert(W.rows[id],id)
                    assert(row:IsShown() and (row.input or not S.entries[id].widget),id)
                end
            end
        end
    end
    assert(writes==before)
    DFUI.SetTempDBNoCallback=oldSetter
    local screen=DFUI.GetScreenSizeFor
    DFUI.GetScreenSizeFor=function() return 800,550 end
    base:ClampWindow()
    assert(W.compact and W.rail.hidden and W.sectionPicker:IsShown() and base.mainFrame.scale*(612+W.headerHeight)<=550)
    DFUI.GetScreenSizeFor=screen
    base:ClampWindow()
    log("PASS: workspace 9 sections, "..groups.." groups, "..count.." settings, old tab routes, control ownership, no navigation writes")
    local sample=DFUI.gui.Samples
    sample.large=false
    W:Open("完整姓名板")
    assert(not W.side and W.listWidth>=820 and sample.panel.w==W.room and W.previewTitle:IsShown())
    assert(sample.kind=="Plate" and sample.panel.w>=284 and sample.limit<sample.panel.w)
    do
        local v=DFUI.Plates.active.config
        local tex=W.rows["full.nameplates.healthtexture"]
        local first=v.healthTexture
        fire(tex.stepForward,"OnClick")
        assert(first~=DFUI.Plates.active.config.healthTexture and tex.input.selectedValue==DFUI.Plates.active.config.healthTexture)
        fire(tex.stepBack,"OnClick")
        assert(first==DFUI.Plates.active.config.healthTexture)
        assert(W.rows[width.id].range:GetText()=="10 – 600")
        local height=S.entries["full.nameplates.heighthealth"]
        local cast=S.entries["full.nameplates.heightcast"]
        local oldH,oldC=v.healthHeight,v.castHeight
        assert(DFUI.Plates:Edit(height.field,"128"))
        assert(DFUI.Plates:Edit(cast.field,"127"))
        sample:Select("Plate",4)
        local glow,health,progress
        for j=1,sample.nt do
            local t=sample.textures[j]
            if t.path==DFUI.PlateSettings.media.."dot" then glow=t end
            if t.path==DFUI.PlateSettings:BarPath(first) then
                if t.previewH==128 then health=t end
                if t.previewH==127 then progress=t end
            end
        end
        assert(glow and health and progress and progress.rgb[1]==.9 and progress.rgb[2]==.8)
        assert(sample.plateOutline:IsShown() and sample.factor<1)
        assert(DFUI.Plates:Edit(height.field,tostring(oldH)))
        assert(DFUI.Plates:Edit(cast.field,tostring(oldC)))
        sample:Select("Plate",4)
        fire(sample.toggle,"OnClick")
        assert(not sample.shown and sample.plateOutline.hidden)
        fire(sample.toggle,"OnClick")
        assert(sample.shown and sample.mode==4)
        local cfg=DFUI.Plates.active.config
        local target,injured,hidden=cfg.keepTarget,cfg.keepInjured,cfg.hideEnemyNPC
        cfg.keepTarget,cfg.keepInjured,cfg.hideEnemyNPC=false,false,true
        sample:Select("Plate",4)
        assert(sample.plateOutline.hidden and string.find(sample.caption:GetText(),DFUI.PlateSettings:SceneText("name"),1,true))
        cfg.keepTarget,cfg.keepInjured,cfg.hideEnemyNPC=target,injured,hidden
        sample:Select("Plate",4)
        assert(sample.plateOutline:IsShown())
        W:Open("玩家")
        assert(sample.plateOutline.hidden and W.side and W.previewTitle.hidden)
        W:Open("完整姓名板")
        log("PASS: object rail, native plate dimensions, border, cast material, dropdown steps and restored scene")
    end
    local fontSize=S.entries["full.global.font_size"]
    assert(DFUI.Plates:Edit(fontSize.field,"64"))
    local row=W.rows[fontSize.id]
    assert(row.label.fontSize==64 and row.h>100 and row.input.y<0)
    assert(S:ResetPlate(fontSize))
    do
        local host,char=DFUI.Plates,DFUI_PlatesCharacter
        local id="full.dfui.plateLayout"
        local saved,backup=char.config,char.previous
        local partial={dfui={plateLayout="dragonflight"},nameplates={width="120",heighthealth="8"}}
        assert(host:Apply(partial))
        W:Open("完整姓名板",id)
        local input=W.rows[id].input
        assert(input.selectedValue=="dragonflight" and table.getn(input.dfItems)==2)
        assert(input.dfItems[1]=="legacyLayout" and input.dfItems[2]=="dragonflight")
        assert(input.text:GetText()==input.choiceLabel("dragonflight"))
        local before,scene=char.config,host:SceneIndex()
        input:StepChoice(-1)
        assert(host.active.config.plateLayout=="legacyLayout" and not char.pendingScene)
        assert(host.active.config.width==120 and host.active.config.healthHeight==8)
        input:StepChoice(1)
        assert(host.active.config.plateLayout=="dragonflight" and host:SceneIndex()==scene)
        assert(W.SameSnapshot(char.config,partial) and char.previous==saved)
        W:Styles(false)
        sample:Select("Plate",7)
        sample.pickers.Plate:StepChoice(1)
        local bar=assert(W.styleBar)
        assert(table.getn(bar.picker.dfItems)==5)
        assert(bar:IsShown() and (char.pendingScene or host.active.scene)=="dragonflight" and char.config==before)
        if char.pendingScene then assert(host:UndoSelection()) end
        assert(host:Apply(saved))
        char.previous=backup
        W:Styles(false)
        log("PASS: two layouts, independent five-preset selector and undo")
    end
    fire(W.styles,"OnClick")
    assert(W.styleBar:IsShown() and W.styleBar.profile)
    do
        local bar=W.styleBar
        local char=DFUI_PlatesCharacter
        local old,backup=char.config,char.previous
        bar.selectScene(2)
        assert(char.pendingScene=="sceneTank" and sample.mode==9)
        sample.pickers.Plate:StepChoice(1)
        assert(char.pendingScene=="sceneDamage" and sample.mode==10)
        assert(DFUI.Plates:UndoSelection() and char.pendingScene=="sceneTank")
        assert(DFUI.Plates:UndoSelection() and not char.pendingScene)
        local was=pfUI
        pfUI={nameplates={}}
        bar.selectScene(4)
        assert(not char.pendingScene and char.config==old and char.previous==backup)
        pfUI=was
        log("PASS: workspace scene selection, pending undo and external takeover")
    end
    fire(sample.resize,"OnClick")
    assert(not W.side and sample.large and W.styleBar:IsShown())
    fire(W.styles,"OnClick")
    assert(W.styleBar.hidden)
    fire(sample.resize,"OnClick")
    local modes={["玩家"]=12,["团队"]=3,["动作条"]=9,["施法条"]=4,["完整姓名板"]=12}
    local tested=0
    for name,count in pairs(modes) do
        W:Open(name)
        for mode=1,count do
            sample:Select(sample.kind,mode)
            assert(W.current.name==name and sample.shown)
            for j=1,sample.nt do
                local t=sample.textures[j]
                if t:IsShown() then
                    local x,y=t.previewX,t.previewY
                    assert(math.max(math.abs(x),math.abs(x+t.previewW))*sample.factor<=sample.limit/2+.5,name)
                    assert(math.max(math.abs(y),math.abs(y-t.previewH))*sample.factor<=sample.room/2+.5,name)
                end
            end
            tested=tested+1
        end
    end
    assert(tested==40)
    W:Open("目标")
    fire(sample.toggle,"OnClick")
    assert(not sample.shown and not W.side and W.listWidth>780)
    fire(sample.toggle,"OnClick")
    assert(W.side and sample.mode==2)
    base.mainFrame:Hide()
    assert(not sample.shown and not sample.canvas:GetScript("OnUpdate"))
    base:OpenConfig()
    assert(sample.shown and W.current.name=="目标")
    W:Open("背包")
    assert(sample.shown and sample.kind=="Bags" and sample.toggle:IsShown())
    for name,kind in pairs({["聊天"]="Chat",["小地图"]="Map",["经验与声望"]="Xprep",["拾取与投骰"]="Loot",
        ["鼠标提示"]="Tooltip",["微型菜单"]="Micro",["辅助功能"]="Assist",["背包"]="Bags"}) do
        W:Open(name)
        assert(sample.shown and sample.kind==kind and sample.pickers[kind]:IsShown(),name)
        fire(sample.object,"OnClick")
        assert(sample.mode==2)
        fire(sample.toggle,"OnClick")
        assert(not sample.shown)
        fire(sample.toggle,"OnClick")
        assert(sample.mode==2 and sample.kind==kind)
    end
    W:Open("信息")
    assert(not sample.shown and sample.toggle.hidden)
    log("PASS: workspace preview, 40 scenes, 64pt text, right/top placement, styles, collapse and reopen")
    W:Open("玩家")
    W:ClearQuery()
    S:Open("目标 图标大小")
    assert(W.searching and not sample.shown and S.panel:IsShown() and base.scrollFrame.hidden)
    local found
    for _,r in ipairs(S.results) do if r.id=="Auras.targetAuraSize" then found=r end end
    assert(found and string.find(found.path,"目标",1,true))
    S:Jump(found)
    assert(W.current.name=="目标" and S.panel.hidden and W.back:IsShown())
    assert(string.find(W.notice:GetText(),DFUI.L("已定位"),1,true) and W.objectButtons["目标"].marker:IsShown())
    fire(W.back,"OnClick")
    assert(W.searching and S.edit:GetText()=="目标 图标大小")
    fire(S.edit,"OnEscapePressed")
    assert(W.current.name=="玩家" and not W.searching)
    W:Search("full.")
    fire(S.nextPage,"OnClick")
    local pos=S.offset
    fire(S.rows[1],"OnClick")
    assert(W.current.name=="完整姓名板")
    W:Escape()
    assert(W.searching and S.offset==pos)
    W:ExitSearch()
    W:Open("玩家")
    local scale=S.entries["Player.frameScale"]
    local input=scale.widget
    local start=S:Values(scale)
    fire(input,"OnMouseDown")
    input:SetValue(.91) input:SetValue(1.19)
    fire(input,"OnMouseUp")
    assert(W.undo and W.undo.before==start)
    fire(W.undoBtn,"OnClick")
    assert(S:Values(scale)==start and not W.undo)
    local entry=S.entries["GUI-Dragonflight.guiFontScale"]
    local loaded=W.loaded[entry.id]
    S:Write(entry.m,entry.k,loaded==1 and 1.2 or 1)
    assert(W.pending[entry.id] and not W.pendingBtn.hidden)
    fire(W.pendingBtn,"OnClick")
    assert(S.pendingOnly and W.searching)
    for _,r in ipairs(S.results) do assert(W.pending[r.id]) end
    S:Write(entry.m,entry.k,loaded)
    assert(not W.pending[entry.id])
    W:ExitSearch()
    S:Jump(width)
    local first=S:Values(width)
    assert(DFUI.Plates:Edit(width.field,"189"))
    assert(W.undo and W.undo.record==width)
    W:Undo()
    assert(S:Values(width)==first)
    local list=S.entries["full.nameplates.debuffs.blacklist"]
    assert(DFUI.Plates:Edit(list.field,"A#B"))
    fire(W.rows[list.id].action,"OnClick")
    assert(W.modal:IsShown() and S:Values(list)=="a#b")
    W:Escape()
    assert(S:Values(list)=="a#b" and W.modal.hidden)
    W:Reset(list)
    local oldProfile=DFUI_CUR_PROFILE[UnitName("player")]
    DFUI_CUR_PROFILE[UnitName("player")]="new-profile"
    fire(W.modal.yes,"OnClick")
    assert(S:Values(list)=="a#b")
    DFUI_CUR_PROFILE[UnitName("player")]=oldProfile
    W:Reset(list) fire(W.modal.yes,"OnClick")
    assert(not S:Different(list))
    local chip=S.entries["full.nameplates.glowcolor"]
    local savedPicker,savedSlider,savedPanel=ColorPickerFrame,OpacitySliderFrame,ShowUIPanel
    ColorPickerFrame=CreateFrame("Frame") ColorPickerFrame:Hide()
    function ColorPickerFrame:GetColorRGB() return .51,.24,.15 end
    OpacitySliderFrame={GetValue=function() return .34 end}
    ShowUIPanel=function(p) p:Show() end
    local beforeList=table.concat(S:HistoryCopy(),";")
    fire(W.rows[chip.id].chip,"OnClick")
    ColorPickerFrame.func() ColorPickerFrame.cancelFunc()
    assert(table.concat(S:HistoryCopy(),";")==beforeList)
    ColorPickerFrame,OpacitySliderFrame,ShowUIPanel=savedPicker,savedSlider,savedPanel
    W:Open("团队")
    S:Shortcut("Raid","compact",true)
    fire(W.body,"OnUpdate")
    assert(W.rows["Raid.height"].action.destination=="Raid.compact")
    fire(W.rows["Raid.height"].action,"OnClick")
    assert(S.selected==S.entries["Raid.compact"])
    local oldSW=SUPERWOW_VERSION
    SUPERWOW_VERSION=nil
    W:Open("完整姓名板")
    assert(W.rows["full.nameplates.combatthreat"].hidden)
    S:Jump(S.entries["full.nameplates.combatthreat"])
    assert(W.rows["full.nameplates.combatthreat"]:IsShown())
    SUPERWOW_VERSION=oldSW
    W:Open("目标") W:Open("玩家")
    local total=table.getn(frames)
    for i=1,20 do W:Open("目标") W:Open("玩家") end
    assert(total==table.getn(frames),"workspace leaked frames")
    log("PASS: workspace search back/escape, drag and plate undo, reload baseline, reset guards, colour cancel, dependencies, 20 cycles")
    W:Open("聊天")
    S:Shortcut("Chat","history",true)
    click("Chat.history",false)
    assert(W.modal:IsShown() and DFUI.tempDB.Chat.history)
    W:Escape()
    assert(controls["Chat.history"]:GetChecked() and DFUI.tempDB.Chat.history)
    W:Open("完整姓名板")
    local size=W.rows["full.global.font_size"].input
    size:SetText("6") fire(size,"OnEnterPressed")
    assert(DFUI.Plates.active.config.menuFontSize==6)
    size:SetText("64") fire(size,"OnEnterPressed")
    assert(DFUI.Plates.active.config.menuFontSize==64 and S.selected.id=="full.global.font_size")
    base:SyncScrollRange(315)
    local offset=base.scrollFrame:GetVerticalScroll()
    W:Search("姓名板 宽度")
    S:Jump(width)
    W:Escape()
    fire(S.clearButton,"OnClick")
    W:Escape()
    assert(W.current.name=="完整姓名板" and base.scrollFrame:GetVerticalScroll()==offset)
    W:Search("no_such_dfui_setting_here")
    fire(S.edit,"OnEnterPressed")
    assert(W.searching and table.getn(S.results)==0)
    assert(S.empty:IsShown() and S.empty:GetText()==DFUI.L("未找到符合条件的设置"))
    assert(string.find(W.notice:GetText(),DFUI.L("点击「清除筛选」查看全部设置"),1,true))
    fire(W.settingsTab,"OnClick")
    assert(not W.searching and W.current.name=="完整姓名板")
    log("PASS: workspace chat confirmation, 6/64pt edit and anchor, same-object search return, empty results")
    local savedCVar=GetCVar
    local savedSmall=DFUI.tempDB["GUI-Dragonflight"].smallerFrame
    for _,resolution in ipairs({"1024x768","1366x768","1920x1080","2560x1440","3440x1440"}) do
        for _,factor in ipairs({1,.87,.83}) do
            GetCVar=function(k)
                if k=="gxResolution" then return resolution end
                if k=="uiScale" then return tostring(factor) end
                if k=="useUiScale" then return "1" end
                return savedCVar(k)
            end
            for _,small in ipairs({false,true}) do
                DFUI.tempDB["GUI-Dragonflight"].smallerFrame=small
                for _,x in ipairs({-400,4000}) do
                    for _,y in ipairs({-400,4000}) do
                        main.x,main.y=x,y
                        fire(base.titleFrame,"OnMouseUp")
                        local sw,sh=DFUI:GetScreenSizeFor(main)
                        assert(main.x>=0 and main.y>=0 and main.x+main:GetWidth()<=sw and main.y+612+W.headerHeight<=sh)
                        assert(base.titleFrame.scale==main.scale)
                    end
                end
            end
        end
    end
    DFUI.tempDB["GUI-Dragonflight"].smallerFrame=savedSmall
    GetCVar=savedCVar
    W:Clamp()
    W:Search("Player.frameScale")
    local _,default=S:Values(scale)
    S:Shortcut(scale.m,scale.k,default==1 and 1.1 or 1)
    W:Filter("recent") W:Filter("changed")
    assert(S.changedButton.text:GetText()==DFUI.L("仅显示已更改项") and not S.empty:IsShown())
    assert(S.changedButton.x+S.changedButton.w<W.back.x)
    assert(S.rows[1].entry==scale)
    fire(S.rows[1].reset,"OnClick")
    assert(S:Values(scale)==default and table.getn(S.results)==0 and S.empty:IsShown())
    W:Filter("changed")
    assert(S.rows[1].entry==scale)
    W:ExitSearch()
    log("PASS: workspace 72 corner and scale cases, combined filters and reset from results")
    W:Open("完整姓名板")
    W:Go(W.current.groups[1])
    assert(W.prevGroup:IsShown() and W.nextGroup:IsShown())
    fire(W.nextGroup,"OnClick")
    assert(W.groupPicker.selectedValue==W.current.groups[2].name)
    fire(W.prevGroup,"OnClick")
    assert(W.groupPicker.selectedValue==W.current.groups[1].name)
    fire(W.groupPicker,"OnClick")
    local q=assert(W.groupPicker.popup.query)
    q:SetText("不存在的分组") fire(q,"OnTextChanged") fire(q,"OnEnterPressed")
    assert(W.groupPicker.popup.empty:IsShown() and W.groupPicker.popup:IsShown())
    q:SetText("血条外观") fire(q,"OnTextChanged") fire(q,"OnEnterPressed")
    assert(W.groupPicker.selectedValue=="血条外观" and W.groupPicker.popup.hidden)
    fire(W.groupPicker,"OnClick")
    fire(q,"OnEnterPressed")
    assert(W.groupPicker.selectedValue=="血条外观" and W.groupPicker.popup.hidden)
    fire(W.groupPicker,"OnClick")
    W:Escape()
    assert(W.groupPicker.popup.hidden and base.mainFrame:IsShown())
    fire(sample.resize,"OnClick")
    assert(sample.resize.text:GetText()==DFUI.L(sample.large and "缩小" or "放大"))
    fire(sample.resize,"OnClick")
    local oldWidth=S:Values(width)
    local entryBox=W.rows[width.id].input
    entryBox:SetText("999999")
    fire(entryBox,"OnEnterPressed")
    assert(S:Values(width)==oldWidth and entryBox:GetText()==oldWidth)
    local range=width.field.def.spec
    assert(string.find(W.notice:GetText(),DFUI.PlateSettings:SceneText("range").." "..range[1].."–"..range[2],1,true))
    W:Open("概览")
    assert(W.objectTitle:IsShown() and W.objectTitle:GetText()==DFUI.L("概览") and W.objectTitle.fontSize>=14)
    checkDrop(base.titleFrame)
    local originalScreen=DFUI.GetScreenSizeFor
    DFUI.GetScreenSizeFor=function() return 480,510 end
    W:Clamp()
    W:Open("玩家")
    assert(W.narrow and W.rows[scale.id].stacked and S.recentButton:GetParent()==base.titleFrame and W.objPicker:IsShown())
    DFUI.GetScreenSizeFor=originalScreen
    W:Clamp()
    assert(not W.narrow and S.recentButton:GetParent()==base.titleFrame)
    assert(W.objectTitle:IsShown() and W.objectTitle.fontSize>=14 and W.rows[scale.id].label.fontSize>=11)
    assert(W.rows[scale.id].hint.fontSize>=11 and S.rows[1].title.fontSize>=11)
    log("PASS: workspace group filter and arrows, compact stacking, font minima, zoom and range feedback")
    W:Open("团队")
    local ht=S.entries["Raid.height"]
    local _,def=S:Values(ht)
    S:Shortcut("Raid","compact",true)
    S:Shortcut("Raid","height",def+1)
    W:Refresh()
    local htRow=W.rows[ht.id]
    assert(htRow.action.destination=="Raid.compact" and htRow.alsoReset:IsShown())
    fire(htRow.alsoReset,"OnClick")
    assert(DFUI.tempDB.Raid.compact and S:Values(ht)==def)
    for _,key in ipairs({"macroExtend","chatBubbles","castTracking"}) do
        local id="SuperWoW."..key
        local original=W.loaded[id]
        S:Write("SuperWoW",key,not original)
        assert(W.pending[id],id)
        S:Write("SuperWoW",key,original)
        assert(not W.pending[id],id)
    end
    W:Open("目标")
    sample:Select("Unit",10)
    W:Search("自动拾取")
    assert(not S.selected)
    S:Jump(S.entries["Loot.autoloot"])
    W:Escape() W:Escape()
    assert(W.current.name=="目标" and sample.mode==10)
    W:Open("施法条")
    S:Jump(S.entries["TargetCast.showBar"])
    assert(sample.mode==4)
    S:Jump(S.entries["Cast.barWidth"])
    assert(sample.mode==1)
    log("PASS: workspace independent reset and dependency links, SuperWoW reload, scene return and cast targets")
    W:Open("拾取与投骰")
    local auto=S.entries["Loot.autoloot"]
    S:ResetOne(auto,true)
    auto.widget:StepChoice(1)
    assert(W.modal:IsShown() and S:Values(auto)=="手动拾取")
    W:Escape()
    assert(auto.widget.selectedValue=="手动拾取")
    auto.widget:StepChoice(1) fire(W.modal.yes,"OnClick")
    assert(S:Values(auto)=="自动拾取" and DFUI.tempDB.Loot.autoloot)
    S:ResetOne(auto,true)
    W:Open("完整姓名板")
    assert(DFUI.Plates:Edit(list.field,"A#B"))
    local listBox=W.rows[list.id].input
    listBox:SetText("") fire(listBox,"OnEnterPressed")
    assert(W.modal:IsShown() and S:Values(list)=="a#b")
    W:Escape()
    listBox:SetText("") fire(listBox,"OnEnterPressed") fire(W.modal.yes,"OnClick")
    assert(S:Values(list)=="")
    run("Colors")
    W:Open("共用配色")
    local preset=S.entries["Colors.colorScheme"]
    local mage=S.entries["Colors.colorMage"].widget
    local oldRefresh=mage.RefreshValue
    local updated
    mage.RefreshValue=function(self,c) updated=c oldRefresh(self,c) end
    local name=S:Values(preset)=="Vanilla" and "Dragonflight" or "Vanilla"
    local oldScheme=S:Values(preset)
    local chooser=W.rows[preset.id]
    chooser.input:Disable()
    fire(chooser.stepForward,"OnClick")
    assert(not W.modal:IsShown() and S:Values(preset)==oldScheme)
    chooser.input:Enable()
    fire(chooser.stepForward,"OnClick")
    assert(W.modal:IsShown() and S:Values(preset)==oldScheme)
    W:Escape()
    assert(not W.modal:IsShown() and S:Values(preset)==oldScheme)
    assert(W:GuardChoice("Colors","colorScheme",name))
    fire(W.modal.yes,"OnClick")
    assert(S:Values(preset)==name and updated==DFUI.tempDB.Colors.colorMage and updated[1]==DFUI.classColors.MAGE.r)
    -- 单独改过职业颜色后，重选当前预设先确认，再恢复整套颜色。
    assert(not W:GuardChoice("Colors","colorScheme",name))
    local stock=DFUI.tempDB.Colors.colorMage[1]
    S:Write("Colors","colorMage",{.1,.2,.3})
    chooser=W.rows[preset.id]
    assert(W:GuardChoice("Colors","colorScheme",name) and W.modal:IsShown())
    W:Escape()
    assert(DFUI.classColors.MAGE.r==.1)
    assert(W:GuardChoice("Colors","colorScheme",name))
    fire(W.modal.yes,"OnClick")
    assert(DFUI.classColors.MAGE.r==stock and DFUI.tempDB.Colors.colorMage[1]==stock and updated[1]==stock)
    assert(S:Values(preset)==name and not DFUI.ColorSchemeEdited(name))
    mage.RefreshValue=oldRefresh
    do
        -- 说明文字与实际行为一致，条件不满足时给出原因和入口。
        local db=DFUI.tempDB
        local function title(id,zh) assert(S.entries[id].title==zh,id) assert(S.entries[id].note~="",id) end
        title("Map.trackCycle","Ctrl + 左键循环追踪的范围")
        title("Map.mapColor","小地图边框颜色")
        title("Cast.castColor","施法条边框与底色")
        title("Tooltip.toolTipMouse","提示框跟随鼠标")
        for _,k in ipairs({"colorMana","colorRage","colorFocus","colorEnergy"}) do
            assert(string.find(S.entries["Colors."..k].note,"玩家、目标",1,true),k)
        end
        assert(string.find(S.entries["Cooldowns.minDuration"].note,"0 到 1.5 效果相同",1,true))
        local copy=S.entries["Chat.copyButton"]
        local dock,show,blizzard=db.Chat.dockStyle,db.Chat.showButtons,db.Chat.blizzardButtons
        for _,case in ipairs({{false,true,false,"dockStyle"},{true,false,false,"showButtons"},{true,true,true,"blizzardButtons"},{true,true,false}}) do
            db.Chat.dockStyle,db.Chat.showButtons,db.Chat.blizzardButtons=case[1],case[2],case[3]
            assert((S:ModeReason("Chat","copyButton")~=nil)==(case[4]~=nil),case[4])
            if case[4] then assert(S:Prerequisite(copy)=="Chat."..case[4]) end
        end
        S:Write("Chat","blizzardButtons",true)
        assert(copy.widget.isDisabled)
        S:Write("Chat","blizzardButtons",false)
        assert(not copy.widget.isDisabled)
        db.Chat.dockStyle,db.Chat.showButtons,db.Chat.blizzardButtons=dock,show,blizzard
        local panel,shadow,zoom=db.Map.showTopPanel,db.Map.mapShadow,db.Map.showZoom
        db.Map.showTopPanel,db.Map.mapShadow,db.Map.showZoom=false,false,false
        for k,parent in pairs({mapTime="showTopPanel",timeSize="showTopPanel",topPanelWidth="showTopPanel",
            topPanelHeight="showTopPanel",zoneTextSize="showTopPanel",alphaShadow="mapShadow",scaleZoom="showZoom",zoomX="showZoom"}) do
            assert(S:RequiredSetting(S.entries["Map."..k])==S.entries["Map."..parent],k)
        end
        db.Map.showTopPanel,db.Map.mapShadow,db.Map.showZoom=panel,shadow,zoom
        S.elements:RefreshDependencies()
    end
    do
        local entry=S.entries["Player.classColor"]
        local originalNote=entry.note
        entry.note="第一行\n第二行\n第三行"
        W:Open("玩家")
        local noteRow=W.rows[entry.id]
        fire(noteRow.expand,"OnClick")
        assert(noteRow.expanded and noteRow.hint:GetText()==S:Detail(entry))
        entry.note=originalNote
        W:Refresh()
        assert(noteRow.expand.hidden)
    end
    W:Open("配置窗口")
    S:Shortcut("GUI-Dragonflight","sideView",.6)
    assert(DFUI.gui.Samples.panel.bgColor[4]==.6 and base.leftTex.rgb[4]==1 and not base.rightTex)
    W:Open("档案")
    S:Shortcut("Player","frameScale",.82)
    assert(W.undo)
    W:Ask(scale,"guard",function() error("stale profile edit") end)
    assert(DFUI:CopyProfile(nil,DFUI:ProfileSnapshot(),true))
    assert(W.modal.hidden and not W.undo and W.undoBtn.hidden)
    log("PASS: workspace loot exclusion, list clear guard, palette callback, expandable notes, opacity and profile invalidation")
    W:ClearQuery()
    assert(S:Find("目标 图标大小")[1].id=="Auras.targetAuraSize")
    assert(S:Find("姓名板 宽度")[1].id=="full.nameplates.width")
    assert(S:Find("关闭自动拾取")[1].id=="Loot.autoloot")
    assert(S:Find("拾取绑定")[1].id=="Loot.autopickup_bop")
    assert(not S.entries["SuperWoW.autoloot"] and not S.entries["SuperWoW.shiftloot"] and not S.entries["Assist.autoBoP"])
    W:Open("目标")
    local oldValue=S:Values(rec)
    W:Search("目标 图标大小")
    fire(S.edit,"OnEnterPressed")
    assert(W.current.name=="目标" and sample.mode==2)
    rec.widget:SetValue(oldValue==24 and 25 or 24)
    assert(S:Values(rec)~=oldValue and sample.mode==2)
    W:Escape()
    assert(W.searching and S.rows[1].entry==rec)
    fire(S.rows[1].reset,"OnClick")
    assert(not S:Different(rec))
    W:ExitSearch()
    log("PASS: workspace exact target and nameplate queries, five loot paths, Shift priority and live target reset")
end
workspaceTests()

do
    local W,N=base.workspace,DFUI.Tweaks
    DFUI:SaveTempDB()
    for i=1,9 do assert(DFUI:CreateProfile("中文档案测试名称甲"..i)) end
    run("Gui-prof")
    W:Open("档案")
    local panel=base.scrollChildren[3]
    local p=panel.profile
    assert(p.expedition.text:GetText()==DFUI.L("巨龙远征"))
    fire(p.expedition,"OnClick")
    assert(W.modal:IsShown() and not DFUI_PROFILES["巨龙远征"])
    W:Escape()
    assert(W.modal.hidden and not DFUI_PROFILES["巨龙远征"])
    assert(not DFUI:CreateExpedition() and not DFUI_PROFILES["巨龙远征"])
    assert(p.curText.fontSize==math.max(11,DFUI.tools.ScaledSize(DFUI.Typography.style.rowMain.size)) and p.exportBtn.text.fontSize>=11 and p.curText.flags=="")
    assert(panel.w<=W.listWidth and panel.h>=704 and p.switchBtns[1].profName=="Default")
    for i,b in ipairs(p.delBtns) do
        assert(b.x+b.w<=panel.w and -b.y+b.h<=panel.h and b.x>=p.copyBtns[i].x+p.copyBtns[i].w)
    end
    fire(p.copyBtns[1],"OnClick")
    assert(W.modal:IsShown())
    W:Escape()
    assert(W.modal.hidden)
    fire(p.exportBtn,"OnClick")
    local share=p.shareDialog
    assert(W.sheet==share and share:GetParent()==W.body and base.scrollFrame.hidden)
    local encoded=share.editBox:GetText()
    assert(string.len(encoded)>100 and share.hint:GetText()=="Ctrl+C")
    fire(share.editBox,"OnEditFocusLost")
    assert(share.hint:GetText()=="")
    fire(share.editBox,"OnEscapePressed")
    assert(not W.sheet and W.current.name=="档案" and base.scrollFrame:IsShown())
    fire(p.importBtn,"OnClick")
    share.editBox:SetText(encoded)
    fire(share.editBox,"OnTextChanged")
    fire(share.importBtn,"OnClick")
    assert(share.preview,share.status:GetText())
    local first=share.preview
    W:Search("目标")
    W:Escape()
    assert(W.sheet==share and share.preview==first and share.editBox:GetText()==encoded)
    fire(share.modeBtn,"OnClick")
    assert(not share.preview)
    W:Escape()
    -- Historical import fixture. The current exporter strips legacy snapshots.
    fire(p.importBtn,"OnClick")
    share.editBox:SetText("DFUI1#5701~Gui-shag:shaguSnapshot={Vendor Values=0;Enable Raid Frames=1}")
    fire(share.syncBtn,"OnClick")
    fire(share.importBtn,"OnClick")
    assert(share.preview and share.preview.migration)
    fire(share.importBtn,"OnClick")
    assert(W.sheet==N.dialog and N.dialog.plan.imported and N.dialog.plan.isCurrent())
    assert(share.hidden and not share.preview and W.current.name=="迁移与恢复")
    W:Escape()
    fire(p.migrate,"OnClick")
    local f=N.dialog
    assert(f and W.sheet==f and f.plan and f.page==1 and f.pages>1 and f.prev.disabled)
    fire(f.next,"OnClick")
    assert(f.page==2 and f.lines[1].row==f.plan.rows[9])
    if W.v2 then
        assert(f.apply.dfFace and f.next.dfFace and f.lines[1].button.dfFace)
        arg1=1 fire(f,"OnMouseWheel")
        assert(f.page==1 and f.lines[1].row==f.plan.rows[1])
        arg1=-1 fire(f,"OnMouseWheel")
        assert(f.page==2 and f.lines[1].row==f.plan.rows[9])
    end
    assert(f.lines[1].name.fontSize>=11 and f.lines[1].name.flags=="" and f.status.fontSize>=11)
    local active=f.plan
    W:Search("姓名板")
    W:Escape()
    assert(f.plan==active and W.sheet==f and f.page==2)
    fire(f.prev,"OnClick")
    fire(f.apply,"OnClick")
    assert(W.modal:IsShown())
    W:Escape()
    assert(f.plan and W.sheet==f and W.modal.hidden)
    local original=DFUI.tempDB.Loot.scale
    DFUI.tempDB.Loot.scale=original==1 and 1.1 or 1
    fire(f.apply,"OnClick")
    fire(W.modal.yes,"OnClick")
    assert(string.find(f.status:GetText(),DFUI.L("设置已变化，请重新预览"),1,true) and DFUI.tempDB.Loot.scale~=original)
    DFUI.tempDB.Loot.scale=original
    fire(f.back,"OnClick")
    assert(not f.plan and not W.sheet and W.current.name=="档案")
    local src=N.sources[28]
    local plan=N:Preview({["Gui-shag"]={shaguSnapshot={[src[1]]=0,[src[2]]=1}}})
    local pos
    for i,v in ipairs(plan.rows) do if v.id==28 then pos=i end end
    local r=plan.rows[pos]
    N:ShowMigration(plan)
    f.page=math.ceil(pos/table.getn(f.lines)) f:Refresh()
    local line=f.lines[math.mod(pos-1,table.getn(f.lines))+1]
    assert(W.sheet==f and f.plan==plan and line.row==r and line.menu:IsShown())
    assert(not r.chosen and line.button.disabled)
    fire(line.menu,"OnClick")
    local zh
    for _,e in ipairs(frames) do if e.parent==line.menu.popup and e.itemText=="zh" then zh=e end end
    assert(zh and zh:IsShown())
    fire(zh,"OnClick")
    assert(r.choice and r.value==N.Translate(r.id,r.choices[r.choice]) and not r.chosen)
    local before=r.value
    fire(line.button,"OnClick")
    assert(r.chosen)
    line.menu:StepChoice(r.choice=="zh" and 1 or -1)
    assert(r.value==not before and not r.chosen)
    fire(line.button,"OnClick")
    assert(r.chosen and N:Candidate(plan)[r.m][r.k]==r.value)
    fire(line.button,"OnClick")
    assert(not r.chosen)
    base:SelectTab(16)
    assert(not W.sheet and not f.plan and not f.lines[1].row)
    W:Open("诊断")
    fire(W.current.groups[1].openLog,"OnClick")
    local d=base.scrollChildren[16].diagnostics
    assert(base.selectedTab==16 and d.cbOnlyDFUI:GetParent()==d.toolbarFrame)
    assert(d.detailFrame.x+d.detailFrame.w<=820 and d.MAX_ROWS_VISIBLE==10)
    assert(d.limitHelp.body==DFUI.L("保留最近 50 条错误。"))
    fire(d.clear,"OnEnter")
    assert(GameTooltip:IsOwned(d.clear))
    fire(d.clear,"OnLeave")
    assert(not GameTooltip:IsOwned(d.clear))
    assert(d.detailEdit.fontSize>=11 and d.clear.text.flags=="" and d.cbOnlyDFUI.label.fontSize>=11)
    DFUI.errors.prefs.onlyDFUI=false
    DFUI.errors.list={}
    for i=1,50 do
        DFUI.errors.list[i]={src="DFUI",msg="记录"..i,date="15:29:59",n=i,stack="trace"}
    end
    d:RefreshList()
    assert(d.prev.disabled)
    for i=1,5 do
        if i>1 then fire(d.next,"OnClick") end
        fire(d.rowPool[1],"OnClick")
        assert(d.page==i and d.selected.n==60-10*i and string.find(d.detailEdit:GetText(),"trace"))
    end
    assert(d.next.disabled)
    local delta=arg1
    arg1=-1 fire(d.listFrame,"OnMouseWheel")
    assert(d.page==5 and d.selected.n==10)
    arg1=1 fire(d.listFrame,"OnMouseWheel")
    assert(d.page==4 and not d.selected)
    arg1=delta
    fire(d.copy,"OnClick")
    assert(string.find(d.detailEdit:GetText(),"记录50"))
    fire(d.clear,"OnClick")
    W:Escape()
    assert(table.getn(DFUI.errors.list)==50)
    fire(d.clear,"OnClick")
    fire(W.modal.yes,"OnClick")
    assert(table.getn(DFUI.errors.list)==0 and d.page==1 and d.detailEdit:GetText()=="")
    fire(d.settings,"OnClick")
    assert(W.current.name=="诊断")
    W:Open("玩家")
    log("PASS: admin pages, 10 profiles, share preview, migration conflict, cancellation, 50 errors, detail and clear")
end

-- The module is registered before PLAYER_LOGIN, even if the meter starts hidden.
do
    local W=base.workspace
    GetNumPartyMembers=function() return 0 end
    GetNumRaidMembers=GetNumPartyMembers
    DFUI_MeterDB={{visibility=4,mode="hps",overall=true}}
    run("Meter")
    local M=DFUI.Meter
    fire(M.driver,"OnEvent")
    local win=M.windows[1]
    assert(not win.frame:IsShown() and win.scope=="overall" and win.cfg.mode=="hps")
    W:Open("模块开关","Meter.enabled")
    local row=assert(W.rows["Meter.enabled"])
    fire(row.openMeter,"OnClick")
    assert(win.frame:IsShown() and not base.mainFrame:IsShown())
    fire(win.gear,"OnClick")
    fire(M.menu.buttons[1],"OnClick")
    assert(base.mainFrame:IsShown() and W.current.name=="模块开关" and S.selected.id=="Meter.enabled")
    log("PASS meter: restored character settings and round trip between DFUI and meter")
end

-- Load the Escape menu last. Like the client it interposes on ShowUIPanel and
-- ToggleGameMenu. No test may invoke a real client command.
local function gameMenuTests()
    local create, first = CreateFrame, table.getn(frames)+1
    function CreateFrame(kind, name, parent)
        local f=create(kind,name,parent)
        function f:CreateTexture(_,layer)
            local t=create("Texture",nil,self)
            t.drawLayer=layer
            return t
        end
        function f:SetPushedTexture(path)
            self.pushed=self:CreateTexture(nil,"ARTWORK")
            self.pushed:SetTexture(path)
        end
        function f:GetPushedTexture() return self.pushed end
        function f:IsVisible() return self:IsShown() end
        function f:Show()
            if self.hidden then self.hidden=false fire(self,"OnShow") end
        end
        return f
    end
    local popup,other,target,action,sound,blocked
    StaticPopup_EscapePressed=function() return popup end
    CloseMenus=function() return other=="menu" end
    CloseAllWindows=function() return other=="window" end
    UnitExists=function(unit) return unit=="target" and target end
    ClearTarget=function() target=false end
    UpdateMicroButtons=function() end
    PlaySound=function(v) sound=v end
    local function mock(name) return function() action=name end end
    SlashCmdList.DFUI=mock("settings")
    ShopFrame_Toggle,Logout,Quit=mock("shop"),mock("logout"),mock("quit")
    DFUI.addonFrame={Show=mock("addons")}
    DFUI.Interaction.Open=function(self,kind)
        if not blocked then DFUI.menuframe:Hide() action=kind end
    end
    OptionsFrame,KeyBindingFrame,MacroFrame="options",nil,nil
    KeyBindingFrame_LoadUI=function() KeyBindingFrame="bindings" end
    MacroFrame_LoadUI=function() MacroFrame="macros" end
    ShowUIPanel=function(f,force) action=f return force end
    DFUI.tempDB["GUI-Dragonflight"].guiFontScale=fontScale
    run("Menu")
    CreateFrame=create
    local m=assert(DFUI.menuframe)
    local entries,close,title,fill,dividers={},nil,nil,nil,0
    for i=first,table.getn(frames) do
        local f=frames[i]
        if f.parent==m and f.kind=="Button" then
            if f.text:GetText()=="" then close=f else table.insert(entries,f) end
        elseif f:GetText()==DFUI.L("游戏菜单") then title=f
        elseif f.parent==m and f.allPointsTarget==m then fill=f
        elseif f.parent==m and f.path and string.find(f.path,"\\thumb",1,true) then
            assert(f.drawLayer=="OVERLAY")
            dividers=dividers+1
        end
    end
    assert(m.w==204 and m.h==428 and not m:IsShown() and dividers==3 and table.getn(entries)==11)
    assert(m.titleBand.path and fill.drawLayer=="BACKGROUND" and fill.rgb[1]==9/255 and fill.rgb[4]==1)
    assert(string.find(close.normal,"\\exit",1,true) and close.text.hidden)
    assert(not ShowUIPanel(GameMenuFrame,true) and not action)
    popup=true ToggleGameMenu() popup=false assert(not m:IsShown())
    other="menu" ToggleGameMenu() assert(not m:IsShown())
    other="window" ToggleGameMenu() other=nil assert(not m:IsShown())
    target=true ToggleGameMenu() assert(not target and not m:IsShown())
    ToggleGameMenu()
    assert(m:IsShown() and sound==(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN or "igMainMenuOpen"))
    assert(title.fontSize<=16 and title.y==-11 and title.rgb[1]==1)
    blocked=true
    fire(entries[2],"OnClick") fire(entries[3],"OnClick")
    assert(m:IsShown() and not action)
    blocked=false
    fire(close,"OnClick")
    assert(not m:IsShown() and sound==(SOUNDKIT and SOUNDKIT.IG_MAINMENU_CLOSE or "igMainMenuClose"))
    local labels={"DFUI 设置","编辑模式","快捷绑定","插件管理","捐赠奖励","界面选项","按键绑定","宏命令","登出","退出游戏","继续游戏"}
    local routes={"settings","editor","binding","addons","shop","options","bindings","macros","logout","quit"}
    local bottom=0
    for i,b in ipairs(entries) do
        ToggleGameMenu()
        local gap=(i==1 and 43 or (i==5 or i==6 or i==9) and 20 or 4)
        assert(b.anchor=="TOP" and b.x==0 and -b.y==bottom+gap and b.w==149 and b.h==25)
        bottom=-b.y+b.h
        assert(b.text:GetText()==DFUI.L(labels[i]) and b.text.fontSize>=11 and b.text.fontSize<=18)
        assert(b.text.rgb[2]==.82 and b.text.shadowY==-1 and b.text.flags=="")
        fire(b,"OnEnter") assert(b.text.rgb[2]==DFUI.Typography.style.button.hover[2] and b.text.rgb[3]==DFUI.Typography.style.button.hover[3])
        fire(b,"OnMouseDown") assert(b.text.y==-1 and b.dfHighlight:GetAlpha()==.15)
        if i==11 then
            assert(b.dfPanelState=="-down" and b.dfFace.relative.h==b.h)
            assert(b.dfFace.uv[3]==3/32 and b.dfFace.uv[4]==31/32)
            fire(b,"OnHide") assert(b.dfPanelState=="")
        else
            assert(b.pushed.rgb[1]<1 and b.dfHighlight.drawLayer=="HIGHLIGHT")
            for _,t in ipairs({b.dfFace,b.pushed,b.dfHighlight}) do
                assert(t.uv[1]==12/256 and t.uv[2]==244/256 and t.uv[3]==12/64 and t.uv[4]==52/64)
            end
        end
        fire(b,"OnMouseUp") fire(b,"OnLeave")
        assert(b.text.y==0 and b.text.rgb[2]==.82 and b.dfHighlight:GetAlpha()>=.65)
        action=nil fire(b,"OnClick")
        assert(action==routes[i] and not m:IsShown(),labels[i])
    end
    assert(bottom==m.h-22)
    ToggleGameMenu() ToggleGameMenu() assert(not m:IsShown())
    log("PASS: Escape priority, menu skin, button states, 11 routes, 3 separators and resume",fontScale)
end
gameMenuTests()
