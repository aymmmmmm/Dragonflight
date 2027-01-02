-- Localized names are a fallback for 1.12 spellbooks that do not expose IDs.
-- Never use the icon to choose a spell. Look up the actual learned rank.
local D={rows={},cache={},buttons={},page=1,serial=0}
DFUI.Dispel=D
local column=({enUS=1,zhCN=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8})[GetLocale()] or 1
local function words(...)
    return {arg[column],arg[1]}
end
D.names={
    [4987]=words("Cleanse","清洁术","淨化術","Reinigung des Glaubens","Epuration","Limpiar","Очищение","정화"),
    [1152]=words("Purify","纯净术","純淨術","Läutern","Purification","Purificar","Омовение","순화"),
    [527]=words("Dispel Magic","驱散魔法","驅散魔法","Magiebannung","Dissipation de la magie","Disipar Magia","Рассеивание заклинаний","마법 무효화"),
    [552]=words("Abolish Disease","驱除疾病","驅除疾病","Krankheit aufheben","Abolir maladie","Suprimir Enfermedad","Устранение болезни","질병 해제"),
    [528]=words("Cure Disease","祛病术","祛病術","Krankheit heilen","Guérison des maladies","Curar Enfermedad","Излечение болезни","질병 치료"),
    [526]=words("Cure Poison","消毒术","消毒術","Vergiftung heilen","Guérison du poison","Curar Envenenamiento","Выведение яда","해독"),
    [2893]=words("Abolish Poison","驱毒术","驅毒術","Vergiftung aufheben","Abolir le poison","Suprimir Veneno","Устранение яда","독 해제"),
    [2782]=words("Remove Curse","解除诅咒","解除詛咒","Fluch aufheben","Délivrance de la malédiction","Eliminar Maldición","Снятие проклятия","저주 해제"),
    [475]=words("Remove Lesser Curse","解除次级诅咒","解除次級詛咒","Geringen Fluch aufheben","Délivrance de la malédiction mineure","Eliminar Maldición Inferior","Снятие малого проклятия","하급 저주 해제"),
    [19505]=words("Devour Magic","吞噬魔法","吞噬魔法","Magie verschlingen","Dévorer la magie","Devorar Magia","Пожирание магии","마법 삼키기")
}
D.names[8946],D.names[2870]=D.names[526],D.names[528]
D.spells={
    PALADIN={{4987,"Magic","Poison","Disease"},{1152,"Poison","Disease"}},
    PRIEST={{527,"Magic"},{552,"Disease"},{528,"Disease"}},
    DRUID={{2782,"Curse"},{2893,"Poison"},{8946,"Poison"}},
    SHAMAN={{526,"Poison"},{2870,"Disease"}},
    MAGE={{475,"Curse"}}, WARLOCK={{19505,"Magic"}}
}
D.school={
    Magic={"魔法",.38,.74,1}, Poison={"中毒",.4,.95,.45},
    Disease={"疾病",1,.76,.41}, Curse={"诅咒",.86,.61,1}
}
-- Spell 26180 is the encounter-only spell. The hunter variants have different
-- IDs. Name fallback must have BOTH the instance and an engaged NPC.
D.encounters={
    {id=26180,zone=words("Ahn'Qiraj","安其拉","安其拉","Ahn'Qiraj","Ahn'Qiraj","Ahn'Qiraj","Ан'Кираж","안퀴라즈"),
     boss=words("Princess Huhuran","哈霍兰公主","哈霍蘭公主","Prinzessin Huhuran","Princesse Huhuran","Princesa Huhuran","Принцесса Хухуран","공주 후후란"),
     effect=words("Wyvern Sting","翼龙钉刺","翼龍釘刺","Stich des Flügeldrachen","Piqûre de wyverne","Picadura de Dracoleón","Укус виверны","비룡 쐐기"),kind="Poison"},
    {id=28169,zone=words("Naxxramas","纳克萨玛斯","納克薩瑪斯","Naxxramas","Naxxramas","Naxxramas","Наксрамас","낙스라마스"),
     boss=words("Grobbulus","格罗布鲁斯","葛羅巴斯","Grobbulus","Grobbulus","Grobbulus","Гроббулус","그라불루스"),
     effect=words("Mutating Injection","变异注射","突變注射","Mutagene Injektion","Injection mutante","Inyección mutante","Мутагенный укол","돌연변이 유발"),kind="Disease"}
}
D.priority={[122]=1,[865]=1,[6131]=1,[10230]=1,[24002]=1,[24003]=1,[28431]=1}
