-- Same column order and lookup as data/ui_locale.lua, loaded before first login.
local cols={zhCN=1,enUS=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8}
local index=cols[GetLocale()] or 2
-- Without the main UI string table the client falls back to the keys.
local loaded=next(DFUI.UIStrings)~=nil
local function add(...)
    if loaded then DFUI.UIStrings[arg[1]]=arg[index] end
end
add("选一个界面方案","Choose a layout","選一個介面配置","Layout auswählen","Choisissez une disposition","Elige un diseño","Выберите макет","화면 배치 선택")
add("看看会改什么","See what changes","看看會改什麼","Änderungen ansehen","Voir les changements","Ver los cambios","Что изменится","변경 내용 보기")
add("日常探索","Exploration","日常探索","Erkundung","Exploration","Exploración","Исследование","일상 탐험")
add("副本与团队","Dungeons & raids","副本與團隊","Dungeons & Raids","Donjons et raids","Mazmorras y bandas","Группы и рейды","던전 및 공격대")
add("小屏幕","Small screens","小螢幕","Kleine Bildschirme","Petits écrans","Pantallas pequeñas","Малые экраны","작은 화면")
add("跳过，保持现在的界面","Skip and keep my UI","略過，保留目前介面","Überspringen und UI behalten","Passer et garder mon interface","Omitir y conservar mi interfaz","Пропустить и оставить интерфейс","건너뛰고 현재 UI 유지")
add("增益图标大小","Buff icon size","增益圖示大小","Buffsymbolgröße","Icônes des bonus","Iconos de beneficio","Значки бафов","강화 아이콘 크기")
add("自动操作默认关闭","Automation off by default","自動操作預設關閉","Automatik standardmäßig aus","Automatismes désactivés","Automatismos desactivados","Автоматизация отключена","자동 실행 기본값 꺼짐")

-- Welcome cards. The two values below each heading follow its reading order.
add("选中卡显示应用值，其余显示基础值","Selected card shows final values, others show defaults","已選卡顯示套用值，其餘顯示基礎值","Auswahl zeigt Endwerte, sonst Basiswerte","Choix actuel après réglages, autres par défaut","Selección con ajustes, demás sin cambios","Выбрано с правками, остальное без них","선택한 카드는 적용값, 나머지는 기본값")
add("卡片显示基础值","Cards show base layouts","卡片顯示基礎值","Karten zeigen Basiswerte","Cartes de base","Tarjetas con valores base","Базовые значения","기본 배치 표시")
add("保留 %d 项手改","Manual edits kept %d","保留 %d 項手動調整","Manuelle Änderungen behalten %d","Réglages conservés %d","Cambios conservados %d","Сохранено правок %d","직접 수정한 설정 %d개 유지")
add("玩家 / 目标","Player / Target","玩家 / 目標","Spieler / Ziel","Joueur / Cible","Jugador / Objetivo","Игрок / Цель","플레이어 / 대상")
add("中下两侧","Below, both sides","中下兩側","Seitlich unten","Bas, des deux côtés","Abajo, a los lados","Внизу по бокам","중앙 아래 양쪽")
add("中下靠近两边","Low, near edges","中下靠近兩邊","Unten am Rand","Bas, près des bords","Abajo, al borde","Внизу у краёв","아래 양쪽 가장자리")
add("左上","Top left","左上","Links oben","Haut gauche","Arriba izq.","Верх слева","왼쪽 위")
add("上中","Top center","上中","Oben mittig","Haut centre","Arriba","Вверху","위 중앙")
add("右上","Top right","右上","Rechts oben","Haut droite","Arriba der.","Верх справа","오른쪽 위")
add("左中","Left","左中","Links","À gauche","Izquierda","Слева","왼쪽 중앙")
add("正中","Center","正中","Mitte","Centre","Centro","В центре","중앙")
add("右中","Right","右中","Rechts","À droite","Derecha","Справа","오른쪽 중앙")
add("左下","Lower left","左下","Links unten","Bas gauche","Abajo izq.","Низ слева","왼쪽 아래")
add("下中","Low center","下中","Unten mittig","Bas centre","Abajo","Внизу","아래 중앙")
add("右下","Lower right","右下","Rechts unten","Bas droite","Abajo der.","Низ справа","오른쪽 아래")
add("主条 / 额外条","Main bar / Extra","主列 / 額外列","Leiste / Zusatz","Barre / Extras","Barra / Extras","Панель / Доп.","주 단축바 / 추가")
add("团框 / 每列人数","Raid / Per column","團隊框 / 每列人數","Raid / Je Spalte","Raid / Colonne","Banda / Columna","Рейд / В столбце","공격대 / 열당")
add("姓名板宽 × 血条高","Nameplate HP bar","名條寬 × 血條高","Plakette · LP","PV de la plaque","Vida de la placa","ОЗ индикатора","이름표 생명력 바")
add("姓名板宽度 × 血条高度","Nameplate width × Health bar height","名條寬度 × 血條高度","Plakettenbreite × Lebensbalkenhöhe","Largeur de plaque × Hauteur de la barre de vie","Ancho de placa × Alto de la barra de salud","Ширина индикатора × Высота полосы здоровья","이름표 너비 × 생명력 바 높이")
add("额外动作条数量","Extra action bars","額外快捷列數量","Zusätzliche Aktionsleisten","Barres d’action supplémentaires","Barras de acción adicionales","Дополнительные панели команд","추가 단축바 수")
add("增益大小 / 小地图","Buff size / Map","增益大小 / 小地圖","Buff / Minikarte","Bonus / Minicarte","Benef. / Minimapa","Баф / Миникарта","강화 크기 / 지도")
