return function(Layout)
    for _,size in ipairs({Vector2.new(1920,1000),Vector2.new(1366,720),Vector2.new(720,900)})do
        local compact=Layout.measure(size,false).catalog
        local full=Layout.measure(size,true).catalog
        assert(compact.w==340 and full.w==500 and compact.h==600,"Compact is the default, independent of whether Trade is open")
        local placed=Layout.measure(size,false,Vector2.new(160,320)).catalog
        assert(placed.x>=0 and placed.y>=0 and placed.y+placed.h<=size.Y,"Keep dragged positions on screen")
        local point=Vector2.new(size.X*.6,size.Y*.5)
        local first=Layout.measure(size,false,point).catalog
        local second=Layout.measure(size,true,point).catalog
        assert(first.x+first.w/2==second.x+second.w/2 and first.y==second.y,"Switching layout keeps the dragged center when it fits")
    end
    return "Default compact mode, explicit full mode and stable dragged positions passed"
end
