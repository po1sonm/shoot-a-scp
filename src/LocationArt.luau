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

-- A stepped leader, return stroke and an expanding magnetic ground contour.
-- Strike paths are fixed in the world for the full beat. Walking past one never
-- scrolls the strike in front of the crosshair.
local function leader(root,lite,echo)
    local path,trail,forks,loops,orbit={},{},{},{},{}
    local n=lite and 8 or 14
    local count=lite and 10 or 18
    for i=1,n do
        trail[i]={block(root,"E2FFFF"),block(root,i%3==0 and "4B8CFF" or "8651FF")}
        if i%3==1 and i<n-1 then
            forks[i]={block(root,"BCEDFF"),block(root,"7364FF"),block(root,"78C5FF")}
        end
    end
    for i=1,count do loops[i]=block(root,i%4==0 and "F0C0FF" or "71BBFF") end
    for i=1,(lite and 4 or 9) do orbit[i]=block(root,i%2==0 and "89E9FF" or "B18AFF") end
    local glow=lamp(trail[n][2],"846AFF",27)
    local origin=lamp(orbit[1],"5E9AFF",20)
    local previous,side,center
    return function(s,eye,flash,z0,z1)
        if previous~=s.cycle then
            previous=s.cycle
            side=(s.cycle%2==0 and 1 or -1)*(echo and -1 or 1)
            local z=math.clamp(eye.Z-(echo and 82 or 46)-(s.cycle%3)*6,z0+12,z1-12)
            local x=side*28
            if math.abs(x-eye.X)<(eye.Z-z)*.31 then
                if echo then x=side*36 else side=-side x=side*24 end
            end
            center=V(x,.65,z)
            local seed=s.cycle*7.183+side
            for i=0,n do
                local u=i/n
                local jitter=math.max(0,sin(pi*u))^.49
                path[i]=center+V(side*8*(1-u)+3.5*jitter*sin(2.51*i+seed),
                    (1-u)*30,3.8*jitter*cos(2.22*i+seed))
            end
        end
        local dist=eye.Z-center.Z
        local edge=peripheral(eye,center.X,center.Z)*clamp01((dist-5)/18)
        local g=s.gain*edge*(echo and .62 or 1)
        local spark=g*s.bolt*(flash and 1 or .24)
        local strike=s.front*n
        local function weight(p)
            return peripheral(eye,p.X,p.Z)
        end
        for i,pair in ipairs(trail) do
            local a,b=path[i-1],path[i]
            local h=clamp01(strike-i+1)
            local endPoint=a:Lerp(b,h)
            local v=math.min(weight(a),weight(b))*spark*h
            segment(pair[1],a,endPoint,.18+.21*s.bolt,v)
            segment(pair[2],a,endPoint,.75+.67*s.bolt,.34*v)
            local fork=forks[i]
            if fork then
                local direction=(i%2==0 and 1 or -1)*side
                local k=a+V(direction*3,-1.7,-2.3)
                local m=k+V(direction*1.1,-3,1)
                local tip=m+V(3*direction,-1.6,2.4)
                local f=v*clamp01(strike-i)*math.min(weight(k),weight(tip))
                segment(fork[1],a,k,.18,.83*f)
                segment(fork[2],k,m,.16,.76*f)
                segment(fork[3],m,tip,.11,.68*f)
            end
        end
        glow.Brightness=flash and spark*3.2*s.front or 0
        origin.Brightness=flash and g*s.charge*1.9 or 0
        local radius=1+9*s.shock
        local prev=center+V(radius,0,0)
        for i,p in ipairs(loops) do
            local u=2*pi*i/count
            local nextPoint=center+V(radius*cos(u),.3*sin(4*u)*s.ring,radius*sin(u))
            segment(p,prev,nextPoint,.27-.16*s.shock,g*s.ring*weight(nextPoint)*.9)
            prev=nextPoint
        end
        for i,p in ipairs(orbit) do
            local angle=i*2*pi/#orbit+s.age*3.1
            local r=1.6+4.3*(1-s.charge)
            local loc=path[0]+V(r*cos(angle),1.25*sin(angle*2)-4,r*sin(angle))
            local d=V(-sin(angle),.33,cos(angle))
            segment(p,loc,loc+d*(.5+1.6*s.charge),.24,g*s.charge*weight(loc))
        end
    end
end

function Art.magnetic_storm(root,cc,z0,z1,lite)
    local primary=leader(root,lite,false)
    local echo=not lite and leader(root,false,true)
    local field={}
    local n=lite and 11 or 22
    for _,side in ipairs({-1,1}) do
        local line={}
        for i=1,n do
            line[i]={block(root,"75DFFF"),block(root,"8754FF")}
        end
        field[side]=line
    end
    return function(s,eye,flash)
        local g=s.gain
        local pulse=flash and .054*s.bolt or 0
        contrast(cc,g,"ADBAFF",-.043+pulse,.12,.064)
        primary(s,eye,flash,z0,z1)
        if echo then echo(s,eye,flash,z0,z1) end
        -- Counterpropagating flux bands remain visible between discharges.
        for side,line in pairs(field) do
            local last,other
            for i=0,n do
                local z=z0+2+(z1-z0-4)*i/n
                local u=z*.096+side*s.age*2.85
                local envelope=(.5+.5*cos(u*.57))^2
                local x=side*(36+2.35*sin(u-.67)+4*s.release)
                local y=2.2+3.3*(1+sin(u))+2*envelope+6*s.release
                local point=V(x,y,z)
                if last then
                    local edge=math.min(peripheral(eye,x,z),peripheral(eye,last.X,last.Z))
                    local a=g*edge*(.13+.48*envelope+.33*s.charge)
                    local offset=V(side*1.15,1.4*cos(u)+.85,0)
                    segment(line[i][1],last,point,.18+.22*envelope,a)
                    segment(line[i][2],other,point+offset,.53+.47*envelope,.69*a)
                end
                last=point
                other=point+V(side*1.15,1.4*cos(u)+.85,0)
            end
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
