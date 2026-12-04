return function(AvatarBody)
    local planted=Instance.new("Model")
    local foot=Instance.new("Part",planted);foot.Name="LeftFoot";foot.Size=Vector3.new(1,1,2);foot.CFrame=CFrame.new(0,8,0)
    local root=Instance.new("Part",planted);root.Name="HumanoidRootPart";root.CFrame=CFrame.new(0,10,0)
    assert(AvatarBody.lowest(planted,true)==7.5)
    AvatarBody.plant(planted,3);assert(math.abs(foot.Position.Y-3.5)<.001,"Grounded crouch plants the soles, not the rest-pose height")
    AvatarBody.plant(planted,3);assert(math.abs(foot.Position.Y-3.5)<.001,"Ground correction cannot accumulate")
    planted:Destroy()
    local lift=CFrame.new(0,18,0)*CFrame.Angles(.2,.3,.4)
    assert(AvatarBody.combatTransform("LowerTorso",lift).Position==Vector3.zero,"Combat root translation cannot lift the applied body")
    assert(AvatarBody.combatTransform("LeftHand",lift)==lift,"Keep authored limb motion")
    local description=Instance.new("HumanoidDescription")
    description.Head=123;description.Face=456;description.Shirt=789
    local native=Instance.new("HumanoidDescription")
    native.HeightScale=1.01;native.WidthScale=1;native.DepthScale=1
    native.HeadScale=1;native.BodyTypeScale=1;native.ProportionScale=1
    local humanoid={RigType=Enum.HumanoidRigType.R15,GetAppliedDescription=function()return native:Clone()end}
    assert(AvatarBody.configure(description,humanoid)==Enum.HumanoidRigType.R15,"Use the game rig rather than the account's R6 preference")
    for _,key in ipairs({"HeightScale","WidthScale","DepthScale","HeadScale","BodyTypeScale","ProportionScale"})do
        assert(math.abs(description[key]-native[key])<.0001,"Match native body scaling: "..key)
    end
    assert(description.Head==123 and description.Face==456 and description.Shirt==789,"Preserve the requested appearance")
    local real=Instance.new("Model")
    local realRoot=Instance.new("Part",real);realRoot.Name="HumanoidRootPart";realRoot.Size=Vector3.new(2.008,2.02808,1.004)
    local source=Instance.new("Model")
    local root=Instance.new("Part",source);root.Name="HumanoidRootPart";root.Size=Vector3.new(2,2.02,1)
    local head=Instance.new("Part",source);head.Name="Head";head.Size=Vector3.new(4,4,4)
    local ratio=head.Size.Y/root.Size.Y
    AvatarBody.fit(source,real)
    assert((root.Size-realRoot.Size).Magnitude<.0001,"Use the game's root scale, independent of the avatar silhouette")
    assert(math.abs(head.Size.Y/root.Size.Y-ratio)<.0001,"A large head or a short avatar must retain its shape")
    assert(realRoot.Size==Vector3.new(2.008,2.02808,1.004),"Do not resize the real character")
    source:Destroy();real:Destroy();description:Destroy();native:Destroy()
    return "Native six-axis body policy, R15 rig, appearance preservation and root-scale calibration passed"
end
