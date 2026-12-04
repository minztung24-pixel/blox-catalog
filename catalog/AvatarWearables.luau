local Wearables={}
local races={MinkAccessory=true,FishmanAccessory=true,SkypieaAccessory=true,GhoulAccessory=true,CyborgAccessory=true,DracoAccessory=true}
function Wearables.isRaceAccessory(item)return races[item.Name]==true end
function Wearables.isFruitTool(item)
    return item:IsA("Tool")and (item.ToolTip=="Fruits"or item.ToolTip=="Blox Fruit"or item.Name:match(" Fruit$")~=nil)
end
function Wearables.isFruitEffect(item)
    return item:IsA("Model")and (item.Name:match("^KitsuneTail[123]$")or item.Name:match("^RefreshingKitsuneTail[123]$"))~=nil
end
function Wearables.stripFruitEffects(model)
    for _,item in ipairs(model:GetDescendants())do
        if Wearables.isFruitEffect(item)then item:Destroy()end
    end
end
local bodyNames={HumanoidRootPart=true,Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
    ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true,
    LeftUpperArm=true,LeftLowerArm=true,LeftHand=true,RightUpperArm=true,RightLowerArm=true,RightHand=true,
    LeftUpperLeg=true,LeftLowerLeg=true,LeftFoot=true,RightUpperLeg=true,RightLowerLeg=true,RightFoot=true}
local aliases={UpperTorso="Torso",LowerTorso="Torso",LeftHand="Left Arm",RightHand="Right Arm",
    LeftUpperArm="Left Arm",LeftLowerArm="Left Arm",RightUpperArm="Right Arm",RightLowerArm="Right Arm",
    LeftUpperLeg="Left Leg",LeftLowerLeg="Left Leg",LeftFoot="Left Leg",
    RightUpperLeg="Right Leg",RightLowerLeg="Right Leg",RightFoot="Right Leg"}
local function copy(source)
    local flags={}
    local all=source:GetDescendants();table.insert(all,source)
    for _,v in ipairs(all)do if not v.Archivable then flags[#flags+1]=v;v.Archivable=true end end
    local ok,result=pcall(source.Clone,source)
    for _,v in ipairs(flags)do v.Archivable=false end
    assert(ok and result,result or "Unable to copy worn item")
    for _,v in ipairs(result:GetDescendants())do
        if v:IsA("LuaSourceContainer")or v:IsA("RemoteEvent")or v:IsA("RemoteFunction")or v:IsA("Tool")
            or v:IsA("Sound")or v:IsA("ProximityPrompt")or v:IsA("ClickDetector")or v:IsA("BillboardGui")
            or v:IsA("JointInstance")or v:IsA("WeldConstraint")or v:IsA("Constraint")or v:IsA("AnimationConstraint")then v:Destroy()end
    end
    local parts=result:GetDescendants();if result:IsA("BasePart")then table.insert(parts,result)end
    for _,v in ipairs(parts)do if v:IsA("BasePart")then
        v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.LocalTransparencyModifier=0
    end end
    return result
end
local function signature(model)
    local values,parts={},{}
    local all=model:GetDescendants();if model:IsA("BasePart")then table.insert(all,model)end
    for _,v in ipairs(all)do
        if v:IsA("BasePart")then
            parts[v]=true
            table.insert(values,v.ClassName..":"..v.Name..(v:IsA("MeshPart")and (":"..v.MeshId..":"..v.TextureID)or ""))
        elseif v:IsA("SpecialMesh")then table.insert(values,v.MeshId..":"..v.TextureId)
        elseif v:IsA("Decal")then table.insert(values,v.Texture)
        elseif v:IsA("SurfaceAppearance")then table.insert(values,v.ColorMap..":"..v.NormalMap..":"..v.MetalnessMap..":"..v.RoughnessMap)end
    end
    return table.concat(values,"|"),parts
end
function Wearables.new(character,source,target,gameOnly)
    local self={entries={}}
    local folder=Instance.new("Folder",target);folder.Name="WornItems"
    function self:refresh()
        if source==character then return end
        local attached,queue,edges={},{},{}
        for _,v in ipairs(character:GetChildren())do
            if v:IsA("BasePart")and bodyNames[v.Name]then attached[v]=v;table.insert(queue,v)end
        end
        for _,v in ipairs(character:GetDescendants())do
            if v:IsA("JointInstance")or v:IsA("WeldConstraint")or v:IsA("AnimationConstraint")then
                local a,b=v.Part0,v.Part1
                if a and b then
                    edges[a]=edges[a]or {};edges[b]=edges[b]or {}
                    table.insert(edges[a],b);table.insert(edges[b],a)
                end
            end
        end
        local index=1
        while index<=#queue do
            local part=queue[index];index+=1
            for _,other in ipairs(edges[part]or {})do
                if not attached[other]then attached[other]=attached[part];table.insert(queue,other)end
            end
        end
        local seen={}
        for _,item in ipairs(character:GetChildren())do
            if (item:IsA("Model")or item:IsA("Folder")or item:IsA("Accoutrement")or item:IsA("BasePart")and not bodyNames[item.Name])
                and not item:FindFirstChildOfClass("Humanoid")and not Wearables.isFruitEffect(item)
                and not(gameOnly and item:IsA("Accoutrement")and not Wearables.isRaceAccessory(item))then
                local stamp,parts=signature(item)
                local anchor
                for part in pairs(parts)do if attached[part]then anchor=attached[part];break end end
                if anchor then
                    seen[item]=true
                    local entry=self.entries[item]
                    local changed=not entry or entry.stamp~=stamp or not entry.copy.Parent
                    if not changed then
                        for part in pairs(parts)do if not entry.sourceParts[part]then changed=true;break end end
                        for part in pairs(entry.sourceParts)do if not parts[part]then changed=true;break end end
                    end
                    if changed then
                        if entry then entry.copy:Destroy()end
                        entry={copy=copy(item),parts={},bones={},stamp=stamp,sourceParts=parts}
                        local function match(a,b)
                            if a:IsA("BasePart")then table.insert(entry.parts,{source=a,copy=b})
                            elseif a:IsA("Bone")then table.insert(entry.bones,{source=a,copy=b})end
                            local buckets={}
                            for _,c in ipairs(b:GetChildren())do
                                local key=c.ClassName..":"..c.Name;buckets[key]=buckets[key]or {};table.insert(buckets[key],c)
                            end
                            for _,c in ipairs(a:GetChildren())do
                                local bucket=buckets[c.ClassName..":"..c.Name]
                                if bucket and #bucket>0 then match(c,table.remove(bucket,1))end
                            end
                        end
                        match(item,entry.copy);entry.copy.Parent=folder;self.entries[item]=entry
                    end
                    for _,pair in ipairs(entry.parts)do
                        pair.body=attached[pair.source]or anchor
                        pair.target=target:FindFirstChild(pair.body.Name)or target:FindFirstChild(aliases[pair.body.Name]or "")
                    end
                end
            end
        end
        for item,entry in pairs(self.entries)do if not seen[item]then entry.copy:Destroy();self.entries[item]=nil end end
    end
    function self:sync()
        for _,entry in pairs(self.entries)do
            for _,pair in ipairs(entry.parts)do
                if pair.source.Parent and pair.target and pair.target.Parent and pair.copy.Parent then
                    pair.copy.CFrame=pair.target.CFrame*pair.body.CFrame:ToObjectSpace(pair.source.CFrame)
                    pair.copy.Transparency=pair.source.Transparency
                    pair.copy.Color=pair.source.Color;pair.copy.Size=pair.source.Size;pair.copy.Material=pair.source.Material
                end
            end
            for _,pair in ipairs(entry.bones)do if pair.source.Parent and pair.copy.Parent then pair.copy.Transform=pair.source.Transform end end
        end
    end
    function self:close()
        folder:Destroy();table.clear(self.entries)
    end
    return self
end
return Wearables
