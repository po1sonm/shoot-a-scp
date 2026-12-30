-- Absolute-time motion shared by the client and the Blender bake.
local T=require(script.Parent.CaptureTiming)
local H,F,A,V=Color3.fromHex,CFrame.new,CFrame.Angles,Vector3.new
local pi,sin,cos=math.pi,math.sin,math.cos
local ranks={
    {"NORMAL","BDDFFF",1},
    {"SUPER RARE","86EF54",1.022,"spring"},
    {"EPIC","C388FF",1.047,"epic"},
    {"METALLIC FRAME","9BDEFF",1.045,"alloy"},
    {"GOLDEN FRAME","FFC53A",1.058,"crown"},
    {"BLACK GALACTIC FRAME","E895FF",1.041,"eclipse"},
}

local sizes={1,1.14,1.31,1.4,1.53,1.76}
local function transform(t,clock,p,i,u,asp)
    local f=T.ease((t-clock.film)/T.collapse)
    local drop=T.unit((t-clock.transfer)/T.develop)
    local rock=T.unit((t-clock.printAt)/T.wobble)
    local bounce=4*rock*(1-rock)
    local settle=sin(2*pi*rock)*(1-rock)^2
    local rise=T.ease(u)
    local first=sizes[math.max(1,i-1)]
    local step=first+(sizes[i]-first)*rise
    local bloom=i==1 and 0 or sin(pi*u)^2
    local size=step*p.size*(.45+.35*f+.2*T.ease(drop)+.042*bounce)
    local roll=math.rad(-p.angle)+.29*(1-f)-.17*sin(pi*drop)+.21*settle
    local yaw=-.24-.83*(1-f)+.74*sin(pi*drop)+.14*bounce+(p.yaw or 0)
    local pitch=-.07-.38*(1-f)-.19*sin(pi*drop)+.10*settle+(p.pitch or 0)
    local rot=A(0,yaw,0)*A(pitch,0,roll)
    -- Support the lowest corner on the tangent plane, including the bevels.
    local trim=i>=4 and .27*(i==4 and T.ease(u/.23) or 1) or 0
    local extent=size*((1.76+trim)*math.abs(rot.RightVector.Y)
        +(2.12+trim)*math.abs(rot.UpVector.Y)+.16*math.abs(rot.LookVector.Y))
    local gap=1.94*(1-drop^2)+.32*bounce+math.max(0,p.lift or 0)
    local center=V(.009*p.x,extent+gap+.047,.31*sin(pi*drop)+p.depth*3.1)
    p.cf=F(center)*rot
    p.half=extent
    p.size3=size
    p.gap=gap
    p.fold=f
    p.drop=drop
    p.stage=i
    p.u=u
    p.light=p.light or 0
    p.age=t-clock.start[i]
    p.t=t
    -- Dolly and orbit are independent of the roll and tilt of the print.
    local angle=.46*(1-drop)-.23*T.ease(drop)+.28*T.ease(rock)+(p.orbit or 0)
    local fov=39+4*(1-drop)+2*bloom+(p.fov or 0)
    local narrow=math.max(1,.94/math.max(.32,asp))
    local range=math.max(10.65*step,extent*4.78)*narrow+(p.pullback or 0)
    local aim=V(center.X*.42,center.Y*.84+.34*step+(p.lookUp or 0),0)
    local eye=aim+V(sin(angle)*range,step*(1.17+1.6*(1-drop))+(p.crane or 0),cos(angle)*range)
    p.camera=CFrame.lookAt(eye,aim)*A(0,0,(p.bank or 0)+.025*settle)
    p.fov=fov
    return p
end
return function(clock,options,play)
    local max=math.min(#clock.start,#ranks)
    local sounded,locks,forging=1,0,false
    local low,charge=false,false
    return function(t,stage,u,aspect)
        stage=math.min(stage,max)
        local rank=ranks[stage]
        local prev=ranks[math.max(1,stage-1)]
        local age=t-clock.start[stage]
        local peak=T.beats[stage]
        local since=age-peak
        local tone=H(rank[2])
        local result={size=rank[3],angle=0,x=0,y=0,depth=0,shade=0,flare=0}
        if stage==1 then
            result.title=rank[1]
            result.ink=tone
            return transform(t,clock,result,1,0,aspect)
        end
        local time=math.max(0,since)
        local hit=math.exp(-time*8)*math.sin(36*time)*(1-T.ease(time/.48))*(1-T.ease((u-.92)/.08))
        -- A stage cannot advance past the server result.
        local ramp=T.ease(u/.32)
        result.size=prev[3]+(rank[3]-prev[3])*ramp
        local sparkle=0
        if stage==2 then
            local wind=T.ease(age/.133)*(1-T.ease((age-.133)/.083))
            local launch=T.ease((age-.14)/.108)*(1-T.ease((age-.248)/.19))
            local rock=sin(pi*T.unit((age-.376)/.364))
            result.size+=.206*launch-.159*wind-.047*rock
            result.angle=-10*wind+11*launch-3.4*rock
            result.y=20*wind-34*launch+7*rock
            result.x=8*wind-7*launch+(options.shake and 6*hit or 0)
            result.depth=-.065*wind+.047*launch
            result.lift=.13*wind+1.43*sin(pi*T.unit((age-.141)/.435))^1.4+.22*rock
            result.yaw=.46*wind-.26*launch+.16*rock
            result.pitch=.13*wind-.16*launch
            result.orbit=.26*sin(pi*u)^2
            result.crane=-.92*launch
            result.bank=options.shake and -.025*hit or 0
            result.pullback=.83*wind+.26*rock
            sparkle=sin(pi*T.unit((age-.151)/.253))^2
        elseif stage==3 then
            local inhale=T.ease(u/.165)*(1-T.ease((u-.165)/.129))
            local surge=T.ease((u-.196)/.164)*(1-T.ease((u-.36)/.293))
            local settle=sin(pi*T.unit((u-.557)/.443))^2
            result.size+=-.203*inhale+.235*surge-.081*settle
            result.angle=12*inhale-14*surge+5*settle
            result.depth=-.22*inhale+.089*surge-.057*settle
            result.parallax=.32*inhale-.22*surge+.091*settle
            result.x=53*sin(2*pi*u)*sin(pi*u)+(options.shake and 8*hit or 0)
            result.y=-22*surge+16*settle
            result.lift=.38*inhale+1.79*surge+.24*settle
            result.yaw=.75*inhale-.63*surge+.23*settle
            result.pitch=.29*inhale-.24*surge
            result.orbit=-.38*sin(pi*u)^2+.24*sin(2*pi*u)*sin(pi*u)^2
            result.crane=1.5*inhale-1.09*surge
            result.bank=options.shake and .045*hit or 0
            result.pullback=1.34*inhale+.54*settle
            sparkle=sin(pi*T.unit((u-.177)/.362))^2
        elseif stage==4 then
            local sweep=sin(pi*u)
            local strike=sin(pi*T.unit((u-.713)/.287))^2
            result.size+=-.109*sweep+.086*strike
            result.angle=-7*sin(2*pi*u)*sweep+2.6*strike
            result.depth=-.08*sweep
            result.yaw=.48*sin(2*pi*u)*sweep
            result.orbit=.45*sweep
            result.pitch=-.22*sweep
            result.crane=1.88*sin(2*pi*u)*sweep
            result.lift=.62*T.ease(u/.2)*(1-T.ease((u-.61)/.188))
            result.bank=options.shake and -.038*hit or 0
            result.pullback=.86*sweep
            result.y=12*sweep+13*strike-(options.shake and 8*hit or 0)
            sparkle=strike^2
            for i,stamp in ipairs(T.locks) do
                local dt=age-stamp
                local impulse=sin(pi*T.unit(dt/.177))^2
                result.angle+=(i%2==1 and -1 or 1)*1.9*impulse
                result.y+=impulse*5
                if i<4 and age>=stamp and locks<i then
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
            local open=T.ease((u-.524)/.128)
            local tension=wind*(1-open)
            local crown=T.ease((u-.55)/.127)*(1-T.ease((u-.677)/.32))
            result.size+=-.21*tension+.126*crown
            result.angle=13*sin(2*pi*u)*sin(pi*u)-9*tension+9*crown
            result.parallax=-.19*tension+.13*crown
            result.depth=-.14*tension+.07*crown
            result.lift=.44*tension+1.91*crown
            result.yaw=-.48*tension+.31*crown
            result.pitch=.13*tension-.23*crown
            result.orbit=.34*tension-.21*crown
            result.crane=1.35*tension-1.42*crown
            result.pullback=1.58*tension+.78*crown
            result.bank=options.shake and -.041*hit or 0
            result.y=31*tension-32*crown
            result.x=17*sin(pi*2*u)*tension+(options.shake and 10*hit or 0)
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
            local spin=T.ease(T.unit((u-.238)/.508)^2.48)
            local finish=sin(pi*T.unit((u-.748)/.252))
            local kick=sin(pi*T.unit((u-.71)/.194))
            result.size+=-.593*tension+.179*kick-.048*finish
            result.angle=360*spin-26*tension+8*finish
            result.x=49*sin(pi*2*u)*tension+(options.shake and 14*hit or 0)
            result.y=67*tension-17*kick+(options.shake and 8*hit or 0)
            result.depth=-.37*tension+.085*kick
            result.parallax=.40*tension*sin(2*pi*spin)-.12*kick
            result.eclipse=tension
            result.lift=3.12*tension+1.94*kick+.64*finish
            result.yaw=.69*sin(2*pi*u)*tension+.18*kick
            result.pitch=-.42*tension+.27*kick
            result.orbit=.34*sin(2*pi*u)*pull-.24*kick
            result.crane=2.41*tension-1.42*kick
            result.lookUp=1.5*tension
            result.pullback=5.07*tension+1.16*finish
            result.fov=3.54*tension
            result.bank=options.shake and (.07*hit-.032*tension) or 0
            sparkle=sin(pi*T.unit((u-.705)/.143))^2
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
        if stage==6 and since>=0 then
            local rising=T.ease(since/.128)
            result.titleScale=rising+.14*sin(pi*T.unit(since/.257))-.052*sin(pi*T.unit((since-.257)/.208))
            result.titleDrop=-27*(1-rising)+6*sin(pi*T.unit(since/.285))
            result.ink=H("CEF8FF"):Lerp(tone,T.ease(time/.49))
        end
        if stage==5 and since>=0 then
            result.titleDrop=19*(1-T.ease(time/.138))-7*sin(pi*T.unit(time/.241))
            result.titleScale*=1+.105*sin(pi*T.unit(time/.238))
        end
        if stage==4 and since>=0 then
            local drop=T.ease(time/.086)
            result.titleScale=drop*(1+.11*sin(pi*T.unit(time/.20)))
            result.titleDrop=-18*(1-drop)+5*sin(pi*T.unit(time/.19))
        end
        if stage==3 and since>=0 then
            result.titleAngle=11*math.exp(-8*time)*cos(16*time)*(1-u)
            result.titleScale*=1+.105*sin(pi*T.unit(time/.268))
        end
        if u>=1 then result.titleScale=1 end

        result.ink=result.ink or H(prev[2]):Lerp(tone,intro)
        result.light=sparkle
        result.flare=options.flash and sparkle*.075 or 0
        result.lift=result.lift or math.max(0,-result.y*.014)
        return transform(t,clock,result,stage,u,aspect)
    end
end
