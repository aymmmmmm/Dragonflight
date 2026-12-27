local M=DFUI.Meter
local L=M.L
local function refresh()
    for _,w in ipairs(M.windows) do M:Draw(w) end
    M.dirty,M.threatDirty=false,nil
end
function M:Add(saved)
    local id=table.getn(self.windows)+1
    if id>3 then return end
    local w=table.remove(self.free) or self:MakeWindow()
    w.id=id
    w.cfg=saved and self:RestoreConfig(id,saved) or self:Config(id)
    if not saved then
        -- Deleting window two leaves window three where it was. Reuse a free slot.
        local modes={}
        for _,other in ipairs(self.windows) do modes[other.cfg.mode]=true end
        if modes[w.cfg.mode] then
            for _,mode in ipairs({"damage","healing","threat"}) do
                if not modes[mode] then w.cfg.mode=mode break end
            end
        end
        for slot=1,3 do
            local y=self:Config(slot).y
            local used=false
            for _,other in ipairs(self.windows) do
                local c=other.cfg
                if c.x>w.cfg.x-w.cfg.width and w.cfg.x>c.x-c.width
                    and y>c.y-c.height and y-w.cfg.height<c.y then used=true end
            end
            if not used then w.cfg.y=y break end
        end
    end
    self.windows[id]=w
    w.scope=w.cfg.overall and "overall" or "current"
    w.selected,w.offset,w.scroll,w.sticky,w.away=nil,0,0,nil,nil
    self.db[id]=w.cfg
    self:Place(w)
    self:Draw(w)
    return w
end
function M:Remove(w)
    if table.getn(self.windows)<=1 then return end
    self:Dismiss()
    if self.editing==w then self:EndEdit(false) end
    w.frame:Hide()
    w.details:Hide()
    table.remove(self.db,w.id)
    table.remove(self.windows,w.id)
    table.insert(self.free,w)
    for i,other in ipairs(self.windows) do other.id=i end
end

function M:Command(msg)
    local interaction=DFUI.Interaction
    if interaction and interaction.mode and interaction.mode==interaction.editor then
        interaction:Say(L("请先保存或取消当前布局。","Save or cancel the current layout first."))
        return
    end
    local _,_,cmd,id=string.find(string.lower(msg or ""),"^%s*(%a*)%s*(%d*)")
    local w=self.windows[tonumber(id) or 1]
    self:Dismiss()
    self:EndEdit(false)
    if cmd=="add" then
        if not self:Add() then DEFAULT_CHAT_FRAME:AddMessage(L("最多创建三个统计窗口。","Maximum of three windows.")) end
        return
    end
    if not w then return end
    if cmd=="edit" then self:Edit(w)
    elseif cmd=="reset" then self:Menu(w,"reset")
    elseif cmd=="hide" then
        for _,win in ipairs(self.windows) do
            if id=="" or w==win then win.cfg.visibility=4 end
        end
    elseif cmd=="" or cmd=="show" then
        for _,win in ipairs(self.windows) do
            if id=="" or w==win then
                win.cfg.pass,win.cfg.mini=false,false
                if id~="" or win.cfg.visibility==4 or win==w then win.cfg.visibility=1 end
                self:Place(win)
            end
        end
    else
        DEFAULT_CHAT_FRAME:AddMessage("/dfmeter [show | hide | edit | add | reset] [1-3]")
    end
    refresh()
end

local function resize(w)
    local x,y=GetCursorPosition()
    local scale=w.frame:GetEffectiveScale()
    local top,left=w.frame:GetTop(),w.frame:GetLeft()
    if not top or not left or not scale or scale<=0 then return end
    local width,height=M:ClampSize(x/scale-left,top-y/scale)
    local sw=DFUI:GetScreenSizeFor(UIParent)
    w.cfg.width,w.cfg.height,w.cfg.x=width,height,(left+width)*(w.cfg.hudScale or 1)-sw
    if M.editing==w then M:Preview() else M:Place(w) M:Draw(w) end
end

function M:Update()
    if self.leavingWorld then return end
    local now=GetTime()
    if self.resizing then
        if self.resizing.grip:IsVisible() then resize(self.resizing) else self.resizing=nil end
    end
    if now<(self.nextTick or 0) then
        if self.threatDirty or self.firstQueryAt and now>=self.firstQueryAt then
            local paint=self.threatDirty
            -- Validate the live identity again at paint time. Do not advance
            -- damage/healing statistics or bypass the query interval.
            if self.rosterDirty and self.received then self:Roster() self.rosterDirty=nil end
            self:Poll(now)
            if paint or self.threatDirty then self:DrawThreat() end
        end
        return
    end
    self.nextTick=now+.2
    if self.rosterDirty then self:Roster() self.rosterDirty=nil end
    self:Combat(now)
    self:Poll(now)
    for _,w in ipairs(self.windows) do
        if w.frame:IsShown() then self:Emphasis(w) end
        if w.selected and not w.sticky and MouseIsOver then
            if MouseIsOver(w.frame) or MouseIsOver(w.details) then w.away=nil
            elseif not w.away then w.away=now
            elseif now-w.away>.4 then w.selected=nil self.dirty=true end
        end
    end
    if self.dirty or self.active then refresh() end
end

local function rosterChanged(self)
    self.rosterDirty=true
    -- A reshuffle may follow a reply in the same frame. Prune departed
    -- members once before drawing, even if the statistics tick isn't due.
    if self.received then self.threatDirty=true end
end

function M:OnEvent(ev,a,b)
    if self.leavingWorld and ev~="PLAYER_ENTERING_WORLD" then return end
    if self.events[ev] then
        if self.rosterDirty then self:Roster() self.rosterDirty=nil end
        self:Parse(ev,a)
    elseif ev=="CHAT_MSG_ADDON" then self:Reply(b)
    elseif ev=="PLAYER_TARGET_CHANGED" then
        self:ClearThreat(true)
        -- Clear now. Poll once on the next frame if a live view needs data.
        self.threatDirty=self:DrawThreat()
    elseif ev=="UNIT_HEALTH" or ev=="UNIT_FLAGS" then
        if self.target and (a=="target" or (a and UnitIsUnit(a,"target"))) then
            self:CheckThreatTarget()
        end
    elseif ev=="UNIT_NAME_UPDATE" then
        if a=="target" then self:CheckThreatTarget() end
        if a and (a=="player" or a=="pet" or string.find(a,"^party") or string.find(a,"^raid")) then
            rosterChanged(self)
        end
    elseif ev=="PLAYER_DEAD" then self:Record("death",nil,self.player)
    elseif ev=="PLAYER_ENTERING_WORLD" or ev=="PLAYER_LEAVING_WORLD" then
        self.leavingWorld=ev=="PLAYER_LEAVING_WORLD"
        self:ClearThreat(true)
        self:DrawThreat()
        self:Finish(GetTime())
        self.fighting=false
        self.rosterDirty=true
    elseif ev=="PLAYER_REGEN_DISABLED" or ev=="PLAYER_REGEN_ENABLED" then
        self:Combat(GetTime())
    else
        rosterChanged(self)
        if ev=="PARTY_MEMBERS_CHANGED" or ev=="RAID_ROSTER_UPDATE" then self:CheckThreatTarget() end
    end
end

function M:Start()
    self.free={}
    self:BuildLog()
    self:Roster()
    self:Reset()
    local saved=DFUI_MeterDB
    self.db={}
    DFUI_MeterDB=self.db
    if type(saved)=="table" then
        for i=1,3 do
            if type(saved[i])=="table" then self:Add(saved[i]) end
        end
    end
    if not self.windows[1] then
        local cfg=self:Config(1)
        if IsAddOnLoaded("ShaguDPS") then
            cfg.visibility=4
            DEFAULT_CHAT_FRAME:AddMessage(L("DFUI 战斗统计已隐藏，输入 /dfmeter 显示。",
                "DFUI meter hidden alongside ShaguDPS. Type /dfmeter to show it."))
        end
        self:Add(cfg)
    end
    SLASH_DFUIMETER1="/dfmeter"
    SlashCmdList.DFUIMETER=function(msg) M:Command(msg) end
    local driver=self.driver
    for ev in pairs(self.events) do driver:RegisterEvent(ev) end
    for _,ev in ipairs({"CHAT_MSG_ADDON","PLAYER_DEAD","PLAYER_TARGET_CHANGED","PLAYER_ENTERING_WORLD",
        "PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UNIT_PET",
        "PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","UNIT_NAME_UPDATE","UNIT_HEALTH","UNIT_FLAGS"}) do
        driver:RegisterEvent(ev)
    end
    driver:SetScript("OnEvent",function() M:OnEvent(event,arg1,arg2) end)
    driver:SetScript("OnUpdate",function() M:Update() end)
end

DFUI:NewMod("Meter",2,function()
    local driver=CreateFrame("Frame")
    M.driver=driver
    if DFUI.loginQueue then
        DFUI:RunLogin(function() M:Start() end)
        return
    end
    driver:RegisterEvent("PLAYER_LOGIN")
    driver:SetScript("OnEvent",function()
        driver:UnregisterEvent("PLAYER_LOGIN")
        M:Start()
    end)
end)
