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

add("无法单独撤销","Can't undo separately","無法單獨復原","Nicht einzeln rückgängig","Annulation individuelle impossible","No se puede deshacer por separado","Нельзя отменить отдельно","개별 실행 취소 불가")
add("上级设置","Parent setting","上層設定","Übergeordnete Option","Réglage parent","Ajuste superior","Родительская настройка","상위 설정")
