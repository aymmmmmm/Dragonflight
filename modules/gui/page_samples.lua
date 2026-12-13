-- Only the shared canvas is drawn here. A scene never opens a bag, targets a
-- unit or sends a message. Modes and sample contents live outside the profile.
local P=DFUI.gui.Samples
local D=P.draw
local tile,box,text,tint=D.tile,D.box,D.text,D.tint
local gold,muted=DFUI.Typography.gold,DFUI.Typography.hint
P.pages={
    Bags={tab=8,title="背包",options={"背包","银行"}},
    Chat={tab=10,title="聊天",options={"综合","队伍","交易"}},
    Tooltip={tab=11,title="提示框",options={"玩家","怪物","装备对比"}},
    Loot={tab=11,title="拾取",options={"掉落","投骰"}},
    Micro={tab=12,title="微型菜单",wide=true,options={"常规","悬停"}},
    Map={tab=13,title="小地图",options={"林地","城镇"}},
    Xprep={tab=15,title="经验与声望",wide=true,options={"常规","悬停","获得经验","声望提升"}},
    Assist={tab=17,title="战斗",options={"进战","脱战","低血量"}},
}
P.pageTabs={[8]="Bags",[10]="Chat",[11]="Tooltip",[12]="Micro",[13]="Map",[15]="Xprep",[17]="Assist"}
local function pct(v) return math.floor(v*100+.5).."%" end
local function label(s,x,y,w,c,align,size)
    local f=text(s,x,y,w,(size or 13)+5,size or 13,nil,align or "LEFT")
    if c then f:SetTextColor(unpack(c)) end
    return f
end
local function frame(x,y,w,h,color)
    box(x-1,y+1,w+2,h+2,unpack(color or {.57,.47,.30}))
    box(x,y,w,h,.065,.066,.081)
end
local function item(name,x,y,size,c)
    box(x-1,y+1,size+2,size+2,unpack(c or muted))
    tile(x,y,size,size,"Interface\\Icons\\"..name):SetTexCoord(.065,.935,.065,.935)
end
local purple,blue,green={.76,.48,1},{.32,.69,1},{.35,.94,.43}
local stock={
    {"INV_Jewelry_Ring_15","紫晶戒指",4,purple,"手指",1},
    {"INV_Misc_Gem_Crystal_02","寒冰水晶",3,blue,"宝石",2},
    {"INV_Misc_Herb_10","银叶草",2,green,"草药",5},
    {"INV_Fabric_Linen_01","亚麻布",1,{1,1,1},"布料",8},
    {"INV_Potion_51","治疗药水",1,muted,"药水",3},
    {"INV_Potion_76","法力药水",1,muted,"药水",20},
    {"INV_Misc_Food_15","干酪",1,muted,"食物",10},
    {"INV_Ore_Copper_01","铜矿石",1,muted,"矿石",12},
}
-- Hit targets follow the fitted canvas, and are released before the texture
-- pool is handed to a different scene. No global search or minimap handlers.
function P:ReleasePageInputs()
    if self.bagFilter and self.bagFilter:IsShown() then
        self.bagFilter:ClearFocus()
        self.bagFilter:Hide()
        self.bagFilter:ClearAllPoints()
        self.bagFilter:SetText("")
    end
    if self.mapButtons then
        for _,b in ipairs(self.mapButtons) do b:Hide() b:ClearAllPoints() end
    end
    self.mapZoom=0
end
local function filterBags(enabled)
    if not enabled then P:ReleasePageInputs() return "" end
    if not P.bagFilter then
        local f=DFUI.tools.CreateEditBox(P.canvas,113,24,nil,nil,24)
        P.bagFilter=f
        f:SetTextInsets(3,3,1,1)
        f:SetScript("OnTextChanged",function()
            if P.shown and P.kind=="Bags" and f:IsShown() then P:Select("Bags",P.mode) end
        end)
        f:SetScript("OnEscapePressed",function() f:SetText("") f:ClearFocus() end)
    end
    local f=P.bagFilter
    local anchor=box(51,-7,123,24,.21,.19,.17)
    f:ClearAllPoints()
    f:SetPoint("CENTER",anchor,"CENTER",0,0)
    f:Show()
    label("搜索",10,-10,40,gold)
    return f:GetText() or ""
end
function P:Bags(mode)
    local d=DFUI.tempDB.Bags
    local bank=mode==2
    local layout=bank and not d.mergeBank and "独立" or d.inventoryMode
    local used=bank and 26 or 34
    local split=layout=="独立"
    local w=split and 322 or 310
    local a=d.inventoryScale
    self.requested=a
    frame(0,0,w,253)
    local search=DFUI.Inventory:Enhance("bagSearch")
    local quality=DFUI.Inventory:Enhance("qualityBorders")
    local query=filterBags(search)
    if not search then label(bank and "银行" or "随身物品",10,-9,110,gold) end
    label(layout.."  ·  "..used.." / 40",180,-9,w-190,muted,"RIGHT")
    for i=1,40 do
        local col,row=math.mod(i-1,8),math.floor((i-1)/8)
        local x,y=10+col*37+(split and col>=4 and 12 or 0),-36-row*37
        box(x-1,y+1,34,34,.19,.17,.15)
        if i<=used then
            local n=layout=="分类" and math.floor((i-1)/5) or i*3+row+(bank and 3 or 0)
            local v=stock[math.mod(n,8)+1]
            local fresh=d.markNew and not bank and (i==3 or i==19)
            if fresh then box(x-3,y+3,38,38,1,.76,.14,.8) end
            item(v[1],x,y,32,fresh and gold or quality and v[4] or {.24,.21,.18})
            if v[6]>1 then label(v[6].."",x,y-17,31,nil,"RIGHT",11) end
            if fresh then label("新",x,y,30,gold,nil,11) end
            if query~="" and not string.find(v[2],query,1,true) then
                box(x-1,y+1,34,34,0,0,0,.84,"OVERLAY")
            end
        end
    end
    if bank and d.toggleBags then
        for i=1,6 do item("INV_Misc_Bag_10",10+(i-1)*23,-224,19) end
    end
    label("126 金  41 银  20 铜",w-160,-225,150,gold,"RIGHT")
    if d.showBags then
        local b=d.bagScale*21/a
        for i=0,(d.toggleBags and 4 or 0) do
            local x=w-b-i*(b+4)
            local pic=tile(x,-268,b,b,"Interface\\Icons\\"..(i==0 and "INV_Misc_Bag_08" or "INV_Misc_Bag_10"))
            tint(pic,d.bagColor,d.bagDarkMode)
            pic:SetAlpha(d.bagAlpha)
            if i==0 and d.freeSlots then
                label(bank and "6" or (40-used).."",x-b/2,-268-b/2+9,2*b,nil,"CENTER",12):SetAlpha(d.bagAlpha)
            end
        end
        if d.showToggle then label(">",w+2,-268-b/2+8,14,gold,"CENTER") end
    end
    return (DFUI.Inventory:External() and "Bagshui 接管  ·  " or "")..layout.."  ·  "..pct(a)..(not d.showBags and "  ·  按钮栏隐藏" or d.hoverShow and "  ·  模拟悬停" or "")
end

function P:Loot(mode)
    local d=DFUI.tempDB.Loot
    self.requested=d.scale
    local roll=mode==2
    if not roll then
        frame(0,0,258,254)
        label("战利品",0,-8,258,gold,"CENTER",15)
        if d.mousecursor then tile(-17,-254,28,28,"Interface\\Cursor\\Point") end
    end
    for i=1,(roll and 2 or 4) do
        local v=stock[i]
        local c=v[4]
        local y=roll and -(i-1)*105 or -36-(i-1)*53
        if roll then frame(0,y+8,258,88) end
        if d.quality_glow and v[3]>=d.glow_threshold then
            box(8,y,242,49,c[1],c[2],c[3],.21)
        end
        item(v[1],14,y-5,39,d.quality_border and c or muted)
        label(v[2],65,y-(d.show_item_type and 5 or 15),146,c)
        if d.show_item_type then label(v[5],65,y-25,146,muted,nil,11) end
        if v[6]>1 then label("× "..v[6],200,y-15,41,nil,"RIGHT") end
        if roll then
            local bar=d.roll_rarity_timer and c or gold
            local seconds=i==1 and 21 or 12
            box(14,y-58,184,9,.16,.15,.13)
            box(14,y-58,184*seconds/30,9,unpack(bar))
            label(seconds.." 秒",198,y-54,46,nil,"RIGHT",12)
        end
    end
    return pct(d.scale).."  ·  "..(roll and (d.roll_rarity_timer and "品质色计时" or "统一计时") or
        d.quality_glow and "高亮 ≥ "..({"灰","白","绿","蓝","紫","橙"})[d.glow_threshold+1] or "背景高亮关闭")
end

function P:Tooltip(mode)
    local d=DFUI.tempDB.Tooltip
    local equip=mode==3
    local pair=equip and DFUI.tempDB.ItemCompare.enableItemCompare
    local w=pair and 152 or 214
    local h=equip and 147 or 65+(d.unitDetails and 49 or 0)+(d.showTargetTarget and 21 or 0)+(d.showDistance and 21 or 0)
    tile(0,0,27,27,"Interface\\Cursor\\Point")
    local x,y=d.toolTipX,d.toolTipY
    if d.toolTipMouse then y=y+h else x=x+42 y=y+15 end
    for i=1,(pair and 2 or 1) do
        frame(x,y,w,h,muted)
        if equip then
            local worn=i==2
            label(worn and "当前装备" or "查看物品",x+9,y-9,w-18,muted)
            label(worn and "星辉指环" or "紫晶戒指",x+9,y-31,w-18,worn and blue or purple,nil,15)
            label("手指               唯一",x+9,y-56,w-18)
            box(x+9,y-82,w-18,1,.32,.3,.32)
            label(worn and "+8 智力" or "+12 智力",x+9,y-93,w-18)
            label(worn and "+6 耐力" or "+8 耐力",x+9,y-115,w-18)
        else
            local npc=mode==2
            label(npc and "晨雾守卫" or "霜语",x+10,y-9,w-20,npc and {1,.44,.28} or blue,nil,16)
            label(npc and "58 级  人型生物" or (d.unitDetails and "60 级  人类  法师" or "60 级  人类"),x+10,y-34,w-20)
            local row=y-56
            if d.unitDetails then
                label(npc and "精英" or "〈银松议会〉 会员",x+10,row,w-20,muted)
                row=row-24
                box(x+10,y-h+25,w-20,16,.09,.12,.13)
                box(x+10,y-h+25,(w-20)*.82,16,.13,.51,.29)
                label("3444 / 4200",x+10,y-h+25,w-20,nil,"CENTER",11)
            end
            if d.showTargetTarget then label(npc and "目标    铁卫" or "目标    晨雾守卫",x+10,row,w-20,gold) row=row-21 end
            if d.showDistance then label("距离    12 码",x+10,row,w-20,gold) end
        end
        x=x+w+9
    end
    if equip then return pair and "Shift · 装备对比" or "装备对比已关闭" end
    return (d.toolTipMouse and "跟随鼠标" or "固定位置").."  ·  "..d.toolTipX..", "..d.toolTipY..(d.showDistance and "  ·  模拟距离（需 UnitXP）" or "")
end

local mapRoot=D.root.."minimap\\"
function P:Map(mode)
    local d=DFUI.tempDB.Map
    local w=d.mapSize
    local r=w/2
    local edge=10+(w-140)*16/210
    self.canvas:SetAlpha(d.mapAlpha)
    -- Crop a static world map tile in strips. No live Minimap, tracking or zoom changes.
    local path="Interface\\WorldMap\\"..(mode==1 and "Elwynn\\Elwynn5" or "Stormwind\\Stormwind6")
    local count=d.mapSquare and 1 or 48
    local zoom=1/(1+(self.mapZoom or 0)*.45)
    local margin=(1-zoom)/2
    for i=0,count-1 do
        local v=(i+.5)/count
        local half=d.mapSquare and .5 or math.sqrt(v*(1-v))
        tile(-half*w,r-i*w/count,2*half*w,w/count+.35,path):SetTexCoord(.5-half*zoom,.5+half*zoom,margin+zoom*i/count,margin+zoom*(i+1)/count)
    end
    local function rim(file)
        return tile(-r-edge,r+edge,w+edge*2,w+edge*2,mapRoot..file..".tga")
    end
    if d.mapShadow then rim(d.mapSquare and "map_dragonflight_square_shadow" or "uiminimapshadow"):SetAlpha(d.alphaShadow) end
    tint(rim(d.mapSquare and "map_dragonflight_square2" or "uiminimapborder"),d.mapColor,d.mapDarkMode)
    tile(-15,15,30,30,"Interface\\Minimap\\MinimapArrow")
    label("N",-15,r-5,30,gold,"CENTER")
    if d.showSunMoon then tile(-r-5,r+3,28,28,"Interface\\Icons\\Spell_Holy_SearingLight") end
    if d.showZoom then
        self.mapButtons=self.mapButtons or {}
        local size=32*d.scaleZoom
        for i=1,2 do
            local t=tile(r-size/2+d.zoomX,-r+d.zoomY+(2-i)*size,size,size,mapRoot..(i==1 and "ZoomIn32.tga" or "ZoomOut32.tga"))
            t:SetAlpha(d.alphaZoom)
            local b=self.mapButtons[i]
            if not b then
                local step=i==1 and 1 or -1
                b=CreateFrame("Button",nil,self.canvas)
                self.mapButtons[i]=b
                b:SetScript("OnClick",function()
                    P.mapZoom=math.max(0,math.min(4,(P.mapZoom or 0)+step))
                    P:Select("Map",P.mode)
                end)
            end
            b:ClearAllPoints()
            b:SetAllPoints(t)
            b:Show()
        end
    else self:ReleasePageInputs() end
    if d.showTopPanel then
        local width,height=d.topPanelWidth,d.topPanelHeight
        local y=r+edge+height+12
        local font=DFUI.env.GetFontPath(d.topPanelFont)
        frame(-width/2,y,width,height,d.mapColor)
        local clock=d.timeFormat12h and "08:36 PM" or "20:36"
        local tw=d.mapTime and math.min(width*.55,d.timeSize*(d.timeFormat12h and 5.6 or 3.6)) or 0
        text(mode==1 and "艾尔文森林" or "暴风城",-width/2+d.zoneTextX,y+d.zoneTextY,math.max(12,width-tw-8),d.zoneTextSize+3,d.zoneTextSize,font,"LEFT"):SetTextColor(unpack(gold))
        if d.mapTime then text(clock,width/2-tw+d.timeX,y+d.timeY,tw,d.timeSize+3,d.timeSize,font,"RIGHT") end
    end
    return (d.mapSquare and "方形" or "圆形").."  ·  "..w.." × "..w.."  ·  "..pct(d.mapAlpha)
end

function P:Xprep(mode)
    local d=DFUI.tempDB.Xprep
    local font=DFUI.env.GetFontPath(d.barFont)
    local function visible(master,hover,timed,gained)
        return master and ((not hover and not timed) or (hover and mode==2) or (timed and gained))
    end
    local function bar(key,y,name,val,max,show,color)
        local w,h,size=d[key.."BarWidth"],d[key.."BarHeight"],d[key.."BarTextSize"]
        local a=d[key.."BarAlpha"]
        local x=-w/2
        label(name,x,y+23,w-62,gold)
        label(pct(val/max),w/2-62,y+23,62,nil,"RIGHT")
        local function edge(x,y,w,h)
            local t=box(x,y,w,h,1,1,1)
            tint(t,d.xprepColor,d.xprepDarkMode)
            t:SetAlpha(a)
        end
        edge(x-2,y+2,w+4,2)
        edge(x-2,y-h,w+4,2)
        edge(x-2,y,2,h)
        edge(x+w,y,2,h)
        box(x,y,w,h,.04,.05,.06,d.bgAlpha*a)
        box(x,y,w*val/max,h,color[1],color[2],color[3],a)
        box(x,y,w,h*.33,1,1,1,.12*a)
        for i=1,19 do box(x+i*w/20,y,1,h,0,0,0,.4*a) end
        if show then text(val.." / "..max,x,(size+4-h)/2+y,w,size+4,size,font):SetAlpha(a) end
    end
    if d.showXpBar then
        bar("xp",0,mode==3 and "经验  ·  +2400" or "经验  ·  42 级",mode==3 and 39200 or 36800,56000,
            visible(d.showXpText,d.hoverXP,d.showXpOnGain,mode==3),{.52,.23,.9})
    end
    local gain=mode==4 and d.autoTrack
    bar("rep",-52,gain and "暴风城  ·  +500" or mode==4 and "铁炉堡  ·  +500" or "铁炉堡  ·  尊敬",mode==4 and 4820 or 4320,12000,
        visible(d.showRepText,d.hoverRep,d.showRepOnGain,mode==4),{.14,.67,.43})
    return (d.showXpBar and "经验 "..d.xpBarWidth.." × "..d.xpBarHeight or "经验条已隐藏").."  ·  声望 "..d.repBarWidth.." × "..d.repBarHeight..
        (mode==4 and not gain and "  ·  未切换追踪阵营" or "")
end

local menu={
    {2,37,324,372},{122,157,54,102,"spellbook"},{162,197,0,48,"talents"},
    {202,237,270,318,"quest"},{42,76,54,102,"tabard"},{0,37,269,319,"book"},
    {0,38,161,211,"eye"},{82,119,325,374,"horseshoe"},{162,196,107,157,"shield"},
    {2,37,107,157,"wow"},{202,237,215,265,"question"},
}
function P:Micro(mode)
    local d=DFUI.tempDB.Micro
    local root=D.root.."micromenu\\"
    local step=(20+d.microSpacing)*d.microScale
    local w,h=20*d.microScale,30*d.microScale
    self.requested=1.65
    for i,a in ipairs(menu) do
        local x=(i-6)*step-w/2
        local t
        if d.switchColor and a[5] then
            t=tile(x,0,w,h,root.."color_micro\\"..a[5]..(mode==2 and i==4 and "-highlight.tga" or "-regular.tga"))
            t:SetTexCoord(36/128,86/128,29/128,98/128)
        else
            t=tile(x,0,w,h,root.."uimicromenu2x.tga")
            t:SetTexCoord(a[1]/256,a[2]/256,a[3]/512,a[4]/512)
        end
        tint(t,d.microColor,d.microDarkMode)
        t:SetAlpha(d.microAlpha)
        if i==4 and mode==2 then
            frame(x+w/2-52,25,104,21)
            label("任务日志 (L)",x+w/2-52,23,104,gold,"CENTER",11)
        end
    end
    label(d.smallFPS and "60 / 42 ms" or "帧率 60 FPS    延迟 42 ms",-109,-h-6,218,green,"CENTER",d.smallFPS and 10 or 12)
    return (d.switchColor and "彩色" or "灰度").."  ·  缩放 "..pct(d.microScale).."  ·  间距 "..d.microSpacing.."  ·  不透明度 "..pct(d.microAlpha)
end

local channels={{"综合","综","ffdb9a"},{"队伍","P","90dbff"},{"交易","交","ffb987"}}
local messages={
    {"青禾","ff945d","城门口集合。","药水带齐了吗？","收购寒冰水晶。"},
    {"霜语","6ecaff","有人去林地吗？","法力已满。","出售紫晶戒指。"},
    {"晨曦","ff9bc9","还差一位。","我照顾后排。","代工布包。"},
    {"铁卫","d8ad71","马上到。","准备出发。","可用材料交换。"},
}
local function hex(c) return string.format("%02x%02x%02x",c[1]*255,c[2]*255,c[3]*255) end
function P:Chat(mode)
    local d=DFUI.tempDB.Chat
    frame(0,0,326,247)
    label(channels[mode][1],12,-9,258,gold)
    box(12,-33,302,1,.48,.4,.25)
    local brackets=d.timestampBrackets=="无" and "" or d.timestampBrackets
    local clock=d.timestampFormat=="十二小时" and "08:36:12 PM" or d.timestampFormat=="时分秒" and "20:36:12" or "20:36"
    local stamp=d.chatTimestamps and "|cff"..hex(d.chatTimestampColor)..string.sub(brackets,1,1)..clock..string.sub(brackets,2,2).."|r " or ""
    for i=1,6 do
        local a=messages[math.mod(i-1,4)+1]
        local ch=mode==1 and math.mod(i-1,3)+1 or mode
        local c=channels[ch]
        local line=stamp.."|cff"..c[3].."["..c[d.chatAbbreviate and 2 or 1].."] |cff"..(d.playerColors and a[2] or c[3]).."["..a[1].."] |cff"..c[3]..a[ch+2].."|r"
        local f=text(line,11,-44-(i-1)*24,d.showButtons and 275 or 305,21,12,nil,"LEFT",d.outline and "OUTLINE" or "")
        if d.fadeChat and i<=2 then f:SetAlpha(.3) end
    end
    label(d.chatURLDetect and "|cff"..hex(d.chatURLColor).."[example.org]|r" or "example.org",11,-188,255)
    if d.showButtons then
        for i,v in ipairs({"+","^","v"}) do
            local t=box(292,-44-(i-1)*25,22,22,1,1,1)
            tint(t,d.chatColor,d.chatDarkMode)
            t:SetAlpha(d.blizzardButtons and .48 or .23)
            label(v,292,-46-(i-1)*25,22,nil,"CENTER")
        end
    end
    frame(9,-213,308,25,muted)
    label("说    我在城门口等你。",16,-216,294,nil,d.centerInput and "CENTER" or "LEFT")
    return channels[mode][1].."  ·  "..(d.chatTimestamps and d.timestampFormat or "无时间戳").."  ·  "..(d.playerColors and "职业色" or "频道色")
end

function P:Assist(mode)
    local d=DFUI.tempDB.Assist
    local active=d.masterOn~=false and d.enabled~=false
    local low,peace=mode==3,mode==2
    local warning=active and low and d.safeHealth
    local red={1,.35,.26}
    if warning then box(0,0,294,310,.58,.04,.01,.25) end
    if warning or (active and d.uiCombatAlert) then
        label(warning and "生命值过低" or peace and "脱离战斗" or "进入战斗",0,-10,294,warning and red or peace and green or gold,"CENTER",18)
    end
    if active and d.uiTargetArrow then
        local style=DFUI.Assist.TargetArrowStyles[DFUI.Assist.GetTargetArrowStyleIndex()]
        tile(122,-42,50,60,D.root.."assist\\"..style.name)
    end
    label("晨雾守卫",0,-106,294,gold,"CENTER",15)
    frame(37,-131,220,17)
    local hp=peace and 100 or low and 28 or 76
    box(37,-131,220*hp/100,17,.77,.16,.09)
    label(hp.."%",37,-131,220,nil,"CENTER",12)
    label("58 级    人型生物    精英",0,-155,294,muted,"CENTER",12)
    if active and d.uiMobInfo then label("护甲 2850    攻速 2.0 秒",0,-176,294,nil,"CENTER",12) end
    if active and d.uiAttackBar and not peace then
        label("攻击计时",0,-206,294,gold,"CENTER",12)
        frame(63,-225,168,16)
        box(63,-225,103,16,.61,.42,.16)
        label("1.6 / 2.6 秒",63,-225,168,nil,"CENTER",11)
    end
    label("自身生命值    "..(low and "18%" or peace and "100%" or "92%"),0,-266,294,warning and red or muted,"CENTER")
    return not active and "辅助总开关已关闭" or warning and "血量报警 · 仅模拟画面" or "战斗提示 · 模拟目标"
end
