-- Local to the HUD inspector. Do not change labels on the full settings page.
local cols={zhCN=1,enUS=2,zhTW=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8}
local index=cols[GetLocale()] or 2
local words={}
local function add(...)
    words[arg[1]]=arg[index]
end
DFUI.gui.EditPanelText=function(key) return words[key] or DFUI.L(key) end
add("框体设置","Frame options","框架設定","Rahmenoptionen","Options du cadre","Opciones del marco","Настройки рамки","프레임 설정")
add("打开设置页","Open settings","開啟設定頁","Einstellungen","Réglages","Abrir ajustes","К настройкам","설정 열기")
add("继续编辑","Resume editing","繼續編輯","Weiter bearbeiten","Reprendre","Seguir editando","Продолжить","편집 계속")
add("请先继续或放弃上次调整。","Resume or discard the previous draft first.","請先繼續或放棄上次調整。","Zuerst den alten Entwurf fortsetzen oder verwerfen.","Reprenez ou supprimez le brouillon précédent.","Retoma o descarta el borrador anterior.","Продолжите или отмените прошлую правку.","먼저 이전 편집을 계속하거나 취소하세요.")
add("姓名板样例","Nameplate sample","名條範例","Namensplakette","Modèle de barre","Placa de muestra","Образец индикатора","이름표 예시")
add("保存后请在设置页确认姓名板改动","Review plate changes in Settings after saving","儲存後請在設定頁確認名條變更","Nach Speichern Plakettenänderungen prüfen","Après sauvegarde, validez les barres","Tras guardar, revisa los cambios de placas","После сохранения проверьте индикаторы","저장 후 설정에서 이름표 변경 확인")
add("背包窗口","Bag window","背包視窗","Taschenfenster","Fenêtre des sacs","Ventana de bolsas","Окно сумок","가방 창")
add("成员宽高","Member dimensions","成員寬高","Mitgliedergröße","Taille des membres","Tamaño de miembros","Размер ячеек","공격대원 크기")
add("排列与间距","Layout and spacing","排列與間距","Anordnung und Abstand","Disposition et espacement","Distribución y espacio","Порядок и интервал","배치 및 간격")
add("文字与色块大小","Text and indicator size","文字與色塊大小","Text und Markierungen","Texte et indicateurs","Texto e indicadores","Текст и индикаторы","글자 및 표시 크기")
add("资源条位置与厚度","Power bar position and size","資源條位置與厚度","Position und Breite der Ressource","Position et taille de la ressource","Posición y grosor del recurso","Позиция и толщина ресурса","자원 바 위치 및 두께")
add("图标大小","Icon size","圖示大小","Symbolgröße","Taille des icônes","Tamaño de iconos","Размер значков","아이콘 크기")
add("光环位置","Aura position","光環位置","Auraposition","Position des auras","Posición de auras","Положение аур","효과 위치")
add("光环图标","Aura icon size","光環圖示","Aurasymbole","Icônes des auras","Iconos de aura","Значки аур","효과 아이콘")
add("框体大小","Frame size","框架大小","Rahmengröße","Taille du cadre","Tamaño del marco","Размер рамки","프레임 크기")
add("减益图标大小与位置","Debuff size and position","減益圖示大小與位置","Schwächungszauber","Taille et position des affaiblissements","Tamaño y posición de perjuicios","Размер и позиция эффектов","약화 효과 크기 및 위치")
add("团队标记大小与位置","Raid marker size and position","團隊標記大小與位置","Größe und Position der Markierung","Taille et position du marqueur","Tamaño y posición de marca","Размер и позиция метки","공격대 징표 크기 및 위치")
add("宽度与高度","Width and height","寬度與高度","Breite und Höhe","Largeur et hauteur","Ancho y alto","Ширина и высота","너비 및 높이")
add("目标放大与非目标透明度","Target zoom and fading","目標放大與非目標透明度","Zielzoom und Deckkraft","Zoom et opacité hors cible","Zoom y opacidad sin objetivo","Масштаб цели и прозрачность","대상 확대 및 비대상 투명도")
add("纵向位置","Vertical position","縱向位置","Vertikale Position","Position verticale","Posición vertical","Положение по вертикали","세로 위치")
add("文字大小与位置","Text size and position","文字大小與位置","Textgröße und Position","Taille et position du texte","Tamaño y posición del texto","Размер и положение текста","글자 크기 및 위치")
add("按钮文字大小与位置","Button text size and position","按鈕文字大小與位置","Größe und Lage der Tastenbeschriftung","Texte des boutons","Texto de botones","Подписи кнопок","버튼 글자 크기 및 위치")
add("排布","Layout","排列","Anordnung","Disposition","Distribución","Раскладка","배치")
add("翻页按钮大小与位置","Paging button size and position","翻頁按鈕大小與位置","Blättertasten","Boutons de page","Botones de página","Кнопки страниц","페이지 버튼 크기 및 위치")
add("装饰大小与位置","Art size and position","裝飾大小與位置","Größe und Lage der Verzierung","Taille et position du décor","Tamaño y posición del adorno","Размер и положение декора","장식 크기 및 위치")
add("宽高、字号与不透明度","Size, font and opacity","寬高、字級與不透明度","Größe, Schrift und Deckkraft","Taille, police et opacité","Tamaño, letra y opacidad","Размер, шрифт и непрозрачность","크기, 글꼴 및 불투명도")
add("大小、间距与不透明度","Size, spacing and opacity","大小、間距與不透明度","Größe, Abstand und Deckkraft","Taille, écart et opacité","Tamaño, espacio y opacidad","Размер, интервал и непрозрачность","크기, 간격 및 불투명도")
add("大小与不透明度","Size and opacity","大小與不透明度","Größe und Deckkraft","Taille et opacité","Tamaño y opacidad","Размер и непрозрачность","크기 및 불투명도")
add("缩放按钮大小与位置","Zoom button size and position","縮放按鈕大小與位置","Zoomtasten","Boutons de zoom","Botones de zoom","Кнопки масштаба","확대 버튼 크기 및 위치")
add("大小与文字位置","Size and text position","大小與文字位置","Größe und Textposition","Taille et position du texte","Tamaño y posición del texto","Размер и положение текста","크기 및 글자 위치")
add("点行名展开，＋/− 调整整组","Click a label to expand. +/− adjusts the group.","點列名展開，＋/− 調整整組","Name öffnet Details. +/− ändert die Gruppe.","Nom pour déplier, +/− pour le groupe","Pulsa el nombre para abrir. +/− ajusta el grupo.","Название раскрывает список. +/− меняет группу.","이름을 눌러 펼치고 +/−로 그룹 조절")
