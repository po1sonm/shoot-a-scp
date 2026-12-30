-- GR-POLISH-01. Exercise production transactions and shared presentation math.
local C=require("../src/Catalog")
local Q=require("../src/PhotoQuality")(C,require("../src/QualityConfig"))
local new=require("../src/Game")
local E=require("../src/Evasion")
local config=require("../src/AnomalyConfig")
local function start(cam)
    local g=new(C,math.random)
    local p=g.join(1)
    p.cam=cam p.owned[tostring(cam)]=true
    g.live[1]={depth=27,kind=1,size=1,expires=9}
    assert(g.track(1,"begin",1,0,1,true))
    return g,p
end
local function suspended()
    local g,p=start(10)
    assert(g.track(1,"hold",1,.05,1,true))
    assert(g.track(1,"lost",1,.07,1,false))
    return g,p
end
for _,case in {{"finish",.18,true},{"hold",.28,true},{"hold",.12,false},{"lost",.13,false}} do
    local g,p=suspended()
    assert(not g.track(1,case[1],1,case[2],1,case[3]))
    assert(not g.focus[1] and p.serial==0)
end
do
    local g,p=suspended()
    assert(g.track(1,"hold",1,.18,1,true))
    assert(not g.track(1,"finish",1,.19,1,true),"time spent outside the frame counted")
    assert(p.serial==0)
end
for cam,spec in C.cameras do
    assert(spec[3]==({1,2,2,3,4,4,5,6,7,8})[cam])
    if cam>1 then
        local prev=C.cameras[cam-1]
        assert(spec.focus<prev.focus and spec.assist>prev.assist and spec[2]>prev[2])
        assert(C.assistance(spec,.8,true)>C.assistance(prev,.8,true))
    end
    assert(C.assistance(spec,.06,false)==0 and C.assistance(spec,2,false)==0)
    assert(C.assistance(spec,1,false)<1)
    for rarity=1,8 do assert(E.focus(spec.focus,rarity,2)==spec.focus) end
    for _,zone in {1,2} do
        local p={xp=80000,cam=cam}
        local lo,hi=C.comfort(p,zone)
        assert(lo<hi and Q.distance(p,zone,lo)==100 and Q.distance(p,zone,hi)==100)
        assert(Q.distance(p,zone,lo-8)<95 and Q.distance(p,zone,hi+16)<95)
    end
    for _,ping in {0,.02,.055,.08} do
        local g,p=start(cam)
        local a=math.min(.06,spec.focus/2)
        assert(g.track(1,"lost",1,a,1,false))
        local pause=.125
        assert(g.track(1,"hold",1,a+pause,1,true))
        local finish=spec.focus+C.recover(0,a,a+pause)
        local t=a+pause
        while t+.07<finish do
            t+=.07
            assert(g.track(1,"hold",1,t+.005*math.sin(200*t+ping),1,true))
        end
        assert(g.track(1,"finish",1,finish-.005,1,true))
        assert(p.serial==1 and not g.track(1,"finish",1,finish,1,true))
        assert(math.abs(Q.viewTime(1+ping*.5,ping)-Q.viewTime(1,0))<.00001)
    end
end
local p={pen={{id=1,rate=10,quality={rank="B"}},{id=3,rate=11},{id=2,rate=8,quality={rank="S"}}},
    bag={{id=4,rate=10,quality={rank="A"},favorite=true}}}
local rows,weak,best=C.penView(p,false)
assert(rows[1].id==2 and weak.id==1 and best.id==4 and C.income(p)==34.8)
assert(C.improvement(best,weak)=="+$2/с" and not C.improvement(weak,rows[1]))
local low,w,b=C.penView(p,true)
assert(weak==w and low[1].id==1 and low[3].id==2 and b.favorite and p.pen[1].id==1)
local total=C.income(p)
assert(C.income(p)==total and C.photoBonus(nil)==1)
assert(C.skill[5][1]==1600 and C.range({xp=1600})==257)
for i,d in C.dummy do
    if i>1 then assert(d[1]>C.dummy[i-1][1]) end
end
local v=C.anomalyView
assert(v.width+v.sway<.35 and v.far>106 and v.farTouch>=v.far)
for _,e in config.events do
    if e.type=="scp_surge" then assert((e.rewardSeconds or 0)==0) end
    for z,weights in C.spawnWeights do
        local sum,weighted,base,value=0,0,0,0
        for i,k in weights do
            local s=C.species[(z-1)*8+i]
            local w=k*e.spawnPct[s.rarity]
            sum+=w weighted+=w*s.rate base+=k value+=k*s.rate
        end
        local ratio=(weighted/sum)/(value/base)
        assert(ratio>1 and ratio<1.6)
        print(e.type,z,"mean base rate ratio",ratio)
    end
end
-- Render the real garden function with a strict Kit adapter, including the
-- full -> take -> free place -> carry sequence that needs a live button.
do
    local source=require("@lune/fs").readFile("src/Photo.client.luau")
    local body=source:sub(assert(source:find("local lowFirst=",1,true)),assert(source:find("function open(name,offer)",1,true))-1)
    local calls,actions={},{}
    local function noop() end
    local panel={window=noop,hit=noop}
    local render=require("@lune/luau").load([[
        return function(p)
    ]]..body..[[
            garden()
        end
    ]],{environment={
        C=C,K=panel,QualityUI={instance=noop},
        box=noop,card=noop,icon=noop,label=noop,
        send=function(op,id) table.insert(calls,{op,id}) end,
        button=function(_,_,_,_,_,_,text,callback,size)
            assert(type(callback)=="function" and (not size or type(size)=="number"),text)
            actions[text]=callback
        end
    },injectGlobals=true})()
    local state={capacity=1,pen={{id=1,kind=1,rate=1},{id=2,kind=1,rate=2}},
        bag={{id=3,kind=1,rate=5}}}
    render(state)
    actions["Забрать"]()
    assert(calls[1][1]=="take" and calls[1][2]==1)
    table.insert(state.bag,table.remove(state.pen,1))
    render(state)
    for label,click in actions do if label:find("В руки",1,true) then click() end end
    assert(#calls==2 and calls[2][1]=="carry" and calls[2][2]==3)
end
print("PASS: focus recovery, 10 lenses, bonuses, manual replacement, progression and event tuning")
