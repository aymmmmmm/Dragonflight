local N,C,U=DFUI.Tweaks,DFUI_Libs.libcast,DFUI_Libs.libunitscan
DFUI:NewMod("TargetCast",25,function()
    N:Login(function()
        if not N:Own(16) then return end
        local bar=C:Bar(TargetFrame,126,14,true)
        DFUI.Typography.Apply(bar.label,"barValue",nil,nil,DFUI.Typography.secondary)
        if DFUI_AuraAnchor_Target then
            bar:SetPoint("TOPRIGHT",DFUI_AuraAnchor_Target,"TOPRIGHT",0,0)
        else
            bar:SetPoint("TOPRIGHT",TargetFrame,"TOPRIGHT",-100,-68)
        end
        local function reserve()
            local space=bar:IsVisible() and 17 or 0
            if DFUI.targetCastSpace~=space then
                DFUI.targetCastSpace=space
                if DFUI.RefreshTargetAuras then DFUI.RefreshTargetAuras() end
            end
        end
        bar:SetScript("OnShow",reserve)
        bar:SetScript("OnHide",reserve)
        local function update()
            local name=UnitName("target")
            local guid=U:Guid("target")
            if not name or UnitIsDeadOrGhost("target") or not N:Own(16) or not DFUI.tempDB.TargetCast.showBar then
                bar:Bind(nil)
                if name and UnitIsDeadOrGhost("target") then C:Clear(guid) C:Clear("n:"..name) end
                return
            end
            bar:Bind(C:Get(guid,name))
        end
        table.insert(C.listeners,update)
        local f=CreateFrame("Frame")
        f:RegisterEvent("PLAYER_TARGET_CHANGED")
        f:RegisterEvent("UNIT_HEALTH")
        f:SetScript("OnEvent",function()
            if event=="PLAYER_TARGET_CHANGED" or arg1=="target" then update() end
        end)
        DFUI:NewCallbacks("TargetCast",{showBar=update})
    end)
end)
