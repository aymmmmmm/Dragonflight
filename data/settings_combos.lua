-- Presentation only. Match an entire page-local SettingRows group by ID.
-- A split group can have a different control on each page.
local combos={}
DFUI.gui.SettingCombos=combos

local function multi(title,items,master)
    local spec={kind="multi",title=title,master=master,ids={},labels={},items={}}
    if master then table.insert(spec.ids,master) end
    for _,pair in ipairs(items) do
        local id=pair[1]
        table.insert(spec.ids,id)
        -- Unlabelled members belong to the expanded row only.
        if pair[2] then
            table.insert(spec.items,id)
            spec.labels[id]=pair[2]
        end
    end
    combos[spec.ids[1]]=spec
    return spec
end

-- Read prerequisites from the original settings, including mode overrides.
local function dependent(title,items)
    local spec=multi(title,items)
    spec.dependent=true
end

-- Columns follow ids, including false values. The menu uses labels as stable
-- option IDs, never translated captions or values to be saved.
local function mapped(title,ids,options,kind)
    local spec={kind=kind or "format",title=title,ids=ids,items={},values={}}
    for _,option in ipairs(options) do
        local values={}
        for i,id in ipairs(ids) do values[id]=option[i+1] end
        table.insert(spec.items,option[1])
        spec.values[option[1]]=values
    end
    combos[ids[1]]=spec
end

dependent("护盾吸收显示",{
    {"Shield.shieldShowBar","吸收段"},{"Shield.shieldShowText","护盾数字"},
    {"Shield.shieldTextFormat"},{"Shield.shieldTextShort","缩写数值"}})
multi("治疗预读显示在哪些头像",{
    {"HealPredict.showPlayer","玩家"},{"HealPredict.showTarget","目标"},
    {"HealPredict.showParty","小队"},{"HealPredict.showFocus","焦点"}})
multi("仇恨与战斗提示",{{"Raid.aggro","仇恨"},{"Raid.combat","战斗边框"}})
multi("减益与八向光环",{{"Raid.tracking","八向光环"},{"Raid.debuffs","减益"}})
dependent("小队使用团队框架",{
    {"Raid.partyMode","小队模式"},{"Raid.hideParty","隐藏原小队框"},{"Raid.pets","小队宠物"}})
mapped("资源条",{"Raid.compact","Raid.hidePower"},{
    {"显示",false,false},{"隐藏",false,true},{"紧凑模式",true,false}})
multi("显示内容",{
    {"Auras.buffBarShowBuffs","增益"},{"Auras.buffBarShowDebuffs","减益"},
    {"Auras.buffBarShowWeapons","武器附魔"},{"Auras.buffBarShowSpiral","减益转圈"}})

for _,unit in ipairs({"pet","party","player","target"}) do
    local prefix="Auras."..unit
    dependent("增益与减益",{
        {prefix.."Buffs","增益"},{prefix.."Debuffs","减益"},
        {prefix.."ShowBuffTimer","增益计时"},{prefix.."ShowDebuffTimer","减益计时"},
        {prefix.."ShowSpiral","减益转圈"}})
end

local numbers="生命值与资源值"
for _,unit in ipairs({"Pet","Tot"}) do
    mapped(numbers,{"Mini.no"..unit.."Percent","Mini.mini"..unit.."TextMaxShow"},{
        {"当前值",true,false},{"当前值 / 最大值",true,true},
        {"当前值 + 百分比",false,false},{"当前值 / 最大值 + 百分比",false,true}})
end
mapped(numbers,{"Mini.noPartyPercent","Mini.miniPartyTextMaxShow"},{
    {"百分比",false,true},{"当前值",true,false},{"当前值 / 最大值",true,true}})
for _,unit in ipairs({"Player","Target"}) do
    multi(numbers,{{unit..".textMaxShow","最大值"},{unit..".noPercent","隐藏百分比"}},unit..".textShow")
end
for _,unit in ipairs({"Mini","Target"}) do
    mapped("血条着色",{unit..".colorReaction",unit..".colorClass"},{
        {"绿色",false,false},{"敌友反应",true,false},{"职业颜色",false,true},{"职业优先，其次敌友",true,true}})
end

-- Missing columns neither constrain matching nor overwrite sliders when off.
mapped("战斗与休息特效",{"Player.combatGlow","Player.glowSpeed","Player.glowAlpha",
    "Player.restingGlow","Player.restingSpeed","Player.restingAlpha"},{
    {"关",false,nil,nil,false},
    {"柔和",true,.7,.5,true,.7,.5},
    {"明显",true,1,1,true,1,1}},"tier")

multi("施法条显示内容",{{"Cast.showTime","时间"},{"Cast.showSpell","法术名称"},{"Cast.showIcon","图标"}})
mapped("两侧装饰",{"Bars.showGryphoon","Bars.altGryphoon"},{
    {"隐藏",false,false},{"默认",true,false},{"备选材质",true,true}})
multi("宏图标与施法材料数量",{{"Bars.macroIcons","宏图标"},{"Bars.reagentCount","施法材料"}})
multi("按钮文字",{{"Bars.hotkeyShow","快捷键"},{"Bars.macroShow","宏名称"}})
multi("显示哪些动作条",{{"Bars.multiBarOneShow","左下"},{"Bars.multiBarTwoShow","右下"}})
multi("显示哪些动作条",{{"Bars.multiBarThreeShow","右侧 2"},{"Bars.multiBarFourShow","右侧 1"}})
dependent("声望条与文字",{
    {"Xprep.showRepText","声望文字"},{"Xprep.autoTrack","自动追踪阵营"},
    {"Xprep.hoverRep","悬停时"},{"Xprep.showRepOnGain","获得声望后 5 秒"}})
mapped("经验条与文字",{"Xprep.showXpBar","Xprep.showXpText","Xprep.hoverXP","Xprep.showXpOnGain"},{
    {"隐藏",false,true,true,true},{"仅经验条",true,false,true,true},
    {"始终显示文字",true,true,false,false},{"悬停时",true,true,true,false},
    {"获得经验后 5 秒",true,true,false,true},{"悬停或获得经验",true,true,true,true}})

multi("物品提示显示内容",{{"Items.vendorPrice","售价"},{"Items.itemDetails","物品详情"},
    {"Items.stockDetails","库存"},{"Items.professionDetails","专业用途"}})
mapped("背包按钮栏",{"Bags.showBags","Bags.hoverShow"},{
    {"隐藏",false,false},{"始终显示",true,false},{"悬停时",true,true}})
mapped("装备对比",{"ItemCompare.enableItemCompare","ItemCompare.alwaysCompare"},{
    {"关闭",false,false},{"按住 Shift",true,false},{"始终对比",true,true}})
multi("角色面板显示装等与品质",{{"Character.showItemRarity","品质边框"},{"Character.showItemLevel","装等"}})
multi("单位提示显示内容",{{"Tooltip.showTargetTarget","目标的目标"},
    {"Tooltip.showDistance","距离（UnitXP）"},{"Tooltip.unitDetails","单位详情"}})
mapped("未探索区域",{"WorldMap.markers","WorldMap.reveal"},{
    {"隐藏",false,false},{"显示",false,true},{"显示并标记",true,true}})
mapped("时钟",{"Map.mapTime","Map.timeFormat12h"},{
    {"隐藏",false,false},{"24 小时制",true,false},{"12 小时制",true,true}})
mapped("聊天按钮",{"Chat.showButtons","Chat.blizzardButtons"},{
    {"隐藏",false,false},{"默认",true,false},{"暴雪原版",true,true}})
multi("自动接受与交还任务",{{"Assist.autoQuestAccept","接受任务"},{"Assist.autoQuestTurnin","交还任务"}})
multi("战斗提示",{{"Assist.uiAttackBar","攻击计时"},{"Assist.uiQuickMark","快速标记"},
    {"Assist.uiCombatAlert","战斗状态"},{"Assist.uiMobInfo","怪物属性"}})
-- Assist owns this menu and its style refresh callback.
combos["Assist.targetArrowStyle"]={kind="pair",title="目标箭头",
    ids={"Assist.targetArrowStyle","Assist.uiTargetArrow"}}
multi("危险警报",{{"Assist.safeHealth","低生命值"},{"Assist.safeBreath","呼吸"},
    {"Assist.safeElite","精英"},{"Assist.safeZone","区域危险"}})
mapped("低血量红框",{"Ui.lowHpWarn","Ui.lowHpThreshold"},{
    {"关",false},{"血量 ≤ 35%",true,35},{"血量 ≤ 50%",true,50},{"血量 ≤ 70%",true,70}},"tier")
multi("隐藏错误提示",{{"Errors.hideErrors","DFUI"},{"Ui.hideErrorMessage","游戏错误"}})
