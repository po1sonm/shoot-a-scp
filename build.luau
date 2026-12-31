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
-- Slot 11 has its own skinned mesh and one distance-sampled Walk.
do
    local model=rb.deserializeModel(fs.readFile("assets/SCP-682/Specimen.rbxm"))[1]
    local clip=rb.deserializeModel(fs.readFile("assets/SCP-682/Walk.rbxm"))[1]
    assert(model.Name=="SCP-682" and model:GetAttribute("WalkRig")==model.Name and model.PrimaryPart.Root)
    assert(clip.Name=="Walk" and clip:IsA("KeyframeSequence") and #clip:GetChildren()==97)
    assert(not specimens:FindFirstChild(model.Name) and not dm.ReplicatedStorage.Reptile:FindFirstChild("Walk"))
    model.Parent=specimens
    clip.Parent=dm.ReplicatedStorage.Reptile
end
-- The low-tier models have their own final, locally validated prefabs.
for _,key in {"SCP-999","SCP-2295"} do
    if not specimens:FindFirstChild(key) then
        local model=rb.deserializeModel(fs.readFile("assets/"..key.."/Specimen.rbxm"))[1]
        assert(model.Name==key and model.PrimaryPart and model.PrimaryPart:IsA("MeshPart") and model.PrimaryPart:FindFirstChild("Root"))
        model:SetAttribute("WalkRig",key)
        model.Parent=specimens
    end
end
local env={Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum}
local world=luau.load(fs.readFile("src/World.luau"),{environment=env,injectGlobals=true})()(dm.Workspace,require("./src/Catalog"))
local shopPath="assets/FoundationCameraShop/Kiosk.rbxm"
if fs.isFile(shopPath) then
    local kiosk=rb.deserializeModel(fs.readFile(shopPath))[1]
    assert(kiosk.Name=="Kiosk" and kiosk:FindFirstChild("TerminalScreen") and kiosk:FindFirstChild("Shop"))
    world.Kiosk:Destroy()
    kiosk.Parent=world
end
local wheelPath="assets/RewardWheelTerminal/RewardWheelTerminal.rbxm"
if fs.isFile(wheelPath) then
    local old=dm.Workspace:FindFirstChild("RewardWheelTerminal")
    if old then old:Destroy() end
    local wheel=rb.deserializeModel(fs.readFile(wheelPath))[1]
    assert(wheel.Name=="RewardWheelTerminal" and wheel.InteractionAnchor.RewardWheelPrompt)
    wheel.Parent=dm.Workspace
end
require("./safe-zone-build")(world,rb,fs)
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
fs.writeFile("SCPPhoto_Cinematic.rbxl",rb.serializePlace(dm))
assert(rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl")).Workspace.Patrol.Pens.Pen6)
