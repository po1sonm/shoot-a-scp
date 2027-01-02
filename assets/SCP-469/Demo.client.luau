local run=game:GetService("RunService")
if not run:IsStudio() then return end
local pack=game.ReplicatedStorage:WaitForChild("SCP469")
local c=require(pack.SCP469Config)
if not c.Enabled then return end
local f=require(pack.Flight)
local V,F=Vector3.new,CFrame.new
local world=workspace:WaitForChild("Patrol")
local targets=world:WaitForChild("Targets")
local assets=game:GetService("AssetService")
local data=game.HttpService:JSONDecode(pack.Plumage.Value)
local scale=c.ModelScale
local template=Instance.new("Model")
template.Name="SCP-469"
local centers,resources={},{}
-- Each rigid bone island shares the original weighted vertices, triangulation
-- and atlas colour ramp. Meshes are built once; no per-frame vertex rewrites.
for name,g in data.groups do
    local em=assert(assets:CreateEditableMesh(),"SCP469: mesh budget")

    local ids,colors,cache={},{},{}
    local lo,hi=V(100,100,100),V(-100,-100,-100)
    for _,v in g.v do
        local p=V(v[1],v[2],v[3])*scale
        lo=lo:Min(p) hi=hi:Max(p)
    end
    local center=(lo+hi)*.5
    centers[name]=center
    for i,v in g.v do
        ids[i]=em:AddVertex(V(v[1],v[2],v[3])*scale-center)
        local k=v[4]*100+math.round(v[5]*10)*2+(v[6]==.5 and 1 or 0)
        if not cache[k] then
            local color=Color3.fromHex(data.palette[v[4]])
            local l=.80+.18*v[5]+(v[6]==.5 and .09 or 0)
            cache[k]=em:AddColor(Color3.new(color.R*l,color.G*l,color.B*l),1)
        end
        colors[i]=cache[k]
    end
    for _,face in g.f do
        local i,j,k=table.unpack(face)
        local id=em:AddTriangle(ids[i],ids[j],ids[k])
        em:SetFaceColors(id,{colors[i],colors[j],colors[k]})
    end
    local compact=assert(assets:CreateEditableMeshAsync(Content.fromObject(em),{FixedSize=true}),name)
    em:Destroy()
    table.insert(resources,compact)
    local p=assets:CreateMeshPartAsync(Content.fromObject(compact))
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.Name=name p.Color=name=="Eye" and Color3.new(1,1,1) or Color3.fromRGB(209,211,217)
    p.Material=name=="Eye" and Enum.Material.Neon or Enum.Material.SmoothPlastic
    if name=="Eye" then
        p.Color=Color3.fromRGB(255,205,64)
        local l=Instance.new("PointLight") l.Range=c.EyeGlowRange*scale l.Color=Color3.fromRGB(255,185,28) l.Brightness=0 l.Parent=p
    end
    p.Parent=template
end
local pivots={}
for n,b in data.bones do pivots[n]=V(table.unpack(b[1]))*scale end
for _,frames in data.clips do
    for _,row in frames do
        for n,v in row do
            row[n]={F(v[1]*scale,v[2]*scale,v[3]*scale,v[4],v[5],v[6],v[7]),v[8]}
        end
    end
end
-- Each target is a real vane in the exported mesh (18 vertices per feather).
local windows={
    Mantle={16,.34}, Cowl={8,.51},
    ThighL={3,.43},ThighR={3,.45},ShinL={3,.56},ShinR={3,.58},
    Wing3L={7,.64},Wing3R={7,.66},Wing2L={9,.74},Wing2R={9,.72},
    Wing1L={10,.84},Wing1R={10,.85},
}
local quills={}
local seed=Random.new(469)
local rng=function(a,b) return seed:NextNumber(a,b) end
local source=template.Quill00
source.Parent=nil
local pool=Instance.new("Folder")
pool.Name="FlightPlumes"
local low=game:GetService("UserInputService").TouchEnabled
local function vec(v) return V(v[1],v[2],v[3])*scale end
local min,max=V(100,100,100),V(-100,-100,-100)
for _,n in {"Mantle","Cowl","ThighL","ThighR","ShinL","ShinR","Wing3L","Wing3R","Wing2L","Wing2R","Wing1L","Wing1R"} do
    local vs=data.groups[n].v
    for _,v in vs do min=min:Min(vec(v)) max=max:Max(vec(v)) end
    local count,when=table.unpack(windows[n])
    for i=1,count do
        local k=18*math.floor((i-.5)*#vs/(18*count))
        local axis=(vec(vs[k+1])-vec(vs[k+18])).Unit
        local hit=vec(vs[k+12])
        local p=source:Clone()
        p.Size*=rng(1.5,2)
        p.CastShadow=false p.Transparency=1
        p.Name="Vane"..(#quills+1)
        p.Parent=pool
        local theta=(#quills)*2.399963
        table.insert(quills,{part=p,n=n,hit=hit,axis=axis,theta=theta,
            arrive=when+rng(-.046,.046),delay=rng(0,.15),speed=rng(1.6,3.8),
            radius=rng(.84,1.21),z=rng(-.55,.55),roll=rng(-1,1)})
    end
end
source:Destroy()
local mid=(min+max)*.5
local ext=(max-min)*.5
local lastTick
local function swarm(base,bone,progress,side,leaving)
    if progress>=1 or progress<=0 then pool.Parent=nil return end
    local tickIndex=math.floor(progress*42)
    if low and pool.Parent and lastTick==tickIndex then return end
    lastTick=tickIndex
    for i,q in quills do
        local t=math.clamp((progress-q.delay)/(q.arrive-q.delay),0,1)
        local alpha=f.smooth(t*5)*(1-f.smooth((t-.86)/.14))
        local p=q.part

        p.Transparency=1-alpha
        if alpha==0 then continue end
        local u=1-f.smooth(t)
        local angle=q.theta+q.speed*(1-t)
        local orbit=mid+V(ext.X*math.cos(angle)*q.radius,ext.Y*math.sin(angle)*q.radius,
            ext.X*(q.z+.24*math.sin(2*angle)))
        local cf=bone(q.n)
        local anchor=cf*(q.hit-pivots[q.n])
        local pos=anchor:Lerp(base*orbit,u)
        if leaving then pos+=V(side*ext.X*.54*u,0,0) end
        local d=pos-base.Position
        local radius=math.sqrt(d.X*d.X+d.Z*d.Z)
        if radius>11.8*scale then
            pos-=V(d.X,0,d.Z)*(1-11.8*scale/radius)
        end
        pos=V(pos.X,math.max(pos.Y,base.Y-scale),pos.Z)
        local axis=cf:VectorToWorldSpace(q.axis)
        local right=axis:Cross(math.abs(axis.Z)<.95 and Vector3.zAxis or Vector3.xAxis).Unit
        local dock=CFrame.fromMatrix(pos,right,axis)
        local spin=base.Rotation*CFrame.Angles(q.roll*(1-t),q.roll*math.sin(angle),angle+q.roll*(1-t)*4)
        p.CFrame=dock:Lerp(F(pos)*spin,u)
    end
    pool.Parent=workspace
end
local function pose(clip,t,n)
    local rows=data.clips[clip]
    local at=math.clamp(t,0,1)*(#rows-1)
    local i=math.min(math.floor(at)+1,#rows-1)
    local a,b=rows[i][n],rows[i+1][n]
    return a[1]:Lerp(b[1],at-i+1),a[2]+(b[2]-a[2])*(at-i+1)
end
local actor,parts,subject,aura,auraLight,rays
local function clear()
    pool.Parent=nil
    if actor then actor:Destroy() end
    actor,parts,subject,aura,auraLight,rays=nil,nil,nil,nil,nil,nil
end
local function find()
    for _,folder in {world,targets} do
        for _,m in folder:GetChildren() do
            if m:GetAttribute("Angel") and m.PrimaryPart and m:GetAttribute("Exit") and m:GetAttribute("Altitude") then return m end
        end
    end
end
local observer=c.AutoObserve
local saved
local function release()
    if saved then
        local cam=workspace.CurrentCamera
        cam.CFrame=saved[1] cam.FieldOfView=saved[2] cam.CameraType=saved[3]
        saved=nil
    end
end
game:GetService("UserInputService").InputBegan:Connect(function(key,used)
    if not used and key.KeyCode.Name==c.ObserverKey then
        observer=not observer
        if not observer then release() end
    end
end)
pack:WaitForChild("Ready"):FireServer()
local function animate()
    local m=subject
    if not m or not m.Parent then
        clear() m=find()
        if not m then return end
        subject=m actor=template:Clone() parts=actor:GetChildren()
        rays={}
        if c.RaysEnabled then
            -- Choose actual feather tips, with alternating front/back depth. The attachments follow the animated wing islands.
            local names={"Wing1L","Wing1R","Wing2L","Wing2R","Wing3L","Wing3R"}
            for i,n in names do
                if low and i>4 then break end
                local part=actor[n]
                local vs=data.groups[n].v
                local side=n:sub(-1)=="L" and -1 or 1
                -- Choose the outward sign from the geometry rather than assuming Blender's L/R convention.
                side=math.sign(centers[n].X)
                local best,bestScore=nil,-math.huge
                for _,v in vs do
                    local pos=vec(v)
                    local score=side*pos.X+.12*((i%2==0 and 1 or -1)*pos.Z)-.08*math.abs(pos.Y-centers[n].Y)
                    if score>bestScore then best,bestScore=pos,score end
                end
                local p0=best-centers[n]
                local dir=V(side,.18+(i%3)*.07,(i%2==0 and .3 or -.3)).Unit
                local a=Instance.new("Attachment") a.Name="RayOrigin" a.Position=p0-dir*.34*scale a.Parent=part
                local b=Instance.new("Attachment") b.Name="RayEnd" b.Position=p0+dir*c.RayLength*scale b.Parent=part
                local beam=Instance.new("Beam") beam.Name="SoftFeatherRay" beam.Attachment0=a beam.Attachment1=b
                beam.FaceCamera=true beam.Width0=.3*scale beam.Width1=.04*scale beam.LightEmission=1 beam.LightInfluence=0
                beam.Color=ColorSequence.new(Color3.fromRGB(255,249,224),Color3.fromRGB(255,194,88))
                beam.Transparency=NumberSequence.new(1) beam.Segments=6 beam.Enabled=false beam.Parent=part
                table.insert(rays,{beam=beam,tip=b,origin=p0,dir=dir,n=n,index=i})
            end
        end
        if c.GlowEnabled then
            auraLight=Instance.new("PointLight")
            auraLight.Name="AngelAura" auraLight.Color=Color3.fromRGB(255,244,218)
            auraLight.Range=c.GlowRange*scale auraLight.Brightness=0 auraLight.Shadows=false
            auraLight.Parent=actor.Mantle
            aura=Instance.new("Highlight")
            aura.Name="AngelAuraOutline" aura.Adornee=actor aura.DepthMode=Enum.HighlightDepthMode.Occluded
            aura.FillColor=Color3.fromRGB(255,250,234) aura.OutlineColor=Color3.fromRGB(255,247,226)
            aura.FillTransparency=1 aura.OutlineTransparency=1 aura.Parent=actor
        end
    end
    local now=workspace:GetServerTimeNow()
    local start,exit=m:GetAttribute("Start"),m:GetAttribute("Exit")
    local duration,depth=m:GetAttribute("Duration"),m:GetAttribute("Depth")
    local side=m:GetAttribute("Side")
    local x,motion=f.sample(now,start,duration,m:GetAttribute("A"),m:GetAttribute("B"),c)
    local progress,leaving=f.assembly(now,start,exit,c)
    local loop=(now-start)/3.2%1
    local glow=f.smooth((progress-.90)/.10)
    local pos=V(x,m:GetAttribute("Altitude"),-depth)
    local direction=math.sign(m:GetAttribute("B")-m:GetAttribute("A"))
    local base=CFrame.lookAt(pos,pos+V(direction,0,0))
    local transforms={}
    local function bone(n)
        if transforms[n] then return transforms[n] end
        local parent=data.bones[n][2]
        local prev=parent=="" and base or bone(parent)
        local offset=pivots[n]-(parent=="" and Vector3.zero or pivots[parent])
        local a=pose("HoverIdle",loop,n)
        local b=pose("HoverMove",loop,n)
        local cf=a:Lerp(b,motion)

        transforms[n]=prev*F(offset)*cf
        return transforms[n]
    end
    for _,p in parts do
        local n=p.Name
        local joint=n=="Eye" and "Cowl" or n
        p.CFrame=bone(joint)*F(centers[n]-pivots[joint])
        local alpha=n=="Eye" and glow or f.smooth((progress-windows[n][2]+.105)/.18)
        p.Transparency=1-alpha
        if n=="Eye" then p.PointLight.Brightness=c.EyeGlowBrightness*glow end
    end
    if aura and auraLight then
        local alpha=f.smooth(progress)
        auraLight.Brightness=c.GlowBrightness*alpha
        aura.FillTransparency=1-.055*alpha
        aura.OutlineTransparency=1-(1-c.GlowOutlineTransparency)*alpha
        aura.Enabled=alpha>.025
    end
    for _,ray in rays do
        local visible=f.smooth((1-actor[ray.n].Transparency-.15)/.85)
        local pulse=.78+.22*math.sin(now*1.65+ray.index*1.7)
        local alpha=visible*pulse*c.RayIntensity
        ray.beam.Enabled=alpha>.015
        ray.tip.Position=ray.origin+ray.dir*c.RayLength*scale*(.86+.14*pulse)
        ray.beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.18,1-.48*alpha),NumberSequenceKeypoint.new(.55,1-.23*alpha),NumberSequenceKeypoint.new(1,1)})
    end
    swarm(base,bone,progress,side,leaving)
    actor.Parent=workspace
    if observer then
        local cam=workspace.CurrentCamera
        saved=saved or {cam.CFrame,cam.FieldOfView,cam.CameraType}
        cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=51
        cam.CFrame=CFrame.lookAt(V(x*.52,12,-depth+31),V(x,12,-depth))
    end
end
run:BindToRenderStep("SCP469",Enum.RenderPriority.Last.Value,animate)
script.Destroying:Connect(function()
    run:UnbindFromRenderStep("SCP469") release() clear() pool:Destroy() template:Destroy()
    for _,em in resources do em:Destroy() end
end)