-- Build this review branch against the actual team place, including the saved
-- editor camera, hand-finished sector props and unmodified script byte strings.
-- Run at repo root with an unmodified main place and a separate output path.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local args=require("@lune/process").args
local input,output=args[1],args[2]
assert(input and output and input~=output,"expected main place and different review path")
local original=fs.readFile(input)
local base=rb.deserializePlace(original)
local dm=rb.deserializePlace(original)
local r=dm.ReplicatedStorage
assert(not r:FindFirstChild("MetallicFrame"),"expected the unpatched main place")
local function norm(s)
    return (s:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$",""))
end
local allowed={}
local modules={"CaptureAnomaly","CaptureAudio","CaptureFrame","CaptureRig","CaptureStages",
    "CaptureTiming","CaptureUI","Develop","MetallicFrame"}
for _,name in modules do
    local source=fs.readFile("src/"..name..".luau")
    local mod=r:FindFirstChild(name)
    if name=="MetallicFrame" then
        mod=rb.Instance.new("ModuleScript")
        mod.Name=name
        mod.Parent=r
    end
    assert(mod and mod:IsA("ModuleScript"),name)
    mod.Source=source
    allowed[name]=true
end
local bytes=rb.serializePlace(dm)
local result=rb.deserializePlace(bytes)
assert(#result:GetDescendants()==#base:GetDescendants()+1)
local count=0
for _,v in result:GetDescendants() do
    if v:IsA("LuaSourceContainer") then
        local suffix=if v:IsA("LocalScript") then ".client" elseif v:IsA("Script") then ".server" else ""
        local path="src/"..v.Name..suffix..".luau"
        if norm(v.Source)~=norm(fs.readFile(path)) then
            -- The upstream place can trail the admin source. Do not silently
            -- publish a permissions change as part of a cinematic review.
            assert(v.Name=="AdminCore" and v.Source==base:FindFirstChild(v.Name,true).Source,
                path.." differs from the current checkout")
            warn(path.." already differs in the input place. Preserved byte-for-byte.")
        end
        count+=1
    end
end
local function equal(a,b)
    return rb.serializeModel({a})==rb.serializeModel({b})
end
for _,key in {"Workspace","Lighting","StarterPlayer","ServerScriptService","StarterGui"} do
    local old=base:FindFirstChild(key)
    if old then assert(equal(old,result:FindFirstChild(key)),key.." changed") end
end
for _,v in base.ReplicatedStorage:GetChildren() do
    if not allowed[v.Name] then
        assert(equal(v,result.ReplicatedStorage:FindFirstChild(v.Name)),v.Name.." changed")
    end
end
fs.writeFile(output,bytes)
print("PASS: preserved team place, checked",count,"scripts, updated",#modules,"client modules")
