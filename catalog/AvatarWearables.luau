local Wearables={}
local races={MinkAccessory=true,FishmanAccessory=true,SkypieaAccessory=true,GhoulAccessory=true,CyborgAccessory=true,DracoAccessory=true,WingV2=true}
function Wearables.isRaceAccessory(item)return races[item.Name]==true end
function Wearables.stripRaceAccessories(model)
    for _,item in ipairs(model:GetDescendants())do
        if Wearables.isRaceAccessory(item)then item:Destroy()end
    end
end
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
function Wearables.auraBody(part,character)
    if not part:IsA("BasePart")then return end
    local name=part.Name:match("^(.*)_BusoLayer[12]$")
    local body=name and bodyNames[name]and character:FindFirstChild(name)
    if not body then return end
    if part:IsDescendantOf(character)then return body end
    for _,joint in ipairs(part:GetChildren())do
        if joint:IsA("JointInstance")and (joint.Part0==body or joint.Part1==body)then return body end
    end
end
local function copy(source)
    local flags={}
    local all=source:GetDescendants();table.insert(all,source)
    for _,v in ipairs(all)do if not v.Archivable then flags[#flags+1]=v;v.Archivable=true end end
    local ok,result=pcall(source.Clone,source)
    for _,v in ipairs(flags)do v.Archivable=false end
    assert(ok and result,result or "Unable to copy worn item")
    local tagged=result:GetDescendants();table.insert(tagged,result)
    for _,v in ipairs(tagged)do for _,tag in ipairs(game.CollectionService:GetTags(v))do game.CollectionService:RemoveTag(v,tag)end end
    for _,v in ipairs(result:GetDescendants())do
        if v:IsA("LuaSourceContainer")or v:IsA("RemoteEvent")or v:IsA("RemoteFunction")or v:IsA("Tool")
            or v:IsA("Sound")or v:IsA("ProximityPrompt")or v:IsA("ClickDetector")or v:IsA("BillboardGui")
            then v:Destroy()
        elseif v:IsA("JointInstance")or v:IsA("WeldConstraint")or v:IsA("AnimationConstraint")then
            -- Skinned meshes need their internal rig; sever only links out of this copy.
            if not v.Part0 or not v.Part1 or v.Part0~=result and not v.Part0:IsDescendantOf(result)
                or v.Part1~=result and not v.Part1:IsDescendantOf(result)then v:Destroy()end
        elseif v:IsA("Constraint")then v:Destroy()end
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
local function jointOffset(path)
    if not path then return CFrame.identity end
    local joint=path.joint;local step
    if joint:IsA("WeldConstraint")then step=path.rest
    else
        local c0,c1=joint.C0,joint.C1
        local transform=(joint:IsA("Motor6D")or joint:IsA("AnimationConstraint"))and joint.Transform or CFrame.identity
        step=c0*transform*c1:Inverse()
    end
    return jointOffset(path.parent)*(path.forward and step or step:Inverse())
end
function Wearables.new(character,source,target,gameOnly,hideSource,auraOnly)
    local self={entries={}}
    local folder=Instance.new("Folder",target);folder.Name="WornItems"
    local function restore(entry)
        for node,value in pairs(entry.hidden or {})do if node.Parent then
            if node:IsA("BasePart")then node.LocalTransparencyModifier=value else node.Enabled=value end
        end end
    end
    function self:refresh()
        if source==character then return end
        local attached,queue,edges,paths={},{},{},{}
        local roots=auraOnly and {}or character:GetChildren()
        local auraBodies={}
        local candidates=character:GetDescendants()
        local world=workspace:FindFirstChild("_WorldOrigin")
        if world then for _,part in ipairs(world:GetChildren())do table.insert(candidates,part)end end
        for _,part in ipairs(candidates)do
            if not auraOnly and Wearables.isRaceAccessory(part)and part.Parent~=character then table.insert(roots,part)end
            local body=Wearables.auraBody(part,character)
            if body then auraBodies[part]=body;table.insert(roots,part);attached[part]=body end
        end
        for _,v in ipairs(character:GetChildren())do
            if v:IsA("BasePart")and bodyNames[v.Name]then attached[v]=v;table.insert(queue,v)end
        end
        for _,v in ipairs(character:GetDescendants())do
            if v:IsA("JointInstance")or v:IsA("WeldConstraint")or v:IsA("AnimationConstraint")then
                local a,b=v.Part0,v.Part1
                if a and b then
                    edges[a]=edges[a]or {};edges[b]=edges[b]or {}
                    local rest=a.CFrame:ToObjectSpace(b.CFrame)
                    table.insert(edges[a],{part=b,joint=v,forward=true,rest=rest})
                    table.insert(edges[b],{part=a,joint=v,forward=false,rest=rest})
                end
            end
        end
        local index=1
        while index<=#queue do
            local part=queue[index];index+=1
            for _,edge in ipairs(edges[part]or {})do
                local other=edge.part
                if not attached[other]then
                    attached[other]=attached[part];paths[other]={parent=paths[part],joint=edge.joint,forward=edge.forward,rest=edge.rest}
                    table.insert(queue,other)
                end
            end
        end
        local seen={}
        for _,item in ipairs(roots)do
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
                        if entry then restore(entry);entry.copy:Destroy()end
                        entry={copy=copy(item),parts={},bones={},joints={},meshes={},surfaces={},fx={},hidden={},stamp=stamp,sourceParts=parts}
                        local function match(a,b)
                            if a:IsA("BasePart")then table.insert(entry.parts,{source=a,copy=b})
                            elseif a:IsA("Bone")then table.insert(entry.bones,{source=a,copy=b})
                            elseif a:IsA("SpecialMesh")then table.insert(entry.meshes,{source=a,copy=b})
                            elseif a:IsA("SurfaceAppearance")then table.insert(entry.surfaces,{source=a,copy=b})
                            elseif a:IsA("JointInstance")or a:IsA("AnimationConstraint")then table.insert(entry.joints,{source=a,copy=b})
                            elseif a:IsA("ParticleEmitter")or a:IsA("Beam")or a:IsA("Trail")or a:IsA("Light")then table.insert(entry.fx,{source=a,copy=b})end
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
                        pair.aura=auraBodies[item]~=nil
                        pair.path=paths[pair.source]
                        pair.target=target:FindFirstChild(pair.body.Name)or target:FindFirstChild(aliases[pair.body.Name]or "")
                    end
                end
            end
        end
        for item,entry in pairs(self.entries)do if not seen[item]then restore(entry);entry.copy:Destroy();self.entries[item]=nil end end
    end
    function self:sync()
        local head=target:FindFirstChild("Head")
        local bodyHidden=hideSource and head and head.LocalTransparencyModifier>=.99
        for item,entry in pairs(self.entries)do
            local hidden=bodyHidden or item:GetAttribute("BloxCatalogVisualHidden")==true
            for _,pair in ipairs(entry.parts)do
                if pair.source.Parent and pair.target and pair.target.Parent and pair.copy.Parent then
                    local offset=not pair.aura and hideSource and pair.path and jointOffset(pair.path)or pair.body.CFrame:ToObjectSpace(pair.source.CFrame)
                    pair.copy.CFrame=pair.target.CFrame*offset
                    pair.copy.Transparency=pair.source.Transparency
                    pair.copy.Color=pair.source.Color;pair.copy.Size=pair.source.Size;pair.copy.Material=pair.source.Material
                    if hideSource then
                        if entry.hidden[pair.source]==nil then entry.hidden[pair.source]=pair.source.LocalTransparencyModifier end
                        pair.source.LocalTransparencyModifier=1;pair.copy.LocalTransparencyModifier=hidden and 1 or 0
                    end
                end
            end
            for _,pair in ipairs(entry.bones)do if pair.source.Parent and pair.copy.Parent then pair.copy.Transform=pair.source.Transform end end
            for _,pair in ipairs(entry.meshes)do if pair.source.Parent and pair.copy.Parent then
                pair.copy.Scale=pair.source.Scale;pair.copy.Offset=pair.source.Offset;pair.copy.VertexColor=pair.source.VertexColor
            end end
            for _,pair in ipairs(entry.surfaces)do if pair.source.Parent and pair.copy.Parent then pair.copy.Color=pair.source.Color end end
            for _,pair in ipairs(entry.joints)do if pair.source.Parent and pair.copy.Parent then
                pair.copy.C0=pair.source.C0;pair.copy.C1=pair.source.C1
                if pair.source:IsA("Motor6D")or pair.source:IsA("AnimationConstraint")then pair.copy.Transform=pair.source.Transform end
            end end
            if hideSource then for _,pair in ipairs(entry.fx)do if pair.source.Parent and pair.copy.Parent then
                if entry.hidden[pair.source]==nil or pair.source.Enabled then entry.hidden[pair.source]=pair.source.Enabled end
                pair.copy.Enabled=not hidden and entry.hidden[pair.source];pair.source.Enabled=false
            end end end
        end
    end
    function self:close()
        for _,entry in pairs(self.entries)do restore(entry)end
        folder:Destroy();table.clear(self.entries)
    end
    return self
end
return Wearables
