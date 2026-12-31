-- Append to the settings harness in plate_release.py.
local P,host=DFUI.gui.Samples,DFUI.Plates
local db=DFUI.tempDB.Nameplates
db.enabled,db.renderMode,db.matchScale=true,"full",true
DFUI.Tweaks.external={}
DFUI_PlatesCharacter={config={nameplates={width="120",targetzoom="0"}}}
host:Login()
local char=DFUI_PlatesCharacter
local old,backup=char.config,char.previous
assert(host.active and GetLocale()==arg[1])
if not P.panel then P:Build() end
P.shown=true
P:EnsurePicker("Plate")
P.room,P.limit=100,790
local cvar=GetCVar
local res
function GetCVar(k) if k=="gxResolution" then return res end return cvar(k) end
function UIParent:GetScale() return .8 end
function WorldFrame:GetEffectiveScale() return 1 end
local count=0
local unchanged={}
local frame=CreateFrame
function CreateFrame(kind,name,parent)
    local f=frame(kind,name,parent)
    function f:SetBackdrop(t) self.backdrop=t end
    return f
end
local function checkOutlines(legacy,pixel)
    local n,white=0,0
    for actor,f in pairs(P.actorOutlines) do
        if f:IsShown() then
            n=n+1
            local bg,rgb=f.backdrop,f.borderColor
            if legacy then
                assert(string.find(bg.edgeFile,"border_blizz") and bg.edgeSize==6)
            else
                assert(bg.edgeFile=="Interface\\Buttons\\WHITE8X8" and math.abs(bg.edgeSize-pixel)<.0001)
                if actor.target then
                    assert(rgb[1]==1 and rgb[2]==1 and rgb[3]==1 and rgb[4]==1 and f:GetAlpha()==1)
                    white=white+1
                else assert(rgb[1]~=1 and f:GetAlpha()==P.classicPlan.config.inactiveAlpha) end
            end
        end
    end
    assert(n>=1 and (legacy or white==1))
end
local function checkCastIcon(g)
    local heal,bar,mark
    for i=1,P.nt do
        local t=P.textures[i]
        if t.path=="Interface\\Icons\\Spell_Holy_Heal02" then heal=t end
        if t.path==DFUI.PlateSettings.media.."raidicons" then mark=t end
        if t.previewW==g.width and t.previewH==g.castH then bar=t end
    end
    assert(heal and bar and mark)
    assert(heal.previewX+heal.previewW+g.pixel<=bar.previewX+.0001,"cast icon overlaps preview bar")
    assert(mark.previewX+mark.previewW+g.pixel<=heal.previewX+.0001,"raid marker overlaps cast icon")
end
local function check(pool,n)
    for j=1,n do
        local t=pool[j]
        if t:IsShown() then
            local x,y=t.previewX,t.previewY
            assert(math.max(math.abs(x),math.abs(x+t.previewW))*P.factor<=P.limit/2+.01)
            assert(math.max(math.abs(y),math.abs(y-t.previewH))*P.factor<=P.room/2+.01)
        end
    end
end
-- Render both stored appearances independently. Changing roles must preserve each.
local compact=assert(host:ClassicPreview()).source
local function use(raw)
    char.config=raw
    host.active=host:Read(raw)
    host.active.scene="dragonflight"
end
for _,size in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
    res=size
    local _,_,height=string.find(res,"x(%d+)")
    local pixel=768/tonumber(height)/.8
    for i=7,15 do
        DFUI.tempDB["GUI-Dragonflight"].guiFontScale=i/10
        for j,key in ipairs(DFUI.PlateSettings.sceneOrder) do
            use(compact)
            P.classicPlan=assert(host:ScenePreview(key))
            P:Select("Plate",7+j)
            local g=assert(P.classicGeometry)
            assert(math.abs(g.pixel-pixel)<.0001 and math.abs(g.width-86)<=pixel)
            assert(math.abs(g.height-4)<=pixel and g.above and g.firstY>=g.nameTop)
            checkOutlines(false,pixel)
            if key=="dragonflight" then checkCastIcon(g) end
            assert(P.nt>0 and P.nf>0 and P.factor>0)
            check(P.textures,P.nt) check(P.texts,P.nf)
            local k=size..key
            local dims=table.concat({g.width,g.height,g.pixel,P.factor},":")
            assert(not unchanged[k] or unchanged[k]==dims,"settings font changed plate geometry")
            unchanged[k]=dims
            log("SCENE",GetLocale(),res,i/10,.8,key,g.width,g.height,g.pixel,P.factor,P.nt,P.nf)
            use(old)
            P.classicPlan=assert(host:ScenePreview(key))
            assert(P.classicPlan.config.width==120 and P.classicPlan.config.plateLayout=="legacyLayout")
            P:Select("Plate",7+j)
            assert(not P.classicGeometry and P.nt>0 and P.nf>0)
            checkOutlines(true,pixel)
            check(P.textures,P.nt) check(P.texts,P.nf)
            assert(old==char.config and backup==char.previous and not char.config.dfui)
            count=count+1
        end
    end
end
assert(count==180)
CreateFrame=frame
-- Live visibility can differ from the preference. Watch an open preview
-- without selecting the scene again or applying the draft.
local D,L=DFUI.PlateSettings,DFUI_Libs.libnameplate
local expected={zhCN="预览",zhTW="預覽",enUS="Preview",deDE="Vorschau",frFR="Aperçu",
    esES="Vista previa",ruRU="Просмотр",koKR="미리 보기"}
assert(D:SceneText("preview")==expected[arg[1]])
local function contains(key)
    return string.find(P.caption:GetText(),D:SceneText(key),1,true)
end
local function hasStatus(key)
    -- The Korean toggle instruction also contains the words for "allies visible".
    return string.find(P.caption:GetText()," · "..D:SceneText(key).." · ",1,true)
end
ShowFriendNameplates=function() end
HideFriendNameplates=ShowFriendNameplates
L:Visibility("world")
P.classicPlan=assert(host:ScenePreview("sceneHeal"))
local plan=P.classicPlan
P:Select("Plate",11)
assert(hasStatus("friendsOff") and contains("hide") and contains("toggle") and contains("click"))
FRIENDNAMEPLATES_ON=true L:Visibility()
assert(hasStatus("friendsOn") and not hasStatus("friendsOff") and contains("hide"))
assert(FRIENDNAMEPLATES_ON and plan==P.classicPlan and old==char.config and backup==char.previous)
plan.config.nameOnlyThrough=true P:Repaint()
assert(contains("namesThrough"))
plan.config.clickThrough=true P:Repaint()
assert(contains("through") and not contains("namesThrough"))
FRIENDNAMEPLATES_ON=nil L:Visibility()
assert(hasStatus("friendsOff") and not hasStatus("friendsOn"))
P.classicPlan=nil
for _,scene in ipairs({"sceneTank","sceneHeal","scenePvP"}) do
    assert(host:ApplyScene(assert(host:ScenePreview(scene))))
end
plan=assert(host:ScenePreview("dragonflight"))
P.classicPlan=plan
P:Select("Plate",8)
assert(contains("original") and contains("scenePvP") and contains("dragonflight") and contains("preview"))
assert(not contains("carry") and not plan.config.attackMarker and not plan.config.friendlyNameOnly and not plan.config.totemIcons)
local retained=host:ScenePreview("dragonflight",{true,true,true,false})
assert(retained.config.totemIcons and D:Retained(retained))
plan.compare=true P:Repaint()
assert(contains("original") and not contains("carry"))
local tools,bar={},CreateFrame("Frame",nil,P.panel)
host:BuildStyleTools(tools,bar)
for _,lang in ipairs({"zhCN","enUS",arg[1]}) do
    host.active.config.settingsLanguage=lang
    bar:SyncLabels()
    assert(not bar.preview and not bar.classic)
    assert(bar.picker.selectedValue=="scenePvP")
    host.active.config.width=177
    bar:SyncLabels()
    assert(bar.picker.selectedValue=="scenePvP" and bar.picker.text:GetText()==D:SceneText("scenePvP"))
    host.active.config.width=86
    assert(bar.picker.choiceLabel("sceneHeal")==D:Text(lang,"sceneHeal"))
    assert(P.pickers.Plate.choiceLabel(nil,11)==D:Text(lang,"sceneHeal"))
end
P.classicPlan=nil
bar.selectScene(2)
assert(host:SceneIndex()==5 and bar.picker.selectedValue=="sceneTank" and char.pendingScene=="sceneTank")
host.active=nil host:Login()
assert(host:SceneIndex()==2 and not char.pendingScene)
bar.selectScene(1)
assert(host:SceneIndex()==2 and char.pendingScene=="dragonflight" and contains("reload"))
host.active=nil host:Login()
bar:SyncLabels()
assert(host:SceneIndex()==1 and bar.picker.selectedValue=="dragonflight")
assert(not host.active.config.attackMarker and host.active.config.inactiveAlpha==.75)
log("PASS: plate locale, live visibility, input modes, carried options and original",arg[1])
