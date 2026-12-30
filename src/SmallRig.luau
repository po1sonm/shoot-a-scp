-- SCP-529 / SCP-131. Both sides use the same oriented, scale-aware photo volume.
local Small={}
local cache={}
local travel=2*math.pi*26/318 -- wheel circumference = one authored Josie cycle

function Small.aim(part,origin,direction)
    local cf=part.CFrame
    local o=cf:PointToObjectSpace(origin)
    local d=cf:VectorToObjectSpace(direction)
    -- Include the moving ear/paw tips. Never add a physical part to the rig.
    local half=part.Size*.5+Vector3.new(.12,.12,.12)
    local q=o+d*(-o:Dot(d))
    local function clamp(v)
        return Vector3.new(math.clamp(v.X,-half.X,half.X),math.clamp(v.Y,-half.Y,half.Y),math.clamp(v.Z,-half.Z,half.Z))
    end
    -- Refine the closest point on oblique views, then apply the normal focus tolerance.
    local near=clamp(q)
    return cf:PointToWorldSpace(clamp(q+d*near:Dot(d)))
end

-- Cache the imported local poses once per rig, never once per animal.
local function curves(key)
    if cache[key] then return cache[key] end
    local clip=script:FindFirstChild(key)
    if not clip then return end
    local rows={}
    for _,frame in clip:GetChildren() do
        local i=math.round(frame.Time*120)+1
        local row={}
        for _,pose in frame:GetDescendants() do
            if pose.Name~="Core" and pose.Name~="Root" then row[pose.Name]=pose.CFrame end
        end
        local count=0
        for _ in row do count+=1 end
        if count~=(if key=="SCP-529" then 8 else 2) then return end
        rows[i]=row
    end
    for i=1,121 do if not rows[i] then return end end
    cache[key]=rows
    return rows
end

function Small.bind(model)
    local key=model:GetAttribute("WalkRig")
    local frames=key and curves(key)
    if not frames or not model.PrimaryPart then return end
    local bones={}
    for name in frames[1] do
        local joint=model:FindFirstChild(name,true)
        if not joint or not joint:IsA("Bone") then return end
        bones[name]=joint
    end
    local scale=model:GetScale()
    local cycle=travel*scale
    local function sample(distance)
        local at=(distance/cycle%1)*120
        local i=math.floor(at)+1
        for name,bone in bones do
            local cf=frames[i][name]:Lerp(frames[i+1][name],at%1)
            bone.Transform=cf.Rotation+cf.Position*scale
        end
    end
    if key~="SCP-529" then
        -- The pivot runs through the wheel axle. A stationary turn adds no roll.
        return sample,cycle/2,cycle*1.65,0
    end

    -- Stop in the middle of double support. During a heading change, replant
    -- one paw at a time while the opposite shoulder cancels the body's yaw.
    local function turn(distance,u,angle,pairs)
        sample(distance)
        local fraction=(u*pairs)%1
        local chest=bones.Chest
        local root=chest.Parent
        local base=model.PrimaryPart.PivotOffset:Inverse()*root.CFrame*chest.CFrame*chest.Transform
        for i,name in {"Upper.L","Upper.R"} do
            local t=math.clamp(2*fraction-(i-1),0,1)
            local yaw=angle/pairs*(t*t*(3-2*t)-fraction)
            local lift=.058*scale*math.sin(math.pi*t)^2
            local joint=bones[name]
            local shoulder=base*joint.CFrame
            local shift=CFrame.new(0,lift,0)*CFrame.Angles(0,yaw,0)
            joint.Transform=shoulder:Inverse()*shift*shoulder*joint.Transform
        end
    end
    return sample,cycle/2,cycle*1.35,cycle/24,turn
end
return Small
