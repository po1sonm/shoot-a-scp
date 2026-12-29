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
for _,camera in C.cameras do
    local n=camera[3]
    for tier,band in C.frames do
        local dice=table.create(n,band[1])
        local clock=T.timeline({dice=dice,tier=tier},C)
        assert(T.release<T.catch and T.catch<T.shutter and T.shutter<T.roll)
        assert(T.roll<clock.last and clock.last<clock.beam and clock.beam<clock.hit)
        near(clock.film-clock.hit,1)
        near(clock.last,T.firstStop+(n-1)*T.stagger)
        assert(clock.film<clock.transfer and clock.transfer<clock.reveal and clock.reveal<clock.finish)
        assert(clock.finish<C.returnDelay)
        local p=1-((band[1]-1)/1000)^n
        near(clock.odds,math.min(1000000,math.floor(100/p+1e-8)/100))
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
assert(table.concat(bands,",")=="640,225,95,31,8,1")
print("PASS: toss poses, six faces, d1000 bands, odds and timeline for all cameras")
