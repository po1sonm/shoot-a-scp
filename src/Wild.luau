return function(K,C,profile,aiming)
    local run=game:GetService("RunService")
    local tween=game:GetService("TweenService")
    local targets=workspace:WaitForChild("Patrol"):WaitForChild("Targets")
    local transit=targets.Parent:WaitForChild("Transit")
    local zone=C.zones[2]
    local H=Color3.fromHex
    local models={}
    local Evasion=require(game:GetService("ReplicatedStorage"):WaitForChild("Evasion"))
    local bindShy=require(game:GetService("ReplicatedStorage"):WaitForChild("Walk096"))
    local bindWalk=require(game:GetService("ReplicatedStorage"):WaitForChild("Walk049"))
    local bindSmall=require(game:GetService("ReplicatedStorage"):WaitForChild("WalkSmall"))
    local reptile=require(game.ReplicatedStorage.Reptile)
    local curtains={}
    local function mist(y,z,size)
        local b=Instance.new("Part")
        b.Name="Haze" b.Color=H(zone[3]) b.Material=Enum.Material.SmoothPlastic
        b.Anchored=true b.CanCollide=false b.CanQuery=false b.CanTouch=false b.CastShadow=false
        b.Size=size b.Position=Vector3.new(0,y,-z) b.Transparency=1 b.Parent=workspace
        return b
    end
    for id=2,#C.sectors do
        for i=1,5 do
            local curtain=mist(14,(id-1)*C.length+i*7,Vector3.new(96,29,.05))
            curtain.Color=H(C.sectors[id][3])
            curtains[curtain]=id
        end
    end
    local open=1
    local function mask(m,v)
        for _,part in m:GetDescendants() do
            if part:IsA("BasePart") then
                if v==1 then part.LocalTransparencyModifier=1
                else tween:Create(part,TweenInfo.new(.65),{LocalTransparencyModifier=0}):Play() end
            end
        end
    end
    -- The model and its bones/attributes need not replicate in the same frame.
    local function tryWildWalk(m,d,now)
        if d.walk or not m:GetAttribute("Walk049") or (d.walkRetry and now<d.walkRetry) then return end
        d.walkRetry=now+.25
        local start,duration,side=m:GetAttribute("Start"),m:GetAttribute("Duration"),m:GetAttribute("Side")
        if type(start)~="number" or type(duration)~="number" or duration<=0 or (side~=1 and side~=-1) then return end
        local rig=m:GetAttribute("WalkRig")
        local sample,speed
        if rig=="SCP-999" or rig=="SCP-2295" then
            local step
            sample,step,speed=bindSmall(m)
        elseif rig=="SCP-682" then
            sample=reptile.bind(m)
            d.reptile=true
        elseif rig=="SCP-096" then sample=bindShy(m)
        elseif rig=="SCP-049" then sample=bindWalk(m)
        else return end
        if not sample then return end
        d.walk=sample d.start=start d.duration=duration d.side=side
        -- Small idle-friendly creatures retain a bounded natural Walk cadence on fast lanes.
        d.maxStride=if speed then speed*1.25 else 1.55*92/duration
    end
    local function add(m)
        if not m.PrimaryPart or models[m] then return end
        local depth=m:GetAttribute("Depth")
        local tone=m:GetAttribute("Tone")
        if not depth or not tone or not m:GetAttribute("Route") or not m:GetAttribute("Floor")
            or not m:GetAttribute("Start") or not m:GetAttribute("Duration") or not m:GetAttribute("Side") then return end
        local dark=depth>C.length*open
        local tag=Instance.new("BillboardGui")
        tag.Name="Unknown" tag.Size=UDim2.fromOffset(148,44)
        tag.StudsOffsetWorldSpace=Vector3.new(0,4.3,0)
        tag.MaxDistance=106 tag.Parent=m.PrimaryPart
        tag.Enabled=false
        local d={label=tag,depth=depth,tone=tone,start=m:GetAttribute("Start"),duration=m:GetAttribute("Duration"),side=m:GetAttribute("Side")}
        tryWildWalk(m,d,os.clock())
        models[m]=d
        for j,txt in {C.showWildRarity and C.rarity[tone][1] or "???","$???/s"} do
            local l=K.label(tag,0,(j-1)*21,148,22,txt,j==1 and 17 or 15,C.rarity[tone][2])
            if j==1 then d.rarity=l else d.value=l end
            if tone==7 then l.UIStroke.Color=H("DBBDFF") end
            if tone==8 then
                l.TextColor3=Color3.new(1,1,1)
                local g=Instance.new("UIGradient",l)
                g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,H("FF87FA")),ColorSequenceKeypoint.new(.5,H("77FEFF")),ColorSequenceKeypoint.new(1,H("FFE676"))})
                tween:Create(g,TweenInfo.new(1.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Rotation=210}):Play()
            end
        end
        if dark then
            mask(m,1)
            d.blur=mist(3,depth,Vector3.new(5,5,4))
            d.blur.Shape=Enum.PartType.Ball d.blur.Color=H("9A6037") d.blur.Transparency=1
        end
    end
    for _,folder in {targets,transit} do
        folder.ChildAdded:Connect(add)
        folder.ChildRemoved:Connect(function(m)
            task.defer(function()
                if m.Parent==targets or m.Parent==transit then return end
                local d=models[m]
                if d then
                    if d.blur then d.blur:Destroy() end
                    d.label:Destroy()
                    models[m]=nil
                end
            end)
        end)
    end
    local function gate(unlocked)
        open=unlocked
        for b,id in curtains do
            tween:Create(b,TweenInfo.new(.8),{Transparency=id<=open and 1 or 1-C.sectors[id].haze*.64}):Play()
        end
        for m,d in models do
            if d.depth<=C.length then continue end
            if d.blur then d.blur:Destroy() end
            d.label:Destroy() models[m]=nil
            if d.depth<=open*C.length then mask(m,0) end
        end
    end
    gate(1)
    local Pen=require(game.ReplicatedStorage.Pen)
    local pets={}
    local pens=workspace.Patrol.Pens
    local http=game:GetService("HttpService")
    local function watch(m)
        if m:IsA("Model") and m:GetAttribute("PetId") then pets[m]={retry=0} end
    end
    pens.DescendantAdded:Connect(watch)
    pens.DescendantRemoving:Connect(function(m) pets[m]=nil end)
    for _,m in pens:GetDescendants() do watch(m) end
    local function walk(m,d,now,viewer)
        local origin=m:GetAttribute("PenOrigin")
        if not origin or not m.PrimaryPart or (origin.Position-viewer).Magnitude>125 then return end
        local raw=m:GetAttribute("PenRoute")
        if not raw then return end
        if raw~=d.raw then d.route=http:JSONDecode(raw) d.raw=raw d.rest=false end
        local factory=m:FindFirstChild("PenWalk")
        local bind=if factory and factory:IsA("ModuleScript") then require(factory)
            elseif m:GetAttribute("WalkRig")=="SCP-682" then reptile.bind
            elseif m:GetAttribute("WalkRig")=="SCP-999" or m:GetAttribute("WalkRig")=="SCP-2295" then bindSmall
            elseif m:GetAttribute("WalkRig")=="SCP-096" then bindShy elseif m.Name=="SCP-049" or m:GetAttribute("WalkRig")=="SCP-049" then bindWalk else nil
        if bind and not d.sample and now>=d.retry then
            local sample,_,_,_,turn=bind(m)
            d.sample,d.turn,d.retry=sample,turn,now+.25
            d.rest=false
        end
        if d.rest then return end
        local a=d.route
        local x,z,yaw,phase,u=Pen.sample(a,now)
        m:PivotTo(origin*CFrame.new(x,0,z)*CFrame.Angles(0,yaw,0))
        if u and d.turn then d.turn(phase,u,a.delta,a.pairs)
        elseif d.sample then d.sample(phase) end
        d.rest=now>=a.at+a.turn+a.duration
    end
    run.PreRender:Connect(function(dt)
        local viewer=workspace.CurrentCamera.CFrame.Position
        local now=workspace:GetServerTimeNow()
        for m,d in pets do walk(m,d,now,viewer) end
        for m,d in models do
            if not m.PrimaryPart then continue end
            local move=m:GetAttribute("Dodge")
            if d.start and d.duration and d.side then
                local age=now-d.start
                local active=m.Parent==targets and age>=0 and age<d.duration
                if active~=d.active then
                    d.active=active
                    d.label.Enabled=active and not d.blur
                    if d.blur then d.blur.Transparency=active and .56 or 1 end
                end
                local long=m:GetAttribute("WalkRig")=="SCP-682"
                local x,z,turn,tuck=Evasion.route(age,d.duration,d.side,d.depth,d.tone,move,m:GetAttribute("Route"),long and reptile)
                local rig=m:GetAttribute("Walk049")
                local y=m:GetAttribute("Floor")+(rig and 0 or math.abs(math.sin(now*5+tonumber(m.Name)))*.7)
                local pos=Vector3.new(x,y,z)
                local yaw=if rig then d.side*math.pi/2 else math.pi-d.side*.65
                m:PivotTo(CFrame.new(pos)*CFrame.Angles(0,yaw+turn,0))
                if d.walk then
                    -- Drive each rig sampler by actual ground travel.
                    -- A dash is a long step, not a 5x speed-up of the walk loop.
                    d.stride=if d.reptile then 46-d.side*x elseif d.prev then d.stride+math.min((pos-d.prev).Magnitude,d.maxStride*dt) else 46-d.side*x
                    d.prev=pos
                    if long then d.walk(d.stride,tuck) else d.walk(d.stride) end
                end
            end
        end
    end)
    local elapsed=0
    run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<.065 then return end
        elapsed=0
        local p=profile()
        if p and C.zone(p)~=open then gate(C.zone(p)) end
        local now=os.clock()
        local compact=aiming()
        for _,folder in {transit,targets} do
            for _,m in folder:GetChildren() do
                if not models[m] then add(m) end
                local d=models[m]
                if d and m.PrimaryPart then
                    if d.compact~=compact then
                        d.compact=compact
                        d.value.Visible=not compact
                        d.label.Size=UDim2.fromOffset(compact and 100 or 148,compact and 19 or 44)
                        d.rarity.Size=UDim2.fromOffset(compact and 100 or 148,compact and 19 or 22)
                    end
                    tryWildWalk(m,d,now)
                    if d.blur then d.blur.Position=m.PrimaryPart.Position end
                end
            end
        end
    end)
end
