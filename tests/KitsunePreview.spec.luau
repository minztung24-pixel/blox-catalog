return function(Preview)
    local before,after={},{}
    local actor={render={},renderSource=before,activeTrack={Looped=true,IsPlaying=true}}
    assert(Preview.sourceChanged(actor,after,true)and not Preview.sourceChanged(actor,after,false),"Apply rebuilds the preview body only after the new avatar is ready")
    actor.activeTrack.Looped=false
    assert(not Preview.sourceChanged(actor,after,true),"Changing avatar waits for an active attack instead of cutting its pose")
    local actor={transformed=false,cooldowns={V=9},busyUntil=8}
    assert(not pcall(Preview.transform,actor,function()error("missing rig")end))
    assert(not actor.transformed and actor.cooldowns.V==0 and actor.busyUntil==0,"A failed V must remain retryable without leaving the player transformed")
    Preview.transform(actor,function()end);assert(actor.transformed)
    local contactModel=Instance.new("Model");local torso=Instance.new("Part",contactModel)
    local humanoid=Instance.new("Humanoid",contactModel)
    local contacts=Preview.noContacts(contactModel)
    assert(not humanoid.EvaluateStateMachine,"The owned render's Humanoid must not restore physical collisions")
    torso.CanCollide=true;task.wait();assert(not torso.CanCollide,"Humanoid collision changes cannot push the real player")
    local late=Instance.new("Part",contactModel);task.wait();assert(not late.CanCollide,"Late effect parts remain non-colliding")
    contacts();torso.CanCollide=true;task.wait();assert(torso.CanCollide,"Render cleanup disconnects contact guards")
    contactModel:Destroy()
    local temporary=Instance.new("Model");local detached=Instance.new("Part",temporary)
    Preview.noContacts(temporary);detached.Parent=nil;temporary:Destroy()
    detached.CanCollide=true;task.wait();assert(detached.CanCollide,"Destroying a temporary V render releases its contact guards")
    detached:Destroy()
    local facing=Preview.facing(CFrame.new(0,3,0),Vector3.new(10,50,0))
    assert((facing.LookVector-Vector3.xAxis).Magnitude<.001 and facing.Position==Vector3.new(0,3,0),"Mouse facing preserves height and ignores target elevation")
    facing=Preview.facing(facing,Vector3.new(0,3,0))
    assert((facing.LookVector-Vector3.xAxis).Magnitude<.001,"A cursor on self cannot create an invalid facing")
    local appearance=Instance.new("Model");local torso=Instance.new("Part",appearance);torso.LocalTransparencyModifier=.4
    local held=Instance.new("Tool",appearance);local handle=Instance.new("Part",held)
    local trail=Instance.new("Trail",handle);trail.Enabled=true
    local flame=Instance.new("ParticleEmitter",handle);flame.Enabled=false
    local saved={};Preview.hideAppearance(appearance,saved,false)
    assert(torso.LocalTransparencyModifier==1 and handle.LocalTransparencyModifier==0 and trail.Enabled,"Human skill rendering keeps held gear")
    assert(math.abs(torso:GetAttribute("BloxCatalogBaseTransparency")-.4)<.0001,"Apply must save the body's visibility before the combat preview hides it")
    Preview.restoreAppearance(saved)
    assert(torso:GetAttribute("BloxCatalogBaseTransparency")==nil,"Closing combat clears its temporary visibility baseline")
    Preview.hideAppearance(appearance,saved,true);Preview.hideAppearance(appearance,saved,true)
    assert(torso.LocalTransparencyModifier==1 and handle.LocalTransparencyModifier==1 and not trail.Enabled,"Fox form hides the human body, held items and their FX")
    Preview.restoreAppearance(saved)
    assert(math.abs(torso.LocalTransparencyModifier-.4)<.0001 and handle.LocalTransparencyModifier==0 and trail.Enabled and not flame.Enabled,"Untransform restores each original visibility value without enabling inactive FX")
    appearance:Destroy()
    local character=Instance.new("Model");local h=Instance.new("Humanoid",character);h.HipHeight=2;h.RigType=Enum.HumanoidRigType.R15
    local rootPart=Instance.new("Part",character);rootPart.Name="HumanoidRootPart";rootPart.Size=Vector3.new(2,2,1);rootPart.CFrame=CFrame.new(0,10,0)
    local fox=Instance.new("Model");fox:SetAttribute("VisualFloorDistance",9)
    assert(Preview.displayFrame(character,fox).Y==16,"A larger fox rig compensates for the real character's smaller floor distance")
    fox:SetAttribute("VisualFloorDistance",-1.58)
    assert(math.abs(Preview.displayFrame(character,fox).Y-5.42)<.001,"A mech pivot below its soles preserves the native ground offset")
    character:Destroy();fox:Destroy()
    assert(Preview.combo(0,0)==1 and Preview.combo(4,.3)==5 and Preview.combo(5,.3)==1)
    assert(Preview.combo(3,2)==1,"Idle resets the five-hit combo")
    local root={Position=Vector3.new(0,3,0),CFrame=CFrame.new(0,3,0)}
    local payload=Preview.payload("fixture",root,root.Position,false)
    assert((payload.goalPos-payload.originPos).Magnitude==40,"A target on the character must not create a NaN direction")
    payload=Preview.payload("fixture",root,Vector3.new(1000,3,0),true)
    assert((payload.goalPos-payload.originPos).Magnitude==90 and payload.transformed)
    assert(payload.player=="fixture"and payload.hrp==root and payload.timeUntilImpact>0 and not payload.victimRoot)
    for _,key in ipairs({"M1","Z","X","C","V","F"})do assert(Preview.keys[key])end
    assert(not Preview.keys.G,"Do not capture unrelated keys")
    local model=Instance.new("Model");local part=Instance.new("Part",model);part.Name="HumanoidRootPart"
    part.CFrame=CFrame.new(0,100,0);part.PivotOffset=CFrame.new(0,8,0);model.PrimaryPart=part
    local desired=CFrame.new(12,3,-9)*CFrame.Angles(0,1,0)
    Preview.place(model,part,desired)
    assert((part.Position-desired.Position).Magnitude<.001,"Apply-avatar pivot offsets cannot lift the combat rig")
    Preview.place(model,part,desired);assert((part.Position-desired.Position).Magnitude<.001,"Placement cannot drift across frames")
    model:Destroy()
    local goal=Preview.aim(CFrame.new(0,3,0),Vector3.new(20,200,0),40,true)
    assert(goal.Y==3 and goal.X==20,"Ground dashes ignore cursor height")
    goal=Preview.aim(CFrame.new(0,3,0),Vector3.new(0,3,0),40,true)
    assert(goal.Z==-40 and goal.Y==3,"A cursor on self uses the forward dash")
    assert(Preview.gauge(0)==1 and Preview.gauge(34)==2 and Preview.gauge(67)==3)
    local count,fraction=Preview.gauge(100);assert(count==3 and math.abs(fraction-1)<.000001)
    assert(Preview.advanceMeter(0,300,false)==100 and Preview.advanceMeter(70,300,true)==70,"Five-minute passive fill; no passive gain transformed")
    local tool=Instance.new("Tool");local char=Instance.new("Model")
    local metadata={Cooldown={Z=6,X=8,C=10,F=6,V=2}}
    assert(Preview.cooldown(metadata,"Z",tool,char)==9 and Preview.cooldown(metadata,"X",tool,char)==12)
    assert(Preview.cooldown(metadata,"Z",tool,char,true)==6.75)
    char:SetAttribute("AllCooldown",.2)
    assert(math.abs(Preview.cooldown(metadata,"C",tool,char)-12)<.001,"Native cooldown reductions apply")
    tool:Destroy();char:Destroy()
    local player=game.Players.LocalPlayer
    local pg=player and player:FindFirstChildOfClass("PlayerGui")
    if pg and not pg:FindFirstChild("Main")then
        local main=Instance.new("Frame",pg);main.Name="Main"
        local skills=Instance.new("Frame",main);skills.Name="Skills"
        local rows=Instance.new("Frame",skills);rows.Name="KitsuneFixture"
        local row=Instance.new("Frame",rows);row.Name="Z"
        local fill=Instance.new("Frame",row);fill.Name="Cooldown";fill.Size=UDim2.fromScale(0,1)
        local key=Instance.new("TextLabel",row);key.Name="Key";key.Text="[Z]"
        local rage=Instance.new("TextLabel",skills);rage.Name="Rage";rage.Text="Original gauge"
        Instance.new("Frame",rage).Name="Bar";Instance.new("Frame",rage).Name="Black"
        local t=Instance.new("Tool",player.Backpack);t.Name=rows.Name
        t:SetAttribute("BloxCatalogOwned",true);t:SetAttribute("BloxCatalogAbility",true)
        local actor=Preview.new(player,function()return player.Character end)
        actor:attach(t,metadata);actor.meter=67;actor.cooldowns.Z=109;actor.durations.Z=9
        local actions=game:GetService("ContextActionService")
        local function countBindings()
            local n=0;for name in pairs(actions:GetAllBoundActionInfo())do if name:find("BloxCatalogKitsunePreview",1,true)then n+=1 end end;return n
        end
        local before=countBindings();local other=Preview.new(player,function()return player.Character end)
        other:attach(t,metadata);assert(countBindings()==before+1,"Separate previews need separate input bindings")
        other:close();assert(countBindings()==before,"Closing another preview cannot disable this one")
        local source=Instance.new("Model")
        local root=Instance.new("Part",source);root.Name="HumanoidRootPart";root.Transparency=1
        Instance.new("Humanoid",source)
        local oldRace=Instance.new("Model",source);oldRace.Name="FishmanAccessory";oldRace:SetAttribute("BloxCatalogVisualHidden",true)
        local fin=Instance.new("Part",oldRace);fin.Name="Handle"
        Instance.new("ParticleEmitter",fin)
        local currentSource=source
        local display=Preview.new(player,function()return currentSource end)
        local visual=display:visual()
        assert(visual.FishmanAccessory.Handle.LocalTransparencyModifier==1 and not visual.FishmanAccessory.Handle.ParticleEmitter.Enabled,"Combat copies cannot reveal a replaced race or its effects")
        assert(display.renderSource==source,"Remember which appearance the combat clone was built from")
        display:close();source:Destroy()
        local appearances=0
        actor.onStateChanged=function(tails,full)assert(tails==3 and full,"Skills preserve the user's full Kitsune appearance");appearances+=1 end
        actor:updateTailState();actor.meter=1;actor:updateTailState()
        assert(appearances==1,"Using meter cannot remove tails or replay their spawn")
        actor.meter=67
        actor:updateUI(100)
        assert(fill.Size.X.Scale==1 and key.Text:find("9.0s",1,true),"Cooldown appears on the native skill row")
        assert(rage.Text=="3 Tails","The header follows the simulated meter")
        actor:updateUI(109);assert(fill.Size.X.Scale==0 and key.Text=="[Z]","The row becomes ready at expiry")
        actor:close();assert(rage.Text=="Original gauge","Closing preview restores native UI")
        t:Destroy();main:Destroy()
    end
    return "Pivot-safe placement, planar dash, cooldown UI/expiry, meter stages, passive fill, source cleanup and combo passed"
end
