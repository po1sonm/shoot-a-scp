-- Reserve non-intersecting paths, replicate a leg only when the plan changes.
local R=game.ReplicatedStorage
local P=require(R.Pen)
local http=game:GetService("HttpService")
local small=require(R.WalkSmall)
local walks={[4]=small,[5]=small,[6]=require(R.Walk049),[13]=require(R.Walk096)}
local random=Random.new()
local function roll() return random:NextNumber() end
return function(C,G,A,tag)
    local S={}
    local plots={}
    local function publish(b,route)
        b.route=route
        b.tx,b.tz=route.tx,route.tz
        b.ready=route.at+route.turn+route.duration+.45+roll()*1.8
        b.model:SetAttribute("PenRoute",http:JSONEncode(route))
    end
    local function snapshot(plot,now)
        for _,b in plot.items do
            b.x,b.z,b.yaw,b.phase=P.sample(b.route,now)
        end
    end
    local function attach(plot,v,now)
        local pad,items=plot.pad,plot.items
        local model=A.creature(v.kind,v.mut)
        local r,foot,height,wallR=P.fit(model,v)
        local pos=P.restore(v.position,r,pad.Size.X,pad.Size.Z,items,wallR)
        if not pos then model:Destroy() return false end
        v.position=pos v.slot=nil
        local b={r=r,wallR=wallR,x=pos.x,z=pos.z,model=model,step=.55,speed=1.05*1.2}
        local phase=0
        local factory=model:FindFirstChild("PenWalk")
        local bind=if factory and factory:IsA("ModuleScript") then require(factory)
            elseif v.kind==C.reptile then require(R.Reptile).bind else walks[v.kind]
        if bind then
            local sample,step,speed,offset=bind(model)
            if sample then
                b.step=step b.rig=true phase=offset
                if v.kind==C.reptile then b.quadruped=true end
                b.speed=speed*(v.kind==13 and 1.25 or 1.2)
            end
        end
        items[v.id]=b
        local origin=pad.CFrame*CFrame.new(0,pad.Size.Y/2+foot,0)
        local yaw=if b.quadruped then (if b.x<0 then -math.pi/2 else math.pi/2) else 0
        model:PivotTo(origin*CFrame.new(b.x,0,b.z)*CFrame.Angles(0,yaw,0))
        model:SetAttribute("PenOrigin",origin)
        model:SetAttribute("PetId",v.id)
        model:SetAttribute("Radius",r)
        publish(b,P.rest(b.x,b.z,yaw,phase,now))
        local caption=tag(model.PrimaryPart,C.species[v.kind].name.." • "..C.rarity[C.species[v.kind].rarity][1].."\n+"..C.rateText(C.rate10(v)/10).."/с")
        caption.TextSize=14
        caption.TextColor3=Color3.fromHex(C.rarity[C.species[v.kind].rarity][2])
        caption.Parent.MaxDistance=28
        caption.Parent.StudsOffset=Vector3.new(0,height*.6+.5,0)
        model.Parent=plot.stock
        return true
    end
    function S.refresh(p,pad,stock)
        local plot=plots[p] or {items={},pad=pad,stock=stock}
        plots[p]=plot
        local now=workspace:GetServerTimeNow()
        snapshot(plot,now)
        local keep={}
        for _,v in p.pen do keep[v.id]=true end
        for id,b in plot.items do
            if not keep[id] then b.model:Destroy() plot.items[id]=nil end
        end
        for i=#p.pen,1,-1 do
            local v=p.pen[i]
            if not plot.items[v.id] and not attach(plot,v,now) then
                table.remove(p.pen,i) v.position=nil v.slot=nil table.insert(p.bag,v)
            end
        end
    end
    function S.clear(p) plots[p]=nil end
    function S.place(uid,p,id,request,root)
        local plot=plots[p]
        if not plot or type(request)~="table" or request.seat~=p.seat
            or request.revision~=p.penRevision or p.hand~=id or type(id)~="number" then
            return false,"Проверь свой загон и SCP в руках"
        end
        for key in request do
            if key~="seat" and key~="revision" then return false,"Неверное действие" end
        end
        local pad=plot.pad
        if not P.contains(pad.CFrame:PointToObjectSpace(root.Position),pad.Size) then
            return false,"Войди в свой загон"
        end
        local cap=C.pens[p.capacity][1]
        if #p.pen>=cap then return false,"Загон заполнен: "..cap.."/"..cap end
        local v=C.carried(p)
        if not v or plot.items[id] then return false,"Проверь SCP в руках" end
        local people={}
        for _,pl in game.Players:GetPlayers() do
            local hrp=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local pos=pad.CFrame:PointToObjectSpace(hrp.Position)
                table.insert(people,{x=pos.X,z=pos.Z,r=math.max(2.3,hrp.Size.X)})
            end
        end
        local model=A.creature(v.kind,v.mut)
        local r,_,_,wallR=P.fit(model,v)
        model:Destroy()
        local now=workspace:GetServerTimeNow()
        snapshot(plot,now)
        local point=P.pick(pad.Size.X,pad.Size.Z,r,plot.items,people,roll,wallR)
        if not point and v.kind==C.reptile then
            point=P.reptileSpot(pad.Size.X,pad.Size.Z,r,plot.items,people,wallR)
        end
        if not point then return false,"Нет свободной точки. Сделай шаг и повтори" end
        point.revision=request.revision
        local ok,msg=G.place(uid,p.seat,id,point,true,{w=pad.Size.X,h=pad.Size.Z,r=r,wallR=wallR,others=plot.items})
        if not ok then return false,msg end
        for _,other in plot.items do
            if P.blocked(point.x,point.z,r,other) then
                publish(other,P.rest(other.x,other.z,other.yaw,other.phase,now))
            end
        end
        return true,msg
    end
    function S.update(now)
        for _,plot in plots do
            snapshot(plot,now)
            for _,b in plot.items do
                if b.ready>now then continue end
                local route=P.plan(b,plot.items,plot.pad.Size.X,plot.pad.Size.Z,now,roll)
                if route then publish(b,route) else b.ready=now+.35+roll() end
            end
        end
    end
    return S
end
