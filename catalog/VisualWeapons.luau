local WeaponMotion = require(script.Parent.WeaponMotion)
local WeaponArchive = require(script.Parent.WeaponArchive)
local function renderWeaponThumbnail(api,prepared,parent,options)
    local hotbar=options and options.hotbar
    local outlined=hotbar and prepared.fallbackOutline
    local root
    local created={}
    if outlined then
        root=api.Instance.new("Frame")
        root.Name="OutlinedWeaponIcon"
        root.BackgroundTransparency=1
        root.BorderSizePixel=0
        root.ClipsDescendants=true
        root.Size=api.UDim2.fromScale(1,1)
        root.ZIndex=parent.ZIndex+1
        root.Parent=parent
    end
    local function draw(offsetX,offsetY,silhouette)
        local view=api.Instance.new("ViewportFrame")
        created[#created+1]=view
        view.Name=silhouette and "WeaponOutline" or "NativeWeaponThumbnail"
        view.BackgroundTransparency=1
        view.BorderSizePixel=0
        view.Size=api.UDim2.fromScale(1,1)
        if silhouette then view.Position=api.UDim2.fromOffset(offsetX,offsetY) end
        view.ZIndex=(root or parent).ZIndex+(silhouette and 1 or 2)
        view.Ambient=api.Color3.fromRGB(silhouette and 0 or 210,silhouette and 0 or 210,silhouette and 0 or 210)
        view.LightColor=api.Color3.fromRGB(silhouette and 0 or 255,silhouette and 0 or 255,silhouette and 0 or 255)
        local model=prepared.model:Clone()
        model.Name="ThumbnailWeapon"
        for _,item in ipairs(model:GetDescendants()) do
            if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam")
                or item:IsA("Light") or item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Sparkles") then
                item:Destroy()
            elseif silhouette then
                if item:IsA("SurfaceAppearance") or item:IsA("Decal") or item:IsA("Texture") then
                    item:Destroy()
                elseif item:IsA("BasePart") then
                    item.Color=api.Color3.fromRGB(0,0,0)
                    pcall(function() item.TextureID="" end)
                elseif item:IsA("SpecialMesh") then
                    item.TextureId=""
                end
            end
        end
        model.Parent=view
        local box,size=model:GetBoundingBox()
        local camera=api.Instance.new("Camera")
        camera.FieldOfView=32
        local radius=math.max(size.X,size.Y,size.Z,.1)/2
        local roll=hotbar and prepared.hotbarRoll or 0
        local padding=hotbar and 1.1 or 1.35
        local distance=radius/math.tan(math.rad(camera.FieldOfView/2))*padding
        local target=box.Position
        local normalization=hotbar and math.sqrt(.55*.55+.13*.13+1) or 1
        camera.CFrame=api.CFrame.lookAt(target+api.Vector3.new(distance*.55/normalization,distance*.13/normalization,distance/normalization),target)
        if roll~=0 and api.CFrame.Angles then camera.CFrame=camera.CFrame*api.CFrame.Angles(0,0,math.rad(roll)) end
        camera.Parent=view
        view.CurrentCamera=camera
        view.Parent=root or parent
        return view
    end
    local ok,result=pcall(function()
        if outlined then
            for x=-1,1 do for y=-1,1 do
                if x~=0 or y~=0 then draw(x,y,true) end
            end end
        end
        return draw(0,0,false)
    end)
    if not ok then
        if root then root:Destroy() end
        for _,view in ipairs(created) do view:Destroy() end
        error(result)
    end
    return root or result
end
local function createWeaponPickerLocal(api)
    local manager = {alive=true, generation=0, mode=nil, saved={}, characterConnections={}, cache={}, pendingToken=nil}
    local archive=WeaponArchive.new(api.archiveOps)
    local retained=archive:loadAll()
    local motion=WeaponMotion.new(api.player)
    local definitions={}
    local names,byId={},{}
    for _,definition in ipairs(definitions) do names[definition.id]=definition.name; byId[definition.id]=definition end
    function manager:GetDefinitions() return definitions end
    local function normalized(value) return tostring(value):lower():gsub("[^%w]","") end
    local function matches(value, words)
        for _,word in ipairs(words) do if value:find(word,1,true) then return true end end
        return false
    end
    local function listen(signal, callback) return signal:Connect(callback) end
    local function notify(message) if api.onStatus then api.onStatus(message) end end
    local function selection(busy)
        if api.onSelection then api.onSelection(manager.mode,busy) end
    end
    local identity = api.CFrame.new()
    local function isFood(tool) return not tool:GetAttribute("BloxCatalogVisualWeapon") end
    local function isWeapon(tool) return tool:GetAttribute("BloxCatalogVisualWeapon")==true end
    local function handleOf(tool)
        local handle = tool:FindFirstChild("Handle")
        return handle and handle:IsA("BasePart") and handle or nil
    end
    local function numericAttribute(item, name)
        local ok,value=pcall(function() return item:GetAttribute(name) end)
        return ok and type(value)=="number" and value or nil
    end
    local function isFX(item)
        return item:IsA("Trail") or item:IsA("Beam") or item:IsA("ParticleEmitter")
            or item:IsA("Light") or item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Sparkles")
    end
local function installWeaponHotbarOverlay(api,manager)
    local entries,watchers={},{}
    local pending=false
    function manager:ClearOverlay()
        if self.directHotbar then self.directHotbar:Destroy();self.directHotbar=nil end
        for _,connection in ipairs(watchers) do connection:Disconnect() end
        watchers={}; pending=false
        for _,saved in ipairs(self.directIcons or {})do
            if saved.image.Parent and saved.image.ImageTransparency==1 then saved.image.ImageTransparency=saved.transparency end
        end
        self.directIcons=nil
        for _,entry in ipairs(entries) do
            entry.view:Destroy()
            if entry.host then entry.host:Destroy() end
            pcall(function() entry.image.ImageTransparency=entry.transparency end)
            for _,saved in ipairs(entry.locks) do pcall(function() saved.item.Visible=saved.visible end) end
        end
        if self.hotbarLayer then self.hotbarLayer:Destroy(); self.hotbarLayer=nil end
        entries={}; self.overlayPrepared=nil; self.hotbarMatched=0
    end
    local function hotbar(image)
        local ancestor=image.Parent
        for _=1,7 do
            if not ancestor then break end
            local name=ancestor.Name:lower()
            if name:find("hotbar",1,true) or name:find("backpack",1,true) then return true end
            ancestor=ancestor.Parent
        end
        return false
    end
    local function isIcon(image)
        local name=image.Name:lower()
        for _,word in ipairs({"lock","shadow","background","border","glow","gradient","placeholder"}) do
            if name:find(word,1,true) then return false end
        end
        return true
    end
    local function ownerOf(image)
        local owner=image.Parent
        for _=1,5 do
            if not owner then return image.Parent end
            if owner.Name:lower():find("hotbar",1,true) then return image.Parent end
            if owner:IsA("GuiButton") or owner.Name:match("^%d+$") or owner.Name:lower():match("^slot%d+$") then return owner end
            local count=0
            for _,child in ipairs(owner:GetChildren()) do
                count+=1
                if count>40 then break end
                if child:IsA("ObjectValue") or child.Name=="ToolName" then return owner end
            end
            owner=owner.Parent
        end
        return image.Parent
    end
    local function boundToTool(owner,tool)
        local children=owner:GetDescendants()
        for index,item in ipairs(children) do
            if index>80 then break end
            if item:IsA("ObjectValue") and item.Value and item.Value:IsA("Tool") then return item.Value==tool end
        end
        if owner.Name==tool.Name then return true end
        for _,key in ipairs({"ToolName","ItemName"}) do
            local ok,value=pcall(function() return owner:GetAttribute(key) end)
            if ok and value==tool.Name then return true end
        end
        local count=0
        for _,item in ipairs(children) do
            count+=1; if count>80 then break end
            if item:IsA("ObjectValue") and item.Value==tool then return true end
            if item:IsA("TextLabel") and item.Name=="ToolName" and item.Text==tool.Name then return true end
        end
        return false
    end
    local function otherTool(owner,tool)
        for index,item in ipairs(owner:GetDescendants()) do
            if index>80 then break end
            if item:IsA("ObjectValue") and item.Value and item.Value:IsA("Tool") then return item.Value~=tool end
            if item:IsA("TextLabel") and item.Name=="ToolName" and item.Text~="" then return item.Text~=tool.Name end
        end
        return false
    end
    local function hideLocks(entry)
        if entry.owner.Name:lower():find("hotbar",1,true) or entry.owner.Name:lower():find("backpack",1,true) then return end
        for _,item in ipairs(entry.owner:GetDescendants()) do
            if (item:IsA("ImageLabel") or item:IsA("ImageButton")) and item.Name:lower():find("lock",1,true) then
                local saved=false
                for _,previous in ipairs(entry.locks) do if previous.item==item then saved=true; break end end
                if not saved then entry.locks[#entry.locks+1]={item=item,visible=item.Visible} end
                item.Visible=false
            end
        end
    end
    local function getPixelLayer(coreGui)
        if manager.hotbarLayer then return manager.hotbarLayer end
        local layer=api.Instance.new("ScreenGui")
        layer.Name="BloxCatalogWeaponHotbarLayer"; layer.ResetOnSpawn=false
        layer.IgnoreGuiInset=false; layer.DisplayOrder=10001
        if api.Enum and api.Enum.ScreenInsets then layer.ScreenInsets=api.Enum.ScreenInsets.CoreUISafeInsets end
        if api.Enum and api.Enum.ZIndexBehavior then layer.ZIndexBehavior=api.Enum.ZIndexBehavior.Sibling end
        local parent=coreGui or api.overlayRoot and api.overlayRoot.Parent or api.playerGui
        local ok,problem=pcall(function() layer.Parent=parent end)
        if not ok then layer:Destroy(); error(problem) end
        manager.hotbarLayer=layer
        return layer
    end
    function manager:HotbarDiagnostics()
        local lines={self.hotbarReport or "not selected"}
        local function rect(item)
            local position,size=item and item.AbsolutePosition,item and item.AbsoluteSize
            return position and size and string.format("(%.1f,%.1f) %.1fx%.1f",position.X,position.Y,size.X,size.Y) or "layout pending"
        end
        for _,entry in ipairs(entries) do
            lines[#lines+1]="target="..rect(entry.image).."; host="..rect(entry.host).."; view="..rect(entry.view)
        end
        return table.concat(lines," | ")
    end
    function manager:RefreshOverlay()
        if api.getHotbarFrame and self.host and self.prepared then
            local frame=api.getHotbarFrame(self.host)
            if frame then
                if self.directHotbar and self.directHotbar.Parent==frame and self.overlayPrepared==self.prepared then return end
                self:ClearOverlay()
                self.directIcons={}
                local function mask(node)
                    if (node:IsA("ImageLabel")or node:IsA("ImageButton"))and isIcon(node)then
                        if self.directHotbar and node:IsDescendantOf(self.directHotbar)then return end
                        table.insert(self.directIcons,{image=node,transparency=node.ImageTransparency})
                        node.ImageTransparency=1
                        watchers[#watchers+1]=node:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
                            if node.ImageTransparency~=1 then node.ImageTransparency=1 end
                        end)
                    end
                end
                for _,node in ipairs(frame:GetDescendants())do mask(node)end
                local view=api.renderThumbnail(self.prepared,frame,{hotbar=true})
                view.Name="BloxCatalogWeaponThumbnail";view.Position=api.UDim2.fromOffset(3,3)
                view.Size=api.UDim2.new(1,-6,1,-6);view.BackgroundTransparency=0
                view.BackgroundColor3=api.Color3.fromRGB(35,38,52)
                self.directHotbar=view;self.overlayPrepared=self.prepared;self.hotbarMatched=1
                watchers[#watchers+1]=frame.DescendantAdded:Connect(mask)
                return
            end
        end
        if not api.renderThumbnail then return end
        local prepared=self.prepared
        if not self.alive or not prepared or not (prepared.modelIcon or prepared.fixHotbar) or not self.iconTool then
            self:ClearOverlay(); return
        end
        if self.overlayPrepared~=prepared then self:ClearOverlay(); self.overlayPrepared=prepared end
        local roots={api.playerGui}
        local coreGui
        if api.getCoreGui then
            local ok,root=pcall(api.getCoreGui)
            if ok and root then coreGui=root; table.insert(roots,1,root) end
        end
        local function queue()
            if pending then return end
            pending=true
            api.task.delay(.08,function()
                pending=false
                if manager.alive and manager.overlayPrepared==prepared then manager:RefreshOverlay() end
            end)
        end
        if #watchers==0 then
            for _,root in ipairs(roots) do
                pcall(function()
                    watchers[#watchers+1]=root.DescendantAdded:Connect(function(item)
                        if item:IsA("ImageLabel") or item:IsA("ImageButton") then queue() end
                    end)
                end)
            end
        end
        local inspected,failures=0,{}
        for _,root in ipairs(roots) do
            local success,problem=pcall(function()
                local queue,head={root},1
                while head<=#queue and head<=6000 do
                    local image=queue[head]; head+=1; inspected+=1
                    if (image:IsA("ImageLabel") or image:IsA("ImageButton")) and isIcon(image) and hotbar(image) then
                        local value=image.Image
                        local owner=ownerOf(image)
                        local function knownIcon(current)
                            return current and current~="" and (current==self.originalIcon or current==prepared.icon or current==self.iconTool.TextureId)
                        end
                        local identity=boundToTool(owner,self.iconTool)
                        local original=value and value~="" and value==self.originalIcon
                        local match=not otherTool(owner,self.iconTool) and (original or identity and (image.Name=="ToolIcon" or image.Name=="Icon"))
                        local exists=false
                        for _,entry in ipairs(entries) do if entry.image==image then exists=true; if match then hideLocks(entry) end; break end end
                        if match and not exists then
                            local host,layer
                            if api.UDim2 and api.UDim2.fromOffset and image.AbsolutePosition and image.AbsoluteSize then
                                layer=getPixelLayer(coreGui)
                                host=api.Instance.new("Frame"); host.Name="WeaponHotbarThumbnailHost"
                                host.BackgroundTransparency=1; host.BorderSizePixel=0; host.ZIndex=60
                                host.ClipsDescendants=true
                                host.Parent=layer
                            end
                            local ok,view=pcall(function()
                                local parent=host or image
                                if prepared.modelIcon then return api.renderThumbnail(prepared,parent,{hotbar=true}) end
                                local icon=api.Instance.new("ImageLabel")
                                icon.Name="NativeWeaponImage"; icon.BackgroundTransparency=1; icon.BorderSizePixel=0
                                icon.Image=prepared.icon; icon.Size=api.UDim2.fromScale(1,1); icon.ZIndex=parent.ZIndex+1
                                if prepared.iconRect then
                                    icon.ImageRectOffset=prepared.iconRect.offset
                                    icon.ImageRectSize=prepared.iconRect.size
                                end
                                if api.Enum and api.Enum.ScaleType then icon.ScaleType=api.Enum.ScaleType.Fit end
                                icon.Parent=parent; return icon
                            end)
                            if ok and view then
                                local entry={image=image,view=view,host=host,owner=owner,identityOnly=not knownIcon(value),transparency=image.ImageTransparency,locks={}}
                                entries[#entries+1]=entry
                                hideLocks(entry)
                                image.ImageTransparency=1
                                local function sync()
                                    local stillWeapon=not otherTool(owner,self.iconTool) and (knownIcon(image.Image) or entry.identityOnly and boundToTool(owner,self.iconTool))
                                    local visible=stillWeapon==true
                                    local ancestor=owner
                                    for _=1,12 do
                                        if not ancestor then break end
                                        if ancestor:IsA("GuiObject") and not ancestor.Visible then visible=false end
                                        if ancestor:IsA("ScreenGui") and not ancestor.Enabled then visible=false end
                                        ancestor=ancestor.Parent
                                    end
                                    if host then
                                        local origin=layer.AbsolutePosition
                                        local x,y=origin and origin.X or 0,origin and origin.Y or 0
                                        host.Position=api.UDim2.fromOffset(image.AbsolutePosition.X-x,image.AbsolutePosition.Y-y)
                                        host.Size=api.UDim2.fromOffset(image.AbsoluteSize.X,image.AbsoluteSize.Y)
                                        host.Visible=visible and image.AbsoluteSize.X>0 and image.AbsoluteSize.Y>0
                                    else view.Visible=visible end
                                    local transparency=stillWeapon and 1 or entry.transparency
                                    if image.ImageTransparency~=transparency then image.ImageTransparency=transparency end
                                    for _,saved in ipairs(entry.locks) do
                                        if stillWeapon then saved.item.Visible=false else saved.item.Visible=saved.visible end
                                    end
                                end
                                for _,property in ipairs({"Image","ImageTransparency","AbsolutePosition","AbsoluteSize"}) do
                                    watchers[#watchers+1]=image:GetPropertyChangedSignal(property):Connect(sync)
                                end
                                if layer then watchers[#watchers+1]=layer:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync) end
                                local ancestor=owner
                                for _=1,12 do
                                    if not ancestor then break end
                                    if ancestor:IsA("GuiObject") then watchers[#watchers+1]=ancestor:GetPropertyChangedSignal("Visible"):Connect(sync)
                                    elseif ancestor:IsA("ScreenGui") then watchers[#watchers+1]=ancestor:GetPropertyChangedSignal("Enabled"):Connect(sync) end
                                    ancestor=ancestor.Parent
                                end
                                for _,child in ipairs(owner:GetDescendants()) do
                                    if child:IsA("ObjectValue") then watchers[#watchers+1]=child:GetPropertyChangedSignal("Value"):Connect(sync)
                                    elseif child:IsA("TextLabel") and child.Name=="ToolName" then watchers[#watchers+1]=child:GetPropertyChangedSignal("Text"):Connect(sync) end
                                end
                                sync()
                            else
                                if host then host:Destroy() end
                                failures[#failures+1]=tostring(view):sub(1,100)
                            end
                        end
                    end
                    for _,child in ipairs(image:GetChildren()) do queue[#queue+1]=child end
                end
            end)
            if not success then failures[#failures+1]=tostring(problem):sub(1,100) end
        end
        self.hotbarMatched=#entries
        self.hotbarReport="matched="..#entries.."; inspected="..inspected.."; errors="..table.concat(failures," | ")
    end
end

    installWeaponHotbarOverlay(api,manager)
    function manager:ClearIcon()
        self:ClearOverlay()
        if self.iconChanged then self.iconChanged:Disconnect(); self.iconChanged=nil end
        if self.iconTool then pcall(function() self.iconTool.TextureId=self.originalIcon end) end
        self.iconTool,self.originalIcon=nil,nil
    end
    local function getBackpack()
        if api.getBackpack then return api.getBackpack() end
        local ok,result=pcall(function() return api.player:FindFirstChild("Backpack") end)
        return ok and result or nil
    end
    function manager:ApplyIcon(tool)
        local icon=self.prepared and self.prepared.icon
        if not self.prepared then self:ClearIcon(); return end
        tool=tool or self.tool or self.iconTool
        if not tool then
            local bag=getBackpack()
            if bag then for _,item in ipairs(bag:GetChildren()) do
                if item:IsA("Tool") and not isFood(item) and (item.Name==self.toolName or isWeapon(item)) then tool=item; break end
            end end
        end
        if not tool then return end
        if self.iconTool~=tool then
            self:ClearIcon()
            self.iconTool,self.originalIcon=tool,tool.TextureId
            self.iconChanged=listen(tool:GetPropertyChangedSignal("TextureId"),function()
                local current=self.prepared and self.prepared.icon
                if self.alive and self.iconTool==tool and current and current~="" and not self.prepared.iconRect and tool.TextureId~=current then
                    tool.TextureId=current
                    self:RefreshOverlay()
                end
            end)
        end
        self:RefreshOverlay()
        if icon and icon~="" and not self.prepared.iconRect and tool.TextureId~=icon then tool.TextureId=icon end
        self:RefreshOverlay()
    end
    function manager:SetFX(enabled)
        if not self.prepared then return end
        for _,entry in ipairs(self.prepared.effects or {}) do
            entry.clone.Enabled=enabled and entry.enabled or false
            if not enabled and (entry.clone:IsA("Trail") or entry.clone:IsA("ParticleEmitter")) then
                pcall(function() entry.clone:Clear() end)
            end
        end
    end
    function manager:AttackFX()
        local prepared,tool=self.prepared,self.tool
        if not prepared or not tool then return end
        self.fxEpoch=(self.fxEpoch or 0)+1
        local epoch=self.fxEpoch
        for _,entry in ipairs(prepared.effects or {}) do
            local item=entry.clone
            if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
                local function fire()
                    if not self.alive or self.prepared~=prepared or self.tool~=tool or self.fxEpoch~=epoch then return end
                    if item:IsA("ParticleEmitter") then
                        local count=entry.count
                        if count then item:Emit(math.clamp(math.floor(count),0,200))
                        elseif not entry.enabled then item:Emit(math.clamp(math.floor((item.Rate or 0)*entry.duration),1,80)) end
                    end
                    if not entry.enabled then
                        item.Enabled=true
                        api.task.delay(entry.duration,function()
                            if self.alive and self.prepared==prepared and self.tool==tool and self.fxEpoch==epoch then item.Enabled=false end
                        end)
                    end
                end
                if entry.delay>0 then api.task.delay(entry.delay,function() pcall(fire) end) else pcall(fire) end
            end
        end
    end
    function manager:Attack()
        if not self.tool or self.tool.Parent~=api.player.Character then return end
        local played,reason=motion:attack()
        if played then self:AttackFX()
        elseif reason~="busy"then notify("Chưa có clip chém gốc cho mẫu vũ khí này")end
    end
    local function hide(item)
        if manager.saved[item] then return end
        if item:IsA("BasePart") then
            manager.saved[item] = {"LocalTransparencyModifier",item.LocalTransparencyModifier}
            item.LocalTransparencyModifier = 1
        elseif item:IsA("Trail") or item:IsA("Beam") or item:IsA("ParticleEmitter")
            or item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Sparkles") then
            manager.saved[item] = {"Enabled",item.Enabled}; item.Enabled=false
        end
    end
    function manager:Unmount()
        motion:close()
        self.fxEpoch=(self.fxEpoch or 0)+1
        if self.attack then self.attack:Disconnect(); self.attack=nil end
        self:SetFX(false)
        if self.render then self.render:Disconnect(); self.render=nil end
        if self.toolAdded then self.toolAdded:Disconnect(); self.toolAdded=nil end
        for item,entry in pairs(self.saved) do pcall(function() item[entry[1]]=entry[2] end) end
        self.saved={}
        if self.prepared then self.prepared.model.Parent=nil end
        self.tool,self.handle=nil,nil
        self.handBody,self.handLocalPivot=nil,nil
    end
    function manager:Step()
        local character = api.player.Character
        if not self.tool or self.tool.Parent ~= character or not self.handle or self.handle.Parent ~= self.tool then
            self:Unmount(); return
        end
        local camera = api.Workspace.CurrentCamera
        if not camera then self:Unmount(); return end
        local prepared = self.prepared
        if prepared.model.Parent ~= camera then prepared.model.Parent=camera end
        local originalPivot = self.handle.CFrame * (self.tool.Grip or identity)
        local pivot = originalPivot
        if api.getVisualHandOffset then
            local offset,scale,shownGrip,realGrip=api.getVisualHandOffset(character)
            if shownGrip and realGrip then
                -- Preserve the tool's full hand-relative frame. A position-only
                -- offset leaves weapons behind small or rotated 3D avatars.
                local relative=realGrip:ToObjectSpace(originalPivot)
                if scale and scale<.85 then
                    relative=api.CFrame.new(relative.Position*scale)*relative.Rotation
                end
                pivot=shownGrip*relative
            elseif offset then
                pivot=pivot+offset
            end
        end
        for _,entry in ipairs(prepared.parts) do entry.part.CFrame=pivot*entry.offset end
        for item,entry in pairs(self.saved) do
            if item.Parent then
                local hidden=entry[1]=="LocalTransparencyModifier" and 1 or false
                if item[entry[1]]~=hidden then item[entry[1]]=hidden end
            end
        end
    end
    function manager:ReorderRender()
        if self.render then self.render:Disconnect(); self.render=nil end
        if not self.tool or not self.handle or not self.prepared then return end
        self.render=listen(api.RunService.RenderStepped,function()
            local ok,problem=pcall(function() self:Step() end)
            if not ok then self:Disable(); notify("Hiển thị vũ khí lỗi: "..tostring(problem):sub(1,45)) end
        end)
    end
    function manager:ClearHost()
        if self.hostCleanup then local cleanup=self.hostCleanup;self.hostCleanup=nil;cleanup()
        elseif self.host then self.host:Destroy()end
        self.host=nil
    end
    function manager:EnsureHost()
        local character=api.player.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local bag=getBackpack()
        assert(humanoid and bag,"Chờ nhân vật xuất hiện")
        self:ClearHost()
        local tool=api.Instance.new("Tool");tool.Name=names[self.mode]or self.prepared.sourceName;tool.RequiresHandle=true
        tool.ToolTip="Sword";tool.CanBeDropped=false
        tool:SetAttribute("BloxCatalogOwned",true);tool:SetAttribute("BloxCatalogVisualWeapon",true)
        local handle=api.Instance.new("Part");handle.Name="Handle";handle.Size=api.Vector3.new(.2,.2,.2)
        handle.Transparency=1;handle.CanCollide=false;handle.CanTouch=false;handle.CanQuery=false;handle.Massless=true;handle.Parent=tool
        tool.Grip=api.CFrame.new();self.host=tool
        tool.Parent=bag
        if api.prepareWeaponHost then self.hostCleanup=api.prepareWeaponHost(tool,names[self.mode],self.prepared.sourcePath)end
        humanoid:EquipTool(tool)
        assert(tool.Parent==character,"Không trang bị được Tool local")
    end
    function manager:MountCurrent(explicit)
        self:Unmount()
        if not self.alive or not self.prepared then return end
        local character = api.player.Character
        if not character then return end
        local equipped
        for _,item in ipairs(character:GetChildren()) do
            if item:IsA("Tool") and not isFood(item)
                and (item.Name==self.toolName or isWeapon(item) or explicit) then equipped=item; break end
        end
        if not equipped then self:ApplyIcon(); return end
        self.tool,self.toolName=equipped,equipped.Name
        motion:hold(equipped,self.prepared.animations)
        self:ApplyIcon(equipped)
        self.toolAdded=listen(equipped.DescendantAdded,function(item)
            if self.tool ~= equipped then return end
            if not self.handle then
                self:MountCurrent(false)
            else hide(item) end
        end)
        self.handle=handleOf(equipped)
        if not self.handle then return end
        if not api.Workspace.CurrentCamera then return end
        self:Step()
        self:SetFX(true)
        self.attack=listen(equipped.Activated,function()self:Attack()end)
        for _,item in ipairs(equipped:GetDescendants()) do hide(item) end
        self:ReorderRender()
    end
    function manager:WatchCharacter()
        for _,connection in ipairs(self.characterConnections) do connection:Disconnect() end
        self.characterConnections={}
        self:Unmount()
        local character=api.player.Character
        if not character or not self.prepared then return end
        self.characterConnections[#self.characterConnections+1]=listen(character.ChildAdded,function(item)
            if item:IsA("Tool") then self:MountCurrent(false) end
        end)
        self.characterConnections[#self.characterConnections+1]=listen(character.ChildRemoved,function(item)
            if item==self.tool then self:Unmount() end
        end)
        local bag=getBackpack()
        if bag then
            self.characterConnections[#self.characterConnections+1]=listen(bag.ChildAdded,function(item)
                if item:IsA("Tool") and not isFood(item) and (item.Name==self.toolName or isWeapon(item)) then self:ApplyIcon(item) end
            end)
        end
        self:MountCurrent(false)
        self:ApplyIcon()
    end
    local now=api.clock or os.clock
    local MAX_NODES,MAX_SECONDS=16000,2.5
    local function path(item)
        local ok,value=pcall(function() return item:GetFullName() end)
        return ok and value or item.Name
    end
    local function contextOf(item)
        local current=item
        for _=1,6 do
            if not current then break end
            local label=normalized(current.Name)
            if label=="batrig" or label=="ratrig" or label=="stickrig" or label=="trngvng" or label=="goldstaff" then return "" end
            current=current.Parent
        end
        local pieces={normalized(item.Name)}
        local ancestor=item.Parent
        for _=1,5 do
            if not ancestor then break end
            if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then break end
            if normalized(ancestor.Name)=="pets" or normalized(ancestor.Name)=="eggs" then return "" end
            pieces[#pieces+1]=normalized(ancestor.Name); ancestor=ancestor.Parent
        end
        local ok,attributes=pcall(function() return item:GetAttributes() end)
        if ok then
            for key,value in pairs(attributes) do
                if type(value)=="string" and matches(normalized(key),{"name","weapon","zone","area","theme","biome","type","category"}) then
                    pieces[#pieces+1]=normalized(value)
                end
            end
        end
        return table.concat(pieces," ")
    end
    local function score(item, mode, context)
        if not (item:IsA("Tool") or item:IsA("Model") or item:IsA("BasePart")) then return 0 end
        local label=normalized(item.Name)
        if label=="localweaponvisual" then return 0 end
        context=context or contextOf(item)
        if context=="" then return 0 end
        local definition=byId[mode]
        if not definition or mode=="wood" or definition.source then return 0 end
        local theme=matches(context,definition.themes)
        local exactKind=false
        for _,name in ipairs(definition.exact) do if label==name then exactKind=true; break end end
        if not theme and not exactKind then return 0 end
        local form=matches(context,definition.forms)
        if not exactKind and not form then return 0 end
        local weapon=matches(context,{"weapon","tool","reward"}) or matches(label,definition.forms)
        if not weapon and not item:IsA("Tool") then return 0 end
        return 10+(theme and 8 or 0)+(exactKind and 12 or 0)
            +(item:IsA("Tool") and 12 or item:IsA("Model") and 6 or 0)
            +(matches(label,definition.forms) and 4 or 0)
    end
local function discoverNativeWeapon(item,contextOf,byId,definitions,context)
    if not (item:IsA("Tool") or item:IsA("Model") or item:IsA("BasePart")) then return nil end
    context=context or contextOf(item)
    if context=="" or item.Name=="LocalWeaponVisual" or item:GetAttribute("BloxCatalogOwned") then return nil end
    local function norm(value) return tostring(value):lower():gsub("[^%w]","") end
    local function has(value,words)
        for _,word in ipairs(words) do if value:find(word,1,true) then return true end end
        return false
    end
    local label=norm(item.Name)
    local candidateName=label=="templateweapon"and item.Parent and norm(item.Parent.Name)or label
    if candidateName=="dragontalon"or candidateName=="rengoku"then return nil end
    if label=="batrig" or label=="ratrig" or label=="stickrig" or label=="trngvng" or label=="goldstaff" then return nil end
    for _,key in ipairs({"DisplayName","WeaponName","Name"}) do
        local ok,value=pcall(function() return item:GetAttribute(key) end)
        local alias=ok and norm(value) or ""
        if alias=="batrig" or alias=="ratrig" or alias=="stickrig" or alias=="trngvng" then return nil end
    end
    if label=="bat" or label=="wood" or label=="wooden" or label=="woodenbat" or label=="woodbat" or label=="woodenstick" or label=="default" then return nil end
    if has(label,{"egg","potion","petfood","crate","hatch","trail","effect","vfx","particle","icon"}) then return nil end
    local parent=item.Parent
    if not parent then return nil end
    local ancestor=parent
    for _=1,6 do
        if not ancestor then break end
        if ancestor:IsA("Tool") then return nil end
        if ancestor:IsA("Model") and (ancestor.PrimaryPart or ancestor:FindFirstChild("Handle") or ancestor:FindFirstChildOfClass("Humanoid")) then return nil end
        ancestor=ancestor.Parent
    end
    local forms={"sword","katana","hammer","mallet","axe","spear","staff","scythe","mace","dagger","bat","club","stick","wand","trident","blade","chainsaw","scepter","sceptre","rifle","gun","cannon","bazooka","slingshot","flintlock","revolver"}
    local folder=norm(parent.Name)
    local weaponFolder=folder=="weapons" or folder=="weaponskins" or folder=="weaponmodels" or folder=="bats" or folder=="batmodels" or folder=="swords" or folder=="hammers" or folder=="guns" or folder=="gunmodels" or folder=="retainedweaponmodels"
    local named=has(label,forms)
    local cached=folder=="weaponassetcache" or folder=="previewweaponassetcache" or item.Name=="TemplateWeapon"
    if cached then weaponFolder=true end
    if item.Name=="WeaponDummy" then return nil end
    if not weaponFolder and not (named and (item:IsA("Tool") or item:IsA("BasePart") or item:FindFirstChild("Handle") or item:IsA("Model") and item.PrimaryPart)) then return nil end
    if item:IsA("Model") and not item:FindFirstChildWhichIsA("BasePart",true) then return nil end
    if not item:IsA("Model") and not item:IsA("Tool") and not (weaponFolder and named) then return nil end
    for _,definition in ipairs(definitions) do
        if definition.source==item then return definition end
        if definition.id~="wood" and not definition.source then
            if has(context,definition.themes) or has(label,definition.exact) then
                if has(context,definition.forms) or weaponFolder then return definition end
            end
        end
    end
    local name=item.Name=="TemplateWeapon" and parent.Name or item.Name
    for _,key in ipairs({"DisplayName","WeaponName","Name"}) do
        local ok,value=pcall(function() return item:GetAttribute(key) end)
        if ok and type(value)=="string" and value~="" then name=value; break end
    end
    local hash=5381
    local identity=item:GetFullName().."/"..item.ClassName
    for index=1,#identity do hash=(hash*33+identity:byte(index))%4294967296 end
    local saved=item:GetAttribute("VisualSourceId")
    local id=type(saved)=="string"and saved:match("^native%d+$")and saved or "native"..string.format("%.0f",hash)
    if byId[id]then
        if not item:GetAttribute("BloxCatalogArchivedVisual")then byId[id].source=item end
        return byId[id]
    end
    local definition={id=id,name=name,detail=parent.Name,themes={},exact={},forms=forms,source=item}
    definitions[#definitions+1]=definition; byId[id]=definition
    return definition
end

    function manager:Scan(mode, token, wantReport)
        self.iconCache={}; self.companionCache=nil
        local candidates,report,catalog={},wantReport and {} or nil,{}
        for _,definition in ipairs(definitions) do catalog[definition.id]={} end
        local flatStarted=now()
        local flat=api.ReplicatedStorage:GetDescendants()
        local directNames={"sword","katana","hammer","cannon","dagger","rifle","gun","trident","spear","staff","blade","bazooka","saber","yama","tushita","kabucha","musket","saishi","guitar","bow"}
        for index,item in ipairs(flat)do
            if index>200000 or now()-flatStarted>3 then break end
            if item:IsA("Model")or item:IsA("Tool")then
                local label=item.Name:lower()
                if matches(label,directNames)then
                    local source=discoverNativeWeapon(item,contextOf,byId,definitions)
                    if source then
                        names[source.id]=source.name;catalog[source.id]=catalog[source.id]or{}
                        table.insert(catalog[source.id],{item=item,score=40})
                    end
                end
            end
            if index%1000==0 then api.task.wait()end
        end
        local roots={retained}
        local gear=api.ReplicatedStorage:FindFirstChild("GearTools")
        local shop=gear and gear:FindFirstChild("ShopItems")
        if shop then roots[#roots+1]=shop end
        roots[#roots+1]=api.ReplicatedStorage
        for _,name in ipairs({"WeaponAssetCache","PreviewWeaponAssetCache"})do
            local root=api.playerGui:FindFirstChild(name);if root then table.insert(roots,1,root)end
        end
        local bag=getBackpack();if bag then roots[#roots+1]=bag end
        if api.Players then
            local ok,players=pcall(function() return api.Players:GetPlayers() end)
            if ok then for _,player in ipairs(players) do
                if player~=api.player and player.Character then
                    for _,child in ipairs(player.Character:GetChildren()) do
                        if child:IsA("Tool") then roots[#roots+1]=child end
                    end
                end
            end end
        end
        local stack={}
        for i=#roots,1,-1 do if roots[i] then stack[#stack+1]=roots[i] end end
        local seen={}
        local head=1
        local count,start,reportCount=0,now(),0
        while head<=#stack and count<MAX_NODES and now()-start<MAX_SECONDS do
            if not self.alive or token and self.generation~=token then return nil end
            local item=stack[head];head+=1
            if not seen[item] then
                seen[item]=true; count+=1
                local context
                if item:IsA("Tool") or item:IsA("Model") or item:IsA("BasePart") then
                    context=contextOf(item)
                end
                for _,definition in ipairs(definitions) do
                    local value=score(item,definition.id,context)
                    if value>0 then
                        local list=catalog[definition.id]
                        list[#list+1]={item=item,score=value}
                    end
                end
                if wantReport and reportCount<100 then
                    context=context or contextOf(item)
                end
                if wantReport and reportCount<100 and matches(context,{"weapon","katana","hammer","sword","mallet","blade","reward","staff","spear","axe","titan","heaven"}) then
                    if item:IsA("Tool") or item:IsA("Model") or item:IsA("BasePart") then
                        reportCount+=1
                        local line=item.ClassName.." | "..path(item)
                        if item:IsA("Tool") then line=line.." | ToolIcon="..tostring(item.TextureId) end
                        if item:IsA("MeshPart") then line=line.." | Mesh="..tostring(item.MeshId).." | Texture="..tostring(item.TextureID) end
                        report[#report+1]=line
                    elseif item:IsA("SpecialMesh") then
                        reportCount+=1; report[#report+1]="SpecialMesh | "..path(item).." | Mesh="..tostring(item.MeshId).." | Texture="..tostring(item.TextureId)
                    elseif item:IsA("Trail") or item:IsA("Beam") or item:IsA("ParticleEmitter") then
                        reportCount+=1; report[#report+1]=item.ClassName.." | "..path(item).." | Texture="..tostring(item.Texture)
                    elseif item:IsA("ImageLabel") or item:IsA("ImageButton") then
                        reportCount+=1; report[#report+1]="2D icon, NOT a 3D model | "..path(item).." | Image="..tostring(item.Image)
                    end
                end
                local source=discoverNativeWeapon(item,contextOf,byId,definitions,context)
                if source then
                    names[source.id]=source.name
                    catalog[source.id]=catalog[source.id] or {}
                    local list=catalog[source.id]
                    if #list==0 or list[#list].item~=item then list[#list+1]={item=item,score=40} end
                end
                if not source then for _,child in ipairs(item:GetChildren())do stack[#stack+1]=child end end
                if count%120==0 then api.task.wait() end
            end
        end
        for _,list in pairs(catalog) do table.sort(list,function(x,y) return x.score>y.score end) end
        self.catalog=catalog
        candidates=mode and catalog[mode] or {}
        if wantReport then
            self.lastReport="Blox Fruits — loaded weapon assets\nPlaceId="..tostring(api.placeId or "unknown")
                .."\nInspected="..count.."; truncated="..tostring(head<=#stack).."\n"
                .."Only client-loaded instances inspected. No server data or script source read.\n\n"
                ..table.concat(report,"\n")
        end
        return candidates
    end
local function verifiedWeaponIcon(api,manager,source,definition,mode)
    local function norm(value) return tostring(value):lower():gsub("[^%w]","") end
    local function imageValue(value)
        if type(value)=="number" then return value>0 and "rbxassetid://"..value or nil end
        if type(value)~="string" or value=="" or value=="0" or value=="rbxassetid://0" then return nil end
        return value:match("^%d+$") and "rbxassetid://"..value or value
    end
    local aliases={[norm(source.Name)]=true}
    for _,value in ipairs(definition.exact) do aliases[value]=true end
    local ancestor=source
    for _=1,4 do
        if not ancestor then break end
        if ancestor:IsA("Tool") then
            local icon=imageValue(ancestor.TextureId)
            if icon and not (definition.fallbackOutline and icon:lower():find("egg",1,true))
                and not (definition.fallbackOutline and icon:lower():find("nest",1,true))
                and not (definition.fallbackOutline and icon:lower():find("lock",1,true)) then
                return icon,"Tool.TextureId"
            end
        end
        for _,key in ipairs({"WeaponIcon","BatIcon","ToolTextureId"}) do
            local ok,value=pcall(function() return ancestor:GetAttribute(key) end)
            local icon=ok and imageValue(value)
            if icon then return icon,"weapon attribute "..key end
        end
        ancestor=ancestor.Parent
    end
    manager.iconCache=manager.iconCache or {}
    local cached=manager.iconCache[mode]
    if cached then return cached.icon,cached.source,cached.rect end
    local function identity(item)
        local name=norm(item.Name)
        for _=1,3 do
            local changed=false
            for _,suffix in ipairs({"reward","frame","icon","image","preview","button"}) do
                if name:sub(-#suffix)==suffix then name=name:sub(1,-#suffix-1); changed=true; break end
            end
            if not changed then break end
        end
        if aliases[name] then return true end
        for _,key in ipairs({"WeaponName","ToolName","ItemName"}) do
            local ok,value=pcall(function() return item:GetAttribute(key) end)
            if ok and aliases[norm(value)] then return true end
        end
        return false
    end
    local function safeImage(item)
        local name=norm(item.Name)
        for _,word in ipairs({"egg","nest","peticon","lock","cash","money","coin","speed","shoe","glow","particle","gradient","background","shadow","flare","shine","blur","placeholder","check"}) do
            if name:find(word,1,true) then return false end
        end
        return true
    end
    local result={icon=nil,source="no exact weapon icon"}
    local biomeIcon
    local function cropOf(item)
        local size=item.ImageRectSize
        if size and size.Magnitude>0 then return {offset=item.ImageRectOffset,size=size} end
        return nil
    end
    local function indexWeaponReward(item)
        if not definition.fallbackOutline then return false end
        local weapon=false; local reward=false; local biome=false
        local cursor=item
        for _=1,8 do
            if not cursor then break end
            local name=norm(cursor.Name)
            if name:find("index",1,true) or name:find("reward",1,true) then reward=true end
            if name:find("weapon",1,true) or name:find("gear",1,true)
                or name:find("bat",1,true) or name:find("staff",1,true) or name:find("axe",1,true) then weapon=true end
            for _,theme in ipairs(definition.indexThemes or definition.themes) do
                if name:find(theme,1,true) then biome=true; break end
            end
            cursor=cursor.Parent
        end
        return reward and weapon and biome
    end
    local roots={}
    if api.playerGui then
        for _,child in ipairs(api.playerGui:GetChildren()) do
            if norm(child.Name):find("index",1,true) then roots[#roots+1]=child end
            for _,grandchild in ipairs(child:GetChildren()) do
                if norm(grandchild.Name):find("index",1,true) then roots[#roots+1]=grandchild end
            end
        end
        roots[#roots+1]=api.playerGui
    end
    if api.ReplicatedStorage then roots[#roots+1]=api.ReplicatedStorage end
    for _,root in ipairs(roots) do
        if root and not result.icon then
            local queue,head={root},1
            while head<=#queue and head<=8000 do
                local item=queue[head]; head+=1
            if (item:IsA("ImageLabel") or item:IsA("ImageButton")) and safeImage(item) then
                local exact=false; local owner=item
                for _=1,4 do
                    if not owner then break end
                    if identity(owner) then exact=true; break end
                    owner=owner.Parent
                end
                local icon=exact and imageValue(item.Image)
                if icon then
                    result={icon=icon,source="exact weapon reward image",rect=cropOf(item)}; break
                end
                if not biomeIcon and not exact then
                    local candidate=imageValue(item.Image)
                    local lower=candidate and candidate:lower() or ""
                    if candidate and not lower:find("egg",1,true) and not lower:find("nest",1,true)
                        and indexWeaponReward(item) then biomeIcon={icon=candidate,rect=cropOf(item)} end
                end
            end
                for _,child in ipairs(item:GetChildren()) do queue[#queue+1]=child end
            end
        end
    end
    if not result.icon and biomeIcon then result={icon=biomeIcon.icon,source="indexed weapon reward image",rect=biomeIcon.rect} end
    manager.iconCache[mode]=result
    return result.icon,result.source,result.rect
end

    local function findIcon(source,mode) return verifiedWeaponIcon(api,manager,source,byId[mode],mode) end
    local function prepareTemplate(source,mode)
        local all,stack={}, {source}
        while #stack>0 do
            local item=table.remove(stack); all[#all+1]=item
            if #all>2048 then error("Model quá lớn để dùng làm vũ khí") end
            for _,child in ipairs(item:GetChildren()) do stack[#stack+1]=child end
        end
        local sourceParts={}
        local nestedTool
        local handle=source:IsA("BasePart") and source or handleOf(source) or source:IsA("Model") and source.PrimaryPart
        for _,item in ipairs(all) do
            if item:IsA("Tool") and not nestedTool then nestedTool=item end
            if item:IsA("Humanoid") then error("Không dùng model nhân vật làm vũ khí") end
            if item:IsA("BasePart") then sourceParts[#sourceParts+1]=item end
        end
        if #sourceParts==0 or #sourceParts>128 then error("Model không phải vũ khí nhỏ") end
        handle=handle or nestedTool and handleOf(nestedTool) or sourceParts[1]
        local grip=source:IsA("Tool") and source.Grip or nestedTool and nestedTool.Grip
        local attachment=handle:FindFirstChild("RightGripAttachment")
        local pivot=handle.CFrame*(grip or attachment and attachment.CFrame or identity)
        local model=api.Instance.new("Model"); model.Name="LocalWeaponVisual"
        local prepared={model=model,parts={},effects={},animations={},exact=true,sourcePath=source:GetAttribute("VisualSourcePath")or path(source),sourceName=source.Name}
        prepared.icon,prepared.iconSource,prepared.iconRect=findIcon(source,mode)
        prepared.fixHotbar=prepared.iconSource=="exact weapon reward image" or prepared.iconSource=="indexed weapon reward image"
        prepared.hotbarRoll=mode=="katana" and 35 or 0
        prepared.fallbackOutline=byId[mode].fallbackOutline and not prepared.icon
        prepared.modelIcon=not prepared.icon
        local ok,problem=pcall(function()
            local copy=source:Clone()
            if not copy then error("Model vũ khí không cho sao chép") end
            copy.Parent=model
            local map={}
            local function pair(original,cloned)
                map[original]=cloned
                local buckets={}
                for _,child in ipairs(cloned:GetChildren()) do
                    local key=child.ClassName.."/"..child.Name
                    buckets[key]=buckets[key] or {}; table.insert(buckets[key],child)
                end
                for _,child in ipairs(original:GetChildren()) do
                    local bucket=buckets[child.ClassName.."/"..child.Name]
                    if bucket and #bucket>0 then pair(child,table.remove(bucket,1)) end
                end
            end
            pair(source,copy)
            if source:IsA("BasePart") then copy.Parent=model
            else
                for _,child in ipairs(copy:GetChildren()) do child.Parent=model end
                copy:Destroy(); map[source]=model
            end
            for _,item in ipairs(model:GetDescendants()) do
                if item:IsA("Tool") then
                    local parent=item.Parent
                    for _,child in ipairs(item:GetChildren()) do child.Parent=parent end
                    item:Destroy()
                end
            end
            for _,item in ipairs(model:GetDescendants()) do
                if not (item:IsA("BasePart") or item:IsA("Model") or item:IsA("Folder")
                    or item:IsA("DataModelMesh") or item:IsA("SurfaceAppearance")
                    or item:IsA("Decal") or item:IsA("Texture") or item:IsA("Attachment")
                    or item:IsA("Bone") or item:IsA("Animation") or isFX(item)) then item:Destroy() end
            end
            for _,original in ipairs(sourceParts) do
                local clone=map[original]
                if clone and clone:IsDescendantOf(model) then
                    clone.Anchored=true; clone.Massless=true
                    clone.CanCollide,clone.CanTouch,clone.CanQuery=false,false,false
                    clone.LocalTransparencyModifier=0
                    prepared.parts[#prepared.parts+1]={part=clone,offset=pivot:ToObjectSpace(original.CFrame)}
                end
            end
            for _,original in ipairs(all) do
                local clone=map[original]
                local label=original.Name:lower()
                if clone and clone:IsDescendantOf(model)and clone:IsA("Animation")
                    and (label:find("slash",1,true)or label:find("attack",1,true)or label:find("swing",1,true))then
                    prepared.animations[#prepared.animations+1]=clone
                end
                if clone and clone:IsDescendantOf(model) and isFX(original) then
                    if not (clone.Parent:IsA("BasePart") or clone.Parent:IsA("Attachment") or clone.Parent:IsA("Bone")) then
                        clone.Parent=map[handle]
                    end
                    local enabled=original.Enabled
                    if original:IsA("Trail") or original:IsA("Beam") then
                        clone.Attachment0,clone.Attachment1=map[original.Attachment0],map[original.Attachment1]
                        if not clone.Attachment0 or not clone.Attachment1 then enabled=false; clone:Destroy(); clone=nil end
                    end
                    if clone then
                        local duration=numericAttribute(original,"EmitDuration") or numericAttribute(original,"Duration") or .2
                        prepared.effects[#prepared.effects+1]={clone=clone,enabled=enabled,
                            count=numericAttribute(original,"EmitCount") or numericAttribute(original,"BurstCount"),
                            delay=math.clamp(numericAttribute(original,"EmitDelay") or 0,0,3),
                            duration=math.clamp(duration,.03,5)}
                        clone.Enabled=false
                    end
                end
            end
            if #prepared.parts==0 then error("Model không có hình học vũ khí") end
            local collection=game:GetService("CollectionService")
            for _,node in ipairs(model:GetDescendants())do
                for _,tag in ipairs(collection:GetTags(node))do collection:RemoveTag(node,tag)end
            end
        end)
        if not ok then model:Destroy(); error(problem) end
        local clonedHandle=model:FindFirstChild("Handle",true)
        if clonedHandle and clonedHandle:IsA("BasePart")then model.PrimaryPart=clonedHandle end
        if not grip and not attachment then pivot=WeaponMotion.grip(model)end
        model:SetAttribute("VisualSourcePath",prepared.sourcePath)
        archive:save(mode,names[mode]or source.Name,model)
        WeaponMotion.fit(prepared,pivot,6)
        return prepared
    end
local function chooseNativePrefab(mode,candidates,definition,prepare,current)
    local pool,seen={},{}
    local function append(item)
        if item and not seen[item] then seen[item]=true; pool[#pool+1]=item end
    end
    for index,candidate in ipairs(candidates) do
        append(candidate.item)
        if definition.preferEffects then
            local ancestor=candidate.item.Parent
            for _=1,3 do
                if not ancestor then break end
                local name=ancestor.Name:lower():gsub("[^%w]","")
                for _,alias in ipairs(definition.themes) do
                    if name:find(alias,1,true) and (ancestor:IsA("Model") or ancestor:IsA("Folder")) then append(ancestor); break end
                end
                ancestor=ancestor.Parent
            end
        end
        if index>=12 then break end
    end
    local function meshes(prepared)
        local ids={}
        for _,entry in ipairs(prepared.parts) do
            local part=entry.part
            if part:IsA("MeshPart") and type(part.MeshId)=="string" and part.MeshId~="" then ids[part.MeshId]=true end
            for _,child in ipairs(part:GetChildren()) do
                if child:IsA("SpecialMesh") and type(child.MeshId)=="string" and child.MeshId~="" then ids[child.MeshId]=true end
            end
        end
        return ids
    end
    local best,bestSource,geometry
    for _,source in ipairs(pool) do
        if not current() then if best then best.model:Destroy() end; return nil end
        local ok,result=pcall(prepare,source,mode)
        if ok then
            if not definition.preferEffects then return result,source end
            local compatible=not best
            local ids=meshes(result)
            if geometry then for id in pairs(ids) do if geometry[id] then compatible=true; break end end end
            if not best or compatible and #result.effects>#best.effects then
                if best then best.model:Destroy() end
                best,bestSource=result,source; geometry=geometry or ids
            else result.model:Destroy() end
        end
    end
    return best,bestSource
end
local function augmentNativeStaffFX(api,manager,prepared,source,definition,prepare,current)
    if #prepared.effects>0 or not definition.preferEffects then return prepared end
    local function norm(value) return tostring(value):lower():gsub("[^%w]","") end
    local aliases={}
    for _,name in ipairs(definition.exact) do aliases[name]=true end
    local function exactPacket(item)
        local name=norm(item.Name)
        for _,suffix in ipairs({"effects","effect","vfx","fx"}) do
            if name:sub(-#suffix)==suffix then name=name:sub(1,-#suffix-1); break end
        end
        if aliases[name] then return true end
        local ok,value=pcall(function() return item:GetAttribute("WeaponName") end)
        return ok and aliases[norm(value)]==true
    end
    local function fx(item)
        return item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Light")
            or item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Sparkles")
    end
    local function allowed(item) return fx(item) or item:IsA("Attachment") or item:IsA("Bone") or item:IsA("Folder") end
    local packets=manager.companionCache
    if not packets then
        packets={}
        local queue,head={},1
        local queued={}
        local function addRoot(item)
            if item and not queued[item] then queued[item]=true; queue[#queue+1]=item end
        end
        local storage=api.ReplicatedStorage
        local gear=storage:FindFirstChild("GearTools")
        addRoot(gear and gear:FindFirstChild("ShopItems"))
        for _,name in ipairs({"VFX","FX","Effects","VisualEffects","WeaponEffects"}) do addRoot(storage:FindFirstChild(name)) end
        addRoot(storage)
        local clock=api.clock or os.clock; local start=clock()
        while head<=#queue and head<=24000 and clock()-start<2 do
            if not current() then return prepared end
            local item=queue[head]; head+=1
            if item~=source and not item:IsDescendantOf(source) and exactPacket(item) then
                local descendants=item:GetDescendants()
                if #descendants<=1024 then
                    for _,child in ipairs(descendants) do if fx(child) then packets[#packets+1]=item; break end end
                end
                if #packets>=8 then break end
            end
            for _,child in ipairs(item:GetChildren()) do addRoot(child) end
            if head%180==0 then api.task.wait() end
        end
        manager.companionCache=packets
        manager.staffFXReport="packets="..#packets.."; inspected="..(head-1).."; truncated="..tostring(head<=#queue)
    end
    for _,packet in ipairs(packets) do
        if not current() then return prepared end
        local proxy
        local ok,result=pcall(function()
            proxy=source:Clone()
            if not proxy then return nil end
            local parts,counts={},{}
            for _,part in ipairs(proxy:GetDescendants()) do
                if part:IsA("BasePart") then
                    counts[part.Name]=(counts[part.Name] or 0)+1
                    parts[part.Name]=counts[part.Name]==1 and part or false
                end
            end
            local map,added={},{}
            local function pair(original,copy)
                map[original]=copy
                local buckets={}
                for _,child in ipairs(copy:GetChildren()) do
                    local key=child.ClassName.."/"..child.Name
                    buckets[key]=buckets[key] or {}; table.insert(buckets[key],child)
                end
                for _,child in ipairs(original:GetChildren()) do
                    local list=buckets[child.ClassName.."/"..child.Name]
                    if list and #list>0 then pair(child,table.remove(list,1)) end
                end
            end
            local function copyNode(node,target)
                if not allowed(node) then return end
                local copy=node:Clone(); if not copy then return end
                pair(node,copy); copy.Parent=target; added[#added+1]=copy
                for _,child in ipairs(copy:GetDescendants()) do if not allowed(child) then child:Destroy() end end
            end
            local nodes={packet}
            for _,item in ipairs(packet:GetDescendants()) do nodes[#nodes+1]=item end
            for _,node in ipairs(nodes) do
                if not map[node] then
                    local okTarget,targetName=pcall(function() return node:GetAttribute("TargetPart") end)
                    local target=okTarget and type(targetName)=="string" and parts[targetName] or nil
                    if not target and (node:IsA("BasePart") or node:IsA("Folder")) then target=parts[node.Name] end
                    if target then
                        if node:IsA("BasePart") or node:IsA("Folder") then
                            map[node]=target
                            for _,child in ipairs(node:GetChildren()) do copyNode(child,target) end
                        else copyNode(node,target) end
                    end
                end
            end
            local copiedFX=0
            for original,copy in pairs(map) do
                if fx(original) and copy.Parent then
                    if copy:IsA("Beam") or copy:IsA("Trail") then
                        copy.Attachment0,copy.Attachment1=map[original.Attachment0],map[original.Attachment1]
                        if not copy.Attachment0 or not copy.Attachment1 then copy:Destroy() end
                    end
                    if copy.Parent then copiedFX+=1 end
                end
            end
            if copiedFX==0 then return nil end
            local rebuilt=prepare(proxy,definition.id)
            if #rebuilt.effects==0 then rebuilt.model:Destroy(); return nil end
            rebuilt.sourcePath,rebuilt.sourceName=prepared.sourcePath,prepared.sourceName
            rebuilt.fxSourcePath=packet:GetFullName()
            return rebuilt
        end)
        if proxy then proxy:Destroy() end
        if ok and result then
            if not current() then result.model:Destroy(); return prepared end
            prepared.model:Destroy()
            manager.staffFXReport=(manager.staffFXReport or "").."; bound="..result.fxSourcePath
            return result
        end
    end
    return prepared
end
local function addScrambleSwordFX(api, prepared, source)
    if not prepared or not source or not source:IsA("Tool") or prepared.sourceName~="Scramble Sword"
        or #prepared.effects>0 then return prepared end

    local blade
    local blades={}
    local handle=prepared.model:FindFirstChild("Handle")
    local origin=handle and handle.CFrame.Position
    for _,entry in ipairs(prepared.parts) do
        local part=entry.part
        if part.Name:match("^Plane%.") then
            local distance=origin and (part.CFrame.Position-origin).Magnitude or 0
            blades[#blades+1]={part=part,distance=distance}
        end
    end
    table.sort(blades,function(a,b) return a.distance<b.distance end)
    blade=blades[#blades] and blades[#blades].part
    blade=blade or handle
    if not blade then return prepared end
    if #blades==0 then blades[1]={part=blade,distance=0} end

    local glow=api.Instance.new("PointLight")
    glow.Name="ScrambleBladeGlow"
    glow.Color=api.Color3.fromRGB(52,255,166)
    glow.Brightness=.35
    glow.Range=2.5
    glow.Shadows=false
    glow.Enabled=false
    glow.Parent=blade
    local aura
    local selected={}
    local count=#blades
    for _,index in ipairs({math.max(1,math.floor(count*.45)),math.max(1,math.floor(count*.72)),count}) do
        local part=blades[index] and blades[index].part
        if part and not selected[part] then
            selected[part]=true
            local anchor=api.Instance.new("Attachment")
            anchor.Name="ScrambleFlameAnchor"
            anchor.CFrame=api.CFrame.new()
            anchor.Parent=part
            local fire=api.Instance.new("Fire")
            fire.Name=aura and "ScrambleBladeFlame" or "ScrambleBladeAura"
            fire.Color=api.Color3.fromRGB(49,218,75)
            fire.SecondaryColor=api.Color3.fromRGB(29,226,174)
            fire.Size=2
            fire.Heat=.6
            fire.TimeScale=.65
            fire.Enabled=false
            fire.Parent=anchor
            aura=aura or fire
            prepared.effects[#prepared.effects+1]={clone=fire,enabled=true,delay=0,duration=.2}
        end
    end
    local size=blade.Size
    local half=math.max(size.X,size.Y,size.Z)*.42
    local lower=api.Instance.new("Attachment")
    lower.Name="ScrambleEdgeStart"
    local upper=api.Instance.new("Attachment")
    upper.Name="ScrambleEdgeEnd"
    if size.X>=size.Y and size.X>=size.Z then
        lower.CFrame=api.CFrame.new(-half,0,0); upper.CFrame=api.CFrame.new(half,0,0)
    elseif size.Z>=size.Y then
        lower.CFrame=api.CFrame.new(0,0,-half); upper.CFrame=api.CFrame.new(0,0,half)
    else
        lower.CFrame=api.CFrame.new(0,-half,0); upper.CFrame=api.CFrame.new(0,half,0)
    end
    lower.Parent=blade; upper.Parent=blade
    local trail=api.Instance.new("Trail")
    trail.Name="ScrambleEnergySwipe"
    trail.Attachment0,trail.Attachment1=lower,upper
    trail.Color=api.ColorSequence.new(api.Color3.fromRGB(112,255,67),api.Color3.fromRGB(18,189,156))
    trail.Transparency=api.NumberSequence.new({
        api.NumberSequenceKeypoint.new(0,.28),
        api.NumberSequenceKeypoint.new(1,1)})
    trail.WidthScale=api.NumberSequence.new({
        api.NumberSequenceKeypoint.new(0,.8),
        api.NumberSequenceKeypoint.new(1,0)})
    trail.Lifetime=.16
    trail.MinLength=.04
    trail.LightEmission=.8
    trail.FaceCamera=true
    trail.Enabled=false
    trail.Parent=blade

    prepared.effects[#prepared.effects+1]={clone=glow,enabled=true,delay=0,duration=.2}
    prepared.effects[#prepared.effects+1]={clone=trail,enabled=true,delay=0,duration=.2}
    prepared.customEffect="Scramble Sword / blade energy + swipe"
    return prepared
end

    function manager:Prepare(mode, token)
        if mode=="wood" then
            local roots={api.player.Character,getBackpack()}
            for _,root in ipairs(roots) do if root then for _,item in ipairs(root:GetChildren()) do
                if item:IsA("Tool") and not isFood(item) and isWeapon(item) then return prepareTemplate(item,mode) end
            end end end
            return nil
        end
        local cached=self.cache[mode]or byId[mode].source
        if cached and cached.Parent and not byId[mode].preferEffects then
            local ok,result=pcall(function() return prepareTemplate(cached,mode) end)
            if ok then return addScrambleSwordFX(api,result,cached) end
            self.cache[mode]=nil
            if byId[mode].source==cached then error(result)end
        end
        local candidates=self.catalog and self.catalog[mode]
        if not candidates or #candidates==0 then candidates=self:Scan(mode,token) end
        if not candidates then return nil end
        local result,source=chooseNativePrefab(mode,candidates,byId[mode],prepareTemplate,
            function() return self.alive and self.generation==token end)
        if source then self.cache[mode]=source end
        if result and byId[mode].preferEffects then
            result=augmentNativeStaffFX(api,self,result,source,byId[mode],prepareTemplate,
                function() return self.alive and self.generation==token end)
        end
        if result then result=addScrambleSwordFX(api,result,source) end
        return result
    end
    function manager:LoadPreviews(callback)
        if not self.alive then return end
        self.previewEpoch=(self.previewEpoch or 0)+1
        local token=self.previewEpoch
        api.task.spawn(function()
            local ok=pcall(function()
                if not self.catalog then self:Scan(nil,nil) end
                for _,definition in ipairs(definitions) do
                    if not self.alive or self.previewEpoch~=token then return end
                    local prepared
                    if definition.id=="wood" then local success,result=pcall(function() return self:Prepare("wood",token) end); if success then prepared=result end end
                    if definition.id~="wood" then
                        local source
                        prepared,source=chooseNativePrefab(definition.id,self.catalog and self.catalog[definition.id] or {},definition,prepareTemplate,
                            function() return self.alive and self.previewEpoch==token end)
                        if source then self.cache[definition.id]=source end
                        if prepared and definition.preferEffects then
                            prepared=augmentNativeStaffFX(api,self,prepared,source,definition,prepareTemplate,
                                function() return self.alive and self.previewEpoch==token end)
                        end
                    end
                    local success,problem=pcall(callback,definition.id,prepared)
                    if prepared then prepared.model:Destroy() end
                    if not success then error(problem) end
                end
            end)
            if not ok and self.alive and self.previewEpoch==token then notify("Chưa tải được ảnh xem trước") end
        end)
    end
    function manager:Inspect()
        if not self.alive then return end
        self.generation+=1; self.pendingToken=nil; selection(false)
        local token=self.generation
        notify("Đang quét model gốc đã tải...")
        api.task.spawn(function()
            local ok,problem=pcall(function() self:Scan(nil,token,true) end)
            if not self.alive or self.generation~=token then return end
            if not ok then notify("Quét mẫu lỗi: "..tostring(problem):sub(1,55)); return end
            for _,definition in ipairs(definitions) do
                local list=self.catalog and self.catalog[definition.id]
                if list and list[1] then
                    local icon,provenance=findIcon(list[1].item,definition.id)
                    if icon then self.lastReport=(self.lastReport or "").."\n2D icon, NOT a 3D model | "..definition.name.." | Image="..icon.." | "..provenance end
                end
            end
            local chosen=self.prepared
            if chosen then
                self.lastReport=(self.lastReport or "").."\nSelected="..chosen.sourcePath.."; FX="..#chosen.effects
                    .."; IconSource="..tostring(chosen.iconSource).."; Icon="..tostring(chosen.icon)
            end
            self.lastReport=(self.lastReport or "").."\nHotbar="..self:HotbarDiagnostics()
                .."\nStaffCompanionFX="..tostring(self.staffFXReport or "not searched")
            local iconLines={}
            for _,root in ipairs({api.playerGui,api.ReplicatedStorage}) do
                local queue,head={root},1
                while head<=#queue and head<=12000 and #iconLines<90 do
                    local item=queue[head]; head+=1
                    if item:IsA("ImageLabel") or item:IsA("ImageButton") then
                        local location=path(item)
                        local lower=location:lower()
                        if not lower:find("bloxcatalogvisualizer",1,true)
                            and (lower:find("weapon",1,true) or lower:find("katana",1,true)
                                or lower:find("staff",1,true) or lower:find("axe",1,true)
                                or lower:find("cherry",1,true) or lower:find("titan",1,true)
                                or lower:find("heaven",1,true) or lower:find("hell",1,true)) then
                            iconLines[#iconLines+1]=location.." | Image="..tostring(item.Image)
                                .." | Rect="..tostring(item.ImageRectOffset).."/"..tostring(item.ImageRectSize)
                        end
                    end
                    for _,child in ipairs(item:GetChildren()) do queue[#queue+1]=child end
                end
            end
            self.lastReport=self.lastReport.."\nIndexIconCandidates="..#iconLines.."\n"..table.concat(iconLines,"\n")
            if api.onReport then api.onReport(self.lastReport or "Không có dữ liệu model vũ khí") end
            notify("Đã quét mẫu / có thể copy báo cáo")
        end)
    end
    function manager:Disable()
        self.generation+=1; self.pendingToken=nil
        self:ClearIcon()
        self:Unmount()
        for _,connection in ipairs(self.characterConnections) do connection:Disconnect() end
        self.characterConnections={}
        if self.prepared then self.prepared.model:Destroy(); self.prepared=nil end
        self:ClearHost()
        self.mode=nil; selection(false)
    end
    function manager:RefreshAvatarDisplay()
        if self.mode and self.mode~="wood" then
            self:ReorderRender()
            return
        end
        local character=api.player.Character
        local scale
        if character and api.getVisualHandOffset then
            local _,displayScale=api.getVisualHandOffset(character)
            scale=displayScale
        end
        if not scale or scale>=.85 then
            if self.mode=="wood" then self:Disable() end
            return
        end
        if self.mode=="wood" and self.prepared then return end
        local source
        for _,root in ipairs({character,getBackpack()}) do
            if root then for _,item in ipairs(root:GetChildren()) do
                if item:IsA("Tool") and not isFood(item) and isWeapon(item) then source=item; break end
            end end
            if source then break end
        end
        if not source then return end
        local ok,prepared=pcall(prepareTemplate,source,"wood")
        if not ok or not prepared then return end
        self:Disable()
        self.prepared,self.mode,self.toolName=prepared,"wood",source.Name
        self:WatchCharacter()
        selection(false)
    end
    function manager:SetMode(mode)
        if not self.alive then return end
        if mode==nil or mode=="wood" then self:Disable(); if mode=="wood" then self:RefreshAvatarDisplay() end; notify("Đã trả lại hình gậy gốc"); return end
        if not names[mode] then return end
        self.generation+=1
        local token=self.generation
        self.pendingToken=token
        self.iconCache={}
        if api.onSelection then api.onSelection(mode,true) end
        self.lastError=nil
        notify("Đang tìm "..names[mode].." trong dữ liệu game...")
        api.task.delay(4,function()
            if not self.alive or self.pendingToken~=token or self.generation~=token then return end
            self.generation+=1; self.pendingToken=nil; selection(false)
            self.lastError="Weapon prepare timed out"
            notify("Tìm mẫu hết thời gian / bấm Quét mẫu gốc")
        end)
        api.task.spawn(function()
            local ok,result=pcall(function() return self:Prepare(mode,token) end)
            if not self.alive or self.generation~=token then
                if ok and result then result.model:Destroy() end
                return
            end
            self.pendingToken=nil
            if not ok or not result then
                self.lastError=ok and "No matching weapon model"or tostring(result)
                selection(false)
                notify(ok and "Chưa có model gốc / bấm Quét mẫu gốc"
                    or "Tìm vũ khí lỗi: "..tostring(result):gsub("^.-:%d+:%s*",""):sub(1,55))
                return
            end
            local previous,previousMode=self.prepared,self.mode
            local installed,problem=pcall(function()
                self:Unmount()
                self.prepared,self.mode=result,mode
                self:EnsureHost()
                self:WatchCharacter()
                self:MountCurrent(true)
            end)
            if not installed then
                self.lastError=tostring(problem)
                pcall(function() self:Unmount() end)
                result.model:Destroy()
                self:ClearHost()
                self.prepared,self.mode=previous,previousMode
                if previous then pcall(function()self:EnsureHost();self:WatchCharacter();self:MountCurrent(true)end)end
                selection(false)
                notify("Gắn vũ khí lỗi: "..tostring(problem):gsub("^.-:%d+:%s*",""):sub(1,55))
                return
            end
            if previous then previous.model:Destroy() end
            selection(false)
            local iconStatus=result.modelIcon and ((self.hotbarMatched or 0)>0 and (result.fallbackOutline and " / icon viền đen từ model gốc" or " / icon model") or " / chưa gắn icon; Quét mẫu game") or result.icon and " / icon gốc" or " / chưa có icon gốc"
            local fxStatus=byId[mode].preferEffects and #result.effects==0 and " / chưa thấy FX gốc; Quét mẫu game" or " / FX "..#result.effects
            notify(names[mode]..fxStatus..iconStatus.." / vũ khí local độc lập")
            self.lastReport=(self.lastReport or "").."\nSelected="..result.sourcePath
                .."\nEffects="..#result.effects.."; Icon="..tostring(result.icon).."; IconSource="..tostring(result.iconSource)
        end)
    end
    function manager:Destroy()
        if not self.alive then return end
        self.alive=false; self:Disable();archive:close();retained:Destroy()
        if self.respawn then self.respawn:Disconnect() end
        if self.assetConnection then self.assetConnection:Disconnect() end
    end
    manager.assetConnection=listen(api.ReplicatedStorage.DescendantAdded,function(item)
        if item:IsA("Tool") or item:IsA("Model") or item:IsA("BasePart") or item:IsA("Folder") or item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail") then manager.catalog=nil; manager.companionCache=nil end
    end)
    manager.respawn=listen(api.player.CharacterAdded,function() manager:WatchCharacter() end)
    return manager
end
local function createWeaponPickerUI(api)
    local picker={rows={},alive=true}
    local C,U=api.Color3,api.UDim2
    local frame=api.Instance.new("Frame"); frame.Name="WeaponPicker"
    frame.BackgroundTransparency=1; frame.BorderSizePixel=0
    frame.Size=U.fromOffset(340,356); frame.Position=U.fromOffset(0,0)
    frame.ZIndex=api.host.ZIndex+1; frame.Parent=api.host
    api.makeText(frame,"VŨ KHÍ",10,0,190,19,10,C.fromRGB(165,147,255))
    local toggle=api.makeButton(frame,"Vũ khí: OFF",225,-2,115,25,C.fromRGB(69,58,94));toggle.Name="WeaponEnabled"
    local lastMode
    api.on(toggle.MouseButton1Click,function()
        if api.manager.mode then lastMode=api.manager.mode;api.manager:Disable()
        elseif lastMode then api.manager:SetMode(lastMode)
        else local definitions=api.manager:GetDefinitions();if definitions[1]then api.manager:SetMode(definitions[1].id)end end
    end)
    local accent=api.Instance.new("Frame"); accent.Size=U.fromOffset(3,12); accent.Position=U.fromOffset(0,3)
    accent.BackgroundColor3=C.fromRGB(115,86,255); accent.BorderSizePixel=0; accent.ZIndex=frame.ZIndex+1; accent.Parent=frame
    local search=api.Instance.new("TextBox"); search.Name="WeaponSearch"
    search.PlaceholderText="Tìm vũ khí…"; search.Text=""; search.ClearTextOnFocus=false
    search.Font=api.Enum.Font.Gotham; search.TextSize=12; search.TextColor3=C.fromRGB(241,241,250)
    search.PlaceholderColor3=C.fromRGB(152,156,180); search.BackgroundColor3=C.fromRGB(30,33,45)
    search.BorderSizePixel=0; search.Position=U.fromOffset(0,28); search.Size=U.fromOffset(340,34)
    search.ZIndex=frame.ZIndex+1; search.Parent=frame; api.corner(search,7)
    local searchBorder=api.Instance.new("UIStroke"); searchBorder.Color=C.fromRGB(66,66,89); searchBorder.Thickness=1; searchBorder.Parent=search
    local list=api.Instance.new("ScrollingFrame"); list.Name="Weapons"
    list.BackgroundTransparency=1; list.BorderSizePixel=0; list.ScrollBarThickness=3
    list.ScrollBarImageColor3=C.fromRGB(124,103,199)
    list.Position=U.fromOffset(0,72); list.Size=U.fromOffset(340,254)
    list.CanvasSize=U.fromOffset(0,0); list.ZIndex=frame.ZIndex+1; list.Parent=frame
    local count=api.makeText(frame,"Đang đọc vũ khí đã tải…",0,335,340,19,10,C.fromRGB(152,156,180))
    function picker:Filter()
        local query=search.Text:lower(); local n=0
        for _,definition in ipairs(api.manager:GetDefinitions()) do
            local row=self.rows[definition.id]
            if row then
                row.frame.Visible=(definition.name.." "..definition.detail.." "..definition.id):lower():find(query,1,true)~=nil
                if row.frame.Visible then row.frame.Position=U.fromOffset(0,n*62); n+=1 end
            end
        end
        list.CanvasSize=U.fromOffset(0,n*62)
        local loaded=0
        for _,row in pairs(self.rows) do if row.available then loaded+=1 end end
        count.Text=loaded.." mẫu đã tải  •  "..n.." mục hiển thị"
    end
    function picker:SyncRows()
        for _,definition in ipairs(api.manager:GetDefinitions()) do
            if not self.rows[definition.id] then
                local card=api.Instance.new("Frame"); card.Name=definition.id
                card.Size=U.fromOffset(332,56); card.BackgroundColor3=C.fromRGB(39,42,57)
                card.BorderSizePixel=0; card.ZIndex=list.ZIndex+1; card.Parent=list; api.corner(card,7)
                local border=api.Instance.new("UIStroke"); border.Color=C.fromRGB(64,65,87); border.Thickness=1; border.Transparency=.35; border.Parent=card
                local icon=api.Instance.new("Frame"); icon.BackgroundColor3=C.fromRGB(27,29,40)
                icon.Position=U.fromOffset(5,5); icon.Size=U.fromOffset(46,46); icon.ZIndex=card.ZIndex+1; icon.Parent=card; api.corner(icon,6)
                local placeholder=api.makeText(icon,"…",13,11,25,24,15,C.fromRGB(152,156,180))
                api.makeText(card,definition.name,61,7,178,21,12,C.fromRGB(241,241,250))
                local detail=api.makeText(card,definition.detail,61,30,178,18,10,C.fromRGB(152,156,180))
                local select=api.makeButton(card,"SELECT",244,15,80,27,C.fromRGB(115,86,255)); select.Name="Select_"..definition.id; select.TextSize=10
                self.rows[definition.id]={frame=card,icon=icon,placeholder=placeholder,detail=detail,button=select,border=border}
                api.on(select.MouseButton1Click,function() search:ReleaseFocus(false); api.manager:SetMode(definition.id) end)
            end
        end
        self:Filter()
    end
    function picker:SetSelected(mode,busy)
        if mode then lastMode=mode end
        toggle.Text=busy and "Đang tải…"or mode and "Vũ khí: ON"or "Vũ khí: OFF"
        toggle.BackgroundColor3=mode and C.fromRGB(46,160,112)or C.fromRGB(69,58,94)
        for id,row in pairs(self.rows) do
            local selected=id==(mode or "wood")
            row.button.Text=selected and (busy and "TẢI…" or "ĐÃ CHỌN") or "SELECT"
            row.button.BackgroundColor3=selected and C.fromRGB(46,192,115) or C.fromRGB(115,86,255)
            row.frame.BackgroundColor3=selected and C.fromRGB(51,49,76) or C.fromRGB(39,42,57)
            row.border.Color=selected and C.fromRGB(144,118,255) or C.fromRGB(64,65,87)
            row.border.Transparency=selected and 0 or .35
        end
    end
    function picker:Open()
        if not self.alive then return end
        if api.showPage then api.showPage("weapons") end
        self:SyncRows(); self:SetSelected(api.manager.mode,false); frame.Visible=true
        if self.previewsLoaded and self.previewCatalog==api.manager.catalog then return end
        api.manager:LoadPreviews(function(id,prepared)
            if not self.alive then return end
            self:SyncRows()
            local row=self.rows[id]
            if not row then return end
            if row.preview then row.preview:Destroy(); row.preview=nil end
            row.available=prepared~=nil; row.placeholder.Visible=not prepared
            if prepared then
                local ok,view=pcall(function()
                    if prepared.icon and prepared.iconRect then
                        local image=api.Instance.new("ImageLabel")
                        image.Name="NativeWeaponPreview"
                        image.BackgroundTransparency=1; image.BorderSizePixel=0
                        image.Size=U.fromScale(1,1); image.ZIndex=row.icon.ZIndex+1
                        image.Image=prepared.icon
                        image.ImageRectOffset=prepared.iconRect.offset
                        image.ImageRectSize=prepared.iconRect.size
                        image.ScaleType=api.Enum.ScaleType.Fit
                        image.Parent=row.icon
                        return image
                    end
                    return api.renderThumbnail(prepared,row.icon)
                end)
                if ok and view then row.preview=view; row.placeholder.Visible=false
                else row.placeholder.Visible=true; row.placeholder.Text="?" end
            else row.placeholder.Text="?" end
            self:Filter()
            local definitions=api.manager:GetDefinitions()
            if id==definitions[#definitions].id then self.previewsLoaded=true; self.previewCatalog=api.manager.catalog end
        end)
    end
    function picker:Destroy() self.alive=false; frame:Destroy() end
    api.on(search:GetPropertyChangedSignal("Text"),function() picker:Filter() end)
    picker:SyncRows()
    return picker
end


return {new=createWeaponPickerLocal,thumbnail=renderWeaponThumbnail,picker=createWeaponPickerUI}
