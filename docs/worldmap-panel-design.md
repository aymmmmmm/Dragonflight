# 世界地图（WorldMapFrame）面板美化方案 & 实施记录

## 地图和任务日志

[10.1 的 64 项差异及还原建议](worldmap-10.1-differences.md) · [截图复现用例与统一验收入口](map-audit-10.1.md)

差异基线已登记，其中可直接还原 23 项、需要适配 26 项、建议保留 11 项、受限 4 项。当前优先处理 E06 未探索区域预览，其他项目保留对照结论。

按 M 打开地图。右侧任务栏默认展开，点搜索框左侧的问号按钮收起，点「切换区域」左侧的问号按钮重新展开。展开状态随档案保存，分组折叠和搜索只影响当前界面。新增脚本首次安装后需重启客户端。

### 默认窗口与湿地探索预览修复

在支持原生缩放的乌龟服客户端，使用「巨龙远征」出厂地图布局的角色首次应用本次更新时，地图以小窗和任务侧栏打开。地图内容比例为 0.7，组合外框为 1035.4 × 551.6 UI 单位。旧档案已调整窗口模式、位置、缩放、透明度或侧栏时，保持原来的模式。其他档案和外部插件管理的窗口不自动切换。

原生 `WORLDMAP_WINDOWED` 的 0 同时表示初始大图和手动放大。旧档案没有操作历史，完全符合出厂条件的角色会初始化一次。此后原生按钮决定大小模式，小窗滚轮和拖动偏好单独记在角色的 `DFUI_CUR_PROFILE.__mapCompact`，视口限位不回写偏好。大图继续沿用原档案参数。

预览优先将 `GetMapOverlayInfo` 给出的路径、宽高和偏移与两版地图表比对。缺少可判别图块时使用客户端特征，关闭「乌龟服适配」仍可识别 patch-9。湿地猛禽岭使用 256 × 128 像素的贴图，取 159 × 115 像素，在地图坐标 (640, 191) 绘制，避免将 80 行拉伸为 160 行。预览透明度、已探索图块和第三方开关沿用原逻辑。

**离线回归（2026-12-27）**　`tests/run_map_audit.py --group all` 通过 95/95。修正松手前读取落点后重跑地图组，通过 23/23。布局模拟覆盖 1366×768、1920×1080、2560×1440、3440×1440，展开图拖动覆盖 UI 缩放 0.64、0.87、1.0。地图与设置覆盖 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR。设置字号另测 0.7 至 1.5 共九档。普通版和 Fix 版档案在 zhCN、enUS 各通过一次。取本机 patch-9 的放大、缩小函数在 Lua 5.0 模拟环境回放通过。核对 53 张地图、707 个区域与 1019 块 BLP 通过。

**实机待验**　同角色用 M 开图、切换大小、拖动后重载。湿地开关预览，检查猛禽岭山脊、地名字迹、边界接缝和 pfQuest 图钉命中。尚未核验游戏渲染、实际像素偏差和实机组合。

**隔离清理**　本轮各目录均位于项目 `_tmp`，已逐一核对清理。插件和测试副本目录前缀为 `dfui-map-wetlands-`，后缀为 `f8eatp72`、`v9r9d8wo`、`yw_8mrhw`、`pkgjce2b`、`rf2ep9qa`、`gntl779w`、`7zlgmw2f`。贴图复核目录为 `map-wetlands-diag-6kn66ekw`。未改动真实存档或参考图。

### 地图操作

| 操作 | 效果 |
|---|---|
| 切换地图 | 区域图列出日志中属于该区域、或在该地图有可见 pfQuest 目标的任务。大陆和世界总图显示日志中的任务。右上角总数来自原生日志。 |
| 搜索任务 | 按当前列表中的任务名、等级或目标文字筛选，临时展开命中的分组。清空或按 Esc 恢复搜索前的分组和滚动位置，换区后从头显示。 |
| 点击任务分组 | 展开或折叠「可接任务」「进行中」「可交付」。可接任务来自 pfQuest 已显示的起始点，受其筛选设置、前置记录和数据库完整性影响。 |
| 悬停任务或目标行 | 提示完整目标和进度，高亮已有图钉。悬停共享图钉会同时强调列表内可见的匹配行。 |
| 左键点任务或目标 | 在右栏打开详情并高亮位置。已接任务同步选中日志条目并更新底栏。点「返回列表」恢复搜索、分组和滚动位置。 |
| 右键点任务或目标 | 打开操作菜单，可查看详情、定位、追踪、共享或申请放弃。Esc 或点击外部关闭菜单。放弃始终经过原生确认。 |
| 右键点 pfQuest 世界地图图钉 | 展开侧栏后可用。单任务直接打开详情，多任务先选一项。超过 8 项时用滚轮或上、下页按钮翻页。悬停时区域名旁显示操作提示。只处理当前区域列表中已知的任务。保留 pfQuest 的原有左键、组合键和自定义点击脚本。 |
| 详情页点「定位」 | 有匹配点时再次高亮。已接任务缺少可见点时，可用 pfQuest 自带的「显示」功能查找并切图。详情内定位跨区时保留当前任务，点击「返回原图」回到来源地图并恢复搜索和滚动位置。手动换区时正常显示新区列表。 |
| 点击追踪框，或 Shift + 左键点击进行中的任务或目标 | 调用原生任务追踪，由 pfQuest 处理自己的追踪规则。聊天输入框打开时，Shift + 左键通过 pfQuest 插入任务链接或名称，不切换追踪。 |

[侧栏实现](../modules/map/questsidebar.lua)按当前地图索引可见节点，复用 pfQuest 的任务 ID、可接条件与特殊任务保护。物品和击杀目标按名称分别索引，光圈缓存每项目标最多取 32 个点，区域层另行保留完整索引。摘要和选中事件复用当前地图索引。搜索和滚动只处理缓存列表，不调用全库搜索、重建路线或创建额外图钉。折叠和关闭后移除待执行的刷新。未加载 pfQuest 时按原生日志的区域标题归类，不提供可接任务和图钉联动。

### 探索与滚动条验收

按 M 打开地图，直接勾选标题栏左上角的「显示未探索区域」。新档案及缺少该项的档案默认开启，已有档案保留原值。展开、缩小及收起任务栏时开关都留在标题栏，随时可以关闭。只预览地形，不修改角色探索进度。

标题栏与「筛选 → 显示未探索区域」、底栏「未探索」联动。底栏数字表示剩余图块数。世界图、大陆图及无本地数据的区域只显示灰色底栏提示，可先在标题栏开启，切至有数据的区域时显示。

ShaguTweaks-extras 的探索复选框可用时，三个入口都调用它的原始开关，底栏不再显示 DFUI 的计数。仅默认位置的外部复选框临时移到底栏，关闭地图后恢复。重置 DFUI 筛选不会改变外部开关。若 extras 已加载但缺少探索开关，DFUI 使用内置图块，外部开关就绪时释放自建预览。

- 离线检查艾尔文森林的重复图块、未知图块和预览开关，检查任务列表及详情滚动条的显示、过滤后收起、滚轮和缩放状态下的拖动终点。10.1 图集的 18 个滚动条状态按实际 Lua 纹理坐标验证。
- 实机待验：切换未探索区域时的图层、pfQuest 图钉点击、缩小地图后的底栏间距和滚动条拼接。

### 任务区域

区域图默认开启「筛选 → 任务区域显示」。需要查看每个采集点、掉落来源或怪物时，可勾选「显示全部刷新点」，同时保留编号和选中轮廓。取消「任务区域显示」即可恢复 pfQuest 原有图钉显示。两个开关都遵守 pfQuest 自身的显示范围，不会重新打开被它隐藏的点。

- **总览**　一个任务只占一个编号，地图、侧栏和详情共用。密集区的编号靠近分区中心附近的真实核心点，单点编号靠近原始坐标。普通刷新点只影响附近的选位，遇到其他编号、接交任务、聚合图标时才进一步避让。没有合适的编号位置时保留真实提示点。左键查看详情，Shift + 左键切换追踪，右键打开菜单。侧栏折叠时点击编号会展开任务日志。
- **选中与预览**　优先显示详情或主动定位的目标。没有本图选中任务时，使用原生追踪顺序中第一个有本图区域的任务。悬停任务可预览其他区域，悬停具体目标时编号跟随该目标，离开后归位。关闭「任务目标高亮」只停用动态光圈等高亮效果，区域仍可预览。
- **密集与零散目标**　按地图、任务和目标分组，重复坐标只算一次。至少四个邻近坐标才构成密集核心。只连接有密度支撑的短距离核心，边缘点不跨组搭桥。独立点保留真实坐标，两三个相邻点选择真实代表点。整项预览会合并附近的提示，查看单目标时展开该目标的分散位置。
- **编号与轮廓**　1.12 缺少正式服的战役和使命分类，地图、侧栏、详情、定位和屏幕追踪栏统一使用 [10.1 战役盾牌](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questpoi.lua)（QuestCampaignMapIcons，图集 1555）。未选中用深底黄字，选中用金底黑字。UI-QuestPoi-NumberIcons 只提供前 25 个透明数字，超出后改用文字。追踪栏的可交付任务保留问号。区域沿用 [10.1 的显示规则](../../../../_references/dragonflight_ui/_wtl_extract/interface/addons/blizzard_sharedmapdataproviders/questblobdataprovider.lua) 和[蓝色区域拼片](../tests/build_quest_areas.js)，填充与边缘透明度分别为 128 和 192。1.12 没有原版任务多边形，轮廓按可见点推算。
- **资源分配**　每次最多显示 512 个拼片。优先给当前预览分配完整轮廓，96×64 网格不足时先按 48×32 分配，再用剩余空间提高精度。仍放不下的分区保留代表点。32 个光圈的上限只限制装饰效果，分组和目标命中使用完整的可见点索引。
- **pfQuest 兼容**　只临时调整已识别的单一普通图钉贴图透明度。悬停恢复当前点，关闭、换区和节点回收时还原。路线、接交任务、共享点、自定义图标与点击脚本继续由 pfQuest 管理。分组只在重建索引时计算，悬停不重新查库。缺少区域脚本时保留任务列表、详情和原始图钉。

离线回归见 [分组与预算](../tests/map_questareas.lua)、[地图交互与布局](../tests/ui_layout.lua) 和[任务目标定位](../tests/quest_targets.lua)。游戏内待验包括地图缩放、边缘接缝、原始图钉和编号的实际命中、掉落面板以及多人同屏帧率。

### 任务详情与图钉

对照本地 10.1 的 [任务详情和任务选项](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questmapframe.lua)，详情正文独立滚动，定位、追踪、共享和放弃按钮固定在底部。已接任务显示目标、进度、描述和客户端提供的奖励。物品及法术沿用原生悬停提示，奖励物品的 Shift 和 Ctrl 点击交给客户端处理。可接任务按 ID 取 pfQuest 本地资料，缺失字段不借用已接任务。特殊任务遵守 pfQuest 的安全读取规则。

- 目标行沿用 pfQuest 的本地化击杀与物品格式，优先匹配该目标。无法区分目标时高亮该任务的可见点，最多检查 32 个缓存点。普通查看不触发 pfQuest 搜索。
- 只给首次悬停的标准任务图钉补充空闲的右键抬起事件。点击时重新读取节点，原有点击、悬停、路线及小地图脚本保持原样。
- 列表、详情和操作菜单复用控件。同区图钉池更新不重复读取任务正文与奖励。任务进度变化时刷新当前详情，切区、收起或任务移除时返回列表。
- 离线用 Lua 5.0.3 检查菜单关闭、过期索引、原生确认入口、奖励提示、进度更新、共享图钉和复用后的任务身份。共享和放弃使用模拟接口，没有向玩家发送任务或实际放弃任务。游戏内滚动裁切、奖励提示位置、右键命中和性能待验。

### 地图大小与任务栏状态

本地 10.1 的 [QuestLogOwnerMixin](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questlogownermixin.lua) 在最大化时隐藏任务栏和开关，缩小后恢复。DFUI 按已确认的设计保留大图右栏，两种尺寸共用侧栏开关。任务行沿用 [QuestMapLogTitleButton 的事件处理](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questmapframe.lua) 的悬停联动和按压偏移，普通点击仍定位目标。

- 四种组合均按当前视口限制外框，保留原生地图和图钉的相对位置。收起侧栏时尽量恢复请求的缩放比例，缩小态拖动和滚轮不覆盖大图的位置和比例。
- 缩小态下，若 pfQuest 菜单和侧栏开关占用过多宽度，顶部路径优先保留当前区域。被截短的地名可悬停查看。
- 同帧多次更新 pfQuest 节点时，侧栏高亮和列表共用一次重新索引。收起侧栏会清理悬停说明、侧栏产生的光圈和待执行刷新。

### 10.1 设计稿落地与验收

[地图样式](../modules/map/mapstyle.lua)从本地 10.1.0.50000 提取原图和图集区域，保留原始透明度。地图书页、章节标题、分隔线、分组图标、搜索框、控件和提示框共用两张 512 × 512 和 512 × 256 的地图图集。46 个裁片按原像素打包，只缩小石纹和滚动条的纵向渐变，滚动条使用本地 10.1 MinimalScrollBar 的 2403、2404 图集和 8 像素端帽。底图、图钉、路线和进度随角色和 pfQuest 设置实时变化。游戏不需要预览工具或额外插件。

| 状态 | 组合外框尺寸（UI 单位） | 侧栏宽 | 搜索框宽 |
|---|---|---|---|
| 展开 | 1405 × 752 | 350 | 222 |
| 缩小并展开 | 1035.4 × 551.6 | 284 | 156 |
| 大图收起 | 1046 × 752 | 隐藏 | 隐藏 |
| 缩小并收起 | 745.4 × 551.6 | 隐藏 | 隐藏 |

分组高 31，标题和目标行高 23，右侧留出滚动条空间，悬停说明随内容增高。带目标的任务在列表底部至少与第一项目标一起出现。列表和详情在内容溢出时才显示滚动条。滑块最小高度为 23 个 UI 单位，按视口与完整内容的高度比计算。滚轮在正文、轨道和右侧留白处均作用于侧栏。

### 月语海岸缩小态对照

以用户提供的 1497 × 766 截图中地图内容宽约 1034 像素为准，对齐缩小稿的 701.4 UI 单位。估计实机每 UI 单位约 1.474 像素，设计稿为 1.435 像素。只比较两图中同状态的可见区域，截图未包含完整标题栏。下表记录的是调整前的偏差。

| 部位 | 对照结果 | 调整 |
|---|---|---|
| 地图内边线、书页、章节底纹、分隔线、折叠图标与滚动条轨道 | 取样位置相差约 0–1 像素 | 保留材质、两栏间距、图标和行高 |
| 顶栏路径 | 后两段文字累计向右偏约 12 像素 | 减少前两段留白，调整分隔箭头大小及基线 |
| 任务分组 | 数量偏右约 12 像素 | 行内独立锚定，去掉组名描边造成的额外间距 |
| 目标行 | 进度偏左约 5 像素，中文十字目标比稿件宽约 8% | 调整左右文字起点与进度右边距。简繁中文缩小态目标设为 11.5，完整态保持 12，任务名仍为 13 |
| 侧栏末行 | 只显示「披着羊皮的狼」标题 | 按首项目标预留空间，滚动后展示。搜索和折叠不改变任务数据 |

地图沿用游戏字体。字号是 UI 单位，与设置页字号倍率独立。最终文字栅格和物理像素偏差需用相同状态的实机截图复测。

- 离线验证通过。Lua 5.0.3 模拟八种语言环境，检查四档屏幕边界、原生下拉按钮保留、搜索与折叠、共享图钉、选中与反向高亮。中英文隔离回归覆盖设置字号 0.7 至 1.5 共九档。语言环境测试不代表已翻译所有中文文案。
- 本地 pfQuest 源码联动测试覆盖中英文、前置任务、聚合点回收、路线及追踪筛选。额外模拟 5000 个图钉和 501 条可接任务，同帧 10 次节点更新合并为一次列表索引刷新。60 次搜索和 60 次滚动未遍历图钉。悬停只检查缓存中至多 32 个匹配点。
- 旧版实机截图中，1024 × 1024 的石纹显示亮绿，1024 × 512 的任务图集未显示，64 × 1024 的滚动条中段缺失。改用单边不超过 512 像素的 TGA 后，离线检查资源尺寸、格式、运行时 UV 和裁片像素。相距不足 28 个地图单位的同任务目标共用一个光圈，原始图钉仍分别接收鼠标事件。
- 后续月语海岸截图中图集已显示，但图钉提示被地形和「安瑟之息」地名遮挡。悬停 pfQuest 图钉时，临时提高共用提示框层级并隐藏地名绘制，移开、换到非任务图钉或关闭地图时恢复。离线用 pfQuest 的 NodeEnter、ShowTooltip 和 NodeLeave 验证「哨站箭羽」的 7/12 进度和 100% 掉率，另测 1494 × 768 模拟视口下的缩小窗口边界。
- 本轮离线回归检查大图和缩小态分别开关侧栏、缩小态拖动、窄窗口路径、Shift 追踪和聊天插入、搜索后恢复滚动位置。侧栏任务处于高亮时连续三次更新节点，延迟刷新前未扫描无关点，刷新后保持可接任务选中。
- 本轮窗口边界、文字、滚动和悬停层级实机待验。上版贴图已正常显示时使用 /reload，按 M 核对月语海岸完整、悬停、缩小和收起四种状态。关注四边、文字栅格、跟踪下拉菜单、定位光圈和拖动时的帧率。离线验证没有读取角色存档或测量实际帧率。

## 地图标点、任务目标和筛选

新增脚本和纹理后，第一次使用请完全退出并重启游戏。默认按 M 打开世界地图。

| 操作 | 效果 |
|---|---|
| 顶栏「切换区域」 | 先切大陆标签，再点区域名或「大陆全图」。每页 18 个区域，可用滚轮和翻页按钮。切换标签只预览列表，不刷新任务路线。 |
| 顶栏「我的位置」 | 返回玩家所在区域，并使用原生定位光圈。无法取得玩家位置时，客户端会隐藏光圈。 |
| 顶栏「查看标点」 | 回到放置标点的原图，金色光圈闪烁 1.5 秒。没有标点时按钮变灰。 |
| 左键点击地图上的个人标点 | 开启小地图追踪时暂停或恢复该点的导航。Shift + 左键将坐标填入聊天输入框。pfQuest 和原生交互图钉优先响应。 |
| Ctrl 或 Alt + 左键点击地图空白处 | 在当前地图放置金色菱形标点。每个角色保留一个，再次放置会替换旧点。 |
| 左键点击顶部菱形按钮 | 下一次左键点地图时放置标点。右键点击空白处取消放置。 |
| Shift + 左键点击顶部菱形按钮 | 把区域名与坐标填入聊天框，由玩家决定是否发送。右键点击菱形按钮清除标点。 |
| 在[独立任务日志](questlog-v2.md)点击「在地图上查看」 | 沿用 pfQuest 跳转。已打开地图时，普通点击任务日志条目也可高亮当前地图上的匹配目标。 |
| 地图筛选中的「清空标记」「重建标记」 | 调用 pfQuest 原有的全局操作。单个任务的标记在独立日志「更多」中隐藏。 |
| 点击底栏任务摘要 | 展开或收起当前选中任务的目标。单目标优先显示实际数量，多目标显示已完成项数。悬停时高亮 pfQuest 在当前地图上已有的匹配图钉。 |
| 「筛选」→「地图图例」 | 查看标点、导航、队伍、探索和任务光圈的含义。点击「返回筛选」或按 Esc 退出。 |
| 点击底栏「未探索」 | 显示或隐藏未探索地形。数字为剩余图块数，手动预览不改变角色进度。无图块数据时悬停查看原因，ShaguTweaks-extras 接管时联动其原生开关。 |
| 点击顶部「筛选」 | 可分别显示光标和玩家坐标，切换整数或一位小数。还可调整小地图标点追踪、队友职业色、未探索区域、探索提示和任务高亮。重置只影响菜单中的选项，保留标点和 pfQuest 的过滤设置。 |

同一大陆有边界数据的地图共用一个标点。区域标点可以投影到大陆图，大陆标点也能在包含该位置的区域图显示。投影不改动保存的坐标。按本地边界数据，Icepoint 和 GMIsland 位于大陆底图之外，使用「查看标点」可回到原图。跨大陆、无边界的世界总图及不包含该点的区域不显示投影。

底栏左侧显示光标坐标，右侧显示玩家坐标。中间优先显示放置提示，其次是任务摘要或短时高亮标题，最后是标点地名和原始坐标。任务摘要默认开启，可在「筛选」关闭。悬停「查看标点」也能查阅标点坐标。底栏不覆盖原生地图。

任务高亮依赖 pfQuest 提供的任务 ID 和可见图钉。点击后光圈持续 4 秒，悬停摘要期间持续显示，同时最多显示 32 个。任务等级和难度色作用于摘要、高亮标题或光圈。未加载 pfQuest 时保留原生任务摘要，隐藏高亮选项和对应图例。对 pfQuest 标识的特殊任务跳过目标读取。标记层不接收鼠标，pfQuest 的原有点击、Shift 移除、Ctrl 隐藏聚合点和路线操作继续生效。

[实现](../modules/map/maptools.lua)使用 [巨龙时代小地图素材](../../../../_references/dragonflight_ui/_wtl_extract/interface/minimap/) 中的 `minimap-waypoint-mappin-tracked.blp` 和 `ui-minimap-ping-expand.blp`，转换为独立的 32 × 32 TGA。筛选按钮、菜单和复选框沿用法术书和专业面板的控件与纹理。

## 小地图信息栏与导航

- 信息栏默认在上方。悬停地名时显示金色高亮、区域归属和按键提示，按下时高亮加深。左键开关世界地图，右键切换信息栏上下位置。也可在「地图 → 地区与时间」切换。编辑模式保存的独立位置优先。
- 收纳按钮下方显示实际收纳数，忽略未加载插件的排序记录和 pfQuest 动态图钉。地名、时钟、追踪、收纳都有悬停和按压反馈。
- 队友在小地图发出信号时，职业色姓名显示 3 秒。连续信号只显示最新一条。可在小地图设置中关闭「显示队友地图信号」，保留原生光圈和声音。
- [小地图导航](../modules/map/navigation.lua)默认追踪当前角色的世界地图标点。远处用巨龙时代的金色箭头 minimap-questarrow.blp 指示方向，进入可见范围后显示菱形。底部显示直线距离，5 码内提示「已到达」，2.5 秒后收起，离开后恢复距离。可从世界地图「筛选」关闭追踪。
- [区域边界](../data/mapbounds.lua)取自本地客户端的 WorldMapArea.dbc，支持同一大陆跨区换算。跨大陆、地图未知或玩家坐标不可用时暂停显示。安装 pfQuest 时读取其缩放表，并由 pfQuest 自行恢复当前区域。室内外缩放档位相同时沿用上次识别结果，初始按室外计算。
- 追踪标点且小地图可见时，每 0.1 秒检查一次位置。导航图标和距离文字分别检测与可见 pfQuest 图钉的重叠，通常每 0.2 秒一次。重叠时只淡化对应导航元素，悬停图钉时进一步降低透明度，移开或图钉消失后恢复。清除标点或关闭追踪即移除更新脚本。

## 地图交互与性能修复

- 世界地图在原生缩小状态下可独立记忆滚轮缩放，恢复大图时沿用原来保存的比例。导航使用面板通用字体与按钮测宽逻辑。地图隐藏时延后绘制导航，跨大陆同序号区域仍会通知 pfQuest。
- 探索进度与揭示层共用区域数据和已探索图块路径，忽略大小写、路径分隔符及可选的 BLP 扩展名。地图、显示开关、标记和已探索路径都不变时跳过重绘。关闭职业色时，世界地图与战场小地图分别还原原生图标，后续刷新跳过成员遍历。
- 小地图地名和时钟共用宽度预算，时钟的鼠标热区跟随文字。默认右上布局会避开屏幕边缘，已保存的手动锚点仍由 Frames 管理。按需加载插件、重新显示小地图和展开收纳栏时检查新按钮。

- [收纳栏](../modules/map/collect.lua)排除 [pfQuest 动态图钉](../../pfQuest/map.lua) pfMiniMapPin 和 GatherNoteCompatFake 的编号实例。只收纳插件入口 pfQuestIcon。重新保存排序时清理误存的图钉名，保留其他未加载插件的位置。
- [坐标和队员图标](../modules/map/nativemap.lua)按显示内容更新。职业按当前槽位的角色名缓存，仍按当前队伍和职业配色绘制，槽位换人或还原图标时重新判定。

| 离线模拟 | 修复前 | 修复后 |
|---|---:|---:|
| 隐藏地图收到 100 次同区更新，导航测宽次数 | 300 | 0 |
| 关闭职业色，40 个团队槽位刷新 10 次，开关检查次数 | 400 | 10 |
| 杜隆塔尔已绘制后重复更新 10 次，揭示层纹理坐标写入次数 | 230 | 0 |
| 固定玩家和光标坐标，初始化后刷新 100 次，写入两处坐标文本的总次数 | 200 | 0 |
| 40 个可见团队槽位保持不变，初始化后刷新 100 次，原图标透明度写入、覆盖图标显示、职业查询各自的次数 | 各 4000 | 各 0 |

计数来自 Lua 5.0.3 模拟环境，仍会检查槽位可见性和角色身份，数据不代表客户端帧率。客户端仍需检查真实字体、第三方图钉层级、缩放与拖动。可运行 [布局测试](../tests/ui_layout.lua) 与 [设置预览测试](../tests/ui_settings.lua)。

## 参考实现与后续建议

下表列出地图交互的参考来源和兼容范围。

| 状态 | 入口与效果 | 参考和兼容边界 |
|---|---|---|
| 已实现 | 世界地图面包屑旁增加区域列表。提供「我的位置」「查看标点」，后者跳转后短暂闪烁，保留原有标点按钮的三种手势。 | [《无限》区域列表](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMapTemplates.lua)和[定位标点](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMap.lua)。只在玩家点击时切区，复用现有跨大陆同序号修正。 |
| 已实现 | 在大陆图投影区域标点，切回区域仍保留精确位置。只显示一个菱形。 | [《无限》跨地图标点](../../../../_references/forever_ui/Interface/AddOns/Blizzard_SharedMapDataProviders/WaypointLocationDataProvider.lua)。复用现有地图边界，跳过无边界、异大陆和超出范围的投影。只画图，不建立鼠标热区。 |
| 已实现 | 世界地图顶栏按实际可用宽度排列。右侧先为 pfQuest 下拉、筛选、菱形留位，长地名截断并悬停显示全称。底栏左光标、中任务、右玩家，可独立开关两组坐标并选择整数或一位小数。 | [《无限》导航布局](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Camelot/Blizzard_WorldMap.lua)和共用坐标面板。保留金属外框、暗岩底和金色当前区域。光标越界时用双短线表示坐标不可用。 |
| 已实现 | 小地图导航遇到任务点时淡化自身，重叠解除后恢复。抵达后自动收起提示，离开后恢复距离。 | [巨龙时代导航透明度](../../../../_references/dragonflight_ui/_wtl_extract/interface/addons/blizzard_questnavigation/supertrackedframe.lua)。只改自己的图层，保留 pfQuest 的提示、聚合点和路线箭头。 |
| 已实现 | 当前任务摘要可折叠。选择任务后显示目标进度，悬停摘要时强调当前地图上已显示的匹配点。 | [巨龙时代任务联动](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questmapframe.lua)。[pfQuest 追踪器](../../pfQuest/tracker.lua)已有列表和悬停高亮，避免重复列表。沿用已解析的任务 ID，不在悬停时反复切换日志选中项。 |
| 已实现 | 筛选菜单内切换图例页，解释玩家标点、任务光圈、队员和探索标记。未加载插件时隐藏相关项。 | 参考[《无限》分类图例](../../../../_references/forever_ui/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/MapLegendFrameData.lua)。[专用筛选代码](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Camelot/Blizzard_WorldMapTemplates.lua)未启用计数。保留 pfQuest 自己的任务范围下拉。 |
| 已实现 | 小地图收纳入口显示按钮数量。追踪、收纳、时钟统一悬停金光、按压反馈，菜单展开时保持选中。 | [巨龙时代信息栏](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/minimap.lua)和[《无限》收纳入口](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Minimap/Camelot/AddonCompartment.lua)。只调整 DFUI 控件，优先保留编辑模式保存的位置。 |
| 已实现 | 小地图队友发出信号时，短暂显示发送者名字与职业色，连续信号合并。 | 读取原生 MINIMAP_PING 的发送者，只显示当前小队或团队的其他成员。复用原生光圈和声音，不改变地图按键。 |

**后续性能验证**

- 参考[《无限》地图分层刷新](../../../../_references/forever_ui/Interface/AddOns/Blizzard_MapCanvas/Blizzard_MapCanvas.lua)。同一帧连续收到地图更新时合并外观刷新，保留首次打开和缩放后的原生控件隐藏，以及 pfQuest 跨区刷新。按 100 次同区事件统计字体、下拉皮肤和背景写入。
- 未开启坐标、职业色且没有探索提示时，停用对应的定时检查。恢复任意一项时立即刷新。坐标与探索命中检测共用一次光标采样，仍按各自框体换算坐标。
- 任务高亮只在选中任务、区域或可见节点改变时重新匹配。大量图钉下测 0、32、200 个匹配点。避免为外观变化调用 [pfMap:UpdateNodes](../../pfQuest/map.lua)，它会重建追踪列表和路线。
- 暂缓旋转小地图与地图内容独立平移缩放。[pfQuest 1.12 兼容层](../../pfQuest/compat/client.lua)不启用旋转，世界地图图钉坐标直接依赖 WorldMapButton 的宽高。优先保留原地图坐标系。

## 设计参考

| 功能 | 参考实现 | 1.12 适配方式 |
|---|---|---|
| 地图标点和分享 | [巨龙时代坐标链接](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/itemref.lua) | 放置单个本地标记，记录大陆、区域和归一化坐标。分享时只填入聊天输入框，使用普通区域名和坐标。避开 pfQuest 图钉的 Shift 点击操作。 |
| 任务目标高亮 | [巨龙时代任务定位](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/questmapframe.lua) | 沿用 [pfQuest 的显示按钮](../../pfQuest/quest.lua) 跳区，在目标点外短暂显示光圈。仅当任务和地图匹配时显示，不接管原有路线。 |
| 导航栏筛选 | [《无限》导航布局](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Camelot/Blizzard_WorldMap.lua) 和 [任务筛选项](../../../../_references/forever_ui/Interface/AddOns/Blizzard_WorldMap/Camelot/Blizzard_WorldMapTemplates.lua) | 把未探索区域、探索点、队员职业色放入筛选菜单。任务等级与难度色可在能取得任务信息时加入，保留 pfQuest 自己的任务过滤。 |
| 信息栏上下切换 | [《无限》小地图布局](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Minimap/Camelot/Minimap.lua) 和 [地名按钮状态](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Minimap/Camelot/MinimapZoneTextButton.lua) | 切换时追踪与邮件跟随信息栏，世界增益、耐久度人偶和默认任务追踪避开下方信息栏。玩家增益和收纳入口保留原位。 |

## 2026-12-12 初版实现

`modules/map/worldmap.lua` 在 PLAYER_LOGIN 接入 `nativemap.lua`。原生窗口、金属外框和面包屑、坐标与覆盖层依次初始化。保留 WorldMapButton 和原地形，窗口仅标题可拖。普通与 Ctrl 滚轮缩放 0.5–1.6，Shift 调整透明度 0.25–1。窗口位置、缩放和透明度保存在 WorldMap。Cartographer 和 MetaMap 接管时让路。

原生覆盖层使用 `data/overlays.lua`。对比实际探索路径后分块绘制，自建池随切区和隐藏清理。中英文离线测试完成 20 次往返，客户端地图图钉、层级、缩放和 ESC 仍待实测。详见 [数据核对](native-data.md)。

## 历史设计记录

以下保留首次尝试的依赖和问题分析，供回溯。

## 一、Context

世界地图是剩余未美化面板中使用频率最高的之一，但它的情况非常特殊：**已有 6 个不同模块 hook 了 WorldMapFrame**。DFUI 的 map 模块目前只处理小地图（Minimap），完全没有触碰世界地图。本方案需要在不破坏现有功能链的前提下，给世界地图加上 DFUI 金属边框美化。

---

## 二、当前世界地图的修改链（按执行顺序）

| 顺序 | 来源 | 做了什么 |
|------|------|----------|
| 1 | ShaguPlates turtle-wow.lua | 调用 `WorldMapFrame_Maximize()` 后 stub 掉 Minimize/Maximize 函数，隐藏标题和最大化/最小化按钮 |
| 2 | ShaguTweaks turtle-wow.lua | Hook `WorldMapFrame_Maximize`，重新应用窗口模式，修正标题位置 |
| 3 | ShaguTweaks worldmap-window.lua | `PLAYER_ENTERING_WORLD` 时：0.85 缩放、可拖动、Ctrl+滚轮缩放、Shift+滚轮透明度、隐藏 BlackoutWorld、居中定位 |
| 4 | ShaguTweaks dark-ui-elements.lua | `DarkenFrame(WorldMapFrame)` 递归暗化所有纹理 |
| 5 | ShaguTweaks worldmap-coordinates.lua | WorldMapButton 底部添加光标坐标+玩家坐标 |
| 6 | ShaguTweaks worldmap-colors.lua | 队伍/团队成员职业颜色圆圈 |
| 7 | ShaguTweaks-extras worldmap-reveal.lua | Hook `WorldMapFrame_Update`，覆盖未探索区域纹理 + 揭示复选框 |
| 8 | pfQuest map.lua + route.lua | 任务图钉、路线绘制、pfQuestMapDropdown |

**DFUI 完全不在此链中** — 这是我们要填补的空白。

---

## 三、设计方案：Overlay 覆盖法

### 3.1 为什么不能全量重建（KillFrame）

- pfQuest 的 100+ 个图钉按钮直接 parent 在 WorldMapButton 上
- worldmap-reveal 的纹理 parent 在 WorldMapDetailFrame 上
- worldmap-coordinates 的框体 parent 在 WorldMapButton 上
- ShaguTweaks 已 hook 了 OnShow/OnMouseWheel/OnMouseDown/OnMouseUp
- ShaguPlates 已 stub 了 WorldMapFrame_Minimize/Maximize

全量重建会 **打断所有这些集成**。

### 3.2 采用方案

**在 WorldMapFrame 上叠加一个 DFUI 金属边框框体**，隐藏暴雪原生边框装饰，保留所有功能性子框体原封不动。

### 3.3 视觉主题：导航桌/战术台

世界地图 **不适合** 法术书/专业技能的"羊皮纸双页"美学（地图本身是彩色地形，不是文字），改用：
- **金属边框**：`CreatePaperDollFrame(frameStyle=2)`（无肖像圈）
- **岩石底纹**：仅在标题栏和底部坐标栏可见，地图区域被 WorldMapButton 自然遮盖
- **内凹边框**：`AddSubBorder()` 围绕 WorldMapButton，营造地图嵌在金属框内的视觉
- **无羊皮纸页、无书签、无木纹** — 这些是"书"的元素

---

## 四、框体结构

```
WorldMapFrame (原生，保持不变)
├── DFUI_WorldMapBg (新建, CreatePaperDollFrame frameStyle=2)
│   ├── 金属九宫格边框 (UIFrameMetal2x 四角+边条)
│   ├── 岩石底纹 (UI-Background-Rock.blp)
│   ├── 标题 "世界地图" (FRIZQT__ 13pt, 0.95/0.90/0.80)
│   ├── 关闭按钮 (CreateRedButton)
│   └── 地图内凹边框 (AddSubBorder 围绕 WorldMapButton)
│
├── WorldMapButton (不动! 所有叠加层依赖它)
│   ├── WorldMapDetailFrame (地图底图+揭示纹理)
│   ├── pfQuest 图钉和路线
│   ├── ShaguTweaks 坐标显示 (重新设置字体/颜色)
│   └── 揭示复选框 (保持位置)
│
├── WorldMapContinentDropDown (重定位 + SkinDropDown)
├── WorldMapZoneDropDown (重定位 + SkinDropDown)
├── WorldMapFrameAreaLabel (保留, 重设字体)
├── WorldMapFrameAreaDescription (保留)
│
├── WorldMapFrameMiniBorder* (全部 SetAlpha(0) 隐藏)
├── WorldMapFrameCloseButton (SetAlpha(0) + EnableMouse(false))
├── WorldMapFrameSizeUp/DownButton (隐藏)
└── WorldMapMagnifyingGlassButton (隐藏)
```

---

## 五、需要隐藏的元素

| 元素 | 方式 | 原因 |
|------|------|------|
| WorldMapFrameMiniBorderLeft/Right/Top/Bottom | `SetAlpha(0)` | 暴雪装饰边框，用金属边框替代 |
| WorldMapFrameCloseButton | `SetAlpha(0)` + `EnableMouse(false)` | 用 CreateRedButton 替代 |
| WorldMapFrameSizeUpButton | `Hide()` | 窗口模式不需要 |
| WorldMapFrameSizeDownButton | `Hide()` | 窗口模式不需要 |
| WorldMapMagnifyingGlassButton | `Hide()` | 视觉噪音 |
| WorldMapZoomOutButton | `Hide()` | 如存在则隐藏 |
| WorldMapFrameTitle | 已被 ShaguPlates 隐藏 | 不需要额外处理 |
| WorldMapFrameMaximize/MinimizeButton | 已被 ShaguPlates 隐藏 | 不需要额外处理 |

**注意**：用 `SetAlpha(0)` 而不是 `Hide()`，防止其他插件 `Show()` 后恢复可见。

---

## 六、需要保留并重新样式化的元素

### 6.1 下拉框
```lua
DFUI.SkinDropDown(WorldMapContinentDropDown)  -- 已有现成函数
DFUI.SkinDropDown(WorldMapZoneDropDown)
-- 重定位到 DFUI 标题栏区域
WorldMapContinentDropDown:ClearAllPoints()
WorldMapContinentDropDown:SetPoint("TOPLEFT", overlay, "TOPLEFT", 50, -5)
WorldMapZoneDropDown:ClearAllPoints()
WorldMapZoneDropDown:SetPoint("LEFT", WorldMapContinentDropDown, "RIGHT", -15, 0)
-- pfQuest 下拉框（如存在）
if pfQuestMapDropdown then DFUI.SkinDropDown(pfQuestMapDropdown) end
```

### 6.2 坐标显示（ShaguTweaks 创建的）
```lua
-- 重设字体和颜色，匹配 DFUI 风格
if WorldMapButton.coords and WorldMapButton.coords.text then
    WorldMapButton.coords.text:SetFont("Fonts\\FRIZQT__.TTF", 11)
    WorldMapButton.coords.text:SetTextColor(0.90, 0.85, 0.75)
end
if WorldMapButton.player and WorldMapButton.player.text then
    WorldMapButton.player.text:SetFont("Fonts\\FRIZQT__.TTF", 11)
    WorldMapButton.player.text:SetTextColor(0.90, 0.85, 0.75)
end
```

### 6.3 区域标签
```lua
WorldMapFrameAreaLabel:SetFont("Fonts\\FRIZQT__.TTF", 32, "OUTLINE")
```

---

## 七、关键技术问题

### 7.1 加载时序

**问题**：DFUI（Dragonflight）按字母顺序在 ShaguTweaks 之前加载（D < S）。

**方案**：延迟初始化
```lua
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    f:UnregisterEvent("PLAYER_ENTERING_WORLD")
    local elapsed = 0
    f:SetScript("OnUpdate", function()
        elapsed = elapsed + arg1
        if elapsed < 1.0 then return end
        f:SetScript("OnUpdate", nil)
        ApplyWorldMapSkin()
    end)
end)
```
✅ **验证通过**：延迟 1 秒的方案在实测中工作正常。

### 7.2 FrameLevel 层级管理

**原设计**：`overlay:SetFrameLevel(WorldMapFrame:GetFrameLevel())`（同级）

**实测发现**：同级时金属边框被 WorldMapButton（更高层级的子框体）遮挡。

**修正**：提升到 `WorldMapFrame:GetFrameLevel() + 10`
✅ **验证通过**：金属边框在实测中正确显示。

### 7.3 Ctrl+滚轮缩放兼容性

ShaguTweaks 通过 `WorldMapFrame:SetScale()` 改变缩放。DFUI overlay 作为 WorldMapFrame 的子框体会自动跟随缩放 — **无需特殊处理**。

### 7.4 兼容性保护

```lua
-- 与其他地图插件冲突检测（复用 ShaguTweaks 的同一套检查）
if Cartographer then return end
if METAMAP_TITLE then return end
```

---

## 八、尺寸计算

WorldMapButton 默认大小 ≈ 1002×668。ShaguTweaks 设置 WorldMapFrame 为 `WorldMapButton:GetWidth() + 15` × `WorldMapButton:GetHeight() + 55`，即 ≈ 1017×723。

DFUI overlay 需要包裹整个 WorldMapFrame 并留出金属边框空间：
```lua
-- 动态锚定到 WorldMapButton（最稳定的参考点）
overlay:SetPoint("TOPLEFT", WorldMapButton, "TOPLEFT", -30, 42)
overlay:SetPoint("BOTTOMRIGHT", WorldMapButton, "BOTTOMRIGHT", 30, -38)
```

**不使用固定宽高** — 用锚点自适应，这样 Ctrl+滚轮改变 scale 时 overlay 也能正确跟随。

---

## 九、禁止操作

1. **禁止 `KillFrame(WorldMapFrame)`** — 会摧毁整个地图子系统
2. **禁止 reparent `WorldMapButton`** — pfQuest/坐标/揭示全部依赖它的父子关系
3. **禁止 override `WorldMapFrame_Update`** — worldmap-reveal 已 hook，再叠 hook 风险高
4. **禁止修改 `WorldMapFrame` 尺寸** — ShaguTweaks 按 WorldMapButton 尺寸设置，坐标/图钉依赖
5. **禁止提升 FrameStrata 超过 MEDIUM** — 会遮挡 tooltip 和下拉菜单
6. **禁止使用羊皮纸/书签/木纹纹理** — 地图不是"书"，使用纯金属+岩石美学

---

## 十、关键文件

| 文件 | 用途 |
|------|------|
| `modules/panels/paperdoll.lua` | CreatePaperDollFrame(frameStyle=2) + CreateRedButton |
| `modules/panels/scrollbar.lua` | DFUI.SkinDropDown() |
| `core/tools.lua` | HookScript, AddSubBorder, CenterFrame |
| `modules/panels/character.lua` | **参考实现** — 同为 overlay 模式（隐藏暴雪纹理+叠加 PaperDollFrame） |
| `ShaguTweaks/mods/worldmap-window.lua` | 了解 OnShow 行为和缩放逻辑 |
| `Dragonflight.toc` | 添加 `modules\panels\worldmap.lua` |
| `modules/gui/elem.lua` | moduleMapping 添加 WorldMap |

---

## 十一、第一次实施记录（2026-04-17，已回退）

### 已尝试的实现
- `modules/panels/worldmap.lua` 创建（171 行）
- `Dragonflight.toc` 添加加载项
- `modules/gui/elem.lua` moduleMapping 添加 `["WorldMap"] = {11, 25}`

### 验证通过的部分
- ✅ 模块正确加载
- ✅ 延迟 1 秒初始化触发 `ApplySkin` 成功
- ✅ FrameLevel +10 让金属边框正确可见
- ✅ DFUI 金属框能正确叠加在 WorldMapFrame 之上

### 遇到的关键问题（导致回退）

**问题：暴雪原生 chrome 的隐藏边界找不到**

尝试过的两种策略都失败：

**策略 A — 保守隐藏**（按名称/纹理路径关键词匹配）：
```lua
if name and (string.find(name, "MiniBorder") or string.find(name, "Background")) then
    hide = true
end
```
- 结果：**暴雪 chrome 仍大量可见**，与 DFUI 金属框堆叠。说明 WorldMapFrame 有很多其他名字的装饰纹理没被匹配到。

**策略 B — 激进隐藏**（无差别 SetAlpha(0) 所有直属纹理）：
```lua
local regions = {WorldMapFrame:GetRegions()}
for i = 1, table.getn(regions) do
    local region = regions[i]
    if region:GetObjectType() == "Texture" then
        region:SetAlpha(0)
    end
end
```
- 结果：**地图底图也消失了**。说明 WoW 1.12（或 Turtle WoW 客户端）的地图底图纹理**直接挂在 WorldMapFrame 上**，和其他面板（CharacterFrame 等）行为不同。

### 核心教训

1. **WorldMapFrame ≠ CharacterFrame** — 不能套用 character.lua 的隐藏策略，因为 character.lua 能用"无差别隐藏所有纹理"是因为 CharacterFrame 的内容都在子框体里。WorldMapFrame 的地图内容**直接**在自身。

2. **需要先调查再实施** — 下次重新设计前必须先在游戏里用调试代码列出 `WorldMapFrame:GetRegions()` 的**全部纹理路径**，才能精确区分"chrome 装饰"和"map content"。

---

## 十二、下次尝试的指导方针

### 第一步：调查

在实施任何隐藏之前，先写调试代码输出 `WorldMapFrame:GetRegions()` 的全部纹理：
```lua
local regions = {WorldMapFrame:GetRegions()}
for i = 1, table.getn(regions) do
    local r = regions[i]
    if r:GetObjectType() == "Texture" then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "[%d] name=%s tex=%s size=%dx%d",
            i,
            r:GetName() or "unnamed",
            r:GetTexture() or "notex",
            r:GetWidth() or 0, r:GetHeight() or 0))
    end
end
```

打开地图后看聊天框输出，人工分析：
- 哪些是边框/装饰（应隐藏）
- 哪些是地图底图（必须保留）
- 是否能按"尺寸/位置"区分（边框通常在四周，底图在中间）
- 是否能按纹理路径前缀区分（如 `Interface\WorldMap\` 开头的是底图）

### 第二步：基于调查结果制定白名单/黑名单

根据调查出的实际情况，选择：
- **白名单**：只隐藏名字/路径**明确匹配**的装饰纹理
- **黑名单**：跳过名字/路径匹配"地图内容"关键词的，其他隐藏
- **坐标区分**：如果通过名字路径都无法区分，用纹理的位置/尺寸判断（如面积 > X% 的保留）

### 第三步：保守实施，充分测试

- 每次只改一个策略
- 测试：地图底图 + 区域名 overlay + 图钉 + 坐标 + 揭示纹理都要检查
- 切换大陆/区域时也要确认不会把底图挡住

---

## 十三、当前状态

- 所有已尝试的代码**已回退**
- `modules/panels/worldmap.lua` — **不存在**
- `Dragonflight.toc` — **无 worldmap 加载项**
- `modules/gui/elem.lua` — **无 WorldMap 映射**
- 世界地图回到原生（ShaguTweaks + ShaguPlates + pfQuest）状态
- 本文档保留作为下次实施的起点

---

## 十四、阶段0 实证记录（2026-06-12，调查完成，校正旧结论）

用临时 `/wmdump`（寄生 dftex.lua）在游戏内 dump（当前区域=暮色森林 Duskwood，最大化窗口模式，ShaguTweaks 已跑完后手动触发）。

### WorldMapFrame 直属 21 个 Texture region —— 全是 chrome，无一是地形底图
| 数量 | region 名 | 纹理路径 | 层 | 性质 |
|---|---|---|---|---|
| 1 | `BlackoutWorld` | Solid Texture (1365×768) | BACKGROUND | DFUI 换肤时将全屏黑色遮罩设为透明，避免原生放大操作重新显示黑底 |
| 12 | `WorldMapFrameTexture1..12` | `Interface\WorldMap\UI-WorldMap-Top1-4 / Middle1-4 / Bottom1-4` | ARTWORK | 暴雪世界地图**框架背景纸**（满铺 4×3），**要隐藏** |
| 8 | `WorldMapFrameMinimizedTexture1..8` | `UI-WorldMapMinimized-*`(TopLeft/Left/Top/...) | ARTWORK | 最小化模式 9-slice 边框，最大化下用不到，**要隐藏** |

### 地形底图在子框 WorldMapDetailFrame（不在 WorldMapFrame 直属）
`WorldMapDetailFrame` 有 41 个 region，首个 `Interface\WorldMap\Duskwood\Duskwood1` —— 当前区域地形 tile 在此。揭示纹理(`shagutweaks_mapreveal_onmap`)、pfQuest 图钉、坐标也都在 DetailFrame/WorldMapButton 子链。

### 校正 §十一 旧结论
旧"策略B 无差别隐藏 WorldMapFrame 直属纹理 → 底图消失"——**真相**：直属 20 个 `UI-WorldMap*` 是暴雪**框架背景纸**（非地形），地形在 DetailFrame 子框。隐藏这 20 个**不会动地形**；旧失败真因是**隐藏背景纸却没补背景**，地图区域露空（黑/无底）。本方案隐藏后用金属外框+羊皮纸内底**补背景**，对症。

### 钉死隐藏策略（具名，零误伤）
- 具名 `SetAlpha(0)`：`WorldMapFrameTexture1..12` + `WorldMapFrameMinimizedTexture1..8`（用 alpha 不用 Hide，防 vanilla 切区域 Show 恢复；需 hook `WorldMapFrame_Update`/OnShow 兜底重压）
- `hideChrome()` 在初始化、打开地图和切换区域时将 `BlackoutWorld` 透明度设为 0，滚轮缩放时保持不变。
- 地形/揭示/图钉/坐标全在 DetailFrame/Button 子框，不碰、自动保留
- 隐藏后叠 DFUI 金属外框 + 羊皮纸内底补背景，地形 tile 叠其上

### 子框清单（共存对象，overlay 不碰）
WorldMapDetailFrame, WorldMapButton, WorldMapContinentDropDown, WorldMapZoneDropDown, WorldMapZoomOutButton, WorldMapMagnifyingGlassButton, WorldMapFrameCloseButton/Minimize/MaximizeButton, WorldMapPositioningGuide, WorldMapTooltip, **Atlas_WorldMap_Frame（Atlas 地图集插件，地图上有自己的 UI）**, shagutweaks_mapreveal_onmap
