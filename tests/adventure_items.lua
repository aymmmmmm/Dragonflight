-- Actual journal controls, simulated 1.12 cache and dressing room.
return function(f,find,click,fire)
    local oldInfo,oldDress,oldRoot=GetItemInfo,DressUpItemLink,DressUpFrame
    local oldShift,oldCtrl,oldAlt=IsShiftKeyDown,IsControlKeyDown,IsAltKeyDown
    local oldScan,oldLink,oldBounds=DFUI_Libs.libtipscan.GetScanner,GameTooltip.SetHyperlink,DFUI.HUDBounds
    local oldFocus,oldOver=GetMouseFocus,MouseIsOver
    local shift,ctrl,alt,target,shown,tried,query
    local queries,previews=0,0
    local known={[60562]="HEAD",[60560]="WEAPON",[51217]="",[5191]="WEAPON",[2042]="2HWEAPON"}
    function GetItemInfo(id)
        local kind=known[id]
        if kind then return "Demo","item:"..id,3,57,"Gear","Type",1,"INVTYPE_"..kind end
    end
    function IsShiftKeyDown() return shift end
    function IsControlKeyDown() return ctrl end
    function IsAltKeyDown() return alt end
    function GetMouseFocus() return target end
    function MouseIsOver(b) return b==target end
    function GameTooltip:SetHyperlink(link) shown=link end
    function DFUI_Libs.libtipscan:GetScanner(key)
        assert(key=="AdventureGuide")
        return {SetHyperlink=function(_,link) query=link queries=queries+1 end}
    end
    DressUpFrame=CreateFrame("Frame",nil,UIParent)
    DressUpFrame:Hide()
    function DFUI.HUDBounds(frame)
        if frame==f then return 100,0,900,496 end
        if frame==DressUpFrame then return 30,30,500,590 end
    end
    function DressUpItemLink(link)
        tried=link previews=previews+1
        DressUpFrame:Show()
    end
    local function enter(id)
        target=assert(find("item:"..id))
        fire(target,"OnEnter")
        return target
    end
    local function leave()
        fire(target,"OnLeave")
        assert(not target.pendingItem and not target:GetScript("OnUpdate"))
        target=nil
    end
    local function close(beside)
        assert(DressUpFrame:IsShown() and (not not f:IsShown())==(not not beside))
        DressUpFrame:Hide()
        assert(f:IsShown() and not f.resumeDress)
        leave()
    end
    -- Ashkandi at the bottom of Nefarian's loot list. No modifier, even on a cold cache.
    f.go("open:BlackwingLair")
    f.go("pin:"..f.srcI[19364][1])
    f.go("scroll:9999")
    local sword=enter(19364)
    assert(query=="item:19364:0:0:0" and queries==1 and not shown and sword.pendingItem)
    leave()
    known[19364]="2HWEAPON"
    assert(not shown and not sword:GetScript("OnUpdate"))
    enter(19364)
    assert(shown==query and queries==1 and not sword.pendingItem and previews==0)
    leave()
    known[19364],shown=nil,nil
    enter(19364)
    for i=1,6 do fire(sword,"OnUpdate",.1) end
    assert(queries==2 and not shown)
    known[19364]="2HWEAPON"
    fire(sword,"OnUpdate",.1)
    assert(shown=="item:19364:0:0:0" and not sword.pendingItem and not shift and previews==0)
    leave()
    queries,shown,query=0,nil,nil
    f.go("open:HateforgeQuarry")
    f.go("pin:5")
    local b=enter(60563)
    assert(query=="item:60563:0:0:0" and queries==1 and not shift)
    fire(b,"OnUpdate",.4)
    assert(queries==1 and not shown)
    known[60563]="FEET"
    fire(b,"OnUpdate",.11)
    assert(shown==query and not b:GetScript("OnUpdate") and not shift)
    shift=true
    click("item:60563")
    assert(tried==shown and previews==1)
    close()
    assert(f.st.view=="loot" and f.st.b==5 and f.st.instance=="HateforgeQuarry")
    -- A click can precede the first asynchronous response.
    b=enter(60564)
    click("item:60564")
    assert(query=="item:60564:0:0:0" and queries==2)
    known[60564]="TRINKET"
    fire(b,"OnUpdate",.15)
    assert(shown==query and previews==1)
    leave()
    b=enter(60561)
    click("item:60561")
    assert(query=="item:60561:0:0:0")
    known[60561]="WAIST"
    fire(b,"OnUpdate",.15)
    assert(tried==query and previews==2)
    close()
    b=enter(60559)
    click("item:60559")
    fire(f.right,"OnMouseWheel",-1)
    assert(b.item==60561 and not b:GetScript("OnUpdate"))
    known[60559]="FINGER"
    assert(shown=="item:60561:0:0:0" and previews==2)
    leave()
    b=enter(70226)
    fire(b,"OnUpdate",.21)
    for i=1,32 do fire(b,"OnUpdate",.1) end
    assert(queries==5 and not b:GetScript("OnUpdate") and previews==2)
    leave()
    shift=false
    b=enter(70226)
    assert(queries==6 and b.pendingItem)
    known[70226]=""
    fire(b,"OnUpdate",.11)
    assert(shown=="item:70226:0:0:0" and not b.pendingItem and previews==2)
    leave()
    shift=true
    fire(f.right,"OnMouseWheel",1)
    enter(51217)
    click("item:51217")
    assert(previews==2 and f.st.view=="item")
    leave()
    click("back")
    shift,ctrl=false,true
    enter(60562)
    click("item:60562")
    assert(tried=="item:60562:0:0:0" and previews==3)
    close()
    ctrl,shift,alt=false,true,true
    enter(60560)
    click("item:60560")
    assert(f.stars[60560] and previews==3)
    click("item:60560")
    assert(not f.stars[60560])
    alt=false
    click("item:60560","RightButton")
    assert(f.popup:IsShown() and previews==3)
    f.dismiss()
    leave()
    f.go("open:TheDeadmines")
    enter(5191)
    click("item:5191")
    assert(tried=="item:5191:0:0:0")
    close()
    f.go("q:166")
    enter(2042)
    click("item:2042")
    assert(tried=="item:2042:0:0:0")
    close()
    assert(f.st.view=="chain" and f.st.quest==166)
    -- Verify both overlapping and side-by-side dressing rooms through the real bounds helper.
    DFUI.HUDBounds=oldBounds
    local left,bottom,scale=f.GetLeft,f.GetBottom,rawget(f,"GetEffectiveScale")
    local currentW,currentH=UIParent:GetWidth(),UIParent:GetHeight()
    f.go("open:HateforgeQuarry")
    f.go("pin:5")
    f.go("scroll:1")
    DressUpFrame:SetWidth(474)
    DressUpFrame:SetHeight(561)
    function DressUpFrame:GetLeft() return 0 end
    function DressUpFrame:GetBottom() return 10 end
    function DressUpFrame:GetEffectiveScale() return UIParent:GetEffectiveScale() end
    function f:GetEffectiveScale() return UIParent:GetEffectiveScale()*self:GetScale() end
    function f:GetLeft() return (UIParent:GetWidth()/self:GetScale()-800)/2-17 end
    function f:GetBottom() return (UIParent:GetHeight()/self:GetScale()-496)/2+12 end
    local savedScale=DFUI.tempDB["GUI-Dragonflight"].guiFontScale
    local hidden,beside=0,0
    dofile("tests/panel_matrix.lua")(function() end,"journal-gear",function(w,h)
        event="DISPLAY_SIZE_CHANGED"
        fire(f,"OnEvent")
        local b=enter(60562)
        assert(shown=="item:60562:0:0:0" and b:IsVisible())
        click("item:60562")
        assert(tried==shown and DressUpFrame:IsShown())
        if w<1800 then
            assert(not f:IsShown())
            hidden=hidden+1
        else
            assert(f:IsShown())
            beside=beside+1
        end
        close(w>=1800)
        assert(f.st.view=="loot" and f.st.right==1 and f.st.b==5)
    end)
    assert(hidden>0 and beside>0 and hidden+beside==72)
    f.GetLeft,f.GetBottom,f.GetEffectiveScale=left,bottom,scale
    UIParent:SetWidth(currentW) UIParent:SetHeight(currentH)
    DFUI.tempDB["GUI-Dragonflight"].guiFontScale=savedScale
    GetItemInfo,DressUpItemLink,DressUpFrame=oldInfo,oldDress,oldRoot
    IsShiftKeyDown,IsControlKeyDown,IsAltKeyDown=oldShift,oldCtrl,oldAlt
    DFUI_Libs.libtipscan.GetScanner,GameTooltip.SetHyperlink,DFUI.HUDBounds=oldScan,oldLink,oldBounds
    GetMouseFocus,MouseIsOver=oldFocus,oldOver
end
