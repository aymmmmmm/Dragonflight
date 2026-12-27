-- Use the original target button OnEnter and extended tooltip wrapper when
-- XML and Lua extracts are supplied. The small fallback needs no client files.
return function(mode,xmlPath,luaPath)
    local extended=mode=="extended"
    local button=CreateFrame("Button","TargetFrameDebuff"..(extended and 17 or 1),TargetFrame)
    local id=extended and 17 or 1
    local xml,script,entered,stock
    local function read(path)
        local f=assert(io.open(path,"r"))
        local s=f:read("*a") f:close()
        return s
    end
    if xmlPath then
        xml=read(xmlPath)
        local _,_,body=string.find(xml,'<Button name="TargetDebuffButtonTemplate".-<OnEnter>(.-)</OnEnter>')
        script=assert(loadstring(assert(body),"@TargetDebuffButtonTemplate"))
        assert((string.find(xml,'name="TargetFrameDebuff17"',1,true)~=nil)==extended)
    else
        script=function() GameTooltip:SetUnitDebuff("target",this.id) end
    end
    function button:GetID() return id end
    button:SetScript("OnEnter",script)
    local present=true
    function UnitDebuff(u,i) if present and u=="target" and i==id then return "Poison",1,"Poison" end end
    function GameTooltip:SetUnitDebuff(u,i) entered=i end
    function SetUnitDebuff(u,i,extra) return i,nil,extra end
    stock=SetUnitDebuff
    if extended then
        MAX_TARGET_DEBUFFS=16
        function CheckCustomDebuffs(i) if i>16 then entered=i end end
        if luaPath then
            local s=read(luaPath)
            local start=assert(string.find(s,"local GameTooltip_setdebuff_orig",1,true))
            local finish=assert(string.find(s,"function TargetFrame_OnLoad()",start,true))
            assert(loadstring(string.sub(s,start,finish-1),"@TargetFrame.lua"))()
        else
            function GameTooltip:SetUnitDebuff(u,i)
                if i<=MAX_TARGET_DEBUFFS then entered=i else CheckCustomDebuffs(i) end
            end
        end
    end
    return function(verify,emit)
        local current=button:GetScript("OnEnter")
        if extended then
            this=button
            verify(pcall(current),"native hover before assigning id")
            verify(not entered,"unbound hint")
        else
            verify(current==script and SetUnitDebuff==stock,"standard tooltip handler changed")
        end
        button.id=id
        this=button
        current()
        verify(entered==id,"assigned native hover")
        local a,b,c=SetUnitDebuff("target",id,"extra")
        verify(a==id and b==nil and c=="extra","tooltip helper results")
        if extended then
            present,entered=false,nil
            current()
            verify(not entered,"expired native hover")
        end
        emit("PLAYER_TARGET_CHANGED")
        verify(button:GetScript("OnEnter")==current,"duplicate hover hook")
    end
end
