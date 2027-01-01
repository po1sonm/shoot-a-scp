local C=require("../src/Catalog")
local Game=require("../src/Game")
local Config=require("../src/AnomalyConfig")
local New=require("../src/AnomalyService")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local checks=0
local function check(ok,msg) assert(ok,msg) checks+=1 end
local raw,decoded=nil,0
local function environment()
    return {game={GetService=function(_,name)
        if name=="ReplicatedStorage" then return {GetAttribute=function(_,key) assert(key=="AnomalyState") return raw end} end
        assert(name=="HttpService")
        return {JSONDecode=function(_,s) decoded+=1 return serde.decode("json",s) end}
    end}}
end
local function feed() return luau.load(fs.readFile("src/AnomalyFeed.luau"),{environment=environment(),injectGlobals=true})() end
local F=feed()
check(F.zoneAt(0,C.length)==1 and F.zoneAt(-215.99,C.length)==1 and F.zoneAt(-216,C.length)==2,"zone border")
check(Config.interval[1]==480 and Config.interval[2]==900 and Config.warning==8 and Config.ending==5,"production schedule")
local function new(kind,location,chance)
    local def
    for _,v in Config.events do if v.type==kind then def=v end end
    assert(def)
    local config={interval={10,10},duration={20,20},warning=3,ending=2,cooldown=5,chance=chance or 1,events={def}}
    return New(C,config,0,function(lo,hi) return if lo==1 and hi==2 then location else hi end,F.zoneAt)
end
local low,high={xp=0},{xp=1600}
local s=new("scp_surge",2)
check(not s:advance(9,{low}) and s.nextAt==10,"before schedule")
check(not s:advance(10,{}) and s.nextAt==15 and not s.state,"no active profiles")
check(s:advance(15,{low,high}) and s.state.location==2 and s.state.phase=="warning" and s.state.endsAt==18,"warning")
check(not s:active(2,17.99) and not s:advance(17.99,{low,high}),"warning not active")
check(s:advance(18,{low,high}) and s:active(2,18) and not s:active(1,18) and s.state.endsAt==38,"active zone")
local function draw(when,loc,expectedTotal,expected)
    local calls=0
    local kind=s:spawnKind(loc,function(lo,hi)
        check(lo==1 and hi==expectedTotal,"normalized total")
        calls+=1
        return lo
    end,when)
    check(calls==1 and kind==expected,"single draw")
end
draw(18,2,s.pool.total,9) draw(18,1,10000,1) draw(38,2,10000,9)
check(s:spawnKind(2,function(_,hi) return hi end,18)==16,"rarest remains reachable")
raw=serde.encode("json",s.state)
local a=F.current(20)
check(a and a.phase=="active" and a.location==2 and a.eventId==1 and a.activeEndsAt==38 and a.rewardSeconds==0,"replicated state")
check(F.current(21)==a and decoded==1,"snapshot cached")
local late=feed()
check(late.current(21).eventId==a.eventId and decoded==2,"late join sees current snapshot")
check(not F.current(38),"expired snapshot rejected before next replication")
check(s:advance(38,{high}) and s.state.phase=="ending" and s.state.endsAt==40,"end phase")
raw=serde.encode("json",s.state)
check(F.current(39).phase=="ending","end snapshot")
check(s:advance(40,{high}) and not s.state and s.nextAt==45,"clear and cooldown")
raw=nil
check(not F.current(40),"clear snapshot")
draw(40,2,10000,9)
check(s:advance(45,{low}) and s.state.eventId==2 and s.state.location==1,"next event respects unlocked zones")
check(s:advance(100,{low}) and not s.state and not s:active(1,100),"late server tick cannot extend event")
local skip=new("fog",1,0)
check(not skip:advance(10,{low}) and not skip.state and skip.nextAt==20,"chance zero skips")
local G=Game(C,function() return 1 end)
local p=G.join(7)
local time,token=12,0
local function capture(target,kind,depth)
    token+=1
    G.live[target]={depth=depth,kind=kind,size=1,expires=1000}
    local start=time
    check(G.track(7,"begin",target,time,token,true),"begin server-authorized shot")
    local dur=C.cameras[p.cam].focus
    while time+.08<start+dur do time+=.08 check(G.track(7,"hold",target,time,token,true),"hold") end
    time=start+dur
    local ok,msg,item=G.track(7,"finish",target,time,token,true)
    check(ok and item and G.pending[7]==item.id and p.hand==item.id and p.bag[#p.bag]==item,msg)
    check(not G.track(7,"finish",target,time,token,true),"repeated finish rejected")
    return item
end
local function finish(item)
    check(G.returnPet(7,item.id),"delivery")
    check(G.act(7,"stash",item.id,time),"stash")
    time+=1
end
local fog=new("fog",1)
fog:advance(10,{p}) fog:advance(13,{p})
local item=capture(1,1,27)
local cash=p.cash
local xp,income=p.xp,C.income(p)
check(fog:reward(p,item,nil,-27,time)==0,"pending required")
check(fog:reward(p,item,G.pending[7],-27,time)==item.rate*2 and p.cash==C.adjust(cash,item.rate*2),"fog single cash bonus")
check(fog:reward(p,item,G.pending[7],-27,time)==0,"duplicate bonus rejected")
check(p.xp==xp and C.income(p)==income,"anomaly capture bonus only changes cash")
finish(item)
local saved=G.leave(7)
p=G.join(7,saved) token=0
check(not G.pending[7] and fog:reward(p,item,nil,-27,time)==0,"reconnect cannot replay")
local item2=capture(2,1,27)
check(item2.id>item.id and fog:reward(p,item2,G.pending[7],-27,time)==item2.rate*2,"new shot after reconnect")
finish(item2)
local wrong=capture(3,1,27)
check(fog:reward(p,wrong,G.pending[7],-240,time)==0,"different zone ray cannot earn bonus")
finish(wrong)
local expired=capture(4,1,27)
check(fog:reward(p,expired,G.pending[7],-27,33)==0,"absolute deadline")
finish(expired)
p.xp=1600 p.quest=1
local storm=new("magnetic_storm",2)
storm:advance(10,{p}) storm:advance(13,{p})
local canyon=capture(5,9,243)
check(p.score==1 and storm:reward(p,canyon,G.pending[7],-243,time)==canyon.rate*3 and p.score==1,"bonus coexists with quest progress")
finish(canyon)
local srv=fs.readFile("src/Server.server.luau")
check(srv:find('anomalies:reward(p,item,G.pending[uid],aim.origin.Z,now,t.sector)',1,true) and srv:find('event:FireClient(pl,public(p),msg,shown,nil,impact,bonus)',1,true),"bonus hook preserves latest presentation")
check(srv:find('anomalies:spawnKind(zone+1,ticket,workspace:GetServerTimeNow())',1,true) and srv:find('R:SetAttribute("AnomalyState"',1,true),"runtime spawn and atomic state hooks")
print("PASS:",checks,"checks: event lifecycle, stale/late snapshots, surge/normal draws, reward once, reconnect, zone/deadline and quest")
