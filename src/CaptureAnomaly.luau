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
    if i==3 then spectrum(draw,p,intensity) end
    if i==2 then spring(draw,p,intensity) end
end
