-- Real minimal scrollbar, simulated 1.12 cursor and effective scale.
return function(f,fire,trace,created)
    local st=f.st
    local left,right=f.rail,f.right.rail
    assert(left:IsVisible() and right:IsVisible() and st.left==5 and st.right==0)
    local old=GetCursorPosition
    local y=0
    GetCursorPosition=function() return 50,y end
    local function check(bar,offset)
        local track,t=bar.track,bar.thumb
        assert(bar.lastOffset==offset and bar.lastMaxOffset>0)
        assert(bar.upButton.mouse==(offset>0) and bar.downButton.mouse==(offset<bar.lastMaxOffset))
        assert(bar.upButton.opacity==(offset==0 and .35 or 1))
        assert(bar.downButton.opacity==(offset==bar.lastMaxOffset and .35 or 1))
        assert(t.w==8 and track.w==8 and track:GetHeight()==bar.span-34)
        assert(t.hit[1]==-4 and t.hit[2]==-4 and t.h>=34)
        local travel=track:GetHeight()-t.h
        assert(math.abs(-t.point[5]-travel*offset/bar.lastMaxOffset)<.001)
    end
    check(left,5)
    check(right,0)
    local t=left.thumb
    local cap
    for _,o in ipairs(created) do
        if o:GetParent()==t and o.h==8 and o.point[1]=="TOPLEFT" then cap=o end
    end
    assert(cap and cap.uv[1]==20/64)
    fire(left.track,"OnEnter")
    assert(cap.uv[1]==20/64)
    fire(t,"OnEnter")
    assert(cap.uv[1]==30/64 and cap.uv[3]==54/64)
    trace("scroll-over",t)
    fire(t,"OnLeave")
    assert(cap.uv[1]==20/64)
    fire(t,"OnMouseWheel",1)
    check(left,4)
    fire(left.upButton,"OnClick","LeftButton")
    check(left,3)
    fire(left.downButton,"OnClick","LeftButton")
    check(left,4)
    fire(left.track,"OnMouseWheel",-1)
    check(left,5)
    local previousScale=left.track.GetEffectiveScale
    for _,scale in ipairs({.8,1,1.5,1.875}) do
        function left.track:GetEffectiveScale() return scale end
        y=400*scale
        fire(t,"OnMouseDown","LeftButton")
        assert(t.dragging and cap.uv[1]==30/64 and cap.uv[3]==44/64)
        local travel=left.track:GetHeight()-t.h
        y=y-.2*travel*scale
        fire(t,"OnUpdate",.01)
        assert(st.left==5)
        y=(400+.57*travel)*scale
        fire(t,"OnUpdate",.01)
        assert(st.left==2 and math.abs(-t.point[5]-travel*.43)<.001)
        if scale==1 then trace("scroll-drag",t) end
        fire(t,"OnMouseUp","LeftButton")
        assert(not t.dragging and not t:GetScript("OnUpdate") and cap.uv[1]==20/64)
        check(left,2)
        y=(t:GetBottom()-1)*scale
        fire(left.track,"OnMouseDown","LeftButton")
        check(left,5)
    end
    left.track.GetEffectiveScale=previousScale
    y=(t:GetTop()+10)*left.track:GetEffectiveScale()
    fire(left.track,"OnMouseDown","LeftButton")
    check(left,0)
    fire(left,"OnMouseWheel",1)
    check(left,0)
    local first=right.lastOffset
    fire(right.downButton,"OnMouseWheel",-1)
    check(right,first+1)
    fire(right.thumb,"OnMouseWheel",1)
    check(right,first)
    assert(st.b==10 and st.left==0 and st.right==0 and st.view=="loot")
    GetCursorPosition=old
end
