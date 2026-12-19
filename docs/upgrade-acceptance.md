# Dragonflight-Fix 升级验收

2026-12-19，Windows，离线测试使用隔离目录与合成存档。未写入真实 WTF，未启动或关闭客户端。

## 离线通过

- `python tests/upgrade.py` 使用 Windows PowerShell 运行迁移与回滚脚本，模拟无客户端进程。覆盖无存档、旧插件仍在、损坏字段、多个账号与角色、新旧并存、重复运行、损坏备份拦截、恢复原文件与 .bak、回滚前另存、写入冲突撤回。原文件逐字节比对。仅检查存档标志字段和复制完整性，不解析或执行玩家存档。
- `python tests/run_native.py <lua50.exe>` 使用 Lua 5.0.3，项目离线回归通过。完整界面套件为 zhCN、enUS。后续对保留原始迁移快照的调整和连续登录用例单独重跑八语言 `tests/expedition.lua`，验证旧式 x/y 布局、字号 1.3、显式 false、当前和非当前档案、预设独立、切换与第二次登录。
- `tests/ui_social.lua <语言> <宽> <高> <设置字号倍率> <UI缩放>` 使用真实职业色函数，关闭聊天职业色后核对查询列表法师姓名与职业颜色。1366×768、1920×1080、2560×1440、3440×1440，zhCN、zhTW、enUS、deDE、frFR、esES、ruRU、koKR，字号 0.7 至 1.5 每档 0.1，UI 缩放 0.8、1.0，共 576 组通过。中英文面板测试另覆盖猎人、未知职业、好友、公会、切换开关与配色刷新。

## 实机待验

- 测试服隔离副本分别验证全新安装、旧 Fix 升级、同名更新、Octo 更新，逐角色核对布局、快捷键、字体、颜色、登录与重载。手动确认预设创建和回滚，不在真实账号试跑。
- 以上分辨率、语言、字号与缩放的实际渲染及物理像素偏差待验。未验证所有历史版本或第三方修改档案。旧巨龙远征模板聊天开关为关，缺少编辑记录时无法还原用户单独对社交着色的意图，首次按开启处理。

## 隔离与清理

本次临时根目录为 `%TEMP%/dfui-upgrade-50ec8d89-bd24-4f23-9f57-172c578780dc`。回归和单项测试使用 Python TemporaryDirectory，退出后清理。Windows 工具测试的合成客户端也使用独立 TemporaryDirectory，运行时打印路径并在退出后检查。无真实客户端副本、真实备份或浏览器缓存。

## 同一份 Git 源码安装

按 Git 跟踪文件及待提交新增文件复制同一份工作区源码，分别放到两个隔离客户端的 Interface/AddOns/Dragonflight 和 Interface/AddOns/Dragonflight-Fix。按目录名选择同名 TOC，未改写任何插件文件。Lua 5.0.3 模拟 ADDON_LOADED，两种目录各八语言的启动与社交列表测试均通过。覆盖新账号巨龙远征、已选 Main 的旧账号、新账号的第二角色、主动选回 Default、模板缺失、字体贴图根路径与重复登录。普通目录与 Fix 目录使用各自的存档，改名不会跨目录读档。

客户端实际加载、WTF 序列化、Octo 分发仍待实机验证。此前按两个包分别改写源码的试验流程已经取消，原试验根目录 %TEMP%/dfui-fix-cf09ddcb-1e97-49d1-ab75-029aac69c031 的三个临时副本已清理。旧的 outputs/DFUI-Fix-upgrade 安装包不用于本次测试和交付。

双清单社交测试通过 1,152 组，两个目录各 576 组，分辨率、语言、字号与缩放同上。初跑时独立事件测试缺少资源路径接口，补全模拟对象后 tests/run_native.py 全部通过。完整回归日志保存在工作区 outputs/dfui-git-install-cf09ddcb.log。已核实 %TEMP% 下 dfui-offline-fn0peudw、dfui-offline-nh8ragrr、dfui-source-install-7_db19gj、dfui-source-matrix-wyc5st7i 均已清理。
