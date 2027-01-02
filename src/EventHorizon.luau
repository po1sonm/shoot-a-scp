-- EVENT HORIZON | contact-plane units. The optical take upstream remains selectable.
-- Camera and particle paths have no accumulated simulation state.
local T=require(script.Parent.CaptureTiming)
local H={atlasId=0}
local V,F,A,C=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos,exp,abs,rad=math.pi,math.sin,math.cos,math.exp,math.abs,math.rad
local mat,lit=Enum.Material.Metal,Enum.Material.Neon
local M=T.horizon
local function ease(t,a,b) return T.ease((t-a)/(b-a)) end
local function gate(t,a,b,c,d) return ease(t,a,b)*(1-ease(t,c,d)) end
local function hit(t,n,d) return t>=n and (1-ease(t,n,n+d)) or 0 end
local function frac(t) return t-math.floor(t) end
H.cues={{38,"ratchet",.66,.86},{46,"void",1.14,.91},{71,"field",.72,.73},
    {87,"suction",1,.69},{104,"iris",.6,.72},{119,"gravity",1,.93},
    {144,"drive",1.04,1.3},{158,"suction",1.17,1.35},{176,"infall",1.16,1},
    {191,"pinch",1,1},{M.burst,"nova",1.24,1},{213,"hone",.56,.82},
    {229,"iris",.72,1.34},{248,"suction",.61,.92},{M.land,"land",1.23,.84},
    {291,"detent",.82,.81},{310,"hone",.62,1.6}}
-- Time, laminate scale, sideways drift, bottom clearance, pitch, yaw, roll.
-- Splines carry the pose through the lift, brake at extrema and break only at contact.
local beats={
    {0,1.043,0,.03,1,10,-.6},{19,1.08,-.09,.28,4,-3,6},
    {34,1.063,-.11,.07,-5,-9,-5},{43,1.018,.04,.025,-6,-12,-7},
    {54,1.315,.17,1.22,7,-20,4},{69,1.25,.25,1.64,4,-13,7},
    {96,1.32,.42,1.03,-5,-17,-3},{122,1.45,.14,.62,-6,-25,-6},
    {143,1.42,-.34,.83,6,-13,4},{158,1.34,-.42,1.15,10,7,9},
    {176,1.31,-.23,1.85,4,36,3},{188,1.14,.06,2.52,-9,73,-9},
    {198,.96,0,2.67,-4,102,-7},{206,.95,0,2.73,2,114,-4},
    {214,1.72,.14,3.54,10,263,9},{223,2.59,.08,4.14,-3,355,2},
    {231,2.73,-.03,4.4,-5,383,-3},{242,2.61,-.12,3.89,2,373,1},
    {253,2.55,-.16,3.6,4,366,3},{264,2.54,-.11,4.1,1,357,2},
    {270,2.53,-.06,3.58,-4,352,1},{M.land,2.47,0,0,-1,355,0},
    {281,2.45,.018,.22,1.5,357,-.46},{284,2.47,.026,.29,2.1,358,-.6},
    {291,2.48,.01,0,-.8,360,0},{299,2.48,0,.032,.24,361,.12},
    {311,2.48,0,0,0,360,0},{339,2.48,0,0,0,360,0}}
local function key(f)
    local j=1
    while j<#beats-1 and f>beats[j+1][1] do j+=1 end
    local a,b=beats[j],beats[j+1]
    local dt=b[1]-a[1]
    local u=T.unit((f-a[1])/dt)
    local function tangent(n,k)
        local l,v,r=beats[n-1],beats[n],beats[n+1]
        if not l or not r then return 0 end
        local x=(v[k]-l[k])/(v[1]-l[1])
        local y=(r[k]-v[k])/(r[1]-v[1])
        return x*y<=0 and 0 or 2*x*y/(x+y)
    end
    return function(k)
        local head,tail=tangent(j,k),tangent(j+1,k)
        if k==4 and b[1]==M.land then tail=-.81 end
        if k==4 and a[1]==M.land then head=.125 end
        return a[k]+(b[k]-a[k])*T.ease(u)+dt*u*(1-u)*((1-u)*head-u*tail)
    end
end
-- Camera spherical radius and gate never decrease. f0 matches SilverPrint frame 505.
-- The orbiter banks around the point of contact. The print moves independently.
function H.pose(p,aspect,shake,entry)
    local f=math.clamp(p.t*30-M.start,0,M.read)
    p.horizon=f
    local k=key(f)
    local shiver=gate(f,8,36,44,58)+.7*gate(f,110,162,183,196)
    local x=k(3)+.044*shiver*sin(f*2.7)
    local yaw=rad(k(6)+shiver*1.35*sin(1.7*f))
    local rot=A(0,yaw,0)*A(rad(k(5)),0,rad(k(7)+shiver*1.3*sin(1.217*f)))
    local size=k(2)
    local gap=math.max(0,k(4))
    local extent=size*(2.03*abs(rot.RightVector.Y)+2.39*abs(rot.UpVector.Y)+.22*abs(rot.LookVector.Y))
    local lift=extent+gap+.047
    local pos=V(x,lift,-.46*gate(f,89,181,199,217))
    local match=ease(f,0,19)
    if f<19 then
        size=entry.size3+(size-entry.size3)*match
        gap=entry.gap+(gap-entry.gap)*match
        rot=entry.cf.Rotation:Lerp(rot,match)
        pos=entry.cf.Position:Lerp(pos,match)
        extent=pos.Y-gap-.047
    end
    p.cf,p.size3,p.gap,p.half=F(pos)*rot,size,gap,extent
    p.fold,p.drop=1,1
    local direction=entry.camera.Position-entry.cf.Position
    local initial=direction.Magnitude
    local arc=gate(f,0,95,118,211)
    local radius=initial+math.max(1,.99/math.max(.3,aspect))*
        (4.0*ease(f,0,65)+8.7*ease(f,40,164)+1.55*ease(f,140,198)+2.63*ease(f,200,234)+.51*ease(f,226,281)+.41*ease(f,277,328))
    local pan=math.atan2(direction.X,direction.Z)*(1-ease(f,0,60))
        +rad(-17*arc+8*gate(f,140,208,215,319))
    -- Cancel vertical wobble of the stock. Reconstruct the orbit from the stable crane height.
    local ey=entry.camera.Y+(2.07-entry.camera.Y)*ease(f,0,57)
        +4.31*gate(f,53,128,134,196)+1.29*ease(f,189,256)+1.64*ease(f,260,333)
    local dy=ey-pos.Y
    local lateral=math.sqrt(radius*radius-dy*dy)
    local eye=pos+V(sin(pan)*lateral,dy,cos(pan)*lateral)
    local h=2.76+1.6*ease(f,12,61)+1.71*ease(f,41,85)+1.76*ease(f,88,147)-1.14*ease(f,164,203)
        +2.85*ease(f,204,234)-3.4*ease(f,255,296)
    local aim=V(-.49*arc,h,0)
    local view=CFrame.lookAt(eye,aim)
    local bank=shake and (.031*arc-.027*gate(f,138,196,211,247)) or 0
    p.camera=F(eye)*entry.camera.Rotation:Lerp(view.Rotation*A(0,0,bank),ease(f,0,23))
    p.fov=entry.fov+2.7*ease(f,0,109)
    p.angle=0
    if f<35 then return end
    local settle=ease(f,215,226)
    p.title=f<215 and "GOLDEN FRAME" or "EVENT HORIZON"
    p.titleScale=1-ease(f,35,52)+settle+.166*sin(pi*ease(f,215,232))-.045*sin(pi*ease(f,231,245))
    p.ink=C("FFC53A"):Lerp(C("E5FAFF"),ease(f,68,190)):Lerp(C("AD86FF"),ease(f,221,248))
    p.titleDrop=12*(1-settle)
    p.titleAngle=0
    p.light=0
    p.age=(f-35)/30
end

-- Differential rotation of the inner photon ribbon and outer dust lanes.
-- The far arc is bent up and the secondary image down, meeting the same ansae.
function H.field(f)
    local open=ease(f,32,63)
    local fall=ease(f,166,196)
    local contraction=1-ease(f,171,197)^2
    local r=(1.93*open+2.43*ease(f,72,158))*contraction
    local center=V(-.86*gate(f,33,73,90,142)+1.55*gate(f,80,113,117,185),3.12+5.62*ease(f,24,80)+2.36*ease(f,77,137)-3.01*fall,-6.92)
    local plane=F(center)*A(0,rad(-9+16*ease(f,85,190)),0)*A(0,0,rad(-24+41*ease(f,42,183)))
    local spin=.054*f+.00032*math.max(0,f-80)^2+.00185*math.max(0,f-149)^2
    return plane,r,spin,open
end
local function disk(draw,f,light)
    local hub,r,spin,open=H.field(f)
    if f<33 or f>=M.burst then return end
    local ink=gate(f,36,51,195,198)
    local white=gate(f,190,197,206,209)
    if r>.018 then
        -- An opaque, twenty-sided lenticular occulting body; no neon ball.
        for j=0,9 do
            draw.box("Umbra",hub*A(0,0,j*pi/10),1.99*r,.316*r,.21*r,"020111",open)
        end
        local function band(name,a,b,c,w,depth,alpha)
            local d=(a-b).Magnitude
            if d>.003 then
                local cf=CFrame.lookAt((b+a)*.5,b,hub.LookVector)*A(0,0,pi/2)
                draw.box(name,cf,w,depth,d*1.045,c,alpha*light,lit)
            end
        end
        -- The lens surrounds a circular black centre. Keep foreground streams in front of it.
        local function point(j,radial,z)
            local a=j*2*pi/44
            return hub*V(radial*cos(a)*r,radial*sin(a)*r,z*r)
        end
        for i=1,44 do
            local a=i*2*pi/44
            local power=.56+.44*cos(3*a+spin)
            local col=C("8962F9"):Lerp(C("FF7E4B"),.5+.5*cos(a+.6)):Lerp(C("FFF5BD"),power*.4)
            band("Corona",point(i-1,1.018,.15),point(i,1.018,.15),col,.19*r,.07*r,.38*ink)
            band("Photon",point(i-1,1,.21),point(i,1,.21),col:Lerp(C("FFFFFF"),.6),.037*r,.04*r,ink)
        end
        for strand=1,6 do
            local theta=spin*(1.17-.085*strand)+strand*2.39996
            local radius=1.23+.346*strand
            local tint=({"FFE992","FF8645","FF5981","FFBD77","AD65FF","708BFF"})[strand]
            local twist=.13*sin(spin*.36+strand*.75)
            local function at(a)
                local x=radius*cos(a)
                local z=sin(a)
                local y=-.13*radius*z+twist
                if z<0 then
                    -- Photons from the back rim wrap over the shadow and reappear.
                    y+=(strand==5 and -1.82 or .9+.033*strand)*exp(-.85*x*x)*math.min(1,-z*2)
                end
                return hub*V(x*r,y*r,(.43*radius*z+.14)*r)
            end
            local n=40
            local prev=at(theta)
            for i=1,n do
                local a=theta+2*pi*i/n
                local new=at(a)
                local clump=.5+.5*sin(i*.94+strand+spin*.32)
                local doppler=.53+.47*cos(a-.64)
                local w=(.027+.024*clump+.032*doppler)*r
                band("Orbit",prev,new,C(tint):Lerp(C("FFFFE0"),.59*doppler),
                    w,w*.81,ink*(.19+.57*doppler+.21*clump))
                prev=new
            end
        end
    end
    if white>0 then
        for j=0,2 do
            draw.box("Pinpoint",hub*A(0,0,j*pi/3+spin*.12),.065, j==0 and 1.65 or .63,.085,"FFFDED",white*light,lit)
        end
    end
end

-- Lift actual-looking chips from the ground, braid them around the core,
-- then make the innermost streams turn into narrow knives of light.
local function tides(draw,f,light)
    if f<17 or f>200 then return end
    local hub,r,spin=H.field(f)
    for j=1,46 do
        local seed=j*2.399963
        local t=17+j%11*4+j%3*13
        local start=V((j%2==0 and 1 or -1)*(2.2+11*frac(j*.37)),.27,5*cos(seed)-3)
        local k=ease(f,t,t+65-j%7)
        local disappear=ease(f,166+j%9,193+j%5)
        local d=(3.1+frac(j*.156)*10)*(1-disappear)
        local a=seed+spin*(.28+frac(j*.341)*.46)
        local function path(angle,distance)
            local target=hub*V(cos(angle)*distance,sin(angle)*distance*(.27+.34*frac(j*.917)),sin(angle+seed)*distance*.38)
            return start:Lerp(target,k)+V(0,1.25*sin(pi*k),0)
        end
        local pos=path(a,d)
        local alpha=ease(f,t,t+9)*(1-disappear)
        if alpha>.003 then
            local q=(.11+.27*frac(j*.53))*(1-.49*k)*alpha
            local cf=F(pos)*A(2*a,seed,a)
            draw.box("Basalt",cf,q*1.65,q*.91,q,"24203A",alpha,mat,true)
            draw.box("Lode",cf*F(0,.46*q,0),q*1.5,q*.11,q*.54,j%2==0 and "FF9344" or "8FDDFF",alpha*light,lit)
            if k>.52 then
                local prev=pos
                for l=1,3 do
                    local tail=path(a-l*(.057+.073*ease(f,98,174)),d+l*.24*k)
                    draw.line("Stream",prev,tail,(4-l)*.022,j%3==0 and "FFC369" or "A57FFF",
                        light*alpha*(1-l*.245)*ease(k,.52,1),lit)
                    prev=tail
                end
            end
        end
    end
    -- Wind-up. Release four arcs from the valley floor in sequence.
    for j=1,4 do
        local v=ease(f,34+12*j,157+7*j)
        if v>0 and v<1 then
            local prev
            for i=0,17 do
                local k=T.unit(1.33*v-i*.021)
                local a=j*pi*.5+3.46*k+spin*.31
                local d=12-8.8*k
                local point=V(cos(a)*d,.17+hub.Y*k,sin(a)*d*.55-6*k)
                if prev then draw.line("Filament",prev,point,.011+.091*(1-i/18),j%2==0 and "FFA661" or "90CBFF",
                    light*math.sqrt(math.max(0,sin(pi*k)))*(1-i/19),lit) end
                prev=point
            end
        end
    end
end

local function ground(draw,f,start,len,maxRadius,color,power,inward)
    local age=(f-start)/len
    if age<=0 or age>=1 then return end
    local u=inward and 1-age^2 or 1-(1-age)^2
    local r=.3+maxRadius*u
    local amp=power*ease(age,0,.07)*(1-ease(age,.25,1))
    draw.ring("Tide",F(0,.096,0)*A(0,age*.17,0),r,.043+.105*amp,color,amp,48,.94)
    for i=1,18 do
        local a=i*2*pi/18
        local t=T.unit((age-.074*frac(i*.379))*1.12)
        local h=sin(pi*t)*(1.12+.55*sin(i*1.63))
        local wd=.38+.84*frac(i*.473)
        local base=F(0,.14+h,0)*A(0,a,0)*F(0,0,r*.91)
        draw.box("Break",base*A(-.58*h,0,0),wd,.14,.67,color,amp*.27,lit)
    end
end
local function release(draw,f,light)
    local t=f-M.burst
    if t<0 or t>71 then return end
    local hub=H.field(f)
    for j=1,3 do
        local v=T.unit((t-(j-1)*3)/(25+6*j))
        if v>0 and v<1 then
            local plane=hub*A(.24*j,.08,-.39+j*.091)*A(pi/2,0,0)
            draw.ring("Echo",plane,1+(22-j*2)*(1-(1-v)^2.5),(.31-.08*j)*(1-v)+.018,
                ({"FFF7EE","FF805A","9095FF"})[j],light*(1-v)^1.66,56,.98)
        end
    end
    local out=1-ease(t,4,22)
    if out>.001 then
        for i=1,32 do
            local a=2*pi*i/32
            local reach=(.46+.54*frac(i*.618))*ease(t,0,3+i%5)
            local len=(sin(a)<-.3 and 7 or 20)*reach
            local origin=hub*A(0,0,a)*A(0,.27*sin(i*7),0)
            draw.box("Lance",origin*F(len*.52,0,.03*i),len,.39*out+.029,.058,
                i%3==0 and "BA9BFF" or "FFE5B8",out*light*(.26+.54*frac(i*.239)),lit)
        end
    end
    for j=1,56 do
        local t0=(t-(j%6)*.61)/30
        if t0<=0 then continue end
        local a=j*2.399963
        local rise=6.7+14.2*frac(j*.319)
        local v=V(cos(a)*(11+frac(j*.273)*20),rise,5+sin(a)*10)
        local function at(s)
            return hub.Position+v*((1-exp(-1.6*s))/1.6)-V(0,10*s*s,0)
        end
        local pos=at(t0)
        if pos.Y>.27 then
            local size=(.07+.19*frac(j*.791))*(1-ease(t0,.51,1.66))
            local alpha=1-ease(t0,.4,1.36)
            draw.box("Ejecta",F(pos)*A(t*.23+j,a,t*.13),size*.87,size*1.7,size*.73,
                j%3==0 and "FFBF51" or "9B8ADF",alpha,mat)
            draw.line("Comet",pos,at(math.max(0,t0-.128)),.026+.51*size,j%2==0 and "FFB16A" or "8FC6FF",light*alpha,lit)
        end
    end
end

-- Obsidian spandrels, gold lands and inset glints. Let the bezels travel on the
-- same local axes as the laminate so the latch reads even in the half turn.
local function regalia(draw,p,f,light)
    local wake=ease(f,94,161)
    if wake==0 then return end
    local s=p.size3
    local shine=gate(f,214,220,224,242)+.79*gate(f,287,297,304,323)
    local function part(name,pose,w,h,d,c,alpha,m)
        draw.box(name,p.cf*(pose.Rotation+pose.Position*s),s*w,s*h,s*d,c,alpha*wake,m,true)
    end
    for i=0,3 do
        local x=i%2==0 and 1 or -1
        local y=i<2 and 1 or -1
        local open=ease(f,112+8*i,175+4*i)
        local lift=gate(f,199,216,224,252)
        local a=F(1.81*x,2.17*y,.22)*A(0,0,pi/4)
        local jewel=a*F(0,0,.083+.16*lift)*A(0,0,pi*(1-open))
        part("Shank",a,.315,.315,.146,"110D2F",1,mat)
        part("Bezel",jewel,.268,.268,.12,"EFB869",open,mat)
        part("Inlay",jewel*F(0,0,.049),.21,.21,.076,"241647",open,mat)
        part("Stone",jewel*F(0,0,.101)*A(.21,-.37,.06),.158,.158,.105,
            i%2==0 and "72FFFB" or "F48AFF",open*light,lit)
        for k=0,2 do
            local span=(.41+.38*lift+.093*shine)*open*(1-.24*k)
            local base=F(x*(1.88+.109*k),y*(1.79-.19*k),.039)*A(0,0,-x*y*(.53+.13*k))
            part("Crest",base*F(0,y*span*.5,0),.122,span+.01,.10,k==1 and "BD7F37" or "201443",open,mat)
            part("Prong",base*F(0,y*span*.5,.056),.033,span,.012,k==1 and "FFEB92" or "A094FF",light*open,lit)
        end
        local axis=A(0,0,-i*pi/2)*F(0,i%2==0 and 2.17 or 1.81,.171)
        local length=i%2==0 and 1.59 or 1.95
        -- A stepped, recessed night-sky frieze with twin champagne borders.
        local span=(length+.024)*ease(f,115+i*7,180+i*5)
        part("Enamel",axis*F(0,0,-.076),2*span,.323,.115,"160C38",open,mat)
        for side=-1,1,2 do
            part("Edge",axis*F(0,side*.138,-.008),2*span,.022,.035,"F3BA74",open,mat)
            for k=1,3 do
                local anchor=axis*F(side*span*(.3+.194*k),.032*sin(k*2),0)
                part("Constellation",anchor*A(0,0,.785),.051,.051,.041,
                    k==2 and "97C4FF" or "FFC691",light*open,lit)
            end
        end
        local progress=ease(f,128+6*i,169+5*i)
        for side=-1,1,2 do
            local w=progress*(length-.19)
            part("Hairline",axis*F(side*(length-w*.5),0,0),w,.011,.02,"FFD888",light*progress,lit)
            local travel=gate(f,208,221,241,269)*math.max(0,1-ease(f,219,251))+.99*gate(f,281,302,325,338)
            part("Highlight",axis*F(side*length*(1-travel),0,.017)*A(0,0,.42),.074,.183,.017,"FFFBF2",light*shine,lit)
        end
        local axis2=axis*F(0,0,.045)*A(0,0,pi/4)
        part("Cabochon",axis2,.238,.238,.083,"110827",progress,mat)
        part("Star",axis2*F(0,0,.061),.131,.131,.045,"A4E8FF",light*progress,lit)
    end
end
function H.draw(draw,p,options)
    local f=p.horizon
    local light=options.flash and 1 or .43
    local void=gate(f,15,104,197,225)
    local blow=hit(f,M.burst,12)
    local crack=hit(f,M.land,13)
    p.flare=options.flash and (.063*hit(f,46,6)+.28*blow+.08*crack) or 0
    p.dark=light*(.29*void+.15*gate(f,148,192,207,213)+.16*gate(f,221,238,261,326))
    p.power=.42+light*(.58*void+blow*5.2+crack*3.1+1.6*hit(f,46,12))
    p.spill=C("AC98FF"):Lerp(C("FFCF77"),blow+.48*crack)
    p.lamp=H.field(f)
    p.radiance=light*(2.9*void+8*blow+3*crack)
    if f>=M.land then p.lamp=F(0,.74,-1) end
    disk(draw,f,light)
    tides(draw,f,light)
    regalia(draw,p,f,light)
    release(draw,f,light)
    ground(draw,f,46,31,11,"FFAE6B",light*.64)
    ground(draw,f,137,58,18,"9681FF",light*.77,true)
    ground(draw,f,209,35,22,"FFD794",light)
    ground(draw,f,215,48,18,"8757FF",light*.67)
    ground(draw,f,M.land,33,12,"B0DFFF",light*.89)
end

-- Each emitter is local and one-shot. Seeking over a beat never replays it.
function H.emitters(rig,base,options)
    local sources,played={},{}
    local function vent(at,rotation,texture,vel,rise,life,width,count,tint,atlas)
        local anchor=Instance.new("Part")
        anchor.Name="HorizonVent"
        anchor.Anchored=true
        anchor.CanCollide=false
        anchor.CanQuery=false
        anchor.CanTouch=false
        anchor.CastShadow=false
        anchor.Size=V(.07,.07,.07)
        anchor.Transparency=1
        anchor.CFrame=base*at*rotation
        anchor.Parent=rig
        table.insert(sources,anchor)
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Rate=0
        e.Texture="rbxasset://textures/particles/"..texture..".dds"
        if atlas and H.atlasId>0 then
            e.Texture="rbxassetid://"..H.atlasId
            e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8
            e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
            e.FlipbookStartRandom=false
        end
        e.SpreadAngle=Vector2.new(22,26)
        e.Speed=NumberRange.new(vel*.5,vel)
        e.Acceleration=base.UpVector*rise
        e.Lifetime=NumberRange.new(life*.76,life)
        e.Rotation=NumberRange.new(0,359)
        e.RotSpeed=NumberRange.new(-50,50)
        e.Drag=1.42
        e.LightInfluence=.24
        e.LightEmission=(options.flash and 1 or .35)*(texture=="smoke_main" and .38 or .85)
        e.Color=ColorSequence.new(C(tint),C("8563C3"))
        local key=NumberSequenceKeypoint.new
        e.Size=NumberSequence.new({key(0,.19*width),key(.4,width),key(1,1.3*width)})
        e.Transparency=NumberSequence.new({key(0,.88),key(.09,options.flash and .22 or .59),key(.45,.6),key(1,1)})
        e.Parent=anchor
        e:Emit(count)
    end
    return function(p)
        local f=p.horizon+1e-5
        if f>=M.read then
            for _,a in sources do a:Destroy() end
            table.clear(sources)
            return
        end
        local function cue(n)
            if played[n] or f<n then return false end
            played[n]=true
            return f-n<5
        end
        if cue(46) then
            for i=-1,1,2 do vent(F(i,.21,0),A(0,0,i*1.41),"smoke_main",13,1.63,.93,4.2,6,"D6CEFF") end
        end
        for _,n in {74,107,143} do
            if cue(n) then
                local hub,r=H.field(n)
                for i=-1,1,2 do vent(hub*F(i*r*2.35,.2*r,0),A(0,0,i*1.52),"fire_sparks_main",11,2,.61,1.15,9,"FFD680") end
            end
        end
        if cue(M.burst) then
            local hub=H.field(M.burst)
            for i=0,9 do
                local a=i*pi/5
                local jet=A(0,0,a)*A(.16,0,0)
                vent(hub*jet*F(0,2,0),F(),"smoke_main",19,2,1.35,9,3,"FFD0B6",true)
                vent(hub,jet,"fire_sparks_main",38,-12,1,1.3,10,"FFFCD0")
            end
        end
        if cue(M.land) then
            for i=-1,1,2 do
                vent(F(i*3,.17,0),A(0,0,-1.34*i),"smoke_main",16,1.2,1.28,5.4,8,"D2C0F9")
                vent(F(i*4,.19,0),A(0,0,-1.15*i),"fire_sparks_main",13,-8,.57,.65,6,"FFEB9D")
            end
        end
    end
end
return H
