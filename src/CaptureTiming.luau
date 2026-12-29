-- Presentation clock, in seconds from receipt of the confirmed item.
local T = {
    shutter = 0.48, roll = 0.62, firstStop = 1.24, stagger = 0.048,
    -- seconds, relative offset XYZ, pitch/yaw/roll in degrees
    poses = {
        {0,     0,   0,   0,    0,   0,   0},
        {0.11,-.13,-.23, .16, -19, -13, -24},
        {0.27, .09, .33,-.13,  28,  16,  43},
        {0.41, .02, .05,-.10,  -4,  -2,  -6},
        {0.48,  0,   0,   0,    0,   0,   0},
        {0.54,  0, .08, .15,   9,   0,   2},
        {0.73,  0,   0,   0,    0,   0,   0},
    },
}
function T.unit(x)
    return math.clamp(x,0,1)
end
function T.ease(x)
    x=T.unit(x)
    return x*x*(3-2*x)
end
function T.pose(t)
    for i=2,#T.poses do
        local a,b=T.poses[i-1],T.poses[i]
        if t<=b[1] then
            local f=T.ease((t-a[1])/(b[1]-a[1]))
            local function v(k) return a[k]+(b[k]-a[k])*f end
            return CFrame.new(v(2),v(3),v(4))*CFrame.Angles(math.rad(v(5)),math.rad(v(6)),math.rad(v(7)))
        end
    end
    return CFrame.identity
end
function T.timeline(item,C)
    local n=#item.dice
    local last=T.firstStop+(n-1)*T.stagger
    local beam=last+.42
    local hit=beam+.41
    local film=hit+.16
    local reveal=film+.64
    -- P(best >= tier floor) for n independent uniform d1000 rolls.
    -- The display rounds DOWN to hundredths. No species odds are included.
    local floor=C.frames[item.tier][1]
    local chance=1-((floor-1)/1000)^n
    local odds=math.min(1000000,math.floor(100/chance+1e-8)/100)
    return {last=last,beam=beam,hit=hit,film=film,reveal=reveal,
        finish=reveal+1.87,odds=odds}
end
return T
