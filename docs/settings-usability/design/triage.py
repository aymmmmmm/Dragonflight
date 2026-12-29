import csv, re, sys, collections, json
SRC = sys.argv[1]
M, E, X, G, K, D = '主面板保留', '移到编辑模式', '收进更多选项', '跟随全局外观', '留在原处', '建议删除'
U = {'player': '玩家', 'target': '目标', 'pet': '宠物', 'party': '小队', 'tot': '目标的目标', 'Pet': '宠物', 'Party': '小队', 'Tot': '目标的目标'}
BAR = {'mainBar': '主动作条', 'multiBarOne': '左下动作条', 'multiBarTwo': '右下动作条', 'multiBarThree': '左侧动作条', 'multiBarFour': '右侧动作条', 'petbar': '宠物动作条', 'shapeshift': '姿态条'}
P1, P2, P3, P4, P5, P6, P7, P8, P9 = '头像与团队', '姓名板与施法', '动作条', '背包与拾取', '地图与聊天', '文字与缩放', '自动操作', '模块与扩展', '诊断'
EP = {'Scale': '大小', 'Size': '大小', 'Spacing': '按钮间距', 'Alpha': '不透明度', 'Grid': '排布'}

def rule(i):
    m = re.match
    # ---- 模块开关
    if i.endswith('.enabled'):
        skins = 'Bank Mail Merchant OpenMail Taxi Trade TradeSkill Trainer Battlegrounds Gossip GuildRegistrar Help ItemText Petition QuestDialog QuestLog QuestLogXP Scrollbar Social Character DressUp Inspect KeyBinding Macros SpellBook Tabard Talents'.split()
        if i.split('.')[0] in skins: return P8, '面板皮肤', K, '面板皮肤（批量开关，可展开逐个勾选）'
        return P8, '功能模块', K, '模块开关 · ' + i.split('.')[0]
    if i.startswith('SuperWoW.'): return P8, 'SuperWoW', K, i
    # ---- 全局外观
    if re.search(r'DarkMode$', i) or i in ('PVPIcon.pvpDark', 'Ui.darkFrames', 'Ui.darkTint'): return P6, '全局外观', G, '界面深色强度'
    if re.search(r'\.(targetColor|miniColor|barsColor|microColor|mapColor|bagColor|xprepColor|castColor|chatColor|playerColor)$', i): return P6, '全局外观', G, '框体染色'
    if re.search(r'(frameFont|hotkeyFont|castFont|barFont|topPanelFont)$', i) or i in ('full.global.font_unit', 'full.nameplates.use_unitfonts', 'full.nameplates.name.fontstyle', 'full.global.font_default', 'full.global.font_size', 'full.global.force_region', 'full.global.language', 'full.appearance.cd.font'): return P6, '全局外观', G, '界面字体'
    if re.search(r'(pulseColor|cutoutColor|restingColor|highlightColor|macroColour|hotkeyColour|chatURLColor|chatTimestampColor)$', i) or i == 'ComboPoints.color': return P6, '全局外观', G, '强调色与动画颜色'
    if i == 'Colors.colorScheme': return P6, '配色', M, '职业颜色预设'
    if i == 'Colors.statusTextMode': return P6, '配色', M, '状态文字配色'
    if m(r'Colors\.color', i): return P6, '配色', X, '单独调整职业与能量颜色'
    if i == 'Colors.unitNameClass': return P1, '全部头像', M, '姓名用职业色'
    if i in ('GUI-Dragonflight.globalFont',): return P6, '文字', M, '界面字体'
    if i == 'GUI-Dragonflight.guiFontScale': return P6, '文字', M, '设置文字大小'
    if i == 'GUI-Dragonflight.smallerFrame': return P6, '文字', M, '设置窗口大小'
    if i == 'GUI-Dragonflight.sideView': return P6, '文字', X, '预览区背景不透明度'
    if i in ('GUI-Dragonflight.homeMinMaxColor', 'GUI-Dragonflight.homeTimeColor', 'full.gui.reloadmarker', 'full.gui.showdisabled'): return P6, '—', D, '新界面不再有对应元素'
    # ---- 玩家 / 目标
    for pre, o in (('Player', '玩家'), ('Target', '目标')):
        if i.startswith(pre + '.'):
            k = i.split('.')[1]
            if k in ('textShow', 'textMaxShow', 'noPercent'): return P1, o, M, '生命值与资源值'
            if k in ('classColor', 'colorClass', 'colorReaction'): return P1, o, M, '血条着色'
            if k == 'frameHide': return P1, o, M, '脱战满血时隐藏'
            if k in ('combatGlow', 'glowSpeed', 'glowAlpha', 'restingGlow', 'restingSpeed', 'restingAlpha'): return P1, o, M, '战斗与休息特效'
            if k == 'frameScale': return P1, o + '框体', E, '框体大小'
            if k in ('healthSize', 'manaSize', 'nameSize', 'levelSize'): return P1, o + '框体', E, '文字大小'
            if k == 'eliteBorder': return P1, o, X, '头像边框样式'
            if k == 'classPortrait': return P1, o, X, '用职业图标当头像'
            if k in ('textColoringHealth', 'textColoringResource'): return P1, o, X, '文字按比例变色'
            if k in ('enablePulse', 'enableCutout'): return P1, o, X, '血量变化动画'
            if k == 'energyTick': return P1, o, X, '能量与法力回复节拍'
    a = m(r'Auras\.(player|target|pet|party)(.+)', i)
    if a:
        o, k = U[a.group(1)], a.group(2)
        if k in ('Buffs', 'Debuffs', 'ShowBuffTimer', 'ShowDebuffTimer', 'ShowSpiral'): return P1, o, M, '增益与减益'
        if k == 'Enhanced': return P1, o, M, '增强小队光环'
        if k == 'AuraSize': return P1, o + '框体', E, '光环图标'
        if k == 'AurasPerRow': return P1, o + '框体', E, '每行图标数'
        if k == 'AuraSpacing': return P1, o + '框体', E, '图标间距'
        if k in ('AuraX', 'AuraY', 'GrowRight'): return P1, o + '框体', E, '光环位置'
        if k in ('TimerFontSize', 'TimerStyle'): return P1, o, X, '光环计时文字'
    a = m(r'Auras\.buffBar(.+)', i)
    if a:
        k = a.group(1)
        if k == 'Mode': return P1, '增益栏', M, '玩家增益显示方式'
        if k in ('ShowBuffs', 'ShowDebuffs', 'ShowWeapons', 'ShowSpiral'): return P1, '增益栏', M, '显示内容'
        if k in ('Size', 'PerRow', 'Spacing', 'FrameSpacing'): return P1, '增益栏', E, {'Size': '图标大小', 'PerRow': '每行图标数'}.get(k, '间距')
        if k == 'SortOrder': return P1, '增益栏', X, '排序方式'
        return P1, '增益栏', X, '计时文字'
    a = m(r'Mini\.(pet|tot|party)FrameScale', i)
    if a: return P1, U[a.group(1)] + '框体', E, '框体大小'
    a = m(r'Mini\.(?:mini|no)(Pet|Tot|Party)', i)
    if a: return P1, U[a.group(1)], M, '生命值与资源值'
    if i == 'Mini.miniTextShow': return P1, '小型框体共用', M, '显示数值'
    if i in ('Mini.colorClass', 'Mini.colorReaction'): return P1, '小型框体共用', M, '血条着色'
    if i in ('Mini.enablePulse', 'Mini.enableCutout'): return P1, '小型框体共用', X, '血量变化动画'
    if i == 'Focus.focusShowDebuffs': return P1, '焦点', M, '显示减益'
    if i == 'Focus.focusFrameScale': return P1, '焦点框体', E, '框体大小'
    if i == 'Focus.focusDebuffSize': return P1, '焦点框体', E, '光环图标'
    if i.startswith('Shield.'):
        k = i.split('.')[1]
        if k in ('shieldShowBar', 'shieldShowText', 'shieldTextFormat', 'shieldTextShort'): return P1, '全部头像', M, '护盾吸收显示'
        if k == 'shieldDebug': return P9, '调试', X, '护盾调试日志'
        if k in ('shieldAutoCalibrate', 'shieldTalentFix', 'shieldTrackWards', 'shieldUncertainMark', 'shieldSuppressCutout'): return P1, '全部头像', X, '护盾数值校准'
        return P1, '全部头像', X, '护盾外观'
    if m(r'HealPredict\.show', i): return P1, '全部头像', M, '治疗预读显示在哪些头像'
    if i.startswith('HealPredict.'): return P1, '全部头像', X, '治疗预读外观'
    if i.startswith('Raid.'):
        k = i.split('.')[1]
        if k in ('dragon', 'greenHealth'): return P1, '团队', M, '团队框架样式'
        if k in ('partyMode', 'hideParty', 'pets'): return P1, '团队', M, '小队使用团队框架'
        if k in ('prediction', 'healDisplay'): return P1, '团队', M, '治疗预读'
        if k == 'dispel': return P1, '团队', M, '可驱散提示'
        if k in ('buffs', 'buffLayout'): return P1, '团队', M, '职业增益'
        if k in ('aggro', 'combat'): return P1, '团队', M, '仇恨与战斗提示'
        if k in ('debuffs', 'tracking'): return P1, '团队', M, '减益与八向光环'
        if k in ('compact', 'hidePower'): return P1, '团队', M, '资源条'
        if k in ('width', 'height'): return P1, '团队框体', E, '成员宽高'
        if k in ('gap', 'rows', 'flow'): return P1, '团队框体', E, '排列与间距'
        if k == 'scale': return P1, '团队框体', E, '整体大小'
        if k in ('nameSize', 'trackSize'): return P1, '团队框体', E, '文字与色块大小'
        if k in ('powerSize', 'powerSide'): return P1, '团队框体', E, '资源条位置与厚度'
        if k in ('headers', 'combineGroups', 'groupSortBy', 'sortBy', 'smartCenter'): return P1, '团队', X, '分组与排序'
        if k in ('feedback', 'deficit', 'lowMana', 'rangeAlpha', 'vertical'): return P1, '团队', X, '状态细节'
        if k in ('clique', 'clickOnDown'): return P1, '团队', X, '点击施法'
    # ---- 姓名板与施法
    if i == 'Nameplates.renderMode': return P2, '姓名板', M, '姓名板类型'
    if i in ('Nameplates.castbar', 'full.nameplates.showcastbar', 'full.nameplates.spellname'): return P2, '姓名板', M, '头顶施法条'
    if i in ('Nameplates.classColor', 'full.nameplates.enemyclassc', 'full.nameplates.friendclassc'): return P2, '姓名板', M, '血条用职业色'
    if i == 'Ui.showPlates': return P2, '姓名板', M, '仅战斗中显示'
    if i == 'Nameplates.matchScale': return P2, '姓名板', X, '跟随界面缩放'
    if i.startswith('full.'):
        k = i[5:]
        if k in ('nameplates.showhostile', 'nameplates.showfriendly'): return P2, '姓名板', M, '敌方与友方显示方式'
        if k == 'dfui.plateLayout': return P2, '姓名板', M, '姓名板布局'
        if k in ('nameplates.targetcastbar', 'dfui.importantCasts'): return P2, '姓名板', M, '施法条范围与重要法术高亮'
        if k in ('nameplates.showdebuffs', 'nameplates.selfdebuff', 'dfui.prioritizeDebuffs'): return P2, '姓名板', M, '减益图标'
        if k in ('nameplates.showhp', 'nameplates.hptextformat'): return P2, '姓名板', M, '生命值文字'
        if k in ('nameplates.barcombatstate', 'nameplates.outcombatstate', 'dfui.attackMarker'): return P2, '姓名板', M, '仇恨变色'
        if k in ('nameplates.targetglow', 'nameplates.targethighlight', 'nameplates.targetzoom'): return P2, '姓名板', M, '目标强调'
        if k == 'dfui.friendlyNameOnly': return P2, '姓名板', M, '满血友方只显示姓名'
        if k in ('nameplates.width', 'nameplates.heighthealth', 'nameplates.heightcast'): return P2, '姓名板样例', E, '宽度与高度'
        if k in ('nameplates.health.offset', 'nameplates.vertical_offset'): return P2, '姓名板样例', E, '纵向位置'
        if k in ('nameplates.debuffsize', 'dfui.debuffSpacing', 'nameplates.debuffoffset', 'nameplates.debuffs.position'): return P2, '姓名板样例', E, '减益图标大小与位置'
        if k.startswith('nameplates.raidicon'): return P2, '姓名板样例', E, '团队标记大小与位置'
        if k in ('nameplates.targetzoomval', 'nameplates.notargalpha'): return P2, '姓名板样例', E, '目标放大与非目标透明度'
        if k in ('global.font_unit_size', 'appearance.cd.font_size', 'appearance.cd.dynamicsize'): return P2, '姓名板样例', E, '文字大小'
        if k in ('nameplates.debuffs.filter', 'nameplates.debuffs.whitelist', 'nameplates.debuffs.blacklist'): return P2, '姓名板', X, '减益名单'
        if k in ('nameplates.debuffs.showstacks', 'nameplates.guessdebuffs', 'appearance.cd.debuffs'): return P2, '姓名板', X, '减益层数与倒计时'
        if k in ('nameplates.friendclassnamec', 'nameplates.showguildname', 'unitframes.abbrevname'): return P2, '姓名板', X, '姓名显示'
        if k in ('nameplates.hptextpos', 'unitframes.abbrevnum', 'nameplates.namefightcolor', 'nameplates.cpdisplay'): return P2, '姓名板', X, '生命文字细节'
        if k.startswith('global.libhealth'): return P2, '姓名板', X, '生命估算'
        if re.match(r'nameplates\.c?combat', k): return P2, '姓名板', X, '战斗状态颜色'
        if k in ('nameplates.glowcolor', 'nameplates.highlightcolor'): return P2, '姓名板', X, '目标强调颜色'
        if k in ('nameplates.critters', 'nameplates.enemynpc', 'nameplates.enemyplayer', 'nameplates.friendlynpc', 'nameplates.friendlyplayer', 'nameplates.neutralnpc', 'nameplates.totems'): return P2, '姓名板', X, '隐藏哪些单位的血条'
        if k in ('nameplates.fullhealth', 'nameplates.target'): return P2, '姓名板', X, '血条显示条件'
        if k.startswith('appearance.border') or k.startswith('nameplates.out'): return P2, '姓名板', X, '边框与轮廓'
        if k in ('nameplates.healthtexture', 'nameplates.verticalhealth', 'nameplates.totemicons'): return P2, '姓名板', X, '材质与图腾图标'
        if k.startswith('appearance.cd.') and k.split('.')[-1] in ('blizzard', 'font_size_blizz', 'font_size_foreign', 'foreign', 'hideanim', 'threshold') or k == 'dfui.useSharedTimers': return P2, '姓名板', X, '共享冷却样式'
        if k.startswith('appearance.cd.'): return P2, '姓名板', X, '倒计时颜色与小数'
        if k in ('nameplates.clickthrough', 'dfui.nameOnlyThrough', 'nameplates.overlap'): return P2, '姓名板', X, '点击与重叠'
        if k in ('nameplates.rightclick', 'dfui.rightAttack', 'nameplates.clickthreshold'): return P2, '姓名板', X, '右键行为'
    if i in ('Cast.showTime', 'Cast.showSpell', 'Cast.showIcon'): return P2, '施法条', M, '施法条显示内容'
    if i == 'TargetCast.showBar': return P2, '施法条', M, '目标施法条'
    if i in ('Cast.barWidth', 'Cast.barHeight'): return P2, '施法条框体', E, '宽度与高度'
    if i in ('Cast.fontSize', 'Cast.spellX', 'Cast.timeX', 'Cast.fontY', 'Cast.textAlign'): return P2, '施法条框体', E, '文字大小与位置'
    if i in ('Cast.setFillDirection', 'Cast.showShadow'): return P2, '施法条', X, '填充方向与阴影'
    # ---- 动作条
    a = m(r'Bars\.(mainBar|multiBar(?:One|Two|Three|Four)|petbar|shapeshift)(Show|Scale|Spacing|Alpha|Grid|BG)$', i)
    if a:
        o, k = BAR[a.group(1)], a.group(2)
        if k == 'Show': return P3, '动作条', M, '显示哪些动作条'
        if k == 'BG': return P3, '动作条', X, '主动作条背景'
        return P3, o, E, EP[k]
    if i in ('Bars.showGryphoon', 'Bars.altGryphoon'): return P3, '动作条', M, '两侧装饰'
    if i == 'Bars.flipGryphoon': return P3, '动作条', X, '翻转装饰'
    if m(r'Bars\.gryphoon', i): return P3, '主动作条', E, '装饰大小与位置'
    if i == 'Bars.pagingShow': return P3, '动作条', M, '翻页按钮'
    if m(r'Bars\.paging', i): return P3, '主动作条', E, '翻页按钮大小与位置'
    if i in ('Bars.macroShow', 'Bars.hotkeyShow'): return P3, '动作条', M, '按钮文字'
    if m(r'Bars\.(macro|hotkey)(Scale|X|Y)', i): return P3, '主动作条', E, '按钮文字大小与位置'
    if i in ('Bars.macroIcons', 'Bars.reagentCount'): return P3, '动作条', M, '宏图标与施法材料数量'
    if i == 'Cooldowns.showText': return P3, '战斗提示', M, '冷却数字'
    if i.startswith('Cooldowns.'): return P3, '战斗提示', X, '冷却数字细节'
    if i.startswith('RangeIndicator.'): return P3, '战斗提示', X, '距离提示样式'
    if i in ('Orbs.showOrbs',): return P3, '血球与蓝球', M, '显示血球与蓝球'
    if i in ('Orbs.showText', 'Orbs.textFormat'): return P3, '血球与蓝球', M, '球体数值'
    if i in ('Orbs.lowHealthAlert', 'Orbs.showFrame', 'Orbs.showGloss'): return P3, '血球与蓝球', X, '球体外观与警示'
    if i in ('Orbs.orbScale', 'Orbs.orbAlpha', 'Orbs.textSize', 'Orbs.frameScale'): return P3, '血球与蓝球', E, '大小与不透明度'
    if i.startswith('Orbs.'): return P3, '血球与蓝球', E, '位置'
    if i.startswith('ComboPoints.'): return P3, '连击点', E, '大小与位置'
    if i in ('Micro.switchColor', 'Micro.smallFPS'): return P3, '微型菜单', M, {'Micro.switchColor': '彩色图标', 'Micro.smallFPS': '精简帧率与延迟'}[i]
    if i.startswith('Micro.'): return P3, '微型菜单', E, '大小、间距与不透明度'
    if i in ('Xprep.showXpBar', 'Xprep.showXpText', 'Xprep.hoverXP', 'Xprep.showXpOnGain'): return P3, '经验与声望', M, '经验条与文字'
    if i in ('Xprep.showRepText', 'Xprep.hoverRep', 'Xprep.showRepOnGain', 'Xprep.autoTrack'): return P3, '经验与声望', M, '声望条与文字'
    if i.startswith('Xprep.xp'): return P3, '经验条', E, '宽高、字号与不透明度'
    if i.startswith('Xprep.rep'): return P3, '声望条', E, '宽高、字号与不透明度'
    if i == 'Xprep.bgAlpha': return P3, '经验条', E, '宽高、字号与不透明度'
    # ---- 背包与拾取
    if i in ('Bags.inventoryMode', 'Bags.mergeBank'): return P4, '背包', M, {'Bags.inventoryMode': '背包布局', 'Bags.mergeBank': '合并银行窗口'}[i]
    if i == 'Bags.markNew': return P4, '背包', M, '标记新物品'
    if i in ('Bags.showBags', 'Bags.hoverShow'): return P4, '背包', M, '背包按钮栏'
    if i in ('Bags.showToggle', 'Bags.toggleBags', 'Bags.rememberStock'): return P4, '背包', X, '附加背包与库存记录'
    if i == 'Bags.inventoryScale': return P4, '背包窗口', E, '窗口大小'
    if i in ('Bags.bagScale', 'Bags.bagAlpha'): return P4, '背包按钮栏', E, '大小与不透明度'
    if i in ('Items.bagSearch', 'Items.qualityBorders'): return P4, '背包', M, {'Items.bagSearch': '背包搜索', 'Items.qualityBorders': '品质边框'}[i]
    if i == 'Items.sellJunkButton': return P4, '商人', M, '出售灰色物品按钮'
    if i == 'Items.bagRightClick': return P4, '商人', X, '右键添加交易或拍卖物品'
    if i.startswith('Items.'): return P4, '物品提示', M, '物品提示显示内容'
    if i in ('Loot.autoloot', 'Loot.autopickup_bop', 'Loot.mousecursor'): return P4, '拾取', M, {'Loot.autoloot': '拾取方式', 'Loot.autopickup_bop': '拾取绑定确认', 'Loot.mousecursor': '拾取窗口跟随鼠标'}[i]
    if i == 'Loot.scale': return P4, '拾取窗口', E, '窗口大小'
    if i in ('Loot.quality_border', 'Loot.quality_glow', 'Loot.glow_threshold', 'Loot.show_item_type', 'Loot.roll_rarity_timer'): return P4, '拾取', X, '品质显示'
    if i.startswith('Loot.'): return P4, '拾取', X, '拾取动画'
    if i in ('ItemCompare.enableItemCompare', 'ItemCompare.alwaysCompare'): return P4, '装备', M, '装备对比'
    if i == 'ItemCompare.showDelta': return P4, '装备', X, '显示属性变化'
    if i.startswith('Character.show'): return P4, '装备', M, '角色面板显示装等与品质'
    if i == 'Tooltip.toolTipMouse': return P4, '鼠标提示', M, '提示框跟随鼠标'
    if i in ('Tooltip.toolTipX', 'Tooltip.toolTipY'): return P4, '鼠标提示', E, '位置'
    if i.startswith('Tooltip.'): return P4, '鼠标提示', M, '单位提示显示内容'
    # ---- 地图与聊天
    if i == 'Map.mapSquare': return P5, '小地图', M, '方形小地图'
    if i in ('Map.mapSize', 'Map.mapAlpha'): return P5, '小地图', E, '大小与不透明度'
    if i in ('Map.showTopPanel',): return P5, '小地图', M, '信息栏'
    if i in ('Map.mapTime', 'Map.timeFormat12h'): return P5, '小地图', M, '时钟'
    if i == 'Map.showZoom': return P5, '小地图', M, '缩放按钮'
    if i in ('Map.mapShadow', 'Map.alphaShadow', 'Map.playerArrow', 'Map.showSunMoon', 'Map.headerBelow'): return P5, '小地图', X, '阴影、箭头与信息栏位置'
    if i in ('Map.showPing', 'Map.trackCycle', 'Map.trackWaypoint', 'Map.textColor'): return P5, '小地图', X, '追踪与信号'
    if m(r'Map\.(topPanel|zoneText|time(Size|X|Y))', i): return P5, '小地图信息栏', E, '大小与文字位置'
    if m(r'Map\.(alphaZoom|scaleZoom|zoom[XY])', i): return P5, '小地图', E, '缩放按钮大小与位置'
    if i in ('WorldMap.windowed', 'WorldMap.coordinates'): return P5, '世界地图', M, {'WorldMap.windowed': '窗口模式', 'WorldMap.coordinates': '显示坐标'}[i]
    if i in ('WorldMap.reveal', 'WorldMap.markers'): return P5, '世界地图', M, '未探索区域'
    if i == 'WorldMap.memberColors': return P5, '世界地图', X, '成员职业色'
    if i in ('Chat.dockStyle', 'Chat.largeChat', 'Chat.fadeChat', 'Chat.playerColors'): return P5, '聊天', M, {'Chat.dockStyle': '巨龙风格聊天窗口', 'Chat.largeChat': '放大聊天文字', 'Chat.fadeChat': '聊天文字淡出', 'Chat.playerColors': '玩家名用职业色'}[i]
    if i in ('Chat.chatTimestamps', 'Chat.timestampFormat'): return P5, '聊天', M, '时间戳'
    if i in ('Chat.showButtons', 'Chat.blizzardButtons'): return P5, '聊天', M, '聊天按钮'
    if i == 'Chat.dockOpacity': return P5, '聊天框', E, '底板不透明度'
    if i in ('Chat.timestampBrackets', 'Chat.outline', 'Chat.chatAbbreviate', 'Chat.showLevels'): return P5, '聊天', X, '文字格式'
    if i in ('Chat.copyButton', 'Chat.doubleClick', 'Chat.richLinks', 'Chat.chatURLDetect'): return P5, '聊天', X, '复制与链接'
    if i in ('Chat.centerInput', 'Chat.history', 'Chat.shortcuts'): return P5, '聊天', X, '输入与历史'
    if i == 'Social.classColors': return P5, '聊天', X, '好友与公会列表职业色'
    # ---- 自动操作
    if i == 'Assist.masterOn': return P7, '总开关', M, '启用已勾选的自动操作'
    if i in ('Assist.autoQuestAccept', 'Assist.autoQuestTurnin'): return P7, '任务', M, '自动接受与交还任务'
    if i in ('Assist.autoSell', 'Assist.autoRepair'): return P7, '商人', M, {'Assist.autoSell': '自动出售灰色物品', 'Assist.autoRepair': '自动修理'}[i]
    if i == 'Assist.autoRoll': return P7, '投骰', M, '自动投骰'
    if m(r'Assist\.roll', i): return P7, '投骰', M, '自动投骰'
    if i in ('Assist.autoAttack', 'Assist.autoDismount', 'Assist.autoStand'): return P7, '战斗与移动', M, {'Assist.autoAttack': '战斗中自动攻击', 'Assist.autoDismount': '自动下马或解除形态', 'Assist.autoStand': '自动站立'}[i]
    if i in ('Assist.autoRelease', 'Assist.autoStance', 'Assist.autoBag', 'Assist.autoUnlock'): return P7, '战斗与移动', X, '其他自动操作'
    if m(r'Assist\.safe', i) or i in ('Ui.lowHpWarn', 'Ui.lowHpThreshold'): return P7, '警报', M, '危险警报'
    if i in ('Assist.uiTargetArrow', 'Assist.targetArrowStyle'): return P7, '战斗提示', M, '目标箭头'
    if i in ('Assist.uiAttackBar', 'Assist.uiCombatAlert', 'Assist.uiMobInfo', 'Assist.uiQuickMark'): return P7, '战斗提示', M, '战斗提示'
    if i in ('Assist.autoLearnReplace', 'Assist.uiMarkKnown'): return P7, '技能与配方', M, {'Assist.autoLearnReplace': '自动更新动作条技能等级', 'Assist.uiMarkKnown': '标记已学配方'}[i]
    if i in ('Assist.guildCombatAlert', 'Assist.guildSimMode'): return P7, '公会', X, '公会战斗播报'
    if i in ('Assist.linkItemEnUS', 'Assist.linkPfQuest'): return P7, '链接', X, '英文链接'
    # ---- 其余
    if i in ('Ui.cameraDistanceFactor', 'Ui.turtleAdjustments', 'MacroTools.commands'): return P8, '客户端增强', K, i
    if i in ('Ui.hideErrorMessage', 'Errors.hideErrors'): return P9, '错误', M, '隐藏错误提示'
    if i in ('Errors.bugOnlyDFUI', 'Errors.bugAutoToast'): return P9, '错误', M, {'Errors.bugOnlyDFUI': '仅显示 DFUI 错误', 'Errors.bugAutoToast': '新错误弹出通知'}[i]
    return None

rows = []; miss = []
for x in csv.DictReader(open(SRC, encoding='utf-8-sig')):
    if x['数据版本'] != '3877301': continue
    r = rule(x['设置 ID'])
    if not r: miss.append(x['设置 ID'] + ' ' + x['zhCN']); continue
    rows.append((x['设置 ID'], x['zhCN'], x['当前路径'], x['样例状态说明']) + r)
if miss: print('UNMATCHED', len(miss)); print('\n'.join(miss)); sys.exit(1)
ids = [r[0] for r in rows]; assert len(ids) == len(set(ids)) == 698, len(ids)
pages = collections.OrderedDict()
for r in rows:
    p = pages.setdefault(r[4], collections.defaultdict(lambda: [0, set()]))
    p[r[6]][0] += 1; p[r[6]][1].add((r[5], r[7]))
old = collections.Counter(r[2].split(' / ')[0] for r in rows)
summ = []
for pg in [P1, P2, P3, P4, P5, P6, P7, P8, P9]:
    d = pages[pg]; summ.append({'page': pg, **{k: {'keys': d[k][0], 'rows': len(d[k][1])} for k in [M, E, X, G, K, D] if d[k][0]}})
tot = collections.Counter(); trow = collections.Counter()
for s in summ:
    for k in [M, E, X, G, K, D]:
        if k in s: tot[k] += s[k]['keys']; trow[k] += s[k]['rows']
json.dump({'pages': summ, 'tot': tot, 'rows': trow, 'old': old}, sys.stdout, ensure_ascii=False, indent=0)
# per edit-mode object
eo = collections.defaultdict(set)
for r in rows:
    if r[6] == E: eo[r[5]].add(r[7])
print('\nEDIT', len(eo), sorted((len(v), k) for k, v in eo.items()))
mo = collections.defaultdict(set)
for r in rows:
    if r[6] == M: mo[(r[4], r[5])].add(r[7])
print('MAIN', sorted((len(v), k) for k, v in mo.items()))
if len(sys.argv) > 2:
    w = csv.writer(open(sys.argv[2], 'w', encoding='utf-8-sig', newline=''))
    w.writerow(['设置 ID', '现有名称', '现有路径', '现有状态说明', '新页面', '新对象', '去向', '新行名称'])
    for r in sorted(rows, key=lambda r: ([P1, P2, P3, P4, P5, P6, P7, P8, P9].index(r[4]), r[5], [M, E, X, G, K, D].index(r[6]), r[7], r[0])): w.writerow(r)
