# DFUI 配置重构 · 逐键归属

候选工作区的导航见[设置目录](../data/settings_groups.lua)和[使用说明](settings-guide.md)。[设计方案](settings-redesign.md)保留改造前 649 项的测量基线。

2026-12-13，用 Lua 5.0.3 执行设置测试的界面初始化，取可选模块全开和模拟 SuperWoW 环境下的搜索索引。按“分区 → 对象 → 组”给每个键分配一个主编辑位置。名称按对象简写，搜索保留原标签和键。组是同页锚点，不对应独立窗口。对象只有一组时省去组选择。键按字母排序便于查重，界面按任务频率排序。

纳入战斗统计开关、小地图追踪范围、拾取动画和冷却末秒小数后共 656 个唯一键，34 个含键对象，109 组。每组最多 13 项。概览、档案命令、迁移、诊断工具和信息页不靠索引计数，单列在方案中。查看模块的就地开关时引用同一条模块记录。

## 单位与团队 · 189 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 共用配色 | 职业颜色 | 9 | `Colors.colorDruid`、`Colors.colorHunter`、`Colors.colorMage`、`Colors.colorPaladin`、`Colors.colorPriest`、`Colors.colorRogue`、`Colors.colorShaman`、`Colors.colorWarlock`、`Colors.colorWarrior` |
| 共用配色 | 能量颜色 | 4 | `Colors.colorEnergy`、`Colors.colorFocus`、`Colors.colorMana`、`Colors.colorRage` |
| 共用配色 | 配色与文字 | 4 | `Colors.colorScheme`、`Colors.statusTextMode`、`Colors.unitNameClass`、`PVPIcon.pvpDark` |
| 团队 | 布局与小队 | 8 | `Raid.compact`、`Raid.headers`、`Raid.height`、`Raid.hideParty`、`Raid.partyMode`、`Raid.rows`、`Raid.scale`、`Raid.width` |
| 团队 | 指示器 | 5 | `Raid.aggro`、`Raid.buffs`、`Raid.dispel`、`Raid.feedback`、`Raid.prediction` |
| 宠物 | 光环排列 | 6 | `Auras.petAuraSize`、`Auras.petAuraSpacing`、`Auras.petAuraX`、`Auras.petAuraY`、`Auras.petAurasPerRow`、`Auras.petGrowRight` |
| 宠物 | 光环显隐与计时 | 7 | `Auras.petBuffs`、`Auras.petDebuffs`、`Auras.petShowBuffTimer`、`Auras.petShowDebuffTimer`、`Auras.petShowSpiral`、`Auras.petTimerFontSize`、`Auras.petTimerStyle` |
| 宠物 | 文字 | 2 | `Mini.miniPetTextMaxShow`、`Mini.noPetPercent` |
| 小框架共用 | 外观与文字 | 7 | `Mini.frameFont`、`Mini.miniColor`、`Mini.miniDarkMode`、`Mini.miniTextShow`、`Mini.partyFrameScale`、`Mini.petFrameScale`、`Mini.totFrameScale` |
| 小框架共用 | 生命值条 | 6 | `Mini.colorClass`、`Mini.colorReaction`、`Mini.cutoutColor`、`Mini.enableCutout`、`Mini.enablePulse`、`Mini.pulseColor` |
| 护盾 | 数值与行为 | 6 | `Shield.shieldAutoCalibrate`、`Shield.shieldDebug`、`Shield.shieldSuppressCutout`、`Shield.shieldTalentFix`、`Shield.shieldTrackWards`、`Shield.shieldUncertainMark` |
| 护盾 | 文字 | 4 | `Shield.shieldShowText`、`Shield.shieldTextColor`、`Shield.shieldTextFormat`、`Shield.shieldTextShort` |
| 护盾 | 显示 | 7 | `Shield.shieldAlpha`、`Shield.shieldGlow`、`Shield.shieldGlowOffset`、`Shield.shieldGlowWidth`、`Shield.shieldOverlay`、`Shield.shieldShowBar`、`Shield.shieldTint` |
| 治疗预读 | 范围与外观 | 7 | `HealPredict.predictAlpha`、`HealPredict.predictColor`、`HealPredict.predictOverheal`、`HealPredict.showFocus`、`HealPredict.showParty`、`HealPredict.showPlayer`、`HealPredict.showTarget` |
| 焦点 | 外观 | 3 | `Focus.focusDebuffSize`、`Focus.focusFrameScale`、`Focus.focusShowDebuffs` |
| 独立增益栏 | 光环排列 | 6 | `Auras.buffBarFrameSpacing`、`Auras.buffBarMode`、`Auras.buffBarPerRow`、`Auras.buffBarSize`、`Auras.buffBarSortOrder`、`Auras.buffBarSpacing` |
| 独立增益栏 | 光环显隐与计时 | 7 | `Auras.buffBarShowBuffs`、`Auras.buffBarShowDebuffs`、`Auras.buffBarShowSpiral`、`Auras.buffBarShowWeapons`、`Auras.buffBarTimerFontSize`、`Auras.buffBarTimerInside`、`Auras.buffBarTimerStyle` |
| 玩家 | 休息效果 | 4 | `Player.restingAlpha`、`Player.restingColor`、`Player.restingGlow`、`Player.restingSpeed` |
| 玩家 | 光环排列 | 6 | `Auras.playerAuraSize`、`Auras.playerAuraSpacing`、`Auras.playerAuraX`、`Auras.playerAuraY`、`Auras.playerAurasPerRow`、`Auras.playerGrowRight` |
| 玩家 | 光环显隐与计时 | 7 | `Auras.playerBuffs`、`Auras.playerDebuffs`、`Auras.playerShowBuffTimer`、`Auras.playerShowDebuffTimer`、`Auras.playerShowSpiral`、`Auras.playerTimerFontSize`、`Auras.playerTimerStyle` |
| 玩家 | 外观 | 6 | `Player.classPortrait`、`Player.eliteBorder`、`Player.frameHide`、`Player.frameScale`、`Player.playerColor`、`Player.playerDarkMode` |
| 玩家 | 战斗效果 | 3 | `Player.combatGlow`、`Player.glowAlpha`、`Player.glowSpeed` |
| 玩家 | 文字 | 10 | `Player.frameFont`、`Player.healthSize`、`Player.levelSize`、`Player.manaSize`、`Player.nameSize`、`Player.noPercent`、`Player.textColoringHealth`、`Player.textColoringResource`、`Player.textMaxShow`、`Player.textShow` |
| 玩家 | 生命值条 | 6 | `Player.classColor`、`Player.cutoutColor`、`Player.enableCutout`、`Player.enablePulse`、`Player.energyTick`、`Player.pulseColor` |
| 目标 | 光环排列 | 6 | `Auras.targetAuraSize`、`Auras.targetAuraSpacing`、`Auras.targetAuraX`、`Auras.targetAuraY`、`Auras.targetAurasPerRow`、`Auras.targetGrowRight` |
| 目标 | 光环显隐与计时 | 7 | `Auras.targetBuffs`、`Auras.targetDebuffs`、`Auras.targetShowBuffTimer`、`Auras.targetShowDebuffTimer`、`Auras.targetShowSpiral`、`Auras.targetTimerFontSize`、`Auras.targetTimerStyle` |
| 目标 | 外观 | 3 | `Target.frameScale`、`Target.targetColor`、`Target.targetDarkMode` |
| 目标 | 文字 | 10 | `Target.frameFont`、`Target.healthSize`、`Target.levelSize`、`Target.manaSize`、`Target.nameSize`、`Target.noPercent`、`Target.textColoringHealth`、`Target.textColoringResource`、`Target.textMaxShow`、`Target.textShow` |
| 目标 | 生命值条 | 6 | `Target.colorClass`、`Target.colorReaction`、`Target.cutoutColor`、`Target.enableCutout`、`Target.enablePulse`、`Target.pulseColor` |
| 目标的目标 | 文字 | 2 | `Mini.miniTotTextMaxShow`、`Mini.noTotPercent` |
| 队伍 | 光环排列 | 6 | `Auras.partyAuraSize`、`Auras.partyAuraSpacing`、`Auras.partyAuraX`、`Auras.partyAuraY`、`Auras.partyAurasPerRow`、`Auras.partyGrowRight` |
| 队伍 | 光环显隐与计时 | 7 | `Auras.partyBuffs`、`Auras.partyDebuffs`、`Auras.partyShowBuffTimer`、`Auras.partyShowDebuffTimer`、`Auras.partyShowSpiral`、`Auras.partyTimerFontSize`、`Auras.partyTimerStyle` |
| 队伍 | 文字 | 2 | `Mini.miniPartyTextMaxShow`、`Mini.noPartyPercent` |

## 施法与姓名板 · 130 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 姓名板 | 模式与通用设置 | 5 | `Nameplates.castbar`、`Nameplates.classColor`、`Nameplates.matchScale`、`Nameplates.renderMode`、`Ui.showPlates` |
| 完整姓名板 | 交互 | 6 | `full.dfui.rightAttack`、`full.nameplates.clickthreshold`、`full.nameplates.clickthrough`、`full.nameplates.overlap`、`full.nameplates.rightclick`、`full.nameplates.vertical_offset` |
| 完整姓名板 | 倒计时外观 | 10 | `full.appearance.cd.daycolor`、`full.appearance.cd.debuffs`、`full.appearance.cd.dynamicsize`、`full.appearance.cd.font`、`full.appearance.cd.font_size`、`full.appearance.cd.hourcolor`、`full.appearance.cd.lowcolor`、`full.appearance.cd.milliseconds`、`full.appearance.cd.minutecolor`、`full.appearance.cd.normalcolor` |
| 完整姓名板 | 共享冷却 | 7 | `full.appearance.cd.blizzard`、`full.appearance.cd.font_size_blizz`、`full.appearance.cd.font_size_foreign`、`full.appearance.cd.foreign`、`full.appearance.cd.hideanim`、`full.appearance.cd.threshold`、`full.dfui.useSharedTimers` |
| 完整姓名板 | 减益与名单 | 10 | `full.nameplates.debuffoffset`、`full.nameplates.debuffs.blacklist`、`full.nameplates.debuffs.filter`、`full.nameplates.debuffs.position`、`full.nameplates.debuffs.showstacks`、`full.nameplates.debuffs.whitelist`、`full.nameplates.debuffsize`、`full.nameplates.guessdebuffs`、`full.nameplates.selfdebuff`、`full.nameplates.showdebuffs` |
| 完整姓名板 | 团队标记与图腾 | 5 | `full.nameplates.raidiconoffx`、`full.nameplates.raidiconoffy`、`full.nameplates.raidiconpos`、`full.nameplates.raidiconsize`、`full.nameplates.totemicons` |
| 完整姓名板 | 姓名与字体 | 7 | `full.global.font_unit`、`full.global.font_unit_size`、`full.nameplates.friendclassnamec`、`full.nameplates.name.fontstyle`、`full.nameplates.showguildname`、`full.nameplates.use_unitfonts`、`full.unitframes.abbrevname` |
| 完整姓名板 | 总览与显隐 | 8 | `full.global.font_default`、`full.global.font_size`、`full.global.force_region`、`full.global.language`、`full.gui.reloadmarker`、`full.gui.showdisabled`、`full.nameplates.showfriendly`、`full.nameplates.showhostile` |
| 完整姓名板 | 战斗颜色 | 10 | `full.nameplates.barcombatstate`、`full.nameplates.ccombatcasting`、`full.nameplates.ccombatnothreat`、`full.nameplates.ccombatstun`、`full.nameplates.ccombatthreat`、`full.nameplates.combatcasting`、`full.nameplates.combatnothreat`、`full.nameplates.combatstun`、`full.nameplates.combatthreat`、`full.nameplates.outcombatstate` |
| 完整姓名板 | 板上施法 | 4 | `full.nameplates.heightcast`、`full.nameplates.showcastbar`、`full.nameplates.spellname`、`full.nameplates.targetcastbar` |
| 完整姓名板 | 生命文字与估算 | 9 | `full.global.libhealth`、`full.global.libhealth_dmg`、`full.global.libhealth_hit`、`full.nameplates.cpdisplay`、`full.nameplates.hptextformat`、`full.nameplates.hptextpos`、`full.nameplates.namefightcolor`、`full.nameplates.showhp`、`full.unitframes.abbrevnum` |
| 完整姓名板 | 目标强调 | 7 | `full.nameplates.glowcolor`、`full.nameplates.highlightcolor`、`full.nameplates.notargalpha`、`full.nameplates.targetglow`、`full.nameplates.targethighlight`、`full.nameplates.targetzoom`、`full.nameplates.targetzoomval` |
| 完整姓名板 | 血条外观 | 7 | `full.nameplates.enemyclassc`、`full.nameplates.friendclassc`、`full.nameplates.health.offset`、`full.nameplates.healthtexture`、`full.nameplates.heighthealth`、`full.nameplates.verticalhealth`、`full.nameplates.width` |
| 完整姓名板 | 边框与轮廓 | 10 | `full.appearance.border.background`、`full.appearance.border.color`、`full.appearance.border.force_blizz`、`full.appearance.border.hidpi`、`full.appearance.border.nameplates`、`full.appearance.border.pixelperfect`、`full.nameplates.outenemy`、`full.nameplates.outfriendly`、`full.nameplates.outfriendlynpc`、`full.nameplates.outneutral` |
| 完整姓名板 | 过滤 | 9 | `full.nameplates.critters`、`full.nameplates.enemynpc`、`full.nameplates.enemyplayer`、`full.nameplates.friendlynpc`、`full.nameplates.friendlyplayer`、`full.nameplates.fullhealth`、`full.nameplates.neutralnpc`、`full.nameplates.target`、`full.nameplates.totems` |
| 施法条 | 文字设置 | 9 | `Cast.castFont`、`Cast.fontSize`、`Cast.fontY`、`Cast.showIcon`、`Cast.showSpell`、`Cast.showTime`、`Cast.spellX`、`Cast.textAlign`、`Cast.timeX` |
| 施法条 | 玩家与目标 | 7 | `Cast.barHeight`、`Cast.barWidth`、`Cast.castColor`、`Cast.castDarkMode`、`Cast.setFillDirection`、`Cast.showShadow`、`TargetCast.showBar` |

## 动作与进度 · 112 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 动作条 | 主动作条 | 6 | `Bars.highlightColor`、`Bars.mainBarAlpha`、`Bars.mainBarBG`、`Bars.mainBarGrid`、`Bars.mainBarScale`、`Bars.mainBarSpacing` |
| 动作条 | 主动作条翻页 | 4 | `Bars.pagingScale`、`Bars.pagingShow`、`Bars.pagingSwap`、`Bars.pagingX` |
| 动作条 | 主动作条装饰 | 7 | `Bars.altGryphoon`、`Bars.flipGryphoon`、`Bars.gryphoonAlpha`、`Bars.gryphoonScale`、`Bars.gryphoonX`、`Bars.gryphoonY`、`Bars.showGryphoon` |
| 动作条 | 外观与信息 | 4 | `Bars.barsColor`、`Bars.barsDarkMode`、`Bars.macroIcons`、`Bars.reagentCount` |
| 动作条 | 多功能条 1 | 5 | `Bars.multiBarOneAlpha`、`Bars.multiBarOneGrid`、`Bars.multiBarOneScale`、`Bars.multiBarOneShow`、`Bars.multiBarOneSpacing` |
| 动作条 | 多功能条 2 | 5 | `Bars.multiBarTwoAlpha`、`Bars.multiBarTwoGrid`、`Bars.multiBarTwoScale`、`Bars.multiBarTwoShow`、`Bars.multiBarTwoSpacing` |
| 动作条 | 多功能条 3 | 5 | `Bars.multiBarThreeAlpha`、`Bars.multiBarThreeGrid`、`Bars.multiBarThreeScale`、`Bars.multiBarThreeShow`、`Bars.multiBarThreeSpacing` |
| 动作条 | 多功能条 4 | 5 | `Bars.multiBarFourAlpha`、`Bars.multiBarFourGrid`、`Bars.multiBarFourScale`、`Bars.multiBarFourShow`、`Bars.multiBarFourSpacing` |
| 动作条 | 宏文字 | 5 | `Bars.macroColour`、`Bars.macroScale`、`Bars.macroShow`、`Bars.macroX`、`Bars.macroY` |
| 动作条 | 宠物与变形 | 6 | `Bars.petbarAlpha`、`Bars.petbarScale`、`Bars.petbarSpacing`、`Bars.shapeshiftAlpha`、`Bars.shapeshiftScale`、`Bars.shapeshiftSpacing` |
| 动作条 | 快捷键文字 | 6 | `Bars.hotkeyColour`、`Bars.hotkeyFont`、`Bars.hotkeyScale`、`Bars.hotkeyShow`、`Bars.hotkeyX`、`Bars.hotkeyY` |
| 微型菜单 | 显示与外观 | 7 | `Micro.microAlpha`、`Micro.microColor`、`Micro.microDarkMode`、`Micro.microScale`、`Micro.microSpacing`、`Micro.smallFPS`、`Micro.switchColor` |
| 战斗提示 | 冷却 | 4 | `Cooldowns.fontSize`、`Cooldowns.lastSecondTenths`、`Cooldowns.minDuration`、`Cooldowns.showText` |
| 战斗提示 | 距离 | 4 | `RangeIndicator.indicatorAlpha`、`RangeIndicator.indicatorDark`、`RangeIndicator.indicatorFade`、`RangeIndicator.indicatorSimple` |
| 战斗提示 | 连击点 | 3 | `ComboPoints.color`、`ComboPoints.scale`、`ComboPoints.yOffset` |
| 经验与声望 | 声望条 | 8 | `Xprep.autoTrack`、`Xprep.hoverRep`、`Xprep.repBarAlpha`、`Xprep.repBarHeight`、`Xprep.repBarTextSize`、`Xprep.repBarWidth`、`Xprep.showRepOnGain`、`Xprep.showRepText` |
| 经验与声望 | 外观与字体 | 4 | `Xprep.barFont`、`Xprep.bgAlpha`、`Xprep.xprepColor`、`Xprep.xprepDarkMode` |
| 经验与声望 | 经验条 | 8 | `Xprep.hoverXP`、`Xprep.showXpBar`、`Xprep.showXpOnGain`、`Xprep.showXpText`、`Xprep.xpBarAlpha`、`Xprep.xpBarHeight`、`Xprep.xpBarTextSize`、`Xprep.xpBarWidth` |
| 血球与蓝球 | 显示与位置 | 9 | `Orbs.lowHealthAlert`、`Orbs.orbAlpha`、`Orbs.orbScale`、`Orbs.orbXOffset`、`Orbs.orbYOffset`、`Orbs.showOrbs`、`Orbs.showText`、`Orbs.textFormat`、`Orbs.textSize` |
| 血球与蓝球 | 边框与外观 | 7 | `Orbs.frameLX`、`Orbs.frameLY`、`Orbs.frameRX`、`Orbs.frameRY`、`Orbs.frameScale`、`Orbs.showFrame`、`Orbs.showGloss` |

## 背包与拾取 · 38 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 拾取与投骰 | 外观 | 9 | `Loot.extend_quality`、`Loot.fade_time`、`Loot.glow_threshold`、`Loot.hold_time`、`Loot.no_animation`、`Loot.quality_border`、`Loot.quality_glow`、`Loot.scale`、`Loot.show_item_type` |
| 拾取与投骰 | 拾取与投骰 | 4 | `Loot.autoloot`、`Loot.autopickup_bop`、`Loot.mousecursor`、`Loot.roll_rarity_timer` |
| 物品与商人 | 物品与商人 | 8 | `Items.bagRightClick`、`Items.bagSearch`、`Items.itemDetails`、`Items.professionDetails`、`Items.qualityBorders`、`Items.sellJunkButton`、`Items.stockDetails`、`Items.vendorPrice` |
| 背包 | 基础与功能 | 5 | `Bags.bagAlpha`、`Bags.bagScale`、`Bags.hoverShow`、`Bags.showToggle`、`Bags.toggleBags` |
| 背包 | 外观 | 3 | `Bags.bagColor`、`Bags.bagDarkMode`、`Bags.showBags` |
| 背包 | 物品窗口 | 5 | `Bags.inventoryMode`、`Bags.inventoryScale`、`Bags.markNew`、`Bags.mergeBank`、`Bags.rememberStock` |
| 装备 | 显示与比较 | 3 | `Character.showItemLevel`、`Character.showItemRarity`、`ItemCompare.enableItemCompare` |

## 地图与聊天 · 51 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 世界地图 | 世界地图 | 5 | `WorldMap.coordinates`、`WorldMap.markers`、`WorldMap.memberColors`、`WorldMap.reveal`、`WorldMap.windowed` |
| 小地图 | 地图缩放 | 5 | `Map.alphaZoom`、`Map.scaleZoom`、`Map.showZoom`、`Map.zoomX`、`Map.zoomY` |
| 小地图 | 外观与阴影 | 8 | `Map.alphaShadow`、`Map.mapAlpha`、`Map.mapColor`、`Map.mapDarkMode`、`Map.mapShadow`、`Map.mapSize`、`Map.mapSquare`、`Map.showSunMoon` |
| 小地图 | 按钮与扩展 | 3 | `Collector.collectDarkMode`、`Map.textColor`、`Map.trackCycle` |
| 小地图 | 顶部面板与区域 | 7 | `Map.showTopPanel`、`Map.topPanelFont`、`Map.topPanelHeight`、`Map.topPanelWidth`、`Map.zoneTextSize`、`Map.zoneTextX`、`Map.zoneTextY` |
| 小地图 | 顶部面板时间 | 5 | `Map.mapTime`、`Map.timeFormat12h`、`Map.timeSize`、`Map.timeX`、`Map.timeY` |
| 聊天 | 基础与外观 | 5 | `Chat.blizzardButtons`、`Chat.chatColor`、`Chat.chatDarkMode`、`Chat.fadeChat`、`Chat.showButtons` |
| 聊天 | 聊天交互 | 9 | `Chat.centerInput`、`Chat.history`、`Chat.outline`、`Chat.playerColors`、`Social.classColors`、`Chat.richLinks`、`Chat.shortcuts`、`Chat.timestampBrackets`、`Chat.timestampFormat` |
| 聊天 | 聊天增强 | 5 | `Chat.chatAbbreviate`、`Chat.chatTimestampColor`、`Chat.chatTimestamps`、`Chat.chatURLColor`、`Chat.chatURLDetect` |

## 界面与辅助 · 54 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 辅助功能 | 任务与物品 | 6 | `Assist.autoBag`、`Assist.autoQuestAccept`、`Assist.autoQuestTurnin`、`Assist.autoRepair`、`Assist.autoSell`、`Assist.autoUnlock` |
| 辅助功能 | 总开关与安全 | 5 | `Assist.masterOn`、`Assist.safeBreath`、`Assist.safeElite`、`Assist.safeHealth`、`Assist.safeZone` |
| 辅助功能 | 战斗与姿态 | 6 | `Assist.autoAttack`、`Assist.autoDismount`、`Assist.autoLearnReplace`、`Assist.autoRelease`、`Assist.autoStance`、`Assist.autoStand` |
| 辅助功能 | 拾取与投骰 | 6 | `Assist.autoBoP`、`Assist.autoRoll`、`Assist.rollBlue`、`Assist.rollEpic`、`Assist.rollGray`、`Assist.rollGreen` |
| 辅助功能 | 播报与链接 | 4 | `Assist.guildCombatAlert`、`Assist.guildSimMode`、`Assist.linkItemEnUS`、`Assist.linkPfQuest` |
| 辅助功能 | 界面 | 7 | `Assist.targetArrowStyle`、`Assist.uiAttackBar`、`Assist.uiCombatAlert`、`Assist.uiMarkKnown`、`Assist.uiMobInfo`、`Assist.uiQuickMark`、`Assist.uiTargetArrow` |
| 通用界面 | 增强与宏 | 4 | `MacroTools.commands`、`Ui.darkFrames`、`Ui.darkTint`、`Ui.turtleAdjustments` |
| 通用界面 | 界面调整 | 4 | `Ui.cameraDistanceFactor`、`Ui.hideErrorMessage`、`Ui.lowHpThreshold`、`Ui.lowHpWarn` |
| 配置窗口 | 窗口与文字 | 6 | `GUI-Dragonflight.globalFont`、`GUI-Dragonflight.guiFontScale`、`GUI-Dragonflight.homeMinMaxColor`、`GUI-Dragonflight.homeTimeColor`、`GUI-Dragonflight.sideView`、`GUI-Dragonflight.smallerFrame` |
| 鼠标提示 | 功能调整 | 3 | `Tooltip.toolTipMouse`、`Tooltip.toolTipX`、`Tooltip.toolTipY` |
| 鼠标提示 | 增强信息 | 3 | `Tooltip.showDistance`、`Tooltip.showTargetTarget`、`Tooltip.unitDetails` |

## 模块与扩展 · 79 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| SuperWoW | 增强功能 | 7 | `SuperWoW.castTracking`、`SuperWoW.chatBubbles`、`SuperWoW.enchantLink`、`SuperWoW.guidCombatText`、`SuperWoW.macroExtend`、`SuperWoW.mouseoverCast`、`SuperWoW.spellLink` |
| SuperWoW | 声音与视觉 | 4 | `SuperWoW.backgroundsound`、`SuperWoW.fov`、`SuperWoW.selectionCircleStyle`、`SuperWoW.uncapSounds` |
| SuperWoW | 拾取设置 | 4 | `SuperWoW.autoloot`、`SuperWoW.clickthrough`、`SuperWoW.lootSparkle`、`SuperWoW.shiftloot` |
| 模块开关 | 交易与服务窗口 | 8 | `Bank.enabled`、`Mail.enabled`、`Merchant.enabled`、`OpenMail.enabled`、`Taxi.enabled`、`Trade.enabled`、`TradeSkill.enabled`、`Trainer.enabled` |
| 模块开关 | 任务与其他窗口 | 10 | `Gossip.enabled`、`GuildRegistrar.enabled`、`Help.enabled`、`ItemText.enabled`、`Petition.enabled`、`QuestDialog.enabled`、`QuestLog.enabled`、`QuestLogXP.enabled`、`Scrollbar.enabled`、`Social.enabled` |
| 模块开关 | 全局设置 | 5 | `Colors.enabled`、`Errors.enabled`、`Frames.enabled`、`ItemCompare.enabled`、`Ui.enabled` |
| 模块开关 | 动作条 | 5 | `Bars.enabled`、`ComboPoints.enabled`、`Cooldowns.enabled`、`Orbs.enabled`、`RangeIndicator.enabled` |
| 模块开关 | 单位框架 | 11 | `Auras.enabled`、`Focus.enabled`、`HealPredict.enabled`、`Mini.enabled`、`Nameplates.enabled`、`PVPIcon.enabled`、`Player.enabled`、`Raid.enabled`、`Shield.enabled`、`Target.enabled`、`TargetCast.enabled` |
| 模块开关 | 常驻UI | 13 | `Bags.enabled`、`Cast.enabled`、`Chat.enabled`、`Collector.enabled`、`Items.enabled`、`Loot.enabled`、`MacroTools.enabled`、`Map.enabled`、`Meter.enabled`、`Micro.enabled`、`Tooltip.enabled`、`WorldMap.enabled`、`Xprep.enabled` |
| 模块开关 | 系统与辅助 | 4 | `Addons.enabled`、`Assist.enabled`、`Menu.enabled`、`UpdateNotifier.enabled` |
| 模块开关 | 角色与技能窗口 | 8 | `Character.enabled`、`DressUp.enabled`、`Inspect.enabled`、`KeyBinding.enabled`、`Macros.enabled`、`SpellBook.enabled`、`Tabard.enabled`、`Talents.enabled` |

## 档案与诊断 · 3 项

| 对象 | 组 | 项数 | 现有设置 ID |
|---|---|---:|---|
| 诊断 | 错误提示 | 3 | `Errors.bugAutoToast`、`Errors.bugOnlyDFUI`、`Errors.hideErrors` |
