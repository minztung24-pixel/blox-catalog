return function(Magnet,Abilities)
    local skin={id="1525",skinId="1538",baseFruitId="1516"}
    assert(Magnet.supports(skin)and not Magnet.supports({id="1516"})and not Magnet.supports(nil))
    assert(Magnet.combo(0,0)==1 and Magnet.combo(4,.2)==1 and Magnet.combo(2,2)==1)
    assert(math.abs(Magnet.floorDistance+1.576352)<.01,"Use the landed native rig pivot instead of its mesh bounding box")
    assert(Magnet.speed(Vector3.zero,Vector3.new(3,0,0),.1,Vector3.zero,0)==30,"CFrame movement drives gait even with zero physics velocity")
    assert(Magnet.gait(0,false)=="Idle"and Magnet.gait(18,false)=="Walk"and Magnet.gait(36,false)=="Run"and Magnet.gait(0,true)=="Fall")
    local player=game.Players.LocalPlayer
    local cache=Instance.new("Folder",game.ReplicatedStorage);cache.Name="BloxCatalogMagnetTemplates"
    local template=Instance.new("Model",cache);template.Name="Arcsteel"
    local rigRoot=Instance.new("Part",template);rigRoot.Name="RootPart";template.PrimaryPart=rigRoot
    Instance.new("AnimationController",template)
    local mesh=Instance.new("MeshPart",template);mesh.Transparency=1
    local preview=Magnet.new(player,function()return player.Character end)
    local visual=preview.driver:transformedVisual()
    assert(visual.PrimaryPart.Name=="RootPart","Native clip bindings require the original RootPart name")
    assert(visual:FindFirstChildWhichIsA("MeshPart").Transparency==0)
    visual:Destroy();preview:close();cache:Destroy()
    local permanent={id="1517",category="Permanent"}
    local state={items={['1517']={count=1},['1525']={count=1}}}
    local frame=Instance.new("Frame");local icon=Instance.new("ImageLabel",frame);icon.Name="Image"
    icon.Image="rbxassetid://123"
    local shown=0
    state.previewStates={clearPermanent=function()end,permanent=function(_,name,tool)
        assert(name=="Magnet-Magnet"and tool:GetAttribute("BloxCatalogSkinId")==1538)
        assert(not tool:FindFirstChild("IsGalaxy")and tool:GetAttribute("ItemId")==1515);shown+=1
    end}
    local api={data={},resolve=function()return {id=1515,name="Magnet-Magnet",tooltip="Blox Fruit",mastery=1,exp=0,
        combat={Lvl={V=300},Cooldown={Z=6.5,X=9,C=13,V=5,F=8},Cost={},Cap=400}}end,
        place=function()return true end,slot=function()return 2 end,frame=function()return frame end,close=function()end}
    local binding=Abilities.new(state,player,function()return api end)
    local ok,message=pcall(function()
        assert(binding:equip(permanent,nil,skin))
        local tool=state.items['1517'].tool
        assert(tool:GetAttribute("BloxCatalogDisplayName")=="Permanent Arcsteel Magnet"and shown==1)
        assert(binding:activeSkin(permanent)==skin and binding:skinEquipped(skin))
        assert(icon.Image==Magnet.icon.icon and icon.ImageRectOffset==Vector2.new(305,305))
        assert(not binding:equip(permanent,nil,{id="1042",skinId="1046",baseFruitId="1423"})and tool.Parent)
        state.items['1525'].count=0;assert(not binding:equip(permanent,nil,skin)and tool.Parent)
        assert(binding:removeSkin('1525')and not tool.Parent and state.items['1517'].count==1)
        assert(icon.Image=="rbxassetid://123"and not binding:activeSkin(permanent))
    end)
    binding:close(true);frame:Destroy();assert(ok,message)
    return "Arcsteel linking, native icon, stock checks, combo and cleanup passed"
end
