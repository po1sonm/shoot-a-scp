local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=require("@lune/process").args[1] or "SCPPhoto_Stage1.rbxl"
local dm=rb.deserializePlace(fs.readFile(place))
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
assert(scripts==21,tostring(scripts))
assert(#world.Pens:GetChildren()==6)
assert(world.Landscape.Zone1 and world.Landscape.Zone2 and not world.Landscape:FindFirstChild("Zone3"))
assert(world.Landscape.Launch.CFrame.Position.Y>7)
assert(dm.ServerScriptService.Lease and dm.ReplicatedStorage.Staff)
for _,k in {world.Market,world.Kiosk} do
    local roofs=0
    for _,v in k:GetChildren() do
        if v.Name=="Awning" then roofs+=1 assert(v.CanCollide) end
        if v.Name=="BackWall" or v.Name=="SideWall" then assert(v.CanCollide) end
    end
    assert(roofs==9)
end
print("Verified",scripts,"embedded sources, six pens, two zones, no QA probes")
