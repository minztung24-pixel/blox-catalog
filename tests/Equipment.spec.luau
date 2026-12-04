return function(Equipment)
    local root = Instance.new("Folder")
    local source = Instance.new("Tool"); source.Name = "Original fixture"; source.Parent = root
    game:GetService("CollectionService"):AddTag(source, "CatalogSpecComponent")
    local handle = Instance.new("Part"); handle.Name = "Handle"; handle.Anchored = true; handle.Parent = source
    local accent = Instance.new("Part"); accent.Name = "Accent"; accent.Anchored = true; accent.Parent = source
    local rigPart = Instance.new("Part"); rigPart.Name = "RigPart"; rigPart.Parent = source
    local joint = Instance.new("Motor6D"); joint.Part0 = handle; joint.Part1 = rigPart; joint.Parent = handle
    local code = Instance.new("ModuleScript"); code.Parent = source
    local remote = Instance.new("RemoteEvent"); remote.Parent = source
    local external = Instance.new("Part"); external.Parent = root
    local unsafe = Instance.new("WeldConstraint"); unsafe.Part0 = handle; unsafe.Part1 = external; unsafe.Parent = source
    local particle = Instance.new("ParticleEmitter",handle);particle.Rate=7;particle.TimeScale=0.35;particle.Enabled=false
    local ok, err = pcall(function()
        local existingItem = {id = "1393", name = "Buddha", storageKey = "Buddha-Buddha", category = "Fruits"}
        source:SetAttribute("ItemId", 1393)
        local fakePlayer = {Character = nil, FindFirstChildOfClass = function() return root end}
        assert(Equipment.findExistingTool(fakePlayer, existingItem) == source, "Existing player Tools must be reused")
        source:SetAttribute("BloxCatalogOwned", true)
        assert(Equipment.findExistingTool(fakePlayer, existingItem) == nil, "Cosmetic clones must not count as existing game Tools")
        source:SetAttribute("BloxCatalogOwned", nil)
        source:SetAttribute("ItemId", 9999)
        source.Name = "Buddha Fruit"
        assert(Equipment.findExistingTool(fakePlayer, existingItem) == nil, "An explicit mismatched ItemId must not fall back to its name")
        source:SetAttribute("ItemId", nil)
        assert(Equipment.findExistingTool(fakePlayer, existingItem) == source, "Legacy physical fruit names must be recognized")
        local tool = assert(Equipment.clone(source, {id = "1393", name = "Buddha", category = "Fruits"}))
        assert(tool:IsA("Tool") and tool:GetAttribute("BloxCatalogOwned") == true)
        assert(not tool:FindFirstChildWhichIsA("LuaSourceContainer", true))
        assert(not tool:FindFirstChildWhichIsA("RemoteEvent", true))
        assert(not tool.Handle.Anchored and not tool.Handle.CanCollide and tool.Enabled)
        assert(not tool.ManualActivationOnly and tool.RequiresHandle and tool:FindFirstChild("Handle"))
        assert(tool.Grip==source.Grip and tool.Name=="Buddha Fruit","Physical Buddha keeps its authored grip and cannot masquerade as the ability Tool")
        assert(source.Grip==CFrame.identity,"Held correction leaves the source rig intact")
        tool.Parent=root
        local again=assert(Equipment.clone(tool,existingItem))
        assert(again.Grip==tool.Grip,"Recapturing or re-equipping cannot accumulate the correction")
        again:Destroy()
        source.Grip=CFrame.new(.1,.2,.3)*CFrame.Angles(.2,.3,.4)
        local kitsune=assert(Equipment.clone(source,{id="1423",name="Kitsune",category="Fruits"}))
        assert(kitsune.Grip==source.Grip and kitsune.Name=="Kitsune Fruit","Physical Kitsune keeps its authored grip and physical name")
        kitsune:Destroy()
        tool.Grip=source.Grip+Vector3.new(0,.5,0);tool:SetAttribute("BloxCatalogHeldLowering",.5)
        Equipment.correctHeldGrip(tool,existingItem)
        assert((tool.Grip.Position-source.Grip.Position).Magnitude<.0001,"Existing preview Tools remove the old grip workaround without stacking")
        local copiedParticle=tool.Handle:FindFirstChildOfClass("ParticleEmitter")
        assert(copiedParticle and copiedParticle.Rate==particle.Rate and copiedParticle.TimeScale==particle.TimeScale and not copiedParticle.Enabled,
            "Keep authored FX settings instead of inventing intensity or enabling burst emitters")
        assert(#game:GetService("CollectionService"):GetTags(tool) == 0, "Game component tags must not activate on local clones")
        for _, node in ipairs(tool:GetDescendants()) do
            if node:IsA("WeldConstraint") then
                assert(node.Part0:IsDescendantOf(tool) and node.Part1:IsDescendantOf(tool), "Clones must not weld the player to external objects")
                assert(node.Part1.Name ~= "RigPart", "Existing rig joints must not be frozen by redundant welds")
            end
        end
        assert(source:FindFirstChildWhichIsA("ModuleScript") and handle.Anchored, "Source must stay intact")
        tool:Destroy()
        local skin=assert(Equipment.clone(source,{id="1525",name="Arcsteel Magnet",category="Fruit Skins",isPhysicalFruit=true}))
        assert(skin.Grip==source.Grip,"Other physical fruit grips are preserved")
        assert(skin.Enabled and not skin.ManualActivationOnly and skin.ToolTip=="Fruits","Physical skin keeps fruit activation and hotbar semantics")
        skin:Destroy()
        local sword=assert(Equipment.clone(source,{id="1099",name="Bisento",category="Swords"}))
        assert(not sword.Enabled and sword.ManualActivationOnly,"Cosmetic weapons must not activate")
        sword:Destroy()
        assert(Equipment.clone(nil, {id = "1", name = "Missing", category = "Fruits"}) == nil, "An icon must not be passed off as a model")
        local character=Instance.new("Model",root);Instance.new("Humanoid",character)
        local forwarded
        local controller=Equipment.new({items={}}, {Character=character,FindFirstChildOfClass=function()return root end},function()end,function()end,nil,
            {equip=function(_,item,variant)forwarded=variant;return item.id=="1250"end,close=function()end})
        assert(controller:equip({id="1250",name="Dark Blade",category="Swords",idType="Moveset"},"V3")and forwarded=="V3","Equipment must forward sword variants to the ability renderer")
        controller:close(true)
    end)
    root:Destroy()
    assert(ok, err)
    return "Equipment assertions passed: clean local Tool, preserved source, safe welds, explicit missing model"
end
