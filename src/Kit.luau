local R=game:GetService("ReplicatedStorage")
local assets=game:GetService("AssetService")
local tween=game:GetService("TweenService")
local H=Color3.fromHex
local K={}
local cache={}
local function sprite(name,size,buf)
    local img=assets:CreateEditableImage({Size=Vector2.new(size,size)})
    img:WritePixelsBuffer(Vector2.zero,img.Size,buf)
    cache[name]=img
end
local ok,err=pcall(function()
    for name,encoded in require(R:WaitForChild("Atlas")) do
        local packed=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(encoded))
        local out=buffer.create(72*72*4)
        for i=0,buffer.len(packed)-1 do
            local byte=buffer.readu8(packed,i)
            buffer.writeu8(out,i*2,math.floor(byte/16)*17)
            buffer.writeu8(out,i*2+1,(byte%16)*17)
        end
        sprite(name,72,out)
    end
    local pixels=buffer.create(24*24*4)
    for y=6,18 do for x=6,18 do
        local color=if y==18 or x==18 then 0x31000000 elseif y==6 or x==6 then 0x32ffffff else 0x10ffffff
        buffer.writeu32(pixels,(y*24+x)*4,color)
    end end
    sprite("Stud",24,pixels)
end)
if not ok then warn(err) end
function K.new(p,kind,x,y,w,h)
    local b=Instance.new(kind)
    b.Size=UDim2.fromOffset(w,h) b.Position=UDim2.fromOffset(x,y)
    b.BackgroundTransparency=1 b.BorderSizePixel=0 b.Parent=p
    return b
end
function K.round(b,r)
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,r)
end
function K.line(b,n,col)
    local s=Instance.new("UIStroke")
    s.Color=H(col or "100B15") s.Thickness=n s.Parent=b
    return s
end
function K.icon(p,name,x,y,d)
    local b=K.new(p,"ImageLabel",x,y,d,d)
    b.Name=name
    if cache[name] then b.ImageContent=Content.fromObject(cache[name]) end
    return b
end
function K.label(p,x,y,w,h,txt,size,c,left)
    local b=K.new(p,"TextLabel",x,y,w,h)
    b.Font=Enum.Font.GothamBlack
    b.TextColor3=H(c or "FFFFFF") b.Text=tostring(txt)
    b.TextScaled=true
    local constraint=Instance.new("UITextSizeConstraint",b)
    local function scale()
        local v=workspace.CurrentCamera.ViewportSize
        constraint.MaxTextSize=math.round(size*math.clamp(math.min(v.X/1270,v.Y/780),.55,1.85)*1.13)
    end
    scale()
    b:GetPropertyChangedSignal("AbsoluteSize"):Connect(scale)
    if left then b.TextXAlignment=Enum.TextXAlignment.Left end
    K.line(b,math.clamp(size*.115,1.7,5.5))
    return b
end
function K.panel(p,x,y,w,h,c,c2,r,edge,plain)
    local b=K.new(p,"Frame",x,y,w,h)
    b.BackgroundTransparency=0 b.BackgroundColor3=Color3.new(1,1,1)
    K.round(b,r or 14)
    if edge~=false then K.line(b,edge and 2 or 3,edge or nil) end
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(H(c),H(c2 or c)) g.Rotation=90 g.Parent=b
    if not plain and cache.Stud then
        local pat=K.icon(b,"Stud",0,0,w)
        pat.Size=UDim2.fromScale(1,1)
        pat.ScaleType=Enum.ScaleType.Tile pat.TileSize=UDim2.fromOffset(23,23)
        pat.ImageTransparency=.56 K.round(pat,r or 14)
    end
    return b
end
function K.hit(b,fn)
    local t=K.new(b,"TextButton",0,0,0,0)
    t.Text="" t.Size=UDim2.fromScale(1,1) t.ZIndex=5
    t.Activated:Connect(fn)
    t.MouseEnter:Connect(function() t.BackgroundColor3=Color3.new(1,1,1) t.BackgroundTransparency=.86 end)
    t.MouseLeave:Connect(function() t.BackgroundTransparency=1 end)
    K.round(t,13)
    return t
end
K.colors={lime={"C1FF58","31EA18"},red={"FF9365","FF192B"},gold={"FFF970","FF920F"},blue={"77F3FF","1683FF"},gray={"A4A3B3","626070"},purple={"EE87FF","8822EB"}}
function K.button(p,x,y,w,h,c,title,fn,size)
    local a=K.colors[c]
    local b=K.panel(p,x,y,w,h,a[1],a[2],math.min(14,h*.28))
    b.Name=title
    local shine=K.panel(b,7,4,w-14,4,"FFFFFF",nil,3,false,true)
    shine.BackgroundTransparency=.55
    K.label(b,4,1,w-8,h-2,title,size or 24)
    K.hit(b,fn)
    return b
end
function K.preview(p,model,x,y,w,h,hidden)
    local v=K.new(p,"ViewportFrame",x,y,w,h)
    local cam=Instance.new("Camera")
    cam.FieldOfView=28 cam.Parent=v v.CurrentCamera=cam
    v.Ambient=Color3.fromRGB(196,199,207) v.LightColor=Color3.new(1,1,1)
    v.LightDirection=Vector3.new(-.45,-.8,.65)
    model.Parent=v
    local cf,sz=model:GetBoundingBox()
    if model:GetAttribute("WalkRig")=="SCP-682" then
        cam.CFrame=require(R.Reptile).previewCamera(model:GetPivot(),model:GetScale(),w/h,cam.FieldOfView)
    else
        local d=math.max(sz.Y*1.14,(sz.X+.45*sz.Z)*h/w)*2.63
        cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(.57,.34,-1).Unit*d,cf.Position)
    end
    if hidden then v.ImageColor3=Color3.new(0,0,0) end
    return v
end
function K.window(parent,w,h,title,red,close,closeKey)
    local b=K.panel(parent,-w/2,-h/2,w,h,"201E26","11111B",22,nil,true)
    b.Name="Window"
    local bar=K.panel(b,0,0,w,78,red and "FF8566" or "6CD8FF",red and "D53231" or "237BEC",20)
    for _,x in {100,157,w-260,w-191} do
        local shine=K.panel(bar,x,4,37,69,"FFFFFF",nil,0,false,true)
        shine.BackgroundTransparency=.87 shine.Rotation=25
    end
    K.label(bar,25,1,w-113,73,title,42,nil,true)
    K.button(bar,w-68,10,56,56,"red",closeKey and "× E" or "×",close,closeKey and 24 or 46)
    local s=Instance.new("UIScale",b) s.Scale=.93
    tween:Create(s,TweenInfo.new(.17,Enum.EasingStyle.Back),{Scale=1}):Play()
    return b
end
return K
