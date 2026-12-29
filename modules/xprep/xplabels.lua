-- Labels local to the XP display. This file does not register settings or
-- replace the user's selected font. Only instantiate the current language.
local locale = GetLocale()
local t
if locale == "zhCN" then
    t = {
        "%d级","预计还需","当前经验","升级还需","双倍储备","同级普通怪","约 %s 只","每只 %s 经验",
        "双倍充足","双倍可用到 %d 级","部分双倍","无双倍","可交任务","未完成任务","%d 个",
        "交付后进度","还需约 %s 只","可升级","待确认","经验效率","小时","本次获得","本次时长",
        "左键固定","左键取消固定","拖动面板","右键设置","%d小时%02d分","%d分","%d秒","双倍"
    }
elseif locale == "zhTW" then
    t = {
        "%d級","預計還需","目前經驗","升級還需","雙倍儲備","同級普通怪","約 %s 隻","每隻 %s 經驗",
        "雙倍充足","雙倍可用到 %d 級","部分雙倍","無雙倍","可交任務","未完成任務","%d 個",
        "交付後進度","還需約 %s 隻","可升級","待確認","經驗效率","小時","本次獲得","本次時長",
        "左鍵固定","左鍵取消固定","拖曳面板","右鍵設定","%d小時%02d分","%d分","%d秒","雙倍"
    }
elseif locale == "deDE" then
    t = {
        "St. %d","Verbleibende Zeit","Erfahrung","Bis zum Aufstieg","Erholt","Gleichstufige Gegner","ca. %s","Je %s EP",
        "Erholt","Erholt bis Stufe %d","Teils erholt","Nicht erholt","Abgabebereit","Offen","(%d)",
        "Nach Abgabe","noch ca. %s","Stufenaufstieg","Unbekannt","EP pro Stunde","Std.","Erhalten","Spielzeit",
        "Fixieren","Lösen","Ziehen","Optionen","%d Std. %02d Min.","%d Min.","%d Sek.","Erholt"
    }
elseif locale == "frFR" then
    t = {
        "Niv. %d","Temps restant","Expérience","XP restantes","Repos","Ennemis de même niv.","env. %s","%s XP par ennemi",
        "Repos suffisant","Repos au niv. %d","Repos partiel","Sans repos","À rendre","En cours","(%d)",
        "Après remise","env. %s de plus","Niveau suivant","Inconnu","Rythme","h","XP gagnée","Session",
        "Épingler","Détacher","Déplacer","Options","%d h %02d min","%d min","%d s","Repos"
    }
elseif locale == "esES" then
    t = {
        "Niv. %d","Tiempo restante","Experiencia","PX restantes","Descanso","Enemigos del nivel","aprox. %s","%s PX por enemigo",
        "Descansado","Descanso hasta niv. %d","Descanso parcial","Sin descanso","Para entregar","En curso","(%d)",
        "Tras entregar","faltan unos %s","Subes de nivel","Sin datos","Ritmo","h","PX ganados","Sesión",
        "Fijar","Soltar","Arrastrar","Ajustes","%d h %02d min","%d min","%d s","Descanso"
    }
elseif locale == "ruRU" then
    t = {
        "Ур. %d","Осталось времени","Опыт","До уровня","Отдых","Противники вашего ур.","~%s","По %s опыта",
        "Отдых","Отдых до ур. %d","Часть с отдыхом","Без отдыха","Готовы к сдаче","В процессе","(%d)",
        "После сдачи","ещё ~%s","Новый уровень","Неизвестно","Темп","ч","Получено опыта","Время в игре",
        "Закрепить","Открепить","Переместить","Настройки","%d ч %02d мин","%d мин","%d с","Отдых"
    }
elseif locale == "koKR" then
    t = {
        "%d레벨","남은 시간","현재 경험치","남은 경험치","휴식 경험치","동일 레벨 일반 몬스터","약 %s마리","마리당 %s 경험치",
        "휴식 충분","%d레벨까지 휴식","일부 휴식","휴식 없음","완료한 퀘스트","진행 중","%d개",
        "보상 후 진행도","약 %s마리 남음","레벨 상승","확인 필요","경험치 속도","시간","획득 경험치","접속 시간",
        "고정","고정 해제","이동","설정","%d시간 %02d분","%d분","%d초","휴식"
    }
else
    t = {
        "Lv. %d","Time to level","Current XP","XP remaining","Rested XP","Same-level mobs","~%s","%s XP each",
        "Fully covered","Rested to level %d","Partly rested","No rest bonus","Ready to turn in","In progress","(%d)",
        "After turn-in","~%s more","Level up","Unknown","XP rate","hr","XP gained","Session time",
        "Pin","Unpin","Drag","Settings","%dh %02dm","%dm","%ds","Rested"
    }
end
local labels = {}
local index = 0
for key in string.gfind("level eta current left reserve mobs kills per full through partial none ready pending count after more ding unknown rate hour earned duration pin unpin drag settings hours minutes seconds rested","%S+") do
    index = index + 1
    labels[key] = t[index]
end
DFUI.XPTracker.labels = labels
