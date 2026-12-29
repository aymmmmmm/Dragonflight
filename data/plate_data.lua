-- Localized 1.12 spell and name tables. See licenses/ShaguPlates.txt.
local lang=GetLocale()
local t={critters={}}
DFUI_Libs.plateData=t
-- Packed by tests/compact_data.py. Records remain independent Lua tables.
local function cast(ms,icon) return {t=ms,icon=icon} end
local function batch(ms,icon,names)
    local spells=DFUI_Libs.spells
    for name in string.gfind(names,"[^|]+") do spells[name]=cast(ms,icon) end
end
local function fixed(duration,names)
    local debuffs=DFUI_Libs.debuffs
    for name in string.gfind(names,"[^|]+") do debuffs[name]={[0]=duration} end
end
local function loadLocale()
if lang=="deDE" then
for _,name in ipairs({
  'Otter',
  'Käfer',
  'Turmfledermaus',
  'Gallkröte',
  'Schwarze Ratte',
  'Brauner Präriehund',
  'Eingesperrter Hase',
  'Eingesperrtes Schaf',
  'Eingesperrtes Eichhörnchen',
  'Eingesperrte Kröte',
  'Katze',
  'Huhn',
  'Cleo',
  'Kernratte',
  'Kuh',
  'Verwandelte Kuh',
  'Geheiltes Reh',
  'Geheilte Gazelle',
  'Untergrundratte',
  'Reh',
  'Hund',
  'Effsee',
  'Umzauberte Untergrundratte',
  'Reißzahn',
  'Rehkitz',
  'Feuerkäfer',
  'Flauschie',
  'Kleiner Frosch',
  'Gazelle',
  'Hase',
  'Pferd',
  'Titanische Kröte',
  'Infiziertes Reh',
  'Infiziertes Eichhörnchen',
  'Dschungelkröte',
  'Krakles Thermometer',
  'Lady',
  'Larve',
  'Lavakrebs',
  'Made',
  'Wasserschlange',
  'Maus',
  'Mr. Bigglesworth',
  'Nibbles',
  'Noarm',
  'Graumähne',
  'Papagei',
  'Verwandeltes Schwein',
  'Piratenschatz Auslöser Meute',
  'Verseuchtes Insekt',
  'Verseuchte Made',
  'Verseuchte Ratte',
  'Pestlandtermite',
  'Verwandeltes Huhn',
  'Verwandelte Ratte',
  'Präriehund',
  'Kaninchen',
  'Widder',
  'Ratte',
  'Reitwidder',
  'Schabe',
  'Salome',
  'Fischschwarm',
  'Skorpid',
  'Verwandeltes Schaf',
  'Schaf',
  'Irrwisch der Shen\'dralar',
  'Kränkliches Reh',
  'Kränkliche Gazelle',
  'Natter',
  'Spinne',
  'Spike',
  'Eichhörnchen',
  'Schwein',
  'Besudelte Kakerlake',
  'Besudelte Ratte',
  'Kröte',
  'Transporterfehlfunktion',
  'Verwandelte Schildkröte',
  'Schleicherpfote',
  'Stimme von Elune',
  'Waypoint',
  'Irrwisch',
}) do t.critters[name]=true end
t.totems={
  ["Totem der Krankheitsreinigung"] = "spell_nature_diseasecleansingtotem",
  ["Totem des Erdelementars"] = "spell_nature_earthelemental_totem",
  ["Totem der Erdbindung"] = "spell_nature_strengthofearthtotem02",
  ["Totem des Feuerelementars"] = "spell_fire_elemental_totem",
  ["Totem der Feuernova"] = "spell_fire_sealoffire",
  ["Totem des Feuerwiderstands"] = "spell_fireresistancetotem_01",
  ["Totem der Flammenzunge"] = "spell_nature_guardianward",
  ["Totem des Frostwiderstands"] = "spell_frostresistancetotem_01",
  ["Totem der luftgleichen Anmut"] = "spell_nature_invisibilitytotem",
  ["Totem der Erdung"] = "spell_nature_groundingtotem",
  ["Totem des heilenden Flusses"] = "Inv_spear_04",
  ["Totem des glühenden Magmas"] = "spell_fire_selfdestruct",
  ["Totem der Manaquelle"] = "spell_nature_manaregentotem",
  ["Totem der Manaflut"] = "spell_frost_summonwaterelemental",
  ["Totem des Naturwiderstands"] = "spell_nature_natureresistancetotem",
  ["Totem der Giftreinigung"] = "spell_nature_poisoncleansingtotem",
  ["Totem der Verbrennung"] = "spell_fire_searingtotem",
  ["Totem des Wachens"] = "spell_nature_removecurse",
  ["Totem der Steinklaue"] = "spell_nature_stoneclawtotem",
  ["Totem der Steinhaut"] = "spell_nature_stoneskintotem",
  ["Totem der Erdstärke"] = "spell_nature_earthbindtotem",
  ["Totem des Ingrimms"] = "spell_fire_totemofwrath",
  ["Totem des Erdstoßes"] = "spell_nature_tremortotem",
  ["Totem des Windzorns"] = "spell_nature_windfury",
  ["Totem der Windmauer"] = "spell_nature_earthbind",
  ["Totem des stürmischen Zorns"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "Blutung",
  ["Kidney Shot"] = "Nierenhieb",
  ["Rend"] = "Verwunden",
  ["Shadow Word: Pain"] = "Schattenwort: Schmerz",
  ["Demoralizing Shout"] = "Demoralisierungsruf",
  ["Frostbolt"] = "Frostblitz",
  ["Gouge"] = "Solarplexus",
}
DFUI_Libs.spells={
  ['Aasskarabäus beschwören']=cast(2000,'Spell_Shadow_CarrionSwarm'),
  ['Abbau-Schwarm']=cast(3000,'Spell_Holy_Dizzy'),
  ['Alarm-o-bot beschwören']=cast(250,'INV_Gizmo_08'),
  ['Annalen von Darrowshire\' verzaubern']=cast(3500,'Temp'),
  ['Aquadynamische Fischlinse']=cast(5000,'INV_Misc_Spyglass_01'),
  ['Ar\'lia beschwören']=cast(2500,'Spell_Nature_GroundingTotem'),
  ['Arkanblitz']=cast(1000,'Spell_Arcane_StarFire'),
  ['Arkane Explosion']=cast(1500,'Spell_Nature_WispSplode'),
  ['Arkanschwäche']=cast(5000,'INV_Misc_QirajiCrystal_01'),
  ['Arugals Gabe']=cast(2500,'Spell_Shadow_ChillTouch'),
  ['Ashcrombes Öffner']=cast(4000,'Spell_Nature_MoonKey'),
  ['Astraler Rückruf']=cast(10000,'Spell_Nature_AstralRecal'),
  ['Atem']=cast(5000,'Spell_Fire_Fire'),
  ['Attrappe NSC Beschwören']=cast(20000,'Spell_Shadow_UnsummonBuilding'),
  ['Aufgeladener Arkanblitz']=cast(7000,'Spell_Arcane_StarFire'),
  ['Aufmotzen']=cast(7000,'INV_Gizmo_02'),
  ['Augen des Wildtiers']=cast(2000,'Ability_EyeOfTheOwl'),
  ['Augenstrahl']=cast(2000,'Spell_Nature_CallStorm'),
  ['Axt werfen']=cast(1000,'INV_Axe_08'),
  ['Bannen']=cast(1000,'Spell_Holy_DispelMagic'),
  ['Beerens Echte']=cast(1000,'INV_ValentinesChocolate02'),
  ['Beherrschung']=cast(1000,'Spell_Shadow_ShadowWordDominate'),
  ['Bergbau']=cast(3200,'Trade_Mining'),
  ['Berührung von Rabenklaue']=cast(1500,'Spell_Shadow_Requiem'),
  ['Blaue Qirajipanzerdrohne beschwören']=cast(3000,'INV_Misc_QirajiCrystal_04'),
  ['Blitzschlagtotem']=cast(500,'Spell_Nature_Lightning'),
  ['Blitzschlagwolke']=cast(3000,'Spell_Nature_CallStorm'),
  ['Blutblütenminiplagen beschwören']=cast(2000,'Spell_Shadow_DarkSummoning'),
  ['Blutfluch']=cast(2000,'Spell_Shadow_RitualOfSacrifice'),
  ['Brennende Winde']=cast(1000,'Spell_Nature_Cyclone'),
  ['Brunnen des Lichts']=cast(1500,'Spell_Holy_SummonLightwell'),
  ['Brut identifizieren']=cast(10000,'Spell_Lightning_LightningBolt01'),
  ['Brut von Bael\'Gar beschwören']=cast(4000,'Spell_Fire_LavaSpawn'),
  ['Buttermilchküsschen']=cast(1000,'INV_ValentinesChocolate01'),
  ['Bäumling beschwören']=cast(3000,'Spell_Nature_ProtectionformNature'),
  ['Böser Blick']=cast(1500,'Spell_Shadow_Charm'),
  ['Böser Gott\'-Gegenzauber']=cast(300000,'Temp'),
  ['Chromatisches Reittier']=cast(3000,'INV_Misc_Head_Dragon_Black'),
  ['Cookies Kochkunst']=cast(2000,'Spell_Holy_Heal'),
  ['Cyclonian beschwören']=cast(10000,'Spell_Nature_EarthBind'),
  ['Delete Me']=cast(4000,'INV_Scroll_02'),
  ['Diener von Morganth']=cast(2500,'Spell_Totem_WardOfDraining'),
  ['Druidenschlummer']=cast(2500,'Spell_Nature_Sleep'),
  ['Dröhnendes Gebrüll']=cast(1500,'Spell_Fire_Fire'),
  ['Dunkle Besserung']=cast(3500,'Spell_Shadow_ChillTouch'),
  ['Dunkle Versuchung']=cast(1000,'INV_ValentinesChocolate04'),
  ['Dunkler Schlamm']=cast(5000,'Spell_Shadow_CreepingPlague'),
  ['Dunkles Wiederherstellen']=cast(2000,'Ability_Hunter_MendPet'),
  ['Dämonenportal']=cast(500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Dämonensklave']=cast(3000,'Spell_Shadow_EnslaveDemon'),
  ['Echeyakee beschwören']=cast(500,'Spell_Shadow_LifeDrain'),
  ['Editor Test Spell']=cast(250,'Temp'),
  ['Ehrenpunkte +2388']=cast(1000,'INV_BannerPVP_02'),
  ['Eingestellter Dämpfer']=cast(2000,'Spell_Holy_SearingLight'),
  ['Eingraben']=cast(1000,'Ability_Vanish'),
  ['Einstellung anpassen']=cast(2000,'INV_Gizmo_01'),
  ['Eisenherz nimmt wieder Huhngestalt an']=cast(1000,'Ability_Racial_BearForm'),
  ['Eisgrabmal']=cast(1500,'Spell_Frost_Glacier'),
  ['Eisketten']=cast(1300,'Spell_Frost_ChainsOfIce'),
  ['Eiskälte']=cast(4000,'Spell_Frost_Glacier'),
  ['Eiszapfen']=cast(1500,'Spell_Frost_FrostBolt02'),
  ['Elementarfuror']=cast(1000,'Spell_Fire_FireArmor'),
  ['Elementarrüstung']=cast(1000,'Spell_Frost_Frost'),
  ['Elunes Gebet']=cast(1000,'Spell_Holy_Resurrection'),
  ['Entfesselungskünstler']=cast(500,'Ability_Rogue_Trip'),
  ['Entzaubern']=cast(3000,'Spell_Holy_RemoveCurse'),
  ['Erdengriff-Totem']=cast(500,'Spell_Nature_NatureTouchDecay'),
  ['Erz schmelzen']=cast(1500,'Spell_Fire_SelfDestruct'),
  ['Essen läutern und platzieren']=cast(5000,'INV_Misc_Bowl_01'),
  ['Eulengestalt']=cast(5000,'Spell_Nature_RavenForm'),
  ['Explodierendes Schaf']=cast(2000,'Ability_Repair'),
  ['Fackelwurf']=cast(1000,'Spell_Fire_Flare'),
  ['Falle entschärfen']=cast(2000,'Spell_Shadow_GrimWard'),
  ['Faust von Shahram']=cast(1000,'Ability_Whirlwind'),
  ['Feenfeuer']=cast(2000,'Spell_Nature_FaerieFire'),
  ['Feger']=cast(1500,'Spell_Nature_Thorns'),
  ['Fehlgeschlagener Schattenblitz']=cast(2000,'Spell_Shadow_ShadowBolt'),
  ['Felsen']=cast(2000,'Ability_Throw'),
  ['Felstrom-Auferstehung']=cast(3000,'Spell_Totem_WardOfDraining'),
  ['Ferngesteuerten Golem beschwören']=cast(3000,'Ability_Repair'),
  ['Fernsicht']=cast(2000,'Spell_Nature_FarSight'),
  ['Fernzündung']=cast(1000,'INV_Misc_StoneTablet_04'),
  ['Feststecken']=cast(10000,'Spell_Shadow_Teleport'),
  ['Feuerball']=cast(3500,'Spell_Fire_FlameBolt'),
  ['Feuerblitz']=cast(2000,'Spell_Fire_FireBolt'),
  ['Feuerexplosion']=cast(1500,'Spell_Fire_FireBolt'),
  ['Feuergeröstetes Brötchen']=cast(1000,'INV_Misc_Food_11'),
  ['Feuerregen']=cast(3000,'Spell_Shadow_RainOfFire'),
  ['Feuerschwäche']=cast(5000,'INV_Misc_QirajiCrystal_02'),
  ['Fieberseuche']=cast(4500,'Spell_Nature_NullifyDisease'),
  ['Flammen des Chaos']=cast(1000,'Spell_Fire_WindsofWoe'),
  ['Flammenkanone']=cast(1500,'Spell_Fire_FlameBolt'),
  ['Flammenknall']=cast(2500,'Spell_Fire_Fire'),
  ['Flammenpuffer']=cast(2200,'Spell_Fire_Fireball'),
  ['Fluch der Feuerbrand']=cast(2000,'Ability_Creature_Cursed_03'),
  ['Fluch der Totenwaldfelle']=cast(2000,'Spell_Shadow_GatherShadows'),
  ['Fluch des gefallenen Magram']=cast(2000,'Spell_Shadow_UnholyFrenzy'),
  ['Fluch von Hakkar']=cast(2500,'Spell_Shadow_GatherShadows'),
  ['Flügelstoß']=cast(1000,'INV_Misc_MonsterScales_14'),
  ['Flüssiges Metall']=cast(2000,'Spell_Fire_Fireball'),
  ['Frostatem']=cast(250,'Spell_Frost_FrostNova'),
  ['Frostbeulen']=cast(2000,'Spell_Frost_ChillingBlast'),
  ['Frostblitz']=cast(3000,'Spell_Frost_FrostBolt02'),
  ['Frostschwäche']=cast(5000,'INV_Misc_QirajiCrystal_04'),
  ['Furbolggestalt']=cast(2000,'INV_Misc_MonsterClaw_04'),
  ['Furcht']=cast(1500,'Spell_Shadow_Possession'),
  ['Furcht (NYI)']=cast(3000,'Spell_Shadow_Possession'),
  ['Gabe von Xavian']=cast(5000,'Spell_Holy_FlashHeal'),
  ['Gargoylestoß']=cast(1500,'Spell_Shadow_ShadowBolt'),
  ['Gasbombe']=cast(1000,'INV_Misc_Ammo_Bullet_01'),
  ['Gebet der Heilung']=cast(3000,'Spell_Holy_PrayerOfHealing02'),
  ['Gedanken beherrschen']=cast(2000,'Spell_Shadow_ShadowWordDominate'),
  ['Gedanken verseuchen']=cast(4000,'Spell_Shadow_CallofBone'),
  ['Gedankenbeben']=cast(2000,'Spell_Nature_Earthquake'),
  ['Gedankenverfall']=cast(2000,'Spell_Shadow_MindRot'),
  ['Gegenstand erstellen - Bild (DND)']=cast(5000,'Spell_Shadow_SoulGem'),
  ['Gegenwart des Todes']=cast(1000,'Spell_Shadow_ShadeTrueSight'),
  ['Geist der Ahnen']=cast(10000,'Spell_Nature_Regenerate'),
  ['Geist manifestieren']=cast(5000,'Spell_Totem_WardOfDraining'),
  ['Gelbe Qirajipanzerdrohne beschwören']=cast(3000,'INV_Misc_QirajiCrystal_01'),
  ['Gemeinsame Bande']=cast(1500,'Spell_Shadow_UnsummonBuilding'),
  ['Geringe Unsichtbarkeit']=cast(3000,'Spell_Magic_LesserInvisibilty'),
  ['Geringe Welle der Heilung']=cast(1500,'Spell_Nature_HealingWaveLesser'),
  ['Geringes Heilen']=cast(2500,'Spell_Holy_LesserHeal'),
  ['Getoastetes Smorc']=cast(1000,'INV_SummerFest_Smorc'),
  ['Gewölbewärter wecken']=cast(5000,'Spell_Nature_Earthquake'),
  ['Gezielter Schuss']=cast(3000,'INV_Spear_07'),
  ['Gift bannen']=cast(2000,'Spell_Holy_Purify'),
  ['Giftstachel']=cast(2000,'INV_Misc_MonsterTail_03'),
  ['Giftwolke']=cast(1000,'Spell_Nature_Regenerate'),
  ['Gletschergebrüll']=cast(1000,'Spell_Frost_FrostNova'),
  ['Goblin-Bombe beschwören']=cast(250,'Ability_Repair'),
  ['Greifende Ranken']=cast(1000,'Spell_Nature_Earthquake'),
  ['Grimmhauer']=cast(1000,'Spell_Nature_Thorns'),
  ['Großes Heilen']=cast(4000,'Spell_Holy_Heal'),
  ['Grubenratte wiederbeleben']=cast(3000,'Spell_Holy_Resurrection'),
  ['Gruftskarabäen']=cast(1500,'Spell_Shadow_CarrionSwarm'),
  ['Grüne Qirajipanzerdrohne beschwören']=cast(3000,'INV_Misc_QirajiCrystal_03'),
  ['Hammer des Zorns']=cast(1000,'Ability_ThunderClap'),
  ['Heilen']=cast(3000,'Spell_Holy_Heal02'),
  ['Heilen Bild (DND)']=cast(3500,'Spell_Holy_Heal'),
  ['Heilende Berührung']=cast(3500,'Spell_Nature_HealingTouch'),
  ['Heiliger Zorn']=cast(2000,'Spell_Holy_Excorcism'),
  ['Heiliges Feuer']=cast(3500,'Spell_Holy_SearingLight'),
  ['Heiliges Licht']=cast(2500,'Spell_Holy_HolyBolt'),
  ['Heulende Wut']=cast(5000,'Ability_BullRush'),
  ['Heuschreckenschwarm']=cast(3000,'Spell_Nature_InsectSwarm'),
  ['Holunderbeerenkuchen']=cast(1000,'INV_Misc_Food_10'),
  ['Ilkruds Wächter']=cast(5000,'Spell_Shadow_SummonVoidWalker'),
  ['Instabile Substanz']=cast(3000,'Spell_Fire_Incinerate'),
  ['Kadraks Flagge']=cast(2000,'INV_Banner_03'),
  ['Kanonenfeuer']=cast(1000,'Spell_Fire_FireBolt02'),
  ['Kettenblitzschlag']=cast(2500,'Spell_Nature_ChainLightning'),
  ['Kettenheilung']=cast(2500,'Spell_Nature_HealingWaveGreater'),
  ['Kev']=cast(3000,'Spell_Fire_FireBolt'),
  ['Khadgars Öffnung']=cast(10000,'INV_Misc_Key_14'),
  ['Klarer Rumsey-Rum']=cast(1000,'INV_Drink_08'),
  ['Knochensplitter']=cast(500,'Spell_Shadow_ScourgeBuild'),
  ['Krabblergift']=cast(2000,'Spell_Nature_NullifyPoison'),
  ['Kraft von Arko\'narin']=cast(4000,'Spell_Nature_AstralRecal'),
  ['Kranker Brühschleimer']=cast(2000,'Spell_Shadow_CreepingPlague'),
  ['Krankheit heilen']=cast(2500,'Spell_Holy_NullifyDisease'),
  ['Krankheitsstoß']=cast(1500,'Spell_Nature_EarthBind'),
  ['Kreegs Hauweg Starkbier']=cast(1000,'INV_Drink_05'),
  ['Kriegsdonner']=cast(500,'Ability_WarStomp'),
  ['Kristallblick']=cast(2000,'Ability_GolemThunderClap'),
  ['Kräutersammeln']=cast(5000,'Spell_Nature_NatureTouchGrow'),
  ['Kugelblitzschlag']=cast(1000,'Spell_Lightning_LightningBolt01'),
  ['König der Gordok']=cast(1000,'INV_Crown_02'),
  ['Kürschnerei']=cast(2000,'INV_Misc_Pelt_Wolf_01'),
  ['Langsicht']=cast(1000,'Ability_TownWatch'),
  ['Lebensernte']=cast(1000,'Spell_Shadow_Requiem'),
  ['Leerwandler beschwören']=cast(10000,'Spell_Shadow_SummonVoidWalker'),
  ['Leerwandlerwächter']=cast(3000,'Spell_Shadow_SummonVoidWalker'),
  ['Lepraheilmittel!']=cast(2000,'Spell_Holy_FlashHeal'),
  ['Liebesrausch']=cast(1000,'INV_Ammo_Arrow_02'),
  ['Linkens Bumerang']=cast(500,'INV_Weapon_ShortBlade_10'),
  ['Macht von Ragnaros']=cast(500,'Spell_Fire_SelfDestruct'),
  ['Macht von Shahram']=cast(1000,'Spell_Nature_WispSplode'),
  ['Machthieb']=cast(1000,'INV_Gauntlets_31'),
  ['Magiestab beschwören']=cast(2000,'INV_Staff_26'),
  ['Magische Bohnen pflanzen']=cast(2000,'INV_Misc_Food_Wheat_02'),
  ['Magmaschlag']=cast(1000,'Spell_Fire_FlameShock'),
  ['Maibaum']=cast(10000,'Spell_Shadow_Twilight'),
  ['Malathroms Diener']=cast(1000,'Spell_Shadow_CorpseExplode'),
  ['Mana neutralisieren']=cast(2000,'Spell_Shadow_DarkRitual'),
  ['Manaschwäche']=cast(1500,'Ability_Creature_Poison_03'),
  ['Maschinengewehr']=cast(500,'Ability_Marksmanship'),
  ['Massenheilung']=cast(1000,'Spell_Holy_GreaterHeal'),
  ['Massiver Geysir']=cast(1500,'Spell_Frost_SummonWaterElemental'),
  ['Mechanikreparaturset']=cast(2000,'INV_Gizmo_03'),
  ['Miblons Köder']=cast(2000,'INV_Misc_Food_50'),
  ['Mini-Pistole']=cast(100,'INV_Musket_04'),
  ['Mirkfallonfungus']=cast(3000,'Spell_Holy_HarmUndeadAura'),
  ['Mistelzweig']=cast(1000,'INV_Misc_Branch_01'),
  ['Mondfesteinladung']=cast(5000,'Spell_Arcane_TeleportMoonglade'),
  ['Mondpirschergestalt (keine Unsichtbarkeit)']=cast(1000,'Ability_Hibernation'),
  ['Morastiger Matsch']=cast(1000,'Spell_Nature_StrangleVines'),
  ['Mächtige Magie bannen']=cast(4000,'Spell_Arcane_StarFire'),
  ['Mächtiges Riechsalz']=cast(2000,'INV_Misc_Ammo_Gunpowder_01'),
  ['Nachwachsen']=cast(2000,'Spell_Nature_ResistNature'),
  ['Narain!']=cast(3000,'INV_Misc_Head_Gnome_01'),
  ['Naturschwäche']=cast(5000,'INV_Misc_QirajiCrystal_03'),
  ['Netherwandler beschwören']=cast(4000,'Spell_Shadow_GatherShadows'),
  ['Opferung']=cast(1000,'Spell_Holy_DivineIntervention'),
  ['Partylaune']=cast(1000,'Spell_Shadow_DarkSummoning'),
  ['Portal der Schmetterschilde']=cast(1500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Portal: Orgrimmar']=cast(10000,'Spell_Arcane_PortalOrgrimmar'),
  ['Portal: Stormwind']=cast(10000,'Spell_Arcane_PortalStormWind'),
  ['Portal: Thunder Bluff']=cast(10000,'Spell_Arcane_PortalThunderBluff'),
  ['Psychometrie']=cast(5000,'Spell_Holy_Restoration'),
  ['Purpurhände']=cast(4000,'Spell_Shadow_SiphonMana'),
  ['Quest - Treant beschwören']=cast(3000,'Spell_Nature_NatureTouchGrow'),
  ['Quest - Trollhelden beschwören - Bild']=cast(30000,'Temp'),
  ['Ragnaros Auftauchen']=cast(2900,'Spell_Fire_LavaSpawn'),
  ['Ragnaros beschwören']=cast(10000,'Spell_Fire_LavaSpawn'),
  ['Rechtschaffene Flamme']=cast(4000,'Spell_Holy_InnerFire'),
  ['Reitgreif beschwören']=cast(3000,'Ability_BullRush'),
  ['Reitkodo']=cast(3000,'INV_Misc_Head_Tauren_02'),
  ['Reitschildkröte']=cast(3000,'Ability_Hunter_Pet_Turtle'),
  ['Rentierstaubeffekt']=cast(8000,'Temp'),
  ['Rolle herstellen']=cast(5000,'INV_Scroll_05'),
  ['Rosenblütenregen']=cast(500,'INV_Misc_Dust_04'),
  ['Rote Qirajipanzerdrohne beschwören']=cast(3000,'INV_Misc_QirajiCrystal_02'),
  ['Ruf der Leere']=cast(3000,'Spell_Shadow_DeathCoil'),
  ['Rysons Himmelsauge']=cast(1000,'Ability_Hunter_EagleEye'),
  ['Sandatem']=cast(2000,'Spell_Fire_WindsofWoe'),
  ['Sapta herstellen']=cast(3000,'INV_Misc_Food_09'),
  ['Sargeras Odem']=cast(2000,'Spell_Shadow_Metamorphosis'),
  ['Sarilus\' Elementare']=cast(3000,'Spell_Shadow_RaiseDead'),
  ['Scharlachrot-Auferstehung']=cast(2000,'Spell_Holy_Resurrection'),
  ['Schattenblinzeln']=cast(500,'Spell_Shadow_DetectLesserInvisibility'),
  ['Schattenhafen']=cast(250,'Spell_Shadow_AntiShadow'),
  ['Schattennova II']=cast(3000,'Spell_Shadow_ShadeTrueSight'),
  ['Schattenportal']=cast(1000,'Spell_Shadow_SealOfKings'),
  ['Schattenschwäche']=cast(5000,'INV_Misc_QirajiCrystal_05'),
  ['Schattenzauberer beschwören']=cast(5000,'Spell_Shadow_RaiseDead'),
  ['Schlammtoxin']=cast(2000,'Spell_Nature_Regenerate'),
  ['Schleier des Schattens']=cast(1500,'Spell_Shadow_GatherShadows'),
  ['Schloss knacken']=cast(5000,'Spell_Nature_MoonKey'),
  ['Schneemann']=cast(1500,'INV_Ammo_Snowball'),
  ['Schneller Kampfrausch']=cast(2000,'Spell_Nature_BloodLust'),
  ['Schnüffelnase beschwören']=cast(2000,'Spell_Nature_ProtectionformNature'),
  ['Schnüffelnase-Befehl']=cast(1500,'Spell_Shadow_LifeDrain'),
  ['Schockwelle']=cast(2000,'Ability_Whirlwind'),
  ['Schreckensgeheul']=cast(2000,'Spell_Shadow_DeathScream'),
  ['Schreckensross herbeirufen']=cast(3000,'Ability_Mount_Dreadsteed'),
  ['Schreckgespenst des Syndikats beschwören']=cast(1000,'Spell_Shadow_Twilight'),
  ['Schredder herstellen']=cast(1000,'INV_Misc_Gear_01'),
  ['Schrumpfen']=cast(3000,'Spell_Shadow_AntiShadow'),
  ['Schwacher Frostblitz']=cast(2200,'Spell_Frost_FrostBolt02'),
  ['Schwarze Qirajipanzerdrohne beschwören']=cast(3000,'INV_Misc_QirajiCrystal_05'),
  ['Schwarzer Pfeil']=cast(2000,'Ability_TheBlackArrow'),
  ['Schwarzer Schlamm']=cast(3000,'Spell_Shadow_CallofBone'),
  ['Schwächliches Skelett beschwören']=cast(10000,'Spell_Shadow_RaiseDead'),
  ['Seelenbiss']=cast(2000,'Spell_Shadow_SiphonMana'),
  ['Seelensauger']=cast(2000,'Spell_Shadow_LifeDrain02'),
  ['Seelenstein-Auferstehung']=cast(3000,'Spell_Shadow_SoulGem'),
  ['Seelenverzehr']=cast(4000,'Ability_Racial_Cannibalize'),
  ['Segen von Shahram']=cast(1000,'Spell_Holy_LayOnHands'),
  ['Sickernde Weide']=cast(1000,'Spell_Nature_CorrosiveBreath'),
  ['Silithidenpocken']=cast(2000,'Spell_Nature_NullifyDisease'),
  ['Sklavensauger']=cast(1000,'Spell_Shadow_ChillTouch'),
  ['Sofort wirkendes Toxin']=cast(3000,'INV_Potion_19'),
  ['Sonnenwendwürstchen']=cast(1000,'INV_Misc_Food_53'),
  ['Spalten']=cast(2500,'Ability_Warrior_Cleave'),
  ['Starke Schmerzen']=cast(1000,'Spell_Shadow_ShadowWordPain'),
  ['Staubwolke']=cast(1500,'Ability_Hibernation'),
  ['Steif frieren']=cast(2500,'Spell_Frost_Glacier'),
  ['Steinhaut']=cast(6000,'Spell_Nature_EnchantArmor'),
  ['Steinschwingengargoyles beschwören']=cast(10000,'Spell_Shadow_UnsummonBuilding'),
  ['Sternenfeuer']=cast(3500,'Spell_Arcane_StarFire'),
  ['Strahlungsblitz']=cast(3000,'Spell_Shadow_CorpseExplode'),
  ['Streitross beschwören']=cast(3000,'Ability_Mount_Charger'),
  ['Sturmblitz']=cast(1000,'INV_Hammer_01'),
  ['Stärke der Frostmane']=cast(1000,'Spell_Nature_UndyingStrength'),
  ['Stärke des Alters']=cast(2000,'Spell_Shadow_Requiem'),
  ['Sukkubus beschwören']=cast(10000,'Spell_Shadow_SummonSuccubus'),
  ['Sumpfgeist beschwören']=cast(1500,'Spell_Nature_AbolishMagic'),
  ['Syndikatsbombe']=cast(3000,'Spell_Shadow_MindBomb'),
  ['Säure von Hakkar']=cast(1000,'Spell_Nature_Acid_01'),
  ['Säurespritzer']=cast(2000,'Spell_Nature_Acid_01'),
  ['Südmeerkanonenfeuer']=cast(5000,'Spell_Fire_FireBolt02'),
  ['Süße Träume']=cast(1000,'INV_ValentinesChocolate03'),
  ['Tausend Klingen']=cast(250,'INV-Sword_53'),
  ['Teleportieren: Darnassus']=cast(10000,'Spell_Arcane_TeleportDarnassus'),
  ['Teleportieren: Ironforge']=cast(10000,'Spell_Arcane_TeleportIronForge'),
  ['Teleportieren: Moonglade']=cast(10000,'Spell_Arcane_TeleportMoonglade'),
  ['Teleportieren: Orgrimmar']=cast(10000,'Spell_Arcane_TeleportOrgrimmar'),
  ['Teleportieren: Stormwind']=cast(10000,'Spell_Arcane_TeleportStormWind'),
  ['Teleportieren: Thunder Bluff']=cast(10000,'Spell_Arcane_TeleportThunderBluff'),
  ['Teleportieren: Undercity']=cast(10000,'Spell_Arcane_TeleportUnderCity'),
  ['Tervoshs Diener beschwören']=cast(4000,'Spell_Frost_Wisp'),
  ['Teufelsjäger beschwören']=cast(10000,'Spell_Shadow_SummonFelHunter'),
  ['Teufelsjäger der Witherbark beschwören']=cast(3000,'Spell_Shadow_SummonFelHunter'),
  ['Tharnariun-Heilmittel 1']=cast(750,'Spell_Nature_RemoveDisease'),
  ['Tharnariuns Heilen']=cast(500,'Spell_Nature_MagicImmunity'),
  ['Thules Fluch']=cast(2000,'Spell_Shadow_ShadowPact'),
  ['Thunds Ruf']=cast(1500,'Spell_Frost_Wisp'),
  ['Tiefer Schlummer']=cast(1000,'Spell_Shadow_Cripple'),
  ['Tier besänftigen']=cast(1500,'Ability_Hunter_BeastSoothe'),
  ['Tier ermächtigen']=cast(500,'Spell_Shadow_DeathPact'),
  ['Tier freigeben']=cast(5000,'Spell_Nature_SpiritWolf'),
  ['Tier wiederbeleben']=cast(10000,'Ability_Hunter_BeastSoothe'),
  ['Tod und Verfall']=cast(2000,'Spell_Shadow_DeathAndDecay'),
  ['Totembündel der Witherbark herstellen']=cast(2000,'Spell_Lightning_LightningBolt01'),
  ['Totenbett']=cast(2000,'Spell_Shadow_Twilight'),
  ['Toxinspeichel']=cast(500,'Spell_Nature_CorrosiveBreath'),
  ['Toxinvernebler platzieren']=cast(3000,'INV_Cask_01'),
  ['Treantverbündete beschwören']=cast(1500,'Spell_Nature_ForceOfNature'),
  ['Tödliches Toxin+']=cast(3000,'Spell_Nature_CorrosiveBreath'),
  ['Umarmung der Witwe']=cast(500,'Spell_Arcane_Blink'),
  ['Untote fesseln']=cast(1500,'Spell_Nature_Slow'),
  ['Untote vertreiben']=cast(1500,'Spell_Holy_TurnUndead'),
  ['Untoten Skarabäus erwecken']=cast(1000,'Spell_Shadow_Contagion'),
  ['Verbreitetes Kätzchen beschwören']=cast(2000,'INV_Box_PetCarrier_01'),
  ['Verderbnis']=cast(2000,'Spell_Shadow_AbominationExplosion'),
  ['Verderbten Brühschlammer freigeben']=cast(5000,'INV_Potion_19'),
  ['Verführung']=cast(1500,'Spell_Shadow_MindSteal'),
  ['Vergrößern']=cast(2000,'Spell_Nature_Strength'),
  ['Verheerer der Magram beschwören']=cast(4000,'Spell_Shadow_RaiseDead'),
  ['Verhexung']=cast(2000,'Spell_Nature_Polymorph'),
  ['Verigans Faust schmieden']=cast(600,'Spell_Holy_RighteousFury'),
  ['Verkrüppeln']=cast(3000,'Spell_Shadow_Cripple'),
  ['Verkrüppelndes Gift']=cast(3000,'Ability_PoisonSting'),
  ['Verlassene Fertigkeiten']=cast(2500,'Spell_Shadow_AntiShadow'),
  ['Verschmelzende Brühschlammer']=cast(500,'INV_Potion_12'),
  ['Versteinert - Kanalisierung wirken - Bild']=cast(3000,'Spell_Nature_Cyclone'),
  ['Verwandlung']=cast(1500,'Spell_Nature_Polymorph'),
  ['Verwandlung: Kuh']=cast(1500,'Spell_Nature_Polymorph_Cow'),
  ['Verwandlung: Schildkröte']=cast(1500,'Ability_Hunter_Pet_Turtle'),
  ['Verzauberndes Schlaflied']=cast(1000,'Spell_Shadow_SoothingKiss'),
  ['Viper beschwören']=cast(1500,'Spell_Nature_ResistMagic'),
  ['Vom Azshara-Turm teleportieren']=cast(1000,'Spell_Nature_EarthBind'),
  ['Wahre Erfüllung']=cast(500,'Spell_Shadow_Charm'),
  ['Wappen der Vergeltung']=cast(1000,'INV_Shield_19'),
  ['Wasserelementar beschwören']=cast(2000,'Spell_Shadow_SealOfKings'),
  ['Weiter Rundschlag']=cast(4000,'Ability_Whirlwind'),
  ['Welken']=cast(1500,'Spell_Nature_NullifyDisease'),
  ['Welle der Heilung']=cast(3000,'Spell_Nature_MagicImmunity'),
  ['Welle der Heilung von Antu\'sul']=cast(1000,'Spell_Holy_Heal02'),
  ['Wellenbrecher']=cast(2000,'Spell_Frost_FrostNova'),
  ['Wichtel beschwören']=cast(10000,'Spell_Shadow_SummonImp'),
  ['Wiedergeburt']=cast(2000,'Spell_Nature_Reincarnation'),
  ['Wilde Regeneration']=cast(3000,'Spell_Nature_Rejuvenation'),
  ['Wildtier ängstigen']=cast(1500,'Ability_Druid_Cower'),
  ['Wille von Shahram']=cast(1000,'Spell_Holy_MindVision'),
  ['Winterspringfrostsäbler']=cast(3000,'Ability_Mount_PinkTiger'),
  ['Wirbelndes Sperrfeuer']=cast(1500,'INV_Spear_05'),
  ['Wucherwurzeln']=cast(1500,'Spell_Nature_StrangleVines'),
  ['Wundgift']=cast(3000,'INV_Misc_Herb_16'),
  ['Wurmschwung']=cast(1000,'INV_Misc_MonsterScales_05'),
  ['Zeitraffer']=cast(2000,'Spell_Arcane_PortalOrgrimmar'),
  ['Zerschmettern']=cast(1500,'Ability_Warrior_DecisiveStrike'),
  ['Zünder für Feuerwerksraketen herstellen']=cast(2000,'INV_Musket_04'),
  ['Zünder für Raketenbündel herstellen']=cast(2000,'INV_Misc_EngGizmos_03'),
  ['Ätzende Säure']=cast(1500,'Spell_Nature_Acid_01'),
}
batch(1500,'Temp','Dämmerungstrickfalle|Biegsamer Schienbeinknochen|Geistermagneten platzieren|Nach Kobalt graben|Schatz-Horde beschwören|Schatz-Horde beschwören\' - Bild|Windsor Tod DND')
batch(4000,'Temp','Ablagerungen sammeln|Den Köder anwenden|Edana Hasskralle beschwören|Geister austreiben|Magierkugel herstellen|Magierrobe herstellen|Manifestation der Säuberung|Teufelsfluch')
batch(1000,'Ability_Racial_Cannibalize','Abschreckknurren|Bedrohliches Knurren|Einschüchterndes Knurren|Terrorknurren')
batch(1500,'Spell_Fire_Volcano','Abtauchen Bild|Ouro Abtauchen Bild')
batch(1000,'Temp','Abzeichen entfernen|Armors Pfeil|Aspekt von Neptulon|Atal\'ai - Altar - Licht - Bild (DND)|Bannfluch rufen|Beschworener Urok|Blue Dragon Transform DND|Brut Nozdormus Fraktion +1000|Ehrenpunkte +138|Ehrenpunkte +228|Ehrenpunkte +378|Ehrenpunkte +398|Ehrenpunkte +50|Ehrenpunkte +82|Ewige Flamme löschen|Geschärfte Sinne|Green Dragon Transform DND|Ivus Teleporter Bild DND|Kalaran-Fackel herbeizaubern|Kristallkanone|Krähenhorstei stören|Melodische Ekstase|Nach Darnassus teleportieren - Ereignis|Nagmaras Liebestrank|Q. Pidos Pfeil werfen|Quest - Teleport Spawn-out|Red Dragon Transform DND|Reliktbündel herstellen|Ruchloser Angriff 001|Ruf - Ahn\'Qiraj Tempelendgegner|Ruf - Booty Bay +500|Ruf - Everlook +500|Ruf - Gadgetzan +500|Ruf - Ratchet +500|Ruf erhöhen|Rune des geschmolzenen Kerns löschen|Ruul Snowhoof Formwandel (DND)|Schleimbombardement|Schließen|Schock|Segnung rufen|Thelrin beschwören|Unbefeuerte Klinge platzieren|Verdammnisgebell\' lehren|Vergebung|Vipore-Katzengestalt DND|Vollständige Heilung|Vorführraum - Studenten transformieren|Waroshs Transformation|Zauber-Ablenkung (NYI)')
batch(1000,'Ability_Seal','Adlereule beschwören|Albinonatter beschwören|Albinoschnappkiefer beschwören|Ancona-Huhn beschwören|Azurblauen Welpling beschwören|Babyhai beschwören|Bandnatter beschwören|Baumfrosch beschwören|Blauen Flitzer beschwören|Blutpapagei beschwören|Bombay beschwören|Bombe beschwören|Braune Natter beschwören|Bronzewelpling beschwören|Cornish Rex beschwören|Diablo beschwören|Dr. Wackel beschwören|Dunkelwelpling beschwören|Ekelhaften Schlammling beschwören|Elfen-Irrwisch beschwören|Falkeneule beschwören|Falkenschnabelschnappkiefer beschwören|Feenling beschwören|Flachkopfschnappkiefer beschwören|Flinky beschwören|Gefleckten Hasen beschwören|Glimmernetz beschwören|Große Ohreule beschwören|Grüne Wassernatter beschwören|Grünen Ara beschwören|Gurky beschwören|Hippogryphenjunges|Hofhuhn beschwören|Hyazinth-Ara beschwören|Inselfrosch beschwören|Jubling beschwören|Jungen Grimmlingflitzer beschwören|Kakadu beschwören|Kakerlake beschwören|Lebensechte Kröte beschwören|Lederrückenschnappkiefer beschwören|Maine Coon beschwören|Mechanisches Huhn beschwören|Murki beschwören|Murky beschwören|Nymphensittich beschwören|Olivfarbenen Schnappkiefer beschwören|Orangene Tigerkatze beschwören|Panda beschwören|Pfeilfrosch beschwören|Poley beschwören|Präriehuhn beschwören|Präriehund beschwören|Purpurrote Natter beschwören|Purpurroten Welpling beschwören|Roboter beschwören|Ruhigen mechanischen Yeti beschwören|Scharlachrote Natter beschwören|Schneeeule beschwören|Schneehasen beschwören|Schnurri beschwören|Schwarze Königsnatter beschwören|Senegal beschwören|Siamkatze beschwören|Silberne Tigerkatze beschwören|Smaragdgrünen Welpling beschwören|Terky beschwören|Verderbtes Kätzchen beschwören|Waisenkind rufen|Waldfrosch beschwören|Waldkaninchen beschwören|Weißes Kätzchen beschwören|Weißes Plymouth-Rock-Huhn beschwören|Weißes Tigerbaby beschwören|Winnas Kätzchen freigeben|Winzigen Grünen Drachen beschwören|Winzigen Roten Drachen beschwören|Worgwelpen beschwören|Zergling beschwören')
batch(2000,'Spell_Fire_SelfDestruct','Alptraumgegenstand werfen|Ashcrombes Teleporter|Betäubungsbombe|Betäubungsbombenangriff|Bombe|Dynamit werfen|Feuersturm|Todesminen-Dynamit')
batch(10000,'Temp','Altar der Beschwörung herbeizaubern|Donnerschlag beschwören|Geistermagneten zerstören|Gnomischer Transporter|Ivus anrufen|Kreis des Rufens herbeizaubern|Naturgleichgewicht-Fehlschlag|Prismatische Barriere herbeirufen|Razelikh beschwören|Ruf des Nether|Rückruf|Schattenschlag beschwören|Spinndrüsen-Opferung|Thunderhorn-Brunnen säubern|Traumesriss heraufbeschwören|Uralte Glyphen zeichnen|Wildmane-Brunnen säubern|Windsor liest Schrifttafeln DND|Winterhoof-Brunnen säubern|Zornklaue freigeben')
batch(2000,'Temp','Altar der Gezeiten-Teleporter|Anvilmar-Teleporter|Aquementas beschwören|Arkanitboje platzieren|Arygos Rache|Atombomben-Attrappe|Auge von Yesmur (PT)|Betrunkene Boxencrew|Brut-Herausforderung an Urok|Bärenfalle platzieren|CreatureSpecial|Die Hunde loslassen|Dimensionsportal|Draco-Incarcinatrix 900|Dunkelhain-Teleporter|Dämmerwald-Teleporter|Elwynn-Teleporter|Explodieren|Fernsicht (PT)|Friedhof-Teleporter|Geburt|Gefüllten Verwahrungskasten herstellen|Giftbann|Goldhain-Teleporter|Groms Tribut|Gunthers Angesicht beschwören|Herz von Hakkar - Molthor verzehrt das Herz|J\'eevee beschwört ein Objekt|J\'eevee erlösen|Kanone abfeuern|Kasernen-Teleporter|Kloster-Teleporter|Kreischergeist beschwören|Krähenhorstwelpen beschwören|Leerer Festtagskrug|Leuchtturm-Teleporter|Lichtbarriere|Löschen|Magmaregen|Merithras Erwachen|Moonbrook-Teleporter|Neues Magiegeschoss (TEST)|Nimboyas behängte Pike platzieren|Onyxiawelpen beschwören|Ozzie explodiert|Rimblat lässt Blumen wachsen|Samuels sterbliche Überreste begraben|Schlag|Siegel aufheben|Taelan Tod|Teleporter zu Abtei von Nordhain|Temperaturanzeige|Treantteleporter|Umis Yeti freigeben|Unsichtbar - Bärenfalle platzieren|Urokdiener verschwinden|Urtumgeister beschwören|Uthers Tribut|Verderbter Redpath|Westfall-Teleporter|Wichtel freigeben|Zauber \'Arugal einbrüten\'|[PH] Nach Auberdine teleportieren|[PH] Nach Booty Bay teleportieren|[PH] Nach Grom\'Gol teleportieren|[PH] Nach Orgrimmar teleportieren|[PH] Nach Ratchet teleportieren|[PH] Nach Theramore teleportieren|[PH] Nach Undercity teleportieren|[PH] Zu Balthule teleportieren|[PH] Zum Hafen von Menethil teleportieren|[PH] Zum Teufelswald teleportieren')
batch(5000,'Temp','Anhänger platzieren|Arkanitdietrich|Bartür öffnen|Benedicts Truhe öffnen|Beutetruhe öffnen|Brandpulver|Briefkasten von Stratholme öffnen|Dagun beschwören|Den Seelenschinder wecken|Dunklen Kasten öffnen|Dämon der Kugel beschwören|Dämonenhacke|Echtsilberdietrich|Edelstein der Schlange|Fackelkombination|Fokussieren|Furis Teufelsross herbeizaubern ATTRAPPE DND|Geheimen Safe öffnen|Geldkassette öffnen|Golddietrich|Goldhain-Portal|Gor\'tesh-Kopf einpflanzen|Große Zephyriumladung|Großen Skarabäuskasten öffnen|Guses Signal platzieren|Hand von Iruxos|Ichmans Signal platzieren|Jeztors Signal platzieren|Kleine Zephyriumladung|Kollossusschlag|Käfig öffnen|Lord Valthalaks Geist freigeben DND|Maurys Fuß freigeben|Mulvericks Signal platzieren|Mächtige Zephyriumladung|Pantherkäfigschlüssel|Phiole füllen|Raptorfeder|Reliktfragment suchen|Reliktkasten öffnen|Ritual der Beschwörung|Rune des Öffnens|Rutengangtrance|Rysons Signal platzieren|Safe öffnen|Samenkörner pflanzen|Selbst-Auferstehung|Sicheren Safe öffnen|Silberdietrich|Silithidenei einsammeln|Skarabäuskasten öffnen|Slidores Signal platzieren|Stinkbombe neutralisieren|Strebenaktivierung|Säulenerforschung|Taschendieb (PT)|Temporalriss versetzen|Termiten fangen|Termitenfass öffnen|Truhe öffnen|Uldaman-Schlüsselstab|Verbrennung|Verteidigung aktivieren|Verzauberter Resonitkristall|Verzaubertes Gaeasamenkorn|Vipores Signal platzieren|Wort des Tauens|Xorothianisches Schreckensross herbeirufen|Öffnen|Öffnung|Übergießen')
batch(2000,'Spell_Shadow_AntiMagicShell','Antimagieschild|Auge von Immol\'thar')
batch(5000,'INV_Misc_Orb_03','Aquadynamischer Fischanlocker|Fleischfressender Wurm|Glänzendes Schmuckstück|Helle Schmuckstücke')
batch(3000,'Ability_Rogue_Disguise','Arbeiterverkleidung|Dauerhafte Tyrion-Illusion|Dauerhafte \'Bischöfin Tyriona\'-Illusion|Defiasverkleidung|Dunkeleisenzwerg-Verkleidung|Peon-Verkleidung|Splittersteintroggverkleidung|Syndikatsverkleidung|Südmeerpiratenverkleidung|Verkleidung als Hexer von Dalaran')
batch(1500,'Spell_Nature_Earthquake','Archaedas wecken\'-Bild (DND)|Steinzwerg wecken\'-Bild')
batch(3000,'INV_Misc_MonsterClaw_02','Arglist des Raptors|Ei zerstören')
batch(1500,'Spell_Holy_Silence','Arkane Bombe|Stille')
batch(1000,'Spell_Holy_MagicalSentry','Arkaner Geist II|Arkaner Geist III|Arkaner Geist IV|Arkaner Geist V')
batch(3000,'Ability_Mount_WhiteDireWolf','Arktischer Wolf|Frostwolfheuler|Grauer Wolf|Schneller Grauwolf|Schneller Waldwolf|Terrorwolf|Winterwolf')
batch(1000,'Ability_Marksmanship','Armbrust abschießen|Bogenschuss|Schusswaffe abfeuern')
batch(2000,'Ability_Marksmanship','Attrappenschuss|Schützen-Treffer')
batch(2000,'Spell_Shadow_RaiseDead','Auferstandenen Lakaien beschwören|Skelett beschwören|Zombie beschwören')
batch(10000,'Spell_Holy_Resurrection','Auferstehung|Erlösung|Symbol des Lebens')
batch(5000,'Spell_Shadow_EvilEye','Auge von Kilrogg|Laden')
batch(500,'Temp','Aynashas Pfeil|Brennstoff ins Freudenfeuer werfen|Dunkeleisenbier werfen|Elunes Kerze|Feuerwerk|Geist Spawn-out|Gong|Gong Zul\'Farrak Gong|Karangs Banner beschwören|Krähenhorstei einfrieren|Krähenhorstei einfrieren - Prototyp|Krähenhorstei holen|Krähenhorstwelpe - Spawningzauber|Schlangenstrunkranke heilen|Starren|Ungeschmiedetes Siegel platzieren|Untergebenen beschwören|Verwahrungskasten herstellen')
batch(2000,'Spell_Nature_Drowsy','Bansheefluch|Welkberührung')
batch(2000,'Spell_Shadow_Charm','Bedrohlicher Blick|Verhexung von Rabenklaue')
batch(1500,'Spell_Nature_CorrosiveBreath','Benebelnder Schmerz|Ätzgift')
batch(3000,'Spell_Shadow_UnsummonBuilding','Berührung des Todes|Trelanes Eiskälteberührung')
batch(1000,'Spell_Arcane_Blink','Beschwören|Fährtenleser des Syndikats (MURP) DND|Majordomus-Teleporter - Bild')
batch(5000,'Spell_Nature_Purge','Blackhand-Schreckenswirker beschwören|Blackhand-Veteranen beschwören|Schildwache beschwören|Theurgiker beschwören|Zauberwache beschwören')
batch(3000,'Ability_Mount_MechaStrider','Blauer Roboschreiter|Eisblauer Roboschreiter|Grüner Roboschreiter|Leuchtend grüner Roboschreiter|Lila Roboschreiter|Rotblauer Roboschreiter|Roter Roboschreiter|Schneller gelber Roboschreiter|Schneller grüner Roboschreiter|Schneller weißer Roboschreiter|Schwarzer Schlachtenschreiter|Stahlroboschreiter|Unlackierter Roboschreiter|Weißer Roboschreiter')
batch(3000,'Ability_Mount_MountainRam','Blauer Widder|Brauner Widder|Frostwidder|Grauer Widder|Schneller brauner Widder|Schneller grauer Widder|Schneller weißer Widder|Schwarzer Kriegswidder|Schwarzer Widder|Streitwidder der Stormpike|Weißer Widder')
batch(3000,'Ability_Mount_Undeadhorse','Blaues Skelettpferd|Braunes Skelettpferd|Grünes Skelettschlachtross|Purpurnes Skelettschlachtross|Rotes Skelettpferd|Rotes Skelettschlachtross|Skelettpferd|Skelettross|Todesstreitross')
batch(1500,'Spell_Holy_FlashHeal','Blitzheilung|Lichtblitz')
batch(3000,'Spell_Nature_Lightning','Blitzschlag|Polaritätsveränderung|Springblitzschlag')
batch(2000,'Spell_Nature_Lightning','Blitzschlagatem|Echsenschlag|Funke')
batch(2000,'Spell_Frost_IceStorm','Blizzard|Manasturm')
batch(1000,'Spell_Shadow_LifeDrain','Blutgeheul|Brennenden Verbannten verbannen|Donnernden Verbannten verbannen|Rückhand|Schäumenden Verbannten verbannen')
batch(10000,'INV_Misc_Rune_01','Bly\'s Band\'s Escape|Ruhestein')
batch(3000,'Ability_GolemStormBolt','Bombardieren|Bombardieren II|Fels werfen|Fels werfen II')
batch(3000,'Ability_Mount_Kodo_03','Brauner Kodo|Großer brauner Kodo')
batch(3000,'Ability_Mount_BlackDireWolf','Brauner Wolf|Großer Waldwolf|Roter Wolf|Schneller brauner Wolf|Schwarzer Kriegswolf|Schwarzer Wolf')
batch(3000,'Ability_Mount_RidingHorse','Braunes Pferd|Kastanienbraune Stute|Palamino-Hengst|Palomino-Hengst|Schecke|Schimmel|Schneller Brauner|Schneller Palomino|Schnelles weißes Ross')
batch(5000,'Spell_Holy_GreaterHeal','Brust erfüllen - Absorbieren|Brust erfüllen - Geringe Willenskraft|Brust erfüllen - Geringes Absorbieren|Brust erfüllen - Schwache Willenskraft|Umhang erfüllen - Schwacher Schutz|Umhang erfüllen - Schwacher Widerstand|Waffe erfüllen - Wildtiertöter')
batch(4000,'Spell_Shadow_LifeDrain','CHUs QUESTZAUBER|Nostalgie|Yennikus Befreiung')
batch(4000,'Spell_Nature_Purge','Defibrillation|Geist der Vergangenheit beschwören')
batch(3000,'Spell_Fire_SelfDestruct','Der Große|Feurige Lohe|Flammenexplosion|Flammenstachel|Flammenstoß|Flächenbrand|Höllenfeuer|Höllenfeuer II|Höllenfeuer III|Inferno-Muschelschale')
batch(5000,'Spell_Fire_SelfDestruct','Detonation|Pionierexplosion|Skelettminenarbeiterexplosion')
batch(1000,'Spell_Fire_SelfDestruct','Dichtes Dynamit|Dunkeleisenbombe|Dynamit|EZ-Thro-Dynamit|Eisengranate|Flammen von Shahram|Goblin-Mörser|Grobes Dynamit|Große Bronzebombe|Große Eisenbombe|Große Kupferbombe|Hochexplosive Bombe|Kleine Bronzebombe|Mithrilschrapnellbombe|Raue Kupferbombe|Raues Dynamit|Robustes Dynamit|Schweres Dynamit|Thoriumgranate')
batch(7000,'Temp','Die Uralten herbeirufen|Triage|Zeichenset')
batch(2000,'Spell_Shadow_AntiShadow','Dornenfluch|Fluch des Dunkelmeisters')
batch(2500,'INV_Misc_Bowl_01','Dreschadongerippe platzieren|Löwengerippe platzieren|Verführungsdrüse anwenden|Wahrsageschale herstellen')
batch(1000,'Spell_Shadow_Metamorphosis','Dunkeleisenlandmine|Goblin-Landmine|Mechanisches Eichhörnchen')
batch(1000,'INV_Drink_04','Dunkler Rumsey-Rum|Schwarzer Rumsey Rum')
batch(3000,'Spell_Shadow_Haunting','Dunkles Geflüster|Helculars Marionetten beschwören')
batch(1500,'Spell_Magic_PolymorphPig','Ebergeist beschwören|Verwandlung: Schwein')
batch(2000,'Spell_Magic_LesserInvisibilty','Einfacher Gruppen-Teleporter|Inkantation der Manifestation|Opfer verwandeln')
batch(1000,'Spell_Magic_LesserInvisibilty','Einfacher Teleporter|Einfacher Teleporter - Andere|Fluch von Shahram|Teleporter')
batch(10000,'Spell_Fire_Fire','Einfaches Lagerfeuer|Helles Lagerfeuer')
batch(1500,'Spell_Shadow_LifeDrain02','Einhüllende Schatten|Lebensdiebstahl')
batch(2000,'Spell_Nature_Cyclone','Einhüllende Winde|Sandstoß')
batch(2000,'Spell_Shadow_Teleport','Einsperren|Kristallblitzstrahl')
batch(2000,'Spell_Frost_FrostBolt02','Eisblitz|Frostblitz-Salve')
batch(1000,'Spell_Frost_Wisp','Eiskalter Atem|Wasserblase')
batch(500,'Ability_Ensnare','Elektrifiziertes Netz|Hakennetz')
batch(500,'Spell_Fire_Fireball02','Elementarfeuer|Kristallstaubmörser')
batch(3000,'Ability_Mount_Raptor','Elfenbeinfarbener Raptor|Obsidianschwarzer Raptor|Rotgescheckter Raptor|Schneller Razzashiraptor|Schneller blauer Raptor|Schneller olivfarbener Raptor|Schneller orangener Raptor|Schwarzer Kriegsraptor|Smaragdfarbener Raptor|Türkisfarbener Raptor|Violetter Raptor')
batch(1500,'Spell_Shadow_Cripple','Energieentzug|Verbannen')
batch(2000,'Spell_Shadow_CurseOfMannoroth','Entkräften|Fluch der Stämme')
batch(3000,'Ability_Temp','Erdelementar|Feuerelementar')
batch(3000,'Spell_Shadow_CreepingPlague','Erkrankte Spucke|Schleichender Schimmelpilz')
batch(2000,'Spell_Shadow_Fumble','Erleuchtung|Sicht verdunkeln')
batch(2000,'Spell_Holy_Renew','Erneuerung|Julies Segen')
batch(3000,'Spell_Holy_GreaterHeal','Erste Hilfe|Große Heilung')
batch(10000,'Spell_Fire_SelfDestruct','Everlook Transporter|Implosion')
batch(1000,'Spell_Fire_Fireball02','Explosivgeschoss|Explosivschuss')
batch(3000,'Temp','Fackel zur Dämonenbeschwörung|Flammen der Vergeltung|Frostöl|Geringes Manaöl|Geringes Zauberöl|Gesegnetes Zauberöl|Geweihte Waffe|Glyphen des Zauberschutzes herbeirufen|Gnomen-Kameraverbindung|Goblin-Kameraverbindung|Grark fangen|Hervorragendes Manaöl|Hervorragendes Zauberöl|Klinge schärfen|Klinge schärfen II|Klinge schärfen III|Klinge schärfen IV|Klinge schärfen V|Knirschkiefer beschwören|Kroshius entzünden|Magierblick|Massiver Mörser|Meboks Klugheitstrank|Mondklaue beschwören|Naturgleichgewicht|Netheredelstein|Orakel platzieren|Quest - Sergra Darkthorn - Zauber|Raketenschlag|Rekonstruktion|Riss herstellen|Ritualglocke reparieren (DND)|Ritualkerze reparieren (DND)|Ritualknoten reaktivieren|Rotationsauslöser|Schattenöl|Schmuckstück benutzen|Schwaches Manaöl|Schwaches Zauberöl|Sergra Darkthorn|Smokeys Sprengstoff platzieren|Stumpfe Waffe erweitern|Stumpfe Waffe erweitern II|Stumpfe Waffe erweitern III|Stumpfe Waffe erweitern IV|Stumpfe Waffe intensivieren V|Störung|Test Klinge schärfen|Time Stop Visual DND|Waffe schärfen - Kritisch|Wird aufgefüllt|Worte von Celebras rezitieren|Zauberöl|Zeitstopp')
batch(1000,'Spell_Fire_Immolation','Fanatische Klinge|Feuerschild|Feuerschild II|Feuerschild III|Feuerschild IV')
batch(3000,'Spell_Fire_FlameBolt','Feuerballsalve|Flammenspeien')
batch(3000,'Spell_Fire_FireBolt02','Feuerblitz II|Feuerblitz III|Feuerblitz IV')
batch(2000,'Spell_Fire_Immolation','Feuerbrand|Sengende Flammen')
batch(3000,'Spell_Nature_NullifyDisease','Fieberhafte Erschöpfung|Gedankenbenebelndes Gift|Gedankenbenebelndes Gift II|Gedankenbenebelndes Gift III')
batch(2300,'Temp','Flagge aufstellen|Signalfackel platzieren')
batch(1000,'Spell_Fire_Fireball','Flammen verstärken|Flammenpeitsche|Mal der Flammen')
batch(1700,'Spell_Fire_Fire','Flammenatem|Flammenschauer')
batch(2000,'Spell_Fire_Fire','Fleisch entzünden|Glut beschwören|Lebendige Flamme beschwören|Schmelzschlag|Seelenzertrümmerung|Wagen beschädigen')
batch(1000,'Spell_Shadow_AntiShadow','Fluch der Heilung|Schattenschale|Voodoo')
batch(1000,'Spell_Shadow_CurseOfMannoroth','Fluch der Schwäche|Unheiliger Fluch|Voodooverhexung')
batch(1500,'Spell_Shadow_UnholyFrenzy','Fluch der Seuchenratte|Gedankenschlag|Thules Wut')
batch(2000,'Spell_Holy_HarmUndeadAura','Flüchtige Infektion|Verfallene Beweglichkeit|Verfallene Stärke|Willensverfall')
batch(3000,'Ability_Mount_WhiteTiger','Frostsäbler|Gefleckter Frostsäbler|Gestreifter Frostsäbler|Schneller Frostsäbler')
batch(1000,'Spell_Frost_WizardMark','Frostwiderstand|Schattenwiderstand')
batch(2000,'Spell_Nature_ChainLightning','Gabelblitzschlag|Megavolt')
batch(3000,'Spell_Shadow_ShadowWordDominate','Gedankenkontrolle|Herrschaft der Seele')
batch(3000,'Ability_Mount_BlackPanther','Gefleckter Panther|Gestreifter Nachtsäbler|Nachtsäbler|Panther|Schneller Schattensäbler|Schneller Sturmsäbler|Schwarzer Kriegstiger')
batch(3000,'Spell_Nature_MoonGlow','Geist auffüllen|Geist auffüllen II')
batch(2000,'Spell_Shadow_Possession','Geistdiebstahl|Wehklagen der Banshee')
batch(3000,'Spell_Nature_SpiritWolf','Geisterwolf|Wildgeist|Wildgeist II')
batch(3000,'Ability_Mount_JungleTiger','Gelbbraune Säblerkatze|Goldene Säblerkatze|Leopard|Schneller Dämmerungssäbler|Schneller zulianischer Tiger|Tiger|Urzeitleopard')
batch(6000,'Temp','Geläutertes Wasser versprühen|Superkristall')
batch(3000,'INV_Ammo_Bullet_03','Geschoss abfeuern|Rakete abfeuern')
batch(3000,'INV_Stone_04','Gesundheitsstein herstellen|Gesundheitsstein herstellen (erheblich)|Gesundheitsstein herstellen (gering)|Gesundheitsstein herstellen (groß)|Gesundheitsstein herstellen (schwach)')
batch(2500,'Spell_Nature_CorrosiveBreath','Giftblitz|Giftspucke|Monstrositätenspucke|Schleimblitz|Toxinspucke|Toxischer Blitz|Ätzende Giftspucke')
batch(5000,'Spell_Nature_EarthBindTotem','Glutseher - Start|Uldaman Sub-Boss Agro|Uldaman-Boss-Aggro')
batch(3000,'Ability_Mount_Kodo_02','Graublauer Kodo|Grüner Kodo')
batch(3000,'Ability_Mount_Kodo_01','Grauer Kodo|Großer grauer Kodo|Großer weißer Kodo|Schwarzer Kriegskodo')
batch(3000,'Spell_Nature_Invisibilty','Große Unsichtbarkeit|Unsichtbarkeit|Verzauberte Schnelligkeit')
batch(2000,'Spell_Shadow_CurseOfAchimonde','Großes Zeug abbrechen|Zeug abbrechen')
batch(1000,'INV_Drink_03','Grüner Gordokgrog|Rumsey-Rum')
batch(2500,'Spell_Holy_HolySmite','Göttliche Pein|Heiliges Schmettern')
batch(1000,'Spell_Holy_Heal','Heilsprache|Heilsprache II')
batch(2000,'Spell_Holy_LayOnHands','Heilungszauberschutz|Überragender Heilungszauberschutz')
batch(2000,'Spell_Shadow_SummonInfernal','Höllenbestiendiener beschwören|Inferno')
batch(1000,'Spell_Shadow_Teleport','Illusionäre Traumbehüter beschwören|Illusionäres Gespenst beschwören|Massenbannung|Schild der Reflektion|Werwolfirrbild beschwören')
batch(2000,'Spell_Fire_SealOfFire','Illusionären Nachtmahr beschwören|Illusionäres Trugbild beschwören')
batch(2000,'Spell_Shadow_LifeDrain','Ishamuhale beschwören|Witz erzählen')
batch(4500,'Spell_Holy_Restoration','Jarkals Übersetzung|Talvashs Halskettenreparatur')
batch(1300,'Spell_Shadow_ChillTouch','Kahlen Worg rufen|Sabbernden Worg rufen|Werwolfschrecken rufen')
batch(4500,'Temp','Kerlonian wecken|Shays Glocke')
batch(3000,'Spell_Shadow_ManaBurn','Kettenbrand|Manabrand')
batch(2500,'Spell_Shadow_BlackPlague','Klonen|Sumpfbrühschlammer beschwören')
batch(5000,'Trade_Fishing','Kodokombobulator|Nachtkriecher')
batch(2000,'Spell_Shadow_CallofBone','Krankheitsschuss|Seuchenwolke|Wandernde Seuche|Würgeseuche')
batch(3000,'Spell_Holy_BlessingOfProtection','Kreis der Heilung|Proudmoores Verteidigung')
batch(2000,'Spell_Nature_Sleep','Kristallener Schlummer|Naralex\' Alptraum')
batch(4000,'Ability_Marksmanship','Langschuss II|Langschuss III')
batch(3000,'Spell_Shadow_ShadowBolt','Leereblitz|Schattenblitz|Schattenblitzsalve')
batch(20000,'Temp','Läuterung von Atiesh|Saphiron')
batch(1300,'Temp','Magathas Brandpulver|Mor\'rogal verzaubern|Salbe auftragen|Tammras Schössling')
batch(1000,'Spell_Nature_Sleep','Matsch schleudern|Schmutz schleudern|Tintenschauer')
batch(5000,'Spell_Shadow_LifeDrain','Mit Köpfen sprechen|Säuberungstotem herstellen|Wasser der Seher herstellen')
batch(10000,'Spell_Shadow_LifeDrain','Myzrael beschwören|Spinnengott beschwören')
batch(5000,'INV_Misc_Bomb_05','NG-5-Ladung einstellen (Blau)|NG-5-Ladung einstellen (Rot)')
batch(2000,'Spell_Misc_Drink','Neulieferung|Trankwurf')
batch(2000,'INV_Misc_Bowl_01','PX83-Enigmatron herstellen|Stinkbombe werfen')
batch(2000,'Ability_Poisons','Parasit|Vergiftete Harpune|Vergifteter Schuss')
batch(10000,'Spell_Arcane_PortalDarnassus','Portal: Darnassus|Ritual der Verdammnis')
batch(10000,'Spell_Arcane_PortalIronForge','Portal: Ironforge|Prinzessin beschwört Portal')
batch(10000,'Spell_Arcane_PortalUnderCity','Portal: Karazhan|Portal: Undercity')
batch(6000,'Spell_Fire_Fireball02','Pyroschlag|Seelenfeuer')
batch(3000,'Ability_Mount_NightmareHorse','Rappe|Schwarzes Schlachtross')
batch(2500,'Temp','Ringo wiederbeleben|Shy-Rotam beschwören|Worgwelpen einfangen|Zelt zerstören')
batch(2000,'Spell_Nature_AbolishMagic','Rissleuchtfeuer|Schaden verstärken|Zorn')
batch(2000,'Spell_Shadow_ChillTouch','Ruf des Grabes|Stichschatten|Verbrennen')
batch(1000,'Ability_Ambush','Rysons allsehendes Auge|Weisheit der Winterax')
batch(3000,'Ability_TheBlackArrow','Salve|Salve II')
batch(2000,'Spell_Fire_Incinerate','Schattenflamme|Schredderrüstungsschmelze')
batch(3000,'Spell_Nature_Swiftness','Schlachtross beschwören|Teufelsross beschwören')
batch(1500,'Spell_Nature_Sleep','Schlaf|Winterschlaf')
batch(30000,'Spell_Shadow_LifeDrain','Schlangensäuberung|Vision hervorrufen')
batch(1000,'Spell_Nature_SlowPoison','Schleichendes Gift|Schleichendes Gift II|Verlangsamendes Gift')
batch(1500,'Spell_Fire_SealOfFire','Schneller Flammenzauberschutz|Schneller Frostzauberschutz')
batch(1000,'Spell_Shadow_ShadowPact','Schreckenskralle|Stalvans Fluch|Timmys Fluch')
batch(3000,'Spell_Holy_Heal','Schwachen Trank trinken|Trank trinken')
batch(1000,'Spell_Shadow_MindSteal','Schwachsinn|Schwachsinn II|Schwachsinn III')
batch(2000,'Spell_Shadow_Haunting','Seelenbrecher|Thistlenettles Zug')
batch(7000,'Spell_Fire_SelfDestruct','Selbstdetonation|Selbstzerstörung')
batch(1500,'Spell_Fire_SoulBurn','Sengender Schmerz|Versengen')
batch(1000,'Spell_Shadow_RaiseDead','Skelett der Atal\'ai beschwören|Totenerweckung')
batch(3000,'Ability_Poisons','Sofort wirkendes Gift|Sofort wirkendes Gift II|Sofort wirkendes Gift III|Sofort wirkendes Gift IV|Sofort wirkendes Gift V|Sofort wirkendes Gift VI')
batch(3000,'Spell_Frost_ManaRecharge','Sol H|Sol L|Sol M|Sol U')
batch(500,'Ability_ImpalingBolt','Spitzer Stachel|Stachelsalve')
batch(2000,'Spell_Shadow_BlackPlague','Spukgeister|Spukphantome')
batch(3000,'Spell_Nature_Acid_01','Säurespucke|Ätzende Säurespucke')
batch(2000,'Spell_Nature_EarthBind','Test der Lehre|Umschließende Gespinste|Windstoß')
batch(3000,'Ability_Rogue_DualWeild','Tödliches Gift|Tödliches Gift II|Tödliches Gift III|Tödliches Gift IV|Tödliches Gift V')
batch(1000,'Spell_Shadow_Fumble','Ungeschick|Ungeschick II|Ungeschick III')
batch(1000,'Spell_Nature_Regeneration','Wildtierklauen|Wildtierklauen II|Wildtierklauen III')
DFUI_Libs.interrupts={
  ["Schildhieb"] = true,
  ["Zuschlagen"] = true,
  ["Tritt"] = true,
  ["Erdschock"] = true,
  ["Kriegsdonner"] = true,
  ["Erschütternder Schlag"] = true,
  ["Sturmangriffsbetäubung"] = true,
  ["Betäubung abfangen"] = true,
  ["Hammer der Gerechtigkeit"] = true,
  ["Fieser Trick"] = true,
  ["Solarplexus"] = true,
  ["Nierenhieb"] = true,
  ["Stille"] = true,
  ["Gegenzauber"] = true,
  ["Gegenzauber - zum Schweigen gebracht"] = true,
  ["Hieb"] = true,
  ["Furcht"] = true,
  ["Schreckensgeheul"] = true,
  ["Psychischer Schrei"] = true,
  ["Drohruf"] = true,
  ["Sternenfeuerbetäubung"] = true,
  ["Rachebetäubung"] = true,
  ["Verbesserter erschütternder Schuss"] = true,
  ["Einschlag"] = true,
  ["Feuerschwall"] = true,
  ["Blackout"] = true,
  ["Betäuben"] = true,
  ["Streitkolbenbetäubung"] = true,
  ["Erderschütterer"] = true,
  ["Buße"] = true,
  ["Streuschuss"] = true,
  ["Blenden"] = true,
  ["Winterschlaf"] = true,
  ["Stich des Flügeldrachen"] = true,
  ["Raue Kupferbombe"] = true,
  ["Große Kupferbombe"] = true,
  ["Kleine Bronzebombe"] = true,
  ["Große Bronzebombe"] = true,
  ["Große Eisenbombe"] = true,
  ["Mithrilschrapnellbombe"] = true,
  ["Hochexplosive Bombe"] = true,
  ["Dunkeleisenbombe"] = true,
  ["Eisengranate"] = true,
  ["M73 Schrapnellgranate"] = true,
  ["Thoriumgranate"] = true,
  ["Goblin-Mörser"] = true,
}
DFUI_Libs.class={
  ["Hexenmeister"] = "WARLOCK",
  ["Krieger"] = "WARRIOR",
  ["Jäger"] = "HUNTER",
  ["Magier"] = "MAGE",
  ["Priester"] = "PRIEST",
  ["Druide"] = "DRUID",
  ["Paladin"] = "PALADIN",
  ["Schamane"] = "SHAMAN",
  ["Schurke"] = "ROGUE",
}
DFUI_Libs.judgements={
  ["Richturteil der Gerechtigkeit"] = true,
  ["Richturteil des Lichts"] = true,
  ["Richturteil der Weisheit"] = true,
  ["Richturteil des Kreuzfahrers"] = true,
}
DFUI_Libs.debuffs={
  ['Arkane Geschosse']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=5.0,[5]=5.0,[6]=5.0,[7]=5.0,[8]=5.0,[0]=5.0,},
  ['Belästigen']={[1]=10.0,[2]=20.0,[3]=30.0,[0]=30.0,},
  ['Betäubender Schlag']={[1]=3.0,[2]=5.0,[0]=5.0,},
  ['Donnerknall']={[1]=10.0,[2]=14.0,[3]=18.0,[4]=22.0,[5]=26.0,[6]=30.0,[0]=30.0,},
  ['Eisketten']={[1]=15.0,[2]=20.0,[0]=20.0,},
  ['Eiskältefalle']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Feuerball']={[1]=4.0,[2]=6.0,[3]=6.0,[4]=8.0,[5]=8.0,[6]=8.0,[7]=8.0,[8]=8.0,[9]=8.0,[10]=8.0,[11]=8.0,[12]=8.0,[0]=8.0,},
  ['Frostblitz']={[1]=5.0,[2]=6.0,[3]=6.0,[4]=7.0,[5]=7.0,[6]=8.0,[7]=8.0,[8]=9.0,[9]=9.0,[10]=9.0,[11]=9.0,[0]=9.0,},
  ['Furcht']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Hammer der Gerechtigkeit']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=6.0,[0]=6.0,},
  ['Hieb']={[1]=2.0,[2]=3.0,[3]=4.0,[0]=4.0,},
  ['Kopfnuss']={[1]=25.0,[2]=35.0,[3]=45.0,[0]=45.0,},
  ['Mondfeuer']={[1]=9.0,[2]=12.0,[3]=12.0,[4]=12.0,[5]=12.0,[6]=12.0,[7]=12.0,[8]=12.0,[9]=12.0,[10]=12.0,[0]=12.0,},
  ['Nierenhieb']={[1]=0,[2]=1.0,},
  ['Schlaf']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Schreckensgeheul']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Untote fesseln']={[1]=30.0,[2]=40.0,[3]=50.0,[0]=50.0,},
  ['Untote vertreiben']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Verbannen']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Verderbnis']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=18.0,[5]=18.0,[6]=18.0,[7]=18.0,[0]=18.0,},
  ['Verlangsamen']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Verwandlung']={[1]=20.0,[2]=30.0,[3]=40.0,[4]=50.0,[0]=50.0,},
  ['Verwunden']={[1]=9.0,[2]=12.0,[3]=15.0,[4]=18.0,[5]=21.0,[6]=21.0,[7]=21.0,[0]=21.0,},
  ['Wildtier ängstigen']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Winterschlaf']={[1]=20.0,[2]=30.0,[3]=40.0,[0]=40.0,},
  ['Wucherwurzeln']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=21.0,[5]=24.0,[6]=27.0,[0]=27.0,},
  ['Zaubersperre']={[1]=6.0,[2]=8.0,[0]=8.0,},
}
fixed(300.0,'AE Charm|Abtrennung|Arugals Gabe|Auraschock|Baggererkrankung|Chromatische Mutation|Dunkle Energie|Dunkler Schlamm|Dämonensklave|Eitriges Enzym|Fluch der Elemente|Fluch der Feuerbrand|Fluch der Schatten|Gehennas Fluch|Heulende Wut|Infizierte Wunde|Infiziertes Rückgrat|Krabblergift|Krankheitsschuss|Lucifrons Fluch|Mana entzünden|Marduk den Schwarzen beschwören|Schattenhornfluch|Shazzrahs Fluch|Spukgeister|Spukphantome|Stachelstich|Stärke entziehen|Tod durch Ertrinken|Verfallene Beweglichkeit|Verfallene Stärke|Verlassene Fertigkeiten|Wandernde Seuche|Würgeseuche|Ätzende Säure')
fixed(15.0,'Ablenkende Spucke|Ablenkender Schmerz|Adlerklaue|Aufspießen|Aura-Absaugen (PT)|Beherrschung|Blutgeheul|Blutsturz|Druidenschlummer|Eiskälte|Feuerbrand|Feuerbrandfalle|Fluch der Zungen|Flüssiges Metall|Frostbeulen|Furcht (NYI)|Gedanken vergiften|Gedankenbesänftigung|Gesundheit wegsaugen|Giftiger Stich|Giftspucke|Heimtückisches Zerfleischen|Kaltauge|Kampfrausch|Kniesehne|Kristallener Schlummer|Magmafesseln|Matsch schleudern|Nachtseeles Klagelied|Naralex\' Alptraum|Peinigender Schmerz|Peitschenkrautwurzeln|Rüstung spalten|Schattenbefehl|Schattenmal|Schattenverwundbarkeit|Schlangenbiss|Schleier des Schattens|Seelendieb|Seelenkorruption|Stasis|Statische Leitung|Stichschuss|Sul\'thraze|Terrorknurren|Tiefer Schlummer|Tier besänftigen|Tintenschauer|Toxische Salve|Tödliche Wunde|Verführung|Versklaven|Verwirrtheit|Verzehren|Waffe ergreifen|Winterkälte|Wundgift|Zangengriff|Zerfleischen')
fixed(7.0,'Ablenkungsbewegung|Geisterhafter Stoß|Netzwirbel|Schleier der Dunkelheit')
fixed(30.0,'Abschreckknurren|Alptraumkreatur|Aura des Befehls|Bedrohliches Knurren|Berserker|Biss der Fäulnis|Blutblütengift|Brandzeichen der Schädelesse|Demoralisieren|Demoralisierender Ruf|Demoralisierendes Gebrüll|Demoralisierungsruf|Dirks intelligentes Gift|Einsperren|Eitriger Atem|Elementarverwundbarkeit|Erdbohrersäure|Eskhandars Krallenhieb|Fackelexplosion|Fackelwurf|Feuermeer|Feuerverwundbarkeit|Flammen verstärken|Flasche Gift|Fluch der Sprachen|Fünf-Fettfinger-Pressur-Herzexplosionstechnik|Gedankenverfall|Gift|Gift der Atal\'ai|Gifthautsekret|Herz von Hakkar Beschwörungskreis herstellen|Herz von Hakkar \'Explosion\' herstellen|Herz von Hakkar \'Riss\' herstellen|Heulende Klinge|Hirnhacker|Hirnschaden|Jeff Dummy 1|Jeff Dummy 2|Katalysator des Zaraschwarms|Kreuzfahrerstoß|Krückstock des Sklaventreibers|Kühlung|Lebensentzug|Magmaspritzer|Magmaspucke|Mal der Detonation|Naraxis-Gespinst|Nekrotisches Gift|Paralysieren|Räuderipper|Rüstung schwächen|Rüstung zerreißen|Rüstung zerschmettern|Schleichendes Gift|Schleichendes Gift II|Schwachsinn|Schwachsinn II|Schwachsinn III|Schwarzer Pfeil|Schwächende Krankheit|Seelenbrecher|Segen des Siphons|Sengschlag|Sickernde Weide|Spinnengift|Sägebiss|Säureschleim|Säurespritzer|Säurespucke|Tollkühnes Stürmen|Tollwütiges Maul|Tunnelgräbersäure|Umarmung der Witwe|Ungeschick|Ungeschick II|Ungeschick III|Ungewollte Transformation|Unterbrechen (PT)|Veknisskatalysator|Verdorbene Heilung|Verdorbene Totems|Verhexung von Rabenklaue|Virulentes Gift|Wilde Magie|Wilder Sturmangriff|Wilder Sturmangriff II|Wilder Sturmangriff III|Wilder Sturmangriff IV|Wilder Sturmangriff V|Zerreißendes Spalten|Zuls Aura herstellen|Ätzgift')
fixed(2.0,'Absitzschuss|Anspringen|Aspekt von Arlokk|Axt werfen|Axtwirbel|Betäuben|Bodenbeben|Dornensalve|Einschlag|Eisblitz|Eisnova|Erdschock|Fleddern|Fässchenfalle|Golemaggs Vertrauen|Hand von Ragnaros|Hexenmeisterschrecken|Inferno Effekt|Kopfzerkracher|Kriegsdonner|Luftschlinge|Malowns Zerschmetterer|Massives Beben|Niederschlagen|Peitsche|Peitschen|Rache des Flammenschockers|Rasender Sturzflug|Reinigung|Rückhand|Schildschlag|Schnapptritt|Schockwelle|Schwanzpeitscher|Schädelkracher|Taelans Leiden|Tritt - zum Schweigen gebracht|Verderbte Furcht|Verheeren|Wirbeltrip|Wirbelwind|Wüterich anlocken|Zermalmen|Zerschmettern|Überlebensinstinkt')
fixed(8.0,'Abstoßendes Starren|Angriff des Frostbrands|Arkane Wucht|Aufschlitzen|Aura der Pein|Bluttrinker|Brennende Winde|Drohruf|Einhüllende Gespinste|Einhüllendes Gespinst|Einlullendes Gift|Einschüchterndes Gebrüll|Eiskalte Berührung|Elementarfeuer|Entkräftender Sturmangriff|Entscheidende Wunde|Fehlgeschlagene Verwandlung|Frost Nova|Frostblitz-Salve|Frostnova|Frostschock|Gespinst|Handschnappen|Jucken|Juckreiz|Lebende Bombe|Lähmendes Gift|Manabrand|Neutralisieren|Offene Wunde|Ohrenbetäubendes Kreischen|Opfern|Panik|Psychischer Schrei|Rechtschaffenes Feuer|Schattenschwinges Schatten|Schlammflossenfungus|Sehnenriss|Sehnenschnitt|Seuchennebel|Thistlenettles Zug|Umschlingen|Versteinern|Vipernbiss|Welkstoß|Zeitraffer')
fixed(1.0,'Alle Fesseln entfernen|Blinzeln|Eberangriff|Harsche Winde|Spinnennetz|Sturmangriffsbetäubung')
fixed(10.0,'Angriffsreihenfolge|Arugals Fluch|Aspekt von Venoxis|Aura des Kampfes|Befrieden|Benebelnder Schmerz|Besudeltes Blut|Blenden|Chemie-Schälung|Dampfstrahl|Der Segen von Nordrassil|Drohende Verdammnis|Einhüllende Winde|Einstechen|Eisgrabmal|Eiskühlenova|Eisschlag|Eiszapfen|Eitriger Gestank|Elektrifiziertes Netz|Entwaffnen|Entweiht|Erkrankte Spucke|Falle|Fangzahn der Kristallspinne|Felsen|Festfrieren|Fixieren|Fluch des Seuchenfürsten|Frost|Frostschuss|Gedanken beherrschen|Gedankenbenebelndes Gift|Gegenzauber|Gespinst II|Gespinstexplosion|Gespinstschauer|Giftblitz|Giftblitzsalve|Greifende Ranken|Griff des Befehls|Großbrand|Hakennetz|Hammer des Richters|Heiliges Feuer|Hochentwickelte Zielattrappe Spawneffekt|Inferno-Muschelschale|Kampfnetz|Konzentration|Leereblitz|Luftblasen|Magiereflexion|Manaschwäche|Monstrositätenspucke|Mutagene Injektion|Net-o-Matik|Netz|Rasender Befehl|Rattennova|Rechtschaffene Schwächung|Richturteil der Gerechtigkeit|Richturteil der Weisheit|Richturteil des Kreuzfahrers|Richturteil des Lichts|Rußschicht|Schaden verstärken|Schadenschild|Schallexplosion|Schattenflamme|Schlafwandeln|Schmarotzerschlange|Schmutz schleudern|Schwere Wunde|Seelen-Siphon|Seelensauger|Skorpidgift|Smariss\' Aura|Smite-Stampfen|Spinnenkuss|Stampfen|Starkes Spalten|Steif frieren|Test Strike W35|Test Strike W50|Teufelssaurierhaken|Tiefer Schlaf|Totenbett|Tödlicher Stoß|Unausweichliches Schicksal|Uups!|Verderbnis der Erde|Verhexung|Verhexung von Jammal\'an|Verlangsamender Brühschlammer|Verwandlung: Huhn|Verwandlung: Schaf|Verwesendes Fleisch|Verzauberndes Schlaflied|Verzögerung|Wellenbrecher|Zerstückeln|Zorn des Seuchenfürsten|Zurechtstutzen|scaler test|Ätzende Giftspucke|Ätzende Säurespucke')
fixed(18.0,'Anspringblutung|Erdrosseln|Peitschenkrautumschlingung|Schattenwort: Schmerz')
fixed(5.0,'Anub\'Rekhans Aura|Aspekt von Jeklik|Aura des Blutfürsten|Azrethocs Stampfen|Balnazzar - Transformieren - Betäuben|Bansheekreischen|Berührung von Rabenklaue|Blitzeis|Blutsauger|Brutkraft: Bronze|Brutkraft: Rot|Detonierendes Mana|Donnerschock|Dämon zerschmettern|Einfangen|Einschüchterndes Knurren|Eisblitzschutz|Eisiger Griff|Eiskälte III PROC|Eiskälteklaue|Entweihende Aura|Erdbindung|Erdstampfer|Erfrierung|Erschauerndes Gebrüll|Erschreckendes Gebrüll|Erschütternder Schlag|Faust des Ragnaros|Festes Kneifen|Finkle-Generator beschwören|Frostaura|Gegenangriff|Geist anlocken|Gerechtigkeit des Hochlords|Geysir|Gizlocks Attrappe - Spott|Grässlicher Schrecken|Hand von Thaurissan|Irdene Wächter wecken|Kreischen der Vergangenheit|Macht von Shahram|Mana entziehen|Marduks Fluch|Menge verprügeln|Morastiger Matsch|Muskelriss|Nachwirkung|Reflexionsfeld|Schattenbrand|Schattenpirscher-Stich|Schattenpirscher-Streich|Schleimexplosion|Schwäche aufdecken|Sol L|Stasis-Test|Stille|Sturmblitz|Stygischer Griff|Treant fangen|Tritt|Tödliches Spalten|Uralte Verzweiflung|Verbesserte Kniesehne|Verbessertes Zurechtstutzen|Verletzender Schlag|Wilder Angriff|Zauber-Verwundbarkeit|Zielattrappe Spawneffekt')
fixed(6.0,'Arantir\'s Zorn|Aspekt von Mar\'li|Bedrohlicher Blick|Blutheilung|Blutung|Brutkraft: Blau|Brutkraft: Grün|Buße|Druckwelle|Durchdringendes Heulen|Durchdringendes Kreischen|Einhüllend|Einhüllende Flammen|Eisklaue|Furchterregendes Kreischen|Herausforderndes Gebrüll|Herausforderungsruf|Heuschreckenschwarm|Kampfbefehl|Klagender Toter|Knockout|Kristallblick|Lange Benommenheit|Larvenglibber|Madenglibber|Rache der Knarzklauen|Riposte|Ritualkerzenaura|Schattenblitz|Schildhieb|Schlachtgewand der Macht|Schlag des Ungleichgewichts|Schleimblitz|Schlotternachtsschreck|Schwingen der Verzweiflung|Segen des schwarzen Marsches|Spöttischer Schlag|Sternensplitter|Umschließende Gespinste|Unglaublicher Gestank|Wahnsinn verursachen|Wütender Biss|Zerhäckseln|Zuchtmeister der Dunkeleisenzwerge-Tod')
fixed(1800.0,'Arkane Intelligenz|Auferweckung der Seele|Ermutigung|Fieberhafte Erschöpfung|Fluch der Stämme|Ghulseuche|Großes Arkanelixier|Göttlicher Willen|Heiliges Wort: Seelenstärke|Immunität|Madenschleim|Mal der Wildnis|Mondfestglück|Mondfestglück!|Schleimdurchfall|Schwarze Fäulnis|Schwärende Bisse|Schwärender Ausschlag|Silithidenpocken|Stichschatten')
fixed(45.0,'Arkanschwäche|Eitrige Galle|Feuerschwäche|Flammenpeitsche|Flammenpuffer|Frostschwäche|Giftstachel|Giftwolke|Naturschwäche|Rüstungszertrümmerung|Schattenschwäche|Schlammtoxin|Tödliches Egelgift|Verdrehte Reflexion')
fixed(120.0,'Arlokks Mal|Berauschendes Gift|Berittenen Ritter beschwören|Berührung der Schwäche|Besitz ergreifen|Elende Kälte|Entkräften|Entkräftende Berührung|Erbarmungsloses Gift|Fluch der Machtlosigkeit|Fluch der Schwäche|Fluch der Tollkühnheit|Fluch der Torheit|Fluch der Totenwaldfelle|Fluch des Auges|Fluch von Hakkar|Flüchtige Infektion|Geist von Mondklaue|Giftiger Katalysator|Kranker Brühschleimer|Kreischergeist beschwören|Kristallschwächer|Magie entdecken|Mal der Flammen|Mal der Flammmen|Mal des Jägers|Mentale Kontrolle|Schrumpfen|Schwarzer Schlamm|Stinkfalle|Thules Wut|Toxinspeichel|Verhexung der Schwäche|Voodooverhexung|Welkberührung')
fixed(180.0,'Arthas\' Gabe|Brunnen des Lichts|Dornenfluch|Essenz des Roten|Fieberseuche|Fluch der Besserung|Fluch der Heilung|Fluch der Herzschinder|Gallkröten-Infektion|Infizierter Biss|Moosbedeckte Füße|Moosbedeckte Hände|Ritter beschwören|Tödliches Toxin+|Unerträgliche Schmerzen|Welkendes Gift')
fixed(60.0,'Aufreißungen|Befreite Seele beschwören|Bestrahlt|Flammen anstacheln|Fleisch entzünden|Fluch der Schreckensfelsoger|Fluch der Verdammnis|Fluch des Dunkelmeisters|Fluch des Elementarlords|Gebrechlichkeit|Gedankenkontrolle|Geist von Darrowshire beschwören|Gemütliches Feuer|Heiliges Zerreißen|Herrschaft der Seele|Jäger episch Anti-Cheat DND|Kahlholz-Fluch|Lähmendes Toxin|Mal von Kazzak|Maschine steuern|Rissleuchtfeuer|Ruf des Grabes|Rüstungsschmelze|Schleichender Schimmelpilz|Schreckenskralle|Schwacher Skorpiongifteffekt|Seele einfangen|Säure von Hakkar|Timmys Fluch|Toxinverpestung|Untertauchen|Vampirumarmung|Verbrennen|Vergiftete Harpune|Verhinderungsruf|Verseuchung|Vorarbeitergift|Wankelmut|Ätzender Brühschlammer')
fixed(4.0,'Auge von Immol\'thar|Benommen|Betäubender Stoß|Entzünden|Erdengriff|Erschrecken|Erschütternder Schuss|Fieser Trick|Frostblitzsalve|Gegenzauber - zum Schweigen gebracht|Gemeinsame Bande|Gnomentodesstrahl|Heiliger Schlag|Klauengriff|Klebriger Teer|Kreuzfahrer-Hammer|Käfer explodieren lassen|Rauchbombe|Schreckliches Kreischen|Schrei|Solarplexus|Springflut|Streuschuss|Sturmangriff|Tornado|Verbrühen|Verderbte Ausdauer|Verderbte Beweglichkeit|Verderbte Intelligenz|Verderbte Stärke|Verwandlungsstrahl|Wilde Attacke|Windstoß|Witwenbiss|Zuschlagen')
fixed(12.0,'Augenhacker|Bansheefluch|Diskombobulieren|Eiskalter Atem|Essenz extrahieren|Flammenschock|Fleisch zerreißen|Fluch der Erschöpfung|Gedankenbenebelndes Gift II|Gespinst III|Giftaura|Insektenschwarm|Lebenssauger|Mal der Natur|Mal des Frosts|Massenheilung|Niedriger Prankenhieb|Pyroschlag|Schreddern|Schwaches Gift|Seelenzapfer|Sicht verdunkeln|Staubwolke|Stich des Flügeldrachen|Sturmschlag|Test Zerfetzen|Tiefe Wunde|Trelanes Eiskälteberührung|Tödlicher Stich|Tödliches Gift|Tödliches Gift II|Tödliches Gift III|Tödliches Gift IV|Tödliches Gift V|Tödliches Toxin|Tödliches Toxin II|Tödliches Toxin III|Tödliches Toxin IV|Unheiliger Fluch|Verkrüppelndes Gift|Wehklagen der Banshee|Zerfetzen|Zorn der Winde')
fixed(3.0,'Aura der Furcht|Axtwurf|Berührung des Flammenschockers|Betäubung abfangen|Blackout|Bodenzerkracher|Dezimieren|Dröhnendes Gebrüll|Eierexplosion|Einschüchterung|Ektoplasmadestillierer|Fassexplosion|Faultier|Feuerschwall|Gedankenschinden|Gedankenzersplitterung|Gepflanzt|Gezeiten-Glücksbringer|Gletschergebrüll|Hagelsturm|Knurren|Knöchel durchstechen|Kodostampfen|Rachebetäubung|Rauchwolke|Rhahk\'Zor-Zerschmettern|Schildhieb - zum Schweigen gebracht|Schlachtstandarte|Schlamm|Schleimstrahl|Schreckliches Geheul|Smite-Schmettern|Spott|Sternenfeuerbetäubung|Straucheln|Streitkolbenbetäubung|Teufelstampfen|Todesmantel|Verbesserter erschütternder Schuss|Verwundbar|Vorgeschmack des Wahnsinns|Zauberschutz von Laze')
fixed(900.0,'Ausbrennende Flammen|Brandungskriecher zähmen|Erwachsenen Ebenenschreiter zähmen|Fluch der Rache|Fluch des gefallenen Magram|Fluch von Tuten\'kash|Gepanzerten Skorpid zähmen|Pirschenden Nachtsäbler zähmen|Präriepirscher zähmen|Scheckigen Terroreber zähmen|Schlachtruf|Schneeleoparden zähmen|Strigidkreischer zähmen|Sturzflieger zähmen|Uralte Hysterie|Uralter Schrecken|Waldweberlauerer zähmen|Welkende Hitze')
fixed(600.0,'Besudelte Gedanken|Blutfluch|Brutgebrechen: Blau|Brutgebrechen: Bronze|Brutgebrechen: Grün|Brutgebrechen: Rot|Brutgebrechen: Schwarz|Dickflüssigkeitsfieber|Dornen|Gedanken verseuchen|Gedankenbeben|Ghulfäulnis|Große Unsichtbarkeit entdecken|Inkantation der Manifestation|Isalien beschwören|Jarien and Sothos beschwören|Kadaverwürmer|Kormok beschwören|Lord Valthalak beschwören|Mor Grayhoof beschwören|Rache|Stalvans Fluch|Thelrin beschwören|Tollwut|Verfluchtes Blut|Verschiedene beschwören|Wasseratmung')
fixed(3600.0,'Beweglichkeit VIII|Feuerfestfuror|Feuerfestverstärkung|Feuerschutz|Frostschutz|Gesundheit II|Heiligschutz|Intelligenz IX|Naturschutz|Regeneration IV|Rüstung IV|Schattenschutz|Segen des Kriegshäuptlings|Wassergestank')
fixed(20.0,'Brennendes Adrenalin|Eisklauenbären zähmen|Erz schmelzen|Geflüster des C\'Thun|Gnomen-Gedankenkontrollkappe|Grollflosse|Große Verwandlung|Großen Klippeneber zähmen|Hallendes Gebrüll|Irrbilder von Jin\'do|Ketten von Kel\'Thuzad|Knochenverhüttung|Kopfkracher|Krankheitsstoß|Mobilitätsstörung|Netzwache|Phantomstoß|Rüstung auflösen|Rüstung durchstechen|Schleichende Pest|Schrumpfstrahl|Skorpidstich|Sprengfalle|Super Schrumpfstrahl|Verbesserter Skorpidstich|Verfluchte Klinge|Verkrüppeln|Verschwinden|Wahre Erfüllung|Wilde Verwandlung|Wildtier zähmen|Wille von Hakkar|Windschnitter')
fixed(2.5,'Donnerkracher|Explodieren|Toben|Überraschungs-Angriff')
fixed(90.0,'Dunkle Seuche|Pilzwucher|Sargeras Odem')
fixed(9.0,'Durchbohren|Geist einfangen|Giftangriff|Höllenbestiengeist einfangen|Krallenhieb|Sengende Flammen|Teufelshundgeist einfangen')
fixed(25.0,'Dämonengabel|Strahlenvergiftung|Säuresalve|Verlangsamendes Gift|Wunde')
fixed(40.0,'Egelgift|Feenfeuer|Feenfeuer (Tiergestalt)|Seuche')
fixed(1200.0,'Elixier der Riesen|Magenta-Kappen-Erkrankung|Tetanus|Willensverfall')
fixed(24.0,'Fluch der Pein|Verschlingende Seuche')
fixed(14.0,'Fluch der Seuchenratte|Gedankenbenebelndes Gift III')
fixed(604800.0,'Geheilte Celebrianranke beschwören')
fixed(7200.0,'Geist von Zandalar|Schlachtruf der Drachentöter|Zeitgeber für Kristallkörper')
fixed(1.7,'Hass bis Null')
fixed(240.0,'Käfer mutieren|Seuchenwolke|Thules Fluch|Verpestende Fäulnis')
fixed(1.5,'Kälte')
fixed(230.0,'Lehrling beschwören')
fixed(75.0,'Mal von Blaumeux|Mal von Korth\'azz|Mal von Morgraine|Mal von Zeliek|Parasit|Vergifteter Schuss')
fixed(2700.0,'Mirkfallonfungus')
fixed(21.0,'Schwächefieber|Welken')
fixed(16.0,'Seelenbrand')
fixed(11.0,'TWEEP')
fixed(50.0,'Verwandlung: Kuh|Verwandlung: Schildkröte|Verwandlung: Schwein')
fixed(55.0,'Windsor gibt Pferd frei DND')
DFUI_Libs.debuffs['Kältekegel']={[0]=8.0,}
return
end
if lang=="esES" then
for _,name in ipairs({
  'Víboris',
  'Alfazaque',
  'Murciélago Timbralevín',
  'Sapo bílico',
  'Rata negra',
  'Perro de la pradera marrón',
  'Conejo enjaulado',
  'Oveja enjaulada',
  'Ardilla enjaulada',
  'Sapo enjaulado',
  'Gato',
  'Pollo',
  'Cleo',
  'Rata del Núcleo',
  'Vaca',
  'Vaca polimórfica',
  'Ciervo curado',
  'Gacela curada',
  'Rata del subterráneo',
  'Ciervo',
  'Perro',
  'Effsee',
  'Rata del subterráneo sometida',
  'Colmillos',
  'Cervato',
  'Alfazaque de fuego',
  'Esponjín',
  'Rana pequeña',
  'Gacela',
  'Liebre',
  'Caballo',
  'Sapo gigante',
  'Ciervo infectado',
  'Ardilla infectada',
  'Sapo de la selva',
  'Termómetro de Krakle',
  'Lady',
  'Larva',
  'Cangrejo de lava',
  'Cresa',
  'Culebra de agua',
  'Ratón',
  'Baldomero',
  'Mordiscos',
  'Noarm',
  'Vieja Blanchy',
  'Loro',
  'Cerdo polimórfico',
  'Activador de banda de tesoro pirata',
  'Insecto apestado',
  'Cresa apestada',
  'Rata apestada',
  'Termita de las Tierras de la Peste',
  'Gallina polimórfica',
  'Rata polimórfica',
  'Perro de la pradera',
  'Conejo',
  'Carnero',
  'Rata',
  'Carnero de montar',
  'Cucaracha',
  'Salome',
  'Banco de peces',
  'Escórpido',
  'Oveja polimórfica',
  'Oveja',
  'Fuego fatuo Shen\'dralar',
  'Ciervo enfermo',
  'Gacela enferma',
  'Culebra',
  'Araña',
  'Pinchos',
  'Ardilla',
  'Puerco',
  'Curiana corrupta',
  'Rata corrupta',
  'Sapo',
  'Fallo en transportador',
  'Tortuga polimórfica',
  'Bajapata',
  'Voz de Elune',
  'Waypoint',
  'Fuego fatuo',
}) do t.critters[name]=true end
t.totems={
  ["Tótem de limpieza de enfermedades"] = "spell_nature_diseasecleansingtotem",
  ["Tótem Elemental de Tierra"] = "spell_nature_earthelemental_totem",
  ["Tótem Nexo terrestre"] = "spell_nature_strengthofearthtotem02",
  ["Tótem Elemental de Fuego"] = "spell_fire_elemental_totem",
  ["Tótem Nova de Fuego"] = "spell_fire_sealoffire",
  ["Tótem de resistencia al Fuego"] = "spell_fireresistancetotem_01",
  ["Tótem Lengua de Fuego"] = "spell_nature_guardianward",
  ["Tótem de resistencia a la Escarcha"] = "spell_frostresistancetotem_01",
  ["Tótem Gracia del aire"] = "spell_nature_invisibilitytotem",
  ["Tótem derribador"] = "spell_nature_groundingtotem",
  ["Tótem Corriente de sanación"] = "Inv_spear_04",
  ["Tótem de magma"] = "spell_fire_selfdestruct",
  ["Tótem Fuente de maná"] = "spell_nature_manaregentotem",
  ["Tótem Marea de maná"] = "spell_frost_summonwaterelemental",
  ["Tótem de resistencia a Naturaleza"] = "spell_nature_natureresistancetotem",
  ["Tótem contraveneno"] = "spell_nature_poisoncleansingtotem",
  ["Tótem abrasador"] = "spell_fire_searingtotem",
  ["Tótem avizor"] = "spell_nature_removecurse",
  ["Tótem Garra de piedra"] = "spell_nature_stoneclawtotem",
  ["Tótem Piel de piedra"] = "spell_nature_stoneskintotem",
  ["Tótem Fuerza de la tierra"] = "spell_nature_earthbindtotem",
  ["Tótem de cólera"] = "spell_fire_totemofwrath",
  ["Tótem de tremor"] = "spell_nature_tremortotem",
  ["Tótem Viento Furioso"] = "spell_nature_windfury",
  ["Tótem Muro de viento"] = "spell_nature_earthbind",
  ["Tótem cólera de aire"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "Ruptura",
  ["Kidney Shot"] = "Golpe en los riñones",
  ["Rend"] = "Desgarrar",
  ["Shadow Word: Pain"] = "Palabra de las Sombras: dolor",
  ["Demoralizing Shout"] = "Grito desmoralizador",
  ["Frostbolt"] = "Descarga de Escarcha",
  ["Gouge"] = "Incapacitación",
}
DFUI_Libs.spells={
  ['"Desplumado" mantiene forma de pollo']=cast(1000,'Ability_Racial_BearForm'),
  ['Abrazo de la viuda']=cast(500,'Spell_Arcane_Blink'),
  ['Abrellamas']=cast(2500,'Spell_Fire_Fire'),
  ['Aguijonero de veneno']=cast(2000,'INV_Misc_MonsterTail_03'),
  ['Ahuyentar a no-muerto']=cast(1500,'Spell_Holy_TurnUndead'),
  ['Ajustar actitud']=cast(2000,'INV_Gizmo_01'),
  ['Aliento de Escarcha']=cast(250,'Spell_Frost_FrostNova'),
  ['Aliento de arena']=cast(2000,'Spell_Fire_WindsofWoe'),
  ['Ametralladora']=cast(500,'Ability_Marksmanship'),
  ['Ansia de sangre rápida']=cast(2000,'Spell_Nature_BloodLust'),
  ['Antorcha lanzable']=cast(1000,'Spell_Fire_Flare'),
  ['Aprisionar']=cast(10000,'Spell_Shadow_Teleport'),
  ['Armadura elemental']=cast(1000,'Spell_Frost_Frost'),
  ['Arrullo de encantamiento']=cast(1000,'Spell_Shadow_SoothingKiss'),
  ['Artista del escape']=cast(500,'Ability_Rogue_Trip'),
  ['Aullido de terror']=cast(2000,'Spell_Shadow_DeathScream'),
  ['Autorizar mascota']=cast(500,'Spell_Shadow_DeathPact'),
  ['Babosa enferma']=cast(2000,'Spell_Shadow_CreepingPlague'),
  ['Bandera de Kadrak']=cast(2000,'INV_Banner_03'),
  ['Barrera giratoria']=cast(1500,'INV_Spear_05'),
  ['Barrido']=cast(1500,'Spell_Nature_Thorns'),
  ['Barrido de gusanos']=cast(1000,'INV_Misc_MonsterScales_05'),
  ['Barrido extenso']=cast(4000,'Ability_Whirlwind'),
  ['Barroso oscuro']=cast(5000,'Spell_Shadow_CreepingPlague'),
  ['Bendición de Shahram']=cast(1000,'Spell_Holy_LayOnHands'),
  ['Bestia temible']=cast(1500,'Ability_Druid_Cower'),
  ['Bola de Fuego']=cast(3500,'Spell_Fire_FlameBolt'),
  ['Bola de relámpagos']=cast(1000,'Spell_Lightning_LightningBolt01'),
  ['Bomba de gas']=cast(1000,'INV_Misc_Ammo_Bullet_01'),
  ['Bomba del Sindicato']=cast(3000,'Spell_Shadow_MindBomb'),
  ['Bumerán de Linken']=cast(500,'INV_Weapon_ShortBlade_10'),
  ['Bórrame']=cast(4000,'INV_Scroll_02'),
  ['Cadenas de hielo']=cast(1300,'Spell_Frost_ChainsOfIce'),
  ['Calmar animal']=cast(1500,'Ability_Hunter_BeastSoothe'),
  ['Calor intenso']=cast(1000,'Spell_Shadow_ShadowWordPain'),
  ['Carámbano']=cast(1500,'Spell_Frost_FrostBolt02'),
  ['Cascada de rosas']=cast(500,'INV_Misc_Dust_04'),
  ['Cañon de disparo del Mar Sur']=cast(5000,'Spell_Fire_FireBolt02'),
  ['Cañón de llamas']=cast(1500,'Spell_Fire_FlameBolt'),
  ['Cebo de Miblon']=cast(2000,'INV_Misc_Food_50'),
  ['Cerveza negra de Kreeg']=cast(1000,'INV_Drink_05'),
  ['Choque de olas']=cast(2000,'Spell_Frost_FrostNova'),
  ['Clamor bramante']=cast(1500,'Spell_Fire_Fire'),
  ['Clamor glacial']=cast(1000,'Spell_Frost_FrostNova'),
  ['Cocina de Chefita']=cast(2000,'Spell_Holy_Heal'),
  ['Congelación']=cast(4000,'Spell_Frost_Glacier'),
  ['Consecución veraz']=cast(500,'Spell_Shadow_Charm'),
  ['Consumo de alma']=cast(4000,'Ability_Racial_Cannibalize'),
  ['Contrahechizo de Dios malvado']=cast(300000,'Temp'),
  ['Corrupción']=cast(2000,'Spell_Shadow_AbominationExplosion'),
  ['Cosechar vida']=cast(1000,'Spell_Shadow_Requiem'),
  ['Crear conjunto de lanzacohetes']=cast(2000,'INV_Misc_EngGizmos_03'),
  ['Crear conjunto de tótem Secacorteza']=cast(2000,'Spell_Lightning_LightningBolt01'),
  ['Crear lanzacohetes de Fuegos artificiales']=cast(2000,'INV_Musket_04'),
  ['Crear pergamino']=cast(5000,'INV_Scroll_05'),
  ['Crear sapta']=cast(3000,'INV_Misc_Food_09'),
  ['Crear trituradora']=cast(1000,'INV_Misc_Gear_01'),
  ['Crear visualización de objeto (DND)']=cast(5000,'Spell_Shadow_SoulGem'),
  ['Crema muy aframbuesada']=cast(1000,'INV_ValentinesChocolate02'),
  ['Crinesnavaja']=cast(1000,'Spell_Nature_Thorns'),
  ['Curación en cadena']=cast(2500,'Spell_Nature_HealingWaveGreater'),
  ['Curación en masa']=cast(1000,'Spell_Holy_GreaterHeal'),
  ['Curación inferior']=cast(2500,'Spell_Holy_LesserHeal'),
  ['Curar']=cast(3000,'Spell_Holy_Heal02'),
  ['Curar a Tharnariun 1']=cast(750,'Spell_Nature_RemoveDisease'),
  ['Curar enfermedad']=cast(2500,'Spell_Holy_NullifyDisease'),
  ['Cólera sagrada']=cast(2000,'Spell_Holy_Excorcism'),
  ['Debilidad Arcana']=cast(5000,'INV_Misc_QirajiCrystal_01'),
  ['Debilidad a la Escarcha']=cast(5000,'INV_Misc_QirajiCrystal_04'),
  ['Debilidad a las Sombras']=cast(5000,'INV_Misc_QirajiCrystal_05'),
  ['Debilidad de Fuego']=cast(5000,'INV_Misc_QirajiCrystal_02'),
  ['Debilidad natural']=cast(5000,'INV_Misc_QirajiCrystal_03'),
  ['Deflagración Arcana']=cast(1500,'Spell_Nature_WispSplode'),
  ['Delicia mantecada']=cast(1000,'INV_ValentinesChocolate01'),
  ['Denaje de alma']=cast(2000,'Spell_Shadow_LifeDrain02'),
  ['Desactivar trampa']=cast(2000,'Spell_Shadow_GrimWard'),
  ['Desbloqueo de Ashcrombe']=cast(4000,'Spell_Nature_MoonKey'),
  ['Desbloqueo de Khadgar']=cast(10000,'INV_Misc_Key_14'),
  ['Descarga Arcana']=cast(1000,'Spell_Arcane_StarFire'),
  ['Descarga Arcana cargada']=cast(7000,'Spell_Arcane_StarFire'),
  ['Descarga de Escarcha']=cast(3000,'Spell_Frost_FrostBolt02'),
  ['Descarga de Fuego']=cast(2000,'Spell_Fire_FireBolt'),
  ['Descarga de radiación']=cast(3000,'Spell_Shadow_CorpseExplode'),
  ['Descarga débil de hielo']=cast(2200,'Spell_Frost_FrostBolt02'),
  ['Descarga tormentosa']=cast(1000,'INV_Hammer_01'),
  ['Desencantar']=cast(3000,'Spell_Holy_RemoveCurse'),
  ['Deseo oscuro']=cast(1000,'INV_ValentinesChocolate04'),
  ['Desollando']=cast(2000,'INV_Misc_Pelt_Wolf_01'),
  ['Despertar al Guarda de la cámara acorazada']=cast(5000,'Spell_Nature_Earthquake'),
  ['Destello de las Sombras']=cast(500,'Spell_Shadow_DetectLesserInvisibility'),
  ['Detonación remota']=cast(1000,'INV_Misc_StoneTablet_04'),
  ['Disipar']=cast(1000,'Spell_Holy_DispelMagic'),
  ['Disipar superior']=cast(4000,'Spell_Arcane_StarFire'),
  ['Disipar veneno']=cast(2000,'Spell_Holy_Purify'),
  ['Disparo de puntería']=cast(3000,'INV_Spear_07'),
  ['Dominación']=cast(1000,'Spell_Shadow_ShadowWordDominate'),
  ['Dominar mente']=cast(2000,'Spell_Shadow_ShadowWordDominate'),
  ['Drenar exclavo']=cast(1000,'Spell_Shadow_ChillTouch'),
  ['Efecto de polvo de reno']=cast(8000,'Temp'),
  ['Elementales de Sarilus']=cast(3000,'Spell_Shadow_RaiseDead'),
  ['Embate']=cast(1500,'Ability_Warrior_DecisiveStrike'),
  ['Emblema de sanción']=cast(1000,'INV_Shield_19'),
  ['Empapador afinado']=cast(2000,'Spell_Holy_SearingLight'),
  ['Encadenar no-muerto']=cast(1500,'Spell_Nature_Slow'),
  ['Encantar Anales de Villa Darrow']=cast(3500,'Temp'),
  ['Encoger']=cast(3000,'Spell_Shadow_AntiShadow'),
  ['Enervar']=cast(1500,'Ability_Creature_Poison_03'),
  ['Enjambre de langostas']=cast(3000,'Spell_Nature_InsectSwarm'),
  ['Enredaderas']=cast(1500,'Spell_Nature_StrangleVines'),
  ['Ensanchar']=cast(2000,'Spell_Nature_Strength'),
  ['Envenenar herida']=cast(3000,'INV_Misc_Herb_16'),
  ['Esbirro de Morganth']=cast(2500,'Spell_Totem_WardOfDraining'),
  ['Esbirros de Malathrom']=cast(1000,'Spell_Shadow_CorpseExplode'),
  ['Escarabajos de la cripta']=cast(1500,'Spell_Shadow_CarrionSwarm'),
  ['Esclavizar demonio']=cast(3000,'Spell_Shadow_EnslaveDemon'),
  ['Espíritu ancestral']=cast(10000,'Spell_Nature_Regenerate'),
  ['Espíritu manifiesto']=cast(5000,'Spell_Totem_WardOfDraining'),
  ['Excavar']=cast(1000,'Ability_Vanish'),
  ['Explosión de magma']=cast(1000,'Spell_Fire_FlameShock'),
  ['Explosión de relámpagos']=cast(3200,'Spell_Nature_Lightning'),
  ['Fango negro']=cast(3000,'Spell_Shadow_CallofBone'),
  ['Festín de alas']=cast(1000,'INV_Misc_MonsterScales_14'),
  ['Fiebre de grupo']=cast(1000,'Spell_Shadow_DarkSummoning'),
  ['Flecha negra']=cast(2000,'Ability_TheBlackArrow'),
  ['Forjar Puño de Verigan']=cast(600,'Spell_Holy_RighteousFury'),
  ['Forma de buho']=cast(5000,'Spell_Nature_RavenForm'),
  ['Forma de fúrbolg']=cast(2000,'INV_Misc_MonsterClaw_04'),
  ['Forma del Acechalunas (sin invis)']=cast(1000,'Ability_Hibernation'),
  ['Fragmentos óseos']=cast(500,'Spell_Shadow_ScourgeBuild'),
  ['Fuego Sagrado']=cast(3500,'Spell_Holy_SearingLight'),
  ['Fuego de cañón']=cast(1000,'Spell_Fire_FireBolt02'),
  ['Fuego estelar']=cast(3500,'Spell_Arcane_StarFire'),
  ['Fuego feérico']=cast(2000,'Spell_Nature_FaerieFire'),
  ['Fuerza Peloescarcha']=cast(1000,'Spell_Nature_UndyingStrength'),
  ['Fuerza de Arko\'narin']=cast(4000,'Spell_Nature_AstralRecal'),
  ['Fuerza de los tiempos']=cast(2000,'Spell_Shadow_Requiem'),
  ['Fundir mineral']=cast(1500,'Spell_Fire_SelfDestruct'),
  ['Furia elemental']=cast(1000,'Spell_Fire_FireArmor'),
  ['Ganzúa']=cast(5000,'Spell_Nature_MoonKey'),
  ['Gapo envenenado']=cast(2000,'Spell_Nature_CorrosiveBreath'),
  ['Gran curación']=cast(4000,'Spell_Holy_Heal'),
  ['Guardianes de Ilkrud']=cast(5000,'Spell_Shadow_SummonVoidWalker'),
  ['Guardián abisario']=cast(3000,'Spell_Shadow_SummonVoidWalker'),
  ['Géiser monumental']=cast(1500,'Spell_Frost_SummonWaterElemental'),
  ['Habilidad de los Renegados']=cast(2500,'Spell_Shadow_AntiShadow'),
  ['Haz ocular']=cast(2000,'Spell_Nature_CallStorm'),
  ['Hechizo de prueba del editor']=cast(250,'Temp'),
  ['Hongos Mirkfallon']=cast(3000,'Spell_Holy_HarmUndeadAura'),
  ['Identificar linaje']=cast(10000,'Spell_Lightning_LightningBolt01'),
  ['Inutilizar']=cast(3000,'Spell_Shadow_Cripple'),
  ['Invisibilidad inferior']=cast(3000,'Spell_Magic_LesserInvisibilty'),
  ['Invitación Lunar']=cast(5000,'Spell_Arcane_TeleportMoonglade'),
  ['Invocación PNJ muñeco']=cast(20000,'Spell_Shadow_UnsummonBuilding'),
  ['Invocar a Ar\'lia']=cast(2500,'Spell_Nature_GroundingTotem'),
  ['Invocar a Cicloniano']=cast(10000,'Spell_Nature_EarthBind'),
  ['Invocar a Echeyakee']=cast(500,'Spell_Shadow_LifeDrain'),
  ['Invocar a Ragnaros']=cast(10000,'Spell_Fire_LavaSpawn'),
  ['Invocar a abisario']=cast(10000,'Spell_Shadow_SummonVoidWalker'),
  ['Invocar a alarmobot']=cast(250,'INV_Gizmo_08'),
  ['Invocar a aliados Antárbol']=cast(1500,'Spell_Nature_ForceOfNature'),
  ['Invocar a aparición de Bael\'Gar']=cast(4000,'Spell_Fire_LavaSpawn'),
  ['Invocar a cargador']=cast(3000,'Ability_Mount_Charger'),
  ['Invocar a corcel de la muerte']=cast(3000,'Ability_Mount_Dreadsteed'),
  ['Invocar a devastador Magram']=cast(4000,'Spell_Shadow_RaiseDead'),
  ['Invocar a diablillo']=cast(10000,'Spell_Shadow_SummonImp'),
  ['Invocar a elemental de agua']=cast(2000,'Spell_Shadow_SealOfKings'),
  ['Invocar a esbirro de Tervosh']=cast(4000,'Spell_Frost_Wisp'),
  ['Invocar a escarabajo carroñero']=cast(2000,'Spell_Shadow_CarrionSwarm'),
  ['Invocar a espectro del sindicato']=cast(1000,'Spell_Shadow_Twilight'),
  ['Invocar a espíritu del pantano']=cast(1500,'Spell_Nature_AbolishMagic'),
  ['Invocar a esqueleto delicado']=cast(10000,'Spell_Shadow_RaiseDead'),
  ['Invocar a gatito común']=cast(2000,'INV_Box_PetCarrier_01'),
  ['Invocar a grifo de montar']=cast(3000,'Ability_BullRush'),
  ['Invocar a gárgolas Ventorroca']=cast(10000,'Spell_Shadow_UnsummonBuilding'),
  ['Invocar a gólem por control remoto']=cast(3000,'Ability_Repair'),
  ['Invocar a infracaminante']=cast(4000,'Spell_Shadow_GatherShadows'),
  ['Invocar a maderor']=cast(3000,'Spell_Nature_ProtectionformNature'),
  ['Invocar a manáfago']=cast(10000,'Spell_Shadow_SummonFelHunter'),
  ['Invocar a manáfago Secacorteza']=cast(3000,'Spell_Shadow_SummonFelHunter'),
  ['Invocar a suenanariz']=cast(2000,'Spell_Nature_ProtectionformNature'),
  ['Invocar a súcubo']=cast(10000,'Spell_Shadow_SummonSuccubus'),
  ['Invocar a taumaturgo']=cast(5000,'Spell_Shadow_RaiseDead'),
  ['Invocar a víbora']=cast(1500,'Spell_Nature_ResistMagic'),
  ['Invocar bomba goblin']=cast(250,'Ability_Repair'),
  ['Invocar efecto']=cast(5000,'Spell_Shadow_AnimateDead'),
  ['Invocar minipestes de pétalo de sangre']=cast(2000,'Spell_Shadow_DarkSummoning'),
  ['Invocar tanque de batalla amarillo Qiraji']=cast(3000,'INV_Misc_QirajiCrystal_01'),
  ['Invocar tanque de batalla azul Quiraji']=cast(3000,'INV_Misc_QirajiCrystal_04'),
  ['Invocar tanque de batalla negro Quiraji']=cast(3000,'INV_Misc_QirajiCrystal_05'),
  ['Invocar tanque de batalla rojo Qiraji']=cast(3000,'INV_Misc_QirajiCrystal_02'),
  ['Invocar tanque de batalla ver de Qiraji']=cast(3000,'INV_Misc_QirajiCrystal_03'),
  ['Invocar vara mágica']=cast(2000,'INV_Staff_26'),
  ['Ira aullante']=cast(5000,'Ability_BullRush'),
  ['Juego de parches mecánicos']=cast(2000,'INV_Gizmo_03'),
  ['Kev']=cast(3000,'Spell_Fire_FireBolt'),
  ['Kodo de montar']=cast(3000,'INV_Misc_Head_Tauren_02'),
  ['La curación de Tharnariun']=cast(500,'Spell_Nature_MagicImmunity'),
  ['Lanzamiento de antorcha']=cast(3000,'Spell_Fire_Fireball02'),
  ['Lanzamiento fallado de descarga de las Sombras']=cast(2000,'Spell_Shadow_ShadowBolt'),
  ['Lanzar hacha']=cast(1000,'INV_Axe_08'),
  ['Lapso de tiempo']=cast(2000,'Spell_Arcane_PortalOrgrimmar'),
  ['Lecho mortal']=cast(2000,'Spell_Shadow_Twilight'),
  ['Lentes de pesca acuadinámicas']=cast(5000,'INV_Misc_Spyglass_01'),
  ['Levantar escarabajo muerto']=cast(1000,'Spell_Shadow_Contagion'),
  ['Liberar moco corrupto']=cast(5000,'INV_Potion_19'),
  ['Llama justa prendida']=cast(4000,'Spell_Holy_InnerFire'),
  ['Llamada de Thund']=cast(1500,'Spell_Frost_Wisp'),
  ['Llamada del vacío']=cast(3000,'Spell_Shadow_DeathCoil'),
  ['Llamas del Caos']=cast(1000,'Spell_Fire_WindsofWoe'),
  ['Lluvia de Fuego']=cast(3000,'Spell_Shadow_RainOfFire'),
  ['Lodo fangoso']=cast(1000,'Spell_Nature_StrangleVines'),
  ['Luz Sagrada']=cast(2500,'Spell_Holy_HolyBolt'),
  ['Maldición de Hakkar']=cast(2500,'Spell_Shadow_GatherShadows'),
  ['Maldición de los Muertobosque']=cast(2000,'Spell_Shadow_GatherShadows'),
  ['Maldición de los Pirotigma']=cast(2000,'Ability_Creature_Cursed_03'),
  ['Maldición de sangre']=cast(2000,'Spell_Shadow_RitualOfSacrifice'),
  ['Maldición del Magram caído']=cast(2000,'Spell_Shadow_UnholyFrenzy'),
  ['Maleficio']=cast(2000,'Spell_Nature_Polymorph'),
  ['Manos moradas']=cast(4000,'Spell_Shadow_SiphonMana'),
  ['Maná de anulación']=cast(2000,'Spell_Shadow_DarkRitual'),
  ['Marchitar']=cast(1500,'Spell_Nature_NullifyDisease'),
  ['Martillo de cólera']=cast(1000,'Ability_ThunderClap'),
  ['Mejunje inestable']=cast(3000,'Spell_Fire_Incinerate'),
  ['Mellar']=cast(2500,'Ability_Warrior_Cleave'),
  ['Mente de la Peste']=cast(4000,'Spell_Shadow_CallofBone'),
  ['Metal de arrabio']=cast(2000,'Spell_Fire_Fireball'),
  ['Miedo']=cast(1500,'Spell_Shadow_Possession'),
  ['Miedo (NYI)']=cast(3000,'Spell_Shadow_Possession'),
  ['Mil hojas']=cast(250,'INV-Sword_53'),
  ['Minería']=cast(3200,'Trade_Mining'),
  ['Minipistola']=cast(100,'INV_Musket_04'),
  ['Mirada de cristal']=cast(2000,'Ability_GolemThunderClap'),
  ['Misión: invocación visual de héroe trol']=cast(30000,'Temp'),
  ['Misión: invocar antárbol']=cast(3000,'Spell_Nature_NatureTouchGrow'),
  ['Mocos fusionados']=cast(500,'INV_Potion_12'),
  ['Montura cromática']=cast(3000,'INV_Misc_Head_Dragon_Black'),
  ['Mordisco del alma']=cast(2000,'Spell_Shadow_SiphonMana'),
  ['Muerte y descomposición']=cast(2000,'Spell_Shadow_DeathAndDecay'),
  ['Muérdago']=cast(1000,'INV_Misc_Branch_01'),
  ['Muñeco de nieve']=cast(1500,'INV_Ammo_Snowball'),
  ['Mástil de celebración']=cast(10000,'Spell_Shadow_Twilight'),
  ['Nova de las Sombras II']=cast(3000,'Spell_Shadow_ShadeTrueSight'),
  ['Nube de polvo']=cast(1500,'Ability_Hibernation'),
  ['Nube de relámpagos']=cast(3000,'Spell_Nature_CallStorm'),
  ['Nube de veneno']=cast(1000,'Spell_Nature_Regenerate'),
  ['Obsequio de Arugal']=cast(2500,'Spell_Shadow_ChillTouch'),
  ['Obsequios de los Xavian']=cast(5000,'Spell_Holy_FlashHeal'),
  ['Ojo de Ryson en el cielo']=cast(1000,'Ability_Hunter_EagleEye'),
  ['Ojo malvado']=cast(1500,'Spell_Shadow_Charm'),
  ['Ojos de la bestia']=cast(2000,'Ability_EyeOfTheOwl'),
  ['Ola de choque']=cast(2000,'Ability_Whirlwind'),
  ['Ola de curación']=cast(3000,'Spell_Nature_MagicImmunity'),
  ['Ola de curación de Antu\'sul']=cast(1000,'Spell_Holy_Heal02'),
  ['Ola inferior de curación']=cast(1500,'Spell_Nature_HealingWaveLesser'),
  ['Orden de sonar la nariz']=cast(1500,'Spell_Shadow_LifeDrain'),
  ['Oveja explosiva']=cast(2000,'Ability_Repair'),
  ['Panecillo a fuego lento']=cast(1000,'INV_Misc_Food_11'),
  ['Parras enredadoras']=cast(1000,'Spell_Nature_Earthquake'),
  ['Pastel de bayas']=cast(1000,'INV_Misc_Food_10'),
  ['Peste de fiebre']=cast(4500,'Spell_Nature_NullifyDisease'),
  ['Petrificado: Canalizar lanzamiento visual']=cast(3000,'Spell_Nature_Cyclone'),
  ['Pisotón de guerra']=cast(500,'Ability_WarStomp'),
  ['Plantar habas mágicas']=cast(2000,'INV_Misc_Food_Wheat_02'),
  ['Poder de Ragnaros']=cast(500,'Spell_Fire_SelfDestruct'),
  ['Poder de Shahram']=cast(1000,'Spell_Nature_WispSplode'),
  ['Polimorfia']=cast(1500,'Spell_Nature_Polymorph'),
  ['Polimorfia: tortuga']=cast(1500,'Ability_Hunter_Pet_Turtle'),
  ['Polimorfia: vaca']=cast(1500,'Spell_Nature_Polymorph_Cow'),
  ['Portal Escudo del Estigma']=cast(1500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Portal de demonios']=cast(500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Portal de las Sombras']=cast(1000,'Spell_Shadow_SealOfKings'),
  ['Portal: Cima del Trueno']=cast(10000,'Spell_Arcane_PortalThunderBluff'),
  ['Portal: Orgrimmar']=cast(10000,'Spell_Arcane_PortalOrgrimmar'),
  ['Portal: Ventormenta']=cast(10000,'Spell_Arcane_PortalStormWind'),
  ['Pozo de Luz']=cast(1500,'Spell_Holy_SummonLightwell'),
  ['Presencia de muerte']=cast(1000,'Spell_Shadow_ShadeTrueSight'),
  ['Psicometría']=cast(5000,'Spell_Holy_Restoration'),
  ['Puerto de las Sombras']=cast(250,'Spell_Shadow_AntiShadow'),
  ['Puntos de honor +2388']=cast(1000,'INV_BannerPVP_02'),
  ['Purificar y dejar comida']=cast(5000,'INV_Misc_Bowl_01'),
  ['Putrefacción mental']=cast(2000,'Spell_Shadow_MindRot'),
  ['Puñetazo de fuerza']=cast(1000,'INV_Gauntlets_31'),
  ['Puño de Shahram']=cast(1000,'Ability_Whirlwind'),
  ['Quemadura de Escarcha']=cast(2000,'Spell_Frost_ChillingBlast'),
  ['Ragnaros se yergue']=cast(2900,'Spell_Fire_LavaSpawn'),
  ['Recolectar enjambre']=cast(3000,'Spell_Holy_Dizzy'),
  ['Recolectar hierbas']=cast(5000,'Spell_Nature_NatureTouchGrow'),
  ['Recrecimiento']=cast(2000,'Spell_Nature_ResistNature'),
  ['Recuperación oscura']=cast(2000,'Ability_Hunter_MendPet'),
  ['Regeneración salvaje']=cast(3000,'Spell_Nature_Rejuvenation'),
  ['Renacer']=cast(2000,'Spell_Nature_Reincarnation'),
  ['Repartiendo mamporros']=cast(1000,'INV_Ammo_Arrow_02'),
  ['Respiración']=cast(5000,'Spell_Fire_Fire'),
  ['Respiración de Sargeras']=cast(2000,'Spell_Shadow_Metamorphosis'),
  ['Resurrección Escarlata']=cast(2000,'Spell_Holy_Resurrection'),
  ['Resurrección con piedra de alma']=cast(3000,'Spell_Shadow_SoulGem'),
  ['Resurrección de Yelestrón']=cast(3000,'Spell_Totem_WardOfDraining'),
  ['Retirar mascota']=cast(5000,'Spell_Nature_SpiritWolf'),
  ['Revivir mascota']=cast(10000,'Ability_Hunter_BeastSoothe'),
  ['Revivir rata de excavación']=cast(3000,'Spell_Holy_Resurrection'),
  ['Rey del Gordok']=cast(1000,'INV_Crown_02'),
  ['Rezo a Elune']=cast(1000,'Spell_Holy_Resurrection'),
  ['Rezo de curación']=cast(3000,'Spell_Holy_PrayerOfHealing02'),
  ['Ritual de condena']=cast(10000,'Spell_Shadow_AntiMagicShell'),
  ['Ritual de invocación']=cast(5000,'Spell_Shadow_Twilight'),
  ['Roca']=cast(2000,'Ability_Throw'),
  ['Rocío ácido']=cast(2000,'Spell_Nature_Acid_01'),
  ['Ron Rumsey blanco']=cast(1000,'INV_Drink_08'),
  ['Ráfaga abrasadora']=cast(1500,'Spell_Fire_FireBolt'),
  ['Sable de Hielo de la Cuna del Invierno']=cast(3000,'Ability_Mount_PinkTiger'),
  ['Sacrificio']=cast(1000,'Spell_Holy_DivineIntervention'),
  ['Sacudida virósica']=cast(1500,'Spell_Nature_EarthBind'),
  ['Sacudón de llamas']=cast(2200,'Spell_Fire_Fireball'),
  ['Salchicha del solsticio de verano']=cast(1000,'INV_Misc_Food_53'),
  ['Sales aromáticas potentes']=cast(2000,'INV_Misc_Ammo_Gunpowder_01'),
  ['Saliva tóxica']=cast(500,'Spell_Nature_CorrosiveBreath'),
  ['Salpicadura ácida']=cast(1000,'INV_Drink_06'),
  ['Sanación oscura']=cast(3500,'Spell_Shadow_ChillTouch'),
  ['Sauce envolvente']=cast(1000,'Spell_Nature_CorrosiveBreath'),
  ['Seducción']=cast(1500,'Spell_Shadow_MindSteal'),
  ['Smorc tostado']=cast(1000,'INV_SummerFest_Smorc'),
  ['Solidificación gélida']=cast(2500,'Spell_Frost_Glacier'),
  ['Solta niebla tóxica']=cast(3000,'INV_Cask_01'),
  ['Somnolencia del druida']=cast(2500,'Spell_Nature_Sleep'),
  ['Somnolencia profunda']=cast(1000,'Spell_Shadow_Cripple'),
  ['Sorpresa dulce']=cast(1000,'INV_ValentinesChocolate03'),
  ['Teletransporte a Darnassus']=cast(10000,'Spell_Arcane_TeleportDarnassus'),
  ['Teletransporte a la Torre de Azshara']=cast(1000,'Spell_Nature_AstralRecalGroup'),
  ['Teletransporte a: Cima del Trueno']=cast(10000,'Spell_Arcane_TeleportThunderBluff'),
  ['Teletransporte a: Claro de la Luna']=cast(10000,'Spell_Arcane_TeleportMoonglade'),
  ['Teletransporte a: Entrañas']=cast(10000,'Spell_Arcane_TeleportUnderCity'),
  ['Teletransporte a: Forjaz']=cast(10000,'Spell_Arcane_TeleportIronForge'),
  ['Teletransporte a: Orgrimmar']=cast(10000,'Spell_Arcane_TeleportOrgrimmar'),
  ['Teletransporte a: Ventormenta']=cast(10000,'Spell_Arcane_TeleportStormWind'),
  ['Teletransporte desde la torre de Azshara']=cast(1000,'Spell_Nature_EarthBind'),
  ['Temblor mental']=cast(2000,'Spell_Nature_Earthquake'),
  ['Tiempo agotado']=cast(7000,'INV_Gizmo_02'),
  ['Toque curativo']=cast(3500,'Spell_Nature_HealingTouch'),
  ['Toque de corvozarpa']=cast(1500,'Spell_Shadow_Requiem'),
  ['Tortuga de montar']=cast(3000,'Ability_Hunter_Pet_Turtle'),
  ['Toxina fangosa']=cast(2000,'Spell_Nature_Regenerate'),
  ['Toxina instantánea']=cast(3000,'INV_Potion_19'),
  ['Toxina letal']=cast(3000,'Spell_Nature_CorrosiveBreath'),
  ['Tumba de hielo']=cast(1500,'Spell_Frost_Glacier'),
  ['Tótem de relámpagos']=cast(500,'Spell_Nature_Lightning'),
  ['Tótem pillaterra']=cast(500,'Spell_Nature_NatureTouchDecay'),
  ['Velo de Sombras']=cast(1500,'Spell_Shadow_GatherShadows'),
  ['Veneno de trepador']=cast(2000,'Spell_Nature_NullifyPoison'),
  ['Veneno paralizante']=cast(3000,'Ability_PoisonSting'),
  ['Viaje astral']=cast(10000,'Spell_Nature_AstralRecal'),
  ['Vientos ardientes']=cast(1000,'Spell_Nature_Cyclone'),
  ['Viruela silítida']=cast(2000,'Spell_Nature_NullifyDisease'),
  ['Visión a distancia']=cast(1000,'Ability_TownWatch'),
  ['Visión lejana']=cast(2000,'Spell_Nature_FarSight'),
  ['Visualización de curar (DND)']=cast(3500,'Spell_Holy_Heal'),
  ['Voluntad de Shahram']=cast(1000,'Spell_Holy_MindVision'),
  ['Vínculos compartidos']=cast(1500,'Spell_Shadow_UnsummonBuilding'),
  ['piel de piedra']=cast(6000,'Spell_Nature_EnchantArmor'),
  ['¡Cura de la lepra!']=cast(2000,'Spell_Holy_FlashHeal'),
  ['¡Narain!']=cast(3000,'INV_Misc_Head_Gnome_01'),
  ['Ácido corrosivo']=cast(1500,'Spell_Nature_Acid_01'),
  ['Ácido de Hakkar']=cast(1000,'Spell_Nature_Acid_01'),
}
batch(5000,'Temp','Abriendo|Abriendo - Sin texto|Abriendo arca|Abriendo arca de escarabajo|Abriendo arca de reliquias|Abriendo arca oscura|Abriendo barrera de termitas|Abriendo buzón de Stratholme|Abriendo caja|Abriendo caja de seguridad|Abriendo caja fuerte|Abriendo caja fuerte secreta|Abriendo caja fuerte segura|Abriendo cofre de Benedict|Abriendo cofre del botín|Abriendo gran arca de escarabajo|Abriendo puerta de taberna|Activar defensas|Autoresurrección|Bastón principal de Uldaman|Buscar fragmento de reliquia|Capturando termitas|Carga de gran marforio|Carga pequeña de seforio|Carga potente de seforio|Colocando la antorcha de Guse|Colocando la antorcha de Ichman|Colocando la antorcha de Jeztor|Colocando la antorcha de Mulverick|Colocando la antorcha de Ryson|Colocando la antorcha de Slidore|Colocando la antorcha de Vipore|Combinar antorcha|Conjurar Corcel Nefasto Furis MUÑECO DND|Cristal de resonita encantado|Dejando colgante|Despertar al Rompealmas|Desplazar fisura temporal|Efecto de ritual de invocación|Eliminar bomba fétida|Enfocando|Gema de la serpiente|Hender pilar|Incineración|Inculcar espíritu de Lord Valthalak DND|Invocar a Dagun|Invocar a corcel de la muerte de Xorothian|Invocar a demonio del orbe|Liberar pie de Maury|Llave de jaula de pantera|Llave esqueleto de plata|Llave esqueleto de veraplata|Llave esquelética arcanita|Llave esquelética dorada|Llenar ampolla|Machaque colosal|Mano de Iruxos|Palabra de deshielo|Plantar la cabeza de Gor\'tesh|Plantar semillas|Pluma de raptor|Polvo de incenciaria|Portal a Villadorada|Púa de demonio|Recolectar huevo silítido|Robar (PT)|Runa de apertura|Semilla de Gaia encantada|Sofocar|Trance zahorí|[PH] Activador contrafuerte')
batch(3000,'Temp','Aceite bendito de zahorí|Aceite brillante de zahorí|Aceite de Escarcha|Aceite de las Sombras|Aceite de maná resplandeciente|Aceite de zahorí|Aceite inferior de maná|Aceite inferior de zahorí|Aceite menor de maná|Aceite menor de zahorí|Afilar arma: crítica|Antorcha de invocación demoníaca|Arma consagrada|Bebida inteligente de Mebok|Capturar Grark|Colocando explosivos de Smokey|Conexión con cámara gnómica|Conexión con cámara goblin|Crear fisura|Dejar augurador|Efecto de Segra Espinoscura|Equilibrio de la Naturaleza|Establecer campana ritual (DND)|Establecer nodo ritual|Establecer vela ritual (DND)|Explosión de cohetes|Filo cortante|Filo cortante II|Filo cortante III|Filo cortante IV|Filo cortante V|Gema abisal|Invocar a Garraluna|Invocar a mentorrompe|Kroshius inflamado|Llamar a Glifos de la Guarda|Llamas de sanción|Mejorar arma roma|Mejorar arma roma II|Mejorar arma roma III|Mejorar arma roma IV|Mejorar arma roma V|Misión hechizo de Sergra Espinoscura|Mortero gigante|Parar tiempo|Parar tiempo visual DND|Perturbación|Recitar las palabras de Celebras|Reconstrucción|Rellenando|Rotar activador|Test de hoja afilada|Usar burbuja|Vista de mago')
batch(2500,'Spell_Holy_HolySmite','Acometida|Acometida Sagrada')
batch(5000,'INV_Misc_Orb_03','Adorno brillante|Adornos brillantes|Atraepeces acuadinámico|Gusano comecarne')
batch(2000,'Spell_Holy_HarmUndeadAura','Agilidad deteriorada|Descomponer el alma|Fuerza deteriorada|Infección volátil')
batch(1700,'Spell_Fire_Fire','Aliento de llamarada|Pulverizallamas')
batch(2000,'Spell_Nature_Lightning','Aliento de relámpagos|Chispa|Descarga de lagartija')
batch(1000,'Spell_Frost_Wisp','Aliento escalofriante|Burbuja de agua')
batch(2000,'Spell_Nature_AbolishMagic','Amplificar daño|Antorcha de la falla|Cólera')
batch(1000,'Spell_Fire_Fireball','Amplificar llamas|Latigazo de llamas|Marca de las llamas')
batch(2000,'Temp','Aparición de Desafío para Urok|Barrera de luz|Cañón de Fuego|Colocando trampa para osos|Colocar boya Arcana|Comprobando temperatura|Conjuro de aparición de Arugal|Corazón de Hakkar:|Crear arca de contención llena|Desvanecimiento de esbirros de Urok|Detonar|Draco-encarcenadora 900|El despertar de Merithra|Enterrar restos de Samuel|EspecialCriatura|Explosiones de moco|Extinguir|Golpear|Homenaje a Uther|Invis colocando trampa para osos|Invocar a Aquementas|Invocar a cría de la Torre|Invocar a espíritu estridador|Invocar a faz de Gunther|Invocar a los espíritus ancestrales|Invocar cría de Onyxia|J\'eevee invoca un objeto|Lanza de Nimboya|Levantar sello|Liberar a J\'eevee|Liberar a los canes|Liberar al Imp|Liberar al yeti de Umi|Lluvia de arrabio|Muerte de Taelean|Nacimiento|Nuevo misil mágico (Test)|Ojo de Yesmur (PT)|Pesadilla venenosa|Portal dimensional|Rimblat cultiva una flor DND|Rutagrana corrupto|Teletransporte Abadía de Villanorte|Teletransporte Altar de las Olas|Teletransporte Bosque del Ocaso|Teletransporte Elwynn|Teletransporte Villa Oscura|Teletransporte Villadorada|Teletransporte Yunquemar|Teletransporte a antárbol|Teletransporte a los Páramos de Poniente|Teletransporte cementerio|Teletransporte cuarteles|Teletransporte faro|Teletransporte monasterio|Teletransportel Arroyo de la Luna|Tributo a Grom|Tripulación borracha del foso|Vaciar jarra festiva|Venganza de Arygos|Visión lejana (PT)|Volar muñeco|[PH] Teletransporte a Auberdine|[PH] Teletransporte a Bahía del Botín|[PH] Teletransporte a Balthule|[PH] Teletransporte a Entrañas|[PH] Teletransporte a Frondavil|[PH] Teletransporte a Grom\'Gol|[PH] Teletransporte a Orgrimmar|[PH] Teletransporte a Puerto de Menethil|[PH] Teletransporte a Theramore|[PH] Teletransporte a Trinquete')
batch(1000,'Spell_Shadow_Metamorphosis','Ardilla mecánica|Mina terrestre Hierro Negro|Mina terrestre goblin')
batch(1000,'Temp','Aspecto de Neptulón|Ataque de Nefarius 001|Aumentar reputación|Cambio de forma de Ruul Garrescarcha (DND)|Cerrando|Choque|Crear paquete de reliquia|Dejar espada sin templar|Desvío de hechizos (NYI)|Enjambre de Nozdormu +1000|Enseñar el Rugir del apocalipsis|Extinguir llama eterna|Flecha de cupido|Forma felina vipore DND|Interrumpir huevo grajero|Invocar a Thelrin DND|Kalaran conjura una antorcha|Lanzar flecha de cupido|Limo bombardero|Llamar Anatema|Llamar Bendición|Luz de altar Atal\'ai visual (DND)|Misión: crear teletransporte|Perdón|Poción de amor de Nagmara|Puntos de honor +138|Puntos de honor +228|Puntos de honor +378|Puntos de honor +398|Puntos de honor +50|Puntos de honor +82|Quintaesencia acuática - Buscar runa del Núcleo de Magma|Quitar insignia|Reputación -  Vista Eterna +500|Reputación - Bahía del Botín +500|Reputación - Gadgetzan +500|Reputación - Jefe del templo de Ahn\'Qiraj|Reputación - Trinquete +500|Salud máxima|Sentidos agudizados|Teletransporte a Darnassus: Evento|Transformación de Warosh|Transformación de dragón azul DND|Transformación de dragón rojo DND|Transformación de sala de observación de estudiantes - Efecto|Transformación en dragón verde DND|Urok invocado|Visualización de teletransporte de Ivus (DND)|[PH] Bazuca de cristal|Éxtasis melódico')
batch(3000,'INV_Misc_MonsterClaw_02','Astucia del raptor|Destruir huevo')
batch(2000,'Spell_Fire_SelfDestruct','Ataque con bomba de aturdimiento|Bomba|Bomba de aturdimiento|Dinamita de las Minas de la Muerte|Lanzar dinamita|Lanzar objeto de pesadilla|Teletransporte de Ashcrombe|Tormenta de Fuego')
batch(3000,'Ability_Mount_WhiteDireWolf','Aullador Lobo Gélido|Lobo Invernal|Lobo funesto|Lobo gris|Lobo gris veloz|Lobo maderero veloz|Lobo ártico')
batch(1000,'Spell_Shadow_LifeDrain','Aullido sangriento|Desterrar exiliado acuoso|Desterrar exiliado ardiente|Desterrar exiliado de trueno|Volea')
batch(7000,'Spell_Fire_SelfDestruct','Autodestrucción|Autodetonación|Explosión de llamas')
batch(7000,'Temp','Ayuda|Equipo de dibujo|Llamar a los ancestros')
batch(3000,'Spell_Fire_SelfDestruct','Balas inferno|El grande|Fogonazo|Incendiar área|Llamarada abrasadora|Llamas infernales|Llamas infernales II|Llamas infernales III|Pica llameante|Rágada de llamas')
batch(3000,'Spell_Holy_Heal','Beber poción|Beber poción menor')
batch(2000,'Spell_Holy_Renew','Bendición de Julie|Renovar')
batch(1500,'Spell_Holy_Silence','Bomba Arcana|Silencio')
batch(1000,'Spell_Fire_SelfDestruct','Bomba Hierro Negro|Bomba altamente explosiva|Bomba de fragmentación de mitril|Bomba dura de cobre|Bomba grande de bronce|Bomba grande de cobre|Bomba grande de hierro|Bomba pequeña de bronce|Dinamita|Dinamita Ez-Thro|Dinamita densa|Dinamita dura|Dinamita gruesa|Dinamita pesada|Dinamita pura|Grabada de torio|Granada de hierro|Llamas de Shahram|Mortero goblin')
batch(3000,'Ability_GolemStormBolt','Bombardeo|Bombardeo II|Lanzar roca|Lanzar roca II')
batch(1000,'Ability_Racial_Cannibalize','Bramido amenazante|Bramido desalentador|Bramido funesto|Bramido intimidador')
batch(3000,'Ability_Mount_Undeadhorse','Caballo de combate esquelético morado|Caballo de combate rojo esquelético|Caballo esquelético|Caballo esquelético azul|Caballo esquelético marrón|Caballo rojo esquelético|Cargador de la Muerte|Corcel de guerra esquelético verde|Corcel esquelético')
batch(3000,'Ability_Mount_RidingHorse','Caballo marrón|Caballo pinto|Corcel blanco veloz|Corcel marrón veloz|Palomino veloz|Semental blanco|Semental palomino|Yegua zaina')
batch(2500,'Spell_Nature_ChainLightning','Cadena de relámpagos|Descarga en cadena')
batch(3000,'Spell_Nature_Lightning','Cambio de polaridad|Descarga de relámpagos|Relámpago impetuoso')
batch(4500,'Temp','Campana de Shay|Kerlonian despierto')
batch(2500,'Temp','Capturar cachorro de lupo|Destruir tienda|Invocar a Vergonzoso-Rotam|Revivir a Ringo')
batch(3000,'Ability_Mount_MountainRam','Cargador de batalla de Pico Tormenta|Carnero azul|Carnero blanco|Carnero blanco veloz|Carnero de Escarcha|Carnero de guerra negro|Carnero gris|Carnero gris veloz|Carnero marrón|Carnero marrón veloz|Carnero negro')
batch(5000,'Spell_Shadow_EvilEye','Cargando|Ojo de Kilrogg')
batch(2000,'Spell_Shadow_Teleport','Cegación de cristal|Enjaular')
batch(1500,'Spell_Fire_SoulBurn','Chamuscar|Dolor abrasador')
batch(2500,'Spell_Shadow_BlackPlague','Clon|Invocar a moco del pantano')
batch(2300,'Temp','Colocando antorcha de almenara|Colocando estandarte')
batch(4000,'Temp','Colocar cebo|Crear orbe de mago|Crear toga de mago|Exorcisar espíritus|Invocar a Edana Garraodio|Maldición vil|Purgación de manifestación|Recolectando radiación')
batch(5000,'Spell_Nature_EarthBindTotem','Comienzo de brasadivino|Jefe de Uldaman bronca|Subjefe de Uldaman bronca')
batch(500,'Temp','Congelar huevo grajero|Congelar huevo grajero: prototipo|Crear arca de contención|Curar hiedra tallovil|Dejar sello sin forjar|Desaparición de espíritu|Flecha de Aynasha|Fuego artificial|Golpear el gong de Zul\'Farrak|Gong|Hechizo de aparación de cría de El Granjero|Invocar a esbirro|Invocar estandarte de Karang|Lanzar cerveza Hierro Negro|Mirada|Recolectar huevo grajero|Vela de Elune|[PH] Lanzar gasolina a hoguera')
batch(10000,'Temp','Conjurar Altar de Invocación|Conjurar Círculo de llamamiento|Conjurar grieta del sueño|Destruir magneto fantasma|Equilibrio del fracaso natural|Hilandera de sacrificios|Invocar a Razelikh|Invocar a Tenebrosa|Invocar a Tronadora|Liberar zarpa de cólera|Llamada del infierno|Llamado a Ivus|Llamar a barrera prismática|Purgar pozo Bravacrín|Purgar pozo Pezuña Invernal|Purgar pozo Tronacuerno|Rellamar|Sacar glifo ancestral|Transportdor gnomo|Windsor lee las tablas DND')
batch(2000,'Spell_Shadow_LifeDrain','Contar un chiste|Invocar a Ishamuhale')
batch(3000,'Spell_Shadow_ShadowWordDominate','Control mental|Dominio del alma')
batch(3000,'Ability_Mount_NightmareHorse','Corcel de guerra negro|Semental negro')
batch(2000,'INV_Misc_Bowl_01','Crear PX83-Enigmatrón|Lanzar bomba fétida')
batch(5000,'Spell_Shadow_LifeDrain','Crear agua de los profetas|Crear tótem purificador|Habla con las cabezas')
batch(2500,'INV_Misc_Bowl_01','Crear cuenco de visión|Dejar restos de león|Dejar restos de trillanodonte|Untar glándula de seducción')
batch(3000,'INV_Stone_04','Crear piedra de salud|Crear piedra de salud (inferior)|Crear piedra de salud (menor)|Crear piedra de salud (sublime)|Crear piedra de salud (superior)')
batch(3000,'Spell_Holy_GreaterHeal','Curación superior|Primeros auxilios')
batch(1500,'Spell_Fire_SealOfFire','Custodia de Escarcha rápida|Custodia de llama rápida')
batch(2000,'Spell_Holy_LayOnHands','Custodia de curación|Custodia excelente de curación')
batch(2000,'Spell_Magic_LesserInvisibilty','Cántico de manifestación|Grupo de teletransporte sencillo|Transformación en víctima')
batch(3000,'Spell_Holy_BlessingOfProtection','Círculo curativo|Defensa de Valiente')
batch(1500,'Spell_Shadow_UnholyFrenzy','Cólera de Thule|Explosión mental|Maldición de la rata de la Peste')
batch(2000,'Spell_Fire_Fire','Dañar vehículo|Despedazar alma|Explosión de arrabio|Ignición de la carne|Invocar ascuas|Invocar llama viva')
batch(4000,'Spell_Nature_Purge','Defibrilar|Invocar a espíritu de viejo')
batch(1500,'Temp','Dejar imán fantasma|Excavando en búsqueda de cobalto|Gambito del Alba|Invocar a Horda del tesoro|Invocar a Horda del tesoro visual|Muerte de Windsor DND|Tibia curva')
batch(3000,'Spell_Shadow_ShadowBolt','Descarga abisal|Descarga de las Sombras|Lluvia de descarga de las Sombras')
batch(3000,'Spell_Fire_FireBolt02','Descarga de Fuego II|Descarga de Fuego III|Descarga de Fuego IV')
batch(2500,'Spell_Nature_CorrosiveBreath','Descarga de babosa|Descarga de veneno|Descarga tóxica|Gapo abominable|Gapo de veneno|Gapo de veneno corrosivo|Gapo tóxico')
batch(2000,'Spell_Frost_FrostBolt02','Descarga de hielo|Lluvia de descarga de Escarcha')
batch(10000,'INV_Misc_Rune_01','Descorazonado|Escape de la banda de Bly')
batch(1500,'Spell_Nature_Earthquake','Despertar de Archaedas visual (DND)|Despertar de eneno pétro visual')
batch(1500,'Spell_Holy_FlashHeal','Destello curativo|Destello de Luz')
batch(1500,'Spell_Shadow_Cripple','Desterrar|Engullidor de energía')
batch(5000,'Spell_Fire_SelfDestruct','Detonación|Explosión de minero esquelético|Explosión zapadora')
batch(3000,'Ability_Mount_JungleTiger','Dientes de sable dorado|Dientes de sable pardo|Leopardo|Leopardo primigenio|Sable del Alba veloz|Tigre|Tigre Zulian veloz')
batch(3000,'Ability_Rogue_Disguise','Disfraz de campesino|Disfraz de enano Hierro Negro|Disfraz de peón|Disfraz de pirata de los Mares del Sur|Disfraz de zahorí de Dalaran|Disfraz defias|Disfraz del Sindicato|Disfraz trogg de rompecantos|Ilusión permanente Tyrion|Ilusión permanente superiora Tyriona')
batch(1000,'Spell_Shadow_Teleport','Disipación de masa|Escudo de refracción|Invocar a oniroguardianes ilusorios|Invocar espectro ilusorio|Invocar ilusionas lupinas')
batch(1000,'Ability_Marksmanship','Disparar arco|Disparar arma de fuego|Disparar ballesta')
batch(3000,'INV_Ammo_Bullet_03','Disparar cohete|Disparar misil')
batch(2000,'Ability_Poisons','Disparo de veneno|Harpón envenenado|Parásito')
batch(2000,'Spell_Shadow_CallofBone','Disparo enfermo|Nube de la Peste|Peste repugnante|Peste vagante')
batch(1000,'Spell_Fire_Fireball02','Disparo explosivo|Disparo explotante')
batch(2000,'Ability_Marksmanship','Disparo falso|Impacto de tirador')
batch(1500,'Spell_Nature_CorrosiveBreath','Dolor entumecedor|Veneno corrosivo')
batch(1500,'Spell_Nature_Sleep','Dormir|Hibernar')
batch(10000,'Spell_Arcane_PortalDarnassus','Efecto de ritual de condena|Portal: Darnassus')
batch(3000,'Ability_Temp','Elemental de Fuego|Elemental de tierra')
batch(1300,'Temp','Encantamiento Mor\'rogal|Polvo Magatha Incendia|Untar bálsamo|Árbol Tammra')
batch(2000,'Spell_Shadow_AntiMagicShell','Escudo antimagia|Ojo de Immol\'thar')
batch(1000,'Spell_Fire_Immolation','Escudo de Fuego|Escudo de Fuego II|Escudo de Fuego III|Escudo de Fuego IV|Espada fanática')
batch(1000,'Spell_Shadow_AntiShadow','Escudo de las Sombras|Maldición de sanación|Vudú')
batch(3000,'Spell_Fire_FlameBolt','Escupellamas|Lluvia de bolas de Fuego')
batch(1000,'Spell_Holy_MagicalSentry','Espíritu Arcano II|Espíritu Arcano III|Espíritu Arcano IV|Espíritu Arcano V')
batch(3000,'Spell_Nature_SpiritWolf','Espíritu feral|Espíritu feral II|Lobo fantasmal')
batch(2000,'Spell_Shadow_BlackPlague','Espíritus encantados|Fantasmas encantados')
batch(20000,'Temp','Exorcisar Atiesh|Safiro DND')
batch(2000,'Spell_Nature_Cyclone','Explosión de arena|Vientos envolventes')
batch(2000,'Spell_Shadow_Haunting','Extracción de la cardortiga|Quebrador de almas')
batch(3000,'Spell_Nature_NullifyDisease','Fatiga afiebrada|Veneno de aturdimiento mental|Veneno de aturdimiento mental II|Veneno de aturdimiento mental III')
batch(6000,'Spell_Fire_Fireball02','Fuego de alma|Piroexplosión')
batch(500,'Spell_Fire_Fireball02','Fuego elemental|Mortero picante')
batch(2000,'Spell_Fire_Incinerate','Fusión de armadura disgregada|Llama de las Sombras')
batch(3000,'Spell_Nature_Acid_01','Gapo de ácido corrosivo|Gapo ácido')
batch(3000,'Spell_Shadow_CreepingPlague','Gapo enfermo|Humus espeluznante')
batch(1000,'Spell_Nature_Regeneration','Garra de la bestia|Garra de la bestia II|Garra de la bestia III')
batch(1000,'Spell_Shadow_ShadowPact','Garramiedo|Maldición de Stalvan|Maldición de Timmy')
batch(1500,'Spell_Shadow_ShadowBolt','Golpe de gárgola|Llanto de alma en pena')
batch(3000,'Ability_Mount_Kodo_01','Gran kodo blanco|Gran kodo gris|Kodo de guerra negro|Kodo gris')
batch(3000,'Ability_Mount_Kodo_03','Gran kodo marrón|Kodo marrón')
batch(3000,'Ability_Mount_BlackDireWolf','Gran lobo maderero|Lobo de guerra negro|Lobo marrón|Lobo marrón veloz|Lobo negro|Lobo rojo')
batch(1000,'INV_Drink_03','Grog verde de Gordok|Ron Rumsey')
batch(4000,'Spell_Shadow_LifeDrain','HECHIZO DE MISIÓN DE CHU|Liberación de Yenniku|Nostalgia')
batch(10000,'Spell_Fire_Fire','Hoguera básica|Hoguera luminosa')
batch(2000,'Spell_Shadow_Fumble','Ilustración|Oscurecer visión')
batch(5000,'Spell_Holy_GreaterHeal','Imbuir arma: bestiacida|Imbuir capa: protección inferior|Imbuir capa: resistencia menor|Imbuir pechera: absorber|Imbuir pechera: absorber inferior|Imbuir pechera: espíritu inferior|Imbuir pechera: espíritu menor')
batch(10000,'Spell_Fire_SelfDestruct','Implosión|Transportador Vista Eterna')
batch(2000,'Spell_Shadow_ChillTouch','Incinerar|Llamada de la tumba|Sombra penetrante')
batch(30000,'Spell_Shadow_LifeDrain','Induciendo visión|Purga serpenteante')
batch(2000,'Spell_Shadow_SummonInfernal','Inferno|Invocar a sriviente infernal')
batch(1500,'Spell_Fire_Volcano','Inmersión visual|Visualizar a Ouro sumergido')
batch(2000,'Spell_Fire_Immolation','Inmolar|Llamas punzantes')
batch(3000,'Spell_Nature_Invisibilty','Invisibilidad|Invisibilidad superior|Prontitud encantada')
batch(1000,'Spell_Arcane_Blink','Invocar|Rastreador del Sindicato (MURP) DND|Teletransporte visual de mayordomo')
batch(1000,'Ability_Seal','Invocar a Ancona|Invocar a Bombay|Invocar a Cockatiel|Invocar a Cockatoo|Invocar a Cockroach|Invocar a Diablo|Invocar a Faeling|Invocar a Gurky|Invocar a Jubling|Invocar a Maine Coon|Invocar a Mostachia|Invocar a Murki|Invocar a Murky|Invocar a Poley|Invocar a Rapidín|Invocar a Senegal|Invocar a Siamés|Invocar a Terky|Invocar a Zergling|Invocar a aguila lechuáguila|Invocar a brizna élfica|Invocar a cachorro de tigre blanco|Invocar a conejo Pataneve|Invocar a conejo rabo de algodón|Invocar a cría azur|Invocar a cría de bronce|Invocar a cría de tiburón|Invocar a cría esmeralda|Invocar a crío oscura|Invocar a duendecejo dardo|Invocar a felino plateado|Invocar a gallina de corral|Invocar a gallina de pradera|Invocar a gallina mecánica|Invocar a gatito blanco|Invocar a gatito corrupto|Invocar a gran cornolechuza|Invocar a guacamayo de alas verdes|Invocar a hipogrifillo|Invocar a huérfano|Invocar a lechuza de las nieves|Invocar a loro de sangre|Invocar a mascolupo|Invocar a moquito repulsivo|Invocar a panda|Invocar a papagayo Hyacinth|Invocar a pequeño dragón rojo|Invocar a pequeño dragón verde|Invocar a perro de pradera|Invocar a quijaforte|Invocar a quijaforte alconil|Invocar a quijaforte cuerospalda|Invocar a quijaforte leñobeza|Invocar a rana de la isla|Invocar a rana de árbol|Invocar a rana flecha|Invocar a rana maderera|Invocar a rex córnico|Invocar a robot|Invocar a serpiente Escarlata|Invocar a serpiente albina|Invocar a serpiente carmesí|Invocar a serpiente de agua verde|Invocar a serpiente marrón|Invocar a telabrasada|Invocar a víbora jirones|Invocar a yeti mecánico tranquilo|Invocar al Sr. Contono|Invocar bomba|Invocar coche azul|Invocar conejo con pintas|Invocar cría carmansí|Invocar felino naranja|Invocar lechuhalcón|Invocar quijaforte oliva|Invocar roca blanca Plymouth|Invocar sapo quasi-real|Invocar serpiente reina negra|Liberar al gatito de Winna')
batch(10000,'Spell_Shadow_LifeDrain','Invocar a Myzrael|Invocar al Dios araña')
batch(3000,'Spell_Nature_Swiftness','Invocar a caballo de combate|Invocar a corcel nefasto')
batch(1500,'Spell_Magic_PolymorphPig','Invocar a espíritu de jabalí|Polimorfia: cerdo')
batch(2000,'Spell_Shadow_RaiseDead','Invocar a esqueleto|Invocar a lacayo resucitado|Invocar a zombi')
batch(2000,'Spell_Fire_SealOfFire','Invocar a fantasma ilusorio|Invocar pesadilla ilusoria')
batch(5000,'Spell_Nature_Purge','Invocar a guardia escudero|Invocar a guardián de hechizos|Invocar a tejedor de tinieblas Puño Negro|Invocar a teurgista|Invocar a veterano Puño Negro')
batch(1000,'Spell_Shadow_RaiseDead','Invocar al esqueleto de Atal\'ai|Levantar a los muertos')
batch(3000,'Spell_Shadow_Haunting','Invocar títeres de Helcular|Susurros oscuros')
batch(3000,'Ability_Mount_Kodo_02','Kodo azulado|Kodo verde')
batch(5000,'Trade_Fishing','Kombobulador kodo|Reptanoches')
batch(2000,'Spell_Shadow_Possession','Lamento de alma en pena|Robar espíritu')
batch(2000,'Spell_Misc_Drink','Lanzamiento de poción|Reabastecimiento')
batch(1000,'Spell_Holy_Heal','Lengua curativa|Lengua curativa II')
batch(1300,'Spell_Shadow_ChillTouch','Llamar a lupo esclavizante|Llamar a lupo lóbrego|Llamar a un horror lupino')
batch(1500,'Spell_Shadow_LifeDrain02','Llamas envolventes|Robar vida')
batch(3000,'Ability_TheBlackArrow','Lluvia|Lluvia II')
batch(500,'Ability_ImpalingBolt','Lluvia de puntas|Punta punteaguda')
batch(1000,'Spell_Nature_Sleep','Lodo lanzado|Pulverizador de tinta|Tierra lanzada')
batch(1000,'Spell_Magic_LesserInvisibilty','Maldición de Shahram|Otro de teletransporte sencillo|Teletransporte|Teletransporte sencillo')
batch(2000,'Spell_Nature_Drowsy','Maldición de alma en pena|Toque marchito')
batch(1000,'Spell_Shadow_CurseOfMannoroth','Maldición de debilidad|Maldición profana|Maldición vudú')
batch(2000,'Spell_Shadow_AntiShadow','Maldición de espinas|Maldición del maestro oscuro')
batch(2000,'Spell_Shadow_CurseOfMannoroth','Maldición de las tribus|Socavar')
batch(2000,'Spell_Shadow_Charm','Maleficio de Jammal\'an|Mirada amenazante')
batch(3000,'Ability_Mount_MechaStrider','Mecazancudo amarillo veloz|Mecazancudo azul|Mecazancudo azul de hielo|Mecazancudo blanco|Mecazancudo blanco veloz|Mecazancudo de acero|Mecazancudo despintado|Mecazancudo morado|Mecazancudo rojo|Mecazancudo rojo y azul|Mecazancudo verde|Mecazancudo verde fluorescente|Mecazancudo verde veloz|Zancudo de batalla negro')
batch(2000,'Spell_Nature_ChainLightning','Megavoltio|Relámpago bifurcado')
batch(1000,'Spell_Shadow_MindSteal','Mente débil|Mente débil II|Mente débil III')
batch(1000,'Ability_Ambush','Ojo de Ryson que todo lo ve|Sabiduría Hacha Invernal')
batch(3000,'Ability_Mount_BlackPanther','Pantera|Pantera moteada|Sable de la Nche a rayas|Sable de la Niebla veloz|Sable de la Tempestad veloz|Sable de la noche|Tigre de guerra negro')
batch(2000,'Spell_Nature_Sleep','Pesadilla de Naralex|Somnolencia cristalina')
batch(1000,'Spell_Nature_SlowPoison','Pez ralentizante|Veneno de acción lenta|Veneno de acción lenta II')
batch(10000,'Spell_Arcane_PortalIronForge','Portal de invocación de la princesa|Portal: Forjaz')
batch(10000,'Spell_Arcane_PortalUnderCity','Portal: Entrañas|Portal: Karazhan')
batch(5000,'INV_Misc_Bomb_05','Preparar carga NG-5 (azul)|Preparar carga NG-5 (roja)')
batch(2000,'Spell_Nature_EarthBind','Prueba de conocimiento|Racha de viento|Redes atrapantes')
batch(3000,'Spell_Shadow_ManaBurn','Quemadura de maná|Quemadura en cadena')
batch(3000,'Ability_Mount_Raptor','Raptor Razzashi veloz|Raptor azul veloz|Raptor de guerra negro|Raptor de marfil|Raptor esmeralda|Raptor naranja veloz|Raptor obsidiano|Raptor oliva veloz|Raptor rojo jaspeado|Raptor tortuga|Raptor violento')
batch(500,'Ability_Ensnare','Red de mala suerte|Red electrificada')
batch(10000,'Spell_Holy_Resurrection','Redención|Resurrección|Símbolo de la vida')
batch(4500,'Spell_Holy_Restoration','Reparación de collar de Talvash|Traducción de Jarkal')
batch(3000,'Spell_Nature_MoonGlow','Reponer espíritu|Reponer espíritu II')
batch(1000,'Spell_Frost_WizardMark','Resistencia a la Escarcha|Resistencia a las Sombras')
batch(6000,'Temp','Rociar con agua purificadora|Supercristal')
batch(2000,'Spell_Shadow_CurseOfAchimonde','Romper cosa|Romper cosa grande')
batch(1000,'INV_Drink_04','Ron Rumsey etiqueta negra|Ron Rumsey tostado')
batch(3000,'Ability_Mount_WhiteTiger','Sable de Hielo a rayas|Sable de Hielo moteado|Sable de Hielo veloz|Sable de hielo')
batch(3000,'Spell_Frost_ManaRecharge','Sol H|Sol L|Sol M|Sol U')
batch(4000,'Ability_Marksmanship','Tiro largo II|Tiro largo III')
batch(3000,'Spell_Shadow_UnsummonBuilding','Toque de la muerte|Toque gélido de Trelane')
batch(2000,'Spell_Frost_IceStorm','Tormenta de maná|Ventisca')
batch(1000,'Spell_Shadow_Fumble','Torpeza|Torpeza II|Torpeza III')
batch(3000,'Ability_Poisons','Veneno instantáneo|Veneno instantáneo II|Veneno instantáneo III|Veneno instantáneo IV|Veneno instantáneo V|Veneno instantáneo VI')
batch(3000,'Ability_Rogue_DualWeild','Veneno mortal|Veneno mortal II|Veneno mortal III|Veneno mortal IV|Veneno mortal V')
DFUI_Libs.interrupts={
  ["Azote de escudo"] = true,
  ["Zurrar"] = true,
  ["Patada"] = true,
  ["Choque de tierra"] = true,
  ["Pisotón de guerra"] = true,
  ["Arremetida de conmoción"] = true,
  ["Embestida aturdidora"] = true,
  ["Aturdimiento de intercepción"] = true,
  ["Martillo de justicia"] = true,
  ["Golpe bajo"] = true,
  ["Incapacitación"] = true,
  ["Golpe en los riñones"] = true,
  ["Silencio"] = true,
  ["Contrahechizo"] = true,
  ["Contrahechizo: silenciado"] = true,
  ["Azote"] = true,
  ["Miedo"] = true,
  ["Aullido de terror"] = true,
  ["Alarido psíquico"] = true,
  ["Grito intimidador"] = true,
  ["Aturdimiento de fuego estelar"] = true,
  ["Aturdimiento de revancha"] = true,
  ["Disparo de conmoción mejorado"] = true,
  ["Impacto"] = true,
  ["Piroclasma"] = true,
  ["Desmayo"] = true,
  ["Aturdir"] = true,
  ["Efecto aturdidor de mazas"] = true,
  ["Sacudida de tierra"] = true,
  ["Arrepentimiento"] = true,
  ["Disparo disperso"] = true,
  ["Ceguera"] = true,
  ["Hibernar"] = true,
  ["Aguijón de dracoleón"] = true,
  ["Bomba dura de cobre"] = true,
  ["Bomba grande de cobre"] = true,
  ["Bomba pequeña de bronce"] = true,
  ["Bomba grande de bronce"] = true,
  ["Bomba grande de hierro"] = true,
  ["Bomba de fragmentación de mitril"] = true,
  ["Bomba altamente explosiva"] = true,
  ["Bomba Hierro Negro"] = true,
  ["Granada de hierro"] = true,
  ["Granada de fragmentación M73"] = true,
  ["Grabada de torio"] = true,
  ["Mortero goblin"] = true,
}
DFUI_Libs.class={
  ["Brujo"] = "WARLOCK",
  ["Guerrero"] = "WARRIOR",
  ["Cazador"] = "HUNTER",
  ["Mago"] = "MAGE",
  ["Sacerdote"] = "PRIEST",
  ["Druida"] = "DRUID",
  ["Paladín"] = "PALADIN",
  ["Chamán"] = "SHAMAN",
  ["Pícaro"] = "ROGUE",
}
DFUI_Libs.judgements={
  ["Sentencia de Justicia"] = true,
  ["Sentencia de Luz"] = true,
  ["Sentencia de Sabiduría"] = true,
  ["Sentencia del Cruzado"] = true,
}
DFUI_Libs.debuffs={
  ['Ahuyentar a no-muerto']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Arremetida aturdidora']={[1]=5.0,[2]=8.0,[0]=8.0,},
  ['Aullido de terror']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Azote']={[1]=2.0,[2]=3.0,[3]=4.0,[0]=4.0,},
  ['Bestia temible']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Bloqueo de hechizo']={[1]=6.0,[2]=8.0,[0]=8.0,},
  ['Bola de Fuego']={[1]=4.0,[2]=6.0,[3]=6.0,[4]=8.0,[5]=8.0,[6]=8.0,[7]=8.0,[8]=8.0,[9]=8.0,[10]=8.0,[11]=8.0,[12]=8.0,[0]=8.0,},
  ['Cadenas de hielo']={[1]=15.0,[2]=20.0,[0]=20.0,},
  ['Corrupción']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=18.0,[5]=18.0,[6]=18.0,[7]=18.0,[0]=18.0,},
  ['Descarga de Escarcha']={[1]=5.0,[2]=6.0,[3]=6.0,[4]=7.0,[5]=7.0,[6]=8.0,[7]=8.0,[8]=9.0,[9]=9.0,[10]=9.0,[11]=9.0,[0]=9.0,},
  ['Desgarrar']={[1]=9.0,[2]=12.0,[3]=15.0,[4]=18.0,[5]=21.0,[6]=21.0,[7]=21.0,[0]=21.0,},
  ['Desterrar']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Dormir']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Efecto de trampa congelante']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Encadenar no-muerto']={[1]=30.0,[2]=40.0,[3]=50.0,[0]=50.0,},
  ['Enredaderas']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=21.0,[5]=24.0,[6]=27.0,[0]=27.0,},
  ['Explosión aturdidora']={[1]=3.0,[2]=5.0,[0]=5.0,},
  ['Fuego lunar']={[1]=9.0,[2]=12.0,[3]=12.0,[4]=12.0,[5]=12.0,[6]=12.0,[7]=12.0,[8]=12.0,[9]=12.0,[10]=12.0,[0]=12.0,},
  ['Golpe en los riñones']={[1]=0,[2]=1.0,},
  ['Hibernar']={[1]=20.0,[2]=30.0,[3]=40.0,[0]=40.0,},
  ['Hostigar']={[1]=10.0,[2]=20.0,[3]=30.0,[0]=30.0,},
  ['Martillo de justicia']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=6.0,[0]=6.0,},
  ['Miedo']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Misiles Arcanos']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=5.0,[5]=5.0,[6]=5.0,[7]=5.0,[8]=5.0,[0]=5.0,},
  ['Polimorfia']={[1]=20.0,[2]=30.0,[3]=40.0,[4]=50.0,[0]=50.0,},
  ['Ralentizar']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Trueno']={[1]=10.0,[2]=14.0,[3]=18.0,[4]=22.0,[5]=26.0,[6]=30.0,[0]=30.0,},
  ['Zapar']={[1]=25.0,[2]=35.0,[3]=45.0,[0]=45.0,},
}
fixed(30.0,'Abrazo de la viuda|Acido tunelador|Aliento pútrido|Amplificar llamas|Asalto salvaje|Asalto salvaje II|Asalto salvaje III|Asalto salvaje IV|Asalto salvaje V|Aura de mando|Babosa ácida|Botella de veneno|Bramido amenazante|Bramido desalentador|Cachava del conducesclavos|Catalizador Colmen\'Zara|Catalizador Vekniss|Chorro de magma|Clamor desmoralizador|Crear aura de Zul|Crear círculo de invocación del Corazón de Hakkar|Crear deflagración del Corazón de Hakkar|Crear fisura Corazón de Hakkar|Criatura de pesadilla|Curación corrupta|Cólera de Eskhandar|Daño cerebral|Desmoralizar|Destripador sanguinario|Dolencia debilitadora|Embestida imprudente|Engullidor de bendiciones|Engullir vida|Enjaular|Escalofrío|Espada aullante|Estigma Forjatesta|Explosión punzante|Exponer armadura|Flecha negra|Gapo de magma|Gapo ácido|Golpe del Cruzado|Grito desmoralizador|Hender armadura|Interrumpir (PT)|Jeff Dummy 1|Lanzamiento de antorcha|Llamarada|Machacar armadura|Magia salvaje|Maldición de la lengua|Maleficio de Jammal\'an|Marca de detonación|Mella hendida|Mente débil|Mente débil II|Mente débil III|Mordisco pútrido|Mordisco serrado|Paralizar|Pata de conejo|Pinchar armadura|Putrefacción mental|Quebrador de almas|Rabia|Rebanasesos|Red Naraxis|Ráfaga de antorcha|Salpicadura ácida|Sauce envolvente|Torpeza|Torpeza II|Torpeza III|Transformación involuntaria|Técnica de cinco dedos gordos de explosión cardíaca|Tósigo de piel venenosa|Tótems corruptos|Veneno|Veneno Atal\'ai|Veneno corrosivo|Veneno de acción lenta|Veneno de acción lenta II|Veneno de araña|Veneno de la memoria de Dirk|Veneno necrótico|Veneno pétalo de sangre|Veneno virulento|Vulnerabilidad de Fuego|Vulnerabilidad elemental|Ácido perforatierra')
fixed(60.0,'Abrazo vampírico|Antitrampas épico de cazador DND|Antorcha de la falla|Contagio tóxico|Control mental|Dominio del alma|Efecto de veneno menor de escorpión|Endeblez|Fuego acogedor|Fundir armadura|Garramiedo|Grito incapacitador|Harpón envenenado|Hendida Sagrada|Humus espeluznante|Ignición de la carne|Incinerar|Incitar llamas|Inmersión|Invocar a alma liberada|Invocar a espíritu de Villa Darrow|Irradiado|Laceraciones|Llamada de la tumba|Maldición de Timmy|Maldición de los Machacamiedo|Maldición del Señor Elemental|Maldición del apocalipsis|Maldición del maestro oscuro|Maldición leñogris|Marca de Kazzak|Moco corrosivo|Máquina de control|Recolectar alma|Toxicidad|Toxina localizada|Veneno de sobrestante|Voluntad vacilante|Ácido de Hakkar')
fixed(10.0,'Acometida de pisotón|Agarre de orden|Aguijonero de veneno|Amplificar daño|Arrullo de encantamiento|Aspecto de Venoxis|Aura de Emeriss|Aura de batalla|Balas inferno|Bendición de Nordrassil|Beso de la araña|Burbujas de aire|Carámbano|Ceguera|Choque de olas|Cobertura de hollín|Colmillo de la araña de cristal|Condena inevitable|Condena inminente|Conflagración|Contrahechizo|Corrupción de la Tierra|Cortar alas|Corteza química|Cólera del Traepestes|Deflagración de telaraña|Denaje de alma|Desactivar|Descarga abisal|Descarga de veneno|Desmembramiento|Disparo de Escarcha|Dolor entumecedor|Dominar mente|Efecto de aparición de muñeco-diana avanzado|Efecto de sangre mácula|Enervar|Engullidor de alma|Escarcha|Escudo de daños|Explosión de hielo|Fijar|Fuego Sagrado|Gapo abominable|Gapo de veneno corrosivo|Gapo de ácido corrosivo|Gapo enfermo|Golpe mortal|Hedor pútrido|Herida profunda|Inyección mutante|Lecho mortal|Llama de las Sombras|Lluvia de descarga de veneno|Maldición de Arugal|Maldición del Traepestes|Maleficio|Martillo del juez|Mella profunda|Moco ralentizante|Noctambulear|Nova de escalofrío|Nova de rata|Orden de ataque|Orden frenética|Pacificar|Parras enredadoras|Pinchar|Pisotear|Polimorfia: gallina|Polimorfia: oveja|Premeditación|Profanar|Prueba de medidor|Pulverizador de tela de araña|Putrefacción de carne|Púa de devilsaurio|Red|Red de batalla|Red de mala suerte|Red electrificada|Redemática|Refracción mágica|Reivindicación|Retraso|Roca|Rocío ácido|Ráfaga sónica|Sentencia de Justicia|Sentencia de Luz|Sentencia de Sabiduría|Sentencia del Cruzado|Serpiente parasitaria|Solidificación gélida|Sostén de Escarcha|Sueño profundo|Telaraña II|Test de golpe W35|Test de golpe W50|Tierra lanzada|Trampa|Tumba de hielo|Vaporizador|Veneno de aturdimiento mental|Veneno de escórpido|Vientos envolventes|¡Oh')
fixed(20.0,'Adrenalina ardiente|Aguijón de escorpido|Aguijón escórpido mejorado|Armadura rota|Cadenas de Kel\'Thuzad|Clamor resonante|Consecución veraz|Disolver armadura|Domesticar bestia|Domesticar jabalí del risco grande|Domesticar oso zarpahelada|Efecto de Trampa explosiva|Esfumar|Espada maldita|Fallo de movilidad|Fundir huesos|Fundir mineral|Golpe fantasma|Gorra de control mental gnómica|Gorro de control mental gnómico|Guarda de red|Ilusiones de Jin\'do|Inutilizar|Peste espeluznante|Polimorfia superior|Polomorfia salvaje|Rayo encogedor|Rotura craneal|Sacudida virósica|Segavientos|Superrallo reductor|Susurros de C\'Thun|Vilazote|Voluntad de Hakkar')
fixed(600.0,'Aflicción del enjambre: azul|Aflicción del enjambre: bronce|Aflicción del enjambre: negro|Aflicción del enjambre: rojo|Aflicción del enjambre: verde|Conejos|Cántico de manifestación|Detectar invisibilidad superior|Espinas|Fiebre muculenta|Gusanos de cadáver|Invocar a Isalien DND|Invocar a Jaren y Sothos DND|Invocar a Kormok DND|Invocar a Lord Valthalak DND|Invocar a Mor Ruciapezuña DND|Invocar a Thelrin DND|Invocar a varios DND|Maldición de Stalvan|Maldición de sangre|Mente de la Peste|Mente mácula|Necropodredumbre|Respiración acuática|Sangre maldita|Temblor mental|Venganza')
fixed(3600.0,'Agilidad VIII|Armadura IV|Bendición de Jefe de Guerra|Entereza del Festival de Fuego|Furia del Festival de Fuego|Intelecto IX|Miasma acuática|Protección Sagrada|Protección a la Escarcha|Protección al Fuego|Protección de la Naturaleza|Protección de las Sombras|Regeneración IV|Salud II')
fixed(4.0,'Agilidad corrupta|Alquitrán pegajoso|Aterrorizar|Atontado|Bomba de humo|Chirrido|Chirrido terrorífico|Contrahechizo: silenciado|Disparo de conmoción|Disparo disperso|Efecto de carga feral|Embestir|Escaldar|Explosión Sagrada|Explotar insecto|Fortaleza corrupta|Fuerza corrupta|Golpe aturdidor|Golpe bajo|Ignición|Incapacitación|Intelecto corrupto|Las Mareas Vivas|Martillo del Cruzado|Mordedura de viuda|Ojo de Immol\'thar|Pillaterra|Racha de viento|Rayo mortal gnomo|Rayo polimórfico|Tornado|Vínculos compartidos|Zarpa inmovilizadora|Zurrar')
fixed(300.0,'Agilidad deteriorada|Aguijón puoso|Barroso oscuro|Choque de aura|Disparo enfermo|Disyunción|Dolencia dragante|Encima pútrido|Energía oscura|Esclavizar demonio|Espina infectada|Espíritus encantados|Fantasmas encantados|Fuerza deteriorada|Habilidad de los Renegados|Herida infectada|Ignición de maná|Invocar a Marduk el Negro|Ira aullante|Maldición de Gehennas|Maldición de Lucifrón|Maldición de Shazzrah|Maldición de las Sombras|Maldición de los Elementos|Maldición de los Pirotigma|Maldición del Cuerno Sombrío|Muerte asfixiante|Mutación cromática|Obsequio de Arugal|Peste repugnante|Peste vagante|Poderío de zapar|Talismán AE|Veneno de trepador|Ácido corrosivo')
fixed(12.0,'Aguijón de dracoleón|Aguijón fatal|Aliento escalofriante|Aura de veneno|Choque de llamas|Curación en masa|Degarrar carne|Destripar|Discombobular|Drenaje de vida|Enjambre de insectos|Extraer esencia|Flagelo bajo|Furiatrueno|Golpe de tormenta|Lamento de alma en pena|Maldición de agotamiento|Maldición de alma en pena|Maldición profana|Marca de Escarcha|Marca de la Naturaleza|Nube de polvo|Oscurecer visión|Picar ojos|Piroexplosión|Telaraña III|Test de desgarre|Toque gélido de Trelane|Toxina mortal|Toxina mortal II|Toxina mortal III|Toxina mortal IV|Transfusión de alma|Triturar|Veneno de aturdimiento mental II|Veneno mortal|Veneno mortal II|Veneno mortal III|Veneno mortal IV|Veneno mortal V|Veneno paralizante|Venéno débil')
fixed(15.0,'Aguijón de serpiente|Ansia de sangre|Aullido sangriento|Bramido funesto|Calma mental|Calmar animal|Conducto estático|Congelación|Consumir|Corrupción de alma|Debilitar|Desgarradura sanguinaria|Disparo penetrante|Dolor agonizante|Dolor distrayente|Dominación|Drenar alma|Efecto de trampa de inmolación|Efecto de éxtasis|Engullir salud|Envenenar herida|Escalofrío del invierno|Esclavizar|Gapo de distracción|Gapo envenenado|Garra de águila|Grilletes de magma|Hemorragia|Herida mortal|Inmolar|Lamento de latipesadilla|Lluvia tóxica|Lodo lanzado|Marca de las Sombras|Mellar armadura|Mente envenenada|Metal de arrabio|Miedo (NYI)|Ofuscamiento|Ojo frío|Orden de las Sombras|Parasitar alma (PT)|Pesadilla de Naralex|Pinzamiento|Pulverizador de tinta|Puñalada envenenada|Quemadura de Escarcha|Quitar arma|Raíces hierbales|Sangre|Seccionar|Seducción|Somnolencia cristalina|Somnolencia del druida|Somnolencia profunda|Sul\'thraze|Velo de Sombras|Vulnerabilidad de las Sombras')
fixed(8.0,'Alarido psíquico|Anular|Ataque Estigma de Escarcha|Aura de agonía|Bomba viviente|Bruma de la Peste|Carga debilitadora|Chirrido ensordecedor|Choque de Escarcha|Clamor intimidador|Desgarre de tendón|Detonaciones polimorfias|Efecto de herida abierta|Engullidor de sangre|Enredar|Extracción de la cardortiga|Fuego elemental|Fuego justo|Golpe marchito|Grito intimidador|Herida vital|Hongos Ancalodo|Lacerar|Lapso de tiempo|Lluvia de descarga de Escarcha|Mirada repulsiva|Morder mano|Nova de Escarcha|Petrificar|Picadura de víbora|Picar|Pánico|Quemadura de maná|Ráfaga Arcana|Sacrificio|Sombra de Ebanorroca|Tajo de tendón|Tela envolvente|Telaraña|Telas envolventes|Toque escalofriante|Veneno tranquilizante|Vientos ardientes')
fixed(5.0,'Alaridos del pasado|Arremetida de conmoción|Aspecto de Jeklik|Atrapamiento|Aturdimiento de transformación Balnazzar|Aura de Anub\'Rekhan|Aura de Escarcha|Aura del señor de la sangre|Aura profanadora|Bramido intimidador|Capturar antárbol|Clamor aterrorizador|Clamor pavoroso|Contraataque|Cortar alas mejorado|Cuchillada de acechasombras|Demonio acometedor|Descarga tormentosa|Desesperación ancestral|Destello paralizante|Detonar maná|Drenar maná|Drenar vida|Efecto de aparición muñeco-diana|Efecto de irritación de cebo de Gizlock|Escudo de refracción|Exponer debilidad|Garra congelante|Golpe doloroso|Grito de alma en pena|Guardianes terráneos despiertos|Géiser|Invocar generador Finkle|Justicia del Alto Señor|Lodo fangoso|Maldición de Marduk|Mano de Thaurissan|Mella mortal|Mordedura de Escarcha|Nexo terrestre|PREC Congelación III|Paliza popular|Paliza salvaje|Patada|Pinzamiento agudo|Pisada de trueno|Pisotón de Azrethoc|Pisotón terrenal|Poder de Shahram|Poder del enjambre: bronce|Poder del enjambre: rojo|Prot de descarga de hielo|Prueba de éxtasis|Puño de Ragnaros|Quebradura muscular|Quemadura de las Sombras|Ráfaga de babosa|Sacar espíritu|Seccionar mejorado|Secuelas|Silencio|Sol L|Susto atroz|Tajo de acechasombras|Toque de corvozarpa|Trabazón gélida|Trabazón stigia|Vulnerabilidad a los hechizos')
fixed(6.0,'Alas de desesperación|Armadura de batalla de poderío|Arrepentimiento|Aspecto de Mar\'li|Atontamiento largo|Aullido penetrante|Aura ritual e vela|Azote de escudo|Baba de larva|Bendición de la Marcha Negra|Chillido de terror|Chillido penetrante|Clamor desafiante|Colmillo de sangre|Control de batalla|Descarga de babosa|Descarga de las Sombras|Enjambre de langostas|Estocada|Extinguir|Falsa arremetida|Fetidez sobrecogedor|Fragmentos estelares|Furia de Arantir|Garra de hielo|Golpe desequilibrante|Grito desafiante|Gusano Goo|Hacer picadillo|Lamento de muerto|Llamas envolventes|Miedo del final de Halloween|Mirada amenazante|Mirada de cristal|Mordedura de furia|Muerte de capataz Hierro Negro|Noquear|Ola explosiva|Poder del enjambre: azul|Poder del enjambre: verde|Provocar locura|Redes atrapantes|Ruptura|Venganza Tuercepinos')
fixed(9.0,'Arañazo|Capturar espíritu|Capturar espíritu de manáfago|Capturar espíritu infernal|Carga de veneno|Clavar|Llamas punzantes')
fixed(2.5,'Arrasada|Ataque en oleada|Explotar|Rompetrueno')
fixed(2.0,'Aspecto de Arlokk|Atraer iracundo|Aturdir|Barril trampa|Choque de tierra|Confianza de Golemagg|Derribo|Descarga de hielo|Destrozar|Devastar|Disparo desmontador|Efecto de inferno|Efecto de sufrimiento de Taelan|Embate|Embate Malown|Embate con escudo|Golpe craneal|Impacto|Instinto de supervivencia|Lanzada frenética|Lanzar hacha|Lanzarse|Latigazo|Latigazo de cola|Lluvia de espinas|Machacar cráneos|Machaque|Machaque de cabeza|Mano de Ragnaros|Miedo corrupto|Nova de hielo|Ola de choque|Patada mordedora|Patada: silenciado|Pisotón de guerra|Purgar|Revancha del Chocallamas|Ráfaga con hachas|Temblor monumental|Terror de brujo|Torbellino|Tremor terrenal|Viaje giratorio|Volea|Zarcillo del aire')
fixed(3.0,'Aturdimiento de fuego estelar|Aturdimiento de intercepción|Aturdimiento de revancha|Aullido aterrorizador|Aura de miedo|Azote de escudo: silenciado|Bomba de bruma|Bramido|Calcetín roto|Clamor bramante|Clamor glacial|Deflagración de huevo|Desmayo|Despedazado mental|Despelleje mental|Destilador ectoplásmico|Diezmar|Disparo de conmoción mejorado|Efecto aturdidor de mazas|Efecto de pereza|Efecto molesto|Embate acometedor|Embelesamiento de mareas|Espiral mortal|Estandarte de batalla|Explosión de barril|Fango|Granizo|Guardia de Laze efecto|Intimidación|Irritar|Lanzamiento de hachas|Machaque terrenal|Piroclasma|Pisotón de kodo|Pisotón vil|Plantado|Puñetazo de Rhahk\'Zor|Rastro de babosa|Toque del Chocallamas|Tropiezo|Visión de locura|Vulnerable')
fixed(120.0,'Babosa enferma|Catalizador nocivo|Cólera de Thule|Detectar magia|Dominación mental|Encoger|Escalofrío hediondo|Espíritu Lunagarra|Fango negro|Infección volátil|Invocar a caballero a caballo|Invocar a espíritu estridador|Maldición de Hakkar|Maldición de Temeridad|Maldición de debilidad|Maldición de imbecilidad|Maldición de impotencia|Maldición de los Muertobosque|Maldición del Ojo|Maldición vudú|Maleficio de debilidad|Marca de Arlokk|Marca de las llamas|Marca del cazador|Posesión|Rendimiento de cristal|Saliva tóxica|Socavar|Toque de debilidad|Toque debilitador|Toque marchito|Trampa fétida|Veneno aterrador|Veneno intoxicante')
fixed(240.0,'Bicho mutante|Contagio de putrefacción|Maldición de espinas|Nube de la Peste')
fixed(45.0,'Bilis pútrida|Debilidad Arcana|Debilidad a la Escarcha|Debilidad a las Sombras|Debilidad de Fuego|Debilidad natural|Gapo de veneno|Latigazo de llamas|Nube de veneno|Refracción retorcida|Rompearmaduras|Sacudón de llamas|Toxina fangosa|Veneno mortal de parásito')
fixed(900.0,'Calor marchitante|Domesticar a escórpido acorazado|Domesticar a zancudo de llanura adulto|Domesticar acechador de pradera|Domesticar acechador sable de la noche|Domesticar aguilón|Domesticar correspuma|Domesticar estridador estrígido|Domesticar jabalí jaspeado feroz|Domesticar leopardo de la nieve|Domesticar rondador Tejemadera|Grito de guerra|Histeria ancestral|Llamas cauterizantes|Maldición de Tuten\'kash|Maldición de venganza|Maldición del Magram caído|Pavor ancestral')
fixed(25.0,'Demodesvío|Herida|Lluvia ácida|Pez ralentizante|Radiación venenosa')
fixed(1200.0,'Descomponer el alma|Dolencia Magenta|Elixir de los gigantes|Tetanus')
fixed(1800.0,'Disentería de babosa|Elixir superior Arcano|Erupción degenerativa|Espíritu divino|Fatiga afiebrada|Fortuna Lunar|Gusano babosa|Inmunidad|Intelecto Arcano|Maldición de las tribus|Marca de lo Salvaje|Mordidas degenerativas|Palabra Sagrada: entereza|Peste necrófaga|Podredumbre negra|Reavivación de alma|Sombra penetrante|Viruela silítida|¡Suerte del Festival!|Ánimo')
fixed(75.0,'Disparo de veneno|Marca de Blaumeux|Marca de Korth\'azz|Marca de Mograine|Marca de Zeliek|Parásito')
fixed(180.0,'Dolores convulsivos|Esencia de lo Rojo|Infección de sapobilis|Invocar caballero|Maldición de sanación|Manos cubiertas de musgo|Mordida infectada|Obsequio de Arthas|Peste de fiebre|Pies cubiertos de musgo|Pozo de Luz|Prec de Maldición del Corazón Agrio|Toque marchitado|Toxina letal|Veneno marchitante')
fixed(1.0,'Eliminar todos los grilletes|Embestida aturdidora|Embestida de jabalí|Tela de araña|Traslación|Vientos violentos')
fixed(7200.0,'Espíritu de Zandalar|Recobrar el llanto del cazadragones|[PH] Temporizador de cadáver de cristal')
fixed(21.0,'Fiebre decrépita|Marchitar')
fixed(90.0,'Florecer fungal|Peste oscura|Respiración de Sargeras')
fixed(40.0,'Fuego feérico|Fuego feérico (feral)|Peste|Veneno parasitante')
fixed(18.0,'Garrote|Lanzarse al desgarre|Maraña hierbal|Palabra de las Sombras: dolor')
fixed(7.0,'Golpe fantasmal|Movimiento de distracción|Remolino de tela de araña')
fixed(1.5,'Gélido')
fixed(2700.0,'Hongos Mirkfallon')
fixed(230.0,'Invocar a pupilo')
fixed(604800.0,'Invocar vid de Celebrian curada')
fixed(24.0,'Maldición de Agonía|Peste devoradora|Test maldición de Agonía')
fixed(14.0,'Maldición de la rata de la Peste|Veneno de aturdimiento mental III')
fixed(1.7,'Odio a cero')
fixed(50.0,'Polimorfia: cerdo|Polimorfia: tortuga|Polimorfia: vaca')
fixed(16.0,'Quemadura de alma')
fixed(11.0,'TWEEP')
fixed(55.0,'Windsor retira a su caballo DND')
DFUI_Libs.debuffs['Cono de frío']={[0]=8.0,}
return
end
if lang=="frFR" then
for _,name in ipairs({
  'Aspic',
  'Hanneton',
  'Chauve-souris de clocher',
  'Crapaud-bile',
  'Rat noir',
  'Chien de prairie brun',
  'Lapin en cage',
  'Mouton en cage',
  'Ecureuil en cage',
  'Crapaud en cage',
  'Chat',
  'Poulet',
  'Cléo',
  'Rat du Magma',
  'Vache',
  'Métamorphosé en vache',
  'Daim soigné',
  'Gazelle soignée',
  'Rat des profondeurs',
  'Daim',
  'Chien',
  'Effsee',
  'Rat des profondeurs ensorcelé',
  'Croc',
  'Faon',
  'Hanneton de feu',
  'Tout-doux',
  'Grenouille',
  'Gazelle',
  'Lièvre',
  'Cheval',
  'Crapaud énorme',
  'Daim infecté',
  'Ecureuil infecté',
  'Crapaud de la jungle',
  'Thermomètre de Krakle',
  'Dame',
  'Crabe de lave',
  'Mocassin d\'eau',
  'Souris',
  'M. Bigglesworth',
  'Grignote',
  'Noarm',
  'Vieille Blanchette',
  'Perroquet',
  'Métamorphosé en cochon',
  'Monstre déclencheur du trésor des pirates',
  'Insecte pestiféré',
  'Asticot pestiféré',
  'Rat pestiféré',
  'Termite des Maleterres',
  'Chien de prairie',
  'Lapin',
  'Bélier',
  'Rat',
  'Bélier',
  'Blatte',
  'Salome',
  'Banc de poisson',
  'Scorpion',
  'Métamorphosé en mouton',
  'Mouton',
  'Feu follet de Shen\'dralar',
  'Daim malade',
  'Gazelle malade',
  'Serpent',
  'Araignée',
  'Pointe',
  'Ecureuil',
  'Pourceau',
  'Cafard corrompu',
  'Rat corrompu',
  'Crapaud',
  'Métamorphosé en tortue',
  'Casse-pieds',
  'Voix d\'Elune',
  'Point de SPAWN (Seuls les MJ peuvent le voir)',
  'Feu follet',
}) do t.critters[name]=true end
t.totems={
  ["Totem de Purification des maladies"] = "spell_nature_diseasecleansingtotem",
  ["Totem élémentaire de terre"] = "spell_nature_earthelemental_totem",
  ["Totem de lien terrestre"] = "spell_nature_strengthofearthtotem02",
  ["Totem élémentaire de feu"] = "spell_fire_elemental_totem",
  ["Totem Nova de feu"] = "spell_fire_sealoffire",
  ["Totem de résistance au Feu"] = "spell_fireresistancetotem_01",
  ["Totem Langue de feu"] = "spell_nature_guardianward",
  ["Totem de résistance au Givre"] = "spell_frostresistancetotem_01",
  ["Totem de Grâce aérienne"] = "spell_nature_invisibilitytotem",
  ["Totem de Glèbe"] = "spell_nature_groundingtotem",
  ["Totem guérisseur"] = "Inv_spear_04",
  ["Totem de Magma"] = "spell_fire_selfdestruct",
  ["Totem Fontaine de mana"] = "spell_nature_manaregentotem",
  ["Totem de Vague de mana"] = "spell_frost_summonwaterelemental",
  ["Totem de résistance à la Nature"] = "spell_nature_natureresistancetotem",
  ["Totem de Purification du poison"] = "spell_nature_poisoncleansingtotem",
  ["Totem incendiaire"] = "spell_fire_searingtotem",
  ["Totem Sentinelle"] = "spell_nature_removecurse",
  ["Totem de Griffes de pierre"] = "spell_nature_stoneclawtotem",
  ["Totem de Peau de pierre"] = "spell_nature_stoneskintotem",
  ["Totem de Force de la Terre"] = "spell_nature_earthbindtotem",
  ["Totem de courroux"] = "spell_fire_totemofwrath",
  ["Totem de Séisme"] = "spell_nature_tremortotem",
  ["Totem Furie-des-vents"] = "spell_nature_windfury",
  ["Totem de Mur des vents"] = "spell_nature_earthbind",
  ["Totem de courroux de l'air"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "Rupture",
  ["Kidney Shot"] = "Aiguillon perfide",
  ["Rend"] = "Pourfendre",
  ["Shadow Word: Pain"] = "Mot de l'ombre : Douleur",
  ["Demoralizing Shout"] = "Cri démoralisant",
  ["Frostbolt"] = "Eclair de givre",
  ["Gouge"] = "Suriner",
}
DFUI_Libs.spells={
  ['Accomplissement véritable']=cast(500,'Spell_Shadow_Charm'),
  ['Acide corrosif']=cast(1500,'Spell_Nature_Acid_01'),
  ['Acide d\'Hakkar']=cast(1000,'Spell_Nature_Acid_01'),
  ['Agrandir']=cast(2000,'Spell_Nature_Strength'),
  ['Amollir']=cast(1500,'Ability_Creature_Poison_03'),
  ['Apaiser les animaux']=cast(1500,'Ability_Hunter_BeastSoothe'),
  ['Appel de Thund']=cast(1500,'Spell_Frost_Wisp'),
  ['Appel du Vide']=cast(3000,'Spell_Shadow_DeathCoil'),
  ['Appât de Miblon']=cast(2000,'INV_Misc_Food_50'),
  ['Armure des éléments']=cast(1000,'Spell_Frost_Frost'),
  ['Asservir démon']=cast(3000,'Spell_Shadow_EnslaveDemon'),
  ['Atténuateur en phase']=cast(2000,'Spell_Holy_SearingLight'),
  ['Balayage de ver']=cast(1000,'INV_Misc_MonsterScales_05'),
  ['Balayer']=cast(1500,'Spell_Nature_Thorns'),
  ['Barrage tourbillonnant']=cast(1500,'INV_Spear_05'),
  ['Bave toxique']=cast(500,'Spell_Nature_CorrosiveBreath'),
  ['Berceuse enchantée']=cast(1000,'Spell_Shadow_SoothingKiss'),
  ['Bière-massue de Kreeg']=cast(1000,'INV_Drink_05'),
  ['Bloqué']=cast(10000,'Spell_Shadow_Teleport'),
  ['Bombe de gaz']=cast(1000,'INV_Misc_Ammo_Bullet_01'),
  ['Bombe du Syndicat']=cast(3000,'Spell_Shadow_MindBomb'),
  ['Bonhomme de neige']=cast(1500,'INV_Ammo_Snowball'),
  ['Boomerang de Linken']=cast(500,'INV_Weapon_ShortBlade_10'),
  ['Bouffée de maladie']=cast(1500,'Spell_Nature_EarthBind'),
  ['Boule de feu']=cast(3500,'Spell_Fire_FlameBolt'),
  ['Bourbier']=cast(1000,'Spell_Nature_StrangleVines'),
  ['Brûlure d\'âmes']=cast(4000,'Ability_Racial_Cannibalize'),
  ['Brûlure de givre']=cast(2000,'Spell_Frost_ChillingBlast'),
  ['Bâton de commandement de Sniffetarin']=cast(1500,'Spell_Shadow_LifeDrain'),
  ['Bénédiction de Shahram']=cast(1000,'Spell_Holy_LayOnHands'),
  ['Canon à flammes']=cast(1500,'Spell_Fire_FlameBolt'),
  ['Cascade de roses']=cast(500,'INV_Misc_Dust_04'),
  ['Champignon de Mirkfallon']=cast(3000,'Spell_Holy_HarmUndeadAura'),
  ['Chaîne d\'éclairs']=cast(2500,'Spell_Nature_ChainLightning'),
  ['Chaînes de glace']=cast(1300,'Spell_Frost_ChainsOfIce'),
  ['Choc martial']=cast(500,'Ability_WarStomp'),
  ['Collecte de vie']=cast(1000,'Spell_Shadow_Requiem'),
  ['Colère divine']=cast(2000,'Spell_Holy_Excorcism'),
  ['Compétence des Réprouvés']=cast(2500,'Spell_Shadow_AntiShadow'),
  ['Contresort du Dieu maléfique']=cast(300000,'Temp'),
  ['Corruption']=cast(2000,'Spell_Shadow_AbominationExplosion'),
  ['Crachat empoisonné']=cast(2000,'Spell_Nature_CorrosiveBreath'),
  ['Craquement de flammes']=cast(2500,'Spell_Fire_Fire'),
  ['Crinière acérée']=cast(1000,'Spell_Nature_Thorns'),
  ['Crochetage']=cast(5000,'Spell_Nature_MoonKey'),
  ['Création d\'un lanceur de chapelet de comètes']=cast(2000,'INV_Misc_EngGizmos_03'),
  ['Création d\'un lanceur de fusées de feu d\'artifice']=cast(2000,'INV_Musket_04'),
  ['Créer Totems de Witherbark']=cast(2000,'Spell_Lightning_LightningBolt01'),
  ['Créer un Déchiqueteur']=cast(1000,'INV_Misc_Gear_01'),
  ['Créer un Parchemin']=cast(5000,'INV_Scroll_05'),
  ['Créer un sapta']=cast(3000,'INV_Misc_Food_09'),
  ['Cueillette']=cast(5000,'Spell_Nature_NatureTouchGrow'),
  ['Cuisine de Macaron']=cast(2000,'Spell_Holy_Heal'),
  ['Cure de Tharnariun 1']=cast(750,'Spell_Nature_RemoveDisease'),
  ['Dard empoisonné']=cast(2000,'INV_Misc_MonsterTail_03'),
  ['Delete Me']=cast(4000,'INV_Scroll_02'),
  ['Dissipation']=cast(1000,'Spell_Holy_DispelMagic'),
  ['Dissipation du poison']=cast(2000,'Spell_Holy_Purify'),
  ['Dissipation supérieure']=cast(4000,'Spell_Arcane_StarFire'),
  ['Domination']=cast(1000,'Spell_Shadow_ShadowWordDominate'),
  ['Don du Xavian']=cast(5000,'Spell_Holy_FlashHeal'),
  ['Don d’Arugal']=cast(2500,'Spell_Shadow_ChillTouch'),
  ['Double vue']=cast(2000,'Spell_Nature_FarSight'),
  ['Douce surprise']=cast(1000,'INV_ValentinesChocolate03'),
  ['Douleur intense']=cast(1000,'Spell_Shadow_ShadowWordPain'),
  ['Drain d’esclave']=cast(1000,'Spell_Shadow_ChillTouch'),
  ['Drain d’âme']=cast(2000,'Spell_Shadow_LifeDrain02'),
  ['Drapeau de Kadrak']=cast(2000,'INV_Banner_03'),
  ['Décoction instable']=cast(3000,'Spell_Fire_Incinerate'),
  ['Dégénérescence mentale']=cast(2000,'Spell_Shadow_MindRot'),
  ['Délice au lait']=cast(1000,'INV_ValentinesChocolate01'),
  ['Dépeçage']=cast(2000,'INV_Misc_Pelt_Wolf_01'),
  ['Désarmement de piège']=cast(2000,'Spell_Shadow_GrimWard'),
  ['Désenchanter']=cast(3000,'Spell_Holy_RemoveCurse'),
  ['Désir noir']=cast(1000,'INV_ValentinesChocolate04'),
  ['Déverrouillage de Khadgar']=cast(10000,'INV_Misc_Key_14'),
  ['Déverrouillage d’Ashcrombe']=cast(4000,'Spell_Nature_MoonKey'),
  ['Eclair de feu']=cast(2000,'Spell_Fire_FireBolt'),
  ['Eclair de givre']=cast(3000,'Spell_Frost_FrostBolt02'),
  ['Eclair de radiation']=cast(3000,'Spell_Shadow_CorpseExplode'),
  ['Eclair de tempête']=cast(1000,'INV_Hammer_01'),
  ['Eclair des arcanes']=cast(1000,'Spell_Arcane_StarFire'),
  ['Eclair des arcanes chargé']=cast(7000,'Spell_Arcane_StarFire'),
  ['Eclairs en série']=cast(1800,'Spell_Nature_ChainLightning'),
  ['Eclats d\'os']=cast(500,'Spell_Shadow_ScourgeBuild'),
  ['Ecu de vindicte']=cast(1000,'INV_Shield_19'),
  ['Editor Test Spell']=cast(250,'Temp'),
  ['Effet d\'invocation']=cast(5000,'Spell_Shadow_AnimateDead'),
  ['Effet de la poudre de renne']=cast(8000,'Temp'),
  ['Effrayer une bête']=cast(1500,'Ability_Druid_Cower'),
  ['Elémentaire de terre']=cast(3000,'Ability_Temp'),
  ['Elémentaires de Sarilus']=cast(3000,'Spell_Shadow_RaiseDead'),
  ['Emprise']=cast(2000,'Spell_Shadow_ShadowWordDominate'),
  ['Enchanter les Annales de Darrowshire']=cast(3500,'Temp'),
  ['Enchaînement']=cast(2500,'Ability_Warrior_Cleave'),
  ['Entraves des morts-vivants']=cast(1500,'Spell_Nature_Slow'),
  ['Esprit ancestral']=cast(10000,'Spell_Nature_Regenerate'),
  ['Esprit pestiféré']=cast(4000,'Spell_Shadow_CallofBone'),
  ['Essaim des moissons']=cast(3000,'Spell_Holy_Dizzy'),
  ['Etreinte de la veuve']=cast(500,'Spell_Arcane_Blink'),
  ['Explosion des arcanes']=cast(1500,'Spell_Nature_WispSplode'),
  ['Explosion féerique']=cast(1500,'Spell_Fire_FireBolt'),
  ['Explosion télécommandée']=cast(1000,'INV_Misc_StoneTablet_04'),
  ['Faible Eclair de givre']=cast(2200,'Spell_Frost_FrostBolt02'),
  ['Faiblesse']=cast(3000,'Spell_Shadow_Cripple'),
  ['Familier renforcé']=cast(500,'Spell_Shadow_DeathPact'),
  ['Feu stellaire']=cast(3500,'Spell_Arcane_StarFire'),
  ['Fièvre collective']=cast(1000,'Spell_Shadow_DarkSummoning'),
  ['Flamme vertueuse activée']=cast(4000,'Spell_Holy_InnerFire'),
  ['Flammes du chaos']=cast(1000,'Spell_Fire_WindsofWoe'),
  ['Flammes sacrées']=cast(3500,'Spell_Holy_SearingLight'),
  ['Flèche noire']=cast(2000,'Ability_TheBlackArrow'),
  ['Flétrissement']=cast(1500,'Spell_Nature_NullifyDisease'),
  ['Fondant aux myrtilles']=cast(1000,'INV_ValentinesChocolate02'),
  ['Fonte de minerai']=cast(1500,'Spell_Fire_SelfDestruct'),
  ['Force d\'Arko\'narin']=cast(4000,'Spell_Nature_AstralRecal'),
  ['Force de Frostmane']=cast(1000,'Spell_Nature_UndyingStrength'),
  ['Force des âges']=cast(2000,'Spell_Shadow_Requiem'),
  ['Forger Poing de Verigan']=cast(600,'Spell_Holy_RighteousFury'),
  ['Forme de Hibou']=cast(5000,'Spell_Nature_RavenForm'),
  ['Forme de furbolg']=cast(2000,'INV_Misc_MonsterClaw_04'),
  ['Forme de traquelune (pas invisible)']=cast(1000,'Ability_Hibernation'),
  ['Foudre en boule']=cast(1000,'Spell_Lightning_LightningBolt01'),
  ['Fouir']=cast(1000,'Ability_Vanish'),
  ['Fracas de vagues']=cast(2000,'Spell_Frost_FrostNova'),
  ['Frappe de la Gargouille']=cast(1500,'Spell_Shadow_ShadowBolt'),
  ['Frappe des ailes']=cast(1000,'INV_Misc_MonsterScales_14'),
  ['Fureur élémentaire']=cast(1000,'Spell_Fire_FireArmor'),
  ['Furie sanguinaire rapide']=cast(2000,'Spell_Nature_BloodLust'),
  ['Gardien marcheur du Vide']=cast(3000,'Spell_Shadow_SummonVoidWalker'),
  ['Gardiens d’Ilkrud']=cast(5000,'Spell_Shadow_SummonVoidWalker'),
  ['Gel']=cast(4000,'Spell_Frost_Glacier'),
  ['Geler sur place']=cast(2500,'Spell_Frost_Glacier'),
  ['Gelée putride']=cast(2000,'Spell_Shadow_CreepingPlague'),
  ['Geyser massif']=cast(1500,'Spell_Frost_SummonWaterElemental'),
  ['Glacial']=cast(1500,'Spell_Frost_FrostBolt02'),
  ['Grand balayage']=cast(4000,'Ability_Whirlwind'),
  ['Gui']=cast(1000,'INV_Misc_Branch_01'),
  ['Guérison des maladies']=cast(2500,'Spell_Holy_NullifyDisease'),
  ['Guérison ténébreuse']=cast(3500,'Spell_Shadow_ChillTouch'),
  ['Heurtoir']=cast(1500,'Ability_Warrior_DecisiveStrike'),
  ['Hurlement de terreur']=cast(2000,'Spell_Shadow_DeathScream'),
  ['Identifier la progéniture']=cast(10000,'Spell_Lightning_LightningBolt01'),
  ['Invisibilité inférieure']=cast(3000,'Spell_Magic_LesserInvisibilty'),
  ['Invitation lunaire']=cast(5000,'Spell_Arcane_TeleportMoonglade'),
  ['Invocation d\'Ar\'lia']=cast(2500,'Spell_Nature_GroundingTotem'),
  ['Invocation d\'Echeyakee']=cast(500,'Spell_Shadow_LifeDrain'),
  ['Invocation d\'un char d\'assaut qiraji bleu']=cast(3000,'INV_Misc_QirajiCrystal_04'),
  ['Invocation d\'un char d\'assaut qiraji jaune']=cast(3000,'INV_Misc_QirajiCrystal_01'),
  ['Invocation d\'un char d\'assaut qiraji noir']=cast(3000,'INV_Misc_QirajiCrystal_05'),
  ['Invocation d\'un char d\'assaut qiraji rouge']=cast(3000,'INV_Misc_QirajiCrystal_02'),
  ['Invocation d\'un char d\'assaut qiraji vert']=cast(3000,'INV_Misc_QirajiCrystal_03'),
  ['Invocation d\'un chasseur corrompu']=cast(10000,'Spell_Shadow_SummonFelHunter'),
  ['Invocation d\'un chasseur corrompu Witherbark']=cast(3000,'Spell_Shadow_SummonFelHunter'),
  ['Invocation d\'un chaton commun']=cast(2000,'INV_Box_PetCarrier_01'),
  ['Invocation d\'un cyclonien']=cast(10000,'Spell_Nature_EarthBind'),
  ['Invocation d\'un destrier de l\'effroi']=cast(3000,'Ability_Mount_Dreadsteed'),
  ['Invocation d\'un diablotin']=cast(10000,'Spell_Shadow_SummonImp'),
  ['Invocation d\'un esprit du marais']=cast(1500,'Spell_Nature_AbolishMagic'),
  ['Invocation d\'un exhalombre']=cast(5000,'Spell_Shadow_RaiseDead'),
  ['Invocation d\'un golem télécommandé']=cast(3000,'Ability_Repair'),
  ['Invocation d\'un gryphon']=cast(3000,'Ability_BullRush'),
  ['Invocation d\'un marcheur du Vide']=cast(10000,'Spell_Shadow_SummonVoidWalker'),
  ['Invocation d\'un ravageur magram']=cast(4000,'Spell_Shadow_RaiseDead'),
  ['Invocation d\'un rejeton de Bael\'Gar']=cast(4000,'Spell_Fire_LavaSpawn'),
  ['Invocation d\'un robot d\'alarme']=cast(250,'INV_Gizmo_08'),
  ['Invocation d\'un scarabée putride']=cast(2000,'Spell_Shadow_CarrionSwarm'),
  ['Invocation d\'un serviteur de Tervosh']=cast(4000,'Spell_Frost_Wisp'),
  ['Invocation d\'un spectre du syndicat']=cast(1000,'Spell_Shadow_Twilight'),
  ['Invocation d\'un squelette fragile']=cast(10000,'Spell_Shadow_RaiseDead'),
  ['Invocation d\'un sylvain']=cast(3000,'Spell_Nature_ProtectionformNature'),
  ['Invocation d\'un écureuil Sniffetarin']=cast(2000,'Spell_Nature_ProtectionformNature'),
  ['Invocation d\'un élémentaire d\'eau']=cast(2000,'Spell_Shadow_SealOfKings'),
  ['Invocation d\'une gargouille Aile-de-roc']=cast(10000,'Spell_Shadow_UnsummonBuilding'),
  ['Invocation d\'une succube']=cast(10000,'Spell_Shadow_SummonSuccubus'),
  ['Invocation d\'une vipère']=cast(1500,'Spell_Nature_ResistMagic'),
  ['Invocation de Ragnaros']=cast(10000,'Spell_Fire_LavaSpawn'),
  ['Invocation de bombe des gobelins']=cast(250,'Ability_Repair'),
  ['Invocation de bâton magique']=cast(2000,'INV_Staff_26'),
  ['Invocation de destrier']=cast(3000,'Ability_Mount_Charger'),
  ['Invocation de marcheur du néant']=cast(4000,'Spell_Shadow_GatherShadows'),
  ['Invocation de minuscules parasites Pétale-de-sang']=cast(2000,'Spell_Shadow_DarkSummoning'),
  ['Invocation de tréants alliés']=cast(1500,'Spell_Nature_ForceOfNature'),
  ['Invocation d’un faux PNJ']=cast(20000,'Spell_Shadow_UnsummonBuilding'),
  ['Jet de torche']=cast(1000,'Spell_Fire_Flare'),
  ['Jet d’acide']=cast(1000,'INV_Drink_06'),
  ['Kev']=cast(3000,'Spell_Fire_FireBolt'),
  ['Kit d\'entretien mécanique']=cast(2000,'INV_Gizmo_03'),
  ['Kodo de monte']=cast(3000,'INV_Misc_Head_Tauren_02'),
  ['Lancement de torche']=cast(3000,'Spell_Fire_Fireball02'),
  ['Lancer de Hache']=cast(1000,'INV_Axe_08'),
  ['Le Brave reprend sa forme de poulet']=cast(1000,'Ability_Racial_BearForm'),
  ['Lianes avides']=cast(1000,'Spell_Nature_Earthquake'),
  ['Liens partagés']=cast(1500,'Spell_Shadow_UnsummonBuilding'),
  ['Limace des ténèbres']=cast(5000,'Spell_Shadow_CreepingPlague'),
  ['Limace noire']=cast(3000,'Spell_Shadow_CallofBone'),
  ['Lit de mort']=cast(2000,'Spell_Shadow_Twilight'),
  ['Longue-vue']=cast(1000,'Ability_TownWatch'),
  ['Lucioles']=cast(2000,'Spell_Nature_FaerieFire'),
  ['Lumière sacrée']=cast(2500,'Spell_Holy_HolyBolt'),
  ['Léthargie druidique']=cast(2500,'Spell_Nature_Sleep'),
  ['Léthargie profonde']=cast(1000,'Spell_Shadow_Cripple'),
  ['Mains violettes']=cast(4000,'Spell_Shadow_SiphonMana'),
  ['Malédiction d\'Hakkar']=cast(2500,'Spell_Shadow_GatherShadows'),
  ['Malédiction de Brandefeu']=cast(2000,'Ability_Creature_Cursed_03'),
  ['Malédiction de Thule']=cast(2000,'Spell_Shadow_ShadowPact'),
  ['Malédiction des Magram défunts']=cast(2000,'Spell_Shadow_UnholyFrenzy'),
  ['Malédiction des Mort-bois']=cast(2000,'Spell_Shadow_GatherShadows'),
  ['Malédiction du Sang']=cast(2000,'Spell_Shadow_RitualOfSacrifice'),
  ['Maléfice']=cast(2000,'Spell_Nature_Polymorph'),
  ['Manifestation des esprits']=cast(5000,'Spell_Totem_WardOfDraining'),
  ['Marteau de courroux']=cast(1000,'Ability_ThunderClap'),
  ['Masse suintante']=cast(1000,'Spell_Nature_CorrosiveBreath'),
  ['Mauvais oeil']=cast(1500,'Spell_Shadow_Charm'),
  ['Maître de l\'évasion']=cast(500,'Ability_Rogue_Trip'),
  ['Mille lames']=cast(250,'INV-Sword_53'),
  ['Minage']=cast(3200,'Trade_Mining'),
  ['Mini-canon']=cast(100,'INV_Musket_04'),
  ['Mitrailleuse']=cast(500,'Ability_Marksmanship'),
  ['Modifier le comportement']=cast(2000,'INV_Gizmo_01'),
  ['Monture chromatique']=cast(3000,'INV_Misc_Head_Dragon_Black'),
  ['Morsure d\'âme']=cast(2000,'Spell_Shadow_SiphonMana'),
  ['Mort & décomposition']=cast(2000,'Spell_Shadow_DeathAndDecay'),
  ['Mouton explosif']=cast(2000,'Ability_Repair'),
  ['Mât du solstice d\'été']=cast(10000,'Spell_Shadow_Twilight'),
  ['Mélange les Limons']=cast(500,'INV_Potion_12'),
  ['Métal en fusion']=cast(2000,'Spell_Fire_Fireball'),
  ['Métamorphose']=cast(1500,'Spell_Nature_Polymorph'),
  ['Métamorphose : tortue']=cast(1500,'Ability_Hunter_Pet_Turtle'),
  ['Métamorphose : vache']=cast(1500,'Spell_Nature_Polymorph_Cow'),
  ['Narain !']=cast(3000,'INV_Misc_Head_Gnome_01'),
  ['Nova de l\'ombre II']=cast(3000,'Spell_Shadow_ShadeTrueSight'),
  ['Nuage d\'éclairs']=cast(3000,'Spell_Nature_CallStorm'),
  ['Nuage de poussière']=cast(1500,'Ability_Hibernation'),
  ['Nuage empoisonné']=cast(1000,'Spell_Nature_Regenerate'),
  ['Nuée de sauterelles']=cast(3000,'Spell_Nature_InsectSwarm'),
  ['Oeil de Ryson']=cast(1000,'Ability_Hunter_EagleEye'),
  ['Oeil de la bête']=cast(2000,'Ability_EyeOfTheOwl'),
  ['Oeil de poisson aquadynamique']=cast(5000,'INV_Misc_Spyglass_01'),
  ['Onde de choc']=cast(2000,'Ability_Whirlwind'),
  ['Peau de pierre']=cast(6000,'Spell_Nature_EnchantArmor'),
  ['Peste fièvreuse']=cast(4500,'Spell_Nature_NullifyDisease'),
  ['Petit pain grillé']=cast(1000,'INV_Misc_Food_11'),
  ['Peur']=cast(1500,'Spell_Shadow_Possession'),
  ['Peur (NYI)']=cast(3000,'Spell_Shadow_Possession'),
  ['Placer le brouillard toxique']=cast(3000,'INV_Cask_01'),
  ['Planter des Haricots magiques']=cast(2000,'INV_Misc_Food_Wheat_02'),
  ['Pluie d\'acide']=cast(2000,'Spell_Nature_Acid_01'),
  ['Pluie de feu']=cast(3000,'Spell_Shadow_RainOfFire'),
  ['Poing de Shahram']=cast(1000,'Ability_Whirlwind'),
  ['Poing de force']=cast(1000,'INV_Gauntlets_31'),
  ['Points d\'honneur +2388']=cast(1000,'INV_BannerPVP_02'),
  ['Poison affaiblissant']=cast(3000,'Ability_PoisonSting'),
  ['Poison douloureux']=cast(3000,'INV_Misc_Herb_16'),
  ['Port de l\'ombre']=cast(250,'Spell_Shadow_AntiShadow'),
  ['Portail : Orgrimmar']=cast(10000,'Spell_Arcane_PortalOrgrimmar'),
  ['Portail : Stormwind']=cast(10000,'Spell_Arcane_PortalStormWind'),
  ['Portail : Thunder Bluff']=cast(10000,'Spell_Arcane_PortalThunderBluff'),
  ['Portail de l\'ombre']=cast(1000,'Spell_Shadow_SealOfKings'),
  ['Portail du Bouclier balafré']=cast(1500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Portail démoniaque']=cast(500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Prière d\'Elune']=cast(1000,'Spell_Holy_Resurrection'),
  ['Prière de soins']=cast(3000,'Spell_Holy_PrayerOfHealing02'),
  ['Présence de la mort']=cast(1000,'Spell_Shadow_ShadeTrueSight'),
  ['Psychométrie']=cast(5000,'Spell_Holy_Restoration'),
  ['Puissance de Ragnaros']=cast(500,'Spell_Fire_SelfDestruct'),
  ['Puissance de Shahram']=cast(1000,'Spell_Nature_WispSplode'),
  ['Puissants sels odorants']=cast(2000,'INV_Misc_Ammo_Gunpowder_01'),
  ['Puits de lumière']=cast(1500,'Spell_Holy_SummonLightwell'),
  ['Purifier et placer la nourriture']=cast(5000,'INV_Misc_Bowl_01'),
  ['Quête - Invocation d\'un Tréant']=cast(3000,'Spell_Nature_NatureTouchGrow'),
  ['Quête - Visuel d\'invocation du héros troll']=cast(30000,'Temp'),
  ['Rafale de flammes']=cast(2200,'Spell_Fire_Fireball'),
  ['Rage hurlante']=cast(5000,'Ability_BullRush'),
  ['Ragnaros (émergé)']=cast(2900,'Spell_Fire_LavaSpawn'),
  ['Ranimer le Rat fouisseur']=cast(3000,'Spell_Holy_Resurrection'),
  ['Ranimer un Scarabée mort-vivant']=cast(1000,'Spell_Shadow_Contagion'),
  ['Rapetisser']=cast(3000,'Spell_Shadow_AntiShadow'),
  ['Rappel astral']=cast(10000,'Spell_Nature_AstralRecal'),
  ['Rayon de l\'Oeil']=cast(2000,'Spell_Nature_CallStorm'),
  ['Regard de cristal']=cast(2000,'Ability_GolemThunderClap'),
  ['Relâche le Limon corrompu']=cast(5000,'INV_Potion_19'),
  ['Remède contre la lèpre !']=cast(2000,'Spell_Holy_FlashHeal'),
  ['Renaissance']=cast(2000,'Spell_Nature_Reincarnation'),
  ['Renvoi des morts-vivants']=cast(1500,'Spell_Holy_TurnUndead'),
  ['Renvoyer le familier']=cast(5000,'Spell_Nature_SpiritWolf'),
  ['Respiration']=cast(5000,'Spell_Fire_Fire'),
  ['Ressusciter le familier']=cast(10000,'Ability_Hunter_BeastSoothe'),
  ['Restauration des ténèbres']=cast(2000,'Ability_Hunter_MendPet'),
  ['Rhum doux de Rumsey']=cast(1000,'INV_Drink_08'),
  ['Rituel d\'invocation']=cast(5000,'Spell_Shadow_Twilight'),
  ['Rituel de malédiction']=cast(10000,'Spell_Shadow_AntiMagicShell'),
  ['Rocher']=cast(2000,'Ability_Throw'),
  ['Roi des Gordok']=cast(1000,'INV_Crown_02'),
  ['Rugissement glacial']=cast(1000,'Spell_Frost_FrostNova'),
  ['Rugissement puissant']=cast(1500,'Spell_Fire_Fire'),
  ['Régler']=cast(7000,'INV_Gizmo_02'),
  ['Régénération sauvage']=cast(3000,'Spell_Nature_Rejuvenation'),
  ['Résurrection de Gangretrombe']=cast(3000,'Spell_Totem_WardOfDraining'),
  ['Résurrection de Pierre d\'âme']=cast(3000,'Spell_Shadow_SoulGem'),
  ['Résurrection écarlate']=cast(2000,'Spell_Holy_Resurrection'),
  ['Rétablissement']=cast(2000,'Spell_Nature_ResistNature'),
  ['Réveiller le Garde de la Banque']=cast(5000,'Spell_Nature_Earthquake'),
  ['S\'morc grillé']=cast(1000,'INV_SummerFest_Smorc'),
  ['Sabre-de-givre de Berceau-de-l\'Hiver']=cast(3000,'Ability_Mount_PinkTiger'),
  ['Sacrifice']=cast(1000,'Spell_Holy_DivineIntervention'),
  ['Salve de guérison']=cast(2500,'Spell_Nature_HealingWaveGreater'),
  ['Saoul - Effet Visuel d\'Incantation canalisée']=cast(3000,'Spell_Nature_Cyclone'),
  ['Sarments']=cast(1500,'Spell_Nature_StrangleVines'),
  ['Saucisse du solstice d\'été']=cast(1000,'INV_Misc_Food_53'),
  ['Scarabées des cryptes']=cast(1500,'Spell_Shadow_CarrionSwarm'),
  ['Sensibilité au Feu']=cast(5000,'INV_Misc_QirajiCrystal_02'),
  ['Sensibilité au Givre']=cast(5000,'INV_Misc_QirajiCrystal_04'),
  ['Sensibilité aux Arcanes']=cast(5000,'INV_Misc_QirajiCrystal_01'),
  ['Sensibilité à l\'Ombre']=cast(5000,'INV_Misc_QirajiCrystal_05'),
  ['Sensibilité à la Nature']=cast(5000,'INV_Misc_QirajiCrystal_03'),
  ['Servants de Malathrom']=cast(1000,'Spell_Shadow_CorpseExplode'),
  ['Serviteur de Morganth']=cast(2500,'Spell_Totem_WardOfDraining'),
  ['Soin de Tharnariun']=cast(500,'Spell_Nature_MagicImmunity'),
  ['Soins']=cast(3000,'Spell_Holy_Heal02'),
  ['Soins de masse']=cast(1000,'Spell_Holy_GreaterHeal'),
  ['Soins exceptionnels']=cast(4000,'Spell_Holy_Heal'),
  ['Soins inférieurs']=cast(2500,'Spell_Holy_LesserHeal'),
  ['Souffle de Sargeras']=cast(2000,'Spell_Shadow_Metamorphosis'),
  ['Souffle de givre']=cast(250,'Spell_Frost_FrostNova'),
  ['Souffle de sable']=cast(2000,'Spell_Fire_WindsofWoe'),
  ['Souffle foudroyant']=cast(3200,'Spell_Nature_Lightning'),
  ['Séduction']=cast(1500,'Spell_Shadow_MindSteal'),
  ['Tarte au sureau']=cast(1000,'INV_Misc_Food_10'),
  ['Tir de canon']=cast(1000,'Spell_Fire_FireBolt02'),
  ['Tir du Canon des mers du sud']=cast(5000,'Spell_Fire_FireBolt02'),
  ['Tombeau de glace']=cast(1500,'Spell_Frost_Glacier'),
  ['Tortue de monte']=cast(3000,'Ability_Hunter_Pet_Turtle'),
  ['Totem de Poignée de terre']=cast(500,'Spell_Nature_NatureTouchDecay'),
  ['Totem de foudre']=cast(500,'Spell_Nature_Lightning'),
  ['Toucher de Ravenclaw']=cast(1500,'Spell_Shadow_Requiem'),
  ['Toucher guérisseur']=cast(3500,'Spell_Nature_HealingTouch'),
  ['Toxine de Limace']=cast(2000,'Spell_Nature_Regenerate'),
  ['Toxine instantanée']=cast(3000,'INV_Potion_19'),
  ['Toxine mortelle']=cast(3000,'Spell_Nature_CorrosiveBreath'),
  ['Trait de l\'ombre (échec)']=cast(2000,'Spell_Shadow_ShadowBolt'),
  ['Trait de magma']=cast(1000,'Spell_Fire_FlameShock'),
  ['Transfert d\'ombre']=cast(500,'Spell_Shadow_DetectLesserInvisibility'),
  ['Transi(e) d\'amour']=cast(1000,'INV_Ammo_Arrow_02'),
  ['Tremblement psychique']=cast(2000,'Spell_Nature_Earthquake'),
  ['Trou de temps']=cast(2000,'Spell_Arcane_PortalOrgrimmar'),
  ['Téléportation : Darnassus']=cast(10000,'Spell_Arcane_TeleportDarnassus'),
  ['Téléportation : Ironforge']=cast(10000,'Spell_Arcane_TeleportIronForge'),
  ['Téléportation : Orgrimmar']=cast(10000,'Spell_Arcane_TeleportOrgrimmar'),
  ['Téléportation : Reflet-de-Lune']=cast(10000,'Spell_Arcane_TeleportMoonglade'),
  ['Téléportation : Stormwind']=cast(10000,'Spell_Arcane_TeleportStormWind'),
  ['Téléportation : Thunder Bluff']=cast(10000,'Spell_Arcane_TeleportThunderBluff'),
  ['Téléportation : Undercity']=cast(10000,'Spell_Arcane_TeleportUnderCity'),
  ['Téléportation à partir de la Tour d\'Azshara']=cast(1000,'Spell_Nature_EarthBind'),
  ['Téléporte à la Tour d\'Azshara']=cast(1000,'Spell_Nature_AstralRecalGroup'),
  ['Vague de soins']=cast(3000,'Spell_Nature_MagicImmunity'),
  ['Vague de soins d\'Antu\'sul']=cast(1000,'Spell_Holy_Heal02'),
  ['Vague de soins inférieurs']=cast(1500,'Spell_Nature_HealingWaveLesser'),
  ['Varicelle de silithide']=cast(2000,'Spell_Nature_NullifyDisease'),
  ['Venin de rampant']=cast(2000,'Spell_Nature_NullifyPoison'),
  ['Vents brûlants']=cast(1000,'Spell_Nature_Cyclone'),
  ['Visuel Soins (DND)']=cast(3500,'Spell_Holy_Heal'),
  ['Visuel de création d\'objet (DND)']=cast(5000,'Spell_Shadow_SoulGem'),
  ['Visée']=cast(3000,'INV_Spear_07'),
  ['Voile de l\'ombre']=cast(1500,'Spell_Shadow_GatherShadows'),
  ['Volonté de Shahram']=cast(1000,'Spell_Holy_MindVision'),
  ['Vortex de mana']=cast(2000,'Spell_Shadow_DarkRitual'),
}
batch(5000,'Temp','Activation des défenses|Bâton clé de Uldaman|Capture des termites|Choc colossal|Clé de la cage de la panthère|Collecter les oeufs de silithide|Combinaison de torche|Cristal de résonite enchanté|Dresser un pilier|Déplace une faille  temporelle|Déverrouillage|Déverrouiller le Pied de Maury|Effet Rituel d\'invocation|Focalisation|Gemme du serpent|Graine de Gaea enchantée|Graines de plante|Grande charge d\'hydroglycérine|Incinération|Inondation|Insuffler l\'esprit du seigneur Valthalak DND|Invocation d\'un Palefroi corrompu Furis TEST DND|Invocation d\'un destrier de l\'effroi xorothien|Invocation d\'un démon de l\'Orbe|Invocation de Dagun|Main d\'Iruxos|Mot de dégel|Nettoyer la boule puante|Ouverture|Ouverture - pas de texte|Ouverture de la Boîte à lettres de Stratholme|Ouverture de la Cage|Ouverture de la porte barrée|Ouverture du Coffre de scarabées|Ouverture du Coffre de scarabées supérieur|Ouverture du Coffre secret|Ouverture du Tonneau de termites|Ouverture du coffre|Ouverture du coffre blindé|Ouverture du coffre de Benedict|Ouverture du coffre sombre|Ouverture du coffre à butin|Ouverture du coffret à reliques|Ouvre le coffre|Ouvrerture du coffre|Passe-partout en arcanite|Passe-partout en argent|Passe-partout en or|Passe-partout en vrai-argent|Petite charge d\'hydroglycérine|Pioche démoniaque|Place la Balise d\'Ichman|Place la Balise de Guse|Place la Balise de Jeztor|Place la Balise de Mulverick|Place la Balise de Ryson|Place la Balise de Slidore|Place la Balise de Vipore|Placer un pendentif|Planter la Tête de Gor\'tesh|Plume de raptor|Portail de Goldshire|Poudre d\'incendia|Puissante charge d\'hydroglycérine|Remplir fiole|Rune d\'ouverture|Résurrection personnelle|Réveille l\'Ecorcheur d\'âmes|Transe divinatoire|Trouver le Fragment de la relique|Vol à la tire (PT)|[PH] Activateur de l\'arc-boutant')
batch(2000,'Spell_Shadow_CurseOfMannoroth','Affaiblir|Malédiction des Tribus')
batch(3000,'Temp','Affûtage de lame|Affûtage de lame II|Affûtage de lame III|Affûtage de lame IV|Affûtage de lame V|Appel des glyphes de sauvegarde|Arme aiguisée - critique|Arme consacrée|Arrêt du temps|Boisson psychoénergétique de Mebok|Capturer Grark|Connexion de caméra de Goblin|Connexion à la caméra de gnome|Création d’une faille|Déclencheur rotation|Effet de Segra Darkthorn|Equilibre de la nature|Flammes de châtiment|Gemme du néant|Huile de mana brillante|Huile de mana inférieure|Huile de mana mineure|Huile de sorcier|Huile de sorcier brillante|Huile de sorcier bénie|Huile de sorcier inférieure|Huile de sorcier mineure|Huile des ténèbres|Huile glaciale|Ignition|Invocation de Grince-mâchoires|Invocation de Lunegriffe|Mortier massif|Perfectionnement d\'arme contondante|Perfectionnement d\'arme contondante II|Perfectionnement d\'arme contondante III|Perfectionnement d\'arme contondante IV|Perfectionnement d\'arme contondante V|Perturbation|Placement des Explosifs de Smokey|Placer Clairvoyant|Quête - Sort de Segra Darkthorn|Raviver Kroshius|Reconstruction|Remplissage|Récite les mots de Cerebras|Réparer Chandelle du rituel (DND)|Réparer Cloche du rituel (DND)|Réparer le Nœud d\'énergie|Test Affûtage de lame|Torche d\'invocation de démon|Utiliser le Colifichet|Vision de mage|Visuel d\'arrêt du temps DND')
batch(2000,'Spell_Holy_HarmUndeadAura','Agilité diminuée|Décrépitude spirituelle|Force diminuée|Infection volatile')
batch(5000,'Spell_Nature_EarthBindTotem','Agro du Boss Uldaman|Début Prophète ardent|Uldaman Sub-Boss Agro')
batch(500,'Temp','Alimenter le feu de joie|Chandelle d\'Elune|Collecter l\'Oeuf de la colonie|Créer un Coffre|Feu d\'artifice|Flèche d\'Aynasha|Geler l\'Oeuf de la colonie|Geler l\'Oeuf de la colonie (prototype)|Gong|Gong de Zul\'Farrak|Invocation d\'un serviteur|Invocation de la bannière de Karang|Lancer la bière sombrefer|Placer le Sceau brut|Point de disparition des Esprits|Purifier la vigne de Vylevrille|Regard furieux|Sort d\'apparition du dragonnet de la colonie')
batch(2000,'Spell_Nature_AbolishMagic','Amplification des dégâts|Balise de la faille|Colère')
batch(1000,'Spell_Fire_Fireball','Amplifier flammes|Fouet de flammes|Marque des flammes')
batch(1300,'Spell_Shadow_ChillTouch','Appel d\'un worg pâle|Appel d\'un worg écumant|Appel d\'une Horreur Lupine')
batch(10000,'Temp','Appel de barrière prismatique|Appel du néant|Appeler Ivus|Dessiner les glyphes anciens|Détruire l\'Aimant fantôme|Echec d’Equilibre de la nature|Invocation d\'une faille du Rêve|Invocation de Razelikh|Invocation de Tonitruante|Invocation de frappe-ténèbres|Invocation de l\'Autel des invocations|Invocation du Cercle des appels|Libérer Grifferage|Purifier le puits Thunderhorn|Purifier le puits Wildmane|Purifier le puits Winterhoof|Rappel|Sacrifier la filière|Tablettes de lecture de Windsor DND|Transporteur gnome')
batch(2000,'Spell_Shadow_ChillTouch','Appel de la tombe|Incinérer|Ombre perforante')
batch(30000,'Spell_Shadow_LifeDrain','Appel de visions|Purification de serpentine')
batch(7000,'Temp','Appel des Anciens|Triage|Trousse de dessin')
batch(2500,'INV_Misc_Bowl_01','Appliquer la Glande de séduction|Création d\'une coupe de divination|Placer la carcasse de battrodon|Placer une carcasse de lion')
batch(1300,'Temp','Appliquer le Baume|Enchantement de Mor\'rogal|Plant de Tammra|Poudre d\'Incendia de Magatha')
batch(4000,'Temp','Appliquer le leurre|Collecte de déchets|Créer une Robe de mage|Créer une Sphère de mage|Exorcisme des esprits|Invocation d\'Edana Serrehaine|Malédiction gangreneuse|Purification de la Manifestation')
batch(1000,'Temp','Apprendre Barque du destin|Aspect de Neptulon|Attaque Nefarius 001|Augmenter la réputation|Bombardement de gelée|Crée une Liasse de reliques|Déranger l\'Oeuf de la colonie|Déviation de sort (NYI)|Effet visuel de l\'autel atal\'ai (DND)|Enlever l\'insigne|Eteindre la Flamme éternelle|Extase mélodieuse|Faction Progéniture de Nozdormu +1000|Fermeture|Flèche de Cupidon|Forme de chat de Vipore DND|Guérison complète|Horion|Invocation de Thelrin DND|Kalaran invoque une torche|Lancer une flèche de Cupidon|Métamorphose de Ruul Snowhoof (DND)|Pardon|Philtre d\'amour de Nagmara|Placer la lame brute|Points d\'honneur +138|Points d\'honneur +228|Points d\'honneur +378|Points d\'honneur +398|Points d\'honneur +50|Points d\'honneur +82|Prononcer l\'Anathème|Prononcer la Bénédiction|Quintessence aquatique : Eteindre la Rune du Cœur du Magma|Quête - fin de téléportation|Réputation - Baie-du-Butin +500|Réputation - Boss Temple Ahn\'Qiraj|Réputation - Gadgetzan +500|Réputation - Long-Guet +500|Réputation - Ratchet +500|Sens amplifiés|Transformation de Warosh|Transformation des Etudiants de la Chambre des visions - Effet|Transformation du dragon bleu DND|Transformation du dragon rouge DND|Transformation du dragon vert DND|Téléportation à Darnassus - Evénément|Urok invoqué|Visuel de téléportation d\'Ivus DND|[PH] Bazooka à Cristal')
batch(5000,'Trade_Fishing','Asticots|Kombobulateur kodo')
batch(2000,'Spell_Fire_SelfDestruct','Attaque bombe étourdissante|Bombe|Bombe étourdissante|Dynamite des Mortemines|Lancer de dynamite|Lancer l\'objet noyé dans les cauchemars|Tempête de feu|Téléportation à Ashcrombe')
batch(2000,'Ability_Marksmanship','Attaque du Tireur de précision|Coup factice')
batch(1500,'Spell_Shadow_UnholyFrenzy','Attaque mentale|Malédiction du Rat pestiféré|Rage de Thule')
batch(5000,'INV_Misc_Orb_03','Attracteur de poissons aquadynamique|Ver mangeur de chair|Verroterie|Verroterie brillante')
batch(7000,'Spell_Fire_SelfDestruct','Auto-explosion|Autodestruction|Explosion de flammes')
batch(1000,'Spell_Fire_Fireball02','Balle explosive|Flèche explosive')
batch(1500,'Spell_Shadow_Cripple','Bannir|Siphon d\'énergie')
batch(1000,'Spell_Shadow_LifeDrain','Bannir un Exilé ardent|Bannir un Exilé foudroyant|Bannir un Exilé grimpeur|Hurlement sanguinaire|Revers')
batch(2000,'Temp','Barrière de lumière|Chope de fête vide|CréatureSpécial|Créer un Coffre rempli|Cœur d\'Hakkar - Molthor brise le cœur|Double vue (PT)|Draco-Incarcinatrix 900|Déclencher le Défi d\'Urok|Enterrer le Cadavre de Samuel|Equipage ivre|Explosion|Extinction|Fléau du venin|Frappe|Invocation d\'Aquementas|Invocation d\'un dragonnet d\'Onyxia|Invocation d\'un dragonnet de la colonie|Invocation d\'un esprit de hurleur|Invocation de l\'esprit d\'un ancien|Invocation du visage de Gunther|J\'eevee invoque un objet|Les sbires d\'Urok disparaissent|Lever le sceau|Libération de diablotin|Libérer J\'eevee|Libérer le yéti d\'Umi|Lâcher les Chiens|Mort de Taelan|Naissance|Nouveau projectile magique (TEST)|Oeil de Yesmur (PT)|Offrande à Grom|Offrande à Uther|Ozzie explose|Piège à ours invisible placé|Place un piège à ours|Placer la bouée en arcanite|Planter la Pique de Nimboya préparée|Pluie de lave|Portail dimensionnel|Redpath corrompu|Relevé de température|Rimblat fait pousser fleur DND|Réveil de Merithra|Sort d\'apparition d\'Arugal|Sort offensif (leurre)|Tir du canon|Téléportation Autel des Marées|Téléportation au Monastère|Téléportation au bois de la Pénombre|Téléportation au cimetière|Téléportation au phare|Téléportation au tréant|Téléportation à Anvilmar|Téléportation à Darkshire|Téléportation à Elwynn|Téléportation à Goldshire|Téléportation à Ruisselune|Téléportation à l\'abbaye de Northshire|Téléportation à la caserne|Téléportation à la marche de l\'Ouest|Vengeance d\'Arygos|[PH] Téléportation au port de Menethil|[PH] Téléportation à Auberdine|[PH] Téléportation à Baie-du-Butin|[PH] Téléportation à Balthule|[PH] Téléportation à Gangrebois|[PH] Téléportation à Grom\'gol|[PH] Téléportation à Orgrimmar|[PH] Téléportation à Ratchet|[PH] Téléportation à Theramore|[PH] Téléportation à Undercity')
batch(2000,'Spell_Frost_IceStorm','Blizzard|Tempête de mana')
batch(3000,'Spell_Holy_Heal','Boire la potion|Boire une potion mineure')
batch(3000,'Ability_GolemStormBolt','Bombardement|Bombardement II|Lancer de rocher|Lancer de rocher II')
batch(1500,'Spell_Holy_Silence','Bombe des arcanes|Silence')
batch(1000,'Spell_Fire_SelfDestruct','Bombe en sombrefer|Bombe explosive|Bombe explosive en mithril|Bombe grossière en cuivre|Dynamite|Dynamite Ev-Lan|Dynamite basique|Dynamite dense|Dynamite grossière|Dynamite puissante|Dynamite solide|Flammes de Shahram|Grande bombe en bronze|Grande bombe en cuivre|Grande bombe en fer|Grenade en fer|Grenade en thorium|Mortier des gobelins|Petite bombe en bronze')
batch(2000,'Spell_Shadow_AntiMagicShell','Bouclier anti-magie|Œil d\'Immol\'thar')
batch(1000,'Spell_Fire_Immolation','Bouclier de feu|Bouclier de feu II|Bouclier de feu III|Bouclier de feu IV|Lame fanatique')
batch(1000,'Spell_Shadow_Teleport','Bouclier réflecteur|Dissipation de masse|Invocation d\'une illusion lupine|Invocation d\'une âme en peine illusoire|Invocation des gardiens des rêves illusoires')
batch(1000,'Spell_Nature_Sleep','Boue projetée|Jet d\'encre|Poussière projetée')
batch(2000,'Spell_Nature_EarthBind','Bourrasque|Epreuve de la Connaissance|Rets enveloppants')
batch(2000,'Spell_Shadow_Haunting','Brise-âme|Emprise de Crispechardon')
batch(1500,'Spell_Fire_SoulBurn','Brûlure|Douleur brûlante')
batch(3000,'Spell_Shadow_ManaBurn','Brûlure de mana|Chaînes de Brûlure')
batch(3000,'Spell_Fire_SelfDestruct','Brûlure de zone|Carapace infernale|Choc de flammes|Dards de flammes|Eclat flamboyant|Flammes infernales|Flammes infernales II|Flammes infernales III|Le Mastoc')
batch(1000,'Spell_Frost_Wisp','Bulle d’eau|Souffle glacial')
batch(3000,'Ability_Mount_MountainRam','Bélier blanc|Bélier blanc rapide|Bélier bleu|Bélier brun|Bélier brun rapide|Bélier de givre|Bélier de guerre noir|Bélier gris|Bélier gris rapide|Bélier noir|Destrier de bataille Stormpike')
batch(2000,'Spell_Holy_Renew','Bénédiction de Julie|Rénovation')
batch(2500,'Temp','Capturer un jeune worg|Détruire la tente|Invocation de Shy-Rotam|Ranimer Ringo')
batch(1000,'Spell_Shadow_AntiShadow','Carapace de l\'ombre|Malédiction de guérison|Vaudou')
batch(2000,'Spell_Shadow_CurseOfAchimonde','Casser le Grand Truc|Détérioration')
batch(2000,'Spell_Nature_Sleep','Cauchemar de Naralex|Léthargie cristalline')
batch(3000,'Spell_Holy_BlessingOfProtection','Cercle de guérison|Défense de Proudmoore')
batch(3000,'Spell_Nature_Lightning','Changement de polarité|Eclair|Eclairs bondissants')
batch(2000,'Spell_Magic_LesserInvisibilty','Chants de manifestation|Téléportation simple (groupe)|Victime de la transformation')
batch(5000,'Spell_Shadow_EvilEye','Charge|Oeil de Kilrogg')
batch(3000,'Ability_Mount_RidingHorse','Cheval (pinto)|Cheval bai|Etalon blanc|Etalon palomino|Jument alezane|Palefroi bai rapide|Palefroi blanc rapide|Palomino rapide')
batch(3000,'Ability_Mount_Undeadhorse','Cheval de guerre squelette rouge|Cheval de guerre squelette vert|Cheval de guerre squelette violet|Cheval squelette|Cheval squelette bai|Cheval squelette bleu|Cheval squelette rouge|Destrier de la mort|Palefroi squelettique')
batch(2500,'Spell_Holy_HolySmite','Châtiment|Châtiment sacré')
batch(4500,'Temp','Cloche de Shay|Réveiller Kerlonian')
batch(2500,'Spell_Shadow_BlackPlague','Clone|Invocation d\'un limon des marais')
batch(2000,'Spell_Shadow_Possession','Complainte de la Banshee|Vol d\'esprit')
batch(3000,'Spell_Shadow_ShadowWordDominate','Contrôle mental|Empire des âmes')
batch(3000,'Spell_Nature_Acid_01','Crachat acide|Crachat d\'Acide corrosif')
batch(2500,'Spell_Nature_CorrosiveBreath','Crachat d\'abomination|Crachat de venin corrosif|Crachat toxique|Crachat venimeux|Eclair de poison|Eclair toxique|Trait de gelée')
batch(3000,'Spell_Fire_FlameBolt','Crachat de flammes|Volée de Boules de feu')
batch(3000,'Spell_Shadow_CreepingPlague','Crachat infectieux|Humus rampant')
batch(1500,'Temp','Creuse pour trouver du Cobalt|Effet visuel d\'invocation du Trésor de la Horde|Gambit de l’aube|Invocation du trésor de la Horde|Mort de Windsor DND|Placer l\'aimant fantôme|Tibia courbé')
batch(3000,'INV_Stone_04','Création de Pierre de soins|Création de Pierre de soins (inférieure)|Création de Pierre de soins (majeure)|Création de Pierre de soins (mineure)|Création de Pierre de soins (supérieure)')
batch(5000,'Spell_Shadow_LifeDrain','Création de l\'Eau des Prophètes|Créer un Totem de purification|Parler avec les têtes')
batch(2000,'INV_Misc_Bowl_01','Créer l\'Enigmatron-PX83|Lancement de boule puante')
batch(1500,'Spell_Nature_CorrosiveBreath','Douleur paralysante|Poison corrosif')
batch(4000,'Spell_Nature_Purge','Défibriller|Invocation d\'un esprit d\'antan')
batch(3000,'Ability_Rogue_Disguise','Déguisement de Défias|Déguisement de Paysan|Déguisement de Péon|Déguisement de membre du Syndicat|Déguisement de nain Sombrefer|Déguisement de pirate des mers du Sud|Déguisement de sorcier de Dalaran|Déguisment de trogg Brisepierre|Illusion permanente : prêtresse Tyriona|Illusion permanente Tyrion')
batch(5000,'Spell_Fire_SelfDestruct','Détonation|Mineur squelettique Explosion|Sapeur explosion')
batch(3000,'INV_Misc_MonsterClaw_02','Détruire l\'Oeuf|La ruse du raptor')
batch(6000,'Temp','Eau purifiée pétillante|Super cristal')
batch(3000,'Spell_Shadow_ShadowBolt','Eclair de Vide|Salve de Traits de l\'ombre|Trait de l\'ombre')
batch(2000,'Spell_Shadow_Teleport','Eclair de cristal|Mise en cage')
batch(3000,'Spell_Fire_FireBolt02','Eclair de feu II|Eclair de feu III|Eclair de feu IV')
batch(2000,'Spell_Frost_FrostBolt02','Eclair de glace|Salve d\'éclairs de givre')
batch(2000,'Spell_Fire_Fire','Eclair de lave|Endommager le véhicule|Enflammer la chair|Invocation d\'une flamme vive|Invocation des braises')
batch(1500,'Spell_Holy_FlashHeal','Eclair lumineux|Soins rapides')
batch(1000,'Spell_Shadow_Metamorphosis','Ecureuil mécanique|Mine gobeline|Mine terrestre sombrefer')
batch(10000,'Spell_Arcane_PortalDarnassus','Effet Rituel de malédiction|Portail : Darnassus')
batch(500,'Spell_Fire_Fireball02','Elémentaire de feu|Mortier d\'épice')
batch(1000,'Spell_Holy_MagicalSentry','Esprit des arcanes II|Esprit des arcanes III|Esprit des arcanes IV|Esprit des arcanes V')
batch(3000,'Spell_Nature_SpiritWolf','Esprit farouche|Esprit farouche II|Loup fantôme')
batch(2000,'Spell_Shadow_BlackPlague','Esprits hanteurs|Fantômes hanteurs')
batch(3000,'Ability_Mount_NightmareHorse','Etalon noir|Palefroi de guerre noir')
batch(2000,'Spell_Nature_Lightning','Etincelle|Souffle de foudre|Trait de lézard')
batch(20000,'Temp','Exorcisme d\'Atiesh|Sapphiron DND')
batch(2000,'Spell_Nature_Cyclone','Explosion de sable|Linceul de vents')
batch(6000,'Spell_Fire_Fireball02','Explosion pyrotechnique|Feu de l\'âme')
batch(3000,'Spell_Nature_NullifyDisease','Fatigue fièvreuse|Poison de distraction mentale|Poison de distraction mentale II|Poison de distraction mentale III')
batch(10000,'Spell_Fire_Fire','Feu de camp basique|Feu de camp éclatant')
batch(500,'Ability_Ensnare','Filet lesté|Filet électrifié')
batch(2000,'Spell_Fire_Incinerate','Flamme d\'ombre|Fonte de l\'armure du Déchiqueteur')
batch(2000,'Spell_Fire_Immolation','Flammes incendiaires|Immolation')
batch(2000,'Spell_Shadow_CallofBone','Flèche d\'infection|Nuée de peste|Peste galopante|Peste émétique')
batch(2000,'Spell_Nature_ChainLightning','Fourche d\'éclairs|Mégavolt')
batch(1500,'Spell_Fire_SealOfFire','Gardien de flammes rapide|Gardien de givre rapide')
batch(2000,'Spell_Holy_LayOnHands','Gardien guérisseur|Gardien guérisseur excellent')
batch(3000,'Ability_Mount_Kodo_01','Grand kodo blanc|Grand kodo gris|Kodo de guerre noir|Kodo gris')
batch(3000,'Ability_Mount_Kodo_03','Grand kodo brun|Kodo brun')
batch(3000,'Ability_Mount_BlackDireWolf','Grand loup des bois|Loup brun|Loup brun rapide|Loup de guerre noir|Loup noir|Loup rouge')
batch(1000,'Spell_Nature_Regeneration','Griffes bestiales|Griffes bestiales II|Griffes bestiales III')
batch(1000,'INV_Drink_03','Grog vert gordok|Rhum de Rumsey')
batch(1000,'Ability_Racial_Cannibalize','Grognement d\'intimidation|Grondement d’intimidation|Grondement menaçant|Grondement redoutable')
batch(2000,'Ability_Poisons','Harpon empoisonné|Parasite|Tir empoisonné')
batch(1500,'Spell_Nature_Sleep','Hibernation|Sommeil')
batch(3000,'Ability_Mount_WhiteDireWolf','Hurleur Frostwolf|Loup arctique|Loup blanc|Loup des bois rapide|Loup gris|Loup gris rapide|Loup redoutable')
batch(2000,'Spell_Shadow_Fumble','Illumination|Vision assombrie')
batch(10000,'Spell_Fire_SelfDestruct','Implosion|Transporteur (Long-guet)')
batch(5000,'Spell_Holy_GreaterHeal','Imprégnation d\'une arme – Tueur de bêtes|Imprégnation de cape – Protection inférieure|Imprégnation de cape – Résistance mineure|Imprégnation de plastron - Esprit mineur|Imprégnation de plastron – Absorption inférieure|Imprégnation de plastron – Esprit inférieur|Imprégner un plastron - Absorber')
batch(2000,'Spell_Shadow_SummonInfernal','Inferno|Invocation d\'un serviteur Infernal')
batch(3000,'Spell_Nature_Invisibilty','Invisibilité|Invisibilité supérieure|Rapidité enchantée')
batch(1000,'Spell_Arcane_Blink','Invocation|Traqueur du Syndicat (MURP) DND|Visuel de téléportation du Majordome')
batch(2000,'Spell_Shadow_LifeDrain','Invocation d\'Ishamuhale|Raconter une blague')
batch(1000,'Ability_Seal','Invocation d\'un ancona|Invocation d\'un bébé requin|Invocation d\'un bébé tigre blanc|Invocation d\'un cacatoès|Invocation d\'un cafard|Invocation d\'un chat (Bombay)|Invocation d\'un chat (Cornouailles)|Invocation d\'un chat (Maine Coon)|Invocation d\'un chat (siamois)|Invocation d\'un chat (tigré argent)|Invocation d\'un chat (tigré orange)|Invocation d\'un chaton blanc|Invocation d\'un chaton corrompu|Invocation d\'un chien de prairie|Invocation d\'un cobra noir|Invocation d\'un cockatiel|Invocation d\'un coureur bleu|Invocation d\'un crapaud mécanique|Invocation d\'un faeling|Invocation d\'un feu follet elfique|Invocation d\'un grand-duc|Invocation d\'un jeune dragonnet cramoisi|Invocation d\'un jeune dragonnet d\'azur|Invocation d\'un jeune dragonnet d\'émeraude|Invocation d\'un jeune dragonnet de bronze|Invocation d\'un jeune dragonnet sombre|Invocation d\'un jeune hippogryphe|Invocation d\'un jeune serpent|Invocation d\'un jeune worg|Invocation d\'un jubelin|Invocation d\'un lapin|Invocation d\'un lapin patte-blanche|Invocation d\'un lapin tacheté|Invocation d\'un macaw aile verte|Invocation d\'un macaw jacinthe|Invocation d\'un minuscule dragon rouge|Invocation d\'un minuscule dragon vert|Invocation d\'un mocassin d\'eau|Invocation d\'un orphelin|Invocation d\'un panda|Invocation d\'un perroquet sanglant|Invocation d\'un poulet des prairies|Invocation d\'un poulet fermier|Invocation d\'un poulet mécanique|Invocation d\'un robot|Invocation d\'un roc de Plymouth blanc|Invocation d\'un serpent albinos|Invocation d\'un serpent brun|Invocation d\'un serpent cramoisi|Invocation d\'un serpent écarlate|Invocation d\'un suinteux dégoûtant|Invocation d\'un sénégal|Invocation d\'un yéti mécanique paisible|Invocation d\'un zergling|Invocation d\'une bombe|Invocation d\'une chouette blanche|Invocation d\'une chouette-faucon|Invocation d\'une couveuse|Invocation d\'une grande chouette cornue|Invocation d\'une grenouille cracheuse|Invocation d\'une grenouille forestière|Invocation d\'une grenouille insulaire|Invocation d\'une grenouille sylvestre|Invocation d\'une gueule d\'acier albinos|Invocation d\'une gueule d\'acier caouanne|Invocation d\'une gueule d\'acier imbriqué|Invocation d\'une gueule d\'acier luth|Invocation d\'une gueule d\'acier olivâtre|Invocation de Bip-bip|Invocation de Bourbie|Invocation de Diablo|Invocation de Gloubie|Invocation de M. Trémousse|Invocation de Moustaches|Invocation de Murki|Invocation de Polet|Invocation de Terkie|Invocation de jeune fée fléchetteuse|Libérer le chaton de Winna')
batch(3000,'Spell_Nature_Swiftness','Invocation d\'un cheval de guerre|Invocation d\'un palefroi corrompu')
batch(2000,'Spell_Fire_SealOfFire','Invocation d\'un destrier infernal illusoire|Invocation d\'une illusion impalpable')
batch(5000,'Spell_Nature_Purge','Invocation d\'un défenseur|Invocation d\'un garde des sorts|Invocation d\'un théurge|Invocation d\'un tisseur d\'effroi Blackhand|Invocation d\'un vétéran Blackhand')
batch(2000,'Spell_Shadow_RaiseDead','Invocation d\'un laquais rebelle|Invocation d\'un squelette|Invocation d\'un zombie')
batch(1000,'Spell_Shadow_RaiseDead','Invocation d\'un squelette atal\'ai|Réanimation morbide')
batch(10000,'Spell_Shadow_LifeDrain','Invocation de Myzrael|Invocation du dieu araignée')
batch(1500,'Spell_Magic_PolymorphPig','Invocation de l\'esprit du sanglier|Métamorphose : cochon')
batch(3000,'Spell_Shadow_Haunting','Invocation des marionnettes d\'Helcular|Murmures sombres')
batch(3000,'Ability_Mount_Kodo_02','Kodo bleu|Kodo vert')
batch(10000,'INV_Misc_Rune_01','La fuite du Bly\'s Band|Pierre de foyer')
batch(10000,'Spell_Arcane_PortalIronForge','La princesse invoque le portail|Portail : Ironforge')
batch(2000,'Spell_Misc_Drink','Lancer de potion|Réapprovisionnement')
batch(1000,'Spell_Holy_Heal','Langue guérisseuse|Langue guérisseuse II')
batch(4000,'Spell_Shadow_LifeDrain','Libération de Yenniku|Nostalgie|SORT DE QUETE DE CHU')
batch(3000,'Ability_Mount_JungleTiger','Léopard|Léopard primal|Sabre-de-l\'aube rapide|Tigre|Tigre zulien rapide|Tigre à dents de sabre doré|Tigre à dents de sabre fauve')
batch(1000,'Spell_Shadow_Fumble','Maladresse|Maladresse II|Maladresse III')
batch(1000,'Spell_Magic_LesserInvisibilty','Malédiction de Shahram|Téléportation|Téléportation simple|Téléportation simple (autre)')
batch(1000,'Spell_Shadow_ShadowPact','Malédiction de Stalvan|Malédiction de Timmy|Serre d\'effroi')
batch(1000,'Spell_Shadow_CurseOfMannoroth','Malédiction de faiblesse|Malédiction impie|Maléfice vaudou')
batch(2000,'Spell_Nature_Drowsy','Malédiction de la Banshee|Toucher de flétrissement')
batch(2000,'Spell_Shadow_AntiShadow','Malédiction des épines|Malédiction du Sombre maître')
batch(2000,'Spell_Shadow_Charm','Maléfice de Ravenclaw|Regard menaçant')
batch(3000,'Ability_Mount_MechaStrider','Mécanotrotteur acier|Mécanotrotteur blanc|Mécanotrotteur blanc rapide|Mécanotrotteur bleu|Mécanotrotteur bleu clair|Mécanotrotteur brut|Mécanotrotteur jaune rapide|Mécanotrotteur rouge|Mécanotrotteur rouge & bleu|Mécanotrotteur vert|Mécanotrotteur vert fluorescent|Mécanotrotteur vert rapide|Mécanotrotteur violet|Trotteur de bataille noir')
batch(1000,'Ability_Ambush','Oeil-qui-voit-tout de Ryson|Sagesse des Winterax')
batch(1500,'Spell_Shadow_LifeDrain02','Ombres enveloppantes|Vol de vie')
batch(3000,'Ability_Mount_BlackPanther','Panthère|Panthère tachetée|Sabre-de-brume rapide|Sabre-de-nuit|Sabre-de-nuit rayé|Sabre-tempête rapide|Tigre de guerre noir')
batch(2300,'Temp','Place la Torche-balise|Plante une bannière')
batch(5000,'INV_Misc_Bomb_05','Placer une Charge NG-5 (Rouge)|Placer une charge NG-5 (Bleue)')
batch(1700,'Spell_Fire_Fire','Pluie de flammes|Souffle de flammes')
batch(500,'Ability_ImpalingBolt','Pointe acérée|Salve de pointes')
batch(1000,'Spell_Nature_SlowPoison','Poison engourdissant|Poison lent|Poison lent II')
batch(3000,'Ability_Poisons','Poison instantané|Poison instantané II|Poison instantané III|Poison instantané IV|Poison instantané V|Poison instantané VI')
batch(3000,'Ability_Rogue_DualWeild','Poison mortel|Poison mortel II|Poison mortel III|Poison mortel IV|Poison mortel V')
batch(10000,'Spell_Arcane_PortalUnderCity','Portail : Karazhan|Portail : Undercity')
batch(3000,'Spell_Holy_GreaterHeal','Premiers soins|Soins supérieurs')
batch(3000,'Ability_Mount_Raptor','Raptor bleu rapide|Raptor chamaré rouge|Raptor de guerre noir|Raptor ivoire|Raptor obsidienne|Raptor orange rapide|Raptor razzashi rapide|Raptor turquoise|Raptor vert olive rapide|Raptor violet|Raptor émeraude')
batch(3000,'Spell_Nature_MoonGlow','Restauration spirituelle|Restauration spirituelle II')
batch(1000,'INV_Drink_04','Rhum brun de Rumsey|Rhum de Rumsey label noir')
batch(10000,'Spell_Holy_Resurrection','Rédemption|Résurrection|Symbole de vie')
batch(4500,'Spell_Holy_Restoration','Réparer le Collier de Talvash|Traduction de Jarkal')
batch(1000,'Spell_Frost_WizardMark','Résistance au Givre|Résistance à l\'Ombre')
batch(3000,'Ability_Mount_WhiteTiger','Sabre-de-givre|Sabre-de-givre rapide|Sabre-de-givre rayé|Sabre-de-givre tacheté')
batch(3000,'Ability_TheBlackArrow','Salve|Salve II')
batch(3000,'Spell_Frost_ManaRecharge','Sol H|Sol L|Sol M|Sol U')
batch(1000,'Spell_Shadow_MindSteal','Stupidité|Stupidité II')
batch(1000,'Ability_Marksmanship','Tir avec une arme à feu|Tir à l\'arc|Tir à l’arbalète')
batch(4000,'Ability_Marksmanship','Tir distant II|Tir distant III')
batch(3000,'INV_Ammo_Bullet_03','Tirer un missile|Tirer une roquette')
batch(3000,'Spell_Shadow_UnsummonBuilding','Toucher glacial de Trelane|Toucher mortel')
batch(1500,'Spell_Nature_Earthquake','Visuel d\'éveil d\'Archaedas (DND)|Visuel de réveil du nain de pierre')
batch(1500,'Spell_Fire_Volcano','Visuel de Submerger|Visuel de Submerger Ouro')
DFUI_Libs.interrupts={
  ["Coup de bouclier"] = true,
  ["Volée de coups"] = true,
  ["Coup de pied"] = true,
  ["Horion de terre"] = true,
  ["Choc martial"] = true,
  ["Coup traumatisant"] = true,
  ["Charge étourdissante"] = true,
  ["Interception étourdissante"] = true,
  ["Marteau de la justice"] = true,
  ["Coup bas"] = true,
  ["Suriner"] = true,
  ["Aiguillon perfide"] = true,
  ["Silence"] = true,
  ["Contresort"] = true,
  ["Contresort - Silencieux"] = true,
  ["Sonner"] = true,
  ["Peur"] = true,
  ["Hurlement de terreur"] = true,
  ["Cri psychique"] = true,
  ["Cri d’intimidation"] = true,
  ["Feu stellaire étourdissant"] = true,
  ["Etourdissement vengeur"] = true,
  ["Trait de choc amélioré"] = true,
  ["Impact"] = true,
  ["Pyroclasme"] = true,
  ["Aveuglement"] = true,
  ["Etourdir"] = true,
  ["Effet étourdissant de la masse"] = true,
  ["Trembleterre"] = true,
  ["Repentir"] = true,
  ["Flèche de dispersion"] = true,
  ["Cécité"] = true,
  ["Hibernation"] = true,
  ["Piqûre de wyverne"] = true,
  ["Bombe grossière en cuivre"] = true,
  ["Grande bombe en cuivre"] = true,
  ["Petite bombe en bronze"] = true,
  ["Grande bombe en bronze"] = true,
  ["Grande bombe en fer"] = true,
  ["Bombe explosive en mithril"] = true,
  ["Bombe explosive"] = true,
  ["Bombe en sombrefer"] = true,
  ["Grenade en fer"] = true,
  ["Grenade à fragmentation M73"] = true,
  ["Grenade en thorium"] = true,
  ["Mortier des gobelins"] = true,
}
DFUI_Libs.class={
  ["Démoniste"] = "WARLOCK",
  ["Guerrier"] = "WARRIOR",
  ["Chasseur"] = "HUNTER",
  ["Mage"] = "MAGE",
  ["Prêtre"] = "PRIEST",
  ["Druide"] = "DRUID",
  ["Paladin"] = "PALADIN",
  ["Chaman"] = "SHAMAN",
  ["Voleur"] = "ROGUE",
}
DFUI_Libs.judgements={
  ["Jugement de justice"] = true,
  ["Jugement de lumière"] = true,
  ["Jugement de sagesse"] = true,
  ["Jugement du Croisé"] = true,
}
DFUI_Libs.debuffs={
  ['Aiguillon perfide']={[1]=0,[2]=1.0,},
  ['Assommer']={[1]=25.0,[2]=35.0,[3]=45.0,[0]=45.0,},
  ['Bannir']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Boule de feu']={[1]=4.0,[2]=6.0,[3]=6.0,[4]=8.0,[5]=8.0,[6]=8.0,[7]=8.0,[8]=8.0,[9]=8.0,[10]=8.0,[11]=8.0,[12]=8.0,[0]=8.0,},
  ['Chaînes de glace']={[1]=15.0,[2]=20.0,[0]=20.0,},
  ['Corruption']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=18.0,[5]=18.0,[6]=18.0,[7]=18.0,[0]=18.0,},
  ['Coup de tonnerre']={[1]=10.0,[2]=14.0,[3]=18.0,[4]=22.0,[5]=26.0,[6]=30.0,[0]=30.0,},
  ['Coup étourdissant']={[1]=5.0,[2]=8.0,[0]=8.0,},
  ['Eclair de givre']={[1]=5.0,[2]=6.0,[3]=6.0,[4]=7.0,[5]=7.0,[6]=8.0,[7]=8.0,[8]=9.0,[9]=9.0,[10]=9.0,[11]=9.0,[0]=9.0,},
  ['Eclat lunaire']={[1]=9.0,[2]=12.0,[3]=12.0,[4]=12.0,[5]=12.0,[6]=12.0,[7]=12.0,[8]=12.0,[9]=12.0,[10]=12.0,[0]=12.0,},
  ['Effet Piège givrant']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Effrayer une bête']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Entraves des morts-vivants']={[1]=30.0,[2]=40.0,[3]=50.0,[0]=50.0,},
  ['Explosion paralysante']={[1]=3.0,[2]=5.0,[0]=5.0,},
  ['Harcèlement']={[1]=10.0,[2]=20.0,[3]=30.0,[0]=30.0,},
  ['Hibernation']={[1]=20.0,[2]=30.0,[3]=40.0,[0]=40.0,},
  ['Hurlement de terreur']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Lenteur']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Marteau de la justice']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=6.0,[0]=6.0,},
  ['Métamorphose']={[1]=20.0,[2]=30.0,[3]=40.0,[4]=50.0,[0]=50.0,},
  ['Peur']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Pourfendre']={[1]=9.0,[2]=12.0,[3]=15.0,[4]=18.0,[5]=21.0,[6]=21.0,[7]=21.0,[0]=21.0,},
  ['Projectiles des arcanes']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=5.0,[5]=5.0,[6]=5.0,[7]=5.0,[8]=5.0,[0]=5.0,},
  ['Renvoi des morts-vivants']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Sarments']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=21.0,[5]=24.0,[6]=27.0,[0]=27.0,},
  ['Sommeil']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Sonner']={[1]=2.0,[2]=3.0,[3]=4.0,[0]=4.0,},
  ['Verrou magique']={[1]=6.0,[2]=8.0,[0]=8.0,},
}
fixed(300.0,'AE Charme|Acide corrosif|Agilité diminuée|Asservir démon|Asservir un démon|Blessure infectée|Compétence des Réprouvés|Dard acéré|Disjonction|Don d’Arugal|Energie noire|Enflammer le mana|Enzyme putride|Epine infectieuse|Esprits hanteurs|Etouffement|Fantômes hanteurs|Flèche d\'infection|Force diminuée|Horion sonore|Invocation de Marduk le Noir|Limace des ténèbres|Maladie térébrante|Malédiction de Brandefeu|Malédiction de Gehennas|Malédiction de Lucifron|Malédiction de Shazzrah|Malédiction de l\'ombre|Malédiction de la corne noire|Malédiction des éléments|Mutation chromatique|Peste galopante|Peste émétique|Puissance étourdissante|Rage hurlante|Venin de rampant')
fixed(20.0,'Accomplissement véritable|Apprivoise un Grand sanglier des rochers|Apprivoise un Ours Griffeglace|Apprivoise une bête|Arrachevent|Bouffée de maladie|Chaînes de Kel\'Thuzad|Coiffe de contrôle mental gnome|Disparition|Dissoudre l\'armure|Echo de rugissement|Effet Piège explosif|Faiblesse|Fonte de minerai|Fonte des os|Fouette-bile|Frappe fantôme|Garde du filet|Illusions de Jin\'do|Lame maudite|Montée d\'adrénaline|Murmures de C\'Thun|Métamorphose sauvage|Métamorphose supérieure|Perce-armure|Peste progressive|Piqûre de scorpide|Piqûre de scorpide améliorée|Problème de mobilité|Rayon réducteur|Super rayon réducteur|Trépanation|Volonté de Hakkar')
fixed(60.0,'Acide d\'Hakkar|Anti-triche chasseur Epique DND|Appel de la tombe|Balise de la faille|Contagion toxique|Contrôle mental|Corruptrice|Cri incapacitant|Effet Venin de scorpion mineur|Empire des âmes|Enflammer la chair|Etreinte vampirique|Feu douillet|Fondre armure|Fracas sacré|Fragilité|Harpon empoisonné|Humus rampant|Incinérer|Inciter les Flammes|Invocation d\'un esprit de Darrowshire|Invocation d\'une âme libérée|Irradié|Lacérations|Limon corrosif|Malédiction de Timmy|Malédiction des Cognepeurs|Malédiction du Seigneur élémentaire|Malédiction du Sombre maître|Malédiction du bois morne|Malédiction funeste|Marque de Kazzak|Moisson d\'âme|Panneau de contrôle|Poison du surveillant|Serre d\'effroi|Submersion|Toxine localisée|Volonté vacillante')
fixed(30.0,'Acide de Fouisseur|Acide de tunnelier|Amplifier flammes|Assaut sauvage|Assaut sauvage II|Assaut sauvage III|Assaut sauvage IV|Assaut sauvage V|Aura de commandement|Berserk|Brasier|Brise-âme|Catalyseur de Vekniss|Catalyseur de la Ruche\'Zara|Charge furieuse|Crachat acide|Crachat de magma|Cravache d\'esclavagiste|Cri démoralisant|Création de l\'explosion du Cœur d\'Hakkar|Création de la faille du Cœur d\'Hakkar|Créature de cauchemar|Créer Cercle d\'invocation du cœur d\'Hakkar|Créer l\'Aura de Zul|Déchireur de Gutgore|Dégénérescence mentale|Démoralisation|Ecraser armure|Etreinte de la veuve|Exposer l\'armure|Faux Jeff 1|Faux Jeff 2|Fiole de poison|Flamboyante de Stratholme|Flèche noire|Fracasser armure|Gelée acide|Griffes d\'Eskhandar|Grognement d\'intimidation|Grondement menaçant|Gueule enragée|Incandescente|Inquisition|Interrompre (PT)|Jet d’acide|Lame des lamentations|Lancement de torche|Lésions cérébrales|Magie sauvage|Maladie affaiblissante|Maladresse|Maladresse II|Maladresse III|Malédiction des langages|Maléfice de Ravenclaw|Marque de détonation|Masse suintante|Mise en cage|Morsure lacérante|Morsure putride|Paralysie|Poison|Poison Pétale-de-sang|Poison atal\'ai|Poison corrosif|Poison de Peau-de-venin|Poison de l’araignée|Poison du souvenir de Dirk|Poison lent|Poison lent II|Poison nécrotique|Poison virulent|Pourfendeur fracassant|Projection de magma|Retour de flammes|Rets de Naraxis|Rugissement démoralisant|Siphon de bénédiction|Siphon de vie|Soins corrompus|Souffle putride|Stupidité|Stupidité II|Technique du cœur explosé par le gros doigt à cinq points|Totems corrompus|Trait incendiaire|Transformation involontaire|Transir|Vulnérabilité au Feu|Vulnérabilité élémentaire')
fixed(120.0,'Affaiblir|Bave toxique|Catalyseur nauséabond|Cristal de réduction|Domination mentale|Détection de la magie|Esprit de Lunegriffe|Froid épouvantable|Gelée putride|Infection volatile|Invocation d\'un chevalier monté|Invocation d\'un esprit de hurleur|Limace noire|Malédiction d\'Hakkar|Malédiction d\'idiotie|Malédiction d\'impuissance|Malédiction de faiblesse|Malédiction de l’oeil|Malédiction de témérité|Malédiction des Mort-bois|Maléfice de faiblesse|Maléfice vaudou|Marque d\'Arlokk|Marque des flammes|Marque du chasseur|Piège puant|Poison létal|Possession|Rage de Thule|Rapetisser|Toucher de faiblesse|Toucher de flétrissement|Toucher débilitant|Venin enivrant')
fixed(600.0,'Affliction de l\'espèce : bleu|Affliction de l\'espèce : bronze|Affliction de l\'espèce : noir|Affliction de l\'espèce : rouge|Affliction de l\'espèce : vert|Cadavre véreux|Chants de manifestation|Détection de l\'invisibilité supérieure|Epines|Esprit corrompu|Esprit pestiféré|Fièvre torride|Invocation Divers DND|Invocation d\'Isalien DND|Invocation de Jarien et Sothos DND|Invocation de Kormok DND|Invocation de Mor Grayhoof DND|Invocation de Thelrin DND|Invocation du seigneur Valthalak DND|Malédiction de Stalvan|Malédiction du Sang|Pourriture de la goule|Rage|Respiration aquatique|Sang maudit|Tremblement psychique|Vengeance')
fixed(3600.0,'Agilité VIII|Armure IV|Bénédiction du chef de guerre|Fureur de la fête du feu|Intelligence IX|Miasme aquatique|Protection contre l\'Ombre|Protection contre la Nature|Protection contre le Feu|Protection contre le Givre|Protection contre le Sacré|Robustesse de la fête du feu|Régénération IV|Santé II')
fixed(4.0,'Agilité altérée|Bombe fumigène|Bourrasque|Brûlure|Charge|Contresort - Silencieux|Coup bas|Déflagration sacrée|Effet de Charge farouche|Endurance altérée|Enflammer|Explosion de l\'insecte|Flèche de dispersion|Force altérée|Frappe étourdissante|Goudron poisseux|Hurlement|Hurlement terrifiant|Hébétement|Intelligence altérée|Liens partagés|Marteau de croisé|Morsure de la veuve|Poignée de terre|Poignée griffue|Rayon mortel gnome|Rayon polymorphique|Remous|Suriner|Terrifier|Tornade|Trait de choc|Volée de coups|Œil d\'Immol\'thar')
fixed(1.7,'Agressivité nulle')
fixed(10.0,'Aiguillon de diablosaure|Amollir|Amplification des dégâts|Aspect de Venoxis|Aura d\'Emeriss|Aura de bataille|Baiser de l\'araignée|Berceuse enchantée|Bouclier de dégâts|Bulles d\'air|Bénédiction de Nordrassil|Carapace infernale|Contresort|Corruption de la terre|Coupure d\'ailes|Courroux du porte-peste|Crachat d\'Acide corrosif|Crachat d\'abomination|Crachat de venin corrosif|Crachat infectieux|Crachat venimeux|Croc de l\'araignée de cristal|Cécité|Douleur paralysante|Drain d’âme|Déflagration|Démembrer|Désarmement|Eclair de Vide|Eclair de poison|Effet Apparition Leurre perfectionné|Effet de Corruption sanguine|Emprise|Explosion de rets|Explosion sonore|Filet|Filet lesté|Filet électrifié|Fixer|Flamme d\'ombre|Flammes sacrées|Flèche de givre|Fracas de vagues|Frappe mortelle|Geler sur place|Givre|Glacial|Grand enchaînement|Injection mutante|Jet de rets|Jet de vapeur|Jugement de justice|Jugement de lumière|Jugement de sagesse|Jugement du Croisé|Justification|Lance-filet automatique|Lianes avides|Limon ralentisseur|Linceul de vents|Lit de mort|Maintien de givre|Malédiction du Porte-peste|Malédiction d’Arugal|Malédiction imminente|Malédiction inévitable|Maléfice|Maléfice de Jammal\'an|Manteau de suie|Marteau du Juge|Martèlement violent|Métamorphose : mouton|Métamorphose : poulet|Nova de gel|Nova du Rat|Ordre d\'attaque|Ordre frénétique|Oups !|Pacifier|Percer|Piétinement|Plaie sérieuse|Pluie d\'acide|Poigne d\'autorité|Poison de distraction mentale|Poison de scorpide|Poussière projetée|Profanation|Préméditation|Puanteur pourrie|Putréfaction de la chair|Ralentissement|Renvoi de la magie|Rets II|Rocher|Salve d\'éclairs de poison|Serpent parasite|Siphon d’âme|Sommeil profond|Somnambulisme|Test Frappe W35|Test Frappe W50|Tombeau de glace|Trait de glace|Zeste chimique|test d\'échelle')
fixed(6.0,'Ailes du désespoir|Armure de puissance|Aspect de Mar\'li|Aura de la chandelle du rituel|Bave de Ver|Bénédiction de la Marche noire|Coup de bouclier|Coup railleur|Cri de défi|Cri effrayant|Cri perçant|Débiter|Eclats stellaires|Effroi de la Sanssaint|Etouffer|Frappe déséquilibrante|Griffeglace|Hurlement perçant|Hébétement prolongé|Larve de Gelée|Linceul de flammes|Mise KO|Morsure enragée|Mort du sous-chef Sombrefer|Nuée de sauterelles|Ordre de combat|Plainte mortelle|Pouvoir d\'espèce : Bleu|Pouvoir d\'espèce : Vert|Puanteur accablante|Rage d\'Arantir|Regard de cristal|Regard menaçant|Rendre fou|Repentir|Rets enveloppants|Riposte|Rougecroc|Rugissement provocateur|Rupture|Trait de gelée|Trait de l\'ombre|Vague explosive|Vengeance des Pins-tordus')
fixed(3.0,'Alambic ectoplasmique|Aperçu de la folie|Aura de peur|Aveuglement|Briser l\'esprit|Charme des flots|Coup de bouclier - silencieux|Coup tordu|Croc-en-jambe|Décimer|Effet Garde de Laze|Effet Harcèlement|Effet Sloth|Effet étourdissant de la masse|Etendard de bataille|Etourdissement vengeur|Explosion de l\'œuf|Explosion de tonneau|Feu stellaire étourdissant|Flot de gelée|Fouet mental|Frappe de Rhahk\'Zor|Grondement|Interception étourdissante|Intimidation|Lancer de hache|Mélasse|Nuage de fumée|Onde de choc|Percer cheville|Piétinement de kodo|Planté|Provocation|Puissant soufflet|Pyroclasme|Rugissement glacial|Rugissement puissant|Tempête de grêle|Toucher du Bouteflammes|Trait de choc amélioré|Voile mortel|Vulnérable')
fixed(8.0,'Annuler|Attaque Arme de givre|Attaque de givre|Aura d\'agonie|Blessure mortelle|Bombe vivante|Brume pestiférée|Brûlure de mana|Champignon d\'Aileron boueux|Charge débilitante|Contrecoup de métamorphose|Coup fané|Cri d’intimidation|Cri psychique|Déchirure du tendon|Démangeaison|Effet Plaie ouverte|Elémentaire de feu|Emprise de Crispechardon|Enchevêtrement|Feu vertueux|Horion de givre|Hurlement assourdissant|Jaillissement des arcanes|Lacérer|Linceul de toiles|Morsure de la main|Morsure de vipère|Nova de givre|Ombre de Rochébène|Panique|Poison paralysant|Poison tranquilisant|Pétrifier|Regard repoussant|Rets|Rugissement d\'intimidation|Sacrifice|Salve d\'éclairs de givre|Siphon de sang|Taille-tendon|Toiles collantes|Toucher glacial|Trou de temps|Vents brûlants')
fixed(15.0,'Apaisement|Apaiser les animaux|Asservir|Attraper une arme|Aura de sangsue (PT)|Boue projetée|Brise-genou|Brouillage|Brûlure de givre|Cauchemar de Naralex|Conduit statique|Consumer|Corruption de l\'âme|Crachat de diversion|Crachat empoisonné|Dard empoisonné|Domination|Douleur accablante|Douleur déchirante|Débiliter|Effet Piège immolation|Effet de Stase|Encorner|Entraves de magma|Fendoir vicieux|Fendre armure|Froid hivernal|Furie sanguinaire|Gel|Griffe d\'aigle|Grondement redoutable|Hurlement de Cinglenuit|Hurlement sanguinaire|Hémorragie|Immolation|Jet d\'encre|Léthargie cristalline|Léthargie druidique|Léthargie profonde|Marque de l\'ombre|Morsure de serpent|Métal en fusion|Ordre d\'ombre|Peur (NYI)|Pinces de saisie|Poison de l\'esprit|Poison douloureux|Racines d\'herbe-fouet|Salve toxique|Siphon d\'âme|Siphon de Vie|Siphon de santé|Sul\'thraze|Séduction|Tir perforant|Voile de l\'ombre|Vulnérabilité à l\'Ombre|Œil de glace')
fixed(900.0,'Apprivoise un Clampant de l\'écume|Apprivoise un Hurleur Strigid|Apprivoise un Rôdeur sabre-de-nuit|Apprivoise un Sanglier tacheté redoutable|Apprivoise un Traqueur des prairies|Apprivoise un léopard des neiges|Apprivoise un rapace|Apprivoise un scorpide blindé|Apprivoise un trotteur des plaines adulte|Apprivoise une Rôdeuse Tissebois|Chaleur d\'affliction|Cri de guerre|Flammes de cautérisation|Hystérie ancienne|Malédiction de Tuten\'kash|Malédiction de vengeance|Malédiction des Magram défunts|Terreur ancienne')
fixed(2.0,'Aspect d\'Arlokk|Attirer un Rageur|Broyeur de Malown|Choc martial|Coup de pied - Silencieux|Coup de pied rapide|Coup de tête|Croc-en-jambe circulaire|Déluge de haches|Eclair de glace|Effet de souffrance de Taelan|Effet inferno|Etourdir|Expiation|Fouet|Fouette-queue|Fracasse-tête|Heurt de bouclier|Heurtoir|Horion de terre|Impact|Instinct de survie|La confiance de Golemagg|Lancer de Hache|Main de Ragnaros|Mutilation|Mutiler|Nova de glace|Peur corrompue|Plongeon frénétique|Ravage|Renverser|Revers|Secousse violente|Tape-crâne|Terreur du démoniste|Tir désarçonnant|Tonneau piège|Tourbillon|Traquenard|Tremblement de terre|Vengeance du Bouteflammes|Volée d\'épines|Vrilles d\'air')
fixed(5.0,'Aspect de Jeklik|Attirer esprit|Aura d\'Anub\'Rekhan|Aura de givre|Aura de souillure|Aura du Seigneur sanglant|Bouclier réflecteur|Bourbier|Brise-genou amélioré|Brûlure de l\'ombre|Capturer un tréant|Choc terrestre|Châtier le démon|Conséquences|Contre-attaque|Coup de Tonnerre|Coup de pied|Coup traumatisant|Coupure d\'ailes améliorée|Cris du passé|Drain de mana|Drain de vie|Déchirure musculaire|Désespoir ancestral|Eclair de tempête|Effet Apparition Leurre|Effet de Provocation du Mannequin de Gizlock|Enchaînement mortel|Entaille Traqueur de l\'ombre|Epouvante|Etourdissement de la Transformation de Balnazzar|Etreinte de glace|Etreinte stygienne|Explosion de gelée|Faire détoner mana|Faucher la foule|Gel III (proc)|Gel instantané|Geyser|Griffe glaciale|Grondement d’intimidation|Grondement ébranleur|Hurlement de la Banshee|Invocation du générateur de Finkle|Justice du généralissime|Lien à la terre|Main de Thaurissan|Malédiction de Marduk|Meurtrissure|Morsure du givre|Perce-faille|Pinces acérées|Piège|Piétinement d’Azrethoc|Poignarder Traqueur de l\'ombre|Poing de Ragnaros|Pouvoir d\'espèce : Bronze|Pouvoir d\'espèce : Rouge|Prot Eclair de glace|Puissance de Shahram|Rugissement terrifiant|Réveiller les Gardiens terrestres|Silence|Sol L|Test de Stase|Toucher de Ravenclaw|Volée de coups sauvage|Vulnérabilité aux sorts')
fixed(2.5,'Attaque surprise|Exploser|Fracas du tonnerre|Saccager')
fixed(12.0,'Aura de poison|Aveugleur|Blessure profonde|Complainte de la Banshee|Connexion d\'âme|Courroux naturel|Discombobuler|Déchirure|Déchirure test|Essaim d\'insectes|Explosion pyrotechnique|Extraction d\'essence|Horion de flammes|Lambeau|Lame-tonnerre|Malédiction de fatigue|Malédiction de la Banshee|Malédiction impie|Marque de givre|Marque de la nature|Morsure fatale|Nuage de poussière|Petit Balayage|Piqûre de wyverne|Poison affaiblissant|Poison de distraction mentale II|Poison faible|Poison mortel|Poison mortel II|Poison mortel III|Poison mortel IV|Poison mortel V|Pourfendre la chair|Rets III|Soins de masse|Souffle glacial|Toucher glacial de Trelane|Toxine mortelle|Toxine mortelle II|Toxine mortelle III|Toxine mortelle IV|Vision assombrie')
fixed(45.0,'Bile putride|Briser l\'armure|Dard venimeux|Fouet de flammes|Nuage empoisonné|Poison de drain mortel|Rafale de flammes|Reflet tordu|Sensibilité au Feu|Sensibilité au Givre|Sensibilité aux Arcanes|Sensibilité à l\'Ombre|Sensibilité à la Nature|Toxine de Limace')
fixed(25.0,'Blessure|Empoisonnement par radiations|Fourche démoniaque|Poison engourdissant|Salve d\'acide')
fixed(1800.0,'Bonne fortune de la Fête !|Bonne fortune lunaire|Dysenterie des Gelées|Elixir des arcanes supérieur|Encouragement|Esprit divin|Fatigue fièvreuse|Gelée urticante|Immunité|Intelligence des arcanes|Malédiction des Tribus|Marque du fauve|Morsures purulentes|Mot sacré : Robustesse|Ombre perforante|Peste de goule|Pourriture noire|Renaissance de l\'âme|Urticaire|Varicelle de silithide')
fixed(1.0,'Boutoir|Charge étourdissante|Effacer toutes les entraves|Toile d\'araignée|Transfert|Vents cinglants')
fixed(16.0,'Brûlure d\'âme')
fixed(9.0,'Capturer l\'esprit d\'un gangrechien|Capturer un Esprit|Capturer un Esprit d\'Infernal|Charge empoisonnée|Empaler|Flammes incendiaires|Griffure')
fixed(2700.0,'Champignon de Mirkfallon')
fixed(240.0,'Contagion pourrissante|Malédiction de Thule|Mutation de l\'insecte|Nuée de peste')
fixed(7200.0,'Cri de ralliement du tueur de dragon|Esprit des Zandalar|[PH] Décompte Cadavre Cristal')
fixed(180.0,'Don d\'Arthas|Douleurs insupportables|Essence du Rouge|Infection de Crapaud-bile|Invocation d\'un chevalier|Mains couvertes de mousse|Malédiction de Mornecoeur|Malédiction de guérison|Malédiction des épines|Morsure infectieuse|Peste fièvreuse|Peste fiévreuse|Pieds couverts de mousse|Poison d\'affliction|Puits de lumière|Toucher de Flétrissure')
fixed(1200.0,'Décrépitude spirituelle|Elixir des géants|Maladie du Champignon magenta|Tétanos')
fixed(21.0,'Fièvre de décrépitude|Flétrissement')
fixed(90.0,'Floraison fongique|Peste noire|Souffle de Sargeras')
fixed(7.0,'Frappe fantomatique|Mouvement de distraction|Tissage de toile|Voile des ténèbres')
fixed(18.0,'Garrot|Mot de l\'ombre : Douleur|Mot de l\'ombre : Douleur|Piège d\'herbes-fouet|Traquenard sanglant')
fixed(230.0,'Invocation d\'une jeune recrue')
fixed(604800.0,'Invocation d\'une vigne guérie de Celebrian')
fixed(40.0,'Lucioles|Lucioles (farouche)|Peste|Poison de sangsue')
fixed(24.0,'Malédiction d\'agonie|Peste dévorante|Test de Malédiction d\'agonie')
fixed(14.0,'Malédiction du Rat pestiféré|Poison de distraction mentale III')
fixed(75.0,'Marque de Blaumeux|Marque de Korth\'azz|Marque de Mograine|Marque de Zeliek|Parasite|Tir empoisonné')
fixed(50.0,'Métamorphose : cochon|Métamorphose : tortue|Métamorphose : vache')
fixed(11.0,'TWEEP')
fixed(1.5,'Transi')
fixed(55.0,'Windsor renvoie le cheval DND')
DFUI_Libs.debuffs['Cône de froid']={[0]=8.0,}
return
end
if lang=="koKR" then
for _,name in ipairs({
  '살무사',
  '딱정벌레',
  '종탑 박쥐',
  '독두꺼비',
  '곰쥐',
  '갈색 땅다람쥐',
  '우리에 갇힌 토끼',
  '우리에 갇힌 양',
  '우리에 갇힌 다람쥐',
  '우리에 갇힌 개구리',
  '고양이',
  '닭',
  '클레오',
  '화산쥐',
  '소',
  '변이된 소',
  '회복된 사슴',
  '회복된 가젤',
  '깊은굴쥐',
  '사슴',
  '강아지',
  '나비',
  '피리 소리에 홀린 깊은굴쥐',
  '검둥이',
  '새끼 사슴',
  '불딱정벌레',
  '복슬이',
  '작은 개구리',
  '가젤',
  '산토끼',
  '말',
  '왕두꺼비',
  '병든 사슴',
  '병든 다람쥐',
  '정글 두꺼비',
  '크래클의 온도계측장치',
  '레이디',
  '애벌레',
  '용암게',
  '구더기',
  '물뱀',
  '생쥐',
  '비글스워스 씨',
  '냠냠이',
  '노암',
  '늙은말 블랑쉬',
  '앵무새',
  '변이된 돼지',
  '해적 보물 트리거',
  '역병 걸린 벌레',
  '역병 걸린 구더기',
  '역병 걸린 쥐',
  '역병지대 흰개미',
  '변이된 닭',
  '변이된 쥐',
  '땅다람쥐',
  '토끼',
  '산양',
  '쥐',
  '길들인 산양',
  '바퀴',
  '살로메',
  '물고기 떼',
  '전갈',
  '변이된 양',
  '양',
  '셴드랄라 위습',
  '병든 사슴',
  '병든 가젤',
  '뱀',
  '거미',
  '스파이크',
  '다람쥐',
  '돼지',
  '오염된 바퀴벌레',
  '오염된 쥐',
  '두꺼비',
  '순간이동기 기능장애',
  '변이된 거북이',
  '언더풋',
  '엘룬의 음성',
  'Waypoint',
  '위습',
}) do t.critters[name]=true end
t.totems={
  ["질병 정화 토템"] = "spell_nature_diseasecleansingtotem",
  ["대지의 정령 토템"] = "spell_nature_earthelemental_totem",
  ["속박의 토템"] = "spell_nature_strengthofearthtotem02",
  ["불의 정령 토템"] = "spell_fire_elemental_totem",
  ["불꽃 회오리 토템"] = "spell_fire_sealoffire",
  ["화염 저항 토템"] = "spell_fireresistancetotem_01",
  ["불꽃의 토템"] = "spell_nature_guardianward",
  ["냉기 저항 토템"] = "spell_frostresistancetotem_01",
  ["은총의 토템"] = "spell_nature_invisibilitytotem",
  ["마법흡수 토템"] = "spell_nature_groundingtotem",
  ["치유의 토템"] = "Inv_spear_04",
  ["용암 토템"] = "spell_fire_selfdestruct",
  ["마나샘 토템"] = "spell_nature_manaregentotem",
  ["마나 해일 토템"] = "spell_frost_summonwaterelemental",
  ["자연 저항 토템"] = "spell_nature_natureresistancetotem",
  ["독 정화 토템"] = "spell_nature_poisoncleansingtotem",
  ["불타는 토템"] = "spell_fire_searingtotem",
  ["감시의 토템"] = "spell_nature_removecurse",
  ["돌발톱 토템"] = "spell_nature_stoneclawtotem",
  ["돌가죽 토템"] = "spell_nature_stoneskintotem",
  ["대지력 토템"] = "spell_nature_earthbindtotem",
  ["격노의 토템"] = "spell_fire_totemofwrath",
  ["진동의 토템"] = "spell_nature_tremortotem",
  ["질풍의 토템"] = "spell_nature_windfury",
  ["바람막이 토템"] = "spell_nature_earthbind",
  ["천벌의 토템"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "파열",
  ["Kidney Shot"] = "급소 가격",
  ["Rend"] = "분쇄",
  ["Shadow Word: Pain"] = "어둠의 권능: 고통",
  ["Demoralizing Shout"] = "사기의 외침",
  ["Frostbolt"] = "얼음 화살",
  ["Gouge"] = "후려치기",
}
DFUI_Libs.spells={
  ['"씩씩이" 닭 모습']=cast(1000,'Ability_Racial_BearForm'),
  ['100만 볼트']=cast(2000,'Spell_Nature_ChainLightning'),
  ['Create Item Visual (DND)']=cast(5000,'Spell_Shadow_SoulGem'),
  ['가고일의 일격']=cast(1500,'Spell_Shadow_ShadowBolt'),
  ['가스탄']=cast(1000,'INV_Misc_Ammo_Bullet_01'),
  ['강력한 자극제']=cast(2000,'INV_Misc_Ammo_Gunpowder_01'),
  ['거대화']=cast(2000,'Spell_Nature_Strength'),
  ['거북이 타기']=cast(3000,'Ability_Hunter_Pet_Turtle'),
  ['검은 퀴라지 전차 소환']=cast(3000,'INV_Misc_QirajiCrystal_05'),
  ['검은 폐수']=cast(3000,'Spell_Shadow_CallofBone'),
  ['검은 화살']=cast(2000,'Ability_TheBlackArrow'),
  ['겨우살이']=cast(1000,'INV_Misc_Branch_01'),
  ['겨울빙호']=cast(3000,'Ability_Mount_PinkTiger'),
  ['격돌']=cast(1500,'Ability_Warrior_DecisiveStrike'),
  ['격렬한 고통']=cast(1000,'Spell_Shadow_ShadowWordPain'),
  ['고대의 영혼']=cast(10000,'Spell_Nature_Regenerate'),
  ['고드름']=cast(1500,'Spell_Frost_FrostBolt02'),
  ['고르독의 왕']=cast(1000,'INV_Crown_02'),
  ['고립 상태 벗어나기']=cast(10000,'Spell_Shadow_Teleport'),
  ['고목의 저주']=cast(2000,'Spell_Shadow_GatherShadows'),
  ['고블린 폭탄 자판기']=cast(250,'Ability_Repair'),
  ['고열의 역병']=cast(4500,'Spell_Nature_NullifyDisease'),
  ['고체 빙결']=cast(2500,'Spell_Frost_Glacier'),
  ['공포']=cast(1500,'Spell_Shadow_Possession'),
  ['공포 (NYI)']=cast(3000,'Spell_Shadow_Possession'),
  ['공포마 소환']=cast(3000,'Ability_Mount_Dreadsteed'),
  ['공포의 울부짖음']=cast(2000,'Spell_Shadow_DeathScream'),
  ['공허의 부름']=cast(3000,'Spell_Shadow_DeathCoil'),
  ['광란의 욕망']=cast(1000,'INV_ValentinesChocolate04'),
  ['광물 녹이기']=cast(1500,'Spell_Fire_SelfDestruct'),
  ['광역 치유']=cast(1000,'Spell_Holy_GreaterHeal'),
  ['구속의 토템']=cast(500,'Spell_Nature_NatureTouchDecay'),
  ['군마 소환']=cast(3000,'Ability_Mount_Charger'),
  ['굴 파기']=cast(1000,'Ability_Vanish'),
  ['굴거미 독']=cast(2000,'Spell_Nature_NullifyPoison'),
  ['귀부인의 은총']=cast(500,'Spell_Arcane_Blink'),
  ['극한의 함성']=cast(1000,'Spell_Frost_FrostNova'),
  ['기계 수리 장비']=cast(2000,'INV_Gizmo_03'),
  ['기관총']=cast(500,'Ability_Marksmanship'),
  ['길들인 그리핀 소환']=cast(3000,'Ability_BullRush'),
  ['깊은 잠']=cast(1000,'Spell_Shadow_Cripple'),
  ['까마귀발톱의 손길']=cast(1500,'Spell_Shadow_Requiem'),
  ['나라인 변장']=cast(3000,'INV_Misc_Head_Gnome_01'),
  ['나무괴물 소환']=cast(3000,'Spell_Nature_ProtectionformNature'),
  ['나무정령 소환']=cast(1500,'Spell_Nature_ForceOfNature'),
  ['남쪽바다해적단 대포 발사']=cast(5000,'Spell_Fire_FireBolt02'),
  ['냉기 약점']=cast(5000,'INV_Misc_QirajiCrystal_04'),
  ['냉기의 숨결']=cast(250,'Spell_Frost_FrostNova'),
  ['노란 퀴라지 전차 소환']=cast(3000,'INV_Misc_QirajiCrystal_01'),
  ['노예 흡수']=cast(1000,'Spell_Shadow_ChillTouch'),
  ['노움 자동경보기 소환']=cast(250,'INV_Gizmo_08'),
  ['녹괴물 독소']=cast(2000,'Spell_Nature_Regenerate'),
  ['녹색 퀴라지 전차 소환']=cast(3000,'INV_Misc_QirajiCrystal_03'),
  ['뇌전']=cast(1000,'Spell_Lightning_LightningBolt01'),
  ['눈사람']=cast(1500,'INV_Ammo_Snowball'),
  ['늪정령 소환']=cast(1500,'Spell_Nature_AbolishMagic'),
  ['늪진흙']=cast(1000,'Spell_Nature_StrangleVines'),
  ['다로우샤이어 연대기에 마법 불어넣기']=cast(3500,'Temp'),
  ['달의 축제 초대장']=cast(5000,'Spell_Arcane_TeleportMoonglade'),
  ['달콤한 속삭임']=cast(1000,'INV_ValentinesChocolate03'),
  ['달표범 변신']=cast(1000,'Ability_Hibernation'),
  ['대포 발사']=cast(1000,'Spell_Fire_FireBolt02'),
  ['도끼 던지기']=cast(1000,'INV_Axe_08'),
  ['독 구름']=cast(1000,'Spell_Nature_Regenerate'),
  ['독 무효화']=cast(2000,'Spell_Holy_Purify'),
  ['독가스통 설치']=cast(3000,'INV_Cask_01'),
  ['독사 소환']=cast(1500,'Spell_Nature_ResistMagic'),
  ['독침']=cast(2000,'INV_Misc_MonsterTail_03'),
  ['돌가죽']=cast(6000,'Spell_Nature_EnchantArmor'),
  ['동결']=cast(2000,'Spell_Frost_ChillingBlast'),
  ['동물 달래기']=cast(1500,'Ability_Hunter_BeastSoothe'),
  ['두루마리 만들기']=cast(5000,'INV_Scroll_05'),
  ['드루이드의 동면']=cast(2500,'Spell_Nature_Sleep'),
  ['들쥐 놔주기']=cast(3000,'Spell_Holy_Resurrection'),
  ['땅거미 곰팡이']=cast(3000,'Spell_Holy_HarmUndeadAura'),
  ['땅다람쥐 명령내리기']=cast(1500,'Spell_Shadow_LifeDrain'),
  ['땅다람쥐 부르기']=cast(2000,'Spell_Nature_ProtectionformNature'),
  ['라그나로스 등장']=cast(2900,'Spell_Fire_LavaSpawn'),
  ['라그나로스 소환']=cast(10000,'Spell_Fire_LavaSpawn'),
  ['라그나로스의 권세']=cast(500,'Spell_Fire_SelfDestruct'),
  ['럼지 럼주 라이트']=cast(1000,'INV_Drink_08'),
  ['링쿠의 부메랑']=cast(500,'INV_Weapon_ShortBlade_10'),
  ['마그람일족의 저주']=cast(2000,'Spell_Shadow_UnholyFrenzy'),
  ['마그림일족 약탈자 소환']=cast(4000,'Spell_Shadow_RaiseDead'),
  ['마나 무효화']=cast(2000,'Spell_Shadow_DarkRitual'),
  ['마력 추출']=cast(3000,'Spell_Holy_RemoveCurse'),
  ['마른나무껍질 토템 묶음 만들기']=cast(2000,'Spell_Lightning_LightningBolt01'),
  ['마른나무껍질부족 지옥사냥개 소환']=cast(3000,'Spell_Shadow_SummonFelHunter'),
  ['마법 지팡이 소환']=cast(2000,'INV_Staff_26'),
  ['마법 차단']=cast(300000,'Temp'),
  ['마법 해제']=cast(1000,'Spell_Holy_DispelMagic'),
  ['마법의 자장가']=cast(1000,'Spell_Shadow_SoothingKiss'),
  ['마법콩 심기']=cast(2000,'INV_Misc_Food_Wheat_02'),
  ['말라스롬의 하수인']=cast(1000,'Spell_Shadow_CorpseExplode'),
  ['망각의 저주']=cast(2500,'Spell_Shadow_AntiShadow'),
  ['맹독액']=cast(500,'Spell_Nature_CorrosiveBreath'),
  ['먹구름']=cast(3000,'Spell_Nature_CallStorm'),
  ['먼지 구름']=cast(1500,'Ability_Hibernation'),
  ['멀리보기']=cast(1000,'Ability_TownWatch'),
  ['메뚜기 떼']=cast(3000,'Spell_Nature_InsectSwarm'),
  ['명예 점수 +2388']=cast(1000,'INV_BannerPVP_02'),
  ['모건스의 앞잡이']=cast(2500,'Spell_Totem_WardOfDraining'),
  ['모래 숨결']=cast(2000,'Spell_Fire_WindsofWoe'),
  ['무기력']=cast(1500,'Ability_Creature_Poison_03'),
  ['무두질']=cast(2000,'INV_Misc_Pelt_Wolf_01'),
  ['물의 정령 소환']=cast(2000,'Spell_Shadow_SealOfKings'),
  ['미블론의 미끼']=cast(2000,'INV_Misc_Food_50'),
  ['미사용 주문']=cast(2000,'Spell_Nature_CorrosiveBreath'),
  ['바위 던지기']=cast(2000,'Ability_Throw'),
  ['바위날개 가고일 소환']=cast(10000,'Spell_Shadow_UnsummonBuilding'),
  ['방사능 광선']=cast(3000,'Spell_Shadow_CorpseExplode'),
  ['방패 부대 차원의 문']=cast(1500,'Spell_Arcane_TeleportOrgrimmar'),
  ['번개 작열']=cast(3200,'Spell_Nature_Lightning'),
  ['번개 토템']=cast(500,'Spell_Nature_Lightning'),
  ['벌목기 만들기']=cast(1000,'INV_Misc_Gear_01'),
  ['베리간의 망치 벼리기']=cast(600,'Spell_Holy_RighteousFury'),
  ['변이']=cast(1500,'Spell_Nature_Polymorph'),
  ['변이: 거북이']=cast(1500,'Ability_Hunter_Pet_Turtle'),
  ['변이: 소']=cast(1500,'Spell_Nature_Polymorph_Cow'),
  ['별빛 화살']=cast(3500,'Spell_Arcane_StarFire'),
  ['보이드워커 소환']=cast(10000,'Spell_Shadow_SummonVoidWalker'),
  ['보이드워커 수호자']=cast(3000,'Spell_Shadow_SummonVoidWalker'),
  ['부서질것 같은 해골 소환']=cast(10000,'Spell_Shadow_RaiseDead'),
  ['부식성 산']=cast(1500,'Spell_Nature_Acid_01'),
  ['부패']=cast(2000,'Spell_Shadow_AbominationExplosion'),
  ['부패한 정신']=cast(4000,'Spell_Shadow_CallofBone'),
  ['분노의 포효']=cast(5000,'Ability_BullRush'),
  ['불안정한 조합']=cast(3000,'Spell_Fire_Incinerate'),
  ['불에 구운 빵']=cast(1000,'INV_Misc_Food_11'),
  ['불에 구운 스모크']=cast(1000,'INV_SummerFest_Smorc'),
  ['불의 비']=cast(3000,'Spell_Shadow_RainOfFire'),
  ['불타는 바람']=cast(1000,'Spell_Nature_Cyclone'),
  ['불화살']=cast(2000,'Spell_Fire_FireBolt'),
  ['붉은 퀴라지 전차 소환']=cast(3000,'INV_Misc_QirajiCrystal_02'),
  ['붉은십자군 부활']=cast(2000,'Spell_Holy_Resurrection'),
  ['비밀결사대 유령 소환']=cast(1000,'Spell_Shadow_Twilight'),
  ['비밀결사대 폭탄']=cast(3000,'Spell_Shadow_MindBomb'),
  ['비전 약점']=cast(5000,'INV_Misc_QirajiCrystal_01'),
  ['비전 화살']=cast(1000,'Spell_Arcane_StarFire'),
  ['빙결']=cast(4000,'Spell_Frost_Glacier'),
  ['빛샘']=cast(1500,'Spell_Holy_SummonLightwell'),
  ['뼈 파편']=cast(500,'Spell_Shadow_ScourgeBuild'),
  ['사랑에 빠짐']=cast(1000,'INV_Ammo_Arrow_02'),
  ['사로잡은 악령의숲 수액괴물 풀어놓기']=cast(5000,'INV_Potion_19'),
  ['사릴루스의 정령']=cast(3000,'Spell_Shadow_RaiseDead'),
  ['사비안의 선물']=cast(5000,'Spell_Holy_FlashHeal'),
  ['사슬 번개']=cast(1800,'Spell_Nature_ChainLightning'),
  ['사이코메트리']=cast(5000,'Spell_Holy_Restoration'),
  ['사이클로니안']=cast(10000,'Spell_Nature_EarthBind'),
  ['삭제 요청']=cast(4000,'INV_Scroll_02'),
  ['산성 물질 끼얹기']=cast(1000,'INV_Drink_06'),
  ['산성 방사']=cast(2000,'Spell_Nature_Acid_01'),
  ['산성 숨결']=cast(3000,'Spell_Nature_Acid_01'),
  ['살게라스의 숨결']=cast(2000,'Spell_Shadow_Metamorphosis'),
  ['상급 마법 무효화']=cast(4000,'Spell_Arcane_StarFire'),
  ['상급 치유']=cast(3000,'Spell_Holy_GreaterHeal'),
  ['상처 감염 독']=cast(3000,'INV_Misc_Herb_16'),
  ['생명력 수집']=cast(1000,'Spell_Shadow_Requiem'),
  ['샤크람의 결의']=cast(1000,'Spell_Holy_MindVision'),
  ['샤크람의 주먹']=cast(1000,'Ability_Whirlwind'),
  ['샤크람의 축복']=cast(1000,'Spell_Holy_LayOnHands'),
  ['샤크람의 힘']=cast(1000,'Spell_Nature_WispSplode'),
  ['서리갈기의 힘']=cast(1000,'Spell_Nature_UndyingStrength'),
  ['서큐버스 소환']=cast(10000,'Spell_Shadow_SummonSuccubus'),
  ['석실 관리인 깨우기']=cast(5000,'Spell_Nature_Earthquake'),
  ['석화']=cast(3000,'Spell_Nature_Cyclone'),
  ['선드의 부름']=cast(1500,'Spell_Frost_Wisp'),
  ['성스러운 빛']=cast(2500,'Spell_Holy_HolyBolt'),
  ['성스러운 일격']=cast(2500,'Spell_Holy_HolySmite'),
  ['세월의 힘']=cast(2000,'Spell_Shadow_Requiem'),
  ['소용돌이 탄막']=cast(1500,'INV_Spear_05'),
  ['소환 효과']=cast(5000,'Spell_Shadow_AnimateDead'),
  ['소환수 강화']=cast(500,'Spell_Shadow_DeathPact'),
  ['수액 혼합']=cast(500,'INV_Potion_12'),
  ['수정의 주시']=cast(2000,'Ability_GolemThunderClap'),
  ['순간 효과 독소']=cast(3000,'INV_Potion_19'),
  ['순간이동: 달의 숲']=cast(10000,'Spell_Arcane_TeleportMoonglade'),
  ['순간이동: 스톰윈드']=cast(10000,'Spell_Arcane_TeleportStormWind'),
  ['순간이동: 썬더 블러프']=cast(10000,'Spell_Arcane_TeleportThunderBluff'),
  ['순간이동: 아이언포지']=cast(10000,'Spell_Arcane_TeleportIronForge'),
  ['순간이동: 언더시티']=cast(10000,'Spell_Arcane_TeleportUnderCity'),
  ['순간이동: 오그리마']=cast(10000,'Spell_Arcane_TeleportOrgrimmar'),
  ['순록 가루 효과']=cast(8000,'Temp'),
  ['시간의 쇠퇴']=cast(2000,'Spell_Arcane_PortalOrgrimmar'),
  ['신경 마비']=cast(3000,'Spell_Shadow_Cripple'),
  ['신경 마비 독']=cast(3000,'Ability_PoisonSting'),
  ['신비한 폭발']=cast(1500,'Spell_Nature_WispSplode'),
  ['신성한 불꽃']=cast(3500,'Spell_Holy_SearingLight'),
  ['신의 격노']=cast(2000,'Spell_Holy_Excorcism'),
  ['실리시드 피부병']=cast(2000,'Spell_Nature_NullifyDisease'),
  ['심홍색 손']=cast(4000,'Spell_Shadow_SiphonMana'),
  ['쑤울의 저주']=cast(2000,'Spell_Shadow_ShadowPact'),
  ['아루갈의 선물']=cast(2500,'Spell_Shadow_ChillTouch'),
  ['아르리아 소환']=cast(2500,'Spell_Nature_GroundingTotem'),
  ['아르코나린의 힘']=cast(4000,'Spell_Nature_AstralRecal'),
  ['아즈샤라 탑에서 순간이동']=cast(1000,'Spell_Nature_EarthBind'),
  ['아즈샤라 탑으로 순간이동']=cast(1000,'Spell_Nature_AstralRecalGroup'),
  ['악마 지배']=cast(3000,'Spell_Shadow_EnslaveDemon'),
  ['악마의 눈']=cast(1500,'Spell_Shadow_Charm'),
  ['악마의 차원문']=cast(500,'Spell_Arcane_TeleportOrgrimmar'),
  ['안광']=cast(2000,'Spell_Nature_CallStorm'),
  ['안투술의 치유의 물결']=cast(1000,'Spell_Holy_Heal02'),
  ['알 낳기']=cast(3000,'Spell_Holy_Dizzy'),
  ['암흑 약점']=cast(5000,'INV_Misc_QirajiCrystal_05'),
  ['암흑 회오리 II']=cast(3000,'Spell_Shadow_ShadeTrueSight'),
  ['암흑의 문']=cast(1000,'Spell_Shadow_SealOfKings'),
  ['암흑의 장막']=cast(1500,'Spell_Shadow_GatherShadows'),
  ['암흑의 점멸']=cast(500,'Spell_Shadow_DetectLesserInvisibility'),
  ['암흑의 치유']=cast(3500,'Spell_Shadow_ChillTouch'),
  ['암흑의 회복']=cast(2000,'Ability_Hunter_MendPet'),
  ['애쉬크롬비의 자물쇠 해제']=cast(4000,'Spell_Nature_MoonKey'),
  ['액체역학 낚시용 렌즈']=cast(5000,'INV_Misc_Spyglass_01'),
  ['야생의 회복력']=cast(3000,'Spell_Nature_Rejuvenation'),
  ['야수 겁주기']=cast(1500,'Ability_Druid_Cower'),
  ['야수 되살리기']=cast(10000,'Ability_Hunter_BeastSoothe'),
  ['야수 소환해제']=cast(5000,'Spell_Nature_SpiritWolf'),
  ['야수의 눈']=cast(2000,'Ability_EyeOfTheOwl'),
  ['약초채집']=cast(5000,'Spell_Nature_NatureTouchGrow'),
  ['약한 얼음 화살']=cast(2200,'Spell_Frost_FrostBolt02'),
  ['양 폭탄']=cast(2000,'Ability_Repair'),
  ['어둠의 순간이동']=cast(250,'Spell_Shadow_AntiShadow'),
  ['어둠의 폐수']=cast(5000,'Spell_Shadow_CreepingPlague'),
  ['어둠의 화살 불발']=cast(2000,'Spell_Shadow_ShadowBolt'),
  ['언데드 속박']=cast(1500,'Spell_Nature_Slow'),
  ['언데드 쇠똥구리 불러내기']=cast(1000,'Spell_Shadow_Contagion'),
  ['언데드 퇴치']=cast(1500,'Spell_Holy_TurnUndead'),
  ['얼음 결계']=cast(1300,'Spell_Frost_ChainsOfIce'),
  ['얼음 무덤']=cast(1500,'Spell_Frost_Glacier'),
  ['얼음 화살']=cast(3000,'Spell_Frost_FrostBolt02'),
  ['에체야키 소환']=cast(500,'Spell_Shadow_LifeDrain'),
  ['엘더베리 파이']=cast(1000,'INV_Misc_Food_10'),
  ['엘룬의 기원']=cast(1000,'Spell_Holy_Resurrection'),
  ['연발 얼음 화살']=cast(2000,'Spell_Frost_FrostBolt02'),
  ['연발탄 발사대 설치']=cast(2000,'INV_Misc_EngGizmos_03'),
  ['연쇄 치유']=cast(2500,'Spell_Nature_HealingWaveGreater'),
  ['열쇠']=cast(3000,'Spell_Fire_FireBolt'),
  ['영혼 물어뜯기']=cast(2000,'Spell_Shadow_SiphonMana'),
  ['영혼 소멸']=cast(4000,'Ability_Racial_Cannibalize'),
  ['영혼 흡수']=cast(2000,'Spell_Shadow_LifeDrain02'),
  ['영혼석 부활']=cast(3000,'Spell_Shadow_SoulGem'),
  ['영혼의 귀환']=cast(10000,'Spell_Nature_AstralRecal'),
  ['영혼의 현신']=cast(5000,'Spell_Totem_WardOfDraining'),
  ['예언 실현']=cast(500,'Spell_Shadow_Charm'),
  ['오색 비룡']=cast(3000,'INV_Misc_Head_Dragon_Black'),
  ['오염된 노움 치료']=cast(2000,'Spell_Holy_FlashHeal'),
  ['오염된 진흙']=cast(2000,'Spell_Shadow_CreepingPlague'),
  ['올빼미 변신']=cast(5000,'Spell_Nature_RavenForm'),
  ['요정의 불꽃']=cast(2000,'Spell_Nature_FaerieFire'),
  ['용암 덩어리 소환']=cast(4000,'Spell_Fire_LavaSpawn'),
  ['용암 폭발']=cast(1000,'Spell_Fire_FlameShock'),
  ['용천수']=cast(1500,'Spell_Frost_SummonWaterElemental'),
  ['용해된 금속']=cast(2000,'Spell_Fire_Fireball'),
  ['우레와같은 울부짖음']=cast(1500,'Spell_Fire_Fire'),
  ['원격 폭파']=cast(1000,'INV_Misc_StoneTablet_04'),
  ['원격조종 골렘 소환']=cast(3000,'Ability_Repair'),
  ['원소의 갑옷']=cast(1000,'Spell_Frost_Frost'),
  ['응보의 문장방패']=cast(1000,'INV_Shield_19'),
  ['이글거리는 불화살']=cast(1500,'Spell_Fire_FireBolt'),
  ['이어진 족쇄']=cast(1500,'Spell_Shadow_UnsummonBuilding'),
  ['일크루드의 수호물']=cast(5000,'Spell_Shadow_SummonVoidWalker'),
  ['임프 소환']=cast(10000,'Spell_Shadow_SummonImp'),
  ['자물쇠 따기']=cast(5000,'Spell_Nature_MoonKey'),
  ['자세 조정']=cast(2000,'INV_Gizmo_01'),
  ['자연 약점']=cast(5000,'INV_Misc_QirajiCrystal_03'),
  ['자연의 격노']=cast(1000,'Spell_Fire_FireArmor'),
  ['작은 붉은꽃잎덩굴손 심기']=cast(2000,'Spell_Shadow_DarkSummoning'),
  ['잡념']=cast(2000,'Spell_Nature_Earthquake'),
  ['재생']=cast(2000,'Spell_Nature_ResistNature'),
  ['전투 발구르기']=cast(500,'Ability_WarStomp'),
  ['정기 생성']=cast(3000,'INV_Misc_Food_09'),
  ['정비']=cast(7000,'INV_Gizmo_02'),
  ['정신 부패']=cast(2000,'Spell_Shadow_MindRot'),
  ['정의의 불길 켜짐']=cast(4000,'Spell_Holy_InnerFire'),
  ['정화된 음식 놓기']=cast(5000,'INV_Misc_Bowl_01'),
  ['조준 사격']=cast(3000,'INV_Spear_07'),
  ['주문 68']=cast(250,'Temp'),
  ['주술']=cast(2000,'Spell_Nature_Polymorph'),
  ['죽음과 부패']=cast(2000,'Spell_Shadow_DeathAndDecay'),
  ['죽음의 예고']=cast(1000,'Spell_Shadow_ShadeTrueSight'),
  ['죽음의 휴식']=cast(2000,'Spell_Shadow_Twilight'),
  ['지배']=cast(1000,'Spell_Shadow_ShadowWordDominate'),
  ['지옥마 소환']=cast(3000,'Spell_Nature_Swiftness'),
  ['지옥사냥개 소환']=cast(10000,'Spell_Shadow_SummonFelHunter'),
  ['지하쇠똥구리']=cast(1500,'Spell_Shadow_CarrionSwarm'),
  ['지하쇠똥구리 소환']=cast(2000,'Spell_Shadow_CarrionSwarm'),
  ['진한 산딸기 크림']=cast(1000,'INV_ValentinesChocolate02'),
  ['질병 강타']=cast(1500,'Spell_Nature_EarthBind'),
  ['질병 치료']=cast(2500,'Spell_Holy_NullifyDisease'),
  ['차원의 문: 스톰윈드']=cast(10000,'Spell_Arcane_PortalStormWind'),
  ['차원의 문: 썬더 블러프']=cast(10000,'Spell_Arcane_PortalThunderBluff'),
  ['차원의 문: 오그리마']=cast(10000,'Spell_Arcane_PortalOrgrimmar'),
  ['창공의 눈']=cast(1000,'Ability_Hunter_EagleEye'),
  ['채광']=cast(3200,'Trade_Mining'),
  ['천리안']=cast(2000,'Spell_Nature_FarSight'),
  ['천벌의 망치']=cast(1000,'Ability_ThunderClap'),
  ['천사의 유혹']=cast(1000,'INV_ValentinesChocolate01'),
  ['총 쏘기']=cast(100,'INV_Musket_04'),
  ['축소']=cast(3000,'Spell_Shadow_AntiShadow'),
  ['축제 기둥']=cast(10000,'Spell_Shadow_Twilight'),
  ['충격의 장막']=cast(1000,'INV_Gauntlets_31'),
  ['충격파']=cast(2000,'Ability_Whirlwind'),
  ['충전된 신비한 화살']=cast(7000,'Spell_Arcane_StarFire'),
  ['치명적인 독']=cast(3000,'Spell_Nature_CorrosiveBreath'),
  ['치유']=cast(3500,'Spell_Holy_Heal'),
  ['치유의 기원']=cast(3000,'Spell_Holy_PrayerOfHealing02'),
  ['치유의 물결']=cast(3000,'Spell_Nature_MagicImmunity'),
  ['치유의 손길']=cast(3500,'Spell_Nature_HealingTouch'),
  ['침투의 망치']=cast(1000,'Spell_Nature_CorrosiveBreath'),
  ['카드가의 자물쇠 해제']=cast(10000,'INV_Misc_Key_14'),
  ['카드라크의 깃발']=cast(2000,'INV_Banner_03'),
  ['칼날 갈기']=cast(1000,'Spell_Nature_Thorns'),
  ['코도 타기']=cast(3000,'INV_Misc_Head_Tauren_02'),
  ['쿠키의 요리']=cast(2000,'Spell_Holy_Heal'),
  ['퀘스트 - 트롤 영웅 소환']=cast(30000,'Temp'),
  ['퀘스트 주문']=cast(3000,'Spell_Nature_NatureTouchGrow'),
  ['크리그의 스타우트 맥주']=cast(1000,'INV_Drink_05'),
  ['타나리운 치료']=cast(750,'Spell_Nature_RemoveDisease'),
  ['타나리운의 치유']=cast(500,'Spell_Nature_MagicImmunity'),
  ['탈출의 명수']=cast(500,'Ability_Rogue_Trip'),
  ['테르보쉬의 부하 소환']=cast(4000,'Spell_Frost_Wisp'),
  ['특수 약화장치']=cast(2000,'Spell_Holy_SearingLight'),
  ['파도의 충돌']=cast(2000,'Spell_Frost_FrostNova'),
  ['펄볼그 변신']=cast(2000,'INV_Misc_MonsterClaw_04'),
  ['펠스트롬 부활']=cast(3000,'Spell_Totem_WardOfDraining'),
  ['폭죽 발사대 설치']=cast(2000,'INV_Musket_04'),
  ['폭풍 날개']=cast(1000,'INV_Misc_MonsterScales_14'),
  ['폭풍 화살']=cast(1000,'INV_Hammer_01'),
  ['폭풍칼날']=cast(250,'INV-Sword_53'),
  ['푸른 퀴라지 전차 소환']=cast(3000,'INV_Misc_QirajiCrystal_04'),
  ['피의 열망']=cast(2000,'Spell_Nature_BloodLust'),
  ['피의 저주']=cast(2000,'Spell_Shadow_RitualOfSacrifice'),
  ['하급 치유']=cast(2500,'Spell_Holy_LesserHeal'),
  ['하급 치유의 물결']=cast(1500,'Spell_Nature_HealingWaveLesser'),
  ['하급 투명화']=cast(3000,'Spell_Magic_LesserInvisibilty'),
  ['학카르의 산성 숨결']=cast(1000,'Spell_Nature_Acid_01'),
  ['학카르의 저주']=cast(2500,'Spell_Shadow_GatherShadows'),
  ['한여름 소시지']=cast(1000,'INV_Misc_Food_53'),
  ['함정 해제']=cast(2000,'Spell_Shadow_GrimWard'),
  ['허수아비 주문']=cast(20000,'Spell_Shadow_UnsummonBuilding'),
  ['현혹']=cast(1500,'Spell_Shadow_MindSteal'),
  ['혈액 감정']=cast(10000,'Spell_Lightning_LightningBolt01'),
  ['혼돈의 불길']=cast(1000,'Spell_Fire_WindsofWoe'),
  ['화염 강타']=cast(2200,'Spell_Fire_Fireball'),
  ['화염 균열']=cast(2500,'Spell_Fire_Fire'),
  ['화염 방사']=cast(1700,'Spell_Fire_Fire'),
  ['화염 숨결']=cast(5000,'Spell_Fire_Fire'),
  ['화염 약점']=cast(5000,'INV_Misc_QirajiCrystal_02'),
  ['화염구']=cast(3500,'Spell_Fire_FlameBolt'),
  ['화염포']=cast(1500,'Spell_Fire_FlameBolt'),
  ['환생']=cast(2000,'Spell_Nature_Reincarnation'),
  ['황천의 정령 소환']=cast(4000,'Spell_Shadow_GatherShadows'),
  ['횃불 던지기']=cast(1000,'Spell_Fire_Flare'),
  ['횃불의 저주']=cast(2000,'Ability_Creature_Cursed_03'),
  ['회전베기']=cast(2500,'Ability_Warrior_Cleave'),
  ['휘감는 덩굴']=cast(1000,'Spell_Nature_Earthquake'),
  ['휘감는 뿌리']=cast(1500,'Spell_Nature_StrangleVines'),
  ['휘날리는 장미']=cast(500,'INV_Misc_Dust_04'),
  ['휩쓸기']=cast(1500,'Spell_Nature_Thorns'),
  ['휩쓸기 공격']=cast(1000,'INV_Misc_MonsterScales_05'),
  ['흑마술사 소환']=cast(5000,'Spell_Shadow_RaiseDead'),
  ['희생']=cast(1000,'Spell_Holy_DivineIntervention'),
}
batch(5000,'Temp','Conjure Furis Felsteed DUMMY DND|Instill Lord Valthalak\'s Spirit DND|[PH] Buttress Activator|강력한 시포리움 폭약|개방의 룬|고르테쉬의 가면 놓기|골드샤이어 차원의 문|구린내 폭탄 탈취|구스의 봉화 설치|궤짝 열기|금고 열기|기둥 탐색|노획물 궤짝 열기|다군 소환|대형 시포리움 폭약|라이슨의 봉화 설치|랩터 깃털|마력 깃든 가이아 씨앗|마력 깃든 리조나이트 수정|마우리의 족쇄 풀기|멀베릭의 봉화 설치|무지막지한 강타|방어 기능 가동|뱀의 보석|베네딕트의 상자 여는 중|보주의 악마 소환|비밀 금고 여는 중|비포르의 봉화 설치|뿌리기|선술집 문 여는 중|소로시안 공포마 소환|소형 시포리움 폭약|소환 의식|스카라베 상자 여는 중|스트라솔름 우체통 여는 중|시간의 균열 재배열|실도르의 봉화 설치|실리시드의 알 채집|씨앗 심기|아케이나이트 해골 열쇠|악마의 곡괭이|암흑의 문지기 금고 여는 중|약병 채우기|연소|열기|영혼의 약탈자 깨우기|온기의 두루마리|우리 열기|유물 금고 여는 중|유물 조각 찾기|은 해골 열쇠|이룩소스의 손|이크만의 봉화 설치|잃어버린 역사의 지팡이|자물쇠 열기|자신 부활|제즈톨의 봉화 설치|주문 5967|진은 해골 열쇠|집중 중|천상의 무아지경|큰 스카라베 상자 여는 중|펜던트 놓기|퓨마 우리 열쇠|황금 해골 열쇠|횃불 결합|흰개미 잡는 중|흰개미 통 열기')
batch(3000,'Temp','Fix Ritual Bell (DND)|Fix Ritual Candle (DND)|갈기턱 소환|결합|고블린 카메라 연결|구슬 사용|균열 만들기|그랄크 포획|냉기 오일|노움 카메라 연결|둔기 무기 강화|둔기 무기 강화 II|둔기 무기 강화 III|둔기 무기 강화 IV|둔기 무기 강화 V|마법의 견지|마술사 오일|메보크의 음료|무기 연마|무기 연마 II|무기 연마 III|무기 연마 IV|무기 연마 V|반짝이는 마나 오일|반짝이는 마술사 오일|붕괴|성스러운 무기|셀그라 다크쏜 효과|셀레브라스 두루마리 낭독|소환의 문장 부르기|스모키의 특수혼합물 설치|시간 정지|악마 소환의 횃불|암흑 오일|연마된 무기 - 치명타|예언의 탐지기 놓기|육중한 박격포|응보의 불길|의식 재시작|자연의 조화|지옥의 보석|채우기|초승달발톱 소환|최하급 마나 오일|최하급 마술사 오일|축복받은 마술사 오일|퀘스트 - 셀그라 다크쏜 주문|크로쉬우스 불꽃 붙이기|폭탄 로켓|하급 마나 오일|하급 마술사 오일|회전 트리거')
batch(1000,'Temp','Ivus Teleport Visual DND|Ruul Snowhoof Shapechange (DND)|Summon Thelrin DND|Vipore Cat Form DND|[PH] Cystal Bazooka|감지력 향상|강당 학생 변신|계급장 제거|나그마라의 사랑의 물약|네파리우스 공격 001|넵튤론의 상|노즈도르무 혈족 평판 +1000|녹색용 변신|닫는 중|달궈지지 않은 고대의 검 놓기|독액 퍼붓기|명예 점수 +138|명예 점수 +228|명예 점수 +378|명예 점수 +398|명예 점수 +50|명예 점수 +82|물의 정기 - 화산 심장부 룬 탐지|부화장 알 불안정|붉은용 변신|생명력 회복|순간이동: 다르나서스|시험용 파멸의 짖음|아탈라이 제단|영원의 불꽃 끄기|와로쉬의 변신|용서|우로크 소환|유물 더미 놓기|저주의 지팡이 부르기|전격|주문 반사|축복의 지팡이 부르기|칼라란 횃불 만들기|퀘스트 - 순간이동|큐피드의 화살|큐피드의 화살 쏘기|평판 - 가젯잔 +500|평판 - 눈망루 마을 +500|평판 - 무법항 +500|평판 - 안퀴라즈 사원 보스|평판 - 톱니항 +500|평판 증가|푸른용 변신|황홀한 피리소리')
batch(5000,'INV_Misc_Bomb_05','NG-5 폭탄 (적) 설치|NG-5 폭탄 (청) 설치')
batch(2000,'INV_Misc_Bowl_01','PX83-수수께끼장치 만들기|구린내 폭탄 던지기')
batch(2000,'Temp','Rimblat Grows Flower DND|계곡천둥매의 영혼 소환|고대의 정령 소환|군터의 환영 소환|그롬골로 순간이동|그롬의 공물|님보야의 무거운 창 박기|독의 파멸|메네실 항구로 순간이동|메리스라의 각성|무법항으로 순간이동|발툴로 순간이동|부화장 새끼용 소환|불 끄기|빈 축제 잔|빛의 보호막|사냥개 풀기|사무엘의 유골 묻기|새끼용 속박장치 900|순간이동: 골드샤이어|순간이동: 그늘숲|순간이동: 나무정령|순간이동: 노스샤이어 수도원|순간이동: 다크샤이어|순간이동: 등대|순간이동: 묘지|순간이동: 문브룩|순간이동: 병영|순간이동: 붉은십자군 수도원|순간이동: 서부 몰락지대|순간이동: 앤빌마|순간이동: 엘윈 숲|술취한 정비공|아루갈 주문|아리고스의 복수|아우버다인으로 순간이동|아케이나이트 부표 설치|아쿠에멘타스 소환|악령의 숲으로 순간이동|언더시티로 순간이동|오그리마로 순간이동|오닉시아의 새끼용 소환|오지 폭발|온도계 읽기|용암의 비|우로크 부하 소멸|우로크에게 도전하기|우미의 설인 풀어주기|우서의 공물|인장 놓기|일격|임프 풀어놓기|주문 142|주문 6272|지비 풀어놓기|지비의 소환|차원의 문|채워진 속박의 상자|크리처 특별|타락한 레드패스|탄생|탤런 죽음|테라모어로 순간이동|톱니항으로 순간이동|투명 함정|파괴의 주문|학카르의 심장|함정 설치|해일의 제단으로 순간이동')
batch(20000,'Temp','Sapphiron DND|아티쉬 정화')
batch(1000,'Spell_Arcane_Blink','Syndicate Tracker (MURP) DND|소환|청지기 순간이동')
batch(1500,'Temp','Windsor Death DND|다리뼈 구부리기|보물 소환|여명의 계략 놓기|유령 유인기 설치|코발트 채광')
batch(10000,'Temp','Windsor Reading Tablets DND|고대 문자 끌기|귀환|꿈의 균열 생성|노움 순간이동기|라젤리크 소환|레이지클로 해방|사스라의 제물|소환의 제단 생성|소환진 창조|썬더혼 우물 정화|암흑쐐기 소환|와일드메인 우물 정화|윈터후프 우물 정화|유령 유인기 파괴|이부스의 소환|자연의 조화 실패|천둥쐐기 소환|프리즘 보호막 소환|황천의 부름')
batch(2000,'Spell_Shadow_Teleport','가두기|수정 섬광')
batch(3000,'Ability_Rogue_Disguise','가루바위 트로그 변장|검은무쇠 드워프 변장|남쪽바다해적단 변장|달라란 마술사 변장|데피아즈단 변장|비밀결사대 변장|여사제 티리오나 환영|오크 일꾼 변장|인간 농부 변장|티리온 환영')
batch(5000,'Spell_Holy_GreaterHeal','가슴보호구 임시 마법부여 - 최하급 정신력|가슴보호구 임시 마법부여 - 하급 정신력|가슴보호구 임시 마법부여 - 하급 흡수|가슴보호구 임시 마법부여 - 흡수|망토 임시 마법부여 - 최하급 저항력|망토 임시 마법부여 - 하급 보호|무기 임시 마법부여 - 야수 사냥 전문화')
batch(2000,'Spell_Shadow_AntiShadow','가시의 저주|암흑스승의 저주')
batch(500,'Ability_Ensnare','갈고리 그물|전기 그물')
batch(3000,'Spell_Nature_Lightning','갈래 번개|극성 변환|번개 화살')
batch(3000,'Ability_Mount_BlackDireWolf','갈색 늑대|검은 늑대|검은 전투늑대|날쌘 갈색 늑대|붉은 늑대|회갈색 늑대')
batch(3000,'Ability_Mount_MountainRam','갈색 산양|검은 산양|검은 전투산양|날쌘 갈색 산양|날쌘 회색 산양|날쌘 흰색 산양|서리 산양|스톰파이크 전투산양|푸른 산양|회색 산양|흰색 산양')
batch(3000,'Ability_Mount_Kodo_03','갈색 코도|거대한 갈색 코도')
batch(3000,'Ability_Mount_Undeadhorse','갈색 해골마|녹색 해골군마|보라색 해골 군마|붉은 전투해골마|붉은 해골마|죽음의 군마|푸른 해골마|해골 전투마|해골마')
batch(1000,'Ability_Seal','갈색나무뱀 소환|감쪽같은 기계개구리 소환|검은고양이 소환|검은얼룩고양이 소환|검은왕뱀 소환|고아 소환|고양이 풀어놓기|구르키 소환|기계닭 소환|긴날개앵무 소환|꿀꿀이 소환|날쌘돌이 소환|녹색물뱀 소환|눈덧신토끼 소환|눈서리뱀 소환|디아블로 소환|땅다람쥐 소환|릴 스모키 소환|망치머리 무쇠턱거북 소환|매부리 무쇠턱거북 소환|머키 소환|메스꺼운 수액덩어리 소환|무쇠턱 장수거북 소환|바퀴벌레 소환|불그물거미 소환|붉은띠뱀 소환|붉은뱀 소환|붉은앵무 소환|뿔개구리 소환|새끼 검은늑대 소환|새끼 백호 소환|새끼 요정용 소환|새끼 판다 소환|새끼 화살요정용 소환|새끼 히포그리프 소환|샴고양이 소환|섬개구리 소환|솔부엉이 소환|솜꼬리토끼 소환|아기 상어 소환|안코나닭 소환|알비노 무쇠턱거북 소환|양계장닭 소환|엘프 위습 소환|오염된 집고양이 소환|온순한 기계설인 소환|올리브 무쇠턱거북 소환|왕관앵무 소환|유리금강앵무 소환|유황앵무 소환|은빛띠고양이 소환|작은 녹색 새끼용|작은 붉은 새끼용|작은 붉은 새끼용 소환|작은 암흑 새끼용 소환|작은 에메랄드 새끼용 소환|작은 청동 새끼용 소환|작은 청색 새끼용 소환|저글링 소환|점박이토끼 소환|주황띠고양이 소환|주황얼룩고양이 소환|줄무늬뱀 소환|쥬블링 소환|찍찍이 소환|청개구리 소환|초록금강앵무 소환|초원닭 소환|큰뿔부엉이 소환|터키 소환|폭탄 소환|폴리 소환|푸른뱀 소환|플리머스록 소환|하얀집고양이 소환|황소개구리 소환|흰부엉이 소환')
batch(3000,'Ability_Mount_RidingHorse','갈색마|날쌘 갈색마|날쌘 백마|날쌘 황토마|백마|적마|적토마|황토마')
batch(3000,'Ability_Mount_JungleTiger','갈색퓨마|날쌘 여명호랑이|날쌘 줄리안 호랑이|뱅갈호랑이|원시표범|표범|황금퓨마')
batch(1000,'Spell_Nature_SlowPoison','감독 독|속도 저하 독')
batch(3000,'Spell_Shadow_CreepingPlague','감염의 타액|진흙 곰팡이')
batch(1000,'Spell_Fire_SelfDestruct','강도 높은 다이너마이트|강한 다이너마이트|검은무쇠 폭탄|고블린 박격포|고폭탄|다이너마이트|대형 구리 폭탄|미스릴 파편 폭탄|샤크람의 불길|소형 청동 폭탄|일반 다이너마이트|조밀한 다이너마이트|천연 구리 폭탄|천연 다이너마이트|철제 수류탄|초보자용 다이너마이트|큰 철제 폭탄|큰 청동 폭탄|토륨 수류탄')
batch(6000,'Temp','강력한 수정|정화된 물 뿌리기')
batch(3000,'Ability_Mount_MechaStrider','강철 기계타조|검은 전투기계타조|날쌘 노란색 기계타조|날쌘 녹색 기계타조|날쌘 흰색 기계타조|녹색 기계타조|보라색 기계타조|빨간 기계타조|적청색 기계타조|투명청색 기계타조|푸른 기계타조|형광녹색 기계타조|흰색 기계타조')
batch(3000,'Ability_Mount_Kodo_01','거대한 회색 코도|거대한 흰색 코도|검은 전투코도|회색 코도')
batch(10000,'Spell_Shadow_LifeDrain','거미 신수 소환|미즈라엘 소환')
batch(2000,'Spell_Nature_EarthBind','거미줄 휘감기|돌풍|지혜의 시험')
batch(3000,'Ability_Mount_NightmareHorse','검은 전투군마|흑마')
batch(3000,'Ability_Mount_Raptor','검은 전투랩터|검은색 랩터|날쌘 녹색 랩터|날쌘 래즈자쉬 랩터|날쌘 주황색 랩터|날쌘 푸른 랩터|녹색 랩터|보라색 랩터|붉은 점박이 랩터|상아색 랩터|청록색 랩터')
batch(3000,'Ability_Mount_BlackPanther','검은 전투호랑이|날쌘 안개호랑이|날쌘 폭풍호랑이|점박이흑호|줄무늬흑호|흑호')
batch(500,'Temp','검은무쇠단 맥주잔 던지기|바일줄기 덩굴나무 회복|벼려지지 않은 인장 놓기|부하 소환|부화장 알 얼리기|부화장 알 얼리기 - 견본|부화장 알 채집|속박의 상자 설치|아이나샤의 화살|엘룬의 양초|정령 소멸|주문 15750|주시|줄파락 징 울리기|징|카랑의 깃발 놓기|폭죽|화톳불에 연료 넣기')
batch(1000,'Spell_Shadow_Metamorphosis','검은무쇠단 지뢰|고블린 지뢰|기계 다람쥐')
batch(5000,'Spell_Nature_Purge','검은손부대 고참병 소환|검은손부대 공포술사 소환|달라란 사술사 소환|수호기사 소환|수호병 소환')
batch(3000,'Ability_Mount_WhiteDireWolf','겨울 늑대|광포한 늑대|날쌘 회갈색 늑대|날쌘 회색 늑대|북극 늑대|전투 서리늑대|회색 늑대')
batch(1000,'Ability_Ambush','겨울도끼부족의 지혜|라이슨의 천리안')
batch(1500,'Spell_Nature_Sleep','겨울잠|수면')
batch(4000,'Spell_Nature_Purge','고대의 영혼 소환|전기 충격')
batch(7000,'Temp','고대인 부르기|응급 치료|탁본 도구')
batch(1000,'INV_Drink_03','고르독 그린그로그주|럼지 럼주')
batch(3000,'Spell_Nature_NullifyDisease','고열병|정신 마비 독|정신 마비 독 II|정신 마비 독 III')
batch(5000,'Spell_Fire_SelfDestruct','공병 폭발|폭발|해골 광부 폭발')
batch(10000,'Spell_Arcane_PortalIronForge','공주의 소환문|차원의 문: 아이언포지')
batch(3000,'Spell_Shadow_ShadowBolt','공허의 화살|어둠의 화살|연발 어둠의 화살')
batch(1000,'Spell_Fire_Immolation','광신도의 칼날|화염 보호막|화염 보호막 II|화염 보호막 III|화염 보호막 IV')
batch(1000,'Ability_Racial_Cannibalize','광포한 포효|위압적인 포효|위협의 포효')
batch(2000,'Spell_Shadow_CallofBone','구역질 역병|떠도는 역병|부패의 사격|역병 구름')
batch(10000,'Spell_Holy_Resurrection','구원|부활|생명의 징표')
batch(1300,'Spell_Shadow_ChillTouch','굶주린 검은늑대 부르기|늑대 망령 부르기|사나운 검은늑대 부르기')
batch(10000,'INV_Misc_Rune_01','귀환석|블라이의 탈출')
batch(4000,'Spell_Shadow_LifeDrain','그리움|예니쿠의 해방|추의 퀘스트 주문')
batch(2000,'Spell_Holy_HarmUndeadAura','급성 전염병|민첩성 쇠약|정기 쇠약|힘 쇠약')
batch(2000,'Ability_Poisons','기생|독 묻은 작살')
batch(2000,'Spell_Fire_SelfDestruct','기절 폭탄|기절 폭탄 공격|불폭풍|악몽의 물건 던지기|애쉬크롬비의 순간이동|죽음의 폐광 다이너마이트|폭탄')
batch(2300,'Temp','깃발 꼽기|신호 횃불 놓기')
batch(2000,'Spell_Shadow_Charm','까마귀발톱의 주술|위협의 눈')
batch(2000,'Spell_Nature_Sleep','나랄렉스의 악몽|수정의 자장가')
batch(2000,'Spell_Fire_SealOfFire','나이트메어의 환영 소환|떠도는 환영 소환')
batch(3000,'Ability_Mount_WhiteTiger','날쌘 겨울빙호|빙호|점박이빙호|줄무늬빙호')
batch(2000,'Spell_Shadow_ChillTouch','날카로운 그림자|소각|죽음의 손짓')
batch(1000,'Spell_Frost_WizardMark','냉기 마법 저항|암흑 마법 저항')
batch(3000,'Ability_Mount_Kodo_02','녹색 코도|청색 코도')
batch(2000,'Spell_Shadow_LifeDrain','농담하기|이샤무헤일 꾀어내기')
batch(10000,'Spell_Fire_SelfDestruct','눈망루 순간이동기|파열')
batch(2000,'Spell_Frost_IceStorm','눈보라|마나 폭풍')
batch(3000,'Spell_Nature_SpiritWolf','늑대 정령|야수 정령|야수 정령 II')
batch(1000,'Spell_Shadow_Teleport','늑대 환영 소환|대규모 무효화|반사의 보호막|환상의 꿈의감시자 소환|희미한 망령 소환')
batch(2500,'Spell_Shadow_BlackPlague','늪수액괴물 소환|분열')
batch(2000,'Spell_Magic_LesserInvisibilty','단체 순간이동|현신의 주문서|희생자 변신')
batch(2000,'Spell_Shadow_AntiMagicShell','대마법 보호막|이몰타르의 눈')
batch(3000,'Ability_Temp','대지의 정령|불의 정령')
batch(2000,'Spell_Nature_Lightning','도마뱀 번개|번개 숨결|불꽃')
batch(2500,'Spell_Nature_CorrosiveBreath','독액|독액 뱉기|독액 화살|독화살|부식성 독액|수액 화살|증오의 독침')
batch(2000,'Spell_Shadow_RaiseDead','되살아난 하인 소환|좀비 소환|해골 소환')
batch(1500,'Spell_Nature_Earthquake','드워프 깨어남|아카에다스 깨어남')
batch(1000,'Spell_Shadow_LifeDrain','떠도는 물의 정령 추방|떠도는 불의 정령 추방|떠도는 천둥 정령 추방|손등치기|피의 울부짖음')
batch(3000,'INV_Misc_MonsterClaw_02','랩터의 기민함|알 파괴')
batch(1000,'INV_Drink_04','럼지 럼주 다크|럼지 럼주 블랙 라벨')
batch(3000,'INV_Ammo_Bullet_03','로켓 발사|유도탄 발사')
batch(2500,'Temp','링고 살리기|막사 파괴|새끼 검은늑대 사로잡기|샤이로탐 불러내기')
batch(3000,'Spell_Shadow_ManaBurn','마나 연소|연쇄 연소')
batch(4000,'Temp','마법사의 로브 만들기|마법사의 보주 만들기|미끼 달기|에다나 헤이트탈론 소환|퇴마 의식|퇴마 저주|폐기물 수집|현신 소멸')
batch(1500,'Spell_Nature_CorrosiveBreath','마비의 독|부식성 독')
batch(3000,'Ability_Rogue_DualWeild','맹독|맹독 II|맹독 III|맹독 IV|맹독 V')
batch(5000,'Spell_Shadow_LifeDrain','머리와 대화하기|예언의 물 생성|정화의 토템 생성')
batch(1000,'Spell_Nature_Sleep','먹물 뿌리기|오물 던지기|진흙 던지기')
batch(1500,'Spell_Magic_PolymorphPig','멧돼지 정령 소환|변이: 돼지')
batch(2000,'Ability_Marksmanship','명사수 사격|위장 사격')
batch(2000,'Spell_Nature_Cyclone','모래 돌풍|회오리 바람')
batch(1300,'Temp','모르로갈 마법부여|불꽃 가루|연고 바르기|탐라의 묘목')
batch(1000,'Spell_Shadow_CurseOfMannoroth','무력화 저주|부정의 저주|사술')
batch(1000,'Spell_Frost_Wisp','물거품|싸늘한 숨결')
batch(2000,'Spell_Shadow_CurseOfAchimonde','물건 부수기|큰 물건 부수기')
batch(2000,'Spell_Misc_Drink','물약 던지기|재보급')
batch(3000,'Spell_Holy_Heal','물약 마시기|최하급 물약 마시기')
batch(3000,'Ability_GolemStormBolt','바위 던지기 II|포격|포격 II')
batch(5000,'INV_Misc_Orb_03','반짝이는 미끼|액체역학 물고기 유인기|왕구더기|화려한 미끼')
batch(10000,'Spell_Fire_Fire','밝은 모닥불|작은 모닥불')
batch(2000,'Spell_Nature_Drowsy','밴시의 저주|부패의 손길')
batch(2000,'Spell_Shadow_Possession','밴시의 통곡|정기 훔치기')
batch(30000,'Spell_Shadow_LifeDrain','뱀의 정화|예언 보기')
batch(2000,'Spell_Fire_Incinerate','벌목기 방어구 녹이기|암흑의 불길')
batch(1000,'Spell_Shadow_AntiShadow','부두 주술|암흑 보호막|치유의 저주')
batch(2000,'Spell_Shadow_CurseOfMannoroth','부족의 저주|쇠약')
batch(3000,'Spell_Fire_SelfDestruct','불기둥|불의 쐐기|왕폭탄|이글거리는 불꽃|지역 태우기|지옥의 껍질|지옥의 불길|지옥의 불길 II|지옥의 불길 III|화염 폭발')
batch(6000,'Spell_Fire_Fireball02','불덩이 작열|영혼의 불꽃')
batch(2000,'Spell_Fire_Fire','불씨 소환|살아있는 불꽃 소환|살점 태우기|용암 작열|주문 10771|차량 손상')
batch(5000,'Spell_Shadow_EvilEye','불어넣는 중|킬로그의 눈')
batch(2000,'Spell_Shadow_SummonInfernal','불지옥|지옥불정령 하수인 소환')
batch(1500,'Spell_Fire_SoulBurn','불타는 고통|불태우기')
batch(3000,'Spell_Fire_FireBolt02','불화살 II|불화살 III|불화살 IV')
batch(1500,'Spell_Holy_FlashHeal','빛의 섬광|순간 치유')
batch(500,'Ability_ImpalingBolt','뾰족 쐐기|연발 뾰족 쐐기')
batch(2500,'INV_Misc_Bowl_01','사자 시체 놓기|수정점 그릇 만들기|유혹의 미끼 달기|트레샤돈 시체 놓기')
batch(3000,'Spell_Nature_Invisibilty','상급 투명화|신속 부여|투명화')
batch(1500,'Spell_Shadow_LifeDrain02','생명력 흡수|침몰의 어둠')
batch(3000,'INV_Stone_04','생명석 창조 (상급)|생명석 창조 (중급)|생명석 창조 (최상급)|생명석 창조 (최하급)|생명석 창조 (하급)')
batch(4500,'Temp','샤이의 종|케를로니안 깨우기')
batch(1000,'Spell_Magic_LesserInvisibilty','샤크람의 저주|순간이동')
batch(1000,'Ability_Marksmanship','석궁 발사|총 발사|활 발사')
batch(1000,'Spell_Shadow_ShadowPact','섬뜩한 갈퀴발톱|스탈반의 저주|티미의 저주')
batch(2000,'Spell_Holy_Renew','소생|줄리의 축복')
batch(3000,'Spell_Frost_ManaRecharge','솔 H|솔 L|솔 M|솔 U')
batch(1000,'Spell_Shadow_MindSteal','쇠약한 마음|쇠약한 마음 II|쇠약한 마음 III')
batch(3000,'Ability_Poisons','순간 효과 독|순간 효과 독 II|순간 효과 독 III|순간 효과 독 IV|순간 효과 독 V|순간 효과 독 VI')
batch(2000,'Spell_Shadow_Haunting','시슬네틀 흡수|영혼의 파괴자')
batch(1000,'Spell_Shadow_RaiseDead','시체 되살리기|아탈라이부족 해골 소환')
batch(1500,'Spell_Holy_Silence','신비의 폭탄|침묵')
batch(1000,'Spell_Holy_MagicalSentry','신비한 정신력 II|신비한 정신력 III|신비한 정신력 IV|신비한 정신력 V')
batch(1500,'Spell_Fire_SealOfFire','신속한 냉기계 수호|신속한 화염계 수호')
batch(1000,'Spell_Shadow_Fumble','실수|실수 II|실수 III')
batch(1500,'Spell_Shadow_UnholyFrenzy','쑤울의 분노|정신 분열|흑사병의 저주')
batch(1500,'Spell_Fire_Volcano','아우로 잠수|잠수')
batch(3000,'Spell_Shadow_Haunting','암흑의 속삭임|헬쿨라의 꼭두각시 소환')
batch(2000,'Spell_Shadow_Fumble','암흑의 시야|일깨움')
batch(1000,'Spell_Nature_Regeneration','야수의 발톱|야수의 발톱 II|야수의 발톱 III')
batch(1500,'Spell_Shadow_Cripple','에너지 흡수|추방')
batch(5000,'Spell_Nature_EarthBindTotem','엠버시어 시작|울다만')
batch(3000,'Ability_TheBlackArrow','연발 사격|연발 사격 II')
batch(3000,'Spell_Fire_FlameBolt','연발 화염구|화염액')
batch(2500,'Spell_Nature_ChainLightning','연쇄 번개|연쇄 벼락')
batch(3000,'Spell_Shadow_ShadowWordDominate','영혼의 지배|정신 지배')
batch(2000,'Spell_Shadow_BlackPlague','유령 출몰|절규하는 환영')
batch(2000,'Spell_Fire_Immolation','이글거리는 불길|제물')
batch(500,'Spell_Fire_Fireball02','자연의 불꽃|향료 박격포')
batch(4500,'Spell_Holy_Restoration','자칼의 번역|탈바쉬의 목걸이 수리')
batch(7000,'Spell_Fire_SelfDestruct','자폭|화염 돌풍')
batch(4000,'Ability_Marksmanship','장거리 사격 II|장거리 사격 III')
batch(3000,'Spell_Nature_MoonGlow','정신력 보충|정신력 보충 II')
batch(3000,'Spell_Shadow_UnsummonBuilding','죽음의 손길|트렐레인의 얼어붙는 손길')
batch(2000,'Spell_Nature_AbolishMagic','차원의 등불|천벌|피해 증폭')
batch(10000,'Spell_Arcane_PortalDarnassus','차원의 문: 다르나서스|파멸의 의식')
batch(10000,'Spell_Arcane_PortalUnderCity','차원의 문: 언더시티|차원의 문: 카라잔')
batch(2000,'Spell_Holy_LayOnHands','최상급 치유의 수호물|치유의 수호물')
batch(1000,'Spell_Holy_Heal','치유의 언어|치유의 언어 II')
batch(3000,'Spell_Holy_BlessingOfProtection','치유의 원|프라우드무어의 방어')
batch(5000,'Trade_Fishing','코도 유인기|큰지렁이')
batch(1000,'Spell_Fire_Fireball02','폭발 사격|폭파 사격')
batch(1000,'Spell_Fire_Fireball','화염 채찍|화염계 증폭|화염의 징표')
DFUI_Libs.interrupts={
  ["방패 가격"] = true,
  ["자루 공격"] = true,
  ["발차기"] = true,
  ["대지 충격"] = true,
  ["전투 발구르기"] = true,
  ["충격의 일격"] = true,
  ["돌진 기절"] = true,
  ["봉쇄 기절"] = true,
  ["심판의 망치"] = true,
  ["비열한 습격"] = true,
  ["후려치기"] = true,
  ["급소 가격"] = true,
  ["침묵"] = true,
  ["마법 차단"] = true,
  ["마법 차단 - 침묵"] = true,
  ["강타"] = true,
  ["공포"] = true,
  ["공포의 울부짖음"] = true,
  ["영혼의 절규"] = true,
  ["위협의 외침"] = true,
  ["별빛 화살 기절"] = true,
  ["복수 기절"] = true,
  ["충격포 연마"] = true,
  ["충돌"] = true,
  ["화염 파열"] = true,
  ["의식 상실"] = true,
  ["기절"] = true,
  ["철퇴 기절 효과"] = true,
  ["대지진"] = true,
  ["참회"] = true,
  ["산탄 사격"] = true,
  ["실명"] = true,
  ["겨울잠"] = true,
  ["비룡 쐐기"] = true,
  ["천연 구리 폭탄"] = true,
  ["대형 구리 폭탄"] = true,
  ["소형 청동 폭탄"] = true,
  ["대형 청동 폭탄"] = true,
  ["대형 철제 폭탄"] = true,
  ["미스릴 파편 폭탄"] = true,
  ["고폭탄"] = true,
  ["검은무쇠 폭탄"] = true,
  ["철제 수류탄"] = true,
  ["M73 수류탄"] = true,
  ["토륨 수류탄"] = true,
  ["고블린 박격포"] = true,
}
DFUI_Libs.class={
  ["흑마법사"] = "WARLOCK",
  ["전사"] = "WARRIOR",
  ["사냥꾼"] = "HUNTER",
  ["마법사"] = "MAGE",
  ["사제"] = "PRIEST",
  ["드루이드"] = "DRUID",
  ["성기사"] = "PALADIN",
  ["주술사"] = "SHAMAN",
  ["도적"] = "ROGUE",
}
DFUI_Libs.judgements={
  ["정의의 심판"] = true,
  ["빛의 심판"] = true,
  ["지혜의 심판"] = true,
  ["성전사의 심판"] = true,
}
DFUI_Libs.debuffs={
  ['감속']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['강타']={[1]=2.0,[2]=3.0,[3]=4.0,[0]=4.0,},
  ['겨울잠']={[1]=20.0,[2]=30.0,[3]=40.0,[0]=40.0,},
  ['공포']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['공포의 울부짖음']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['괴롭히기']={[1]=10.0,[2]=20.0,[3]=30.0,[0]=30.0,},
  ['급소 가격']={[1]=0,[2]=1.0,},
  ['기절시키기']={[1]=25.0,[2]=35.0,[3]=45.0,[0]=45.0,},
  ['기절의 일격']={[1]=4.0,[2]=8.0,[0]=8.0,},
  ['기절의 폭발']={[1]=3.0,[2]=5.0,[0]=5.0,},
  ['달빛 섬광']={[1]=9.0,[2]=12.0,[3]=12.0,[4]=12.0,[5]=12.0,[6]=12.0,[7]=12.0,[8]=12.0,[9]=12.0,[10]=12.0,[0]=12.0,},
  ['변이']={[1]=20.0,[2]=30.0,[3]=40.0,[4]=50.0,[0]=50.0,},
  ['부패']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=18.0,[5]=18.0,[6]=18.0,[7]=18.0,[0]=18.0,},
  ['분쇄']={[1]=9.0,[2]=12.0,[3]=15.0,[4]=18.0,[5]=21.0,[6]=21.0,[7]=21.0,[0]=21.0,},
  ['수면']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['신비한 화살']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=5.0,[5]=5.0,[6]=5.0,[7]=5.0,[8]=5.0,[0]=5.0,},
  ['심판의 망치']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=6.0,[0]=6.0,},
  ['야수 겁주기']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['언데드 속박']={[1]=30.0,[2]=40.0,[3]=50.0,[0]=50.0,},
  ['언데드 퇴치']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['얼음 결계']={[1]=15.0,[2]=20.0,[0]=20.0,},
  ['얼음 화살']={[1]=5.0,[2]=6.0,[3]=6.0,[4]=7.0,[5]=7.0,[6]=8.0,[7]=8.0,[8]=9.0,[9]=9.0,[10]=9.0,[11]=9.0,[0]=9.0,},
  ['얼음의 덫']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['위협의 포효']={[1]=5.0,[2]=30.0,[3]=30.0,[4]=30.0,[5]=30.0,[0]=30.0,},
  ['주문 잠금']={[1]=6.0,[2]=8.0,[0]=8.0,},
  ['천둥벼락']={[1]=10.0,[2]=14.0,[3]=18.0,[4]=22.0,[5]=26.0,[6]=30.0,[0]=30.0,},
  ['추방']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['화염구']={[1]=4.0,[2]=6.0,[3]=6.0,[4]=8.0,[5]=8.0,[6]=8.0,[7]=8.0,[8]=8.0,[9]=8.0,[10]=8.0,[11]=8.0,[12]=8.0,[0]=8.0,},
  ['휘감는 뿌리']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=21.0,[5]=24.0,[6]=27.0,[0]=27.0,},
}
fixed(300.0,'AE Charm|검은 마르두크 소환|검은뿔의 저주|게헨나스의 저주|구역질 역병|굴거미 독|날카로운 독침|능력 붕괴|독 가시|떠도는 역병|루시프론의 저주|마나 점화|망각의 저주|민첩성 쇠약|부식성 산|부패의 병균|부패의 사격|분노의 포효|분열|상처 감염|샤즈라의 저주|아루갈의 선물|악마 지배|어둠의 에너지|어둠의 저주|어둠의 폐수|오물 질병|오색 돌연변이|원소의 저주|유령 출몰|익사|절규하는 환영|청각 마비|횃불의 저주|힘 쇠약')
fixed(60.0,'Hunter Epic Anti-Cheat DND|감독관의 독|결단력 저하|귀신나무의 저주|기계 조종|난도질 검|다로우샤이어 영혼 소환|독 감염|독 묻은 작살|무력의 외침|방사능 오염|방어구 녹이기|부식성 수액|살점 태우기|섬뜩한 갈퀴발톱|소각|신성한 가르기|아늑한 장작불|암흑스승의 저주|약화|영혼의 지배|우레망치의 저주|정령 군주의 저주|정신 지배|죽음의 손짓|진흙 곰팡이|차원의 등불|침몰|카자크의 징표|특수 독액|티미의 저주|파멸의 저주|학카르의 산성 숨결|해방된 영혼 소환|화염 촉발|황폐의 그림자|흡혈의 선물')
fixed(600.0,'Summon Isalien DND|Summon Jarien and Sothos DND|Summon Kormok DND|Summon Lord Valthalak DND|Summon Mor Grayhoof DND|Summon Thelrin DND|Summon Various DND|가시|광견병|복수|부패병|부패한 정신|상급 투명체 감지|송장 벌레|수중 호흡|스탈반의 저주|열병|잡념|저주받은 피|피의 저주|현신의 주문서|혈족의 고통: 녹|혈족의 고통: 적|혈족의 고통: 청|혈족의 고통: 청동|혈족의 고통: 흑')
fixed(55.0,'Windsor Dismisses Horse DND')
fixed(7200.0,'[PH] Crystal Corpse Timer|용사냥꾼 재집결의 외침|잔달라의 기백')
fixed(30.0,'가두기|감독 독|갑옷 으깨기|거미독|검은 화살|고리쉬 수액|공명의 단검|광폭화|굴복의 변신|귀부인의 은총|까마귀발톱의 주술|나락시스의 거미줄|노예감독의 지팡이|뇌손상|대학살의 비수|더크의 비망독|독|독병|땅벌레 수액|뜨거운 용암|마법 폭주|마비|맹독가죽 독|맹렬한 공격|맹렬한 공격 II|맹렬한 공격 III|맹렬한 공격 IV|맹렬한 공격 V|무모한 돌진|방어구 가르기|방패 (PT)|베크니스 수정|부식성 독|부패의 숨결|붉은꽃잎 독|사기 저하|사기의 외침|산성 독액|산성 물질 끼얹기|산성 진흙|생명력 착취|성전사의 일격|쇠약한 마음|쇠약한 마음 II|쇠약한 마음 III|실수|실수 II|실수 III|썩은 이빨|아탈라이 독|악몽의 피조물|약점 노출|약화의 질병|언어의 저주|에스칸다르의 갈퀴|영혼의 약탈자|영혼의 파괴자|왕손가락 레프티의 심장 폭파 필살기|용암|원소 저항력 약화|위압적인 포효|이글거리는 폭발|정신 부패|제프 허수아비 1|제프 허수아비 2|줄의 오라 생성|지휘의 오라|축복 흡수|침투의 망치|타락의 치유|타락의 토템|태우기|톱니 이빨|파쇄의 도끼|폭발의 문장|하이브자라 촉매|학카르의 심장 균열 생성|학카르의 심장 소환진 생성|학카르의 심장 폭발 생성|화염 저항력 약화|화염계 증폭|횃불 던지기|횃불 폭발|회전 가르기')
fixed(8.0,'가르기|거미줄|고통의 오라|공황|날카로운 비명소리|냉기 충격|냉기의 무기 공격|마나 연소|마비의 독|매정한 응시|무효화|변이 역화|부패의 일격|불타는 바람|살무사 쐐기|살아있는 폭탄|석화|쇠약의 돌진|시간의 쇠퇴|시슬네틀 흡수|신비한 파열|싸늘한 손길|얼음 회오리|에본로크의 그림자|역병 안개|연발 얼음 화살|영혼의 절규|옴|위협의 외침|위협의 함성|자연의 불꽃|정의의 불꽃|진흙아가미 곰팡이|평온의 독|폭풍 화살|피의 착취|휘감기|휘감는 그물|희생|힘줄 가격|힘줄 베기')
fixed(180.0,'가시의 저주|고열의 역병|기사 소환|독 송곳니|두꺼비 독|부패의 독|빛샘|싸늘한심장의 저주|아서스의 선물|이끼투성이 발|이끼투성이 손|적색의 정수|치명적인 독|치유의 저주|파멸의 고통')
fixed(10.0,'갈고리 그물|감속의 진흙|감염의 타액|강한 회전베기|거대한 불길|거미의 입맞춤|거미줄 II|거미줄 뿌리기|고급 허수아비 효과|고드름|고약한 냄새|고체 빙결|공격 명령|공기 방울|공허의 화살|광기의 명령|그물|그물 폭발|기생수|깊은 수면|날개 절단|냉기|냉기 사격|네트워크 랙|놀드랏실의 축복|대지의 오염|데빌사우루스 가시|독액|돌연변이 유발|마법 반사|마법 차단|마법의 자장가|먼지 투성이|몽유병|무기력|무장 해제|바위 던지기|발 구르기|배틀넷|베녹시스의 위상|변이: 닭|변이: 양|부식성 독액|분할|비호|빙결 회오리|빛의 심판|사전계획|산성 방사|산성 숨결|생쥐 회오리|성전사의 심판|수정거미 송곳니|스마이트의 발구르기|시선 집중|시험용 일격 W35|시험용 일격 W50|식중독|신성한 불꽃|실명|썩은 살점|아루갈의 저주|암흑의 불길|얼룩진 피 효과|얼음 무덤|얼음 보루|얼음 폭발|에메리스 오라|역병술사의 저주|역병술사의 천벌|연발 독액|영혼 착취|오물 던지기|음파 폭발|자동그물|잠말란의 주술|재판관의 망치|전갈독|전기 그물|전투 오라|절대적 명령|정신 마비 독|정의의 심판|주술|죽음의 일격|죽음의 휴식|증기 분출|증오의 독침|지옥의 껍질|지혜의 심판|치명상|크기 시험용|파도의 충돌|파멸|파멸의 예언|평온|피할 수 없는 파멸|피해 보호막|피해 증폭|함정|화학 알약|회오리 바람|휘감는 덩굴')
fixed(9.0,'갈퀴 발톱|꿰뚫기|맹독 돌진|영혼 속박|이글거리는 불길|지옥불정령의 영혼 속박|지옥사냥개의 영혼 속박')
fixed(20.0,'갑옷 녹이기|광물 녹이기|그물 보호|난쟁이 광선|노움 정신 지배 모자|머리 강타|바람도끼|방어구 관통|불타는 아드레날린|뼈 녹이기|상급 변이|섬뜩한 역병|소멸|슈퍼 난쟁이 광선|신경 마비|쑨의 속삭임|야생의 변이|야수 길들이기|얼음발톱흰곰 길들이기|예언 실현|울려퍼지는 고함|원한의 꼬리|이동 기능 장애|저주의 칼날|전갈 쐐기|전갈 쐐기 연마|진도의 망상|질병 강타|켈투자드의 굴레|큰 멧돼지 길들이기|폭발의 덫|학카르의 결의|환영의 일격')
fixed(15.0,'갑옷 쪼개기|공진의 장|공포 (NYI)|과다출혈|관통 사격|광포한 포효|극심한 고통|깊은 잠|나랄렉스의 악몽|나이트래쉬의 통곡|노예 만들기|독 비수|독사 쐐기|독수리 발톱|동결|동물 달래기|드루이드의 동면|맹독 연발|먹물 뿌리기|먹어치우기|묘석 전투도끼|무기 강탈|무력화|상처 감염 독|수정의 자장가|술트라제|싸늘한 눈|악의 분쇄|암흑 저항력 약화|암흑의 장막|어둠의 명령|어둠의 징표|얼리기|영혼 흡수|영혼의 타락|오염된 정신|용암 족쇄|용해된 금속|자기장|제물|제물의 덫|죽음의 상처|지배|진흙 던지기|집게발 조이기|채찍줄기 뿌리|평정|피의 욕망|피의 울부짖음|현혹|혹한의 추위|혼란의 고통|흡수 오라')
fixed(2.0,'강력한 지진|격돌|골레마그의 신임|광포의 강하|기절|꼬리 채찍|낙하의 사격|넘어뜨리기|대지 충격|도끼 질풍|돌려차기|라그나로스의 손길|말로운의 망치|머리 격파|바람의 덩굴|박치기|발차기 침묵|방패 밀쳐내기|부패의 공포|분노 끌어내기|불꽃소환사의 복수|불지옥 효과|생존 본능|소용돌이|손등치기|알로크의 위상|암습|약탈|연발 가시|전투 발구르기|정화|지진|짓이기기|채찍|충격파|충돌|탤런의 괴로움|통 함정|해골 깨기|회오리 일격|흑마법사의 공포')
fixed(12.0,'거미줄 III|곤충 떼|광역 치유|냉기의 징표|눈 쪼기|도려내기|독 오라|맹독|맹독 II|맹독 III|맹독 IV|맹독 V|먼지 구름|미사용 독|미사용 독 II|미사용 독 III|미사용 독 IV|밴시의 저주|밴시의 통곡|부정의 저주|불덩이 작열|비룡 쐐기|상처 분쇄|시험용 도려내기|신경 마비 독|싸늘한 숨결|암흑의 시야|약한 독|영혼의 누출|우레폭풍|유전자역결합|자연의 징표|절단|정기 흡수|정신 마비 독 II|치명적인 쐐기|트렐레인의 얼어붙는 손길|폭풍의 일격|피로의 저주|화염 충격|휩쓸기')
fixed(7.0,'거미줄 치기|그림자 일격|어둠의 장막|주문 15056')
fixed(6.0,'거미줄 휘감기|검은 마력의 축복|검은무쇠단 감독관 죽음|격노의 이빨|구더기 고름|끈끈한 용암|나무옹이의 복수|난도질|날카로운 고함|날카로운 포효|도발의 일격|도전의 외침|도전의 포효|말리의 위상|메뚜기 떼|밀쳐내기|반격|방패 가격|별조각|붉은송곳니|소름끼치는 비병|수액 화살|수정의 주시|아란티르의 격노|어둠의 화살|얼음 발톱|오랜 멍해짐|위협의 눈|의식 초 오라|전투 명령|절망의 날개|정신 이상 유발|죽음의 통곡|지독한 냄새|질식|참회|투지의 전투장비|파열|할로윈 축제 공포|혈족의 힘: 녹|혈족의 힘: 청|혼란의 일격|화염 폭풍|휘몰아치는 불길')
fixed(1200.0,'거인의 비약|자홍버섯 독|정기 쇠약|파상풍')
fixed(3600.0,'건강 II|냉기 보호|대족장의 축복|민첩 VIII|방어 IV|불꽃축제의 열의|불꽃축제의 열정|수중 독기|신성 보호|암흑 보호|자연 보호|재생력 IV|지능 X|화염 보호')
fixed(900.0,'검독수리 길들이기|고대의 격분|고대의 공포|긴발톱 초원늑대 길들이기|긴발톱 흑호 길들이기|나무그물 늑대거미 길들이기|눈표범 길들이기|다자란 초원타조 길들이기|등껍질전갈 길들이기|마그람일족의 저주|마비의 불길|복수의 저주|부패의 고열|붉은톱니게 길들이기|비명소리 스트리기드 올빼미 길들이기|사나운 점박이멧돼지 길들이기|전투의 외침|투탄카쉬의 저주')
fixed(1800.0,'검은 부패|격려|고열병|구울 역병|날카로운 그림자|달의 축복|면역|부족의 저주|부패의 물어뜯기|부패의 피부병|상급 신비의 비약|신비한 지능|신의 권능: 인내|실리시드 피부병|야생의 징표|영혼 소생|점액질|진흙구더기|천상의 정신|축제의 행운')
fixed(120.0,'검은 폐수|계곡천둥매의 영혼 소환|고목의 저주|구린내 폭탄|굴복의 수정|급성 전염병|기병 소환|눈의 저주|독액 촉매|마법 감지|맹독액|무기력의 저주|무력의 손길|무력의 주술|무력화 저주|무모함의 저주|무지의 저주|부패의 손길|빙의|사냥꾼의 징표|사술|쇠약|쇠약의 손길|쑤울의 분노|알로크의 문장|열광의 맹독|오염된 진흙|초승달발톱의 영혼|축소|타락의 한기|파멸의 독|학카르의 저주|화염의 징표')
fixed(3.0,'게으름의 수호물|공포의 오라|공포의 울음소리|광기의 식별|극한의 함성|도끼 던지기|도발|독액 분출|라크조르의 격돌|머리 가격|미사용 주문|박힘|발 걸기|방패 가격 - 침묵|별빛 화살 기절|복수 기절|봉쇄 기절|불꽃소환사의 손길|스마이트의 격돌|슬러지|슬로스 효과|심령체 추출기|알 폭발|약점|연막|우레와같은 울부짖음|우박 폭풍|위협|의식 상실|전투 깃발|정신 붕괴|정신의 채찍|죽음의 고리|지옥의 발구름|지표 붕괴|찢어발기기|철퇴 기절 효과|충격포 연마|코도 발구르기|통 폭발|포효|해일의 부적|화염 파열')
fixed(2.5,'격노|천둥균열|폭파')
fixed(5.0,'결점 노출|고대의 절망|고철 압축|공포의 포효|그림자추적자 기습|그림자추적자 난도질|근육 파열|기즐록의 허수아비 도발|까마귀발톱의 손길|날개 절단 연마|냉기의 오라|늪진흙|대영주의 심판|대지의 속박|동상|땅 구르기|라그나로스의 힘|마나 폭발|마나 흡수|마력반사장|마르두크의 저주|무력화 연마|물보라|발나자르 변신 기절|발차기|밴시의 비명|생명력 흡수|샤크람의 힘|섬뜩한 공포|솔 L|순간 빙결|숲정령 갈무리|아눕레칸의 오라|아즈레토크의 발구름|악마 강타|어둠의 연소|얼음 사슬|역습|올가미|위축의 포효|재앙의 여파|저승의 손아귀|절규의 비명|정령 유인|제클릭의 위상|주문 2647|주문 4321|주문 저항 약화|죽음의 회전베기|진흙 폭발|천둥충격|충격의 일격|침묵|타락의 오라|타우릿산의 손길|토석인 수호자 깨우기|파괴의 타격|포악한 일격|폭풍망치|핀클 생성기 소환|허수아비 효과|혈군주의 오라|혈족의 힘: 적|혈족의 힘: 청동|혹한의 발톱')
fixed(24.0,'고통의 저주|시험용 고통의 저주|파멸의 역병')
fixed(90.0,'곰팡이 번식|살게라스의 숨결|암흑의 역병')
fixed(4.0,'공포의 비명소리|끈쩍한 타르|날카로운 울음소리|노움 즉사 광선|뇌우|돌진|돌풍|마법 차단 - 침묵|멍해짐|벌레 폭발|변이 광선|비열한 습격|산탄 사격|성난 파도|속박|손상된 민첩성|손상된 지능|손상된 체력|손상된 힘|신성한 폭발|십자군의 망치|야성의 돌진|연막탄|원한의 이빨|이몰타르의 눈|이어진 족쇄|자루 공격|작열|집게 조이기|충격포|화상|후려치기')
fixed(75.0,'기생|독화살|모그레인의 징표|블라미우스의 징표|젤리에크의 징표|코스아즈의 징표')
fixed(45.0,'냉기 약점|녹괴물 독소|독 구름|독침|방어구 파괴|비전 약점|썩은 쓸개즙|암흑 약점|어긋난 반사|자연 약점|화염 강타|화염 약점|화염 채찍|흡수 맹독')
fixed(21.0,'노쇠의 열병')
fixed(1.0,'돌진 기절|멧돼지 돌진|모든 족쇄 해제|모진 바람|점멸')
fixed(2700.0,'땅거미 곰팡이')
fixed(18.0,'목조르기|암습 피해|어둠의 권능: 고통|채찍줄기 휘감기')
fixed(25.0,'방사능 중독|상처|속도 저하 독|악마의 갈퀴|연발 산성 화살')
fixed(240.0,'벌레 돌연변이|부패의 질병|쑤울의 저주|역병 구름')
fixed(50.0,'변이: 거북이|변이: 돼지|변이: 소')
fixed(1.5,'빙결')
fixed(40.0,'역병|요정의 불꽃|요정의 불꽃 (야성)|착취의 독')
fixed(11.0,'영리함')
fixed(16.0,'영혼 태우기')
fixed(1.7,'위협 수준 초기화')
fixed(14.0,'정신 마비 독 III|흑사병의 저주')
fixed(604800.0,'회복된 셀레브리안 덩굴나무 생성')
fixed(230.0,'훈련병 소환')
DFUI_Libs.debuffs['냉기 돌']={[0]=8.0,}
return
end
if lang=="ruRU" then
for _,name in ipairs({
  'Аспид',
  'Жук',
  'Чердачный нетопырь',
  'Желчная жаба',
  'Черная крыса',
  'Бурая луговая собачка',
  'Кролик в клетке',
  'Овца в клетке',
  'Белка в клетке',
  'Жаба в клетке',
  'Кошка',
  'Курица',
  'Клео',
  'Крыса Недр',
  'Корова',
  'Корова',
  'Исцеленный олень',
  'Исцеленная газель',
  'Подземная крыса',
  'Олень',
  'Собака',
  'Эфси',
  'Пойманная подземная крыса',
  'Клык',
  'Олененок',
  'Огненный жук',
  'Пушок',
  'Лягушка',
  'Газель',
  'Заяц',
  'Лошадь',
  'Огромная жаба',
  'Зараженный олень',
  'Зараженная белка',
  'Тропическая жаба',
  'Термометр Кракла',
  'Леди',
  'Личинка',
  'Лавовый краб',
  'Червь',
  'Болотная гадюка',
  'Мышь',
  'Мистер Бигглсуорт',
  'Грызунчик',
  'Нетронь',
  'Старая Савраска',
  'Попугай',
  'Свинья',
  'Пиратский клад инициатор – существо',
  'Чумная блоха',
  'Чумной червь',
  'Чумная крыса',
  'Термит Чумных земель',
  'Курица в полиморфе',
  'Крыса-полиморф',
  'Луговая собачка',
  'Кролик',
  'Баран',
  'Крыса',
  'Ездовой баран',
  'Таракан',
  'Салом',
  'Косяк рыбы',
  'Скорпион',
  'Овца',
  'Овца',
  'Шендраларский огонек',
  'Больной олень',
  'Больная газель',
  'Змея',
  'Паук',
  'Хват',
  'Белка',
  'Свинья',
  'Нечистый таракан',
  'Нечистая крыса',
  'Жаба',
  'Неисправный транспортер',
  'Черепаха',
  'Шмыг',
  'Голос Элуны',
  'Точка маршрута (Только ГМ может увидеть это)',
  'Огонек',
}) do t.critters[name]=true end
t.totems={
  ["Тотем очищения от болезней"] = "spell_nature_diseasecleansingtotem",
  ["Тотем элементаля земли"] = "spell_nature_earthelemental_totem",
  ["Тотем оков земли"] = "spell_nature_strengthofearthtotem02",
  ["Тотем элементаля огня"] = "spell_fire_elemental_totem",
  ["Тотем кольца огня"] = "spell_fire_sealoffire",
  ["Тотем сопротивления огню"] = "spell_fireresistancetotem_01",
  ["Тотем языка пламени"] = "spell_nature_guardianward",
  ["Тотем сопротивления льду"] = "spell_frostresistancetotem_01",
  ["Тотем легкости воздуха"] = "spell_nature_invisibilitytotem",
  ["Тотем заземления"] = "spell_nature_groundingtotem",
  ["Тотем исцеляющего потока"] = "Inv_spear_04",
  ["Тотем магмы"] = "spell_fire_selfdestruct",
  ["Тотем источника маны"] = "spell_nature_manaregentotem",
  ["Тотем прилива маны"] = "spell_frost_summonwaterelemental",
  ["Тотем сопротивления магии природы"] = "spell_nature_natureresistancetotem",
  ["Тотем противоядия"] = "spell_nature_poisoncleansingtotem",
  ["Опаляющий тотем"] = "spell_fire_searingtotem",
  ["Сторожевой тотем"] = "spell_nature_removecurse",
  ["Тотем каменного когтя"] = "spell_nature_stoneclawtotem",
  ["Тотем каменной кожи"] = "spell_nature_stoneskintotem",
  ["Тотем силы земли"] = "spell_nature_earthbindtotem",
  ["Тотем гнева"] = "spell_fire_totemofwrath",
  ["Тотем трепета"] = "spell_nature_tremortotem",
  ["Тотем неистовства ветра"] = "spell_nature_windfury",
  ["Тотем стены ветра"] = "spell_nature_earthbind",
  ["Тотем гнева воздуха"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "Рваная рана",
  ["Kidney Shot"] = "Удар по почкам",
  ["Rend"] = "Кровопускание",
  ["Shadow Word: Pain"] = "Слово Тьмы: Боль",
  ["Demoralizing Shout"] = "Деморализующий крик",
  ["Frostbolt"] = "Ледяная стрела",
  ["Gouge"] = "Парализующий удар",
}
DFUI_Libs.spells={
  ['"Отчаянный" снова принимает облик цыпленка"']=cast(1000,'Ability_Racial_BearForm'),
  ['Автоматический заплатный набор']=cast(2000,'INV_Gizmo_03'),
  ['Аквадинамическая блесна']=cast(5000,'INV_Misc_Spyglass_01'),
  ['Астральное возвращение']=cast(10000,'Spell_Nature_AstralRecal'),
  ['Белый ром Ромси']=cast(1000,'INV_Drink_08'),
  ['Благословение Шахрама']=cast(1000,'Spell_Holy_LayOnHands'),
  ['Болезнетворный удар']=cast(1500,'Spell_Nature_EarthBind'),
  ['Болотный яд']=cast(2000,'Spell_Nature_Regenerate'),
  ['Большее рассеивание']=cast(4000,'Spell_Arcane_StarFire'),
  ['Бомба Синдиката']=cast(3000,'Spell_Shadow_MindBomb'),
  ['Броня стихий']=cast(1000,'Spell_Frost_Frost'),
  ['Бросок топора']=cast(1000,'INV_Axe_08'),
  ['Бросок факела']=cast(1000,'Spell_Fire_Flare'),
  ['Бузинный пирог']=cast(1000,'INV_Misc_Food_10'),
  ['Бумеранг Линкена']=cast(500,'INV_Weapon_ShortBlade_10'),
  ['Быстродействующая отрава']=cast(3000,'INV_Potion_19'),
  ['Валун']=cast(2000,'Ability_Throw'),
  ['Верховая черепаха']=cast(3000,'Ability_Hunter_Pet_Turtle'),
  ['Верховой кодо']=cast(3000,'INV_Misc_Head_Tauren_02'),
  ['Взлом замка']=cast(5000,'Spell_Nature_MoonKey'),
  ['Взрывоопасная овца']=cast(2000,'Ability_Repair'),
  ['Власть']=cast(1000,'Spell_Shadow_ShadowWordDominate'),
  ['Возрождение']=cast(2000,'Spell_Nature_Reincarnation'),
  ['Возрождение пещерной крысы']=cast(3000,'Spell_Holy_Resurrection'),
  ['Вой ужаса']=cast(2000,'Spell_Shadow_DeathScream'),
  ['Волна исцеления']=cast(3000,'Spell_Nature_MagicImmunity'),
  ['Волшебный огонь']=cast(2000,'Spell_Nature_FaerieFire'),
  ['Воля Шахрама']=cast(1000,'Spell_Holy_MindVision'),
  ['Воскресение Алых']=cast(2000,'Spell_Holy_Resurrection'),
  ['Воскресение Сквернстрома']=cast(3000,'Spell_Totem_WardOfDraining'),
  ['Воскрешение камнем души']=cast(3000,'Spell_Shadow_SoulGem'),
  ['Воскрешение нежити-скарабея']=cast(1000,'Spell_Shadow_Contagion'),
  ['Воскрешение питомца']=cast(10000,'Ability_Hunter_BeastSoothe'),
  ['Восстановление']=cast(2000,'Spell_Nature_ResistNature'),
  ['Всецветный летун']=cast(3000,'INV_Misc_Head_Dragon_Black'),
  ['Всплеск кислоты']=cast(1000,'INV_Drink_06'),
  ['Вспышка магмы']=cast(1000,'Spell_Fire_FlameShock'),
  ['Вспышка молнии']=cast(3200,'Spell_Nature_Lightning'),
  ['Вспышка тени']=cast(500,'Spell_Shadow_DetectLesserInvisibility'),
  ['Выброс огня']=cast(1500,'Spell_Fire_FireBolt'),
  ['Вызов Ар\'лии']=cast(2500,'Spell_Nature_GroundingTotem'),
  ['Вызов Демона Бездны']=cast(4000,'Spell_Shadow_GatherShadows'),
  ['Вызов Ичияки']=cast(500,'Spell_Shadow_LifeDrain'),
  ['Вызов гномского тревого-бота']=cast(250,'INV_Gizmo_08'),
  ['Вызов гоблинской бомбы']=cast(250,'Ability_Repair'),
  ['Вызов желтого киражского боевого танка']=cast(3000,'INV_Misc_QirajiCrystal_01'),
  ['Вызов зеленого киражского боевого танка']=cast(3000,'INV_Misc_QirajiCrystal_03'),
  ['Вызов котенка']=cast(2000,'INV_Box_PetCarrier_01'),
  ['Вызов красного киражского боевого танка']=cast(3000,'INV_Misc_QirajiCrystal_02'),
  ['Вызов магического посоха']=cast(2000,'INV_Staff_26'),
  ['Вызов малых кровоцветов-паразитов']=cast(2000,'Spell_Shadow_DarkSummoning'),
  ['Вызов порождения Бал\'Гора']=cast(4000,'Spell_Fire_LavaSpawn'),
  ['Вызов разрушителя из племени Маграм']=cast(4000,'Spell_Shadow_RaiseDead'),
  ['Вызов синего киражского боевого танка']=cast(3000,'INV_Misc_QirajiCrystal_04'),
  ['Вызов скалокрылой горгульи']=cast(10000,'Spell_Shadow_UnsummonBuilding'),
  ['Вызов скарабея-падальщика']=cast(2000,'Spell_Shadow_CarrionSwarm'),
  ['Вызов союзников-древней']=cast(1500,'Spell_Nature_ForceOfNature'),
  ['Вызов темного чародея']=cast(5000,'Spell_Shadow_RaiseDead'),
  ['Вызов хрупкого скелета']=cast(10000,'Spell_Shadow_RaiseDead'),
  ['Выпустить Эшкромба']=cast(4000,'Spell_Nature_MoonKey'),
  ['Газовая бомба']=cast(1000,'INV_Misc_Ammo_Bullet_01'),
  ['Глаз Рисона в небе']=cast(1000,'Ability_Hunter_EagleEye'),
  ['Глубокая дремота']=cast(1000,'Spell_Shadow_Cripple'),
  ['Гнев деревьев']=cast(1500,'Spell_Nature_StrangleVines'),
  ['Гнев небес']=cast(2000,'Spell_Holy_Excorcism'),
  ['Гниение разума']=cast(2000,'Spell_Shadow_MindRot'),
  ['Голодный рой']=cast(3000,'Spell_Holy_Dizzy'),
  ['Горное дело']=cast(3200,'Trade_Mining'),
  ['Горящие ветра']=cast(1000,'Spell_Nature_Cyclone'),
  ['Господство над разумом']=cast(2000,'Spell_Shadow_ShadowWordDominate'),
  ['Грозовая туча']=cast(3000,'Spell_Nature_CallStorm'),
  ['Громовая поступь']=cast(500,'Ability_WarStomp'),
  ['Дальнее зрение']=cast(2000,'Spell_Nature_FarSight'),
  ['Дар Аругала']=cast(2500,'Spell_Shadow_ChillTouch'),
  ['Дар Ксавиана']=cast(5000,'Spell_Holy_FlashHeal'),
  ['Дикое восстановление']=cast(3000,'Spell_Nature_Rejuvenation'),
  ['Дистанционный взрыв']=cast(1000,'INV_Misc_StoneTablet_04'),
  ['Друидская дремота']=cast(2500,'Spell_Nature_Sleep'),
  ['Дурной глаз']=cast(1500,'Spell_Shadow_Charm'),
  ['Дух предков']=cast(10000,'Spell_Nature_Regenerate'),
  ['Душевный укус']=cast(2000,'Spell_Shadow_SiphonMana'),
  ['Дыхание']=cast(5000,'Spell_Fire_Fire'),
  ['Дыхание Саргераса']=cast(2000,'Spell_Shadow_Metamorphosis'),
  ['Дыхание льда']=cast(250,'Spell_Frost_FrostNova'),
  ['Дыхание песка']=cast(2000,'Spell_Fire_WindsofWoe'),
  ['Жареный сморк']=cast(1000,'INV_SummerFest_Smorc'),
  ['Жертвоприношение']=cast(1000,'Spell_Holy_DivineIntervention'),
  ['Жидкая руда']=cast(1500,'Spell_Fire_SelfDestruct'),
  ['Жуки-трупоеды']=cast(3000,'Spell_Nature_InsectSwarm'),
  ['Задание - Вызов древня']=cast(3000,'Spell_Nature_NatureTouchGrow'),
  ['Задание - герой троллей']=cast(30000,'Temp'),
  ['Заразная слизь']=cast(2000,'Spell_Shadow_CreepingPlague'),
  ['Заразное веселье']=cast(1000,'Spell_Shadow_DarkSummoning'),
  ['Заряженная чародейская стрела']=cast(7000,'Spell_Arcane_StarFire'),
  ['Засасывающая жижа']=cast(1000,'Spell_Nature_StrangleVines'),
  ['Застревание']=cast(10000,'Spell_Shadow_Teleport'),
  ['Засуха']=cast(1500,'Spell_Nature_NullifyDisease'),
  ['Зачаровывание']=cast(3500,'Temp'),
  ['Звездный огонь']=cast(3500,'Spell_Arcane_StarFire'),
  ['Звенья молний']=cast(1800,'Spell_Nature_ChainLightning'),
  ['Звериный глаз']=cast(2000,'Ability_EyeOfTheOwl'),
  ['Злой Бог']=cast(300000,'Temp'),
  ['Зов Бездны']=cast(3000,'Spell_Shadow_DeathCoil'),
  ['Зов тунда']=cast(1500,'Spell_Frost_Wisp'),
  ['Избирательное гашение']=cast(2000,'Spell_Holy_SearingLight'),
  ['Изгнание нежити']=cast(1500,'Spell_Holy_TurnUndead'),
  ['Излечение болезни']=cast(2500,'Spell_Holy_NullifyDisease'),
  ['Искажение времени']=cast(2000,'Spell_Arcane_PortalOrgrimmar'),
  ['Исправление отношения']=cast(2000,'INV_Gizmo_01'),
  ['Истинное счастье']=cast(500,'Spell_Shadow_Charm'),
  ['Истощение души']=cast(2000,'Spell_Shadow_LifeDrain02'),
  ['Исцеление']=cast(3000,'Spell_Holy_Heal02'),
  ['Исцеление - визуальное (DND)']=cast(3500,'Spell_Holy_Heal'),
  ['Исцеление от проказы']=cast(2000,'Spell_Holy_FlashHeal'),
  ['Исцеление тьмой']=cast(3500,'Spell_Shadow_ChillTouch'),
  ['Исцеляющая волна Антусула']=cast(1000,'Spell_Holy_Heal02'),
  ['Калечащий яд']=cast(3000,'Ability_PoisonSting'),
  ['Каменная Кожа']=cast(6000,'Spell_Nature_EnchantArmor'),
  ['Каскад роз']=cast(500,'INV_Misc_Dust_04'),
  ['Кев']=cast(3000,'Spell_Fire_FireBolt'),
  ['Кислота Хаккара']=cast(1000,'Spell_Nature_Acid_01'),
  ['Кислотные брызги']=cast(2000,'Spell_Nature_Acid_01'),
  ['Колодец Света']=cast(1500,'Spell_Holy_SummonLightwell'),
  ['Кольцо Тьмы II']=cast(3000,'Spell_Shadow_ShadeTrueSight'),
  ['Король Гордока']=cast(1000,'INV_Crown_02'),
  ['Крутящийся заряд']=cast(1500,'INV_Spear_05'),
  ['Кулак Шахрама']=cast(1000,'Ability_Whirlwind'),
  ['Ледниковый рев']=cast(1000,'Spell_Frost_FrostNova'),
  ['Ледопард Зимних Ключей']=cast(3000,'Ability_Mount_PinkTiger'),
  ['Ледяная могила']=cast(1500,'Spell_Frost_Glacier'),
  ['Ледяная стрела']=cast(3000,'Spell_Frost_FrostBolt02'),
  ['Ледяной ожог']=cast(2000,'Spell_Frost_ChillingBlast'),
  ['Ледяные оковы']=cast(1300,'Spell_Frost_ChainsOfIce'),
  ['Летняя колбаска']=cast(1000,'INV_Misc_Food_53'),
  ['Лечение Тарнариуна']=cast(500,'Spell_Nature_MagicImmunity'),
  ['Ликвидация маны']=cast(2000,'Spell_Shadow_DarkRitual'),
  ['Лишение сил']=cast(1500,'Ability_Creature_Poison_03'),
  ['Ложная мишень НИП - призывание']=cast(20000,'Spell_Shadow_UnsummonBuilding'),
  ['Луч ока']=cast(2000,'Spell_Nature_CallStorm'),
  ['Майский шест']=cast(10000,'Spell_Shadow_Twilight'),
  ['Малая волна исцеления']=cast(1500,'Spell_Nature_HealingWaveLesser'),
  ['Малое исцеление']=cast(2500,'Spell_Holy_LesserHeal'),
  ['Массовое исцеление']=cast(1000,'Spell_Holy_GreaterHeal'),
  ['Мастер побега']=cast(500,'Ability_Rogue_Trip'),
  ['Миниружье']=cast(100,'INV_Musket_04'),
  ['Могильные скарабеи']=cast(1500,'Spell_Shadow_CarrionSwarm'),
  ['Молитва Элуны']=cast(1000,'Spell_Holy_Resurrection'),
  ['Молитва исцеления']=cast(3000,'Spell_Holy_PrayerOfHealing02'),
  ['Молот бурь']=cast(1000,'INV_Hammer_01'),
  ['Молот гнева']=cast(1000,'Ability_ThunderClap'),
  ['Моровая лихорадка']=cast(4500,'Spell_Nature_NullifyDisease'),
  ['Морозная слабость']=cast(5000,'INV_Misc_QirajiCrystal_04'),
  ['Мощные ароматические соли']=cast(2000,'INV_Misc_Ammo_Gunpowder_01'),
  ['Мощный удар']=cast(1500,'Ability_Warrior_DecisiveStrike'),
  ['Мощь Рагнароса']=cast(500,'Spell_Fire_SelfDestruct'),
  ['Мощь Шахрама']=cast(1000,'Spell_Nature_WispSplode'),
  ['Мрачноозерная поганка']=cast(3000,'Spell_Holy_HarmUndeadAura'),
  ['Мысленная дрожь']=cast(2000,'Spell_Nature_Earthquake'),
  ['Мысленная чума']=cast(4000,'Spell_Shadow_CallofBone'),
  ['Напор волн']=cast(2000,'Spell_Frost_FrostNova'),
  ['Нарайн!']=cast(3000,'INV_Misc_Head_Gnome_01'),
  ['Настройка']=cast(7000,'INV_Gizmo_02'),
  ['Неистовство стихий']=cast(1000,'Spell_Fire_FireArmor'),
  ['Нейтрализующий яд']=cast(3000,'INV_Misc_Herb_16'),
  ['Ненадежное варево']=cast(3000,'Spell_Fire_Incinerate'),
  ['Обезвреживание ловушки']=cast(2000,'Spell_Shadow_GrimWard'),
  ['Облик Лунного охотника (без невидимости)']=cast(1000,'Ability_Hibernation'),
  ['Облик совы']=cast(5000,'Spell_Nature_RavenForm'),
  ['Обнаружение племени']=cast(10000,'Spell_Lightning_LightningBolt01'),
  ['Образ фурболга']=cast(2000,'INV_Misc_MonsterClaw_04'),
  ['Общие узы']=cast(1500,'Spell_Shadow_UnsummonBuilding'),
  ['Объятие Вдовы']=cast(500,'Spell_Arcane_Blink'),
  ['Огненная слабость']=cast(5000,'INV_Misc_QirajiCrystal_02'),
  ['Огненная стрела']=cast(2000,'Spell_Fire_FireBolt'),
  ['Огненная трещина']=cast(2500,'Spell_Fire_Fire'),
  ['Огненный ливень']=cast(3000,'Spell_Shadow_RainOfFire'),
  ['Огненный шар']=cast(3500,'Spell_Fire_FlameBolt'),
  ['Огромный гейзер']=cast(1500,'Spell_Frost_SummonWaterElemental'),
  ['Окаменение - направление заклинания']=cast(3000,'Spell_Nature_Cyclone'),
  ['Омела']=cast(1000,'INV_Misc_Branch_01'),
  ['Орлиный взор']=cast(1000,'Ability_TownWatch'),
  ['Освобождение едкой слизи']=cast(5000,'INV_Potion_19'),
  ['Осколки костей']=cast(500,'Spell_Shadow_ScourgeBuild'),
  ['Острая грива']=cast(1000,'Spell_Nature_Thorns'),
  ['Отковка кулака Веригана']=cast(600,'Spell_Holy_RighteousFury'),
  ['Отмычка Кадгара']=cast(10000,'INV_Misc_Key_14'),
  ['Отпугивание зверя']=cast(1500,'Ability_Druid_Cower'),
  ['Очень ягодный крем']=cast(1000,'INV_ValentinesChocolate02'),
  ['Очистить и положить еду']=cast(5000,'INV_Misc_Bowl_01'),
  ['Очки чести +2388']=cast(1000,'INV_BannerPVP_02'),
  ['Пелена Тени']=cast(1500,'Spell_Shadow_GatherShadows'),
  ['Пламенная пушка']=cast(1500,'Spell_Fire_FlameBolt'),
  ['Пламя Хаоса']=cast(1000,'Spell_Fire_WindsofWoe'),
  ['Поджаренная булочка']=cast(1000,'INV_Misc_Food_11'),
  ['Подпитка от раба']=cast(1000,'Spell_Shadow_ChillTouch'),
  ['Полная заморозка']=cast(2500,'Spell_Frost_Glacier'),
  ['Поместить распылитель ядовитого тумана']=cast(3000,'INV_Cask_01'),
  ['Порабощение демона']=cast(3000,'Spell_Shadow_EnslaveDemon'),
  ['Портал Изрубленного Щита']=cast(1500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Портал Тени']=cast(250,'Spell_Shadow_AntiShadow'),
  ['Портал Тьмы']=cast(1000,'Spell_Shadow_SealOfKings'),
  ['Портал в Громовой Утес']=cast(10000,'Spell_Arcane_PortalThunderBluff'),
  ['Портал в Оргриммар']=cast(10000,'Spell_Arcane_PortalOrgrimmar'),
  ['Портал в Штормград']=cast(10000,'Spell_Arcane_PortalStormWind'),
  ['Портал демонов']=cast(500,'Spell_Arcane_TeleportOrgrimmar'),
  ['Порча']=cast(2000,'Spell_Shadow_AbominationExplosion'),
  ['Посадить волшебные бобы']=cast(2000,'INV_Misc_Food_Wheat_02'),
  ['Появление Рагнароса']=cast(2900,'Spell_Fire_LavaSpawn'),
  ['Праведное пламя Вкл']=cast(4000,'Spell_Holy_InnerFire'),
  ['Превращение']=cast(1500,'Spell_Nature_Polymorph'),
  ['Превращение: корова']=cast(1500,'Spell_Nature_Polymorph_Cow'),
  ['Превращение: черепаха']=cast(1500,'Ability_Hunter_Pet_Turtle'),
  ['Приглашение на фестиваль']=cast(5000,'Spell_Arcane_TeleportMoonglade'),
  ['Призвание Рагнароса']=cast(10000,'Spell_Fire_LavaSpawn'),
  ['Призыв - воздействие']=cast(5000,'Spell_Shadow_AnimateDead'),
  ['Призыв Циклониана']=cast(10000,'Spell_Nature_EarthBind'),
  ['Призыв Шмыгуноса']=cast(2000,'Spell_Nature_ProtectionformNature'),
  ['Призыв беса']=cast(10000,'Spell_Shadow_SummonImp'),
  ['Призыв болотного духа']=cast(1500,'Spell_Nature_AbolishMagic'),
  ['Призыв демона Бездны']=cast(10000,'Spell_Shadow_SummonVoidWalker'),
  ['Призыв дистанционно управляемого голема']=cast(3000,'Ability_Repair'),
  ['Призыв древесника']=cast(3000,'Spell_Nature_ProtectionformNature'),
  ['Призыв ездового Грифона']=cast(3000,'Ability_BullRush'),
  ['Призыв коня погибели']=cast(3000,'Ability_Mount_Dreadsteed'),
  ['Призыв охотника Скверны']=cast(10000,'Spell_Shadow_SummonFelHunter'),
  ['Призыв охотника Скверны из племени Сухокожих']=cast(3000,'Spell_Shadow_SummonFelHunter'),
  ['Призыв призрака Синдиката']=cast(1000,'Spell_Shadow_Twilight'),
  ['Призыв прислужника Тервоша']=cast(4000,'Spell_Frost_Wisp'),
  ['Призыв скакуна']=cast(3000,'Ability_Mount_Charger'),
  ['Призыв суккуба']=cast(10000,'Spell_Shadow_SummonSuccubus'),
  ['Призыв элементаля воды']=cast(2000,'Spell_Shadow_SealOfKings'),
  ['Призывание гадюки']=cast(1500,'Spell_Nature_ResistMagic'),
  ['Прикосновение Когтя Ворона']=cast(1500,'Spell_Shadow_Requiem'),
  ['Приманка Миблона']=cast(2000,'INV_Misc_Food_50'),
  ['Природная слабость']=cast(5000,'INV_Misc_QirajiCrystal_03'),
  ['Прислужник Морганта']=cast(2500,'Spell_Totem_WardOfDraining'),
  ['Прислужники Малатрома']=cast(1000,'Spell_Shadow_CorpseExplode'),
  ['Приступ кровожадности']=cast(2000,'Spell_Nature_BloodLust'),
  ['Прицельный выстрел']=cast(3000,'INV_Spear_07'),
  ['Приятный сюрприз']=cast(1000,'INV_ValentinesChocolate03'),
  ['Пробуждение тюремщика подземелья']=cast(5000,'Spell_Nature_Earthquake'),
  ['Прогнать питомца']=cast(5000,'Spell_Nature_SpiritWolf'),
  ['Проклятие Мертвого Леса']=cast(2000,'Spell_Shadow_GatherShadows'),
  ['Проклятие Огненного клейма']=cast(2000,'Ability_Creature_Cursed_03'),
  ['Проклятие Тула']=cast(2000,'Spell_Shadow_ShadowPact'),
  ['Проклятие крови']=cast(2000,'Spell_Shadow_RitualOfSacrifice'),
  ['Проклятье Хаккара']=cast(2500,'Spell_Shadow_GatherShadows'),
  ['Проклятье павших Маграм']=cast(2000,'Spell_Shadow_UnholyFrenzy'),
  ['Проникающий молот из ивы']=cast(1000,'Spell_Nature_CorrosiveBreath'),
  ['Простая невидимость']=cast(3000,'Spell_Magic_LesserInvisibilty'),
  ['Пулемет']=cast(500,'Ability_Marksmanship'),
  ['Пушечный огонь']=cast(1000,'Spell_Fire_FireBolt02'),
  ['Пушечный огонь Южноморья']=cast(5000,'Spell_Fire_FireBolt02'),
  ['Пыльное облако']=cast(1500,'Ability_Hibernation'),
  ['Пышка']=cast(2000,'Spell_Holy_Heal'),
  ['Радиационный удар']=cast(3000,'Spell_Shadow_CorpseExplode'),
  ['Размах Червя']=cast(1000,'INV_Misc_MonsterScales_05'),
  ['Разъедающая кислота']=cast(1500,'Spell_Nature_Acid_01'),
  ['Раскатистый рев']=cast(1500,'Spell_Fire_Fire'),
  ['Расплавленный металл']=cast(2000,'Spell_Fire_Fireball'),
  ['Распыление']=cast(3000,'Spell_Holy_RemoveCurse'),
  ['Рассекающий удар']=cast(2500,'Ability_Warrior_Cleave'),
  ['Рассечение крылом']=cast(1000,'INV_Misc_MonsterScales_14'),
  ['Рассеяние']=cast(1000,'Spell_Holy_DispelMagic'),
  ['Рассеять яд']=cast(2000,'Spell_Holy_Purify'),
  ['Ритуал Рока']=cast(10000,'Spell_Shadow_AntiMagicShell'),
  ['Ритуал призыва']=cast(5000,'Spell_Shadow_Twilight'),
  ['Рыцарский щит Воздаяния']=cast(1000,'INV_Shield_19'),
  ['Сбивание']=cast(1500,'Spell_Nature_Thorns'),
  ['Сбор трав']=cast(5000,'Spell_Nature_NatureTouchGrow'),
  ['Сверхзнание']=cast(5000,'Spell_Holy_Restoration'),
  ['Свет небес']=cast(2500,'Spell_Holy_HolyBolt'),
  ['Священный огонь']=cast(3500,'Spell_Holy_SearingLight'),
  ['Сглаз']=cast(2000,'Spell_Nature_Polymorph'),
  ['Сила Арко\'нарин']=cast(4000,'Spell_Nature_AstralRecal'),
  ['Сила Снежной Гривы']=cast(1000,'Spell_Nature_UndyingStrength'),
  ['Сила веков']=cast(2000,'Spell_Shadow_Requiem'),
  ['Силитидова чума']=cast(2000,'Spell_Nature_NullifyDisease'),
  ['Сильная боль']=cast(1000,'Spell_Shadow_ShadowWordPain'),
  ['Сковывание нежити']=cast(1500,'Spell_Nature_Slow'),
  ['Слабая ледяная стрела']=cast(2200,'Spell_Frost_FrostBolt02'),
  ['Сливочное блаженство']=cast(1000,'INV_ValentinesChocolate01'),
  ['Слияние слизей']=cast(500,'INV_Potion_12'),
  ['Смертельная отрава']=cast(3000,'Spell_Nature_CorrosiveBreath'),
  ['Смертное ложе']=cast(2000,'Spell_Shadow_Twilight'),
  ['Смерть и разложение']=cast(2000,'Spell_Shadow_DeathAndDecay'),
  ['Снеговик']=cast(1500,'INV_Ammo_Snowball'),
  ['Снятие шкур']=cast(2000,'INV_Misc_Pelt_Wolf_01'),
  ['Соблазн']=cast(1500,'Spell_Shadow_MindSteal'),
  ['Создание крошера']=cast(1000,'INV_Misc_Gear_01'),
  ['Создание пусковой установки батарей фейерверков']=cast(2000,'INV_Misc_EngGizmos_03'),
  ['Создание пусковой установки фейерверков']=cast(2000,'INV_Musket_04'),
  ['Создание сапты']=cast(3000,'INV_Misc_Food_09'),
  ['Создание свитка']=cast(5000,'INV_Scroll_05'),
  ['Создание тотемного узла Сухокожих']=cast(2000,'Spell_Lightning_LightningBolt01'),
  ['Сосулька']=cast(1500,'Spell_Frost_FrostBolt02'),
  ['Сотворение предмета - визуальный эффект (DND)']=cast(5000,'Spell_Shadow_SoulGem'),
  ['Сражен']=cast(1000,'INV_Ammo_Arrow_02'),
  ['Средство Тарнариуна 1']=cast(750,'Spell_Nature_RemoveDisease'),
  ['Страж-демон Бездны']=cast(3000,'Spell_Shadow_SummonVoidWalker'),
  ['Стражи Илкруда']=cast(5000,'Spell_Shadow_SummonVoidWalker'),
  ['Страх']=cast(1500,'Spell_Shadow_Possession'),
  ['Страх (NYI)']=cast(3000,'Spell_Shadow_Possession'),
  ['Стрела Тьмы - осечка']=cast(2000,'Spell_Shadow_ShadowBolt'),
  ['Телепорт в башню Азшары']=cast(1000,'Spell_Nature_AstralRecalGroup'),
  ['Телепорт из башни Азшары']=cast(1000,'Spell_Nature_EarthBind'),
  ['Телепортация: Громовой Утес']=cast(10000,'Spell_Arcane_TeleportThunderBluff'),
  ['Телепортация: Дарнас']=cast(10000,'Spell_Arcane_TeleportDarnassus'),
  ['Телепортация: Лунная поляна']=cast(10000,'Spell_Arcane_TeleportMoonglade'),
  ['Телепортация: Оргриммар']=cast(10000,'Spell_Arcane_TeleportOrgrimmar'),
  ['Телепортация: Подгород']=cast(10000,'Spell_Arcane_TeleportUnderCity'),
  ['Телепортация: Стальгорн']=cast(10000,'Spell_Arcane_TeleportIronForge'),
  ['Телепортация: Штормград']=cast(10000,'Spell_Arcane_TeleportStormWind'),
  ['Темная жижа']=cast(5000,'Spell_Shadow_CreepingPlague'),
  ['Темное Желание']=cast(1000,'INV_ValentinesChocolate04'),
  ['Темное восстановление']=cast(2000,'Ability_Hunter_MendPet'),
  ['Теневая слабость']=cast(5000,'INV_Misc_QirajiCrystal_05'),
  ['Тестовое заклинание редактора']=cast(250,'Temp'),
  ['Тотем молний']=cast(500,'Spell_Nature_Lightning'),
  ['Тотем хватки Земли']=cast(500,'Spell_Nature_NatureTouchDecay'),
  ['Тысяча Клинков']=cast(250,'INV-Sword_53'),
  ['Тычок Силы']=cast(1000,'INV_Gauntlets_31'),
  ['Убойное пойло Крига']=cast(1000,'INV_Drink_05'),
  ['Увеличение']=cast(2000,'Spell_Nature_Strength'),
  ['Увечье']=cast(3000,'Spell_Shadow_Cripple'),
  ['Увядание души']=cast(4000,'Ability_Racial_Cannibalize'),
  ['Удали меня']=cast(4000,'INV_Scroll_02'),
  ['Удар горгульи']=cast(1500,'Spell_Shadow_ShadowBolt'),
  ['Удар пламенем']=cast(2200,'Spell_Fire_Fireball'),
  ['Ударная волна']=cast(2000,'Ability_Whirlwind'),
  ['Уменьшение']=cast(3000,'Spell_Shadow_AntiShadow'),
  ['Умиротворение животного']=cast(1500,'Ability_Hunter_BeastSoothe'),
  ['Управление шмыгуносом']=cast(1500,'Spell_Shadow_LifeDrain'),
  ['Урожай жизни']=cast(1000,'Spell_Shadow_Requiem'),
  ['Усиление питомца']=cast(500,'Spell_Shadow_DeathPact'),
  ['Утраченный навык']=cast(2500,'Spell_Shadow_AntiShadow'),
  ['Фиолетовые руки']=cast(4000,'Spell_Shadow_SiphonMana'),
  ['Флаг Кадрака']=cast(2000,'INV_Banner_03'),
  ['Хваткие лозы']=cast(1000,'Spell_Nature_Earthquake'),
  ['Холод']=cast(4000,'Spell_Frost_Glacier'),
  ['Хрустальный взгляд']=cast(2000,'Ability_GolemThunderClap'),
  ['Целительное прикосновение']=cast(3500,'Spell_Nature_HealingTouch'),
  ['Цепное исцеление']=cast(2500,'Spell_Nature_HealingWaveGreater'),
  ['Чародейская слабость']=cast(5000,'INV_Misc_QirajiCrystal_01'),
  ['Чародейская стрела']=cast(1000,'Spell_Arcane_StarFire'),
  ['Чародейский взрыв']=cast(1500,'Spell_Nature_WispSplode'),
  ['Чарующая колыбельная']=cast(1000,'Spell_Shadow_SoothingKiss'),
  ['Червоточина']=cast(1000,'Ability_Vanish'),
  ['Черная слизь']=cast(3000,'Spell_Shadow_CallofBone'),
  ['Черная стрела']=cast(2000,'Ability_TheBlackArrow'),
  ['Черный киражский боевой танк']=cast(3000,'INV_Misc_QirajiCrystal_05'),
  ['Шаровая молния']=cast(1000,'Spell_Lightning_LightningBolt01'),
  ['Широкий размах']=cast(4000,'Ability_Whirlwind'),
  ['Элементали Сарилуса']=cast(3000,'Spell_Shadow_RaiseDead'),
  ['Эффект пыли северного оленя']=cast(8000,'Temp'),
  ['Явление духа']=cast(5000,'Spell_Totem_WardOfDraining'),
  ['Явление смерти']=cast(1000,'Spell_Shadow_ShadeTrueSight'),
  ['Яд паучьего монстра']=cast(2000,'Spell_Nature_NullifyPoison'),
  ['Ядовитая слюна']=cast(500,'Spell_Nature_CorrosiveBreath'),
  ['Ядовитое облако']=cast(1000,'Spell_Nature_Regenerate'),
  ['Ядовитый плевок']=cast(2000,'Spell_Nature_CorrosiveBreath'),
  ['Ядовитый хвостокол']=cast(2000,'INV_Misc_MonsterTail_03'),
  ['Яростный вой']=cast(5000,'Ability_BullRush'),
}
batch(1500,'Spell_Nature_Earthquake',' Пробуждение каменного дворфа - визуальный эффект|Пробуждение Аркедаса - визуальный эффект (DND)')
batch(5000,'Temp','[PH] Активатор Опоры|Активация защиты|Арканитовая отмычка|Божественный транс|Большой сефориевый заряд|Воспламеняющий порошок|Вызов ксоротианского коня погибели|Заколдованное семечко Геи|Золотая отмычка|Карманник (PT)|Кирка демона|Ключ от клетки пантеры|Ключевой посох Ульдамана|Колдовской кристалл резонита|Колоссальный удар|Котловина для колонны|Ловля термитов|Малый сефориевый заряд|Мощный сефориевый заряд|Наполнить фиал|Нейтрализация бомбы-вонючки|Окунание|Отделение души Лорда Вальтхалака DND|Открытие|Открытие - без текста|Открытие большого сундука Скарабея|Открытие двери бара|Открытие дверцы реликвария|Открытие клетки|Открытие надежного сейфа|Открытие надежного сундука|Открытие потайного сейфа|Открытие почтового ящика Стратхольма|Открытие сейфа|Открытие сундука|Открытие сундука Бенедикта|Открытие сундука Скарабея|Открытие сундука с добычей|Открытие термитной бочки|Открытие черного ящика|Открыть ногу Мори|Отмычка из истинного серебра|Отпирание|Перемещение временной аномалии|Перо ящера|Поиск фрагмента артефакта|Положить голову Гор\'теша|Помещение подвески|Портал Златоземья|Посадить семена|Призыв Дагуна|Призыв демона сферы|Пробуждение Свежевателя Душ|Рука Ируксоса|Руна Открытия|Самовоскрешение|Самоцвет Змеи|Сбор яиц силитидов|Серебряная отмычка|Слово оттепели|Совмещение факела|Сосредоточение|Сотворение коня Скверны МАНЕКЕН DND|Установка маяка Гуса|Установка маяка Джезтора|Установка маяка Змейера|Установка маяка Ичмена|Установка маяка Малверика|Установка маяка Рисона|Установка маяка Слидора|Эффект ритуала призывания')
batch(2000,'Temp','[PH] Телепорт в Аубердин|[PH] Телепорт в Гавань Менетил|[PH] Телепорт в Гром\'гол|[PH] Телепорт в Кабестан|[PH] Телепорт в Оргриммар|[PH] Телепорт в Оскверненный лес.|[PH] Телепорт в Пиратскую бухту|[PH] Телепорт в Подгород|[PH] Телепорт в Терамор|[PH] Телепорт к Балтулу|Барьер Света|Взрыв Оззи|Вогнать пику Нимбойи с тролльими черепами|Вызов Аквамонтоса|Вызов дракончика Гнездовья|Вызов древних духов|Вызов духа крикуна|Выстрел из пушки|Глаз Йесмура (PT)|Д\'жииви создает объект|Дальнее зрение (РТ)|Данные о температуре|Драко-инкарцинатор 900|Заклинание появления Аругала|Исчезновение прислужников Урока|Лавовый дождь|Ложная мишень дистанционной атаки|Месть Аригоса|Невидимое размещение ловушки на медведя|Новый магический снаряд (тест)|Освобождение Д\'жииви|Освобождение беса|Освобождение ищейки|Освобождение йети Юми|Осквернение Крассена|Особое существо|Погибель яда|Погребение останков Самуэля|Подношение Утера|Подношения Грому|Поместить арканитовый буй|Появление вызова Арроку|Призыв дракончика Ониксии|Призыв тени Гунтера|Пробуждение Меритры|Пространственный портал|Пустая праздничная кружка|Пьяная команда на пит-стопе|Разящий удар|Римблат выращивает цветок DND|Рождение|Сердце Хаккара - Молтор бросает сердце|Смерть Таэлана|Снятие печати|Создание полной шкатулки-духоловки|Телепорт Алтаря Приливов|Телепорт в Аббатство Североземья|Телепорт в Западный край|Телепорт в Златоземье|Телепорт в Казармы|Телепорт в Луноречье|Телепорт в Монастырь|Телепорт в Старую Наковальню|Телепорт в Сумрачный лес|Телепорт в Темнолесье|Телепорт в Элвиннский лес|Телепорт древня|Телепорт на Кладбище|Телепорт на Маяк|Угасание|Установка ловушки на медведя')
batch(1000,'Temp','[PH] Хрустальная базука|Аспект Нептулона|Атака Нефариуса 001|Бросок дротика Купидона|Вызов Анафемы|Вызов Благословения|Вызов Телрина DND|Высидеть яйцо из Гнездовья|Задание - Появление вне телепорта|Закрытие|Изучить Роковой рык|Квинтессенция воды - гашение руны Огненных Недр|Кошачий облик Змейера DND|Кэларан создает факел|Любвный эликсир Нагмары|Обостренные чувства|Обстрел слизи|Определение Изначального Пламени|Отклонение заклинания (NYI)|Отношение - Кабестан +500|Отношение - Круговзор +500|Отношение - Пиратская Бухта +500|Отношение - Прибамбасск +500|Отношение - храм Ан\'Киража|Очки чести +138|Очки чести +228|Очки чести +378|Очки чести +398|Очки чести +50|Очки чести +82|Полное исцеление|Поместить неопалимый клинок|Превращение красного дракона DND|Превращение синего дракона DND|Превращение студента из смотровой - эффект|Преображение зеленого дракона - DND|Преобразование Вароша|Призванный Урок|Прощение|Род Ноздорму - фракция +1000|Свет алтаря Аталаи - визуальный эффект (DND)|Создание сверток с реликвиями|Стрела Купидона|Телепорт в Дарнас - событие|Телепортация Айвуса - визальный эффект DND|Удаление знака отличия|Укрепление отношений|Флейта крысолова|Шок|Ями Снежное Копыто - оборотничество (DND)')
batch(5000,'Spell_Nature_EarthBindTotem','Агрессия ключевого противника Ульдамана|Агрессия малого ключевого противника Ульдамана|Углеглаз')
batch(3000,'Spell_Fire_SelfDestruct','Адское Пламя|Адское Пламя II|Адское Пламя III|Великан|Выброс пламени|Выжигание участка|Инфернальный снаряд|Огненный столб|Пламенный шип|Яркое пламя')
batch(5000,'INV_Misc_Orb_03','Аквадинамический магнит для рыбы|Блесна|Кусеница|Яркая блесна')
batch(1000,'Ability_Seal','Акуленок|Алая змея|Анконская курица|Багровая змея|Белый котенок|Белый тигренок|Большая рогатая сова|Бомбейская кошка|Бурая змейка|Бурчаль|Ворчаль|Вызов Вибрисса|Вызов Торопыги|Вызов Умки|Вызов зайчика-побегайчика|Вызов кровавого попугая|Вызов мистера Вертихрюша|Вызов омерзительного слизнюченыша|Вызов сироты|Гиацинтовый ара|Гурчаль|Детеныш гиппогрифа|Детеныш панды|Древесная лягушка|Древоголовый хрустогрыз|Жаблинг|Заяц-беляк|Зеленая водяная змея|Зеленокрылый ара|Зерглинг|Змейка-альбинос|Кожеспинный хрустогрыз|Корелла|Корниш-рекс|Кривоклювый хрустогрыз|Крошечная ходячая бомба|Крошечный зеленый дракончик|Крошечный красный дракончик|Крошка Дымок|Лазурный дракончик|Лесная лягушка|Луговая собачка|Маленький багровый дракончик|Маленький изумрудный дракончик|Маленький темный дракончик|Механическая курица|Мини-Диабло|Мурчаль|Оливковый хрустогрыз|Освобождение котенка Винны|Оскверненный котенок|Паучок Дымной Паутины|Пестрая лента|Подгородский таракан|Призыв белоснежной совы|Призыв желтого мотылька|Призыв какаду|Призыв лягушки-попрыгушки|Призыв маленького бронзового дракончика|Призыв островной лягушки|Призыв степной курицы|Призыв фейлинга|Призыв филина|Птенец летучего хамелеона|Пятнистый кролик|Реалистичная жаба|Рыжая полосатая кошка|Сенегальский попугай|Серая полосатая кошка|Серебристая полосатая кошка|Сиамская кошка|Синий полоз|Спокойный механический йети|Цыпленок Западного края|Черная королевская змейка|Щелкоклюв-альбинос|Щенок ворга|Эльфийский огонек|Ястребиная сова')
batch(2000,'Spell_Shadow_AntiMagicShell','Антимагический щит|Око Бессмер\'тера')
batch(2000,'Spell_Fire_SelfDestruct','Атака оглушающей бомбой.|Бомба|Бросок динамита|Бросок кошмарного предмета|Динамит Мертвых копей|Оглушающая бомба|Огненная буря|Телепорт Ашкромба')
batch(10000,'INV_Misc_Rune_01','Бегство отряда Блая|Камень возвращения')
batch(1500,'Spell_Holy_Silence','Безмолвие|Чародейская бомба')
batch(3000,'Ability_Mount_MountainRam','Белый баран|Боевой скакун Грозовой Вершины|Бурый баран|Серый баран|Синий баран|Снежный баран|Стремительный белый баран|Стремительный бурый баран|Стремительный серый баран|Черный баран|Черный боевой баран')
batch(3000,'Ability_Mount_RidingHorse','Белый жеребец|Гнедая кобыла|Гнедой конь|Игреневый жеребец|Игреневый конь|Пегий конь|Стремительный белый рысак|Стремительный гнедой рысак|Стремительный игреневый конь')
batch(3000,'Ability_Mount_MechaStrider','Белый механодолгоног модель Б|Зеленый механодолгоног|Красно-синий механодолгоног|Красный механодолгоног|Лиловый механодолгоног|Льдисто-синий механодолгоног модель А|Некрашеный механодолгоног|Синий механодолгоног|Стальной механодолгоног|Стремительный белый механодолгоног|Стремительный желтый механодолгоног|Стремительный зеленый механодолгоног|Флюоресцирующий зеленый механодолгоног|Черный боевой механодолгоног')
batch(3000,'Ability_Mount_Kodo_02','Бирюзовый кодо|Зеленый кодо')
batch(3000,'Ability_Mount_Raptor','Бирюзовый ящер|Изумрудный ящер|Крапчатый красный ящер|Обсидиановый ящер|Палевый ящер|Стремительный оливковый ящер|Стремительный оранжевый ящер|Стремительный синий ящер|Стремительный ящер Раззаши|Фиолетовый ящер|Черный боевой ящер')
batch(2000,'Spell_Holy_Renew','Благословение Юлии|Обновление')
batch(3000,'Temp','Благословленное волшебное масло|Волшебное масло|Воспламенение Крошиуса|Воссоздание|Вызов Зубощелка|Вызов Лунокогтя|Вызов Охранных иероглифов|Выстрел ракетой|Задание - Заклинание Сергры Черный Шип.|Заточка клинка|Заточка клинка II|Заточка клинка III|Заточка клинка IV|Заточка клинка V|Заточка оружия - критическое поражение|Инициатор вращения|Использовать блесну|Исправление ритуального колокольчика (DND)|Исправление ритуального элемента|Исправление ритуальной свечи (DND)|Магическое зрение|Масло Тьмы|Масло льда|Массивный миномет|Наполнение|Освященное оружие|Остановка времени|Остановка времени: визуальный эффект DND|Пламя воздаяния|Пленение Грарка|Подключение гномской камеры|Поместить магический кристалл|Природное равновесие|Простое волшебное масло|Простое масло маны|Разрушение|Самоцвет Хаоса|Сверкающее волшебное масло|Сверкающее масло маны|Слабое волшебное масло|Слабое масло маны|Соединение камеры гоблинов|Создание провала|Тест заточки клинка|Улучшение дробящего оружия|Улучшение ударного оружия II|Улучшение ударного оружия III|Улучшение ударного оружия IV|Улучшение ударного оружия V|Умный напиток Мебока|Установка бомбомета Дымка|Факел вызова демонов|Чтение слов Келебраса|Эффект Сергры Черный Шип')
batch(2000,'Spell_Shadow_BlackPlague','Блуждающие духи|Неотвязные призраки')
batch(2500,'Spell_Holy_HolySmite','Божественная кара|Кара')
batch(3000,'Spell_Nature_NullifyDisease','Болезненная усталость|Дурманящий яд|Дурманящий яд II|Дурманящий яд III')
batch(3000,'Spell_Shadow_CreepingPlague','Болезнетворный плевок|Ползучая плесень')
batch(1000,'Spell_Fire_SelfDestruct','Большая бронзовая бомба|Большая железная бомба|Большая медная бомба|Бомба из черного железа|Гоблинская мортира|Грубая медная бомба|Грубый динамит|Динамит|Динамит "Pro-100-брос"|Железная граната|Концентрированный динамит|Мифриловая осколочная бомба|Небольшая бронзовая бомба|Низкосортный динамит|Пламя Шахрама|Твердый динамит|Ториевая граната|Тяжелый динамит|Фугасная бомба')
batch(3000,'Spell_Nature_Invisibilty','Большая невидимость|Невидимость|Повышенная быстрота')
batch(3000,'Ability_Mount_BlackDireWolf','Большой лесной волк|Коричневый волк|Рыжий волк|Стремительный бурый волк|Черный боевой волк|Черный волк')
batch(2000,'Spell_Shadow_CallofBone','Бродячая чума|Заразный выстрел|Рвотная чума|Чумное облако')
batch(500,'Temp','Бросить топливо в огонь|Бросок эля Черного Железа|Вызов знамени Каранга|Вызов прислужника|Гонг|Гонг из Зул\'Фаррака - гонг|Дух|Заклинание вызова дракончика Гнездовья|Заморозить яйцо из Гнездовья|Заморозить яйцо из Гнездовья - модель|Исцеление гнусь-лозы|Поместить некованную печать|Свеча Элуны|Создание шкатулки-духоловки|Стрела Айнаши|Фейерверк|Яйцо из Питомника|Яркий свет')
batch(2000,'INV_Misc_Bowl_01','Бросок бомбы-вонючки|Создание PX83-Энигматрона')
batch(1000,'Spell_Nature_Sleep','Бросок грязью|Ком грязи|Чернильные брызги')
batch(2000,'Spell_Misc_Drink','Бросок зелья|Пополнение')
batch(3000,'Ability_GolemStormBolt','Бросок камня|Бросок камня II|Обстрел|Обстрел II')
batch(1700,'Spell_Fire_Fire','Брызги пламени|Пламенное дыхание')
batch(3000,'Ability_Mount_Kodo_03','Бурый кодо|Огромный бурый кодо')
batch(2000,'Spell_Frost_IceStorm','Буря маны|Снежная буря')
batch(1500,'Spell_Fire_SealOfFire','Быстрая Защита от магии льда|Быстрый оберег от пламени')
batch(3000,'Ability_Poisons','Быстродействующий яд|Быстродействующий яд II|Быстродействующий яд III|Быстродействующий яд IV|Быстродействующий яд V|Быстродействующий яд VI')
batch(1500,'Spell_Holy_FlashHeal','Быстрое исцеление|Вспышка Света')
batch(3000,'Spell_Holy_GreaterHeal','Великое исцеление|Первая помощь')
batch(10000,'Spell_Fire_SelfDestruct','Взрыв|Транспортер: Круговзор')
batch(1500,'Spell_Shadow_UnholyFrenzy','Взрыв разума|Проклятие чумной крысы|Ярость Тула')
batch(5000,'Spell_Fire_SelfDestruct','Взрыв скелета-шахтера|Мгновенный взрыв|Подрыв')
batch(1000,'Spell_Fire_Fireball02','Взрывной выстрел|Разрывной выстрел')
batch(1500,'Spell_Fire_Volcano','Визуальный эффект исчезновения Оуро|Погружение - визуальный эффект')
batch(2000,'Spell_Nature_Cyclone','Вихрь|Песчаный вихрь')
batch(1000,'Spell_Frost_Wisp','Водяной пузырь|Студеное дыхание')
batch(10000,'Temp','Возвращение|Воззвание к Айвусу|Вызов Разелиха|Вызов призматического барьера|Гномский транспортер|Жертвенные паутинные железы|Зов Пустоты|Нарушение природного равновесия|Начертание древних рун|Освобождение Яростного Когтя|Очищение колодца Буйногривых|Очищение колодца Громового Рога|Очищение колодца Заиндевевшего Копыта|Призыв громового удара|Призыв удара Тьмы|Сотворение алтаря Призыва|Сотворение круга Зова|Сотворение ущелья Снов|Уничтожение призрачного магнита|Читательные пластины Виндзора (DND)')
batch(3000,'Ability_Mount_WhiteDireWolf','Вой Северного Волка|Лютый волк|Серый волк|Снежный волк|Стремительный лесной волк|Стремительный серый волк')
batch(2000,'Spell_Shadow_Possession','Вой банши|Похищение духа')
batch(3000,'Ability_Mount_NightmareHorse','Вороной боевой скакун|Вороной жеребец')
batch(10000,'Spell_Holy_Resurrection','Воскрешение|Искупление|Символ Жизни')
batch(1000,'Spell_Shadow_RaiseDead','Воскрешение мертвых|Призыв скелета из племени Атал\'ай')
batch(1300,'Temp','Воспламеняющий порошок Магаты|Применение мази|Саженец Таммры|Чары Мор\'рогала')
batch(3000,'Spell_Nature_MoonGlow','Восстановление духа|Восстановление духа II')
batch(1000,'Ability_Ambush','Всевидяшее Око Рисона|Мудрость зимы')
batch(2000,'Spell_Fire_Fire','Всплеск лавы|Нанесение урона машине|Призыв Огнезолов|Призыв живого жара|Разбитая душа|Сожжение плоти')
batch(1000,'Spell_Shadow_AntiShadow','Вуду|Панцирь Тени|Проклятие восстановления')
batch(1000,'Spell_Shadow_CurseOfMannoroth','Вудуистский сглаз|Проклятие нежити|Проклятие слабости')
batch(7000,'Temp','Вызов Древних|Набор для рисования|Очередь на медобслуживание')
batch(2000,'Spell_Shadow_LifeDrain','Вызов Ишамухала|Пошутить')
batch(2500,'Temp','Вызов Ши-Ротам|Оживление Ринго|Пленение щенка ворга|Уничтожение шатра')
batch(4000,'Temp','Вызов Эданы Коготь Ненависти|Изгнание призраков|Использование приманки|Очищение явления|Проклятие скверны|Собирание осадков|Создание одеяния мага|Создание сферы мага')
batch(1300,'Spell_Shadow_ChillTouch','Вызов бесцветного ворга|Вызов слюнявого ворга|Призыв жутеволка')
batch(10000,'Spell_Shadow_LifeDrain','Вызов бога-паука|Призыв Мизраэли')
batch(3000,'Spell_Nature_Swiftness','Вызов боевого коня|Призывание коня Скверны')
batch(2000,'Spell_Shadow_RaiseDead','Вызов восставшего лакея|Вызов зомби|Вызов скелета')
batch(1500,'Temp','Вызов орды Сокровища|Вызов орды Сокровища - визуальный эффект|Гнущаяся берцовая кость|Поместить призрачный магнит|Раскопки кобальта|Рассветный гамбит|Смерть Виндзора DND')
batch(5000,'Trade_Fishing','Выползки|Энергетический инкапсулятор кодо')
batch(1000,'Ability_Marksmanship','Выстрел из лука|Выстрел с арбалета|Выстрел с огнестрельного оружия')
batch(1500,'Spell_Shadow_Cripple','Вытягивание энергии|Изгнание')
batch(3000,'Spell_Holy_Heal','Глоток зелья|Глоток малого зелья')
batch(2000,'Spell_Nature_AbolishMagic','Гнев|Маяк Ущелья|Усиленный урон')
batch(3000,'Ability_Mount_Undeadhorse','Гнедой конь-скелет|Зеленый боевой конь-скелет|Конь смерти Ривендера|Конь-скелет|Красный боевой конь-скелет|Красный конь-скелет|Лиловый боевой конь-скелет|Наксрамасский конь смерти|Синий конь-скелет')
batch(1000,'Spell_Shadow_Metamorphosis','Гоблинская мина|Механическая белка|Мина клана Черного Железа')
batch(1500,'Spell_Nature_CorrosiveBreath','Головокружительная боль|Едкий яд')
batch(3000,'Spell_Shadow_ShadowWordDominate','Господство над душой|Контроль над разумом')
batch(3000,'Spell_Fire_FlameBolt','Град огненных шаров|Огненный плевок')
batch(3000,'Ability_TheBlackArrow','Град стрел|Град стрел II')
batch(2000,'Spell_Nature_Lightning','Грозовое дыхание|Искра|Ящеричья молния')
batch(4000,'Ability_Marksmanship','Дальний выстрел II|Дальний выстрел III')
batch(2500,'Spell_Shadow_BlackPlague','Двойник|Призыв болотного слизнюка')
batch(4000,'Spell_Nature_Purge','Дефибриллировать|Призывание Духа древности')
batch(3000,'Ability_Mount_WhiteTiger','Древний ледопард|Полосатый ледопард|Пятнистый полярный ледопард|Стремительный ледопард')
batch(3000,'Spell_Nature_SpiritWolf','Дух дикого волка|Дух дикого волка II|Призрачный волк')
batch(2000,'Spell_Holy_LayOnHands','Дух-целитель|Сильный исцеляющий идол')
batch(2500,'Spell_Nature_CorrosiveBreath','Едкий ядовитый плевок|Комок слизи|Отравляющий плевок|Отравляющий удар|Плевок мясника|Токсичный плевок|Ядовитый удар')
batch(1500,'Spell_Fire_SoulBurn','Жгучая боль|Ожог')
batch(2000,'Spell_Fire_Immolation','Жгучее пламя|Жертвенный огонь')
batch(1000,'Spell_Shadow_ShadowPact','Жуткокоготь|Проклятие Сталвана|Проклятие Тимми')
batch(4000,'Spell_Shadow_LifeDrain','ЗАКЛИНАНИЕ ЗАДАНИЯ ЧУ|Ностальгия|Освобождение Йеннику')
batch(5000,'INV_Misc_Bomb_05','Закладка заряда NG-5 (красного)|Закладка заряда NG-5 (синего)')
batch(2000,'Spell_Shadow_Teleport','Заключение|Хрустальная вспышка')
batch(2000,'Spell_Frost_FrostBolt02','Залп ледяных стрел|Морозная стрела')
batch(3000,'Spell_Shadow_ShadowBolt','Залп стрел Тьмы|Молния Бездны|Стрела Тьмы')
batch(500,'Ability_ImpalingBolt','Залп шипов|Острый шип')
batch(1000,'Spell_Nature_SlowPoison','Замедляющий яд|Медленный яд|Медленный яд II')
batch(3000,'INV_Ammo_Bullet_03','Запуск ракеты|Запуск снаряда')
batch(5000,'Spell_Shadow_EvilEye','Зарядка|Око Килрогга')
batch(2000,'Spell_Shadow_Fumble','Затмение зрения|Просветление')
batch(5000,'Spell_Holy_GreaterHeal','Зачарование нагрудника - дух I|Зачарование нагрудника - малое поглощение|Зачарование плаща - малое сопротивление|Наложение чар на нагрудник - поглощение l|Чары для нагрудника - дух I|Чары для оружия - истребитель животных|Чары для палаща - защита l')
batch(3000,'Spell_Holy_BlessingOfProtection','Защита Праудмура|Целебный круг')
batch(1000,'INV_Drink_03','Зеленый грог Гордока|Ром Рэмси')
batch(30000,'Spell_Shadow_LifeDrain','Змеиное очищение|Расширение кругозора')
batch(1000,'Spell_Fire_Fireball','Знак Пламени|Пламенный кнут|Усиленное пламя')
batch(2000,'Spell_Shadow_ChillTouch','Зов могилы|Испепеление|Пронзающая тень')
batch(3000,'Ability_Mount_JungleTiger','Золотой саблезуб|Изначальный леопард|Леопард|Рыжий саблезуб|Стремительный зулианский тигр|Стремительный рассветный саблезуб|Тигр')
batch(1000,'Spell_Shadow_LifeDrain','Изгнание грозового изгоя|Изгнание морского изгоя|Изгнание пылающего изгоя|Кровавый вой|Оплеуха')
batch(2000,'Spell_Shadow_SummonInfernal','Инфернал|Призыв инфернала-слуги')
batch(2000,'Spell_Nature_EarthBind','Испытание знаний|Оплетающие сети|Порыв ветра')
batch(1000,'Spell_Holy_Heal','Исцеляющая речь|Исцеляющая речь II')
batch(3000,'Spell_Shadow_UnsummonBuilding','Касание смерти|Леденящее касание Трелана')
batch(2000,'Spell_Nature_Drowsy','Касание увядания|Проклятие банши')
batch(3000,'Spell_Nature_Acid_01','Кислотный плевок|Плевок разъедающей кислоты')
batch(1000,'Spell_Fire_Immolation','Клинок фанатика|Огненный щит|Огненный щит II|Огненный щит III|Огненный щит IV')
batch(3000,'INV_Misc_MonsterClaw_02','Коварство ящера|Уничтожение яйца')
batch(1000,'Spell_Nature_Regeneration','Коготь зверя|Когти зверя II|Когти зверя III')
batch(4500,'Temp','Колокольчик Шая|Пробуждение Керлониана')
batch(2000,'Spell_Nature_Sleep','Кошмар Наралекса|Хрустальный сон')
batch(1500,'Spell_Shadow_LifeDrain02','Кража жизни|Поглощающая Тьма')
batch(2000,'Spell_Holy_HarmUndeadAura','Летучая зараза|Ослабление ловкости|Ослабление силы|Сокрушение духа')
batch(1000,'Ability_Racial_Cannibalize','Лютый рык|Рык|Угрожающее рычание|Устрашающий рык')
batch(3000,'Ability_Rogue_Disguise','Маскировка батрака|Маскировка крестьянина|Маскировка под Даларанского волшебника|Маскировка под дворфа из клана Черного Железа|Маскировка под пирата Южных морей|Маскировка под трогга Осколка Камня|Маскировка под члена Братства Справедливости|Маскировка под члена Синдиката|Постоянная иллюзия - Тирион|Постоянная иллюзия - Тирония')
batch(1000,'Spell_Shadow_Teleport','Массовое рассеивание|Призыв иллюзорного призрака|Призыв иллюзорного сновидца|Призыв иллюзорных волков|Щит отражения')
batch(2000,'Spell_Nature_ChainLightning','Мегавольт|Раздвоенная молния')
batch(3000,'Spell_Nature_Lightning','Молния|Сдвиг полярности|Скачущая молния')
batch(1000,'Spell_Shadow_Fumble','Неловкость|Неловкость II|Неловкость III')
batch(10000,'Spell_Fire_Fire','Обычный костер|Яркий костер')
batch(6000,'Spell_Fire_Fireball02','Огненная глыба|Ожог души')
batch(3000,'Spell_Fire_FireBolt02','Огненная стрела II|Огненная стрела III|Огненная стрела IV')
batch(3000,'Ability_Mount_Kodo_01','Огромный белый кодо|Огромный серый кодо|Серый кодо|Черный боевой кодо')
batch(6000,'Temp','Окрапление очищенной водой|Супер Кристалл')
batch(2000,'Spell_Shadow_CurseOfMannoroth','Ослабление|Проклятье племен')
batch(3000,'Ability_Mount_BlackPanther','Пантера|Полосатый саблезуб|Пятнистая пантера|Стремительный грозовой саблезуб|Стремительный туманный саблезуб|Черный боевой тигр|Черный ночной саблезуб')
batch(2000,'Ability_Poisons','Паразит|Ядовитый выстрел|Ядовитый гарпун')
batch(500,'Spell_Fire_Fireball02','Первородный огонь|Перцовая пушка')
batch(4500,'Spell_Holy_Restoration','Перевод Джаркала|Ремонт ожерелья Лаваша')
batch(7000,'Spell_Fire_SelfDestruct','Пламенная вспышка|Самоподрыв|Самоуничтожение')
batch(2500,'INV_Misc_Bowl_01','Поместить труп жесткозуба|Поместить труп льва|Применение соблазняющей железы|Создание гадальной чаши')
batch(2000,'Ability_Marksmanship','Попадание снайпера|Симуляция выстрела')
batch(10000,'Spell_Arcane_PortalIronForge','Портал Призывания принцессы|Портал в Стальгорн')
batch(10000,'Spell_Arcane_PortalDarnassus','Портал в Дарнас|Эффект Ритуала Рока')
batch(10000,'Spell_Arcane_PortalUnderCity','Портал в Каражан|Портал в Подгород')
batch(1500,'Spell_Magic_PolymorphPig','Превращение: свинья|Призыв духа вепря')
batch(2000,'Spell_Magic_LesserInvisibilty','Преображение жертвы|Простая групповая телепортация|Свиток заклятия Проявления')
batch(2000,'Spell_Shadow_CurseOfAchimonde','Прерывание важного дела|Прерывание дела')
batch(5000,'Spell_Nature_Purge','Призвать ветерана легиона Чернорука|Призвать страхопряда легиона Чернорука|Призыв стража-заклинателя|Призыв чудотворца|Призыв щитовой стражи')
batch(1000,'Spell_Arcane_Blink','Призыв|Разведчик Синдиката (МУРП) DND|Телепортация мажордома - визуальный эффект')
batch(2000,'Spell_Fire_SealOfFire','Призыв Иллюзорного кошмара|Призыв иллюзорного фантазма')
batch(3000,'Spell_Shadow_Haunting','Призыв марионеток Хелькулара|Темный шепот')
batch(1000,'Spell_Magic_LesserInvisibilty','Проклятие Шахрама|Простая телепортация|Простая телепортация другого игрока|Телепорт')
batch(2000,'Spell_Shadow_AntiShadow','Проклятие темного наставника|Проклятие шипов')
batch(5000,'Spell_Shadow_LifeDrain','Разговор с головами|Создание Тотема очищения|Создание воды провидцев')
batch(2000,'Spell_Shadow_Haunting','Разрушитель душ|Узы Чертополохха')
batch(2000,'Spell_Fire_Incinerate','Резак|Теневое пламя')
batch(1000,'INV_Drink_04','Ром Ромси "Черный ярлык"|Черный ром Ромси')
batch(20000,'Temp','Сапфирон DND|Экзорцизм Атиеша')
batch(2000,'Spell_Shadow_Charm','Сглаз Когтя Ворона|Угрожающий взгляд')
batch(500,'Ability_Ensnare','Сеть с крючьями|Электрическая сеть')
batch(1000,'Spell_Shadow_MindSteal','Слабоумие|Слабоумие II|Слабоумие III')
batch(3000,'Ability_Rogue_DualWeild','Смертельный яд|Смертельный яд II|Смертельный яд III|Смертельный яд IV|Смертельный яд V')
batch(3000,'Spell_Shadow_ManaBurn','Сожжение маны|Цепной ожог')
batch(3000,'INV_Stone_04','Создание камня здоровья|Создание камня здоровья (большого)|Создание камня здоровья (крошечного)|Создание камня здоровья (крупного)|Создание камня здоровья (малого)')
batch(3000,'Spell_Frost_ManaRecharge','Сол Л|Сол М|Сол У|Сол Х')
batch(1500,'Spell_Nature_Sleep','Сон|Спячка')
batch(1000,'Spell_Frost_WizardMark','Сопротивление магии льда|Сопротивление темной магии')
batch(2300,'Temp','Установка знамени|Установка сигнального факела')
batch(2500,'Spell_Nature_ChainLightning','Цепная молния|Цепной удар')
batch(1000,'Spell_Holy_MagicalSentry','Чародейский дух II|Чародейский дух III|Чародейский дух IV|Чародейский дух V')
batch(3000,'Ability_Temp','Элементаль земли|Элементаль огня')
DFUI_Libs.interrupts={
  ["Удар щитом"] = true,
  ["Зуботычина"] = true,
  ["Пинок"] = true,
  ["Земной шок"] = true,
  ["Громовая поступь"] = true,
  ["Оглушающий удар"] = true,
  ["Атака-оглушение"] = true,
  ["Перехват оглушение."] = true,
  ["Молот правосудия"] = true,
  ["Подлый трюк"] = true,
  ["Парализующий удар"] = true,
  ["Удар по почкам"] = true,
  ["Безмолвие"] = true,
  ["Антимагия"] = true,
  ["Антимагия - немота"] = true,
  ["Оглушить"] = true,
  ["Страх"] = true,
  ["Вой ужаса"] = true,
  ["Ментальный крик"] = true,
  ["Устрашающий крик"] = true,
  ["Звездный огонь - оглушение"] = true,
  ["Реванш - оглушение"] = true,
  ["Улучшенный контузящий выстрел"] = true,
  ["Сотрясение"] = true,
  ["Огнесдвиг"] = true,
  ["Затмение"] = true,
  ["Оглушение"] = true,
  ["Эффект оглушения дробящего оружия"] = true,
  ["Землетрясущий"] = true,
  ["Покаяние"] = true,
  ["Дезориентирующий выстрел"] = true,
  ["Ослепление"] = true,
  ["Спячка"] = true,
  ["Укус виверны"] = true,
  ["Грубая медная бомба"] = true,
  ["Большая медная бомба"] = true,
  ["Небольшая бронзовая бомба"] = true,
  ["Большая бронзовая бомба"] = true,
  ["Большая железная бомба"] = true,
  ["Мифриловая осколочная бомба"] = true,
  ["Фугасная бомба"] = true,
  ["Бомба из черного железа"] = true,
  ["Железная граната"] = true,
  ["Осколочная граната M73"] = true,
  ["Ториевая граната"] = true,
  ["Гоблинская мортира"] = true,
}
DFUI_Libs.class={
  ["Чернокнижник"] = "WARLOCK",
  ["Воин"] = "WARRIOR",
  ["Охотник"] = "HUNTER",
  ["Маг"] = "MAGE",
  ["Жрец"] = "PRIEST",
  ["Друид"] = "DRUID",
  ["Паладин"] = "PALADIN",
  ["Шаман"] = "SHAMAN",
  ["Разбойник"] = "ROGUE",
}
DFUI_Libs.judgements={
  ["Правосудие справедливости"] = true,
  ["Правосудие света"] = true,
  ["Правосудие мудрости"] = true,
  ["Правосудие воина света"] = true,
}
DFUI_Libs.debuffs={
  ['Внезапное оглушение']={[1]=5.0,[2]=8.0,[0]=8.0,},
  ['Вой ужаса']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Гнев деревьев']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=21.0,[5]=24.0,[6]=27.0,[0]=27.0,},
  ['Замедление']={[1]=10.0,[2]=15.0,[0]=15.0,},
  ['Запрет чар']={[1]=6.0,[2]=8.0,[0]=8.0,},
  ['Изгнание']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Изгнание нежити']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Кровопускание']={[1]=9.0,[2]=12.0,[3]=15.0,[4]=18.0,[5]=21.0,[6]=21.0,[7]=21.0,[0]=21.0,},
  ['Ледяная стрела']={[1]=5.0,[2]=6.0,[3]=6.0,[4]=7.0,[5]=7.0,[6]=8.0,[7]=8.0,[8]=9.0,[9]=9.0,[10]=9.0,[11]=9.0,[0]=9.0,},
  ['Ледяные оковы']={[1]=15.0,[2]=20.0,[0]=20.0,},
  ['Лунный огонь']={[1]=9.0,[2]=12.0,[3]=12.0,[4]=12.0,[5]=12.0,[6]=12.0,[7]=12.0,[8]=12.0,[9]=12.0,[10]=12.0,[0]=12.0,},
  ['Молот правосудия']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=6.0,[0]=6.0,},
  ['Оглушающий взрыв']={[1]=3.0,[2]=5.0,[0]=5.0,},
  ['Оглушить']={[1]=2.0,[2]=3.0,[3]=4.0,[0]=4.0,},
  ['Огненный шар']={[1]=4.0,[2]=6.0,[3]=6.0,[4]=8.0,[5]=8.0,[6]=8.0,[7]=8.0,[8]=8.0,[9]=8.0,[10]=8.0,[11]=8.0,[12]=8.0,[0]=8.0,},
  ['Отпугивание зверя']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Ошеломление']={[1]=25.0,[2]=35.0,[3]=45.0,[0]=45.0,},
  ['Порча']={[1]=12.0,[2]=15.0,[3]=18.0,[4]=18.0,[5]=18.0,[6]=18.0,[7]=18.0,[0]=18.0,},
  ['Превращение']={[1]=20.0,[2]=30.0,[3]=40.0,[4]=50.0,[0]=50.0,},
  ['Преследование']={[1]=10.0,[2]=20.0,[3]=30.0,[0]=30.0,},
  ['Сковывание нежити']={[1]=30.0,[2]=40.0,[3]=50.0,[0]=50.0,},
  ['Сон']={[1]=20.0,[2]=30.0,[0]=30.0,},
  ['Спячка']={[1]=20.0,[2]=30.0,[3]=40.0,[0]=40.0,},
  ['Страх']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
  ['Удар грома']={[1]=10.0,[2]=14.0,[3]=18.0,[4]=22.0,[5]=26.0,[6]=30.0,[0]=30.0,},
  ['Удар по почкам']={[1]=0,[2]=1.0,},
  ['Чародейские стрелы']={[1]=3.0,[2]=4.0,[3]=5.0,[4]=5.0,[5]=5.0,[6]=5.0,[7]=5.0,[8]=5.0,[0]=5.0,},
  ['Эффект замораживающей ловушки']={[1]=10.0,[2]=15.0,[3]=20.0,[0]=20.0,},
}
fixed(180.0,'"Дар Артаса"|Замшелые ноги|Замшелые руки|Зараза Желчной жабы|Заразный укус|Иссушающее прикосновение|Иссушающий яд|Колодец Света|Моровая лихорадка|Мучительные припадки|Призыв рыцаря|Проклятие Холодного Сердца|Проклятие восстановления|Проклятие шипов|Сущность красных драконов')
fixed(55.0,'Windsor Dismisses Horse DND')
fixed(7200.0,'[PH] Хрустальное тело - таймер|Дух Зандалара|Ободряющий клич Драконоборца')
fixed(10.0,'scaler test|Антимагия|Аспект Веноксиса|Атаковать Приказ|Аура Эмерисс|Благословение Нордрассила|Боевая аура|Боевая сеть|Болезнетворный плевок|Бросок грязью|Валун|Вихрь|Воздушные пузыри|Вытягивание души|Глубокий сон|Гнев Чумного|Гниение плоти|Гнилостная вонь|Головокружение|Головокружительная боль|Господство над разумом|Грохот|Дурманящий яд|Едкий ядовитый плевок|Задержка сигнала|Замедляющая жижа|Захват крылом|Инфернальный снаряд|Истощение души|Кара|Кислотные брызги|Клык Хрустального Паука|Кольцо стужи|Колючка девизавра|Крысизм|Лед|Ледяная могила|Ледяной взрыв|Ледяной выстрел|Летящая паутина|Лишение сил|Ловушка|Лунатизм|Молния Бездны|Мутагенный укол|Надвигающийся рок|Напор волн|Неотвратимый рок|Ой!|Оледенение|Оправдание|Осквернение|Ослепление|Отравляющий плевок|Отражение магии|Паразитирующий змей|Паутина II|Паутинный взрыв|Плевок мясника|Плевок разъедающей кислоты|Подрезать крылья|Полиморф: цыпленок|Полная заморозка|Порча земли|Поцелуй паука|Правосудие воина света|Правосудие мудрости|Правосудие света|Правосудие справедливости|Превращение в овцу|Приказ бешенства|Проклятие Аругала|Проклятие Джаммал\'ана|Проклятие Чумного|Прокол|Разоружение|Ранящий щит|Расчленение|Священный огонь|Сглаз|Серьезная рана|Сетестрел|Сеть|Сеть с крючьями|Смертельный удар|Смертное ложе|Сосредоточение внимания|Сосулька|Струя пара|Судейский молоточек|Теневое пламя|Тестовый удар W35|Тестовый удар W50|Топот|Удар сплеча|Умиротворение|Умысел|Усиленный урон|Усовершенствованный манекен-мишень - эффект возникновения|Хватка командования|Хваткие лозы|Химический пилинг|Чарующая колыбельная|Черная копоть|Электрическая сеть|Эффект порченой крови|Яд скорпида|Ядовитый град|Ядовитый удар|Ядовитый хвостокол')
fixed(4.0,'Антимагия - немота|Взрыв жука|Визг|Воспламенение|Дезориентирующий выстрел|Дымовая шашка|Запугивание|Звериная атака - эффект|Зуботычина|Кипяток|Контузящий выстрел|Липкая смола|Молот рыцаря|Общие узы|Око Бессмер\'тера|Парализующий удар|Подлый трюк|Полиморфный луч|Пониженная выносливость|Порыв ветра|Приливная хватка|Рывок|Священный взрыв|Смертоносный луч гномов|Торнадо|Ужасающий визг|Укус вдовы|Урон интеллекта|Урон ловкости|Урон силы|Урон стойкости|Хватка земли|Хваткие когти')
fixed(12.0,'Антинаправлятор|Аура яда|Вой банши|Выклевать глаз|Высасывание души|Дурманящий яд II|Затмение зрения|Знак Льда|Знак Природы|Извлечение сущности|Калечащий яд|Леденящее касание Трелана|Массовое исцеление|Неистовство бури|Низкий выпад|Огненная глыба|Огненный шок|Паутина III|Полоснуть|Проклятие банши|Проклятие изнеможения|Проклятие нежити|Пыльное облако|Раздирание плоти|Разорвать|Рой насекомых|Слабый яд|Смертельная отрава|Смертельная отрава II|Смертельная отрава III|Смертельная отрава IV|Смертельный яд|Смертельный яд II|Смертельный яд III|Смертельный яд IV|Смертельный яд V|Студеное дыхание|Тестовый разрыв|Убийственное жало|Удар бури|Укус виверны')
fixed(2.0,'Аспект Арлокк|Бочка - ловушка|Бросок топора|Град шипов|Громовая поступь|Доверие Големагга|Дрожь земли|Земной шок|Инстинкт выживания|Калечение|Кнут|Кольцо мороза|Крутящийся пробег|Ловкий пинок|Месть Огненного скелета|Морозная стрела|Мощный удар|Мощный удар щитом|Накинуться|Наскок|Неистовый нырок|Нити воздуха|Нокдаун|Оглушение|Оплеуха|Пинок - немота|Порочный страх|Привлечение яростня|Развеивание магии|Размах|Рука Рагнароса|Сильный трепет|Сокрушение головы|Сокрушение черепа|Сотрясение|Спешивающий выстрел|Страх чернокнижника|Удар головой|Удар хвостом|Ударная волна|Хлопушка Мэлоуна|Шквал топора|Эффект инфернала|Эффект страданий Таэлана')
fixed(5.0,'Аспект Джеклик|Аура Ануб\'Рукана|Аура Повелителя Крови|Безжалостно подрезать крылья|Безмолвие|Беспощадная взбучка|Болезненный удар|Взорвать ману|Визг банши|Вопли прошлого|Выброс слизи|Выпад тенеохотника|Выявление слабости|Гейзер|Генератор призыва Айс Вентурона|Грозовой удар|Громовой удар|Гул земли|Древнее отчаяние|Засасывающая жижа|Контратака|Крепкий щипок|Кулак Рагнароса|Леденящий коготь|Ледяная аура|Ледяная хватка|Массовая зуботычина|Мгновенная заморозка|Морозная стрела защита|Мощь Шахрама|Обморожение|Оглушающий удар|Ожог Тьмы|Оковы земли|Оскверняющая аура|Отражающее поле|Перемещение духа|Пинок|Пленение древня|Последствия|Поступь Азретока|Похищение жизни|Похищение маны|Превращение Балназзара - оглушение|Прикосновение Когтя Ворона|Пробуждение глиняных землестражей|Проклятие Мардука|Пугающий рык|Разрыв мышц|Рука Тауриссана|Сила Племени: бронзовый|Сила Племени: красный|Сильнейший страх|Смертельный раскол|Сокрушение демона|Сол Л|Справедливость господина|Стигийская хватка|Тест стазиса|Удар тенеохотника|Удержание|Ужасающий рев|Улучшенное подрезание сухожилий|Устрашающий рык|Уязвимость к заклинаниям|Холод III PROC|Эфект появления манекена цели|Эффект насмешки ложной мишени Гизлока')
fixed(6.0,'Аспект Мар\'ли|Аура ритуальной свечи|Благословение Черного Похода|Боевой приказ|Броня Мощи|Взрывная волна|Вызывающий крик|Вызывающий рев|Дисбалансирующий удар|Долгое оцепенение|Дразнящий удар|Жуки-трупоеды|Звездные осколки|Комок слизи|Кровавый клык|Крылья отчаяния|Ледяной коготь|Личиночный студень|Мертвенный вой|Месть Кривой Сосны|Мясорубка|Насылание безумия|Непереносимый смрад|Нокаут|Оплетающие сети|Ответный удар|Поглощающее пламя|Покаяние|Пронзительный визг|Пронзительный вой|Пугающий визг|Рваная рана|Сила Племени: зеленый|Сила Племени: синий|Смерть надсмотрщика из клана Черного Железа|Стрела Тьмы|Тыквовинская страшилка|Удар щитом|Удушение|Укус ярости|Хрустальный взгляд|Червестудень|Ярость Арантира')
fixed(1.0,'Атака вепря|Атака-оглушение|Жестокий ветер|Скачок|Снятие всех кандалов')
fixed(8.0,'Аура агонии|Волшебный вихрь|Горящие ветра|Гриб Болотного Плавника|Жертвоприношение|Живая бомба|Залп ледяных стрел|Запутывание|Изнуряющая атака|Искажение времени|Иссушающий удар|Кольцо льда|Кровавый насос|Леденящее прикосновение|Ледяной шок|Ментальный крик|Молот бурь|Наложение ледяного клейма|Обращение в камень|Оглушительный визг|Опутывающая сеть|Опутывающие сети|Паника|Парализующий яд|Паутина|Первородный огонь|Повреждение сухожилий|Праведный огонь|Превращение наоборот|Пугающий вопль|Разрыв сухожилий|Растерзать|Смертельная рана|Сожжение маны|Тень Черноскала|Угрожающий взгляд|Узы Чертополохха|Укус гадюки|Уничтожение|Успокоительный яд|Устрашающий крик|Устрашающий рев|Цап за руку|Чесотка|Чумной туман|Эффект открытой раны')
fixed(30.0,'Аура повиновения|Безрассудная атака|Берсерк|Бросок факела|Варварский штурм|Варварский штурм II|Варварский штурм III|Варварский штурм IV|Варварский штурм V|Векнисский катализатор|Взрыв факела|Воющий клинок|Всплеск кислоты|Выплеск магмы|Вытягивание благословления|Вытягивание жизни|Гниение разума|Гнилостное дыхание|Гнилостный укус|Деморализующий крик|Деморализующий рев|Дикая магия|Едкий яд|Жгучая вспышка|Жестокий яд|Заключение|Знак детонации|Катализатор Улья Зара|Кислота землееда|Кислота проходчика|Кислотная слизь|Кислотный плевок|Клеймо Черепокованого|Когти Эсхандара|Кошмарное существо|Ложная мишень Джеффа 1|Ложная мишень Джеффа 2|Медленный яд|Медленный яд II|Мозгоруб|Невольная трансформация|Некротический яд|Неловкость|Неловкость II|Неловкость III|Объятие Вдовы|Оскверненные тотемы|Ослабление доспеха|Ослабляющая болезнь|Палка погонщика рабов|Парализация|Паутина Нараксиса|Паучий яд|Пламень|Повреждение мозга|Порочное лечение|Потрошитель Гутгора|Прерывание завершения работы (PT)|Прием "Взрывное сердце пяти жирных пальцев"|Проклятие косноязычия|Пронзание брони|Проникающий молот из ивы|Разрушитель душ|Раскол брони|Рассекающий колун|Сглаз Когтя Ворона|Сгусток магмы|Слабоумие|Слабоумие II|Слабоумие III|Создание Взрыв сердца Хаккара|Создание ауры Зула|Создание сердца Хаккара - провал|Создание сердца Хаккара - создание круга|Сокрушение доспеха|Стужа|Угрожающее рычание|Удар воина Света|Укус бешенства|Усиленное пламя|Уязвимость к огню|Уязвимость к стихиям|Флакон яда|Черная стрела|Яд|Яд Атал\'аи|Яд воспоминаний Дирга|Яд кровоцвета|Яд равазавра')
fixed(3.0,'Аура страха|Боевой штандарт|Взрыв бочонка|Взрыв яйца|Вспышка безумия|Град|Грохот земли|Дистиллятор эктоплазмы|Затмение|Звездный огонь - оглушение|Истребление|Касание Огненного скелета|Ледниковый рев|Лик смерти|Метание топора|Оберег лености - воздействие|Облако дыма|Огнесдвиг|Перехват - оглушение|Перехват оглушение.|Подножка|Помещено|Поступь Скверны|Поток слизи|Приливное подчинение|Провокация|Прокусить лодыжку|Пытка разума|Раскатистый рев|Расстройство ума|Реванш - оглушение|Рык|Тина|Топот кодо|Удар Рак-Зора|Удар щитом - немота|Ужасающий вой|Улучшенный контузящий выстрел|Устрашение|Уязвимость|Эффект медлительности|Эффект надоедания|Эффект оглушения дробящего оружия')
fixed(11.0,'БИИИП!')
fixed(20.0,'Бич Злобы|Болезнетворный удар|Ветрожнец|Возгорание|Воля Хаккара|Гномская шапка контроля над разумом|Горящий адреналин|Гулкий рык|Жидкая руда|Иллюзии Джин\'до|Истинное счастье|Исчезновение|Костяной расплав|Луч супер-уменьшения|Могущественное превращение|Нанесение увечья|Неисправность стремительного движения|Ползучий мор|Приручение большого скального вепря|Приручение зверя|Приручение медведя-ледолапа|Проклятый клинок|Проколотая броня|Растворение брони|Случайное превращение|Смертельный укус скорпида|Страж сети|Трещина в черепе|Увечье|Укус скорпида|Уменьшающий луч|Цепи Кел\'Тузада|Шепот К\'Туна|Эффект взрывной ловушки')
fixed(3600.0,'Благословление вождя|Броня IV|Водяные миазмы|Защита от льда|Защита от темной магии|Здоровье II|Интеллект IX|Ловкость VIII|Огненная защита|Праздник Огня - неистовство|Праздник Огня - стойкость|Природная защита|Регенерация IV|Священная защита')
fixed(300.0,'Блуждающие духи|Бродячая чума|Воспламенение маны|Всецветная мутация|Вызов Мардука Черного|Гнилостный фермент|Дар Аругала|Зараженная рана|Заразный выстрел|Заразный шип|Илистая топь|Колючее жало|Мощь сока|Неотвязные призраки|ОД оберег|Ослабление ловкости|Ослабление силы|Порабощение демона|Проклятие Гееннаса|Проклятие Люцифрона|Проклятие Огненного клейма|Проклятие Тенерога|Проклятие Тьмы|Проклятие стихий|Проклятье Шаззраха|Разъедающая кислота|Разъединение|Рвотная чума|Смерть от утопления|Темная жижа|Темная энергия|Удар ауры|Утраченный навык|Яд паучьего монстра|Яростный вой')
fixed(900.0,'Боевой крик|Древний ужас|Древняя истерия|Иссушающий жар|Прижигание пламенем|Приручение бронескорпа|Приручение взрослого долгонога|Приручение волка прерий|Приручение лютого пятнистого вепря.|Приручение ночного саблезуба|Приручение перепелятника|Приручение приливного краба|Приручение снежного леопарда|Приручение совиного крикуна|Приручение чащобного тенетника|Проклятие Тутен\'каш|Проклятие отмщения|Проклятье павших Маграм')
fixed(1800.0,'Божественный дух|Болезненная усталость|Вурдалачий мор|Гнойная сыпь|Гнойный укус|Знак дикой природы|Лунная удача|Невосприимчивость|Оживление души|Поощрение|Праздничная удача!|Проклятье племен|Пронзающая тень|Силитидова чума|Сильный чародейский эликсир|Слизентерия|Слизняк|Слово Света: Стойкость духа|Чародейский интеллект|Черный гной')
fixed(45.0,'Болотный яд|Гнилая желчь|Кривое зеркало|Морозная слабость|Огненная слабость|Пламенный кнут|Природная слабость|Разбитые доспехи|Теневая слабость|Удар пламенем|Чародейская слабость|Яд смертоносной пиявки|Ядовитое жало|Ядовитое облако')
fixed(2.5,'Буйство|Взрывание|Громовой грохот|Неожиданная атака')
fixed(15.0,'Вбирание|Власть|Вой банши Плеть Ночи|Вытягивание здоровья|Глубокая дремота|Друидская дремота|Жажда крови|Жертвенный огонь|Жесткий щипок|Жестокий рывок|Зимняя стужа|Знак Тьмы|Изнурение|Ком грязи|Корни хлыстня|Кошмар Наралекса|Кровавый вой|Кровоизлияние|Кровь|Ледяной взгляд|Ледяной ожог|Лютый рык|Мучительная боль|Нейтрализующий яд|Одурманивание|Оковы магмы|Орлиный коготь|Отравление разума|Отравляющий град|Отупляющая боль|Пелена Тени|Пиявка ауры (PT)|Плевок рассеяния|Поглощение|Подрезать сухожилия|Порабощение|Порча души|Похищение души|Пронзающий выстрел|Прорубание брони|Расплавленный металл|Смертоносная рана|Соблазн|Статический контур|Страх (NYI)|Суль-траз|Схватить оружие|Теневой приказ|Ужасное кровопускание|Укус змеи|Умиротворение животного|Усмирение|Уязвимость к Тьме|Холод|Хрустальный сон|Чернильные брызги|Эффект обжигающей ловушки|Эффект стазиса|Ядовитый плевок|Ядовитый тычок')
fixed(600.0,'Водобоязнь|Вурдалачий гной|Вызов Джариен и Сотоса DND|Вызов Исалиена DND|Вызов Кормока DND|Вызов Лорда Вальтхалака DND|Вызов Мора Серое Копыто DND|Вызов Телрина DND|Вызов различных DND|Запятнанный разум|Колдовство бронзовых драконов|Колдовство зеленых драконов|Колдовство красных драконов|Колдовство синих драконов|Колдовство черных драконов|Мысленная дрожь|Мысленная чума|Обнаружение большей невидимости|Отмщение|Подводное дыхание|Проклятая кровь|Проклятие Сталвана|Проклятие крови|Свиток заклятия Проявления|Слизистая лихорадка|Черви кадавра|Шипы')
fixed(60.0,'Возжигание пламени|Гниль|Господство над душой|Жуткокоготь|Зов могилы|Испепеление|Кислота Хаккара|Контроль над разумом|Маяк Ущелья|Метка Каззака|Немощь|Нерешительность|Облучение|Объятия вампира|Охотник|Парализующий крик|Погружение|Ползучая плесень|Призыв Освобожденной души|Призыв духа Дарроушира|Проклятие Молота Ужаса|Проклятие Повелителя элементалей|Проклятие Тимми|Проклятие мрачнодерева|Проклятие рока|Проклятие темного наставника|Разъедающая слизь|Расплавленная броня|Священный раскол|Сожжение плоти|Сосредоточенный яд|Терзания|Токсическая инфекция|Управление техникой|Урожай душ|Уют очага|Эффект младшего скорпионьего яда|Яд Наблюдателя|Ядовитый гарпун')
fixed(40.0,'Волшебный огонь|Волшебный огонь (зверь)|Мор|Чума|Яд пиявки')
fixed(24.0,'Всепожирающая чума|Проклятие агонии|Тестовое проклятие агонии')
fixed(120.0,'Вудуистский сглаз|Вызов духа крикуна|Гибельный яд|Дух Лунокогтя|Заразная слизь|Знак Пламени|Изнуряющее прикосновение|Касание увядания|Летучая зараза|Ловушка-вонючка|Ментальная власть|Метка Арлокк|Метка охотника|Обессиливающий сглаз|Одержимость|Ослабление|Предательская стужа|Призыв конного рыцаря|Прикосновение слабости|Проклятие Мертвого Леса|Проклятие безрассудства|Проклятие бессилия|Проклятие маразма|Проклятие ока|Проклятие слабости|Проклятье Хаккара|Пьяный яд|Распознавание магии|Уменьшение|Хрустальный удар|Черная слизь|Ядовитая слюна|Ядовитый катализатор|Ярость Тула')
fixed(18.0,'Гаррота|Запутывание хлыстня|Кровоточащая рана|Слово Тьмы: Боль')
fixed(9.0,'Глубокая рана|Жгучее пламя|Пленение духа|Пленение духа гончей Скверны|Пленение духа огненного голема|Прокалывание|Ядовитый заряд')
fixed(16.0,'Горение души')
fixed(25.0,'Демоническая вилка|Замедляющий яд|Кислотный град|Радиационное заражение|Рана')
fixed(14.0,'Дурманящий яд III|Проклятие чумной крысы')
fixed(90.0,'Дыхание Саргераса|Поганочный цвет|Черный мор')
fixed(7.0,'Завеса тьмы|Кружение паутины|Отвлекающее движение|Призрачный удар')
fixed(240.0,'Заразная гниль|Мутация жука|Проклятие Тула|Чумное облако')
fixed(21.0,'Засуха|Лихорадка дряхлости')
fixed(75.0,'Знак Бломе|Знак Зелиека|Знак Кортазза|Знак Могрейна|Паразит|Ядовитый выстрел')
fixed(2700.0,'Мрачноозерная поганка')
fixed(1.7,'Ненависть к нулю')
fixed(1.5,'Окоченение')
fixed(1200.0,'Отравление грибом-малиновиком|Сокрушение духа|Столбняк|Эликсир великанов')
fixed(50.0,'Превращение: корова|Превращение: свинья|Превращение: черепаха')
fixed(604800.0,'Призыв исцеляющей келебрийской лозы')
fixed(230.0,'Призыв ученика')
DFUI_Libs.debuffs['Конус холода']={[0]=8.0,}
return
end
if lang=="zhCN" then
for _,name in ipairs({
  '蝰蛇',
  '甲壳虫',
  '钟楼蝙蝠',
  '黄蟾蜍',
  '黑老鼠',
  '棕色土拨鼠',
  '笼中的兔子',
  '笼中的绵羊',
  '笼中的松鼠',
  '笼中的蟾蜍',
  '猫',
  '鸡',
  '克莱奥',
  '熔核鼠',
  '乳牛',
  '奶牛',
  '被治愈的鹿',
  '被治愈的瞪羚',
  '矿道老鼠',
  '鹿',
  '狗',
  '喵喵',
  '被控制的矿道老鼠',
  '利牙',
  '小鹿',
  '火甲虫',
  '长毛兔',
  '青蛙',
  '瞪羚',
  '野兔',
  '马',
  '大蟾蜍',
  '被感染的鹿',
  '被感染的松鼠',
  '丛林蟾蜍',
  '克拉兰克的温度计',
  '雷蒂',
  '熔岩蟹',
  '噬鱼蛇',
  '老鼠',
  '毕勾沃斯先生',
  '尼波斯',
  '诺拉姆',
  '老马布兰契',
  '鹦鹉',
  '小猪',
  'Pirate treasure trigger mob',
  '瘟疫虫',
  '瘟疫蛆',
  '瘟疫鼠',
  '瘟疫白蚁',
  '草原土拨鼠',
  '兔子',
  '山羊',
  '老鼠',
  '骑乘用山羊',
  '蟑螂',
  '萨罗米',
  '鱼群',
  '蝎子',
  '小绵羊',
  '绵羊',
  '辛德拉小精灵',
  '生病的鹿',
  '生病的瞪羚',
  '蛇',
  '蜘蛛',
  '斯派克',
  '松鼠',
  '猪',
  '腐化蟑螂',
  '腐化鼠',
  '蟾蜍',
  '小乌龟',
  '安德弗特',
  '伊露恩之音',
  '路径点(只有GM可见)',
  '小精灵',
}) do t.critters[name]=true end
t.totems={
  ["祛病图腾"] = "spell_nature_diseasecleansingtotem",
  ["土元素图腾"] = "spell_nature_earthelemental_totem",
  ["地缚图腾"] = "spell_nature_strengthofearthtotem02",
  ["火元素图腾"] = "spell_fire_elemental_totem",
  ["火焰新星图腾"] = "spell_fire_sealoffire",
  ["抗火图腾"] = "spell_fireresistancetotem_01",
  ["火舌图腾"] = "spell_nature_guardianward",
  ["抗寒图腾"] = "spell_frostresistancetotem_01",
  ["风之优雅图腾"] = "spell_nature_invisibilitytotem",
  ["根基图腾"] = "spell_nature_groundingtotem",
  ["治疗之泉图腾"] = "Inv_spear_04",
  ["熔岩图腾"] = "spell_fire_selfdestruct",
  ["法力之泉图腾"] = "spell_nature_manaregentotem",
  ["法力之潮图腾"] = "spell_frost_summonwaterelemental",
  ["自然抗性图腾"] = "spell_nature_natureresistancetotem",
  ["清毒图腾"] = "spell_nature_poisoncleansingtotem",
  ["灼热图腾"] = "spell_fire_searingtotem",
  ["岗哨图腾"] = "spell_nature_removecurse",
  ["石爪图腾"] = "spell_nature_stoneclawtotem",
  ["石肤图腾"] = "spell_nature_stoneskintotem",
  ["大地之力图腾"] = "spell_nature_earthbindtotem",
  ["天怒图腾"] = "spell_fire_totemofwrath",
  ["战栗图腾"] = "spell_nature_tremortotem",
  ["风怒图腾"] = "spell_nature_windfury",
  ["风墙图腾"] = "spell_nature_earthbind",
  ["空气之怒图腾"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "割裂",
  ["Kidney Shot"] = "肾击",
  ["Rend"] = "撕裂",
  ["Shadow Word: Pain"] = "暗言术：痛",
  ["Demoralizing Shout"] = "挫志怒吼",
  ["Frostbolt"] = "寒冰箭",
  ["Gouge"] = "凿击",
}
return
end
for _,name in ipairs({
  'Adder',
  'Beetle',
  'Belfry Bat',
  'Biletoad',
  'Black Rat',
  'Brown Prairie Dog',
  'Caged Rabbit',
  'Caged Sheep',
  'Caged Squirrel',
  'Caged Toad',
  'Cat',
  'Chicken',
  'Cleo',
  'Core Rat',
  'Cow',
  'Cow',
  'Cured Deer',
  'Cured Gazelle',
  'Deeprun Rat',
  'Deer',
  'Dog',
  'Effsee',
  'Enthralled Deeprun Rat',
  'Fang',
  'Fawn',
  'Fire Beetle',
  'Fluffy',
  'Frog',
  'Gazelle',
  'Hare',
  'Horse',
  'Huge Toad',
  'Infected Deer',
  'Infected Squirrel',
  'Jungle Toad',
  'Krakle\'s Thermometer',
  'Lady',
  'Larva',
  'Lava Crab',
  'Maggot',
  'Moccasin',
  'Mouse',
  'Mr. Bigglesworth',
  'Nibbles',
  'Noarm',
  'Old Blanchy',
  'Parrot',
  'Pig',
  'Pirate treasure trigger mob',
  'Plagued Insect',
  'Plagued Maggot',
  'Plagued Rat',
  'Plagueland Termite',
  'Polymorphed Chicken',
  'Polymorphed Rat',
  'Prairie Dog',
  'Rabbit',
  'Ram',
  'Rat',
  'Riding Ram',
  'Roach',
  'Salome',
  'School of Fish',
  'Scorpion',
  'Sheep',
  'Sheep',
  'Shen\'dralar Wisp',
  'Sickly Deer',
  'Sickly Gazelle',
  'Snake',
  'Spider',
  'Spike',
  'Squirrel',
  'Swine',
  'Tainted Cockroach',
  'Tainted Rat',
  'Toad',
  'Transporter Malfunction',
  'Turtle',
  'Underfoot',
  'Voice of Elune',
  'Waypoint (Only GM can see it)',
  'Wisp',
}) do t.critters[name]=true end
t.totems={
  ["Disease Cleansing Totem"] = "spell_nature_diseasecleansingtotem",
  ["Earth Elemental Totem"] = "spell_nature_earthelemental_totem",
  ["Earthbind Totem"] = "spell_nature_strengthofearthtotem02",
  ["Fire Elemental Totem"] = "spell_fire_elemental_totem",
  ["Fire Nova Totem"] = "spell_fire_sealoffire",
  ["Fire Resistance Totem"] = "spell_fireresistancetotem_01",
  ["Flametongue Totem"] = "spell_nature_guardianward",
  ["Frost Resistance Totem"] = "spell_frostresistancetotem_01",
  ["Grace of Air Totem"] = "spell_nature_invisibilitytotem",
  ["Grounding Totem"] = "spell_nature_groundingtotem",
  ["Healing Stream Totem"] = "Inv_spear_04",
  ["Magma Totem"] = "spell_fire_selfdestruct",
  ["Mana Spring Totem"] = "spell_nature_manaregentotem",
  ["Mana Tide Totem"] = "spell_frost_summonwaterelemental",
  ["Nature Resistance Totem"] = "spell_nature_natureresistancetotem",
  ["Poison Cleansing Totem"] = "spell_nature_poisoncleansingtotem",
  ["Searing Totem"] = "spell_fire_searingtotem",
  ["Sentry Totem"] = "spell_nature_removecurse",
  ["Stoneclaw Totem"] = "spell_nature_stoneclawtotem",
  ["Stoneskin Totem"] = "spell_nature_stoneskintotem",
  ["Strength of Earth Totem"] = "spell_nature_earthbindtotem",
  ["Totem of Wrath"] = "spell_fire_totemofwrath",
  ["Tremor Totem"] = "spell_nature_tremortotem",
  ["Windfury Totem"] = "spell_nature_windfury",
  ["Windwall Totem"] = "spell_nature_earthbind",
  ["Wrath of Air Totem"] = "spell_nature_slowingtotem",
}
t.dyndebuffs={
  ["Rupture"] = "Rupture",
  ["Kidney Shot"] = "Kidney Shot",
  ["Rend"] = "Rend",
  ["Shadow Word: Pain"] = "Shadow Word: Pain",
  ["Demoralizing Shout"] = "Demoralizing Shout",
  ["Frostbolt"] = "Frostbolt",
  ["Gouge"] = "Gouge",
}

-- zhTW 1.12 spell names cross-checked against the local Babble-Spell-2.2
-- zhTW glossary (r25188). Keep English keys for mixed logs. Skip collisions.
if lang=="zhTW" then
    local names={
        ["Aimed Shot"]="瞄準射擊",
        ["Ambush"]="伏擊",
        ["Ancestral Spirit"]="先祖之魂",
        ["Arcane Explosion"]="魔爆術",
        ["Arcane Intellect"]="祕法智慧",
        ["Arcane Missiles"]="祕法飛彈",
        ["Arcane Shot"]="祕法射擊",
        ["Astral Recall"]="星界傳送",
        ["Auto Shot"]="自動射擊",
        ["Backstab"]="背刺",
        ["Banish"]="放逐術",
        ["Bash"]="重擊",
        ["Basic Campfire"]="基礎篝火",
        ["Battle Shout"]="戰鬥怒吼",
        ["Black Arrow"]="黑箭",
        ["Blackout"]="昏厥",
        ["Blast Wave"]="衝擊波",
        ["Blind"]="致盲",
        ["Blink"]="閃現術",
        ["Blizzard"]="暴風雪",
        ["Bloodthirst"]="嗜血",
        ["Bright Campfire"]="明亮篝火",
        ["Chain Heal"]="治療鍊",
        ["Chain Lightning"]="閃電鏈",
        ["Challenging Roar"]="挑戰咆哮",
        ["Challenging Shout"]="挑戰怒吼",
        ["Charge"]="衝鋒",
        ["Charge Stun"]="衝鋒擊昏",
        ["Cheap Shot"]="偷襲",
        ["Chilled"]="冰凍",
        ["Cleave"]="順劈斬",
        ["Closing"]="關閉",
        ["Concussion Blow"]="震盪猛擊",
        ["Concussive Shot"]="震盪射擊",
        ["Cone of Cold"]="冰錐術",
        ["Corruption"]="腐蝕術",
        ["Counterattack"]="反擊",
        ["Counterspell"]="法術反制",
        ["Counterspell - Silenced"]="法術反制 - 沉默",
        ["Create Healthstone"]="製造治療石",
        ["Crippling Poison"]="致殘毒藥",
        ["Cure Disease"]="祛病術",
        ["Curse of Agony"]="痛苦詛咒",
        ["Curse of Doom"]="厄運詛咒",
        ["Curse of Exhaustion"]="疲勞詛咒",
        ["Curse of Idiocy"]="癡呆詛咒",
        ["Curse of Recklessness"]="魯莽詛咒",
        ["Curse of Shadow"]="暗影詛咒",
        ["Curse of Tongues"]="語言詛咒",
        ["Curse of Weakness"]="虛弱詛咒",
        ["Curse of the Elements"]="元素詛咒",
        ["Deadly Poison"]="致命毒藥",
        ["Deadly Poison II"]="致命毒藥 II",
        ["Deadly Poison III"]="致命毒藥 III",
        ["Deadly Poison IV"]="致命毒藥 IV",
        ["Deadly Poison V"]="致命毒藥 V",
        ["Death Coil"]="死亡纏繞",
        ["Demoralizing Roar"]="挫志咆哮",
        ["Demoralizing Shout"]="挫志怒吼",
        ["Detect Greater Invisibility"]="偵測強效隱形",
        ["Detect Magic"]="偵測魔法",
        ["Devouring Plague"]="噬靈瘟疫",
        ["Disarm"]="繳械",
        ["Disarm Trap"]="解除陷阱",
        ["Disenchant"]="分解",
        ["Dismiss Pet"]="解散野獸",
        ["Dispel Magic"]="驅散魔法",
        ["Divine Spirit"]="神聖之靈",
        ["Drain Life"]="吸取生命",
        ["Drain Mana"]="吸取法力",
        ["Drain Soul"]="吸取靈魂",
        ["Earth Shock"]="地震術",
        ["Elemental Fury"]="元素之怒",
        ["Enslave Demon"]="奴役惡魔",
        ["Entangling Roots"]="糾纏根鬚",
        ["Entrapment"]="誘捕",
        ["Escape Artist"]="逃命專家",
        ["Eviscerate"]="剔骨",
        ["Execute"]="斬殺",
        ["Exorcism"]="驅邪術",
        ["Explosive Trap Effect"]="爆炸陷阱效果",
        ["Expose Armor"]="破甲",
        ["Eye of Kilrogg"]="基爾羅格之眼",
        ["Eyes of the Beast"]="野獸之眼",
        ["Faerie Fire"]="精靈之火",
        ["Faerie Fire (Feral)"]="精靈之火（野性）",
        ["Far Sight"]="視界術",
        ["Fear"]="恐懼術",
        ["Ferocious Bite"]="兇猛撕咬",
        ["Fire Blast"]="火焰衝擊",
        ["Fire Shield"]="火焰之盾",
        ["Fire Vulnerability"]="火焰易傷",
        ["Fireball"]="火球術",
        ["Firebolt"]="火焰箭",
        ["First Aid"]="急救",
        ["Flame Shock"]="烈焰震擊",
        ["Flamestrike"]="烈焰風暴",
        ["Flash Heal"]="快速治療",
        ["Flash of Light"]="聖光閃現",
        ["Freezing Trap Effect"]="冰凍陷阱效果",
        ["Frost Resistance"]="冰霜抗性",
        ["Frost Shock"]="冰霜震擊",
        ["Frostbite"]="霜寒刺骨",
        ["Frostbolt"]="寒冰箭",
        ["Garrote"]="絞喉",
        ["Ghost Wolf"]="幽魂之狼",
        ["Ghostly Strike"]="鬼魅攻擊",
        ["Gouge"]="鑿擊",
        ["Greater Heal"]="強效治療術",
        ["Growl"]="低吼",
        ["Hammer of Justice"]="制裁之錘",
        ["Hammer of Wrath"]="憤怒之錘",
        ["Hamstring"]="斷筋",
        ["Harass"]="侵擾",
        ["Heal"]="治療術",
        ["Healing Touch"]="治療之觸",
        ["Healing Wave"]="治療波",
        ["Hellfire"]="地獄烈焰",
        ["Hemorrhage"]="出血",
        ["Herb Gathering"]="採集草藥",
        ["Heroic Strike"]="英勇打擊",
        ["Hex of Weakness"]="虛弱妖術",
        ["Hibernate"]="休眠",
        ["Holy Fire"]="神聖之火",
        ["Holy Light"]="聖光術",
        ["Holy Shield"]="神聖之盾",
        ["Holy Shock"]="神聖震擊",
        ["Holy Wrath"]="神聖憤怒",
        ["Howl of Terror"]="恐懼嚎叫",
        ["Ignite"]="點燃",
        ["Immolate"]="獻祭",
        ["Immolation Trap"]="獻祭陷阱",
        ["Immolation Trap Effect"]="獻祭陷阱效果",
        ["Impact"]="衝擊",
        ["Impale"]="穿刺",
        ["Improved Concussive Shot"]="強化震盪射擊",
        ["Improved Hamstring"]="強化斷筋",
        ["Improved Scorpid Sting"]="強化毒蠍釘刺",
        ["Improved Wing Clip"]="強化摔絆",
        ["Incinerate"]="燒盡",
        ["Inferno"]="地獄火",
        ["Insect Swarm"]="蟲群",
        ["Instant Poison"]="速效毒藥",
        ["Instant Poison II"]="速效毒藥 II",
        ["Instant Poison III"]="速效毒藥 III",
        ["Instant Poison IV"]="速效毒藥 IV",
        ["Instant Poison V"]="速效毒藥 V",
        ["Instant Poison VI"]="速效毒藥 VI",
        ["Intercept Stun"]="攔截昏迷",
        ["Intimidating Shout"]="破膽怒吼",
        ["Intimidation"]="脅迫",
        ["Judgement"]="審判",
        ["Judgement of Light"]="聖光審判",
        ["Judgement of Wisdom"]="智慧審判",
        ["Judgement of the Crusader"]="十字軍審判",
        ["Kick"]="腳踢",
        ["Kick - Silenced"]="腳踢 - 沉默",
        ["Kidney Shot"]="腎擊",
        ["Lesser Heal"]="次級治療術",
        ["Lesser Healing Wave"]="次級治療波",
        ["Lesser Invisibility"]="次級隱形術",
        ["Life Tap"]="生命分流",
        ["Lightning Bolt"]="閃電箭",
        ["Lightning Breath"]="閃電吐息",
        ["Lightning Shield"]="閃電之盾",
        ["Lightwell"]="光束泉",
        ["Long Daze"]="長時間眩暈",
        ["Mace Stun Effect"]="錘擊昏迷效果",
        ["Mana Burn"]="法力燃燒",
        ["Mangle"]="割碎",
        ["Mark of the Wild"]="野性印記",
        ["Maul"]="槌擊",
        ["Mind Blast"]="心靈震爆",
        ["Mind Control"]="精神控制",
        ["Mind Flay"]="精神鞭笞",
        ["Mind Soothe"]="安撫心靈",
        ["Mind-numbing Poison"]="麻痹毒藥",
        ["Mind-numbing Poison II"]="麻痹毒藥 II",
        ["Mind-numbing Poison III"]="麻痹毒藥 III",
        ["Mining"]="採礦",
        ["Mocking Blow"]="懲戒痛擊",
        ["Mongoose Bite"]="貓鼬撕咬",
        ["Moonfire"]="月火術",
        ["Mortal Strike"]="致死打擊",
        ["Multi-Shot"]="多重射擊",
        ["Opening"]="打開",
        ["Piercing Howl"]="刺耳怒吼",
        ["Polymorph"]="變形術",
        ["Polymorph: Pig"]="變豬術",
        ["Polymorph: Turtle"]="變龜術",
        ["Portal: Darnassus"]="傳送門：達納蘇斯",
        ["Portal: Ironforge"]="傳送門：鐵爐堡",
        ["Portal: Orgrimmar"]="傳送門：奧格瑪",
        ["Portal: Stormwind"]="傳送門：暴風城",
        ["Portal: Thunder Bluff"]="傳送門：雷霆崖",
        ["Portal: Undercity"]="傳送門：幽暗城",
        ["Pounce"]="突襲",
        ["Pounce Bleed"]="血襲",
        ["Power Word: Shield"]="真言術：盾",
        ["Prayer of Healing"]="治療禱言",
        ["Premeditation"]="預謀",
        ["Psychic Scream"]="心靈尖嘯",
        ["Pummel"]="拳擊",
        ["Pyroblast"]="炎爆術",
        ["Pyroclasm"]="火焰衝撞",
        ["Rain of Fire"]="火焰之雨",
        ["Rake"]="掃擊",
        ["Raptor Strike"]="猛禽一擊",
        ["Rebirth"]="複生",
        ["Reckless Charge"]="無畏衝鋒",
        ["Redemption"]="救贖",
        ["Regrowth"]="癒合",
        ["Rejuvenation"]="回春術",
        ["Remove Insignia"]="解除徽記",
        ["Rend"]="撕裂",
        ["Renew"]="恢復",
        ["Repentance"]="懺悔",
        ["Resurrection"]="復活術",
        ["Revenge Stun"]="復仇昏迷",
        ["Revive Pet"]="復活寵物",
        ["Rip"]="撕扯",
        ["Riposte"]="還擊",
        ["Ritual of Doom"]="末日儀式",
        ["Ritual of Doom Effect"]="末日儀式效果",
        ["Ritual of Summoning"]="召喚儀式",
        ["Rupture"]="割裂",
        ["Sacrifice"]="犧牲",
        ["Sap"]="悶棍",
        ["Scare Beast"]="恐嚇野獸",
        ["Scatter Shot"]="驅散射擊",
        ["Scorch"]="灼燒",
        ["Scorpid Poison"]="蠍毒",
        ["Scorpid Sting"]="毒蠍釘刺",
        ["Screech"]="尖嘯",
        ["Searing Pain"]="灼熱之痛",
        ["Seduction"]="誘惑",
        ["Serpent Sting"]="毒蛇釘刺",
        ["Shackle Undead"]="束縛不死生物",
        ["Shadow Bolt"]="暗影箭",
        ["Shadow Resistance"]="暗影抗性",
        ["Shadow Vulnerability"]="暗影易傷",
        ["Shadow Word: Pain"]="暗言術：痛",
        ["Shadowburn"]="暗影灼燒",
        ["Shield Bash"]="盾擊",
        ["Shield Bash - Silenced"]="盾擊 - 沉默",
        ["Shield Block"]="盾牌格擋",
        ["Shield Slam"]="盾牌猛擊",
        ["Shoot Bow"]="弓射擊",
        ["Shoot Crossbow"]="弩射擊",
        ["Shoot Gun"]="槍械射擊",
        ["Shred"]="撕碎",
        ["Silence"]="沉默",
        ["Sinister Strike"]="邪惡攻擊",
        ["Siphon Life"]="生命虹吸",
        ["Skinning"]="剝皮",
        ["Slam"]="猛擊",
        ["Sleep"]="催眠術",
        ["Slice and Dice"]="切割",
        ["Smite"]="懲擊",
        ["Soothe Animal"]="安撫動物",
        ["Soul Fire"]="靈魂之火",
        ["Soul Siphon"]="靈魂虹吸",
        ["Soulstone Resurrection"]="靈魂石復活",
        ["Spell Lock"]="法術封鎖",
        ["Starfire"]="星火術",
        ["Starfire Stun"]="星火昏迷",
        ["Starshards"]="星辰碎片",
        ["Stormstrike"]="風暴打擊",
        ["Stuck"]="卡死",
        ["Summon Dreadsteed"]="召喚恐懼戰馬",
        ["Summon Felhunter"]="召喚地獄獵犬",
        ["Summon Felsteed"]="召喚地獄戰馬",
        ["Summon Imp"]="召喚小鬼",
        ["Summon Succubus"]="召喚魅魔",
        ["Summon Voidwalker"]="召喚虛空行者",
        ["Sunder Armor"]="破甲攻擊",
        ["Swiftmend"]="迅癒",
        ["Swipe"]="揮擊",
        ["Tame Beast"]="馴服野獸",
        ["Taunt"]="嘲諷",
        ["Teleport: Darnassus"]="傳送：達納蘇斯",
        ["Teleport: Ironforge"]="傳送：鐵爐堡",
        ["Teleport: Moonglade"]="傳送：月光林地",
        ["Teleport: Orgrimmar"]="傳送：奧格瑪",
        ["Teleport: Stormwind"]="傳送：暴風城",
        ["Teleport: Thunder Bluff"]="傳送：雷霆崖",
        ["Teleport: Undercity"]="傳送：幽暗城",
        ["Thorns"]="荊棘術",
        ["Thunder Clap"]="雷霆一擊",
        ["Touch of Weakness"]="虛弱之觸",
        ["Turn Undead"]="超渡不死生物",
        ["Vampiric Embrace"]="吸血鬼的擁抱",
        ["Vindication"]="辯護",
        ["Viper Sting"]="蝮蛇釘刺",
        ["Volley"]="亂射",
        ["War Stomp"]="戰爭踐踏",
        ["Whirlwind"]="旋風斬",
        ["Wing Clip"]="摔絆",
        ["Wound Poison"]="致傷毒藥",
        ["Wound Poison IV"]="致傷毒藥 IV",
        ["Wrath"]="憤怒",
        ["Wyvern Sting"]="翼龍釘刺",
    }
    local L=DFUI_Libs
    local function alias(data,en,tw)
        if data and data[en] and not data[tw] then data[tw]=data[en] end
    end
    for en,tw in pairs(names) do
        alias(L.spells,en,tw)
        alias(L.interrupts,en,tw)
        alias(L.combatIcons,en,tw)
        alias(L.judgements,en,tw)
        alias(DFUI_DebuffData,en,tw)
        if t.dyndebuffs[en] then t.dyndebuffs[en]=tw end
    end
end
end
loadLocale()

-- Exact names only. See docs/nameplates-phase-4.md for the source snapshot.
-- Heal, Flash Heal, Greater Heal, Fear, Polymorph, Blind, Hammer, Sap, Corruption, Moonfire.
local priorityNames={
    enUS={"Heal","Flash Heal","Greater Heal","Fear","Polymorph","Blind","Hammer of Justice","Sap","Corruption","Moonfire"},
    zhCN={"治疗术","快速治疗","强效治疗术","恐惧术","变形术","致盲","制裁之锤","闷棍","腐蚀术","月火术"},
    zhTW={"治療術","快速治療","強效治療術","恐懼術","變形術","致盲","制裁之錘","悶棍","腐蝕術","月火術"},
    deDE={"Heilen","Blitzheilung","Große Heilung","Furcht","Verwandlung","Blenden","Hammer der Gerechtigkeit","Kopfnuss","Verderbnis","Mondfeuer"},
    esES={"Curar","Destello curativo","Curación superior","Miedo","Polimorfia","Ceguera","Martillo de justicia","Zapar","Corrupción","Fuego lunar"},
    frFR={"Soins","Soins rapides","Soins supérieurs","Peur","Métamorphose","Cécité","Marteau de la justice","Assommer","Corruption","Eclat lunaire"},
    koKR={"치유","순간 치유","상급 치유","공포","변이","실명","심판의 망치","기절시키기","부패","달빛 섬광"},
    ruRU={"Исцеление","Быстрое исцеление","Великое исцеление","Страх","Превращение","Ослепление","Молот правосудия","Ошеломление","Порча","Лунный огонь"},
}
t.importantSpells={[2054]=true,[2055]=true,[6063]=true,[6064]=true,[2061]=true,[2060]=true,[5782]=true}
t.controlEffects={["Kidney Shot"]=true,[2094]=true}
t.keyEffects={["Rupture"]=true,["Shadow Word: Pain"]=true,[172]=true}
for _,names in ipairs({priorityNames.enUS,priorityNames[lang]}) do
    for i=1,5 do t.importantSpells[names[i]]=true end
    for i=4,8 do t.controlEffects[names[i]]=true end
    for i=9,10 do t.keyEffects[names[i]]=true end
end
t.controlEffects[t.dyndebuffs["Kidney Shot"]]=true
t.keyEffects[t.dyndebuffs["Rupture"]]=true
t.keyEffects[t.dyndebuffs["Shadow Word: Pain"]]=true
