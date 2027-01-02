-- Offline emitter, dial and fallback audio checks. No Roblox session.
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
local G=compiler.load(fs.readFile("src/EventHorizon.luau"),{environment=env,injectGlobals=true})()

local C=require("../src/Catalog")
for i=1,6 do
    local c=T.timeline({tier=i,dice={i}})
    assert((c.horizon==true)==(i==6))
    if i==6 then
        assert(c.silver and c.reveal*30==T.horizon.start+T.horizon.read)
        assert(not c.optical.horizon and not c.optical.gold)
    end
end
T.horizon.enabled=false
local classic=T.timeline({tier=6,dice={6}})
assert(classic.silver and not classic.horizon and classic.reveal==844/30)
T.horizon.enabled=true
local lastSpin=-1
for frame=0,339 do
    local _,r,spin=G.field(frame)
    assert(r>=0 and r<=4.361 and spin>lastSpin)
    assert((r>0)==(frame>32 and frame<197))
    lastSpin=spin
end
for n=1,8 do
    local o=C.exposure({kind=1,tier=6,dice=table.create(n,6)})
    local last,final=o.steps[5].oneIn,o.steps[6].oneIn
    for f=0,608 do
        local x=T.dial(o,6,f/608)
        assert(x>=last and x<=final and (f==608 or x<final))
        last=x
    end
    assert(last==final)
end
local function run(step,skip,custom)
    made={}
    G.atlasId=custom and 1 or 0 -- branch-only fixture, no network access
    local fx=G.emitters({},rb.CFrame.new(5,2,-5),{flash=not custom})
    for j=0,skip or T.horizon.read-1,step do
        fx({horizon=j})
        local n=#made
        fx({horizon=j})
        assert(n==#made,"duplicate burst")
    end
    local count=#made
    fx({horizon=T.horizon.read})
    assert(#made==count)
    local parts,sheets=0,0
    for _,v in ipairs(made) do
        if v.ClassName=="Part" then
            assert(v.removed)
            parts+=1
        else
            assert(v.count and v.Parent.removed)
            if v.FlipbookLayout then
                sheets+=1
                assert(v.Texture=="rbxassetid://1")
            end
        end
    end
    if not skip then assert(parts==32 and sheets==(custom and 10 or 0)) end
    if skip==20 then assert(count==0) end
end
run(1,nil,false)
run(3,nil,true)
for _,n in {20,46,74,107,143,197,208,209,278,304} do run(1,n,false) end
print("PASS: horizon-only, original take flag, disk collapse, monotone certified stops and local cleanup")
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

assert(not audio.horizon(bus))
for _,name in {"tick"} do audio.play(bus,name) end
for _,cue in G.cues do audio.play(bus,cue[2],cue[3],cue[4]) end
for _,sound in voices do assert(scheduled[sound],sound.Name) end
audio.horizonId=1 -- offline fixture
local track=audio.horizon(bus)
assert(track.Parent==bus and track.Volume==.74 and track.SoundId=="rbxassetid://1")
print("PASS: horizon fallback",#voices,"voices with finite lifetime and a separate studio master")

-- Optional path pair checks the Studio snapshot without rewriting any model.
local args=require("@lune/process").args
if args[1] and args[2] then
    local before=rb.deserializePlace(fs.readFile(args[1]))
    local after=rb.deserializePlace(fs.readFile(args[2]))
    local function normal(text)
        return (text:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$",""))
    end
    local function scripts(dm)
        local found={}
        for _,v in dm:GetDescendants() do
            if v:IsA("LuaSourceContainer") then found[v:GetFullName()]=v end
        end
        return found
    end
    local old=scripts(before)
    local total,updated=0,0
    local expected={CaptureTiming=true,CaptureAudio=true,CaptureRig=true,CaptureStages=true,
        CaptureUI=true,Develop=true,CaptureAnomaly=true,CaptureDice=true}
    local added={PrintPhotos=true,EventHorizon=true,NegativesA=true,NegativesB=true}
    for path,v in scripts(after) do
        local suffix=if v:IsA("LocalScript") then ".client" elseif v:IsA("Script") then ".server" else ""
        assert(normal(v.Source)==normal(fs.readFile("src/"..v.Name..suffix..".luau")),path)
        assert(compiler.compile(v.Source))
        if not old[path] then
            assert(added[v.Name] and v.Parent==after.ReplicatedStorage and v:IsA("ModuleScript"),path)
            added[v.Name]=nil
        else
            if old[path].Source~=v.Source then
                assert(expected[v.Name] and v.Parent==after.ReplicatedStorage,path)
                updated+=1
            end
            old[path]=nil
        end
        total+=1
    end
    assert(not next(old) and not next(added) and total==64 and updated==8)
    assert(#after:GetDescendants()==#before:GetDescendants()+4)
    for _,path in {"Workspace","Lighting","ServerScriptService","StarterPlayer","ServerStorage"} do
        local a,b=before:FindFirstChild(path),after:FindFirstChild(path)
        if a or b then assert(rb.serializeModel({a})==rb.serializeModel({b}),path) end
    end
    for _,model in before.ReplicatedStorage.Specimens:GetChildren() do
        local other=assert(after.ReplicatedStorage.Specimens:FindFirstChild(model.Name))
        assert(rb.serializeModel({model})==rb.serializeModel({other}),model.Name)
    end
    print("PASS: baseline parity, 64 compiled sources, 8 changed client modules and 4 added")
end
