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
    if i==2 then spring(draw,p,intensity) end
end
