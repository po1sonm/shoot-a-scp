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
local function track(range,bias,shake,drop)
    local f={}
    local item={id=1,kind=1}
    p.bag[1]=item
    local dt=C.cameras[p.cam].focus
    local steps=math.max(2,math.floor(dt/.075))
    local limit=math.min(7,C.radius*range)*2*math.tan(math.rad(cfg.fov)/2)
    for k=0,steps do
        local x=(bias+noise()*shake)*limit
        local y=(bias*.4+noise()*shake)*limit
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
    local broken=track(38,0,0,true)
    assert(broken.score<80 and broken.focus<=50)
end
local n=20000
for i=1,n do
    p.cam=1+math.floor(rand()*10)
    local q=track(24+rand()*65,noise()*.36,.035+rand()*.21)
    grades[q.rank]+=1
    if q.rank=="S" then assert(q.score>=97 and math.min(q.composition,q.focus,q.distance)>=95) end
end
print("Successful tracks",n,"C/B/A/S",grades.C,grades.B,grades.A,grades.S,grades.S*100/n)
assert(grades.S/n>=.01 and grades.S/n<=.03,"review the synthetic tuning scenario")
assert(grades.S>0 and grades.S<grades.A and grades.A<grades.B and grades.C>0)
