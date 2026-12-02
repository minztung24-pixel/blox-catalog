return function(Layout)
    for _,size in ipairs({Vector2.new(1920,1000),Vector2.new(1366,720),Vector2.new(1024,700),Vector2.new(720,900)})do
        local native={x=size.X*.3,y=100,w=size.X*.4,h=400}
        local result=Layout.measure(size,native)
        for _,rect in ipairs({result.catalog})do
            assert(rect.x>=0 and rect.y>=0 and rect.x+rect.w<=size.X+.01 and rect.y+rect.h<=size.Y+.01,"Both windows stay on screen")
        end
        local a,b=result.catalog,native
        if size.X>=900 then assert(a.x+a.w<=b.x or b.x+b.w<=a.x,"Fit beside Trade when there is room")end
        assert(native.x==size.X*.3 and native.w==size.X*.4 and native.h==400,"Never resize or move the native Trade rectangle")
    end
    local normal=Layout.measure(Vector2.new(1920,1000),false)
    assert(normal.catalog.w<620 and normal.catalog.h<760,"Catalog is smaller than 12.40")
    return "Compact window sizing and non-overlapping Trade layout passed"
end
