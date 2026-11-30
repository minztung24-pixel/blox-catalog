-- Exercise own UI callbacks and local cache writes only; no purchase or native Equip.
local player=game.Players.LocalPlayer
local storage=game.ReplicatedStorage
local http=game.HttpService
local report={schemaVersion=1,version="12.28",complete=false,passed=false}
local output="blox-catalog-all-shop-check-v1.json"
local gui=assert(player.PlayerGui:FindFirstChild("BloxCatalogSim"),"Start v12.28 first")
assert(gui:GetAttribute("Version")=="12.28")
local source=readfile("blox-catalog-sim-v12.28.lua")
local replaced
source,replaced=source:gsub("return UI%.start%(%)%s*$","return {Catalog=Catalog,NativeItems=NativeItems,NativeShop=NativeShop}")
assert(replaced==1)
local modules=assert(loadstring(source,"CatalogAllShopCheckModules"))()
local service=require(storage.ItemReplicationService)
local config=require(storage.ItemConfig)
local library=require(storage.Shop)
local items=modules.NativeItems.shopPermanents(modules.Catalog.databases.Permanent,library.mapToLegacy(library.LIBRARY.PRODUCT.ALL))
assert(#items>0)
local before,ids={},{}
local function sample()
    local result={}
    for _,id in ipairs(ids)do for _,key in ipairs({"QUANTITY","IS_OWNED","IS_EQUIPPED"})do
        result[tostring(id)..":"..key]=tostring(service:ReadItem(service.KEYS[key],id,nil))
    end end
    return result
end
for _,item in ipairs(items)do
    table.insert(ids,tonumber(item.id))
    local native=config.Query.selectOne({Index={IdType="Moveset"},Moveset={SkillRedirect={Operation="EQ",Value=nil}},Economy={PurchaseWith=tonumber(item.id)}}):asNullable()
    assert(native,"Missing native ownership alias for "..item.name)
    table.insert(ids,native.Index.ItemId)
end
local function click(button)
    assert(button:IsDescendantOf(gui))
    local callbacks=getconnections(button.Activated)
    assert(#callbacks==1 and type(callbacks[1].Function)=="function")
    callbacks[1].Function();task.wait(.2)
end
local initialQuantity=gui:GetAttribute("LocalQuantity")or 0
assert(initialQuantity==0,"Run after the clean equipment check")
before=sample()
local ok,message=xpcall(function()
    click(gui.Panel.Navigation.Inventory);click(gui.Panel.Categories.Permanent)
    click(gui.Panel.QuickActions.AllShop)
    assert(gui:GetAttribute("AllShopEnabled"),gui.Panel.Status.Text)
    assert(gui:GetAttribute("LocalQuantity")==#items,"Bulk quantity differs from the native Shop list")
    for _,item in ipairs(items)do
        local native=config.Query.selectOne({Index={IdType="Moveset"},Moveset={SkillRedirect={Operation="EQ",Value=nil}},Economy={PurchaseWith=tonumber(item.id)}}):asNullable()
        assert(service:ReadItem(service.KEYS.IS_OWNED,native.Index.ItemId,nil)==true,"Shop Owned missing for "..item.name)
    end
    report.eligible=#items;report.allOwned=true
    local map=modules.NativeShop.giftProducts(library.mapToLegacy(library.LIBRARY.ALL),config)
    local kinds={}
    for name,entry in pairs(library.mapToLegacy(library.LIBRARY.ALL))do
        if map[name]then kinds[entry.subtype or entry.productType]=true end
    end
    for _,kind in ipairs({"Fruit","GamePass","Exp Product","Fragment Product","Named Product","Stored Product","Dungeon Product"})do
        assert(kinds[kind],"Missing gift group: "..kind)
    end
    assert(not map["+250 Fruit Mastery"]and not map["Respawn Bosses"]and not map["Change Race"])
    report.giftGroups=kinds
end,debug.traceback)
if gui:GetAttribute("AllShopEnabled")then
    local cleaned,why=pcall(click,gui.Panel.QuickActions.AllShop)
    report.cleaned=cleaned;report.cleanupError=not cleaned and tostring(why)or nil
else report.cleaned=true end
local after=sample();report.restored=true
for key,value in pairs(before)do if after[key]~=value then report.restored=false;report.mismatch=key;break end end
report.quantityRestored=(gui:GetAttribute("LocalQuantity")or 0)==initialQuantity
report.complete=true;report.passed=ok and report.cleaned and report.restored and report.quantityRestored
if not ok then report.error=tostring(message)end
writefile(output,http:JSONEncode(report));print("All Shop verification saved | passed="..tostring(report.passed))
return report
