-- No foreign SavedVariables declarations or writes. Read only the explicitly
-- selected fields after login. The 61-module migration has a different lifetime.
local P=DFUI.PlateSettings
local function clone(v)
    if type(v)~="table" then return v end
    local copy={}
    for k,x in pairs(v) do copy[k]=clone(x) end
    return copy
end
local function equal(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function active()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
local function values(data)
    local t={}
    for k,d in pairs(P.keys) do
        if type(data)=="table" and type(data[d.mod])=="table" then t[k]=clone(data[d.mod][k]) end
    end
    return t
end
local function state(name)
    if type(DFUI_NameplateMigration)~="table" then DFUI_NameplateMigration={} end
    local old=DFUI_NameplateMigration[name]
    if type(old)~="table" or old.version~=1 or type(old.present)~="table" then
        old={version=1,present={}}
        local data=values(DFUI_PROFILES[name])
        for k in pairs(data) do old.present[k]=true end
        DFUI_NameplateMigration[name]=old
    end
    return old
end
function P:Invalidate()
    self.generation=(self.generation or 0)+1
    if self.panel then self.panel:Hide() end
end
function P:BeforeSync()
    self:Invalidate()
    state(active())
    for name,profile in pairs(DFUI_PROFILES) do
        local record=state(name)
        local db=type(profile)=="table" and profile.Nameplates
        -- SaveTempDB also persisted untouched defaults. Without an existing
        -- edit history, state() treats every saved value as player-owned.
        if type(db)=="table" and db.enabled~=false and db.renderMode=="basic"
            and not record.present.renderMode then
            db.renderMode=self.keys.renderMode.default
        end
    end
end
function P:Edited(m,k)
    if self.keys[k] and self.keys[k].mod==m then
        state(active()).present[k]=true
        self.generation=(self.generation or 0)+1
    end
end
function P:NewProfile(name)
    DFUI_NameplateMigration=DFUI_NameplateMigration or {}
    DFUI_NameplateMigration[name]={version=1,present={}}
end
function P:Copied(source,merge)
    if not merge then self:NewProfile(active()) end
    local s=state(active())
    for k in pairs(values(source)) do s.present[k]=true end
end
function P:Begin()
    local name=active()
    local before=values(DFUI.tempDB)
    return {name=name,before=before,draft=clone(before),edited={},saved=values(DFUI_PROFILES[name]),
        record=clone(state(name)),generation=self.generation}
end
function P:IsCurrent(plan)
    return plan and plan.name==active() and plan.generation==self.generation
        and equal(plan.record,state(plan.name)) and equal(plan.before,values(DFUI.tempDB))
        and equal(plan.saved,values(DFUI_PROFILES[plan.name]))
end


local function read(source,path)
    local value=source
    for component in string.gfind(path,"[^%.]+") do
        if type(value)~="table" then return nil end
        value=rawget(value,component)
    end
    if type(value)=="table" or type(value)=="function" then return "<invalid>" end
    return value
end

local function sourceData(kind,name)
    if kind=="preset" then return P.presets[name] end
    if kind=="reset" then
        local data={}
        for k,def in pairs(P.keys) do if k~="enabled" then data[k]=def.default end end
        return data
    end
    local source
    if kind=="current" then source=ShaguPlates_config
    elseif kind=="profile" and type(ShaguPlates_profiles)=="table" then source=rawget(ShaguPlates_profiles,name) end
    if type(source)~="table" then return nil end
    local data={disabled=read(source,"disabled.nameplates"),border=read(source,"appearance.border.default"),
        legacy=read(source,"nameplates.legacy"),vpos=read(source,"nameplates.vpos")}
    for path,def in pairs(P.bySource) do data[def.key]=read(source,path) end
    return data,source
end

local function number(v)
    if type(v)=="number" or type(v)=="string" then return tonumber(v) end
end
local function boolean(v)
    if v==true or v==1 or v=="1" then return true end
    if v==false or v==0 or v=="0" then return false end
end
function P:ParseColor(text)
    if type(text)~="string" then return nil end
    local _,_,r,g,b,a=string.find(text,"^([^,]+),([^,]+),([^,]+),([^,]+)$")
    if not a then return nil end
    return {number(r),number(g),number(b)},number(a)
end
local function convert(d,v,src)
    if d.kind=="boolean" then return boolean(v) end
    if d.kind=="list" then return P:NormalizeList(v) end
    if d.kind=="color" then return P:ParseColor(v) end
    if d.key=="showFriendly" or d.key=="showHostile" then
        if boolean(v)~=nil then return boolean(v) and "show" or "hide" end
        return nil
    end
    if d.kind=="number" then
        local n=number(v)
        if d.key=="borderSize" and n==-1 then
            if src.border==nil then return 3 end
            local inherited=number(src.border)
            if not inherited or inherited<0 then return nil end
            return inherited
        end
        return n
    end
    if d.key=="unitFont" or d.key=="menuFont" or d.key=="timerFont" or d.key=="healthTexture" then
        local id,note=P:Resource(d,v)
        return id,nil,note
    end
    return v
end
P.DecodeLegacy=convert

-- A selected colour and its opacity form one visual setting. Preserve each
-- channel's old presence independently on import and undo.
local function add(plan,d,raw,candidate,alpha,note)
    local k=d.key
    local row={key=k,def=d,raw=raw,current=plan.before[k],candidate=candidate,alpha=alpha,note=note}
    local present=plan.record.present
    row.conflict=present[k]
    local invalid=not P:Valid(d,candidate)
    if d.kind=="color" then
        row.opacity=k.."Alpha"
        row.conflict=row.conflict or present[row.opacity]
        row.currentAlpha=plan.before[row.opacity]
        invalid=invalid or not P:Valid(P.keys[row.opacity],alpha)
    end
    if invalid then row.note="invalid"
    else
        row.selectable=true
        if plan.kind=="undo" then
            row.conflict=false
            for _,key in ipairs({k,row.opacity}) do
                local change=plan.changes[key]
                if change and not equal(change.after,plan.before[key]) then row.conflict=true end
            end
        end
        row.chosen=(plan.kind=="reset" or plan.kind=="preset" or not row.conflict) and d.mod~="Cooldowns"
        if (k=="enemyClassColor" or k=="friendlyClassColor") and candidate and not plan.before.classColor then
            row.note="classColor"
        elseif k=="rightLook" and candidate then row.note="rightAttack" end
    end
    table.insert(plan.rows,row)
end

function P:Preview(kind,name)
    local plan=self:Begin()
    plan.kind,plan.source,plan.rows=kind,name,{}
    if kind=="undo" then
        local backup=plan.record.backup
        if type(backup)~="table" or type(backup.changes)~="table" then return nil,"noBackup" end
        plan.changes=backup.changes
        for _,def in ipairs(self.fields) do
            local key=def.key
            local value,opacity=plan.changes[key],plan.changes[key.."Alpha"]
            if value or opacity then
                local candidate=plan.before[key]
                if value then candidate=value.before end
                add(plan,def,value and value.after,candidate,opacity and opacity.before or plan.before[key.."Alpha"])
            end
        end
    else
        local data,source=sourceData(kind,name)
        if not data then return nil,"noSource" end
        plan.input,plan.identity=clone(data),source
        plan.disabled=boolean(data.disabled)
        for _,d in ipairs(self.fields) do
            local raw=data[d.key]
            if raw~=nil then
                if source then
                    local value,alpha,note=convert(d,raw,data)
                    add(plan,d,raw,value,alpha,note)
                else
                    local opacity=data[d.key.."Alpha"]
                    if d.kind=="color" and opacity==nil then opacity=1 end
                    add(plan,d,raw,raw,opacity)
                end
            end
        end
        for _,key in ipairs({"legacy","vpos"}) do
            if data[key]~=nil then table.insert(plan.rows,{key=key,raw=data[key],note="obsolete"}) end
        end
    end
    return plan
end

function P:ChooseGroup(plan,group,on)
    for _,row in ipairs(plan.rows) do
        if row.selectable and row.def.group==group and (row.def.mod~="Cooldowns" or plan.shared) then
            row.chosen=on
        end
    end
end
function P:Candidate(plan)
    local draft=clone(plan.draft)
    if plan.rows then
        for _,row in ipairs(plan.rows) do
            if row.chosen and row.selectable and (row.def.mod~="Cooldowns" or plan.shared) then
                draft[row.key]=clone(row.candidate)
                if row.opacity then draft[row.opacity]=row.alpha end
            end
        end
    end
    return draft
end


local function apply(t)
    for key,value in pairs(t) do
        local d=P.keys[key]
        DFUI.tempDB[d.mod][key]=clone(value)
    end
    for key,value in pairs(t) do
        DFUI:TriggerCallback(P.keys[key].mod.."_"..key.."_changed",value)
    end
end

function P:Commit(plan)
    if not self:IsCurrent(plan) then return nil,"stale" end
    if plan.input then
        local data,source=sourceData(plan.kind,plan.source)
        if source~=plan.identity or not equal(data,plan.input) then return nil,"stale" end
    end
    local draft=self:Candidate(plan)
    local record=clone(plan.record)
    local changes,after,before={},{},{}
    -- Accepting a value equal to a default (notably false/0/empty) is still
    -- an explicit decision. Do not replace it on a subsequent missing-only pass.
    local explicit=clone(plan.edited)
    if plan.rows and plan.kind~="undo" then
        for _,row in ipairs(plan.rows) do
            if row.chosen and row.selectable and (row.def.mod~="Cooldowns" or plan.shared) then
                explicit[row.key]=true
                if row.opacity then explicit[row.opacity]=true end
            end
        end
    end
    for k,d in pairs(self.keys) do
        if not self:Valid(d,draft[k]) then return nil,"invalid" end
        local changed=not equal(draft[k],plan.before[k])
        if changed or (explicit[k] and not record.present[k]) then
            if d.mod=="Cooldowns" and not plan.shared then return nil,"shared" end
            if changed then before[k],after[k]=plan.before[k],draft[k] end
            changes[k]={before=plan.before[k],after=draft[k],present=record.present[k]}
            record.present[k]=true
        end
    end
    if plan.kind=="undo" then
        for _,row in ipairs(plan.rows) do
            if row.chosen and row.selectable and (row.def.mod~="Cooldowns" or plan.shared) then
                for _,key in ipairs({row.key,row.opacity}) do
                    local change=plan.changes[key]
                    if change then
                        record.present[key]=change.present
                        record.backup.changes[key]=nil
                    end
                end
            end
        end
        if equal(record.backup,plan.record.backup) then return nil,"noChanges" end
        if not next(record.backup.changes) then record.backup=nil end
    elseif plan.rows then
        if not next(changes) then return nil,"noChanges" end
        record.backup={kind=plan.kind,source=plan.source,changes=clone(changes)}
    end
    local saved=DFUI_PROFILES[plan.name]
    local ok,result=pcall(function()
        apply(after)
        return DFUI:SaveTempDB()
    end)
    if not ok or result==false then
        DFUI_PROFILES[plan.name]=saved
        pcall(apply,before)
        return nil,"failed"
    end
    DFUI_NameplateMigration[plan.name]=record
    self:Invalidate()
    return true
end

