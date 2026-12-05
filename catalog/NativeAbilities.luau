local KitsuneSkin = require(script.Parent.KitsuneSkin)
local MagnetPreview = require(script.Parent.MagnetPreview)
local DarkBladePreview = require(script.Parent.DarkBladePreview)
local FightingGunPreview = require(script.Parent.FightingGunPreview)
local NativeAbilities={}
local hotbarFallback={ ["605"]={id=603,name="Celestial-Celestial"},["606"]={id=604,name="Oni-Oni"} }

function NativeAbilities.hotbarFallback(item)
    local definition=item.category=="Permanent"and hotbarFallback[item.id]
    if not definition then return nil end
    return {id=definition.id,name=definition.name,tooltip="Blox Fruit",mastery=1,exp=0,hotbarOnly=true}
end

function NativeAbilities.supports(item)
    return item.category=="Skills"or item.category=="Permanent"or (item.category=="Swords"or item.category=="Guns")and item.idType~="Tool"
end
function NativeAbilities.previewSkin(tool,skin)
    if tool:GetAttribute("BloxCatalogOwned")and tool:GetAttribute("BloxCatalogAbility")and tool:GetAttribute("ItemId")==1250
        and tool:GetAttribute("BloxCatalogDarkBladeStage")==3 then return 1438 end
    return skin
end
local slots={Skills=1,Permanent=2,Swords=3,Guns=4}
local function realTool(player,metadata)
    for _,root in pairs({player:FindFirstChildOfClass("Backpack"),player.Character})do
        for _,tool in ipairs(root:GetChildren())do
            if tool:IsA("Tool")and not tool:GetAttribute("BloxCatalogOwned")and not tool:GetAttribute("ClientCatalogOwned")and tool.ToolTip==metadata.tooltip
                and (tool:GetAttribute("ItemId")==metadata.id or tool:GetAttribute("ItemId")==nil and tool.Name==metadata.name)then return tool end
        end
    end
end

function NativeAbilities.unlockedMastery(metadata)
    local levels=metadata.combat and metadata.combat.Lvl
    if type(levels)~="table"then return nil end
    local mastery
    for _,value in pairs(levels)do
        if type(value)=="number"and value==value and value>=1 and value<=600 and value%1==0 then mastery=math.max(mastery or 1,value)end
    end
    -- The native skill UI caps mastery at 600, separately from skill thresholds.
    return mastery and (metadata.id==1250 and mastery or 600)
end

local function connect(player)
    assert(type(hookfunction)=="function"
        and debug and type(debug.getupvalues)=="function"and type(getconnections)=="function",
        "Native ability UI needs cached modules and readable UI connections")
    local storage=game:GetService("ReplicatedStorage")
    local function cached(node)
        assert(node,"Native ability UI resource unavailable")
        local result
        local worker=task.spawn(function()result=table.pack(pcall(require,node))end)
        local deadline=os.clock()+3
        while not result and os.clock()<deadline do task.wait(.03)end
        if not result then pcall(task.cancel,worker);error("Native ability module timed out")end
        assert(result[1],result[2]);return result[2]
    end
    local config=cached(storage:FindFirstChild("ItemConfig"))
    local service=cached(storage:FindFirstChild("ItemReplicationService"))
    local skills=cached(storage:FindFirstChild("FruitSkills"))
    local imageUtil=cached(storage.Modules.Asset.ImageUtil)
    local imageTarget=assert(imageUtil.getImageForToolInstance,"Native hotbar image resolver unavailable")
    local pg=player:FindFirstChildOfClass("PlayerGui")
    local main=pg and pg:FindFirstChild("Main")
    local ui=main and main:FindFirstChild("UIController")
    local setup=cached(ui and ui:FindFirstChild("SetUpSkills"))
    local target
    for _,value in pairs(debug.getupvalues(setup))do
        if type(value)=="function"and debug.info(value,"n")=="getToolData"then
            assert(not target,"Ambiguous native skill-data function");target=value
        end
    end
    assert(target,"Native skill-data function unavailable")
    local api={data=setmetatable({},{__mode="k"})}
    local original
    original=hookfunction(target,function(gui,tool)
        if not api.closed and api.data[tool]and tool:GetAttribute("BloxCatalogAbility")then return api.data[tool]end
        return original(gui,tool)
    end)
    assert(type(original)=="function","Native skill-data hook failed")
    local imageOriginal
    local hooked,imageError=pcall(function()
        imageOriginal=hookfunction(imageTarget,function(tool,skin)
            return imageOriginal(tool,not api.closed and api.data[tool]and NativeAbilities.previewSkin(tool,skin)or skin)
        end)
    end)
    if not hooked then hookfunction(target,original);error(imageError)end
    local function rowFor(tool)
        local root=pg:FindFirstChild("Backpack")
        if not root then return nil end
        local count=0
        for _,node in ipairs(root:GetDescendants())do
            if node:IsA("GuiButton")then
                count+=1;if count>300 then break end
                for _,connection in ipairs(getconnections(node.Activated))do
                    if connection.Enabled~=false and type(connection.Function)=="function"then
                        for _,value in pairs(debug.getupvalues(connection.Function))do
                            if type(value)=="table"and type(value.Tools)=="table"and table.find(value.Tools,tool)
                                and typeof(value._Obj)=="Instance"and value._Obj:IsDescendantOf(root)
                                and type(value.Drag)=="function"and debug.info(value.Drag,"n")=="Drag"then return value end
                        end
                    end
                end
            end
        end
    end
    function api:slot(tool)
        local row=rowFor(tool);return row and row.Slot
    end
    function api:frame(tool)
        local row=rowFor(tool);return row and row._Obj
    end
    function api:place(tool,slot)
        local deadline=os.clock()+2
        repeat
            if self.closed then return false,"Native hotbar preview closed"end
            local row=rowFor(tool)
            if row then
                if row.Slot~=slot then
                    -- Native Drag's numeric branch only swaps local hotbar rows; it does not invoke actions.
                    local guiService=game:GetService("GuiService")
                    local selected=guiService.SelectedObject
                    row:Drag(nil,slot)
                    if not selected or selected.Parent then guiService.SelectedObject=selected end
                end
                return row.Slot==slot
            end
            task.wait(.03)
        until self.closed or os.clock()>=deadline
        return false,"Native hotbar row unavailable"
    end
    function api:resolve(item,variant)
        local moveset=config.tryGet(tonumber(item.id))
        if item.category=="Permanent"then
            moveset=config.Query.selectOne({Index={IdType="Moveset"},Moveset={SkillRedirect={Operation="EQ",Value=nil}},Economy={PurchaseWith=tonumber(item.id)}}):asNullable()
        end
        local fallback=NativeAbilities.hotbarFallback(item)
        if not moveset and fallback then
            local native=config.tryGet(fallback.id)
            assert(native and native.Index.IdType=="Moveset"and native.Index.StorageKey==fallback.name
                and native.Moveset.Type=="Fruit","Native fallback metadata changed: "..item.name)
            return fallback
        end
        assert(moveset and moveset.Index.IdType=="Moveset","Native moveset metadata unavailable: "..item.name)
        local definition=moveset.Moveset
        local name=moveset.Index.StorageKey
        local dragonType
        if name=="Dragon-Dragon"then
            local data=player:FindFirstChild("Data")
            local fruit=data and data:FindFirstChild("DevilFruit")
            dragonType=variant or fruit and fruit:GetAttribute("DragonType")
            assert(dragonType==nil or dragonType=="East"or dragonType=="West","Invalid native DragonType")
        end
        local weapon=item.category=="Swords"or item.category=="Guns"
        local tooltip=({Fruit="Blox Fruit",FightingStyle="Melee",Sword="Sword",Gun="Gun"})[definition.Type]
        assert(tooltip and (weapon or skills[name]and skills[name][1]),"Native skill list unavailable: "..name)
        local id=moveset.Index.ItemId
        local combat=service:ReadItem(service.KEYS.COMBAT_DATA,id,nil)
        if id==1250 or id==1238 then
            local streamed=pg:FindFirstChild("MovesetModules")
            streamed=streamed and streamed:FindFirstChild(name)
            streamed=streamed and streamed:FindFirstChild("LegacyDataAggregate")
            if not combat and streamed then combat=cached(streamed)end
            if id==1250 then combat=DarkBladePreview.combat(combat)end
        end
        combat=FightingGunPreview.combat(id,combat)
        local validCombat=type(combat)=="table"and type(combat.Lvl)=="table"and type(combat.Cooldown)=="table"
            and type(combat.Cost)=="table"and type(combat.Cap)=="number"
        assert(weapon or validCombat,"Native combat data unavailable: "..name)
        local mastery=service:ReadItem(service.KEYS.MASTERY,id,nil)or 1
        assert(type(mastery)=="number"and mastery>=1 and mastery<=600 and mastery%1==0,"Invalid native mastery")
        return {id=id,name=name,tooltip=tooltip,mastery=mastery,exp=0,combat=validCombat and combat or nil,hotbarOnly=weapon and id~=1250 and id~=1238,dragonType=dragonType}
    end
    function api:close()
        if self.closed then return end
        self.closed=true;hookfunction(target,original);hookfunction(imageTarget,imageOriginal);table.clear(self.data)
    end
    return api
end

function NativeAbilities.new(state,player,connector)
    local binding={slots={}}
    local api,stash
    function binding:hotbarFrame(tool)
        return api and api.frame and api:frame(tool)
    end
    function binding:snapshotStatePositions()
        if not api then api=(connector or connect)(player)end
        if not self.statePositions then
            self.statePositions={}
            for _,root in pairs({player:FindFirstChildOfClass("Backpack"),player.Character})do
                for _,real in ipairs(root:GetChildren())do if real:IsA("Tool")and not real:GetAttribute("BloxCatalogState")then
                    local position=api:slot(real);if position then table.insert(self.statePositions,{tool=real,slot=position})end
                end end
            end
        end
    end
    function binding:placeStateTool(tool,slot)
        assert(tool:IsA("Tool")and slot>=5 and slot<=7 and slot%1==0,"Invalid state hotbar slot")
        self:snapshotStatePositions()
        local ok,message=api:place(tool,slot);assert(ok,message)
    end
    function binding:restoreStatePositions()
        if api then for _,saved in ipairs(self.statePositions or {})do
            if saved.tool.Parent then pcall(api.place,api,saved.tool,saved.slot)end
        end end
        self.statePositions=nil
    end
    function binding:previewTool(tool,item)
        assert(tool:GetAttribute("BloxCatalogVisualWeapon"),"Only independent local weapon previews")
        if not api then api=(connector or connect)(player)end
        local metadata=api:resolve(item)
        local originals={}
        for _,root in pairs({player:FindFirstChildOfClass("Backpack"),player.Character})do
            for _,real in ipairs(root:GetChildren())do
                if real:IsA("Tool")and real~=tool and not real:GetAttribute("BloxCatalogVisualWeapon")then
                    local slot=api:slot(real);if slot then table.insert(originals,{tool=real,slot=slot})end
                end
            end
        end
        tool.Name=metadata.name;tool.ToolTip=metadata.tooltip
        tool:SetAttribute("ItemId",metadata.id);tool:SetAttribute("BloxCatalogAbility",true)
        tool:SetAttribute("Level",metadata.mastery);tool:SetAttribute("Exp",metadata.exp)
        for name,value in pairs({Level=metadata.mastery,Exp=metadata.exp})do
            local scalar=Instance.new("IntValue");scalar.Name=name;scalar.Value=value;scalar.Parent=tool
        end
        api.data[tool]=metadata.combat
        local closed=false
        local function cleanup()
            if closed then return end;closed=true
            api.data[tool]=nil;tool:Destroy()
            if not api.closed then for _,saved in ipairs(originals)do
                if saved.tool.Parent then pcall(api.place,api,saved.tool,saved.slot)end
            end end
        end
        local called,ok,message=pcall(api.place,api,tool,slots[item.category]or 3)
        if not called or not ok then cleanup();error((called and message or ok)or "Native hotbar placement failed")end
        return cleanup
    end
    function binding:removeCategory(item)
        local entry=self.slots[slots[item.category]]
        if entry then return self:remove(entry.id)end
        return false
    end
    function binding:skinEquipped(item)
        local entry=self.slots[2]
        return entry and entry.skinId==item.id or false
    end
    function binding:activeSkin(item)
        local entry=self.slots[2]
        return entry and entry.id==item.id and entry.skin
    end
    function binding:removeSkin(id)
        local entry=self.slots[2]
        if entry and entry.skinId==id then return self:remove(entry.id)end
        return false
    end
    function binding:remove(id)
        for slot,entry in pairs(self.slots)do if entry.id==id then
            if state.native and state.native.clearEquipped then
                local ok,message=state.native:clearEquipped(entry.item);assert(ok,message)
            end
            self.slots[slot]=nil
            if entry.item.category=="Permanent"and state.previewStates then state.previewStates:clearPermanent()end
            if id=="1250"and state.previewStates and state.previewStates.swordCombat then state.previewStates.swordCombat:detach()end
            local combat=state.previewStates and (id=="1240"and state.previewStates.meleeCombat or id=="1238"and state.previewStates.gunCombat)
            if combat then combat:detach()end
            if entry.hotbarCleanup then entry.hotbarCleanup()end
            api.data[entry.tool]=nil;entry.tool:Destroy()
            local row=state.items[id]
            if row and row.tool==entry.tool then row.tool=nil;row.equipped=false;row.ability=nil end
            local backpack=player:FindFirstChildOfClass("Backpack")
            for _,saved in ipairs(entry.originals)do
                if saved.tool.Parent==stash then
                    saved.tool.Parent=backpack or saved.parent
                    if saved.slot and backpack then pcall(api.place,api,saved.tool,saved.slot)end
                end
            end
            return true
        end end
        return false
    end
    function binding:equip(item,variant,skin)
        if skin then
            if not (item.id=="374"and KitsuneSkin.supports(skin)or item.id=="1517"and MagnetPreview.supports(skin))then return false,"Unsupported Permanent skin"end
            local stock=state.items[skin.id]
            if not stock or stock.count<=0 then return false,"Add the skin to the inventory first"end
        end
        local hotbarOnly,mode
        local ok,message=pcall(function()
            if not skin and item.category=="Permanent"and state.native and state.native.ownsPermanent then
                local owned,native=state.native:ownsPermanent(item)
                if owned then
                    self:removeCategory(item)
                    local tool=realTool(player,{id=native.Index.ItemId,name=native.Index.StorageKey,tooltip="Blox Fruit"})
                    if variant~=nil then
                        assert(native.Index.StorageKey=="Dragon-Dragon"and (variant=="East"or variant=="West"),"Unsupported dragon variant")
                        if tool and tool:GetAttribute("DragonType")~=variant then tool=nil end
                    end
                    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                    if tool and humanoid and humanoid.Health>0 then
                        humanoid:EquipTool(tool)
                        assert(tool.Parent==player.Character,"Existing ability Tool did not equip")
                    else
                        local equipped,why=state.native:equipRealPermanent(item,variant)
                        assert(equipped,why)
                    end
                    mode="existing"
                    return
                end
            end
            assert(NativeAbilities.supports(item),"Item is not an ability preview")
            local row=state.items[item.id]
            assert(row and row.count>0,"Add the item first")
            local character=player.Character
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            local backpack=player:FindFirstChildOfClass("Backpack")
            assert(humanoid and humanoid.Health>0 and backpack,"Wait for your character to spawn")
            if not api then api=(connector or connect)(player)end
            local metadata=api:resolve(item,variant)
            if (item.category=="Permanent"or item.id=="1250"or FightingGunPreview.supports(metadata.id)or row.unlockAll)and not metadata.hotbarOnly then
                metadata=table.clone(metadata)
                metadata.mastery=assert(NativeAbilities.unlockedMastery(metadata),"Native skill requirements unavailable")
            end
            local slot=slots[item.category]
            hotbarOnly=metadata.hotbarOnly
            local entry=self.slots[slot]
            local combat=state.previewStates and (item.id=="1250"and state.previewStates.swordCombat or item.id=="1240"and state.previewStates.meleeCombat or item.id=="1238"and state.previewStates.gunCombat)
            if entry and entry.id==item.id and entry.tool.Parent and combat and combat.tool==entry.tool
                and entry.skinId==(skin and skin.id)and (variant==nil or item.id=="1250"and entry.tool:GetAttribute("BloxCatalogDarkBladeStage")== (variant=="V3"and 3 or 1))then
                humanoid:EquipTool(entry.tool)
                assert(entry.tool.Parent==character,"Local ability Tool did not re-equip")
                row.equipped=true;return
            end
            if self.slots[slot]then self:remove(self.slots[slot].id)end
            if not skin and item.category=="Permanent"then
                local real=realTool(player,metadata)
                if real then
                    humanoid:EquipTool(real)
                    assert(real.Parent==character,"Existing ability Tool did not equip")
                    mode="existing"
                    return
                end
            end
            if not stash then stash=Instance.new("Folder");stash.Name="BloxCatalogAbilityStash";stash.Parent=player:FindFirstChildOfClass("PlayerGui")or backpack.Parent end
            local tool=Instance.new("Tool")
            tool.Name=metadata.name;tool.ToolTip=metadata.tooltip;tool.RequiresHandle=false
            tool.CanBeDropped=false;tool.Enabled=false;tool.ManualActivationOnly=true
            tool:SetAttribute("ItemId",metadata.id);tool:SetAttribute("BloxCatalogOwned",true);tool:SetAttribute("BloxCatalogAbility",true)
            if item.id=="1250"then
                assert(variant==nil or variant=="V1"or variant=="V3","Unknown Dark Blade variant")
                tool:SetAttribute("BloxCatalogDarkBladeStage",variant=="V3"and 3 or 1)
            end
            if metadata.hotbarOnly then tool:SetAttribute("BloxCatalogHotbarOnly",true)end
            if metadata.dragonType then tool:SetAttribute("DragonType",metadata.dragonType)end
            tool:SetAttribute("Level",metadata.mastery);tool:SetAttribute("Exp",metadata.exp)
            local level=Instance.new("IntValue",tool);level.Name="Level";level.Value=metadata.mastery
            local exp=Instance.new("IntValue",tool);exp.Name="Exp";exp.Value=metadata.exp
            if skin then
                tool:SetAttribute("BloxCatalogSkinId",tonumber(skin.skinId))
                tool:SetAttribute("BloxCatalogDisplayName",KitsuneSkin.supports(skin)and "Permanent Galaxy Kitsune"or "Permanent Arcsteel Magnet")
                for _,name in ipairs(KitsuneSkin.supports(skin)and {"IsGalaxy","IsRedMutant"}or {})do
                    local value=Instance.new("BoolValue",tool);value.Name=name;value.Value=true
                end
            end
            local entry={id=item.id,item=item,tool=tool,originals={},skinId=skin and skin.id,skin=skin}
            self.slots[slot]=entry;api.data[tool]=metadata.combat;row.tool=tool;row.ability=true
            for _,root in ipairs({backpack,character})do for _,real in ipairs(root:GetChildren())do
                if real:IsA("Tool")and real.ToolTip==metadata.tooltip and not real:GetAttribute("BloxCatalogOwned")then
                    table.insert(entry.originals,{tool=real,parent=real.Parent,slot=api:slot(real)})
                    real.Parent=stash
                end
            end end
            tool.Parent=backpack
            local placed,why=api:place(tool,slot)
            assert(placed,why or "Native slot placement failed")
            if skin then entry.hotbarCleanup=KitsuneSkin.hotbar(assert(api:frame(tool),"Skin hotbar unavailable"),MagnetPreview.supports(skin)and MagnetPreview.icon or KitsuneSkin.icon)end
            if item.id=="1250"and variant=="V3"then
                tool:SetAttribute("BloxCatalogDisplayName","Dark Blade V3")
            end
            humanoid:EquipTool(tool)
            assert(tool.Parent==character,"Ability preview did not equip")
            if state.native and state.native.equipPreview then
                local synced,why=state.native:equipPreview(item,metadata);assert(synced,why)
            end
            row.equipped=true
            if item.category=="Permanent"and state.previewStates then
                local rendered,why=pcall(state.previewStates.permanent,state.previewStates,metadata.name,tool,metadata.combat)
                if not rendered then tool:SetAttribute("BloxCatalogStateError",tostring(why))end
                if skin then assert(rendered,why)end
            end
            if item.id=="1250"then
                assert(state.previewStates and state.previewStates.swordCombat,"Dark Blade preview unavailable"):attach(tool,metadata.combat,entry.originals)
            end
            if FightingGunPreview.supports(metadata.id)then
                local combat=state.previewStates and (metadata.id==1240 and state.previewStates.meleeCombat or state.previewStates.gunCombat)
                assert(combat,"Combat preview unavailable"):attach(tool,metadata.combat)
            end
        end)
        if not ok then self:remove(item.id);return false,tostring(message)end
        return true,nil,mode or (hotbarOnly and "hotbar"or "ability")
    end
    function binding:close(final)
        local ids={}
        for _,entry in pairs(self.slots)do table.insert(ids,entry.id)end
        for _,id in ipairs(ids)do self:remove(id)end
        if stash and #stash:GetChildren()==0 then stash:Destroy();stash=nil end
        if final and api then api:close();api=nil end
    end
    return binding
end
return NativeAbilities
