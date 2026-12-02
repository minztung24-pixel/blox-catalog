return function(Inventory,Catalog)
    for id,name in pairs({["1418"]="Permanent Mammoth",["1041"]="Permanent Kitsune",["1042"]="Permanent Kitsune",["814"]="Permanent Tiger",["1525"]="Permanent Magnet",["1060"]="Permanent Yeti",["1047"]="Permanent Dragon (West)",["1523"]="Permanent Gravity"})do
        assert(Catalog.permanentFor(Catalog.byId[id]).name==name,"Resolve the fruit behind a physical skin: "..id)
    end
    local item=Catalog.byId["1418"]
    local permanent=Catalog.permanentFor(item)
    local character=Instance.new("Model",workspace);Instance.new("Humanoid",character)
    local tool=Instance.new("Tool",character);tool:SetAttribute("BloxCatalogOwned",true)
    local state=Inventory.new();state.items[item.id]={item=item,count=2,tool=tool,equipped=true}
    local removed,calls=0,0
    state.removeEquipment=function(id)if id==item.id then removed+=1;state.items[id].tool.Parent=nil;state.items[id].tool=nil end end
    local deny=true
    state.native={sync=function(_,actual,count,outside)return not (deny and actual==item),"stock denied"end,restore=function()return true end}
    local function activate(target)
        calls+=1;assert(target==permanent and state.items[target.id].unlockAll)
        assert(not Inventory.eat(state,item,tool,permanent,function()error("re-entry")end),"Eat is serialized")
        assert(not Inventory.add(state,permanent),"Permanent stock is locked during Eat")
        assert(not Inventory.clear(state,permanent.id),"Permanent cannot be cleared during Eat")
        local before=state.items[target.id].count
        state.allShop.added[target.id]=true
        assert(not Inventory.setAllShop(state,{},false),"All Shop cannot remove the pending Permanent")
        state.allShop.added[target.id]=nil
        state.lastClear={[target.id]={item=target,count=1}}
        assert(not Inventory.undoClear(state),"Undo cannot change a pending stock")
        assert(state.items[target.id].count==before)
        state.lastClear=nil
        return true
    end
    local ok,why=pcall(function()
        tool:SetAttribute("BloxCatalogOwned",nil)
        assert(not Inventory.eat(state,item,tool,permanent,activate),"Never consume a genuine Tool")
        tool:SetAttribute("BloxCatalogOwned",true)
        assert(not Inventory.eat(state,item,tool,permanent,activate))
        assert(state.items[item.id].count==2 and tool.Parent==character and not state.items[permanent.id]and calls==0,"Failed stock writes consume nothing")
        deny=false
        assert(not Inventory.eat(state,item,tool,permanent,function()return false,"equip denied"end))
        assert(state.items[item.id].count==2 and tool.Parent==character and not state.items[permanent.id],"Failed activation rolls back both stocks")
        assert(Inventory.eat(state,item,tool,permanent,activate))
        assert(state.items[item.id].count==1 and state.items[permanent.id].count==1 and removed==1 and calls==1)
        assert(not Inventory.eat(state,item,tool,permanent,activate),"The same held Tool cannot be eaten twice")
        local second=tool:Clone();second.Parent=character;state.items[item.id].tool=second
        assert(not Inventory.eat(state,item,second,permanent,function()return false,"equip denied"end))
        assert(state.items[permanent.id].count==1 and state.items[permanent.id].unlockAll and state.items[item.id].count==1,"Rollback keeps an existing Permanent")
        assert(Inventory.eat(state,item,second,permanent,activate))
        assert(not state.items[item.id]and state.items[permanent.id].count==2,"Eating the last fruit removes only its local stock")
        second:Destroy()
        assert(not Catalog.permanentFor({id="fake",category="Fruit Skins",isPhysicalFruit=true,name="Unknown"}),"Do not guess unknown skin relations")
    end)
    tool:Destroy();character:Destroy();assert(ok,why)
    return "Skin resolution, local consumption, stock/activation rollback and duplicate guard passed"
end
