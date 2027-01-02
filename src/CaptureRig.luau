-- Temporary, client-only camera choreography. Never move the live server target.
local R=game:GetService("ReplicatedStorage")
local Models=require(R.Models)
local Horizon=require(script.Parent.EventHorizon)
local Steel=require(script.Parent.MetallicFrame)
local Gold=require(script.Parent.GoldenFrame)
local T=require(R.CaptureTiming)
local Frame=require(R.CaptureFrame)
local Stages=require(R.CaptureStages)
local Space=require(R.CaptureAnomaly)
local Dice=require(R.CaptureDice)
local V,CF,H=Vector3.new,CFrame.new,Color3.fromHex
local function strip(parent,color)
    local p=Instance.new("Part")
    p.Anchored=true
    p.CanQuery=false
    p.CanTouch=false
    p.CanCollide=false
    p.CastShadow=false
    p.Material=Enum.Material.Neon
    p.Color=H(color)
    p.Transparency=1
    p.Parent=parent
    return p
end

-- A connected column of light, owned entirely by the viewer's session.
local function optics(rig,subject,center,span,clock,options,surface)
    local rays={}
    for i,layer in ipairs({
        {"86EAFF",1.52,.94},{"49DFFF",1.12,.87},{"54EDFF",.78,.70},
        {"91FCFF",.54,.41},{"FFFFFF",.31,.015},
    }) do
        local p=strip(rig,layer[1])
        p.Shape=Enum.PartType.Cylinder
        rays[i]={p,layer[2],layer[3]}
    end
    local nose=strip(rig,"FFFFFF")
    local glow=Instance.new("PointLight",nose)
    glow.Color=H("A9F8FF")
    glow.Brightness=0
    glow.Range=math.clamp(span*2,7,18)
    local halo=Instance.new("Highlight")
    halo.Adornee=subject
    halo.FillColor=H("EDFFFF")
    halo.OutlineColor=H("98FFFF")
    halo.FillTransparency=1
    halo.OutlineTransparency=1
    halo.DepthMode=Enum.HighlightDepthMode.Occluded
    halo.Parent=rig
    local rim,ring,streaks={},{},{}
    for i=1,14 do rim[i]=strip(rig,"D4FFFF") end
    for i=1,24 do ring[i]=strip(rig,i%3==0 and "FFF2B2" or "86FFFF") end
    local iris,wake={},{}
    for i=1,12 do
        iris[i]=strip(rig,i%2==0 and "FFEEAD" or "D9FFFF")
        wake[i]=strip(rig,"81ECFF")
    end
    for i=1,18 do streaks[i]=strip(rig,i%2==0 and "FFFFFF" or "88F3FF") end
    local function circle(parts,plane,radius,width,rotation,opacity)
        for j,b in ipairs(parts) do
            if opacity>.001 then
                b.Size=V(radius*5.95/#parts,width,width)
                b.CFrame=plane*CFrame.Angles(0,0,math.pi*2*j/#parts+rotation)*CF(0,radius,0)
            end
            b.Transparency=1-T.unit(opacity)
        end
    end
    local shock,seal,dust={},{},{}
    for i=1,20 do
        shock[i]=strip(rig,"FFFFFF")
        seal[i]=strip(rig,i%4==0 and "FFF1A3" or "55DBFF")
        dust[i]=strip(rig,i%3==0 and "FFF4AC" or "BAFAFF")
    end
    local bands={}
    for i=1,16 do bands[i]=strip(rig,i%2==0 and "E4FCFF" or "52AFFF") end
    local ground,shards={},{}
    for i=1,28 do ground[i]=strip(rig,i%4==0 and "FFF9C2" or "69DDFF") end
    for i=1,15 do shards[i]=strip(rig,i%3==0 and "FFF5B1" or "A2F8FF") end
    local scan=strip(rig,"CBFFFF")
    local retired=false
    local function extinguish()
        for _,layer in ipairs(rays) do layer[1].Transparency=1 end
        for _,group in ipairs({rim,streaks,iris,wake,bands}) do
            for _,part in ipairs(group) do part.Transparency=1 end
        end
    end
    return function(t,origin,tip,flight,fold,view,lift)
        if retired then return end
        if t>=clock.transfer then
            retired=true
            extinguish()
            halo:Destroy()
            glow:Destroy()
            scan.Transparency=1
            for _,list in ipairs({ring,shock,seal,dust,ground,shards}) do
                for _,b in ipairs(list) do b.Transparency=1 end
            end
            return
        end
        local axis=CFrame.lookAt(origin,center)
        local length=(tip-origin).Magnitude
        local arrival=t-clock.hit
        local power=T.ease((t-clock.beam)/.085)*(1-T.ease(arrival/.32))
        local dist=(view.Position-tip).Magnitude
        local width=math.clamp(.94+dist*.012,1,1.65)*(.8+.2*power)
        local charge=T.ease((t-clock.beam+.51)/.51)
        local aperture=charge*(1-T.ease(arrival/.12))
        circle(iris,axis*CF(0,0,-.045),.28+.46*(1-charge)+.14*power,.042,
            charge*2.7+flight*3,aperture*.9)
        if power>0 then
            width*=1+.044*math.sin(21*t)
            -- A second expanding wave travels inside the illuminated column.
            local sweep=(flight*2.3)%1
            circle(wake,axis*CF(0,0,-length*(.45+.53*sweep)),width*(.32+.42*sweep),
                width*.053,-flight*4,power*math.sin(math.pi*sweep)*.83)
            for _,layer in ipairs(rays) do
                local p,w=layer[1],layer[2]*width
                p.Size=V(math.max(.01,length),w,w)
                p.CFrame=axis*CF(0,0,-length*.5)*CFrame.Angles(0,math.pi/2,0)
                p.Transparency=1-(1-layer[3])*power
            end
            -- Two helical wakes attach to the same travelling wavefront. Each
            -- segment is clipped to the part of the ray already illuminated.
            for j,b in ipairs(bands) do
                local lane=(j-1)%8
                local r=math.min(1,length*.13)*width
                local function point(k)
                    local a=flight*11-k*.47+(j>8 and math.pi or 0)
                    local radius=r*(.75+.17*math.sin(k*.8))
                    return axis:PointToWorldSpace(V(math.sin(a)*radius,math.cos(a)*radius,
                        -length+math.min(length,14)*k/8))
                end
                local a,c=point(lane),point(lane+1)
                local d=(a-c).Magnitude
                b.Transparency=1-.62*power*(1-lane/8)
                if d>.001 then
                    b.Size=V(.055*width,.047*width,d+.012)
                    b.CFrame=CFrame.lookAt((a+c)*.5,c)
                end
            end
            -- All glints trail the front rim, attached to the illuminated line.
            circle(rim,axis*CF(0,0,-length),width*(.54+.18*flight),.067*width,
                flight*2.8,power*(1-T.ease(arrival/.14)))
            for j,b in ipairs(streaks) do
                local u=(j*.38197+flight*(1.55+j%4*.29))%1
                local tail=math.min(length,19)*(1-u)
                local h=math.min(.07+math.min(.63,tail)*(.35+.46*u),2*tail)
                b.Size=V(.057,.057,math.max(.01,h*1.32))
                b.CFrame=axis*CFrame.Angles(0,0,j*2.4+flight*(j%2==0 and 4 or -4))*CF(0,width*(.43+.52*u),-length+tail)
                b.Transparency=1-.85*math.sin(math.pi*u)*power
            end
        elseif rays[5][1].Transparency<1 then
            extinguish()
        end
        local pulse=arrival>=0 and (1-T.unit(arrival/.46))^2 or 0
        local wave=T.unit(arrival/.74)
        local buildup=T.ease(arrival/T.hold)
        local aura=buildup*(1-fold)*.74+math.sin(fold*math.pi)*.56
        nose.CFrame=CF(tip+lift)
        glow.Brightness=options.flash and (aperture*.9+power*1.25+4*pulse+aura) or 0
        halo.OutlineTransparency=1-(.65+.34*buildup)*T.ease((t-clock.last)/.72)*(1-fold)
        halo.FillTransparency=1-(options.flash and .74*pulse or 0)-.46*aura
        local plane=CFrame.lookAt(center+lift,view.Position)
        if arrival>=0 then
            -- The low wave and the frontal pulse use different planes. The
            -- expanding ellipse crosses the ground underneath the frozen pose.
            local groundTime=T.unit((arrival-.07)/.83)
            local footprint=span*(.23+1.84*(1-(1-groundTime)^2))
            local base=surface*CF(0,.018+span*.016,0)*CFrame.Angles(-math.pi/2,0,0)
            circle(ground,base,footprint,span*.031,-groundTime*.77,
                math.sin(math.pi*groundTime^.55)*.76)
            for i,b in ipairs(shards) do
                local u=T.unit((arrival-.018*(i%3))/(.44+.076*(i%5)))
                local a=2.39996*i+(i%2==0 and -.42 or .42)*u
                local r=span*(.32+(.74+.16*(i%4))*(1-(1-u)^2))
                local h=span*(1.15+.38*(i%5))*u*(1-u)
                local w=span*(.016+.007*(i%4))
                b.Size=V(w,w*(1.52+1.45*(1-u)),w)
                b.CFrame=CF(center+V(math.sin(a)*r,h-.29*span,math.cos(a)*r))
                    *CFrame.Angles(a+u*5,-a,5*u)
                b.Transparency=1-.86*math.sin(math.pi*u^.69)
            end
            local radius=span*(.12+1.18*(1-(1-wave)^3))
            circle(ring,plane*CFrame.Angles(.48,0,.17),radius,span*(.014+.023*(1-wave)),
                wave*.64,.94*(1-wave*wave))
            local echo=T.unit((arrival-.085)/.53)
            circle(shock,plane*CFrame.Angles(-.65,.39,-.21),span*(.17+.77*math.sqrt(echo)),
                span*.025,-echo*1.6,math.sin(math.pi*echo^.54))
            local aperture=span*(.7-.16*buildup)*(1-.81*fold)
            circle(seal,plane*CFrame.Angles(.22+.39*fold,.17,0),aperture,span*.014,
                -arrival*1.6-fold*2.7,.84*aura)
            -- A radial shock throws motes out. Gravity first bends, then collects them.
            for j,b in ipairs(dust) do
                local burst=T.unit(arrival/(.23+.039*(j%5)))
                local curl=T.ease((arrival-.16-(j%4)*.04)/(T.hold-.28))
                local a=j*2.39996+curl*(1.34+.20*(j%7))+fold*3.1
                local r=span*(.14+(1-(1-burst)^3)*(.5+.063*(j%6))-.26*curl)*(1-.94*fold)
                local w=span*(.012+.006*(j%4))*(1-.65*fold)
                b.Size=V(w,w*(1+4*(1-burst)+2*fold),w)
                b.CFrame=plane*CFrame.Angles(0,0,a)*CF(0,r,.12*span*math.sin(3*a+j))
                    *CFrame.Angles(0,0,-curl*.84)
                b.Transparency=1-T.unit(burst*6)*(1-fold^3)*(.68+.3*math.sin(j+t*8))
            end
        end
        if fold>0 then
            local scale=span*(1-.80*fold)
            scan.Size=V(scale*1.12,.026+span*.012,.045)
            scan.CFrame=plane*CF(0,(.5-fold)*scale,scale*.56)
            scan.Transparency=1-.78*aura
        end
    end
end

return function(session,character,cam,item,impact,index,timeline,options,entry,play,C)
    local clock=timeline.optical or timeline
    local torso=character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    local rig=Instance.new("Folder")
    rig.Name="LocalExposure"
    rig.Parent=workspace
    session:add(function() rig:Destroy() end)
    local source=character:FindFirstChild("Camera")
    local skin={}
    local grips={}
    local shoulders={}
    local oldType,oldCF,oldFov=cam.CameraType,cam.CFrame,cam.FieldOfView
    session:add(function()
        for part,value in pairs(skin) do
            if part.Parent then part.LocalTransparencyModifier=value end
        end
        for grip,value in pairs(grips) do if grip.Parent and not character:FindFirstChild("HeldSCP") then grip.Position=value end end
        for joint,data in pairs(shoulders) do if joint.Parent then joint.C0=data[1] end end
        if cam.Parent then
            cam.CFrame=oldCF
            cam.FieldOfView=oldFov
            cam.CameraType=oldType
        end
    end)
    cam.CameraType=Enum.CameraType.Scriptable
    if source then
        for _,part in ipairs(source:GetDescendants()) do
            if part:IsA("BasePart") then
                skin[part]=part.LocalTransparencyModifier
                part.LocalTransparencyModifier=1
            end
        end
    end
    for _,side in ipairs({"Left","Right"}) do
        local g=torso:FindFirstChild("Grip"..side)
        if g then grips[g]=g.Position end
        local joint=torso:FindFirstChild(side.." Shoulder")
        if joint then shoulders[joint]={joint.C0,side=="Left" and -1 or 1} end
    end
    local prop=Models.camera(index)
    prop:ScaleTo(.65)
    for _,part in ipairs(prop:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide=false
            part.CanTouch=false
            part.CanQuery=false
        end
    end
    prop.Parent=rig
    local front=0
    local lens
    for _,b in ipairs(prop:GetChildren()) do
        if b.Name=="Lens" and b.Position.Z<front then
            front=b.Position.Z
            lens=b
        end
    end
    local flash=Instance.new("PointLight",prop.Flash)
    flash.Color=H("EDFAFF")
    flash.Range=9
    flash.Brightness=0
    local subject=Models.creature(item.kind,1)
    -- Match the existing wild spawn scale, including the imported rig.
    local doctor=(item.kind==6 or item.kind==13) and subject.PrimaryPart:IsA("MeshPart") and subject:FindFirstChild("Pelvis",true)
    local reptile=item.kind==C.reptile and require(R.Reptile)
    if reptile then
        -- The next spawn shares this depth and can walk directly through the
        -- paper. Mask only this client's replacement until cleanup (also on skip).
        local targets=workspace.Patrol.Targets
        local function mask(part)
            if not (part:IsA("BasePart") or part:IsA("BillboardGui")) then return end
            local model=part:FindFirstAncestorOfClass("Model")
            if not model or model:GetAttribute("WalkRig")~="SCP-682" then return end
            if part:IsA("BillboardGui") then
                local enabled=part.Enabled
                part.Enabled=false
                session:add(function() if part.Parent then part.Enabled=enabled end end)
            else
                skin[part]=part.LocalTransparencyModifier
                part.LocalTransparencyModifier=1
            end
        end
        session:connect(targets.DescendantAdded,mask)
        for _,part in targets:GetDescendants() do mask(part) end
    end
    local subjectScale=if reptile then reptile.fieldScale(item.size) else item.size*(doctor and 1 or 1.5)
    subject:ScaleTo(subjectScale)
    -- Reuse the distance sampler on our clone only. Recover its phase from the
    -- recorded lane transform, then stop sampling when the exposure hits.
    local walk=if reptile then reptile.bind(subject) else doctor and require(if item.kind==13 then R.Walk096 else R.Walk049)(subject)
    local step=math.sign(impact.LookVector.X)
    local contactDistance=math.clamp(46+step*impact.Position.X,0,92)
    for _,b in ipairs(subject:GetDescendants()) do
        if b:IsA("BasePart") then
            b.Anchored=true
            b.CanCollide=false
            b.CanTouch=false
            b.CanQuery=false
        end
    end
    subject:PivotTo(impact)
    subject.Parent=rig
    local cf,extent=subject:GetBoundingBox()
    local center=cf.Position
    local offset=subject:GetPivot():ToObjectSpace(cf)
    local span=if reptile then extent.X else math.max(extent.X,extent.Y,extent.Z)
    local from=torso.Position+V(0,.62,0)
    local direction=(center-from).Unit
    local right=direction:Cross(Vector3.yAxis).Unit
    local up=right:Cross(direction)
    local side=right*(from.X>0 and -1 or 1)
    local endSide=right*(center.X>0 and -1 or 1)
    -- Two trailing edges describe the rotation of the physical camera.
    -- Sample the actual pose curve, not a frame-rate-dependent particle trail.
    local traces={}
    for i=1,18 do traces[i]=strip(rig,i<=9 and "FFDC8A" or "98EBFF") end
    local function trace(mount,t)
        if t<T.release or t>T.catch+.13 then return end
        local intensity=T.ease((t-T.release)/.11)*(1-T.ease((t-T.catch+.03)/.16))
        local previous
        for i,b in ipairs(traces) do
            local j=(i-1)%9
            local tip=V(i<=9 and .63 or -.63,.35,-.28)
            if j==0 then previous=(mount*T.pose(t)):PointToWorldSpace(tip) end
            local tail=(mount*T.pose(t-.016*(j+1))):PointToWorldSpace(tip)
            local d=(previous-tail).Magnitude
            local w=.042*(1-j/11)
            if d>.001 then
                b.CFrame=CFrame.lookAt((previous+tail)*.5,tail)
                b.Size=V(w,w,d+.008)
            end
            b.Transparency=1-(d>.001 and .65*intensity*(1-j/9) or 0)
            previous=tail
        end
    end
    local trailsCleared=false
    local floorParams=RaycastParams.new()
    floorParams.FilterType=Enum.RaycastFilterType.Include
    local map=workspace:FindFirstChild("Patrol")
    local land=map and (map:FindFirstChild("Landscape") or map)
    floorParams.FilterDescendantsInstances=land and {land} or {}
    local contact=workspace:Raycast(center+V(0,.25,0),V(0,-math.max(64,span*3),0),floorParams)
    local ground=contact and contact.Position or center-V(0,extent.Y*.5,0)
    local normal=contact and contact.Normal or Vector3.yAxis
    -- Both lanes use non-queryable tiles centred on the foundation's top face.
    -- A ray hits the foundation half a tile below the visible contact plane.
    if land and contact and contact.Instance.Name=="Foundation" then
        local tile=land:FindFirstChild("Tile",true)
        if tile and tile:IsA("BasePart") and not tile.CanQuery then
            ground+=normal*(tile.Size.Y*.5)
        end
    end
    local tangent=normal:Cross(-direction)
    if tangent.Magnitude<.001 then tangent=normal:Cross(Vector3.zAxis) end
    local lateral=tangent.Unit
    local base=CFrame.fromMatrix(ground,lateral,normal,lateral:Cross(normal))
    local expose=optics(rig,subject,center,span,clock,options,base)
    local drawWorld=Frame.new(rig)
    drawWorld.base=base
    local forge=timeline.steel and Steel.emitters(rig,base,options)
    local singularity=timeline.horizon and Horizon.emitters(rig,base,options)
    local foundry=timeline.gold and Gold.emitters(rig,base,options)
    local stagePose=Stages(timeline,options,play)
    local dice=Dice(rig,item,clock,play,C,cam)
    local grade=Instance.new("ColorCorrectionEffect")
    grade.Name="LocalPrintExposure"
    grade.Parent=cam
    session:add(function() grade:Destroy() end)
    local lamp=strip(rig,"FFFFFF")
    lamp.Size=V(.07,.07,.07)
    local fill=Instance.new("PointLight",lamp)
    fill.Brightness=0
    fill.Range=13
    local secondary
    if (timeline.gold or timeline.steel or timeline.horizon) and options.flash then
        secondary=Instance.new("PointLight",strip(rig,"FFFFFF"))
        secondary.Range=22
        secondary.Brightness=0
        secondary.Color=H("FFB33B")
    end
    local relief
    -- Freeze the client copy, including the sampled walk pose. Preserve
    -- textured skinned assets as a miniature sculpture in the print.
    local function develop(p)
        if not relief then
            if walk then walk(contactDistance) walk=nil end
            relief={}
            -- Derive the neutral frame from the last rendered pose, including direct skips.
            local root=subject:GetPivot()*CF(offset.Position)
            for _,b in ipairs(subject:GetDescendants()) do
                if reptile and b:IsA("Bone") then
                    table.insert(relief,{b,b.Transform})
                elseif not reptile and b:IsA("BasePart") then
                    table.insert(relief,{b,root:ToObjectSpace(b.CFrame),b.Size})
                end
            end
        end
        local f=p.fold
        local target=base*p.cf
        if reptile then
            local printPose=reptile.print
            local world=target:PointToWorldSpace(printPose.center*p.size3)
            local rotation=impact.Rotation:Lerp(target.Rotation*printPose.rotation,f)
            local scale=subjectScale+(printPose.scale*p.size3-subjectScale)*f
            subject:ScaleTo(scale)
            for _,v in relief do
                local pose=v[2]:Lerp(CFrame.identity,f)
                v[1].Transform=pose.Rotation+pose.Position*(scale/subjectScale)
            end
            subject:PivotTo(CF(center:Lerp(world,f))*rotation)
            return
        end
        local zoom=2.49*p.size3/span
        local facing=target.Rotation*CFrame.Angles(0,math.pi,0)
        local rotation=impact.Rotation:Lerp(facing,f)*CFrame.Angles(.22*math.sin(math.pi*f),0,-.38*math.sin(math.pi*f))
        local factor=1+(zoom-1)*f
        local depth=1-.79*f
        local location=target:PointToWorldSpace(V(0,.41,doctor and 1.31 or .47)*p.size3)
        local pivot=CF(center:Lerp(location,f))*rotation
        if doctor then
            subject:ScaleTo(subjectScale*factor)
            subject:PivotTo(pivot*CF(-offset.Position*factor))
        else
            for _,v in ipairs(relief) do
                local b,rest,sz=v[1],v[2],v[3]
                local xyz=rest.Position
                b.Size=V(sz.X,sz.Y,sz.Z*depth)*factor
                b.CFrame=pivot*CF(V(xyz.X,xyz.Y,xyz.Z*depth)*factor)*rest.Rotation
            end
        end
    end
    local clearance,lastView=0,nil
    local function draw(realTime)
        local t=timeline.motion and timeline.motion(realTime) or realTime
        local strike=T.unit((t-T.shutter)/.18)
        local beat=math.max(0,t-clock.hit)
        local recoil=math.sin(beat*18.6)*math.exp(-beat*6.2)*(1-T.ease(beat/.43))
        local brace=T.ease(beat/.105)*(1-T.ease((beat-.26)/.17))
        local bump=options.shake and math.sin(beat*61)*math.exp(-beat*11)*.034 or 0
        local shake=options.shake and math.sin(strike*math.pi*3)*(1-strike)*.036+bump or 0
        local anchor=torso.Position+V(0,.58,0)+direction*1.35
        local mount=CFrame.lookAt(anchor,center)
        local frame=mount*T.pose(t)
        prop:PivotTo(frame)
        if not trailsCleared then
            if t>T.catch+.13 then
                for _,b in ipairs(traces) do b:Destroy() end
                trailsCleared=true
            else
                trace(mount,t)
            end
        end
        -- Let go during the flip. Only the prop rotates through a full turn.
        local free=T.ease((t-T.release)/.115)*(1-T.ease((t-T.catch+.115)/.115))
        local reach=math.sin(math.pi*T.unit((t-T.release)/(T.catch-T.release)))
        local loose=mount*CF(.09*reach,.37-.31*reach,-.04+.09*reach)*CFrame.Angles(-.18*reach,0,.07*reach)
        local cradle=frame:Lerp(loose,free)
        local function hand(s)
            return torso.CFrame:PointToObjectSpace(cradle:PointToWorldSpace(V(s*(.70+.18*free),-.09,.03)))
        end
        for grip in pairs(grips) do
            grip.Position=hand(grip.Name=="GripLeft" and -1 or 1)
        end
        for joint,data in pairs(shoulders) do
            local at=data[1].Position
            joint.C0=CFrame.lookAt(at,hand(data[2]))*CFrame.Angles(math.pi/2,0,0)*data[1].Rotation
        end
        flash.Brightness=options.flash and 6*(1-strike)*(t>=T.shutter and 1 or 0) or 0
        -- Roblox cylinders run along local X. Each camera has its own barrel length.
        local origin=lens.Position+lens.CFrame.RightVector*lens.Size.X*.5
        local u=T.unit((t-clock.beam)/T.flight)
        local distance=(center-origin).Magnitude
        local flight=T.ease(u)^(.90+.38*T.unit((distance-40)/150))
        local tip=origin:Lerp(center,flight)
        local fold=T.ease((t-clock.film)/T.collapse)

        -- Close low three-quarter view, then an arc around the hands after the roll.
        local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
        local orbit=T.ease((t-clock.last)/T.orbit)
        local narrow=math.max(1,.89/math.max(.32,aspect))
        local angle=math.min(1.04,1.45*math.atan(aspect*math.tan(math.rad(27.5))))
        local peak=math.sin(math.pi*T.ease((t-.43)/1.02))
        local closeAngle=2.08-.29*T.ease((t-.40)/1.08)
        local a=closeAngle+(angle-closeAngle)*orbit
        local focus=T.ease((t-1.11)/.34)*(1-T.ease((t-T.shutter)/.36))
        local radius=(4.52+.38*peak+.84*orbit-.50*math.sin(orbit*math.pi)-.47*focus)*narrow
        local eye=anchor+(side*math.sin(a)-direction*math.cos(a))*radius
            +up*(.56-.93*peak+.70*orbit)+direction*orbit*.68
        local closeAim=anchor+direction*.15+up*(.17+1.23*peak)
        -- Bisect the two sight lines. Keep both ends in frame for the launch,
        -- then ease into a tracking shot behind the front of the beam.
        local push=flight*T.ease((u-.23)/.72)
        local settle=T.ease((t-clock.hit)/T.hold)
        local stop=center-direction*span*(2.09-.16*settle)*narrow
            +up*(span*.21)+endSide*(span*(.49-.20*settle))
        local lift=up*(span*(.37*fold+.041*math.sin(math.pi*fold)))
        local travel=eye:Lerp(stop,push)+up*(math.sin(push*math.pi)*.74)+lift
        local lead=origin:Lerp(tip,T.ease((u-.21)/.26))
        local aim=(lead+lift-travel).Unit:Lerp((center+lift-travel).Unit,.50+.50*push).Unit
        local look=(closeAim-eye).Unit:Lerp(aim,orbit).Unit
        local view=CFrame.lookAt(travel,travel+look)*CFrame.Angles(shake*.42,bump*.58,shake-.03*math.sin(orbit*math.pi)+.055*peak*math.sin(5.1*t))
        local fov=47-1.6*peak+orbit*8-15*push+4*math.sin(push*math.pi)
        -- Pull back through the ground ring and track back in with the film.
        fov+=8.2*T.ease((beat-.04)/.40)*(1-T.ease((beat-.63)/.42))
        if options.shake then fov-=2.2*recoil end
        -- A brief optical push behind the print. No server camera state changes.
        if options.shake and not timeline.silver and clock.start[2] then
            local dt=t-clock.start[2]-T.beats[2]
            if dt>=0 and dt<.31 then
                local tap=math.exp(-14*dt)*math.sin(dt*44)*(1-T.ease(dt/.31))
                view*=CFrame.Angles(.012*tap,0,-.017*tap)
                fov-=1.7*tap
            end
        end
        local intro=T.ease(t/.39)
        if entry and intro<1 then
            view=entry.cf:Lerp(view,intro)
            fov=entry.fov+(fov-entry.fov)*intro
        end
        local stage,phase=T.phase(timeline,realTime)
        local p=stagePose(realTime,stage,phase,aspect)
        p.clock=timeline
        local diceShade=T.ease((t-T.roll+.06)/.22)*(1-T.ease((t-clock.last-.34)/.29))
        grade.Brightness=-.16*diceShade+(options.flash and t>=T.shutter and .55*(1-strike)^2 or 0)
        if t>=clock.film then
            drawWorld.base=base
            Frame.paper(drawWorld,p)
            Space(drawWorld,p,options)
            if p.horizon then singularity(p) end
            if forge and stage==4 then forge(p) end
            if foundry and stage==5 then foundry(p) end
            drawWorld.finish(p)
            develop(p)
            local shot=base*p.camera
            if reptile and not p.horizon then
                -- Keep the SilverPrint take through the iris sequence.
                -- Match the portrait only on the final approach to the readout.
                local lock=if timeline.silver then T.ease((realTime-timeline.reveal+.6)/.6) else T.ease(p.drop)
                if timeline.gold or timeline.steel then lock*=1-T.ease((realTime-timeline.start[4])/.71)*(1-T.ease((realTime-timeline.reveal+.73)/.73)) end
                shot=shot:Lerp(base*p.cf*CF(reptile.print.eye*p.size3),lock)
                p.fov+=(39-p.fov)*lock
            end
            local aim=base:PointToWorldSpace(p.cf.Position)
            -- Keep the camera inside the lane when a wall blocks its path.
            local sight=shot.Position-aim
            if p.horizon then
                -- Probe past the dolly before it reaches a wall. Swing the view and
                -- its off-centre aim together; never shorten the radius for collision.
                local upper=base.UpVector
                local flat=sight-upper*sight:Dot(upper)
                local dt=math.clamp(realTime-(lastView or realTime),0,1/20)
                lastView=realTime
                if flat.Magnitude>.01 then
                    local axis=flat.Unit:Cross(upper)
                    local a=math.asin(math.clamp(sight.Unit:Dot(upper),-1,1))
                    local want=0
                    local probe=sight.Unit*(sight.Magnitude+3.1)
                    if workspace:Raycast(aim,probe,floorParams) then
                        for i=1,10 do
                            want=(1.42-a)*i/10
                            local arc=CFrame.fromAxisAngle(axis,want)
                            if not workspace:Raycast(aim,arc*probe,floorParams) then break end
                        end
                    end
                    clearance+=math.clamp((want-clearance)*(1-math.exp(-7*dt)),-dt*.86,dt*1.41)
                    if clearance>.0001 then
                        local bank=CFrame.fromAxisAngle(axis,math.min(clearance,1.44-a))
                        shot=CF(aim+bank*sight)*bank*shot.Rotation
                    end
                end
            else
                local obstacle=workspace:Raycast(aim,sight,floorParams)
                if obstacle and obstacle.Distance<sight.Magnitude-.05 then
                    local near=aim+sight.Unit*math.max(.65,obstacle.Distance-.31)
                    shot=CF(near)*shot.Rotation
                end
            end
            local blend=T.ease((t-clock.film)/T.collapse)
            view=view:Lerp(shot,blend)
            fov+=blend*(p.fov-fov)
            grade.Brightness=-p.dark+(options.flash and (p.flare or 0) or 0)
            grade.TintColor=if p.warm then H("FFFFFF"):Lerp(H("FFBF6C"),p.warm) else H("FFFFFF"):Lerp(H("A18ACA"),p.dark*1.45)
            fill.Color=p.spill or p.ink
            fill.Range=10+4*p.size3
            fill.Brightness=blend*(options.flash and p.power or math.min(.42,p.power))
            lamp.CFrame=base*p.cf*CF(.7,.74,2.1)
            if secondary and timeline.steel and stage==4 then
                secondary.Parent.CFrame=base*p.lamp
                secondary.Color=p.spill
                secondary.Brightness=math.max(0,p.power-.42)*1.48
            end
            if secondary and p.horizon then
                secondary.Parent.CFrame=base*p.lamp
                secondary.Brightness=p.radiance
                secondary.Color=p.spill
            elseif secondary and stage==5 and timeline.gold then
                local f=p.age*30
                local sweep=T.ease((f-119)/26)
                secondary.Parent.CFrame=base*CF(0,1.4+sweep*14.75,-.42-sweep*4.32)
                secondary.Color=H("FF8527"):Lerp(H("FFE99C"),sweep)
                secondary.Brightness=(p.power-.42)*1.32
            end
        end
        -- Ease back to the player's original view during the optional readout.
        local restore=timeline.horizon and .86 or .45
        local home=T.ease((realTime-timeline.finish+restore+.03)/restore)
        if home>0 then
            grade.Brightness*=1-home
            grade.TintColor=grade.TintColor:Lerp(H("FFFFFF"),home)
            fill.Brightness*=1-home
        end
        cam.CFrame=view:Lerp(oldCF,home)
        cam.FieldOfView=fov+(oldFov-fov)*home
        expose(t,origin,tip,flight,fold,view,lift)
        dice(t)
        if t<clock.hit then
            local remaining=math.min(contactDistance,.85)*(1-T.ease(u))
            subject:PivotTo(impact-V(step*remaining,0,0))
            if walk then walk(contactDistance-remaining) end
        elseif t<clock.film then
            local kick=CF(center+direction*span*.24*recoil+up*span*(.081*math.abs(recoil)-.055*brace))
                *CFrame.fromAxisAngle(right,-.48*recoil+.095*brace)*CFrame.fromAxisAngle(direction,.16*recoil)
            subject:PivotTo(kick*impact.Rotation*CF(-offset.Position))
            if walk then walk(contactDistance) walk=nil end
        end
        return p
    end
    return draw
end
