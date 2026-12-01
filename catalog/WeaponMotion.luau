local WeaponMotion={}

function WeaponMotion.grip(model)
    local box,size=model:GetBoundingBox()
    if size.Z>size.X and size.Z>size.Y then
        return box*CFrame.new(0,0,-size.Z*.35)*CFrame.Angles(math.pi/2,0,0)
    elseif size.X>size.Y then
        return box*CFrame.new(-size.X*.35,0,0)*CFrame.Angles(0,0,-math.pi/2)
    end
    return box*CFrame.new(0,-size.Y*.35,0)
end

function WeaponMotion.fit(prepared,pivot,limit)
    local model=prepared.model
    local primary=model.PrimaryPart
    model.PrimaryPart=nil
    model.WorldPivot=pivot
    local _,size=model:GetBoundingBox()
    local factor=limit/math.max(size.X,size.Y,size.Z,.01)
    model:ScaleTo(model:GetScale()*factor)
    model.PrimaryPart=primary
    for _,entry in ipairs(prepared.parts)do entry.offset=pivot:ToObjectSpace(entry.part.CFrame)end
    prepared.displayScale=factor
end

function WeaponMotion.new(player)
    local self={index=0}
    local holding,animations,animator,active
    local tracks={}
    function self:hold(tool,clips)
        self:close()
        holding,animations=tool,clips or {}
    end
    function self:attack()
        local character=player.Character
        if not character or not holding or holding.Parent~=character then return false end
        if active and active.IsPlaying then return false,"busy"end
        local humanoid=character:FindFirstChildOfClass("Humanoid")
        local current=humanoid and humanoid:FindFirstChildOfClass("Animator")
        if not current then return false end
        if animator and animator~=current then return false end
        animator=current
        local clip
        if #animations>0 then
            self.index=self.index%#animations+1;clip=animations[self.index]
        else
            local animate=character:FindFirstChild("Animate")
            local slash=animate and animate:FindFirstChild("toolslash")
            clip=slash and slash:FindFirstChildWhichIsA("Animation",true)
        end
        if not clip or clip.AnimationId==""then return false end
        local track=tracks[clip.AnimationId]
        if not track then
            local ok,result=pcall(animator.LoadAnimation,animator,clip)
            if not ok then return false end
            track=result;tracks[clip.AnimationId]=track
        end
        track.Priority=Enum.AnimationPriority.Action
        track.Looped=false;track:Play(.08);active=track
        return true
    end
    function self:close()
        for _,track in pairs(tracks)do track:Stop(.1);track:Destroy()end
        table.clear(tracks)
        holding,animations,animator,active=nil,nil,nil,nil
        self.index=0
    end
    return self
end
return WeaponMotion
