local NativeTrade={}

function NativeTrade.borderSize(loudness)
    return 2+loudness/1000*88
end

local function comma(value)
    local text=tostring(math.floor(value))
    return text:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
end

function NativeTrade.evaluate(offers)
    local totals,reducer,special={0,0},0,false
    for side=1,2 do for _,row in ipairs(offers[side])do
        totals[side]+=row.price;reducer+=row.reducer;special=special or row.special
    end end
    local difference=1-math.min(totals[1],totals[2])/math.max(totals[1],totals[2],.01)
    local limit=math.min(1,.4+reducer)
    local empty=#offers[1]+#offers[2]==0
    return {totals=totals,difference=difference,limit=limit,differencePercent=math.ceil(difference*100),
        limitPercent=math.min(100,math.ceil(reducer*100+40)),special=special,valid=not empty and difference<=limit,
        message=empty and "Trade must have at least 1 item."or difference>limit and "The value difference between the two offers is too high."or "Ready to trade."}
end

local rarityOrder={Common=1,Uncommon=2,Rare=3,Legendary=4,Mythical=5}
function NativeTrade.plans(offers,inventory,revision)
    local current=NativeTrade.evaluate(offers)
    local slots=4-#offers[2]
    if #offers[1]==0 or slots<=0 or current.valid then return {}end
    local candidates={}
    for _,row in ipairs(inventory)do
        if row.item.category~="Fruit Skins"and row.count>0 then table.insert(candidates,row)end
    end
    table.sort(candidates,function(a,b)return a.price==b.price and a.id<b.id or a.price<b.price end)
    local baseReducer=0
    for side=1,2 do for _,row in ipairs(offers[side])do baseReducer+=row.reducer end end
    local own,peer=current.totals[1],current.totals[2]
    local function less(a,b)
        if a.price~=b.price then return a.price<b.price end
        if #a.items~=#b.items then return #a.items<#b.items end
        return a.id<b.id
    end
    for ceiling=1,6 do
        local pool,maxPrice,maxReducer={},0,0
        for _,row in ipairs(candidates)do
            if (rarityOrder[row.item.rarity]or 6)<=ceiling then
                table.insert(pool,row);maxPrice=math.max(maxPrice,row.price);maxReducer=math.max(maxReducer,row.reducer)
            end
        end
        local results,selected,used={},{},{}
        local function search(start,price,reducer)
            local value=peer+price
            local limit=math.min(1,.4+baseReducer+reducer)
            local difference=1-math.min(own,value)/math.max(own,value,.01)
            if #selected>0 and difference<=limit then
                local ids={};for _,row in ipairs(selected)do table.insert(ids,row.id)end
                table.insert(results,{id=table.concat(ids,"+"),item=selected[1].item,items=table.clone(selected),
                    price=price,difference=difference,revision=revision})
                table.sort(results,less)
                if #results>6 then table.remove(results)end
                return
            end
            local free=slots-#selected
            if free==0 or #results==6 and price>results[6].price then return end
            local possibleLimit=math.min(1,limit+free*maxReducer)
            if value+free*maxPrice<own*(1-possibleLimit)then return end
            if maxReducer==0 and limit<1 and value>own/(1-limit)then return end
            for index=start,#pool do
                local row=pool[index]
                local count=used[row.id]or 0
                if count<row.count then
                    if #results==6 and price+row.price>results[6].price then break end
                    used[row.id]=count+1;table.insert(selected,row)
                    search(index,price+row.price,reducer+row.reducer)
                    table.remove(selected);used[row.id]=count
                end
            end
        end
        search(1,0,0)
        if #results>0 then return results end
    end
    return {}
end

function NativeTrade.new(playerGui,readInventory,notify,hud,owner)
    local binding={offers={{},{}},ready={false,false},phase="Idle",partner="",remaining=0,completedCount=0,revision=0}
    local navigation=game:GetService("GuiService")
    owner=owner or playerGui:IsA("PlayerGui")and game:GetService("Players").LocalPlayer
    local pickerSide,connections,elapsed=nil,{},0
    local restoreHUD,sourceTrade=false,nil
    if not hud and playerGui:IsA("PlayerGui")and type(getloadedmodules)=="function"then
        for _,module in ipairs(getloadedmodules())do
            if module.Name=="HUD"and module:GetFullName()=="ReplicatedStorage.Controllers.UI.HUD"then
                local ok,value=pcall(require,module)
                if ok then hud=value end
                break
            end
        end
    end
    local draw,drawPicker
    local function tell(message,color)if notify then notify(message,color)end end
    local function release(destroying)
        binding.pendingPlan=nil
        for _,connection in ipairs(connections)do connection:Disconnect()end
        table.clear(connections)
        local selected=navigation.SelectedObject
        if selected and binding.gui and selected:IsDescendantOf(binding.gui)then navigation.SelectedObject=nil end
        if binding.music and binding.ownsMusic then binding.music:Stop();binding.music:Destroy()end
        binding.music=nil;binding.ownsMusic=nil
        if restoreHUD and (not sourceTrade or not sourceTrade.Parent or not sourceTrade.Visible)then
            pcall(function()if not hud:GetMenuVisibility()then hud:SetMenuVisibility(true)end end)
        end
        restoreHUD=false
        local root,gui=binding.root,binding.gui
        binding.gui=nil;binding.root=nil;binding.searches=nil;pickerSide=nil
        binding.revision+=1
        if not destroying then
            if root then root:Destroy()end
            if gui then gui:Destroy()end
        end
    end
    local function resetReady()
        binding.ready={false,false};binding.phase="Open";binding.remaining=0;elapsed=0
    end
    local function stock(side)
        local ok,rows=pcall(readInventory,side==2)
        if not ok or type(rows)~="table"then return nil,tostring(rows)end
        return rows
    end
    function binding:inventory(side,category)
        if side~=1 and side~=2 then return {}end
        local rows,message=stock(side)
        if not rows then tell("Trade inventory unavailable: "..message);return {}end
        local counts={}
        if self.gui then for _,row in ipairs(self.offers[side])do counts[row.id]=(counts[row.id]or 0)+1 end end
        local remaining={}
        for _,row in ipairs(rows)do
            local count=row.count-(counts[row.id]or 0)
            if count>0 and (not category or (row.item.category=="Fruit Skins"and "Fruit Skins"or "Fruits")==category)then
                local copy=table.clone(row);copy.count=count;table.insert(remaining,copy)
            end
        end
        return remaining
    end
    local function reconcile()
        local changed=false
        for side=1,2 do
            local rows,message=stock(side)
            if not rows then return false,message end
            local counts={}
            for _,row in ipairs(rows)do counts[row.id]=row.count end
            for index=#binding.offers[side],1,-1 do
                local row=binding.offers[side][index]
                if (counts[row.id]or 0)<1 then table.remove(binding.offers[side],index);changed=true
                else counts[row.id]-=1 end
            end
        end
        if changed then resetReady();draw();tell("Inventory changed. Check the offer and accept again.")end
        return not changed,"Inventory changed"
    end
    function binding:status()
        return NativeTrade.evaluate(self.offers)
    end
    function binding:suggestions()
        if not self.gui or self.phase~="Open"or self.ready[2]or self.pendingPlan then return {}end
        return NativeTrade.plans(self.offers,self:inventory(2,"Fruits"),self.revision)
    end
    function binding:applyPlan(plan)
        if not self.gui or self.phase~="Open"or self.ready[2]or self.pendingPlan or type(plan)~="table"
            or plan.revision~=self.revision or type(plan.items)~="table"or #plan.items<1
            or #plan.items>4-#self.offers[2]then return false end
        if not reconcile()then return false end
        local available,items={},{}
        for _,row in ipairs(self:inventory(2,"Fruits"))do available[row.id]=row end
        for _,requested in ipairs(plan.items)do
            local row=available[requested.id]
            if not row or row.count<1 then return false end
            row.count-=1;table.insert(items,row)
        end
        local offer=table.clone(self.offers[2]);for _,row in ipairs(items)do table.insert(offer,row)end
        if not NativeTrade.evaluate({self.offers[1],offer}).valid then return false end
        if not self:add(2,items[1].id)then return false end
        if #items>1 then
            self.pendingPlan={items=items,index=1,elapsed=0}
            draw();self.pendingPlan.revision=self.revision
        end
        return true
    end
    function binding:canAccept(side)
        if not self.gui or (side~=1 and side~=2)or self.phase~="Open"or self.ready[side]or self.pendingPlan then return false end
        return self:status().valid
    end
    function binding:setOwnName(name)
        if type(name)~="string"or name==""or self.ownName==name then return end
        self.ownName=name
        if self.gui then draw()end
    end
    function binding:setPartner(name,displayName)
        name=tostring(name):match("^%s*(.-)%s*$")
        if #name<3 or #name>20 or not name:match("^[%w_]+$")then return false,"Use a username of 3–20 letters, digits or underscores."end
        if self.closed then return false,"Catalog closed"end
        displayName=displayName or name
        if self.partner~=name or self.partnerDisplayName~=displayName then
            self.partner=name;self.partnerDisplayName=displayName
            if self.gui then resetReady();draw()end
        end
        return true
    end
    function binding:add(side,id)
        if not self.gui or (side~=1 and side~=2)or self.phase~="Open"or self.ready[side]or #self.offers[side]>=4 then return false end
        for _,row in ipairs(self:inventory(side))do
            if row.id==tostring(id)then
                table.insert(self.offers[side],row);resetReady();pickerSide=nil;draw();return true
            end
        end
        return false
    end
    function binding:remove(side,index)
        if not self.gui or (side~=1 and side~=2)or self.phase~="Open"or (side==1 and self.ready[side])
            or type(index)~="number"or index%1~=0 or not self.offers[side][index]then return false end
        table.remove(self.offers[side],index);resetReady();draw();return true
    end
    function binding:picker(side)
        if not self.gui or (side~=1 and side~=2)or self.phase~="Open"or self.ready[side]or #self.offers[side]>=4 then return false end
        pickerSide=side
        self.searches[side].TextBox.Text=""
        draw();return true
    end
    function binding:accept(side)
        if not self.gui or (side~=1 and side~=2)or self.phase~="Open"then return false end
        if self.pendingPlan then tell("Wait for the fruit to finish adding, or Cancel.","Red");return false end
        local valid,message=reconcile()
        if not valid then resetReady();draw();tell(message);return false end
        if self.ready[side]then return false end
        local status=self:status()
        if not status.valid then tell(status.message,"Red");return false end
        self.ready[side]=true
        pickerSide=nil
        if self.ready[1]and self.ready[2]then self.phase="Countdown";self.remaining=10;elapsed=0 end
        draw();return true
    end
    function binding:cancel(side)
        if not self.gui or (side~=1 and side~=2)then return false end
        self.pendingPlan=nil;self.ready[side]=false;self.phase="Open";self.remaining=0;elapsed=0
        pickerSide=nil;draw();return true
    end
    function binding:endTrade()
        if not self.gui then return false end
        self.phase="Cancelled";self.ready={false,false};self.remaining=0
        self.offers={{},{}}
        release();tell("Trade cancelled locally.");return true
    end
    function binding:step(dt)
        local batch=self.pendingPlan
        if batch then
            if not self.gui or self.phase~="Open"or self.revision~=batch.revision or self.ready[1]or self.ready[2]then
                self.pendingPlan=nil;self.revision+=1
                tell("Stopped adding: the offer changed.")
                if self.gui then draw()end
                return
            end
            if not reconcile()then
                self.pendingPlan=nil;draw();tell("Stopped adding: inventory changed.");return
            end
            batch.elapsed+=dt
            if batch.elapsed>=.75 then
                batch.elapsed=0
                local row=batch.items[batch.index+1]
                if not self:add(2,row.id)then
                    self.pendingPlan=nil;draw();tell("Stopped adding: inventory changed.");return
                end
                batch.index+=1
                if batch.index==#batch.items then self.pendingPlan=nil;draw()
                else batch.revision=self.revision end
            end
            return
        end
        if not self.gui or self.phase~="Countdown"then return end
        elapsed+=dt
        if elapsed<1 then return end
        local valid,message=reconcile()
        if not valid then resetReady();draw();tell(message);return end
        local seconds=math.floor(elapsed);elapsed-=seconds;self.remaining=math.max(0,self.remaining-seconds)
        if self.remaining==0 then
            self.phase="Completed";self.completedCount=self.completedCount%5+1
            self.offers={{},{}}
            release();tell("Trade completed ("..self.completedCount.."/5).\nCheck your Inventory.","Green")
        else draw()end
    end
    local function clearGrid(frame)
        for _,child in ipairs(frame:GetChildren())do
            if child:IsA("GuiObject")and child.Name~="Template"and child.Name~="EmptyTemplate"then child:Destroy()end
        end
        frame.Template.Visible=false;frame.EmptyTemplate.Visible=false
    end
    local function empty(frame,name,symbol,callback)
        local button=frame.EmptyTemplate:Clone();button.Name=name;button.LayoutOrder=name=="Back"and -1 or 10
        for _,child in ipairs(button:GetDescendants())do if child:IsA("TextLabel")then child.Text=symbol end end
        button.Visible=true;button.Selectable=true;button.Active=true;button.Interactable=true;button.Parent=frame;button.Activated:Connect(callback)
        return button
    end
    local function itemButton(frame,row,order,callback)
        local button=frame.Template:Clone();button.Name=row.id;button.LayoutOrder=order
        button:SetAttribute("ItemId",row.id)
        button.Title.TextLabel.Text=row.item.name;button.Title.TextLabel.RichText=false
        button.Type.TextLabel.Text=row.special and "Special"or "$"..comma(row.price)
        local icon=button.IconLabel:FindFirstChild("Icon")or button.IconLabel
        icon.Visible=true
        icon.Image=row.item.icon or "";icon.ImageRectOffset=Vector2.zero;icon.ImageRectSize=Vector2.zero
        if row.item.iconRectOffset then icon.ImageRectOffset=Vector2.new(unpack(row.item.iconRectOffset))end
        if row.item.iconRectSize then icon.ImageRectSize=Vector2.new(unpack(row.item.iconRectSize))end
        for _,child in ipairs(button.IconLabel:GetChildren())do
            if child:IsA("GuiObject")and child~=icon then child.Visible=false end
        end
        button.Visible=true;button.Selectable=true;button.Active=true;button.Interactable=true;button.Parent=frame;button.Activated:Connect(callback)
        return button
    end
    drawPicker=function()
        local root=binding.root
        if not root or not pickerSide then return end
        local side=pickerSide
        local picker=root.Container.FrameAdd
        local frame=picker.Frame;clearGrid(frame)
        empty(frame,"Back","<",function()pickerSide=nil;draw()end)
        local query=binding.searches[side].TextBox.Text:lower():match("^%s*(.-)%s*$")
        local index=0
        for _,row in ipairs(binding:inventory(side))do
            if row.item.name:lower():find(query,1,true)then
                -- Only four more copies can fit in an offer, even when storage holds many.
                for _=1,math.min(row.count,4-#binding.offers[side])do
                    index+=1
                    itemButton(frame,row,index,function()binding:add(side,row.id)end)
                end
            end
        end
        picker.CanvasSize=UDim2.fromScale(0,(index+1)*frame.Template.Size.Y.Scale*1.5)
    end
    draw=function()
        local root=binding.root
        if not root then return end
        binding.revision+=1
        local status=binding:status()
        local totals,difference,limit,special=status.totals,status.difference,status.limit,status.special
        root.Container["1"].TextLabel.Text=binding.ownName or game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer.DisplayName or "You"
        root.Container["1"].TextLabel.RichText=false
        root.Container["2"].TextLabel.Text=binding.partnerDisplayName or binding.partner
        root.Container["2"].TextLabel.RichText=false
        for side=1,2 do
            local pane=root.Container[tostring(side)]
            clearGrid(pane.Frame)
            for index,row in ipairs(binding.offers[side])do
                itemButton(pane.Frame,row,index,function()binding:remove(side,index)end)
            end
            if side==1 and #binding.offers[side]<4 then empty(pane.Frame,"AddButton","+",function()binding:picker(1)end)end
            pane.Frame.Visible=pickerSide~=side
            binding.searches[side].Visible=pickerSide==side
            root.Info["Ready"..side].Text=binding.ready[side]and "Ready!"or "Not ready."
            root.Info["Ready"..side].TextColor3=binding.ready[side]and Color3.new(.25,1,.25)or Color3.new(1,1,1)
            root.Info["Value"..side].Text="Value: $"..comma(totals[side])
            root["Lock"..side].Visible=binding.ready[side]
        end
        root.Container.FrameAdd.Position=UDim2.new(pickerSide==2 and .5 or 0,0,root.Container.FrameAdd.Position.Y.Scale,root.Container.FrameAdd.Position.Y.Offset)
        root.Container.FrameAdd.Visible=pickerSide~=nil
        root.Countdown.Visible=binding.phase=="Countdown";root.Countdown.Text=tostring(binding.remaining)
        root.Info.Accept.Interactable=binding.phase=="Open"and not binding.ready[1]and not binding.pendingPlan
        root.BottomTitle.Text="Value difference: "..status.differencePercent.."% (Max. "..status.limitPercent.."%)"
            ..(difference>limit and " - Value must be around the same."or special and " - Special items are auto-redeemed."or "")
        root.BottomTitle.TextColor3=difference>limit and Color3.new(1,.1,.1)or Color3.new(1,1,1)
        binding.gui:SetAttribute("Phase",binding.phase)
        binding.gui:SetAttribute("Partner",binding.partner)
        binding.gui:SetAttribute("OwnSlots",#binding.offers[1]);binding.gui:SetAttribute("PeerSlots",#binding.offers[2])
        drawPicker()
    end
    function binding:open()
        if self.closed then return false,"Catalog closed"end
        if self.partner==""then return false,"Enter the opponent username first"end
        if self.gui then return true end
        local main=playerGui:FindFirstChild("Main")
        local source=main and main:FindFirstChild("Trade")
        if not source or not source:IsA("Frame")then return false,"Open Treasure Trade in the game first"end
        local rows,message=stock(1)
        if not rows then return false,"Trade inventory unavailable: "..message end
        local ok,why=pcall(function()
            local clone=source:Clone()
            assert(clone,"Native Trade cannot be cloned")
            self.root=clone
            local gui=Instance.new("ScreenGui");self.gui=gui
            gui.Name="CatalogTreasureTrade";gui.ResetOnSpawn=false
            gui.DisplayOrder=math.max(84,main.DisplayOrder+1);gui.ZIndexBehavior=main.ZIndexBehavior
            gui.ScreenInsets=main.ScreenInsets;gui:SetAttribute("Simulation",true)
            for _,child in ipairs(clone:GetDescendants())do
                if child:IsA("LuaSourceContainer")or child:IsA("Sound")then child:Destroy()end
                if child:IsA("GuiButton")then child.Modal=false end
            end
            local shield=Instance.new("Frame",gui);shield.Name="InputShield"
            shield.BackgroundTransparency=1
            shield.Size=UDim2.fromScale(1,1);shield.Active=false;shield.Selectable=false;shield.ZIndex=0
            clone.Parent=gui;clone.Visible=true;clone.Active=true
            self.offers={{},{}};resetReady()
            clone.Title.Text="TREASURE TRADE"
            local left,right=clone.Container["1"],clone.Container["2"]
            self.searches={left.SearchFrame,left.SearchFrame:Clone()}
            self.searches[2].Parent=right
            local border=clone:FindFirstChild("Border")
            local function startMusic()
                local native=source:FindFirstChildWhichIsA("Sound")
                if source.Visible and native and native.IsPlaying and native.SoundId=="rbxassetid://9165268097"then
                    self.music=native;self.ownsMusic=false
                else
                    local sound=Instance.new("Sound")
                    sound.Name="TradeMusic";sound.SoundId="rbxassetid://9165268097";sound.Looped=true;sound.Volume=.85
                    local group=native and native.SoundGroup or game:GetService("SoundService"):FindFirstChild("HighPriority")
                    if group and group:IsA("SoundGroup")then sound.SoundGroup=group end
                    sound.Parent=clone;self.music=sound;self.ownsMusic=true;sound:Play()
                end
                gui:SetAttribute("TradeMusicMode",self.ownsMusic and "Local"or "Native")
            end
            startMusic()
            table.insert(connections,game:GetService("RunService").RenderStepped:Connect(function()
                -- Reuse active native music; never layer another copy over a real trade.
                if not self.ownsMusic and (not self.music.Parent or not self.music.IsPlaying)then startMusic()end
                if border then border.BorderSizePixel=NativeTrade.borderSize(self.music.PlaybackLoudness)end
            end))
            clone.Info.Accept.Activated:Connect(function()self:accept(1)end)
            clone.Info.Cancel.Activated:Connect(function()self:cancel(1)end)
            for _,search in ipairs(self.searches)do
                table.insert(connections,search.TextBox:GetPropertyChangedSignal("Text"):Connect(drawPicker))
            end
            gui.Parent=playerGui
            sourceTrade=source
            if hud then
                local ok,visible=pcall(hud.GetMenuVisibility,hud)
                if ok and visible then
                    restoreHUD=pcall(hud.SetMenuVisibility,hud,false)
                end
                gui:SetAttribute("HUDHidden",ok and (not visible or restoreHUD))
            end
            table.insert(connections,gui.Destroying:Connect(function()self.phase="Cancelled";release(true)end))
            table.insert(connections,clone:GetPropertyChangedSignal("Visible"):Connect(function()if not clone.Visible then self:endTrade()end end))
            local character=owner and owner.Character
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                local seat=humanoid.SeatPart
                table.insert(connections,humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
                    if seat and humanoid.SeatPart~=seat then self:endTrade()end
                end))
                table.insert(connections,humanoid.StateChanged:Connect(function(_,state)
                    if state==Enum.HumanoidStateType.Jumping then self:endTrade()end
                end))
                table.insert(connections,humanoid.Died:Connect(function()self:endTrade()end))
                table.insert(connections,owner.CharacterRemoving:Connect(function()self:endTrade()end))
            end
            if playerGui:IsA("PlayerGui")then
                local function guardSelection()
                    local selected=navigation.SelectedObject
                    local catalog=playerGui:FindFirstChild("BloxCatalogSim")
                    if selected and selected:IsDescendantOf(playerGui)and not selected:IsDescendantOf(gui)
                        and not (catalog and selected:IsDescendantOf(catalog))then navigation.SelectedObject=clone.Info.Cancel end
                end
                table.insert(connections,navigation:GetPropertyChangedSignal("SelectedObject"):Connect(guardSelection))
                guardSelection()
            end
            draw()
        end)
        if not ok then release();return false,tostring(why)end
        tell("Trade preview · your controls are in Trade; opponent controls are in Catalog. P: show/hide Catalog.")
        return true
    end
    function binding:close()
        self.closed=true;self.phase="Closed";self.remaining=0;release()
    end
    return binding
end
return NativeTrade
