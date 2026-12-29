local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local dm=rb.deserializePlace(fs.readFile("SCPPhoto_v3.rbxl"))
local function normalize(s)
    return (s:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$",""))
end
local scripts=0
for _,v in dm:GetDescendants() do
    if v:IsA("LuaSourceContainer") then
        local suffix=if v:IsA("LocalScript") then ".client" elseif v:IsA("Script") then ".server" else ""
        local path="src/"..v.Name..suffix..".luau"
        assert(normalize(v.Source)==normalize(fs.readFile(path)),path)
        assert(not v.Source:find("RaceProbe") and not v.Source:find("QA%-144"))
        scripts+=1
    end
end
local world=dm.Workspace.Patrol
assert(scripts==14,tostring(scripts))
assert(#world.Pens:GetChildren()==6)
assert(world.Landscape.Zone1 and world.Landscape.Zone2 and not world.Landscape:FindFirstChild("Zone3"))
assert(world.Landscape.Launch.CFrame.Position.Y>7)
assert(dm.ServerScriptService.Lease and dm.ReplicatedStorage.Staff)
print("Verified",scripts,"embedded sources, six pens, two zones, no QA probes")

