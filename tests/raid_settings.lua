-- Run with tests/ui_settings.lua's real widget constructors, e.g.
-- lua50.exe tests/raid_settings.lua zhCN 1.5 Dragonflight.toc
local log=print
DFUI_TEST_TOC=arg[3] or "Dragonflight.toc"
local file=assert(io.open("tests/ui_settings.lua"))
local source=file:read("*a")
file:close()
local stop=assert(string.find(source,"local function auditSettings()",1,true))
local controls=assert(loadstring(string.sub(source,1,stop-1).."return controls"))()
local card=DFUI.gui.Settings.raidCard
local db=DFUI.tempDB.Raid
assert(controls["Raid.clickOnDown"] and not db.clickOnDown)
assert(db.dragon and controls["Raid.dragon"] and controls["Raid.debuffs"] and controls["Raid.greenHealth"])
assert(DFUI.tempDB["GUI-Dragonflight"].guiFontScale==tonumber(arg[2]))
local combos=0
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({.8,1}) do
        function UIParent:GetEffectiveScale() return scale end
        function UIParent:GetWidth() return size[1]/scale end
        function UIParent:GetHeight() return size[2]/scale end
        local old=GetCVar
        GetCVar=function(key)
            if key=="gxResolution" then return size[1].."x"..size[2] end
            if key=="useUiScale" then return "1" end
            if key=="uiScale" then return tostring(scale) end
            return old(key)
        end
        for _,side in ipairs({true,false}) do
            card:Columns(side)
            local edge=0
            for _,btn in ipairs({card.dragon,card.classic,card.compact,card.healer}) do
                assert(btn.x>=edge and btn.w>=84 and btn.x+btn.w<=card.width)
                edge=btn.x+btn.w
            end
            assert(card.width*scale<=size[1] and card.quick.width:GetWidth()==card.width-148)
            combos=combos+1
        end
        log("GRID",size[1],size[2],arg[1],arg[2],scale,UIParent:GetEffectiveScale(),DFUI_TEST_TOC)
        GetCVar=old
    end
end
log("PASS: raid preset rows",arg[1],arg[2],DFUI_TEST_TOC,combos)
