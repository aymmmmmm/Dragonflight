-- Forever 1.60.1.71346 CooldownSetSpell order and flags, mapped to the local Octo spellbook.
local A=DFUI.SkillAlerts
local _,class=UnitClass("player")
local col=({zhCN=1,zhTW=2,enUS=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8})[GetLocale()] or 3
local rows,links={},{}
-- Track the aura effect, not the first target of the attack. previousKind
-- identifies old entries by their localized spell name. sync opts a default
-- aura into the same spellbook updates as cooldowns. Column 10 reuses a voice.
A.auraInfo={}
A.defaultTeamHidden,A.hiddenBuffs,A.extra={},{},{}
if class=="WARRIOR" then
    rows[71]={"防御姿态","防禦姿態","Defensive Stance","Verteidigungshaltung","Posture défensive","Actitud Defensiva","Оборонительная стойка","방어 태세","Interface\\Icons\\Ability_Warrior_DefensiveStance"}
    rows[72]={"盾击","盾擊","Shield Bash","Schildhieb","Coup de bouclier","Azote de Escudo","Удар щитом","방패 가격","Interface\\Icons\\Ability_Warrior_ShieldBash"}
    rows[78]={"英勇打击","英勇打擊","Heroic Strike","Heldenhafter Stoß","Frappe héroïque","Golpe Heroico","Удар героя","영웅의 일격","Interface\\Icons\\Ability_Rogue_Ambush"}
    rows[100]={"冲锋","衝鋒","Charge","Sturmangriff","Charge","Cargar","Рывок","돌진","Interface\\Icons\\Ability_Warrior_Charge"}
    rows[355]={"嘲讽","嘲諷","Taunt","Spott","Provocation","Provocar","Провокация","도발","Interface\\Icons\\Spell_Nature_Reincarnation"}
    rows[676]={"缴械","繳械","Disarm","Entwaffnen","Désarmement","Desarmar","Разоружение","무장 해제","Interface\\Icons\\Ability_Warrior_Disarm"}
    rows[694]={"惩戒痛击","懲戒痛擊","Mocking Blow","Spöttischer Schlag","Coup railleur","Falsa Arremetida","Дразнящий удар","도발의 일격","Interface\\Icons\\Ability_Warrior_PunishingBlow"}
    rows[772]={"撕裂","撕裂","Rend","Verwunden","Pourfendre","Desgarrar","Кровопускание","분쇄","Interface\\Icons\\Ability_Gouge"}
    rows[871]={"盾墙","盾牆","Shield Wall","Schildwall","Mur protecteur","Muro de Escudo","Глухая оборона","방패의 벽","Interface\\Icons\\Ability_Warrior_ShieldWall"}
    rows[1160]={"挫志怒吼","挫志怒吼","Demoralizing Shout","Demoralisierungsruf","Cri démoralisant","Grito Desmoralizador","Деморализующий крик","사기의 외침","Interface\\Icons\\Ability_Warrior_WarCry"}
    rows[1161]={"挑战怒吼","挑戰怒吼","Challenging Shout","Herausforderungsruf","Cri de défi","Grito Desafiante","Вызывающий крик","도전의 외침","Interface\\Icons\\Ability_BullRush"}
    rows[1464]={"猛击","猛擊","Slam","Zerschmettern","Heurtoir","Embate","Мощный удар","격돌","Interface\\Icons\\Ability_Warrior_DecisiveStrike_New"}
    rows[1680]={"旋风斩","旋風斬","Whirlwind","Wirbelwind","Tourbillon","Torbellino","Вихрь","소용돌이","Interface\\Icons\\Ability_Whirlwind"}
    rows[1715]={"断筋","斷筋","Hamstring","Kniesehne","Brise-genou","Seccionar","Подрезать сухожилия","무력화","Interface\\Icons\\Ability_ShockWave"}
    rows[1719]={"鲁莽","魯莽","Recklessness","Tollkühnheit","Témérité","Temeridad","Безрассудство","무모한 희생","Interface\\Icons\\Ability_CriticalStrike"}
    rows[2457]={"战斗姿态","戰鬥姿態","Battle Stance","Kampfhaltung","Posture de combat","Actitud de Batalla","Боевая стойка","전투 태세","Interface\\Icons\\Ability_Warrior_OffensiveStance"}
    rows[2458]={"狂暴姿态","狂暴姿態","Berserker Stance","Berserkerhaltung","Posture berserker","Actitud Rabiosa","Стойка берсерка","광폭 태세","Interface\\Icons\\Ability_Racial_Avatar"}
    rows[2565]={"盾牌格挡","盾牌格擋","Shield Block","Schildblock","Maîtrise du blocage","Bloquear con Escudo","Блок щитом","방패 막기","Interface\\Icons\\Ability_Defend"}
    rows[2687]={"血性狂暴","血性狂暴","Bloodrage","Blutrausch","Rage sanguinaire","Ira Sangrienta","Кровавая ярость","피의 분노","Interface\\Icons\\Ability_Racial_BloodRage"}
    rows[5246]={"破胆怒吼","破膽怒吼","Intimidating Shout","Drohruf","Cri d’intimidation","Grito Intimidador","Устрашающий крик","위협의 외침","Interface\\Icons\\Ability_GolemThunderClap"}
    rows[5308]={"斩杀","斬殺","Execute","Hinrichten","Exécution","Ejecutar","Казнь","마무리 일격","Interface\\Icons\\INV_Sword_48"}
    rows[6343]={"雷霆一击","雷霆一擊","Thunder Clap","Donnerknall","Coup de tonnerre","Atronar","Удар грома","천둥벼락","Interface\\Icons\\Spell_Nature_ThunderClap"}
    rows[6552]={"拳击","拳擊","Pummel","Zuschlagen","Volée de coups","Zurrar","Зуботычина","자루 공격","Interface\\Icons\\INV_Gauntlets_04"}
    rows[6572]={"复仇","復仇","Revenge","Rache","Vengeance","Revancha","Реванш","복수","Interface\\Icons\\Ability_Warrior_Revenge"}
    rows[6673]={"战斗怒吼","戰鬥怒吼","Battle Shout","Schlachtruf","Cri de guerre","Grito de Batalla","Боевой крик","전투의 외침","Interface\\Icons\\Ability_Warrior_BattleShout"}
    rows[7384]={"压制","壓制","Overpower","Überwältigen","Fulgurance","Abrumar","Превосходство","제압","Interface\\Icons\\Ability_MeleeDamage"}
    rows[7386]={"破甲攻击","破甲攻擊","Sunder Armor","Rüstung zerreißen","Fracasser armure","Hender Armadura","Раскол брони","방어구 가르기","Interface\\Icons\\Ability_Warrior_Sunder"}
    rows[8820]={"猛击","猛擊","Slam","Zerschmettern","Heurtoir","Embate","Мощный удар","격돌","Interface\\Icons\\Ability_Warrior_DecisiveStrike_New"}
    rows[11604]={"猛击","猛擊","Slam","Zerschmettern","Heurtoir","Embate","Мощный удар","격돌","Interface\\Icons\\Ability_Warrior_DecisiveStrike_New"}
    rows[11605]={"猛击","猛擊","Slam","Zerschmettern","Heurtoir","Embate","Мощный удар","격돌","Interface\\Icons\\Ability_Warrior_DecisiveStrike_New"}
    rows[12289]={"强化断筋","強化斷筋","[Deprecated] Improved Hamstring","Verbesserte Kniesehne","Brise-genou amélioré","[Deprecated] Improved Hamstring","Улучшенное подрезание сухожилий","무력화 연마","Interface\\Icons\\Ability_ShockWave"}
    rows[12292]={"横扫攻击","橫掃攻擊","Sweeping Strikes","Weitreichende Stöße","Attaques circulaires","Golpes de Barrido","Размашистые удары","휩쓸기 일격","Interface\\Icons\\Ability_Rogue_SliceDice"}
    rows[12294]={"致死打击","致死打擊","Mortal Strike","Tödlicher Stoß","Frappe mortelle","Golpe Mortal","Смертельный удар","죽음의 일격","Interface\\Icons\\Ability_Warrior_SavageBlow"}
    rows[12311]={"禁令","強化盾擊","Gag Order","Auf die Kehle zielen","Coup de bouclier amélioré","Orden de Mordaza","Улучшенный удар щитом","방패 가격 연마","Interface\\Icons\\Ability_Warrior_ShieldBash"}
    rows[12317]={"狂怒","狂怒","Enrage","Wutanfall","Enrager","Enfurecer","Исступление","격노","Interface\\Icons\\Spell_Shadow_UnholyFrenzy"}
    rows[12319]={"乱舞","亂舞","Flurry","Schlaghagel","Rafale","Aluvión","Шквал","질풍","Interface\\Icons\\Ability_GhoulFrenzy"}
    rows[12323]={"刺耳怒吼","刺耳怒吼","Piercing Howl","Durchdringendes Heulen","Hurlement perçant","Aullido Perforador","Пронзительный вой","날카로운 고함","Interface\\Icons\\Spell_Shadow_DeathScream"}
    rows[12328]={"死亡之愿","死亡之願","Death Wish","Todeswunsch","Souhait mortel","Deseo de Muerte","Жажда смерти","죽음의 소원","Interface\\Icons\\Spell_Shadow_DeathPact"}
    rows[12809]={"震荡猛击","震盪猛擊","Concussion Blow","Erschütternder Schlag","Bourrasque","Arremetida de Conmoción","Оглушающий удар","충격의 일격","Interface\\Icons\\Ability_ThunderBolt"}
    rows[12834]={"重伤","重傷","Deep Wounds","Tiefe Wunden","Blessures profondes","Heridas Profundas","Глубокие раны","치명상","Interface\\Icons\\Ability_BackStab"}
    rows[12880]={"狂怒","狂怒","Enrage","Wutanfall","Enrager","Enfurecer","Исступление","격노","Interface\\Icons\\Spell_Shadow_UnholyFrenzy"}
    rows[12966]={"乱舞","亂舞","Flurry","Schlaghagel","Rafale","Aluvión","Шквал","질풍","Interface\\Icons\\Ability_GhoulFrenzy"}
    rows[12975]={"破釜沉舟","破釜沉舟","Last Stand","Letztes Gefecht","Dernier rempart","Última Carga","Ни шагу назад","최후의 저항","Interface\\Icons\\Spell_Holy_AshesToAshes"}
    rows[16487]={"血之狂热","血之狂熱","Blood Craze","Blutwahnsinn","Folie sanguinaire","Manía Sangrienta","Мания крови","피의 광기","Interface\\Icons\\Spell_Shadow_SummonImp"}
    rows[16488]={"血之狂热","血之狂熱","Blood Craze","Blutwahnsinn","Folie sanguinaire","Manía Sangrienta","Мания крови","피의 광기","Interface\\Icons\\Spell_Shadow_SummonImp"}
    rows[18499]={"狂暴之怒","狂暴之怒","Berserker Rage","Berserkerwut","Rage berserker","Ira Rabiosa","Ярость берсерка","광전사의 격노","Interface\\Icons\\Spell_Nature_AncestralGuardian"}
    rows[20230]={"反击风暴","反擊風暴","Retaliation","Gegenschlag","Représailles","Represalias","Возмездие","보복","Interface\\Icons\\Ability_Warrior_Challange"}
    rows[20252]={"拦截","攔截","Intercept","Abfangen","Interception","Interceptar","Перехват","봉쇄","Interface\\Icons\\Ability_Rogue_Sprint"}
    rows[20511]={"破胆怒吼","破膽怒吼","Intimidating Shout","Drohruf","Cri d’intimidation","Grito Intimidador","Устрашающий крик","위협의 외침","Interface\\Icons\\Ability_GolemThunderClap"}
    rows[20569]={"顺劈斩","順劈斬","Cleave","Spalten","Enchaînement","Rajar","Рассекающий удар","회전베기","Interface\\Icons\\Ability_Warrior_Cleave"}
    rows[23694]={"强化断筋","強化斷筋","Improved Hamstring","Verbesserte Kniesehne","Brise-genou amélioré","Seccionar Mejorado","Улучшенное подрезание сухожилий","무력화 연마","Interface\\Icons\\Ability_ShockWave"}
    rows[23881]={"嗜血","嗜血","Bloodthirst","Blutdurst","Sanguinaire","Sed de Sangre","Кровожадность","피의 갈증","Interface\\Icons\\Spell_Nature_BloodLust"}
    rows[23922]={"盾牌猛击","盾牌猛擊","Shield Slam","Schildschlag","Heurt de bouclier","Embate con Escudo","Мощный удар щитом","방패 밀쳐내기","Interface\\Icons\\INV_Shield_05"}
    rows[29131]={"血性狂暴","血性狂暴","Bloodrage","Blutrausch","Rage sanguinaire","Ira Sangrienta","Кровавая ярость","피의 분노","Interface\\Icons\\Ability_Racial_BloodRage"}
    rows[45595]={"援护","","Intervene","Eingreifen","","Intervenir","Intervene","","Interface\\Icons\\Ability_Warrior_Intervene"}
    rows[45599]={"猛击","","Slam","Entschlossener Schlag","","Embate","Slam","","Interface\\Icons\\Ability_Warrior_DecisiveStrike"}
    rows[45961]={"猛击","","Slam","[Veraltet] Zerschmettern","","Embate","Slam","","Interface\\Icons\\Ability_Warrior_DecisiveStrike_New"}
    rows[54023]={"特效打击","","Master Strike","Meisterschlag","","Golpe Maestro","Master Strike","","Interface\\Icons\\master_strike_1"}
    rows[7922]={"冲锋击昏","衝鋒擊昏","Charge Stun","Sturmangriffsbetäubung","Charge étourdissante","Carga Aturdidora","Атака-оглушение","돌진 기절","Interface\\Icons\\Spell_Frost_Stun",100}
    rows[12721]={"重伤","重傷","Deep Wound","Tiefe Wunde","Blessures profondes","Herida Profunda","Глубокая рана","치명상","Interface\\Icons\\Ability_BackStab",12834}
    rows[18498]={"盾击 - 沉默","盾擊 - 沉默","Shield Bash - Silenced","Schildhieb - zum Schweigen gebracht","Coup de bouclier - silencieux","Azote de Escudo - Silenciado","Удар щитом - немота","방패 가격 - 침묵","Interface\\Icons\\Ability_Warrior_ShieldBash",12311}
    rows[20253]={"拦截昏迷","攔截昏迷","Intercept Stun","Betäubung abfangen","Interception étourdissante","Aturdimiento de Interceptar","Перехват оглушение.","봉쇄 기절","Interface\\Icons\\Spell_Frost_Stun",20252}
    rows[51670]={"嗜血效果","","Thirst for Blood","Blutdurst","","Sed de Sangre","Thirst for Blood","","Interface\\Icons\\Spell_Nature_BloodLust",23881}
    A.auraInfo[12834]={12721,true,previousKind="buff"}
    A.auraInfo[1161]={1161,true,previousKind="buff"}
    A.auraInfo[12323]={12323,true,previousKind="buff"}
    A.auraInfo[12311]={18498,true,previousKind="buff"}
    A.auraInfo[6343]={6343,true,previousKind="buff"}
    A.auraInfo[1160]={1160,true,previousKind="buff"}
    A.auraInfo[12289]={23694,true}
    A.auraInfo[5246]={20511,true}
    A.auraInfo[16487]={16488,false}
    A.auraInfo[12317]={12880,false}
    A.auraInfo[12319]={12966,false}
    A.auraInfo[355]={355,true}
    A.auraInfo[2687]={29131,false}
    A.auraInfo[676]={676,true}
    A.auraInfo[12809]={12809,true}
    A.auraInfo[100]={7922,true,previousKind="target"}
    A.auraInfo[772]={772,true}
    A.auraInfo[1715]={1715,true}
    A.auraInfo[694]={694,true}
    A.auraInfo[12294]={12294,true}
    A.auraInfo[20252]={20253,true,previousKind="target"}
    A.auraInfo[23881]={51670,false,previousKind="target",linked={51670}}
    A.auraInfo[7386]={7386,true}
    A.catalog={{772,78,5308,7384,6343,12294,23881,23922,1680,1464,12328},{100,20252,72,12809,676,5246,355,18499,2687,12975,20230,871,1719},{12317,12319},{6673}}
    A.extra={20569,6572,7386,12292,6552,2565,694,1161,45595,54023}
    A.hiddenBuffs={12834,12292,12289,18499,1161,5246,12323,16487,12328,355,2565,2687,676,12975,12809,12311,20230,1719,871,100,772,1715,6343,694,12294,1160,20252,23881,7386,6673,2457,71,2458}
    A.defaultTeamHidden={}
end
if class=="PALADIN" then
    rows[67]={"辩护","辯護","Vindication","Rechtschaffene Schwächung","Justification","Vindicación","Оправдание","비호","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[465]={"虔诚光环","虔誠光環","Devotion Aura","Aura der Hingabe","Aura de dévotion","Aura de Devoción","Аура благочестия","기원의 오라","Interface\\Icons\\Spell_Holy_DevotionAura"}
    rows[498]={"圣佑术","聖佑術","Divine Protection","Göttlicher Schutz","Protection divine","Protección Divina","Божественная защита","신의 가호","Interface\\Icons\\Spell_Holy_Restoration"}
    rows[633]={"圣疗术","聖療術","Lay on Hands","Handauflegung","Imposition des mains","Imposición de Manos","Возложение рук","신의 축복","Interface\\Icons\\Spell_Holy_LayOnHands"}
    rows[642]={"圣盾术","聖盾術","Divine Shield","Gottesschild","Bouclier divin","Escudo Divino","Божественный щит","천상의 보호막","Interface\\Icons\\Spell_Holy_DivineIntervention"}
    rows[679]={"神圣打击","神聖打擊","Holy Strike","Heiliger Stoß","Frappe sacrée","Golpe Sagrado","zzOLDHoly Strike","신성한 일격","Interface\\Icons\\INV_Sword_01"}
    rows[853]={"制裁之锤","制裁之錘","Hammer of Justice","Hammer der Gerechtigkeit","Marteau de la justice","Martillo de Justicia","Молот правосудия","심판의 망치","Interface\\Icons\\Spell_Holy_SealOfMight"}
    rows[879]={"驱邪术","驅邪術","Exorcism","Exorzismus","Exorcisme","Exorcismo","Экзорцизм","퇴마술","Interface\\Icons\\Spell_Holy_Excorcism_02"}
    rows[1022]={"保护之手","保護祝福","Hand of Protection","Hand des Schutzes","Bénédiction de protection","Mano de Protección","Благословение защиты","보호의 축복","Interface\\Icons\\Spell_Holy_SealOfProtection"}
    rows[1044]={"自由之手","自由祝福","Hand of Freedom","Hand der Freiheit","Bénédiction de liberté","Mano de la Libertad","Благословение свободы","자유의 축복","Interface\\Icons\\Spell_Holy_SealOfValor"}
    rows[2537]={"十字军打击","十字軍打擊","Crusader Strike","Kreuzfahrerstoß","Inquisition","Golpe de Cruzado","Удар воина Света","성전사의 일격","Interface\\Icons\\Spell_Holy_CrusaderStrike"}
    rows[2812]={"神圣愤怒","神聖憤怒","Holy Wrath","Heiliger Zorn","Colère divine","Cólera Sagrada","Гнев небес","신의 격노","Interface\\Icons\\Spell_Holy_Excorcism"}
    rows[2878]={"超度亡灵","超渡不死生物","Turn Undead","Untote vertreiben","Renvoi des morts-vivants","Ahuyentar No-muertos","Изгнание нежити","언데드 퇴치","Interface\\Icons\\Spell_Holy_TurnUndead"}
    rows[5627]={"超度亡灵","超渡不死生物","Turn Undead","Untote vertreiben","Renvoi des morts-vivants","Ahuyentar No-muertos","Изгнание нежити","언데드 퇴치","Interface\\Icons\\Spell_Holy_TurnUndead"}
    rows[6940]={"牺牲之手","犧牲祝福","Hand of Sacrifice","Hand der Opferung","Bénédiction de sacrifice","Mano de Sacrificio","Благословение жертвенности","희생의 축복","Interface\\Icons\\Spell_Holy_SealOfSacrifice"}
    rows[7294]={"惩罚光环","懲戒光環","Retribution Aura","Aura der Vergeltung","Aura de vindicte","Aura de Reprensión","Аура воздаяния","응보의 오라","Interface\\Icons\\Spell_Holy_AuraOfLight"}
    rows[9452]={"辩护","辯護","Vindication","Rechtschaffene Schwächung","Justification","Vindicación","Оправдание","비호","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[19740]={"力量祝福","力量祝福","Blessing of Might","Segen der Macht","Bénédiction de puissance","Bendición de Poderío","Благословение могущества","힘의 축복","Interface\\Icons\\Spell_Holy_FistOfJustice"}
    rows[19742]={"智慧祝福","智慧祝福","Blessing of Wisdom","Segen der Weisheit","Bénédiction de sagesse","Bendición de Sabiduría","Благословение мудрости","지혜의 축복","Interface\\Icons\\Spell_Holy_SealOfWisdom"}
    rows[19746]={"专注光环","專注光環","Concentration Aura","Aura der Konzentration","Aura de concentration","Aura de Concentración","Аура сосредоточенности","집중의 오라","Interface\\Icons\\Spell_Holy_MindSooth"}
    rows[19752]={"神圣干涉","神聖干涉","Divine Intervention","Göttliches Eingreifen","Intervention divine","Intervención Divina","Божественное вмешательство","성스러운 중재","Interface\\Icons\\Spell_Nature_TimeStop"}
    rows[19876]={"暗影抗性光环","暗影抗性光環","Shadow Resistance Aura","Aura des Schattenwiderstands","Aura de résistance à l'Ombre","Aura de Resistencia a las Sombras","Аура сопротивления темной магии","암흑 저항의 오라","Interface\\Icons\\Spell_Shadow_SealOfKings"}
    rows[19888]={"冰霜抗性光环","冰霜抗性光環","Frost Resistance Aura","Aura des Frostwiderstands","Aura de résistance au Givre","Aura de Resistencia a la Escarcha","Аура сопротивления магии льда","냉기 저항의 오라","Interface\\Icons\\Spell_Frost_WizardMark"}
    rows[19891]={"火焰抗性光环","火焰抗性光環","Fire Resistance Aura","Aura des Feuerwiderstands","Aura de résistance au Feu","Aura de Resistencia al Fuego","Аура сопротивления огню","화염 저항의 오라","Interface\\Icons\\Spell_Fire_SealOfFire"}
    rows[20049]={"复仇","復仇","Vengeance","Rache","Vengeance","Venganza","Отмщение","복수","Interface\\Icons\\Ability_Racial_Avatar"}
    rows[20050]={"复仇","復仇","Vengeance","Rache","Vengeance","Venganza","Отмщение","복수","Interface\\Icons\\Ability_Racial_Avatar"}
    rows[20066]={"忏悔","懺悔","Repentance","Buße","Repentir","Arrepentimiento","Покаяние","참회","Interface\\Icons\\Spell_Holy_PrayerOfHealing"}
    rows[20127]={"盾牌壁垒","盾牌壁壘","Redoubt","Verschanzen","Redoute","Baluarte","Оплот","보루","Interface\\Icons\\Ability_Defend"}
    rows[20128]={"盾牌壁垒","盾牌壁壘","Redoubt","Verschanzen","Redoute","Baluarte","Оплот","보루","Interface\\Icons\\Ability_Defend"}
    rows[20154]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20162]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[20164]={"公正圣印","公正聖印","Seal of Justice","Siegel der Gerechtigkeit","Sceau de justice","Sello de Justicia","Печать справедливости","심판의 문장","Interface\\Icons\\Spell_Holy_SealOfWrath"}
    rows[20165]={"光明圣印","光明聖印","Seal of Light","Siegel des Lichts","Sceau de lumière","Sello de Luz","Печать Света","빛의 문장","Interface\\Icons\\Spell_Holy_HealingAura"}
    rows[20166]={"智慧圣印","智慧聖印","Seal of Wisdom","Siegel der Weisheit","Sceau de sagesse","Sello de Sabiduría","Печать мудрости","지혜의 문장","Interface\\Icons\\Spell_Holy_RighteousnessAura"}
    rows[20177]={"清算","清算","zzOLD Reckoning","Abrechnung","Rétribution","zzOLD Reckoning","Расплата","징벌","Interface\\Icons\\Spell_Holy_BlessingOfStrength"}
    rows[20184]={"正义审判","正義審判","Judgement of Justice","Richturteil der Gerechtigkeit","Jugement de justice","Sentencia de Justicia","Правосудие справедливости","정의의 심판","Interface\\Icons\\Spell_Holy_SealOfWrath"}
    rows[20185]={"光明审判","聖光審判","Judgement of Light","Richturteil des Lichts","Jugement de lumière","Sentencia de Luz","Правосудие света","빛의 심판","Interface\\Icons\\Spell_Holy_HealingAura"}
    rows[20186]={"智慧审判","智慧審判","Judgement of Wisdom","Richturteil der Weisheit","Jugement de sagesse","Sentencia de Sabiduría","Правосудие мудрости","지혜의 심판","Interface\\Icons\\Spell_Holy_RighteousnessAura"}
    rows[20216]={"神恩术","神恩術","[Deprecated] Divine Favor","Göttliche Gunst","Faveur divine","[Deprecated] Divine Favor","Божественное одобрение","신의 은총","Interface\\Icons\\Spell_Holy_Heal"}
    rows[20217]={"王者祝福","王者祝福","Blessing of Kings","Segen der Könige","Bénédiction des rois","Bendición de Reyes","Благословение королей","왕의 축복","Interface\\Icons\\Spell_Magic_MageArmor"}
    rows[20271]={"审判","審判","Judgement","Richturteil","Jugement","Sentencia","Правосудие","심판","Interface\\Icons\\Spell_Holy_RighteousFury"}
    rows[20287]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20288]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20289]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20290]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20291]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20292]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20293]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[20305]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[20306]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[20307]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[20308]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[20347]={"光明圣印","光明聖印","Seal of Light","Siegel des Lichts","Sceau de lumière","Sello de Luz","Печать Света","빛의 문장","Interface\\Icons\\Spell_Holy_HealingAura"}
    rows[20348]={"光明圣印","光明聖印","Seal of Light","Siegel des Lichts","Sceau de lumière","Sello de Luz","Печать Света","빛의 문장","Interface\\Icons\\Spell_Holy_HealingAura"}
    rows[20349]={"光明圣印","光明聖印","Seal of Light","Siegel des Lichts","Sceau de lumière","Sello de Luz","Печать Света","빛의 문장","Interface\\Icons\\Spell_Holy_HealingAura"}
    rows[20356]={"智慧圣印","智慧聖印","Seal of Wisdom","Siegel der Weisheit","Sceau de sagesse","Sello de Sabiduría","Печать мудрости","지혜의 문장","Interface\\Icons\\Spell_Holy_RighteousnessAura"}
    rows[20357]={"智慧圣印","智慧聖印","Seal of Wisdom","Siegel der Weisheit","Sceau de sagesse","Sello de Sabiduría","Печать мудрости","지혜의 문장","Interface\\Icons\\Spell_Holy_RighteousnessAura"}
    rows[20375]={"命令圣印","命令聖印","Seal of Command","Siegel des Befehls","Sceau d'autorité","Sello de Orden","Печать повиновения","지휘의 문장","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[20473]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[20915]={"命令圣印","命令聖印","Seal of Command","Siegel des Befehls","Sceau d'autorité","Sello de Orden","Печать повиновения","지휘의 문장","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[20918]={"命令圣印","命令聖印","Seal of Command","Siegel des Befehls","Sceau d'autorité","Sello de Orden","Печать повиновения","지휘의 문장","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[20919]={"命令圣印","命令聖印","Seal of Command","Siegel des Befehls","Sceau d'autorité","Sello de Orden","Печать повиновения","지휘의 문장","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[20920]={"命令圣印","命令聖印","Seal of Command","Siegel des Befehls","Sceau d'autorité","Sello de Orden","Печать повиновения","지휘의 문장","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[20925]={"神圣之盾","神聖之盾","Holy Shield","Heiliger Schild","Bouclier sacré","Escudo Sagrado","Щит небес","신성한 방패","Interface\\Icons\\Spell_Holy_BlessingOfProtection"}
    rows[20929]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[20930]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[21082]={"十字军圣印","十字軍聖印","Seal of the Crusader","Siegel des Kreuzfahrers","Sceau du Croisé","Sello del Cruzado","Печать воина Света","성전사의 문장","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[21084]={"正义圣印","正義聖印","Seal of Righteousness","Siegel der Rechtschaffenheit","Sceau de piété","Sello de Rectitud","Печать праведности","정의의 문장","Interface\\Icons\\Ability_ThunderBolt"}
    rows[21183]={"十字军审判","十字軍審判","Judgement of the Crusader","Richturteil des Kreuzfahrers","Jugement du Croisé","Sentencia del Cruzado","Правосудие воина света","성전사의 심판","Interface\\Icons\\Spell_Holy_HolySmite"}
    rows[24275]={"愤怒之锤","憤怒之錘","Hammer of Wrath","Hammer des Zorns","Marteau de courroux","Martillo de Cólera","Молот гнева","천벌의 망치","Interface\\Icons\\Ability_ThunderClap"}
    rows[25780]={"正义之怒","正義之怒","Righteous Fury","Zorn der Gerechtigkeit","Fureur vertueuse","Furia Recta","Праведное неистовство","정의의 격노","Interface\\Icons\\Spell_Holy_SealOfFury"}
    rows[25782]={"强效力量祝福","強效力量祝福","Greater Blessing of Might","Großer Segen der Macht","Bénédiction de puissance supérieure","Bendición de Poderío Superior","Великое благословение могущества","상급 힘의 축복","Interface\\Icons\\Spell_Holy_GreaterBlessingofKings"}
    rows[25894]={"强效智慧祝福","強效智慧祝福","Greater Blessing of Wisdom","Großer Segen der Weisheit","Bénédiction de sagesse supérieure","Bendición de Sabiduría Superior","Великое благословение мудрости","상급 지혜의 축복","Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom"}
    rows[25898]={"强效王者祝福","強效王者祝福","Greater Blessing of Kings","Großer Segen der Könige","Bénédiction des rois supérieure","Bendición de Reyes Superior","Великое благословение королей","상급 왕의 축복","Interface\\Icons\\Spell_Magic_GreaterBlessingofKings"}
    rows[25902]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25903]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25911]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25912]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25913]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25914]={"神圣震击","神聖震擊","Holy Shock","Heiliger Schock","Horion sacré","Choque Sagrado","Шок небес","신성 충격","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[25916]={"强效力量祝福","強效力量祝福","Greater Blessing of Might","Großer Segen der Macht","Bénédiction de puissance supérieure","Bendición de Poderío Superior","Великое благословение могущества","상급 힘의 축복","Interface\\Icons\\Spell_Holy_GreaterBlessingofKings"}
    rows[25918]={"强效智慧祝福","強效智慧祝福","Greater Blessing of Wisdom","Großer Segen der Weisheit","Bénédiction de sagesse supérieure","Bendición de Sabiduría Superior","Великое благословение мудрости","상급 지혜의 축복","Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom"}
    rows[26016]={"辩护","","Vindication","Rechtschaffene Schwächung","","Vindicación","Оправдание","","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[26017]={"辩护","","Vindication","Rechtschaffene Schwächung","","Vindicación","Оправдание","","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[26018]={"辩护","","Vindication","Rechtschaffene Schwächung","","Vindicación","Оправдание","","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[26021]={"辩护","","Vindication","Rechtschaffene Schwächung","","Vindicación","Оправдание","","Interface\\Icons\\Spell_Holy_Vindication"}
    rows[26573]={"奉献","奉獻","Consecration","Weihe","Consécration","Consagración","Освящение","신성화","Interface\\Icons\\Spell_Holy_InnerFire"}
    rows[45619]={"定罪","","Conviction","Überzeugung","","Convicción","Conviction","","Interface\\Icons\\Spell_Holy_RetributionAura"}
    rows[45801]={"强效牺牲祝福","","Greater Blessing of Sacrifice","Großer Segen der Opferung","","Bendición de Sacrificio Superior","Greater Blessing of Sacrifice","","Interface\\Icons\\Spell_Holy_SealOfSacrifice"}
    rows[51302]={"清算之手","","Hand of Reckoning","Hand der Abrechnung","","Mano de Expiación","Hand of Reckoning","","Interface\\Icons\\Spell_Holy_Redemption"}
    rows[51346]={"正义壁垒","","Bulwark of the Righteous","Bollwerk der Rechtschaffenen","","Baluarte de Rectitud","Bulwark of the Righteous","","Interface\\Icons\\Ability_Warrior_VictoryRush"}
    rows[51786]={"神圣震击","","Holy Shock","Heiliger Schock","","Choque Sagrado","Holy Shock","","Interface\\Icons\\Spell_Holy_SearingLight"}
    A.auraInfo[67]={67,true}
    A.auraInfo[20049]={20050,false}
    A.auraInfo[20066]={20066,true}
    A.auraInfo[20127]={20128,false}
    A.auraInfo[853]={853,true}
    A.auraInfo[2878]={2878,true}
    A.auraInfo[21183]={21183,true}
    A.auraInfo[20184]={20184,true}
    A.auraInfo[20185]={20185,true}
    A.auraInfo[20186]={20186,true}
    links[19740]={25916}
    links[20217]={25898}
    links[19742]={25894}
    A.catalog={{679,21082,21084,20164,20166,20165,20375,24275,26573,20271,20473,20925,879,2812},{1044,853,20066,6940,20216,1022,498,633},{20049,20127,20177},{465,7294,19746,19876,19888,19891,1044,6940,1022,19740,20217,19742}}
    A.extra={2878,19752,2537,642,45619,45801,51302,51346}
    A.hiddenBuffs={67,20066,25780,20925,20216,853,2878,20289,20162,20918,20347,20356,20164,21183,20184,20185,20186,465,7294,19746,19876,19888,19891,1044,6940,1022,19740,20217,19742,498}
    A.defaultTeamHidden={[465]=true,[7294]=true,[19746]=true,[19876]=true,[19888]=true,[19891]=true,[1044]=true,[6940]=true,[1022]=true,[19740]=true,[20217]=true,[19742]=true}
end
if class=="HUNTER" then
    rows[781]={"逃脱","逃脫","Disengage","Rückzug","Désengagement","Separación","Отрыв","철수","Interface\\Icons\\Ability_Rogue_Feint"}
    rows[1130]={"猎人印记","獵人印記","Hunter's Mark","Mal des Jägers","Marque du chasseur","Marca del Cazador","Метка охотника","사냥꾼의 징표","Interface\\Icons\\Ability_Hunter_SniperShot"}
    rows[1495]={"猫鼬撕咬","貓鼬撕咬","Mongoose Bite","Mungobiss","Morsure de la mangouste","Mordedura de Mangosta","Укус мангуста","살쾡이의 이빨","Interface\\Icons\\Ability_Hunter_SwiftStrike"}
    rows[1499]={"冰冻陷阱","冰凍陷阱","Freezing Trap","Eiskältefalle","Piège givrant","Trampa Congelante","Замораживающая ловушка","빙결 덫","Interface\\Icons\\Spell_Frost_ChainsOfIce"}
    rows[1510]={"乱射","亂射","Volley","Salve","Salve","Salva","Град стрел","연발 사격","Interface\\Icons\\Ability_Marksmanship"}
    rows[1513]={"恐吓野兽","恐嚇野獸","Scare Beast","Wildtier ängstigen","Effrayer une bête","Asustar Bestia","Отпугивание зверя","야수 겁주기","Interface\\Icons\\Ability_Druid_Cower"}
    rows[1543]={"照明弹","照明彈","Flare","Leuchtfeuer","Fusée éclairante","Bengala","Осветительная ракета","섬광","Interface\\Icons\\Spell_Fire_Flare"}
    rows[1978]={"毒蛇钉刺","毒蛇釘刺","Serpent Sting","Schlangenbiss","Morsure de serpent","Picadura de Serpiente","Укус змеи","독사 쐐기","Interface\\Icons\\Ability_Hunter_Quickshot"}
    rows[2643]={"多重射击","多重射擊","Multi-Shot","Mehrfachschuss","Flèches multiples","Multidisparo","Залп","일제 사격","Interface\\Icons\\Ability_UpgradeMoonGlaive"}
    rows[2973]={"猛禽一击","猛禽一擊","Raptor Strike","Raptorstoß","Attaque du raptor","Golpe de Raptor","Удар ящера","랩터의 일격","Interface\\Icons\\Ability_MeleeDamage"}
    rows[2974]={"摔绊","摔絆","Wing Clip","Zurechtstutzen","Coupure d'ailes","Cortar Alas","Подрезать крылья","날개 절단","Interface\\Icons\\Ability_Rogue_Trip"}
    rows[3034]={"蝰蛇钉刺","腹蛇釘刺","Viper Sting","Vipernbiss","Morsure de vipère","Picadura de Víbora","Укус гадюки","살무사 쐐기","Interface\\Icons\\Ability_Hunter_AimedShot"}
    rows[3043]={"毒蝎钉刺","毒蠍釘刺","Scorpid Sting","Skorpidstich","Piqûre de scorpide","Picadura de Escórpido","Укус скорпида","전갈 쐐기","Interface\\Icons\\Ability_Hunter_CriticalShot"}
    rows[3044]={"奥术射击","秘法射擊","Arcane Shot","Arkaner Schuss","Tir des arcanes","Disparo Arcano","Чародейский выстрел","신비한 사격","Interface\\Icons\\Ability_ImpalingBolt"}
    rows[3045]={"急速射击","急速射擊","Rapid Fire","Schnellfeuer","Tir rapide","Fuego Rápido","Быстрая стрельба","속사","Interface\\Icons\\Ability_Hunter_RunningShot"}
    rows[5116]={"震荡射击","震盪射擊","Concussive Shot","Erschütternder Schuss","Trait de choc","Disparo de Conmoción","Контузящий выстрел","충격포","Interface\\Icons\\Spell_Frost_Stun"}
    rows[5118]={"猎豹守护","獵豹守護","Aspect of the Cheetah","Aspekt des Geparden","Aspect du guépard","Aspecto del Guepardo","Дух гепарда","치타의 상","Interface\\Icons\\Ability_Mount_JungleTiger"}
    rows[5384]={"假死","假死","Feign Death","Totstellen","Feindre la mort","Fingir Muerte","Притвориться мертвым","죽은척하기","Interface\\Icons\\Ability_Rogue_FeignDeath"}
    rows[6150]={"快速射击","快速射擊","Quick Shots","Schnelle Schüsse","Tirs accélérés","Disparos Presurosos","Скорострельность","신속 사격","Interface\\Icons\\Ability_Warrior_InnerRage"}
    rows[13159]={"豹群守护","豹群守護","Aspect of the Pack","Aspekt des Rudels","Aspect de la meute","Aspecto de la Manada","Дух стаи","치타 무리의 상","Interface\\Icons\\Ability_Mount_WhiteTiger"}
    rows[13161]={"野兽守护","野獸守護","Aspect of the Beast","Aspekt des Wildtiers","Aspect de la bête","Aspecto de la Bestia","Дух зверя","야수의 상","Interface\\Icons\\Ability_Mount_PinkTiger"}
    rows[13163]={"灵猴守护","靈猴守護","Aspect of the Monkey","Aspekt des Affen","Aspect du singe","Aspecto del Mono","Дух обезьяны","원숭이의 상","Interface\\Icons\\Ability_Hunter_AspectOfTheMonkey"}
    rows[13165]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[13795]={"献祭陷阱","獻祭陷阱","Immolation Trap","Feuerbrandfalle","Piège d'Immolation","Trampa de Inmolación","Обжигающая ловушка","제물의 덫","Interface\\Icons\\Spell_Fire_FlameShock"}
    rows[13797]={"献祭陷阱效果","獻祭陷阱","Immolation Trap Effect","Feuerbrandfalle","Piège d’immolation","Efecto de Trampa de Inmolación","Эффект обжигающей ловушки","제물의 덫","Interface\\Icons\\Spell_Fire_FlameShock"}
    rows[13809]={"冰霜陷阱","冰霜陷阱","Frost Trap","Frostfalle","Piège de givre","Trampa de Escarcha","Ледяная ловушка","냉기의 덫","Interface\\Icons\\Spell_Frost_FreezingBreath"}
    rows[13813]={"爆炸陷阱","爆炸陷阱","Explosive Trap","Sprengfalle","Piège explosif","Trampa Explosiva","Взрывная ловушка","폭발의 덫","Interface\\Icons\\Spell_Fire_SelfDestruct"}
    rows[14318]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[14319]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[14320]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[14321]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[14322]={"雄鹰守护","雄鷹守護","Aspect of the Hawk","Aspekt des Falken","Aspect du faucon","Aspecto del Halcón","Дух ястреба","매의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[19184]={"诱捕","誘捕","Entrapment","Einfangen","Piège","Atrapar","Удержание","올가미","Interface\\Icons\\Spell_Nature_StrangleVines"}
    rows[19185]={"诱捕","誘捕","Entrapment","Einfangen","Piège","Atrapar","Удержание","올가미","Interface\\Icons\\Spell_Nature_StrangleVines"}
    rows[19263]={"威慑","威懾","Deterrence","Abschreckung","Dissuasion","Disuasión","Сдерживание","공격 저지","Interface\\Icons\\Ability_Whirlwind"}
    rows[19306]={"反击","反擊","Counterattack","Gegenangriff","Contre-attaque","Contraataque","Контратака","역습","Interface\\Icons\\Ability_Warrior_Challange"}
    rows[19386]={"翼龙钉刺","","Wyvern Sting","Stich des Flügeldrachen","","Picadura de Dracoleón","Укус виверны","","Interface\\Icons\\INV_Spear_02"}
    rows[19407]={"强化震荡射击","強化震盪射擊","Improved Concussive Shot","Verbesserter erschütternder Schuss","Trait de choc amélioré","Disparo de Conmoción Mejorado","Улучшенный контузящий выстрел","충격포 연마","Interface\\Icons\\Spell_Frost_Stun"}
    rows[19434]={"瞄准射击","瞄準射擊","Aimed Shot","Gezielter Schuss","Visée","Disparo de Puntería","Прицельный выстрел","조준 사격","Interface\\Icons\\INV_Spear_07"}
    rows[19503]={"驱散射击","驅散射擊","Scatter Shot","Streuschuss","Flèche de dispersion","Disparo de Dispersión","Дезориентирующий выстрел","분산 사격","Interface\\Icons\\Ability_GolemStormBolt"}
    rows[19506]={"强击光环","強擊光環","Trueshot Aura","Aura des Volltreffers","Aura de précision","Aura de Disparo Certero","Аура меткого выстрела","정조준 오라","Interface\\Icons\\Ability_TrueShot"}
    rows[19552]={"迅捷守护","致命守護","Swift Aspects","Schnelle Aspekte","Aspects mortels","Aspectos Rápidos","Сильный дух ястреба","죽음의 상","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[19574]={"狂野怒火","狂野怒火","Bestial Wrath","Zorn des Wildtiers","Courroux bestial","Cólera Bestial","Звериный гнев","야수의 격노","Interface\\Icons\\Ability_Druid_FerociousBite"}
    rows[19577]={"胁迫","脅迫","Intimidation","Einschüchterung","Intimidation","Intimidación","Устрашение","위협","Interface\\Icons\\Ability_Devour"}
    rows[19621]={"狂乱","狂亂","Frenzy","Raserei","Frénésie","Frenesí","Бешенство","광기","Interface\\Icons\\INV_Misc_MonsterClaw_03"}
    rows[19801]={"宁神射击","寧神射擊","Tranquilizing Shot","Einlullender Schuss","Tir tranquillisant","Disparo Tranquilizante","Усмиряющий выстрел","평정의 사격","Interface\\Icons\\Spell_Nature_Drowsy"}
    rows[20043]={"野性守护","野性守護","Aspect of the Wild","Aspekt der Wildnis","Aspect de la nature","Aspecto Salvaje","Дух дикой природы","야생의 상","Interface\\Icons\\Spell_Nature_ProtectionformNature"}
    rows[20190]={"野性守护","野性守護","Aspect of the Wild","Aspekt der Wildnis","Aspect de la nature","Aspecto Salvaje","Дух дикой природы","야생의 상","Interface\\Icons\\Spell_Nature_ProtectionformNature"}
    rows[20736]={"扰乱射击","擾亂射擊","Distracting Shot","Ablenkender Schuss","Trait provocateur","Disparo de Distracción","Отвлекающий выстрел","견제 사격","Interface\\Icons\\Spell_Arcane_Blink"}
    rows[23989]={"准备就绪","準備就緒","Readiness","Bereitschaft","Promptitude","Disposición","Готовность","만반의 준비","Interface\\Icons\\Spell_Nature_Sleep"}
    rows[41827]={"杀戮命令","","Kill Command","Tötungsbefehl","","Matar","Kill Command","","Interface\\Icons\\ability_hunter_killcommand"}
    rows[45649]={"乌龟守护","","Aspect of the Turtle","Aspekt der Schildkröte","","Aspecto de la Tortuga","Aspect of the Turtle","","Interface\\Icons\\Ability_Hunter_Pet_Turtle"}
    rows[48049]={"割伤","","Lacerate","Aufschlitzen","","Lacerar","Lacerate","","Interface\\Icons\\spell_lacerate_1C"}
    rows[52415]={"切碎","","Carve","Zerlegen","","Cuchillada","Carve","","Interface\\Icons\\INV_ThrowingKnife_06"}
    rows[3355]={"冰冻陷阱效果","冰凍陷阱效果","Freezing Trap Effect","Eiskältefalle","Effet Piège givrant","Efecto de Trampa Congelante","Эффект замораживающей ловушки","얼음의 덫","Interface\\Icons\\Spell_Frost_ChainsOfIce",1499}
    A.auraInfo[1499]={3355,true,previousKind="buff"}
    -- Octo 19410 and 24394 are the target stuns. Both share the name
    -- and icon of their source, unlike the owner's or pet's proc aura.
    A.auraInfo[19407]={19407,true,previousKind="buff"}
    A.auraInfo[19577]={19577,true,previousKind="buff"}
    A.auraInfo[19552]={6150,false}
    A.auraInfo[19184]={19185,true}
    A.auraInfo[19306]={19306,true}
    A.auraInfo[19503]={19503,true}
    A.auraInfo[5116]={5116,true}
    A.auraInfo[3043]={3043,true}
    A.auraInfo[1513]={1513,true}
    A.auraInfo[13797]={13797,true}
    A.auraInfo[2974]={2974,true}
    A.auraInfo[1130]={1130,true}
    A.auraInfo[1978]={1978,true}
    A.auraInfo[3034]={3034,true}
    A.catalog={{1978,3044,2643,19434,19574,3045},{3043,3034,5116,19503,1499,13809,19577,19306,781,20736,5384,19263},{19552,19621},{}}
    A.extra={2973,1495,13795,13813,1543,1513,1510,41827,19801,23989,2974,19386,45649,48049,52415}
    A.hiddenBuffs={19574,19184,19263,19306,19503,5116,19407,3045,3043,13161,5118,13165,13163,13159,20043,1513,13797,2974,19577,1130,1978,19506,3034,1499}
    A.defaultTeamHidden={}
end
if class=="ROGUE" then
    rows[408]={"肾击","腎擊","Kidney Shot","Nierenhieb","Aiguillon perfide","Golpe en los Riñones","Удар по почкам","급소 가격","Interface\\Icons\\Ability_Rogue_KidneyShot"}
    rows[703]={"绞喉","絞喉","Garrote","Erdrosseln","Garrot","Garrote","Гаррота","목조르기","Interface\\Icons\\Ability_Rogue_Garrote"}
    rows[1725]={"扰乱","擾亂","Distract","Ablenken","Distraction","Distraer","Отвлечение","혼란","Interface\\Icons\\Ability_Rogue_Distract"}
    rows[1766]={"脚踢","腳踢","Kick","Tritt","Coup de pied","Patada","Пинок","발차기","Interface\\Icons\\Ability_Kick"}
    rows[1776]={"凿击","鑿擊","Gouge","Solarplexus","Suriner","Gubia","Парализующий удар","후려치기","Interface\\Icons\\Ability_Gouge"}
    rows[1784]={"潜行","潛行","Stealth","Verstohlenheit","Camouflage","Sigilo","Незаметность","은신","Interface\\Icons\\Ability_Stealth"}
    rows[1833]={"偷袭","偷襲","Cheap Shot","Fieser Trick","Coup bas","Golpe Bajo","Подлый трюк","비열한 습격","Interface\\Icons\\Ability_CheapShot"}
    rows[1943]={"割裂","割裂","Rupture","Blutung","Rupture","Ruptura","Рваная рана","파열","Interface\\Icons\\Ability_Rogue_Rupture"}
    rows[1966]={"佯攻","佯攻","Feint","Finte","Feinte","Amago","Ложный выпад","교란","Interface\\Icons\\Ability_Rogue_Feint"}
    rows[2094]={"致盲","致盲","Blind","Blenden","Cécité","Ceguera","Ослепление","실명","Interface\\Icons\\Spell_Shadow_MindSteal"}
    rows[2983]={"疾跑","疾跑","Sprint","Sprinten","Sprint","Sprint","Спринт","전력 질주","Interface\\Icons\\Ability_Rogue_Sprint"}
    rows[5171]={"切割","切割","Slice and Dice","Zerhäckseln","Débiter","Hacer Picadillo","Мясорубка","난도질","Interface\\Icons\\Ability_Rogue_SliceDice"}
    rows[5277]={"闪避","閃避","Evasion","Entrinnen","Evasion","Evasión","Ускользание","회피","Interface\\Icons\\Spell_Shadow_ShadowWard"}
    rows[6770]={"闷棍","悶棍","Sap","Kopfnuss","Assommer","Porrazo","Ошеломление","기절시키기","Interface\\Icons\\Ability_Sap"}
    rows[8647]={"破甲","破甲","Expose Armor","Rüstung schwächen","Exposer l'armure","Exponer Armadura","Ослабление доспеха","약점 노출","Interface\\Icons\\Ability_Warrior_Riposte"}
    rows[11327]={"消失","消失","Vanish","Verschwinden","Disparition","Esfumarse","Исчезновение","소멸","Interface\\Icons\\Ability_Vanish"}
    rows[13750]={"冲动","能量刺激","Adrenaline Rush","Adrenalinrausch","Poussée d'adrénaline","Subidón de Adrenalina","Выброс адреналина","아드레날린 촉진","Interface\\Icons\\Spell_Shadow_ShadowWordDominate"}
    rows[13877]={"剑刃乱舞","劍刃亂舞","Blade Flurry","Klingenwirbel","Déluge de lames","Aluvión de Acero","Шквал клинков","폭풍의 칼날","Interface\\Icons\\Ability_Warrior_PunishingBlow"}
    rows[14143]={"冷酷","冷酷","Remorseless","Gnadenlos","Impitoyable","Sin Remordimientos","Беспощадность","냉혹함","Interface\\Icons\\Ability_FiegnDead"}
    rows[14144]={"冷酷攻击","冷酷攻擊","Remorseless Attacks","Gnadenlose Angriffe","Attaques impitoyables","Ataques Sin Remordimientos","Беспощадные атаки","냉혹함","Interface\\Icons\\Ability_FiegnDead"}
    rows[14177]={"冷血","冷血","Cold Blood","Kaltblütigkeit","Sang froid","Sangre Fría","Хладнокровие","냉혈","Interface\\Icons\\Spell_Ice_Lament"}
    rows[14183]={"预谋","預謀","Premeditation","Konzentration","Préméditation","Premeditación","Умысел","사전계획","Interface\\Icons\\Spell_Shadow_Possession"}
    rows[14185]={"伺机待发","伺機待發","Preparation","Vorbereitung","Préparation","Preparación","Подготовка","마음가짐","Interface\\Icons\\Spell_Shadow_AntiShadow"}
    rows[14251]={"还击","還擊","Riposte","Riposte","Riposte","Contestación","Ответный удар","반격","Interface\\Icons\\Ability_Warrior_Challange"}
    rows[14278]={"鬼魅攻击","鬼魅攻擊","Ghostly Strike","Geisterhafter Stoß","Frappe fantomatique","Golpe Fantasmal","Призрачный удар","그림자 일격","Interface\\Icons\\Spell_Shadow_Curse"}
    rows[16511]={"出血","出血","Hemorrhage","Blutsturz","Hémorragie","Hemorragia","Кровоизлияние","과다출혈","Interface\\Icons\\Spell_Shadow_LifeDrain"}
    rows[18425]={"脚踢 - 沉默","沉默 - 腳踢","Kick - Silenced","Tritt - zum Schweigen gebracht","Silence – Coup de pied","Patada - Silenciado","Пинок - немота","침묵 - 발차기","Interface\\Icons\\Ability_Kick"}
    rows[45603]={"突袭","","Surprise Attack","Überraschungsangriff","","Ataque Por Sorpresa","Surprise Attack","","Interface\\Icons\\Ability_Rogue_SurpriseAttack"}
    rows[45604]={"兴奋","","Flourish","Parierhaltung","","Blandir","Flourish","","Interface\\Icons\\Ability_DualWield"}
    rows[45605]={"致命投掷","","Deadly Throw","Tödlicher Wurf","","Lanzamiento Mortal","Deadly Throw","","Interface\\Icons\\INV_ThrowingKnife_03"}
    rows[51969]={"烟雾弹","","Smoke Bomb","Rauchbombe","","Bomba de Humo","Smoke Bomb","","Interface\\Icons\\spell_smoke_bomb_5"}
    rows[52538]={"死亡标记","","Mark for Death","Todesurteil","","Marcado para Morir","Mark for Death","","Interface\\Icons\\Ability_Creature_Cursed_02"}
    rows[52710]={"死亡之影","","Shadow of Death","Schatten des Todes","","Sombra de Muerte","Shadow of Death","","Interface\\Icons\\spell_shadow_of_death_3B"}
    A.auraInfo[18425]={18425,true}
    A.auraInfo[2094]={2094,true}
    A.auraInfo[14278]={14278,false,previousKind="target",linked={14278}}
    A.auraInfo[1833]={1833,true}
    A.auraInfo[14144]={14143,false}
    A.auraInfo[1966]={1966,true}
    A.auraInfo[14251]={14251,true}
    A.auraInfo[1776]={1776,true}
    A.auraInfo[6770]={6770,true}
    A.auraInfo[8647]={8647,true}
    A.auraInfo[1943]={1943,true}
    A.auraInfo[703]={703,true}
    A.auraInfo[16511]={16511,true}
    -- Both ranks apply the attack speed aura to the rogue, independent of later target changes.
    A.auraInfo[5171]={5171,false,previousKind="target",sync=true,linked={5171,6774}}
    A.auraInfo[408]={408,true}
    A.catalog={{1943,8647,5171,14251,14278,13877,14183,14177,13750,14185},{2983,2094,1776,408,1766,1966,5277,11327},{1833,14144,1784,5171},{}}
    A.extra={703,1725,1784,45603,45604,45605,51969,52538,52710}
    A.hiddenBuffs={5277,18425,13877,13750,2094,1725,14278,14177,1966,14251,1776,2983,11327,6770,8647,1943,703,16511,408}
    A.defaultTeamHidden={}
end
if class=="PRIEST" then
    rows[17]={"真言术：盾","真言術：盾","Power Word: Shield","Machtwort: Schild","Mot de pouvoir : Bouclier","Palabra de Poder: Escudo","Слово силы: Щит","신의 권능: 보호막","Interface\\Icons\\Spell_Holy_PowerWordShield"}
    rows[139]={"恢复","恢復","Renew","Erneuerung","Rénovation","Renovar","Обновление","소생","Interface\\Icons\\Spell_Holy_Renew"}
    rows[453]={"安抚心灵","安撫心靈","Mind Soothe","Gedankenbesänftigung","Apaisement","Calma Mental","Усмирение","평정","Interface\\Icons\\Spell_Holy_MindSooth"}
    rows[552]={"驱除疾病","驅除疾病","Abolish Disease","Krankheit aufheben","Abolir maladie","Suprimir Enfermedad","Устранение болезни","질병 해제","Interface\\Icons\\Spell_Nature_NullifyDisease"}
    rows[586]={"渐隐术","漸隱術","Fade","Verblassen","Oubli","Desvanecerse","Уход в тень","소실","Interface\\Icons\\Spell_Magic_LesserInvisibilty"}
    rows[588]={"心灵之火","心靈之火","Inner Fire","Inneres Feuer","Feu intérieur","Fuego Interno","Внутренний огонь","내면의 열정","Interface\\Icons\\Spell_Holy_InnerFire"}
    rows[589]={"暗言术：痛","暗言術：痛","Shadow Word: Pain","Schattenwort: Schmerz","Mot de l'ombre : Douleur","Palabra de las Sombras: Dolor","Слово Тьмы: Боль","어둠의 권능: 고통","Interface\\Icons\\Spell_Shadow_ShadowWordPain"}
    rows[724]={"光明之泉","光束泉","Lightwell","Lichtbrunnen","Puits de lumière","Pozo de Luz","Колодец Света","빛샘","Interface\\Icons\\Spell_Holy_SummonLightwell"}
    rows[976]={"防护暗影","暗影防護","Shadow Protection","Schattenschutz","Protection contre l'Ombre","Protección Contra las Sombras","Защита от темной магии","어둠의 보호","Interface\\Icons\\Spell_Shadow_AntiShadow"}
    rows[1243]={"真言术：韧","真言術：韌","Power Word: Fortitude","Machtwort: Seelenstärke","Mot de pouvoir : Robustesse","Palabra de Poder: Entereza","Слово силы: Стойкость","신의 권능: 인내","Interface\\Icons\\Spell_Holy_WordFortitude"}
    rows[2651]={"艾露恩的赐福","伊露恩的賜福","Elune's Grace","Elunes Anmut","Grâce d'Elune","Gracia de Elune","Благодать Элуны","엘룬의 은총","Interface\\Icons\\Spell_Holy_ElunesGrace"}
    rows[2944]={"噬灵瘟疫","噬靈瘟疫","Devouring Plague","Verschlingende Seuche","Peste dévorante","Peste Devoradora","Всепожирающая чума","파멸의 역병","Interface\\Icons\\spell_shadow_devouringplague"}
    rows[6346]={"防护恐惧结界","防護恐懼結界","Fear Ward","Furchtzauberschutz","Gardien de peur","Resguardo de Miedo","Защита от страха","공포의 수호물","Interface\\Icons\\Spell_Holy_Excorcism"}
    rows[6788]={"虚弱灵魂","虛弱靈魂","Weakened Soul","Geschwächte Seele","Ame affaiblie","Alma Debilitada","Ослабленная душа","약화된 영혼","Interface\\Icons\\Spell_Holy_AshesToAshes"}
    rows[8092]={"心灵震爆","心靈震爆","Mind Blast","Gedankenschlag","Attaque mentale","Explosión Mental","Взрыв разума","정신 분열","Interface\\Icons\\Spell_Shadow_UnholyFrenzy"}
    rows[8122]={"心灵尖啸","心靈尖嘯","Psychic Scream","Psychischer Schrei","Cri psychique","Alarido Psíquico","Ментальный крик","영혼의 절규","Interface\\Icons\\Spell_Shadow_PsychicScream"}
    rows[9484]={"束缚亡灵","束縛不死生物","Shackle Undead","Untote fesseln","Entraves des morts-vivants","Encadenar No-muerto","Сковывание нежити","언데드 속박","Interface\\Icons\\Spell_Nature_Slow"}
    rows[10060]={"能量灌注","注入能量","Power Infusion","Seele der Macht","Infusion de puissance","Infusión de Poder","Придание сил","마력 주입","Interface\\Icons\\Spell_Holy_PowerInfusion"}
    rows[10797]={"星辰碎片","星辰碎片","Starshards","Sternensplitter","Eclats stellaires","Fragmentos Estelares","Звездные осколки","별조각","Interface\\Icons\\Spell_Arcane_StarFire"}
    rows[10901]={"真言术：盾","真言術：盾","Power Word: Shield","Machtwort: Schild","Mot de pouvoir : Bouclier","Palabra de Poder: Escudo","Слово силы: Щит","신의 권능: 보호막","Interface\\Icons\\Spell_Holy_PowerWordShield"}
    rows[13896]={"回馈","回饋","Feedback","Rückkopplung","Réaction","Rebote","Ответная реакция","역순환","Interface\\Icons\\Spell_Shadow_RitualOfSacrifice"}
    rows[13908]={"绝望祷言","絕望禱言","Desperate Prayer","Verzweifeltes Gebet","Prière du désespoir","Rezo Desesperado","Молитва отчаяния","구원의 기도","Interface\\Icons\\Spell_Holy_Restoration"}
    rows[14531]={"殉难","殉難","Blessed Concentration","Gesegnete Konzentration","Martyre","Concentración Bendita","Мученичество","헌신","Interface\\Icons\\Spell_Holy_Restoration"}
    rows[14751]={"心灵专注","心靈專注","Inner Focus","Innerer Fokus","Focalisation améliorée","Enfoque Interno","Внутреннее сосредоточение","내면의 집중력","Interface\\Icons\\Spell_Frost_WindWalkOn"}
    rows[14752]={"神圣之灵","神聖之靈","Divine Spirit","Göttlicher Willen","Esprit divin","Espíritu Divino","Божественный дух","천상의 정신","Interface\\Icons\\Spell_Holy_DivineSpirit"}
    rows[14892]={"灵感","靈感","Inspiration","Inspiration","Inspiration","Inspiración","Вдохновение","신의 계시","Interface\\Icons\\Spell_Holy_LayOnHands"}
    rows[14893]={"灵感","靈感","Inspiration","Inspiration","Inspiration","Inspiración","Вдохновение","신의 계시","Interface\\Icons\\INV_Shield_06"}
    rows[14914]={"神圣之火","神聖之火","Holy Fire","Heiliges Feuer","Flammes sacrées","Fuego Sagrado","Священный огонь","신성한 불꽃","Interface\\Icons\\Spell_Holy_SearingLight"}
    rows[15257]={"暗影之波","暗影之波","Shadow Weaving","Schattenwirken","Tissage de l'ombre","Tejido de las Sombras","Плетение Тьмы","어둠의 매듭","Interface\\Icons\\Spell_Shadow_BlackPlague"}
    rows[15258]={"暗影之波","暗影交織","Shadow Weaving","Schattenverwundbarkeit","Tissage de l'ombre","Tejido de las Sombras","Уязвимость к Тьме","어둠의 매듭","Interface\\Icons\\Spell_Shadow_BlackPlague"}
    rows[15269]={"昏阙","昏厥","Blackout","Blackout","Aveuglement","Desmayo","Затмение","의식 상실","Interface\\Icons\\Spell_Shadow_GatherShadows"}
    rows[15270]={"精神分流","精神分流","Spirit Tap","Willensentzug","Connexion spirituelle","Transfusión de Espíritu","Захват духа","정신력 누출","Interface\\Icons\\Spell_Shadow_Requiem"}
    rows[15271]={"精神分流","精神分流","Spirit Tap","Willensentzug","Connexion spirituelle","Transfusión de Espíritu","Захват духа","정신력 누출","Interface\\Icons\\Spell_Shadow_Requiem"}
    rows[15286]={"吸血鬼的拥抱","吸血鬼的擁抱","Vampiric Embrace","Vampirumarmung","Etreinte vampirique","Abrazo Vampírico","Объятия вампира","흡혈의 선물","Interface\\Icons\\Spell_Shadow_UnsummonBuilding"}
    rows[15326]={"昏阙","昏厥","Blackout","Blackout","Aveuglement","Desmayo","Затмение","의식 상실","Interface\\Icons\\Spell_Shadow_GatherShadows"}
    rows[15473]={"暗影形态","暗影形態","Shadowform","Schattengestalt","Forme d'Ombre","Forma de las Sombras","Облик Тьмы","어둠의 형상","Interface\\Icons\\Spell_Shadow_Shadowform"}
    rows[15487]={"沉默","沉默","Silence","Stille","Silence","Silencio","Безмолвие","침묵","Interface\\Icons\\Spell_Shadow_ImpPhaseShift"}
    rows[20711]={"救赎之魂","救贖之魂","Spirit of Redemption","Geist der Erlösung","Esprit de rédemption","Espíritu Redentor","Дух воздаяния","구원의 영혼","Interface\\Icons\\INV_Enchant_EssenceEternalLarge"}
    rows[21562]={"坚韧祷言","堅韌禱言","Prayer of Fortitude","Gebet der Seelenstärke","Prière de robustesse","Rezo de Entereza","Молитва стойкости","인내의 기원","Interface\\Icons\\Spell_Holy_PrayerOfFortitude"}
    rows[21564]={"坚韧祷言","堅韌禱言","Prayer of Fortitude","Gebet der Seelenstärke","Prière de robustesse","Rezo de Entereza","Молитва стойкости","인내의 기원","Interface\\Icons\\Spell_Holy_PrayerOfFortitude"}
    rows[27681]={"精神祷言","精神禱言","Prayer of Spirit","Gebet der Willenskraft","Prière d'Esprit","Rezo de Espíritu","Молитва духа","정신력의 기원","Interface\\Icons\\Spell_Holy_PrayerofSpirit"}
    rows[27683]={"暗影防护祷言","暗影防護禱言","Prayer of Shadow Protection","Gebet des Schattenschutzes","Prière de protection contre l'Ombre","Rezo de Protección Contra las Sombras","Молитва защиты от темной магии","암흑 보호의 기원","Interface\\Icons\\Spell_Holy_PrayerofShadowProtection"}
    rows[27811]={"神恩回复","祝福復元","Blessed Recovery","Gesegnete Erholung","Rétablissement béni","Recuperación Bendita","Благословленное восстановление","축복받은 회복력","Interface\\Icons\\Spell_Holy_BlessedRecovery"}
    rows[45554]={"暗影治疗","","Shadow Mend","Schattenheilung","","Alivio de las Sombras","Shadow Mend","","Interface\\Icons\\Spell_Shadow_ShadowMend"}
    rows[45555]={"痛苦尖刺","","Pain Spike","Schmerzstoß","","Punta de Dolor","Pain Spike","","Interface\\Icons\\Spell_Shadow_PainSpike"}
    rows[45562]={"勇士誓约","","Proclaim Champion","Champion ausrufen","","Proclamar Campeón","Proclaim Champion","","Interface\\Icons\\Spell_Holy_ProclaimChampion_02"}
    rows[45566]={"召唤勇士","","Summon Champion","Champion beschwören","","Invocar Campeón","Summon Champion","","Interface\\Icons\\Spell_Holy_SummonChampion"}
    rows[45567]={"复活勇士","","Revive Champion","Champion wiederbeleben","","Revivir Campeón","Revive Champion","","Interface\\Icons\\Spell_Holy_ReviveChampion"}
    rows[46042]={"太阳之井的恩典","","Grace of the Sunwell","Anmut des Sonnenbrunnens","","Gracia de la Fuente del Sol","Grace of the Sunwell","","Interface\\Icons\\Spell_Holy_MindVision"}
    rows[46043]={"太阳的拥抱","","Sun's Embrace","Umarmung der Sonne","","Abrazo del Sol","Sun's Embrace","","Interface\\Icons\\Spell_Holy_HolyProtection"}
    rows[51476]={"启发","","Enlighten","Erleuchtung","","Ilustrar","Enlighten","","Interface\\Icons\\btnholyscriptures"}
    rows[51478]={"责罚","","Chastise","Züchtigung","","Castigar","Chastise","","Interface\\Icons\\Spell_Holy_UnyieldingFaith"}
    rows[51741]={"天神下凡","","Avatar","Avatar","","Avatar","Avatar","","Interface\\Icons\\Ability_Racial_Avatar"}
    rows[52638]={"灼热射击","","Searing Shot","Sengender Schuss","","Disparo Abrasador","Searing Shot","","Interface\\Icons\\Ability_SearingArrow"}
    rows[52926]={"灵魂漫步","","Spiritwalk","","","Caminata Espiritual","","","Interface\\Icons\\Spell_Shaman_AstralShift"}
    rows[52949]={"太阳神之光","","Light of An'she","","","Luz de An'she","","","Interface\\Icons\\Spell_Holy_SearingLightPriest"}
    rows[52962]={"超凡入圣","","Ascendance","","","Ascendencia","","","Interface\\Icons\\Spell_Holy_SurgeofLight"}
    rows[14743]={"专注施法","專注施法","Focused Casting","Fokussiertes Zauberwirken","Incantation focalisée","Lanzamiento Enfocado","Средоточие заклинаний","집중력","Interface\\Icons\\Spell_Arcane_Blink",14531}
    A.auraInfo[14531]={14743,false,previousKind="buff",linked={14743,27828}}
    A.auraInfo[8122]={8122,true,previousKind="buff"}
    A.auraInfo[6788]={6788,false,kind="debuff",previousKind="buff"}
    A.auraInfo[14892]={14893,false}
    A.auraInfo[15326]={15269,true}
    A.auraInfo[15270]={15271,false}
    A.auraInfo[15286]={15286,true}
    A.auraInfo[15257]={15258,true}
    A.auraInfo[15487]={15487,true}
    A.auraInfo[14914]={14914,true}
    A.auraInfo[2944]={2944,true}
    A.auraInfo[453]={453,true}
    A.auraInfo[589]={589,true}
    A.auraInfo[9484]={9484,true}
    links[1243]={21562}
    links[976]={27683}
    links[14752]={27681}
    A.catalog={{589,14914,17,8092,2944},{8122,15487,586,15286,14751,6346,10060},{15270,15257,14531},{1243,552,10060,139,976,14752,10901,6788,14892}}
    A.extra={9484,13908,724,2651,10797,13896,45554,45555,45562,45566,45567,46042,46043,51476,51478,51741,52638,52926,52949,52962}
    A.hiddenBuffs={1243,552,6346,27811,14892,20711,15326,15286,15487,15473,14751,10060,14914,139,2944,586,453,976,589,8122,14752,588,10901,6788,9484}
    A.defaultTeamHidden={[1243]=true,[552]=true,[976]=true,[14752]=true,[6788]=true,[14892]=true}
end
if class=="SHAMAN" then
    rows[324]={"闪电之盾","閃電之盾","Lightning Shield","Blitzschlagschild","Bouclier de foudre","Escudo de Relámpagos","Щит молний","번개 보호막","Interface\\Icons\\Spell_Nature_LightningShield"}
    rows[370]={"净化术","淨化術","Purge","Reinigen","Expiation","Purgar","Развеяние магии","정화","Interface\\Icons\\Spell_Nature_Purge"}
    rows[421]={"闪电链","閃電鏈","Chain Lightning","Kettenblitzschlag","Chaîne d'éclairs","Cadena de Relámpagos","Цепная молния","연쇄 번개","Interface\\Icons\\Spell_Nature_ChainLightning"}
    rows[556]={"星界传送","星界傳送","Astral Recall","Astraler Rückruf","Rappel astral","Regreso Astral","Астральное возвращение","영혼의 귀환","Interface\\Icons\\Spell_Nature_AstralRecal"}
    rows[1535]={"火焰新星图腾","","Fire Nova Totem","Totem der Feuernova","","Tótem Nova de Fuego","Тотем кольца огня","","Interface\\Icons\\Spell_Fire_SealOfFire"}
    rows[2484]={"地缚图腾","地縛圖騰","Earthbind Totem","Totem der Erdbindung","Totem de lien terrestre","Tótem Nexo Terrestre","Тотем оков земли","속박의 토템","Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02"}
    rows[2645]={"幽魂之狼","幽魂之狼","Ghost Wolf","Geisterwolf","Loup fantôme","Lobo Fantasmal","Призрачный волк","늑대 정령","Interface\\Icons\\Spell_Nature_SpiritWolf"}
    rows[3599]={"灼热图腾","灼熱圖騰","Searing Totem","Totem der Verbrennung","Totem incendiaire","Tótem Abrasador","Опаляющий тотем","불타는 토템","Interface\\Icons\\Spell_Fire_SearingTotem"}
    rows[5678]={"法力之泉图腾","法力之泉圖騰","Mana Spring Totem","Totem der Manaquelle","Totem Fontaine de mana","Tótem Fuente de Maná","Тотем источника маны","마나샘 토템","Interface\\Icons\\Spell_Nature_ManaRegenTotem"}
    rows[5730]={"石爪图腾","石爪圖騰","Stoneclaw Totem","Totem der Steinklaue","Totem de Griffes de pierre","Tótem Garra de Piedra","Тотем каменного когтя","돌발톱 토템","Interface\\Icons\\Spell_Nature_StoneClawTotem"}
    rows[8042]={"大地震击","地震術","Earth Shock","Erdschock","Horion de terre","Choque de Tierra","Земной шок","대지 충격","Interface\\Icons\\Spell_Nature_EarthShock"}
    rows[8050]={"烈焰震击","烈焰震擊","Flame Shock","Flammenschock","Horion de flammes","Choque de Llamas","Огненный шок","화염 충격","Interface\\Icons\\Spell_Fire_FlameShock"}
    rows[8056]={"冰霜震击","冰霜震擊","Frost Shock","Frostschock","Horion de givre","Choque de Escarcha","Ледяной шок","냉기 충격","Interface\\Icons\\Spell_Frost_FrostShock"}
    rows[8075]={"大地之力图腾","大地之力圖騰","Strength of Earth Totem","Totem der Erdstärke","Totem de Force de la Terre","Tótem Fuerza de la Tierra","Тотем силы земли","대지력 토템","Interface\\Icons\\Spell_Nature_EarthBindTotem"}
    rows[8143]={"战栗图腾","戰慄圖騰","Tremor Totem","Totem des Erdstoßes","Totem de Séisme","Tótem de Tremor","Тотем трепета","진동의 토템","Interface\\Icons\\Spell_Nature_TremorTotem"}
    rows[8166]={"清毒图腾","清毒圖騰","Poison Cleansing Totem","Totem der Giftreinigung","Totem de Purification du poison","Tótem Contraveneno","Тотем противоядия","독 정화 토템","Interface\\Icons\\Spell_Nature_PoisonCleansingTotem"}
    rows[8170]={"祛病图腾","祛病圖騰","Disease Cleansing Totem","Totem der Krankheitsreinigung","Totem de Purification des maladies","Tótem de Limpieza de Enfermedades","Тотем очищения от болезней","질병 정화 토템","Interface\\Icons\\Spell_Nature_DiseaseCleansingTotem"}
    rows[8177]={"根基图腾","根基圖騰","Grounding Totem","Totem der Erdung","Totem de Glèbe","Tótem Derribador","Тотем заземления","마법흡수 토템","Interface\\Icons\\Spell_Nature_GroundingTotem"}
    rows[8181]={"抗寒图腾","抗寒圖騰","Frost Resistance Totem","Totem des Frostwiderstands","Totem de résistance au Givre","Tótem de Resistencia a la Escarcha","Тотем защиты от магии льда","냉기 저항 토템","Interface\\Icons\\Spell_FrostResistanceTotem_01"}
    rows[8184]={"抗火图腾","抗火圖騰","Fire Resistance Totem","Totem des Feuerwiderstands","Totem de résistance au Feu","Tótem de Resistencia al Fuego","Тотем защиты от огня","화염 저항 토템","Interface\\Icons\\Spell_FireResistanceTotem_01"}
    rows[8190]={"熔岩图腾","熔岩圖騰","Magma Totem","Totem der glühenden Magma","Totem de Magma","Tótem de Magma","Тотем магмы","용암 토템","Interface\\Icons\\Spell_Fire_SelfDestruct"}
    rows[8227]={"火舌图腾","火舌圖騰","Flametongue Totem","Totem der Flammenzunge","Totem Langue de feu","Tótem Lengua de Fuego","Тотем языка пламени","불꽃의 토템","Interface\\Icons\\Spell_Nature_GuardianWard"}
    rows[8512]={"风怒图腾","風怒圖騰","Windfury Totem","Totem des Windzorns","Totem Furie-des-vents","Tótem Viento Furioso","Тотем неистовства ветра","질풍의 토템","Interface\\Icons\\Spell_Nature_Windfury"}
    rows[8835]={"风之优雅图腾","風之優雅圖騰","Grace of Air Totem","Totem der luftgleichen Anmut","Totem de Grâce aérienne","Tótem Gracia del Aire","Тотем легкости воздуха","은총의 토템","Interface\\Icons\\Spell_Nature_InvisibilityTotem"}
    rows[15107]={"风墙图腾","風牆圖騰","Windwall Totem","Totem der Windmauer","Totem de Mur des vents","Tótem Muro de Viento","Тотем стены ветра","바람막이 토템","Interface\\Icons\\Spell_Nature_EarthBind"}
    rows[16164]={"元素集中","元素集中","Elemental Focus","Elementarfokus","Focalisation élémentaire","Enfoque Elemental","Средоточие стихий","정기의 집중","Interface\\Icons\\Spell_Shadow_ManaBurn"}
    rows[16166]={"元素掌握","閃電精通","Elemental Mastery","Elementarbeherrschung","Maîtrise de la foudre","Maestría Elemental","Покорение стихий","번개 숙련","Interface\\Icons\\Spell_Nature_WispHeal"}
    rows[16176]={"先祖治疗","先祖治療","Ancestral Healing","Heilung der Ahnen","Guérison des anciens","Sanación Ancestral","Исцеление предков","선인의 치유력","Interface\\Icons\\Spell_Nature_UndyingStrength"}
    rows[16177]={"先祖坚韧","先祖堅韌","Ancestral Fortitude","Seelenstärke der Ahnen","Robustesse des anciens","Entereza Ancestral","Стойкость предков","선인의 인내력","Interface\\Icons\\Spell_Nature_UndyingStrength"}
    rows[16188]={"先祖迅捷","自然迅捷","Ancestral Swiftness","Schnelligkeit der Natur","Rapidité de la nature","Presteza Ancestral","Природная стремительность","자연의 신속함","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[16190]={"法力之潮图腾","法力之潮圖騰","Mana Tide Totem","Totem der Manaflut","Totem de Vague de mana","Tótem Marea de Maná","Тотем прилива маны","마나 해일 토템","Interface\\Icons\\Spell_Frost_SummonWaterElemental"}
    rows[16246]={"节能施法","節能施法","Clearcasting","Freizaubern","Idées claires","Lanzamiento Libre","Ясность мысли","번뜩임","Interface\\Icons\\Spell_Shadow_ManaBurn"}
    rows[16256]={"乱舞","亂舞","Flurry","Schlaghagel","Rafale","Aluvión","Шквал","질풍","Interface\\Icons\\Ability_GhoulFrenzy"}
    rows[17364]={"风暴打击","風暴打擊","Stormstrike","Sturmschlag","Courroux naturel","Golpe de Tormenta","Удар бури","폭풍의 일격","Interface\\Icons\\Ability_Shaman_StormStrike"}
    rows[21169]={"复生","復生效果","Reincarnation","Reinkarnation","Réincarnation","Reencarnación","Перерождение","윤회","Interface\\Icons\\Spell_Nature_Reincarnation"}
    rows[30160]={"元素浩劫","元素破壞","Elemental Devastation","Elementarverwüstung","Dévastation élémentaire","Devastación Elemental","Стихийное опустошение","자연의 파괴력","Interface\\Icons\\Spell_Fire_ElementalDevastation"}
    rows[30165]={"元素浩劫","元素破壞","Elemental Devastation","Elementarverwüstung","Dévastation élémentaire","Devastación Elemental","Стихийное опустошение","자연의 파괴력","Interface\\Icons\\Spell_Fire_ElementalDevastation"}
    rows[45500]={"图腾猛击","","Totemic Slam","Totemischer Schlag","","Embate Totémico","Totemic Slam","","Interface\\Icons\\Ability_Smash"}
    rows[45502]={"灵体形态","","Ethereal Form","Astralgestalt","","Forma Etérea","Ethereal Form","","Interface\\Icons\\Spell_Shaman_AstralShift"}
    rows[45504]={"妖术","","Hex","Hex","","Maleficio","Hex","","Interface\\Icons\\Spell_Shaman_Hex"}
    rows[45505]={"野性狼魂","","Feral Spirit","Wildgeist","","Espíritu Feral","Feral Spirit","","Interface\\Icons\\Spell_Shaman_FeralSpirit"}
    rows[45509]={"嗜血","","Bloodlust","Kampfrausch","","Ansia de Sangre","Bloodlust","","Interface\\Icons\\Spell_Nature_BloodLust"}
    rows[45513]={"图腾召回","","Totemic Recall","Totemischer Rückruf","","Regreso Totémico","Totemic Recall","","Interface\\Icons\\Spell_Shaman_TotemRecall"}
    rows[45527]={"水之护盾","","Water Shield","Wasserschild","","Escudo de Agua","Water Shield","","Interface\\Icons\\Ability_Shaman_WaterShield"}
    rows[45534]={"熔岩猛击","","Lava Lash","Lavapeitsche","","Latigazo de Lava","Lava Lash","","Interface\\Icons\\Ability_Shaman_Lavalash"}
    rows[48306]={"地震术","","Earthquake","Erdbeben","","Terremoto","Earthquake","","Interface\\Icons\\Spell_Nature_Earthquake"}
    rows[51363]={"灵魂连接","","Spirit Link","Geistverbindung","","Enlace de Espíritu","Spirit Link","","Interface\\Icons\\Spell_Shaman_SpiritLink"}
    rows[51365]={"震地猛击","","Earthshaker Slam","Erdbebenschlag","","Embate Sacudetierra","Earthshaker Slam","","Interface\\Icons\\earthshaker_slam_11"}
    rows[51533]={"水之护盾","","Water Shield","Wasserschild","","Escudo de Agua","Water Shield","","Interface\\Icons\\Ability_Shaman_WaterShield"}
    rows[51534]={"水之护盾","","Water Shield","Wasserschild","","Escudo de Agua","Water Shield","","Interface\\Icons\\Ability_Shaman_WaterShield"}
    rows[51535]={"水之护盾","","Water Shield","Wasserschild","","Escudo de Agua","Water Shield","","Interface\\Icons\\Ability_Shaman_WaterShield"}
    rows[51536]={"水之护盾","","Water Shield","Wasserschild","","Escudo de Agua","Water Shield","","Interface\\Icons\\Ability_Shaman_WaterShield"}
    rows[52420]={"闪电打击","","Lightning Strike","Blitzschlag","","Golpe de Relámpagos","Lightning Strike","","Interface\\Icons\\Spell_Nature_ThunderClap"}
    A.auraInfo[30160]={30165,false}
    rows[52412]={"风暴打击","","Stormstrike","Sturmschlag","","Golpe de Tormenta","Stormstrike","","Interface\\Icons\\Ability_Shaman_StormStrike",17364}
    A.auraInfo[17364]={52412,false,previousKind="target",linked={52412}}
    A.auraInfo[8056]={8056,true}
    A.auraInfo[8050]={8050,true}
    A.auraInfo[16164]={16246,false}
    A.auraInfo[16176]={16177,false}
    links[16176]={16177}
    A.catalog={{3599,17364,421,8050,8042,16166},{5678,8143,2484,16190},{30160,16256,16164},{16176,5678,15107,8181,8184,8512,8075,8835,8227,16190}}
    A.extra={8056,16188,8190,8227,8835,8075,8512,324,5730,8184,8170,8181,8177,15107,8166,45534,52420,370,1535,45504,45509,556,21169,45500,45502,45505,45513,48306,51363,51365}
    A.hiddenBuffs={17364,2645,324,8056,8050,45527,16188,16176,5678,15107,8177,8181,8184,5730,8512,8075,8835,8227,16190}
    A.defaultTeamHidden={[16176]=true,[5678]=true,[15107]=true,[8181]=true,[8184]=true,[8512]=true,[8075]=true,[8835]=true,[8227]=true,[16190]=true}
end
if class=="MAGE" then
    rows[116]={"寒冰箭","寒冰箭","Frostbolt","Frostblitz","Eclair de givre","Descarga de Escarcha","Ледяная стрела","얼음 화살","Interface\\Icons\\Spell_Frost_FrostBolt02"}
    rows[118]={"变形术","變形術","Polymorph","Verwandlung","Métamorphose","Polimorfia","Превращение","변이","Interface\\Icons\\Spell_Nature_Polymorph"}
    rows[120]={"冰锥术","冰錐術","Cone of Cold","Kältekegel","Cône de froid","Cono de Frío","Конус холода","냉기 돌풍","Interface\\Icons\\Spell_Frost_Glacier"}
    rows[122]={"冰霜新星","冰霜新星","Frost Nova","Frostnova","Nova de givre","Nova de Escarcha","Кольцо льда","얼음 회오리","Interface\\Icons\\Spell_Frost_FrostNova"}
    rows[133]={"火球术","火球術","Fireball","Feuerball","Boule de feu","Bola de Fuego","Огненный шар","화염구","Interface\\Icons\\Spell_Fire_FlameBolt"}
    rows[168]={"霜甲术","霜甲術","Frost Armor","Frostrüstung","Armure de givre","Armadura de Escarcha","Морозный доспех","냉기 갑옷","Interface\\Icons\\Spell_Frost_FrostArmor02"}
    rows[543]={"防护火焰结界","防護火焰結界","Fire Ward","Feuerzauberschutz","Gardien de feu","Resguardo Contra el Fuego","Защита от огня","화염계 수호","Interface\\Icons\\Spell_Fire_FireArmor"}
    rows[604]={"魔法抑制","魔法抑制","Dampen Magic","Magie dämpfen","Atténuation de la magie","Atenuar Magia","Ослабление магии","마법 감쇠","Interface\\Icons\\Spell_Nature_AbolishMagic"}
    rows[1008]={"魔法增效","魔法增效","Amplify Magic","Magie verstärken","Amplification de la magie","Amplificar Magia","Усиление магии","마법 증폭","Interface\\Icons\\Spell_Holy_FlashHeal"}
    rows[1459]={"奥术智慧","秘法智慧","Arcane Intellect","Arkane Intelligenz","Intelligence des arcanes","Intelecto Arcano","Чародейский интеллект","신비한 지능","Interface\\Icons\\Spell_Holy_MagicalSentry"}
    rows[1463]={"法力护盾","法力護盾","Mana Shield","Manaschild","Bouclier de mana","Escudo de Maná","Щит маны","마나 보호막","Interface\\Icons\\Spell_Shadow_DetectLesserInvisibility"}
    rows[1953]={"闪现术","閃現術","Blink","Blinzeln","Transfert","Traslación","Скачок","점멸","Interface\\Icons\\Spell_Arcane_Blink"}
    rows[2136]={"火焰冲击","火焰衝擊","Fire Blast","Feuerschlag","Trait de feu","Explosión de Fuego","Огненный взрыв","화염 작렬","Interface\\Icons\\Spell_Fire_Fireball"}
    rows[2139]={"法术反制","法術反制","Counterspell","Gegenzauber","Contresort","Contrahechizo","Антимагия","마법 차단","Interface\\Icons\\Spell_Frost_IceShock"}
    rows[6117]={"魔甲术","魔甲術","Mage Armor","Magische Rüstung","Armure du mage","Armadura de Mago","Магический доспех","마법사 갑옷","Interface\\Icons\\Spell_MageArmor"}
    rows[6136]={"冰冻","冰凍","Chilled","Kälte","Transi","Enfriado","Окоченение","빙결","Interface\\Icons\\Spell_Frost_FrostArmor02"}
    rows[6143]={"防护冰霜结界","防護冰霜結界","Frost Ward","Frostzauberschutz","Gardien de givre","Resguardo Contra la Escarcha","Защита от магии льда","냉기계 수호","Interface\\Icons\\Spell_Frost_FrostWard"}
    rows[7302]={"冰甲术","冰甲術","Ice Armor","Eisrüstung","Armure de glace","Armadura de Hielo","Ледяной доспех","얼음 갑옷","Interface\\Icons\\Spell_Frost_FrostArmor02"}
    rows[10059]={"传送门：暴风城","傳送門：暴風城","Portal: Stormwind","Portal: Sturmwind","Portail : Hurlevent","Portal: Ventormenta","Портал в Штормград","차원문: 스톰윈드","Interface\\Icons\\Spell_Arcane_PortalStormWind"}
    rows[11071]={"霜寒刺骨","霜寒刺骨","Frostbite","Erfrierung","Morsure de givre","Mordisquielo","Обморожение","동상","Interface\\Icons\\Spell_Frost_FrostArmor"}
    rows[11095]={"火焰易伤","強化灼燒","Fire Vulnerability","Verbessertes Versengen","Brûlure améliorée","Vulnerabilidad al Fuego","Улучшенный ожог","불태우기 연마","Interface\\Icons\\Spell_Fire_SoulBurn"}
    rows[11103]={"冲击","衝擊","Impact","Einschlag","Impact","Impacto","Сотрясение","충돌","Interface\\Icons\\Spell_Fire_MeteorStorm"}
    rows[11113]={"冲击波","衝擊波","Blast Wave","Druckwelle","Vague explosive","Ola Explosiva","Взрывная волна","화염 폭풍","Interface\\Icons\\Spell_Holy_Excorcism_02"}
    rows[11119]={"点燃","點燃","Ignite","Entzünden","Enflammer","Ignición","Воспламенение","작열","Interface\\Icons\\Spell_Fire_Incinerate"}
    rows[11129]={"燃烧","燃燒","Combustion","Verbrennung","Combustion","Combustión","Возгорание","발화","Interface\\Icons\\Spell_Fire_SealOfFire"}
    rows[11180]={"深冬之寒","深冬之寒","Winter's Chill","Winterkälte","Froid hivernal","Escalofrío Invernal","Зимняя стужа","혹한의 추위","Interface\\Icons\\Spell_Frost_ChillingBlast"}
    rows[11185]={"强化暴风雪","強化暴風雪","Improved Blizzard","Verbesserter Blizzard","Blizzard amélioré","Ventisca Mejorada","Свирепая снежная буря","눈보라 연마","Interface\\Icons\\Spell_Frost_IceStorm"}
    rows[11213]={"奥术专注","秘法專注","Arcane Concentration","Arkane Konzentration","Concentration des arcanes","Concentración Arcana","Чародейская сосредоточенность","신비한 정신집중","Interface\\Icons\\Spell_Shadow_ManaBurn"}
    rows[11255]={"强化法术反制","強化法術反制","Improved Counterspell","Verbesserter Gegenzauber","Contresort amélioré","Contrahechizo Mejorado","Улучшенная Антимагия","마법 차단 연마","Interface\\Icons\\Spell_Frost_IceShock"}
    rows[11366]={"炎爆术","炎爆術","Pyroblast","Pyroschlag","Explosion pyrotechnique","Piroexplosión","Огненная глыба","불덩이 작렬","Interface\\Icons\\Spell_Fire_Fireball02"}
    rows[11416]={"传送门：铁炉堡","傳送門：鐵爐堡","Portal: Ironforge","Portal: Eisenschmiede","Portail : Forgefer","Portal: Forjaz","Портал в Стальгорн","차원문: 아이언포지","Interface\\Icons\\Spell_Arcane_PortalIronForge"}
    rows[11417]={"传送门：奥格瑞玛","傳送門：奧格瑪","Portal: Orgrimmar","Portal: Orgrimmar","Portail : Orgrimmar","Portal: Orgrimmar","Портал в Оргриммар","차원문: 오그리마","Interface\\Icons\\Spell_Arcane_PortalOrgrimmar"}
    rows[11418]={"传送门：幽暗城","傳送門：幽暗城","Portal: Undercity","Portal: Unterstadt","Portail : Fossoyeuse","Portal: Entrañas","Портал в Подгород","차원문: 언더시티","Interface\\Icons\\Spell_Arcane_PortalUnderCity"}
    rows[11419]={"传送门：达纳苏斯","傳送門：達納蘇斯","Portal: Darnassus","Portal: Darnassus","Portail : Darnassus","Portal: Darnassus","Портал в Дарнас","차원문: 다르나서스","Interface\\Icons\\Spell_Arcane_PortalDarnassus"}
    rows[11420]={"传送门：雷霆崖","傳送門：雷霆崖","Portal: Thunder Bluff","Portal: Donnerfels","Portail : Thunder Bluff","Portal: Cima del Trueno","Портал в Громовой Утес","차원문: 썬더 블러프","Interface\\Icons\\Spell_Arcane_PortalThunderBluff"}
    rows[11426]={"寒冰护体","寒冰護體","Ice Barrier","Eisbarriere","Barrière de glace","Barrera de Hielo","Ледяная преграда","얼음 보호막","Interface\\Icons\\Spell_Ice_Lament"}
    rows[11958]={"寒冰屏障","寒冰屏障","Ice Block","Eisblock","Bloc de glace","Bloque de Hielo","Ледяная глыба","얼음 방패","Interface\\Icons\\Spell_Frost_Frost"}
    rows[12042]={"奥术强化","秘法強化","Arcane Power","Arkane Macht","Pouvoir des arcanes","Poder Arcano","Мощь тайной магии","신비의 마법 강화","Interface\\Icons\\Spell_Nature_Lightning"}
    rows[12043]={"气定神闲","氣定神閒","Presence of Mind","Geistesgegenwart","Présence spirituelle","Presencia Mental","Величие разума","냉정","Interface\\Icons\\Spell_Nature_EnchantArmor"}
    rows[12051]={"唤醒","喚醒","Evocation","Hervorrufung","Evocation","Evocación","Прилив сил","환기","Interface\\Icons\\Spell_Nature_Purge"}
    rows[12355]={"冲击","衝擊","Impact","Einschlag","Impact","Impacto","Сотрясение","충돌","Interface\\Icons\\Spell_Fire_MeteorStorm"}
    rows[12472]={"急速冷却","急速冷卻","Cold Snap","Kälteeinbruch","Morsure du froid","Mordedura de Frío","Холодная хватка","한파","Interface\\Icons\\Spell_Frost_WizardMark"}
    rows[12494]={"霜寒刺骨","霜寒刺骨","Frostbite","Erfrierung","Morsure du givre","Mordisquielo","Обморожение","동상","Interface\\Icons\\Spell_Frost_FrostArmor"}
    rows[12536]={"节能施法","節能施法","Clearcasting","Freizaubern","Idées claires","Lanzamiento Libre","Ясность мысли","번뜩임","Interface\\Icons\\Spell_Shadow_ManaBurn"}
    rows[12579]={"深冬之寒","深冬之寒","Winter's Chill","Winterkälte","Froid hivernal","Escalofrío Invernal","Зимняя стужа","혹한의 추위","Interface\\Icons\\Spell_Frost_ChillingBlast"}
    rows[22959]={"火焰易伤","火焰易傷","Fire Vulnerability","Feuerverwundbarkeit","Vulnérabilité au Feu","Vulnerabilidad al Fuego","Уязвимость к огню","화염 저항력 약화","Interface\\Icons\\Spell_Fire_SoulBurn"}
    rows[23028]={"奥术光辉","秘法光輝","Arcane Brilliance","Arkane Brillanz","Illumination des arcanes","Luminosidad Arcana","Чародейская гениальность","신비한 총명함","Interface\\Icons\\Spell_Holy_ArcaneIntellect"}
    rows[28682]={"燃烧","燃燒","Combustion","Verbrennung","Combustion","Combustión","Возгорание","발화","Interface\\Icons\\Spell_Fire_SealOfFire"}
    rows[45407]={"召唤餐桌","","Ritual of Refreshment","Tischlein deck dich","","Ritual de Efervescencia","Ritual of Refreshment","","Interface\\Icons\\INV_Misc_Food_DimSum"}
    rows[49362]={"传送门：斯通纳德","","Portal: Stonard","Portal: Stonard","","Portal: Rocal","Portal: Stonard","","Interface\\Icons\\Spell_Arcane_PortalStonard"}
    rows[49366]={"传送门：塞拉摩","","Portal: Theramore","Portal: Theramore","","Portal: Theramore","Portal: Theramore","","Interface\\Icons\\Spell_Arcane_PortalTheramore"}
    rows[51933]={"奥术涌动","","Arcane Surge","Arkane Woge","","Oleada Arcana","Arcane Surge","","Interface\\Icons\\INV_Enchant_EssenceMysticalLarge"}
    rows[51949]={"奥术溃裂","","Arcane Rupture","Arkanausbruch","","Ruptura Arcana","Arcane Rupture","","Interface\\Icons\\Spell_Arcane_Blast"}
    rows[51991]={"冰柱","","Icicles","Eiszapfen","","Carámbanos","Icicles","","Interface\\Icons\\Spell_Frost_FrostBlast"}
    rows[52618]={"传送门：阿尔萨拉斯","","Portal: Alah'Thalas","Portal: Alah'Thalas","","Portal: Alah'Thalas","Portal: Alah'Thalas","","Interface\\Icons\\spell_portal_alahthalas"}
    rows[12484]={"冰冻","冰凍","Chilled","Kälte","Transi","Enfriado","Окоченение","빙결","Interface\\Icons\\Spell_Frost_IceStorm",6136}
    rows[18469]={"法术反制 - 沉默","法術反制 - 沉默","Counterspell - Silenced","Gegenzauber - zum Schweigen gebracht","Contresort - Silencieux","Contrahechizo - Silenciado","Антимагия - немота","마법 차단 - 침묵","Interface\\Icons\\Spell_Frost_IceShock",11255}
    A.auraInfo[11255]={18469,true,previousKind="buff"}
    A.auraInfo[11185]={12484,true,previousKind="buff"}
    A.auraInfo[120]={120,true,previousKind="buff"}
    A.auraInfo[122]={122,true,previousKind="buff"}
    A.auraInfo[11113]={11113,true,previousKind="buff"}
    A.auraInfo[118]={118,true}
    A.auraInfo[11213]={12536,false}
    A.auraInfo[11119]={11119,true}
    A.auraInfo[11071]={12494,true}
    A.auraInfo[11180]={12579,true}
    A.auraInfo[11095]={22959,true}
    A.auraInfo[11103]={12355,true}
    A.auraInfo[6136]={6136,true}
    A.auraInfo[116]={116,true}
    A.auraInfo[133]={133,true}
    A.auraInfo[11366]={11366,true}
    links[1459]={23028}
    A.catalog={{2136,120,11113,12043,12042,11129},{1953,122,2139,543,6143,11426,11958,12051,12472},{118,28682,11213,11119,11071,11180,11095},{1459,604,1008}}
    A.extra={10059,11416,11417,11418,11419,11420,45407,49362,49366,51933,51949,51991,52618}
    A.hiddenBuffs={11255,11103,11185,6136,11958,12043,12042,116,120,122,6143,11426,133,11366,543,11113,168,7302,1459,604,1008,6117,1463}
    A.defaultTeamHidden={[1459]=true,[604]=true,[1008]=true}
end
if class=="WARLOCK" then
    rows[132]={"侦测次级隐形","偵測隱形","Detect Lesser Invisibility","Geringe Unsichtbarkeit entdecken","Détection de l'invisibilité","Detectar Invisibilidad Inferior","Обнаружение простой невидимости","투명체 감지","Interface\\Icons\\Spell_Shadow_DetectLesserInvisibility"}
    rows[172]={"腐蚀术","腐蝕術","Corruption","Verderbnis","Corruption","Corrupción","Порча","부패","Interface\\Icons\\Spell_Shadow_AbominationExplosion"}
    rows[348]={"献祭","獻祭","Immolate","Feuerbrand","Immolation","Inmolar","Жертвенный огонь","제물","Interface\\Icons\\Spell_Fire_Immolation"}
    rows[603]={"厄运诅咒","末日災厄","Curse of Doom","Fluch der Verdammnis","Plaie funeste","Maldición de Fatalidad","Проклятие рока","운명의 파멸","Interface\\Icons\\Spell_Shadow_AuraOfDarkness"}
    rows[687]={"魔甲术","惡魔皮膚","Demon Armor","Dämonenrüstung","Peau de démon","Armadura Demoníaca","Шкура демона","악마의 피부","Interface\\Icons\\Spell_Shadow_RagingScream"}
    rows[693]={"制造初级灵魂石","製造靈魂石","Create Soulstone (Minor)","Seelenstein herstellen (schwach)","Création de pierre d'âme","Crear Piedra de Alma (Menor)","Создание камня души (крошечного)","영혼석 창조","Interface\\Icons\\Spell_Shadow_SoulGem"}
    rows[702]={"虚弱诅咒","虛弱詛咒","Curse of Weakness","Fluch der Schwäche","Malédiction de faiblesse","Maldición de Debilidad","Проклятие слабости","무력화 저주","Interface\\Icons\\Spell_Shadow_CurseOfMannoroth"}
    rows[704]={"鲁莽诅咒","魯莽詛咒","Curse of Recklessness","Fluch der Tollkühnheit","Malédiction de témérité","Maldición de Temeridad","Проклятие безрассудства","무모함의 저주","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
    rows[706]={"魔甲术","魔甲術","Demon Armor","Dämonenrüstung","Armure démoniaque","Armadura Demoníaca","Демонический доспех","악마의 갑옷","Interface\\Icons\\Spell_Shadow_RagingScream"}
    rows[710]={"放逐术","放逐術","Banish","Verbannen","Bannir","Desterrar","Изгнание","추방","Interface\\Icons\\Spell_Shadow_Cripple"}
    rows[980]={"痛苦诅咒","痛苦災厄","Curse of Agony","Fluch der Pein","Plaie d'agonie","Maldición de Agonía","Проклятие агонии","고통의 파멸","Interface\\Icons\\Spell_Shadow_CurseOfSargeras"}
    rows[1098]={"奴役恶魔","制伏惡魔","Enslave Demon","Dämonensklave","Subjugation de démon","Subyugar Demonio","Порабощение демона","악마 예속","Interface\\Icons\\Spell_Shadow_EnslaveDemon"}
    rows[1122]={"地狱火","地獄火","Inferno","Inferno","Inferno","Inferno","Инфернал","불지옥","Interface\\Icons\\Spell_Shadow_SummonInfernal"}
    rows[1714]={"语言诅咒","語言詛咒","Curse of Tongues","Fluch der Sprachen","Malédiction des langages","Maldición de las Lenguas","Проклятие косноязычия","언어의 저주","Interface\\Icons\\Spell_Shadow_CurseOfTounges"}
    rows[5484]={"恐惧嚎叫","恐懼嚎叫","Howl of Terror","Schreckensgeheul","Hurlement de terreur","Aullido de Terror","Вой ужаса","공포의 울부짖음","Interface\\Icons\\Spell_Shadow_DeathScream"}
    rows[5782]={"恐惧术","恐懼術","Fear","Furcht","Peur","Miedo","Страх","공포","Interface\\Icons\\Spell_Shadow_Possession"}
    rows[6229]={"防护暗影结界","防護暗影結界","Shadow Ward","Schattenzauberschutz","Gardien de l'ombre","Resguardo Contra las Sombras","Защита от темной магии","암흑계 수호","Interface\\Icons\\Spell_Shadow_AntiShadow"}
    rows[6353]={"灵魂之火","靈魂之火","Soul Fire","Seelenfeuer","Feu de l'âme","Fuego de Alma","Ожог души","영혼의 불꽃","Interface\\Icons\\Spell_Fire_Fireball02"}
    rows[6789]={"死亡缠绕","死亡纏繞","Death Coil","Todesmantel","Voile mortel","Espiral de la Muerte","Лик смерти","죽음의 고리","Interface\\Icons\\Spell_Shadow_DeathCoil"}
    rows[7658]={"鲁莽诅咒","魯莽詛咒","Curse of Recklessness","Fluch der Tollkühnheit","Malédiction de témérité","Maldición de Temeridad","Проклятие безрассудства","무모함의 저주","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
    rows[7659]={"鲁莽诅咒","魯莽詛咒","Curse of Recklessness","Fluch der Tollkühnheit","Malédiction de témérité","Maldición de Temeridad","Проклятие безрассудства","무모함의 저주","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
    rows[11717]={"鲁莽诅咒","魯莽詛咒","Curse of Recklessness","Fluch der Tollkühnheit","Malédiction de témérité","Maldición de Temeridad","Проклятие безрассудства","무모함의 저주","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
    rows[11719]={"语言诅咒","語言詛咒","Curse of Tongues","Fluch der Sprachen","Malédiction des langages","Maldición de las Lenguas","Проклятие косноязычия","언어의 저주","Interface\\Icons\\Spell_Shadow_CurseOfTounges"}
    rows[17793]={"暗影易伤","強化暗影箭","Shadow Vulnerability","Schattenverwundbarkeit","Trait de l'ombre amélioré","Vulnerabilidad a las Sombras","Улучшенная стрела Тьмы","어둠의 화살 연마","Interface\\Icons\\Spell_Shadow_ShadowBolt"}
    rows[17794]={"暗影易伤","暗影易傷","Shadow Vulnerability","Schattenverwundbarkeit","Vulnérabilité à l'Ombre","Vulnerabilidad a las Sombras","Уязвимость к Тьме","암흑 저항력 약화","Interface\\Icons\\Spell_Shadow_ShadowBolt"}
    rows[17877]={"暗影灼烧","暗影灼燒","Shadowburn","Schattenbrand","Brûlure de l'ombre","Quemadura de las Sombras","Ожог Тьмы","어둠의 연소","Interface\\Icons\\Spell_Shadow_ScourgeBuild"}
    rows[17941]={"暗影冥思","暗影冥思","Shadow Trance","Schattentrance","Transe de l'ombre","Trance de las Sombras","Теневой транс","어둠의 무아지경","Interface\\Icons\\Spell_Shadow_Twilight"}
    rows[17962]={"燃烧","焚燒","Conflagrate","Feuersbrunst","Conflagration","Conflagrar","Поджигание","점화","Interface\\Icons\\Spell_Fire_Fireball"}
    rows[18094]={"夜幕","夜幕","Nightfall","Einbruch der Nacht","Crépuscule","Ocaso","Сумерки","일몰","Interface\\Icons\\Spell_Shadow_Twilight"}
    rows[18118]={"清算","清算","Aftermath","Nachwirkung","Conséquences","Secuelas","Последствия","재앙의 여파","Interface\\Icons\\Spell_Fire_Fire"}
    rows[18119]={"清算","清算","Aftermath","Nachwirkung","Conséquences","Secuelas","Последствия","재앙의 여파","Interface\\Icons\\Spell_Fire_Fire"}
    rows[18223]={"疲劳诅咒","疲勞詛咒","Curse of Exhaustion","Fluch der Erschöpfung","Malédiction de fatigue","Maldición de Agotamiento","Проклятие изнеможения","피로의 저주","Interface\\Icons\\Spell_Shadow_GrimWard"}
    rows[18265]={"生命虹吸","生命虹吸","Siphon Life","Lebensentzug","Siphon de vie","Succionar Vida","Вытягивание жизни","생명력 착취","Interface\\Icons\\Spell_Shadow_Requiem"}
    rows[18288]={"诅咒增幅","詛咒增幅","[Deprecated] Amplify Curse","Fluch verstärken","Malédiction amplifiée","[Deprecated] Amplify Curse","Усиление проклятия","저주 증폭","Interface\\Icons\\Spell_Shadow_Contagion"}
    rows[18540]={"末日仪式","末日儀式","Ritual of Doom","Ritual der Verdammnis","Rituel de malédiction","Ritual de Fatalidad","Ритуал Рока","파멸의 의식","Interface\\Icons\\warlock_summon_doomguard"}
    rows[18708]={"恶魔支配","惡魔支配","Fel Domination","Teufelsbeherrschung","Domination corrompue","Dominación Vil","Господство Скверны","마의 지배","Interface\\Icons\\Spell_Nature_RemoveCurse"}
    rows[18788]={"恶魔牺牲","惡魔犧牲","Demonic Sacrifice","Dämonische Opferung","Sacrifice démoniaque","Sacrificio Demoníaco","Демоническое жертвоприношение","악마의 제물","Interface\\Icons\\Spell_Shadow_PsychicScream"}
    rows[18930]={"燃烧","焚燒","Conflagrate","Feuersbrunst","Conflagration","Conflagrar","Поджигание","점화","Interface\\Icons\\Spell_Fire_Fireball"}
    rows[18931]={"燃烧","焚燒","Conflagrate","Feuersbrunst","Conflagration","Conflagrar","Поджигание","점화","Interface\\Icons\\Spell_Fire_Fireball"}
    rows[18932]={"燃烧","焚燒","Conflagrate","Feuersbrunst","Conflagration","Conflagrar","Поджигание","점화","Interface\\Icons\\Spell_Fire_Fireball"}
    rows[19028]={"灵魂链接","靈魂鏈結","Soul Link","Seelenverbindung","Lien spirituel","Enlace de Alma","Связка души","영혼의 고리","Interface\\Icons\\Spell_Shadow_GatherShadows"}
    rows[45908]={"恶魔之门","","Demon Gate","Dämonentor","","Puerta Demoníaca","Demon Gate","","Interface\\Icons\\Spell_Shadow_SummonFelGuard"}
    rows[45909]={"恶魔强化","","Demonic Empowerment","Dämonische Ermächtigung","","Potenciación Demoníaca","Demonic Empowerment","","Interface\\Icons\\Ability_Warlock_DemonicEmpowerment"}
    rows[45920]={"灵魂仪式","","Ritual of Souls","Ritual der Seelen","","Ritual de Almas","Ritual of Souls","","Interface\\Icons\\INV_Misc_ShadowEgg"}
    rows[51714]={"超越之力","","Power Overwhelming","Macht überwältigend","","Poder Sobrecogedor","Power Overwhelming","","Interface\\Icons\\ability_warlock_power_overwhelming"}
    rows[52550]={"暗影收割","","Dark Harvest","Dunkle Ernte","","Cosecha Oscura","Dark Harvest","","Interface\\Icons\\Spell_Shadow_SoulLeech"}
    rows[18789]={"燃烧之愿","燃燒之願","Burning Wish","Brennender Wunsch","Souhait ardent","Deseo Ardiente","Горящее желание","불타는 소원",rows[18788][9],18788}
    rows[18790]={"恶魔耐力","惡魔耐力","Fel Stamina","Teufelsausdauer","Endurance corrompue","Aguante Vil","Выносливость скверны","마의 체력",rows[18788][9],18788}
    rows[18791]={"暗影之触","暗影之觸","Touch of Shadow","Berührung des Schattens","Toucher de l'ombre","Toque de las Sombras","Прикосновение Тени","어둠의 손길",rows[18788][9],18788}
    rows[18792]={"恶魔能量","惡魔能量","Fel Energy","Teufelsenergie","Energie corrompue","Energía Vil","Энергия Скверны","마의 에너지",rows[18788][9],18788}
    A.auraInfo[18788]={18788,false,linked={18789,18790,18791,18792}}
    A.auraInfo[5484]={5484,true,previousKind="buff"}
    A.auraInfo[980]={980,true}
    A.auraInfo[18223]={18223,true}
    A.auraInfo[704]={704,true}
    A.auraInfo[1714]={1714,true}
    A.auraInfo[702]={702,true}
    A.auraInfo[18094]={17941,false}
    A.auraInfo[17793]={17794,true}
    A.auraInfo[18119]={18118,true}
    A.auraInfo[172]={172,true}
    A.auraInfo[5782]={5782,true}
    A.auraInfo[6789]={6789,true}
    A.auraInfo[18265]={18265,true}
    A.auraInfo[348]={348,true}
    A.auraInfo[17877]={17877,true}
    A.auraInfo[710]={710,true}
    A.auraInfo[1098]={1098,true}
    A.auraInfo[603]={603,true}
    A.catalog={{980,172,18265,348,17962,17877,6353,11719,7659,18223,702},{5484,6789,6229,18288,18708,693},{18094,17793,5782,6789},{}}
    A.extra={603,1122,45909,18540,45908,45920,51714,52550}
    A.hiddenBuffs={980,18223,704,1714,702,18288,18119,18788,19028,172,5484,18265,348,17877,710,687,132,6229,1098,603,18708}
    A.defaultTeamHidden={}
end
if class=="DRUID" then
    rows[99]={"挫志咆哮","挫志咆哮","Demoralizing Roar","Demoralisierendes Gebrüll","Rugissement démoralisant","Rugido Desmoralizador","Деморализующий рев","위협의 포효","Interface\\Icons\\Ability_Druid_DemoralizingRoar"}
    rows[339]={"纠缠根须","糾纏根鬚","Entangling Roots","Wucherwurzeln","Sarments","Raíces Enredadoras","Гнев деревьев","휘감는 뿌리","Interface\\Icons\\Spell_Nature_StrangleVines"}
    rows[467]={"荆棘术","荊棘術","Thorns","Dornen","Epines","Espinas","Шипы","가시","Interface\\Icons\\Spell_Nature_Thorns"}
    rows[740]={"宁静","寧靜","Tranquility","Gelassenheit","Tranquillité","Tranquilidad","Спокойствие","평온","Interface\\Icons\\Spell_Nature_Tranquility"}
    rows[768]={"猎豹形态","獵豹形態","Cat Form","Katzengestalt","Forme de félin","Forma Felina","Облик кошки","표범 변신","Interface\\Icons\\Ability_Druid_CatForm"}
    rows[770]={"精灵之火","精靈之火","Faerie Fire","Feenfeuer","Lucioles","Fuego Feérico","Волшебный огонь","요정의 불꽃","Interface\\Icons\\Spell_Nature_FaerieFire"}
    rows[774]={"回春术","回春術","Rejuvenation","Verjüngung","Récupération","Rejuvenecimiento","Омоложение","회복","Interface\\Icons\\Spell_Nature_Rejuvenation"}
    rows[783]={"旅行形态","旅行形態","Travel Form","Reisegestalt","Forme de voyage","Forma de Viaje","Походный облик","날쌘 동물 변신","Interface\\Icons\\Ability_Druid_TravelForm"}
    rows[1066]={"水栖形态","水棲形態","Aquatic Form","Wassergestalt","Forme aquatique","Forma Acuática","Водный облик","수중 생물 변신","Interface\\Icons\\Ability_Druid_AquaticForm"}
    rows[1079]={"撕扯","撕扯","Rip","Zerfetzen","Déchirure","Destripar","Разорвать","도려내기","Interface\\Icons\\Ability_GhoulFrenzy"}
    rows[1126]={"野性印记","野性印記","Mark of the Wild","Mal der Wildnis","Marque du fauve","Marca de lo Salvaje","Знак дикой природы","야생의 징표","Interface\\Icons\\Spell_Nature_Regeneration"}
    rows[1822]={"扫击","掃擊","Rake","Krallenhieb","Griffure","Arañazo","Глубокая рана","갈퀴 발톱","Interface\\Icons\\Ability_Druid_Disembowel"}
    rows[1850]={"急奔","急奔","Dash","Spurt","Célérité","Carrerilla","Порыв","질주","Interface\\Icons\\Ability_Druid_Dash"}
    rows[2637]={"休眠","休眠","Hibernate","Winterschlaf","Hibernation","Hibernar","Спячка","겨울잠","Interface\\Icons\\Spell_Nature_Sleep"}
    rows[2893]={"驱毒术","驅毒術","Abolish Poison","Vergiftung aufheben","Abolir le poison","Suprimir Veneno","Устранение яда","독 해제","Interface\\Icons\\Spell_Nature_NullifyPoison_02"}
    rows[2908]={"安抚动物","安撫動物","Soothe Animal","Tier besänftigen","Apaiser les animaux","Calmar Animal","Умиротворение животного","동물 달래기","Interface\\Icons\\Ability_Hunter_BeastSoothe"}
    rows[5209]={"挑战咆哮","挑戰咆哮","Challenging Roar","Herausforderndes Gebrüll","Rugissement provocateur","Rugido Desafiante","Вызывающий рев","도전의 포효","Interface\\Icons\\Ability_Druid_ChallangingRoar"}
    rows[5211]={"重击","重擊","Bash","Hieb","Sonner","Golpetazo","Оглушить","강타","Interface\\Icons\\Ability_Druid_Bash"}
    rows[5215]={"潜行","潛行","Prowl","Schleichen","Rôder","Acechar","Крадущийся зверь","숨기","Interface\\Icons\\Ability_Ambush"}
    rows[5229]={"狂怒","狂怒","Enrage","Wutanfall","Enrager","Enfurecer","Исступление","분노","Interface\\Icons\\Ability_Druid_Enrage"}
    rows[5487]={"熊形态","熊形態","Bear Form","Bärengestalt","Forme d’ours","Forma de Oso","Облик медведя","곰 변신","Interface\\Icons\\Ability_Racial_BearForm"}
    rows[5570]={"虫群","蟲群","Insect Swarm","Insektenschwarm","Essaim d'insectes","Enjambre de Insectos","Рой насекомых","곤충 떼","Interface\\Icons\\Spell_Nature_InsectSwarm"}
    rows[6795]={"低吼","低吼","Growl","Knurren","Grondement","Bramido","Рык","포효","Interface\\Icons\\Ability_Physical_Taunt"}
    rows[6807]={"槌击","槌擊","Maul","Zermalmen","Mutiler","Magullar","Трепка","후려치기","Interface\\Icons\\Ability_Druid_Maul"}
    rows[8921]={"月火术","月火術","Moonfire","Mondfeuer","Eclat lunaire","Fuego Lunar","Лунный огонь","달빛섬광","Interface\\Icons\\Spell_Nature_StarFall"}
    rows[8936]={"愈合","癒合","Regrowth","Nachwachsen","Rétablissement","Recrecimiento","Восстановление","재생","Interface\\Icons\\Spell_Nature_ResistNature"}
    rows[8998]={"畏缩","畏縮","Cower","Ducken","Dérobade","Agazapar","Попятиться","웅크리기","Interface\\Icons\\Ability_Druid_Cower"}
    rows[9634]={"巨熊形态","巨熊形態","Dire Bear Form","Terrorbärengestalt","Forme d’ours redoutable","Forma de Oso Temible","Облик лютого медведя","광포한 곰 변신","Interface\\Icons\\Ability_Racial_BearForm"}
    rows[9827]={"突袭","突襲","Pounce","Anspringen","Traquenard","Abalanzarse","Наскок","암습","Interface\\Icons\\Ability_Druid_SupriseAttack"}
    rows[16689]={"自然之握","自然之握","Nature's Grasp","Griff der Natur","Emprise de la nature","Trabazón con la Naturaleza","Хватка природы","자연의 손아귀","Interface\\Icons\\Spell_Nature_NaturesWrath"}
    rows[16850]={"强化星火术","強化星火術","Improved Starfire","Verbessertes Sternenfeuer","Feu stellaire amélioré","Fuego Estelar Mejorado","Улучшенный звездный огонь","별빛섬광 연마","Interface\\Icons\\Spell_Arcane_StarFire"}
    rows[16857]={"精灵之火（野性）","","Faerie Fire (Feral)","Feenfeuer (Tiergestalt)","","Fuego Feérico (Feral)","Волшебный огонь (зверь)","","Interface\\Icons\\Spell_Nature_FaerieFire"}
    rows[16864]={"清晰预兆","清晰預兆","Omen of Clarity","Omen der Klarsicht","Augure de clarté","Augurio de Claridad","Знамение ясности","청명의 전조","Interface\\Icons\\Spell_Nature_CrystalBall"}
    rows[16870]={"节能施法","節能施法","Clearcasting","Freizaubern","Idées claires","Lanzamiento Libre","Ясность мысли","번뜩임","Interface\\Icons\\Spell_Shadow_ManaBurn"}
    rows[16880]={"自然之赐","自然之賜","Nature's Grace","Anmut der Natur","Grâce de la nature","Gracia de la Naturaleza","Благоволение природы","자연의 은혜","Interface\\Icons\\Spell_Nature_NaturesBlessing"}
    rows[16886]={"自然之赐","自然之賜","Nature's Grace","Anmut der Natur","Grâce de la nature","Gracia de la Naturaleza","Благоволение природы","자연의 은혜","Interface\\Icons\\Spell_Nature_NaturesBlessing"}
    rows[16914]={"飓风","颶風","Hurricane","Hurrikan","Ouragan","Huracán","Гроза","허리케인","Interface\\Icons\\Spell_Nature_Cyclone"}
    rows[16922]={"星火昏迷","星火昏迷","Starfire Stun","Sternenfeuerbetäubung","Feu stellaire étourdissant","Fuego Estelar","Звездный огонь - оглушение","별빛섬광 기절","Interface\\Icons\\Spell_Arcane_StarFire"}
    rows[16979]={"野性冲锋","野性衝鋒（熊形態）","Feral Charge","Wilde Attacke","Charge farouche (ours)","Carga Feral","Звериная атака","야성의 돌진 (곰)","Interface\\Icons\\Ability_Hunter_Pet_Bear"}
    rows[17007]={"兽群领袖","獸群領袖","Leader of the Pack","Rudelführer","Chef de la meute","Líder de la Manada","Вожак стаи","무리의 우두머리","Interface\\Icons\\Spell_Nature_UnyeildingStamina"}
    rows[17116]={"自然迅捷","自然迅捷","Nature's Swiftness","Schnelligkeit der Natur","Rapidité de la nature","Presteza de la Naturaleza","Природная стремительность","자연의 신속함","Interface\\Icons\\Spell_Nature_RavenForm"}
    rows[18562]={"迅捷治愈","迅癒","Swiftmend","Rasche Heilung","Prompte guérison","Alivio Presto","Быстрое восстановление","신속한 치유","Interface\\Icons\\INV_Relics_IdolofRejuvenation"}
    rows[19675]={"野性冲锋效果","野性衝鋒","Feral Charge Effect","Wilde Attacke","Charge farouche","Efecto de Carga Feral","Звериная атака - эффект","야성의 돌진","Interface\\Icons\\Ability_Hunter_Pet_Bear"}
    rows[20484]={"复生","復生","Rebirth","Wiedergeburt","Renaissance","Renacer","Возрождение","환생","Interface\\Icons\\Spell_Nature_Reincarnation"}
    rows[21849]={"野性赐福","野性賜福","Gift of the Wild","Gabe der Wildnis","Don du fauve","Don de lo Salvaje","Дар дикой природы","야생의 선물","Interface\\Icons\\Spell_Nature_Regeneration"}
    rows[21850]={"野性赐福","野性賜福","Gift of the Wild","Gabe der Wildnis","Don du fauve","Don de lo Salvaje","Дар дикой природы","야생의 선물","Interface\\Icons\\Spell_Nature_Regeneration"}
    rows[22570]={"割碎","","Mangle","Fleddern","","Destrozar","Калечение","","Interface\\Icons\\Ability_Druid_Mangle.tga"}
    rows[22812]={"树皮术","樹皮術","Barkskin","Baumrinde","Ecorce","Piel de Corteza","Дубовая кожа","나무 껍질","Interface\\Icons\\Spell_Nature_StoneClawTotem"}
    rows[22842]={"狂暴回复","狂暴回復","Frenzied Regeneration","Rasende Regeneration","Régénération frénétique","Regeneración Frenética","Неистовое восстановление","광포한 재생력","Interface\\Icons\\Ability_BullRush"}
    rows[24858]={"枭兽形态","梟獸形態","Moonkin Form","Moonkingestalt","Forme de sélénien","Forma de Lechúcico Lunar","Облик лунного совуха","달빛야수 변신","Interface\\Icons\\Spell_Nature_ForceOfNature"}
    rows[24907]={"枭兽光环","梟獸光環","Moonkin Aura","Aura des Moonkin","Aura de sélénien","Aura de Lechúcico Lunar","Аура лунного совуха","달빛야수 오라","Interface\\Icons\\Spell_Nature_MoonGlow"}
    rows[29166]={"激活","啟動","Innervate","Anregen","Innervation","Estimular","Озарение","정신 자극","Interface\\Icons\\Spell_Nature_Lightning"}
    rows[45708]={"狂暴","","Berserk","Berserker","","Rabia","Berserk","","Interface\\Icons\\Ability_Druid_Berserk"}
    rows[45736]={"野蛮撕咬","","Savage Bite","Wilder Biss","","Mordedura Salvaje","Savage Bite","","Interface\\Icons\\Ability_Racial_Cannibalize"}
    rows[45742]={"飓风术","","Cyclone","Wirbelsturm","","Ciclón","Cyclone","","Interface\\Icons\\Spell_Nature_EarthBind"}
    rows[51401]={"树皮术（野性）","","Barkskin (Feral)","Baumrinde (Wildheit)","","Piel de Corteza (Feral)","Barkskin (Feral)","","Interface\\Icons\\Spell_Nature_StoneClawTotem"}
    A.auraInfo[99]={99,true,previousKind="buff"}
    A.auraInfo[5209]={5209,true,previousKind="buff"}
    A.auraInfo[16864]={16870,false}
    A.auraInfo[16880]={16886,false}
    A.auraInfo[8921]={8921,true}
    A.auraInfo[5570]={5570,true}
    A.auraInfo[770]={770,true}
    A.auraInfo[339]={339,true}
    A.auraInfo[16850]={16922,true}
    A.auraInfo[2637]={2637,true}
    A.auraInfo[2908]={2908,true}
    A.auraInfo[1822]={1822,true}
    A.auraInfo[1079]={1079,true}
    A.auraInfo[9827]={9827,true}
    A.auraInfo[6795]={6795,true}
    A.auraInfo[16979]={19675,true}
    A.auraInfo[5211]={5211,true}
    links[1126]={21849}
    A.catalog={{8921,5570,770,1822,1079,6807,18562},{16979,1850,5211,6795,5209,5229,22812,22842,17116,740,29166,20484},{16864,16880,339},{1126,467,774,740,8936,29166,2893}}
    A.extra={8998,16689,16914,16857,22570,5215,45708,45736,45742,51401}
    A.hiddenBuffs={8921,5570,770,16850,2637,2908,22812,16689,5215,1822,1079,9827,22842,99,6795,5209,5229,16979,5211,1850,2893,1126,467,774,8936,740,17116,29166,9634,5487,768,1066,783,24858,17007,24907}
    A.defaultTeamHidden={[1126]=true,[467]=true,[2893]=true}
end
A.conditional={}
rows[7744]={"亡灵意志","亡靈意志","Will of the Forsaken","Wille der Verlassenen","Volonté des Réprouvés","Voluntad de los Renegados","Воля Отрекшихся","포세이큰의 의지","Interface\\Icons\\Spell_Shadow_RaiseDead"}
table.insert(A.conditional,{200168,7744,1})
rows[20577]={"食尸","食屍","Cannibalize","Kannibalismus","Cannibalisme","Canibalismo","Каннибализм","시체먹기","Interface\\Icons\\Ability_Racial_Cannibalize"}
table.insert(A.conditional,{200169,20577,1})
rows[20572]={"血性狂怒","血性狂暴","Blood Fury","Kochendes Blut","Fureur sanguinaire","Furia Sangrienta","Кровавое неистовство","피의 격노","Interface\\Icons\\Racial_Orc_BerserkerStrength"}
table.insert(A.conditional,{200170,20572,1})
rows[20549]={"战争践踏","戰爭踐踏","War Stomp","Kriegsdonner","Choc martial","Pisotón de Guerra","Громовая поступь","전투 발구르기","Interface\\Icons\\Ability_WarStomp"}
table.insert(A.conditional,{200173,20549,1})
rows[20549]={"战争践踏","戰爭踐踏","War Stomp","Kriegsdonner","Choc martial","Pisotón de Guerra","Громовая поступь","전투 발구르기","Interface\\Icons\\Ability_WarStomp"}
table.insert(A.conditional,{200175,20549,2})
A.auraInfo[20549]={20549,true,previousKind="buff"}
rows[20554]={"狂暴","狂暴","Berserking","Berserker","Berserker","Rabiar","Берсерк","광폭화","Interface\\Icons\\Racial_Troll_Berserk"}
table.insert(A.conditional,{200176,20554,1})
rows[20554]={"狂暴","狂暴","Berserking","Berserker","Berserker","Rabiar","Берсерк","광폭화","Interface\\Icons\\Racial_Troll_Berserk"}
table.insert(A.conditional,{200177,20554,2})
rows[20577]={"食尸","食屍","Cannibalize","Kannibalismus","Cannibalisme","Canibalismo","Каннибализм","시체먹기","Interface\\Icons\\Ability_Racial_Cannibalize"}
table.insert(A.conditional,{200180,20577,2})
rows[20600]={"感知","感知","Perception","Wachsamkeit","Perception","Percepción","Внимательность","인지력","Interface\\Icons\\Spell_Nature_Sleep"}
table.insert(A.conditional,{200185,20600,1})
rows[20600]={"感知","感知","Perception","Wachsamkeit","Perception","Percepción","Внимательность","인지력","Interface\\Icons\\Spell_Nature_Sleep"}
table.insert(A.conditional,{200186,20600,2})
rows[20594]={"石像形态","石像形態","Stoneform","Steingestalt","Forme de pierre","Forma de Piedra","Каменная форма","석화","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
table.insert(A.conditional,{200188,20594,1})
rows[20594]={"石像形态","石像形態","Stoneform","Steingestalt","Forme de pierre","Forma de Piedra","Каменная форма","석화","Interface\\Icons\\Spell_Shadow_UnholyStrength"}
table.insert(A.conditional,{200189,20594,2})
rows[20580]={"影遁","影遁","Shadowmeld","Schattenhaftigkeit","Camouflage dans l'ombre","Fusión de las Sombras","Слиться с тенью","그림자 숨기","Interface\\Icons\\Ability_Ambush"}
table.insert(A.conditional,{200192,20580,1})
rows[20580]={"影遁","影遁","Shadowmeld","Schattenhaftigkeit","Camouflage dans l'ombre","Fusión de las Sombras","Слиться с тенью","그림자 숨기","Interface\\Icons\\Ability_Ambush"}
table.insert(A.conditional,{200193,20580,2})
rows[20589]={"逃命专家","逃命專家","Escape Artist","Entfesselungskünstler","Maître de l'évasion","Artista del Escape","Мастер побега","탈출의 명수","Interface\\Icons\\Ability_Rogue_Trip"}
table.insert(A.conditional,{200194,20589,1})
rows[20589]={"逃命专家","逃命專家","Escape Artist","Entfesselungskünstler","Maître de l'évasion","Artista del Escape","Мастер побега","탈출의 명수","Interface\\Icons\\Ability_Rogue_Trip"}
table.insert(A.conditional,{200195,20589,2})
if class=="PRIEST" then
rows[2651]={"艾露恩的赐福","伊露恩的賜福","Elune's Grace","Elunes Anmut","Grâce d'Elune","Gracia de Elune","Благодать Элуны","엘룬의 은총","Interface\\Icons\\Spell_Holy_ElunesGrace"}
table.insert(A.conditional,{200208,2651,2})
end
if class=="PRIEST" then
rows[13896]={"回馈","回饋","Feedback","Rückkopplung","Réaction","Rebote","Ответная реакция","역순환","Interface\\Icons\\Spell_Shadow_RitualOfSacrifice"}
table.insert(A.conditional,{200209,13896,2})
end
if class=="PRIEST" then
rows[18137]={"暗影守卫","暗影守衛","Shadowguard","Schattenschild","Garde de l'ombre","Guardia de las Sombras","Страж Тьмы","어둠의 수호","Interface\\Icons\\Spell_Nature_LightningShield"}
table.insert(A.conditional,{200210,18137,2})
end
if class=="PRIEST" then
rows[9035]={"虚弱妖术","虛弱妖術","Hex of Weakness","Verhexung der Schwäche","Maléfice de faiblesse","Maleficio de Debilidad","Обессиливающий сглаз","약화의 사술","Interface\\Icons\\Spell_Shadow_FingerOfDeath"}
table.insert(A.conditional,{200211,9035,2})
A.auraInfo[9035]={9035,true,previousKind="buff"}
end
if class=="PRIEST" then
rows[2652]={"虚弱之触","虛弱之觸","Touch of Weakness","Berührung der Schwäche","Toucher de faiblesse","Toque de Debilidad","Прикосновение слабости","무력의 손길","Interface\\Icons\\Spell_Shadow_DeadofNight"}
table.insert(A.conditional,{200213,2652,2})
end
if class=="PRIEST" then
rows[13896]={"回馈","回饋","Feedback","Rückkopplung","Réaction","Rebote","Ответная реакция","역순환","Interface\\Icons\\Spell_Shadow_RitualOfSacrifice"}
table.insert(A.conditional,{200369,13896,1})
end
if class=="PRIEST" then
rows[2651]={"艾露恩的赐福","伊露恩的賜福","Elune's Grace","Elunes Anmut","Grâce d'Elune","Gracia de Elune","Благодать Элуны","엘룬의 은총","Interface\\Icons\\Spell_Holy_ElunesGrace"}
table.insert(A.conditional,{200370,2651,1})
end
if class=="PRIEST" then
rows[13908]={"绝望祷言","絕望禱言","Desperate Prayer","Verzweifeltes Gebet","Prière du désespoir","Rezo Desesperado","Молитва отчаяния","구원의 기도","Interface\\Icons\\Spell_Holy_Restoration"}
table.insert(A.conditional,{200373,13908,1})
end
if class=="PRIEST" then
rows[10797]={"星辰碎片","星辰碎片","Starshards","Sternensplitter","Eclats stellaires","Fragmentos Estelares","Звездные осколки","별조각","Interface\\Icons\\Spell_Arcane_StarFire"}
table.insert(A.conditional,{200523,10797,0})
end
A.spells,A.teamLinks,A.voiceIDs={},{},{}
for id,row in pairs(rows) do
    local name=row[col]
    A.spells[id]={icon=row[9],name=name~="" and name or nil}
    if name~="" then A.voiceIDs[name]=row[10] or id end
end
for id,others in pairs(links) do
    local parent=A.spells[id].name
    if parent then
        for _,other in ipairs(others) do
            local child=A.spells[other].name
            if child then A.teamLinks[child]=parent end
        end
    end
end
if GetLocale()=="zhCN" then
    if A.voiceIDs["猛击"] then A.voiceIDs["猛击"]=1464 end
    if A.voiceIDs["血性狂暴"] then A.voiceIDs["血性狂暴"]=2687 end
    if A.voiceIDs["破胆怒吼"] then A.voiceIDs["破胆怒吼"]=5246 end
    if A.voiceIDs["复仇"] then A.voiceIDs["复仇"]=6572 end
    if A.voiceIDs["强化断筋"] then A.voiceIDs["强化断筋"]=12289 end
    if A.voiceIDs["狂怒"] then A.voiceIDs["狂怒"]=12317 end
    if A.voiceIDs["乱舞"] then A.voiceIDs["乱舞"]=12319 end
    if A.voiceIDs["血之狂热"] then A.voiceIDs["血之狂热"]=16487 end
    if A.voiceIDs["嗜血"] then A.voiceIDs["嗜血"]=23881 end
    if A.voiceIDs["辩护"] then A.voiceIDs["辩护"]=67 end
    if A.voiceIDs["超度亡灵"] then A.voiceIDs["超度亡灵"]=2878 end
    if A.voiceIDs["盾牌壁垒"] then A.voiceIDs["盾牌壁垒"]=20127 end
    if A.voiceIDs["正义圣印"] then A.voiceIDs["正义圣印"]=20154 end
    if A.voiceIDs["十字军圣印"] then A.voiceIDs["十字军圣印"]=20162 end
    if A.voiceIDs["光明圣印"] then A.voiceIDs["光明圣印"]=20165 end
    if A.voiceIDs["智慧圣印"] then A.voiceIDs["智慧圣印"]=20166 end
    if A.voiceIDs["清算"] then A.voiceIDs["清算"]=20177 end
    if A.voiceIDs["命令圣印"] then A.voiceIDs["命令圣印"]=20375 end
    if A.voiceIDs["神圣震击"] then A.voiceIDs["神圣震击"]=20473 end
    if A.voiceIDs["强效力量祝福"] then A.voiceIDs["强效力量祝福"]=25782 end
    if A.voiceIDs["强效智慧祝福"] then A.voiceIDs["强效智慧祝福"]=25894 end
    if A.voiceIDs["雄鹰守护"] then A.voiceIDs["雄鹰守护"]=13165 end
    if A.voiceIDs["诱捕"] then A.voiceIDs["诱捕"]=19184 end
    if A.voiceIDs["野性守护"] then A.voiceIDs["野性守护"]=20043 end
    if A.voiceIDs["潜行"] then A.voiceIDs["潜行"]=1784 end
    if A.voiceIDs["突袭"] then A.voiceIDs["突袭"]=45603 end
    if A.voiceIDs["真言术：盾"] then A.voiceIDs["真言术：盾"]=17 end
    if A.voiceIDs["灵感"] then A.voiceIDs["灵感"]=14892 end
    if A.voiceIDs["暗影之波"] then A.voiceIDs["暗影之波"]=15257 end
    if A.voiceIDs["昏阙"] then A.voiceIDs["昏阙"]=15269 end
    if A.voiceIDs["精神分流"] then A.voiceIDs["精神分流"]=15270 end
    if A.voiceIDs["坚韧祷言"] then A.voiceIDs["坚韧祷言"]=21562 end
    if A.voiceIDs["节能施法"] then A.voiceIDs["节能施法"]=16246 end
    if A.voiceIDs["复生"] then A.voiceIDs["复生"]=21169 end
    if A.voiceIDs["元素浩劫"] then A.voiceIDs["元素浩劫"]=30160 end
    if A.voiceIDs["水之护盾"] then A.voiceIDs["水之护盾"]=45527 end
    if A.voiceIDs["魔甲术"] then A.voiceIDs["魔甲术"]=6117 end
    if A.voiceIDs["霜寒刺骨"] then A.voiceIDs["霜寒刺骨"]=11071 end
    if A.voiceIDs["火焰易伤"] then A.voiceIDs["火焰易伤"]=11095 end
    if A.voiceIDs["冲击"] then A.voiceIDs["冲击"]=11103 end
    if A.voiceIDs["燃烧"] then A.voiceIDs["燃烧"]=11129 end
    if A.voiceIDs["深冬之寒"] then A.voiceIDs["深冬之寒"]=11180 end
    if A.voiceIDs["鲁莽诅咒"] then A.voiceIDs["鲁莽诅咒"]=704 end
    if A.voiceIDs["语言诅咒"] then A.voiceIDs["语言诅咒"]=1714 end
    if A.voiceIDs["暗影易伤"] then A.voiceIDs["暗影易伤"]=17793 end
    if A.voiceIDs["自然之赐"] then A.voiceIDs["自然之赐"]=16880 end
    if A.voiceIDs["野性赐福"] then A.voiceIDs["野性赐福"]=21849 end
end
if GetLocale()=="enUS" then
    if A.voiceIDs["Slam"] then A.voiceIDs["Slam"]=1464 end
    if A.voiceIDs["Bloodrage"] then A.voiceIDs["Bloodrage"]=2687 end
    if A.voiceIDs["Intimidating Shout"] then A.voiceIDs["Intimidating Shout"]=5246 end
    if A.voiceIDs["Enrage"] then A.voiceIDs["Enrage"]=12317 end
    if A.voiceIDs["Flurry"] then A.voiceIDs["Flurry"]=12319 end
    if A.voiceIDs["Blood Craze"] then A.voiceIDs["Blood Craze"]=16487 end
    if A.voiceIDs["Vindication"] then A.voiceIDs["Vindication"]=67 end
    if A.voiceIDs["Turn Undead"] then A.voiceIDs["Turn Undead"]=2878 end
    if A.voiceIDs["Vengeance"] then A.voiceIDs["Vengeance"]=20049 end
    if A.voiceIDs["Redoubt"] then A.voiceIDs["Redoubt"]=20127 end
    if A.voiceIDs["Seal of Righteousness"] then A.voiceIDs["Seal of Righteousness"]=20154 end
    if A.voiceIDs["Seal of the Crusader"] then A.voiceIDs["Seal of the Crusader"]=20162 end
    if A.voiceIDs["Seal of Light"] then A.voiceIDs["Seal of Light"]=20165 end
    if A.voiceIDs["Seal of Wisdom"] then A.voiceIDs["Seal of Wisdom"]=20166 end
    if A.voiceIDs["Seal of Command"] then A.voiceIDs["Seal of Command"]=20375 end
    if A.voiceIDs["Holy Shock"] then A.voiceIDs["Holy Shock"]=20473 end
    if A.voiceIDs["Greater Blessing of Might"] then A.voiceIDs["Greater Blessing of Might"]=25782 end
    if A.voiceIDs["Greater Blessing of Wisdom"] then A.voiceIDs["Greater Blessing of Wisdom"]=25894 end
    if A.voiceIDs["Aspect of the Hawk"] then A.voiceIDs["Aspect of the Hawk"]=13165 end
    if A.voiceIDs["Entrapment"] then A.voiceIDs["Entrapment"]=19184 end
    if A.voiceIDs["Aspect of the Wild"] then A.voiceIDs["Aspect of the Wild"]=20043 end
    if A.voiceIDs["Power Word: Shield"] then A.voiceIDs["Power Word: Shield"]=17 end
    if A.voiceIDs["Inspiration"] then A.voiceIDs["Inspiration"]=14892 end
    if A.voiceIDs["Shadow Weaving"] then A.voiceIDs["Shadow Weaving"]=15257 end
    if A.voiceIDs["Blackout"] then A.voiceIDs["Blackout"]=15269 end
    if A.voiceIDs["Spirit Tap"] then A.voiceIDs["Spirit Tap"]=15270 end
    if A.voiceIDs["Prayer of Fortitude"] then A.voiceIDs["Prayer of Fortitude"]=21562 end
    if A.voiceIDs["Clearcasting"] then A.voiceIDs["Clearcasting"]=16246 end
    if A.voiceIDs["Elemental Devastation"] then A.voiceIDs["Elemental Devastation"]=30160 end
    if A.voiceIDs["Water Shield"] then A.voiceIDs["Water Shield"]=45527 end
    if A.voiceIDs["Frostbite"] then A.voiceIDs["Frostbite"]=11071 end
    if A.voiceIDs["Fire Vulnerability"] then A.voiceIDs["Fire Vulnerability"]=11095 end
    if A.voiceIDs["Impact"] then A.voiceIDs["Impact"]=11103 end
    if A.voiceIDs["Combustion"] then A.voiceIDs["Combustion"]=11129 end
    if A.voiceIDs["Winter's Chill"] then A.voiceIDs["Winter's Chill"]=11180 end
    if A.voiceIDs["Demon Armor"] then A.voiceIDs["Demon Armor"]=687 end
    if A.voiceIDs["Curse of Recklessness"] then A.voiceIDs["Curse of Recklessness"]=704 end
    if A.voiceIDs["Curse of Tongues"] then A.voiceIDs["Curse of Tongues"]=1714 end
    if A.voiceIDs["Shadow Vulnerability"] then A.voiceIDs["Shadow Vulnerability"]=17793 end
    if A.voiceIDs["Conflagrate"] then A.voiceIDs["Conflagrate"]=17962 end
    if A.voiceIDs["Aftermath"] then A.voiceIDs["Aftermath"]=18118 end
    if A.voiceIDs["Nature's Grace"] then A.voiceIDs["Nature's Grace"]=16880 end
    if A.voiceIDs["Gift of the Wild"] then A.voiceIDs["Gift of the Wild"]=21849 end
end
if GetLocale()=="zhTW" then
    if A.voiceIDs["猛擊"] then A.voiceIDs["猛擊"]=1464 end
    if A.voiceIDs["血性狂暴"] then A.voiceIDs["血性狂暴"]=2687 end
    if A.voiceIDs["破膽怒吼"] then A.voiceIDs["破膽怒吼"]=5246 end
    if A.voiceIDs["復仇"] then A.voiceIDs["復仇"]=6572 end
    if A.voiceIDs["強化斷筋"] then A.voiceIDs["強化斷筋"]=12289 end
    if A.voiceIDs["狂怒"] then A.voiceIDs["狂怒"]=12317 end
    if A.voiceIDs["亂舞"] then A.voiceIDs["亂舞"]=12319 end
    if A.voiceIDs["血之狂熱"] then A.voiceIDs["血之狂熱"]=16487 end
    if A.voiceIDs["辯護"] then A.voiceIDs["辯護"]=67 end
    if A.voiceIDs["超渡不死生物"] then A.voiceIDs["超渡不死生物"]=2878 end
    if A.voiceIDs["盾牌壁壘"] then A.voiceIDs["盾牌壁壘"]=20127 end
    if A.voiceIDs["正義聖印"] then A.voiceIDs["正義聖印"]=20154 end
    if A.voiceIDs["十字軍聖印"] then A.voiceIDs["十字軍聖印"]=20162 end
    if A.voiceIDs["光明聖印"] then A.voiceIDs["光明聖印"]=20165 end
    if A.voiceIDs["智慧聖印"] then A.voiceIDs["智慧聖印"]=20166 end
    if A.voiceIDs["清算"] then A.voiceIDs["清算"]=20177 end
    if A.voiceIDs["命令聖印"] then A.voiceIDs["命令聖印"]=20375 end
    if A.voiceIDs["神聖震擊"] then A.voiceIDs["神聖震擊"]=20473 end
    if A.voiceIDs["強效力量祝福"] then A.voiceIDs["強效力量祝福"]=25782 end
    if A.voiceIDs["強效智慧祝福"] then A.voiceIDs["強效智慧祝福"]=25894 end
    if A.voiceIDs["雄鷹守護"] then A.voiceIDs["雄鷹守護"]=13165 end
    if A.voiceIDs["獻祭陷阱"] then A.voiceIDs["獻祭陷阱"]=13795 end
    if A.voiceIDs["誘捕"] then A.voiceIDs["誘捕"]=19184 end
    if A.voiceIDs["野性守護"] then A.voiceIDs["野性守護"]=20043 end
    if A.voiceIDs["潛行"] then A.voiceIDs["潛行"]=1784 end
    if A.voiceIDs["真言術：盾"] then A.voiceIDs["真言術：盾"]=17 end
    if A.voiceIDs["靈感"] then A.voiceIDs["靈感"]=14892 end
    if A.voiceIDs["昏厥"] then A.voiceIDs["昏厥"]=15269 end
    if A.voiceIDs["精神分流"] then A.voiceIDs["精神分流"]=15270 end
    if A.voiceIDs["堅韌禱言"] then A.voiceIDs["堅韌禱言"]=21562 end
    if A.voiceIDs["自然迅捷"] then A.voiceIDs["自然迅捷"]=16188 end
    if A.voiceIDs["節能施法"] then A.voiceIDs["節能施法"]=16246 end
    if A.voiceIDs["元素破壞"] then A.voiceIDs["元素破壞"]=30160 end
    if A.voiceIDs["魔甲術"] then A.voiceIDs["魔甲術"]=6117 end
    if A.voiceIDs["霜寒刺骨"] then A.voiceIDs["霜寒刺骨"]=11071 end
    if A.voiceIDs["衝擊"] then A.voiceIDs["衝擊"]=11103 end
    if A.voiceIDs["燃燒"] then A.voiceIDs["燃燒"]=11129 end
    if A.voiceIDs["深冬之寒"] then A.voiceIDs["深冬之寒"]=11180 end
    if A.voiceIDs["魯莽詛咒"] then A.voiceIDs["魯莽詛咒"]=704 end
    if A.voiceIDs["語言詛咒"] then A.voiceIDs["語言詛咒"]=1714 end
    if A.voiceIDs["焚燒"] then A.voiceIDs["焚燒"]=17962 end
    if A.voiceIDs["自然之賜"] then A.voiceIDs["自然之賜"]=16880 end
    if A.voiceIDs["野性賜福"] then A.voiceIDs["野性賜福"]=21849 end
end
if GetLocale()=="deDE" then
    if A.voiceIDs["Zerschmettern"] then A.voiceIDs["Zerschmettern"]=1464 end
    if A.voiceIDs["Blutrausch"] then A.voiceIDs["Blutrausch"]=2687 end
    if A.voiceIDs["Drohruf"] then A.voiceIDs["Drohruf"]=5246 end
    if A.voiceIDs["Rache"] then A.voiceIDs["Rache"]=6572 end
    if A.voiceIDs["Verbesserte Kniesehne"] then A.voiceIDs["Verbesserte Kniesehne"]=12289 end
    if A.voiceIDs["Wutanfall"] then A.voiceIDs["Wutanfall"]=12317 end
    if A.voiceIDs["Schlaghagel"] then A.voiceIDs["Schlaghagel"]=12319 end
    if A.voiceIDs["Blutwahnsinn"] then A.voiceIDs["Blutwahnsinn"]=16487 end
    if A.voiceIDs["Rechtschaffene Schwächung"] then A.voiceIDs["Rechtschaffene Schwächung"]=67 end
    if A.voiceIDs["Untote vertreiben"] then A.voiceIDs["Untote vertreiben"]=2878 end
    if A.voiceIDs["Verschanzen"] then A.voiceIDs["Verschanzen"]=20127 end
    if A.voiceIDs["Siegel der Rechtschaffenheit"] then A.voiceIDs["Siegel der Rechtschaffenheit"]=20154 end
    if A.voiceIDs["Siegel des Kreuzfahrers"] then A.voiceIDs["Siegel des Kreuzfahrers"]=20162 end
    if A.voiceIDs["Siegel des Lichts"] then A.voiceIDs["Siegel des Lichts"]=20165 end
    if A.voiceIDs["Siegel der Weisheit"] then A.voiceIDs["Siegel der Weisheit"]=20166 end
    if A.voiceIDs["Siegel des Befehls"] then A.voiceIDs["Siegel des Befehls"]=20375 end
    if A.voiceIDs["Heiliger Schock"] then A.voiceIDs["Heiliger Schock"]=20473 end
    if A.voiceIDs["Großer Segen der Macht"] then A.voiceIDs["Großer Segen der Macht"]=25782 end
    if A.voiceIDs["Großer Segen der Weisheit"] then A.voiceIDs["Großer Segen der Weisheit"]=25894 end
    if A.voiceIDs["Aspekt des Falken"] then A.voiceIDs["Aspekt des Falken"]=13165 end
    if A.voiceIDs["Feuerbrandfalle"] then A.voiceIDs["Feuerbrandfalle"]=13795 end
    if A.voiceIDs["Einfangen"] then A.voiceIDs["Einfangen"]=19184 end
    if A.voiceIDs["Aspekt der Wildnis"] then A.voiceIDs["Aspekt der Wildnis"]=20043 end
    if A.voiceIDs["Machtwort: Schild"] then A.voiceIDs["Machtwort: Schild"]=17 end
    if A.voiceIDs["Inspiration"] then A.voiceIDs["Inspiration"]=14892 end
    if A.voiceIDs["Schattenverwundbarkeit"] then A.voiceIDs["Schattenverwundbarkeit"]=15258 end
    if A.voiceIDs["Blackout"] then A.voiceIDs["Blackout"]=15269 end
    if A.voiceIDs["Willensentzug"] then A.voiceIDs["Willensentzug"]=15270 end
    if A.voiceIDs["Gebet der Seelenstärke"] then A.voiceIDs["Gebet der Seelenstärke"]=21562 end
    if A.voiceIDs["Schnelligkeit der Natur"] then A.voiceIDs["Schnelligkeit der Natur"]=16188 end
    if A.voiceIDs["Freizaubern"] then A.voiceIDs["Freizaubern"]=16246 end
    if A.voiceIDs["Elementarverwüstung"] then A.voiceIDs["Elementarverwüstung"]=30160 end
    if A.voiceIDs["Wasserschild"] then A.voiceIDs["Wasserschild"]=45527 end
    if A.voiceIDs["Erfrierung"] then A.voiceIDs["Erfrierung"]=11071 end
    if A.voiceIDs["Einschlag"] then A.voiceIDs["Einschlag"]=11103 end
    if A.voiceIDs["Verbrennung"] then A.voiceIDs["Verbrennung"]=11129 end
    if A.voiceIDs["Winterkälte"] then A.voiceIDs["Winterkälte"]=11180 end
    if A.voiceIDs["Dämonenrüstung"] then A.voiceIDs["Dämonenrüstung"]=687 end
    if A.voiceIDs["Fluch der Tollkühnheit"] then A.voiceIDs["Fluch der Tollkühnheit"]=704 end
    if A.voiceIDs["Fluch der Sprachen"] then A.voiceIDs["Fluch der Sprachen"]=1714 end
    if A.voiceIDs["Feuersbrunst"] then A.voiceIDs["Feuersbrunst"]=17962 end
    if A.voiceIDs["Nachwirkung"] then A.voiceIDs["Nachwirkung"]=18118 end
    if A.voiceIDs["Anmut der Natur"] then A.voiceIDs["Anmut der Natur"]=16880 end
    if A.voiceIDs["Wilde Attacke"] then A.voiceIDs["Wilde Attacke"]=16979 end
    if A.voiceIDs["Gabe der Wildnis"] then A.voiceIDs["Gabe der Wildnis"]=21849 end
end
if GetLocale()=="frFR" then
    if A.voiceIDs["Heurtoir"] then A.voiceIDs["Heurtoir"]=1464 end
    if A.voiceIDs["Rage sanguinaire"] then A.voiceIDs["Rage sanguinaire"]=2687 end
    if A.voiceIDs["Cri d’intimidation"] then A.voiceIDs["Cri d’intimidation"]=5246 end
    if A.voiceIDs["Vengeance"] then A.voiceIDs["Vengeance"]=6572 end
    if A.voiceIDs["Brise-genou amélioré"] then A.voiceIDs["Brise-genou amélioré"]=12289 end
    if A.voiceIDs["Enrager"] then A.voiceIDs["Enrager"]=12317 end
    if A.voiceIDs["Rafale"] then A.voiceIDs["Rafale"]=12319 end
    if A.voiceIDs["Folie sanguinaire"] then A.voiceIDs["Folie sanguinaire"]=16487 end
    if A.voiceIDs["Justification"] then A.voiceIDs["Justification"]=67 end
    if A.voiceIDs["Renvoi des morts-vivants"] then A.voiceIDs["Renvoi des morts-vivants"]=2878 end
    if A.voiceIDs["Redoute"] then A.voiceIDs["Redoute"]=20127 end
    if A.voiceIDs["Sceau de piété"] then A.voiceIDs["Sceau de piété"]=20154 end
    if A.voiceIDs["Sceau du Croisé"] then A.voiceIDs["Sceau du Croisé"]=20162 end
    if A.voiceIDs["Sceau de lumière"] then A.voiceIDs["Sceau de lumière"]=20165 end
    if A.voiceIDs["Sceau de sagesse"] then A.voiceIDs["Sceau de sagesse"]=20166 end
    if A.voiceIDs["Sceau d'autorité"] then A.voiceIDs["Sceau d'autorité"]=20375 end
    if A.voiceIDs["Horion sacré"] then A.voiceIDs["Horion sacré"]=20473 end
    if A.voiceIDs["Bénédiction de puissance supérieure"] then A.voiceIDs["Bénédiction de puissance supérieure"]=25782 end
    if A.voiceIDs["Bénédiction de sagesse supérieure"] then A.voiceIDs["Bénédiction de sagesse supérieure"]=25894 end
    if A.voiceIDs["Aspect du faucon"] then A.voiceIDs["Aspect du faucon"]=13165 end
    if A.voiceIDs["Piège"] then A.voiceIDs["Piège"]=19184 end
    if A.voiceIDs["Aspect de la nature"] then A.voiceIDs["Aspect de la nature"]=20043 end
    if A.voiceIDs["Mot de pouvoir : Bouclier"] then A.voiceIDs["Mot de pouvoir : Bouclier"]=17 end
    if A.voiceIDs["Inspiration"] then A.voiceIDs["Inspiration"]=14892 end
    if A.voiceIDs["Tissage de l'ombre"] then A.voiceIDs["Tissage de l'ombre"]=15257 end
    if A.voiceIDs["Aveuglement"] then A.voiceIDs["Aveuglement"]=15269 end
    if A.voiceIDs["Connexion spirituelle"] then A.voiceIDs["Connexion spirituelle"]=15270 end
    if A.voiceIDs["Prière de robustesse"] then A.voiceIDs["Prière de robustesse"]=21562 end
    if A.voiceIDs["Rapidité de la nature"] then A.voiceIDs["Rapidité de la nature"]=16188 end
    if A.voiceIDs["Idées claires"] then A.voiceIDs["Idées claires"]=16246 end
    if A.voiceIDs["Dévastation élémentaire"] then A.voiceIDs["Dévastation élémentaire"]=30160 end
    if A.voiceIDs["Impact"] then A.voiceIDs["Impact"]=11103 end
    if A.voiceIDs["Combustion"] then A.voiceIDs["Combustion"]=11129 end
    if A.voiceIDs["Froid hivernal"] then A.voiceIDs["Froid hivernal"]=11180 end
    if A.voiceIDs["Malédiction de témérité"] then A.voiceIDs["Malédiction de témérité"]=704 end
    if A.voiceIDs["Malédiction des langages"] then A.voiceIDs["Malédiction des langages"]=1714 end
    if A.voiceIDs["Conflagration"] then A.voiceIDs["Conflagration"]=17962 end
    if A.voiceIDs["Conséquences"] then A.voiceIDs["Conséquences"]=18118 end
    if A.voiceIDs["Grâce de la nature"] then A.voiceIDs["Grâce de la nature"]=16880 end
    if A.voiceIDs["Don du fauve"] then A.voiceIDs["Don du fauve"]=21849 end
end
if GetLocale()=="esES" then
    if A.voiceIDs["Embate"] then A.voiceIDs["Embate"]=1464 end
    if A.voiceIDs["Ira Sangrienta"] then A.voiceIDs["Ira Sangrienta"]=2687 end
    if A.voiceIDs["Grito Intimidador"] then A.voiceIDs["Grito Intimidador"]=5246 end
    if A.voiceIDs["Enfurecer"] then A.voiceIDs["Enfurecer"]=12317 end
    if A.voiceIDs["Aluvión"] then A.voiceIDs["Aluvión"]=12319 end
    if A.voiceIDs["Manía Sangrienta"] then A.voiceIDs["Manía Sangrienta"]=16487 end
    if A.voiceIDs["Vindicación"] then A.voiceIDs["Vindicación"]=67 end
    if A.voiceIDs["Ahuyentar No-muertos"] then A.voiceIDs["Ahuyentar No-muertos"]=2878 end
    if A.voiceIDs["Venganza"] then A.voiceIDs["Venganza"]=20049 end
    if A.voiceIDs["Baluarte"] then A.voiceIDs["Baluarte"]=20127 end
    if A.voiceIDs["Sello de Rectitud"] then A.voiceIDs["Sello de Rectitud"]=20154 end
    if A.voiceIDs["Sello del Cruzado"] then A.voiceIDs["Sello del Cruzado"]=20162 end
    if A.voiceIDs["Sello de Luz"] then A.voiceIDs["Sello de Luz"]=20165 end
    if A.voiceIDs["Sello de Sabiduría"] then A.voiceIDs["Sello de Sabiduría"]=20166 end
    if A.voiceIDs["Sello de Orden"] then A.voiceIDs["Sello de Orden"]=20375 end
    if A.voiceIDs["Choque Sagrado"] then A.voiceIDs["Choque Sagrado"]=20473 end
    if A.voiceIDs["Bendición de Poderío Superior"] then A.voiceIDs["Bendición de Poderío Superior"]=25782 end
    if A.voiceIDs["Bendición de Sabiduría Superior"] then A.voiceIDs["Bendición de Sabiduría Superior"]=25894 end
    if A.voiceIDs["Aspecto del Halcón"] then A.voiceIDs["Aspecto del Halcón"]=13165 end
    if A.voiceIDs["Atrapar"] then A.voiceIDs["Atrapar"]=19184 end
    if A.voiceIDs["Aspecto Salvaje"] then A.voiceIDs["Aspecto Salvaje"]=20043 end
    if A.voiceIDs["Palabra de Poder: Escudo"] then A.voiceIDs["Palabra de Poder: Escudo"]=17 end
    if A.voiceIDs["Inspiración"] then A.voiceIDs["Inspiración"]=14892 end
    if A.voiceIDs["Tejido de las Sombras"] then A.voiceIDs["Tejido de las Sombras"]=15257 end
    if A.voiceIDs["Desmayo"] then A.voiceIDs["Desmayo"]=15269 end
    if A.voiceIDs["Transfusión de Espíritu"] then A.voiceIDs["Transfusión de Espíritu"]=15270 end
    if A.voiceIDs["Rezo de Entereza"] then A.voiceIDs["Rezo de Entereza"]=21562 end
    if A.voiceIDs["Lanzamiento Libre"] then A.voiceIDs["Lanzamiento Libre"]=16246 end
    if A.voiceIDs["Devastación Elemental"] then A.voiceIDs["Devastación Elemental"]=30160 end
    if A.voiceIDs["Escudo de Agua"] then A.voiceIDs["Escudo de Agua"]=45527 end
    if A.voiceIDs["Mordisquielo"] then A.voiceIDs["Mordisquielo"]=11071 end
    if A.voiceIDs["Vulnerabilidad al Fuego"] then A.voiceIDs["Vulnerabilidad al Fuego"]=11095 end
    if A.voiceIDs["Impacto"] then A.voiceIDs["Impacto"]=11103 end
    if A.voiceIDs["Combustión"] then A.voiceIDs["Combustión"]=11129 end
    if A.voiceIDs["Escalofrío Invernal"] then A.voiceIDs["Escalofrío Invernal"]=11180 end
    if A.voiceIDs["Armadura Demoníaca"] then A.voiceIDs["Armadura Demoníaca"]=687 end
    if A.voiceIDs["Maldición de Temeridad"] then A.voiceIDs["Maldición de Temeridad"]=704 end
    if A.voiceIDs["Maldición de las Lenguas"] then A.voiceIDs["Maldición de las Lenguas"]=1714 end
    if A.voiceIDs["Vulnerabilidad a las Sombras"] then A.voiceIDs["Vulnerabilidad a las Sombras"]=17793 end
    if A.voiceIDs["Conflagrar"] then A.voiceIDs["Conflagrar"]=17962 end
    if A.voiceIDs["Secuelas"] then A.voiceIDs["Secuelas"]=18118 end
    if A.voiceIDs["Gracia de la Naturaleza"] then A.voiceIDs["Gracia de la Naturaleza"]=16880 end
    if A.voiceIDs["Don de lo Salvaje"] then A.voiceIDs["Don de lo Salvaje"]=21849 end
end
if GetLocale()=="ruRU" then
    if A.voiceIDs["Мощный удар"] then A.voiceIDs["Мощный удар"]=1464 end
    if A.voiceIDs["Кровавая ярость"] then A.voiceIDs["Кровавая ярость"]=2687 end
    if A.voiceIDs["Устрашающий крик"] then A.voiceIDs["Устрашающий крик"]=5246 end
    if A.voiceIDs["Улучшенное подрезание сухожилий"] then A.voiceIDs["Улучшенное подрезание сухожилий"]=12289 end
    if A.voiceIDs["Исступление"] then A.voiceIDs["Исступление"]=12317 end
    if A.voiceIDs["Шквал"] then A.voiceIDs["Шквал"]=12319 end
    if A.voiceIDs["Мания крови"] then A.voiceIDs["Мания крови"]=16487 end
    if A.voiceIDs["Slam"] then A.voiceIDs["Slam"]=45599 end
    if A.voiceIDs["Оправдание"] then A.voiceIDs["Оправдание"]=67 end
    if A.voiceIDs["Изгнание нежити"] then A.voiceIDs["Изгнание нежити"]=2878 end
    if A.voiceIDs["Отмщение"] then A.voiceIDs["Отмщение"]=20049 end
    if A.voiceIDs["Оплот"] then A.voiceIDs["Оплот"]=20127 end
    if A.voiceIDs["Печать праведности"] then A.voiceIDs["Печать праведности"]=20154 end
    if A.voiceIDs["Печать воина Света"] then A.voiceIDs["Печать воина Света"]=20162 end
    if A.voiceIDs["Печать Света"] then A.voiceIDs["Печать Света"]=20165 end
    if A.voiceIDs["Печать мудрости"] then A.voiceIDs["Печать мудрости"]=20166 end
    if A.voiceIDs["Печать повиновения"] then A.voiceIDs["Печать повиновения"]=20375 end
    if A.voiceIDs["Шок небес"] then A.voiceIDs["Шок небес"]=20473 end
    if A.voiceIDs["Великое благословение могущества"] then A.voiceIDs["Великое благословение могущества"]=25782 end
    if A.voiceIDs["Великое благословение мудрости"] then A.voiceIDs["Великое благословение мудрости"]=25894 end
    if A.voiceIDs["Дух ястреба"] then A.voiceIDs["Дух ястреба"]=13165 end
    if A.voiceIDs["Удержание"] then A.voiceIDs["Удержание"]=19184 end
    if A.voiceIDs["Дух дикой природы"] then A.voiceIDs["Дух дикой природы"]=20043 end
    if A.voiceIDs["Слово силы: Щит"] then A.voiceIDs["Слово силы: Щит"]=17 end
    if A.voiceIDs["Защита от темной магии"] then A.voiceIDs["Защита от темной магии"]=976 end
    if A.voiceIDs["Вдохновение"] then A.voiceIDs["Вдохновение"]=14892 end
    if A.voiceIDs["Уязвимость к Тьме"] then A.voiceIDs["Уязвимость к Тьме"]=15258 end
    if A.voiceIDs["Затмение"] then A.voiceIDs["Затмение"]=15269 end
    if A.voiceIDs["Захват духа"] then A.voiceIDs["Захват духа"]=15270 end
    if A.voiceIDs["Молитва стойкости"] then A.voiceIDs["Молитва стойкости"]=21562 end
    if A.voiceIDs["Природная стремительность"] then A.voiceIDs["Природная стремительность"]=16188 end
    if A.voiceIDs["Ясность мысли"] then A.voiceIDs["Ясность мысли"]=16246 end
    if A.voiceIDs["Стихийное опустошение"] then A.voiceIDs["Стихийное опустошение"]=30160 end
    if A.voiceIDs["Water Shield"] then A.voiceIDs["Water Shield"]=45527 end
    if A.voiceIDs["Обморожение"] then A.voiceIDs["Обморожение"]=11071 end
    if A.voiceIDs["Сотрясение"] then A.voiceIDs["Сотрясение"]=11103 end
    if A.voiceIDs["Возгорание"] then A.voiceIDs["Возгорание"]=11129 end
    if A.voiceIDs["Зимняя стужа"] then A.voiceIDs["Зимняя стужа"]=11180 end
    if A.voiceIDs["Проклятие безрассудства"] then A.voiceIDs["Проклятие безрассудства"]=704 end
    if A.voiceIDs["Проклятие косноязычия"] then A.voiceIDs["Проклятие косноязычия"]=1714 end
    if A.voiceIDs["Поджигание"] then A.voiceIDs["Поджигание"]=17962 end
    if A.voiceIDs["Последствия"] then A.voiceIDs["Последствия"]=18118 end
    if A.voiceIDs["Благоволение природы"] then A.voiceIDs["Благоволение природы"]=16880 end
    if A.voiceIDs["Дар дикой природы"] then A.voiceIDs["Дар дикой природы"]=21849 end
end
if GetLocale()=="koKR" then
    if A.voiceIDs["격돌"] then A.voiceIDs["격돌"]=1464 end
    if A.voiceIDs["피의 분노"] then A.voiceIDs["피의 분노"]=2687 end
    if A.voiceIDs["위협의 외침"] then A.voiceIDs["위협의 외침"]=5246 end
    if A.voiceIDs["복수"] then A.voiceIDs["복수"]=6572 end
    if A.voiceIDs["무력화 연마"] then A.voiceIDs["무력화 연마"]=12289 end
    if A.voiceIDs["격노"] then A.voiceIDs["격노"]=12317 end
    if A.voiceIDs["질풍"] then A.voiceIDs["질풍"]=12319 end
    if A.voiceIDs["피의 광기"] then A.voiceIDs["피의 광기"]=16487 end
    if A.voiceIDs["비호"] then A.voiceIDs["비호"]=67 end
    if A.voiceIDs["언데드 퇴치"] then A.voiceIDs["언데드 퇴치"]=2878 end
    if A.voiceIDs["보루"] then A.voiceIDs["보루"]=20127 end
    if A.voiceIDs["정의의 문장"] then A.voiceIDs["정의의 문장"]=20154 end
    if A.voiceIDs["성전사의 문장"] then A.voiceIDs["성전사의 문장"]=20162 end
    if A.voiceIDs["빛의 문장"] then A.voiceIDs["빛의 문장"]=20165 end
    if A.voiceIDs["지혜의 문장"] then A.voiceIDs["지혜의 문장"]=20166 end
    if A.voiceIDs["지휘의 문장"] then A.voiceIDs["지휘의 문장"]=20375 end
    if A.voiceIDs["신성 충격"] then A.voiceIDs["신성 충격"]=20473 end
    if A.voiceIDs["상급 힘의 축복"] then A.voiceIDs["상급 힘의 축복"]=25782 end
    if A.voiceIDs["상급 지혜의 축복"] then A.voiceIDs["상급 지혜의 축복"]=25894 end
    if A.voiceIDs["매의 상"] then A.voiceIDs["매의 상"]=13165 end
    if A.voiceIDs["제물의 덫"] then A.voiceIDs["제물의 덫"]=13795 end
    if A.voiceIDs["올가미"] then A.voiceIDs["올가미"]=19184 end
    if A.voiceIDs["야생의 상"] then A.voiceIDs["야생의 상"]=20043 end
    if A.voiceIDs["후려치기"] then A.voiceIDs["후려치기"]=1776 end
    if A.voiceIDs["냉혹함"] then A.voiceIDs["냉혹함"]=14143 end
    if A.voiceIDs["신의 권능: 보호막"] then A.voiceIDs["신의 권능: 보호막"]=17 end
    if A.voiceIDs["신의 계시"] then A.voiceIDs["신의 계시"]=14892 end
    if A.voiceIDs["어둠의 매듭"] then A.voiceIDs["어둠의 매듭"]=15257 end
    if A.voiceIDs["의식 상실"] then A.voiceIDs["의식 상실"]=15269 end
    if A.voiceIDs["정신력 누출"] then A.voiceIDs["정신력 누출"]=15270 end
    if A.voiceIDs["인내의 기원"] then A.voiceIDs["인내의 기원"]=21562 end
    if A.voiceIDs["자연의 신속함"] then A.voiceIDs["자연의 신속함"]=16188 end
    if A.voiceIDs["번뜩임"] then A.voiceIDs["번뜩임"]=16246 end
    if A.voiceIDs["자연의 파괴력"] then A.voiceIDs["자연의 파괴력"]=30160 end
    if A.voiceIDs["동상"] then A.voiceIDs["동상"]=11071 end
    if A.voiceIDs["충돌"] then A.voiceIDs["충돌"]=11103 end
    if A.voiceIDs["발화"] then A.voiceIDs["발화"]=11129 end
    if A.voiceIDs["혹한의 추위"] then A.voiceIDs["혹한의 추위"]=11180 end
    if A.voiceIDs["무모함의 저주"] then A.voiceIDs["무모함의 저주"]=704 end
    if A.voiceIDs["언어의 저주"] then A.voiceIDs["언어의 저주"]=1714 end
    if A.voiceIDs["점화"] then A.voiceIDs["점화"]=17962 end
    if A.voiceIDs["재앙의 여파"] then A.voiceIDs["재앙의 여파"]=18118 end
    if A.voiceIDs["자연의 은혜"] then A.voiceIDs["자연의 은혜"]=16880 end
    if A.voiceIDs["야생의 선물"] then A.voiceIDs["야생의 선물"]=21849 end
end
if GetLocale()=="zhTW" and A.voiceIDs["血性狂暴"] then A.voiceIDs["血性狂暴"]=2687 end
if GetLocale()=="zhCN" and A.voiceIDs["狂暴"] then A.voiceIDs["狂暴"]=45708 end
if GetLocale()=="deDE" and A.voiceIDs["Berserker"] then A.voiceIDs["Berserker"]=45708 end
if GetLocale()=="zhCN" and A.voiceIDs["狂暴"] then A.voiceIDs["狂暴"]=45708 end
if GetLocale()=="deDE" and A.voiceIDs["Berserker"] then A.voiceIDs["Berserker"]=45708 end
