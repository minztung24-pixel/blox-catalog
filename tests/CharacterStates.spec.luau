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
    local human=Instance.new("Model")
    Instance.new("Accessory",human).Name="FishmanAccessory"
    Instance.new("Accessory",human).Name="DracoAccessory"
    local hair=Instance.new("Accessory",human);hair.Name="Hair"
    States.pruneRace(human,"Human")
    assert(#human:GetChildren()==1 and hair.Parent==human,"Human restoration removes stale Shark/Draco anatomy without deleting avatar cosmetics")
    human:Destroy()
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
    assert(States.isRaceAccessory(accessory))
    handle.Size=Vector3.new(2,3,4)
    local hat=Instance.new("Attachment",handle);hat.Name="HatAttachment";hat.Position=Vector3.new(0,-.4,-.3)
    local anchor=Instance.new("Attachment",head);anchor.Name="HatAttachment";anchor.CFrame=CFrame.new(0,.5,0)
    local hat0,hat1=States.hornAttachment(accessory,head,.5)
    assert(handle.Size==Vector3.new(1,1.5,2)and hat0==anchor.CFrame and (hat1.Position-Vector3.new(0,-.2,-.15)).Magnitude<.0001,"Horn dimensions and their attachment scale together, using the target head's own hat anchor")
    assert(#States.dracoColors==2 and States.dracoColors[1].id=="Black"and States.dracoColors[2].id=="Green")
    weld.Part0=nil
    local restored=assert(States.savedDracoEntry(accessory))
    assert(restored.body=="Head"and restored.handle=="Handle"and restored.c0==weld.C0 and restored.c1==weld.C1,"Recover a saved horn attachment after attributes and the external body reference were omitted")
    local wing=Instance.new("Model");wing.Name="WingV2"
    local wingRoot=Instance.new("Part",wing);wingRoot.Name="RootPart"
    local wingWeld=Instance.new("Weld",wingRoot);wingWeld.Part1=wingRoot;wingWeld.C1=CFrame.new(0,-.8,-.8)
    local savedWing=assert(States.savedDracoEntry(wing,{version=4}))
    assert(savedWing.body=="UpperTorso"and savedWing.handle=="RootPart"and savedWing.c1==wingWeld.C1 and savedWing.version==4,"Use the saved wing root rather than requiring an accessory Handle")
    wingWeld:Destroy();assert(not States.savedDracoEntry(wing),"Reject saved geometry without a recoverable attachment")
    assert(States.savedDracoEntry(wing,{body="UpperTorso",handle="RootPart",c0={CFrame.identity:GetComponents()},c1={CFrame.new(0,-.8,-.8):GetComponents()}}),"JSON attachment metadata restores captures without attributes or welds")
    assert(not States.savedDracoEntry(wing,{body="Head",handle="RootPart",c0={},c1={}}),"Reject mismatched saved attachment metadata")
    wing:Destroy();character:Destroy()
    local colored=Instance.new("Model");local plate=Instance.new("MeshPart",colored);plate.Name="Cube.007"
    local surface=Instance.new("SurfaceAppearance",plate)
    States.colorDraco(colored,{["Cube.007"]={Properties={Color=Color3.fromRGB(163,162,165)},Children={SurfaceAppearance={Properties={Color=Color3.fromRGB(234,205,90)}}}}})
    assert(plate.Color~=surface.Color and surface.Color==Color3.fromRGB(234,205,90),"Restore the gold surface tint rather than recoloring the gray base mesh")
    colored:Destroy()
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
        local key=Instance.new("TextLabel",template);key.Name="HotkeyLabel";key.Text="2"
        local shadow=Instance.new("TextLabel",key);shadow.Name="TextLabel";shadow.Text="2"
        local player=assert(game.Players.LocalPlayer,"Run in a client playtest")
        local pg=player:FindFirstChildOfClass("PlayerGui")
        local main=Instance.new("Frame",pg);main.Name="Main"
        local hud=Instance.new("Frame",main);hud.Name="BottomHUDList"
        local bar=Instance.new("Frame",hud);bar.Name="UniversalContextButtons"
        local backpack=player:FindFirstChildOfClass("Backpack")
        local data=Instance.new("Folder",player);data.Name="Data"
        local race=Instance.new("StringValue",data);race.Name="Race";race.Value="Fishman"
        local native=Instance.new("Frame",bar);native.Name="BoundActionKen"
        local dodge=Instance.new("Frame",bar);dodge.Name="BoundActionDodge";dodge.Visible=true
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
            assert(controller.added.J.HotkeyLabel.Text=="J"and controller.added.J.HotkeyLabel.TextLabel.Text=="J","Both desktop key labels must replace the mobile template's slot number")
            task.wait(.55);assert(not dodge.Visible,"Only T/J/E/R are shown; the Q context entry is hidden")
            local aura=player.Character:FindFirstChild("HasBuso")
            if not aura then
                assert(controller:activateControl("J")and player.Character:FindFirstChild("HasBuso"),"Added J must activate native aura visuals")
                assert(not controller:activateControl("J")and not player.Character:FindFirstChild("HasBuso"),"Added J must remove only its own aura state")
            end
            assert(controller:addStateTools()==3 and controller:addStateTools()==0,"Individually place or reuse the three native numbered states")
            assert(controller.stateSlots[6]==tool and #controller.tools==2,"Reuse a real ability without cloning it")
            assert(controller.stateSlots[5]:GetAttribute("ItemId")==1237 and controller.stateSlots[7]:GetAttribute("ItemId")==1158,
                "Native IDs are required for state Tools to appear in the real hotbar")
            controller:selectRace("Human")
            assert(race.Value=="Fishman"and controller:currentRace().name=="Human"and controller.stateSlots[6].Name=="Last Resort","Preview changes the selected ability without rewriting the genuine race")
            assert(tool.Parent==controller.stateStash,"Keep a different genuine race ability safely stashed during preview")
            local oldRace=Instance.new("Accessory",player.Character);oldRace.Name="FishmanAccessory"
            local fin=Instance.new("Part",oldRace);fin.Name="Handle"
            controller:restoreRace(true);controller:selectRace("Human")
            assert(oldRace:GetAttribute("BloxCatalogVisualHidden")==true and fin.LocalTransparencyModifier==1,"A selected race suppresses the old race for both native and applied-body rendering")
            controller:restoreRace(true)
            assert(oldRace:GetAttribute("BloxCatalogVisualHidden")==nil and fin.LocalTransparencyModifier==0,"Restore the real race after preview")
            oldRace:Destroy()
            controller:selectRace("Human")
            local lateWing=Instance.new("Model",player.Character.Head);lateWing.Name="WingV2"
            local lateRoot=Instance.new("Part",lateWing);lateRoot.Name="RootPart"
            local deadline=os.clock()+1
            repeat task.wait()until lateRoot.LocalTransparencyModifier==1 or os.clock()>deadline
            assert(lateWing:GetAttribute("BloxCatalogVisualHidden")==true and lateRoot.LocalTransparencyModifier==1,"Suppress native wings created after selecting a race, including children added later")
            controller:restoreRace(true)
            assert(not lateWing.Parent,"Restore removes anatomy generated during a different race preview rather than exposing it on the native race")
            assert(not pcall(controller.setDracoColor,controller,"Red"),"Only the two requested Draco palettes are selectable")
            lateWing:Destroy()
            local tail=Instance.new("Model",player.Character);tail.Name="KitsuneTail1"
            controller:permanent("Kitsune-Kitsune");controller:clearPermanent()
            assert(tail.Parent==player.Character and not tail:GetAttribute("BloxCatalogOwned"),"A real partial Kitsune state must never become Catalog-owned or be removed")
            tail:Destroy()
            local beforeReset=detaches
            controller:reset()
            assert(detaches==beforeReset,"Clearing race/hotbar must not turn off Permanent combat preview")
            assert(race.Value=="Fishman","Restoring a race restores the native display value")
            assert(#bar:GetChildren()==2 and native.Parent==bar and dodge.Parent==bar and tool.Parent==backpack,"Cleanup removes only local additions")
        end)
        controller:close();main:Destroy();data:Destroy();tool:Destroy();controllers:Destroy();assert(ok,why)
    end
    return "Missing T/J/E/R, native order, duplicate prevention and race-state tools passed"
end
