-- Decoration only. Units below are native FrameXML units, not V1 preview pixels.
setfenv(1, DFUI:GetEnv())
do
    local art = DFUI.LargeWindowArt
    local path = DFUI:GetInfoOrCons("tex").."large\\"
    local function bind(t,k)
        local a = art[k]
        if not DFUI.TrySetTexture(t,path..a[1]..(k=="rock" and ".blp" or ".tga")) then return end
        t:SetTexCoord(a[2],a[3],a[4],a[5])
        return true
    end
    local function source(t)
        local s = t and t:GetTexture()
        if type(s)~="string" then return "" end
        s = string.gsub(string.lower(s),"\\","/")
        s = string.gsub(s,"^interface/","")
        return (string.gsub(s,"%.blp$",""))
    end

    -- Only replace complete, known sets. A partial match can mean another skin.
    local four = {"topleft","topright","botleft","botright"}
    local six = {"topleft","top","topright","botleft","bot","botright"}
    local function match(f,prefix,tails,icon)
        local needed,old,portrait = {},{}
        for _,suffix in ipairs(tails) do needed[prefix..suffix]=true end
        for _,t in ipairs({f:GetRegions()}) do
            if t:GetObjectType()=="Texture" then
                local s=source(t)
                if needed[s] then
                    needed[s]=nil
                    table.insert(old,t)
                elseif s==icon then portrait=t end
            end
        end
        if not next(needed) then return old,portrait end
    end

    -- All new regions stay hidden until every texture for this window binds.
    local function piece(c,k,x,y,w,h,layer,parent,anchor)
        local tiles=DFUI.LargeWindowTiles[k]
        if tiles then
            -- Use common edge coordinates even at fractional frame scales.
            for _,tile in ipairs(tiles) do
                local l,r=x+w*tile[2],x+w*tile[3]
                local top,bottom=y+h*tile[4],y+h*tile[5]
                piece(c,tile[1],l,top,r-l,bottom-top,layer,parent,anchor)
            end
            return
        end
        if c.layers then layer=c.layers[k] or c.layers.default end
        local t=(parent or c.frame):CreateTexture(nil,layer or "BACKGROUND")
        t:Hide()
        if not bind(t,k) then error("texture "..k.." ("..path..art[k][1]..(k=="rock" and ".blp" or ".tga")..")") end
        t:SetWidth(w)
        t:SetHeight(h)
        t:SetPoint("TOPLEFT",anchor or parent or c.frame,"TOPLEFT",x,-y)
        table.insert(c.parts,t)
    end
    local function border(c,x,y,w,h,portrait)
        -- x/y include the atlas's transparent outer margin.
        piece(c,portrait and "mtlp" or "mtl",x,y,75,75,portrait and "ARTWORK")
        piece(c,"mtr",x+w-75,y,75,75)
        piece(c,"mt",x+75,y,w-150,75)
        piece(c,"ml",x,y+75,75,h-107)
        piece(c,"mr",x+w-75,y+75,75,h-107)
        piece(c,"mbl",x,y+h-32,32,32)
        piece(c,"mbr",x+w-32,y+h-32,32,32)
        piece(c,"mb",x+32,y+h-32,w-64,32)
    end
    local function pane(c,k,x,y,w,h,parent)
        piece(c,k,x,y,w,h,nil,parent)
        piece(c,"itl",x,y,6,6,nil,parent)
        piece(c,"itr",x+w-6,y,6,6,nil,parent)
        piece(c,"ibl",x,y+h-6,6,6,nil,parent)
        piece(c,"ibr",x+w-6,y+h-6,6,6,nil,parent)
        piece(c,"it",x+6,y,w-12,3,nil,parent)
        piece(c,"ib",x+6,y+h-3,w-12,3,nil,parent)
        piece(c,"il",x,y+6,3,h-12,nil,parent)
        piece(c,"ir",x+w-3,y+6,3,h-12,nil,parent)
    end
    local function fit(c,k,parent,anchor,pad)
        local t=parent:CreateTexture(nil,"BACKGROUND")
        t:Hide()
        assert(bind(t,k),k)
        t:SetPoint("TOPLEFT",anchor,"TOPLEFT",-pad,pad)
        t:SetPoint("BOTTOMRIGHT",anchor,"BOTTOMRIGHT",pad,-pad)
        table.insert(c.parts,t)
    end
    local function stable(c)
        pane(c,"fStable",22,74,315,226)
        piece(c,"fFooter",17,300,327,132)
        piece(c,"fLine",18,302,325,7)
        fit(c,"fCurrent",c.frame,assert(_G.PetStableCurrentPet),5)
        for i=1,4 do fit(c,"fSlot",c.frame,assert(_G["PetStableStabledPet"..i]),5) end
    end
    local function bank(c)
        pane(c,"fBank",20,62,733,320)
        -- Keep slot backgrounds on the slots page, away from both log pages.
        local slots=_G.GuildBankFrameSlots
        if not slots then return end
        for i=1,7 do
            local col=_G["GuildBankFrameSlotsBagCol"..i]
            if source(col)~="guildbankframe/ui-guildbankframe-slots" then return end
        end
        for i=1,98 do if not _G["GuildBankFrameItem"..i] then return end end
        if not c.frame.dfLargeHook then
            for i=1,7 do table.insert(c.old,_G["GuildBankFrameSlotsBagCol"..i]) end
            for i=1,98 do fit(c,"fBag",slots,_G["GuildBankFrameItem"..i],2) end
            return
        end
        -- The seven native columns stay usable while the 98 backgrounds bind.
        -- Hiding cancels the job. Reopening resumes the same hidden regions.
        local f,work=c.frame,{parts={}}
        local function step()
            if _G.GuildBankFrame~=f or _G.GuildBankFrameSlots~=slots
                or not DFUI:GetTempDB("Ui","enabled") then return true end
            local i=table.getn(work.parts)+1
            local anchor=_G["GuildBankFrameItem"..i]
            if not anchor or not pcall(fit,work,"fBag",slots,anchor,2) then
                f.dfLargeSlots=nil
                return true
            end
            if i<98 then return end
            f.dfLargeSlots=nil
            for j=1,7 do
                if source(_G["GuildBankFrameSlotsBagCol"..j])~="guildbankframe/ui-guildbankframe-slots" then return true end
            end
            for j=1,7 do _G["GuildBankFrameSlotsBagCol"..j]:Hide() end
            for _,t in ipairs(work.parts) do t:Show() end
            return true
        end
        c.slots=step
    end
    local function looking(c)
        -- Static fallback for older LFT templates without Octo's controls.
        piece(c,"dungeon",18,42,328,106)
        pane(c,"lfg",18,151,328,266)
    end
    local function transmog(c)
        -- Leave a hole for the live race background, including race changes.
        piece(c,"rock",13,16,728,54)
        piece(c,"rock",13,70,5,432)
        piece(c,"rock",18,440,723,62)
        piece(c,"rock",245,70,496,370)
        pane(c,"auction",246,80,488,393)
    end
    local function shop(c)
        if source(_G.ShopFramePortrait)=="" then piece(c,"fShop",9,8,56,56) end
        pane(c,"category",17,71,207,356)
        pane(c,"auction",228,71,457,336)
        for i=1,8 do
            local entry=_G["ShopFrameEntryFrame"..i]
            if entry then fit(c,"store",entry,entry,-2) end
        end
    end
    local function merchant(c)
        pane(c,"auction",18,70,327,276)
        for i=1,10 do
            local item=_G["CustomMerchantItem"..i]
            if item then piece(c,"merchant",32,-9,128,63,nil,c.frame,item) end
        end
    end
    local function queue(c)
        pane(c,"queue",18,49,325,225)
        piece(c,"arena",18,48,325,96)
        for _,id in ipairs({"Button1","Button2","Button3","SkirmishButton"}) do
            local row=_G["ArenaQueueFrame"..id]
            if row then fit(c,"fList",c.frame,row,0) end
        end
        piece(c,"stone",17,276,327,139)
    end
    local function registrar(c)
        piece(c,"stone",17,67,327,342)
    end
    local function options(c)
        pane(c,"category",17,37,199,437)
        pane(c,"auction",218,37,415,437)
        piece(c,"fRule",226,68,399,1)
    end
    local function auction(c)
        pane(c,"auction",14,72,810,340)
        if _G.AuctionFrameBrowse then pane(c,"category",14,100,170,312,_G.AuctionFrameBrowse) end
        if _G.AuctionFrameAuctions then pane(c,"sell",14,72,199,340,_G.AuctionFrameAuctions) end
    end
    local function wardrobe(c)
        pane(c,"mirror",10,31,263,328)
    end
    local function barber(c)
        piece(c,"barber",0,0,265,319)
        for i=1,3 do
            local row=_G["BarbershopFrameSelector"..i]
            if row then fit(c,"fList",c.frame,row,-1) end
        end
        piece(c,"dark",82,188,105,22)
    end

    -- Native width, height, path, suffixes, decorator, outer rectangle and portrait.
    local panels = {
        PetStableFrame={384,512,"petstableframe/ui-petstable-",{"topleft","topright","bottomleft","bottomright"},
            stable,{-1,-2,359,449},"PetStableFramePortrait",buttons={"PetStablePurchaseButton"}},
        GuildBankFrame={770,450,"guildbankframe/ui-guildbankframe-",{"left","right"},
            bank,{-5,-2,776,440},buttons={"GuildBankFrameDepositButton","GuildBankFrameFrameWithdrawButton"}},
        LFTFrame={384,512,"framexml/lft/images/ui-lfg-",{"background-dungeonwall","frame"},
            looking,{1,0,357,451},icon="framexml/lft/images/ui-lfg-portrait",
            buttons={"LFTFrameMainButton","LFTFrameNewGroupButton","LFTFrameSendMessageButton"}},
        TransmogFrame={750,506,"transmogframe/ui",{"1","2"},transmog,{-1,-2,753,516},"TransmogFramePortrait",
            buttons={"TransmogFrameSaveOutfit","TransmogFrameApplyButton"}},
        BarbershopFrame={265,319,"barbershop/ui-barbershop",{""},barber,
            buttons={"BarbershopFrameOkayButton","BarbershopFrameCancelButton","BarbershopFrameResetButton"}},
        ShopFrame={700,460,"shopframe/bg",{"1","2"},shop,{-1,-2,705,466},"ShopFramePortrait",
            buttons={"ShopFrameClaimButton"}},
        ShopDressUpFrame={287,400,"shopframe/shop",{"frame-itemlarge","dressupframeborder"},
            wardrobe,{-10,-13,302,416},buttons={"ShopDressUpFrameResetButton","ShopDressUpFrameUndressButton"}},
        CustomMerchantFrame={384,470,"merchantframe/ui-merchant-",four,merchant,{-1,-2,359,423},"CustomMerchantFramePortrait"},
        ArenaQueueFrame={384,512,"battlefieldframe/ui-battlefield-",four,queue,{-1,-2,359,449},
            icon="battlefieldframe/ui-battlefield-icon",
            buttons={"ArenaQueueFrameJoinButton","ArenaQueueFrameGroupJoinButton","ArenaQueueFrameCancelButton"}},
        ArenaRegistrarFrame={384,512,"questframe/ui-questgreeting-",four,registrar,{-1,-2,359,451},
            "ArenaRegistrarFramePortrait",buttons={"ArenaRegistrarFrameConfirmButton","ArenaRegistrarFrameGoodbyeButton"}},
        OptionsFrame={648,520,"optionsframe/ui-optionsframe-",six,options,{-7,-12,661,534},
            buttons={"OptionsFrameCancel","OptionsFrameOkay"}},
        AuctionFrame={832,447,"auctionframe/ui-auctionframe-",six,auction,{3,-1,834,452},"AuctionPortraitTexture",
            buttons={"BrowseSearchButton","BrowseBidButton","BrowseBuyoutButton","BrowseCloseButton",
                "BidBidButton","BidBuyoutButton","BidCloseButton","AuctionsCreateAuctionButton",
                "AuctionsCancelAuctionButton","AuctionsCloseButton"}},
        AuctionDressUpFrame={187,389,"auctionframe/auctionhousedressupframe-",{"top","bottom"},
            nil,{-10,-11,201,403},buttons={"AuctionDressUpFrameResetButton"}},
    }

    -- Keep native texture objects so LockHighlight, desaturation, resizing
    -- and page selection continue to act on the original regions.
    local function swap(t,expected,key)
        if source(t)~=expected then return end
        local original=t:GetTexture()
        if not bind(t,key) then t:SetTexture(original) end
    end
    local function details(name)
        if name=="AuctionFrame" or name=="GuildBankFrame" then
            for i=1,3 do
                local tab=name.."Tab"..i
                for j,side in ipairs({"Left","Middle","Right"}) do
                    local path="paperdollinfoframe/ui-character-"
                    swap(_G[tab..side.."Disabled"],path.."activetab","tab"..j)
                    swap(_G[tab..side],path.."inactivetab","tab"..(j+3))
                end
            end
        elseif name=="LFTFrame" then
            local keys={"fRoleT","fRoleH","fRoleD"}
            for i,role in ipairs({"tank","healer","damage"}) do
                swap(_G["LFTFrameRole"..i.."Icon"],"framexml/lft/images/"..role.."2",keys[i])
            end
        elseif name=="ArenaQueueFrame" then
            for _,id in ipairs({"Button1","Button2","Button3","SkirmishButton"}) do
                swap(_G[name..id.."Highlight"],"buttons/ui-listbox-highlight2","pvpsel")
            end
        end
    end
    local function button(name)
        local b=_G[name]
        if not b then return end
        local function replace(t,suffix,key)
            local s=source(t)
            if s=="buttons/ui-panel-button-"..suffix or s=="buttons/ui-dialogbox-button-"..suffix then swap(t,s,key) end
        end
        if b.GetNormalTexture then replace(b:GetNormalTexture(),"up","btn") end
        if b.GetPushedTexture then replace(b:GetPushedTexture(),"down","pushed") end
        if b.GetHighlightTexture then replace(b:GetHighlightTexture(),"highlight","over") end
    end
    local function stage(c,spec,portrait)
        local rect=spec[6]
        if rect and spec[5]~=transmog then
            piece(c,"rock",rect[1]+14,rect[2]+18,rect[3]-21,rect[4]-24)
        end
        if spec[5] then spec[5](c) end
        if rect then border(c,rect[1],rect[2],rect[3],rect[4],portrait) end
    end
    local function apply(name,spec)
        local f=_G[name]
        if not f or f.dfLargeArt or not f.GetRegions then return end
        if math.abs(f:GetWidth()-spec[1])>.1 or math.abs(f:GetHeight()-spec[2])>.1 then return end
        local old,portrait
        if name=="AuctionFrame" then
            for _,tab in ipairs({"browse-","bid-","auction-"}) do
                old=match(f,spec[3]..tab,spec[4])
                if old then break end
            end
        else
            old,portrait=match(f,spec[3],spec[4],spec.icon)
        end
        if not old then return end
        if spec[7] then portrait=_G[spec[7]] end
        if (spec.icon or spec[7]) and (not portrait or not portrait.SetDrawLayer) then return end
        local c={frame=f,parts={},old=old}
        if not pcall(stage,c,spec,portrait) then return end
        if portrait then portrait:SetDrawLayer("BORDER") end
        for _,t in ipairs(old) do t:Hide() end
        for _,t in ipairs(c.parts) do t:Show() end
        f.dfLargeArt=true
        f.dfLargeSlots=c.slots
        details(name)
        if spec.buttons then for _,id in ipairs(spec.buttons) do button(id) end end
    end

    local function watch(name,spec)
        local f=_G[name]
        if not f or f.dfLargeArt or f.dfLargeHook then return end
        if f:IsShown() then apply(name,spec) return end
        local attempted
        local function onShow()
            if f~=_G[name] or not f:IsShown() or not DFUI:GetTempDB("Ui","enabled") then return end
            if not attempted then
                -- Native OnShow runs first. Never stack partial skins after a failed bind.
                attempted=true
                if name=="LFTFrame" and f.dfFinderHook then return end
                apply(name,spec)
            end
            if f.dfLargeSlots and not DFUI:StagePanel(f,f.dfLargeSlots) then
                -- Before entering the world the shared worker is unavailable.
                for i=1,98 do if f.dfLargeSlots() then break end end
            end
        end
        f.dfLargeHook=true
        HookScript(f,"OnShow",onShow)
    end

    -- FrameXML can finish building the Octo rows after the addon's login pass.
    -- Install independently of the other panels and skin only on actual display.
    local function watchFinder()
        local f=_G.LFTFrame
        if not f or not (_G.LFTFrameSearch or _G.LFTNewGroupFrame or _G.LFT_Tab_OnClick) then return end
        if f.dfFinderHook then
            if f:IsShown() then f.dfFinderHook() end
            return true
        end
        local function firstShow()
            if f.dfLargeArt or f.dfFinderFailed or not DFUI:GetTempDB("Ui","enabled") then return end
            local ok,reason=pcall(DFUI.ApplyGroupFinder,f,piece,pane,border,bind)
            if ok and not reason then
                f.dfFinderError=nil
                f.dfLargeArt=true
                return
            end
            -- Missing controls can recover on a later show. Never stack partial skins.
            if not ok then f.dfFinderFailed=true end
            if f.dfFinderError~=reason then
                f.dfFinderError=reason
                geterrorhandler()("Interface\\AddOns\\"..DFUI:GetInfoOrCons("name").."\\modules\\panels\\groupfinder.lua: LFTFrame: "..tostring(reason))
            end
        end
        f.dfFinderHook=firstShow
        HookScript(f,"OnShow",firstShow)
        if f:IsShown() then firstShow() end
        return true
    end
    watchFinder()
    DFUI.Tweaks:Login(function()
        if not DFUI:GetTempDB("Ui","enabled") then return end
        local octo=watchFinder()
        for name,spec in pairs(panels) do
            if name~="LFTFrame" or not octo then watch(name,spec) end
        end
        if not _G.AuctionFrame or not _G.AuctionDressUpFrame then
            local loader=CreateFrame("Frame")
            loader:RegisterEvent("ADDON_LOADED")
            loader:SetScript("OnEvent",function()
                if arg1~="Blizzard_AuctionUI" then return end
                loader:UnregisterAllEvents()
                watch("AuctionFrame",panels.AuctionFrame)
                watch("AuctionDressUpFrame",panels.AuctionDressUpFrame)
            end)
        end
    end)
end
