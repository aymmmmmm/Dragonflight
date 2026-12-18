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
for _,d in ipairs(D.fields) do
    if d.source or D.extensions[d.key] then
        local r={def=d,path=d.source or "dfui."..d.key,parts={}}
        for part in string.gfind(r.path,"[^.]+") do table.insert(r.parts,part) end
        r.default=encode(d,d.default,1)
        if d.key=="showHostile" then r.default="1" elseif d.key=="showFriendly" then r.default="0" end
        table.insert(P.fields,r)
    end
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
    local inherited=type(source.appearance)=="table" and source.appearance.border
    local src={border=type(inherited)=="table" and inherited.default or nil}
    for _,r in ipairs(self.fields) do
        local t,k,broken=store(source,r)
        local raw
        if t then raw=t[k] end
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
    local flags=type(source.dfui)=="table" and source.dfui or {}
    if flags.useSharedTimers==nil and (state.config.foreignText or state.config.blizzardText) then
        state.config.useSharedTimers=true
        state.values.dfui.useSharedTimers="1"
    end
    return state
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
function P:ScenePreview(scene,groups,excluded,example)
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
    local sets={D.dragonflight[1],D.dragonflight[2],D.dragonflight[3],extra}
    for _,r in ipairs(self.fields) do
        for i,defaults in ipairs(sets) do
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
                        table.insert(plan.rows,row)
                    end
                end
            end
        end
    end
    local result=self:Read(plan.source)
    if result.invalid>0 then return nil,"invalid" end
    plan.config=result.config
    return plan
end
function P:SceneBound(plan)
    return plan and not plan.example and plan.owner==DFUI_PlatesCharacter and self.active
        and plan.state==self.active and plan.profile==profileName() and L:Mode()=="full"
end
function P:SceneCurrent(plan)
    return self:SceneBound(plan) and same(plan.before,DFUI_PlatesCharacter.config)
end
function P:ApplyScene(plan)
    if not self:SceneCurrent(plan) then return nil,"stale" end
    -- Only commit a fresh reconstruction of the displayed, checked changes.
    local fresh=self:ScenePreview(plan.scene,plan.groups,plan.excluded)
    if not fresh or not same(fresh.source,plan.source) then return nil,"stale" end
    if not fresh.rows[1] then return nil,"noChanges" end
    return self:Apply(fresh.source)
end
function P:ClassicPreview(groups)
    return self:ScenePreview("dragonflight",groups)
end
P.ApplyClassic=P.ApplyScene
function P:Edit(r,raw)
    local state=self.active
    if not state or L:Mode()~="full" then return false end
    local v,a=decode(r.def,raw,{})
    if v==nil then return false end
    local s=DFUI.gui.Settings
    local previous=s:Values(r.record)
    local t,k=store(DFUI_PlatesCharacter.config,r,true)
    t[k]=assign(state,r,v,a)
    if r.def.key=="foreignText" or r.def.key=="blizzardText" then
        local root=DFUI_PlatesCharacter.config
        if type(root.dfui)~="table" then root.dfui={} end
        root.dfui.useSharedTimers=state.values.dfui.useSharedTimers
    end
    if state.repaired[r] then
        state.repaired[r]=nil
        state.invalid=state.invalid-1
    end
    if previous~=t[k] then
        s:Remember(r.record.id)
        if s.base and s.base.workspace then s.base.workspace:Changed(r.record,previous,t[k]) end
    end
    if r.def.key=="reloadMarker" then s:RefreshPlateButton() end
    if r.def.group==6 and L.refreshTimers then L.refreshTimers() end
    if state.gui then state.gui:Refresh() end
    if s.OnEdit then s:OnEdit("full",r.path) end
    if s.panel and s.panel:IsShown() then s:Refresh(true) end
    return true
end
function P:Apply(source)
    if type(source)~="table" or not self.active or L:Mode()~="full" then return end
    local char=DFUI_PlatesCharacter
    if not char or type(char.config)~="table" then return end
    if same(source,char.config) then return nil,"noChanges" end
    local copy=N.Clone(source)
    local state=self:Read(copy)
    local issue=state.firstInvalid or self:Read(char.config).firstInvalid
    if issue then return nil,"invalid",issue end
    if self.cancelScene then self.cancelScene() end
    if source==char.previous then char.previous=nil else char.previous=char.config end
    char.config=copy
    state.gui=self.active.gui
    self.active=state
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
    DFUI.gui.Settings:RefreshPlateButton()
    if SlashCmdList and not SlashCmdList.DFUIPLATES then
        for k,v in pairs(_G) do
            if type(k)=="string" and string.find(k,"^SLASH_") and type(v)=="string" and string.lower(v)=="/dfplates" then return end
        end
        SLASH_DFUIPLATES1="/dfplates"
        SlashCmdList.DFUIPLATES=function() P:Open() end
    end
end
N:Login(function() P:Login() end)
