-- Local pad coordinates. One server-authored leg, sampled on the same clock by all viewers.
local P={margin=.65,gap=.20,maxRadius=2.15}
local function square(x,z) return x*x+z*z end
function P.inside(x,z,r,w,h)
    return type(x)=="number" and type(z)=="number"
        and math.abs(x)+r+P.margin<=w/2 and math.abs(z)+r+P.margin<=h/2
end
function P.contains(pos,size)
    return math.abs(pos.X)<=size.X*.5 and math.abs(pos.Z)<=size.Z*.5
        and pos.Y>=size.Y*.5 and pos.Y<=9
end
function P.clear(x,z,r,others,ignore)
    for id,b in others do
        if id~=ignore and square(x-b.x,z-b.z)<(r+b.r+P.gap)^2 then return false end
    end
    return true
end
-- Uniform candidates across the usable pad. Bounded even when crowded.
function P.pick(w,h,r,items,people,random)
    local rx,rz=w*.5-r-P.margin,h*.5-r-P.margin
    if rx<=0 or rz<=0 then return end
    for _=1,64 do
        local x,z=(2*random()-1)*rx,(2*random()-1)*rz
        if P.clear(x,z,r,items) and P.clear(x,z,r,people) then return {x=x,z=z} end
    end
end
-- The full turning disk must clear the fence and other pets. Check players
-- against the actual horizontal footprint at placement (head along -X).
function P.reptileSpot(w,h,r,items,people)
    local x,z=w*.5-r-P.margin-.01,h*.5-r-P.margin-.01
    if x<0 or z<0 then return end
    local function try(a,b)
        if not P.inside(a,b,r,w,h) or not P.clear(a,b,r,items) then return end
        for _,pl in people do
            local dx=math.max(0,math.abs(a-pl.x)-r)
            local dz=math.max(0,math.abs(b-pl.z)-r*.37)
            if square(dx,dz)<(pl.r+P.gap)^2 then return end
        end
        return {x=a,z=b}
    end
    for _,a in {-x,x} do for _,b in {z,-z} do
        local point=try(a,b) if point then return point end
    end end
    -- If the random search and corners fail, sample the entire legal area.
    local nx,nz=math.max(1,math.ceil(x*2)),math.max(1,math.ceil(z*2))
    for i=0,nx do for j=0,nz do
        local point=try(-x+2*x*i/nx,-z+2*z*j/nz)
        if point then return point end
    end end
end
-- Stable fallback only for legacy/invalid saves. Players are never snapped to it.
function P.restore(pos,r,w,h,others)
    if type(pos)=="table" and P.inside(pos.x,pos.z,r,w,h) and P.clear(pos.x,pos.z,r,others) then
        return {x=pos.x,z=pos.z}
    end
    for j=0,3 do
        for i=0,3 do
            local x,z=(i-1.5)*w/4,(j-1.5)*h/4
            if P.inside(x,z,r,w,h) and P.clear(x,z,r,others) then return {x=x,z=z} end
        end
    end
    for x=-11,11 do for z=-10,10 do
        if P.inside(x,z,r,w,h) and P.clear(x,z,r,others) then return {x=x,z=z} end
    end end
end
function P.fit(m,v)
    if m:GetAttribute("WalkRig")=="SCP-682" then
        -- Centre the swept disk on Core. The longest horizontal reach across the
        -- stride and turns is below 6.05 at unit scale, including the tail tip.
        -- Containment-only scale; preserve the swept disk, visual footprint and field rig.
        local scale=math.clamp(.95+.20*((v.size or 1)-1),.91,.99)
        m:ScaleTo(scale)
        local height=m.PrimaryPart.Size.Y
        return 6.10*scale,height/2+.00035,height
    end
    m:ScaleTo(v.size or 1)
    local cf,sz=m:GetBoundingBox()
    local offset=m:GetPivot():PointToObjectSpace(cf.Position)
    local r=math.sqrt(square(math.abs(offset.X)+sz.X/2,math.abs(offset.Z)+sz.Z/2))
    if m:GetAttribute("WalkRig")=="SCP-096" then r+=.18*m:GetScale() end
    if r>P.maxRadius then m:ScaleTo(m:GetScale()*P.maxRadius/r) r=P.maxRadius end
    cf,sz=m:GetBoundingBox()
    return r,m:GetPivot().Y-cf.Y+sz.Y/2,sz.Y
end
local function distance2(x,z,a,b,c,d)
    local dx,dz=c-a,d-b
    local u=math.clamp(((x-a)*dx+(z-b)*dz)/math.max(.000001,square(dx,dz)),0,1)
    return square(x-a-u*dx,z-b-u*dz)
end
function P.blocked(x,z,r,b)
    return distance2(x,z,b.x,b.z,b.tx,b.tz)<(r+b.r+P.gap)^2
end
local function crosses(x,z,u,v,r,b)
    local dx,dz=u-x,v-z
    local fx,fz=b.tx-b.x,b.tz-b.z
    local det=dx*fz-dz*fx
    if math.abs(det)>.000001 then
        local s=((b.x-x)*fz-(b.z-z)*fx)/det
        local t=((b.x-x)*dz-(b.z-z)*dx)/det
        if s>=0 and s<=1 and t>=0 and t<=1 then return true end
    end
    return P.blocked(x,z,r,b) or P.blocked(u,v,r,b)
        or math.min(distance2(b.x,b.z,x,z,u,v),distance2(b.tx,b.tz,x,z,u,v))<(r+b.r+P.gap)^2
end
function P.rest(x,z,yaw,phase,now)
    return {x=x,z=z,tx=x,tz=z,yaw=yaw,phase=phase,at=now,turn=0,delta=0,length=0,duration=0}
end
function P.sample(a,now)
    local t=math.max(0,now-a.at)
    if t<a.turn then
        local f=t/a.turn
        local heading=f
        if a.quadruped then
            local steps=f*a.pairs
            local u=steps%1
            heading=(math.floor(steps)+u*u*(3-2*u))/a.pairs
        end
        return a.x,a.z,a.yaw+a.delta*heading,a.phase,f
    end
    t-=a.turn
    if t>=a.duration then return a.tx,a.tz,a.yaw+a.delta,a.phase+a.length end
    local ramp=.18
    local d=if t<ramp then t*t*a.speed/(2*ramp)
        elseif t>a.duration-ramp then a.length-(a.duration-t)^2*a.speed/(2*ramp)
        else (t-ramp*.5)*a.speed
    local f=d/a.length
    return a.x+(a.tx-a.x)*f,a.z+(a.tz-a.z)*f,a.yaw+a.delta,a.phase+d
end
function P.plan(b,others,w,h,now,random)
    local x,z,yaw,phase=P.sample(b.route,now)
    local rx,rz=w/2-b.r-P.margin,h/2-b.r-P.margin
    for trial=1,20 do
        local dx,dz=(random()*2-1)*rx-x,(random()*2-1)*rz-z
        if b.quadruped and trial<=5 then
            -- Favour full strides across the wide axis over shuffling in one corner.
            dx=(if x<0 then rx else -rx)-x
            if square(dx,dz)<(2*b.step)^2 then continue end
        end
        local length=math.sqrt(square(dx,dz))
        if length<b.step then continue end
        local target=math.min(length,if trial<8 then 5+random()*11 else b.step+random()*4)
        if b.quadruped then target=math.min(target,b.step*(2+random()*3)) end
        local travel=math.floor(target/b.step)*b.step
        if travel<b.step then continue end
        local tx,tz=x+dx*travel/length,z+dz*travel/length
        local free=true
        for _,other in others do
            if other~=b and crosses(x,z,tx,tz,b.r,other) then free=false break end
        end
        if not free then continue end
        local diff=math.atan2(-dx,-dz)-yaw
        local delta=math.atan2(math.sin(diff),math.cos(diff))
        local pairs=math.max(1,math.ceil(math.abs(delta)/math.rad(b.quadruped and 11 or 30)))
        local speed=b.speed*(b.rig and 1 or (.90+.20*random()))
        return {x=x,z=z,tx=tx,tz=tz,yaw=yaw,phase=phase,at=now+.16,
            turn=b.rig and pairs*(b.quadruped and .40 or .28) or .2+math.abs(delta)*.19,pairs=pairs,delta=delta,
            quadruped=b.quadruped,
            speed=speed,length=travel,duration=travel/speed+.18}
    end
end
return P
