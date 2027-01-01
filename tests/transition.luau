local r=require("@lune/roblox")
local fs=require("@lune/fs")
local file=require("@lune/process").args[1]
local bytes=fs.readFile("SCPPhoto_Cinematic.rbxl")
local map=r.deserializePlace(bytes)
local w=map.Workspace.Patrol.Landscape
if file then
 local original=r.deserializePlace(fs.readFile(file))
 require("../transition-build")(original.Workspace.Patrol.Landscape)
 local services=map:GetChildren()
 assert(#services==#original:GetChildren())
 for i,service in original:GetChildren() do
    assert(r.serializeModel({service})==r.serializeModel({services[i]}),service.Name)
 end
 print("PASS exact patch from SectorTwo")
end
local left,right=w.Transition.West:GetChildren(),w.Transition.East:GetChildren()
assert(#left==#right and #left>30)
for i,p in right do
 local q=left[i]
 assert(p.Name==q.Name and p.Size==q.Size)
 assert((q.CFrame.Position-p.CFrame.Position*r.Vector3.new(-1,1,1)).Magnitude<.0001)
 for _,o in {p,q} do
 assert(o.Anchored and not(o.CanCollide or o.CanTouch or o.CanQuery))
 for _,a in {-1,1} do for _,b in {-1,1} do for _,c in {-1,1} do
 local v=o.CFrame*(o.Size*r.Vector3.new(a,b,c)*.5)
 assert(math.abs(v.X)>=47.549 and math.abs(v.X)<50 and v.Y>=-.001 and v.Y<=40.961 and v.Z>=-220.71 and v.Z<=-214.26,o.Name)
 end end end
 end
end
print("PASS mirrored posts, bounds and flags",#right)
