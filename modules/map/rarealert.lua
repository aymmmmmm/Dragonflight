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

-- 10.1 AlertFrameSystems.xml 的场景通知。贴图与点击区分开，透明外沿不拦截鼠标。
local atlas=DFUI:GetInfoOrCons("media").."map\\scenarioparts.blp"
R.notices={}

local function build()
    local textured=DFUI.HUDTextureReady(atlas)
    local f
    if textured then
        f=CreateFrame("Frame","DFUI_RareAlert",UIParent)
    else
        -- 客户端运行时更新插件，新增贴图可能要重启后才能读取。
        f=DFUI.CreateRetailInset(UIParent,{name="DFUI_RareAlert",levelOffset=12})
        f.bg:SetVertexColor(.5,.45,.36)
    end
    R.notice=f
    f:Hide()
    f:ClearAllPoints()
    f:SetWidth(311) f:SetHeight(78)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    local function slice(layer,x,y,w,h)
        local t=f:CreateTexture(nil,layer)
        t:SetTexture(atlas)
        t:SetTexCoord(x/512,(x+w)/512,y/512,(y+h)/512)
        t:SetWidth(w) t:SetHeight(h)
        return t
    end
    local glow
    if textured then
        slice("BACKGROUND",330,1,47,52):SetPoint("LEFT",f,"LEFT",15,0)
        slice("BORDER",1,97,311,78):SetPoint("CENTER",f,"CENTER",0,0)
        glow=slice("ARTWORK",1,1,327,94)
        glow:SetPoint("CENTER",f,"CENTER",0,0)
    else
        glow=f:CreateTexture(nil,"BORDER")
        glow:SetTexture(1,1,1)
        glow:SetAllPoints(f)
    end
    glow:SetBlendMode("ADD")
    f.glow=glow
    function f:StopFlash()
        glow:Hide()
        self:SetScript("OnUpdate",nil)
    end
    f:StopFlash()
    local function pulse()
        local t=GetTime()-f.start
        if t>=.7 then f:StopFlash()
        else glow:SetAlpha(.48*math.min(t/.2,(.7-t)/.5)) end
    end
    function f:Flash(r)
        glow:SetVertexColor(1,r.elite and .41 or .8,.12)
        f.start=GetTime()
        pulse()
        glow:Show()
        f:SetScript("OnUpdate",pulse)
    end

    local icon=f:CreateTexture(nil,"OVERLAY")
    icon:SetPoint("CENTER",f,"LEFT",39,0)
    f.icon=icon
    local function line(role,size)
        local text=f:CreateFontString(nil,"OVERLAY")
        T.Apply(text,role,nil,nil,size)
        return text
    end
    f.rank=line("note",T.dense)
    f.rank:SetPoint("LEFT",f,"LEFT",76,10)
    f.name=line("rowMain",T.section)
    f.name:SetPoint("LEFT",f,"LEFT",76,-9)
    f.status=line("note",T.dense)
    f.status:SetPoint("RIGHT",f,"RIGHT",-30,-9)
    f.count=line("button",T.dense)
    f.count:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",60,16)

    -- 按下与释放之间可能有另一只稀有出现。关闭、翻页和选择都只操作原来那条。
    local function bind(button,action)
        local pressed,serial
        local function clear() pressed,serial=nil,nil end
        HookScript(button,"OnMouseDown",function()
            pressed=R.current
            serial=pressed and pressed.serial
        end)
        HookScript(button,"OnHide",clear)
        button:SetScript("OnClick",function()
            local r=pressed
            local valid=r and r==R.current and r.serial==serial
            clear()
            if valid and not button.dfDisabled then action(r) end
        end)
    end
    local choose=DFUI.CreateActionButton(f,78,DFUI.L("选择目标"),nil,26)
    choose:SetPoint("RIGHT",f,"RIGHT",-30,0)
    choose:SetLabel(DFUI.L("选择目标"),T.dense)
    f.choose=choose
    bind(choose,function(r)
        R:Choose(r,false)
        R:UpdateAlert()
    end)
    local close=DFUI.CreateRedButton(f,"close")
    close:SetPoint("TOPRIGHT",f,"TOPRIGHT",-6,-5)
    bind(close,function() R:AdvanceAlert(true) end)
    f.close=close
    local more=CreateFrame("Button",nil,f)
    more:SetWidth(46) more:SetHeight(46)
    more:SetPoint("CENTER",icon,"CENTER",0,0)
    more:SetScript("OnEnter",function() DFUI.tools.ShowPanelTip(more,"ANCHOR_LEFT",DFUI.L("下一页")) end)
    more:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    more:SetScript("OnHide",DFUI.tools.LeavePanelTip)
    bind(more,function() R:AdvanceAlert(false) end)
    f.more=more
    local info=CreateFrame("Frame",nil,f)
    info:SetPoint("LEFT",f,"LEFT",73,0)
    info:SetHeight(42)
    info:EnableMouse(true)
    info:SetScript("OnEnter",function()
        DFUI.tools.ShowPanelTip(info,"ANCHOR_RIGHT",R.current.name,f.fullRank,f.fullStatus)
    end)
    info:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    info:SetScript("OnHide",DFUI.tools.LeavePanelTip)
    f.info=info
    f:SetScript("OnHide",function() f:StopFlash() end)
    return f
end

function R:UpdateAlert()
    local r,f=self.current,self.notice
    if not r then return end
    local u,already=self:Selectable(r)
    local state=r.corpse and "已死亡" or r.dead and "确认死亡" or self.active[r.key]~=r and "目标离开" or
        already and "已选中" or not u and "请点击姓名板" or "选择目标"
    if f.state==state then return end
    f.state=state
    local canChoose=state=="选择目标"
    f.choose:SetEnabledDF(canChoose)
    f.fullStatus=DFUI.L(state)
    local w=78
    if canChoose then
        f.status:Hide()
        f.choose:Show()
    else
        f.choose:Hide()
        w=math.min(104,math.ceil(DFUI.MeasureWidth(f.fullStatus,f.status)))
        f.status:SetText(DFUI.TruncateToWidth(f.fullStatus,104,f.status))
        f.status:SetTextColor(unpack(already and T.green or T.hint))
        f.status:Show()
    end
    local available=311-76-30-w-8
    f.name:SetText(DFUI.TruncateToWidth(r.name,available,f.name))
    f.rank:SetText(DFUI.TruncateToWidth(f.fullRank,canChoose and available or 197,f.rank))
    f.info:SetWidth(canChoose and 127 or 208)
    if f.name:GetText()~=r.name or f.rank:GetText()~=f.fullRank or
        (not canChoose and f.status:GetText()~=f.fullStatus) then f.info:Show()
    else f.info:Hide() end
end

local function display(r)
    local f=R.notice or build()
    R.current=r
    f.state=nil
    f:StopFlash()
    if not r then f:Hide() return end
    f:ClearAllPoints()
    if PlayerFrame and PlayerFrame:IsVisible() then
        f:SetPoint("BOTTOMLEFT",PlayerFrame,"TOPLEFT",-10,4)
    else f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",35,157) end
    local size=r.elite and 45 or 36
    f.icon:SetWidth(size) f.icon:SetHeight(size)
    f.icon:SetTexture(R.Icon(r.elite))
    local level=r.level and r.level>0 and r.level or "??"
    f.fullRank="["..level.."] "..DFUI.L(r.elite and "稀有精英" or "稀有")
    f.rank:SetTextColor(unpack(r.elite and T.orange or T.pale))
    local other=table.getn(R.notices)-1
    if other>0 then
        f.count:SetText("+"..other)
        f.count:Show() f.more:Show()
    else f.count:Hide() f.more:Hide() end
    R:UpdateAlert()
    f:Show()
end

function R:AdvanceAlert(dismiss)
    local queue=self.notices
    local r=table.remove(queue)
    if not r then return end
    r.auto=nil
    if not dismiss then table.insert(queue,1,r) end
    display(queue[table.getn(queue)])
end

-- 短暂丢失姓名板后重见同一单位，恢复手动选择，保留原顺序与提示音冷却。
function R:RebindAlert(r)
    for i,old in ipairs(self.notices) do
        if old.key==r.key then
            self.notices[i]=r
            if old==self.current then display(r) end
            return
        end
    end
end

function R:Alert(r)
    -- Only the monster in the current alert can acquire a target.
    if self.current then self.current.auto=nil end
    local db=DFUI.tempDB.WorldMap
    local queue=self.notices
    for i,old in ipairs(queue) do
        if old.key==r.key then table.remove(queue,i) break end
    end
    table.insert(queue,r)
    display(r)
    if db.rareFlash then self.notice:Flash(r) end
    if db.rareSound then PlaySound(r.elite and "LevelUp" or "RaidWarning") end
end
