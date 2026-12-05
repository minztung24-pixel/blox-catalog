local KitsunePreview = require(script.Parent.KitsunePreview)
local DarkBladePreview = require(script.Parent.DarkBladePreview)
local PortableModels = require(script.Parent.PortableModels)
local Preview,Sword=KitsunePreview,DarkBladePreview
local Combat={}
function Combat.supports(id)return id==1240 or id==1238 end
function Combat.combat(id,native)
    if type(native)=="table"and type(native.Lvl)=="table"and type(native.Cooldown)=="table"and type(native.Cost)=="table"
        and type(native.Cap)=="number"and type(native.Lvl.Z)=="number"and type(native.Lvl.X)=="number"
        and (id~=1240 or type(native.Lvl.C)=="number")then return native end
    -- Captured from the owned Skull Guitar's COMBAT_DATA; new accounts do not stream this table.
    if id==1238 then return {Lvl={X=300,TAP=1,Z=150},Cap=300,Cooldown={X=9,TAP=1,Z=7},Cost={X=40,TAP=20,Z=20}}end
    -- shortcut: unloaded Godhuman uses preview timings until its native moveset is streamed.
    if id==1240 then return {Lvl={Z=125,X=250,C=350},Cooldown={Z=8/1.5,X=10/1.5,C=17/1.5},Cost={Z=30,X=40,C=50},Cap=600}end
    return native
end
function Combat.cooldown(metadata,key,tool,character,kind)
    if key=="M1"then return kind=="Gun"and 1.5 or .3 end
    local value=metadata.Cooldown[key]
    if type(value)=="function"then value=value(tool)end
    assert(type(value)=="number"and value>=0 and value<math.huge,"Missing combat cooldown")
    local reduction=(character:GetAttribute(kind.."Cooldown")or 0)+(character:GetAttribute("AllCooldown")or 0)
    return value*1.5*math.clamp(1-reduction,0,1)
end
local gunGrip=CFrame.new(-1.5285577774,-.8353595734,-.2120666504,-.1632519513,-.9730014801,.1631472558,.9860206246,-.1553221792,.0603208244,-.033351928,.1707140505,.9847560525)
local gunBack=CFrame.new(-.2449951172,.1090087891,.6269989014,-.7071342468,-.7070792913,0,-.7070792913,.7071342468,0,0,0,-1)
function Combat.new(player,sourceFor,notify,syncBody,archive)
    local storage=game.ReplicatedStorage
    local run=game:GetService("RunService")
    local retained
    local driver={ownedRender=true,label="Combat",keys={M1=true,Z=true,X=true,C=true},effects={},hidden={},suppressed={}}
    local actor=Preview.new(player,sourceFor,notify,driver)
    local baseAttach,baseDetach=actor.attach,actor.detach
    local renderName="BloxCatalogCombat_"..game.HttpService:GenerateGUID(false)
    function driver:animation(name)return name end
    function driver:updateUI()end
    function driver:push(goal,duration)
        local root=assert(player.Character and player.Character:FindFirstChild("HumanoidRootPart"))
        local delta=goal-root.Position
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={player.Character,workspace.CurrentCamera,workspace:FindFirstChild("_WorldOrigin")}
        local hit=workspace:Raycast(root.Position,delta,params)
        if hit then delta=delta.Unit*math.max(0,hit.Distance-2)end
        require(storage.Util).BodyMover.new(player.Character):Create("BodyVelocity",{Duration=duration,Velocity=delta/duration})
    end
    function driver:frame(a,frame)
        if not a.charge and (a.activeTrack and a.activeTrack.Looped or os.clock()>=(a.activeUntil or 0))then a.aimYaw=nil end
        return a.aimYaw and CFrame.new(frame.Position)*a.aimYaw or frame
    end
    function driver:stop()
        Preview.restoreAppearance(self.hidden)
        for node,saved in pairs(self.suppressed)do if node.Parent then node:SetAttribute("BloxCatalogVisualHidden",saved.value)end end
        table.clear(self.suppressed)
    end
    function driver:effect(path,payload)
        local node=storage.EffectContainer
        for name in path:gmatch("[^.]+")do node=assert(node:FindFirstChild(name),"Missing native effect "..path)end
        -- Native effects spawn workers which must use normal client script permissions.
        local identity=type(getthreadidentity)=="function"and getthreadidentity()
        if identity and type(setthreadidentity)=="function"then setthreadidentity(2)end
        local ok,message=pcall(function()
            self.effects[path]=self.effects[path]or require(node)
            if path:find("SoulGuitar.",1,true)and not self.lightningReady then
                -- Initialize the native heartbeat's lazy Global cache on a normal client thread.
                local visited={}
                local function prime(callback,depth)
                    if visited[callback]or depth>3 then return end;visited[callback]=true
                    for _,value in pairs(debug.getupvalues(callback))do if type(value)=="function"then
                        if debug.info(value,"n")=="updateBranches"then value();self.lightningReady=true;return end
                        prime(value,depth+1);if self.lightningReady then return end
                    end end
                end
                prime(require(storage.Util.LightningBolt2).new,0)
                assert(self.lightningReady,"Native lightning initialization unavailable")
            end
            self.effects[path](payload)
        end)
        if identity and type(setthreadidentity)=="function"then setthreadidentity(identity)end
        assert(ok,message)
    end
    local function emit(path,payload)
        actor:workVisual(function()driver:effect(path,payload)end)
    end
    local function gunSource()
        if not retained then retained=archive:loadAll()end
        local cache=player.PlayerGui:FindFirstChild("WeaponAssetCache")
        local native=cache and cache:FindFirstChild("SkullGuitar")
        local source=native and native:FindFirstChild("TemplateWeapon")
        if not source then
            for _,model in ipairs(retained:GetChildren())do if model:GetAttribute("VisualSourceId")=="native1238"then source=model;break end end
        end
        if not source then source=PortableModels.load("guitar");source:SetAttribute("VisualSourceId","native1238");source.Parent=retained end
        assert(source,"Game chưa tải model Skull Guitar")
        archive:save("native1238","Skull Guitar",source)
        return source
    end
    function driver:update(a)
        if not a.tool or not a.tool.Parent then return end
        local held=a.tool.Parent==player.Character
        if held and not a.render then a:visual()end
        if held and not a.charge and os.clock()>=(a.busyUntil or 0)then
            local idle=self.gun and self.definition.Moveset.OffensiveIdle.AnimationId or self.definition.Moveset.Actions.Idle.AnimationId
            local velocity=player.Character.HumanoidRootPart.AssemblyLinearVelocity
            if Vector3.new(velocity.X,0,velocity.Z).Magnitude>2 then
                local animator=player.Character.Humanoid:FindFirstChildOfClass("Animator")
                for _,track in ipairs(animator and animator:GetPlayingAnimationTracks()or {})do
                    if track.Priority.Value<=Enum.AnimationPriority.Movement.Value and track.WeightCurrent>.5 then idle=track.Animation.AnimationId end
                end
            end
            if not a.activeTrack or not a.activeTrack.IsPlaying or a.activeTrack.Looped then
                if a.idleName~=idle then a.idleName=idle;a:playVisual(idle,true)end
                a.activeUntil=math.huge
            end
        end
        if not self.weapon then return end
        local model=a.render or sourceFor()or player.Character
        if not held then model=Preview.activeVisual(model)end
        local body=model:FindFirstChild(held and "RightHand"or "UpperTorso")or model:FindFirstChild(held and "Right Arm"or "Torso")
        if not body then self.weapon.model.Parent=nil;return end
        self.weapon.model.Parent=workspace.CurrentCamera
        local offset=held and gunGrip or gunBack
        for _,entry in ipairs(self.weapon.parts)do entry.part.CFrame=body.CFrame*offset*entry.offset end
        for _,display in ipairs({player.Character,model})do
            local roots=display:GetChildren();local worn=display:FindFirstChild("WornItems")
            if worn then for _,node in ipairs(worn:GetChildren())do table.insert(roots,node)end end
            for _,native in ipairs(roots)do
                local name=native:GetAttribute("WeaponName")
                if type(name)=="string"and self.gunNames[name:gsub("%s",""):lower()]then
                    if not self.suppressed[native]then self.suppressed[native]={value=native:GetAttribute("BloxCatalogVisualHidden")}end
                    native:SetAttribute("BloxCatalogVisualHidden",true);Preview.hideAppearance(native,self.hidden,true)
                end
            end
        end
    end
    function actor:attach(tool,metadata)
        self:detach();driver.gun=tool:GetAttribute("ItemId")==1238
        driver.label=driver.gun and "Skull Guitar"or "Godhuman"
        driver.keys.C=not driver.gun
        local definitions=require(storage.Modules.WeaponData)
        driver.definition=definitions[driver.gun and "SkullGuitar"or "godhuman"]
        driver.gunNames={}
        for name,definition in pairs(definitions)do if type(name)=="string"and type(definition)=="table"and definition.WeaponType=="Gun"then driver.gunNames[name:gsub("%s",""):lower()]=true end end
        local weapon
        if driver.gun then weapon=Sword.model(gunSource());weapon.model.Name="BloxCatalogSkullGuitarVisual"end
        local ok,message=pcall(function()
            baseAttach(self,tool,metadata)
            driver.weapon=weapon
            run:BindToRenderStep(renderName,Enum.RenderPriority.Last.Value+2,function()
                if self.render and self.render.Parent then
                    local frame=Preview.displayFrame(player.Character,self.renderSource or player.Character)
                    if self.dashRoot and self.dashRoot.Parent then frame=self.dashRoot.CFrame end
                    Preview.place(self.render,self.renderRoot,driver:frame(self,frame))
                end
                if syncBody then syncBody()end
                driver:update(self)
            end)
        end)
        if not ok then self:detach();if weapon then weapon.model:Destroy()end;error(message)end
    end
    function actor:detach()
        run:UnbindFromRenderStep(renderName);baseDetach(self)
        if driver.weapon then driver.weapon.model:Destroy();driver.weapon=nil end
        self.comboIndex=0;self.lastM1=-math.huge
    end
    function actor:cast(key,held)
        if not self.tool or self.tool.Parent~=player.Character or not driver.keys[key]then return false end
        local now=os.clock()
        if now<(self.busyUntil or 0)or now<(self.cooldowns[key]or 0)then return false end
        local cooldown=Combat.cooldown(self.metadata,key,self.tool,player.Character,driver.gun and "Gun"or "Melee")
        self.durations[key]=cooldown;self.cooldowns[key]=now+cooldown
        self.tool:SetAttribute("BloxCatalogCombatError",nil)
        self.busyUntil=now+(key=="M1"and .3 or .7);self.activeUntil=now+1
        self:workVisual(function()
            local model,root=self:visual()
            self.aimRange=driver.gun and 400 or 60;self.aimPlanar=key~="X"
            local goal=self:aimAt(player:GetMouse().Hit.Position,self.aimRange,self.aimPlanar)
            local humanoid=player.Character.Humanoid
            if key=="M1"then
                if driver.gun then
                    self:playVisual(driver.definition.Moveset.Shoot.AnimationId)
                    local projectile=Instance.new("Part");projectile.Name="BloxCatalogGuitarProjectile"
                    projectile.Size=Vector3.one;projectile.Transparency=1;projectile.Anchored=true
                    projectile.CanCollide=false;projectile.CanTouch=false;projectile.CanQuery=false
                    projectile.CFrame=CFrame.lookAt(root.Position,goal);projectile.Parent=workspace.CurrentCamera
                    self.proxies[projectile]=true
                    emit("SoulGuitar.LeftClick",{player=player,projectilePart=projectile})
                    self:deferVisual(.03,function()if projectile.Parent then projectile:SetAttribute("Fired",true)end end)
                    local duration=math.max(.05,(goal-root.Position).Magnitude/180)
                    game.TweenService:Create(projectile,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=projectile.CFrame.Rotation+goal}):Play()
                    self:deferVisual(duration,function()
                        emit("SoulGuitar.LeftClickImpact",{player=player,hitPos=goal})
                        projectile:Destroy();self.proxies[projectile]=nil
                    end)
                else
                    self.comboIndex=Sword.combo(self.comboIndex,now-self.lastM1);self.lastM1=now
                    local move=driver.definition.Moveset.Basic[self.comboIndex]
                    local track=self:playVisual(move.AnimationId)
                    local speed=Sword.attackSpeed(move,player.Character,require(storage.Modules.FruitM1Speed).getWeaponCooldownScale(player.Character,"Melee"))
                    track:AdjustSpeed(speed)
                    if track.Length>0 then
                        local length=track.Length/speed;self.busyUntil=now+length*.8;self.activeUntil=now+length+.15
                        self.durations.M1=length*.8;self.cooldowns.M1=self.busyUntil
                    end
                    require(storage.Util).Sound:Play(driver.definition.SwingSound,root)
                    require(storage.Util.CameraShaker):Shake(require(storage.Util.CameraShaker.Main).Presets.CombatBump)
                end
            elseif driver.gun then
                self:playVisual("Guitar"..key.."Charge",true)
                if key=="X"then emit("SoulGuitar.XChargeUp",{player=player,origin=root.Position,hrp=root,chargeUpFor=1})end
                self:chargeVisual(key,held,key=="X"and 1 or .25,function()
                    self:playVisual("Guitar"..key.."Fire")
                    if key=="Z"then
                        emit("SoulGuitar.Z",{player=player,origin=root.Position,goalPos=self.aimGoal,beamDissipateAfter=.5,beamExtendsForTime=.35,beamDiameter=8})
                    else emit("SoulGuitar.XBeam",{player=player,origin=self.aimGoal,lastsFor=2})end
                end)
            else
                local hold=Instance.new("BoolValue",self.tool);hold.Value=true;table.insert(self.holds,hold)
                local started=os.clock()
                self:playVisual("SuperhumanV2"..key,key=="X")
                emit("SuperhumanV2."..key,{Stage=1,Character=model,Root=root,Humanoid=humanoid,HoldValue=hold,ChargeTime=.4,MinHold=.3})
                self:chargeVisual(key,held,.3,function()
                    hold.Value=false
                    local target=self.aimGoal;local direction=(target-root.Position).Unit
                    if key=="X"then
                        if os.clock()-started>.5 then
                            self:playVisual("SuperhumanV2X")
                            emit("SuperhumanV2.X",{Stage=3,Character=model,CFrame=root.CFrame,Timestamp=require(storage.Util).MasterClock:GetTime(),ClapDelay=.2,HeldScale=math.clamp(os.clock()-started,0.5,1)})
                        else
                            self:playVisual("SuperhumanV2XTap")
                            local position=Instance.new("Vector3Value",self.tool);position.Value=root.Position;self.proxies[position]=true
                            emit("SuperhumanV2.X",{Stage=2,Character=model,CFrame=root.CFrame,Lifetime=.4,Distance=(target-root.Position).Magnitude,PositionObject=position,Timestamp=require(storage.Util).MasterClock:GetTime()})
                            self:deferVisual(.4,function()position.Value=target end)
                            self:deferVisual(2,function()position:Destroy();self.proxies[position]=nil end)
                        end
                    elseif key=="Z"then
                        self:playVisual("SuperhumanV2Z")
                        emit("SuperhumanV2.Z",{Stage=2,Character=model,Root=root,Humanoid=humanoid,Duration=.35,Timestamp=require(storage.Util).MasterClock:GetTime(),Velocity=direction*120})
                        driver:push(target,.35)
                    else
                        self:playVisual("SuperhumanV2C")
                        emit("SuperhumanV2.C",{Stage=2,Char=model,TargetPosition=target,Timestamp=require(storage.Util).MasterClock:GetTime(),TravelTime=.4})
                        driver:push(target,.4)
                    end
                    self:deferVisual(1,function()
                        local index=table.find(self.holds,hold);if index then table.remove(self.holds,index)end
                        hold:Destroy()
                    end)
                end)
            end
            self.tool:SetAttribute("BloxCatalogLastLocalSkill",key)
        end)
        return true
    end
    local close=actor.close
    function actor:close()close(self);archive:close();if retained then retained:Destroy()end end
    return actor
end
return Combat
