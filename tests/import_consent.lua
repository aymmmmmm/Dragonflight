DFUI_TEST_TOC=arg[4]=="fix" and "Dragonflight-Fix.toc" or "Dragonflight.toc"
-- Lua 5.0.3. Reuse the settings fixture through the first import dialog.
local file=assert(io.open("tests/ui_settings.lua"))
local src=file:read("*a")
file:close()
local start=assert(string.find(src,"    local share=p.shareDialog",1,true))
local cut=assert(string.find(src,"    share.editBox:SetText(encoded)",start,true))
local dialog,fire,report=assert(loadstring(string.sub(src,1,cut-1).."return share,fire,log end"))()
local reload=0
ReloadUI=function() reload=reload+1 end
local function click(b) fire(b,"OnClick") end
local function preview(data)
    dialog.editBox:SetText(assert(DFUI:SerializeProfile(nil,data)))
    fire(dialog.editBox,"OnTextChanged")
    click(dialog.importBtn)
    return assert(dialog.preview,dialog.status:GetText())
end
local function check(value)
    local db=DFUI.tempDB.Assist
    assert(db.autoSell==value and db.autoRelease==value and db.autoRepair==value)
end
local module="GUI-Dragonflight"
local prior=DFUI.Tweaks.Clone(DFUI.tempDB[module])
local appearance={globalDarkMode=.4,globalFrameTint={.8,0,.2},globalAccentColor={1,.6,.6},
    globalLookOverrides={["Player.playerDarkMode"]=true}}
local function checkLook()
    local gui=DFUI.tempDB[module]
    assert(DFUI.tempDB.Player.playerDarkMode==.4 and gui.globalDarkMode==.4)
    assert(gui.globalLookOverrides["Player.playerDarkMode"])
    assert(DFUI.gui.Workspace.SameSnapshot(gui.globalFrameTint,appearance.globalFrameTint))
    assert(DFUI.gui.Workspace.SameSnapshot(gui.globalAccentColor,appearance.globalAccentColor))
end
local function undo()
    click(dialog.undoBtn)
    assert(dialog.preview and dialog.preview.undo)
    click(dialog.undoBtn)
    assert(not DFUI_CUR_PROFILE.__importBackup)
    check(false)
    assert(DFUI.gui.Workspace.SameSnapshot(prior,DFUI.tempDB[module]))
end
local a=DFUI.tempDB.Assist
a.enabled,a.masterOn,a.autoSell,a.autoRepair,a.autoRelease=true,true,false,false,false
local scale=DFUI.tempDB.Player.frameScale==1.05 and 1.1 or 1.05
local source={Assist={autoSell=true,autoRepair=true,autoRelease=true},Player={frameScale=scale,playerDarkMode=.4},[module]=appearance}
local p=preview(source)
assert(p.visual and not p.replace and not p.data.Assist.autoRelease)
assert(table.getn(p.actions)==3 and dialog.actions:IsShown())
for _,k in ipairs({"autoSell","autoRelease","autoRepair"}) do
    assert(string.find(dialog.actions:GetText(),DFUI.Assist.L[k],1,true))
end
click(dialog.importBtn)
assert(reload==1 and DFUI.tempDB.Player.frameScale==scale)
checkLook()
check(false)
undo()
assert(reload==2 and DFUI.tempDB.Player.frameScale~=scale)
p=preview({Assist=source.Assist})
assert(p.noVisual)
click(dialog.importBtn)
assert(reload==2 and not DFUI_CUR_PROFILE.__importBackup)
click(dialog.modeBtn)
assert(not dialog.preview and not dialog.actions:IsShown())
p=preview(source)
assert(not p.visual and not p.replace and p.data.Assist.autoRelease and table.getn(p.actions)==3)
check(false)
click(dialog.importBtn)
assert(reload==3)
checkLook()
check(true)
undo()
assert(reload==4)
click(dialog.modeBtn)
p=preview(source)
assert(p.replace and not p.visual and p.data.Assist.autoRelease)
click(dialog.importBtn)
assert(reload==5)
checkLook()
check(true)
undo()
assert(reload==6)
click(dialog.modeBtn)
assert(dialog.visual)
click(dialog.modeBtn)
a=DFUI.tempDB.Assist
a.masterOn,a.autoSell=false,true
p=preview({Assist={masterOn=true}})
assert(table.getn(p.actions)==1 and p.actions[1]==DFUI.Assist.L.autoSell)
a.masterOn,a.autoSell=true,false
source.Assist.autoRoll=true
a.autoRoll=false
p=preview(source)
assert(table.getn(p.actions)>3)
click(dialog.importBtn)
assert(dialog.page==2 and reload==6)
DFUI.tempDB.Assist.autoSell=true
click(dialog.importBtn)
assert(dialog.page==1 and reload==6)
report("PASS visual-only default, no-op, full merge, replace, undo, master, roll pages and stale consent")
