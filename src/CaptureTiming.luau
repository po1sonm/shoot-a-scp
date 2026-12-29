-- Seconds from receipt of a confirmed item. Blender reads the same keys.
local T = {
    release = .54, catch = 1.30, shutter = 1.50, roll = 1.64,
    firstStop = 2.70, stagger = .04, orbit = .84, flight = 1.16,
    hold = 1, collapse = .67, develop = .53, wobble = .34, readout = 1.32,
    -- time, local XYZ, unwrapped pitch/yaw/roll in degrees
    poses = {
        {0,     0,    0,    0,    0,   0,   0},
        {.25, -.04, -.04,  .04,  -4,  -3,  -3},
        {.42, -.15, -.31,  .16, -24, -10, -16},
        {.54, -.06,  .15, -.04,   3,  -6,  -8},
        {.72,  .11, 1.45, -.25,  87,   9,  12},
        {.92,  .21, 1.94, -.38, 192,  18,  22},
        {1.12, .13, 1.51, -.26, 292,   9,  11},
        {1.30,  0,   .12, -.04, 356,  -2,  -3},
        {1.38,-.03, -.17,  .11, 371,  -4,  -5},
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
function T.timeline(item,C)
    local n=#item.dice
    local last=T.firstStop+(n-1)*T.stagger
    local beam=last+T.orbit
    local hit=beam+T.flight
    local film=hit+T.hold
    local transfer=film+T.collapse
    local printAt=transfer+T.develop
    local reveal=printAt+T.wobble
    -- P(best >= tier floor) for n independent uniform d1000 rolls.
    -- The display rounds DOWN to hundredths. No species odds are included.
    local floor=C.frames[item.tier][1]
    local chance=1-((floor-1)/1000)^n
    local odds=math.min(1000000,math.floor(100/chance+1e-8)/100)
    return {last=last,beam=beam,hit=hit,film=film,transfer=transfer,printAt=printAt,reveal=reveal,
        finish=reveal+T.readout,odds=odds}
end
return T
