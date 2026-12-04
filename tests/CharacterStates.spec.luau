return function(States)
    local missing=States.missingControls(function()return false end)
    assert(#missing==4 and missing[1].key=="T"and missing[2].key=="J"and missing[3].key=="E"and missing[4].key=="R","Suggest all four missing controls in native order")
    missing=States.missingControls(function(def)return def.key=="J"or def.key=="E"end,{T=true})
    assert(#missing==1 and missing[1].key=="R","Only suggest gaps; never add an owned control twice")
    assert(#States.missingControls(function()return true end)==0)
    local tools=States.statusTools("Shark")
    assert(tools[1]=="Awakening"and tools[2]=="Water Body"and tools[3]=="Summon Sea Beast")
    assert(States.statusTools("Draco")[2]=="Primordial Reign")
    assert(States.race("Fishman").name=="Shark"and States.race("Rabbit").legacy=="Mink")
    local character=Instance.new("Model")
    local head=Instance.new("Part",character);head.Name="Head"
    local accessory=Instance.new("Accessory",character);accessory.Name="DracoAccessory"
    local handle=Instance.new("Part",accessory);handle.Name="Handle"
    local weld=Instance.new("Weld",handle);weld.Part0=handle;weld.Part1=head
    weld.C0=CFrame.new(1,2,3);weld.C1=CFrame.new(4,5,6)
    local body,c0,c1=States.attachment(weld,character)
    assert(body=="Head"and c0==weld.C1 and c1==weld.C0,"Native accessories may weld handle to body in reverse order")
    weld.Part0=head;weld.Part1=handle
    body,c0,c1=States.attachment(weld,character)
    assert(body=="Head"and c0==weld.C0 and c1==weld.C1)
    assert(States.isRaceAccessory(accessory));character:Destroy()
    local world=Instance.new("Folder")
    local original=Instance.new("Folder",world)
    local root=Instance.new("Part")
    local effect=States.startEmbers(root,function(payload)
        assert(payload.Root==root)
        local folder=Instance.new("Folder",world)
        for _=1,3 do Instance.new("Part",folder).Name="Orb"end
        while true do task.wait()end
    end,world)
    assert(#effect.folders==1 and #effect.folders[1]:GetChildren()==3,"Use the native three-ember effect")
    effect:close();effect:close()
    assert(#world:GetChildren()==1 and original.Parent==world,"Cancel the worker and remove only preview embers")
    assert(not pcall(States.startEmbers,root,function()Instance.new("Folder",world);error("fixture FX failure")end,world))
    assert(#world:GetChildren()==1,"An effect that fails during startup must not leave a container")
    world:Destroy();root:Destroy()
    local storage=game:GetService("ReplicatedStorage")
    if not storage:FindFirstChild("Controllers")then
        local controllers=Instance.new("Folder",storage);controllers.Name="Controllers"
        local ui=Instance.new("Folder",controllers);ui.Name="UI"
        local mobile=Instance.new("Folder",ui);mobile.Name="MobileUIController"
        local template=Instance.new("Frame",mobile);template.Name="UniversalContextButtonTemplate"
        local button=Instance.new("TextButton",template);button.Name="Button"
        Instance.new("ImageLabel",button).Name="Icon";Instance.new("TextLabel",button).Name="Label"
        local player=assert(game.Players.LocalPlayer,"Run in a client playtest")
        local pg=player:FindFirstChildOfClass("PlayerGui")
        local main=Instance.new("Frame",pg);main.Name="Main"
        local hud=Instance.new("Frame",main);hud.Name="BottomHUDList"
        local bar=Instance.new("Frame",hud);bar.Name="UniversalContextButtons"
        local backpack=player:FindFirstChildOfClass("Backpack")
        local data=Instance.new("Folder",player);data.Name="Data"
        local race=Instance.new("StringValue",data);race.Name="Race";race.Value="Fishman"
        local native=Instance.new("Frame",bar);native.Name="BoundActionKen"
        local tool=Instance.new("Tool",backpack);tool.Name="Water Body"
        local controller=States.new(player)
        local cached=Instance.new("Accessory",storage.BloxCatalogRaceTemplates);cached.Name="DracoAccessory"
        Instance.new("Part",cached).Name="Handle"
        cached:SetAttribute("RaceBody","Head");cached:SetAttribute("RaceC0",CFrame.identity);cached:SetAttribute("RaceC1",CFrame.identity);cached:SetAttribute("RaceVersion",4)
        local reloaded=States.new(player);assert(reloaded.templates.Draco[1].version==4,"A Catalog reload reuses captured V4 anatomy")
        reloaded:close();assert(cached.Parent==storage.BloxCatalogRaceTemplates,"Closing Catalog cannot discard captured race templates")
        controller:scanRaces();assert(controller.templates.Draco[1].copy==cached,"An existing controller refreshes shared captured templates");cached:Destroy()
        local detaches=0
        controller.combat={detach=function()detaches+=1 end}
        local ok,why=pcall(function()
            assert(controller:addMissing()==3 and controller:addMissing()==0,"Batch Add only fills gaps once")
            assert(native.Parent==bar and not controller.added.E,"Keep existing native context entry")
            assert(controller.added.T.LayoutOrder<controller.added.J.LayoutOrder and controller.added.J.LayoutOrder<controller.added.R.LayoutOrder)
            assert(controller.added.J.Button.Icon.ImageRectOffset==Vector2.new(107,107))
            assert(controller:addStateTools()==3 and controller:addStateTools()==0,"Individually place or reuse the three native numbered states")
            assert(controller.stateSlots[6]==tool and #controller.tools==2,"Reuse a real ability without cloning it")
            assert(controller.stateSlots[5]:GetAttribute("ItemId")==1237 and controller.stateSlots[7]:GetAttribute("ItemId")==1158,
                "Native IDs are required for state Tools to appear in the real hotbar")
            controller:selectRace("Human")
            assert(race.Value=="Human"and controller.stateSlots[6].Name=="Last Resort","Race in native Items/Build and the selected hotbar ability follow the body")
            assert(tool.Parent==controller.stateStash,"Keep a different genuine race ability safely stashed during preview")
            local tail=Instance.new("Model",player.Character);tail.Name="KitsuneTail1"
            controller:permanent("Kitsune-Kitsune");controller:clearPermanent()
            assert(tail.Parent==player.Character and not tail:GetAttribute("BloxCatalogOwned"),"A real partial Kitsune state must never become Catalog-owned or be removed")
            tail:Destroy()
            local beforeReset=detaches
            controller:reset()
            assert(detaches==beforeReset,"Clearing race/hotbar must not turn off Permanent combat preview")
            assert(race.Value=="Fishman","Restoring a race restores the native display value")
            assert(#bar:GetChildren()==1 and native.Parent==bar and tool.Parent==backpack,"Cleanup removes only local additions")
        end)
        controller:close();main:Destroy();data:Destroy();tool:Destroy();controllers:Destroy();assert(ok,why)
    end
    return "Missing T/J/E/R, native order, duplicate prevention and race-state tools passed"
end
