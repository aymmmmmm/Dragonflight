-- Dragonflight / C60 atlas members used by the XP HUD and its hover panel.
-- 1.12: power-of-two TGA pages, 1px gutters. Path, left, right, top, bottom.
local base = DFUI:GetInfoOrCons("tex").."xprep\\"
local hud, detail = base.."xp-hud.tga", base.."xp-detail.tga"
DFUI.XPArt = {
    flareStepX=116/1024, flareStepY=22/256,
    -- Dragonflight 10.1.0.50000, UIExperienceBar.blp (4613345), native 1x.
    [17112] = {hud, 1/1024, 564/1024, 1/256, 10/256}, -- ui-hud-experiencebar-background
    [17145] = {hud, 1/1024, 564/1024, 12/256, 21/256}, -- ui-hud-experiencebar-fill-experience
    [17148] = {hud, 1/1024, 564/1024, 23/256, 32/256}, -- ui-hud-experiencebar-fill-rested
    [17149] = {hud, 1/1024, 564/1024, 34/256, 43/256}, -- ui-hud-experiencebar-fill-reputation-faction-green
    [17117] = {hud, 1/1024, 572/1024, 45/256, 62/256}, -- ui-hud-experiencebar-frame
    -- Gain flares 5014232 / 5014178, frame zero. 4x7 cells, 1px gutters.
    [20884] = {hud, 1/1024, 115/1024, 73/256, 93/256}, -- UI-HUD-ExperienceBar-Flare-XP-2x-Flipbook
    [20879] = {hud, 465/1024, 579/1024, 73/256, 93/256}, -- UI-HUD-ExperienceBar-Flare-Rested-2x-Flipbook
    -- C60 clock and nameplate skull.
    [37849] = {hud, 575/1024, 634/1024, 1/256, 65/256}, -- clock-up-c60
    [39469] = {hud, 636/1024, 688/1024, 1/256, 53/256}, -- ui-hud-nameplates-levelindicator-skull-c60-2x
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

-- Some 1.12 clients reject a 1024-wide texture. Select one page per bar,
-- before creating the fills, caption icons or gain animation.
local small=base.."xp-hud-512.tga"
local compact={
    flareStepX=116/512, flareStepY=22/512,
    [17112]={small,1/512,504/512,1/512,10/512},
    [17145]={small,1/512,504/512,12/512,21/512},
    [17148]={small,1/512,504/512,23/512,32/512},
    [17149]={small,1/512,504/512,34/512,43/512},
    [17117]={small,1/512,511/512,45/512,62/512},
    [20884]={small,1/512,115/512,73/512,93/512},
    [20879]={small,1/512,115/512,227/512,247/512},
    [37849]={small,1/512,60/512,381/512,445/512},
    [39469]={small,62/512,114/512,381/512,433/512},
}
function DFUI.LoadXPHud(background)
    if DFUI.TrySetTexture(background,hud) then return DFUI.XPArt end
    background:SetTexture(small)
    return compact
end
