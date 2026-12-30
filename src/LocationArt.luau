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

local function clamp01(x)
    return math.clamp(x,0,1)
end
local function contrast(cc,g,tint,shade,saturation,contrastGain)
    cc.TintColor=H("FFFFFF"):Lerp(H(tint),g)
    cc.Brightness=shade*g
    cc.Saturation=saturation*g
    cc.Contrast=contrastGain*g
end

-- Cache fade curves. Rate alone cannot dissolve particles that are already alive.
local density={}
for i=0,32 do
    density[i]=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(.24,1-i/40),
        NumberSequenceKeypoint.new(.55,1-i/32),
        NumberSequenceKeypoint.new(1,1),
    })
end
local function opacity(emitter,a)
    emitter.Transparency=density[math.round(clamp01(a)*32)]
end
local function mist(anchor,low,side)
    local p=Instance.new("ParticleEmitter")
    p.Name=low and "GroundRoll" or "Veil"
    p.Texture="rbxasset://textures/particles/smoke_main.dds"
    p.Color=ColorSequence.new(H(low and "E4FCFF" or "BEE5FB"),H(low and "88C9E1" or "597FAC"))
    p.Size=low and NumberSequence.new(7,17) or NumberSequence.new(14,32)
    p.EmissionDirection=side==1 and Enum.NormalId.Left or Enum.NormalId.Right
    p.Rotation=NumberRange.new(0,180)
    p.RotSpeed=NumberRange.new(-16,14)
    p.Speed=NumberRange.new(2.2,4.2)
    p.Lifetime=low and NumberRange.new(2.7,3.8) or NumberRange.new(3.2,4.4)
    p.Acceleration=V(0,low and .25 or .52,0)
    p.SpreadAngle=Vector2.new(8,5)
    p.LightInfluence=.12
    p.Rate=0
    opacity(p,0)
    p.Parent=anchor
    return p
end
-- Plumes and silhouettes occupy fixed depths in the sector, not a camera-attached quad.
-- AnomalyHUD retains exclusive ownership of Lighting.FogStart and FogEnd.
function Art.fog(root,cc,z0,z1,lite)
    local banks,shadows={},{}
    local count=lite and 6 or 12
    for i=1,count do
        local side=i%2==0 and 1 or -1
        local z=z0+(i-.5)*(z1-z0)/count
        local base=block(root,"FFFFFF")
        base.Size=V(11,2,8)
        local low=mist(base,true,side)
        local bank={base=base,low=low,z=z,side=side}
        if not lite or i%3~=0 then
            local top=block(root,"FFFFFF")
            top.Size=V(9,6,8)
            bank.high=mist(top,false,side)
            bank.top=top
        end
        local frost=Instance.new("ParticleEmitter")
        frost.Texture="rbxasset://textures/particles/SquareParticle.png"
        frost.Name="Rime"
        frost.Size=NumberSequence.new(.155,.045)
        frost.Color=ColorSequence.new(H("FFFFFF"),H("86DEFF"))
        frost.LightEmission=.7
        frost.EmissionDirection=Enum.NormalId.Top
        frost.RotSpeed=NumberRange.new(-75,65)
        frost.Speed=NumberRange.new(2,5)
        frost.Acceleration=V(-side*1.6,.33,0)
        frost.SpreadAngle=Vector2.new(21,11)
        frost.Lifetime=NumberRange.new(1.7,3.2)
        frost.Rate=0
        frost.Parent=base
        bank.frost=frost
        if not lite and i%3==2 then bank.light=lamp(base,"6AD9FF",22) end
        banks[i]=bank
    end
    for i=1,(lite and 3 or 6) do
        local shadow={}
        -- Joint offsets for the drifting observers. No humanoids, names or target hitboxes.
        for j,d in ipairs({{0,5.1,3.2,5.4},{0,8.8,2.1,2.2},{-.83,1.3,1.34,2.85},
            {.83,1.3,1.34,2.85},{-2,5.4,.85,4.65},{2,5.4,.85,4.65}}) do
            local b=block(root,"162D49",Enum.Material.SmoothPlastic)
            b.Size=V(d[3],d[4],1.7)
            shadow[j]={b,d[1],d[2]}
        end
        shadows[i]=shadow
    end
    return function(s,eye)
        local g,t=s.gain,s.age
        contrast(cc,g,"ADDCFA",-.077-.021*s.wind,-.33,-.065)
        local gust=1+1.65*(1-s.rise)+1.4*s.release
        for i,b in ipairs(banks) do
            local side,z=b.side,b.z
            local advect=sin(t*.53+1.4*i)
            local swell=.5+.5*cos(t*.76+z*.088)
            local x=side*(29+4.2*advect+6*(1-s.rise)+7*s.release)
            local d=eye.Z-z
            -- Protect the view ray even when standing alongside a windward bank.
            local edge=peripheral(eye,x-side*9,z)
            local a=g*clamp01((d+4)/18)*clamp01((147-d)/28)
            local strength=a*(.11+.89*edge)*(.78+.22*swell)
            b.base.CFrame=F(x,1.1+1.35*swell+5*s.release,z+2*advect)
            b.low.Rate=a*(lite and 2 or 4.65)*gust
            b.low.Speed=NumberRange.new(2.7*gust,4.3*gust)
            opacity(b.low,.49*strength)
            if b.high then
                b.top.CFrame=F(side*(36-3*advect),7+3.1*advect+9*s.release,z-2*advect)
                b.high.Rate=a*(lite and 1.5 or 2.85)
                opacity(b.high,.39*strength)
            end
            b.frost.Rate=strength*(lite and 3 or 9)*(.7+s.wind)
            opacity(b.frost,.96*strength)
            if b.light then b.light.Brightness=strength*(1.15+.85*s.wind) end
        end
        for i,parts in ipairs(shadows) do
            local z=z1-(i-.5)/#shadows*(z1-z0)
            local depth=eye.Z-z
            local phase=t*.51+i*1.93
            local x=(i%2==0 and 1 or -1)*(25+6*sin(phase))
            local far=clamp01((depth-35)/17)*clamp01((109-depth)/22)
            local alpha=g*far*peripheral(eye,x,z)*(.08+.45*(.5+.5*cos(phase*1.43))^2)
            local pose=F(x,.23*cos(phase*3)-4*s.release,z)*CFrame.Angles(0,.52*sin(phase),.045*cos(phase))
            for j,part in ipairs(parts) do
                local swing=if j==2 then .19*sin(phase*2) elseif j>=5 then .11*cos(phase*3) else 0
                part[1].CFrame=pose*F(part[2],part[3],0)*CFrame.Angles(0,0,swing)
                part[1].Transparency=1-alpha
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
