-- Offline UI units and font settings. No claim about the client's glyphs or rendering.
return function(log,name,check)
    local parent=UIParent
    local width,height=rawget(parent,"GetWidth"),rawget(parent,"GetHeight")
    local scale,effective=rawget(parent,"GetScale"),rawget(parent,"GetEffectiveScale")
    if not DFUI.tempDB or not DFUI.tempDB["GUI-Dragonflight"] then DFUI:InitTempDB() end
    local cfg=DFUI.tempDB["GUI-Dragonflight"]
    local original=cfg.guiFontScale
    local cases=0
    for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,zoom in ipairs({.8,1}) do
            local pixels=res[2]/768*zoom
            local w,h=res[1]/pixels,res[2]/pixels
            for step=7,15 do
                function parent:GetWidth() return w end
                function parent:GetHeight() return h end
                function parent:GetScale() return zoom end
                function parent:GetEffectiveScale() return pixels end
                cfg.guiFontScale=step/10
                assert(DFUI.tools.ScaledSize(20)==step*2)
                check(w,h,pixels)
                cases=cases+1
            end
        end
    end
    parent.GetWidth,parent.GetHeight=width,height
    parent.GetScale,parent.GetEffectiveScale=scale,effective
    cfg.guiFontScale=original
    assert(cases==72)
    log("PASS: panel matrix "..name.." "..cases)
end
