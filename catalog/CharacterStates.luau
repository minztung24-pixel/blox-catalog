local KitsuneSkin = require(script.Parent.KitsuneSkin)
local CharacterControls = require(script.Parent.CharacterControls)
local PortableModels = require(script.Parent.PortableModels)
local States={}
States.controls={
    {key="T",name="Race Ability",action="BoundActionRaceAbility",order=1,offset=Vector2.new(321,0)},
    {key="J",name="Aura",action="BoundActionBuso",order=3,offset=Vector2.new(107,107),ids={1445}},
    {key="E",name="Instinct",action="BoundActionKen",order=4,offset=Vector2.new(0,107),ids={1458,1459}},
    {key="R",name="Flash Step",action="BoundActionSoru",order=5,offset=Vector2.new(0,0),ids={1460}},
}
States.races={
    {id=1461,name="Human",legacy="Human",ability="Last Resort"},
    {id=1462,name="Rabbit",legacy="Mink",ability="Agility"},
    {id=1463,name="Shark",legacy="Fishman",ability="Water Body"},
    {id=1464,name="Angel",legacy="Skypiea",ability="Heavenly Blood"},
    {id=1465,name="Ghoul",legacy="Ghoul",ability="Heightened Senses"},
    {id=1466,name="Cyborg",legacy="Cyborg",ability="Energy Core"},
    {id=1467,name="Draco",legacy="Draco",ability="Primordial Reign"},
}
States.stateIds={Awakening=1237,["Summon Sea Beast"]=1158,["Last Resort"]=1152,Agility=1153,
    ["Water Body"]=1154,["Heavenly Blood"]=1155,["Heightened Senses"]=1179,["Energy Core"]=1196,["Primordial Reign"]=1263}
function States.race(name)
    for _,race in ipairs(States.races)do if race.name==name or race.legacy==name then return race end end
end
function States.statusTools(name)
    local race=States.race(name)
    return race and {"Awakening",race.ability,"Summon Sea Beast"}or {}
end
function States.missingControls(owned,added)
    local result={}
    for _,def in ipairs(States.controls)do
        if not owned(def)and not (added and added[def.key])then table.insert(result,def)end
    end
    return result
end

local raceAccessories={MinkAccessory="Rabbit",FishmanAccessory="Shark",SkypieaAccessory="Angel",
    GhoulAccessory="Ghoul",CyborgAccessory="Cyborg",DracoAccessory="Draco"}
function States.isRaceAccessory(item)return raceAccessories[item.Name]~=nil or item.Name=="WingV2"and item:IsA("Model")end
function States.pruneRace(character,race)
    for _,item in ipairs(character:GetDescendants())do
        local owner=raceAccessories[item.Name]or item.Name=="WingV2"and item:IsA("Model")and "Draco"
        if owner and owner~=race then item:Destroy()end
    end
end
States.dracoColors={{id="Black",name="Vàng · viền đen"},{id="Green",name="Vàng · viền xanh"}}
function States.startEmbers(root,effect,world)
    local before={}
    for _,node in ipairs(world:GetChildren())do before[node]=true end
    local failure
    local worker=task.spawn(function()
        local ok,message=pcall(effect,{Root=root})
        if not ok then failure=message end
    end)
    local self={folders={}}
    for _,node in ipairs(world:GetChildren())do
        if not before[node]and node:IsA("Folder")then
            node.Name="BloxCatalogKitsuneEmbers";node:SetAttribute("BloxCatalogOwned",true)
            table.insert(self.folders,node)
        end
    end
    function self:close()
        if self.closed then return end;self.closed=true
        pcall(task.cancel,worker)
        for _,folder in ipairs(self.folders)do folder:Destroy()end
    end
    if failure or #self.folders~=1 then
        self:close();error(failure or "Native Kitsune embers did not create a visual container")
    end
    return self
end
function States.attachment(weld,character)
    if not weld:IsA("JointInstance")or not weld.Part0 or not weld.Part1 then return end
    if weld.Part0.Parent==character then return weld.Part0.Name,weld.C0,weld.C1 end
    if weld.Part1.Parent==character then return weld.Part1.Name,weld.C1,weld.C0 end
end
function States.savedDracoEntry(item,metadata)
    local body,handle
    if item.Name=="DracoAccessory"and item:IsA("Accoutrement")then body,handle="Head","Handle"
    elseif item.Name=="WingV2"and item:IsA("Model")then body,handle="UpperTorso","RootPart"
    else return end
    local part=item:FindFirstChild(handle)
    if not part or not part:IsA("BasePart")then return end
    local c0,c1=item:GetAttribute("RaceC0"),item:GetAttribute("RaceC1")
    if typeof(c0)~="CFrame"or typeof(c1)~="CFrame"then
        for _,joint in ipairs(item:GetDescendants())do if joint:IsA("JointInstance")then
            if joint.Part1==part and (not joint.Part0 or not joint.Part0:IsDescendantOf(item))then c0,c1=joint.C0,joint.C1;break
            elseif joint.Part0==part and (not joint.Part1 or not joint.Part1:IsDescendantOf(item))then c0,c1=joint.C1,joint.C0;break end
        end end
    end
    if (typeof(c0)~="CFrame"or typeof(c1)~="CFrame")and metadata and metadata.body==body and metadata.handle==handle then
        local function frame(values)
            if type(values)~="table"or #values~=12 then return end
            for _,v in ipairs(values)do if type(v)~="number"or v~=v or math.abs(v)>10000 then return end end
            return CFrame.new(table.unpack(values))
        end
        c0,c1=frame(metadata.c0),frame(metadata.c1)
    end
    if typeof(c0)~="CFrame"or typeof(c1)~="CFrame"then return end
    local version=item:GetAttribute("RaceVersion")or metadata and metadata.version or 1
    return {body=body,handle=handle,c0=c0,c1=c1,version=version==4 and 4 or 1}
end
function States.colorDraco(model,palette)
    for name,definition in pairs(palette)do
        local part=model:FindFirstChild(name,true)
        if part and part:IsA("BasePart")then
            for key,value in pairs(definition.Properties or {})do if key=="Color"or key=="Material"then part[key]=value end end
            local surface=part:FindFirstChildOfClass("SurfaceAppearance")
            local tint=definition.Children and definition.Children.SurfaceAppearance
            if surface and tint and tint.Properties.Color then surface.Color=tint.Properties.Color end
        end
    end
end
function States.hornAttachment(copy,head,factor)
    local handle=assert(copy:FindFirstChild("Handle"),"Draco horns have no handle")
    handle.Size*=factor
    for _,node in ipairs(handle:GetChildren())do
        if node:IsA("Attachment")then node.CFrame=CFrame.new(node.Position*factor)*node.CFrame.Rotation
        elseif node:IsA("SpecialMesh")then node.Scale*=factor end
    end
    local hat,anchor=handle:FindFirstChild("HatAttachment"),head:FindFirstChild("HatAttachment")
    if hat and anchor then return anchor.CFrame,hat.CFrame end
end
local function cleanRaceCopy(copy)
    local nodes=copy:GetDescendants();table.insert(nodes,copy)
    for _,node in ipairs(nodes)do
        for _,tag in ipairs(game.CollectionService:GetTags(node))do game.CollectionService:RemoveTag(node,tag)end
        if node:IsA("LuaSourceContainer")then node:Destroy()
        elseif node:IsA("JointInstance")or node:IsA("WeldConstraint")or node:IsA("AnimationConstraint")then
            if not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(copy)or not node.Part1:IsDescendantOf(copy)then node:Destroy()end
        elseif node:IsA("BasePart")then node.Anchored=true;node.CanCollide=false;node.CanTouch=false;node.CanQuery=false end
    end
end
local modules=setmetatable({},{__mode="k"})
local function cached(node)
    assert(node,"Native preview resource unavailable")
    if modules[node]then return modules[node]end
    local result
    local worker=task.spawn(function()result=table.pack(pcall(require,node))end)
    local deadline=os.clock()+3
    while not result and os.clock()<deadline do task.wait(.03)end
    if not result then pcall(task.cancel,worker);error("Native resource timed out: "..node.Name)end
    assert(result[1],result[2]);modules[node]=result[2];return result[2]
end
function States.new(player)
    local self={added={},tools={},stateSlots={},stateParents={},visuals={},hidden={},hiddenModels={},connections={},templates={},raceEpoch=0,dracoColor="Black"}
    self.actionPrefix="BloxCatalogContext_"..game.HttpService:GenerateGUID(false).."_"
    local storage=game:GetService("ReplicatedStorage")
    local templateCache=storage:FindFirstChild("BloxCatalogRaceTemplates")
    if not templateCache then
        templateCache=Instance.new("Folder");templateCache.Name="BloxCatalogRaceTemplates"
        templateCache:SetAttribute("BloxCatalogOwned",true);templateCache.Parent=storage
    end
    local function readTemplates()
        table.clear(self.templates)
        for _,copy in ipairs(templateCache:GetChildren())do
            local name=raceAccessories[copy.Name]or copy.Name=="WingV2"and "Draco";local body=copy:GetAttribute("RaceBody")
            local c0,c1=copy:GetAttribute("RaceC0"),copy:GetAttribute("RaceC1")
            if name and type(body)=="string"and typeof(c0)=="CFrame"and typeof(c1)=="CFrame"then
                self.templates[name]=self.templates[name]or {}
                table.insert(self.templates[name],{copy=copy,body=body,c0=c0,c1=c1,handle=copy:GetAttribute("RaceHandle")or "Handle",version=copy:GetAttribute("RaceVersion")or 1,scale=copy:GetAttribute("RaceScale")})
            end
        end
    end
    readTemplates()
    local function loadSavedDraco()
        local hasHorns=false
        for _,entry in ipairs(self.templates.Draco or {})do if entry.copy.Name=="DracoAccessory"then hasHorns=true end end
        for _,entry in ipairs(self.templates.Draco or {})do if entry.copy.Name=="WingV2"then
            local plate=entry.copy:FindFirstChild("Cube.007")
            local surface=plate and plate:FindFirstChildOfClass("SurfaceAppearance")
            if surface and entry.copy:GetAttribute("RaceWingPalette")~="Black"then
                States.colorDraco(entry.copy,cached(storage.Assets.SkinnedRigs.Wings.DracoWings).Black)
                entry.copy:SetAttribute("RaceWingPalette","Black")
            end
            if hasHorns then return end
        end end
        local bundledOk,bundled=pcall(PortableModels.load,"draco")
        if bundledOk then
            for _,copy in ipairs(bundled:GetChildren())do
                local old=templateCache:FindFirstChild(copy.Name)
                if old and (typeof(old:GetAttribute("RaceC0"))~="CFrame"or typeof(old:GetAttribute("RaceC1"))~="CFrame")then old:Destroy();old=nil end
                if not old then copy.Parent=templateCache end
            end
            bundled:Destroy();readTemplates()
            if self.templates.Draco and #self.templates.Draco>=2 then return end
        else self.savedRaceError=tostring(bundled)end
        local indexFile="blox-catalog-saved-draco-index.json"
        if type(isfile)~="function"or type(readfile)~="function"or type(getcustomasset)~="function"or not isfile(indexFile)then return end
        local objects
        local ok,message=pcall(function()
            local raw=readfile(indexFile);assert(#raw<=64*1024,"Chỉ mục Draco quá lớn")
            local index=game.HttpService:JSONDecode(raw)
            assert(type(index)=="table"and index.schemaVersion==1 and type(index.file)=="string"
                and index.file:match("^blox%-catalog%-saved%-draco%-[%x%-]+%.rbxm$")and isfile(index.file),"Chỉ mục mẫu Draco không hợp lệ")
            assert(#readfile(index.file)<=4*1024*1024,"File Draco quá lớn")
            objects=game:GetObjects(getcustomasset(index.file))
            assert(#objects==1 and #objects[1]:GetDescendants()<=2000,"File Draco không hợp lệ")
            local candidates={}
            for _,item in ipairs(objects[1]:GetChildren())do
                local metadata;for _,row in ipairs(index.parts or {})do if row.name==item.Name then metadata=row end end
                local entry=States.savedDracoEntry(item,metadata)
                if entry then candidates[item.Name]={item=item,entry=entry}end
            end
            assert(candidates.DracoAccessory and candidates.WingV2,"File Draco thiếu sừng hoặc cánh")
            for name,candidate in pairs(candidates)do
                if not templateCache:FindFirstChild(name)then
                    local copy=candidate.item:Clone();local entry=candidate.entry;cleanRaceCopy(copy)
                    if name=="WingV2"then
                        local palettes=cached(storage.Assets.SkinnedRigs.Wings.DracoWings)
                        States.colorDraco(copy,assert(palettes[index.color or "Black"],"Màu cánh Draco không hợp lệ"))
                        copy:SetAttribute("RaceWingPalette",index.color or "Black")
                    end
                    copy:SetAttribute("RaceBody",entry.body);copy:SetAttribute("RaceHandle",entry.handle)
                    copy:SetAttribute("RaceC0",entry.c0);copy:SetAttribute("RaceC1",entry.c1);copy:SetAttribute("RaceVersion",entry.version)
                    copy.Parent=templateCache
                end
            end
        end)
        for _,node in ipairs(objects or {})do node:Destroy()end
        self.savedRaceError=not ok and tostring(message)or nil
        readTemplates()
    end
    local function contextParents()
        local pg=player:FindFirstChildOfClass("PlayerGui")
        local main=pg and pg:FindFirstChild("Main")
        local hud=main and main:FindFirstChild("BottomHUDList")
        local mobile=pg and pg:FindFirstChild("MobileContextButtons")
        return hud and hud:FindFirstChild("UniversalContextButtons"),mobile and mobile:FindFirstChild("ContextButtonFrame")
    end
    function self:owns(def)
        local desktop,mobile=contextParents()
        for _,parent in pairs({desktop,mobile})do
            local button=parent:FindFirstChild(def.action)
            if button and not button:GetAttribute("BloxCatalogOwned")then return true end
        end
        local serviceNode=storage:FindFirstChild("ItemReplicationService")
        local ok,service=pcall(cached,serviceNode)
        if ok then for _,id in ipairs(def.ids or {})do
            if service:ReadItem(service.KEYS.IS_OWNED,id,nil)==true then return true end
        end end
        return false
    end
    function self:missing()return States.missingControls(function(def)return self:owns(def)end,self.added)end
    function self:addControl(def)
        if self:owns(def)or self.added[def.key]then return false end
        local parent=contextParents();assert(parent,"Wait for the native hotbar")
        local controllers=storage:FindFirstChild("Controllers")
        local ui=controllers and controllers:FindFirstChild("UI")
        local mobile=ui and ui:FindFirstChild("MobileUIController")
        local template=mobile and mobile:FindFirstChild("UniversalContextButtonTemplate")
        assert(template,"Native context-button template unavailable")
        local button=template:Clone();button.Name="BloxCatalogContext_"..def.key
        button:SetAttribute("BloxCatalogOwned",true);button.LayoutOrder=def.order
        local icon=assert(button:FindFirstChild("Icon",true));icon.Image="rbxassetid://16930268184"
        icon.ImageRectSize=Vector2.new(107,107);icon.ImageRectOffset=def.offset;icon.Size=UDim2.fromScale(.65,.6)
        local label=assert(button:FindFirstChild("Label",true));label.Text=def.key
        for _,node in ipairs(button:GetDescendants())do
            if node:IsA("TextLabel")and (node.Name=="HotkeyLabel"or node.Parent.Name=="HotkeyLabel")then node.Text=def.key;node.Visible=true end
            if node.Name=="HotkeyIcon"and node:IsA("GuiObject")then node.Visible=false end
        end
        label.AnchorPoint=Vector2.new(.5,1);label.Position=UDim2.fromScale(.5,1)
        local target=button:IsA("GuiButton")and button or button:FindFirstChildWhichIsA("GuiButton",true)
        if target then table.insert(self.connections,target.Activated:Connect(function()
            local ok,selected=pcall(self.activateControl,self,def.key)
            if not ok then button:SetAttribute("BloxCatalogControlError",tostring(selected));return end
            button:SetAttribute("Selected",selected)
            local glow=button:FindFirstChild("SelectedGlow",true)
            if glow and glow:IsA("ImageLabel")then glow.ImageTransparency=button:GetAttribute("Selected")and 0 or 1 end
        end))end
        button.Visible=true;button.Parent=parent;self.added[def.key]=button
        local action=self.actionPrefix..def.key
        game.ContextActionService:BindActionAtPriority(action,function(_,state)
            if state~=Enum.UserInputState.Begin or game.UserInputService:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
            if not self.added[def.key]then return Enum.ContextActionResult.Pass end
            local ok,selected=pcall(self.activateControl,self,def.key)
            if ok then button:SetAttribute("Selected",selected)else button:SetAttribute("BloxCatalogControlError",tostring(selected))end
            return Enum.ContextActionResult.Sink
        end,false,10002,Enum.KeyCode[def.key])
        return true
    end
    function self:activateControl(key)
        if not self.controlPreview then self.controlPreview=CharacterControls.new(player,function()return self:currentRace()end)end
        return self.controlPreview:activate(key)
    end
    game.ContextActionService:BindActionAtPriority(self.actionPrefix.."Race",function(_,state)
        if state~=Enum.UserInputState.Begin or not self.raceProjection or self.added.T or game.UserInputService:GetFocusedTextBox()then return Enum.ContextActionResult.Pass end
        local ok,message=pcall(self.activateControl,self,"T")
        if not ok and player.Character then player.Character:SetAttribute("BloxCatalogControlError",tostring(message))end
        return Enum.ContextActionResult.Sink
    end,false,10003,Enum.KeyCode.T,Enum.KeyCode.DPadUp)
    function self:addMissing()
        local count=0
        for _,def in ipairs(self:missing())do if self:addControl(def)then count+=1 end end
        return count
    end
    function self:currentRace()
        if self.selected then return self.selected end
        local data=player:FindFirstChild("Data");local race=data and data:FindFirstChild("Race")
        return States.race(race and race.Value or "Human")
    end
    function self:addState(slot)
        assert(not self.closed,"State preview closed")
        assert(slot>=5 and slot<=7 and slot%1==0,"State slots are 5, 6, 7")
        if self.snapshotSlots then self.snapshotSlots()end
        local backpack=assert(player:FindFirstChildOfClass("Backpack"),"Wait for Backpack")
        local name=States.statusTools(self:currentRace().name)[slot-4]
        local old=self.stateSlots[slot]
        if old and old.Parent and old.Name==name then return false end
        if old and old:GetAttribute("BloxCatalogState")then
            old:Destroy();local index=table.find(self.tools,old);if index then table.remove(self.tools,index)end
        end
        if not self.stateStash then
            self.stateStash=Instance.new("Folder",player:FindFirstChildOfClass("PlayerGui"));self.stateStash.Name="BloxCatalogStateStash"
        end
        if slot==6 then
            for _,root in pairs({backpack,player.Character})do for _,tool in ipairs(root:GetChildren())do
                if tool:IsA("Tool")and tool.Name~=name then
                    for _,race in ipairs(States.races)do if tool.Name==race.ability and not tool:GetAttribute("BloxCatalogState")then
                        self.stateParents[tool]=self.stateParents[tool]or tool.Parent;tool.Parent=self.stateStash
                    end end
                end
            end end
        end
        local tool=backpack:FindFirstChild(name)or player.Character and player.Character:FindFirstChild(name)or self.stateStash:FindFirstChild(name)
        local owned=false
        if not tool then
            tool=Instance.new("Tool");tool.Name=name;tool.RequiresHandle=false;tool.CanBeDropped=false
            tool.Enabled=false;tool.ManualActivationOnly=true;tool:SetAttribute("BloxCatalogOwned",true)
            tool:SetAttribute("ItemId",assert(States.stateIds[name],"Unknown native state Tool"))
            tool:SetAttribute("BloxCatalogState",true);table.insert(self.tools,tool);owned=true
        end
        tool.Parent=backpack
        if self.placeTool then
            local ok,message=pcall(self.placeTool,tool,slot)
            if not ok then if owned then tool:Destroy()end;error(message)end
        end
        self.stateSlots[slot]=tool
        if slot==6 and tool.Name~=self:currentRace().ability then return self:addState(6)end
        return true
    end
    function self:addStateTools()
        local count=0
        for slot=5,7 do if self:addState(slot)then count+=1 end end
        return count
    end
    function self:restoreRace(internal)
        if self.controlPreview then self.controlPreview:clearRace()end
        self.raceEpoch+=1
        self.selected=nil
        local projected=self.raceProjection
        if projected and projected.node.Parent and projected.node.Value==projected.written then projected.node.Value=projected.original end
        self.raceProjection=nil
        local wings=self.wingProjection
        if wings and wings.character.Parent and wings.character:GetAttribute("Accessory_DracoWings")==true then
            wings.character:SetAttribute("Accessory_DracoWings",wings.original)
        end
        self.wingProjection=nil
        for _,item in ipairs(self.visuals)do item:Destroy()end;table.clear(self.visuals)
        for part,value in pairs(self.hidden)do if part.Parent then part.LocalTransparencyModifier=value end end
        local data=player:FindFirstChild("Data");local actual=data and data:FindFirstChild("Race")
        local native=States.race(actual and actual.Value or "Human")
        for model,saved in pairs(self.hiddenModels)do if model.Parent then
            local owner=raceAccessories[model.Name]or model.Name=="WingV2"and "Draco"
            if saved.generated and owner and native and owner~=native.name then model:Destroy()
            else model:SetAttribute("BloxCatalogVisualHidden",saved.value)end
        end end
        table.clear(self.hiddenModels)
        self.raceOriginalItems=nil
        table.clear(self.hidden);self.selected=nil
        if player.Character and actual and native then States.pruneRace(player.Character,native.name)end
        if not internal and self.stateSlots[6]then self:addState(6)end
    end
    function self:hideRaceItem(item)
        if not States.isRaceAccessory(item)or item:GetAttribute("BloxCatalogOwned")then return end
        if not self.hiddenModels[item]then self.hiddenModels[item]={value=item:GetAttribute("BloxCatalogVisualHidden"),generated=self.raceOriginalItems and not self.raceOriginalItems[item]}end
        item:SetAttribute("BloxCatalogVisualHidden",true)
        for _,part in ipairs(item:GetDescendants())do if part:IsA("BasePart")then
            if self.hidden[part]==nil then self.hidden[part]=part.LocalTransparencyModifier end
            part.LocalTransparencyModifier=1
        end end
    end
    function self:setDracoColor(color)
        assert(color=="Black"or color=="Green","Màu cánh Draco không hợp lệ")
        local palette=assert(cached(storage.Assets.SkinnedRigs.Wings.DracoWings)[color],"Chưa tải màu cánh Draco")
        self.dracoColor=color
        for _,copy in ipairs(self.visuals)do if copy.Name=="WingV2"then States.colorDraco(copy,palette)end end
        return true
    end
    local function remember(character)
        local groups={}
        local transformed=character:FindFirstChild("RaceTransformed")
        local version=transformed and transformed:IsA("BoolValue")and transformed.Value and 4 or 1
        for _,item in ipairs(character:GetDescendants())do
            local race=raceAccessories[item.Name]or item.Name=="WingV2"and item:IsA("Model")and "Draco"
            if race and not item:GetAttribute("BloxCatalogOwned")then
                groups[race]=groups[race]or {};table.insert(groups[race],item)
            end
        end
        for name,items in pairs(groups)do
            local saved={}
            for _,item in ipairs(items)do
                local flag=item.Archivable;item.Archivable=true;local copy=item:Clone();item.Archivable=flag
                for _,weld in ipairs(item:GetDescendants())do
                    local body,c0,c1=States.attachment(weld,character)
                    if body then
                        cleanRaceCopy(copy)
                        copy:SetAttribute("RaceBody",body);copy:SetAttribute("RaceC0",c0);copy:SetAttribute("RaceC1",c1)
                        copy:SetAttribute("RaceVersion",version)
                        local root=character:FindFirstChild("HumanoidRootPart")
                        local scale=root and root.Size.Y/2 or 1;copy:SetAttribute("RaceScale",scale)
                        local handle=item.Name=="WingV2"and "RootPart"or "Handle";copy:SetAttribute("RaceHandle",handle)
                        table.insert(saved,{copy=copy,body=body,c0=c0,c1=c1,handle=handle,version=version,scale=scale})
                        break
                    end
                end
                if #saved==0 or saved[#saved].copy~=copy then copy:Destroy()end
            end
            local previous=self.templates[name]or {};local previousVersion=previous[1]and previous[1].version or 0
            if name=="Draco"then
                for _,entry in ipairs(saved)do
                    local index;for i,old in ipairs(previous)do if old.copy.Name==entry.copy.Name then index=i;break end end
                    if not index or entry.version>=(previous[index].version or 1)then
                        if index then previous[index].copy:Destroy();previous[index]=entry else table.insert(previous,entry)end
                        entry.copy.Parent=templateCache
                    else entry.copy:Destroy()end
                end
                self.templates[name]=previous
            elseif #saved>0 and (version>previousVersion or version==previousVersion and #saved>=#previous)then
                for _,old in ipairs(self.templates[name]or {})do old.copy:Destroy()end
                for _,entry in ipairs(saved)do entry.copy.Parent=templateCache end
                self.templates[name]=saved
            else
                for _,entry in ipairs(saved)do entry.copy:Destroy()end
            end
        end
    end
    function self:scanRaces()
        readTemplates()
        for _,other in ipairs(game:GetService("Players"):GetPlayers())do if other.Character then remember(other.Character)end end
        loadSavedDraco()
    end
    function self:selectRace(name)
        assert(not self.closed,"Race preview closed")
        local race=assert(States.race(name),"Unknown race");self:scanRaces()
        local character=assert(player.Character,"Wait for your character")
        local data=player:FindFirstChild("Data");local actual=data and data:FindFirstChild("Race")
        local native=States.race(self.raceProjection and self.raceProjection.original or actual and actual.Value or "Human")
        local templates=self.templates[race.name]
        assert(native and native.name==race.name or race.name=="Human"or templates and #templates>0,
            race.name=="Draco"and self.savedRaceError or "Chưa tải mẫu tộc "..race.name..". Đứng gần người có tộc đó rồi Quét mẫu.")
        self:restoreRace(true)
        local epoch=self.raceEpoch
        if native and native.name==race.name and race.name~="Draco"then
            self.selected=race;if self.stateSlots[6]then self:addState(6)end;return true
        end
        local ok,message=pcall(function()
        self.raceOriginalItems={}
        for _,item in ipairs(character:GetDescendants())do if States.isRaceAccessory(item)then self.raceOriginalItems[item]=true end end
        for _,item in ipairs(character:GetDescendants())do
            self:hideRaceItem(item)
        end
        local savedWings=false
        for _,entry in ipairs(templates or {})do
            local body=character:FindFirstChild(entry.body);assert(body,"Race attachment body unavailable")
            local copy=entry.copy:Clone();copy:SetAttribute("BloxCatalogOwned",true)
            cleanRaceCopy(copy)
            for _,node in ipairs(copy:GetDescendants())do
                if node:IsA("LuaSourceContainer")or node:IsA("JointInstance")and (not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(copy)or not node.Part1:IsDescendantOf(copy))then node:Destroy()
                elseif node:IsA("BasePart")then node.Anchored=false;node.CanCollide=false;node.CanTouch=false;node.Massless=true;node.LocalTransparencyModifier=0 end
            end
            local c0,c1=entry.c0,entry.c1
            if copy.Name=="DracoAccessory"then
                -- shortcut: legacy captures keep their size until a live Draco supplies RaceScale.
                local factor=type(entry.scale)=="number"and entry.scale>0 and entry.scale<math.huge and character.HumanoidRootPart.Size.Y/2/entry.scale or 1
                local hat0,hat1=States.hornAttachment(copy,body,factor);c0,c1=hat0 or c0,hat1 or c1
            end
            local handle=assert(copy:FindFirstChild(entry.handle or "Handle"));handle.CFrame=body.CFrame*c0*c1:Inverse()
            local weld=Instance.new("Weld",handle);weld.Part0=body;weld.Part1=handle;weld.C0=c0;weld.C1=c1
            copy.Parent=character;table.insert(self.visuals,copy)
            if copy.Name=="WingV2"then
                savedWings=true
                States.colorDraco(copy,cached(storage.Assets.SkinnedRigs.Wings.DracoWings)[self.dracoColor])
                local idle=copy:FindFirstChild("Idle",true);local controller=copy:FindFirstChildOfClass("AnimationController")
                if idle and idle:IsA("Animation")and controller then
                    local animator=controller:FindFirstChildOfClass("Animator")or Instance.new("Animator",controller)
                    local track=animator:LoadAnimation(idle);track.Looped=true;track:Play(.15)
                end
            end
        end
        if race.name=="Draco"and not savedWings then
            assert(not character.UpperTorso:FindFirstChild("WingV2"),"Bộ cánh gốc đang hoạt động; khôi phục trạng thái trước khi xem Draco")
            self.wingProjection={character=character,original=character:GetAttribute("Accessory_DracoWings")}
            character:SetAttribute("Accessory_DracoWings",true)
            local deadline=os.clock()+4
            while self.raceEpoch==epoch and character==player.Character and character.Parent and not character.UpperTorso:FindFirstChild("WingV2")and os.clock()<deadline do task.wait(.03)end
            assert(self.raceEpoch==epoch and not self.closed,"Race preview replaced")
            assert(character.UpperTorso:FindFirstChild("WingV2"),"Game chưa tải xong bộ cánh Draco")
        end
        self.selected=race
        if actual and actual.Value~=race.legacy then
            -- Preview state must not trigger the game's real race accessory controller.
            self.raceProjection={node=actual,original=actual.Value,written=actual.Value}
        end
        if self.stateSlots[6]then self:addState(6)end
        end)
        if not ok then if self.raceEpoch==epoch then self:restoreRace()end;error(message)end
        return true
    end
    local function watchRace(character)
        if self.raceWatcher then self.raceWatcher:Disconnect()end
        self.raceWatcher=character.DescendantAdded:Connect(function(node)
            if not self.selected then return end
            local item=node
            while item and item~=character do
                if States.isRaceAccessory(item)then self:hideRaceItem(item);break end
                item=item.Parent
            end
        end)
    end
    if player.Character then watchRace(player.Character)end
    table.insert(self.connections,player.CharacterAdded:Connect(watchRace))
    function self:clearPermanent()
        if self.tailSync then self.tailSync:Disconnect();self.tailSync=nil end
        if self.combat then self.combat:detach()end
        if self.magnetCombat then self.magnetCombat:detach()end
        if self.embers then self.embers:close();self.embers=nil end
        for _,item in ipairs(self.tails or {})do item:Destroy()end;self.tails=nil
        if self.skin then self.skin:close();self.skin=nil end
    end
    function self:permanent(name,tool,metadata)
        self:clearPermanent()
        if name=="Magnet-Magnet"and tool and tool:GetAttribute("BloxCatalogSkinId")==1538 then
            assert(self.magnetCombat,"Arcsteel preview unavailable"):attach(tool,metadata);return
        end
        if name~="Kitsune-Kitsune"then return end
        if tool and tool:GetAttribute("BloxCatalogSkinId")==1046 then self.skin=KitsuneSkin.new(storage)end
        if self.combat and tool then self.combat:attach(tool,metadata,self.skin)end
        local character=assert(player.Character)
        for i=1,3 do if character:FindFirstChild("KitsuneTail"..i)then return end end
        local effects=storage:FindFirstChild("EffectContainer");local kitsune=effects and effects:FindFirstChild("Kitsune")
        local tail=cached(kitsune and kitsune:FindFirstChild("Tail"))
        local embers=cached(kitsune and kitsune:FindFirstChild("Embers"))
        for i=1,3 do if character:FindFirstChild("KitsuneTail"..i)then return end end
        self.tails={}
        local function update(count,full,transformed)
            if self.embers and (not full or transformed)then self.embers:close();self.embers=nil end
            local ids={};if not transformed then for i=1,count do table.insert(ids,i)end end
            if #self.tails~=#ids then
                for _,model in ipairs(self.tails)do if model.Parent then model:Destroy()end end;table.clear(self.tails)
                tail({Root=character.HumanoidRootPart,Ids=ids,Tool=tool})
                for i=1,3 do local model=character:FindFirstChild("KitsuneTail"..i)
                    if model then
                        model:SetAttribute("BloxCatalogOwned",true);table.insert(self.tails,model)
                        if self.skin then self.skin:recolor(model)end
                    end
                end
            end
            if full and not transformed and not self.embers then
                self.embers=States.startEmbers(character.HumanoidRootPart,embers,workspace._WorldOrigin)
                if self.skin then for _,folder in ipairs(self.embers.folders)do self.skin:recolor(folder)end end
            end
        end
        local ok,message=pcall(update,3,true,false)
        if ok and self.combat and tool then self.combat.onStateChanged=update end
        if not ok then self:clearPermanent();error(message)end
        self.tailSync=game:GetService("RunService").RenderStepped:Connect(function()
            local target=self.combat and self.combat:displayCharacter()or character
            local torso=target and target:FindFirstChild("LowerTorso")
            if not torso then return end
            for _,model in ipairs(self.tails or {})do
                local root=model:FindFirstChild("RootPart");local weld=root and root:FindFirstChild("Weld")
                if weld and weld:IsA("JointInstance")and weld.Part0~=torso then weld.Part0=torso end
            end
        end)
    end
    function self:reset()
        self:restoreRace(true)
        if self.controlPreview then self.controlPreview:reset()end
        for _,def in ipairs(States.controls)do game.ContextActionService:UnbindAction(self.actionPrefix..def.key)end
        for key,button in pairs(self.added)do button:Destroy();self.added[key]=nil end
        for _,tool in ipairs(self.tools)do tool:Destroy()end;table.clear(self.tools)
        for tool,parent in pairs(self.stateParents)do
            if tool.Parent==self.stateStash then tool.Parent=parent.Parent and parent or player:FindFirstChildOfClass("Backpack")end
        end
        table.clear(self.stateParents);table.clear(self.stateSlots)
        if self.restoreSlots then self.restoreSlots()end
        if self.stateStash then self.stateStash:Destroy();self.stateStash=nil end
    end
    table.insert(self.connections,player.CharacterRemoving:Connect(function()
        self:clearPermanent();self:reset()
        for _,combat in pairs({self.swordCombat,self.meleeCombat,self.gunCombat})do combat:detach()end
    end))
    local elapsed=0
    self.contextSaved={}
    table.insert(self.connections,game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt;if elapsed<.5 then return end;elapsed=0
        local desktop=contextParents()
        local dodge=desktop and desktop:FindFirstChild("BoundActionDodge")
        if dodge then
            if not self.contextSaved[dodge]then self.contextSaved[dodge]={visible=dodge.Visible}end
            dodge.Visible=false
        end
        for _,def in ipairs(States.controls)do
            local button=self.added[def.key]
            if button and (not button.Parent or self:owns(def))then button:Destroy();self.added[def.key]=nil;game.ContextActionService:UnbindAction(self.actionPrefix..def.key)end
        end
        for part in pairs(self.hidden)do if part.Parent then part.LocalTransparencyModifier=1 end end
        if self.raceProjection and self.raceProjection.node.Value~=self.raceProjection.written then self:restoreRace()end
    end))
    function self:close()
        self.closed=true
        game.ContextActionService:UnbindAction(self.actionPrefix.."Race")
        if self.raceWatcher then self.raceWatcher:Disconnect();self.raceWatcher=nil end
        if self.swordCombat then self.swordCombat:close()end
        if self.meleeCombat then self.meleeCombat:close()end
        if self.gunCombat then self.gunCombat:close()end
        self:clearPermanent()
        self:reset();for _,connection in ipairs(self.connections)do connection:Disconnect()end
        for node,saved in pairs(self.contextSaved)do if node.Parent then node.Visible=saved.visible end end
        -- Keep captured anatomy across Catalog reloads; never replace V4 with a base sample.
    end
    return self
end
return States
