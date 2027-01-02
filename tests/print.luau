-- Data-only geometry test for the production card. No screenshot or Roblox session.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local C=require("../src/Catalog")
local T=require("../src/CaptureTiming")
local U,V=require("./support/offsets"),rb.Vector3
local modules={CaptureTiming=T}
local counter,badge,info,caption,stats
local solid={}
local cam={CFrame=rb.CFrame.new(0,0,7),FieldOfView=40}
local function node(kind,parent)
    local n={Name=kind,ClassName=kind,Parent=parent,Visible=true,Rotation=0,
        Size=U.fromOffset(0,0),Position=U.fromOffset(0,0),AbsoluteSize=cam.ViewportSize}
    if kind=="Part" then table.insert(solid,n) end
    if kind=="UIScale" then parent.scale=n end
    if kind=="Model" then function n:PivotTo(cf) self.cf=cf end end
    return n
end
local K={round=function()end}
function K.new(parent,kind,x,y,w,h)
    local n=node(kind,parent)
    n.Position=U.fromOffset(x,y)
    n.Size=U.fromOffset(w,h)
    assert(kind~="ViewportFrame" and kind~="ImageLabel","the photograph belongs in world space")
    if w==780 and h==92 then info=n end
    return n
end
function K.label(p,x,y,w,h,value)
    local n=K.new(p,"TextLabel",x,y,w,h)
    n.UIStroke={}
    n.Text=value
    if w==778 then counter=n end
    if w==760 then badge=n end
    if w==810 then caption=n end
    if w==780 and h==47 then stats=n end
    return n
end
function K.panel(parent,x,y,w,h)
    local n=node("Frame",parent)
    n.UIStroke={} n.UIGradient={}
    return n
end
function K.button()return {TextLabel={}} end
for _,key in {"EventHorizon","MetallicFrame","GoldenFrame","CaptureAnomaly","CaptureFrame","CaptureStages","CaptureDice","CaptureUI"} do
    local env={workspace={CurrentCamera=cam},require=function(x)return x end,
        script={Parent=modules},Instance={new=node}}
    for _,k in {"Color3","CFrame","Vector2","Vector3","UDim2","ColorSequence","ColorSequenceKeypoint",
        "Enum","NumberSequence","NumberSequenceKeypoint"} do env[k]=if k=="UDim2" then require("./support/offsets") else rb[k] end
    modules[key]=luau.load(fs.readFile("src/"..key..".luau"),{environment=env,injectGlobals=true})()
end
-- Project the actual exterior corners at the readout, including the rail locks.
-- Text box bounds alone miss the perspective shift of the bottom bevel.
local function clearOfPrint(p,clock,height)
    solid={}
    p.clock=clock
    local artist=modules.CaptureFrame.new({})
    artist.base=rb.CFrame.identity
    modules.CaptureFrame.paper(artist,p)
    artist.finish(p)
    local k=info.Parent.scale.Scale
    local pixels=height*.5/math.tan(math.rad(p.fov)*.5)
    local low,high=0,0
    for _,part in ipairs(solid) do
        if part.Transparency>=.999 then continue end
        local cf=p.camera:ToObjectSpace(part.CFrame)
        for corner=0,7 do
            local q=cf*(part.Size*V.new(corner%2-.5,math.floor(corner/2)%2-.5,math.floor(corner/4)-.5))
            assert(q.Z<0,"print behind viewing camera")
            local y=q.Y/q.Z*pixels
            low=math.min(low,y)
            high=math.max(high,y)
        end
    end
    local top=(caption.Position.Y.Offset+caption.Size.Y.Offset)*k
    local bottom=(badge.Parent.Position.Y.Offset-badge.Size.Y.Offset*badge.Parent.scale.Scale*.5)*k
    assert(top+2<low and high+2<bottom,
        ("tier %d print %.1f..%.1f vs title gap %.1f..%.1f"):format(p.stage,low,high,top,bottom))
end
for _,height in {1080,1440} do
    cam.ViewportSize=rb.Vector2.new(height*16/9,height)
    for _,stock in C.frameList do
        local tier=stock.family
        local dice=table.create(height==1080 and 1 or 8,C.frames[tier][1])
        local item={kind=1,dice=dice,tier=tier,frameId=stock.id,mult=C.diceMultiplier(dice),rate=4*C.diceMultiplier(dice)}
        item.exposure=C.exposure(item,C.frameMultiplier(dice,1))
        local clock=T.timeline(item)
        local function setup()
            local options={flash=false,shake=true}
            local paint=modules.CaptureUI({},K,C,item,clock,options,function()end,function()end)
            local animate=modules.CaptureStages(clock,options,function()end)
            return function(t)
                local i,u=T.phase(clock,t)
                local p=animate(t,i,u,16/9)
                paint(t,p)
                if t>=clock.reveal then clearOfPrint(p,clock,height) end
            end
        end
        local draw=setup()
        local function test(t)
            draw(t)
            if t<clock.transfer then return end
            assert(info.Visible==(t>=clock.reveal))
            local scale=info.Parent.scale.Scale
            for _,label in {counter,badge} do
                local p=label.Parent
                local edge=math.abs(p.Position.Y.Offset)+label.Size.Y.Offset*p.scale.Scale/2
                if p.Visible then assert(edge*scale<height/2,"title offscreen at "..t) end
            end
            if t>=clock.reveal then
                assert(caption.Visible and stats.Text:find(C.itemRateText(item).."/с",1,true))
                assert(counter.Text:find("1 in") and badge.Text==stock.name)
                assert((info.Position.Y.Offset+info.Size.Y.Offset)*scale<height/2)
            end
        end
        test(0) test(T.roll+.5) test(clock.last) test(clock.film+.1)
        for i=0,48 do test(clock.transfer+(clock.reveal-clock.transfer)*i/48) end
        test(clock.reveal+.18)
        local expected=counter.Text..badge.Text
        draw=setup()
        test(clock.reveal+.16)
        assert(counter.Text..badge.Text==expected)
    end
end
print("PASS: projected frame clearance, layout bounds, stats gating and skip equivalence at 1080p/1440p for 1/8 dice and all 13 finishes")
