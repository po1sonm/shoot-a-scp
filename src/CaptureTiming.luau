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
T.locks={.12,.34,.56,.91}
T.beats={0,.18,.25,.91,.84,1.87}
function T.timeline(item)
    local n=#item.dice
    local last=T.firstStop+(n-1)*T.stagger
    local beam=last+T.orbit
    local hit=beam+T.flight
    local film=hit+T.hold
    local transfer=film+T.collapse
    local printAt=transfer+T.develop
    local base=printAt+T.wobble
    local start={base}
    local reveal=base
    for i=2,item.tier do
        start[i]=reveal
        reveal+=T.durations[i]
    end
    return {last=last,beam=beam,hit=hit,film=film,transfer=transfer,printAt=printAt,
        base=base,start=start,reveal=reveal,finish=reveal+T.readout}
end
function T.phase(clock,t)
    if t<clock.base then return 1,0 end
    for i=#clock.start,2,-1 do
        if t>=clock.start[i] then return i,T.unit((t-clock.start[i])/T.durations[i]) end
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
    -- Keep the whole pulse inside the interval even for the late fourth lock.
    local radius=math.min(.24,peak,1-peak)
    local f=.38*u+.62*T.ease((u-peak+radius)/(2*radius))
    return math.clamp(first*(last/first)^f,first,last)
end
return T
