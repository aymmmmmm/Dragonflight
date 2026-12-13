# DFUI 字体与文字样式排查

2026-12-13 · Dragonflight 2.1 · 本地工作树 · 只读排查，未调整插件、补丁或存档。

**最值得先改的是战斗文字和设置预览。** 同一项设置在预览和游戏中会得到不同的字号、颜色和描边。其次是紧凑区域的文字宽度，再是搜索框、按钮、计数等同类控件的风格。金属主标题已经有统一入口。

## 1. 已确认的预览偏差

[预览公共函数](../modules/gui/samples.lua#L44) 从对象池取文字，统一写入白色、普通描边，未传字体时使用配置界面字体。每个示例再单独覆盖。实装则分别经过模块回调、原生模板、颜色选项和内联色码。以下比较按相同设置进行，字号均为画布自身缩放前的值。

| 场景 | 设置预览 | 游戏代码 | 影响与证据 |
|---|---|---|---|
| 玩家、目标姓名与等级 | 默认白字描边，开启职业色时染姓名文字 | DFUI 写入金色，玩家传 `NONE`、目标传空串。职业色选项给玩家和目标姓名加 48% 透明度的职业色底，队友才直接染字 | **着色对象不同**。[示例](../modules/gui/samples.lua#L435)、[玩家](../modules/unit/player.lua#L234)、[目标](../modules/unit/target.lua#L204)、[职业色](../modules/ui/nativecolors.lua#L16)。客户端后续刷新仍可能改色 |
| 生命渐变与资源色 | 66.4% 血量用 (1, .664, .1)，默认法力用 (.2, .4, 1) | 同一血量算得 (.836, 1, .5)，法力为 (.733, .8, 1)。按实际资源类型取色再向白色混合 | **预览显著偏深、偏橙**。仅在该模式生效时比较。[示例](../modules/gui/samples.lua#L443)、[实际公式](../modules/ui/nativecolors.lua#L2)、[默认法力](../modules/ui/colors.lua#L22) |
| 血量、法力与护盾 | 数值放不下就缩到最小 6，法力先限 11。护盾另建 9 或 11 号字，预留 35 宽 | 血量和法力直接应用各自的 8–20 号设置。护盾通过内联色码附加到血量，同字号、同描边 | **预览掩盖拥挤**。模拟把法力调到 18，预览记录 11。血量 15 时 +480 显示为 11。[预览](../modules/gui/samples.lua#L276)、[护盾](../modules/unit/shield.lua#L159)、[字号回调](../modules/unit/player.lua#L528) |
| 完整姓名板 | 姓名、等级和公会统一描边，字号限制为 8–28，公会再减 2 | 设置范围 6–64。姓名、等级、公会同字号，跟随所选字效。生命值减 2 且固定普通描边 | 选无描边、粗描边或单色时预览仍像普通描边。6 号时生命值仅 4 号。[定义](../data/plate_settings.lua#L28)、[示例](../modules/gui/samples.lua#L662)、[渲染](../modules/unit/plate_render.lua#L173) |
| 姓名板施法和层数 | 施法名最多 10，层数最多 10，默认走 GUI 字体 | 施法名和时间取姓名板字号、普通描边，层数跟随姓名板字体与字效 | 同一张预览中，减益计时已调用真实计时器，可复用这种做法。[示例](../modules/gui/samples.lua#L710)、[施法](../modules/unit/plate_combat.lua#L131)、[层数](../modules/unit/plate_combat.lua#L193) |
| 动作条普通冷却 | 示例 8 秒、2 秒均为白色 14 号 | 默认 14 号，小于 10 秒为红色 (1, .1, .1) | **紧急程度表达相反**。完整姓名板开启共用计时后，适用来源另走分段色。[示例](../modules/gui/samples.lua#L597)、[冷却](../modules/ui/cooldowns.lua#L73) |
| 单位光环 | 白红模式最后 3 秒整字变红，金色为 (1, .82, .1) | 白红模式数字白，红色只在 d/h/m 等单位后缀，纯秒数没有后缀。金色为 (1, .82, 0) | 模拟确认 3 秒、2 秒被预览染红。与上一行冷却偏差方向相反。[示例](../modules/gui/samples.lua#L253)、[格式](../modules/unit/auras.lua#L576)、[颜色](../modules/unit/auras.lua#L627) |
| 目标施法条、团队姓名 | 目标施法名 11 号，团队成员至多 11 号，均普通描边 | 两处都用白色 `GameFontNormalSmall`，受客户端模板影响 | 在 patch-Z 定义下是 13 号带阴影。[目标示例](../modules/gui/samples.lua#L173)、[目标实装](../libs/libcast.lua#L180)、[团队示例](../modules/gui/samples.lua#L136)、[团队实装](../modules/unit/raid.lua#L77) |

## 2. 可能影响阅读的尺寸问题

**测算口径**　按字体 cmap 和 hmtx 的字形前进宽度求和，再乘字号并除以 unitsPerEm。结果为界面单位，未包含字距微调、描边、像素取整和客户端回退。表中为风险估算，未确认屏幕上已经截断。

| 区域与条件 | 可用宽度 | 本机散装字库／patch-Z 内同名字库 | 判断 |
|---|---:|---:|---|
| 玩家 15 号，开启百分比、最大值和护盾，左右分别显示 `66%` 与 `3320/5000 +480` | 120 | 165.8／141.0 | 两套字库都超宽，尚未留左右间隔。默认隐藏百分比，需区分开关状态 |
| 玩家 15 号，隐藏百分比，`5000/5000 +12340` | 整条 130 | 147.3／127.2 | 长护盾仍可能顶出。默认护盾缩写关闭，居中另偏左 3 |
| 法力 18 号，两侧为 `53%` 和 `1590/3000` | 120，高 12 | 135.6／119.2 | 横向余量不足，高度也需实测。预览限 11 无法检验 |
| 团队默认宽 64，离线成员“离线 星辰法师”，按 13 号 | 60，高 12 | 81.8／81.5 | 模板与固定行高冲突，死亡前缀同样会占宽。紧凑模式整行也只有 12 高 |
| 完整姓名板编辑器，GUI 字号 150%，选 `PT-Sans-Narrow-Regular` | 按钮 196 | 209.2／206.9 | 弹出列表会扩宽，收起的按钮仍是固定宽，可能压到右侧。仅针对该编辑器的长选项 |

定位见 [血条与锚点](../modules/unit/player.lua#L136)、[百分比布局](../modules/unit/player.lua#L460)、[护盾选项](../modules/unit/shield.lua#L34)、[团队宽度](../core/tweaks.lua#L58)、[团队状态](../modules/unit/raid.lua#L108)、[姓名板下拉框](../modules/gui/plate_search.lua#L87)、[下拉框测宽](../modules/gui/tools.lua#L331)。

**存档差异**　本机一份有角色引用的账号档案中，玩家生命 16、目标生命 15，其余姓名、等级、法力均为 9，两边都隐藏百分比。源码两边生命默认同为 15。该档案使用 Prototype，GUI 字号倍率 1、小窗口开启。无法据此认定当前登录角色。不要为了修默认样式覆盖这类个人偏好。

## 3. 字体资源与继承

- [公共字体表](../core/tools.lua#L165) 有 12 个候选。本机散装 `Fonts/FRIZQT__.TTF`、插件内 `Prototype.ttf`、`BigNoodleTitling.ttf` 的 SHA-256 完全一致，前 12 位为 `622c4baee667`。各覆盖 6,763 个 U+4E00–9FFF 汉字，其余 9 个候选在该区间都是 0。**两个插件内选项必然同字形**，FRIZ 是否也相同取决于客户端取用的文件。
- 散装 Fonts 下 25 个 TTF 中 20 个与上述文件同哈希。另读本机 `Data/patch-Z.mpq`，包内 FRIZ、FZLBJW、FZBWJW、FZXHLJW 共享另一份字库，哈希前缀 `8569b0312a83`，覆盖 20,902 个基本汉字。不能只按路径推断字形，也不能只看散装文件推断最终加载优先级。
- [GUI 字体](../modules/gui/homeb.lua#L3) 描述明确限定配置界面。`globalFont` 在所有语言下只列 3 个候选。施法条、单位、地图、动作条、经验条分别用自己的设置，中文环境才缩减这些文本选项。拾取和掷骰直接使用 BigNoodleTitling，背包空格数字直接使用 Myriad-Pro。后者只显示数字和分隔符，缺少汉字不构成这里的缺陷。
- [完整姓名板](../data/plate_settings.lua#L184) 另用地区字体解析。默认启用地区保护时，中文客户端选择部分插件字体仍会回到客户端字体。编辑器按保存值显示名称，实际路径可能不同。编辑器左侧标签跟随菜单字号且上限 24，右侧下拉值则跟随 GUI 字号。[行同步](../modules/gui/plate_search.lua#L139)
- 有具体缺字风险。散装同哈希字库缺“標準字體”中的“標、準、體”和估算符号 `≈`，涉及[繁中标签](../modules/gui/plate_locale.lua#L224)与[生命估算](../modules/ui/tooltip.lua#L95)。patch-Z 的 FRIZ 有这些字，却缺[动作条简易距离圆点](../modules/bars/range.lua#L38) `•`。实际是否显示方框取决于字体路径和客户端回退。

### 同一模板随补丁变化

| 模板 | interface.MPQ、patch-6、patch-8 | patch-Z | DF 10.1 简中参考 |
|---|---:|---:|---:|
| GameFontNormalSmall | 10 | 13 | 15 |
| GameFontNormal | 12 | 15 | 15 |
| GameFontNormalLarge | 16 | 17 | 17 |
| NumberFontNormalSmall | 12 | 11 | — |
| NumberFontNormal | 14 | 12 | — |

读取各包 `Interface/FrameXML/Fonts.xml`。patch-Z 与本地 [XML 副本](../../../../_tools/patch-z-fonts/Interface/FrameXML/Fonts.xml#L55) 哈希相同。其 GameFontNormal 系列继承 MasterFont 黑影 (1, −1)，HighlightSmall 继承 Small 并改白。NumberFontNormal 系列另有描边。DF 10.1 [模板继承](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/sharedfontstyles.xml#L3)与[分语种字高](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/sharedfonts.xml#L40)仅作设计参照。照搬罗马字母的 10、12、16 会低估中文所需空间。

## 4. 同类控件的风格差异

下表按功能比较。折算字号只计面板自带固定缩放，用户调整的 UI、窗口和模块缩放还会继续生效。未显式设置阴影的文字仍可能继承模板阴影。

| 对象 | 当前实现与差异 | 建议 |
|---|---|---|
| 主标题 | [StylePanelTitle](../modules/panels/paperdoll.lua#L81) 统一 15 号、金色 (1, .82, 0)、无显式描边、黑影 (1, −1)、21 高标题条正中。法术书 0.90 和专业 0.85 都反向补偿，折算同为 15。[设置标题](../modules/gui/tools.lua#L11) 复用颜色与阴影，另走 GUI 字体倍率 | 保留。区分[人物页扩展状态白字](../modules/panels/character.lua#L409)、[拾取标题品质色](../modules/loot/loot.lua#L381)与普通窗口金字 |
| 同类红按钮 | [原生换肤](../core/tools.lua#L1247) 高 22 默认 15 号，长文最小 10。[自建按钮](../core/tools.lua#L1293) 高 24 默认 16，只按高度定字号。[交易按钮](../modules/panels/trade.lua#L249) 换肤后改成 14、空描边、偏移阴影。[专业“全部”](../modules/panels/tradeskill.lua#L1895) 按数量切 16/14/12 | 交易是有注释的例外，但公用刷新在宽度或文字变化时会重新写描边。将字效和长文适配一起交给现有工厂，避免二次覆盖 |
| 搜索框 | [社交](../modules/panels/social.lua#L198)和[公会](../modules/panels/social.lua#L2140)提示与输入都纯白，提示固定 13，输入继承 Small。[背包](../modules/bags/controls.lua#L73)提示 Normal、输入 HighlightSmall，在 patch-Z 下输入时从 15 变 13。[专业](../modules/panels/tradeskill.lua#L867)提示和正文同为 15，暗棕灰对暖白。[法术书](../modules/panels/spellbook.lua#L1521)提示为 Small 暖灰 | **优先统一**。同框提示与输入共享字体、字号、基线和阴影，仅用亮度区分。保留不同底材的色温 |
| 复选框 | [通用面板](../core/tools.lua#L302) 11 号描边，[法术书](../modules/panels/spellbook.lua#L1623)改 13 × .9 ≈ 11.7，[专业](../modules/panels/tradeskill.lua#L897)改 15 × .85 ≈ 12.8。GUI 独立复选框是 12 号、浅灰、描边 | 折算后差距小于原始数字。先对齐同面板的说明文字与基线 |
| GUI 控件 | [分组标题](../modules/gui/tools.lua#L21) 14 金色描边，页标题 15 金色黑影。[普通滑块](../modules/gui/tools.lua#L549) 12 白色描边，[颜色滑块编号](../modules/gui/tools.lua#L644) 10 白色空描边。[导航](../modules/gui/base.lua#L354) 14，150% 时只有“施法与姓名板”限为 18，其他项为 21 | 颜色编号在 70% 下只剩 7 号，小窗口再乘 .85。优先统一数字字效。六字导航限宽合理，18 号约宽 108，符合可用 110 |
| 法术书与专业 | [法术名](../modules/panels/spellbook.lua#L782) 14、次行 10，折算 12.6／9，金色和暗金。未学项深棕。[专业列表](../modules/panels/tradeskill.lua#L1353) 分组 17、内容 16，折算 14.45／13.6。[配方详情](../modules/panels/tradeskill.lua#L656) 标题白 18 无显式描边、正文白 16 有描边，折算 15.3／13.6 | 专业正文可能比标题更重，法术书次行偏小。先在各自底图上验读。保留未学状态、专业难度色和物品品质色 |
| 角色、装备、天赋 | [角色侧栏](../modules/panels/charactersidebar.lua#L699) 普通 11、分组 13、装备值 19，显式偏移阴影。[装备格](../modules/panels/iteminfo.lua#L110) 12 号描边、阴影偏移、72% 黑底。[天赋](../modules/ui/talents.lua#L36) 标签 11、说明 10、总计 17，有黑影。[节点](../modules/ui/talents.lua#L731) 12／10，粗描边加黑影 | 保留总计和节点层级。装备格同时用了三种增强对比手段，宜先比较去掉额外阴影的效果 |
| 物品名和计数 | [拾取](../modules/loot/loot.lua#L189)名称 15，[掷骰](../modules/loot/roll.lua#L378)名称 14，均为 BigNoodleTitling、计数 12、说明 11、普通描边。[背包](../modules/bags/slot.lua#L129)实物沿用原生 Count 加偏移，标记用 Small。[交易物品名](../modules/panels/trade.lua#L189)在原字号上加 1 | 物品名 1 号差异可保留。同尺寸图标优先对齐计数字体、右下角边距和阴影 |
| 社交列表 | [颜色表](../core/tools.lua#L1002)给出白与灰的基础层级，行刷新又按职业、等级、在线状态覆盖。[好友离线地区](../modules/panels/social.lua#L1045)用 50% 灰再乘 50% 透明度，[公会离线](../modules/panels/social.lua#L1988)用职业色乘 50% | 在深色背景上前者更容易消失。按最终显示状态统一离线辅助信息的亮度 |
| 战斗与常驻数字 | [玩家施法](../modules/cast/cast.lua#L175)默认 12 白字描边，目标施法继承 Small。[快捷键和宏](../modules/bars/bars.lua#L1047)默认 14／11.7，[经验和声望](../modules/xprep/xprep.lua#L10)为 12／11，均描边。[地图时间](../modules/map/map.lua#L38)默认 10、[延迟和帧率](../modules/micro/micro.lua#L651)为 8／9，不加描边 | 高变化底图保留数字描边。施法条的 showShadow 控制底图投影，不能代替字体阴影 |

### 相同时间的表达

按默认样式比较剩余 **75 秒**。普通冷却是绿色 `1m`，完整姓名板是白色 `75`，单位紧凑光环是白色 `2` 加红色 `m`，增益栏为白色 `01:15`，焦点减益为白色 `1m`。即使字号一致，向下取整、向上取整、保留秒数也会传达不同的剩余时长。

分别见[普通与共用冷却](../modules/ui/cooldowns.lua#L16)、[光环格式](../modules/unit/auras.lua#L576)、[焦点格式](../modules/unit/focus.lua#L376)。建议同类单位光环先统一取整，普通冷却和增益栏可以保留不同信息密度。

## 5. 颜色、描边和阴影的分布

以 [TOC](../Dragonflight.toc) 中启用的 171 个 Lua 文件为范围，剔除注释和函数定义。统计的是源码调用点，包含创建和后续更新，同一控件可能有多个调用点，工厂调用也可生成多行文字。

| 指标 | 数量 | 解读 |
|---|---:|---|
| CreateFontString | 164 | 65 处提供第三参数，存在模板继承。另有 4 处 SetFontObject |
| SetFont | 209 | 83 处首参直接写 FRIZ，另有 1 处将其作为备选。单位模块占 77 处，面板 43 处，GUI 25 处 |
| 字效参数 | 209 | 明写 OUTLINE 120、THICKOUTLINE 1、空串 27、省略 30、变量或表达式 31。省略含 GetFont 多返回值及还原场景 |
| SetShadowOffset / SetShadowColor | 11 / 3 | 显式偏移全部是 (1, −1)。标题、天赋常规字和天赋节点同时指定纯黑，其余只设偏移。阴影方向已一致，差别在继承来源和是否叠加描边 |
| SetTextColor | 326 | 229 处前三项为数值常量，共 60 种 RGB，合并相同 RGB 的不同透明度。白色 86 处、主金 39 处。其余 97 处动态取值 |
| 内联色码 | 215 | 49 种固定八位色码，含聊天、提示、诊断等。与 SetTextColor 分开计，不能相加当作可见颜色数 |
| StylePanelTitle | 30 | 包含中间工厂和同一面板重复应用，不能折算为 30 个窗口 |

**最适合收敛的颜色是同一状态下的近似色。** [预览选择按钮](../modules/gui/preview.lua#L107) 用 (1, .82, .24)，[变更页选择按钮](../modules/gui/changes.lua#L158) 用 (1, .82, .20)，[背包勾选菜单](../modules/bags/controls.lua#L343) 用 (1, .82, .25)。可共享一个选中色。主金约为 #FFD100，和内联 #FFD200 仅差一级，优先级低。职业、品质、难度、治疗、警告及羊皮纸深色有各自含义，应保留。

**描边要按底图分配。** 深色固定底的标题和正文可沿用标题黑影。动态图标上的数字适合普通描边，优先为天赋节点等小面积复杂背景保留粗描边。对原生模板先核实继承的阴影，再决定是否叠加描边。聊天的[可选描边](../modules/chat/native.lua#L175)已有保存、还原路径，应尊重用户设置。

## 6. 处理顺序与验证

1. **先处理信息误导和挤压。** 复用现有的实际配色、格式和字体选择逻辑生成示例。让玩家条和预览都用 [MeasureWidth](../core/tools.lua#L1399) 测量百分比、数值和护盾组合，再决定缩写与缩小顺序。团队名单按实际字体给状态留宽，名称复用 [TruncateToWidth](../core/tools.lua#L1356)。
2. **再统一同类控件。** 从搜索提示、操作按钮、滑块数字、同尺寸图标计数开始。保留现有标题工厂、模块字体和用户倍率。对需要回退的字体同时显示选择值与生效结果，不改旧档名称。
3. **最后校色。** 同屏检查默认、悬停、选中、禁用、离线五种状态。区分深色金属、羊皮纸、动态画面。优先处理过暗的离线信息和过重的小字，其余近似色随维护合并。

**已验证**　Lua 5.0.3 分别以 zhCN、enUS 参数运行 ui_typography、ui_panels、ui_character、ui_layout、ui_talents、ui_inventory、ui_trade、plate_render、plate_settings、plate_combat，并分别运行 ui_settings 的 0.7、1.0、1.5 倍，共 26 次，退出码全部为 0。另在 [ui_settings](../tests/ui_settings.lua#L497) 的临时副本里记录预览对象实际收到的字号、字效、颜色，复现第 1 节中的玩家、护盾、光环与动作条偏差。原测试通过仅代表现有断言成立。

**仍需实机验证**　未启动游戏。重点对照 15／16 号血量带长护盾、18 号法力、紧凑团队离线长名、姓名板无描边与粗描边、150% 下拉框、繁中标签和距离圆点。实际 MPQ 与散装字体加载顺序、原生模板最终阴影、字形回退和遮挡以客户端为准。
