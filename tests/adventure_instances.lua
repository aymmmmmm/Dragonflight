-- Offline expansion regression. Exercise actual guide routing and recycled controls.
return function(f,created,find,click,fire,trace,locale,toc)
    local A=DFUI.Adventure
    local s=f.st
    local deep=(locale=="zhCN" or locale=="enUS") and toc=="Dragonflight.toc"
    local function shot(id)
        if trace then dofile(trace)("lib-"..id,created,f) end
    end
    local zones,qs,covered={},{},{}
    local sourceCount,dropCount,rewards,visibleDrops=0,0,0,0
    local pins,tracked,origins=0,0,0
    local function catalogue(kind)
        f.go("catalog:"..kind)
        local pages=kind=="d" and 3 or 1
        assert(f.library.pages==pages and not f.right:IsVisible() and not f.left:IsVisible())
        for page=1,pages do
            if page>1 then click("turn:1") end
            if kind=="r" then shot("raids") end
            for _,key in ipairs(A.order) do
                if find("open:"..key) then
                    assert(not covered[key],key)
                    covered[key]=true
                end
            end
        end
    end
    catalogue("d") catalogue("r")
    assert(table.getn(A.order)==46)
    f.search("WC")
    assert(find("open:WailingCaverns"))
    f.dismiss()
    f.search("3669")
    click("jump:WailingCaverns:pin:1")
    assert(s.instance=="WailingCaverns" and s.b==1 and s.view=="loot")
    f.go("back")
    assert(s.view=="catalog" and s.kind=="r")
    click("open:MoltenCore")
    assert(s.view=="overview" and s.instance=="MoltenCore")
    f.go("view:loot")
    local id=f.d.boss[1][6][1][1]
    f.go("star:"..id)
    f.go("catalog:d") click("saved")
    click("jump:MoltenCore:item:"..id)
    assert(s.item==id and s.view=="item" and s.instance=="MoltenCore")
    f.go("star:"..id)
    for _,key in ipairs(A.order) do
        assert(covered[key],key)
        f.go("open:"..key)
        assert(s.instance==key and f.meta==A.instances[key] and f.left:IsVisible() and f.right:IsVisible())
        local d=f.d
        assert(d.boss[s.b] and not f.library:IsVisible())
        for itemID,item in pairs(d.item) do
            assert(item[3] and item[3]~="" and string.lower(item[3])~="inv_misc_questionmark",
                key.." missing item icon "..itemID)
        end
        if key=="WailingCaverns" or key=="RagefireChasm" or key=="MoltenCore" then shot(key) end
        local function addSide(side)
            for _,q in ipairs(d[side]) do assert(d.quests[q]) qs[q]=true end
        end
        addSide("A") addSide("H")
        for i,b in ipairs(d.boss) do
            sourceCount=sourceCount+1
            dropCount=dropCount+table.getn(b.rawDrops)
            visibleDrops=visibleDrops+table.getn(b[6])
            local unique={}
            for _,drop in ipairs(b[6]) do
                assert(not unique[drop[1]],key.." duplicate "..drop[1])
                unique[drop[1]]=true
                assert(d.item[drop[1]] and f.srcI[drop[1]],key.." item "..drop[1])
            end
            for _,drop in ipairs(b.rawDrops) do
                local found=false
                for _,r in ipairs(f.sources[drop[1]]) do
                    if r[1]==i then
                        if r[2]==drop[2] and r[3]==drop[3] then found=true end
                        for _,alt in ipairs(r.alternates or {}) do
                            if alt[2]==drop[2] and alt[3]==drop[3] then found=true end
                        end
                    end
                end
                assert(found and unique[drop[1]],key.." lost rate "..drop[1])
            end
            for _,q in ipairs(b[7]) do assert(d.quests[q]) end
            if d.meta and (deep or i==1 or i==table.getn(d.boss)) then
                f.go("pin:"..i)
                assert(s.b==i and find("boss:"..i),key.." scroll "..i)
                if key=="StormwindVault" and i==4 then
                    local function verifyIcon(id,icon)
                        local row=assert(find("item:"..id))
                        assert(string.lower(row.elements[1].texture)=="interface\\icons\\"..icon,id)
                    end
                    verifyIcon(41985,"inv_misc_token_02")
                    verifyIcon(60433,"inv_shoulder_27")
                    shot("vault")
                end
                if b[6][1] then
                    local it=b[6][1][1]
                    assert(find("item:"..it),key.." first drop "..it)
                    if deep then
                        click("item:"..it)
                        assert(s.item==it and s.b==i and find("source:"..it))
                        click("back")
                        assert(s.b==i and s.view=="loot")
                        f.go("scroll:999")
                        assert(find("item:"..b[6][table.getn(b[6])][1]))
                    end
                end
                f.go("view:map")
                assert(find("pin:"..i),key.." index")
                if i==1 and (key=="WailingCaverns" or key=="WindhornCanyon" or key=="TimbermawHold" or key=="FrostmaneHollow" or key=="Naxxramas") then shot("map-"..key) end
                if deep and b[11] then
                    local hit
                    for _,control in ipairs(created) do
                        if control.action=="pin:"..i and control:IsVisible() and control.w<=18 then hit=control break end
                    end
                    assert(hit,key.." missing map marker "..i)
                    local pad=A.mapMargins[s.floor=="entry" and f.meta[9] or f.meta[8]] or 0
                    local scale=math.min(340/512,300/(512-2*pad))
                    assert(math.abs(hit.point[4]+hit.w/2-(195+(b[11][1]-256)*scale))<.01)
                    assert(math.abs(-hit.point[5]+hit.h/2-(204+(b[11][2]-256)*scale))<.01)
                    assert((string.sub(b[8],1,1)=="E")==(s.floor=="entry"))
                    fire(hit,"OnEnter")
                    fire(hit,"OnLeave")
                    fire(hit,"OnClick","LeftButton")
                    assert(s.b==i and s.view=="loot",key.." wrong pin "..i)
                    pins=pins+1
                end
                if deep then f.go("view:overview") end
            end
        end
        if d.meta then
            assert(d.gates[1])
            for _,gate in ipairs(d.gates) do
                f.go("route:"..gate)
                local n=d.nodes[gate]
                assert(n[3]>0 and A.zoneFiles[n[3]] and DFUI_Libs.mapBounds[A.zoneFiles[n[3]]])
                assert(find("locate:"..gate) and find("track:"..gate))
                if deep then
                    click("track:"..gate)
                    local point=DFUI.MapNavigation.guidePoint
                    assert(point and point.key==gate and point.file==A.zoneFiles[n[3]],key.." navigation")
                    assert(point.x==n[6]/100 and point.y==n[7]/100)
                    click("track:"..gate)
                    assert(not DFUI.MapNavigation.guidePoint)
                    tracked=tracked+1
                end
                zones[n[3]]=true
                if key=="WailingCaverns" then shot("route") end
            end
            for _,node in pairs(d.nodes) do
                if node[3]>0 then assert(A.zoneFiles[node[3]] and d.zoneNames[node[3]]) end
            end
            f.go("home")
            assert(find("view:map") and s.view=="home")
            if f.meta[9]~="" then f.go("floor:entry") assert(s.floor=="entry") end
            f.go("view:all")
            for _,side in ipairs({"A","H"}) do
                f.go("fac:"..side)
                assert(s.fac==side and s.view=="quests")
                for j,q in ipairs(d[side]) do
                    assert(d.paths[q] and d.paths[q][table.getn(d.paths[q])]==q)
                    if deep or j==1 then
                        f.go("q:"..q)
                        assert(s.quest==q and s.step==q and s.view=="chain")
                        local list=f.questSources[q]
                        if deep and list and list[2] then
                            click("choices:origins")
                            click("pin:"..list[2])
                            assert(s.b==list[2] and s.view=="loot")
                            click("back")
                            assert(s.quest==q and s.view=="chain")
                            origins=origins+1
                        end
                        if key=="WailingCaverns" and q==1486 then shot("quest") end
                        if deep and table.getn(d.quests[q][10])>3 then
                            f.go("scroll:9")
                            local list=d.quests[q][10]
                            assert(find("item:"..list[table.getn(list)]))
                            if q==9023 then shot("choices") end
                        end
                    end
                end
            end
            for q,v in pairs(d.quests) do
                assert(d.nodes[v[7]] and d.nodes[v[8]])
                for _,item in ipairs(v[10]) do
                    assert(d.item[item] and f.rewards[item])
                    rewards=rewards+1
                end
            end
        end
    end
    local n=0
    for id in pairs(qs) do n=n+1 end
    assert(not deep or pins==357,pins)
    assert(visibleDrops==6644,visibleDrops)
    assert(not deep or (tracked==54 and origins>=386),tracked.." "..origins)
    assert(n==1046 and sourceCount==505 and dropCount==7069 and rewards==691,n.." "..sourceCount.." "..dropCount.." "..rewards)
    for scale=7,15 do
        DFUI.tempDB["GUI-Dragonflight"].guiFontScale=scale/10
        for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
            UIParent:SetWidth(res[1]) UIParent:SetHeight(res[2])
            SlashCmdList.DFUIADVENTURE("r")
            click("open:Naxxramas")
            f.go("view:map")
            assert(s.instance=="Naxxramas" and s.view=="map" and f:GetWidth()+64<=res[1])
            SlashCmdList.DFUIADVENTURE("WC")
            f.go("q:1486")
            assert(s.quest==1486 and s.view=="chain" and f:GetHeight()+48<=res[2])
        end
    end
    SlashCmdList.DFUIDEADMINES("")
    assert(s.view=="loot" and s.b==10 and find("item:5191") and f.rail:IsVisible())
end
