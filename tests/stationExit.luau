local fs=require('@lune/fs')
local luau=require('@lune/luau')
local src=fs.readFile('src/Photo.client.luau')
local first=assert(src:find('-- Station menu shortcut:',1,true))
local last=assert(src:find('-- End station menu shortcut.',first,true))
local code=src:sub(first,last-1)
local callback,focusLost,focused,closed
local Enum={KeyCode={E='E'},UserInputState={Begin='Begin',End='End',Cancel='Cancel',Change='Change'},ContextActionResult={Pass='Pass',Sink='Sink'}}
local input={GetFocusedTextBox=function() return focused end,WindowFocusReleased={Connect=function(_,f) focusLost=f end}}
local actions={BindActionAtPriority=function(_,name,f,touch,priority,key)
    assert(name=='CloseStationMenu' and not touch and priority>3000 and key=='E') callback=f
end}
local game={GetService=function(_,service) return if service=='UserInputService' then input else actions end}
local test=luau.load('local page\nlocal function close() closeMock(); page=nil end\n'..code..'\nreturn function(v) page=v end,function() return stationExitHeld end', {environment={game=game,Enum=Enum,closeMock=function() closed+=1 end},injectGlobals=true})
local page,held=test()
closed=0
assert(callback(nil,'Begin')=='Pass' and not held())
-- Opening press must not close a newly mounted menu when it is released.
page('Камеры') assert(callback(nil,'End')=='Pass' and closed==0)
for _,name in {'Камеры','Загон','Манекен','Следопыт'} do
    page(name) local prev=closed
    assert(callback(nil,'Begin')=='Sink' and held() and closed==prev+1,name)
    assert(callback(nil,'Begin')=='Sink' and held() and closed==prev+1,'repeat')
    assert(callback(nil,'Change')=='Sink' and held(),'hold')
    assert(callback(nil,'End')=='Sink' and not held(),'release')
end
for _,name in {'Альбом','Награды','Досье SCP','Задание'} do page(name) assert(callback(nil,'Begin')=='Pass') end
page('Камеры') focused=true assert(callback(nil,'Begin')=='Pass' and not held()) focused=false
assert(callback(nil,'Begin')=='Sink' and held()) focusLost() assert(not held())
page('Загон') assert(callback(nil,'Begin')=='Sink') assert(callback(nil,'Cancel')=='Sink' and not held())
assert(src:find('or (stationExitHeld and stationExitPages[name])',1,true))
assert(src:find('function() return stationExitHeld end)',1,true))
assert(fs.readFile('src/Carry.luau'):find('or (stationExitHeld and stationExitHeld())',1,true))
print('PASS: E closes only four station menus, ignores opening press and focused text, sinks hold/repeat/release, and resets on cancellation/focus loss')
