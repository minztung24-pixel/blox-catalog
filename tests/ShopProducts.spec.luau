return function(NativeShop,Inventory)
    local definitions={}
    local source={}
    local kinds={"Fruit","Exp Product","Fragment Product","Named Product","Stored Product","Dungeon Product"}
    for id,kind in ipairs(kinds)do
        local name="Gift fixture "..id
        definitions[id]={Index={ItemId=id,IdType="Redeemable",StorageKey=name},Display={Name=name,Sprite={Image="rbxassetid://1",ImageRectOffset=Vector2.new(10,20),ImageRectSize=Vector2.new(30,40)}}}
        source[name]={ItemId=id,subtype=kind,gift=true,IsForSale=true}
    end
    definitions[7]={Index={ItemId=7,IdType="Redeemable",StorageKey="Game Pass"},Display={Name="Game Pass",Sprite={Image="rbxassetid://2"}}}
    source.Pass={ItemId=7,productType="GamePass",gift=true}
    source.Mastery={ItemId=7,gift=false};source.OffSale={ItemId=7,gift=true,IsForSale=false}
    source.Missing={ItemId=999,gift=true}
    local products=NativeShop.giftProducts(source,{tryGet=function(id)return definitions[id]end})
    assert(not products.Mastery and not products.OffSale and not products.Missing)
    assert(products.Pass.id=="7"and products.Pass.shopGift and products.Pass.category=="Premium")
    local state=Inventory.new();assert(Inventory.setBalance(state,"1000"))
    for id=1,6 do
        local item=assert(products["Gift fixture "..id])
        assert(item.iconRectOffset[1]==10 and item.iconRectSize[2]==40)
        assert(Inventory.buyGift(state,item,"Player_123",10))
    end
    assert(Inventory.buyGift(state,products.Pass,"Player_123",10))
    assert(#state.gifts==7 and state.balance.robux==930)
    assert(not Inventory.buyGift(state,{id="8",name="Unverified",category="Premium"},"Player_123",10))
    assert(state.balance.robux==930,"Unverified products cannot consume visual balance")
    return "Native gift flags, six product groups, game pass and visual balance checks passed"
end
