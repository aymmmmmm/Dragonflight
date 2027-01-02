-- Optional client APIs are inspected from settings, never on a combat update.
-- Native values stay out of profiles, imports and the initial settings replay.
local G=DFUI.gui
local S,W=G.Settings,G.Workspace
local E={pages={},names={"SuperWoW","Nampower","UnitXP"}}
local zh=GetLocale()=="zhCN" or GetLocale()=="zhTW"
local function L(cn,en)
    if G.ExtensionTW and G.ExtensionTW[cn] then return G.ExtensionTW[cn] end
    if zh then return DFUI.L(cn) end
    return en
end
local function call(fn,a,b,c)
    if type(fn)~="function" then return end
    local ok,x,y,z
    if c~=nil then ok,x,y,z=pcall(fn,a,b,c)
    elseif b~=nil then ok,x,y,z=pcall(fn,a,b)
    else ok,x,y,z=pcall(fn,a) end
    if ok then return x,y,z end
end
local owners={Nampower={"NampowerConfig","NAMPOWERCONFIG","/npc"},
    UnitXP={"UnitXP_SP3_Addon","UNITXP","/unitxp"}}
local function owner(name)
    local spec=owners[name]
    if not spec then return end
    local fn=SlashCmdList and SlashCmdList[spec[2]]
    if call(IsAddOnLoaded,spec[1]) or type(getglobal(spec[1]))=="table" or type(fn)=="function" then
        if type(fn)=="function" and getglobal("SLASH_"..spec[2].."1")==spec[3] then return spec[1],fn,spec[3] end
        return spec[1]
    end
end
local function sp3()
    -- UnitXP also exists in the unmodified client. The ordinary XP number
    -- is never evidence of support for an SP3 extension command.
    return call(UnitXP,"nop","nop")==true
end
local camera={cameraHeight="cameraVerticalDisplacement",cameraPitch="cameraPitch",
    cameraHorizontalDisplacement="cameraHorizontalDisplacement"}
-- screenshot changes output format even on unknown arguments. combatTextSP3
-- only exposes setters and diagnostics. Never issue either as a read probe.
local noRead={perfectScreenshot=true,combatTextSP3=true,combatTextSP3_fontSize=true,combatTextSP3_nameplateHeight=true}
local function valid(r,v)
    local d=r.extension
    if type(v)~=type(d[3]) then return false end
    if type(v)=="boolean" then return true end
    if not (v>=d[4] and v<=d[5]) then return false end
    return camera[r.k]~=nil or math.floor(v)==v
end
-- Only mirror an explicit, confirmed edit into a recognized companion store.
-- NampowerConfig replays numeric values per character. SP3 keeps typed values
-- per account. Neither PushAll nor UI_OnClick is a single-setting operation.
local function sharedStore(name)
    if name=="Nampower" then
        local cfg=NampowerConfig
        if type(cfg)=="table" and type(cfg.PushAll)=="function" and type(cfg.RefreshWidgets)=="function"
            and type(NampowerConfigDB)=="table" then return NampowerConfigDB end
    elseif type(UnitXP_SP3_Addon)=="table" and UnitXP_SP3_Addon.dataVersion==34
        and type(UnitXP_SP3_UI_OnClick)=="function" then
        return UnitXP_SP3_Addon
    end
end
local function widget(name,method,v)
    local frame=getglobal(name)
    if frame and type(frame[method])=="function" then
        if v==nil then frame[method](frame) else frame[method](frame,v) end
    end
end
local function syncWidget(r,v)
    local k=r.k
    if r.m=="Nampower" then
        local name="NampowerCfg_"..k
        if type(v)=="boolean" then widget(name,"SetChecked",v)
        else widget(name,"SetText",tostring(v)) end
    elseif not camera[k] then
        if type(v)=="boolean" then
            local key=k=="modernNameplateDistance" and "modernNameplate" or k
            widget("xpsp3_checkButton_"..key,"SetChecked",v)
        else widget("xpsp3_editBox_"..k,"SetNumber",v) end
        if k=="combatTextSP3" then
            local method=v and "Show" or "Hide"
            for _,key in ipairs({"fontSize","nameplateHeight","fontName"}) do
                widget("xpsp3_editBox_combatTextSP3_"..key,method)
                widget("xpsp3_fontString_combatTextSP3_"..key,method)
            end
        end
    end
end
local function storedValue(r,v)
    if r.m=="Nampower" and type(v)=="boolean" then return v and 1 or 0 end
    return v
end
-- The four commands without a safe getter are issued only on explicit edits.
-- Verify their typed return values; never issue a screenshot command as a probe.
local textSetters={combatTextSP3_fontSize="setFontSize",combatTextSP3_nameplateHeight="setNameplateHeight"}
local function applySP3(k,v,db)
    if k=="perfectScreenshot" then
        return call(UnitXP,"screenshot",v and "perfect" or "good")== (v and 1 or 0)
    end
    if textSetters[k] then
        return call(UnitXP,"combatTextSP3",textSetters[k],v)==v
    end
    local result,scene=call(UnitXP,"combatTextSP3",v and "enable" or "disable")
    if result~=v or (v and scene==false) then return false end
    if v then
        -- The companion only initializes its font settings while enabled.
        for key,command in pairs(textSetters) do
            local value=db[key]
            if valid(S.entries["UnitXP."..key],value) and call(UnitXP,k,command,value)~=value then return false end
        end
        if type(db.combatTextSP3_fontName)=="string" and db.combatTextSP3_fontName~="" then
            if call(UnitXP,k,"setFontName",db.combatTextSP3_fontName)~=db.combatTextSP3_fontName then return false end
        end
    end
    return true
end
local function read(r,db)
    local k,v=r.k
    if r.m=="Nampower" then
        v=call(GetCVar,k)
        if type(v)~="string" and type(v)~="number" then return end
        v=tonumber(v)
        if type(r.extension[3])=="boolean" then
            if v~=0 and v~=1 then return end
            v=v==1
        end
    elseif noRead[k] then
        if db then v=db[k] end
    else
        -- SP3 returns the current value on non-setting string arguments.
        -- Passing a numeric value here would change the FPS cap.
        local b,c
        v,b,c=call(UnitXP,camera[k] or k,"get")
        if k=="weatherAlwaysClear" then
            if type(v)~="boolean" or v~=b or b~=c then return end
            v=not v
        end
        if camera[k] and type(v)=="number" then v=tonumber(string.format("%.6f",v)) end
    end
    if valid(r,v) then return v end
end
local function same(a,b)
    return a==b or type(a)=="number" and type(b)=="number" and math.abs(a-b)<.000001
end
local unavailable=L("接口不可用","Unavailable")
local readonly=L("只读","Read only")
local missing=L("未检测到","Not detected")
local swVars={fov="FoV",backgroundsound="BackgroundSound",lootSparkle="LootSparkle",
    selectionCircleStyle="SelectionCircleStyle",uncapSounds="UncapSounds"}
local function swValue(k)
    local v=call(GetCVar,swVars[k])
    if type(v)=="number" or type(v)=="string" then return tonumber(v) end
end
function E:VerifySuper(k,v)
    if not swVars[k] or k=="fov" then return true end -- FoV is applied on reload.
    if type(v)=="boolean" then v=v and 1 or 0 end
    return swValue(k)==v
end
function E:SuperReason(k)
    if not SUPERWOW_VERSION then return DFUI.L("未检测到 SuperWoW") end
    if k=="clickthrough" and type(Clickthrough)~="function" or
        k=="mouseoverCast" and type(SetMouseoverUnit)~="function" then return unavailable end
    if swVars[k] then
        if type(SetCVar)~="function" then return readonly end
        if not swValue(k) then return unavailable end
    end
end
function E:CheckSuper()
    for _,g in ipairs(self.pages.SuperWoW.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            if r then r.swLock=self:SuperReason(r.k) end
        end
    end
end
function E:Scan(name)
    local obj=self.pages[name]
    local manager,open,cmd=owner(name)
    obj.manager,obj.open,obj.cmd=manager,open,cmd
    local db=sharedStore(name)
    obj.store=db
    local count,total=0,0
    local ready
    if name=="Nampower" then
        -- Some shims return a constant for every unknown key.
        local unknown=call(GetCVar,"NP_DFUI_Unknown")
        ready=unknown==nil or unknown==""
    else ready=sp3() end
    for _,g in ipairs(obj.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            r.native,r.lock=nil,nil
            r.saved=db and db[r.k]
            if ready then r.native=read(r,db) end
            total=total+1
            if not ready then r.lock=missing
            elseif r.native==nil then
                r.lock=noRead[r.k] and not db and L("需配套插件","Companion required") or unavailable
            elseif (manager and not db) or (name=="Nampower" and type(SetCVar)~="function") then r.lock=readonly
            elseif name=="Nampower" and g.name=="单位事件" and not SUPERWOW_VERSION then r.lock=DFUI.L("需要 SuperWoW") end
            if not r.lock then count=count+1 end
        end
    end
    obj.summary=L("可调整","Editable").." "..count.." / "..total
    if db then
        local scope=name=="Nampower" and L("当前角色","Character") or L("账号共享","Account")
        obj.summary=obj.summary.."  ·  "..scope
    elseif manager then obj.summary=obj.summary.."  ·  "..manager.." "..readonly end
end
function E:Readout(r)
    if r.native~=nil then
        local value=self:Format(r.k,r.native)
        if r.lock==readonly then return value end
        return value.."  ·  "..r.lock
    end
    return r.lock
end
function E:Refresh()
    self:CheckSuper()
    self:Scan("Nampower")
    self:Scan("UnitXP")
end
function E:Write(r,v)
    local before=r.native
    local np=r.m=="Nampower"
    local db=sharedStore(r.m)
    local page=self.pages[r.m]
    local function reject(msg)
        if not W.writingGroup then
            E:Scan(r.m)
            W:Refresh()
            W:Feedback(msg,"error")
        end
        return false
    end
    local stale=L("设置已变化，请重新确认","Settings changed. Check again.")
    if r.lock or not valid(r,v) or owner(r.m)~=page.manager or db~=page.store
        or (db and db[r.k]~=r.saved) or (not np and not sp3()) or
        (np and r.group=="单位事件" and not SUPERWOW_VERSION) or not same(read(r,db),before) then
        return reject(stale)
    end
    if before==v then return true end
    local ok,result,after
    if np then
        ok,result=pcall(SetCVar,r.k,tostring(storedValue(r,v)))
    elseif noRead[r.k] then
        ok=applySP3(r.k,v,db)
        if ok then after=v else applySP3(r.k,before,db) end
    elseif camera[r.k] then
        ok,result=pcall(UnitXP,camera[r.k],"set",v)
    else
        local arg=v
        if type(v)=="boolean" then arg=v and "enable" or "disable" end
        ok,result=pcall(UnitXP,r.k,arg)
    end
    if not noRead[r.k] then after=read(r,db) end
    if after~=nil then r.native=after end
    if not ok or (np and result==false) or not same(v,after) then
        return reject(L("写入后未能确认，请检查扩展设置","Could not verify the change"))
    end
    if db then
        r.saved=storedValue(r,after)
        db[r.k]=r.saved
        -- The original panel may not have been created yet.
        pcall(syncWidget,r,after)
    end
    S:Remember(r.id)
    W:Changed(r,before,after)
    return true
end
function E:Format(k,v)
    if type(v)=="boolean" then
        if v then return L("开启","On") end
        return L("关闭","Off")
    end
    if type(v)~="number" then return "" end
    if string.find(k,"Ms$") then return v..L(" 毫秒"," ms") end
    if string.find(k,"Percentage$") then return v.."%" end
    if string.find(k,"Distance$") then return v..L(" 码"," yd") end
    if string.find(k,"FPScap$") then return v==0 and L("不限","Unlimited") or v.." FPS" end
    return tostring(v)
end

local titles={
    ["常用"]="Common",["队列窗口"]="Windows",["缓冲"]="Buffer",["显示距离"]="Distance",
    ["技能队列"]="Queue",["施法行为"]="Casting",["单位事件"]="Events",["姓名板"]="Nameplates",
    ["镜头"]="Camera",["画面"]="Display",["战斗文字"]="Combat text",["增强功能"]="Features",
    ["拾取设置"]="Loot",["视觉设置"]="Visuals",["声音设置"]="Sound",
}
local function title(key) return L(key,titles[key] or key) end
local function group(obj,label)
    return {name=label,pick=title(label),object=obj,ids={}}
end
local function common(obj,items)
    local groups={}
    for _,pair in ipairs(items) do
        local g=group(obj,pair[1])
        for key in string.gfind(pair[2],"%S+") do table.insert(g.ids,obj.name.."."..key) end
        table.insert(groups,g)
    end
    return groups
end
function E:Register()
    for _,name in ipairs(self.names) do
        local obj=W.objects[name] or {name=name,section="模块与扩展"}
        W.objects[name]=obj
        self.pages[name]=obj
        obj.extension=true
        obj.common=common(obj,G.ExtensionCommon[name])
        obj.groups={}
        if name=="SuperWoW" then
            obj.groups=common(obj,{
                {"增强功能","castTracking macroExtend spellLink mouseoverCast guidCombatText enchantLink chatBubbles"},
                {"视觉设置","fov selectionCircleStyle"},{"拾取设置","clickthrough lootSparkle"},
                {"声音设置","backgroundsound uncapSounds"},
            })
        else
            for _,items in ipairs(G.ExtensionOptions[name]) do
                local g=group(obj,items[1])
                table.insert(obj.groups,g)
                for i=2,table.getn(items) do
                    local d=items[i]
                    local en=G.ExtensionEN and G.ExtensionEN[d[1]]
                    local r=S:Add(name,d[1],1,g.name,L(d[2],en or d[1]),"")
                    r.extension=d
                    G.SettingTiers[r.id]="keep"
                    r.legacy=d[2]
                    table.insert(g.ids,r.id)
                end
            end
        end
        for _,g in ipairs(obj.groups) do
            for _,id in ipairs(g.ids) do W.routes[id]=g end
        end
    end
    self:Refresh()
    local events=CreateFrame("Frame")
    events:RegisterEvent("ADDON_LOADED")
    events:SetScript("OnEvent",function()
        local m
        if arg1=="NampowerConfig" then m="Nampower"
        elseif arg1=="UnitXP_SP3_Addon" then m="UnitXP" end
        if not m or not W.base.mainFrame:IsShown() then return end
        E:Scan(m)
        if W.current and not W.modal:IsShown() and
            (W.searching or W.current.name==m or W.current.name=="我的收藏" or W.current.name=="诊断") then
            W:Refresh()
        end
    end)
end
local function selectGroup(button)
    local obj=W.current
    obj.part=button.part
    W:Open(obj.name)
    W.base:SyncScrollRange(0)
end
function E:Tabs(obj,y,id)
    if id and W.routes[id] and W.routes[id].object==obj then obj.part=W.routes[id] end
    if not obj.strip then
        obj.strip=CreateFrame("Frame",nil,W.content)
        obj.buttons={}
        for i=0,table.getn(obj.groups) do
            local part=obj.groups[i]
            local text=title(part and part.name or "常用")
            local b=DFUI.tools.CreateButton(obj.strip,text,80,28,true)
            b.part,b.caption=part,text
            b:SetScript("OnClick",function() selectGroup(b) end)
            table.insert(obj.buttons,b)
        end
    end
    local width=math.floor((W.listWidth-12)/table.getn(obj.buttons))
    for i,b in ipairs(obj.buttons) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",obj.strip,"TOPLEFT",6+(i-1)*width,0)
        b:SetWidth(width-3)
        b.text:SetText(b.caption)
        G.SettingsSkin.Tab(b,b.part==obj.part)
        W:Font(b.text,13,width-9)
    end
    return W:Place(obj.strip,y,32)
end
local function reset(obj)
    local spec={ids={},title=obj.name}
    local values,before={},{}
    for _,g in ipairs(obj.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            if r and (r.extension or r.widget) and not S:Blocked(r) and not S:Conflict(r) and S:Different(r) then
                before[id],values[id]=S:Values(r)
                table.insert(spec.ids,id)
            end
        end
    end
    local n=table.getn(spec.ids)
    if n==0 then return W:Feedback(L("没有可恢复的设置","Nothing to reset")) end
    local db=DFUI.tempDB
    W:Ask(nil,obj.name.."  ·  "..string.format(L("恢复 %d 项默认值？","Reset %d settings?"),n),function()
        if obj.name~="SuperWoW" then E:Scan(obj.name) end
        for _,id in ipairs(spec.ids) do
            local r=S.entries[id]
            if W.current~=obj or db~=DFUI.tempDB or S:Blocked(r) or S:Values(r)~=before[id] then
                W:Refresh()
                return W:Feedback(L("设置已变化，请重新确认","Settings changed. Check again."))
            end
        end
        W:ApplyCombo(spec,values,L("恢复默认值","Reset"))
        W:Refresh()
    end)
end
function E:Begin(obj,y,id)
    if obj.name=="SuperWoW" then
        self:CheckSuper()
        local status=G.SuperWoW and G.SuperWoW.status
        y=W:Line(y,status and status:GetText() or missing,"自动拾取",function() S:Jump(S.entries["Loot.autoloot"]) end)
    else
        self:Scan(obj.name)
        W.fps:SetText(obj.summary)
        W:Font(W.fps,13,395)
        W.fps:Show()
        W.scope:SetText(L("客户端扩展","Client extension"))
        local function manage()
            local _,fn=owner(obj.name)
            if fn and fn==obj.open then
                local ok=pcall(fn,"")
                if not ok then W:Feedback(unavailable,"error") end
            end
        end
        if obj.manager and not obj.store then
            y=W:Line(y,L("配套插件管理中，DFUI 仅读取当前值。","Managed by companion. Values are read only."),obj.cmd,manage,L("刷新","Refresh"),function() W:Refresh() end)
        end
    end
    y=self:Tabs(obj,y,id)
    return y,obj.part and {obj.part} or obj.common
end
function E:Footer(obj,y)
    local n=0
    for _,g in ipairs(obj.groups) do
        for _,id in ipairs(g.ids) do
            local r=S.entries[id]
            if r and (r.extension or r.widget) and not S:Blocked(r) and not S:Conflict(r) then n=n+1 end
        end
    end
    if (obj.manager and not obj.store) or (n==0 and obj.name=="SuperWoW") then return y end
    if n==0 then return W:Line(y,L("未检测到可调整的选项","No editable settings"),L("刷新","Refresh"),function() W:Refresh() end) end
    local info=obj.name=="SuperWoW" and "" or L("直接调整当前客户端，不写入档案。","Applies to this client, outside profiles.")
    if obj.store then info=L("同步保存至","Saved to").." "..obj.manager end
    local refresh
    if obj.name~="SuperWoW" then refresh=L("刷新","Refresh") end
    return W:Line(y,info,L("恢复默认值","Reset defaults"),function() reset(obj) end,refresh,function() W:Refresh() end)
end
function E:Diagnostics(y)
    self:Refresh()
    y=W:SectionLine(y,L("客户端扩展","Client extensions"))
    for _,name in ipairs(self.names) do
        local dest=name
        local state=self.pages[name].summary or (SUPERWOW_VERSION and "v"..tostring(SUPERWOW_VERSION) or missing)
        y=W:Line(y,name.."  ·  "..state,L("设置","Settings"),function() W:Open(dest) end)
    end
    return W:Line(y,"VfPatcher.dll  /  VanillaMultiMonitorFix.dll  ·  "..L("请查看 twloader.log 确认加载","Check twloader.log for load status"))
end

-- Publish only the fully initialized module. The settings workspace may
-- also be loaded on a client that hasn't picked up the new TOC files yet.
G.Extensions=E
