-- On-demand count sampling. One Lua hook per thread. Never chain another
-- addon's hook or remove one which took over while this window was open.
local P={}
DFUI.Profiler=P
local window,session
local step,span,limit=5000,30,60
local function owner(s,src)
    if not src or src=="=[C]" then return end
    local cached=s.sources[src]
    if cached then return cached end
    local _,_,name=string.find(src,"[Aa]dd[Oo]ns[/\\]([^/\\]+)[/\\]")
    if not name and (string.find(src,"FrameXML",1,true) or string.find(src,"GlobalXML",1,true)) then
        name="FrameXML"
    end
    -- Do not retain dynamically compiled script text.
    if name and string.len(src)<256 then s.sources[src]=name end
    return name
end

local function collect(s)
    -- collect -> pcall -> sample -> interrupted code
    local info=s.info(4,"S")
    local src=info and info.source
    if src==s.self then return end
    local name=owner(s,src)
    if not name then
        local caller=s.info(5,"S")
        if caller and caller.source==s.self then return end
        name=owner(s,caller and caller.source) or "?"
    end
    local second=math.floor(GetTime()-s.start)
    local i=math.mod(second,span)+1
    local slot=s.slots[i]
    if not slot or slot.second~=second then
        slot={second=second,counts={}}
        s.slots[i]=slot
    end
    slot.counts[name]=(slot.counts[name] or 0)+1
end

local function sample()
    local s=session
    if not s or not s.live or s.failed then return end
    if not pcall(collect,s) then s.failed=true end
end

local function restore(s)
    if not s.setup then return true end
    pcall(s.setup)
    local ok,hook,mask,count=pcall(s.get)
    return ok and hook=="external hook" and mask=="c" and count==0
end

function P:Stop()
    local s=session
    if not s then return end
    s.live=false
    -- Leave an unverifiable hook inert. Never clear a replacement hook.
    session=nil
    local ok,hook=pcall(s.get)
    if not ok then return "reload" end
    if hook==sample then
        pcall(s.set)
        ok,hook=pcall(s.get)
        if not ok or hook or not restore(s) then return "reload" end
    elseif hook or not restore(s) then
        return s.setup and "reload" or "busy"
    end
end

function P:Start()
    if session then return "busy" end
    local d=debug
    if type(d)~="table" or type(d.getinfo)~="function" or type(d.gethook)~="function"
        or type(d.sethook)~="function" then return "unsupported" end
    local ok,hook,mask,count=pcall(d.gethook)
    if not ok then return "unsupported" end
    local setup
    if hook then
        -- Only the client call hook can be reinstalled via SetupHook.
        if hook~="external hook" or mask~="c" or count~=0 or type(SetupHook)~="function" then return "busy" end
        local valid,origin=pcall(d.getinfo,SetupHook,"S")
        if not valid or not origin or (origin.source~="_g" and origin.source~="@_g"
            and origin.source~="=_g") then return "busy" end
        setup=SetupHook
    end
    local valid,info=pcall(d.getinfo,sample,"S")
    if not valid or not info or not info.source then return "unsupported" end
    session={info=d.getinfo,get=d.gethook,set=d.sethook,setup=setup,self=info.source,
        slots={},sources={},start=GetTime()}
    local installed=pcall(d.sethook,sample,"",step)
    local checked,current,events,period=pcall(d.gethook)
    if not installed or not checked or current~=sample or events~="" or period~=step then
        if checked and current==hook then session=nil
        else return self:Stop() or "unsupported" end
        return "unsupported"
    end
    session.live=true
end

local function higher(a,b)
    if a.n==b.n then return a.name<b.name end
    return a.n>b.n
end
function P:Read()
    local s=session
    if not s or not s.live then return end
    local ok,current=pcall(s.get)
    if not ok or current~=sample then return end
    local elapsed=math.max(0,GetTime()-s.start)
    local cutoff=math.floor(elapsed)-span
    local totals,rows,total={},{},0
    for _,slot in pairs(s.slots) do
        if slot.second>cutoff then
            for name,n in pairs(slot.counts) do
                totals[name]=(totals[name] or 0)+n
                total=total+n
            end
        end
    end
    for name,n in pairs(totals) do table.insert(rows,{name=name,n=n,share=n/total}) end
    table.sort(rows,higher)
    return rows,total,math.min(span,math.floor(elapsed))
end

local messages={timeout="采样已结束",busy="调试接口已占用",unsupported="客户端不支持指令采样",reload="调试接口恢复失败，请重载界面"}
local function stop(f,reason)
    f:SetScript("OnUpdate",nil)
    local err=P:Stop() or reason
    if err then
        f.status:SetText(DFUI.L(messages[err]))
        if err=="reload" then DEFAULT_CHAT_FRAME:AddMessage("DFUI  "..DFUI.L(messages[err])) end
    end
end
local function draw(f)
    local rows,total,seconds=P:Read()
    if not rows then stop(f,"busy") return end
    local count=table.getn(rows)
    f.offset=math.min(math.max(0,count-8),math.max(0,f.offset))
    f.status:SetText(seconds.." / 30 s    ·    "..total.." "..DFUI.L("采样点"))
    f.page:SetText(count>8 and (f.offset+1).."–"..(f.offset+8).." / "..count or "")
    for i,r in ipairs(f.rows) do
        local item=rows[f.offset+i]
        if item then
            r.name:SetText(item.name=="?" and DFUI.L("未归属") or item.name)
            r.value:SetText(string.format("%.1f%%",100*item.share))
            r.bar:SetWidth(math.max(1,282*item.share))
            r.bar:Show()
        else
            r.name:SetText("") r.value:SetText("") r.bar:Hide()
        end
    end
end

local obstacles={}
-- Try the saved point first, then the edges of the screen and of occupied
-- rectangles. An automatic move never becomes the preferred drag position.
local function position(f)
    if f.dragging then return true end
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local w,h=f:GetWidth()*scale,f:GetHeight()*scale
    local saved=DFUI_CUR_PROFILE.__profilerPoint
    DFUI.HUDReservations(obstacles,true)
    local function place(x,y)
        if not DFUI.HUDFree(obstacles,x,y,w,h,sw,sh,8) then return end
        if f.autoX~=x or f.autoY~=y or f.autoScale~=scale then
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale,(y+h)/scale)
            f.autoX,f.autoY,f.autoScale=x,y,scale
        end
        return true
    end
    if type(saved)=="table" and type(saved.x)=="number" and type(saved.y)=="number"
        and place(math.max(8,math.min(sw-w-8,saved.x*scale)),
            math.max(8,math.min(sh-h-8,saved.y*scale-h))) then return true end
    local function column(x)
        if x<8 or x+w>sw-8 then return end
        if place(x,(sh-h)/2+30) or place(x,sh-h-8) or place(x,8) then return true end
        for i=1,obstacles.n do
            local b=obstacles[i]
            if place(x,b.t+8) or place(x,b.b-h-8) then return true end
        end
    end
    if column(24) or column(sw-w-24) or column(8) or column(sw-w-8) then return true end
    for i=1,obstacles.n do
        local b=obstacles[i]
        if column(b.r+8) or column(b.l-w-8) then return true end
    end
    if f:IsShown() then stop(f) f:Hide() end
    DEFAULT_CHAT_FRAME:AddMessage("DFUI  "..DFUI.L("空间不足，未显示采样窗口。"))
end

local function update(f)
    if not session or session.failed then stop(f,"unsupported") return end
    local now=GetTime()
    if now<f.nextDraw and now>=session.start then return end
    if not position(f) then return end
    f.nextDraw=now+1
    local done=now-session.start>=limit or now<session.start
    draw(f)
    if done and session then stop(f,"timeout") end
end
local function safeUpdate()
    if not pcall(update,window) then stop(window,"unsupported") end
end

local function create()
    local f=DFUI.CreatePaperDollFrame("DFUIProfiler",UIParent,322,292,2)
    f:Hide()
    DFUI.SetWindowLayer(f)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnHide",function() stop(f) end)
    DFUI.SetPanelDrag(f,nil,function(frame,x,y)
        frame.dragging,frame.autoX=nil,nil
        if x and y then
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x,y)
            DFUI_CUR_PROFILE.__profilerPoint={x=x,y=y}
            if frame:IsShown() then position(frame) end
        end
    end)
    DFUI:GetEnv().HookScript(f,"OnDragStart",function() f.dragging=true end)
    if UISpecialFrames then table.insert(UISpecialFrames,"DFUIProfiler") end
    local title=f:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(f,title,nil,{font=DFUI.Typography.face})
    title:SetText(DFUI.L("Lua 指令采样占比"))
    DFUI.CreateRedButton(f,"close",function() f:Hide() end,f)
    local function label(role,x,y,width,right)
        local text=DFUI.Typography.Apply(f:CreateFontString(nil,"OVERLAY"),role)
        text:SetPoint("LEFT",f,"TOPLEFT",x,-y)
        text:SetJustifyH(right and "RIGHT" or "LEFT")
        text:SetWidth(width)
        text:SetHeight(20)
        return text
    end
    f.status=label("groupTitle",20,45,282)
    f.page=label("note",207,45,95,true)
    f.rows={}
    for i=1,8 do
        local y=48+i*24
        local bar=f:CreateTexture(nil,"ARTWORK")
        bar:SetPoint("LEFT",f,"TOPLEFT",20,-y)
        bar:SetHeight(19)
        bar:SetTexture(.18,.53,.72,.48)
        f.rows[i]={name=label("body",25,y,208),value=label("body",235,y,62,true),bar=bar}
    end
    f.hint=label("note",20,268,282)
    f.hint:SetText(DFUI.L("滚轮翻页，关闭或满 60 秒停止"))
    f:SetScript("OnMouseWheel",function()
        if session and session.live then
            f.offset=f.offset-arg1 f.nextDraw=0 safeUpdate()
        end
    end)
    f:RegisterEvent("PLAYER_LOGOUT")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:SetScript("OnEvent",function() stop(f) f:Hide() end)
    return f
end

function P:Toggle()
    if not window then window=create() end
    local f=window
    if f:IsShown() then f:Hide() return end
    if not position(f) then return end
    f.offset=0
    f.page:SetText("")
    for _,r in ipairs(f.rows) do r.name:SetText("") r.value:SetText("") r.bar:Hide() end
    f:Show()
    if DFUI.WearLayoutChanged then DFUI.WearLayoutChanged() end
    local err=self:Start()
    if err then f.status:SetText(DFUI.L(messages[err])) return end
    f.nextDraw=0
    f:SetScript("OnUpdate",safeUpdate)
    safeUpdate()
end
DFUI.Tweaks:Login(function()
    DFUI.Tweaks:RegisterCommand("/dfperf","DFUIPERF",function() P:Toggle() end,true)
end)
