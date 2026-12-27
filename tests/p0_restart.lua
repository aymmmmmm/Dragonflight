-- Five real logins in separate Lua processes. The runner owns TEMP. Only
-- synthetic profiles from the preceding step in that directory are opened.
return function(mode,log)
    local lang,toc,step=arg[1],DFUI_TEST_TOC,assert(tonumber(arg[5]))
    assert(mode=="stock" or mode=="enhanced")
    assert(toc=="Dragonflight.toc" or toc=="Dragonflight-Fix.toc")
    assert(string.find(lang,"^%a%a%a%a$") and step>=1 and step<=5)
    local root=assert(os.getenv("TEMP"))
    local marker=assert(io.open(root.."/.owner","r"))
    assert(string.len(marker:read("*a"))>=20)
    marker:close()
    local function path(n)
        return root.."/restart-"..lang.."-"..mode.."-"..toc.."-"..n..".lua"
    end
    local function encode(value)
        if type(value)=="string" then return string.format("%q",value) end
        if type(value)=="boolean" or type(value)=="number" then return tostring(value) end
        assert(type(value)=="table","unexpected saved "..type(value))
        local fields={}
        for k,v in pairs(value) do table.insert(fields,"["..encode(k).."]="..encode(v)) end
        return "{"..table.concat(fields,",").."}"
    end
    local roots={"DFUI_PROFILES","DFUI_CUR_PROFILE","DFUI_DB_SETUP","DFUI_TweaksMigration",
        "DFUI_NameplateMigration","DFUI_PlatesAccount","DFUI_PlatesCharacter"}
    local function phase(i)
        local full=i==1 or i==5
        local plates=full or i==2
        return {Nameplates={enabled=plates,renderMode=full and "full" or "basic",castbar=true},
            Ui={enabled=full,showPlates=true},Raid={enabled=full},Cast={enabled=full},
            TargetCast={enabled=i~=3,showBar=true},SuperWoW={castTracking=i~=2},
            Bags={enabled=full},Bars={enabled=full},Cooldowns={enabled=full},Meter={enabled=full}}
    end
    local current=phase(step)
    local function check(p,items)
        for mod,keys in pairs(items) do
            for k,v in pairs(keys) do assert(p[mod][k]==v,mod.."."..k.." was "..tostring(p[mod][k])) end
        end
        assert(p["GUI-Dragonflight"].guiFontScale==1.2 and p.Raid.width==78)
        assert(not p.Assist.autoSell and not p.Assist.autoAttack and p.Assist.safeHealth)
    end
    local function prepare(expected,profile)
        if step==1 then
            profile.Raid.width=78
            profile["GUI-Dragonflight"].guiFontScale=1.2
            profile.Assist.safeHealth=true
            for mod,keys in pairs(current) do
                for k,v in pairs(keys) do profile[mod][k]=v end
            end
        else
            local restore=assert(loadfile(path(step-1)))
            setfenv(restore,{})
            local saved=restore()
            for _,key in ipairs(roots) do _G[key]=saved[key] end
            assert(DFUI_CUR_PROFILE.Hero=="Default")
            check(DFUI_PROFILES.Default,current)
        end
        for mod,keys in pairs(current) do
            if keys.enabled~=nil then expected[mod]=keys.enabled end
        end
    end
    local function play(emit,tick,frames,select,a,b,hero)
        local db,C,P=DFUI.tempDB,DFUI_Libs.libcast,DFUI_Libs.libnameplate
        check(db,current)
        local bar
        for _,f in ipairs(frames) do
            if f.parent==TargetFrame and rawget(f,"Bind") then
                assert(not bar,"duplicate target cast")
                bar=f
            end
        end
        local active=current.TargetCast.enabled
        local full=current.Ui.enabled
        local renderer=current.Nameplates.enabled and current.Nameplates.renderMode or "off"
        local sw=mode=="enhanced" and current.SuperWoW.castTracking and active
        local function live()
            assert((not not bar)==active and (not not C.enhanced)==sw,"cast source")
            assert((not not P.driver)==current.Nameplates.enabled and P:Mode()==renderer,"plate driver")
            assert((not not DFUI.Plates.active)==full and (P.watching=="combat")==full,"plate visibility")
            assert((not not DFUI.Meter.driver)==full and (not not DFUI.Raid.grid)==full,"meter or raid")
            assert((not not DFUI.Inventory.ready)==full,"bag ownership")
            if not active then assert(not next(C.casts) and not next(C.listeners)) end
        end
        local spell
        for n,data in pairs(DFUI_Libs.spells) do
            if type(data.t)=="number" and data.t>=1500 and (not spell or n<spell) then spell=n end
        end
        local function cast(unit)
            if sw then emit("UNIT_CASTEVENT",unit.id,hero.id,"START",100,2000)
            else emit("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF",string.format(SPELLCASTOTHERSTART,unit.name,assert(spell))) end
            if active then assert(bar:IsShown() and bar.cast,"new cast suppressed") end
        end
        live()
        select(a)
        cast(a)
        if step<5 then
            for mod,keys in pairs(phase(step+1)) do
                for k,v in pairs(keys) do DFUI:SetTempDBNoCallback(mod,k,v) end
            end
        end
        select(b)
        if bar then assert(not bar:IsShown(),"previous cast transferred to namesake") end
        cast(b)
        if sw then emit("UNIT_CASTEVENT",b.id,hero.id,"FAIL",100,0)
        else emit("CHAT_MSG_SPELL_SELF_DAMAGE",string.format(SPELLINTERRUPTSELFOTHER,b.name,spell)) end
        if bar then assert(not bar:IsShown(),"interrupt ignored") end
        emit("PLAYER_REGEN_DISABLED")
        tick(.1)
        emit("PLAYER_REGEN_ENABLED")
        tick(.1)
        live()
        log("Restart",step,renderer,tostring(active),tostring(sw),tostring(full))
    end
    local function save()
        local saved={}
        for _,key in ipairs(roots) do saved[key]=_G[key] end
        check(saved.DFUI_PROFILES.Default,phase(math.min(step+1,5)))
        if step<5 then
            local file=assert(io.open(path(step),"wb"))
            assert(file:write("return ",encode(saved)))
            assert(file:close())
        end
    end
    return {prepare=prepare,play=play,save=save}
end
