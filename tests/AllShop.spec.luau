return function(Inventory, NativeItems)
    local a={id="350",name="Permanent Blade",category="Permanent"}
    local b={id="372",name="Permanent Buddha",category="Permanent"}
    local physical={id="1393",name="Buddha",category="Fruits"}
    local state=Inventory.new()
    assert(Inventory.add(state,a))
    assert(Inventory.setAllShop(state,{a,b,physical},true))
    assert(state.items[a.id].count==1 and state.items[b.id].count==1 and not state.items[physical.id])
    assert(Inventory.setAllShop(state,{a,b},true)and state.items[b.id].count==1,"ON must not duplicate its batch")
    assert(Inventory.add(state,b))
    assert(Inventory.setAllShop(state,{a,b},false))
    assert(state.items[a.id].count==1 and state.items[b.id].count==1,"OFF preserves earlier items and extra manual copies")
    assert(not state.allShop.enabled and next(state.allShop.added)==nil)
    local failed=Inventory.new()
    failed.native={sync=function(_,item) return item.id~=b.id,"fixture failure"end,restore=function()return true end}
    local undo={original=true};failed.lastClear=undo
    assert(not Inventory.setAllShop(failed,{a,b},true))
    assert(next(failed.items)==nil and not failed.allShop.enabled and failed.lastClear==undo,"Failed ON rolls back only its new batch")
    local cleared=Inventory.new()
    assert(Inventory.setAllShop(cleared,{a},true))
    assert(Inventory.clear(cleared,a.id)and Inventory.add(cleared,a))
    assert(Inventory.setAllShop(cleared,{a},false)and cleared.items[a.id].count==1,"Clear then manual Add must not retain batch ownership")
    if NativeItems then
        a.storageKey="Permanent Blade-Blade"; b.storageKey="Permanent Buddha-Buddha"
        local shop=NativeItems.shopPermanents({a,b,physical},{["Blade-Blade"]={subtype="Fruit"},["Buddha-Buddha"]={subtype="Pass"}})
        assert(#shop==1 and shop[1]==a,"Only actual native Shop Fruit offerings are eligible")
    end
    return "All Shop batch, idempotence, manual copies and rollback passed"
end
