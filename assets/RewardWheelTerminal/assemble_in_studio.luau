-- Studio Edit, with the imported terminal model selected. Default is review only.
local candidate = CFrame.new(-28, 6, 25) * CFrame.Angles(0, math.rad(90), 0)
local model = game:GetService("Selection"):Get()[1]
assert(model and model:IsA("Model") and model:IsDescendantOf(workspace), "Select the imported model")
assert(not model:FindFirstChild("InteractionAnchor"), "The model already has an interaction anchor")
local names = {Base=true,Housing=true,Rotor=true,Pointer=true,Lights=true}
local parts = {}
for _,obj in model:GetDescendants() do
    if obj:IsA("MeshPart") then
        local name = if names[obj.Name] then obj.Name else obj.Parent.Name:gsub("_Node$", "")
        assert(names[name] and not parts[name], "Import with one MeshPart per named object: "..obj:GetFullName())
        parts[name]=obj
    end
end
for name in names do assert(parts[name], "Missing mesh: "..name) end

local _,size = model:GetBoundingBox()
assert(size.X>0 and size.Y>0 and size.Z>0)
model:ScaleTo(model:GetScale()*10.5/size.Y)
local bounds,scaled = model:GetBoundingBox()
assert(math.abs(scaled.X-7.14)<.3 and math.abs(scaled.Z-4.62)<.3, "Unexpected import axes or scale")
model.PrimaryPart=nil
model.WorldPivot=bounds*CFrame.new(0,-scaled.Y/2,0)
model:PivotTo(candidate)
model.Name="RewardWheelTerminal"

for name,part in parts do
    part.Name=name
    part.Anchored=true
    part.CanCollide=false
    part.CanTouch=false
    part.CanQuery=false
end
parts.Rotor.PivotOffset=parts.Rotor.CFrame:ToObjectSpace(candidate*CFrame.new(0,6.93,.46))
parts.Lights.Material=Enum.Material.Neon
parts.Lights.Color=Color3.fromRGB(100,239,222)

local function proxy(name,offset,size,collision)
    local part=Instance.new("Part")
    part.Name=name
    part.Size=size
    part.CFrame=candidate*CFrame.new(offset)
    part.Anchored=true
    part.Transparency=1
    part.CanCollide=collision
    part.CanTouch=false
    part.CanQuery=false
    part.Parent=model
    return part
end

proxy("BaseCollision",Vector3.new(0,.35,0),Vector3.new(6.28,.70,4.40),true)
proxy("StandCollision",Vector3.new(0,2.50,-.08),Vector3.new(3.21,3.62,2.67),true)
-- Thin vertical slab behind the rotating parts blocks entry from the rear.
proxy("HousingCollision",Vector3.new(0,5.90,-.76),Vector3.new(4.05,3.30,1.22),true)
local anchor=proxy("InteractionAnchor",Vector3.new(0,2.15,1.92),Vector3.new(.2,.2,.2),false)
local prompt=Instance.new("ProximityPrompt")
prompt.Name="RewardWheelPrompt"
prompt.ActionText="Открыть награды"
prompt.ObjectText="Колесо аномалий"
prompt.MaxActivationDistance=8
prompt.KeyboardKeyCode=Enum.KeyCode.E
prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
prompt.RequiresLineOfSight=true
prompt.Parent=anchor

local light=Instance.new("PointLight")
light.Name="IdleGlow"
light.Color=Color3.fromRGB(88,224,205)
light.Brightness=.18
light.Range=7
light.Shadows=false
light.Parent=anchor
game:GetService("CollectionService"):AddTag(light,"RewardWheelIdle")

local rotorPivot=parts.Rotor:GetPivot()
local pointerPivot=parts.Pointer:GetPivot()
parts.Rotor:PivotTo(rotorPivot*CFrame.Angles(0,0,math.pi/2))
assert((parts.Rotor:GetPivot().Position-rotorPivot.Position).Magnitude<.001)
assert(parts.Pointer:GetPivot()==pointerPivot)
parts.Rotor:PivotTo(rotorPivot)
print("RT-08 ready for review",scaled,model:GetPivot().Position)
