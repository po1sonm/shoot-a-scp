-- Run against the assembled Bio place, including the replicated client module.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local luau=require("@lune/luau")
local map=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local E=require("../src/Evasion")
local client=luau.load(map.ReplicatedStorage.Evasion.Source)()
local R=luau.load(map.ReplicatedStorage.Reptile.Source,{environment={CFrame=r.CFrame,Vector3=r.Vector3},injectGlobals=true})()
local gates={}
for _,p in map.Workspace.Patrol.Landscape:GetDescendants() do
    if p.Name=="Gate" and p:IsA("BasePart") and p.Parent.Name=="Portal" then
        local key=math.round(-p.CFrame.Z)*math.sign(p.CFrame.X)
        assert(not gates[key])
        gates[key]=p
    end
end
local s=map.ServerScriptService.Server.Source
local geometry=luau.load(s:sub(assert(s:find("local function geometry",1,true)),assert(s:find("local function place(t",1,true))-1).."return geometry",
    {environment={Vector3=r.Vector3,CFrame=r.CFrame},injectGlobals=true})()
local tested=0
for i=0,15 do
    local depth=27+54*i
    for _,side in {-1,1} do
        local a,b=gates[side*depth],gates[-side*depth]
        assert(a and b and a.CFrame.Z==b.CFrame.Z)
        local function anchor(g) return {Position=g.CFrame.Position,Size=g.Size} end
        for _,name in {"SCP-682","SCP-096","SCP-049","SCP-999","SCP-2295"} do
            local part=map.ReplicatedStorage.Specimens[name].PrimaryPart
            local long=name=="SCP-682" and R
            for _,size in {.85,1.30} do
                local scale=long and R.fieldScale(size) or size
                local mesh={CFrame=r.CFrame.identity,Size=part.Size*scale,Transparency=0,IsA=function() return true end}
                local pivot=part.PivotOffset.Rotation+part.PivotOffset.Position*scale
                local fake={GetPivot=function() return pivot end,GetDescendants=function() return {mesh,{Transparency=1,IsA=mesh.IsA}} end}
                local route,y=geometry(fake,side,side*math.pi/2,anchor(a),anchor(b))
                assert(math.abs(y-mesh.Size.Y/2)<.001)
                assert(route.X-(mesh.Size.Z/2+pivot.Z)>52.1 and route.Z-(mesh.Size.Z/2-pivot.Z)>52.1)
                for _,d in {10,16} do
                    local start,finish=E.schedule(100,d,route,long)
                    local function sample(t,lib)
                        return lib.route(t-start,d,side,depth,3,nil,route,long)
                    end
                    assert(math.abs(sample(101,E)-side*route.X)<.001)
                    assert(math.abs(sample(finish-.1,E)+side*route.Z)<.001)
                    local prev=route.X
                    for frame=0,math.ceil((finish-100)*30) do
                        local t=100+frame/30
                        local x,z=sample(t,E)
                        -- A newly connected client has only attributes and the server clock.
                        local cx,cz=sample(t,client)
                        assert(x==cx and z==cz)
                        assert(side*x<=prev+.001 and prev-side*x<.4)
                        prev=x*side
                        if math.abs(x)>=route.Y then
                            assert(z==-depth)
                            if t>=101 then
                                assert(client.opening(t,100,start,d,x*side>0,.72,math.abs(x),route.Y)==1)
                            end
                        end
                        if t>=start and t<=start+d then
                            local u,v=E.sample(t-start,d,side,depth,3)
                            if long then u,v=R.laneX(u,t-start,d,side),R.laneZ(v,side) end
                            assert(x==u and z==v)
                        end
                    end
                    tested+=1
                end
            end
        end
    end
end
local rolls={1,3,1.51,2.7}
local queue=E.queue(function(a,b) assert(a==1 and b==3) return table.remove(rolls,1) end)
local got={}
local function spawn(i) assert(not got[i]) got[i]=true end
for i=1,3 do queue.wait(i,10) end
queue.cancel(3) -- admin takes this lane
queue.tick(10.999,spawn) assert(not next(got))
queue.tick(11,spawn) assert(got[1] and not got[2])
queue.tick(13,spawn) assert(got[2] and not got[3])
queue.wait(3,14) -- captured replacement
queue.tick(16.69,spawn) assert(not got[3])
queue.tick(16.71,spawn) assert(got[3])
queue.tick(20,spawn)
local C=require("../src/Catalog")
local G=require("../src/Game")(C,math.random)
G.join(1)
G.live[1]={kind=1,depth=27,sector=1,start=20,expires=30}
assert(not G.track(1,"begin",1,19.99,1,true))
assert(not G.track(1,"begin",1,30,2,true))
assert(G.track(1,"begin",1,20,3,true))
print("PASS",tested,"directed gate/rig/scale/duration combinations, late replication, hidden targets and lane deadlines")