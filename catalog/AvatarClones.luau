local AvatarBody = require(script.Parent.AvatarBody)
local AvatarWearables = require(script.Parent.AvatarWearables)
local TradeActor = require(script.Parent.TradeActor)
local CloneMovement = require(script.Parent.CloneMovement)
local AvatarClones={}
function AvatarClones.start(resolveCatalogMotionPack)
-- Separate clone controller; all clone instances and camera changes stay local.
do
local function createCloneSocialFeature(api)
    assert(type(api) == "table", "companion feature requires api")
    local Players = assert(api.Players)
    local UserService = assert(api.UserService)
    local Workspace = assert(api.Workspace)
    local player = assert(api.player)
    local getClone = assert(api.getClone)
    local worldParent = assert(api.worldParent)
    local packs = {
        community = {idle=126354114956642, walk=106810508343012,
            run=124765145869332, jump=115715495289805, fall=93993406355955},
        aura = {idle=73137983344853, walk=75183215343859,
            run=123973978164540, jump=129527230938281, fall=99457463463495},
    }
    local poses = {"idle", "walk", "run", "jump", "fall"}
    local self = {}
    local destroyed, active, generation = false, false, 0
    local actorGeneration = {0, 0}
    local actors, usernames = {}, {"", ""}
    local motionKeys = {"default", "default"}
    local elapsed = 0
    local cloneRef, cloneConnection, characterConnection
    local clips = {}
    local folder = Instance.new("Folder")
    folder.Name = "CloneCompanionsLocalOnly"
    folder.Parent = worldParent

    local function report(message)
        if not destroyed and type(api.onStatus) == "function" then
            pcall(api.onStatus, message)
        end
    end
    local function currentClone()
        local ok, model = pcall(getClone)
        if ok and model and model:IsA("Model") and model.Parent then return model end
        return nil
    end
    local function cloneRoot(clone)
        local root = clone:FindFirstChild("HumanoidRootPart", true)
        return root and root:IsA("BasePart") and root or nil
    end
    local function cloneCenter(clone)
        local root = cloneRoot(clone)
        return root and root.Position or clone:GetPivot().Position
    end
    local function validIndex(index)
        return type(index) == "number" and (index == 1 or index == 2)
    end
    local function username(raw)
        if type(raw) ~= "string" then return nil end
        local name = raw:match("^%s*(.-)%s*$"):gsub("^@", "")
        if #name < 3 or #name > 20 or not name:match("^[%w_]+$") then return nil end
        return name
    end
    local rayParams, rayClone, rayCharacter
    local function paramsFor(clone)
        if rayParams and rayClone==clone and rayCharacter==player.Character then
            return rayParams
        end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local excluded = {folder, clone}
        if player.Character then excluded[#excluded+1] = player.Character end
        params.FilterDescendantsInstances = excluded
        params.RespectCanCollide = true
        params.IgnoreWater = true
        rayParams, rayClone, rayCharacter = params, clone, player.Character
        return params
    end
    local function floorAt(point, params)
        local hit = Workspace:Raycast(point + Vector3.new(0,5,0),
            Vector3.new(0,-24,0), params)
        if hit and hit.Normal.Y >= 0.75 then return hit.Position.Y end
        return nil
    end
    local footprints = {Vector3.new(.6,0,0), Vector3.new(-.6,0,0),
        Vector3.new(0,0,.6), Vector3.new(0,0,-.6)}
    local function safeFloor(point, clone)
        local params = paramsFor(clone)
        local y = floorAt(point, params)
        if not y then return nil end
        for _, offset in ipairs(footprints) do
            local sideY = floorAt(point + offset, params)
            if not sideY or math.abs(sideY-y) > .65 then return nil end
            local hit = Workspace:Raycast(Vector3.new(point.X,y+1.2,point.Z),
                offset.Unit*.7, params)
            if hit and hit.Normal.Y < .7 then return nil end
        end
        return y
    end
    local function wallBetween(from, to, floorY, clone)
        local delta = Vector3.new(to.X-from.X, 0, to.Z-from.Z)
        if delta.Magnitude < .02 then return false end
        local params = paramsFor(clone)
        for _, height in ipairs({.65,2.2}) do
            local origin = Vector3.new(from.X,floorY+height,from.Z)
            local hit = Workspace:Raycast(origin, delta.Unit*(delta.Magnitude+.5), params)
            if hit and hit.Normal.Y < .7 then return true end
        end
        return false
    end
    local function releaseTracks(actor)
        actor.motionGeneration += 1
        local bank = actor.bank
        actor.bank, actor.currentPose = nil, nil
        if bank then
            for _, entry in pairs(bank) do
                pcall(function() entry.track:Stop(0) end)
                entry.track:Destroy()
                entry.animation:Destroy()
            end
        end
    end
    local function destroyActor(actor)
        if not actor then return end
        if actors[actor.index] == actor and type(api.onActorModel) == "function" then
            pcall(api.onActorModel, actor.index, nil)
        end
        releaseTracks(actor)
        actor.model:Destroy()
    end
    local function clearActors()
        for index=1,2 do
            destroyActor(actors[index])
            actors[index] = nil
        end
    end
    local function disconnectClone()
        if cloneConnection then cloneConnection:Disconnect(); cloneConnection=nil end
        cloneRef = nil
    end
    function self:Stop()
        if destroyed then return end
        generation += 1
        actorGeneration[1] += 1
        actorGeneration[2] += 1
        active = false
        disconnectClone()
        clearActors()
        usernames[1],usernames[2]="",""
        elapsed = 0
        report("Đã xóa 2 nhân vật cục bộ.")
    end
    function self:IsActive()
        return active and not destroyed
    end
    local function bindClone(model)
        if model == cloneRef then return end
        disconnectClone()
        cloneRef = model
        cloneConnection = model.Destroying:Connect(function()
            if destroyed or not active or cloneRef ~= model then return end
            disconnectClone()
            clearActors()
            generation += 1
            local token = generation
            task.spawn(function()
                local deadline = os.clock()+2
                while active and not destroyed and generation==token
                    and os.clock()<deadline do
                    local replacement = currentClone()
                    if replacement and replacement~=model then
                        self:Start(usernames[1],usernames[2])
                        return
                    end
                    task.wait(.1)
                end
                if active and generation==token then self:Stop() end
            end)
        end)
    end
    local function cleanModel(model)
        -- Avatar generation can use AnimationConstraints; convert them for
        -- the anchored pose solver before removing executable descendants.
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("AnimationConstraint") then
                local a,b=item.Part0,item.Part1
                if a and b and a:IsDescendantOf(model) and b:IsDescendantOf(model) then
                    local motor=Instance.new("Motor6D")
                    motor.Name=item.Name
                    motor.Part0,motor.Part1=a,b
                    motor.C0,motor.C1=item.C0,item.C1
                    motor.Parent=item.Parent
                end
                item:Destroy()
            end
        end
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("LuaSourceContainer") or item:IsA("Tool")
                or item:IsA("RemoteEvent") or item:IsA("RemoteFunction")
                or item:IsA("Sound") or item:IsA("ProximityPrompt") then
                item:Destroy()
            elseif item:IsA("BasePart") then
                item.Anchored=true
                item.CanCollide=false
                item.CanTouch=false
                item.CanQuery=false
            end
        end
        local humanoid=model:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
            humanoid.AutoRotate=false
            pcall(function() humanoid.EvaluateStateMachine=false end)
            pcall(function() humanoid.AutomaticScalingEnabled=false end)
        end
    end
    local function buildLinks(model, root)
        local links,pending,known={},{},{[root]=true}
        for _, joint in ipairs(model:GetDescendants()) do
            if joint:IsA("JointInstance") and joint.Part0 and joint.Part1
                and joint.Part0:IsDescendantOf(model) and joint.Part1:IsDescendantOf(model) then
                pending[#pending+1]=joint
            end
        end
        while #pending>0 do
            local progressed=false
            for index=#pending,1,-1 do
                local joint=pending[index]
                local a,b=joint.Part0,joint.Part1
                if known[a] or known[b] then
                    if not known[a] or not known[b] then
                        local forward=known[a]==true
                        links[#links+1]={joint=joint,parent=forward and a or b,
                            child=forward and b or a,forward=forward,
                            motor=joint:IsA("Motor6D"),
                            motionName=joint.Name:gsub("%s",""):lower(),
                            invC0=joint.C0:Inverse(),invC1=joint.C1:Inverse()}
                        known[forward and b or a]=true
                    end
                    table.remove(pending,index)
                    progressed=true
                end
            end
            if not progressed then break end
        end
        return links
    end
    local function nativeTransform(actor, name)
        local stride=math.sin(actor.phase)*math.min(.46,actor.speed*.18)
        if actor.action=="jump" then
            if name=="lefthip" or name=="righthip" then
                return CFrame.Angles(-.35,0,0)
            elseif name=="leftshoulder" or name=="rightshoulder" then
                return CFrame.Angles(-.55,0,0)
            end
        end
        if name=="lefthip" then return CFrame.Angles(stride,0,0) end
        if name=="righthip" then return CFrame.Angles(-stride,0,0) end
        if name=="leftshoulder" then return CFrame.Angles(-stride*.7,0,0) end
        if name=="rightshoulder" then return CFrame.Angles(stride*.7,0,0) end
        if name=="leftknee" then
            return CFrame.Angles(-math.max(0,math.sin(actor.phase))*.25,0,0)
        end
        if name=="rightknee" then
            return CFrame.Angles(-math.max(0,-math.sin(actor.phase))*.25,0,0)
        end
        return CFrame.identity
    end
    local function poseActor(actor)
        local packEntry=actor.bank and actor.currentPose
            and actor.bank[actor.currentPose]
        local usePack=packEntry and packEntry.track.Length>0
        for _, link in ipairs(actor.links) do
            local joint=link.joint
            local transform=CFrame.identity
            if link.motor then
                transform=usePack and joint.Transform
                    or nativeTransform(actor,link.motionName)
            end
            if link.parent.Parent and link.child.Parent then
                local frame
                if link.forward then
                    frame=link.parent.CFrame*joint.C0*transform*link.invC1
                else
                    frame=link.parent.CFrame*joint.C1
                        *transform:Inverse()*link.invC0
                end
                if link.child.CFrame~=frame then link.child.CFrame=frame end
            end
        end
    end
    local function placeActor(actor,bob)
        local frame=CFrame.new(actor.position+Vector3.new(0,bob,0))
            *CFrame.Angles(0,actor.facing,0)
        if actor.lastFrame==frame and actor.root.CFrame==frame then return end
        actor.lastFrame=frame
        actor.model:PivotTo(frame*actor.rootRelative:Inverse())
    end
    local function visibleFootBottom(model)
        for _, names in ipairs({{"LeftFoot","RightFoot"},
            {"Left Leg","Right Leg"},{"LeftLowerLeg","RightLowerLeg"}}) do
            local lowest
            for _, name in ipairs(names) do
                local part=model:FindFirstChild(name)
                if part and part:IsA("BasePart") and part.Transparency<.95 then
                    local half=part.Size*.5
                    local frame=part.CFrame
                    local radius=math.abs(frame.RightVector.Y)*half.X
                        +math.abs(frame.UpVector.Y)*half.Y
                        +math.abs(frame.LookVector.Y)*half.Z
                    local bottom=part.Position.Y-radius
                    lowest=lowest and math.min(lowest,bottom) or bottom
                end
            end
            if lowest then return lowest end
        end
        return nil
    end
    local function footOffset(model,root)
        local lowest=visibleFootBottom(model)
        if lowest then return math.clamp(root.Position.Y-lowest,.1,8) end
        local humanoid=model:FindFirstChildOfClass("Humanoid")
        return math.clamp(root.Size.Y*.5+
            math.max(humanoid and humanoid.HipHeight or 0,2),.1,8)
    end
    local function descriptionClips(description)
        local result={}
        if not description then return result end
        for _, pose in ipairs(poses) do
            local property=pose:sub(1,1):upper()..pose:sub(2).."Animation"
            local ok,id=pcall(function() return description[property] end)
            if ok and type(id)=="number" and id>0 then
                result[pose]="rbxassetid://"..tostring(id)
            end
        end
        return result
    end
    local function modelClips(model,fallback)
        local result=table.clone(fallback)
        local animate=model:FindFirstChild("Animate",true)
        if not animate then return result end
        -- Capture the generated avatar's own Animate assets before cleanModel
        -- removes scripts. Folder names identify the pose on both rig types.
        for _, pose in ipairs(poses) do
            local group=animate:FindFirstChild(pose)
            if group then
                if group:IsA("Animation") and group.AnimationId~="" then
                    result[pose]=group.AnimationId
                else
                    for _, child in ipairs(group:GetDescendants()) do
                        if child:IsA("Animation") and child.AnimationId~="" then
                            result[pose]=child.AnimationId
                            break
                        end
                    end
                end
            end
        end
        return result
    end
    local function resolvePack(key)
        if clips[key] then return clips[key] end
        local resolved=resolveCatalogMotionPack(packs[key],poses)
        clips[key]=resolved
        return resolved
    end
    local function preparePack(actor,key)
        releaseTracks(actor)
        actor.motionKey=key
        local useCustom=key~="default" and actor.rig==Enum.HumanoidRigType.R15
        local source=useCustom and packs[key] or actor.defaultClips
        if not source or not next(source) then return end
        local humanoid=actor.model:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end
        local animator=humanoid:FindFirstChildOfClass("Animator")
        if not animator then animator=Instance.new("Animator"); animator.Parent=humanoid end
        local token,generationAtStart=actor.motionGeneration,generation
        task.spawn(function()
            local bank={}
            local function valid()
                return active and not destroyed and generation==generationAtStart
                    and actors[actor.index]==actor and actor.model.Parent==folder
                    and actor.motionGeneration==token and actor.motionKey==key
            end
            local resolved
            if useCustom then
                local ok,result=pcall(resolvePack,key)
                if not ok then
                    if valid() then report("Gói chuyển động "..key.." lỗi: "..tostring(result)) end
                    return
                end
                resolved=result
            end
            for _, pose in ipairs(poses) do
                if not valid() then break end
                if source[pose] then
                    local animation=Instance.new("Animation")
                    local ok,entry=pcall(function()
                        animation.AnimationId=useCustom and resolved[pose]
                            or source[pose]
                        local track=animator:LoadAnimation(animation)
                        track.Priority=pose=="idle" and Enum.AnimationPriority.Idle
                            or pose=="jump" and Enum.AnimationPriority.Action
                            or Enum.AnimationPriority.Movement
                        track.Looped=pose~="jump"
                        return {animation=animation,track=track}
                    end)
                    if ok then bank[pose]=entry else animation:Destroy() end
                end
            end
            if valid() and next(bank) then actor.bank=bank; return end
            for _, entry in pairs(bank) do
                entry.track:Destroy()
                entry.animation:Destroy()
            end
        end)
    end
    local function updateTrack(actor)
        local bank=actor.bank
        if not bank then return end
        local wanted=actor.action=="jump" and "jump"
            or actor.speed>.3 and "walk" or "idle"
        local entry=bank[wanted]
        if not entry or entry.track.Length<=0 then
            if actor.currentPose and bank[actor.currentPose] then
                bank[actor.currentPose].track:Stop(.1)
            end
            actor.currentPose=nil
            return
        end
        if actor.currentPose~=wanted or not entry.track.IsPlaying then
            if actor.currentPose and bank[actor.currentPose] then
                bank[actor.currentPose].track:Stop(.12)
            end
            actor.currentPose=wanted
            entry.track:Play(.12,1,wanted=="walk"
                and math.clamp(actor.speed/6,.65,1.15) or 1)
        elseif wanted=="walk" then
            entry.track:AdjustSpeed(math.clamp(actor.speed/6,.65,1.15))
        end
    end
    local function spawnPoint(index,clone,oldActor)
        if oldActor then
            local anchor=oldActor.anchor
            local y=safeFloor(anchor,clone)
            if y then return Vector3.new(anchor.X,y,anchor.Z) end
        end
        local root=cloneRoot(clone)
        local center=cloneCenter(clone)
        local frame=root and root.CFrame or clone:GetPivot()
        local side=index==1 and -1 or 1
        for _, candidate in ipairs({{3.2,1.5},{4,.3},{4.5,-1.5},{5.1,1.8}}) do
            local point=center+frame.RightVector*side*candidate[1]
                +frame.LookVector*candidate[2]
            local y=safeFloor(point,clone)
            local other=actors[3-index]
            if y and (not other or (point-other.anchor).Magnitude>2.4)
                and not wallBetween(center,point,y,clone) then
                return Vector3.new(point.X,y,point.Z)
            end
        end
        return nil
    end
    local function loadActor(index,name,lifeToken,actorToken,clone)
        local model,description
        local shownName=name
        local ok,problem=pcall(function()
            local userId=Players:GetUserIdFromNameAsync(name)
            local roomPlayer=Players:GetPlayerByUserId(userId)
            if roomPlayer and type(roomPlayer.DisplayName)=="string" and roomPlayer.DisplayName~="" then
                shownName=roomPlayer.DisplayName
            else
                local okUsers,users=pcall(function()
                    return UserService:GetUserInfosByUserIdsAsync({userId})
                end)
                if okUsers and type(users)=="table" and type(users[1])=="table"
                    and type(users[1].DisplayName)=="string" and users[1].DisplayName~="" then
                    shownName=users[1].DisplayName
                end
            end
            local info=Players:GetCharacterAppearanceInfoAsync(userId)
            local rig=type(info)=="table" and info.playerAvatarType
            if rig~="R6" and rig~="R15" then error("missing R6/R15 rig type") end
            description=Players:GetHumanoidDescriptionFromUserIdAsync(userId)
            pcall(function() description.UseAvatarSettings=false end)
            local native=player.Character
            local humanoid=native and native:FindFirstChildOfClass("Humanoid")
            local modelRig=rig=="R6"and Enum.HumanoidRigType.R6 or Enum.HumanoidRigType.R15
            if game.GameId==994732206 and humanoid then modelRig=AvatarBody.configure(description,humanoid)end
            model=Players:CreateHumanoidModelFromDescriptionAsync(description,
                modelRig,Enum.AssetTypeVerification.ClientOnly)
            if game.GameId==994732206 and humanoid then AvatarBody.fit(model,native)end
        end)
        local fallbackClips=descriptionClips(description)
        if description then description:Destroy() end
        local function valid()
            return not destroyed and active and lifeToken==generation
                and actorToken==actorGeneration[index] and currentClone()==clone
        end
        if not ok or not model then
            if model then model:Destroy() end
            if valid() then report("Không tải được @"..name..": "..tostring(problem)) end
            return
        end
        if not valid() then model:Destroy(); return end
        local actor
        local setupOk,setupError=pcall(function()
            local root=model:FindFirstChild("HumanoidRootPart",true)
            local humanoid=model:FindFirstChildOfClass("Humanoid")
            if not root or not root:IsA("BasePart") or not humanoid then
                error("avatar missing root or Humanoid")
            end
            humanoid.DisplayName=shownName
            local defaultClips=modelClips(model,fallbackClips)
            cleanModel(model)
            model.Name="LocalCompanion"..index.."_"..name
            local anchor=spawnPoint(index,clone,actors[index])
            if not anchor then error("no safe ground near clone") end
            local height=footOffset(model,root)
            local center=cloneCenter(clone)
            local toward=Vector3.new(center.X-anchor.X,0,center.Z-anchor.Z)
            local facing=toward.Magnitude>.01
                and math.atan2(-toward.X,-toward.Z) or 0
            actor={index=index,model=model,root=root,rig=humanoid.RigType,
                rootRelative=model:GetPivot():ToObjectSpace(root.CFrame),
                links=buildLinks(model,root),anchor=anchor,
                position=anchor+Vector3.new(0,height,0),footOffset=height,
                facing=facing,speed=0,phase=index*1.6,action="idle",
                nextAction=os.clock()+3+index*2+math.random()*3,
                motionKey="default",motionGeneration=0,
                defaultClips=defaultClips,parts={}}
            for _, item in ipairs(model:GetDescendants()) do
                if item:IsA("BasePart") then actor.parts[#actor.parts+1]=item end
            end
            model.Parent=folder
            placeActor(actor,0)
            poseActor(actor)
            -- Package limbs may start at the root before the first manual pose.
            -- Measure the feet after posing, then align that geometry to ground.
            local bottom=visibleFootBottom(model)
            if bottom then
                actor.footOffset=math.clamp(actor.footOffset+anchor.Y-bottom,.1,12)
                actor.position=anchor+Vector3.new(0,actor.footOffset,0)
                placeActor(actor,0)
            end
        end)
        if not setupOk or not valid() then
            model:Destroy()
            if valid() then report("Không đặt được @"..name..": "..tostring(setupError)) end
            return
        end
        local previous=actors[index]
        actors[index]=actor
        usernames[index]=name
        destroyActor(previous)
        if type(api.onActorModel)=="function" then
            local attached,attachError=pcall(api.onActorModel,index,model,shownName)
            if not attached then report("Danh hiệu bạn "..index.." lỗi: "..tostring(attachError)) end
        end
        preparePack(actor,motionKeys[index])
        report("Đã áp dụng @"..name.." cho nhân vật "..index..".")
    end
    function self:Start(first,second)
        if destroyed then return false end
        local firstName,secondName=username(first),username(second)
        local firstText=type(first)=="string" and first:match("^%s*(.-)%s*$") or ""
        local secondText=type(second)=="string" and second:match("^%s*(.-)%s*$") or ""
        if (firstText~="" and not firstName) or (secondText~="" and not secondName) then
            report("Username Roblox không hợp lệ (3–20 ký tự).")
            return false
        end
        if not firstName and not secondName then
            report("Nhập ít nhất 1 username Roblox.")
            return false
        end
        if firstName and secondName and firstName:lower()==secondName:lower() then
            report("Hãy chọn 2 username khác nhau.")
            return false
        end
        local clone=currentClone()
        if not clone then report("Hãy đặt bản sao trước."); return false end
        self:Stop()
        active=true
        usernames[1],usernames[2]=firstName or "",secondName or ""
        bindClone(clone)
        local lifeToken=generation
        for index=1,2 do
            local name=usernames[index]
            if name~="" then
                actorGeneration[index]+=1
                task.spawn(loadActor,index,name,lifeToken,actorGeneration[index],clone)
            end
        end
        report("Đang tải nhân vật cục bộ...")
        return true
    end
    function self:ApplyActor(index,raw)
        if destroyed or not validIndex(index) then return false end
        local name=username(raw)
        if not name then report("Username Roblox không hợp lệ."); return false end
        if active and usernames[3-index]~="" and usernames[3-index]:lower()==name:lower() then
            report("Hãy chọn username khác nhân vật còn lại.")
            return false
        end
        local clone=currentClone()
        if not clone then report("Hãy đặt bản sao trước."); return false end
        if not active then
            active=true
            usernames[1],usernames[2]="",""
            bindClone(clone)
        elseif clone~=cloneRef then return false end
        -- Keep the requested avatar across a clone replacement while its
        -- appearance is still loading asynchronously.
        usernames[index]=name
        actorGeneration[index]+=1
        task.spawn(loadActor,index,name,generation,actorGeneration[index],clone)
        report("Đang áp dụng @"..name.." cho nhân vật "..index.."...")
        return true
    end
    function self:SetMotionPack(index,key)
        if destroyed or not validIndex(index) or type(key)~="string"
            or (key~="default" and not packs[key]) then return false end
        motionKeys[index]=key
        local actor=actors[index]
        if actor then
            preparePack(actor,key)
            if actor.rig~=Enum.HumanoidRigType.R15 and key~="default" then
                report("Nhân vật "..index.." dùng R6; đang dùng dáng R6 an toàn.")
            end
        end
        return true
    end
    local function chooseAction(actor,clone,now)
        actor.nextAction=now+5+math.random()*7+actor.index*.35
        if math.random()<.25 then
            local ceiling=Workspace:Raycast(actor.position+Vector3.new(0,1,0),
                Vector3.new(0,3.5,0),paramsFor(clone))
            if not ceiling then
                actor.action="jump"
                actor.jumpStart=now
                actor.jumpDuration=.68+math.random()*.12
                return
            end
        end
        local center=cloneCenter(clone)
        local other=actors[3-actor.index]
        for _=1,8 do
            local angle=math.random()*math.pi*2
            local radius=1+math.random()
            local goal=actor.anchor+Vector3.new(math.cos(angle)*radius,0,
                math.sin(angle)*radius)
            local y=safeFloor(goal,clone)
            local nearClone=Vector3.new(goal.X-center.X,0,goal.Z-center.Z).Magnitude<2.25
            local nearOther=other and (goal-other.anchor).Magnitude<2.1
            if y and math.abs(y-actor.anchor.Y)<=.7
                and not nearClone and not nearOther
                and not wallBetween(actor.position,goal,y,clone) then
                actor.goal=Vector3.new(goal.X,y+actor.footOffset,goal.Z)
                actor.action="step"
                actor.pace=4.5+math.random()
                actor.actionUntil=now+1
                return
            end
        end
        actor.action="idle"
    end
    function self:Step(dt)
        if destroyed or not active then return end
        elapsed+=math.clamp(type(dt)=="number" and dt or 0,0,.1)
        if elapsed<1/30 then return end
        local step=math.min(elapsed,.1)
        elapsed=0
        local clone=currentClone()
        if not cloneRef then return end
        if not clone or clone~=cloneRef then self:Stop(); return end
        local now=os.clock()
        for index=1,2 do
            local actor=actors[index]
            if actor and actor.model.Parent==folder then
                local bob=0
                if actor.action=="jump" then
                    local progress=(now-actor.jumpStart)/actor.jumpDuration
                    if progress>=1 then actor.action="idle"
                    else bob=4*1.15*progress*(1-progress) end
                elseif actor.action=="step" then
                    local delta=Vector3.new(actor.goal.X-actor.position.X,0,
                        actor.goal.Z-actor.position.Z)
                    if delta.Magnitude<.08 or now>=actor.actionUntil then
                        actor.action="idle"
                    else
                        local pace=actor.pace
                        local move=delta.Unit*math.min(delta.Magnitude,pace*step)
                        local nextPosition=actor.position+move
                        local y=safeFloor(nextPosition,clone)
                        local other=actors[3-index]
                        local tooClose=other and
                            (nextPosition-other.position).Magnitude<1.8
                        if y and math.abs(y-actor.anchor.Y)<=.7
                            and not tooClose
                            and not wallBetween(actor.position,nextPosition,y,clone) then
                            actor.position=Vector3.new(nextPosition.X,
                                y+actor.footOffset,nextPosition.Z)
                            actor.speed=move.Magnitude/step
                            local target=math.atan2(-move.X,-move.Z)
                            local turn=math.atan2(math.sin(target-actor.facing),
                                math.cos(target-actor.facing))
                            actor.facing+=turn*(1-math.exp(-step*12))
                        else
                            actor.action="idle"
                        end
                    end
                end
                if actor.action=="idle" and now>=actor.nextAction then
                    chooseAction(actor,clone,now)
                end
                if actor.action~="step" then
                    actor.speed+=(0-actor.speed)*(1-math.exp(-step*8))
                end
                actor.phase+=actor.speed*step*2.5
                if actor.action=="step" then
                    bob+=math.abs(math.sin(actor.phase))*.035
                end
                updateTrack(actor)
                placeActor(actor,bob)
                poseActor(actor)
                -- Recheck rarely: cleanModel already sets these before parenting.
                if not actor.collisionCheckedAt or now-actor.collisionCheckedAt>=1 then
                    actor.collisionCheckedAt=now
                    for _, part in ipairs(actor.parts) do
                        if part.Parent then
                            if not part.Anchored then part.Anchored=true end
                            if part.CanCollide then part.CanCollide=false end
                            if part.CanTouch then part.CanTouch=false end
                            if part.CanQuery then part.CanQuery=false end
                        end
                    end
                end
            end
        end
    end
    function self:Destroy()
        if destroyed then return end
        self:Stop()
        destroyed=true
        if characterConnection then characterConnection:Disconnect() end
        folder:Destroy()
    end
    characterConnection=player.CharacterRemoving:Connect(function()
        if not destroyed then self:Stop() end
    end)
    return self
end

-- LocalScript (StarterPlayerScripts): the avatar copy exists only on this client.
-- They do not change the server character or fool other players/clients/scanners.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = type(getgenv) == "function" and getgenv() or _G
local integrationState = env.__bloxCatalogVisualWeaponPicker
local hostPage = type(integrationState) == "table" and integrationState.alive and integrationState.CloneHostPage or nil
local instanceKey = "BloxCatalogDecoy_" .. player.UserId
local guiName = instanceKey .. "_Gui"
local folderName = instanceKey .. "_World"

-- A second run replaces only this script's previous UI, connections, and visuals.
local previousCleanup = env[instanceKey] or _G[instanceKey]
if type(previousCleanup) == "function" then
	pcall(previousCleanup)
end
if env ~= _G then _G[instanceKey] = nil end

local previousGui = playerGui:FindFirstChild(guiName)
if previousGui then
	previousGui:Destroy()
end
local previousFolder = Workspace:FindFirstChild(folderName)
if previousFolder then
	previousFolder:Destroy()
end

local folder = Instance.new("Folder")
folder.Name = folderName
folder.Parent = Workspace

local gui = Instance.new("ScreenGui")
gui.Name = guiName
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 1000
if not hostPage then gui.Parent = playerGui end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(306, 466)
panel.Position = UDim2.new(0.5, -180, 0, 90)
panel.BackgroundColor3 = Color3.fromRGB(25, 18, 43)
panel.BorderSizePixel = 0
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 9)
corner.Parent = panel
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(119, 76, 176)
stroke.Thickness = 1.5
stroke.Parent = panel

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.PaddingTop = UDim.new(0, 12)
padding.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = panel

local function makeLabel(name, order, height, text, color, size)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, height)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Parent = panel
	return label
end

local header = Instance.new("Frame")
header.Name = "DragHeader"
header.LayoutOrder = 1
header.Size = UDim2.new(1, 0, 0, 32)
header.BackgroundTransparency = 1
header.Active = true
header.Parent = panel

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -36, 1, 0)
title.BackgroundTransparency = 1
title.Text = "THT  /  BẢN SAO CỤC BỘ"
title.TextColor3 = Color3.fromRGB(236, 216, 255)
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Active = true
title.Parent = header

local collapseButton = Instance.new("TextButton")
collapseButton.Name = "Collapse"
collapseButton.Position = UDim2.new(1, -28, 0, 0)
collapseButton.Size = UDim2.fromOffset(28, 27)
collapseButton.BackgroundColor3 = Color3.fromRGB(74, 47, 107)
collapseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
collapseButton.Text = "−"
collapseButton.TextSize = 18
collapseButton.Font = Enum.Font.GothamBold
collapseButton.Parent = header
local status = makeLabel("Status", 2, 46, "CHỈ TRÊN MÁY BẠN  •  Chọn chỗ đặt bản sao.", Color3.fromRGB(210, 189, 231), 12)

local usernameBox = Instance.new("TextBox")
usernameBox.Name = "AvatarUsername"
usernameBox.LayoutOrder = 3
usernameBox.Size = UDim2.new(1, 0, 0, 32)
usernameBox.BackgroundColor3 = Color3.fromRGB(43, 32, 65)
usernameBox.BorderSizePixel = 0
usernameBox.ClearTextOnFocus = false
usernameBox.PlaceholderText = "Username Roblox để đổi avatar cục bộ"
usernameBox.Text = ""
usernameBox.TextColor3 = Color3.fromRGB(245, 247, 255)
usernameBox.PlaceholderColor3 = Color3.fromRGB(167, 149, 190)
usernameBox.TextSize = 12
usernameBox.Font = Enum.Font.Gotham
usernameBox.Parent = panel
local usernameCorner = Instance.new("UICorner")
usernameCorner.CornerRadius = UDim.new(0, 6)
usernameCorner.Parent = usernameBox
local visualizerAtStart = playerGui:FindFirstChild("BloxCatalogVisualizer")
local previousAvatarBox = visualizerAtStart and visualizerAtStart:FindFirstChild("AvatarUsername", true)
if previousAvatarBox and previousAvatarBox:IsA("TextBox") then
	usernameBox.Text = previousAvatarBox.Text
end

local function makeButton(name, order, caption, color)
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.Size = UDim2.new(1, 0, 0, 32)
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Text = caption
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 13
	button.Font = Enum.Font.GothamMedium
	button.AutoButtonColor = true
	button.Parent = panel
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 6)
	buttonCorner.Parent = button
	return button
end

local applyAvatarButton = makeButton("ApplyAvatar", 4, "Áp dụng avatar theo username", Color3.fromRGB(116, 69, 177))
local placeButton = makeButton("Place", 5, "Đặt bản sao tại điểm chọn", Color3.fromRGB(83, 58, 139))
local refreshButton = makeButton("Refresh", 6, "Làm mới ngoại hình và gậy", Color3.fromRGB(73, 83, 139))
local viewButton = makeButton("View", 7, "Xem từ bản sao", Color3.fromRGB(80, 58, 124))
local controlButton = makeButton("Control", 8, "Điều khiển bản sao: TẮT", Color3.fromRGB(118, 65, 149))
local function makeSocialNameBox(name, order, placeholder)
	local box = Instance.new("TextBox")
	box.Name = name
	box.LayoutOrder = order
	box.Size = UDim2.new(1, 0, 0, 32)
	box.BackgroundColor3 = Color3.fromRGB(43, 32, 65)
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.PlaceholderText = placeholder
	box.Text = ""
	box.TextColor3 = Color3.fromRGB(245, 247, 255)
	box.PlaceholderColor3 = Color3.fromRGB(167, 149, 190)
	box.TextSize = 12
	box.Font = Enum.Font.Gotham
	box.Parent = panel
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0, 6)
	rounded.Parent = box
	return box
end
local socialNameA = makeSocialNameBox("SocialUsername1", 9, "@username bạn thứ nhất")
local function makeSocialActionRow(name, order, firstText, secondText)
	local row=Instance.new("Frame")
	row.Name=name
	row.LayoutOrder=order
	row.Size=UDim2.new(1,0,0,32)
	row.BackgroundTransparency=1
	row.Parent=panel
	local first=makeButton(name.."Apply",order,firstText,Color3.fromRGB(106,68,166))
	first.Parent=row
	first.Size=UDim2.new(0.48,0,1,0)
	first.Position=UDim2.fromScale(0,0)
	local second=makeButton(name.."Pack",order,secondText,Color3.fromRGB(70,76,121))
	second.Parent=row
	second.Size=UDim2.new(0.48,0,1,0)
	second.Position=UDim2.fromScale(0.52,0)
	first.TextSize=11; second.TextSize=11
	return first,second
end
local socialApplyA,socialPackA=makeSocialActionRow("Friend1",10,"Apply bạn 1","Động tác 1: GỐC")
local function companionDefaults()
	return {mode="display",role="off",color="blue",roleColor="red",ownerShine="white",
		adminShine="white",developerShine="white",creatorShine="white",
		direction="right",height=0.75,size=1}
end
local companionStyles = {companionDefaults(),companionDefaults()}
local hasCompanionTitles = type(integrationState)=="table"
	and type(integrationState.SetDeveloperCompanionStyle)=="function"
if hasCompanionTitles and type(integrationState.GetDeveloperCompanionStyle)=="function" then
	for index=1,2 do
		local saved=integrationState.GetDeveloperCompanionStyle(index)
		if type(saved)=="table" then companionStyles[index]=table.clone(saved) end
	end
end
local function makeCompanionTitleCard(index,order)
	local card=Instance.new("Frame")
	card.Name="Friend"..index.."TitleSettings"
	card.LayoutOrder=order
	card.Size=UDim2.new(1,0,0,32)
	card.BackgroundTransparency=1
	card.ClipsDescendants=true
	card.Visible=hasCompanionTitles
	card.Parent=panel
	local header=Instance.new("TextButton")
	header.Name="Toggle"
	header.Size=UDim2.new(1,0,0,32)
	header.BackgroundColor3=Color3.fromRGB(55,70,116)
	header.BorderSizePixel=0
	header.TextColor3=Color3.fromRGB(255,255,255)
	header.TextSize=11
	header.Font=Enum.Font.GothamBold
	header.Parent=card
	local rounded=Instance.new("UICorner"); rounded.CornerRadius=UDim.new(0,6); rounded.Parent=header
	local content=Instance.new("Frame")
	content.Name="Options"
	content.Position=UDim2.fromOffset(0,34)
		content.Size=UDim2.new(1,0,0,629)
	content.BackgroundColor3=Color3.fromRGB(32,29,50)
	content.BorderSizePixel=0
	content.Visible=false
	content.Parent=card
	local bgCorner=Instance.new("UICorner"); bgCorner.CornerRadius=UDim.new(0,6); bgCorner.Parent=content
	local groups={}
	local function row(key,caption,y,choices)
		local label=Instance.new("TextLabel")
		label.BackgroundTransparency=1
		label.Position=UDim2.fromOffset(8,y)
		label.Size=UDim2.new(1,-16,0,14)
		label.Text=caption
		label.TextSize=10
		label.TextColor3=Color3.fromRGB(178,167,206)
		label.Font=Enum.Font.GothamMedium
		label.TextXAlignment=Enum.TextXAlignment.Left
		label.Parent=content
		groups[key]={}
		local count=#choices
		local width=(282-(count-1)*4)/count
		for choiceIndex,choice in ipairs(choices) do
			local wrappedRow=count>=5
			local topRow=not wrappedRow or choiceIndex<=3
			local buttonWidth=wrappedRow and (topRow and 91 or count==5 and 139 or 91) or width
			local buttonX=wrappedRow and (topRow and 8+(choiceIndex-1)*95
				or 8+(choiceIndex-4)*(count==5 and 143 or 95)) or 8+(choiceIndex-1)*(width+4)
			local button=Instance.new("TextButton")
			button.Name=key.."_"..choice[1]
			button.Position=UDim2.fromOffset(buttonX,y+16+(wrappedRow and not topRow and 31 or 0))
			button.Size=UDim2.fromOffset(buttonWidth,27)
			button.BackgroundColor3=Color3.fromRGB(47,48,69)
			button.BorderSizePixel=0
			button.Text=choice[2]
			button.TextColor3=Color3.fromRGB(244,246,255)
			button.TextSize=key=="color" and choice[1]=="navy" and 8
				or wrappedRow and 9 or count==4 and 9 or 10
			button.Font=Enum.Font.GothamMedium
			button.Parent=content
			local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,5); corner.Parent=button
			if key=="color" then
				local border=Instance.new("UIStroke")
				border.Name="SelectedBorder"
				border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
				border.Color=Color3.fromRGB(255,255,255)
				border.Parent=button
			end
			groups[key][choice[1]]=button
		end
		return label
	end
	row("mode","DANH HIỆU / TÊN HIỂN THỊ",5,{{"off","TẮT"},{"developer","DEVELOPER"},
		{"creator","CREATOR"},{"owner","OWNER"},{"admin","ADMIN"},{"display","TÊN HIỂN THỊ"}})
	row("role","VAI TRÒ TRÊN TÊN",90,{{"off","KHÔNG"},{"owner","OWNER"},
		{"admin","ADMIN"},{"developer","DEVELOPER"},{"creator","CREATOR"}})
	local colorCaption=row("color","MÀU DANH HIỆU / VAI TRÒ",175,{{"blue","XANH SÁNG"},{"sky","XANH TRỜI"},{"navy","XANH DƯƠNG ĐẬM"},{"red","ĐỎ"},{"yellow","VÀNG"}})
	row("ownerShine","VỆT SÁNG OWNER",260,{{"white","TRẮNG"},{"yellow","VÀNG"},{"red","ĐỎ"}})
	row("adminShine","VỆT SÁNG ADMIN",310,{{"white","TRẮNG"},{"yellow","VÀNG"},{"red","ĐỎ"}})
	row("developerShine","VỆT SÁNG DEVELOPER",360,{{"white","TRẮNG"},{"yellow","VÀNG"},{"red","ĐỎ"}})
	row("creatorShine","VỆT SÁNG CREATOR",410,{{"white","TRẮNG"},{"yellow","VÀNG"},{"red","ĐỎ"}})
	row("direction","HƯỚNG VỆT SÁNG",460,{{"right","TRÁI → PHẢI"},{"left","PHẢI → TRÁI"}})
	local function stepper(key,caption,y)
		row(key,caption,y,{{"down","−"},{"value",""},{"up","+"}})
		groups[key].value.AutoButtonColor=false
	end
	stepper("height","ĐỘ CAO TRÊN ĐẦU",510)
	stepper("size","CỠ CHỮ",560)
	return {frame=card,header=header,content=content,groups=groups,
		colorCaption=colorCaption,expanded=false,index=index}
end
local companionCards={makeCompanionTitleCard(1,11)}
local socialNameB = makeSocialNameBox("SocialUsername2", 12, "@username bạn thứ hai")
local socialApplyB,socialPackB=makeSocialActionRow("Friend2",13,"Apply bạn 2","Động tác 2: GỐC")
local savedCompanionPacks={"default","default"}
if type(integrationState)=="table"
    and type(integrationState.GetCompanionPreferences)=="function" then
    for index,box in ipairs({socialNameA,socialNameB}) do
        local name,pack=integrationState.GetCompanionPreferences(index)
        if type(name)=="string" then box.Text=name end
        if pack=="default" or pack=="community" or pack=="aura" then
            savedCompanionPacks[index]=pack
        end
    end
end
companionCards[2]=makeCompanionTitleCard(2,14)
local socialButton = makeButton("Social", 15, "Nhân vật: TẮT", Color3.fromRGB(67, 102, 161))
local removeButton = makeButton("Remove", 16, "Xóa bản sao", Color3.fromRGB(95, 48, 87))
local closeButton = makeButton("Close", 17, "Đóng bảng và xóa", Color3.fromRGB(62, 50, 82))
local hint = makeLabel("Hint", 18, 34, "Nhập tên, Apply từng bạn • mở Danh hiệu bạn 1/2 để chỉnh riêng", Color3.fromRGB(158, 139, 178), 11)
if hostPage then
    panel.Parent = hostPage
    panel.Size = UDim2.fromOffset(340, 700)
    panel.Position = UDim2.fromOffset(0, 0)
    panel.BackgroundTransparency = 1
    stroke.Transparency = 1
    title.Text = "BẢN SAO CỤC BỘ"
    title.Size = UDim2.new(1, 0, 1, 0)
    collapseButton.Visible = false
    closeButton.Visible = false
    usernameBox.Visible = false
    applyAvatarButton.Visible = false
else
    panel.Size = UDim2.fromOffset(306, 780)
end

local connections = {}
local selectedPosition = nil
local clone = nil
local poseMirror = nil
local weaponMirror = nil
local legMirror = nil
local applyingUsername = false
local awaitingClick = false
local closed = false
local generation = 0
local viewingClone = false
local cameraBeforeClone = nil
local collapsed = false
local restoreAfterRespawn = false
local controllingClone = false
local controlKeys = {}
local cloneRunning=false
local verticalSpeed = 0
local grounded = true
local walkClock = 0
local moveAmount = 0
local displayedWalkSpeed = nil
local jumpRequested = false
local jumpRequestedAt = 0
local planarVelocity = Vector3.zero
local cameraFollow = nil
local controlAction = instanceKey .. "_Movement"
local controlRenderStep = instanceKey .. "_StopRealMovement"

local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
end

local function setStatus(message)
	if not closed then
		status.Text = message
	end
end

local social = createCloneSocialFeature({
	Players = Players, UserService = game:GetService("UserService"), Workspace = Workspace, player = player,
	getClone = function() return clone end,
	worldParent = folder, onStatus = setStatus,
	onActorModel = function(index,model,shownName)
		if type(integrationState) == "table"
			and type(integrationState.SetDeveloperCompanionModel) == "function" then
			integrationState.SetDeveloperCompanionModel(index,model,shownName)
		end
	end,
})

local function cameraTarget()
	if not clone or not clone.Parent then return nil end
	if controllingClone and cameraFollow and cameraFollow.Parent then return cameraFollow end
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if humanoid then return humanoid end
	local root = clone:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root end
	return clone:FindFirstChildWhichIsA("BasePart", true)
end

local function moveCameraNear(camera, targetPosition)
	local offset = camera.CFrame.Position - camera.Focus.Position
	if offset.Magnitude < 3 or offset.Magnitude > 100 then
		offset = Vector3.new(0, 5, 12)
	end
	local focus = targetPosition + Vector3.new(0, 1.5, 0)
	camera.CFrame = CFrame.lookAt(focus + offset, focus)
	camera.Focus = CFrame.new(focus)
end

local function focusClone()
	local camera = Workspace.CurrentCamera
	local target = cameraTarget()
	if not camera or not target then return false end
	local root = clone:FindFirstChild("HumanoidRootPart")
	local point = root and root:IsA("BasePart") and root.Position
		or clone:GetPivot().Position
	if not viewingClone then
		cameraBeforeClone = {subject = camera.CameraSubject, cameraType = camera.CameraType}
	end
	if not viewingClone then moveCameraNear(camera, point) end
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = target
	viewingClone = true
	viewButton.Text = "Về nhân vật thật"
	return true
end

local function restoreCamera()
	if not viewingClone then return end
	local camera = Workspace.CurrentCamera
	if camera then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local oldSubject = cameraBeforeClone and cameraBeforeClone.subject
		camera.CameraType = Enum.CameraType.Custom
		if humanoid then
			camera.CameraSubject = humanoid
		elseif oldSubject and oldSubject.Parent then
			camera.CameraSubject = oldSubject
		end
		if root and root:IsA("BasePart") then moveCameraNear(camera, root.Position) end
		if cameraBeforeClone then camera.CameraType = cameraBeforeClone.cameraType end
	end
	viewingClone = false
	cameraBeforeClone = nil
	viewButton.Text = "Xem từ bản sao"
end

local movementKeys = {
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Up, Enum.KeyCode.Left, Enum.KeyCode.Down, Enum.KeyCode.Right,
	Enum.KeyCode.Space,Enum.KeyCode.LeftControl,
}

local function stopControl()
    if type(integrationState) == "table" then integrationState.CloneMotion = nil end
	if poseMirror and poseMirror.cloneDriver then
		poseMirror.cloneDriver:Destroy()
		poseMirror.cloneDriver = nil
	end
	if not controllingClone then return end
	controllingClone = false
	cloneRunning=false
	ContextActionService:UnbindAction(controlAction)
	RunService:UnbindFromRenderStep(controlRenderStep)
	table.clear(controlKeys)
	verticalSpeed = 0
	moveAmount = 0
	displayedWalkSpeed = nil
	planarVelocity = Vector3.zero
	jumpRequested = false
	controlButton.Text = "Điều khiển bản sao: TẮT"
	controlButton.BackgroundColor3 = Color3.fromRGB(118, 65, 149)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Move(Vector3.zero, false)
		humanoid.Jump = false
	end
	restoreCamera()
end

local function startControl()
	if not clone or not clone.Parent or not poseMirror then
		setStatus("Hãy đặt bản sao trước khi điều khiển.")
		return
	end
	if not focusClone() then
		setStatus("Chưa thể chuyển camera sang bản sao.")
		return
	end
	controllingClone = true
	cloneRunning=false
	table.clear(controlKeys)
	verticalSpeed = 0
	grounded = true
	planarVelocity = Vector3.zero
	-- The camera target must follow position only. Rotating it with the avatar
	-- feeds the backward key through the camera direction on the next frame.
	if cameraFollow and poseMirror then
		cameraFollow.CFrame = CFrame.new(poseMirror.anchor.Position)
	end
	jumpRequested = false
	controlButton.Text = "Điều khiển bản sao: BẬT"
	controlButton.BackgroundColor3 = Color3.fromRGB(155, 81, 194)
	ContextActionService:BindActionAtPriority(controlAction, function(_, inputState, input)
		if not controllingClone then return Enum.ContextActionResult.Pass end
		if UserInputService:GetFocusedTextBox() then
			table.clear(controlKeys)
			jumpRequested = false
			return Enum.ContextActionResult.Pass
		end
		if inputState == Enum.UserInputState.Begin then
			controlKeys[input.KeyCode] = true
			if input.KeyCode==Enum.KeyCode.LeftControl then cloneRunning=not cloneRunning end
			if input.KeyCode == Enum.KeyCode.Space and controlKeys[input.KeyCode] then
				jumpRequested = true
				jumpRequestedAt = os.clock()
			end
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			controlKeys[input.KeyCode] = nil
		end
		return Enum.ContextActionResult.Sink
	end, false, 10000, table.unpack(movementKeys))
	RunService:BindToRenderStep(controlRenderStep, Enum.RenderPriority.Character.Value + 1, function()
		if not controllingClone then return end
		local camera = Workspace.CurrentCamera
		local target = cameraTarget()
		if camera and target and camera.CameraSubject ~= target then
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = target
		end
		local realHumanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if realHumanoid then
			realHumanoid:Move(Vector3.zero, false)
			realHumanoid.Jump = false
		end
	end)
	setStatus("Đang điều khiển bản sao cục bộ. Nhân vật thật giữ nguyên vị trí.")
end

local function updateCloneMovement(dt)
	if not controllingClone then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Move(Vector3.zero, false)
		humanoid.Jump = false
	end
	local pose = poseMirror
	if not pose or not clone or not clone.Parent or character ~= pose.character then
		stopControl()
		return
	end
	if UserInputService:GetFocusedTextBox() then
		table.clear(controlKeys)
		jumpRequested = false
	end
	if jumpRequested and os.clock() - jumpRequestedAt > 0.18 then
		jumpRequested = false
	end
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local forward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
	forward = forward.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local x = ((controlKeys[Enum.KeyCode.D] or controlKeys[Enum.KeyCode.Right]) and 1 or 0)
		- ((controlKeys[Enum.KeyCode.A] or controlKeys[Enum.KeyCode.Left]) and 1 or 0)
	local z = ((controlKeys[Enum.KeyCode.W] or controlKeys[Enum.KeyCode.Up]) and 1 or 0)
		- ((controlKeys[Enum.KeyCode.S] or controlKeys[Enum.KeyCode.Down]) and 1 or 0)
	local direction = forward * z + right * x
	if direction.Magnitude > 1 then direction = direction.Unit end
	local speed = CloneMovement.speed(cloneRunning)
	local roundedSpeed = math.floor(speed * 10 + 0.5) / 10
	if displayedWalkSpeed ~= roundedSpeed then
		displayedWalkSpeed = roundedSpeed
		controlButton.Text = ("Bản sao: %s %g | Ctrl đổi"):format(cloneRunning and "CHẠY"or "ĐI",roundedSpeed)
	end
	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	parameters.FilterDescendantsInstances = {folder, character}
	parameters.RespectCanCollide = true
	local simulatedDt = math.min(dt, 0.25)
	local remaining = simulatedDt
	local groundDistance = 0
	local stepHeight = math.clamp(pose.groundOffset * 0.55, 0.75, 1.35)
	local radius = math.clamp(pose.copyRoot.Size.X * 0.5, 0.7, 1.25)
	while remaining > 0 do
		local step = math.min(remaining, 1 / 60)
		remaining -= step
		local current = pose.anchor.Position
		local desired = direction * speed
		if speed <= 0 then
			planarVelocity = Vector3.zero
		else
			-- Keep the current velocity below a newly reduced WalkSpeed, then
			-- respond proportionally so high speed boosts do not take seconds.
			local currentSpeed = planarVelocity.Magnitude
			if currentSpeed > speed then planarVelocity = planarVelocity.Unit * speed end
			local response = direction.Magnitude > 0.05 and 30 or 35
			planarVelocity = planarVelocity:Lerp(desired, 1 - math.exp(-step * response))
		end
		local horizontal = planarVelocity * step
		local target = current + horizontal
		local function wallHit(from, displacement)
			if displacement.Magnitude < 0.001 then return nil end
			local heading = displacement.Unit
			local side = Vector3.new(-heading.Z, 0, heading.X) * (radius * 0.7)
			local distance = displacement.Magnitude + radius * 0.45
			for _, height in ipairs({-pose.groundOffset + 0.45, 0.15, 1.4}) do
				for _, lateral in ipairs({Vector3.zero, side, -side}) do
					local hit = Workspace:Raycast(from + lateral + Vector3.new(0, height, 0),
						heading * distance, parameters)
					if hit and hit.Normal.Y < 0.6 then return hit end
				end
			end
			return nil
		end
		local obstacle = wallHit(current, horizontal)
		if obstacle then
			local stepTop = Workspace:Raycast(current + horizontal + Vector3.new(0, stepHeight + 0.5, 0),
				Vector3.new(0, -(stepHeight + 1), 0), parameters)
			local canStep = grounded and stepTop and stepTop.Normal.Y >= 0.6
				and stepTop.Position.Y > current.Y - pose.groundOffset + 0.05
				and stepTop.Position.Y <= current.Y - pose.groundOffset + stepHeight
				and not Workspace:Raycast(current + Vector3.new(0, stepHeight + 0.35, 0),
					horizontal.Unit * (horizontal.Magnitude + radius * 0.45), parameters)
			local slide = horizontal - obstacle.Normal * horizontal:Dot(obstacle.Normal)
			if canStep then
				target = current + horizontal
			elseif slide:Dot(horizontal) > 0 and not wallHit(current, slide) then
				target = current + slide
				planarVelocity = slide / step
			else
				target = current
				planarVelocity = Vector3.zero
			end
		end
		local ground = Workspace:Raycast(target + Vector3.new(0, stepHeight + 1.5, 0),
			Vector3.new(0, -(pose.groundOffset + stepHeight + 8), 0), parameters)
		local groundY = ground and ground.Normal.Y >= 0.6 and ground.Position.Y + pose.groundOffset or nil
		if grounded and groundY and groundY > current.Y + stepHeight then
			target = current
			planarVelocity = Vector3.zero
			groundY = current.Y
		end
		if jumpRequested and grounded then
			local jumpPower = pose.humanoid.UseJumpPower and pose.humanoid.JumpPower
				or math.sqrt(2 * Workspace.Gravity * pose.humanoid.JumpHeight)
			verticalSpeed = math.max(26, jumpPower)
			pose.jumpUntil = os.clock() + 0.3
			grounded = false
			jumpRequested = false
		end
		if not grounded then
			verticalSpeed -= Workspace.Gravity * step
			local rise = verticalSpeed * step
			if rise > 0 then
				local ceiling = Workspace:Raycast(target + Vector3.new(0, 1.6, 0),
					Vector3.new(0, rise + 0.2, 0), parameters)
				if ceiling then rise = 0; verticalSpeed = 0 end
			end
			target += Vector3.new(0, rise, 0)
			if groundY and verticalSpeed <= 0 and target.Y <= groundY
				and current.Y >= groundY - stepHeight then
				target = Vector3.new(target.X, groundY, target.Z)
				verticalSpeed = 0
				grounded = true
				pose.jumpUntil = nil
			end
		elseif groundY and groundY >= current.Y - 0.55 then
			local heightAlpha = 1 - math.exp(-step * 22)
			local nextY = current.Y + (groundY - current.Y) * heightAlpha
			if math.abs(groundY - nextY) < 0.03 then nextY = groundY end
			target = Vector3.new(target.X, nextY, target.Z)
		else
			grounded = false
		end
		local rotation = pose.anchor.Rotation
		if planarVelocity.Magnitude > 0.8 then
			local facing = CFrame.lookAt(Vector3.zero, planarVelocity.Unit).Rotation
			rotation = rotation:Lerp(facing, 1 - math.exp(-step * 12))
		end
		if grounded then
			local moved = Vector3.new(target.X - current.X, 0, target.Z - current.Z)
			groundDistance += moved.Magnitude
		end
		pose.anchor = CFrame.new(target) * rotation
	end
	local groundLevel = grounded and pose.anchor.Position.Y - pose.groundOffset
		or selectedPosition.Y
	selectedPosition = Vector3.new(pose.anchor.Position.X, groundLevel, pose.anchor.Position.Z)
	-- Drive the visual gait from distance actually covered, not requested
	-- velocity: walls and tight turns should not produce a sliding run cycle.
	local actualSpeed = simulatedDt > 0 and groundDistance / simulatedDt or 0
	local gait = grounded and speed > 0 and math.clamp(actualSpeed / speed, 0, 1) or 0
	moveAmount += (gait - moveAmount) * (1 - math.exp(-simulatedDt * 14))
	if grounded then walkClock += math.min(groundDistance * 0.55, simulatedDt * 27) end
	if type(integrationState) == "table" and integrationState.alive then
		local motion = integrationState.CloneMotion or {}
		motion.amount = moveAmount
		motion.phase = walkClock
		motion.grounded = grounded
		motion.airState = not grounded and ((pose.jumpUntil and
			(verticalSpeed > 0 or os.clock() < pose.jumpUntil)) and "jump" or "fall") or nil
		motion.verticalSpeed = verticalSpeed
		motion.speed = actualSpeed
		motion.running=cloneRunning
		motion.holdingLimb = pose.holdingLimb
		integrationState.CloneMotion = motion
	end
	if cameraFollow then
		local position = cameraFollow.Position:Lerp(pose.anchor.Position,
			1 - math.exp(-dt * 12))
		cameraFollow.CFrame = CFrame.new(position)
	end
end

local function clearWorld()
	generation += 1
	awaitingClick = false
	selectedPosition = nil
	social:Stop()
	socialButton.Text = "Nhân vật: TẮT"
	if type(integrationState) == "table" and type(integrationState.SetDeveloperCloneModel) == "function" then
		integrationState.SetDeveloperCloneModel(nil)
	end
	stopControl()
	restoreCamera()
	if cameraFollow then cameraFollow:Destroy(); cameraFollow = nil end
	if poseMirror and poseMirror.worn then poseMirror.worn:close()end
	poseMirror = nil
	if weaponMirror and weaponMirror.copy then weaponMirror.copy:Destroy() end
	weaponMirror = nil
	if legMirror and legMirror.copy then legMirror.copy:Destroy() end
	legMirror = nil
	if clone then
		clone:Destroy()
		clone = nil
	end
end

local function cleanup()
	if closed then
		return
	end
	closed = true
	clearWorld()
	social:Destroy()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	panel:Destroy()
	gui:Destroy()
	folder:Destroy()
	if integrationState and integrationState.CloseClone == cleanup then integrationState.CloseClone = nil end
	if env[instanceKey] == cleanup then
		env[instanceKey] = nil
	end
end

env[instanceKey] = cleanup
if hostPage then integrationState.CloseClone = cleanup end

local function pickGround(screenPosition)
	local camera = Workspace.CurrentCamera
	if not camera then
		error("Không tìm thấy camera.")
	end
	local character = player.Character
	local excluded = { folder }
	if character then
		table.insert(excluded, character)
	end
	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	parameters.FilterDescendantsInstances = excluded
	parameters.IgnoreWater = true

	local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
	for _ = 1, 20 do
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, parameters)
		if not hit then return nil end
		local part = hit.Instance
		local broadSurface = part:IsA("Terrain")
			or part:IsA("BasePart") and math.min(part.Size.X, part.Size.Z) >= 2
		if hit.Normal.Y >= 0.6 and broadSurface then
			return hit.Position
		end
		table.insert(excluded, part)
		parameters.FilterDescendantsInstances = excluded
	end
	return nil
end

local function makeAvatarCopy(source)
    -- Character.Archivable is commonly false; restore its original value immediately.
    local wasArchivable = source.Archivable
	local copiedOk, result = pcall(function()
        source.Archivable = true
        return source:Clone()
	end)
    source.Archivable = wasArchivable
	if not copiedOk then
		error(result)
	end
	if not result then
		error("Không thể sao chép nhân vật.")
	end
	return result
end

local function prepareCopy(copy)
	copy.Name = "Ban_Sao_Cuc_Bo"
    AvatarWearables.stripFruitEffects(copy)
	for _, descendant in ipairs(copy:GetDescendants()) do
		if descendant:IsDescendantOf(copy) then
			if descendant:IsA("LuaSourceContainer")
				or descendant:IsA("RemoteEvent")
				or descendant:IsA("RemoteFunction")
				or descendant:IsA("Tool")
				or descendant:IsA("Sound")
				or descendant:IsA("ProximityPrompt")
				or descendant:IsA("ClickDetector")
				or descendant:IsA("BillboardGui") and descendant.Name == "LocalDeveloperNameplate" then
				descendant:Destroy()
			elseif descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
				local a, b = descendant.Part0, descendant.Part1
				if a and not a:IsDescendantOf(copy) or b and not b:IsDescendantOf(copy) then
					descendant:Destroy()
				end
			elseif descendant:IsA("Constraint") then
				local ok, a, b = pcall(function()
					return descendant.Attachment0, descendant.Attachment1
				end)
				if ok and (a and not a:IsDescendantOf(copy)
					or b and not b:IsDescendantOf(copy)) then descendant:Destroy() end
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
				descendant.LocalTransparencyModifier = 0
			end
		end
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- The clone is positioned and animated manually. Roblox's Humanoid state
		-- machine otherwise turns torso collisions back on, so PopperCam zooms
		-- into the clone whenever it moves between the camera and its subject.
		humanoid.EvaluateStateMachine = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

local function clearCloneCollisions(copy)
	for _, part in ipairs(copy:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
end

local function limbForPart(part, depth)
	if not part or depth > 2 then return nil end
	local name = part.Name
	local side = name:find("Left", 1, true) and "Left"
		or name:find("Right", 1, true) and "Right" or nil
	if side then
		if name:find("Arm", 1, true) or name:find("Hand", 1, true) then return side .. "Arm" end
		if name:find("Leg", 1, true) or name:find("Foot", 1, true) then return side .. "Leg" end
	end
	-- Only accessory handles inherit a limb's swing through their weld.
	-- Traversing body joints here would incorrectly classify the torso as an arm.
	if not (part.Parent and part.Parent:IsA("Accoutrement")) then return nil end
	for _, joint in ipairs(part:GetDescendants()) do
		if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
			local other = joint.Part0 == part and joint.Part1 or joint.Part1 == part and joint.Part0
			if other and other ~= part then
				local attached = limbForPart(other, depth + 1)
				if attached then return attached end
			end
		end
	end
	return nil
end

local function matchParts(source, copy)
	local pairs = {}
	local function walk(original, duplicate)
		if original:IsA("BasePart") and duplicate:IsA("BasePart") then
			pairs[#pairs + 1] = {source = original, copy = duplicate,
				limb = limbForPart(original, 0)}
		end
		local buckets = {}
		for _, child in ipairs(duplicate:GetChildren()) do
			local key = child.ClassName .. "\0" .. child.Name
			local bucket = buckets[key]
			if not bucket then bucket = {}; buckets[key] = bucket end
			bucket[#bucket + 1] = child
		end
		local used = {}
		for _, child in ipairs(original:GetChildren()) do
			if child.Archivable then
				local key = child.ClassName .. "\0" .. child.Name
				used[key] = (used[key] or 0) + 1
				local bucket = buckets[key]
				local match = bucket and bucket[used[key]]
				if match then walk(child, match) end
			end
		end
	end
	walk(source, copy)
	return pairs
end

local function currentBodySource(character)
	local camera = Workspace.CurrentCamera
	local display = camera and camera:FindFirstChild("BloxCatalogVisualBodyDisplay")
	if display and display:IsA("Model") and display:FindFirstChild("HumanoidRootPart") then
		return display
	end
	return character
end

local function appearanceItems(character)
	local items = {}
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Accoutrement") or item:IsA("Shirt") or item:IsA("Pants")
			or item:IsA("ShirtGraphic") or item:IsA("BodyColors")
			or item:IsA("CharacterMesh") then items[item] = true end
	end
	local head = character:FindFirstChild("Head")
	if head then
		for _, item in ipairs(head:GetChildren()) do
			if item:IsA("Decal") then items[item] = item.Texture end
		end
	end
	return items
end

local function appearanceChanged(pose)
	local current = appearanceItems(pose.character)
	for item, value in pairs(current) do if pose.appearance[item] ~= value then return true end end
	for item in pairs(pose.appearance) do if current[item] == nil then return true end end
	return false
end

local function appearanceSignature(source)
	local values = {}
	for _, item in ipairs(source:GetDescendants()) do
		if item:IsA("Shirt") then
			values[#values + 1] = "shirt:" .. item.ShirtTemplate
		elseif item:IsA("Pants") then
			values[#values + 1] = "pants:" .. item.PantsTemplate
		elseif item:IsA("ShirtGraphic") then
			values[#values + 1] = "graphic:" .. item.Graphic
		elseif item:IsA("Decal") or item:IsA("Texture") then
			values[#values + 1] = item.ClassName .. ":" .. item.Texture
		elseif item:IsA("MeshPart") then
			values[#values + 1] = "mesh:" .. item.MeshId .. ":" .. item.TextureID
		elseif item:IsA("SpecialMesh") then
			values[#values + 1] = "special:" .. item.MeshId .. ":" .. item.TextureId
		elseif item:IsA("BodyColors") then
			values[#values + 1] = "colors:" .. tostring(item.HeadColor3) .. tostring(item.TorsoColor3)
				.. tostring(item.LeftArmColor3) .. tostring(item.RightArmColor3)
				.. tostring(item.LeftLegColor3) .. tostring(item.RightLegColor3)
		elseif item:IsA("BasePart") then
			values[#values + 1] = item.Name .. ":" .. tostring(item.Color) .. ":" .. tostring(item.Size)
		end
	end
	return table.concat(values, "|")
end

local function equippedTool(character)
	if not character then return nil end
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") and not AvatarWearables.isFruitTool(item)
            and item:FindFirstChildWhichIsA("BasePart", true) then return item end
	end
	return nil
end

local function currentWeaponSource(character)
	local tool = equippedTool(character)
	if not tool then return nil end
	local camera = Workspace.CurrentCamera
	local visual = camera and camera:FindFirstChild("LocalWeaponVisual")
	if visual and visual:IsA("Model") and visual:FindFirstChildWhichIsA("BasePart", true) then
		return visual
	end
	return tool
end

local function currentLegSource()
	local camera = Workspace.CurrentCamera
	local model = camera and camera:FindFirstChild("NativePartialLegs")
	return model and model:IsA("Model") and model or nil
end

local function clearWeaponMirror()
	if weaponMirror and weaponMirror.copy then weaponMirror.copy:Destroy() end
	weaponMirror = nil
end

local function updateWeaponMirror(source)
	if weaponMirror and weaponMirror.source == source and weaponMirror.copy.Parent then return end
	clearWeaponMirror()
	if not source or not clone or not clone.Parent then return end
	local copy = makeAvatarCopy(source)
	local pairs = matchParts(source, copy)
	prepareCopy(copy)
	copy.Name = "Vu_Khi_Ban_Sao"
	copy.Parent = folder
	weaponMirror = {source = source, copy = copy, pairs = pairs}
end

local function clearLegMirror()
	if legMirror and legMirror.copy then legMirror.copy:Destroy() end
	legMirror = nil
end

local function updateLegMirror(source)
	if legMirror and legMirror.source == source and legMirror.copy.Parent then return end
	clearLegMirror()
	if not source or not clone or not clone.Parent then return end
	local copy = makeAvatarCopy(source)
	local pairs = matchParts(source, copy)
	prepareCopy(copy)
	copy.Name = "Chan_Ban_Sao"
	copy.Parent = folder
	legMirror = {source = source, copy = copy, pairs = pairs}
end

local function limbOffsets(pose, anchor, sourceFrame)
	local offsets = {}
	if not controllingClone then return offsets end
	local torso = pose.source:FindFirstChild("UpperTorso") or pose.source:FindFirstChild("Torso")
	for _, limb in ipairs({"LeftArm", "RightArm", "LeftLeg", "RightLeg"}) do
		local arm = limb:find("Arm", 1, true) ~= nil
		local left = limb:find("Left", 1, true) ~= nil
		local angle
		if grounded then
			local swing = math.sin(walkClock + (left and 0 or math.pi))
			angle = swing * (arm and -0.38 or 0.55) * moveAmount
		else
			angle = arm and -0.25 or (left and -0.32 or 0.18)
		end
		if arm and limb == pose.holdingLimb then angle = 0 end
		local joint = pose.limbJoints[limb]
		local pivotFrame = joint and joint.Part0 and joint.Part0.Parent
			and joint.Part0.CFrame * joint.C0 or nil
		if not pivotFrame and torso and torso:IsA("BasePart") then
			local x = (left and -1 or 1) * torso.Size.X * (arm and 0.52 or 0.28)
			local y = torso.Size.Y * (arm and 0.35 or -0.46)
			pivotFrame = torso.CFrame * CFrame.new(x, y, 0)
		end
		if pivotFrame and math.abs(angle) > 0.001 then
			local pivot = anchor * sourceFrame:ToObjectSpace(pivotFrame)
			offsets[limb] = pivot * CFrame.Angles(angle, 0, 0) * pivot:Inverse()
		end
	end
	return offsets
end

local function posedFrame(pair, frame, pose)
	local offset = pair.limb and pose.limbOffsets[pair.limb]
	return offset and offset * frame or frame
end

local function buildCloneAnimationLinks(model, root)
	local links, remaining, known = {}, {}, {[root] = true}
	for _, joint in ipairs(model:GetDescendants()) do
		if joint:IsA("JointInstance") and joint.Part0 and joint.Part1
			and joint.Part0:IsDescendantOf(model) and joint.Part1:IsDescendantOf(model) then
			remaining[#remaining + 1] = joint
		end
	end
	while #remaining > 0 do
		local progressed = false
		for index = #remaining, 1, -1 do
			local joint = remaining[index]
			local a, b = joint.Part0, joint.Part1
			if known[a] or known[b] then
				if not known[a] or not known[b] then
					local forward = known[a] == true
					links[#links + 1] = {joint = joint, parent = forward and a or b,
						child = forward and b or a, forward = forward}
					known[forward and b or a] = true
				end
				table.remove(remaining, index)
				progressed = true
			end
		end
		if not progressed then break end
	end
	return links
end

if type(integrationState)=="table"then
    integrationState.SpawnTradeClone=function(identity,onReady,onStop,isCurrent)
        return TradeActor.new({player=player,Players=game:GetService("Players"),Workspace=Workspace,RunService=game:GetService("RunService"),
            PathfindingService=game:GetService("PathfindingService"),prepareCopy=prepareCopy,buildLinks=buildCloneAnimationLinks,
            createDriver=integrationState.CreateCloneClipDriver,isCurrent=isCurrent},identity,onReady,onStop)
    end
end

local function syncClonePose()
	local pose = poseMirror
	if not pose or not clone or not clone.Parent then return end
	local sourceRoot, copyRoot = pose.sourceRoot, pose.copyRoot
	if not sourceRoot or not sourceRoot.Parent or not copyRoot or not copyRoot.Parent then return end
	local anchor
	if controllingClone then
		anchor = pose.anchor
	else
		local realRoot = pose.character:FindFirstChild("HumanoidRootPart")
		if realRoot and realRoot:IsA("BasePart")
			and pose.humanoid.FloorMaterial ~= Enum.Material.Air then
			pose.groundedY = realRoot.Position.Y
		end
		local rise = realRoot and pose.groundedY
			and math.clamp(realRoot.Position.Y - pose.groundedY, 0, 25) or 0
		local turn = pose.initialRotation:Inverse() * sourceRoot.CFrame.Rotation
		anchor = CFrame.new(pose.anchor.Position + Vector3.new(0, rise, 0))
			* pose.anchor.Rotation * turn
	end
	local sourceFrame = sourceRoot.CFrame
	local desiredWeapon = currentWeaponSource(pose.character)
	pose.holdingWeapon = desiredWeapon ~= nil
	pose.holdingLimb = pose.holdingWeapon and
		(pose.character:FindFirstChild("LeftGrip", true) and "LeftArm" or "RightArm") or nil
	local nativePlain = false
	local packPlain = controllingClone
		and pose.humanoid.RigType == Enum.HumanoidRigType.R15
		and type(integrationState) == "table" and integrationState.adidasActive == true
	if controllingClone and (game.GameId==994732206 or pose.source.Name ~= "BloxCatalogVisualBodyDisplay")
		and not packPlain
		and type(integrationState) == "table"
		and type(integrationState.CreateCloneClipDriver) == "function" then
		if not pose.cloneDriver then
			local rig = pose.humanoid.RigType.Name
            pose.cloneDriver = integrationState.CreateCloneClipDriver(clone, game.GameId==994732206 and pose.character or pose.source,
				rig, function() return poseMirror == pose and controllingClone end)
		end
		nativePlain = pose.cloneDriver:Step(integrationState.CloneMotion)
	elseif pose.cloneDriver then
		pose.cloneDriver:Destroy()
		pose.cloneDriver = nil
	end
	-- The display body already receives this same gait. Copy its live pose so the
	-- decoy and the stationary real avatar never get two different arm swings.
	pose.limbOffsets = (packPlain or nativePlain or pose.source.Name == "BloxCatalogVisualBodyDisplay")
		and {} or limbOffsets(pose, anchor, sourceFrame)
	for _, pair in ipairs(pose.pairs) do
		if pair.source.Parent and pair.copy.Parent then
			local frame = anchor * sourceFrame:ToObjectSpace(pair.source.CFrame)
			pair.copy.CFrame = posedFrame(pair, frame, pose)
			pair.copy.Transparency = pair.source.Transparency
		end
	end
	if nativePlain then
		-- Rebuild the local clone's joint tree from its AnimationTrack. Copying
		-- source CFrames alone would erase every animated R6/R15 limb each frame.
		pose.copyRoot.CFrame = anchor
		for _, link in ipairs(pose.cloneLinks) do
			local joint = link.joint
			if link.parent.Parent and link.child.Parent then
				local transform = joint:IsA("Motor6D") and joint.Transform.Rotation or CFrame.new()
				if link.forward then
					link.child.CFrame = link.parent.CFrame * joint.C0 * transform * joint.C1:Inverse()
				else
					link.child.CFrame = link.parent.CFrame * joint.C1
						* transform:Inverse() * joint.C0:Inverse()
				end
			end
		end
	end
    if pose.worn then pose.worn:sync()end
    local desiredLegs = currentLegSource()
	local mirroredLegs = legMirror and legMirror.source or nil
	if (mirroredLegs ~= desiredLegs or legMirror and not legMirror.copy.Parent)
		and (not pose.legRetryAt or os.clock() >= pose.legRetryAt) then
		local ok, problem = pcall(updateLegMirror, desiredLegs)
		if not ok then
			clearLegMirror()
			pose.legRetryAt = os.clock() + 0.5
			warn("[ClientDecoy] Legs copy: " .. tostring(problem))
		else
			pose.legRetryAt = nil
		end
	end
	if legMirror and legMirror.source.Parent then
		for _, pair in ipairs(legMirror.pairs) do
			if pair.source.Parent and pair.copy.Parent then
				local frame = anchor * sourceFrame:ToObjectSpace(pair.source.CFrame)
				pair.copy.CFrame = posedFrame(pair, frame, pose)
			end
		end
	end
	local mirroredWeapon = weaponMirror and weaponMirror.source or nil
	if (mirroredWeapon ~= desiredWeapon or weaponMirror and not weaponMirror.copy.Parent)
		and (not pose.weaponRetryAt or os.clock() >= pose.weaponRetryAt) then
		local ok, problem = pcall(updateWeaponMirror, desiredWeapon)
		if not ok then
			clearWeaponMirror()
			pose.weaponRetryAt = os.clock() + 0.5
			warn("[ClientDecoy] Weapon copy: " .. tostring(problem))
		else
			pose.weaponRetryAt = nil
		end
	end
	if weaponMirror and weaponMirror.source.Parent then
		for _, pair in ipairs(weaponMirror.pairs) do
			if pair.source.Parent and pair.copy.Parent then
				pair.copy.CFrame = anchor * sourceFrame:ToObjectSpace(pair.source.CFrame)
			end
		end
	end
end

local function createOrUpdateClone(autoView)
	if not selectedPosition then
		setStatus("Chọn chỗ đặt trước.")
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		setStatus("Chờ nhân vật xuất hiện rồi thử lại.")
		return false
	end

	local currentGeneration = generation
	local controlledAnchor = controllingClone and poseMirror and poseMirror.anchor or nil
	local controlledGroundOffset = controllingClone and poseMirror and poseMirror.groundOffset or nil
	local newCopy = nil
	local newPose = nil
	local ok, err = pcall(function()
		-- The separate visualizer can render a local body under CurrentCamera
		-- while making the real character's body transparent on this client.
		local source = currentBodySource(character)
		newCopy = makeAvatarCopy(source)
		local pairs = matchParts(source, newCopy)
		local limbJoints = {}
		for _, joint in ipairs(source:GetDescendants()) do
			if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
				local part = joint.Part1
				local limb = limbForPart(part, 0)
				if limb and (part.Name:find("Upper", 1, true)
					or part.Name == "Left Arm" or part.Name == "Right Arm"
					or part.Name == "Left Leg" or part.Name == "Right Leg") then
					limbJoints[limb] = joint
				end
			end
		end
		prepareCopy(newCopy)

		local root = character:FindFirstChild("HumanoidRootPart")
		local sourceRoot = source:FindFirstChild("HumanoidRootPart")
		local copyRoot = newCopy:FindFirstChild("HumanoidRootPart")
		if not sourceRoot or not sourceRoot:IsA("BasePart") or not copyRoot
			or not copyRoot:IsA("BasePart") or not root or not root:IsA("BasePart") then
			error("Nhân vật chưa có đủ bộ phận để đồng bộ.")
		end
		local heading = 0
		if root and root:IsA("BasePart") then
			local look = root.CFrame.LookVector
			heading = math.atan2(-look.X, -look.Z)
		end
		newCopy:PivotTo(CFrame.new(selectedPosition) * CFrame.Angles(0, heading, 0))
		local floorDistance = source.Name == "BloxCatalogVisualBodyDisplay"
			and source:GetAttribute("VisualFloorDistance") or nil
		local adjustment
		if type(floorDistance) == "number" and floorDistance > 0 then
			-- The live display is already grounded using this root-to-feet distance.
			-- Bounding boxes include invisible pieces and oversized 3D accessories.
			adjustment = selectedPosition.Y + floorDistance - copyRoot.Position.Y + 0.03
		else
			local bounds, size = newCopy:GetBoundingBox()
			local bottom = bounds.Position.Y - size.Y / 2
			adjustment = selectedPosition.Y - bottom + 0.03
		end
		newCopy:PivotTo(newCopy:GetPivot() + Vector3.new(0, adjustment, 0))
		if closed or currentGeneration ~= generation or player.Character ~= character then
			error("Nhân vật đã thay đổi; hãy thử lại.")
		end
		newPose = {
			character = character, humanoid = humanoid, source = source,
			sourceRoot = sourceRoot, copyRoot = copyRoot, pairs = pairs,
			anchor = copyRoot.CFrame, initialRotation = sourceRoot.CFrame.Rotation,
			groundOffset = copyRoot.Position.Y - selectedPosition.Y,
			groundedY = root.Position.Y, displayName = humanoid.DisplayName,
			limbJoints = limbJoints,
			cloneLinks = buildCloneAnimationLinks(newCopy, copyRoot),
			appearance = appearanceItems(character),
			sourceAppearance = appearanceSignature(source),
            worn = AvatarWearables.new(character,source,newCopy),
		}
        newPose.worn:refresh()
		if controlledAnchor then
			local rise = math.max(0, controlledAnchor.Position.Y
				- (selectedPosition.Y + controlledGroundOffset))
			newPose.anchor = CFrame.new(selectedPosition.X,
				selectedPosition.Y + newPose.groundOffset + rise, selectedPosition.Z)
				* controlledAnchor.Rotation
		end
		newCopy.Parent = folder
		-- Parenting a Humanoid model can re-enable R15 torso collision once.
		clearCloneCollisions(newCopy)
	end)
	if not ok then
		if newCopy then
			newCopy:Destroy()
		end
		setStatus("Không tạo được bản sao: " .. tostring(err))
		return false
	end
	clearWeaponMirror()
	clearLegMirror()
	if poseMirror and poseMirror.cloneDriver then poseMirror.cloneDriver:Destroy() end
    if poseMirror and poseMirror.worn then poseMirror.worn:close()end
	if type(integrationState) == "table" and type(integrationState.SetDeveloperCloneModel) == "function" then
		integrationState.SetDeveloperCloneModel(nil)
	end
	if clone then clone:Destroy() end
	clone = newCopy
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if clone == newCopy and newCopy.Parent then clearCloneCollisions(newCopy) end
	end)
	poseMirror = newPose
	if type(integrationState) == "table" and type(integrationState.SetDeveloperCloneModel) == "function" then
		integrationState.SetDeveloperCloneModel(newCopy,newPose.displayName)
	end
	if not cameraFollow then
		cameraFollow = Instance.new("Part")
		cameraFollow.Name = "CloneCameraFollow"
		cameraFollow.Size = Vector3.new(1, 1, 1)
		cameraFollow.Transparency = 1
		cameraFollow.Anchored = true
		cameraFollow.CanCollide = false
		cameraFollow.CanTouch = false
		cameraFollow.CanQuery = false
		cameraFollow.Parent = folder
	end
	cameraFollow.CFrame = CFrame.new(newPose.anchor.Position)
	pcall(syncClonePose)
	if autoView or viewingClone then
		local cameraOk, cameraResult = pcall(focusClone)
		if not cameraOk or not cameraResult then
			setStatus("Đã đặt bản sao, nhưng chưa chuyển được camera.")
			return true
		end
	end
	setStatus(controllingClone and "Đã cập nhật bản sao; tiếp tục điều khiển tại vị trí hiện tại."
		or viewingClone and "Đang xem bản sao; bật điều khiển để dùng WASD."
		or "Đã đặt bản sao. Chỉ máy bạn nhìn thấy.")
	return true
end

local function applyUsername()
	if applyingUsername then
		setStatus("Đang áp dụng avatar; vui lòng chờ.")
		return
	end
	local username = usernameBox.Text:match("^%s*(.-)%s*$"):gsub("^@", "")
	if username == "" or #username > 40 or not username:match("^[%w_]+$") then
		setStatus("Nhập username Roblox hợp lệ.")
		return
	end
	local state = env.__bloxCatalogVisualWeaponPicker
	if type(state) ~= "table" or not state.alive or type(state.ApplyAvatar) ~= "function" then
		setStatus("Thiếu API ApplyAvatar. Hãy chạy bản Visualizer tích hợp mới.")
		return
	end
	if state.avatarBusy then
		setStatus("Visualizer đang tải avatar; thử lại sau.")
		return
	end
	applyingUsername = true
	setStatus("Đang yêu cầu Visualizer áp dụng avatar " .. username .. "…")
	task.spawn(function()
		local oldToken = state.avatarToken or 0
		local ok, result = pcall(function()
			return env.__bloxCatalogVisualWeaponPicker.ApplyAvatar(username)
		end)
		applyingUsername = false
		if closed then return end
		if not ok then
			setStatus("Không áp dụng được avatar: " .. tostring(result))
			return
		end
		if result == false then
			setStatus("Visualizer từ chối avatar; kiểm tra username trong Visualizer.")
			return
		end
		if (state.avatarToken or 0) == oldToken and not state.avatarBusy then
			setStatus("Đã gọi ApplyAvatar; chờ Visualizer xác nhận và cập nhật bản sao.")
		else
			setStatus("Đang tải avatar; bản sao sẽ tự cập nhật khi ngoại hình đổi.")
		end
	end)
end

local lastSourceCheck = 0
local lastPoseWarning = 0
connect(RunService.RenderStepped, function(dt)
	if closed then return end
	updateCloneMovement(dt)
	social:Step(dt)
	if not poseMirror or closed then return end
	local now = os.clock()
	if now - lastSourceCheck >= 0.3 then
		lastSourceCheck = now
		local pose = poseMirror
        if pose.worn then pose.worn:refresh()end
		if player.Character == pose.character and pose.humanoid.Health > 0 then
			local source = currentBodySource(pose.character)
			if source ~= pose.source or not pose.source.Parent
				or pose.humanoid.DisplayName ~= pose.displayName or appearanceChanged(pose)
				or appearanceSignature(source) ~= pose.sourceAppearance then
				createOrUpdateClone(viewingClone)
			end
		end
	end
	local ok, problem = pcall(syncClonePose)
	if not ok and now - lastPoseWarning >= 3 then
		lastPoseWarning = now
		warn("[ClientDecoy] Pose: " .. tostring(problem))
	end
end)

local function refreshClonePanelHeight()
	task.defer(function()
		if closed then return end
		local height = collapsed and 52 or math.max(700, layout.AbsoluteContentSize.Y + 24)
		panel.Size = UDim2.fromOffset(hostPage and 340 or 306, height)
		if hostPage then hostPage.CanvasSize = UDim2.fromOffset(0, height + 20) end
	end)
end
connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), refreshClonePanelHeight)
connect(collapseButton.MouseButton1Click, function()
	collapsed = not collapsed
	for _, item in ipairs({status, usernameBox, applyAvatarButton, placeButton, refreshButton,
		viewButton, controlButton, socialNameA, socialNameB, socialApplyA.Parent,
		socialApplyB.Parent, socialButton,
		removeButton, closeButton, hint}) do
		item.Visible = not collapsed
	end
	for _, card in ipairs(companionCards) do card.frame.Visible = not collapsed and hasCompanionTitles end
	refreshClonePanelHeight()
	collapseButton.Text = collapsed and "+" or "−"
end)

local dragging = false
local dragType = nil
local dragTouch = nil
local dragStart = nil
local dragPanelPosition = nil
local dragAbsolutePosition = nil
connect(title.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	dragging = true
	dragType = input.UserInputType
	dragTouch = input.UserInputType == Enum.UserInputType.Touch and input or nil
	dragStart = Vector2.new(input.Position.X, input.Position.Y)
	dragPanelPosition = panel.Position
	dragAbsolutePosition = panel.AbsolutePosition
end)
connect(UserInputService.InputChanged, function(input)
	if not dragging then return end
	if dragType == Enum.UserInputType.MouseButton1 then
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	elseif input ~= dragTouch then
		return
	end
	local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	local absolute = dragAbsolutePosition + delta
	local x = math.clamp(absolute.X, 6, math.max(6, viewport.X - panel.AbsoluteSize.X - 6))
	local y = math.clamp(absolute.Y, 40, math.max(40, viewport.Y - panel.AbsoluteSize.Y - 6))
	local offset = Vector2.new(x, y) - dragAbsolutePosition
	panel.Position = UDim2.new(dragPanelPosition.X.Scale, dragPanelPosition.X.Offset + offset.X,
		dragPanelPosition.Y.Scale, dragPanelPosition.Y.Offset + offset.Y)
end)
connect(UserInputService.InputEnded, function(input)
	if dragType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1
		or dragType == Enum.UserInputType.Touch and input == dragTouch then
		dragging = false
		dragType = nil
		dragTouch = nil
	end
end)

connect(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	if not viewingClone then return end
	task.defer(function()
		if closed or not viewingClone then return end
		local camera = Workspace.CurrentCamera
		local target = cameraTarget()
		if camera and target then
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = target
			moveCameraNear(camera, clone:GetPivot().Position)
		end
	end)
end)

connect(applyAvatarButton.MouseButton1Click, applyUsername)
connect(usernameBox.FocusLost, function(enterPressed)
	if enterPressed then applyUsername() end
end)

connect(placeButton.MouseButton1Click, function()
	awaitingClick = true
	setStatus("Nhấp mặt đất để đặt bản sao và chuyển camera.")
end)

connect(UserInputService.InputBegan, function(input, processed)
	if not awaitingClick or processed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local ok, positionOrError = pcall(pickGround, input.Position)
	if not ok then
		setStatus("Không chọn được chỗ đặt: " .. tostring(positionOrError))
		return
	end
	if not positionOrError then
		setStatus("Chưa thấy mặt đất tại điểm nhấp. Thử vị trí khác.")
		return
	end
	if controllingClone then stopControl() end
	selectedPosition = positionOrError
	if createOrUpdateClone(true) then
		awaitingClick = false
	end
end)

connect(refreshButton.MouseButton1Click, function()
	createOrUpdateClone(false)
end)
connect(viewButton.MouseButton1Click, function()
	if controllingClone then
		stopControl()
		setStatus("Đã dừng điều khiển và quay về nhân vật thật.")
	elseif viewingClone then
		restoreCamera()
		setStatus("Đã quay về nhân vật thật.")
	elseif clone and clone.Parent then
		local ok, result = pcall(focusClone)
		setStatus(ok and result and "Đang xem bản sao; bật Điều khiển để dùng WASD."
			or "Không chuyển được camera.")
	else
		setStatus("Hãy đặt bản sao trước.")
	end
end)
connect(controlButton.MouseButton1Click, function()
	if controllingClone then
		stopControl()
		setStatus("Đã dừng điều khiển và quay về nhân vật thật.")
	else
		startControl()
	end
end)
local function paintCompanionCard(index)
	local card=companionCards[index]
	local style=companionStyles[index]
	local colorChoices={
		blue={"XANH SÁNG",Color3.fromRGB(0,140,235)},
		sky={"XANH TRỜI",Color3.fromRGB(79,190,255)},
		navy={"XANH DƯƠNG ĐẬM",Color3.fromRGB(32,122,248)},
		red={"ĐỎ",Color3.fromRGB(231,72,83)},
		yellow={"VÀNG",Color3.fromRGB(239,181,54)},
	}
	local title={off="TẮT",developer="DEVELOPER",creator="CREATOR",
		owner="OWNER",admin="ADMIN",display="TÊN HIỂN THỊ"}
	card.header.Text="Danh hiệu bạn "..index..": "..(title[style.mode] or "TẮT")
		..(card.expanded and "  ▲" or "  ▼")
	card.colorCaption.Text=style.mode=="display" and "MÀU VAI TRÒ"
		or "MÀU DANH HIỆU"
	for field,buttons in pairs(card.groups) do
		if field~="height" and field~="size" then
			for value,button in pairs(buttons) do
				local selected=field=="color" and style.mode=="display"
					and style.roleColor or style[field]
				button.TextTransparency=0
				if field=="color" then
					local choice=colorChoices[value]
					button.BackgroundColor3=choice[2]
					button.Text=(selected==value and "✓ " or "")..choice[1]
					button.TextColor3=(value=="sky" or value=="yellow")
						and Color3.fromRGB(24,30,42) or Color3.fromRGB(255,255,255)
					local border=button:FindFirstChild("SelectedBorder")
					border.Thickness=selected==value and 2 or 1
					border.Transparency=selected==value and 0 or 0.72
				else
					button.BackgroundColor3=selected==value and Color3.fromRGB(112,77,226)
						or Color3.fromRGB(47,48,69)
				end
			end
		end
	end
	card.groups.height.value.Text=string.format("+%.2f STUDS",style.height)
	card.groups.size.value.Text=string.format("%d%%",math.floor(style.size*100+0.5))
end
for index,card in ipairs(companionCards) do
	paintCompanionCard(index)
	connect(card.header.MouseButton1Click,function()
		card.expanded=not card.expanded
		card.content.Visible=card.expanded
		card.frame.Size=UDim2.new(1,0,0,card.expanded and 665 or 32)
		paintCompanionCard(index)
		refreshClonePanelHeight()
	end)
	for field,buttons in pairs(card.groups) do
		for value,button in pairs(buttons) do
			if value~="value" then
				connect(button.MouseButton1Click,function()
					local style=table.clone(companionStyles[index])
					if field=="height" then
						style.height=math.clamp(style.height+(value=="up" and 0.25 or -0.25),0,3)
					elseif field=="size" then
						style.size=math.clamp(math.floor((style.size+(value=="up" and 0.1 or -0.1))*10+0.5)/10,0.7,1.6)
					elseif field=="color" and style.mode=="display" then
						style.roleColor=value
					else style[field]=value end
					companionStyles[index]=style
					integrationState.SetDeveloperCompanionStyle(index,style)
					paintCompanionCard(index)
					setStatus(field=="role" and style.mode~="display"
						and "Vai trò chỉ hiện khi bạn "..index.." chọn TÊN HIỂN THỊ."
						or "Đã chỉnh danh hiệu bạn "..index.." độc lập.")
				end)
			end
		end
	end
end
refreshClonePanelHeight()
local socialPackKeys = {"default", "community", "aura"}
local socialPackLabels = {"GỐC", "COMMUNITY", "AURA"}
local selectedSocialPacks = {1, 1}
for index,button in ipairs({socialPackA,socialPackB}) do
    for choice,key in ipairs(socialPackKeys) do
        if key==savedCompanionPacks[index] then
            selectedSocialPacks[index]=choice
            button.Text="Động tác "..index..": "..socialPackLabels[choice]
            social:SetMotionPack(index,key)
            break
        end
    end
end
local function rememberSocialName(index,box)
    if type(integrationState)=="table"
        and type(integrationState.SetCompanionUsername)=="function" then
        return integrationState.SetCompanionUsername(index,box.Text)
    end
    return true
end
local function applySocialActor(index, box)
	box:ReleaseFocus(false)
	if not rememberSocialName(index,box) then
		setStatus("Username Roblox không hợp lệ (3–20 ký tự).")
		return
	end
	if social:ApplyActor(index, box.Text) then
		socialButton.Text = "Nhân vật: BẬT"
	end
end
local function cycleSocialPack(index, button)
	local selected = selectedSocialPacks[index] % #socialPackKeys + 1
	selectedSocialPacks[index] = selected
	button.Text = "Động tác " .. index .. ": " .. socialPackLabels[selected]
	social:SetMotionPack(index, socialPackKeys[selected])
	if type(integrationState)=="table"
		and type(integrationState.SetCompanionPack)=="function" then
		integrationState.SetCompanionPack(index,socialPackKeys[selected])
	end
end
connect(socialNameA.FocusLost,function() rememberSocialName(1,socialNameA) end)
connect(socialNameB.FocusLost,function() rememberSocialName(2,socialNameB) end)
connect(socialApplyA.MouseButton1Click, function() applySocialActor(1, socialNameA) end)
connect(socialApplyB.MouseButton1Click, function() applySocialActor(2, socialNameB) end)
connect(socialPackA.MouseButton1Click, function() cycleSocialPack(1, socialPackA) end)
connect(socialPackB.MouseButton1Click, function() cycleSocialPack(2, socialPackB) end)
connect(socialButton.MouseButton1Click, function()
	if social:IsActive() then
		social:Stop()
		socialButton.Text = "Nhân vật: TẮT"
		return
	end
	socialNameA:ReleaseFocus(false)
	socialNameB:ReleaseFocus(false)
	if not rememberSocialName(1,socialNameA) or not rememberSocialName(2,socialNameB) then
		setStatus("Username Roblox không hợp lệ (3–20 ký tự).")
		return
	end
	if social:Start(socialNameA.Text, socialNameB.Text) then
		for index=1,2 do
			social:SetMotionPack(index, socialPackKeys[selectedSocialPacks[index]])
		end
		socialButton.Text = "Nhân vật: BẬT"
	end
end)
connect(removeButton.MouseButton1Click, function()
	clearWorld()
	setStatus("Đã xóa bản sao và quay về nhân vật thật.")
end)
connect(closeButton.MouseButton1Click, cleanup)
connect(player.CharacterRemoving, function()
	restoreAfterRespawn = viewingClone
	clearWorld()
	setStatus("Nhân vật đang hồi sinh. Đặt lại bản sao sau khi xuất hiện.")
end)
connect(player.CharacterAdded, function(character)
	local needsCameraRestore = restoreAfterRespawn
	restoreAfterRespawn = false
	clearWorld()
	setStatus("Đã hồi sinh. Chọn chỗ đặt bản sao.")
	if not needsCameraRestore then return end
	local thisGeneration = generation
	task.defer(function()
		local humanoid = character:WaitForChild("Humanoid", 5)
		if not closed and not viewingClone and thisGeneration == generation and player.Character == character
			and humanoid and Workspace.CurrentCamera then
			Workspace.CurrentCamera.CameraSubject = humanoid
		end
	end)
end)
end


end
return AvatarClones
