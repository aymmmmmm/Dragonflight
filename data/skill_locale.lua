-- Localized captions share the same keys as the editor and the HUD.
local column=({zhCN=1,zhTW=2,enUS=3,deDE=4,frFR=5,esES=6,ruRU=7,koKR=8})[GetLocale()] or 3
local L={}
local rows={
    cooling={"仅冷却中","僅冷卻中","On cooldown","Auf Abklingzeit","En recharge","En reutilización","На перезарядке","재사용 대기 중"},
    readyOnly={"仅就绪","僅就緒","Ready only","Nur bereit","Disponible","Solo disponible","Готово","준비 완료"},
    hoverOnly={"鼠标悬停显示","滑鼠懸停顯示","On mouseover","Bei Mauszeiger","Au survol","Al pasar el ratón","При наведении","마우스 오버"},
    hostileOnly={"仅敌对目标","僅敵對目標","Hostile target","Feindliches Ziel","Cible hostile","Objetivo hostil","Враждебная цель","적 대상"},
    followGroup={"跟随分组","跟隨群組","Use group setting","Wie Gruppe","Selon le groupe","Usar grupo","Как у группы","그룹 설정"},
    displayRule={"显示条件","顯示條件","Show when","Anzeigebedingung","Affichage","Mostrar cuando","Показывать","표시 조건"},
    delay={"脱战延迟(秒)","脫戰延遲(秒)","Linger (s)","Nachlauf (s)","Délai (s)","Demora (s)","Задержка (с)","지연(초)"},
    idle={"脱战透明度%","脫戰透明度%","Idle alpha %","Ruhealpha %","Opacité %","Opacidad %","Вне боя %","비전투 %"},
    mount={"骑乘隐藏","騎乘隱藏","Hide mounted","Reiten aus","En selle, cacher","Ocultar montado","Скрыть верхом","탈것 숨김"},
    pop={"就绪放大","就緒放大","Ready pulse","Bereit-Puls","Zoom prêt","Pulso al estar listo","Вспышка","준비 시 확대"},
    preset={"分组预设","群組預設","Group preset","Gruppenprofil","Préréglage","Preajuste","Шаблон групп","그룹 설정"},
    classic={"经典常驻","經典常駐","Classic","Klassisch","Classique","Clásico","Классический","기본"},
    focusCombat={"战斗专注","戰鬥專注","Combat focus","Kampffokus","Combat","Combate","Бой","전투 집중"},
    moreDisplay={"高级设置","進階設定","Advanced","Erweitert","Avancé","Avanzado","Дополнительно","고급 설정"},
    lessDisplay={"收起高级设置","收起進階設定","Hide advanced","Weniger anzeigen","Masquer les options","Ocultar opciones","Свернуть","고급 설정 닫기"},
    undoPreset={"撤销预设","復原預設","Undo preset","Vorgabe zurücknehmen","Annuler le préréglage","Deshacer preajuste","Отменить шаблон","설정 되돌리기"},
    simCombat={"模拟战斗","模擬戰鬥","Simulate combat","Kampf simulieren","Simuler le combat","Simular combate","Имитация боя","전투 미리보기"},
    simCooldown={"模拟冷却","模擬冷卻","Simulate cooldown","Abklingzeit testen","Simuler la recharge","Simular recarga","Тест таймера","재사용 미리보기"},
    stopSim={"结束模拟","結束模擬","End preview","Vorschau beenden","Fin de la simulation","Finalizar prueba","Закончить тест","미리보기 종료"},
    dimHelp={"半透明图标表示当前不满足显示条件","半透明圖示表示目前不符合顯示條件","Dim icons are currently hidden in play.","Blasse Symbole sind im Spiel ausgeblendet.","Les icônes pâles sont masquées en jeu.","Los iconos tenues están ocultos en juego.","Бледные значки сейчас скрыты в игре.","흐린 아이콘은 현재 게임에서 숨겨집니다."},
    watchCombat={"战斗中隐藏怀表","戰鬥中隱藏懷錶","Hide watch in combat","Uhr im Kampf ausblenden","Masquer la montre en combat","Ocultar reloj en combate","Скрыть часы в бою","전투 중 시계 숨기기"},
    settings={"冷却设置","冷卻設定","Cooldown Settings","Abklingzeiten","Temps de recharge","Reutilizaciones","Время восстановления","재사용 대기시간 설정"},
    manager={"冷却管理器","冷卻管理器","Cooldown Manager","Abklingzeitmanager","Gestionnaire de recharge","Gestor de reutilización","Управление восстановлением","재사용 대기시간 관리자"},
    advanced={"高级冷却设置","進階冷卻設定","Advanced cooldown settings","Erweiterte Einstellungen","Réglages avancés","Ajustes avanzados","Расширенные настройки","고급 설정"},
    edit={"编辑模式","編輯模式","Edit Mode","Bearbeitungsmodus","Mode édition","Modo edición","Режим редактирования","편집 모드"},
    hudHint={"单击选中后滚轮缩放 · 拖动调整位置","點擊選取後滾輪縮放 · 拖曳調整位置","Click to select, then scroll to resize. Drag to move.","Zum Auswählen klicken, dann per Mausrad skalieren. Zum Verschieben ziehen.","Cliquez puis utilisez la molette pour redimensionner. Glissez pour déplacer.","Haz clic y usa la rueda para cambiar el tamaño. Arrastra para mover.","Щёлкните, затем меняйте размер колесом. Перетащите для перемещения.","클릭하여 선택한 후 휠로 크기 조절 · 드래그하여 이동"},
    options={"打开选项","開啟選項","Open options","Optionen","Options","Opciones","Настройки","설정 열기"},
    unknown={"显示未学会的技能","顯示未學會的技能","Show unlearned spells","Ungelernte Zauber","Sorts non appris","Hechizos sin aprender","Неизученные заклинания","배우지 않은 주문 표시"},
    team={"团队增益","團隊增益","Group buffs","Gruppenstärkungen","Améliorations de groupe","Beneficios de grupo","Эффекты группы","파티 강화 효과"},
    need={"至少需要两项已学团队增益","需要兩項已學團隊增益","Requires two known group buffs","Zwei Gruppenstärkungen nötig","Deux améliorations requises","Se necesitan dos beneficios","Нужно знать два эффекта группы","파티 강화 효과 2개 필요"},
    items={"物品","物品","Items","Gegenstände","Objets","Objetos","Предметы","아이템"},
    shown={"显示","顯示","Shown","Angezeigt","Affichés","Visibles","Показаны","표시"},
    none={"不显示","不顯示","Not shown","Ausgeblendet","Masqués","Ocultos","Скрыты","숨김"},
    restore={"恢复","還原","Revert","Zurück","Rétablir","Revertir","Вернуть","복원"},
    newAlert={"添加新提醒","新增提醒","Add new alert","Neuer Hinweis","Nouvelle alerte","Añadir alerta","Новое оповещение","새 알림 추가"},
    addAlert={"添加提醒","新增提醒","Add alert","Hinzufügen","Ajouter","Añadir aviso","Добавить","알림 추가"},
    editAlert={"编辑提醒","編輯提醒","Edit alert","Bearbeiten","Modifier","Editar aviso","Изменить","알림 편집"},
    clear={"清除所有提醒","清除所有提醒","Clear all alerts","Alle entfernen","Tout supprimer","Borrar avisos","Удалить все","모든 알림 삭제"},
    type={"提醒类型","提醒類型","Alert type","Hinweistyp","Type d’alerte","Tipo de aviso","Тип оповещения","알림 유형"},
    event={"触发时机","觸發時機","Trigger","Auslöser","Déclenchement","Activación","Событие","발동 조건"},
    visual={"视觉","視覺","Visual","Visuell","Visuel","Visual","Визуальное","시각"},
    sound={"声音","聲音","Sound","Ton","Son","Sonido","Звук","소리"},
    visualType={"视觉效果","視覺效果","Visual effect","Visueller Effekt","Effet visuel","Efecto visual","Визуальный эффект","시각 효과"},
    soundType={"音效类型","音效類型","Sound type","Soundeffekt","Effet sonore","Efecto de sonido","Звуковой эффект","소리 유형"},
    assign={"移至","移至","Move to","Verschieben nach","Déplacer vers","Mover a","Переместить в","이동"},
    new={"新建布局","新增配置","New layout","Neues Layout","Nouvelle disposition","Nuevo diseño","Новая раскладка","새 배치"},
    copy={"复制布局","複製配置","Copy layout","Kopie","Copier","Copiar","Копировать","배치 복사"},
    rename={"重命名","重新命名","Rename","Umbenennen","Renommer","Renombrar","Переименовать","이름 변경"},
    delete={"删除布局","刪除配置","Delete layout","Layout löschen","Supprimer","Eliminar","Удалить","배치 삭제"},
    import={"导入布局","匯入配置","Import layout","Importieren","Importer","Importar","Импорт","가져오기"},
    export={"导出布局","匯出配置","Export layout","Exportieren","Exporter","Exportar","Экспорт","내보내기"},
    invalid={"请输入有效且不重复的值","請輸入有效且不重複的值","Invalid or duplicate entry","Ungültig oder doppelt","Saisie invalide ou doublon","Valor inválido o repetido","Ошибка или повтор","잘못되었거나 중복된 값"},
    cancel={"取消","取消","Cancel","Abbrechen","Annuler","Cancelar","Отмена","취소"},
    ok={"确定","確定","OK","OK","OK","Aceptar","OK","확인"},
    save={"保存","儲存","Save","Speichern","Enregistrer","Guardar","Сохранить","저장"},
    width={"条宽","條寬","Bar width","Breite","Largeur","Ancho","Ширина","너비"},
    barHeight={"条高","條高","Bar height","Höhe","Hauteur","Altura","Высота","높이"},
    barColor={"进度条颜色","進度條顏色","Bar color","Balkenfarbe","Couleur de barre","Color de barra","Цвет полосы","막대 색상"},
    autoHeight={"恢复自动条高","恢復自動條高","Use auto height","Auto-Höhe","Hauteur auto","Altura automática","Автовысота","자동 높이 복원"},
    defaultColor={"恢复默认颜色","恢復預設顏色","Default color","Standardfarbe","Couleur par défaut","Color original","Исходный цвет","기본 색상 복원"},
    auto={"自动","自動","Auto","Auto","Auto","Auto","Авто","자동"},
    reverse={"反向","反向","Reverse","Umkehren","Inverser","Invertir","Обратно","반대로"},
    tooltip={"鼠标提示","滑鼠提示","Tooltips","Tooltips","Infobulles","Descripciones","Подсказки","툴팁"},
    content={"条内容","條內容","Contents","Inhalt","Contenu","Contenido","Содержимое","내용"},
    name={"名称","名稱","Name","Name","Nom","Nombre","Название","이름"},
    icon={"图标","圖示","Icon","Symbol","Icône","Icono","Значок","아이콘"},
    emptySlot={"空饰品栏位","空飾品欄位","Empty trinket slot","Freier Schmuckplatz","Bijou vide","Abalorio vacío","Пустой слот","빈 장신구 칸"},
    link={"关联效果","關聯效果","Link aura","Aura verknüpfen","Lier un effet","Vincular aura","Связать эффект","효과 연결"},
    forever={"无限","無限","Forever","Forever","Forever","Forever","Forever","Forever"},
    skipped={"未映射项","未映射項","Unmapped entries","Nicht zugeordnet","Non associés","Sin asignar","Без соответствия","매핑되지 않은 항목"},
    full={"布局已满，请先删除一个自定义布局","配置已滿，請先刪除一個配置","Layout limit reached","Layoutlimit erreicht","Limite de configurations atteinte","Límite de diseños alcanzado","Достигнут предел макетов","레이아웃 한도에 도달했습니다"},
    voice={"朗读技能名","朗讀技能名","Speak spell name","Zaubername","Lire le nom","Leer el nombre","Озвучить название","주문 이름 읽기"},
    title={"技能提醒","技能提醒","Skill alerts","Fähigkeitshinweise","Alertes de sorts","Avisos de facultades","Оповещения умений","기술 알림"},
    open={"设置提醒","設定提醒","Edit alerts","Anpassen","Configurer","Configurar","Настроить","알림 설정"},
    on={"已启用","已啟用","Enabled","Aktiv","Activé","Activado","Включено","켜짐"},
    off={"已关闭","已關閉","Disabled","Inaktiv","Désactivé","Desactivado","Выключено","꺼짐"},
    move={"移动分组","移動群組","Move groups","Verschieben","Déplacer","Mover grupos","Переместить","그룹 이동"},
    done={"完成移动","完成移動","Done moving","Fertig","Terminer","Terminar","Готово","완료"},
    essential={"重要技能冷却","重要技能冷卻","Essential","Wichtig","Essentiels","Esenciales","Основные","주요 기술"},
    utility={"效能技能冷却","輔助技能冷卻","Utility","Hilfsfähigkeiten","Utilitaires","Utilidad","Вспомогательные","보조 기술"},
    icons={"追踪的增益效果","追蹤的增益效果","Aura icons","Aurasymbole","Icônes d’aura","Iconos de aura","Значки аур","효과 아이콘"},
    bars={"追踪的状态栏","追蹤的狀態列","Timer bars","Zeitleisten","Barres de durée","Barras de tiempo","Полосы времени","시간 막대"},
    spell={"法术书","法術書","Spellbook","Zauberbuch","Grimoire","Libro de hechizos","Книга заклинаний","마법책"},
    item={"装备与背包","裝備與背包","Gear and bags","Ausrüstung","Objets","Objetos","Предметы","장비 및 가방"},
    buff={"自身增益","自身增益","My buffs","Eigene Buffs","Mes bonus","Mis beneficios","Мои усиления","내 강화 효과"},
    debuff={"自身减益","自身減益","My debuffs","Eigene Debuffs","Mes malus","Mis perjuicios","Мои ослабления","내 약화 효과"},
    target={"目标减益","目標減益","Target debuffs","Zieldebuffs","Malus de la cible","Perjuicios del objetivo","Ослабления цели","대상 약화 효과"},
    tracked={"已追踪","已追蹤","Tracked","Verfolgt","Suivi","En seguimiento","Отслеживание","추적 중"},
    search={"输入搜索文本","輸入搜尋文字","Search by name","Name suchen","Rechercher","Buscar nombre","Поиск по имени","이름 검색"},
    exact={"按全名添加","依全名新增","Add exact name","Namen hinzufügen","Ajouter par nom","Añadir por nombre","По имени","이름으로 추가"},
    add={"添加","新增","Add","Hinzufügen","Ajouter","Añadir","Добавить","추가"},
    remove={"移除","移除","Remove","Entfernen","Retirer","Quitar","Убрать","제거"},
    swap={"换组","換組","Move group","Gruppe ändern","Changer","Cambiar grupo","В другую группу","그룹 변경"},
    show={"显示","顯示","Show","Zeigen","Afficher","Mostrar","Показать","표시"},
    hide={"隐藏","隱藏","Hide","Verbergen","Masquer","Ocultar","Скрыть","숨기기"},
    hidden={"已隐藏","已隱藏","Hidden","Aus","Masqué","Oculto","Скрыто","숨김"},
    empty={"从左侧选择要追踪的技能或效果","從左側選取要追蹤的技能或效果","Select a spell or aura on the left","Links einen Eintrag wählen","Sélectionnez un effet à gauche","Selecciona un efecto a la izquierda","Выберите эффект слева","왼쪽에서 기술이나 효과를 선택하세요"},
    rules={"提醒规则","提醒規則","Alerts","Hinweise","Alertes","Avisos","Оповещения","알림 규칙"},
    ready={"冷却结束","冷卻結束","Ready","Bereit","Disponible","Disponible","Готово","재사용 가능"},
    start={"进入冷却","開始冷卻","On cooldown","Abklingzeit","En recharge","En reutilización","Перезарядка","재사용 대기"},
    proc={"技能触发","技能觸發","Activation","Auslösung","Activation","Activación","Срабатывание","발동"},
    gain={"获得效果","獲得效果","Applied","Erhalten","Appliqué","Aplicado","Наложение","효과 획득"},
    loss={"效果消失","效果消失","Removed","Verloren","Dissipé","Eliminado","Снятие","효과 사라짐"},
    soon={"剩余秒数","剩餘秒數","Seconds left","Restzeit (s)","Secondes","Segundos","Осталось (с)","남은 초"},
    flash={"闪光","閃光","Flash","Blitzen","Flash","Destello","Вспышка","섬광"},
    ants={"流光","流光","Glow","Leuchten","Lueur","Brillo","Свечение","테두리"},
    center={"中央弹出","中央彈出","Center pop-up","Mittige Einblendung","Alerte au centre","Aviso central","В центре экрана","화면 중앙 알림"},
    bell={"团队警示音","團隊警示音","Raid warning","Schlachtzug","Alerte de raid","Aviso de banda","Рейд","공격대 경보"},
    warning={"失败音","失敗音","Quest failed","Fehlschlag","Échec","Fallo","Ошибка","실패음"},
    note={"任务音","任務音","Quest sound","Questton","Quête","Misión","Задание","퀘스트음"},
    preview={"预览","預覽","Test","Test","Essai","Probar","Тест","미리보기"},
    gold={"金","金","Gold","Gold","Or","Oro","Золото","금색"},
    cyan={"青","青","Cyan","Cyan","Cyan","Cian","Бирюза","청록"},
    red={"红","紅","Red","Rot","Rouge","Rojo","Красн.","빨강"},
    green={"绿","綠","Green","Grün","Vert","Verde","Зелён.","녹색"},
    blue={"蓝","藍","Blue","Blau","Bleu","Azul","Синий","파랑"},
    always={"始终显示","總是顯示","Always","Immer","Toujours","Siempre","Всегда","항상 표시"},
    combat={"仅战斗","只在戰鬥","Combat only","Im Kampf","En combat","En combate","В бою","전투 중"},
    vertical={"纵向","垂直","Vertical","Vertikal","Vertical","Vertical","Вертикально","세로"},
    horizontal={"横向","水平","Horizontal","Horizontal","Horizontal","Horizontal","Горизонтально","가로"},
    size={"图标大小","圖示大小","Icon size","Größe","Taille","Tamaño","Размер","아이콘 크기"},
    limit={"每行数量","每行數量","Per line","Pro Reihe","Par ligne","Por línea","В ряду","줄당 개수"},
    gap={"间距","間距","Spacing","Abstand","Espacement","Espacio","Интервал","간격"},
    alpha={"不透明度","不透明度","Opacity","Deckkraft","Opacité","Opacidad","Непрозр.","불투명도"},
    timer={"倒计时","倒數計時","Timer","Timer","Durée","Tiempo","Таймер","시간"},
    inactive={"只看生效","只看生效","Active only","Nur aktiv","Actifs seuls","Solo activos","Активные","활성만"},
    reset={"重置布局","重設配置","Reset layout","Zurücksetzen","Réinitialiser","Restablecer","Сброс вида","배치 초기화"},
    section1={"把最常用的输出或治疗技能拖到这里。主图标组会显示它们还要多久才能再次使用。","把常用的攻擊或治療技能拖到這裡。主要圖示會顯示剩餘冷卻時間。","Drag core attacks or heals here to see when they will be ready in the main row.","Ziehe wichtige Angriffe oder Heilzauber hierher. Die Hauptreihe zeigt die verbleibende Abklingzeit.","Glissez ici vos attaques ou soins principaux pour suivre leur recharge dans la rangée principale.","Arrastra aquí tus ataques o curas principales para ver su reutilización en la fila principal.","Перетащите сюда основные атаки и заклинания лечения, чтобы видеть их восстановление в главном ряду.","주로 쓰는 공격이나 치유 기술을 여기로 끌어 주 아이콘 줄에서 재사용 대기시간을 확인하세요."},
    section2={"把打断、控制、保命等技能拖到这里，单独看它们何时可用。你可以在编辑模式中单独调整这组图标的大小和位置。","把中斷、控場或保命技能拖到這裡，分開查看冷卻時間。可在編輯模式中調整這組圖示的大小和位置。","Drag interrupts, crowd control and defensive abilities here. In Edit Mode you can move and resize this row separately.","Ziehe Unterbrechungen, Kontroll- und Schutzfähigkeiten hierher. Im Bearbeitungsmodus kannst du Position und Größe dieser Reihe separat ändern.","Déposez ici interruptions, contrôles et défenses. Le mode édition permet de déplacer et redimensionner cette rangée séparément.","Arrastra aquí interrupciones, control y defensivos. En modo edición puedes mover y ajustar esta fila por separado.","Поместите сюда прерывания, контроль и защитные способности. В режиме редактирования можно отдельно настроить размер и положение ряда.","차단, 군중 제어, 생존기를 여기로 끌어 놓으세요. 편집 모드에서 이 줄의 크기와 위치를 따로 조절할 수 있습니다."},
    section3={"用图标看效果是否生效。能读取持续时间时，数字显示还剩多久。想看进度条就拖到「追踪的状态栏」。","以圖示查看效果是否生效。若有持續時間，數字會顯示剩餘秒數。拖到「追蹤的狀態列」可改用進度條。","Icons show active effects and their remaining time when available. Drag an effect to Timer bars to track it as a bar.","Symbole zeigen aktive Effekte und, wenn verfügbar, die Restzeit. Ziehe einen Effekt zu den Zeitleisten, um ihn als Balken zu sehen.","Les icônes indiquent les effets actifs et le temps restant si disponible. Déplacez un effet vers les barres de durée pour changer son affichage.","Los iconos muestran los efectos activos y el tiempo restante si se conoce. Arrástralos a Barras de tiempo para cambiar la vista.","Значки показывают активные эффекты и оставшееся время, если оно известно. Чтобы видеть полосу, перетащите эффект на шкалу времени.","활성 효과와 확인 가능한 남은 시간을 아이콘으로 표시합니다. 시간 막대로 끌면 막대로 바뀝니다."},
    section4={"把效果拖到这里，用横条看它还会持续多久。横条表示效果的剩余时间，技能本身的冷却请看技能页。","把效果拖到這裡，以橫條查看剩餘持續時間。技能本身的冷卻請查看技能頁。","Drag an effect here to see its remaining duration as a bar. The spell tab tracks the ability cooldown.","Ziehe einen Effekt hierher, um seine Restdauer als Balken zu sehen. Die Abklingzeit findest du im Zauberreiter.","Glissez ici un effet pour afficher sa durée restante sous forme de barre. La recharge se trouve dans l’onglet des sorts.","Arrastra un efecto aquí para ver su duración en una barra. La pestaña de hechizos muestra la reutilización.","Перетащите эффект сюда, чтобы видеть оставшееся время на полосе. Восстановление способности показано на вкладке заклинаний.","효과를 여기로 끌면 남은 지속시간을 막대로 표시합니다. 기술의 재사용 대기시간은 기술 탭에서 확인하세요."},
    section5={"这里列出可追踪的装备和背包物品。拖到上面任一冷却组才会显示冷却，拖回来即可停止追踪。","將裝備或背包物品拖到上方任一冷卻群組以追蹤冷卻，拖回即可停止。","Drag an equipped or bag item to either cooldown group above to track it. Drag it back to stop.","Ziehe einen Gegenstand in eine der beiden oberen Gruppen, um seine Abklingzeit zu sehen. Ziehe ihn zurück, um ihn auszublenden.","Glissez un objet équipé ou du sac dans un groupe de recharge au-dessus pour le suivre. Ramenez-le ici pour arrêter.","Arrastra un objeto a uno de los dos grupos superiores para seguir su reutilización. Devuélvelo aquí para dejar de seguirlo.","Перетащите предмет в одну из двух групп выше, чтобы следить за восстановлением. Верните его сюда, чтобы скрыть.","장비나 가방 아이템을 위의 두 그룹 중 하나로 끌면 재사용 대기시간이 표시됩니다. 다시 가져오면 추적이 중단됩니다."},
    section6={"这里的技能不会显示在提醒区。拖到上面的冷却组即可重新显示，灰色图标表示尚未学会。","這些技能不會顯示。拖到上方冷卻群組即可顯示，灰色代表尚未學會。","These spells are hidden. Drag one to a cooldown group to show it. Grey icons indicate unlearned spells.","Diese Zauber sind ausgeblendet. Ziehe sie in eine Gruppe, um sie anzuzeigen. Graue Zauber sind noch nicht erlernt.","Ces sorts sont masqués. Glissez-les dans un groupe pour les afficher. Les sorts grisés ne sont pas encore appris.","Estos hechizos están ocultos. Arrástralos a un grupo para mostrarlos. Los grises aún no se han aprendido.","Чтобы показать скрытую способность, перетащите её в группу выше. Серые значки обозначают неизученные способности.","숨긴 기술을 위 그룹으로 끌면 다시 표시됩니다. 회색은 아직 배우지 않은 기술입니다."},
    section7={"把物品拖到图标组或状态栏组，首次关联时输入它触发的增益全名。要看物品冷却，请切到技能页。","將物品拖到圖示或狀態列群組，首次連結時輸入它觸發的增益全名。","Drag an item to icons or bars. When linking it for the first time, type the exact name of its buff.","Ziehe einen Gegenstand zu den Symbolen oder Balken. Gib beim ersten Verknüpfen den genauen Namen des Stärkungszaubers ein.","Glissez un objet vers les icônes ou les barres. À la première association, saisissez le nom exact de son amélioration.","Arrastra un objeto a los iconos o barras. Al vincularlo por primera vez, escribe el nombre exacto del beneficio.","Перетащите предмет к значкам или полосам. При первой привязке введите точное название эффекта.","아이템을 아이콘이나 막대 그룹으로 끌고 처음 연결할 때 강화 효과의 정확한 이름을 입력하세요."},
    section8={"这里的效果不会显示。拖到图标组或状态栏组，就能重新追踪。","這些效果不會顯示。拖到圖示或狀態列群組即可重新追蹤。","Drag a hidden effect back to icons or bars to track it again.","Ziehe einen ausgeblendeten Effekt zu den Symbolen oder Balken, um ihn wieder zu sehen.","Ramenez un effet masqué dans les icônes ou les barres pour le suivre à nouveau.","Devuelve un efecto oculto a los iconos o barras para seguirlo de nuevo.","Перетащите скрытый эффект к значкам или полосам, чтобы вернуть его.","숨긴 효과를 아이콘이나 막대 그룹으로 끌면 다시 추적합니다."},
    section9={"在队伍或团队框体上查看这些增益。把不需要的图标拖到下方「不显示」。","在隊伍或團隊框架查看增益。將不需要的圖示拖到下方即可隱藏。","These buffs appear on group frames. Drag one down to hide it.","Diese Stärkungszauber erscheinen auf Gruppenrahmen. Ziehe sie nach unten, um sie auszublenden.","Ces améliorations apparaissent sur les cadres de groupe. Glissez-les en bas pour les masquer.","Estos beneficios aparecen en los marcos del grupo. Arrástralos abajo para ocultarlos.","Эти эффекты видны на рамках группы. Перетащите их вниз, чтобы скрыть.","파티 또는 공격대 프레임에 표시되는 강화 효과입니다. 아래로 끌면 숨겨집니다."},
    section10={"这些增益已从队伍和团队框体隐藏。拖回「显示」即可恢复。","這些增益已從隊伍和團隊框架隱藏。拖回上方即可恢復。","These buffs are hidden on group frames. Drag them up to show them again.","Diese Effekte sind auf Gruppenrahmen ausgeblendet. Ziehe sie nach oben, um sie wieder anzuzeigen.","Ces améliorations sont masquées sur les cadres de groupe. Glissez-les en haut pour les rétablir.","Estos beneficios están ocultos en el grupo. Arrástralos arriba para mostrarlos.","Эти эффекты скрыты на рамках группы. Перетащите их вверх, чтобы вернуть.","파티 및 공격대 프레임에서 숨긴 강화 효과입니다. 위로 끌면 다시 표시됩니다."},
    shortcutName={"技能提醒按钮","技能提醒按鈕","Skill alert button","Fähigkeitshinweise – Taste","Bouton des alertes de sorts","Botón de avisos de facultades","Кнопка оповещений умений","기술 알림 버튼"},
    shortcut={"显示快捷按钮","顯示快捷按鈕","Show shortcut","Schnellzugriff anzeigen","Afficher le raccourci","Mostrar acceso directo","Показывать кнопку","바로 가기 표시"},
    shortcutReset={"快捷按钮归位","快捷按鈕歸位","Reset shortcut position","Position zurücksetzen","Replacer le raccourci","Restablecer posición","Вернуть кнопку на место","바로 가기 위치 초기화"},
    shortcutUse={"左键开关提醒，右键打开冷却设置","左鍵開關提醒，右鍵開啟冷卻設定","Left-click to toggle alerts. Right-click for settings.","Linksklick schaltet Hinweise um. Rechtsklick öffnet die Einstellungen.","Clic gauche pour activer ou désactiver, clic droit pour les réglages.","Clic izquierdo para alternar avisos. Clic derecho para configurar.","ЛКМ — включить или выключить. ПКМ — настройки.","좌클릭으로 알림 전환, 우클릭으로 설정 열기"},
    shortcutDrag={"输入 /dfedit 移动怀表，齿轮菜单可隐藏或归位","輸入 /dfedit 移動懷錶，齒輪選單可隱藏或歸位","Move with /dfedit. Hide or reset from the cog menu.","Mit /dfedit verschieben. Zahnrad zum Ausblenden oder Zurücksetzen.","Déplacer via /dfedit. Masquer ou replacer via la roue dentée.","Mover con /dfedit. Ocultar o restablecer en el menú.","Перемещение через /dfedit. Скрытие и сброс в меню.","/dfedit에서 이동, 톱니바퀴 메뉴에서 숨기기 또는 초기화"},
    enablePrompt={"提醒已保存，启用冷却管理器？","提醒已儲存，啟用冷卻管理器？","Alert saved. Enable cooldowns?","Hinweis gespeichert. Anzeige aktivieren?","Alerte enregistrée. Activer le suivi ?","Aviso guardado. ¿Activar el gestor?","Сохранено. Включить оповещения?","알림 저장됨. 재사용 대기시간을 켤까요?"},
    locked={"请脱战后设置技能提醒","請脫離戰鬥後設定技能提醒","Edit alerts out of combat","Nur außerhalb des Kampfes","Réglages hors combat","Configura fuera de combate","Настройка вне боя","전투 후 설정하세요"},
}
for k,v in pairs(rows) do L[k]=v[column] end
if DFUI.SkillAlerts.voiceMissing then L.voice=L.voice.." ("..L.bell..")" end
L.sectionHelp={}
for i=1,10 do L.sectionHelp[i]=L["section"..i] end
L.groups={L.essential,L.utility,L.icons,L.bars}
L.colors={L.gold,L.cyan,L.red,L.green,L.blue}
L.views={L.always,L.combat,L.hidden,L.cooling,L.readyOnly,L.hoverOnly,L.hostileOnly}
local A=DFUI.SkillAlerts
A.soundGroups,A.soundFiles={},{}
local cn=column<=2
local function group(name,en,zh)
    table.insert(A.soundGroups,{label=cn and zh or en,id=name})
end
local function sound(name,en,zh)
    A.soundFiles[name]=DFUI:GetInfoOrCons("media").."sound\\skill\\"..name..".mp3"
    L[name]=cn and zh or en
    table.insert(A.soundGroups[table.getn(A.soundGroups)],name)
end
group("Animals","Animals","动物")
sound("AnimalsCat","Cat","猫")
sound("AnimalsChicken","Chicken","鸡")
sound("AnimalsCow","Cow","牛")
sound("AnimalsGnoll","Gnoll","豺狼人")
sound("AnimalsGoat","Goat","山羊")
sound("AnimalsLion","Lion","狮子")
sound("AnimalsPanther","Panther","豹")
sound("AnimalsRattlesnake","Rattlesnake","响尾蛇")
sound("AnimalsSheep","Sheep","绵羊")
sound("AnimalsWolf","Wolf","狼")
group("Devices","Devices","装置")
sound("DevicesBoatHorn","Boat Horn","船笛")
sound("DevicesAirHorn","Air Horn","气喇叭")
sound("DevicesBikeHorn","Bike Horn","自行车喇叭")
sound("DevicesCashRegister","Cash Register","收银机")
sound("DevicesJackpotBell","Jackpot Bell","中奖铃声")
sound("DevicesJackpotCoins","Jackpot Coins","硬币")
sound("DevicesJackpotFail","Jackpot Fail","未中奖")
sound("DevicesRotaryPhoneDial","Rotary Phone Dial","拨号声")
sound("DevicesRotaryPhoneRing","Rotary Phone Ring","电话铃")
sound("DevicesStovePipe","Stove Pipe","烟囱")
sound("DevicesTrashcanLid","Trashcan Lid","垃圾桶盖")
group("Impacts","Impacts","撞击")
sound("ImpactsAnvilStrike","Anvil Strike","铁砧")
sound("ImpactsBubbleSmash","Bubble Smash","气泡破裂")
sound("ImpactsLowThud","Low Thud","低沉撞击")
sound("ImpactsMetalClanks","Metal Clanks","金属碰撞")
sound("ImpactsMetalRattle","Metal Rattle","金属颤动")
sound("ImpactsMetalScrape","Metal Scrape","金属刮擦")
sound("ImpactsMetalWarble","Metal Warble","金属颤音")
sound("ImpactsPopClick","Pop Click","弹响")
sound("ImpactsStrangeClang","Strange Clang","怪异铿锵")
sound("ImpactsSwordScrape","Sword Scrape","剑刃摩擦")
group("Instruments","Instruments","乐器")
sound("InstrumentsBellRing","Bell Ring","铃响")
sound("InstrumentsBellTrill","Bell Trill","铃声颤音")
sound("InstrumentsBrass","Brass","铜管")
sound("InstrumentsChimeAscending","Chime Ascending","上行钟声")
sound("InstrumentsGuitarChug","Guitar Chug","吉他闷音")
sound("InstrumentsGuitarPinch","Guitar Pinch","吉他泛音")
sound("InstrumentsPitchPipeDistressed","Pitch Pipe Distressed","失调音管")
sound("InstrumentsPitchPipeNote","Pitch Pipe Note","音管")
sound("InstrumentsSynthBig","Synth Big","合成重音")
sound("InstrumentsSynthBuzz","Synth Buzz","合成嗡鸣")
sound("InstrumentsSynthHigh","Synth High","合成高音")
sound("InstrumentsWarhorn","Warhorn","战号")
group("Short","Short","短音")
sound("ShortBellStrike","Bell Strike","敲钟")
sound("ShortBellTree","Bell Tree","铃树")
sound("ShortBigPot","Big Pot","大锅")
sound("ShortBlades","Blades","刀刃")
sound("ShortCoffeeMug","Coffee Mug","咖啡杯")
sound("ShortCowBell","Cow Bell","牛铃")
sound("ShortFingerSnap","Finger Snap","响指")
sound("ShortGuitar","Guitar","吉他")
sound("ShortKalimba","Kalimba","拇指琴")
sound("ShortMetalBladeDrop","Metal Blade Drop","金属刀落地")
sound("ShortMetalBladeOnRod","Metal Blade On Rod","刀刃撞杆")
sound("ShortMetalImpact","Metal Impact","金属冲击")
sound("ShortMiniWoodXylophone","Mini Wood Xylophone","小木琴")
sound("ShortPaperCup","Paper Cup","纸杯")
sound("ShortSheetMetal","Sheet Metal","金属薄板")
sound("ShortStovePipe","Stove Pipe","烟囱")
sound("ShortStovePipeBlade","Stove Pipe Blade","管刃碰撞")
sound("ShortSwordShing","Sword Shing","拔剑")
sound("ShortSynthBleep","Synth Bleep","电子哔声")
sound("ShortSynthBlurp","Synth Blurp","电子泡声")
sound("ShortSynthError","Synth Error","电子错误音")
sound("ShortSynthHigh","Synth High","电子高音")
sound("ShortTriangle","Triangle","三角铁")
sound("ShortWaterDrop","Water Drop","水滴")
sound("ShortWineBottle","Wine Bottle","酒瓶")
sound("ShortWoodXylophone","Wood Xylophone","木琴")
group("War2","War2","魔兽争霸 II")
sound("War2AbstractWhoosh","Abstract Whoosh","呼啸")
sound("War2Choir","Choir","合唱")
sound("War2Construction","Construction","施工")
sound("War2MagicChimes","Magic Chimes","魔法风铃")
sound("War2PigSqueal","Pig Squeal","猪叫")
sound("War2Saws","Saws","锯木")
sound("War2Seal","Seal","海豹")
sound("War2Slow","Slow","减速")
sound("War2Smith","Smith","铁匠")
sound("War2SynthStinger","Synth Stinger","合成重音")
sound("War2TrumpetRally","Trumpet Rally","集结号")
sound("War2ZippyMagic","Zippy Magic","魔法飞掠")
group("War3","War3","魔兽争霸 III")
sound("War3Bell","Bell","钟声")
sound("War3CrunchyBell","Crunchy Bell","碎裂钟声")
sound("War3DrumSplash","Drum Splash","鼓镲")
sound("War3Error","Error","错误音")
sound("War3Fanfare","Fanfare","号角")
sound("War3GateOpen","Gate Open","开门")
sound("War3Gold","Gold","金币")
sound("War3MagicShimmer","Magic Shimmer","魔法闪烁")
sound("War3Ringout","Ringout","余音")
sound("War3Rooster","Rooster","公鸡")
sound("War3ShimmerBell","Shimmer Bell","闪亮铃声")
sound("War3WolfHowl","Wolf Howl","狼嚎")
A.L=L
BINDING_HEADER_DFUI_SKILL=L.title
BINDING_NAME_DFUI_SKILL_SETTINGS=L.settings
BINDING_NAME_DFUI_SKILL_TOGGLE=L.manager.." ("..L.on.." / "..L.off..")"
