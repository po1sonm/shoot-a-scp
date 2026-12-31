-- All cup instances are views of one profile order. Never accept a tool or effect from a remote.
local R=game:GetService("ReplicatedStorage")
local cfg=require(R.DrinkConfig)
local rng=Random.new()
local transition=require(script.Parent.DrinkOrder)(require(R.Catalog),cfg,function(a,b) return rng:NextInteger(a,b) end)
local machine=workspace.Patrol.SCP294
local remote=R.Drink294
local stations={unlock=machine.Access,buy=machine.Button,take=machine.Tray}
local function now() return workspace:GetServerTimeNow() end
return function(G,saving,save,state)
    local sessions={}
    local function valid(pl,s)
        return sessions[pl]==s and G.profiles[pl.UserId]==s.profile
    end
    local refresh
    local function commit(pl,s,op,rev,dist,orderId)
        local id=pl.UserId
        if not valid(pl,s) or s.pending or saving[id] then return false,"Дождитесь сохранения" end
        local p=s.profile
        local ok,reason=transition(p,op,rev,now(),dist,orderId)
        if not ok then return false,reason end
        s.pending=true
        if s.tool and op=="consume" then s.tool:Destroy() s.tool=nil end
        -- Acquire the shared profile lock before yielding. On ambiguous storage failures
        -- keep the same revision and retry its snapshot, never redraw or charge again.
        while not save(id,p,false) do
            if not valid(pl,s) then return true end
            remote:FireClient(pl,nil,"Сохранение заказа")
            task.wait(6)
            if not valid(pl,s) then return true end
        end
        s.pending=false
        if valid(pl,s) then
            state(pl)
            refresh(pl,s)
        end
        return true
    end
    local function drink(pl,s,tool,order)
        local char=pl.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local p=s.profile
        local function equipped()
            return valid(pl,s) and s.tool==tool and hum and hum.Health>0 and pl.Character==char
                and tool.Parent==char and not p.hand and not G.training[pl.UserId] and not G.focus[pl.UserId]
        end
        if s.sipping or not equipped() then return end
        s.sipping=true
        local cancelled=false
        local stop=tool.Unequipped:Connect(function() cancelled=true end)
        local start=now()
        local arm=char:FindFirstChild("RightUpperArm")
        local hand=char:FindFirstChild("RightHand")
        local head=char:FindFirstChild("Head")
        local ik,target
        if arm and hand and head then
            target=Instance.new("Attachment")
            target.Position=Vector3.new(.23,-.27,-.88)
            target.Parent=head
            ik=Instance.new("IKControl")
            ik.Name="CupLift"
            ik.Type=Enum.IKControlType.Position
            ik.ChainRoot=arm ik.EndEffector=hand ik.Target=target
            ik.SmoothTime=.06 ik.Weight=0 ik.Parent=hum
        end
        local grip=tool.Grip
        tool:SetAttribute("SipStart",start)
        while not cancelled and equipped() and now()-start<cfg.sip do
            local t=(now()-start)/cfg.sip
            local lift=math.clamp(math.min(t*3,(1-t)*4),0,1)
            if ik then ik.Weight=lift end
            tool.Grip=grip*CFrame.Angles(-.86*lift,0,0)
            task.wait(.04)
        end
        if ik then ik:Destroy() target:Destroy() end
        tool.Grip=grip
        stop:Disconnect()
        tool:SetAttribute("SipStart",nil)
        if not cancelled and equipped() and now()-start>=cfg.sip then
            local ok,msg=commit(pl,s,"consume",p.coffee.revision,0,order.id)
            if not ok then remote:FireClient(pl,nil,msg) end
        end
        s.sipping=false
    end
    refresh=function(pl,s)
        if not valid(pl,s) or s.pending then return end
        local d=s.profile.coffee or {revision=0}
        remote:FireClient(pl,d)
        local order=d.order
        if not order or not order.held then return end
        local backpack=pl:FindFirstChildOfClass("Backpack")
        if not backpack or not pl.Character then return end
        if s.tool and (s.tool.Parent==pl.Character or s.tool.Parent==backpack) then return end
        if s.tool then s.tool:Destroy() end
        local v=cfg.items[order.item]
        local tool=Instance.new("Tool")
        tool.Name="SCP-294 • "..v.label.." ×"..cfg.multiplier
        tool.ToolTip=tool.Name.." • "..cfg.duration.." с • Выпить"
        tool.CanBeDropped=false
        tool:SetAttribute("CupOwner",pl.UserId)
        local handle=R.DrinkCups[v.model]:Clone()
        handle.Name="Handle"
        handle.Massless=true
        handle.Anchored=false
        handle.CanCollide=false handle.CanTouch=false handle.CanQuery=false
        handle.Parent=tool
        -- Cup meshes have their rim and liquid on local +Y; preserve that axis at rest.
        tool.Grip=CFrame.new(0,-.12,.28)
        s.tool=tool
        tool.Equipped:Connect(function()
            if tool.Parent~=pl.Character or s.profile.hand or G.training[pl.UserId] then
                tool.Parent=backpack
            end
        end)
        tool.AncestryChanged:Connect(function()
            if tool.Parent and tool.Parent~=pl.Character and tool.Parent~=backpack then
                tool:Destroy()
                task.defer(refresh,pl,s)
            end
        end)
        tool.Parent=backpack
    end
    local function join(pl,p)
        local s={profile=p,last=0}
        sessions[pl]=s
        pl.CharacterAdded:Connect(function(char)
            pl:WaitForChild("Backpack",10)
            if pl.Character==char then refresh(pl,s) end
        end)
        pl.ChildAdded:Connect(function(o)
            if o:IsA("Backpack") then task.defer(refresh,pl,s) end
        end)
        refresh(pl,s)
    end
    game.Players.PlayerRemoving:Connect(function(pl)
        local s=sessions[pl]
        sessions[pl]=nil
        if s and s.tool then s.tool:Destroy() end
    end)
    remote.OnServerEvent:Connect(function(pl,op,revision)
        local s=sessions[pl]
        if not s or not valid(pl,s) or now()-s.last<.25 then return end
        s.last=now()
        if op=="sync" then refresh(pl,s) return end
        if op=="sip" then
            local d=s.profile.coffee
            if s.tool and d and d.order and d.order.held and revision==d.revision then
                drink(pl,s,s.tool,d.order)
            end
            return
        end
        local part=stations[op]
        if not part or type(revision)~="number" or s.sipping then return end
        local char=pl.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health<=0 or s.profile.hand or G.training[pl.UserId] or G.focus[pl.UserId] then return end
        if root.Position.Z<machine.Cabinet.Position.Z then return end
        local ok,msg=commit(pl,s,op,revision,(root.Position-part.Position).Magnitude)
        if not ok and valid(pl,s) then remote:FireClient(pl,nil,msg) refresh(pl,s) end
    end)
    -- These two operations are not registered in stations or accepted from Drink294.
    -- Only AdminService can reach this adapter after its allowlist and confirmation.
    local function adminDrink(pl,op)
        local s=sessions[pl]
        if op~="drinkReset" and op~="drinkClear" then return false,"Неверная команда" end
        if not s or not valid(pl,s) or s.sipping or s.pending or saving[pl.UserId]
            or G.pending[pl.UserId] or G.focus[pl.UserId] or G.training[pl.UserId] then
            return false,"Завершите текущее действие"
        end
        local d=s.profile.coffee
        if not d or not d.unlocked then return false,"Автомат не разблокирован" end
        local ok,msg=commit(pl,s,op,d.revision,0)
        if ok then return true,if op=="drinkReset" then "Таймер SCP-294 сброшен" else "Эффект напитка снят" end
        return false,msg
    end
    local function adminStatus(pl)
        local s=sessions[pl]
        if not s or not valid(pl,s) then return nil end
        local d=s.profile.coffee or {}
        return {unlocked=d.unlocked==true,nextAt=d.nextAt or 0,effect=d.effect,expires=d.expires or 0,
            order=d.order~=nil,held=d.order and d.order.held==true or false,
            pending=s.pending or s.sipping or saving[pl.UserId]==true}
    end
    return join,adminDrink,adminStatus
end
