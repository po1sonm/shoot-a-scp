-- Drive Sight's actual input and server validation against the same projected lane.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local C=require("../src/Catalog")
local E=require("../src/Evasion")
local gameNew=require("../src/Game")
local V=rb.Vector2.new
local function part(file,a,b)
    local src=fs.readFile("src/"..file..".luau"):gsub("\r","")
    local i=assert(src:find(a,1,true))
    return src:sub(i,assert(src:find(b,i,true))-1)
end
local sight=part("Sight","    local required,offSince","    local root=anchor")
local follow=part("Sight","    local function aimPoint","    local function held")
local ray=part("Server.server","local function atDeck","local function validDrill")
local Quality=require("../src/PhotoQuality")(C,require("../src/QualityConfig"))
local tracking=part("Server.server","        for key in aim do","        if item then\n            local impact=")
local make=luau.load([[
return function(G,p,workspace,cam,input,clock,root,latency,blocked)
    local os={clock=clock}
    local pl={GetNetworkPing=function() return 2*latency end}
    local occluded=blocked=="blocked"
    local function visible() return not occluded end
    local targets=workspace.Patrol.Targets
    local training=false
    local uid,limit,blend=1,432,1
    local S={active=true}
    local function profile() return p end
    local function dodgeRoll() return .4 end
    local brackets,fill,aim,frame,status={},{},{},{},{}
    local confirmed=-math.huge
    local guiService={GetGuiInset=function() return Vector2.zero end}
    local result={holds=0}
]]..ray..[[
    local function send(op,id,aim)
        if op=="cancel" then result.cancelled=true G.cancel(1) return end
        if op=="finish" and blocked=="blockedFinish" then occluded=true end
        local now=clock()+latency+(latency>0 and .003*math.sin(200*clock()) or 0)
]]..tracking..[[
        if occluded then assert(not ok and not G.focus[1] and p.xp==80000 and not p.huntCarry) result.blocked=true return end
        assert(ok,msg)
        if op=="hold" then result.holds+=1 end
        if item then
            result.finish=now
            local best=p.bestShots[tostring(item.kind)]
            if blocked=="repeatKind" then
                assert(record==false and best.score==100 and item.quality.score<=100)
            else
                assert(item.quality and best.score==item.quality.score)
            end
            local gain,carry=C.huntXP({dummy=1,coffee=p.coffee},t.rarity,item.quality.rank,t.rarity>=3 and blocked~="rest",now)
            assert(xpGain==gain and p.xp==80000+gain and p.huntCarry==carry)
            assert(not G.track(uid,"finish",id,now+.01,aim.token,true))
            assert(p.xp==80000+gain and #p.bag==1)
        else
            assert(p.xp==80000 and not p.huntCarry)
        end
    end
]]..sight..follow..[[
    return follow,result,checkSample
end
]],{environment={Quality=Quality,C=C,Evasion=E,Vector2=rb.Vector2,Vector3=rb.Vector3,Color3=rb.Color3,
    Enum=rb.Enum,UDim2=require("./support/offsets"),task={delay=function() end}},injectGlobals=true})()
local function signal()
    return {Connect=function(self,f) self.fire=f end}
end
local shy=rb.deserializeModel(fs.readFile("assets/SCP-096/Specimen.rbxm"))[1]
local shySize=shy.PrimaryPart.Size
local function trial(camId,kind,mode,bodyHeight,hz,touch,latency)
    hz=hz or 60
    local tone=C.species[kind].rarity
    local G=gameNew(C,math.random)
    local p=G.join(1)
    p.cam=camId p.owned[tostring(camId)]=true
    p.xp=80000
    local now=6.5
    local m={Name="1",PrimaryPart={CFrame=rb.CFrame.identity,Size=if kind==13 then shySize else rb.Vector3.new(3,5,3)},Parent=true,Depth=if kind==13 then 243 else 81,Tone=tone,Start=0,Duration=13,WalkRig=if kind==13 then "SCP-096" else nil,
        GetAttribute=function(self,k) return self[k] end,SetAttribute=function(self,k,v) self[k]=v end}
    local t={kind=kind,rarity=tone,model=m,depth=m.Depth,start=0,side=1,duration=m.Duration,doctor=kind==13 or kind==6,size=1,expires=m.Duration}
    if mode=="repeatKind" then p.bestShots[tostring(kind)]={rank="S",score=100} end
    if mode=="drink" then p.coffee={effect="xp",factor=1.5,expires=20} end
    if mode=="rest" then t.readyAt=15 t.move=rb.Vector3.new(1,6,2) end
    G.live[1]=t
    local clock=function() return now end
    local world={GetServerTimeNow=clock,Patrol={Targets={GetChildren=function() return {m} end}}}
    m.Parent=world.Patrol.Targets
    local eye=rb.Vector3.new(0,14,if kind==13 then -156 else 6)
    local cam={CFrame=rb.CFrame.lookAt(eye,eye+rb.Vector3.new(0,-.155,-1)),ViewportSize=V(1029,645)}
    local scale=cam.ViewportSize.Y/(2*math.tan(math.rad(34)))
    function cam:WorldToViewportPoint(pos)
        local d=self.CFrame:PointToObjectSpace(pos)
        return rb.Vector3.new(514.5-scale*d.X/d.Z,322.5+scale*d.Y/d.Z,-d.Z),true
    end
    function cam:ViewportPointToRay(x,y)
        return {Direction=self.CFrame:VectorToWorldSpace(rb.Vector3.new(x-514.5,322.5-y,-scale)).Unit}
    end
    local input={InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
    local root={Position=rb.Vector3.new(0,11,4),Parent={FindFirstChild=function() return true end}}
    local follow,result,validate=make(G,p,world,cam,input,clock,root,latency or 0,mode)
    local mouse={UserInputType=if touch then rb.Enum.UserInputType.Touch else rb.Enum.UserInputType.MouseButton1}
    input.InputBegan.fire(mouse,false)
    local peak,stationary=0,nil
    for frame=0,hz*2 do
        now=6.5+frame/hz
        local x,z=E.sample(now,13,1,m.Depth,tone,m.Dodge)
        local x0,z0=E.sample(now,13,1,m.Depth,tone)
        local y=if kind==13 then shySize.Y/2 else 3
        m.PrimaryPart.Position=rb.Vector3.new(x,y,z)
        local point=cam:WorldToViewportPoint(m.PrimaryPart.Position)
        local straight=cam:WorldToViewportPoint(rb.Vector3.new(x0,y,z0))
        peak=math.max(peak,math.abs(point.X-straight.X))
        local body=cam:WorldToViewportPoint(m.PrimaryPart.Position+rb.Vector3.new(0,(bodyHeight or 0)*m.PrimaryPart.Size.Y*.46,0))
        local aim=V(body.X,body.Y)
        if frame==0 and kind==13 then
            local good={origin=eye,direction=cam:ViewportPointToRay(aim.X,aim.Y).Direction}
            local miss={origin=eye,direction=cam:ViewportPointToRay(aim.X+150,aim.Y).Direction}
            assert(validate(p,t,good,root,now,1,true),"SCP-096 ray along body rejected")
            local hub={Position=rb.Vector3.new(0,11,14),Parent=root.Parent}
            assert(not validate(p,t,good,hub,now,1,true),"same valid ray accepted outside hunt strip")
            assert(not validate(p,t,miss,root,now,1,true),"SCP-096 near miss wrongly accepted")
        end
        if frame==0 and kind==1 then
            local edge=cam.ViewportSize.Y*C.focusRadius(point.Z,false)
            local outside={origin=eye,direction=cam:ViewportPointToRay(aim.X+edge+2,aim.Y).Direction}
            assert(not validate(p,t,outside,root,now,1,true),"finish outside the viewfinder")
        end
        stationary=stationary or aim
        if mode=="fixed" then aim=stationary end
        if mode=="recover" and frame/hz>=.04 and frame/hz<.15 then aim+=V(120,0) end
        if mode=="lost" and frame/hz>=.04 then aim+=V(120,0) end
        follow(aim)
        if mode=="blockedFinish" and result.blocked then
            assert(result.holds>0 and p.serial==0 and G.live[1] and not next(p.bestShots))
            return
        end
        if mode=="blocked" then
            assert(result.blocked and p.serial==0 and not m.Dodge)
            return
        end
        if frame==0 and tone>=3 and mode~="rest" then assert(m.Dodge and m.Dodge.X<6.56+(latency or 0)) end
        if result.finish or result.cancelled then break end
    end
    assert(mode~="blockedFinish","an occluded shutter was not rejected")
    input.InputEnded.fire(mouse)
    if tone<3 then assert(not m.Dodge and peak==0) end
    if mode=="fixed" or mode=="lost" then
        assert(result.cancelled and not result.finish and p.serial==0)
    else
        assert(result.finish and result.holds>=1 and p.serial==1 and not G.live[1])
        if tone>=3 and mode~="rest" then
            -- A delayed 120 ms lens can close just as the first step reaches the client.
            if latency then assert(peak>0 and result.finish>=6.5+latency+C.cameras[camId].focus-.004)
            else assert(peak>(C.cameras[camId].focus>=.36 and 30 or 2),tostring(peak)) end
        end
        if mode=="recover" then assert(result.finish>=6.5+E.focus(C.cameras[camId].focus,tone,6.5)+.06) end
    end
    return math.round(peak)
end
for cam=1,10 do
    local peaks={}
    for _,kind in {1,4,6,8,13,16} do
        table.insert(peaks,trial(cam,kind,"track"))
        trial(cam,kind,"recover")
        trial(cam,kind,"lost")
    end
    trial(cam,6,"repeatKind")
    trial(cam,6,"rest")
    trial(cam,6,"drink")
    trial(cam,6,"blocked")
    trial(cam,6,"blockedFinish")
    for _,lag in {.035,.055} do
        trial(cam,6,"recover",0,30,false,lag)
        trial(cam,13,"track",-.8,60,true,lag)
    end
    if C.cameras[cam].focus>=.36 then trial(cam,16,"fixed") end
    for _,hz in {20,30,60,120} do
        trial(cam,6,"recover",0,hz,true)
        trial(cam,13,"track",.85,hz,false)
    end
    print("Camera",cam,"peak pixels vs straight path",table.concat(peaks,","))
end
for _,cam in {1,10} do
    for _,height in {-.92,.92} do trial(cam,13,"track",height) end
end
print("PASS: focus input, matching rays, recovery, cancellation and single reward; SCP-096 upper/lower body and rejected lateral misses at starter and fastest camera")


-- Integration regression: SCP-682 uses its authored body/tail volumes and
-- separated shorter lane in the same strict focus/LOS validator as other SCPs.
do
    local V,CF=rb.Vector3.new,rb.CFrame
    local prefab=rb.deserializeModel(fs.readFile("assets/SCP-682/Specimen.rbxm"))[1]
    local clip=rb.deserializeModel(fs.readFile("assets/SCP-682/Walk.rbxm"))[1]
    local reptile=luau.load(fs.readFile("src/Reptile.luau"),{environment={
        Vector3=rb.Vector3,CFrame=rb.CFrame,script={FindFirstChild=function() return clip end}
    },injectGlobals=true})()
    local blocked=false
    local validate=luau.load(ray.."\nreturn checkSample",{environment={
        C=C,Evasion=E,reptile=reptile,Vector3=rb.Vector3,visible=function() return not blocked end
    },injectGlobals=true})()
    local scale=reptile.fieldScale(1)
    local shell={Size=prefab.PrimaryPart.Size*scale}
    function shell:FindFirstChild(name,recursive)
        local bone=prefab.PrimaryPart:FindFirstChild(name,recursive)
        return bone and {CFrame=bone.CFrame.Rotation+bone.CFrame.Position*scale}
    end
    local root={Position=V(0,11,4),Parent={FindFirstChild=function() return true end}}
    local profile={xp=80000}
    for _,side in {-1,1} do
        local t={kind=C.reptile,rarity=C.species[C.reptile].rarity,model={PrimaryPart=shell},
            start=0,duration=13,side=side,depth=243,doctor=true}
        local age=6.5
        local x,z=E.sample(age,t.duration,side,t.depth,t.rarity)
        shell.Position=V(reptile.laneX(x,age,t.duration,side),shell.Size.Y/2,reptile.laneZ(z,side))
        shell.CFrame=CF.new(shell.Position)*CF.Angles(0,side*math.pi/2,0)
        local eye=V(0,14,-156)
        local function aim(pt)
            return {origin=eye,direction=(shell.CFrame*(pt*scale)-eye).Unit}
        end
        for _,marker in {V(0,-.55,-5.51),V(0,0,-4),V(0,0,-2.1),V(0,0,-.43),V(-1.6,-1,-3.3),V(1.3,-1,-.4)} do
            local sample=aim(marker)
            local ok,view=validate(profile,t,sample,root,age,1,true)
            assert(ok and view and view:Cross(sample.direction).Magnitude<.05,"SCP-682 body ray rejected")
        end
        assert(not validate(profile,t,aim(V(0,12,4)),root,age,1,true),"SCP-682 empty-space finish accepted")
        blocked=true
        assert(not validate(profile,t,aim(V(0,0,-4)),root,age,1,true),"SCP-682 occluded finish accepted")
        blocked=false
    end
    print("PASS: real SCP-682 prefab body points, both separated lanes, strict aperture and wall rejection")
end
