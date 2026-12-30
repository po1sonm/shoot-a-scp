-- Pure camera-shop geometry and pointer state; the server remains the purchase authority.
local Strip={}
Strip.width=1000
Strip.cardWidth=235
Strip.pitch=248

function Strip.revealed(p,i)
    -- Only details/equip/purchase are gated; every catalog slot is displayed.
    return p.owned[tostring(i)]==true or p.owned[tostring(i-1)]==true
end

function Strip.new(count,initial,width)
    width=width or Strip.width
    local cards=if count>0 then Strip.cardWidth+(count-1)*Strip.pitch else 0
    local content=math.max(width,cards+12)
    local max=content-width
    local offset=math.clamp(initial,0,max)
    local s={content=content,firstX=(content-cards)/2,max=max,offset=offset,target=offset}
    function s:wheel(delta)
        if self.press then return false end
        self.target=math.clamp(self.target-delta*Strip.pitch,0,self.max)
        return true
    end
    function s:begin(x,y,scale)
        if self.press then return false end
        self.target=self.offset
        self.press={x=x,y=y,scale=math.max(.01,scale),offset=self.offset,dragged=false}
        return true
    end
    function s:move(x,y)
        local g=self.press
        if not g then return end
        local dx,dy=x-g.x,y-g.y
        -- Remember the drag even if the pointer later returns to its starting point.
        if dx*dx+dy*dy>=64 then g.dragged=true end
        if g.dragged then
            self.offset=math.clamp(g.offset-dx/g.scale,0,self.max)
            self.target=self.offset
        end
    end
    function s:finish(x,y)
        if not self.press then return false end
        self:move(x,y)
        local click=not self.press.dragged
        self.press=nil
        return click
    end
    function s:cancel()
        self.press=nil
        self.target=self.offset
    end
    function s:step(dt)
        local delta=self.target-self.offset
        if math.abs(delta)<.25 then self.offset=self.target
        else self.offset=math.clamp(self.offset+delta*(1-math.exp(-20*dt)),0,self.max) end
        return self.offset
    end
    return s
end

return Strip
