local AvatarBody={}

function AvatarBody.configure(description,humanoid)
    local native=humanoid:GetAppliedDescription()
    for _,key in ipairs({"HeightScale","WidthScale","DepthScale","HeadScale","BodyTypeScale","ProportionScale"})do
        description[key]=native[key]
    end
    native:Destroy()
    return humanoid.RigType
end

function AvatarBody.fit(model,character)
    local root=assert(model:FindFirstChild("HumanoidRootPart"),"Avatar root missing")
    local native=assert(character:FindFirstChild("HumanoidRootPart"),"Native root missing")
    -- The game can apply an additional uniform size change after its description.
    model:ScaleTo(model:GetScale()*native.Size.X/root.Size.X)
end

return AvatarBody
