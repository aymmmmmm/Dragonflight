DFUI:NewDefaults("ComboPoints", {
    enabled = {true, "checkbox", nil, nil, "连击点", 1, "启用自定义连击点显示", nil, nil},
    scale = {1, "slider", {0.5, 2, 0.1}, nil, "连击点", 2, "缩放大小", nil, nil},
    color = {{1, 0.8, 0}, "colour", nil, nil, "连击点", 3, "连击点颜色", nil, nil},
    yOffset = {-100, "slider", {-300, 300, 1}, nil, "连击点", 4, "Y轴偏移", nil, nil},
})

DFUI:NewMod("ComboPoints", 1, function()
    local setup = DFUI.tempDB.ComboPoints
    if not setup.enabled then return end

    local TEX_PATH = DFUI:GetInfoOrCons("tex")..'generic\\'
    local POINT_SIZE = 30
    local POINT_SPACING = 35
    local frames = {}

    -- 隐藏原生连击点
    ComboFrame:Hide()
    ComboFrame:SetScript("OnShow", function() this:Hide() end)

    -- 创建容器
    local container = CreateFrame("Frame", "DFUI_ComboPoints", UIParent)
    container:SetWidth(175)
    container:SetHeight(POINT_SIZE)
    container:SetPoint("CENTER", UIParent, "CENTER", 0, setup.yOffset)
    container:SetFrameStrata("HIGH")

    -- 创建 5 个连击点
    for i = 1, 5 do
        local f = CreateFrame("Frame", "DFUI_ComboPoint" .. i, container)
        f:SetWidth(POINT_SIZE)
        f:SetHeight(POINT_SIZE)
        f:SetPoint("CENTER", container, "CENTER", (i - 3) * POINT_SPACING, 0)

        f.empty = f:CreateTexture(nil, "ARTWORK")
        f.empty:SetAllPoints(f)
        f.empty:SetTexture(TEX_PATH .. "combo_empty.blp")

        f.full = f:CreateTexture(nil, "OVERLAY")
        f.full:SetAllPoints(f)
        f.full:SetTexture(TEX_PATH .. "combo_full.blp")
        f.full:SetVertexColor(setup.color[1], setup.color[2], setup.color[3])
        f.full:Hide()

        f:Hide()
        frames[i] = f
    end

    container:SetScale(setup.scale)

    -- 更新显示
    local offsetX=0
    local lastPoints = -1
    local function UpdateComboPoints()
        local points = GetComboPoints("target")
        local before=lastPoints
        local gain=event=="PLAYER_COMBO_POINTS" and before>=0
        if DFUI.Motion and (not gain or points<before) then
            for i=1,5 do DFUI.Motion.stop(frames[i],"combo") end
        end
        if points == lastPoints then return end
        lastPoints = points
        for i = 1, 5 do
            local f=frames[i]
            if points == 0 then
                if f:IsShown() then f:Hide() end
            else
                if not f:IsShown() then f:Show() end
                if i <= points then
                    if not f.full:IsShown() then f.full:Show() end
                    if gain and i>before and DFUI.Motion then DFUI.Motion.combo(f) end
                elseif f.full:IsShown() then
                    f.full:Hide()
                end
            end
        end
    end

    -- 事件监听
    local updater = CreateFrame("Frame")
    updater:RegisterEvent("PLAYER_COMBO_POINTS")
    updater:RegisterEvent("PLAYER_TARGET_CHANGED")
    updater:RegisterEvent("PLAYER_ENTERING_WORLD")
    updater:SetScript("OnEvent", UpdateComboPoints)

    -- 回调
    -- key 不带 `_changed` 后缀，与其他模块统一；NewCallbacks 内部会拼。
    DFUI:NewCallbacks("ComboPoints", {
        scale = function(val)
            if type(val) ~= "number" then return end
            container:SetScale(val)
            if offsetX~=0 then
                container:ClearAllPoints()
                container:SetPoint("CENTER",UIParent,"CENTER",offsetX/val,DFUI:GetTempDB("ComboPoints","yOffset"))
            end
        end,
        color = function(val)
            if type(val) ~= "table" then return end
            for i = 1, 5 do
                frames[i].full:SetVertexColor(val[1], val[2], val[3])
            end
        end,
        yOffset = function(val)
            if type(val) ~= "number" then return end
            container:ClearAllPoints()
            container:SetPoint("CENTER", UIParent, "CENTER", offsetX/container:GetScale(), val)
        end,
    })
    if DFUI.hudParts then
        local icons={}
        for i=1,5 do icons[i]=TEX_PATH..(i<=3 and "combo_full.blp" or "combo_empty.blp") end
        local function live() return frames[1]:IsVisible() end
        DFUI.hudParts:Bind({id="DFUI_ComboPoints",label="连击点",category=3,combo=true,f=container,
            parent="DFUI_MainBar",live=live,settings="ComboPoints.color",
            fields={{"gap","图标间距",5,0,24}},
            apply=function(x,y,scale,v)
                local step=POINT_SIZE+(v.gap or 5)
                for i=1,5 do
                    frames[i]:ClearAllPoints()
                    frames[i]:SetPoint("CENTER",container,"CENTER",(i-3)*step,0)
                end
                container:SetWidth(POINT_SIZE+4*step)
                offsetX=x
                container:SetScale(scale)
                container:ClearAllPoints()
                container:SetPoint("CENTER",UIParent,"CENTER",x/scale,y)
            end,
            rect=function(v) return container,"CENTER","CENTER",0,0,(150+4*(v.gap or 5))*v.scale,30*v.scale end,
            paint=function(b,v) DFUI.hudParts:Icons(b,icons,30*v.scale,(v.gap or 5)*v.scale,live()) end})
    end
end)
