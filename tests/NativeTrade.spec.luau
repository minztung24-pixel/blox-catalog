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
    local fruit={id="1",idType="PhysicalMoveset",name="Fixture fruit",icon="rbxassetid://1"}
    local other={id="2",idType="PhysicalMoveset",name="Other fruit",icon="rbxassetid://2"}
    local permanent={id="3",idType="Redeemable",category="Permanent",name="Permanent"}
    local items={fruit,other,permanent}
    local quantity={[1]=2,[2]=1,[3]=10}
    local service={KEYS={QUANTITY="quantity"},ReadItem=function(_,key,id,uid)
        assert(key=="quantity"and uid==nil);return quantity[id]
    end}
    local config={tryGet=function(id)return {Quality={MoneyPrice=id==1 and 100 or 200}}end}
    local notices={}
    local function inventory(all)return NativeItems.tradeInventory(service,config,items,all)end
    local binding=NativeTrade.new(pg,inventory,function(message)table.insert(notices,message)end)
    local ok,why=pcall(function()
        local owned=inventory(false)
        assert(#owned==2 and owned[1].count==2,"Only owned physical fruit belong in the picker")
        assert(#inventory(true)==2,"Opponent preview may use tradeable fruit, never Permanent ownership")
        local special=NativeItems.tradeInventory(service,{tryGet=function()
            return {Quality={MoneyPrice=100},Economy={TradeReducer=1}}
        end},{fruit},false)
        assert(#special==1 and special[1].special and special[1].price==0 and special[1].reducer==1,"Special fruit use their native reducer instead of a money price")
        quantity[2]=0/0;assert(#inventory(false)==1,"Reject invalid quantities");quantity[2]=1
        assert(not binding:setPartner("<bad>"));assert(binding:setPartner("Fixture_User"))
        assert(binding:open());assert(binding.gui:GetAttribute("Simulation"))
        assert(binding.gui.InputShield.BackgroundTransparency==1,"Input protection must not darken the world")
        assert(binding.music and binding.music.SoundId=="rbxassetid://9165268097"and binding.music.Looped,"Use the native Trade track")
        assert(NativeTrade.borderSize(0)==2 and NativeTrade.borderSize(250)==24 and NativeTrade.borderSize(1000)==90,"Border follows the native loudness curve")
        assert(not binding.root.Info.Accept.Interactable and not binding:accept(1),"Add fruit before accepting")
        assert(source.Visible and source:FindFirstChild("MustNotRun"),"Never alter the real Trade UI")
        assert(not binding.root:FindFirstChildWhichIsA("LuaSourceContainer",true),"Clones must not run native scripts")
        assert(binding:picker(1));assert(#binding:inventory(1)==2)
        assert(binding.root.Container.FrameAdd.Visible and not binding.root.Container["1"].Frame.Visible)
        assert(binding:add(1,"1")and binding:add(1,"1"))
        assert(binding.root.Container["1"].Frame["1"].IconLabel.Icon.Visible,"Use the native icon child, preserving its background")
        assert(not binding:add(1,"1"),"Offer cannot exceed owned quantity")
        assert(#binding:inventory(1)==1,"Picker subtracts offered copies")
        assert(binding:add(2,"2"));assert(binding:accept(1)and binding.ready[1])
        assert(not binding:remove(1,1),"A ready side is locked")
        assert(binding:add(2,"1")and not binding.ready[1],"Changing the other offer clears readiness")
        assert(binding:accept(1)and binding:accept(2)and binding.phase=="Countdown")
        binding:step(3);assert(binding.remaining==7)
        local music=binding.music
        binding:cancel(2);binding:step(20)
        assert(binding.phase=="Cancelled"and not binding.gui,"Cancel must stop the countdown")
        assert(not music.IsPlaying and not binding.music,"Cancel stops preview music")
        assert(quantity[1]==2 and quantity[2]==1,"Preview never writes inventory")
        assert(binding:open());assert(binding:add(1,"1")and binding:add(2,"2"))
        assert(not binding:accept(1),"Block values differing by more than 40 percent")
        assert(binding:add(1,"1"));assert(binding:accept(1)and binding:accept(2))
        quantity[1]=1;binding:step(1)
        assert(binding.phase=="Open"and #binding.offers[1]==1 and not binding.ready[1],"Stock changes invalidate acceptance")
        binding:cancel(1);quantity[1]=2
        assert(binding:open());assert(binding:add(1,"1")and binding:add(2,"1"))
        assert(binding:accept(1)and binding:accept(2));music=binding.music;binding:step(10)
        assert(binding.phase=="Completed"and not binding.gui and quantity[1]==2 and not music.IsPlaying)
        local native=make("Sound",source,"NativeMusic");native.SoundId="rbxassetid://9165268097";native.Volume=0;native:Play()
        assert(binding:open()and binding.music==native and not binding.ownsMusic,"Reuse music from an active real trade")
        binding:cancel(1);assert(native.IsPlaying,"A preview must not stop an ongoing real trade's music");native:Stop();native:Destroy()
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
