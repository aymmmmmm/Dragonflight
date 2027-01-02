-- Adventure Guide. Coordinates are relative to the 391 x 425 right page.
setfenv(1,DFUI:GetEnv())
local A=DFUI.Adventure
local count=table.getn
local ink={.22,.095,.025}
local brown={.37,.19,.065}
local gold={1,.86,.47}
local cream={1,.94,.75}
local quality={[0]={.78,.77,.74},{1,.96,.87},{.25,1,.22},{.27,.67,1},{.84,.54,1},{1,.62,.29}}
local points={[2]={36,61},[3]={34,38},[4]={50,86},[5]={12.5,81},[7]={39,49},
    [8]={58,54},[9]={66,48},[10]={61,35},[11]={60,20},[12]={32,59},[13]={55,85}}
local function floorOf(i)
    if i>=11 and i<=13 then return "entry" end
    if i>=5 and i<=10 and i~=6 then return "ship" end
    return "inside"
end

-- Allocate controls only once per concurrently visible slot. All handlers use b.action
-- from the current render, so changing a filter or following a breadcrumb never leaves stale links.
local function create(f)
    local L,place=A.L,A.place
    local p,d,st=f.right,f.d,f.st
    local floorName={entry=L("入口通道","Entrance"),inside=L("矿井","Mines"),ship=L("铁甲湾","Ironclad Cove")}
    local filters={all=L("全部掉落","All drops"),gear=L("装备与材料","Gear & mats"),task=L("任务相关","Quest items"),wish=L("已收藏","Favorites")}
    local shredder=L("斯尼德的伐木机","Sneed's Shredder")
    local target=L("任务目标","Quest objective")
    local tags={[5191]=L("单手剑","One-handed sword"),[5193]=L("背部","Back"),[5202]=L("胸部 · 布甲","Chest - Cloth"),
        [10399]=L("胸部 · 皮甲","Chest - Leather"),[81005]=L("肩部 · 锁甲","Shoulder - Mail"),[51217]=L("幻化兑换","Transmog token"),
        [29980]=L("手指","Finger"),[108]=L("衬衣","Shirt"),[3637]=target,[2874]=L("开启任务","Begins a quest"),[6706]=L("任务物品","Quest item"),
        [6087]=L("腿部","Legs"),[2041]=L("胸部","Chest"),[2042]=L("法杖","Staff"),[7365]=shredder,[1937]=shredder,
        [81315]=L("原型机图纸","Prototype plans"),[60526]=target,[41429]=target,[1875]=target,
        [5197]=L("单手锤","One-handed mace"),[5198]=L("魔杖","Wand"),[9338]=L("颈部","Neck"),
        [80708]=L("胸部 · 布甲","Chest - Cloth"),[5192]=L("单手剑","One-handed sword"),
        [5194]=L("双手斧","Two-handed axe"),[5196]=L("单手斧","One-handed axe"),
        [872]=L("双手斧","Two-handed axe"),[5187]=L("双手锤","Two-handed mace"),
        [7230]=L("双手锤","Two-handed mace"),[5200]=L("长柄武器","Polearm"),[5201]=L("法杖","Staff"),
        [5199]=L("腿部 · 皮甲","Legs - Leather"),[1156]=L("手指","Finger"),[55375]=L("饰品","Trinket"),
        [55376]=L("匕首","Dagger"),[55379]=L("枪械","Gun"),[910010]=L("鱼竿","Fishing pole"),
        [910021]=L("盾牌","Shield"),[5443]=L("盾牌","Shield"),[5444]=L("背部","Back"),
        [55377]=L("背部","Back"),[9496]=L("背部","Back"),[55378]=L("手部 · 布甲","Hands - Cloth"),
        [55380]=L("腿部 · 皮甲","Legs - Leather"),[81007]=L("头部 · 皮甲","Head - Leather"),
        [80706]=L("手部 · 锁甲","Hands - Mail"),[80707]=L("脚部 · 皮甲","Feet - Leather"),
        [5195]=L("手部 · 布甲","Hands - Cloth"),[1943]=L("腿部 · 锁甲","Legs - Mail"),
        [80802]=L("脚部 · 锁甲","Feet - Mail"),[80803]=L("胸部 · 锁甲","Chest - Mail"),
        [10403]=L("腰部 · 皮甲","Waist - Leather"),[10400]=L("腿部 · 皮甲","Legs - Leather"),
        [10401]=L("手部 · 皮甲","Hands - Leather"),[10402]=L("脚部 · 皮甲","Feet - Leather"),
        [5967]=L("腰部","Waist"),[3019]=L("胸部","Chest"),[4660]=L("脚部","Feet"),
        [3902]=L("法杖","Staff"),[1210]=L("宝石","Gem")}
    local function goal(id) return L(d.objectives[id],d.goals[id]) end
    local function gate()
        if not d.meta then return "route:gate" end
        if d.gates[2] then return "choices:gates" end
        return "route:"..d.gates[1]
    end
    local buttons,used,hovered={},0
    local function reset(parent)
        if not parent.elements then parent.elements={} end
        for _,o in ipairs(parent.elements) do o:Hide() end
        parent.used=0
    end
    local function element(parent,kind)
        parent.used=parent.used+1
        local o=parent.elements[parent.used]
        if not o or o.guideKind~=kind then
            -- A button may alternate between different page layouts. Keep separate slots by type.
            parent.slots=parent.slots or {}
            local id=kind..parent.used
            o=parent.slots[id]
            if not o then
                if kind=="text" then o=parent:CreateFontString(nil,"OVERLAY")
                -- Keep additive textures in their own slots when a button changes roles.
                else o=parent:CreateTexture(nil,(kind=="hover" or kind=="portrait") and "ARTWORK" or kind) end
                parent.slots[id]=o
                o.guideKind=kind
            end
            parent.elements[parent.used]=o
        end
        -- A selected map marker and the next page can reuse the same texture.
        if kind~="text" then o:SetAlpha(1) end
        o:Show()
        return o
    end
    local function pic(parent,key,x,y,w,h,layer)
        local o=element(parent,layer or "ARTWORK")
        place(o,parent,x,y,w,h)
        o:SetVertexColor(1,1,1)
        A.paint(o,key)
        return o
    end
    local function hover(b,key,x,y,w,h,alpha)
        local t=pic(b,key,x,y,w,h,"hover")
        A.Hover(b,t,alpha)
        return t
    end
    local function rowHover(b,x,y,w,h,alpha)
        local t=hover(b,"qs",x,y,w,h,alpha)
        t:SetVertexColor(1,.86,.49)
    end
    local function block(parent,x,y,w,h,c,alpha,layer)
        local o=element(parent,layer or "BACKGROUND")
        place(o,parent,x,y,w,h)
        o:SetVertexColor(1,1,1)
        o:SetTexCoord(0,1,0,1)
        o:SetTexture(c[1],c[2],c[3],alpha or 1)
    end
    local function text(parent,s,x,y,w,h,size,color,align,fit)
        local o=element(parent,"text")
        place(o,parent,x,y,w,h)
        local T=DFUI.Typography
        size=size or 13
        if fit or (h<=25 and w>40 and type(s)=="string") then
            size=T.Fit(s,w-2,T.face,size,"",10)
        end
        T.Apply(o,"inkBody",nil,nil,size)
        o:SetJustifyH(align or "CENTER")
        o:SetJustifyV("MIDDLE")
        o:SetTextColor(unpack(color or ink))
        o:SetText(s)
        return o
    end
    local function button(x,y,w,h,op,hint,item)
        used=used+1
        local b=buttons[used]
        if not b then
            b=A.button(p,x,y,w,h,op,hint)
            buttons[used]=b
        end
        if b.hovering then hovered=b end
        A.ClearHover(b)
        reset(b)
        place(b,p,x,y,w,h)
        b.action,b.hint,b.item=op,hint,item
        b:Show()
        return b
    end
    -- Join the glow on its uniform border, before the transparent half of each cap.
    local glowLeft=A.Crop("PaperHeader-Highlight-Left",0,0,16,29)
    local glowRight=A.Crop("PaperHeader-Highlight-Right",48,0,16,29)
    local function ribbon(x,y,w,s,op,on,key)
        local b=button(x,y,w,29,op)
        local edge=math.min(w/2,64)
        -- Each 64px end cap fades into the middle over its inner 32px.
        local mid=edge/2
        pic(b,on and "_PaperHeader-SelectDown-Mid" or "_PaperHeader-UnSelectUp-Mid",mid,0,w-edge,29,"BACKGROUND")
        pic(b,on and "PaperHeader-SelectDown-Left" or "PaperHeader-UnSelectUp-Left",0,0,edge,29,"BORDER")
        pic(b,on and "PaperHeader-SelectDown-Right" or "PaperHeader-UnSelectUp-Right",w-edge,0,edge,29,"BORDER")
        local cap=edge/4
        hover(b,glowLeft,0,0,cap,29,.32)
        hover(b,"_PaperHeader-Highlight-Mid",cap,0,w-2*cap,29,.32)
        hover(b,glowRight,w-cap,0,cap,29,.32)
        local l=key and 33 or 4
        local titleSize=13
        if key and w<180 and GetLocale()~="zhCN" and GetLocale()~="zhTW" then
            -- The full task name remains available in the hover tip and on the task page.
            local full=s
            s=string.gsub(s,"^The ","")
            if full~=s then b.hint=full end
            titleSize=11
        end
        local title=text(b,s,l,1,w-l-4,26,titleSize,on and cream or gold,nil,true)
        DFUI.Typography.Shadow(title)
        if key then
            local span=math.min(title:GetStringWidth() or 0,w-l-4)
            local x=math.max(4,(w-span-29)/2)
            pic(b,key,x,4,21,21,"OVERLAY")
        end
    end
    local function pair(s1,op1,s2,op2,y)
        ribbon(31,y or 377,158,s1,op1)
        ribbon(194,y or 377,158,s2,op2)
    end
    local function badge(x,y,size,i,op,sel,hint)
        local b=button(x-size/2,y-size/2,size,size,op,hint)
        if sel then pic(b,A.Crop("pin",1,1,64,64),-10,-10,size+20,size+20,"BACKGROUND") end
        local mark=A.Crop("pin",sel and 101 or 67,69,32,32)
        pic(b,mark,-3,-3,size+6,size+6,"BORDER")
        hover(b,mark,-3,-3,size+6,size+6,.3)
        local number=text(b,i,0,-1,size,size,size==21 and 11 or 13,sel and DFUI.Typography.white or gold)
        DFUI.Typography.Shadow(number)
    end
    local function caption(s,menu,short)
        local info=A.art.RightPageHeader
        -- The top of the overview portrait extends into the header's fade.
        pic(p,"RightPageHeader",4,11,info[6],info[7],"BORDER")
        DFUI.Typography.Shadow(text(p,s,34,16,(menu or short) and 212 or 323,23,16,cream,"LEFT"))
        if not menu then return end
        local w=menu=="loot" and 104 or 94
        local title=menu=="loot" and filters[st.filter] or (st.fac=="A" and L("联盟","Alliance") or L("部落","Horde"))
        local b=button(menu=="loot" and 252 or 263,13,w,25,"menu:"..menu)
        pic(b,A.Crop("FilterButtonUp",0,0,6,26),0,0,6,25,"BACKGROUND")
        pic(b,"_FilterButtonUp-Mid",6,0,w-12,25,"BACKGROUND")
        pic(b,A.Crop("FilterButtonUp",20,0,6,26),w-6,0,6,25,"BACKGROUND")
        hover(b,A.Crop("FilterButtonHighlight",0,0,9,26),0,0,9,25,.4)
        hover(b,"_FilterButtonHighlight-Mid",9,0,w-18,25,.4)
        hover(b,A.Crop("FilterButtonHighlight",17,0,9,26),w-9,0,9,25,.4)
        DFUI.Typography.Shadow(text(b,title,8,0,w-27,25,12,DFUI.Typography.pale,"LEFT"))
        local arrow=element(b,"OVERLAY")
        DFUI.MapStyle.Set(arrow,"down")
        arrow:SetVertexColor(1,1,1)
        place(arrow,b,w-16,11,8,5)
    end
    local rail=A.Scrollbar(p,function(offset) f.go("scroll:"..offset) end)
    p.rail=rail
    local function scroll(n,limit,x,y,height)
        local max=math.max(0,n-limit)
        st.right=math.min(math.max(math.floor(st.right or 0),0),max)
        p.maxOffset=max
        rail:SetRows(x,y,height,st.right,max,limit)
        return st.right+1,math.min(st.right+limit,n)
    end
    local function rateHint(rate,group)
        local line=L("条目 ","Entry ")..rate.."%"
        if group and group>0 and group<100 then
            line=line..L("  ·  组概率 ","  ·  Group ")..group.."%"
        end
        return line
    end
    local function itemRow(id,rate,y,note,group)
        local a=d.item[id]
        local c=quality[a[4]] or cream
        local hint=f.name(a)
        local source=rate and A.Source(f,id)
        local multiple=source and source.alternates
        if rate and rate>0 then
            group=group or (source and source[2]==rate and source[3])
            if multiple or (group and group>0 and group<100) then
                hint=rateHint(rate,group)
                for _,r in ipairs(multiple or {}) do hint=hint.."\n"..rateHint(r[2],r[3]) end
            end
        end
        local b=button(31,y,321,45,"item:"..id,hint,id)
        -- EncounterItemTemplate draws the slot surround above the 42px icon.
        local icon=element(b,"BACKGROUND")
        place(icon,b,2,2,42,42)
        icon:SetVertexColor(1,1,1)
        local info=A.art["i"..id]
        -- The later atlas substitutes a vial and an envelope for these two icons.
        -- Prefer the original client artwork. Only crop a successful binding.
        if (not info or id==3637 or id==9338) and DFUI.TrySetTexture(icon,"Interface\\Icons\\"..a[3]) then
            icon:SetTexCoord(1/16,15/16,1/16,15/16)
        elseif info and DFUI.TrySetTexture(icon,info[1]) then
            local dx,dy=(info[3]-info[2])/16,(info[5]-info[4])/16
            icon:SetTexCoord(info[2]+dx,info[3]-dx,info[4]+dy,info[5]-dy)
        elseif DFUI.TrySetTexture(icon,"Interface\\Icons\\"..a[3]) or
               DFUI.TrySetTexture(icon,"Interface\\Icons\\INV_Misc_QuestionMark") then
            icon:SetTexCoord(1/16,15/16,1/16,15/16)
        else
            icon:SetTexture(nil)
        end
        pic(b,"LootFrame",0,0,321,45,"BORDER")
        local edge=pic(b,"quality",2,2,42,42)
        edge:SetVertexColor(unpack(c))
        rowHover(b,46,2,275,41,.3)
        local task=rate and rate<0
        local starX=task and 267 or 297
        local titleEnd=f.stars[id] and starX-2 or task and 288 or 299
        local title=text(b,f.name(a),51,3,titleEnd-51,19,14,c,"LEFT")
        DFUI.Typography.Shadow(title)
        local desc=note or tags[id] or (a[5]>0 and L("物品等级 ","Item level ")..a[5] or "ID "..id)
        if not note and rate and rate>0 and a[6]>0 and not d.itemQuest[id] then
            desc=desc..L("  ·  需要等级 ","  ·  Lv. ")..a[6]
        end
        text(b,desc,51,22,multiple and 144 or rate and 194 or 260,19,12,ink,"LEFT")
        if task then
            pic(b,"quest",290,11,22,22,"OVERLAY")
        elseif multiple then
            text(b,A.RateText(source),197,22,115,19,12,ink,"RIGHT")
        elseif rate then
            text(b,rate==0 and "—" or rate.."%",247,22,65,19,14,ink,"RIGHT")
        end
        if f.stars[id] then text(b,"*",starX,1,21,20,17,gold) end
    end
    local function related(rows)
        local ids={}
        for _,id in ipairs(d.boss[st.b][7]) do if f.allow(id) then table.insert(ids,id) end end
        if count(ids)>2 then
            ribbon(31,377,321,L("关联任务","Related quests").."  ·  "..count(ids),"choices:quests",nil,"quest")
        elseif count(ids)==0 then
            ribbon(31,377,321,L("查看副本任务","Browse quests"),"view:quests",nil,"quest")
        else
            if rows and rows>0 and rows<=5 and count(ids)==1 then
                local id=ids[1]
                local q=d.quests[id]
                local rule=element(p,"ARTWORK")
                DFUI.MapStyle.Set(rule,"divider")
                place(rule,p,31,284,321,24)
                text(p,L("关联任务","Related quest").."  ·  "..L("等级 ","Level ")..q[3],34,310,216,20,13,ink,"LEFT")
                p.relatedID=id
                p.relatedStatus=text(p,f.status(id),252,310,97,20,12,brown,"RIGHT")
                text(p,goal(id),34,330,315,39,12,ink,"LEFT")
            end
            local w=326/count(ids)
            for i,id in ipairs(ids) do
                ribbon(31+(i-1)*w,377,w-5,f.name(d.quests[id]),"q:"..id,nil,"quest")
            end
        end
    end
    local function loot()
        caption(f.enemy(st.b),"loot")
        local rows={}
        for _,r in ipairs(d.boss[st.b][6]) do
            local task=r[2]<0 or d.itemQuest[r[1]] or r[1]==6706
            if st.filter=="all" or (st.filter=="wish" and f.stars[r[1]]) or
                (st.filter=="task" and task) or (st.filter=="gear" and not task) then table.insert(rows,r) end
        end
        local first,last=scroll(count(rows),7,361,51,315)
        for i=first,last do itemRow(rows[i][1],rows[i][2],51+(i-first)*45,nil,rows[i][3]) end
        if count(d.boss[st.b][6])==0 then
            text(p,L("暂无已核实的掉落记录。","No verified drops recorded."),31,130,321,40)
        elseif last==0 then
            text(p,L("当前首领没有符合筛选的物品。","No matching drops."),31,130,321,40)
            ribbon(112,175,158,L("显示全部掉落","Show all drops"),"filter:all")
        end
        related(count(rows))
    end
    local function home()
        if d.meta then
            local m=d.meta
            caption(f.name(m))
            local banner=element(p,"BACKGROUND")
            place(banner,p,32,60,326,180)
            banner:SetVertexColor(1,1,1)
            A.Cover(banner,m)
            text(p,L(m[11],m[12]).."   ·   "..m[5].."   ·   "..m[6]..L(" 人"," players"),25,248,340,29,15)
            text(p,count(d.boss)..L(" 个来源"," sources").."   ·   "..m[14]..L(" 个任务"," quests"),25,282,340,25)
            pair(L("副本地图","Map"),"view:map",L("定位入口","Entrance"),gate(),338)
            pair(L("查看掉落","Loot"),"view:loot",L("副本任务","Quests"),"view:quests")
            return
        end
        pic(p,A.Crop("lore",0,0,390,336),0,8,390,336,"BACKGROUND")
        local info=A.art.DungeonNameBg
        pic(p,"DungeonNameBg",68,42,info[6],info[7])
        text(p,L("死亡矿井","The Deadmines"),30,56,330,35,24,cream)
        local b=button(34,267,130,32,"view:map",L("查看副本地图","Dungeon map"))
        info=A.art.ShowMapBG
        pic(b,"ShowMapBG",-8,-7,info[6],info[7],"BACKGROUND")
        local mapIcon=A.Crop("map",8,0,48,32)
        pic(b,mapIcon,0,0,48,32,"BORDER")
        hover(b,mapIcon,0,0,48,32,.3)
        DFUI.Typography.Shadow(text(b,L("查看地图","View map"),46,0,84,32,13,gold,"LEFT"))
        b=button(232,268,110,25,"route:gate",f.name(d.nodes.gate))
        pic(b,"btn",0,0,110,23,"BACKGROUND")
        hover(b,"over",0,0,110,23,.35)
        DFUI.Typography.Shadow(text(b,L("定位入口","Entrance"),0,0,110,23,13,gold))
        text(p,L("西部荒野  ·  5 人地下城  ·  17–24 级","Westfall  ·  5 players  ·  Levels 17-24"),39,321,316,25,14,ink,"LEFT")
        text(p,L("穿过月溪镇的废弃矿道，沿着铁轨进入地精铸造厂。范克里夫的战舰藏在矿井深处的铁甲湾。",
            "Follow the tracks through Moonbrook's abandoned mine to the goblin foundry. VanCleef's ship lies in the Ironclad Cove."),
            39,348,316,64,13,ink,"LEFT")
    end
    local function overview()
        local i=st.b
        local boss=d.boss[i]
        caption(f.enemy(i))
        local x=30
        for _,tile in ipairs(A.bossStrip) do
            pic(p,tile,x,60,tile[6],55,"BACKGROUND")
            x=x+tile[6]
        end
        if d.meta then A.LibraryPortrait(element(p,"portrait"),p,boss,30,60)
        else A.DrawBossPortrait(element(p,"portrait"),p,i,30,60) end
        local area=i==14 and L("副本内外","Mine area") or floorName[floorOf(i)]
        if d.meta then area=boss[8]~="" and L("地图 ","Map ")..boss[8] or L("副本","Instance") end
        text(p,area.."  ·  "..count(boss[6])..L(" 项掉落"," drops"),141,72,200,30,13,gold)
        local info
        for _,id in ipairs(boss[7]) do if f.allow(id) then info=goal(id) break end end
        if not d.meta and i==10 then info=L("沿铁甲湾的跳板登船，上到最顶层甲板。范克里夫的头颅用于交付任务 166，未寄出的信可以开启另一个任务。",
            "Climb to the top deck in Ironclad Cove. VanCleef's head is needed for quest 166. An Unsent Letter begins a separate quest.") end
        text(p,info or L("在副本地图上查看首领所在位置，或浏览下方的主要掉落。","Choose Map to find this boss, or inspect the featured drops below."),
            36,126,310,74,13,ink,"LEFT")
        pair(L("查看地图","View map"),"view:map",L("全部掉落","All drops"),"view:loot",208)
        for j=1,math.min(2,count(boss[6])) do itemRow(boss[6][j][1],boss[6][j][2],246+(j-1)*45) end
        related()
    end
    local function quests()
        local ids={}
        local related={}
        for _,id in ipairs(d.boss[st.b][7]) do related[id]=true end
        for pass=1,2 do
            for _,id in ipairs(d[st.fac]) do
                if (related[id] or false)==(pass==1) then table.insert(ids,id) end
            end
        end
        caption(L("副本任务","Quests").."  ·  "..count(ids),"fac")
        if count(ids)==0 then
            text(p,L("当前阵营暂无收录任务。","No quests listed for this faction."),30,150,332,42)
            ribbon(100,218,190,L("切换阵营","Switch faction"),st.fac=="A" and "fac:H" or "fac:A")
            return
        end
        local first,last=scroll(count(ids),9,358,50,354)
        for i=first,last do
            local id=ids[i]
            local q=d.quests[id]
            local b=button(31,50+(i-first)*38,321,37,"q:"..id,f.name(q).."  #"..id.."\n"..goal(id).."\n"..L("最低等级 ","Minimum level ")..q[4])
            block(b,0,36,321,1,brown,.32)
            rowHover(b,0,0,321,36,.38)
            pic(b,"quest",0,7,23,23,"OVERLAY")
            text(b,"["..q[3].."] "..f.name(q),24,0,204,37,13,ink,"LEFT")
            text(b,f.status(id).." >",230,0,90,37,11,brown,"RIGHT")
        end
    end
    local function contact(key,giver,y,options)
        local n=d.nodes[key]
        local location=n[3]>0
        local desc=location and L(n[4],n[5]).."   "..n[6]..", "..n[7] or L("在背包使用物品开启","Use the item in your bags")
        local op=location and "route:"..key or key=="I2874" and "source:2874" or "book"
        if d.meta then
            if not location then
                desc=string.sub(key,1,1)=="I" and L("物品起始","Starts from an item") or L("区域坐标未确认","Unverified location")
                op="contact:"..key
            end
            if options and options[2] then op=giver and "choices:start" or "choices:finish" end
        end
        local b=button(31,y,321,37,op,f.name(n).."\n"..desc)
        block(b,0,36,321,1,brown,.32)
        rowHover(b,0,0,321,36,.38)
        pic(b,giver and "quest" or "complete",0,7,23,23,"OVERLAY")
        text(b,giver and L("接取","From") or L("交付","To"),24,0,43,37,12)
        text(b,f.name(n),73,0,191,18,13,ink,"LEFT")
        text(b,desc,73,18,191,18,11,brown,"LEFT")
        text(b,options and options[2] and L("更多 >","More >") or location and L("定位 >","Map >") or key=="I2874" and L("掉落 >","Loot >") or L("说明 >","Info >"),267,0,53,37,12,brown,"RIGHT")
    end
    local function chain()
        local id=st.step
        local q=d.quests[id]
        local path,n,index={},st.quest,1
        if d.paths then path=d.paths[st.quest]
        else while n>0 do table.insert(path,1,n) n=d.quests[n][6] end end
        caption(f.name(q),"fac")
        local len=count(path)
        local branched=false
        for i,j in ipairs(path) do
            if j==id then index=i end
            if d.paths and d.quests[j][11][2] then branched=true end
        end
        if len>10 or branched then
            local label=branched and L("前置分支","Prerequisites") or L("全部步骤","Steps")
            ribbon(67,69,254,label.."  ·  "..index.." / "..len,"choices:steps")
        else
            for i,j in ipairs(path) do
                badge(193+(i-(len+1)/2)*33,84,26,i,"step:"..j,j==id,f.name(d.quests[j]).."  #"..j.."\n"..goal(j).."\n"..f.status(j))
            end
        end
        text(p,"#"..id.."  ·  "..index.."/"..len.."  ·  "..L("最低等级 ","Min. ")..q[4].."  ·  "..f.status(id),25,47,336,21,12,brown)
        if d.meta then
            local description=button(36,102,311,40,"choices:steps",f.name(q).."  #"..id.."\n"..goal(id))
            rowHover(description,0,0,311,40,.28)
            text(description,goal(id),0,0,311,40,12)
        else text(p,goal(id),36,102,311,40,12) end
        contact(q[7],true,142,q[12])
        contact(q[8],false,180,q[13])
        local last=id==st.quest
        if count(q[10])>0 then
            text(p,q[9]==1 and L("奖励任选一件","Choose one reward") or L("物品奖励","Rewards"),31,219,321,18,12)
            local first,last=scroll(count(q[10]),3,359,239,135)
            for i=first,last do itemRow(q[10][i],nil,239+(i-first)*45,L("任务奖励","Quest reward")) end
        else
            text(p,last and L("本步未收录物品奖励。","No item reward listed.") or L("完成本步后，查看下一步接取地点。","Check where to pick up the next quest."),
                34,252,315,47,13,brown)
            if not last then
                if branched then ribbon(112,306,158,L("查看分支","Branches"),"choices:steps")
                else ribbon(112,306,158,L("下一步","Next step"),"step:"..path[index+1]) end
            end
        end
        local label,action=L("最终奖励","Final reward"),"step:"..st.quest
        if last then
            local sources=f.questSources[id]
            label,action=id==39998 and L("定位墓碑","Find tombstone") or L("查看来源","View source"),"origin"
            if d.meta and not sources then label,action=L("定位入口","Entrance"),gate()
            elseif d.meta and sources[2] then
                label,action=L("关联来源","Sources").."  ·  "..count(sources),"choices:origins"
            end
        end
        pair(L("任务清单","Quests"),"view:quests",label,action,380)
    end
    local function jump(y,s,op)
        local b=button(33,y,316,40,op,s)
        block(b,0,39,316,1,brown,.32)
        rowHover(b,0,0,316,39,.38)
        text(b,s,3,0,290,39,13,ink,"LEFT",true)
        text(b,">",294,0,20,39,14,brown)
    end
    local function item()
        local id=st.item
        local a,src=d.item[id],A.Source(f,id)
        local q=A.ItemQuest(f,id)
        local reward=f.rewards[id] and q
        if d.meta then
            caption(L("物品来源","Item source"))
            itemRow(id,src and src[2],60,a[5]>0 and L("物品等级 ","Item level ")..a[5] or "ID "..id)
            text(p,"ID "..id..(a[6]>0 and L("  ·  需要等级 ","  ·  Required level ")..a[6] or ""),37,108,309,25,12,brown)
            local total=count(f.sources[id] or {})+count(f.rewardList[id] or {})
            local y=138
            if src then
                jump(y,L("掉落  ","Drop  ")..f.enemy(src[1]),"source:"..id)
                jump(y+41,L("地图  ","Map  ")..f.name(d.meta),"sourceMap:"..id)
                y=y+82
            end
            if q then
                if f.tasks[id] and f.tasks[id][2] then
                    jump(y,L("相关任务","Related quests").."  ·  "..count(f.tasks[id]),"choices:tasks")
                else
                    jump(y,(reward and L("任务奖励  ","Reward  ") or L("相关任务  ","Quest  "))..f.name(d.quests[q]),"findStep:"..q)
                end
                y=y+41
            end
            if total>1 then jump(y,L("全部来源","All sources").."  ·  "..total,"choices:sources") end
            if reward and not src then
                contact(d.quests[reward][8],false,233,d.quests[reward][13])
                if count(d.quests[reward][10])>1 then
                    ribbon(76,300,238,L("查看同任务奖励","All quest rewards"),"findStep:"..reward)
                end
            end
            pair(L("返回上页","Back"),"back",f.stars[id] and L("取消收藏","Remove favorite") or L("加入收藏","Add favorite"),"star:"..id)
            return
        end
        caption(L("物品来源","Item source"))
        itemRow(id,src and src[2],60,a[5]>0 and L("物品等级 ","Item level ")..a[5] or L("物品 ID ","Item ID ")..id)
        text(p,"ID "..id..(a[6]>0 and L("  ·  需要等级 ","  ·  Required level ")..a[6] or "")..(tags[id] and "  ·  "..tags[id] or ""),37,116,309,27,12,brown)
        if src then
            jump(150,L("掉落  ","Drop  ")..((id==1937 or id==7365) and shredder or f.enemy(src[1])),"source:"..id)
            jump(191,L("地图  ","Map  ")..(src[1]==14 and f.enemy(14) or floorName[floorOf(src[1])]),"sourceMap:"..id)
        end
        if q then
            local s=reward and L("任务奖励  ","Reward  ") or id==2874 and L("开启任务  ","Starts  ") or L("相关任务  ","Quest  ")
            jump(src and 232 or 150,s..f.name(d.quests[q])..(f.allow(q) and "" or L("（切换阵营）"," (switch faction)")),"q:"..q)
        end
        if reward then
            local r=d.quests[q]
            contact(r[8],false,194)
            if count(r[10])>1 then
                text(p,L("同一任务的其他可选奖励","Other reward choices"),31,241,321,22,12,brown)
                local y=268
                for _,k in ipairs(r[10]) do if k~=id then itemRow(k,nil,y,L("可选奖励","Choice")) y=y+45 end end
            else text(p,goal(q),38,251,310,78) end
        elseif src then
            for _,r in ipairs(d.boss[src[1]][6]) do
                if r[1]~=id and r[1]~=2874 and r[1]~=3637 then
                    text(p,L("同一来源的其他掉落","Other drops"),31,285,321,22,12,brown)
                    itemRow(r[1],r[2],312)
                    break
                end
            end
        end
        pair(L("返回上页","Back"),"back",f.stars[id] and L("取消收藏","Remove favorite") or L("加入收藏","Add favorite"),"star:"..id)
    end
    local function all()
        local stars=st.view=="stars"
        local ids={}
        local entries=stars and f.stars or f.srcI
        for id,value in pairs(entries) do if value and d.item[id] then table.insert(ids,id) end end
        table.sort(ids)
        caption((stars and L("收藏","Favorites") or L("副本战利品","Dungeon loot")).."  ·  "..count(ids))
        if count(ids)==0 then
            text(p,L("还没有收藏\n\nAlt+点击物品，或在详情页选择「加入收藏」。","No favorites yet.\n\nAlt-click an item or add it from its details."),40,125,304,100)
            ribbon(112,249,158,L("浏览战利品","Browse loot"),"view:all")
            return
        end
        local first,last=scroll(count(ids),7,360,51,355)
        for i=first,last do
            local id=ids[i]
            local src=A.Source(f,id)
            local note=src and f.enemy(src[1]) or L("奖励  ·  ","Reward  ·  ")..f.name(d.quests[A.ItemQuest(f,id)])
            itemRow(id,src and src[2],51+(i-first)*45,note)
        end
    end
    local function atlas()
        local m=d.meta
        local entrance=st.floor=="entry" and m[9]~=""
        local key=entrance and m[9] or m[8]
        caption(f.name(m),nil,m[9]~="")
        local margin=A.mapMargins[key] or 0
        local size=math.min(340,300*512/(512-2*margin))
        local height=size*(512-2*margin)/512
        local left,top=(390-size)/2,204-height/2
        block(p,left-2,top-2,size+4,height+4,{.77,.58,.30})
        block(p,left-1,top-1,size+2,height+2,{.24,.12,.05},1,"BORDER")
        local mapTexture=element(p,"ARTWORK")
        mapTexture:SetVertexColor(1,1,1)
        place(mapTexture,p,left,top,size,height)
        local loaded=A.Atlas(mapTexture,key)
        if loaded then mapTexture:SetTexCoord(0,1,margin/512,1-margin/512)
        else
            text(p,L("请重启客户端载入新增地图","Restart the client to index the new map."),52,171,286,50,13,cream)
        end
        local selected=d.boss[st.b]
        if loaded then
            for i,b in ipairs(d.boss) do
                local xy=(string.sub(b[8],1,1)=="E")==entrance and b[11]
                if xy then
                    local w=math.floor(size/306*xy[3])
                    local hit=button(left+size*xy[1]/512-w/2,top+size*(xy[2]-margin)/512-w/2,w,w,"pin:"..i,f.enemy(i))
                    local mark=A.Crop("pin",1,1,64,64)
                    if st.b==i then
                        local t=pic(hit,mark,-4,-4,w+8,w+8,"BORDER")
                        t:SetAlpha(.55)
                    end
                    hover(hit,mark,-4,-4,w+8,w+8,.65)
                end
            end
        end
        if m[9]~="" then
            ribbon(254,12,103,entrance and L("副本内部","Inside") or L("入口通道","Entrance"),entrance and "floor:inside" or "floor:entry")
        end
        local other=(string.sub(selected[8],1,1)=="E")~=entrance
        local line=other and L("切换地图查看当前来源","Switch map to see this source") or
            (selected[8]~="" and selected[8].."  " or "")..f.enemy(st.b)
        text(p,line,31,355,329,24,12,ink,nil,true)
        ribbon(28,380,104,L("首领索引","Sources"),"choices:boss")
        ribbon(141,380,104,L("查看掉落","Loot"),"pin:"..st.b)
        ribbon(254,380,104,L("定位入口","Entrance"),gate())
    end
    local function map()
        if d.meta and st.view=="map" then atlas() return end
        local world=st.view=="world"
        local n=world and d.nodes[st.node]
        local k=world and tostring(n[3]) or st.floor
        caption(world and L(n[4],n[5]) or L("死亡矿井地图","The Deadmines"))
        block(p,25,85,340,228,{.77,.58,.30})
        block(p,26,86,338,226,{.24,.12,.05},1,"BORDER")
        if d.meta and world then
            local texture=element(p,"ARTWORK")
            place(texture,p,27,87,336,224)
            texture:SetVertexColor(1,1,1)
            if not A.Region(texture,DFUI:GetInfoOrCons("tex").."guide\\library\\zone"..k..".blp") then
                text(p,L("请使用世界地图定位","Use the world map to locate this point."),32,144,312,55,13,cream)
            end
        else pic(p,k,27,87,336,224,"ARTWORK") end
        if world then
            text(p,f.name(n).."  ·  "..n[6]..", "..n[7],27,51,336,30)
            pic(p,"waypoint",27+3.36*n[6]-13,87+2.24*n[7]-13,26,26,"OVERLAY")
            text(p,L("坐标为区域参考点，实际位置以游戏为准。","Approximate location. Check the in-game map."),27,314,336,25,12,brown)
            local point=DFUI.MapNavigation and DFUI.MapNavigation.guidePoint
            local tracking=point and point.key==st.node
            pair(L("在世界地图上定位","Locate on world map"),"locate:"..st.node,
                tracking and L("停止导航","Stop navigation") or L("开始导航","Start navigation"),"track:"..st.node,341)
            if d.meta then pair(L("返回上页","Back"),"back",L("副本地图","Instance map"),"view:map")
            else pair(L("返回上页","Back"),"back",L("查看入口通道","Entrance tunnel"),"floor:entry") end
            return
        end
        for i,id in ipairs({"entry","inside","ship"}) do
            ribbon(27+(i-1)*114,48,108,floorName[id],"floor:"..id,k==id)
        end
        for i,xy in pairs(points) do
            if floorOf(i)==k then
                badge(27+3.36*xy[1],87+2.24*xy[2],21,i>10 and i-10 or i,"pin:"..i,st.b==i,f.enemy(i)..L("  ·  点击查掉落","  ·  View drops"))
            end
        end
        if k=="inside" then
            text(p,L("本服新增支路，原图未标出具体位置","Extra branches are not marked on this map."),30,316,329,21,12,brown)
            ribbon(30,338,162,"1  "..f.enemy(1),"pin:1",st.b==1)
            ribbon(197,338,162,L("6  收割者","6  Harvester"),"pin:6",st.b==6)
        else
            local title=floorOf(st.b)==k and points[st.b] and f.enemy(st.b) or floorName[k]
            text(p,title,30,318,329,24)
            text(p,L("点击编号查看掉落和任务","Select a number for loot and quests"),30,342,329,22,12,brown)
        end
        pair(L("定位入口","Entrance location"),"route:gate",L("查看副本任务","Dungeon quests"),"view:quests")
    end
    local views={home=home,loot=loot,overview=overview,quests=quests,chain=chain,item=item,all=all,stars=all,map=map,world=map}
    return function()
        st,d=f.st,f.d
        reset(p)
        p.relatedID,p.relatedStatus=nil,nil
        p.maxOffset=0
        used=0
        views[st.view]()
        if p.maxOffset==0 then rail:Hide() end
        for i=used+1,count(buttons) do buttons[i]:Hide() end
        if hovered then
            local b=hovered
            hovered=nil
            A.RefreshHover(b)
        end
    end
end

function A.Pages(f)
    if not f.drawPages then f.drawPages=create(f) end
    f.drawPages()
end
