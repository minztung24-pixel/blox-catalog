local Layout={}
function Layout.measure(size,native)
    local width,height=size.X,size.Y
    local catalog={w=math.min(native and 340 or 500,width-24),h=math.min(600,height-24)}
    local result={catalog=catalog}
    if native then
        local left,right=native.x-24,width-native.x-native.w-24
        local available=math.max(left,right)
        catalog.w=math.min(catalog.w,math.max(200,available))
        catalog.x=right>=left and width-catalog.w-12 or 12
        catalog.y=(height-catalog.h)/2
    else
        catalog.x,catalog.y=(width-catalog.w)/2,(height-catalog.h)/2
    end
    return result
end
return Layout
