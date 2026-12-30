-- Offline: evaluate the real timing + stage functions with a data-only drawing
-- surface. No game client, renderer, connection or test remotes are involved.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local json=require("@lune/serde")
local args=require("@lune/process").args
local C=require("../src/Catalog")
local T=require("../src/CaptureTiming")
local props,tiles,events={},{},{}
local modules={CaptureTiming=T}
local function node(kind,parent)
    local p={ClassName=kind,Parent=parent,Visible=true}
    if kind=="Part" then table.insert(props,p) end
    return p
end
local K={}
function K.new(parent,kind,x,y,w,h)
    local p=node(kind,parent)
    if w==1 and h==1 then table.insert(tiles,p) end
    return p
end
function K.round() end
local function read(name)
    local env={Instance={new=node},script={Parent=modules},require=function(m)return m end}
    for _,k in {"Color3","Vector3","Vector2","CFrame","UDim2","NumberSequence","NumberSequenceKeypoint","Enum"} do
        env[k]=rb[k]
    end
    modules[name]=compiler.load(fs.readFile("src/"..name..".luau"),{environment=env,injectGlobals=true})()
end
read("CaptureFrame")
read("CaptureAnomaly")
read("CaptureStages")
local text=fs.readFile("src/CaptureUI.luau")
local display=compiler.load(text:sub(text:find("local function display",1,true),
    text:find("local function description",1,true)-1).."\nreturn display")()
local function make(tier,reduced)
    props,tiles,events={},{},{}
    local item={tier=tier,dice={C.frames[tier][1]},kind=1}
    local clock=T.timeline(item)
    local now=0
    local function play(name,gain,pitch)
        table.insert(events,{now,name,gain or 1,pitch or 1})
    end
    local stage=modules.CaptureStages(K,{},{},clock,{flash=not reduced,shake=not reduced},play)
    local function pose(t)
        now=t
        local rank,phase=T.phase(clock,t)
        local state=stage(t,rank,phase)
        assert(state.size>.35 and state.size<1.38 and math.abs(state.angle)<400)
        return state
    end
    return pose,clock,C.exposure(item),play
end
for tier=1,6 do
    local pose,c=make(tier)
    local still=pose(c.reveal+.16)
    assert(#events==0 and math.abs(still.x)<.001 and math.abs(still.y)<.001,"skip")
    assert((#props>0)==(tier>=4))
    assert((#tiles>0)==(tier>=2))
    local draw,clock=make(tier)
    for i=2,tier do
        local t=clock.start[i]
        for j=0,30 do draw(t+T.durations[i]*j/30) end
    end
    draw(clock.finish)
    local names={}
    for _,e in events do table.insert(names,e[2]) end
    local expected=({"","spring","spring epic","spring epic lock lock lock alloy",
        "spring epic lock lock lock alloy forge crown",
        "spring epic lock lock lock alloy forge crown void gravity eclipse"})[tier]
    assert(table.concat(names," ")==expected,table.concat(names," "))
    print(tier,clock.finish,expected)
end
-- Observe the actual emitted scene at fracture, impact and rest.
for tier=2,6 do
    local draw,c=make(tier,true)
    local peak=c.start[tier]+T.beats[tier]
    local before=draw(peak-.011)
    local after=draw(peak+.027)
    assert(before.title~=after.title and after.titleScale>0,"tier cue")
    for j=0,32 do
        local pose=draw(peak+(c.reveal-peak)*j/32)
        assert(pose.flare==0,"flash opt-out")
        assert(pose.titleScale>=0 and pose.titleScale<1.6)
        for _,p in ipairs(props) do
            if p.Transparency and p.Transparency<1 then
                assert(p.Transparency>=0 and p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
            end
        end
    end
    local rest=draw(c.reveal+.2)
    assert(math.abs(rest.depth)<.00001 and math.abs((rest.angle+180)%360-180)<.001,tostring(tier).." did not settle")
end
if not args[1] then return end
local pose,clock,odds,play=make(6)
local frames={}
local tick=-1
local previous=""
local function rgb(col) return col:ToHex() end
for f=math.floor(clock.transfer*24),math.ceil(clock.finish*24)-1 do
    local t=f/24
    local result=pose(t)
    local data={frame=f+1,size=result.size,x=result.x,y=result.y,angle=result.angle,
        depth=result.depth,parallax=result.parallax,titleAngle=result.titleAngle,titleDrop=result.titleDrop,eclipse=result.eclipse,shade=result.shade,flare=result.flare,caption=result.title,
        pop=result.titleScale,ink=result.ink and rgb(result.ink),tiles={},rails={}}
    local rank,u=T.phase(clock,t)
    local rolling=rank>1 and t<clock.reveal
    local s=display(T.dial(odds,rank,u),rolling)
    if previous~=s and rolling and t-tick>.092-.046*math.sin(math.pi*u) then
        tick=t
        play("tick",.68+.26*math.sin(math.pi*u),.86+.044*rank+.19*u)
    end
    if rank>1 then data.dial=u end
    data.counter=s
    previous=s
    for i,p in ipairs(tiles) do
        if p.Visible and p.Position and p.Parent.Visible then
            table.insert(data.tiles,{i,p.Position.X.Offset,p.Position.Y.Offset,
                p.Size.X.Offset,p.Size.Y.Offset,p.Rotation,1-p.BackgroundTransparency,rgb(p.BackgroundColor3)})
        end
    end
    for i,p in ipairs(props) do
        if p.Transparency and p.Transparency<1 and p.Parent.Visible then
            local a=p.CFrame.Position*32
            local size=p.Size*32
            local x=p.CFrame.RightVector
            table.insert(data.rails,{i,a.X,a.Y,a.Z,size.X,size.Y,size.Z,
                math.deg(math.atan2(x.Y,x.X)),1-p.Transparency,rgb(p.Color)})
        end
    end
    table.insert(frames,data)
end
fs.writeFile(args[1],json.encode("json",{clock=clock,frames=frames,events=events}))
print("Exported",#frames,"timed poses")
