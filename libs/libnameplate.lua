-- WorldFrame buttons are recycled. A binding lasts only until hide, loss of
-- ownership, or a change of identity. Keep the client's regions as data sources.
local P={plates={},count=-1,nextScan=0,visibility={}}
DFUI_Libs.libnameplate=P
function P:External()
    return ShaguPlates or (pfUI and pfUI.nameplates)
end

-- The renderer and the Ui module are installed at login. Keep their current
-- ownership while reload-only settings are staged. Child switches stay live.
function P:RememberLogin()
    if self.loadedMode then return end
    local c,ui=DFUI.tempDB.Nameplates,DFUI.tempDB.Ui
    self.loadedMode=c and c.enabled and c.renderMode or "off"
    self.uiEnabled=ui and ui.enabled or false
end

function P:Mode()
    if self:External() then return "external" end
    local c,N=DFUI.tempDB.Nameplates,DFUI.Tweaks
    local mode=self.loadedMode or (c and c.enabled and c.renderMode)
    if not c or not mode or mode=="off" then return "off" end
    if not (N:Own(6) and N:Own(13) and N:Own(14)) then return "external" end
    if mode=="full" then return "full" end
    if c.matchScale or c.classColor or c.castbar then return "basic" end
    return "off"
end

local function inspect(p)
    if p:GetObjectType()~="Button" then return end
    local border,glow,name,level,icon,raid=p:GetRegions()
    if not border or border:GetObjectType()~="Texture" or border:GetTexture()~="Interface\\Tooltips\\Nameplate-Border" then return end
    local health,cast=p:GetChildren()
    if not health or health:GetObjectType()~="StatusBar" or not name or name:GetObjectType()~="FontString"
        or not level or level:GetObjectType()~="FontString" then return end
    if cast and cast:GetObjectType()~="StatusBar" then cast=nil end
    local d={parent=p,health=health,cast=cast,border=border,glow=glow,label=name,levelLabel=level,
        levelIcon=icon,raidIcon=raid,serial=0,scale=p:GetScale(),w=p:GetWidth(),h=p:GetHeight()}
    -- Reuse the hook and overlay after temporary removal from WorldFrame.
    p.dfuiPlateData=d
    -- Rebind after the client has populated all visible buttons, including twins.
    DFUI.env.HookScript(p,"OnShow",function()
        if not P.active then return end
        P.refreshPending=true
        if P.plates[p]~=d then P.nextScan=0 end
        if P.active=="full" and P:Mode()=="full" and DFUI.Plates.active then
            P:BeginReveal(d)
        end
    end)
    DFUI.env.HookScript(p,"OnHide",function()
        -- A different button can replace this one without changing the
        -- child count. Also reconsider remaining same-name plates immediately.
        if P.active then P.refreshPending,P.nextScan=true,0 end
        local keepArt=P.active=="full" and P.plates[p]==d and P:Mode()=="full"
        if P.EndReveal then P:EndReveal(d,keepArt) end
        if d.reset then d.reset(keepArt) end
        if p.Arrow then p.Arrow:Hide() end
    end)
    return d
end
function P:Scan()
    local count=WorldFrame:GetNumChildren()
    if count~=self.count or GetTime()>=self.nextScan then
        self.nextScan=GetTime()+1
        self.count=count
        local found={}
        for _,p in ipairs({WorldFrame:GetChildren()}) do
            found[p]=self.plates[p] or p.dfuiPlateData or inspect(p)
        end
        for p,d in pairs(self.plates) do
            if not found[p] then
                if d.reset then d.reset() end
                if p.Arrow then p.Arrow:Hide() end
            end
        end
        self.plates=found
    end
    return self.plates
end

-- Save only settings we actually own. A key binding can override a decision
-- until the next applicable edge. Do not reassert it on every timer tick.
local function apply(side,key,show,hide,wanted,edge)
    if not show or not hide then return end
    local v=P.visibility[side]
    if wanted==nil then
        if v and (not not _G[key])==v.last then
            if v.before then show() else hide() end
            _G[key]=v.before
        end
        P.visibility[side]=nil
        return
    end
    if not v then v={before=_G[key]} P.visibility[side]=v end
    if v.last==wanted and not edge then return end
    v.last=wanted
    if wanted then _G[key]=true show() else _G[key]=nil hide() end
end

function P:Visibility(edge)
    local mode=self:Mode()
    local full=mode=="full" and DFUI.Plates.active
    local c=full and full.config or DFUI.tempDB.Nameplates or {}
    local ui=DFUI.tempDB.Ui
    if mode=="external" then
        self.visibility.hostile,self.visibility.friendly=nil,nil
        return
    end
    local enabled=self.uiEnabled
    if enabled==nil then enabled=ui and ui.enabled end
    local combatOnly=enabled and ui and ui.showPlates
    local hostile,friendly
    if full then
        if c.showHostile~="inherit" then hostile=c.showHostile=="show" end
        if c.showFriendly~="inherit" then friendly=c.showFriendly=="show" end
    end
    if combatOnly and hostile~=false then hostile=not not self.inCombat end
    local world=edge=="world"
    apply("hostile","NAMEPLATES_ON",ShowNameplates,HideNameplates,hostile,
        world or (combatOnly and edge=="combat") or self.lastEnemy~=c.showHostile or self.lastCombatOnly~=combatOnly)
    apply("friendly","FRIENDNAMEPLATES_ON",ShowFriendNameplates,HideFriendNameplates,friendly,world or self.lastFriend~=c.showFriendly)
    self.lastEnemy,self.lastFriend,self.lastCombatOnly=c.showHostile,c.showFriendly,combatOnly
    if self.liveFriends~=FRIENDNAMEPLATES_ON or self.liveEnemies~=NAMEPLATES_ON then
        self.liveFriends,self.liveEnemies=FRIENDNAMEPLATES_ON,NAMEPLATES_ON
        if self.onVisibilityChanged then self.onVisibilityChanged() end
    end
end

function P:WatchVisibility()
    self:RememberLogin()
    local mode,ui=self:Mode(),DFUI.tempDB.Ui
    local combat=mode~="external" and self.uiEnabled and ui and ui.showPlates
    local want=combat and "combat" or (mode=="full" and DFUI.Plates.active and "world") or nil
    if self.watching==want then self:Visibility() return end
    if self.visibilityFrame then self.visibilityFrame:UnregisterAllEvents() end
    if not want then
        self.watching=nil
        self:Visibility()
        return
    end
    if not self.visibilityFrame then
        local f=CreateFrame("Frame")
        self.visibilityFrame=f
        f:SetScript("OnEvent",function()
            if event=="PLAYER_ENTERING_WORLD" then
                P.inCombat=UnitAffectingCombat and UnitAffectingCombat("player")
                P:Visibility("world")
            else
                P.inCombat=event=="PLAYER_REGEN_DISABLED"
                P:Visibility("combat")
            end
        end)
    end
    local f=self.visibilityFrame
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    if combat then
        f:RegisterEvent("PLAYER_REGEN_DISABLED")
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
        self.inCombat=UnitAffectingCombat and UnitAffectingCombat("player")
    end
    self.watching=want
    self:Visibility()
end
