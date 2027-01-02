-- Aggregate equiprobable ordered D6 tuples by (face product, #sixes).
-- Report the analytic law and the discrete law of the actual million-ticket draw.
local C=require("../src/Catalog")
local cfg=C.frameLuck
local N=tonumber(require("@lune/process").args[1]) or 1000000
assert(N>=1000000)
local list=C.frameList
local total=cfg.tickets
local function near(a,b) assert(math.abs(a-b)<1e-10,tostring(a).." vs "..tostring(b)) end
for i,b in {1,.70,.46,.30,.17,.095,.045,.02,.006,.0018,.00045,.0001,.00002} do
    local f=list[i]
    assert(f.rank==i and f.threshold==b and f.id==({1,2,7,3,8,4,9,5,10,6,11,12,13})[i])
    assert(C.frameById[f.id]==f and f.family==({1,2,2,3,3,4,4,5,5,6,6,6,6})[i])
end
for z,b in {{0,1600},{1600,121000},{121000,285000},{285000,408000}} do
    assert(C.frameXP[z].first==b[1] and C.frameXP[z].last==b[2])
    for _,v in {-.1,0,.5,1,1.1} do near(C.frameProgress(b[1]+(b[2]-b[1])*v,z),math.clamp(v,0,1)) end
end
for _,m in {.1,.4675,1,3.8,24} do
    for i,f in ipairs(list) do
        local cut=C.frameCutoff(f,m)
        local lower=list[i+1] and C.frameCutoff(list[i+1],m) or 0
        assert(cut>lower and C.selectFrame(m,cut)==f and C.selectFrame(m,lower+1)==f)
        if i>1 then assert(C.selectFrame(m,cut+1)==list[i-1]) end
        local exposure=C.frameExposure(f,m)
        assert(exposure.tickets==cut-lower and #exposure.steps==f.family)
        near(exposure.oneIn,total/(cut-lower))
    end
end
for _,x in {0,-1,.1,1000001,math.huge,0/0} do assert(not pcall(C.selectFrame,1,x)) end
local extra=table.clone(list)
local f=table.clone(list[#list])
f.id=42 f.threshold=.00001 f.name="fixture"
table.insert(extra,f)
assert(C.indexFrames(extra)[42].rank==14 and C.selectFrame(1,10,extra)==f and C.selectFrame(1,11,extra).id==13)
assert(not pcall(C.indexFrames,{list[1],list[1]}))
local buckets={}
local prev={{l=1,s=0,w=1}}
for n=1,8 do
    local seen,rows={},{}
    local count=0
    for _,r in prev do
        for face,luck in {2,2,3,4,5,6} do
            local l,s=r.l*luck,r.s+(face==6 and 1 or 0)
            local key=l*10+s
            if not seen[key] then
                local row={l=l,s=s,w=0,d=C.frameDice(l,n,s)}
                local q=math.clamp(math.log(l^(1/n)/2)/math.log(3),0,1)
                near(row.d,.55+1.45*(.8*q+.2*s/n))
                seen[key]=row table.insert(rows,row)
            end
            seen[key].w+=r.w count+=r.w
        end
    end
    assert(count==6^n)
    buckets[n]=rows prev=rows
    near(C.frameMultiplier(table.create(n,1),1),.55)
    near(C.frameMultiplier(table.create(n,6),1),2)
end
local function exact(n,k)
    local theory,integer=table.create(#list,0),table.create(#list,0)
    local maxCut=0
    for _,r in buckets[n] do
        local m=math.clamp(r.d*k,.1,24)
        local weight=r.w/6^n
        local nextP,nextCut=0,0
        for i=#list,1,-1 do
            local f=list[i]
            local prob=C.frameThreshold(f.threshold,m)
            local cut=C.frameCutoff(f,m)
            assert(prob>nextP and cut>nextCut)
            if f.id==6 then
                near(prob,.0018*m/(1-.0018+.0018*m))
                maxCut+=weight*cut/total
            end
            theory[i]+=weight*(prob-nextP)
            integer[i]+=weight*(cut-nextCut)/total
            nextP,nextCut=prob,cut
        end
        assert(nextCut==total)
    end
    local sum,upper=0,0
    for i,x in integer do
        sum+=x
        if i>=C.frameById[6].rank then
            upper+=x
            if i>C.frameById[6].rank then assert(integer[i-1]>x) end
        end
    end
    near(sum,1) near(upper,maxCut)
    return theory,integer
end
for i,k in {1,1.08,1.16,1.25,1.35,1.45,1.55,1.66,1.78,1.90} do near(C.frameFactors(i,1,0,"B",1),k) end
for i,k in {1,1.15,1.35,1.60,1.90,2.2,2.5,2.8} do near(C.frameFactors(1,i,1,"B",1),k*(1.35+.05*(i-1))) end
for i,k in {1,1.02,1.05,1.08,1.12,1.16,1.20,1.25} do near(C.frameFactors(1,1,0,"B",i),k) end
for grade,k in {C=.85,B=1,A=1.15,S=1.35} do near(C.frameFactors(1,1,0,grade,1),k) end
for event,k in {fog=1.05,magnetic_storm=1.08,scp_surge=1.10,none=1} do near(C.frameFactors(1,1,0,"B",1,event),k) end
assert(total==1000000 and C.frameMultiplier({1},.01)==.1 and C.frameMultiplier({6},20)==24)
assert(C.frameCutoff(C.frameById[13],24)==480)
local checks=0
for cam=1,#C.cameras do
    for z=1,#cfg.sector do
        local k=C.frameFactors(cam,z,.5,"B",4)
        for n=1,8 do exact(n,k) checks+=1 end
    end
end
local profiles={{1,1,0,"C",1},{5,2,.5,"B",3},{10,4,.5,"B",4},{10,8,.5,"B",4},{10,8,1,"S",8,"scp_surge"}}
-- Reference percentages are rounded to the last printed decimal.
local reference={
    {"0.1315","0.0341","0.00779","0.00195"},
    {"0.3080","0.0801","0.01831","0.00458"},
    {"0.6670","0.1741","0.03987","0.00997"},
    {"1.328","0.3497","0.08026","0.02008"},
    {"2.481","0.6636","0.15289","0.03829"},
}
for j,prof in profiles do
    local n=C.cameras[prof[1]][3]
    local k=C.frameFactors(table.unpack(prof))
    local theory,integer=exact(n,k)
    for i,expected in reference[j] do
        local decimals=#expected-2
        assert(("%."..decimals.."f"):format(theory[C.frameById[6].rank+i-1]*100)==expected)
    end
    local hist=table.create(#list,0)
    math.randomseed(130790+j)
    local dice=table.create(n,0)
    for _=1,N do
        for i=1,n do dice[i]=math.random(1,6) end
        local frame=C.selectFrame(C.frameMultiplier(dice,k),math.random(1,total))
        hist[frame.rank]+=1
    end
    local function display(a,factor)
        local values={}
        for i=C.frameById[6].rank,#list do table.insert(values,(if a==hist then "%d" else "%.7f"):format(a[i]*factor)) end
        return table.concat(values," ")
    end
    local sigma={}
    for i,x in integer do
        local sd=math.sqrt(x*(1-x)/N)
        sigma[i]=sd
        assert(math.abs(hist[i]/N-x)<6*sd+1/N)
    end
    print(j,"analytic %",display(theory,100),"tickets %",display(integer,100),"observed",display(hist,1),"sd %",display(sigma,100))
end
print("PASS",checks,"camera × sector × dice cases,",N*#profiles,"simulated shots")
