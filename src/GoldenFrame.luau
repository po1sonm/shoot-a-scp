-- GOLDSTRIKE • terminal tier five only. Absolute time from the metallic handoff.
-- Local Y follows the hit-plane normal. The +Z face of the print faces the lens.
local T=require(script.Parent.CaptureTiming)
local G={atlasId=0}
local V,F,A,H=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos,rad,exp=math.pi,math.sin,math.cos,math.rad,math.exp
local neon,metal=Enum.Material.Neon,Enum.Material.Metal
-- Only the resident mix consumes these accents. A synced master mutes the bus.
-- Intercepted markers are not replayed after a seek or a missed render frame.
G.accents={
    {14,"ratchet",.8,1.31},{56,"detent",.75,1.16},{60,"detent",.71,1.29},
    {66,"land",.9,.94},{80,"chip",.54,1.16},{86,"suction",.96,1},
    {105,"ratchet",.88,1.23},{126,"drive",1,1},{135,"land",.91,.73},
    {T.gold.crest*30,"iris",1,1},{166,"chip",.37,1.52},{191,"detent",.44,1.12},
}
local function ramp(t,a,b) return T.ease((t-a)/(b-a)) end
local function pulse(t,width)
    return t>=0 and 1-ramp(t,0,width) or 0
end

-- The camera sweeps right through the last steel detent. A first, low
-- explosion launches the gilded print towards camera. The second move
-- passes very close to the image and reveals the machine behind the print.
-- frame, size, X, height of centre, Z, yaw, pitch, roll, camera azimuth,
-- distance, camera height, aim offset, vertical lens, bank
local keys={
    {  0,1.278, 0,3.31,0,14,4,3, 18,9.25,2.77,.05,49,-2.97},
    {  9,1.29,0,3.38,0,10,0,-1,21,9.9,3.1,.19,47.7,-1},
    { 16,1.48,-.10,4.24,.19,5,-5,-6,20,10.6,2.95,.22,47,1},
    { 21,1.56,-.11,4.34,.32,-4,-7,-9,16,10.1,2.35,.14,46,2},
    { 25,1.41,.03,3.66,.47,-7,4,-4,10,8.5,1.61,.12,44,1},
    { 27,1.34,.06,3.19,.58,-3,8,0,7,7.36,1.25,.04,43,0},
    { 30,2.06,.09,6.20,.85,16,-7,7,3,9.74,2.38,-.16,49,-2},
    { 35,2.72,-.06,9.32,.82,25,-13,10,-4,14.4,4.7,-.85,52,-3.3},
    { 42,2.84,-.23,10.55,.18,4,-10,2,-9,20.7,6.54,-1.2,51,-1.4},
    { 51,2.64,-.24,9.88,-.36,-23,-2,-6,-12,24.5,7.85,-1.06,49,1.6},
    { 61,2.36,-.10,7.14,-.25,-28,3,-4,-12,25.9,8.24,-.46,47,1},
    { 66,2.27,0,5.38,-.17,-22,5,0,-11,26.2,7.51,.06,46,0},
    { 72,2.29,.06,6.20,-.13,-13,0,3,-9,25.9,6.94,.37,46,-.6},
    { 80,2.32,0,5.50,0,-8,-4,0,-6,25.3,6.46,.65,45,0},
    { 91,2.39,-.06,6.56,.09,-6,-4,-4,-2,24.4,5.7,.58,44,1.1},
    {101,2.51,-.14,7.05,.19,-11,-7,-7,3,22.3,5.3,.57,43,2.6},
    {108,2.49,-.07,6.95,.37,-9,-5,-6,6,16.9,5.9,.45,42,3.1},
    {114,2.27,0,6.13,.53,4,1,-1,7,9.63,6.22,.58,41,1.2},
    {118,2.04,0,4.98,.65,8,5,1,7,6.27,5.86,.97,37,-1},
    {119,2.00,0,4.73,.65,8,6,0,7,6.14,5.64,.98,36,-1.5},
    {122,2.53,-.01,7.02,.52,3,-2,-4,4,12.4,9.1,1.06,46,-2.8},
    {129,2.79,-.08,8.57,.14,-11,-8,-6,-1,23.5,13.3,2.55,53,-2},
    {135,2.45,-.03,5.80,0,-16,3,0,-5,26.5,10.6,4.11,52,0},
    {141,2.30,.04,5.98,0,-12,0,1,-7,26.05,7.62,4.43,51,1.1},
    {148,2.22,0,5.26,0,-7,-4,0,-6,24.9,5.41,4.34,50,0},
    {154,2.29,0,5.5,0,-3,-5,-1,-4,24.3,4.02,4.1,50,-.65},
    {164,2.32,0,5.53,0,4,-4,0,0,24.1,3.87,3.25,48,0},
    {176,2.30,0,5.47,0,7,-4,0,5,23.9,5.29,1.55,46,.55},
    {185,2.27,0,5.39,0,1,-4,0,4,25.4,6.84,.26,40.5,0},
    {192,2.26,0,5.39,0,-7,-4,0,2,26.8,7.44,.09,39,0},
}
-- Share the physical steel rig and its tangents with SilverPrint at the seam.
-- Blend clearance, not the height of the centre (a tilted corner must never sink).
function G.match(p,hand,weight)
    local cf=p.cf:Lerp(hand.cf,weight)
    local s=p.size3+(hand.size3-p.size3)*weight
    p.size3=s
    local trim=p.stage==4 and .27*T.ease(p.u/.23) or .27
    p.half=s*((1.76+trim)*math.abs(cf.RightVector.Y)+(2.12+trim)*math.abs(cf.UpVector.Y)
        +.16*math.abs(cf.LookVector.Y))
    p.gap+=(hand.gap-p.gap)*weight
    p.cf=cf.Rotation+V(cf.X,p.half+p.gap+.047,cf.Z)
    p.camera=p.camera:Lerp(hand.camera,weight)
    p.fov+=(hand.fov-p.fov)*weight
end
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
        if m==27 or m==66 or m==119 or m==135 or m==148 then
            return if left then (m==27 and -.35 or m==66 and -.44 or m==119 and -.3 or m==135 and -.57 or -.15)
                else (m==27 and 1.14 or m==66 and .28 or m==119 and .86 or m==135 and .22 or .09)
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
    local f=math.min(T.gold.length*30,p.age*30+.000001)
    local s=sample(f)
    local size=s(2)
    local rot=A(0,rad(s(6)),0)*A(rad(s(7)),0,rad(s(8)))
    local half=size*(2.03*math.abs(rot.RightVector.Y)+2.39*math.abs(rot.UpVector.Y)+.16*math.abs(rot.LookVector.Y))
    local gap=math.max(0,s(4)-half-.047)
    local pos=V(s(3),half+gap+.047,s(5))
    p.size3,p.half,p.gap,p.cf=size,half,gap,F(pos)*rot
    local kick=0
    if shake then
        for _,n in ipairs({27,66,119,135,148}) do
            local d=f-n
            if d>=0 then kick+=sin(d*1.14)*exp(-d*.21)*(n==66 and .32 or n==135 and .34 or n==148 and .57 or 1) end
        end
    end
    local a,d=rad(s(9)),s(10)*math.max(1,.95/math.max(.3,aspect))
    local eye=V(sin(a)*d,s(11)+kick*.34,cos(a)*d)
    local focus=V(pos.X*.64+.16*kick,pos.Y+s(12)-.21*kick,pos.Z*.22)
    p.camera=CFrame.lookAt(eye,focus)*A(0,0,rad(s(14)*(shake and 1 or 0)+1.55*kick))
    p.fov=s(13)+kick*1.3
    p.gild=.21*ramp(f,1,25)+.38*ramp(f,24,46)+.41*ramp(f,46,73)
    -- Set the name on the first growth, lift it through the pull-out, then settle.
    if f<27 then
        p.titleScale=1-ramp(f,13,22)
    else
        local u=f-27
        p.title="GOLDEN FRAME"
        -- Let the physical nameplate clear the lower third on both close passes.
        local iris=ramp(f,125,132)
        local wide=ramp(f,127,136)*(1-ramp(f,157,175))
        p.titleScale=(ramp(u,3,8)+.22*sin(pi*ramp(u,3,13))-.062*sin(pi*ramp(u,13,19)))
            *(1-ramp(f,105,117)*(1-iris))
            +.15*sin(pi*ramp(f,125,137))+.083*sin(pi*ramp(f,148,155))
        p.titleAngle=-4*sin(pi*ramp(u,3,13))+1.5*sin(pi*ramp(f,125,139))
        p.titleDrop=10*(1-ramp(u,3,8))+15*wide
        p.ink=H("FFFDE1"):Lerp(H("FFB21B"),ramp(u,0,9)):Lerp(H("FF7449"),ramp(f,111,125)*(1-ramp(f,154,184)))
    end
    return p
end

-- Distinct shock fronts: fractured hot ground under the blast, then a short
-- travelling pressure ridge under the falling stamp. Never a persistent hoop.
local function front(draw,t,start,brightness)
    local stamp=start~=27
    local age=t-start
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
        local t=(f-27-(j*7%13)*.61)/30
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
        local k=ramp(f,29+5*i,47+6*i)
        if k<=0 then continue end
        local frame=p.cf*A(0,0,a)*F(0,(i%2==0 and 2.16 or 1.8)*s,.228*s)
        local stamp=sin(pi*ramp(f,60,70))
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
        local sweep=ramp(f,68+i*4,89+i*4)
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
        local n=(f-32-(side==1 and 4 or 0))/24
        if n>0 and n<1.38 then
            local old=path(T.unit(n))
            for j=1,13 do
                local q=path(T.unit(n-j*.028))
                local w=1-j/14
                draw.line("Molten",old,q,w*.185,j<5 and "FFFEDE" or "FFA116",w*intensity,neon)
                old=q
            end
        end
        local age=f-(side==1 and 60 or 56)
        local spark=pulse(age,9)+pulse(age-92,12)
        if spark>0 then
            local ax=F(finish)*p.cf.Rotation*A(0,0,.2*side+.38*spark)
            draw.box("Assay",ax,3.8*spark,.066,.052,"FFFBE3",intensity*spark,neon)
            draw.box("Assay",ax,.062,1.88*spark,.061,"FFF3BB",intensity*spark,neon)
        end
    end
    if f<120 or f>178 then return end
    for j=1,24 do
        local t=T.unit((f-120-j%8)/(27+j%15))
        local k=.087*sin(t*pi)
        local x=(j%2==0 and 1 or -1)*(3.51+sin(j*3.7)^2*5+2*t)
        local y=(2.7+6.6*sin(j*9)^2)*4*t*(1-t)
        local z=sin(j*1.167)*4
        draw.box("Flake",F(x,y,z)*A(9*t,7*t+j,3*j+8*t),k*1.3,k*.32,k*2.7,"FFCF40",intensity*sin(t*pi),neon)
    end
end
-- The four blue catches remain on the SAME rails across the cut. Their
-- enamel heats, ejects small dark negatives and seats in the new gold mount.
function G.catches(draw,p,intensity)
    local f=p.stage==4 and (p.u-1)*67 or p.age*30
    if f< -21 or f>=65 then return end
    for j=0,3 do
        local x=(j==0 or j==3) and 1 or -1
        local y=j<2 and 1 or -1
        local age=f+19-j*3
        local attach=ramp(age,0,5)
        local kick=sin(pi*ramp(age,3,11))
        local k=attach*(1-ramp(f,32+j*5,45+j*5))
        if k<=.002 then continue end
        local s=p.size3
        local hot=ramp(f,3+j*3,20+j*2)
        local cf=p.cf*F(x*1.815*s,y*2.155*s,(.29+.48*(1-attach))*s)*A(0,0,pi*(.25+.75*(1-attach)))
        local w=s*(.47+.086*kick+.061*hot)
        draw.box("Socket",cf,w,w,.167*s,"172841",k,metal,true)
        draw.box("Rim",cf*F(0,0,s*.094),w*.79,w*.79,s*.082,H("DBFBFF"):Lerp(H("FFAC25"),hot),k,metal)
        draw.box("PrismLock",cf*F(0,0,s*.15),w*.54,w*.54,s*.096,H("28CCFF"):Lerp(H("FFBE1C"),hot),k*intensity,neon)
        local size=(kick+sin(pi*hot))*k
        for n=0,1 do
            draw.box("RayLock",cf*F(0,0,.21*s)*A(0,0,n*pi/2+age*.042),2*size,.047,.05,"FFFDF4",size*intensity,neon)
        end
    end
end

-- Travel in front only at the lateral extremes. Folded black and gold
-- negatives wind around the silver frame and are pulled into the press.
local function negatives(draw,p,f,light)
    if f<3 or f>129 then return end
    local energy=ramp(f,3,21)*(1-ramp(f,108,128))
    local cast=sin(pi*ramp(f,27,73))
    local gather=ramp(f,82,117)
    local offset=.065*f+.89*ramp(f,16,30)+2.16*gather
    local pos=p.cf.Position
    for i=1,26 do
        local k=(i-1)%13
        local sign=i>13 and 1 or -1
        local t=offset+2*pi*k/13+.18*sign
        local h=sin(t)
        local x=cos(t)
        local a=energy*(.67+.33*sin(i*7.13)^2)
        local r=(1.03+.09*sin(i*2.44)+.69*cast-.31*gather)*p.size3
        local q=V(2.84*x*r,(2.43*r+.2)*h+sign*.53*r*x,
            -1.08+sign*(.57+1.93*sin(t+sign*.78))*r)
        local cf=F(pos+q)*A(t*2+sign,i+.54*t,t+.57*i)
        -- Keep a clear vertical gate for the actual SCP, also during the macro.
        if q.Z>-.37 and math.abs(q.X)<p.size3*2.17 then
            a*=ramp(math.abs(q.X)/p.size3,1.91,2.17)
        end
        if a<.02 or (q+pos).Y<.3 then continue end
        local w=(.38+.44*sin(1.13*i)^2)*r*.64
        draw.box("Negative",cf,w*1.3,w*.73,w*.24,i%4==0 and "FFDF33" or "1D1731",a,metal)
        draw.box("Lip",cf*F(0,w*.29,w*.135),w*1.28,w*.15,w*.08,"FFC324",a*light,neon)
        if i%2==1 then
            draw.box("Perforation",cf*F(.26*w,-.033*w,.13*w),w*.47,w*.33,w*.072,"FFE088",a,metal)
        end
    end
end

-- The old contact press is revealed as the shutter of an enormous camera.
-- Clockwork brass, navy enamel, then the split iris exposes a blue element.
local function corona(draw,f,light)
    if f<118 or f>=185 then return end
    local lift=ramp(f,119,145)
    local close=ramp(f,158,183)
    local bloom=sin(pi*ramp(f,135,152))
    local gate=ramp(f,125,133)*(1-ramp(f,167,182))
    local exposure=pulse(f-148,9)
    local open=ramp(f,136,146)*(1-ramp(f,146,148))+ramp(f,148,155)*(1-close)
    local tilt=.41*(1-lift)-.073*bloom+.18*close
    local hub=F(0,4.0+12.75*lift+1.04*bloom-11*close,-6.91-3*close)*A(tilt,.11*sin(.123*f)*(1-close),0)
    local function panel(name,cf,x,y,z,c,glow)
        draw.box(name,cf,x,y,z,c,gate*(glow and light or 1),glow and neon or metal,not glow)
    end
    -- A rising pair of telescoping armatures. The outside leaves move before
    -- the central cam clears the photo, as in the two-stage reference reveal.
    for side=-1,1,2 do
        local swing=ramp(f,120,139)
        local arc=sin(pi*ramp(f,126,150))
        local release=ramp(f,152,174)
        local bank=hub*F(4*side,-.74,-.21)*A(0,side*(.8-.92*swing+.63*close),
            side*(.18+arc*.22-.24*lift+.23*release-.83*close))
        local hinge=bank*F(4.5*side,0,0)
        panel("Bridge",hinge,9.3,1.61,1.57,"182449")
        panel("Gasket",hinge*F(0,.63,.88),9.2,.35,.3,"FFAC26")
        for j=0,5 do
            local t=f-118-j*1.36
            local up=ramp(t,0,13)
            local shut=ramp(t,36,55)
            local k=up*(1-shut)
            if k<=.002 then continue end
            local len=(12.93-j*.75+.56*cos(2.4*j))*k
            local w=(2.21-.116*j)*k
            local a=.597-j*.294+.37*(1-up)+.14*sin(pi*ramp(t,6,25))-.5*shut
                +.18*sin(pi*ramp(t,22,41))
            local axle=bank*F(side*(.33+j*.47),.9-.38*j,-j*.22)*A(0,-side*.1,side*a)
            local blade=axle*F(side*len*.5,0,0)*A(-1.38*(1-up)-1.12*shut+.18*sin(t*.16+.81*j),0,0)
            local progress=ramp(t,7,23)
            local fin=blade*F(side*len*.5,0,0)*A(0,0,side*pi/4)
            local solid=math.min(1,2*k)
            draw.box("IrisBrass",blade,len,w,.62,"172449",solid,metal,true)
            draw.box("IrisGold",blade*F(0,w*.29,.302)*A(-.23,0,0),len,w*.34,.24,"FFB622",solid,metal)
            draw.box("IrisTip",fin,w*.72,w*.72,.6,"FFCA44",solid,metal)
            draw.box("Kite",fin*F(0,0,.32),w*.46,w*.46,.24,"2C3662",solid,metal)
            draw.box("Halo",fin*F(0,0,.48),w*.23,w*.23,.11,"FFE48D",light*k,neon)
            draw.box("IrisVane",blade*F(0,-.071*w,.282),len*.85,w*.34,.21,"375598",solid,metal)
            draw.box("IrisBurn",blade*F(0,-.34*w,.35),len,w*.085,.12,"FFF9C5",light*k,neon)
            draw.box("IrisSweep",blade*F(side*len*(progress-.5),0,.495)*A(0,0,.33),.27,w,.1,
                "FFFCD8",light*k*sin(pi*progress),neon)
            draw.box("IrisRay",axle*F(side*len*.6,0,-.82),len*1.69,w*.51,.17,"FFCA45",k*light*.4,neon)
        end
    end
    if gate<=.002 then return end
    local scale=.73+.27*lift-.44*close
    local drive=.76*(1-lift)+.48*open-.43*close
    for i=0,11 do
        local axis=hub*A(0,0,i*pi/6+drive)
        local glare=sin(pi*ramp(f,133+i%4,172-i%5))
        local l=(i%2==0 and 24 or 31)*glare
        local halo=axis*F(0,.61*l,-4)*A(-.23-.13*sin(i),0,0)
        draw.box("Beam",halo,2.4*glare,l,.15,"FFBE2F",glare*light*.45,neon)
        draw.box("BeamCore",halo*F(.63*glare,0,.14),.12,l,.18,"FFF299",glare*light*.77,neon)
        local base=axis*F(0,4.26*scale,0)
        panel("Drum",base,2.41*scale,2.31*scale,1.92,"121C39")
        panel("Flange",base*F(0,.8*scale,.9),2.72*scale,.46*scale,.61,"FFBE2C")
        panel("Bolt",base*F(0,.04,1.04)*A(0,0,pi/4),.49,.49,.32,"D9911E")
        panel("Index",base*F(0,-.64,1.1),1.37*scale,.12,.17,i%3==0 and "7EEAFF" or "FFF2A5",true)
        local leaf=axis*F(0,3.54*scale,.51)*A(0,0,.18+open*.85)
        panel("Aperture",leaf*F(0,-1.37*scale,.013*i),1.61*scale,3.11*scale,.28,i%2==0 and "335498" or "202D5B")
        panel("BladeEdge",leaf*F(.73*scale,-1.4*scale,.17+.013*i),.12,2.97*scale,.17,"FFDA69")
        if i%2==0 then
            local spoke=axis*F(0,4.56*scale,0)*A(0,0,-.25)
            panel("Spur",spoke*F(0,.89,0),.73,2.45,.78,"B25719")
            panel("SpurGold",spoke*F(0,1,.43),.41,2.4,.28,"FFDB6B")
        end
    end
    for n,color in ipairs({"97F7FF","244CAB","141638","FFAF1C","FFFCDB"}) do
        local w=({6.52,5.83,4.71,3.17,2.46})[n]*scale
        for j=0,1 do
            panel("Glass",hub*F(0,0,.063*n)*A(0,0,pi/4*j),w,w,.073,color,n==1 or n>=4)
        end
    end
    local star=sin(pi*ramp(f,144,157))
    if star>0 then
        for j=1,4 do
            draw.box("LensStar",hub*F(0,0,1.51)*A(0,0,pi*j/4+star*.23),star*(j==4 and 23 or 11),
                .21*star,.12,"FFF3C5",star*light,neon)
        end
        draw.box("LensFlash",hub*F(0,0,1.3)*A(0,0,f*.079),4.3*exposure,4.3*exposure,.13,"FFEFB7",light*exposure,neon)
    end
end
function G.draw(draw,p,options)
    local f=math.min(p.age*30,T.gold.length*30)
    -- Snap only sub-microframe error introduced by subtracting the clock origin.
    if math.abs(f-math.round(f))<1e-6 then f=math.round(f) end
    local intensity=options.flash and 1 or .36
    local charge=ramp(f,0,22)*(1-ramp(f,22,27))
    local flash=pulse(f-27,7)
    local fire=pulse(f-27,46)
    local seal=pulse(f-119,12)+.43*pulse(f-66,8)+.39*pulse(f-135,7)
    local gather=ramp(f,86,116)*(1-ramp(f,116,122))
    local eye=pulse(f-148,12)
    local sunrise=ramp(f,119,144)*(1-ramp(f,156,182))
    p.power=.42+intensity*(charge*1.6+fire*4.4+seal*3.1+1.75*sunrise+eye*2.7+gather*1.83)
    p.dark=.16*charge+.09*fire+.095*gather+.095*sunrise
    p.flare=options.flash and .38*flash+.29*seal+.13*eye or 0
    p.warm=intensity*(.77*charge+.43*fire+.91*gather+.47*seal+.11*sunrise)
    p.spill=H("8EEBFF"):Lerp(H("FFAB39"),ramp(f,0,20)):Lerp(H("FFF4B8"),math.max(flash,seal,eye))
    if f<28 then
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
            local t=f-27-.66*j
            if t<=0 or t>88 then continue end
            local swing=ramp(t,0,16+j*.55)
            local collapse=ramp(t,44+j,78+j)
            local u=swing*(1-collapse)
            local a=side*(.19+.126*j)*(.3+swing*.7)+.09*sin(j*3.1+f*.08)
            local axis=F(0,1.05,-2.5)*A(-.23-.13*sin(j),0,-a)
            local l=(j%2==1 and 23 or 14)*u
            draw.box("SunBlade",axis*F(0,l*.5,0),(.32+1.23*sin(j)^2)*u,l,.11,"FFB421",intensity*.24*u,neon)
            draw.box("SunEdge",axis*F(0,.79*l,.072),.05,l*.47,.056,"FFF3B5",intensity*.88*u,neon)
        end
    end
    front(draw,f,27,intensity)
    front(draw,f,66,intensity*.84)
    front(draw,f,119,intensity)
    front(draw,f,135,intensity*.8)
    eject(draw,f,intensity)
    chase(draw,p,f,intensity)
    negatives(draw,p,f,intensity)
    G.catches(draw,p,intensity)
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
        local f=p.age*30+1e-6
        if f>=191 then release() return end
        local function cue(key,frame)
            if fired[key] or f<frame then return false end
            fired[key]=true
            return previous<frame and f-frame<6
        end
        if cue("core",27) then
            burst(F(0,2,-1.7),"explosion01_core_main",4,"FFF8BF","FF630B",11,.48,5,.82,1,1)
        end
        for side=-1,1,2 do
            for j=1,3 do
                local cf=F(side*(1.9+j*.63),j*.47,-1.45-j*.74)*A(-.23,0,-side*(1.49-.34*j))
                if cue(side.."fire"..j,25+2*j) then
                    burst(cf,"fire_main",3,"FFED8F","FE4719",6+j,.91,12,.64,1,4)
                    burst(cf,"explosion01_core_main",2,"FFAE36","9F2314",9+j*2,1.6,14,.32,1.8,3,true)
                end
                if cue(side.."smoke"..j,37+3*j) then
                    burst(cf,"explosion01_smoke_main",3,"A45326","392946",7+j*2,2.52,17,.03,1.46,2)
                end
            end
            for _,landing in {66,135} do
                if cue(side.."landing"..landing,landing) then
                    burst(F(2.89*side,.22,.15)*A(.21,0,-1.34*side),"smoke_main",
                        6,"FFF1BC","CB843D",3.9,.78,15,.10,1.8,-1)
                end
            end
            for j=1,4 do
                local cf=F(1.6*side,.28,-.85)*A(-.28,0,-side*1.41)
                if cue(side.."dust"..j,25+3*j) or cue(side.."lock"..j,117+3*j) then
                    burst(cf,"smoke_main",3,"FFCB74","875446",4.4,.93,21,.14,1.7,-1)
                    burst(cf,"fire_sparks_main",4,"FFF4AF","FF741B",2.5,.9,18,.61,1,-7)
                end
            end
        end
        previous=f
    end
end
return G
