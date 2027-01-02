local C=require("../src/Catalog")
local gameNew=require("../src/Game")
local Q=require("../src/PhotoQuality")(C,require("../src/QualityConfig"))
local T=require("../src/CaptureTiming")
local serde=require("@lune/serde")
local admin=require("../src/AdminCore")
local g=gameNew(C,function() return 6 end)
local p=g.join(1)
local function reload()
    p=assert(g.join(1,serde.decode("json",serde.encode("json",g.leave(1)))))
end
for id=1,6 do
    local entry={kind=1,id=id,rate=4*id,price=id*24,mult=id,mut=2,tier=id,dice={id},size=1}
    table.insert(id%2==0 and p.bag or p.pen,entry)
end
p.frameArchive=nil p.serial=6
for _=1,2 do
    reload()
    for _,group in {p.bag,p.pen} do for _,v in group do
        assert(C.frameOf(v).id==v.id and v.tier==v.id and v.rate==v.id*4 and v.price==v.id*24 and v.mult==v.id)
        assert(not v.frameId and p.frameArchive["1"][tostring(v.id)])
    end end
end
local seen={}
p.xp=284999
p.coffee={effect="luck",factor=1.5,expires=1e11}
local function capture(f,seq)
    local now=seq*10
    local z=3
    g.live[seq]={depth=459,sector=z,kind=9,expires=now+5,size=1}
    local before=p.xp
    local function step(op,t)
        local ok,msg,item=g.track(1,op,seq,now+t,seq,true)
        assert(ok,msg)
        return item
    end
    step("begin",0)
    local a=g.focus[1]
    Q.observe(a,now,0,0,1,true)
    for i=1,11 do
        step("hold",i*.1)
        Q.observe(a,now+i*.1,0,0,1,true)
    end
    local item=step("finish",1.15)
    assert(not item.frameId and item.mult==9 and item.rawMax==6 and item.sector==z)
    local rate,price=item.rate,item.price
    Q.observe(a,now+1.15,0,0,1,true)
    local record=Q.finish(p,a,item,40,true,z)
    local grade=item.quality.rank
    local estimate=C.frameMultiplier({6},C.frameFactors(1,z,C.frameProgress(before,z),grade,C.species[9].rarity,"fog"))
    local draws=0
    local function draw(lo,hi)
        draws+=1
        assert(lo==1 and hi==1000000)
        return C.frameCutoff(f,estimate)
    end
    p.xp+=5
    assert(not g.confirmFrame(1,table.clone(item),record,before,"fog",draw))
    assert(not g.confirmFrame(1,item,nil,before,"fog",draw))
    local m=g.confirmFrame(1,item,record,before,"fog",draw)
    assert(m==estimate and item.frameId==f.id and C.frameOf(item)==f and item.tier==f.family)
    local e=C.exposure(item,m)
    assert(e.tickets>0 and e.oneIn<=1000000 and #e.steps==f.family)
    assert(item.rate==rate and item.price==price and item.mult==9 and item.quality.rank==grade)
    assert(not g.confirmFrame(1,item,record,before,"fog",draw) and draws==1)
    assert(not g.track(1,"finish",seq,now+1.2,seq,true))
    assert(g.returnPet(1,item.id) and not g.returnPet(1,item.id))
    assert(g.act(1,"stash",item.id,now+2))
    local clock=T.timeline(item)
    assert(clock.finish==T.timeline({tier=f.family,dice={6}}).finish)
    assert(T.phase(clock,clock.reveal+.1)==f.family)
    seen[item.id]=f.id
    reload()
    assert(p.frameArchive["9"][tostring(f.id)] and p.xp==before+5)
    assert(p.bestShots["9"].frameId==1) -- equal quality never replaces the record
    assert(not g.confirmFrame(1,p.bag[#p.bag],record,before,"fog",draw) and draws==1)
end
for i,f in ipairs(C.frameList) do capture(f,i) end
for _,v in p.bag do if seen[v.id] then assert(v.frameId==seen[v.id]) end end
local last=p.bag[#p.bag]
assert(g.act(1,"sell",last.id,200))
reload()
assert(p.frameArchive["9"]["13"] and not g.act(1,"sell",last.id,201))
for _,f in ipairs(C.frameList) do
    assert(admin.apply(C,g,420596454,{op="grant",kind=2,target=1,tier=f.id}))
    local it=p.bag[#p.bag]
    assert(C.frameOf(it)==f and it.rawMax<=6)
end
assert(not admin.apply(C,g,420596454,{op="grant",kind=2,target=1,tier=88}))
-- Local-only extension fixture. Verify the complete path without adding a live reward.
local originalList,originalById=C.frameList,C.frameById
local extended=table.clone(originalList)
local extra=table.clone(originalById[13])
extra.name="Test print"
extra.id=42
extra.threshold=.00001
table.insert(extended,extra)
C.frameList=extended
C.frameById=C.indexFrames(extended)
assert(extra.rank==14)
capture(extra,14)
assert(p.frameArchive["9"]["42"] and C.frameOf(p.bag[#p.bag])==extra)
assert(C.frameExposure(originalById[13],1).tickets==10 and C.frameExposure(extra,1).tickets==10)
assert(admin.apply(C,g,420596454,{op="grant",kind=2,target=1,tier=42}))
assert(p.frameArchive["2"]["42"])
C.frameList,C.frameById=originalList,originalById
print("PASS: 13 IDs, legacy pen/album, pre-XP physical sector, Luck, replay, family, exact grants, archive after sale and reload, 14th fixture")
