return function(NativeTrade, NativeItems)
    local pg=Instance.new("Folder")
    local main=Instance.new("ScreenGui",pg);main.Name="Main"
    local source=Instance.new("Frame",main);source.Name="Trade";source.Visible=true
    local function make(class,parent,name)
        local v=Instance.new(class,parent);v.Name=name;return v
    end
    make("TextLabel",source,"Title").Text="TREASURE TRADE"
    local border=make("Frame",source,"Border");border.BorderSizePixel=27
    local container=make("Frame",source,"Container")
    local function grid(parent)
        make("UIGridLayout",parent,"UIGridLayout")
        for _,name in ipairs({"Template","EmptyTemplate"})do
            local b=make("ImageButton",parent,name);b.Visible=false
            make("ImageLabel",make("ImageLabel",b,"IconLabel"),"Icon")
            for _,caption in ipairs({"Title","Type"})do make("TextLabel",make("ImageLabel",b,caption),"TextLabel")end
        end
    end
    for side=1,2 do
        local frame=make("Frame",container,tostring(side));make("TextLabel",frame,"TextLabel")
        grid(make("Frame",frame,"Frame"))
    end
    make("TextBox",make("Frame",container["1"],"SearchFrame"),"TextBox")
    local picker=make("ScrollingFrame",container,"FrameAdd");grid(make("Frame",picker,"Frame"))
    local info=make("Frame",source,"Info")
    for _,name in ipairs({"Accept","Cancel"})do make("TextButton",info,name)end
    for _,name in ipairs({"Ready1","Ready2","Value1","Value2"})do make("TextLabel",info,name)end
    for _,name in ipairs({"Countdown","BottomTitle","Lock1","Lock2"})do make("TextLabel",source,name)end
    make("LocalScript",source,"MustNotRun")
    local fruit={id="1",idType="PhysicalMoveset",category="Fruits",name="Fixture fruit",icon="rbxassetid://1"}
    local other={id="2",idType="PhysicalMoveset",category="Fruits",name="Other fruit",icon="rbxassetid://2"}
    local permanent={id="3",idType="Redeemable",category="Permanent",name="Permanent"}
    local premium={id="5",idType="Redeemable",category="Premium",name="Premium"}
    local items={fruit,other,permanent,premium}
    local quantity={[1]=2,[2]=1,[3]=2,[5]=1}
    local service={KEYS={QUANTITY="quantity"},ReadItem=function(_,key,id,uid)
        assert(key=="quantity"and uid==nil);return quantity[id]
    end}
    local config={tryGet=function(id)
        if id==3 or id==5 then return {Economy={TradeReducer=id==3 and .6 or .4}}end
        return {Quality={MoneyPrice=(id==1 or id==4)and 100 or 200}}
    end}
    local notices={}
    local colors={}
    local hudVisible=false
    local hud={GetMenuVisibility=function()return hudVisible end,SetMenuVisibility=function(_,value)hudVisible=value end}
    local function inventory(all)return NativeItems.tradeInventory(service,config,items,all)end
    local binding=NativeTrade.new(pg,inventory,function(message,color)table.insert(notices,message);table.insert(colors,color or "")end,hud)
    local ok,why=pcall(function()
        local owned=inventory(false)
        assert(#owned==4,"Stored fruit, Permanent and Premium copies belong in the picker")
        assert(#inventory(true)==4,"Opponent preview includes the four supported inventory categories")
        local perm=binding:inventory(1,"Permanent")
        local extras=binding:inventory(1,"Premium")
        assert(#perm==1 and perm[1].id=="3"and perm[1].special and perm[1].reducer==.6)
        assert(#extras==1 and extras[1].id=="5"and extras[1].reducer==.4)
        assert(#binding:inventory(1,"Fruits")==2,"Category filters must not fold stored products into Fruits")
        quantity[3]=nil
        assert(#binding:inventory(1,"Permanent")==0,"Permanent ownership alone is not a stored trade copy")
        quantity[3]=2
        local special=NativeItems.tradeInventory(service,{tryGet=function()
            return {Quality={MoneyPrice=100},Economy={TradeReducer=1}}
        end},{fruit},false)
        assert(#special==1 and special[1].special and special[1].price==0 and special[1].reducer==1,"Special fruit use their native reducer instead of a money price")
        quantity[2]=0/0;assert(#inventory(false)==3,"Reject invalid quantities");quantity[2]=1
        assert(not binding:setPartner("<bad>"));assert(binding:setPartner("Fixture_User"))
        assert(binding:setPartner("Fixture_User","Opponent Display"))
        binding:setOwnName("Applied Display")
        assert(binding:open());assert(binding.gui:GetAttribute("Simulation"))
        assert(binding.root.Container["1"].TextLabel.Text=="Applied Display"and binding.root.Container["2"].TextLabel.Text=="Opponent Display","Overwrite both copied native labels with current Display Names")
        assert(binding.gui.InputShield.BackgroundTransparency==1 and not binding.gui.InputShield.Active
            and not binding.gui.InputShield:IsA("GuiButton"),"Outside world input must reach the camera")
        assert(binding.music and binding.music.SoundId=="rbxassetid://9165268097"and binding.music.Looped,"Use the native Trade track")
        assert(NativeTrade.borderSize(0)==2 and NativeTrade.borderSize(250)==24 and NativeTrade.borderSize(1000)==90,"Border follows the native loudness curve")
        assert(binding.root.Size==source.Size and binding.root.Position==source.Position and binding.root.AnchorPoint==source.AnchorPoint,"Keep the native Trade geometry unchanged")
        assert(NativeTrade.evaluate({{{price=100,reducer=.3,special=true}},{{price=70,reducer=0}}}).limitPercent==70,
            "Use the native percentage calculation without rounding 70 percent up to 71")
        assert(binding.root.Info.Accept.Interactable and not binding:accept(1),"Empty Accept remains clickable to report the game error")
        assert(notices[#notices]=="Trade must have at least 1 item.")
        assert(colors[#colors]=="Red")
        assert(source.Visible and source:FindFirstChild("MustNotRun"),"Never alter the real Trade UI")
        assert(not binding.root:FindFirstChildWhichIsA("LuaSourceContainer",true),"Clones must not run native scripts")
        assert(binding:picker(1));assert(#binding:inventory(1)==4)
        assert(binding.root.Container.FrameAdd.Visible and not binding.root.Container["1"].Frame.Visible)
        assert(binding:add(1,"1")and binding:add(1,"1"))
        assert(binding.root.Container["1"].Frame["1"].IconLabel.Icon.Visible,"Use the native icon child, preserving its background")
        assert(not binding:add(1,"1"),"Offer cannot exceed owned quantity")
        assert(#binding:inventory(1)==3,"Picker subtracts offered copies")
        assert(binding:add(2,"2"));assert(binding:accept(1)and binding.ready[1])
        assert(not binding:remove(1,1),"A ready side is locked")
        assert(binding:add(2,"1")and not binding.ready[1],"Changing the other offer clears readiness")
        assert(binding:accept(1)and binding:accept(2)and binding.phase=="Countdown")
        binding:step(3);assert(binding.remaining==7)
        local music=binding.music
        local currentGui=binding.gui
        assert(binding:cancel(2)and binding.gui==currentGui and binding.phase=="Open"and binding.remaining==0)
        assert(binding.ready[1]and not binding.ready[2]and #binding.offers[1]==2 and #binding.offers[2]==2,"Cancel only withdraws that side's Ready; keep both offers")
        assert(binding.music==music and music.IsPlaying,"Cancel keeps the open Trade music")
        binding:step(20);assert(binding.phase=="Open","Cancelled readiness cannot complete later")
        assert(binding:accept(2)and binding.phase=="Countdown")
        binding:endTrade();binding:step(20)
        assert(binding.phase=="Cancelled"and not binding.gui,"Cancel must stop the countdown")
        assert(not music.IsPlaying and not binding.music,"Cancel stops preview music")
        assert(quantity[1]==2 and quantity[2]==1,"Preview never writes inventory")
        assert(binding:open());assert(binding:add(1,"1")and binding:add(2,"2"))
        assert(not binding:accept(1),"Block values differing by more than 40 percent")
        assert(notices[#notices]=="The value difference between the two offers is too high.")
        assert(colors[#colors]=="Red")
        assert(binding:add(1,"1"));assert(binding:accept(1)and binding:accept(2))
        quantity[1]=1;binding:step(1)
        assert(binding.phase=="Open"and #binding.offers[1]==1 and not binding.ready[1],"Stock changes invalidate acceptance")
        binding:endTrade();quantity[1]=2
        assert(binding:open());assert(binding:add(1,"1")and binding:add(2,"1"))
        assert(binding:accept(1)and binding:accept(2));music=binding.music;binding:step(10)
        assert(binding.phase=="Completed"and not binding.gui and quantity[1]==2 and not music.IsPlaying)
        assert(binding.completedCount==1 and notices[#notices]=="Trade completed (1/5).\nCheck your Inventory.")
        assert(colors[#colors]=="Green")
        for count=2,6 do
            assert(binding:open()and binding:add(1,"1")and binding:add(2,"1"))
            assert(binding:accept(1)and binding:accept(2));binding:step(10);binding:step(10)
            assert(binding.completedCount==((count-1)%5)+1,"Only a completed preview increments the wrapping counter")
        end
        assert(binding:open()and binding:add(1,"1"))
        table.insert(items,{id="4",idType="PhysicalMoveset",category="Fruit Skins",name="Fixture skin",icon="rbxassetid://4"});quantity[4]=1
        assert(#binding:inventory(2,"Fruits")==2 and #binding:inventory(2,"Fruit Skins")==1,"Fruit and skin lists stay separate")
        local suggestions=binding:suggestions()
        assert(#suggestions==1 and suggestions[1].id=="1","Suggest a valid fruit, excluding a skin with the same price")
        assert(binding:add(2,"1")and binding:accept(2)and binding:remove(2,1))
        assert(not binding.ready[1]and not binding.ready[2],"Withdrawing an opponent item resets both ready states")
        assert(binding:remove(1,1)and #binding:suggestions()==0,"Removing my offer updates recommendations")
        binding:endTrade()
        local own={id="9",item={id="9",name="Own",category="Fruits",rarity="Mythical"},price=1000,reducer=0,special=false,count=1}
        local cheap={id="10",item={id="10",name="Cheap",category="Fruits",rarity="Common"},price=150,reducer=0,special=false,count=4}
        local queue=NativeTrade.new(pg,function(all)return {table.clone(all and cheap or own)}end,nil,hud)
        local checked,problem=pcall(function()
            assert(queue:setPartner("Queue_User")and queue:open()and queue:add(1,"9"))
            local plan=queue:suggestions()[1]
            assert(plan and #plan.items==4 and queue:applyPlan(plan))
            assert(#queue.offers[2]==1 and queue.pendingPlan and not queue:accept(1),"Only the first fruit appears immediately")
            queue:step(.74);assert(#queue.offers[2]==1)
            queue:step(.01);assert(#queue.offers[2]==2)
            queue:step(3);assert(#queue.offers[2]==3,"A delayed frame must never add the remaining group at once")
            queue:step(.75);assert(#queue.offers[2]==4 and not queue.pendingPlan and queue:status().valid)
            queue:endTrade()
            assert(queue:open()and queue:add(1,"9")and queue:applyPlan(queue:suggestions()[1]))
            queue:endTrade();queue:step(100)
            assert(not queue.pendingPlan and #queue.offers[2]==0,"Cancel discards the timed queue")
            assert(queue:open()and queue:add(1,"9"))
            plan=queue:suggestions()[1];queue:setPartner("Other_User")
            assert(not queue:applyPlan(plan)and #queue.offers[2]==0,"Reject a stale suggestion")
            assert(queue:applyPlan(queue:suggestions()[1])and queue:remove(1,1))
            queue:step(1);assert(not queue.pendingPlan and #queue.offers[2]==1,"Editing my offer stops future additions")
            queue:endTrade()
            assert(queue:open()and queue:add(1,"9")and queue:applyPlan(queue:suggestions()[1]))
            cheap.count=1;queue:step(1)
            assert(not queue.pendingPlan and #queue.offers[2]==1,"Revalidate stock before every fruit")
        end)
        queue:close();assert(checked,problem)
        source.Visible=false;hudVisible=true
        assert(binding:open()and not hudVisible,"Opening a preview hides the game HUD like native Trade")
        binding:endTrade();assert(hudVisible,"Closing restores HUD only when the preview hid it")
        source.Visible=true;hudVisible=false
        local seatChanged=Instance.new("BindableEvent")
        local stateChanged=Instance.new("BindableEvent")
        local died=Instance.new("BindableEvent")
        local removing=Instance.new("BindableEvent")
        local seated={SeatPart={},StateChanged=stateChanged.Event,Died=died.Event,GetPropertyChangedSignal=function()return seatChanged.Event end}
        local owner={Character={FindFirstChildOfClass=function()return seated end},CharacterRemoving=removing.Event}
        local lifecycle=NativeTrade.new(pg,inventory,nil,hud,owner)
        assert(lifecycle:setPartner("Seat_User")and lifecycle:open())
        seated.SeatPart=nil;seatChanged:Fire();task.wait()
        assert(not lifecycle.gui and lifecycle.phase=="Cancelled","Leaving the chair ends the whole Trade")
        assert(lifecycle:open());stateChanged:Fire(Enum.HumanoidStateType.Running,Enum.HumanoidStateType.Jumping);task.wait()
        assert(not lifecycle.gui,"Jumping ends Trade even when opened while standing")
        lifecycle:close();seatChanged:Destroy();stateChanged:Destroy();died:Destroy();removing:Destroy()
        local native=make("Sound",source,"NativeMusic");native.SoundId="rbxassetid://9165268097";native.Volume=0;native:Play()
        assert(binding:open()and binding.music==native and not binding.ownsMusic,"Reuse music from an active real trade")
        binding:endTrade();assert(native.IsPlaying,"A preview must not stop an ongoing real trade's music");native:Stop();native:Destroy()
        assert(binding:open());music=binding.music;binding.gui:Destroy();task.wait()
        assert(not binding.gui and not music.IsPlaying,"External UI destruction also stops preview audio")
        assert(binding:open());for _=1,4 do assert(binding:add(2,"1"))end
        assert(not binding:add(2,"2"),"Each side has four slots")
        music=binding.music;binding:close();assert(not binding:open()and source.Visible and not music.IsPlaying)
    end)
    binding:close();pg:Destroy()
    assert(ok,why)
    return "Owned stock, duplicates, four slots, readiness, 40%, countdown, cancellation and native UI isolation passed"
end

