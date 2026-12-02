return function(Equipment)
    local player=assert(game.Players.LocalPlayer)
    local character=assert(player.Character)
    local tool=Instance.new("Tool",character);tool.RequiresHandle=false
    tool:SetAttribute("BloxCatalogOwned",true)
    local item={id="999035",category="Fruits"}
    local row={item=item,count=1,tool=tool,eating=true}
    local state={items={[item.id]=row}}
    local oldLoader=Equipment.animationLoader
    local stopped=Instance.new("BindableEvent")
    local played,destroyed,closed=0,0,0
    local cancel=false
    local controller
    local track={Length=.05,Stopped=stopped.Event,IsPlaying=false}
    function track:Play()
        played+=1;self.IsPlaying=true
        task.defer(function()
            if cancel=="close"then controller:close(true)
            elseif cancel then tool.Parent=player.Backpack end
            self.IsPlaying=false;stopped:Fire()
        end)
    end
    function track:Stop()self.IsPlaying=false end
    function track:Destroy()destroyed+=1 end
    Equipment.animationLoader=function()return {load=function(_,animator,animation)
        assert(animation.Name=="FruitEat"and animator.Parent==character.Humanoid)
        return track
    end,close=function()closed+=1 end}end
    local storage=game.ReplicatedStorage:FindFirstChild("Storage")
    local ownStorage=not storage
    if not storage then storage=Instance.new("Folder",game.ReplicatedStorage);storage.Name="Storage"end
    local anims=storage:FindFirstChild("Anims")
    local ownAnims=not anims
    if not anims then anims=Instance.new("Folder",storage);anims.Name="Anims"end
    local clip=anims:FindFirstChild("FruitEat")
    local ownClip=not clip
    if not clip then clip=Instance.new("Animation",anims);clip.Name="FruitEat";clip.AnimationId="rbxassetid://10851812420"end
    controller=Equipment.new(state,player,function()end,function()end)
    local ok,why=pcall(function()
        assert(controller:playEat(item,tool))
        assert(played==1 and destroyed==1 and tool:GetAttribute("BloxCatalogEatStatus")=="Complete")
        assert(track.Priority==Enum.AnimationPriority.Action4 and not track.Looped)
        cancel=true
        assert(not controller:playEat(item,tool),"Unequipping cancels Eat without granting a Permanent")
        assert(destroyed==2 and tool:GetAttribute("BloxCatalogEatStatus")=="Cancelled")
        tool.Parent=character;tool:SetAttribute("BloxCatalogOwned",nil)
        assert(not controller:playEat(item,tool)and played==2,"Never animate or consume a genuine fruit")
        tool:SetAttribute("BloxCatalogOwned",true);cancel="close"
        assert(not controller:playEat(item,tool)and destroyed==3 and closed==1,"Closing cancels and destroys the active track exactly once")
    end)
    tool:SetAttribute("BloxCatalogOwned",true);controller:close(true);tool:Destroy()
    Equipment.animationLoader=oldLoader;stopped:Destroy()
    if ownStorage then storage:Destroy()elseif ownAnims then anims:Destroy()elseif ownClip then clip:Destroy()end
    assert(ok,why)
    return "Eat animation completion, cancellation, owned-tool guard and cleanup passed"
end
