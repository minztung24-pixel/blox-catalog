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
    -- Bound the diagonal so rotation in the hand cannot exceed the held size.
    local factor=math.min(1,limit/math.max(size.Magnitude,.01))
    model:ScaleTo(model:GetScale()*factor)
    model.PrimaryPart=primary
    for _,entry in ipairs(prepared.parts)do entry.offset=pivot:ToObjectSpace(entry.part.CFrame)end
    prepared.displayScale=factor
end

function WeaponMotion.new(player,runService)
    local self={index=0}
    local joint,original,connection,elapsed,side,holding
    local function restore()
        if joint and joint.Parent and original then joint.C0=original end
        joint,original=nil,nil
        if connection then connection:Disconnect();connection=nil end
    end
    function self:hold(tool)
        if holding then holding:Disconnect()end
        local age=0
        holding=runService.Heartbeat:Connect(function(dt)
            age+=dt;if age<.15 then return end;age=0
            local character=player.Character
            if tool.Parent~=character then return end
            local animate=character:FindFirstChild("Animate")
            local none=animate and animate:FindFirstChild("toolnone")
            local animation=none and none:FindFirstChildWhichIsA("Animation",true)
            local humanoid=character:FindFirstChildOfClass("Humanoid")
            local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
            if animation and animator then
                for _,track in ipairs(animator:GetPlayingAnimationTracks())do
                    if track.Animation and track.Animation.AnimationId==animation.AnimationId then track:Stop(.1)end
                end
            end
        end)
    end
    function self:attack()
        local character=player.Character
        if not character then return end
        if connection and elapsed<.25 then return end
        restore()
        for _,node in ipairs(character:GetDescendants())do
            if node:IsA("Motor6D")and (node.Name=="RightShoulder"or node.Name=="Right Shoulder")then joint=node;break end
        end
        if not joint then return end
        original=joint.C0;elapsed=0;self.index+=1;side=self.index%2==1 and 1 or -1
        connection=runService.PreSimulation:Connect(function(dt)
            if not joint.Parent or player.Character~=character then restore();return end
            elapsed+=dt
            local t=math.clamp(elapsed/.48,0,1)
            local weight=math.sin(t*math.pi)
            local sweep=math.sin((t-.25)*math.pi*1.5)
            joint.C0=original*CFrame.Angles(-weight*1.15,side*sweep*weight*1.1,side*weight*.8)
            if t==1 then restore()end
        end)
    end
    function self:close()
        restore()
        if holding then holding:Disconnect();holding=nil end
    end
    return self
end
return WeaponMotion
