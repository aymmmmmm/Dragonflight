-- TabardFrame keeps ownership of the model, emblem, guild checks and payment.

setfenv(1, DFUI:GetEnv())

DFUI:NewDefaults("Tabard", {
    enabled = {true},
})

local function place(region, point, parent, relative, x, y)
    region:ClearAllPoints()
    region:SetPoint(point, parent, relative, x, y)
end

local function layout(bg)
    local greeting = TabardFrameGreetingText
    place(greeting, "TOP", bg, "TOP", 25, -26)
    greeting:SetWidth(266)

    -- Use the same 10.1 class art and inset as DressUpFrame.
    local inset = DFUI.CreateRetailInset(bg, {anchors={6,-65,-6,139}, levelOffset=0})
    local _, class = UnitClass("player")
    if not DFUI_CLASS_ICON_COORDS[class] then class="WARRIOR" end
    local scene = inset:CreateTexture(nil, "BORDER")
    if DFUI.TrySetTexture(scene, DFUI:GetInfoOrCons("tex").."character\\dress-"..string.lower(class)..".tga") then
        -- Center crop the original 478 x 500 scene to the wide viewport.
        scene:SetTexCoord(1/512,479/512,90/512,412/512)
        scene:SetPoint("TOPLEFT",inset,"TOPLEFT",2,-3)
        scene:SetPoint("BOTTOMRIGHT",inset,"BOTTOMRIGHT",-2,3)
    end
    inset:Show()
    -- Native tabard camera frames the torso left of center. Keep its aspect.
    TabardModel:SetWidth(208)
    TabardModel:SetHeight(218)
    place(TabardModel,"CENTER",inset,"CENTER",32,0)
    place(TabardCharacterModelRotateLeftButton,"BOTTOMLEFT",inset,"BOTTOMLEFT",4,4)
    place(TabardCharacterModelRotateRightButton,"BOTTOMRIGHT",inset,"BOTTOMRIGHT",-4,4)

    -- Keep all four mirrored pieces bound to TabardFrame_UpdateTextures.
    for _,part in ipairs({"TopLeft","TopRight","BottomLeft","BottomRight"}) do
        local emblem = _G["TabardFrameEmblem"..part]
        emblem:SetWidth(48)
        emblem:SetHeight(string.find(part,"Top") and 48 or 24)
    end
    place(TabardFrameEmblemTopRight,"TOPRIGHT",inset,"TOPRIGHT",-4,-4)

    -- Pair symbol and border with their colors. Preserve original button IDs,
    -- parents and 32 x 32 hit areas. The final cell holds the native fee.
    TabardFrameCustomizationBorder:Hide()
    for i=1,5 do
        local name = "TabardFrameCustomization"..i
        local row = _G[name]
        local y = -307 - math.floor((i-1)/2)*32
        place(row,"CENTER",bg,"TOPLEFT",math.mod(i,2)==1 and 87 or 253,y)
        row:SetWidth(158)
        row:SetHeight(26)
        for _,part in ipairs({"Left","Middle","Right"}) do _G[name..part]:Hide() end
        DFUI.CreatePanelRowHeader(row,26)
        local text = _G[name.."Text"]
        local left,right = _G[name.."LeftButton"],_G[name.."RightButton"]
        text:SetWidth(row:GetWidth()-left:GetWidth()-right:GetWidth())
        text:SetHeight(24)
        place(text,"CENTER",row,"CENTER",0,0)
        place(left,"LEFT",row,"LEFT",0,0)
        place(right,"RIGHT",row,"RIGHT",0,0)
    end
    place(TabardFrameCostFrame,"RIGHT",bg,"TOPRIGHT",-18,-371)
    TabardFrameCostFrame:SetWidth(142)
end

DFUI:NewMod("Tabard", 5, function()
    if not TabardFrame then return end
    if TabardFrame._dfTabardSkinned then return end

    if not (TabardModel and TabardCharacterModelRotateLeftButton and TabardCharacterModelRotateRightButton
        and TabardFrameCostFrame and TabardFrameGreetingText and TabardFrameCustomizationBorder
        and TabardFrameEmblemTopLeft and TabardFrameEmblemTopRight
        and TabardFrameEmblemBottomLeft and TabardFrameEmblemBottomRight) then return end
    for i=1,5 do
        for _,part in ipairs({"","Text","Left","Middle","Right","LeftButton","RightButton"}) do
            if not _G["TabardFrameCustomization"..i..part] then return end
        end
    end

    local portrait = TabardFramePortrait
    for _,t in ipairs({TabardFrame:GetRegions()}) do
        if t:GetObjectType()=="Texture" and t~=portrait then
            local file = t:GetTexture()
            local path = type(file)=="string" and string.lower(file) or ""
            if t==TabardFrameBackground or string.find(t:GetName() or "","^TabardFrameOuterFrame")
                or string.find(path,"ui-character-general-top",1,true)
                or string.find(path,"ui-classtrainer-bot",1,true) then t:Hide() end
        end
    end
    DFUI.HidePanelTextures(TabardFrameCostFrame)
    if TabardFrameCloseButton then TabardFrameCloseButton:Hide() end

    -- 青铜框：有头像用 frameStyle=1(带孔)，无头像用 2(无孔)，自适应免露岩石；衬在模型/颜色器之下
    local customBg = DFUI.CreatePaperDollFrame("DFUI_TabardBg", TabardFrame, 384, 512, (portrait and 1) or 2, -1)
    customBg:SetPoint("TOPLEFT", TabardFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", TabardFrame, "BOTTOMRIGHT", -32, 72)

    -- 头像（复用工厂，青铜框当圆环）
    DFUI.AttachPortrait(customBg, portrait)
    layout(customBg)

    -- NPC 名字（金色居中顶部）
    if TabardFrameNameText then
        TabardFrameNameText:SetParent(customBg)
        DFUI.StylePanelTitle(customBg, TabardFrameNameText)
    end

    -- 红关闭
    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(TabardFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    DFUI.SkinActionButtons(TabardFrameAcceptButton, TabardFrameCancelButton)
    CenterFrame(TabardFrame)
    HookScript(TabardFrame, "OnShow", function() customBg:Show() end)

    TabardFrame._dfTabardSkinned = true
    local callbacks = {}
    DFUI:NewCallbacks("Tabard", callbacks)
end)
