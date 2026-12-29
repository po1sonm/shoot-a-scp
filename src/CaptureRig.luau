-- Temporary, client-only camera choreography. Never move the live server target.
local R=game:GetService("ReplicatedStorage")
local Models=require(R.Models)
local T=require(R.CaptureTiming)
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

return function(session,character,cam,item,impact,index,clock,options)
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
    subject:ScaleTo(item.size*1.5)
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
    local span=math.max(extent.X,extent.Y,extent.Z)
    local from=torso.Position+V(0,.62,0)
    local direction=(center-from).Unit
    local right=direction:Cross(Vector3.yAxis).Unit
    local up=right:Cross(direction)
    local ray={strip(rig,"FFFFFF"),strip(rig,"56EFFF")}
    local ring={}
    for i=1,24 do ring[i]=strip(rig,i%3==0 and "FFED89" or "86FFFF") end
    local function draw(t)
        local strike=T.unit((t-T.shutter)/.16)
        local shake=options.shake and math.sin(strike*math.pi*3)*(1-strike)*.046 or 0
        local head=torso.Position+V(0,.58,0)
        local anchor=head+direction*1.35
        local frame=CFrame.lookAt(anchor,center)*T.pose(t)
        prop:PivotTo(frame)
        for grip in pairs(grips) do
            local x=grip.Name=="GripLeft" and -.7 or .69
            grip.Position=torso.CFrame:PointToObjectSpace(frame:PointToWorldSpace(V(x,-.09,.03)))
        end
        for joint,data in pairs(shoulders) do
            local goal=torso.CFrame:PointToObjectSpace(frame:PointToWorldSpace(V(data[2]*.7,-.09,0)))
            local at=data[1].Position
            joint.C0=CFrame.lookAt(at,goal)*CFrame.Angles(math.pi/2,0,0)*data[1].Rotation
        end
        flash.Brightness=options.flash and 6*(1-strike)*(t>=T.shutter and 1 or 0) or 0
        -- Choose the outermost glass element. Camera upgrades change barrel length.
        local origin=lens.Position+frame.LookVector*lens.Size.X*.5
        local focus=center-right*(1-T.ease((t-clock.beam)/.41))*.38
        local flight=T.unit((t-clock.beam)/.41)
        local tip=origin:Lerp(center,flight)
        if flight>0 and t<clock.hit+.14 then
            for i,b in ipairs(ray) do
                local w=i==1 and .105 or .29
                b.Size=V(w,w,math.max(.01,(tip-origin).Magnitude))
                b.CFrame=CFrame.lookAt((origin+tip)*.5,center)
                b.Transparency=math.max(i==1 and .02 or .66,T.unit((t-clock.hit)/.14))
            end
        else
            for _,b in ipairs(ray) do b.Transparency=1 end
        end
        local wave=T.unit((t-clock.hit)/.48)
        if wave>0 and wave<1 then
            local radius=span*(.18+1.02*(1-(1-wave)^3))
            local plane=CFrame.lookAt(center,center-direction)*CFrame.Angles(.48,0,.17)
            for j,b in ipairs(ring) do
                b.Size=V(radius*.237,.08+.08*(1-wave),.11)
                b.CFrame=plane*CFrame.Angles(0,0,math.pi*j/12+wave*.63)*CF(0,radius,0)
                b.Transparency=.05+.95*wave*wave
            end
        elseif wave>=1 and ring[1].Transparency<1 then
            for _,b in ipairs(ring) do b.Transparency=1 end
        end
        -- Close side angle, orbit behind the lens, then travel with the beam.
        local orbit=T.ease((t-.46)/.67)
        local angle=1.96-orbit*1.54
        local eye=anchor+(right*math.sin(angle)-direction*math.cos(angle))*(4.35+orbit*.68)+up*(.77+.66*orbit)
        local aim=anchor+direction*(.15+orbit*3)+up*.17
        local push=T.ease((t-clock.beam+.055)/.465)
        local stop=focus-direction*(span*2.05)+up*(span*.22)+right*(span*.38)
        local travel=eye:Lerp(stop,push)+up*(math.sin(push*math.pi)*1.4)
        -- Interpolating aim points over a long lane would turn too early.
        local look=(aim-eye).Unit:Lerp((focus-travel).Unit,T.ease(push*3)).Unit
        cam.CFrame=CFrame.lookAt(travel,travel+look)*CFrame.Angles(shake*.42,0,shake-.035*math.sin(orbit*math.pi))
        cam.FieldOfView=47+orbit*8-15*push+5*math.sin(push*math.pi)
        if subject.Parent~=rig then return end
        if t<clock.hit then
            -- A final short drift into the confirmed contact position.
            subject:PivotTo(impact+(focus-center))
        elseif t<clock.film then
            subject:PivotTo(impact)
        else
            local fold=T.ease((t-clock.film)/.31)
            local size=1-.82*fold
            subject:ScaleTo(item.size*1.5*size)
            local pivot=impact.Rotation*CFrame.Angles(0,fold*math.pi*.63,-fold*.17)
            subject:PivotTo(CF(center)*pivot*CF(-offset.Position*size))
        end
    end
    return draw,subject
end
