-- zhCN, enUS, zhTW, deDE, frFR, esES, ruRU, koKR
local cols={zhCN=1,enUS=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8}
local index=cols[GetLocale()] or 2
local labels={}
local function add(...)
    labels[arg[1]]=arg[index]
end
function DFUI.gui.HomeLabel(key)
    return labels[key] or DFUI.L(key)
end

add("当前方案","Current preset","目前方案","Aktuelle Vorlage","Profil actuel","Preajuste actual","Текущий набор","현재 프리셋")
add("方案内个人改动","Preset edits","方案內個人修改","Eigene Änderungen","Modifications du profil","Cambios del preajuste","Правки набора","프리셋 변경")
add("本页恢复默认","Reset page","本頁重設","Zurücksetzen","Réinitialiser","Restablecer","Сброс страницы","페이지 초기화")
add("本页没有可恢复的常规设置","No regular settings to reset on this page","本頁沒有可重設的一般設定","Keine Einstellungen zum Zurücksetzen","Aucun réglage courant à réinitialiser","No hay ajustes generales que restablecer","Нет обычных настроек для сброса","초기화할 일반 설정이 없습니다")
add("恢复 %d 项常规设置？保留布局、外观和特殊操作。","Reset %d regular settings? Keep layout, appearance and special actions.","重設 %d 項一般設定？保留版面、外觀和特殊操作。","%d Einstellungen zurücksetzen? Layout, Aussehen und Sonderaktionen bleiben erhalten.","Réinitialiser %d réglages courants ? Disposition, apparence et actions spéciales conservées.","¿Restablecer %d ajustes? Se conservan disposición, aspecto y acciones especiales.","Сбросить обычные настройки (%d)? Расстановка, оформление и особые действия сохранятся.","일반 설정 %d개를 초기화할까요? 배치, 외형, 특수 동작은 유지됩니다.")
add("无法单独撤销","Can't undo separately","無法單獨復原","Nicht einzeln rückgängig","Annulation individuelle impossible","No se puede deshacer por separado","Нельзя отменить отдельно","개별 실행 취소 불가")
add("上级设置","Parent setting","上層設定","Übergeordnete Option","Réglage parent","Ajuste superior","Родительская настройка","상위 설정")
