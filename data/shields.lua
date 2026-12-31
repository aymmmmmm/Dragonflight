-- ═══════════════════════════════════════════════════════════════
-- 护盾(吸收类光环)富化数据
--
-- ⚠ 这张表【不是】识别护盾的白名单。
--    识别走 libs/libabsorb.lua 的通用规则(刮 buff tooltip, 命中"吸收 N 点"即认定),
--    这样任何护盾都能追踪 —— 包括别的牧师给你上的真言术：盾、防护药水、
--    Turtle 自定义法术、装备触发盾。
--    本表只做【富化】: 学派限定、天赋加成来源、数值兜底、法力护盾的耗蓝换算。
--    查不到的护盾一样能追踪, 只是不套天赋修正。
--
-- OCTO 公开法术库，按法术 ID 和等级核对基础吸收量。实时提示与实测校准优先。
--    取值级联(见 libabsorb:GetInitial)是:
--       buff tooltip > 法术ID tooltip > 法术ID→等级→本表 > 自己法术书 >
--       自己最高等级→本表 > 放弃追踪         (最后再套校准库的实测真值)
--    本表因此有两个入口: 一个用【法术 ID 换出的精确等级】(对任何施法者都成立,
--    需要 SuperWoW 的 GetPlayerBuffID), 一个用【自己法术书的最高等级】(只对
--    自己施放正确)。查不到等级就放弃追踪, 绝不猜一个数糊弄。
--    游戏内用 /dfshield ranks 打印"本表 vs 法术书 tooltip"对照来修正本表,
--    用 /dfshield scan 看某个盾具体走到了哪一级。
-- ═══════════════════════════════════════════════════════════════

local zh = (GetLocale() == "zhCN")

-- 学派词: 用于"防护 XX 结界"这类只吃单一学派的盾。
-- 与战斗日志/tooltip 里出现的学派名一致。
DFUI_ShieldSchoolWords = zh and {
    fire = "火焰", frost = "冰霜", shadow = "暗影",
    nature = "自然", arcane = "奥术", holy = "神圣",
} or {
    fire = "Fire", frost = "Frost", shadow = "Shadow",
    nature = "Nature", arcane = "Arcane", holy = "Holy",
}

local W = DFUI_ShieldSchoolWords

-- 富化表: [本地化法术名] = { ... }
--   ranks   逐等级基础吸收量(不含天赋/法强)。缺省 = 无兜底数据
--   schools nil = 全学派吸收; {[学派词]=true} = 只吃这些学派
--   talents 加法叠加的天赋加成来源。percentIndex = 该天赋描述里第几个 "N%"
--   mana    法力护盾专用: 每吸收 1 点伤害消耗的法力, 及减耗天赋
DFUI_ShieldSpells = {}

if zh then
    DFUI_ShieldSpells["真言术：盾"] = {
        ranks = {44, 88, 158, 234, 301, 381, 484, 605, 763, 942},
        talents = {
            -- talents_desc.lua:488-490  "使你的真言术：盾所吸收的伤害量提高5%/10%/15%"
            { name = "强化真言术：盾", percentIndex = 1 },
            -- talents_desc.lua:504-508  描述里【第 1 个 % 是暴击率, 第 2 个才是护盾】
            -- "使你的法术伤害和攻击性法术的致命一击几率提高1%, 并且使你的真言术：盾所吸收的伤害量提高4%"
            { name = "意志之力", percentIndex = 2 },
        },
    }
    DFUI_ShieldSpells["寒冰护体"] = {
        -- talents_desc.lua:105 证实 Turtle 的等级 1 仍是 438
        ranks = {438, 549, 678, 818},
    }
    DFUI_ShieldSpells["法力护盾"] = {
        ranks = {120, 210, 300, 390, 480, 570},
        -- vanilla: 每吸收 1 点伤害耗 2 点法力
        -- talents_desc.lua:133-134  强化法力护盾 减耗 13%/25% (Turtle 值, 非 vanilla 的 10%/20%)
        mana = { perPoint = 2, talent = { name = "强化法力护盾", percentIndex = 1 } },
    }
    DFUI_ShieldSpells["防护火焰结界"] = { ranks = {165, 290, 470, 675, 920}, schools = { [W.fire] = true } }
    DFUI_ShieldSpells["防护冰霜结界"] = { ranks = {165, 290, 470, 675, 920}, schools = { [W.frost] = true } }
    DFUI_ShieldSpells["防护暗影结界"] = { ranks = {290, 470, 675, 920}, schools = { [W.shadow] = true } }
    DFUI_ShieldSpells["牺牲"] = { ranks = {305, 510, 770, 1095, 1470, 1905} }   -- 术士虚空行者给主人的盾
else
    DFUI_ShieldSpells["Power Word: Shield"] = {
        ranks = {44, 88, 158, 234, 301, 381, 484, 605, 763, 942},
        talents = {
            { name = "Improved Power Word: Shield", percentIndex = 1 },
            { name = "Force of Will", percentIndex = 2 },
        },
    }
    DFUI_ShieldSpells["Ice Barrier"] = { ranks = {438, 549, 678, 818} }
    DFUI_ShieldSpells["Mana Shield"] = {
        ranks = {120, 210, 300, 390, 480, 570},
        mana = { perPoint = 2, talent = { name = "Improved Mana Shield", percentIndex = 1 } },
    }
    DFUI_ShieldSpells["Fire Ward"]   = { ranks = {165, 290, 470, 675, 920}, schools = { [W.fire] = true } }
    DFUI_ShieldSpells["Frost Ward"]  = { ranks = {165, 290, 470, 675, 920}, schools = { [W.frost] = true } }
    DFUI_ShieldSpells["Shadow Ward"] = { ranks = {290, 470, 675, 920}, schools = { [W.shadow] = true } }
    DFUI_ShieldSpells["Sacrifice"]   = { ranks = {305, 510, 770, 1095, 1470, 1905} }
end

-- 明确【不是】吸收盾, 即使 tooltip 里出现"吸收"字样也不进队列:
--   牺牲祝福 = 伤害转移给圣骑士, 不是 school absorb
--   圣盾术/圣佑术/寒冰屏障 = 免疫, 不是有限吸收量
--   冰甲术/恶魔护甲/石肤图腾 = 护甲/减伤, 不是吸收
-- 这些法术的 tooltip 本身通常不含"吸收 N 点"模式, 但列出来做保险。
DFUI_ShieldExclude = {}
local excl = zh
    and {"牺牲祝福", "圣盾术", "圣佑术", "寒冰屏障", "冰甲术", "霜甲术",
         "恶魔护甲", "恶魔皮肤", "石肤图腾", "石肤", "法术反射", "偏斜"}
    or  {"Blessing of Sacrifice", "Divine Shield", "Divine Protection", "Ice Block",
         "Frost Armor", "Ice Armor", "Demon Armor", "Demon Skin", "Stoneskin Totem",
         "Stoneskin", "Spell Reflection", "Deflection"}
for i = 1, table.getn(excl) do DFUI_ShieldExclude[excl[i]] = true end

-- OCTO spell IDs
DFUI_ShieldByID = {
    [17]=44,
    [543]=165,
    [592]=88,
    [600]=158,
    [1463]=120,
    [3747]=234,
    [6065]=301,
    [6066]=381,
    [6143]=165,
    [6229]=290,
    [7812]=305,
    [8457]=290,
    [8458]=470,
    [8461]=290,
    [8462]=470,
    [8494]=210,
    [8495]=300,
    [10177]=675,
    [10191]=390,
    [10192]=480,
    [10193]=570,
    [10223]=675,
    [10225]=920,
    [10898]=484,
    [10899]=605,
    [10900]=763,
    [10901]=942,
    [11426]=438,
    [11739]=470,
    [11740]=675,
    [13031]=549,
    [13032]=678,
    [13033]=818,
    [19438]=510,
    [19440]=770,
    [19441]=1095,
    [19442]=1470,
    [19443]=1905,
    [28609]=920,
    [28610]=920,
}
