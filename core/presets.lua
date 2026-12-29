-- Build a detached candidate, then compare it with a fresh reconstruction at
-- confirmation. No setting callback, CVar, item or binding calls in preview.
local K,D,P,N=DFUI.Presets,DFUI.PlateSettings,DFUI.Plates,DFUI.Tweaks
local copy,L=N.Clone,K.L
local function same(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function has(list,key)
    for _,v in ipairs(list) do if v==key then return true end end
    return false
end
local function current()
    return DFUI_CUR_PROFILE[DFUI.profileCharacter or UnitName("player")] or "Default"
end
local function nextName()
    local count=0
    for _ in pairs(DFUI_PROFILES) do count=count+1 end
    if count>=10 then return end
    local n=1
    while DFUI_PROFILES["DFUI-"..n] do n=n+1 end
    return "DFUI-"..n
end
function K:PrepareLogin(char)
    self.welcome=nil
    if DFUI_CUR_PROFILE.__setupPending==char then self.welcome=true return end
    if next(DFUI_CUR_PROFILE) or next(DFUI_FRAMEPOS) or
        (type(DFUI_PlatesCharacter)=="table" and next(DFUI_PlatesCharacter)) or
        (type(DFUI_MeterDB)=="table" and next(DFUI_MeterDB)) then return end
    self.welcome=true
    DFUI_CUR_PROFILE.__setupPending=char
    -- A new character can share Default with another player character even
    -- when all ten slots are occupied. Isolate automation before RunMods.
    if type(DFUI_PROFILES.Default)=="table" then
        DFUI_CUR_PROFILE.__localActions={}
    end
end

function K:LocalActions(name,db,saving)
    local actions=DFUI_CUR_PROFILE.__localActions
    if name~="Default" or type(actions)~="table" then return end
    local shared=DFUI_PROFILES.Default or {}
    local updated={}
    for _,m in ipairs({"Assist","SuperWoW","Loot"}) do
        updated[m]={}
        for k,def in pairs(DFUI.defaults[m] or {}) do
            if type(def[1])=="boolean" and (string.find(k,"^auto") or k=="shiftloot") then
                if saving then
                    updated[m][k]=db[m][k]
                    db[m][k]=shared[m] and shared[m][k] or false
                else
                    db[m][k]=actions[m] and actions[m][k]==true or false
                end
            end
        end
    end
    if saving then DFUI_CUR_PROFILE.__localActions=updated end
end
function K:State(name)
    local t=DFUI_CUR_PROFILE.__presets
    local s=type(t)=="table" and t[name or current()]
    return type(s)=="table" and s or {}
end
local function active(id)
    return IsAddOnLoaded and IsAddOnLoaded(id) and true or false
end
function K:Environment()
    local className,class=UnitClass("player")
    local owner=N:RaidOwner()
    local ext=DFUI_Libs.libnameplate:External() or not (N:Own(6) and N:Own(13) and N:Own(14))
    local e={class=class,className=className,profile=current(),locale=GetLocale(),
        resolution=GetCVar("gxResolution") or "?",scale=UIParent:GetEffectiveScale() or 1,
        uiScale=GetCVar("useUiScale")=="1" and tonumber(GetCVar("uiScale")) or 1,
        fonts=DFUI:GetTempDB("GUI-Dragonflight","guiFontScale") or 1,
        bag=DFUI.Inventory:External() and true or false,raid=owner,
        plates=ext and (ShaguPlates and "ShaguPlates" or DFUI_Libs.libnameplate:External() and "pfUI" or "ShaguTweaks") or nil,
        threat=active("TWThreat"),meter=active("ShaguDPS"),quest=(active("pfQuest") or type(pfDB)=="table"),
        clique=Clique and type(Clique.OnClick)=="function" or false,
        enhanced=SUPERWOW_VERSION and true or false,loot=DFUI:SupportsAutoLoot() and true or false,
        installed={},loaded={}}
    if GetNumAddOns and GetAddOnInfo then
        for i=1,GetNumAddOns() do
            local name,_,_,enabled=GetAddOnInfo(i)
            if name then
                e.installed[name]=enabled and enabled~=0 and "enabled" or "disabled"
                e.loaded[name]=active(name)
            end
        end
    end
    return e
end
function K:Options(first)
    local e=self:Environment()
    local state=self:State()
    local old=state.selection or {}
    local role=old.role or self.recommended[e.class] or "ranged"
    local layout=DFUI.expedition and e.profile==DFUI.expedition.name and "expedition" or "classic"
    local opts={layout=old.layout or layout,role=role,class=old.class or e.class,scene=old.scene or
        ((UnitLevel("player") or 1)<60 and "level" or "dungeon"),base=first and true or false,
        scopes={},auto={},owners={},switches={},skip={class=old.classHints==false},preserve=true,first=first and true or false}
    for _,group in ipairs(self.scopes) do
        opts.scopes[group]=first or group=="raid" or group=="plates" or group=="meter" or group=="combat"
    end
    opts.scopes.fonts=false
    if first then
        for _,key in ipairs(self.automatic) do opts.auto[key]=false end
        if e.meter then opts.owners.meter=false end
    end
    opts.fork=not state.personal and nextName()~=nil
    return opts
end

-- Never take interaction settings, destructive options or unrelated state
-- from a visual recipe, even if they are present in a legacy share code.
local protected={Assist=true,SuperWoW=true,KeyBinding=true,MacroTools=true,Macros=true,
    ["Gui-shag"]=true,["Gui-prof"]=true,["Gui-home"]=true,["Gui-base"]=true}
-- Collector order contains local frame names (including third-party add-ons).
-- Never copy the template author's tray into a different installation.
local excluded={["Collector.buttonOrder"]=true,["Chat.history"]=true,["Raid.clique"]=true,["Raid.clickOnDown"]=true,
    ["Loot.autopickup_bop"]=true,["Loot.autoloot"]=true,["Nameplates.rightAttack"]=true,
    ["Plate.rightAttack"]=true,["Plate.clickThrough"]=true,["Plate.rightLook"]=true,
    ["Nameplates.clickThrough"]=true,["Nameplates.rightLook"]=true}
local function allowed(m,k)
    if protected[m] or string.find(m,"^Gui%-") or excluded[m.."."..k] or string.find(k,"^auto") then return false end
    if m=="_FramePos" then return k~="__poslog" and k~="_dump" end
    if m=="Plate" then return D.keys[k]~=nil end
    if m=="GUI-Dragonflight" and DFUI.gui.GlobalLook and DFUI.gui.GlobalLook.metadata[k] then return true end
    return DFUI.defaults[m] and DFUI.defaults[m][k]~=nil
end
function K:ResetModules()
    local list={}
    for m,t in pairs(DFUI.defaults) do
        for k in pairs(t) do
            if allowed(m,k) then table.insert(list,m) break end
        end
    end
    table.sort(list)
    return list
end
local function scope(m,k)
    if m=="_FramePos" then return "layout" end
    if m=="GUI-Dragonflight" and DFUI.gui.GlobalLook and DFUI.gui.GlobalLook.metadata[k] then return "other" end
    if k and (string.find(string.lower(k),"font") or k=="nameSize" or k=="healthSize" or k=="manaSize") then return "fonts" end
    if m=="Plate" then return "plates" end
    return K.groups[m] or "other"
end
local function snapshot()
    local state=K:State()
    local char=DFUI_PlatesCharacter or {}
    local raw=char.config
    return {profile=DFUI:ProfileSnapshot(),plate=copy(raw or {}),meter=copy(DFUI_MeterDB or {}),
        plateScene=char.selectedScene,plateOverrides=copy(char.sceneOverrides),windowEdits=copy(state.windowEdits or {}),
        selection=copy(state.selection),owned=copy(state.owned or {}),owners=copy(state.owners or {})}
end
local function subset(profile,scopes)
    local data={}
    for m,values in pairs(profile) do
        for k,v in pairs(values) do
            if k~="globalLookOverrides" and allowed(m,k) and (not scopes or scopes[scope(m,k)]) then
                data[m]=data[m] or {}
                data[m][k]=copy(v)
            end
        end
    end
    if DFUI.gui.GlobalLook then DFUI.gui.GlobalLook:MergeOverrides(data,profile,data) end
    return data
end
-- 档案页和预设使用相同的外观白名单。
function K:VisualProfile(profile)
    return subset(profile)
end
local function fields(raw,explicitOnly)
    return subset({Plate=P:PresetFields(raw,explicitOnly)}).Plate
end
local function validWindows(t)
    if type(t)~="table" then return false end
    for i,v in pairs(t) do
        if type(i)~="number" or i<1 or i>3 or i~=math.floor(i) or (i>1 and not t[i-1])
            or type(v)~="table" or not same(v,DFUI.Meter:Config(i,v))
            or math.abs(v.x)>10000 or math.abs(v.y)>10000 then return false end
    end
    return true
end
local function validChoice(s)
    return type(s)=="table" and has(K.layouts,s.layout) and has(K.roles,s.role)
        and has(K.scenes,s.scene) and has(K.classes,s.class)
        and (s.classHints==nil or s.classHints==false or has(K.classes,s.classHints))
end
local function choice(t)
    if validChoice(t) then return {layout=t.layout,role=t.role,scene=t.scene,class=t.class,classHints=t.classHints} end
end
function K:Export(scopes,source)
    local s=source or snapshot()
    local extra={selection=choice(s.selection)}
    if extra.selection and scopes and not scopes.combat then extra.selection.classHints=nil end
    if not scopes or scopes.plates or scopes.fonts then
        extra.plate=subset({Plate=fields(s.plate)},scopes).Plate
    end
    if not scopes or scopes.meter then
        extra.meter={}
        for i=1,3 do
            if s.meter[i] then table.insert(extra.meter,DFUI.Meter:Config(i,s.meter[i])) end
        end
    end
    local data=subset(s.profile,scopes)
    if not next(data) then return end
    return DFUI:PackPreset(data,extra)
end
local function decode(code)
    local profile,extra,info=DFUI:UnpackPreset(code)
    if not profile then return end
    extra=extra or {}
    for k in pairs(extra) do if k~="selection" and k~="plate" and k~="meter" then return end end
    if extra.selection~=nil and not validChoice(extra.selection) then return end
    if extra.meter~=nil and not validWindows(extra.meter) then return end
    if extra.plate~=nil then
        if type(extra.plate)~="table" or not P:PresetConfig({},extra.plate) then return end
        for k in pairs(extra.plate) do if not allowed("Plate",k) then return end end
    end
    local data=subset(profile)
    if not next(data) then return end
    for m,t in pairs(profile) do
        for k in pairs(t) do
            if not allowed(m,k) then info.skipped=info.skipped+1 end
        end
    end
    return {profile=data,fields=extra.plate,meter=extra.meter,selection=choice(extra.selection),info=info}
end
function K:Import(code)
    local ok,data=pcall(decode,code)
    if ok and data then return data end
    return nil,L("分享码无效、过期或不完整")
end
function K:Save(name,plan)
    if type(name)~="string" or not string.find(name,"%S") or string.find(name,"[|%c]") or string.len(name)>48 then
        return nil,L("名称须为 1–48 字节")
    end
    local library=DFUI_CUR_PROFILE.__recipes or {}
    if library[name] then return nil,L("名称已存在") end
    local count=0
    for _ in pairs(library) do count=count+1 end
    if count>=10 then return nil,L("最多保存 10 套") end
    local code=self:Export(plan and plan.options.scopes,plan and plan.after)
    if not code or not self:Import(code) then return nil,L("没有可分享的配置") end
    library[name]=code
    DFUI_CUR_PROFILE.__recipes=library
    return true
end
local function merge(dst,src)
    for m,items in pairs(src) do
        if type(items)=="table" then
            dst[m]=dst[m] or {}
            for k,v in pairs(items) do dst[m][k]=copy(v) end
        end
    end
end
local function baseLayer(o)
    local data={}
    if o.base then
        if o.layout=="expedition" and DFUI.expedition then
            data=subset(DFUI.expedition.profile)
            data.Plate=fields(DFUI.expedition.plates,true)
        else
            local defaults=DFUI:ImportCandidate({},true)
            for m in pairs(K.groups) do
                if defaults[m] then data[m]=defaults[m] end
            end
            data._FramePos=copy(DFUI.defaultFramePos)
            for _,part in ipairs(D.dragonflight) do merge(data,{Plate=part}) end
            if o.layout=="compact" then merge(data,K.compact) end
        end
    end
    if o.theme then
        local dark,light=DFUI.profiles.darkMode,DFUI.profiles.lightMode
        for m,items in pairs(dark) do
            for k,v in pairs(items) do
                if light[m] and light[m][k]~=nil and not same(v,light[m][k]) and allowed(m,k) then
                    data[m]=data[m] or {}
                    data[m][k]=v
                    if o.theme=="light" then data[m][k]=light[m][k] end
                end
            end
        end
    end
    return data
end
local function layers(o)
    local result={}
    if not o.skip.class then merge(result,K.classLayer[o.class]) end
    local role,scene=K.roleLayer[o.role],K.sceneLayer[o.scene]
    if not o.skip.role then
        merge(result,{TargetCast={enabled=true,showBar=true},Nameplates={enabled=true,renderMode="full"},
            Raid={enabled=true},Plate={castbar=true,importantCasts=true},Meter={enabled=true}})
        merge(result,{Plate=D.scenes[K.roleScene[o.role]]})
        merge(result,role)
        if o.role=="healer" or o.role=="tank" or o.role=="pvp" then
            merge(result,{Auras={enabled=true,playerDebuffs=true,playerShowDebuffTimer=true,playerAuraSize=24}})
        end
        result.mode,result.threat=role.mode,role.threat
    end
    if not o.skip.scene then
        merge(result,scene)
        if scene.threat~=nil then result.threat=scene.threat end
    end
    -- Optional per-application choice. Existing selections and imported
    -- profiles use their usual layers. The normal scope and manual guards apply.
    if not o.skip.class and (o.class=="ROGUE" or o.class=="DRUID")
        and (o.comboDisplay=="center" or o.comboDisplay=="plate" or o.comboDisplay=="hints") then
        merge(result,{ComboPoints={enabled=o.comboDisplay=="center"},Plate={comboPoints=o.comboDisplay=="plate"}})
    end
    return result
end
local function available(e,m,k)
    if m=="Raid" and e.raid or (m=="Nameplates" or m=="Plate") and e.plates
        or m=="Bags" and e.bag then return false end
    if m=="Plate" and D.keys[k] and D:RequiresEnhanced(D.keys[k]) and not e.enhanced then return false end
    return true
end
local function setWindows(a,o,layer)
    local t=a.meter
    local expedition=o.base and o.layout=="expedition" and DFUI.expedition
    if expedition and o.scopes.layout then
        -- a is the independent preview. Apply only the specified appearance
        -- fields, without rebuilding the character's other windows.
        for i,patch in ipairs(expedition.meter) do
            if t[i] then
                for key,v in pairs(patch) do t[i][key]=v end
            else
                t[i]=DFUI.Meter:Config(i,patch)
            end
        end
    end
    if not t[1] then t[1]=DFUI.Meter:Config(1) end
    local threat
    for i,w in ipairs(t) do if w.mode=="threat" then threat=i end end
    if layer.mode then
        if threat==1 then threat=nil end
        t[1].mode=layer.mode
    end
    if layer.threat and not threat and table.getn(t)<3 then
        local n=table.getn(t)+1
        t[n]=DFUI.Meter:Config(n)
        t[n].mode="threat"
    end
    for i,w in ipairs(t) do
        if w.mode=="threat" and layer.threat==false then w.visibility=4
        elseif w.mode=="threat" and layer.threat then w.visibility=3
        elseif i==1 and layer.mode and w.visibility==4 and not (expedition and o.preserve) then w.visibility=1 end
    end
    a.meter=t
end
local function ownership(a,o,e)
    local owner=o.owners
    local db=a.profile
    for m,enabled in pairs(o.switches) do
        if o.scopes[K.groups[m]] and db[m] and db[m].enabled~=nil then db[m].enabled=enabled end
    end
    if owner.meter~=nil and (o.scopes.meter or o.compatOnly) then
        db.Meter.enabled=owner.meter
        if owner.meter and a.meter[1] and a.meter[1].visibility==4 then a.meter[1].visibility=1 end
        a.owners.meter=owner.meter
    elseif o.switches.Meter~=nil and o.scopes.meter then
        a.owners.meter=o.switches.Meter
    end
    for name,m in pairs({plates="Nameplates",bags="Bags",raid="Raid"}) do
        if owner[name]~=nil and (o.scopes[name] or o.compatOnly) then
            db[m].enabled=owner[name]
            a.owners[name]=owner[name]
        elseif o.switches[m]~=nil and o.scopes[K.groups[m]] then
            a.owners[name]=o.switches[m]
        elseif a.owners[name]==false and not DFUI.tempDB[m].enabled then
            db[m].enabled=false
        end
    end
    if owner.clique~=nil and (o.scopes.raid or o.compatOnly) and e.clique and not e.raid then db.Raid.clique=owner.clique end
    if owner.quest~=nil and (o.scopes.other or o.compatOnly) and e.quest then db.Assist.linkPfQuest=owner.quest end
    for _,k in ipairs(K.automatic) do
        local v=o.auto[k]
        if v~=nil then
            if k=="autoloot" then
                db.Loot.autoloot=v
                db.SuperWoW.autoloot=v and e.loot or false
                db.SuperWoW.shiftloot=false
                if v then db.Loot.enabled=true end
            else
                db.Assist[k]=v
                db.Assist.assistMigrated=true
            end
        end
    end
end

-- On a role change, remove only the previous layer's own values. Manual
-- changes become sticky until the user explicitly requests replacement.
local function compose(before,o,e,source)
    local a=copy(before)
    if o.compatOnly then ownership(a,o,e) return a end
    local base,layer={},{}
    if source then
        base=copy(source.profile)
        base.Plate=source.fields
        if source.selection then
            a.selection=copy(source.selection)
            if not o.scopes.layout and before.selection then a.selection.layout=before.selection.layout end
        end
    else
        base=baseLayer(o)
        layer=layers(o)
        a.selection=choice(o)
        if not o.base or not o.scopes.layout then
            a.selection.layout=before.selection and before.selection.layout or
                DFUI.expedition and e.profile==DFUI.expedition.name and "expedition" or "classic"
        end
        if o.skip.role then a.selection=copy(before.selection) end
    end
    if not (o.scopes.raid or o.scopes.plates or o.scopes.meter or o.scopes.combat or o.scopes.units or o.scopes.bars) then
        a.selection=copy(before.selection)
    end
    if a.selection then
        if not o.scopes.combat or (source and (not source.selection or source.selection.classHints==nil)) then
            a.selection.classHints=before.selection and before.selection.classHints
        elseif not source and not o.skip.role then
            a.selection.classHints=not o.skip.class and o.class or false
        end
    end
    local raw=P:PresetFields(before.plate)
    local updates={}
    local function selected(m,k)
        return o.scopes[scope(m,k)] and allowed(m,k) and available(e,m,k)
    end
    local function value(m,k)
        if m=="Plate" then
            if updates[k]~=nil then return updates[k] end
            return raw[k]
        end
        return a.profile[m][k]
    end
    local function write(m,k,v)
        if m=="Plate" then updates[k]=copy(v) else a.profile[m][k]=copy(v) end
    end
    for m,changes in pairs(a.owned) do
        for k,prior in pairs(changes) do
            local replaces=(not source and not o.skip.role) or (base[m] and base[m][k]~=nil)
            if selected(m,k) and replaces then
                if o.preserve and (prior.manual or not same(value(m,k),prior.applied)) then
                    changes[k]={manual=true}
                else
                    if not prior.manual then write(m,k,prior.old) end
                    changes[k]=nil
                end
            end
        end
    end
    local look=source and DFUI.gui.GlobalLook
    local included=look and {}
    for i,patch in ipairs({base,layer}) do
        for m,items in pairs(patch) do
            if type(items)=="table" then
                local changes=a.owned[m] or {}
                for k,v in pairs(items) do
                    if k~="globalLookOverrides" and selected(m,k) and not (changes[k] and changes[k].manual) then
                        if i==2 then
                            a.owned[m]=changes
                            changes[k]={old=copy(value(m,k)),applied=copy(v)}
                        end
                        write(m,k,v)
                        if look and look.members[m.."."..k] then
                            included[m]=included[m] or {}
                            included[m][k]=true
                        end
                    end
                end
            end
        end
    end
    if look then look:MergeOverrides(a.profile,base,included) end
    if next(updates) then
        a.plate=P:PresetConfig(before.plate,updates)
        if not a.plate then return nil,L("请先修复姓名板配置") end
        if not same(a.plate,before.plate) then a.plateScene,a.plateOverrides=nil,nil end
    end
    local windows=o.scopes.meter and (source and source.meter or not source and (not o.skip.role or o.base))
    if windows then
        if source then
            a.meter=copy(source.meter)
            if not o.scopes.layout then
                for i,c in ipairs(a.meter) do
                    local old=before.meter[i] or DFUI.Meter:Config(i)
                    c.x,c.y,c.hudScale=old.x,old.y,old.hudScale
                end
            end
        else
            setWindows(a,o,layer)
        end
        for i,w in ipairs(a.meter) do
            local old=before.meter[i]
            local edits=a.windowEdits[i] or {}
            for _,k in ipairs({"mode","visibility"}) do
                local prev=edits[k]
                if old and o.preserve and prev and (prev.manual or old[k]~=prev.applied) then
                    w[k]=old[k]
                    edits[k]={manual=true}
                else edits[k]={applied=w[k]} end
            end
            a.windowEdits[i]=edits
        end
        if not o.scopes.fonts then
            for i,w in ipairs(a.meter) do
                local old=before.meter[i] or DFUI.Meter:Config(i)
                w.font,w.titleSize,w.titleFont=old.font,old.titleSize,old.titleFont
            end
        end
    end
    -- A legacy profile may request the module without carrying any windows.
    if (windows or o.scopes.meter and base.Meter) and o.owners.meter==nil
        and ((a.owners.meter==false and not before.profile.Meter.enabled) or e.meter and a.owners.meter~=true) then
        a.profile.Meter.enabled=false
    end
    ownership(a,o,e)
    return a
end
local function reset(before,group,module)
    local after=copy(before)
    local defaults=DFUI:ImportCandidate({},true)
    defaults._FramePos=DFUI.defaultFramePos
    local selected=subset(defaults,{[group]=true})
    if module then selected=subset({[module]=defaults[module]}) end
    local look=DFUI.gui.GlobalLook
    if look then
        look:MergeOverrides(after.profile,defaults,selected)
        if module=="GUI-Dragonflight" or not module and group=="other" then
            for key,kind in pairs(look.metadata) do
                if kind~="overrides" then after.profile["GUI-Dragonflight"][key]=nil end
            end
        end
    end
    for m,t in pairs(selected) do
        for k,v in pairs(t) do
            after.profile[m][k]=v
            if after.owned[m] then after.owned[m][k]=nil end
        end
    end
    if group=="combat" and not module and after.selection then after.selection.classHints=false end
    if group=="layout" then after.profile._FramePos=copy(DFUI.defaultFramePos) end
    if group=="meter" then after.meter={DFUI.Meter:Config(1)} after.windowEdits={} end
    if group=="plates" then
        local example=P:ScenePreview("dragonflight",nil,nil,true)
        after.plate=P:PresetConfig(before.plate,fields(example and example.source or {}))
        after.owned.Plate=nil
        after.plateScene,after.plateOverrides="dragonflight",nil
    end
    return after
end
local function differences(a,b)
    local rows={}
    local function add(m,k,v,w)
        if not same(v,w) then table.insert(rows,{m=m,k=k,old=v,new=w}) end
    end
    local function compare(m,s,t)
        s,t=s or {},t or {}
        for k,v in pairs(t) do add(m,k,s[k],v) end
        for k,v in pairs(s) do if t[k]==nil then add(m,k,v,nil) end end
    end
    for m,items in pairs(b.profile) do compare(m,a.profile[m],items) end
    compare("Plate",P:PresetFields(a.plate),P:PresetFields(b.plate))
    for i=1,3 do compare("Meter"..i,a.meter[i],b.meter[i]) end
    compare("Plan",a.selection,b.selection)
    compare("Owner",a.owners,b.owners)
    table.sort(rows,function(x,y) if x.m==y.m then return x.k<y.k end return x.m<y.m end)
    return rows
end
local function busy()
    local c=DFUI_PlatesCharacter
    local w=DFUI.gui.Workspace
    local card=DFUI.gui.Settings.raidCard
    if (c and (c.pendingStyle or c.pendingScene)) or w.draft or w.review or (card and card.draft)
        or DFUI.Interaction and DFUI.Interaction.mode or DFUI.Meter.editing then
        return L("请先完成编辑或取消待重载计划")
    end
end
function K:Preview(options)
    local o=copy(options)
    local blocked=busy()
    if blocked then return nil,blocked end
    local e,before=self:Environment(),snapshot()
    local after,err,info
    local state=self:State()
    if o.restore then
        if o.restore=="last" or o.restore=="install" then after=copy(state[o.restore]) end
        if not after then return nil,L("当前档案暂无此记录") end
        local previous=after.profile["GUI-Dragonflight"] or {}
        after.profile=DFUI:ImportCandidate(after.profile,false)
        -- An older snapshot may predate the first global edit. Restoring it
        -- must also restore absence, so its legacy inference remains intact.
        if DFUI.gui.GlobalLook then
            for key in pairs(DFUI.gui.GlobalLook.metadata) do
                if previous[key]==nil then after.profile["GUI-Dragonflight"][key]=nil end
            end
        end
        after.profile._FramePos=copy(state[o.restore].profile._FramePos)
    elseif o.reset then
        if not has(self.scopes,o.reset) then return nil,L("无效设置") end
        if o.module and ((self.groups[o.module] or "other")~=o.reset or not has(self:ResetModules(),o.module)) then
            return nil,L("无效设置")
        end
        after=reset(before,o.reset,o.module)
    else
        if not validChoice(o) then return nil,L("请核对职业与职责") end
        local source
        if o.code then
            source,err=self:Import(o.code)
            if not source then return nil,err end
            info=source.info
        end
        after,err=compose(before,o,e,source)
    end
    if not after or not after.plate then return nil,err or L("无效设置") end
    local selected
    for _,id in ipairs(self.scopes) do if o.scopes[id] then selected=true break end end
    if not selected and not o.restore and not o.reset and not o.compatOnly and not next(o.owners) and not next(o.auto) then
        return nil,L("请选择应用范围")
    end
    local destination=e.profile
    if o.fork then
        destination=nextName()
        if not destination then return nil,L("档案已满") end
    end
    return {env=e,options=o,before=before,after=after,info=info,character=UnitName("player"),canFork=nextName()~=nil,
        destination=destination,rows=differences(before,after)}
end
local function shallow(t)
    local c={}
    for k,v in pairs(t or {}) do c[k]=v end
    return c
end
function K:Commit(plan)
    if self.committing or not plan or not plan.character or plan.character~=DFUI.profileCharacter
        or UnitName("player")~=plan.character then return nil,L("角色已变更") end
    if not plan.options.first and not plan.rows[1] then return nil,L("没有需要应用的修改") end
    if UnitAffectingCombat and UnitAffectingCombat("player") then return nil,L("战斗中不能应用") end
    local check,err=self:Preview(plan.options)
    if not check or not same(check,plan) then
        return nil,err or L("设置或接管状态已变化，请重新预览")
    end
    local profiles,cur,layout,db=DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_FRAMEPOS,DFUI.tempDB
    local pm,tm,ts,generation=DFUI_NameplateMigration,DFUI_TweaksMigration,N.state,D.generation
    local plates,meter=DFUI_PlatesCharacter,DFUI_MeterDB
    local name,source=plan.destination,plan.env.profile
    local a,o=plan.after,plan.options
    local function commit()
        DFUI_PROFILES,DFUI_CUR_PROFILE=shallow(profiles),shallow(cur)
        DFUI_NameplateMigration,DFUI_TweaksMigration=shallow(pm),shallow(tm)
        DFUI_CUR_PROFILE.__layouts=shallow(cur.__layouts)
        DFUI_CUR_PROFILE.__presets=shallow(cur.__presets)
        if o.fork then
            if DFUI:SaveTempDB()==false or not DFUI:CreateProfile(name) then return false end
            DFUI:SetProfileLayout(name,DFUI:ProfileLayout(source))
            local slot=cur.__expeditionWindows
            if type(slot)=="table" and slot.active then
                DFUI_CUR_PROFILE.__expeditionWindows={plates=plates,meter=meter}
            end
        end
        DFUI_CUR_PROFILE[plan.character]=name
        DFUI_NameplateMigration[name]=copy(DFUI_NameplateMigration[name])
        DFUI_TweaksMigration[name]=copy(DFUI_TweaksMigration[name] or {native=true})
        N.state=DFUI_TweaksMigration[name]
        if not DFUI:CopyProfile(nil,a.profile,true,true) then return false end
        for _,row in ipairs(plan.rows) do
            if DFUI.defaults[row.m] then
                N:Edited(row.m,row.k)
                D:Edited(row.m,row.k)
            end
        end
        if not same(a.plate,plan.before.plate) or o.fork or a.plateScene~=plan.before.plateScene
            or not same(a.plateOverrides,plan.before.plateOverrides) then
            DFUI_PlatesCharacter=shallow(plates)
            DFUI_PlatesCharacter.config=copy(a.plate)
            DFUI_PlatesCharacter.selectedScene=a.plateScene
            DFUI_PlatesCharacter.sceneOverrides=copy(a.plateOverrides)
        end
        DFUI_MeterDB=copy(a.meter)
        local state=shallow(self:State(name))
        state.selection,state.owned,state.owners=copy(a.selection),copy(a.owned),copy(a.owners)
        state.windowEdits=copy(a.windowEdits)
        state.last=copy(plan.before)
        if not (o.compatOnly or o.reset or o.restore or state.install) then state.install=copy(a) end
        if o.fork then state.personal=true end
        DFUI_CUR_PROFILE.__presets[name]=state
        if o.first and DFUI_CUR_PROFILE.__simple==nil then DFUI_CUR_PROFILE.__simple=true end
        DFUI_CUR_PROFILE.__setupPending=nil
        DFUI_CUR_PROFILE[plan.character.."_firstRun"]=true
        if DFUI:SaveTempDB()==false then return false end
        if ReloadUI()==false then return false end
        return true
    end
    self.committing=true
    local ok,result=pcall(commit)
    self.committing=nil
    if ok and result then return true end
    DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_FRAMEPOS,DFUI.tempDB=profiles,cur,layout,db
    DFUI_NameplateMigration,DFUI_TweaksMigration,N.state=pm,tm,ts
    D.generation=generation
    DFUI_PlatesCharacter,DFUI_MeterDB=plates,meter
    if DFUI.Assist then DFUI.Assist.db=db.Assist end
    return nil,L("应用失败，已回退")
end
