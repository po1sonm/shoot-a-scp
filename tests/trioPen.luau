-- Optional Studio Play, Client command bar. Place the trio in Pen1 first.
-- Read-only. Distances are in studs, total heading change in degrees.
-- err is the worst per-frame displacement of the more stationary paw,
-- or the largest difference between wheel travel and planar travel.
-- y is the maximum absolute height error of the lower paw or wheel rim.
local pen=workspace.Patrol.Pens.Pen1
local floor=pen.Pad.Position.Y+pen.Pad.Size.Y/2
local result,prev={},{}
local function pose(b)
    local rest,now=CFrame.identity,CFrame.identity
    while b.Name~="Root" do
        rest=b.CFrame*rest
        now=b.CFrame*b.Transform*now
        b=b.Parent
    end
    return b.Parent.CFrame*b.CFrame*now*rest:Inverse()
end
local function read(m)
    local s=m:GetScale()
    local key=m:GetAttribute("WalkRig")
    local cf=m:GetPivot()
    local d=result[key] or {n=0,dist=0,turn=0,err=0,y=0,low=0}
    local before=prev[m]
    local row={cf=cf}
    local move,angle=0,0
    if before then
        move=(cf.Position-before.cf.Position).Magnitude
        local v=before.cf:VectorToObjectSpace(cf.LookVector)
        angle=math.abs(math.atan2(v.X,-v.Z))
        d.dist+=move d.turn+=math.deg(angle)
    end
    if key=="SCP-529" then
        local minY=math.huge
        local drift=math.huge
        for i,k in {"Paw.L","Paw.R"} do
            local foot=pose(m:FindFirstChild(k,true))*Vector3.new((i==1 and 1 or -1)*.13111*s,0,-.045*s)
            minY=math.min(minY,foot.Y)
            row[i]=foot
            if before then drift=math.min(drift,(foot-before[i]).Magnitude) end
        end
        if before then d.err=math.max(d.err,drift) end
        d.y=math.max(d.y,math.abs(minY-floor))
        d.low=math.min(d.low,minY-floor)
    else
        local wheel=pose(m.PrimaryPart.Root.Wheel)
        local vector=cf:VectorToObjectSpace(wheel.ZVector)
        row.roll=math.atan2(vector.Y,vector.Z)
        if before then
            local angle=row.roll-before.roll
            local dist=math.atan2(math.sin(angle),math.cos(angle))*s*26/318
            d.err=math.max(d.err,math.abs(dist-move))
        end
        local r=s*26/318
        local y=math.huge
        for j=0,19 do local a=math.pi*j/10
            y=math.min(y,(wheel*Vector3.new(0,r-r*math.sin(a),r*math.cos(a))).Y-floor)
        end
        d.low=math.min(d.low,y)
        d.y=math.max(d.y,math.abs(y))
    end
    d.n+=1
    prev[m]=row result[key]=d
end
local t=os.clock()
repeat
    game:GetService("RunService").Heartbeat:Wait()
    local stock=pen:FindFirstChild("Stock")
    if stock then for _,m in stock:GetChildren() do if m:GetAttribute("SmallWalk") and m.PrimaryPart then read(m) end end end
until os.clock()-t>7
print(result)
return result
