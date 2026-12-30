-- No remotes or RNG here. Each accumulator belongs to one validated Game.focus.
return function(C,cfg)
    local Q={}
    local function unit(x) return math.clamp(x,0,1) end
    local function falloff(x)
        x=unit(x)
        return 1-x*x*(3-2*x)
    end
    local function points(x)
        assert(type(x)=="number" and x>=0 and x<=100,"invalid component")
        return math.round(x)
    end
    function Q.result(composition,focus,distance)
        local w=cfg.weights
        local c,f,d=points(composition),points(focus),points(distance)
        local score=math.round(w.composition*c+w.focus*f+w.distance*d)
        -- Cap the displayed score as well, so a failed S cannot outrank a genuine S.
        for _,row in cfg.ranks do
            if math.min(c,f,d)<row[3] then score=math.min(score,row[1]-1) end
            if score>=row[1] then
                return {composition=c,focus=f,distance=d,score=score,rank=row[2]}
            end
        end
        error("Missing base rank")
    end
    function Q.viewTime(now,ping)
        return now-math.clamp(ping+cfg.renderLag,0,cfg.maxRewind)
    end
    function Q.distance(p,zone,range)
        local band=cfg.zones[zone]
        local lens=cfg.lens[p.cam] or 0
        local accessible=math.clamp((C.range(p)-C.zones[zone][2])/C.length,0,1)
        local low=band[1]+lens*.35
        local high=band[2]+lens+accessible*10
        return 100*falloff(math.max(0,(low-range)/band[3],(range-high)/band[4]))
    end

    -- Project the oriented visible core/mesh onto the view plane. Distances
    -- are ratios, so viewport DPI, aspect and input device do not enter the score.
    local tangent=2*math.tan(math.rad(cfg.fov)*.5)
    local function extent(cf,size,axis)
        local v=cf:VectorToObjectSpace(axis)
        return .5*(math.abs(v.X)*size.X+math.abs(v.Y)*size.Y+math.abs(v.Z)*size.Z)
    end
    function Q.measure(part,delta,d,doctor)
        -- delta is the same body point accepted by checkSample (including
        -- SCP-096's vertical segment). For 049 give the torso similar latitude.
        local up=part.CFrame.UpVector
        if doctor then
            local normal=up-d*d:Dot(up)
            local h=part.Size.Y*.34
            delta+=up*math.clamp(-delta:Dot(normal)/math.max(normal:Dot(normal),.001),-h,h)
        end
        local right=d:Cross(up).Unit
        local vertical=right:Cross(d)
        local depth=delta:Dot(d)
        local limit=math.max(.01,math.min(7,C.radius*depth)*tangent)
        local x,y=delta:Dot(right),delta:Dot(vertical)
        local function radius(axis)
            return math.clamp(extent(part.CFrame,part.Size,axis)*cfg.bodyScale,
                limit*cfg.reticleFloor,limit)
        end
        local a,b=x/radius(right),y/radius(vertical)
        local error=math.sqrt(a*a+b*b)
        local composition=falloff((error-cfg.centreGrace)/(1-cfg.centreGrace))
        return x/limit,y/limit,composition
    end

    function Q.observe(attempt,now,x,y,composition,visible)
        local q=attempt.quality
        if not q then
            q={time=0,area=0,tracking=0}
            attempt.quality=q
        end
        local radius=math.sqrt(x*x+y*y)
        local accuracy=falloff((radius-cfg.aimGrace)/cfg.focusRadius)
        if not visible then composition,accuracy=0,0 end
        if q.last then
            local dt=now-q.last
            if dt>0 then
                -- Integrate in real seconds. A slow frame or short focus has
                -- fewer samples, never fewer points just for that reason.
                local drift=math.sqrt((x-q.x)^2+(y-q.y)^2)
                local smooth=falloff((drift-cfg.smoothGrace-dt*cfg.smoothPerSecond)/cfg.driftBand)
                local coverage=1-cfg.gapWeight*math.max(0,dt-cfg.sampleGap)/dt
                q.time+=dt
                q.area+=dt*(composition+q.composition)*.5
                q.tracking+=dt*(accuracy+q.accuracy)*.5*coverage*(1-cfg.stability*(1-smooth))
            end
        end
        q.x,q.y,q.last,q.composition,q.accuracy=x,y,now,composition,accuracy
    end
    -- Consume once, after the existing server transaction awards this item.
    function Q.finish(p,f,item,range,visible)
        local q=f and f.quality
        if not q or not item or q.time<=0 or p.hand~=item.id or p.bag[#p.bag]~=item or item.quality then return end
        f.quality=nil
        local weight=cfg.finalWeight
        local composition=unit((1-weight)*q.area/q.time+weight*q.composition)
        local focus=unit(q.tracking/q.time)
        local distance=Q.distance(p,C.species[item.kind].zone,range)
        local result=if visible then Q.result(composition*100,focus*100,distance) else Q.result(0,0,0)
        item.quality=result
        item.photoMultiplier=C.photoBonus(result)
        local key=tostring(item.kind)
        local best=p.bestShots[key]
        local improved=visible and (not best or result.score>best.score)
        if improved then p.bestShots[key]=table.clone(result) end
        -- Future research credit can consume this one server result. No currency here.
        return improved
    end
    return Q
end
