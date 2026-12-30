-- All coordinates are in the contact plane, Y is the surface normal.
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
local function observatory(draw,p,intensity)
    local u,t=p.u,p.age
    local center=p.cf.Position
    local rise=T.ease(u/.28)
    local pull=T.ease((u-.17)/.54)
    local strike=T.ease((u-.708)/.112)
    local settle=T.ease((u-.842)/.158)
    local gravity=pull*(1-strike)
    local presence=rise*(1-T.ease((u-.745)/.151))
    local flash=sin(pi*T.unit((t-1.812)/.326))^2
    local lens=V(-1.3*sin(3*u),4.3+5.52*rise-3.23*strike,-7.3+1.28*gravity)
    local eye=CFrame.lookAt(lens,center)*A(0,0,.12*sin(t*3))
    p.dark=.35*rise+.16*gravity-.17*strike
    p.power=.72+2.03*gravity+4.1*flash
    local metal=Enum.Material.Metal
    -- Faceted blades overlap on different axial planes. The pupil
    -- contracts once, just before the negative snaps open.
    for j=1,16 do
        local a=2*pi*j/16
        local iris=eye*A(0,0,a-t*.44-pull*1.82)
        local aperture=2.85-.92*gravity
        local c=iris*F(0,aperture,0)*A(.21+.26*gravity,.09,-.49-.22*gravity)
        draw.box("Shutter",c,2.1,3.98,.44,j%2==0 and "231F4D" or "110E2C",presence,metal)
        draw.box("Slit",c*F(.9,-.34,.235),.072,2.81,.057,j%2==0 and "9A72FF" or "74F9FF",presence*intensity,neon)
        local tick=eye*A(0,0,a+t*.22)*F(0,5.1-.73*gravity,-.22)
        draw.box("Index",tick,.25,j%4==0 and 1.56 or .62,.21,"CBA3FF",presence*intensity,neon)
    end
    draw.box("Pupil",eye*F(0,0,-.55)*A(0,0,pi/4),3.24,3.24,.32,"050518",presence,metal)
    draw.box("Cornea",eye*F(0,0,.43),.32+gravity*.21,2.43-.87*gravity,.4,"E7D7FF",presence*intensity,neon)
    for side=-1,1,2 do
        for j=1,5 do
            local wing=eye*F(side*(4+j*1.24),-j*j*.17,1.25*j)
                *A(.21*j,.16*side,side*(.33+.36*gravity-j*.169))
            local height=(8.7-j*.61)*presence
            draw.box("Mantle",wing,1.44,height,.85,"110C29",presence,metal)
            draw.box("Inlay",wing*F(-side*.56,.42,.46),.067,height*.72,.094,
                j%2==0 and "657FFF" or "D373FF",presence*intensity*.89,neon)
        end
    end
    local beam=T.ease((u-.615)/.115)*(1-T.ease((u-.751)/.082))
    -- Keep the filament behind the stock even during the spin.
    local focus=center-V(0,0,1.34)
    for j=1,3 do
        draw.line("Eclipse",lens,focus,beam*(1.12-.33*j),
            ({"7B28FF","63C8FF","FFF7FF"})[j],beam*intensity*(.13+.26*j),neon)
    end
    -- Kepler-like acceleration. Each ring genuinely crosses the depth plane.
    -- The near arc breaks where it would obscure the subject.
    for side=-1,1,2 do
        local r=(6.92+.83*side)*(1-.55*gravity+.47*flash)
        local orbit=F(center-V(0,0,.45))*A(.19*side+.14*sin(t*2),0,side*(.35+.19*pull))
        local function point(j)
            local a=j*pi/14+side*(.53*t+3.83*pull+1.92*strike)
            return orbit:PointToWorldSpace(V(r*cos(a),0,r*sin(a)))
        end
        for j=1,28 do
            local a,b=point(j),point(j+.89)
            local mid=(a+b)*.5
            local clearance=T.ease((math.abs(mid.X-center.X)-p.size3*2.35)/1.21)
            local opacity=rise*(mid.Z>center.Z and clearance or 1)*(.78-.49*settle)
            local color=side==1 and "63E8FF" or "DC86FF"
            if mid.Y>.15 then
                draw.line("Orbit",a,b,.054+.036*flash,color,opacity*intensity,neon)
                if j%4==0 then
                    local gem=F(mid)*A(t*2+j,-t*3,.56+j)
                    draw.box("Satellite",gem,.43,.84,.43,color,opacity,metal)
                    draw.box("Ice",gem*A(0,.64,0),.24,1.15,.24,"EEF3FF",opacity*intensity,neon)
                end
            end
        end
    end
    -- Curved ground spokes and a receding wave produce lensing without
    -- deforming the shared floor or sampling the player's screen.
    for i=1,10 do
        local function bend(j)
            local r=1+j*1.57+flash*2.46
            local a=i*pi/5+gravity*5.36/(.4+r*.42)+t*.29
            return V(r*cos(a),.105+gravity*3.47/(.18+r),r*sin(a))
        end
        for j=1,4 do
            draw.line("Lensing",bend(j),bend(j+1),.061,"986BFF",presence*intensity*.61,neon)
        end
        local base=bend(4)
        local rail=F(base)*A(0,t+i,.16*cos(i+t))
        local height=(4+2.2*(i%4))*rise*(1-.82*settle)
        local alpha=(base.Z<0 or math.abs(base.X)>4.95) and rise or 0
        draw.box("Aurora",rail*F(0,height*.5,0),.11,height,.14,i%2==0 and "7091FF" or "E95EFF",
            alpha*intensity*(.34+.44*flash-.28*settle),neon)
    end
    local blast=T.unit((t-1.87)/.566)
    draw.ring("Aftershock",F(0,.089,0),.6+12.6*(1-(1-blast)^3),.17,"CD9FFF",
        sin(pi*blast^.58)*intensity,32,.951)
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
    if i==6 then observatory(draw,p,intensity) end
    if i==5 then solar(draw,p,intensity) p.power+=1.3*sin(pi*u)^2 end
    if i==4 then foundry(draw,p,intensity) end
    if i==3 then spectrum(draw,p,intensity) end
    if i==2 then spring(draw,p,intensity) end
end
