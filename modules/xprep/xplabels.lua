-- Labels local to the XP display. This file does not register settings or
-- replace the user's selected font. Only instantiate the current language.
local locale = GetLocale()
local t
if locale == "zhCN" then
    t = {
        "%d级","预计还需","当前经验","升级还需","休息储备","同级普通怪","约 %s 只","每只 %s 经验",
        "休息充足","休息加成至 %d 级","部分休息加成","无休息加成","可交任务","未完成任务","%d 个",
        "交付后进度","还需约 %s 只","可升级","待确认","经验效率","小时","本次获得","本次时长",
        "左键固定","左键取消固定","拖动面板","右键设置","%d小时%02d分","%d分","%d秒","休息",
        "同级普通怪 · 龟速","野外同级怪 · 战争","野外同级怪 · 龟速+战争","休息储备 · 疲劳","暂估","实测","单杀校准","%s %s 只","本次净增"
    }
elseif locale == "zhTW" then
    t = {
        "%d級","預計還需","目前經驗","升級還需","休息儲備","同級普通怪","約 %s 隻","每隻 %s 經驗",
        "休息充足","休息加成至 %d 級","部分休息加成","無休息加成","可交任務","未完成任務","%d 個",
        "交付後進度","還需約 %s 隻","可升級","待確認","經驗效率","小時","本次獲得","本次時長",
        "左鍵固定","左鍵取消固定","拖曳面板","右鍵設定","%d小時%02d分","%d分","%d秒","休息",
        "同級普通怪 · 龜速","野外同級怪 · 戰爭","野外同級怪 · 龜速+戰爭","休息儲備 · 疲勞","暫估","實測","單殺校準","%s %s 隻","本次淨增"
    }
elseif locale == "deDE" then
    t = {
        "St. %d","Verbleibende Zeit","Erfahrung","Bis zum Aufstieg","Erholt","Gleichstufige Gegner","ca. %s","Je %s EP",
        "Erholt","Erholt bis Stufe %d","Teils erholt","Nicht erholt","Abgabebereit","Offen","(%d)",
        "Nach Abgabe","noch ca. %s","Stufenaufstieg","Unbekannt","EP pro Stunde","Std.","Erhalten","Spielzeit",
        "Fixieren","Lösen","Ziehen","Optionen","%d Std. %02d Min.","%d Min.","%d Sek.","Erholt",
        "Gleichstufig · Langsam","Im Freien · Krieg","Im Freien · Langsam + Krieg","Erholt · Erschöpfung","Schätzung","Gemessen","Solo-Kills","%s %s","Netto-EP"
    }
elseif locale == "frFR" then
    t = {
        "Niv. %d","Temps restant","Expérience","XP restantes","Repos","Ennemis de même niv.","env. %s","%s XP par ennemi",
        "Repos suffisant","Repos au niv. %d","Repos partiel","Sans repos","À rendre","En cours","(%d)",
        "Après remise","env. %s de plus","Niveau suivant","Inconnu","Rythme","h","XP gagnée","Session",
        "Épingler","Détacher","Déplacer","Options","%d h %02d min","%d min","%d s","Repos",
        "Même niv. · Lent","Extérieur · Guerre","Ext. · Lent + Guerre","Repos · Épuisement","Estim.","Mesuré","En solo","%s %s","Gain net"
    }
elseif locale == "esES" then
    t = {
        "Niv. %d","Tiempo restante","Experiencia","PX restantes","Descanso","Enemigos del nivel","aprox. %s","%s PX por enemigo",
        "Descansado","Descanso hasta niv. %d","Descanso parcial","Sin descanso","Para entregar","En curso","(%d)",
        "Tras entregar","faltan unos %s","Subes de nivel","Sin datos","Ritmo","h","PX ganados","Sesión",
        "Fijar","Soltar","Arrastrar","Ajustes","%d h %02d min","%d min","%d s","Descanso",
        "Mismo nivel · Lento","Exterior · Guerra","Exterior · Lento + Guerra","Descanso · Agotamiento","Estim.","Medido","En solitario","%s %s","PX netos"
    }
elseif locale == "ruRU" then
    t = {
        "Ур. %d","Осталось времени","Опыт","До уровня","Отдых","Противники вашего ур.","~%s","По %s опыта",
        "Отдых","Отдых до ур. %d","Часть с отдыхом","Без отдыха","Готовы к сдаче","В процессе","(%d)",
        "После сдачи","ещё ~%s","Новый уровень","Неизвестно","Темп","ч","Получено опыта","Время в игре",
        "Закрепить","Открепить","Переместить","Настройки","%d ч %02d мин","%d мин","%d с","Отдых",
        "Свой ур. · Медленно","Вне подз. · Война","Вне подз. · Медл. + война","Отдых · Усталость","Оценка","Замер","В одиночку","%s %s","Чистый прирост"
    }
elseif locale == "koKR" then
    t = {
        "%d레벨","남은 시간","현재 경험치","남은 경험치","휴식 경험치","동일 레벨 일반 몬스터","약 %s마리","마리당 %s 경험치",
        "휴식 충분","%d레벨까지 휴식","일부 휴식","휴식 없음","완료한 퀘스트","진행 중","%d개",
        "보상 후 진행도","약 %s마리 남음","레벨 상승","확인 필요","경험치 속도","시간","획득 경험치","접속 시간",
        "고정","고정 해제","이동","설정","%d시간 %02d분","%d분","%d초","휴식",
        "동일 레벨 · 느림","야외 동일 레벨 · 전쟁","야외 동일 레벨 · 느림+전쟁","휴식 · 피로","예상","실측","단독 처치","%s %s마리","순 획득량"
    }
else
    t = {
        "Lv. %d","Time to level","Current XP","XP remaining","Rested XP","Same-level mobs","~%s","%s XP each",
        "Fully covered","Rested to level %d","Partly rested","No rest bonus","Ready to turn in","In progress","(%d)",
        "After turn-in","~%s more","Level up","Unknown","XP rate","hr","XP gained","Session time",
        "Pin","Unpin","Drag","Settings","%dh %02dm","%dm","%ds","Rested",
        "Same level · Slow","Outdoors · War Mode","Outdoors · Slow + War","Rest · Exhaustion","Est.","Measured","Solo kills","%s %s","Net XP"
    }
end
local labels = {}
local index = 0
for key in string.gfind("level eta current left reserve mobs kills per full through partial none ready pending count after more ding unknown rate hour earned duration pin unpin drag settings hours minutes seconds rested slow outdoor both exhausted tentative measured sampling tagged net","%S+") do
    index = index + 1
    labels[key] = t[index]
end
DFUI.XPTracker.labels = labels
