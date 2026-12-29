-- Run in Edit mode on a disposable copy. The probes exist only during the test.
local service=game:GetService("StudioTestService")
local s=game.ServerScriptService.Server
local client=game.StarterPlayer.StarterPlayerScripts.Photo
local old=s.Source
local start=assert(old:find("local seconds=0",1,true))
local serverProbe=[=[
task.spawn(function()
    local st=game:GetService("StudioTestService")
    if st:GetTestArgs()~="PhotoRace" then return end

    local link=Instance.new("RemoteEvent")
    link.Name="RaceProbe"
    local joined,sent={},{}
    link.OnServerEvent:Connect(function(pl,op)
        if op=="ready" then joined[pl]=true elseif op=="sent" then sent[pl]=true end
    end)
    link.Parent=R
    local function count(t)
        local n=0
        for _ in t do n+=1 end
        return n
    end
    local part="joining"
    task.delay(120,function()
        local data={}
        for _,pl in Players:GetPlayers() do
            table.insert(data,("%d:%s:%s:%s"):format(pl.UserId,tostring(pl.Character~=nil),tostring(pl.Character and pl.Character:FindFirstChild("Camera")~=nil),tostring(joined[pl]==true)))
        end
        st:EndTest(("timeout %s joined=%d profiles=%d sent=%d %s"):format(part,count(joined),count(G.profiles),count(sent),table.concat(data,",")))
    end)
    repeat task.wait(.25) until count(joined)==6 and count(G.profiles)==6
    part="setup"
    for pl in joined do
        local p=G.profiles[pl.UserId]
        assert(world.Pens["Pen"..p.seat].Stock)
        pl.Character:PivotTo(CFrame.new((p.seat-3.5)*6,12,4))
    end
    task.wait(5)
    part="race"
    local id
    repeat
        task.wait(.1)
        for key,t in G.live do
            if t.depth==81 and t.expires-workspace:GetServerTimeNow()>7 then id=key break end
        end
    until id
    local began,complete={},{}
    local peak=0
    event.OnServerEvent:Connect(function(pl,op,target)
        if target~=id then return end
        if op=="begin" then began[pl]=true elseif op=="finish" then complete[pl]=true end
        peak=math.max(peak,count(G.focus))
    end)
    link:FireAllClients(id,workspace:GetServerTimeNow()+1)
    local deadline=os.clock()+18
    repeat task.wait(.25) until count(sent)==6 or os.clock()>deadline
    part="delivery"
    local awards,hands,atHome=0,0,0
    local untilDelivery=os.clock()+12
    repeat
        task.wait(.25)
        awards,hands,atHome=0,0,0
        for pl in joined do
            local p=G.profiles[pl.UserId]
            awards+=#p.bag
            local held=pl.Character:FindFirstChild("HeldSCP")
            if held and held:GetAttribute("Item")==p.hand then
                hands+=1
                local point=world.Pens["Pen"..p.seat].Pad.Position+Vector3.new(0,3.7,-23)
                if (pl.Character:GetPivot().Position-point).Magnitude<3 and #p.pen==0 and C.income(p)==0 then atHome+=1 end
            end
        end
    until atHome>0 or os.clock()>untilDelivery
    st:EndTest(("players=%d seats=%d began=%d peak=%d finished=%d sent=%d awards=%d held=%d home=%d"):format(count(joined),count(G.seats),count(began),peak,count(complete),count(sent),awards,hands,atHome))
end)
]=]
local clientProbe=[=[
task.spawn(function()
    local pl=game.Players.LocalPlayer
    local R=game:GetService("ReplicatedStorage")
    local link=R:WaitForChild("RaceProbe")
    local function send(...) R.Action:FireServer(...) end
    link.OnClientEvent:Connect(function(id,at)
        local m=workspace.Patrol.Targets:WaitForChild(tostring(id),3)
        local eye=Vector3.new(0,14,6)
        local last=m and m.PrimaryPart and (m.PrimaryPart.Position-eye).Unit
        repeat task.wait() until workspace:GetServerTimeNow()>=at
        for j=0,10 do
            if m and m.Parent and m.PrimaryPart then last=(m.PrimaryPart.Position-eye).Unit end
            if not last then return end
            send(if j==0 then "begin" elseif j==10 then "finish" else "hold",id,{origin=eye,direction=last,token=21})
            repeat task.wait() until workspace:GetServerTimeNow()>=at+(j+1)*.129
        end
        link:FireServer("sent")
    end)
    repeat task.wait(.25) until pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
    task.wait(2)
    link:FireServer("ready")
end)
]=]
s.Source=old:sub(1,start-1)..serverProbe..old:sub(start)
local tester=Instance.new("LocalScript")
tester.Name="PhotoRace"
tester.Source=clientProbe
tester.Parent=client.Parent
task.spawn(function()
    local ok,result=pcall(function() return service:ExecuteMultiplayerTestAsync(6,"PhotoRace") end)
    s.Source=old
    tester:Destroy()
    print("PhotoRace",ok,result)
end)
return "PhotoRace started"
