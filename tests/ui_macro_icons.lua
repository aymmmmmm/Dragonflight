-- Load the addon's macro update hook without opening the live macro UI.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local src=f:read("*a") f:close()
local start=assert(string.find(src,"local log=print",1,true))
local stop=assert(string.find(src,"local function click(label",1,true))
local run=assert(loadstring(string.sub(src,start,stop-1).." return run"))()
DFUI:InitTempDB()
local function texture()
    local t={path="stale"}
    function t:SetTexture(path)
        if self.fail and path and path~=self.placeholder then
            if self.fail=="zero" then return 0 end
            if self.fail=="false" then return false end
            return nil
        end
        self.path=path
    end
    function t:GetTexture() return self.path end
    function t:Show() self.shown=true end
    function t:Hide() self.shown=false end
    t.placeholder="Interface\\Icons\\INV_Misc_QuestionMark"
    return t
end
local index
function GetNumMacros() return 1,1 end
function GetNumMacroIcons() return 3 end
function GetMacroIconInfo(i) return "Icon"..i end
function GetMacroInfo(i) index=i return "test","2" end
function MacroFrame_Update() end
MacroFrame=nil
run("Macros")
MacroFrame={macroBase=0,selectedMacro=1}
MacroButton1Icon,MacroButton2Icon,MacroFrameSelectedMacroButtonIcon=texture(),texture(),texture()
local slot,selected=MacroButton1Icon,MacroFrameSelectedMacroButtonIcon
for _,failure in ipairs({"zero","nil","false"}) do
    slot.path,slot.fail="stale",failure
    MacroFrame_Update()
    assert(index==1 and slot.path==slot.placeholder and selected.path==slot.placeholder)
    slot.fail=nil
    MacroFrame_Update()
    assert(slot.path=="Interface\\Icons\\Icon2" and selected.path==slot.path)
    assert(slot.shown and not MacroButton2Icon.shown)
end
MacroFrame.macroBase,MacroFrame.selectedMacro=18,19
MacroFrame_Update()
assert(index==19)
log("PASS macro icon failure, retry, selection, hidden slots and character tab")
