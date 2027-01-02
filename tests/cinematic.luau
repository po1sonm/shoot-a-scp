-- Run the real client scene on a data-only surface. Optionally export its
-- transforms for the offline scene. Nothing here opens Roblox or a network.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local json=require("@lune/serde")
local args=require("@lune/process").args
local C=require("../src/Catalog")
local T=require("../src/CaptureTiming")
local F,V=rb.CFrame,rb.Vector3
local world={}
local seen={}
local function create(class,parent)
    local p={ClassName=class,Parent=parent}
    if class=="Part" then table.insert(world,p) end
    return p
end
local modules={CaptureTiming=T}
for _,id in {"EventHorizon","MetallicFrame","GoldenFrame","CaptureFrame","CaptureStages","CaptureAnomaly"} do
    local env={Instance={new=create},script={Parent=modules},require=function(m)return m end}
    for _,k in {"Color3","Vector3","CFrame","Enum"} do env[k]=rb[k] end
    local text=fs.readFile("src/"..id..".luau")
    assert(not text:find("ViewportFrame") and not text:find("UDim2"))
    modules[id]=compiler.load(text,{environment=env,injectGlobals=true})()
end
local function make(tier,reduced)
    world={}
    local item={tier=tier,dice={C.frames[tier][1]},kind=1}
    local c=T.timeline(item)
    local events={}
    local now=0
    local function play(name,gain,pitch)
        table.insert(events,{now,name,gain or 1,pitch or 1})
    end
    local opts={flash=not reduced,shake=not reduced}
    local action=modules.CaptureStages(c,opts,play)
    local rig={}
    local artist=modules.CaptureFrame.new(rig)
    artist.base=F.identity
    local function pose(t)
        now=t
        local rank,u=T.phase(c,t)
        local p=action(t,rank,u,16/9)
        p.clock=c
        assert(p.size3>.28 and p.size3<3 and p.half>0)
        assert(p.cf.Position.Y+1e-4>=p.half and p.camera.Position.Y>0)
        modules.CaptureFrame.paper(artist,p)
        modules.CaptureAnomaly(artist,p,opts)
        artist.finish(p)
        if reduced then assert(p.flare==0) end
        for _,part in ipairs(world) do
            assert(part.Anchored and not part.CanQuery and not part.CanTouch and not part.CanCollide)
            assert(part.Parent==rig and part.Transparency>=0 and part.Transparency<=1)
            if part.Transparency<1 then
                seen[part.Name]=true
                assert(part.Size.X>0 and part.Size.Y>0 and part.Size.Z>0)
                assert(part.CFrame.Position.Magnitude<120)
            end
        end
        return p
    end
    return pose,c,events,C.exposure(item),play
end
-- Independently sample the camera at a fixed cadence, including each
-- exact splice. No mutable playback state is shared with the cue tests.
for tier=1,6 do
    local clock=T.timeline({dice={1,4,3,6},tier=tier})
    for _,aspect in {16/9,4/3,9/16} do
        local pose=modules.CaptureStages(clock,{flash=true,shake=true},function()end)
        for k=2,tier do
            local boundary=clock.start[k]
            local function sample(t)
                local i,u=T.phase(clock,t)
                return pose(t,i,u,aspect)
            end
            local a,b=sample(boundary-.0001),sample(boundary)
            assert((a.camera.Position-b.camera.Position).Magnitude<.01)
            assert((a.cf.Position-b.cf.Position).Magnitude<.01)
            assert(a.cf.LookVector:Dot(b.cf.LookVector)>.9999)
            assert(math.abs(a.size3-b.size3)<.01)
        end
        local last,anchor,gate=0,nil,0
        local n=math.ceil((clock.reveal-clock.film)*30)
        for k=0,n+1 do
            local t=math.min(clock.reveal+.16,clock.film+k/30)
            local stage,u=T.phase(clock,t)
            local p=pose(t,stage,u,aspect)
            local ray=p.camera.Position-p.cf.Position
            assert(ray.Magnitude>=last-.0001 and p.fov>=gate and p.fov==68,
                ("push at tier %d, %.3f"):format(tier,t))
            if anchor then assert(ray.Unit:Dot(anchor)>.997,"orbit jump") end
            last,anchor,gate=ray.Magnitude,ray.Unit,p.fov
        end
    end
end
print("PASS: continuous orbit, fixed gate, nondecreasing radius on every family")
local names={"","spring","spring epic","spring epic ratchet field suction drive suction rivet shear anvil strike drive ratchet suction quench chip hone detent",
    "spring epic lock lock lock detent forge ratchet cast detent detent land chip suction ratchet crown drive land iris chip detent","spring epic lock lock lock alloy forge crown ratchet void field suction iris gravity drive suction infall pinch nova hone iris suction land detent hone"}
for tier=1,6 do
    local pose,c,events=make(tier,true)
    local still=pose(c.reveal+.16)
    assert(#events==0 and still.gap<.001,"skip")
    seen={}
    local draw,clock,cues=make(tier)
    local landed=draw(clock.printAt)
    assert(landed.gap==0 and draw(clock.printAt+.15).gap>.18)
    for i=2,tier do
        local span=(clock.start[i+1] or clock.reveal)-clock.start[i]
        local samples=math.max(30,math.ceil(span*30))
        for j=0,samples do draw(clock.start[i]+span*j/samples) end
    end
    assert((seen.Octave==true)==(tier>=2))
    assert((seen.Prism==true)==(tier>=3))
    assert((seen.Press==true)==(tier>=5))
    assert((seen.Pole==true)==(tier==4))
    assert((seen.SunBlade==true)==(tier>=5))
    assert((seen.Orbit==true)==(tier>=6))
    if tier==6 then
        local last,gate=0,0
        for n=0,T.horizon.read*2 do
            local view=draw((n*.5+T.horizon.start)/30)
            local distance=(view.camera.Position-view.cf.Position).Magnitude
            assert(distance>=last-.00001 and view.fov>=gate-.00001,"push at "..n/2)
            gate,last=view.fov,distance
            if n==T.horizon.land*2 then assert(view.gap<.001 and view.camera.Y>0) end
        end
        assert(seen.Umbra and seen.Photon and seen.Basalt and seen.Comet and seen.Pinpoint and seen.Inlay)
        assert(draw(clock.reveal).dark==0)
        for _,k in {"last","beam","hit","film","transfer","printAt","base"} do
            assert(math.abs(clock.motion(clock[k])-clock.optical[k])<.0001)
        end
    end
    local final=draw(clock.reveal+.16)
    assert((still.cf.Position-final.cf.Position).Magnitude<.001)
    assert(math.abs(still.size3-final.size3)<.001 and still.title==final.title)
    local got,parts={},{}
    for _,e in ipairs(cues) do table.insert(got,e[2]) end
    for _,p in ipairs(world) do if p.Transparency<1 then parts[p.Name]=p end end
    assert(parts.Stock and parts.Backing and parts.Paper and parts.Emulsion and parts.Bevel)
    assert((parts.Rail~=nil)==(tier>=4))
    assert(table.concat(got," ")==names[tier],table.concat(got," "))
    print(tier,math.round(final.size3*424)/100,"stud print",#world,"pooled parts",names[tier])
end
-- The switch must still reproduce the original SilverPrint edit, including
-- its own macro shot. Compare the cut on exactly the same reference frame.
do
    T.horizon.enabled=false
    local classic=make(6)
    local join=classic(T.horizon.start/30)
    local close=classic(714/30)
    local wide=classic(741/30)
    assert(close.irisScale<.12 and wide.irisScale>1 and wide.radius>1)
    assert(wide.size3>close.size3*1.7 and wide.dark>0)
    assert(seen.Leaf and seen.Pin and seen.Optic and seen.SilverShard)
    T.horizon.enabled=true
    local current=make(6)
    local entry=current(T.horizon.start/30)
    for _,field in {"cf","camera"} do
        assert((entry[field].Position-join[field].Position).Magnitude<.0001)
        assert(entry[field].LookVector:Dot(join[field].LookVector)>.99999)
    end
    assert(math.abs(entry.fov-join.fov)<.001 and math.abs(entry.size3-join.size3)<.001)
end
-- The returning camera, film and lens inherit SilverPrint through the cut,
-- including the first three frames of motion after the metallic handoff.
local marks={446,464,486,489,490,491,492,493}
local reference,targets=make(6),{}
for _,n in marks do targets[n]=reference(n/30) end
local review,handoff=make(5)
for _,n in marks do
    local p=review(handoff.start[5]+(n-490)/30)
    local target=targets[n]
    for _,k in {"camera","cf"} do
        assert((p[k].Position-target[k].Position).Magnitude<.001,k.." position at "..n)
        assert(p[k].LookVector:Dot(target[k].LookVector)>.99999,k.." aim at "..n)
        assert(p[k].UpVector:Dot(target[k].UpVector)>.99999,k.." bank at "..n)
    end
    assert(math.abs(p.fov-target.fov)<.001 and math.abs(p.size3-target.size3)<.001)
end
local take,cut,audioEvents=make(5)
local strikes={[94]="cast",[133]="land",[186]="crown",[202]="land",[215]="iris"}
for n=0,259 do
    local p=take(cut.start[4]+n/30)
    if strikes[n] then
        assert(audioEvents[#audioEvents][2]==strikes[n] and p.flare>.1,"late hit at "..n)
        assert(math.abs((audioEvents[#audioEvents][1]-cut.start[4])*30-n)<.0001)
    end
    if n==190 then assert(p.titleScale<.01,"title over nameplate") end
end
print("PASS: SilverPrint handoff, five frame-accurate light/sound accents, macro clearance")
local steelTake,press,markers=make(4)
local accents={[23]="field",[76]="rivet",[90]="shear",[102]="anvil",[112]="strike",
    [120]="drive",[144]="suction",[154]="quench",[164]="chip",[181]="hone",[198]="detent"}
for n=0,T.steel.read do
    local p=steelTake(press.start[4]+n/30)
    if accents[n] then
        local cue=markers[#markers]
        assert(cue[2]==accents[n] and math.abs((cue[1]-press.start[4])*30-n)<1e-5,"late marker at "..n)
    end
    for i,stamp in T.steel.strikes do
        if n==stamp then
            local axis=p.rails[i].axis
            assert(math.abs(axis.Position.Magnitude-math.sqrt((i%2==0 and 181 or 217)^2+36))<.001)
            assert(p.flare>.05 and p.gap>0)
        end
    end
    if n==154 then assert(p.flare>=.30 and p.gap==0) end
    if n==142 then assert(p.gap>7 and p.size3>2.08) end
    if n==T.steel.read then assert(p.dark==0 and p.gap==0 and p.title=="METALLIC FRAME") end
    for _,part in ipairs(world) do
        if part.Transparency<.985 and part.Material==rb.Enum.Material.Metal then
            local cf,x=part.CFrame,part.Size
            local ext=(math.abs(cf.RightVector.Y)*x.X+math.abs(cf.UpVector.Y)*x.Y+math.abs(cf.LookVector.Y)*x.Z)*.5
            assert(cf.Y+.001>=ext,part.Name.." penetrates ground at "..n)
        end
    end
end
assert(seen.Bow and seen.Stream and seen.Pole and seen.Spark and seen.Damask and seen.Wake)
assert(seen.Forging and seen.Rib and seen.ArcTrack and seen.Scintilla)
local muted,paused,skipped=make(4,true)
for _,n in {0,20,45,77,91,103,114,146,155,201} do
    local before=muted(paused.start[4]+n/30)
    assert(before.flare==0)
    local count=#skipped
    muted(paused.start[4]+n/30)
    assert(#skipped==count,"a repeated frame played a second impact")
end
local count=#skipped
muted(paused.reveal+.16)
assert(#skipped==count,"late impact after skip")
print("PASS: four magnetic strikes, pickup, launch and ground support")
if not args[1] then return end
local text=fs.readFile("src/CaptureUI.luau")
local display=compiler.load(text:sub(text:find("local function display",1,true),
    text:find("local function description",1,true)-1).."\nreturn display")()
local full=args[2]=="continuity"
local cosmic=full or args[2]=="horizon"
local steel=args[2]=="steel"
local gold=args[2]=="gold"
local pose,clock,events,odds,play=make(steel and 4 or gold and 5 or 6)
local frames={}
local tick,previous=-1,""
local function transform(cf)
    return {cf:GetComponents()}
end
local pickup=math.round(T.gold.lead*30)
for f=full and 274-T.horizon.start or cosmic and 0 or steel and 0 or gold and -pickup or math.floor(clock.film*24),cosmic and T.horizon.read+20 or steel and math.round(T.steel.length*30)+20 or gold and math.round(T.gold.length*30)+20 or math.ceil(clock.finish*24)-1 do
    local t=cosmic and (T.horizon.start+f)/30 or steel and clock.start[4]+f/30 or gold and math.max(clock.start[4],clock.start[5]+f/30) or f/24
    local p=pose(t)
    local rolling=p.stage>1 and t<clock.reveal
    local s=display(T.dial(odds,p.stage,p.u),rolling)
    if previous~=s and rolling and t-tick>.092-.046*math.sin(math.pi*p.u) then
        tick=t
        play("tick",.68+.26*math.sin(math.pi*p.u),.86+.044*p.stage+.19*p.u)
    end
    previous=s
    local hub,r,spin=modules.EventHorizon.field(math.max(0,f))
    local frame={hub=transform(hub),radius=r,spin=spin,frame=f+1,stage=p.stage,cf=transform(p.cf),size=p.size3,fold=p.fold,
        camera=transform(p.camera),fov=p.fov,shade=p.dark,flare=p.flare,power=p.power,
        gild=p.gild,counter=s,ink=p.ink:ToHex(),caption=p.title,pop=p.titleScale,tilt=p.titleAngle or 0,drop=p.titleDrop or 0,boxes={}}
    for index,b in ipairs(world) do
        if b.Transparency<.988 then
            local q=b.Size
            table.insert(frame.boxes,{b.Name,transform(b.CFrame),q.X,q.Y,q.Z,b.Color:ToHex(),
                1-b.Transparency,b.Material==rb.Enum.Material.Neon,b.Material==rb.Enum.Material.Metal,index})
        end
    end
    table.insert(frames,frame)
end
fs.writeFile(args[1],json.encode("json",{clock=cosmic and {start=T.horizon.start} or clock,frames=frames,events=events}))
print("Exported",#frames,"world poses")
