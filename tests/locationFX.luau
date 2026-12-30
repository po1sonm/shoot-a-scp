-- Run the production observer + artists on a small, inert drawing surface.
-- No client, physics, audio device or render session required.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local Clock=require("../src/LocationClock")
local C=require("../src/Catalog")
local nodes,callbacks={},{}
local now,event,inside=0,nil,false
local function signal(key)
    return {Connect=function(_,cb)
        callbacks[key]=cb
        return {Disconnect=function() callbacks[key]=nil end}
    end}
end
local function node(kind,parent)
    local obj={ClassName=kind,Parent=parent,IsPlaying=false}
    function obj:IsA(k) return k==kind end
    function obj:GetDescendants()
        local list={}
        for _,n in ipairs(nodes) do
            local p=n.Parent
            while p do
                if p==self then table.insert(list,n) break end
                p=p.Parent
            end
        end
        return list
    end
    function obj:Clone() return node(kind) end
    function obj:Destroy()
        for _,n in ipairs(self:GetDescendants()) do n.dead=true end
        self.dead=true
    end
    function obj:Play() self.IsPlaying=true end
    function obj:Stop() self.IsPlaying=false end
    function obj:Clear() self.cleared=true end
    table.insert(nodes,obj)
    return obj
end
local panel={Visible=true}
local gui={Enabled=true,FindFirstChild=function()return panel end,GetAttribute=function()return true end}
local pl={WaitForChild=function() return {FindFirstChild=function()return gui end} end,
    GetAttribute=function()return false end,CharacterRemoving=signal("death")}
local R={Catalog=C,LocationClock=Clock,AnomalyFeed={
    current=function()return event end,inside=function()return inside end}}
function R:WaitForChild(name) return self[name] end
local input={TouchEnabled=false}
local services={Players={LocalPlayer=pl},RunService={RenderStepped=signal("tick")},
    ReplicatedStorage=R,UserInputService=input}
local world={CurrentCamera={CFrame=rb.CFrame.new(0,14,-251)},GetServerTimeNow=function()return now end}
local err
local function run(name)
    local env={game={GetService=function(_,key)return services[key] end},workspace=world,require=function(m)return m end,
        UserSettings=function()return {GetService=function()return {SavedQualityLevel={Value=8}} end} end,
        Instance={new=node},script={Destroying=signal("end")},warn=function(msg) err=msg end}
    for _,k in {"Color3","Vector2","Vector3","CFrame","UDim2","Enum","NumberRange","NumberSequence",
        "NumberSequenceKeypoint","ColorSequence"} do env[k]=rb[k] end
    return compiler.load(fs.readFile("src/"..name..".luau"),{environment=env,injectGlobals=true})()
end
R.LocationAudio=run("LocationAudio")
R.LocationArt=run("LocationArt")
run("LocationFX.client")
local function step(t)
    now=t
    callbacks.tick(.1)
    assert(not err,err)
end
local function clean()
    for _,n in ipairs(nodes) do
        assert(n.dead,n.ClassName.." leaked")
        if n.ClassName=="Sound" then assert(not n.IsPlaying) end
        if n.ClassName=="ParticleEmitter" then assert(n.cleared and not n.Enabled) end
    end
    table.clear(nodes)
end
local function alive(kind)
    for _,p in nodes do if not p.dead and p.ClassName==kind then return true end end
end
for i,kind in {"fog","magnetic_storm","scp_surge"} do
    input.TouchEnabled=i==2
    event={eventId=i,location=2,type=kind,phase="warning",startsAt=0,endsAt=8,activeEndsAt=68}
    inside=false step(0) clean()
    inside=true step(.2) assert(not alive("Part"))
    event.phase="active" event.startsAt=8 event.endsAt=68
    step(8.1) step(11) step(12.6)
    assert(alive("Part") and alive("ColorCorrectionEffect"))
    inside=false step(13) clean()
    inside=true step(29) step(31)
    callbacks.death() clean()
    step(45) step(49)
    world.CurrentCamera={CFrame=rb.CFrame.new(0,14,-270)}
    step(51)
    event.phase="ending" event.startsAt=68 event.endsAt=73
    step(68.01) step(72.98) step(73) clean()
    event.eventId+=10
    step(70) event=nil step(70.1) clean()
end
callbacks["end"]()
assert(not callbacks.tick and not callbacks.death)
print("PASS: warning, late entry, start, active, exit, death, camera swap, expiry and cancellation for three location FX")
