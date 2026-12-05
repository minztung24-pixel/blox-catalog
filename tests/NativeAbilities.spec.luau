return function(Abilities)
    assert(Abilities.unlockedMastery({mastery=17,combat={Lvl={}}})==nil,"Do not claim unlocked skills without native thresholds")
    assert(Abilities.unlockedMastery({mastery=17,combat={Lvl={Z=1,X=50,C=100,V=300,F=200}}})==600,"Max mastery is distinct from the last skill threshold")
    assert(Abilities.unlockedMastery({mastery=450,combat={Lvl={Z=1,V=300}}})==600,"Permanent previews use the native maximum")
    assert(not Abilities.unlockedMastery({mastery=1}),"Missing skill data cannot claim a full unlock")
    assert(Abilities.unlockedMastery({id=1250,mastery=600,combat={Lvl={Z=1,X=50}}})==50,"A stale max-mastery preview cannot force Dark Blade to MAX again")
    assert(not Abilities.supports({category="Swords",idType="Tool"}),"Admin Tools must not be advertised as native movesets")
    local root=Instance.new("Folder",workspace)
    local player=assert(game:GetService("Players").LocalPlayer,"Run the ability equip suite in a client playtest")
    local character=assert(player.Character)
    local backpack=player:FindFirstChildOfClass("Backpack")
    local state={items={}}
    local shown
    local swordAttached,swordDetached
    state.previewStates={permanent=function(_,name)shown=name end,clearPermanent=function()shown=nil end,
        swordCombat={attach=function(self,tool,metadata)self.tool=tool;swordAttached={tool=tool,metadata=metadata}end,detach=function(self)self.tool=nil;swordDetached=true end}}
    local original=Instance.new("Tool",backpack);original.Name="Real melee";original.ToolTip="Melee";original.RequiresHandle=false
    local fruit=Instance.new("Tool",backpack);fruit.Name="Real fruit";fruit.ToolTip="Blox Fruit";fruit.RequiresHandle=false
    local calls,closed={},0
    local data={Lvl={Z=1},Cost={Z=10},Cooldown={Z=5},Cap=100}
    local api={data={}}
    function api:resolve(item,variant)
        if item.id=="1250"then return {id=1250,name="Dark Blade",tooltip="Sword",mastery=1,exp=0,combat={Lvl={Z=1,X=50},Cooldown={Z=6,X=10},Cost={},Cap=600}}end
        local fallback=Abilities.hotbarFallback(item)
        if fallback then return fallback end
        if item.id=="missing"then error("Native moveset data unavailable")end
        if item.id=="399"then return {id=254,name="Dragon-Dragon",tooltip="Blox Fruit",mastery=1,exp=0,combat=data,dragonType=variant}end
        if item.category=="Swords"or item.category=="Guns"then
            return {id=tonumber(item.id),name=item.name,tooltip=item.category=="Swords"and "Sword"or "Gun",mastery=1,exp=0,hotbarOnly=true}
        end
        return {id=item.category=="Permanent"and 402 or tonumber(item.id),name=item.category=="Permanent"and "Control-Control"or item.name,
            tooltip=item.category=="Permanent"and "Blox Fruit"or "Melee",mastery=17,exp=0,combat=data}
    end
    function api:place(tool,slot)table.insert(calls,{tool=tool,slot=slot});return true end
    function api:slot(tool)return tool==original and 1 or tool==fruit and 2 or nil end
    function api:close()closed+=1 end
    local binding=Abilities.new(state,player,function()return api end)
    local stateTool=Instance.new("Tool",backpack);stateTool.Name="Awakening";stateTool:SetAttribute("BloxCatalogState",true)
    binding:snapshotStatePositions();binding:placeStateTool(stateTool,5)
    assert(calls[#calls].tool==stateTool and calls[#calls].slot==5,"State tools use native hotbar placement")
    binding:restoreStatePositions();stateTool:Destroy()
    local first={id="1184",name="Death Step",category="Skills"}
    local second={id="1144",name="Dragon Breath",category="Skills"}
    local permanent={id="358",name="Permanent Control",category="Permanent"}
    for _,item in ipairs({first,second,permanent})do state.items[item.id]={item=item,count=1}end
    local ok,err=pcall(function()
        assert(binding:equip(first))
        local proxy=assert(state.items[first.id].tool)
        assert(proxy.RequiresHandle==false and not proxy:FindFirstChild("Handle"))
        assert(not proxy.Enabled and proxy.ManualActivationOnly and not proxy:FindFirstChildWhichIsA("LuaSourceContainer",true))
        assert(proxy:GetAttribute("ItemId")==1184 and proxy.Level.Value==17 and api.data[proxy]==data)
        assert(calls[#calls].slot==1 and original.Parent~=backpack and fruit.Parent==backpack)
        assert(binding:equip(second))
        assert(not proxy.Parent and state.items[first.id].tool==nil and calls[#calls].slot==1)
        assert(binding:equip(permanent))
        assert(shown=="Control-Control","Permanent state attaches to the selected local preview")
        local fruitProxy=state.items[permanent.id].tool
        assert(fruitProxy.Name=="Control-Control"and fruitProxy:GetAttribute("ItemId")==402 and fruitProxy.ToolTip=="Blox Fruit")
        assert(fruitProxy.Level.Value==600 and fruitProxy:GetAttribute("Level")==600,"Direct Permanent Equip also uses max mastery")
        assert(calls[#calls].slot==2 and state.items[second.id].tool.Parent==backpack)
        assert(not binding:equip({id="missing",category="Skills"}),"Unsupported metadata cannot fabricate a moveset")
        assert(binding:remove(permanent.id)and fruit.Parent==backpack and not fruitProxy.Parent)
        assert(shown==nil,"Removing the local Permanent clears only its preview state")
        state.items[permanent.id].unlockAll=true;data.Lvl.V=300
        assert(binding:equip(permanent))
        local full=state.items[permanent.id].tool
        assert(full.Level.Value==600 and full:GetAttribute("Level")==600 and not full.Enabled,"Full local skill preview uses max mastery")
        assert(data.Lvl.V==300 and binding:remove(permanent.id)and fruit.Parent==backpack)
        fruit.Name="Control-Control";fruit:SetAttribute("ItemId",402)
        local equipped,_,mode=binding:equip(permanent)
        assert(equipped and mode=="existing"and fruit.Parent==character,"Reuse a matching server-owned Tool so its original skills remain usable")
        assert(fruit.Enabled and not fruit.ManualActivationOnly and not fruit:GetAttribute("BloxCatalogOwned"),"Never replace or disable the genuine skill Tool")
        assert(not state.items[permanent.id].tool,"A genuine Tool must not become simulated stock equipment")
        character.Humanoid:UnequipTools();fruit.Parent=backpack;fruit.Name="Real fruit";fruit:SetAttribute("ItemId",nil)
        for _,case in ipairs({{id="605",name="Permanent Celestial",moveset=603},{id="606",name="Permanent Oni",moveset=604}})do
            local item={id=case.id,name=case.name,category="Permanent",icon="rbxassetid://123"}
            state.items[item.id]={item=item,count=1}
            assert(binding:equip(item))
            local placeholder=state.items[item.id].tool
            assert(calls[#calls].slot==2 and placeholder:GetAttribute("ItemId")==case.moveset)
            assert(placeholder:GetAttribute("BloxCatalogHotbarOnly")and not placeholder:FindFirstChildWhichIsA("BasePart",true))
            assert(api.data[placeholder]==nil,"A hotbar placeholder must not invent combat data")
            assert(binding:remove(item.id)and fruit.Parent==backpack)
        end
        for _,case in ipairs({{id="1132",name="Pole (1st Form)",category="Swords",slot=3},{id="1133",name="Bazooka",category="Guns",slot=4}})do
            state.items[case.id]={item=case,count=1}
            assert(Abilities.supports(case)and binding:equip(case))
            assert(calls[#calls].slot==case.slot and state.items[case.id].tool:GetAttribute("ItemId")==tonumber(case.id))
            assert(state.items[case.id].tool:GetAttribute("BloxCatalogHotbarOnly"),"Missing models must remain explicit")
            assert(binding:remove(case.id))
        end
        local sword={id="1250",name="Dark Blade",category="Swords"}
        state.items[sword.id]={item=sword,count=1}
        assert(binding:equip(sword))
        assert(swordAttached.tool==state.items[sword.id].tool and swordAttached.tool.Level.Value==50 and calls[#calls].slot==3,"Dark Blade unlocks its last native skill threshold in slot 3 without forcing max mastery")
        local sameSword=state.items[sword.id].tool
        character.Humanoid:UnequipTools();assert(binding:equip(sword)and state.items[sword.id].tool==sameSword and sameSword.Parent==character,"Re-selecting a stowed preview reuses its Tool instead of rebuilding the pose and hotbar")
        assert(binding:equip(sword,"V3")and state.items[sword.id].tool:GetAttribute("BloxCatalogDarkBladeStage")==3,"V3 survives replacement of the local sword proxy")
        assert(Abilities.previewSkin(state.items[sword.id].tool,1437)==1438,"Owned V3 previews request the native Slayer skin from the game's image resolver")
        local genuine=Instance.new("Tool");genuine:SetAttribute("ItemId",1250);genuine:SetAttribute("BloxCatalogDarkBladeStage",3)
        assert(Abilities.previewSkin(genuine,1437)==1437,"Never replace the image for a genuine Tool")
        genuine:Destroy()
        assert(binding:remove(sword.id)and swordDetached,"Removing Dark Blade stops its input and visuals")
        local dragon={id="399",name="Permanent Dragon",category="Permanent"}
        state.items[dragon.id]={item=dragon,count=1}
        for _,variant in ipairs({"East","West"})do
            assert(binding:equip(dragon,variant))
            assert(state.items[dragon.id].tool:GetAttribute("DragonType")==variant and calls[#calls].slot==2,
                "The native Backpack observes the Tool's DragonType attribute")
        end
        assert(binding:remove(dragon.id))
        local preview=Instance.new("Tool",backpack)
        preview:SetAttribute("BloxCatalogVisualWeapon",true);preview:SetAttribute("BloxCatalogOwned",true)
        local cleanup=binding:previewTool(preview,{id="1132",name="Pole (1st Form)",category="Swords"})
        assert(preview:GetAttribute("ItemId")==1132 and preview.ToolTip=="Sword"and calls[#calls].slot==3)
        assert(preview.Level.Value==1 and not state.items["1132"].tool,"Appearance preview does not replace inventory equipment state")
        cleanup();cleanup();assert(not preview.Parent,"Native hotbar preview cleanup is idempotent")
        local denied=Instance.new("Tool",backpack);denied:SetAttribute("BloxCatalogVisualWeapon",true)
        local savedPlace=api.place;api.place=function()error("fixture placement failure")end
        assert(not pcall(binding.previewTool,binding,denied,{id="1132",name="Pole (1st Form)",category="Swords"}))
        assert(not denied.Parent and api.data[denied]==nil,"Failed placement rolls back the preview")
        api.place=savedPlace
        binding:close(true)
        assert(original.Parent==backpack and original.Name=="Real melee"and original.Enabled and closed==1)
        assert(not state.items[second.id].tool and state.items[second.id].count==1)
    end)
    binding:close(true);original:Destroy();fruit:Destroy();root:Destroy();assert(ok,err)
    return "Native ability slot assertions passed"
end
