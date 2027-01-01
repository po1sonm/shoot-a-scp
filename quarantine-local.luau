-- Input is the Studio-saved main place, before installation.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local map=r.deserializePlace(fs.readFile(assert(require("@lune/process").args[1],"expected Bio place path")))
local sector=require("./sector-four-build")(map.Workspace.Patrol.Landscape)
local count=0
for _,o in map:GetDescendants() do
    if not o:IsA("LuaSourceContainer") then continue end
    local suffix=o:IsA("LocalScript") and ".client" or o:IsA("Script") and ".server" or ""
    local code=fs.readFile("src/"..o.Name..suffix..".luau")
    local function norm(s) return (s:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$","")) end
    if norm(code)~=norm(o.Source) then
        assert(o.Name=="Catalog" or o.Name=="SectorDoors" or o.Name=="SCPFontPreview",o:GetFullName())
        require("@lune/luau").compile(code)
        o.Source=code
    end
    count+=1
end
print("Sources checked",count)
fs.writeFile("assets/SectorFour/SectorFour.rbxm",r.serializeModel({sector}))
fs.writeFile("SCPPhoto_Cinematic.rbxl",r.serializePlace(map))