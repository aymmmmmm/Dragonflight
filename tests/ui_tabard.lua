-- Lua 5.0.3. Pass the isolated client's TabardFrame.lua as argument 2.
local log=print
DFUI_TEST_TOC=arg[3] or "Dragonflight.toc"
local f=assert(io.open("tests/ui_interaction.lua","r"))
local s=f:read("*a") f:close()
local run=assert(loadstring(string.sub(s,1,assert(string.find(s,"DFUI.gui.Base=",1,true))-1).."\nreturn run"))()
DFUI:InitTempDB()
-- Record both corners. The shared mock keeps only the last SetPoint.
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local w=create(kind,name,parent)
    local point=w.SetPoint
    w.cornersQA={}
    function w:ClearAllPoints() self.cornersQA={} end
    function w:SetPoint(p,to,rel,x,y)
        self.cornersQA[p]={to,rel,x,y}
        point(self,p,to,rel,x,y)
    end
    return w
end
local root=CreateFrame("Frame","TabardFrame",UIParent)
root:SetWidth(384) root:SetHeight(512)
local model=CreateFrame("TabardModel","TabardModel",root)
local parts={}
function root:GetRegions() return unpack(parts) end
function root:DisableDrawLayer() error("hidden layer") end
local function texture(id)
    local t=CreateFrame("Texture","TabardFrame"..id,root)
    function t:GetObjectType() return "Texture" end
    table.insert(parts,t)
    return t
end
for _,n in ipairs({"Background","Portrait","EmblemTopLeft","EmblemTopRight","EmblemBottomLeft","EmblemBottomRight"}) do texture(n) end
for _,n in ipairs({"NameText","GreetingText","CustomizationBorder","CostFrame","AcceptButton","CancelButton","CloseButton"}) do
    CreateFrame("Button","TabardFrame"..n,root)
end
local function keep() end
for i=1,5 do
    local id="TabardFrameCustomization"..i
    local r=CreateFrame("Frame",id,root)
    r:SetID(i)
    for _,part in ipairs({"Text","Left","Middle","Right","LeftButton","RightButton"}) do
        CreateFrame("Button",id..part,r):SetScript("OnClick",keep)
        if string.find(part,"Button") then
            _G[id..part]:SetWidth(32) _G[id..part]:SetHeight(32)
        end
    end
end
for _,d in ipairs({"Left","Right"}) do CreateFrame("Button","TabardCharacterModelRotate"..d.."Button",model) end
function UnitClass() return "Warrior","WARRIOR" end
function model:SetRotation(r) self.angle=r end
function model:CycleVariation(i,d) self.choice=i self.direction=d end
function model:GetUpperEmblemTexture(t) t.updated=true end
model.GetLowerEmblemTexture=model.GetUpperEmblemTexture
function model:CanSaveTabardNow() return self.ready end
local rank=1
function GetGuildInfo() return "guild","rank",rank end
PlaySound=function() end
dofile(assert(arg[2]))
model:SetScript("OnUpdate",TabardCharacterModelFrame_OnUpdate)
run("Tabard")
assert(root._dfTabardSkinned and TabardFrameBackground.hidden)
local inset=model.anchorTarget
assert(inset and inset:IsShown() and model:GetHeight()==218)
assert(model:GetScript("OnUpdate")==TabardCharacterModelFrame_OnUpdate)
local function bounds(child,parent,width,height)
    local tl,br=child.cornersQA.TOPLEFT,child.cornersQA.BOTTOMRIGHT
    assert(tl[1]==parent and br[1]==parent and tl[2]=="TOPLEFT" and br[2]=="BOTTOMRIGHT")
    return tl[3],-tl[4],width+br[3],height-br[4]
end
local x,y,right,bottom=bounds(DFUI_TabardBg,root,root:GetWidth(),root:GetHeight())
local width,height=right-x,bottom-y
local l,t,r,b=bounds(inset,DFUI_TabardBg,width,height)
local cx,cy=(l+r)/2+model.x,(t+b)/2-model.y
local halfW,halfH=model:GetWidth()/2,model:GetHeight()/2
assert(cx-halfW>=l and cx+halfW<=r and cy-halfH>=t and cy+halfH<=b)
local function verify(w,h,pixels)
    local boxes={}
    local function edge(n) return math.floor(n*pixels+.5) end
    local function check(id,x1,y1,x2,y2)
        x1,y1,x2,y2=edge(x1),edge(y1),edge(x2),edge(y2)
        assert(x1>=0 and y1>=0 and x2<=edge(width) and y2<=edge(height),id)
        for _,other in ipairs(boxes) do
            assert(x2<=other[1] or x1>=other[3] or y2<=other[2] or y1>=other[4],id.." overlaps "..other[5])
        end
        table.insert(boxes,{x1,y1,x2,y2,id})
    end
    check("preview",l,t,r,b)
    check("footer",0,420-y-11,width,420-y+11)
    local cost=TabardFrameCostFrame
    check("cost",width+cost.x-cost:GetWidth(),-cost.y-11.5,width+cost.x,-cost.y+11.5)
    rank=1 model.ready=true TabardFrame_UpdateButtons() assert(TabardFrameAcceptButton.disabled)
    rank=0 model.ready=false TabardFrame_UpdateButtons() assert(TabardFrameAcceptButton.disabled)
    model.ready=true TabardFrame_UpdateButtons() assert(not TabardFrameAcceptButton.disabled)
    model.rotation=0
    TabardCharacterModelRotateLeftButton_OnClick() assert(model.angle<0)
    TabardCharacterModelRotateRightButton_OnClick() assert(model.angle==0)
    for i=1,5 do
        local id="TabardFrameCustomization"..i
        local row=_G[id]
        assert(row:GetID()==i and row.anchorTarget==DFUI_TabardBg)
        local label=_G[id.."Text"]
        local tx,ty=row.x+label.x,-row.y-label.y
        check(id.."Text",tx-label:GetWidth()/2,ty-label:GetHeight()/2,tx+label:GetWidth()/2,ty+label:GetHeight()/2)
        for _,side in ipairs({"Left","Right"}) do
            local button=_G[id..side.."Button"]
            assert(button.anchorTarget==row and button.relativePoint==string.upper(side))
            local left=row.x+button.x+(side=="Left" and -row:GetWidth()/2 or row:GetWidth()/2-button:GetWidth())
            local top=-row.y-button.y-button:GetHeight()/2
            check(id..side,left,top,left+button:GetWidth(),top+button:GetHeight())
        end
        assert(_G[id.."LeftButton"]:GetScript("OnClick")==keep)
        assert(_G[id.."RightButton"]:GetParent()==row)
        TabardCustomization_Left(i) assert(model.choice==i and model.direction==-1)
        TabardCustomization_Right(i) assert(model.choice==i and model.direction==1)
    end
    for j=3,6 do assert(parts[j].updated and parts[j]:IsShown()) end
end
dofile("tests/panel_matrix.lua")(log,"tabard",verify)
