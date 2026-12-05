return function(Sword)
    assert(Sword.keys.M1 and Sword.keys.Z and Sword.keys.X and not Sword.keys.V,"Only Dark Blade inputs are captured")
    assert(Sword.combo(4,.3)==1 and Sword.combo(2,.8)==1 and Sword.combo(1,.3)==2)
    assert(Sword.auraColor(3,Color3.new(1,0,0))==Color3.new(1,1,1)and Sword.auraColor(1,Color3.new(1,0,0))==Color3.new(1,0,0),"V3 haki remains white while the base sword follows the selected aura")
    local source=Instance.new("Model");local right=Instance.new("Folder",source);right.Name="Right"
    local handle=Instance.new("Part",right);handle.Name="Handle"
    local blade=Instance.new("Part",right);blade.Name="Blade"
    local joint=Instance.new("Motor6D",blade);joint.Part0=handle;joint.Part1=blade
    Instance.new("RemoteEvent",right)
    local trail=Instance.new("Trail",handle);trail.Enabled=false
    local auraTrail=Instance.new("Trail",blade);auraTrail.Enabled=false
    local hidden=Instance.new("Model",right);hidden.Name="Hidden"
    local wrap=Instance.new("MeshPart",hidden);wrap.Name="Wrap"
    local surface=Instance.new("SurfaceAppearance",wrap)
    local weapon=Sword.model(source)
    assert(#weapon.parts==3 and not weapon.model:FindFirstChildWhichIsA("RemoteEvent",true))
    Sword.setHeld(weapon,false)
    assert(weapon.model.Right.Hidden.Wrap.SurfaceAppearance.Color==surface.Color and surface.Color==Color3.new(1,1,1),"Stowing preserves native wrap colors without tinting the white bandages")
    assert(weapon.model.Right.Hidden.Wrap.Transparency==0,"Casted sword shows its native wrap model")
    Sword.setHeld(weapon,true)
    assert(weapon.model.Right.Hidden.Wrap.Transparency==1 and weapon.model.Right.Blade.Transparency==0,"Drawn sword hides only the wrap, preserving the working blade")
    assert(weapon.model.Right.Blade.Motor6D.Part0==weapon.model.Right.Handle,"Sword geometry must retain its animation joints")
    assert(Sword.trails(weapon.model,true)==1 and weapon.model.Right.Handle.Trail.Enabled,"Use the weapon's own M1 trail")
    assert(not weapon.model.Right.Blade.Trail.Enabled,"M1 must not enable unrelated aura trails")
    Sword.trails(weapon.model,false);assert(not weapon.model.Right.Handle.Trail.Enabled,"Unequip must stop M1 trails")
    weapon.model:Destroy();source:Destroy()
    local hand=Instance.new("Part");local grip=Instance.new("Attachment",hand);grip.Name="RightGripAttachment";grip.CFrame=CFrame.new(0,-.3,0)*CFrame.Angles(.2,0,0)
    assert(Sword.grip(hand)==grip.CFrame,"A View-only preview uses the body's own grip, not a different sword's pose")
    local nativePose=CFrame.new(1,2,3);assert(Sword.grip(hand,nativePose)==nativePose,"Prefer the exact Dark Blade pose when it is loaded")
    local torso=Instance.new("Part");torso.Size=Vector3.new(2,2,1)
    local back=Instance.new("Attachment",torso);back.Name="BodyBackAttachment";back.Position=Vector3.new(0,0,.5)
    local pose=Sword.backPose(torso,CFrame.identity);local tip=pose*Vector3.new(0,4,0)
    assert(tip.X<pose.X and tip.Y<pose.Y,"Dark Blade points to the character's left hip, viewer's right, rather than mirroring the reference image")
    assert(pose.LookVector.Z>.99,"The wrapped blade faces the reference side instead of turning its curved edge upside down")
    assert(math.abs(pose.Z-.62)<.0001 and math.abs(pose.Y+.5)<.0001,"Use the body's back attachment and keep the wrapped blade below the shoulder")
    torso:Destroy()
    local frame=CFrame.new(0,3,0)
    assert(Sword.endpoint(frame,Vector3.new(0,3,-2),180,false)==Vector3.new(0,3,-180),"X travels along one full straight ray even when the cursor is close")
    assert(Sword.endpoint(frame,Vector3.new(100,50,0),28,true)==Vector3.new(28,3,0),"Z is thrown forward without following the ground cursor downwards")
    assert(Sword.endpoint(frame,frame.Position,180,false)==Vector3.new(0,3,-180),"A cursor on self cannot create a zero-length projectile")
    local goal=Vector3.new(0,3,-28)
    local first,last=Sword.slicePath(1,frame.Position,goal)
    assert(first==goal and last==goal+Vector3.new(0,0,-1),"V1 projects its stationary slice volume ahead")
    first,last=Sword.slicePath(3,frame.Position,goal)
    assert(first==frame.Position and last==goal,"V3's native slice volume travels the aimed path instead of spawning at the end and moving only one stud")
    hand:Destroy()
    local native={Lvl={Z=1,X=50},Cooldown={Z=8,X=function()return 12 end},Cost={},Cap=600}
    assert(Sword.combat(native)==native,"Prefer actual streamed legacy data")
    local tool=Instance.new("Tool");local character=Instance.new("Model")
    assert(Sword.attackSpeed({},character,1)==1)
    character:SetAttribute("AttackSpeedMultiplier",1.2)
    assert(math.abs(Sword.attackSpeed({SpeedMult=1.5},character,.9)-2)<.0001,"M1 playback and its input lock use the native animation, character and weapon speed factors")
    character:SetAttribute("BusoEnabled",true)
    assert(not Sword.hasAura(character),"Stale attributes cannot keep haki on after HasBuso is removed")
    local aura=Instance.new("Folder",character);aura.Name="HasBuso"
    assert(Sword.hasAura(character));aura:Destroy();assert(not Sword.hasAura(character))
    character:SetAttribute("FruitCooldown",.9)
    assert(Sword.cooldown(native,"Z",tool,character)==12,"Fruit cooldown modifiers cannot alter a sword")
    character:SetAttribute("SwordCooldown",.2);character:SetAttribute("AllCooldown",.1)
    assert(math.abs(Sword.cooldown(native,"X",tool,character)-12.6)<.0001)
    assert(not pcall(Sword.cooldown,native,"V",tool,character),"Unsupported skills cannot invent timings")
    tool:Destroy();character:Destroy()
    return true
end
