-- Exercise first open and reopen after a partial client UI reload.
DFUI_TEST_V2_FIXTURE=true
function DFUI_TEST_V2_LOAD()
    local G=DFUI.gui
    if arg[3]=="module" then G.Extensions=nil
    elseif arg[3]=="catalog" then G.ExtensionOptions,G.ExtensionCommon=nil,nil
    elseif arg[3]=="both" then G.Extensions,G.ExtensionOptions,G.ExtensionCommon=nil,nil,nil end
    DFUI_PlatesCharacter={config={}}
end
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
assert(W.v2 and not W.extensions and not W.objectButtons.Nampower and not W.objectButtons.UnitXP)
assert(W.current.name=="概览")
for visit=1,2 do
    base.mainFrame:Hide()
    base:OpenConfig()
    assert(base.mainFrame:IsShown())
    fire(W.objectButtons["诊断"],"OnClick")
    assert(W.current.name=="诊断" and string.find(W.visible[1].text:GetText(),GetLocale()=="zhCN" and "重新启动" or "restart",1,true))
    fire(W.objectButtons.SuperWoW,"OnClick")
    assert(W.current.name=="SuperWoW" and W.rows["SuperWoW.castTracking"]:IsShown())
    W:Open("概览")
    assert(W:DirectoryIndex().total>0)
end
print("PASS missing extension files, first open and reopen",arg[3])
