-- GOLDSTRIKE • terminal tier five only. Absolute time from the metallic handoff.
-- Local Y follows the hit-plane normal. The +Z face of the print faces the lens.
local T=require(script.Parent.CaptureTiming)
local G={atlasId=0}
local V,F,A,H=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos,rad,exp=math.pi,math.sin,math.cos,math.rad,math.exp
local neon,metal=Enum.Material.Neon,Enum.Material.Metal
local function ramp(t,a,b) return T.ease((t-a)/(b-a)) end
local function pulse(t,width)
    return t>=0 and 1-ramp(t,0,width) or 0
end

-- Authored at 30 Hz, unwrapped Y rotation. A low pick-up, counter-rotation,
-- one full cast, a short hang at the top and the hard stop of the press.
-- frame, size, X, height of centre, Z, yaw, pitch, roll, camera azimuth,
-- distance, camera height, aim offset, vertical lens, bank
local keys={
    {  0,1.463, 0, 3.55, 0,-13.751,-4.01, 0, 2.865,14.91,5.08,-.09,39,0},
    { 10,1.485,-.10,3.98,.12,-19,-6, 3,  7,14.7,4.52,-.13,40,-.6},
    { 25,1.52,-.29,5.23,.16,-29,-9, 7, 18,14.8,3.63,-.43,41,-2},
    { 40,1.56,-.11,5.52,.25,-12,-6,-3, 17,13.8,2.50,-.37,42,-3},
    { 49,1.50,.12,5.21,.42,  8, 3,-9, 16,12.9,1.91,-.24,43,-2},
    { 54,1.37,.19,4.26,.49, 18, 8,-6, 15,11.3,1.77,-.21,44,-1},
    { 57,1.25,.08,2.99,.64, 24,10,-1, 13,10.3,1.60,-.20,44,0},
    { 60,1.77,-.04,5.57,.82,35,-4,4,  9,15.2,2.13,-.39,48,1},
    { 66,2.24,-.39,9.43,.30,75,-14,11, -1,24.3,3.01,-1.51,49,3},
    { 75,2.51,-.71,12.5,-.51,169,-17,13,-8,28.6,4.38,-2.62,48,4},
    { 84,2.60,-.29,13.65,-.95,276,-6, 3,-10,28.9,6.53,-2.33,46,2},
    { 94,2.55,.47,13.18,-.42,339, 8,-9,-11,26.6,8.52,-1.86,43,-1},
    {103,2.43,.51,11.4, .14,353,13,-7,-10,23.2,6.65,-1.13,42,-2},
    {110,2.25,.18,8.12,.48,351, 7,-4,-9,20.2,3.95,-.43,43,-1},
    {114,2.14,  0,5.14,.42,344,-3, 0, -7,19.5,2.68,-.10,45,0},
    {117,2.27,-.11,6.18,.19,337,-9, 3, -4,22.0,2.44,-.18,44,1},
    {123,2.29,-.16,6.40,.01,335,-9, 4,  0,23.2,2.80,-.32,43,1.5},
    {131,2.26,  0,5.40,  0,341,-4, 0,  4,23.1,3.74,-.08,42,.35},
    {136,2.26,.03,5.54,  0,344,-3,-1,  6,23.1,4.03,-.05,41,-.3},
    {142,2.26,  0,5.39,  0,346,-4, 0,  8,23.1,4.81,-.02,41,0},
    {155,2.26,  0,5.39,  0,350,-4, 0,  7,23.7,6.02, .10,40,0},
    {174,2.26,  0,5.39,  0,353,-4, 0,  2,26.8,7.44, .09,39,0},
}
-- Harmonic tangents through monotone spans, explicit velocity breaks at contact.
local function slope(i,k)
    local l,m,r=keys[i-1],keys[i],keys[i+1]
    if not l or not r then return 0 end
    local x,y=(m[k]-l[k])/(m[1]-l[1]),(r[k]-m[k])/(r[1]-m[1])
    return x*y<=0 and 0 or 2*x*y/(x+y)
end
local function sample(f)
    local i=2
    while i<#keys and keys[i][1]<f do i+=1 end
    local a,b=keys[i-1],keys[i]
    local span=b[1]-a[1]
    local u=T.unit((f-a[1])/span)
    local function tangent(n,left)
        local m=keys[n][1]
        if m==57 or m==114 or m==131 then
            return if left then (m==57 and -.52 or m==114 and -.89 or -.2)
                else (m==57 and 1 or m==114 and .53 or .066)
        end
        return slope(n,4)
    end
    return function(k)
        local l=k==4 and tangent(i-1,false) or slope(i-1,k)
        local r=k==4 and tangent(i,true) or slope(i,k)
        return a[k]+(b[k]-a[k])*T.ease(u)+span*u*(1-u)*((1-u)*l-u*r)
    end
end
function G.pose(p,aspect,shake)
    local f=math.min(174,p.age*30)
    local s=sample(f)
    local size=s(2)
    local rot=A(0,rad(s(6)),0)*A(rad(s(7)),0,rad(s(8)))
    local half=size*(2.03*math.abs(rot.RightVector.Y)+2.39*math.abs(rot.UpVector.Y)+.16*math.abs(rot.LookVector.Y))
    local gap=math.max(0,s(4)-half-.047)
    local pos=V(s(3),half+gap+.047,s(5))
    p.size3,p.half,p.gap,p.cf=size,half,gap,F(pos)*rot
    local kick=0
    if shake then
        for _,n in ipairs({57,114,131}) do
            local d=f-n
            if d>=0 then kick+=sin(d*1.14)*exp(-d*.21)*(n==131 and .2 or 1) end
        end
    end
    local a,d=rad(s(9)),s(10)*math.max(1,.95/math.max(.3,aspect))
    local eye=V(sin(a)*d,s(11)+kick*.34,cos(a)*d)
    local focus=V(pos.X*.64+.16*kick,pos.Y+s(12)-.21*kick,pos.Z*.22)
    p.camera=CFrame.lookAt(eye,focus)*A(0,0,rad(s(14)*(shake and 1 or 0)+1.55*kick))
    p.fov=s(13)+kick*1.3
    p.gild=.19*ramp(f,8,51)+.38*ramp(f,51,84)+.43*ramp(f,84,124)
    p.titleScale*=1-ramp(f,9,38)*(1-ramp(f,113,116))
    return p
end

-- Distinct shock fronts: fractured hot ground under the blast, then a short
-- travelling pressure ridge under the falling stamp. Never a persistent hoop.
local function front(draw,t,stamp,brightness)
    local age=t-(stamp and 114 or 57)
    local u=T.unit(age/(stamp and 22 or 33))
    if u<=0 or u>=1 then return end
    for j=1,36 do
        local a=(j+.26*sin(j*13))*pi/18
        local travel=1-(1-u)^2.62
        local r=(stamp and 12 or 21)*travel*(1+.051*sin(j*17))+.45
        local h=(1-u)*(.26+.31*cos(j*2.7)^2)
        local cf=A(0,a,0)*F(0,h*.36+.052,r)*A(-h,0,.03)
        local alpha=(1-u)^1.55
        draw.box("Pressure",cf,r*.174,h,.53*(1-u)+.12,"FFF4BA",alpha*brightness,neon)
        if j%2==0 then
            draw.box("Spall",cf*F(0,.01,-.63),r*.188,.14,.95,"AE5927",alpha*.78)
        end
    end
end

local function eject(draw,f,light)
    for j=1,58 do
        local rock=j%3==0
        local t=(f-57-(j*7%13)*.61)/30
        local life=1.07+.14*(j%6)
        if t<=0 or t>=life then continue end
        local angle=j*2.399963
        local d=t/life
        local r=1+(6+11*sin(j*37)^2)*(1-(1-d)^2)
        local h=(rock and 2.1 or 5.2)+8.8*sin(j*2.72)^2
        local y=h*4*d*(1-d)
        local b=V(sin(angle),0,cos(angle))
        -- Preserve the central viewing cone on the near side.
        if b.Z>.05 and math.abs(b.X)<.59 then b=V(b.X,0,-b.Z) end
        local q=b*r+V(0,y+.11,0)
        local vel=b*((12+22*sin(j*37)^2)*(1-d))+V(0,h*4*(1-2*d),0)
        local fade=1-ramp(d,.57,1)
        if rock then
            local k=(.22+.48*sin(j*1.29)^2)*fade
            draw.box("Basalt",F(q)*A(7*t+j,4*t-j,j+8*t),k*1.56,k,k*.67,j%2==0 and "513743" or "8E5141",fade,nil,true)
        else
            local c=j%4==0 and "FFFDD9" or "FFBB35"
            draw.line("Filament",q-vel*(.052*fade),q,.033+.028*(j%3),c,light*fade,neon)
            if j%2==1 then draw.line("Tail",q-vel*(.108*fade),q-vel*(.05*fade),.023,"FF620A",light*.58*fade,neon) end
        end
    end
end

-- Four chased corner pieces. A long enamel tongue, sun-cut shoulders and a
-- floating brass stud travel with each real rail through the airborne turn.
local function inlay(draw,p,f,intensity)
    local s=p.size3
    for i=0,3 do
        local a=i*pi/2
        local k=ramp(f,62+6*i,93+5*i)
        if k<=0 then continue end
        local frame=p.cf*A(0,0,a)*F(0,(i%2==0 and 2.16 or 1.8)*s,.228*s)
        local stamp=sin(pi*ramp(f,109,120))
        local lock=(1-k)*1.1-.064*stamp
        local mount=frame*F(0,lock*s,.038*s)*A((1-k)*1.3,0,0)
        for side=-1,1,2 do
            local cf=mount*F(side*s*.49,0,0)
            draw.box("Chase",cf,s*1.08,s*.13,s*.125,"82441C",k,metal,true)
            draw.box("Enamel",cf*F(0,0,.07*s),s*.9,s*.062,s*.053,"1D282F",k,metal)
            for j=1,3 do
                local point=mount*F(side*s*(.21+j*.088),s*.034,s*.11)*A(0,0,-side*.51)
                draw.box("Score",point,s*.034,s*(.25-.041*j),s*.056,"FFD778",k,metal)
            end
        end
        local cf=mount*F(0,0,.09*s)*A(0,0,pi/4)
        draw.box("Die",cf,s*.36,s*.36,.21*s,"9E4711",k,metal,true)
        draw.box("Face",cf*F(0,0,s*.119),s*.28,s*.28,s*.065,"FFD461",k,metal)
        draw.box("Amber",cf*F(0,0,s*.177),s*.16,s*.16,s*.081,"FF6E19",k,metal)
        -- Stepped, chamfered mitres on the four external corners.
        local join=p.cf*F((i<2 and 1 or -1)*1.815*s,(i==0 or i==3) and 2.155*s or -2.155*s,.14*s)
        local m=join*A(0,0,-i*pi/2)*F(0,0,lock*s)
        for side=0,1 do
            local leg=m*A(0,0,side*pi/2)
            draw.box("Mitre",leg*F(-.354*s,0,0),s*.926,s*.285,s*.24,"BB6615",k,metal,true)
            draw.box("Braid",leg*F(-.337*s,0,.147*s),s*.85,s*.211,s*.065,"FFD671",k,metal)
            draw.box("Recess",leg*F(-.45*s,.016*s,.187*s),s*.50,s*.073,s*.033,"783415",k,metal)
        end
        local gem=m*F(0,0,.21*s)*A(0,0,pi/4)
        draw.box("Collet",gem,.336*s,.336*s,.193*s,"FFF1A4",k,metal)
        draw.box("Topaz",gem*F(0,0,.11*s)*A(.21,.21,0),.216*s,.216*s,.14*s,"FF8117",k,metal)
        local sweep=ramp(f,117+i*3,147+i*3)
        local glint=sin(pi*sweep)^2
        draw.box("Chisel",mount*F((sweep-.5)*2*s,0,.22*s)*A(0,0,.43),
            .055*s,.36*s,.03*s,"FFFCE5",glint*intensity,neon)
    end
end
-- Left/right molten ribbons are swept through depth. At the final handoff
-- their highlights land on the two upper corners of the actual moving print.
local function chase(draw,p,f,intensity)
    for side=-1,1,2 do
        local finish=p.cf:PointToWorldSpace(V(side*1.815,2.155,.36)*p.size3)
        local function path(t)
            local a=t*3.4
            local r=2+sin(t*pi)*(5+4*t)
            local from=V(side*r,1.3+15*t,cos(a)*r-2.5)
            return from:Lerp(finish,ramp(t,.56,1))
        end
        local n=(f-66-(side==1 and 4 or 0))/32
        if n>0 and n<1.38 then
            local old=path(T.unit(n))
            for j=1,13 do
                local q=path(T.unit(n-j*.028))
                local w=1-j/14
                draw.line("Molten",old,q,w*.185,j<5 and "FFFEDE" or "FFA116",w*intensity,neon)
                old=q
            end
        end
        local age=f-(side==1 and 102 or 98)
        local spark=pulse(age,9)+pulse(age-54,12)
        if spark>0 then
            local ax=F(finish)*p.cf.Rotation*A(0,0,.2*side+.38*spark)
            draw.box("Assay",ax,3.8*spark,.066,.052,"FFFBE3",intensity*spark,neon)
            draw.box("Assay",ax,.062,1.88*spark,.061,"FFF3BB",intensity*spark,neon)
        end
    end
    if f<115 or f>162 then return end
    for j=1,24 do
        local t=T.unit((f-115-j%8)/(27+j%15))
        local k=.087*sin(t*pi)
        local x=(j%2==0 and 1 or -1)*(3.51+sin(j*3.7)^2*5+2*t)
        local y=(2.7+6.6*sin(j*9)^2)*4*t*(1-t)
        local z=sin(j*1.167)*4
        draw.box("Flake",F(x,y,z)*A(9*t,7*t+j,3*j+8*t),k*1.3,k*.32,k*2.7,"FFCF40",intensity*sin(t*pi),neon)
    end
end
-- On the stamp the lens diaphragm unfolds behind the stock in two banks.
-- The gold ribs are solid, with cream bevels and narrow slots of emitted light.
local function corona(draw,f,light)
    if f<111 or f>172 then return end
    for side=-1,1,2 do
        for j=0,5 do
            local t=f-111-j*1.35
            local rise=ramp(t,0,9)
            local fold=ramp(t,25,48-j*.6)
            local show=rise*(1-fold)
            if show<.002 then continue end
            local recoil=sin(pi*ramp(t,6,16))
            local angle=.31+j*.195
            local twist=angle*(.53+.47*rise+.09*recoil)+fold*.49
            local axis=F(side*2.7,1.24,-3.35-.41*j)
                *A(0,side*(.21-.34*rise+.26*fold),-side*twist)
            local len=(12.4+.88*cos(2.4*j)-.55*j)*show*(1+recoil*.103)
            local wing=axis*F(0,len*.5,0)*A(0,side*(1.46*(1-rise)+fold*1.31-.38+.29*sin(.095*t+j*.71)),0)
            local w=(1.03-.07*j)*show
            draw.box("IrisBrass",wing,w,len,.39,"C5680B",show,metal,true)
            draw.box("IrisGold",wing*F(-side*w*.18,0,.172)*A(0,-side*.27,0),
                w*.63,len,.24,"FFE279",show,metal)
            draw.box("IrisBurn",wing*F(side*w*.29,0,.217),w*.14,len,.07,"FFF29E",light*show,neon)
            local tip=wing*F(0,len*.5,0)*A(0,0,pi/4)
            draw.box("IrisTip",tip,w*.73,w*.73,.35,"FFD250",show,metal)
            local glint=ramp(t,5,21)
            draw.box("IrisSweep",wing*F(0,len*(glint-.5),.357)*A(0,0,.36*side),
                w,.24,.062,"FFF7D6",light*sin(pi*glint)*show,neon)
            local ray=axis*F(0,len*.74,-.45)*A(0,0,side*.075)
            draw.box("IrisRay",ray,w*.4,len*1.27,.12,"FFB933",show*light*.4,neon)
        end
    end
end
function G.draw(draw,p,options)
    local f=math.min(p.age*30,174)
    local intensity=options.flash and 1 or .36
    local charge=ramp(f,1,51)*(1-ramp(f,51,57))
    local flash=pulse(f-57,6)
    local fire=pulse(f-57,51)
    local seal=pulse(f-114,15)
    p.power=.42+intensity*(charge*1.6+fire*4.4+seal*3.1+1.5*ramp(f,113,124)*(1-ramp(f,126,161)))
    p.dark=.32*charge+.184*fire+.082*seal
    p.flare=options.flash and .32*flash+.115*seal or 0
    p.spill=H("FFAB39"):Lerp(H("FFF4B8"),math.max(flash,seal))
    if f<58 then
        for j=1,26 do
            local d=(j*.618+f*.023+f*f*.00019)%1
            local a=j*2.4+d*1.29
            local r=1.25+(1-d)*7.5
            local cf=A(0,a,0)*F(0,.18+2.6*d+.57*sin(pi*d+j)*d,r)*A(-.23,-.83,0)
            draw.box("DrawnWire",cf,.046,.048,.25+d*1.29,"FFCB51",charge*sin(pi*d)*intensity,neon)
        end
    end
    -- A pair of radial opening fans behind the print; a recessed valley
    -- between them leaves the subject and the counter clear.
    for side=-1,1,2 do
        for j=1,9 do
            local t=f-57-.88*j
            if t<=0 or t>88 then continue end
            local swing=ramp(t,0,16+j*.55)
            local collapse=ramp(t,16+j,33+j)
            local u=swing*(1-collapse)
            local a=side*(.19+.126*j)*(.3+swing*.7)+.09*sin(j*3.1+f*.08)
            local axis=F(0,1.05,-2.5)*A(-.23-.13*sin(j),0,-a)
            local l=(j%2==1 and 23 or 14)*u
            draw.box("SunBlade",axis*F(0,l*.5,0),(.09+.33*sin(j)^2)*u,l,.11,"FFB421",intensity*.24*u,neon)
            draw.box("SunEdge",axis*F(0,.79*l,.072),.05,l*.47,.056,"FFF3B5",intensity*.88*u,neon)
        end
    end
    front(draw,f,false,intensity)
    front(draw,f,true,intensity)
    eject(draw,f,intensity)
    chase(draw,p,f,intensity)
    corona(draw,f,intensity)
    inlay(draw,p,f,intensity)
end

-- One-shot emitters live beneath the existing local session folder. Built-in
-- Roblox DDS textures remain usable without publishing the custom sheet.
local root="rbxasset://textures/particles/"
function G.emitters(rig,base,options)
    local fired={}
    local sources={}
    local previous=-1
    local function release()
        for _,o in ipairs(sources) do o:Destroy() end
        table.clear(sources)
    end
    local function burst(cf,name,count,color0,color1,scale,life,speed,glow,drag,rise,atlas)
        local at=Instance.new("Part")
        at.Name="GoldSource"
        at.Transparency=1
        at.Anchored=true
        at.CanCollide=false
        at.CanQuery=false
        at.CanTouch=false
        at.CastShadow=false
        at.Size=V(.07,.07,.07)
        at.CFrame=base*cf
        at.Parent=rig
        table.insert(sources,at)
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Rate=0
        e.Name=name
        e.Texture=root..name..".dds"
        if atlas and G.atlasId>0 then
            e.Texture="rbxassetid://"..G.atlasId
            e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8
            e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
            e.FlipbookStartRandom=false
            color0,color1="FFFFFF","FFF0DB"
            glow=.19
        end
        e.Lifetime=NumberRange.new(life*.91,life)
        e.Speed=NumberRange.new(speed*.4,speed)
        e.Drag=drag
        e.SpreadAngle=Vector2.new(31,32)
        e.Acceleration=base.UpVector*rise
        e.Rotation=NumberRange.new(-41,41)
        e.RotSpeed=NumberRange.new(-29,29)
        e.LightEmission=glow
        e.LightInfluence=.24
        e.Color=ColorSequence.new(H(color0),H(color1))
        local key=NumberSequenceKeypoint.new
        e.Size=NumberSequence.new({key(0,.27*scale),key(.21,.76*scale),key(.54,scale),key(1,1.18*scale)})
        local dim=options.flash and 0 or .24
        e.Transparency=NumberSequence.new({key(0,.94),key(.084,.11+dim),key(.53,.32+dim),key(1,1)})
        e.Parent=at
        e:Emit(count)
    end
    return function(p)
        local f=p.age*30
        if f>=173 then release() return end
        local function cue(key,frame)
            if fired[key] or f<frame then return false end
            fired[key]=true
            return previous<frame and f-frame<6
        end
        if cue("core",57) then
            burst(F(0,2,-1.7),"explosion01_core_main",4,"FFF8BF","FF630B",11,.48,5,.82,1,1)
        end
        for side=-1,1,2 do
            for j=1,3 do
                local cf=F(side*(1.9+j*.63),j*.47,-1.45-j*.74)*A(-.23,0,-side*(1.49-.34*j))
                if cue(side.."fire"..j,55+2*j) then
                    burst(cf,"fire_main",3,"FFED8F","FE4719",6+j,.91,12,.64,1,4)
                    burst(cf,"explosion01_core_main",2,"FFAE36","9F2314",9+j*2,1.6,14,.32,1.8,3,true)
                end
                if cue(side.."smoke"..j,67+3*j) then
                    burst(cf,"explosion01_smoke_main",3,"A45326","392946",7+j*2,2.52,17,.03,1.46,2)
                end
            end
            for j=1,4 do
                local cf=F(1.6*side,.28,-.85)*A(-.28,0,-side*1.41)
                if cue(side.."dust"..j,55+3*j) or cue(side.."lock"..j,112+3*j) then
                    burst(cf,"smoke_main",3,"FFCB74","875446",4.4,.93,21,.14,1.7,-1)
                    burst(cf,"fire_sparks_main",4,"FFF4AF","FF741B",2.5,.9,18,.61,1,-7)
                end
            end
        end
        previous=f
    end
end
return G
