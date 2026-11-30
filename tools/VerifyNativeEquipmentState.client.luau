-- Exercises only this Catalog's local UI and guarded synthetic actions. No purchases, attacks, Drop or Eat.
assert(game.GameId==994732206 and type(getconnections)=="function","Run in Blox Fruits")
local player=game:GetService("Players").LocalPlayer
local storage=game:GetService("ReplicatedStorage")
local report={schemaVersion=1,complete=false,passed=false,checks={}}
local filename="blox-catalog-native-equipment-check-v1.json"
local http=game:GetService("HttpService")
local function save()writefile(filename,http:JSONEncode(report))end
local gui,service,config,before
local function sample()
    local values={}
    for _,id in ipairs({605,606,603,604,350,399,254,1133,1120,128})do
        for _,name in ipairs({"QUANTITY","IS_OWNED","IS_EQUIPPED","IS_FAVORITED"})do
            values[tostring(id)..":"..name]=tostring(service:ReadItem(service.KEYS[name],id,nil))
        end
    end
    local blade=config.Query.selectOne({Index={IdType="Moveset"},Moveset={SkillRedirect={Operation="EQ",Value=nil}},Economy={PurchaseWith=350}}):asNullable()
    if blade then for _,name in ipairs({"IS_OWNED","IS_EQUIPPED"})do values["blade:"..name]=tostring(service:ReadItem(service.KEYS[name],blade.Index.ItemId,nil))end end
    values.fruit=player.Data.DevilFruit.Value
    values.dragonType=tostring(player.Data.DevilFruit:GetAttribute("DragonType"))
    return values
end
local function click(button)
    assert(button and button:IsDescendantOf(gui)and gui:GetAttribute("Version")=="12.28","Only own v12.28 UI callbacks are allowed")
    local callbacks=getconnections(button.Activated)
    assert(#callbacks==1 and type(callbacks[1].Function)=="function","Ambiguous local UI callback")
    callbacks[1].Function();task.wait(.2)
end
local function tool(id)
    for _,root in pairs({player:FindFirstChildOfClass("Backpack"),player.Character})do
        for _,node in ipairs(root:GetChildren())do
            if node:IsA("Tool")and node:GetAttribute("BloxCatalogOwned")and node:GetAttribute("ItemId")==id then return node end
        end
    end
end
local function choose(tab,category,id)
    click(gui.Panel.Navigation[tab]);click(gui.Panel.Categories[category])
    gui.Panel.Search.Text=id;task.wait(.15)
    click(assert(gui.Panel.Items:FindFirstChild("Item_"..id),"Missing local catalog entry").Action)
end
local ok,message=xpcall(function()
    service=require(storage.ItemReplicationService);config=require(storage.ItemConfig)
    before=sample()
    gui=assert(loadstring(readfile("blox-catalog-sim-v12.28.lua"),"BloxCatalog12.28"))()
    local deadline=os.clock()+10
    repeat task.wait(.1)until gui.Panel.SnapshotInfo:GetAttribute("ItemsLinked")or os.clock()>deadline
    assert(gui.Panel.SnapshotInfo:GetAttribute("ItemsLinked"),gui.Panel.Status.Text)
    report.itemsLinked=true
    for _,case in ipairs({{permanent="605",moveset=603},{permanent="606",moveset=604}})do
        choose("Inventory","Permanent",case.permanent)
        local proxy=assert(tool(case.moveset),gui.Panel.Status.Text)
        assert(proxy:GetAttribute("BloxCatalogHotbarOnly")and not proxy.Enabled and not proxy.RequiresHandle)
        assert(service:ReadItem(service.KEYS.IS_OWNED,case.moveset,nil)==true)
        assert(service:ReadItem(service.KEYS.IS_EQUIPPED,case.moveset,nil)==true)
        table.insert(report.checks,{name=case.permanent.." permanent hotbar/ownership/equipped",ok=true})
    end
    choose("Visual","Guns","1133")
    local gun=assert(tool(1133),gui.Panel.Status.Text)
    assert(gun.ToolTip=="Gun"and gun:GetAttribute("BloxCatalogHotbarOnly"))
    table.insert(report.checks,{name="Bazooka native hotbar metadata",ok=true})
    choose("Inventory","Wardrobe","1120")
    assert(service:ReadItem(service.KEYS.QUANTITY,1120,nil)>0)
    table.insert(report.checks,{name="Wardrobe Add reaches native Items",ok=true})
    local remote=require(storage.Controllers.UI.Inventory.RemoteUtil)
    local enums=require(storage.PseudoEnum)
    remote.invokeAction(enums.InventoryAction.Favorite,1120,nil,false):await():inspectErr(function(why)error(tostring(why))end)
    task.wait(.4)
    assert(service:ReadItem(service.KEYS.IS_FAVORITED,1120,nil)==true,"Native favorite did not update")
    table.insert(report.checks,{name="Native favorite action",ok=true})
    choose("Inventory","Permanent","350")
    local switched,why=require(storage.Controllers.UI.FruitShop.StateUtil).tryEquipFruit("Blade-Blade")
    assert(switched,why)
    assert(player.Data.DevilFruit.Value=="Blade-Blade",gui.Panel.Status.Text)
    table.insert(report.checks,{name="Native Fruit Shop local Equip",ok=true})
    choose("Inventory","Permanent","399")
    for _,variant in ipairs({"East","West"})do
        local changed,why=require(storage.Controllers.UI.FruitShop.StateUtil).tryEquipFruit("Dragon-Dragon",variant)
        assert(changed,why)
        assert(player.Data.DevilFruit:GetAttribute("DragonType")==variant)
        assert(assert(tool(254)):GetAttribute("DragonType")==variant,"Native hotbar variant icon state did not update")
    end
    table.insert(report.checks,{name="Native Dragon East/West UI and hotbar state",ok=true})
end,debug.traceback)
if gui and gui.Parent then
    local cleaned,why=pcall(function()
        click(gui.Panel.Navigation.Added)
        click(gui.Panel.Categories.ClearAll)
        click(gui.Panel.Navigation.Inventory)
        gui.Panel.Search.Text=""
    end)
    report.cleaned=cleaned;report.cleanupError=not cleaned and tostring(why)or nil
    if not cleaned then pcall(gui.Destroy,gui)end
end
if before then
    local after=sample();report.restored=true
    for key,value in pairs(before)do if after[key]~=value then report.restored=false;report.restoreMismatch=key;break end end
end
report.complete=true;report.passed=ok and report.cleaned and report.restored
if not ok then report.error=tostring(message)end
save();print("Native equipment verification saved | passed="..tostring(report.passed))
return report
