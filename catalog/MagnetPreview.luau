local KitsunePreview = require(script.Parent.KitsunePreview)
local AvatarWearables = require(script.Parent.AvatarWearables)
local Magnet={}
-- Measured on the native Arcsteel preview after landing, with its idle animation active.
local mechHeight=35
Magnet.floorDistance=-1.58
Magnet.icon={icon="rbxassetid://78342233451690",iconRectOffset={305,305},iconRectSize={150,150}}
function Magnet.supports(item)
    return item and item.id=="1525"and item.skinId=="1538"and item.baseFruitId=="1516"
end
function Magnet.combo(previous,elapsed)return elapsed>1.2 and 1 or previous%4+1 end
function Magnet.speed(previous,position,dt,velocity,moveSpeed)
    local delta=previous and dt>0 and (position-previous)/dt or Vector3.zero
    return math.min(200,math.max(Vector3.new(delta.X,0,delta.Z).Magnitude,
        Vector3.new(velocity.X,0,velocity.Z).Magnitude,moveSpeed or 0))
end
function Magnet.gait(speed,air)return air and "Fall"or speed>24 and "Run"or speed>1.5 and "Walk"or "Idle"end
local function cloneCharacter(source)
    local flag=source.Archivable;source.Archivable=true;local model=source:Clone();source.Archivable=flag
    AvatarWearables.stripFruitEffects(model)
    for _,node in ipairs(model:GetDescendants())do
        for _,tag in ipairs(game.CollectionService:GetTags(node))do game.CollectionService:RemoveTag(node,tag)end
        if node:IsA("LuaSourceContainer")or node:IsA("Tool")or node:IsA("BillboardGui")then node:Destroy()
        elseif node:IsA("BasePart")then
            node.Anchored=true;node.CanCollide=false;node.CanTouch=false;node.CanQuery=false
            node.Massless=true;node.Transparency=1;node.LocalTransparencyModifier=1
        elseif node:IsA("ParticleEmitter")or node:IsA("Beam")or node:IsA("Trail")or node:IsA("Light")then node.Enabled=false
        elseif node:IsA("JointInstance")and (not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(model)or not node.Part1:IsDescendantOf(model))then node:Destroy()end
    end
    for _,tag in ipairs(game.CollectionService:GetTags(model))do game.CollectionService:RemoveTag(model,tag)end
    model.Name="BloxCatalogArcsteel_"..game.HttpService:GenerateGUID(false)
    model.Humanoid.AutomaticScalingEnabled=false
    KitsunePreview.noContacts(model,source.HumanoidRootPart.CollisionGroup)
    model:SetAttribute("BloxCatalogOwned",true);model.Parent=workspace.CurrentCamera
    return model
end
function Magnet.new(player,sourceFor,notify)
    local storage=game.ReplicatedStorage
    local driver={label="Arcsteel Magnet",effects={},tier=3,floorDistance=Magnet.floorDistance}
    local actor=KitsunePreview.new(player,sourceFor,notify,driver)
    local baseAttach,baseDetach=actor.attach,actor.detach
    task.spawn(function()
        local path="blox-catalog-arcsteel-robot54.rbxm"
        if storage:FindFirstChild("BloxCatalogMagnetTemplates")and storage.BloxCatalogMagnetTemplates:FindFirstChild("Arcsteel")then return end
        if typeof(isfile)~="function"or typeof(getcustomasset)~="function"or not isfile(path)then return end
        local objects
        local ok,message=pcall(function()
            objects=game:GetObjects(getcustomasset(path))
            assert(#objects==1 and objects[1]:IsA("Model"),"Invalid saved Arcsteel rig")
            local model=objects[1];local bones=0
            assert(#model:GetDescendants()<=5000,"Saved Arcsteel rig is too large")
            assert(model.PrimaryPart and model:FindFirstChildWhichIsA("AnimationController",true),"Incomplete saved Arcsteel rig")
            for _,node in ipairs(model:GetDescendants())do
                if node:IsA("LuaSourceContainer")then node:Destroy()elseif node:IsA("Bone")then bones+=1 end
            end
            assert(bones>20,"Saved Arcsteel rig has no skeleton")
            local cache=storage:FindFirstChild("BloxCatalogMagnetTemplates")or Instance.new("Folder",storage)
            cache.Name="BloxCatalogMagnetTemplates";cache:SetAttribute("BloxCatalogOwned",true)
            if not cache:FindFirstChild("Arcsteel")then model.Name="Arcsteel";model:SetAttribute("BloxCatalogOwned",true);model.Parent=cache else model:Destroy()end
        end)
        if not ok then
            for _,node in ipairs(objects or {})do node:Destroy()end
            if notify then notify("Arcsteel rig: "..tostring(message))end
        end
    end)
    function driver:template()
        local cache=storage:FindFirstChild("BloxCatalogMagnetTemplates")
        return cache and cache:FindFirstChild("Arcsteel")
    end
    function driver:transformedVisual()
        local model=assert(self:template(),"Chưa tải rig robot Arcsteel từ Preview của Shop gốc"):Clone()
        for _,part in ipairs(model:GetDescendants())do if part:IsA("MeshPart")then part.Transparency=0;part.LocalTransparencyModifier=0 end end
        local root=model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart",true)
        assert(root,"Arcsteel robot has no root");model.PrimaryPart=root
        model:SetAttribute("Arcsteel",true)
        return model
    end
    function driver:animation(name,transformed)
        if transformed and name=="KitsuneIdle"then return "Arcsteel Transformed Magnet Mech Idle"end
        if transformed and name=="KitsuneRun"then return "Arcsteel Transformed Magnet Mech Run"end
        return name
    end
    function driver:stop(a)
        if self.phase then
            if self.phase.human then self.phase.human:Destroy()end
            -- Native V keeps asynchronous bone callbacks alive through its landing.
            for _,model in ipairs({a.render,self.phase.fake})do if model then
                for _,node in ipairs(model:GetDescendants())do
                    if node:IsA("BasePart")then node.LocalTransparencyModifier=1
                    elseif node:IsA("ParticleEmitter")or node:IsA("Beam")or node:IsA("Trail")then node.Enabled=false end
                end
                model.Parent=storage;game.Debris:AddItem(model,12)
            end end
            a.render=nil;a.renderRoot=nil
        end
        self.phase=nil;self.previousPosition=nil;self.speed=0;self.jumpAt=nil;self.wasAir=nil;self.air=nil;self.dashAt=nil
        if self.camera and self.camera.CameraSubject==self.cameraSubject then self.camera.CameraSubject=self.savedSubject end
        self.camera=nil;self.cameraSubject=nil;self.savedSubject=nil
    end
    function driver:cameraTo(subject)
        local camera=workspace.CurrentCamera
        if not self.camera then self.camera=camera;self.savedSubject=camera.CameraSubject end
        camera.CameraSubject=subject;self.cameraSubject=subject
    end
    function driver:frame(a,frame)
        if self.phase then return self.phase.root.CFrame*CFrame.new(0,-mechHeight,0)end
        if (self.speed or 0)>2 and os.clock()>(a.activeUntil or 0)then a.aimYaw=nil end
        return frame
    end
    function driver:locomotion(a,root,now)
        if self.phase then return end
        local name="Arcsteel Transformed Magnet Mech "..Magnet.gait(self.speed or 0,self.air)
        if a.idleName~=name or not a.activeTrack or not a.activeTrack.IsPlaying or a.activeTrack.Animation.Name~=name then
            a.idleName=name;a:playVisual(name,true)
        end
        if a.activeTrack and not self.air and (self.speed or 0)>1.5 then
            a.activeTrack:AdjustSpeed(math.clamp(self.speed/(self.speed>24 and 36 or 18),.5,2))
        end
    end
    function driver:boost(jump)
        local signal=Instance.new("Folder");signal.Name="EnableBoost";signal:SetAttribute("Jump",jump)
        signal.Parent=self.armProxy;game.Debris:AddItem(signal,.3)
    end
    function driver:jump(a,airJump)
        local now=os.clock();if self.phase or now-(self.jumpAt or 0)<.2 then return end
        self.jumpAt=now
        if not a.transformed then self:boost(true);return end
        local model,root=a:visual();self:update(a,0)
        a.activeUntil=math.max(a.activeUntil or 0,now+.3)
        a:playVisual("Arcsteel Transformed Magnet Mech "..(airJump and "Geppo"or "Jump L"))
        a:workVisual(function()
            if airJump then self:effect("Transformed.Dash",{Player=self.motionOwner,Stage=3,Direction=Vector3.zero})
            else self:effect("Transformed.Jump",{Stage=1,StartCFrame=root.CFrame})end
        end)
    end
    function driver:dash(a)
        local now=os.clock();if self.phase or now<(a.busyUntil or 0)or now-(self.dashAt or 0)<.4 then return end
        self.dashAt=now
        if not a.transformed then self:boost(false);return end
        local character=player.Character;local root=character.HumanoidRootPart
        local direction=character.Humanoid.MoveDirection
        local relative=root.CFrame:VectorToObjectSpace(direction)
        local side=math.abs(relative.X)>.5 and (relative.X>0 and "R"or "L")or relative.Z>.5 and "B L"or "F L"
        a.activeUntil=now+.4;a:playVisual("Arcsteel Transformed Magnet Mech Dash "..side)
        a:workVisual(function()self:effect("Transformed.Dash",{Player=self.motionOwner,Stage=1,Direction=direction})end)
    end
    function driver:updateUI(a,now,save)
        local main=player.PlayerGui:FindFirstChild("Main");local skills=main and main:FindFirstChild("Skills")
        local meter=skills and skills:FindFirstChild("Rage")
        if meter then
            save(meter,"Text","Magnetic Power ["..self.tier.."/3]")
            local bar=meter:FindFirstChild("Bar");if bar then save(bar,"Size",UDim2.new(1,0,.2,0))end
        end
    end
    function driver:update(a,dt)
        if not self.proxy or not self.proxy.Parent or not self.transformed then return end
        local character=player.Character;local real=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        if real and humanoid and dt then
            self.speed=Magnet.speed(self.previousPosition,real.Position,dt,real.AssemblyLinearVelocity,humanoid.MoveDirection.Magnitude*humanoid.WalkSpeed)
            self.previousPosition=real.Position
            local state=humanoid:GetState()
            self.air=state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall
            if self.wasAir and not self.air and a.transformed and a.render and not self.phase then
                a:workVisual(function()self:effect("Transformed.Jump",{Stage=2,StartCFrame=a.renderRoot.CFrame})end)
                if os.clock()>=(a.busyUntil or 0)then a.activeUntil=os.clock()+.35;a:playVisual("Arcsteel Transformed Magnet Mech Land")end
            end
            self.wasAir=self.air
        end
        if self.phase then
            local phase=self.phase
            if phase.human then KitsunePreview.place(phase.human,phase.human.PrimaryPart,phase.root.CFrame)end
            if not phase.root.Anchored and os.clock()-phase.started>1 then
                self.phase=nil;self:cameraTo(self.proxy.Humanoid)
                local remaining=.2
                for _,track in ipairs(a.animator:GetPlayingAnimationTracks())do
                    if track.Animation.AnimationId=="rbxassetid://86957409984012"then remaining=math.max(remaining,track.Length-track.TimePosition)end
                end
                a.activeUntil=os.clock()+remaining;a.busyUntil=a.activeUntil
            end
            return
        end
        local target=a.render or sourceFor()or player.Character
        local root=target and (target:FindFirstChild("HumanoidRootPart")or target:FindFirstChild("RootPart"))
        if not root then return end
        for _,part in ipairs(self.proxy:GetChildren())do if part:IsA("BasePart")then
            local body=target:FindFirstChild(part.Name)
            part.CFrame=a.transformed and root.CFrame*CFrame.new(0,mechHeight,0)
                or body and body:IsA("BasePart")and body.CFrame or root.CFrame
        end end
        self.proxy.Humanoid.HipHeight=a.transformed and mechHeight-self.proxy.HumanoidRootPart.Size.Y/2 or self.hipHeight
        if a.transformed and a.render and a.render.Parent~=self.motionRig then a.render.Parent=self.motionRig end
        if a.transformed and a.render and self.transformed.Value~=a.render then
            self.transformed.Value=a.render
        elseif not a.transformed and self.transformed.Value then self.transformed.Value=nil end
    end
    function driver:effect(name,payload)
        payload=table.clone(payload);payload.Player=payload.Player or self.proxy;payload.Root=payload.Root or self.proxy.HumanoidRootPart
        payload.Origin=payload.Root.Position;payload.CurrentTier=self.tier;payload.Scale=1
        if not self.effects[name]then
            local node=storage.EffectContainer.Magnet
            for part in name:gmatch("[^.]+")do node=assert(node:FindFirstChild(part),"Missing Magnet FX "..name)end
            self.effects[name]=require(node)
        end
        self.effects[name](payload)
    end
    function driver:setup(a)
        local fx=require(storage.FX):WaitForChild("Magnet")
        self.auraFixes={}
        -- Some native aura templates omit Boost although their emitter loop indexes it.
        for _,phase in ipairs(fx.PassiveAura:GetChildren())do for _,name in ipairs({"ArmAura","ArmSideAura"})do
            local part=phase:FindFirstChild(name)
            if part and not part:FindFirstChild("Boost")then
                local folder=Instance.new("Folder",part);folder.Name="Boost";table.insert(self.auraFixes,folder)
            end
        end end
        self.proxy=cloneCharacter(player.Character)
        self.hipHeight=self.proxy.Humanoid.HipHeight
        local root=self.proxy.HumanoidRootPart;root:SetAttribute("MagnetSkin","MAGNETSKINarksteel")
        local palette=Instance.new("Folder",self.proxy);palette.Name="MagnetFruitVFXColor"
        Instance.new("Folder",palette).Name="Default";Instance.new("Folder",palette).Name="Shifted"
        require(storage.Util.SkinVFX).updateVFXFolder(palette,1538)
        self.motionOwner=Instance.new("Folder",workspace.CurrentCamera);self.motionOwner.Name=self.proxy.Name.."_Motion"
        palette:Clone().Parent=self.motionOwner
        local shadow=Instance.new("Folder",self.motionOwner);shadow.Name="Character"
        self.motionRig=Instance.new("Folder",shadow);self.motionRig.Name="MagnetRig"
        local mode=Instance.new("StringValue",self.proxy);mode.Name="MagnetModeProxy";mode.Value="Attract"
        self.armProxy=Instance.new("Folder",self.proxy);self.armProxy.Name="MagnetArmFunctions"
        self.armProxy:SetAttribute("CurrentTier",self.tier)
        self.transformed=Instance.new("ObjectValue",self.proxy);self.transformed.Name="MagnetTransformedPreview"
        -- Omitting Player prevents native Passive from pulling the real local character toward this proxy.
        require(storage.EffectContainer.Magnet.Passive)({Character=self.proxy,Proxy=self.armProxy,TransformedProxy=self.transformed})
        local input=game.UserInputService
        local function active()return a.tool and a.tool.Parent==player.Character and not input:GetFocusedTextBox()end
        table.insert(a.connections,input.InputBegan:Connect(function(key,processed)
            if not active()or game.GuiService.MenuIsOpen then return end
            if key.KeyCode==Enum.KeyCode.Q then self:dash(a)
            elseif key.KeyCode==Enum.KeyCode.Space and self.air then self:jump(a,true)end
        end))
        table.insert(a.connections,player.Character.Humanoid.StateChanged:Connect(function(_,state)
            if active()and state==Enum.HumanoidStateType.Jumping then self:jump(a,false)end
        end))
        self:update(a)
    end
    function driver:close()
        for _,folder in ipairs(self.auraFixes or {})do folder:Destroy()end;self.auraFixes=nil
        if self.motionOwner then self.motionOwner:Destroy();self.motionOwner=nil;self.motionRig=nil end
        if not self.proxy then return end
        local name=self.proxy.Name
        for _,node in ipairs(workspace._WorldOrigin:GetChildren())do
            if node.Name=="MagnetCTap_"..name or node.Name=="MagnetFJetpack_"..name then node:Destroy()end
        end
        local pool=self.effects.C_Attract and require(storage.EffectContainer.Magnet.PreparedVfxClones)
        if pool then pool.destroy(pool.claim(name,"CTapLanding"))end
        self.proxy:Destroy();self.proxy=nil;self.armProxy=nil;self.transformed=nil
    end
    function actor:detach()
        baseDetach(self);driver:close()
    end
    function actor:attach(tool,metadata)
        baseAttach(self,tool,metadata)
        local ok,message=pcall(driver.setup,driver,self)
        if not ok then self:detach();error(message)end
    end
    local function effect(a,name,payload)
        a:workVisual(function()if driver.proxy then driver:effect(name,payload)end end)
    end
    local function hold(a,key,held,start,release)
        local value=Instance.new("BoolValue",a.tool);value.Value=true;table.insert(a.holds,value)
        if a.transformed then
            if key~="F"then effect(a,"Transformed."..key.."_Attract",{Stage=1,Holding=value,Rig=a.render,Windup=.3})end
        else effect(a,key=="F"and "F_Tap"or key.."_Attract",{Stage=1,Holding=value})end
        a:playVisual(start)
        a:chargeVisual(key,held,.3,function()
            value.Value=false;release()
            a:deferVisual(1,function()value:Destroy()end)
        end)
    end
    function actor:cast(key,held)
        if not self.tool or self.tool.Parent~=player.Character or not KitsunePreview.keys[key]or self.closed then return false end
        local now=os.clock()
        if now<(self.cooldowns[key]or 0)or now<(self.busyUntil or 0)then return false end
        if key=="V"and not self.transformed and not driver:template()then
            if notify then notify("Arcsteel: cần tải mẫu robot V từ Preview của Shop gốc")end
            return false
        end
        local duration=KitsunePreview.cooldown(self.metadata,key,self.tool,player.Character,false)
        self.cooldowns[key]=now+duration;self.durations[key]=duration
        self.busyUntil=now+(key=="M1"and .3 or key=="V"and 5 or 1)
        self.activeUntil=now+(key=="M1"and .8 or key=="V"and 6 or 2.5)
        self:workVisual(function()
            if key=="V"then
                if self.transformed then
                    local old=self.render:Clone();local oldFrame=old:GetPivot()
                    old.Parent=workspace.CurrentCamera;game.Debris:AddItem(old,10)
                    driver:stop(self);self.transformed=false
                    self:rebuildVisual();driver:update(self)
                    effect(self,"Transformed.Untransform",{Rig=old,MechCF=oldFrame})
                    return
                end
                local human,humanRoot=self:visual();local launchFrame=humanRoot.CFrame
                local copy=human:Clone()
                for _,part in ipairs(copy:GetChildren())do if part:IsA("BasePart")then part.Anchored=part==copy.PrimaryPart end end
                KitsunePreview.noContacts(copy,player.Character.HumanoidRootPart.CollisionGroup);copy.Parent=workspace.CurrentCamera
                local animation=storage.Storage.Anims:FindFirstChild("Magnet Transformation R15",true):Clone()
                animation.Parent=copy
                local track=copy.Humanoid.Animator:LoadAnimation(animation);track.Priority=Enum.AnimationPriority.Action4;track:Play(0)
                self.transformed=true;self.meter=100
                local model,mechRoot=self:rebuildVisual();local targetFrame=mechRoot.CFrame
                driver:update(self)
                local launch=cloneCharacter(player.Character)
                driver.proxy.MagnetFruitVFXColor:Clone().Parent=launch
                local launchRoot=launch.HumanoidRootPart;launchRoot.CFrame=launchFrame
                launch.Humanoid.HipHeight=mechHeight-launchRoot.Size.Y/2
                game.Debris:AddItem(launch,12)
                driver.phase={root=launchRoot,human=copy,started=os.clock()}
                driver:cameraTo(launch.Humanoid)
                self.activeUntil=math.huge;self.busyUntil=math.huge
                local fake=model:Clone();fake.Parent=workspace.CurrentCamera;game.Debris:AddItem(fake,12)
                driver.phase.fake=fake
                for _,part in ipairs(model:GetDescendants())do if part:IsA("MeshPart")then part.Transparency=1 end end
                effect(self,"Transformed.V",{Player=launch,Root=launchRoot,Rig=model,FakeRig=fake,
                    UpDist=100,DownDist=100+launchFrame.Y-targetFrame.Y,Scene=true})
                self:deferVisual(.4,function()
                    copy:Destroy();if driver.phase then driver.phase.human=nil end
                end)
                self:deferVisual(8,function()
                    if driver.phase then
                        driver.phase=nil;driver:cameraTo(driver.proxy.Humanoid)
                        self.activeUntil=0;self.busyUntil=0;error("Arcsteel V did not finish its landing")
                    end
                end)
                return
            end
            local model,root=self:visual()
            local planar=key=="M1"or key=="F"
            self.aimRange=key=="M1"and 12 or key=="F"and 40 or 90;self.aimPlanar=planar
            self.aimTrackUntil=key=="M1"and now+.3 or nil
            local goal=self:aimAt(player:GetMouse().Hit.Position,self.aimRange,planar)
            driver:update(self)
            if key=="M1"then
                self.comboIndex=Magnet.combo(self.comboIndex,now-self.lastM1);self.lastM1=now
                local index=self.comboIndex
                self:playVisual(self.transformed and "Arcsteel Magnet Mech M1_"..index or "MagnetM"..index.."DefaultR15")
                effect(self,self.transformed and "Transformed.M1"or "M1",{Rig=model,Stage=index,Slam=false,
                    TieredPrefix=index==1 and "MagnetM1Tier3"or "MagnetM"..index.."Default"})
            elseif self.transformed then
                local start=({Z="Arcsteel Magnet Mech Z + V Tap Start",X="Arcsteel Transformed Magnet Mech X Tap Start",
                    C="Arcsteel Magnet Mech C Tap Start",F="Arcsteel Transformed Magnet Mech F Hold Charge"})[key]
                hold(self,key,held,start,function()
                    driver:update(self)
                    local frame=driver.proxy.HumanoidRootPart.CFrame
                    if key=="Z"then
                        self:playVisual("Arcsteel Magnet Mech Z + V Tap Release")
                        local mouse=Instance.new("Vector3Value",self.tool);mouse.Value=self.aimGoal;game.Debris:AddItem(mouse,8)
                        effect(self,"Transformed.Z_Attract",{Stage=2,Rig=model,MousePos=mouse,Range=90,Speed=100,Seed=math.random(1,1000000)})
                    elseif key=="X"then
                        self:playVisual("Arcsteel Transformed Magnet Mech X Tap Release")
                        effect(self,"Transformed.X_Attract",{Stage=2,Rig=model,StartCFrame=frame,TargetPosition=self.aimGoal,TravelTime=.5,ExplosionWindup=.5})
                    elseif key=="C"then
                        self:playVisual("Arcsteel Magnet Mech C Tap Release")
                        effect(self,"Transformed.C_Attract",{Stage=2,Rig=model,StartCFrame=frame,Seed=math.random(1,1000000)})
                    elseif key=="F"then
                        self:playVisual("Arcsteel Transformed Magnet Mech F Hold Release")
                        effect(self,"Transformed.F_Repel",{Stage=2,Rig=model,StartCFrame=frame,EndPos=self.aimGoal,
                            DashDist=(Vector3.new(self.aimGoal.X,frame.Y,self.aimGoal.Z)-frame.Position).Magnitude,DashSpeed=.5})
                        self:dashVisual(self.aimGoal,.5)
                    end
                end)
            elseif key=="Z"then
                hold(self,key,held,"Untr_ R15 Z Tap Start",function()
                    self:playVisual("Untr_ R15 Z Tap Release");driver:update(self)
                    local frame=driver.proxy.HumanoidRootPart.CFrame
                    local mouse=Instance.new("Vector3Value",self.tool);mouse.Value=self.aimGoal
                    effect(self,"Z_Attract",{Stage=2,MousePos=mouse,StartCFrame={frame*CFrame.new(-4,1,-3),frame*CFrame.new(4,1,-3),frame*CFrame.new(-4,1,-3),frame*CFrame.new(4,1,-3)}})
                    game.Debris:AddItem(mouse,5)
                end)
            elseif key=="X"then
                hold(self,key,held,"Untr_ X Held Loop R15",function()
                    self:playVisual("Untr_ X Held End R15");driver:update(self)
                    effect(self,"X_Attract",{Stage=2,StartCFrame=driver.proxy.HumanoidRootPart.CFrame,
                        TargetPosition=self.aimGoal,MaxRange=90,TravelTime=.5})
                end)
            elseif key=="C"then
                hold(self,key,held,"Untr_ R15 C Tap Start",function()
                    self:playVisual("Untr_ R15 C Tap Release");driver:update(self)
                    local frame=driver.proxy.HumanoidRootPart.CFrame
                    local target=Vector3.new(self.aimGoal.X,frame.Y,self.aimGoal.Z)
                    local finish=CFrame.new(target)*frame.Rotation
                    effect(self,"C_Attract",{Stage=2,StartCFrame=frame,UpCFrame=frame+Vector3.yAxis*20,EndCFrame=finish})
                    self:dashVisual(frame.Position+Vector3.yAxis*20,.4)
                    self:deferVisual(.5,function()self:dashVisual(finish.Position,.4)end)
                end)
            elseif key=="F"then
                hold(self,key,held,"UnTr_ Magnet F Forward R15",function()
                    self:playVisual("Untr_Magnet R15 Magnet F Dash");driver:update(self)
                    local frame=driver.proxy.HumanoidRootPart.CFrame
                    effect(self,"F_Tap",{Stage=2,StartCFrame=frame,DashDist=(self.aimGoal-frame.Position).Magnitude,DashSpeed=.5,HitTarget=false})
                    self:dashVisual(self.aimGoal,.5)
                end)
            end
            if self.tool then self.tool:SetAttribute("BloxCatalogLastLocalSkill",key)end
        end)
        return true
    end
    return actor
end
return Magnet
