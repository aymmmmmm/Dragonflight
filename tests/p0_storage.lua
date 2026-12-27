-- Synthetic SavedVariable roots only. No loading of player files.
local log,failed=print,0
DFUI_TEST_TOC=arg[2] or "Dragonflight.toc"
local file=assert(io.open("tests/native.lua"))
local src=file:read("*a") file:close()
local install=assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))
local runs,owner,bindings,layouts
local function setup()
    install()
    DFF_PROFILES,DFF_DB_SETUP,DFF_CUR_PROFILE,DFF_FRAMEPOS=nil,nil,nil,nil
    DFRL_PROFILES,DFRL_DB_SETUP,DFRL_CUR_PROFILE,DFRL_FRAMEPOS=nil,nil,nil,nil
    DFUI_NameplateMigration,DFUI_TweaksMigration,DFUI_SettingsHistory={},{},{}
    DFUI_PlatesCharacter,DFUI_MeterDB,DFUI_BUGS=nil,nil,nil
    runs,owner=0,"Hero"
    UnitName=function(u) if u=="player" then return owner end end
    GetCVar=function(key) return key=="realmName" and "Realm" or "1" end
    bindings={key="ALT-F",action="ACTIONBUTTON3"}
    SetBinding=function() bindings.key="changed" end
    SaveBindings=function() bindings.action="changed" end
    PlaceAction=function() error("login must not touch slots") end
    layouts={["Hero of Realm"]={solo={spells={[1]={name="Flash"}}}},["Alt of Realm"]={group={items={[2]="Food"}}}}
    DFUI_ActionLayouts,DFUI_TalentBars=layouts,{links={[2]="solo"},enabled=true,points={[2]="10/5/36"}}
    DFUI.modules={}
    DFUI:NewMod("Probe",1,function() runs=runs+1 end)
    DFUI:NewDefaults("Probe",{enabled={true}})
end
local function fire(e,a)
    this,event,arg1=DFUI,e,a
    DFUI:GetScript("OnEvent")()
end
local function boot()
    local name=DFUI:GetInfoOrCons("name")
    fire("ADDON_LOADED","Unrelated")
    fire("ADDON_LOADED",name)
    fire("ADDON_LOADED",name)
    assert(runs==1)
    for i=1,4 do fire("PLAYER_ENTERING_WORLD") fire("PLAYER_LEAVING_WORLD") end
    assert(runs==1)
end
local function check(label,fn)
    setup()
    local ok,msg=pcall(fn)
    if ok then log("PASS",label,DFUI_TEST_TOC)
    else failed=failed+1 log("FAIL",label,msg) end
end
local function old()
    return {Main={["GUI-Dragonflight"]={globalFont="Expressway",guiFontScale=1.3},
        Chat={enabled=false},Raid={width=78,hideParty=false},Unknown={original=true},
        _FramePos={PlayerFrame={point="TOPLEFT",ox=17,oy=-161},TargetFrame={x=21,y=78}}},
        Healer={["GUI-Dragonflight"]={guiFontScale=1.2},Auras={playerAuraSize=22}}}
end
local function verify()
    local db=DFUI.tempDB
    assert(DFUI_CUR_PROFILE.Hero=="Main" and db.Unknown.original and db.Probe.enabled)
    assert(db["GUI-Dragonflight"].globalFont=="Expressway" and db["GUI-Dragonflight"].guiFontScale==1.3)
    assert(not db.Chat.enabled and db.Raid.width==78 and not db.Raid.hideParty)
    assert(DFUI_FRAMEPOS.PlayerFrame.ox==17 and DFUI_FRAMEPOS.TargetFrame.y==78)
    assert(bindings.key=="ALT-F" and bindings.action=="ACTIONBUTTON3")
    assert(DFUI.ActionProfiles.Profiles().solo.spells[1].name=="Flash")
    assert(DFUI.ActionProfiles.DB().links[2]=="solo")
    assert(DFUI_PROFILES.Healer.Auras.playerAuraSize==22)
end
check("two reloads, a different character, profile layouts, font and bindings",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    DFF_PROFILES={Main={Chat={enabled=true}}}
    DFF_CUR_PROFILE={Hero="Other"}
    for i=1,3 do
        if i>1 then
            local p,c,pos,db,layout=DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_FRAMEPOS,DFUI_DB_SETUP,DFUI_ActionLayouts
            setup()
            DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_FRAMEPOS,DFUI_DB_SETUP,DFUI_ActionLayouts=p,c,pos,db,layout
        end
        boot() verify() fire("PLAYER_LOGOUT")
    end
    local p,layout=DFUI_PROFILES,DFUI_ActionLayouts
    setup()
    owner="Alt"
    DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_ActionLayouts=p,{Alt="Healer"},layout
    boot()
    assert(DFUI.tempDB.Auras.playerAuraSize==22 and not DFUI.tempDB.Unknown)
    assert(DFUI.ActionProfiles.Profiles().group.items[2]=="Food" and not DFUI.ActionProfiles.Profiles().solo)
    fire("PLAYER_LOGOUT")
    assert(DFUI_PROFILES.Main._FramePos.PlayerFrame.ox==17)
end)
check("empty newer legacy roots do not mask older valid settings",function()
    DFF_PROFILES,DFF_CUR_PROFILE={},{}
    DFRL_PROFILES,DFRL_CUR_PROFILE=old(),{Hero="Main"}
    boot() verify()
end)
check("malformed roots recover usable legacy sections",function()
    DFF_PROFILES,DFF_CUR_PROFILE=old(),{Hero="Main"}
    DFUI_CUR_PROFILE,DFUI_PROFILES,DFUI_FRAMEPOS,DFUI_DB_SETUP=true,8,4,"corrupt"
    boot() verify()
end)
check("invalid layout entries fall back to valid character positions",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    DFUI_PROFILES.Main._FramePos={PlayerFrame="bad",TargetFrame={point="NO",ox=99,oy=91}}
    DFUI_FRAMEPOS={PlayerFrame={point="TOPLEFT",ox=17,oy=-161},TargetFrame={x=21,y=78}}
    boot() verify()
end)
check("invalid migration metadata does not reset valid data",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    DFUI_TweaksMigration={Main={pending=true,edits="invalid",before=1},Healer=true}
    DFUI_NameplateMigration="invalid"
    DFUI_SettingsHistory=27
    boot()
    DFUI:SetTempDB("Raid","width",78)
    verify()
end)
check("damaged account is not treated as a new automation opt-in",function()
    DFUI_PROFILES="wrong type"
    boot()
    assert(DFUI_CUR_PROFILE.Hero=="Default" and not DFUI.tempDB.Assist.autoSell)
end)
check("profile remains correct if name disappears on logout",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    boot()
    DFUI.tempDB.Auras.playerAuraSize=23
    owner=nil fire("PLAYER_LOGOUT")
    assert(DFUI_PROFILES.Main.Auras.playerAuraSize==23 and not DFUI_PROFILES.Default)
end)
check("login without a usable name defers migration and never writes Default",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    local name=DFUI:GetInfoOrCons("name")
    owner=nil
    fire("ADDON_LOADED",name)
    assert(runs==0 and not DFUI.profileCharacter)
    owner,UNKNOWN="Unknown","Unknown"
    fire("ADDON_LOADED",name)
    fire("PLAYER_LOGOUT")
    assert(runs==0 and not DFUI_CUR_PROFILE.Unknown and not DFUI_PROFILES.Default)
    owner="Hero"
    fire("VARIABLES_LOADED")
    fire("ADDON_LOADED",name)
    assert(runs==1 and DFUI.profileCharacter=="Hero")
    verify()
end)
check("missing identity through logout leaves the account untouched",function()
    local p=old()
    DFUI_PROFILES,DFUI_CUR_PROFILE=p,{Hero="Main"}
    owner=""
    fire("ADDON_LOADED",DFUI:GetInfoOrCons("name"))
    fire("VARIABLES_LOADED")
    fire("PLAYER_LOGOUT")
    assert(runs==0 and DFUI_PROFILES==p and not p.Default and not DFUI_CUR_PROFILE[""])
    assert(p.Main.Unknown.original and not DFUI.profileCharacter)
end)
check("no pending automatic load from broken character data",function()
    DFUI_ActionLayouts["Hero of Realm"]="bad"
    DFUI_TalentBars={links=1,points="bad",enabled=true,backup={spells={[1]={name="Flash"}}}}
    local A=DFUI.ActionProfiles
    local db=A.DB()
    assert(type(db.links)=="table" and not next(db.links) and not db.enabled and type(db.points)=="table")
    assert(db.backup.spells[1].name=="Flash")
    assert(not next(A.Profiles()) and DFUI_ActionLayouts["Alt of Realm"].group)
end)
check("damaged protection never consents to selling or moving items, even without Bags",function()
    local I=DFUI.Inventory
    local key=I:CharacterKey()
    local link="|cff9d9d9d|Hitem:42:0:0:0|h[Gray]|h|r"
    I.ItemHints=function() return {} end
    I.VendorValue=function() return 10 end
    local kept={protected={["7"]=true}}
    local function reject(raw)
        DFUI_InventoryDB=raw
        assert(I:Protected(link,0) and not I:CanSellJunk(link,0))
        assert(not I:InitCache() and not I.owner and not I.ready)
        assert(DFUI_InventoryDB==raw)
    end
    reject("invalid")
    reject({[key]=7})
    for _,field in ipairs({"protected","saleExcluded","excluded","routes"}) do
        local damaged={[field]="unreadable"}
        reject({[key]=damaged,Alt=kept})
        assert(damaged[field]=="unreadable" and DFUI_InventoryDB.Alt==kept)
    end
    for _,broken in ipairs({{routes={[2]="1"}},{routes={[6]=5}},{routes={[3]=.5}},
            {autoRoute="false"},{excluded={["1"]=true}},{saleExcluded={["0"]=true}}}) do
        reject({[key]=broken,Alt=kept})
    end
    DFUI_InventoryDB={[key]={protected={[42]=true}}}
    assert(I:Protected(link,0) and not I:CanSellJunk(link,0))
    owner=nil
    reject({Alt=kept})
    owner="Hero"
    DFUI_InventoryDB={Alt=kept,[key]={protected={["42"]=true}}}
    assert(I:InitCache() and I:Protected(link,0) and not I:CanSellJunk(link,0))
    I.owner.protected["42"]=nil
    assert(I:CanSellJunk(link,0) and DFUI_InventoryDB.Alt==kept)
    I.owner.saleExcluded[0]=true
    assert(not I:CanSellJunk(link,0))
end)
check("invalid equipment never reuses a macro ID or rewrites the original",function()
    local E=DFUI.Equipment
    local worn=0
    E.Wear=function() worn=worn+1 end
    local good={name="Tank",id=6,items={[11]=false,[1]="item:109:0:0:0"}}
    for _,broken in ipairs({{sets=true},{sets={true}},{sets={good},lastID="bad"},
            {sets={good,{name="Dupe",id=6,items={}}}},{sets={{name="Broken",items={[99]=false}}}},
            {sets={{name="Broken",items={[1]=true}}}},{sets={[2]=good}},{sets={{name="bad",icon="3",items={}}}},
            {sets={{name="bad",items="bad"}}}}) do
        local raw,seq=broken.sets,broken.lastID
        DFUI_CharacterDB=broken
        E:Init()
        E:WearID(6)
        assert(E.invalidSets and not E:Save("New",{[1]=true}) and worn==0)
        assert(DFUI_CharacterDB==broken and raw==broken.sets and seq==broken.lastID)
    end
    local old={name="Old",items={[11]=false}}
    DFUI_CharacterDB={sets={old,good},lastID=8}
    E:Init()
    assert(not E.invalidSets and old.id==9 and good.id==6)
    E:WearID(6)
    assert(worn==1)
end)
check("malformed inventory history is isolated from other characters",function()
    DFUI_InventoryDB={Alt={bank={slots={false,{id="42",name="Ore",count=3}}}},Invalid=1,[1]={bags={}},Bad={bags="x"}}
    local I=DFUI.Inventory
    assert(I:InitCache() and table.getn(I:HistoryKeys())==2)
    local items,page,pages,stamp,found,total,matched=I:HistoryPage("Alt","bank","Ore",1)
    assert(found and total==1 and matched==1 and items[1].count==3)
    local broken=I:HistoryPage("Bad","bags","",1)
    assert(not next(broken))
    assert(DFUI_InventoryDB.Invalid==1 and DFUI_InventoryDB.Bad.bags=="x")
end)
check("nested colors and invalid dimensions cannot poison otherwise valid profiles",function()
    DFUI_PROFILES,DFUI_CUR_PROFILE=old(),{Hero="Main"}
    local data=DFUI_PROFILES.Main
    data.Player={playerColor={1,"red",0},frameScale=0}
    data.Target={targetColor={.1,.2,.3},frameScale=1.07}
    data.Cast={barWidth=-1,barHeight=15}
    data.HealPredict={predictColor={.2,1},predictAlpha=1/0}
    DFUI_PROFILES.Healer.Player={playerColor={.3,.4,.6},frameScale=1.2}
    boot()
    verify()
    local db=DFUI.tempDB
    assert(db.Player.playerColor[2]==1 and db.Player.frameScale==1,"player defaults")
    assert(db.Target.targetColor[1]==.1 and db.Target.frameScale==1.07,"valid custom settings")
    assert(db.Cast.barWidth==DFUI.defaults.Cast.barWidth[1] and db.Cast.barHeight==15,"cast bar")
    assert(db.HealPredict.predictColor[3]==0 and db.HealPredict.predictAlpha==.6,"prediction layer")
    assert(DFUI_PROFILES.Healer.Player.playerColor[2]==.4 and DFUI_PROFILES.Healer.Player.frameScale==1.2)
    db.Player.playerColor[1]=.4
    assert(DFUI.defaults.Player.playerColor[1][1]==1)
end)
check("error records are bounded, preserve good entries and activate only when requested",function()
    local changes=0
    seterrorhandler=function() changes=changes+1 end
    DFUI_BUGS={entries={"bad",{msg="err",n="?"},{msg="ok",n=5,src="Other"}}}
    DFUI.errors.Start() DFUI.errors.Start()
    assert(changes==1 and table.getn(DFUI.errors.list)==2)
    DFUI.errors._handler("err")
    assert(DFUI.errors.list[1].msg=="ok" and DFUI.errors.list[2].n==2)
end)
assert(failed==0,failed.." storage cases failed")
