-- Offline, no renderer or Roblox session. Count the actual bursts and cleanup,
-- including seeks that jump across the four seams and landing.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local T=require("../src/CaptureTiming")
local made={}
local function create(class)
    local p={ClassName=class}
    function p:Destroy() self.removed=true self.Parent=nil end
    function p:Emit(n)
        assert(n>0 and not self.Enabled and self.Rate==0)
        assert(self.Parent.Parent and self.Parent.Anchored and not self.Parent.CanCollide)
        assert(not self.Parent.CanQuery and not self.Parent.CanTouch)
        self.count=n
    end
    table.insert(made,p)
    return p
end
local modules={CaptureTiming=T}
local env={Instance={new=create},script={Parent=modules},require=function(m)return m end}
for _,k in {"Vector2","Vector3","CFrame","Color3","Enum","NumberRange","NumberSequence","NumberSequenceKeypoint","ColorSequence"} do
    env[k]=rb[k]
end
local G=compiler.load(fs.readFile("src/MetallicFrame.luau"),{environment=env,injectGlobals=true})()

local duration=T.steel.length
local C=require("../src/Catalog")
for i=1,6 do
    local c=T.timeline({tier=i,dice={i}})
    assert((c.steel==true)==(i==4))
    if i==4 then
        local rank,u=T.phase(c,c.reveal)
        assert(rank==4 and u==1 and math.abs(c.reveal-c.start[4]-duration)<1e-6)
    elseif i==5 then
        assert(c.gold and math.abs(c.start[5]-c.start[4]-67/30)<1e-6)
    elseif i==6 then
        assert(c.silver and not c.optical.steel and c.reveal==844/30)
    end
end
for n=1,8 do
    local item={tier=4,dice=table.create(n,4),kind=1}
    local odds=C.exposure(item)
    local last,final=odds.steps[3].oneIn,odds.steps[4].oneIn
    for f=0,T.steel.read do
        local value=T.dial(odds,4,f/T.steel.read)
        assert(last<=value and value<=final and (f==T.steel.read or value<final))
        last=value
    end
    assert(last==final)
end
local function run(step,skip,custom)
    made={}
    G.atlasId=custom and 1 or 0 -- branch-only fixture, no network access
    G.smokeId=custom and 2 or 0
    G.sparkId=custom and 3 or 0
    G.slashId=custom and 4 or 0
    local fx=G.emitters({},rb.CFrame.new(5,2,-5),{flash=not custom})
    for j=0,skip or T.steel.read-1,step do
        fx({age=j/30})
        local n=#made
        fx({age=j/30})
        assert(n==#made,"duplicate burst")
    end
    local count=#made
    fx({age=duration+.16})
    assert(#made==count)
    local parts,sheets,masks=0,0,0
    for _,v in ipairs(made) do
        if v.ClassName=="Part" then
            assert(v.removed)
            parts+=1
        else
            assert(v.count and v.Parent.removed)
            if v.FlipbookLayout then
                sheets+=1
                assert(v.Texture=="rbxassetid://1")
            elseif v.Texture:match("^rbxassetid://[234]$") then
                masks+=1
            end
        end
    end
    if skip==nil then
        assert(parts==(custom and 41 or 30) and sheets==(custom and 14 or 0),tostring(parts))
        assert(masks==(custom and 15 or 0))
    end
    if skip==20 then assert(count==0) end
end
run(1,nil,false)
run(3,nil,true)

for _,f in {20,22,25,75,77,89,91,101,103,111,113,153,155,192} do run(1,f,false) end
print("PASS: terminal rank 4, monotonic oneIn for 1-8 dice, 30 resident / 41 with licensed FX, seek, dedup and cleanup")
-- Exercise the resident path without an authorized master or CDN. This checks
-- scheduling, routing and lifetime, not the sound quality of the Roblox mixer.
local bus,voices,scheduled={},{},{}
local services={}
function services:GetService() return self end
function services:PreloadAsync() end
function services:Create(_,_,_) return {Play=function() end} end
function services:AddItem(sound,duration)
    assert(duration>0 and duration<3)
    scheduled[sound]=duration
end
local function new(kind)
    local obj={ClassName=kind}
    function obj:Clone()
        local copy=new(self.ClassName)
        copy.SoundId=self.SoundId
        return copy
    end
    function obj:Play()
        assert(self.Parent==bus and self.Volume>0 and self.PlaybackSpeed>0)
        assert(self.SoundId:find("rbxasset://sounds/",1,true)==1)
        assert(not self.SoundId:find("explosion"))
        table.insert(voices,self)
    end
    return obj
end
local audio=compiler.load(fs.readFile("src/CaptureAudio.luau"),{environment={
    Instance={new=new},game=services,Enum=rb.Enum,TweenInfo={new=function(n) return n end},
    task={spawn=function(fn) fn() end}
},injectGlobals=true})()

assert(not audio.steel(bus))
for _,name in {"lock","detent","tick"} do audio.play(bus,name) end
for _,cue in G.cues do audio.play(bus,cue[2],cue[3],cue[4]) end
for _,sound in voices do assert(scheduled[sound],sound.Name) end
audio.steelId=1 -- offline fixture
local track=audio.steel(bus)
assert(track.Parent==bus and track.Volume==.74 and track.SoundId=="rbxassetid://1")
print("PASS: mechanical fallback",#voices,"voices with finite lifetime and a separate studio master")
