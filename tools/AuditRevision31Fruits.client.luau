-- Invisible local copies; inspect only the fruit/skin list reported by the user.
assert(game.GameId==994732206)
local code=readfile("blox-catalog-sim-v12.31.lua")
local count;code,count=code:gsub("return UI%.start%(%)%s*$","return {Catalog=Catalog,FruitModels=FruitModels,Equipment=Equipment}")
assert(count==1)
local m=assert(loadstring(code))()
local cache=m.FruitModels.new()
local loader=m.Equipment.animationLoader(nil,5)
local holder=Instance.new("Folder",workspace);holder.Name="BloxCatalogFruitAudit31"
local report={complete=false,results={}}
local function save()writefile("blox-catalog-fruit-audit31.json",game.HttpService:JSONEncode(report))end
for _,id in ipairs({"1409","1447","884","1430","814","1047","1423","1425","1417","1516","885"})do
    local item=assert(m.Catalog.byId[id])
    local row={name=item.name,id=id,clips={},effects=0,enabledEffects=0,moved=0}
    table.insert(report.results,row);save()
    local tool,motion
    local ok,why=pcall(function()
        local model,message=cache:load(item)
        if not model then row.missingModel=tostring(message);return end
        tool=assert(m.Equipment.clone(model,item));tool.Parent=holder
        local poses={}
        for _,node in ipairs(tool:GetDescendants())do
            if node:IsA("BasePart")then node.Anchored=true;node.Transparency=1;node.CFrame+=Vector3.new(0,10000,0)
            elseif node:IsA("Bone")or node:IsA("Motor6D")then poses[node]=node.Transform
            elseif node:IsA("ParticleEmitter")or node:IsA("Trail")or node:IsA("Beam")then
                row.effects+=1;if node.Enabled then row.enabledEffects+=1 end
            elseif node:IsA("Animation")then table.insert(row.clips,node.AnimationId)end
        end
        motion=m.Equipment.fruitMotion(tool,function()end,function(animator,animation)return loader:load(animator,animation)end,6)
        motion:setActive(true)
        local deadline=os.clock()+10
        repeat
            task.wait(.1)
            local moved=0
            for node,pose in pairs(poses)do if not node.Transform:FuzzyEq(pose,.0001)then moved+=1 end end
            row.moved=math.max(row.moved,moved)
            row.status=tool:GetAttribute("BloxCatalogAnimationStatus")
        until row.moved>0 or row.status=="Failed"or os.clock()>deadline
        row.animationError=tool:GetAttribute("BloxCatalogAnimationError")
        row.markerEmitters=tool:GetAttribute("BloxCatalogMarkerFXCount")
    end)
    if not ok then row.error=tostring(why)end
    if motion then motion:close()end;if tool then tool:Destroy()end
    save()
end
holder:Destroy();loader:close();cache:close()
report.complete=true;save()
