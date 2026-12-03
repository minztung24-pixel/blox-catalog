return function(Abilities)
    local item={id="358",category="Permanent",name="Permanent Control"}
    local state={items={[item.id]={item=item,count=3}}}
    local nativeCalls=0
    state.native={ownsPermanent=function()return true,{Index={ItemId=95,StorageKey="Control-Control"}}end,
        equipRealPermanent=function(_,selected,variant)
            assert(selected==item and variant==nil);nativeCalls+=1;return true
        end}
    local player={FindFirstChildOfClass=function()return nil end}
    local binding=Abilities.new(state,player,function()error("A genuine Permanent must not create a preview connector")end)
    local ok,_,mode=binding:equip(item)
    assert(ok and mode=="existing"and nativeCalls==1)
    assert(state.items[item.id].count==3 and not state.items[item.id].tool and not next(binding.slots),"Genuine Equip keeps stored quantity and adds no fake Tool")
    binding:close()
    local character={}
    local tool={Name="Control-Control",ToolTip="Blox Fruit",Enabled=true,ManualActivationOnly=false,
        IsA=function(_,name)return name=="Tool"end,GetAttribute=function(_,name)if name=="ItemId"then return 95 end end}
    local humanoid={Health=100,EquipTool=function(_,selected)selected.Parent=character end}
    character.FindFirstChildOfClass=function()return humanoid end
    character.GetChildren=function()return {}end
    local backpack={GetChildren=function()return {tool}end}
    player={Character=character,FindFirstChildOfClass=function()return backpack end}
    binding=Abilities.new(state,player,function()error("Do not hook genuine skill data")end)
    ok,_,mode=binding:equip(item)
    assert(ok and mode=="existing"and tool.Parent==character and nativeCalls==1)
    assert(tool.Enabled and not tool.ManualActivationOnly and not state.items[item.id].tool,"The real Tool stays active and is never marked as simulated equipment")
    state.items[item.id]=nil
    assert(binding:equip(item)and not state.items[item.id],"Equipping an unlocked Permanent must not add a stored copy")
    assert(not binding:equip(item,"West")and nativeCalls==1,"Do not apply Dragon variants to another genuine Permanent")
    binding:close()
    return "Real Permanent bypasses previews and preserves stored quantities passed"
end
