-- Library navigation and bindings shared by the dungeon and raid pages.
setfenv(1,DFUI:GetEnv())
local A=DFUI.Adventure
local folder=DFUI:GetInfoOrCons("tex").."guide\\"
local T=DFUI.Typography
local count=table.getn
for index,key in ipairs(A.order) do A.instances[key].seal=index-1 end
local function title(r) return A.L(r[1],r[2]) end
function A.Region(t,path,l,r,top,bottom)
    if not DFUI.TrySetTexture(t,path) then t:SetTexture(nil) return end
    t:SetTexCoord(l or 0,r or 1,top or 0,bottom or 1)
    return true
end
function A.Atlas(t,key)
    return A.Region(t,folder.."atlas\\"..key..".blp")
end
function A.Cover(t,m)
    if m[10]~="" and A.Region(t,folder.."library\\"..m[10]..".tga",0,174/256,0,96/128) then return end
    A.Region(t,folder.."atlas\\"..m[8]..".blp",.02,.98,.22,.75)
end
function A.LibraryPortrait(t,p,b,x,y)
    t:SetVertexColor(1,1,1)
    t:SetBlendMode("BLEND")
    local illustrative=string.sub(b[9],1,1)=="~"
    local art=illustrative and string.sub(b[9],2) or b[9]
    if art~="" and A.Region(t,folder.."library\\"..art..".tga") then
        if illustrative then t:SetVertexColor(.65,.46,.29) end
        A.place(t,p,x-2,y-14,128,64)
    elseif b[10]=="o" and A.Region(t,"Interface\\Icons\\INV_Box_01",.07,.93,.07,.93) then
        A.place(t,p,x+29,y+9,38,38)
    else
        A.Region(t,"Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        A.place(t,p,x+29,y+9,39,39)
    end
end
function A.Source(f,id)
    for _,row in ipairs(f.sources[id] or {}) do
        if row[1]==f.st.b then return row end
    end
    return f.srcI[id]
end
function A.RateText(row)
    if row.alternates then
        local rates={row[2].."%"}
        for _,r in ipairs(row.alternates) do table.insert(rates,r[2].."%") end
        return table.concat(rates," / ")
    end
    return row[2]>0 and row[2].."%" or "—"
end
-- A reward may be shared by mirrored quests or by different steps.
-- Keep the clicked step first, then prefer the selected faction's chain.
function A.ItemQuest(f,id)
    local choices=f.rewardList[id] or f.tasks[id]
    if not choices then return end
    local preferred
    for _,q in ipairs(choices) do
        if q==f.st.step and f.allow(f.st.quest) then return q end
        if f.allow(q) then
            if q==f.st.quest then return q end
            preferred=preferred or q
        end
    end
    if preferred then return preferred end
    if f.d.paths then
        for _,goal in ipairs(f.d[f.st.fac]) do
            for _,step in ipairs(f.d.paths[goal]) do
                for _,q in ipairs(choices) do if step==q then return q end end
            end
        end
    end
    return choices[1]
end
function A.BindInstance(f,key)
    local m=A.instances[key]
    local d
    if key=="TheDeadmines" then
        if not f.mine then f.mine=DFUI.LoadDeadmines() A.AddPassage(f.mine) end
        d=f.mine
    else
        d=m.load()
        d.meta=m
        d.zoneNames=A.zoneNames
    end
    f.meta,f.d=m,d
    f.srcI,f.srcQ,f.rewards,f.sources,f.rewardList,f.direct,f.questSources={},{},{},{},{},{},{}
    f.tasks={}
    for id,q in pairs(d.itemQuest) do f.tasks[id]=type(q)=="table" and q or {q} end
    for _,side in ipairs({"A","H"}) do
        for _,id in ipairs(d[side]) do f.direct[id]=true end
    end
    local function add(list,id,entry)
        list[id]=list[id] or {}
        table.insert(list[id],entry)
    end
    for i,b in ipairs(d.boss) do
        for _,id in ipairs(b[7]) do
            f.srcQ[id]=f.srcQ[id] or i
            add(f.questSources,id,i)
        end
        -- Several loot groups may list the same item on the same boss.
        -- Preserve the records. Never add or multiply their probabilities.
        b.rawDrops=b.rawDrops or b[6]
        b[6]={}
        local seen={}
        for _,r in ipairs(b.rawDrops) do
            local id=r[1]
            local row=seen[id]
            if not row then
                row={i,r[2],r[3]}
                seen[id]=row
                table.insert(b[6],r)
                f.srcI[id]=f.srcI[id] or row
                add(f.sources,id,row)
            elseif row[2]~=r[2] or row[3]~=r[3] then
                row.alternates=row.alternates or {}
                local duplicate=false
                for _,v in ipairs(row.alternates) do
                    if v[2]==r[2] and v[3]==r[3] then duplicate=true break end
                end
                if not duplicate then table.insert(row.alternates,r) end
            end
        end
    end
    for id,q in pairs(d.quests) do
        for _,it in ipairs(q[10]) do
            f.rewards[it]=math.min(f.rewards[it] or id,id)
            add(f.rewardList,it,id)
        end
    end
    for _,list in pairs(f.rewardList) do table.sort(list) end
    f.headline:SetText(DFUI.TruncateToWidth(title(m),171,f.headline))
    f.homeSeal.hint=title(m)
    if d.meta then
        local x=2+math.mod(m.seal,8)*64
        local y=2+math.floor(m.seal/8)*64
        local t=f.sealIcon
        if not A.Region(t,folder.."library\\seals.tga",x/512,(x+60)/512,y/512,(y+60)/512) then
            -- A running client may not have indexed the new atlas yet.
            if m[10]=="" or not A.Region(t,folder.."library\\"..m[10]..".tga",39/256,127/256,4/128,92/128) then
                A.Region(t,folder.."atlas\\"..m[8]..".blp",.31,.69,.31,.69)
            end
        end
    else A.paint(f.sealIcon,A.Crop("cover",39,4,88,88)) end
    f.maxLeft=d.meta and math.max(0,count(d.boss)-5) or 5
end
function A.FindInLibrary(term,results)
    for _,key in ipairs(A.order) do
        local m=A.instances[key]
        if string.find(string.lower(m[1].." "..m[2].." "..m[7].." "..key),term,1,true) then
            local exact=term==string.lower(m[7]) or term==m[1] or term==string.lower(m[2]) or term==string.lower(key)
            table.insert(results,{title(m).."  ·  "..m[5].."  "..m[7],"open:"..key,exact and 2 or 1})
        end
    end
end
function A.CatalogSearch(f,term,results)
    local L=A.L
    local function add(m,kind,id,number,cn,en)
        if string.find(string.lower(cn.." "..en.." "..number),term,1,true) then
            table.insert(results,{title(m).."  ·  "..L(cn,en).."  #"..number,"jump:"..m[3]..":"..kind..":"..id})
        end
    end
    for _,key in ipairs(A.order) do
        local m=A.instances[key]
        if m.search then
            for kind,id,n,cn,en in string.gfind(m.search,"(%a+)\t(%d+)\t(%d+)\t([^\t\n]+)\t([^\n]+)") do
                add(m,kind,id,n,cn,en)
            end
        else
            local d=f.mine
            for i,b in ipairs(d.boss) do add(m,"pin",i,b[1],b[4],b[5]) end
            for id,q in pairs(d.quests) do add(m,"findStep",id,id,q[1],q[2]) end
            for id,it in pairs(d.item) do add(m,"item",id,id,it[1],it[2]) end
        end
    end
end
local function library(f)
    local L,place,image,label,button=A.L,A.place,A.image,A.label,A.button
    local p=place(CreateFrame("Frame",nil,f),f,8,63,785,425)
    f.library=p
    image(p,"BACKGROUND","LeftPageHeader",0,11,387,41)
    image(p,"BACKGROUND","RightPageHeader",398,11,387,41)
    local heading=label(p,"headline","",31,14,315,26,"LEFT",16)
    local function pill(x,y,w,text,op)
        local b=button(p,x,y,w,27,op)
        image(b,"BACKGROUND","btn",0,1,w,25)
        A.Hover(b,image(b,"BORDER","over",0,1,w,25),.35)
        label(b,"groupTitle",text,2,0,w-4,27,nil,12)
        return b
    end
    pill(419,14,102,L("地下城","Dungeons"),"catalog:d")
    pill(530,14,102,L("团队副本","Raids"),"catalog:r")
    pill(641,14,112,L("全部收藏","Favorites"),"saved")
    local prev=pill(191,381,112,L("上一页","Previous"),"turn:-1")
    local nextPage=pill(482,381,112,L("下一页","Next"),"turn:1")
    local page=label(p,"groupTitle","",318,381,149,27,nil,13)
    page:SetTextColor(unpack(T.warm))
    T.Shadow(page)
    local cards={}
    for i=1,12 do
        local col=math.mod(i-1,4)
        local x=22+col*182+(col>1 and 20 or 0)
        local b=button(p,x,54+math.floor((i-1)/4)*107,174,96)
        b.cover=image(b,"BACKGROUND",nil,0,0,174,96)
        local shade=image(b,"BORDER",nil,4,55,166,37)
        shade:SetTexture(.04,.025,.015,.8)
        image(b,"ARTWORK","DungeonButton-Up",0,0,174,96)
        A.Hover(b,image(b,"ARTWORK","DungeonButton-Highlight",0,0,174,96),.45)
        b.nameText=label(b,"groupTitle","",8,55,158,19,nil,13)
        b.detail=label(b,"body","",7,73,160,16,nil,11)
        b.detail:SetTextColor(unpack(T.warm))
        T.Shadow(b.detail)
        cards[i]=b
    end
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function() f.go(arg1>0 and "turn:-1" or "turn:1") end)
    function p.draw()
        local s=f.st
        local entries={}
        for _,key in ipairs(A.order) do
            local m=A.instances[key]
            if m[4]==s.kind then table.insert(entries,m) end
        end
        p.pages=math.ceil(count(entries)/12)
        s.page=math.min(p.pages,math.max(1,s.page))
        heading:SetText((s.kind=="r" and L("团队副本","Raids") or L("地下城","Dungeons")).."  ·  "..count(entries))
        page:SetText(s.page.." / "..p.pages)
        if s.page==1 then prev:Hide() else prev:Show() end
        if s.page>=p.pages then nextPage:Hide() else nextPage:Show() end
        for i,b in ipairs(cards) do
            local m=entries[(s.page-1)*12+i]
            if not m then b:Hide()
            else
                local old=b.action
                b.action="open:"..m[3]
                b.hint=title(m).."  ·  "..m[7].."\n"..L(m[11],m[12]).."  ·  "..m[5].."\n"..m[14]..L(" 个任务"," quests")
                if m[10]=="" then place(b.cover,b,4,4,166,88)
                else place(b.cover,b,0,0,174,96) end
                A.Cover(b.cover,m)
                b.nameText:SetText(DFUI.TruncateToWidth(title(m),156,b.nameText))
                b.detail:SetText(m[5].."   ·   "..m[6]..L(" 人"," players").."   ·   "..m[7])
                b:Show()
                if b.hovering and old~=b.action then A.RefreshHover(b) end
            end
        end
    end
    return p
end
function A.ShowCatalog(f)
    local on=f.st.view=="catalog"
    if on then
        f.left:Hide() f.right:Hide()
        for _,b in ipairs(f.tabs) do b:Hide() end
        for _,b in ipairs(f.bottom) do b:Hide() end
        local p=f.library or library(f)
        p:Show()
        p.draw()
    else
        if f.library then f.library:Hide() end
        f.left:Show() f.right:Show()
        for _,b in ipairs(f.tabs) do b:Show() end
        for _,b in ipairs(f.bottom) do b:Show() end
    end
    return on
end
