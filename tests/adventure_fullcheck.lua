-- Integration tests on the real journal controls in the isolated Lua fixture.
return function(f,find,click,fire,layer,locale,toc,trace)
    local s,A=f.st,DFUI.Adventure
    local deep=locale=="zhCN" and toc=="Dragonflight.toc"
    local function visible(id)
        for offset=0,f.right.maxOffset,7 do
            f.go("scroll:"..offset)
            if find("item:"..id) then return end
        end
        f.go("scroll:9999")
        assert(find("item:"..id),id)
    end
    -- Same reward, different faction, and a second objective using the same item.
    f.go("open:BlackrockDepths")
    f.go("fac:H")
    f.go("q:4134")
    visible(11964)
    click("item:11964")
    assert(find("findStep:4134") and find("route:U9078"))
    click("choices:sources")
    assert(find("findStep:4126") and find("findStep:4134"))
    click("findStep:4126")
    assert(s.fac=="A" and s.quest==4126)
    click("item:11964")
    assert(find("findStep:4126") and find("route:U1267"))
    click("back")
    assert(s.step==4126 and s.view=="chain")
    f.go("pin:23")
    local r=assert(find("item:11612"))
    assert(string.find(r.hint,"2.5%",1,true) and string.find(r.hint,"25%",1,true))
    assert(A.RateText(A.Source(f,11612))=="2.5% / 25%")
    click("item:11612")
    click("source:11612")
    assert(s.b==23 and find("item:11612"))
    f.go("open:BlackfathomDeeps")
    f.go("fac:H")
    f.go("pin:9")
    visible(5881)
    click("item:5881")
    click("choices:tasks")
    assert(A.ItemQuest(f,5881)==6561 and find("q:1200") and find("q:6561"))
    click("q:1200")
    assert(s.fac=="A" and s.step==1200)
    click("back")
    assert(s.fac=="H" and s.item==5881)
    f.go("open:RazorfenDowns")
    f.go("item:10710")
    click("choices:finish")
    assert(find("contact:O152097") and find("contact:U8516"))
    f.dismiss()
    -- All localized map lookups use the same map layer and resume the exact journal page.
    local oldZones=GetMapZones
    local barrens={zhCN="贫瘠之地",zhTW="貧瘠之地",enUS="The Barrens",deDE="Brachland",frFR="Les Tarides",esES="Los Baldíos",ruRU="Степи",koKR="불모의 땅"}
    local zone=barrens[locale]
    GetMapZones=function(c) if c==1 then return "Other",zone end return "Elsewhere" end
    local function locate(key)
        local n=f.d.nodes[key]
        f.go("route:"..key)
        click("locate:"..key)
        assert(WorldMapFrame:IsShown() and not f:IsShown(),key.." world map")
        local point=assert(layer()).points[1]
        assert(point[1]==n[6] and point[2]==n[7],key.." coordinates")
        WorldMapFrame:Hide()
        assert(f:IsShown() and s.view=="world" and s.node==key)
    end
    f.go("open:WailingCaverns")
    locate(f.d.gates[1])
    if deep then
        local checked,goals,refs,rows,scanned=0,0,0,0,0
        for _,key in ipairs(A.order) do
            f.go("open:"..key)
            local d=f.d
            if d.meta then
                for _,gate in ipairs(d.gates) do
                    zone=d.nodes[gate][5]
                    locate(gate)
                    checked=checked+1
                end
                for id,qs in pairs(f.tasks) do
                    for _,q in ipairs(qs) do
                        assert(f.direct[q] and f.sources[id],key.." invalid objective "..id)
                        refs=refs+1
                    end
                    if qs[2] then
                        goals=goals+1
                        f.go("item:"..id)
                        assert(find("choices:tasks"))
                    end
                end
            end
            for i,b in ipairs(d.boss) do
                f.go("pin:"..i)
                for j,r in ipairs(b[6]) do
                    if j>1 and math.mod(j-1,7)==0 then f.go("scroll:"..(j-1)) end
                    local row=find("item:"..r[1])
                    assert(row and row.item==r[1],key.." missing drop "..r[1])
                    local path=row.elements[1].texture
                    assert(path and not string.find(string.lower(path),"questionmark",1,true),key.." placeholder "..r[1])
                    local source=A.Source(f,r[1])
                    assert(source[1]==i and source[2]==r[2])
                    rows=rows+1
                end
            end
            f.go("view:all")
            local ids={}
            for id in pairs(f.srcI) do table.insert(ids,id) end
            table.sort(ids)
            for j,id in ipairs(ids) do
                if j>1 and math.mod(j-1,7)==0 then f.go("scroll:"..(j-1)) end
                assert(find("item:"..id),key.." missing journal item "..id)
                scanned=scanned+1
            end
        end
        assert(checked==54 and goals==210 and refs==1428 and rows==6644 and scanned>3900)
    end
    GetMapZones=oldZones
    f.go("open:TheDeadmines")
end
