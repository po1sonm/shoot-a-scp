local r=require("@lune/roblox")
local fs=require("@lune/fs")
local args=require("@lune/process").args
local raw=fs.readFile(assert(args[1]))
local map=r.deserializePlace(raw)
local lab=require("./sector-three-build")(map.Workspace.Patrol.Landscape)
for _,n in {"Catalog","AnomalyService","AnomalyHUD","Game","PhotoQuality","Server","Wild","Evasion","Reptile","SectorDoors","Photo","SCPFontPreview"} do
    local o=assert(map:FindFirstChild(n,true))
    local path="src/"..n..(o:IsA("LocalScript") and ".client" or o:IsA("Script") and ".server" or "")..".luau"
    local code=fs.readFile(path)
    require("@lune/luau").compile(code)
    o.Source=code
end
fs.writeFile("assets/SectorThree/SectorThree.rbxm",r.serializeModel({lab}))
fs.writeFile("SCPPhoto_Cinematic.rbxl",r.serializePlace(map))