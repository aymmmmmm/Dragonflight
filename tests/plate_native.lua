-- Real TOC + local frames only. Run through tests/run_native.py.
local log=print
local locale=arg[1]
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a")
file:close()
local stop="local N=DFUI.Tweaks"
assert(loadstring(string.sub(src,1,assert(string.find(src,stop,1,true))-1)))()
local c
    DFUI:InitTempDB()
    c=DFUI.tempDB.Nameplates
    assert(c.enabled and c.renderMode=="full")
    DFUI.tempDB.Ui.showPlates=false
    DFUI.Tweaks.external={}
local now=123
GetTime=function() return now end
local n,created=0,{}
local base=CreateFrame
function CreateFrame(kind,name,parent)
    local f=base(kind,name)
    n=n+1
    created[n]=f
    f.kind,f.parent,f.shown=kind,parent,true
    function f:GetParent() return self.parent end
    function f:GetObjectType() return self.kind end
    function f:SetAlpha(x) self.alpha=x end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetScale(x) self.scale=x end
    function f:GetScale() return self.scale or 1 end
    function f:GetEffectiveScale() return self:GetScale() end
    function f:GetFrameLevel() return 1 end
    function f:GetWidth() return self.w or 100 end
    function f:GetHeight() return self.h or 10 end
    function f:SetWidth(w) self.w=w end
    function f:SetHeight(h) self.h=h end
    function f:SetPoint(point,relative,to,x,y) self.point,self.rel,self.to,self.x,self.y,self.anchorY=point,relative,to,x,y,y end
    function f:GetText() return self.text end
    function f:SetText(t) self.text=t end
    function f:GetTextColor() return 1,1,1,1 end
    function f:GetFont() return "font",12,"" end
    function f:SetFont(path,size) self.path,self.size=path,size return true end
    function f:SetTextColor(...) self.rgb=arg end
    function f:SetBackdrop(t) self.backdrop=t end
    function f:SetBackdropBorderColor(...) self.borderRGB=arg end
    function f:Show() self.shown=true end
    function f:Hide()
        if self.shown and self:GetScript("OnHide") then self:GetScript("OnHide")() end
        self.shown=false
    end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:EnableMouse(flag) self._mouse=flag end
    function f:IsMouseEnabled() return self._mouse end
    function f:GetStatusBarColor() return 1,0,0,1 end
    function f:GetMinMaxValues() return 0,100 end
    function f:GetValue() return 70 end
    function f:GetTexCoord() return 0,0,0,1,1,0,1,1 end
    function f:GetTexture() return self.texture end
    function f:SetTexture(t) self.texture=t end
    function f:GetStringWidth() return 50 end
    function f:GetPoint() return "CENTER",UIParent,"CENTER",0,0 end
    function f:CreateFontString() return CreateFrame("FontString",nil,self) end
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:GetThumbTexture() return self:CreateTexture() end
    function f:GetFontString() return self:CreateFontString() end
    function f:GetNormalTexture() return self:CreateTexture() end
    function f:GetHighlightTexture() return self:CreateTexture() end
    function f:GetStringHeight() return 12 end
    function f:GetNumRegions() return 0 end
    function f:GetVerticalScrollRange() return 0 end
    function f:GetVerticalScroll() return 0 end
    function f:GetNumChildren() return 0 end
    if kind=="Button" and name then _G[name.."Text"]=f:CreateFontString() end
    function f:GetLeft() return 0 end
    function f:GetRight() return 500 end
    function f:GetTop() return 500 end
    function f:GetBottom() return 0 end
    return f
end
function UIParent:GetScale() return .8 end
function UIParent:GetEffectiveScale() return .8 end
function UIParent:GetFrameLevel() return 0 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetComboPoints() return 2 end
SpellIsTargeting=noop
local auraChecks=0
UnitDebuff=function() auraChecks=auraChecks+1 end
UnitBuff=noop
UnitIsPlayer=noop
UnitIsTapped=noop
UnitAffectingCombat=noop
UnitIsDeadOrGhost=noop
UnitIsDead=noop
UnitCanAssist=noop
UnitHealth=function() return 70 end
UnitHealthMax=function() return 100 end
UnitClassification=function() return "normal" end
local target,hover,focus
GetMouseFocus=function() return focus end
UnitExists=function(u)
    if u=="player" then return true,"P" end
    if u=="mouseover" and hover then return true,hover end
    if u=="target" and target then return true,target end
    if u=="G1" or u=="G2" then return true,u end
end
UnitName=function(u)
    if u=="player" then return "player" end
    if UnitExists(u) then return "Twin" end
end
UnitIsUnit=function(a,b)
    local _,u=UnitExists(a)
    local _,v=UnitExists(b)
    return u and u==v
end
local calls={0,0}
ShowNameplates=function() calls[1]=calls[1]+1 end
HideNameplates=ShowNameplates
ShowFriendNameplates=function() calls[2]=calls[2]+1 end
HideFriendNameplates=ShowFriendNameplates
local function plate(name,guid)
    local p=CreateFrame("Button",nil,WorldFrame)
    local hp=CreateFrame("StatusBar",nil,p)
    local border=p:CreateTexture()
    border:SetTexture("Interface\\Tooltips\\Nameplate-Border")
    local glow,label,level,icon,raid=p:CreateTexture(),p:CreateFontString(),p:CreateFontString(),p:CreateTexture(),p:CreateTexture()
    glow:Hide() icon:Hide() raid:Hide()
    label:SetText(name) level:SetText("60")
    p._mouse=true
    function p:GetRegions() return border,glow,label,level,icon,raid end
    function p:GetChildren() return hp end
    function p:GetName(i) if i==1 then return guid end end
    return p
end
local children={}
function WorldFrame:GetNumChildren() return table.getn(children) end
local worldScans=0
function WorldFrame:GetChildren() worldScans=worldScans+1 return unpack(children) end

GetBuildInfo=function() return "1.12.1","5875","Sep 19 2006",11200 end
IsAddOnLoaded=function(name) return name=="Dragonflight" end
GetCVar=function(k) if k=="gxResolution" then return "1920x1080" end return "1" end
SetCVar=noop
strfind,strsub,strlen,strlower,strupper,gsub,format=string.find,string.sub,string.len,string.lower,string.upper,string.gsub,string.format
floor,ceil,abs,max,min,mod=math.floor,math.ceil,math.abs,math.max,math.min,math.mod
MAX_PARTY_MEMBERS,MAX_RAID_MEMBERS=4,40
GameTooltip=CreateFrame("GameTooltip","GameTooltip")
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"
UISpecialFrames={}
GetAddOnInfo=noop
GetNumAddOns=function() return 0 end
UnitLevel=function() return 60 end
GetRealmName=function() return "mock" end
GetNumPartyMembers,GetNumRaidMembers,GetNumFriends=GetNumAddOns,GetNumAddOns,GetNumAddOns
ITEM_QUALITY_COLORS={}
FONT_COLOR_CODE_CLOSE="|r"
for i=0,7 do ITEM_QUALITY_COLORS[i]={hex="|cffffffff"} _G["ITEM_QUALITY"..i.."_DESC"]="rare" end
NONE="None"
SPELLREFLECTSELFOTHER="%2s"
CooldownFrame_SetTimer=noop
local host=DFUI.Plates
assert(not host.active and not ShaguPlates)
c.enabled=false
host:Login()
assert(not host.active and not DFUI_PlatesCharacter)
c.enabled=true
c.renderMode="basic"
host:Login()
assert(not host.active and not DFUI_PlatesCharacter)
c.renderMode="full"
pfUI={nameplates={}}
host:Login()
assert(not host.active)
pfUI=nil
DFUI.Tweaks.external[13]=true
host:Login()
assert(not host.active)
DFUI.Tweaks.external[13]=nil
if arg[2]=="import" then
    ShaguPlates={nameplates={}}
    ShaguPlates_config={nameplates={width="142",glowcolor="0,1,0,0.8",heighthealth="11"}}
    ShaguPlates_profiles={Custom={nameplates={width="167"}}}
    host:Login()
    assert(not host.active and DFUI_PlatesCharacter.config.nameplates.width=="142")
    assert(DFUI_PlatesAccount.profiles.Custom.nameplates.width=="167")
    assert(DFUI_PlatesAccount.profiles.Custom~=ShaguPlates_profiles.Custom)
    assert(DFUI_PlatesCharacter.config.nameplates~=ShaguPlates_config.nameplates)
    ShaguPlates,ShaguPlates_config,ShaguPlates_profiles=nil,nil,nil
elseif arg[2]=="turtle" then
    TargetHPText,TargetHPPercText=CreateFrame(),CreateFrame()
elseif arg[2]=="super" then
    SUPERWOW_VERSION="1"
    SpellInfo=function() return "Moonfire","Rank 1","icon" end
end
if arg[2]~="import" then
    local L,S=DFUI_Libs.libnameplate,DFUI.gui.Settings
    host:Login()
    local char=DFUI_PlatesCharacter
    local style=host.active.config
    assert(L:Mode()=="full" and style.plateLayout=="dragonflight" and not char.previous)
    assert(style.width==86 and style.healthHeight==4 and style.castHeight==8 and style.debuffPosition=="TOP")
    assert(style.borderSize==1 and style.targetHighlight and not style.blizzardBorder and not style.targetGlow)
    assert(style.importantCasts and style.prioritizeDebuffs and style.raidAnchor=="LEFT")
    assert(not host:ClassicPreview().choices[1] and not style.rightAttack and not style.useSharedTimers)
    for _,field in ipairs(host.fields) do assert(not S:Different(field.record),field.path) end
    local button=plate("Twin","G1")
    children,target={button},"G1"
    L:Refresh()
    local d=assert(L.plates[button])
    assert(d.target and d.view.classic.w==86 and d.view.classic.h==4 and not d.view.blizzard)
    assert(d.view.outline.borderRGB[1]==1 and d.view.outline.backdrop.edgeSize==d.view.classic.pixel)
    button:Hide()
    children,target={},nil
    L:Refresh()
    local width=S.entries["full.nameplates.width"]
    assert(host:Edit(width.field,"167") and S:Different(width))
    local raw=char.config
    host.active=nil
    host:Login()
    assert(host.active.config.width==167 and char.config==raw and not char.previous)
    assert(S:ResetPlate(width) and host.active.config.width==86 and not S:Different(width))
    local previous={nameplates={width="135"}}
    DFUI_PlatesCharacter={config={},previous=previous}
    host.active=nil
    host:Login()
    assert(DFUI_PlatesCharacter.previous==previous and not next(DFUI_PlatesCharacter.config))
    -- Keep exercising the old sparse decoder, resets and manual adoption below.
    DFUI_PlatesCharacter={config={dfui={plateLayout="legacyLayout"}}}
    host.active=nil
    log("PASS: fresh full classic first render, relog, reset and undo preservation",locale)
end
host:Login()
local s=assert(host.active)
local L=DFUI_Libs.libnameplate
assert(not ShaguPlates and not ShaguPlates_config and not s.env and not s.nameplates)
assert(SlashCmdList.DFUIPLATES and SLASH_DFUIPLATES1=="/dfplates" and not SlashCmdList.SHAGUPLATES)
local previousFields,extension=0,0
for _,field in ipairs(host.fields) do
    if not field.def.source and field.def.key~="rightAttack" and field.def.key~="useSharedTimers" then
        extension=extension+1
    else previousFields=previousFields+1 end
end
assert(s.invalid==0 and previousFields==109 and extension==8 and s.config.debuffSpacing==1 and s.config.plateLayout=="legacyLayout")
assert(not s.config.importantCasts and not s.config.prioritizeDebuffs and not s.config.friendlyNameOnly
    and not s.config.nameOnlyThrough and not s.config.attackMarker and not s.config.controlMarker)
if arg[2]=="import" then assert(s.config.width==142 and s.config.glowColorAlpha==.8) end
local bad=host:Read({nameplates={width=0,healthtexture="bogus",glowcolor="-1,0,0,1",heighthealth=13,showhp=false}})
assert(bad.invalid==3 and bad.config.width==120 and bad.config.healthHeight==13 and bad.config.healthTexture=="bar")
-- Round trip all controls, rather than counting schema rows as edits.
local settings=DFUI.gui.Settings
local original=DFUI.Tweaks.Clone(DFUI_PlatesCharacter.config)
local defaults=host:Read({})
for _,r in ipairs(host.fields) do
    local d=r.def
    local value
    if d.kind=="boolean" then value=d.default and "0" or "1"
    elseif d.kind=="choice" or d.key=="minImprovements" then
        value=tostring(d.spec[1]==defaults.config[d.key] and d.spec[2] or d.spec[1])
    elseif d.kind=="number" then
        value=tostring(d.default==d.spec[2] and d.default-d.spec[3] or d.default+d.spec[3])
    elseif d.kind=="color" then value="0.1,0.3,0.5,0.7"
    else value=" Slow #frostbolt#slow" end
    assert(host:Edit(r,value),r.path)
    local actual=settings:Values(r.record)
    assert(settings:Different(r.record),r.path)
    local restored=host:Read(DFUI_PlatesCharacter.config)
    assert(restored.invalid==0,r.path)
    if d.kind=="color" then
        assert(restored.config[d.key][2]==.3 and restored.config[d.key.."Alpha"]==.7,r.path)
    else assert(restored.config[d.key]==host.active.config[d.key],r.path) end
    assert(settings:ResetPlate(r.record) and not settings:Different(r.record),r.path)
end
local saved={nameplates={width="217",debuffs={whitelist="Slow#slow#Frostbolt",blacklist=""},
    rightclick="0",vertical_offset="0",glowcolor=".1,.2,.3,0",showcastbar="0"},
    global={font_unit="Expressway"},dfui={rightAttack="0"}}
local secondCharacter=DFUI.Tweaks.Clone(saved)
local accountStyle=DFUI.Tweaks.Clone(saved)
local mainWidth=c.width
assert(host:Apply(saved))
saved.nameplates.width="145"
assert(host.active.config.width==217 and host.active.config.debuffWhitelist=="frostbolt#slow")
local active=host.active.config
assert(active.glowColorAlpha==0 and active.unitFont=="Expressway" and active.verticalOffset==0)
assert(not active.rightLook and not active.rightAttack and not active.castbar and active.debuffBlacklist=="")
DFUI_PlatesCharacter.config.nameplates.debuffs.blacklist="test"
assert(secondCharacter.nameplates.debuffs.blacklist=="" and accountStyle.nameplates.debuffs.blacklist=="")
assert(saved.nameplates.debuffs.blacklist=="" and c.width==mainWidth)
assert(not host:Apply({nameplates={width=9999}}) and host.active.config.width==217)
assert(host:Apply(DFUI_PlatesCharacter.previous) and host.active.config.width==120)
assert(host:Apply(original))
assert(host:Read({appearance={cd={foreign="1"}}}).config.useSharedTimers)
assert(not host:Read({dfui={useSharedTimers="0"},appearance={cd={foreign="1"}}}).config.useSharedTimers)
do
    local share,blizzard
    for _,field in ipairs(host.fields) do
        if field.def.key=="useSharedTimers" then share=field end
        if field.def.key=="blizzardText" then blizzard=field end
    end
    local previous,old=DFUI_PlatesCharacter,host.active
    local char={config={}}
    DFUI_PlatesCharacter=char
    host.active=host:Read(char.config)
    local draft=assert(host:DraftEdit(nil,share,"1"))
    assert(draft.config.blizzardText and not draft.config.foreignText and not char.config.dfui)
    draft=assert(host:DraftEdit(draft,blizzard,"0"))
    assert(not draft.config.blizzardText and draft.source.appearance.cd.blizzard=="0")
    assert(host:Edit(share,"1") and host.active.config.blizzardText)
    assert(host:Edit(blizzard,"0") and not host.active.config.blizzardText)
    assert(host:Edit(share,"0") and host:Edit(share,"1") and not host.active.config.blizzardText)
    DFUI_PlatesCharacter,host.active=previous,old
end
log("PASS: 117 individual edits, reload and resets, style isolation, rollback",locale)
do
    local char=DFUI_PlatesCharacter
    local before,undo=char.config,char.previous
    local original=DFUI.Tweaks.Clone(before)
    local sample=DFUI.Tweaks.Clone(before)
    sample.nameplates=sample.nameplates or {}
    sample.nameplates.vertical_offset="-7"
    sample.nameplates.raidiconoffy="9"
    sample.nameplates.clickthrough="1"
    sample.nameplates.debuffs={whitelist="custom"}
    sample.dfui={rightAttack="0",foreign="unchanged"}
    assert(host:Apply(sample))
    local old,backup=char.config,char.previous
    local plan=assert(host:ClassicPreview())
    assert(plan.config.width==86 and plan.config.healthHeight==4 and plan.config.raidSize==22)
    assert(plan.config.raidY==9 and plan.config.verticalOffset==-7 and plan.config.debuffPosition=="TOP")
    assert(char.config==old and char.previous==backup)
    local partial=assert(host:ClassicPreview({true,false,false}))
    assert(plan.config.importantCasts and plan.config.prioritizeDebuffs and not plan.config.friendlyNameOnly)
    assert(not partial.config.importantCasts and not partial.config.prioritizeDebuffs)
    assert(partial.config.plateLayout=="dragonflight" and partial.config.raidSize==host.active.config.raidSize)
    char.config.nameplates.width="147"
    assert(not host:ApplyClassic(plan) and char.previous==backup)
    plan=assert(host:ClassicPreview())
    pfUI={nameplates={}}
    assert(not host:ApplyClassic(plan))
    pfUI=nil
    assert(host:ApplyClassic(plan) and char.previous==old)
    assert(char.config.dfui.foreign=="unchanged" and host.active.config.clickThrough and not host.active.config.rightAttack)
    assert(char.config.nameplates.debuffs.whitelist=="custom" and char.config.nameplates.debuffs~=old.nameplates.debuffs)
    assert(host:Read(char.config).config.plateLayout=="dragonflight")
    assert(not host:ApplyClassic(host:ClassicPreview()) and char.previous==old)
    assert(host:Apply(char.previous) and host.active.config.width==147)
    assert(host:Apply(original))
    char.previous=undo
    assert(DFUI.PlateSettings:Text(locale,"dragonflight")~="dragonflight")
    log("PASS: Dragonflight style preview, stale guard, partial adoption, reload and undo",locale)
end
do
    local D,copy=DFUI.PlateSettings,DFUI.Tweaks.Clone
    local accounts,character,active=DFUI_PlatesAccount,DFUI_PlatesCharacter,host.active
    local function equal(a,b)
        if a==b then return true end
        if type(a)~="table" or type(b)~="table" then return false end
        for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    local function login(char)
        DFUI_PlatesCharacter=char
        host.active=nil
        host:Login()
        assert(host.active)
    end
    local raw={global={font_unit="Expressway",font_unit_size="15"},dfui={rightAttack="1",useSharedTimers="0",
        nameOnlyThrough="1",future={value=7}},nameplates={width="171",vertical_offset="-11",clickthrough="1",
        showfriendly="0",showhostile="1",showcastbar="0",showdebuffs="0",targetcastbar="1",
        debuffs={filter="whitelist",whitelist="Slow#Roots",blacklist="ABC"},raidiconoffy="8"}}
    local account={profiles={["坦克"]={future={42}},Modern={foreign="test"}}}
    DFUI_PlatesAccount=account
    local untouched,presets=copy(account),copy(D.presets)
    local sceneDefaults,baseDefaults=copy(D.scenes),copy(D.dragonflight)
    assert(table.getn(D.sceneOrder)==5)
    local applied=0
    local apply=host.Apply
    function host:Apply(value,overrides,scene) applied=applied+1 return apply(self,value,overrides,scene) end
    for _,scene in ipairs(D.sceneOrder) do
        assert(D:Text(locale,scene)~=scene)
        local char={config=copy(raw),previous={future=3}}
        login(char)
        local old,backup=char.config,char.previous
        local plan=assert(host:ScenePreview(scene))
        assert(equal(old,raw) and char.previous==backup and char.config==old)
        assert(not host:ApplyScene(host:ScenePreview(scene,nil,nil,true)))
        assert(not host:ApplyScene(host:ScenePreview(scene,{false,false,false,false})))
        assert(char.previous==backup and equal(char.config,raw))
        local only=host:ScenePreview(scene,{true,false,false,false},{["nameplates.width"]=true})
        assert(only.config.width==171 and only.config.plateLayout=="legacyLayout" and not only.config.importantCasts)
        assert(not only.source.appearance and only.source.nameplates.raidiconoffy=="8")
        local style=plan.config
        assert(style.plateLayout=="legacyLayout" and style.width==171 and style.targetHighlight==host.active.config.targetHighlight)
        for _,row in ipairs(plan.rows) do assert(row.group==4) end
        assert(style.rightAttack and style.nameOnlyThrough and style.clickThrough and not style.useSharedTimers)
        assert(not style.castbar and not style.showDebuffs and style.showFriendly=="hide" and style.showHostile=="show")
        assert(style.unitFont=="Expressway" and style.unitFontSize==15 and style.verticalOffset==-11)
        if scene=="sceneTank" then assert(style.attackMarker and not style.castTargetOnly)
        elseif scene=="sceneDamage" then assert(style.debuffTimers and not style.castTargetOnly and style.prioritizeDebuffs==host.active.config.prioritizeDebuffs)
        elseif scene=="sceneHeal" then assert(style.friendlyNameOnly and style.showHP and style.hpFormat=="percent")
        elseif scene=="scenePvP" then assert(style.totemIcons and style.enemyClassColor and not style.castTargetOnly) end
        local expected=copy(raw)
        for _,row in ipairs(plan.rows) do
            local t=expected
            for i,k in ipairs(row.field.parts) do
                if i==table.getn(row.field.parts) then t[k]=row.value
                else t[k]=t[k] or {} t=t[k] end
            end
        end
        local count=applied
        if scene=="dragonflight" then
            assert(not plan.rows[1] and not host:ApplyScene(plan) and applied==count)
        else
            assert(host:ApplyScene(plan) and applied==count+1)
            assert(equal(char.config,expected) and char.previous==old and equal(char.previous,raw))
            assert(char.config.dfui.future~=old.dfui.future and char.config.dfui.future~=plan.source.dfui.future)
            assert(not host:ApplyScene(host:ScenePreview(scene)) and applied==count+1 and char.previous==old)
            login(char)
            assert(equal(host.active.config,style))
            assert(host:Apply(char.previous) and not char.previous and equal(char.config,raw))
            login(char) assert(equal(host.active.config,host:Read(raw).config))
        end
        assert(equal(DFUI_PlatesAccount,untouched))
    end
    local char={config={},previous={old=1}}
    login(char)
    local previous=char.previous
    local stale=assert(host:ScenePreview("sceneTank"))
    local player=UnitName("player")
    local oldName=DFUI_CUR_PROFILE[player]
    DFUI_CUR_PROFILE[player]="other-profile"
    assert(not host:ApplyScene(stale))
    DFUI_CUR_PROFILE[player]=oldName
    stale.source.dfui.rightAttack="1"
    assert(not host:ApplyScene(stale) and char.previous==previous)
    stale=host:ScenePreview("sceneTank")
    DFUI_PlatesCharacter={config={}}
    assert(not host:ApplyScene(stale) and not next(DFUI_PlatesCharacter.config))
    DFUI_PlatesCharacter=char
    char.config.nameplates={width="9999"}
    local bad,why,r=host:ScenePreview("sceneHeal")
    assert(not bad and why=="invalid" and r.path=="nameplates.width")
    local ok,err,invalid=host:Apply({nameplates={width="100"}})
    assert(not ok and err=="invalid" and invalid==r and char.config.nameplates.width=="9999")
    assert(not host:ApplyScene(stale) and char.previous==previous)
    char.config={dfui="future"}
    assert(not host:ScenePreview("scenePvP") and char.config.dfui=="future")
    char.config={}
    assert(host:ApplyScene(host:ScenePreview("sceneTank")))
    local first=copy(char.config)
    local back=assert(host:ScenePreview("dragonflight"))
    assert(not back.config.attackMarker and back.config.inactiveAlpha==.75)
    assert(host:SceneIndex()==2)
    assert(host:ApplyScene(back) and host:SceneIndex()==1)
    assert(host:Apply(char.previous) and equal(first,char.config) and host:SceneIndex()==2)
    for _,key in ipairs(D.sceneOrder) do
        local slot={config=copy(raw)}
        login(slot)
        local base=host:ScenePreview("dragonflight").config
        if key~="dragonflight" then assert(host:ApplyScene(host:ScenePreview(key))) end
        login(slot)
        assert(equal(host:ScenePreview("dragonflight").config,base))
    end
    for _,from in ipairs(D.sceneOrder) do
        for _,to in ipairs(D.sceneOrder) do
            local slot={config=copy(raw)}
            login(slot)
            local expected=host:ScenePreview(to).config
            if from~="dragonflight" then assert(host:ApplyScene(host:ScenePreview(from))) end
            local nextPlan=assert(host:ScenePreview(to))
            assert(equal(nextPlan.config,expected))
            local live,prior=host.active,copy(slot)
            assert(host:QueueScene(to))
            assert(host.active==live and equal(slot.config,prior.config) and equal(slot.previous,prior.previous))
            local reloaded=copy(slot)
            login(reloaded)
            assert(not reloaded.pendingScene and equal(host.active.config,expected))
            assert(D.sceneOrder[host:SceneIndex()]==to)
            if nextPlan.rows[1] then
                assert(equal(reloaded.previous,prior.config))
                assert(host:UndoSelection() and equal(reloaded.config,prior.config))
                assert(D.sceneOrder[host:SceneIndex()]==from)
            else
                assert(equal(reloaded.previous,prior.previous))
            end
            login(prior)
            slot=prior
            if nextPlan.rows[1] then assert(host:ApplyScene(host:ScenePreview(to))) end
            login(slot)
            assert(equal(host.active.config,expected))
        end
    end
    log("PASS: 25 pending preset transitions, isolated reload and undo")
    for i,key in ipairs(D.sceneOrder) do
        local slot={config=copy(raw)}
        login(slot)
        assert(host:QueueScene(key))
        login(slot)
        assert(host:SceneIndex()==i)
        for _,field in ipairs(host.fields) do
            if field.def.key=="width" then assert(host:Edit(field,"142")) end
            if field.def.key=="plateLayout" then assert(host:Edit(field,"legacyLayout")) end
        end
        assert(host:SceneIndex()==i and not slot.pendingScene)
        login(slot)
        assert(host:SceneIndex()==i and host.active.config.width==142 and host.active.config.plateLayout=="legacyLayout")
        assert(slot.config.dfui.future.value==7 and slot.config.global.font_unit=="Expressway")
    end
    -- Identical values can belong to different selections. Undo restores
    -- the selected preset even when no slider or checkbox changed.
    local labelOnly={config=copy(first),selectedScene="dragonflight"}
    login(labelOnly)
    assert(host:QueueScene("sceneTank") and labelOnly.pendingScene=="sceneTank")
    login(labelOnly)
    assert(host:SceneIndex()==2 and equal(first,labelOnly.config))
    assert(host:UndoSelection() and host:SceneIndex()==1 and equal(first,labelOnly.config))
    -- Legacy saves wrote the classic appearance and role together.
    login({config={},previous={}})
    assert(host:ApplyClassic(host:ClassicPreview()))
    assert(host:ApplyScene(host:ScenePreview("sceneTank")))
    local oldTank=copy(DFUI_PlatesCharacter.config)
    local legacy={config=copy(oldTank),previous={}}
    login(legacy)
    assert(host:SceneIndex()==2 and equal(oldTank,legacy.config))
    for _,field in ipairs(host.fields) do
        if field.def.key=="plateLayout" then assert(host:Edit(field,"legacyLayout")) end
    end
    login(legacy)
    assert(host:SceneIndex()==2 and not host:ScenePreview("dragonflight").config.attackMarker)
    log("PASS: persistent preset labels, manual layout edits, legacy settings and label-only undo")
    -- A manual edit after applying Tank must survive a return to Classic.
    local edited={config=copy(raw)}
    login(edited)
    assert(host:ApplyScene(host:ScenePreview("sceneTank")))
    edited.config.nameplates.notargalpha="0.60"
    login(edited)
    local classic=host:ScenePreview("dragonflight")
    assert(classic.config.inactiveAlpha==.60 and not classic.config.attackMarker)
    assert(classic.config.castTargetOnly and host:SceneIndex()==2)
    local partial=host:ScenePreview("dragonflight",nil,{["dfui.attackMarker"]=true})
    assert(partial.config.attackMarker and partial.config.castTargetOnly)
    assert(host:ApplyScene(partial) and host.active.config.attackMarker)
    assert(not host:ScenePreview("dragonflight").config.attackMarker)
    login({config=copy(oldTank),previous={unrelated=true}})
    assert(host:ScenePreview("dragonflight").config.attackMarker)
    login({config=copy(oldTank),previous={}})
    assert(not host:ScenePreview("dragonflight").config.attackMarker)
    login(char)
    assert(host:ApplyScene(host:ScenePreview("sceneHeal")))
    assert(host:Apply(char.previous) and equal(first,char.config) and not char.previous)
    assert(equal(D.scenes,sceneDefaults) and equal(D.dragonflight,baseDefaults) and equal(D.presets,presets))
    host.Apply=apply
    DFUI_PlatesAccount,DFUI_PlatesCharacter,host.active=accounts,character,active
    log("PASS: five scenes, checked delta only, one commit, relog, exact undo, invalid and stale guards, account isolation",locale)
end
do
    local style=dofile("tests/plate_trace.lua")(host.active.config)
    host.active.config=style
    L:Visibility()
    assert(NAMEPLATES_ON and not FRIENDNAMEPLATES_ON)
    local x,y=calls[1],calls[2]
    L:Visibility()
    assert(calls[1]==x and calls[2]==y)
    style.showHostile,style.showFriendly="hide","show"
    L:Visibility()
    assert(not NAMEPLATES_ON and FRIENDNAMEPLATES_ON)
    style.showHostile,style.showFriendly="show","hide"
    DFUI.tempDB.Ui.showPlates=true
    L.inCombat=false L:Visibility("combat")
    assert(not NAMEPLATES_ON and not FRIENDNAMEPLATES_ON)
    L.inCombat=true L:Visibility("combat")
    assert(NAMEPLATES_ON)
    DFUI.tempDB.Ui.showPlates=false
end
local a,b=plate("Twin","G1"),plate("Twin","G2")
children={a,b}
target="G1"
L:Refresh()
local d,e=assert(L.plates[a]),assert(L.plates[b])
assert(d.view and e.view and d.health:GetAlpha()==0)
assert(not e.target and not e.unit or SUPERWOW_VERSION and e.unit=="G2")
if SUPERWOW_VERSION then assert(d.target and d.unit=="G1") else assert(not d.target and not d.unit) end
local view=d.view
children={a}
L:Refresh()
assert(d.target and d.unit and not e.view:IsShown() and e.health:GetAlpha()==1)
if not SUPERWOW_VERSION then
    local c=host.active.config
    local overlap,offset=c.overlap,c.verticalOffset
    target=nil
    c.overlap,c.verticalOffset=true,10
    L:Refresh()
    focus,hover=view,"G1"
    L:Refresh()
    assert(d.unit=="mouseover" and not d.target,"proxy hover lost the inspected unit")
    focus=nil
    d.glow:Show() L:Refresh()
    assert(d.unit=="mouseover","stock highlight lost mouseover")
    children={a,b} L:Refresh()
    assert(not d.unit and not e.unit,"ambiguous mouseover must not cross plates")
    d.glow:Hide()
    children={a}
    c.overlap,c.verticalOffset=overlap,offset
    hover,target=nil,"G1"
    L:Refresh()
end
do
    local style=host.active.config
    local highlight,border=style.targetHighlight,style.combatBorder
    style.targetHighlight,style.combatBorder=true,true
    local _,edge=L:PlateColors(d.kind,d.target,style,L:CombatColors(d,style))
    assert(edge==style.highlightColor,"1C combat border masked selected colour")
    style.targetHighlight,style.combatBorder=highlight,border
end
if SUPERWOW_VERSION then
    local prior,attack,position,select,play,visible=UnitClassification,UnitCanAttack,UnitPosition,TargetUnit,PlaySound,UnitIsVisible
    local hits=0
    UnitClassification=function(u) if u=="G1" then return "rareelite" end return "normal" end
    UnitIsVisible=function() return true end
    UnitCanAttack=UnitIsVisible
    UnitPosition=function(u) return u=="player" and 15 or 55,10,1 end
    TargetUnit=function(u) assert(u=="G1") target=u end
    PlaySound=function(s) assert(s=="LevelUp") hits=hits+1 end
    local tracker=DFUI.Rares
    tracker:Start()
    target=nil
    L:Refresh()
    assert(d.rareRecord and d.rareIcon:IsShown() and hits==1)
    local scans=worldScans
    tracker.driver:GetScript("OnUpdate")()
    assert(target=="G1" and scans==worldScans)
    for i=1,25 do L:Refresh() end
    assert(hits==1)
    a:Hide()
    assert(not d.rareIcon:IsShown())
    tracker:Reset()
    local isDead=UnitIsDead
    UnitIsDead=function(u) return u=="G1" end
    target=nil
    a:Show()
    for i=1,25 do L:Refresh() end
    assert(hits==2 and tracker.notice.state=="已死亡" and not d.rareRecord and not d.rareIcon:IsShown())
    assert(not target and not tracker.driver:GetScript("OnUpdate"))
    a:Hide()
    tracker:Reset()
    UnitIsDead=isDead
    UnitClassification,UnitCanAttack,UnitPosition,TargetUnit,PlaySound,UnitIsVisible=prior,attack,position,select,play,visible
    a:Show() L:Refresh()
    log("PASS: rare uses verified plate without a second world scan",locale)
end
local pool=n
for i=1,100 do
    target=nil L:Refresh()
    target="G1" L:Refresh()
end
assert(n==pool and d.view==view)
a:Hide()
assert(not view:IsShown() and d.health:GetAlpha()==0 and a:GetWidth()==100 and a:IsMouseEnabled())
a:Show() L:Refresh()
assert(d.view==view and view:IsShown())
if arg[2]=="pool" then
    for i=2,40 do children[i]=plate("npc"..i) end
    L:Refresh()
    local baseline=n
    for i=1,50 do L:Refresh() end
    assert(n==baseline)
    local start=DFUI.modules.Nameplates.func
    setfenv(start,DFUI:GetEnv())
    start()
    assert(rawget(created[n],"PLAYER_LOGIN"))
    created[n]:GetScript("OnEvent")()
    local frame=L.driver
    local style=host.active.config
    local zoom=style.targetZoom
    style.targetZoom=true
    arg1=.2
    frame:GetScript("OnUpdate")()
    frame:GetScript("OnUpdate")()
    assert(not next(L.animations))
    -- Stable overlays: no repeated show/hide calls, including an absent raid mark.
    local oldShow,oldHide=view.Show,view.Hide
    local changes=0
    function view:Show() changes=changes+1 oldShow(self) end
    function view:Hide() changes=changes+1 oldHide(self) end
    for i=1,10 do L:Refresh() end
    assert(changes==0,"repeated visibility changes on stable nameplate")
    view.Show,view.Hide=oldShow,oldHide
    local animate,calls=L.Animate,0
    function L:Animate(plate,dt)
        calls=calls+1
        animate(self,plate,dt)
    end
    local scans=worldScans
    for i=1,60 do frame:GetScript("OnUpdate")() end
    assert(calls==0 and scans==worldScans)
    target=nil L:Refresh()
    assert(L.animations[d])
    frame:GetScript("OnUpdate")()
    assert(calls==1 and not next(L.animations))
    target="G1" L:Refresh()
    assert(L.animations[d])
    a:Hide()
    assert(not next(L.animations))
    L.Animate=animate
    a:Show()
    a:GetScript("OnShow")()
    -- Inspect before the driver runs: OnShow may follow this frame's OnUpdate.
    local nativeWidth=100
    local function resetNativeName()
        d.label:SetAlpha(1)
        assert(not d.label:IsShown() and d.label:GetText()=="Twin","native name flashed after alpha reset")
        d.label:Show()
        assert(d.label:GetWidth()<1,"client re-show exposed native text")
    end
    local setAlpha=d.health.SetAlpha
    function d.health:SetAlpha(alpha)
        assert(alpha==0,"native health restored during handoff")
        setAlpha(self,alpha)
    end
    assert(not d.view:IsShown() and d.health:GetAlpha()==0 and d.label:GetAlpha()==0
        and d.levelLabel:GetAlpha()==0 and d.border:GetAlpha()==0,"native flash on reveal")
    resetNativeName()
    frame:GetScript("OnUpdate")()
    assert(d.target and d.view:IsShown() and d.health:GetAlpha()==0)
    assert(d.view.name:GetText()=="Twin" and not d.label:IsShown())
    resetNativeName()
    frame:GetScript("OnUpdate")()
    assert(not d.label:IsShown() and d.label:GetAlpha()==0)
    d.health.SetAlpha=setAlpha
    assert(d.view.zoom==1 and not L.animations[d],"reveal replayed target zoom")
    local fill=d.health:CreateTexture()
    fill:SetAlpha(.8)
    function d.health:GetStatusBarTexture() return fill end
    local hp=d.health.GetValue
    local live=43
    function d.health:GetValue() return live end
    L:Refresh()
    assert(fill:GetAlpha()==0 and d.view.hpValue==43)
    d.health:SetAlpha(1)
    assert(fill:GetAlpha()==0,"native fill exposed when client restores bar alpha")
    live=21
    L:Refresh()
    assert(d.view.hpValue==21 and d.health:GetValue()==21)
    d.health.GetValue=hp
    local tick=frame:GetScript("OnUpdate")
    a:Hide()
    tick()
    assert(not d.label:IsShown() and d.label:GetWidth()<1,"occlusion restored native name")
    assert(d.health:GetAlpha()==0 and d.border:GetAlpha()==0 and d.levelLabel:GetAlpha()==0)
    d.health:SetAlpha(1)
    assert(fill:GetAlpha()==0,"native bar leaked before OnShow")
    assert(not d.unit and not d.guid and not d.view:IsShown())
    resetNativeName()
    local oldEvent=event
    event="PLAYER_TARGET_CHANGED"
    frame:GetScript("OnEvent")()
    event=oldEvent
    a:Show()
    a:GetScript("OnShow")()
    tick()
    assert(d.target and d.view.zoom==0 and L.animations[d],"new selection lost zoom")
    style.targetZoom=zoom
    a:Hide()
    local new=plate("Twin","G1")
    children[1]=new
    tick()
    assert(L.plates[new] and L.plates[new].target,"same-count replacement")
    assert(d.label:IsShown() and d.label:GetWidth()==nativeWidth,"detached plate kept text mask")
    assert(fill:GetAlpha()==.8 and d.health:GetAlpha()==1,"detached plate kept fill mask")
    new:Hide()
    children[1]=a
    a:Show()
    d.label:SetText("")
    a:GetScript("OnShow")()
    tick()
    assert(not d.view:IsShown() and d.health:GetAlpha()==0,"blank name exposed stock health")
    d.levelLabel:SetAlpha(1)
    tick()
    assert(d.levelLabel:GetAlpha()==0)
    a:Hide()
    assert(d.health:GetAlpha()==0 and d.levelLabel:GetAlpha()==0,"hidden pending plate exposed stock art")
    assert(not d.label:IsShown() and d.label:GetWidth()<1,"delayed name lost mask")
    a:Show()
    a:GetScript("OnShow")()
    tick()
    d.label:SetText("Twin")
    tick()
    assert(d.target and d.view:IsShown(),"late name")
    local twin=plate("Twin","G2")
    children[41]=twin
    tick()
    assert(L.plates[twin] and not d.target,"new twin")
    twin:Hide()
    tick()
    assert(d.target,"hidden twin")
    children[41]=nil
    L:Refresh()
    d.health:SetAlpha(1)
    d.label:SetAlpha(1)
    tick()
    assert(d.view:IsShown() and d.health:GetAlpha()==0 and d.label:GetAlpha()==0)
    d.border:SetAlpha(1)
    tick()
    assert(d.border:GetAlpha()==0,"stock border returned independently")
    a:Hide()
    a:Show()
    a:GetScript("OnShow")()
    -- A real handoff restores the original regions even before reload.
    DFUI.Tweaks.external[13]=true
    L:Refresh()
    assert(d.health:GetAlpha()==1 and d.label:GetAlpha()==1 and d.border:GetAlpha()==1)
    assert(d.label:IsShown() and d.label:GetWidth()==nativeWidth and fill:GetAlpha()==.8)
    DFUI.Tweaks.external[13]=nil
    L:Refresh()
    log("PASS: reveal before tick, delayed identity, alpha repair and owner handoff")
    log("PASS: 40 plates, idle animation loop, target zoom and hide cleanup")
end
do
    local C=DFUI_Libs.libcast
    local function bound(p)
        local slot=L.plates[p]
        local bar=slot.bar
        if slot.mode=="full" then bar=slot.combatCast end
        return bar and bar.cast
    end
    local function start(key,estimated)
        C:Set(key,"Frostbolt",3000,"spell",nil,false,estimated)
        L:Refresh()
        return C.casts[key]
    end
    c.castbar=true
    for _,mode in ipairs({"basic","full"}) do
        c.renderMode=mode
        if L.driver then
            L.loadedMode=nil
            L:RememberLogin()
            assert(L:Mode()==mode)
        end
        now=now+4
        if SUPERWOW_VERSION then
            children={a,b} L:Refresh()
            local aa=start("G1",false)
            local bb=start("G2",false)
            assert(bound(a)==aa and bound(b)==bb)
            C:Clear("G1") L:Refresh()
            assert(not bound(a) and bound(b)==bb)
            b:Hide() L:Refresh()
            assert(C:Get("G2","Twin")==bb,"plate release cleared target frame cast")
            b:Show()
            C:Clear("G2")
        else
            for _,pair in ipairs({{a,b},{b,a}}) do
                local first,last=pair[1],pair[2]
                now=now+4 children={first} L:Refresh()
                local old=start("n:Twin",true)
                assert(bound(first)==old and old)
                children={first,last} L:Refresh()
                assert(not bound(first) and not bound(last))
                now=now+.1 children={last} L:Refresh()
                assert(not bound(last),"1A "..mode.." replayed A's cast on B")
                local fresh=start("n:Twin",true)
                assert(bound(last)==fresh and fresh~=old)
                last:Hide() last:Show() L:Refresh()
                assert(not bound(last),"1B reused button resurrected an estimate")
                assert(C:Get(nil,"Twin")==fresh,"hidden plate cleared the target frame")
                C:Clear("n:Twin")
            end
            -- A hides before the first PlateCast read. Both native buttons
            -- stay in WorldFrame even while one of them is hidden.
            children={a,b}
            for _,pair in ipairs({{a,b},{b,a}}) do
                for _,delay in ipairs({0,.04,.079,.081}) do
                    for _,reuse in ipairs({false,true}) do
                        local first,other=pair[1],pair[2]
                        local last=reuse and first or other
                        first:Show() other:Hide() L:Refresh()
                        C:Set("n:Twin","Frostbolt",3000,"ice",nil,false,true)
                        local old=C:Get(nil,"Twin")
                        first:Hide() last:Show() now=now+delay L:Refresh()
                        assert(not bound(last),"R01 transferred an unread estimate")
                        assert(old and C:Get(nil,"Twin")==old,"R01 lost target cast")
                        local fresh=start("n:Twin",true)
                        assert(fresh and fresh~=old and bound(last)==fresh)
                        C:Clear("n:Twin",nil,old.serial)
                        assert(C:Get(nil,"Twin")==fresh)
                        C:Clear("n:Twin","Frostbolt") L:Refresh()
                        assert(not bound(last))
                    end
                end
            end
            a:Show() b:Show()
            log("PASS: R01 unread estimates, both orders, reuse, new cast and interrupt",mode,locale)
        end
        now=now+4 children={a} L:Refresh()
        local key=SUPERWOW_VERSION and "G1" or "n:Twin"
        local running=start(key,not SUPERWOW_VERSION)
        assert(running and bound(a)==running and d.target)
        local value=d.health.GetValue
        d.health.GetValue=function() return 0 end
        L:Refresh()
        assert(not bound(a) and not d.target and C.casts[key]==running,"plate zero erased a living unit's cast")
        d.health.GetValue=value
        L:Refresh()
        assert(bound(a)==running and d.target,"plate did not recover the same cast after a false zero")
        local hp=UnitHealth
        UnitHealth=function() return 0 end
        d.health.GetValue=function() return 0 end
        L:Refresh()
        assert(not bound(a) and not d.target and not C.casts[key],"dead unit retained a cast or selection")
        d.health.GetValue,UnitHealth=value,hp
    end
    now=now+4 children={a} L:Refresh()
end
do
    -- Reproduce the old layout-only selection on an already visible plate.
    local char,D=DFUI_PlatesCharacter,DFUI_Libs.libdebuff
    local saved,previous,snap=char.config,char.previous,D.Snapshot
    function D:Snapshot() return {{texture="icon",effect="spell",stacks=1}} end
    assert(host:Apply({dfui={plateLayout="dragonflight"}}))
    L:Refresh()
    local g,icon=view.classic,d.combatIcons[1]
    assert(d.target and g.w==120 and g.h==8 and view.blizzard and view.glow:IsShown())
    assert(string.find(view.outline.backdrop.edgeFile,"border_blizz") and icon.point=="TOP" and icon.anchorY<view.health.y)
    assert(host:ApplyScene(assert(host:ClassicPreview())))
    local function checkClassic()
        L:Refresh()
        assert(d.target and d.view==view and g==view.classic and g.w==86 and g.h==4)
        assert(math.abs(view.health.h-4)<=g.pixel and math.abs(view.health.w-86)<=g.pixel)
        assert(not view.blizzard and not view.glow:IsShown() and view.outline:IsShown())
        assert(view.outline.backdrop.edgeFile=="Interface\\Buttons\\WHITE8X8" and view.outline.backdrop.edgeSize==g.pixel)
        local rgb=view.outline.borderRGB
        assert(rgb[1]==1 and rgb[2]==1 and rgb[3]==1 and rgb[4]==1)
        assert(d.visibleDebuffs==1 and icon.point=="BOTTOM" and icon.x==nil and icon.anchorY>=g.nameTop-g.hitTop)
    end
    checkClassic()
    host.active=host:Read(char.config)
    checkClassic()
    target=nil L:Refresh()
    assert(not d.target and view.outline.borderRGB[1]~=1)
    target="G1" checkClassic()
    assert(host:Apply(char.previous))
    L:Refresh()
    assert(view.blizzard and g.h==8 and icon.point=="TOP")
    D.Snapshot=snap
    assert(host:Apply(saved))
    char.previous=previous
    L:Refresh()
    log("PASS: layout-only reproduction, classic live outline, thickness, aura, reload, retarget and undo",locale)
end
do
    local plan=assert(host:ClassicPreview())
    assert(host:ApplyClassic(plan))
    local style=host.active.config
    style.targetZoom,style.comboPoints,style.showHP=true,true,true
    local C,D=DFUI_Libs.libcast,DFUI_Libs.libdebuff
    local snapshot=D.Snapshot
    local effects={}
    local scans=0
    function D:Snapshot() scans=scans+1 return effects end
    for i=1,8 do effects[i]={texture="icon"..i,effect="spell"..i,stacks=1} end
    local key=SUPERWOW_VERSION and "G1" or "n:Twin"
    local spell=string.rep("Frostbolt",8)
    C:Set(key,spell,3000,"spell",nil,false,not SUPERWOW_VERSION)
    L:Refresh()
    local bar,g=d.combatCast,view.classic
    local function checkCastIcon()
        assert(bar.icon.rel==bar and bar.icon.to=="LEFT" and bar.icon.point=="RIGHT",
            "cast progress can cover the spell icon")
        assert(bar.icon.x<=-g.pixel and bar.icon.y==0 and bar.icon.w==g.icon and bar.icon.h==g.icon)
        assert(bar.clock.to=="RIGHT")
    end
    assert(g and bar.cast and d.visibleDebuffs==8 and g.points==2)
    assert(bar.w==g.width and bar.h==g.castH and bar.icon.w==g.icon)
    checkCastIcon()
    assert(bar.y==view.health.y-g.height-g.castGap and bar.label.w<bar.w-g.icon)
    assert(view.hp.y<bar.y-bar.h and view.points[1].y>view.name.y)
    assert(d.combatIcons[1].anchorY>view.points[1].y and d.combatIcons[8].anchorY>d.combatIcons[1].anchorY)
    assert(view.arrowRise>=d.combatIcons[8].anchorY+g.auraSize-.001)
    local upper,reads=view.arrowRise,scans
    assert(view.arrowRise>0 and g.castGap>0)
    L:Animate(d,.2)
    assert(bar.w==view.width and scans==reads and bar.label.w==view.width-g.icon-4)
    checkCastIcon()
    effects={} C:Clear(key) L:Refresh()
    assert(view.arrowRise<upper and not bar:IsShown() and not d.combatIcons[1]:IsShown())
    for i=1,5 do effects[i]={texture="new"..i,effect="newSpell"..i,stacks=1} end
    style.debuffPosition="BOTTOM"
    L:Refresh()
    assert(d.combatIcons[1].anchorY<view.hp.y and g.count==5)
    -- Full scanner + renderer, including the stock estimate and enhanced GUID paths.
    local heal=({zhCN="治疗术",zhTW="治療術",enUS="Heal",deDE="Heilen",esES="Curar",
        frFR="Soins",koKR="치유",ruRU="Исцеление"})[locale]
    style.castSpellName,style.castTargetOnly,style.targetZoom=false,false,false
    C:Set(key,heal,3000,"heal",nil,false,true)
    L:Refresh()
    assert(g.important and bar.label:IsShown() and bar.icon.texture=="heal")
    assert(math.abs(g.castH-12)<=g.pixel and math.abs(g.icon-14)<=g.pixel)
    assert(bar.h==g.castH and bar.icon.w==g.icon)
    checkCastIcon()
    target=nil L:Refresh()
    assert(not d.target and bar.label:IsShown() and g.important)
    style.castTargetOnly=true L:Refresh()
    assert(not bar:IsShown() and not g.important)
    style.castTargetOnly=false
    C:Set(key,heal.."?",3000,"heal",nil,false,true)
    L:Refresh()
    assert(not g.important and bar:IsShown() and not bar.label:IsShown())
    C:Set(key,"Unknown",3000,"heal",2054,false,false)
    L:Refresh() assert(g.important and bar.label:IsShown())
    style.castbar=false L:Refresh() assert(not bar:IsShown() and not g.important)
    style.castbar=true
    C:Set(key,heal,3000,"heal",2054,true,false)
    L:Refresh() assert(not g.important and bar.cast.channel and not bar.label:IsShown())
    checkCastIcon()
    target="G1"
    C:Set(key,heal,3000,"heal",nil,false,true)
    style.importantCasts=false L:Refresh()
    assert(not g.important and not bar.label:IsShown() and math.abs(g.castH-8)<=g.pixel)

    style.importantCasts,style.attackMarker,style.combatBar,style.combatBorder=true,true,false,false
    local exists,combat,who=UnitExists,UnitAffectingCombat,"P"
    local attack=UnitCanAttack
    UnitCanAttack=function(source,victim) return source=="G1" and victim=="G1target" and who~="friendly" end
    UnitExists=function(u)
        if u=="G1target" then return who~=nil,who end
        return exists(u)
    end
    UnitAffectingCombat=function() return true end
    L:Refresh()
    if SUPERWOW_VERSION then
        assert(d.attackState=="attackMe" and view.attacker:IsShown() and view.attackShape.h>view.attackShape.w)
        assert(view.attackG>view.attackR,"tank on me")
        local original=style.onMeColor
        style.onMeColor={.24,.48,.92}
        L:Refresh()
        assert(view.attackB==.92 and view.attackR==.24,"live custom color")
        style.onMeColor=original
        L:Refresh()
        assert(view.attacker.text==DFUI.PlateSettings:Text(locale,"attackMe") and g.important)
        who="G2" L:Refresh()
        assert(d.attackState=="attackOther" and view.attackShape.h<view.attackShape.w and bar.cast)
        assert(view.attackR>view.attackG,"tank on other")
        local field,can=GetUnitField,UnitCanAttack
        UnitCanAttack=function(a,b) return a=="player" and b=="G1" or can(a,b) end
        GetUnitField=function() return 262144 end
        L:Refresh() assert(not d.controlled and view.attackShape.h<view.attackShape.w)
        style.controlMarker=true
        for _,flags in ipairs({262144,4194304,8388608,12582912}) do
            GetUnitField=function(g,k) if g=="G1" and k=="flags" then return flags end end
            L:Refresh()
            assert(d.controlled and d.attackState=="attackOther" and view.attackR>view.attackG and view.attackShape.w==view.attackShape.h)
            assert(view.attacker.text==DFUI.PlateSettings:Text(locale,"attackOther"))
        end
        do
            -- A right-side raid icon and an adjacent plate leave only a
            -- narrow strip for the marker. Do not resize either click target.
            local oldWidth=UIParent.GetWidth
            function UIParent:GetWidth() return 1366 end
            local x=516
            local neighbor=CreateFrame("Frame")
            function neighbor:GetLeft() return x end
            function neighbor:GetBottom() return 240 end
            neighbor:SetWidth(100) neighbor:SetHeight(20)
            neighbor.config=style
            local pair={d,{view=neighbor}}
            local scale=view:GetEffectiveScale()
            function neighbor:GetEffectiveScale() return scale end
            local oldW,oldH=a:GetWidth(),a:GetHeight()
            L:FitAttackMarkers(pair)
            assert(view.attackShape:IsShown() and not view.attacker:IsShown() and view.attackStripe:IsShown())
            x=504 L:FitAttackMarkers(pair)
            assert(not view.attackShape:IsShown() and not view.attackStripe:IsShown())
            x=700 L:FitAttackMarkers(pair)
            assert(view.attacker:IsShown() and view.attackShape:IsShown() and not view.attackStripe:IsShown())
            assert(oldW==a:GetWidth() and oldH==a:GetHeight())
            x=400
            function neighbor:GetRight() return 500 end
            neighbor.hasMarker,neighbor.attackRef,neighbor.fontSize=true,view.attackRef,12
            neighbor.markerWidth,neighbor.attacker,neighbor.attackShape=50,CreateFrame(),CreateFrame()
            view.target=true
            L:FitAttackMarkers(pair)
            assert(view.attacker:IsShown() and not neighbor.attacker:IsShown() and not neighbor.attackShape:IsShown(),"same anchor")
            view.target=false
            L:FitAttackMarkers(pair)
            assert(not view.attacker:IsShown() and not neighbor.attacker:IsShown(),"ambiguous")
            view.target=true
            UIParent.GetWidth=oldWidth
        end
        GetUnitField=function() return 4194304 end style.attackMarker=false L:Refresh()
        assert(d.controlled and not d.attackState and view.attacker.text==DFUI.PlateSettings:Text(locale,"controlled"))
        style.attackMarker=true
        GetUnitField=function() return 524288 end
        L:Refresh() assert(not d.controlled and d.attackState=="attackOther")
        GetUnitField=function() error("not supported") end
        L:Refresh() assert(not d.controlled and d.attackState=="attackOther")
        local old=effects[1].effect
        effects.name,effects[1].effect=d.name,"Polymorph"
        local before=scans
        GetUnitField=nil L:Refresh()
        assert(d.controlled and scans==before+1)
        effects[1].ambiguous=true L:Refresh() assert(not d.controlled and d.attackState=="attackOther")
        effects[1].ambiguous=nil
        GetUnitField=function() return 0 end
        L:Refresh() assert(not d.controlled and d.attackState=="attackOther")
        style.controlMarker=false
        effects.name,effects[1].effect=nil,old
        GetUnitField,UnitCanAttack=field,can
        who="friendly" L:Refresh() assert(not view.attacker:IsShown())
        who="" L:Refresh() assert(not view.attacker:IsShown())
        who=nil L:Refresh() assert(not view.attacker:IsShown() and not view.attackShape:IsShown())
        who="P" L:Refresh() assert(view.attacker:IsShown())
        d.guid=nil L:Render(d,style) assert(not view.attacker:IsShown())
        L:Refresh() assert(view.attacker:IsShown())
        g=view.classic -- loss of GUID released and rebound this plate
    else assert(not d.attackState and not view.attacker) end
    UnitExists,UnitAffectingCombat,UnitCanAttack=exists,combat,attack
    style.attackMarker=false L:Refresh()
    assert(not d.attackState and (not view.attacker or not view.attacker:IsShown()))
    C:Clear(key)

    local names=DFUI_Libs.plateData.dyndebuffs
    for i=1,16 do effects[i]={texture="tex"..i,effect="spell"..i,stacks=1} end
    local function effect(i,name,seconds,owner)
        effects[i].effect=name
        effects[i].record={caster=owner or "player",start=now,duration=seconds}
    end
    effect(2,names["Rupture"],3.01)
    effect(8,"Corruption",3)
    effect(10,"Moonfire",1,"other")
    effect(11,"Shadow Word: Pain",nil)
    effect(12,"Blind",2) effects[12].ambiguous=true
    effect(13,"Blind",2) effects[13].ambiguous=true
    effect(14,"Fear",2)
    effect(15,"Polymorph",1,"other")
    effect(16,names["Kidney Shot"],7)
    effects[16].stacks=3
    style.debuffFilter,style.debuffBlacklist,style.ownDebuffs="blacklist","Fear",false
    style.debuffTimers,style.debuffStacks=true,true
    L:Refresh()
    local icons=d.combatIcons
    local function order(list)
        for i,slot in ipairs(list) do
            assert(icons[i].icon.texture=="tex"..slot and effects[i].texture=="tex"..i,"wrong order or snapshot mutation")
        end
    end
    order({15,16,8,2,1,3,4,5})
    L:Refresh() order({15,16,8,2,1,3,4,5})
    assert(icons[3].ring:IsShown() and not icons[4].ring:IsShown())
    assert(d.visibleDebuffs==math.min(15,g.columns*2))
    local n=d.visibleDebuffs
    style.ownDebuffs=true L:Refresh()
    order({16,8,2}) assert(d.visibleDebuffs==3)
    assert(not icons[n]:IsShown() and not icons[n].icon.texture and icons[n].timer.text=="" and icons[n].stack.text=="")
    style.debuffFilter,style.debuffWhitelist="whitelist","Corruption"
    L:Refresh() order({8}) assert(d.visibleDebuffs==1 and icons[1].stack.text=="")
    style.ownDebuffs,style.debuffFilter=false,"none"
    style.prioritizeDebuffs=false L:Refresh()
    assert(d.visibleDebuffs==16 and not icons[1].ring:IsShown())
    order({1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16})
    style.prioritizeDebuffs=true
    now=now+.02 L:Refresh()
    order({14,15,16,2,8}) assert(icons[4].ring:IsShown())
    style.width=48 L:Refresh() assert(d.visibleDebuffs==g.columns*2)
    style.targetZoom=true L:Refresh()
    local scansBefore=scans
    L:Animate(d,.2)
    assert(scans==scansBefore and d.visibleDebuffs==g.columns*2 and g.count==d.visibleDebuffs)
    target=nil style.targetZoom=false L:Refresh()
    -- Stock has no unit after deselection. Only cached timed rows are eligible.
    if SUPERWOW_VERSION then assert(d.visibleDebuffs==g.columns) else assert(d.visibleDebuffs<=g.columns) end
    target="G1" style.showDebuffs=false L:Refresh()
    assert(d.visibleDebuffs==0 and not d.sortedRows and not icons[1].ring:IsShown())
    -- Collapse/expand through the actual scanner, keeping native visibility untouched.
    local color,value,player=d.health.GetStatusBarColor,d.health.GetValue,UnitIsPlayer
    local hostileCalls,friendlyCalls=calls[1],calls[2]
    d.health.GetStatusBarColor=function() return 0,0,1 end
    d.health.GetValue=function() return 100 end
    UnitIsPlayer=function() return true end
    d.raidIcon:SetTexture("mark") d.raidIcon:Show()
    style.showDebuffs,style.friendlyNameOnly,style.nameOnlyThrough=true,true,true
    C:Set(key,heal,3000,"heal",nil,false,true)
    L:Refresh()
    assert(d.kind=="FRIENDLY_PLAYER" and view.showHealth and bar:IsShown() and d.visibleDebuffs>0)
    local beforeCollapse=scans
    target=nil L:Refresh()
    assert(view.nameOnly and view.raid:IsShown() and not bar:IsShown() and d.visibleDebuffs==0)
    assert(not d.combatRows and scans==beforeCollapse and not a:IsMouseEnabled() and not view:IsMouseEnabled())
    d.health.GetValue=function() return 65 end
    L:Refresh()
    assert(view.showHealth and bar:IsShown() and view.raid:IsShown() and (a:IsMouseEnabled() or view:IsMouseEnabled()))
    if SUPERWOW_VERSION then assert(d.visibleDebuffs>0) end
    target="G1" L:Refresh()
    assert(d.target and d.visibleDebuffs>0 and view.raid:IsShown())
    assert(calls[1]==hostileCalls and calls[2]==friendlyCalls)
    C:Clear(key)
    d.raidIcon:Hide()
    d.health.GetStatusBarColor,d.health.GetValue,UnitIsPlayer=color,value,player
    log("PASS: cast gates, attack evidence, 16 slots, ownership, lists, 3s threshold and zoom",locale)
    D.Snapshot=snapshot
    assert(host:Apply(DFUI_PlatesCharacter.previous))
    L:Refresh()
    assert(not view.classic and view.name.point=="TOP")
    log("PASS: classic combined cast, combo, wrapping, arrow and zoom",locale)
end
if SUPERWOW_VERSION then
    local style=host.active.config
    local token,looking,clicks,requests="G1",false,0,0
    local cursor=0
    function GetCursorPosition() return cursor,100 end
    function a:GetName(i) if i==1 then return token end end
    function a:Click(btn) clicks=clicks+1 target=token end
    function IsMouselooking() return looking end
    function MouselookStart() looking=true end
    function MouselookStop() looking=false end
    function MouseIsOver() return true end
    DFUI.Assist.EnsureAttack=function() requests=requests+1 end
    style.rightLook,style.rightAttack=true,true
    for _,proxy in ipairs({true,false}) do
        local source=proxy and view or a
        for _,action in ipairs({"LeftButton","RightButton","directRight"}) do
            local btn=action=="directRight" and "RightButton" or action
            -- The client owns native left clicks.
            if proxy or action=="RightButton" then
                local cases={"guid","lost","dead","layout","external","pass","spell","look","valid"}
                if action=="RightButton" then table.insert(cases,"drag") end
                for _,case in ipairs(cases) do
                    style.rightLook=action~="directRight"
                    style.overlap,style.plateLayout,style.clickThrough=proxy,"dragonflight",false
                    token,target="G1","G1"
                    L:Refresh()
                    assert(d.guid==token and source:IsMouseEnabled())
                    local hp=d.health.GetValue
                    clicks,requests=0,0
                    this,arg1=source,btn
                    source:GetScript("OnMouseDown")()
                    if case=="guid" then token="G2"
                    elseif case=="lost" then token=nil
                    elseif case=="dead" then d.health.GetValue=function() return 0 end
                    elseif case=="layout" then style.plateLayout="legacyLayout" L:Refresh()
                    elseif case=="external" then pfUI={nameplates={}}
                    elseif case=="pass" then style.clickThrough=true
                    elseif case=="look" then style.rightLook=not style.rightLook
                    elseif case=="drag" then
                        cursor=8 L:Animate(d,.01) cursor=0
                    elseif case=="spell" then SpellIsTargeting=function() return true end end
                    this,arg1=source,btn
                    if action=="RightButton" then
                        looking=false now=now+.03 L:Animate(d,.03)
                    else source:GetScript("OnClick")() end
                    L:Refresh()
                    assert(clicks==(case=="valid" and 1 or 0),"R02 click "..case.." "..btn)
                    assert(requests==(case=="valid" and action=="RightButton" and 1 or 0),"R02 attack "..case)
                    assert(not view.pending and not looking)
                    pfUI,SpellIsTargeting,d.health.GetValue=nil,noop,hp
                end
            end
        end
    end
    log("PASS: R02 native right and proxy clicks, live identity, ownership and cancellation",locale)
end
do
    local ass,db=DFUI.tempDB.Assist,DFUI.tempDB.Nameplates
    ass.enabled,ass.masterOn,ass.uiTargetArrow=true,true,true
    DFUI.Assist.modules.uiTargetArrow:load()
    local tick=assert(created[n]:GetScript("OnUpdate"))
    function a:GetName(i) if i==1 then return "G1" end end
    function b:GetName(i) if i==1 then return "G2" end end
    a:Show() b:Show() a:SetAlpha(1) b:SetAlpha(.5)
    children={a,b} target="G1"
    local function check(winner)
        L:Refresh()
        arg1=.06 tick()
        for _,button in ipairs(children) do
            local marker=L.plates[button].arrowAnchor.Arrow
            assert((not not marker:IsShown())==(winner==button),"R04 wrong target marker")
        end
    end
    check(SUPERWOW_VERSION and a or nil)
    db.enabled=false
    check(SUPERWOW_VERSION and a or nil)
    db.enabled=true DFUI.Tweaks.external[13]=true
    check(SUPERWOW_VERSION and a or nil)
    target="G2" check(SUPERWOW_VERSION and b or nil)
    target="G1" b:Hide() check(a)
    a:SetAlpha(.5) check(SUPERWOW_VERSION and a or nil)
    a:SetAlpha(1) target=nil check(nil)
    DFUI.Tweaks.external[13]=nil
    ass.uiTargetArrow=false
    target="G1" children={a} L:Refresh()
    log("PASS: R04 unique marker, twins, independent and external modes",locale)
end
if not arg[2] or arg[2]=="super" then
    -- Exercise the live driver before its normal 80ms poll. Never call
    -- Refresh directly between an input and the first draw.
    local C,D=DFUI_Libs.libcast,DFUI_Libs.libdebuff
    local start=DFUI.modules.Nameplates.func
    setfenv(start,DFUI:GetEnv())
    start()
    created[n]:GetScript("OnEvent")()
    local driver=assert(L.driver)
    local function draw()
        now=now+.005
        this,arg1=driver,.005
        driver:GetScript("OnUpdate")()
    end
    local function changed(e,unit)
        if rawget(driver,e) then
            this,event,arg1=driver,e,unit
            driver:GetScript("OnEvent")()
        end
    end
    local token="G1"
    function a:GetName(i) if i==1 then return token end end
    local snapshot,rows=D.Snapshot,{}
    function D:Snapshot() return rows end
    local style=host.active.config
    style.castbar,style.castTargetOnly,style.showDebuffs,style.ownDebuffs=true,false,true,false
    for _,field in ipairs(host.fields) do
        if field.def.key=="castbar" then
            assert(host:Edit(field,"0") and not style.castbar and not next(C.listeners))
            assert(host:Edit(field,"1") and style.castbar and table.getn(C.listeners)==1)
        end
    end
    local render,count=L.Render,0
    function L:Render(obj,config) count=count+1 return render(self,obj,config) end
    local key=SUPERWOW_VERSION and "G1" or "n:Twin"
    for i=2,40 do children[i]=plate("Other"..i) end
    c.renderMode,c.castbar="full",true
    draw()
    DFUI:SetTempDBNoCallback("Nameplates","renderMode","basic")
    assert(L:Mode()=="full","pending render mode changed the live full driver")
    DFUI:SetTempDBNoCallback("Nameplates","enabled",false)
    local scans=worldScans
    count=0
    for i=1,40 do C:Set("other"..i,"Heal",2000,"icon",1) end
    draw()
    assert(count==0 and worldScans==scans,"unrelated spells redrew plates")
    C:Set(key,"Heal",2000,"icon",1,false,not SUPERWOW_VERSION)
    draw()
    assert(L.active=="full" and d.combatCast and d.combatCast.cast==C.casts[key],"pending reload suppressed first cast on active full plate")
    assert(count==1 and worldScans==scans,"single cast redrew unrelated plates")
    C:Clear(key)
    draw()
    assert(not d.combatCast.cast and not d.combatCast:IsShown(),"delayed plate interrupt")
    rows={{texture="Poison",effect="Test",stacks=2}}
    changed("UNIT_AURA","target")
    draw()
    assert(d.visibleDebuffs==1,"plate application delayed until poll")
    rows={}
    changed("UNIT_AURA","target")
    draw()
    assert(d.visibleDebuffs==0 and not d.combatIcons[1]:IsShown(),"plate dispel delayed until poll")
    local health=d.health.GetValue
    function d.health:GetValue() return 18 end
    for i=1,40 do changed("UNIT_HEALTH","target") end
    draw()
    assert(d.view.hpValue==18,"plate health delayed until poll")
    assert(count==5 and worldScans==scans,"event burst rescanned or redrew unrelated plates")
    DFUI:SetTempDBNoCallback("Nameplates","enabled",true)
    DFUI:SetTempDBNoCallback("Nameplates","renderMode","full")
    d.health.GetValue=health
    C:Set(key,"Heal",2000,"icon",1,false,not SUPERWOW_VERSION)
    draw()
    local isDead=UnitIsDead
    UnitIsDead=function(u) return UnitIsUnit("target",u) end
    count=0
    changed("UNIT_FLAGS","target")
    draw()
    local stopped=d.dead and not d.combatCast.cast and not C.casts[key] and count==1
    UnitIsDead=isDead
    changed("UNIT_FLAGS","target")
    draw()
    local revived=not d.dead and not d.combatCast.cast
    local rebound=true
    if SUPERWOW_VERSION then
        C:Set("G1","Heal",2000,"icon",1)
        draw()
        assert(d.combatCast.cast)
        token="G2"
        draw()
        assert(d.guid=="G2" and not d.target and not d.combatCast.cast,"same-name GUID changed before poll")
        token="unresolved"
        draw()
        assert(not d.guid and not d.target and not d.unit,"unresolved token claimed selected twin")
        local exists,current=UnitExists,"G1"
        UnitExists=function(u)
            if u=="plateSlot" then return true,current end
            return exists(u)
        end
        token="plateSlot"
        draw()
        assert(d.guid=="G1" and d.combatCast.cast)
        current="G2"
        count=0
        draw()
        rebound=d.guid=="G2" and not d.target and not d.combatCast.cast and count==1
        UnitExists=exists
        token="G1"
        C:Clear("G1")
    end
    assert(stopped and revived and rebound,"flags or recycled plate: stopped="..tostring(stopped)
        .." revived="..tostring(revived).." rebound="..tostring(rebound))
    do
        -- No Auras module. The only UNIT_AURA notification is for the
        -- selected party member, not "target". Use the real snapshot cache.
        local exists,same,debuff=UnitExists,UnitIsUnit,UnitDebuff
        local scan=DFUI_Libs.libtipscan:GetScanner("libdebuff")
        local set,line=scan.SetUnitDebuff,scan.GetLine
        local poison=false
        function UnitExists(u)
            if u=="target" or u=="party1" then return true,SUPERWOW_VERSION and "G1" or nil end
            return exists(u)
        end
        function UnitIsUnit(a,b)
            if a=="party1" then a="target" end
            if b=="party1" then b="target" end
            return a==b or (SUPERWOW_VERSION and same(a,b))
        end
        function UnitDebuff(u,i)
            if poison and i==1 and UnitIsUnit(u,"target") then return "Poison",1,"Poison" end
        end
        scan.SetUnitDebuff=noop
        function scan:GetLine() return "Poison" end
        D.Snapshot=snapshot
        now=now+1
        draw()
        assert(not D.onAuraUpdate and d.visibleDebuffs==0 and d.unit)
        count=0
        scans=worldScans
        for _,value in ipairs({true,false}) do
            poison=value
            this,event,arg1=D,"UNIT_AURA","party1"
            D:GetScript("OnEvent")()
            changed("UNIT_AURA","party1")
            draw()
            assert(d.visibleDebuffs==(value and 1 or 0),"standalone plate missed party aura "..tostring(value))
        end
        for i=1,40 do changed("UNIT_HEALTH","party1") end
        draw()
        assert(count==3 and worldScans==scans,"party aliases repainted the pack or skipped the plate")
        scan.SetUnitDebuff,scan.GetLine=set,line
        UnitExists,UnitIsUnit,UnitDebuff=exists,same,debuff
    end
    children={a}
    -- Simulate a basic driver after reload, reusing the same native buttons.
    c.renderMode,L.loadedMode="basic",nil
    L:RememberLogin()
    assert(L:Mode()=="basic")
    now=now+1
    draw()
    C:Set(key,"Heal",2000,"icon",1,false,not SUPERWOW_VERSION)
    draw()
    assert(d.bar and d.bar.cast==C.casts[key],"basic cast delayed until poll")
    C:Clear(key)
    draw()
    assert(not d.bar.cast,"basic interrupt delayed until poll")
    c.renderMode,L.loadedMode="full",nil
    L:RememberLogin()
    assert(L:Mode()=="full")
    L.Render,D.Snapshot=render,snapshot
    L:Refresh()
    log("PASS: plate first draw, despawn, interrupt, dispel, health, 40 plates",locale)
end
-- Trace, import and Turtle exercise the renderer directly. Bring up the
-- normal login driver before testing a late switch to external plates.
if not L.driver then
    local start=DFUI.modules.Nameplates.func
    setfenv(start,DFUI:GetEnv())
    start()
    assert(rawget(created[n],"PLAYER_LOGIN"))
    created[n]:GetScript("OnEvent")()
end
pfUI={nameplates={}}
this,event,arg1=assert(L.driver),"ADDON_LOADED","pfUI"
assert(this:GetScript("OnEvent"))()
assert(not L.driver:GetScript("OnUpdate") and not L.active)
assert(not view:IsShown() and a:GetScale()==1 and d.health:GetAlpha()==1)
log("PASS: native full mode, ownership, storage, target, recycling",locale,arg[2] or "stock")
