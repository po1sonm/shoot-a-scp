-- A stage is evaluated in absolute exposure time. Skips go straight to the
-- settled pose without playing the missed impacts or running delayed tweens.
local T=require(script.Parent.CaptureTiming)
local U,H=UDim2.fromOffset,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local ranks={
    {"NORMAL","BDDFFF",1,0},
    {"SUPER RARE","86EF54",1.022,.18,"spring"},
}
local function tile(K,parent,c)
    local p=K.new(parent,"Frame",0,0,1,1)
    p.BackgroundColor3=H(c)
    p.AnchorPoint=Vector2.new(.5,.5)
    return p
end
local function place(p,x,y,w,h,angle,alpha)
    p.Visible=alpha>.003 and w>0 and h>0
    if not p.Visible then return end
    p.Position=U(x,y)
    p.Size=U(w,h)
    p.Rotation=angle
    p.BackgroundTransparency=1-T.unit(alpha)
end
local function spokes(K,parent)
    local strips={}
    for i=1,18 do
        local p=tile(K,parent,"FFFFFF")
        local g=Instance.new("UIGradient",p)
        g.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.33,.04),NumberSequenceKeypoint.new(1,1)})
        strips[i]=p
    end
    return function(t,scale,light,tint)
        for i,p in ipairs(strips) do
            local a=i*pi/9+t*.18
            local radius=(266+21*sin(i*7.9+t*2))*scale
            p.BackgroundColor3=i%3==0 and H("FFFFDC") or tint
            place(p,cos(a)*radius,sin(a)*radius,(240+i%4*32)*scale,10+(i%3)*16,math.deg(a),light)
        end
    end
end
local function pop(K,parent)
    local stars={}
    for i=1,18 do
        stars[i]=tile(K,parent,i%3==0 and "FFF69D" or "B7FF8C")
    end
    return function(u)
        for i,p in ipairs(stars) do
            local k=T.unit((u-.14-i%4*.024)/.73)
            local a=2.4*i-.46*k
            local r=152+(130+33*(i%4))*(1-(1-k)^3)
            local w=(9+4*(i%3))*sin(pi*k^.59)
            place(p,cos(a)*r*1.14,sin(a)*r+54*k*k,w,w,45+185*k,.96)
        end
    end
end
return function(K,back,card,clock,options,play)
    local max=math.min(#clock.start,#ranks)
    local rays=max>=2 and spokes(K,back)
    local burst=max>=2 and pop(K,back)
    local sounded=1
    return function(t,stage,u)
        back.Visible=t>=clock.base
        stage=math.min(stage,max)
        local rank=ranks[stage]
        local prev=ranks[math.max(1,stage-1)]
        local age=t-clock.start[stage]
        local peak=rank[4]
        local since=age-peak
        local tone=H(rank[2])
        local result={size=rank[3],angle=0,x=0,y=0,depth=0,shade=0,flare=0}
        if stage==1 then return result end
        local time=math.max(0,since)
        local hit=math.exp(-time*8)*math.sin(36*time)*(1-T.ease(time/.48))
        local spring=sin(pi*T.unit((u-.04)/.48))
        local ramp=T.ease(u/.32)
        result.size=prev[3]+(rank[3]-prev[3])*ramp
        local sparkle=0
        if stage==2 then
            local wind=T.ease(u/.13)*(1-T.ease((u-.13)/.13))
            result.size+=.126*spring-.112*wind-.039*sin(pi*T.unit((u-.52)/.36))
            result.angle=-7*wind+9*spring-3.8*sin(pi*T.unit((u-.52)/.48))
            result.y=16*wind-29*spring
            result.x=options.shake and 6*hit or 0
            sparkle=sin(pi*T.unit((u-.13)/.57))^2
        end
        if sounded<stage and since>=0 then
            sounded=stage
            if since<.13 then play(rank[5]) end
        end
        result.title=since>=0 and rank[1] or prev[1]
        local intro=T.ease((since+.085)/.15)
        result.titleScale=since<-.085 and 1 or (since<0 and T.ease(-since/.085)
            or T.ease(since/.105)+.25*sin(pi*T.unit(since/.23))-.06*sin(pi*T.unit((since-.23)/.17)))
        if stage==2 and since<0 then result.titleScale=0 end
        result.ink=H(prev[2]):Lerp(tone,intro)
        result.flare=options.flash and sparkle*.18 or 0
        result.shade=.065*ramp
        burst(stage==2 and u or 1)
        rays(t,1+.32*spring,(.14+sparkle*(options.flash and .63 or .19))*ramp,result.ink)
        return result
    end
end
