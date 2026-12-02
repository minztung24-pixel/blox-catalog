local Inventory = {}
function Inventory.new()
    return {items = {}, balance = {robux = 0, applied = false, plusDiscount = false}, gifts = {},allShop={enabled=false,added={}}}
end
function Inventory.add(state, item)
    local row = state.items[item.id]
    if row and row.eating then return false,"Finish eating first" end
    local count = (row and row.count or 0) + 1
    if count > 9007199254740991 then return false, "Quantity limit reached" end
    if state.native then
        local ok, err = state.native:sync(item, count, row and row.tool and row.tool.Parent ~= nil, row and row.equipped)
        if not ok then return false, err end
    end
    if row then
        row.count += 1
    else
        state.items[item.id] = {item = item, count = 1}
    end
    return true
end
function Inventory.clear(state, id)
    for key,row in pairs(state.items)do
        if (id==nil or key==id)and row.eating then return false,"Finish eating first" end
    end
    local removed = {}
    for key, row in pairs(state.items) do
        if id == nil or key == id then
            if state.native then
                local ok, err = state.native:restore(row.item)
                if not ok then
                    if next(removed) then state.lastClear = removed end
                    return false, err
                end
            end
            removed[key] = {item = row.item, count = row.count}
            if state.removeEquipment then state.removeEquipment(key) end
            state.items[key] = nil
            if state.allShop then state.allShop.added[key]=nil end
        end
    end
    if next(removed) then state.lastClear = removed end
    if state.allShop and next(state.allShop.added)==nil then state.allShop.enabled=false end
    return true
end
function Inventory.eat(state,item,tool,permanent,activate)
    local row=state.items[item.id]
    if not row or row.eating or row.count<1 or row.tool~=tool
        or not tool or not tool:GetAttribute("BloxCatalogOwned")
        or not tool.Parent or not tool.Parent:FindFirstChildOfClass("Humanoid")
        or not tool:IsDescendantOf(workspace)or not (item.category=="Fruits"or item.isPhysicalFruit)
        or not permanent or permanent.category~="Permanent"then return false,"Hold the local fruit first"end
    row.eating=true
    local previous=state.items[permanent.id]
    local count=previous and previous.count or 0
    local unlock=previous and previous.unlockAll
    local undo=state.lastClear
    local added,message=Inventory.add(state,permanent)
    if not added then row.eating=nil;return false,message end
    local target=state.items[permanent.id]
    target.eating=true
    target.unlockAll=true
    local nextCount=row.count-1
    local synced=true
    if state.native then
        if nextCount==0 then synced,message=state.native:restore(item)
        else synced,message=state.native:sync(item,nextCount,false,false)end
    end
    local activated=false
    if synced then
        local called,success,why=pcall(activate,permanent)
        activated=called and success==true
        if not activated then message=called and why or success end
    end
    if not activated then
        target.eating=nil
        local restored,why=true,nil
        if previous then
            if state.native then restored,why=state.native:sync(permanent,count,target.tool and target.tool.Parent~=nil,target.equipped)end
            if restored then target.count=count;target.unlockAll=unlock end
        else
            restored,why=Inventory.clear(state,permanent.id);state.lastClear=undo
        end
        if synced and state.native then
            local back,errorText=state.native:sync(item,row.count,true,row.equipped)
            if not back then restored=false;why=errorText end
        end
        row.eating=nil
        return false,tostring(message or "Fruit activation failed")..(restored and ""or " / rollback: "..tostring(why))
    end
    if state.removeEquipment then state.removeEquipment(item.id)end
    target.eating=nil
    row.count=nextCount;row.eating=nil
    if nextCount==0 then state.items[item.id]=nil end
    return true
end
function Inventory.setAllShop(state,items,enabled)
    local group=state.allShop
    for id in pairs(group.added)do
        if state.items[id]and state.items[id].eating then return false,"Finish eating first"end
    end
    local undo=state.lastClear
    local function release()
        local ids={};for id in pairs(group.added)do table.insert(ids,id)end
        for _,id in ipairs(ids)do
            local row=state.items[id]
            if row and row.count>1 then
                if state.native then
                    local ok,err=state.native:sync(row.item,row.count-1,row.tool and row.tool.Parent~=nil,row.equipped)
                    if not ok then return false,err end
                end
                row.count-=1
            elseif row then
                local ok,err=Inventory.clear(state,id)
                if not ok then return false,err end
            end
            group.added[id]=nil
        end
        group.enabled=false
        return true
    end
    if not enabled then
        local ok,err=release();state.lastClear=undo;return ok,err
    end
    for _,item in ipairs(items)do
        if item.category=="Permanent"and not state.items[item.id]then
            local ok,err=Inventory.add(state,item)
            if not ok then
                local restored,why=release();state.lastClear=undo
                return false,tostring(err)..(restored and ""or " / rollback: "..tostring(why))
            end
            group.added[item.id]=true
        end
    end
    group.enabled=true
    return true
end
function Inventory.undoClear(state)
    if not state.lastClear then return false end
    for id, row in pairs(state.lastClear) do
        local current = state.items[id]
        if current and current.eating then return false,"Finish eating first"end
        if current and current.count > 9007199254740991 - row.count then return false end
    end
    for id, row in pairs(state.lastClear) do
        local current = state.items[id]
        if state.native then
            local ok, err = state.native:sync(row.item, row.count + (current and current.count or 0),
                current and current.tool and current.tool.Parent ~= nil, current and current.equipped)
            if not ok then return false, err end
        end
        if current then current.count += row.count else state.items[id] = row end
        state.lastClear[id] = nil
    end
    state.lastClear = nil
    return true
end
function Inventory.setBalance(state, text)
    if type(text)~="string" or not text:match("^%d+$") then return false end
    local value=tonumber(text)
    if not value or value>9007199254740991 then return false end
    state.balance.robux=value
    state.balance.applied=true
    return true
end
function Inventory.resetBalance(state)
    state.balance={robux=0,applied=false,plusDiscount=false}
end
function Inventory.shopPrice(state,price)
    if type(price)~="number" or price<0 or price>9007199254740991 or price%1~=0 then return nil end
    return state.balance.plusDiscount and price-math.floor(price/10) or price
end
function Inventory.gift(state, item, username)
    username = username:match("^%s*(.-)%s*$")
    if not (item.category == "Permanent" or item.category == "Premium" and item.shopGift == true)
        or #username < 3 or #username > 20 or not username:match("^[A-Za-z0-9_]+$") then return false end
    table.insert(state.gifts, 1, {id = item.id, name = item.name, recipient = username})
    if #state.gifts > 50 then table.remove(state.gifts) end
    return true
end
function Inventory.buyGift(state,item,username,price)
    if not state.balance.applied then return false,"Apply a visual balance first." end
    local cost=Inventory.shopPrice(state,price)
    if not cost then return false,"Shop price unavailable." end
    if cost>state.balance.robux then return false,"Insufficient visual Robux." end
    if not Inventory.gift(state,item,username) then return false,"Invalid gift item or recipient." end
    state.balance.robux-=cost
    state.gifts[1].cost=cost
    return true
end
return Inventory
