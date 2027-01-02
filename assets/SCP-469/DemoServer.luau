return function(world,targets,gates,C)
    local run=game:GetService("RunService")
    local pack=game.ReplicatedStorage:WaitForChild("SCP469")
    local c=require(pack.SCP469Config)
    local f=require(pack.Flight)
    local lane,other=f.reservation(c,run:IsStudio(),C.sectors)
    if not lane then return end
    local depth,east,west,y=f.geometry(c,gates,C.length)
    local rng=Random.new()
    local nextAt=math.huge
    local ready=Instance.new("RemoteEvent")
    ready.Name="Ready"
    local connection
    connection=ready.OnServerEvent:Connect(function()
        if nextAt~=math.huge then return end
        connection:Disconnect()
        nextAt=workspace:GetServerTimeNow()+.8
    end)
    ready.Parent=pack
    local side,cycle=-1,0
    local t
    local self={}
    function self.reserved(n) return n==lane or n==other end
    function self.target(id)
        return t and t.phase=="Active" and t.id==id and t or nil
    end
    local function point(now)
        local x=f.sample(now,t.start,t.duration,t.a,t.b,c)
        return Vector3.new(x,y+9.4*c.ModelScale,-depth)
    end
    function self.delta(stamp,origin) return point(stamp)-origin end
    local function spawn(now)
        cycle+=1 side=-side
        local m=Instance.new("Model")
        local p=Instance.new("Part")
        p.Anchored=true p.Transparency=1 p.CanCollide=false p.CanTouch=false p.CanQuery=false
        p.Name="Root" p.Size=Vector3.new(4.5,9,3.8)*c.ModelScale p.Parent=m m.PrimaryPart=p
        local a=(side==1 and east or west)-side*c.SpawnOffset
        local b=(side==1 and west or east)+side*c.DespawnOffset
        local start=now+c.AppearDuration
        t={model=m,angel=true,id=900000000+cycle,sector=c.SectorId,depth=depth,start=start,
            expires=start+c.ActiveDuration,cleanup=start+c.ActiveDuration+c.DisappearDuration,
            a=a,b=b,duration=c.ActiveDuration,side=side,phase="Appearing"}
        m.Name=tostring(t.id)
        for k,v in {Angel=true,Start=start,Duration=t.duration,Side=side,Depth=depth,
            A=a,B=b,Altitude=y,Phase=t.phase,Exit=t.expires} do m:SetAttribute(k,v) end
        p.Position=point(now)
        m.Parent=world
    end
    local function cleanup(now)
        t.model:Destroy()
        t=nil
        nextAt=now+rng:NextNumber(c.IntervalMin,c.IntervalMax)
    end
    function self.finish(id,now)
        if not self.target(id) or now>=t.expires then return false end
        t.expires=now t.cleanup=now+c.DisappearDuration
        t.phase="Disappearing"
        t.model:SetAttribute("Exit",now)
        t.model:SetAttribute("Phase",t.phase)
        t.model.Parent=world
        return true
    end
    function self.step(now)
        if not t then if now>=nextAt then spawn(now) end return end
        if not t.model.Parent or not t.model.PrimaryPart then cleanup(now) return end
        local phase=f.phase(t,now)
        if phase=="Cleanup" then cleanup(now) return end
        t.model.PrimaryPart.Position=point(now)
        if phase~=t.phase then
            t.phase=phase t.model:SetAttribute("Phase",phase)
            t.model.Parent=phase=="Active" and targets or world
        end
    end
    return self
end