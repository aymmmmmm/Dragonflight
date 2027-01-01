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
function methods:CreateFontString(_,_,template)
    local fs=CreateFrame("FontString",nil,self)
    fs._needsFont=template==nil or template==""
    return fs
end
function methods:SetText(s)
    if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
    self.text=s
end
function methods:GetText() return self.text end
function methods:SetFont(path,size,flags) if path~=nil and size~=nil then self._needsFont=false end; self.font=path self.size=size self.flags=flags end
function methods:SetFontObject(o) if o~=nil then self._needsFont=false end end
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
    -- 俄语等长标题会按可用宽度截断，悬停提示保留完整标题。
    local caption=DFUI.L(label)
    return find(function(f)
        if f.kind~="Button" or type(f.text)~="table" then return false end
        local t=f.text
        return t.text==caption or (t.dfFullCaption==caption and t.text==t.dfClipped and t.text~="")
    end)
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
assert(string.find(T.FontNote("Prototype","globalFont"),env.GetFontPath("Prototype"),1,true))
assert(string.find(T.FontNote("Expressway","globalFont"),T.GUIFont(),1,true))
-- 随附字体没有韩文和俄文字形，这两种语言回到客户端字体
if locale=="koKR" or locale=="ruRU" then
    assert(env.GetFontPath("BigNoodleTitling")==(STANDARD_TEXT_FONT or env.DFUI_FONT_PATHS["FRIZQT__.TTF"]))
    assert(env.GetFontPath("Prototype")==env.GetFontPath("BigNoodleTitling"))
    assert(env.GetFontPath("Hooge")==env.DFUI_FONT_PATHS.Hooge)
else
    assert(env.GetFontPath("Expressway")==env.DFUI_FONT_PATHS[T.FontChoice("Expressway","frameFont")])
    assert(env.GetFontPath("BigNoodleTitling")==env.DFUI_FONT_PATHS.BigNoodleTitling)
end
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
assert(early.font==env.GetFontPath("BigNoodleTitling"))
run("GUI-Dragonflight")
assert(B.clamped)
DFUI:SetTempDB("GUI-Dragonflight","globalFont","Prototype")
local late=T.CreateFont(UIParent,12,"中文 abc")
assert(pageTitle.font==late.font and groupTitle.font==late.font)
checkTitle(pageTitle,42)
assert(early.font==late.font and late.font==env.GetFontPath("Prototype") and early.size==18)
do
    local original=STANDARD_TEXT_FONT
    STANDARD_TEXT_FONT="Fonts\\NativeClient.ttf"
    if locale=="zhTW" then
        assert(T.GUIFont()==STANDARD_TEXT_FONT and cfg.globalFont=="Prototype")
        assert(env.GetFontPath("Prototype")==env.DFUI_FONT_PATHS.Prototype)
    end
    local style=DFUI.Typography
    local label=T.CreateText(UIParent,"body","")
    local hp=style.unit.healthSize
    for i=1,20 do
        local face=math.mod(i,2)==1 and "FRIZQT__.TTF" or "Prototype"
        DFUI:SetTempDB("GUI-Dragonflight","globalFont",face)
        for _,zoom in ipairs({1,1.5,.7,1}) do
            cfg.guiFontScale=zoom
            T.StyleText(label,"body")
            local size=T.ScaledSize(13)
            label:SetText("Dragonflight 12345678")
            T.FitCaption(label,56,T.GUIFont(),size,"")
            assert(DFUI.MeasureWidth(label:GetText(),label)<=56)
            T.FitCaption(label,500,T.GUIFont(),size,"")
            assert(label:GetText()=="Dragonflight 12345678" and label.size==size)
            assert(label.font==T.GUIFont() and label.flags=="" and style.unit.healthSize==hp)
        end
        assert(label.size==13 and label.shadow[1]==1 and label.shadow[2]==-1)
    end
    cfg.guiFontScale=1.5
    STANDARD_TEXT_FONT=original
    style.Sync() T.RefreshFonts()
    log("PASS: 20 face switches, caption recovery, scale round trips, independent combat sizes")
end
local fs=UIParent:CreateFontString()
fs:SetFont(early.font,9,"")
for _,v in ipairs({"小明","小明哥","Fireball"}) do assert(env.AbbreviateName(v,fs)==v) end
assert(DFUI.TruncateToWidth("小明哥ABC",30,fs)=="小明…")
fs:SetFont(early.font,15,"")
assert(DFUI.TruncateToWidth("小明哥ABC",30,fs)=="小…")
assert(DFUI.TruncateToWidth("小明哥",0,fs)=="" and DFUI.TruncateToWidth("ABC",10,fs)=="A")
do
    local original=methods.GetStringWidth
    function methods:GetStringWidth()
        local text=self.text
        self.text=string.gsub(string.gsub(text,"|c%x%x%x%x%x%x%x%x",""),"|r","")
        local w=original(self)
        self.text=text
        return w+4
    end
    fs:SetFont("OutlineProbe",13,"OUTLINE")
    for _,name in ipairs({"东部王国","銀松森林","별빛마을","Étoile","Алексей","Quest"}) do
        local _,_,first=string.find(name,"^(.[\128-\191]*)")
        local w=DFUI.MeasureWidth(first,fs)
        assert(DFUI.TruncateToWidth(name,w-1,fs)=="")
        assert(DFUI.TruncateToWidth(name,w,fs)==first)
        local limit=DFUI.MeasureWidth(first.."…",fs)
        local short=DFUI.TruncateToWidth(name,limit,fs)
        assert(short==first.."…")
    end
    assert(DFUI.TruncateToWidth("|cff00ff00银松森林|r",30,fs)=="|cff00ff00银|r…")
    assert(DFUI.TruncateToWidth("银松森林",30,fs)=="银…")
    assert(DFUI.TruncateToWidth("银松森林",56,fs)=="银松森林")
    methods.GetStringWidth=original
end
log("PASS: font coverage, late creation, switching, UTF-8 truncation and font-size cache")
do
    local style=DFUI.Typography
    do
        local fs=UIParent:CreateFontString()
        local writes=0
        function fs:SetFont(path,size,flags)
            if path~=nil and size~=nil then self._needsFont=false end
            assert(flags=="OUTLINE")
            writes=writes+1
        end
        for i=1,100 do style.CombatFont(fs,style.face,10) end
        assert(writes==1)
        style.CombatFont(fs,style.face,11)
        style.CombatFont(fs,env.DFUI_FONT_PATHS.Expressway,11)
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
    local offline=DFUI.L("离线")
    local compact={frFR="H. L.",esES="Desc.",ruRU="Вне",koKR="오프"}
    local function checkOffline(width,status,visible)
        style.RaidName(v,"星辰法师","离线",width)
        local suffix=visible~="" and (" "..visible) or ""
        assert(v.text=="|cff999999"..status.."|r"..suffix,v.text)
        assert(DFUI.MeasureWidth(status..suffix,v)<=width,v.text)
    end
    local expected={zhCN="星…",zhTW="星…",frFR="星…",esES="星…",koKR="星…"}
    checkOffline(60,compact[locale] or offline,expected[locale] or "星")
    checkOffline(160,offline,"星辰法师")
    -- 恰好能显示名字首字时保留全称。分行显示不需要为名字留白。
    local fit=DFUI.MeasureWidth(offline.." 星",v)
    checkOffline(fit,offline,"星")
    assert(style.RaidStatus("离线",v,fit)==offline)
    if locale=="frFR" or locale=="koKR" then
        assert(style.RaidStatus("离线",v,60)==offline)
    end
    local shortest=(locale=="zhCN" or locale=="zhTW") and offline or DFUI.L("断线")
    checkOffline(DFUI.MeasureWidth(shortest,v),shortest,"")
    style.RaidName(v,"星辰法师","死亡",60)
    if locale=="zhCN" then assert(v.text=="死亡 星…")
    elseif locale=="enUS" then assert(string.find(v.text,"Dead ",1,true)==1 and DFUI.MeasureWidth(v.text,v)<=60) end
    style.RaidName(v,"星辰法师",nil,60)
    assert(v.text=="星辰法师")
    for _,name in ipairs({"星辰","별빛","Étoile","Алексей","Celine"}) do
        local _,_,first=string.find(name,"^(.[\128-\191]*)")
        style.RaidName(v,name,nil,11)
        assert(v.text==first and DFUI.MeasureWidth(v.text,v)<=11)
    end
    assert(style.BuffTimerSize(9,60)==8 and style.BuffTimerSize(9,59.9)==9 and style.BuffTimerSize(6,3600)==6)
    assert(style.AuraTime(75,"White + Red",true)=="2|cffff6666m|r")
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
assert(not next(controls))
DFUI.gui.Settings:EnsureSettingsTab(4)
for k in pairs(DFUI.modules) do
    if not string.find(string.upper(k),"^GUI%-") then
        local cb=assert(controls[k],k)
        assert(cb.label:GetText()==DFUI.L(DFUI.gui.moduleLabels[k]) and DFUI.gui.moduleLabels[k]~=k,k)
        assert(-cb.parent.y-cb.y+20<=B.scrollChildren[4]:GetHeight(),k)
        -- The label starts five units after the box and must not cover the
        -- adjacent module or its click target, even at large font sizes.
        local right=cb.x+cb:GetWidth()+5+cb.label:GetStringWidth()
        assert(right<=cb.parent:GetWidth()-15,k)
        for _,other in pairs(controls) do
            if cb.parent==other.parent and cb.y==other.y and cb.x<other.x then
                assert(right+8<=other.x,k)
            end
        end
    end
end
assert(controls.GuildRegistrar.label:GetText()==DFUI.L("公会注册员"))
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
local addonTitle=find(function(f) return f.parent==DFUI.addonFrame and f.text==DFUI.L("插件管理") end)
assert(addonTitle.y==-11 and addonTitle.size==16 and addonTitle.shadow[2]==-1)
assert(DFUI.addonFrame.titleBand and DFUI.addonFrame.dfSettingsRoot)
local function check(id) return find(function(f) return f.kind=="CheckButton" and f.id==id end) end
local cb=check(1)
assert(cb:GetChecked() and not check(2):GetChecked())
cb:SetChecked(false)
click(cb)
assert(requested==-1)
cb.parent.parent:GetScript("OnEvent")()
local reload=find(function(f) return f.parent==DFUI.addonFrame and f.kind=="Button" and type(f.text)=="table" and f.text.text==DFUI.L("重载界面") end)
assert(not cb:GetChecked() and not reload.disabled)
assert(find(function(f) return f.parent==cb.parent and f.text==DFUI.L("重载后禁用") end))
check(2):SetChecked(true)
click(check(2))
cb.parent.parent:GetScript("OnEvent")()
assert(requested==2 and check(2):GetChecked() and not cb:GetChecked())
cb:SetChecked(true)
click(cb)
check(2):SetChecked(false)
click(check(2))
assert(reload.disabled)
assert(find(function(f) return f.parent==cb.parent and f.text==DFUI.L("已启用，尚未加载") end))
log("PASS: pending add-on state survives refresh and load-on-demand is enabled")
do
    local scroll=cb.parent.parent.parent
    local bar=find(function(f) return f.parent==DFUI.addonFrame and f.thumb and f.track end)
    assert(not bar:IsShown() and scroll.height==16*25 and cb.dfCheck)
    assert(reload.dfPanelState=="-disabled")
    local function header(value)
        return find(function(f) return f.parent==DFUI.addonFrame and f.y==-46 and f.text==DFUI.L(value) end)
    end
    assert(header("插件").x==scroll.x+cb.width+cb.label.x)
    local status=find(function(f) return f.parent==cb.parent and f.text==DFUI.L("已启用，尚未加载") end)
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
checkTitle(find(function(o) return o.parent==f and type(o.text)=="string" and string.find(o.text,DFUI.L("迁移与恢复"),1,true) end),21)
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

-- 角色表：字号、颜色都取自统一档位，T.Apply 和 T.Color 在各状态下给出表中的取值。
do
    local style=DFUI.Typography
    local fixed={
        windowTitle={16,"shadow","gold"}, headline={20,"shadow","white"}, groupTitle={14,"shadow","gold"},
        body={13,"shadow","white"}, note={12,"shadow","hint"}, button={14,"both","gold"}, danger={14,"both","red"},
        tab={12,"shadow","gold"}, subTab={13,"shadow","gold"}, check={13,"shadow","white"}, value={13,"shadow","white"},
        option={13,"shadow","hint"}, input={13,"shadow","white"}, placeholder={13,"shadow","hint"},
        rowMain={13,"shadow","white"}, rowSub={12,"shadow","hint"}, count={12,"outline","white"},
        stack={10,"outline","white"}, barValue={12,"outline","white"}, barName={12,"shadow","gold"},
        alert={13,"outline","gold"}, inkTitle={16,"none","black"}, inkSection={14,"none","black"},
        inkBody={13,"none","black"}, inkState={13,"none","ink"},
    }
    local states={"hover","selected","disabled"}
    local function known(color)
        for _,c in ipairs(style.palette) do if c==color then return true end end
    end
    for key,rgb in pairs({rewardTitle={.902,.788,.671},previewTitle={.91,.86,.73},previewNote={.86,.81,.71}}) do
        local c=style[key]
        assert(known(c) and c[1]==rgb[1] and c[2]==rgb[2] and c[3]==rgb[3],key)
    end
    local function same(fs,c)
        return fs.color[1]==c[1] and fs.color[2]==c[2] and fs.color[3]==c[3]
    end
    for role in pairs(fixed) do assert(style.style[role],role) end
    for role,spec in pairs(style.style) do
        local want=assert(fixed[role],"未登记的角色 "..role)
        assert(spec.size==want[1] and spec.effect==want[2] and spec.color==style[want[3]],role)
        local allowed=spec.size>=18
        for _,size in ipairs(style.roles) do allowed=allowed or size==spec.size end
        assert(allowed and known(spec.color),role)
        for _,state in ipairs(states) do assert(not spec[state] or known(spec[state]),role.." "..state) end
        for i=0,3 do
            local state=states[i]
            local color=state and spec[state] or spec.color
            local r,g,b=style.Color(role,state)
            assert(r==color[1] and g==color[2] and b==color[3],role)
            local outline=spec.effect=="outline" or spec.effect=="both" and state~="disabled"
            local shadow=spec.effect=="shadow" or spec.effect=="both"
            local fs=UIParent:CreateFontString()
            assert(style.Apply(fs,role,state)==fs)
            assert(fs.font==style.face and fs.size==spec.size and fs.flags==(outline and "OUTLINE" or ""),role)
            assert(fs.shadow[1]==(shadow and 1 or 0) and fs.shadow[2]==(shadow and -1 or 0),role)
            assert(same(fs,color),role)
            -- 面板自带 0.5 缩放时字号加倍，size 覆盖后同样折算。
            style.Apply(fs,role,state,.5)
            assert(fs.size==spec.size*2 and same(fs,color),role)
            style.Apply(fs,role,state,.5,11)
            assert(fs.size==22 and fs.flags==(outline and "OUTLINE" or ""),role)
            style.Apply(fs,role,state,nil,11)
            assert(fs.size==11,role)
        end
    end
    -- 设置窗口的按钮用阴影，悬停、选中、禁用按角色表变色，调用方的脚本照常执行。
    local calls=0
    local b=T.CreateButton(UIParent,"测试",80,24,true)
    local button,sub=style.style.button,style.style.subTab
    b:SetScript("OnEnter",function() calls=calls+1 end)
    assert(b.text.flags=="" and b.text.shadow[2]==-1 and b.text.size==T.ScaledSize(style.body) and same(b.text,button.color))
    b:GetScript("OnEnter")()
    assert(calls==1 and same(b.text,button.hover))
    b:Disable()
    assert(same(b.text,button.disabled))
    b:Enable()
    assert(same(b.text,button.color))
    T.ButtonRole(b,"subTab",true)
    assert(same(b.text,sub.selected))
    b:GetScript("OnEnter")() b:GetScript("OnLeave")()
    assert(same(b.text,sub.selected))
    T.ButtonRole(b,"danger")
    assert(same(b.text,style.style.danger.color))
    b.text:SetTextColor(.4,1,.4)
    b:GetScript("OnEnter")()
    assert(same(b.text,style.green))
    log("PASS: text roles, sizes, effects, colours, states, panel scale and settings buttons")
end

-- 源码检查：文字只能使用统一的字体、字号、颜色和 T.New，防止再写出分散的取值。
-- 文件清单取自两份 toc，run_native.py 会把 toc 和清单里的文件一起复制到隔离目录。
do
    local style=DFUI.Typography
    -- 去掉注释并保留换行，字符串原样保留，行号不变。
    local function strip(src)
        local out,pos={},1
        while true do
            local at,_,char=string.find(src,"([\"'%-%[])",pos)
            if not at then break end
            local stop,comment=at,nil
            if char=="-" then
                if string.sub(src,at,at+3)=="--[[" then
                    local _,last=string.find(src,"]]",at+4,true)
                    stop,comment=last or string.len(src),true
                elseif string.sub(src,at,at+1)=="--" then
                    stop,comment=(string.find(src,"\n",at,true) or string.len(src)+1)-1,true
                end
            elseif char=="[" then
                if string.sub(src,at,at+1)=="[[" then
                    local _,last=string.find(src,"]]",at+2,true)
                    stop=last or string.len(src)
                end
            else
                stop=at+1
                while stop<=string.len(src) and string.sub(src,stop,stop)~=char do
                    stop=stop+(string.sub(src,stop,stop)=="\\" and 2 or 1)
                end
            end
            table.insert(out,string.sub(src,pos,at-1))
            local part=string.sub(src,at,stop)
            table.insert(out,comment and string.gsub(part,"[^\n]","") or part)
            pos=stop+1
        end
        table.insert(out,string.sub(src,pos))
        return table.concat(out)
    end
    -- 从左括号之后读出各个实参，括号和字符串里的逗号不分隔。
    local function arguments(src,pos)
        local list,depth,start={},0,pos
        while true do
            local at,_,char=string.find(src,"([%(%){}%[%]\"',])",pos)
            if not at then return list end
            pos=at+1
            if char=="\"" or char=="'" then
                while pos<=string.len(src) and string.sub(src,pos,pos)~=char do
                    pos=pos+(string.sub(src,pos,pos)=="\\" and 2 or 1)
                end
                pos=pos+1
            elseif char=="(" or char=="{" or char=="[" then depth=depth+1
            elseif char=="," then
                if depth==0 then table.insert(list,string.sub(src,start,at-1)) start=pos end
            elseif depth==0 then
                table.insert(list,string.sub(src,start,at-1))
                return list
            else depth=depth-1 end
        end
    end
    local function number(value)
        local _,_,digits=string.find(value or "","^%s*([%d%.]+)%s*$")
        return digits and tonumber(digits)
    end
    local function inPalette(r,g,b)
        for _,c in ipairs(style.palette) do
            if c[1]==r and c[2]==g and c[3]==b then return true end
        end
    end
    local paletteHex,codeExempt={},{}
    for _,c in ipairs(style.palette) do
        paletteHex[string.format("%02x%02x%02x",math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5))]=true
    end
    for file in string.gfind([[
        core/compat.lua core/core.lua core/error.lua libs/libabsorb.lua
        libs/libhealth.lua modules/assist/core.lua modules/assist/linkpfquest.lua modules/assist/locales.lua
        modules/assist/mobinfo.lua modules/assist/repair.lua modules/assist/sell.lua modules/bags/inventory.lua
        modules/bars/profiles.lua modules/chat/native.lua modules/dftex.lua modules/frames/frames.lua
        modules/gui/bugs.lua modules/loot/roll.lua modules/map/map.lua modules/map/worldmap.lua
        modules/panels/mail.lua modules/panels/mailbatch.lua modules/panels/recipetracker.lua modules/panels/spellbook.lua
        modules/panels/tradeskill.lua modules/panels/trainerdata.lua modules/unit/healpredict.lua modules/unit/mini.lua
        modules/unit/raid.lua modules/unit/raidindicators.lua modules/unit/shield.lua]],"%S+") do codeExempt[file]=true end
    local function allowedSize(size)
        if size>=18 then return true end
        for _,role in ipairs(style.roles) do if role==size then return true end end
    end
    local function scan(file,src)
        src=strip(src)
        local found={}
        local function report(at,rule,detail)
            local _,line=string.gsub(string.sub(src,1,at),"\n","")
            table.insert(found,file..":"..(line+1).." "..rule.." "..detail)
        end
        local function calls(method,check)
            local pos=1
            while true do
                local at,last=string.find(src,method.."%s*%(",pos)
                if not at then return end
                check(at,arguments(src,last+1))
                pos=last+1
            end
        end
        local pos,exempt=1,0
        while true do
            local at,last=string.find(src,"[\"'][Ff][Oo][Nn][Tt][Ss][\\/]",pos)
            if not at then break end
            -- core/tools.lua 的字体表和找不到字体时的回退各保留一处。
            if file=="core/tools.lua" and exempt<2 and string.find(src,"^\"Fonts\\\\FRIZQT__%.TTF\"",at) then exempt=exempt+1
            else report(at,"(a)",string.sub(src,at,at+28)) end
            pos=last+1
        end
        calls(":CreateFontString",function(at,args)
            local template=args[3] or ""
            for _,family in ipairs({"GameFont","NumberFont","QuestFont"}) do
                if string.find(template,"[\"']"..family) then report(at,"(b)",template) end
            end
        end)
        calls(":SetTextColor",function(at,args)
            local r,g,b=number(args[1]),number(args[2]),number(args[3])
            if r and g and b and not inPalette(r,g,b) then report(at,"(c)",r..","..g..","..b) end
        end)
        calls(":SetFont",function(at,args)
            local size=number(args[2])
            if size and not allowedSize(size) then report(at,"(d)",tostring(size)) end
        end)
        -- (e) 写在字符串里的颜色代码也只能取色板里的值；聊天提示、调试输出和有固定含义的颜色所在的文件除外。
        if not codeExempt[file] then
            local pos=1
            while true do
                local at,last,hex=string.find(src,"|c[fF][fF](%x%x%x%x%x%x)",pos)
                if not at then break end
                -- 天赋聊天链接沿用客户端约定的颜色，普通文本仍受色板限制。
                local talent=file=="modules/ui/talents.lua" and hex=="71D5FF"
                    and string.sub(src,last+1,last+9)=="|Htalent:"
                if not talent and not paletteHex[string.lower(hex)] then report(at,"(e)",hex) end
                pos=last+1
            end
        end
        return found
    end
    -- 先确认四条规则都能识别违例，且不会误报注释、动态取值和合规写法。
    local bad=scan("sample.lua",[[
        fs:SetFont("Fonts\\ARIALN.TTF",13,"")
        f:CreateFontString(nil,"OVERLAY",col.font or "GameFontNormal")
        fs:SetTextColor(.9, .9, .9, 1)
        fs:SetFont(path(a,b),15,"")
    ]])
    assert(table.getn(bad)==4,table.concat(bad,"\n"))
    for i,rule in ipairs({"(a)","(b)","(c)","(d)"}) do
        assert(string.find(bad[i],"sample.lua:"..i.." "..rule,1,true),bad[i])
    end
    local talents="modules/ui/talents.lua"
    local link='local link="|cFF71D5FF|Htalent:"'
    assert(table.getn(scan(talents,link))==0)
    assert(table.getn(scan("sample.lua",link))==1)
    assert(table.getn(scan(talents,'local s="|cFF71D5FFtext|r"'))==1)
    assert(table.getn(scan(talents,'local s="|cFF71D5FF|Hitem:"'))==1)
    local good=scan("sample.lua",[[
        -- fs:SetFont("Fonts\\ARIALN.TTF",15,"")
        T.New(f,nil,"OVERLAY","GameFontNormal")
        fs:SetTextColor(1,.82,0,a) fs:SetTextColor(r,.3,.3)
        fs:SetFont(T.face,13,"") fs:SetFont(T.face,21) fs:SetFont(T.face,size*.9)
    ]])
    assert(table.getn(good)==0,table.concat(good,"\n"))

    local seen,count,found={},0,{}
    for _,toc in ipairs({"Dragonflight.toc","Dragonflight-Fix.toc"}) do
        for line in io.lines(toc) do
            local file=string.gsub(string.gsub(line,"%s+$",""),"\\","/")
            local _,_,folder=string.find(file,"^(%a+)/.*%.lua$")
            if (folder=="core" or folder=="libs" or folder=="modules") and not seen[file] then
                seen[file]=true
                count=count+1
                local handle=assert(io.open(file,"rb"))
                local src=handle:read("*a")
                handle:close()
                for _,item in ipairs(scan(file,src)) do table.insert(found,item) end
            end
        end
    end
    assert(count>100 and seen["core/typography.lua"] and seen["core/fix.lua"] and seen["modules/gui/tools.lua"])
    assert(table.getn(found)==0,table.getn(found).." 处文字没有使用统一标准：\n"..table.concat(found,"\n"))
    log("PASS: "..count.." source files use the shared font, sizes, palette and text factory")
end
