local NativeItems = {}

function NativeItems.tradeInventory(service, config, items, all)
    assert(config and type(config.tryGet)=="function", "Open Items, then Rescan first")
    local rows={}
    for _,item in pairs(items)do
        local storedProduct=item.idType=="Redeemable"and (item.category=="Permanent"or item.category=="Premium")
        if (item.idType=="PhysicalMoveset"or storedProduct)and not item.hiddenInCatalog then
            local id=tonumber(item.id)
            local native=id and config.tryGet(id)
            local price=native and native.Quality and native.Quality.MoneyPrice
            local reducer=native and native.Economy and native.Economy.TradeReducer
            local special=type(reducer)=="number"and reducer==reducer and reducer>=0 and reducer<=1
            local priced=type(price)=="number"and price==price and price>0 and price<math.huge
            local amount=all and 4 or service:ReadItem(service.KEYS.QUANTITY,id,nil)
            if native and (special or priced)and type(amount)=="number"and amount==amount
                and amount>0 and amount<math.huge and amount%1==0 then
                table.insert(rows,{id=item.id,item=item,count=amount,price=special and 0 or price,
                    special=special,reducer=special and reducer or 0})
            end
        end
    end
    table.sort(rows,function(a,b)return a.price==b.price and a.item.name<b.item.name or a.price<b.price end)
    return rows
end

function NativeItems.shopPermanents(items, products)
    local result = {}
    for _, item in ipairs(items) do
        local name = (item.storageKey or ""):gsub("^Permanent%s+", "")
        local product = products[name]
        if item.category == "Permanent" and product and product.subtype == "Fruit" then
            table.insert(result, item)
        end
    end
    return result
end

function NativeItems.new(service, remote, Future, Result, equipActions, onEquip, hook, favoriteAction, config, player, shop, onRealEquip)
    assert(service.IS_CLIENT == true and service.IsInitialized == true, "Item cache is not initialized")
    assert(typeof(service.ReadItem) == "function" and typeof(service.WriteTempItem) == "function", "Item cache API unavailable")
    assert(typeof(Future.from) == "function" and typeof(Result.ok) == "function" and typeof(Result.err) == "function", "Native action result API unavailable")
    assert(typeof(remote.invokeAction) == "function" and (hook or not table.isfrozen(remote)), "Native actions cannot be guarded")
    local verified = 0
    for _, row in ipairs(service:GetItems()) do
        if typeof(row) == "table" and (typeof(row.Value) == "number" or typeof(row.Value) == "boolean") then
            local ok, value = pcall(service.ReadItem, service, row.Key, row.ItemId, row.NetworkedUID)
            if ok and value == row.Value then verified += 1 end
            if verified >= 2 then break end
        end
    end
    assert(verified >= 2, "Native read signature could not be verified")
    local keys = assert(service.KEYS, "Native item keys unavailable")
    local quantityKey = assert(keys.QUANTITY, "Native quantity key unavailable")
    local bridge = {entries = {}}
    function bridge:tradeInventory(items, all)
        assert(not self.closed,"Catalog closed")
        return NativeItems.tradeInventory(service,config,items,all)
    end
    local pending = {}
    local function read(id,key) return service:ReadItem(key or quantityKey, id, nil) end
    local function scalar(value)
        local kind = typeof(value)
        if kind == "number" or kind == "string" or kind == "boolean" or kind == "nil" then return tostring(value):sub(1, 120) end
        return "<" .. kind .. ">"
    end
    local function write(id, value, attempt, key)
        key=key or quantityKey
        -- UserReplicationCache.Set stores zero and false as nil before notifying listeners.
        if value == 0 or value == false then value = nil end
        local returned = service:WriteTempItem(key, id, nil, value)
        local actual = read(id,key)
        if attempt then attempt.after = actual; attempt.observed = true end
        if actual ~= value then
            bridge.lastFailure = {itemId = id, key = tostring(key), expected = scalar(value), expectedType = typeof(value),
                actual = scalar(actual), actualType = typeof(actual), returnedType = typeof(returned)}
            error("Native write verification failed: " .. tostring(key) .. " / ID " .. id
                .. " / expected " .. scalar(value) .. " / actual " .. scalar(actual), 0)
        end
    end
    local function writeField(id,key,desired,before)
        local attempt={}
        local ok,message=pcall(write,id,desired,attempt,key)
        if not ok then
            if not attempt.observed then
                local readable,actual=pcall(read,id,key)
                if readable and actual==desired then attempt.after=actual;attempt.observed=true end
            end
            local restored=true
            if attempt.observed and attempt.after~=before then
                restored=pcall(function()if read(id,key)==attempt.after then write(id,before,nil,key)end end)
            end
            return false,message,not restored,attempt.after
        end
        return true
    end
    local function favorite(id,entry)
        local key=assert(keys.IS_FAVORITED,"Native favorite key unavailable")
        local before=read(id,key)
        assert(before==nil or type(before)=="boolean","Invalid native favorite state")
        if not entry.favoriteTracked or before~=entry.favoriteWritten then entry.favoriteOriginal=before end
        local desired=not before or nil
        local ok,message,pendingRestore,actual=writeField(id,key,desired,before)
        if not ok then
            if pendingRestore then entry.favoriteTracked=true;entry.favoriteWritten=actual end
            error(message,0)
        end
        entry.favoriteTracked=true;entry.favoriteWritten=desired
    end
    local function flag(entry,id,name,value)
        local key=assert(keys[name],"Native state key unavailable: "..name)
        local fields=entry.fields or {};entry.fields=fields
        local token=tostring(id)..":"..name
        local field=fields[token]or {id=id,key=key,name=name}
        local before=read(id,key)
        if not fields[token]or before~=field.written then field.original=before end
        local desired=value or nil
        local ok,message,pendingRestore,actual=writeField(id,key,desired,before)
        if not ok then
            if pendingRestore then field.written=actual;fields[token]=field end
            error(message,0)
        end
        field.written=desired;fields[token]=field
    end
    local function restoreFields(entry,only)
        for token,field in pairs(entry.fields or {})do
            if not only or field.name==only then
                if read(field.id,field.key)==field.written then write(field.id,field.original,nil,field.key)end
                entry.fields[token]=nil
            end
        end
    end
    local function permanentMoveset(item)
        if item.category~="Permanent"or not config then return nil end
        local id=tonumber(item.id)
        local native=config.Query.selectOne({Index={IdType="Moveset"},Moveset={SkillRedirect={Operation="EQ",Value=nil}},Economy={PurchaseWith=id}}):asNullable()
        if not native and (id==605 or id==606)then native=config.tryGet(id-2)end
        return native and native.Index.IdType=="Moveset"and native or nil
    end
    function bridge:ownsPermanent(item)
        local native=permanentMoveset(item)
        if not native then return false end
        local id=native.Index.ItemId
        local value=read(id,keys.IS_OWNED)
        for _,entry in pairs(self.entries)do
            local field=entry.fields and entry.fields[tostring(id)..":IS_OWNED"]
            if field and value==field.written then return field.original==true,native end
        end
        return value==true,native
    end
    function bridge:clearEquipped(item)
        local entry=self.entries[tonumber(item.id)]
        if not entry then return true end
        local ok,message=pcall(function()
            restoreFields(entry,"IS_EQUIPPED")
            local fruit=entry.fruit
            if fruit and fruit.node.Parent and fruit.node.Value==fruit.written then
                fruit.node.Value=fruit.original
                if fruit.dragonTracked and fruit.node:GetAttribute("DragonType")==fruit.dragonWritten then
                    fruit.node:SetAttribute("DragonType",fruit.dragonOriginal)
                end
            end
            entry.fruit=nil
        end)
        return ok,message
    end
    function bridge:equipPreview(item,metadata)
        local entry=assert(self.entries[tonumber(item.id)],"Add the item first")
        local kinds={ ["Blox Fruit"]="Fruit",Melee="FightingStyle",Sword="Sword",Gun="Gun",Wear="Accessory" }
        local kind=assert(kinds[metadata.tooltip],"Unknown equipment category")
        local ok,message=pcall(function()
            if config then
                for _,row in ipairs(service:GetItems(keys.IS_EQUIPPED))do
                    local native=config.tryGet(row.ItemId)
                    local nativeKind=native and (native.Index.IdType=="Accessory"and "Accessory"or native.Moveset and native.Moveset.Type)
                    if row.NetworkedUID==nil and row.Value==true and nativeKind==kind and row.ItemId~=metadata.id then
                        flag(entry,row.ItemId,"IS_EQUIPPED",false)
                    end
                end
            end
            flag(entry,metadata.id,"IS_EQUIPPED",true)
            if item.category=="Permanent"and player then
                local data=player:FindFirstChild("Data")
                local fruit=data and data:FindFirstChild("DevilFruit")
                if fruit and fruit:IsA("StringValue")then
                    if not entry.fruit or fruit.Value~=entry.fruit.written then entry.fruit={node=fruit,original=fruit.Value}end
                    entry.fruit.written=metadata.name;fruit.Value=metadata.name
                    if metadata.dragonType then
                        local saved=entry.fruit
                        if not saved.dragonTracked or fruit:GetAttribute("DragonType")~=saved.dragonWritten then
                            saved.dragonOriginal=fruit:GetAttribute("DragonType")
                        end
                        saved.dragonTracked=true;saved.dragonWritten=metadata.dragonType
                        fruit:SetAttribute("DragonType",metadata.dragonType)
                    end
                end
            end
        end)
        if not ok then self:clearEquipped(item)end
        return ok,message
    end
    function bridge:sync(item, count, outsideStock)
        if self.closed then return false,"Catalog closed"end
        self.lastFailure = nil
        local id = tonumber(item.id)
        if not id then return false, "Invalid ItemId" end
        local tracked=self.entries[id]~=nil
        local entry = self.entries[id] or {item = item}
        local attempt = {}
        local desired
        local ok, err = pcall(function()
            local current = read(id)
            if not self.entries[id] or current ~= entry.written then entry.original = current end
            local originalQuantity = entry.original or 0
            assert(typeof(originalQuantity) == "number" and originalQuantity == originalQuantity
                and originalQuantity >= 0 and originalQuantity < math.huge and originalQuantity % 1 == 0, "Invalid native quantity")
            assert(typeof(count) == "number" and count >= 0 and count < math.huge and count % 1 == 0, "Invalid local quantity")
            local consumable=item.category~="Skills"and item.category~="Permanent"
            local stock = math.max(0, count - (consumable and outsideStock and 1 or 0))
            assert(originalQuantity + stock <= 9007199254740991, "Native quantity limit reached")
            desired = originalQuantity + stock
            if desired == 0 then desired = nil end
            attempt.before = current
            attempt.started = true
            write(id, desired, attempt)
        end)
        if not ok then
            local failure = self.lastFailure
            if attempt.started and not attempt.observed then
                local readable, current = pcall(read, id)
                if readable and current == desired then attempt.after = current; attempt.observed = true end
            end
            if attempt.observed and attempt.after ~= attempt.before then
                local restored = pcall(function()
                    if read(id) == attempt.after then write(id, attempt.before) end
                end)
                if not restored then entry.written = attempt.after; self.entries[id] = entry end
            end
            self.lastFailure = failure
            return false, tostring(err)
        end
        entry.item = item; entry.written = desired
        self.entries[id] = entry
        if item.category=="Swords"or item.category=="Guns"or item.category=="Wardrobe"then
            local owned,message=pcall(flag,entry,id,"IS_OWNED",true)
            if not owned then
                local restored=pcall(function()if read(id)==desired then write(id,attempt.before)end end)
                if restored then entry.written=attempt.before end
                return false,tostring(message)
            end
        elseif item.category=="Permanent"and config then
            local owned,message=pcall(function()
                local native=permanentMoveset(item)
                if native then flag(entry,native.Index.ItemId,"IS_OWNED",true)end
            end)
            if not owned then
                local restored=pcall(function()if read(id)==desired then write(id,attempt.before)end end)
                if restored then entry.written=attempt.before end
                return false,tostring(message)
            end
        end
        if keys.MASTERY and (item.category=="Fruits"or item.isPhysicalFruit)and read(id,keys.MASTERY)==nil then
            local initialized,message=pcall(write,id,1,nil,keys.MASTERY)
            entry.masteryWritten=1
            if not initialized then
                local restored=pcall(function()
                    if read(id,keys.MASTERY)==1 then write(id,nil,nil,keys.MASTERY)end
                    if read(id)==desired then write(id,attempt.before)end
                end)
                if restored then
                    entry.written=attempt.before;entry.masteryWritten=nil
                    if not tracked then self.entries[id]=nil end
                end
                return false,tostring(message)
            end
        end
        return true
    end
    function bridge:restore(item)
        local id = tonumber(item.id)
        local entry = self.entries[id]
        if not entry then return true end
        local ok, err = pcall(function()
            local restored,message=self:clearEquipped(item);assert(restored,message)
            restoreFields(entry)
            if entry.favoriteTracked and read(id,keys.IS_FAVORITED)==entry.favoriteWritten then
                write(id,entry.favoriteOriginal,nil,keys.IS_FAVORITED)
            end
            if entry.masteryWritten and read(id,keys.MASTERY)==entry.masteryWritten then write(id,nil,nil,keys.MASTERY)end
            -- Keep a replication update that superseded this script's local value.
            if read(id) == entry.written then write(id, entry.original) end
        end)
        if not ok then return false, tostring(err) end
        self.entries[id] = nil
        return true
    end
    local target, original = remote.invokeAction, remote.invokeAction
    local function equipQueued(item,unequip,variant)
        if bridge.closed then return true,false,"Catalog closed"end
        if #pending>=16 then return true,false,"Equip queue is busy; try again"end
        local request={item=item,unequip=unequip==true,variant=variant};table.insert(pending,request)
        while not request.result and not bridge.closed do task.wait()end
        if not request.result then return true,false,"Catalog closed"end
        return table.unpack(request.result,1,request.result.n)
    end
    local handler = function(action, id, uid, equipped)
        local entry = bridge.entries[id]
        if not entry or uid ~= nil then return original(action, id, uid, equipped) end
        if equipActions[action]and bridge:ownsPermanent(entry.item)then
            if onRealEquip then onRealEquip()end
            return original(action,id,uid,equipped)
        end
        if equipActions[action] and typeof(entry.original) == "number" and entry.original > 0 then
            return original(action, id, uid, equipped)
        end
        -- RemoteUtil returns Future<Result>; synthetic actions stay entirely local.
        return Future.from(function()
            if favoriteAction~=nil and action==favoriteAction then
                if bridge.closed then return Result.err("Catalog closed")end
                local ok,message=pcall(favorite,id,entry)
                return ok and Result.ok()or Result.err(tostring(message))
            end
            if equipActions[action] then
                local called,ok,err=equipQueued(entry.item,equipped)
                if called and ok then return Result.ok() end
                return Result.err(tostring(called and err or ok))
            end
            return Result.err("Simulated item: clear local copies before using native transactions")
        end)
    end
    if hook then original = hook(target, handler); assert(typeof(original) == "function", "Action hook failed")
    else remote.invokeAction = handler end
    local switchTarget,switchOriginal,switchHandler
    local shopTarget,shopOriginal,shopHandler
    if type(remote.invokeFruitSwitch)=="function"then
        switchTarget=remote.invokeFruitSwitch;switchOriginal=switchTarget
        switchHandler=function(name,...)
            local match
            if type(name)=="string"then
                for _,entry in pairs(bridge.entries)do
                    if entry.item.category=="Permanent"and (entry.item.storageKey==name or entry.item.name==name)then
                        if match then return Future.from(function()error("Ambiguous local permanent selection")end)end
                        match=entry.item
                    end
                end
            end
            if not match or bridge:ownsPermanent(match)then
                if onRealEquip then onRealEquip()end
                return switchOriginal(name,...)
            end
            return Future.from(function()
                local called,ok,message=equipQueued(match)
                assert(called and ok,tostring(message or ok))
                local storageName=name:gsub("Permanent ","");return storageName
            end)
        end
        local installed,message=pcall(function()
            if hook then switchOriginal=hook(switchTarget,switchHandler);assert(type(switchOriginal)=="function","Fruit switch hook failed")
            else remote.invokeFruitSwitch=switchHandler end
        end)
        if not installed then
            if hook then hook(target,original)else remote.invokeAction=original end
            error(message,0)
        end
    end
    if shop and type(shop.tryEquipFruit)=="function"then
        shopTarget=shop.tryEquipFruit;shopOriginal=shopTarget
        shopHandler=function(name,variant)
            local match
            if type(name)=="string"then
                for _,entry in pairs(bridge.entries)do
                    local item=entry.item
                    if item.category=="Permanent"and ((item.storageKey or ""):gsub("^Permanent%s+","")==name
                        or item.name:gsub("^Permanent%s+","")==name)then
                        if match then return false,"Ambiguous local permanent selection"end
                        match=item
                    end
                end
            end
            if not match or bridge:ownsPermanent(match)then
                if onRealEquip then onRealEquip()end
                return shopOriginal(name,variant)
            end
            if variant~=nil and (name~="Dragon-Dragon"or variant~="East"and variant~="West")then
                return false,"Unsupported local dragon variant"
            end
            if player and player.Character and type(shop.getIfTransformed)=="function"and shop.getIfTransformed(player.Character)then
                return false,"Cannot equip a new fruit while transformed"
            end
            local called,ok,message=equipQueued(match,false,variant)
            return called and ok==true,tostring(message or (not called and ok)or "")
        end
        local installed,message=pcall(function()
            if hook then shopOriginal=hook(shopTarget,shopHandler);assert(type(shopOriginal)=="function","Shop Equip hook failed")
            else shop.tryEquipFruit=shopHandler end
        end)
        if not installed then
            if hook then hook(target,original);if switchTarget then hook(switchTarget,switchOriginal)end
            else remote.invokeAction=original;if switchTarget then remote.invokeFruitSwitch=switchOriginal end end
            error(message,0)
        end
    end
    function bridge:equipRealPermanent(item,variant)
        if self.closed then return false,"Catalog closed"end
        if not self:ownsPermanent(item)then return false,"Permanent is not genuinely owned"end
        if not shopOriginal then return false,"Open Fruit Shop once, then Rescan before equipping this Permanent."end
        if onRealEquip then onRealEquip()end
        local native=permanentMoveset(item)
        return shopOriginal(native.Index.StorageKey,variant)
    end
    function bridge:close()
        self.closed=true
        table.clear(pending)
        local items = {}
        for _, entry in pairs(self.entries) do table.insert(items, entry.item) end
        for _, item in ipairs(items) do
            local ok, err = self:restore(item)
            if not ok then return false, err end
        end
        local ok, err = pcall(function()
            if hook then hook(target, original)
            elseif remote.invokeAction == handler then remote.invokeAction = original end
            if switchTarget then
                if hook then hook(switchTarget,switchOriginal)
                elseif remote.invokeFruitSwitch==switchHandler then remote.invokeFruitSwitch=switchOriginal end
            end
            if shopTarget then
                if hook then hook(shopTarget,shopOriginal)
                elseif shop.tryEquipFruit==shopHandler then shop.tryEquipFruit=shopOriginal end
            end
        end)
        return ok, err
    end
    -- Native action hooks inherit the game callback context; import local files on the script-created worker.
    task.spawn(function()
        while not bridge.closed do
            local request=table.remove(pending,1)
            if request then request.result=table.pack(pcall(onEquip,request.item,request.unequip,request.variant)) end
            task.wait(.03)
        end
    end)
    return bridge
end

function NativeItems.connect(onEquip,onRealEquip)
    assert(typeof(getloadedmodules) == "function", "Open Items in Blox Fruits, then press Rescan")
    local loaded = {}
    for _, module in pairs(getloadedmodules()) do loaded[module] = true end
    local storage = game:GetService("ReplicatedStorage")
    local function cached(path,allowLoad)
        local module = storage
        for name in path:gmatch("[^.]+") do module = module and module:FindFirstChild(name) end
        assert(module and module:IsA("ModuleScript") and (loaded[module]or allowLoad), "Open Items, then Rescan: " .. path .. " not cached")
        local result
        local worker = task.spawn(function() result = table.pack(pcall(require, module)) end)
        local deadline = os.clock() + 3
        while not result and os.clock() < deadline do task.wait(0.03) end
        if not result then pcall(task.cancel, worker); error("Cached module timed out: " .. path) end
        assert(result[1], result[2])
        return result[2]
    end
    local service = cached("ItemReplicationService")
    local config = cached("ItemConfig")
    local remote = cached("Controllers.UI.Inventory.RemoteUtil")
    local Future, Result, enums = cached("Packages.Future"), cached("Packages.Result"), cached("PseudoEnum")
    local actions = {}
    actions[assert(enums.InventoryAction.EquipFruit)] = true
    actions[assert(enums.InventoryAction.EquipItem)] = true
    local hook = typeof(hookfunction) == "function" and hookfunction or nil
    -- This inspected module only defines UI state helpers; loading it does not invoke an action.
    local got,shop=pcall(cached,"Controllers.UI.FruitShop.StateUtil",true)
    local bridge=NativeItems.new(service, remote, Future, Result, actions, onEquip, hook,assert(enums.InventoryAction.Favorite),config,game:GetService("Players").LocalPlayer,got and shop or nil,onRealEquip)
    function bridge:shopPermanents(items)
        local library=cached("Shop")
        return NativeItems.shopPermanents(items,library.mapToLegacy(library.LIBRARY.PRODUCT.ALL))
    end
    return bridge
end

return NativeItems
