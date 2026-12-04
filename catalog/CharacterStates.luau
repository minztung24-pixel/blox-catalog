local KitsuneSkin = require(script.Parent.KitsuneSkin)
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
function States.isRaceAccessory(item)return raceAccessories[item.Name]~=nil end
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
    local self={added={},tools={},stateSlots={},stateParents={},visuals={},hidden={},connections={},templates={},raceEpoch=0}
    local storage=game:GetService("ReplicatedStorage")
    local templateCache=storage:FindFirstChild("BloxCatalogRaceTemplates")
    if not templateCache then
        templateCache=Instance.new("Folder");templateCache.Name="BloxCatalogRaceTemplates"
        templateCache:SetAttribute("BloxCatalogOwned",true);templateCache.Parent=storage
    end
    local function readTemplates()
        table.clear(self.templates)
        for _,copy in ipairs(templateCache:GetChildren())do
            local name=raceAccessories[copy.Name];local body=copy:GetAttribute("RaceBody")
            local c0,c1=copy:GetAttribute("RaceC0"),copy:GetAttribute("RaceC1")
            if name and type(body)=="string"and typeof(c0)=="CFrame"and typeof(c1)=="CFrame"then
                self.templates[name]=self.templates[name]or {}
                table.insert(self.templates[name],{copy=copy,body=body,c0=c0,c1=c1,version=copy:GetAttribute("RaceVersion")or 1})
            end
        end
    end
    readTemplates()
    local function contextParents()
        local pg=player:FindFirstChildOfClass("PlayerGui")
        local main=pg and pg:FindFirstChild("Main")
        local hud=main and main:FindFirstChild("BottomHUDList")
        local mobile=pg and pg:FindFirstChild("MobileContextButtons")
        return hud and hud:FindFirstChild("UniversalContextButtons"),mobile and mobile:FindFirstChild("ContextButtonFrame")
    end
    function self:owns(def)
        local desktop,mobile=contextParents()
        if desktop and desktop:FindFirstChild(def.action)or mobile and mobile:FindFirstChild(def.action)then return true end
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
        label.AnchorPoint=Vector2.new(.5,1);label.Position=UDim2.fromScale(.5,1)
        local target=button:IsA("GuiButton")and button or button:FindFirstChildWhichIsA("GuiButton",true)
        if target then table.insert(self.connections,target.Activated:Connect(function()
            button:SetAttribute("Selected",not button:GetAttribute("Selected"))
            local glow=button:FindFirstChild("SelectedGlow",true)
            if glow and glow:IsA("ImageLabel")then glow.ImageTransparency=button:GetAttribute("Selected")and 0 or 1 end
        end))end
        button.Visible=true;button.Parent=parent;self.added[def.key]=button
        return true
    end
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
        self.raceEpoch+=1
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
        table.clear(self.hidden);self.selected=nil
        if not internal and self.stateSlots[6]then self:addState(6)end
    end
    local function remember(character)
        local groups={}
        local transformed=character:FindFirstChild("RaceTransformed")
        local version=transformed and transformed:IsA("BoolValue")and transformed.Value and 4 or 1
        for _,item in ipairs(character:GetChildren())do
            local race=raceAccessories[item.Name]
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
                        for _,node in ipairs(copy:GetDescendants())do
                            if node:IsA("LuaSourceContainer")or node:IsA("JointInstance")and
                                (not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(copy)or not node.Part1:IsDescendantOf(copy))then node:Destroy()
                            elseif node:IsA("BasePart")then node.Anchored=true;node.CanCollide=false;node.CanTouch=false end
                        end
                        copy:SetAttribute("RaceBody",body);copy:SetAttribute("RaceC0",c0);copy:SetAttribute("RaceC1",c1)
                        copy:SetAttribute("RaceVersion",version)
                        table.insert(saved,{copy=copy,body=body,c0=c0,c1=c1,version=version})
                        break
                    end
                end
                if #saved==0 or saved[#saved].copy~=copy then copy:Destroy()end
            end
            local previous=self.templates[name]or {};local previousVersion=previous[1]and previous[1].version or 0
            if #saved>0 and (version>previousVersion or version==previousVersion and #saved>=#previous)then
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
    end
    function self:selectRace(name)
        assert(not self.closed,"Race preview closed")
        local race=assert(States.race(name),"Unknown race");self:scanRaces()
        local character=assert(player.Character,"Wait for your character")
        local data=player:FindFirstChild("Data");local actual=data and data:FindFirstChild("Race")
        local native=States.race(self.raceProjection and self.raceProjection.original or actual and actual.Value or "Human")
        local templates=self.templates[race.name]
        assert(native and native.name==race.name or race.name=="Human"or templates and #templates>0,"Chưa tải mẫu tộc "..race.name..". Đứng gần người có tộc đó rồi Quét mẫu.")
        self:restoreRace(true)
        local epoch=self.raceEpoch
        if native and native.name==race.name then
            self.selected=race;if self.stateSlots[6]then self:addState(6)end;return true
        end
        local ok,message=pcall(function()
        for _,item in ipairs(character:GetDescendants())do
            if raceAccessories[item.Name]or item.Name=="WingV2"then
                for _,part in ipairs(item:GetDescendants())do if part:IsA("BasePart")then
                    self.hidden[part]=part.LocalTransparencyModifier;part.LocalTransparencyModifier=1
                end end
            end
        end
        for _,entry in ipairs(templates or {})do
            local body=character:FindFirstChild(entry.body);assert(body,"Race attachment body unavailable")
            local copy=entry.copy:Clone();copy:SetAttribute("BloxCatalogOwned",true)
            for _,node in ipairs(copy:GetDescendants())do
                if node:IsA("LuaSourceContainer")or node:IsA("JointInstance")and (not node.Part0 or not node.Part1 or not node.Part0:IsDescendantOf(copy)or not node.Part1:IsDescendantOf(copy))then node:Destroy()
                elseif node:IsA("BasePart")then node.Anchored=false;node.CanCollide=false;node.CanTouch=false;node.Massless=true;node.LocalTransparencyModifier=0 end
            end
            local handle=assert(copy:FindFirstChild("Handle"));handle.CFrame=body.CFrame*entry.c0*entry.c1:Inverse()
            local weld=Instance.new("Weld",handle);weld.Part0=body;weld.Part1=handle;weld.C0=entry.c0;weld.C1=entry.c1
            copy.Parent=character;table.insert(self.visuals,copy)
        end
        if race.name=="Draco"then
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
            self.raceProjection={node=actual,original=actual.Value,written=race.legacy};actual.Value=race.legacy
        end
        if self.stateSlots[6]then self:addState(6)end
        end)
        if not ok then if self.raceEpoch==epoch then self:restoreRace()end;error(message)end
        return true
    end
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
        for key,button in pairs(self.added)do button:Destroy();self.added[key]=nil end
        for _,tool in ipairs(self.tools)do tool:Destroy()end;table.clear(self.tools)
        for tool,parent in pairs(self.stateParents)do
            if tool.Parent==self.stateStash then tool.Parent=parent.Parent and parent or player:FindFirstChildOfClass("Backpack")end
        end
        table.clear(self.stateParents);table.clear(self.stateSlots)
        if self.restoreSlots then self.restoreSlots()end
        if self.stateStash then self.stateStash:Destroy();self.stateStash=nil end
    end
    table.insert(self.connections,player.CharacterRemoving:Connect(function()self:clearPermanent();self:reset()end))
    local elapsed=0
    table.insert(self.connections,game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt;if elapsed<.5 then return end;elapsed=0
        for _,def in ipairs(States.controls)do
            local button=self.added[def.key]
            if button and (not button.Parent or self:owns(def))then button:Destroy();self.added[def.key]=nil end
        end
        for part in pairs(self.hidden)do if part.Parent then part.LocalTransparencyModifier=1 end end
        if self.raceProjection and self.raceProjection.node.Value~=self.raceProjection.written then self:restoreRace()end
    end))
    function self:close()
        self.closed=true
        self:clearPermanent()
        self:reset();for _,connection in ipairs(self.connections)do connection:Disconnect()end
        -- Keep captured anatomy across Catalog reloads; never replace V4 with a base sample.
    end
    return self
end
return States
