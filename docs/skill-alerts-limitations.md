# 《无限》71346 与 Octo 1.12 技能提醒差异

[使用方法](skill-alerts.md) · [原版源码清单及校验值](../../../../outputs/DFUI-skill-alerts/source-audit-k0y78t0i.json) · [逐条未匹配清单](../../../../outputs/DFUI-skill-alerts/unmapped-71346.csv)

**结论**　《无限》六种提醒事件中，四种已接入，另两种缺可靠信号。606 条原始配置中 497 条有候选映射，109 条未可靠对应。多条配置可能指向同一技能，一个配置也可能代表多个等级或变体。映射数不能用作功能完成率。

## Octo 1.12 暂时无法等价实现的部分

范围为现有客户端和项目依赖，不增加 DLL。[公开接口名称检查](../../../../outputs/DFUI-skill-alerts/api-names-71346.json) 仅检查本地 WoW.exe、SuperWoWhook.dll 和 UnitXP_SP3.dll 的字符串。未找到可靠调用途径的项目仍待运行时核验，不能据此断言所有服务器版本均不支持。

| 《无限》能力 | Octo 缺口和本次处理 |
|---|---|
| ChargeGained 恢复一层 | 缺可核实的 GetSpellCharges、逐层计时和恢复事件。未开放。光环层数和道具数量不能代表技能充能。 |
| PandemicTime 进入续期窗口 | 缺 GetRefreshCarryOverDuration 返回的真实可继承时长。未开放。自定剩余秒数单独提供。 |
| 原生技能集合、玩家条件、覆盖技能、图腾 | 缺 C_CooldownViewer、完整 PlayerCondition 和动态替代链，未核实 GetTotemInfo。改用职业表、法术书、天赋和可见光环。图腾、宠物及条件替换可能不完整。 |
| 公共冷却、可用性 | 缺原版公共冷却标志及规则。OnCooldown 忽略不超过 1.5 秒的冷却，可能漏掉真正的短冷却。Available 在到期时复读，保留延迟帧和动作条翻页时的到期提醒。提前重置仍可能不播。冷却结束不保证资源、姿态或距离满足施法条件。 |
| 光环实例与团队私有光环 | 缺 auraInstanceID 和原版私有光环接口。OnAuraApplied、OnAuraRemoved 观察自身增减益与目标减益，同名多来源不猜计时，切目标或换装重新取样。团队过滤与获得动效适用于 DFUI 已显示的队员增益位，不能显示客户端未公开的效果。 |
| 物品类别最近使用来源 | 缺 GetLastCategoryCooldownSource。跟踪两个饰品槽、29 个已核对的消耗品 ID 和手工指定物品。被动饰品仍需填实际光环名。 |
| 动态文字转语音 | 未核实客户端实时朗读接口。改用八语预生成的 3,200 个名称文件。自定义名字、未收录名称没有朗读选项。繁中使用普通话合成。 |

## 配置表逐项核对

来源为 1.60.1.71346 的 [CooldownSet](https://wago.tools/db2/CooldownSet/csv?build=1.60.1.71346)、[CooldownSetSpell](https://wago.tools/db2/CooldownSetSpell/csv?build=1.60.1.71346)、[CooldownSetLinkedSpell](https://wago.tools/db2/CooldownSetLinkedSpell/csv?build=1.60.1.71346)、[ChrSpecialization](https://wago.tools/db2/ChrSpecialization/csv?build=1.60.1.71346) 和 [SpellName](https://wago.tools/db2/SpellName/csv?build=1.60.1.71346&locale=zhCN)。[留存原表](../../../../outputs/DFUI-skill-alerts/source-71346/) 与 Octo 的 Spell、SkillLineAbility、SpellIcon 交叉比对。保留原始类别、顺序、隐藏标记和关联 ID 的核对记录。

| 职业基础表 | 有映射 | 未匹配 | 合计 |
|---|---:|---:|---:|
| 战士 | 66 | 6 | 72 |
| 圣骑士 | 59 | 11 | 70 |
| 猎人 | 45 | 9 | 54 |
| 盗贼 | 44 | 4 | 48 |
| 牧师 | 50 | 7 | 57 |
| 萨满 | 57 | 12 | 69 |
| 法师 | 48 | 8 | 56 |
| 术士 | 39 | 8 | 47 |
| 德鲁伊 | 62 | 8 | 70 |
| [基础表小计](../../../../outputs/DFUI-skill-alerts/forever-71346-mapping.csv) | 470 | 73 | 543 |
| [另附条件集合](../../../../outputs/DFUI-skill-alerts/forever-71346-conditions.csv) | 25 | 36 | 61 |
| 装备槽 | 2 | 0 | 2 |
| 合计 | 497 | 109 | 606 |

- 原图所示圣骑士基础表缺 11 条，去重后涉及圣光守望、迅捷审判、圣殿骑士壁垒、解封之怒、钢铁信条、以盾为誓、圣光灌注、圣光誓约。未匹配表示没有可靠的对应关系，不能推定技能一定不存在。仅中文同名也可能对应不同技能。
- 基础表有 29 条记录自身带 PlayerConditionID，已计入 543 条。另附条件集合按集合条件统计，匹配到的 16 条种族和 9 条牧师记录还要在角色法术书中查到才加入。两者都无法完整还原原版条件判定。
- 原表 200257、200258 分别使用从零起算的 12、13，适配到 Octo 的 13、14。物品技能和物品本身分别核算，例如术士职业表的治疗石条目未匹配，背包治疗石仍能按 ID 跟踪。
- 该版本九职业各有一条非宠物专精记录。使用职业标识和对应分享标签，按角色保存布局，不按天赋树点数猜测专精。

## 界面和交互的实现边界

| 范围 | 本轮结果及待核对项 |
|---|---|
| [设置窗](../modules/gui/skill_alerts.lua) | 参照原版设置 XML 的尺寸和行列，复用巨龙风格控件。使用职业圆形图标。空组和双饰品空格随折叠隐藏。支持搜索压暗、相邻落位、前后插入、非法提示、取消和右键分组。Octo 在拿起期间用临时鼠标接收层处理外围点击。实机松键、边缘裁切和层级待验。 |
| [提醒](../modules/ui/skill_alerts.lua) | 普通条目三条上限，同一事件允许不同颜色。团队一条视觉。两种动效各五色。动作条触发和剩余秒数属于扩展，不计入原版六种事件。资源、范围、触发状态依赖可识别的可见直接技能槽，宏不猜测。 |
| [团队与 HUD](../modules/ui/skill_hud.lua) | 接入 DFUI 普通小队增益和团队框架现有六个位置。按绑定单位和光环变化去重，保留持续治疗及护盾优先级。原生私有框体、其他插件的框体不在覆盖范围内。设置打开时预览，关闭后回到原显隐规则。 |
| [布局](../modules/ui/skill_layout.lua) | 首次改默认档建副本，恢复按快照，拖动顺序单独保存，老档保留。原版命令入口由 DFUI 设置与 /dfalerts 代替。八语加载已测，部分文本回退到英语或简中，缺本地名称时部分灰图无法确认。 |
| [导入导出](../modules/ui/skill_share.lua) | 支持 DFCD1 和《无限》编码 1、数据 v5 的同职业单布局。原版路径使用 CBOR、DEFLATE 和 Base64。已测本地往返及独立生成的压缩样例。未映射项目、扩展事件和一对多合并可能损失信息，保留源字符串。尚无两端实机互导结果。 |
| [声音清单](../../../../outputs/DFUI-skill-alerts/sound-map-71346.csv) | 七组 93 个音效支持试听。67 个使用本地 71346 资源并核对 [71346 音效表](https://wago.tools/db2/SoundKitEntry/csv?build=1.60.1.71346)。另 26 个短音按相同 SoundKit ID 从[公开音效表](https://wago.tools/db2/SoundKitEntry/csv)和 [CASC 音频](https://wago.tools/api/casc/7962218)补齐，未证明与 71346 音频逐字节相同。 |

## 验收

**离线**　插件目录运行 `python -B tests/run_skill_alerts.py --matrix`。[Lua 5.0 日志](../../../../outputs/DFUI-skill-alerts/isolated-i8tf16dr.json) 为 298/298。主 TOC 与兼容 TOC 各跑 zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR 和设置字号 0.7 到 1.5，步长 0.1。共 144 个九职业技能用例、144 个设置入口用例，均覆盖 1366×768、1920×1080、2560×1440、3440×1440 和独立 UI 缩放 0.8、1.0。另有 10 个关联用例。新增检查覆盖总开关、旧物品移除、单图标编辑宽度、默认避让、中心线吸附与 Alt、审判倒计时和延迟翻页后的声光提醒。[边框光圈测量与清理记录](../../../../outputs/DFUI-skill-alerts/skill-rim-20270101-131844.json) 覆盖 30 帧流光的两轴亮边。另测 22、30、38、40、50、64、72 七档图标尺寸、每圈 32 个角度及快捷按钮开关、拖动、隐藏和归位。贴图坐标的离线测量无法证明实机像素精度。[音频解码检查](../../../../outputs/DFUI-skill-alerts/audio-71346.json) 3,293 个文件全部可解码。测试使用隔离副本，未写入真实角色存档。

**2027-01-01 快捷按钮与说明**　[分阶段验收与实机截图](../../../../outputs/DFUI-skill-alerts/skill-live-20270101-133149/report.md)。新版金壳怀表、分组说明和悬停边缘通过离线检查，待玩家实机核对。截图记录的是更换最终图标前的客户端。

**实机待验**　按用户截图同一角色、分辨率、有效缩放和语言复核第一组标题、空格、折叠、图标顺序与滚动裁切。对照相同状态测静态边缘物理像素偏差。逐项检查战斗重置、施法、切目标、同名增益、队员更换、换装、死亡复活、音量与发音、快捷键冲突、跨客户端互导、重登恢复。离线测试不验证渲染、服务器行为或真实战斗触发时机。
