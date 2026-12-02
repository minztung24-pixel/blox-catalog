local AvatarWearables = require(script.Parent.AvatarWearables)
local AvatarBody = require(script.Parent.AvatarBody)
local Actor={}

function Actor.opposite(own)
    if not own or not own:IsA("Seat")or not own.Parent then return nil end
    local other=own.Parent:FindFirstChild(own.Name=="P1"and "P2"or own.Name=="P2"and "P1"or "")
    if other and other:IsA("Seat")and not other.Occupant then return other end
    return nil
end
function Actor.phase(elapsed,walkTime)
    return elapsed<walkTime and "Walking"or elapsed<walkTime+1 and "Sitting"or "Seated"
end
function Actor.departure(elapsed)
    return elapsed<.7 and "Jumping"or elapsed<2.7 and "Leaving"or "Idle"
end
function Actor.loadAvatar(players,identity,character)
    local description=players:GetHumanoidDescriptionFromUserIdAsync(identity.userId)
    local model
    local ok,why=pcall(function()
        pcall(function()description.UseAvatarSettings=false end)
        local humanoid=character:FindFirstChildOfClass("Humanoid")
        local rig=humanoid and AvatarBody.configure(description,humanoid)or Enum.HumanoidRigType.R15
        model=players:CreateHumanoidModelFromDescriptionAsync(description,rig,Enum.AssetTypeVerification.ClientOnly)
        if humanoid then AvatarBody.fit(model,character)end
    end)
    description:Destroy()
    if not ok then if model then model:Destroy()end;error(why)end
    return model
end
function Actor.attachInfo(model,template,profile)
    local root=model.HumanoidRootPart
    local plate=template and template:Clone()or Instance.new("BillboardGui")
    plate.Name="InfoBBG";plate.Adornee=root;plate.PlayerToHideFrom=nil;plate.Enabled=true;plate.MaxDistance=100
    if not template then
        plate.Size=UDim2.fromScale(10,3.333);plate.StudsOffsetWorldSpace=Vector3.new(0,4,0)
        local frame=Instance.new("Frame",plate);frame.Name="Frame";frame.Size=UDim2.fromScale(1,1);frame.BackgroundTransparency=1
        for index,name in ipairs({"Rank","Bounty","Title"})do
            local label=Instance.new("TextLabel",frame);label.Name=name;label.BackgroundTransparency=1
            label.Position=UDim2.fromScale(0,(index-1)*.25);label.Size=UDim2.fromScale(1,.25)
            label.Font=index==1 and Enum.Font.SourceSansBold or Enum.Font.SourceSans;label.TextScaled=true;label.TextStrokeTransparency=.5
        end
    end
    for _,v in ipairs(plate:GetDescendants())do
        if v:IsA("LuaSourceContainer")then v:Destroy()
        elseif v:IsA("Frame")then v.Visible=true
        elseif v:IsA("TextLabel")then
            v.RichText=false
            if v.Name=="Rank"then v.Text=profile.rank;v.Visible=true;v.TextColor3=Color3.new(1,1,1)
            elseif v.Name=="Bounty"then
                v.Text="Honor: "..tostring(profile.honor):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
                v.Visible=true;v.TextColor3=Color3.new(0,1,1)
            elseif v.Name=="Title"then
                v.Text=profile.title;v.Visible=profile.title~=""
                v.TextColor3=profile.title=="[Genesis]"and Color3.new(1,0,1)or Color3.fromRGB(255,245,186)
            end
        end
    end
    plate.Parent=root
    return plate
end
function Actor.profile(random)
    if random:NextInteger(1,4)==1 then return {rank="Seaman Recruit",honor=0,title=""}end
    return {rank="Commander",honor=random:NextInteger(2450000,2549999),
        title=random:NextInteger(1,2)==1 and "[Sea Monster]"or "[Genesis]"}
end
local function route(api,own,seat,character)
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={character,api.Workspace.CurrentCamera}
    params.RespectCanCollide=true
    local function floor(point)
        local hit=api.Workspace:Raycast(point+Vector3.new(0,3,0),Vector3.new(0,-16,0),params)
        return hit and hit.Normal.Y>.8 and hit.Position or nil
    end
    -- Approach beside the chair; the last second settles onto the seat, never through the table.
    for _,side in ipairs({1,-1})do
        local finish=floor(seat.Position+seat.CFrame.RightVector*3.5*side)
        if finish then
            for _,offset in ipairs({Vector3.new(0,0,24),Vector3.new(0,0,-24),Vector3.new(18,0,12),Vector3.new(18,0,-12)})do
                if not api.isCurrent()then return nil end
                local start=floor(own.CFrame:PointToWorldSpace(offset))
                if start and math.abs(start.Y-finish.Y)<2 and (start-finish).Magnitude>=16 then
                    local path=api.PathfindingService:CreatePath({AgentRadius=1.5,AgentHeight=4,AgentCanJump=false,WaypointSpacing=3})
                    local ok=pcall(path.ComputeAsync,path,start,finish)
                    if ok and path.Status==Enum.PathStatus.Success then
                        local points={start}
                        for _,waypoint in ipairs(path:GetWaypoints())do
                            if (waypoint.Position-points[#points]).Magnitude>.1 then table.insert(points,waypoint.Position)end
                        end
                        if (finish-points[#points]).Magnitude>.1 then table.insert(points,finish)end
                        path:Destroy()
                        return points
                    end
                    path:Destroy()
                end
            end
        end
    end
    return nil
end

function Actor.new(api,identity,onReady,onStop)
    local character=api.player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local own=humanoid and humanoid.SeatPart
    local seat=Actor.opposite(own)
    if not seat then return nil,"Sit at a Trade table with an empty chair opposite first."end
    local points=route(api,own,seat,character)
    if not api.isCurrent()then return nil,"Clone spawn cancelled."end
    if not points then return nil,"No clear walking route to the opposite chair. Try another table."end
    if humanoid.SeatPart~=own or seat.Occupant then return nil,"The table changed. Sit down and try again."end
    local model=Actor.loadAvatar(api.Players,identity,character)
    if not api.isCurrent()or humanoid.SeatPart~=own or seat.Occupant then model:Destroy();return nil,"Clone spawn cancelled: the table changed."end
    api.prepareCopy(model)
    model.Name="CatalogTradeClone";model:SetAttribute("Simulation",true)
    local root=model:FindFirstChild("HumanoidRootPart")
    local realRoot=character:FindFirstChild("HumanoidRootPart")
    local hum=model:FindFirstChildOfClass("Humanoid")
    if not root or not realRoot or not hum then model:Destroy();return nil,"Avatar is not ready to clone."end
    for _,v in ipairs(model:GetDescendants())do if v:IsA("BillboardGui")then v:Destroy()end end
    hum.DisplayName=identity.displayName;hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
    hum.NameDisplayDistance=100;hum.HealthDisplayDistance=0
    local nameplate=Instance.new("BillboardGui")
    nameplate.Name="CatalogDisplayName";nameplate.Adornee=model:FindFirstChild("Head")or root
    nameplate.Size=UDim2.fromScale(5,.5);nameplate.StudsOffsetWorldSpace=Vector3.new(0,1,0)
    nameplate.MaxDistance=100;nameplate.Parent=root
    local label=Instance.new("TextLabel",nameplate)
    label.Name="DisplayName";label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
    label.Font=Enum.Font.SourceSans;label.Text=identity.displayName;label.RichText=false;label.TextScaled=true
    label.TextColor3=Color3.fromRGB(190,200,210);label.TextStrokeTransparency=.5
    local profile=Actor.profile(Random.new())
    local native=realRoot:FindFirstChild("InfoBBG")
    Actor.attachInfo(model,native,profile)
    local self={model=model,identity=identity,seat=seat,ownSeat=own,phase="Walking",elapsed=0,walkTime=Random.new():NextNumber(5,6),profile=profile}
    model:SetAttribute("DisplayName",identity.displayName)
    local links=api.buildLinks(model,root)
    local groundOffset=hum.RigType==Enum.HumanoidRigType.R15 and hum.HipHeight+root.Size.Y/2 or 3
    local seatedFrame=seat.CFrame*own.CFrame:ToObjectSpace(realRoot.CFrame)
    local lengths,total={},0
    for i=2,#points do local length=(points[i]-points[i-1]).Magnitude;lengths[i]=length;total+=length end
    local connection,driver
    local worn=AvatarWearables.new(character,model,model,true)
    function self:Destroy(reason)
        if self.closed then return end
        self.closed=true;self.phase="Closed"
        if connection then connection:Disconnect()end
        if driver then driver:Destroy()end
        worn:close();model:Destroy()
        if reason and onStop then onStop(reason)end
    end
    local function current()
        return not self.closed and model.Parent and api.isCurrent()and character==api.player.Character and humanoid.Parent==character
            and humanoid.Health>0
    end
    model.Parent=api.Workspace.CurrentCamera or api.Workspace
    worn:refresh()
    if api.createDriver then driver=api.createDriver(model,character,hum.RigType.Name,function()return not self.closed and api.isCurrent()end)end
    local function walkFrame(distance)
        for i=2,#points do
            if distance<=lengths[i]or i==#points then
                local a,b=points[i-1],points[i]
                local position=a:Lerp(b,math.clamp(distance/lengths[i],0,1))+Vector3.new(0,groundOffset,0)
                local direction=Vector3.new(b.X-a.X,0,b.Z-a.Z)
                return CFrame.lookAt(position,position+direction)
            end
            distance-=lengths[i]
        end
    end
    local lastWalk=walkFrame(total)
    function self:Leave()
        if self.closed or self.exitElapsed then return false end
        self.exitElapsed=0;self.exitStart=root.CFrame
        self.exitAt=self.phase=="Walking"and math.clamp(total*self.elapsed/self.walkTime,0,total)or total
        self.exitDistance=math.min(6,self.exitAt)
        self.phase="Jumping";model:SetAttribute("Phase",self.phase)
        return true
    end
    local refreshTime=0
    local function step(dt)
        if not current()then self:Destroy("Clone stopped: the character changed.");return end
        if not self.exitElapsed and (humanoid.SeatPart~=own or not own.Parent or not seat.Parent or seat.Occupant)then
            self:Leave()
            if onStop then onStop("Trade ended: you left the table or the opposite chair is occupied.")end
        end
        self.elapsed+=dt
        local phase=Actor.phase(self.elapsed,self.walkTime)
        local sitting=math.clamp(self.elapsed-self.walkTime,0,1)
        local alpha=sitting*sitting*(3-2*sitting)
        local frame=phase=="Walking"and walkFrame(total*self.elapsed/self.walkTime)or lastWalk:Lerp(seatedFrame,alpha)
        local walking=phase=="Walking"
        local speed=walking and total/self.walkTime or 0
        if self.exitElapsed then
            self.exitElapsed+=dt;phase=Actor.departure(self.exitElapsed);alpha=0
            local travel=math.clamp((self.exitElapsed-.7)/2,0,1)*self.exitDistance
            local destination=walkFrame(self.exitAt-travel)*CFrame.Angles(0,math.pi,0)
            if phase=="Jumping"then
                local t=math.clamp(self.exitElapsed/.7,0,1)
                frame=self.exitStart:Lerp(destination,t)+Vector3.new(0,4*t*(1-t)*2.2,0)
            else frame=destination end
            walking=phase=="Leaving";speed=walking and self.exitDistance/2 or 0
        end
        local nativePose=driver and driver:Step({grounded=phase~="Jumping",airState="jump",speed=speed,amount=walking and 1 or 0})
        root.CFrame=frame
        for _,link in ipairs(links)do
            local joint=link.joint
            local transform=joint:IsA("Motor6D")and nativePose and joint.Transform or CFrame.identity
            if joint:IsA("Motor6D")and not nativePose then
                local name=joint.Name:lower()
                local angle=0
                if name:find("hip")then
                    angle=walking and math.sin(self.elapsed*9+(name:find("left")and 0 or math.pi))*.55 or math.pi/2*alpha
                elseif name:find("knee")then angle=-math.pi/2*alpha
                elseif name:find("shoulder")then angle=walking and math.sin(self.elapsed*9+(name:find("left")and math.pi or 0))*.4 or -.12*alpha end
                transform=CFrame.fromAxisAngle(joint.C0.Rotation:VectorToObjectSpace(Vector3.xAxis),angle)
            end
            link.child.CFrame=link.forward and link.parent.CFrame*joint.C0*transform*joint.C1:Inverse()
                or link.parent.CFrame*joint.C1*transform:Inverse()*joint.C0:Inverse()
        end
        worn:sync();refreshTime+=dt
        if refreshTime>.3 then refreshTime=0;worn:refresh()end
        if phase~=self.phase then self.phase=phase;model:SetAttribute("Phase",phase)end
        if not self.exitElapsed and phase=="Seated"and not self.opened then
            self.opened=true
            task.spawn(function()if current()then onReady(self)end end)
        end
    end
    step(0)
    if self.closed then return nil,"The table changed before the clone could spawn."end
    connection=api.RunService.RenderStepped:Connect(step)
    return self
end
return Actor
