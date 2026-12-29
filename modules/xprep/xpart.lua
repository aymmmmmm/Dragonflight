-- Dragonflight / C60 atlas members used by the XP HUD and its hover panel.
-- 1.12: power-of-two TGA pages, 1px gutters. Path, left, right, top, bottom.
local base = DFUI:GetInfoOrCons("tex").."xprep\\"
local hud, detail = base.."xp-hud.tga", base.."xp-detail.tga"
DFUI.XPArt = {
    [39223] = {hud, 1/512, 511/512, 1/256, 27/256}, -- ui-hud-experiencebar-background-c60-2x
    [39226] = {hud, 1/512, 511/512, 29/256, 55/256}, -- ui-hud-experiencebar-fill-experience-c60-2x
    [39235] = {hud, 1/512, 511/512, 57/256, 83/256}, -- ui-hud-experiencebar-fill-rested-c60-2x
    [39231] = {hud, 1/512, 511/512, 85/256, 111/256}, -- ui-hud-experiencebar-fill-reputation-faction-green-c60-2x
    [39228] = {hud, 1/512, 511/512, 113/256, 139/256}, -- ui-hud-experiencebar-fill-prediction-c60-2x
    [39236] = {hud, 1/512, 511/512, 141/256, 167/256}, -- ui-hud-experiencebar-frame-c60-2x
    [39631] = {hud, 1/512, 511/512, 169/256, 188/256}, -- bank-divider-c60-2x
    [37849] = {hud, 1/512, 60/512, 190/256, 254/256}, -- clock-up-c60
    [39469] = {hud, 62/512, 114/512, 190/256, 242/256}, -- ui-hud-nameplates-levelindicator-skull-c60-2x
    [39224] = {hud, 116/512, 124/512, 190/256, 204/256}, -- ui-hud-experiencebar-divider-c60-2x
    [39238] = {hud, 126/512, 150/512, 190/256, 218/256}, -- ui-hud-experiencebar-frame-pip-mouseover-c60-2x
    [23534] = {detail, 1/512, 269/512, 1/512, 189/512}, -- dragonflight-landingpage-background
    [16934] = {detail, 271/512, 459/512, 1/512, 189/512}, -- ui-frame-dragonflight-backgroundtile
    [27210] = {detail, 1/512, 313/512, 191/512, 364/512}, -- chromietime-portrait-small-dragonflight
    [18095] = {detail, 315/512, 415/512, 191/512, 291/512}, -- dragonflight-landingbutton-up
    [10557] = {detail, 417/512, 463/512, 191/512, 252/512}, -- newplayertutorial-icon-mouse-leftbutton
    [10362] = {detail, 465/512, 511/512, 191/512, 252/512}, -- newplayertutorial-icon-mouse-rightbutton
    [25059] = {detail, 315/512, 379/512, 293/512, 357/512}, -- quest-in-progress-icon-yellow-2x
    [28075] = {detail, 381/512, 429/512, 293/512, 341/512}, -- crosshair_questturnin_48
    [16797] = {detail, 1/512, 468/512, 366/512, 437/512}, -- dragonflight-score-topper
    [16796] = {detail, 1/512, 468/512, 439/512, 510/512}, -- dragonflight-score-footer
}
