local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local place=require("@lune/process").args[1] or "SCPPhoto_Stage1.rbxl"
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
assert(scripts==21,tostring(scripts))
assert(#world.Pens:GetChildren()==6)
assert(world.Landscape.Zone1 and world.Landscape.Zone2 and not world.Landscape:FindFirstChild("Zone3"))
assert(world.Landscape.Launch.CFrame.Position.Y>7)
assert(dm.ServerScriptService.Lease and dm.ReplicatedStorage.Staff)
for _,k in {world.Market,world.Kiosk} do
    local roofs=0
    for _,v in k:GetChildren() do
        if v.Name=="Awning" then roofs+=1 assert(v.CanCollide) end
        if v.Name=="BackWall" or v.Name=="SideWall" then assert(v.CanCollide) end
    end
    assert(roofs==9)
end
print("Verified",scripts,"embedded sources, six pens, two zones, no QA probes")


-- Exercise the exact server owner-plate factory/update code using Lune Roblox instances.
-- Does not simulate Studio rendering: tween requests are recorded.
local C=require("../src/Catalog")
local compiler=require("@lune/luau")
local src=fs.readFile("src/Server.server.luau")
local first=assert(src:find("-- Pen owner plates use",1,true))
local last=assert(src:find("-- End pen owner plates.",first,true))
local tweens={}; local plays,cancels=0,0
local tweenService={}
function tweenService:Create(instance,info,goal)
    local t={instance=instance,info=info,goal=goal}
    function t:Play() plays+=1 end
    function t:Cancel() cancels+=1 end
    table.insert(tweens,t)
    return t
end
local f=compiler.load(src:sub(first,last-1).."\nreturn {make=ownerTag,update=updateOwnerTag}",{environment={
    C=C,Instance={new=function(class,parent) local v=rb.Instance.new(class) if parent then v.Parent=parent end return v end},UDim2=rb.UDim2,UDim=rb.UDim,Vector3=rb.Vector3,
    Color3=rb.Color3,ColorSequence=rb.ColorSequence,Enum=rb.Enum,
    TweenInfo={new=function(seconds,style,direction) return {seconds=seconds,style=style,direction=direction} end},
    game={GetService=function(_,service) assert(service=="TweenService") return tweenService end}
},injectGlobals=true})()
local marker=rb.Instance.new("Part")
marker.Name="Owner"
local plate=f.make(marker)
assert(plate.board.Parent==marker and plate.board.Name=="PenOwnerPlate")
assert(plate.board.Size==rb.UDim2.fromOffset(228,86) and plate.board.StudsOffset==rb.Vector3.new(0,2,0))
assert(plate.board.MaxDistance==90 and plate.board.LightInfluence==0)
assert(plate.owner.Name=="OwnerName" and plate.amount.Name=="IncomeAmount" and plate.caption.Name=="IncomeCaption")
assert(plate.owner.TextScaled and plate.amount.TextScaled)
assert(plate.owner:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize==23)
assert(plate.amount:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize==24)
f.update(plate,nil,nil)
assert(plate.owner.Text=="Свободно" and plate.amount.Text=="Доступен" and plate.caption.Text=="СТАТУС" and plays==0)
local name="Example_Name_1234567"
f.update(plate,name,0)
assert(plate.owner.Text==name and plate.amount.Text=="+$0/с" and plate.caption.Text=="ДОХОД" and plays==0)
f.update(plate,name,30)
assert(plate.amount.Text=="+$30/с" and plays==2 and #tweens==2)
assert(tweens[1].goal.TextColor3==rb.Color3.fromHex("B8FF65") and tweens[2].goal.Color==rb.Color3.fromHex("68D9F5"))
assert(tweens[1].info.seconds==.48 and tweens[2].info.seconds==.48)
f.update(plate,name,30)
assert(plays==2 and cancels==0,"unchanged income must not animate")
f.update(plate,name,1234567)
assert(plate.amount.Text=="+"..C.money(1234567).."/с" and plays==4 and cancels==2)
f.update(plate,nil,nil)
assert(plate.owner.Text=="Свободно" and plate.amount.Text=="Доступен" and plays==4 and cancels==4)
f.update(plate,"Other owner",99)
assert(plate.owner.Text=="Other owner" and plate.amount.Text=="+$99/с" and plays==4)
assert(src:find("updateOwnerTag(owners[pen.Name],pl.DisplayName,C.income(p))",1,true),"real garden path must update plate")
assert(src:find("updateOwnerTag(owners[pen.Name],nil,nil)",1,true),"player leaving must clear plate")
print("PASS: owner plate uses the existing anchor, two scaled rows and live name/income; pulse only on income change; empty/next owner reset.")
