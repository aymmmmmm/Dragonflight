setfenv(1,DFUI:GetEnv())
local R,T=DFUI.Rares,DFUI.Typography

function R:Mark(d,r)
    local bar=d.mode=="full" and d.view and d.view.health or d.health
    if not bar then return end
    if d.rareOwner~=bar then
        if d.rareIcon then d.rareIcon:Hide() end
        d.rareOwner=bar
        bar.dfRareIcon=bar.dfRareIcon or bar:CreateTexture(nil,"OVERLAY")
        d.rareIcon=bar.dfRareIcon
        d.rareIcon:SetPoint("RIGHT",bar,"LEFT",-3,0)
    end
    local size=r.elite and 27 or 18
    d.rareIcon:SetWidth(size) d.rareIcon:SetHeight(size)
    d.rareIcon:SetTexture(R.Icon(r.elite))
    d.rareIcon:Show()
end

local function build()
    local f=DFUI.CreateRetailInset(UIParent,{name="DFUI_RareAlert",levelOffset=12})
    R.notice=f
    f:ClearAllPoints()
    f:SetWidth(314) f:SetHeight(54)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("HIGH")
    f.bg:SetVertexColor(.5,.45,.36)
    local icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("LEFT",f,"LEFT",3,0)
    f.icon=icon
    local glow=f:CreateTexture(nil,"BORDER")
    glow:SetAllPoints(f)
    glow:SetBlendMode("ADD")
    f.glow=glow
    function f:StopFlash()
        glow:Hide()
        self:SetScript("OnUpdate",nil)
    end
    local function pulse()
        local t=GetTime()-f.start
        if t>=1 then f:StopFlash()
        else glow:SetAlpha(.55*(1-t)) end
    end
    function f:Flash(r)
        glow:SetTexture(1,r.elite and .41 or .8,.12)
        f.start=GetTime()
        pulse()
        glow:Show()
        f:SetScript("OnUpdate",pulse)
    end
    local rank=f:CreateFontString(nil,"OVERLAY")
    rank:SetPoint("LEFT",f,"LEFT",50,10)
    T.Apply(rank,"note")
    local name=f:CreateFontString(nil,"OVERLAY")
    T.Apply(name,"rowMain")
    name:SetPoint("LEFT",f,"LEFT",50,-9)
    f.rank,f.name=rank,name
    local pressed
    local choose=DFUI.CreateActionButton(f,93,DFUI.L("选择目标"),function()
        local r=pressed
        pressed=nil
        if r and r==R.current and r.serial==f.pressSerial then
            R:Choose(r,false)
            R:UpdateAlert()
        end
    end,26)
    HookScript(choose,"OnMouseDown",function()
        pressed=R.current
        f.pressSerial=pressed and pressed.serial
    end)
    choose:SetPoint("RIGHT",f,"RIGHT",-24,0)
    f.choose=choose
    local mini=CreateFrame("Button",nil,f)
    mini:SetAllPoints(f)
    mini:SetScript("OnClick",function() R:Expand() end)
    f.mini=mini
    local close=DFUI.CreateActionButton(f,18,"×",function()
        if f.state=="live" then R:Fold()
        else R.current=nil f:Hide() end
    end,18)
    close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-3,-3)
    f.close=close
    f:SetScript("OnHide",function()
        pressed=nil
        f:StopFlash()
    end)
    return f
end

function R:Fold()
    local f=self.notice
    f.mini:Show() f.choose:Hide() f.rank:Hide() f.close:Hide()
    f:SetWidth(198) f:SetHeight(31)
    f.icon:SetWidth(29) f.icon:SetHeight(29)
    f.name:SetPoint("LEFT",f,"LEFT",35,0)
    f.name:SetText(DFUI.TruncateToWidth(self.current.name,154,f.name))
end
function R:Expand()
    local f=self.notice
    f.mini:Hide() f.choose:Show() f.rank:Show() f.close:Show()
    f:SetWidth(314) f:SetHeight(54)
    f.icon:SetWidth(43) f.icon:SetHeight(43)
    f.name:SetPoint("LEFT",f,"LEFT",50,-9)
    f.name:SetText(DFUI.TruncateToWidth(self.current.name,143,f.name))
    f.untilTime=GetTime()+DFUI.tempDB.WorldMap.rareDuration
end
function R:UpdateAlert()
    local r,f=self.current,self.notice
    if not r then return end
    local u,already=self:Selectable(r)
    local now=GetTime()
    local state=self.active[r.key]~=r and "gone" or already and "selected" or "live"
    if f.state~=state or f.available~=u then
        f.state,f.available=state,u
        if state~="live" then
            if f.mini:IsShown() then self.current=nil f:Hide() return end
            f.untilTime=now+1.5
        end
        f.choose:SetEnabledDF(u and not already)
        f.choose:SetLabel(DFUI.L(state=="gone" and "目标离开" or already and "已选中" or
            u and "选择目标" or "请点击姓名板"))
    end
    if now>=f.untilTime and not f.mini:IsShown() then
        if state~="live" then self.current=nil f:Hide()
        elseif not MouseIsOver or not MouseIsOver(f) then self:Fold() end
    end
end
function R:Alert(r)
    local db=DFUI.tempDB.WorldMap
    local f=self.notice or build()
    self.current=r
    f.state=nil
    f:ClearAllPoints()
    if PlayerFrame and PlayerFrame:IsVisible() then
        f:SetPoint("BOTTOMLEFT",PlayerFrame,"TOPLEFT",0,12)
    else f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",45,165) end
    f.icon:SetTexture(self.Icon(r.elite))
    local level=r.level and r.level>0 and r.level or "??"
    f.rank:SetText(DFUI.TruncateToWidth("["..level.."] "..DFUI.L(r.elite and "稀有精英" or "稀有"),143,f.rank))
    f.rank:SetTextColor(1,r.elite and .55 or .82,.12)
    self:Expand()
    f:Show()
    self:UpdateAlert()
    if db.rareFlash then f:Flash(r) else f:StopFlash() end
    if db.rareSound then PlaySound(r.elite and "LevelUp" or "RaidWarning") end
end
