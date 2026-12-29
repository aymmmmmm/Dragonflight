-- zhCN, enUS, zhTW, deDE, frFR, esES, ruRU, koKR
local cols={zhCN=1,enUS=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8}
local index=cols[GetLocale()] or 2
-- Without the main UI string table the client falls back to the keys.
local loaded=next(DFUI.UIStrings)~=nil
local function add(...)
    if loaded then DFUI.UIStrings[arg[1]]=arg[index] end
end
add("文字与缩放","Text & scale","文字與縮放","Text & Größe","Texte et échelle","Texto y escala","Текст и масштаб","글자 및 배율")
add("全局外观","Global appearance","全域外觀","Globales Aussehen","Apparence globale","Aspecto global","Общий вид","전체 외형")
add("只更改跟随项。点击右侧数量，查看单独设置或恢复跟随。","Only linked items change. Click a count to view or relink custom settings.","只變更跟隨項目。點選右側數量，檢視個別設定或恢復跟隨。","Nur verknüpfte Werte ändern sich. Anzahl anklicken, um sie zu prüfen oder neu zu verknüpfen.","Seuls les éléments liés changent. Cliquez sur le nombre pour les voir ou les réassocier.","Solo cambian los ajustes vinculados. Pulsa el número para verlos o volver a vincularlos.","Меняются только связанные настройки. Нажмите на число для просмотра или привязки.","연동 항목만 변경됩니다. 오른쪽 숫자를 눌러 개별 설정을 확인하거나 다시 연동하세요.")
add("界面深色强度","UI darkness","介面深色強度","UI-Abdunklung","Assombrissement","Oscuridad de la interfaz","Затемнение UI","화면 어둡기")
add("框体染色","Frame tint","框架染色","Rahmenfarbe","Teinte des cadres","Tinte de marcos","Цвет рамок","프레임 색조")
add("强调色","Accent color","強調色","Akzentfarbe","Couleur d’accent","Color de acento","Цвет акцента","강조 색상")
add("%d 处跟随 · %d 处单独设置","%d linked · %d custom","%d 處跟隨 · %d 處單獨設定","%d verknüpft · %d separat","%d liés · %d personnalisés","%d vinculados · %d propios","Общих %d · своих %d","연동 %d개 · 개별 설정 %d개")
add("恢复跟随","Relink","恢復跟隨","Verknüpfen","Rattacher","Vincular","Связать","다시 연동")
add("在姓名板页修改","Edit on the Nameplates page","在名條頁修改","Bei Namensplaketten ändern","Modifier dans les barres d’info","Editar en Placas de nombre","Изменить в разделе индикаторов","이름표 페이지에서 변경")
add("模块自定色","Module default color","模組自訂色","Standardfarbe des Moduls","Couleur par défaut du module","Color predeterminado del módulo","Цвет модуля по умолчанию","모듈 기본 색상")
add("单独设置","Custom","單獨設定","Individuell","Personnalisé","Personalizado","Свой цвет","개별 설정")
if loaded then
    DFUI.UIStrings.globalDarkMode=DFUI.UIStrings["界面深色强度"]
    DFUI.UIStrings.globalFrameTint=DFUI.UIStrings["框体染色"]
    DFUI.UIStrings.globalAccentColor=DFUI.UIStrings["强调色"]
    DFUI.UIStrings.globalLookOverrides=DFUI.UIStrings["单独设置"]
end
add("%d 跟随 · %d 模块色 · %d 单独","%d linked · %d default · %d custom","%d 跟隨 · %d 模組色 · %d 單獨","%d global · %d Standard · %d separat","%d liés · %d par défaut · %d perso.","%d globales · %d de serie · %d propios","Общих %d · базовых %d · своих %d","연동 %d · 모듈 기본 %d · 개별 %d")
add("文字与窗口","Text and window","文字與視窗","Text und Fenster","Texte et fenêtre","Texto y ventana","Текст и окно","글자 및 창")
add("标准 100% · 紧凑 85% · 调整字号后需重载","Normal 100% · Compact 85% · Reload after resizing text","標準 100% · 精簡 85% · 調整字級後需重載","Normal 100% · Kompakt 85% · Schriftgröße erst nach Neuladen","Normal 100% · Compact 85% · Rechargez après le changement de taille du texte","Normal 100% · Compacta 85% · Recarga si cambias la letra","Обычное 100% · Компактное 85% · Для шрифта нужна перезагрузка","기본 100% · 간소화 85% · 글자 크기 변경 후 재시작 필요")
add("客户端界面缩放 %.2f","Client UI scale %.2f","用戶端介面縮放 %.2f","UI-Skalierung im Spiel %.2f","Échelle de l’interface du jeu %.2f","Escala de interfaz del juego %.2f","Масштаб интерфейса игры %.2f","게임 UI 배율 %.2f")
add("单独调整职业与能量颜色","Customize class and resource colors","單獨調整職業與能量顏色","Klassen- und Ressourcenfarben anpassen","Personnaliser les couleurs des classes et ressources","Personalizar colores de clases y recursos","Настроить цвета классов и ресурсов","직업 및 자원 색상 개별 설정")
