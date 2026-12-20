# ShaguTweaks 与 Extras 原版核查

2026-12-13　按 Git 固定提交离线核查。未操作客户端和真实存档。

下表记录当时的默认值。后续团队框架调整后，DFUI 新档的第 52 项「显示小队标题」默认为开。第 50、59 项仍默认开启，第 51 项默认关闭。迁移和回归范围见[团队显示默认值](interaction-modes.md#团队显示默认值)。

## 结论

原版 60 项均有 DFUI 映射。ShaguTweaks 和 Extras 的新档默认值、无法一一对应的组合项及高级参数均沿用当前 DFUI。下表的 9 项主值差异和 9 项组合映射已确认保留，不列为缺陷。主值相符只说明默认值经转换后相同，功能与交互仍需独立验证。此约定不改变 ShaguPlates 完整模式的验收标准。

| 原版来源 | Git 提交 | 登记项 | 主值相符 | 主值不同 | 组合项 |
|---|---|---:|---:|---:|---:|
| ShaguTweaks | 7d670218a9b1e0a6a9a9062c0f458508398f2e48 | 35 | 28 | 2 | 5 |
| ShaguTweaks-extras | e5140e52fb974e29d554a0c8867f317d24c5285d | 25 | 14 | 7 | 4 |

- 现有清单编号 55 来自本地 Extras 的 raid-buff-indicators.lua，DFUI 已移植且默认打开。另有本地调试文件 debug-buffs.lua，不注册功能开关。两者均未计入原版。主插件的 custom.lua 在注册前直接返回。
- 普通环境注册 58 项，模拟 Turtle WoW 与 SuperWoW 环境后注册 60 项。8 种语言下分别检查了原版注册标题、默认值及旧开关 0 和 1 的读取。注册核查不启用模块。独立进程另行启用原版 18、20、23、27、34、47、48、49、54、56、57 和本地 55，与 DFUI 单装比对选定分支。
- 主值不同的 9 项中，23、24、37、43、47 在 DFUI 迁移时要求单独确认。60 的原版开关还依赖 35，不能仅凭显示背包按钮判断实际画面。
- 组合项沿用 DFUI 迁移代码的分类，无法由一个布尔值完整描述。表中显示对应主键的实际初始值。

## 确认的功能与界面差异

- 原版使用 AdvancedSettingsGUI 和 /st、/stweaks、/shagutweaks。DFUI 在 /dfui 中分散配置，另有迁移与恢复页面。现有映射不能证明原版命令或窗口已移植。
- 05 原版隐藏小地图缩放按钮和日月指示器，DFUI 默认显示缩放按钮。15 原版用 Ctrl+Shift 移动玩家和目标框，DFUI 还需按 Alt。
- 06 缩放和 13 职业色由两个模式共享。14 是基础模式施法条开关，完整模式使用独立的施法条设置。
- 32 原版忽略总时长小于 2 秒的冷却。DFUI 通用冷却还按剩余时长隐藏数字，新档阈值为 1.5 秒。DFUI 完整姓名板单独计时。开启共享样式后，默认按钮和外部按钮遵循总时长阈值。
- 49 两端默认关闭时间戳。启用后的时间格式、颜色有差别。60 和 61 在原版依赖精简动作条，DFUI 使用独立背包和微型菜单配置。

## 逐项映射

序号沿用 DFUI 的 [验收清单](native-acceptance.md)。原版列取自干净提交，主键为 DFUI 映射列的第一个键。

| ID | 功能 | 原版文件 | 原版默认 | DFUI 映射 | DFUI 主键默认 | 对照 |
|---|---|---|---|---|---|---|
| 01 | 黑暗风格UI | mods/dark-ui-elements.lua | 关 | Ui.darkFrames | 关 | 主值相符 |
| 02 | 装备比较 | mods/equip-compare.lua | 开 | ItemCompare.enableItemCompare | 开 | 主值相符 |
| 03 | 小地图时钟 | mods/minimap-clock.lua | 开 | Map.mapTime | 开 | 主值相符 |
| 04 | 方形小地图 | mods/minimap-square.lua | 关 | Map.mapSquare | 关 | 主值相符 |
| 05 | 小地图增强 | mods/minimap-tweaks.lua | 开 | Map.showZoom + Map.showSunMoon | 开 | 组合项 |
| 06 | 姓名板缩放 | mods/nameplate-scale.lua | 开 | Nameplates.matchScale | 开 | 主值相符 |
| 07 | 售卖垃圾物品 | mods/sell-junk.lua | 开 | Items.sellJunkButton | 开 | 主值相符 |
| 08 | 单位框架职业着色 | mods/unitframes-classcolor.lua | 关 | Colors.unitNameClass | 关 | 主值相符 |
| 09 | 售卖价格 | mods/vendor-values.lua | 开 | Items.vendorPrice | 开 | 主值相符 |
| 10 | 世界地图显示坐标 | mods/worldmap-coordinates.lua | 开 | WorldMap.coordinates | 开 | 主值相符 |
| 11 | 世界地图窗口 | mods/worldmap-window.lua | 开 | WorldMap.windowed | 开 | 主值相符 |
| 12 | 蓝色萨满职业颜色 | mods/blue-shaman.lua | 开 | Colors.colorShaman | 0.14,0.35,1 | 主值相符 |
| 13 | 姓名板职业着色 | mods/nameplate-classcolor.lua | 开 | Nameplates.classColor | 开 | 主值相符 |
| 14 | 姓名板施法条 | mods/nameplate-castbar.lua | 开 | Nameplates.castbar | 开 | 主值相符 |
| 15 | 头像框架可移动 | mods/move-unitframes.lua | 开 | Frames.enabled | 开 | 组合项 |
| 16 | 敌对目标施法条 | mods/target-castbar.lua | 开 | TargetCast.enabled + TargetCast.showBar | 开 | 主值相符 |
| 17 | Debuff计时 | mods/target-debufftimer.lua | 开 | Auras.targetShowDebuffTimer | 开 | 主值相符 |
| 18 | 显示职业颜色 | mods/social-colors.lua | 开 | Chat.playerColors | 开 | 主值相符 |
| 19 | 物品品质边框着色 | mods/item-colors.lua | 开 | Items.qualityBorders | 开 | 主值相符 |
| 20 | 聊天超链接 | mods/chat-links.lua | 开 | Chat.richLinks + Chat.chatURLDetect | 开 | 主值相符 |
| 21 | 显示预估生命值 | mods/health-numbers.lua | 开 | Target.textShow + Player.textShow + Mini.miniTextShow | 开 | 组合项 |
| 22 | 单位框架血条颜色 | mods/health-color.lua | 关 | Colors.statusTextMode | 原样 | 主值相符 |
| 23 | 自动下坐骑 | mods/auto-dismount.lua | 开 | Assist.autoDismount + Assist.autoStand | 关 | 主值不同 |
| 24 | 自动切换姿态 | mods/auto-stance.lua | 开 | Assist.autoStance | 关 | 主值不同 |
| 25 | 提示框详情 | mods/tooltip-details.lua | 开 | Tooltip.unitDetails | 开 | 主值相符 |
| 26 | 隐藏LUA错误 | mods/hide-errors.lua | 关 | Errors.hideErrors | 关 | 主值相符 |
| 27 | 聊天增强 | mods/chat-tweaks.lua | 开 | Chat.shortcuts | 开 | 主值相符 |
| 28 | 隐藏动作条狮鹫 | mods/hide-gryphons.lua | 关 | Bars.showGryphoon | 开 | 主值相符 |
| 29 | 世界地图职业着色 | mods/worldmap-colors.lua | 开 | WorldMap.memberColors | 开 | 主值相符 |
| 30 | 单位框架大生命文本 | mods/unitframes-bighealth.lua | 关 | Player.enabled + Target.enabled | 开 | 组合项 |
| 31 | 单位框架职业图标头像 | mods/unitframes-classportrait.lua | 关 | Player.classPortrait | 关 | 主值相符 |
| 32 | 冷却倒计时 | mods/cooldown-numbers.lua | 开 | Cooldowns.showText | 开 | 主值相符 |
| 33 | 乌龟服兼容修改 | mods/turtle-wow.lua | 开 | Ui.turtleAdjustments | 开 | 主值相符 |
| 34 | SuperWoW兼容 | mods/superwow.lua | 开 | SuperWoW.castTracking | 开 | 主值相符 |
| 35 | 减少动作条大小 | mods/reduced-actionbar.lua | 关 | Bars.enabled | 开 | 组合项 |
| 36 | 宏图标 | mods/macro-icons.lua | 开 | Bars.macroIcons | 开 | 主值相符 |
| 37 | 宏增强 | mods/macro-tweaks.lua | 开 | MacroTools.commands | 关 | 主值不同 |
| 38 | 龙飞版鹰身人 | mods/actionbar-df-gryphon.lua | 关 | Bars.altGryphoon | 关 | 组合项 |
| 39 | 居中垂直动作条 | mods/actionbar-right-center.lua | 关 | Frames.enabled + Bars.enabled | 开 | 组合项 |
| 40 | 材料计数 | mods/actionbar-reagents.lua | 关 | Bars.reagentCount | 开 | 主值不同 |
| 41 | 浮动动作条 | mods/actionbar-float.lua | 关 | Bars.mainBarBG + Bars.showGryphoon | 开 | 组合项 |
| 42 | 显示能量回复 | mods/unitframe-energytick.lua | 关 | Player.energyTick | 开 | 主值不同 |
| 43 | 背包物品点击 | mods/bag-item-click.lua | 开 | Items.bagRightClick | 关 | 主值不同 |
| 44 | 背包搜索栏 | mods/bag-search.lua | 开 | Items.bagSearch | 开 | 主值相符 |
| 45 | 显示未探索地图 | mods/worldmap-reveal.lua | 开 | WorldMap.reveal + WorldMap.markers | 关 | 主值不同 |
| 46 | 居中文本输入框 | mods/chat-input-center.lua | 关 | Chat.centerInput | 关 | 主值相符 |
| 47 | 聊天记录 | mods/chat-history.lua | 开 | Chat.history | 关 | 主值不同 |
| 48 | 启用文字阴影 | mods/chat-text-shadow.lua | 关 | Chat.outline | 关 | 主值相符 |
| 49 | 聊天时间戳 | mods/chat-timestamps.lua | 关 | Chat.chatTimestamps + Chat.timestampFormat | 关 | 主值相符 |
| 50 | 启用团队框架 | mods/raid.lua | 开 | Raid.enabled | 开 | 主值相符 |
| 51 | 用作队伍框架 | mods/raid-party.lua | 关 | Raid.partyMode | 关 | 主值相符 |
| 52 | 显示分组标题 | mods/raid-group-header.lua | 关 | Raid.headers | 关 | 主值相符 |
| 53 | 显示战斗反馈 | mods/raid-combat-feedback.lua | 开 | Raid.feedback | 开 | 主值相符 |
| 54 | 显示驱散指示器 | mods/raid-dispel-indicators.lua | 开 | Raid.dispel | 开 | 主值相符 |
| 55 | 显示增益指示器 | 本地扩展 | — | Raid.buffs | 开 | 本地扩展 |
| 56 | 显示仇恨指示器 | mods/raid-aggro-indicator.lua | 开 | Raid.aggro | 开 | 主值相符 |
| 57 | 显示治疗预测 | mods/raid-healing-predictions.lua | 开 | Raid.prediction | 开 | 主值相符 |
| 58 | 使用紧凑布局 | mods/raid-compact-layout.lua | 关 | Raid.compact | 关 | 主值相符 |
| 59 | 隐藏队伍框架 | mods/raid-hide-party.lua | 开 | Raid.hideParty | 开 | 主值相符 |
| 60 | 显示背包 | mods/reduced-actionbar-bags.lua | 关 | Bags.showBags | 开 | 主值不同 |
| 61 | 显示微型菜单 | mods/reduced-actionbar-micromenu.lua | 关 | Micro.enabled | 开 | 组合项 |

## 12 个高级参数

原版 mod.config 供对照，验收以 DFUI 新档为准。原版颜色含透明度，DFUI 颜色表为 RGB。通用冷却阈值沿用 DFUI 的 1.5 秒，见第 32 项说明。

| 原版参数 | 初始值 | DFUI 参数 | 初始值 |
|---|---|---|---|
| chat.timestamp.bracket | [] | Chat.timestampBrackets | [] |
| chat.timestamp.color | 0.8,0.8,0.8,1 | Chat.chatTimestampColor | 0.41,0.8,0.94 |
| chat.timestamp.format | 24 | Chat.timestampFormat | 时分 |
| darkmode.color | 0.3,0.3,0.3,0.9 | Ui.darkTint | 0.3,0.3,0.3 |
| dragonfly.gryphon | retail | Bars.altGryphoon | false |
| map.reveal.marker | on | WorldMap.markers | true |
| panelbag.scale | 1 | Bags.bagScale | 1.5 |
| panelmicro.scale | 1 | Micro.microScale | 0.85 |
| raid.height | 32 | Raid.height | 32 |
| raid.rows | 10 | Raid.rows | 10 |
| raid.scale | 1 | Raid.scale | 1 |
| raid.width | 64 | Raid.width | 64 |

## 核查边界

从固定提交重新构建并比对两份施法数据、地图覆盖数据、商人价格、两张地图图标和两份许可。本地第 55 项的数据文件单独比对，未计入原版。

复现命令为 python -B tests/audit_tweaks.py ../../../_tmp/dfui-native-tests/lua50.exe。需要同级两个插件的 Git 对象和当前版本构建脚本引用的本地第 55 项源文件。

[注册核查](../tests/tweaks_probe.lua) 只在临时目录使用原版副本，DFUI 新档在内存中创建。现有 [原生回归](../tests/run_native.py) 核查的是本地 61 项及各模块独立用例。未做双端比对的分支、真实画面、40 人团队和交易仍待游戏内验证。
