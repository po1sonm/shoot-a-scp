local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local dm=rb.deserializePlace(fs.readFile("base.rbxl"))
local env={Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum}
local world=luau.load(fs.readFile("src/World.luau"),{environment=env,injectGlobals=true})()(dm.Workspace,require("./src/Catalog"))
assert(#world.Pens:GetChildren()==6)
print(#world:GetDescendants(),"instances")
local spawn=rb.Instance.new("SpawnLocation")
spawn.Anchored=true
spawn.Transparency=1
spawn.CanCollide=false
spawn.Duration=0
spawn.CFrame=rb.CFrame.new(0,7,25)
spawn.Parent=dm.Workspace
local light=dm:GetService("Lighting")
light.ClockTime=13
light.Ambient=rb.Color3.fromRGB(143,148,163)
light.ColorShift_Top=rb.Color3.fromRGB(255,248,233)
light.Brightness=1.85
light.OutdoorAmbient=rb.Color3.fromRGB(168,176,193)
fs.writeFile("SCPPhoto_Stage1.rbxl",rb.serializePlace(dm))
assert(rb.deserializePlace(fs.readFile("SCPPhoto_Stage1.rbxl")).Workspace.Patrol.Pens.Pen6)
