# 原生数据核对

构建程序为 `tests/build_native.py`。仅构建时读取同级源码，不访问 WTF。来源为本地 GIT 快照，保留两个插件的 MIT 许可和署名。哈希取本地文件原始字节。

| 来源 | SHA-256 |
|---|---|
| ShaguTweaks/locales/locales_enUS.lua | b116fc464c21d52f2920adf3027bff55323f441947b9785a8985e13073d1cc39 |
| ShaguTweaks/locales/locales_zhCN.lua | 550207f4c6570b47c4c3e81c12e6dd5d1a75f3244be58402b0514d3a3cefa0fe |
| Dragonflight/tests/native_icons.py | f5b8e03335d3fa5b00a2fdb3352b26d2be8f19fc3c7f1e90f309489a5f3c0216 |
| Dragonflight/tests/octo_items.csv | 7fb1d2292e9eb6fab0bfc8aa27953acb22a509691a4821e6ea2ab4e9d2bb089c |
| ShaguTweaks/mods/vendor-values.lua | 369e1e2590a79f2c109477e3322707ed1d012e3b0b7185df74320ec22c31a5a1 |
| ShaguTweaks/mods/turtle-wow.lua | 49b8d5ebabb2c73b67d00d4fd7f89c4dc261fb29d34a2884cfc705428056c356 |
| ShaguTweaks/img/circleparty.tga | 7d45666343ebef334b49bbda8111c3f1c1140311b8a5ddf5aaba4ac4dbd36796 |
| ShaguTweaks/img/circleraid.tga | ce9c441403c36fd47f99a3f26dcb1afadb1f29295f945933732b5c219625cb3c |
| ShaguTweaks-extras/mods/worldmap-reveal.lua | c03318635fe6da97d3849c50a9412868294413a02b04538ef6f9820e498a9fe4 |
| ShaguTweaks-extras/mods/raid-buff-indicators.lua | 9e43543e63c7786f562fe7f26d54d05349fc1eefc8f60c4ae857c425255355b3 |

| 产物 | 核对结果 |
|---|---|
| data/casts_enUS.lua、casts_zhCN.lua | 英文 1,265 行、中文 1,244 行施法数据。另取打断、职业、审判和中文减益表。保留本地 6 个英文、10 个中文图标修正与两种语言各 77 项独立图标映射 |
| data/vendor.lua | 普通端保留 13,803 条正价。乌龟服原始表有 17,316 条正价，按 OCTO 官网的商人收购价更新后有 18,638 条正价。官网未显示收购价时保留已有值 |
| data/overlays.lua | 普通端 41 张地图、525 项，保留两处位置勘误。乌龟服按 patch-9 的 WorldMapArea.dbc 和 WorldMapOverlay.dbc 生成 53 张地图、707 项 |
| data/raidbuffs.lua | 按 Extras 的八个职业清单提取图标并按原顺序去重 |
| media/map | circleparty.tga 和 circleraid.tga，来源为主插件 img 目录 |

## 乌龟服覆盖表差异

下表保留 Extras 旧表和 !Libs 的历史对比。当前乌龟服预览使用本机 patch-9 数据。离线执行 python -B tests/build_map_overlays.py 可核对 1,019 块 BLP 的尺寸和索引，需要开发环境的 mpyq。加 --write 只重建乌龟服表。普通端和 pfQuest 不依赖该工具。

| 地图 | Extras | !Libs | Extras 独有 | !Libs 独有 | 几何不同 | 探索点不同 |
|---|---:|---:|---:|---:|---:|---:|
| Alterac | 15 | 16 | 0 | 1 | 15 | 0 |
| AlteracValley | 3 | 3 | 0 | 0 | 3 | 0 |
| Arathi | 16 | 19 | 0 | 3 | 16 | 0 |
| Ashenvale | 18 | 19 | 0 | 1 | 18 | 0 |
| Aszhara | 19 | 19 | 0 | 0 | 19 | 0 |
| Badlands | 14 | 18 | 0 | 4 | 14 | 0 |
| Balor | 15 | 15 | 0 | 0 | 15 | 0 |
| Barrens | 25 | 26 | 0 | 1 | 24 | 0 |
| BlackstoneIsland | 7 | 7 | 0 | 0 | 7 | 0 |
| BlastedLands | 9 | 9 | 0 | 0 | 9 | 0 |
| BurningSteppes | 10 | 10 | 0 | 0 | 10 | 0 |
| Darkshore | 9 | 9 | 0 | 0 | 9 | 0 |
| DeadwindPass | 3 | 3 | 0 | 0 | 3 | 0 |
| Desolace | 15 | 15 | 0 | 0 | 15 | 0 |
| DunMorogh | 18 | 20 | 0 | 2 | 18 | 0 |
| Durotar | 11 | 12 | 0 | 1 | 11 | 0 |
| Duskwood | 13 | 13 | 0 | 0 | 13 | 0 |
| Dustwallow | 7 | 8 | 0 | 1 | 7 | 0 |
| EasternPlaguelands | 22 | 23 | 0 | 1 | 22 | 0 |
| Elwynn | 12 | 12 | 0 | 0 | 12 | 0 |
| Felwood | 12 | 12 | 0 | 0 | 12 | 0 |
| Feralas | 16 | 17 | 0 | 1 | 16 | 0 |
| Gillijim | 15 | 15 | 0 | 0 | 15 | 0 |
| Gilneas | 22 | 22 | 0 | 0 | 22 | 0 |
| GrimReaches | 16 | 16 | 0 | 0 | 16 | 0 |
| Hilsbrad | 12 | 12 | 0 | 0 | 12 | 0 |
| Hinterlands | 14 | 15 | 0 | 1 | 14 | 0 |
| Hyjal | 10 | 10 | 0 | 0 | 10 | 0 |
| Icepoint | 1 | 1 | 0 | 0 | 1 | 0 |
| Lapidis | 10 | 10 | 0 | 0 | 10 | 0 |
| LochModan | 11 | 11 | 0 | 0 | 11 | 0 |
| Moonglade | 1 | 1 | 0 | 0 | 1 | 0 |
| Moonwhisper | 0 | 17 | 0 | 17 | 0 | 0 |
| Mulgore | 14 | 15 | 0 | 1 | 14 | 0 |
| Northwind | 17 | 17 | 0 | 0 | 17 | 0 |
| Redridge | 11 | 12 | 0 | 1 | 11 | 0 |
| SearingGorge | 7 | 7 | 0 | 0 | 7 | 0 |
| Silithus | 7 | 7 | 0 | 0 | 7 | 0 |
| Silverpine | 15 | 15 | 0 | 0 | 15 | 0 |
| StonetalonMountains | 19 | 19 | 0 | 0 | 19 | 0 |
| Stranglethorn | 27 | 27 | 0 | 0 | 27 | 0 |
| SwampOfSorrows | 11 | 12 | 0 | 1 | 11 | 0 |
| Tanaris | 20 | 21 | 0 | 1 | 20 | 0 |
| TelAbim | 6 | 6 | 0 | 0 | 6 | 0 |
| Teldrassil | 11 | 12 | 0 | 1 | 11 | 0 |
| ThalassianHighlands | 9 | 9 | 0 | 0 | 9 | 0 |
| ThousandNeedles | 9 | 9 | 0 | 0 | 9 | 0 |
| Tirisfal | 16 | 20 | 0 | 4 | 16 | 0 |
| UngoroCrater | 7 | 7 | 0 | 0 | 7 | 0 |
| UpperKarazhan2f | 1 | 0 | 1 | 0 | 0 | 0 |
| WesternPlaguelands | 13 | 13 | 0 | 0 | 13 | 0 |
| Westfall | 14 | 14 | 0 | 0 | 14 | 0 |
| Wetlands | 15 | 17 | 0 | 2 | 15 | 0 |
| Winterspring | 13 | 13 | 0 | 0 | 13 | 0 |
