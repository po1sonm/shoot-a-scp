local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local C=require("../src/Catalog")
local Strip=require("../src/CameraStrip")
local checks=0
local function check(x,msg) assert(x,msg) checks+=1 end
local function eq(x,y,msg) check(math.abs(x-y)<.01,msg or (tostring(x).." != "..tostring(y))) end
local p={owned={["1"]=true},cash=100,cam=1}
for i=1,10 do
    check(Strip.revealed(p,i)==(i<=2),"starter reveal "..i)
end
for highest=2,10 do
    p.owned[tostring(highest)]=true
    for i=1,10 do
        check(Strip.revealed(p,i)==(i<=highest+1),"chain reveal "..highest..":"..i)
    end
end
local small=Strip.new(2,500)
eq(small.max,0) eq(small.offset,0)
small:wheel(-1) eq(small.target,0)
local wide=Strip.new(10,10000)
eq(wide.offset,wide.max)
wide:wheel(1) eq(wide.target,wide.max-248)
wide:step(.05) check(wide.offset<wide.max and wide.offset>wide.target,"smooth intermediate")
for _=1,30 do wide:step(.05) end eq(wide.offset,wide.target)
local s=Strip.new(10,0)
s:wheel(-100) eq(s.target,s.max)
s:wheel(100) eq(s.target,0)
s:begin(100,50,.5)
check(not s:wheel(-1),"wheel ignored during drag")
s:move(40,50) eq(s.offset,120)
check(not s:finish(100,50),"drag returning to start cannot click")
eq(s.offset,0)
s:begin(100,50,2)
s:move(104,51) check(s:finish(104,51),"small pointer jitter is a click")
s:begin(100,50,1)
s:move(-10000,50) eq(s.offset,s.max)
check(not s:finish(-10000,50),"overscroll not a click")
s:begin(100,50,1) s:cancel()
check(not s:finish(100,50),"focus loss cancels click")
print("PASS: "..checks.." pure strip checks (visibility, bounds, smooth wheel, scale-correct drag, cancellation).")

-- Exercise the actual LocalScript shop handlers using controlled signals and UI stubs.
-- This tests event order and wiring, not Studio rendering or live device input.
local function signal()
    local fns={}
    return {Connect=function(_,fn)
        local link={connected=true}
        table.insert(fns,{fn=fn,link=link})
        function link:Disconnect() self.connected=false end
        return link
    end,fire=function(_, ...)
        for _,e in fns do if e.link.connected then e.fn(...) end end
    end}
end
local function obj(parent,x,y,w,h)
    local o={Parent=parent,Position={X=x,Y=y},AbsoluteSize={X=w,Y=h},Destroying=signal(),kids={},labels={}}
    if parent then table.insert(parent.kids,o) end
    return o
end
local function window()
    return obj(nil,0,0,1020,594)
end
local pos={X=300,Y=200,Z=0}
local inside=true
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
function input:GetMouseLocation() return pos end
function input:GetFocusedTextBox() return nil end
local step=signal()
local V={MouseButton1="MouseButton1",Touch="Touch",MouseMovement="MouseMovement",MouseWheel="MouseWheel",Gamepad1="Gamepad1"}
local playerGui={}; local currentViewport=nil
function playerGui:GetGuiObjectsAtPosition() return inside and {currentViewport} or {} end
local K={window=window,new=function(parent,kind,x,y,w,h)
    local o=obj(parent,x,y,w,h)
    if kind=="Frame" and h==410 and parent.Parent==nil then currentViewport=o end
    return o
end}
local function box(parent,x,y,w,h,color,gradient)
    local o=obj(parent,x,y,w,h)
    o.color=color o.gradient=gradient
    return o
end
local function label(parent,x,y,w,h,txt)
    table.insert(parent.labels,tostring(txt))
    local value={Text=tostring(txt),x=x,y=y,w=w,h=h}
    parent.labelStats=parent.labelStats or {}
    table.insert(parent.labelStats,value)
    return value
end
local function preview(parent,model) parent.preview=model end
local function icon(parent,name) parent.icon=name return {} end
local function button(parent,x,y,w,h,style,title,fn)
    local o=obj(parent,x,y,w,h)
    o.activate=fn o.title=title
    return o
end
local sent={}
local stage={owned={},serial=0,cash=C.capture.initial,cam=1}
for i=1,6 do stage.owned[tostring(i)]=true end
local env={
    K=K,Strip=Strip,C=C,A={camera=function(i) return i end},p=stage,gui={Parent=playerGui},
    label=label,preview=preview,icon=icon,button=button,box=box,
    center={},close=function() end,send=function(op,i) table.insert(sent,{op,i}) end,
    UDim2={fromOffset=function(x,y) return {X=x,Y=y} end},
    Color3={fromHex=function() return {Lerp=function() return {ToHex=function() return "123456" end} end} end},
    game={GetService=function(_,key) if key=="UserInputService" then return input end return {RenderStepped=step} end},
    Enum={UserInputType=V,UserInputState={Cancel="Cancel"}},
}
local src=fs.readFile("src/Photo.client.luau")
local first=assert(src:find("local cameraOffset=0",1,true))
local last=assert(src:find("local function index()",first,true))
local getShop,setTerminal=compiler.load(src:sub(first,last-1).."\nreturn shop,function(value) terminal=value end",{environment=env,injectGlobals=true})()
local function openShop()
    getShop()
    local viewport=currentViewport
    local frame=viewport.kids[1]
    return viewport,frame
end
local viewport,frame=openShop()
local function assertCards(cards,highest)
    check(#cards==#C.cameras,"all ten catalog slots always rendered")
    for j,card in cards do
        check(card.Name=="CameraCard"..j,"ordered card")
        if j<=highest+1 then
            check(card.preview==j and card.labels[1]==C.cameras[j][1],"unlocked camera details "..j)
            check(card.kids[1].activate~=nil,"unlocked card has native purchase/equip")
        else
            check(card.preview==nil,"locked slot makes no camera model")
            check(card.color=="45414F" and card.gradient=="211D2B","locked color is uniform")
            check(card.icon=="Camera","locked slot uses generic camera icon")
            check(table.concat(card.labels,"|")=="???|ЗАСЕКРЕЧЕНО|?|???|Открой предыдущую камеру","locked text is completely redacted")
            check(#card.kids==1 and not card.kids[1].activate and card.kids[1].labels[1]=="Закрыто","locked placeholder cannot activate")
        end
    end
end
assertCards(frame.kids,6)
local choice=frame.kids[2].kids[1].activate
eq(frame.Position.X,0)
pos={X=300,Y=200}
input.InputChanged:fire({UserInputType=V.MouseWheel,Position={X=300,Y=200,Z=-1}})
step:fire(.05)
check(frame.Position.X<0 and frame.Position.X>-248,"actual wheel wired")
local prior=frame.Position.X
for _=1,30 do step:fire(.05) end
eq(frame.Position.X,-248)
inside=false
input.InputChanged:fire({UserInputType=V.MouseWheel,Position={X=0,Y=0,Z=-1}})
for _=1,5 do step:fire(.05) end eq(frame.Position.X,-248,"outside wheel ignored")
inside=true
local function start(kind,x,y)
    pos={X=x,Y=y}
    local ev={UserInputType=kind,Position=pos}
    input.InputBegan:fire(ev)
    return ev
end
local function move(ev,x,y)
    pos={X=x,Y=y}
    if ev.UserInputType==V.Touch then ev.Position=pos input.InputChanged:fire(ev)
    else input.InputChanged:fire({UserInputType=V.MouseMovement,Position=pos}) end
end
local function finish(ev,x,y)
    pos={X=x,Y=y}
    ev.Position=pos
    input.InputEnded:fire(ev)
end
local ev=start(V.MouseButton1,300,200)
choice(ev)
check(#sent==0,"early Activated waits for release")
finish(ev,300,200)
check(#sent==1 and sent[1][1]=="camera" and sent[1][2]==2,"mouse click purchases/equips")
choice(ev) check(#sent==1,"one activation")
ev=start(V.MouseButton1,300,200) move(ev,200,200)
local dragged=frame.Position.X
choice(ev) finish(ev,200,200)
check(#sent==1 and dragged<-248,"drag moves but does not choose")
ev=start(V.MouseButton1,300,200) move(ev,400,200) move(ev,300,200)
finish(ev,300,200) choice(ev)
check(#sent==1,"late button activation after drag suppressed")
ev=start(V.Touch,300,200) move(ev,150,200) finish(ev,150,200) choice(ev)
check(#sent==1,"touch swipe does not buy")
ev=start(V.Touch,300,200) finish(ev,300,200) choice(ev)
check(#sent==2,"tap still equips")
ev=start(V.MouseButton1,300,200) choice(ev) input.WindowFocusReleased:fire() choice(ev)
check(#sent==2,"window focus loss suppresses pending choose")
choice({UserInputType=V.Gamepad1}) check(#sent==3,"gamepad activation preserved")
ev=start(V.MouseButton1,300,200) finish(ev,300,200)
check(#sent==3 and not frame.kids[8].kids[1].activate,"locked click cannot send")
local saved=frame.Position.X
viewport.Parent.Destroying:fire()
input.InputChanged:fire({UserInputType=V.MouseWheel,Position={Z=-1}}) step:fire(.05)
eq(frame.Position.X,saved,"no leaked scroll after destruction")
local _,reopened=openShop()
eq(reopened.Position.X,saved,"position persists after profile refresh/window rebuild")
stage.owned["7"]=true
currentViewport.Parent.Destroying:fire()
local _,unlocked=openShop()
assertCards(unlocked.kids,7)
eq(unlocked.Position.X,saved,"reveal preserves original slot/offset")
for i=2,7 do stage.owned[tostring(i)]=nil end
currentViewport.Parent.Destroying:fire()
local _,starter=openShop()
assertCards(starter.kids,1)
eq(starter.Position.X,saved,"all locked slots survive profile refresh")
check(not src:find("shopPage",1,true) and not src:find('{"Все","Открытые","Редкие"}',1,true),"obsolete buttons removed")
for z=1,#C.zones do
    local n=0 for _,species in C.species do if species.zone==z then n+=1 end end
    check(n==8,"eight SCPs for zone "..z)
end
check(src:find("if s.zone~=zone then continue end",1,true)~=nil,"index chooses current zone only")
check(src:find("seen and rarity(i)[1] or",1,true)~=nil,"index preserves hidden rarity for unknown SCP")
-- Exercise the new physical CRT path; the fallback alone would miss its early return.
-- Both real terminal widths must display comparison in the footer without covering status.
currentViewport.Parent.Destroying:fire()
local Theme={label=label,panel=box,button=button,card=function() end}
for _,width in {510,1020} do
    local terminal=setmetatable({
        session=true,
        width=function() return width end,
        window=function() return obj(nil,0,0,width,594) end,
    },Theme)
    setTerminal(terminal)
    local v,strip=openShop()
    check(v.AbsoluteSize.X==width-20,"physical CRT width")
    check(#strip.kids==10,"CRT retains scrolling and redacted slots")
    check(strip.kids[3].preview==nil and not strip.kids[3].kids[1].activate,"no secret camera asset or purchase")
    local foundName,foundStats=false,false
    for _,l in v.Parent.labelStats do
        if l.Text:find("Искра  →  Полярис",1,true) and l.Text:find("$1.2K",1,true) then foundName=true end
        if l.Text:find("Фокус",1,true) and l.Text:find("0.96",1,true) and l.Text:find("4%",1,true) then foundStats=true end
        check(l.x>=0 and l.x+l.w<=width and l.y+l.h<=559,"CRT footer bounds")
    end
    check(foundName and foundStats,"visible camera comparison in CRT")
    v.Parent.Destroying:fire()
end
print("PASS: "..checks.." cumulative checks, including redacted camera slots, actual shop callbacks, physical CRT comparison at 510/1020 widths, mouse/touch, reveal, rebuild and per-zone index.")
