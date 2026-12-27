-- The wizard is built after the GUI factories and saved variables are ready.
-- An unavailable character name defers startup in core.lua. Never mark an
-- unknown or returning character as a new installation.
local gate=CreateFrame("Frame")
gate:RegisterEvent("PLAYER_LOGIN")
gate:RegisterEvent("PLAYER_REGEN_ENABLED")
local function showWelcome()
    local wizard=rawget(DFUI,"Presets")
    local char=DFUI.profileCharacter
    if not char or not wizard or not wizard.Open or not wizard.welcome
        or DFUI_CUR_PROFILE[char.."_firstRun"] or not DFUI.tempDB.Assist then return end
    if UnitAffectingCombat and UnitAffectingCombat("player") then return end
    wizard.welcome=nil
    wizard:Open("welcome",true)
end
gate:SetScript("OnEvent",function()
    if event=="PLAYER_LOGIN" then DFUI:RunLogin(showWelcome)
    else showWelcome() end
end)
