-- Same column order and lookup as data/ui_locale.lua, loaded before first login.
local cols={zhCN=1,enUS=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8}
local index=cols[GetLocale()] or 2
-- Without the main UI string table the client falls back to the keys.
local loaded=next(DFUI.UIStrings)~=nil
local function add(...)
    if loaded then DFUI.UIStrings[arg[1]]=arg[index] end
end
add("看看会改什么","See what changes","看看會改什麼","Änderungen ansehen","Voir les changements","Ver los cambios","Что изменится","변경 내용 보기")
add("跳过，保持现在的界面","Skip and keep my UI","略過，保留目前介面","Überspringen und UI behalten","Passer et garder mon interface","Omitir y conservar mi interfaz","Пропустить и оставить интерфейс","건너뛰고 현재 UI 유지")
add("增益图标大小","Buff icon size","增益圖示大小","Buffsymbolgröße","Icônes des bonus","Iconos de beneficio","Значки бафов","강화 아이콘 크기")
add("自动操作默认关闭","Automation off by default","自動操作預設關閉","Automatik standardmäßig aus","Automatismes désactivés","Automatismos desactivados","Автоматизация отключена","자동 실행 기본값 꺼짐")
