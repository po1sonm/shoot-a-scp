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
    for _,side in {-1,1} do
        gear("Panel",.65,1.34,.1,side*.54,-.06,-.53,scout and "68873C" or name=="Vendor" and "5996F9" or "11BC91")
        gear("Pocket",.48,.42,.12,side*.55,-.33,-.63,coat)
        gear("Hair",.19,.46,.64,side*.63,1.76,.11,"653C2B")
    end
    gear("Zip",.11,1.44,.14,0,.03,-.57,"FFE3AE")
    if name=="Vendor" then
        gear("Camera",1.14,.68,.44,-.15,-.34,-.88,"20243B")
        local lens=block(m,"Lens",Vector3.new(.23,.48,.48),cf*CFrame.new(-.18,-.34,-1.2)*CFrame.Angles(0,math.pi/2,0),"4FD3FF")
        lens.Shape=Enum.PartType.Cylinder
        gear("Glint",.12,.1,.06,-.23,-.27,-1.32,"FFFFFF")
    elseif scout then
        gear("Backpack",1.71,1.8,.91,0,.15,.87,"86572F")
        for _,side in {-1,1} do
            gear("Strap",.18,1.61,.12,side*.83,.09,-.65,"A05A32")
            gear("Glasses",.56,.31,.17,side*.32,1.56,-.63,"192C46")
            gear("Shine",.2,.08,.04,side*.32,1.62,-.74,"A7F2FF")
        end
        gear("Bridge",.21,.09,.13,0,1.56,-.63,"192C46")
    else
        gear("Apron",1.78,1.43,.14,0,-.17,-.71,"183440")
        gear("Pouch",1.42,.51,.22,0,-.49,-.82,"1EB687")
        gear("Note",.75,.42,.08,-.2,-.07,-.82,"A8FF40")
        gear("Band",.18,.43,.09,-.2,-.07,-.89,"FFD33B")
        gear("Headset",.32,.68,.47,.71,1.47,-.02,"22223A")
    end
    m.Parent=parent
end
return function(world)
    local legacy=not world.Kiosk:FindFirstChild("TerminalScreen")
    local shops={world.Market}
    if legacy then table.insert(shops,world.Kiosk) end
    for _,shop in shops do
        local sign=Instance.new("SurfaceGui",shop.Header)
        sign.Face=Enum.NormalId.Back sign.CanvasSize=Vector2.new(600,120) sign.LightInfluence=0
        local label=Instance.new("TextLabel",sign)
        label.BackgroundTransparency=1 label.Size=UDim2.fromScale(1,1)
        label.Font=Enum.Font.GothamBlack label.TextStrokeTransparency=0 label.TextSize=82
        label.Text=shop==world.Market and "ПРОДАЖА SCP" or "КАМЕРЫ"
        label.TextColor3=H(shop==world.Market and "A7FF59" or "FFDE52")
    end
    task.spawn(staff,world.Market,"Trader",Vector3.new(60,8.4,9),"087662","FFBC20")
    task.spawn(staff,world.Scout,"Ranger",Vector3.new(42,6.5,16),"266059","FFC334")
    if legacy then task.spawn(staff,world.Kiosk,"Vendor",Vector3.new(-58,8.4,9),"3551AF","FF6353") end
end
