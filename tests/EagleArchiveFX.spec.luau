return function(FruitAnimations)
    local tool=Instance.new("Tool");tool:SetAttribute("BloxCatalogOwned",true)
    local part=Instance.new("Part",tool)
    local textures={"11995386251","94533953199958","16725595658","16725595658","114741355700935","11995386251","94533953199958","16725595658","16725595658","17737739756","17737732292","17737733481"}
    local counts={1,3,2,2,6,1,3,2,2,2,2,2}
    local emitters={}
    for _,id in ipairs(textures)do local fx=Instance.new("ParticleEmitter",part);fx.Texture="rbxassetid://"..id;table.insert(emitters,fx)end
    local signature=FruitAnimations.signature
    local ok,why=pcall(function()
        FruitAnimations.signature=function()return "different"end
        assert(not FruitAnimations.restoreEagleFX(tool,{id="1425"}),"Never apply reference data to another rig")
        FruitAnimations.signature=function()return "afe45137:77"end
        assert(not FruitAnimations.restoreEagleFX(tool,{id="1417"}),"Never change another fruit")
        emitters[1].Texture="rbxassetid://1"
        assert(not FruitAnimations.restoreEagleFX(tool,{id="1425"})and not emitters[2]:GetAttribute("EmitCount"),"Validate the entire emitter set before repairing")
        emitters[1].Texture="rbxassetid://"..textures[1]
        emitters[1]:SetAttribute("EmitCount",9)
        assert(FruitAnimations.restoreEagleFX(tool,{id="1425"}))
        assert(emitters[1]:GetAttribute("EmitCount")==9,"Keep already captured authored values")
        for i=2,#emitters do assert(emitters[i]:GetAttribute("EmitCount")==counts[i]and emitters[i]:GetAttribute("EmitDelay")==0)end
    end)
    FruitAnimations.signature=signature;tool:Destroy()
    assert(ok,why)
    return "Legacy Eagle archive FX repair, rig/texture guards and existing-value preservation passed"
end
