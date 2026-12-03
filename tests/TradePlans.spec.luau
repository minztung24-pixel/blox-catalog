return function(Trade)
    local function row(id,price,rarity,count,category)
        return {id=id,item={id=id,name=id,rarity=rarity,category=category or "Fruits"},
            price=price,reducer=0,special=false,count=count or 4}
    end
    local gas=row("Gas",3200000,"Mythical")
    local dark=row("Dark",500000,"Uncommon")
    local sand=row("Sand",420000,"Uncommon")
    local skin=row("Skin",100000,"Common",4,"Fruit Skins")
    local rows={gas,dark,sand,skin,row("Quake",1000000,"Legendary")}
    local plans=Trade.plans({{gas},{}},rows,17)
    assert(#plans>0 and #plans[1].items==4 and plans[1].price==1920000,
        "Complete Gas with cheaper fruit just above the trade threshold, not an equal Mythical")
    for _,plan in ipairs(plans)do
        assert(#plan.items<=4 and plan.revision==17)
        assert(Trade.evaluate({{gas},plan.items}).valid)
        for _,item in ipairs(plan.items)do assert(item.item.category=="Fruits"and item.item.rarity=="Uncommon")end
    end
    assert(gas.count==4 and dark.count==4 and #rows==5,"Planning must not mutate inventory")
    for n=1,4 do
        local own=row("Own",n*1000,"Mythical")
        local cheap=row("Cheap",600,"Common")
        local result=Trade.plans({{own},{}},{cheap,own},1)
        assert(#result>0 and #result[1].items==n and result[1].price==600*n,"Search all completion sizes from one to four")
    end
    local own=row("Own",2000,"Mythical")
    local limited=row("Limited",600,"Common",1)
    local result=Trade.plans({{own},{}},{limited,own},1)
    assert(#result>0)
    for _,plan in ipairs(result)do
        local used=0;for _,r in ipairs(plan.items)do if r.id==limited.id then used+=1 end end
        assert(used<=1,"Respect remaining quantity")
    end
    local small=row("Small",100,"Common")
    result=Trade.plans({{row("Own",1000,"Mythical")},{small,small,small}},{row("Fill",300,"Common")},1)
    assert(#result==1 and #result[1].items==1,"Existing opponent items occupy three slots")
    assert(#Trade.plans({{gas},{gas}},rows,1)==0,"Do not suggest more payment for an already valid offer")
    assert(#Trade.plans({{},{}},rows,1)==0)
    assert(#Trade.plans({{row("Own",100000,"Mythical")},{}},{skin},1)==0,"Never suggest skins even when they alone meet the threshold")
    local product=row("Permanent",0,"Premium",4,"Permanent");product.special=true;product.reducer=1
    assert(#Trade.plans({{gas},{}},{product},1)==0,"Suggestions remain fruit-only when stored products are supported")
    assert(#Trade.plans({{gas},{dark,dark,dark,dark}},rows,1)==0)
    return "Low-rarity combinations, threshold cost, one to four slots, stock limits and no skins passed"
end
