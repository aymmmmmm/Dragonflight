-- Per-character, typed full-mode settings. Only the import boundary knows the
-- old field paths. Rendering and editing never access another addon's tables.
local P,D,N,L={fields={}},DFUI.PlateSettings,DFUI.Tweaks,DFUI_Libs.libnameplate
DFUI.Plates=P
local function store(root,r,create)
    local n=table.getn(r.parts)
    for i=1,n-1 do
        local k=r.parts[i]
        if type(root[k])~="table" then
            if not create then return nil,nil,root[k]~=nil end
            root[k]={}
        end
        root=root[k]
    end
    return root,r.parts[n]
end
local function encode(d,v,a)
    if d.kind=="boolean" then return v and "1" or "0" end
    if d.kind=="color" then return table.concat({v[1],v[2],v[3],a or 1},",") end
    if d.kind=="choice" and v=="show" then return "1" elseif d.kind=="choice" and v=="hide" then return "0" end
    return tostring(v)
end
local nativeTimer
for _,d in ipairs(D.fields) do
    if d.source or D.extensions[d.key] then
        local r={def=d,path=d.source or "dfui."..d.key,parts={}}
        for part in string.gfind(r.path,"[^.]+") do table.insert(r.parts,part) end
        r.default=encode(d,d.default,1)
        if d.key=="showHostile" then r.default="1" elseif d.key=="showFriendly" then r.default="0" end
        table.insert(P.fields,r)
        if d.key=="blizzardText" then nativeTimer=r end
    end
end
function P:InheritNativeTimer(source)
    local t,k,broken=store(source,nativeTimer)
    return not broken and (not t or t[k]==nil)
end
local function decode(d,raw,src)
    if d.kind=="choice" and D:Valid(d,raw) then return raw end
    local v,a,note=D.DecodeLegacy(d,raw,src)
    if note=="fallback" or not D:Valid(d,v) then return end
    if d.kind=="color" and not D:Valid(D.keys[d.key.."Alpha"],a) then return end
    return v,a
end
local function assign(state,r,v,a)
    local d=r.def
    state.config[d.key]=v
    if a then state.config[d.key.."Alpha"]=a end
    local t,k=store(state.values,r,true)
    t[k]=encode(d,v,a)
    return t[k]
end
function P:Read(source)
    local state={values={},repaired={},config={enabled=true,renderMode="full",classColor=true,matchScale=true},invalid=0}
    local flags=type(source.dfui)=="table" and source.dfui or {}
    local inherited=type(source.appearance)=="table" and source.appearance.border
    local src={border=type(inherited)=="table" and inherited.default or nil}
    for _,r in ipairs(self.fields) do
        local t,k,broken=store(source,r)
        local raw
        if t then raw=t[k] end
        -- Sharing changes the style, not the visibility of ordinary buttons.
        -- Respect explicit "0" and never opt third-party buttons in.
        if r==nativeTimer and flags.useSharedTimers=="1" and self:InheritNativeTimer(source) then raw="1" end
        local v,a=decode(r.def,raw,src)
        if v==nil then
            if raw~=nil or broken then
                state.invalid=state.invalid+1
                state.repaired[r]=true
                state.firstInvalid=state.firstInvalid or r
            end
            v,a=decode(r.def,r.default,{})
        end
        assign(state,r,v,a)
    end
    -- Older full-mode profiles opted into these timers before a separate master existed.
    if flags.useSharedTimers==nil and (state.config.foreignText or state.config.blizzardText) then
        state.config.useSharedTimers=true
        state.values.dfui.useSharedTimers="1"
    end
    return state
end
-- The installer uses the same typed fields as the full editor. Only write
-- the requested delta, preserving unsupported keys and saved alpha values.
function P:PresetFields(source,explicitOnly)
    local state=self:Read(source)
    local values={}
    for _,r in ipairs(self.fields) do
        -- A layout supplies a patch. Decoder defaults for absent fields
        -- must not replace the player's language, input or filter settings.
        local include=true
        if explicitOnly then
            local t,key=store(source,r)
            include=t and t[key]~=nil
        end
        if include then
            local k=r.def.key
            values[k]=state.config[k]
            if r.def.kind=="color" then values[k.."Alpha"]=state.config[k.."Alpha"] end
        end
    end
    return values
end
function P:PresetConfig(source,patch)
    local current=self:PresetFields(source)
    local result=N.Clone(source)
    for k,v in pairs(patch) do
        if current[k]==nil or not D.keys[k] or not D:Valid(D.keys[k],v) then return end
        current[k]=v
    end
    for _,r in ipairs(self.fields) do
        local k=r.def.key
        if patch[k]~=nil or (r.def.kind=="color" and patch[k.."Alpha"]~=nil) then
            local t,name=store(result,r,true)
            t[name]=encode(r.def,current[k],current[k.."Alpha"])
        end
    end
    if self:Read(result).firstInvalid then return end
    return result
end

-- Build from the raw character table, so unselected and unknown keys survive.
-- Revalidate both the character and its snapshot at confirmation time.
local function same(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function profileName()
    return DFUI_CUR_PROFILE and DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
local sceneKeys={}
for _,extra in pairs(D.scenes) do
    for key in pairs(extra) do sceneKeys[key]=true end
end

-- Old characters have no preset ID. Recognize a unique role signature once,
-- independently of layout and dimensions. Never apply defaults to migrate it.
local function savedScene(id,c)
    if id and D.scenes[id] then return id end
    local found
    for _,name in ipairs(D.sceneOrder) do
        local extra=D.scenes[name]
        local matches=next(extra)
        for key,value in pairs(extra) do
            if c[key]~=value then matches=nil break end
        end
        if matches then
            if found then return "dragonflight" end
            found=name
        end
    end
    return found or "dragonflight"
end

function P:SceneIndex()
    local id=self.active and self.active.scene
    for i,name in ipairs(D.sceneOrder) do if name==id then return i end end
    return 1
end

-- Legacy saves have only a one-step undo. Accept it as evidence only if
-- replaying a complete preset reproduces the entire raw character config.
local function sceneOverrides(self,char)
    if type(char.sceneOverrides)=="table" then return char.sceneOverrides end
    if type(char.previous)~="table" then return {} end
    local before=self:Read(char.previous)
    if before.invalid>0 then return {} end
    for _,name in ipairs(D.sceneOrder) do
        local extra=D.scenes[name]
        local candidate=N.Clone(char.previous)
        local changes={}
        for _,r in ipairs(self.fields) do
            local key=r.def.key
            local value=extra[key]
            if value==nil then
                for _,group in ipairs(D.dragonflight) do
                    if group[key]~=nil then value=group[key] break end
                end
            end
            if value~=nil and (key~="raidY" or before.config[key]==r.def.default) then
                local t,k=store(before.values,r)
                local raw=encode(r.def,value,1)
                if t[k]~=raw then
                    local dest,index=store(candidate,r,true)
                    dest[index]=raw
                    if extra[key]~=nil then changes[key]={old=t[k],applied=raw} end
                end
            end
        end
        if same(candidate,char.config) then return changes end
    end
    return {}
end
local function preview(self,scene,groups,excluded,example,appearance)
    local extra=D.scenes[scene]
    if not extra then return nil,"invalid" end
    local char=DFUI_PlatesCharacter
    if not example and (not self.active or not char or L:Mode()~="full" or type(char.config)~="table") then
        return nil,"inactive"
    end
    local base=example and {} or char.config
    local current=self:Read(base)
    if current.firstInvalid then return nil,"invalid",current.firstInvalid end
    local plan={scene=scene,example=example,owner=char,state=self.active,profile=profileName(),
        before=N.Clone(base),source=N.Clone(base),original=current.config,rows={},choices={},
        groups=N.Clone(groups or {true,true,true,true}),excluded=N.Clone(excluded or {})}
    local options=N.Clone(extra)
    local overrides=example and {} or sceneOverrides(self,char)
    plan.overrides={}
    for _,r in ipairs(self.fields) do
        local key=r.def.key
        local saved=overrides[key]
        if sceneKeys[key] and type(saved)=="table" and type(saved.old)=="string" then
            local t,k=store(current.values,r)
            local old=decode(r.def,saved.old,{})
            if old~=nil and saved.applied==t[k] then
                plan.overrides[key]=saved
                if options[key]==nil then options[key]=old end
            end
        end
    end
    -- Appearance defaults are for initial setup and explicit classic previews only.
    -- Role changes touch group four, including the preceding role's saved values.
    local first=(example or appearance) and 1 or 4
    local last=appearance and 3 or 4
    if appearance then
        plan.appearance=true
        plan.overrides=N.Clone(overrides)
    end
    for _,r in ipairs(self.fields) do
        for i=first,last do
            local defaults=i==4 and options or D.dragonflight[i]
            local value=defaults[r.def.key]
            if r.def.key=="raidY" and current.config.raidY~=r.def.default then value=nil end
            if value~=nil then
                local raw=encode(r.def,value,1)
                local t,k=store(current.values,r)
                if t[k]~=raw then
                    local row={field=r,old=t[k],value=raw,group=i,
                        selected=plan.groups[i] and not plan.excluded[r.path] or false}
                    table.insert(plan.choices,row)
                    if row.selected then
                        local dest,key=store(plan.source,r,true)
                        dest[key]=raw
                        if i==4 then
                            local id=r.def.key
                            local prior=plan.overrides[id]
                            local old=prior and prior.old or t[k]
                            plan.overrides[id]=old~=raw and {old=old,applied=raw} or nil
                        end
                        table.insert(plan.rows,row)
                    end
                end
            end
        end
    end
    local result=self:Read(plan.source)
    if result.invalid>0 then return nil,"invalid" end
    plan.config=result.config
    if not example and not appearance and plan.groups[4] and not plan.rows[1] and self.active.scene~=scene then
        plan.roleOnly=true
    end
    return plan
end
function P:ScenePreview(scene,groups,excluded,example,edits)
    local plan,reason,field=preview(self,scene,groups,excluded,example)
    if not plan or not edits then return plan,reason,field end
    -- Replay only typed editor fields. A draft is never written to the character
    -- just to browse roles. Explicit edits win over matching role defaults.
    if example or type(edits)~="table" then return nil,"invalid" end
    local applied={}
    for _,r in ipairs(self.fields) do
        local raw=edits[r.path]
        if raw~=nil then
            if type(raw)~="string" or decode(r.def,raw,{})==nil then return nil,"invalid",r end
            local dest,key=store(plan.source,r,true)
            dest[key]=raw
            applied[r.path]=raw
            plan.overrides[r.def.key]=nil
        end
    end
    if not same(applied,edits) then return nil,"invalid" end
    local combined=self:StylePlan(plan.source,nil,scene,plan.overrides)
    if not combined then return nil,"invalid" end
    combined.groups,combined.excluded,combined.edits=plan.groups,plan.excluded,applied
    return combined
end
function P:SceneBound(plan)
    return plan and not plan.example and plan.owner==DFUI_PlatesCharacter and self.active
        and plan.state==self.active and plan.profile==profileName() and L:Mode()=="full"
end
function P:SceneCurrent(plan)
    return self:SceneBound(plan) and same(plan.before,DFUI_PlatesCharacter.config)
end
-- Plans keep runtime identity in memory. Only the validated data is serialized.
local function character()
    return UnitName("player").."@"..(GetRealmName and GetRealmName() or "")
end
local function snapshot(self,label,count)
    local c=DFUI_PlatesCharacter
    return {version=2,player=character(),profile=profileName(),stamp=time and time(),label=label,count=count,
        config=N.Clone(c.config),scene=c.selectedScene,overrides=N.Clone(sceneOverrides(self,c))}
end
local function remember(self,label,count)
    local c=DFUI_PlatesCharacter
    local entry=snapshot(self,label,count)
    if not c.initialStyle then c.initialStyle=N.Clone(entry) end
    local list=type(c.styleHistory)=="table" and c.styleHistory or {}
    if not list[1] and type(c.previous)=="table" and not same(c.previous,c.config)
        and not self:Read(c.previous).firstInvalid then
        list[1]={version=1,player=character(),profile=profileName(),label="旧版上一次",
            config=N.Clone(c.previous),scene=c.previousScene,overrides=N.Clone(c.previousOverrides or {})}
    end
    table.insert(list,1,entry)
    while table.getn(list)>10 do table.remove(list) end
    c.styleHistory=list
end
function P:StylePlan(source,label,scene,overrides)
    local c=DFUI_PlatesCharacter
    if not self.active or L:Mode()~="full" or type(source)~="table" or not c or type(c.config)~="table" then return end
    local result=self:Read(source)
    if result.firstInvalid then return nil,result.firstInvalid end
    local plan={owner=c,state=self.active,profile=profileName(),before=N.Clone(c.config),source=N.Clone(source),
        config=result.config,values=result.values,label=label,rows={},scene=scene,overrides=N.Clone(overrides or {})}
    for _,r in ipairs(self.fields) do
        local a,k=store(self.active.values,r)
        local b=store(result.values,r)
        if a[k]~=b[k] or self.active.repaired[r] then
            table.insert(plan.rows,{field=r,old=a[k],value=b[k]})
        end
    end
    -- An explicit role can change even when all of its values were set by hand.
    -- Keep this distinction in the pending review and in history restores.
    if not plan.rows[1] and scene and D.scenes[scene] and scene~=self.active.scene and same(source,c.config) then
        plan.roleOnly=true
    end
    return plan
end
function P:DraftEdit(plan,r,raw)
    local c=DFUI_PlatesCharacter
    if plan and not self:SceneCurrent(plan) then return nil,"配置已变化，请放弃草稿后重试" end
    local v,a=decode(r.def,raw,{})
    if v==nil then return end
    local copy=N.Clone(plan and plan.source or c.config)
    local t,k=store(copy,r,true)
    local old=store(self.active.values,r)
    local value=encode(r.def,v,a)
    if value==old[k] and not self.active.repaired[r] and not (r.def.key=="blizzardText" and plan
        and plan.config.useSharedTimers~=self.active.config.useSharedTimers) then
        local before=store(c.config,r)
        t[k]=before and before[k]
    else t[k]=value end
    if r.def.key=="foreignText" or r.def.key=="blizzardText" then
        copy.dfui=copy.dfui or {}
        copy.dfui.useSharedTimers=plan and plan.values.dfui.useSharedTimers or self.active.values.dfui.useSharedTimers
    end
    local draft=self:StylePlan(copy,"手动调整",self.active.scene,sceneOverrides(self,c))
    if draft then
        for _,row in ipairs(draft.rows) do draft.overrides[row.field.def.key]=nil end
    end
    return draft
end
function P:DefaultStyle()
    local c=DFUI_PlatesCharacter
    local copy=N.Clone(c.config)
    for _,r in ipairs(self.fields) do
        local t,k=store(copy,r,true)
        t[k]=r.record and r.record.default or r.default
    end
    return self:StylePlan(copy,"恢复默认",c.defaultScene)
end
function P:RestoreStyle(entry)
    if type(entry)~="table" or entry.player~=character() or entry.profile~=profileName() then return end
    return self:StylePlan(entry.config,"恢复记录",entry.scene,entry.overrides)
end
local function recent(plan)
    for _,row in ipairs(plan.rows) do
        if row.field.record then DFUI.gui.Settings:Remember(row.field.record.id) end
    end
end
function P:CommitStyle(plan,later)
    local c=DFUI_PlatesCharacter
    if not self:SceneCurrent(plan) or c.pendingStyle or c.pendingScene or not (plan.rows[1] or plan.roleOnly)
        or self:Read(c.config).firstInvalid or self:Read(plan.source).firstInvalid then return end
    if plan.groups then
        local fresh=self:ScenePreview(plan.scene,plan.groups,plan.excluded,nil,plan.edits)
        if not fresh or fresh.roleOnly~=plan.roleOnly or not same(fresh.source,plan.source) or not same(fresh.overrides,plan.overrides) then return end
    end
    if plan.named and not same(DFUI_PlatesAccount.profiles[plan.named],plan.source) then return end
    if later then
        c.pendingStyle={version=2,player=character(),profile=profileName(),before=N.Clone(c.config),
            config=N.Clone(plan.source),scene=plan.scene,label=plan.label,overrides=N.Clone(plan.overrides),named=plan.named,
            groups=N.Clone(plan.groups),excluded=N.Clone(plan.excluded),edits=N.Clone(plan.edits)}
        return true
    end
    local ok=self:Apply(plan.source,plan.overrides,plan.scene,plan)
    if ok then recent(plan) end
    return ok
end
function P:CancelStyle()
    local c=DFUI_PlatesCharacter
    if c then c.pendingStyle,c.pendingScene,self.sceneUndo=nil,nil,nil end
end
local function acceptPending(self,c)
    local p=c.pendingStyle
    if type(p)~="table" or p.version~=2 or p.player~=character() or p.profile~=profileName()
        or not same(p.before,c.config) or self.active.firstInvalid or c.pendingScene
        or (p.named and not same(DFUI_PlatesAccount.profiles[p.named],p.config)) then return end
    if p.groups then
        if type(p.groups)~="table" or type(p.excluded)~="table" then return end
        local fresh=self:ScenePreview(p.scene,p.groups,p.excluded,nil,p.edits)
        if not fresh or not same(fresh.source,p.config) or not same(fresh.overrides,p.overrides) then return end
        if not fresh.rows[1] and not fresh.roleOnly then return end
    end
    local plan=self:StylePlan(p.config,p.label,p.scene,p.overrides)
    if not plan or not (plan.rows[1] or plan.roleOnly) then return end
    local state=self:Read(plan.source)
    state.scene=savedScene(plan.scene,state.config)
    remember(self,plan.label,table.getn(plan.rows))
    c.previous,c.previousScene,c.previousOverrides=c.config,self.active.scene,sceneOverrides(self,c)
    c.config,c.selectedScene,c.sceneOverrides=plan.source,plan.scene,plan.overrides
    self.active,c.pendingStyle=state,nil
    recent(plan)
end
function P:ApplyScene(plan)
    if not self:SceneCurrent(plan) then return nil,"stale" end
    -- Only commit a fresh reconstruction of the displayed, checked changes.
    local fresh=plan.appearance and self:ClassicPreview(plan.groups) or self:ScenePreview(plan.scene,plan.groups,plan.excluded,nil,plan.edits)
    if not fresh or not same(fresh.source,plan.source) then return nil,"stale" end
    if not fresh.rows[1] and not fresh.roleOnly then return nil,"noChanges" end
    return self:Apply(fresh.source,fresh.overrides,fresh.scene)
end
-- Only the scene ID is saved before reload. Live combat and manual edits
-- continue using the current config until the next full-mode login.
function P:QueueScene(scene)
    local plan,reason=self:ScenePreview(scene)
    if not plan then return nil,reason end
    local char=DFUI_PlatesCharacter
    local nextScene=(plan.rows[1] or self.active.scene~=scene) and scene or nil
    if nextScene~=char.pendingScene then
        self.sceneUndo={owner=char,scene=char.pendingScene}
        char.pendingScene=nextScene
    end
    return true
end
function P:UndoSelection()
    local char=DFUI_PlatesCharacter
    if not char or L:Mode()~="full" then return nil,"inactive" end
    if self.sceneUndo and self.sceneUndo.owner==char then
        char.pendingScene=self.sceneUndo.scene
        self.sceneUndo=nil
        return true
    end
    if char.pendingScene then char.pendingScene=nil return true end
    return self:Apply(char.previous)
end
function P:ClassicPreview(groups)
    return preview(self,self.active and self.active.scene or "dragonflight",groups,nil,false,true)
end
P.ApplyClassic=P.ApplyScene
function P:Edit(r,raw)
    local state=self.active
    if not state or L:Mode()~="full" then return false end
    local w=DFUI.gui.Settings.base and DFUI.gui.Settings.base.workspace
    if w and w.v2 and w.base.mainFrame:IsShown() then
        if not state.firstInvalid then return w:Stage(r,raw) end
        if not state.repaired[r] then
            w:Feedback("请先修复 "..state.firstInvalid.record.title,"error")
            return false
        end
    end
    local v,a=decode(r.def,raw,{})
    if v==nil then return false end
    local s=DFUI.gui.Settings
    local previous=s:Values(r.record)
    local char=DFUI_PlatesCharacter
    -- Capture legacy undo evidence before the first manual edit changes it.
    if char.sceneOverrides==nil and char.previous then char.sceneOverrides=sceneOverrides(self,char) end
    char.selectedScene=state.scene
    local t,k=store(char.config,r,true)
    local oldValue=state.config[r.def.key]
    t[k]=assign(state,r,v,a)
    if r.def.key=="useSharedTimers" then
        -- The legacy editor applies changes directly, without a draft read.
        if self:InheritNativeTimer(char.config) then assign(state,nativeTimer,v) end
    end
    local overrides=DFUI_PlatesCharacter.sceneOverrides
    if type(overrides)=="table" and sceneKeys[r.def.key] and oldValue~=v then overrides[r.def.key]=nil end
    if r.def.key=="foreignText" or r.def.key=="blizzardText" then
        local root=DFUI_PlatesCharacter.config
        if type(root.dfui)~="table" then root.dfui={} end
        root.dfui.useSharedTimers=state.values.dfui.useSharedTimers
    end
    if state.repaired[r] then
        state.repaired[r]=nil
        state.invalid=state.invalid-1
        state.firstInvalid=next(state.repaired)
    end
    if previous~=t[k] then
        s:Remember(r.record.id)
        if s.base and s.base.workspace then s.base.workspace:Changed(r.record,previous,t[k]) end
    end
    if r.def.key=="reloadMarker" then s:RefreshPlateButton() end
    if r.def.key=="castbar" and L.syncCasts then L.syncCasts() end
    if r.def.group==6 and L.refreshTimers then L.refreshTimers() end
    if state.gui then state.gui:Refresh() end
    if s.OnEdit then s:OnEdit("full",r.path) end
    if s.panel and s.panel:IsShown() then s:Refresh(true) end
    return true
end
function P:Apply(source,overrides,scene,plan)
    if type(source)~="table" or not self.active or L:Mode()~="full" then return end
    local char=DFUI_PlatesCharacter
    if not char or type(char.config)~="table" then return end
    local undo=source==char.previous
    if same(source,char.config) and not (scene and scene~=self.active.scene) and not (undo and char.previousScene and char.previousScene~=self.active.scene) then
        return nil,"noChanges"
    end
    local copy=N.Clone(source)
    local state=self:Read(copy)
    local issue=state.firstInvalid or self:Read(char.config).firstInvalid
    if issue then return nil,"invalid",issue end
    remember(self,plan and plan.label or "载入样式",plan and table.getn(plan.rows))
    if undo then
        state.scene=savedScene(char.previousScene,state.config)
        char.previousScene=nil
        char.previous=nil
        char.sceneOverrides,char.previousOverrides=char.previousOverrides,nil
    else
        char.previousScene=self.active.scene
        state.scene=scene or self.active.scene
        char.previousOverrides=sceneOverrides(self,char)
        char.sceneOverrides=overrides or {}
        char.previous=char.config
    end
    char.selectedScene=state.scene
    if plan then char.selectedScene=plan.scene end
    char.config=copy
    state.gui=self.active.gui
    self.active=state
    if L.syncCasts then L.syncCasts() end
    char.pendingScene,self.sceneUndo=nil,nil
    if DFUI.gui.Settings.base and DFUI.gui.Settings.base.workspace then DFUI.gui.Settings.base.workspace:Invalidate() end
    if state.gui then state.gui:Refresh() end
    DFUI.gui.Settings:RefreshPlateButton()
    if L.refreshTimers then L.refreshTimers() end
    DFUI.gui.Settings:OnEdit("full","nameplates.width")
    return true
end
function P:Open()
    if not self.active or L:Mode()~="full" then
        DEFAULT_CHAT_FRAME:AddMessage("DFUI 请启用完整姓名板模式并重载，停用冲突的姓名板插件。")
        return
    end
    local settings=DFUI.gui.Settings
    if not settings.base then return end
    local w=settings.base.workspace
    if w and w.current.name=="完整姓名板" and settings.base.mainFrame:IsShown() and not w.searching then
        w:Open("姓名板")
    elseif settings.detail then settings:LeavePlate() else settings:ShowPlate() end
end
function P:Login()
    if self.active then return end
    local db=DFUI.tempDB.Nameplates
    if not db or not db.enabled or db.renderMode~="full" then return end
    if L:Mode()~="full" and not (ShaguPlates and type(ShaguPlates_config)=="table") then return end
    if type(DFUI_PlatesAccount)~="table" then DFUI_PlatesAccount={} end
    if type(DFUI_PlatesCharacter)~="table" then DFUI_PlatesCharacter={} end
    local acc,char=DFUI_PlatesAccount,DFUI_PlatesCharacter
    -- Copy only on first adoption, without sharing a single nested table.
    if type(char.config)~="table" then
        char.config=ShaguPlates and type(ShaguPlates_config)=="table" and N.Clone(ShaguPlates_config) or {}
    end
    if type(acc.profiles)~="table" then
        acc.profiles=ShaguPlates and type(ShaguPlates_profiles)=="table" and N.Clone(ShaguPlates_profiles) or {}
    end
    if L:Mode()~="full" then return end
    -- Seed an untouched character once, after external ownership and import
    -- checks. Never pass a saved style through ApplyScene or consume its undo.
    local fresh=not next(char.config) and char.previous==nil and char.defaultScene==nil
    local classic
    if fresh or char.defaultScene=="dragonflight" then
        classic=self:ScenePreview("dragonflight",nil,nil,true)
        if fresh and classic then
            char.config=classic.source
            char.defaultScene="dragonflight"
        end
    end
    -- Reset and the differences list follow the character's initial defaults.
    -- Keep the decoder's legacy fallback intact for sparse saved styles.
    for _,field in ipairs(self.fields) do
        if field.record then field.record.default=field.default end
    end
    if classic then
        for _,row in ipairs(classic.rows) do
            if row.field.record then row.field.record.default=row.value end
        end
    end
    self.active=self:Read(char.config)
    self.active.scene=savedScene(char.selectedScene,self.active.config)
    self.sceneUndo=nil
    if char.pendingStyle then
        acceptPending(self,char)
        if char.pendingStyle and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("DFUI 姓名板计划未生效，请在设置中取消并重新核对。") end
    elseif char.pendingScene then
        -- Rebuild against the latest character data. Do not run GUI edit
        -- callbacks during login or overwrite an invalid profile.
        local plan=self:ScenePreview(char.pendingScene)
        if plan then
            if plan.rows[1] or self.active.scene~=plan.scene then
                if plan.rows[1] then remember(self,D:SceneText(plan.scene),table.getn(plan.rows)) end
                char.previousScene=self.active.scene
                char.previousOverrides=sceneOverrides(self,char)
                char.previous,char.config=char.config,plan.source
                char.sceneOverrides=plan.overrides
                self.active=self:Read(char.config)
            end
            self.active.scene=plan.scene
            char.selectedScene=plan.scene
            char.pendingScene=nil
        end
    end
    if L.syncCasts then L.syncCasts() end
    DFUI.gui.Settings:RefreshPlateButton()
    if SlashCmdList and not SlashCmdList.DFUIPLATES then
        for k,v in pairs(_G) do
            if type(k)=="string" and string.find(k,"^SLASH_") and type(v)=="string" and string.lower(v)=="/dfplates" then return end
        end
        SLASH_DFUIPLATES1="/dfplates"
        SlashCmdList.DFUIPLATES=function() P:Open() end
    end
end
N:Login(function()
    -- Also remember an inactive renderer when both Ui and Nameplates are off.
    L:RememberLogin()
    P:Login()
end)
