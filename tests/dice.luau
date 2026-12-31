-- Deterministic authoritative capture tests for weighted product rewards; no Roblox Studio.
local C=require("../src/Catalog")
local new=require("../src/Game")
local serde=require("@lune/serde")

local bands={0,0,0,0,0,0}
for number=1,1000 do bands[C.tier(number)]+=1 end
assert(table.concat(bands,",")=="120,180,350,230,110,10")
assert(C.diceMultiplier({1,651,301,121})==48)
for n=1,8 do
    assert(C.diceMultiplier(table.create(n,1))==2^n)
    assert(C.diceMultiplier(table.create(n,1000))==6^n)
end

local tickets={1,651,301,121}
local draws=0
local G=new(C,function()
    draws+=1
    return (assert(tickets[draws])-.5)/1000
end)
local p=assert(G.join(1))
p.cam=5
for camera=1,5 do p.owned[tostring(camera)]=true end
G.live[1]={depth=27,kind=1,size=1,expires=100}
local now=1
local dur=C.cameras[5].focus
assert(G.track(1,"begin",1,now,1,true))
for i=1,math.ceil(dur*10)-1 do
    assert(G.track(1,"hold",1,now+i/10,1,true))
end
local ok,msg,item=G.track(1,"finish",1,now+dur,1,true)
assert(ok,msg)
assert(draws==4 and #item.dice==4)
assert(item.tier==4 and item.mult==48)
assert(item.base==1 and item.rate==48 and item.price==48*C.capture.sale)
assert(p.cash==C.capture.initial and C.income(p)==0)
assert(not G.track(1,"finish",1,now+dur,1,true) and draws==4)
local e=C.exposure(item)
local exact=e.total/e.weight/(1-.65^4)
assert(math.abs(e.steps[4].oneIn-exact)<1e-8)
assert(G.returnPet(1,item.id))

-- Historical captured reward values survive profile restore unchanged.
local saved=G.leave(1)
table.insert(saved.bag,{id=99,kind=1,base=1,rate=1,price=6,tier=1,mult=1,mut=1,dice={100}})
local restored=assert(new(C,math.random).join(1,serde.decode("json",serde.encode("json",saved))))
assert(restored.bag[1].rate==48 and restored.bag[1].mult==48)
assert(restored.bag[2].rate==1 and restored.bag[2].mult==1 and restored.bag[2].price==6)
print("PASS: weighted faces, product 48, eight-die limits, one server draw/cube, truthful tier odds, old captured rewards")
