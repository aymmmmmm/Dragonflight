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
        CustomMerchantFrame={384,470,"merchantframe/ui-merchant-",four,merchant,{-1,-2,359,423},"CustomMerchantFramePortrait"},
        ArenaQueueFrame={384,512,"battlefieldframe/ui-battlefield-",four,queue,{-1,-2,359,449},
            icon="battlefieldframe/ui-battlefield-icon",
            buttons={"ArenaQueueFrameJoinButton","ArenaQueueFrameGroupJoinButton","ArenaQueueFrameCancelButton"}},
        ArenaRegistrarFrame={384,512,"questframe/ui-questgreeting-",four,registrar,{-1,-2,359,451},
            "ArenaRegistrarFramePortrait",buttons={"ArenaRegistrarFrameConfirmButton","ArenaRegistrarFrameGoodbyeButton"}},
    }

    -- Keep native texture objects so LockHighlight, desaturation, resizing
    -- and page selection continue to act on the original regions.
    local function swap(t,expected,key)
        if source(t)~=expected then return end
        local original=t:GetTexture()
        if not bind(t,key) then t:SetTexture(original) end
    end
    local function details(name)
        if name=="GuildBankFrame" then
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
        local old,portrait=match(f,spec[3],spec[4],spec.icon)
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

    -- The three 1.12 auction pages share an 832x447 shell but each page is
    -- only 758 wide. Anchor to their common left origin, not their centers.
    local function at(o,p,x,y,w,h)
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
        if w then o:SetWidth(w) end
        if h then o:SetHeight(h) end
    end
    local function auctionArt(c)
        local f=c.frame
        piece(c,"rock",15,11,813,428,"BACKGROUND")
        border(c,-2,-9,837,454,true)
        -- Keep fills below their four edges even if the client batches by
        -- atlas. Both halves of the index image belong to the same layer.
        c.layers={auction1="BORDER",auction2="BORDER",category="BORDER",sell="BACKGROUND",
            dark="BORDER",default="ARTWORK"}
        pane(c,"category",17,79,166,334,AuctionFrameBrowse)
        pane(c,"auction",186,102,639,311,AuctionFrameBrowse)
        pane(c,"auction",17,72,808,341,AuctionFrameBid)
        pane(c,"sell",17,72,192,341,AuctionFrameAuctions)
        pane(c,"auction",212,72,613,341,AuctionFrameAuctions)
        pane(c,"dark",27,97,43,43,AuctionFrameAuctions)
        piece(c,"fRule",26,146,174,1,nil,AuctionFrameAuctions)
        piece(c,"fRule",26,274,174,1,nil,AuctionFrameAuctions)
        pane(c,"dark",23,355,180,25,AuctionFrameAuctions)
        pane(c,"dark",18,416,163,21,f)
        -- One continuous rail per table. Native columns resize by up to
        -- 24 units as the last row and scrollbar appear and disappear.
        for _,v in ipairs({{AuctionFrameBrowse,186,80},{AuctionFrameBid,72,49},{AuctionFrameAuctions,212,49}}) do
            local page,x,y=v[1],v[2],v[3]
            piece(c,"dark",x,y,825-x,21,nil,page)
            piece(c,"fRule",x,y+20,825-x,1,nil,page)
        end
    end
    local function auctionTabs(f)
        local function refresh()
            for i=1,3 do
                local tab=_G["AuctionFrameTab"..i]
                at(tab,f,24+(i-1)*94,440,86,28)
                tab:SetSelected(i==f.selectedTab)
            end
        end
        for i=1,3 do
            local tab=_G["AuctionFrameTab"..i]
            for _,t in ipairs({tab:GetRegions()}) do
                if t:GetObjectType()=="Texture" then t:SetAlpha(0) end
            end
            tab:SetWidth(86)
            DFUI.ApplyPanelTabSkin(tab,tab:GetFontString(),"system")
        end
        -- Native TabResize and SetTab still own disabled states and clicks.
        for _,page in ipairs({AuctionFrameBrowse,AuctionFrameBid,AuctionFrameAuctions}) do
            HookScript(page,"OnShow",refresh)
        end
        for i=1,3 do HookScript(_G["AuctionFrameTab"..i],"OnShow",refresh) end
        refresh()
    end
    -- Retain each EditBox and its original three anchors. The silver and
    -- copper right caps end ten units before the coin, unlike gold.
    local function auctionField(name)
        for side,file in pairs({Left="left",Middle="center",Right="right"}) do
            local t=_G[name..side]
            if t and source(t)=="common/common-input-border" then
                local old=t:GetTexture()
                if DFUI.TrySetTexture(t,DFUI:GetInfoOrCons("tex").."bags\\search-"..file..".tga") then
                    t:SetTexCoord(0,1,0,1)
                else t:SetTexture(old) end
            end
        end
    end
    local function auctionSearch(browse)
        auctionField("BrowseMinLevel")
        auctionField("BrowseMaxLevel")
        for _,side in ipairs({"Left","Middle","Right"}) do
            local t=_G["BrowseName"..side]
            if t then t:Hide() end
        end
        local _,clear=DFUI.StylePanelSearch(BrowseName,13)
        local function sync()
            if BrowseName:GetText()~="" then clear:Show() else clear:Hide() end
        end
        clear:SetScript("OnClick",function() BrowseName:SetText("") BrowseName:SetFocus() end)
        HookScript(BrowseName,"OnTextChanged",sync)
        sync()
        local d,b=BrowseDropDown,BrowseDropDownButton
        if not (b and BrowseDropDownText) then return end
        at(d,browse,325,51,130,20)
        for _,side in ipairs({"Left","Middle","Right"}) do
            local t=_G["BrowseDropDown"..side]
            if t then t:Hide() end
        end
        local root=DFUI:GetInfoOrCons("tex")
        for i,file in ipairs({"left","center","right"}) do
            local t=d:CreateTexture(nil,"BACKGROUND")
            t:SetTexture(root.."bags\\search-"..file..".tga")
            at(t,d,i==1 and 0 or i==2 and 8 or 122,0,i==2 and 114 or 8,20)
        end
        at(BrowseDropDownText,d,7,0,100,20)
        BrowseDropDownText:SetJustifyH("LEFT")
        if not BrowseDropDownText:GetText() or BrowseDropDownText:GetText()=="" then
            BrowseDropDownText:SetText(ALL)
        end
        -- Keep the menu's native OnClick, selected value and popup owner.
        at(b,d,0,0,130,20)
        for _,state in ipairs({"Normal","Pushed","Highlight","Disabled"}) do
            local tex=_G["BrowseDropDownButton"..state.."Texture"]
            if tex then tex:SetAlpha(0) end
        end
        local arrow=b:CreateTexture(nil,"ARTWORK")
        arrow:SetTexture(root.."interface\\buttons\\minimal-sb-arrow-down.tga")
        arrow:SetTexCoord(0,29/32,0,1)
        at(arrow,b,113,7,10,6)
        local over=b:CreateTexture(nil,"HIGHLIGHT")
        over:SetTexture(1,.8,.35,.08)
        over:SetAllPoints(b)
    end

    -- The wheel receiver and its slider retain ownership of the offset.
    -- Only the visual bar changes. FauxScrollFrame hides without resetting
    -- its range, so a nonzero maximum alone cannot determine visibility.
    local function auctionScroll(page,scroll,step,count,x)
        local name=scroll:GetName().."ScrollBar"
        local slider,up,down=_G[name],_G[name.."ScrollUpButton"],_G[name.."ScrollDownButton"]
        if not (slider and up and down) then return function() end end
        local function move(delta,ratio)
            local _,high=slider:GetMinMaxValues()
            local n=ratio and math.floor(high*ratio/step+.5)*step or slider:GetValue()+delta*step
            slider:SetValue(math.min(high,math.max(0,n)))
        end
        local bar=DFUI.CreateMinimalScrollbar(page,scroll,{slim=true,width=15,xOffset=x,
            topInset=5,botInset=5,arrowTopPad=0,arrowBotPad=0,arrowH=9,
            onScrollDelta=function(d) move(d) end,onScrollAbs=function(r) move(nil,r) end})
        for _,t in ipairs({scroll:GetRegions()}) do
            if t:GetObjectType()=="Texture" and source(t)=="paperdollinfoframe/ui-character-scrollbar" then t:Hide() end
        end
        slider:SetAlpha(0)
        slider:EnableMouse(false)
        up:EnableMouse(false)
        down:EnableMouse(false)
        local function sync()
            local _,high=slider:GetMinMaxValues()
            if not scroll:IsShown() or high<=0 then bar:Hide() return end
            bar:Show()
            bar.UpdateThumb(slider:GetValue(),high,count,count+high/step)
        end
        HookScript(scroll,"OnHide",function() bar:Hide() end)
        return sync
    end

    local function auctionRows(page,prefix,kind,count)
        local scroll=_G[prefix.."ScrollFrame"]
        local sync=auctionScroll(page,scroll,37,count,21)
        local rims={}
        for i=1,count do
            local id=prefix.."Button"..i
            local row,item=_G[id],_G[id.."Item"]
            -- Each original name plate includes an unnamed middle slice.
            for _,t in ipairs({row:GetRegions()}) do
                if t:GetObjectType()=="Texture" and source(t)=="auctionframe/ui-auctionitemnameframe" then t:Hide() end
            end
            -- FrameXML still locks the highlight on the selected row.
            local glow=_G[id.."Highlight"]
            if glow then
                glow:SetTexture(1,.74,.16,.17)
                glow:SetHeight(35)
            end
            local stripe=row:CreateTexture(nil,"BACKGROUND")
            stripe:SetTexture(.65,.72,.83,math.mod(i,2)==0 and .065 or .012)
            stripe:SetPoint("TOPLEFT",row,"TOPLEFT",-3,2)
            stripe:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,2)
            if item and _G[id.."ItemIconTexture"] then
                local rim=item:CreateTexture(nil,"OVERLAY")
                DFUI.ItemArt.FitBorder(rim,item,32)
                DFUI.ItemArt.Icon(_G[id.."ItemIconTexture"])
                DFUI.ItemArt.Border(rim,1)
                DFUI.ItemArt.SlotRim(item,rim,true)
                rims[i]=rim
            end
        end
        local empty
        if kind~="list" then
            empty=DFUI.Typography.New(page,nil,"OVERLAY","GameFontNormal")
            empty:SetPoint("CENTER",page,"TOPLEFT",kind=="owner" and 518 or 421,-242)
            empty:SetTextColor(unpack(DFUI.Typography.warm))
            local messages={
                zhCN={"暂无参与竞标的物品","暂无正在出售的物品"},
                zhTW={"目前沒有競標中的物品","目前沒有拍賣中的物品"},
                deDE={"Keine aktiven Gebote","Keine laufenden Auktionen"},
                frFR={"Aucune enchère en cours","Aucune vente en cours"},
                esES={"No tienes pujas activas","No tienes subastas activas"},
                ruRU={"У вас нет активных ставок","У вас нет активных лотов"},
                koKR={"입찰 중인 물품이 없습니다","경매 중인 물품이 없습니다"},
                enUS={"No active bids","No active auctions"},
            }
            empty:SetText((messages[GetLocale()] or messages.enUS)[kind=="owner" and 2 or 1])
            empty:Hide()
        end
        local function update()
            if not page:IsShown() then return end
            sync()
            local n=GetNumAuctionItems(kind)
            if empty then
                if n==0 then empty:Show() else empty:Hide() end
            end
            local offset=FauxScrollFrame_GetOffset(scroll)
            for i=1,math.min(count,n-offset) do
                local rim=rims[i]
                if rim then
                    local _,_,_,quality=GetAuctionItemInfo(kind,offset+i)
                    if rim.quality~=quality then
                        DFUI.ItemArt.Border(rim,quality)
                        rim.quality=quality
                    end
                end
            end
        end
        hooksecurefunc("AuctionFrame"..prefix.."_Update",update,true)
        update()
    end

    local function auctionSell(sell)
        local slot=AuctionsItemButton
        at(slot,sell,30,100,37,37)
        local rim=slot:CreateTexture(nil,"OVERLAY")
        DFUI.ItemArt.FitBorder(rim,slot,37)
        local hint=DFUI.Typography.New(slot,nil,"OVERLAY","GameFontHighlightSmall")
        at(hint,sell,75,98,124,41)
        hint:SetJustifyH("LEFT")
        hint:SetTextColor(unpack(DFUI.Typography.warm))
        hint:SetText(AUCTION_ITEM_TEXT)
        at(AuctionsItemButtonName,sell,75,98,124,41)
        AuctionsItemButtonName:SetJustifyH("LEFT")
        local function paint()
            local name,_,_,q=GetAuctionSellItemInfo()
            DFUI.ItemArt.Border(rim,q)
            if name then
                hint:Hide()
                local c=ITEM_QUALITY_COLORS[q]
                if c then AuctionsItemButtonName:SetTextColor(c.r,c.g,c.b) end
            else
                hint:Show()
            end
        end
        HookScript(slot,"OnEvent",paint)
        HookScript(sell,"OnShow",paint)
        paint()
        at(AuctionsItemText,sell,28,80)
        at(AuctionsPriceText,sell,28,153)
        at(StartPrice,sell,33,171)
        at(AuctionsDurationText,sell,28,200)
        for i,b in ipairs({AuctionsShortAuctionButton,AuctionsMediumAuctionButton,AuctionsLongAuctionButton}) do
            at(b,sell,29,217+18*(i-1),16,16)
            DFUI.tools.CheckboxArea(b,0,150,0)
        end
        at(AuctionsBuyoutText,sell,28,282)
        at(BuyoutPrice,sell,33,300)
        at(AuctionsBuyoutErrorText,sell,27,321,172,32)
        AuctionsBuyoutErrorText:SetJustifyH("LEFT")
        AuctionsDepositText:SetDrawLayer("OVERLAY")
        at(AuctionsDepositText,sell,29,355,nil,25)
        AuctionsDepositText:SetJustifyV("MIDDLE")
        AuctionsDepositMoneyFrame:ClearAllPoints()
        AuctionsDepositMoneyFrame:SetPoint("RIGHT",sell,"TOPLEFT",198,-367.5)
        at(AuctionsCreateAuctionButton,sell,21,382,184,23)
    end

    local function auctionLayout(f)
        local browse,bid,sell=AuctionFrameBrowse,AuctionFrameBid,AuctionFrameAuctions
        local T=DFUI.Typography
        for _,title in ipairs({BrowseTitle,BidTitle,AuctionsTitle}) do
            DFUI.StylePanelTitle(f,title,nil,{centerY=19})
        end
        at(AuctionPortraitTexture,f,10,3,52,52)
        AuctionPortraitTexture:SetDrawLayer("BORDER")
        local close=DFUI.CreateRedButton(f,"close",function() HideUIPanel(f) end)
        at(close,f,810,10,18,18)
        AuctionFrameCloseButton:Hide()
        -- Label baselines and input boxes are separate in the native XML.
        at(BrowseNameText,browse,81,34)
        at(BrowseLevelText,browse,243,34)
        at(BrowseName,browse,84,53,140,16)
        at(BrowseMinLevel,browse,246,53,25,16)
        at(BrowseDropDown,browse,306,48)
        at(BrowseDropDownName,browse,326,34)
        auctionSearch(browse)
        for _,name in ipairs({"BrowseBidPrice","BidBidPrice","StartPrice","BuyoutPrice"}) do
            for _,coin in ipairs({"Gold","Silver","Copper"}) do auctionField(name..coin) end
        end
        for _,t in ipairs({BrowseNameText,BrowseLevelText,BrowseDropDownName,AuctionsItemText,
            AuctionsPriceText,AuctionsDurationText,AuctionsBuyoutText}) do
            t:SetTextColor(unpack(T.warm))
        end
        -- Keep both native checkboxes and their search parameters; reserve
        -- a fixed right column so localized labels never move the search key.
        at(BrowseIsUsableText,browse,462,45.5,94,31)
        at(BrowseShowOnCharacterText,browse,584,45.5,110,31)
        for _,label in ipairs({BrowseIsUsableText,BrowseShowOnCharacterText}) do
            label:SetJustifyH("RIGHT")
            label:SetJustifyV("MIDDLE")
        end
        DFUI.tools.CheckboxArea(IsUsableCheckButton,96,0,0)
        DFUI.tools.CheckboxArea(ShowOnPlayerCheckButton,112,0,0)
        at(BrowseSearchButton,browse,733,49.5,90,23)
        at(BrowseTabText,browse,23,82,154,19)
        at(AuctionsTabText,sell,64,50,120,19)
        for _,t in ipairs({BrowseTabText,AuctionsTabText}) do
            t:SetJustifyH("CENTER")
            t:SetTextColor(unpack(T.gold))
        end
        BrowseNoResultsText:SetDrawLayer("OVERLAY")
        BrowseSearchDotsText:SetDrawLayer("OVERLAY")
        BrowseNoResultsText:SetJustifyH("CENTER")
        BrowseNoResultsText:SetTextColor(unpack(T.warm))
        -- Search dots follow the text's right edge, not the list's right edge.
        BrowseNoResultsText:ClearAllPoints()
        BrowseNoResultsText:SetPoint("CENTER",browse,"TOPLEFT",505,-240)
        at(BrowseQualitySort,browse,186,81)
        at(BidQualitySort,bid,72,50)
        at(AuctionsQualitySort,sell,214,50)
        if LEVEL and (GetLocale()=="zhCN" or GetLocale()=="zhTW") then
            BrowseLevelSort:SetText(LEVEL)
            BidLevelSort:SetText(LEVEL)
        end
        for _,prefix in ipairs({"Browse","Bid","Auctions"}) do
            for _,column in ipairs({"Quality","Level","Duration","HighBidder","Buyout","Status","Bid","CurrentBid"}) do
                local name=prefix..column.."Sort"
                local sort=_G[name]
                if sort then
                    for _,side in ipairs({"Left","Middle","Right"}) do
                        local t=_G[name..side]
                        if t then t:SetAlpha(0) end
                    end
                    local arrow=_G[name.."Arrow"]
                    if arrow then
                        arrow:SetWidth(8)
                        arrow:SetHeight(7)
                        arrow:SetAlpha(.78)
                    end
                    sort:SetTextColor(unpack(T.gold))
                end
            end
        end
        -- FilterButton_SetType reuses the native texture and changes its
        -- opacity and hierarchy lines for class, subclass and inventory type.
        for i=1,15 do
            local id="AuctionFilterButton"..i
            local t=_G[id.."NormalTexture"]
            if t then bind(t,"fList") end
            local caption=_G[id.."NormalText"]
            if caption then caption:SetHeight(18) end
        end
        -- Align all actions with the money frame, below the list's bottom lip.
        for _,prefix in ipairs({"Browse","Bid"}) do
            local page=_G["AuctionFrame"..prefix]
            at(_G[prefix.."BidPrice"],page,324,416)
            local caption=_G[prefix.."BidText"]
            caption:ClearAllPoints()
            caption:SetPoint("RIGHT",page,"TOPLEFT",311,-426)
            at(_G[prefix.."BidButton"],page,573,415,80,22)
            at(_G[prefix.."BuyoutButton"],page,658,415,80,22)
        end
        for _,prefix in ipairs({"Browse","Bid","Auctions"}) do
            at(_G[prefix.."CloseButton"],_G["AuctionFrame"..prefix],743,415,80,22)
        end
        at(AuctionsCancelAuctionButton,sell,611,415,127,22)
        auctionSell(sell)
        -- The money frame grows leftwards as gold/silver become visible.
        AuctionFrameMoneyFrame:ClearAllPoints()
        AuctionFrameMoneyFrame:SetPoint("RIGHT",f,"TOPLEFT",173,-426)
        DFUI.SkinActionButtons(BrowseSearchButton,BrowseCloseButton,BrowseBidButton,BrowseBuyoutButton,
            BidCloseButton,BidBidButton,BidBuyoutButton,AuctionsCreateAuctionButton,
            AuctionsCancelAuctionButton,AuctionsCloseButton)
        auctionTabs(f)
        local filters=auctionScroll(browse,BrowseFilterScrollFrame,20,15,21)
        hooksecurefunc("AuctionFrameFilters_Update",filters,true)
        filters()
        auctionRows(browse,"Browse","list",8)
        auctionRows(bid,"Bid","bidder",9)
        auctionRows(sell,"Auctions","owner",9)
    end
    local function skinAuction(f)
        if f.dfAuctionArt or f.dfAuctionFailed or not DFUI:GetTempDB("Ui","enabled") then return end
        if math.abs(f:GetWidth()-832)>.1 or math.abs(f:GetHeight()-447)>.1 then return end
        if not (AuctionFrameBrowse and AuctionFrameBid and AuctionFrameAuctions and AuctionPortraitTexture
            and AuctionFrameCloseButton and AuctionFrameMoneyFrame and AuctionFrameTab1 and AuctionFrameTab2
            and AuctionFrameTab3 and BrowseTitle and BidTitle and AuctionsTitle and BrowseTabText and AuctionsTabText
            and BrowseName and BrowseMinLevel and BrowseNameText and BrowseLevelText and BrowseDropDown
            and BrowseDropDownName and BrowseNoResultsText and BrowseSearchDotsText
            and BrowseIsUsableText and BrowseShowOnCharacterText and IsUsableCheckButton and ShowOnPlayerCheckButton
            and BrowseSearchButton and BidQualitySort and AuctionsQualitySort and AuctionsCreateAuctionButton
            and AuctionsItemButton and AuctionsItemButtonName and AuctionsDepositMoneyFrame
            and AuctionsDepositText and AuctionsBuyoutErrorText and StartPrice and BuyoutPrice
            and BrowseFilterScrollFrame and BrowseScrollFrame and BidScrollFrame and AuctionsScrollFrame
            and BrowseButton8 and BidButton9 and AuctionsButton9) then return end
        local old
        for _,page in ipairs({"browse","bid","auction"}) do
            old=match(f,"auctionframe/ui-auctionframe-"..page.."-",
                {"topleft","top","topright","botleft","bot","botright"})
            if old then break end
        end
        if not old then return end
        local c={frame=f,parts={},layers={rock="BACKGROUND",default="ARTWORK"}}
        local ok,err=pcall(auctionArt,c)
        if ok then ok,err=pcall(auctionLayout,f) end
        if not ok then
            f.dfAuctionFailed=true
            geterrorhandler()("Dragonflight AuctionFrame: "..tostring(err))
            return
        end
        -- AuctionFrameTab_OnClick changes the six original paths on each
        -- switch. Keep those objects intact and let it run unmodified.
        for _,t in ipairs(old) do t:Hide() end
        for _,t in ipairs(c.parts) do t:Show() end
        f.dfAuctionArt=true
    end
    local auctionLoader
    local function watchAuction()
        local f=_G.AuctionFrame
        if not f then
            if auctionLoader then return end
            auctionLoader=CreateFrame("Frame")
            auctionLoader:RegisterEvent("ADDON_LOADED")
            auctionLoader:SetScript("OnEvent",function()
                if arg1=="Blizzard_AuctionUI" then
                    auctionLoader:UnregisterAllEvents()
                    watchAuction()
                end
            end)
        elseif not f.dfAuctionHook and _G.AuctionFrameTab_OnClick then
            f.dfAuctionHook=true
            HookScript(f,"OnShow",function() skinAuction(f) end)
            if f:IsShown() then skinAuction(f) end
        end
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
        watchAuction()
        local octo=watchFinder()
        for name,spec in pairs(panels) do
            if name~="LFTFrame" or not octo then watch(name,spec) end
        end
    end)
end
