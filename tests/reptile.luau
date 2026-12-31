local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local fs=require("@lune/fs")
local V,CF=rb.Vector3.new,rb.CFrame.new
local function model(name)
    return rb.deserializeModel(fs.readFile("assets/SCP-682/"..name..".rbxm"))[1]
end
local prefab=model("Specimen")
local clip=model("Walk")
local P=require("../src/Pen")
local function load(module,extra)
    extra.Vector3,extra.CFrame=rb.Vector3,rb.CFrame
    return compiler.load(fs.readFile("src/"..module..".luau"),{environment=extra,injectGlobals=true})()
end
local C=require("../src/Catalog")
local Evasion=require("../src/Evasion")
local R=load("Reptile",{script={FindFirstChild=function() return clip end}})
local entry=C.species[11]
assert(#C.species==16 and C.reptile==11 and entry.key=="SCP-682")
assert(entry.zone==2 and entry.rarity==3 and entry.rate==17)
assert(C.species[4].key=="SCP-999" and C.species[5].key=="SCP-2295")
for zone=1,2 do
    local count=0
    for ticket=1,10000 do
        if C.spawnKind(zone,function(_,hi) assert(hi==10000) return ticket end)==11 then count+=1 end
    end
    assert(count==(if zone==1 then 0 else 1450))
end
for _,side in {-1,1} do
    for _,depth in {243,297,351,405} do
        local z=R.laneZ(-depth,side)
        assert(z<-216 and z>-432 and math.abs(z+depth)>10)
        assert(math.abs(z-R.laneZ(-depth,-side))>20)
    end
    for _,duration in {10,13,16} do
        for _,sign in {-1,1} do
            local move=V(3,sign*6.6,3)
            for i=0,duration*100 do
                local age=i/100
                local x=Evasion.sample(age,duration,side,243,entry.rarity,move)
                local base=Evasion.sample(age,duration,side,243,entry.rarity)
                local core=R.laneX(x,age,duration,side)
                assert(math.abs(core)+6.1*R.fieldScale(1.30)<48)
                assert(math.abs(core-.5*base-(x-base))<.00001)
            end
        end
    end
end
print("PASS: slot 11, 0/10000 in zone 1, 1450/10000 in zone 2, Rare evasion")
local function scaled(s)
    local bones={}
    local function down(src,parent)
        for _,b in src:GetChildren() do
            if not b:IsA("Bone") then continue end
            bones[b.Name]={Parent=parent,CFrame=b.CFrame.Rotation+b.CFrame.Position*s,Transform=CF(),IsA=function() return true end}
            down(b,bones[b.Name])
        end
    end
    down(prefab.PrimaryPart,nil)
    return {GetScale=function() return s end,PrimaryPart={Size=prefab.PrimaryPart.Size*s,PivotOffset=CF(),
        FindFirstChild=function(_,key) return bones[key] end}},bones
end
local function pose(b)
    local cf=CF()
    while b do cf=b.CFrame*b.Transform*cf b=b.Parent end
    return cf
end
local worst,contact,turnError,tail=0,0,0,0
for _,s in {1.66,1.73,2.54,2.84} do
    local m,b=scaled(s)
    local part=m.PrimaryPart
    local walk,step,_,start,turn=R.bind(m)
    local env=CF(0,part.Size.Y*.5+.0002,0)*part.PivotOffset:Inverse()
    local inv={}
    for _,l in {"FL","FR","HL","HR"} do inv[l]=pose(b["Foot"..l]):Inverse() end
    local function marker(root,l)
        return root*pose(b["Foot"..l])*inv[l]*V(l:sub(2)=="L" and 1.4*s or -1.4*s,-1.19*s,l:sub(1,1)=="F" and -3.76*s or -.35*s)
    end
    for i=0,384 do
        walk(step*i/192)
        local cf=CF(0,0,-step*i/192)*env
        for l,offset in {FL=0,HL=.21,FR=.5,HR=.71} do
            local v=marker(cf,l)
            if (i/192+offset)%1<=.64 then
                local actual=v.Z/s+(l:sub(1,1)=="F" and 3.76 or .35)-1.58*((i/192+offset)%1-.32-i/192)
                worst=math.max(worst,math.abs(actual))
                contact=math.max(contact,math.abs(v.Y-.0002))
            end
        end
        tail=math.max(tail,(env*pose(b.Tail09)*V(0,.29*s,0)).Magnitude/s)
    end
    for _,delta in {-math.pi,-.717,.03,1.809,math.pi} do
        local n=math.ceil(math.abs(delta)/math.rad(11))
        local route={x=0,z=0,at=0,turn=n*.56,quadruped=true,pairs=n,yaw=0,delta=delta,phase=start,duration=0,length=0}
        local prev={}
        for i=0,64*n do
            local _,_,yaw,phase,u=P.sample(route,i/64*.56)
            turn(phase,u or 1,delta,n)
            local cf=rb.CFrame.Angles(0,yaw,0)*env
            for l,pair in {FL=0,HR=0,FR=1,HL=1} do
                local pt=marker(cf,l)
                if i>0 and math.floor((i-1)/32)%2~=pair then
                    turnError=math.max(turnError,(prev[l]-pt).Magnitude)
                    contact=math.max(contact,math.abs(pt.Y-.0002))
                end
                prev[l]=pt
            end
        end
    end
    for _,side in {-1,1} do
        part.CFrame=CF(0,1.19*s,-27)*rb.CFrame.Angles(0,side*math.pi/2,0)
        local o=V(side*5,14,6)
        for _,p in {V(0,-.55,-5.65),V(0,0,-4),V(0,0,-2.1),V(0,0,-.43),V(-1.6,-1,-3.3),V(1.3,-1,-.4),V(0,-.6,1.75)} do
            local target=part.CFrame*(p*s)
            local ray=(target-o).Unit
            assert((R.aim(part,o,ray,side)-target):Cross(ray).Magnitude<.039,"missed "..tostring(p))
        end
        local far=(part.CFrame*V(0,6*s,4*s)-o).Unit
        assert((R.aim(part,o,far,side)-o):Cross(far).Magnitude>2*s,"empty space")
    end
end
print("Walk slip, turn slip, floor error, tail reach",worst,turnError,contact,tail)
assert(worst<.0005 and turnError<.0005 and contact<.0005 and tail<6.10)

-- Verify the authored extremes on both the physical print and album previews.
local markers={V(0,-.38,-5.804),V(0,-1.03,5.804),V(0,1.19,-1.90)}
for _,sign in {-1,1} do
    for _,z in {-3.76,-.35} do table.insert(markers,V(1.40*sign,-1.19,z)) end
end
local file=require("@lune/process").args[1]
if file then
    -- Optional offline pass against all neutral vertices in Core-space studs.
    for _,pt in require("@lune/serde").decode("json",fs.readFile(file)) do
        table.insert(markers,V(pt[1],pt[2],pt[3]))
    end
end
local a=R.print
local xmin,xmax,ymin,ymax=math.huge,-math.huge,math.huge,-math.huge
for _,pt in markers do
    local q=a.center+(a.rotation*pt)*a.scale
    assert(q.Z>.229 and q.Z<a.eye.Z)
    local p=a.eye+(q-a.eye)*((a.eye.Z-.19)/(a.eye.Z-q.Z))
    xmin,xmax=math.min(xmin,p.X),math.max(xmax,p.X)
    ymin,ymax=math.min(ymin,p.Y),math.max(ymax,p.Y)
    assert(math.abs(p.X)<1.50 and math.abs(p.Y-.424)<1.38,"outside photo well")
end
print("Print bounds",xmin,xmax,ymin,ymax)
assert(xmax-xmin>2.6 and ymax-ymin>1.65)
for _,aspect in {.70,1,1.5,2.4} do
    local pivot=CF(-4,3,7)*rb.CFrame.Angles(.2,1.2,.1)
    local camera=R.previewCamera(pivot,1.72,aspect,28)
    for _,pt in markers do
        local q=camera:PointToObjectSpace(pivot*(pt*1.72))
        local h=-q.Z*math.tan(math.rad(14))
        assert(math.abs(q.X)<h*aspect*.95 and math.abs(q.Y)<h*.95)
    end
end
for _,size in {.85,1,1.30} do
    local m={PrimaryPart={}}
    function m:GetAttribute(k) return k=="WalkRig" and "SCP-682" end
    function m:ScaleTo(k) self.scale=k self.PrimaryPart.Size=prefab.PrimaryPart.Size*k end
    local r,foot,h,wallR=P.fit(m,{size=size})
    assert(m.PrimaryPart.Size.Z>19 and m.PrimaryPart.Size.Z<21 and r==.9 and math.abs(wallR-6.10*m.scale)<.00001 and math.abs(foot-h/2)<.001)
    local p=P.reptileSpot(30,26,r,{},{{x=0,z=-7,r=2.3}},wallR)
    assert(p and P.inside(p.x,p.z,r,30,26,wallR))
    local occupied={{x=0,z=0,r=2.15}}
    local mixed=assert(P.reptileSpot(30,26,r,occupied,{{x=0,z=-7,r=2.3}},wallR))
    assert(P.inside(mixed.x,mixed.z,r,30,26,wallR) and P.clear(mixed.x,mixed.z,r,occupied))
    local centered=assert(P.reptileSpot(30,26,r,{},{{x=0,z=0,r=2.3}},wallR))
    assert(P.inside(centered.x,centered.z,r,30,26,wallR))
    local yaw=if p.x<0 then -math.pi/2 else math.pi/2
    local b={r=r,wallR=wallR,quadruped=true,rig=true,step=m.scale*R.cycle,speed=2,route=P.rest(p.x,p.z,yaw,0,0)}
    local now=0 local maxZ,maxX=0,0
    math.randomseed(86721)
    for i=1,100 do
        local route=assert(P.plan(b,{b},30,26,now,math.random))
        assert(route.length>=b.step and math.abs(route.delta/route.pairs)<=math.rad(11))
        for j=0,30 do
            local x,z,heading=P.sample(route,route.at+(route.turn+route.duration)*j/30)
            assert(P.turnInside(x,z,wallR,30,26,heading,0),"visible reptile left chamber")
        end
        maxZ=math.max(maxZ,math.abs(route.tz)) maxX=math.max(maxX,math.abs(route.tx))
        b.route=route
        now=route.at+route.turn+route.duration+1
    end
    print("Expanded walking range",maxX,maxZ)
    assert(maxZ>13-wallR-P.margin+.35 or maxX>15-wallR-P.margin+.35,"no expanded walking area")
end
print("PASS: frame, field scale, pen pickup clearance and 300 fenced routes")

-- Eight original-size reptiles, with a centered player and real sequential placement.
-- Every slot must reserve a distinct safe center, even if bodies visually overlap.
local function fill(seed)
    math.randomseed(seed)
    local crowd={}
    local scale=1.69 local wallR=6.10*scale local r=.9
    local people={{x=0,z=0,r=2.3}}
    for i=1,8 do
        local p=P.pick(30,26,r,crowd,people,math.random,wallR) or P.reptileSpot(30,26,r,crowd,people,wallR)
        assert(p,"free slot rejected at "..i.." seed "..seed)
        assert(P.inside(p.x,p.z,r,30,26,wallR) and P.clear(p.x,p.z,r,crowd,nil,p.soft))
        local yaw=if p.x<0 then -math.pi/2 else math.pi/2
        table.insert(crowd,{r=r,wallR=wallR,quadruped=true,rig=true,step=scale*R.cycle,speed=scale*R.cycle/R.seconds,
            x=p.x,z=p.z,tx=p.x,tz=p.z,route=P.rest(p.x,p.z,yaw,0,0),ready=0,dist=0,routes=0})
    end
    return crowd,wallR
end
for seed=1,200 do fill(seed) end
print("PASS: 200 layouts, all eight SCP-682 slots can be filled at full visual size")
local crowd,wallR=fill(86721)
for tick=1,1600 do
    local now=tick*.18
    for _,b in crowd do
        local x,z,yaw=P.sample(b.route,now)
        assert(P.turnInside(x,z,wallR,30,26,yaw,0),"crowded reptile left chamber")
        b.dist+=math.sqrt((x-b.x)^2+(z-b.z)^2) b.x,b.z=x,z
    end
    for _,b in crowd do
        if now>=b.ready then
            local route=P.plan(b,crowd,30,26,now,math.random)
            if route then
                b.route,b.tx,b.tz=route,route.tx,route.tz
                b.ready=route.at+route.turn+route.duration+.45+math.random()*1.8 b.routes+=1
            else b.ready=now+.35+math.random() end
        end
    end
end
for i,b in crowd do assert(b.routes>=5 and b.dist>15,"crowded reptile stuck "..i); print("Crowd reptile",i,"routes",b.routes,"travel",b.dist) end
print("PASS: eight full-size reptiles can walk, retain full wall clearance")