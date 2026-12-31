-- Offline, no renderer or Roblox session. Count the actual bursts and cleanup,
-- including seeks that jump across the two impacts.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local T=require("../src/CaptureTiming")
local made={}
local function create(class)
    local p={ClassName=class}
    function p:Destroy() self.removed=true self.Parent=nil end
    function p:Emit(n)
        assert(n>0 and not self.Enabled and self.Rate==0)
        assert(self.Parent.Parent and self.Parent.Anchored and not self.Parent.CanCollide)
        assert(not self.Parent.CanQuery and not self.Parent.CanTouch)
        self.count=n
    end
    table.insert(made,p)
    return p
end
local modules={CaptureTiming=T}
local env={Instance={new=create},script={Parent=modules},require=function(m)return m end}
for _,k in {"Vector2","Vector3","CFrame","Color3","Enum","NumberRange","NumberSequence","NumberSequenceKeypoint","ColorSequence"} do
    env[k]=rb[k]
end
local G=compiler.load(fs.readFile("src/GoldenFrame.luau"),{environment=env,injectGlobals=true})()
local duration=T.gold.length
for i=1,6 do
    local c=T.timeline({tier=i,dice={i}})
    assert((c.gold==true)==(i==5))
    if i==6 then
        assert(c.silver and not c.optical.gold and c.reveal==844/30)
    elseif i==5 then
        local rank,u=T.phase(c,c.reveal)
        assert(rank==5 and u==1,"gold must land exactly on the certified stop")
        assert(math.abs(c.reveal-c.start[5]-duration)<.00001)
    end
end
local function run(step,skip,custom)
    made={}
    G.atlasId=custom and 1 or 0 -- branch-only fixture, no network access
    local fx=G.emitters({},rb.CFrame.new(5,2,-5),{flash=not custom})
    for j=0,skip or 172,step do
        fx({age=j/30})
        local n=#made
        fx({age=j/30})
        assert(n==#made,"duplicate burst")
    end
    local count=#made
    fx({age=duration+.16})
    assert(#made==count)
    local parts,sheets=0,0
    for _,v in ipairs(made) do
        if v.ClassName=="Part" then
            assert(v.removed)
            parts+=1
        else
            assert(v.count and v.Parent.removed)
            if v.FlipbookLayout then sheets+=1 end
        end
    end
    if skip==nil then assert(parts==51 and sheets==(custom and 6 or 0),tostring(parts)) end
    if skip==40 then assert(count==0) end
end
run(1,nil,false)
run(3,nil,true)
for _,f in {40,60,78,109,124,159} do run(1,f,false) end
print("PASS: terminal gold only, optical isolation, 51 one-shot emitters, optional sheet, skips and cleanup")
