return function(WeaponMotion,WeaponArchive,FruitVisuals)
    local model=Instance.new("Model");model.Name="Hammer"
    local part=Instance.new("Part",model);part.Name="Handle";part.Size=Vector3.new(10,60,12);part.CFrame=CFrame.new(0,30,0)
    model.PrimaryPart=part
    local before=part.Size
    local prepared={model=model,parts={{part=part}}}
    local pivot=WeaponMotion.grip(model)
    WeaponMotion.fit(prepared,pivot,6)
    local _,size=model:GetBoundingBox()
    assert(math.abs(math.max(size.X,size.Y,size.Z)-6)<.01,"Fit the visible length rather than shrinking by the diagonal")
    assert((pivot*prepared.parts[1].offset).Position:FuzzyEq(part.Position,.001))
    assert(prepared.parts[1].offset.Position.Magnitude<6,"Scaling must preserve the hand anchor, not leave the mesh at its old distance")
    assert(prepared.displayScale<1 and before.Y==60)
    local character=Instance.new("Model")
    local joint=Instance.new("Motor6D",character);joint.Name="RightShoulder";joint.C0=CFrame.new(1,2,3)
    local original=joint.C0
    local motion=WeaponMotion.new({Character=character},game.RunService)
    assert(not motion:attack(),"Missing animation must not be replaced by a shoulder shake")
    assert(joint.C0==original,"Swing must never rewrite the character's bind pose")
    motion:close();assert(joint.C0==original)
    character:Destroy()
    local clip=Instance.new("Animation");clip.AnimationId="rbxassetid://123"
    local loads,plays,stops,destroys=0,0,0,0
    local track={IsPlaying=false,
        Play=function(self)plays+=1;self.IsPlaying=true end,
        Stop=function(self)stops+=1;self.IsPlaying=false end,
        Destroy=function()destroys+=1 end}
    local animator={LoadAnimation=function(_,actual)assert(actual==clip);loads+=1;return track end}
    local humanoid={FindFirstChildOfClass=function()return animator end}
    local mock={FindFirstChildOfClass=function()return humanoid end}
    local tool={Parent=mock}
    local loadedMotion=WeaponMotion.new({Character=mock})
    loadedMotion:hold(tool,{clip})
    assert(loadedMotion:attack()and loads==1 and plays==1)
    assert(not loadedMotion:attack(),"Do not restart the same swing on repeated clicks")
    track.IsPlaying=false
    assert(loadedMotion:attack()and loads==1 and plays==2,"Reuse tracks on the same Animator")
    loadedMotion:close();assert(stops==1 and destroys==1,"OFF releases the preview tracks")
    clip:Destroy()
    local small=Instance.new("Model")
    local blade=Instance.new("Part",small);blade.Size=Vector3.new(.1,1,.1)
    local smallPrepared={model=small,parts={{part=blade}}}
    WeaponMotion.fit(smallPrepared,blade.CFrame,6)
    assert(math.abs(blade.Size.Y-6)<.01,"Small weapons must grow to the requested visible size")
    small:Destroy()
    local files,objects={},{}
    local ops={exists=function(p)return files[p]~=nil end,read=function(p)return assert(files[p])end,
        write=function(p,s)files[p]=s end,uri=function(p)return p end,
        objects=function(p)return {objects[p]:Clone()}end,
        export=function(m,p)files[p]="fixture model";objects[p]=m:Clone()end}
    local archive=WeaponArchive.new(ops)
    archive:save("native123","Hammer",model)
    local deadline=os.clock()+2
    repeat task.wait()until archive.entries.native123 or os.clock()>deadline
    assert(archive.entries.native123,"A discovered source must survive the session")
    local cold=WeaponArchive.new(ops)
    local retained=cold:loadAll();local saved=retained:FindFirstChild("Hammer")
    assert(saved and saved:GetAttribute("VisualSourceId")=="native123")
    assert(#FruitVisuals.differences(FruitVisuals.snapshot(model),FruitVisuals.snapshot(saved))==0,"Archive preserves geometry")
    local committed=files['blox-catalog-weapon-archive-v1.json']
    ops.write=function(path,value)
        files[path]=path=='blox-catalog-weapon-archive-v1.json'and '{partial' or value
    end
    archive:save("native456","HammerArcsteel",model)
    deadline=os.clock()+2
    repeat task.wait()until not archive.pending.native456 or os.clock()>deadline
    assert(not archive.entries.native456,"A partial index write must not commit in memory")
    local recovered=WeaponArchive.new(ops)
    assert(recovered.entries.native123 and not recovered.entries.native456,"The backup must recover previously retained models")
    recovered:close()
    files['blox-catalog-weapon-archive-v1.json']=committed
    files['blox-catalog-weapon-archive-v1.backup.json']=nil
    local broken=game.HttpService:JSONDecode(files['blox-catalog-weapon-archive-v1.json'])
    broken.entries.native123.file="../foreign.rbxm"
    files['blox-catalog-weapon-archive-v1.json']=game.HttpService:JSONEncode(broken)
    local rejected=WeaponArchive.new(ops);assert(next(rejected.entries)==nil,"Archive paths must fail closed")
    rejected:close();cold:close();archive:close();retained:Destroy();model:Destroy()
    for _,copy in pairs(objects)do copy:Destroy()end
    return "Weapon visible size, no bind-pose shake, retained model round trip and path rejection passed"
end
