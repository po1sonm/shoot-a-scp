-- Seconds from receipt of a confirmed item. Blender reads the same keys.
local T = {
    release = .54, catch = 1.30, shutter = 1.50, roll = 1.64,
    firstStop = 2.70, stagger = .04, orbit = .84, flight = 1.16,
    hold = 1, collapse = .67, develop = .53, wobble = .34, readout = 2.07,
    -- time, local XYZ, unwrapped pitch/yaw/roll in degrees
    poses = {
        {0,     0,    0,    0,    0,   0,   0},
        {.25, -.04, -.04,  .04,  -4,  -3,  -3},
        {.42, -.19, -.34,  .18, -27, -13, -19},
        {.54, -.06,  .15, -.04,   3,  -6,  -8},
        {.64,  .08, 1.03, -.20,  56,   3,   9},
        {.76,  .23, 1.79, -.37, 128,  18,  21},
        {.92,  .31, 2.13, -.49, 190,  26,  27},
        {1.04, .26, 1.93, -.43, 234,  18,  19},
        {1.18, .10, 1.21, -.21, 312,   5,   4},
        {1.30,  0,   .12, -.04, 356,  -2,  -3},
        {1.38,-.04, -.19,  .12, 372,  -5,  -6},
        {1.46,-.01, -.02,  .01, 361,  -1,  -1},
        {1.50,  0,    0,    0,  360,   0,   0},
        {1.57,  0,   .06,  .13, 367,   0,   2},
        {1.78,  0,    0,    0,  360,   0,   0},
    },
}
function T.unit(x)
    return math.clamp(x,0,1)
end
function T.ease(x)
    x=T.unit(x)
    return x*x*(3-2*x)
end
-- Monotone cubic tangents carry velocity through intermediate keys.
local function slope(i,k)
    local a,b,c=T.poses[i-1],T.poses[i],T.poses[i+1]
    if not a or not c then return 0 end
    local l,r=(b[k]-a[k])/(b[1]-a[1]),(c[k]-b[k])/(c[1]-b[1])
    if l*r<=0 then return 0 end
    return 2*l*r/(l+r)
end
function T.pose(t)
    for i=2,#T.poses do
        local a,b=T.poses[i-1],T.poses[i]
        if t<=b[1] then
            local dt=b[1]-a[1]
            local u=T.unit((t-a[1])/dt)
            local f=T.ease(u)
            local function v(k)
                return a[k]+(b[k]-a[k])*f+dt*u*(1-u)*((1-u)*slope(i-1,k)-u*slope(i,k))
            end
            return CFrame.new(v(2),v(3),v(4))*CFrame.Angles(math.rad(v(5)),math.rad(v(6)),math.rad(v(7)))
        end
    end
    return CFrame.identity
end
-- From the white print's single wobble to the last earned stage.
T.durations={0,.74,.92,1.14,1.32,2.52}
-- This is a terminal result, never a detour in SilverPrint.
-- Terminal gold borrows only frames 423..490 of the existing metallic take.
T.gold={lead=67/30,length=192/30,fire=27/30,stamp=119/30,crest=148/30}
-- Magnetic Forge has its own ending. The pickups inside tiers 5 and 6 stay intact.
T.steel={length=207/30,read=207,land=154,strikes={112,76,102,90}}
-- Inherit the approved exposure through the last wide gold composition.
-- Disabling this restores the unedited SilverPrint finale without an asset change.
T.horizon={enabled=true,start=505,burst=209,land=278,read=339}
T.locks={.12,.34,.56,.91}
T.beats={0,.18,.25,.91,.84,1.87}
function T.timeline(item)
    local n=#item.dice
    -- Only a server-earned Black Galactic print runs the approved 30 fps take.
    if item.tier==6 then
        local optical=T.timeline({tier=5,dice=item.dice,opticalOnly=true})
        local last=190/30
        local marks={{0,0},{49/30,.42},{58/30,T.release},{72/30,.92},{87/30,T.catch},
            {94/30,1.46},{129/30,T.shutter},{142/30,T.roll},{last,optical.last},
            {211/30,optical.beam},{244/30,optical.hit},{274/30,optical.film},
            {284/30,optical.transfer},{300/30,optical.printAt},{323/30,optical.base}}
        local function motion(t)
            for i=2,#marks do
                local a,b=marks[i-1],marks[i]
                if t<=b[1] then return a[2]+(b[2]-a[2])*T.unit((t-a[1])/(b[1]-a[1])) end
            end
            return optical.base+t-323/30
        end
        return {silver=true,horizon=T.horizon.enabled,optical=optical,motion=motion,last=last,beam=211/30,hit=244/30,
            film=274/30,transfer=284/30,printAt=300/30,base=323/30,
            start={323/30,323/30,382/30,423/30,490/30,540/30},reveal=844/30,finish=844/30+T.readout}
    end
    local last=T.firstStop+(n-1)*T.stagger
    local beam=last+T.orbit
    local hit=beam+T.flight
    local film=hit+T.hold
    local transfer=film+T.collapse
    local printAt=transfer+T.develop
    local base=printAt+T.wobble
    local start={base}
    local reveal=base
    local gold=item.tier==5 and not item.opticalOnly
    local steel=item.tier==4
    for i=2,item.tier do
        start[i]=reveal
        reveal+=if steel and i==4 then T.steel.length elseif gold and i==4 then T.gold.lead elseif gold and i==5 then T.gold.length else T.durations[i]
    end
    return {steel=steel,gold=gold,last=last,beam=beam,hit=hit,film=film,transfer=transfer,printAt=printAt,
        base=base,start=start,reveal=reveal,finish=reveal+T.readout}
end
function T.phase(clock,t)
    if clock.steel and t>=clock.reveal then return 4,1 end
    if clock.gold and t>=clock.reveal then return 5,1 end
    if t<clock.base then return 1,0 end
    for i=#clock.start,2,-1 do
        if t>=clock.start[i] then
            return i,T.unit((t-clock.start[i])/((clock.start[i+1] or clock.reveal)-clock.start[i]))
        end
    end
    return 1,1
end
-- Monotone log interpolation, including very small first upgrades on eight dice.
-- This is a dial between certified stops, never an estimate of a new roll.
function T.dial(exposure,i,u)
    local last=exposure.steps[i].oneIn
    if i==1 or u>=1 then return last end
    local first=exposure.steps[i-1].oneIn
    -- Continuous travel, with the highest velocity near each practical impact.
    local peak=T.beats[i]/T.durations[i]
    if #exposure.steps==4 and i==4 then
        local f=u*T.steel.length*30
        local travel=.26*u+.16*T.ease((f-14)/52)+.25*T.ease((f-138)/26)+.05*T.ease((f-174)/30)
        for _,n in ipairs(T.steel.strikes) do travel+=.07*T.ease((f-n+5)/10) end
        return math.clamp(first*(last/first)^travel,first,last)
    end
    if #exposure.steps==5 and i==5 then
        local f=u*T.gold.length*30
        local travel=.28*u+.23*T.ease((f-18)/28)+.33*T.ease((f-99)/35)+.16*T.ease((f-134)/34)
        return math.clamp(first*(last/first)^travel,first,last)
    end
    if #exposure.steps==6 then
        if i==2 then peak=(371-323)/(382-323) end
        if i==6 and T.horizon.enabled then
            local f=u*304+35
            local distance=.24*u+.22*T.ease((f-43)/110)+.18*T.ease((f-136)/60)
                +.27*T.ease((f-206)/35)+.09*T.ease((f-264)/40)
            return math.clamp(first*(last/first)^distance,first,last)
        end
        if i==6 then peak=(718-540)/(844-540) end
    end
    -- Keep the whole pulse inside the interval even for the late fourth lock.
    local radius=math.min(.24,peak,1-peak)
    local f=.38*u+.62*T.ease((u-peak+radius)/(2*radius))
    return math.clamp(first*(last/first)^f,first,last)
end
return T
