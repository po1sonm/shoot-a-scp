-- Run from the repository root:
--   lune run assets/FoundationIntakeBooth/install_place.luau <studio-import.rbxl> [pristine.rbxl]
-- Replaces the old block-built sale stall (Workspace.Patrol.Market) with the
-- Foundation intake booth imported in Studio, keeping the Market contract:
--   Market.Seller  -> prompt "Продать SCP" and the trader tag
--   Market.Header  -> SurfaceGui target used by Staff.luau
-- The booth is taken from the Studio save; everything else comes from the
-- pristine place so no other asset is touched by Studio's float round-trip.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local process=require("@lune/process")
local Vector3,CFrame=rb.Vector3,rb.CFrame
local imported=assert(process.args[1],"Provide the Studio import place.")
local target=process.args[2] or "SCPPhoto_Cinematic.rbxl"
local staging=rb.deserializePlace(fs.readFile(imported))
local place=rb.deserializePlace(fs.readFile(target))
local world=place.Workspace.Patrol
assert(world.Market,"target place must still contain the old Market stall")
local scene=assert(staging.Workspace:FindFirstChild("Scene"),"imported place must contain Workspace.Scene")
local booth=assert(scene:FindFirstChild("FoundationIntakeBooth"),"Workspace.Scene.FoundationIntakeBooth missing")

local plinth=booth.ConcretePlinth.ConcretePlinthGeometry
local origin=Vector3.new(plinth.CFrame.X,plinth.CFrame.Y-plinth.Size.Y/2,plinth.CFrame.Z)
local destination=CFrame.new(60,6,13)
local delta=destination*CFrame.Angles(0,math.pi,0)*CFrame.new(-origin)

local meshes=0
for _,object in booth:GetDescendants() do
    if object:IsA("MeshPart") then
        meshes+=1
        object.CFrame=delta*object.CFrame
        object.Anchored=true object.CanCollide=false object.CanTouch=false object.CanQuery=false
        object.CastShadow=true
    elseif object:IsA("Model") then
        local ok,pivot=pcall(function() return object.WorldPivotData end)
        if ok and typeof(pivot)=="CFrame" then object.WorldPivotData=delta*pivot end
    end
end
assert(meshes==7,"expected seven booth meshes, got "..meshes)
booth.Name="FoundationIntakeBooth"
booth.WorldPivotData=destination
booth.Parent=nil

local market=rb.Instance.new("Model")
market.Name="Market"

local function marker(name,size,cf,collide,parent)
    local p=rb.Instance.new("Part")
    p.Name=name p.Size=size p.CFrame=cf
    p.Anchored=true p.Transparency=1 p.CastShadow=false
    p.CanTouch=false p.CanCollide=collide p.CanQuery=collide
    p.Parent=parent or market
    return p
end

-- Contract parts: the seller anchor keeps its old position; the header lives
-- inside the roof so the legacy neon caption does not cover the booth sign.
marker("Seller",Vector3.one,CFrame.new(60,12,16),false)
marker("Header",Vector3.one,CFrame.new(60,19.6,13),false)

local collision=rb.Instance.new("Folder")
collision.Name="Collision" collision.Parent=market
local function hull(name,x,y,z,w,h,d)
    return marker(name,Vector3.new(w,h,d),CFrame.new(x,y,z),true,collision)
end
hull("Foundation",60,6.5,13,18.5,1,9.1)
hull("FrontWall",60,6+2.66,17,16.4,3.37,.5)
hull("Counter",60,6+4.3,17.55,9.3,1.6,.6)
hull("LeftPier",53.55,6+6.29,17,3.5,10.62,.5)
hull("RightPier",65.75,6+6.29,17,4.9,10.62,.5)
hull("BackWall",60,6+6.29,9,16.4,10.62,.5)
hull("LeftWall",51.6,6+6.29,13,.5,10.62,8.4)
hull("RightWall",68.4,6+6.29,13,.5,10.62,8.4)
hull("Roof",60,6+12.7,13,19.3,1.6,10)

for _,x in {-3.2,3.2} do
    local fixture=marker("LightMount",Vector3.one,CFrame.new(60+x,6+9.4,16.4),false)
    local light=rb.Instance.new("PointLight")
    light.Parent=fixture
    light.Color=rb.Color3.fromRGB(205,222,238) light.Brightness=.9 light.Range=11
end

booth.Parent=market
local modelPath="assets/FoundationIntakeBooth/IntakeBooth.rbxm"
fs.writeFile(modelPath,rb.serializeModel({market}))

world.Market:Destroy()
market.Parent=world
assert(not place.Workspace:FindFirstChild("Scene"),"target place must not contain the staging Scene")
fs.writeFile("SCPPhoto_Cinematic.rbxl",rb.serializePlace(place))

local saved=rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local m=saved.Workspace.Patrol.Market
assert(m and m.Seller and m.Header and m.FoundationIntakeBooth)
assert(not saved.Workspace:FindFirstChild("Scene"))
print("Intake booth installed",destination.Position,"meshes",meshes)
