# Dragonflight 文档索引

[安装、升级和常用命令](../README.md) · [加载清单](../Dragonflight.toc) · [离线测试入口](https://github.com/aymmmmmm/Dragonflight/blob/main/tests/run_native.py)

## 按使用场景查找

| 想做什么 | 推荐阅读 |
| --- | --- |
| 移动框体、放置技能或设置快捷键 | [编辑模式与快捷绑定](interaction-modes.md) |
| 核对面板开关、排列、分页与物品操作 | [11 类面板逻辑与验收](panel-logic-acceptance.md) |
| 找设置、预览界面或恢复默认值 | [设置与预览](settings-guide.md) · [选项清单](settings-player-index.csv) |
| 导入配置、迁移旧插件或排查冲突 | [升级与恢复](native-tweaks.md) · [姓名板设置与导入](native-plates.md) · [原生增强验收](native-acceptance.md) |
| 调整团队框架、查看伤害与仇恨 | [团队框架与兼容性](raid-unification.md) · [战斗统计窗口与数据范围](combat-meter.md) |
| 检查装备、保存套装或查询库存 | [角色面板与换装](character.md) · [装备信息与观察](iteminfo.md) · [背包、银行与快照](inventory.md) |
| 查找技能、规划天赋或排查制作条件 | [天赋与法术书](panel-learning-states.md) · [配方与场地判断](panel-recipe-status.md) |
| 维护界面和字体 | [面板风格](dragonflight-style-design.md) · [三版字体对照](typography-comparison.md) · [历次字体验收](typography-execution-2026-12-13.md) · [文档维护](docs-maintenance.md) |

下方保留各阶段的设计方案和排障记录。查看旧文档时，请以当前分支的加载清单和实际代码核对功能状态。源码引用优先按文件路径和函数名定位。

---

## 一、顶层规划与对比

- [DFUI 分阶段优化计划 · 巨龙时代对齐与《无限》体验改进](forever-alignment-execution-plan.md) · 编辑、绑定、布局、字体、图集、设置与面板专项的修改清单和验收标准

- [团队框架冲突与统一方案](raid-unification.md) · DFUI、ShaguTweaks-extras、NotGrid 的接管规则、布局预设与八向光环
- [第二轮高频事件优化](event-performance.md) · 背包、银行、姓名板和动作条的离线对照与实机验收项
- [团队框架三方对照与整合提案](raid-comparison.md) · [交互对照图](raid-comparison.html) · 首页简化、功能取舍与迁移映射

- [巨龙时代 10.1 面板风格与验收](dragonflight-style-design.md) · 天赋、角色、专业、法术书与共用搜索框
- [第二阶段 · 通用框体](panel-frame-design.md) · 四窗标题与关闭键、页签状态、滚动条及内框验收
- [第三阶段 · 字体与基础控件](panel-controls-design.md) · 法术书重置键、专业追踪窗、复选框与四窗提示验收
- [第四阶段 · 空白页面与操作提示](panel-feedback-design.md) · 专业展开、法术书无结果、角色空列表和空天赋方案
- [第五阶段 · 图标、槽位与交互状态](panel-icon-states.md) · 天赋满级、材料悬停、产量、被动技能与装等颜色
- [第六阶段 · 专业配方与制作条件](panel-recipe-status.md) · 材料布局、场地判断和制作提示
- [第七、八阶段 · 天赋与法术书](panel-learning-states.md) · 加减点限制、依赖高亮、未学条件、动作条等级与原页定位

- [角色面板与一键换装](character.md) · 《无限》对照、操作、属性来源和兼容边界

- [第十阶段 · 战场排队与计分板](battlegrounds.md) · 快捷入口、场次、入场确认、阵营筛选和战场目标

- [DFUI 自研背包](inventory.md) · [背包与银行优化方案](inventory-optimization.md) · 三种布局、整理与出售保护、银行及跨角色快照

- [三插件替换方案](shagu-replacement-plan.md) · [逐项源码核对](replacement-coverage.md) · [执行逻辑回归](behavior-regression.md) · [原生姓名板与迁移](native-plates.md) · [姓名板回归记录](native-plates-results.txt)
- [原生增强升级与恢复](native-tweaks.md) · [61 项验收](native-acceptance.md) · [数据核对](native-data.md)

- [DFUI 界面优化方案与执行记录](ui-optimization-2026-12-12.md) — 29 项代码调整、回归结果与实机复验范围。
- [界面排查与对齐清单](ui-audit-2026-12-12.md) — 2026-12-12 布局、字体和交互问题，附复现条件与验收建议
- [dragonflight-work-plan.md](dragonflight-work-plan.md) — DFUI 优化总体工作计划：从 DF3 / Reloaded 借鉴功能分阶段增强（命名空间 DFRL→DFUI 迁移见 `core/core.lua`）
- [dragonflight-execution-plan.md](dragonflight-execution-plan.md) — 优化执行方案 + 待办状态审计（2026-06-01 按当前 `.toc`/`modules/` 复核）
- [dragonflight-optimization-guide.md](dragonflight-optimization-guide.md) — 优化参考指南：逐项标注从 Reloaded / DF3 借鉴功能的当前完成状态
- [dragonflight-feature-discovery.md](dragonflight-feature-discovery.md) — 三仓库功能深度挖掘清单（含「隐藏宝石」，已落地项标 ✅）
- [dragonflight-comparison.md](dragonflight-comparison.md) — DFUI / Reloaded / DF3 三仓库代码架构 + 功能覆盖深度对比
- [dfui-vs-df3-comparison.md](dfui-vs-df3-comparison.md) — Dragonflight v2.1 vs Dragonflight3 v1.1.5 深度对比报告
- [dragonflight-review-reflection.md](dragonflight-review-reflection.md) — v2.0.0 全面回顾与反思（对照 4 份 `_dev/` 参考包，Tier 1/2 缺口现状已补注）
- [modules-overview.md](modules-overview.md) — 其余 P2 模块速览：施法条/背包/地图小地图/微型菜单/经验声望条/提示框/聊天/通用美化/滚动条

## 二、面板美化（modules/panels/）

- [panel-skinning-design.md](panel-skinning-design.md) — 面板美化总设计：统一 DF 金属边框风格（工厂本体 `paperdoll.lua`）
- [panel-skinning-progress.md](panel-skinning-progress.md) — 面板美化实施进度表（19 个已美化面板，分 Phase）
- [panel-known-issues.md](panel-known-issues.md) — 面板已知问题（一～四节为旧「换皮 vanilla」方案遗留，多数随全自制 `tradeskill.lua` 作废）
- [profession-panel-design.md](profession-panel-design.md) — 专业技能面板 UI 重构设计（全自制，DF retail 专业背景画风格，`modules/panels/tradeskill.lua`）
- [profession-panel-debug.md](profession-panel-debug.md) — 专业技能面板调试记录（已解决问题 + 选中态/折叠/训练点修复，`tradeskill.lua`）
- [social-panel-design.md](social-panel-design.md) — 社交面板设计：好友/查找/公会/团队四 tab DF 复刻（`modules/panels/social.lua`，UIPanel 互斥保活）
- [guild-panel-design.md](guild-panel-design.md) — 公会面板设计：全自制 row 脱钩 vanilla 双 mode 视图（`social.lua` 公会逻辑块）
- [worldmap-panel-design.md](worldmap-panel-design.md) — 地图标点、任务目标高亮、筛选菜单及性能验证
- [questlog-v2.md](questlog-v2.md) — 独立任务日志、地图联动与验收记录
- [spellbook-layout-analysis.md](spellbook-layout-analysis.md) — 法术书布局新基线（550×580 / 右侧竖向 Tab / 羊皮纸贴金属内边，`modules/panels/spellbook.lua`）
- [spellbook-inner-border-problem.md](spellbook-inner-border-problem.md) — 法术书羊皮纸内框排障记录（已放弃独立内框，改 retail 整张拼图直出）
- [spellbook-comparison.md](spellbook-comparison.md) — D3 SpellBook vs ModernSpellBook 架构对比分析（外部插件调研）

## 三、单位框体与光环（modules/unit/）

- [unit-frames-design.md](unit-frames-design.md) — 单位框体设计：玩家/目标/宠物/ToT/小队/PvP 复刻（`player.lua`/`target.lua`/`mini.lua`/`pvp.lua` + `core/statusbar.lua`）
- [auras-implementation.md](auras-implementation.md) — 光环系统代码级实现：计时分层落地 + libdebuff + 四色分类 + buff bar（`modules/unit/auras.lua`）
- [aura-timer-design.md](aura-timer-design.md) — 光环计时器设计原则：按单位类型分层计时 + LookupDuration 回退规则

## 四、动作条与施法（modules/bars/）

- [actionbars-design.md](actionbars-design.md) — 动作条系统设计：Bars / RangeIndicator / Orbs 三模块（`modules/bars/bars.lua`/`range.lua`/`orbs.lua`）

## 五、拾取（modules/loot/）

- [loot-module-progress.md](loot-module-progress.md) — 拾取模块设计、实现与踩坑总结（**当前权威**，取代下方两份归档稿）

## 六、天赋（modules/ui/）

- [dragonflight-talent-planning.md](dragonflight-talent-planning.md) — 天赋规划/模拟功能设计（已实现，`modules/ui/talents.lua`，数据存 `DFUI_CUR_PROFILE['TalentPlans']`）

## 七、配置与发版

- [配置窗口重构](settings-redesign.md) · [逐项复核与修复](settings-redesign-review.md) · [逐键归属](settings-redesign-map.md) · [导航](settings-implementation-1.md) · [布局与预览](settings-implementation-2.md) · [搜索与回退](settings-implementation-3.md) · [整体回归](settings-regression-results.txt)
- [设置查找、恢复与预览](settings-guide.md) · [搜索方案](settings-phase1.md) · [设置管理方案](settings-phase2.md) · [预览方案](settings-phase3.md)
- [config-system.md](config-system.md) — 配置系统总架构：`DFUI.defaults` / `tempDB` / SavedVariables 三层数据流
- [profile-export-import-lessons.md](profile-export-import-lessons.md) — 档案导入导出经验：setfenv 影子变量导致 `_FramePos` 不生效根因（`core.lua` RunMods/GetEnv）
- [frame-position-export-design.md](frame-position-export-design.md) — 框架位置导出设计（**未实现的设计方案**，AbsToRel/RelToAbs 待落地）
- [release-workflow.md](release-workflow.md) — 发版流程：纯手工，无 CI，语义化 git tag + GitHub Release

## 八、工厂与范式

- [factory-functions.md](factory-functions.md) — 工厂函数与复用范式总览（`CreatePaperDollFrame`/`CreateRedButton` 等，函数签名 + 文件:行 + 已知坑）

## 九、文档自身

- [docs-maintenance.md](docs-maintenance.md) — 文档维护规范：事实源=代码、待实证标注、归档约定

---

## 十、_archive/ 已归档

> 内容已被现行文档取代，仅作历史排障留存。顶层同名文件为重定向桩，正文在 `_archive/`。

- [_archive/loot-module-design.md](_archive/loot-module-design.md) — 拾取模块初版设计稿（已被 `loot-module-progress.md` 取代）
- [_archive/loot-module-implementation.md](_archive/loot-module-implementation.md) — 拾取模块初版实现细化（已被 `loot-module-progress.md` 取代）
- [_archive/spellbook-ui-design.md](_archive/spellbook-ui-design.md) — 法术书 UI 旧设计稿（2026-04-11，750×530/28 按钮，已被 `spellbook-layout-analysis.md` 取代）

顶层重定向桩（指向上述 `_archive/` 正文，保留以防外部链接失效）：
[loot-module-design.md](loot-module-design.md) · [loot-module-implementation.md](loot-module-implementation.md) · [spellbook-ui-design.md](spellbook-ui-design.md)
