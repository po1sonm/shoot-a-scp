local C=require("../src/Catalog")
local cfg=require("../src/QualityConfig")
local Q=require("../src/PhotoQuality")(C,cfg)
local G=require("../src/Game")(C,function() return .1 end)
local serde=require("@lune/serde")
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
for _,pair in {{0,"C"},{59,"C"},{60,"B"},{79,"B"},{80,"A"},{96,"A"},{97,"S"},{100,"S"}} do
    local v=pair[1]
    local r=Q.result(v,v,v)
    assert(r.score==v and r.rank==pair[2])
end
for _,v in {math.huge,-math.huge,0/0,-1,101,"90",false} do
    assert(not pcall(Q.result,v,50,100))
end
assert(Q.result(100,50,0).score==58 and Q.result(0,100,100).score==59)
for i=1,3 do
    local v={100,100,100}
    v[i]=94
    assert(Q.result(table.unpack(v)).rank=="A")
    v[i]=95
    assert(Q.result(table.unpack(v)).rank=="S")
    v[i]=0
    assert(Q.result(table.unpack(v)).rank=="C")
end
local p=G.join(1)
local function capture(x,y,composition,range,n,visible)
    local f={}
    for i=0,n do
        Q.observe(f,i/n*C.cameras[p.cam].focus,x,y,composition,visible)
    end
    p.serial+=1
    local it={id=p.serial,kind=1,rate=4}
    p.hand=it.id
    table.insert(p.bag,it)
    local best=Q.finish(p,f,it,range,visible)
    assert(not Q.finish(p,f,it,range,visible))
    p.hand=nil
    return it.quality,best
end
local cash=p.cash
local weak,first=capture(.6,0,.2,85,12,true)
local good,better=capture(.2,0,.82,35,7,true)
local ideal,new=capture(0,0,1,38,13,true)
assert(first and better and new and weak.score<good.score and good.score<ideal.score)
assert(ideal.score==100 and ideal.rank=="S" and p.bestShots["1"].score==100)
local blocked,improved=capture(0,0,1,38,13,false)
assert(not improved and blocked.score==0 and p.bestShots["1"].score==100)
p.cam=10 p.owned["10"]=true
local fast,record=capture(0,0,1,38,1,true)
assert(not record and fast.score==100 and p.cash==cash)
assert(Q.distance(p,1,14)<Q.distance(p,1,48) and Q.distance(p,1,150)<Q.distance(p,1,48))
local quiet,drift={},{}
for i=0,10 do
    Q.observe(quiet,i/10,.35,0,.8,true)
    Q.observe(drift,i/10,if i%2==0 then .35 else -.35,0,.8,true)
end
assert(quiet.quality.tracking>drift.quality.tracking)
local early,late={},{}
for i=0,4 do
    Q.observe(early,i/4,0,0,i/4,true)
    Q.observe(late,i/4,0,0,1-i/4,true)
end
local function final(f)
    local it={kind=2,id=#p.bag+1}
    table.insert(p.bag,it) p.hand=it.id
    Q.finish(p,f,it,50,true)
    p.hand=nil
    return it.quality
end
assert(final(early).composition>final(late).composition)
local raw=serde.encode("json",G.leave(1))
local saved=G.join(1,serde.decode("json",raw))
assert(saved.bestShots["1"].score==100 and saved.bag[1].quality.score==weak.score)
local old=G.leave(1)
old.bestShots=nil old.seen["1"]=true old.cash="1000000000000000000000001"
local legacy=G.join(1,serde.decode("json",serde.encode("json",old)))
assert(legacy.seen["1"] and not legacy.bestShots["1"] and legacy.cam==10 and legacy.cash==old.cash)
local ui=compiler.load(fs.readFile("src/QualityUI.luau"),{environment={},injectGlobals=true})()
-- A repeat and a weaker shot cannot downgrade the species or borrow its S.
local dossier={seen={["1"]=true,["2"]=true},bestShots={["1"]=ideal,["3"]=ideal}}
assert(ui.perfect(dossier,C.species)==1 and ui.record(dossier,1)==ideal)
assert(not ui.record(dossier,3) and not ui.record(dossier,2))
assert(ui.perfect(legacy,C.species)==0 and not ui.record(legacy,1))
assert(ui.hint(ideal)=="Идеальный кадр" and ui.hint(nil)=="Сними SCP ещё раз")
for i,tip in {"центру","веди","дистанцию"} do
    local q=Q.result(i==1 and 20 or 80,i==2 and 20 or 80,i==3 and 20 or 80)
    assert(ui.hint(q):find(tip,1,true))
end
local caption
local kit={label=function(_,_,_,_,_,value) caption=value end}
ui.instance(kit,{},saved.bag[1].quality)
assert(caption=="Класс снимка: "..weak.rank.." · "..weak.score.."/100")
ui.instance(kit,{},nil)
assert(caption=="Нет оценки")
for _,size in {{320,568},{360,640},{390,844},{640,360},{844,390},{1280,720},{1029,645},{768,1024},{1920,1080}} do
    local w,h=size[1],size[2]
    local scale=math.clamp(math.min(h/897,w/984),.2,2.3)
    local x,y,k=ui.layout(w,h,scale)
    assert(k>0 and x-140*k>0 and x+140*k<w and y-111*k>=0 and y+111*k<h-60)
    assert(x-140*k>w/2+200*scale or y-111*k>h/2+380*scale)
end
print("PASS: score, thresholds, geometry layout, smoothness, timing, one record, JSON, legacy cash, first/fast S")
