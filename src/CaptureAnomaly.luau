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
end
