return function(Wearables)
    local avatar=Instance.new("Model")
    local race=Instance.new("Accessory",avatar);race.Name="FishmanAccessory"
    local hair=Instance.new("Accessory",avatar);hair.Name="Hair"
    Wearables.stripRaceAccessories(avatar)
    assert(not avatar:FindFirstChild("FishmanAccessory")and hair.Parent==avatar,"Apply must not import another avatar's race over the wearer's race")
    avatar:Destroy()
    local real=Instance.new("Model")
    local torso=Instance.new("Part",real);torso.Name="UpperTorso";torso.CFrame=CFrame.new(0,2,0)
    local source=Instance.new("Model")
    local displayTorso=Instance.new("Part",source);displayTorso.Name="UpperTorso"
    local clone=Instance.new("Model")
    local copyTorso=Instance.new("Part",clone);copyTorso.Name="UpperTorso";copyTorso.CFrame=CFrame.new(20,2,0)
    local function item(offset)
        local m=Instance.new("Model",real);m.Name="UnequippedWeapon";m.Archivable=false
        local p=Instance.new("Part",m);p.Name="Handle";p.CFrame=torso.CFrame*CFrame.new(0,0,offset);p.Archivable=false
        local weld=Instance.new("Weld",p);weld.Part0=torso;weld.Part1=p
        Instance.new("LocalScript",m).Name="DoNotRun"
        Instance.new("Sound",m)
        return m,p
    end
    local first,part=item(1)
    local second=item(-1)
    local controller=Wearables.new(real,source,clone)
    local ok,why=pcall(function()
        local held=Instance.new("Tool")
        held.Name="Rocket Fruit";held.ToolTip="Fruits"
        assert(Wearables.isFruitTool(held),"Physical fruit must never become the clone's mirrored weapon")
        held.ToolTip="Blox Fruit";assert(Wearables.isFruitTool(held))
        held.Name="Dark Blade";held.ToolTip="Sword"
        assert(not Wearables.isFruitTool(held),"Keep normal weapon mirroring")
        held:Destroy()
        controller:refresh();controller:sync()
        assert(controller.entries[first]and controller.entries[second],"Keep distinct worn models even with identical names")
        local mirror=controller.entries[first].copy
        local handle=assert(mirror:FindFirstChild("Handle"))
        assert((handle.Position-Vector3.new(20,2,1)).Magnitude<.0001)
        assert(not mirror:FindFirstChildWhichIsA("LuaSourceContainer",true)and not mirror:FindFirstChildWhichIsA("Sound",true))
        assert(not mirror:FindFirstChildWhichIsA("JointInstance",true),"Do not retain weld references into the real character")
        assert(handle.Anchored and not handle.CanCollide)
        assert(not first.Archivable and not part.Archivable,"Restore every source Archivable flag")
        copyTorso.CFrame=CFrame.new(25,3,0)*CFrame.Angles(0,math.pi/2,0)
        controller:sync()
        assert((handle.Position-(copyTorso.CFrame*CFrame.new(0,0,1)).Position).Magnitude<.0001,"Follow the clone's attachment body part")
        local extra=Instance.new("Part",first);extra.Name="NewPiece";extra.CFrame=part.CFrame
        local weld=Instance.new("Weld",extra);weld.Part0=part;weld.Part1=extra
        controller:refresh();controller:sync()
        assert(controller.entries[first].copy:FindFirstChild("NewPiece"),"Refresh when a worn model gains geometry")
        second.Parent=nil;controller:refresh()
        assert(not controller.entries[second],"Remove an item when it is no longer worn")
        assert(torso.Position==Vector3.new(0,2,0)and part.Parent==first,"Never move or remove source equipment")
        local unchanged=Wearables.new(real,real,clone);unchanged:refresh()
        assert(next(unchanged.entries)==nil,"Do not duplicate items already copied with the original character")
        unchanged:close()
        local hair=Instance.new("Accessory",real);hair.Name="AvatarHair"
        local handle=Instance.new("Part",hair);handle.Name="Handle"
        local weld=Instance.new("Weld",handle);weld.Part0=torso;weld.Part1=handle
        local gameOnly=Wearables.new(real,source,clone,true);gameOnly:refresh()
        assert(gameOnly.entries[first]and not gameOnly.entries[hair],"A different avatar receives game gear, not the local player's Roblox accessories")
        local race=hair:Clone();race.Name="DracoAccessory";race.Parent=real
        race.Handle.Weld.Part0=torso
        gameOnly:refresh();assert(gameOnly.entries[race],"Keep native race anatomy on an applied avatar clone")
        local wing=Instance.new("Model",torso);wing.Name="WingV2"
        local wingRoot=Instance.new("MeshPart",wing);wingRoot.Name="RootPart"
        local surface=Instance.new("SurfaceAppearance",wingRoot);surface.Color=Color3.new()
        local wingWeld=Instance.new("Weld",wingRoot);wingWeld.Part0=torso;wingWeld.Part1=wingRoot;wingWeld.C0=CFrame.new(0,0,1)
        gameOnly:refresh();gameOnly:sync()
        local projectedWing=assert(gameOnly.entries[wing]).copy
        assert(projectedWing.Parent.Parent==clone and projectedWing.Parent.Name=="WornItems","A native wing nested inside UpperTorso is projected once with worn gear")
        surface.Color=Color3.fromRGB(133,247,159);gameOnly:sync()
        assert(projectedWing.RootPart.SurfaceAppearance.Color==surface.Color,"Changing the selected palette updates the applied wing without making a second model")
        local appliedWings=Wearables.new(real,source,clone,true,true);appliedWings:refresh();appliedWings:sync()
        assert(wingRoot.LocalTransparencyModifier==1 and appliedWings.entries[wing].copy.RootPart.LocalTransparencyModifier==0,"Apply hides the native wing while showing exactly its projected source")
        wing:SetAttribute("BloxCatalogVisualHidden",true);appliedWings:sync()
        assert(appliedWings.entries[wing].copy.RootPart.LocalTransparencyModifier==1,"A suppressed old wing stays hidden on the applied body too")
        appliedWings:close();wing:SetAttribute("BloxCatalogVisualHidden",nil)
        wing:Destroy();gameOnly:refresh();assert(not gameOnly.entries[wing])
        local tail=item(2);tail.Name="KitsuneTail1"
        gameOnly:refresh()
        assert(not gameOnly.entries[tail],"A clone must not mirror the player's Kitsune tail")
        local copy=real:Clone()
        Wearables.stripFruitEffects(copy)
        assert(not copy:FindFirstChild("KitsuneTail1")and real:FindFirstChild("KitsuneTail1"),"Strip fruit effects only from the clone")
        assert(copy:FindFirstChild("AvatarHair"),"Keep avatar accessories when stripping fruit effects")
        copy:Destroy()
        gameOnly:close()
        local coat=Instance.new("Model",real);coat.Name="TestCoat"
        local coatRoot=Instance.new("Part",coat);coatRoot.Name="RootPart"
        local coatMesh=Instance.new("MeshPart",coat);coatMesh.Name="Cloth"
        local bone=Instance.new("Bone",coatRoot);bone.Name="CapeBone"
        local internal=Instance.new("Motor6D",coatMesh);internal.Name="ClothJoint";internal.Part0=coatRoot;internal.Part1=coatMesh
        local external=Instance.new("Motor6D",coat);external.Name="BodyJoint";external.Part0=torso;external.Part1=coatRoot
        game.CollectionService:AddTag(coat,"WearablesTestController");game.CollectionService:AddTag(coatMesh,"WearablesTestMesh")
        local head=Instance.new("Part",clone);head.Name="Head"
        part.Weld.C0=CFrame.new(0,0,1)
        local effect=Instance.new("ParticleEmitter",part);effect.Enabled=true
        local projection=Wearables.new(real,source,clone,true,true)
        projection:refresh();projection:sync()
        local projected=projection.entries[first].copy.Handle
        local projectedCoat=projection.entries[coat].copy
        local projectedJoint=assert(projectedCoat.Cloth:FindFirstChild("ClothJoint"),"Keep the internal joint binding a skinned mesh to its bone root")
        assert(projectedJoint.Part0==projectedCoat.RootPart and projectedJoint.Part1==projectedCoat.Cloth,"Internal rig references stay inside the copy")
        assert(not projectedCoat:FindFirstChild("BodyJoint"),"Remove the attachment into the real character")
        assert(#game.CollectionService:GetTags(projectedCoat)==0 and #game.CollectionService:GetTags(projectedCoat.Cloth)==0,"Copied items must not start another game controller")
        assert(game.CollectionService:HasTag(coat,"WearablesTestController"),"Keep the original controller's tag")
        internal.C0=CFrame.new(0,.2,0);internal.Transform=CFrame.Angles(.4,0,0);bone.Transform=CFrame.Angles(.2,0,.1)
        projection:sync()
        assert((projectedJoint.C0.Position-internal.C0.Position).Magnitude<.00001 and projectedJoint.Transform.LookVector:Dot(internal.Transform.LookVector)>.999999,"Follow animated internal rig joints")
        assert(projectedCoat.RootPart.CapeBone.Transform==bone.Transform,"Follow cloth bone deformation")
        assert(part.LocalTransparencyModifier==1 and not effect.Enabled,"Hide the native worn item while projecting it")
        assert(projected.ParticleEmitter.Enabled,"Preserve the worn item's effect on the display")
        torso.CFrame=CFrame.new(100,50,20)
        copyTorso.CFrame=CFrame.new(32,4,7)*CFrame.Angles(.2,.7,.3)
        projection:sync()
        assert((projected.Position-(copyTorso.CFrame*part.Weld.C0).Position).Magnitude<.0001,"Joint offsets keep gear attached even before the source's world pose catches up")
        head.LocalTransparencyModifier=1;projection:sync()
        assert(projected.LocalTransparencyModifier==1 and not projected.ParticleEmitter.Enabled,"Hide human gear and effects inside the transformed fox")
        head.LocalTransparencyModifier=0;projection:sync()
        assert(projected.LocalTransparencyModifier==0 and projected.ParticleEmitter.Enabled,"Restore gear on returning to human form")
        first:SetAttribute("BloxCatalogVisualHidden",true);projection:sync();projection:sync()
        assert(projected.LocalTransparencyModifier==1 and not projected.ParticleEmitter.Enabled,"Apply sync cannot reveal a replaced sword or its haki effects on the next frame")
        first:SetAttribute("BloxCatalogVisualHidden",nil);projection:sync()
        assert(projected.LocalTransparencyModifier==0 and projected.ParticleEmitter.Enabled,"Restore the original sword after its preview closes")
        local humanoid=Instance.new("Humanoid",real)
        local layer=Instance.new("Part",humanoid);layer.Name="UpperTorso_BusoLayer1";layer.CFrame=torso.CFrame*CFrame.Angles(.2,0,.1)
        local skin=Instance.new("SpecialMesh",layer);skin.VertexColor=Vector3.new(.2,.5,.8)
        assert(Wearables.auraBody(layer,real)==torso)
        projection:refresh();projection:sync()
        local shell=assert(projection.entries[layer]).copy
        assert(layer.LocalTransparencyModifier==1,"Hide the old body's haki shell")
        assert((shell.CFrame.Position-copyTorso.Position).Magnitude<.001,"Haki follows the displayed torso, not the native world position")
        assert(shell.CFrame.LookVector:Dot((copyTorso.CFrame*CFrame.Angles(.2,0,.1)).LookVector)>.9999,"Sword poses rotate the haki shell with the displayed limb")
        skin.VertexColor=Vector3.new(.8,.1,.2);projection:sync()
        assert(shell:FindFirstChildOfClass("SpecialMesh").VertexColor==skin.VertexColor,"Keep the native changing haki color")
        local external=Instance.new("Part");external.Name="UpperTorso_BusoLayer2"
        assert(not Wearables.auraBody(external,real),"Another player's shell must not be hidden by name alone")
        local weld=Instance.new("Weld",external);weld.Part0=torso;weld.Part1=external
        assert(Wearables.auraBody(external,real)==torso,"World-origin haki retains its ownership through the body weld")
        external:Destroy();layer:Destroy();projection:refresh()
        assert(not projection.entries[layer],"Turning haki off removes the projected shell")
        projection:close()
        assert(part.LocalTransparencyModifier==0 and effect.Enabled,"Restore the native worn item when Apply is removed")
    end)
    controller:close();real:Destroy();second:Destroy();source:Destroy();clone:Destroy()
    assert(ok,why)
    return "Missing worn models, duplicate names, attachments, geometry refresh, removal and source isolation passed"
end
