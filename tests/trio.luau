-- After rojo build -o base.rbxl and lune run build trio
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local dm=rb.deserializePlace(fs.readFile("SCPPhoto_Trio.rbxl"))
local R=dm.ReplicatedStorage
local F,V=rb.CFrame,rb.Vector3
for _,s in dm:GetDescendants() do
    if s:IsA("LuaSourceContainer") then assert(luau.compile(s.Source)) end
end
local function catalog(studio)
    return luau.load(R.Catalog.Source,{environment={script=R.Catalog,game={
        GetService=function() return {IsStudio=function() return studio end} end,
    }},injectGlobals=true})()
end
local normal,preview=catalog(false),catalog(true)
assert(preview.trioPreview and not normal.trioPreview and normal.species[1].key=="SCP-P001")
local small=luau.load(R.SmallRig.Source,{environment={script=R.SmallRig,CFrame=F,Vector3=V},injectGlobals=true})()
local src=dm.ServerScriptService.Server.Source
local check=luau.load(src:sub(assert(src:find("local function atDeck",1,true)),
    assert(src:find("local function validDrill",1,true))-1).."\nreturn checkSample",
    {environment={C=preview,Small=small,Vector3=V},injectGlobals=true})()
local root={Position=V.new(0,11,4),Parent={FindFirstChild=function() return true end}}
local eye=V.new(0,14,6)
for i,key in {"SCP-529","SCP-131-A","SCP-131-B"} do
    local entry=preview.species[i]
    assert(entry.key==key and entry.rate==normal.species[i].rate and entry.zone==1 and entry.rarity==1)
    local rig=R.Specimens[key]
    assert(rig:GetAttribute("SmallWalk") and rig.PrimaryPart.Root)
    for _,v in rig:GetDescendants() do if v:IsA("Bone") then v.Transform=F.identity end end
    local model={PrimaryPart=rig.PrimaryPart,GetAttribute=function(_,n) return rig:GetAttribute(n) end,
        FindFirstChild=function(_,n) return rig:FindFirstChild(n,true) end,GetScale=function() return 1 end}
    local sample,step,_,offset,turn=small.bind(model)
    local cycle=2*step
    local function pose(name)
        local b=model:FindFirstChild(name)
        local rest,moved=F.identity,F.identity
        while b.Name~="Root" do
            rest=b.CFrame*rest
            moved=b.CFrame*b.Transform*moved
            b=b.Parent
        end
        return moved*rest:Inverse()
    end
    local err=0
    for j=0,480 do
        local phase=j/240
        sample(phase*cycle)
        if i==1 then
            for side,sign in {L=1,R=-1} do
                local t=(phase+(if side=="L" then 0 else .5))%1
                if t<=70/120 then
                    local point=V.new(sign*.13111,0,-.045)
                    local expected=point+V.new(0,0,(t-35/120)*cycle)
                    err=math.max(err,(pose("Paw."..side)*point-expected).Magnitude)
                end
            end
        else
            local angle=F.Angles(-phase*math.pi*2,0,0)
            err=math.max(err,(pose("Wheel").ZVector-angle.ZVector).Magnitude*26/318)
        end
    end
    if turn then
        local last={}
        for j=0,360 do
            local t=j/360
            turn(offset,t,math.pi,6)
            for k,side in {"L","R"} do
                local pt=F.Angles(0,math.pi*t,0)*pose("Paw."..side)*V.new(if k==1 then .13111 else -.13111,0,-.045)
                if j>0 and (if k==1 then (j-1)%60>=30 else (j-1)%60<30) then
                    err=math.max(err,(last[k]-pt).Magnitude)
                end
                last[k]=pt
            end
        end
    end
    assert(err<.0005,tostring(err))
    for _,depth in {27,40,56,81} do
        for _,scale in {1.275,1.875,1.95} do
            local size=rig.PrimaryPart.Size*scale
            local cf=F.new(9,size.Y/2,-depth)*F.Angles(0,math.pi/2,0)
            local target={small=true,model={PrimaryPart={Position=cf.Position,Size=size,CFrame=cf}}}
            local function hit(v)
                return check({xp=0},target,{origin=eye,direction=(cf*v-eye).Unit},root)
            end
            for _,x in {-1,0,1} do for _,y in {-1,0,1} do for _,z in {-1,0,1} do
                assert(hit(size*V.new(x,y,z)*.5))
            end end end
            assert(not hit(V.new(0,0,18)))
        end
    end
    print(key,"contact error",err,"photo samples",324,"off-target rejects",12)
end
