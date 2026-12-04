return function(Wearables)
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
        local tail=item(2);tail.Name="KitsuneTail1"
        gameOnly:refresh()
        assert(not gameOnly.entries[tail],"A clone must not mirror the player's Kitsune tail")
        local copy=real:Clone()
        Wearables.stripFruitEffects(copy)
        assert(not copy:FindFirstChild("KitsuneTail1")and real:FindFirstChild("KitsuneTail1"),"Strip fruit effects only from the clone")
        assert(copy:FindFirstChild("AvatarHair"),"Keep avatar accessories when stripping fruit effects")
        copy:Destroy()
        gameOnly:close()
    end)
    controller:close();real:Destroy();second:Destroy();source:Destroy();clone:Destroy()
    assert(ok,why)
    return "Missing worn models, duplicate names, attachments, geometry refresh, removal and source isolation passed"
end
