# DFUI、Dragonflight 与《无限》的字体对照

**简中界面最明显的差异是信息密度。** Dragonflight 10.1 的普通字和小字都可以是 15 号，DFUI 用 11–14 号承担多数面板内容。DFUI 的主金、白、禁用灰已经接近参考版。更值得调整的是正文与辅助信息的层级、按钮切换状态时的字效，以及同一字体在不同语言里的处理。

本文记录本轮修改后的规则。旧版见[历次整改与验收](typography-execution-2026-12-13.md)。下文的字号均为逻辑高度，取自 XML 或 Lua，未乘最终屏幕缩放。XML 的基础色可能被运行时的职业、难度、品质和警告色覆盖。

## 字体由哪几层决定

| 来源 | 字体定义 | 使用时如何选择 |
| --- | --- | --- |
| [Dragonflight 10.1.0.50000](../../../../_references/dragonflight_ui/INDEX.md) | [SharedFonts](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/sharedfonts.xml) 和 [Fonts](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/fonts.xml) 按字母表定义文件、字高、描边和阴影 | [SharedFontStyles](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/sharedfontstyles.xml) 和 [FontStyles](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/fontstyles.xml) 通过继承组合颜色与对齐，控件再选样式 |
| [《无限》1.60.1.71346](../../../../_references/forever_ui/INDEX.md) | [清单](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Fonts_Shared/Blizzard_Fonts_Shared.toc) 拆分 Shared、Mainline、Game 与 Glue | [共享样式](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Fonts_Shared/Shared/FontStyles.xml) 增加具名颜色和可缩放角色，Camelot 可替换具体控件模板 |
| DFUI 1.12 | [字体解析和登记](../core/tools.lua) 选择文件，[公共排版](../core/typography.lua) 提供字号、颜色、适配与字效 | 游戏面板、设置、单位框体、完整姓名板分开选字。原生 FontString 还可能带模板阴影。单调 `SetFont` 不足以表达最终效果 |

按上述文件加载顺序，以名称去重、同名取末次定义。[离线解析](../tests/typography_reference.py)读到 Dragonflight 的 155 个 FontFamily、203 个顶层 Font，以及《无限》的 174 个 FontFamily、253 个顶层 Font。其中《无限》有 25 个 Font 显式标记 `canBeUserScaled`。统计含共享文件中的 Glue 名称，不加载独立 Glue 文件，不能当作实际在屏幕上使用的样式数。

### 字体名与本机实际字形

- Dragonflight 与《无限》的简中普通字主要用 ARKai_T，数字常用 ARKai_C，提示正文用 ARHei。英文分别常用 FRIZQT__、ARIALN。繁中普通字多用 blei00d，数字依角色用 arheiuhk_bd 或 ARKai_C。即使是同一个控件，也可能混用名称、等级和血量三套定义。
- DFUI 的游戏面板以客户端 FRIZQT__ 为入口。菜单保留 12 个标识，Prototype 与 BigNoodleTitling 合并展示，旧标识仍能读取。设置页包含中文，英文客户端也会过滤不支持中文的全局字体。完整姓名板另有[区域字体策略](../data/plate_settings.lua)。字体选择保护按文件生效，无法保证每个生僻字或繁体字都有字形。
- 本机散装 FRIZQT__、ARKai_T、ARKai_C、ARHei、blei00d、ARIALN 和上述两份随附文件的 SHA-256 前 12 位均为 `622c4baee667`，基本汉字区覆盖 6,763 个码位。patch-Z 的 FRIZQT__ 为 `8569b0312a83`，覆盖 20,902 个。换用同内容文件不会改变字形。保留客户端路径，实际优先加载哪份文件仍需在客户端确认。

## 同一控件的实际差异

下表以简中为主。黑影指黑色、偏移 (1, −1)，描边指普通 OUTLINE。两版参考相同的地方合并列出。DFUI 数字取新档默认值，括号内说明何时会改变。

| 角色 | Dragonflight 10.1 | 《无限》 | DFUI 现状与差异 |
| --- | --- | --- | --- |
| 金属窗标题 | GameFontNormal，15 金，黑影 | 同字高和阴影，普通色引用 NORMAL_FONT_COLOR | [统一标题栏](../modules/panels/paperdoll.lua) 16 金黑影，保留一级强调 |
| 设置分组和选项 | GameFontHighlightLarge / GameFontNormal，17 白 / 15 金，黑影 | 同模板。另有可缩放标题 16、正文 14 | [自动排版卡片](../modules/gui/elem.lua) 由 14 / 13 改为 16 / 14。分组白，启用项金，禁用灰，缩进子项 12，附注 11。固定布局沿用自己的字号 |
| 搜索 | [搜索模板](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/shareduipaneltemplates.xml) 输入为 ChatFontNormal，ARHei 14 白。提示为 GameFontDisableSmall，ARKai_T 15 灰 | [输入框模板](../../../../_references/forever_ui/Interface/AddOns/Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml) 继承相同两种样式，提示色引用 DISABLED_FONT_COLOR | 输入与提示统一为同一字库、基准 13，输入白、提示暖灰，均无描边、带黑影。避免切换焦点时字高跳变 |
| 红色操作按钮 | 普通金、悬停白，15 描边加黑影。禁用灰，仅黑影 | 同样的三态字体 | 高 22 / 24 对应 13 / 14，可缩到 10。已补齐黑影和禁用去描边。交易文字沿用仅黑影 |
| 玩家和目标姓名 | GameFontNormalSmall，15 金黑影 | 同角色 | 默认 12，明确设置黑影，无描边。保留职业色底和已有姓名字号 |
| 玩家和目标等级 | GameNormalNumberFont，12 金描边，无影 | Mainline 同左。Camelot 用 WhiteLargeNumberFont，16 白描边，另配圆底 | 保留默认 10 与原金色。简繁中使用描边、清阴影，其余语言使用黑影、无描边。未移植圆底和 16 号大数字 |
| 血条文字 | TextStatusBarText，12 白描边，无影。Large 为 15 | 同左 | [生命和法力](../core/typography.lua) 默认 15 / 11，百分比上限 11，按当前宽度与护盾合排。保留渐变和资源色 |
| 物品数量 | NumberFontNormal，12 白描边，无影 | 同字效，色值引用 HIGHLIGHT_FONT_COLOR | [背包](../modules/bags/slot.lua)、[拾取](../modules/loot/loot.lua) 共用 12 号描边，清额外阴影。品质仍由物品标记和名称表达 |
| 动作条快捷键 | NumberFontNormalSmallGray，11、60% 灰、普通描边 | 同左 | [动作条](../modules/bars/bars.lua) 默认 10 × 1.4 = 14，主金描边，用户可调。比参考版醒目，可能与冷却争夺注意力，暂保留玩家偏好 |
| 羊皮纸与说明 | GameFontBlackSmall 为 12 黑无影，QuestFont 为 14 黑无影，QuestTitleFont 为 17 黑字配棕金影 | 同左 | [法术书](../modules/panels/spellbook.lua) 名称 14、附注 11。锁定项落在浅底时改深棕并清影，有底纹时用金或白加黑影 |
| 鼠标提示 | GameTooltipHeaderText / GameTooltipText 为 16 / 13，基础白，无描边无影 | 同左 | 通用提示交给 1.12 的 GameTooltip，局部设置行色。不能据此认定本机原生提示也以 16 / 13 渲染 |

**几个容易误读的名称**

1. `GameFontNormalSmall` 和 `GameFontNormal` 英文为 10 / 12，简繁中均为 15 / 15。简中 `GameFontNormal_NoShadow` 是 13，直接换样式还会改变字宽。
2. `NumberFont_OutlineThick_Mono_Small` 的简中成员用 FRIZQT__ 11，XML 明写普通描边，并未声明单色。完整姓名板的 THICKOUTLINE 和 MONOCHROME 继续尊重用户选项。
3. `Number14FontGreen`、`Number14FontRed` 的简中成员实际为 12，只有黑影。数字的用途决定字效，图标上方的计数、面板内的增减值和资源条读数需要分开处理。

## 具体采用了哪些设计

**设置文字跟随可用空间。** 两版设置行都选择大号白标题和普通金选项，见 [10.1 控件](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/settings/blizzard_settingcontrols.xml) 和[《无限》控件](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_SettingControls.xml)。本轮从《无限》的 [UserScaledFontSystem_Header / Body](../../../../_references/forever_ui/Interface/AddOns/Blizzard_Fonts_Shared/Shared/Fonts.xml) 借用 16 / 14 与黑影，沿用设置控件配色和 DFUI 现有倍率。选项列宽、折行和行高使用同一正文基准。数值、预览模型、姓名板和固定高度按钮各自适配。

| 设置字体倍率 | 自动卡片标题 | 主项 | 搜索输入与提示 | 缩进子项 | 附注 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 70% | 12 | 11 | 10 | 9 | 8 |
| 80% | 13 | 12 | 11 | 10 | 9 |
| 100% | 16 | 14 | 13 | 12 | 11 |
| 150% | 24 | 21 | 20 | 18 | 17 |

设置倍率与游戏内置缩放分开。法术书固定 0.90，专业固定 0.85。以正文 13 为例，局部字号分别取 14 和 15，显示高度约为 12.6 和 12.75。若再叠用户窗口缩放，实际屏幕字高会继续变化。

**颜色、描边和阴影分别切换。** 主金 (1, .82, 0)，白 (1, 1, 1)，禁用灰 (.5, .5, .5)。选中金 (1, .82, .24) 与暖灰提示 (.78, .74, .65) 属于 DFUI。具名颜色保留参考库的常量名，未从名称推断精确 RGB。[10.1 按钮](../../../../_references/dragonflight_ui/_wtl_extract/interface/sharedxml/shareduipaneltemplates.xml)和[《无限》按钮](../../../../_references/forever_ui/Interface/AddOns/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml) 都单独指定禁用字体。DFUI 自建和原生换肤按钮始终按启用状态测宽，避免禁用、恢复时字号跳变。按下仅换底图。

**控件复用时清除上一次的样式。** 原设置搜索先给两者套用面板字体，随后只重设输入框，导致提示首次显示时可能用错字库。现在首次创建即传入同一字体，切换字体时两者同步。游戏面板复用时解除跟踪。候选工作区也统一了输入与提示的字号。等级数字按 [10.1 玩家框体](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/playerframe.xml) 与[目标框体](../../../../_references/dragonflight_ui/_wtl_extract/interface/framexml/targetframe.xml) 的语言规则切换。对照[《无限》等级模板](../../../../_references/forever_ui/Interface/AddOns/Blizzard_UnitFrame/Camelot/PlayerFrameTemplates.xml)及其[圆底定位](../../../../_references/forever_ui/Interface/AddOns/Blizzard_UnitFrame/Camelot/PlayerFrame.lua)，大号白字依赖另一套布局。现有紧凑框体继续使用玩家选定字号。

## 复测与边界

在插件根目录执行。前两项需要本地参考库或字库。完整回归使用隔离副本，不读取真实角色存档。

~~~powershell
python -X utf8 tests/typography_reference.py
python -X utf8 tests/typography_fonts.py ../../../_tmp/dfui-native-tests/lua50.exe
python -X utf8 tests/run_native.py ../../../_tmp/dfui-native-tests/lua50.exe
~~~

本轮三项均通过。Lua 5.0.3 回归覆盖 186 个清单脚本、8 种客户端语言的基础检查、简中与英文界面套件，以及两种语言各 9 档设置字号。新增断言见[按钮及多语言字效](../tests/ui_typography.lua)、[实装字号回调](../tests/ui_layout.lua)和[设置及预览](../tests/ui_settings.lua)。

| 本机前进宽度复测 | 散装 FRIZ | patch-Z FRIZ |
| --- | --- | --- |
| 150% 默认搜索提示，输入区 314 | 20 号，300.0 | 20 号，300.0 |
| 66% 与 3320/5000，限宽 120 | 15 号，114.4 | 15 号，99.5 |
| 同行再加 +480 护盾 | 10 号，115.3 | 12 号，115.5 |
| 100% 与 12345/12345，限宽 54 | 6 号，缩写后 49.5 | 6 号，原值 52.2 |

测试使用真实字形前进宽度与 Lua 排版逻辑，未模拟像素取整、描边外扩和光栅化。本轮未在游戏中截图验证。优先复查 70% 下的细字、150% 下的长分组名称及推荐字号按钮、禁用后再启用的原生邮件按钮，以及中英文等级在亮色头像底纹上的辨识度。此次字体修改仅涉及 Lua，不改字体文件、MPQ、TOC 或存档，已加载该插件时可用 `/reload`。
