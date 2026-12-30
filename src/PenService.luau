-- Reserve non-intersecting paths, replicate a leg only when the plan changes.
local R=game.ReplicatedStorage
local P=require(R.Pen)
local http=game:GetService("HttpService")
local walks={[6]=require(R.Walk049),[13]=require(R.Walk096)}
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
        local r,foot,height=P.fit(model,v)
        local pos=P.restore(v.position,r,pad.Size.X,pad.Size.Z,items)
        if not pos then model:Destroy() return false end
        v.position=pos v.slot=nil
        local b={r=r,x=pos.x,z=pos.z,model=model,step=.55,speed=1.05*1.2}
        local phase=0
        local factory=model:FindFirstChild("PenWalk")
        local bind=if factory and factory:IsA("ModuleScript") then require(factory) else walks[v.kind]
        if bind then
            local sample,step,speed,offset=bind(model)
            if sample then
                b.step=step b.rig=true phase=offset
                b.speed=speed*(v.kind==13 and 1.25 or 1.2)
            end
        end
        items[v.id]=b
        local origin=pad.CFrame*CFrame.new(0,pad.Size.Y/2+foot,0)
        model:PivotTo(origin*CFrame.new(b.x,0,b.z))
        model:SetAttribute("PenOrigin",origin)
        model:SetAttribute("PetId",v.id)
        model:SetAttribute("Radius",r)
        publish(b,P.rest(b.x,b.z,0,phase,now))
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
    function S.place(uid,p,id,point,root)
        local plot=plots[p]
        if not plot or type(point)~="table" or point.seat~=p.seat or type(id)~="number" or id%1~=0
            or point.revision~=p.penRevision then return false,"Проверь свой загон" end
        local pad=plot.pad
        local pos=pad.CFrame:PointToObjectSpace(root.Position)
        -- Reach includes the return spot after a photograph and both entrance signs.
        if math.abs(pos.X)>pad.Size.X/2+.5 or pos.Z< -24.5 or pos.Z>pad.Size.Z/2+.5 or math.abs(pos.Y)>9 then
            return false,"Подойди к своему загону"
        end
        local b=plot.items[id]
        local r
        if b and point.move==true then r=b.r
        elseif not b and p.hand==id and not point.move then
            local v=C.carried(p)
            if not v then return false,"Нет SCP в руках" end
            local m=A.creature(v.kind,v.mut)
            r=P.fit(m,v) m:Destroy()
        else return false,"Проверь выбранного SCP" end
        local now=workspace:GetServerTimeNow()
        snapshot(plot,now)
        local ok,msg=G.place(uid,p.seat,id,point,true,{w=pad.Size.X,h=pad.Size.Z,r=r,others=plot.items})
        if not ok then return false,msg end
        -- A currently free point may cross a future route. Stop only that route,
        -- at the sampled position, and let its owner pick another path.
        for _,other in plot.items do
            if other==b then
                other.x,other.z=point.x,point.z
                other.model:PivotTo(other.model:GetAttribute("PenOrigin")*CFrame.new(point.x,0,point.z)*CFrame.Angles(0,other.yaw,0))
            end
            if other==b or P.blocked(point.x,point.z,r,other) then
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
