local KitsunePreview = require(script.Parent.KitsunePreview)
local Preview=KitsunePreview
local Sword={keys={M1=true,Z=true,X=true}}
function Sword.icon()
    return {icon="rbxassetid://126465832526701",iconRectOffset={153,457},iconRectSize={150,150}}
end
function Sword.combo(previous,elapsed)return elapsed>.75 and 1 or previous%4+1 end
function Sword.attackSpeed(move,character,cooldownScale)
    return (move.SpeedMult or 1)*(character:GetAttribute("AttackSpeedMultiplier")or 1)/cooldownScale
end
function Sword.trails(model,enabled)
    local count=0
    local right=model:FindFirstChild("Right");local handle=right and right:FindFirstChild("Handle")
    for _,node in ipairs(handle and handle:GetChildren()or {})do if node:IsA("Trail")then
        if not enabled then node:Clear()end
        node.Enabled=enabled;count+=1
    end end
    return count
end
function Sword.hasAura(character)return character and character:FindFirstChild("HasBuso")~=nil end
function Sword.grip(body,native)
    if native then return native end
    local attachment=body:FindFirstChild("RightGripAttachment")
    return attachment and attachment.CFrame or CFrame.new(0,-body.Size.Y/2,0)*CFrame.Angles(-math.pi/2,0,0)
end
function Sword.backPose(body,centerToHandle)
    local attachment=body:FindFirstChild("BodyBackAttachment")
    local back=attachment and attachment.Position or Vector3.new(0,0,body.Size.Z/2)
    -- shortcut: calibrated to the Dark Blade reference image; a streamed native dummy takes precedence.
    return CFrame.new(back+Vector3.new(0,-body.Size.Y*.25,.12))*CFrame.Angles(0,0,math.rad(120))*CFrame.Angles(0,math.pi,0)*centerToHandle
end
function Sword.endpoint(frame,point,distance,planar)
    local near=Preview.aim(frame,point,distance,planar)
    return frame.Position+(near-frame.Position).Unit*distance
end
function Sword.slicePath(stage,origin,goal)
    if stage==3 then return origin,goal end
    return goal,goal+(goal-origin).Unit
end
function Sword.setHeld(weapon,held)
    for _,entry in ipairs(weapon.parts)do
        if entry.hidden then
            entry.part.Transparency=held and 1 or 0
        end
    end
    if not held then Sword.trails(weapon.model,false)end
end
function Sword.auraColor(stage,color)return stage==3 and Color3.new(1,1,1)or color end
function Sword.combat(native)
    if type(native)=="table"and native.Lvl and native.Cooldown and native.Cost and native.Cap then return native end
    -- shortcut: unloaded legacy movesets use local preview timings; prefer streamed data when available.
    return {Lvl={Z=1,X=50},Cooldown={Z=8.5/1.5,X=13/1.5},Cost={Z=20,X=40},Cap=600}
end
function Sword.cooldown(metadata,key,tool,character)
    local base=metadata.Cooldown[key];if type(base)=="function"then base=base(tool)end
    assert(type(base)=="number"and base>=0 and base<math.huge,"Missing Dark Blade cooldown")
    local reduction=(character:GetAttribute("SwordCooldown")or 0)+(character:GetAttribute("AllCooldown")or 0)
        +(character:GetAttribute("Sword"..key.."Cooldown")or 0)
    return base*1.5*(tool:GetAttribute("Cooldown"..key)or 1)*math.clamp(1-reduction,0,1)
end
function Sword.model(source)
    assert(source and #source:GetDescendants()<=512,"Invalid Dark Blade display model")
    assert(source:FindFirstChild("Right")and source.Right:FindFirstChild("Handle"),"Dark Blade grip unavailable")
    local model=source:Clone();local right=model:FindFirstChild("Right")
    local handle=right and right:FindFirstChild("Handle")
    assert(handle and handle:IsA("BasePart"),"Dark Blade grip unavailable")
    local bounds=source:GetBoundingBox()
    local weapon={model=model,parts={},centerToHandle=CFrame.new(-bounds.Position)*source.Right.Handle.CFrame}
    model.Name="BloxCatalogDarkBladeVisual";model:SetAttribute("BloxCatalogOwned",true)
    local nodes=model:GetDescendants();table.insert(nodes,model)
    for _,node in ipairs(nodes)do
        local blade=node:IsA("BasePart")and (game.CollectionService:HasTag(node,"Blade")or node.Name:lower():match("^blade")~=nil)
        for _,tag in ipairs(game.CollectionService:GetTags(node))do game.CollectionService:RemoveTag(node,tag)end
        if node:IsA("LuaSourceContainer")or node:IsA("RemoteEvent")or node:IsA("RemoteFunction")or node:IsA("UnreliableRemoteEvent")then node:Destroy()
        elseif node:IsA("BasePart")then
            node.Anchored=true;node.CanCollide=false;node.CanTouch=false;node.CanQuery=false
            local hidden=node.Name=="Hidden"or node:FindFirstAncestor("Hidden")~=nil
            if hidden then node.Transparency=1 end
            local motor
            for _,joint in ipairs(node:GetChildren())do if joint:IsA("Motor6D")and joint.Part1==node and joint.Part0 and joint.Part0:IsDescendantOf(model)then motor=joint;break end end
            table.insert(weapon.parts,{part=node,offset=handle.CFrame:ToObjectSpace(node.CFrame),motor=motor,blade=blade,hidden=hidden,
                rootOffset=motor and handle.CFrame:ToObjectSpace(motor.Part0.CFrame)})
        end
    end
    return weapon
end
function Sword.new(player,sourceFor,prepare,notify,syncBody)
    local storage=game.ReplicatedStorage
    local run=game:GetService("RunService")
    local renderName="BloxCatalogDarkBlade_"..game:GetService("HttpService"):GenerateGUID(false)
    local driver={label="Dark Blade",keys=Sword.keys,effects={},hidden={},suppressed={},ownedRender=true}
    local actor=Preview.new(player,sourceFor,notify,driver)
    local attach,detach=actor.attach,actor.detach
    function driver:animation(name)return name end
    function driver:updateUI()end
    function driver:frame(a,frame)
        if a.activeTrack and a.activeTrack.Looped then a.aimYaw=nil end
        return frame
    end
    function driver:clearAura()
        if self.auraCleanup then self.auraCleanup();self.auraCleanup=nil end
        for _,node in ipairs(self.auraNodes or {})do if node.Parent then node:Destroy()end end
        self.auraNodes=nil;self.auraState=nil
    end
    function driver:stop(a)
        self:clearAura()
        if a.tool then a.tool:SetAttribute("BloxCatalogAuraActive",false)end
        if self.weapon then Sword.trails(self.weapon.model,false)end
    end
    function driver:aura(a,held)
        local character=player.Character
        local enabled=held and Sword.hasAura(character)
        local value=player:FindFirstChild("BusoColor")
        local color=Sword.auraColor(self.stage,value and value.Value or Color3.new())
        local state=enabled and tostring(color)or "off"
        if self.auraState==state then return end
        self:clearAura();self.auraState=state
        a.tool:SetAttribute("BloxCatalogAuraActive",false)
        if not enabled then return end
        local before={};for _,node in ipairs(self.weapon.model:GetDescendants())do before[node]=true end
        for _,entry in ipairs(self.weapon.parts)do if entry.blade then game.CollectionService:AddTag(entry.part,"Blade")end end
        local ok,cleanup=pcall(function()
            local scripts=player:FindFirstChild("PlayerScripts");local visuals=scripts and scripts:FindFirstChild("AuraVisuals")
            return require(assert(visuals and visuals:FindFirstChild("AuraifyWeapon"),"Native haki visuals unavailable"))(self.weapon.model,color,"Base")
        end)
        for _,entry in ipairs(self.weapon.parts)do if entry.blade then game.CollectionService:RemoveTag(entry.part,"Blade")end end
        self.auraNodes={}
        for _,node in ipairs(self.weapon.model:GetDescendants())do if not before[node]then
            table.insert(self.auraNodes,node)
            if node:IsA("BasePart")then node.CanCollide=false;node.CanTouch=false;node.CanQuery=false end
        end end
        if ok then self.auraCleanup=cleanup;a.tool:SetAttribute("BloxCatalogAuraError",nil)
        else a.tool:SetAttribute("BloxCatalogAuraError",tostring(cleanup))end
        a.tool:SetAttribute("BloxCatalogAuraActive",ok);a.tool:SetAttribute("BloxCatalogAuraColor",color)
    end
    function driver:update(a)
        if not self.weapon then return end
        if not a.tool or not a.tool.Parent then self.weapon.model.Parent=nil;return end
        local held=a.tool.Parent==player.Character
        self.weapon.model.Parent=workspace.CurrentCamera
        if self.held~=held then
            self.held=held;Sword.setHeld(self.weapon,held)
            local sequence=self.definitions.darkblade.EquipAnimation[held and "Equip"or "Unequip"]
            for _,step in ipairs(sequence.AnimationSequence)do if step.Animate then step.Animate(self.weapon.model)end end
        end
        if held then
            if not a.render then a:visual()end
            if not a.charge and os.clock()>=(a.busyUntil or 0)and (not a.activeTrack or not a.activeTrack.IsPlaying or a.activeTrack.Looped or os.clock()>(a.activeUntil or 0))then
                local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local velocity=root and root.AssemblyLinearVelocity or Vector3.zero
                local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
                local name=speed>24 and "NPC_Run_darkblade"or speed>2 and "NPC_Walk_darkblade"or "NPC_Idle_darkblade"
                if a.idleName~=name then a.idleName=name;a:playVisual(name,true)end
                a.activeUntil=math.huge
            end
        end
        local display=a.render or sourceFor()or player.Character
        if not held then display=Preview.activeVisual(display)end
        local head=display and display:FindFirstChild("Head")
        if not held and head and head.LocalTransparencyModifier>=.99 then self.weapon.model.Parent=nil;return end
        local body=display and display:FindFirstChild(held and "RightHand"or "UpperTorso")
            or display and display:FindFirstChild(held and "Right Arm"or "Torso")
        if not body then self.weapon.model.Parent=nil;return end
        for _,model in ipairs({player.Character,display})do if model then
            local roots=model:GetChildren();local worn=model:FindFirstChild("WornItems")
            if worn then for _,node in ipairs(worn:GetChildren())do table.insert(roots,node)end end
            for _,node in ipairs(roots)do
                local name=node:GetAttribute("WeaponName")
                local definition=type(name)=="string"and self.definitions[name:gsub("%s",""):lower()]
                if definition and definition.WeaponType=="Sword"or self.replaced[name]then
                    if not self.suppressed[node]then self.suppressed[node]={value=node:GetAttribute("BloxCatalogVisualHidden")}end
                    node:SetAttribute("BloxCatalogVisualHidden",true)
                    Preview.hideAppearance(node,self.hidden,true)
                end
            end
        end end
        self.weapon.model.Parent=workspace.CurrentCamera
        local offset=held and Sword.grip(body,self.grip)or self.back or Sword.backPose(body,self.weapon.centerToHandle)
        for _,entry in ipairs(self.weapon.parts)do
            local motor=entry.motor
            entry.part.CFrame=body.CFrame*offset*(motor and entry.rootOffset*motor.C0*motor.Transform*motor.C1:Inverse()or entry.offset)
        end
        self:aura(a,held)
    end
    function driver:effect(path,payload)
        if not self.effects[path]then
            local node=storage.EffectContainer
            for name in path:gmatch("[^.]+")do node=assert(node:FindFirstChild(name),"Missing native Dark Blade FX: "..path)end
            self.effects[path]=require(node)
        end
        self.effects[path](payload)
    end
    function driver:push(velocity,duration)
        require(storage.Util).BodyMover.new(player.Character):Create("BodyVelocity",{Duration=duration,Velocity=velocity})
    end
    function driver:emit(a,path,payload)
        local tool,epoch=a.tool,a.epoch
        task.defer(function()
            if a.tool~=tool or a.epoch~=epoch then return end
            -- Native FX owns child coroutines; allow its stop flag to run after the body is replaced.
            local ok,message=pcall(self.effect,self,path,payload)
            if not ok and a.tool==tool and a.epoch==epoch then tool:SetAttribute("BloxCatalogCombatError",tostring(message))end
        end)
    end
    function actor:attach(tool,metadata,originals)
        self:detach()
        local source=prepare()
        local weapon=Sword.model(source)
        local ok,message=pcall(function()
            driver.definitions=require(storage.Modules.WeaponData);driver.moves=driver.definitions.darkblade.Moveset.Basic
            assert(#driver.moves==4,"Dark Blade combo changed")
            driver.replaced={};for _,saved in ipairs(originals or {})do driver.replaced[saved.tool.Name]=true end
            driver.grip=nil;driver.back=nil;driver.held=nil
            local shared=require(storage.SharedComponents.WeaponToolShared)
            for _,value in pairs(debug.getupvalues(shared._rescaleTool))do
                local poses=type(value)=="table"and value["Dark Blade"]
                if type(poses)=="table"and poses.Equipped and poses.Equipped.Right and poses.Unequipped and poses.Unequipped.Right then
                    driver.grip,driver.back=poses.Equipped.Right,poses.Unequipped.Right
                end
            end
            tool:SetAttribute("BloxCatalogNativePoseReady",driver.grip~=nil and driver.back~=nil)
            tool:SetAttribute("BloxCatalogPoseReference",driver.back and "Dark Blade native"or "Dark Blade reference image")
            tool:SetAttribute("BloxCatalogBackPoseReady",true)
            driver.stage=tool:GetAttribute("BloxCatalogDarkBladeStage")or 1
            if driver.stage==3 then for _,entry in ipairs(weapon.parts)do
                local part=entry.part
                if part.Name:lower():find("rune",1,true)or part.Name:lower():find("runa",1,true)or part.Name:lower():find("stone",1,true)then
                    part.Color=Color3.new(1,1,1)
                    local surface=part:FindFirstChildOfClass("SurfaceAppearance");if surface then surface.Color=Color3.new(1,1,1)end
                end
            end end
            if driver.stage==3 then for _,node in ipairs(weapon.model.Right.Handle:GetChildren())do
                if node:IsA("Trail")then node.Color=ColorSequence.new(Color3.new(1,1,1))end
            end end
            attach(self,tool,metadata);driver.weapon=weapon;driver:update(self)
            -- Refresh the combat frame, then the applied rig, before attaching the sword.
            run:BindToRenderStep(renderName,Enum.RenderPriority.Last.Value+1,function()
                if self.render and self.render.Parent and player.Character then
                    local frame=Preview.displayFrame(player.Character,self.renderSource or player.Character)
                    frame=driver:frame(self,frame)
                    if self.aimYaw then frame=CFrame.new(frame.Position)*self.aimYaw end
                    if self.borrowed then self.render:SetAttribute("BloxCatalogCombatFrame",frame)
                    else Preview.place(self.render,self.renderRoot,frame)end
                end
                if syncBody then syncBody()end
                driver:update(self)
            end)
            tool:SetAttribute("BloxCatalogM1TrailReady",Sword.trails(weapon.model,false)>0)
            tool:SetAttribute("BloxCatalogHotbarOnly",nil)
        end)
        if not ok then run:UnbindFromRenderStep(renderName);weapon.model:Destroy();detach(self);error(message)end
    end
    function actor:detach()
        run:UnbindFromRenderStep(renderName)
        detach(self)
        if driver.weapon then driver.weapon.model:Destroy();driver.weapon=nil end
        for node,saved in pairs(driver.suppressed)do if node.Parent then node:SetAttribute("BloxCatalogVisualHidden",saved.value)end end
        table.clear(driver.suppressed)
        Preview.restoreAppearance(driver.hidden)
        self.comboIndex=0;self.lastM1=-math.huge;self.swingId=0
        self.swordHold=nil
    end
    function actor:cast(key,held)
        if not self.tool or self.tool.Parent~=player.Character or self.closed or not Sword.keys[key]then return false end
        local now=os.clock()
        if now<(self.cooldowns[key]or 0)or now<(self.busyUntil or 0)then return false end
        local duration=key=="M1"and .3 or Sword.cooldown(self.metadata,key,self.tool,player.Character)
        self.durations[key]=duration;self.cooldowns[key]=now+duration
        self.busyUntil=now+(key=="M1"and .3 or .65);self.activeUntil=now+1.2
        self:workVisual(function()
            local _,root=self:visual();driver:update(self)
            self.aimRange=key=="M1"and 12 or key=="Z"and 28 or 180;self.aimPlanar=key~="X"
            self:aimAt(player:GetMouse().Hit.Position,self.aimRange,self.aimPlanar)
            if key=="M1"then
                self.comboIndex=Sword.combo(self.comboIndex,now-self.lastM1);self.lastM1=now
                local move=driver.moves[self.comboIndex]
                local track=self:playVisual(move.AnimationId)
                local speed=Sword.attackSpeed(move,player.Character,require(storage.Modules.FruitM1Speed).getWeaponCooldownScale(player.Character,"Sword"))
                track:AdjustSpeed(speed)
                if track.Length>0 then
                    local length=track.Length/speed
                    self.busyUntil=now+length*.8;self.activeUntil=now+length+.15
                    self.durations.M1=length*.8;self.cooldowns.M1=self.busyUntil
                end
                require(storage.Util.CameraShaker):Shake(require(storage.Util.CameraShaker.Main).Presets.CombatBump)
                self.aimTrackUntil=now+.2
                self.swingId+=1;local swing=self.swingId
                -- The View prefab can omit the native M1 trail; never replace it with a different sword's slash.
                Sword.trails(driver.weapon.model,true)
                self:deferVisual(self.comboIndex==4 and math.max(.1,track.Length/(move.SpeedMult or 1)*.7)or .75,function()
                    if self.swingId==swing then Sword.trails(driver.weapon.model,false)end
                end)
                self:deferVisual(driver.definitions.darkblade.VFXDelay or move.VFXDelay or .25,function()
                    for _,node in ipairs(driver.weapon.model:GetDescendants())do
                        if node:IsA("ParticleEmitter")and node.Name=="HitEffect"then node:Emit(node:GetAttribute("EmitCount")or 1)end
                    end
                end)
                self:deferVisual(move.PushDelay or .2,function()
                    require(storage.Util).Sound:Play(driver.definitions.darkblade.SwingSound or "SwordSwing",root)
                    if move.PushForce then
                        driver:push(root.CFrame.LookVector*move.PushForce,.15)
                    end
                end)
            else
                local function release()
                    if self.swordHold then self.swordHold.Value=false;self.swordHold=nil end
                    local distance=key=="Z"and 28 or 180
                    local goal=self:aimAt(Sword.endpoint(root.CFrame,player:GetMouse().Hit.Position,distance,key=="Z"),distance,key=="Z")
                    local origin=root.Position;local delta=goal-origin
                    local payload={player=player,hrp=root,origin=origin,fireDir=delta.Unit,Stage=driver.stage}
                    self:playVisual(key=="Z"and "DarkBladeZ"or "DarkBladeX")
                    if key=="Z"then
                        local charged=driver.stage==3 and held and os.clock()-now>=.25
                        if charged then
                            local nativeRoot=player.Character.HumanoidRootPart
                            local destination=nativeRoot.Position+delta
                            driver:effect("WeaponReworks.DarkBladeDash",{hrp=nativeRoot,cframe=CFrame.lookAt(destination,destination+delta.Unit)})
                        end
                        payload.startSlicesPosition,payload.endSlicesPosition=Sword.slicePath(driver.stage,origin,goal);payload.duration=.6
                        driver:emit(self,"Yoru2.SphereSlicesV"..driver.stage,payload)
                    else
                        local charged=driver.stage==3 and held and os.clock()-now>=.35
                        distance=charged and 300 or 180
                        goal=self:aimAt(Sword.endpoint(root.CFrame,player:GetMouse().Hit.Position,distance,false),distance,false)
                        local direction=(goal-origin).Unit;local muzzle=math.min(10,math.max(0,(goal-origin).Magnitude-.1))
                        payload.origin=origin+direction*(muzzle-10)
                        payload.fireDir=direction;payload.targetPos=goal;payload.specialActivated=charged==true
                        payload.fliesFor=math.max(.05,(goal-origin-direction*muzzle).Magnitude/(charged and 300 or 180))
                        payload.ClockTime=require(storage.Util).MasterClock:GetTime()
                        driver:effect("Yoru2.InitialSlash",payload)
                        driver:emit(self,"Yoru2.SlashV"..driver.stage,payload)
                    end
                end
                if key=="Z"and driver.stage==3 and held then
                    self:chargeVisual(key,held,.25,release)
                    self:deferVisual(.26,function()self:releaseCharge(key)end)
                elseif key=="X"and driver.stage==3 then
                    local track=self:playVisual("DarkBladeXCharge");track.Looped=true
                    local hold=Instance.new("BoolValue",root);hold.Value=true;table.insert(self.holds,hold);self.swordHold=hold
                    local tool,epoch=self.tool,self.epoch
                    task.spawn(function()
                        local ok,message=pcall(driver.effect,driver,"WeaponReworks.DarkBladeHeld",{hrp=root,player=player,chargeTime=.4,skill1Held=hold,special=driver.stage==3})
                        if not ok and self.tool==tool and self.epoch==epoch then tool:SetAttribute("BloxCatalogCombatError",tostring(message))end
                    end)
                    self:chargeVisual(key,held,.35,release)
                else release()end
            end
            self.tool:SetAttribute("BloxCatalogLastLocalSkill",key);self.tool:SetAttribute("BloxCatalogCombatError",nil)
        end)
        return true
    end
    return actor
end
return Sword
