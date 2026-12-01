-- Read only: inspect available animation/model data and our own local preview.
local report={animations={},weapons={},complete=false}
local storage=game:GetService("ReplicatedStorage")
local roots={game.Players.LocalPlayer.Character,storage:FindFirstChild("Animations"),storage}
local inspected=0
for _,root in ipairs(roots)do
    for _,node in ipairs(root:GetDescendants())do
        inspected+=1
        if node:IsA("Animation")then
            local path=node:GetFullName()
            local label=path:lower()
            if label:find("sword",1,true)or label:find("slash",1,true)or label:find("attack",1,true)
                or label:find("magnet",1,true)or label:find("dragon",1,true)or label:find("tiger",1,true)
                or label:find("kitsune",1,true)or label:find("dough",1,true)or label:find("control",1,true)
                or label:find("eagle",1,true)or label:find("tool",1,true)then
                table.insert(report.animations,{path=path,id=node.AnimationId})
            end
        end
        if inspected%1000==0 then task.wait()end
        if inspected>=30000 then report.truncated=true;break end
    end
    if report.truncated then break end
end
local env=type(getgenv)=="function"and getgenv()or _G
local state=env.__bloxCatalogVisualWeaponPicker
local manager=state and state.Weapon
if manager then
    for _,def in ipairs(manager:GetDefinitions())do
        local candidates=manager.catalog and manager.catalog[def.id]
        local source=def.source or candidates and candidates[1]and candidates[1].item
        if source then
            local row={name=def.name,path=source:GetFullName(),class=source.ClassName,effects=0,animations=0,parts=0,humanoids=0}
            for _,node in ipairs(source:GetDescendants())do
                if node:IsA("ParticleEmitter")or node:IsA("Beam")or node:IsA("Trail")then row.effects+=1 end
                if node:IsA("Animation")then row.animations+=1 end
                if node:IsA("BasePart")then row.parts+=1 end
                if node:IsA("Humanoid")then row.humanoids+=1 end
            end
            table.insert(report.weapons,row)
        end
    end
end
report.inspected=inspected;report.complete=true
writefile("blox-catalog-revision31-inspect.json",game.HttpService:JSONEncode(report))
return report
