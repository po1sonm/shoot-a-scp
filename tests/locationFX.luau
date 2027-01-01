-- Run the production observer + artists on a small, inert drawing surface.
-- No client, physics, audio device or render session required.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local Clock=require("../src/LocationClock")
local C=require("../src/Catalog")
local nodes,callbacks={},{}
local now,event=0,nil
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
    function obj:Play() self.IsPlaying=true self.plays=(self.plays or 0)+1 end
    function obj:Stop() self.IsPlaying=false end
    function obj:Clear() self.cleared=true end
    table.insert(nodes,obj)
    return obj
end
local panel={Visible=true}
local flags={AnomalyFlash=true,AnomalySound=true}
local gui={Enabled=true,FindFirstChild=function()return panel end,GetAttribute=function(_,k)return flags[k] end}
local scope={Enabled=true}
local viewing={SCPPhoto=gui,Viewfinder=scope}
function viewing:FindFirstChild(k) return self[k] end
local pl={WaitForChild=function()return viewing end,FindFirstChildOfClass=function()return viewing end,
    Character={FindFirstChildOfClass=function()return {Health=100} end},
    GetAttribute=function()return false end,CharacterRemoving=signal("death")}
local R={Catalog=C,LocationClock=Clock}
local serde=require("@lune/serde")
function R:GetAttribute() return event and serde.encode("json",event) end
function R:WaitForChild(name) return self[name] end
local input={TouchEnabled=false}
local services={HttpService={JSONDecode=function(_,s)return serde.decode("json",s) end},Players={LocalPlayer=pl},RunService={RenderStepped=signal("tick")},
    ReplicatedStorage=R,UserInputService=input}
local world={CurrentCamera={CFrame=rb.CFrame.new(0,14,-251)},GetServerTimeNow=function()return now end}
local err
local function run(name)
    local env={game={GetService=function(_,key)return services[key] end},workspace=world,require=function(m)return m end,
        UserSettings=function()return {GetService=function()return {SavedQualityLevel={Value=8}} end} end,
        Instance={new=node},script={Destroying=signal("end")},warn=function(msg) err=msg end}
    for _,k in {"Color3","Vector2","Vector3","CFrame","UDim2","Enum","NumberRange","NumberSequence",
        "NumberSequenceKeypoint","ColorSequence"} do env[k]=if k=="UDim2" then require("./support/offsets") else rb[k] end
    return compiler.load(fs.readFile("src/"..name..".luau"),{environment=env,injectGlobals=true})()
end
R.AnomalyFeed=run("AnomalyFeed")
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
local boundary={type="fog",startsAt=8,endsAt=68,activeEndsAt=68,phase="active"}
local tail=Clock.sample(boundary,67.9999,0,false)
boundary.phase="ending" boundary.startsAt=68 boundary.endsAt=73
assert(math.abs(Clock.sample(boundary,68,0,false).gain-tail.gain)<.0001)
assert(Clock.sample(boundary,73,0,false).gain==0)

for i,kind in {"fog","magnetic_storm","scp_surge"} do
    input.TouchEnabled=i==2
    event={eventId=i,location=2,type=kind,phase="warning",startsAt=0,endsAt=8,activeEndsAt=68}
    world.CurrentCamera.CFrame=rb.CFrame.new(0,14,-215.99)
    step(0) clean()
    world.CurrentCamera.CFrame=rb.CFrame.new(0,14,-216)
    step(.2) assert(not alive("Part"))
    event.phase="active" event.startsAt=8 event.endsAt=68
    step(8.1) step(8.85)
    if kind=="magnetic_storm" then
        step(9.43) step(9.61) step(9.75)
        local lit,snaps,edge=0,0,false
        for _,p in nodes do
            if p.ClassName=="PointLight" and p.Brightness>0 then lit+=1 end
            if p.Name=="StaticSnap" then snaps+=p.plays or 0 end
            if p.Parent and p.Parent.Name=="FieldPhaseShift" then
                assert(p.Size.X.Scale<=.16)
                edge=true
            end
        end
        assert(lit>=1 and snaps==1 and edge)
    end
    step(11) step(12.6)
    assert(alive("Part") and alive("ColorCorrectionEffect"))
    if kind=="scp_surge" then
        local open=false
        for _,p in nodes do
            if p.Name=="BreachCore" and p.Transparency<.5 then
                open=p.Size.Y>6 and p.CFrame.Position.Z>-432 and p.CFrame.Position.Z<-216
            end
        end
        assert(open,"no visible aperture")
        step(13.71) step(13.76)
        local beat=false
        for _,p in nodes do
            if p.Name=="BreachThud" then beat=p.plays==1 end
        end
        assert(beat,"expected one synchronized breach heartbeat")
    end
    if kind=="fog" then
        local low,high,lit,voices=0,0,0,0
        for _,p in nodes do
            if p.Name=="GroundRoll" and p.Rate>0 then low+=1 end
            if p.Name=="Veil" and p.Rate>0 then high+=1 end
            if p.ClassName=="PointLight" and p.Brightness>0 then lit+=1 end
            if p.Looped and p.IsPlaying and p.Volume>0 then voices+=1 end
        end
        assert(low>1 and high>1 and lit>0 and voices==3)
    end
    flags.AnomalySound=false flags.AnomalyFlash=false step(13.81)
    for _,p in nodes do
        if p.ClassName=="Sound" then assert(not p.IsPlaying) end
        if p.ClassName=="Part" then assert(not p.CanQuery and not p.CanCollide and not p.CanTouch) end
    end
    flags.AnomalySound=true flags.AnomalyFlash=true
    world.CurrentCamera.CFrame=rb.CFrame.new(26,14,-215)
    step(13.92) clean()
    world.CurrentCamera.CFrame=rb.CFrame.new(26,14,-264)
    step(20) viewing.Exposure={} step(21) clean() viewing.Exposure=nil
    step(22) scope.Enabled=false step(23) clean() scope.Enabled=true
    input.TouchEnabled=false
    step(29) step(31)
    if kind=="magnetic_storm" then
        step(33.61) step(33.75) step(34.15)
        local seen=false
        for _,p in nodes do
            if p.Name=="InductionTail" then seen=p.plays==1 end
        end
        assert(seen)
    end
    callbacks.death() clean()
    step(45) step(49)
    world.CurrentCamera={CFrame=rb.CFrame.new(0,14,-270)}
    step(51)
    event.phase="ending" event.startsAt=68 event.endsAt=73
    step(68.01) step(70.5) step(72.98)
    for _,p in nodes do
        if not p.dead then
            if p.ClassName=="Part" then assert(p.Transparency>.99,"late geometry") end
            if p.ClassName=="PointLight" then assert(p.Brightness<.01,"late light") end
            if p.Looped then assert(p.Volume<.005,"late audio") end
        end
    end
    step(73) clean()
    event.eventId+=10
    step(70) event=nil step(70.1) clean()
end
-- Direct replacement while the same camera is still in the sector. No idle
-- frame between incidents, and destruction must work mid-effect.
event={eventId=77,type="fog",location=2,phase="active",startsAt=100,endsAt=166,activeEndsAt=166}
step(101) step(104)
local old=table.clone(nodes)
assert(alive("ParticleEmitter"))
event.type="magnetic_storm" event.eventId=78
step(105) step(105.75)
for _,n in old do
    assert(n.dead)
    if n.ClassName=="ParticleEmitter" then assert(n.cleared and not n.Enabled) end
    if n.ClassName=="Sound" then assert(not n.IsPlaying) end
end
assert(alive("Part") and not alive("ParticleEmitter"))
flags.AnomalyFlash=false
step(106.41)
for _,n in nodes do
    if not n.dead and n.ClassName=="PointLight" then assert(n.Brightness==0) end
end
panel.Visible=false step(106.5) clean()
panel.Visible=true step(108) step(109)
callbacks["end"]()
clean()
assert(not callbacks.tick and not callbacks.death)
print("PASS: warning, late entry, start, active, exit, death, camera swap, expiry, replacement, hidden HUD and cancellation for three location FX")
