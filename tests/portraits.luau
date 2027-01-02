-- Decode each shipped negative with Lune and drive the exact PrintPhotos path
-- with an editable image budget of one or zero. No engine or network.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local serde=require("@lune/serde")
local C=require("../src/Catalog")
local T={NegativesA=require("../src/NegativesA"),NegativesB=require("../src/NegativesB")}
local svc,created,exhausted={},{},false
function svc:GetService()return self end
function svc:CreateEditableImage(opts)
    if exhausted then return nil end
    local im={Size=opts.Size}
    function im:WritePixelsBuffer(at,size,data)
        assert(size.X==224 and size.Y==224 and at==rb.Vector2.zero)
        self.content=data
    end
    function im:Destroy() self.destroyed=true end
    return im
end
function svc:Base64Decode(b)
    local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local dict={}
    for i=1,64 do dict[string.byte(alphabet,i)]=i-1 end
    local a=buffer.create(math.floor(buffer.len(b)*.75))
    local bits,n,w=0,0,0
    for i=0,buffer.len(b)-1 do
        local v=dict[buffer.readu8(b,i)]
        if not v then break end
        bits,n=bits*64+v,n+6
        if n>=8 then
            n-=8
            buffer.writeu8(a,w,bit32.rshift(bits,n))
            w+=1
            bits=bits%2^n
        end
    end
    return buffer.fromstring(buffer.readstring(a,0,w))
end
local seen={}
function svc:DecompressBuffer(b,codec)
    assert(codec=="zstd")
    local raw=serde.decompress("zstd",buffer.tostring(b))
    local a=buffer.fromstring(raw)
    assert(buffer.len(a)==224^2*4)
    local used=0
    for i=0,224*224-1 do
        if buffer.readu8(a,4*i+3)>140 then
            used+=1
            local x,y=i%224,math.floor(i/224)
            assert(x>1 and x<222 and y>1 and y<222,"touches crop")
        end
    end
    assert(used>1600)
    seen[raw]=true
    return a
end
local function create(kind)
    local o={kind=kind}
    function o:Destroy() self.destroyed=true end
    table.insert(created,o)
    return o
end
local env={script={Parent=T},require=function(x)return x end,game=svc,Instance={new=create},
    Enum={NormalId=rb.Enum.NormalId,CompressionAlgorithm={Zstd="zstd"},SurfaceGuiSizingMode={FixedSize=1}},
    Content={fromObject=function(x)return x end},Vector2=rb.Vector2,Vector3=rb.Vector3,CFrame=rb.CFrame,
    Color3=rb.Color3,UDim2=rb.UDim2}
local printPhoto=luau.load(fs.readFile("src/PrintPhotos.luau"),{environment=env,injectGlobals=true})()
for id,_ in C.species do
    for _,noImages in {false,true} do
        created={} exhausted=noImages
        local cleanup={}
        local f=printPhoto({}, {add=function(_,fn)table.insert(cleanup,fn)end},id)
        local pose=rb.CFrame.new(0,13,-13)*rb.CFrame.Angles(.2,.3,.4)
        f(pose,{size3=1,fold=0,drop=0})
        assert(not created[2].Enabled)
        f(pose,{size3=2,fold=1,drop=1})
        local plate,surface,image=unpack(created,1,3)
        assert(plate.Anchored and not plate.CanCollide and not plate.CanTouch and not plate.CanQuery)
        assert(surface.Enabled and not surface.AlwaysOnTop and surface.Parent==plate)
        assert(math.abs(pose:ToObjectSpace(plate.CFrame).Z-.37)<.001 and plate.Size.X==plate.Size.Y)
        if noImages then
            assert(image.destroyed and #created>5 and not next(cleanup))
        else
            assert(image.ImageContent.content and image.ImageTransparency==0)
            cleanup[1]()
            assert(image.ImageContent.destroyed)
        end
    end
end
local n=0
for _ in seen do n+=1 end
assert(n==#C.species)
print("PASS",n,"unique 224px portraits, alpha margins, local print, fallback and release")
