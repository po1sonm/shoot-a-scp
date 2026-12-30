-- Non-queryable, client-only geometry. Each artist receives a single sector.
local Art={}
local H,V,F=Color3.fromHex,Vector3.new,CFrame.new
local pi,sin,cos=math.pi,math.sin,math.cos
-- The viewfinder moves up to 26 studs sideways. Thin out bright foreground
-- details along its actual optical axis rather than along the middle of the map.
local function peripheral(eye,x,z)
    local depth=eye.Z-z
    if depth<=0 then return 0 end
    return math.clamp((math.abs(x-eye.X)/depth-.102)/.15,0,1)
end
local function block(root,color,material)
    local p=Instance.new("Part")
    p.Name="Field"
    p.Color=H(color)
    p.Material=material or Enum.Material.Neon
    p.Anchored=true
    p.CanCollide=false
    p.CanQuery=false
    p.CanTouch=false
    p.CastShadow=false
    p.Transparency=1
    p.Parent=root
    return p
end
local function segment(p,a,b,width,alpha)
    p.Transparency=1-math.clamp(alpha,0,1)
    if alpha<=.001 then return end
    p.Size=V(width,width,(a-b).Magnitude+.03)
    p.CFrame=CFrame.lookAt((a+b)/2,b)
end
local function lamp(part,color,range)
    local l=Instance.new("PointLight")
    l.Brightness=0
    l.Color=H(color)
    l.Range=range
    l.Shadows=false
    l.Parent=part
    return l
end

-- Nebulae and frost are kept away from the central near plane. The existing
-- AnomalyHUD owns distance fog. There is no competing Lighting.FogEnd writer.
function Art.fog(root,cc,z0,z1,lite)
    local banks,shadows={},{}
    local count=lite and 4 or 8
    for i=1,count do
        local part=block(root,"FFFFFF")
        part.Size=V(22,4,10)
        part.CFrame=F(i%2==0 and 31 or -31,7,z0+(i-.5)*(z1-z0)/count)
        local cloud=Instance.new("ParticleEmitter")
        cloud.Texture="rbxasset://textures/particles/smoke_main.dds"
        cloud.Color=ColorSequence.new(H("C7E6FB"),H("739BC2"))
        cloud.Size=NumberSequence.new(12,29)
        cloud.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.37,.68),NumberSequenceKeypoint.new(1,1)})
        cloud.EmissionDirection=i%2==0 and Enum.NormalId.Left or Enum.NormalId.Right
        cloud.LightInfluence=0
        cloud.Rotation=NumberRange.new(0,180)
        cloud.RotSpeed=NumberRange.new(-9,9)
        cloud.Speed=NumberRange.new(2,3.8)
        cloud.Lifetime=NumberRange.new(3,4)
        cloud.SpreadAngle=Vector2.new(9,6)
        cloud.Rate=0
        cloud.Parent=part
        local frost=cloud:Clone()
        frost.Texture="rbxasset://textures/particles/SquareParticle.png"
        frost.Size=NumberSequence.new(.12,.035)
        frost.LightEmission=.42
        frost.Speed=NumberRange.new(4,6)
        frost.Parent=part
        banks[i]={cloud,frost}
    end
    for i=1,(lite and 1 or 3) do
        local shadow={}
        for j,d in ipairs({{0,4.4,2.6,4.5},{0,7.6,1.95,1.95},{-.78,1.2,.94,2.6},{.78,1.2,.94,2.6}}) do
            local b=block(root,"334968",Enum.Material.SmoothPlastic)
            b.Size=V(d[3],d[4],1.63)
            shadow[j]={b,d[1],d[2]}
        end
        shadows[i]=shadow
    end
    return function(s,eye)
        cc.TintColor=H("FFFFFF"):Lerp(H("C7E3FB"),s.gain)
        cc.Saturation=-.26*s.gain
        cc.Brightness=-.048*s.gain
        for _,bank in ipairs(banks) do
            local p=bank[1].Parent.CFrame.Position
            local edge=peripheral(eye,p.X,p.Z)
            bank[1].Rate=s.gain*(lite and 1.3 or 2.15)*(.46+.54*edge)
            bank[2].Rate=s.gain*(lite and 1 or 3.8)*edge
        end
        for i,parts in ipairs(shadows) do
            local z=z1-((i-.5)/#shadows)*(z1-z0)
            local depth=eye.Z-z
            local a=math.clamp((depth-32)/23,0,1)*math.clamp((107-depth)/24,0,1)
            local drift=sin(s.age*.41+i*1.8)
            local x=(i%2==0 and 1 or -1)*(24+6*drift)
            for _,part in ipairs(parts) do
                part[1].CFrame=F(x+part[2],part[3]+.24*drift,z)
                part[1].Transparency=1-s.gain*a*(.19+.076*drift)*peripheral(eye,x,z)
            end
        end
    end
end

function Art.magnetic_storm(root,cc,z0,z1,lite)
    local strokes={}
    local nodes=lite and 7 or 12
    for i=1,nodes do
        strokes[i]={block(root,"BCF6FF"),block(root,i%2==0 and "7952FF" or "456EFF")}
    end
    local branches={}
    for i=1,(lite and 2 or 5) do branches[i]=block(root,"90ACFF") end
    local arc=lamp(strokes[nodes][2],"8091FF",16)
    local previous,start,side,z,seed
    return function(s,eye,flash)
        local g=s.gain
        local strength=g*s.bolt*(flash and 1 or .24)
        cc.TintColor=H("FFFFFF"):Lerp(H("B9C2FF"),g*.45)
        cc.Brightness=flash and strength*.043 or 0
        if previous~=s.cycle then
            previous=s.cycle
            side=s.cycle%2==0 and 1 or -1
            z=math.clamp(eye.Z-32-(s.cycle%4)*8,z0+8,z1-8)
            seed=s.cycle*17.371
            start=V(side*37,32,z)
        end
        strength*=peripheral(eye,side*25,z)
        arc.Brightness=flash and strength*1.1 or 0
        local a=start
        for i,pair in ipairs(strokes) do
            local u=i/nodes
            local b=V(side*(36-u*9)+sin(i*2.41+seed)*3,32-30*u,z+3.6*cos(i*2.19+seed))
            segment(pair[1],a,b,.21,.91*strength)
            segment(pair[2],a,b,.74,.24*strength)
            if i%2==0 and branches[i/2] then
                segment(branches[i/2],a,a+V(-side*(2+i*.29),-4,2),.11,.54*strength)
            end
            a=b
        end
    end
end

function Art.scp_surge(root,cc,z0,z1,lite)
    local bars,shards={},{}
    local n=lite and 10 or 20
    for i=1,n do
        bars[i]={block(root,"FFDA7C"),block(root,"FF4E29")}
        shards[i]=block(root,i%2==0 and "FF6852" or "FFCA49")
    end
    local ignition={}
    for i=1,n do ignition[i]=block(root,"FFE8AC") end
    local lamps={lamp(bars[2][1],"FF713D",18),lamp(bars[n-1][1],"FF9E45",18)}
    return function(s,eye,flash)
        local charge=s.pulse*(flash and 1 or .32)
        local energy=s.gain*(.49+.51*charge)
        cc.TintColor=H("FFFFFF"):Lerp(H("FFAC89"),energy*.48)
        cc.Brightness=flash and .038*energy or 0
        for _,l in ipairs(lamps) do l.Brightness=energy*1.31 end
        -- Two fronts: a first ignition near the viewer, then a sector-wide sweep.
        local launch=s.mode=="start" and math.clamp(s.elapsed/1.65,0,1) or 1
        local z=z0+6+(z1-z0-12)*s.wave
        local opacity=math.min(1,math.sin(pi*s.wave)*5)*energy
        local function point(i)
            local x=-44+88*i/n
            return V(x,.58+math.abs(x/44)^4*4,z+4.6*cos(x*.056))
        end
        for i,pair in ipairs(bars) do
            local a,b=point(i-1),point(i)
            segment(pair[1],a,b,.22,opacity*.94)
            segment(pair[2],a-V(0,0,1),b-V(0,0,1),.66,opacity*.34)
            local radius=5+launch*48
            local x0=-radius+2*radius*(i-1)/n
            local x1=-radius+2*radius*i/n
            local function front(x)
                return V(math.clamp(eye.X+x,-45,45),.84,math.clamp(eye.Z-11-
                    math.sqrt(math.max(0,radius^2-x^2)),z0+2,z1-2))
            end
            if launch<1 then
                local from,to=front(x0),front(x1)
                if (to-from).Magnitude>.06 then
                    segment(ignition[i],from,to,.42,s.gain*math.sin(pi*launch)^2)
                else ignition[i].Transparency=1 end
            else ignition[i].Transparency=1 end
            local shard=shards[i]
            local k=(s.age*.32+i*.619)%1
            local x=(i%2==0 and 1 or -1)*(25+14*math.abs(sin(i*17)))
            local pz=math.clamp(eye.Z-5-66*((i*.382)%1),z0+4,z1-4)
            local size=.23+.27*k
            shard.Size=V(size,size*(1.8+3*(1-launch)),size)
            shard.CFrame=F(x,1+13*k,pz)*CFrame.Angles(k*3,i,pi/4)
            shard.Transparency=1-energy*math.sin(pi*k)*peripheral(eye,x,pz)
        end
    end
end
return Art
