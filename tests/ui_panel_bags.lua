-- Offline Lua 5.0.3. Reuse the TOC loader and the frame mock only.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
-- Split bags belong to the overlapping sources that opened them.
local I,mod=DFUI.Inventory,DFUI.Assist.modules.autoBag
local event=mod.events
local external,merged=false,false
function I:Combined() return merged end
function I:External() return external end
local open={[2]=true}
function IsBagOpen(i) return open[i] end
function ToggleBag(i) open[i]=not open[i] end
for _,first in ipairs({"MERCHANT","MAIL","TRADE"}) do
    for _,second in ipairs({"MERCHANT","MAIL","TRADE"}) do
        if first~=second then
            event[first.."_SHOW"]()
            event[second.."_SHOW"]()
            event[first.."_CLOSED"]()
            event[first.."_CLOSED"]()
            for i=0,4 do assert(open[i]) end
            event[second.."_CLOSED"]()
            for i=0,4 do assert((not not open[i])==(i==2)) end
        end
    end
end
external=true
event.MERCHANT_SHOW()
assert(not open[0])
event.MERCHANT_CLOSED()
external,merged=false,true
I.pack=CreateFrame()
I.pack:Hide()
I:Open("bank")
event.TRADE_SHOW()
event.MAIL_SHOW()
mod.cancel()
assert(I:Shown() and I.autoOpened.bank and not I.autoOpened.trade and not I.autoOpened.mail)
I:Close("bank")
assert(not I:Shown())
I:Open()
event.MAIL_SHOW()
event.MAIL_CLOSED()
assert(I:Shown() and not I.autoOpened)
log("PASS: automatic bag ownership, overlapping events, cancellation, manual and external windows")
