-- ANOMALOUS MAGNETIC FORGE. Only the terminal d6 rank 4 take.
-- Absolute film time supports late joins, a skipped reveal and arbitrary sampling.
local T=require(script.Parent.CaptureTiming)
local S={atlasId=0,smokeId=0,sparkId=0,slashId=0}
local V,F,A,H=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos,rad,exp=math.pi,math.sin,math.cos,math.rad,math.exp
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local function ramp(t,a,b) return T.ease((t-a)/(b-a)) end
local function hit(t,at,len) return t>=at and 1-ramp(t,at,at+len) or 0 end
local marks=T.steel
local last=marks.read
local slam=marks.land
local strikes=marks.strikes -- clockwise from the top, film frames
S.cues={{14,"ratchet",.53,1.22},{23,"field",.88,1.09},{34,"suction",.83,.82},
    {48,"drive",.68,1.18},{60,"suction",.84,1.43},{strikes[2],"rivet",1.14,.86},
    {strikes[4],"shear",.83,1.24},{strikes[3],"anvil",.87,.91},{strikes[1],"strike",1,1.08},
    {120,"drive",.79,.74},{133,"ratchet",.6,1.38},{144,"suction",.74,1.21},
    {slam,"quench",1,.86},{164,"chip",.66,.81},{181,"hone",.82,1.13},{198,"detent",.66,1.22}}
-- Frame, scale, XYZ, yaw pitch roll, camera azimuth/distance/height,
-- target offset Y, vertical FOV, bank, horizontal framing. Heights in studs.
local keys={
    {14,1.24,0,3.54,0,   5,-7,-2,  -7,10.22,3.46,0,45,-1,0},
    {20,1.21,0,4.35,-.11, 9,-7,-6, -16,9.43,2.1,.07,46,-2,0},
    {23,1.15,0,4.17,.08, 12,-4,-7, -21,8.48,1.09,.24,43,-3,0},
    {28,1.54,.12,6.37,-.35,-6,-12,4, -19,14.01,1.08,-.14,56,1,0},
    {34,1.49,.18,7.29,-.62,-13,-13,7, -11,17,3.52,-.72,53,4,0},
    {45,1.39,.12,7.52,-.15,-7,7,-4,  14,15.64,9.6,-.36,51,2,0},
    {55,1.36,-.21,7.31,.11,13,9,-7,   26,12.76,11.7,-.02,47,-5,-.51},
    {63,1.37,-.13,7.02,.52,18,4,1,    22,11.48,9.32,.19,45,-7,.16},
    {70,1.4,.07,6.78,.41, 5,-2,6,     19,11.86,7.42,.09,44,-2,.72},
    {75,1.46,0,6.57,.14,-7,-4,3,       28,10.21,6.41,.03,39,2,1.38},
    {78,1.48,-.44,6.53,0,-13,-5,7,     23,10.78,5.92,.17,42,4,1.1},
    {83,1.5,.1,6.43,.2,  4,-6,2,        1,13.2,5.26,-.33,46,1,-.28},
    {89,1.48,.06,6.29,.21,14,-3,-5,    -23,10.38,4.44,.05,40,-3,-1.34},
    {92,1.52,.46,6.42,.14,18,1,-8,     -22,11.57,5.23,.19,44,-5,-.86},
    {97,1.54,-.06,6.22,.08,-6,1,-3,    -11,13.01,5.54,-.72,46,-3,0},
    {101,1.56,0,5.94,.37,-11,-4,0,      1,11.11,3.15,-1.61,41,2,0},
    {104,1.6,0,6.54,.09,-6,-9,4,       10,13.36,2.59,-.76,45,3,0},
    {110,1.61,0,6.81,.16, 8,-9,-3,     16,10.44,5.62,1.35,44,1,.05},
    {113,1.66,0,6.15,.12, 9,-4,1,      11,12.58,5.28,.97,45,-2,0},
    {119,1.52,0,4.28,.35,-24,8,-9,      1,16.3,4.32,.04,47,-4,0},
    {123,1.63,0,5.37,.1,-11,6,-5,     -12,14.11,2.46,.01,46,1,0},
    {130,1.94,.06,10.33,-.28,104,-16,11, -15,17.92,1.25,-.47,56,6,0},
    {136,2.10,.19,13.66,-.16,256,-9,12, -9,19.73,3.8,-1.74,53,4,0},
    {142,2.13,.14,14.6,.12,333,-8,5,     1,19.36,9.38,-1.01,48,-2,0},
    {146,2.12,0,14.18,.11,357,1,1,        7,14.69,12.8,-.25,42,-3,0},
    {150,2.11,-.06,11.4,.4,372,5,-4,     13,10.9,12.68,-.46,41,-2,0},
    {153,2.01,0,6.98,.17,368,3,-2,       11,12.9,8.26,-.82,49,-2,0},
    {154,1.94,0,4.68,0,365,2,0,          9,14.58,6.81,-.78,52,0,0},
    {159,2.06,0,6.45,.09,352,-8,4,     -2,25.72,2.46,.24,59,3,0},
    {164,1.96,0,4.57,0,348,3,0,        -7,27.15,1.86,.43,54,1,0},
    {170,2.0,0,5.37,0,351,-6,-1.5,    -10,26.01,2.13,.28,49,0,0},
    {177,1.97,0,4.66,0,357,-5,0,        -8,23.08,3.1,-.12,44,-1,0},
    {188,1.97,0,4.66,0,367,-4,0,        -3,22.64,4.1,-.15,41,0,0},
    {198,1.97,0,4.66,0,361,-4,0,         4,22.46,5.53,-.08,40,0,0},
    {207,1.97,0,4.66,0,354,-4,0,         5,23.56,6.47,0,39,0,0},
}
local function slope(i,k,incoming)
    local l,m,r=keys[i-1],keys[i],keys[i+1]
    if not l or not r then return 0 end
    if k==4 then
        if m[1]==154 then return incoming and -2.52 or .72 end
        if m[1]==164 then return incoming and -.48 or .21 end
    end
    local x,y=(m[k]-l[k])/(m[1]-l[1]),(r[k]-m[k])/(r[1]-m[1])
    return x*y<=0 and 0 or 2*x*y/(x+y)
end
local function sample(f,aspect,shake)
    local i=2
    while i<#keys and keys[i][1]<f do i+=1 end
    local a,b=keys[i-1],keys[i]
    local dt=b[1]-a[1]
    local u=T.unit((f-a[1])/dt)
    local function k(j)
        return a[j]+T.ease(u)*(b[j]-a[j])+dt*u*(1-u)*((1-u)*slope(i-1,j,false)-u*slope(i,j,true))
    end
    local shiver=ramp(f,14,20)*(1-ramp(f,23,28))+.23*ramp(f,43,60)*(1-ramp(f,64,69))
    local rot=A(0,rad(k(6)+shiver*sin(f*2.7)*1.6),0)*A(rad(k(7)),0,rad(k(8)+shiver*cos(f*1.73)*2.1))
    local s=k(2)
    local x,y,z=math.abs(rot.RightVector.Y),math.abs(rot.UpVector.Y),math.abs(rot.LookVector.Y)
    local half=s*math.max(2.03*x+2.39*y+.16*z,1.815*x+2.155*y+.333*math.max(x,y)+.374*z)
    local gap=math.max(0,k(4)-half-.047)
    local pos=V(k(3)+.048*shiver*cos(f*2.36),half+gap+.047,k(5))
    local function kick(n) local t=f-n return t>0 and sin(t*1.31)*exp(-t*.38) or 0 end
    local impulse=shake and (.26*kick(23)+.54*kick(76)+.56*kick(90)+.64*kick(102)
        +.79*kick(112)+1.35*kick(slam)+.27*kick(164)) or 0
    local az,d=rad(k(9)),k(10)*math.max(1,.96/math.max(aspect,.3))
    local eye=V(sin(az)*d,k(11)+impulse*.29,cos(az)*d)
    local target=V(pos.X*.61+impulse*.21+k(15),pos.Y+k(12)-impulse*.2,pos.Z*.46)
    local camera=CFrame.lookAt(eye,target)*A(0,0,rad((shake and k(14) or 0)+impulse*1.66))
    return {cf=F(pos)*rot, camera=camera,size3=s,half=half,gap=gap,fov=k(13)+impulse*1.5}
end
-- Orientations relative to the print, hundredths of its scale, same as the
-- six machined profile layers. Orbit accelerates, overshoots, then brakes.
local function path(f,i)
    local n=strikes[i]
    local vertical=i%2==0
    local radius=vertical and 181 or 217
    local rest=-(i-1)*pi*.5
    local t=f-n
    if f>=n then return A(0,0,rest)*F(0,radius-4.1*sin(pi*T.unit(t/4)),6) end
    local u=T.unit((f-24)/38)
    local wind=(1-u)*(1+u*.88)
    local brake=T.unit((f-62)/8)
    local hold=1-ramp(f,n-11,n-7)
    local flying=1-T.unit(1+t/7)^2.45
    local spin=wind*8.46 + 1.12*(1-brake)^3
    -- Brake before the first latch. The remaining bars keep precessing.
    spin+=.39*sin((f-62)*.19)*ramp(f,62,72)*hold
    local a=rest+(spin+.18*sin(f*.22+i)*ramp(f,66,74))*flying
    local lift=ramp(f,24,44)
    local extra=158+90*(1-lift)+44*hold+32*cos(.18*f+i)
    local z=6+flying*(145*sin(a*1.95+f*.08+i*1.2)+72*cos(f*.17+i))
    local tilt=(1.34*cos(f*.173+i)+.45)*flying
    return A(0,0,a)*F(0,radius+extra*flying,z)*A(tilt,.23*flying*sin(a),.045*hold)
end
local function railPose(p,f,i)
    local axis=path(f,i)
    local k=p.size3*.01
    local dir=axis.Rotation
    local loc=axis.Position*k
    local cf=p.cf*(dir+loc)
    local size=(i%2==0 and 2.17 or 1.81)*p.size3
    local bottom=size*math.abs(cf.RightVector.Y)+(f<strikes[i]+6 and .66 or .2)*p.size3
    if cf.Y<bottom then
        loc+=p.cf:VectorToObjectSpace(V(0,bottom-cf.Y,0))
    end
    return {axis=dir+loc/k,dt=(f-strikes[i])/30,alpha=ramp(f,24,33),
        cf=p.cf*(dir+loc),half=size}
end
function S.pose(p,aspect,shake,match)
    local f=math.min(p.age*30+1e-6,last)
    local a=sample(f,aspect,shake)
    if f<26 then
        match(p,a,ramp(f,14,26))
    else
        p.cf,p.camera,p.size3,p.gap,p.half,p.fov=a.cf,a.camera,a.size3,a.gap,a.half,a.fov
    end
    p.rails={}
    for i=1,4 do p.rails[i]=railPose(p,f,i) end
    p.titleScale=1-ramp(f,12,21)
    if f>=112 then
        local v=ramp(f,177,185)
        p.titleScale=v+.19*sin(pi*ramp(f,179,187))-.065*sin(pi*ramp(f,187,194))
        p.titleDrop=-18*(1-v)
        p.titleAngle=-5*(1-v)
        p.ink=H("EFFDFF"):Lerp(H("79D3FF"),ramp(f,187,203))
    end
end

local function world(cf,x,y,z) return cf:PointToWorldSpace(V(x,y,z)) end
-- Each rail carries a pair of opposed poles. Sample its own earlier tip
-- positions to build a ribbon in world space, including during dropped frames.
local function sweep(draw,p,f,light)
    if f<24 or f>=118 then return end
    for i,rail in ipairs(p.rails) do
        local dt=f-strikes[i]
        local fade=rail.alpha*(1-ramp(dt,0,6))
        if fade<=.001 then continue end
        local q,s=rail.cf,p.size3
        local c=i%2==0 and "62EDFF" or "FFC179"
        for sign=-1,1,2 do
            local fitting=q*F(sign*(rail.half-.38*s),0,.025*s)
            draw.box("Pole",fitting,.53*s,.39*s,.46*s,"14243E",fade,metal,true)
            draw.box("Cap",fitting*F(0,0,.225*s),.49*s,.29*s,.055*s,"9CC7EB",fade,metal)
            for k=-1,1 do
                draw.box("Diode",fitting*F(k*.115*s,0,.268*s)*A(0,0,.41),.055*s,.21*s,.04*s,c,fade*light,neon)
            end
        end
        local glow=ramp(f,27,42)*(1-.68*ramp(f,62,71)*ramp(-dt,0,12))
        local prev=world(q,rail.half*.83,0,.27*s)
        local second=world(q,rail.half*.64,0,.2*s)
        for k=1,10 do
            local t=f-k*.56
            if t<25 then break end
            local past=railPose(sample(t,1.78,false),t,i)
            local tip=world(past.cf,past.half*.83,0,.27*s)
            local other=world(past.cf,past.half*.64,0,.2*s)
            local amt=fade*glow*light*(1-k/11)
            draw.line("Stream",prev,tip,(.062+.088*amt)*(1-k*.062),c,amt,neon)
            draw.line("Echo",second,other,.04,"E4FFFF",amt*.69,neon)
            prev,second=tip,other
        end
    end
end
-- Vortex of iron scale: grain lifts from the floor, follows a twisted field
-- line into the emulsion, and disappears edge-on just before the latches.
local function pull(draw,p,f,light)
    if f<13 or f>79 then return end
    for j=1,44 do
        local start=14+(j*13%27)
        local u=T.unit((f-start)/(22+j%16))
        if u<=0 or u>=1 then continue end
        local function along(t)
            local a=j*2.39996-4*t*t
            local r=(9.4+3.1*sin(j*4))*(1-t*t)
            local stop=world(p.cf,(j%2==0 and -1 or 1)*1.8*p.size3,sin(j)*2.1,-.28)
            local h=.18+(1.45+1.6*sin(j*3)^2)*sin(pi*t)
            return V(r*cos(a),h,r*sin(a))+stop*t*t
        end
        local v=along(u)
        local opacity=ramp(u,0,.16)*(1-ramp(u,.85,1))
        local w=.07+.14*sin(j*11)^2
        draw.box("Filings",F(v)*A(j+u*5,7*u,j*2-u*9),w,w*.46,w*2.24,"98BAD7",opacity,metal,true)
        draw.line("Thread",v,along(math.max(u-.043,0)),.033,j%3==0 and "FFDA79" or "A5FAFF",opacity*u*light,neon)
    end
end
local function contact(a,i)
    return a.cf*A(0,0,-(i-1)*pi/2)*F(0,(i%2==0 and 1.81 or 2.17)*a.size3,.23*a.size3)
end
local contacts={}
for i,n in ipairs(strikes) do contacts[i]=contact(sample(n,1.78,false),i) end
-- Pressure escapes both ends of a seam. A localised elliptical bow wave
-- detaches from the rail, in the contact plane, and breaks into segments.
local function weld(draw,p,f,i,light)
    local t=f-strikes[i]
    if t<0 or t>=21 then return end
    local at=contacts[i]
    local u=T.unit(t/14)
    local s=1-(1-u)^2.8
    local color=i%2==0 and "92F8FF" or "FFD59D"
    if u<1 then
        local r=(.18+4.32*s)
        for k=0,21 do
            local function arc(j)
                local a=j*pi/11
                return world(at,cos(a)*r*1.26,.9*r*sin(a)+s*1.4,.19+s*sin(a)*1.53)
            end
            local q=arc(k)
            local alpha=light*(.74+.23*sin(k*7.66))*(1-u)^1.66
            if q.Y>0 then
                draw.line("Bow",q,arc(k+1-.32*u),(.035+.128*(1-u)),color,alpha,neon)
            end
        end
        local edge=contact(p,i)
        local length=p.rails[i].half
        for sign=-1,1,2 do
            local line=edge*F(sign*length*s*.5,0,.095)
            draw.box("Weld",line,.26+length*s,.24*(1-u),.07,"FFFFFF",light*(1-u),neon)
            local flare=edge*F(sign*length*s,0,.13)
            draw.box("SeamFlare",flare*A(0,0,.52*sign),.18,1.41*(1-u),.06,color,light*(1-u),neon)
        end
    end
    local v=t/21
    for j=1,14 do
        local sign=j%2==0 and 1 or -1
        local wind=sin(j*3.47+i*6)
        local a=world(at,sign*(.75+j%4*.53),0,0)
        local velocity=at:VectorToWorldSpace(V(sign*(2+j%7),2.64+2.86*wind,3*cos(j*61)))
        local q=a+velocity*(1-(1-v)^2)-V(0,v*v*4,0)
        if q.Y>.15 then
            local cf=F(q)*A(j+v*11,i+v*2,j*v*1.5)
            if j%2==1 then draw.box("Chip",cf,.135,.073,.22,"B0CEEF",1-v^3,metal) end
            draw.line("Spark",q,q-velocity*(1-v)*.135,.045*(1-v)+.014,j%3==0 and "FFD35E" or color,light*(1-v),neon)
        end
    end
end
-- Front on the tangent plane, with hinged ground chips under the shock.
local function wake(draw,f,n,len,radius,light,offset)
    local u=(f-n)/len
    if u<=0 or u>=1 then return end
    local s=1-(1-u)^2.6
    local intensity=(1-u)^1.56
    local prev
    for j=0,40 do
        local a=j*pi/20+offset
        local r=s*radius*(1+.022*sin(7*a+.2*f))
        local tip=V(cos(a)*r,.13+.38*intensity*sin(a*5)^2,sin(a)*r)
        if prev then
            draw.line("Wake",prev,tip,.06+.21*intensity,offset==0 and "AAFAFF" or "72A4FF",light*intensity,neon)
            if n==slam and j%2==0 then
                local cf=F(tip.X,.24+.43*intensity,tip.Z)*A(0,-a,0)*A(.16,0,1.21*intensity)
                draw.box("Crust",cf,.57,.17,1.05+.43*cos(j*4),"324666",intensity,metal,true)
            end
        end
        prev=tip
    end
end
local function ground(draw,f,light)
    if f<slam or f>=203 then return end
    for i=1,48 do
        local n=f-slam-i%6*.54
        local v=n/(26+(i*7)%20)
        if v<0 or v>1 then continue end
        local r=(6+(i*3.83)%11)*(1-(1-v)^2)
        local theta=i*2.39996
        local y=.46+(12+24*sin(i)^2)*v*(1-v)
        local cf=F(2.1*cos(theta)+r*cos(theta),y,.75+.68*r*sin(theta))*A(i*.4+n*.12,i+n*.07,i+n*.3)
        local w=(.14+.24*sin(i*8)^2)*(1-v^3)
        draw.box("Shard",cf,w,.64*w,1.8*w,i%3==0 and "334766" or "A8C6DC",1-v^3,metal,true)
        local tail=cf.Position+V(-cos(theta)*.87,1.64*v-.83,-.53*sin(theta))
        draw.line("Spark",cf.Position,tail,.044,i%4==0 and "FFB759" or "ACFFFF",light*(1-v)^2,neon)
    end
end
local function glint(draw,p,f,light)
    if f<112 then return end
    local s=p.size3
    for i=0,3 do
        local upright=i%2==1
        local w=upright and 2.155 or 1.815
        local axis=p.cf*A(0,0,-pi*.5*i)*F(0,(upright and 1.815 or 2.155)*s,.188*s)
        -- Cold-worked face: two polished ribbons grow from the centre,
        -- separating a midnight enamel channel from the fine bevel.
        local b=ramp(f,112,123)
        local span=(w-.27)*b
        for sign=-1,1,2 do
            local edge=axis*F(sign*span*s*.5,0,.013*s)
            draw.box("Damask",edge,span*s,.133*s,.05*s,"142B48",b,metal,true)
            draw.box("BrightCut",edge*F(0,.067*s,.022*s),span*s,.043*s,.031*s,"F1FDFF",b,metal)
            draw.box("Ribbon",edge*F(0,-.037*s,.028*s),span*s,.026*s,.026*s,"76E7FF",b*light*.71,neon)
            for j=1,3 do
                local notch=axis*F(sign*s*(span-.09*j),0,.068*s)*A(0,0,.37*sign)
                draw.box("Milling",notch,s*.04,s*.134,.043*s,j==1 and "5BD1FF" or "D9EEFF",b,metal)
            end
        end
        local bezel=axis*F(0,0,.055*s)*A(0,0,pi/4+pi*(1-b))
        draw.box("Boss",bezel,.194*s,.194*s,.097*s,"1E3553",b,metal,true)
        draw.box("Seal",bezel*F(0,0,.065*s),.114*s,.114*s,.041*s,"C9F8FF",b*light,neon)
        local run=ramp(f,113+i*2,129)+ramp(f,171+3*i,189+3*i)
        local t=run%1
        local pos=axis*F((2*t-1)*s*w,0,.125*s)*A(0,0,-.35)
        draw.box("Glide",pos,.51*s,.2*s,.05,"ECFFFF",sin(pi*t)*light,neon)
        draw.box("Bead",pos*F(.3*s,0,0),.033*s,.23*s,.08,"D1F8FF",sin(pi*t)*light,neon)
        local dew=sin(pi*ramp(f,176+i*5,188+i*5))
        for j=0,1 do
            draw.box("Star",axis*F(w*s,0,.36*s)*A(0,0,j*pi/2+.24+dew*.36),
                s*dew*(j==1 and 1.62 or .88),.044,.05,"F7FFFF",dew*light,neon)
        end
    end
end

-- Thicker flying billets cool into a narrower, channelled steel frame.
-- This shell stays on the back of the photo during its overhead turn.
local function billet(draw,p,f,light)
    if f<24 then return end
    for i,bar in ipairs(p.rails) do
        local c=bar.cf
        local s=p.size3
        local amt=bar.alpha
        local r=1-ramp(f,strikes[i],strikes[i]+6)
        local span=bar.half-.14*s
        local length=span*2
        local w=s*(.355+.167*r)
        local h=s*(.199+.15*r)
        local plate=c*F(0,0,-.17*s-h*.45)
        local tint=i%2==0 and "6BE6FF" or "FFC285"
        draw.box("Forging",plate,length,w,h,"344662",amt,metal,true)
        draw.box("MillBack",plate*F(0,0,-.52*h),length-.25*s,w*.66,.034*s,"779ABD",amt,metal)
        for sign=-1,1,2 do
            local land=plate*F(0,w*.426*sign,.44*h)
            draw.box("Flute",land*A(sign*.48,0,0),length,.084*s,.15*s,"BAD7F8",amt,metal,true)
            if r>.002 then
                draw.box("HotEdge",land*F(0,.096*sign*s,.061*s),length,.036*s,.061*s,tint,amt*r*light,neon)
                for k=1,3 do
                    local at=plate*F(sign*span*(.19+k*.138),0,.19*s)
                    draw.box("Rib",at*A(0,0,sign*.31),.075*s,w*.997,.41*s,k==1 and "AEC2CD" or "496785",amt*r,metal)
                end
            end
        end
    end
end
-- The upper corners drag two curved signatures through the air on launch.
-- Their polarity reverses as the entire field is driven to ground.
local function remanence(draw,p,f,light)
    if f<121 or f>=156 then return end
    local strength=light*ramp(f,121,127)*(1-ramp(f,137,143)+ramp(f,145,151))*(1-ramp(f,152,156))
    if strength<.005 then return end
    for i=-1,1,2 do
        for sign=-1,1,2 do
            local function corner(a)
                return world(a.cf,i*1.815*a.size3,sign*2.155*a.size3,.22*a.size3)
            end
            local q=corner(p)
            local length=sign<0 and 12 or 9
            for k=1,length do
                local prev=corner(sample(math.max(121,f-k*.48),1.78,false))
                local a=(1-k/(length+1))^1.46
                draw.line("ArcTrack",q,prev,.04+.18*a,sign<0 and "89E2FF" or "FFFFFF",strength*a*.81,neon)
                q=prev
            end
        end
    end
end
-- Pale centre travelling along the bevel, tips form a narrow four-point glint.
local function polish(draw,p,f,light)
    if f<175 or f>=202 then return end
    local s=p.size3
    local u=ramp(f,175,199)
    for x=-1,1,2 do
        for y=-1,1,2 do
            local at=p.cf*F(x*s*1.815,y*s*2.155,.44*s)
            local v=(.24*x-.13*y+.5-u)/.15
            local b=math.max(0,1-v*v)*light
            for j=0,3 do
                local r=at*A(0,0,(j%2)*pi*.5+math.floor(j/2)*.77+.22*u)
                local d=j<2 and 2.23 or .73
                draw.box("Scintilla",r,d*b,.052,.045,"FFFFFF",b,neon)
            end
        end
    end
end


function S.draw(draw,p,options)
    local f=math.min(last,p.age*30+1e-6)
    local light=options.flash and 1 or .36
    local build=ramp(f,14,22)*(1-ramp(f,23,29))
    local coil=ramp(f,24,64)*(1-ramp(f,101,118))
    local vacuum=ramp(f,127,150)*(1-ramp(f,153,155))
    local snap=hit(f,23,10)
    local stamp=hit(f,slam,16)
    local arc=0
    p.lamp=F(0,.92+p.gap*.7,-1.34)
    for i,n in ipairs(strikes) do
        local w=hit(f,n,8)
        if w>0 then p.lamp=contacts[i]*F(0,.41,1.1) end
        arc+=w
        weld(draw,p,f,i,light)
    end
    p.dark=light*(.16*build+.19*coil+.31*vacuum+.20*ramp(f,155,161)*(1-ramp(f,164,188)))
    p.power=.42+light*(.74*build+3.46*snap+.8*coil+3.8*arc+6.6*stamp+.86*sin(pi*ramp(f,171,193)))
    p.flare=options.flash and (.145*hit(f,23,5)+.058*arc^2+.32*hit(f,slam,6)) or 0
    p.spill=H("408FFF"):Lerp(H("B2F6FF"),math.max(snap,arc,stamp))
    if f>171 and f<199 then
        local k=ramp(f,171,199)
        p.lamp=p.cf*F((k-.5)*12,2.4-5*k,1.44)
    end
    pull(draw,p,f,light)
    billet(draw,p,f,light)
    remanence(draw,p,f,light)
    polish(draw,p,f,light)
    sweep(draw,p,f,light)
    wake(draw,f,23,21,14.4,light,0)
    wake(draw,f,slam,28,21,light,0)
    wake(draw,f,slam+4,32,17,light,.41)
    ground(draw,f,light)
    glint(draw,p,f,light)
end
local root="rbxasset://textures/particles/"
function S.emitters(rig,base,options)
    local fired={}
    local sources={}
    local previous=-1
    local function release()
        for _,o in ipairs(sources) do o:Destroy() end
        table.clear(sources)
    end
    local function burst(cf,name,count,color0,color1,scale,life,speed,glow,drag,rise,atlas,mask)
        local at=Instance.new("Part")
        at.Name="MagneticVent"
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
        if mask and mask>0 then
            e.Texture="rbxassetid://"..mask
        elseif atlas and S.atlasId>0 then
            e.Texture="rbxassetid://"..S.atlasId
            e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8
            e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
            e.FlipbookStartRandom=false
            color0,color1="D4FDFF","406497"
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
        local f=p.age*30+1e-6
        if f>=last then release() return end
        local function cue(key,frame)
            if fired[key] or f<frame then return false end
            fired[key]=true
            return previous<frame and f-frame<6
        end

        if cue("pulse",23) then
            for sign=-1,1,2 do
                burst(F(sign*1.72,.44,.17)*A(0,0,-1.32*sign),"smoke_main",4,"D8ECFF","6083AD",3.1,.69,12,.2,1.4,.15)
            end
            if S.slashId>0 then
                burst(F(0,4.2,-.44),"Flux",2,"DBFFFF","6083AD",14,.4,.02,.66,0,.17,false,S.slashId)
            end
        end
        for i,n in ipairs(strikes) do
            if cue("seam"..i,n) then
                local cf=contacts[i]
                if S.sparkId>0 then
                    burst(cf,"ContactCut",1,"FFFCE1","FFBB6D",8,.23,.02,.93,0,0,false,S.sparkId)
                end
                if S.slashId>0 then
                    burst(cf,"SeamAir",1,"DAFDFF","559ADD",9,.39,3,.54,1,.28,false,S.slashId)
                end
                for sign=-1,1,2 do
                    local jet=cf*F(sign*1.6,0,0)*A(.14,0,-sign*1.12)
                    burst(jet,"fire_sparks_main",10,"FFFCD4","FF882A",1.3,.57,22,.86,1.93,-10)
                    burst(jet,"smoke_main",2,"DBF4FF","6981B2",2.43,.54,9,.12,2,.17,true)
                end
            end
        end
        if cue("floor",slam) then
            for side=-1,1,2 do
                local port=F(2.07*side,.36,.15)*A(.15,0,-1.36*side)
                burst(port,"smoke_main",8,"DEC8AC","746565",6.4,1.2,21,.06,1.5,.57,false,S.smokeId)
                if S.sparkId>0 then
                    burst(port,"GroundCut",1,"FFDBA9","E49B62",14,.31,.11,.73,1,1,false,S.sparkId)
                end
                burst(port,"fire_sparks_main",13,"FFFDDD","FFA060",1.84,.87,25,.75,1.45,-11)
                for j=1,3 do
                    local cf=F(side*(1.9+j*.33),.62,-1.8-j*.52)*A(-.33,0,side*(j*.38-1.42))
                    burst(cf,"smoke_main",3,"DBFFFF","5684C4",7+j,1.49,15,.35,1.64,1.8,true)
                end
                burst(F(1.48*side,.64,1.93)*A(.16,0,-.48*side),"smoke_main",4,"CCD7EA","778494",7.1,1.22,8,.06,1.3,1,false,S.smokeId)
            end
        end
        previous=f
    end
end
return S
