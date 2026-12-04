local Skin={}
-- ItemConfig 1046.Skin.EquippedAdorneeSprite; Display.Sprite is the physical fruit.
Skin.icon={icon="rbxassetid://78342233451690",iconRectOffset={609,1},iconRectSize={150,150}}
function Skin.supports(item)
    return item and item.id=="1042"and item.skinId=="1046"and item.baseFruitId=="1423"
end
function Skin.hotbar(frame,appearance)
    appearance=appearance or Skin.icon
    local icon=assert(frame:FindFirstChild("Image"),"Missing native hotbar image")
    local saved={Image=icon.Image,ImageRectOffset=icon.ImageRectOffset,ImageRectSize=icon.ImageRectSize}
    local wanted={Image=appearance.icon,ImageRectOffset=Vector2.new(table.unpack(appearance.iconRectOffset)),ImageRectSize=Vector2.new(table.unpack(appearance.iconRectSize))}
    local connections={}
    for property,value in pairs(wanted)do
        icon[property]=value
        table.insert(connections,icon:GetPropertyChangedSignal(property):Connect(function()
            if icon[property]~=value then icon[property]=value end
        end))
    end
    local closed=false
    return function()
        if closed then return end;closed=true
        for _,connection in ipairs(connections)do connection:Disconnect()end
        if icon.Parent then for property,value in pairs(saved)do icon[property]=value end end
    end
end
function Skin.new(storage)
    local fx=require(storage.FX)
    local util=require(storage.Util)
    local native=require(storage.Util.SkinVFX)
    local owner=Instance.new("Folder")
    owner.Name="BloxCatalogGalaxyPalette";owner:SetAttribute("BloxCatalogOwned",true)
    local ok,message=pcall(function()
        local palette=fx:WaitForChild("Kitsune").Red_Cutscene.VFXColor:Clone()
        palette.Name="KitsuneFruitVFXColor";palette.Parent=owner
        native.updateVFXFolder(palette,1046)
        owner.Parent=workspace.CurrentCamera
    end)
    if not ok then owner:Destroy();error(message)end
    local self={owner=owner}
    function self:recolor(model)
        util.SetParentOverrideWithColor(model,model.Parent,owner,"KitsuneFruitVFXColor",true)
        util.SyncColorsOnChange(model,owner,"KitsuneFruitVFXColor")
    end
    function self:fox()
        local model=fx:WaitForChild("RedKitsune").Kitsune:Clone()
        local ok,why=pcall(function()
            local definition=storage.Assets.SkinnedRigs.Transformations["Empyrean (Kitsune)-Empyrean (Kitsune)"]
            for name,rule in pairs(require(definition).Galaxy)do
                local part=assert(model:FindFirstChild(name),"Missing Galaxy body "..name)
                for property,value in pairs(rule.Properties)do part[property]=value end
                if rule.Children and rule.Children.SurfaceAppearance then
                    for _,node in ipairs(part:GetChildren())do if node:IsA("SurfaceAppearance")then node:Destroy()end end
                    local surface=definition.Rig[name].Galaxy:Clone();surface.Name="SurfaceAppearance";surface.Parent=part
                end
            end
        end)
        if not ok then model:Destroy();error(why)end
        model:SetAttribute("BloxCatalogSkinId",1046)
        return model
    end
    function self:payload(payload,tool)
        payload=table.clone(payload)
        if payload.player then payload.player=owner end
        if payload.Player then payload.Player=owner end
        payload.Tool=tool
        return payload
    end
    function self:untransform(effect,payload)
        -- Native Untransform derives its palette from a real Player, ignoring payload.Player.
        local world=workspace._WorldOrigin;local before={}
        for _,node in ipairs(world:GetChildren())do before[node]=true end
        effect(payload)
        for _,folder in ipairs(world:GetChildren())do if not before[folder]and folder:IsA("Folder")then
            self:recolor(folder)
            folder.DescendantAdded:Connect(function(node)
                task.defer(function()
                    if node.Parent then util.SetParentOverrideWithColor(node,node.Parent,owner,"KitsuneFruitVFXColor",true)end
                end)
            end)
        end end
    end
    function self:close()
        if self.closed then return end;self.closed=true
        -- Let already emitted native effects finish without changing anyone's live palette.
        game:GetService("Debris"):AddItem(owner,20)
    end
    return self
end
return Skin
