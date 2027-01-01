-- Additional offline checks keyed to the 50 manual scenarios. Lua 5.0.3.
-- This entry point receives fresh fixtures per locale/scale, never a live client.
return function(h)
    local call,tab,tick,fire,button=h.call,h.tab,h.tick,h.fire,h.button
    local F,W,G,R=DFUI_FriendsInset,DFUI_WhoInset,DFUI_GuildInset,DFUI_RaidInset
    local db=DFUI_CharacterDB.social
    local passed={}
    local function test(id,body)
        assert(not passed[id],id)
        local ok,msg=pcall(body)
        if not ok then error(id.." "..tostring(msg)) end
        passed[id]=true
        h.log("CASE "..id.." PASS")
    end
    local function click(b,key) call(b,"OnClick",key or "LeftButton") end
    local function input(edit,value)
        edit:SetText(value)
        call(edit,"OnTextChanged")
    end
    local function findText(parent,part)
        for _,f in ipairs(h.frames) do
            if (f.parent==parent or f.parent==nil) and type(f.content)=="string" and string.find(f.content,part,1,true) then return f end
        end
        error("missing text "..part)
    end
    local function over(b,on) call(b,on and "OnEnter" or "OnLeave") end
    local function contains(fs,part) return string.find(fs:GetText(),part,1,true) end
    local function checkHover(a,b)
        click(a)
        over(b,true)
        assert(a.sel:IsShown() and a.edge:IsShown() and not a.hover:IsShown())
        assert(b.hover:IsShown() and not b.sel:IsShown() and not b.edge:IsShown())
        assert(b.hover.blend=="BLEND" and b.hover.drawLayer=="BORDER" and b.hover.solid[4]<.7)
        assert(a.sel.blend=="BLEND" and a.sel.drawLayer=="BORDER" and a.sel.gradient[5]<.7)
        over(b,false)
        over(a,true)
        assert(not a.hover:IsShown() and not b.hover:IsShown() and a.sel:IsShown())
        over(a,false)
    end
    local a,b=DFUI_FriendRow1,DFUI_FriendRow2
    local search=DFUI_FriendSearchBox
    local holder=h.friendFooter
    local function tellName()
        return h.told()
    end
    local owner,title,body
    GameTooltip={IsOwned=function(_,f) return owner==f end,Hide=function() owner,title,body=nil,nil,nil end}
    DFUI.tools.ShowPanelTip=function(f,anchor,head,value) owner,title,body=f,head,value end

    test("C01",function()
        for i=1,4 do
            tab(i)
            tab(i)
            assert(FriendsFrame.selectedTab==i and h.bg.selectedTab==h.bg.Tabs[i])
        end
        FriendsFrame:Hide()
        FriendsFrame:Show()
        tick()
        assert(R:IsVisible() and not F:IsVisible())
        tab(1)
    end)
    test("C02",function()
        assert(h.bg.width==460 and h.bg.height==575 and h.bg.dfEmblem.ring.width==78)
        for _,f in ipairs({F,W,G,R}) do
            local p=f.panelAnchors
            assert(p.TOPLEFT.x==10 and p.BOTTOMRIGHT.x==-10 and -p.TOPLEFT.y+f.top<=530)
        end
    end)
    test("C03",function()
        for i,rows in ipairs({{a,b},{DFUI_WhoRow1,DFUI_WhoRow2},{DFUI_GuildRow1,DFUI_GuildRow2}}) do
            tab(i)
            h.advance(1)
            checkHover(rows[1],rows[2])
        end
        GuildMemberDetailFrame:Hide()
        tab(1)
    end)
    test("C04",function()
        local old=GetFriendInfo
        local name=string.rep("長名字",10)
        function GetFriendInfo(i)
            if i==1 then return name,60,h.mage,string.rep("城市",15),true,"" end
            return old(i)
        end
        db.notes[name]="A\r\nB\tC"..string.rep("中文",30)
        FriendsList_Update()
        for _,fs in ipairs({a.title,a.zoneText,a.note}) do
            assert(fs:GetStringWidth()<=fs.width and not string.find(fs:GetText(),"[\n\r\t]"))
        end
        assert(a.name==name and a.extra==db.notes[name] and a.icon.uv)
        db.notes[name],GetFriendInfo=nil,old
        FriendsList_Update()
    end)
    test("C05",function()
        for i,panel in ipairs({F,W,G}) do
            tab(i)
            local bar=panel.scrollbar
            assert(bar:IsVisible())
            call(bar,"OnMouseWheel",-999)
            assert(bar.lastOffset==bar.lastMaxOffset and bar.lastOffset>0)
            call(bar,"OnMouseWheel",999)
            assert(bar.lastOffset==0)
        end
        tab(1)
    end)
    test("C06",function()
        for _,edit in ipairs({search,DFUI_WhoSearchBox,DFUI_GuildSearchBox}) do
            local cleared=0
            function edit:ClearFocus() cleared=cleared+1 end
            input(edit,"xxxx")
            call(edit,"OnEscapePressed")
            assert(edit:GetText()=="" and cleared==1)
            call(edit,"OnTextChanged")
        end
        local c=DFUI_WhoClass
        over(c,true)
        call(c,"OnMouseDown","LeftButton")
        over(c,false)
        call(c,"OnMouseUp","LeftButton")
        assert(not c.dfFeedback:IsShown() and c.dfFeedback.solid[4]<.2)
    end)
    test("C07",function()
        h.advance(1)
        click(a); h.advance(.05); click(b); h.advance(.05); click(a)
        assert(not tellName())
        h.advance(.1); click(a)
        assert(tellName()==a.name)
        click(a,"RightButton")
        local name,action=a.name,h.menu()[1].func
        call(a,"OnMouseWheel",-4)
        assert(a.name~=name)
        h.resetTell();action()
        assert(tellName()==name)
        call(a,"OnMouseWheel",999)
    end)
    test("C08",function()
        local n=table.getn(h.frames)
        for loop=1,4 do
            for i=1,4 do tab(i) end
        end
        tab(1)
        assert(table.getn(h.frames)==n and DFUI_CharacterDB.unrelated==h.saved)
        assert(not WhoFrameDropDown._dfBg or not WhoFrameDropDown._dfBg:IsShown())
    end)

    local origInfo,origNum=GetFriendInfo,GetNumFriends
    local function offline()
        function GetFriendInfo(i) return h.friend[i],60,h.mage,"",nil,"" end
        FriendsList_Update()
    end
    local function restore()
        GetFriendInfo,GetNumFriends=origInfo,origNum
        FriendsList_Update()
    end
    test("F01",function()
        -- Mixed roster from screenshot feedback: three known classes and nine missing.
        function GetNumFriends() return 12 end
        function GetFriendInfo(i)
            if i==1 or i==3 or i==5 then return h.friend[i],60,h.mage,"",nil,"" end
            return h.friend[i],0,"未知","",nil,""
        end
        FriendsList_Update()
        for i=1,9 do
            local r=_G["DFUI_FriendRow"..i]
            assert(r:IsVisible() and r.icon:IsVisible() and r.iconRim:IsVisible())
            assert(r.title.height==19 and r.title.x==44 and r.zoneText.y==-18 and r.zoneText:GetText()==DFUI.L("离线"))
            assert(r.job:GetText()==((i==1 or i==3 or i==5) and h.mage or ""))
        end
        for _,r in ipairs({a,DFUI_FriendRow4,DFUI_FriendRow5}) do
            h.advance(1)
            click(r)
            assert(F.card.face:IsVisible() and F.card.face.path==r.icon.path and F.card.faceRim:IsVisible())
            assert(F.card.heading.x==58 and F.card.note.x==58 and contains(F.card.heading,r.name))
        end
        GetNumFriends=origNum
        offline()
        for i=1,10 do
            h.advance(1)
            checkHover(a,b)
            over(b.star,true)
            assert(b.hover:IsShown() and b.icon.desat and b.dot:IsShown() and b.title:GetText()~="")
            over(b.star,false)
            assert(not b.hover:IsShown() and a.edge:IsShown())
        end
    end)
    test("F02",function()
        function GetNumFriends() return 0 end
        FriendsList_Update()
        assert(not F.empty:IsVisible() and not a:IsVisible() and not F.card:IsVisible())
        assert(F.top==428 and button(holder,DFUI.L("添加好友")):IsVisible() and not button(holder,DFUI.L("添加好友")).dfDisabled)
        assert(button(holder,DFUI.L("发送信息")).dfDisabled)
        GetNumFriends=origNum
        local flag=""
        function GetFriendInfo(i) return h.friend[i],60,h.mage,"Town",true,flag end
        for _,v in ipairs({"","AFK","DND",""}) do
            flag=v
            FriendsList_Update()
            assert(a.clockH:IsShown()==(v~="") and a.clockV:IsShown()==(v=="AFK"))
            if v=="DND" then assert(a.dot.red>a.dot.green and a.clockH.width==6)
            elseif v=="AFK" then assert(a.clockH.width==4 and a.dot.red>a.dot.blue)
            else assert(a.dot.green>a.dot.red) end
        end
        offline()
        assert(a.dot.red==a.dot.green and not a.clockH:IsShown())
        restore()
    end)
    test("F03",function()
        h.advance(1);click(a)
        assert(F.card.face:IsShown() and F.card.faceRim:IsShown())
        input(search,"no_such_player")
        assert(not F.card.face:IsShown() and not F.card.faceRim:IsShown() and F.card.heading.width==420)
        db.notes.Friend2="OfflineOnly"
        input(search,"OfflineOnly")
        assert(a.name=="Friend2" and not a.online)
        h.advance(1);click(a)
        assert(F.card.face:IsShown() and F.card.faceRim:IsShown() and F.card.heading.width==294)
        input(search,"")
    end)
    test("F04",function()
        click(a.star)
        assert(db.stars.Friend1 and a.name=="Friend1")
        click(DFUI_FriendGrouponline)
        db.notes.Friend3="Alchemy"
        input(search,"ALCHEMY")
        assert(a.name=="Friend3" and not b:IsVisible())
        input(search,"")
        assert(db.folded.online and a.name=="Friend1" and b.name=="Friend2")
        click(DFUI_FriendGrouponline)
        click(a.star)
        assert(not db.stars.Friend1)
    end)
    test("F05",function()
        local old=a.name
        call(a.star,"OnMouseDown","LeftButton")
        call(a.star,"OnMouseWheel",-3)
        local new=a.name
        click(a.star)
        assert(new~=old and not db.stars[old] and not db.stars[new])
        call(a,"OnMouseWheel",999)
        call(a.star,"OnMouseDown","LeftButton")
        click(a.star)
        assert(db.stars[old])
        click(a.star)
    end)
    test("F06",function()
        h.advance(1);click(a)
        local old=db.notes[a.name]
        click(DFUI_EditFriendNote)
        local edit=DFUI_FriendNoteInput
        edit:SetText("cancel")
        call(edit,"OnEscapePressed")
        assert(db.notes[a.name]==old)
        click(DFUI_EditFriendNote)
        edit:SetText("  测试 备忘  ")
        call(edit,"OnEnterPressed")
        assert(db.notes[a.name]=="测试 备忘")
        tab(2);tab(1)
        input(search,"备忘")
        assert(a.name=="Friend1" and not b:IsVisible())
        input(search,"")
    end)
    test("F07",function()
        db.recent={{name="Old",recent=true},{name="Old",recent=true},false,{}}
        fire("PARTY_MEMBERS_CHANGED");tick();tick()
        assert(table.getn(db.recent)==2)
        h.setRaid(40)
        fire("RAID_ROSTER_UPDATE");tick();tick()
        assert(table.getn(db.recent)==40 and db.recent[40].name=="Player40")
        local first,last=db.recent[1],db.recent[40]
        local info,day=GetRaidRosterInfo,date
        function date(fmt)
            if fmt=="%m-%d %H:%M" then return "01-02 03:04" end
            return day and day(fmt) or ""
        end
        function GetRaidRosterInfo(i)
            if i==1 then return last.name,0,1,42,"Mage","MAGE","NewZone" end
            if i==40 then return info(1) end
            return info(i)
        end
        fire("RAID_ROSTER_UPDATE");tick();tick()
        assert(db.recent[1]==last and db.recent[40]==first and last.level==42 and last.zone=="NewZone")
        assert(last.date=="01-02 03:04" and last.name=="Player40")
        GetRaidRosterInfo,date=info,day
        fire("RAID_ROSTER_UPDATE");tick();tick()
        assert(db.recent[1]==first and db.recent[40]==last and last.zone=="City" and last.level==60)
        h.setRaid(0)
        click(DFUI_FriendSub2);tick()
        assert(not a.dot:IsShown() and not a.star:IsShown() and a.hint==DFUI.L("历史记录，在线状态未知"))
        input(search,"player40")
        assert(a.name=="Player40")
        input(search,"")
    end)
    test("F08",function()
        click(DFUI_FriendSub3);tick()
        local slider=h.ignoreSlider
        for i=3,22 do h.ignores[i]="Ignore"..i end
        slider:SetValue(0);SetSelectedIgnore(2);tick()
        local first=FriendsFrameIgnoreButton1
        call(first,"OnMouseDown","LeftButton")
        slider:SetValue(32);tick();click(first)
        assert(FriendsFrame.selectedIgnore==2)
        slider:SetValue(16);tick()
        assert(first.dfHighlight:IsShown() and not a:IsVisible())
        call(first,"OnMouseDown","LeftButton");click(first)
        assert(FriendsFrame.selectedIgnore==2)
    end)
    test("F09",function()
        db.notes.Troll="private"
        input(search,"Troll")
        assert(a.name=="Troll" and not a.extra and FriendsFrameIgnoreButton1.alpha==0)
        click(a)
        click(FriendsFrameStopIgnoreButton)
        h.ignores[2]="Replacement"
        h.accept("Troll","allow")
        assert(not h.unignored())
        h.ignores[2]="Troll"
        input(search,"")
        assert(FriendsFrameIgnoreButton1.alpha==1)
        click(FriendsFrameStopIgnoreButton)
        h.accept("Troll","allow")
        assert(h.unignored()=="Troll")
        click(DFUI_FriendSub1);tick()
    end)
    test("F10",function()
        db.notes.Friend2="OfflineOnly"
        input(search,"OfflineOnly")
        assert(a.name=="Friend2" and not a.online)
        h.advance(1);click(a)
        click(a,"RightButton")
        assert(button(holder,DFUI.L("发送信息")).dfDisabled and h.menu()[2].disabled)
        h.menu()[4].func();h.cancel()
        assert(not h.removed())
        click(a,"RightButton");h.menu()[4].func();h.accept("Friend2","remove")
        assert(h.removed()=="Friend2")
        input(search,"")
        click(DFUI_FriendSub2);tick()
        local name=a.name
        click(a,"RightButton")
        h.menu()[4].func();h.accept(name,"ignore")
        assert(h.ignored()==name)
        click(DFUI_FriendSub1);tick()
    end)


    tab(2)
    local edit=DFUI_WhoSearchBox
    local refresh=button(W,DFUI.L("刷新"))
    local function ready() h.advance(6);tick() end
    local function reply() fire("WHO_LIST_UPDATE");tick() end
    local function submit(q)
        ready()
        input(edit,q)
        call(edit,"OnEnterPressed")
    end
    local function field(i)
        click(DFUI_WhoHeaderzone,"RightButton")
        h.menu()[i].func()
    end
    local whoA,whoB=DFUI_WhoRow1,DFUI_WhoRow2
    test("W01",function()
        local last
        for _,control in ipairs({DFUI_WhoClass,DFUI_WhoLevel,DFUI_WhoZone}) do
            assert(control.width==DFUI_WhoClass.width and control.arrow.x>=control.label.x+control.label.width+2)
            if last then assert(math.abs(control.x-last.x-last.width-5)<.01) end
            last=control
        end
        assert(WhoFrameDropDown.alpha==0 and WhoFrameDropDown.mouse==false)
        assert(not WhoFrameDropDown._dfBg or not WhoFrameDropDown._dfBg:IsShown())
        assert(DFUI_WhoHistory.y-DFUI_WhoHistory.height/2==edit.parent.y-edit.parent.height/2)
    end)
    test("W02",function()
        DFUI_WhoClass:Select("法师")
        DFUI_WhoLevel:Select("60 级")
        DFUI_WhoZone:Select("Town")
        submit("  Test  ")
        assert(h.query()=='Test c-"'..h.mage..'" 60-60 z-"Town"',h.query())
        reply()
        assert(whoA.icon.uv and whoA.name==h.who[1])
        click(DFUI_WhoReset)
    end)
    test("W03",function()
        local z=DFUI_WhoZone
        local original=GetRealZoneText
        function GetRealZoneText() return "NewTown" end
        local n
        for i=1,2 do
            click(z)
            local last=h.menu()[table.getn(h.menu())]
            assert(last.hasArrow)
            UIDROPDOWNMENU_MENU_VALUE=last.value
            local start=table.getn(h.menu())
            FriendsDropDown.initialize(2)
            local count=table.getn(h.menu())-start
            assert(not n or n==count)
            n=count
            assert(h.menu()[start+count].text=="NewTown")
        end
        z:Select(string.rep("城",24));over(z,true)
        assert(owner==z and title==z.value)
        z:Select("Town")
        assert(owner~=z)
        over(z,false)
        click(DFUI_WhoReset)
        GetRealZoneText=original
    end)
    test("W04",function()
        click(whoA)
        local n=h.sends()
        submit("delayed")
        for i=1,4 do
            h.advance(1);tick()
            click(refresh);call(edit,"OnEnterPressed");click(button(W,DFUI.L("查找")))
            assert(h.sends()==n+1 and refresh.dfDisabled and not WhoFrame.selectedWho)
            assert(not whoA:IsVisible() and W.empty:IsVisible())
        end
        h.advance(1);tick()
        assert(not refresh.dfDisabled)
        click(refresh)
        assert(h.sends()==n+2 and h.query()=="delayed")
        reply()
    end)
    test("W05",function()
        local num=GetNumWhoResults
        GetNumWhoResults=function() return 0 end
        submit("nothing");reply()
        assert(W.emptyReset:IsVisible() and not whoA:IsVisible() and W.hint:GetText()=="")
        local old=h.sends()
        click(W.emptyReset)
        assert(edit:GetText()=="" and h.sends()==old and not W.emptyReset:IsShown())
        GetNumWhoResults=num
        for i=1,11 do submit("query"..i);reply() end
        submit("query6");reply()
        assert(table.getn(db.queries)==10 and db.queries[1]=="query6" and db.queries[2]=="query11")
        local seen={}
        for _,v in ipairs(db.queries) do assert(v~="query1" and not seen[v]);seen[v]=true end
        click(DFUI_WhoHistory);h.menu()[2].func()
        assert(h.sends()==old+12 and edit:GetText()=="query11")
        submit("");reply()
        assert(db.queries[1]=="query6")
    end)
    test("W06",function()
        local original=SortWho
        local w=h.who
        function SortWho(k) w[1],w[2]=w[2],w[1];original(k) end
        h.advance(1);click(whoA)
        local initial=whoA.name
        for _,k in ipairs({"name","level","class","zone","guild"}) do
            click(_G["DFUI_WhoHeader"..k])
            assert(h.sort()==k and w[WhoFrame.selectedWho]==initial)
            h.resetTell()
            click(button(W,DFUI.L("发送信息")))
            assert(tellName()==initial)
        end
        SortWho=original
        submit("next");reply()
        assert(not WhoFrame.selectedWho and W.scrollbar.lastOffset==0)
    end)
    test("W07",function()
        local orig=GetWhoInfo
        function GetWhoInfo(i) return h.who[i],"",60,"Human",h.mage,nil end
        field(2)
        assert(h.sort()=="race" and whoA.zoneText:GetText()=="Human")
        field(3)
        assert(whoA.zoneText:GetText()==DFUI.L("无公会") and whoA.guild:GetText()=="—")
        click(DFUI_WhoHeaderguild)
        assert(h.sort()=="zone")
        field(1)
        assert(whoA.zoneText:GetText()=="—" and whoA.guild:GetText()==DFUI.L("无公会"))
        GetWhoInfo=orig
        reply()
    end)
    test("W08",function()
        submit("late")
        assert(h.route()==1)
        tab(1)
        h.who[1]="LateResult"
        reply()
        assert(F:IsVisible() and not W:IsVisible())
        tab(2)
        assert(whoA.name=="LateResult" and not WhoFrame.selectedWho)
        tab(1)
        SetWhoToUI(0)
        local n=h.sends()
        SendWho("external")
        assert(h.sends()==n+1 and h.route()==0)
        tab(2)
        assert(h.sends()==n+1)
    end)
    test("W09",function()
        local sent,invited
        function AddFriend(name) sent=name end
        function InviteUnit(name) invited=name end
        click(whoA,"RightButton")
        local name,action=whoA.name,h.menu()[1].func
        call(whoA,"OnMouseWheel",-3)
        h.resetTell();action()
        assert(tellName()==name and whoA.name~=name)
        click(button(W,DFUI.L("添加好友")));click(button(W,DFUI.L("组队邀请")))
        assert(sent==name and invited==name)
        reply()
        assert(button(W,DFUI.L("组队邀请")).dfDisabled and button(W,DFUI.L("发送信息")).dfDisabled)
    end)

    local ga,gb,detail=DFUI_GuildRow1,DFUI_GuildRow2,h.detail
    local off=G.offline
    local function offlineGuild(show)
        off:SetChecked(show and 1 or nil)
        click(off)
    end
    local function roster() fire("GUILD_ROSTER_UPDATE");tick() end
    test("G01",function()
        tab(3)
        h.setGuild(false);fire("PLAYER_GUILD_UPDATE");tick()
        assert(h.bg.Tabs[3].mouse==0 and F:IsVisible() and not G:IsVisible())
        h.setGuild(true);fire("PLAYER_GUILD_UPDATE")
        assert(h.bg.Tabs[3].mouse==1)
        tab(3)
    end)
    test("G02",function()
        assert(not off:GetChecked() and gb.name=="Guild3")
        offlineGuild(true)
        assert(gb.name=="Guild2" and db.guildOffline==1)
        local totals=findText(G,DFUI.L("成员").." |c")
        assert(contains(totals,"500") and contains(totals,"499"))
        tab(2);tab(3)
        assert(off:GetChecked()==1)
        offlineGuild(false)
        assert(gb.name=="Guild3" and db.guildOffline==0)
    end)
    test("G03",function()
        local msg=string.rep("测试",40)
        function GetGuildRosterMOTD() return msg end
        over(DFUI_GuildMOTD,true)
        assert(body==msg)
        msg="changed";fire("GUILD_MOTD")
        assert(body==msg)
        click(DFUI_GuildMOTD)
        assert(not GuildMOTDEditButton.clicked)
        h.editMOTD(true)
        click(DFUI_GuildMOTD)
        assert(GuildMOTDEditButton.clicked==1)
        over(DFUI_GuildMOTD,false)
    end)
    test("G04",function()
        local orig=GetGuildRosterInfo
        function GetGuildRosterInfo(i)
            if i==35 then return h.guild[i],"Archivist",2,50,h.mage,"Town","PublicTag","SecretTag",true end
            return orig(i)
        end
        local box=DFUI_GuildSearchBox
        for _,q in ipairs({"Guild35","archivist","publictag"}) do
            input(box,q);assert(ga.name=="Guild35")
        end
        DFUI_GuildClass:Select("牧师")
        assert(G.emptyReset:IsVisible() and not ga:IsVisible())
        DFUI_GuildClass:Select("法师")
        assert(ga:IsVisible() and not gb:IsVisible())
        input(box,"secrettag")
        assert(not ga:IsVisible())
        click(G.emptyReset)
        call(box,"OnTextChanged")
        assert(ga.name=="Guild1" and not off:GetChecked())
        GetGuildRosterInfo=orig
    end)
    test("G05",function()
        offlineGuild(true)
        for i,mode in ipairs({{"name","zone","level","class"},{"name","online","rank","note"}}) do
            for k,key in ipairs(mode) do
                local header=_G["GuildFrameColumnHeader"..k]
                local first=ga.name
                assert(header:IsVisible() and header:IsEnabled() and header:GetParent()==G)
                GuildFrame.lastSort=nil
                click(header);tick()
                assert(GuildFrame.lastSort==key and ga.name~=first)
            end
            if i==1 then click(DFUI_GuildMode);tick() end
        end
        local n=0
        GetGuildRosterLastOnline=function() n=n+1;return 0,0,3,0 end
        roster()
        local last=string.format(DFUI.L("%d 天前"),3)
        assert(n==1 and gb.zoneText:GetText()==last and string.find(gb.extra,last,1,true))
        h.resetTell();click(gb)
        assert(detail:IsVisible() and GetGuildRosterSelection()==2)
        h.advance(.1);click(gb)
        assert(not detail:IsVisible() and GetGuildRosterSelection()==0 and not tellName())
        click(DFUI_GuildMode);tick()
        offlineGuild(false)
    end)
    test("G06",function()
        for _,x in ipairs({2,UIParent:GetWidth()-h.bg.width-2}) do
            h.setLeft(x)
            GuildInfoFrame:Show();GuildControlPopupFrame:Show()
            h.advance(1);over(ga,true);click(ga)
            assert(detail:IsVisible() and detail.x==(x==2 and 6 or -6))
            assert(not GuildInfoFrame:IsShown() and not GuildControlPopupFrame:IsShown() and owner~=ga)
            over(ga,false)
            input(DFUI_GuildSearchBox,"Guild333")
            assert(not detail:IsVisible())
            input(DFUI_GuildSearchBox,"")
        end
    end)
    test("G07",function()
        h.advance(1);click(ga)
        assert(detail.height==281 and OfficerNoteText:GetText()=="")
        h.setOfficer(true);GuildStatus_Update()
        local reader=OfficerNoteText.dfReader
        assert(reader:IsVisible() and detail.height==350)
        over(reader,true)
        assert(owner==reader and body=="Officer 1")
        over(reader,false)
        function CanEditOfficerNote() return true end
        roster()
        assert(not reader:IsShown() and GuildMemberOfficerNoteBackground.mouse and GuildMemberOfficerNoteBackground:GetScript("OnMouseUp")==noop)
        function CanEditOfficerNote() return false end
        roster()
        assert(reader:IsVisible() and not GuildMemberOfficerNoteBackground.mouse)
    end)
    test("G08",function()
        over(OfficerNoteText.dfReader,true)
        assert(body=="Officer 1")
        h.setOfficer(false);roster()
        assert(not owner and not OfficerNoteText.dfFullNote and OfficerNoteText:GetText()=="" and detail.height==281)
        detail:Hide();h.setOfficer(true)
        h.advance(1);click(gb)
        assert(OfficerNoteText:GetText()=="Officer 3")
        detail:Hide()
        assert(OfficerNoteText:GetText()=="")
    end)
    test("G09",function()
        h.resetTell();h.advance(1);click(ga)
        assert(detail:IsVisible() and GetGuildRosterSelection()==1)
        h.advance(.1);click(ga)
        assert(not tellName() and not detail:IsVisible() and GetGuildRosterSelection()==0)
        click(ga)
        local orig=GetGuildRosterInfo
        function GetGuildRosterInfo(i)
            if i==1 then return h.guild[i],"Rank",1,60,h.mage,"Town","","",nil end
            return orig(i)
        end
        h.resetTell();h.advance(.1);click(ga)
        assert(not tellName() and not detail:IsVisible() and GetGuildRosterSelection()==0)
        GetGuildRosterInfo=orig
        click(ga)
        assert(detail:IsVisible() and GetGuildRosterSelection()==1)
        h.guild[1],h.guild[3]=h.guild[3],h.guild[1]
        roster()
        assert(not detail:IsVisible() and GetGuildRosterSelection()==0)
    end)
    test("G10",function()
        local add,control=button(G,"添加成员"),button(G,"公会控制")
        click(button(G,"公会信息"))
        assert(GuildFrameGuildInformationButton.clicked==1)
        assert(add.dfDisabled and control.dfDisabled)
        GuildFrameAddMemberButton:Enable();GuildStatus_Update();tick()
        click(add)
        assert(GuildFrameAddMemberButton.clicked==1 and control.dfDisabled)
        GuildFrameControlButton:Enable();GuildStatus_Update();tick()
        click(control)
        assert(GuildFrameControlButton.clicked==1)
        GuildFrameControlButton:Disable();GuildStatus_Update();tick()
        assert(control.dfDisabled)
        assert(GuildFramePromoteButton.x+GuildFramePromoteButton.width<GuildFrameDemoteButton.x)
        assert(GuildMemberGroupInviteButton:GetScript("OnClick")==noop)
    end)
    test("G11",function()
        offlineGuild(true)
        for i=501,868 do h.guild[i]="Guild"..i end
        h.resetReads()
        for i=1,25 do fire("GUILD_ROSTER_UPDATE") end
        tick()
        assert(h.reads()==868+13)
        h.resetReads()
        for i=1,100 do call(ga,"OnMouseWheel",-10) end
        assert(DFUI_GuildRow13.name=="Guild868")
        for i=1,100 do call(ga,"OnMouseWheel",10) end
        assert(h.reads()==200*13)
        click(ga)
        assert(detail:IsVisible())
        tab(4)
        assert(not detail:IsShown() and GetGuildRosterSelection()==0)
        h.resetReads();roster()
        assert(h.reads()==0)
    end)

    -- Deferred roster fixture. Capture native drag requests separately from delivery.
    local slots,people,rows,groups,requests={},{},{},{},{}
    local leader,officer,hover,target,pull
    function IsRaidLeader() return leader end
    function IsRaidOfficer() return officer end
    function UnitIsUnit(u,t) return u==target and t=="target" end
    function MouseIsOver(f) return f==hover end
    function GetRaidRosterInfo(i)
        local p=people[i]
        if p and i<=GetNumRaidMembers() then
            return p.name,0,p.group,60,"Mage",i==2 and "PRIEST" or "MAGE","City",p.up,p.dead
        end
    end
    local function capture()
        local slot=TARGET_RAID_SLOT
        if slot then
            table.insert(requests,{src=this:GetID(),dest=slot.button and _G[slot.button]:GetID(),
                group=slot:GetParent():GetID()})
        end
        MOVING_RAID_MEMBER=nil
    end
    local function pullout() pull=this:GetText() end
    for i=1,8 do
        local key="RaidGroup"..i
        local group=CreateFrame("Frame",key,RaidFrame)
        group:SetID(i)
        groups[i]=group
        CreateFrame("Button",key.."Label",group):SetScript("OnDragStart",pullout)
        for j=1,5 do
            local n=(i-1)*5+j
            local slot=CreateFrame("Button",key.."Slot"..j,group)
            local line=slot:CreateTexture(nil,"HIGHLIGHT")
            function slot:GetHighlightTexture() return line end
            function slot:UnlockHighlight() self.locked=false end
            local empty=CreateFrame("FontString",nil,slot)
            function slot:GetRegions() return empty end
            slots[n]=slot
            local k="RaidGroupButton"..n
            local row=CreateFrame("Button",k,RaidFrame)
            row:SetID(n)
            row.unit="raid"..n
            row:SetScript("OnDragStart",function() MOVING_RAID_MEMBER=this end)
            row:SetScript("OnDragStop",capture)
            local job=CreateFrame("Button",k.."Class",row)
            job:SetText(n==2 and "Priest" or "Mage")
            job:SetScript("OnDragStart",pullout)
            CreateFrame("Texture",k.."RankIcon",row)
            CreateFrame("FontString",k.."Name",row)
            CreateFrame("FontString",k.."Level",row)
            rows[n]=row
            people[n]={name="Player"..n,group=i,up=true,dead=false}
        end
    end
    CreateFrame("Button","RaidFrameReadyCheckButton",RaidFrame)
    CreateFrame("Button","RaidFrameAddMemberButton",RaidFrame)
    local function layout(n)
        h.setRaid(n)
        for _,g in ipairs(groups) do g.nextIndex=1 end
        for _,s in ipairs(slots) do s.button=nil end
        for i=1,n do
            local p,b=people[i],rows[i]
            local g=groups[p.group]
            assert(g.nextIndex<=5)
            local slot=slots[(p.group-1)*5+g.nextIndex]
            b.name,b.subgroup,b.slot=p.name,p.group,slot:GetName()
            slot.button=b:GetName()
            g.nextIndex=g.nextIndex+1
        end
        RaidFrame_Update()
        tick()
    end
    local function deliver(req)
        local p=people[req.src]
        if req.dest then people[req.dest].group=p.group end
        p.group=req.group
        layout(GetNumRaidMembers())
    end
    local level
    local function start(i,k)
        local b=rows[i]
        level=b:GetFrameLevel()
        call(b,"OnMouseDown","LeftButton")
        call(b,"OnDragStart")
        assert(MOVING_RAID_MEMBER==b and b.dfDragBg:IsShown() and b:GetFrameLevel()==level+3)
        hover=slots[k]
        TARGET_RAID_SLOT=hover
        if hover then hover.locked=true end
    end
    local function release(i,n)
        local b=rows[i]
        call(b,"OnDragStop")
        call(b,"OnDragStop")
        assert(not MOVING_RAID_MEMBER and not TARGET_RAID_SLOT and not b.dfDragBg:IsShown())
        assert(b:GetFrameLevel()==level and table.getn(requests)==n)
        for _,s in ipairs(slots) do assert(not s.locked) end
        hover=nil
    end
    local function counts(n,up,alive)
        local fs=findText(R,DFUI.L("团队").." |cffffd46b")
        assert(contains(fs,DFUI.L("团队").." |cffffd46b"..n.." / 40|r"))
        assert(contains(fs,DFUI.L("在线").." |cffffd46b"..up.."|r") and contains(fs,DFUI.L("存活").." |cffffd46b"..alive.."|r"))
    end
    test("R01",function()
        fire("ADDON_LOADED","Blizzard_RaidUI")
        layout(0)
        assert(R.hint:GetText()=="" and RaidFrameConvertToRaidButton.width==134)
        layout(5)
        tab(1);tab(4)
        counts(5,5,5)
        layout(0)
        assert(findText(R,DFUI.L("团队").." |cffffd46b0 / 40|r") and DFUI_RaidClassMAGE:IsVisible())
        assert(R.hint:GetText()=="" and DFUI_RaidClassMAGE.count:GetText()==0)
    end)
    test("R02",function()
        people[1].name=string.rep("隊",12)
        layout(40)
        counts(40,40,40)
        for i,g in ipairs(groups) do
            assert(g.dfCount:GetText()=="5 / 5" and g.x==math.mod(i-1,2)*223.5)
            assert(g.y==-math.floor((i-1)/2)*111)
        end
        assert(DFUI_RaidClassMAGE.count:GetText()==39 and DFUI_RaidClassPRIEST.count:GetText()==1)
        assert(RaidGroupButton1Name:GetStringWidth()<=82 and rows[1].name==people[1].name)
        people[1].name="Player1"
        layout(39)
        assert(groups[8].dfCount:GetText()=="4 / 5" and slots[40].dfEmpty:IsShown())
        assert(RaidGroupButton1Name:GetText()=="Player1")
        layout(40)
        assert(not slots[40].dfEmpty:IsShown())
    end)
    test("R03",function()
        people[1].dead=true
        fire("UNIT_HEALTH","raid1");tick()
        counts(40,40,39)
        assert(rows[1].dfState:GetText()==DFUI.L("阵亡"))
        people[2].up=false
        fire("UNIT_HEALTH","raid2");tick()
        counts(40,39,38)
        assert(rows[2].dfState:GetText()==DFUI.L("离线") and rows[2].dfIcon.desat)
        people[1].dead,people[2].up=false,true
        layout(40);tab(1);tab(4)
        counts(40,40,40)
        assert(not rows[2].dfIcon.desat and rows[1].dfState:GetText()=="")
    end)
    test("R04",function()
        local mage=DFUI_RaidClassMAGE
        click(mage);click(DFUI_RaidClassWARRIOR)
        assert(rows[2].alpha==.28 and mage.mark:IsShown())
        over(RaidGroupButton2Class,true)
        assert(rows[2].alpha==1 and rows[2].dfHover:IsShown())
        over(RaidGroupButton2Class,false)
        target="raid2"
        fire("PLAYER_TARGET_CHANGED");tick()
        assert(rows[2].dfEdge:IsShown() and rows[2].alpha==1)
        target=nil
        fire("PLAYER_TARGET_CHANGED");tick()
        assert(rows[2].alpha==.28)
        click(mage)
        click(DFUI_RaidClassPRIEST);layout(1)
        assert(not DFUI_RaidClassPRIEST.mark:IsShown() and rows[1].alpha==1)
        layout(40)
    end)
    test("R05",function()
        assert(R.hint:GetText()==DFUI.L("拖动组名创建框体"))
        call(rows[1],"OnMouseDown","LeftButton")
        call(rows[1],"OnDragStart")
        assert(not MOVING_RAID_MEMBER)
        officer=true
        layout(40)
        assert(R.hint:GetText()==DFUI.L("拖动成员调整小队") and RaidFrameReadyCheckButton.width==134)
        start(1,1);release(1,0)
        officer,leader=nil,true
    end)
    test("R06",function()
        layout(39)
        start(1,40)
        local line=slots[40]:GetHighlightTexture()
        assert(line.blend=="BLEND" and line.height<=2)
        release(1,1)
        assert(not requests[1].dest and requests[1].group==8 and people[1].group==1)
        deliver(requests[1])
        tab(1);tab(4)
        assert(rows[1].subgroup==8 and groups[1].dfCount:GetText()=="4 / 5" and groups[8].dfCount:GetText()=="5 / 5")
        counts(39,39,39)
    end)
    test("R07",function()
        people[1].group=1
        layout(40)
        start(1,40);release(1,2)
        assert(requests[2].dest==40 and requests[2].src==1 and rows[1].subgroup==1)
        deliver(requests[2])
        assert(rows[1].subgroup==8 and rows[40].subgroup==1)
        for _,g in ipairs(groups) do assert(g.dfCount:GetText()=="5 / 5") end
        counts(40,40,40)
        people[1].group,people[40].group=1,8
        layout(40)
    end)
    test("R08",function()
        start(1,1);release(1,2)
        start(1,2);release(1,2)
        start(1,nil);release(1,2)
        start(1,40)
        slots[39].locked=true
        hover=nil
        release(1,2)
        start(1,6);release(1,3)
        assert(requests[3].dest==6)
        deliver(requests[3])
    end)
    test("R09",function()
        start(2,40);call(RaidFrame,"OnHide");release(2,3)
        start(2,40);tab(1);release(2,3)
        tab(4)
        leader,officer=nil,true
        start(2,40);officer=nil;release(2,3)
        officer=true
        start(2,40);release(2,4)
        deliver(requests[4])
    end)
    test("R10",function()
        call(rows[3],"OnMouseDown","LeftButton")
        people[3].name="NewName"
        layout(40)
        call(rows[3],"OnDragStart")
        assert(not MOVING_RAID_MEMBER)
        start(3,40)
        people[4].name="Replacement"
        layout(40)
        release(3,4)
        start(3,40)
        people[5].dead=true
        fire("UNIT_HEALTH","raid5");tick()
        counts(40,40,39)
        assert(MOVING_RAID_MEMBER==rows[3])
        release(3,5)
        deliver(requests[5])
    end)
    test("R11",function()
        for i,p in ipairs(people) do p.group=math.ceil(i/5);p.dead=false end
        layout(39)
        start(1,40);release(1,6)
        start(2,6);release(2,7)
        assert(not requests[6].dest and requests[6].group==8 and requests[7].dest==6)
        assert(rows[1].subgroup==1 and rows[2].subgroup==1)
        deliver(requests[6]);deliver(requests[7])
        start(3,11);release(3,8)
        deliver(requests[8]);tab(2);tab(4)
        counts(39,39,39)
        assert(rows[1].subgroup==8 and rows[2].subgroup==2 and rows[6].subgroup==1)
        assert(rows[3].subgroup==3 and rows[11].subgroup==1)
        local seen={}
        for _,s in ipairs(slots) do
            if s.button then assert(not seen[s.button]);seen[s.button]=true end
        end
        for i=1,39 do assert(seen[rows[i]:GetName()]) end
    end)
    test("R12",function()
        local name="ОченьДлинныйКласс"
        RaidGroupButton1Class:SetText(name)
        layout(39)
        call(RaidGroup1Label,"OnDragStart")
        assert(pull==string.format(DFUI.L("第 %d 小队"),1))
        call(RaidGroupButton1Class,"OnDragStart")
        assert(pull==name and RaidGroupButton1Class.alpha==0 and rows[1].dfState:GetStringWidth()<=59)
        assert(table.getn(requests)==8 and not MOVING_RAID_MEMBER)
    end)
end
