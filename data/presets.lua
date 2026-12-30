-- Sparse layers. Only declared settings are accepted by the planner.
local K={}
DFUI.Presets=K
K.layouts={"classic","expedition","compact"}
K.roles={"tank","healer","melee","ranged","pvp"}
K.scenes={"level","dungeon","raid","arena"}
K.classes={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
K.scopes={"raid","plates","meter","combat","units","bars","bags","chat","layout","fonts","other"}
K.automatic={"autoSell","autoRepair","autoloot","autoAttack","autoDismount","autoStand","autoLearnReplace"}
K.names={
    classic={"经典旧世","Classic Era"},expedition={"巨龙时代","Dragonflight"},compact={"紧凑布局","Compact"},
    tank={"坦克","Tank"},healer={"治疗","Healer"},melee={"近战输出","Melee"},ranged={"远程输出","Ranged"},pvp={"PvP","PvP"},
    level={"练级","Leveling"},dungeon={"五人副本","Dungeon"},raid={"团队框架","Raid frames"},arena={"PvP 战场","Battleground"},
    WARRIOR={"战士","Warrior"},PALADIN={"圣骑士","Paladin"},HUNTER={"猎人","Hunter"},ROGUE={"盗贼","Rogue"},
    PRIEST={"牧师","Priest"},SHAMAN={"萨满","Shaman"},MAGE={"法师","Mage"},WARLOCK={"术士","Warlock"},DRUID={"德鲁伊","Druid"},
    plates={"姓名板","Nameplates"},meter={"统计窗口","Meters"},combat={"战斗提示","Combat"},units={"单位框体","Units"},
    bars={"动作条外观","Bar style"},bags={"背包","Bags"},chat={"聊天","Chat"},layout={"框体位置","Positions"},
    fonts={"字体与字号","Fonts"},other={"其他外观","Other visuals"},
    autoSell={"自动卖灰","Sell greys"},autoRepair={"自动修理","Repair gear"},autoloot={"自动拾取","Auto loot"},
    autoAttack={"战斗中自动攻击","Attack in combat"},autoDismount={"自动下马","Dismount"},autoStand={"自动起身","Stand up"},
    autoLearnReplace={"学习后更新技能栏等级","Upgrade spell ranks"},
}
function K.L(cn,en)
    return DFUI.UIStrings[cn] or DFUI.PresetLocale[cn] or en or cn
end
function K:Text(id)
    local pair=self.names[id]
    return pair and self.L(pair[1],pair[2]) or DFUI.UIStrings[id] or DFUI.PresetLocale[id] or id or "-"
end
function K:Scene(id)
    return id=="raid" and self.L("40 人团本") or self:Text(id)
end
K.recommended={WARRIOR="melee",PALADIN="melee",HUNTER="ranged",ROGUE="melee",
    PRIEST="healer",SHAMAN="healer",MAGE="ranged",WARLOCK="ranged",DRUID="healer"}
K.features={
    WARRIOR={"怒气、姿态、斩杀区间与仇恨","Rage, stance, execute range and threat"},
    PALADIN={"祝福、圣印、审判与驱散","Blessings, seals, judgement and dispels"},
    HUNTER={"宠物、弹药、自动射击与印记","Pet, ammo, auto shot and mark"},
    ROGUE={"能量、连击点、毒药与控制","Energy, combos, poisons and control"},
    PRIEST={"治疗预读、护盾、驱散与增益","Incoming heals, shields, dispels and buffs"},
    SHAMAN={"图腾增益、武器附魔与震击","Totem buffs, weapon imbues and shocks"},
    MAGE={"法力、增益、变形与法术反制","Mana, buffs, polymorph and counterspell"},
    WARLOCK={"持续伤害、灵魂碎片、宠物与诅咒","DoTs, soul shards, pet and curses"},
    DRUID={"形态、持续治疗、能量与连击点","Forms, HoTs, energy and combo points"},
}
K.groups={
    Raid="raid",Nameplates="plates",Meter="meter",HealPredict="combat",Shield="combat",Auras="combat",
    TargetCast="combat",Focus="combat",Cast="combat",Cooldowns="combat",Player="units",Target="units",Mini="units",
    Bars="bars",Orbs="bars",ComboPoints="bars",RangeIndicator="bars",Bags="bags",Items="bags",Chat="chat",
    _FramePos="layout",["GUI-Dragonflight"]="fonts",
}
K.common={}
for id in string.gfind([[Player.frameScale Player.classColor Player.healthSize Target.frameScale Target.colorClass
    Raid.width Raid.height Raid.dragon Raid.prediction Raid.dispel Raid.buffs Raid.compact
    Nameplates.classColor Nameplates.castbar TargetCast.showBar Cast.barWidth Cast.barHeight
    Bars.mainBarScale Bars.petbarScale Bars.shapeshiftScale Auras.playerDebuffs Shield.shieldShowBar
    Bags.inventoryMode Bags.inventoryScale Bags.mergeBank Items.bagSearch Chat.chatTimestamps Chat.chatColor
    Loot.autoloot Loot.autopickup_bop Assist.autoSell Assist.autoRepair Assist.autoAttack
    GUI-Dragonflight.guiFontScale GUI-Dragonflight.globalFont GUI-Dragonflight.smallerFrame]],"%S+") do
    K.common[id]=true
end
K.classLayer={
    WARRIOR={Bars={shapeshiftScale=1},Player={textShow=true},Raid={aggro=true},Plate={targetHighlight=true}},
    PALADIN={Raid={buffs=true,dispel=true},Auras={playerBuffs=true,targetDebuffs=true}},
    HUNTER={Bars={petbarScale=1},Auras={petBuffs=true,petDebuffs=true,targetDebuffs=true},Plate={targetHighlight=true}},
    ROGUE={Player={energyTick=true},ComboPoints={enabled=true},Plate={comboPoints=true},Auras={buffBarShowWeapons=true}},
    PRIEST={HealPredict={enabled=true,showPlayer=true,showTarget=true},Shield={enabled=true,shieldShowBar=true},Raid={dispel=true,buffs=true}},
    SHAMAN={Auras={buffBarShowWeapons=true,playerBuffs=true},Raid={dispel=true,buffs=true},Plate={totemIcons=true}},
    MAGE={Player={energyTick=true},Auras={playerBuffs=true},Plate={castSpellName=true,importantCasts=true},Raid={dispel=true,buffs=true}},
    WARLOCK={Bars={petbarScale=1},Auras={petDebuffs=true,targetDebuffs=true,targetShowDebuffTimer=true},Plate={debuffTimers=true,prioritizeDebuffs=true}},
    DRUID={Bars={shapeshiftScale=1},Player={energyTick=true},ComboPoints={enabled=true},Raid={dispel=true,buffs=true},Plate={comboPoints=true}},
}
K.roleLayer={
    tank={Raid={compact=true,aggro=true,prediction=true,combat=true},HealPredict={enabled=true},
        Plate={attackMarker=true,stateOnMe=true,combatBorder=true},mode="taken",threat=true},
    healer={Raid={compact=false,dragon=true,prediction=true,healDisplay="条和数字",dispel=true,buffs=true,aggro=true,
        width=58,height=48,rows=5,gap=2,lowMana=20,deficit=90,hidePower=false},
        HealPredict={enabled=true,showParty=true,showTarget=true,showFocus=true},Plate={castHeight=12,castSpellName=true},mode="healing"},
    melee={Raid={compact=true},Plate={targetHighlight=true,targetZoom=true,inactiveAlpha=.7},mode="damage",threat=true},
    ranged={Raid={compact=true},Plate={castHeight=12,castSpellName=true,importantCasts=true},mode="damage",threat=true},
    pvp={Raid={compact=false,dragon=true,dispel=true,debuffs=true,aggro=true},Plate={castHeight=12,enemyClassColor=true},threat=false},
}
K.roleScene={tank="sceneTank",healer="sceneHeal",melee="sceneDamage",ranged="sceneDamage",pvp="scenePvP"}
K.sceneLayer={
    level={Raid={partyMode=false},Auras={targetDebuffs=true},Plate={targetHighlight=true,showHP=true}},
    dungeon={Raid={partyMode=true,headers=true,aggro=true,rows=5},Plate={importantCasts=true,castTargetOnly=false}},
    raid={Raid={partyMode=false,headers=true,combineGroups=false,groupSortBy="姓名",rows=5,smartCenter=true},Plate={importantCasts=true}},
    arena={Raid={partyMode=true,dispel=true,dragon=true,debuffs=true},Auras={playerDebuffs=true},
        Plate={enemyClassColor=true,totemIcons=true,castTargetOnly=false},threat=false},
}
K.compact={
    Player={frameScale=.9},Target={frameScale=.9},Bars={mainBarScale=.9},Cast={barWidth=172,barHeight=14},
    Auras={buffBarSize=20,playerAuraSize=16},Raid={width=56,height=28,gap=1},Plate={width=76,healthHeight=4},
    _FramePos={PlayerFrame={point="LEFT",ox=200,oy=-105},TargetFrame={point="RIGHT",ox=-200,oy=-105},
        DFUIRaidFrame={point="TOPLEFT",ox=12,oy=-132},DFUICastbar={point="BOTTOM",ox=0,oy=185}},
}

-- Resolve preset and profile keys only at the presentation boundary.
-- Keep keys available in the hover detail for power users.
local modules={
    Player="玩家",Target="目标",Bags="背包",Chat="聊天",Raid="团队框架",Nameplates="姓名板",Plate="姓名板",
    TargetCast="目标施法条",HealPredict="治疗预读",Shield="护盾",Auras="光环",Bars="动作条",Cast="施法条",
    Items="物品",ComboPoints="连击点",Meter="统计窗口",Plan="预设",Owner="接管",_FramePos="框体位置",
    ["GUI-Dragonflight"]="字体与字号",Assist="辅助功能",Loot="拾取",Focus="焦点",Cooldowns="冷却",
    Collector="按钮收纳",Map="小地图",Micro="微型菜单",Mini="队伍",Orbs="资源球",Tooltip="提示框",Ui="界面",WorldMap="世界地图",
}
local fields={enabled="启用",width="宽度",height="高度",role="职责",scene="场景",class="职业",classHints="职业提示",
    layout="布局",mode="模式",visibility="显示",prediction="治疗预读",dispel="驱散",buffs="增益",debuffs="减益",
    compact="紧凑布局",aggro="仇恨",partyMode="小队模式",showBar="显示",scale="缩放",frameScale="缩放",
    assistMigrated="升级记录",toggleBags="附加背包",barsDarkMode="深色",macroIcons={"宏","图标"},pagingShow="翻页",
    mainBarBG={"主动作条","背景"},reagentCount="施法材料",barHeight="高度",barWidth="宽度",castColor="颜色",
    chatURLColor="网址颜色",playerColors="职业颜色",richLinks="增强链接",shortcuts="快捷入口",buttonOrder="按钮顺序",
    minDuration="最短持续时间",sellJunkButton="卖灰按钮",vendorPrice="出售价格",mapSquare="方形地图",
    alpha="不透明度",background={"背景","不透明度"},bar="条形高度",colors="职业颜色",font="字号",gap="间距",hudScale="缩放",
    icons="图标",lock="锁定",mini="精简模式",numbers="数字",overall="战斗总计",pass="点击穿透",style="样式",
    titleFont="标题字体",titleSize="标题字号",x="X",y="Y",microColor="颜色",microScale="缩放",microSpacing="间距",
    smallFPS="精简帧率",colorClass="职业颜色",classColor="职业颜色",partyFrameScale="缩放",glowAlpha={"战斗脉冲","不透明度"},
    noPercent="隐藏百分比",pulseColor={"战斗脉冲","颜色"},restingColor="休息颜色",combat="战斗",deficit="缺血阈值",
    feedback="战斗反馈",lowMana="低法力",powerSize="能量条大小",rows="行数",smartCenter="自动居中",
    shieldAlpha="不透明度",shieldGlow="发光",shieldTextColor="文字颜色",shieldTextShort="缩写数值",
    toolTipX="X",toolTipY="Y",unitDetails="单位详情",turtleAdjustments="Turtle WoW",windowed="窗口模式",
    healDisplay="治疗显示",hidePower="隐藏资源",headers="分组标题",combineGroups="合并小队",groupSortBy="排序",
    textShow="显示数值",energyTick="能量回复",shieldShowBar="显示",renderMode="渲染模式",
    showParty="队伍",showTarget="目标",showPlayer="玩家",showFocus="焦点",clique="Clique",linkPfQuest="pfQuest",
    shiftloot={"Shift","拾取"},autoLearnReplace="学习后更新技能栏等级",
}
local frames={BuffButton0="增益",DFUIAssistAttackBar="战斗中自动攻击",DFUICastbar="施法条",DFUIFocusFrame="焦点",
    DFUIRaidFrame="团队框架",DFUIRollAnchor="投骰",DFUI_BuffBar_Buffs="增益栏",DFUI_MainBar="主动作条",DFUI_PetBar="宠物条",
    DFUI_RepBar="声望",DFUI_ShapeshiftBar="姿态条",DFUI_TrackBtn="追踪",DFUI_XPBar="经验",PartyMemberFrame1="队伍",
    PlayerFrame="玩家",TargetFrame="目标",TargetofTargetFrame="目标的目标",MultiBarBottomLeft={"动作条","1"},MultiBarBottomRight={"动作条","2"}}
local function compound(groups,parts)
    for prefix,group in pairs(groups) do
        for suffix,part in pairs(parts) do fields[prefix..suffix]={group,part} end
    end
end
compound({party="队伍",player="玩家",target="目标",pet="宠物"},
    {AuraSize="大小",AuraSpacing="间距",AuraX="X",AuraY="Y",AurasPerRow="每行数量",ShowSpiral="冷却动画",
     Buffs="增益",Debuffs="减益",ShowDebuffTimer="计时"})
compound({buffBar="增益栏"},{FrameSpacing="分区间距",PerRow="每行数量",ShowSpiral="冷却动画",Size="大小",
    Spacing="间距",TimerInside="图标计时",ShowWeapons="武器"})
compound({gryphoon="装饰",hotkey="快捷键",macro="宏",mainBar="主动作条",petbar="宠物条",shapeshift="姿态条"},
    {Scale="缩放",X="X",Y="Y",Colour="颜色",Alpha="不透明度"})
for i,id in ipairs({"One","Two","Three","Four"}) do
    fields["multiBar"..id.."Show"]={"动作条",i,"显示"}
    fields["multiBar"..id.."Alpha"]={"动作条",i,"不透明度"}
end
function K:ModuleLabel(m)
    if string.find(m,"^Meter%d$") then return self.L("统计窗口").." "..string.sub(m,-1) end
    return modules[m] and self.L(modules[m]) or m
end
function K:FieldLabel(m,k)
    local spec=m=="_FramePos" and frames[k] or fields[k]
    if not spec then return self:Text(k) end
    if type(spec)=="string" then return self.L(spec) end
    local parts={}
    for _,key in ipairs(spec) do table.insert(parts,self.L(key)) end
    return table.concat(parts," ")
end
