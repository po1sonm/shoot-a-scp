local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local dm=rb.deserializePlace(fs.readFile("base.rbxl"))
-- The integration preview contains the exact imported, tested 16-bone prefab.
-- Reuse it for a clean Rojo build, preserving a locally imported override if present.
local specimens=dm.ReplicatedStorage.Specimens
if not specimens:FindFirstChild("SCP-049") then
    local preview=rb.deserializePlace(fs.readFile("assets/SCP-049/SCPPhoto-049-local.rbxl"))
    local model=assert(preview.ReplicatedStorage.Specimens:FindFirstChild("SCP-049"))
    assert(model:IsA("Model") and model.PrimaryPart and model.PrimaryPart:IsA("MeshPart"))
    local packaged=rb.serializeModel({model})
    local copy=rb.deserializeModel(packaged)[1]
    copy.Parent=specimens
    assert(rb.serializeModel({copy})==packaged)
end
if not specimens:FindFirstChild("SCP-096") then
    local shy=rb.deserializeModel(fs.readFile("assets/SCP-096/Specimen.rbxm"))[1]
    assert(shy.PrimaryPart and shy.PrimaryPart:FindFirstChild("Root"))
    shy:SetAttribute("WalkRig","SCP-096")
    shy.Parent=specimens
end
-- Optional local Studio fixture. No test assets or flag in a standard build.
local trio=require("@lune/process").args[1]=="trio"
if trio then
    for _,key in {"SCP-529","SCP-131-A","SCP-131-B"} do
        local dir=if key=="SCP-529" then "SCP-529" else "SCP-131"
        local path="assets/"..dir.."/"..key
        local model=rb.deserializeModel(fs.readFile(path..".rbxm"))[1]
        local clip=rb.deserializeModel(fs.readFile(path.."-Walk.rbxm"))[1]
        assert(model.Name==key and model.PrimaryPart.Root and model:GetAttribute("WalkRig")==key)
        assert(clip:IsA("KeyframeSequence") and clip.Loop and #clip:GetChildren()==121)
        assert(not specimens:FindFirstChild(key),"Duplicate rig: "..key)
        model:SetAttribute("SmallWalk",true)
        model.Parent=specimens
        clip.Name=key
        clip.Parent=dm.ReplicatedStorage.SmallRig
    end
    dm.ReplicatedStorage.Catalog:SetAttribute("TrioPreview",true)
end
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
local output=if trio then "SCPPhoto_Trio.rbxl" else "SCPPhoto_Cinematic.rbxl"
fs.writeFile(output,rb.serializePlace(dm))
assert(rb.deserializePlace(fs.readFile(output)).Workspace.Patrol.Pens.Pen6)
