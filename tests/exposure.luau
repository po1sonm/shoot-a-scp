-- Quick data and geometry checks. No Roblox session or gameplay simulation.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local C=require("../src/Catalog")
local function data(source)
    return compiler.load(source,{environment={CFrame=rb.CFrame,Vector3=rb.Vector3,Color3=rb.Color3},injectGlobals=true})()
end
local T=data(fs.readFile("src/CaptureTiming.luau"))
local function near(a,b) assert(math.abs(a-b)<.0001,tostring(a).." vs "..tostring(b)) end
-- Even tier one now outlasts the old nine-second timeout. Check the real server fallback.
local server=fs.readFile("src/Server.server.luau")
assert(server:find("math.max(C.returnDelay,Exposure.timeline(shown).finish+1.5)",1,true))
for _,camera in C.cameras do
    local n=camera[3]
    for tier,band in C.frames do
        local dice=table.create(n,band[1])
        local clock=T.timeline({dice=dice,tier=tier})
        assert(T.release<T.catch and T.catch<T.shutter and T.shutter<T.roll)
        assert(T.roll<clock.last and clock.last<clock.beam and clock.beam<clock.hit)
        near(clock.film-clock.hit,1)
        near(clock.last,tier==6 and 190/30 or T.firstStop+(n-1)*T.stagger)
        assert(clock.film<clock.transfer and clock.transfer<clock.reveal and clock.reveal<clock.finish)
        near(clock.finish-clock.reveal,2.07)
        near(clock.base,tier==6 and 323/30 or 7.24+(n-1)*T.stagger)
        for kind,species in C.species do
            local e=C.exposure({kind=kind,tier=tier,dice=dice})
            assert(e.weight==C.spawnWeights[species.zone][(kind-1)%8+1])
            local sum=0
            for _,w in C.spawnWeights[species.zone] do sum+=w end
            near(e.steps[1].oneIn,sum/e.weight)
            local target=sum/e.weight/(1-((band[1]-1)/1000)^n)
            near(e.steps[tier].oneIn,target)
            -- A late impact must still reach the end of its velocity curve.
            -- Test both sides of every boundary, not just the final snap.
            for i=2,tier do
                local lower,upper=e.steps[i-1].oneIn,e.steps[i].oneIn
                near(T.dial(e,i,0),lower)
                near(T.dial(e,i,1-1e-8)/upper,1)
                near(T.dial(e,i,1),upper)
            end
            local prev=0
            for i=0,120 do
                local t=clock.printAt+(clock.reveal-clock.printAt)*i/120
                local stage,u=T.phase(clock,t)
                local v=T.dial(e,stage,u)
                assert(v>=prev and v<=e.steps[tier].oneIn and v<=1000000)
                prev=v
            end
            near(prev,target)
        end
    end
end
for _,key in T.poses do
    local pose=T.pose(key[1])
    near((pose.Position-rb.Vector3.new(key[2],key[3],key[4])).Magnitude,0)
    local expected=rb.CFrame.Angles(math.rad(key[5]),math.rad(key[6]),math.rad(key[7]))
    near(pose.LookVector:Dot(expected.LookVector),1)
end
local source=fs.readFile("src/CaptureDice.luau")
local first=assert(source:find("local q=",1,true))
local last=assert(source:find("local function cube",first,true))
local faces,pips=data(source:sub(first,last-1).."\nreturn faces,pips")
assert(#faces==6 and #pips==6)
for i,flat in faces do
    assert(#pips[i]==i)
    local unique={}
    for _,xy in pips[i] do
        local id=xy[1]*3+xy[2]
        assert(not unique[id])
        unique[id]=true
    end
    near(flat.LookVector:Dot(faces[7-i].LookVector),-1)
    local settled=rb.CFrame.Angles(.14,-.16,0)*flat:Inverse()
    assert((settled*flat).LookVector.Z<-.96)
end
local bands={0,0,0,0,0,0}
for number=1,1000 do bands[C.tier(number)]+=1 end
assert(table.concat(bands,",")=="120,180,350,230,110,10")
assert(C.diceMultiplier({1,651,301,121})==48,"one, four, three, two")
assert(C.diceMultiplier({1})==2 and C.diceMultiplier({120})==2)
assert(C.diceMultiplier({991})==6 and C.diceMultiplier({1000})==6)
assert(C.diceMultiplier(table.create(8,1))==256)
assert(C.diceMultiplier(table.create(8,1000))==1679616)
assert(not fs.readFile("src/CaptureUI.luau"):find("table.concat(item.dice",1,true))
print("PASS: toss poses, six faces, d1000 bands, odds and timeline for all cameras")
