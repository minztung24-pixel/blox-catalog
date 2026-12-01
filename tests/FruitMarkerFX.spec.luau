return function(Equipment)
    local tool=Instance.new("Tool");tool:SetAttribute("BloxCatalogOwned",true);tool:SetAttribute("ItemId",1425)
    local part=Instance.new("Part",tool)
    local burst=Instance.new("ParticleEmitter",part);burst.Enabled=false
    burst:SetAttribute("EmitCount",7);burst:SetAttribute("EmitDelay",.25)
    local ambient=Instance.new("ParticleEmitter",part);ambient.Enabled=true;ambient:SetAttribute("EmitCount",3)
    local invalid=Instance.new("ParticleEmitter",part);invalid.Enabled=false;invalid:SetAttribute("EmitCount",-1)
    local animation=Instance.new("Animation");animation.AnimationId="rbxassetid://77885466312115"
    local marker=Instance.new("BindableEvent")
    local jobs,emissions={},{}
    local held,epoch=true,1
    local track={GetMarkerReachedSignal=function(_,name)assert(name=="EXPLODE");return marker.Event end}
    local close=assert(Equipment.fruitMarkerFX(tool,animation,track,function()return held,epoch end,
        function(delay,fn)table.insert(jobs,{delay=delay,fn=fn})end,
        function(node,count)table.insert(emissions,{node=node,count=count})end))
    marker:Fire("");task.wait()
    assert(#jobs==1 and jobs[1].delay==.25,"Use only authored burst timing/count; ambient effects remain unchanged")
    jobs[1].fn();assert(#emissions==1 and emissions[1].node==burst and emissions[1].count==7)
    assert(not burst.Enabled and ambient.Enabled,"A marker emits once rather than enabling continuous FX")
    marker:Fire("");task.wait();epoch+=1
    jobs[2].fn();assert(#emissions==1,"Unequip/re-equip cancels a delayed burst from the previous hold")
    marker:Fire("");task.wait();held=false
    jobs[3].fn();assert(#emissions==1,"No backpack FX")
    close();held=true;marker:Fire("");task.wait();assert(#jobs==3,"Close disconnects marker effects")
    tool:SetAttribute("ItemId",1395)
    assert(Equipment.fruitMarkerFX(tool,animation,track,function()return true end)==nil,"Accepted unrelated fruits are untouched")
    tool:Destroy();animation:Destroy();marker:Destroy()
    return "Authored EXPLODE FX counts/delays, ambient preservation, hold cancellation, cleanup and unrelated-fruit guard passed"
end
