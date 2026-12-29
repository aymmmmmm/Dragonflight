-- Presentation only. Decides which settings a page shows first; every key keeps
-- its widget, saved value and search entry. Source: docs/settings-usability/triage.csv.
--   main    shown when the page opens
--   edit    size, spacing and position, adjusted beside the frame
--   more    kept, folded under "更多选项"
--   global  follows the shared appearance unless changed here
--   keep    module and extension switches
-- A key without a tier counts as main, so a new setting is never hidden.
local tiers={
    main=[[Assist.autoAttack Assist.autoDismount Assist.autoLearnReplace Assist.autoQuestAccept Assist.autoQuestTurnin
        Assist.autoRepair Assist.autoRoll Assist.autoSell Assist.autoStand Assist.masterOn Assist.rollBlue
        Assist.rollEpic Assist.rollGray Assist.rollGreen Assist.safeBreath Assist.safeElite Assist.safeHealth
        Assist.safeZone Assist.targetArrowStyle Assist.uiAttackBar Assist.uiCombatAlert Assist.uiMarkKnown
        Assist.uiMobInfo Assist.uiQuickMark Assist.uiTargetArrow Auras.buffBarMode Auras.buffBarShowBuffs
        Auras.buffBarShowDebuffs Auras.buffBarShowSpiral Auras.buffBarShowWeapons Auras.partyBuffs Auras.partyDebuffs
        Auras.partyEnhanced Auras.partyShowBuffTimer Auras.partyShowDebuffTimer Auras.partyShowSpiral Auras.petBuffs
        Auras.petDebuffs Auras.petShowBuffTimer Auras.petShowDebuffTimer Auras.petShowSpiral Auras.playerBuffs
        Auras.playerDebuffs Auras.playerShowBuffTimer Auras.playerShowDebuffTimer Auras.playerShowSpiral
        Auras.targetBuffs Auras.targetDebuffs Auras.targetShowBuffTimer Auras.targetShowDebuffTimer
        Auras.targetShowSpiral Bags.hoverShow Bags.inventoryMode Bags.markNew Bags.mergeBank Bags.showBags
        Bars.altGryphoon Bars.hotkeyShow Bars.macroIcons Bars.macroShow Bars.multiBarFourShow Bars.multiBarOneShow
        Bars.multiBarThreeShow Bars.multiBarTwoShow Bars.pagingShow Bars.reagentCount Bars.showGryphoon Cast.showIcon
        Cast.showSpell Cast.showTime Character.showItemLevel Character.showItemRarity Chat.blizzardButtons
        Chat.chatTimestamps Chat.dockStyle Chat.fadeChat Chat.largeChat Chat.playerColors Chat.showButtons
        Chat.timestampFormat Colors.colorScheme Colors.statusTextMode Colors.unitNameClass Cooldowns.showText
        Errors.bugAutoToast Errors.bugOnlyDFUI Errors.hideErrors Focus.focusShowDebuffs GUI-Dragonflight.globalFont
        GUI-Dragonflight.guiFontScale GUI-Dragonflight.smallerFrame HealPredict.showFocus HealPredict.showParty
        HealPredict.showPlayer HealPredict.showTarget ItemCompare.alwaysCompare ItemCompare.enableItemCompare
        Items.bagSearch Items.itemDetails Items.professionDetails Items.qualityBorders Items.sellJunkButton
        Items.stockDetails Items.vendorPrice Loot.autoloot Loot.autopickup_bop Loot.mousecursor Map.mapSquare
        Map.mapTime Map.showTopPanel Map.showZoom Map.timeFormat12h Micro.smallFPS Micro.switchColor Mini.colorClass
        Mini.colorReaction Mini.miniPartyTextMaxShow Mini.miniPetTextMaxShow Mini.miniTextShow Mini.miniTotTextMaxShow
        Mini.noPartyPercent Mini.noPetPercent Mini.noTotPercent Nameplates.castbar Nameplates.classColor
        Nameplates.renderMode Orbs.showOrbs Orbs.showText Orbs.textFormat Player.classColor Player.combatGlow
        Player.frameHide Player.glowAlpha Player.glowSpeed Player.noPercent Player.restingAlpha Player.restingGlow
        Player.restingSpeed Player.textMaxShow Player.textShow Raid.aggro Raid.buffLayout Raid.buffs Raid.combat
        Raid.compact Raid.debuffs Raid.dispel Raid.dragon Raid.greenHealth Raid.healDisplay Raid.hideParty
        Raid.hidePower Raid.partyMode Raid.pets Raid.prediction Raid.tracking Shield.shieldShowBar
        Shield.shieldShowText Shield.shieldTextFormat Shield.shieldTextShort Target.colorClass Target.colorReaction
        Target.noPercent Target.textMaxShow Target.textShow TargetCast.showBar Tooltip.showDistance
        Tooltip.showTargetTarget Tooltip.toolTipMouse Tooltip.unitDetails Ui.hideErrorMessage Ui.lowHpThreshold
        Ui.lowHpWarn Ui.showPlates WorldMap.coordinates WorldMap.markers WorldMap.reveal WorldMap.windowed
        Xprep.autoTrack Xprep.hoverRep Xprep.hoverXP Xprep.showRepOnGain Xprep.showRepText Xprep.showXpBar
        Xprep.showXpOnGain Xprep.showXpText full.dfui.attackMarker full.dfui.friendlyNameOnly full.dfui.importantCasts
        full.dfui.plateLayout full.dfui.prioritizeDebuffs full.nameplates.barcombatstate full.nameplates.enemyclassc
        full.nameplates.friendclassc full.nameplates.hptextformat full.nameplates.outcombatstate
        full.nameplates.selfdebuff full.nameplates.showcastbar full.nameplates.showdebuffs
        full.nameplates.showfriendly full.nameplates.showhostile full.nameplates.showhp full.nameplates.spellname
        full.nameplates.targetcastbar full.nameplates.targetglow full.nameplates.targethighlight
        full.nameplates.targetzoom]],
    edit=[[Auras.buffBarFrameSpacing Auras.buffBarPerRow Auras.buffBarSize Auras.buffBarSpacing Auras.partyAuraSize
        Auras.partyAuraSpacing Auras.partyAuraX Auras.partyAuraY Auras.partyAurasPerRow Auras.partyGrowRight
        Auras.petAuraSize Auras.petAuraSpacing Auras.petAuraX Auras.petAuraY Auras.petAurasPerRow Auras.petGrowRight
        Auras.playerAuraSize Auras.playerAuraSpacing Auras.playerAuraX Auras.playerAuraY Auras.playerAurasPerRow
        Auras.playerGrowRight Auras.targetAuraSize Auras.targetAuraSpacing Auras.targetAuraX Auras.targetAuraY
        Auras.targetAurasPerRow Auras.targetGrowRight Bags.bagAlpha Bags.bagScale Bags.inventoryScale
        Bars.gryphoonAlpha Bars.gryphoonScale Bars.gryphoonX Bars.gryphoonY Bars.hotkeyScale Bars.hotkeyX Bars.hotkeyY
        Bars.macroScale Bars.macroX Bars.macroY Bars.mainBarAlpha Bars.mainBarGrid Bars.mainBarScale
        Bars.mainBarSpacing Bars.multiBarFourAlpha Bars.multiBarFourGrid Bars.multiBarFourScale
        Bars.multiBarFourSpacing Bars.multiBarOneAlpha Bars.multiBarOneGrid Bars.multiBarOneScale
        Bars.multiBarOneSpacing Bars.multiBarThreeAlpha Bars.multiBarThreeGrid Bars.multiBarThreeScale
        Bars.multiBarThreeSpacing Bars.multiBarTwoAlpha Bars.multiBarTwoGrid Bars.multiBarTwoScale
        Bars.multiBarTwoSpacing Bars.pagingScale Bars.pagingSwap Bars.pagingX Bars.petbarAlpha Bars.petbarScale
        Bars.petbarSpacing Bars.shapeshiftAlpha Bars.shapeshiftScale Bars.shapeshiftSpacing Cast.barHeight
        Cast.barWidth Cast.fontSize Cast.fontY Cast.spellX Cast.textAlign Cast.timeX Chat.dockOpacity
        ComboPoints.scale ComboPoints.yOffset Focus.focusDebuffSize Focus.focusFrameScale Loot.scale Map.alphaZoom
        Map.mapAlpha Map.mapSize Map.scaleZoom Map.timeSize Map.timeX Map.timeY Map.topPanelHeight Map.topPanelWidth
        Map.zoneTextSize Map.zoneTextX Map.zoneTextY Map.zoomX Map.zoomY Micro.microAlpha Micro.microScale
        Micro.microSpacing Mini.partyFrameScale Mini.petFrameScale Mini.totFrameScale Orbs.frameLX Orbs.frameLY
        Orbs.frameRX Orbs.frameRY Orbs.frameScale Orbs.orbAlpha Orbs.orbScale Orbs.orbXOffset Orbs.orbYOffset
        Orbs.textSize Player.frameScale Player.healthSize Player.levelSize Player.manaSize Player.nameSize Raid.flow
        Raid.gap Raid.height Raid.nameSize Raid.powerSide Raid.powerSize Raid.rows Raid.scale Raid.trackSize
        Raid.width Target.frameScale Target.healthSize Target.levelSize Target.manaSize Target.nameSize
        Tooltip.toolTipX Tooltip.toolTipY Xprep.bgAlpha Xprep.repBarAlpha Xprep.repBarHeight Xprep.repBarTextSize
        Xprep.repBarWidth Xprep.xpBarAlpha Xprep.xpBarHeight Xprep.xpBarTextSize Xprep.xpBarWidth
        full.appearance.cd.dynamicsize full.appearance.cd.font_size full.dfui.debuffSpacing full.global.font_unit_size
        full.nameplates.debuffoffset full.nameplates.debuffs.position full.nameplates.debuffsize
        full.nameplates.health.offset full.nameplates.heightcast full.nameplates.heighthealth
        full.nameplates.notargalpha full.nameplates.raidiconoffx full.nameplates.raidiconoffy
        full.nameplates.raidiconpos full.nameplates.raidiconsize full.nameplates.targetzoomval
        full.nameplates.vertical_offset full.nameplates.width]],
    more=[[Assist.autoBag Assist.autoRelease Assist.autoStance Assist.autoUnlock Assist.guildCombatAlert
        Assist.guildSimMode Assist.linkItemEnUS Assist.linkPfQuest Auras.buffBarSortOrder Auras.buffBarTimerFontSize
        Auras.buffBarTimerInside Auras.buffBarTimerStyle Auras.partyTimerFontSize Auras.partyTimerStyle
        Auras.petTimerFontSize Auras.petTimerStyle Auras.playerTimerFontSize Auras.playerTimerStyle
        Auras.targetTimerFontSize Auras.targetTimerStyle Bags.rememberStock Bags.showToggle Bags.toggleBags
        Bars.flipGryphoon Bars.mainBarBG Cast.setFillDirection Cast.showShadow Chat.centerInput Chat.chatAbbreviate
        Chat.chatURLDetect Chat.copyButton Chat.doubleClick Chat.history Chat.outline Chat.richLinks Chat.shortcuts
        Chat.showLevels Chat.timestampBrackets Colors.colorDruid Colors.colorEnergy Colors.colorFocus
        Colors.colorHunter Colors.colorMage Colors.colorMana Colors.colorPaladin Colors.colorPriest Colors.colorRage
        Colors.colorRogue Colors.colorShaman Colors.colorWarlock Colors.colorWarrior Cooldowns.fontSize
        Cooldowns.lastSecondTenths Cooldowns.minDuration GUI-Dragonflight.homeMinMaxColor
        GUI-Dragonflight.homeTimeColor GUI-Dragonflight.sideView HealPredict.predictAlpha HealPredict.predictColor
        HealPredict.predictOverheal ItemCompare.showDelta Items.bagRightClick Loot.extend_quality Loot.fade_time
        Loot.glow_threshold Loot.hold_time Loot.no_animation Loot.quality_border Loot.quality_glow
        Loot.roll_rarity_timer Loot.show_item_type Map.alphaShadow Map.headerBelow Map.mapShadow Map.playerArrow
        Map.showPing Map.showSunMoon Map.textColor Map.trackCycle Map.trackWaypoint Mini.enableCutout Mini.enablePulse
        Nameplates.matchScale Orbs.lowHealthAlert Orbs.showFrame Orbs.showGloss Player.classPortrait
        Player.eliteBorder Player.enableCutout Player.enablePulse Player.energyTick Player.textColoringHealth
        Player.textColoringResource Raid.clickOnDown Raid.clique Raid.combineGroups Raid.deficit Raid.feedback
        Raid.groupSortBy Raid.headers Raid.lowMana Raid.rangeAlpha Raid.smartCenter Raid.sortBy Raid.vertical
        RangeIndicator.indicatorAlpha RangeIndicator.indicatorDark RangeIndicator.indicatorFade
        RangeIndicator.indicatorSimple Shield.shieldAlpha Shield.shieldAutoCalibrate Shield.shieldDebug
        Shield.shieldGlow Shield.shieldGlowOffset Shield.shieldGlowWidth Shield.shieldOverlay
        Shield.shieldSuppressCutout Shield.shieldTalentFix Shield.shieldTextColor Shield.shieldTint
        Shield.shieldTrackWards Shield.shieldUncertainMark Social.classColors Target.enableCutout Target.enablePulse
        Target.textColoringHealth Target.textColoringResource WorldMap.memberColors full.appearance.border.background
        full.appearance.border.color full.appearance.border.force_blizz full.appearance.border.hidpi
        full.appearance.border.nameplates full.appearance.border.pixelperfect full.appearance.cd.blizzard
        full.appearance.cd.daycolor full.appearance.cd.debuffs full.appearance.cd.font_size_blizz
        full.appearance.cd.font_size_foreign full.appearance.cd.foreign full.appearance.cd.hideanim
        full.appearance.cd.hourcolor full.appearance.cd.lowcolor full.appearance.cd.milliseconds
        full.appearance.cd.minutecolor full.appearance.cd.normalcolor full.appearance.cd.threshold
        full.dfui.nameOnlyThrough full.dfui.rightAttack full.dfui.useSharedTimers full.global.libhealth
        full.global.libhealth_dmg full.global.libhealth_hit full.gui.reloadmarker full.gui.showdisabled
        full.nameplates.ccombatcasting full.nameplates.ccombatnothreat full.nameplates.ccombatstun
        full.nameplates.ccombatthreat full.nameplates.clickthreshold full.nameplates.clickthrough
        full.nameplates.combatcasting full.nameplates.combatnothreat full.nameplates.combatstun
        full.nameplates.combatthreat full.nameplates.cpdisplay full.nameplates.critters
        full.nameplates.debuffs.blacklist full.nameplates.debuffs.filter full.nameplates.debuffs.showstacks
        full.nameplates.debuffs.whitelist full.nameplates.enemynpc full.nameplates.enemyplayer
        full.nameplates.friendclassnamec full.nameplates.friendlynpc full.nameplates.friendlyplayer
        full.nameplates.fullhealth full.nameplates.glowcolor full.nameplates.guessdebuffs
        full.nameplates.healthtexture full.nameplates.highlightcolor full.nameplates.hptextpos
        full.nameplates.namefightcolor full.nameplates.neutralnpc full.nameplates.outenemy full.nameplates.outfriendly
        full.nameplates.outfriendlynpc full.nameplates.outneutral full.nameplates.overlap full.nameplates.rightclick
        full.nameplates.showguildname full.nameplates.target full.nameplates.totemicons full.nameplates.totems
        full.nameplates.verticalhealth full.unitframes.abbrevname full.unitframes.abbrevnum]],
    global=[[Bags.bagColor Bags.bagDarkMode Bars.barsColor Bars.barsDarkMode Bars.highlightColor Bars.hotkeyColour
        Bars.hotkeyFont Bars.macroColour Cast.castColor Cast.castDarkMode Cast.castFont Chat.chatColor
        Chat.chatDarkMode Chat.chatTimestampColor Chat.chatURLColor Collector.collectDarkMode ComboPoints.color
        Map.mapColor Map.mapDarkMode Map.topPanelFont Micro.microColor Micro.microDarkMode Mini.cutoutColor
        Mini.frameFont Mini.miniColor Mini.miniDarkMode Mini.pulseColor PVPIcon.pvpDark Player.cutoutColor
        Player.frameFont Player.playerColor Player.playerDarkMode Player.pulseColor Player.restingColor
        Target.cutoutColor Target.frameFont Target.pulseColor Target.targetColor Target.targetDarkMode Ui.darkFrames
        Ui.darkTint Xprep.barFont Xprep.xprepColor Xprep.xprepDarkMode full.appearance.cd.font
        full.global.font_default full.global.font_size full.global.font_unit full.global.force_region
        full.global.language full.nameplates.name.fontstyle full.nameplates.use_unitfonts]],
    keep=[[Addons.enabled Assist.enabled Auras.enabled Bags.enabled Bank.enabled Bars.enabled Battlegrounds.enabled
        Cast.enabled Character.enabled Chat.enabled Collector.enabled Colors.enabled ComboPoints.enabled
        Cooldowns.enabled DressUp.enabled Errors.enabled Focus.enabled Frames.enabled Gossip.enabled
        GuildRegistrar.enabled HealPredict.enabled Help.enabled Inspect.enabled ItemCompare.enabled ItemText.enabled
        Items.enabled KeyBinding.enabled Loot.enabled MacroTools.commands MacroTools.enabled Macros.enabled
        Mail.enabled Map.enabled Menu.enabled Merchant.enabled Meter.enabled Micro.enabled Mini.enabled
        Nameplates.enabled OpenMail.enabled Orbs.enabled PVPIcon.enabled Petition.enabled Player.enabled
        QuestDialog.enabled QuestLog.enabled QuestLogXP.enabled Raid.enabled RangeIndicator.enabled Scrollbar.enabled
        Shield.enabled Social.enabled SpellBook.enabled SuperWoW.backgroundsound SuperWoW.castTracking
        SuperWoW.chatBubbles SuperWoW.clickthrough SuperWoW.enchantLink SuperWoW.fov SuperWoW.guidCombatText
        SuperWoW.lootSparkle SuperWoW.macroExtend SuperWoW.mouseoverCast SuperWoW.selectionCircleStyle
        SuperWoW.spellLink SuperWoW.uncapSounds Tabard.enabled Talents.enabled Target.enabled TargetCast.enabled
        Taxi.enabled Tooltip.enabled Trade.enabled TradeSkill.enabled Trainer.enabled Ui.cameraDistanceFactor
        Ui.enabled Ui.turtleAdjustments UpdateNotifier.enabled WorldMap.enabled Xprep.enabled]],
}
DFUI.gui.SettingTiers={}
for tier,ids in pairs(tiers) do
    for id in string.gfind(ids,"%S+") do DFUI.gui.SettingTiers[id]=tier end
end
