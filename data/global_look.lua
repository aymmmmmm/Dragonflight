-- Keep each setting on its original page for search,
-- favourites, individual editing and the complete view.
DFUI.gui.GlobalLook={
    name="文字与缩放",
    groups={
        -- Only the original members vote on a missing profile baseline.
        {title="界面深色强度",kind="dark",key="globalDarkMode",legacyCount=11,ids={
            "Player.playerDarkMode","Target.targetDarkMode","Mini.miniDarkMode","Cast.castDarkMode",
            "Bars.barsDarkMode","Bags.bagDarkMode","Chat.chatDarkMode","Map.mapDarkMode",
            "Collector.collectDarkMode","Micro.microDarkMode","Xprep.xprepDarkMode",
            "PVPIcon.pvpDark","Ui.darkFrames",
        }},
        {title="框体染色",kind="tint",key="globalFrameTint",legacyCount=10,ids={
            "Player.playerColor","Target.targetColor","Mini.miniColor","Cast.castColor","Bars.barsColor",
            "Bags.bagColor","Chat.chatColor","Map.mapColor","Micro.microColor","Xprep.xprepColor",
            "Ui.darkTint",
        }},
        {title="强调色",kind="accent",key="globalAccentColor",ids={
            "Bars.highlightColor","Bars.hotkeyColour","Bars.macroColour","Chat.chatTimestampColor",
            "Chat.chatURLColor","ComboPoints.color","Mini.cutoutColor","Mini.pulseColor",
            "Player.cutoutColor","Player.pulseColor","Player.restingColor","Target.cutoutColor","Target.pulseColor",
        }},
        {title="界面字体",kind="font",source="GUI-Dragonflight.globalFont",ids={
            "Player.frameFont","Target.frameFont","Mini.frameFont","Cast.castFont","Bars.hotkeyFont",
            "Map.topPanelFont","Xprep.barFont",
        },links={
            -- Character draft fields are destinations, never global write targets.
            "full.appearance.cd.font","full.global.font_default","full.global.font_size","full.global.font_unit",
            "full.global.force_region","full.global.language","full.nameplates.name.fontstyle","full.nameplates.use_unitfonts",
        }},
    },
    sections={
        {name="文字与窗口",ids={"GUI-Dragonflight.guiFontScale","GUI-Dragonflight.smallerFrame"},
            fold="更多选项",more={"GUI-Dragonflight.sideView"}},
        {name="配色",ids={"Colors.statusTextMode","Colors.colorScheme"},
            fold="单独调整职业与能量颜色",more={
                "Colors.colorWarrior","Colors.colorMage","Colors.colorRogue","Colors.colorDruid","Colors.colorHunter",
                "Colors.colorShaman","Colors.colorPriest","Colors.colorWarlock","Colors.colorPaladin",
                "Colors.colorMana","Colors.colorRage","Colors.colorFocus","Colors.colorEnergy",
            }},
    },
    -- Same RGB triples and order as the single-setting CreateColour slider.
    palette={
        {1,0,0},{1,.6,.6},{.8,0,.2}, {1,1,1},{.9,.9,.9},{1,.95,.9},
        {0,0,1},{.6,.6,1},{0,.2,.8}, {1,1,0},{1,1,.6},{.8,.8,0},
        {1,0,1},{1,.6,1},{.7,0,.7}, {0,1,1},{.6,1,1},{0,.7,.7},
        {1,.5,0},{1,.75,.4},{.8,.3,0}, {.5,0,1},{.8,.6,1},{.4,0,.6},
        {0,.5,.5},{.4,.8,.8},{0,.4,.6}, {1,.82,0},{1,.9,.5},{.8,.65,0},
    },
}
