-- Offline rig harness. Exercise the client timeline against simplified optical and surface inputs.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local V,F=rb.Vector3.new,rb.CFrame.new
local tile={CanQuery=false,Size=V(6,.1,6),IsA=function() return true end}
local land={FindFirstChild=function(_,name) if name=="Tile" then return tile end end}
local map={FindFirstChild=function()return land end}
local useTile=true
local obstruct=false
local world={FindFirstChild=function()return map end,Raycast=function(_,at,ray)
    if obstruct and ray.Unit.Y<.28 then return {Distance=1.1} end
    if useTile and ray.Y<-60 then return {Normal=rb.Vector3.yAxis,Position=V(4,-.05,-75),Instance={Name="Foundation"}} end
end}
local made={}
local function create(class,parent)
    local inst={ClassName=class,Parent=parent}
    function inst:Emit(n) assert(n>0 and self.Parent and not self.Enabled) end
    function inst:Destroy() self.Parent=nil self.gone=true end
    table.insert(made,inst)
    return inst
end
local torso={Position=V(0,7,10),CFrame=F(0,7,10),FindFirstChild=function()end}
local actor={FindFirstChild=function(_,key) if key=="UpperTorso" then return torso end end}
local function model()
    local m={cf=F(),scale=1}
    function m:Destroy() self.Parent=nil end
    function m:ScaleTo(a) self.scale=a end
    function m:PivotTo(a)
        self.cf=a
        if self.lens then
            self.lens.CFrame=a*F(0,0,-.8)*rb.CFrame.Angles(0,math.pi/2,0)
            self.lens.Position=self.lens.CFrame.Position
        end
    end
    function m:GetPivot() return self.cf end
    function m:GetChildren() return {self.lens} end
    function m:GetDescendants() return {} end
    function m:GetBoundingBox() return self.cf,V(3,3,3)*self.scale end
    return m
end
local models={creature=model,camera=function()
    local m=model()
    m.Flash={}
    m.lens={Name="Lens",Position=V(0,0,-.8),Size=V(.25,1,1)}
    return m
end}
local r={Models=models}
local env={RaycastParams={new=function()return {}end},script={Parent=r},game={GetService=function() return r end},require=function(m)return m end,workspace=world,Instance={new=create}}
for _,k in {"Vector3","Vector2","CFrame","Color3","Enum","NumberRange","NumberSequence","NumberSequenceKeypoint","ColorSequence"} do env[k]=rb[k] end
local function read(k)
    return compiler.load(fs.readFile("src/"..k..".luau"),{environment=env,injectGlobals=true})()
end
r.CaptureTiming=read("CaptureTiming")
for _,k in {"EventHorizon","MetallicFrame","GoldenFrame","CaptureFrame","CaptureStages","CaptureAnomaly"} do r[k]=read(k) end
r.CaptureDice=function()return function()end end
r.PrintPhotos=function() return function()end end
local rig=read("CaptureRig")
local C=require("../src/Catalog")
for _,stock in C.frameList do
local tier=stock.family
for _,wide in {1920,2560} do
    useTile=wide==1920
    for _,skip in {false,true} do
        local cleanup={}
        local session={add=function(_,f) table.insert(cleanup,f) end}
        local camera={CFrame=F(),FieldOfView=70,CameraType=rb.Enum.CameraType.Custom,ViewportSize=rb.Vector2.new(wide,wide*9/16),Parent=world}
        local item={dice={1,4,3,6},tier=tier,frameId=stock.id,size=1,kind=1}
        local c=r.CaptureTiming.timeline(item)
        local tick=rig(session,actor,camera,item,F(4,4,-75),1,c,{flash=not skip,shake=not skip},nil,function()end,C)
        local take=c.start[5] or c.start[4] or c.start[2] or c.base
        if skip then tick(0) tick(c.reveal+.16) else
            for _,t in {0,.54,.92,1.3,1.5,c.last,c.beam-.15,c.beam,c.beam+.12,c.hit-.2,c.hit,c.hit+.079,c.hit+.49,c.film,c.film+.31,c.transfer-.03,c.transfer,(c.start[2] or c.base)+.268,take,take+.85,take+1.91,take+76/30,take+90/30,take+102/30,take+112/30,take+3.82,take+154/30,c.reveal,c.finish-.01} do
                if t>c.finish then continue end
                tick(t)
                assert(camera.FieldOfView==70 and camera.CFrame.Position.Magnitude<200)

            end
        end
        if tier==6 and stock.id==6 and not skip then
            local last
            for n=0,90 do
                obstruct=n>=15 and n<=53
                local pose=tick((505+n)/30)
                local radius=(camera.CFrame.Position-(V(4,if useTile then 0 else 1.75,-75)+V(0,pose.cf.Y,0))).Magnitude
                assert(radius>8,"horizon obstruction pushed in")
                if last then assert(last:Dot(camera.CFrame.LookVector)>.986,"occluded camera jumped") end
                last=camera.CFrame.LookVector
            end
            obstruct=false
            tick(c.reveal)
        end
        tick(c.reveal+.16)
        local shadows=0
        for _,n in ipairs(made) do
            if n.Name=="Contact" and n.Transparency<1 then
                shadows+=1
                local surface=if useTile then 0 else 4-(3*1.5)/2
                local clearance=n.CFrame.Position.Y-surface
                assert(clearance>0 and clearance<.05,"contact shadow clipped")
            end
        end
        assert(shadows==3,stock.name.." shadows "..shadows)
        for i=#cleanup,1,-1 do cleanup[i]() end
        assert(camera.CameraType==rb.Enum.CameraType.Custom and camera.FieldOfView==70 and camera.CFrame==F() and made[1].gone)
        made={}
    end
end
end
print("PASS: mocked all 13 server-selected finishes, tiled floor, bounds fallback, three contact shadows, skip and restored camera (offline, no Roblox client)")
