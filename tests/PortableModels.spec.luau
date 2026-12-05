return function(Models)
    local saved
    local function visual()
        local model=Instance.new("Model");local right=Instance.new("Folder",model);right.Name="Right"
        Instance.new("Part",right).Name="Handle"
        return model
    end
    local ops={write=function(path,xml)saved={path=path,xml=xml}end,uri=function(path)return path end,objects=function()return {visual()}end}
    for _,key in ipairs({"draco","guitar","sword"})do
        local model=Models.load(key,ops)
        assert(saved.path:find(key,1,true)and saved.xml:find("<roblox",1,true),"A clean machine receives its prefab from the bundle")
        model:Destroy()
    end
    assert(not pcall(Models.load,"../unsafe",ops))
    local bad=visual();Instance.new("ModuleScript",bad)
    ops.objects=function()return {bad}end
    assert(not pcall(Models.load,"sword",ops)and not bad.Parent,"Bundled models cannot execute scripts")
    return true
end
