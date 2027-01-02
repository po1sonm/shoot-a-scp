local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=require("@lune/process").args[1] or "SCPPhoto_Cinematic.rbxl"
local dm=rb.deserializePlace(fs.readFile(place))
local function normalize(s)
    return (s:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$",""))
end
local scripts=0
for _,v in dm:GetDescendants() do
    if v:IsA("LuaSourceContainer") then
        local suffix=if v:IsA("LocalScript") then ".client" elseif v:IsA("Script") then ".server" else ""
        local path="src/"..v.Name..suffix..".luau"
        assert(normalize(v.Source)==normalize(fs.readFile(path)),path)
        assert(not v.Source:find("RaceProbe") and not v.Source:find("QA%-144"))
        scripts+=1
    end
end
local world=dm.Workspace.Patrol
assert(dm.ReplicatedStorage.QualityUI and dm.ServerScriptService.QualityConfig and dm.ServerScriptService.PhotoQuality)
assert(dm.ReplicatedStorage.DailyWheel and dm.ServerScriptService.DailyConfig and dm.ServerScriptService.DailyRewards and dm.ServerScriptService.DailyProduct)
assert(dm.ReplicatedStorage.Pen and dm.ServerScriptService.PenService)
local wheel=dm.Workspace.RewardWheelTerminal
assert(wheel.InteractionAnchor.RewardWheelPrompt:IsA("ProximityPrompt"))
assert(not dm:FindFirstChild("PenPlayProbe",true) and not dm:FindFirstChild("PlacementPreview",true))
local terminal=world.Kiosk:FindFirstChild("TerminalScreen")
assert(dm.ReplicatedStorage.PrintPhotos and dm.ReplicatedStorage.EventHorizon and dm.ReplicatedStorage.MetallicFrame and dm.ReplicatedStorage.GoldenFrame and dm.StarterPlayer.StarterPlayerScripts.SectorDoors)
assert(dm.ReplicatedStorage.DrinkConfig and dm.ReplicatedStorage.DrinkView and dm.ServerScriptService.DrinkService and dm.ServerScriptService.DrinkOrder)
assert(scripts==(terminal and 64 or 63) and dm.ReplicatedStorage.Evasion and dm.ReplicatedStorage.TrainingFX,tostring(scripts))
assert(dm.ServerScriptService.AnomalyService and dm.ServerScriptService.AnomalyConfig)
assert(dm.ReplicatedStorage.AnomalyFeed and dm.ReplicatedStorage.AnomalyHUD)
assert(dm.ReplicatedStorage.CaptureAnomaly and dm.ReplicatedStorage.CaptureFrame and dm.ReplicatedStorage.CaptureStages)
assert(not dm:FindFirstChild("AnomalyFX",true),"legacy anomaly effect must not run twice")
assert(dm.StarterPlayer.StarterPlayerScripts.LocationFX:IsA("LocalScript"))
assert(dm.StarterPlayer.StarterPlayerScripts.SafeZoneCamera:IsA("LocalScript"))
for _,name in {"LocationClock","LocationArt","LocationAudio"} do
    assert(dm.ReplicatedStorage[name]:IsA("ModuleScript"),name)
end
assert(dm.ReplicatedStorage.Walk096 and dm.ReplicatedStorage.Specimens["SCP-096"].PrimaryPart)
assert(dm.ReplicatedStorage.WalkSmall)
do
    local r=dm.ReplicatedStorage
    assert(not r:GetAttribute("Preview682"))
    local model=r.Specimens["SCP-682"]
    assert(model:GetAttribute("WalkRig")==model.Name and model.PrimaryPart.Root)
    local clip=r.Reptile.Walk
    assert(clip:IsA("KeyframeSequence") and #clip:GetChildren()==97)
    for name,obj in {Specimen=model,Walk=clip} do
        local packaged=rb.deserializeModel(fs.readFile("assets/SCP-682/"..name..".rbxm"))[1]
        assert(rb.serializeModel({obj})==rb.serializeModel({packaged}),"SCP-682 "..name)
        for _,child in obj:GetDescendants() do assert(not child:IsA("LuaSourceContainer")) end
    end
end
for key,n in {["SCP-999"]=5,["SCP-2295"]=9} do
    local specimen=assert(dm.ReplicatedStorage.Specimens:FindFirstChild(key))
    assert(specimen.PrimaryPart and specimen.PrimaryPart:IsA("MeshPart") and specimen.PrimaryPart:FindFirstChild("Root"))
    local bones=0
    for _,v in specimen:GetDescendants() do
        assert(not v:IsA("LuaSourceContainer"))
        if v:IsA("Bone") then bones+=1 end
    end
    assert(bones==n and specimen:GetAttribute("WalkRig")==key)
end
assert(#world.Pens:GetChildren()==6)
assert(world.Landscape.Zone1 and world.Landscape.Zone2 and world.Landscape.SectorThree:GetAttribute("SectorId")==3)
local launch = assert(world.Landscape.PhotoRamp.Launch); assert(launch.CanCollide and math.abs(launch.CFrame.Position.Y + launch.Size.Y / 2 - 8.7) < .002)
assert(dm.ReplicatedStorage.AdminControl:IsA("RemoteFunction") and dm.ServerScriptService.AdminCore and dm.ServerScriptService.AdminService and dm.StarterPlayer.StarterPlayerScripts.Admin)
assert(dm.ServerScriptService.Lease and dm.ReplicatedStorage.Staff)
local legacyShops={}
if terminal then
    assert(dm.ReplicatedStorage.CameraTerminal:IsA("ModuleScript"))
    assert(world.Kiosk.Shop:IsA("BasePart") and not terminal.CanCollide)
    assert(terminal.CFrame.LookVector.Z>.94 and terminal.CFrame.LookVector.Y>.29)
    local meshes=0
    for _,object in world.Kiosk.FoundationCameraShop:GetDescendants() do
        if object:IsA("MeshPart") then
            assert(object.Anchored and not object.CanCollide and not object.CanQuery)
            meshes+=1
        end
    end
    assert(meshes==13)
else
    table.insert(legacyShops,world.Kiosk)
end
do
    local market=world.Market
    assert(market.Seller:IsA("BasePart") and market.Header:IsA("BasePart"))
    assert(market.Seller.CFrame.Position==rb.Vector3.new(60,12,16))
    local booth=assert(market:FindFirstChild("FoundationIntakeBooth"),"intake booth missing")
    local meshes=0
    for _,object in booth:GetDescendants() do
        if object:IsA("MeshPart") then
            assert(object.Anchored and not object.CanCollide and not object.CanQuery)
            meshes+=1
        end
    end
    assert(meshes==7)
    local packaged=rb.deserializeModel(fs.readFile("assets/FoundationIntakeBooth/IntakeBooth.rbxm"))[1]
    assert(rb.serializeModel({market})==rb.serializeModel({packaged}),"intake booth prefab differs from asset")
end
for _,k in legacyShops do
    local roofs=0
    for _,v in k:GetChildren() do
        if v.Name=="Awning" then roofs+=1 assert(v.CanCollide) end
        if v.Name=="BackWall" or v.Name=="SideWall" then assert(v.CanCollide) end
    end
    assert(roofs==9)
end
print("Verified",scripts,"embedded sources, six pens, three zones, no QA probes")


-- Exercise the exact server owner-plate factory/update code using Lune Roblox instances.
-- Does not simulate Studio rendering: tween requests are recorded.
local C=require("../src/Catalog")
assert(C.species[4].key=="SCP-999" and C.species[5].key=="SCP-2295")
assert(C.species[4].zone==1 and C.species[5].zone==1 and C.species[4].rarity==2 and C.species[5].rarity==2)
assert(C.species[4].rate==3 and C.species[5].rate==4)
assert(C.spawnWeights[1][4]==700 and C.spawnWeights[1][5]==520)
local compiler=require("@lune/luau")
local src=fs.readFile("src/Server.server.luau")
local first=assert(src:find("-- Fixed displays on the chamber facade.",1,true))
local last=assert(src:find("-- End pen owner plates.",first,true))
local f=compiler.load(src:sub(first,last-1).."\nreturn {make=ownerTag,update=updateOwnerTag}",{environment={
    C=C,Instance=rb.Instance,UDim2=rb.UDim2,Vector2=rb.Vector2,Color3=rb.Color3,Enum=rb.Enum
},injectGlobals=true})()
local marker=rb.Instance.new("Part")
marker.Name="Owner"
local plate=f.make(marker)
local board=assert(marker:FindFirstChildOfClass("SurfaceGui"))
assert(board.Name=="ContainmentDisplay" and board.Face==rb.Enum.NormalId.Front)
assert(board.CanvasSize==rb.Vector2.new(1140,188) and board.LightInfluence==0)
assert(plate.owner.Name=="Row1" and plate.amount.Name=="Row2")
assert(plate.owner.TextScaled and plate.amount.TextScaled)
local function verifyRate(rate)
    assert(plate.amount.Text:find("+"..C.rateText(rate).."/",1,true),plate.amount.Text)
end
f.update(plate,nil,nil) local empty=plate.owner.Text assert(#empty>0) verifyRate(0)
local name="Example_Name_1234567"
f.update(plate,name,0) assert(plate.owner.Text:find(name,1,true)) verifyRate(0)
f.update(plate,name,30) verifyRate(30)
f.update(plate,name,30) verifyRate(30)
f.update(plate,name,45) verifyRate(45)
f.update(plate,name,1234567) verifyRate(1234567)
f.update(plate,nil,nil) assert(plate.owner.Text==empty) verifyRate(0)
f.update(plate,"Other owner",99) assert(plate.owner.Text:find("Other owner",1,true)) verifyRate(99)
local again=f.make(marker) assert(again.owner==plate.owner and #marker:GetChildren()==1)
assert(src:find("updateOwnerTag(owners[pen.Name],pl.DisplayName,C.income(p))",1,true),"real garden path must update plate")
assert(src:find("updateOwnerTag(owners[pen.Name],nil,nil)",1,true),"player leaving must clear plate")
assert(src:find('updateOwnerTag(owners["Pen"..p.seat],pl.DisplayName,C.income(p))',1,true),"live drink income must update plate")
print("PASS: physical containment plate, live owner/income, reset, no duplicate display, and drink multiplier refresh.")


-- Cinematic must contain the integrated 049, not the procedural fallback.
local model=assert(dm.ReplicatedStorage.Specimens:FindFirstChild("SCP-049"))
local preview=rb.deserializePlace(fs.readFile(require("@lune/process").args[2] or "assets/SCP-049/SCPPhoto-049-local.rbxl"))
local reference=assert(preview.ReplicatedStorage.Specimens:FindFirstChild("SCP-049"))
local packed=rb.serializeModel({model})
if packed~=rb.serializeModel({reference}) then
    -- Studio save round-trips the integrated asset with float rotation differences below 1e-8.
    -- Require the exact integrated asset AND reject any other preview difference.
    local expected="8d43e3a414040a52917a08dfb278a9a35d8fa6b653b9ad3fb895076bd5f1013e"
    assert(require("@lune/serde").hash("sha256",packed)==expected,"SCP-049 changed from integrated Cinematic")
    local a,b=rb.serializeModel({model},true):split("\n"),rb.serializeModel({reference},true):split("\n")
    assert(#a==#b)
    for i,line in a do
        if line==b[i] then continue end
        local k,v=line:match("^%s*<(R%d%d)>([^<]+)</%1>$")
        local key,num=b[i]:match("^%s*<(R%d%d)>([^<]+)</%1>$")
        assert(k and k==key and math.abs(tonumber(v)-tonumber(num))<=1e-8,"unexpected SCP-049 preview difference")
    end
end
assert(model:IsA("Model") and model.PrimaryPart.Name=="Core" and model.PrimaryPart:IsA("MeshPart"))
assert(tostring(model.PrimaryPart.MeshContent)==tostring(reference.PrimaryPart.MeshContent))
assert(tostring(model.PrimaryPart.TextureContent)==tostring(reference.PrimaryPart.TextureContent))
assert(model.PrimaryPart.Anchored and not model.PrimaryPart.CanCollide and not model.PrimaryPart.CanQuery and not model.PrimaryPart.CanTouch)
local boneCount=0
for _,v in model:GetDescendants() do if v:IsA("Bone") then boneCount+=1 end end
assert(boneCount==16)
assert(C.species[6].key=="SCP-049" and C.species[6].zone==1 and C.species[6].rarity==3 and C.species[6].rate==7)
local A=compiler.load(fs.readFile("src/Models.luau"),{environment={
    game=dm,require=function(m) assert(m==dm.ReplicatedStorage.Catalog) return C end,Instance=rb.Instance,
    Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum},injectGlobals=true})()
local creature=A.creature(6,1)
assert(creature.Name=="SCP-049" and creature.PrimaryPart:IsA("MeshPart") and #creature:GetDescendants()==17,"catalog must use the actual prefab")
-- Test the delivered distance-driven sample with the actual prefab. Lune has no
-- Model:GetScale implementation; proxy the known initial scale only.
for _,v in creature:GetDescendants() do
    if v:IsA("Bone") then v.Transform=rb.CFrame.identity end
end
local bind=compiler.load(fs.readFile("src/Walk049.luau"),{environment={CFrame=rb.CFrame},injectGlobals=true})()
local proxy={
    FindFirstChild=function(_,name,recursive) return creature:FindFirstChild(name,recursive) end,
    GetScale=function() return 1 end
}
local sample,step,speed,offset,turnFeet=bind(proxy)
assert(sample and turnFeet and step==1.2 and speed==1.5 and offset==.1)
local shin=assert(creature:FindFirstChild("Shin.L",true))
sample(0) local pose0=shin.Transform
sample(.5) assert(shin.Transform~=pose0,"walk has no motion")
sample(2.4) assert(shin.Transform==pose0,"one distance cycle must loop")
local thigh=assert(creature:FindFirstChild("Thigh.L",true))
sample(.2) local straight=thigh.Transform
turnFeet(.2,.3,math.pi/2,1)
assert(thigh.Transform~=straight,"turn pose must move the leg")
-- Verify actual Wild retry logic with staged replication of attributes and bones.
local wild=fs.readFile("src/Wild.luau")
local w1=assert(wild:find("local function tryWildWalk",1,true))
local w2=assert(wild:find("local function add(m)",w1,true))
local calls=0 local ready=false
local stub=function() end
local retry=compiler.load(wild:sub(w1,w2-1).."\nreturn tryWildWalk",{environment={bindWalk=function() calls+=1 return if ready then stub else nil end},injectGlobals=true})()
local attrs={Walk049=true,WalkRig="SCP-049"}
local fake={GetAttribute=function(_,key) return attrs[key] end}
local d={}
retry(fake,d,0)
assert(not d.walk and calls==0)
attrs.Start=10 attrs.Duration=12 attrs.Side=-1
retry(fake,d,.1) assert(calls==0,"must throttle retry")
retry(fake,d,.26) assert(calls==1 and not d.walk,"missing bones must not bind")
ready=true
retry(fake,d,.4) assert(calls==1 and not d.walk)
retry(fake,d,.52) assert(calls==2 and d.walk==stub and d.start==10 and d.duration==12 and d.side==-1,"late bones must now bind")
retry(fake,d,1) assert(calls==2,"bound walk must not rebind")
assert(wild:find("tryWildWalk(m,d,now)",1,true),"runtime retries wild rig binding")
-- Do not accidentally bind the doctor's sampler when SCP-096 arrives before WalkRig.
local doctorCalls,shyCalls=0,0
local chooseRig=compiler.load(wild:sub(w1,w2-1).."\nreturn tryWildWalk",{environment={
    bindWalk=function() doctorCalls+=1 return stub end,
    bindShy=function() shyCalls+=1 return stub end,
},injectGlobals=true})()
local late={Start=10,Duration=12,Side=1,Walk049=true}
local lateModel={GetAttribute=function(_,key) return late[key] end}
local lateData={}
chooseRig(lateModel,lateData,0)
assert(not lateData.walk and doctorCalls==0 and shyCalls==0)
late.WalkRig="SCP-096"
chooseRig(lateModel,lateData,.26)
assert(lateData.walk==stub and doctorCalls==0 and shyCalls==1,"must select correct late-replicated rig")

print("PASS: exact SCP-049 prefab (16 bones), catalog override, distance cycle and turn sampler, late replication retry; teammate's integration preserved.")

-- Training effects remain local/cosmetic and use the existing server-verified progress.
local trainerFX=fs.readFile("src/TrainingFX.luau")
assert(compiler.compile(trainerFX))
for i,skill in C.skill do assert(C.effect({xp=skill[1],dummy=1})==1+math.floor(i/2)) end
for i,expected in {1,2,3,3,4,5,5,6} do assert(C.effect({xp=0,dummy=i})==expected) end
local sight=fs.readFile("src/Sight.luau")
assert(sight:find("pulse(m,C.effect(profile()))",1,true))
assert(src:find('dummy:SetAttribute("EffectStage",C.effect(p))',1,true) and src:find('trainer:SetAttribute("EffectStage",C.effect(p))',1,true))
print("PASS: mannequin VFX stage unlocks and runtime hooks")

-- Slot 13 retains its economy; the custom rig must step and plant on turns.
do
    local entry=C.species[13]
    assert(entry.key=="SCP-096" and entry.zone==2 and entry.rarity==5 and entry.rate==30)
    local shy=dm.ReplicatedStorage.Specimens["SCP-096"]
    assert(shy:GetAttribute("WalkRig")==entry.key and shy.PrimaryPart:IsA("MeshPart"))
    local packaged=rb.deserializeModel(fs.readFile("assets/SCP-096/Specimen.rbxm"))[1]
    packaged:SetAttribute("WalkRig","SCP-096")
    assert(rb.serializeModel({shy})==rb.serializeModel({packaged}),"SCP-096 prefab differs from teammate asset")
    local n=0
    for _,v in shy:GetDescendants() do
        if v:IsA("Bone") then v.Transform=rb.CFrame.identity n+=1 end
    end
    assert(n==16)
    local factory=compiler.load(fs.readFile("src/Walk096.luau"),{environment={CFrame=rb.CFrame},injectGlobals=true})()
    local walk,stride,pace,start,turn=factory({
        PrimaryPart=shy.PrimaryPart,
        FindFirstChild=function(_,key) return shy:FindFirstChild(key,true) end,
        GetScale=function() return 1 end,
    })
    local leg=shy:FindFirstChild("Thigh.L",true)
    assert(stride==1.6 and pace==1.6)
    walk(0) local first=leg.Transform
    walk(.7) assert(leg.Transform~=first)
    walk(3.2) assert(leg.Transform==first)
    walk(start) local planted=leg.Transform
    turn(start,.27,math.pi,6)
    assert(leg.Transform~=planted)
    print("PASS: SCP-096 slot, bones, stride, loop and turn")
end
