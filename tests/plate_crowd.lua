-- Injected before snapshot restoration by plate_release.py.
    do
        local who="P"
        local oldExists=UnitExists
        function UnitExists(u)
            if string.find(u,"^G%d+$") then return true,u end
            if string.find(u,"^G%d+target$") then return who~=nil,who end
            return oldExists(u)
        end
        UnitCanAttack=function() return true end
        UnitAffectingCombat=function() return true end
        style.width,style.targetZoom,style.attackMarker=86,true,true
        style.debuffSize,style.debuffPosition=14,"TOP"
        for i=1,40 do
            local id="G"..i
            if i>1 then children[i]=plate("Twin",id) end
            local type=math.mod(i-1,4)+1
            local name=({"Heal","Frostbolt","Unknown","Mind Flay"})[type]
            C:Set(id,name,15000,"cast"..i,nil,type==4,false)
        end
        local function cycle(i)
            target="G"..i
            who=math.mod(i,2)==0 and "P" or "party1"
            if math.mod(i,5)==0 then who=nil end
            local initial=scans
            L:Refresh()
            local marked=0
            for j,p in ipairs(children) do
                local unit=assert(L.plates[p])
                L:Animate(unit,.2)
                local g=unit.view.classic
                if unit.target then marked=marked+1 end
                assert(unit.target==(i==j))
                assert(unit.attackState==(who and (who=="P" and "attackMe" or "attackOther")))
                assert(unit.combatCast.cast.icon=="cast"..j)
                assert(g.important==(math.mod(j-1,4)==0))
                assert(unit.visibleDebuffs==math.min(16,g.columns*(unit.target and 2 or 1)))
                assert(unit.combatIcons[1].icon.texture=="tex14" and unit.combatIcons[3].icon.texture=="tex16")
                assert(unit.combatIcons[3].ring:IsShown())
            end
            assert(marked==1 and scans-initial==40)
        end
        for i=1,40 do cycle(i) end
        local warmed=table.getn(created)
        for round=1,3 do
            for i=40,1,-1 do cycle(i) end
            assert(table.getn(created)==warmed,"new frames or regions after warmup")
        end
        -- The injected scenario ends here. A frozen clock should still poll
        -- every unit and verify its effects, but must not repaint a settled UI.
        local function rejectWrite() error("redundant plate write in steady state") end
        for _,obj in ipairs(created) do
            obj.Show,obj.Hide,obj.SetTexture=rejectWrite,rejectWrite,rejectWrite
            obj.SetText,obj.SetTextColor,obj.SetFont=rejectWrite,rejectWrite,rejectWrite
            obj.SetPoint,obj.ClearAllPoints,obj.SetFrameLevel=rejectWrite,rejectWrite,rejectWrite
            obj.SetWidth,obj.SetHeight,obj.SetAlpha=rejectWrite,rejectWrite,rejectWrite
            obj.SetTexCoord,obj.SetStatusBarTexture,obj.SetStatusBarColor=rejectWrite,rejectWrite,rejectWrite
        end
        for i=1,50 do cycle(1) end
        assert(table.getn(created)==warmed,"allocation in steady state")
        log("PASS: 40 identical names, 4 cast types, 16 effects each, 160 swaps + 50 steady refreshes, one snapshot request per plate per refresh, no new UI objects after warmup, no steady redraws",locale)
    end
