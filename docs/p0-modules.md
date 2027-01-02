# DFUI 模块依赖与战斗风险

每个入口对应一条 NewMod 注册。数字是启动优先级，依赖列包含共享能力和可选联动，不能据此要求玩家同时开启所有模块。风险列给出检查对象，实测结果另见[验收记录](p0-acceptance.md)。

运行 [run_p0.py](../tests/run_p0.py) 可生成逐文件、逐模块的 inventory.md 与 inventory.json。工具复核入口名、优先级、源文件归属、两份加载清单、辅助子项和动态日志。新增入口或文件要同步更新本表。

## 模块入口

| 模块 | 入口 | 优先级 | 依赖与可选联动 | 风险与复核点 |
|---|---|---|---|---|
| Player | [unit/player.lua](../modules/unit/player.lua) | 1 | PlayerFrame、原生战斗与休息状态、公共血条、HealPredict 与 Shield 的挂点、可选仇恨等级 | C2 S4 · 满血隐藏与血条共用生命状态，死亡、灵魂、复活立即刷新。检查战斗与休息特效停用、仇恨接口缺失、事件注册失败和异常恢复。 |
| Target | [unit/target.lua](../modules/unit/target.lua) | 1 | TargetFrame、真实单位解析、libhealth、目标预读层 | C1 C2 · 换人、失去目标、离线及死亡清旧预读，重新绑定先画当前血量。同血同上限也要复核身份。 |
| Mini | [unit/mini.lua](../modules/unit/mini.lua) | 1 | 小队、宠物、目标的目标、libunitscan、Raid 接管和预测层 | C2 C4 · 身份变化撤预读，单人重画。职责接口失败只撤图标，不阻断生命刷新。折叠、退团后查原生队伍和头像点击。 |
| Focus | [unit/focus.lua](../modules/unit/focus.lua) | 1 | UnitExists、队伍映射、焦点快捷键、预测层 | C1 C3 · 只在绑定期间监听。血量、光环和队伍变动即时处理，0.2 秒轮询兜底。无身份依据时不盲选。 |
| Dispel | [unit/dispel.lua](../modules/unit/dispel.lua) | 2 | libspell、libunitscan、法术书、减益提示与团队施法分派，兼容无增强的客户端 | C1 C4 · 按键或点击时重读名单和同一目标的全部减益，复核保护规则、身份、距离和已学法术。手动点击不跟随排序换人。 |
| Raid | [unit/raid.lua](../modules/unit/raid.lua) | 1 | raidindicators、libunitscan、Mini、Auras、HealPredict、可选的 libdebuff 与 libpredict、Clique、SuperWoW | C1 C4 · 同名候选按当前单位复核，宠物换绑先撤旧点击和菜单。按下、松开和插件回调后复验。法术书查询和已启用的预读、减益检查都先完成，再复核绑定、施法能力和目标，含鼠标指向。施法前不再重复读技能或查询受法者。先选技能再点团队格时，预读也在最后一次身份确认前查完。检查鼠标持物后，再核对当前成员并决定交付或选人。绑定损坏、Clique 或指定单位施法异常时阻止后续选人。外部已接管时不建第二套。 |
| Auras | [unit/auras.lua](../modules/unit/auras.lua) | 2 | libdebuff、原生目标与小队光环、可选增强事件 | C3 M4 · 与姓名板共享减益跟踪。目标换绑清倒计时，瞬驱和重施分别验证。缺少日志时长时保留未知状态。 |
| PVPIcon | [unit/pvp.lua](../modules/unit/pvp.lua) | 1 | 原生 PvP 标识与单位框、可选计时接口、系统确认消息 | C1 C2 M2 · 复核玩家和目标的单位别名。中立阵营不猜归属。过图停止倒计时，接口异常隐藏计时，事件不可用时只按确认消息估算。 |
| HealPredict | [unit/healpredict.lua](../modules/unit/healpredict.lua) | 2 | libpredict、ResolveToTrueUnit、predictBars、Raid | C1 C3 M2 · 启用才启动 libpredict。新预读合并到下一绘制帧，取消立即更新受影响的单位。已知成员的槽位与姓名不符时重建映射，重新检查死亡、换宠、掉线和迟到消息。外部 HealComm 后加载时停本地发送，保留其他成员预读，单绘制器出错后继续分发。 |
| Shield | [unit/shield.lua](../modules/unit/shield.lua) | 2 | libabsorb、玩家血条、libcast、可选增强事件 | C2 C3 M2 · 关闭 Player 时不启动吸收采集。死亡和离开地图清空，等待复活时临时监听 UNIT_HEALTH、UNIT_FLAGS，恢复或过图立即退订。一次光环更新前发生多次同名施法时按最近一次明确归属校准。吸收估算仍受光环、战斗日志和增强事件可见性限制。 |
| Cast | [cast/cast.lua](../modules/cast/cast.lua) | 1 | CastingBarFrame、法术图标、公共施法工具、可选 libpredict 输入状态 | C3 S4 · 创建成功后交接原生事件，失败恢复原条。引导、短读条和退条按同一时钟绘制。预读已观察施法输入时区分连按被拒和本次读条失败，不额外安装钩子。死亡和离开地图清除当前条。 |
| TargetCast | [cast/targetcast.lua](../modules/cast/targetcast.lua) | 25 | libcast、libunitscan、TargetFrame、可选光环锚点 | C1 C3 · 独立于 Cast。离开旧目标后隔离名字估算，GUID 证据另管。普通端同名施法仍可能无法区分。 |
| Nameplates | [unit/nameplates.lua](../modules/unit/nameplates.lua) | 26 | libnameplate、libunitscan、libcast、libdebuff、样式宿主、Assist | C1 C3 M4 · 主开关和渲染模式等重载，子选项即时生效。持续核对外部接管，退订保留其他使用者。施法、血量和光环事件在下一帧复核对应板。复用时清状态，按下后换板须阻止旧点击。普通端无唯一身份时保守隐藏。 |
| Meter | [meter/main.lua](../modules/meter/main.lua) | 2 | 分段模型、日志、窗口、UDTS v4、可选 TWThreat | C4 S3 · 关闭并重载后停专属日志和查询。隐藏窗口可保留统计。切换和死亡即时清空，首绘前复核身份。重复回包不能证明新请求已完成，跨目标隔离见[协议边界](combat-meter.md)。 |
| Ui | [ui/ui.lua](../modules/ui/ui.lua) | 5 | 低血边框、原生布局、姓名板显隐、QuestWatchFrame、可选 pfQuest 和通用窗口 | C2 M3 M4 · 事件内保存帧内最低血量，绘制时处理警示。死亡或关闭时撤销。原生窗口和姓名板可见性属于独立设置。核对原生任务行的透明度、第三方追踪栏接管和恢复。 |
| Assist | [assist/core.lua](../modules/assist/core.lua) | 20 | 独立分发器、子功能、LootRoll、Inventory、可选 pfQuest | C2 M2 S4 · 28 项逐一开关。分发器随启用项调整事件与刷新，换档撤销待办。快速标记关窗退订。卖灰两个入口均停用时停止监听，背包变化仅在商人会话期间接收。 |
| Bars | [bars/bars.lua](../modules/bars/bars.lua) | 1 | 原生动作按钮、快捷键文字、动作槽与独立方案 | M3 S2 · 快捷键文字先走原函数，仅更新自有标签。天赋自动加载跟随动作条，手动 /abp 独立。 |
| RangeIndicator | [bars/range.lua](../modules/bars/range.lua) | 1 | 原生动作按钮与距离 API | M3 · 仅负责距离提示，不接管原生快捷键文字。关 Bars 时仍检查原生刷新和改键。 |
| ComboPoints | [ui/combopoints.lua](../modules/ui/combopoints.lua) | 1 | 原生连击点与目标事件 | C1 · 快速换目标、变形和无目标时不应残留上一目标点数。 |
| PersonalResource | [unit/personalresource.lua](../modules/unit/personalresource.lua) | 2 | libunitscan、玩家生命与资源事件，可选独立连击点和资源配色 | C1 · 切目标、变形、死亡复活和进脱战即时刷新。内嵌点数消失时恢复独立条。 |
| Cooldowns | [ui/cooldowns.lua](../modules/ui/cooldowns.lua) | 5 | 原生冷却接口、按钮与外部冷却显示 | C3 M4 · 核对多来源冷却、隐藏与复用图标、关模块后第三方数字显示。 |
| MacroTools | [bars/macrotools.lua](../modules/bars/macrotools.lua) | 22 | 聊天发送入口、宏和 Tweaks 开关 | M4 S4 · 确认包装只执行一次，关模块后原始发送参数与返回值正常。 |
| Bags | [bags/bags.lua](../modules/bags/bags.lua) | 1 | Inventory、Bank、Items、Bagshui、Assist | S4 M3 M4 · Bagshui 接管时让出容器，角色保护表不可信时保留原生窗口。手动出售和辅助卖灰独立核对保护。底部按钮只设置自己的数字层级，保留共用计数函数与原有悬停行为。 |
| Bank | [panels/bank.lua](../modules/panels/bank.lua) | 5 | BankFrame、Inventory 合并银行 | S4 M3 · 模块与合并选项分开测，检查无法扫描、关闭和再开时鼠标、缩放及透明度。 |
| Items | [bags/items.lua](../modules/bags/items.lua) | 22 | 原生容器、提示、Inventory 与物品价格 | M2 S4 · 独立于背包外观。查外部背包、库存记录、点击包装和物品缓存未就绪。 |
| Loot | [loot/loot.lua](../modules/loot/loot.lua) | 1 | LootFrame、roll 生命周期、Assist 自动投骰 | S4 M2 · 按轮次对象防重。验证关拾取框后独立投骰、同 ID 复用与重复确认。 |
| Tooltip | [ui/tooltip.lua](../modules/ui/tooltip.lua) | 1 | GameTooltip、单位和物品提示 | M3 · 切目标和指向、关模块及第三方提示共存时查锚点与旧内容。 |
| ItemCompare | [ui/itemcompare.lua](../modules/ui/itemcompare.lua) | 5 | ItemInfo、装备、Inventory、比较快捷键 | M4 S4 · 局部补齐缺词，避免写入 INVTYPE 全局。戒指、双武器、缺失槽位与松开 Shift 清对比。 |
| Map | [map/map.lua](../modules/map/map.lua) | 1 | 小地图、按钮与寻路 | M3 · 地图切换、关闭小地图后核对原生按钮、缩放及导航标记。 |
| WorldMap | [map/worldmap.lua](../modules/map/worldmap.lua) | 6 | 原生地图、MapQuestCompat、任务侧栏、pfQuest 可选 | M4 S4 · 缺少任务库仍应打开地图。地图和追踪栏共享任务操作，放弃或共享前复核选中行与任务身份。检查标记重复、缩放及原生返回。 |
| Collector | [map/collect.lua](../modules/map/collect.lua) | 1 | 小地图插件按钮与显示顺序 | M3 · 延迟加载按钮，关闭后核对归位与点击区域。 |
| Chat | [chat/chat.lua](../modules/chat/chat.lua) | 1 | 原生聊天、ChatDock、聊天记录、链接 | M2 S2 · 关整个模块后保留历史。明确关闭历史选项才清除。坏窗口单独恢复，最近 30 条有界。 |
| Micro | [micro/micro.lua](../modules/micro/micro.lua) | 1 | 原生微型菜单、扩展面板 | M3 · 检查缺扩展与延迟加载、关闭后原生入口及按键。 |
| Xprep | [xprep/xprep.lua](../modules/xprep/xprep.lua) | 1 | 经验、任务日志只读奖励、声望及原生主菜单条 | M3 · 和 Bars 分开关，核对满级、经验及声望追踪恢复。交付预测在战斗中失效时撤除，脱战后补读。 |
| KeyBinding | [panels/keybinding.lua](../modules/panels/keybinding.lua) | 5 | 原生绑定集合、交互锁 | S2 S4 · 保留保存前所有权复核与失败回滚。验账号及角色两套绑定重登。 |
| Character | [panels/character.lua](../modules/panels/character.lua) | 5 | 纸娃娃、装备栏、ItemInfo、物品切换 | S2 S4 · 不重用宏 ID。异常套装保留原档并暂停套装操作。更换中途检查格子与装备是否变化。 |
| Inspect | [panels/inspect.lua](../modules/panels/inspect.lua) | 5 | 原生观察、天赋与荣誉、可选扩展面板 | C1 M4 · 快速换人时旧观察响应不能写回新对象。 |
| DressUp | [panels/dressup.lua](../modules/panels/dressup.lua) | 5 | 试衣间、原生模型和物品入口 | M3 · 核对修改点击、关闭后焦点和原生重开。 |
| Talents | [ui/talents.lua](../modules/ui/talents.lua) | 1 | 天赋窗口、微型菜单及技能点 | S2 M3 · 切方案、缺资源或战斗打开，核对原生按钮和天赋确认。 |
| SpellBook | [panels/spellbook.lua](../modules/panels/spellbook.lua) | 5 | 法术书、Trainer 数据、职业书、Raid 绑定入口 | C4 M4 · 检查等级变化、拖拽和修饰键，关法术书时验证原生与绑定路径。 |
| Macros | [panels/macro.lua](../modules/panels/macro.lua) | 5 | 原生宏窗口、宏按钮 | M3 · 关模块后检查原生编辑、保存、拖放及聊天插入。 |
| Merchant | [panels/merchant.lua](../modules/panels/merchant.lua) | 5 | 商人窗口、Assist 卖灰与修理 | S4 · 皮肤与自动行为分别验证，关窗、页签切换、锁格后停止。 |
| Trade | [panels/trade.lua](../modules/panels/trade.lua) | 5 | 原生交易更新、双方物品和确认按钮 | S4 · 保留原生确认。测替换物品、附魔槽、金钱变化和撤销。 |
| Mail | [panels/mail.lua](../modules/panels/mail.lua) | 5 | 收件列表、批量发件、附件及 OpenMail | S4 · 重排、锁格、超时、COD、附件替换、回执乱序与异常中止。发送前复核收件人、价格和附件。 |
| OpenMail | [panels/openmail.lua](../modules/panels/openmail.lua) | 5 | 读信窗口、原生附件操作与 Mail | S4 · 单开、组合关闭时核对失效附件与修饰键，禁止误领。 |
| ItemText | [panels/itemtext.lua](../modules/panels/itemtext.lua) | 5 | 原生物品文本窗口 | M3 · 关窗后检查翻页、鼠标区域与原生恢复。 |
| QuestLog | [panels/questlog.lua](../modules/panels/questlog.lua) | 5 | 任务列表、地图任务适配和奖励 | M4 · 缺 pfQuest、日志重排、共享和放弃任务时核对任务身份。 |
| QuestLogXP | [panels/questlog_xp.lua](../modules/panels/questlog_xp.lua) | 6 | 任务经验数据、任务日志 | M2 · 独立关闭日志皮肤和缺少 pfQuest 时查经验显示与重复附加。 |
| QuestDialog | [panels/questframe.lua](../modules/panels/questframe.lua) | 5 | 任务 NPC、奖励、公共任务皮肤 | S4 · 同 NPC 多任务和自动交接组合核对任务、奖励及确认。 |
| Gossip | [panels/gossip.lua](../modules/panels/gossip.lua) | 5 | NPC 对话、任务入口及天赋装置 | S4 · 对话刷新、选择变化时不沿用旧行，原生恢复与自动选择分测。 |
| Taxi | [panels/taxi.lua](../modules/panels/taxi.lua) | 5 | 原生飞行路线 | M3 · 核对费用、航点点击、关闭恢复。 |
| TradeSkill | [panels/tradeskill.lua](../modules/panels/tradeskill.lua) | 5 | 专业配方、材料及追踪器 | S4 · 筛选或材料变化后复核制造对象，关面板不遗留不可见点击区。 |
| Trainer | [panels/trainer.lua](../modules/panels/trainer.lua) | 5 | 训练师、技能缓存和法术书 | S2 M2 · 训练师皮肤与法术书共享训练数据分开启动。关闭一方时另一方保留依赖。核对购买对象。 |
| Social | [panels/social.lua](../modules/panels/social.lua) | 5 | 名单、单位弹出菜单、职业色与公会 | C1 M4 · 列表重排和菜单目标需一致，核对第三方菜单链。 |
| GuildRegistrar | [panels/guild_registrar.lua](../modules/panels/guild_registrar.lua) | 5 | 公会登记窗口 | S4 · 查费用、确认、取消及重开。 |
| Petition | [panels/petition.lua](../modules/panels/petition.lua) | 5 | 签名与公会申请窗口 | S4 · 对象变化时不得复用旧确认。 |
| Tabard | [panels/tabard.lua](../modules/panels/tabard.lua) | 5 | 公会徽章预览与购买 | M3 · 核对预览、确认及原生恢复。 |
| Battlegrounds | [panels/battlegrounds.lua](../modules/panels/battlegrounds.lua) | 5 | 战场窗口、排队与计分界面 | C4 M4 · 进入和退出战场时核对队列、分数、阵营和原生入口。 |
| Help | [panels/help.lua](../modules/panels/help.lua) | 5 | 帮助面板 | M3 · 核对原生入口、关闭按键和鼠标区域。 |
| Scrollbar | [panels/scrollbar.lua](../modules/panels/scrollbar.lua) | 6 | 原生滚动条与延迟加载面板 | M4 · 验证滑块、滚轮无双重执行及外部皮肤。 |
| Colors | [ui/colors.lua](../modules/ui/colors.lua) | 1 | 职业、资源色、原生着色与设置回调 | M2 · 关闭后避免残留着色或错误复用上一成员颜色。 |
| Frames | [frames/frames.lua](../modules/frames/frames.lua) | 2 | HUD 编辑、布局存档、预览和交互锁 | C4 S2 · 战斗强退编辑与重排同时发生时恢复真实单位，预览不可施法。 |
| Errors | [ui/errorHandler.lua](../modules/ui/errorHandler.lua) | 1 | 错误显示设置、独立的 core/error | S4 · 开启后才接管错误处理，坏条目隔离。公共回调和模块初始化的错误隔离仍独立生效。 |
| Menu | [menu/menu.lua](../modules/menu/menu.lua) | 1 | 游戏菜单与面板打开函数 | M3 · 核对原生 Esc、返回、设置入口和其他面板。 |
| Addons | [menu/addons.lua](../modules/menu/addons.lua) | 1 | 插件管理面板、插件状态 | M3 · 关菜单和关管理面板分测，避免错误启停。 |
| UpdateNotifier | [track/track.lua](../modules/track/track.lua) | 1 | 进入世界后的一次计时、日期与脱战事件 | S2 S3 · 坏日期只修复提醒记录。到期时停止计时，战斗中等脱战再复核，关闭提醒不弹窗。 |
| Gui-base | [gui/base.lua](../modules/gui/base.lua) | 2 | 设置基础窗口与交互状态 | S3 S4 · 计时器跟随窗口显隐。检查错误诊断、快捷入口和鼠标释放。 |
| Gui-elem | [gui/elem.lua](../modules/gui/elem.lua) | 3 | 设置控件、分组与本地化 | M1 · 缺模块或设置键时检查其余页面。 |
| Gui-home | [gui/home.lua](../modules/gui/home.lua) | 3 | 旧设置入口及页面注册 | M1 · 检查入口、返回及失效模块引用。 |
| GUI-Dragonflight | [gui/homeb.lua](../modules/gui/homeb.lua) | 4 | 设置主入口、工作区与快捷命令 | S3 S4 · 首页计时器随可见性停止。首次配置向导和普通设置共享入口，核对战斗中断与返回。 |
| Gui-info | [gui/info.lua](../modules/gui/info.lua) | 5 | 性能与信息展示 | S3 · 计时器跟随信息页可见性，隐藏时无活动刷新。 |
| Gui-bugs | [gui/bugs.lua](../modules/gui/bugs.lua) | 5 | 错误订阅与记录 | S4 · 错误风暴下核对上限、刷新与关闭。 |
| Gui-prof | [gui/prof.lua](../modules/gui/prof.lua) | 4 | 档案管理与导入导出 | S2 · 损坏数据、切换、复制与回滚不污染其他角色。 |
| Gui-mods | [gui/mods.lua](../modules/gui/mods.lua) | 3 | 模块管理、分类和重载 | M2 · 逐项关闭并重载，核对实际驱动与开关一致。 |
| Gui-superwow | [gui/superwow.lua](../modules/gui/superwow.lua) | 3 | 增强能力探测、指向和法术链接 | M4 · 一次性探测完成即停止刷新。增强能力缺失、部分接口不可调用和鼠标指向过期均需回放。 |
| Gui-assist | [gui/assist.lua](../modules/gui/assist.lua) | 3 | Assist 子功能开关 | M2 · 切档、总开关与待执行动作取消。 |

## 共享能力与启停边界

仅启用 Assist、关闭自动普攻时也需要记录普攻起停。玩家可以在攻击中切换辅助开关，姓名板右键也复用该状态。1.12 的 AttackTarget 会反转当前状态，丢失先前的开始事件可能导致玩家停手。被动观察不触发攻击。Assist 与姓名板均关闭并重载后，无对应观察事件。

| 能力 | 生产者与消费者 | 边界 |
|---|---|---|
| 启动与档案 | core/core、first、presets、migration、nameplate_migration、tweaks、compat → 全部入口 | 玩家开关按重载生效。10 个设置入口常驻。角色名称迟到时等到登录，身份未明不写档。首装向导注册登录和脱战恢复，不能把它当成战斗模块泄漏。 |
| 身份与血量 | libunitscan、libguid、libhealth、statusbar、tools → 单位框、姓名板、聊天、提示 | 真实值、估算、百分比和预读分开核对。焦点与鼠标指向不得替代当前目标。单位观察和 /who 共用过期清理，职业信息有效期 10 分钟，另保留已知同名冲突证据。 |
| 掉血余晖 | core/statusbar → 玩家、宠物、目标、焦点等血条 | 逐次写入生命。同一次绘制前，只有起止、量程、样式和淡出时间都一致的已结束段能共用贴图。新段仍可继续延伸。跨帧、复活与换人不沿用旧段。隐藏回收时恢复初始不透明度，下一击在事件内可见。 |
| 玩家死亡先于血量 | libunitscan 的 PlayerLife、PendingDeath → Player、Target、Mini、Focus、Raid、Ui、Assist 安全提醒、Cast、libcast、libpredict | 每个启用者独立保存死亡时的生命值，不要求开启 Player 或启动扫描。相同旧值不能恢复血条或警报。死亡标志到达后交给原始状态判定，复活、灵魂返回、进入世界时重置。若只有血量更新，以变化后的正值作为恢复信号。 |
| 施法与减益 | libcast、libdebuff、libspell → TargetCast、Nameplates、Auras、Shield 等 | 目标条和姓名板按各自显示开关订阅施法跟踪。增强来源取本次登录选项，重新订阅仍核对事件支持。最后一处关闭时清队列、停日志和过期检查，光环与护盾可继续使用共享增强事件。基础姓名板只做缩放时不启动身份扫描，职业着色按需启用。完整姓名板和 Auras 共享减益采集。施法前后核对目标名、可用标识和切换事件，拒绝把旧操作的计时交给同名新怪。焦点只查静态资料。 |
| 职业提示 | Presets、PlayerFrame、角色职业和所选预设 | 独立于玩家头像外观开关。仅为当前职业明确启用的预设创建提示。检查重载、离开地图、切换目标、失效的职业选择和倒计时。 |
| 团队与治疗 | raidindicators、libpredict、HealPredict → Raid、Player、Target、Mini、Focus | 点击施法复核名单与法术等级。减益和预读各自在工作期间提供查询，最后一处停用减益或第三方接替治疗发送时各自撤下。普通端 CastSpellByName 的第二参是自我施法开关，不能传单位。直疗中途失去已确认的有效受法者时取消，群疗以完整名单替换。保留逐人报文兼容。换区期间停止新预读的收发。 |
| 团队可选信息 | UnitPosition、GetReadyCheckStatus、UnitGroupRolesAssigned → Raid、Mini | 扩展失效时分别回退到原生交互距离、无就绪图标、名单职责或无职责。单格预读绘制异常不能打断其他成员的取消。 |
| 增强法术资料 | libcast.SpellInfo → libdebuff、libabsorb、Auras、Shield、目标和姓名板读条 | 读取辅助函数不启用监听。法术名称、图标或等级缺失时仍按已知时长更新和结束读条。扩展接口报错后不缓存错误结果，原生光环增减继续生效。 |
| 背包与交易 | Inventory、ItemInfo、seller、Bank、Merchant、Mail、Trade | 外观与主动操作独立。Bags 关闭后仍须用已有排除名单保护物品。出售提交前再核对槽位和会话，取信中断保留待确认项。无数据的新角色和无法验证的坏档分开处理。 |
| 窗口层级 | panels/paperdoll → 聊天、搜索、社交、背包、专业、拾取等 | 两份清单在模块初始化前提供 SetWindowLayer。聊天链接框与复制窗可同时显示。物品搜索由 Items 管理，Inventory 是公共容器，Bags 单独控制背包。 |
| 原生与其他插件 | compat、libnameplate、Tweaks、MapQuestCompat | 检查 NotGrid、ShaguPlates、Bagshui 与 pfQuest 各自所有权。保留全局的菜单、挑战、商城与目标光环兼容补丁。全关玩家模块仍有设置、命令、绑定和这些公共保护。 |
| 辅助 | Assist 子功能、Nameplates、Items、Loot | 自动普攻与姓名板右键共享攻击状态，手动出售可独立使用，拾取窗口和投骰记录各有生命周期。关闭子选项后已安装的观察钩子仍须检查门控。 |
| 主动命令 | dftex、MacroTools、profiles、Map、iteminfo、Trainer、SpellBook、Raid | 登录时 /wmdump、/wmsize、/use、/equip、/abp、/track、/si、/siteminspect、/trdump、/sbdbg 和 /dfsbtabs 避让已注册的同名命令。/abp 独立于 Bars。/track 和面板诊断跟随对应模块。/dfcast 由玩家明确触发。 |

## 辅助文件归属

同一文件可被多个入口使用。核心、数据、共享库、设置共享、诊断和按键为公共层。表中不重复列出主入口。

| 所属模块或公共层 | 源文件 |
|---|---|
| 核心 | [core/core.lua](../core/core.lua)、[core/fix.lua](../core/fix.lua)、[core/layout.lua](../core/layout.lua)、[core/error.lua](../core/error.lua)、[core/tools.lua](../core/tools.lua)、[core/typography.lua](../core/typography.lua)、[core/statusbar.lua](../core/statusbar.lua)、[core/features.lua](../core/features.lua)、[core/tweaks.lua](../core/tweaks.lua)、[core/nameplate_migration.lua](../core/nameplate_migration.lua)、[core/migration.lua](../core/migration.lua)、[core/compat.lua](../core/compat.lua)、[core/first.lua](../core/first.lua)、[core/presets.lua](../core/presets.lua) |
| 数据 | [data/expedition.lua](../data/expedition.lua)、[data/plate_settings.lua](../data/plate_settings.lua)、[data/tables.lua](../data/tables.lua)、[data/debuffs.lua](../data/debuffs.lua)、[data/shields.lua](../data/shields.lua)、[data/talents_desc.lua](../data/talents_desc.lua)、[data/questxp.lua](../data/questxp.lua)、[data/casts_enUS.lua](../data/casts_enUS.lua)、[data/casts_zhCN.lua](../data/casts_zhCN.lua)、[data/plate_data.lua](../data/plate_data.lua)、[data/octospells.lua](../data/octospells.lua)、[data/overlays.lua](../data/overlays.lua)、[data/mapbounds.lua](../data/mapbounds.lua)、[data/vendor.lua](../data/vendor.lua)、[data/iteminfo.lua](../data/iteminfo.lua)、[data/raidbuffs.lua](../data/raidbuffs.lua)、[data/settings_groups.lua](../data/settings_groups.lua)、[data/settings_tiers.lua](../data/settings_tiers.lua)、[data/presets.lua](../data/presets.lua) |
| 共享库 | [libs/libtipscan.lua](../libs/libtipscan.lua)、[libs/libspell.lua](../libs/libspell.lua)、[libs/libunitscan.lua](../libs/libunitscan.lua)、[libs/libcast.lua](../libs/libcast.lua)、[libs/libnameplate.lua](../libs/libnameplate.lua)、[libs/libdebuff.lua](../libs/libdebuff.lua)、[libs/libguid.lua](../libs/libguid.lua)、[libs/libevents.lua](../libs/libevents.lua)、[libs/libhealth.lua](../libs/libhealth.lua)、[libs/libpredict.lua](../libs/libpredict.lua)、[libs/libabsorb.lua](../libs/libabsorb.lua) |
| Xprep | [modules/xprep/xpart.lua](../modules/xprep/xpart.lua)、[modules/xprep/xpmodel.lua](../modules/xprep/xpmodel.lua)、[modules/xprep/xplabels.lua](../modules/xprep/xplabels.lua)、[modules/xprep/xpview.lua](../modules/xprep/xpview.lua)、[modules/xprep/xpevents.lua](../modules/xprep/xpevents.lua) |
| Bars | [modules/bars/actioninfo.lua](../modules/bars/actioninfo.lua)、[modules/bars/profiles.lua](../modules/bars/profiles.lua)、[modules/bars/talentswitch.lua](../modules/bars/talentswitch.lua)、[modules/bars/profilepanel.lua](../modules/bars/profilepanel.lua) |
| Nameplates | [modules/plates/host.lua](../modules/plates/host.lua)、[modules/unit/plate_render.lua](../modules/unit/plate_render.lua)、[modules/unit/plate_combat.lua](../modules/unit/plate_combat.lua) |
| Ui Colors | [modules/ui/nativecolors.lua](../modules/ui/nativecolors.lua) |
| Chat | [modules/chat/native.lua](../modules/chat/native.lua)、[modules/chat/dock.lua](../modules/chat/dock.lua)、[modules/chat/actions.lua](../modules/chat/actions.lua) |
| Bags Bank Items | [modules/bags/inventory.lua](../modules/bags/inventory.lua)、[modules/bags/cache.lua](../modules/bags/cache.lua)、[modules/bags/routing.lua](../modules/bags/routing.lua)、[modules/bags/sort.lua](../modules/bags/sort.lua)、[modules/bags/markers.lua](../modules/bags/markers.lua)、[modules/bags/slot.lua](../modules/bags/slot.lua)、[modules/bags/controls.lua](../modules/bags/controls.lua)、[modules/bags/bagstrip.lua](../modules/bags/bagstrip.lua)、[modules/bags/vault.lua](../modules/bags/vault.lua)、[modules/bags/window.lua](../modules/bags/window.lua)、[modules/bags/container.lua](../modules/bags/container.lua) |
| WorldMap QuestLog | [modules/map/pfquest.lua](../modules/map/pfquest.lua)、[modules/map/navigation.lua](../modules/map/navigation.lua)、[modules/map/mapstyle.lua](../modules/map/mapstyle.lua)、[modules/map/nativemap.lua](../modules/map/nativemap.lua)、[modules/map/questareas.lua](../modules/map/questareas.lua)、[modules/map/questsidebar.lua](../modules/map/questsidebar.lua)、[modules/map/maptools.lua](../modules/map/maptools.lua) |
| Character Inspect | [modules/panels/paperdoll.lua](../modules/panels/paperdoll.lua)、[modules/panels/equipment.lua](../modules/panels/equipment.lua)、[modules/panels/characterstats.lua](../modules/panels/characterstats.lua)、[modules/panels/equipmentflyout.lua](../modules/panels/equipmentflyout.lua)、[modules/panels/charactersidebar.lua](../modules/panels/charactersidebar.lua) |
| Items ItemCompare | [modules/panels/iteminfo.lua](../modules/panels/iteminfo.lua)、[modules/bags/itemtips.lua](../modules/bags/itemtips.lua)、[modules/bags/prices.lua](../modules/bags/prices.lua) |
| QuestLog QuestDialog | [modules/panels/questskin.lua](../modules/panels/questskin.lua)、[modules/panels/questlog_list.lua](../modules/panels/questlog_list.lua) |
| Mail | [modules/panels/mailbatch.lua](../modules/panels/mailbatch.lua) |
| TradeSkill | [modules/panels/recipetracker.lua](../modules/panels/recipetracker.lua) |
| Trainer SpellBook | [modules/panels/trainerdata.lua](../modules/panels/trainerdata.lua)、[modules/panels/professionbook.lua](../modules/panels/professionbook.lua) |
| Ui | [modules/panels/largeart.lua](../modules/panels/largeart.lua)、[modules/panels/groupfinder.lua](../modules/panels/groupfinder.lua)、[modules/panels/largewindows.lua](../modules/panels/largewindows.lua)、[modules/panels/smallart.lua](../modules/panels/smallart.lua)、[modules/panels/questtracker.lua](../modules/panels/questtracker.lua)、[modules/panels/smallwindows.lua](../modules/panels/smallwindows.lua) |
| ItemCompare | [modules/ui/itemdelta.lua](../modules/ui/itemdelta.lua)、[modules/ui/itemreplacement.lua](../modules/ui/itemreplacement.lua) |
| WorldMap | [data/rares.lua](../data/rares.lua)、[modules/map/rares.lua](../modules/map/rares.lua)、[modules/map/rarealert.lua](../modules/map/rarealert.lua)、[modules/map/raremap.lua](../modules/map/raremap.lua) |
| 设置扩展 | [data/extension_options.lua](../data/extension_options.lua)、[modules/gui/extensions.lua](../modules/gui/extensions.lua) |
| Dispel | [data/dispel.lua](../data/dispel.lua)、[modules/unit/dispelhud.lua](../modules/unit/dispelhud.lua) |
| Raid | [modules/unit/raidindicators.lua](../modules/unit/raidindicators.lua) |
| Loot Assist | [modules/loot/roll.lua](../modules/loot/roll.lua) |
| Meter | [modules/meter/model.lua](../modules/meter/model.lua)、[modules/meter/log.lua](../modules/meter/log.lua)、[modules/meter/threat.lua](../modules/meter/threat.lua)、[modules/meter/window.lua](../modules/meter/window.lua)、[modules/meter/options.lua](../modules/meter/options.lua) |
| 诊断 | [modules/dftex.lua](../modules/dftex.lua) |
| Assist | [modules/assist/locales.lua](../modules/assist/locales.lua)、[modules/assist/quest.lua](../modules/assist/quest.lua)、[modules/assist/stand.lua](../modules/assist/stand.lua)、[modules/assist/autobag.lua](../modules/assist/autobag.lua)、[modules/assist/bop.lua](../modules/assist/bop.lua)、[modules/assist/autoattack.lua](../modules/assist/autoattack.lua)、[modules/assist/autoroll.lua](../modules/assist/autoroll.lua)、[modules/assist/release.lua](../modules/assist/release.lua)、[modules/assist/safety.lua](../modules/assist/safety.lua)、[modules/assist/attackbar.lua](../modules/assist/attackbar.lua)、[modules/assist/quickmark.lua](../modules/assist/quickmark.lua)、[modules/assist/dismount.lua](../modules/assist/dismount.lua)、[modules/assist/stance.lua](../modules/assist/stance.lua)、[modules/assist/learnreplace.lua](../modules/assist/learnreplace.lua)、[modules/assist/unlock.lua](../modules/assist/unlock.lua)、[modules/assist/sell.lua](../modules/assist/sell.lua)、[modules/assist/repair.lua](../modules/assist/repair.lua)、[modules/assist/combatalert.lua](../modules/assist/combatalert.lua)、[modules/assist/markknown.lua](../modules/assist/markknown.lua)、[modules/assist/targetarrow.lua](../modules/assist/targetarrow.lua)、[modules/assist/mobinfo.lua](../modules/assist/mobinfo.lua)、[modules/assist/linkitemen.lua](../modules/assist/linkitemen.lua)、[modules/assist/linkpfquest.lua](../modules/assist/linkpfquest.lua)、[modules/assist/guildalert.lua](../modules/assist/guildalert.lua) |
| Gui-info | [modules/gui/profiler.lua](../modules/gui/profiler.lua) |
| 设置共享 | [modules/gui/tools.lua](../modules/gui/tools.lua)、[modules/gui/settings_skin.lua](../modules/gui/settings_skin.lua)、[modules/gui/plate_locale.lua](../modules/gui/plate_locale.lua)、[modules/gui/settings.lua](../modules/gui/settings.lua)、[modules/gui/changes.lua](../modules/gui/changes.lua)、[modules/gui/plate_search.lua](../modules/gui/plate_search.lua)、[modules/gui/samples.lua](../modules/gui/samples.lua)、[modules/gui/page_samples.lua](../modules/gui/page_samples.lua)、[modules/gui/preview.lua](../modules/gui/preview.lua)、[modules/gui/workspace.lua](../modules/gui/workspace.lua)、[modules/gui/gridmigration.lua](../modules/gui/gridmigration.lua)、[modules/gui/workspace_actions.lua](../modules/gui/workspace_actions.lua)、[modules/gui/workspace_v2.lua](../modules/gui/workspace_v2.lua)、[modules/gui/migration.lua](../modules/gui/migration.lua)、[modules/gui/combat_demo.lua](../modules/gui/combat_demo.lua)、[modules/gui/installer.lua](../modules/gui/installer.lua) |
| 职业提示 | [modules/unit/classhints.lua](../modules/unit/classhints.lua) |
| 预设预览 | [modules/gui/installer_view.lua](../modules/gui/installer_view.lua) 使用独立的静态样例，关闭预览后核对样例引用、逐帧脚本和当前档案。 |
| 预设与设置翻译 | [data/preset_locale.lua](../data/preset_locale.lua)、[data/ui_locale.lua](../data/ui_locale.lua) |
| 投骰字体 | [data/roll_fonts.lua](../data/roll_fonts.lua) |
| 按键 | [Bindings.xml](../Bindings.xml) 由客户端独立加载，随插件打包一次，两份 TOC 均不将它作为界面 XML 加载。 |
| 动画时钟与资源 | [core/motion.lua](../core/motion.lua)、[core/motion_extra.lua](../core/motion_extra.lua)、[data/motion.lua](../data/motion.lua) |
| 动作条与拾取动效 | [modules/bars/motion.lua](../modules/bars/motion.lua)、[modules/loot/motion.lua](../modules/loot/motion.lua) |
| 任务与专业数据 | [data/octoquests.lua](../data/octoquests.lua)、[data/recipe_professions.lua](../data/recipe_professions.lua) |
| 击杀经验校准 | [modules/xprep/xpcalibration.lua](../modules/xprep/xpcalibration.lua) |
| 技能提醒数据 | [data/skill_locale.lua](../data/skill_locale.lua)、[data/skill_mapping.lua](../data/skill_mapping.lua)、[data/skill_spells.lua](../data/skill_spells.lua) |
| 技能提醒与布局 | [modules/ui/skill_alerts.lua](../modules/ui/skill_alerts.lua)、[modules/ui/skill_hud.lua](../modules/ui/skill_hud.lua)、[modules/ui/skill_layout.lua](../modules/ui/skill_layout.lua)、[modules/ui/skill_share.lua](../modules/ui/skill_share.lua) |
| 技能提醒设置 | [modules/gui/skill_alerts.lua](../modules/gui/skill_alerts.lua)、[modules/gui/skill_widgets.lua](../modules/gui/skill_widgets.lua) |
| 设置组合控件 | [data/combo_locale.lua](../data/combo_locale.lua)、[data/settings_combos.lua](../data/settings_combos.lua) |
| 编辑模式面板 | [data/edit_panels.lua](../data/edit_panels.lua)、[data/edit_panel_locale.lua](../data/edit_panel_locale.lua) |
| 首装方案卡片翻译 | [data/installer_locale.lua](../data/installer_locale.lua) |
| 首页与搜索翻译 | [data/home_locale.lua](../data/home_locale.lua) |
| 文字与缩放 | [data/global_look_locale.lua](../data/global_look_locale.lua)、[data/global_look.lua](../data/global_look.lua)、[modules/gui/global_look.lua](../modules/gui/global_look.lua) |
