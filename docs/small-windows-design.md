# 小型界面重做 · 现状清单与第一批方案

2026-12-25。本文记录与巨龙时代界面的契合度评估、仍是原版外观的完整清单，以及第一批四种小界面的外观和交互方案。

**当前状态**

- 第一批方案**待用户认可**。认可前不改插件代码。
- 本文只有查代码和离线效果图，**没有进游戏验证**。
- 用户已确定先做小型界面，再做任务追踪栏。

## 一、契合度评估

依据 `main`（4d6ace5）的代码、文档和截图判断，高低为估计。

| 部分 | 契合度 | 现状 |
| --- | --- | --- |
| 动作条、头像、施法条、增益栏 | 高 | 布局和装饰已对齐 10.1 |
| 编辑模式 | 高 | 有吸附、撤销和多套布局副本 |
| 角色、法术书、专业、背包、商人、NPC 对话 | 高 | 布局和贴图已按 10.1 重做 |
| 天赋 | 中高 | 保留经典三系，最多 20 套方案，方案不能单独导出 |
| 世界地图、任务日志 | 中高 | 滚轮缩放整个窗口，不能放大地图后拖动 |
| 任务追踪栏 | 低 | 仍是原版文字列表，只调整了位置 |
| 拍卖行、兽栏、组队查找、公会银行、确认弹窗、呼吸条 | 低 | 没有专门的巨龙外观 |

世界任务、战役、专业订单和制作品质在 1.12 客户端或服务器上没有对应数据，不做空壳。姓名板、战斗统计、跨角色库存、自动修理和卖灰属于增强功能，保留。

## 二、仍是原版外观的清单

对照 [Turtle 1.18.1 界面源码镜像](https://github.com/refaim/Turtle-WoW-UI-Source)（build 7272，提交 03bbc6b）的全部顶层框体，逐个在 `core/`、`modules/`、`libs/` 里查找引用。插件代码取 `fix/audit2-20261225`（ddd7c10）。

### 小界面

| 类别 | 界面 | 框体 | 插件现有处理 |
| --- | --- | --- | --- |
| 弹窗 | 确认弹窗 | `StaticPopup1`–`4` | 战场入场弹窗加了倒计时 |
| 弹窗 | 就位确认 | `ReadyCheckFrame` | 只在可选着色名单里 |
| 弹窗 | 拆分堆叠 | `StackSplitFrame` | 只接管背包和商人的数量逻辑 |
| 弹窗 | 取钱数量 | `CoinPickupFrame` | 无 |
| 弹窗 | 选色、透明度 | `ColorPickerFrame`、`OpacityFrame` | 姓名板设置会调用选色窗 |
| 弹窗 | 团队副本进度 | `RaidInfoFrame` | 无 |
| 弹窗 | Lua 报错 | `ScriptErrors` | 无 |
| 弹窗 | 复制网址 | `DFUI_URLCopyDialog` | 插件自带，用原版边框 |
| 弹窗 | 组队查找三个弹窗 | `LFTGroupReadyFrame`、`LFTGroupReadyStatusFrame`、`LFTRoleCheckFrame` | 无 |
| 菜单 | 右键和下拉菜单 | `DropDownList1`–`3` | 只重做了战场队列菜单 |
| 菜单 | 聊天按钮菜单 | `ChatMenu`、`EmoteMenu`、`LanguageMenu`、`VoiceMacroMenu` | 无 |
| 菜单 | 电台菜单 | `EBCMinimapDropdown` | 只调整了位置 |
| 聊天 | 输入框 | `ChatFrameEditBox` | 只有“居中显示” |
| 计时 | 呼吸、疲劳、假死 | `MirrorTimer1`–`3` | 只追加了低氧警报 |
| 计时 | 限时任务 | `QuestTimerFrame` | 只调整了位置 |
| 追踪 | 任务追踪栏 | `QuestWatchFrame` | 只调整了位置 |
| 提示框 | 鼠标提示、装备对比 | `GameTooltip`、`ShoppingTooltip1`–`2` | 增加了内容，边框未改 |
| 提示框 | 聊天链接 | `ItemRefTooltip` | 增加了内容，边框未改 |
| 提示框 | 新幻化提示 | `NewTransmogAlertFrame` | 无 |
| 战场 | 顶部比分、占领进度 | `WorldStateAlwaysUpFrame`、`WorldStateCaptureBar*` | 无 |
| 战场 | 战场小地图 | `BattlefieldMinimap` | 只改了队友标记 |
| 其他 | 耐久小人 | `DurabilityFrame` | 只调整了位置和缩放 |
| 其他 | 新手教程 | `TutorialFrame`、`TutorialFrameAlertButton1`–`10` | 无 |
| 其他 | GM 工单状态、问卷 | `TicketStatusFrame`、`GMSurveyFrame` | 无 |

只换了一部分的有三个：`GuildInfoFrame` 换了标题和按钮，`GuildControlPopupFrame` 与 `StationeryPopupFrame` 只换了按钮。

区域名称、自动跟随、红字错误、团队警告、首领喊话和浮动战斗文字只有文字，没有边框，可改的不多。

### 大窗口

拍卖行（含 `AuctionDressUpFrame`）、兽栏 `PetStableFrame`、公会银行 `GuildBankFrame`、组队查找 `LFTFrame`、幻化 `TransmogFrame`、理发店 `BarbershopFrame`、商城 `ShopFrame`、特殊商人 `CustomMerchantFrame`、竞技场排队 `ArenaQueueFrame`、竞技场战队注册 `ArenaRegistrarFrame`、游戏选项 `OptionsFrame`。

### 不用做

- 镜像里有文件但没有被加载：`SoundOptionsFrame`、`UIOptionsFrame`、`PetRenamePopup`、`ArenaScoreFrame`、`StaticPopup21`–`24`、`MinigameFrame`、`TicTacToeFrame`。
- 登录和选角色界面属于 GlueXML，插件改不了。

### 待实证

- Turtle 自带的团队框 `GroupFrame`、从团队面板拖出的 `RaidPullout*` 和队友框底板 `PartyMemberBackground`，启用插件的团队框后是否还会显示。
- 用户客户端与镜像版本不同时，框体可能有增减。

## 三、第一批方案（待认可）

以下是离线效果图。字体、警告图标和背景仅作示意，游戏内用“界面字体”设置和原生警告图标。

### 1. 确认弹窗

![确认弹窗](images/small-windows-popup.webp)

- 边框用 `media/tex/diamondmetal`，按钮用红底金字，悬停变白。
- 危险操作用红色边框，覆盖摧毁物品、放弃任务、删除好友或套装、退出公会。
- 按钮顺序、回车和 Esc 的作用不变。同时弹出多个时仍按原版方式排列。
- 金钱、物品和输入框照原样保留。插件自己的确认弹窗也用 `StaticPopup`，会一起换。

### 2. 聊天输入框

![聊天输入框](images/small-windows-chat-input.webp)

- 底框用 `media/tex/bags/search-*`，底部加一条细线，颜色跟随当前频道。
- 发送、关闭、Tab 和历史记录不变。位置和宽度不变，“居中显示”继续有效。

### 3. 呼吸条

![呼吸条](images/small-windows-breath.webp)

- 呼吸、疲劳、假死共用施法条外形，多条依次向下排列。
- 新增右侧剩余时间，并可在编辑模式里拖动。
- 呼吸低于 50% 变橙，低于 33% 变红闪动，阈值与 `modules/assist/safety.lua` 的警报一致。

### 4. 右键和下拉菜单

![右键和下拉菜单](images/small-windows-menu.webp)

- 只换底框、悬停底色、勾选和箭头，素材取自 `media/tex/gui/settings`。
- 菜单内容、行高 16、点击区域和贴边位置不变。战场队列菜单保持现状。

## 四、动手前要注意

- **分支**：`fix/audit2-20261225` 有 5 个未合并提交，改过 `safety.lua`、`chat.lua` 和 `chat/native.lua`。建议从它开始，或先合并再动手。离线试合并到 `main` 没有冲突。
- **确认弹窗**：`battlegrounds.lua` 的入场倒计时挂在 `StaticPopup_Resize` 上，会改弹窗高度。弹窗框体会被不同用途反复使用，红色边框每次显示都要重新判断。原版宽度有 320、350、420、440 四种。
- **聊天输入框**：频道名、文字颜色和左侧缩进由 `ChatEdit_UpdateHeader` 设置，底线颜色在它之后更新。原版边框的中段贴图没有名字，需要遍历 `GetRegions()` 隐藏。
- **呼吸条**：计时由 `MirrorTimer_Show` 和 `MirrorTimerFrame_OnUpdate` 维护，只读 `frame.value`，不要另算一份。变色不能依赖警报开关，关闭 `safeBreath` 后仍应变色。现有施法条贴图自带金色，蓝、橙、红条需要另做贴图。
- **下拉菜单**：`core/compat.lua` 有按钮数量钳位，战场队列菜单会临时改 `DropDownList1` 的大小和 `DropDownList1MenuBackdrop` 的透明度，退出时还原，换肤不能破坏这两处。
- **文字**：字号和颜色取 [`core/typography.lua`](../core/typography.lua) 的角色表，否则 `tests/ui_typography.lua` 会报错。

## 五、建议顺序

1. 用户在游戏里实测 `fix/audit2-20261225`，再合并。
2. 第一批：确认弹窗、聊天输入框、呼吸条、菜单。
3. 第二批：鼠标提示排最前，其次是拆分堆叠、就位确认、聊天链接提示、复制网址、选色窗。
4. 任务追踪栏，连同限时任务计时一起重做。
5. 大窗口：先拍卖行和组队查找，再兽栏和公会银行。
6. 天赋方案分享码、被控制时的屏幕提示。
7. 地图内缩放，会牵动图钉、pfQuest 路线和点击坐标，风险最高。

## 六、验收

实现后先跑[离线回归](../tests/run_native.py)，并为四种界面补专项测试。游戏内至少核对：

- 摧毁、放弃任务、添加好友、购买银行格、战场入场，以及多个弹窗同时出现。
- 各频道和密语的颜色，长角色名，输入框居中开关。
- 潜水到低于 50% 和 33%，浮出水面，疲劳区，猎人假死，小退后重进。
- 头像、聊天页签、好友、队长分配菜单，二级菜单和屏幕边缘。
