return function(NativeItems)
    local values = {[1113] = {Quantity = 1, IsOwned = true}, [1393] = {Quantity = 3, IsOwned = true}}
    local writes, forwarded, equipped, released = 0, 0, 0, 0
    local nativeCaller, failEquip, holdEquip, equipStarted, lastUnequip, lastVariant
    local failKey, ignoreKey, coerceOnce, coerceFieldOnce, failAfterWrite
    local service = {IS_CLIENT = true, IsInitialized = true, KEYS = {
        QUANTITY = "Quantity", MASTERY = "Mastery", IS_OWNED = "IsOwned", IS_STOCKED = "IsStocked", IS_EQUIPPED = "IsEquipped", IS_FAVORITED = "IsFavorited",
    }}
    function service:GetItems(key)
        assert(self == service)
        if key then
            local rows={}
            for id,fields in pairs(values)do if fields[key]~=nil then table.insert(rows,{Key=key,ItemId=id,Value=fields[key]})end end
            return rows
        end
        return {{Key = "Quantity", ItemId = 1113, Value = 1}, {Key = "IsOwned", ItemId = 1113, Value = true}}
    end
    function service:ReadItem(key, id, uid)
        assert(self == service and typeof(key) == "string" and typeof(id) == "number" and uid == nil)
        return values[id] and values[id][key]
    end
    function service:WriteTempItem(key, id, uid, value)
        assert(self == service and typeof(key) == "string" and typeof(id) == "number" and uid == nil)
        assert(key == "Quantity" or key == "Mastery" or key == "IsFavorited" or key=="IsOwned"or key=="IsEquipped", "Unexpected temporary field")
        writes += 1
        if key == failKey then error("fixture write failed") end
        if key == ignoreKey then return false end
        if key == "Quantity" and coerceOnce then value = false; coerceOnce = false end
        if key==coerceFieldOnce then value="wrong fixture value";coerceFieldOnce=nil end
        if value == false or value == 0 then value = nil end
        values[id] = values[id] or {}; values[id][key] = value
        if failAfterWrite then failAfterWrite = false; error("fixture failure after write") end
    end
    local Future = {from = function(fn) return {future = true, value = fn()} end}
    local Result = {ok = function() return {ok = true} end, err = function(message) return {ok = false, error = message} end}
    local equipAction = {}
    local favoriteAction = {}
    local original = function() forwarded += 1; return {original = true} end
    local switchOriginal=function()return "genuine switch"end
    local remote = {invokeAction = original,invokeFruitSwitch=switchOriginal}
    local config={}
    function config.tryGet(id)
        if id==402 or id==128 or id==254 then return {Index={ItemId=id,IdType="Moveset",StorageKey=id==254 and "Dragon-Dragon"or "Control-Control"},Moveset={Type="Fruit"}}end
    end
    config.Query={selectOne=function(query)return {asNullable=function()return config.tryGet(query.Economy.PurchaseWith==399 and 254 or 402)end}end}
    local shopOriginal=function()return false,"genuine shop"end
    local shop={tryEquipFruit=shopOriginal}
    local dataFolder=Instance.new("Folder")
    local nativeFruit=Instance.new("StringValue",dataFolder);nativeFruit.Name="DevilFruit";nativeFruit.Value="Spin-Spin"
    nativeFruit:SetAttribute("DragonType","West")
    local player={FindFirstChild=function(_,name)if name=="Data"then return dataFolder end end}
    local bridge = NativeItems.new(service, remote, Future, Result, {[equipAction] = true}, function(_,unequip,variant)
        lastUnequip=unequip
        lastVariant=variant
        assert(coroutine.running()~=nativeCaller,"Local imports must run outside the native action callback thread")
        if failEquip then error("fixture Equip failed") end
        if holdEquip then equipStarted=true;while holdEquip do task.wait() end end
        equipped += 1; return true
    end,nil,favoriteAction,config,player,shop,function()released+=1 end)
    local item = {id = "1393", name = "Buddha", category = "Fruits"}
    assert(bridge:sync(item, 2, false, false) and values[1393].Quantity == 5, "Add must reach the observed native quantity field")
    local response = remote.invokeAction(equipAction, 1393)
    assert(response.original and equipped == 0 and forwarded == 1, "Stock that existed before the panel must keep the game's normal Equip path")
    assert(not remote.invokeAction({}, 1393).value.ok and forwarded == 1, "Synthetic transactions must not reach server actions")
    assert(remote.invokeAction({}, 999).original and forwarded == 2, "Unrelated IDs must keep their handler")
    assert(remote.invokeAction({}, 1393, "real-uid").original and forwarded == 3, "Networked original copies must keep their handler")
    values[1393].Quantity = 20
    assert(bridge:sync(item, 3, false, false) and values[1393].Quantity == 23, "An external update must become the new baseline")
    assert(bridge:sync(item, 3, true, true) and values[1393].Quantity == 22)
    assert(bridge:restore(item) and values[1393].Quantity == 20, "Clear must restore the observed baseline")
    local empty = {id = "1525", name = "Arcsteel Magnet", category = "Fruits"}
    assert(bridge:sync(empty, 1, false, false) and values[1525].Quantity == 1)
    assert(values[1525].Mastery==1,"Added-only physical fruit exposes the native mastery footer")
    assert(remote.invokeAction(favoriteAction,1525).value.ok and values[1525].IsFavorited==true,
        "Native star toggles the native favorite cache without a server action")
    assert(remote.invokeAction(favoriteAction,1525).value.ok and values[1525].IsFavorited==nil,
        "Toggling the star off removes its native corner marker")
    failKey="IsFavorited"
    assert(not remote.invokeAction(favoriteAction,1525).value.ok and values[1525].IsFavorited==nil,
        "Favorite write errors must return Result.err")
    failKey=nil
    assert(remote.invokeAction(favoriteAction,1525).value.ok)
    coerceFieldOnce="IsFavorited"
    assert(not remote.invokeAction(favoriteAction,1525).value.ok and values[1525].IsFavorited==true,
        "A mismatched favorite value must roll back to its prior native state")
    nativeCaller=coroutine.running()
    local localResponse = remote.invokeAction(equipAction, 1525)
    assert(localResponse.value.ok,localResponse.value.error)
    assert(localResponse.future and localResponse.value.ok and equipped == 1 and forwarded == 3, "An added-only item must use local Equip and return Future<Result>")
    assert(remote.invokeAction(equipAction,1525,nil,true).value.ok and lastUnequip==true,"Native Unequip must reach the local worker as Unequip")
    failEquip=true
    local failed=remote.invokeAction(equipAction,1525)
    assert(not failed.value.ok and failed.value.error:find("fixture Equip failed",1,true),"Queued import errors must reach the native Future<Result>")
    failEquip=nil
    assert(bridge:sync(empty, 1, true, true) and values[1525].Quantity == nil, "Equipping the final copy must accept the game's zero-to-nil normalization")
    assert(bridge:restore(empty) and values[1525].Quantity == nil)
    assert(values[1525].IsFavorited==nil,"Clear restores the original favorite state")
    assert(values[1525].Mastery==nil,"Clear restores the missing mastery baseline")
    failKey="Mastery"
    assert(not bridge:sync(empty,1,false,false)and values[1525].Quantity==nil and values[1525].Mastery==nil,"Mastery failure rolls back quantity too")
    failKey=nil
    assert(bridge:sync(empty,1,false,false));values[1525].Mastery=nil
    failKey="Mastery"
    assert(not bridge:sync(empty,2,false,false)and values[1525].Quantity==1,"A failed update preserves stock already added")
    failKey=nil
    assert(bridge:restore(empty))
    assert(bridge:sync(empty,1,false,false));values[1525].Mastery=27
    assert(bridge:restore(empty)and values[1525].Mastery==27,"Clear preserves a newer server mastery update")
    assert(bridge:sync(empty,1,false,false))
    assert(remote.invokeAction(favoriteAction,1525).value.ok)
    values[1525].IsFavorited="newer fixture update"
    assert(bridge:restore(empty)and values[1525].IsFavorited=="newer fixture update",
        "Clear must keep favorite state superseded by replication")
    local ability={id="358",name="Permanent Control",storageKey="Permanent Control-Control",category="Permanent"}
    assert(bridge:sync(ability,1,true,true)and values[358].Quantity==1,"A permanent ability preview does not consume a physical copy")
    assert(values[402].IsOwned==true,"Permanent ownership reaches the native moveset used by Fruit Shop")
    assert(not bridge:ownsPermanent(ability),"Local ownership is not genuine ownership")
    coerceFieldOnce="IsOwned"
    assert(not bridge:sync(ability,2,false,false)and values[402].IsOwned==true and values[358].Quantity==1,
        "A corrupted ownership write restores ownership and the previous quantity")
    local switched=remote.invokeFruitSwitch("Permanent Control-Control")
    assert(switched.future and switched.value=="Control-Control","Native shop Equip must stay on the local worker")
    assert(remote.invokeFruitSwitch("Permanent Genuine-Genuine")=="genuine switch","Unrelated permanent selection keeps its native path")
    assert(shop.tryEquipFruit("Control-Control"),"Native Fruit Shop Equip uses its actual StateUtil entry point")
    local changed,message=shop.tryEquipFruit("Control-Control","East")
    assert(not changed and message:find("variant",1,true),"Unsupported variant cannot fall through to a real server switch")
    assert(not shop.tryEquipFruit("Genuine-Genuine"),"Unrelated native Shop choices keep their original entry point")
    local dragon={id="399",name="Permanent Dragon",storageKey="Permanent Dragon-Dragon",category="Permanent"}
    assert(bridge:sync(dragon,1,false,false))
    assert(shop.tryEquipFruit("Dragon-Dragon","East")and lastVariant=="East","Dragon Swap forwards the native variant to the local worker")
    assert(shop.tryEquipFruit("Dragon-Dragon","West")and lastVariant=="West")
    assert(not shop.tryEquipFruit("Dragon-Dragon","Unknown"),"Reject unsupported variant names")
    assert(bridge:equipPreview(dragon,{id=254,name="Dragon-Dragon",tooltip="Blox Fruit",dragonType="East"}))
    assert(nativeFruit.Value=="Dragon-Dragon"and nativeFruit:GetAttribute("DragonType")=="East",
        "The native Fruit Shop reads DevilFruit's DragonType attribute")
    assert(bridge:restore(dragon))
    assert(nativeFruit.Value=="Spin-Spin"and nativeFruit:GetAttribute("DragonType")=="West","Clearing restores fruit and DragonType")
    values[128]={IsEquipped=true}
    assert(bridge:equipPreview(ability,{id=402,name="Control-Control",tooltip="Blox Fruit"}))
    assert(values[402].IsEquipped==true and values[128].IsEquipped==nil,"Only the selected native fruit carries the E marker")
    assert(bridge:clearEquipped(ability)and values[128].IsEquipped==true and values[402].IsEquipped==nil)
    assert(values[402].IsOwned==true,"Unequip preserves local permanent ownership until Clear")
    assert(bridge:restore(ability))
    assert(values[402].IsOwned==nil,"Clear restores native permanent ownership")
    values[402].IsOwned=true
    local callsBefore=equipped
    local releasesBefore=released
    assert(bridge:sync(ability,3,false,false)and values[358].Quantity==3)
    assert(bridge:ownsPermanent(ability),"Unlocked Permanent is recognized without a stored-copy baseline")
    assert(remote.invokeFruitSwitch("Permanent Control-Control")=="genuine switch","Stored local copies must not replace a genuine Permanent switch")
    local realOk,realMessage=shop.tryEquipFruit("Control-Control")
    assert(not realOk and realMessage=="genuine shop","Use the original Fruit Shop for genuine ownership")
    assert(remote.invokeAction(equipAction,358).original and equipped==callsBefore,"Genuine ownership has a separate Equip path from stored copies")
    assert(released==releasesBefore+3,"Release a local fruit preview before every genuine Equip entry point")
    assert(bridge:restore(ability)and values[358].Quantity==nil and values[402].IsOwned==true,"Clear removes local stock and preserves genuine ownership")
    failKey = "Quantity"
    assert(not bridge:sync(item, 1, false, false) and values[1393].Quantity == 20, "A failed native write must roll back")
    failKey = nil
    ignoreKey = "Quantity"
    local rejected, message = bridge:sync(item, 1, false, false)
    assert(not rejected and message:find("Quantity", 1, true), "A failed write must identify its exact key")
    assert(bridge.lastFailure and bridge.lastFailure.itemId == 1393 and bridge.lastFailure.actualType == "number")
    ignoreKey = nil
    coerceOnce = true
    assert(not bridge:sync(item, 1, false, false) and values[1393].Quantity == 20, "A mismatched value written by the setter must be rolled back")
    failAfterWrite = true
    assert(not bridge:sync(item, 1, false, false) and values[1393].Quantity == 20, "A setter that throws after updating must also roll back")
    assert(bridge:sync(empty,1,false,false))
    holdEquip=true
    local pendingResponse
    task.spawn(function()pendingResponse=remote.invokeAction(equipAction,1525)end)
    local deadline=os.clock()+1
    while not equipStarted and os.clock()<deadline do task.wait()end
    assert(equipStarted,"Worker must accept a request before closure")
    assert(bridge:close() and remote.invokeAction == original)
    local closedWrites=writes
    assert(not bridge:sync(item,1,false,false)and writes==closedWrites,"Cancelled Eat cannot write stock after Catalog closes")
    assert(remote.invokeFruitSwitch==switchOriginal,"Close restores native fruit switching")
    assert(shop.tryEquipFruit==shopOriginal,"Close restores native Shop Equip")
    deadline=os.clock()+1
    while not pendingResponse and os.clock()<deadline do task.wait()end
    assert(pendingResponse and not pendingResponse.value.ok and pendingResponse.value.error=="Catalog closed",
        "Closing must release a native Future even while its importer is still yielding")
    holdEquip=false
    task.wait(.05)
    local bad = table.clone(service); bad.ReadItem = function() return nil end
    local before = writes
    assert(not pcall(NativeItems.new, bad, remote, Future, Result, {}, function() end) and writes == before)
    dataFolder:Destroy()
    return "NativeItems assertions passed: native quantity, Future<Result>, local Equip, action guard, external updates, rollback, restore"
end
