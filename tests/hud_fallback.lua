-- Run in a fresh process per case: lua50 tests/hud_fallback.lua zhCN [file|all] [fix]
local key=arg[2] or "all"
if arg[3]=="fix" then DFUI_TEST_TOC="Dragonflight-Fix.toc" end
arg[2],arg[3]=nil,nil
DFUI_TEST_MISSING_HUD={}
for _,name in ipairs({"PlayerPortrait.tga","PlayerInset.tga","TargetPortrait.tga","TargetInset.tga","TargetPower.tga",
    "ToTPortrait.tga","ToTInset.tga","health-tint.tga","power-tint.tga","MinimapRound.tga","tracking.tga",
    "UI-HUD-UnitFrame-Target-PortraitOn-Type.tga"}) do
    if key=="all" or name==key then DFUI_TEST_MISSING_HUD[name]=true end
end
assert(next(DFUI_TEST_MISSING_HUD))
dofile("tests/ui_layout.lua")
print("PASS: missing HUD textures",key)
