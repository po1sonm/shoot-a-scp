-- A stage is evaluated in absolute exposure time. Skips go straight to the
-- settled pose without playing the missed impacts or running delayed tweens.
local Anomaly=require(script.Parent.CaptureAnomaly)
local Frame=require(script.Parent.CaptureFrame)
local T=require(script.Parent.CaptureTiming)
local U,H=UDim2.fromOffset,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local ranks={
    {"NORMAL","BDDFFF",1},
    {"SUPER RARE","86EF54",1.022,"spring"},
    {"EPIC","C388FF",1.047,"epic"},
    {"METALLIC FRAME","9BDEFF",1.045,"alloy"},
    {"GOLDEN FRAME","FFC53A",1.058,"crown"},
    {"BLACK GALACTIC FRAME","E895FF",1.041,"eclipse"},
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
-- Four viewfinder brackets pull in like a shutter, then flip open. The
-- second outline follows four frames behind the first, never crossing the print.
local function brackets(K,parent)
    local marks={}
    for j=1,2 do
        for _,x in ipairs({-1,1}) do
            for _,y in ipairs({-1,1}) do
                local c=j==1 and "C7FF77" or "57FADD"
                table.insert(marks,{x,y,j,tile(K,parent,c),tile(K,parent,c),tile(K,parent,"FFFABE")})
            end
        end
    end
    return function(age)
        for _,p in ipairs(marks) do
            local x,y,j=p[1],p[2],p[3]
            local start=age-(j-1)*.067
            local press=T.ease(start/.154)
            local pop=T.unit((start-.18)/.42)
            local open=1-(1-pop)^3
            local swing=(1-press)*.20+.57*open
            local a=-x*y*swing
            local r=88*(1-press)+142*open
            local w=(50+29*press)*(1-.66*open)
            local alpha=T.ease(start/.07)*(1-pop^2)*(j==1 and 1 or .59)
            local px,py=x*(191+r),y*(221+.54*r)
            local thick=13-3*j-3*pop
            place(p[4],px-x*w*.5*cos(a),py-x*w*.5*sin(a),w,thick,math.deg(a),alpha)
            place(p[5],px+y*w*.5*sin(a),py-y*w*.5*cos(a),thick,w,math.deg(a),alpha)
            place(p[6],px,py,thick*1.63,thick*1.63,45+180*open,alpha)
        end
    end
end
-- Two opposing arcs pass behind the film. Particles appear close at the
-- horizontal extrema of the orbit, then shrink and fall away.
local function spectrum(K,parent)
    local chips={}
    for i=1,28 do
        local p=tile(K,parent,"FFFFFF")
        p.BackgroundColor3=Color3.fromHSV((.56+i*.152)%1,.61,1)
        chips[i]=p
    end
    return function(t,u,light)
        local rise=T.ease(u/.25)
        for i,p in ipairs(chips) do
            local hand=i%2==0 and 1 or -1
            local lane=(i%7)/7
            local a=i*2.39+hand*(t*.91+rise*1.7)
            local z=.55+.45*cos(a)
            local r=(221+lane*132+44*sin(pi*u))*rise
            local x=cos(a)*r*1.18
            local y=sin(a)*r*.69+hand*x*.33
            local w=(4+10*z)*(1+.9*light)
            place(p,x,y,w*(.28+math.abs(cos(t*6+i))),w*1.62,math.deg(a)+270*u,
                rise*(.46+.33*z+.21*light))
        end
    end
end
local function goldFountain(K,parent)
    local shards={}
    for i=1,28 do
        shards[i]=tile(K,parent,({"FFCE2A","FFFAD2","FF9342","FFE678"})[i%4+1])
    end
    return function(t,u,active)
        for i,p in ipairs(shards) do
            local side=i%2==0 and 1 or -1
            local row=i%7
            local f=(u*1.13+.137*i+t*.099)%1
            local r=sin(pi*f)
            local w=(4+2*(i%4))*r
            local x=side*(168+(74+24*row)*r)
            local y=267-559*f+39*cos(i+f*3)
            place(p,x,y,w,w*(1.9+r),side*(31-86*f),active*r)
        end
    end
end
return function(K,back,card,clock,options,play)
    local max=math.min(#clock.start,#ranks)
    local sky=max>=6 and Anomaly(K,back,tile,place)
    local rays=max>=2 and spokes(K,back)
    local corners=max>=2 and brackets(K,back)
    local burst=max>=2 and pop(K,back)
    local chips=max>=3 and spectrum(K,back)
    local inner=max>=3 and spokes(K,back)
    local gold=max>=5 and goldFountain(K,back)
    local metal=max>=4 and Frame(K,card,max)
    local sounded,locks,forging=1,0,false
    local low,charge=false,false
    return function(t,stage,u)
        back.Visible=t>=clock.base
        stage=math.min(stage,max)
        local rank=ranks[stage]
        local prev=ranks[math.max(1,stage-1)]
        local age=t-clock.start[stage]
        local peak=T.beats[stage]
        local since=age-peak
        local tone=H(rank[2])
        local result={size=rank[3],angle=0,x=0,y=0,depth=0,shade=0,flare=0}
        if metal then metal(t,stage,u) end
        if stage==1 then return result end
        local time=math.max(0,since)
        local hit=math.exp(-time*8)*math.sin(36*time)*(1-T.ease(time/.48))*(1-T.ease((u-.92)/.08))
        local spring=sin(pi*T.unit((u-.04)/.48))
        local ramp=T.ease(u/.32)
        result.size=prev[3]+(rank[3]-prev[3])*ramp
        local sparkle=0
        if stage==2 then
            local wind=T.ease(age/.133)*(1-T.ease((age-.133)/.083))
            local launch=T.ease((age-.14)/.108)*(1-T.ease((age-.248)/.19))
            local rock=sin(pi*T.unit((age-.376)/.364))
            result.size+=.174*launch-.132*wind-.047*rock
            result.angle=-9*wind+10*launch-3.4*rock
            result.y=20*wind-34*launch+7*rock
            result.x=8*wind-7*launch+(options.shake and 6*hit or 0)
            result.depth=-.065*wind+.047*launch
            sparkle=sin(pi*T.unit((age-.151)/.253))^2
        elseif stage==3 then
            local inhale=sin(pi*T.unit(u/.245))
            local surge=sin(pi*T.unit((u-.155)/.50))
            local settle=sin(pi*T.unit((u-.66)/.34))
            result.size+=-.14*inhale+.167*surge-.052*settle
            result.angle=11*inhale-13*surge+4*settle
            result.depth=-.19*inhale+.088*surge-.042*settle
            result.x=26*sin(2*pi*u)*sin(pi*u)+(options.shake and 9*hit or 0)
            result.y=-24*surge+11*settle
            sparkle=sin(pi*T.unit((u-.14)/.41))^2
        elseif stage==4 then
            local sweep=sin(pi*u)
            local strike=sin(pi*T.unit((u-.72)/.28))
            result.size+=-.109*sweep+.086*strike
            result.angle=-7*sin(2*pi*u)*sweep+2.6*strike
            result.depth=-.08*sweep
            result.y=12*sweep-(options.shake and 8*hit or 0)
            sparkle=strike^2
            for i,stamp in ipairs({.12,.34,.56}) do
                if age>=stamp and locks<i then
                    locks=i
                    if age-stamp<.09 then play("lock",.56,.86+.13*i) end
                end
            end
        elseif stage==5 then
            if not forging then
                forging=true
                if age<.12 then play("forge") end
            end
            local wind=T.ease(u/.56)
            local open=T.ease((u-.54)/.13)
            local tension=wind*(1-open)
            local crown=sin(pi*T.unit((u-.55)/.43))
            result.size+=-.21*tension+.126*crown
            result.angle=12*sin(2*pi*u)*sin(pi*u)-7*tension+5*crown
            result.depth=-.14*tension+.07*crown
            result.y=31*tension-32*crown
            result.x=options.shake and 10*hit or 0
            sparkle=sin(pi*T.unit((u-.53)/.30))^2
        elseif stage==6 then
            if not low then
                low=true
                if age<.12 then play("void") end
            end
            if not charge and age>=.21 then
                charge=true
                if age<.34 then play("gravity") end
            end
            local pull=T.ease(u/.68)
            local snap=T.ease((u-.71)/.13)
            local tension=pull*(1-snap)
            local spin=T.ease(T.unit((u-.29)/.462)^2.1)
            local finish=sin(pi*T.unit((u-.748)/.252))
            local kick=sin(pi*T.unit((u-.71)/.194))
            result.size+=-.53*tension+.13*kick-.03*finish
            result.angle=360*spin-22*tension+6*finish
            result.x=39*sin(pi*2*u)*tension+(options.shake and 14*hit or 0)
            result.y=67*tension-17*kick+(options.shake and 8*hit or 0)
            result.depth=-.36*tension+.084*kick
            sparkle=sin(pi*T.unit((u-.705)/.143))^2
            sky(t,u,sparkle,options.flash)
        end
        if sounded<stage and since>=0 then
            sounded=stage
            if since<.13 then play(rank[4]) end
        end
        result.title=since>=0 and rank[1] or prev[1]
        local intro=T.ease((since+.085)/.15)
        result.titleScale=since<-.085 and 1 or (since<0 and T.ease(-since/.085)
            or T.ease(since/.105)+.25*sin(pi*T.unit(since/.23))-.06*sin(pi*T.unit((since-.23)/.17)))
        if stage==2 then
            result.titleScale=since<0 and 0 or T.ease(since/.086)
                +.31*sin(pi*T.unit(since/.19))-.082*sin(pi*T.unit((since-.19)/.17))
            result.titleAngle=-8*math.exp(-10*time)*cos(21*time)*(1-u)
        end
        if u>=1 then result.titleScale=1 end
        result.ink=H(prev[2]):Lerp(tone,intro)
        result.flare=options.flash and sparkle*.18 or 0
        result.shade=stage==2 and .065*ramp or .065+.052*ramp
        if stage>=4 then result.shade=.117+.043*ramp end
        if stage>=5 then result.shade=.16+.063*ramp end
        if stage==6 then result.shade=.223+.14*ramp-.061*T.ease((u-.76)/.24) end
        if gold then gold(t,stage==5 and u or 0,stage==5 and ramp or 0) end
        if chips then
            chips(t,stage~=3 and 0 or u,stage==3 and sparkle or 0)
            inner(-t*1.7,1.21+.23*spring,stage>=3 and (.17+sparkle*.15)*(stage==3 and ramp or 1) or 0,result.ink)
        end
        corners(stage==2 and age or 1)
        burst(stage==2 and u or 1)
        rays(t,1+.32*spring,(.14+sparkle*(options.flash and .63 or .19))*(stage==2 and ramp or 1),result.ink)
        return result
    end
end
