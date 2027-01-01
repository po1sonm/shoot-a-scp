local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local map=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local w=map.Workspace.Patrol.Landscape
local sector=w.SectorTwo
local measured=serde.decode("json",fs.readFile("assets/SectorTwo/measurements.json"))
local function hash(x) return serde.hash("sha256",x) end
local function near(a,b) return math.abs(a-b)<.00015 end
local n,physical,doors,shutters,posts=0,0,0,0,0
local oldGates={}
for _,v in measured.parts do
    if v[1]:match("%.Gate$") then oldGates[v[2][3]*math.sign(v[2][1])]=v[2] end
end
for _,o in w:GetChildren() do
    local k=o.Name
    if k=="Canopy" then assert(o.Wood.CFrame.Z> -216) end
    if k=="Portal" and o.Gate.CFrame.Z< -216 then
        local g=o.Gate
        assert(#o:GetChildren()==1 and g.Transparency==1 and not g.CanCollide)
        local d=sector[g:GetAttribute("Facade")]
        assert(d:GetAttribute("Depth")==-g.CFrame.Z and d:GetAttribute("Side")==math.sign(g.CFrame.X))
        local old=assert(oldGates[g.CFrame.Z*math.sign(g.CFrame.X)])
        for i,x in {g.CFrame:GetComponents()} do assert(near(x,old[i])) end
        doors+=1
        if d:GetAttribute("Garage") then
            assert(d.Shutter.PrimaryPart and d.Shutter.Seal and d.Shutter.Slat)
            shutters+=1
        else assert(d.Left.PrimaryPart and d.Right.PrimaryPart) end
    elseif o:IsA("BasePart") and o.CFrame.Z< -216 then
        if k=="Foundation" then
            assert(hash(r.serializeModel({o}))==measured.foundation)
            n+=1
        else assert((k=="Zone2" or k=="End") and o.Transparency==1,k) end
    end
end
assert(n==1 and doors==8 and shutters==4 and w.End.CanCollide)
local function bounds(o,cf)
    local half=o.Size/2
    for _,a in {-1,1} do for _,b in {-1,1} do for _,c in {-1,1} do
        local p=cf*r.Vector3.new(a*half.X,b*half.Y,c*half.Z)
        assert(math.abs(p.X)<=60.001,o.Name)
        if sector:FindFirstChild("EndFacing") and o:IsDescendantOf(sector.EndFacing) then
            assert(p.Z<=-431.999 and p.Z>=-444.001)
        else
            assert(p.Z<=-215.999 and p.Z>=-432.001,o.Name)
            if o:IsDescendantOf(sector.Apron) then assert(p.Y<=.0001)
            else assert(math.abs(p.X)>=47.9999,o:GetFullName().." "..tostring(p)) end
        end
        assert(p.Y<=(o.Name=="Head" and 41.761 or 40.961),o.Name)
    end end end
end
for _,o in sector:GetDescendants() do
    if not o:IsA("BasePart") then continue end
    assert(o.Anchored and not o.CanTouch)
    if o.CanCollide then
        assert(o.Name=="Boundary" and o.CanQuery and near(o.Size.X,216))
        physical+=1
    else assert(not o.CanQuery) end
    if o.Name=="Head" then posts+=1 assert(near(o.CFrame.Y+o.Size.Y/2,41.76)) end
    if o.Name=="Crown" then assert(near(o.CFrame.Y+o.Size.Y/2,40.96)) end
    bounds(o,o.CFrame)
    local k=o.Parent.Name
    if k=="Shutter" then bounds(o,o.CFrame+r.Vector3.new(0,13.63,0))
    elseif k=="Left" or k=="Right" then bounds(o,o.CFrame*r.CFrame.new(k=="Left" and 6.7 or -6.7,0,0)) end
end
assert(physical==2 and posts==16)
for _,n in {"Server","Evasion","Wild","Sight","Catalog","Carry","Photo"} do
    local expected=measured[n]
    local code=map:FindFirstChild(n,true).Source
    if n=="Server" or n=="Wild" or n=="Evasion" or n=="Catalog" or n=="Photo" then
        code=code:gsub("\r","")
        local ext=n=="Server" and ".server" or n=="Photo" and ".client" or ""
        expected=hash(fs.readFile("src/"..n..ext..".luau"):gsub("\r",""))
    end
    assert(hash(code)==expected,n)
end
print("PASS: original floor, eight anchors, four rolling shutters, all closed/open bounds, no old art")
local file=require("@lune/process").args[1]
if file then
    local raw=fs.readFile(file)
    assert(hash(raw)==measured.base)
    local base=r.deserializePlace(raw)
    require("../sector-two-build")(base.Workspace.Patrol.Landscape)
    base.StarterPlayer.StarterPlayerScripts.SectorDoors.Source=fs.readFile("src/SectorDoors.client.luau")
    assert(r.serializePlace(base)==fs.readFile("SCPPhoto_Cinematic.rbxl"),"rebuild mismatch")
    print("PASS: complete place reproduced from measured base and two authorized edits")
end
