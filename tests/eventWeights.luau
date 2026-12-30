local C=require("../src/Catalog")
local new=require("../src/AnomalyService")
local config=require("../src/AnomalyConfig")
math.randomseed(12491)
for zone,row in C.spawnWeights do
    local offset=(zone-1)*8
    for _,def in config.events do
        local cfg=table.clone(config)
        cfg.events={def}
        local service=new(C,cfg,0,function(lo,hi) return if hi==2 then zone else lo end)
        local players={{xp=1600}}
        local function ordinary()
            for ticket=1,10000 do
                local function draw(lo,hi) assert(lo==1 and hi==10000) return ticket end
                for loc=1,2 do
                    assert(service:spawnKind(loc,draw,service.nextAt-.1)==C.spawnKind(loc,draw))
                end
            end
        end
        service:advance(service.nextAt,players)
        ordinary()
        service:advance(service.nextAt,players)
        local now=service.state.startsAt
        local weights,total,rare,normal={},0,0,0
        for i,w in row do
            local rarity=C.species[offset+i].rarity
            local weight=w*def.spawnPct[rarity]
            weights[i]=weight
            total+=weight
            if rarity>=3 then rare+=weight normal+=w end
        end
        assert(rare/total>normal/10000)
        local edge=0
        for i,w in weights do
            for _,ticket in {edge+1,edge+w} do
                assert(service:spawnKind(zone,function(lo,hi)
                    assert(lo==1 and hi==total)
                    return ticket
                end,now)==offset+i)
            end
            edge+=w
        end
        local n,counts=200000,table.create(8,0)
        for _=1,n do
            local id=service:spawnKind(zone,math.random,now)
            counts[id-offset]+=1
        end
        for i,w in weights do
            local expected=n*w/total
            assert(math.abs(counts[i]-expected)<6*math.sqrt(expected))
        end
        for ticket=1,10000 do
            local function draw(lo,hi) assert(hi==10000) return ticket end
            local other=3-zone
            assert(service:spawnKind(other,draw,now)==C.spawnKind(other,draw))
            assert(service:spawnKind(zone,draw,service.state.endsAt)==C.spawnKind(zone,draw))
        end
        service:advance(service.nextAt,players)
        ordinary()
        service:advance(service.nextAt,players)
        assert(not service.pool and not service.state)
        ordinary()
        print(zone,def.type,"rare+ %",normal/100,math.round(10000*rare/total)/100)
    end
end
print("PASS: 1.2M spawns, boundary tickets, other zone, warning, expiry, ending and cooldown")
