local R=game:GetService("ReplicatedStorage")
local C=require(R.Catalog)
local A={}
local V,CF=Vector3.new,CFrame.new
local function make(name)
    local m=Instance.new("Model") m.Name=name
    local function box(n,x,y,z,w,h,d,c,lit)
        local b=Instance.new("Part")
        b.Name=n b.Size=V(w,h,d) b.CFrame=CF(x,y,z)
        b.Color=Color3.fromHex(c) b.Anchored=true b.CanCollide=false b.CanTouch=false b.CanQuery=false
        b.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
        b.Parent=m return b
    end
    return m,box
end
function A.camera(i)
    local m,b=make("Camera")
    local c=C.cameras[i][4]
    m.PrimaryPart=b("Grip",0,0,0,2.15,1.4,.8,c)
    b("Body",0,-.1,0,2.23,.84,.84,"25253C")
    b("Finder",0,.8,0,.85,.38,.64,"33314B")
    b("Flash",0,.8,-.35,.64,.24,.1,"FFF6CD",true)
    b("Shutter",.74,.77,0,.36,.22,.38,"FF4749")
    b("Screen",0,0,.44,1.26,.69,.06,"68E7FF")
    for j,t in ipairs({{1.29,"121426"},{1.12,c},{.98,"202138"},{.79,"3268AF"},{.58,"30D7F5"}}) do
        local v=b("Lens",-.12,0,-.4-j*(.13+i*.018),.22,t[1],t[1],t[2])
        v.Shape=Enum.PartType.Cylinder v.CFrame*=CFrame.Angles(0,math.pi/2,0)
    end
    for j=1,4 do b("GripRib",-.91,.46-j*.21,-.47,.29,.085,.1,c) end
    b("Dial",-.76,.78,0,.5,.22,.53,"293053")
    b("DialCap",-.76,.92,0,.43,.09,.45,c)
    b("Glass",-.12,-.16,-1.25-i*.08,.21,.1,.07,"83FAFF",true)
    b("Spark",-.27,.16,-.54-5*(.13+i*.018),.19,.2,.04,"FFFFFF",true)
    if i>=2 then b("Strap",1.08,0,0,.23,1.22,.97,c) end
    if i>=3 then b("Sensor",-.83,.82,0,.44,.43,.6,"29243D") end
    if i==4 then for _,s in {-1,1} do b("Fin",s*.9,1.05,0,.28,.73,.4,"FFE456").CFrame*=CFrame.Angles(0,0,-s*.46) end end
    if i>=5 then
        for _,s in {-1,1} do
            b("TripodRail",s*.95,-.65,-.25,.23,.23,1.46,c)
            b("AimLED",s*.95,-.65,-1,.18,.18,.13,"7AFFFF",true)
        end
    end
    if i>=7 then
        b("Antenna",-.86,1.26,0,.14,.95,.14,"292638")
        b("Beacon",-.86,1.8,0,.23,.21,.23,c,true)
    end
    if i>=9 then
        for k=1,8 do
            local a=k*math.pi/4
            b("Facet",-.12+math.cos(a)*.7,math.sin(a)*.7,-1.27,.29,.28,.47,c,true).CFrame*=CFrame.Angles(0,0,a)
        end
    end
    return m
end
function A.creature(i,mut)
    local s=C.species[i]
    local override=R.Specimens:FindFirstChild(s.key)
    if override and override:IsA("Model") and override.PrimaryPart then return override:Clone() end
    local m,b=make(s.key)
    local k=s.shape
    local c=if mut==3 then "FFCF10" elseif mut==4 then "FF42E5" else s.color
    local h=({2.4,2.1,2.65,3.1,2,2.75,2.55,3})[k]
    local w=({2.5,3.4,2.65,2,3.2,2.4,3.1,2.8})[k]
    m.PrimaryPart=b("Core",0,0,0,w,h,2.25,c)
    m.PrimaryPart.TopSurface=Enum.SurfaceType.Studs
    if k==2 or k==5 then m.PrimaryPart.Shape=Enum.PartType.Ball end
    for _,a in {-1,1} do
        b("Foot",a*.72,-h/2,0,.74,.58,1.4,"312A54")
        b("Mask",a*.46,.09,-1.1,.91,.85,.25,"231939")
        b("Eye",a*.46,.12,-1.24,.3,.46,.09,"E6FEFF",true)
        if k%2==1 then b("Horn",a*w*.32,h/2+.26,0,.52,.95,.55,k==1 and c or "FFF3AA").CFrame*=CFrame.Angles(0,0,-a*.28) end
        if k>=5 then b("Wing",a*(w/2+.27),.1,0,.67,1.55,1.32,c).CFrame*=CFrame.Angles(0,0,-a*.52) end
    end
    if k%3==0 or k==8 then b("Antenna",0,h/2+.5,0,.24,1,.26,"33304C") b("Orb",0,h/2+1,0,.74,.74,.74,"FFDD35",true) end
    if mut and mut>1 then
        local aura=Instance.new("Highlight") aura.FillTransparency=.88 aura.OutlineColor=Color3.fromHex(mut==2 and "54FFFF" or "FFED58") aura.Parent=m
    end
    return m
end
-- The target stays on the torso. Hands, sleeves and cuffs move around the shoulders.
local poses={{8,-8,5,5},{12,134,10,26},{110,110,24,24},{22,22,82,82},{142,40,18,40},{80,80,-24,-24},
    {-16,89,13,39},{62,-15,59,9},{30,125,65,12}}
A.poseCount=#poses
function A.pose(m,i)
    local a=poses[i]
    if not a or not m.PrimaryPart then return end
    for _,v in m:GetChildren() do
        local side=v:GetAttribute("Arm")
        if not side then continue end
        local j=side<0 and 1 or 2
        local cf=m.PrimaryPart.CFrame*CFrame.new(side*1.52,.83,0)
            *CFrame.Angles(math.rad(a[j]),0,side*math.rad(a[j+2]))*v:GetAttribute("Rest")
        game:GetService("TweenService"):Create(v,TweenInfo.new(.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=cf}):Play()
    end
end
-- Turn the head and its attached accessories, but never move the torso target.
function A.glance(m,viewer,roll)
    if not m.PrimaryPart then return end
    local neck=m.PrimaryPart.CFrame*CFrame.new(0,1.5,0)
    if (viewer-neck.Position).Magnitude<.1 then return end
    local facing=CFrame.lookAt(neck.Position,viewer)*CFrame.Angles(0,0,roll)
    local info=TweenInfo.new(.32,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true,.1)
    local tween=game:GetService("TweenService")
    for _,v in m:GetChildren() do
        local offset=v:GetAttribute("NeckOffset")
        if offset then tween:Create(v,info,{CFrame=facing*offset}):Play() end
    end
end
function A.dummy(t)
    local m,b=make("Training")
    local c=C.dummy[t][3]
    local deep=({"394B72","1C4773","543035","341A69","094754","65213C","1F1A51","2B224C"})[t]
    local gold=t==8 and "FFCD36" or c
    m.PrimaryPart=b("Torso",0,0,0,2,2,1,deep)
    local head=b("Head",0,1.5,0,2,1,1,"FFCB93")
    local mesh=Instance.new("SpecialMesh",head)
    mesh.MeshType=Enum.MeshType.Head mesh.Scale=V(1.25,1.25,1.25)
    Instance.new("Decal",head).Texture="rbxasset://textures/face.png"
    b("Zip",0,0,-.51,.1,1.95,.065,"EEEDEE")
    b("Belt",0,-.8,0,2.1,.23,1.13,"231D36")
    b("Buckle",0,-.8,-.6,.38,.2,.1,gold)
    -- A small calibration lamp responds to a confirmed photograph.
    -- These cosmetic parts use the same non-queryable geometry helper.
    local function dial(name,z,thickness,diameter,tone,lit)
        local disc=b(name,0,.22,z,thickness,diameter,diameter,tone,lit)
        disc.Shape=Enum.PartType.Cylinder
        disc.CFrame*=CFrame.Angles(0,math.pi/2,0)
        return disc
    end
    dial("CalibrationHousing",-.59,.15,.65,"20273B")
    dial("CalibrationBezel",-.685,.065,.49,gold)
    local lamp=dial("FocusLamp",-.74,.06,.30,"344C55",true)
    lamp:SetAttribute("IdleColor",lamp.Color)
    for _,side in {-1,1} do
        local pivot=b("ShoulderPivot",side*1.05,.82,0,.26,.54,.54,"A0ACB4")
        pivot.Shape=Enum.PartType.Cylinder
        pivot.Material=Enum.Material.Metal
    end
    for _,side in {-1,1} do
        local function sleeve(n,y,w,h,tone)
            local part=b(n,side*1.52,y,0,w,h,w,tone)
            part:SetAttribute("Arm",side)
            part:SetAttribute("Rest",CF(0,y-.83,0))
        end
        sleeve("Sleeve",.18,1,1.64,deep)
        sleeve("Hand",-.81,.96,.4,t>=3 and "25213E" or "FFCB93")
        sleeve("Cuff",-.51,1.025,.17,c)
        b("Pants",side*.5,-1.85,0,.99,1.7,.96,"252C47")
        b("Boot",side*.5,-2.8,-.09,.98,.4,1.21,deep)
        b("Sole",side*.5,-2.92,-.1,1,.13,1.25,gold)
        b("Jacket",side*.55,.08,-.52,.76,1.46,.08,c)
        if t>=2 then b("Pocket",side*.53,.19,-.6,.53,.45,.12,deep) end
        if t>=3 then b("Shade",side*.32,1.53,-.61,.58,.34,.15,"18163A")
            b("Reflection",side*.32-.09,1.61,-.71,.19,.055,.05,c,true) end
        if t>=4 then b("Ear",side*.72,1.48,0,.29,.62,.56,c) end
        if t>=5 then sleeve("Epaulet",.89,1.15,.29,gold) end
        if t>=6 then b("Fin",side*.99,1.7,.3,.2,1.14,.28,gold,true).CFrame*=CFrame.Angles(0,0,-side*.41) end
        if t>=7 then b("Wing",side*1.21,.66,.85,.58,2.37,.33,c,true).CFrame*=CFrame.Angles(0,0,-side*.66) end
    end
    if t>=2 then
        b("Cap",0,2.12,0,1.42,.42,1.43,c)
        b("Visor",0,1.97,-.73,1.51,.11,.73,deep)
    end
    if t>=3 then b("Bridge",0,1.52,-.65,.33,.13,.09,"201E31") end
    if t>=4 then b("Scarf",0,.89,0,1.65,.32,1.36,gold) end
    if t>=5 then b("Medal",.53,.24,-.71,.32,.32,.1,"FFE159",true).CFrame*=CFrame.Angles(0,0,.78) end
    if t>=6 then b("Cape",0,-.51,.82,2.22,2.89,.19,deep).CFrame*=CFrame.Angles(-.12,0,0) end
    if t==8 then
        for j=-2,2 do b("Crown",j*.3,2.4,-.54,.21,.56-(math.abs(j)%2)*.24,.2,gold,true) end
    end
    local headParts={Head=true,Shade=true,Reflection=true,Ear=true,Fin=true,Cap=true,Visor=true,Bridge=true,Crown=true}
    for _,v in m:GetChildren() do
        if v:IsA("BasePart") and headParts[v.Name] then
            v:SetAttribute("NeckOffset",head.CFrame:ToObjectSpace(v.CFrame))
        end
    end
    return m
end
function A.biome(z)
    local m,b=make("Zone")
    m.PrimaryPart=b("Earth",0,0,0,5,1.65,5,"905134")
    b("Grass",0,1,0,5.15,.62,5.15,z==1 and "65E612" or "FFAC17").TopSurface=Enum.SurfaceType.Studs
    b("Trunk",0,2,0,.67,2,.7,"85462A")
    b("Crown",0,3.4,0,3.6,1.3,3,z==1 and "4DC11D" or "FF503E")
    b("Tip",0,4.3,0,2.1,.77,2.1,z==1 and "A5FB29" or "FFBE34")
    b("Rock",1.5,1.6,-1.2,1.1,.8,1,"B9D3F5")
    return m
end
return A
