-- A single orthographic exposure printed onto the +Z face of the local
-- laminate. Pixels have no world depth. Never parent a rig to the photo.
local codec=game:GetService("EncodingService")
local assets=game:GetService("AssetService")
local side=224
local function decode(kind)
    local strips=require(if kind<=8 then script.Parent.NegativesA else script.Parent.NegativesB)
    local data=codec:Base64Decode(buffer.fromstring(strips[kind]))
    local pixels=codec:DecompressBuffer(data,Enum.CompressionAlgorithm.Zstd)
    assert(buffer.len(pixels)==side*side*4,"Invalid emulsion")
    return pixels
end

-- When editable images are disabled or their device budget is exhausted,
-- paint contiguous runs of the same plate on the same physical surface.
local function contactSheet(surface,pixels)
    local n=48
    local function sample(x,y)
        if x>=n then return -1 end
        local p=(math.floor((y+.5)*side/n)*side+math.floor((x+.5)*side/n))*4
        if buffer.readu8(pixels,p+3)<96 then return -1 end
        return bit32.band(buffer.readu32(pixels,p),0x00F0F0F0)
    end
    for y=0,n-1 do
        local left=0
        while left<n do
            local c=sample(left,y)
            local right=left+1
            while right<n and sample(right,y)==c do right+=1 end
            if c>=0 then
                local bar=Instance.new("Frame")
                bar.Position=UDim2.fromOffset(left*10,y*10)
                bar.Size=UDim2.fromOffset((right-left)*10,10)
                bar.BackgroundColor3=Color3.fromRGB(bit32.band(c,255)+7,bit32.extract(c,8,8)+7,bit32.rshift(c,16)+7)
                bar.BorderSizePixel=0
                bar.Parent=surface
            end
            left=right
        end
    end
end
return function(parent,session,kind)
    local pixels=decode(kind)
    local plane=Instance.new("Part")
    plane.Name="LatentImage"
    plane.Anchored=true
    plane.Transparency=1
    plane.CanCollide=false
    plane.CanQuery=false
    plane.CanTouch=false
    plane.CastShadow=false
    plane.Parent=parent
    local surface=Instance.new("SurfaceGui")
    surface.Name="ContactPrint"
    surface.Face=Enum.NormalId.Back
    surface.AlwaysOnTop=false
    surface.LightInfluence=.32
    surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    surface.CanvasSize=Vector2.new(480,480)
    surface.Enabled=false
    surface.Parent=plane
    local photo=Instance.new("ImageLabel")
    photo.BackgroundTransparency=1
    photo.Size=UDim2.fromScale(1,1)
    local editable
    local ok=pcall(function()
        editable=assert(assets:CreateEditableImage({Size=Vector2.new(side,side)}))
        editable:WritePixelsBuffer(Vector2.zero,editable.Size,pixels)
        photo.ImageContent=Content.fromObject(editable)
        photo.Parent=surface
    end)
    if ok then
        session:add(function() editable:Destroy() end)
    else
        if editable then editable:Destroy() end
        photo:Destroy()
        contactSheet(surface,pixels)
    end
    local dark=Color3.fromHex("6076A8")
    return function(world,p)
        local k=p.size3
        plane.Size=Vector3.new(2.96*k,2.96*k,.012)
        plane.CFrame=world*CFrame.new(0,.424*k,.185*k)
        local exposure=math.clamp((p.fold-.53)*2.13,0,1)
        surface.Enabled=exposure>(ok and .01 or .59)
        if ok then
            photo.ImageTransparency=1-exposure*(.55+.45*p.drop)
            photo.ImageColor3=dark:Lerp(Color3.new(1,1,1),.37+.63*p.drop)
        end
    end
end
