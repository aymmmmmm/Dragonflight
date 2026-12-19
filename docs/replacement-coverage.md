# 三插件逐项源码核对

2026-12-13。核对同级插件工作目录和固定版本，运行 DFUI 离线测试，无需登录游戏。此报告由 [源码核对脚本](../tests/audit_replacement.py) 生成。

## 增强功能

本地主插件 35 项，Extras 26 项。逐一匹配 TOC、模块标题、DFUI 编号和配置键。下表列出主要实现入口，具体行为证据与实机步骤见 [61 项验收](native-acceptance.md)。另见[固定版本对照](tweaks-stock-audit.md)，原版 60 项中 42 项主值相同、9 项主值不同、9 项采用组合设置。保留 DFUI 的默认值和现有交互。

- 主插件 custom.lua 在登记前直接返回。本地 Extras 的第 55 项是团队增益指示器，另有未登记开关的 debug-buffs.lua，已接入「Bug 抓取」中的「增益检查」和 /dfbuffcheck。/buffcheck 空闲时可用。目标优先，无目标时读取自己，不写错误记录。
- 第 18 项控制聊天职业色，好友、公会、查询职业色由 `Social.classColors` 控制，社交面板见 [social.lua](../modules/panels/social.lua)。第 32 项开启共享样式后，普通默认按钮和外部按钮都遵守总时长阈值。

| 编号 | 本地源文件 | DFUI 设置 | 主要实现 |
|---|---|---|---|
| 01 | ShaguTweaks/mods/dark-ui-elements.lua | `Ui.darkFrames` | [ui/nativecolors](../modules/ui/nativecolors.lua) |
| 02 | ShaguTweaks/mods/equip-compare.lua | `ItemCompare.enableItemCompare` | [ui/itemcompare](../modules/ui/itemcompare.lua) |
| 03 | ShaguTweaks/mods/minimap-clock.lua | `Map.mapTime` | [map/map](../modules/map/map.lua) |
| 04 | ShaguTweaks/mods/minimap-square.lua | `Map.mapSquare` | [map/map](../modules/map/map.lua) |
| 05 | ShaguTweaks/mods/minimap-tweaks.lua | `Map.showZoom + Map.showSunMoon` | [map/map](../modules/map/map.lua) |
| 06 | ShaguTweaks/mods/nameplate-scale.lua | `Nameplates.matchScale` | [unit/nameplates](../modules/unit/nameplates.lua) |
| 07 | ShaguTweaks/mods/sell-junk.lua | `Items.sellJunkButton` | [assist/sell](../modules/assist/sell.lua) |
| 08 | ShaguTweaks/mods/unitframes-classcolor.lua | `Colors.unitNameClass` | [ui/nativecolors](../modules/ui/nativecolors.lua) |
| 09 | ShaguTweaks/mods/vendor-values.lua | `Items.vendorPrice` | [bags/prices](../modules/bags/prices.lua) |
| 10 | ShaguTweaks/mods/worldmap-coordinates.lua | `WorldMap.coordinates` | [map/nativemap](../modules/map/nativemap.lua) |
| 11 | ShaguTweaks/mods/worldmap-window.lua | `WorldMap.windowed` | [map/nativemap](../modules/map/nativemap.lua) |
| 12 | ShaguTweaks/mods/blue-shaman.lua | `Colors.colorShaman` | [ui/colors](../modules/ui/colors.lua) |
| 13 | ShaguTweaks/mods/nameplate-classcolor.lua | `Nameplates.classColor` | [unit/nameplates](../modules/unit/nameplates.lua) |
| 14 | ShaguTweaks/mods/nameplate-castbar.lua | `Nameplates.castbar` | [unit/nameplates](../modules/unit/nameplates.lua) |
| 15 | ShaguTweaks/mods/move-unitframes.lua | `Frames.enabled` | [frames/frames](../modules/frames/frames.lua) |
| 16 | ShaguTweaks/mods/target-castbar.lua | `TargetCast.enabled + TargetCast.showBar` | [cast/targetcast](../modules/cast/targetcast.lua) |
| 17 | ShaguTweaks/mods/target-debufftimer.lua | `Auras.targetShowDebuffTimer` | [unit/auras](../modules/unit/auras.lua) |
| 18 | ShaguTweaks/mods/social-colors.lua | `Chat.playerColors` | [chat/native](../modules/chat/native.lua) |
| 19 | ShaguTweaks/mods/item-colors.lua | `Items.qualityBorders` | [bags/items](../modules/bags/items.lua) |
| 20 | ShaguTweaks/mods/chat-links.lua | `Chat.richLinks + Chat.chatURLDetect` | [chat/native](../modules/chat/native.lua) |
| 21 | ShaguTweaks/mods/health-numbers.lua | `Target.textShow + Player.textShow + Mini.miniTextShow` | [unit/target](../modules/unit/target.lua) |
| 22 | ShaguTweaks/mods/health-color.lua | `Colors.statusTextMode` | [ui/nativecolors](../modules/ui/nativecolors.lua) |
| 23 | ShaguTweaks/mods/auto-dismount.lua | `Assist.autoDismount + Assist.autoStand` | [assist/dismount](../modules/assist/dismount.lua) |
| 24 | ShaguTweaks/mods/auto-stance.lua | `Assist.autoStance` | [assist/stance](../modules/assist/stance.lua) |
| 25 | ShaguTweaks/mods/tooltip-details.lua | `Tooltip.unitDetails` | [ui/tooltip](../modules/ui/tooltip.lua) |
| 26 | ShaguTweaks/mods/hide-errors.lua | `Errors.hideErrors` | [core/error](../core/error.lua) |
| 27 | ShaguTweaks/mods/chat-tweaks.lua | `Chat.shortcuts` | [chat/native](../modules/chat/native.lua) |
| 28 | ShaguTweaks/mods/hide-gryphons.lua | `Bars.showGryphoon` | [bars/bars](../modules/bars/bars.lua) |
| 29 | ShaguTweaks/mods/worldmap-colors.lua | `WorldMap.memberColors` | [map/nativemap](../modules/map/nativemap.lua) |
| 30 | ShaguTweaks/mods/unitframes-bighealth.lua | `Player.enabled + Target.enabled` | [unit/player](../modules/unit/player.lua) |
| 31 | ShaguTweaks/mods/unitframes-classportrait.lua | `Player.classPortrait` | [unit/player](../modules/unit/player.lua) |
| 32 | ShaguTweaks/mods/cooldown-numbers.lua | `Cooldowns.showText` | [ui/cooldowns](../modules/ui/cooldowns.lua) |
| 33 | ShaguTweaks/mods/turtle-wow.lua | `Ui.turtleAdjustments` | [libs/libdebuff](../libs/libdebuff.lua) |
| 34 | ShaguTweaks/mods/superwow.lua | `SuperWoW.castTracking` | [libs/libcast](../libs/libcast.lua) |
| 35 | ShaguTweaks/mods/reduced-actionbar.lua | `Bars.enabled` | [bars/bars](../modules/bars/bars.lua) |
| 36 | ShaguTweaks-extras/mods/macro-icons.lua | `Bars.macroIcons` | [bars/actioninfo](../modules/bars/actioninfo.lua) |
| 37 | ShaguTweaks-extras/mods/macro-tweaks.lua | `MacroTools.commands` | [bars/macrotools](../modules/bars/macrotools.lua) |
| 38 | ShaguTweaks-extras/mods/actionbar-df-gryphon.lua | `Bars.altGryphoon` | [bars/bars](../modules/bars/bars.lua) |
| 39 | ShaguTweaks-extras/mods/actionbar-right-center.lua | `Frames.enabled + Bars.enabled` | [frames/frames](../modules/frames/frames.lua) |
| 40 | ShaguTweaks-extras/mods/actionbar-reagents.lua | `Bars.reagentCount` | [bars/actioninfo](../modules/bars/actioninfo.lua) |
| 41 | ShaguTweaks-extras/mods/actionbar-float.lua | `Bars.mainBarBG + Bars.showGryphoon` | [bars/bars](../modules/bars/bars.lua) |
| 42 | ShaguTweaks-extras/mods/unitframe-energytick.lua | `Player.energyTick` | [unit/player](../modules/unit/player.lua) |
| 43 | ShaguTweaks-extras/mods/bag-item-click.lua | `Items.bagRightClick` | [bags/items](../modules/bags/items.lua) |
| 44 | ShaguTweaks-extras/mods/bag-search.lua | `Items.bagSearch` | [bags/items](../modules/bags/items.lua) |
| 45 | ShaguTweaks-extras/mods/worldmap-reveal.lua | `WorldMap.reveal + WorldMap.markers` | [map/nativemap](../modules/map/nativemap.lua) |
| 46 | ShaguTweaks-extras/mods/chat-input-center.lua | `Chat.centerInput` | [chat/native](../modules/chat/native.lua) |
| 47 | ShaguTweaks-extras/mods/chat-history.lua | `Chat.history` | [chat/native](../modules/chat/native.lua) |
| 48 | ShaguTweaks-extras/mods/chat-text-shadow.lua | `Chat.outline` | [chat/native](../modules/chat/native.lua) |
| 49 | ShaguTweaks-extras/mods/chat-timestamps.lua | `Chat.chatTimestamps + Chat.timestampFormat` | [chat/chat](../modules/chat/chat.lua) |
| 50 | ShaguTweaks-extras/mods/raid.lua | `Raid.enabled` | [unit/raid](../modules/unit/raid.lua) |
| 51 | ShaguTweaks-extras/mods/raid-party.lua | `Raid.partyMode` | [unit/raid](../modules/unit/raid.lua) |
| 52 | ShaguTweaks-extras/mods/raid-group-header.lua | `Raid.headers` | [unit/raid](../modules/unit/raid.lua) |
| 53 | ShaguTweaks-extras/mods/raid-combat-feedback.lua | `Raid.feedback` | [unit/raidindicators](../modules/unit/raidindicators.lua) |
| 54 | ShaguTweaks-extras/mods/raid-dispel-indicators.lua | `Raid.dispel` | [unit/raidindicators](../modules/unit/raidindicators.lua) |
| 55 | ShaguTweaks-extras/mods/raid-buff-indicators.lua | `Raid.buffs` | [unit/raidindicators](../modules/unit/raidindicators.lua) |
| 56 | ShaguTweaks-extras/mods/raid-aggro-indicator.lua | `Raid.aggro` | [unit/raidindicators](../modules/unit/raidindicators.lua) |
| 57 | ShaguTweaks-extras/mods/raid-healing-predictions.lua | `Raid.prediction` | [unit/raidindicators](../modules/unit/raidindicators.lua) |
| 58 | ShaguTweaks-extras/mods/raid-compact-layout.lua | `Raid.compact` | [unit/raid](../modules/unit/raid.lua) |
| 59 | ShaguTweaks-extras/mods/raid-hide-party.lua | `Raid.hideParty` | [unit/raid](../modules/unit/raid.lua) |
| 60 | ShaguTweaks-extras/mods/reduced-actionbar-bags.lua | `Bags.showBags` | [bags/bags](../modules/bags/bags.lua) |
| 61 | ShaguTweaks-extras/mods/reduced-actionbar-micromenu.lua | `Micro.enabled` | [micro/micro](../modules/micro/micro.lua) |

## 姓名板

ShaguPlates 5.4.21，固定版本 9b2ebdf486864fea61a0bb8a5506cc88983ce37b 及本地目录。两个版本的 104 个界面项顺序和 109 个配置默认值均与测试基准一致。另比对本地 8 个绘制资源的字节。105–107 是仍在使用的隐藏配置。legacy、vpos 是停用键，仅纳入迁移测试。扩展项、透明度和主窗口开关单列。

读取位置来自中文 Lua 测试中的一次实际调用，排除默认值填充、导入、写回和测试断言。读取覆盖用于发现无人使用的配置，不能证明所有取值、像素或战斗时序都一致。编辑、重读、恢复、绘制和战斗结果见[姓名板回归记录](native-plates-results.txt)。

| 编号 | 原设置或来源 | DFUI 键 | 读取位置 | 测试 |
|---|---|---|---|---|
| 1 | appearance.border.force_blizz | blizzardBorder | [modules/unit/plate_render.lua L284](../modules/unit/plate_render.lua#L284) | [plate_render](../tests/plate_render.lua) |
| 2 | global.font_unit | unitFont | [data/plate_settings.lua L205](../data/plate_settings.lua#L205) | [plate_render](../tests/plate_render.lua) |
| 3 | global.font_unit_size | unitFontSize | [data/plate_settings.lua L206](../data/plate_settings.lua#L206) | [plate_render](../tests/plate_render.lua) |
| 4 | global.font_default | menuFont | [data/plate_settings.lua L205](../data/plate_settings.lua#L205) | [plate_render](../tests/plate_render.lua) |
| 5 | global.font_size | menuFontSize | [data/plate_settings.lua L206](../data/plate_settings.lua#L206) | [plate_render](../tests/plate_render.lua) |
| 6 | nameplates.name.fontstyle | fontStyle | [data/plate_settings.lua L210](../data/plate_settings.lua#L210) | [plate_render](../tests/plate_render.lua) |
| 7 | appearance.border.background | backgroundColor | [modules/unit/plate_render.lua L303](../modules/unit/plate_render.lua#L303) | [plate_render](../tests/plate_render.lua) |
| 8 | appearance.border.color | borderColor | [modules/unit/plate_render.lua L315](../modules/unit/plate_render.lua#L315) | [plate_render](../tests/plate_render.lua) |
| 9 | appearance.border.nameplates | borderSize | [modules/unit/plate_render.lua L269](../modules/unit/plate_render.lua#L269) | [plate_render](../tests/plate_render.lua) |
| 10 | appearance.border.pixelperfect | pixelPerfect | [modules/unit/plate_render.lua L270](../modules/unit/plate_render.lua#L270) | [plate_render](../tests/plate_render.lua) |
| 11 | appearance.border.hidpi | hiDPI | [modules/unit/plate_render.lua L278](../modules/unit/plate_render.lua#L278) | [plate_render](../tests/plate_render.lua) |
| 12 | nameplates.vertical_offset | verticalOffset | [modules/unit/plate_render.lua L414](../modules/unit/plate_render.lua#L414) | [plate_render](../tests/plate_render.lua) |
| 13 | nameplates.showhostile | showHostile | [libs/libnameplate.lua L87](../libs/libnameplate.lua#L87) | [plate_native](../tests/plate_native.lua) |
| 14 | nameplates.showfriendly | showFriendly | [libs/libnameplate.lua L88](../libs/libnameplate.lua#L88) | [plate_native](../tests/plate_native.lua) |
| 15 | nameplates.targetglow | targetGlow | [modules/unit/plate_render.lua L435](../modules/unit/plate_render.lua#L435) | [plate_render](../tests/plate_render.lua) |
| 16 | nameplates.glowcolor | glowColor | [modules/unit/plate_render.lua L305](../modules/unit/plate_render.lua#L305) | [plate_render](../tests/plate_render.lua) |
| 17 | nameplates.targetzoom | targetZoom | [modules/unit/plate_render.lua L451](../modules/unit/plate_render.lua#L451) | [plate_render](../tests/plate_render.lua) |
| 18 | nameplates.targetzoomval | zoomBonus | [modules/unit/plate_render.lua L338](../modules/unit/plate_render.lua#L338) | [plate_render](../tests/plate_render.lua) |
| 19 | nameplates.notargalpha | inactiveAlpha | [modules/unit/plate_render.lua L426](../modules/unit/plate_render.lua#L426) | [plate_render](../tests/plate_render.lua) |
| 20 | nameplates.namefightcolor | combatName | [modules/unit/plate_render.lua L327](../modules/unit/plate_render.lua#L327) | [plate_render](../tests/plate_render.lua) |
| 21 | nameplates.width | width | [modules/unit/plate_render.lua L185](../modules/unit/plate_render.lua#L185) | [plate_render](../tests/plate_render.lua) |
| 22 | nameplates.enemyclassc | enemyClassColor | [modules/unit/plate_render.lua L321](../modules/unit/plate_render.lua#L321) | [plate_render](../tests/plate_render.lua) |
| 23 | nameplates.friendclassc | friendlyClassColor | [modules/unit/plate_render.lua L322](../modules/unit/plate_render.lua#L322) | [plate_render](../tests/plate_render.lua) |
| 24 | nameplates.cpdisplay | comboPoints | [modules/unit/plate_render.lua L251](../modules/unit/plate_render.lua#L251) | [plate_render](../tests/plate_render.lua) |
| 25 | nameplates.clickthrough | clickThrough | [modules/unit/plate_render.lua L80](../modules/unit/plate_render.lua#L80) | [plate_render](../tests/plate_render.lua) |
| 26 | nameplates.overlap | overlap | [modules/unit/plate_render.lua L354](../modules/unit/plate_render.lua#L354) | [plate_render](../tests/plate_render.lua) |
| 27 | nameplates.rightclick | rightLook | [modules/unit/plate_render.lua L81](../modules/unit/plate_render.lua#L81) | [plate_render](../tests/plate_render.lua) |
| 28 | nameplates.clickthreshold | rightThreshold | [modules/unit/plate_render.lua L73](../modules/unit/plate_render.lua#L73) | [plate_render](../tests/plate_render.lua) |
| 29 | nameplates.totemicons | totemIcons | [modules/unit/plate_render.lua L430](../modules/unit/plate_render.lua#L430) | [plate_render](../tests/plate_render.lua) |
| 30 | nameplates.raidiconpos | raidAnchor | [modules/unit/plate_render.lua L245](../modules/unit/plate_render.lua#L245) | [plate_render](../tests/plate_render.lua) |
| 31 | nameplates.raidiconoffx | raidX | [modules/unit/plate_render.lua L245](../modules/unit/plate_render.lua#L245) | [plate_render](../tests/plate_render.lua) |
| 32 | nameplates.raidiconoffy | raidY | [modules/unit/plate_render.lua L245](../modules/unit/plate_render.lua#L245) | [plate_render](../tests/plate_render.lua) |
| 33 | nameplates.raidiconsize | raidSize | [modules/unit/plate_render.lua L240](../modules/unit/plate_render.lua#L240) | [plate_render](../tests/plate_render.lua) |
| 34 | nameplates.showcastbar | castbar | [modules/unit/plate_combat.lua L94](../modules/unit/plate_combat.lua#L94) | [plate_combat](../tests/plate_combat.lua) |
| 35 | nameplates.targetcastbar | castTargetOnly | [modules/unit/plate_combat.lua L94](../modules/unit/plate_combat.lua#L94) | [plate_combat](../tests/plate_combat.lua) |
| 36 | nameplates.spellname | castSpellName | [modules/unit/plate_combat.lua L136](../modules/unit/plate_combat.lua#L136) | [plate_combat](../tests/plate_combat.lua) |
| 37 | nameplates.heightcast | castHeight | [modules/unit/plate_combat.lua L107](../modules/unit/plate_combat.lua#L107) | [plate_combat](../tests/plate_combat.lua) |
| 38 | nameplates.showdebuffs | showDebuffs | [modules/unit/plate_combat.lua L211](../modules/unit/plate_combat.lua#L211) | [plate_combat](../tests/plate_combat.lua) |
| 39 | nameplates.debuffs.position | debuffPosition | [modules/unit/plate_combat.lua L219](../modules/unit/plate_combat.lua#L219) | [plate_combat](../tests/plate_combat.lua) |
| 40 | nameplates.guessdebuffs | estimateDebuffs | [modules/unit/plate_combat.lua L214](../modules/unit/plate_combat.lua#L214) | [plate_combat](../tests/plate_combat.lua) |
| 41 | nameplates.debuffoffset | debuffOffset | [modules/unit/plate_combat.lua L220](../modules/unit/plate_combat.lua#L220) | [plate_combat](../tests/plate_combat.lua) |
| 42 | nameplates.debuffsize | debuffSize | [modules/unit/plate_combat.lua L218](../modules/unit/plate_combat.lua#L218) | [plate_combat](../tests/plate_combat.lua) |
| 43 | nameplates.debuffs.showstacks | debuffStacks | [modules/unit/plate_combat.lua L199](../modules/unit/plate_combat.lua#L199) | [plate_combat](../tests/plate_combat.lua) |
| 44 | nameplates.selfdebuff | ownDebuffs | [modules/unit/plate_combat.lua L228](../modules/unit/plate_combat.lua#L228) | [plate_combat](../tests/plate_combat.lua) |
| 45 | nameplates.debuffs.filter | debuffFilter | [modules/unit/plate_combat.lua L148](../modules/unit/plate_combat.lua#L148) | [plate_combat](../tests/plate_combat.lua) |
| 46 | nameplates.debuffs.blacklist | debuffBlacklist | [modules/unit/plate_combat.lua L150](../modules/unit/plate_combat.lua#L150) | [plate_combat](../tests/plate_combat.lua) |
| 47 | nameplates.debuffs.whitelist | debuffWhitelist | [modules/unit/plate_combat.lua L150](../modules/unit/plate_combat.lua#L150) | [plate_combat](../tests/plate_combat.lua) |
| 48 | nameplates.outfriendly | borderFriendly | [modules/unit/plate_render.lua L314](../modules/unit/plate_render.lua#L314) | [plate_render](../tests/plate_render.lua) |
| 49 | nameplates.outfriendlynpc | borderFriendlyNPC | [modules/unit/plate_render.lua L314](../modules/unit/plate_render.lua#L314) | [plate_render](../tests/plate_render.lua) |
| 50 | nameplates.outneutral | borderNeutral | [modules/unit/plate_render.lua L314](../modules/unit/plate_render.lua#L314) | [plate_render](../tests/plate_render.lua) |
| 51 | nameplates.outenemy | borderEnemy | [modules/unit/plate_render.lua L314](../modules/unit/plate_render.lua#L314) | [plate_render](../tests/plate_render.lua) |
| 52 | nameplates.targethighlight | targetHighlight | [modules/unit/plate_render.lua L313](../modules/unit/plate_render.lua#L313) | [plate_render](../tests/plate_render.lua) |
| 53 | nameplates.highlightcolor | highlightColor | [modules/unit/plate_render.lua L313](../modules/unit/plate_render.lua#L313) | [plate_render](../tests/plate_render.lua) |
| 54 | nameplates.health.offset | healthOffset | [modules/unit/plate_render.lua L353](../modules/unit/plate_render.lua#L353) | [plate_render](../tests/plate_render.lua) |
| 55 | nameplates.heighthealth | healthHeight | [modules/unit/plate_render.lua L339](../modules/unit/plate_render.lua#L339) | [plate_render](../tests/plate_render.lua) |
| 56 | nameplates.healthtexture | healthTexture | [modules/unit/plate_combat.lua L123](../modules/unit/plate_combat.lua#L123) | [plate_combat](../tests/plate_combat.lua) |
| 57 | nameplates.showhp | showHP | [modules/unit/plate_combat.lua L47](../modules/unit/plate_combat.lua#L47) | [plate_combat](../tests/plate_combat.lua) |
| 58 | nameplates.hptextpos | hpAlign | [modules/unit/plate_render.lua L353](../modules/unit/plate_render.lua#L353) | [plate_render](../tests/plate_render.lua) |
| 59 | nameplates.hptextformat | hpFormat | [modules/unit/plate_combat.lua L51](../modules/unit/plate_combat.lua#L51) | [plate_combat](../tests/plate_combat.lua) |
| 60 | nameplates.enemynpc | hideEnemyNPC | [modules/unit/plate_render.lua L167](../modules/unit/plate_render.lua#L167) | [plate_render](../tests/plate_render.lua) |
| 61 | nameplates.enemyplayer | hideEnemyPlayer | [modules/unit/plate_render.lua L167](../modules/unit/plate_render.lua#L167) | [plate_render](../tests/plate_render.lua) |
| 62 | nameplates.neutralnpc | hideNeutral | [modules/unit/plate_render.lua L167](../modules/unit/plate_render.lua#L167) | [plate_render](../tests/plate_render.lua) |
| 63 | nameplates.friendlynpc | hideFriendlyNPC | [modules/unit/plate_render.lua L167](../modules/unit/plate_render.lua#L167) | [plate_render](../tests/plate_render.lua) |
| 64 | nameplates.friendlyplayer | hideFriendlyPlayer | [modules/unit/plate_render.lua L167](../modules/unit/plate_render.lua#L167) | [plate_render](../tests/plate_render.lua) |
| 65 | nameplates.critters | hideCritter | [modules/unit/plate_render.lua L166](../modules/unit/plate_render.lua#L166) | [plate_render](../tests/plate_render.lua) |
| 66 | nameplates.totems | hideTotem | [modules/unit/plate_render.lua L166](../modules/unit/plate_render.lua#L166) | [plate_render](../tests/plate_render.lua) |
| 67 | nameplates.fullhealth | keepInjured | [modules/unit/plate_render.lua L165](../modules/unit/plate_render.lua#L165) | [plate_render](../tests/plate_render.lua) |
| 68 | nameplates.target | keepTarget | [modules/unit/plate_render.lua L165](../modules/unit/plate_render.lua#L165) | [plate_render](../tests/plate_render.lua) |
| 69 | nameplates.verticalhealth | verticalHealth | [modules/unit/plate_render.lua L299](../modules/unit/plate_render.lua#L299) | [plate_render](../tests/plate_render.lua) |
| 70 | nameplates.outcombatstate | combatBorder | [modules/unit/plate_combat.lua L25](../modules/unit/plate_combat.lua#L25) | [plate_combat](../tests/plate_combat.lua) |
| 71 | nameplates.barcombatstate | combatBar | [modules/unit/plate_combat.lua L37](../modules/unit/plate_combat.lua#L37) | [plate_combat](../tests/plate_combat.lua) |
| 72 | nameplates.ccombatthreat | stateOnMe | [modules/unit/plate_combat.lua L13](../modules/unit/plate_combat.lua#L13) | [plate_combat](../tests/plate_combat.lua) |
| 73 | nameplates.ccombatnothreat | stateOnOther | [modules/unit/plate_combat.lua L14](../modules/unit/plate_combat.lua#L14) | [plate_combat](../tests/plate_combat.lua) |
| 74 | nameplates.ccombatstun | stateNoTarget | [modules/unit/plate_combat.lua L15](../modules/unit/plate_combat.lua#L15) | [plate_combat](../tests/plate_combat.lua) |
| 75 | nameplates.ccombatcasting | stateCasting | [modules/unit/plate_combat.lua L9](../modules/unit/plate_combat.lua#L9) | [plate_combat](../tests/plate_combat.lua) |
| 76 | nameplates.combatthreat | onMeColor | [modules/unit/plate_combat.lua L30](../modules/unit/plate_combat.lua#L30) | [plate_combat](../tests/plate_combat.lua) |
| 77 | nameplates.combatnothreat | onOtherColor | [modules/unit/plate_combat.lua L30](../modules/unit/plate_combat.lua#L30) | [plate_combat](../tests/plate_combat.lua) |
| 78 | nameplates.combatstun | noTargetColor | [modules/unit/plate_combat.lua L30](../modules/unit/plate_combat.lua#L30) | [plate_combat](../tests/plate_combat.lua) |
| 79 | nameplates.combatcasting | castingColor | [modules/unit/plate_combat.lua L30](../modules/unit/plate_combat.lua#L30) | [plate_combat](../tests/plate_combat.lua) |
| 80 | global.libhealth | estimateHP | [libs/libhealth.lua L184](../libs/libhealth.lua#L184) | [plate_combat](../tests/plate_combat.lua) |
| 81 | global.libhealth_hit | minImprovements | [libs/libhealth.lua L195](../libs/libhealth.lua#L195) | [plate_combat](../tests/plate_combat.lua) |
| 82 | global.libhealth_dmg | minDamageFraction | [libs/libhealth.lua L196](../libs/libhealth.lua#L196) | [plate_combat](../tests/plate_combat.lua) |
| 83 | unitframes.abbrevnum | shortNumbers | [modules/unit/plate_combat.lua L83](../modules/unit/plate_combat.lua#L83) | [plate_combat](../tests/plate_combat.lua) |
| 84 | unitframes.abbrevname | shortNames | [modules/unit/plate_render.lua L185](../modules/unit/plate_render.lua#L185) | [plate_render](../tests/plate_render.lua) |
| 85 | appearance.cd.milliseconds | timerTenths | [modules/ui/cooldowns.lua L33](../modules/ui/cooldowns.lua#L33) | [plate_combat](../tests/plate_combat.lua) |
| 86 | appearance.cd.lowcolor | timerLow | [modules/ui/cooldowns.lua L24](../modules/ui/cooldowns.lua#L24) | [plate_combat](../tests/plate_combat.lua) |
| 87 | appearance.cd.normalcolor | timerSeconds | [modules/ui/cooldowns.lua L24](../modules/ui/cooldowns.lua#L24) | [plate_combat](../tests/plate_combat.lua) |
| 88 | appearance.cd.minutecolor | timerMinutes | [modules/ui/cooldowns.lua L24](../modules/ui/cooldowns.lua#L24) | [plate_combat](../tests/plate_combat.lua) |
| 89 | appearance.cd.hourcolor | timerHours | [modules/ui/cooldowns.lua L24](../modules/ui/cooldowns.lua#L24) | [plate_combat](../tests/plate_combat.lua) |
| 90 | appearance.cd.daycolor | timerDays | [modules/ui/cooldowns.lua L24](../modules/ui/cooldowns.lua#L24) | [plate_combat](../tests/plate_combat.lua) |
| 91 | appearance.cd.threshold | totalThreshold | [modules/ui/cooldowns.lua L129](../modules/ui/cooldowns.lua#L129) | [native](../tests/native.lua) |
| 92 | appearance.cd.font | timerFont | [modules/ui/cooldowns.lua L27](../modules/ui/cooldowns.lua#L27) | [plate_combat](../tests/plate_combat.lua) |
| 93 | appearance.cd.font_size | timerSize | [modules/ui/cooldowns.lua L25](../modules/ui/cooldowns.lua#L25) | [plate_combat](../tests/plate_combat.lua) |
| 94 | appearance.cd.font_size_blizz | blizzardSize | [modules/ui/cooldowns.lua L135](../modules/ui/cooldowns.lua#L135) | [native](../tests/native.lua) |
| 95 | appearance.cd.font_size_foreign | foreignSize | [modules/ui/cooldowns.lua L135](../modules/ui/cooldowns.lua#L135) | [native](../tests/native.lua) |
| 96 | appearance.cd.debuffs | debuffTimers | [modules/unit/plate_combat.lua L202](../modules/unit/plate_combat.lua#L202) | [plate_combat](../tests/plate_combat.lua) |
| 97 | appearance.cd.blizzard | blizzardText | [modules/ui/cooldowns.lua L128](../modules/ui/cooldowns.lua#L128) | [native](../tests/native.lua) |
| 98 | appearance.cd.foreign | foreignText | [modules/ui/cooldowns.lua L128](../modules/ui/cooldowns.lua#L128) | [native](../tests/native.lua) |
| 99 | appearance.cd.hideanim | hideForeignSwipe | [modules/ui/cooldowns.lua L133](../modules/ui/cooldowns.lua#L133) | [native](../tests/native.lua) |
| 100 | appearance.cd.dynamicsize | dynamicTimer | [modules/ui/cooldowns.lua L26](../modules/ui/cooldowns.lua#L26) | [plate_combat](../tests/plate_combat.lua) |
| 101 | global.language | settingsLanguage | [modules/gui/plate_search.lua L398](../modules/gui/plate_search.lua#L398) | [ui_settings](../tests/ui_settings.lua) |
| 102 | global.force_region | regionFont | [modules/ui/cooldowns.lua L27](../modules/ui/cooldowns.lua#L27) | [plate_combat](../tests/plate_combat.lua) |
| 103 | gui.reloadmarker | reloadMarker | [modules/gui/plate_search.lua L41](../modules/gui/plate_search.lua#L41) | [ui_settings](../tests/ui_settings.lua) |
| 104 | gui.showdisabled | showUnsupported | [modules/gui/plate_search.lua L388](../modules/gui/plate_search.lua#L388) | [ui_settings](../tests/ui_settings.lua) |
| 105 | nameplates.use_unitfonts | useUnitFont | [data/plate_settings.lua L205](../data/plate_settings.lua#L205) | [plate_render](../tests/plate_render.lua) |
| 106 | nameplates.friendclassnamec | friendlyNameClass | [modules/unit/plate_render.lua L328](../modules/unit/plate_render.lua#L328) | [plate_render](../tests/plate_render.lua) |
| 107 | nameplates.showguildname | guildName | [modules/unit/plate_render.lua L212](../modules/unit/plate_render.lua#L212) | [plate_render](../tests/plate_render.lua) |
| 扩展 | DFUI | useSharedTimers | [modules/ui/cooldowns.lua L101](../modules/ui/cooldowns.lua#L101) | [native](../tests/native.lua) |
| 扩展 | DFUI | rightAttack | [modules/unit/plate_render.lua L74](../modules/unit/plate_render.lua#L74) | [plate_render](../tests/plate_render.lua) |
| 透明度 | appearance.border.background | backgroundColorAlpha | [modules/unit/plate_render.lua L304](../modules/unit/plate_render.lua#L304) | [plate_render](../tests/plate_render.lua) |
| 透明度 | appearance.border.color | borderColorAlpha | [modules/unit/plate_render.lua L315](../modules/unit/plate_render.lua#L315) | [plate_render](../tests/plate_render.lua) |
| 透明度 | nameplates.glowcolor | glowColorAlpha | [modules/unit/plate_render.lua L306](../modules/unit/plate_render.lua#L306) | [plate_render](../tests/plate_render.lua) |
| 透明度 | nameplates.highlightcolor | highlightColorAlpha | [modules/unit/plate_render.lua L313](../modules/unit/plate_render.lua#L313) | [plate_render](../tests/plate_render.lua) |
| 透明度 | nameplates.combatthreat | onMeColorAlpha | [modules/unit/plate_combat.lua L35](../modules/unit/plate_combat.lua#L35) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | nameplates.combatnothreat | onOtherColorAlpha | [modules/unit/plate_combat.lua L35](../modules/unit/plate_combat.lua#L35) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | nameplates.combatstun | noTargetColorAlpha | [modules/unit/plate_combat.lua L35](../modules/unit/plate_combat.lua#L35) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | nameplates.combatcasting | castingColorAlpha | [modules/unit/plate_combat.lua L35](../modules/unit/plate_combat.lua#L35) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | appearance.cd.lowcolor | timerLowAlpha | [modules/ui/cooldowns.lua L32](../modules/ui/cooldowns.lua#L32) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | appearance.cd.normalcolor | timerSecondsAlpha | [modules/ui/cooldowns.lua L32](../modules/ui/cooldowns.lua#L32) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | appearance.cd.minutecolor | timerMinutesAlpha | [modules/ui/cooldowns.lua L32](../modules/ui/cooldowns.lua#L32) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | appearance.cd.hourcolor | timerHoursAlpha | [modules/ui/cooldowns.lua L32](../modules/ui/cooldowns.lua#L32) | [plate_combat](../tests/plate_combat.lua) |
| 透明度 | appearance.cd.daycolor | timerDaysAlpha | [modules/ui/cooldowns.lua L32](../modules/ui/cooldowns.lua#L32) | [plate_combat](../tests/plate_combat.lua) |
| 主窗口 | Nameplates | enabled | [libs/libhealth.lua L161](../libs/libhealth.lua#L161) | [plate_combat](../tests/plate_combat.lua) |
| 主窗口 | Nameplates | renderMode | [libs/libhealth.lua L161](../libs/libhealth.lua#L161) | [plate_combat](../tests/plate_combat.lua) |
| 主窗口 | Nameplates | classColor | [modules/unit/plate_render.lua L318](../modules/unit/plate_render.lua#L318) | [plate_render](../tests/plate_render.lua) |
| 主窗口 | Nameplates | matchScale | [modules/unit/plate_render.lua L408](../modules/unit/plate_render.lua#L408) | [plate_render](../tests/plate_render.lua) |

## 编辑器回归

详情页嵌入主窗口并使用同一预览。覆盖 109 项定位、当前页可见行与页脚边界、返回滚动位置、切页退出、从关闭状态打开、隐藏的 SuperWoW 项、字号 64 和语言切换。下拉菜单显示翻译，写入稳定的原始值。

## 依赖与差异

- 隔离运行目录只保留 DFUI。旧插件名仍用于只读迁移、旧资源路径解码、冲突检测、治疗广播去重和许可说明。没有加载原插件模块、调用旧设置窗口、要求外部媒体或回写旧配置。原插件同时启用时可能触发让位，单装核查应停用同类插件。
- 保留 DFUI 自有设置、样式、命令和缓存。原插件的窗口、通用命令别名及早期 SuperWoW 客户端全局补丁未整体移植。SuperWoW 的 GUID、施法、战斗文字和 Turtle 数据按 DFUI 对应模块处理。原版同名单位有歧义时不强行绑定。
- 待实机验证的项目包括真实分辨率和中文字体、点击及转镜、多人同时施法、40 人团队、重登持久化和客户端扩展版本。离线测试不构成全部行为等价的结论。

## 复现

在插件根目录依次运行以下命令。前两项需要同级原插件仓库。最后一项在临时目录单装 DFUI。

~~~powershell
python -B tests/audit_tweaks.py ../../../_tmp/dfui-native-tests/lua50.exe
python -B tests/audit_replacement.py ../../../_tmp/dfui-native-tests/lua50.exe
python -B tests/run_native.py ../../../_tmp/dfui-native-tests/lua50.exe
~~~
