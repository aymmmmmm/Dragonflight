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
        {name="配色",ids={"Colors.colorScheme","Colors.statusTextMode"},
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

-- Optional profile metadata, deliberately separate from widget defaults.
-- Both the codec and the appearance-only import use this exact allowlist.
local look=DFUI.gui.GlobalLook
local module="GUI-Dragonflight"
look.members={}
look.metadata={globalLookOverrides="overrides"}
for _,group in ipairs(look.groups) do
    if group.key then look.metadata[group.key]=group.kind end
    for _,id in ipairs(group.ids) do
        local _,_,m,k=string.find(id,"^([^.]+)%.(.+)$")
        look.members[id]={m=m,k=k}
    end
end

local function component(v)
    return type(v)=="number" and v>=0 and v<=1
end
function look:ValidMetadata(key,v)
    local kind=self.metadata[key]
    if kind=="dark" then return component(v) end
    if not kind or type(v)~="table" then return false end
    if kind=="overrides" then
        for id,flag in pairs(v) do
            if not self.members[id] or flag~=true then return false end
        end
    else
        for i in pairs(v) do if i~=1 and i~=2 and i~=3 then return false end end
        for i=1,3 do if not component(v[i]) then return false end end
    end
    return true
end

-- A scope may include just a few members of one group. Take their markers
-- from the source and keep the destination's choices for unselected fields.
function look:MergeOverrides(target,source,selected)
    local old=target[module] and target[module].globalLookOverrides
    local incoming=source[module] and source[module].globalLookOverrides
    if not old and not incoming then return end
    local flags={}
    for id,r in pairs(self.members) do
        local data=old
        if selected[r.m] and selected[r.m][r.k]~=nil then data=incoming end
        if type(data)=="table" and data[id]==true then flags[id]=true end
    end
    if next(flags) then
        target[module]=target[module] or {}
        target[module].globalLookOverrides=flags
    elseif target[module] then
        target[module].globalLookOverrides=nil
    end
end
