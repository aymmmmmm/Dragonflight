-- Per-character, typed full-mode settings. Only the import boundary knows the
-- old field paths. Rendering and editing never access another addon's tables.
local P,D,N,L={fields={}},DFUI.PlateSettings,DFUI.Tweaks,DFUI_Libs.libnameplate
DFUI.Plates=P
local function store(root,r,create)
    local n=table.getn(r.parts)
    for i=1,n-1 do
        local k=r.parts[i]
        if type(root[k])~="table" then
            if not create then return end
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
    if d.source or d.key=="rightAttack" or d.key=="useSharedTimers" then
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
        local t,k=store(source,r)
        local raw
        if t then raw=t[k] end
        local v,a=decode(r.def,raw,src)
        if v==nil then
            if raw~=nil then state.invalid=state.invalid+1 state.repaired[r]=true end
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
    local state=self:Read(source)
    local char=DFUI_PlatesCharacter
    if state.invalid>0 and source~=char.previous then return end
    char.previous=char.config
    char.config=N.Clone(source)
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
