-- Synthetic successful tracks: vary distance, steady bias, jitter and camera duration.
-- A tuning scenario, not telemetry or an in-game quota.
local rb=require("@lune/roblox")
local V=rb.Vector3
local C=require("../src/Catalog")
local cfg=require("../src/QualityConfig")
local Q=require("../src/PhotoQuality")(C,cfg)
local seed=90001
local function rand()
    seed=seed*16807%2147483647
    return seed/2147483647
end
local function noise() return rand()+rand()+rand()-1.5 end
local grades={C=0,B=0,A=0,S=0}
local p={bag={},bestShots={},xp=220,hand=1}
local part={CFrame=rb.CFrame.identity,Size=V.new(2.7,2.6,2.25)}
local direction=V.new(0,0,-1)
local function track(range,bias,shake,drop,assisted)
    local f={}
    local item={id=1,kind=1}
    p.bag[1]=item
    local dt=C.cameras[p.cam].focus
    local steps=math.max(2,math.floor(dt/.075))
    local limit=C.focusRadius(range,false)*range*2*math.tan(math.rad(C.optics.fov)/2)
    for k=0,steps do
        local x=(bias+noise()*shake)*limit
        local y=(bias*.4+noise()*shake)*limit
        if assisted and k>0 then
            local ratio=math.sqrt(x*x+y*y)/limit
            local factor=1-C.assistance(C.cameras[p.cam],ratio,false)
            x*=factor y*=factor
        end
        local a,b,c=Q.measure(part,V.new(x,y,-range),direction,false)
        Q.observe(f,dt*k/steps,a,b,c,not drop or k==0 or k==steps)
    end
    Q.finish(p,f,item,range,true)
    return item.quality
end
for cam=1,10 do
    p.cam=cam
    assert(track(38,0,0).score==100)
    assert(track(38,.62,0).rank=="C")
    local saved=seed
    assert(track(38,0,0,false,true).rank=="S")
    assert(track(38,.62,0,false,true).score<80,"assist bypassed composition")
    seed=saved
    local broken=track(38,0,0,true)
    assert(broken.score<80 and broken.focus<=50)
end
local n=20000
local assistedS=0
for i=1,n do
    p.cam=1+math.floor(rand()*10)
    local range,bias,shake=24+rand()*65,noise()*.36,.035+rand()*.21
    local replay=seed
    local q=track(range,bias,shake)
    seed=replay
    local assisted=track(range,bias,shake,false,true)
    if assisted.rank=="S" then assistedS+=1 end
    grades[q.rank]+=1
    if q.rank=="S" then assert(q.score>=97 and math.min(q.composition,q.focus,q.distance)>=95) end
end
print("Same input with lens assistance",assistedS,"S",assistedS*100/n)
print("Successful tracks",n,"C/B/A/S",grades.C,grades.B,grades.A,grades.S,grades.S*100/n)
assert(assistedS/n>=.01 and assistedS/n<=.03,"review the assisted tuning scenario")
assert(grades.S/n>=.01 and grades.S/n<=.03,"review the synthetic tuning scenario")
assert(grades.S>0 and grades.S<grades.A and grades.A<grades.B and grades.C>0)
