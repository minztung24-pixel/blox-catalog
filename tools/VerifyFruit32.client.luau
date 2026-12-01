-- Verify the production archive path, native Control lifecycle and Eagle marker FX.
assert(game.GameId==994732206)
local code=readfile("blox-catalog-sim-v12.32.lua")
local n;code,n=code:gsub("return UI%.start%(%)%s*$","return {Catalog=Catalog,FruitModels=FruitModels,FruitArchive=FruitArchive,Equipment=Equipment}")
assert(n==1)
local m=assert(loadstring(code))()
local cache=m.FruitModels.new();cache.archive=m.FruitArchive.new()
local player=game.Players.LocalPlayer
local character=assert(player.Character)
local humanoid=assert(character:FindFirstChildOfClass("Humanoid"))
local previous=character:FindFirstChildOfClass("Tool")
local state={items={}}
local equip=m.Equipment.new(state,player,function(item)return cache:load(item)end,function()end)
local report={complete=false,cases={}}
local function save()writefile("blox-catalog-fruit32-check.json",game.HttpService:JSONEncode(report))end
local ok,why=xpcall(function()
    for _,id in ipairs({"1409","1425"})do
        local item=assert(m.Catalog.byId[id])
        state.items[id]={count=1}
        local row={id=id,name=item.name,holds={}}
        table.insert(report.cases,row);save()
        for cycle=1,2 do
            local world=workspace:FindFirstChild("_WorldOrigin")
            local before={};if world then for _,v in ipairs(world:GetChildren())do before[v]=true end end
            assert(equip:equip(item))
            local tool=assert(state.items[id].tool)
            assert(tool.Parent==character and tool:GetAttribute("BloxCatalogOwned"))
            local poses={}
            for _,v in ipairs(tool:GetDescendants())do if v:IsA("Bone")or v:IsA("Motor6D")then poses[v]=v.Transform end end
            local hold={moved=0,markers=0}
            table.insert(row.holds,hold)
            local connections={}
            local deadline=os.clock()+12
            repeat
                task.wait(.1)
                local moved=0
                for v,pose in pairs(poses)do if v.Parent and not v.Transform:FuzzyEq(pose,.0001)then moved+=1 end end
                hold.moved=math.max(hold.moved,moved)
                if id=="1425"and #connections==0 then
                    for _,v in ipairs(tool:GetDescendants())do if v:IsA("Animator")then
                        for _,track in ipairs(v:GetPlayingAnimationTracks())do
                            table.insert(connections,track:GetMarkerReachedSignal("EXPLODE"):Connect(function()hold.markers+=1 end))
                        end
                    end end
                end
                hold.status=tool:GetAttribute("BloxCatalogAnimationStatus")
            until hold.status=="Failed"or os.clock()>deadline or hold.status=="Ready"and hold.moved>0 and (id=="1409"or hold.markers>0)
            hold.native=tool:GetAttribute("BloxCatalogNativeFruitVisuals")
            hold.markerEmitters=tool:GetAttribute("BloxCatalogMarkerFXCount")
            hold.error=tool:GetAttribute("BloxCatalogAnimationError")
            local spawned={}
            if world then for _,v in ipairs(world:GetChildren())do if not before[v]and v.Name=="Cubes"then table.insert(spawned,v)end end end
            hold.orbits=#spawned
            humanoid:UnequipTools();task.wait(.4)
            hold.orbitsAfter=0
            for _,v in ipairs(spawned)do if v.Parent then hold.orbitsAfter+=1 end end
            hold.stopped=tool:GetAttribute("BloxCatalogAnimationStatus")=="Stopped"
            for _,connection in ipairs(connections)do connection:Disconnect()end
            save()
            assert(hold.status=="Ready"and hold.moved>0,hold.error or "Fruit animation did not run")
            assert(hold.stopped and hold.orbitsAfter==0,"Unequip did not clean up")
            if id=="1409"then assert(hold.native and hold.orbits==1,"Control native FX missing")
            else assert(hold.markers>0 and (hold.markerEmitters or 0)>0,"Eagle marker FX missing")end
        end
        equip:remove(id)
    end
end,debug.traceback)
equip:close(true);cache:close()
if player.Character==character and previous and previous.Parent==player.Backpack then humanoid:EquipTool(previous)end
report.complete=true;report.passed=ok;if not ok then report.error=tostring(why)end
save()
