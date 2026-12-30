return function(K,C,profile,aiming)
    local run=game:GetService("RunService")
    local tween=game:GetService("TweenService")
    local targets=workspace:WaitForChild("Patrol"):WaitForChild("Targets")
    local zone=C.zones[2]
    local H=Color3.fromHex
    local models={}
    local Evasion=require(game:GetService("ReplicatedStorage"):WaitForChild("Evasion"))
    local Small=require(game:GetService("ReplicatedStorage"):WaitForChild("SmallRig"))
    local bindShy=require(game:GetService("ReplicatedStorage"):WaitForChild("Walk096"))
    local bindWalk=require(game:GetService("ReplicatedStorage"):WaitForChild("Walk049"))
    local curtains={}
    local function mist(y,z,size)
        local b=Instance.new("Part")
        b.Name="Haze" b.Color=H(zone[3]) b.Material=Enum.Material.SmoothPlastic
        b.Anchored=true b.CanCollide=false b.CanQuery=false b.CanTouch=false b.CastShadow=false
        b.Size=size b.Position=Vector3.new(0,y,-z) b.Transparency=1 b.Parent=workspace
        return b
    end
    for i=1,5 do
        curtains[i]=mist(14,C.length+i*7,Vector3.new(96,29,.05))
    end
    local open=false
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
        local small=m:GetAttribute("SmallWalk")
        if d.walk or (not small and not m:GetAttribute("Walk049")) or (d.walkRetry and now<d.walkRetry) then return end
        d.walkRetry=now+.25
        local start,duration,side=m:GetAttribute("Start"),m:GetAttribute("Duration"),m:GetAttribute("Side")
        if type(start)~="number" or type(duration)~="number" or duration<=0 or (side~=1 and side~=-1) then return end
        local rig=m:GetAttribute("WalkRig")
        if not small and rig~="SCP-049" and rig~="SCP-096" then return end
        local sample=if small then Small.bind(m) elseif rig=="SCP-096" then bindShy(m) else bindWalk(m)
        if not sample then return end
        d.walk=sample d.start=start d.duration=duration d.side=side
        d.maxStride=1.55*92/duration
        d.small=small
    end
    local function add(m)
        if not m.PrimaryPart or models[m] then return end
        local depth=m:GetAttribute("Depth")
        local tone=m:GetAttribute("Tone")
        if not depth or not tone then return end
        local dark=depth>C.length and not open
        local tag=Instance.new("BillboardGui")
        tag.Name="Unknown" tag.Size=UDim2.fromOffset(148,44)
        local rise=if m:GetAttribute("SmallWalk") then m.PrimaryPart.Size.Y/2+math.clamp(depth*.055,1.8,5.5) else 4.3
        tag.StudsOffsetWorldSpace=Vector3.new(0,rise,0)
        tag.MaxDistance=106 tag.Parent=m.PrimaryPart
        tag.Enabled=not dark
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
            d.blur.Shape=Enum.PartType.Ball d.blur.Color=H("9A6037") d.blur.Transparency=.56
        end
    end
    targets.ChildRemoved:Connect(function(m)
        local d=models[m]
        if d and d.blur then d.blur:Destroy() end
        models[m]=nil
    end)
    local function gate(unlocked)
        open=unlocked
        for _,b in curtains do
            tween:Create(b,TweenInfo.new(.8),{Transparency=unlocked and 1 or 1-zone.haze*.64}):Play()
        end
        for m,d in models do
            if d.depth<=C.length then continue end
            if d.blur then d.blur:Destroy() end
            d.label:Destroy() models[m]=nil
            if unlocked then mask(m,0) end
        end
    end
    gate(false)
    -- Separate padded home cells keep even the largest neighbours apart.
    local pets={}
    local pens=workspace.Patrol.Pens
    -- Each rig supplies its own distance sampler and its double-support spacing.
    local function penWalker(m,rng,home,radius)
        local factory=m:FindFirstChild("PenWalk")
        local bind=if factory and factory:IsA("ModuleScript") then require(factory)
            elseif m:GetAttribute("SmallWalk") then Small.bind
            elseif m:GetAttribute("WalkRig")=="SCP-096" then bindShy
            elseif m.Name=="SCP-049" or m:GetAttribute("WalkRig")=="SCP-049" then bindWalk else nil
        if not bind then return end
        if not m.PrimaryPart then return false end
        local sample,step,speed,offset,turnFeet=bind(m)
        if not sample then return false end
        if 2*radius<step then return function() end end
        local pos=if radius<step then Vector3.new(0,0,step*.5) else Vector3.zero
        m:PivotTo(home*CFrame.new(pos))
        local yaw,phase=0,offset
        local waitTime=rng:NextNumber(.1,1.3)
        local leg
        sample(phase)
        return function(dt)
            if waitTime>0 then waitTime-=dt return end
            if not leg then
                local angle=rng:NextNumber(-math.pi,math.pi)
                if pos.Magnitude>.01 then
                    angle=math.atan2(pos.X,pos.Z)+rng:NextNumber(-.75,.75)
                end
                local dir=CFrame.Angles(0,angle,0).LookVector
                local dot=pos:Dot(dir)
                local room=math.sqrt(math.max(0,radius^2-pos:Dot(pos)+dot^2))-dot
                local steps=math.floor((room+.00001)/step)
                if steps<1 then
                    dir=-pos.Unit
                    angle=math.atan2(-dir.X,-dir.Z)
                    steps=1
                end
                local delta=math.atan2(math.sin(angle-yaw),math.cos(angle-yaw))
                local length=rng:NextInteger(1,steps)*step
                local pairs=math.ceil(math.abs(delta)/math.rad(30))
                leg={dir=dir,delta=delta,pairs=pairs,turn=pairs*.28,
                    length=length,time=length/speed+.18,elapsed=0}
            end
            leg.elapsed+=math.min(dt,.1)
            if leg.elapsed<leg.turn then
                local u=leg.elapsed/leg.turn
                local facing=yaw+leg.delta*u
                if turnFeet then turnFeet(phase,u,leg.delta,leg.pairs) end
                m:PivotTo(home*CFrame.new(pos)*CFrame.Angles(0,facing,0))
                return
            end
            local t=math.min(leg.time,leg.elapsed-leg.turn)
            local ramp=.18
            local dist=if t<ramp then t*t/(2*ramp)*speed
                elseif t>leg.time-ramp then leg.length-(leg.time-t)^2/(2*ramp)*speed
                else (t-ramp*.5)*speed
            local at=pos+leg.dir*dist
            m:PivotTo(home*CFrame.new(at)*CFrame.Angles(0,yaw+leg.delta,0))
            sample(phase+dist)
            if t>=leg.time then
                pos,yaw,phase=at,yaw+leg.delta,phase+leg.length
                leg=nil
                waitTime=rng:NextNumber(.6,2.1)
            end
        end
    end
    local function watch(m)
        if not m:IsA("Model") then return end
        if not m:GetAttribute("Home") then return end
        local rng=Random.new(m:GetAttribute("Seed"))
        pets[m]={home=m:GetAttribute("Home"),span=m:GetAttribute("Roam"),rng=rng,
            start=0,delay=rng:NextNumber(.1,2),dest=CFrame.identity}
        local d=pets[m]
        d.advance=penWalker(m,rng,d.home,d.span)
    end
    pens.DescendantAdded:Connect(watch)
    pens.DescendantRemoving:Connect(function(m) pets[m]=nil end)
    for _,m in pens:GetDescendants() do watch(m) end
    local function wander()
        local now=os.clock()
        local viewer=workspace.CurrentCamera.CFrame.Position
        for m,d in pets do
            if d.advance or (d.home.Position-viewer).Magnitude>120 then continue end
            -- A replicated Model can arrive before its Bone descendants.
            if d.advance==false then
                if not d.retry or now>=d.retry then
                    d.retry=now+.25
                    d.advance=penWalker(m,d.rng,d.home,d.span)
                end
                continue
            end
            if now>=d.start+d.delay then
                local r=d.rng
                d.from=d.dest
                local a=r:NextNumber(-math.pi,math.pi)
                local at=Vector3.new(math.cos(a),0,math.sin(a))*r:NextNumber(.2,1)*d.span
                local diff=at-d.from.Position
                local yaw=if r:NextNumber()<.55 then r:NextNumber(-1,1) else math.atan2(-diff.X,-diff.Z)
                d.dest=CFrame.new(at)*CFrame.Angles(0,yaw,0)
                d.start=now d.time=r:NextNumber(1.4,3.6) d.delay=d.time+r:NextNumber(.6,3.8)
                d.still=false
            end
            if d.from and not d.still then
                local u=math.min(1,(now-d.start)/d.time)
                m:PivotTo(d.home*d.from:Lerp(d.dest,u*u*(3-2*u)))
                d.still=u==1
            end
        end
    end
    run.PreRender:Connect(function(dt)
        local viewer=workspace.CurrentCamera.CFrame.Position
        for m,d in pets do
            if d.advance and m.PrimaryPart and (d.home.Position-viewer).Magnitude<=120 then
                d.advance(dt)
            end
        end
        local now=workspace:GetServerTimeNow()
        for m,d in models do
            if not m.PrimaryPart then continue end
            local move=m:GetAttribute("Dodge")
            if (d.walk or move) and d.start and d.duration and d.side then
                local x,z,turn=Evasion.sample(now-d.start,d.duration,d.side,d.depth,d.tone,move)
                if d.walk then
                    local pos=Vector3.new(x,m.PrimaryPart.Size.Y/2,z)
                    m:PivotTo(CFrame.new(pos)*CFrame.Angles(0,d.side*math.pi/2+turn,0))
                    -- Drive each rig sampler by actual ground travel.
                    -- A dash is a long step, not a 5x speed-up of the walk loop.
                    d.stride=if d.small then 46-d.side*x elseif d.prev then d.stride+math.min((pos-d.prev).Magnitude,d.maxStride*dt) else 46-d.side*x
                    d.prev=pos
                    d.walk(d.stride)
                elseif not m:GetAttribute("Walk049") then
                    local y=3+math.abs(math.sin(now*5+tonumber(m.Name)))*.7
                    m:PivotTo(CFrame.new(x,y,z)*CFrame.Angles(0,math.pi-d.side*.65+turn,0))
                end
            end
        end
    end)
    local elapsed=0
    run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<.065 then return end
        elapsed=0
        wander()
        local p=profile()
        if p and (C.zone(p)>1)~=open then gate(not open) end
        local now=os.clock()
        local compact=aiming()
        for _,m in targets:GetChildren() do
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
    end)
end
