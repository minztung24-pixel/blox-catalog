local AvatarBody={}

local feet={LeftFoot=true,RightFoot=true,["Left Leg"]=true,["Right Leg"]=true}
function AvatarBody.lowest(model,feetOnly)
    local lowest
    for _,part in ipairs(model:GetChildren())do
        if part:IsA("BasePart")and part.Transparency<.99 and (not feetOnly or feet[part.Name])then
            local cf,size=part.CFrame,part.Size
            local extent=(math.abs(cf.RightVector.Y)*size.X+math.abs(cf.UpVector.Y)*size.Y+math.abs(cf.LookVector.Y)*size.Z)/2
            local y=part.Position.Y-extent;lowest=lowest and math.min(lowest,y)or y
        end
    end
    return lowest
end
function AvatarBody.plant(model,groundY)
    local bottom=AvatarBody.lowest(model,true)
    if bottom then model:PivotTo(model:GetPivot()+Vector3.new(0,groundY-bottom,0))end
end
function AvatarBody.plantPose(model,character,groundY)
    local nativeBottom=not model:GetAttribute("BloxCatalogCombatPose")and AvatarBody.lowest(character,true)
    AvatarBody.plant(model,nativeBottom or groundY)
end

function AvatarBody.combatTransform(childName,transform)
    if childName=="Torso"or childName=="LowerTorso"or childName=="UpperTorso"then
        return CFrame.new(transform.X,0,transform.Z)*transform.Rotation
    end
    return transform
end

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
