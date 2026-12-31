local A=require("../src/AdminCore")
local C=require("../src/Catalog")
local G=require("../src/Game")(C,function() return 1 end)
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local checks=0
local function check(value,label)
    assert(value,label) checks+=1
end
for _,id in {557132269,1225150859,420596454,995442322,10769373035} do check(A.allowed(id),"allowlist "..id) end
for _,id in {0,-1,1,995442323,math.huge,0/0,"420596454"} do check(not A.allowed(id),"forged actor") end
check(not A.allowed(nil),"nil actor")
local actor,target=420596454,1234567
local p=assert(G.join(target))
local function valid(raw) return A.validate(C,actor,raw) end
local function reject(raw) check(not valid(raw),"rejected malformed request") end
reject(nil) reject({op="exec"}) reject({op="cash",target=target,amount=-1})
reject({op="cash",target=target,amount=math.huge}) reject({op="cash",target=target,amount=0/0})
reject({op="cash",target=target,amount=1.5}) reject({op="cash",target=target,amount="100"})
reject({op="cash",target=target,amount=1000000001}) reject({op="xp",target=target,amount=1000001})
reject({op="cash",target="1234567",amount=100}) reject({op="grant",target=target,kind=999,tier=1})
reject({op="grant",target=target,kind=1,tier=0}) reject({op="spawn",kind=0})
local cash=p.cash
local spec=assert(valid({op="cash",target=target,amount=100}))
check(A.apply(C,G,actor,spec),"cash")
check(p.cash==cash+100,"cash delta")
check(not A.apply(C,G,target,spec),"non-admin denied")
check(p.cash==cash+100,"no forged mutation")
check(not A.apply(C,G,actor,{op="cash",target=999999,amount=10}),"offline profile denied")
check(A.apply(C,G,actor,{op="xp",target=target,amount=200}),"xp")
check(p.xp==200,"xp delta")
local previousSerial=p.serial
check(A.apply(C,G,actor,{op="grant",target=target,kind=6,tier=3}),"grant")
local it=p.bag[1]
check(it.kind==6 and it.tier==3 and it.id==previousSerial+1,"grant identity")
check(it.rate==C.species[6].rate*C.frames[3][2] and it.price==it.rate*C.capture.sale,"grant economics")
check(p.hand==nil and G.pending[target]==nil,"grant doesn't alter capture state")
check(p.seen["6"]==true,"grant discovered")
for _=2,C.capture.limit do check(A.apply(C,G,actor,{op="grant",target=target,kind=1,tier=1}),"fill bag") end
check(not A.apply(C,G,actor,{op="grant",target=target,kind=1,tier=1}),"capacity respected")
check(#p.bag==C.capture.limit,"no overflow")
for _,preset in pairs(A.themes) do check(A.palette(preset)~=nil,"valid palette") end
check(A.palette({accent="bad"})==nil,"invalid palette")
check(A.palette({accent="FFFFFF",background="000000",card="FFFFGG",highlight="CCCCCC"})==nil,"invalid hex")
-- Real service with deterministic Roblox-service doubles, no live players or data stores.
local authorized={UserId=actor,Name="Admin",DisplayName="Admin",SetAttribute=function() end}
local victim={UserId=target,Name="Tester",DisplayName="Tester",Parent=nil}
local players={PlayerAdded={Connect=function() end},PlayerRemoving={Connect=function() end}}
authorized.Parent=players victim.Parent=players
function players:GetPlayers() return {authorized,victim} end
function players:GetPlayerByUserId(id) return if id==actor then authorized elseif id==target then victim else nil end
local remote={}
local services={Players=players,ReplicatedStorage={WaitForChild=function() return remote end},
    RunService={IsStudio=function() return true end},HttpService={
    GenerateGUID=function() return "one-time-unique-token" end,JSONEncode=function() return "{}" end}}
local src=fs.readFile("src/AdminService.luau")
local chunk=compiler.load(src,{debugName="AdminService",environment={
    game={GetService=function(_,k) return services[k] end},script={Parent={AdminCore="core"}},
    require=function() return A end,print=function() end,warn=function() end,
}})
local service=chunk()
G.join(actor)
local spawnCalls=0
service(C,G,{sync=function() end,spawn=function() spawnCalls+=1 return true,"spawned" end})
local function call(who,data) return remote.OnServerInvoke(who,data) end
check(not call(victim,{op="snapshot",actor=actor}).ok,"remote denies spoofed actor")
for _,op in {"dailyOpen","dailyTest","dailyReset"} do
    check(not call(victim,{op=op,actor=actor}).ok,"daily command requires admin")
    check(not call(victim,{op="prepare",action={op=op,target=actor}}).ok,"daily prepare requires admin")
end
check(not A.validate(C,actor,{op="dailyReset",target=target}),"cannot reset another timer")
check(A.validate(C,actor,{op="dailyReset"}).target==actor,"self reset only")
local before=p.cash
local prep=call(authorized,{op="prepare",action={op="cash",target=target,amount=10}})
check(prep.ok and p.cash==before,"prepare no mutation")
check(call(authorized,{op="commit",token=prep.token}).ok,"commit")
check(p.cash==before+10,"one update")
check(not call(authorized,{op="commit",token=prep.token}).ok,"replay denied")
check(p.cash==before+10,"no replay award")
check(not call(victim,{op="prepare",action={op="spawn",kind=6}}).ok,"non-admin no spawn")
local ps=call(authorized,{op="prepare",action={op="spawn",kind=6}})
check(ps.ok and call(authorized,{op="commit",token=ps.token}).ok and spawnCalls==1,"admin spawn once")
local snap=call(authorized,{op="snapshot"})
check(snap.ok and #snap.players==2 and #snap.logs==2,"snapshot and audit")
check(snap.players[1].owned==nil and snap.players[1].bag~=nil,"limited snapshot")
check(not call(authorized,{op="notACommand"}).ok,"unknown request denied")
check(call(authorized,{op="snapshot"}).ok,"eighth request allowed")
check(not call(authorized,{op="snapshot"}).ok,"rate limit")
-- SCP-294 reset actions use actor-bound confirmation; client cannot target someone else or bypass it.
local drinkCalls={}
service(C,G,{drinkStatus=function(pl) return {unlocked=true,nextAt=123,effect="xp",expires=100} end,
    adminDrink=function(pl,op) check(pl==authorized,"drink callback receives authentic actor") table.insert(drinkCalls,op) return true,"done" end})
for _,op in {"drinkReset","drinkClear"} do
    check(not A.validate(C,actor,{op=op,target=target}),"drink cannot target another player")
    check(A.validate(C,actor,{op=op}).target==actor,"drink target is self")
    check(not A.validate(C,target,{op=op,target=actor}),"non-admin drink rejected")
    check(not call(victim,{op="prepare",action={op=op,target=actor}}).ok,"forged remote rejected")
    check(not call(victim,{op=op,target=actor}).ok,"forged direct remote rejected")
end
check(not call(authorized,{op="prepare",action={op="drinkReset",target=target}}).ok,"other target rejected")
local dr=call(authorized,{op="prepare",action={op="drinkReset"}})
check(dr.ok and #drinkCalls==0,"drink prepare does not mutate")
check(call(authorized,{op="commit",token=dr.token}).ok and drinkCalls[1]=="drinkReset","reset dispatched once")
check(not call(authorized,{op="commit",token=dr.token}).ok and #drinkCalls==1,"drink replay denied")
local dc=call(authorized,{op="prepare",action={op="drinkClear"}})
check(dc.ok and call(authorized,{op="commit",token=dc.token}).ok and drinkCalls[2]=="drinkClear","clear dispatched independently")
local ds=call(authorized,{op="snapshot"})
check(ds.ok and ds.drink.effect=="xp" and #ds.logs==2 and #drinkCalls==2,"own status and both audit entries")
-- Exercise the exact client parser, not a reimplemented lookalike.
local client=fs.readFile("src/Admin.client.luau")
local a=assert(client:find("local function parseAmount",1,true))
local b=assert(client:find("local function actionSpec",a,true))
local parse=compiler.load(client:sub(a,b-1).."\nreturn parseAmount")()
check(parse("1000")==1000,"client cash input")
check(parse("1 000")==1000,"client spaced input")
check(parse(" 650 ")==650,"client XP input")
for _,bad in {"","0","-1","1.5","1e3","abc","1000000001"} do check(parse(bad)==nil,"client rejects "..bad) end
for _,path in {"src/AdminCore.luau","src/AdminService.luau","src/Admin.client.luau","src/Server.server.luau"} do
    check(compiler.compile(fs.readFile(path))~=nil,"compiles "..path)
end
print("[Admin QA] "..checks.." checks passed")
