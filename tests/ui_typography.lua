-- Run from Dragonflight with Lua 5.0.3: lua50.exe tests/ui_typography.lua [zhCN|enUS]
-- UI-only sandbox. Widths model Latin at half an em and CJK at one em.
local log,locale=print,(arg and arg[1]) or "zhCN"
local frames={}
local function noop() end
local methods={}
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:GetScript(k) return self.scripts[k] end
function methods:GetName() return self.name end
function methods:SetPoint(a,b,c,x,y) self.x=x self.y=y end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width or 800 end
function methods:GetHeight() return self.height or 600 end
function methods:SetID(id) self.id=id end
function methods:GetID() return self.id end
function methods:CreateTexture(name,layer)
    local t=CreateFrame("Texture",nil,self)
    t.layer=layer
    return t
end
function methods:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
function methods:SetGradientAlpha(direction,...) self.gradient=direction end
function methods:SetBlendMode(mode) self.blend=mode end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetText(s) self.text=s end
function methods:GetText() return self.text end
function methods:SetFont(path,size,flags) self.font=path self.size=size self.flags=flags end
function methods:SetTextColor(r,g,b) self.color={r,g,b} end
function methods:SetShadowOffset(x,y) self.shadow={x,y} end
function methods:SetShadowColor(r,g,b,a) self.shadowColor={r,g,b,a} end
function methods:GetFont() return self.font,self.size,self.flags end
function methods:GetStringWidth()
    local n=0
    for i=1,string.len(self.text) do
        local b=string.byte(self.text,i)
        if b<128 then n=n+.5 elseif b>=192 then n=n+1 end
    end
    return n*(self.size or 11)
end
function methods:GetTop() return 500 end
function methods:GetLeft() return 50 end
function methods:GetScale() return self.scale or 1 end
function methods:SetScale(v) self.scale=v end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetVerticalScroll() return 0 end
function methods:GetFrameLevel() return 1 end
function methods:SetChecked(v) self.checked=v and 1 or nil end
function methods:GetChecked() return self.checked end
function methods:Enable() self.disabled=false end
function methods:Disable() self.disabled=true end
function methods:Show() self.hidden=false end
function methods:Hide() self.hidden=true end
function methods:IsShown() return not self.hidden end
function methods:SetTexture(r,g,b,a) self.rgb={r,g,b,a} end
function methods:AddLine(v) self.lastLine=v end
function CreateFrame(kind,name,parent)
    local f={name=name,kind=kind,parent=parent,scripts={}}
    table.insert(frames,f)
    if name then _G[name]=f end
    return setmetatable(f,{__index=function(t,k)
        if methods[k] then return methods[k] end
        if string.find(k,"^[A-Z]") then return noop end
    end})
end
UIParent=CreateFrame()
GameFontNormal=CreateFrame("Font","GameFontNormal")
GameFontNormal:SetFont("Fonts/FRIZQT__.TTF",12,"")
WorldFrame=CreateFrame()
DEFAULT_CHAT_FRAME=CreateFrame()
GameMenuFrame=CreateFrame()
GameTooltip=CreateFrame()
GetLocale=function() return locale end
UnitName=function(unit) return unit end
UnitClass=function() return "法师","MAGE" end
UnitFactionGroup=function() return "Alliance" end
UnitRace=function() return "人类","Human" end
GetTime=function() return 10 end
IsAddOnLoaded=noop
GetAddOnMetadata=function() return "小明ABC小明小明小明" end
getglobal=function(s) return _G[s] end
setglobal=function(s,v) _G[s]=v end
tinsert,tremove,getn=table.insert,table.remove,table.getn
format,strfind,strlower=string.format,string.find,string.lower
floor,mod=math.floor,math.mod
SlashCmdList,StaticPopupDialogs,UISpecialFrames={},{},{}
RAID_CLASS_COLORS={MAGE={r=1,g=1,b=1}}
seterrorhandler=noop
geterrorhandler=function() return noop end
GetBuildInfo=function() return "1.12.1","5875" end
GetRealmName=function() return "test" end
GetCVar=function() return "1" end
UnitLevel=function() return 60 end
UnitExists=noop
for line in io.lines("Dragonflight.toc") do
    if string.find(line,"%.lua$") and not string.find(line,"^#") then
        dofile((string.gsub(line,"\\","/")))
    end
end
DFUI:InitTempDB()
local T=DFUI.tools
local env=DFUI:GetEnv()
local function run(name)
    local fn=DFUI.modules[name].func
    setfenv(fn,env)
    fn()
end
local function find(condition)
    for _,f in ipairs(frames) do if condition(f) then return f end end
    error("widget not found")
end
local function button(label)
    return find(function(f) return f.kind=="Button" and type(f.text)=="table" and f.text.text==label end)
end
local function click(f)
    this=f
    assert(f:GetScript("OnClick"))()
end
local B={mainFrame=CreateFrame(),titleFrame=CreateFrame(),scrollChildren={},selectedTab=1}
function B:ClampWindow() self.clamped=true end
function B:SelectTab(i) self.selectedTab=i end
for i=1,17 do B.scrollChildren[i]=CreateFrame() end
DFUI.gui.Base=B
DFUI.gui.Home={}
local cfg=DFUI.tempDB["GUI-Dragonflight"]
cfg.guiFontScale=1.5
cfg.globalFont="Expressway"
local fonts=DFUI.defaults["GUI-Dragonflight"].globalFont[3]
assert(table.getn(fonts)==12 and table.getn(T.FontChoices(fonts,"globalFont"))==2)
assert(table.getn(T.FontChoices(fonts,"castFont"))==((locale=="zhCN" or locale=="zhTW") and 2 or 11))
assert(T.FontChoice("LEFT","textAlign")=="LEFT")
assert(T.FontChoice("Prototype","globalFont")=="BigNoodleTitling")
assert(string.find(T.FontNote("Prototype","globalFont"),"Prototype.ttf",1,true))
assert(string.find(T.FontNote("Expressway","globalFont"),"BigNoodleTitling.ttf",1,true))
assert(env.GetFontPath("Expressway")==env.DFUI_FONT_PATHS[T.FontChoice("Expressway","frameFont")])
local early=T.CreateFont(UIParent,12,"中文 abc")
local pageTitle=T.CreatePanelTitle(UIParent,"设置",42)
local groupTitle=T.CreateGroupTitle(UIParent,"分组",15)
local function checkTitle(title,y)
    assert(title.size==T.ScaledSize(16) and title.x==0 and title.y==-y)
    assert(title.color[1]==1 and title.color[2]==.82 and title.color[3]==0)
    assert(title.shadow[1]==1 and title.shadow[2]==-1)
    assert(not title.flags or title.flags=="")
end
checkTitle(pageTitle,42)
assert(groupTitle.size==T.ScaledSize(14) and groupTitle.x==15)
assert(early.font==env.DFUI_FONT_PATHS.BigNoodleTitling)
run("GUI-Dragonflight")
assert(B.clamped)
DFUI:SetTempDB("GUI-Dragonflight","globalFont","Prototype")
local late=T.CreateFont(UIParent,12,"中文 abc")
assert(pageTitle.font==late.font and groupTitle.font==late.font)
checkTitle(pageTitle,42)
assert(early.font==late.font and late.font==env.DFUI_FONT_PATHS.Prototype and early.size==18)
local fs=UIParent:CreateFontString()
fs:SetFont(early.font,9,"")
for _,v in ipairs({"小明","小明哥","Fireball"}) do assert(env.AbbreviateName(v,fs)==v) end
assert(DFUI.TruncateToWidth("小明哥ABC",30,fs)=="小明…")
fs:SetFont(early.font,15,"")
assert(DFUI.TruncateToWidth("小明哥ABC",30,fs)=="小…")
assert(DFUI.TruncateToWidth("小明哥",0,fs)=="" and DFUI.TruncateToWidth("ABC",10,fs)=="")
log("PASS: font coverage, late creation, switching, UTF-8 truncation and font-size cache")
do
    local style=DFUI.Typography
    do
        local fs=UIParent:CreateFontString()
        local writes=0
        function fs:SetFont(path,size,flags)
            assert(flags=="OUTLINE")
            writes=writes+1
        end
        for i=1,100 do style.CombatFont(fs,style.face,10) end
        assert(writes==1)
        style.CombatFont(fs,style.face,11)
        style.CombatFont(fs,early.font,11)
        assert(writes==3)
    end
    local roles={style.title,style.section,style.body,style.dense,style.secondary}
    local expected={[7]={12,11,10,9,8},[8]={13,12,11,10,9}}
    local previous={}
    for step=7,15 do
        cfg.guiFontScale=step/10
        local last=100
        for i,base in ipairs(roles) do
            local size=T.ScaledSize(base)
            local target=expected[step] and expected[step][i] or math.floor(base*step/10+.5)
            assert(size==target and size<last and size>=(previous[i] or 0))
            previous[i],last=size,size
        end
        assert(T.ScaledSize(40)==4*step and T.ScaledSize(style.number)==previous[4])
    end
    log("PASS: five distinct GUI roles at nine scales, stable 90-150% and custom sizes")
    cfg.guiFontScale=1.5
    local v,p=UIParent:CreateFontString(),UIParent:CreateFontString()
    local hp="3320/5000"..style.ShieldSuffix(480,false,"+N",false,{.55,.8,1})
    local left=style.Bar(v,p,hp,"66%",120,30,15,style.face)
    assert(v.text==hp and p.text=="66%" and p.size==11 and v.size==14)
    assert(v.flags=="OUTLINE" and p.flags=="OUTLINE" and left+DFUI.MeasureWidth("3320/5000 +480",v)<=120)
    assert(style.Bar(v,p,hp,"66%",120,30,15,style.face)==left)
    style.Bar(v,p,"500/500","",120,30,15,style.face)
    assert(v.size==15 and p.text=="" and v.text=="500/500")
    style.Bar(v,p,"1590/3000","53%",120,12,18,style.face)
    assert(v.size==12 and p.size==11 and v.dfBarFit.size==18)
    local tiny=style.Bar(v,p,"12345/12345","100%",40,13,9,style.face)
    assert(tiny==0 and p.text=="" and v.text=="12345/12345")
    style.Bar(v,p,"30/100","30%",54,13,9,style.face)
    assert(v.size==9 and p.text=="30%")
    style.Count(v)
    assert(v.size==12 and v.flags=="OUTLINE" and v.shadow[1]==0 and v.shadow[2]==0)
    v:SetFont(style.face,11,"OUTLINE")
    style.RaidName(v,"星辰法师","离线",60)
    assert(v.text=="|cffb3b3b3离线|r 星…" and DFUI.MeasureWidth("离线 星…",v)<=60)
    style.RaidName(v,"星辰法师","死亡",60)
    assert(v.text=="死亡 星…")
    style.RaidName(v,"星辰法师",nil,60)
    assert(v.text=="星辰法师")
    for _,name in ipairs({"星辰","별빛","Étoile","Алексей","Celine"}) do
        local _,_,first=string.find(name,"^(.[\128-\191]*)")
        style.RaidName(v,name,nil,11)
        assert(v.text==first and DFUI.MeasureWidth(v.text,v)<=11)
    end
    assert(style.BuffTimerSize(9,60)==8 and style.BuffTimerSize(9,59.9)==9 and style.BuffTimerSize(6,3600)==6)
    assert(style.AuraTime(75,"White + Red",true)=="2|cffff0000m|r")
    assert(style.AuraTime(75,"White + Red",false)=="01:15")
    T.TrackFont(v)
    T.TrackFont(p)
    style.Search(v,p,13)
    T.RefreshFonts()
    assert(v.font==style.face and p.font==v.font and v.size==p.size and v.flags==p.flags)
    assert(v.shadow[2]==-1 and p.shadow[2]==-1 and v.color[1]>p.color[1])
    local saved=locale
    for _,lang in ipairs({"zhTW","enUS","zhCN","koKR","ruRU"}) do
        locale=lang
        local chinese=lang=="zhCN" or lang=="zhTW"
        style.Level(v,early.font,10)
        assert(v.flags==(chinese and "OUTLINE" or "") and v.shadow[2]==(chinese and 0 or -1))
        assert(v.size==10 and v.font==early.font)
    end
    locale=saved
    log("PASS: health, shields, font recovery, search, icon counts, raid status and aura timers")
end

-- The original 10.1 masks have 1,432 opaque pixels and 194 shadow pixels per state.
do
    local handle=assert(io.open("media/tex/panels/df/action_buttons.tga","rb"))
    local data=handle:read("*a")
    handle:close()
    assert(string.len(data)==18+128*128*4 and string.byte(data,18)==40)
    for x=0,127 do assert(string.byte(data,18+4*(127*128+x)+4)==0) end
    for _,row in ipairs({0,32,64}) do
        local opaque=0
        for y=0,21 do
            for x=0,79 do
                local pos=18+4*((row+y)*128+x)
                local b,g,r,a=string.byte(data,pos+1),string.byte(data,pos+2),string.byte(data,pos+3),string.byte(data,pos+4)
                assert(a==0 or a==255)
                if a==255 then
                    opaque=opaque+1
                    assert(math.max(r,g,b)>=20 and x>=2 and x<=77 and y>=2 and y<=20)
                end
                if y==2 and x==40 then assert(r>100 and a==255) end
                if y==2 and x==2 then assert(a==0) end
                if y==10 and x==40 then
                    if row==64 then assert(math.abs(r-g)<3 and r>35)
                    else assert(r>g+50) end
                end
            end
        end
        assert(opaque==1432)
    end
end

local function checkFace(parts,row)
    local cuts={0,12,68,80}
    for i=1,4 do
        local t=parts[i]
        assert(string.find(t.rgb[1],"action_buttons.tga",1,true))
        local l,r,top,bottom=unpack(t.uv)
        if i==4 then
            assert(t.layer=="HIGHLIGHT" and t.blend=="ADD")
            assert(l==0 and r==80/128 and top==96/128 and bottom==118/128)
        else
            assert(t.layer=="BORDER" and l==cuts[i]/128 and r==cuts[i+1]/128)
            assert(top==row/128 and bottom==(row+22)/128)
        end
    end
end

-- Keep native actions and their dynamic text. Exercise both panel texture layouts.
do
    local b = CreateFrame("Button", "DFTestAction", UIParent)
    local label = b:CreateFontString()
    local old = b:CreateTexture()
    local left = CreateFrame("Texture", "DFTestActionLeft", b)
    local textures, calls = {}, 0
    function b:GetFontString() return label end
    function b:GetNormalTexture() return old end
    function b:IsEnabled() return self.disabled and 0 or 1 end
    function b:GetButtonState() return self.state or "NORMAL" end
    function b:CreateTexture(name, layer)
        local t = methods.CreateTexture(self,name,layer)
        table.insert(textures,t)
        return t
    end
    local function action() calls = calls + 1 end
    b:SetScript("OnClick",action)
    b:SetScript("OnUpdate",function() calls = calls + 10 end)
    b:SetWidth(82)
    b:SetHeight(22)
    b:SetText("删除")
    DFUI.SkinActionButtons(nil,b,b)
    assert(table.getn(textures)==4 and old:GetAlpha()==0 and left:GetAlpha()==0)
    assert(textures[1]:GetWidth()==12 and textures[3]:GetWidth()==12)
    checkFace(textures,0)
    assert(b:GetScript("OnClick")==action and b:GetWidth()==82 and label.size==13)
    assert(label.flags=="OUTLINE" and label.shadow[1]==1 and label.shadow[2]==-1)
    assert(label.shadowColor[1]==0 and label.shadowColor[4]==1)
    local update=b:GetScript("OnUpdate")
    b.state="PUSHED"
    update()
    checkFace(textures,32)
    b:Disable()
    update()
    assert(textures[4]:GetAlpha()==0)
    assert(label.flags=="" and label.shadow[2]==-1 and label.size==13)
    checkFace(textures,64)
    b.state="NORMAL"
    b:Enable()
    b:SetText("退回给发件人")
    update()
    assert(textures[4]:GetAlpha()==1 and label.size<13)
    assert(label.flags=="OUTLINE" and label.shadow[2]==-1)
    checkFace(textures,0)
    b:SetWidth(160)
    update()
    assert(label.size==13 and b:GetText()=="退回给发件人")
    b:GetScript("OnClick")()
    assert(calls==41)
    b:SetWidth(22)
    update()
    assert(textures[1]:GetWidth()==8 and textures[3]:GetWidth()==8)
    log("PASS: native action button states, original scripts, dynamic width, labels and duplicate skinning")
end

-- Small profession controls must leave room for the central slice.
do
    local first=table.getn(frames)+1
    local b=DFUI.CreateActionButton(UIParent,20,"+")
    local slices={}
    for i=first,table.getn(frames) do
        local t=frames[i]
        if t.parent==b and t.kind=="Texture" then table.insert(slices,t) end
    end
    assert(table.getn(slices)==4)
    assert(slices[1]:GetWidth()+slices[3]:GetWidth()<b:GetWidth()-2)
    checkFace(slices,0)
    b:GetScript("OnEnter")()
    assert(b.label.color[3]==1)
    b:GetScript("OnMouseDown")()
    checkFace(slices,32)
    b:SetEnabledDF(false)
    b:GetScript("OnMouseUp")()
    b:GetScript("OnMouseDown")()
    checkFace(slices,64)
    assert(slices[4]:GetAlpha()==0 and b.label.color[1]==0.5)
    assert(b.label.flags=="" and b.label.shadow[2]==-1)
    b:SetLabel("-",11)
    assert(b.label.size==11 and b.label.flags=="")
    b:GetScript("OnLeave")()
    b:SetEnabledDF(true)
    assert(slices[4]:GetAlpha()==1 and b.label.color[3]==0)
    assert(b.label.flags=="OUTLINE" and b.label.size==11 and b.label.shadow[2]==-1)
    b:GetScript("OnMouseDown")()
    checkFace(slices,32)
    b:GetScript("OnMouseUp")()
    checkFace(slices,0)
    log("PASS: DF button atlas, bevel, shadow mask, narrow caps, hover, disabled and pressed states")
end

UIFrameFadeRemoveFrame=function(frame) frame.removed=true end
UIFrameFadeOut=function(frame) frame.fadeInfo={} end
for _,mode in ipairs({"closing","closed","minimized"}) do
    B:OpenConfig(1)
    if mode=="minimized" then click(button("最小化")) else click(button("关闭")) end
    if mode~="closing" then
        for _,f in ipairs({B.mainFrame,B.titleFrame}) do
            if f.fadeInfo then f:SetAlpha(0) f.fadeInfo.finishedFunc(f.fadeInfo.finishedArg1) end
        end
    end
    DFUI.Assist.OpenConfig()
    assert(B.selectedTab==17)
    for _,f in ipairs({B.mainFrame,B.titleFrame}) do
        assert(f:IsShown() and f:GetAlpha()==1 and not f.fadeInfo)
    end
end
log("PASS: assist shortcut during fade, after close, and while minimized")

-- A second toggle before the fade has completed should reopen immediately.
B:OpenConfig(1)
SlashCmdList.DFUI()
assert(B.mainFrame.fadeInfo)
SlashCmdList.DFUI()
assert(B.mainFrame:IsShown() and not B.mainFrame.fadeInfo and not B.titleFrame.fadeInfo,"rapid reopen failed")
click(button("最小化"))
click(button("还原"))
assert(B.mainFrame:IsShown() and not B.mainFrame.fadeInfo,"rapid restore failed")
local controls={}
local original=T.CreateCheckbox
T.CreateCheckbox=function(parent,name,mod,key,noCall)
    local f=original(parent,name,mod,key,noCall)
    controls[mod]=f
    return f
end
run("Gui-mods")
for k in pairs(DFUI.modules) do
    if not string.find(string.upper(k),"^GUI%-") then
        local cb=assert(controls[k],k)
        assert(cb.label:GetText()~=k,k)
        assert(-cb.parent.y-cb.y+20<=B.scrollChildren[4]:GetHeight(),k)
    end
end
assert(controls.GuildRegistrar.label:GetText()=="公会注册员")
local toggle=button("全选/取消全部面板皮肤")
click(toggle)
click(toggle)
assert(controls.GuildRegistrar:GetChecked())
for name in pairs(DFUI.modules) do DFUI.performance[name]={time=.05,memory=12} end
local first=table.getn(frames)+1
B.scrollChildren[2].IsVisible=function() return true end
run("Gui-info")
for i=first,table.getn(frames) do
    local update=frames[i]:GetScript("OnUpdate")
    if update then this=frames[i] update() end
end
assert(B.scrollChildren[2]:GetHeight()>1800)
log("PASS: module coverage, labels, info and module page heights, guild registrar group toggle")

DFUI.errors.prefs.onlyDFUI=false
for i=1,50 do
    DFUI.errors.list[i]={date="12-12 12:34:56",n=i,src="DFUI",msg="第"..i.."条 "..string.rep("汉字",20)}
end
run("Gui-bugs")
local nextPage=button("下一页")
local prevPage=button("上一页")
assert(prevPage.disabled)
local perPage=B.scrollChildren[16].diagnostics.MAX_ROWS_VISIBLE
local pages=math.ceil(50/perPage)
local covered=0
for page=1,pages do
    local first=50-(page-1)*perPage
    for i=first,math.max(1,first-perPage+1),-1 do
        covered=covered+1
        local row=find(function(f) return f.entry==DFUI.errors.list[i] and f:IsShown() end)
        click(row)
        assert(string.find(DFUIBugDetailEdit.text,row.entry.msg,1,true))
        assert(row.msgFS:GetStringWidth()<=146)
    end
    if page<pages then assert(not nextPage.disabled) click(nextPage) end
end
assert(nextPage.disabled and covered==50)
for page=pages,2,-1 do click(prevPage) end
assert(prevPage.disabled and not nextPage.disabled)
click(find(function(f) return f.entry==DFUI.errors.list[50] and f:IsShown() end))
assert(string.find(DFUIBugDetailEdit.text,"第50条",1,true))
log("PASS: 50 diagnostics, paging, truncation and full detail")
do
    local exists,buff=UnitExists,UnitBuff
    UnitExists=function(u) return u=="target" end
    UnitBuff=function(u,i) assert(u=="target") if i==1 or i==32 then return "SomeBuff"..i end end
    click(button("增益检查"))
    assert(string.find(DFUIBugDetailEdit.text,"SomeBuff32") and string.find(DFUIBugDetailEdit.text,"somebuff1"))
    UnitExists=function() return nil end
    UnitBuff=function(u) assert(u=="player") end
    click(button("增益检查"))
    assert(string.find(DFUIBugDetailEdit.text,"增益数量  0") and table.getn(DFUI.errors.list)==50)
    UnitExists,UnitBuff=exists,buff
    log("PASS: buff inspector target, slot 32, player fallback, isolated from error history")
end

local requested
local addonCount=2
GetNumAddOns=function() return addonCount end
GetAddOnInfo=function(i) return "Demo"..i,"插件"..i,nil,i==1 end
EnableAddOn=function(id) requested=id end
DisableAddOn=function(id) requested=-id end
function methods:GetParent() return self.parent end
function methods:GetVerticalScroll() return self.offset or 0 end
function methods:SetVerticalScroll(y) self.offset=y end
run("Addons")
local addonTitle=find(function(f) return f.parent==DFUI.addonFrame and f.text=="插件管理" end)
assert(addonTitle.y==-11 and addonTitle.size==16 and addonTitle.shadow[2]==-1)
assert(DFUI.addonFrame.titleBand and DFUI.addonFrame.dfSettingsRoot)
local function check(id) return find(function(f) return f.kind=="CheckButton" and f.id==id end) end
local cb=check(1)
assert(cb:GetChecked() and not check(2):GetChecked())
cb:SetChecked(false)
click(cb)
assert(requested==-1)
cb.parent.parent:GetScript("OnEvent")()
local reload=find(function(f) return f.parent==DFUI.addonFrame and f.kind=="Button" and type(f.text)=="table" and f.text.text=="重载界面" end)
assert(not cb:GetChecked() and not reload.disabled)
assert(find(function(f) return f.parent==cb.parent and f.text=="重载后禁用" end))
check(2):SetChecked(true)
click(check(2))
cb.parent.parent:GetScript("OnEvent")()
assert(requested==2 and check(2):GetChecked() and not cb:GetChecked())
cb:SetChecked(true)
click(cb)
check(2):SetChecked(false)
click(check(2))
assert(reload.disabled)
assert(find(function(f) return f.parent==cb.parent and f.text=="已启用，尚未加载" end))
log("PASS: pending add-on state survives refresh and load-on-demand is enabled")
do
    local scroll=cb.parent.parent.parent
    local bar=find(function(f) return f.parent==DFUI.addonFrame and f.thumb and f.track end)
    assert(not bar:IsShown() and scroll.height==16*25 and cb.dfCheck)
    assert(reload.dfPanelState=="-disabled")
    local function header(value)
        return find(function(f) return f.parent==DFUI.addonFrame and f.text==value end)
    end
    assert(header("插件").x==scroll.x+cb.width+cb.label.x)
    local status=find(function(f) return f.parent==cb.parent and f.text=="已启用，尚未加载" end)
    assert(header("状态").x==scroll.x+status.x and status.x+status:GetStringWidth()<=scroll.width)
    addonCount=42
    DFUI.addonFrame:GetScript("OnShow")()
    assert(bar:IsShown() and bar.lastMaxOffset==26*25)
    assert(check(16).parent:IsShown() and not check(17).parent:IsShown())
    arg1=-1
    scroll:GetScript("OnMouseWheel")()
    arg1=.1
    scroll:GetScript("OnUpdate")()
    scroll:GetScript("OnUpdate")()
    assert(scroll.offset==100 and bar.lastOffset==100 and not scroll:GetScript("OnUpdate"))
    arg1=-20
    scroll:GetScript("OnMouseWheel")()
    arg1=.1
    scroll:GetScript("OnUpdate")()
    assert(scroll.offset==650 and not check(26).parent:IsShown() and check(42).parent:IsShown())
    addonCount=2
    cb.parent.parent:GetScript("OnEvent")()
    assert(scroll.offset==0 and not bar:IsShown() and cb.parent:IsShown() and not check(3).parent:IsShown())
    log("PASS: add-on panel column alignment, scrollbar, final row, list shrink and disabled reload")
end

local N=DFUI.Tweaks
N.state={}
N.external={}
N.unknown={}
local plan={name="Test",legacy={},rows={{label="自定义颜色测试",group=1,source="自定义参数",
    current={.3,.3,.3},value={.8,.8,.8},selectable=true,id=12}}}
N:ShowMigration(plan)
local f=N.dialog
checkTitle(find(function(o) return o.parent==f and type(o.text)=="string" and string.find(o.text,"迁移与恢复",1,true) end),21)
log("PASS: scaled panel and group titles, font switching, addon and migration dialogs")
local hover=find(function(o) return o.parent==f and o.x==356 and o:GetScript("OnEnter") end)
this=hover
hover:GetScript("OnEnter")()
assert(string.find(GameTooltip.lastLine,"0.80/0.80/0.80",1,true))
local swatch=find(function(o) return o.parent==f and o.rgb and o.rgb[1]==.8 end)
assert(swatch.x+swatch.width<620 and swatch:IsShown())
log("PASS: migration color swatch and full RGB detail on "..locale.." ".._VERSION)

-- Legacy preferences cannot change runtime ownership. Conflict guards are read-only.
local src=N.sources[16]
ShaguTweaks={mods={[src[1]]={enable=noop}}}
ShaguTweaks_config={[src[1]]=0}
local preview={name="Test",legacy={casting=true},rows={
    {label=src[2],group=2,source="保留原值",current=true,value=true,id=16}}}
N:CheckOwners()
N:ShowMigration(preview)
assert(N:Own(16) and ShaguTweaks.mods[src[1]].enable==noop)
ShaguTweaks_config[src[1]]=1
N:CheckOwners()
N:ShowMigration(preview)
assert(not N:Own(16) and ShaguTweaks.mods[src[1]].enable==noop)
assert(ShaguTweaks_config[src[1]]==1 and preview.legacy.casting)
ShaguTweaks=nil
N:CheckOwners()
assert(N:Own(16))
log("PASS: read-only conflict detection and no saved delegation")

-- Use fresh account tables to exercise the real login, save and reload path.
do
    DFUI_PROFILES={
        Default={Player={nameSize=9,manaSize=9,levelSize=9,healthSize=16,frameFont="Prototype",noPercent=true},
            Target={nameSize=9,manaSize=9,levelSize=9,healthSize=15}},
        Custom={Player={nameSize=14,manaSize=8,levelSize=9,healthSize=9},
            Target={nameSize=9,manaSize=10,levelSize=12,healthSize=17}},
    }
    DFUI_DB_SETUP={lastVersionCheck={version="2.1"}}
    DFUI_SettingsHistory={Custom={"Target.nameSize","Player.healthSize"}}
    DFUI_TweaksMigration,DFUI_NameplateMigration,DFUI_CUR_PROFILE,DFUI.tempDB={},{},{},{}
    DFUI:InitTempDB()
    local player,target=DFUI.tempDB.Player,DFUI.tempDB.Target
    for _,unit in ipairs({player,target}) do
        assert(unit.nameSize==12 and unit.manaSize==11 and unit.levelSize==10)
    end
    assert(player.healthSize==16 and target.healthSize==15 and player.frameFont=="Prototype" and player.noPercent)
    local other=DFUI_PROFILES.Custom
    assert(other.Player.nameSize==14 and other.Player.manaSize==8 and other.Player.levelSize==10 and other.Player.healthSize==9)
    assert(other.Target.nameSize==9 and other.Target.manaSize==10 and other.Target.levelSize==12 and other.Target.healthSize==17)
    assert(DFUI_DB_SETUP.unitSizesV1 and DFUI_DB_SETUP.lastVersionCheck.version=="2.1")
    assert(DFUI_SettingsHistory.Custom[1]=="Target.nameSize")
    player.nameSize,target.manaSize=9,9
    DFUI:SaveTempDB()
    DFUI.tempDB={}
    DFUI:InitTempDB()
    assert(DFUI.tempDB.Player.nameSize==9 and DFUI.tempDB.Target.manaSize==9)
    local fresh={}
    assert(DFUI.Typography.UpgradeUnitSizes({},fresh)==0 and fresh.unitSizesV1)
    assert(DFUI.Typography.UpgradeUnitSizes({Import={Player={nameSize=9}}},fresh)==0)
    log("PASS: one-time unit text migration, partial overrides, history, reload and fresh accounts")
end
