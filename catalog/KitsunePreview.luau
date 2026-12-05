local AvatarWearables = require(script.Parent.AvatarWearables)
local AvatarBody = require(script.Parent.AvatarBody)
local Preview={}
function Preview.sourceChanged(actor,source,ready)
    return ready~=false and actor.render~=nil and not actor.transformed and actor.renderSource~=source
        and not actor.charge and (not actor.activeTrack or actor.activeTrack.Looped or not actor.activeTrack.IsPlaying)
end
function Preview.noContacts(model,collisionGroup)
    local connections={}
    local function watch(part)
        if part:IsA("Humanoid")then part.EvaluateStateMachine=false end
        if not part:IsA("BasePart")then return end
        -- Humanoid can restore torso collisions; inherit the native player's non-colliding group too.
        if collisionGroup then part.CollisionGroup=collisionGroup end
        part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
        table.insert(connections,part:GetPropertyChangedSignal("CanCollide"):Connect(function()
            if part.CanCollide then part.CanCollide=false end
        end))
    end
    for _,part in ipairs(model:GetDescendants())do watch(part)end
    table.insert(connections,model.DescendantAdded:Connect(watch))
    local function close()for _,connection in ipairs(connections)do connection:Disconnect()end;table.clear(connections)end
    table.insert(connections,model.Destroying:Connect(close))
    return close
end
Preview.keys={M1=true,Z=true,X=true,C=true,V=true,F=true}
function Preview.activeVisual(fallback)
    local camera=workspace.CurrentCamera
    local visual=camera and camera:FindFirstChild("BloxCatalogKitsuneCombatVisual")
    return visual and visual:GetAttribute("BloxCatalogOwned")and visual or fallback
end
function Preview.hideAppearance(model,saved,transformed)
    if not model then return end
    for _,node in ipairs(model:GetDescendants())do
        local property,value
        if node:IsA("BasePart")and (transformed or not node:FindFirstAncestorWhichIsA("Tool"))then
            local fruit=false;local parent=node.Parent
            while parent and parent~=model do
                if AvatarWearables.isFruitEffect(parent)then fruit=true;break end
                parent=parent.Parent
            end
            if transformed or not fruit then property,value="LocalTransparencyModifier",1 end
        elseif transformed and (node:IsA("ParticleEmitter")or node:IsA("Beam")or node:IsA("Trail")or node:IsA("Light"))then
            property,value="Enabled",false
        end
        if property then
            if not saved[node]then
                local baseline=property=="LocalTransparencyModifier"and node:GetAttribute("BloxCatalogBaseTransparency")==nil
                saved[node]={property,node[property],baseline}
                if baseline then node:SetAttribute("BloxCatalogBaseTransparency",node[property])end
            end
            node[property]=value
        end
    end
end
function Preview.restoreAppearance(saved)
    for node,entry in pairs(saved)do if node.Parent then
        node[entry[1]]=entry[2]
        if entry[3]then node:SetAttribute("BloxCatalogBaseTransparency",nil)end
    end end
    table.clear(saved)
end
function Preview.combo(previous,elapsed)return elapsed>1.2 and 1 or previous%5+1 end
function Preview.transform(actor,build)
    local previous=actor.transformed
    actor.transformed=not previous
    local ok,message=pcall(build)
    if not ok then
        actor.transformed=previous;actor.cooldowns.V=0;actor.busyUntil=0
        error(message)
    end
end
function Preview.place(model,root,frame)
    model:PivotTo(frame*root.CFrame:Inverse()*model:GetPivot())
end
function Preview.displayFrame(character,source)
    local root=character.HumanoidRootPart
    local floor=source and source:GetAttribute("VisualFloorDistance")
    if type(floor)=="number"then
        local humanoid=character:FindFirstChildOfClass("Humanoid")
        local distance=humanoid.HipHeight+root.Size.Y/2
        if humanoid.RigType==Enum.HumanoidRigType.R6 then
            local leg=character:FindFirstChild("Left Leg");distance+=leg and leg.Size.Y or 2
        end
        return root.CFrame*CFrame.new(0,floor-distance,0)
    end
    local shown=source and source:FindFirstChild("HumanoidRootPart")
    return shown and shown.CFrame or root.CFrame
end
function Preview.aim(frame,goal,distance,planar)
    local delta=goal-frame.Position
    if planar then delta=Vector3.new(delta.X,0,delta.Z)end
    if delta.Magnitude<1 or delta.Magnitude~=delta.Magnitude then delta=frame.LookVector*distance
        if planar then delta=Vector3.new(delta.X,0,delta.Z)end
    end
    if delta.Magnitude<.01 then delta=Vector3.new(0,0,-1)end
    return frame.Position+delta.Unit*math.min(math.max(delta.Magnitude,1),distance)
end
function Preview.facing(frame,goal)
    local delta=Vector3.new(goal.X-frame.X,0,goal.Z-frame.Z)
    return delta.Magnitude>.01 and CFrame.lookAt(frame.Position,frame.Position+delta)or frame
end
function Preview.gauge(value)
    local stage=value>200/3 and 2 or value>100/3 and 1 or 0
    return stage+1,math.clamp((value-stage*100/3)/(100/3),0,1),stage
end
function Preview.advanceMeter(value,elapsed,transformed)
    return math.clamp(value+(transformed and 0 or elapsed/3),0,100)
end
Preview.meterCost={M1=1.5,Z=10,X=12.5,C=15,F=10,V=30}
function Preview.cooldown(metadata,key,tool,character,transformed)
    if key=="M1"then return .3 end
    local base=metadata and metadata.Cooldown and metadata.Cooldown[key]
    if type(base)=="function"then base=base(tool)end
    assert(type(base)=="number"and base>=0,"Missing native Kitsune cooldown: "..key)
    local reduction=(character:GetAttribute("FruitCooldown")or 0)+(character:GetAttribute("AllCooldown")or 0)
        +(character:GetAttribute("Fruit"..key.."Cooldown")or 0)
    return base*1.5*(tool:GetAttribute("Cooldown"..key)or 1)*math.clamp(1-reduction,0,1)
        *(transformed and key~="V"and .75 or 1)
end
function Preview.payload(player,root,goal,transformed)
    local origin=root.Position
    if (goal-origin).Magnitude<.0001 then goal=origin+root.CFrame.LookVector*40 end
    local direction=(goal-origin).Unit
    goal=origin+direction*math.min((goal-origin).Magnitude,90)
    return {player=player,hrp=root,originPos=origin,goalPos=goal,transformed=transformed,
        index=1,raycastHitSomething=false,timeUntilImpact=.35,victimDetonateDelay=.6,
        fireDamageFor=2,delayUntilExplosion=.6,dashFor=.5,dashOriginPos=origin,dashTargetPos=goal}
end
function Preview.new(player,sourceFor,notify,driver)
    local self={tracks={},workers={},holds={},proxies={},connections={},hidden={},cooldowns={},durations={},uiSaved={},inputHeld={},epoch=0,comboIndex=0,lastM1=-math.huge,meter=0}
    self.driver=driver
    local storage=game:GetService("ReplicatedStorage")
    local input=game:GetService("UserInputService")
    local actions=game:GetService("ContextActionService")
    local run=game:GetService("RunService")
    local action="BloxCatalogKitsunePreview_"..game:GetService("HttpService"):GenerateGUID(false)
    local effects={}
    function self:displayCharacter()return self.render or sourceFor()or player.Character end
    function self:aimAt(point,range,planar)
        local root=assert(self.renderRoot,"Aim visual unavailable")
        local goal=Preview.aim(root.CFrame,point,range,planar)
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={player.Character,workspace.CurrentCamera,workspace:FindFirstChild("_WorldOrigin")}
        local hit=workspace:Raycast(root.Position,goal-root.Position,params)
        if hit then goal=root.Position+(goal-root.Position).Unit*math.max(.001,hit.Distance-2)end
        local frame=Preview.facing(root.CFrame,goal)
        self.aimYaw=frame.Rotation;self.aimGoal=goal
        Preview.place(self.render,root,frame)
        self.tool:SetAttribute("BloxCatalogAimGoal",goal)
        self.tool:SetAttribute("BloxCatalogAimDirection",frame.LookVector)
        return goal,hit
    end
    local function saveUI(node,property,value)
        local saved=self.uiSaved[node]
        if not saved then saved={};self.uiSaved[node]=saved end
        if saved[property]==nil then saved[property]=node[property]end
        node[property]=value
    end
    local function restoreUI()
        for node,properties in pairs(self.uiSaved)do if node.Parent then for key,value in pairs(properties)do node[key]=value end end end
        table.clear(self.uiSaved)
    end
    function self:updateTailState()
        local state=tostring(self.transformed==true)
        if state~=self.tailState and self.onStateChanged then
            self.tailState=state;self.onStateChanged(3,true,self.transformed==true)
        end
    end
    function self:updateUI(now)
        if not self.tool then return end
        self.tool:SetAttribute("BloxCatalogTailMeter",self.meter)
        local pg=player:FindFirstChildOfClass("PlayerGui");local main=pg and pg:FindFirstChild("Main")
        local skills=main and main:FindFirstChild("Skills");local rows=skills and skills:FindFirstChild(self.tool.Name)
        if rows then for key,deadline in pairs(self.cooldowns)do
            local row=rows:FindFirstChild(key);local charging=deadline==math.huge
            local remaining=charging and self.durations[key]or math.max(0,deadline-now)
            local fill=row and row:FindFirstChild("Cooldown")
            if fill then saveUI(fill,"Size",UDim2.new(remaining/math.max(.001,self.durations[key]),0,1,-1))end
            local label=row and row:FindFirstChild("Key")
            if label and label:IsA("TextLabel")then
                saveUI(label,"TextScaled",true)
                saveUI(label,"Text",charging and "["..key.."] Giữ"or remaining>0 and ("["..key.."] %.1fs"):format(remaining)or "["..key.."]")
            end
        end end
        if driver then driver:updateUI(self,now,saveUI);return end
        local tails,fraction,stage=Preview.gauge(self.meter)
        local meter=skills and skills:FindFirstChild("Rage")
        if meter then
            saveUI(meter,"Text",tails==1 and "1 Tail"or tails.." Tails")
            if meter:FindFirstChild("Bar")then
                saveUI(meter.Bar,"Size",UDim2.new(fraction,0,.2,0))
                saveUI(meter.Bar,"BackgroundColor3",self.meter>=100 and not self.transformed and Color3.fromHSV(now%3/3,1,1)or Color3.new(0,stage/2,1))
            end
            if meter:FindFirstChild("Black")then
                saveUI(meter.Black,"BackgroundColor3",stage>0 and Color3.new(0,(stage-1)/2,1)or Color3.fromRGB(47,47,47))
            end
        end
        self:updateTailState()
    end
    local function current()
        return self.tool and self.tool.Parent==player.Character and not self.closed
    end
    local function report(message)
        if self.tool then self.tool:SetAttribute("BloxCatalogCombatError",tostring(message))end
        if notify then notify((driver and driver.label or "Kitsune").." preview: "..tostring(message))end
    end
    local function worker(callback)
        local thread
        thread=task.defer(function()
            local ok,message=pcall(callback)
            self.workers[coroutine.running()]=nil
            if not ok and not self.closed then report(message)end
        end)
        self.workers[thread]=true
        return thread
    end
    local function emit(name,payload)
        if driver then driver:effect(name,payload);return end
        if self.skin then
            payload=self.skin:payload(payload,self.tool)
            if name=="M1Combo"then name="RedM1Combo";payload.damageDir=payload.hrp.CFrame.LookVector end
        end
        local epoch=self.epoch
        task.defer(function()
            local ok,message=pcall(function()
            if not current()or self.epoch~=epoch then return end
            if not effects[name]then
                local kit=storage:FindFirstChild("EffectContainer")
                kit=kit and kit:FindFirstChild("Kitsune")
                effects[name]=require(assert(kit and kit:FindFirstChild(name),"Missing native FX "..name))
            end
            if current()and self.epoch==epoch then
                if self.skin and name=="Untransform"then self.skin:untransform(effects[name],payload)
                else effects[name](payload)end
            end
            end)
            if not ok and current()and self.epoch==epoch then report(message)end
        end)
    end
    local function restoreHidden()
        Preview.restoreAppearance(self.hidden)
    end
    local function destroyRender()
        restoreHidden()
        if self.auraDisplay then self.auraDisplay:close();self.auraDisplay=nil end
        if self.contactCleanup then self.contactCleanup();self.contactCleanup=nil end
        for _,entry in pairs(self.tracks)do pcall(entry.track.Destroy,entry.track);entry.animation:Destroy()end
        table.clear(self.tracks)
        self.activeTrack=nil;self.idleName=nil;self.aimYaw=nil;self.aimGoal=nil;self.aimTrackUntil=nil
        if self.render then
            if self.borrowed then
                self.render:SetAttribute("BloxCatalogCombatPose",nil)
                self.render:SetAttribute("BloxCatalogCombatFrame",nil)
            else self.render:Destroy()end
            self.render=nil
        end
        self.borrowed=nil;self.renderRoot=nil;self.renderSource=nil
        self.animator=nil
    end
    local function hideSource()
        if self.borrowed then return end
        local source,gear=sourceFor();source=source or player.Character
        Preview.hideAppearance(source,self.hidden,self.transformed)
        if self.transformed then
            if player.Character~=source then Preview.hideAppearance(player.Character,self.hidden,true)end
            Preview.hideAppearance(gear,self.hidden,true)
        end
    end
    local function makeRender()
        destroyRender()
        local source=sourceFor()or player.Character
        local model
        if self.transformed then
            model=driver and driver:transformedVisual()or self.skin and self.skin:fox()or require(storage.FX):WaitForChild("Kitsune").Kitsune:Clone()
        elseif source~=player.Character and type(source:GetAttribute("VisualFloorDistance"))=="number"and not(driver and driver.ownedRender)then
            model=source;self.borrowed=true;model:SetAttribute("BloxCatalogCombatPose",true)
        else
            local flag=source.Archivable;source.Archivable=true
            model=source:Clone();source.Archivable=flag
            if driver and driver.ownedRender then
                local worn=model:FindFirstChild("WornItems");if worn then worn:Destroy()end
            end
            AvatarWearables.stripFruitEffects(model)
            for _,part in ipairs(model:GetDescendants())do
                if part:IsA("BasePart")and part.Name:match("_BusoLayer[12]$")then part:Destroy()end
            end
        end
        if not self.borrowed then
        model.Name="BloxCatalogKitsuneCombatVisual";model:SetAttribute("BloxCatalogOwned",true)
        local collection=game:GetService("CollectionService")
        local tagged=model:GetDescendants();table.insert(tagged,model)
        for _,node in ipairs(tagged)do for _,tag in ipairs(collection:GetTags(node))do collection:RemoveTag(node,tag)end end
        local root=model:FindFirstChild("HumanoidRootPart")or model:FindFirstChild("RootPart")
        assert(root,"Kitsune visual has no root")
        for _,node in ipairs(model:GetDescendants())do
            if node:IsA("LuaSourceContainer")or node:IsA("Tool")or node:IsA("RemoteEvent")or node:IsA("UnreliableRemoteEvent")or node:IsA("RemoteFunction")
                or node:IsA("Sound")or node:IsA("BillboardGui")or node:IsA("ProximityPrompt")or node:IsA("ClickDetector")then node:Destroy()
            elseif node:IsA("JointInstance")or node:IsA("WeldConstraint")or node:IsA("NoCollisionConstraint")then
                if not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(model)or not node.Part1:IsDescendantOf(model)then node:Destroy()end
            elseif node:IsA("BasePart")then
                node.Anchored=self.transformed or node==root;node.CanCollide=false;node.CanTouch=false;node.CanQuery=false
                node.Massless=true;node.LocalTransparencyModifier=0
            end
            local owner=node
            while owner and owner~=model do
                if owner:GetAttribute("BloxCatalogVisualHidden")==true then
                    if node:IsA("BasePart")then node.LocalTransparencyModifier=1
                    elseif node:IsA("ParticleEmitter")or node:IsA("Trail")or node:IsA("Beam")or node:IsA("Light")then node.Enabled=false end
                    break
                end
                owner=owner.Parent
            end
        end
        end
        local root=model:FindFirstChild("HumanoidRootPart")or model:FindFirstChild("RootPart")
        assert(root,"Kitsune visual has no root")
        local controller=model:FindFirstChildOfClass("Humanoid")or model:FindFirstChildOfClass("AnimationController")
        if not controller then controller=Instance.new("AnimationController",model)end
        if controller:IsA("Humanoid")then controller.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
        local animator=controller:FindFirstChildOfClass("Animator")or Instance.new("Animator",controller)
        if not self.borrowed then
            self.contactCleanup=Preview.noContacts(model,player.Character.HumanoidRootPart.CollisionGroup)
            model.PrimaryPart=root;model.Parent=workspace.CurrentCamera
            for _,part in ipairs(model:GetDescendants())do if part:IsA("BasePart")then part.CanCollide=false end end
        end
        self.render,self.renderRoot,self.animator,self.renderSource=model,root,animator,source
        if not self.borrowed and not self.transformed then
            self.auraDisplay=AvatarWearables.new(player.Character,nil,model,true,true,not(driver and driver.ownedRender and source~=player.Character))
            self.auraDisplay:refresh();self.auraDisplay:sync();self.auraRefreshAt=os.clock()
        end
        if self.transformed then
            model:SetAttribute("VisualFloorDistance",driver and driver.floorDistance or root.Position.Y-assert(AvatarBody.lowest(model),"Kitsune visual has no visible body"))
        end
        local frame=Preview.displayFrame(player.Character,self.transformed and model or source)
        if self.borrowed then model:SetAttribute("BloxCatalogCombatFrame",frame)else Preview.place(model,root,frame)end
        if not self.transformed then
            local humanoid=player.Character:FindFirstChildOfClass("Humanoid")
            local sourceAnimator=humanoid and humanoid:FindFirstChildOfClass("Animator")
            local count=0
            for _,track in ipairs(sourceAnimator and sourceAnimator:GetPlayingAnimationTracks()or {})do
                if track.Looped and track.Priority.Value<=Enum.AnimationPriority.Movement.Value then
                    local animation=track.Animation:Clone();local copy=animator:LoadAnimation(animation)
                    copy.Looped=true;copy.Priority=track.Priority;copy:Play(0,track.WeightCurrent,track.Speed)
                    copy.TimePosition=track.TimePosition;count+=1
                    self.tracks["base"..count]={animation=animation,track=copy}
                end
            end
            if count==0 then
                local animation=Instance.new("Animation");animation.AnimationId="rbxassetid://15518774250"
                local copy=animator:LoadAnimation(animation);copy.Looped=true;copy.Priority=Enum.AnimationPriority.Idle;copy:Play(0)
                self.tracks.base={animation=animation,track=copy}
            end
        end
        hideSource()
    end
    local function play(name,looped)
        if driver then name=driver:animation(name,self.transformed)end
        if self.skin and self.transformed then
            local red=({KitsuneIdle="RedKitsuneIdle",KitsuneRun="RedKitsuneRun",KitsuneZSpinMiss="RedKitsuneZGrab",
                KitsuneCCharge="RedKitsuneCChargeTransformed",KitsuneCFire="RedKitsuneCReleaseTransformed",
                KitsuneXForward="RedFullKitsuneDashForward",KitsuneXUpward="RedKitsuneJump",KitsuneXLand="RedKitsuneGround",
                KitsuneFDash="RedFullKitsuneDashForward",KitsuneFSlash="RedKitsuneM1_5"})[name]
            if not red and name:match("^KitsuneM1_")then red="Red"..name end
            if red then name=red end
        end
        if not self.render then makeRender()end
        local entry=self.tracks[name]
        if not entry then
            local source=storage.Storage.Anims:FindFirstChild(name,true)
            assert(name:match("^rbxassetid://%d+$")or source and source:IsA("Animation"),"Missing native animation "..name)
            local animation=source and source:IsA("Animation")and source:Clone()or Instance.new("Animation")
            if name:match("^rbxassetid://%d+$")then animation.AnimationId=name end
            local track=self.animator:LoadAnimation(animation)
            entry={animation=animation,track=track};self.tracks[name]=entry
        end
        if self.activeTrack~=entry.track then
            if self.activeTrack then self.activeTrack:Stop(driver and .1 or .08)end
            self.activeTrack=entry.track
        end
        entry.track.Looped=looped==true;entry.track.Priority=looped and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Action4
        if not looped then self.idleName=nil end
        entry.track:Play(driver and .1 or .08)
        self.tool:SetAttribute("BloxCatalogCombatAnimation",name)
        return entry.track
    end
    local function later(delay,callback)
        local tool,epoch=self.tool,self.epoch
        local thread
        thread=task.delay(delay,function()
            self.workers[coroutine.running()]=nil
            if not current()or self.tool~=tool or self.epoch~=epoch then return end
            local ok,message=pcall(callback);if not ok then report(message)end
        end)
        self.workers[thread]=true
    end
    local function makeProxy()
        local model=Instance.new("Model");model.Name="BloxCatalogKitsuneDash";model:SetAttribute("BloxCatalogOwned",true)
        local root=Instance.new("Part",model);root.Name="HumanoidRootPart";root.CFrame=self.renderRoot.CFrame
        root.Anchored=true;root.Transparency=1;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false
        local humanoid=Instance.new("Humanoid",model);humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        model.Parent=workspace.CurrentCamera;self.proxies[model]=true;self.dashRoot=root
        return model,root
    end
    local function finishProxy(model)
        if self.dashRoot and self.dashRoot.Parent==model then self.dashRoot=nil end
        self.proxies[model]=nil;model:Destroy()
    end
    local function dash(goal,duration)
        local model,root=makeProxy()
        game:GetService("TweenService"):Create(root,TweenInfo.new(duration,Enum.EasingStyle.Linear),{
            CFrame=CFrame.lookAt(goal,goal+self.renderRoot.CFrame.LookVector)}):Play()
        later(duration+.5,function()finishProxy(model)end)
    end
    function self:releaseCharge(key)
        local charge=self.charge
        if not charge or charge.key~=key then return false end
        if self.renderRoot then self:aimAt(player:GetMouse().Hit.Position,self.aimRange or 90,self.aimPlanar)end
        self.charge=nil
        local now=os.clock();self.cooldowns[key]=now+self.durations[key]
        self.busyUntil=now+.85;self.activeUntil=now+1.2
        local ok,message=pcall(charge.release)
        if not ok then report(message)end
        return ok
    end
    local function charge(key,held,tapDelay,release)
        local entry={key=key,release=release};self.charge=entry
        self.cooldowns[key]=math.huge;self.busyUntil=math.huge;self.activeUntil=math.huge
        later(held and self.inputHeld[key]and 12 or tapDelay,function()
            if self.charge==entry then self:releaseCharge(key)end
        end)
    end
    function self:visual()if not self.render then makeRender()end;return self.render,self.renderRoot end
    function self:rebuildVisual()makeRender();return self.render,self.renderRoot end
    function self:playVisual(name,looped)return play(name,looped)end
    function self:deferVisual(delay,callback)return later(delay,callback)end
    function self:workVisual(callback)return worker(callback)end
    function self:dashVisual(goal,duration)return dash(goal,duration)end
    function self:chargeVisual(key,held,tapDelay,release)return charge(key,held,tapDelay,release)end
    function self:cast(key,held)
        if not current()or not Preview.keys[key]then return false end
        local now=os.clock()
        if now<(self.cooldowns[key]or 0)or now<(self.busyUntil or 0)then return false end
        if key=="V"and not self.transformed and self.meter<100 then
            if notify then notify("Kitsune: cần đầy thanh đuôi để biến hình")end;return false
        end
        local duration=Preview.cooldown(self.metadata,key,self.tool,player.Character,self.transformed)
        self.durations[key]=duration;self.cooldowns[key]=now+duration
        local locked=key=="M1"and .3 or key=="V"and 1 or key=="X"and self.transformed and 1.4 or .85
        self.busyUntil=now+locked;self.activeUntil=now+(key=="M1"and .65 or locked+.35)
        worker(function()
            if not current()then return end
            if key=="V"then
                Preview.transform(self,makeRender)
                if self.transformed then self.meter=math.max(0,self.meter-Preview.meterCost.V)end
                emit(self.transformed and "V"or "Untransform",{Player=player,Root=self.renderRoot,Toggle=true})
                if self.transformed then play("KitsuneIdle",true)end
            else
                if not self.render then makeRender()end
                local root=self.renderRoot
                local planar=key=="F"or key=="X"or key=="M1"or key=="Z"and self.transformed
                local range=key=="M1"and 12 or key=="F"and 40 or key=="X"and 36 or 90
                self.aimRange=range;self.aimPlanar=planar;self.aimTrackUntil=key=="M1"and now+.3 or nil
                local goal,hit=self:aimAt(player:GetMouse().Hit.Position,range,planar)
                local payload=Preview.payload(player,root,goal,self.transformed==true)
                payload.raycastHitSomething=hit~=nil
                local target=hit and hit.Instance:FindFirstAncestorOfClass("Model")
                local landed=target and target:FindFirstChildOfClass("Humanoid")~=nil
                -- shortcut: local contact grants meter; server damage scaling is unavailable in a visual preview.
                local cost=self.transformed and key=="C"and 25 or Preview.meterCost[key]or 0
                self.meter=math.clamp(self.meter+(landed and 5 or -cost),0,100)
                local prefix=self.transformed and "Kitsune"or "CharKitsune"
                if key=="M1"then
                    self.comboIndex=Preview.combo(self.comboIndex,now-self.lastM1);self.lastM1=now
                    payload.index=self.comboIndex;payload.playerOnGround=player.Character.Humanoid.FloorMaterial~=Enum.Material.Air
                    play(prefix.."M1_"..self.comboIndex)
                    if self.skin then later(.1,function()emit("M1Combo",payload)end)
                    else emit("M1Combo",payload)end
                elseif key=="Z"then
                    if self.transformed then
                        play("KitsuneZSpinMiss");emit("ZTransformed",payload);dash(payload.goalPos,payload.dashFor)
                    else
                        local hold=Instance.new("BoolValue",self.tool);hold.Value=true;table.insert(self.holds,hold)
                        play("CharKitsuneZCharge");emit("ZCharge",{player=player,hrp=root,holding=hold})
                        charge(key,held,.3,function()
                            hold.Value=false;play("CharKitsuneZFire")
                            payload=Preview.payload(player,root,self.aimGoal,false)
                            for index=1,3 do local shot=table.clone(payload);shot.index=index;emit("Z",shot)end
                            later(1,function()hold:Destroy()end)
                        end)
                    end
                elseif key=="X"then
                    if self.transformed then
                        play("KitsuneXForward")
                        local model,proxy=makeProxy()
                        emit("XTransformed",{player=player,ID=2,Character=model,LookCF=proxy.CFrame,Distance=36,Duration=.4})
                        later(.45,function()
                            if not landed then finishProxy(model);return end
                            play("KitsuneXUpward")
                            local origin=proxy.Position
                            emit("XTransformed",{player=player,ID=3,Character=model,
                                RiseCF=CFrame.lookAt(origin,origin+Vector3.yAxis,Vector3.zAxis),
                                FallCF=CFrame.lookAt(origin+Vector3.yAxis*12,origin,Vector3.zAxis),
                                RiseDistance=12,FallDistance=12,RiseDuration=.25,FallDuration=.35,
                                Timestamp=workspace:GetServerTimeNow(),Grounded=true})
                            later(.65,function()
                                play("KitsuneXLand");emit("XTransformed",{player=player,ID=4,CFrame=proxy.CFrame})
                                finishProxy(model)
                            end)
                        end)
                    else
                        play("CharKitsuneXFire1")
                        local delta=payload.goalPos-payload.originPos
                        local direction=delta.Unit
                        local points={}
                        for index=0,3 do
                            local position=payload.originPos+direction*delta.Magnitude*index/3
                                +root.CFrame.RightVector*(index==1 and 3 or index==2 and -3 or 0)
                            points[#points+1]=CFrame.lookAt(position,position+direction)
                        end
                        emit("X",{player=player,ID=2,DashPoints=points,DurationPer=.12})
                        later(.5,function()emit("X",{player=player,ID=3,CFrame=points[#points]})end)
                    end
                elseif key=="C"then
                    local hold=Instance.new("BoolValue",self.tool);hold.Value=true;table.insert(self.holds,hold)
                    play(prefix.."CCharge")
                    emit("CCharge",{player=player,hrp=root,holding=hold,transformed=self.transformed==true,cSkill=true,mutated=false})
                    charge(key,held,.4,function()
                        payload=Preview.payload(player,root,self.aimGoal,self.transformed==true)
                        hold.Value=false;play(prefix.."CFire");emit("C",payload)
                        later(1,function()hold:Destroy()end)
                    end)
                elseif key=="F"then
                    play(self.transformed and "KitsuneFDash"or "CharKitsuneFLeap")
                    emit(self.transformed and "FTransformed"or "F",payload)
                    dash(payload.goalPos,payload.dashFor)
                    later(.5,function()play(prefix.."FSlash")end)
                end
            end
            if current()then
                self.tool:SetAttribute("BloxCatalogLastLocalSkill",key)
                self.tool:SetAttribute("BloxCatalogCombatError",nil)
            end
        end)
        return true
    end
    function self:stopRender()
        if driver then driver:stop(self)end
        self.epoch+=1
        self.charge=nil;self.busyUntil=0;table.clear(self.inputHeld)
        for key,deadline in pairs(self.cooldowns)do if deadline==math.huge then self.cooldowns[key]=os.clock()+self.durations[key]end end
        for _,hold in ipairs(self.holds)do hold.Value=false;hold:Destroy()end;table.clear(self.holds)
        for thread in pairs(self.workers)do pcall(task.cancel,thread)end;table.clear(self.workers)
        for model in pairs(self.proxies)do model:Destroy()end;table.clear(self.proxies);self.dashRoot=nil
        self.transformed=false;self.activeTrack=nil;destroyRender()
        restoreUI()
    end
    function self:detach()
        self:stopRender();actions:UnbindAction(action)
        for _,connection in ipairs(self.connections)do connection:Disconnect()end;table.clear(self.connections)
        self.tool=nil;self.onStateChanged=nil;self.tailState=nil;self.meter=0;self.skin=nil
    end
    function self:attach(tool,metadata,skin)
        self:detach();self.tool=tool;self.metadata=metadata;self.skin=skin;self.closed=false;self.busyUntil=0;self.meter=100;table.clear(self.cooldowns)
        assert(tool:GetAttribute("BloxCatalogAbility")and tool:GetAttribute("BloxCatalogOwned"),"Only local ability previews")
        actions:BindActionAtPriority(action,function(_,state,key)
            if not current()or input:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
            if key.UserInputType==Enum.UserInputType.MouseButton1 then
                local mouse=input:GetMouseLocation()
                for _,gui in ipairs(player.PlayerGui:GetGuiObjectsAtPosition(mouse.X,mouse.Y))do
                    if gui:IsA("GuiButton")or gui:IsA("TextBox")or gui.Active then return Enum.ContextActionResult.Pass end
                end
            end
            local name=key.UserInputType==Enum.UserInputType.MouseButton1 and "M1"or key.KeyCode.Name
            if driver and driver.keys and not driver.keys[name]then return Enum.ContextActionResult.Pass end
            if state==Enum.UserInputState.Begin then self.inputHeld[name]=true;self:cast(name,true)
            elseif state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then self.inputHeld[name]=nil;self:releaseCharge(name)end
            return Enum.ContextActionResult.Sink
        end,false,10001,Enum.UserInputType.MouseButton1,Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V,Enum.KeyCode.F)
        table.insert(self.connections,tool.Unequipped:Connect(function()self:stopRender()end))
        table.insert(self.connections,run.RenderStepped:Connect(function(dt)
            local now=os.clock();if not driver then self.meter=Preview.advanceMeter(self.meter,dt,self.transformed)end
            if not current()then
                if driver then driver:update(self,dt)end
                self:updateTailState();restoreUI();return
            end
            self:updateUI(now)
            if not self.render then if driver then driver:update(self,dt)end;return end
            local body,_,ready=sourceFor()
            if Preview.sourceChanged(self,body or player.Character,ready)and now>=(self.busyUntil or 0)then makeRender()end
            local character=player.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
            if not current()or not root then self:stopRender();return end
            if self.charge or now<(self.aimTrackUntil or 0)then
                self:aimAt(player:GetMouse().Hit.Position,self.aimRange or 90,self.aimPlanar)
            end
            local source=self.transformed and self.render or sourceFor()
            if not self.transformed and source~=self.renderSource then self:stopRender();return end
            if self.borrowed and (not self.render.Parent or source~=self.render)then self:stopRender();return end
            local frame=Preview.displayFrame(character,source)
            if self.aimYaw then frame=CFrame.new(frame.Position)*self.aimYaw end
            frame=self.dashRoot and self.dashRoot.Parent and self.dashRoot.CFrame or frame
            if driver then frame=driver:frame(self,frame,dt)end
            if self.borrowed then self.render:SetAttribute("BloxCatalogCombatFrame",frame)
            else Preview.place(self.render,self.renderRoot,frame)end
            hideSource()
            if self.auraDisplay then
                if now-(self.auraRefreshAt or 0)>.1 then self.auraDisplay:refresh();self.auraRefreshAt=now end
                self.auraDisplay:sync()
            end
            if driver then driver:update(self,dt)end
            if os.clock()>(self.activeUntil or 0)then
                if self.transformed and self.meter<=0 then
                    self.transformed=false;makeRender();emit("Untransform",{Player=player,Root=self.renderRoot,Toggle=true})
                end
                if self.transformed then
                    if driver then driver:locomotion(self,root,now)else
                        local moving=root.AssemblyLinearVelocity.Magnitude>2
                        local name=moving and "KitsuneRun"or "KitsuneIdle"
                        if self.idleName~=name then self.idleName=name;play(name,true)end
                    end
                else self.activeTrack=nil;destroyRender()end
            end
        end))
        tool:SetAttribute("BloxCatalogLocalCombat",true)
    end
    function self:close()self:detach();self.closed=true end
    return self
end
return Preview
