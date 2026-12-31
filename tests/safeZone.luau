local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local p=rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local l=p.Workspace.Patrol.Landscape
local floor=assert(l:FindFirstChild("SafeZoneAnthracite"))
local walls=assert(l:FindFirstChild("SafeZoneMonolithicPerimeter"))
assert(#floor:GetChildren()==12 and #walls:GetDescendants()==429)
for _,part in floor:GetChildren() do
    assert(part:IsA("MeshPart") and part.Anchored and not part.CanCollide and not part.CanQuery)
    assert(part.CFrame.Position.X-part.Size.X/2>=-108 and part.CFrame.Position.X+part.Size.X/2<=108)
    assert(part.CFrame.Position.Z-part.Size.Z/2>=0 and part.CFrame.Position.Z+part.Size.Z/2<=84)
end
local deck,beam=0,0
for _,part in l:GetChildren() do
    if part:IsA("BasePart") and part.Name=="Foundation" and part.CFrame.Position==rb.Vector3.new(0,5,42) then
        assert(part.CanCollide and part.Size.X==216 and part.Size.Z==84)
        deck+=1
    end
    if part.Name=="Canopy" then assert(part:FindFirstChildWhichIsA("BasePart",true).CFrame.Position.Z<0) end
    if part:IsA("BasePart") and part.Name=="Tile" then assert(not (part.CFrame.Position.Y>5.9 and part.CFrame.Position.Y<6 and part.CFrame.Position.Z>0)) end
end
assert(deck==1)
for _,part in walls:GetDescendants() do
    if part:IsA("MeshPart") then assert(not part.CanCollide and not part.CanQuery) end
    if part.Name=="BeamCollider" then
        assert(part.CanCollide and math.abs(part.CFrame.Position.Y+part.Size.Y/2-40.96)<.002)
        beam+=1
    end
end
assert(beam==42 and l.Zone1 and l.Zone2 and #p.Workspace.Patrol.Pens:GetChildren()==6)
assert(not p:FindFirstChild("WallV2Playtest",true) and not p:FindFirstChild("WallV2Camera",true))
local config=require("../src/AnomalyConfig")
assert(config.interval[1]==480 and config.interval[2]==900)
assert(p.ReplicatedStorage:GetAttribute("AnomalyState")==nil)
print("PASS: safe-zone floor bounds/collider, 42 level beam colliders, no safe-zone trees, two SCP zones, no wall playtest scripts or startup event.")
