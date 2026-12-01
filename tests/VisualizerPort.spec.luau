return function(GiftMask, MotionPacks, VisualWeapons)
    local pg=Instance.new("Folder")
    local screen=Instance.new("ScreenGui",pg);screen.Name="GiftWindow"
    local window=Instance.new("Frame",screen);window.Name="Window"
    local content=Instance.new("Frame",window);content.Name="Content"
    local list=Instance.new("ScrollingFrame",content);list.Name="PlayerList"
    local navigation=Instance.new("Frame",content);navigation.Name="Navigation"
    local search=Instance.new("Frame",navigation);search.Name="SearchFrame"
    local box=Instance.new("TextBox",search);box.Name="TextBox";box.Text=""
    local store=Instance.new("TextButton",list);store.Text="Store into Inventory"
    local global=Instance.new("Frame",list);local hint=Instance.new("TextLabel",global);hint.Text="Global:"
    local row=Instance.new("Frame",list)
    local button=Instance.new("TextButton",row);button.Name="TextButton"
    local hiddenStore=Instance.new("Frame",button);hiddenStore.Name="Store";hiddenStore.Visible=false
    local hiddenLabel=Instance.new("TextLabel",hiddenStore);hiddenLabel.Text="Store into Inventory"
    local gift=Instance.new("Frame",button);gift.Name="Gift"
    local label=Instance.new("TextLabel",gift);label.Text="@Alice"
    local mask=GiftMask.new(pg,function()return {{Name="Alice",DisplayName="Alice",UserId=987}}end)
    mask:setHidden(true);assert(list.Visible and store.Visible and global.Visible and not row.Visible,"Hide only server player rows")
    box.Text="Player";mask:refresh();assert(row.Visible,"Native search results remain visible")
    box.Text="";mask:refresh();assert(not row.Visible and store.Visible)
    local late=Instance.new("Frame",list);late:SetAttribute("UserId",987);mask:refresh();assert(not late.Visible)
    mask:setHidden(false);assert(row.Visible and late.Visible)
    mask:setHidden(true);mask:close();assert(row.Visible and late.Visible and store.Visible,"Close restores rows, never hides Store or Global")
    pg:Destroy()

    local poses={"idle","walk","run","jump","fall","climb","swim"}
    local items,types={},{}
    for id,pose in ipairs(poses)do
        items[id]={Id=id,Type="Asset"}
        types[id]=Enum.AssetType[pose:sub(1,1):upper()..pose:sub(2).."Animation"].Value
    end
    local services={asset={GetBundleDetailsAsync=function(_,id)assert(id==123);return {Items=items}end},
        market={GetProductInfoAsync=function(_,id)return {AssetTypeId=types[id]}end}}
    local resolved=MotionPacks.bundle("123",function(assets,order)
        assert(#order==7 and assets.idle==1 and assets.swim==7);return {verified=true}
    end,services)
    assert(resolved.verified)
    assert(not pcall(MotionPacks.bundle,"0",function()end,services))
    table.remove(items)
    assert(not pcall(MotionPacks.bundle,"123",function()error("Must not resolve incomplete bundle")end,services))

    local player=game.Players.LocalPlayer
    local character=assert(player.Character)
    local humanoid=assert(character:FindFirstChildOfClass("Humanoid"))
    local root=Instance.new("Folder",workspace);root.Name="CodexWeaponFixture"
    local weapons=Instance.new("Folder",root);weapons.Name="Weapons"
    local source=Instance.new("Model",weapons);source.Name="DaggerRight"
    local handle=Instance.new("Part",source);handle.Name="Handle";handle.Anchored=true;source.PrimaryPart=handle
    game.CollectionService:AddTag(handle,"CodexNativeComponentFixture")
    local fruit=Instance.new("Tool");fruit.Name="Port fruit fixture";fruit.ToolTip="Fruits";fruit.Enabled=false
    fruit:SetAttribute("BloxCatalogOwned",true)
    local fruitHandle=Instance.new("Part",fruit);fruitHandle.Name="Handle";fruitHandle.CanCollide=false
    fruit.Grip=CFrame.Angles(.4,.2,.1);local grip=fruit.Grip
    fruit.Parent=player.Backpack;humanoid:EquipTool(fruit)
    local slot=Instance.new("Frame",root)
    local icon=Instance.new("ImageLabel",slot);icon.Name="Icon";icon.ImageTransparency=.35
    local api={Instance=Instance,CFrame=CFrame,Vector3=Vector3,UDim2=UDim2,Enum=Enum,Color3=Color3,
        player=player,Players=game.Players,playerGui=player.PlayerGui,ReplicatedStorage=root,Workspace=workspace,
        RunService=game.RunService,task=task,clock=os.clock,
        getHotbarFrame=function()return slot end,
        renderThumbnail=function(_,parent)return Instance.new("Frame",parent)end}
    local manager=VisualWeapons.new(api)
    local ok,why=pcall(function()
        assert(#manager:GetDefinitions()==0,"No unrelated game presets")
        manager:Scan(nil,nil,false)
        local definitions=manager:GetDefinitions()
        assert(#definitions==1 and definitions[1].name=="DaggerRight")
        local second=VisualWeapons.new(api);second:Scan(nil,nil,false)
        assert(second:GetDefinitions()[1].id==definitions[1].id,"Saved selection must survive a fresh scan")
        second:Destroy()
        Instance.new("Folder",root).Name="LaterUnrelatedResource"
        task.wait()
        assert(not manager.catalog,"Late resources invalidate scan results")
        manager.Scan=function()error("Equipping a known loaded source must not rescan the whole world")end
        manager:SetMode(definitions[1].id)
        local deadline=os.clock()+6
        while not manager.host and os.clock()<deadline do task.wait(.05)end
        assert(manager.host and manager.host~=fruit and manager.host.Parent==character,"Selection creates an independent held Tool")
        assert(fruit.Parent==player.Backpack and fruit.Grip==grip,"Weapon selection cannot repurpose or alter a Fruit")
        assert(manager.handle and manager.handle.Parent==manager.host,"Weapon has its own Handle")
        assert(icon.ImageTransparency==1 and manager.directHotbar,"Cover the previous native weapon icon")
        icon.ImageTransparency=0;task.wait()
        assert(icon.ImageTransparency==1,"Native redraw cannot overlay the old icon")
        local lateIcon=Instance.new("ImageLabel");lateIcon.Name="WeaponIcon";lateIcon.ImageTransparency=.2;lateIcon.Parent=slot
        task.wait();assert(lateIcon.ImageTransparency==1,"A rebuilt native icon must also stay hidden")
        assert(not manager.host:FindFirstChildWhichIsA("LuaSourceContainer",true))
        for _,node in ipairs(manager.prepared.model:GetDescendants())do assert(#game.CollectionService:GetTags(node)==0,"Native component tags must not run on previews")end
        assert(game.CollectionService:HasTag(handle,"CodexNativeComponentFixture"),"Keep the genuine source intact")
        manager:Disable();assert(not manager.host and fruit.Parent==player.Backpack,"Disable removes only the preview")
        assert(math.abs(icon.ImageTransparency-.35)<.001 and not manager.directHotbar,"OFF restores the native icon")
        assert(math.abs(lateIcon.ImageTransparency-.2)<.001,"OFF also restores replacement icons")
    end)
    manager:Destroy();fruit:Destroy();root:Destroy();assert(ok,why)
    return "Gift search/restore, bundle validation and independent weapon/Fruit regression passed"
end
