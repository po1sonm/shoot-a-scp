-- Exercise the actual client transport with an event loop and no Roblox process.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local compiler=require("@lune/luau")
local T=require("../src/CaptureTiming")
local function signal()
    local list={}
    return {
        Connect=function(_,fn)
            local h={active=true,fn=fn}
            function h:Disconnect() self.active=false end
            table.insert(list,h)
            return h
        end,
        send=function(_,...)
            for _,h in list do if h.active then h.fn(...) end end
        end,
    }
end
local died,removed,changed,input,render=signal(),signal(),signal(),signal(),signal()
local human={Health=100,MoveDirection=rb.Vector3.zero,Died=died}
local actor={FindFirstChildOfClass=function() return human end,FindFirstChild=function()end}
local player={Character=actor,CharacterRemoving=removed,AncestryChanged=signal()}
local svc={LocalPlayer=player,MouseIconEnabled=false,RenderStepped=render,InputBegan=input}
function svc:GetService() return self end
function svc:BindActionAtPriority() assert(not self.locked) self.locked=true end
function svc:UnbindAction() self.locked=false end
function svc:Create() return {Play=function()end} end
function svc:PreloadAsync() end
function svc:AddItem() end
local gui={Parent={},Destroying=signal(),Enabled=true}
local voices,disposed={},0
local function new(kind)
    local o={ClassName=kind,IsLoaded=true,TimePosition=0,TimeLength=30}
    function o:Clone()
        local s=new(kind)
        s.SoundId=self.SoundId
        return s
    end
    function o:Destroy()
        if self.ClassName=="ScreenGui" then disposed+=1 end
        self.Parent=nil
    end
    function o:IsA(k) return k==kind end
    function o:GetChildren()return {} end
    function o:Play()
        self.IsPlaying=true
        voices[self.Name]=(voices[self.Name] or 0)+1
    end
    function o:Stop() self.IsPlaying=false end
    return o
end
local modules={CaptureTiming=T}
local actions={GetEnumItems=function()return {}end}
local env={require=function(v)return v end,script={Parent=modules},game=svc,
    workspace={CurrentCamera={},GetPropertyChangedSignal=function()return changed end},
    Instance={new=new},Enum={EasingStyle=rb.Enum.EasingStyle,KeyCode=rb.Enum.KeyCode,PlayerActions=actions,
        ZIndexBehavior=rb.Enum.ZIndexBehavior},TweenInfo={new=function()return {}end},
    NumberRange=rb.NumberRange,task={spawn=function(f)f()end}}
local function load(k)
    return compiler.load(fs.readFile("src/"..k..".luau"),{environment=env,injectGlobals=true})()
end
local Audio=load("CaptureAudio")
local bed=new("Sound")
bed.Name="fixture"
bed.IsLoaded=false
local track=Audio.track(bed)
assert(not track(0) and not track(.13))
bed.IsLoaded=true
assert(not track(.18) and not bed.IsPlaying)
track=Audio.track(bed)
assert(track(0))
bed.TimePosition=.06
assert(track(.06) and not track(.26) and not bed.IsPlaying and not track(.3))
track=Audio.track(bed)
assert(track(0))
bed:Stop()
assert(not track(.1))
local ready=Audio.prepare(gui)
local short=ready.shutter
short.TimeLength=.024
Audio.play(gui,"shutter",1,1,ready)
assert(voices.shutter==1 and not short.IsPlaying and not short.Parent)
voices={}
modules.CaptureAudio=Audio
local releases,closed=0,0
modules.CaptureRig=function(session)
    session:add(function() releases+=1 end)
    return function()return {}end
end
modules.CaptureUI=function()return function()end end
local D=load("Develop")(gui,{},{})
local function done()closed+=1 end
local function show(id)
    D.show({tier=1,dice={3},id=id},nil,1,done)
    assert(svc.locked and svc.MouseIconEnabled)
end
local function skip()input:send({KeyCode=rb.Enum.KeyCode.E},false)end
for id=1,2 do
    show(id)
    render:send(1.44)
    render:send(.26) -- crosses the shutter by 200 ms
    render:send(0)
    assert(voices.shutter==id)
    skip()
    render:send(.02)
    assert(not svc.locked and not voices.hit and voices.shutter==id)
    skip()
    assert(closed==id and not svc.MouseIconEnabled)
end
show(3)
died:send()
removed:send()
show(4)
show(5)
changed:send()
show(6)
D.cancel()
render:send(5)
D.cancel()
assert(closed==6 and releases==6 and disposed==6 and not svc.locked and not svc.MouseIconEnabled)
assert(voices.shutter==2 and not voices.hit)
print("PASS: late master, stalled master, early stop, unseekable voice, delayed shutter, skip, death, replacement, camera change and cleanup")
