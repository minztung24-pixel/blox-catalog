local Movement={}
function Movement.speed(running)return running and 36 or 18 end
function Movement.travelTime(distance,speed)
    if distance==0 then return 0 end
    return speed>0 and distance/speed or math.huge
end
function Movement.hop(alpha,height)
    if alpha<=0 or alpha>=1 then return 0 end
    return 4*alpha*(1-alpha)*(height or 2.2)
end
function Movement.plan(points,offset)
    assert(#points>=2,"A walking route needs two points")
    local lengths,total={},0
    for i=2,#points do lengths[i]=(points[i]-points[i-1]).Magnitude;total+=lengths[i]end
    local self={total=total}
    function self:frame(distance)
        distance=math.clamp(distance,0,total)
        for i=2,#points do
            if distance<=lengths[i]or i==#points then
                local a,b=points[i-1],points[i]
                local position=a:Lerp(b,lengths[i]>.001 and distance/lengths[i]or 1)+Vector3.new(0,offset,0)
                local direction=Vector3.new(b.X-a.X,0,b.Z-a.Z)
                if direction.Magnitude<.001 then direction=Vector3.new(0,0,-1)end
                return CFrame.lookAt(position,position+direction)
            end
            distance-=lengths[i]
        end
    end
    return self
end
local function params(api,character)
    local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude
    p.FilterDescendantsInstances={character,api.Workspace.CurrentCamera};p.RespectCanCollide=true;p.IgnoreWater=true
    return p
end
function Movement.floor(api,character,point)
    local hit=api.Workspace:Raycast(point+Vector3.new(0,6,0),Vector3.new(0,-30,0),params(api,character))
    return hit and hit.Normal.Y>.8 and hit.Position or nil
end
function Movement.path(api,start,finish)
    local path=api.PathfindingService:CreatePath({AgentRadius=1.5,AgentHeight=4,AgentCanJump=false,WaypointSpacing=3})
    local ok=pcall(path.ComputeAsync,path,start,finish)
    local points
    if ok and path.Status==Enum.PathStatus.Success then
        points={start}
        for _,v in ipairs(path:GetWaypoints())do if(v.Position-points[#points]).Magnitude>.1 then points[#points+1]=v.Position end end
        if(finish-points[#points]).Magnitude>.1 then points[#points+1]=finish end
    end
    path:Destroy()
    return points and #points>=2 and points or nil
end
function Movement.wander(api,character,model,root,offset)
    local self={active=false,closed=false,busy=false,elapsed=0,phase="Idle"}
    local random=Random.new()
    function self:Start(frame)
        if self.active then return end
        self.active=true;self.anchor=frame;self.home=frame.Position-Vector3.new(0,offset,0)
        self.wait=random:NextNumber(1.5,3.5)
    end
    function self:Destroy()self.closed=true;self.plan=nil end
    function self:Step(dt)
        if not self.active or self.closed then return self.anchor,false,0,false end
        if self.plan then
            self.elapsed+=dt
            local distance=self.elapsed*self.speed
            local frame=self.plan:frame(distance)
            local height=self.jumpAt and Movement.hop((self.elapsed-self.jumpAt)/.65,1.8)or 0
            frame+=Vector3.new(0,height,0)
            if distance>=self.plan.total then
                self.anchor=self.plan:frame(self.plan.total);self.plan=nil;self.wait=random:NextNumber(1.5,4);self.phase="Idle"
                return self.anchor,false,0,false
            end
            self.phase="Wandering"
            return frame,true,self.speed,height>.01
        end
        self.wait-=dt
        if self.wait<=0 and not self.busy then
            self.busy=true
            task.spawn(function()
                for _=1,4 do
                    if self.closed or not model.Parent then break end
                    local angle=random:NextNumber(0,math.pi*2)
                    local radius=random:NextNumber(4,14)
                    local target=self.home+Vector3.new(math.cos(angle),0,math.sin(angle))*radius
                    local floor=Movement.floor(api,character,target)
                    local start=root.Position-Vector3.new(0,offset,0)
                    if floor and math.abs(floor.Y-self.home.Y)<1.5 and(floor-start).Magnitude>3 then
                        local points=Movement.path(api,start,floor)
                        if points and not self.closed and model.Parent then
                            local plan=Movement.plan(points,offset)
                            if plan.total<=35 then
                                self.plan=plan;self.elapsed=0;self.speed=Movement.speed(false)
                                self.jumpAt=plan.total>8 and random:NextInteger(1,4)==1 and .5 or nil
                                break
                            end
                        end
                    end
                end
                self.busy=false;self.wait=random:NextNumber(1.5,3)
            end)
        end
        return self.anchor,false,0,false
    end
    return self
end
return Movement
