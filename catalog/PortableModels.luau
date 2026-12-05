local PortableDraco = require(script.Parent.PortableDraco)
local PortableGuitar = require(script.Parent.PortableGuitar)
local PortableSword = require(script.Parent.PortableSword)
local PortableModelData={draco=PortableDraco,guitar=PortableGuitar,sword=PortableSword}
local Models={}
function Models.load(key,ops)
    local xml=assert(PortableModelData[key],"Unknown bundled visual model")
    ops=ops or {write=writefile,uri=getcustomasset,objects=function(uri)return game:GetObjects(uri)end,
        getIdentity=getthreadidentity,setIdentity=setthreadidentity}
    assert(type(ops.write)=="function"and type(ops.uri)=="function","Executor cannot load bundled visual models")
    local path="blox-catalog-bundled-65-"..key..".rbxmx"
    ops.write(path,xml)
    -- Native UI callbacks use identity 2; importing a local prefab needs the executor context.
    local identity=type(ops.getIdentity)=="function"and ops.getIdentity()
    local scoped=identity and type(ops.setIdentity)=="function"
    if scoped then ops.setIdentity(8)end
    local imported,nodes=pcall(function()return ops.objects(ops.uri(path))end)
    if scoped then ops.setIdentity(identity)end
    assert(imported,nodes)
    local model=type(nodes)=="table"and #nodes==1 and nodes[1]
    local ok,message=pcall(function()
        assert(model and model:IsA("Model")and #model:GetDescendants()<=512,"Invalid bundled model")
        for _,node in ipairs(model:GetDescendants())do
            assert(not node:IsA("LuaSourceContainer")and not node:IsA("RemoteEvent")and not node:IsA("RemoteFunction"),"Executable bundled model rejected")
        end
    end)
    if not ok then for _,node in ipairs(type(nodes)=="table"and nodes or {})do node:Destroy()end;error(message)end
    if key=="draco"then
        -- The model exporter omits attributes, so retain the captured attachment frames explicitly.
        for name,entry in pairs({
            DracoAccessory={body="Head",handle="Handle",c0=CFrame.new(0,.5741292238,.00024530565),c1=CFrame.new(0,-.3532677591,-.3027987182)},
            WingV2={body="UpperTorso",handle="RootPart",c0=CFrame.identity,c1=CFrame.new(0,-.8332499862,-.8332499862)},
        })do
            local item=model:FindFirstChild(name)
            if item then
                item:SetAttribute("RaceBody",entry.body);item:SetAttribute("RaceHandle",entry.handle)
                item:SetAttribute("RaceC0",entry.c0);item:SetAttribute("RaceC1",entry.c1)
                item:SetAttribute("RaceVersion",1);item:SetAttribute("RaceScale",1)
            end
        end
    end
    return model
end
return Models
