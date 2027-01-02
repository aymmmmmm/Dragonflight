-- Optional Lua 5.0 integration run in an isolated addon copy only.
-- Place the original NampowerConfig.lua, UnitXP_SP3_Addon.lua and
-- UnitXP_SP3_Addon.xml together in the fixture directory. No account files.
-- lua50 tests/ui_extension_companions.lua zhCN 1 all main ../fixture
local fixture=assert(arg[5],"Expected a companion fixture directory").."/"
function DFUI_TEST_COMPANIONS(np,xp,db)
    local function noop() end
    DEFAULT_CHAT_FRAME={AddMessage=noop}
    dofile(fixture.."NampowerConfig.lua")
    np.NP_SpellQueueWindowMs="0"
    np.NP_EnableAuraCastEvents="0"
    NampowerConfig.PushAll()
    assert(np.NP_SpellQueueWindowMs=="600" and np.NP_EnableAuraCastEvents=="1")
    print("PASS NampowerConfig replay")
    UNITXPSP3_LOCALE=setmetatable({},{__index=function(_,key) return key end})
    LibStub=function() return {Register=noop,NewDataObject=noop} end
    dofile(fixture.."UnitXP_SP3_Addon.lua")
    local fh=assert(io.open(fixture.."UnitXP_SP3_Addon.xml"))
    local text=fh:read("*a")
    fh:close()
    for name in string.gfind(text,'name="(xpsp3[%w_]+)"') do
        setglobal(name,{SetNumber=noop,SetText=noop,Show=noop,Hide=noop,SetChecked=noop,RegisterEvent=noop,UnregisterEvent=noop})
    end
    local driver=UnitXP
    function UnitXP(cmd,op,v)
        if cmd=="version" then return 1700000000 end
        if cmd=="target" then return 2.2 end
        return driver(cmd,op,v)
    end
    date=os.date
    db.notify_flashTaskbarIcon={}
    db.notify_playSystemDefaultSound={}
    UnitXP_SP3_Addon=db
    xp.combatTextSP3=false xp.combatTextSP3_fontSize=40 xp.perfectScreenshot=false
    arg1="UnitXP_SP3_Addon"
    UnitXP_SP3_OnEvent("ADDON_LOADED")
    UnitXP_SP3_OnEvent("PLAYER_LOGIN")
    assert(xp.combatTextSP3_fontSize==47 and xp.combatTextSP3 and xp.perfectScreenshot)
    print("PASS SP3 login replay",xp.combatTextSP3_fontSize)
    local W=DFUI.gui.Workspace
    local S=DFUI.gui.Settings
    W:Open("UnitXP","UnitXP.combatTextSP3_fontSize")
    assert(S:Write("UnitXP","combatTextSP3_fontSize",49))
    W:Open("Nampower","Nampower.NP_SpellQueueWindowMs")
    assert(S:Write("Nampower","NP_SpellQueueWindowMs",620))
    assert(db.combatTextSP3_fontSize==49 and NampowerConfigDB.NP_SpellQueueWindowMs==620)
    print("PASS both actual companion schemas")
end
dofile("tests/ui_extensions.lua")
