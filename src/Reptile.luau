-- Shared by the server and clients. Lengths are in Core space at scale 1.
local R={cycle=1.58,seconds=1.6,rest=44/96}
local V,CF=Vector3.new,CFrame.new
-- Only geometry scales. Keep the server's rolled size and its economy untouched.
function R.fieldScale(size)
    return 2.64+.65*(size-1)
end
-- Keep the lane duration and the Rare dodge offsets. Shorten only the
-- straight path so a full-length head and tail stay clear of both walls.
function R.laneX(x,age,duration,side)
    local base=side*(46-92*math.clamp(age/duration,0,1))
    return x-.5*base
end
-- The two opposing lanes normally share a centreline. Separate this broad
-- body from oncoming targets without changing anyone's unlock distance.
function R.laneZ(z,side)
    return z+side*10.5
end
-- Support vertices of Specimen.Core in its rest pose, including the tail tip,
-- feet, horns and snout. A bounding box would also frame empty space above the tail.
local outline={
    V(0.103,-0.374,-5.804), V(-0.103,-0.374,-5.804), V(-0.106,-0.380,-5.804),
    V(0.106,-0.380,-5.804), V(0.124,-0.496,-5.796), V(-0.124,-0.496,-5.796),
    V(-0.131,-0.451,-5.796), V(-0.094,-0.510,-5.796), V(0.131,-0.451,-5.796),
    V(0.094,-0.510,-5.796), V(-0.115,-0.329,-5.780), V(0.115,-0.329,-5.780),
    V(-0.120,-0.329,-5.776), V(0.120,-0.329,-5.776), V(-0.103,-0.284,-5.755),
    V(0.103,-0.284,-5.755), V(-0.106,-0.277,-5.748), V(0.106,-0.277,-5.748),
    V(0.164,-0.347,-5.736), V(0.148,-0.720,-5.626), V(-0.148,-0.720,-5.626),
    V(0.176,-0.708,-5.616), V(0.417,0.655,-4.141), V(-0.417,0.655,-4.141),
    V(1.778,-1.189,-4.051), V(-1.778,-1.189,-4.051), V(2.066,-1.180,-3.981),
    V(-2.066,-1.180,-3.981), V(2.047,-1.189,-3.981), V(-2.047,-1.189,-3.981),
    V(2.045,-1.056,-3.901), V(2.071,-1.120,-3.901), V(-2.071,-1.120,-3.901),
    V(-2.045,-1.056,-3.901), V(-2.072,-1.070,-3.751), V(2.072,-1.070,-3.751),
    V(-0.002,0.982,-3.698), V(0.309,0.956,-3.653), V(-0.309,0.956,-3.653),
    V(0.292,1.003,-3.427), V(-0.292,1.003,-3.427), V(1.412,0.324,-3.157),
    V(-1.412,0.324,-3.157), V(1.440,0.420,-2.936), V(-1.440,0.420,-2.936),
    V(-1.590,0.140,-2.766), V(1.412,0.460,-2.715), V(-1.412,0.460,-2.715),
    V(-0.002,1.190,-2.214), V(0.003,1.190,-2.212), V(-0.004,1.190,-2.206),
    V(-0.004,1.188,-1.509), V(0.003,1.188,-1.503), V(-0.002,1.188,-1.501),
    V(0.003,1.047,-0.767), V(-0.001,1.047,-0.765), V(-1.480,-0.100,-0.686),
    V(-1.340,0.210,-0.606), V(1.340,0.210,-0.606), V(-1.317,0.136,-0.368),
    V(1.173,0.260,-0.329), V(-1.173,0.260,-0.329), V(-1.630,-1.140,-0.306),
    V(1.630,-1.140,-0.306), V(1.610,-1.190,-0.306), V(1.571,-1.190,-0.062),
    V(-1.571,-1.190,-0.062), V(1.589,-1.140,-0.051), V(-1.589,-1.140,-0.051),
    V(-0.000,-1.060,5.474), V(0.004,-1.025,5.804), V(-0.000,-1.040,5.804),
    V(0.008,-1.033,5.804), V(-0.000,-1.025,5.804), V(-0.008,-1.036,5.804),
    V(-0.008,-1.029,5.804), V(0.004,-1.040,5.804), V(0.006,-1.027,5.804),
    V(0.006,-1.038,5.804), V(0.008,-1.036,5.804), V(-0.004,-1.040,5.804),
    V(-0.006,-1.027,5.804), V(-0.008,-1.032,5.804), V(-0.004,-1.025,5.804),
    V(-0.006,-1.038,5.804), V(0.008,-1.029,5.804),
}
local view=CFrame.lookAt(V(-.535,.66,-.88),V(0,0,0)).Rotation:Inverse()
-- Intersect the horizontal and vertical frustum constraints for the smallest
-- distance that fits all vertices. Off-axis bounds also cover the paper well.
local function fit(left,right,bottom,top)
    local x0,x1,y0,y1,back=math.huge,-math.huge,math.huge,-math.huge,math.huge
    for _,v in outline do
        local q=view*v
        x0=math.min(x0,q.X+left*q.Z)
        x1=math.max(x1,q.X+right*q.Z)
        y0=math.min(y0,q.Y+bottom*q.Z)
        y1=math.max(y1,q.Y+top*q.Z)
        back=math.min(back,q.Z)
    end
    local d=math.max((x1-x0)/(right-left),(y1-y0)/(top-bottom))
    return V(((left+right)*d-x0-x1)/2,((bottom+top)*d-y0-y1)/2,-d),back
end
function R.previewCamera(pivot,scale,aspect,fov)
    local y=math.tan(math.rad(fov*.5))*.90
    local x=y*aspect
    local offset=fit(-x,x,-y,y)
    return pivot*view:Inverse()*CF(-offset*scale)
end
-- Frame.paper uses a 3.17 x 3.015 emulsion centered at y=.424. Leave a
-- small margin for register marks and keep the entire relief in front of it.
local eye=V(0,.12,9.95)
local plane=eye.Z-.19
local offset,back=fit(-1.45/plane,1.45/plane,(.424-eye.Y-1.34)/plane,(.424-eye.Y+1.34)/plane)
local scale=(eye.Z-.25)/(-offset.Z-back)
R.print={eye=eye,rotation=view,center=eye+offset*scale,scale=scale}
local legs={{"FL",0,0},{"HR",.71,0},{"FR",.5,1},{"HL",.21,1}}
local frames
local function readWalk()
    if frames then return frames end
    local clip=script:FindFirstChild("Walk")
    if not clip then return end
    local rows={}
    for _,key in clip:GetChildren() do
        local pose={}
        local count=0
        for _,p in key:GetDescendants() do
            if p:IsA("Pose") and p.Name~="Core" then
                pose[p.Name]=p.CFrame
                count+=1
            end
        end
        if count~=27 then return end
        rows[math.round(key.Time*60)+1]=pose
    end
    for i=1,97 do if not rows[i] then return end end
    frames=rows
    return rows
end

-- Nearest point of a swept segment to the viewing ray, in rig coordinates.
-- A direct intersection stays on the ray. The usual camera tolerance applies outside it.
local volumes={
    {V(0,-.55,-5.51),V(0,.01,-4.14),.43}, -- snout and jaw
    {V(0,.02,-4.14),V(0,.11,-3.28),.72},  -- skull and mane
    {V(0,.09,-3.28),V(0,.04,-.24),.94},
    {V(0,.01,-.24),V(0,-.31,1.08),.74},
}
for _,sign in {-1,1} do
    for _,z in {-3.27,-.28} do
        table.insert(volumes,{V(sign*.64,.21,z),V(sign*1.35,-.49,z+.24),.49})
        table.insert(volumes,{V(sign*1.34,-.79,z-.67),V(sign*1.48,-.78,z+.51),.52})
    end
end
local tail={"Tail01","Tail02","Tail03","Tail04","Tail05","Tail06","Tail07","Tail08","Tail09"}
local widths={.63,.55,.49,.42,.36,.29,.23,.17,.13}
local function tailProfile(part)
    -- Cache the same animated centreline for both sides, once per VM.
    if R.tail then return R.tail end
    local clip=readWalk()
    if not clip then return end
    local chain={"Root","Spine","Haunch"}
    for _,name in tail do table.insert(chain,name) end
    local scale=part.Size.Y/2.38
    local rest={}
    for i,name in chain do
        local b=part:FindFirstChild(name,true)
        if not b then return end
        rest[i]=b.CFrame.Rotation+b.CFrame.Position/scale
    end
    local paths={}
    for i,row in clip do
        local path={}
        local cf=CFrame.identity
        for n,name in chain do
            cf=cf*rest[n]*row[name]
            if n>3 then table.insert(path,cf.Position) end
        end
        table.insert(path,cf*V(0,.29,0))
        paths[i]=path
    end
    R.tail=paths
    return paths
end
function R.aim(part,origin,direction,side)
    local cf=part.CFrame
    local scale=part.Size.Y/2.38
    local o=cf:PointToObjectSpace(origin)/scale
    local d=cf:VectorToObjectSpace(direction).Unit
    local closest,score=nil,math.huge
    local function consider(a,b,r)
        local axis=b-a
        local projected=axis-d*axis:Dot(d)
        local k=math.clamp((o-a):Dot(projected)/math.max(1e-8,projected:Dot(projected)),0,1)
        local p=a+axis*k
        local v=o+d*math.max(0,(p-o):Dot(d))-p
        local miss=v.Magnitude-r
        if miss<score then
            score=miss
            closest=p+v*math.min(1,r/math.max(v.Magnitude,1e-8))
        end
    end
    for _,v in volumes do consider(v[1],v[2],v[3]) end
    local paths=tailProfile(part)
    if paths then
        local f=((46-side*cf.Position.X)/(R.cycle*scale)%1)*96
        local j=math.floor(f)+1
        local a=paths[j][1]:Lerp(paths[j+1][1],f%1)
        for i,width in widths do
            local b=paths[j][i+1]:Lerp(paths[j+1][i+1],f%1)
            consider(a,b,width)
            a=b
        end
    else
        consider(V(0,-.36,1),V(0,-1,5.75),.43)
    end
    return cf:PointToWorldSpace(closest*scale)
end
-- Rotate an authored segment onto a new knee or ankle target without twisting its roll.
local function aimJoint(old,from,to,pos)
    local axis=from:Cross(to)
    local orient=old.Rotation
    if axis.Magnitude>1e-8 then
        orient=CFrame.fromAxisAngle(axis.Unit,math.atan2(axis.Magnitude,from:Dot(to)))*orient
    end
    return orient+pos
end
local function solve(parent,a,b,c,upper,lower,foot,goal)
    local h,k,p=upper.Position,lower.Position,foot.Position
    local v=goal.Position-h
    local axis=v.Unit
    local first,second=k-h,p-k
    local height=(first:Dot(first)-second:Dot(second)+v:Dot(v))/(2*v.Magnitude)
    local bend=first-axis*axis:Dot(first)
    local knee=h+axis*height+bend.Unit*math.sqrt(math.max(0,first:Dot(first)-height*height))
    local thigh=aimJoint(upper,first,knee-h,h)
    local shin=aimJoint(lower,second,goal.Position-knee,knee)
    a.Transform=(parent*a.CFrame):ToObjectSpace(thigh)
    b.Transform=(thigh*b.CFrame):ToObjectSpace(shin)
    c.Transform=(shin*c.CFrame):ToObjectSpace(goal)
end
local function smooth(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
function R.bind(model)
    local clip=readWalk()
    if not clip or not model.PrimaryPart then return end
    local bones={}
    for name in clip[1] do
        local b=model.PrimaryPart:FindFirstChild(name,true)
        if not b or not b:IsA("Bone") then return end
        bones[name]=b
    end
    local scale=model:GetScale()
    local stride=R.cycle*scale
    local pivot=model.PrimaryPart.PivotOffset:Inverse()
    local hip=pivot*bones.Root.CFrame*bones.Spine.CFrame
    local limbs={}
    for _,v in legs do
        local a,b,c=bones["Arm"..v[1]],bones["Shin"..v[1]],bones["Foot"..v[1]]
        local hind=a.Parent==bones.Haunch
        local rest=(if hind then hip*bones.Haunch.CFrame else hip)*a.CFrame*b.CFrame*c.CFrame
        table.insert(limbs,{a,b,c,rest,hind,v[3]})
    end
    local function pose(t)
        local at=t%1*96
        local i=math.floor(at)+1
        for name,joint in bones do
            local cf=clip[i][name]:Lerp(clip[i+1][name],at%1)
            joint.Transform=cf.Rotation+cf.Position*scale
        end
    end
    local function plant(weight,fraction,angle)
        local spine=pivot*bones.Root.CFrame*bones.Root.Transform*bones.Spine.CFrame*bones.Spine.Transform
        local rump=spine*bones.Haunch.CFrame*bones.Haunch.Transform
        for _,li in limbs do
            local a,b,c,rest,hind,pair=table.unpack(li)
            local parent=if hind then rump else spine
            local upper=parent*a.CFrame*a.Transform
            local lower=upper*b.CFrame*b.Transform
            local foot=lower*c.CFrame*c.Transform
            -- Level all four pads at the stop pose; their horizontal coordinates stay authored.
            local pos=foot.Position
            local goal=foot:Lerp(rest.Rotation+V(pos.X,rest.Y,pos.Z),weight)
            if fraction then
                local step=math.clamp(fraction*2-pair,0,1)
                local yaw=(smooth(step)-smooth(fraction))*angle
                local lift=.145*scale*math.sin(math.pi*step)^2
                goal=CF(0,lift,0)*CFrame.Angles(0,yaw,0)*goal
            end
            solve(parent,a,b,c,upper,lower,foot,goal)
        end
    end
    local function sample(distance,tuck)
        local t=distance/stride
        pose(t)
        local dist=math.abs((t-R.rest+.5)%1-.5)
        if dist<.045 then plant(smooth(1-dist/.045)) end
        -- Only wild doorway travel passes a blend. Draw both pairs of limbs
        -- inward rigidly in Core space, retaining authored stride and pad height.
        if tuck and tuck>0 then
            local spine=pivot*bones.Root.CFrame*bones.Root.Transform*bones.Spine.CFrame*bones.Spine.Transform
            local rump=spine*bones.Haunch.CFrame*bones.Haunch.Transform
            for _,li in limbs do
                local arm=li[1]
                local frame=(li[5] and rump or spine)*arm.CFrame
                local inset=-math.sign(li[4].X)*.22*scale*tuck
                arm.Transform=arm.Transform+frame:VectorToObjectSpace(V(inset,0,0))
            end
        end
    end
    local function turn(phase,u,angle,pairs)
        -- Opposite diagonal paws take turns. Counter-rotate the planted pair about
        -- the route pivot, including the offset of every ankle, not just its orientation.
        pose(phase/stride)
        local f=u*pairs%1
        local swing=math.sin(2*math.pi*f)*math.sin(math.pi*f)^2*angle/pairs*3
        bones.Neck.Transform*=CFrame.Angles(0,0,.033*swing)
        for i,name in tail do
            bones[name].Transform*=CFrame.Angles(0,0,-.045*angle/pairs*math.sin(math.pi*f)^2*i/9)
        end
        plant(1,f,angle/pairs)
    end
    return sample,stride,stride/R.seconds,stride*R.rest,turn
end
return R
