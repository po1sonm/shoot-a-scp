local E=require("../src/Evasion")
local C=require("../src/Catalog")
local gameNew=require("../src/Game")
math.randomseed(49496)
local peak,back,total=0,false,0
for rarity=1,8 do
    local count=0
    for run=1,100 do
        local side=if run%2==0 then 1 else -1
        local depth=if run%3==0 then 27 else 405
        local duration=math.random(10,16)
        local t={start=50000,expires=50000+duration}
        local move,lastX,lastZ
        local offset=math.random()*.45*duration
        for frame=0,math.floor((duration-offset)*60) do
            local age=offset+frame/60
            local now=t.start+age
            if frame%5==0 then
                local at,y,z=E.plan(t,rarity,now,math.random)
                if at then
                    assert(rarity>=3 and now+E.tuning[rarity].duration<=t.evadeUntil)
                    assert(t.evadeUntil<=t.expires-1.6)
                    move={X=at,Y=y,Z=z}
                    count+=1
                end
                for _=2,6 do
                    assert(not E.plan(t,rarity,now,math.random))
                end
            end
            local x,z=E.sample(age,duration,side,depth,rarity,move)
            assert(math.abs(x)<=46 and math.abs(z+depth)<=4.8)
            if now>=t.expires-1.6 or rarity<=2 then
                assert(x==side*(46-92*(age/duration)) and z==-depth)
            end
            if lastX then
                peak=math.max(peak,60*math.sqrt((x-lastX)^2+(z-lastZ)^2))
                if (x-lastX)*side>0 then back=true end
            end
            lastX,lastZ=x,z
        end
        local x,z=E.sample(duration,duration,side,depth,rarity,move)
        assert(x==-46*side and z==-depth)
    end
    print("Rarity",rarity,"maneuvers per encounter",count/100)
    assert(if rarity<=2 then count==0 else count>=100)
    total+=count
end
assert(back and peak<58)
-- Screen-space separation from a straight walker at 68 degrees vertical FOV.
-- Exercise timing for every lens, including the 120 ms base focus.
for rarity=3,8 do
    for _,lens in C.cameras do
        local lock=E.focus(lens.focus,rarity,6.5)
        assert(E.focus(lens.focus,rarity,1.5)==lens.focus)
        assert(E.focus(lens.focus,rarity,6.5,0)==lens.focus)
        for _,rnd in {.01,.99} do
            local t={start=0,expires=13}
            local at,y,z=E.plan(t,rarity,6.5,function() return rnd end)
            local move={X=at,Y=y,Z=z}
            assert(lock==lens.focus and at<6.5+lock)
            local visible,started=false,false
            for i=0,math.ceil(E.tuning[rarity].attack*60)+4 do
                local age=6.5+i/60
                local x,depth=E.sample(age,13,1,81,rarity,move)
                local baseline=E.sample(age,13,1,81,rarity)
                local delta=math.abs(x/(6-depth)-baseline/87)/(2*math.tan(math.rad(34)))
                if age<6.5+lock and delta>.001 then started=true end
                if delta>.035 then visible=true end
            end
            assert(started and visible,lens[1].." movement too late")
        end
    end
end
-- Two valid simultaneous locks. Losing one lock must not mutate the other's target.
local G=gameNew(C,math.random)
local a,b=G.join(1),G.join(2)
local t={kind=6,start=1,expires=12,depth=81,size=1}
G.live[50]=t
for uid=1,2 do assert(G.track(uid,"begin",50,2,1,true)) end
for i=1,3 do
    for uid=1,2 do assert(G.track(uid,"hold",50,2+i*.1,1,true)) end
end
assert(E.plan(t,3,2.3,math.random))
assert(not G.track(1,"hold",50,2.4,1,false) and G.focus[2])
assert(G.track(1,"begin",50,2.45,2,true))
assert(not E.plan(t,3,2.8,math.random) and t.evadeUntil==7.3)
for i=4,11 do assert(G.track(2,"hold",50,2+i*.1,1,true)) end
assert(G.track(2,"finish",50,3.16,1,true))
assert(not G.track(1,"finish",50,3.7,2,true) and not G.track(2,"finish",50,3.7,1,true))
assert(a.serial==0 and b.serial==1 and not G.live[50])
print("PASS: 800 encounters, shared budget, one winner, maneuvers / peak studs per second",total,peak)
