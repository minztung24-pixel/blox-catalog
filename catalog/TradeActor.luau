local AvatarWearables = require(script.Parent.AvatarWearables)
local AvatarBody = require(script.Parent.AvatarBody)
local CloneMovement = require(script.Parent.CloneMovement)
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
function Actor.sitFrame(approach,seated,elapsed)
    local move=math.clamp(elapsed/.72,0,1)
    move=move*move*(3-2*move)
    local frame=approach:Lerp(seated,move)+Vector3.new(0,CloneMovement.hop((elapsed-.2)/.5,.8),0)
    local blend=math.clamp((elapsed-.7)/.3,0,1)
    blend=blend*blend*(3-2*blend)
    return frame,blend,elapsed<.7,elapsed>.2 and elapsed<.7
end
function Actor.departure(elapsed,walkTime)
    return elapsed<.7 and "Jumping"or elapsed<.7+(walkTime or 2)and "Leaving"or "Idle"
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
function Actor.attachInfo(model,template,profile,displayName)
    local root=model.HumanoidRootPart
    local plate=template and template:Clone()or Instance.new("BillboardGui")
    local head=model:FindFirstChild("Head")or root
    local statsHeight=profile.title~=""and 3.333 or 2.733
    local height=statsHeight+1
    plate.Name="InfoBBG";plate.Adornee=head;plate.PlayerToHideFrom=nil;plate.Enabled=true;plate.MaxDistance=100
    plate.AlwaysOnTop=true;plate.LightInfluence=0
    -- The native template already has SizeOffset.Y=.75; adding another head offset doubled the gap.
    plate.SizeOffset=Vector2.zero;plate.Size=UDim2.fromScale(10,height)
    plate.StudsOffset=Vector3.zero;plate.ExtentsOffset=Vector3.zero;plate.ExtentsOffsetWorldSpace=Vector3.zero
    plate.StudsOffsetWorldSpace=Vector3.new(0,head.Size.Y/2+.55+height/2,0)
    if not template then
        local frame=Instance.new("Frame",plate);frame.Name="Frame";frame.Size=UDim2.fromScale(1,1);frame.BackgroundTransparency=1
        for index,name in ipairs({"Rank","Bounty","Title"})do
            local label=Instance.new("TextLabel",frame);label.Name=name;label.BackgroundTransparency=1
            label.Position=UDim2.fromScale(0,({.41,.63,.8})[index]);label.Size=UDim2.fromScale(1,index==1 and .23 or .18)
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
                v.Text=(profile.team=="Pirates"and "Crew Bounty: "or "Honor: ")..tostring(profile.honor):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
                v.Visible=true;v.TextColor3=profile.team=="Pirates"and Color3.fromRGB(255,191,0)or Color3.new(0,1,1)
            elseif v.Name=="Title"then
                v.Text=profile.title;v.Visible=profile.title~=""
                v.TextColor3=profile.titleColor or Color3.fromRGB(255,245,186)
            end
        end
    end
    local frame=plate:FindFirstChild("Frame")
    if frame then
        frame.Position=UDim2.fromScale(0,0);frame.Size=UDim2.fromScale(1,3.333/height)
        local old=frame:FindFirstChild("Logo");if old then old:Destroy()end
        local logo=Instance.new("ImageLabel",frame)
        logo.Name="Logo";logo.BackgroundTransparency=1;logo.AnchorPoint=Vector2.new(.5,0)
        logo.Position=UDim2.fromScale(.5,0);logo.Size=UDim2.fromScale(.125,.4)
        logo.Image=profile.team=="Pirates"and "https://www.roblox.com/Thumbs/Asset.ashx?width=420&height=420&assetId=3025004395"or "rbxassetid://11906397741"
    end
    local name=Instance.new("TextLabel",plate);name.Name="DisplayName";name.BackgroundTransparency=1
    name.Position=UDim2.fromScale(0,(statsHeight+.4)/height);name.Size=UDim2.fromScale(1,.6/height)
    name.Font=Enum.Font.SourceSans;name.RichText=false;name.TextScaled=true;name.TextStrokeTransparency=.5
    name.Text=displayName or model:GetAttribute("DisplayName")or ""
    name.TextColor3=profile.team=="Pirates"and Color3.fromRGB(255,89,89)or Color3.fromRGB(175,221,255)
    plate.Parent=root
    return plate
end
function Actor.profile(random)
    local pirate=random:NextInteger(1,2)==1
    local level=random:NextInteger(1,3)
    if pirate then
        local flash=random:NextInteger(1,2)==1
        return {team="Pirates",rank=({"Sea Wanderers","Crimson Sail","Ocean Dawn"})[level],honor=random:NextInteger(3500000,26000000),
            title=flash and "[The Flash]"or "[God Blade]",titleColor=flash and Color3.fromRGB(175,221,255)or Color3.fromRGB(255,190,255)}
    end
    return {team="Marines",rank=({"Seaman Recruit","Lieutenant Commander","Commander"})[level],
        honor=level==1 and 0 or level==2 and random:NextInteger(1700000,1899999)or random:NextInteger(2450000,2549999),
        title=level==1 and ""or level==2 and "[Celestial Swordsman]"or "[Sea Monster]",
        titleColor=level==2 and Color3.fromRGB(190,255,190)or Color3.fromRGB(255,245,186)}
end
local function route(api,own,seat,character)
    local function floor(point)return CloneMovement.floor(api,character,point)end
    -- Approach beside the chair; the last second settles onto the seat, never through the table.
    for _,side in ipairs({1,-1})do
        local finish=floor(seat.Position+seat.CFrame.RightVector*3.5*side)
        if finish then
            for _,offset in ipairs({Vector3.new(0,0,64),Vector3.new(0,0,-64),Vector3.new(0,0,48),Vector3.new(0,0,-48),Vector3.new(0,0,32),Vector3.new(0,0,-32),Vector3.new(18,0,12),Vector3.new(18,0,-12)})do
                if not api.isCurrent()then return nil end
                local start=floor(own.CFrame:PointToWorldSpace(offset))
                if start and math.abs(start.Y-finish.Y)<2 and (start-finish).Magnitude>=16 then
                    local points=CloneMovement.path(api,start,finish)
                    if points then return points end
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
    local profile=Actor.profile(Random.new())
    model:SetAttribute("Team",profile.team)
    local native=realRoot:FindFirstChild("InfoBBG")
    Actor.attachInfo(model,native,profile,identity.displayName)
    local self={model=model,identity=identity,seat=seat,ownSeat=own,phase="Walking",elapsed=0,profile=profile}
    model:SetAttribute("DisplayName",identity.displayName)
    local links=api.buildLinks(model,root)
    local seatedPoses={}
    for _,joint in ipairs(character:GetDescendants())do
        if joint:IsA("Motor6D")and joint.Part0 and joint.Part1 then
            seatedPoses[joint.Part0.Name.."/"..joint.Name.."/"..joint.Part1.Name]=joint.C0:Inverse()*joint.Part0.CFrame:ToObjectSpace(joint.Part1.CFrame)*joint.C1
        end
    end
    local groundOffset=hum.RigType==Enum.HumanoidRigType.R15 and hum.HipHeight+root.Size.Y/2 or 3
    local seatedFrame=seat.CFrame*own.CFrame:ToObjectSpace(realRoot.CFrame)
    local plan=CloneMovement.plan(points,groundOffset)
    local total=plan.total
    self.walkTime=CloneMovement.travelTime(total,CloneMovement.speed(false))
    local wander=CloneMovement.wander(api,character,model,root,groundOffset)
    local connection,driver
    local worn=AvatarWearables.new(character,model,model,true)
    function self:Destroy(reason)
        if self.closed then return end
        self.closed=true;self.phase="Closed"
        if connection then connection:Disconnect()end
        if driver then driver:Destroy()end
        wander:Destroy();worn:close();model:Destroy()
        if reason and onStop then onStop(reason)end
    end
    local function current()
        return not self.closed and model.Parent and api.isCurrent()and character==api.player.Character and humanoid.Parent==character
            and humanoid.Health>0
    end
    model.Parent=api.Workspace.CurrentCamera or api.Workspace
    worn:refresh()
    if api.createDriver then driver=api.createDriver(model,character,hum.RigType.Name,function()return not self.closed and api.isCurrent()end)end
    local function walkFrame(distance)return plan:frame(distance)end
    local lastWalk=walkFrame(total)
    function self:Leave()
        if self.closed or self.exitElapsed then return false end
        self.exitElapsed=0;self.exitStart=root.CFrame
        self.exitAt=self.phase=="Walking"and math.clamp(total*self.elapsed/self.walkTime,0,total)or total
        self.exitDistance=math.min(6,self.exitAt)
        self.exitWalkTime=math.max(.01,CloneMovement.travelTime(self.exitDistance,CloneMovement.speed(false)))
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
        local alpha=phase=="Seated"and 1 or 0
        local frame=phase=="Walking"and walkFrame(total*self.elapsed/self.walkTime)or seatedFrame
        local walking=phase=="Walking"
        local speed=walking and total/self.walkTime or 0
        local airborne=false
        if phase=="Sitting"then
            frame,alpha,walking,airborne=Actor.sitFrame(lastWalk,seatedFrame,self.elapsed-self.walkTime)
            speed=walking and (lastWalk.Position-seatedFrame.Position).Magnitude/.72 or 0
        end
        if phase=="Walking"then
            local duration=math.min(.65,self.walkTime*.2)
            local jump=CloneMovement.hop((self.elapsed-self.walkTime*.16)/duration,2.2)+CloneMovement.hop((self.elapsed-self.walkTime*.55)/duration,2.2)
            frame+=Vector3.new(0,jump,0);airborne=jump>.01
        end
        if self.exitElapsed then
            self.exitElapsed+=dt;phase=Actor.departure(self.exitElapsed,self.exitWalkTime);alpha=0
            local travel=math.clamp((self.exitElapsed-.7)/self.exitWalkTime,0,1)*self.exitDistance
            local destination=walkFrame(self.exitAt-travel)*CFrame.Angles(0,math.pi,0)
            if phase=="Jumping"then
                local t=math.clamp(self.exitElapsed/.7,0,1)
                frame=self.exitStart:Lerp(destination,t)+Vector3.new(0,4*t*(1-t)*2.2,0)
            else frame=destination end
            walking=phase=="Leaving";speed=walking and self.exitDistance/self.exitWalkTime or 0
            airborne=phase=="Jumping"
            if phase=="Idle"then
                wander:Start(frame)
                frame,walking,speed,airborne=wander:Step(dt);phase=wander.phase
            end
        end
        local nativePose=driver and driver:Step({grounded=not airborne,airState="jump",speed=speed,amount=walking and 1 or 0,running=false})
        if walking and self.elapsed>dt then
            frame=CFrame.new(frame.Position)*root.CFrame.Rotation:Lerp(frame.Rotation,1-math.exp(-dt*14))
        end
        root.CFrame=frame
        for _,link in ipairs(links)do
            local joint=link.joint
            local transform=joint:IsA("Motor6D")and nativePose and joint.Transform or CFrame.identity
            if joint:IsA("Motor6D")and not nativePose then
                local seatedPose=seatedPoses[joint.Part0.Name.."/"..joint.Name.."/"..joint.Part1.Name]
                if alpha>0 and seatedPose then
                    transform=CFrame.identity:Lerp(seatedPose,alpha)
                else
                    local name=joint.Name:lower()
                    local angle=0
                    if name:find("hip")then
                        angle=walking and math.sin(self.elapsed*9+(name:find("left")and 0 or math.pi))*.55 or math.pi/2*alpha
                    elseif name:find("knee")then angle=-math.pi/2*alpha
                    elseif name:find("shoulder")then angle=walking and math.sin(self.elapsed*9+(name:find("left")and math.pi or 0))*.4 or -.12*alpha end
                    transform=CFrame.fromAxisAngle(joint.C0.Rotation:VectorToObjectSpace(Vector3.xAxis),angle)
                end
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

