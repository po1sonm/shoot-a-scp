-- Local art direction, standard R6 bodies. Also works without avatar web services.
local Players=game:GetService("Players")
local H=Color3.fromHex
local function block(parent,name,size,cf,color)
    local b=Instance.new("Part")
    b.Name=name b.Size=size b.CFrame=cf b.Color=H(color)
    b.Anchored=true b.CanCollide=false b.CanQuery=false b.CanTouch=false
    b.TopSurface=Enum.SurfaceType.Smooth b.BottomSurface=Enum.SurfaceType.Smooth
    b.Parent=parent
    return b
end
local function staff(parent,name,pos,coat,trim)
    local d=Instance.new("HumanoidDescription")
    d.HeadColor=H("FFCE98") d.TorsoColor=H(coat)
    d.LeftArmColor=H(coat) d.RightArmColor=H(coat)
    d.LeftLegColor=H("313853") d.RightLegColor=d.LeftLegColor
    local ok,m=pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(d,Enum.HumanoidRigType.R6)
    end)
    if not ok then
        m=Instance.new("Model")
        m.PrimaryPart=block(m,"Torso",Vector3.new(2,2,1),CFrame.identity,coat)
        local head=block(m,"Head",Vector3.new(2,1,1),CFrame.new(0,1.5,0),"FFCE98")
        local mesh=Instance.new("SpecialMesh",head)
        mesh.MeshType=Enum.MeshType.Head mesh.Scale=Vector3.new(1.25,1.25,1.25)
        for _,i in {-1,1} do
            local side=i<0 and "Left " or "Right "
            block(m,side.."Arm",Vector3.new(1,2,1),CFrame.new(i*1.5,0,0),coat)
            block(m,side.."Leg",Vector3.new(1,2,1),CFrame.new(i*.5,-2,0),"313853")
        end
        Instance.new("Humanoid",m)
    end
    m.Name=name
    m.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
    m.Humanoid.EvaluateStateMachine=false
    for _,v in m:GetDescendants() do
        if v:IsA("BasePart") then v.Anchored=true v.CanCollide=false v.CanQuery=false v.CanTouch=false end
    end
    if not m.Head:FindFirstChildOfClass("Decal") then
        Instance.new("Decal",m.Head).Texture="rbxasset://textures/face.png"
    end
    local cf=CFrame.new(pos+Vector3.yAxis*3)*CFrame.Angles(0,math.pi,0)
    m:PivotTo(cf*m.Torso.CFrame:ToObjectSpace(m:GetPivot()))
    local scout=name=="Ranger"
    local function gear(label,w,h,z,x,y,offset,c)
        block(m,label,Vector3.new(w,h,z),cf*CFrame.new(x,y,offset),c)
    end
    gear("Cap",1.37,.44,1.36,0,2.13,0,coat)
    gear("Brim",scout and 2.1 or 1.42,.12,scout and 2 or .72,0,1.96,scout and 0 or -.7,trim)
    gear("Badge",.36,.25,.08,0,2.15,-.7,trim)
    gear("Belt",2.08,.26,1.09,0,-.83,0,"232944")
    gear("Buckle",.45,.23,.11,0,-.83,-.59,trim)
    gear("Scarf",1.63,.2,1.2,0,.91,0,trim)
    gear("Lanyard",.23,.7,.1,.42,.47,-.56,trim)
    gear("Pass",.49,.48,.12,.42,.12,-.6,"FFF3CA")
    gear("ID",.31,.1,.1,.42,.05,-.67,coat)
    for _,s in {-1,1} do
        gear("Cuff",1.03,.18,1.04,s*1.5,-.48,0,trim)
        gear("Glove",1.02,.44,1.02,s*1.5,-.8,0,"242942")
        gear("Shoe",1,.39,1.18,s*.5,-2.805,-.07,"22233C")
    end
    m.Parent=parent
end
return function(world)
    task.spawn(staff,world.Scout,"Ranger",Vector3.new(42,6.5,16),"266059","FFC334")
    task.spawn(staff,world.Kiosk,"Vendor",Vector3.new(-58,8.4,9),"3551AF","FF6353")
end
