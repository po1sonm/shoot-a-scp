local r=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local map=r.deserializePlace(fs.readFile("SCPPhoto_SCP469_Flow.rbxl"))
local old=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local svc=map.ServerScriptService
assert(r.serializeModel({old.Workspace})==r.serializeModel({map.Workspace}))
for _,o in old:GetDescendants() do
    if o:IsA("LuaSourceContainer") and o.Name~="Game" and o.Name~="Server" then
        local list={}
        while o~=old do table.insert(list,1,o.Name) o=o.Parent end
        local a,b=old,map
        for _,k in list do a=a[k] b=b[k] end
        assert(a.Source==b.Source,table.concat(list,"."))
    end
end
local f=require("./Flight")
local c=require("./SCP469Config")
local C=require("../../src/Catalog")
local pack=map.ReplicatedStorage.SCP469
assert(pack.Plumage.Value==fs.readFile("assets/SCP-469/Flight.json"))
local data=serde.decode("json",pack.Plumage.Value)
for _,clip in {"HoverIdle","HoverMove"} do
    local frames=data.clips[clip]
    for _,side in {"L","R"} do
        for _,part in {"Wing1","Wing2","Wing3","Thigh","Shin"} do
            local name=part..side
            local moved=false
            for k,v in frames[1][name] do
                assert(math.abs(frames[#frames][name][k]-v)<.0001)
                for _,p in frames do if math.abs(p[name][k]-v)>.01 then moved=true end end
            end
            assert(moved,name)
        end
    end
end
for _,clip in {"Appear","Disappear"} do
    local prev=clip=="Appear" and 0 or 1
    for _,row in data.clips[clip] do
        local opacity=row.Veil[8]
        assert((opacity-prev)*(clip=="Appear" and 1 or -1)>=0)
        prev=opacity
    end
end
local gates={}
for _,p in map.Workspace.Patrol.Landscape:GetDescendants() do
    if p.Name=="Gate" and p:IsA("BasePart") and p.Parent.Name=="Portal" then
        gates[math.sign(p.CFrame.X)*math.round(-p.CFrame.Z)]={Position=p.CFrame.Position,Size=p.Size}
    end
end
local function compile(source,env) return luau.load(source,{environment=env,injectGlobals=true})() end
local gameNew=compile(svc.Game.Source,{require=function() return require("../../src/Pen") end})
local studio=true
local ready
local env={
    game={GetService=function() return {IsStudio=function() return studio end} end,ReplicatedStorage={WaitForChild=function() return {SCP469Config=c,Flight=f} end}},
    require=function(x) return x end,Vector3=r.Vector3,
    workspace={GetServerTimeNow=function() return 0 end},
    Random={new=function() return {NextNumber=function(_,a,b) assert(a==1 and b==3) return 1.65 end} end},
    Instance={new=function(cls)
        if cls=="RemoteEvent" then return {OnServerEvent={Connect=function(_,cb) ready=cb return {Disconnect=function() end} end}} end
        return r.Instance.new(cls)
    end}
}
local factory=compile(svc.AngelController.Source,env)
local world,targets=r.Instance.new("Folder"),r.Instance.new("Folder")
c.Enabled=false
assert(not factory(world,targets,gates,C) and not ready)
c.Enabled=true studio=false
assert(not factory(world,targets,gates,C) and not ready)
studio=true
for sector=1,4 do for route=1,4 do
    c.SectorId=sector c.Route=route
    local a=factory(world,targets,gates,C)
    local lane=(sector-1)*8+route*2-1
    for i=1,32 do assert(a.reserved(i)==(i==lane or i==lane+1)) end
    a.step(0) assert(#world:GetChildren()==0)
    ready() a.step(.8)
    local id=900000001
    assert(not a.target(id) and #targets:GetChildren()==0)
    local m=world:GetChildren()[1]
    assert(m:GetAttribute("Phase")=="Appearing" and m:GetAttribute("Depth")==27+54*(route-1)+216*(sector-1))
    a.step(2.21)
    local t=assert(a.target(id))
    assert(t.model==m and m.Parent==targets)
    local G=gameNew(C,math.random)
    local p=G.join(7)
    if sector==4 then assert(not G.track(7,"begin",id,3,1,true,t)) end
    p.xp=1e7
    local server=svc.Server.Source
    local source=server:sub(server:find("local function atDeck",1,true),server:find("local function validDrill",1,true)-1)
    local V=r.Vector3.new
    local occluded=false
    local check=compile(source.."return checkSample",{Vector3=r.Vector3,C=C,angel=a,
        visible=function() return not occluded end})
    local root={Position=V(0,11,4),Parent={FindFirstChild=function() return true end}}
    local function sight(now)
        a.step(now)
        local origin=V(0,14,math.min(6,43-t.depth))
        local ray={origin=origin,direction=(t.model.PrimaryPart.Position-origin).Unit}
        local valid=check(p,t,ray,root,now-.02,id,true)
        occluded=true
        assert(not check(p,t,ray,root,now,id,true))
        occluded=false
        ray.direction=V(-.8,0,-1).Unit
        assert(not check(p,t,ray,root,now,id,true))
        return valid
    end
    local before=serde.encode("json",p)
    assert(G.track(7,"begin",id,4,2,sight(4),t))
    local duration=C.cameras[1].focus
    for i=1,math.ceil(duration*10)-1 do assert(G.track(7,"hold",id,4+i/10,2,sight(4+i/10),t)) end
    local ok,_,item=G.track(7,"finish",id,4+duration,2,sight(4+duration),t)
    assert(ok and not item and before==serde.encode("json",p) and not G.pending[7])
    local now=4+duration
    assert(a.finish(id,now) and not a.finish(id,now) and not a.target(id))
    assert(m:GetAttribute("Phase")=="Disappearing" and m.Parent==world)
    a.step(now+1.39) assert(m.Parent==world)
    a.step(now+1.41) assert(not m.Parent)
    a.step(now+3) assert(#world:GetChildren()==0)
    a.step(now+3.1)
    local second=world:GetChildren()[1]
    assert(second:GetAttribute("Side")==-1)
    second:Destroy() a.step(now+3.2)
    assert(not a.target(id+1) and #world:GetChildren()==0)
end end
print("PASS: clean Workspace, outside Studio, disabled, 16 transfers, captures without profile change, interruption, reentry, motion and fades")
