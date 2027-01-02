local P=DFUI.MapQuestCompat
-- 1.12 的地图坐标按当前查看的区域归一化。统一换算为向东、向南的码数。
local nav={}
DFUI.MapNavigation=nav
local art=DFUI:GetInfoOrCons("media").."map\\"
local bounds=DFUI_Libs.mapBounds
local outdoor={[0]=466+2/3,400,333+1/3,266+2/3,200,133+1/3}
local indoor={[0]=300,240,180,120,80,50}

-- 不通过修改缩放来探测室内外。缩放档位相同时沿用上次可判定的状态。
function nav:Diameter(zoom)
    local inside=tonumber(GetCVar("minimapInsideZoom"))
    local outside=tonumber(GetCVar("minimapZoom"))
    if inside and outside and inside~=outside then
        if zoom==inside then self.inside=true
        elseif zoom==outside then self.inside=false end
    end
    return P.Diameter(self.inside,zoom) or (self.inside and indoor or outdoor)[zoom]
end

-- 贴图朝上，使用反向旋转的 UV。内接正方形避免在 45 度时采到纹理外侧。
function nav:Rotate(texture,x,y,half)
    half=half or .35355339 -- 玩家箭头使用完整贴图，标点箭头使用内接正方形。
    local a,b=(y-x)*half,(y+x)*half
    texture:SetTexCoord(.5+a,.5+b, .5+b,.5-a, .5-b,.5+a, .5-a,.5-b)
end

-- 同一大陆内，地图和小地图使用同一组东、南方向的码数。
local function relative(point,area)
    local src=bounds[point.file]
    if src and area and src[1]==area[1] then
        return src[2]+point.x*src[4]-area[2],src[3]+point.y*src[5]-area[3]
    end
end

function nav:Project(point,file)
    local area=bounds[file]
    local east,south=relative(point,area)
    if not east then return end
    local x,y=east/area[4],south/area[5]
    if x>=0 and y>=0 and x<=1 and y<=1 then return x,y end
end

-- pfQuest 在玩家静止时也会复用图钉。只调整自己的贴图，不改图钉层级和点击。
local function avoid(self,now)
    if self.arrival then
        if now>=self.arrival and self.layer:IsShown() then self.layer:Hide() end
        return
    end
    if self.alphaImage==self.image and now<self.nextAvoid then return end
    self.nextAvoid=now+.2
    local iconAlpha,textAlpha=1,1
    local pins=P.MiniPins()
    if pins and pins[1] then
        local mx,my=Minimap:GetCenter()
        local scale=Minimap:GetEffectiveScale()
        local focus=GetMouseFocus()
        if mx and my then
            for _,pin in ipairs(pins) do
                if P.MiniPin(pin) then
                    local x,y=pin:GetCenter()
                    if x and y then
                        local ratio=pin:GetEffectiveScale()/scale
                        x,y=x*ratio-mx,y*ratio-my
                        local r=pin:GetWidth()*ratio/2
                        local alpha=focus==pin and .12 or .38
                        local dx,dy=x-self.iconX,y-self.iconY
                        if dx*dx+dy*dy<(r+12)*(r+12) then iconAlpha=math.min(iconAlpha,alpha) end
                        if math.abs(x)<r+30 and math.abs(y-self.textY)<r+7 then textAlpha=math.min(textAlpha,alpha) end
                    end
                end
            end
        end
    end
    if self.iconAlpha~=iconAlpha or self.alphaImage~=self.image then
        self.image:SetAlpha(iconAlpha)
        self.iconAlpha,self.alphaImage=iconAlpha,self.image
    end
    if self.textAlpha~=textAlpha then
        self.distance:SetAlpha(textAlpha)
        self.textAlpha=textAlpha
    end
end

function nav:Update()
    local point=self.point
    if not point then return end
    if self.resetZone then
        self.resetZone=nil
        -- pfQuest 在关闭地图和换区后自行恢复地图。绝不打断正在浏览的地图。
        if not P.HasMap() and not WorldMapFrame:IsShown() and not Cartographer and not METAMAP_TITLE then
            SetMapToCurrentZone()
        end
    end
    local file=GetMapInfo()
    local area=bounds[file]
    local east,south=relative(point,area)
    local x,y=GetPlayerMapPosition("player")
    local size,zoom=Minimap:GetWidth(),Minimap:GetZoom()
    local square=DFUI.tempDB.Map.mapSquare
    if not east or not x or not y or (x==0 and y==0)
        or x<0 or y<0 or x>1 or y>1 or not size or size<32 then
        if self.layer:IsShown() then self.layer:Hide() end
        self.file,self.arrival=nil,nil
        return
    end
    local now=GetTime()
    if self.file==file and self.x==x and self.y==y and self.size==size and self.zoom==zoom
        and self.square==square then avoid(self,now) return end
    local diameter=self:Diameter(zoom)
    if not diameter or diameter<=0 then self.layer:Hide() self.file=nil return end
    self.file,self.x,self.y,self.size,self.zoom,self.square=file,x,y,size,zoom,square
    local dx,dy=east-x*area[4],south-y*area[5]
    local yards=math.sqrt(dx*dx+dy*dy)
    local limit=square and math.max(math.abs(dx),math.abs(dy)) or yards
    local radius=size/2-13
    local factor=size/diameter
    local arriving=yards<=5
    local offscreen=limit*factor>radius
    local image=offscreen and self.arrow or self.pin
    if arriving then
        if not self.arrival then
            self.arrival=now+2.5
            self.distance:SetAlpha(1)
            self.textAlpha=1
        end
        image=nil
    else
        self.arrival=nil
    end
    if not self.layer:IsShown() and (not arriving or now<self.arrival) then self.layer:Show() end
    if image~=self.image then
        if self.image then self.image:Hide() end
        self.image=image
        if image then image:Show() end
    end
    if image then
        if offscreen then
            factor=radius/limit
            self:Rotate(image,dx/yards,dy/yards)
        end
        image:ClearAllPoints()
        self.iconX,self.iconY=dx*factor,-dy*factor
        image:SetPoint("CENTER",Minimap,"CENTER",self.iconX,self.iconY)
    end
    -- 避开正下方的箭头，抵达后仍保留用户放置的标点。
    local bottom=size/2-dy*factor
    local offset=12
    if image and bottom<36 and math.abs(dx*factor)<36 then
        offset=math.floor(bottom+.5)+15
    end
    if offset~=self.offset then
        self.offset=offset
        self.distance:ClearAllPoints()
        self.distance:SetPoint("BOTTOM",Minimap,"BOTTOM",0,offset)
    end
    self.textY=offset-size/2+DFUI.Typography.dense/2
    avoid(self,now)
    local rounded=arriving and 0 or math.floor(yards+.5)
    if rounded~=self.rounded then
        self.rounded=rounded
        self.distance:SetText(arriving and DFUI.L("已到达") or (rounded..DFUI.L(" 码")))
    end
end

function nav:CanTrack()
    local db=DFUI.tempDB
    return self.layer and self.driver and db.Map.enabled and db.Map.trackWaypoint
        and db.WorldMap.enabled and not Cartographer and not METAMAP_TITLE
end

function nav:Refresh()
    -- A personal pin or guide can supersede rare navigation while the journal is open.
    local side=DFUI.Tweaks.journalSidebar
    if side and side.rareOpen then side.rarePanel:Route()
    elseif side and side.rarePin then side.rarePin:Draw(self.rarePoint) end
    if not self.layer then return end
    local point=self.guidePoint or self.rarePoint or (_G.DFUI_CharacterDB and _G.DFUI_CharacterDB.mapWaypoint)
    self.point,self.file,self.arrival=nil,nil,nil
    self.layer:Hide()
    self.driver:SetScript("OnUpdate",nil)
    if not self:CanTrack() or type(point)~="table" or point.paused
        or not bounds[point.file] or type(point.x)~="number" or type(point.y)~="number"
        or point.x<0 or point.x>1 or point.y<0 or point.y>1 then return end
    self.point=point
    self.resetZone=true
    self.tick,self.nextAvoid=0,0
    self.driver:SetScript("OnUpdate",self.tickFn)
end

function nav:Init()
    if self.driver then return end
    local driver=CreateFrame("Frame",nil,Minimap)
    driver:SetAllPoints(Minimap)
    driver:EnableMouse(false)
    local layer=CreateFrame("Frame","DFUI_MapNavigation",driver)
    layer:SetAllPoints(Minimap)
    -- pfQuest 普通聚合点在 4+9 层。导航只绘制，不接收鼠标。
    layer:SetFrameLevel(math.max(14,Minimap:GetFrameLevel()+3))
    layer:EnableMouse(false)
    self.driver,self.layer=driver,layer
    local function icon(file,w)
        local t=layer:CreateTexture(nil,"ARTWORK")
        t:SetTexture(art..file)
        t:SetWidth(w) t:SetHeight(w)
        t:Hide()
        return t
    end
    self.arrow=icon("navigation.tga",27)
    self.pin=icon("waypoint.tga",27)
    self.distance=layer:CreateFontString(nil,"OVERLAY")
    DFUI.Typography.Apply(self.distance,"alert")
    self.tickFn=function()
        local now=GetTime()
        if now<self.tick then return end
        self.tick=now+.1
        self:Update()
    end
    local function invalidate()
        self.file,self.tick=nil,0
    end
    local function zone()
        invalidate()
        self.resetZone=true
    end
    driver:RegisterEvent("MINIMAP_UPDATE_ZOOM")
    driver:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:SetScript("OnEvent",function()
        if event=="MINIMAP_UPDATE_ZOOM" then invalidate() else zone() end
    end)
    DFUI.env.HookScript(WorldMapFrame,"OnHide",zone)
    DFUI.env.HookScript(Minimap,"OnShow",invalidate)
    self:Refresh()
end
