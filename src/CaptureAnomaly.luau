-- All coordinates are in the contact plane, Y is the surface normal.
local Horizon=require(script.Parent.EventHorizon)
local Steel=require(script.Parent.MetallicFrame)
local Gold=require(script.Parent.GoldenFrame)
local T=require(script.Parent.CaptureTiming)
local V,F,H,A=Vector3.new,CFrame.new,Color3.fromHex,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local neon=Enum.Material.Neon

local function debris(draw,start,count,radius,origin,color)
    if start<=0 or start>.69 then return end
    for i=1,count do
        local d=T.unit(start/(.31+.048*(i%8)))
        local a=i*2.39996
        local r=radius*(.37+(1-(1-d)^2)*(.48+.09*(i%5)))
        local h=.082+4*d*(1-d)*(.20+.175*(i%5))
        local w=.07+.021*(i%5)
        draw.box("Dust",F(origin+V(cos(a)*r,h,sin(a)*r))*A(4*d+a,2*a,d*7),
            w,w*.81,w*1.52,color,(1-d)*.87)
    end
end

-- Two opposing octagons travel from the paper to different depths,
-- leaving the sight line open. Their final energy disperses into the floor.
local function spring(draw,p,intensity)
    local age=p.age
    local center=p.cf.Position
    for i=0,1 do
        local u=T.unit((age-.134-i*.062)/.512)
        local open=1-(1-u)^3
        local r=1.2+open*(3.92+.84*i)
        local sign=i==0 and 1 or -1
        local plane=F(center+V(0,.27,-.82-1.6*open))*A(.25*sign,.38*sign*open,.74*sign*open)
        local color=i==0 and "79FF92" or "FFE581"
        for k=1,8 do
            local cf=plane*A(0,0,k*pi/4)*F(0,r,0)
            local gain=sin(pi*u^.58)*intensity
            draw.box("Octave",cf,.79*r,.13-.062*u,.105,color,.8*gain,neon)
            draw.box("HotEdge",cf*F(0,-.116,.05),r*.64,.034,.045,"FFFBC2",gain,neon)
        end
    end
    local u=T.unit((age-.176)/.54)
    local radius=1.23+5.77*(1-(1-u)^2)
    draw.ring("Rebound",F(0,.088,0)*A(0,u*.74,0),radius,.095,"AEFF48",sin(pi*u^.47)*intensity,20,.85)
    for k=1,16 do
        local a=pi*k/8+.15-.38*u
        local point=V(radius*cos(a),.12+(1.4+k%4)*4*u*(1-u),radius*sin(a))
        draw.box("Flashcube",F(point)*A(k+u*5,-a,u*4),.117,.19+.035*(k%3),.12,
            k%2==0 and "FFED82" or "B3FF94",sin(pi*u^.74)*intensity,neon)
    end
end

-- Prisms pivot around two vertical hinges before streaming past the sides.
local function spectrum(draw,p,intensity)
    local age=p.age
    local center=p.cf.Position
    for side=-1,1,2 do
        for k=0,5 do
            local u=T.unit((age-.076-.022*k)/.704)
            local open=T.ease(u/.41)
            local fly=T.ease((u-.39)/.61)
            local v=(k-2.5)*.24
            local hue=(.46+.052*k+(side<0 and .17 or 0)+u*.13)%1
            local w=.11+.29*open
            local d=(1.61+k*.08)*open
            local r=1.38+1.93*open+6.6*fly
            local pos=V(side*r*cos(v),r*sin(v)*.75+.75*open,-1.7+6*fly+side*sin(k+u*4))
            local cf=F(center+pos)*A(u*2,side*(.8-open*1.22),side*(v+.26-.57*fly))
            local power=sin(pi*u^.74)
            draw.box("Prism",cf,d,w,.34,Color3.fromHSV(hue,.65,1),power,Enum.Material.Metal)
            draw.box("Spine",cf*F(0,w*.5,.16),d,.055,.064,Color3.fromHSV(hue,.22,1),power*intensity,neon)
            draw.box("Facet",cf*F(side*d*.49,0,0)*A(0,.68,pi*.25),.29,.29,.29,
                Color3.fromHSV(hue,.38,1),power,neon)
        end
        local phase=T.unit((age-.19)/.655)
        for k=1,16 do
            local function at(j)
                local a=phase*5.87-j*.117
                local r=3+phase*3.1
                return center+V(side*r*cos(a),r*.44*sin(a)+side*.36*r*cos(a),r*.69*sin(a)-1)
            end
            local a,b=at(k),at(k+1)
            local power=sin(pi*phase)*intensity
            if (a.Z+b.Z)<0 or math.abs(a.X-center.X)>2.94 then
                draw.line("Spectrum",a,b,.14*(1-k/21),Color3.fromHSV((k*.038+phase+.38)%1,.54,1),power,neon)
            end
        end
    end
    for j=0,1 do
        local u=T.unit((age-.23-.116*j)/.55)
        draw.ring("Ripple",F(0,.049+.05*j,0),.53+8.45*(1-(1-u)^2),.132-.09*u,
            j==1 and "9AA3FF" or "DF7BFF",intensity*sin(pi*u^.56),24,.91)
    end
end

-- Sparks originate on the moving clamp, in the card's space. Arcs are
-- integrated visually and die on the floor, without simulated rigid bodies.
local function foundry(draw,p,intensity)
    for i,stamp in ipairs(T.locks) do
        local dt=p.age-stamp
        local side=i<=2 and 1 or -1
        local top=(i==1 or i==4) and 1 or -1
        local foot=p.cf:PointToWorldSpace(V(side*1.81,top*2.17,.23)*p.size3)
        if dt>=-.12 and dt<.27 then
            local q=T.unit((dt+.12)/.12)
            local jaw=p.cf*F(side*(1.81*p.size3+2*(1-q)),top*2.17*p.size3,.3+1.9*(1-q))
            local alpha=q*(1-T.ease(dt/.16))
            draw.box("Press",jaw,.73,.43,.41,"45638A",alpha,Enum.Material.Metal)
            draw.box("PressurePad",jaw*F(-side*.29,0,.03),.088,.49,.5,"CAEDFF",alpha)
            draw.box("LockLight",jaw*F(0,.01,.217),.26,.072,.062,"DAFFFF",alpha*intensity,neon)
        end
        if dt>=0 and dt<.38 then
            local u=dt/.38
            for j=1,10 do
                local v=V(side*(2+j%3)*1.5,4.7*sin(j*2.39)+2,cos(j*2.39)*3.9)
                local function point(time)
                    local xyz=foot+v*time-V(0,16*time^2,0)
                    return V(xyz.X,math.max(.037,xyz.Y),xyz.Z)
                end
                draw.line("Filings",point(math.max(0,dt-.045)),point(dt),.034,
                    j%2==0 and "FFDB8B" or "DFFBFF",intensity*(1-u)^1.42,neon)
            end
        end
    end
    debris(draw,p.age-.91,16,4.7,Vector3.zero,"B5C9D8")
end

local function solar(draw,p,intensity)
    local f=p.u
    local center=p.cf.Position
    for side=-1,1,2 do
        -- Arc from a ground seal into each hinge; the front climbs the rail.
        local u=T.unit(f/.65)
        local endPoint=p.cf:PointToWorldSpace(V(side*1.82,(2*u-1)*2.12,.154)*p.size3)
        local base=V(side*4.74,.07,-.37)
        local function path(j)
            local w=T.unit(j/12)
            local angle=pi*w
            return base:Lerp(endPoint,w)+V(side*.62*sin(angle),3.12*sin(angle),
                .79*sin(2*angle)*sin(angle))
        end
        local glow=sin(pi*u^.81)*intensity
        draw.ring("Seal",F(base)*A(0,side*p.t*2.7,0),.36+1.24*glow,.064,"FFCC46",glow,12,.76)
        for j=1,12 do
            local peak=math.exp(-.32*(j-12*u)^2)
            draw.line("MoltenArc",path(j-1),path(j),.073+.124*peak,
                peak>.4 and "FFFFD6" or "FF9F24",glow*(.48+.52*peak),neon)
        end
        for j=1,8 do
            local k=(j-4.5)/4
            local b=T.ease((f-.31-.12*math.abs(k))/.256)
            local shut=T.ease((f-.71-.061*math.abs(k))/.22)
            local length=(2.65+1.86*(j%2))*b*(1-.82*shut)
            local a=side*k*(.19+.78*b)
            local anchor=F(center+V(side*1,.26,-1.34))*A(0,side*(.57-.4*b+.16*k),a)
            local cf=anchor*F(side*(1+length*.5),0,0)
            local v=b*(1-shut)
            draw.box("SunBlade",cf,length,.23,.17,"E18B1D",v,Enum.Material.Metal)
            draw.box("Radiance",cf*F(0,.082,.09),length,.048,.045,"FFF2AC",v*intensity,neon)
            draw.box("CrownTip",cf*F(side*length*.5,0,0)*A(f*6,0,pi/4),
                .36,.36,.25,"FFCC36",v,Enum.Material.Metal)
        end
    end
    local u=T.unit((p.age-.83)/.47)
    draw.ring("Crown",F(0,.074,0),1.4+7.86*(1-(1-u)^3),.12,"FFE578",sin(pi*u^.61)*intensity,28)
end

-- The Observatory. A huge mechanical aperture at the far side of the
-- capture pulls in light and matter. Only the operator's camera is graded.
-- Twelve independent spindles and a travelling pupil, in the local impact plane.
local function aperture(draw,p,intensity)
    local f=p.t*30
    local s=p.radius
    local fade=T.ease((f-540)/26)*(1-T.ease((f-808)/29))
    local snap=sin(pi*T.unit((f-716)/19))^2
    p.dark=fade*(.24+.16*T.ease((f-651)/62)-.21*snap)*intensity
    p.power+=intensity*(snap*3.1+fade*.36)
    p.flare+=intensity==1 and .18*snap or 0
    if s<.018 or fade<.003 then return end
    local hub=p.aperture
    local function panel(name,axis,x,y,z,w,h,d,paint,lit,angle)
        draw.box(name,axis*F(x*s,y*s,z*s)*A(0,0,angle or 0),w*s,h*s,d*s,paint,
            fade*(lit and intensity or 1),lit and neon or Enum.Material.Metal)
    end
    for j=0,11 do
        local axis=hub*A(0,0,j*pi/6+p.drive)
        local accent=j%3==0 and "FFBF51" or "61ECFF"
        panel("Orbit",axis,0,4.35,0,4.74,9,.78,"10112C")
        panel("Crown",axis,0,p.yoke+1.01,0,3.05,3.9,.71,"1C2142",false,.27)
        panel("Lightpipe",axis,0,p.yoke+1.55,.47,.41,3.27,.14,accent,true,-.16)
        local leaf=axis*F(0,7.35*s,(1.34+.09*(j%2))*s)*A(0,0,p.wing)
        panel("Leaf",leaf,0,-1.06,0,2.77,4.64,.27,j%2==0 and "36265F" or "233266")
        panel("Knife",leaf,.88,-3.69,.13,1.42,3.17,.2,"273D66",false,.72)
        panel("Filament",leaf,.87,-4.06,.29,.15,3.03,.076,accent,true,1.02)
        panel("Hinge",leaf,0,0,.33,.79,.79,.18,"EB9951",false,pi/4)
        panel("Pin",leaf,0,0,.49,.33,.33,.17,"FFF0A3",true)
    end
    local pupil=hub*F(p.pupil*s)
    for j,color in ipairs({"73F9FF","235BBF","0A0924","B765FF","08071D"}) do
        local w=({4.76,4.27,3.18,1.98,1.61})[j]*p.irisScale
        for n=0,1 do
            panel("Optic",pupil,0,0,j*.079,w*.92,w*.92,.082,color,j==1 or j==4,n*pi/4)
        end
    end
    panel("Catchlight",pupil,-.77*p.irisScale,1.03*p.irisScale,.52,.48*p.irisScale,.48*p.irisScale,.1,"FAFFFF",true)
    -- Floor fragments rise, collapse into the pupil, then break out in two banks.
    for j=1,24 do
        local t=T.ease((f-569-j*2)/94)
        local pull=T.ease((f-674-j%8)/41)
        local scatter=T.ease((f-718)/43)
        local a=j*2.39996+p.drive*1.63
        local x=(j%2==0 and 1 or -1)*(5+j%6)
        local q=V(x,.1,-j%4):Lerp(V(8*cos(a),9+6*sin(a),-4+2*sin(2*a)),t)
        q=q:Lerp(pupil.Position,pull):Lerp(V(1.63*x,.24+j%7,-6+4*cos(a)),scatter)
        local w=(.125+.043*(j%5))*(1-.76*pull+.9*scatter)
        draw.box("SilverShard",F(q)*A(a,2*a,j),w,w*1.75,w*.64,j%2==0 and "BC93FF" or "70CFFF",
            fade*intensity*t,neon)
        if scatter>0 then
            draw.line("Refraction",q,q:Lerp(pupil.Position,.19*(1-scatter)),.046,"8CEFFF",fade*(1-scatter)*intensity,neon)
        end
    end
end

return function(draw,p,options)
    local age=p.t-p.clock.printAt
    local center=p.cf.Position
    local foot=V(center.X,.016,center.Z)
    local s=p.size3
    -- A contact shadow narrows and darkens on impact. Sunlight also
    -- projects the actual outline of the paper and the raised rails.
    for i=1,3 do
        local level=p.fold*(.26-.046*i)/(1+p.gap*1.9)
        draw.box("Contact",F(foot+V(0,.009*i,0))*A(0,-.24,0),
            s*(2.84+.32*i),.008,s*(.29+.34*i+p.gap*.42),"17142B",level)
    end
    if p.customStock then return end
    if age>=0 and age<.64 then
        local u=T.unit(age/.64)
        draw.ring("Landing",F(0,.063,0),.78+3.46*(1-(1-u)^3),.062*(1-.83*u),
            "F2F9FF",.7*(1-u)^2,24,.81)
        debris(draw,age,21,3.8,Vector3.zero,"E2D6AF")
    end
    local t,u,i=p.t,p.u,p.stage
    local intensity=options.flash and 1 or .42
    p.power=.42+p.light*1.76
    p.dark=0
    if p.horizon then
        if i==5 then solar(draw,p,intensity) end
        Horizon.draw(draw,p,options)
        return
    end
    if i==6 then aperture(draw,p,intensity) end
    if i==5 then
        if p.clock.gold then Gold.draw(draw,p,options) else solar(draw,p,intensity) p.power+=1.3*sin(pi*u)^2 end
    end
    if i==4 then
        if p.clock.steel then
            -- Only seat the corner diamonds after the last seam takes its load.
            Gold.catches(draw,{cf=p.cf,size3=p.size3,stage=4,u=T.unit((p.age*30-65)/67)},intensity)
            Steel.draw(draw,p,options)
            return
        end
        foundry(draw,p,intensity)
        if p.clock.gold then Gold.catches(draw,p,intensity) end
    end
    if i==3 then spectrum(draw,p,intensity) end
    if i==2 then spring(draw,p,intensity) end
end
