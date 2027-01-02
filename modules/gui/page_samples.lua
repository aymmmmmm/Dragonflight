-- Only the shared canvas is drawn here. A scene never opens a bag, targets a
-- unit or sends a message. Modes and sample contents live outside the profile.
local function attachPages(P)
local D=P.draw
local tile,box,text,tint=D.tile,D.box,D.text,D.tint
local gold,muted=DFUI.Typography.gold,DFUI.Typography.hint
P.pages={
    Tips={tab=8,title="物品提示",options={"装备","材料","消耗品"}},
    Cooldown={tab=7,title="冷却与距离",options={"冷却中","超出距离","冷却结束","个人战斗资源条"}},
    Bags={tab=8,title="背包",options={"背包","银行"}},
    Chat={tab=10,title="聊天",options={"综合","队伍","交易"}},
    Tooltip={tab=11,title="提示框",options={"玩家","怪物","装备对比","角色装备"}},
    Loot={tab=11,title="拾取",options={"掉落","投骰"}},
    Micro={tab=12,title="微型菜单",wide=true,options={"常规","悬停"}},
    Map={tab=13,title="小地图",options={"林地","城镇"}},
    Xprep={tab=15,title="经验与声望",options={"常规","悬停","获得经验","声望提升","满级"}},
    Assist={tab=17,title="战斗",options={"进入战斗","脱离战斗","低血量","呼吸不足","精英目标","危险区域"}},
}
local function pct(v) return math.floor(v*100+.5).."%" end
-- 面板上的文字用阴影；over 为真表示文字叠在图标、状态条或地图上，改用描边。
local function label(s,x,y,w,c,align,size,over)
    local f=text(tostring(s),x,y,w,(size or 13)+5,size or 13,nil,align or "LEFT",over and "OUTLINE" or "",over)
    if c then f:SetTextColor(unpack(c)) end
    return f
end
-- The client batches textures within a draw layer. A full-size rectangle
-- behind another one can end up on top after the pool is reused. Draw
-- only the four edge pixels, and keep the surface below the content.
local edgeColor={.39,.33,.23}
local function frame(x,y,w,h,color,layer)
    local c=color or edgeColor
    layer=layer or "BACKGROUND"
    box(x,y,w,h,.055,.051,.047,1,layer)
    box(x-1,y+1,w+2,1,c[1],c[2],c[3],1,layer)
    box(x-1,y-h,w+2,1,c[1],c[2],c[3],1,layer)
    box(x-1,y,1,h,c[1],c[2],c[3],1,layer)
    box(x+w,y,1,h,c[1],c[2],c[3],1,layer)
end
local art=DFUI.ItemArt
local function item(name,x,y,size,outer,quality,layer)
    local offset=0
    if not outer then outer,offset=art.BorderSize(size) end
    local pad=(outer-size)/2-offset
    local icon=tile(x,y,size,size,"Interface\\Icons\\"..name,layer)
    art.Icon(icon)
    -- tile 重置材质、混合、透明度及颜色。示例格不创建背包按钮或脚本。
    art.Border(tile(x-pad,y+pad,outer,outer,nil,"OVERLAY"),quality)
    return icon
end
-- epic、rare 是物品品质色，其余文字颜色取自统一色板。
local epic,rare={.76,.48,1},{.32,.69,1}
local blue,green=DFUI.Typography.blue,DFUI.Typography.green
local stock={
    {"INV_Jewelry_Ring_15","紫晶戒指",4,"手指",1},
    {"INV_Misc_Gem_Crystal_02","寒冰水晶",3,"宝石",2},
    {"INV_Misc_Herb_10","银叶草",2,"草药",5},
    {"INV_Fabric_Linen_01","亚麻布",1,"布料",8},
    {"INV_Potion_51","治疗药水",1,"药水",3},
    {"INV_Potion_76","法力药水",1,"药水",20},
    {"INV_Misc_Food_15","干酪",1,"食物",10},
    {"INV_Ore_Copper_01","铜矿石",1,"矿石",12},
    {"INV_Sword_04","精钢长剑",3,"武器",1},
    {"INV_Jewelry_Necklace_01","琥珀项链",2,"颈部",1},
    {"INV_Misc_Gem_Ruby_01","红宝石",2,"宝石",3},
    {"INV_Misc_Gem_Emerald_02","翡翠",2,"宝石",2},
    {"INV_Misc_Herb_01","宁神花",1,"草药",14},
    {"INV_Misc_Herb_02","地根草",1,"草药",9},
    {"INV_Misc_Herb_03","魔皇草",1,"草药",6},
    {"INV_Fabric_Wool_01","毛料",1,"布料",13},
    {"INV_Fabric_Silk_01","丝绸",1,"布料",16},
    {"INV_Misc_Bandage_02","厚绷带",1,"绷带",8},
    {"INV_Drink_01","清凉的泉水",1,"饮料",20},
    {"INV_Misc_Food_01","面包",1,"食物",16},
    {"INV_Ore_Tin_01","锡矿石",1,"矿石",8},
    {"INV_Ore_Iron_01","铁矿石",1,"矿石",7},
    {"INV_Ingot_Iron","铁锭",1,"金属",12},
    {"INV_Misc_Note_01","密封的信件",1,"任务",1},
}
P.lootItems=stock -- The HUD uses the same four example drops as the settings page.
local sortedSlots={1,9,10,2,2,11,12,5,6,6,18,18,7,20,19,19,3,13,13,14,15,8,8,21,22,22,23,4,4,16,16,17,17,24}
local packSlots={9,10,1,5,6,18,7,19,3,4,11,24,13,2,12,14,20,16,2,17,8,21,22,23,15,13,4,16,17,18,6,19,8,22}
-- Hit targets follow the fitted canvas, and are released before the texture
-- pool is handed to a different scene. No global search or minimap handlers.
function P:ReleasePageInputs()
    self.coolPlaying,self.rangeElapsed=nil,nil
    self.chatLink=nil
    if self.alertSlider then self.alertSlider:Hide() self.alertSlider:ClearAllPoints() end
    if self.gearModel then self.gearModel:Hide() self.gearModel:ClearAllPoints() end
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
        local f=CreateFrame("EditBox",nil,P.canvas)
        P.bagFilter=f
        f:SetWidth(152)
        f:SetHeight(20)
        f:SetAutoFocus(false)
        f:SetMaxLetters(24)
        local hint,clear=DFUI.StylePanelSearch(f,12)
        hint:SetText(DFUI.L("搜索物品"))
        local function reset() f:ClearFocus() f:SetText("") end
        clear:SetScript("OnClick",reset)
        f:SetScript("OnEscapePressed",reset)
        f:SetScript("OnEnterPressed",function() f:ClearFocus() end)
        f:SetScript("OnTextChanged",function()
            if (f:GetText() or "")=="" then hint:Show() clear:Hide() else hint:Hide() clear:Show() end
            if P.shown and P.kind=="Bags" and f:IsShown() then P:Select("Bags",P.mode) end
        end)
    end
    local f=P.bagFilter
    local anchor=box(15,-8,152,20,0,0,0,0,"BORDER")
    f:ClearAllPoints()
    f:SetPoint("CENTER",anchor,"CENTER",0,0)
    f:Show()
    return f:GetText() or ""
end
-- The editor and the inventory sample share the live bar's atlas and spacing.
function P:BagButtons(d,w,top,scale)
    local money=DFUI.Inventory.art
    local bag=DFUI.BagButtonArt
    local b=30*d.bagScale*scale
    local cy=top-b/2
    local function decorate(t)
        tint(t,d.bagColor,d.bagDarkMode)
        t:SetAlpha(d.bagAlpha)
    end
    local main=tile(w-b,top,b,b,money.."bagslots2x.blp")
    bag.Main(main)
    main:SetAlpha(d.bagAlpha)
    local color=d.bagColor
    if d.bagDarkMode>0 or color[1]~=1 or color[2]~=1 or color[3]~=1 then
        decorate(tile(w-b,top,b,b,money.."bagslotCutout.blp","OVERLAY"))
    end
    -- Small buttons stay at scale 1 when only the main backpack is resized.
    local function slotLayer(cx,y,layer)
        local size=bag.slotSize*scale
        local t=tile(cx-size/2,cy+size/2,size,size,money.."bagslots2x.blp",layer)
        local dx,dy=bag.Slot(t,295,y,28.5,28.5)
        D.place(t,cx-size/2+dx*scale,cy+size/2+dy*scale,size,size)
        decorate(t)
    end
    for i=1,(d.toggleBags and 4 or 0) do
        local cx=w-b-(16+(i-.5)*30)*scale
        slotLayer(cx,64,"BACKGROUND")
        local pic=tile(cx,cy,1,1,nil)
        local size=bag.Portrait(pic,"Interface\\Icons\\INV_Misc_Bag_10",bag.iconSize*scale)
        D.place(pic,cx-size/2,cy+size/2,size,size)
        pic:SetAlpha(d.bagAlpha)
        slotLayer(cx,1,"OVERLAY")
    end
    if d.showToggle then
        local s=d.bagScale*scale/1.8
        local arrow=tile(w-b-19*s,cy+8.5*s,28*s,17*s,money.."expand.tga","OVERLAY")
        if not d.toggleBags then arrow:SetTexCoord(1,0,0,1) end
        decorate(arrow)
    end
end
function P:Bags(mode)
    local d=(self.profile or DFUI.tempDB).Bags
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
    if self.static then
        search=false
        quality=self.profile.Items.enabled and self.profile.Items.qualityBorders
    end
    local query=filterBags(search)
    if not search then label(bank and "银行" or "随身物品",10,-9,110,gold) end
    label(layout.."  ·  "..used.." / 40",180,-9,w-190,muted,"RIGHT")
    local k=34/37
    for i=1,40 do
        local col,row=math.mod(i-1,8),math.floor((i-1)/8)
        local x,y=10+col*37+(split and col>=4 and 12 or 0),-36-row*37
        local left,top=x-1,y+1
        local v
        if i<=used then
            local n=layout=="分类" and sortedSlots[i] or packSlots[bank and math.mod(i+8,used)+1 or i]
            v=stock[n]
        end
        local q=quality and v and v[3] or nil
        if v then
            item(v[1],left+k,top-k,35*k,34,q,"BORDER")
            if d.markNew and not bank and (i==3 or i==19) then
                local path,uv=DFUI.Inventory:NewItemGlow(v[3])
                local glow=tile(left-k,top+k,39*k,39*k,path,"ARTWORK")
                glow:SetTexCoord(unpack(uv))
                glow:SetBlendMode("ADD")
            end
            if not bank and v[4]=="任务" then
                tile(left,top-19*k,18*k,18*k,"Interface\\GossipFrame\\AvailableQuestIcon","OVERLAY")
            end
            local dim=query~="" and not string.find(v[2],query,1,true)
            if v[5]>1 then
                label(v[5].."",x,y-17,31,nil,"RIGHT",12,true):SetAlpha(dim and .2 or 1)
            end
            if dim then box(left,top,34,34,0,0,0,.8,"OVERLAY") end
        else
            tile(left+k,top-k,35*k,35*k,DFUI.Inventory.art..(bank and "bank-empty.tga" or "empty.tga"))
            art.Border(tile(left,top,34,34,nil,"OVERLAY"),nil)
        end
    end
    if bank and d.toggleBags then
        for i=1,6 do item("INV_Misc_Bag_10",10+(i-1)*23,-224,19,21,nil) end
    end
    local money=DFUI.Inventory.art
    tile(w-158,-225,8,18,money.."coin-left.tga","BORDER")
    tile(w-150,-225,132,18,money.."coin-middle.tga","BORDER")
    tile(w-18,-225,8,18,money.."coin-right.tga","BORDER")
    for i,key in ipairs({"gold","silver","copper"}) do
        local x=w-125+(i-1)*48
        label(({"126","41","20"})[i],x-31,-225,29,nil,"RIGHT",12)
        tile(x,-227,14,14,money..key..".tga")
    end
    if d.showBags then self:BagButtons(d,w,-268,.7/a) end
    return (DFUI.Inventory:External() and "Bagshui 接管  ·  " or "")..layout.."  ·  "..pct(a)..(not d.showBags and "  ·  按钮栏隐藏" or d.hoverShow and "  ·  模拟悬停" or "")
end

-- Use the live atlas slices, with inert sample data on the settings canvas.
local function rollSample(v,y,bound,ratio,qualityTimer)
    local a = DFUI.LootRoll.art
    local r,g,b = DFUI.ItemInfo:Color(v[3])
    box(3,y-57,190,8,0,0,0,1,"BACKGROUND")
    local fill = tile(3,y-57,190*ratio,8,a.bar,"BORDER")
    fill:SetTexCoord(0,ratio,0,1)
    if qualityTimer then fill:SetVertexColor(r,g,b,.8)
    else fill:SetVertexColor(.8,.8,.8,.8) end
    if ratio>0 and ratio<1 then
        local cap=math.min(4,190*ratio)
        tile(3+190*ratio-cap,y-57,cap,8,DFUI.Motion.edges.."tip.tga","BORDER")
    end
    a.Background(tile(0,y,277,67,nil,"ARTWORK"))
    a.Border(tile(-4.5,y+4.5,286,76,nil,"OVERLAY"),r,g,b)
    tile(10,y-13,34,34,"Interface\\Icons\\"..v[1])
    a.Rim(tile(6,y-9,42,42,nil,"OVERLAY"),v[3])
    if v[5]>1 then
        a.Font(text(tostring(v[5]),10,y-31,29,14,12,nil,"RIGHT","OUTLINE",true),true)
    end
    -- 先取空白文字控件，避免示例画布按默认字体提前截断长物品名。
    local title = text("",0,y,1,1,15,nil,"LEFT","")
    local bind = text("",0,y,1,1,11,nil,"LEFT","")
    a.ItemText(title,bind,DFUI.L(v[2]),bound,D.place,y)
    title:SetTextColor(r,g,b)
    for _,spec in ipairs({a.NEED,a.PASS,a.GREED}) do
        a.Button(tile(spec[1],y-spec[2],32,32,nil,"OVERLAY"),spec,3)
    end
end

function P:Loot(mode)
    local d=(self.profile or DFUI.tempDB).Loot
    self.requested=d.scale
    if mode==2 then
        rollSample(stock[1],0,true,21/30,d.roll_rarity_timer)
        rollSample(stock[2],-100,false,12/30,d.roll_rarity_timer)
        return pct(d.scale).."  ·  "..(d.roll_rarity_timer and "品质色计时" or "统一计时")
    end
    frame(0,0,258,254)
    label("战利品",0,-8,258,gold,"CENTER",16)
    if d.mousecursor then tile(-17,-254,28,28,"Interface\\Cursor\\Point") end
    local motion=DFUI.Motion
    local path=motion.rowPath()
    for i=1,4 do
        local v=stock[i]
        local c={DFUI.ItemInfo:Color(v[3])}
        local y=-36-(i-1)*53
        local bg=tile(8,y,242,49,path,"BORDER")
        motion.lootCard(bg,path,0)
        motion.lootCard(tile(8,y,242,49,path,"BORDER"),path,1)
        if d.quality_glow and v[3]>=d.glow_threshold then
            motion.lootTint(bg,path,c[1],c[2],c[3])
        else motion.lootTint(bg,path) end
        item(v[1],14,y-5,36,nil,d.quality_border and v[3] or nil)
        label(v[2],65,y-(d.show_item_type and 5 or 15),146,c)
        if d.show_item_type then label(v[4],65,y-25,146,muted,nil,12) end
        if v[5]>1 then label("× "..v[5],200,y-15,41,nil,"RIGHT",12) end
    end
    return pct(d.scale).."  ·  "..(d.quality_glow and "高亮不低于 "..({"灰","白","绿","蓝","紫","橙"})[d.glow_threshold+1] or "背景高亮关闭")
end

-- Sample data only. No inventory scans or calls into live tooltip hooks.
local tips={
    {"INV_Jewelry_Ring_15","紫晶戒指",4,18395,"装备后绑定","手指    +12 智力    +8 耐力",1,0,{1,24,0}},
    {"INV_Misc_Herb_10","银叶草",1,765,"制作材料","一种常见的草药。",12,24,{0,0,10},20},
    {"INV_Potion_51","强效治疗药水",1,1710,"消耗品","使用后恢复生命值。",5,3,{0,1,25},5},
}
local tipGray,tipGold={.72,.72,.72},{1,.82,0}
local function selectMode(mode)
    P:Select(P.kind,mode)
    return true
end
local function choice(x,y,w,title,selected,idx,fn)
    local hit=box(x,y,w,24,selected and .20 or .09,selected and .15 or .08,.055,.9,"BORDER")
    if selected then box(x,y-23,w,1,.95,.73,.31) end
    label(title,x,y-3,w,selected and gold or muted,"CENTER",12)
    P:Hit(hit,idx,fn)
end
function P:Tips(mode)
    local d=DFUI.tempDB.Items
    local v=tips[mode]
    for i,t in ipairs(tips) do
        local x=117+(i-2)*51
        if mode==i then box(x-4,4,44,44,1,.81,.22,1,"BORDER") end
        local tex=item(t[1],x,0,36,42,t[3])
        if i>1 then label(t[7],x,-20,34,nil,"RIGHT",12,true) end
        self:Hit(tex,i,selectMode)
    end
    local lines={}
    local function add(title,value)
        table.insert(lines,{title,value})
    end
    local level=d.enabled and d.itemDetails and mode==1
    if d.enabled and d.itemDetails then
        if v[10] then add("堆叠上限",v[10])
        else add("附魔","+4 智力") end
        add("物品 ID",v[4])
    end
    if d.enabled and mode==2 and d.professionDetails then add("材料用途","炼金术") end
    if d.enabled and d.stockDetails then add("库存合计",v[7]+v[8]) end
    if d.enabled and d.vendorPrice then add("商人收购价",v[9]) end
    local offset=level and 21 or 0
    frame(0,-56,270,90+offset+table.getn(lines)*21)
    label(v[2],15,-68,240,mode==1 and epic or nil,nil,16)
    if level then label("物品等级 63",15,-92,240,tipGold) end
    label(v[5],15,-92-offset,240)
    label(v[6],15,-113-offset,240)
    for i,row in ipairs(lines) do
        local y=-134-offset-(i-1)*21
        label(row[1],15,y,130,tipGray)
        if type(row[2])=="table" then
            local x=242
            for j=3,1,-1 do
                local amount=row[2][j]
                if amount>0 then
                    local coin=({"gold","silver","copper"})[j]
                    tile(x,y-2,13,13,DFUI.Inventory.art..coin..".tga")
                    label(amount,x-27,y,26,nil,"RIGHT")
                    x=x-40
                end
            end
        else
            label(row[2],147,y,108,nil,"RIGHT")
        end
    end
    return d.enabled and "点击图标切换物品" or "物品增强已关闭"
end

local rings={
    {"紫晶戒指","15",12,8},{"星辉指环","20",8,6},{"月影指环","36",14,5},
}
local function ringComparison()
    local compare=DFUI.tempDB.ItemCompare
    local pair=compare.enabled and compare.enableItemCompare
    local stacked=P.pageSide
    for i=1,(pair and 3 or 1) do
        local worn=i>1
        local name,id,int,sta=unpack(rings[i])
        local wide=stacked and not worn
        local w=wide and 314 or stacked and 152 or 174
        local x=stacked and (i==3 and 162 or 0) or (i-1)*(w+10)
        local y=stacked and worn and -104 or 0
        local h=wide and 92 or worn and not compare.showDelta and 100 or 152
        frame(x,y,w,h,worn and muted or epic)
        item("INV_Jewelry_Ring_"..id,x+12,y-13,32,40,worn and 3 or 4)
        label(name,x+53,y-9,w-58,worn and rare or epic,nil,14)
        if worn then
            tile(x+49,y-28,98,21,DFUI.ItemCompare.texture)
            label("已装备 · 戒指 "..(i-1),x+49,y-29,98,gold,"CENTER",11)
        elseif DFUI.tempDB.Items.enabled and DFUI.tempDB.Items.itemDetails then
            label("物品等级 63",x+53,y-30,w-58,tipGold,nil,12)
        end
        local top=wide and 12 or 55
        label("+"..int.." 智力",x+10,y-top,w-20,nil,wide and "RIGHT" or "LEFT")
        label("+"..sta.." 耐力",x+10,y-top-19,w-20,nil,wide and "RIGHT" or "LEFT")
        if not worn or compare.showDelta then
            local line=y-(wide and 57 or 100)
            box(x+10,line,w-20,1,.45,.36,.21)
            if not worn then
                label("手指",x+10,line-8,w-20)
                label("待装备",x+10,line-8,w-20,muted,"RIGHT")
            else
                label("替换戒指 "..(i-1).." 后",x+10,line-6,w-20,gold,nil,12)
                local rows=DFUI.ItemCompare:Delta({values={int=rings[1][3],sta=rings[1][4]}},{values={int=int,sta=sta}})
                for j,row in ipairs(rows) do
                    label(row[1],x+10+(j-1)*(w-20)/2,line-26,(w-20)/2,row[2]>0 and green or DFUI.Typography.red,nil,12)
                end
            end
        end
    end
    return pair and (compare.alwaysCompare and "始终对比" or "Shift · 装备对比") or "装备对比已关闭"
end

local equipment={
    {"头部","Helmet_01",66,"霜纹头冠"},{"颈部","Jewelry_Necklace_12",61,"月光项链"},
    {"肩部","Shoulder_12",66,"冰川衬肩","耐力 +5"},{"背部","Misc_Cape_11",63,"星夜披风"},
    {"胸部","Chest_Cloth_17",66,"寒霜长袍","所有属性 +4"},{"衬衣","Shirt_01",0,"白色衬衣"},
    {"战袍","Shirt_GuildTabard_01",0,"公会战袍"},{"手腕","Bracer_07",60,"秘法护腕","智力 +7"},
    {"手部","Gauntlets_10",61,"巫师手套"},{"腰部","Belt_22",62,"奥术腰带"},
    {"腿部","Pants_08",66,"冰鳞长裤"},{"脚部","Boots_Cloth_05",62,"旅者长靴"},
    {"戒指 1","Jewelry_Ring_20",62,"星辉指环"},{"戒指 2","Jewelry_Ring_15",63,"紫晶戒指"},
    {"饰品 1","Trinket_Naxxramas05",67,"琥珀护符"},{"饰品 2","Misc_Orb_01",64,"寒冰宝珠"},
    {"主手","Sword_07",70,"霜语之刃","+30 法术强度"},{"副手","Misc_Gem_Sapphire_02",64,"月光宝石"},
    {"远程","Wand_04",62,"星火魔杖"},
}
local function gearPick(i) P.gearSlot=i end
local function gearView(i) P.inspectGear=i==2 end
local function gearOption(i)
    if i==1 then P.hideGearStats=not P.hideGearStats else P.hideGearFocus=not P.hideGearFocus end
end
local function characterGear()
    local d=DFUI.tempDB.Character
    local levels=d.enabled and d.showItemLevel
    local borders=d.enabled and d.showItemRarity
    local idx=P.gearSlot or 3
    local inspect=P.inspectGear
    choice(0,31,64,"角色",not inspect,1,gearView)
    choice(67,31,64,"观察",inspect,2,gearView)
    choice(150,31,76,"属性栏",not P.hideGearStats,1,gearOption)
    choice(229,31,89,"选中高亮",not P.hideGearFocus,2,gearOption)
    local left=P.hideGearStats and 60 or 0
    local bg=tile(left+30,0,135,226,D.root.."character\\doll-scene-human.tga","BACKGROUND")
    bg:SetTexCoord(0,.89,0,.69)
    bg:SetVertexColor(.6,.6,.6)
    local area=box(left+34,-33,127,157,.1,.09,.06,.1)
    -- An independent portrait model is never attached to the character or inspect frame.
    if not P.gearModel then
        local model=CreateFrame("PlayerModel",nil,P.canvas)
        model:EnableMouse(false)
        P.gearModel=model
    end
    local model=P.gearModel
    model:ClearAllPoints()
    model:SetAllPoints(area)
    model:Show()
    if model.SetUnit then model:SetUnit("player") end
    label(inspect and "观察示例" or "角色示例",left+30,-5,135,gold,"CENTER",14)
    label("60 级",left+30,-23,135,nil,"CENTER",11)
    for i,slot in ipairs(equipment) do
        local x=left+(i>16 and 56+(i-17)*29 or i>8 and 169 or 0)
        local y=i>16 and -197 or -math.mod(i-1,8)*29
        local q=borders and slot[3]>0 and (math.mod(i,2)==1 and 4 or 3) or 1
        if idx==i and not P.hideGearFocus then box(x-3,y+3,30,30,1,.84,.22,1,"BORDER") end
        local art=item("INV_"..slot[2],x,y,24,28,q)
        P:Hit(art,i,gearPick)
        if levels and slot[3]>0 then label(slot[3],x,y-10,23,nil,"RIGHT",10,true) end
    end
    if not P.hideGearStats then
        local stats=inspect and {3050,4900,294,172,387,"15%"} or {3444,5240,312,184,426,"16%"}
        label("角色属性",201,-6,117,gold,"CENTER")
        for i,name in ipairs({"生命","法力","智力","耐力","法术强度","暴击"}) do
            label(name,205,-10-22*i,69,muted,nil,12)
            label(stats[i],273,-10-22*i,44,i==1 and green or i==2 and blue or nil,"RIGHT",12)
        end
        if levels then
            box(205,-167,112,1,.47,.39,.24)
            label("平均装等 64",205,-177,112,gold,"CENTER")
            label("装备评分 386",205,-199,112,gold,"CENTER")
        end
    end
    local slot=equipment[idx]
    label(slot[1],0,-239,62,muted)
    label(slot[4],62,-239,150,gold)
    label(levels and slot[3]>0 and "装等 "..slot[3] or "已装备",207,-239,111,nil,"RIGHT")
    if levels and slot[5] then label("附魔  "..slot[5],0,-260,318,green,"CENTER",12) end
    return d.enabled and "角色外观取自本人，装备与属性为模拟值" or "角色面板模块已关闭"
end

function P:Tooltip(mode)
    if mode==3 then return ringComparison() end
    if mode==4 then return characterGear() end
    local d=(self.profile or DFUI.tempDB).Tooltip
    local w=214
    local h=65+(d.unitDetails and 49 or 0)+(d.showTargetTarget and 21 or 0)+(d.showDistance and 21 or 0)
    tile(0,0,27,27,"Interface\\Cursor\\Point")
    local wspace=DFUI.gui.Workspace
    local fixedHUD=not d.toolTipMouse and wspace and wspace.hudTargets and wspace.hudTargets["Tooltip.toolTipX"]=="DFUITooltipAnchor"
    local x,y=d.toolTipX,d.toolTipY
    if fixedHUD then x,y=0,0 end
    if d.toolTipMouse then y=y+h else x=x+42 y=y+15 end
    frame(x,y,w,h)
    local npc=mode==2
    label(npc and "敌对生物" or "玩家",x+10,y-9,w-20,npc and {1,.44,.28} or blue,nil,16)
    label(npc and "58 级  人型生物" or (d.unitDetails and "60 级  人类  法师" or "60 级  人类"),x+10,y-34,w-20)
    local row=y-56
    if d.unitDetails then
        label(npc and "精英" or "〈公会名称〉 会员",x+10,row,w-20,muted)
        row=row-24
        box(x+10,y-h+25,w-20,16,.09,.12,.13,1,"BORDER")
        box(x+10,y-h+25,(w-20)*.82,16,.13,.51,.29)
        label("3444 / 4200",x+10,y-h+25,w-20,nil,"CENTER",12,true)
    end
    if d.showTargetTarget then label(npc and "目标    玩家" or "目标    敌对生物",x+10,row,w-20,gold) row=row-21 end
    if d.showDistance then label("距离    12 码",x+10,row,w-20,gold) end
    local position=fixedHUD and "固定位置  ·  HUD" or (d.toolTipMouse and "跟随鼠标" or "固定位置").."  ·  "..d.toolTipX..", "..d.toolTipY
    return position..(d.showDistance and "  ·  模拟距离（需 UnitXP）" or "")
end

local mapRoot=D.root.."minimap\\"
function P:Map(mode)
    local d=(self.profile or DFUI.tempDB).Map
    local w=d.mapSize
    local r=w/2
    local edge=10+(w-140)*16/210
    if not self.static then self.canvas:SetAlpha(d.mapAlpha) end
    -- Native terrain tiles, not parchment from the world map. The base
    -- client's md5translate.trs maps these to Azeroth map31_49 and map30_48.
    local path="Textures\\Minimap\\"..(mode==1 and "8b89a1a8708c4fd57cf24ba14c79c755.blp"
        or "fd3fb8f00717f58b18ceb84e74ec2960.blp")
    local count=d.mapSquare and 1 or 96
    -- The native 64px round mask has a one-pixel transparent margin.
    local diameter=d.mapSquare and w or w*62/64
    local zoom=1/(1+(d.showZoom and self.mapZoom or 0)*.45)
    for i=0,count-1 do
        local v=(i+.5)/count
        local half=d.mapSquare and .5 or math.sqrt(v*(1-v))
        local u=half*zoom*diameter/w
        local top=.5+zoom*diameter/w*(i/count-.5)
        tile(-half*diameter,diameter*(.5-i/count),2*half*diameter,diameter/count,path,"BACKGROUND"):SetTexCoord(.5-u,.5+u,top,top+zoom*diameter/w/count)
    end
    for i=1,4 do
        local x,y,cw,ch=DFUI.MapRimCap(i,d.mapSquare,(w+2*edge)/512)
        DFUI.PaintMapCap(tile(x-cw/2,y+ch/2,cw,ch,nil,"BACKGROUND"),i)
    end
    local function rim(file,layer)
        return tile(-r-edge,r+edge,w+edge*2,w+edge*2,mapRoot..file..".tga",layer)
    end
    if d.mapShadow then rim(d.mapSquare and "map_dragonflight_square_shadow" or "uiminimapshadow","BORDER"):SetAlpha(d.alphaShadow) end
    local frame=tile(-r-edge,r+edge,w+edge*2,w+edge*2,nil,"ARTWORK")
    DFUI.PaintMapRim(frame,d.mapSquare)
    tint(frame,d.mapColor,d.mapDarkMode)
    if d.playerArrow then
        tile(-16,16,32,32,mapRoot.."MinimapArrow.blp","OVERLAY")
    else
        tile(-15,15,30,30,"Interface\\Minimap\\MinimapArrow","OVERLAY")
    end
    label("N",-15,r-5,30,gold,"CENTER",nil,true)
    if mode==2 and d.showPing then
        local y=w*.24+10
        box(-45,y,90,20,.04,.028,.018,.82,"ARTWORK")
        box(-45,y-19,90,1,.87,.63,.24,.72,"ARTWORK")
        label("信号 · 星河",-45,y-1,90,gold,"CENTER",13,true)
    end
    if d.trackWaypoint then
        local x=(r-13)*(d.mapSquare and 1 or .8)
        local arrow=tile(x-13.5,x*.75+13.5,27,27,DFUI:GetInfoOrCons("media").."map\\navigation.tga","OVERLAY")
        DFUI.MapNavigation:Rotate(arrow,.8,-.6)
        label("236 码",-32,-r+28,64,gold,"CENTER",13,true)
    end
    if d.showSunMoon then
        tile(r-10,r-2,28,28,"Interface\\Minimap\\HumanUITile-TimeIndicator","OVERLAY"):SetTexCoord(.5,1,0,1)
    end
    if d.showZoom then
        self.mapButtons=self.mapButtons or {}
        local size=32*d.scaleZoom
        for i=1,2 do
            local offset=(i-1)*size
            local x,y=r+d.zoomX-offset,-r+d.zoomY-offset
            local t=tile(x,y,size,size,mapRoot..(i==1 and "ZoomIn32.tga" or "ZoomOut32.tga"),"OVERLAY")
            tint(t,d.mapColor,d.mapDarkMode)
            t:SetAlpha(d.alphaZoom)
            if not self.static then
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
        end
    else self:ReleasePageInputs() end
    if d.showTopPanel then
        local width,height=d.topPanelWidth,d.topPanelHeight
        local gap=DFUI.MapHeaderGap(d)
        local y=d.headerBelow and -r-gap or r+gap+height
        local font=DFUI.env.GetFontPath(d.topPanelFont)
        tile(-width/2,y,width+5,height+20,mapRoot.."uiminimap_toppanel.tga","BACKGROUND")
        local mid=y-height/2
        local clock=d.timeFormat12h and "08:36 PM" or "20:36"
        local zx,zw,tx,tw,size=DFUI.MapHeaderLayout(d,clock,font,0)
        text(mode==1 and "艾尔文森林" or "暴风城",-width/2+zx,mid+d.zoneTextY+(d.zoneTextSize+3)/2,zw,d.zoneTextSize+3,d.zoneTextSize,font,"LEFT"):SetTextColor(unpack(gold))
        if d.mapTime then text(clock,width/2-tw+tx,mid+d.timeY+(size+3)/2,tw-2,size+3,size,font,"RIGHT") end
    end
    return (d.mapSquare and "方形" or "圆形").."  ·  "..w.." × "..w.."  ·  "..pct(d.mapAlpha)
end

-- The sample owns no events or player data. Its transparent slot lets the
-- canvas fit the entire metal frame while the HUD renderer handles its children.
local XP=DFUI.XPTracker
function P:ClearXPSample()
    local s=self.xpSample
    XP.StopGain(s)
    s.bar:Hide()
    s.bar:ClearAllPoints()
    s.slot=nil
end

local function experience(scene,d,mode)
    local s=scene.xpSample
    if not s then
        s=XP.Bar(CreateFrame("StatusBar",nil,scene.canvas))
        s.bar:EnableMouse(false)
        XP.Caption(s)
        scene.xpSample=s
    end
    local gain=not scene.static and mode==3
    s.value,s.cap,s.rest=gain and 39200 or 36800,56000,11200
    -- Fixed preview character. Live challenges must not change this sample.
    s.modes=s.modes or {}
    s.kills=XP.Kills(42,s.cap-s.value,s.rest,s.modes)
    XP.Resize(s,d)
    local x=-s.width/2
    local offset=s.width*2/563
    local slot=box(x-offset,0,s.edge:GetWidth(),s.edge:GetHeight(),0,0,0,0,"BACKGROUND")
    s.slot=scene.nt
    s.bar:SetScale(1)
    s.bar:SetPoint("TOPLEFT",slot,"TOPLEFT",offset,0)
    s.bar:SetAlpha(d.xpBarAlpha)
    s.bg:SetVertexColor(1,1,1,d.bgAlpha)
    tint(s.edge,d.xprepColor,d.xprepDarkMode)
    if d.showXpText and (not d.hoverXP or mode==2) then
        XP.Header(s)
        s.caption:Show()
    else s.caption:Hide() end
    if gain then
        XP.StartGain(s,36800)
        scene.canvas:SetScript("OnUpdate",function()
            XP.AnimateGain(s)
            if not s.gainStart then scene.canvas:SetScript("OnUpdate",nil) end
        end)
    end
    XP.Paint(s)
    s.bar:Show()
    if scene.static then return end
    label("经验  ·  42 级",x,23,s.width-62,gold)
    label(pct(s.value/s.cap),s.width/2-62,23,62,nil,"RIGHT")
    label("距下一级 "..(s.cap-s.value),x,-s.height-6,s.width/2,muted)
    label("休息奖励 "..s.rest,0,-s.height-6,s.width/2,blue,"RIGHT")
end

function P:Xprep(mode)
    local d=(self.profile or DFUI.tempDB).Xprep
    local xp=d.showXpBar and mode~=5
    if xp then experience(self,d,mode) end
    if self.static and mode~=5 then return end
    if not self.static then
        local portrait=tile(-147,83,39,39,"Interface\\Icons\\Spell_Frost_FrostArmor02")
        if SetPortraitTexture then SetPortraitTexture(portrait,"player") end
        label("玩家",-98,82,92,gold)
        label((mode==5 and "60" or "42").." 级  ·  法师",-98,62,116,muted)
        label(mode==5 and "已满级" or mode==4 and "+500 声望" or not xp and "经验条已隐藏" or mode==3 and "+2400 经验" or "休息充足",18,72,129,mode==4 and green or blue,"RIGHT")

    end
    local gain=mode==4 and d.autoTrack
    local val,max=mode==4 and 4820 or 4320,12000
    local w,h,size,a=d.repBarWidth,d.repBarHeight,d.repBarTextSize,d.repBarAlpha
    local x,y=-w/2,xp and -d.xpBarHeight-76 or 0
    if not self.static then
        label(gain and "暴风城  ·  +500" or mode==4 and "铁炉堡  ·  +500" or "铁炉堡  ·  尊敬",x,y+23,w-62,gold)
        label(pct(val/max),w/2-62,y+23,62,nil,"RIGHT")
    end
    local art=DFUI.XprepArt
    local half,eh,top=art.Layout(w,h)
    local bg=tile(x,y,w,h,"Interface\\TargetingFrame\\UI-StatusBar","BACKGROUND")
    bg:SetVertexColor(.1,.1,.1,d.bgAlpha*a)
    local fill=tile(x,y,w*val/max,h,art.fill,"BORDER")
    fill:SetVertexColor(.14,.67,.43,a)
    tile(x+w*val/max-h*.5,y,h*.5,h,DFUI.Motion.edges.."tip.tga","ARTWORK"):SetAlpha(a)
    for i=1,2 do
        local t=tile(i==1 and -half or 0,y+top,half,eh,art.edge,"OVERLAY")
        art.Border(t,i==2)
        tint(t,d.xprepColor,d.xprepDarkMode)
        t:SetAlpha(a)
    end
    if mode==4 then box(x+w*(val-500)/max,y,w*500/max,h,1,1,1,.44*a) end
    if d.showRepText and ((not d.hoverRep and not d.showRepOnGain)
        or (d.hoverRep and mode==2) or (d.showRepOnGain and mode==4)) then
        text(val.." / "..max,x,(size+4-h)/2+y,w,size+4,size,DFUI.env.GetFontPath(d.barFont)):SetAlpha(a)
    end
    return (mode==5 and "满级 · 仅显示声望" or xp and "经验 "..d.xpBarWidth.." × "..d.xpBarHeight or "经验条已隐藏").."  ·  声望 "..d.repBarWidth.." × "..d.repBarHeight..
        (mode==4 and not gain and "  ·  未切换追踪阵营" or "")
end

function P:Micro(mode)
    local d=(self.profile or DFUI.tempDB).Micro
    local step=(20+d.microSpacing)*d.microScale
    local w,h=20*d.microScale,30*d.microScale
    self.requested=1.65
    local visible={}
    for i=1,DFUI.MicroButtonCount do
        if DFUI.MicroButtonAvailable(i) then table.insert(visible,i) end
    end
    local middle=(table.getn(visible)+1)/2
    for slot,i in ipairs(visible) do
        local x=(slot-middle)*step-w/2
        local locked=i==3 and DFUI.MicroTalentLocked()
        local state=locked and 4 or (mode==2 and i==4 and 3 or 1)
        local path,uv=DFUI.MicroArt(i,state,locked or d.switchColor)
        local t=tile(x,0,w,h,path)
        t:SetTexCoord(unpack(uv))
        tint(t,d.microColor,d.microDarkMode)
        t:SetAlpha(d.microAlpha)
        if i==4 and mode==2 then
            frame(x+w/2-52,25,104,21,nil,"OVERLAY")
            label("任务日志 (L)",x+w/2-52,23,104,gold,"CENTER",12)
        end
    end
    label(d.smallFPS and "60 / 42 ms" or "帧率 60 FPS    延迟 42 ms",-109,-h-6,218,nil,"CENTER",10)
    return (d.switchColor and "彩色" or "灰度").."  ·  缩放 "..pct(d.microScale).."  ·  间距 "..d.microSpacing.."  ·  不透明度 "..pct(d.microAlpha)
end

local channels={{"综合","1","ffdb9a"},{"队伍","P","90dbff"},{"交易","2","ffb987"}}
local messages={
    {"法师","MAGE","暴风城集合，准备出发。","大家都到了吗？","收购一组银叶草。"},
    {"战士","WARRIOR","还缺一个治疗吗？","我来拉第一组。","银行门口交易。"},
    {"德鲁伊","DRUID","我可以来，马上到。","法力恢复好了。","还需要材料吗？"},
    {"牧师","PRIEST","路线发在这里","副本攻略","价格参考"},
    {"术士","WARLOCK","这件装备有人要吗？","分给法师","出售"},
    {"法师","MAGE","可以，稍后见。","准备好了！","已经收到，谢谢！"},
}
local chatButtons={{"menu","Chat"},{"up","ScrollUp"},{"down","ScrollDown"},{"down_full","ScrollEnd"}}
local function hex(c) return string.format("%02x%02x%02x",c[1]*255,c[2]*255,c[3]*255) end
local function chatLink(i)
    P.chatLink=i~=P.chatLink and i or nil
end
function P:Chat(mode)
    local d=(self.profile or DFUI.tempDB).Chat
    local channel=channels[mode]
    local modern=d.dockStyle and d.showButtons and not d.blizzardButtons
    local lineStep=d.dockStyle and 20 or 18
    local start=modern and 32 or 11
    local width=modern and 269 or (d.showButtons and 279 or 304)
    local size=d.largeChat and 14 or 12
    local flags=d.outline and "OUTLINE" or ""
    local brackets=d.timestampBrackets=="无" and "" or d.timestampBrackets
    local rows={}
    local function measure(s) return DFUI.MeasureWidth(P:SampleText(s),DFUI.Typography.face,size,flags) end
    local height=0
    for i,msg in ipairs(messages) do
        local minute=30+i
        local clock=d.timestampFormat=="十二小时" and "08:"..minute..":12 PM" or "20:"..minute..(d.timestampFormat=="时分秒" and ":12" or "")
        local stamp=d.chatTimestamps and "|cff"..hex(d.chatTimestampColor)..string.sub(brackets,1,1)..clock..string.sub(brackets,2,2).."|r " or ""
        local class=d.playerColors and DFUI:GetClassColor(msg[2])
        local who=class and hex({class.r,class.g,class.b}) or channel[3]
        local lvl=d.showLevels and ("|cff999999["..(27+i).."]|r") or ""
        local prefix=stamp.."|cff"..channel[3].."["..channel[d.chatAbbreviate and 2 or 1].."]|r "..lvl.."|cff"..who.."["..msg[1].."]|r"
        local body="|cff"..channel[3]..msg[mode+2].."|r"
        prefix=prefix.."|cff"..channel[3]..":|r"
        local link=i==4 and "example.org" or i==5 and "[紫晶戒指]"
        local row={prefix=prefix,body=body,link=link,top=-40-height,line=prefix.." "..body}
        -- Wrap at the message boundary. Never truncate a colour escape or
        -- leave the sample link on a separate line without its message.
        row.linkWidth=link and measure(link) or 0
        if self.inspector and link then row.linkWidth=row.linkWidth*1.1+4 end
        row.wrap=measure(row.line)+(link and row.linkWidth+7 or 0)>width
        height=height+23+(row.wrap and lineStep or 0)
        rows[i]=row
    end
    local bottom=-height-48
    box(0,0,326,39-bottom,.025,.024,.031,d.dockStyle and d.dockOpacity or 1,"BACKGROUND")
    box(0,0,326,1,.39,.33,.23)
    box(0,bottom-38,326,1,.39,.33,.23)
    for i,c in ipairs(channels) do choice(6+(i-1)*47,-6,44,c[1],mode==i,i,selectMode) end
    box(10,-31,306,1,.32,.26,.17)
    for i,row in ipairs(rows) do
        local line=row.line
        local y=row.top
        local alpha=d.fadeChat and i<=2 and .3 or 1
        if row.wrap then
            text(row.prefix,start,y,width,19,size,nil,"LEFT",flags):SetAlpha(alpha)
            line=row.body
            y=y-lineStep
        end
        -- Reserve a separate hit area for the link even when a localized
        -- message wraps to a second line and still exceeds the available width.
        local available=row.link and math.max(1,width-row.linkWidth-7) or width
        local f=text(line,start,y,available,19,size,nil,"LEFT",flags)
        f:SetAlpha(alpha)
        if row.link then
            -- Inspector text is scaled a second time after measurement.
            -- Anchor links to the reserved column so glyph rounding cannot
            -- make the last few characters overlap the URL or item name.
            local offset=(self.inspector and available or math.min(available,measure(line)))+5
            local link=text(row.link,start+offset,y,math.max(row.linkWidth+2,1),19,size,nil,"LEFT",flags)
            local enabled=i==4 and d.chatURLDetect or i==5 and d.richLinks
            if enabled then
                link:SetTextColor(unpack(i==4 and d.chatURLColor or epic))
                self:Hit(link,i-3,chatLink)
            else link:SetTextColor(unpack(muted)) end
        end
    end
    if modern then
        local dock=D.root.."chat\\dock.tga"
        local sb=D.root.."interface\\buttons\\minimal-sb-"
        for i=0,(d.copyButton and 2 or 1) do
            tile(4,-36-i*27,24,24,dock):SetTexCoord(207/256,234/256,2/128,28/128)
        end
        local sound=tile(7.5,-39.5,17,17,dock,"OVERLAY")
        sound:SetTexCoord(174/256,203/256,2/128,31/128)
        tint(sound,d.chatColor,d.chatDarkMode)
        tint(tile(7,-63,24,24,D.root.."chat\\chat_menu.tga","OVERLAY"),d.chatColor,d.chatDarkMode)
        if d.copyButton then
            tint(tile(6.5,-92.5,19,19,DFUI.ChatDock.copyIcon,"OVERLAY"),d.chatColor,d.chatDarkMode)
        end
        tile(305,-38,17,11,sb.."arrow-up.tga")
        tile(305,bottom+43,17,11,sb.."arrow-down.tga"):SetAlpha(.6)
        box(310,-51,7,-bottom-96,.02,.02,.02,.8)
        tile(309,bottom+83,9,38,sb.."thumb.tga","OVERLAY")
        tile(306,bottom+16,16,16,DFUI.ChatDock.gripArt.."up.tga")
    elseif d.showButtons then
        for i,v in ipairs(chatButtons) do
            local path=d.blizzardButtons and "Interface\\ChatFrame\\UI-ChatIcon-"..v[2].."-Up" or D.root.."chat\\chat_"..v[1]..".tga"
            local t=tile(294,-38-(i-1)*25,22,22,path)
            tint(t,d.chatColor,d.chatDarkMode)
        end
    end
    frame(10,bottom,306,27,edgeColor,"BORDER")
    local reply=self.chatLink==1 and d.chatURLDetect and "网址示例    https://example.org"
        or self.chatLink==2 and d.richLinks and "紫晶戒指    智力 +12    耐力 +8"
        or "|cffffd100"..channel[1].."|r    收到，稍等一下！"
    label(reply,18,bottom-4,290,nil,d.centerInput and "CENTER" or "LEFT",12)
    return channel[1].."  ·  "..(d.chatTimestamps and d.timestampFormat or "无时间戳").."  ·  "..(d.playerColors and "职业色" or "频道色")
end

local warnings={
    [3]={"safeHealth","血量报警","Spell_Shadow_ShadowWordPain"},
    [4]={"safeBreath","呼吸报警","Spell_Shadow_DemonBreath"},
    [5]={"safeElite","精英目标","Ability_Hunter_SniperShot"},
    [6]={"safeZone","危险区域","INV_Misc_Map_01"},
}
local levels={[3]=22,[4]=35}
local function warningScene(mode,active,d)
    local data=warnings[mode]
    local enabled=active and d[data[1]]
    local value=levels[mode]
    local hp=mode==3
    local critical=hp and value<=25 or mode==4 and value<33
    local normal=hp and value>40 or mode==4 and value>=50
    local danger=enabled and not normal
    local color=not enabled and muted or normal and green or critical and DFUI.Typography.red or gold
    local title=hp and (critical and "生命垂危" or "生命值过低") or mode==4 and not critical and "呼吸不足" or data[2]
    local hint=hp and "请及时治疗" or mode==4 and "请尽快上浮" or mode==5 and "黑石督军  ·  60 级精英" or "燃烧平原  ·  建议等级 50–58"
    local bg=tile(0,0,294,174,D.root.."character\\doll-scene-human.tga","BACKGROUND")
    bg:SetTexCoord(0,.89,.1,.58)
    bg:SetVertexColor(.46,.46,.46)
    if danger then
        for i=0,10 do
            local a=(11-i)*(critical and .065 or .032)
            for _,x in ipairs({2*i,292-2*i}) do box(x,0,2,174,1,.12,.03,a) end
            for _,y in ipairs({-2*i,2*i-172}) do box(0,y,294,2,1,.12,.03,a) end
        end
    end
    tile(129,-30,36,36,"Interface\\Icons\\"..data[3])
    label(not enabled and data[2].."已关闭" or normal and "状态正常" or title,0,-73,294,color,"CENTER",20)
    label((value and value.."%    " or "")..(danger and hint or "未触发警报"),0,-105,294,nil,"CENTER")
    if value then
        if not P.alertSlider then
            local slider=DFUI.tools.CreateIndiSlider(P.canvas,nil,"模拟生命值",1,100,1)
            P.alertSlider=slider
            slider:SetScript("OnValueChanged",function()
                if P.syncAlert or P.kind~="Assist" or not levels[P.mode] then return end
                levels[P.mode]=math.floor(slider:GetValue()+.5)
                P:Repaint()
            end)
        end
        local slider=P.alertSlider
        local anchor=box(28,-211,203,24,0,0,0,0)
        slider:ClearAllPoints()
        slider:SetAllPoints(anchor)
        slider.label:SetText(hp and DFUI.L("模拟生命值") or DFUI.L("模拟剩余呼吸"))
        P.syncAlert=true
        slider:SetValue(value)
        P.syncAlert=nil
        slider.valueText:SetText(value.."%")
        slider:Show()
        label(hp and "不高于 25% 危急    不高于 40% 警告" or "低于 33% 危急    低于 50% 警告",0,-241,294,muted,"CENTER",12)
    end
    return (active and data[2] or "辅助总开关已关闭").." · 仅模拟画面"
end
function P:Assist(mode)
    local d=DFUI.tempDB.Assist
    local active=d.masterOn~=false and d.enabled~=false
    if mode>=3 then return warningScene(mode,active,d) end
    local peace=mode==2
    local center=147
    if active and d.uiCombatAlert then
        local art=DFUI.Assist.CombatAlertArt
        local msg,r,g,b=art.Label(peace)
        tile(center-art.width/2,15,art.width,art.height,art.texture,"BACKGROUND"):SetVertexColor(1,1,0,.6)
        label(msg,0,-5,294,{r,g,b},"CENTER",20)
    end
    if active and d.uiTargetArrow then
        local size,x,y=DFUI.Assist.TargetArrowLayout()
        P.draw.targetArrow(center+x-size/2,-106+y+size,size)
    end
    label("敌对生物",0,-106,294,gold,"CENTER",14)
    frame(37,-131,220,17)
    local hp=peace and 100 or 76
    box(37,-131,220*hp/100,17,.77,.16,.09)
    label(hp.."%",37,-131,220,nil,"CENTER",12,true)
    label("58 级    人型生物    精英",0,-155,294,muted,"CENTER",12)
    if active and d.uiMobInfo then label("护甲 2850    攻速 2.0 秒",0,-176,294,nil,"CENTER",12) end
    if active and d.uiAttackBar and not peace then
        label("攻击计时",0,-206,294,gold,"CENTER",12)
        local art,cast=DFUI.Assist.AttackBarArt,DFUI.tempDB.Cast
        local w,h=art.width,art.height
        local x,y=center-w/2,-225
        local filled=w*1.6/2.6
        tint(tile(x,y,w,h,art.background,"BACKGROUND"),cast.castColor,cast.castDarkMode)
        local fill=tile(x,y,filled,h,art.fill,"BORDER")
        fill:SetVertexColor(1,.82,0)
        fill:SetTexCoord(0,filled/w,0,1)
        tint(tile(x,y,w,h,art.border),cast.castColor,cast.castDarkMode)
        tile(x+filled-h*.5,y-h*.125,h*.5,h*.75,DFUI.Motion.edges.."tip.tga","ARTWORK")
        local sw=DFUI.Motion.pipWidth
        DFUI.Motion.bindPip(tile(x+filled-sw/2,y+h*.125,sw,h*1.25,nil,"OVERLAY"))
        text("1.6 / 2.6 秒",x,y,w,h,DFUI.Typography.number,DFUI.env.GetFontPath(cast.castFont))
    end
    label("自身生命值    "..(peace and "100%" or "92%"),0,-266,294,muted,"CENTER")
    return not active and "辅助总开关已关闭" or "战斗提示 · 模拟目标"
end

end
DFUI.gui.Samples.AttachPages=attachPages
attachPages(DFUI.gui.Samples)
