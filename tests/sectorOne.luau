local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local p=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local w=p.Workspace.Patrol.Landscape
local baseline=serde.decode("json",fs.readFile("assets/SectorOne/baseline.json"))
local function hash(x) return serde.hash("sha256",x) end
local function snapshot(w)
 local list={}
 for _,o in w:GetChildren() do
    local k=o.Name
    local part=if k=="Canopy" then o.Wood elseif k=="Portal" then o.Gate elseif o:IsA("BasePart") then o else nil
    if k~="SectorOne" and (not part or part.CFrame.Z>=0 or part.CFrame.Z<=-216 or k=="Foundation") then table.insert(list,o) end
 end
 return hash(r.serializeModel(list))
end
local index,n=0,0
for _,o in w:GetChildren() do
 if o.Name=="Foundation" then
    index+=1
    assert(hash(r.serializeModel({o}))==baseline.floors[index].hash)
 elseif o.Name=="Portal" and o.Gate.CFrame.Z>-216 then
    n+=1
    assert(o.Gate.CFrame.X==baseline.routes[n].x and o.Gate.CFrame.Z==baseline.routes[n].z)
    assert(w.SectorOne:FindFirstChild(o.Gate:GetAttribute("Facade")))
 elseif o.Name=="Canopy" then assert(o.Wood.CFrame.Z<=-216 or o.Wood.CFrame.Z>=0)
 elseif o:IsA("BasePart") and o.CFrame.Z<0 and o.CFrame.Z>-216 then
    assert((o.Name=="Tile" or o.Name=="Zone1") and o.Transparency==1 and not o.CanCollide)
 end
end
assert(index==3 and n==8)
for _,k in {"Server","Evasion","Wild","Sight","Catalog"} do local expected=baseline[k]
 local code=p:FindFirstChild(k,true).Source
 if k=="Server" or k=="Wild" or k=="Evasion" or k=="Catalog" then
    code=code:gsub("\r","")
    expected=hash(fs.readFile("src/"..k..(k=="Server" and ".server" or "")..".luau"):gsub("\r",""))
 end
 assert(hash(code)==expected,k) end
local beams,piers=0,0
for _,o in w.SectorOne:GetDescendants() do
 if o:IsA("BasePart") then
    if o.Parent.Name=="Surface" then assert(not o.CanCollide and not o.CanTouch and not o.CanQuery)
    elseif o.CanCollide then assert(math.abs(o.CFrame.X)-o.Size.Z/2>47.99,o.Name) end
    if o.Name:find("Beam") then
        beams+=1 assert(math.abs(o.CFrame.Y+o.Size.Y/2-40.96)<.001)
    elseif o.Name=="SupportPier" then
        piers+=1 assert(math.abs(o.CFrame.Y+o.Size.Y/2-41.76)<.001)
    end
 end
end
assert(piers==10)
print("PASS: floors, routes, scripts, wall limits, beams",beams,"piers",piers)
local file=require("@lune/process").args[1]
if file then
 local prev=r.deserializePlace(fs.readFile(file))
 assert(snapshot(w)==snapshot(prev.Workspace.Patrol.Landscape),"unrelated landscape changed")
 print("PASS: remaining Landscape binary match")
end
-- Corner finish must be purely visual. Keep the playing surface and the
-- neighbouring meshes, and test the actual serialized joint at the jamb.
local sector=w.SectorOne
for _,k in {"East","West"} do
 local side=sector[k]
 for _,name in {"CornerPanel","CornerBeam","BaseEnd"} do assert(not side:FindFirstChild(name)) end
 local bottom,top,leg=math.huge,-math.huge,false
 for _,o in side.CornerConnector:GetChildren() do
    assert(o.Anchored and not o.CanQuery and not o.CanCollide and not o.CanTouch)
    local half=(if o:IsA("WedgePart") then o.Size.X else o.Size.Y)/2
    bottom=math.min(bottom,o.CFrame.Y-half)
    top=math.max(top,o.CFrame.Y+half)
    local other=sector[k=="East" and "West" or "East"].CornerConnector[o.Name]
    assert(math.abs(o.CFrame.X+other.CFrame.X)<.0001 and o.CFrame.Y==other.CFrame.Y and o.CFrame.Z==other.CFrame.Z and o.Size==other.Size)
 end
 assert(math.abs(bottom)<.0001 and math.abs(top-40.96)<.0001)
 for _,o in side:GetChildren() do
    if o.Name=="Solid" and math.abs(o.CFrame.Z+9.8425)<.001 then
        assert(o.CFrame.Z-o.Size.X/2< -18 and math.abs(o.CFrame.Z+o.Size.X/2+1.684)<.00005)
        leg=true
    end
 end
 assert(leg)
end
print("PASS: mirrored elbow, extents, nonphysical trim, continuous jamb")

-- The trim must bridge the clipped corners as well as the straight bevel.
for _,k in {"EdgeEast","EdgeWest"} do
    local p=sector.Surface[k]
    local s=if k=="EdgeEast" then 1 else -1
    assert(p.Anchored and not p.CastShadow and not p.CanCollide and not p.CanQuery and not p.CanTouch)
    assert(p.Size.Z==216 and p.CFrame.Z== -108)
    local top=p.CFrame*r.Vector3.new(0,p.Size.Y/2,0)
    local n=p.CFrame.UpVector
    for _,x in {47.598,47.888,47.935,48,48.05} do
        local y=top.Y-(x*s-top.X)*n.X/n.Y
        local q=p.CFrame:PointToObjectSpace(r.Vector3.new(x*s,y,-108))
        assert(math.abs(q.X)<p.Size.X/2 and y>-.045 and y<.004)
        if x==48 then assert(math.abs(y)<.0001)
        elseif x<48 then assert(y<0) else assert(y>0) end
    end
end
print("PASS: bevel coverage and visual-only surface trim")
