local fs=require("@lune/fs")
local r=require("@lune/roblox")
local p=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local w=p.Workspace.Patrol.Landscape
local m=assert(w.PhotoRamp)
local V=r.Vector3
local function close(a,b) return math.abs(a-b)<.002 end
assert(#m:GetChildren()==3)
assert(close(m.GraphiteDeck.Size.X,96) and close(m.GraphiteDeck.Size.Z,14) and close(m.GraphiteDeck.CFrame.Z,7))
assert(not m.GraphiteDeck.CanCollide and not m.GraphiteDeck.CanQuery)
assert(m.Slope.CanCollide and m.Launch.CanCollide and m.Slope.Anchored and m.Launch.Anchored)
assert(close(m.Launch.CFrame.Y+m.Launch.Size.Y/2,8.7))
assert(close(m.Launch.CFrame.Z-m.Launch.Size.Z/2,0))
local top=m.Slope.CFrame:PointToWorldSpace(V.new(0,m.Slope.Size.Y/2,-m.Slope.Size.Z/2))
assert(close(top.Y,8.7) and close(top.Z,m.Launch.Size.Z))
assert(close(w.PhotoRail.CFrame.Z,0))
for _,o in w:GetChildren() do if o:IsA("BasePart") and o.CFrame.Z>0 and o.CFrame.Z<=14 and math.abs(o.CFrame.X)<=48 then assert(not ({Arrow=true,Step=true,Strip=true,Launch=true})[o.Name],o.Name) end end
local asset=r.deserializeModel(fs.readFile("assets/PhotoRamp/PhotoRamp.rbxm"))[1]
for _,o in asset:GetChildren() do local q=m[o.Name]; assert((o.Size-q.Size).Magnitude<.001 and o.CanCollide==q.CanCollide); for i,v in {o.CFrame:GetComponents()} do assert(close(v,({q.CFrame:GetComponents()})[i])) end end
assert(not p:FindFirstChild("RampPlayProbe",true))
print("PASS: one 14-stud row, 96-stud width, preserved height, edge and collision")
