-- Check physical normals and dot counts on the actual local die meshes.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local T=require("../src/CaptureTiming")
local C=require("../src/Catalog")
local models={}
local function new(kind)
    local n={children={}}
    if kind=="Model" then table.insert(models,n) end
    if kind=="Part" then table.insert(models[#models].children,n) end
    function n:GetChildren()return self.children end
    function n:ScaleTo(k)self.k=k end
    function n:PivotTo(cf)self.cf=cf end
    function n:Destroy()self.Parent=nil end
    return n
end
local env={require=function(m)return m end,script={Parent={CaptureTiming=T}},Instance={new=new}}
for _,key in {"Vector3","Enum","CFrame","Color3"} do env[key]=rb[key] end
local Dice=luau.load(fs.readFile("src/CaptureDice.luau"),{environment=env,injectGlobals=true})()
local camera={CFrame=rb.CFrame.identity,FieldOfView=68,ViewportSize=rb.Vector2.new(1920,1080)}
for n=1,8 do
    local item={dice={},tier=3}
    models={}
    for i=1,n do item.dice[i]=(i+3)%6+1 end
    local events=0
    local function play(name)assert(name=="stop") events+=1 end
    local c=T.timeline(item)
    local pose=Dice({},item,c,play,C,camera)
    for j=0,145 do pose(T.roll+j/100) end
    pose(c.last+.34)
    assert(#models==n and events==n)
    for i,m in models do
        local hits=0
        local count=0
        for _,part in m.children do
            if part.Shape~=rb.Enum.PartType.Cylinder or part.Size.X<.04 then continue end
            count+=1
            local outward=part.CFrame.RightVector*math.sign(part.CFrame.RightVector:Dot(part.CFrame.Position))
            local axis=m.cf:VectorToWorldSpace(outward)
            if axis:Dot(-m.cf.Position.Unit)>.9 then hits+=1 end
            assert(part.Transparency==0)
        end
        assert(m.k==.19 and count==21 and hits==item.dice[i],("die %d shows %d"):format(i,hits))
    end
    pose(c.last+1)
    assert(events==n)
end
print("PASS: 1..8 dice, 21 pips per die, exact confirmed face at rest and one contact cue")
