-- Called by the real journal fixture. Only read the in-memory mock character.
return function(side,click,fire,created)
    local oldFile=GetMapInfo
    local saved=DFUI_CharacterDB.mapWaypoint
    local original={file="Durotar",x=.4,y=.6}
    DFUI_CharacterDB.mapWaypoint=original
    local nav=DFUI.MapNavigation
    local refresh=nav.Refresh
    local calls=0
    function nav:Refresh() calls=calls+1 refresh(self) end
    GetMapInfo=function() return "GrimReaches" end
    local prior=side.search:GetText() or ""
    side.search:SetText("Treasure")
    click(side.rareToggle)
    local p=side.rarePanel
    assert(p and p:IsShown() and side.rareOpen and p.limit>0 and not side.list:IsShown())
    local oldSeconds=SecondsToTime
    SecondsToTime=function(seconds) return tostring(seconds) end
    click(p.filterButton)
    assert(p.settings:IsShown())
    local style=DFUI.MapStyle.sizes
    local function font(fs,size)
        local face,actual=fs:GetFont()
        assert(face==DFUI.Typography.face and actual==size)
    end
    local values=0
    for _,b in ipairs(created) do
        assert(b.key~="rareDuration","persistent alerts have no display timer")
        if b.key=="rareRange" or b.key=="rareRepeat" then
            values=values+1
            font(b.label,DFUI.Typography.dense)
            local db=DFUI.tempDB.WorldMap
            local before=db[b.key]
            click(b)
            assert(db[b.key]~=before and b.fullValue)
            click(b,"RightButton")
            assert(db[b.key]==before)
        end
    end
    assert(values==2)
    font(p.route.label,DFUI.Typography.dense)
    font(side.rareCount,style.note)
    click(p.filterButton)
    fire(p.settings,"OnHide")
    -- The compact Balor screenshot has six NPCs, including two rare elites.
    local oldTip,oldDate=DFUI.tools.ShowPanelTip,date
    local interval,note
    DFUI.tools.ShowPanelTip=function(owner,anchor,title,body,action,detail)
        interval,note=action,detail
    end
    date=function(fmt,stamp) return tostring(stamp) end
    GetMapInfo=function() return "Balor" end
    side:RareMapChanged()
    assert(p.pageLabel:GetText()=="" and table.getn(p.results)==6)
    local a=p.rows[4]
    assert(a.row[1]==62507 and a.row[6]==50400 and p.rows[6].row[6]==172800)
    font(a.caption,style.rowMain)
    font(a.level,style.rowSub)
    font(a.status,style.rowSub)
    assert(a.status:GetText()=="" and a.level:GetText()=="[34]")
    click(a)
    assert(p.coords:IsShown() and p.coords:GetText()=="57.7, 13.0" and not p.points:IsShown())
    fire(a,"OnMouseWheel",-1)
    assert(p.selected==a.row,"one-page scroll must preserve the chosen rare")
    local wide,high=side:GetWidth(),side.height
    side:SetWidth(284)
    side.height=446
    side:RareMapChanged()
    assert(p.selected==a.row,"journal resize must preserve the chosen rare")
    fire(a,"OnEnter")
    assert(note==DFUI.L("尚未记录死亡") and string.find(interval,"50400",1,true))
    local db=DFUI_CharacterDB.rareDeaths
    local priorTime=db[62507]
    local owner=GameTooltip.owner
    GameTooltip:SetOwner(a,"ANCHOR_LEFT")
    db[62507]=time()-30
    p:Times()
    assert(string.find(a.status:GetText(),"13:59:30",1,true))
    assert(string.find(note,tostring(db[62507]+50400),1,true),"visible tooltip must follow a new death")
    GameTooltip.owner=owner
    db[62507]=time()-50400
    p:Times()
    assert(a.status:GetText()==DFUI.L("等待确认"))
    db[62507]=priorTime
    side:SetWidth(wide)
    side.height=high
    GetMapInfo=function() return "ThalassianHighlands" end
    side:RareMapChanged()
    for _,b in ipairs(p.rows) do
        if b.row and b.row[1]==61789 then
            click(b)
            click(p.points)
            assert(p.coord==9 and p.point.x==35.3/100)
            side:RareMapChanged()
            assert(p.selected==b.row and p.coord==9 and p.point.y==48.2/100)
            db[61789]=time()-1
            p:Times()
            assert(b.status:GetText()==DFUI.L("确认死亡"),"variable respawn must not hide a confirmed death")
            fire(b,"OnEnter")
            assert(not string.find(note,DFUI.L("预计刷新"),1,true))
            db[61789]=nil
        end
    end
    assert(p.selected[1]==61789)
    DFUI.tools.ShowPanelTip,date,SecondsToTime=oldTip,oldDate,oldSeconds
    GetMapInfo=function() return "GrimReaches" end
    side:RareMapChanged()
    local function search(q)
        side.search:SetText(q)
        fire(side.search,"OnTextChanged")
    end
    search("埃马斯特拉兹")
    assert(table.getn(p.results)==1 and p.selected[1]==62641)
    search("BAGALOSH")
    assert(p.selected[1]==62639 and p.selected[6]==50400)
    assert(p.point.x==59.5/100 and p.point.y==63.3/100 and p.point.file=="GrimReaches")
    assert(side.rarePin:IsShown())
    local compat=Cartographer
    Cartographer={}
    p:Route()
    assert(p.route.dfDisabled,"navigation not available")
    click(p.route)
    assert(not nav.rarePoint and calls==0)
    Cartographer=compat
    p:Route()
    assert(not p.route.dfDisabled)
    click(p.route)
    assert(nav.point==nav.rarePoint and nav.driver:GetScript("OnUpdate"))
    assert(nav.rarePoint==p.point and calls==1 and DFUI_CharacterDB.mapWaypoint==original)
    click(side.rareToggle)
    assert(side.search:GetText()=="Treasure" and side.list:IsShown() and not p:IsShown() and side.rarePin:IsShown())
    click(side.rareToggle)
    assert(side.search:GetText()=="BAGALOSH")
    click(p.route)
    assert(not nav.rarePoint and calls==2 and DFUI_CharacterDB.mapWaypoint==original)
    assert(nav.point==original)
    original.paused=true
    click(p.route)
    nav.rarePoint=nil
    nav:Refresh()
    assert(p.route.label:GetText()==DFUI.L("开始导航"),"external navigation must release the stop button")
    assert(not nav.point and original.paused)
    search("no-matching-rare")
    assert(not p.point and p.route.dfDisabled and not side.rarePin:IsShown())
    search("")
    p:Page(2)
    assert(p.offset==2)
    GetMapInfo=oldFile
    side:RareMapChanged()
    assert(not p.point and not side.rarePin:IsShown())
    click(side.rareToggle)
    side.search:SetText(prior)
    nav.Refresh=refresh
    DFUI_CharacterDB.mapWaypoint=saved
    nav:Refresh()
end
