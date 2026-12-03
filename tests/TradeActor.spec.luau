return function(Actor)
    local tables=Instance.new("Folder")
    local first=Instance.new("Model",tables)
    local own=Instance.new("Seat",first);own.Name="P1";own.CFrame=CFrame.new(5,2,0)*CFrame.Angles(0,math.pi/2,0)
    local peer=Instance.new("Seat",first);peer.Name="P2";peer.CFrame=CFrame.new(-5,2,0)*CFrame.Angles(0,-math.pi/2,0)
    local other=Instance.new("Model",tables)
    local wrong=Instance.new("Seat",other);wrong.Name="P2";wrong.Position=Vector3.new(4,2,0)
    assert(Actor.opposite(own)==peer,"Use the same table, not a nearer chair at another table")
    peer:Destroy();assert(not Actor.opposite(own),"Do not silently choose a different table")
    assert(Actor.phase(0,5.5)=="Walking"and Actor.phase(5.49,5.5)=="Walking")
    assert(Actor.phase(5.5,5.5)=="Sitting"and Actor.phase(6.49,5.5)=="Sitting")
    assert(Actor.phase(6.5,5.5)=="Seated","Open Trade only after the one-second sitting transition")
    local approach=CFrame.new(3.5,3,0)*CFrame.Angles(0,math.pi/2,0)
    local seated=CFrame.new(0,2,0)
    local start,blend=Actor.sitFrame(approach,seated,0)
    assert(start==approach and blend==0)
    local moving,earlyBlend=Actor.sitFrame(approach,seated,.3)
    assert(earlyBlend==0 and (moving.Position-seated.Position).Magnitude>1,"Keep the legs standing while still beside the chair")
    local landing,landingBlend=Actor.sitFrame(approach,seated,.8)
    assert((landing.Position-seated.Position).Magnitude<.25 and landingBlend>0,"Start sitting only after reaching the seat")
    local finished,fullBlend=Actor.sitFrame(approach,seated,1)
    assert(finished==seated and fullBlend==1)
    assert(Actor.departure(0)=="Jumping"and Actor.departure(.8)=="Leaving"and Actor.departure(3)=="Idle","Finish Trade by jumping, taking a few steps and staying in the world")
    local native=Instance.new("HumanoidDescription")
    local nativeRoot=Instance.new("Part");nativeRoot.Size=Vector3.new(3,3,1.5)
    local humanoid={RigType=Enum.HumanoidRigType.R15,GetAppliedDescription=function()return native:Clone()end}
    local character={FindFirstChildOfClass=function()return humanoid end,FindFirstChild=function()return nativeRoot end}
    local players={GetHumanoidDescriptionFromUserIdAsync=function(_,id)
        assert(id==42,"Load the entered account, never the local player's appearance")
        local d=Instance.new("HumanoidDescription");d.Shirt=765;return d
    end,CreateHumanoidModelFromDescriptionAsync=function(_,d,rig)
        assert(d.Shirt==765 and rig==Enum.HumanoidRigType.R15)
        local m=Instance.new("Model");local root=Instance.new("Part",m);root.Name="HumanoidRootPart";root.Size=Vector3.new(2,2,1)
        m:SetAttribute("RequestedAppearance",d.Shirt);return m
    end}
    local avatar=Actor.loadAvatar(players,{userId=42},character)
    assert(avatar:GetAttribute("RequestedAppearance")==765 and avatar.HumanoidRootPart.Size==nativeRoot.Size)
    local template=Instance.new("BillboardGui")
    local frame=Instance.new("Frame",template);frame.Visible=false
    for _,name in ipairs({"Rank","Bounty","Title"})do local label=Instance.new("TextLabel",frame);label.Name=name;label.Visible=false end
    local head=Instance.new("Part",avatar);head.Name="Head";head.Size=Vector3.new(2,1,1)
    template.SizeOffset=Vector2.new(0,1)
    local plate=Actor.attachInfo(avatar,template,{team="Marines",rank="Commander",honor=2500000,title="[Genesis]"},"Shown Name")
    assert(plate.Enabled and plate.PlayerToHideFrom==nil and plate.Adornee==head,"Follow the head when sitting and moving")
    assert(plate.SizeOffset==Vector2.zero and plate.ExtentsOffsetWorldSpace==Vector3.zero,"Do not inherit a second vertical offset")
    assert(plate.AlwaysOnTop and plate.LightInfluence==0,"Accessories must not obscure or tint the name")
    assert(plate.DisplayName.Text=="Shown Name"and plate.DisplayName.TextColor3==Color3.fromRGB(175,221,255))
    assert(plate.DisplayName.Position.Y.Scale>=plate.Frame.Size.Y.Scale,"Keep the name below the stats in one shared billboard")
    assert(plate.StudsOffsetWorldSpace.Y-plate.Size.Y.Scale/2>head.Size.Y/2,"The whole group stays above the head")
    assert(plate.Frame.Visible and plate.Frame.Rank.Visible and plate.Frame.Rank.Text=="Commander"and plate.Frame.Title.Visible)
    assert(not frame.Visible,"Leave the real player's information untouched")
    avatar:Destroy();template:Destroy();native:Destroy();nativeRoot:Destroy()
    local teams={}
    for seed=1,40 do
        local stats=Actor.profile(Random.new(seed))
        teams[stats.team]=true
        if stats.team=="Marines"then
            assert(stats.rank=="Seaman Recruit"and stats.honor==0 or stats.rank=="Lieutenant Commander"and stats.honor>=1700000 and stats.honor<=1899999 or stats.rank=="Commander"and stats.honor>=2450000 and stats.honor<=2549999)
        else
            assert(stats.team=="Pirates"and stats.honor>=3500000 and stats.honor<=26000000 and stats.title~="")
        end
        local m=Instance.new("Model");Instance.new("Part",m).Name="HumanoidRootPart"
        local info=Actor.attachInfo(m,nil,stats)
        assert(info.Frame.Bounty.Text:find(stats.team=="Pirates"and "Crew Bounty:"or "Honor:",1,true))
        assert(info.Frame.Logo.Image:find(stats.team=="Pirates"and "3025004395"or "11906397741",1,true))
        assert(math.abs(info.Size.Y.Scale-(stats.title==""and 3.733 or 4.333))<.001,"Collapse the unused title row")
        m:Destroy()
    end
    assert(teams.Marines and teams.Pirates,"Generate both factions")
    tables:Destroy()
    return "Shared head anchor, readable faction names, collapsed title row, delayed sitting and native seat timing passed"
end
