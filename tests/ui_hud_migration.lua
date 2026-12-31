-- Exercise the real inspector, including optional components and the shared
-- global appearance markers, with disposable profile and layout stores.
DFUI_TEST_HUD_SETTINGS=true
local E,I,_,_,fire,click=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
local W,S=DFUI.gui.Workspace,DFUI.gui.Settings
local migrated={
    playerBuffs="Auras.playerTimerStyle",
    targetBuffs="Auras.targetTimerStyle",
    petBuffs="Auras.petTimerStyle",
    partyBuffs="Auras.partyTimerStyle",
    DFUI_BuffBar_Buffs="Auras.buffBarTimerStyle Auras.buffBarTimerInside",
    Minimap="Map.mapShadow Map.showZoom Map.mapColor Map.mapDarkMode Map.showSunMoon Map.playerArrow",
    MapCollector="Collector.collectDarkMode",
    MinimapTopPanel="Map.topPanelFont",
    MainMenuBarBackpackButton="Bags.toggleBags Bags.showToggle Bags.bagColor Bags.bagDarkMode",
    DFUIMicroMenuContainer="Micro.switchColor Micro.microColor Micro.microDarkMode",
    DFUI_ComboPoints="ComboPoints.color",
    DFUI_XPBar="Xprep.showXpBar",
    DFUICastbar="Cast.showShadow",
    PlayerFrame="Player.glowSpeed Player.glowAlpha",
}
W:Open("玩家")
local function open(id,target)
    assert(W:HUDTarget(id)==target,id)
    W:Locate(S.entries[id])
    assert(I.mode==E and E.panelOwner and E.panelOwner.id==target,id)
    for _,row in ipairs(E.inspector.controls) do
        if row:IsShown() and not row.keys[2] then
            local key=row.keys[1]
            if key==id or E:PanelEntry(key).colorID==id then
                assert(not row.readOnly,id)
                return row,key
            end
        end
    end
    error("missing control "..id)
end
local function change(row,key)
    local old=E:PanelValue(E.panelOwner,key)
    click(row.more.disabled and row.less or row.more)
    local v=E:PanelValue(E.panelOwner,key)
    assert(v~=old,key)
    return v
end
local id="Map.mapColor"
local db=DFUI.Tweaks.Clone(DFUI.tempDB)
local positions=DFUI.Tweaks.Clone(DFUI_FRAMEPOS)
-- Cancel, save after undo, and a callback failure must never opt out of
-- global changes, even with an RGB channel already in the draft.
for _,mode in ipairs({"cancel","undo","failure"}) do
    local row,key=open(id,"Minimap")
    change(row,key)
    if mode=="cancel" then I:Close()
    elseif mode=="undo" then
        E:Undo()
        E:Commit()
        if I.mode then I:Close() end
    else
        local callback=DFUI.TriggerCallback
        local rejected
        DFUI.TriggerCallback=function(self,name,value)
            if name=="Map_mapColor_changed" and not rejected then rejected=true return false end
            return callback(self,name,value)
        end
        click(E.saveButton)
        DFUI.TriggerCallback=callback
        assert(rejected and not I.mode)
    end
    assert(not S:GlobalLookOverride(id) and W.SameSnapshot(db,DFUI.tempDB),mode)
end
print("PASS global appearance stays linked on cancel, undo and failed commit")
local count,flags=0,0
local function check(target,id)
    local r=S.entries[id]
    local before=DFUI.Tweaks.Clone(DFUI.tempDB)
    local row,key=open(id,target)
    local old=E:PanelValue(E.panelOwner,key)
    local scene=E.inspector.scene
    local tiles=scene.nt
    change(row,key)
    if id=="Player.glowSpeed" or id=="Player.glowAlpha" then
        assert(scene.mode==9 and scene.canvas:GetScript("OnUpdate"),id)
    elseif id=="Bags.toggleBags" or id=="Bags.showToggle" then
        assert(scene.nt~=tiles,id)
    elseif id=="Auras.playerTimerStyle" then
        assert(scene.nf>0,id)
    end
    E:Undo()
    assert(E:PanelValue(E.panelOwner,key)==old,id)
    local desired=change(row,key)
    assert(W.SameSnapshot(before,DFUI.tempDB),id.." wrote during preview")
    click(E.saveButton)
    assert(not I.mode and not W.SameSnapshot(before[r.m][r.k],DFUI.tempDB[r.m][r.k]),id)
    open(id,target)
    assert(E:PanelValue(E.panelOwner,key)==desired,id)
    I:Close()
    local global=DFUI.gui.SettingTiers[id]=="global"
    assert((not not S:GlobalLookOverride(id))==global,id)
    if global then flags=flags+1 end
    count=count+1
end
for target,keys in pairs(migrated) do
    for key in string.gfind(keys,"%S+") do check(target,key) end
end
assert(count==26 and flags==9 and not DFUI.tempDB.Auras.partyEnhanced)
for _,key in ipairs({"hotkeyColour","macroColour","barsColor","highlightColor","hotkeyFont","barsDarkMode"}) do
    check("DFUI_MainBar","Bars."..key)
end
assert(flags==15 and W.SameSnapshot(positions,DFUI_FRAMEPOS))
print("PASS 26 controls, 15 independent appearance markers, unchanged layout",GetLocale(),arg[2])
-- Meeting the global value again must not silently opt this profile back in.
local look=DFUI.gui.GlobalLook
local dark=look.groups[1]
local personal=DFUI.tempDB.Map.mapDarkMode
local other=personal<.5 and .8 or .2
W:Open(look.name)
local function setDark(value)
    local slider=dark.row.slider
    slider:SetValue(value*10)
    fire(slider,"OnMouseDown")
    fire(slider,"OnMouseUp")
    assert(dark.row.value==value)
end
setDark(personal)
setDark(other)
assert(DFUI.tempDB.Map.mapDarkMode==personal and S:GlobalLookOverride("Map.mapDarkMode"))
click(dark.row.details)
for i,row in ipairs(W.visible) do
    if row==dark.row then
        for j,key in ipairs(dark.ids) do
            if key=="Map.mapDarkMode" then click(W.visible[i+j].button) break end
        end
        break
    end
end
assert(DFUI.tempDB.Map.mapDarkMode==other and not S:GlobalLookOverride("Map.mapDarkMode"))
setDark(.6)
assert(DFUI.tempDB.Map.mapDarkMode==.6 and S:GlobalLookOverride("Map.mapColor"))
print("PASS global collision, individual relink and subsequent global change")
-- Simulate a session without the optional collector and a missing pet
-- aura inspector. Links must follow the nearest remaining visible page.
W.hudMissing={MapCollector=true,petBuffs=true}
W.hudSource=nil
W:PrepareHUD()
assert(not W:HUDTarget("Collector.collectDarkMode") and W.folders["缩放与按钮"])
assert(not W:HUDTarget("Auras.petTimerStyle") and W.hudParent["宠物"]=="宠物光环")
for _,key in ipairs({"Collector.collectDarkMode","Auras.petTimerStyle"}) do
    W:Locate(S.entries[key])
    assert(not I.mode and W.rows[key] and W.rows[key]:IsShown(),key)
end
print("PASS optional controls return to their original pages")
