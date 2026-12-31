-- Run from the repository root with an imported Studio copy as the first argument.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local process=require("@lune/process")
local luau=require("@lune/luau")
local Vector3,CFrame=rb.Vector3,rb.CFrame
local imported,base,output=table.unpack(process.args)
assert(imported and base and output,"Provide the Studio import, base place and output place. Use distinct paths.")
assert(base~=output and imported~=output)
local staging=rb.deserializePlace(fs.readFile(imported))
local place=rb.deserializePlace(fs.readFile(base))
local world=place.Workspace.Patrol
assert(not world.Kiosk:FindFirstChild("TerminalScreen"),"Use a base place before the kiosk replacement.")
local oldShop=world.Kiosk.Shop.CFrame.Position

local kiosk=assert(staging.Workspace:FindFirstChild("Scene"))
kiosk.Name="Kiosk"
local visual=assert(kiosk:FindFirstChild("FoundationCameraShop"))
local platform=visual.PlinthAndSteps.PlinthAndStepsGeometry
local screenGeometry=visual.Monitor.MonitorScreen.MonitorScreenGeometry
local origin=Vector3.new(platform.CFrame.X,platform.CFrame.Y-platform.Size.Y/2,platform.CFrame.Z+.5)
local destination=CFrame.new(oldShop.X,6,oldShop.Z-3)
local delta=destination*CFrame.Angles(0,math.pi,0)*CFrame.new(-origin)
local meshes=0
for _,object in kiosk:GetDescendants() do
    if object:IsA("MeshPart") then
        meshes+=1
        object.CFrame=delta*object.CFrame
        object.Anchored=true object.CanCollide=false object.CanTouch=false object.CanQuery=false
    elseif object:IsA("Model") then
        local ok,pivot=pcall(function() return object.WorldPivotData end)
        if ok and typeof(pivot)=="CFrame" then object.WorldPivotData=delta*pivot end
    end
end
assert(meshes==13)
kiosk.WorldPivotData=destination
local trim=visual.Lights.LightsGeometry
trim.Material=rb.Enum.Material.Neon trim.Color=rb.Color3.fromRGB(117,239,222)

local function marker(name,size,cf,collide,parent)
    local p=rb.Instance.new("Part")
    p.Name=name p.Size=size p.CFrame=cf
    p.Anchored=true p.Transparency=1 p.CastShadow=false
    p.CanTouch=false p.CanCollide=collide p.CanQuery=collide
    p.Parent=parent or kiosk
    return p
end
local center=screenGeometry.CFrame.Position
local angle=math.rad(18)
local normal=Vector3.new(0,math.sin(angle),math.cos(angle))
local screen=marker("TerminalScreen",Vector3.new(2.1,1.3,.02),
    CFrame.lookAt(center+normal*.02,center+normal),false)
marker("Shop",Vector3.one,CFrame.new((center.X+oldShop.X)/2,9,center.Z+3.1),false)

local collision=rb.Instance.new("Folder")
collision.Parent=kiosk
collision.Name="Collision"
local function hull(name,x,y,z,w,h,d)
    return marker(name,Vector3.new(w,h,d),destination*CFrame.new(x,y,z),true,collision)
end
hull("Foundation",0,.55,-.2,18.3,1.1,8.05)
hull("LowerStep",0,.16,5.36,13.3,.32,1.22)
hull("MiddleStep",0,.44,4.9,13.3,.88,1.32)
hull("UpperStep",0,.73,4.39,13.3,1.46,1.37)
hull("Counter",0,2.4,2.55,14.7,4.8,1.65)
hull("BackWall",0,5.8,-4.55,16.3,10.6,.5)
hull("LeftWall",-8.05,5.8,-.4,1,10.6,8.36)
hull("RightWall",8.05,5.8,-.4,1,10.6,8.36)
hull("Roof",0,12.33,0,18.3,.5,9.3)

for _,x in {-4,4} do
    local fixture=marker("LightMount",Vector3.one,destination*CFrame.new(x,11.55,2),false)
    local light=rb.Instance.new("PointLight")
    light.Parent=fixture
    light.Color=rb.Color3.fromRGB(117,239,222) light.Brightness=.8 light.Range=9
end

local catalog={
    {place.ReplicatedStorage,"CameraTerminal","src/CameraTerminal.luau"},
    {place.ReplicatedStorage,"CameraStrip","src/CameraStrip.luau"},
    {place.ReplicatedStorage,"Staff","src/Staff.luau"},
    {place.StarterPlayer.StarterPlayerScripts,"Photo","src/Photo.client.luau"},
    {place.ServerScriptService,"Server","src/Server.server.luau"},
}
for _,entry in catalog do
    local parent,name,path=table.unpack(entry)
    local source=fs.readFile(path)
    luau.compile(source)
    local existing=parent:FindFirstChild(name)
    if not existing then
        existing=rb.Instance.new("ModuleScript")
        existing.Name=name existing.Parent=parent
    end
    existing.Source=source
end
local modelPath="assets/FoundationCameraShop/Kiosk.rbxm"
require("./palette")(kiosk)
fs.writeFile(modelPath,rb.serializeModel({kiosk}))
world.Kiosk:Destroy()
kiosk.Parent=world
fs.writeFile(output,rb.serializePlace(place))

local saved=rb.deserializePlace(fs.readFile(output))
assert(saved.Workspace.Patrol.Kiosk.TerminalScreen.CFrame.LookVector.Z>.94)
assert(saved.Workspace:FindFirstChild("RewardWheelTerminal",true))
assert(not saved.Workspace:FindFirstChild("Scene"))
assert(#saved.Workspace.Patrol.Kiosk.Collision:GetChildren()==9)
print("Kiosk installed",destination.Position,"Monitor",screen.CFrame.Position,"Interaction",kiosk.Shop.CFrame.Position)
