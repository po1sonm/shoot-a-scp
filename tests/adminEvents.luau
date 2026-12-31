local C=require("../src/Catalog")
local cfg=require("../src/AnomalyConfig")
local A=require("../src/AdminCore")
local new=require("../src/AnomalyService")
local admin=557132269
local ticks=0
local function check(x,msg) assert(x,msg) ticks+=1 end
check(not A.validate(C,999999,{op="eventStart",eventType="fog",location=1}),"unauthorized start")
check(not A.validate(C,admin,{op="eventStart",eventType="fog",location=0}),"bad zone")
check(not A.validate(C,admin,{op="eventStart",eventType="fog",location=3}),"bad zone")
check(not A.validate(C,admin,{op="eventStart",eventType=42,location=1}),"bad event type")
check(not A.validate(C,admin,{op="eventStop",eventId=0}),"bad event id")
for i,kind in ipairs({"fog","magnetic_storm","scp_surge"}) do
    local service=new(C,cfg,0,function(lo,hi) return lo end,function(z,l) return 1+math.floor(math.max(0,-z)/l) end)
    local zone=if i==2 then 2 else 1
    check(not service:forceStart("unrecognized",zone,1),"unknown kind")
    check(not service:forceStart(kind,3,1),"invalid zone")
    local spec=assert(A.validate(C,admin,{op="eventStart",eventType=kind,location=zone}))
    check(service:forceStart(spec.eventType,spec.location,2),"start")
    check(service.state.type==kind and service.state.location==zone and service.state.phase=="warning","warning")
    check(not service:forceStart(kind,zone,3),"duplicate start")
    check(not service:forceStop(2,3),"stale stop")
    check(not service:active(zone,5),"no early rewards")
    check(service:advance(10,{}) and service.state.phase=="active","active")
    check(service:active(zone,10) and not service:active(3-zone,10),"zone specificity")
    local id=service.state.eventId
    check(A.validate(C,admin,{op="eventStop",eventId=id}),"validated stop")
    check(service:forceStop(id,12),"stop")
    check(service.state.phase=="ending" and not service:active(zone,12),"immediate stop")
    check(not service:forceStop(id,13),"duplicate stop")
    check(service:advance(17,{}) and not service.state and not service.pool,"cleanup")
    check(service.nextAt>=137,"cooldown")
    check(service:forceStart(kind,zone,18),"admin may bypass schedule for retest")
    check(service.state.eventId==id+1 and not service:forceStop(id,19),"new id rejects stale stop")
end
local natural=new(C,cfg,0,function(lo,hi) return lo end,function() return 1 end)
check(not natural:advance(479,{{xp=0}}),"unchanged interval")
check(natural:advance(480,{{xp=0}}) and natural.state.phase=="warning","normal scheduled event")
print("PASS",ticks,"admin event validations, all three production event lifecycles, stale stop, cooldown and normal scheduling")
