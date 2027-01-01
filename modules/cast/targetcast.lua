local N,C,U=DFUI.Tweaks,DFUI_Libs.libcast,DFUI_Libs.libunitscan
DFUI:NewMod("TargetCast",25,function()
    N:Login(function()
        if not N:Own(16) then return end
        local bar=C:Bar(TargetFrame,126,14,true)
        DFUI.targetCastbar=bar
        DFUI.Typography.Apply(bar.label,"barValue",nil,nil,DFUI.Typography.secondary)
        if DFUI_AuraAnchor_Target then
            bar:SetPoint("TOPRIGHT",DFUI_AuraAnchor_Target,"TOPRIGHT",0,0)
        else
            bar:SetPoint("TOPRIGHT",TargetFrame,"TOPRIGHT",-100,-68)
        end
        local reserved=17
        local function reserve()
            local space=bar:IsVisible() and reserved or 0
            if DFUI.targetCastSpace~=space then
                DFUI.targetCastSpace=space
                if DFUI.RefreshTargetAuras then DFUI.RefreshTargetAuras() end
            end
        end
        bar:SetScript("OnShow",reserve)
        bar:SetScript("OnHide",reserve)
        local previousName=UnitName("target")
        local attachedAfter=C.serial
        local function forgetEstimate(name)
            local estimate=name and C.casts["n:"..name]
            -- A target change cannot transfer a log estimate. Its original
            -- nameplate may still be visible with the same binding.
            if estimate then estimate.leftTarget=true end
        end
        local f=CreateFrame("Frame")
        local update,pending,retired
        local function cancelRetry()
            if pending then
                pending=nil
                f:SetScript("OnUpdate",nil)
            end
        end
        -- Never retain a guessed caster or resurrect a cancelled serial.
        -- Re-read the selected unit and the live cast table on recovery.
        local function retry()
            if not pending or not next(C.casts) or GetTime()>=pending then cancelRetry() return end
            if U:Guid("target") or not UnitName("target") or UnitIsDeadOrGhost("target") then update() end
        end
        local function waitForGuid()
            if pending then return end
            local now=GetTime()
            for _,cast in pairs(C.casts) do
                if cast.finish>(pending or now) then pending=cast.finish end
            end
            if pending then f:SetScript("OnUpdate",retry) end
        end
        update=function()
            local name=UnitName("target")
            if name and name~=previousName then
                forgetEstimate(previousName)
                previousName=name
            end
            local guid=U:Guid("target")
            if not name or UnitIsDeadOrGhost("target") or not N:Own(16) or not DFUI.tempDB.TargetCast.showBar then
                cancelRetry()
                bar:Bind(nil)
                if name and UnitIsDeadOrGhost("target") then
                    -- A death flag may lead GUID recovery. Retire this
                    -- selection's earlier serials without guessing a unit.
                    retired=C.serial
                    C:Clear(guid)
                    local estimate=C.casts["n:"..name]
                    if estimate and not estimate.leftTarget and U:Unique(name) then C:Clear(estimate.key) end
                end
                return
            end
            if C.enhanced and not guid and next(C.casts) then
                bar:Bind(nil)
                waitForGuid()
                return
            end
            cancelRetry()
            local cast=C:Get(guid,name,"target")
            if not cast and C.casts["n:"..name] and not U:Unique(name) then forgetEstimate(name) end
            -- Plates can keep tracking while this bar is detached. A log
            -- estimate from that interval is safe only on the same binding.
            if cast and ((retired and cast.serial<=retired) or cast.leftTarget or (cast.estimated and cast.serial<=attachedAfter
                and cast.targetGeneration~=U.targetGeneration)) then cast=nil end
            -- 选中目标前的估算只在原姓名板仍绑定时可信。姓名板已消失或换绑，
            -- 同名目标可能是另一个单位。已经显示的读条不受之后姓名板隐藏影响。
            if cast and cast~=bar.cast and cast.plate and cast.binding~=cast.plate.serial
                and cast.targetGeneration~=U.targetGeneration then cast=nil end
            bar:Bind(cast)
        end
        local function changed(key)
            local guid=U:Guid("target")
            if pending and not guid and C.casts[key] then
                pending=math.max(pending,C.casts[key].finish)
            elseif not key or (bar.cast and bar.cast.key==key) or key==guid
                or (C.enhanced and not guid and (pending or C.casts[key]) and UnitName("target")) then
                update()
            elseif type(key)=="string" and string.sub(key,1,2)=="n:"
                and UnitName("target")==string.sub(key,3) then update() end
        end
        f:SetScript("OnEvent",function()
            if event=="PLAYER_TARGET_CHANGED" then
                cancelRetry()
                retired=nil
                forgetEstimate(previousName)
                previousName=UnitName("target")
                update()
            elseif not bar.cast and not next(C.casts) and event~="UNIT_NAME_UPDATE" then return
            elseif event=="UPDATE_MOUSEOVER_UNIT" or arg1=="target"
                or (bar.cast and arg1 and UnitIsUnit(arg1,"target")) then update() end
        end)
        local active,ready
        local function sync()
            local on=N:Own(16) and DFUI.tempDB.TargetCast.showBar
            if on and not active then
                previousName=UnitName("target")
                attachedAfter,retired=C.serial,nil
                U:Start("TargetCast",ready)
                C:Track(changed,true)
                f:RegisterEvent("PLAYER_TARGET_CHANGED")
                f:RegisterEvent("UNIT_NAME_UPDATE")
                f:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
                f:RegisterEvent("UNIT_HEALTH")
                f:RegisterEvent("UNIT_FLAGS")
                active=true
            elseif active and not on then
                cancelRetry()
                f:UnregisterAllEvents()
                C:Track(changed,false)
                U:Stop("TargetCast")
                active=nil
            end
            if on then update() else bar:Bind(nil) end
        end
        DFUI:NewCallbacks("TargetCast",{showBar=sync})
        if DFUI.hudParts then
            local texture="Interface\\Icons\\Spell_Frost_FrostBolt02"
            local function live() return bar:IsVisible() end
            DFUI.hudParts:Bind({id="TargetCast",label="目标施法条",category=6,parent="TargetFrame",
                settings="TargetCast.showBar",page="TargetCast.showBar",live=live,
                fields={{"width","宽度",126,50,400},{"height","高度",14,6,60},{"font","文字大小",DFUI.Typography.secondary,6,32},{"icon","图标大小",14,8,64}},
                apply=function(x,y,s,v)
                    local w,h,i=v.width or 126,v.height or 14,v.icon or 14
                    bar:SetScale(s)
                    bar:SetWidth(w) bar:SetHeight(h)
                    bar.icon:SetWidth(i) bar.icon:SetHeight(i)
                    bar.label:SetWidth(w-2) bar.label:SetHeight(math.max(h,v.font or 0))
                    DFUI.Typography.Apply(bar.label,"barValue",nil,nil,v.font or DFUI.Typography.secondary)
                    if bar.spark then bar.spark:SetHeight(h*1.25) end
                    local k=DFUI:UIParentToFrameScale(bar)
                    bar:ClearAllPoints()
                    if DFUI_AuraAnchor_Target then
                        bar:SetPoint("TOPRIGHT",DFUI_AuraAnchor_Target,"TOPRIGHT",x*k,y*k)
                    else
                        bar:SetPoint("TOPRIGHT",TargetFrame,"TOPRIGHT",x*k-100/s,y*k-68/s)
                    end
                    reserved=math.ceil((h+math.max(0,i-h)/2)/k)+3
                    reserve()
                end,
                rect=function(v)
                    local k=DFUI:UIParentToFrameScale(bar)
                    return bar,"RIGHT","RIGHT",0,0,((v.width or 126)+(v.icon or 14)+1)/k,math.max(v.height or 14,v.icon or 14)/k
                end,
                preview=function(d,get,z)
                    local w,h,i=get("width")*z,get("height")*z,get("icon")*z
                    d.tile(-i-1,(i-h)/2,i,i,texture)
                    d.box(0,0,w,h,.18,.15,.1,.95)
                    d.box(0,0,w*.68,h,.9,.63,.1,1)
                    d.text(DFUI.L("目标施法条"),0,0,w,h,get("font")*z)
                end,
                paint=function(b,v)
                    if not b.sample then
                        b.sample=b:CreateTexture(nil,"ARTWORK")
                        b.sample:SetTexture(texture)
                        b.sample:SetPoint("LEFT",b,"LEFT",0,0)
                        b.fill=b:CreateTexture(nil,"ARTWORK")
                        b.fill:SetTexture(.9,.64,.1,.85)
                        b.fill:SetPoint("LEFT",b.sample,"RIGHT",1,0)
                    end
                    if live() then b.sample:Hide() b.fill:Hide() return end
                    local k=DFUI:UIParentToFrameScale(bar)
                    local size=(v.icon or 14)/k
                    b.sample:SetWidth(size) b.sample:SetHeight(size)
                    b.fill:SetWidth((v.width or 126)*.68/k) b.fill:SetHeight((v.height or 14)/k)
                    b.sample:Show() b.fill:Show()
                end})
        end
        ready=true
    end)
end)
