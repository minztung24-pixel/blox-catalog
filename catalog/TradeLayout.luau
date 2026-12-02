local Layout={}
function Layout.measure(size,full,center)
    local width,height=size.X,size.Y
    local catalog={w=math.min(full and 500 or 340,width-24),h=math.min(600,height-24)}
    local result={catalog=catalog}
    center=center or Vector2.new(width/2,height/2)
    catalog.x=math.clamp(center.X-catalog.w/2,12,math.max(12,width-catalog.w-12))
    catalog.y=math.clamp(center.Y-catalog.h/2,12,math.max(12,height-catalog.h-12))
    return result
end
return Layout
