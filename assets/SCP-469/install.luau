-- Only modify copies in memory. Never write the source place.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local qa=require("@lune/process").args[1]=="review"
local dir="assets/SCP-469/"
local map=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local function read(n) return (fs.readFile(dir..n):gsub("\r","")) end
local function new(cls,name,parent,src)
    local o=r.Instance.new(cls) o.Name=name
    if src then compiler.compile(src) o.Source=src end
    o.Parent=parent return o
end
local pack=new("Folder","SCP469",map.ReplicatedStorage)
local config=read("SCP469Config.luau")
if qa then config=config:gsub("AutoObserve=false","AutoObserve=true") end
new("ModuleScript","SCP469Config",pack,config)
new("ModuleScript","Flight",pack,read("Flight.luau"))
new("StringValue","Plumage",pack).Value=read("Flight.json")
local svc=map.ServerScriptService
local server=read("DemoServer.luau")
if qa then
    server=server:gsub("m.Parent=world\n    end",[[m.Parent=world
        print("ANGEL born",cycle,side,now,a,b)
    end]],1):gsub("t.phase=phase t.model",[[print("ANGEL phase",cycle,phase,now)
            t.phase=phase t.model]]):gsub("t.model:Destroy%(%)",[[print("ANGEL clean",cycle,now)
        t.model:Destroy()]])
end
new("ModuleScript","AngelController",svc,server)
local client=read("Demo.client.luau")
if qa then
    client=client:gsub("actor.Parent=workspace",[[actor.Parent=workspace
    if not actor:GetAttribute(m:GetAttribute("Phase")) then
        local cf,size=actor:GetBoundingBox()
        print("ANGEL client",m.Name,m:GetAttribute("Phase"),x,progress,#quills,size)
        actor:SetAttribute(m:GetAttribute("Phase"),true)
    end
    for _,gui in game.Players.LocalPlayer.PlayerGui:GetChildren() do if gui:IsA("ScreenGui") then gui.Enabled=false end end]])
end
new("LocalScript","AngelView",map.StarterPlayer.StarterPlayerScripts,client)
local function replace(s,a,b)
    local i,j=s:find(a,1,true) assert(i,a)
    return s:sub(1,i-1)..b..s:sub(j+1)
end
local s=svc.Server.Source:gsub("\r","")
s=replace(s,"local function spawnTarget(lane,forcedKind)",[[local angel=require(script.Parent.AngelController)(world,targets,gates,C)
local function spawnTarget(lane,forcedKind)
    if angel and angel.reserved(lane) then return end]])
s=replace(s,"do pending.wait(i,workspace:GetServerTimeNow()) end","do if not angel or not angel.reserved(i) then pending.wait(i,workspace:GetServerTimeNow()) end end")
s=replace(s,"local lane=(species.zone-1)*8+1","local lane=(species.zone-1)*8+1\n        if angel and angel.reserved(lane) then lane+=2 end")
s=replace(s,"pending.tick(workspace:GetServerTimeNow(),spawnTarget)","pending.tick(workspace:GetServerTimeNow(),spawnTarget)\n    if angel then angel.step(workspace:GetServerTimeNow()) end")
s=replace(s,"local t=G.live[id]","local demo=angel and angel.target(id)\n        local t=demo or G.live[id]")
s=replace(s,"local part=t.model.PrimaryPart\n    local is682",[[local part=t.model.PrimaryPart
    if t.angel then
        local delta=part.Position-o
        local view=angel.delta(stamp,o)
        local slack=finish and 0 or C.optics.sampleSlack
        return (inFrame(delta,d,slack) or inFrame(view,d,slack)) and visible(o,delta) and (not finish or visible(o,view))
    end
    local is682]])
s=replace(s,"G.track(uid,op,id,now,aim.token,valid)",[[G.track(uid,op,id,now,aim.token,valid,demo)
        if demo then
            if ok and op=="finish" and angel.finish(id,now) then
                event:FireClient(pl,"miss","SCP-469  /  Тестовый снимок без награды",aim.token)
            elseif not ok then event:FireClient(pl,"miss",msg,aim.token) end
            return
        end]])
s=replace(s,"not G.live[f.id] or now>=G.live[f.id].expires","(not angel or not angel.target(f.id)) and (not G.live[f.id] or now>=G.live[f.id].expires)")
compiler.compile(s) svc.Server.Source=s
local g=svc.Game.Source:gsub("\r","")
g=replace(g,"function G.track(uid,op,id,now,token,valid)","function G.track(uid,op,id,now,token,valid,demo)")
g=replace(g,"local t=G.live[id]","local t=demo or G.live[id]")
g=replace(g,"or C.species[t.kind].zone>C.zone(p)","or (not demo and C.species[t.kind].zone>C.zone(p))")
g=replace(g,'return G.act(uid,"photo",id,now,proof)','if demo then return true end\n        return G.act(uid,"photo",id,now,proof)')
compiler.compile(g) svc.Game.Source=g
local output=qa and "../AngelQA/FlowReview.rbxl" or "SCPPhoto_SCP469_Flow.rbxl"
if not qa then fs.writeFile(dir.."SCP469.rbxm",r.serializeModel({pack})) end
fs.writeFile(output,r.serializePlace(map))
print(output)
