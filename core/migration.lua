-- Account profiles and per-character legacy preferences have different lifetimes.
-- Read legacy settings only on explicit preview after login. Never mutate those tables.
local N = DFUI.Tweaks

local function clone(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, child in pairs(v) do out[k] = clone(child) end
    return out
end
N.Clone = clone

local function profileName()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end

local function savedValue(db, m, k)
    if type(db)=="table" and type(db[m]) == "table" then return db[m][k] end
end

-- These switches select the default roster. They must not be seeded as
-- dormant enhancements, or converting a party leaves its portraits visible.
local raidDefaults={enabled=true,hideParty=true,headers=true}
local function restoreRaidDefaults(data,state)
    -- Earlier upgrades seeded enabled and hideParty false. Only repair
    -- proven placeholders, never an explicit value or a later user edit.
    if not state.pending or state.fresh or state.native or state.raidRouting
        or type(state.before)~="table" or type(state.edits)~="table" then return end
    if type(data.Raid)=="table" then
        for _,key in ipairs({"enabled","hideParty"}) do
            if data.Raid[key]==false and savedValue(state.before,"Raid",key)==nil
                and not state.edits["Raid."..key] then
                data.Raid[key]=DFUI.defaults.Raid[key][1]
            end
        end
    end
    state.raidRouting=true
end

-- Preserve absent fields before SyncProfiles populates them. An explicit false wins.
-- Missing fields in pre-10.1 profiles used the old layout. Never infer a
-- preference from a saved dimension or overwrite an explicit false.
function N:KeepRaidLayout(data)
    if type(data)~="table" or (data.Raid~=nil and type(data.Raid)~="table") then return end
    local raid=data.Raid or {}
    if raid.dragon~=nil then return end
    data.Raid=raid
    for k,v in pairs({dragon=false,width=64,height=32,rows=10,gap=1,powerSize=4,nameSize=DFUI.Typography.secondary}) do
        if raid[k]==nil then raid[k]=v end
    end
end

function N:BeforeSync()
    if type(DFUI_TweaksMigration) ~= "table" then DFUI_TweaksMigration = {} end
    for name,state in pairs(DFUI_TweaksMigration) do
        if type(state)~="table" then DFUI_TweaksMigration[name]=nil
        else
            if state.edits and type(state.edits)~="table" then state.edits={} end
            if state.before and type(state.before)~="table" then state.before=nil end
        end
    end
    for name, data in pairs(DFUI_PROFILES) do
        -- Split the shared switch before missing chat fields are seeded false.
        -- The original Fix lists always used class colours. Expedition shipped
        -- with chat off. Preserve explicit edits and never re-seed a split field.
        local state = DFUI_TweaksMigration[name]
        local before=type(data)=="table" and type(state)~="table" and clone(data)
        if type(data)=="table" and (data.Social==nil or type(data.Social)=="table") then
            data.Social=data.Social or {}
            if data.Social.classColors==nil then
                local plate=DFUI_NameplateMigration and DFUI_NameplateMigration[name]
                local edited=type(state)=="table" and state.edits and state.edits["Chat.playerColors"]
                local inherited=type(state)=="table" and state.pending and not state.fresh and state.before
                    and savedValue(state.before,"Chat","playerColors")==nil
                data.Social.classColors=savedValue(data,"Chat","playerColors")~=false
                    or (not edited and (inherited or (plate and plate.expedition))) or false
            end
        end
        self:KeepRaidLayout(data)
        if before then
            DFUI_TweaksMigration[name] = {before=before, edits={}, pending=true, raidRouting=true}
            -- Allow SyncProfiles to supply the normal raid layout defaults.
            for _,src in ipairs(self.sources) do
                local m,k=src[3],src[4]
                if not (m=="Raid" and raidDefaults[k]) and
                    ((self.options[m] and self.options[m][k]) or m=="Raid" or m=="TargetCast" or k=="castTracking") then
                    if data[m]==nil then data[m]={} end
                    if type(data[m])=="table" and data[m][k]==nil and DFUI.defaults[m][k][1]==true then
                        data[m][k]=false
                    end
                end
            end
        elseif type(state)=="table" and type(data)=="table" then
            restoreRaidDefaults(data,state)
        end
    end
    local name = profileName()
    local state = DFUI_TweaksMigration[name]
    if not state then
        state = {before={}, edits={}, pending=true, fresh=true}
        DFUI_TweaksMigration[name] = state
    end
    self.state = state
end

function N:ProfileUpdated(name, from)
    local state = from and DFUI_TweaksMigration[from]
    DFUI_TweaksMigration[name] = state and clone(state) or {native=true}
end

function N:Edited(m,k)
    local state = self.state
    if state and state.pending then
        state.edits = state.edits or {}
        state.edits[m.."."..k] = true
    end
end

function N:Title(src)
    local addon = ShaguTweaks
    if type(addon)~="table" or type(addon.mods) ~= "table" then return end
    local t = type(addon.T) == "table" and rawget(addon.T,src[1])
    if t and addon.mods[t] then return t,addon.mods[t] end
    if addon.mods[src[1]] then return src[1],addon.mods[src[1]] end
    if addon.mods[src[2]] then return src[2],addon.mods[src[2]] end
end

local function bit(v)
    if v == 0 or v == 1 then return v end
end

function N:Resolve(src, db, snap)
    if type(db) == "table" then
        local title = self:Title(src)
        local effective = title and bit(db[title])
        local en, zh = bit(db[src[1]]), bit(db[src[2]])
        if en and zh and en ~= zh then
            return effective, "中"..zh.."/英"..en, true, {zh=zh,en=en}
        end
        if effective then return effective, "当前角色" end
        if en or zh then return en or zh, "旧选项" end
    end
    if type(snap) == "table" then
        local en, zh = bit(snap[src[1]]), bit(snap[src[2]])
        if en and zh and en ~= zh then return nil, "快照中"..zh.."/英"..en, true, {zh=zh,en=en} end
        if en or zh then return en or zh, "档案快照" end
    end
    return nil, "无旧值"
end

-- Layout presets and whole-module switches are never inferred from cosmetic hints.
local composite = {[5]=1,[15]=1,[21]=1,[30]=1,[35]=1,[38]=1,[39]=1,[41]=1,[61]=1}
local sensitive = {[23]=1,[24]=1,[37]=1,[43]=1,[47]=1}
local function translate(id, v)
    if v == nil or composite[id] then return nil end
    if id == 12 then
        if v == 1 then return {.14,.35,1} end
        return nil
    end
    if id == 22 then return v == 1 and "生命渐变与资源色" or "原样" end
    if id == 28 then return v == 0 end
    return v == 1
end

N.Translate = translate
local parameters = {
    {"raid.width","Raid","width"}, {"raid.height","Raid","height"},
    {"raid.rows","Raid","rows"}, {"raid.scale","Raid","scale"},
    {"panelbag.scale","Bags","bagScale"}, {"panelmicro.scale","Micro","microScale"},
    {"darkmode.color","Ui","darkTint"}, {"chat.timestamp.color","Chat","chatTimestampColor"},
    {"chat.timestamp.format","Chat","timestampFormat"}, {"chat.timestamp.bracket","Chat","timestampBrackets"},
    {"map.reveal.marker","WorldMap","markers"}, {"dragonfly.gryphon","Bars","altGryphoon"},
}

local function parameter(spec, value)
    local field, m, k = unpack(spec)
    if field == "chat.timestamp.format" then
        if value == 12 or value == "12" then return "十二小时" end
        if value == 24 or value == "24" then return "时分秒" end
        return
    elseif field == "chat.timestamp.bracket" then
        if value == "" then return "无" end
        if N:CheckValue(m,k,value) then return value end
        return
    elseif field == "map.reveal.marker" then
        if value == "off" or value == "on" then return value == "on" end
        return
    elseif field == "dragonfly.gryphon" then
        if value == "retail" or value == "beta" then return value == "beta" end
        return
    end
    local def = DFUI.defaults[m][k]
    if def[2] == "colour" then
        if type(value) ~= "table" then return end
        for _, c in ipairs({"r","g","b"}) do
            if type(value[c]) ~= "number" or not (value[c]>=0 and value[c]<=1) then return end
        end
        return {value.r,value.g,value.b}
    end
    if type(value)=="number" and value>=def[3][1] and value<=def[3][2] and N:CheckValue(m,k,value) then
        return value
    end
end

-- No writes to tempDB, saved profiles, or the source while building or paging the preview.
function N:Preview(imported)
    local base = imported or DFUI.tempDB
    local state = self.state or {}
    local original = imported or (state.pending and state.before) or base
    local cfg
    if not imported and type(ShaguTweaks_config)=="table" then cfg=ShaguTweaks_config end
    local snap = savedValue(base,"Gui-shag","shaguSnapshot")
    local plan = {rows={}, data=clone(base), name=profileName(), imported=imported and true or false}
    if not imported then plan.data._FramePos=clone(DFUI_FRAMEPOS) end
    local function add(m,k,label,value,source,conflict,confirm,id,choices)
        local old = savedValue(original,m,k)
        if m=="_FramePos" and not imported then old=DFUI_FRAMEPOS[k] end
        if not imported and state.edits and state.edits[m.."."..k] then old=savedValue(base,m,k) end
        -- A plate editor save can precede this independent, older migration.
        -- Protect the three shared switches without writing to its undo history.
        if m=="Nameplates" and not imported and type(DFUI_NameplateMigration)=="table" then
            local record=DFUI_NameplateMigration[plan.name]
            if type(record)=="table" and type(record.present)=="table" and record.present[k] then
                old=savedValue(base,m,k)
            end
        end
        local locked = old ~= nil
        local reason = source
        if locked then reason="保留原值"
        elseif value == nil and not conflict and source ~= "无旧值" then reason="手动核对" end
        if conflict then reason=source.." 冲突" end
        local current = savedValue(base,m,k)
        if m=="_FramePos" then current=old
        elseif current == nil then current=DFUI.defaults[m][k][1] end
        if not locked and not imported and state.pending and not state.fresh and source=="无旧值"
            and id and (self.options[m] and self.options[m][k] or m=="Raid" or m=="TargetCast" or k=="castTracking")
            and DFUI.defaults[m][k][1]==true then
            value=true
            reason="建议默认"
        end
        local selectable = not locked and (value ~= nil or (conflict and id and translate(id,1)~=nil))
        local chosen = selectable and not conflict and not confirm
        local group = locked and 2 or conflict and 3 or selectable and 1 or 4
        table.insert(plan.rows, {m=m,k=k,label=label,current=current,value=value,id=id,
            group=group,index=table.getn(plan.rows)+1,confirm=confirm,
            source=reason, conflict=conflict, choices=choices, selectable=selectable, chosen=chosen})
    end
    for id, src in ipairs(self.sources) do
        local v, source, conflict, choices = self:Resolve(src,cfg,snap)
        local label = string.format("%02d ",id)..src[2]
        if id==7 then label="07 商人手动出售按钮" end
        if id==57 then label="57 团队预读（需治疗预读）" end
        local confirm = sensitive[id] and v~=0
        -- Decorative presets require an explicit choice and never change a
        -- module master flag. Position entries apply only to an empty anchor.
        if v==1 and not conflict and id==39 then
            add("_FramePos","MultiBarRight","39 右侧栏居中",{point="RIGHT",ox=0,oy=-16},source,false,true,id)
        elseif v==1 and not conflict and (id==35 or id==41) then
            add("Bars","mainBarBG",id.." 隐藏主条背景",false,source,false,true,id)
            add("Bars","showGryphoon",id.." 隐藏两端装饰",false,source,false,true,id)
        elseif v==1 and not conflict and id==38 then
            add("Bars","altGryphoon","38 备选狮鹫外观",true,source,false,true,id)
        else
            add(src[3],src[4],label,translate(id,v),source,conflict,confirm,id,choices)
        end
        if id==23 then add("Assist","autoStand","自动起身",translate(id,v),source,conflict,confirm,id,choices) end
    end
    local extra = cfg and cfg.overwrites
    if type(extra)=="table" then
        for _,spec in ipairs(parameters) do
            if extra[spec[1]] ~= nil then
                add(spec[2],spec[3],spec[1],parameter(spec,extra[spec[1]]),"自定义参数")
            end
        end
    end
    table.sort(plan.rows,function(a,b)
        if a.group==b.group then return a.index<b.index end
        return a.group<b.group
    end)
    return plan
end

function N:Candidate(plan)
    local data = clone(plan.data)
    if not data._FramePos then data._FramePos=clone(DFUI_FRAMEPOS) end
    if data.Assist and DFUI.Assist and DFUI.Assist.FirstRun then DFUI.Assist.FirstRun(data.Assist) end
    for _,row in ipairs(plan.rows) do
        if row.chosen and row.selectable then
            data[row.m] = data[row.m] or {}
            data[row.m][row.k] = clone(row.value)
        end
    end
    data["Gui-shag"] = nil
    for m,defs in pairs(DFUI.defaults) do
        if m ~= "Gui-shag" then
            data[m] = data[m] or {}
            for k,def in pairs(defs) do
                if data[m][k] == nil then data[m][k]=clone(def[1]) end
            end
        end
    end
    return data
end

function N:Commit(plan, asCopy)
    if plan.grid then return nil,"NotGrid 仅支持另存新档案" end
    if plan.isCurrent and not plan.isCurrent() then return nil,"设置已变化，请重新预览" end
    if plan.name ~= profileName() then return nil,"当前档案已改变，请重新预览" end
    local name=plan.name
    if asCopy then
        local count=0
        for _ in pairs(DFUI_PROFILES) do count=count+1 end
        if count>=10 then return nil,"档案已满，无法另存" end
        local index=1
        while DFUI_PROFILES["DFUI-"..index] do index=index+1 end
        name="DFUI-"..index
    end
    local data=self:Candidate(plan)
    local back=clone(DFUI.tempDB)
    back._FramePos=clone(DFUI_FRAMEPOS)
    local char = UnitName("player")
    local selected = DFUI_CUR_PROFILE[char]
    local runtime, layout = DFUI.tempDB, DFUI_FRAMEPOS
    local original, destination = DFUI_PROFILES[plan.name], DFUI_PROFILES[name]
    local previous, backup = DFUI_TweaksMigration[name], DFUI_CUR_PROFILE.__importBackup
    local old=self.state or {}
    local function apply()
        if asCopy then DFUI:SaveTempDB() end
        if not DFUI:CopyProfile(nil,data,plan.isCurrent ~= nil) then return false end
        DFUI_CUR_PROFILE[char]=name
        -- 备份始终是本次提交之前的设置，迁移状态与它对应。
        DFUI_TweaksMigration[name]={native=true,before=old.before, backup=back, backupAt=time and time(),
            previous=clone({native=old.native,pending=old.pending,edits=old.edits,
                fresh=old.fresh,raidRouting=old.raidRouting})}
        DFUI:SaveTempDB()
        if plan.isCurrent and not asCopy then
            DFUI_CUR_PROFILE.__importBackup = { name=name, data=back, state=clone(old) }
        end
        return true
    end
    local ok, saved = pcall(apply)
    if not ok or not saved then
        DFUI.tempDB, DFUI_FRAMEPOS = runtime, layout
        DFUI_PROFILES[plan.name], DFUI_PROFILES[name] = original, destination
        DFUI_CUR_PROFILE[char], DFUI_CUR_PROFILE.__importBackup = selected, backup
        DFUI_TweaksMigration[name] = previous
        if DFUI.Assist and DFUI.Assist.OnProfileChanged then DFUI.Assist:OnProfileChanged() end
        return nil, "迁移未写入，已恢复原档案"
    end
    self.state = DFUI_TweaksMigration[name]
    return true
end

function N:Restore()
    local state = self.state
    if not state or type(state.backup)~="table" then return nil end
    if not DFUI:CopyProfile(nil,clone(state.backup),true) then return nil end
    DFUI:SaveTempDB()
    local previous=clone(state.previous or {pending=true,edits={}})
    previous.before=state.before or state.backup
    DFUI_TweaksMigration[profileName()]=previous
    self.state=previous
    return true
end
