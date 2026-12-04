return function(Skin,Abilities)
    local skin={id="1042",skinId="1046",baseFruitId="1423",icon="rbxassetid://73607799898606",iconRectOffset={153,457},iconRectSize={150,150}}
    assert(Skin.supports(skin)and not Skin.supports({id="1423"})and not Skin.supports(nil))
    assert(not Skin.supports({id="1042",skinId="1046",baseFruitId="1393"}))
    local player=game.Players.LocalPlayer;local backpack=player.Backpack
    local permanent={id="374",name="Permanent Kitsune",category="Permanent"}
    local real=Instance.new("Tool",backpack);real.Name="Kitsune-Kitsune";real.ToolTip="Blox Fruit";real.RequiresHandle=false
    real:SetAttribute("ItemId",221)
    local ownership,transactions,cleared,shown=0,0,0,0
    local state={items={['374']={count=1},['1042']={count=1}}}
    state.native={ownsPermanent=function()ownership+=1;return true,{Index={ItemId=221,StorageKey="Kitsune-Kitsune"}}end,
        equipRealPermanent=function()transactions+=1;error("Skin must stay local")end,
        equipPreview=function()return true end,clearEquipped=function()return true end}
    state.previewStates={clearPermanent=function()cleared+=1 end,permanent=function(_,name,tool)
        assert(name=="Kitsune-Kitsune"and tool.IsGalaxy.Value and tool.IsRedMutant.Value);shown+=1
    end}
    local combat={Lvl={Z=1,X=50,C=100,V=300,F=200},Cooldown={},Cost={},Cap=100}
    local frame=Instance.new("Frame");local icon=Instance.new("ImageLabel",frame);icon.Name="Image";icon.Image="rbxassetid://123"
    local originalImage=icon.Image
    local api={data={},resolve=function()return {id=221,name="Kitsune-Kitsune",tooltip="Blox Fruit",mastery=1,exp=0,combat=combat}end,
        slot=function()return 2 end,frame=function()return frame end,place=function(_,_,slot)assert(slot==2);return true end,close=function()end}
    local binding=Abilities.new(state,player,function()return api end)
    local ok,message=pcall(function()
        assert(binding:equip(permanent,nil,skin))
        local tool=assert(state.items['374'].tool)
        assert(tool~=real and tool:GetAttribute("BloxCatalogSkinId")==1046 and tool.Level.Value==600)
        assert(binding:skinEquipped(skin)and shown==1 and ownership==0 and transactions==0)
        assert(icon.Image=="rbxassetid://78342233451690"and icon.ImageRectOffset==Vector2.new(609,1)and icon.ImageRectSize==Vector2.new(150,150),"Use the native equipped Galaxy head sprite")
        assert(icon.Image~=skin.icon and skin.iconRectOffset[1]==153,"Keep the physical fruit sprite separate")
        assert(not frame:FindFirstChild("BloxCatalogSkinLabel")and tool:GetAttribute("BloxCatalogDisplayName")=="Permanent Galaxy Kitsune","Hotbar uses the clean native icon")
        icon.Image=originalImage;task.wait();assert(icon.Image==Skin.icon.icon,"Native refresh keeps the active skin icon")
        assert(real.Enabled and real:GetAttribute("BloxCatalogSkinId")==nil and not real:GetAttribute("BloxCatalogOwned"))
        assert(not binding:equip(permanent,nil,{id="wrong"})and tool.Parent,"A rejected skin cannot clear the active preview")
        state.items['1042'].count=0
        assert(not binding:equip(permanent,nil,skin)and tool.Parent,"Missing stock cannot apply or clear a preview")
        state.items['1042'].count=1
        assert(not binding:removeSkin('1423')and tool.Parent)
        assert(binding:removeSkin('1042')and not tool.Parent and cleared==1)
        assert(not binding:skinEquipped(skin)and state.items['374'].count==1 and state.items['1042'].count==1)
        assert(icon.Image==originalImage and not frame:FindFirstChild("BloxCatalogSkinLabel"),"Removing skin restores the original hotbar presentation")
        assert(real.Parent==backpack,"Removing the skin restores the genuine Tool")
        assert(binding:equip(permanent))
        assert(ownership==1 and transactions==0 and real.Parent==player.Character,"Base Kitsune keeps the existing genuine equip path")
    end)
    binding:close(true);real:Destroy();frame:Destroy();assert(ok,message)
    return "Galaxy linking, stock validation, local-only Tools, rollback and base Permanent isolation passed"
end
