-- Build an opt-in Studio playtest from the team's current map. Never overwrite the canonical place.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local process=require("@lune/process")
local output=process.args[1] or "SCPPhoto-682-Zone1.rbxl"
assert(output:match("SCPPhoto%-682%-Zone1[%w%-]*%.rbxl$"),"use a separate preview name")
local dm=rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local r=dm.ReplicatedStorage
local function sync(obj,path)
    local source=fs.readFile("src/"..path..".luau")
    compiler.compile(source)
    obj.Source=source
end
for _,name in {"Catalog","Pen","Sight","Wild","CaptureRig","Kit"} do sync(r[name],name) end
sync(dm.ServerScriptService.Server,"Server.server")
sync(dm.ServerScriptService.PenService,"PenService")
local module=rb.Instance.new("ModuleScript")
module.Name="Reptile"
sync(module,"Reptile")
local function asset(name)
    local objects=rb.deserializeModel(fs.readFile("assets/SCP-682/"..name..".rbxm"))
    assert(#objects==1)
    for _,obj in objects[1]:GetDescendants() do assert(not obj:IsA("LuaSourceContainer")) end
    return objects[1]
end
local clip=asset("Walk")
assert(clip.Name=="Walk" and clip:IsA("KeyframeSequence") and #clip:GetChildren()==97)
clip.Parent=module
module.Parent=r
local m=asset("Specimen")
assert(m.Name=="SCP-682" and m.PrimaryPart.Root and m:GetAttribute("WalkRig")==m.Name)
assert(not r.Specimens:FindFirstChild(m.Name) and m.PrimaryPart.TextureID~="")
m.Parent=r.Specimens
r:SetAttribute("Preview682",true)
local bytes=rb.serializePlace(dm)
local test=rb.deserializePlace(bytes)
assert(test.Workspace.Patrol.Pens.Pen6 and test.ReplicatedStorage.Specimens["SCP-682"].Core.Root)
assert(test.ReplicatedStorage:GetAttribute("Preview682"))
local count=0
for _,s in test:GetDescendants() do
    if not s:IsA("LuaSourceContainer") then continue end
    local suffix=if s:IsA("LocalScript") then ".client" elseif s:IsA("Script") then ".server" else ""
    local file="src/"..s.Name..suffix..".luau"
    local function normal(x) return (x:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$","")) end
    assert(normal(s.Source)==normal(fs.readFile(file)),file)
    compiler.compile(s.Source)
    count+=1
end
fs.writeFile(output,bytes)
print(output,count,"sources match disk",m.PrimaryPart.Size,m.PrimaryPart.MeshId,m.PrimaryPart.TextureID)
