local log=print
if arg[4]=="fix" then DFUI_TEST_TOC="Dragonflight-Fix.toc" end
local f=assert(io.open("tests/ui_settings.lua"))
local src=f:read("*a") f:close()
local cut=assert(string.find(src,"-- Enumerate the actual",1,true))
local base,frames,run,fire=assert(loadstring(string.sub(src,1,cut-1).." return base,frames,run,fire"))()
GameTooltip=CreateFrame()
function GameTooltip:IsOwned(f) return self.owner==f and self:IsShown() end
function GameTooltip:SetOwner(f) self.owner=f end
GameMenuFrame=CreateFrame()
local sw,sh,uiScale=1366,768,1
function GetCVar(k)
    if k=="gxResolution" then return sw.."x"..sh end
    if k=="uiScale" then return tostring(uiScale) end
    return "1"
end
function UIParent:GetEffectiveScale() return uiScale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end
run("Gui-assist") run("Gui-bugs") run("Gui-superwow")
DFUI:SaveTempDB()
run("Gui-prof")
run("Gui-home") run("GUI-Dragonflight")
local P,S,A=DFUI.Plates,DFUI.gui.Settings,DFUI.gui.Samples
DFUI.tempDB.Nameplates.enabled=true
DFUI.tempDB.Nameplates.renderMode="full"
if DFUI_TEST_V2_LOAD then
    DFUI_TEST_V2_LOAD()
else
    DFUI_PlatesCharacter={config={nameplates={width="112",heighthealth="8"},unknown={keep=1}}}
end
P:Login()
base.enableWorkspace=true
base:OpenConfig()
local W=assert(base.workspace)
local function click(b) fire(b,"OnClick") end
assert(W.v2 and W.current.name=="概览")
do
    local banner=assert(W.layoutBanner)
    local t=banner.art
    local u=t.uv
    assert(t.page and t.w<banner.w and t.h==banner.h-4)
    assert(math.abs((u[2]-u[1])/(u[4]-u[3])-t.w/t.h)<.0001)
    assert(banner.name.w+banner.name.x<banner.w-banner.wizard.w)
end
do
    local savedReload,savedCombat=ReloadUI,UnitAffectingCombat
    local count=0
    ReloadUI=function() count=count+1 end
    UnitAffectingCombat=function() return true end
    local b=W.bar[3]
    assert(b:IsShown() and (b.text.dfFullCaption or b.text:GetText())==DFUI.Presets.L("重载界面"))
    W.pending["Chat.enabled"]=true
    W:ReloadStatus()
    assert(b:IsShown() and (b.text.dfFullCaption or b.text:GetText())==DFUI.Presets.L("重载界面"))
    assert((W.bar[2].text.dfFullCaption or W.bar[2].text:GetText())==DFUI.Presets.L("查看待重载") and W.bar[1].text:GetText()==DFUI.Presets.L("档案"))
    W.pending["Chat.enabled"]=nil
    W:ReloadStatus()
    click(b)
    assert(W.modal:IsShown() and count==0)
    click(W.modal.yes)
    assert(count==0)
    UnitAffectingCombat=function() return false end
    click(b) click(W.modal.yes)
    assert(count==1)
    ReloadUI,UnitAffectingCombat=savedReload,savedCombat
end
assert(W.innerFrame:GetWidth()==886 and W.innerFrame:GetHeight()==618)
assert(W.titleClose:GetWidth()==24 and W.titleClose:GetHeight()==24)
assert(S.edit.glass.rgb[1]==.6 and W.placeholder.rgb[1]==DFUI.Typography.style.placeholder.color[1])
fire(S.edit,"OnEditFocusGained")
assert(S.edit.glass.rgb[1]==1 and S.edit.clearButton:IsShown())
fire(S.edit,"OnEditFocusLost")
assert(S.edit.glass.rgb[1]==.6 and not S.edit.clearButton:IsShown())
assert(base.dragonText:GetText()==DFUI.Presets.L("DFUI 选项") and W.placeholder:GetText()==DFUI.Presets.L("搜索"))
for _,fill in ipairs({base.titleFill,base.leftTex}) do
    local c=assert(fill.rgb)
    assert(c[1]==32/255 and c[2]==29/255 and c[3]==30/255 and c[4]==.86)
end
if DFUI_TEST_V2_FIXTURE then
    local function viewport(w,h,s)
        sw,sh,uiScale=w,h,s
        W:Clamp(4,4)
    end
    return base,W,S,A,P,frames,run,fire,viewport
end
click(W.dashboard.links[1])
local scaleRow=assert(W.rows["Player.frameScale"])
local scaleEntry=S.entries[scaleRow.id]
assert(scaleRow.input:GetParent()==scaleRow and scaleRow.input~=scaleEntry.widget)
assert(scaleEntry.workspaceControl==scaleRow.input)
local previous=scaleRow.input:GetValue()
local changed=previous==1 and 1.1 or 1
scaleRow.input:SetValue(changed)
assert(math.abs(scaleEntry.widget:GetValue()-changed)<.001)
S:Shortcut("Player","frameScale",previous)
assert(math.abs(scaleRow.input:GetValue()-previous)<.001,previous.." -> "..scaleRow.input:GetValue().." db "..DFUI:GetTempDB("Player","frameScale"))
W:Open("概览")
click(W.dashboard.links[1])
assert(W.rows[scaleRow.id].input==scaleRow.input and scaleRow.input:IsShown() and scaleRow:IsShown())
click(W.objectButtons["姓名板"])
assert(W.current.name=="完整姓名板" and A.shown)
local function checkPreviewTools(compare)
    assert((not not W.singleButton:IsShown())==compare,"unexpected single preview button")
    local pick=A.pickers.Plate
    assert(A.previous.x+A.previous.w<=pick.x and pick.x+pick.w<=A.object.x)
    assert(A.object.x+A.object.w<=(compare and W.singleButton.x or W.originalSize.x))
    assert(W.singleButton.x+W.singleButton.w<=W.originalSize.x)
end
checkPreviewTools(false)
click(W.tabs[3]) checkPreviewTools(false)
click(A.toggle) click(A.toggle) checkPreviewTools(false)
click(W.tabs[1])
for _,b in ipairs({A.toggle,W.styles,W.historyButton,W.bar[1],W.bar[2],W.bar[3]}) do
    assert(string.find(b.dfFace.path,"dropdown$"))
end
for _,b in ipairs({W.editor,W.originalSize,A.resize,W.closeBtn}) do
    assert(string.find(b.dfFace.path,"button$"))
end
assert(W.bar[3].text:GetText()==DFUI.Presets.L("重载界面"))
for i=1,3 do
    local b=W.bar[i]
    assert(b.h==32 and b.y-b.h/2==W.closeBtn.y-W.closeBtn.h/2)
end
local r=S.entries["full.nameplates.width"]
local row=assert(W.rows[r.id])
do
    local skin=DFUI.gui.SettingsSkin
    local test=CreateFrame("CheckButton")
    local mark=test:CreateTexture()
    function test:SetCheckedTexture(path) self.gold=path end
    function test:SetDisabledCheckedTexture(path) self.gray=path end
    function test:GetCheckedTexture() return mark end
    skin.Checkbox(test)
    assert(string.find(test.gold,"check%.tga$") and string.find(test.gray,"check%-off%.tga$"))
    assert(mark.rgb[1]==1 and mark.rgb[2]==1 and mark.rgb[3]==1 and mark.rgb[4]==1)
    assert(row.star.text.fontSize==14 and row.star.text.rgb[1]==DFUI.Typography[S:Favorite(r.id) and "gold" or "hint"][1])
    assert(row.label.fontSize==math.max(11,DFUI.tools.ScaledSize(DFUI.Typography.style.body.size)))
    local cfg=DFUI_PlatesCharacter.config
    local old=cfg.global
    cfg.global={font_size="12"}
    row:Sync(P.active.config)
    assert(row.label.fontSize==12)
    cfg.global=old
    row:Sync(P.active.config)
end
do
    local c=DFUI.Tweaks.Clone(P.active.config)
    local previous=row.label:GetFont()
    local enhanced=SUPERWOW_VERSION
    local field=assert(S.entries["full.nameplates.ccombatthreat"]).field
    local hint=P:CreateSettingsRow(CreateFrame("Frame"),field)
    for _,lang in ipairs({"zhTW","ruRU","koKR"}) do
        c.settingsLanguage=lang
        row:Sync(c)
        assert(row.fullLabel==DFUI.PlateSettings:Label(lang,r.field.def))
        SUPERWOW_VERSION=nil
        hint:Sync(c)
        local label=DFUI.PlateSettings:Label(lang,field.def)
        if lang~=GetLocale() then
            assert(row.label:GetFont()==DFUI:GetInfoOrCons("font").."PlateLabels.ttf")
            assert(hint.label:GetFont()==row.label:GetFont() and hint.fullLabel==label.." (SuperWoW)")
        else
            assert(hint.fullLabel==label.." · SuperWoW")
        end
        SUPERWOW_VERSION="1"
        hint:Sync(c)
        assert(hint.fullLabel==label)
    end
    SUPERWOW_VERSION=enhanced
    hint:Hide()
    row:Sync(P.active.config)
    assert(row.label:GetFont()==previous)
end
assert(row.slide.x+row.slide:GetWidth()+24+row.input:GetWidth()<=row:GetWidth()-70)
assert(row.slide:GetWidth()==214 and row:GetWidth()==635)
assert(W.routes["Chat.enabled"].object.name=="地图与聊天")
assert(W.routes["Assist.masterOn"].object==W.objects["辅助功能"])
do
    for mod,key in pairs({TargetCast="showBar",ItemCompare="enableItemCompare",Cooldowns="showText",
        MacroTools="commands"}) do
        local id=mod..".enabled"
        local child=assert(S.entries[mod.."."..key])
        local old=W.pending[id]
        W.pending[id]=true
        assert(S:Prerequisite(child)==id and S:LocalReason(child)==
            (DFUI:GetTempDB(mod,"enabled") and "重载后启用 DFUI" or "重载后停用 DFUI"),id)
        W.pending[id]=old
    end
    local old=P.active.config.showHostile
    P.active.config.showHostile="hide"
    local combat=S.entries["Ui.showPlates"]
    assert(S:Prerequisite(combat)=="full.nameplates.showhostile" and S.entries[S:Prerequisite(combat)])
    P.active.config.showHostile=old
    -- 设置说明与实际作用范围一致，没有效果的设置写明原因并给出跳转位置。
    do
        local a,raid,oldDB=DFUI.tempDB.Auras,DFUI.tempDB.Raid,DFUI.tempDB
        local oldA,oldRaid,oldArt=DFUI.Tweaks.Clone(a),DFUI.Tweaks.Clone(raid),DFUI.PartyArt
        local oldWow,kinds,icons=SUPERWOW_VERSION,DFUI.Raid.dispelKinds,DFUI.Raid.buffIcons
        local editor=DFUI.Interaction.editor
        local oldOptions=editor.PartyOptions
        local L=DFUI.L
        local function entry(id) return assert(S.entries[id],id) end
        local function blocked(id,text,link)
            local r=entry(id)
            assert(S:LocalReason(r)==text and S:Prerequisite(r)==link,id.." "..tostring(S:LocalReason(r)).." "..tostring(S:Prerequisite(r)))
            assert(GetLocale()=="zhCN" or GetLocale()=="zhTW" or not string.find(L(text),"[\228-\233][\128-\191][\128-\191]"),id)
        end
        local function free(id) assert(not S:ModeReason(entry(id).m,entry(id).k),id) end
        SUPERWOW_VERSION="1.5"

        local mode=a.buffBarMode
        S:Write("Auras","buffBarMode",mode=="Default" and "Buff Bar" or "Default")
        assert(W.pending["Auras.buffBarMode"])
        S:Write("Auras","buffBarMode",mode)
        assert(not W.pending["Auras.buffBarMode"])
        local note=entry("Auras.buffBarMode").note
        assert(string.find(note,"需重载",1,true))

        DFUI.PartyArt=setmetatable({active=true},{__index=oldArt})
        a.partyEnhanced,a.playerBuffs,a.playerDebuffs=false,false,false
        local first=L("请先开启").."「"..S:Title(entry("Auras.partyEnhanced")).."」"
        local off="玩家框体光环已关闭。右上角增益请在「独立增益栏」中设置"
        for _,key in ipairs({"ShowBuffTimer","ShowDebuffTimer","ShowSpiral","AuraSize","AuraSpacing","AurasPerRow",
            "GrowRight","TimerFontSize","TimerStyle","AuraX","AuraY"}) do
            blocked("Auras.party"..key,first,"Auras.partyEnhanced")
            blocked("Auras.player"..key,off,"Auras.playerBuffs")
            free("Auras.target"..key)
        end
        free("Auras.partyBuffs") free("Auras.partyDebuffs") free("Auras.playerBuffs")
        DFUI.PartyArt.active=false
        free("Auras.partyAuraSize")
        DFUI.PartyArt.active=true
        S:Jump(entry("Auras.partyAuraSize"))
        local size=assert(entry("Auras.partyAuraSize").widget)
        S.elements:RefreshDependencies()
        assert(size.isDisabled)
        S:Write("Auras","partyEnhanced",true)
        assert(not size.isDisabled)
        S:Write("Auras","partyEnhanced",false)
        assert(size.isDisabled)
        a.partyEnhanced,a.playerDebuffs=true,true
        free("Auras.partyAuraSize") free("Auras.playerAuraSize")
        for _,unit in ipairs({"player","target","pet","party"}) do
            assert(entry("Auras."..unit.."ShowSpiral").dep==unit.."ShowDebuffTimer")
        end

        raid.partyMode,raid.compact=false,true
        for _,key in ipairs({"dragon","greenHealth","debuffs","tracking","trackSize"}) do
            blocked("Raid."..key,"紧凑模式下不生效","Raid.compact")
        end
        free("Raid.nameSize")
        -- 小队单独关闭紧凑模式时，巨龙样式仍对小队有效。单独布局只提示，不禁止调整。
        raid.partyMode=true
        editor.PartyOptions=function() return {compact=false,width=90,petLane=true} end
        free("Raid.dragon")
        local own=L("小队使用编辑模式中的单独布局，此项只影响团队。")
        for _,id in ipairs({"Raid.width","Raid.compact"}) do
            assert(string.find(S:Detail(entry(id)),own,1,true) and not S:LocalReason(entry(id)),id)
        end
        assert(not string.find(S:Detail(entry("Raid.gap")),own,1,true))
        raid.partyMode=false
        assert(not string.find(S:Detail(entry("Raid.width")),own,1,true))
        editor.PartyOptions=oldOptions

        raid.compact=false
        free("Raid.dragon") free("Raid.rangeAlpha")
        SUPERWOW_VERSION=nil
        blocked("Raid.rangeAlpha","需要 SuperWoW",nil)
        SUPERWOW_VERSION="1.5"
        DFUI.Raid.dispelKinds,DFUI.Raid.buffIcons={"Magic"},{"icon"}
        free("Raid.dispel") free("Raid.buffs")
        DFUI.Raid.dispelKinds,DFUI.Raid.buffIcons={},{}
        blocked("Raid.dispel","你的职业没有驱散法术",nil)
        blocked("Raid.buffs","没有为你的职业预设增益",nil)
        DFUI.Raid.dispelKinds,DFUI.Raid.buffIcons=kinds,icons

        assert(S:DisplayValue("Auras","buffBarSortOrder","Duration ascending")==L("剩余时间从短到长"))
        assert(entry("Shield.shieldTint").title=="护盾段底色" and entry("Shield.shieldTalentFix").title=="记录新的护盾校准值")
        assert(string.find(entry("Shield.shieldAutoCalibrate").note,"清除",1,true))
        assert(string.find(entry("Raid.deficit").title,"代替名字",1,true))
        assert(entry("HealPredict.showFocus").note==entry("HealPredict.showTarget").note)
        for k,v in pairs(oldA) do a[k]=v end
        for k,v in pairs(oldRaid) do raid[k]=v end
        SUPERWOW_VERSION,DFUI.PartyArt=oldWow,oldArt
        S.elements:RefreshDependencies()
        W:Refresh()
        assert(DFUI.tempDB==oldDB)
    end
    local function results(query)
        local set={}
        for _,r in ipairs(S:Find(query)) do set[r.id]=true end
        return set
    end
    for query,child in pairs({["目标施法条"]="TargetCast.showBar",["装备对比"]="ItemCompare.enableItemCompare",
        ["宏命令"]="MacroTools.commands",["冷却数字"]="Cooldowns.showText"}) do
        local daily=results(DFUI.L(query))
        local id=S.entries[child].m..".enabled"
        assert(daily[child] and not daily[id],child)
        assert(results(id)[id],id)
    end
    local alerts=results(DFUI.L("低血量"))
    assert(alerts["Ui.lowHpWarn"] and alerts["Ui.lowHpThreshold"] and alerts["Assist.safeHealth"])
end
row.slide:SetValue(135)
assert(W.draft.config.width==135 and P.active.config.width==112)
assert(not W.bar[3]:IsShown())
click(W.bar[1])
assert(W.review=="draft" and W.candidate)
checkPreviewTools(true)
click(W.singleButton) checkPreviewTools(true)
click(W.bar[3])
assert(not W.review and not W.draft)
checkPreviewTools(false)
click(W.styles)
assert(W.candidate.scene=="dragonflight" and not W.candidate.rows[1])
click(W.choices.sceneTank)
assert(W.candidate.config.width==112 and W.candidate.config.plateLayout=="legacyLayout")
for _,change in ipairs(W.candidate.rows) do assert(change.group==4) end
click(W.bar[2])
click(W.modal.yes)
assert(DFUI_PlatesCharacter.pendingStyle)
local c=DFUI_PlatesCharacter
local function login() P.active=nil P:Login() end
click(W.bar[2])
assert(not c.pendingStyle and not c.initialStyle and c.config.nameplates.width=="112")
for _,key in ipairs({"sceneDamage","sceneTank"}) do
    click(W.styles)
    W:Compare(P:ScenePreview(key),key)
    click(W.bar[2]) click(W.modal.yes)
    assert(c.pendingStyle and c.pendingStyle.scene==key)
    login()
    assert(not c.pendingStyle and c.selectedScene==key and P.active.config.width==112 and P.active.config.plateLayout=="legacyLayout")
    W:Refresh()
end
assert(table.getn(c.styleHistory)==2 and c.initialStyle.config.nameplates.width=="112")
click(W.historyButton)
assert(W.historyRail:IsShown() and W.candidate.historyKey==c.initialStyle)
click(W.bar[2]) click(W.modal.yes)
login() W:Refresh()
assert(P.active.config.width==112 and c.config.unknown.keep==1 and table.getn(c.styleHistory)==3)
click(W.bar[1])
assert(W.saveShade:IsShown() and not W.review)
W.saveBox:SetText("   ") W:SaveStyle() assert(W.saveShade:IsShown())
W.saveBox:SetText("副本") W:SaveStyle() assert(W.review=="styles")
assert(DFUI_PlatesAccount.profiles["副本"].nameplates.width=="112")
W:Review()
click(W.tabs[6])
assert(W.plateTab==6)
assert(W.sharedInfo and string.find(W.sharedInfo:GetText(),DFUI.L("共享时的冷却数字（字号）"),1,true))
do
    local threshold=S.entries["full.appearance.cd.threshold"].field
    local saved=P.active.config.totalThreshold
    assert(W:Stage(threshold,"1234") and string.find(W.sharedInfo:GetText(),"1234",1,true))
    assert(W:Stage(threshold,tostring(saved)) and not W.draft and P.active.config.totalThreshold==saved)
end
-- 连续输入只在停顿后搜索一次，其他操作立即执行或取消等待中的搜索。
do
    W:Open("概览")
    local time,now,shifted=GetTime,1000,IsShiftKeyDown
    IsShiftKeyDown=noop
    GetTime=function() return now end
    local search,runs=W.Search,0
    W.Search=function(self,query,keep) runs=runs+1 return search(self,query,keep) end
    local function wait(t)
        now=now+t
        local fn=S.edit:GetScript("OnUpdate")
        if fn then this=S.edit fn() end
    end
    local function typeText(text) S.edit:SetText(text) fire(S.edit,"OnTextChanged") end
    local before=table.getn(frames)
    for _,text in ipairs({"字","字体","字体大","字体大小"}) do typeText(text) wait(.1) end
    assert(runs==0 and not W.searching and table.getn(frames)==before,"every keystroke ran a search")
    wait(.11)
    assert(runs==1 and W.searching and S.results[1] and not S.edit:GetScript("OnUpdate"))
    local found=S:Find("字体大小")
    assert(table.getn(found)==table.getn(S.results) and found[1]==S.results[1])
    wait(1) assert(runs==1)
    -- 清空文字立即退出，等待中的搜索不能再回来。
    typeText("血条") click(S.edit.clearButton) fire(S.edit,"OnTextChanged")
    assert(not W.searching and not W.typing and W.current.name=="概览")
    wait(1) assert(runs==1 and not W.searching)
    -- 回车立即搜索并定位第一项。
    typeText("Player.frameScale") fire(S.edit,"OnEnterPressed")
    assert(runs==2 and W.current.name=="玩家" and not W.searching)
    wait(1) assert(runs==2)
    W:Open("概览")
    -- Tab 使用当前文字的结果，刷新页面不丢掉输入。
    typeText("Player.frameScale") fire(S.edit,"OnTabPressed")
    assert(runs==3 and W.searching and S.results[1].id=="Player.frameScale")
    W:ExitSearch()
    typeText("血条") W:Refresh()
    assert(runs==4 and W.searching and S.edit:GetText()=="血条")
    W:ExitSearch()
    -- 切页、Esc、设置页签、弹出档案子页和关闭窗口都取消等待中的搜索。
    local sheet=CreateFrame("Frame") sheet.resetSheet=function() end
    for _,leave in ipairs({function() W:Open("玩家") end,function() W:Escape() end,
        function() fire(S.edit,"OnEscapePressed") end,function() click(W.settingsTab) end,
        function() W:Review("styles") W:Review() end,function() W:ShowSheet(sheet) W:Open("概览") end,
        function() W:Closing() W:Open("概览") end}) do
        typeText("血条") leave()
        assert(not W.typing and not W.searching and S.edit:GetText()=="" and base.mainFrame:IsShown())
        wait(1)
        assert(runs==4 and not W.searching)
        W:Open("概览")
    end
    -- 程序设置文字时直接搜索，并覆盖尚未执行的输入。
    typeText("血条") W:Search("Player.frameScale")
    assert(runs==5 and S.results[1].id=="Player.frameScale")
    wait(1) assert(runs==5 and S.edit:GetText()=="Player.frameScale")
    -- 客户端延后通知程序写入的文字时，不重复搜索。改回已搜索的文字同样不重搜。
    fire(S.edit,"OnTextChanged") assert(not W.typing)
    typeText("血条") assert(W.typing)
    typeText("Player.frameScale") wait(1)
    assert(runs==5 and not W.typing and W.searching)
    W:ExitSearch()
    W.Search,GetTime,IsShiftKeyDown=search,time,shifted
    W:Open("姓名板") click(W.tabs[6])
    log("PASS: search waits for a typing pause")
end
W:Search("血条")
assert(W.searching and S.results[1]==r and row:IsShown())
W:Search("full.nameplates.width")
assert(row:IsShown())
row.slide:SetValue(136)
click(row.star)
W:ExitSearch()
assert(W.plateTab==6 and W.draft.config.width==136)
W:Open("我的收藏")
assert(row:IsShown() and row.input:GetText()=="136")
click(W.bar[1]) click(W.bar[2]) click(W.modal.yes)
assert(not W.draft and P.active.config.width==136 and c.initialStyle.config.nameplates.width=="112")
W:Filter("recent")
assert(S.results[1]==r)
W:ExitSearch()
local original=DFUI.Tweaks.Clone(c)
local data=DFUI.Tweaks.Clone(DFUI.tempDB)
local first=DFUI.Tweaks.Clone(DFUI_PROFILES)
for _,scale in ipairs({1,.8}) do
uiScale=scale
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    sw,sh=size[1],size[2]
    W:Clamp(99999,99999)
    local main=base.mainFrame
    local factor=UIParent:GetEffectiveScale()*main:GetScale()
    assert((main.x+920)*factor<sw and (main.y+724)*factor<sh)
    W:Clamp(-90,-90)
    assert(main.x>=4 and main.y>=4)
    assert(base.mainFrame:GetWidth()==920 and base.mainFrame:GetHeight()==660 and base.titleFrame:GetHeight()==64)
    assert(W.body.x==233 and W.rail.w==199 and W.rail.x==18 and W.rail.y==-12 and W.rail.h==602 and S.edit.w==350)
    W:Open("姓名板")
    local function checkPlateViewport()
        local h=(W.plateTab==1 or W.actualSize) and 192 or 166
        assert(A.panel.w==645 and A.panel.h==h)
        assert(-A.panel.y+h+W.viewportHeight<=base.mainFrame:GetHeight()-48 and W.viewportHeight==460-h)
    end
    checkPlateViewport()
    for _,b in ipairs({W.modeButton,A.toggle,W.styles,W.historyButton}) do
        assert(b.h==32 and b.y==-10 and b.y-b.h>=-50)
    end
    local seen={}
    for _,tab in ipairs(W.tabs) do
        click(tab)
        checkPlateViewport()
        for _,other in ipairs(W.tabs) do
            assert((not not other.tabAccent:IsShown())==(other==tab))
        end
        for _,entry in ipairs(W.visible) do
            if entry.id then seen[entry.id]=true end
        end
    end
    for _,field in ipairs(P.fields) do assert(seen[field.record.id],field.path) end
    for i=1,14 do click(A.object) assert(A.mode<=7 and not c.pendingScene and not c.pendingStyle) end
    click(W.styles)
    assert(W.library:IsShown() and W.library:GetWidth()==172 and W.listWidth==457)
    assert(W.library.x+W.library:GetWidth()+16+W.listWidth==645)
    assert(W.singleButton.x+W.singleButton.w<=W.originalSize.x)
    assert(W.originalSize.x+W.originalSize.w<=A.resize.x and A.resize.x+A.resize.w<=645)
    for _,scene in ipairs(DFUI.PlateSettings.sceneOrder) do
        click(W.choices[scene])
        assert(W.candidate.scene==scene and W.choices[scene].marker:IsShown())
        local dock=assert(A.plateColumns)
        assert(dock:IsShown() and dock[1].heading.x==-645/4 and dock[2].heading.x==645/4)
        assert(dock[1].detail.x==dock[1].heading.x and dock[2].detail.x==dock[2].heading.x)
        local function checkRegions(pool,count)
            for i=1,count do
                local v=pool[i]
                if v:IsShown() then
                    local x,y=v.previewX*A.factor,v.previewY*A.factor
                    local right,bottom=x+v.previewW*A.factor,y-v.previewH*A.factor
                    assert(x>=-645/2+13.99 and right<=645/2-13.99 and (right<=-13.99 or x>=13.99))
                    assert(y<=A.panel.h/2+6-67.99 and bottom>=-A.panel.h/2+6+31.99)
                end
            end
        end
        checkRegions(A.textures,A.nt) checkRegions(A.texts,A.nf)
        if scene=="sceneDamage" then
            local edges=A.actorOutlines
            assert(A.mode==4 and edges.current:IsShown() and edges.candidate:IsShown())
            assert(edges.current:GetAlpha()==P.active.config.inactiveAlpha and edges.candidate:GetAlpha()==.8)
            assert(A.canvas:GetAlpha()==1)
            local left,right=false,false
            for i=1,A.nf do
                local t=A.texts[i]
                if t.previewX<0 and t:GetAlpha()==P.active.config.inactiveAlpha then left=true end
                if t.previewX>0 and t:GetAlpha()==.8 then right=true end
            end
            assert(left and right)
        end
        if scene=="dragonflight" then assert(not W.candidate.rows[1] and not W.bar[2]:IsShown())
        else assert(W.candidate.rows[1] and W.differences[2]:IsShown()) end
        for _,row in ipairs(W.visible) do assert(row.w==457 and row.yTop+row.h<=W.content.h) end
    end
    click(A.resize)
    assert(-W.library.y+W.library.h<=W.body.h)
    click(W.reviewBack)
    assert(not W.library:IsShown() and W.listWidth==645 and not A.large)
    assert(not A.plateColumns:IsShown())
    log(sw,sh,GetLocale(),arg[2],scale,main:GetScale(),factor)
end
end
assert(W.SameSnapshot(c,original))
assert(W.SameSnapshot(data,DFUI.tempDB) and W.SameSnapshot(first,DFUI_PROFILES))
if arg[1]=="zhCN" and arg[2]=="1.0" then
    W:Open("档案")
    local profile=base.scrollChildren[3].profile
    click(profile.exportBtn)
    assert(W.sheet and not base.scrollFrame:IsShown())
    W:Escape()
    assert(W.current.name=="档案" and not W.sheet)
    W:Open("迁移与恢复")
    assert(W.sheet)
    W:Escape()
    local routed={}
    for name,obj in pairs(W.objects) do
        local page=W.folders[name]
        assert(W.objectButtons[page and page[1] or name],name.." has no navigation")
        for _,group in ipairs(obj.groups) do
            for _,key in ipairs(group.ids) do
                assert(not routed[key] and W.routes[key]==group,key.." has ambiguous ownership")
                routed[key]=true
            end
        end
        if not obj.tab and name~="迁移与恢复" then
            W:Open(name)
            if obj.extension then
                for _,b in ipairs(obj.buttons) do click(b) end
                click(obj.buttons[1])
            end
            for _,group in ipairs(obj.groups) do
                for _,id in ipairs(group.ids) do assert(S.entries[id],id) end
            end
        end
    end
    S:Jump(S.entries["Nameplates.renderMode"])
    assert(W.current.name=="完整姓名板" and W.modeButton:IsShown())
    W:Search("Nameplates.renderMode")
    assert(W.rows["Nameplates.renderMode"]:IsShown())
    W:ExitSearch()
    local count=0
    for id in pairs(S.entries) do assert(routed[id] and W.routes[id] and W.rows[id],id) count=count+1 end
    log("PASS routes",count)
    for _,id in ipairs({"Ui.lowHpWarn","Assist.safeHealth"}) do
        local page=W.routes[id].object.name
        W:Open(page)
        local link=W.visible[1]
        assert(link.text and link.text:GetText()==DFUI.L("低生命值警报"),page)
        click(link.button)
        assert(W.searching and S.results[1].id=="Ui.lowHpWarn")
        W:ExitSearch()
        assert(W.current.name==page)
    end
    W:Open("团队工具")
    assert(base.selectedTab==5 and base.scrollFrame.child==base.scrollChildren[5])
    W:Open("姓名板")
    click(W.tabs[1])
    assert(not P:Edit(r.field,"99999") and not W.draft)
    for i=1,12 do
        assert(P:Edit(r.field,tostring(100+i)))
        W:Review("draft") W:CommitReview() click(W.modal.yes)
        assert(P.active.config.width==100+i)
    end
    assert(table.getn(c.styleHistory)==10 and c.initialStyle.config.nameplates.width=="112")
    assert(c.styleHistory[1].config.nameplates.width=="111")
    click(W.historyButton)
    local rail=W.historyRail
    assert(rail.pages==2 and rail.page==1 and rail.rows[3].entry==c.styleHistory[1])
    click(rail.next) click(rail.rows[7])
    assert(rail.page==2 and rail.rows[7].marker:IsShown() and W.candidate.historyKey==c.styleHistory[10])
    click(rail.rows[1])
    assert(W.candidate.historyKey==c.initialStyle and not c.pendingStyle)
    local previousOwner=c.styleHistory[10].player
    c.styleHistory[10].player="other"
    click(rail.rows[7])
    assert(not W.candidate and not W.bar[2]:IsShown() and not c.pendingStyle)
    c.styleHistory[10].player=previousOwner
    click(rail.prev) click(W.styles)
    assert(not rail:IsShown() and W.library:IsShown())
    click(W.reviewBack)
    local before=DFUI.Tweaks.Clone(c.config)
    assert(not P:CommitStyle(P:StylePlan(c.config,"相同"),true))
    local function stage()
        local plan=assert(P:ScenePreview("sceneTank"))
        plan.label="坦克"
        assert(P:CommitStyle(plan,true))
    end
    stage()
    local owner=UnitName("player")
    local profile=DFUI_CUR_PROFILE[owner]
    DFUI_CUR_PROFILE[owner]="different"
    login()
    assert(c.pendingStyle and W.SameSnapshot(c.config,before))
    P:CancelStyle()
    DFUI_CUR_PROFILE[owner]=profile
    stage()
    c.pendingStyle.config.nameplates.width="117"
    login()
    assert(c.pendingStyle and W.SameSnapshot(c.config,before))
    P:CancelStyle()
    stage()
    c.config.unknown.keep=10
    login()
    assert(c.pendingStyle and c.config.unknown.keep==10 and P.active.config.width==112)
    P:CancelStyle()
    stage()
    ShaguPlates={}
    login()
    assert(not P.active and c.pendingStyle and c.config.unknown.keep==10)
    ShaguPlates=nil
    P:CancelStyle()
    login()
    assert(P.active.config.width==112)
    local orig=DFUI.Tweaks.Clone(c)
    DFUI_PlatesAccount.profiles["副本"].nameplates.width="122"
    local plan=P:StylePlan(DFUI_PlatesAccount.profiles["副本"],"副本")
    assert(plan.rows[1])
    plan.named="副本"
    DFUI_PlatesAccount.profiles["副本"].nameplates.width="111"
    assert(not P:CommitStyle(plan,true) and W.SameSnapshot(c,orig))
    DFUI.tempDB.Nameplates.renderMode="basic"
    W:Open("姓名板")
    assert(W.current.name=="姓名板" and not W.historyButton:IsShown())
    W.modeButton:StepChoice(-1)
    assert(W.modal:IsShown())
    click(W.modal.yes)
    assert(DFUI.tempDB.Nameplates.renderMode=="full" and W.current.name=="完整姓名板")
    log("PASS history, pending conflicts, invalid, profile, external ownership and partial mode")
    click(W.tabs[1])
    local layout=assert(W.rows["full.dfui.plateLayout"]).input
    local function changeLayout(target,role)
        local prior=DFUI.Tweaks.Clone(P.active.config)
        local overrides=DFUI.Tweaks.Clone(c.sceneOverrides)
        layout:StepChoice(target=="dragonflight" and 1 or -1)
        assert(W.draft and W.draft.scene==role and W.draft.config.plateLayout==target)
        click(W.bar[1])
        assert(table.getn(W.candidate.rows)==1 and W.candidate.rows[1].field.def.key=="plateLayout")
        if target=="dragonflight" then assert(W.differences[2][3]:GetText()==DFUI.PlateSettings:SceneText("layoutOnly")) end
        click(W.bar[2]) click(W.modal.yes)
        assert(c.selectedScene==role and W.SameSnapshot(c.sceneOverrides,overrides))
        login() W:Refresh()
        prior.plateLayout=target
        assert(P.active.scene==role and W.SameSnapshot(P.active.config,prior))
    end
    for _,arrangement in ipairs({"legacyLayout","dragonflight"}) do
        if P.active.config.plateLayout~=arrangement then changeLayout(arrangement,P.active.scene) end
        for _,role in ipairs({"sceneTank","sceneDamage","sceneHeal","scenePvP"}) do
            click(W.styles)
            assert(W.candidate.scene==P.active.scene)
            click(W.choices[role])
            assert(W.candidate.config.plateLayout==arrangement)
            for _,row in ipairs(W.candidate.rows) do assert(row.group==4) end
            click(W.bar[2]) click(W.modal.yes)
            assert(c.pendingStyle.scene==role)
            login() W:Refresh()
            assert(P.active.scene==role and P.active.config.plateLayout==arrangement and P.active.config.width==112)
            for k,v in pairs(DFUI.PlateSettings.scenes[role]) do assert(P.active.config[k]==v,k) end
            changeLayout(arrangement=="legacyLayout" and "dragonflight" or "legacyLayout",role)
            changeLayout(arrangement,role)
        end
    end
    log("PASS both layouts x four roles, draft, reload, layout round trip and role selection")
    local identical=DFUI.Tweaks.Clone(c.config)
    c.selectedScene="dragonflight"
    c.sceneOverrides={}
    login() W:Refresh()
    click(W.styles) click(W.choices.scenePvP)
    assert(W.candidate.roleOnly and not W.candidate.rows[1])
    click(W.bar[2]) click(W.modal.yes)
    login() W:Refresh()
    assert(c.selectedScene=="scenePvP" and W.SameSnapshot(c.config,identical))
    local restore=P:RestoreStyle(c.styleHistory[1])
    assert(restore.roleOnly and P:CommitStyle(restore,true))
    login()
    assert(c.selectedScene=="dragonflight" and W.SameSnapshot(c.config,identical))
    log("PASS role-only changes and history restore with matching manual values")
    -- Open role comparison straight from a layout draft. Browsing and backing
    -- out must keep the draft and leave the applied character untouched.
    W:Refresh()
    for _,target in ipairs({"legacyLayout","dragonflight"}) do
        local before=DFUI.Tweaks.Clone(c)
        layout:StepChoice(target=="dragonflight" and 1 or -1)
        local draft=assert(W.draft)
        assert(draft.config.plateLayout==target)
        click(W.styles)
        assert(W.review=="styles" and W.candidate.config.plateLayout==target)
        for _,id in ipairs({"sceneTank","sceneHeal","scenePvP","sceneDamage"}) do
            click(W.choices[id])
            assert(W.candidate.edits["dfui.plateLayout"]==target and W.candidate.config.plateLayout==target)
            assert(A.mode==({sceneTank=4,sceneHeal=2,scenePvP=1,sceneDamage=4})[id])
        end
        local edges=assert(A.actorOutlines)
        assert(edges.current~=edges.candidate and edges.current:IsShown() and edges.candidate:IsShown())
        assert(edges.current:GetAlpha()==P.active.config.inactiveAlpha and edges.candidate:GetAlpha()==.8)
        assert(A.canvas:GetAlpha()==1)
        click(A.object)
        assert(W.manualSample and A.mode==5)
        click(W.choices.sceneDamage)
        assert(A.mode==4 and not W.manualSample)
        click(W.singleButton)
        assert(not edges.current:IsShown() and edges.candidate:IsShown())
        click(W.reviewBack)
        assert(W.draft==draft and not W.review and W.SameSnapshot(before,c))
        click(W.styles)
        local role=target=="dragonflight" and "sceneTank" or "sceneDamage"
        click(W.choices[role])
        click(W.bar[2]) click(W.modal.yes)
        assert(not W.draft and c.pendingStyle and c.pendingStyle.scene==role)
        assert(W.SameSnapshot(c.config,before.config) and c.pendingStyle.config.dfui.plateLayout==target)
        login() W:Refresh()
        assert(not c.pendingStyle and c.selectedScene==role and P.active.config.plateLayout==target)
        assert(P.active.config.width==112 and P.active.config.healthHeight==8)
    end
    log("PASS draft to role comparison, opacity, independent borders, back and combined reload")
end
-- Reproduce the small legacy-to-compact tank comparison with a channel.
do
    DFUI_PlatesCharacter={config=assert(P:PresetConfig({},{
        width=86,healthHeight=4,castHeight=8,castSpellName=true,castTargetOnly=false,
        castbar=true,plateLayout="legacyLayout",inactiveAlpha=.75,blizzardBorder=false,borderSize=1,
    }))}
    login()
    W:Open("姓名板") click(W.tabs[1])
    W.rows["full.dfui.plateLayout"].input:StepChoice(1)
    click(W.styles) click(W.choices.sceneTank)
    local dock=A.plateColumns
    local D=DFUI.PlateSettings
    assert(string.find(dock[1].heading:GetText(),D:SceneText("legacyLayout"),1,true))
    assert(string.find(dock[2].heading:GetText(),D:SceneText("layoutOnly"),1,true))
    assert(string.find(dock[1].detail:GetText(),"75%",1,true))
    assert(string.find(dock[2].detail:GetText(),"85%",1,true))
    local function compare()
        local clocks,casts,health=0,0,{}
        for i=1,A.nf do
            local v=A.texts[i]
            if v:GetText()=="1.2" then clocks=clocks+1 end
        end
        for i=1,A.nt do
            local v=A.textures[i]
            local span=v.previewW
            if math.abs(span-86*.4)<.45 then casts=casts+1 end
            if math.abs(span-86*.47)<.5 then table.insert(health,v) end
        end
        assert(clocks==2 and casts==2 and table.getn(health)==2)
        assert(math.abs(health[1].previewY-health[2].previewY)<.001)
        if not A.large then assert(math.abs((health[2].previewX-health[1].previewX)*A.factor-645/2)<1) end
        log("TANK",GetLocale(),arg[2],A.factor,dock[1].heading:GetText(),dock[2].heading:GetText())
    end
    compare()
    local normal=A.factor
    click(W.originalSize) compare()
    assert(A.factor==1)
    click(A.resize) compare()
    assert(A.factor>normal)
    click(W.singleButton) assert(not dock:IsShown())
    click(W.singleButton) compare()
    click(W.reviewBack) assert(not dock:IsShown() and W.draft)
end
-- 上级关闭时，子项写出原因并置灰；开启后恢复。
do
    login()
    W.draft=nil
    W:Open("姓名板")
    local c=P.active.config
    local D=DFUI.PlateSettings
    local L=DFUI.L
    local function record(key)
        for _,f in ipairs(P.fields) do if f.def.key==key then return f.record end end
    end
    for key,list in pairs(D.parents) do
        assert(record(key),key)
        for _,name in ipairs(list) do assert(name=="classColor" or record(name),name) end
    end
    local function need(key,parent)
        local r=record(key)
        local id=parent=="classColor" and "Nameplates.classColor" or record(parent).id
        assert(S:Blocked(r) and S:Prerequisite(r)==id,key)
        assert(S:LocalReason(r)==L("请先开启").."「"..S:Title(S.entries[id]).."」",S:LocalReason(r))
    end
    local function free(key)
        local r=record(key)
        assert(not S:Blocked(r) and S:LocalReason(r)=="角色独立设置",key..S:LocalReason(r))
    end
    local saved={}
    for k,v in pairs(c) do saved[k]=v end
    local class=DFUI:GetTempDB("Nameplates","classColor")
    local superwow=SUPERWOW_VERSION
    SUPERWOW_VERSION="1.5"
    c.showHP=false need("hpFormat","showHP") need("minImprovements","showHP")
    c.showHP=true c.estimateHP=false free("hpFormat") need("minImprovements","estimateHP")
    c.combatBorder=false c.combatBar=false need("onMeColor","combatBorder")
    c.combatBar=true c.stateOnMe=true free("onMeColor")
    c.stateOnMe=false need("onMeColor","stateOnMe")
    DFUI.tempDB.Nameplates.classColor=false need("enemyClassColor","classColor")
    DFUI.tempDB.Nameplates.classColor=true free("enemyClassColor")
    c.showDebuffs=true c.debuffFilter="none"
    assert(S:LocalReason(record("debuffBlacklist"))=="筛选模式选「黑名单」时生效" and not S:Blocked(record("debuffBlacklist")))
    c.debuffFilter="blacklist" free("debuffBlacklist")
    c.plateLayout="dragonflight"
    assert(S:LocalReason(record("hiDPI"))=="仅在「原有布局」下生效" and S:Prerequisite(record("hiDPI"))=="full.dfui.plateLayout")
    c.plateLayout="legacyLayout" c.pixelPerfect=true free("hiDPI")
    local plates=DFUI:GetTempDB("Ui","showPlates")
    c.showHostile="always"
    DFUI.tempDB.Ui.showPlates=true
    assert(S:LocalReason(record("showHostile"))=="已开启「仅在战斗中显示敌对姓名板」，脱战时隐藏" and not S:Blocked(record("showHostile")))
    DFUI.tempDB.Ui.showPlates=plates
    SUPERWOW_VERSION=superwow
    for k in pairs(c) do c[k]=saved[k] end
    DFUI.tempDB.Nameplates.classColor=class
    -- 逐页核对实际控件，包括滑条、步进按钮和色块。
    local seen=0
    c.showHP=false c.castbar=false c.targetGlow=false
    for _,tab in ipairs(W.tabs) do
        if tab:IsShown() then
            click(tab)
            for id,row in pairs(W.rows) do
                local r=S.entries[id]
                if r and r.field and row:IsShown() then
                    local off=S:Blocked(r) and true or nil
                    assert(row.input.dfParentOff==off,r.id)
                    if off then seen=seen+1 end
                end
            end
        end
    end
    assert(seen>=6,seen)
    for k in pairs(c) do c[k]=saved[k] end
    W:Refresh()
    for id,row in pairs(W.rows) do
        local r=S.entries[id]
        if r and r.field and row:IsShown() and not S:Blocked(r) then assert(not row.input.dfParentOff,r.id) end
    end
    -- 草稿改动上级后，同页子项立即更新。
    for _,tab in ipairs(W.tabs) do
        if tab:IsShown() then
            click(tab)
            local r=record("glowColor")
            if W.rows[r.id] and W.rows[r.id]:IsShown() then
                assert(W:Stage(record("targetGlow").field,c.targetGlow and "0" or "1"))
                assert((W.rows[r.id].input.dfParentOff or false)==(c.targetGlow and true or false))
                assert(W:Stage(record("targetGlow").field,c.targetGlow and "1" or "0") and not W.draft)
                assert((W.rows[r.id].input.dfParentOff or false)==not c.targetGlow)
                seen=nil
                break
            end
        end
    end
    assert(not seen,"glow row")

    local db=DFUI.tempDB
    local function reason(id,text,target)
        local r=S.entries[id]
        assert(S:LocalReason(r)==text,id..tostring(S:LocalReason(r)))
        assert(S:Prerequisite(r)==target,id..tostring(S:Prerequisite(r)))
    end
    local function with(m,k,v,action)
        local old=db[m][k]
        db[m][k]=v S.elements:RefreshDependencies()
        action()
        db[m][k]=old S.elements:RefreshDependencies()
    end
    for _,id in ipairs({"Bags.markNew","Bags.bagAlpha","Items.stockDetails","Loot.mousecursor"}) do
        W:Open(W.routes[id].object.name,id)
        assert(S.entries[id].widget,id)
    end
    with("Bags","inventoryMode","独立",function()
        reason("Bags.mergeBank","背包布局为「独立」时不生效","Bags.inventoryMode")
        reason("Bags.markNew","背包布局为「独立」时不生效","Bags.inventoryMode")
        assert(S.entries["Bags.markNew"].widget.isDisabled and not S.entries["Bags.inventoryScale"].widget.isDisabled)
        reason("Bags.inventoryScale","背包布局为「独立」时，只缩放背包与银行的记录窗口")
    end)
    with("Bags","inventoryMode","组合",function()
        assert(not S:LocalReason(S.entries["Bags.markNew"]) and not S.entries["Bags.markNew"].widget.isDisabled)
        with("Bank","enabled",false,function() reason("Bags.mergeBank","需启用「银行」模块","Bank.enabled") end)
    end)
    with("Bags","hoverShow",true,function()
        reason("Bags.bagAlpha","仅悬停显示时，按钮固定为不透明","Bags.hoverShow")
        assert(S.entries["Bags.bagAlpha"].widget.isDisabled)
    end)
    with("Bags","rememberStock",false,function()
        reason("Items.stockDetails",L("请先开启").."「"..S:Title(S.entries["Bags.rememberStock"]).."」","Bags.rememberStock")
        assert(S.entries["Items.stockDetails"].widget.isDisabled)
    end)
    with("Ui","darkFrames",false,function() assert(S:Prerequisite(S.entries["Ui.darkTint"])=="Ui.darkFrames") end)
    with("Loot","mousecursor",true,function()
        local old=DFUI_FRAMEPOS
        DFUI_FRAMEPOS={DFUILootFrame={}}
        reason("Loot.mousecursor","已在编辑模式固定位置，重新勾选可恢复跟随")
        assert(not S.entries["Loot.mousecursor"].widget.isDisabled)
        DFUI_FRAMEPOS={}
        assert(not S:LocalReason(S.entries["Loot.mousecursor"]))
        DFUI_FRAMEPOS=old
    end)
    W:Open("辅助功能")
    with("Assist","enabled",false,function()
        reason("Assist.autoRepair","请先启用该模块并重载界面","Assist.enabled")
        local count=0
        for _,id in ipairs({"Assist.masterOn","Assist.autoRepair","Assist.rollGreen","Assist.targetArrowStyle"}) do
            W:Open(W.routes[id].object.name,id)
            local row=W.rows[id]
            if row and row:IsShown() then assert(row.input.dfParentOff,id) count=count+1 end
        end
        assert(count>=3,count)
    end)
    W:Refresh()
    for id,row in pairs(W.rows) do assert(not row:IsShown() or not S.entries[id] or S.entries[id].tab~=17 or not row.input.dfParentOff,id) end
    -- 文字写明实际条件。
    for id,text in pairs({["SuperWoW.chatBubbles"]="气泡本身请在系统设置中开关",
        ["Loot.extend_quality"]="仅自动拾取时生效",["Loot.fade_time"]="手动拾取立即关闭",
        ["Bags.rememberStock"]="取消勾选会清除",["Assist.guildCombatAlert"]="80%",
        ["Assist.linkItemEnUS"]="先打开聊天输入框",["full.nameplates.spellname"]="紧凑布局下只显示"}) do
        local r=assert(S.entries[id],id)
        assert(string.find(S:Detail(r),r.field and text or L(text),1,true) or GetLocale()~="zhCN",id..S:Detail(r))
    end
    log("PASS parent switches: nameplate, bags, stock, loot and assist reasons")
end
do
    local old=SUPERWOW_VERSION
    SUPERWOW_VERSION="1.5"
    for visit=1,2 do
        W:Open("诊断")
        W:Open("SuperWoW")
        click(W.current.buttons[2])
        for _,key in ipairs({"castTracking","macroExtend","spellLink","mouseoverCast","guidCombatText","enchantLink","chatBubbles"}) do
            local id="SuperWoW."..key
            local r,row=S.entries[id],assert(W.rows[id],id)
            local input=assert(row.input,id)
            assert(input==r.workspaceControl and input:GetParent()==row and input:IsShown(),id)
            assert(r.widget~=input and r.widget:GetParent()~=row,id)
            assert((not not input:GetChecked())==S:Values(r),id)
        end
    end
    local r=S.entries["SuperWoW.castTracking"]
    local before=S:Values(r)
    r.workspaceControl:SetChecked(not before)
    click(r.workspaceControl)
    assert(S:Values(r)~=before and (not not r.widget:GetChecked())==S:Values(r))
    S:Write(r.m,r.k,before)
    assert((not not r.workspaceControl:GetChecked())==before)
    SUPERWOW_VERSION=old
    log("PASS: SuperWoW checkboxes stay inside workspace on first open, return and toggle")
end
log("PASS V2")
