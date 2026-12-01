-- Invisible local copies only. Observe authored EXPLODE markers and pose changes.
assert(game.GameId==994732206)
local source=readfile("blox-catalog-sim-v12.30.lua")
local n;source,n=source:gsub("return UI%.start%(%)%s*$","return {Catalog=Catalog,FruitModels=FruitModels,Equipment=Equipment}");assert(n==1)
local m=assert(loadstring(source))()
local cache=m.FruitModels.new()
local loader=m.Equipment.animationLoader(nil,6)
local holder=Instance.new("Folder",workspace);holder.Name="BloxCatalogFruitFX30Check"
local report={complete=false,results={}}
for _,id in ipairs({"1397","1425","1409"})do
    local item=m.Catalog.byId[id]
    local row={name=item.name,id=id,markers=0,moved=0}
    table.insert(report.results,row)
    local tool,motion
    local ok,why=pcall(function()
        local template,message=cache:load(item);assert(template,message)
        tool=assert(m.Equipment.clone(template,item));tool.Parent=holder
        local poses={}
        for _,node in ipairs(tool:GetDescendants())do
            if node:IsA("BasePart")then node.Anchored=true;node.Transparency=1;node.CFrame+=Vector3.new(0,10000,0)
            elseif node:IsA("Bone")or node:IsA("Motor6D")then poses[node]=node.Transform end
        end
        motion=m.Equipment.fruitMotion(tool,function()end,function(animator,animation)
            local track=loader:load(animator,animation)
            track:GetMarkerReachedSignal("EXPLODE"):Connect(function()row.markers+=1 end)
            return track
        end,7)
        motion:setActive(true)
        local deadline=os.clock()+18
        repeat task.wait(.1)
            local moved=0
            for node,pose in pairs(poses)do if not node.Transform:FuzzyEq(pose,.00001)then moved+=1 end end
            row.moved=math.max(row.moved,moved)
        until row.markers>0 or id=="1409"and row.moved>0 or os.clock()>deadline
        row.status=tool:GetAttribute("BloxCatalogAnimationStatus")
        row.animationError=tool:GetAttribute("BloxCatalogAnimationError")
        row.fxEmitters=tool:GetAttribute("BloxCatalogMarkerFXCount")
        if id~="1409"then assert(row.markers>0 and row.fxEmitters and row.fxEmitters>0,"Authored FX marker did not run")
        else assert(row.moved>0,"Control pose still does not change")end
    end)
    row.passed=ok;if not ok then row.error=tostring(why)end
    if motion then motion:close()end;if tool then tool:Destroy()end
    writefile("blox-catalog-fruit-fx30-check.json",game.HttpService:JSONEncode(report))
end
holder:Destroy();loader:close();cache:close();report.complete=true
writefile("blox-catalog-fruit-fx30-check.json",game.HttpService:JSONEncode(report))
