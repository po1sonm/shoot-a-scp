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
function A.dummy(t)
    local m,b=make("Training")
    local c=C.dummy[t][3]
    m.PrimaryPart=b("Post",0,0,0,.63,4.4,.63,"623923")
    b("Belt",0,-.74,0,2.76,.35,1.66,"353956")
    b("Buckle",0,-.74,-.86,.62,.44,.18,"FFBF26")
    b("Ribbon",0,1.56,0,2.3,.42,2.14,"FF5954")
    b("Suit",0,.24,0,2.55,2.64,1.54,c)
    b("Head",0,2.45,0,1.96,1.91,1.91,c)
    b("Band",0,2.55,0,2.05,.6,2,"242447")
    b("Hat",0,3.46,0,2.6,.42,2.6,"312854")
    b("HatTop",0,3.96,0,1.94,.64,1.96,c)
    for _,s in {-1,1} do
        b("Arm",s*1.81,.42,0,1,1.84,1.16,c)
        b("Eye",s*.44,2.52,-1.04,.32,.24,.12,"FFFEAF",true)
        if t>1 then b("Badge",s*1.9,1.36,0,1.12,.4,1.42,"FFF192") end
    end
    for j=1,3 do local d=1.92-j*.44
        local q=b("Mark",0,.33,-.74-j*.09,.12,d,d,j==2 and "FFFFFF" or "FF3241")
        q.Shape=Enum.PartType.Cylinder q.CFrame*=CFrame.Angles(0,math.pi/2,0)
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
