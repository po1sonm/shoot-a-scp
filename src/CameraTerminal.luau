local TweenService=game:GetService("TweenService")
local ContextActionService=game:GetService("ContextActionService")
local GuiService=game:GetService("GuiService")
local Terminal={}
Terminal.__index=Terminal

local function color(hex) return Color3.fromHex(hex) end
local function rect(parent,class,x,y,w,h)
    local object=Instance.new(class)
    object.Position=UDim2.fromOffset(x,y)
    object.Size=UDim2.fromOffset(w,h)
    object.BackgroundTransparency=1
    object.BorderSizePixel=0
    object.Parent=parent
    return object
end

function Terminal.panel(parent,x,y,w,h,fill)
    local frame=rect(parent,"Frame",x,y,w,h)
    frame.BackgroundColor3=color(fill or "182426")
    frame.BackgroundTransparency=0
    return frame
end

function Terminal.card(frame)
    frame.BackgroundTransparency=.62
    local stroke=Instance.new("UIStroke")
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    stroke.Color=color("536D6D")
    stroke.Transparency=.34
    stroke.Thickness=1
    stroke.Parent=frame
end

function Terminal.label(parent,x,y,w,h,text,size,tint,left)
    local label=rect(parent,"TextLabel",x,y,w,h)
    label.Text=text label.TextSize=size label.TextWrapped=true
    label.TextColor3=color(tint or "BDDEDA")
    label.Font=Enum.Font.Code
    if left then label.TextXAlignment=Enum.TextXAlignment.Left end
    return label
end

function Terminal.button(parent,x,y,w,h,kind,title,fn,size)
    local button=rect(parent,"TextButton",x,y,w,h)
    button.AutoButtonColor=kind~="gray"
    button.BackgroundTransparency=0
    button.BackgroundColor3=color(kind=="gray" and "253437" or kind=="blue" and "24494B" or "285551")
    button.TextColor3=color(kind=="gray" and "9AAEAD" or "E4FCF8")
    button.Font=Enum.Font.Code button.TextSize=size button.Text=title
    button.TextWrapped=true
    button.Activated:Connect(fn)
    return button
end

local function overlay(gui,tint)
    local root=Terminal.panel(gui,0,0,0,0,tint)
    root.Size=UDim2.fromScale(1,1)
    root.Active=true
    return root
end

local function scanlines(parent,count,tint)
    for i=1,count do
        local line=Terminal.panel(parent,0,0,0,1,tint)
        line.Position=UDim2.fromScale(0,i/(count+1))
        line.Size=UDim2.new(1,0,0,1)
        line.BackgroundTransparency=.8
    end
end

-- Alpha mask from the project's original SCP insignia.
local LOGO_MASK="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"

local function insignia()
    local resolution=128
    local pixels=buffer.create(resolution*resolution*4)
    local runs=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(LOGO_MASK))
    local pixel=0
    for i=0,buffer.len(runs)-1 do
        local packed=buffer.readu8(runs,i)
        local rgba=0xFFFFFF+bit32.rshift(packed,4)*17*0x1000000
        local count=bit32.band(packed,15)+1
        for _=1,count do
            buffer.writeu32(pixels,pixel*4,rgba)
            pixel+=1
        end
    end
    local image=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(resolution,resolution)})
    if not image then return end
    image:WritePixelsBuffer(Vector2.zero,Vector2.new(resolution,resolution),pixels)
    return image
end

-- One local mask shared by the six static chamber signs.
local signImage
function Terminal.signContent()
    if not signImage then signImage=insignia() end
    return signImage and Content.fromObject(signImage)
end
local function watermark(parent,diameter,compact)
    local image=insignia()
    if not image then return end
    parent.Destroying:Once(function() image:Destroy() end)
    local content=Content.fromObject(image)
    local function mark(holder,x,y)
        local label=rect(holder,"ImageLabel",x,y,diameter,diameter)
        label.ImageContent=content
        label.ImageColor3=color("91C8BF")
        label.ImageTransparency=.73
        return label
    end

    local holder=rect(parent,"Frame",0,0,diameter,diameter)
    holder.Name="SCPWatermark"
    holder.AnchorPoint=Vector2.new(.5,.5)
    holder.Position=UDim2.fromScale(.5,.495)
    mark(holder,0,0)
    if compact then return end

    local slice=Terminal.panel(holder,0,0,diameter,12,"10191B")
    slice.Name="SignalSlice"
    slice.ZIndex=2
    slice.ClipsDescendants=true
    slice.Visible=false
    slice.BackgroundTransparency=.22
    local echo=mark(slice,0,0)
    return function(random)
        slice.Visible=random~=nil
        if not random then return end
        local y=random:NextInteger(math.floor(diameter*.24),math.floor(diameter*.73))
        slice.Position=UDim2.fromOffset(0,y)
        echo.Position=UDim2.fromOffset(random:NextInteger(4,11),-y)
    end
end

local function mountBackdrop(screen,width,animate)
    local viewport=workspace.CurrentCamera.ViewportSize
    local compact=width<600 or viewport.X<900 or GuiService.ViewportDisplaySize==Enum.DisplaySize.Small
    local layer=rect(screen,"Frame",0,0,0,0)
    layer.Name="MonitorBackdrop"
    layer.Size=UDim2.fromScale(1,1)
    layer.ClipsDescendants=true
    local ok,distort=pcall(watermark,layer,math.min(470,width-40),compact)
    if not ok then
        warn("Camera terminal watermark unavailable",distort)
        distort=nil
    end
    scanlines(layer,compact and 26 or 46,"42645F")
    local rng=Random.new()
    local noise={}
    for i=1,compact and 9 or 22 do
        local fleck=Terminal.panel(layer,0,0,rng:NextInteger(1,4),1,"839E98")
        fleck.BackgroundTransparency=.76
        noise[i]=fleck
    end

    local sparks={}
    for i=1,compact and 1 or 3 do
        local line=Terminal.panel(layer,0,0,0,1,"7EA9A2")
        line.Name="SignalInterference"
        line.Size=UDim2.new(.20,0,0,1)
        line.BackgroundTransparency=.79
        line.Visible=false
        sparks[i]=line
    end

    local function scatter()
        for _,fleck in ipairs(noise) do
            fleck.Position=UDim2.fromScale(rng:NextNumber(),rng:NextNumber())
        end
    end
    scatter()
    local function showInterference(on)
        for i,line in ipairs(sparks) do
            if on then
                local y=on+(i-1)*.008
                line.Position=UDim2.fromScale(rng:NextNumber(.06,.68),y)
                line.Size=UDim2.new(rng:NextNumber(.12,.32),0,0,i==1 and 2 or 1)
            end
            line.Visible=on~=nil
        end
        if distort then distort(on and rng or nil) end
    end

    local worker
    local function stop()
        if worker then task.cancel(worker) worker=nil end
    end
    local function refreshMotion()
        stop()
        showInterference()
        if not animate or GuiService.ReducedMotionEnabled then return end
        worker=task.defer(function()
            local nextBurst=os.clock()+rng:NextNumber(2.5,4.0)
            while true do
                task.wait(compact and .43 or .2)
                scatter()
                if os.clock()>=nextBurst then
                    showInterference(rng:NextNumber(.16,.76))
                    task.wait(.095)
                    showInterference()
                    nextBurst=os.clock()+rng:NextNumber(4.5,8)
                end
            end
        end)
    end
    local preference=GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refreshMotion)
    layer.Destroying:Once(function()
        stop()
        preference:Disconnect()
    end)
    refreshMotion()
end

function Terminal.new(player,close,option)
    local gui=Instance.new("ScreenGui")
    gui.Name="CameraTerminal" gui.IgnoreGuiInset=true gui.ResetOnSpawn=false
    gui.DisplayOrder=20 gui.Enabled=false
    gui.Parent=player:WaitForChild("PlayerGui")
    local self=setmetatable({player=player,gui=gui,close=close,option=option},Terminal)
    player.CharacterRemoving:Connect(function() if self.session then close() end end)
    return self
end

function Terminal:stop()
    local session=self.session
    if not session then return end
    self.session=nil
    ContextActionService:UnbindAction("CloseCameraTerminal")
    ContextActionService:UnbindAction("SkipCameraTerminal")
    if session.death then session.death:Disconnect() end
    if session.tween then session.tween:Cancel() end
    if session.fade then session.fade:Cancel() end
    if session.boot then session.boot:Destroy() end
    if session.intro then session.intro:Destroy() end
    if session.cover then session.cover:Destroy() end
    if session.root then session.root:Destroy() end
    self.gui.Enabled=false
    if session.camera==workspace.CurrentCamera then
        local camera=session.camera
        camera.CFrame=session.cframe camera.Focus=session.focus
        camera.FieldOfView=session.fov
        if session.subject and session.subject.Parent then camera.CameraSubject=session.subject end
        camera.CameraType=session.cameraType
    end
    if session.controls then session.controls:Enable() end
    GuiService.SelectedObject=nil
end

function Terminal:start(screen,mount,chamber)
    local camera=workspace.CurrentCamera
    local character=self.player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local session={camera=camera,cframe=camera.CFrame,focus=camera.Focus,fov=camera.FieldOfView,
        cameraType=camera.CameraType,subject=camera.CameraSubject}
    session.chamber=chamber
    self.session=session
    self.gui.Name=chamber and "ContainmentDisplay" or "CameraTerminal"
    self.gui.Enabled=true
    if humanoid then session.death=humanoid.Died:Connect(self.close) end
    local playerModule=self.player.PlayerScripts:FindFirstChild("PlayerModule")
    if playerModule then
        session.controls=require(playerModule):GetControls()
        if self.session~=session then return end
        session.controls:Disable()
    end
    local function reveal()
        if self.session~=session or session.revealed then return end
        session.revealed=true
        ContextActionService:UnbindAction("SkipCameraTerminal")
        if session.tween then session.tween:Cancel() end
        if session.intro then session.intro:Destroy() session.intro=nil end
        if session.boot then session.boot:Destroy() session.boot=nil end
        mount()
        if session.animate then
            local cover=overlay(self.gui,"092124")
            cover.ZIndex=10
            session.cover=cover
            session.fade=TweenService:Create(cover,TweenInfo.new(.24),{BackgroundTransparency=1})
            session.fade.Completed:Once(function() cover:Destroy() end)
            session.fade:Play()
        end
    end
    ContextActionService:BindAction("CloseCameraTerminal",function(_,state)
        if state==Enum.UserInputState.Begin then self.close() end
        return Enum.ContextActionResult.Sink
    end,false,Enum.KeyCode.Backspace,Enum.KeyCode.ButtonB)
    camera.CameraType=Enum.CameraType.Scriptable
    session.animate=screen and not GuiService.ReducedMotionEnabled and self.option("shake")
    if not session.animate then reveal() return end
    ContextActionService:BindAction("SkipCameraTerminal",function(_,state)
        if state==Enum.UserInputState.Begin then reveal() end
        return Enum.ContextActionResult.Sink
    end,false,Enum.KeyCode.Space,Enum.KeyCode.Return,Enum.KeyCode.ButtonA)
    local intro=overlay(self.gui,"10191B")
    intro.BackgroundTransparency=1
    session.intro=intro
    local cancel=Terminal.button(intro,0,0,128,44,"gray","Закрыть [E]",self.close,18)
    cancel.AnchorPoint=Vector2.new(1,1) cancel.Position=UDim2.new(1,-18,1,-24)
    local skip=Terminal.button(intro,0,0,148,44,"blue","Пропустить",reveal,18)
    skip.AnchorPoint=Vector2.new(1,1) skip.Position=UDim2.new(1,-158,1,-24)
    local surface=Instance.new("SurfaceGui")
    surface.Name="CameraTerminalBoot" surface.Adornee=screen
    surface.Face=Enum.NormalId.Front surface.CanvasSize=Vector2.new(480,300)
    surface.LightInfluence=0 surface.Brightness=1.5
    surface.Parent=self.player.PlayerGui
    session.boot=surface
    local background=overlay(surface,"071B1C")
    scanlines(background,24,"52918E")
    local status=Terminal.label(background,34,94,410,83,(chamber and "БЛОК 0"..chamber or "CAM-01").."\nИНИЦИАЛИЗАЦИЯ",32,"A5DDD7",true)
    local line=Terminal.panel(background,36,202,0,4,"76C7BE")
    TweenService:Create(line,TweenInfo.new(.72),{Size=UDim2.fromOffset(406,4)}):Play()
    local aspect=math.max(.45,camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y))
    local fov=42
    local distance=math.max(screen.Size.Y,screen.Size.X/aspect)*.54/math.tan(math.rad(fov/2))
    local cf=screen.CFrame
    local target=CFrame.lookAt(cf.Position+cf.LookVector*distance,cf.Position,cf.UpVector)
    -- Avoid crossing the kiosk walls if the player's current camera is behind the screen.
    if (camera.CFrame.Position-cf.Position):Dot(cf.LookVector)<1 then
        camera.CFrame=CFrame.lookAt(cf.Position+cf.LookVector*8,cf.Position,cf.UpVector)
    end
    session.tween=TweenService:Create(camera,TweenInfo.new(.88,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
        {CFrame=target,Focus=cf,FieldOfView=fov})
    session.tween:Play()
    task.delay(.75,function()
        if self.session==session and not session.revealed then status.Text=chamber and "БЛОК 0"..chamber.."\nДОСТУП ОТКРЫТ" or "CAM-01\nКАТАЛОГ ГОТОВ" end
    end)
    task.delay(1.02,reveal)
end

function Terminal:notify(message)
    local session=self.session
    session.message=message
    local stamp={}
    session.noticeStamp=stamp
    if session.status then session.status.Text=message end
    task.delay(3,function()
        if self.session~=session or session.noticeStamp~=stamp then return end
        session.message=nil
        if session.status then session.status.Text="" end
    end)
end

function Terminal:width()
    local viewport=workspace.CurrentCamera.ViewportSize
    return viewport.X < viewport.Y*.95 and 510 or 1020
end

function Terminal:window(close,width)
    local session=self.session
    if session.root then session.root:Destroy() end
    local root=overlay(self.gui,"10191B")
    session.root=root
    local screen=Terminal.panel(root,0,0,width,594,"131E21")
    screen.AnchorPoint=Vector2.new(.5,.5) screen.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",screen)
    local function layout()
        local size=root.AbsoluteSize
        scale.Scale=math.max(.1,math.min((size.X-18)/width,(size.Y-78)/594,1.4))
    end
    layout() root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    mountBackdrop(screen,width,self.option("flash"))
    local content=rect(screen,"Frame",0,0,width,594)
    content.Name="CatalogContent"
    content.ZIndex=2
    Terminal.label(content,22,10,480,26,(session.chamber and "БЛОК 0"..session.chamber or "CAM-01").."   /   ФОНД SCP",17,"78B4AF",true)
    Terminal.label(content,22,40,width-205,39,session.chamber and "КАМЕРА СОДЕРЖАНИЯ" or "КАТАЛОГ КАМЕР",31,"CCEBE7",true)
    Terminal.button(content,width-184,24,168,49,"blue","Закрыть [E]",close,21)
    Terminal.panel(content,14,86,width-28,2,"4D8884")
    session.status=Terminal.label(content,20,559,width-40,32,session.message or "",19,"ABDCD3",true)
    return content
end

return Terminal
