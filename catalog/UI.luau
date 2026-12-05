local Catalog = require(script.Parent.Catalog)
local Inventory = require(script.Parent.Inventory)
local NativeItems = require(script.Parent.NativeItems)
local NativeEquip = require(script.Parent.NativeEquip)
local NativeAbilities = require(script.Parent.NativeAbilities)
local NativeShop = require(script.Parent.NativeShop)
local NativeTrade = require(script.Parent.NativeTrade)
local TradeIdentity = require(script.Parent.TradeIdentity)
local TradeLayout = require(script.Parent.TradeLayout)
local CloneChat = require(script.Parent.CloneChat)
local NativeDialogue = require(script.Parent.NativeDialogue)
local Equipment = require(script.Parent.Equipment)
local FruitModels = require(script.Parent.FruitModels)
local FruitArchive = require(script.Parent.FruitArchive)
local AvatarVisualizer = require(script.Parent.AvatarVisualizer)
local CharacterStates = require(script.Parent.CharacterStates)
local KitsunePreview = require(script.Parent.KitsunePreview)
local KitsuneSkin = require(script.Parent.KitsuneSkin)
local MagnetPreview = require(script.Parent.MagnetPreview)
local DarkBladePreview = require(script.Parent.DarkBladePreview)
local FightingGunPreview = require(script.Parent.FightingGunPreview)
local WeaponArchive = require(script.Parent.WeaponArchive)
local UI = {}

function UI.start()
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local player = assert(Players.LocalPlayer, "Run the catalog on the client")
    local playerGui = player:WaitForChild("PlayerGui")
    local env = type(getgenv) == "function" and getgenv() or _G
    local oldVisualizer = env.__giftPlayerWeaponPicker
    if game.GameId == 994732206 and playerGui:FindFirstChild("THTItemVisualizer")
        and type(oldVisualizer) == "table" and type(oldVisualizer.stop) == "function" then
        local stopped, why = pcall(oldVisualizer.stop, false)
        if not stopped then warn("[Blox Catalog] Previous visualizer cleanup: " .. tostring(why)) end
    end
    local previous = env.__catalogActiveUI or playerGui:FindFirstChild("BloxCatalogSim")
    if previous then previous:Destroy() end
    local colors = {
        background = Color3.fromRGB(20, 22, 31), surface = Color3.fromRGB(35, 38, 52),
        edge = Color3.fromRGB(115, 86, 255), text = Color3.fromRGB(241, 241, 250),
        muted = Color3.fromRGB(152, 156, 180), green = Color3.fromRGB(39, 163, 112),
        available = Color3.fromRGB(47, 42, 65), red = Color3.fromRGB(175, 52, 71),
    }
    local accents = {Fruits = Color3.fromRGB(190, 55, 78), Permanent = Color3.fromRGB(48, 135, 220),
        ["Fruit Skins"] = Color3.fromRGB(175, 58, 162), Premium = Color3.fromRGB(121, 78, 180),
        Swords = Color3.fromRGB(193, 133, 38), Guns = Color3.fromRGB(65, 125, 171), Skills = Color3.fromRGB(52, 142, 126),
        Wardrobe = Color3.fromRGB(175, 58, 162)}
    local state = Inventory.new()
    local tab, category, query, page = "Trade", "Fruits", "", 1
    local fullLayout,lastFullTab=false,"Inventory"
    local flags = {Visual = true, Balance = true, ["Gift Perm"] = true, Icons = true, Preview3D = true}
    local models, connections, modal, render, refreshModels, updateQuantity = {}, {}, nil, nil, nil, nil
    local fruitModels = FruitModels.new()
    local alive, scanning = true, false
    local showFruitMenu
    local nativeDialogue

    local function make(class, parent, props)
        local object = Instance.new(class)
        for key, value in pairs(props or {}) do object[key] = value end
        object.Parent = parent
        return object
    end
    local function round(object, border)
        make("UICorner", object, {CornerRadius = UDim.new(0, 8)})
        if border then make("UIStroke", object, {Color = colors.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}) end
    end
    local function text(parent, name, value, position, size, fontSize, muted)
        return make("TextLabel", parent, {Name = name, Text = value, Position = position, Size = size,
            BackgroundTransparency = 1, TextColor3 = muted and colors.muted or colors.text,
            Font = Enum.Font.GothamMedium, TextSize = fontSize or 12, TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left, RichText = false})
    end
    local function button(parent, name, value, position, size, callback, color)
        local object = make("TextButton", parent, {Name = name, Text = value, Position = position, Size = size,
            BackgroundColor3 = color or colors.surface, TextColor3 = colors.text, TextSize = 13,
            Font = Enum.Font.GothamMedium, BorderSizePixel = 0, Selectable = true})
        round(object, true)
        object.Activated:Connect(callback)
        return object
    end
    local function box(parent, name, placeholder, position, size)
        local object = make("TextBox", parent, {Name = name, Text = "", PlaceholderText = placeholder,
            Position = position, Size = size, BackgroundColor3 = colors.surface, BorderSizePixel = 0,
            TextColor3 = colors.text, PlaceholderColor3 = colors.muted, Font = Enum.Font.Gotham,
            TextSize = 13, ClearTextOnFocus = false})
        round(object, true)
        make("UIPadding", object, {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
        return object
    end
    local gui = make("ScreenGui", playerGui, {Name = "BloxCatalogSim", ResetOnSpawn = false,
        DisplayOrder = 85, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets})
    env.__catalogActiveUI=gui
    gui:SetAttribute("Simulation", true)
    local panel = make("Frame", gui, {Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1,-190,.5,0), BackgroundColor3 = colors.background,
        BorderSizePixel = 0, ClipsDescendants = true, Active = true})
    round(panel, true)
    text(panel, "Title", "CATALOG v12.64", UDim2.fromOffset(12, 6), UDim2.new(1, -216, 0, 32), 14)
    gui:SetAttribute("Version", "12.64");gui:SetAttribute("LayoutMode","Compact")
    local drag = make("TextButton", panel, {Name = "DragTitle", BackgroundTransparency = 1, Text = "",
        Size = UDim2.new(1, -212, 0, 42), Selectable = false})
    local openButton, visualizer, resize
    local function setVisible(visible)
        panel.Visible = visible
        if modal then modal.Visible = visible end
        openButton.Visible = not visible
        gui:SetAttribute("Hidden", not visible)
    end
    button(panel, "Hide", "Hide · P", UDim2.new(1, -104, 0, 4), UDim2.fromOffset(54, 34), function() setVisible(false) end)
    button(panel, "Close", "X", UDim2.new(1, -40, 0, 4), UDim2.fromOffset(32, 34), function() gui:Destroy() end, colors.red)
    openButton = button(gui, "Reopen", "Catalog · P", UDim2.fromOffset(12, 60), UDim2.fromOffset(112, 44), function() setVisible(true) end)
    openButton.Visible = false
    local nav = make("Frame", panel, {Name = "Navigation", BackgroundTransparency = 1})
    local info = text(panel, "SnapshotInfo", Catalog.count .. " records / local simulation", UDim2.new(), UDim2.new(), 11, true)
    local search = box(panel, "Search", "Search name / ID / rarity", UDim2.new(), UDim2.new())
    local tabs = make("Frame", panel, {Name = "Categories", BackgroundTransparency = 1})
    local quickActions = make("Frame", panel, {Name = "QuickActions", BackgroundTransparency = 1, Visible = false})
    local content = make("ScrollingFrame", panel, {Name = "Items", BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 5, ScrollBarImageColor3 = colors.edge, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y})
    local footer = make("Frame", panel, {Name = "Footer", BackgroundTransparency = 1})
    local status = text(panel, "Status", "Local preview · P: show/hide · F6: rescan", UDim2.new(), UDim2.new(), 11, true)
    local avatarHost = make("ScrollingFrame", panel, {Name="AvatarHost",BackgroundTransparency=1,BorderSizePixel=0,
        Position=UDim2.fromOffset(12,96),Size=UDim2.new(1,-24,1,-124),Visible=false,
        CanvasSize=UDim2.fromOffset(0,504),ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y})
    local function layoutContent()
        local top = tab=="Trade"and 110 or gui.AbsoluteSize.Y < 540 and 164 or 210
        quickActions.Visible = tab == "Inventory" and category == "Permanent"
        quickActions.Position = UDim2.fromOffset(12, top)
        quickActions.Size = UDim2.new(1, -24, 0, 44)
        if quickActions.Visible then top += 52 end
        content.Position = UDim2.fromOffset(12, top)
        content.Size = UDim2.new(1, -24, 1, -top -(tab=="Trade"and 32 or 64))
    end
    local function displayNotification(notificationText,attribute,isCurrent)
        task.spawn(function()
            local module=game:GetService("ReplicatedStorage"):FindFirstChild("Notification")
            if not module or not module:IsA("ModuleScript")then
                if alive then gui:SetAttribute(attribute,"Unavailable")end
                return
            end
            local ok,notification=pcall(require,module)
            if ok and alive and (not isCurrent or isCurrent())
                and type(notification)=="table"and type(notification.new)=="function"then
                local displayed=pcall(function()notification.new(notificationText):Display()end)
                gui:SetAttribute(attribute,displayed and "Displayed"or "Failed")
            elseif alive then
                gui:SetAttribute(attribute,"Unavailable")
            end
        end)
    end
    local function tell(value,native)
        if not alive then return end
        status.Text=value
        if native then displayNotification(value,"FruitNotificationStatus")end
    end
    local function sourceFor(item)
        return ((fruitModels.native[item.id] or fruitModels.archived[item.id]) and fruitModels.models[item.id]) or models[item.id]
            or (item.physicalId and models[tostring(item.physicalId)]) or fruitModels.models[item.id]
    end
    state.previewStates=CharacterStates.new(player)
    local function sourceForBody()
        local snapshot=visualizer and visualizer.originalAppearance
        local weapon=visualizer and visualizer.Weapon and visualizer.Weapon.prepared
        return snapshot and snapshot.bodyDisplay and snapshot.bodyDisplay.model or player.Character,weapon and weapon.model
    end
    state.previewStates.combat=KitsunePreview.new(player,sourceForBody,tell)
    state.previewStates.magnetCombat=MagnetPreview.new(player,sourceForBody,tell)
    local function syncBody()
        local snapshot=visualizer and visualizer.originalAppearance
        local body=snapshot and snapshot.bodyDisplay
        if body and body.sync then body.sync()end
    end
    state.previewStates.meleeCombat=FightingGunPreview.new(player,sourceForBody,tell,syncBody,WeaponArchive.new())
    state.previewStates.gunCombat=FightingGunPreview.new(player,sourceForBody,tell,syncBody,WeaponArchive.new())
    state.previewStates.swordCombat=DarkBladePreview.new(player,sourceForBody,function()
        local cache=playerGui:FindFirstChild("PreviewWeaponAssetCache")
        if not cache or not cache:FindFirstChild("Dark Blade")then
            -- The game's View request streams a display model; it does not equip or purchase the weapon.
            require(game.ReplicatedStorage.Modules.Net):RemoteEvent("PrepareWeaponPreviewModel"):FireServer("Dark Blade")
            cache=cache or playerGui:WaitForChild("PreviewWeaponAssetCache",5)
            assert(cache and cache:WaitForChild("Dark Blade",5),"Game chưa tải mẫu xem Dark Blade")
        end
        return cache["Dark Blade"]
    end,tell,function()
        local snapshot=visualizer and visualizer.originalAppearance
        local body=snapshot and snapshot.bodyDisplay
        if body and body.sync then body.sync()end
    end)
    local abilities=NativeAbilities.new(state,player)
    state.previewStates.placeTool=function(tool,slot)abilities:placeStateTool(tool,slot)end
    state.previewStates.snapshotSlots=function()abilities:snapshotStatePositions()end
    state.previewStates.restoreSlots=function()abilities:restoreStatePositions()end
    local equipment = Equipment.new(state, player, function(item)
        local source = sourceFor(item)
        if source then return source end
        if item.category == "Fruits" or item.isPhysicalFruit then return fruitModels:load(item) end
    end, tell, function(item,tool) if showFruitMenu then showFruitMenu(item,tool) end end,abilities)
    state.removeEquipment = function(id) abilities:removeSkin(id);equipment:remove(id) end
    local function applyFruitSkin(item)
        local permanent=assert(Catalog.permanentFor(item),"Missing skin Permanent")
        local ok,why=abilities:equip(permanent,nil,item)
        tell(ok and item.name..": M1 / Z X C V F · local preview"or item.name..": "..tostring(why))
        render()
    end
    local function equip(item,unequip,variant)
        if unequip then
            local row=state.items[item.id]
            if not row or not row.tool or not row.tool:GetAttribute("BloxCatalogOwned")then return false,"No local equipment to remove"end
            equipment:remove(item.id);render();tell("Local equipment removed: "..item.name)
            return true
        end
        local ok, err, mode = equipment:equip(item,variant)
        local prefix=mode=="existing" and "Equipped existing Tool: "
            or item.category=="Permanent"and mode=="ability"and "Local animation/VFX preview: "
            or mode=="hotbar"and "Added to hotbar / no 3D model: "
            or ((item.category=="Fruits" or item.isPhysicalFruit) and "Fruit equipped / checking animation: " or "Equipped local visual: ")
        local row=state.items[item.id]
        local animationError
        if ok and row and row.tool then animationError=row.tool:GetAttribute("BloxCatalogStateError")end
        if ok and mode=="visual" and row and row.tool then
            local animationStatus=row.tool:GetAttribute("BloxCatalogAnimationStatus")
            if animationStatus=="Missing" then prefix="Fruit equipped / model has no idle animation: "
            elseif animationStatus=="Ready" then prefix="Fruit animation ready: "
            elseif animationStatus=="Failed" then animationError=row.tool:GetAttribute("BloxCatalogAnimationError") end
        end
        tell(animationError or (ok and (prefix..item.name) or ("Equip unavailable: "..tostring(err))))
        if not ok then warn("[Blox Catalog] Equip unavailable: " .. tostring(err)) end
        if ok and item.category=="Permanent"and mode=="existing"then
            local name=item.name:gsub("^Permanent%s+","")
            if name=="Dragon"and variant then name="Dragon ("..variant..")"end
            displayNotification("<Color=Green>Blox Fruit <"..name.."> activated!<Color=/>","EquipNotificationStatus")
        end
        render()
        return ok, err, mode
    end
    local nativeEquip=NativeEquip.new(playerGui,state,equip)
    local shopGifts
    local function balanceChanged(message,notificationText)
        gui:SetAttribute("VisualRobux",state.balance.robux)
        gui:SetAttribute("ShopGiftsApplied",state.balance.applied)
        gui:SetAttribute("VisualPlusDiscount",state.balance.plusDiscount)
        gui:SetAttribute("GiftCount",#state.gifts)
        if shopGifts then shopGifts:refresh()end
        if tab=="Balance"then render()end
        if message then tell(message)end
        if notificationText then
            local balance=state.balance
            displayNotification(notificationText,"GiftNotificationStatus",function()return state.balance==balance and balance.applied end)
        end
    end
    shopGifts=NativeShop.new(playerGui,state,balanceChanged,function()return flags.Balance end)
    local tradeName,tradeStatus,tradeAccept,tradeRefresh,tradeView,tradeSuggested="",nil,nil,nil,"Fruits",true
    local identities=TradeIdentity.new(Players,game:GetService("UserService"))
    local tradeClone,spawnToken,partnerBusy,cloneMessage=nil,0,false,"Clone: not spawned"
    local cloneChat=CloneChat.new({http=game:GetService("HttpService"),read=readfile,write=writefile,
        path="catalog-clone-chat-"..game.PlaceId..".json"})
    local chatOpen=false
    local chatDraft=table.concat(cloneChat.lines,"\n")
    local trade=NativeTrade.new(playerGui,function(all)
        assert(state.native,"Open Items, then press Rescan first")
        return state.native:tradeInventory(Catalog.byId,all)
    end,function(message,color)
        tell(message)
        if color then displayNotification("<Color="..color..">"..message.."<Color=/>","TradeNotificationStatus")end
    end)
    local function stopTradeClone()
        spawnToken+=1
        if tradeClone then tradeClone:Destroy();tradeClone=nil end
        cloneMessage="Clone: not spawned"
    end
    local function showTrade()
        trade:setOwnName(TradeIdentity.own(player,visualizer))
        local ok,message=trade:open()
        if not ok then tell(message);return false end
        gui.DisplayOrder=math.max(gui.DisplayOrder,trade.gui.DisplayOrder+1)
        setVisible(true)
        return true
    end
    task.spawn(function()
        local previous=os.clock()
        while alive do
            local now=os.clock();trade:step(now-previous);previous=now
            trade:setOwnName(TradeIdentity.own(player,visualizer))
            if tradeClone and tradeClone.opened and (trade.phase=="Cancelled"or trade.phase=="Completed")then
                if trade.phase=="Completed"then
                    local _,why=cloneChat:afterTrade(tradeClone,trade.revision)
                    if why then tell(why)elseif cloneChat.warning then tell(cloneChat.warning)end
                end
                tradeClone:Leave()
            end
            if tab=="Trade"and tradeRefresh then tradeRefresh()end
            nativeEquip:refresh();shopGifts:refresh();task.wait(0.2)
        end
    end)
    local function useVisual(item)
        if not Equipment.findExistingTool(player, item) and not state.items[item.id] then
            if not NativeAbilities.supports(item)and not Equipment.allowsHotbarOnly(item)and not sourceFor(item) then
                tell("Missing 3D model for " .. item.name .. ". View shows its icon; no Tool is available to equip.")
                return
            end
            local ok, err = Inventory.add(state, item)
            if not ok then tell("Add failed: " .. tostring(err)); return end
            updateQuantity()
        end
        local ok, _, mode = equip(item)
        if ok then
            state.visualId = item.id
            if state.items[item.id] then state.items[item.id].visual = mode == "visual"or mode=="ability"or mode=="hotbar" end
            gui:SetAttribute("VisualItemId", item.id)
        end
    end
    local function closeModal()
        if nativeDialogue then nativeDialogue:dismiss() end
        local current=modal;modal=nil
        if current then current:Destroy() end
    end
    local function openModal(title)
        closeModal()
        modal = make("Frame", gui, {Name = "Modal", Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.25, ZIndex = 20, Active = true})
        local body = make("Frame", modal, {Name = "Body", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 1, -40),
            BackgroundColor3 = colors.background, ZIndex = 21, BorderSizePixel = 0})
        make("UISizeConstraint", body, {MaxSize = Vector2.new(480, 500)})
        round(body, true)
        text(body, "Title", title, UDim2.fromOffset(16, 8), UDim2.new(1, -84, 0, 40), 15)
        button(body, "CloseModal", "X", UDim2.new(1, -56, 0, 8), UDim2.fromOffset(40, 40), closeModal)
        local scroll = make("ScrollingFrame", body, {Name = "Contents", Position = UDim2.fromOffset(12, 60),
            Size = UDim2.new(1, -24, 1, -72), BackgroundTransparency = 1, BorderSizePixel = 0,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4})
        return scroll
    end
    showFruitMenu = function(item,tool)
        if nativeDialogue and nativeDialogue.running then return end
        closeModal()
        local function menuError(reason)
            local message="Fruit menu unavailable: "..tostring(reason)
            tell(message);warn("[Blox Catalog] "..message)
            if typeof(writefile)=="function" then pcall(writefile,"blox-catalog-menu-error.txt",message) end
        end
        if not nativeDialogue then
            local connected,value=pcall(NativeDialogue.connect)
            if not connected then menuError(value);return end
            nativeDialogue=value
        end
        if not alive then nativeDialogue:close();return end
        tell("Local visual menu / Eat, Drop and Store affect this client only.")
        local wasEnabled=gui.Enabled
        gui.Enabled=false
        local called,ok,message=pcall(nativeDialogue.show,nativeDialogue,tool,{
            Eat=function()
                if tool.Parent~=player.Character then return false,"Hold the local fruit first"end
                local success,err=Inventory.eat(state,item,tool,Catalog.permanentFor(item),function(permanent)
                    local animated,why=equipment:playEat(item,tool)
                    if not animated then return false,why end
                    return equip(permanent)
                end)
                updateQuantity();render()
                tell(success and "Local fruit eaten / permanent and full skill preview activated."or tostring(err))
                return success,err
            end,
            Drop=function()
                local success,err=equipment:drop(item)
                tell(success and "Dropped local visual. Walk into it to pick it up." or tostring(err))
            end,
            Store=function()
                local success,err=equipment:store(item)
                if success then updateQuantity();render() end
                tell(success and "Local fruit returned to stock." or tostring(err))
                return success,err
            end,
        })
        if alive then
            gui.Enabled=wasEnabled
            if not called or not ok then menuError(called and message or ok) end
        end
    end
    local function image(parent, item, position, size)
        local label = make("ImageLabel", parent, {Name = "Icon", Image = item.icon, BackgroundTransparency = 1,
            Position = position, Size = size, ScaleType = Enum.ScaleType.Fit})
        if item.iconRectOffset then label.ImageRectOffset = Vector2.new(table.unpack(item.iconRectOffset)) end
        if item.iconRectSize then label.ImageRectSize = Vector2.new(table.unpack(item.iconRectSize)) end
        if item.icon == "" then
            text(parent, "MissingIcon", "?", position, size, 28, true)
        end
        return label
    end
    local function modelPreview(parent, item)
        local source = sourceFor(item)
        if not source or not source.Parent then return false end
        local ok, clone = pcall(function() return source:Clone() end)
        if not ok or not clone then return false end
        for _, node in ipairs(clone:GetDescendants()) do
            if node:IsA("LuaSourceContainer") or node:IsA("Sound") then node:Destroy()
            elseif node:IsA("BasePart") then node.Anchored = true; node.CanCollide = false end
        end
        if not clone:FindFirstChildWhichIsA("BasePart", true) then clone:Destroy(); return false end
        local viewport = make("ViewportFrame", parent, {Name = "ModelPreview", BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 180), Ambient = Color3.fromRGB(200, 200, 200)})
        local world = make("WorldModel", viewport)
        local model = make("Model", world)
        clone.Parent = model
        local center, size = model:GetBoundingBox()
        local camera = make("Camera", viewport, {FieldOfView = 40})
        camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(1, 0.6, 1.6).Unit * math.max(2, size.Magnitude * 1.7), center.Position)
        viewport.CurrentCamera = camera
        return true
    end
    local function preview(item)
        local body = openModal(item.title ~= "" and item.title or item.name)
        local hasModel = flags.Preview3D and modelPreview(body, item)
        if not hasModel then image(body, item, UDim2.new(0.5, -80, 0, 0), UDim2.fromOffset(160, 160)) end
        local details = item.rarity .. " / Item ID " .. item.id .. "\n" .. item.idType .. " / " .. item.category
        details ..= hasModel and "\nLocal model preview" or "\nIcon preview"
        text(body, "Details", details, UDim2.fromOffset(4, 186), UDim2.new(1, -8, 0, 80), 13)
        text(body, "Description", item.description, UDim2.fromOffset(4, 274), UDim2.new(1, -8, 0, 100), 12, true)
        tell("Viewing: " .. item.name)
    end
    local function settings()
        local body = openModal("Utilities")
        for index, key in ipairs({"Visual", "Balance", "Gift Perm", "Icons", "Preview3D"}) do
            local control
            control = button(body, "Toggle" .. key, key .. ": " .. (flags[key] and "ON" or "OFF"),
                UDim2.fromOffset(4, (index - 1) * 52), UDim2.new(1, -8, 0, 44), function()
                    flags[key] = not flags[key]
                    control.Text = key .. ": " .. (flags[key] and "ON" or "OFF")
                    gui:SetAttribute("Enabled" .. key:gsub(" ", ""), flags[key])
                    shopGifts:refresh()
                    if tab == key and not flags[key] then tab = "Inventory"; category = "Fruits" end
                    render()
                end)
        end
    end
    button(panel, "Settings", "Tools", UDim2.new(1, -158, 0, 4), UDim2.fromOffset(48, 34), settings)
    local layoutToggle
    layoutToggle=button(panel,"LayoutToggle","Full",UDim2.new(1,-200,0,4),UDim2.fromOffset(36,34),function()
        fullLayout=not fullLayout
        if fullLayout then tab=lastFullTab else lastFullTab=tab;tab="Trade"end
        gui:SetAttribute("LayoutMode",fullLayout and "Full"or "Compact")
        layoutToggle.Text=fullLayout and "Mini"or "Full"
        page=1;query="";search.Text=""
        resize()
    end)
    layoutToggle.TextSize=11
    local function showGift(item)
        local body = openModal("Gift Perm simulation")
        text(body, "GiftItem", item.name .. " / ID " .. item.id, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 50), 15)
        local recipient = box(body, "Recipient", "Recipient username", UDim2.fromOffset(4, 66), UDim2.new(1, -8, 0, 44))
        button(body, "RecordGift", "Record simulated gift", UDim2.fromOffset(4, 126), UDim2.new(1, -8, 0, 44), function()
            if Inventory.gift(state, item, recipient.Text) then
                gui:SetAttribute("GiftCount", #state.gifts)
                closeModal(); tell("Simulated gift recorded for " .. state.gifts[1].recipient)
            else tell("Use a username of 3–20 letters, digits or underscores.") end
        end, colors.green)
        text(body, "Scope", "Gifts are recorded inside this simulator.", UDim2.fromOffset(4, 190), UDim2.new(1, -8, 0, 55), 12, true)
    end
    updateQuantity = function()
        local count = 0
        for _, row in pairs(state.items) do count += row.count end
        gui:SetAttribute("LocalQuantity", count)
    end

    local scrollContext, allShopBusy
    render = function()
        if not alive then return end
        tradeRefresh=nil
        local context = table.concat({tab, category, query, tostring(page)}, "\0")
        local scroll = context == scrollContext and content.CanvasPosition or Vector2.zero
        scrollContext = context
        nav:ClearAllChildren(); tabs:ClearAllChildren(); quickActions:ClearAllChildren(); content:ClearAllChildren(); footer:ClearAllChildren()
        layoutContent()
        task.defer(function() if alive and scrollContext == context then content.CanvasPosition = scroll end end)
        gui:SetAttribute("Tab", tab); gui:SetAttribute("Category", category)
        gui:SetAttribute("AllShopEnabled", state.allShop.enabled)
        if quickActions.Visible then
            button(quickActions, "AllShop", "All Shop: " .. (state.allShop.enabled and "ON" or "OFF"), UDim2.new(), UDim2.new(0.4, -4, 1, 0), function()
                if allShopBusy then return end
                if not state.native then tell("Open the game Shop and Items, then press Rescan first."); return end
                allShopBusy = true
                local loaded, items = pcall(state.native.shopPermanents, state.native, Catalog.databases.Permanent)
                allShopBusy = false
                if not alive then return end
                if not loaded or #items == 0 then tell("Shop list unavailable: " .. tostring(items)); return end
                local ok, err = Inventory.setAllShop(state, items, not state.allShop.enabled)
                updateQuantity(); render()
                tell(ok and (state.allShop.enabled and ("All Shop ON · " .. #items .. " Permanent Fruit owned locally") or "All Shop OFF · manual items kept") or ("All Shop failed: " .. tostring(err)))
            end, state.allShop.enabled and colors.green or colors.surface)
            text(quickActions, "Scope", "Stored copies · separate quantity\nReal Permanent keeps native skills", UDim2.fromScale(0.42, 0), UDim2.new(0.58, 0, 1, 0), 12, true)
        end
        local navigation = {"Inventory", "Added", "Avatar", "Trade"}
        for _, key in ipairs({"Visual", "Balance", "Gift Perm"}) do
            if flags[key] then table.insert(navigation, key) end
        end
        for index, key in ipairs(navigation) do
            button(nav, key, key, UDim2.fromScale((index - 1) / #navigation, 0), UDim2.new(1 / #navigation, -4, 1, 0), function()
                if key == "Avatar" then closeModal() end
                tab = key; category = key == "Visual" and "Swords" or key == "Gift Perm" and "Permanent" or "Fruits"
                page = 1; query = ""; search.Text = ""; render()
            end, key == tab and colors.edge or nil)
            nav[key].TextSize=panel.Size.X.Offset<380 and 10 or panel.Size.X.Offset<500 and 11 or 12
        end
        avatarHost.Visible = tab == "Avatar"
        info.Visible = tab ~= "Avatar" and tab ~= "Trade" and gui.AbsoluteSize.Y >= 540
        content.Visible = tab ~= "Avatar"; tabs.Visible = tab ~= "Avatar" and tab ~= "Trade"; footer.Visible = tab ~= "Avatar" and tab ~= "Trade"
        search.Visible = tab ~= "Balance" and tab ~= "Avatar" and tab ~= "Trade"
        if tab == "Avatar" then return end
        if tab == "Trade"then
            if chatOpen then
                text(content,"ChatTitle","CLONE CHAT · LOCAL",UDim2.fromOffset(4,0),UDim2.new(1,-98,0,24),13)
                button(content,"BackToTrade","← Trade",UDim2.new(1,-90,0,0),UDim2.fromOffset(82,28),function()chatOpen=false;render()end).TextSize=11
                text(content,"ChatInstructions","Mỗi trade thành công: một dòng, theo thứ tự đã lưu. Hết danh sách sẽ quay lại dòng đầu.",UDim2.fromOffset(4,36),UDim2.new(1,-8,0,44),12,true)
                local manual=box(content,"CloneChatText","Nhập chat thủ công",UDim2.fromOffset(4,86),UDim2.new(1,-78,0,42))
                local function send()
                    local ok,why=cloneChat:say(tradeClone,manual.Text)
                    if ok then manual.Text="";tell("Clone đã chat cục bộ.")else tell(why)end
                end
                button(content,"SendCloneChat","Gửi",UDim2.new(1,-68,0,86),UDim2.fromOffset(60,42),send,colors.green)
                manual.FocusLost:Connect(function(enter)if enter then send()end end)
                text(content,"SavedChatTitle","Các dòng lưu · mỗi dòng một câu",UDim2.fromOffset(4,140),UDim2.new(1,-8,0,24),12)
                local savedHeight=math.clamp(content.AbsoluteSize.Y-260,84,160)
                local saved=box(content,"CloneChatLines","Mỗi dòng một câu…",UDim2.fromOffset(4,170),UDim2.new(1,-8,0,savedHeight))
                saved.MultiLine=true;saved.TextWrapped=true;saved.TextXAlignment=Enum.TextXAlignment.Left;saved.TextYAlignment=Enum.TextYAlignment.Top
                saved.Text=chatDraft
                saved:GetPropertyChangedSignal("Text"):Connect(function()chatDraft=saved.Text end)
                local nextLine=text(content,"NextChatLine","",UDim2.fromOffset(4,218+savedHeight),UDim2.new(1,-8,0,40),11,true)
                local function updateNext()
                    nextLine.Text=#cloneChat.lines==0 and "Chưa lưu dòng nào."or "Lần trade tới: "..cloneChat.nextIndex.."/"..#cloneChat.lines.." · "..cloneChat.lines[cloneChat.nextIndex]
                end
                button(content,"SaveCloneChat","Lưu danh sách",UDim2.fromOffset(4,180+savedHeight),UDim2.new(1,-8,0,32),function()
                    local ok,why=cloneChat:save(saved.Text)
                    if ok then chatDraft=table.concat(cloneChat.lines,"\n");saved.Text=chatDraft;tell("Đã lưu · bắt đầu từ dòng 1.");updateNext()else tell(why)end
                end,colors.edge)
                tradeRefresh=updateNext;updateNext()
                return
            end
            local split,controls,fruitX,fruitY=true,.40,.43,132
            text(content,"TradeScope","TREASURE TRADE · LOCAL PREVIEW",UDim2.fromOffset(4,0),UDim2.new(1,-8,0,20),13)
            text(content,"TradeInstructions","Your offer: + in Trade. Opponent: Add / Remove here.",
                UDim2.fromOffset(4,22),UDim2.new(1,-8,0,24),11,true)
            local name=box(content,"TradePartner","Opponent username",UDim2.fromOffset(4,54),UDim2.new(.5,-8,0,44))
            name.Text=tradeName
            name.FocusLost:Connect(function()tradeName=name.Text end)
            local function partner()
                if partnerBusy then return nil end
                tradeName=name.Text
                partnerBusy=true
                local identity,message=identities:resolve(tradeName)
                partnerBusy=false
                if not alive or not name.Parent then return nil end
                if not identity then tell(message);return nil end
                local ok,why=trade:setPartner(identity.username,identity.displayName)
                if not ok then tell(why);return nil end
                return identity
            end
            local function open()
                if not partner()then return false end
                if tradeClone and tradeClone.identity.username~=trade.partner then stopTradeClone()end
                return showTrade()
            end
            button(content,"OpenTrade","Open Trade",UDim2.new(.5,0,0,54),UDim2.new(.24,-4,0,44),open,colors.edge)
            local spawn=button(content,"SpawnClone","Clone Spawn",UDim2.new(.74,4,0,54),UDim2.new(.26,-8,0,44),function()
                if not visualizer or not visualizer.SpawnTradeClone then tell("Avatar controller is still loading.");return end
                local identity=partner();if not identity then return end
                if trade.gui then trade:endTrade()end
                stopTradeClone()
                local token=spawnToken
                cloneMessage="Finding a clear route…"
                if tradeRefresh then tradeRefresh(true)end
                local ok,actor,message=pcall(visualizer.SpawnTradeClone,identity,function()
                    if alive and token==spawnToken then showTrade()end
                end,function(reason)
                    if alive and token==spawnToken then
                        if trade.gui then trade:endTrade()end;tell(reason)
                        if tradeRefresh then tradeRefresh(true)end
                    end
                end,function()return alive and visualizer.alive and token==spawnToken end)
                if token~=spawnToken then if ok and actor then actor:Destroy()end;return end
                if not ok or not actor then cloneMessage="Clone: not spawned";tell(ok and message or tostring(actor))
                elseif token==spawnToken then tradeClone=actor;cloneMessage=""
                else actor:Destroy()end
                if tradeRefresh then tradeRefresh(true)end
            end)
            spawn.TextSize=11
            local cloneStatus=text(content,"CloneStatus",cloneMessage,UDim2.fromOffset(4,102),UDim2.new(1,-154,0,22),11,true)
            button(content,"CloneChat","Chat",UDim2.new(1,-146,0,102),UDim2.fromOffset(54,24),function()chatOpen=true;render()end).TextSize=11
            local clearClone=button(content,"ClearClone","Xóa clone",UDim2.new(1,-86,0,102),UDim2.fromOffset(78,24),function()
                local hadClone=tradeClone~=nil or cloneMessage=="Finding a clear route…"
                stopTradeClone()
                if hadClone and trade.gui then trade:endTrade()end
                if tradeRefresh then tradeRefresh(true)end
            end,colors.red)
            clearClone.TextSize=11
            tradeAccept=button(content,"PeerAccept","Accept",UDim2.fromOffset(4,132),UDim2.new(controls*.5,-6,0,44),function()
                if not trade:accept(2)and not trade.gui then tell("Open the trade preview first.")end
                if tradeRefresh then tradeRefresh(true)end
            end,colors.green)
            button(content,"PeerCancel","Cancel",UDim2.new(controls*.5,4,0,132),UDim2.new(controls*.5,-8,0,44),function()
                if not trade:cancel(2)then tell("No trade preview is open.")end
                if tradeRefresh then tradeRefresh(true)end
            end,colors.red)
            button(content,"EndTrade","Hủy Trade",UDim2.fromOffset(4,182),UDim2.new(controls,-8,0,28),function()
                if trade:endTrade()then if tradeClone then tradeClone:Leave()end
                else tell("No trade preview is open.")end
                if tradeRefresh then tradeRefresh(true)end
            end,colors.red).TextSize=11
            local balance=text(content,"TradeBalance","",UDim2.fromOffset(4,214),UDim2.new(controls,-8,0,48),11)
            tradeStatus=text(content,"TradeStatus","",UDim2.fromOffset(4,266),UDim2.new(controls,-8,0,36),11,true)
            local offerTitle=text(content,"PeerOfferTitle","OPPONENT · 0/4",UDim2.fromOffset(4,306),UDim2.new(controls,-8,0,22),11)
            local offers=make("ScrollingFrame",content,{Name="PeerOfferList",Position=UDim2.fromOffset(4,334),
                Size=UDim2.new(controls,-8,1,-338),
                BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
            make("UISizeConstraint",offers,{MinSize=Vector2.new(0,44),MaxSize=Vector2.new(10000,196)})
            text(content,"TradeInventoryTitle","CHOOSE OPPONENT ITEMS",UDim2.new(fruitX,4,0,fruitY),UDim2.new(1-fruitX,-8,0,20),12)
            local categoryButtons={}
            for index,entry in ipairs({{"Fruits","Fruits"},{"Fruit Skins","Skins"},{"Permanent","Perm"},{"Premium","Premium"}})do
                categoryButtons[entry[1]]=button(content,entry[1]=="Permanent"and "TradePermanent"or "Trade"..entry[2],entry[2],UDim2.new(fruitX+(index-1)*(1-fruitX)/4,4,0,fruitY+26),
                    UDim2.new((1-fruitX)/4,-8,0,44),function()
                        tradeView=entry[1]
                        if tradeRefresh then tradeRefresh(true)end
                    end)
                categoryButtons[entry[1]].TextSize=panel.Size.X.Offset<380 and 9 or 10
            end
            local filter=box(content,"TradeFruitSearch","Search name",UDim2.new(fruitX,4,0,fruitY+78),UDim2.new(1-fruitX,-8,0,44))
            local suggested=button(content,"TradeSuggestions","Suggested: ON",UDim2.new(fruitX,4,0,fruitY+130),UDim2.new(1-fruitX,-8,0,44),function()
                tradeSuggested=not tradeSuggested
                if tradeRefresh then tradeRefresh(true)end
            end)
            local list=make("ScrollingFrame",content,{Name="TradeFruitList",Position=UDim2.new(fruitX,4,0,fruitY+184),
                Size=split and UDim2.new(1-fruitX,-8,1,-fruitY-188)or UDim2.new(1,-8,0,252),
                BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
            local revision=-1
            local function money(value)
                return "$"..tostring(math.floor(value)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
            end
            tradeRefresh=function(force)
                local currentRevision=tostring(trade.revision)..":"..(tradeClone and tradeClone.phase or cloneMessage)
                if not list.Parent or not force and revision==currentRevision then return end
                revision=currentRevision
                cloneStatus.Text=tradeClone and (tradeClone.phase=="Walking"and "Clone: running to your table · 5–6s"or tradeClone.phase=="Sitting"and "Clone: sitting down · 1s"or tradeClone.phase=="Seated"and "Clone: seated opposite you"or "Clone: "..tradeClone.phase)or cloneMessage
                clearClone.Interactable=tradeClone~=nil or cloneMessage=="Finding a clear route…"
                local summary=trade:status()
                balance.Text="Your: "..money(summary.totals[1]).." · Opponent: "..money(summary.totals[2])
                    .."\nDifference: "..summary.differencePercent.."% / Max "..summary.limitPercent.."%"
                balance.TextColor3=summary.valid and Color3.fromRGB(101,224,164)or Color3.fromRGB(255,130,142)
                local batch=trade.pendingPlan
                tradeStatus.Text=(batch and ("Adding "..batch.index.."/"..#batch.items)or trade.phase..(trade.phase=="Countdown"and (" "..trade.remaining.."s")or "")).." · Preview trades "..trade.completedCount.."/5"
                tradeAccept.Interactable=trade.gui~=nil and trade.phase=="Open"and not trade.ready[2]and not batch
                offerTitle.Text="OPPONENT · "..#trade.offers[2].."/4"
                for _,child in ipairs(offers:GetChildren())do if not child:IsA("UISizeConstraint")then child:Destroy()end end
                make("UIListLayout",offers,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
                for index,row in ipairs(trade.offers[2])do
                    local entry=row
                    local card=make("Frame",offers,{Name="Offer_"..index,LayoutOrder=index,Size=UDim2.new(1,-6,0,44),
                        BackgroundColor3=colors.available,BorderSizePixel=0})
                    round(card)
                    image(card,row.item,UDim2.fromOffset(4,6),UDim2.fromOffset(32,32))
                    text(card,"Name",row.item.name,UDim2.fromOffset(38,0),UDim2.new(1,-72,1,0),11)
                    local remove=button(card,"Remove","×",UDim2.new(1,-30,0,0),UDim2.fromOffset(28,44),function()
                        local current=table.find(trade.offers[2],entry)
                        if current and trade:remove(2,current)then tell("Opponent item removed.")
                        else tell("Offer is locked during countdown. Cancel first.")end
                        tradeRefresh(true)
                    end,colors.red)
                    remove.Interactable=trade.gui~=nil and trade.phase=="Open"
                end
                if #trade.offers[2]==0 then text(offers,"Empty","No opponent items.",UDim2.new(),UDim2.new(1,-8,0,44),12,true)end
                for key,button in pairs(categoryButtons)do button.BackgroundColor3=key==tradeView and colors.edge or colors.surface end
                local suggestions=trade:suggestions()
                suggested.Interactable=tradeView=="Fruits"and not batch
                suggested.Text=batch and ("Adding "..batch.index.."/"..#batch.items)or tradeView~="Fruits"and "Suggestions: fruit only"or tradeSuggested and ("Suggested plans: "..#suggestions)or "Suggested: OFF"
                suggested.BackgroundColor3=tradeView=="Fruits"and tradeSuggested and colors.edge or colors.surface
                local recommend=tradeView=="Fruits"and tradeSuggested and trade.gui~=nil and #trade.offers[1]>0
                local rows=recommend and suggestions or trade:inventory(2,tradeView)
                local scroll=list.CanvasPosition
                list:ClearAllChildren()
                make("UIGridLayout",list,{CellSize=UDim2.new(split and 1 or .5,-6,0,recommend and 110 or 94),CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder})
                local query=filter.Text:lower():match("^%s*(.-)%s*$")
                local shown=0
                for index,row in ipairs(rows)do
                    local names={}
                    if recommend then
                        local amounts,order={},{}
                        for _,item in ipairs(row.items)do
                            if not amounts[item.id]then order[#order+1]=item;amounts[item.id]=0 end
                            amounts[item.id]+=1
                        end
                        for _,item in ipairs(order)do names[#names+1]=amounts[item.id].."× "..item.item.name end
                    end
                    local label=recommend and table.concat(names," + ")or row.item.name
                    if label:lower():find(query,1,true)then
                        shown+=1
                        local card=make("Frame",list,{Name=recommend and ("Plan_"..index)or "Fruit_"..row.id,LayoutOrder=index,BackgroundColor3=colors.available,BorderSizePixel=0})
                        round(card)
                        image(card,row.item,UDim2.fromOffset(6,6),UDim2.fromOffset(38,38))
                        text(card,"Name",label.."\n"..(row.special and "Special"or money(row.price)),UDim2.fromOffset(50,4),UDim2.new(1,-54,0,recommend and 50 or 38),11)
                        local add=button(card,"Add",recommend and ("Add "..#row.items.." · "..math.ceil(row.difference*100).."%")or "+ Add",
                            UDim2.fromOffset(6,recommend and 60 or 44),UDim2.new(1,-12,0,44),function()
                                if not trade.gui and not open()then return end
                                local ok=recommend and trade:applyPlan(row)or not recommend and trade:add(2,row.id)
                                if ok then tell(recommend and "Adding fruit one by one · 0.75s apart"or "Opponent offer: "..row.item.name)
                                else tell("Offer changed or is locked. Choose a current suggestion.")end
                                tradeRefresh(true)
                            end,colors.green)
                        add.Interactable=not batch and (not trade.gui or trade.phase=="Open"and not trade.ready[2]and #trade.offers[2]<4)
                    end
                end
                if shown==0 then
                    text(list,"Empty",batch and "Adding fruit one by one. Cancel or edit the offer to stop."or trade.phase=="Countdown"and "Trade countdown in progress."
                        or recommend and (summary.valid and "Offer already meets the trade requirement."or "No combination fits. Remove an opponent item, or turn Suggested off.")or "No matching items.",
                        UDim2.new(),UDim2.new(1,-8,0,90),12,true)
                end
                list.CanvasPosition=scroll
            end
            filter:GetPropertyChangedSignal("Text"):Connect(function()tradeRefresh(true)end)
            tradeRefresh(true)
            return
        end
        if tab == "Balance" then
            text(content, "BalanceScope", "VISUAL ROBUX · SHOP GIFTS", UDim2.fromOffset(4, 0), UDim2.new(1, -8, 0, 28), 15)
            text(content, "Instructions", "Apply, then Shop → Gift → select a player → Buy. Confirmation and completion are local simulations. Reset restores real purchases.",
                UDim2.fromOffset(4, 38), UDim2.new(1, -8, 0, 58), 13, true)
            text(content, "BalanceStatus", "Visual Robux: "..state.balance.robux..(state.balance.applied and " · Applied" or " · Not applied"),
                UDim2.fromOffset(4, 106), UDim2.new(1, -8, 0, 26), 14)
            local amount=box(content,"VisualRobux","Visual Robux",UDim2.fromOffset(4,144),UDim2.new(1,-8,0,44))
            amount.Text=tostring(state.balance.robux)
            button(content, "SaveBalance", "APPLY BALANCE", UDim2.fromOffset(4, 200), UDim2.new(1, -8, 0, 44), function()
                if Inventory.setBalance(state, amount.Text) then
                    balanceChanged("Visual balance applied.")
                else tell("Enter whole numbers from 0 to 9007199254740991.") end
            end, Color3.fromRGB(123,85,239))
            button(content,"PlusDiscount","Roblox Plus · 10% visual discount: "..(state.balance.plusDiscount and "ON" or "OFF"),
                UDim2.fromOffset(4,256),UDim2.new(1,-8,0,44),function()
                    state.balance.plusDiscount=not state.balance.plusDiscount
                    balanceChanged("Visual discount updated.")
                end,state.balance.plusDiscount and colors.edge or nil)
            button(content, "ResetBalance", "Reset visual balance", UDim2.fromOffset(4, 312), UDim2.new(1, -8, 0, 44), function()
                Inventory.resetBalance(state)
                balanceChanged("Visual balance reset.")
            end)
            text(content,"Scope","Local preview · Gifts are not delivered.",UDim2.fromOffset(4,368),UDim2.new(1,-8,0,30),12,true)
            return
        end
        local categoryTabs = tab == "Inventory" and {"Fruits", "Permanent", "Fruit Skins", "Premium", "Wardrobe"}
            or tab == "Visual" and {"Swords", "Guns", "Skills"} or {}
        for index, key in ipairs(categoryTabs) do
            button(tabs, key, key, UDim2.fromScale((index - 1) / #categoryTabs, 0), UDim2.new(1 / #categoryTabs, -4, 1, 0), function()
                category = key; page = 1; render()
            end, category == key and accents[key] or nil)
        end
        local rows = {}
        if tab == "Added" then
            for _, row in pairs(state.items) do
                if Catalog.matches(row.item, query) then table.insert(rows, row.item) end
            end
            table.sort(rows, function(a, b) return a.name:lower() < b.name:lower() end)
            button(tabs, "ClearAll", "Clear Whole Inventory", UDim2.new(), UDim2.new(0.63, -4, 1, 0), function()
                local ok, err = Inventory.clear(state)
                updateQuantity(); render(); tell(ok and "Local inventory cleared. Undo Clear is available." or ("Clear failed: " .. tostring(err)))
            end, colors.red)
            button(tabs, "UndoClear", "Undo Clear", UDim2.fromScale(0.64, 0), UDim2.new(0.36, -4, 1, 0), function()
                local ok, err = Inventory.undoClear(state); updateQuantity(); render()
                tell(ok and "Last cleared batch restored." or tostring(err or "Nothing to undo."))
            end)
        else
            rows = Catalog.search(query, category)
        end
        gui:SetAttribute("ResultCount", #rows)
        -- shortcut: 30 cards per page bounds UI instances; virtualize if larger pages are needed.
        local pages = math.max(1, math.ceil(#rows / 30))
        page = math.clamp(page, 1, pages)
        button(footer, "Previous", "<", UDim2.new(), UDim2.new(0.12, 0, 1, 0), function() page -= 1; render() end)
        text(footer, "Page", page .. " / " .. pages .. " • " .. #rows .. " items", UDim2.fromScale(0.14, 0), UDim2.new(0.37, 0, 1, 0), 11, true)
        button(footer, "Next", ">", UDim2.fromScale(0.52, 0), UDim2.new(0.12, 0, 1, 0), function() page += 1; render() end)
        if tab == "Gift Perm" then
            button(footer, "History", "History", UDim2.fromScale(0.67, 0), UDim2.new(0.33, 0, 1, 0), function()
                local body = openModal("Simulated gift history")
                local lines = {}
                for _, gift in ipairs(state.gifts) do table.insert(lines, gift.name .. " → " .. gift.recipient) end
                text(body, "History", #lines > 0 and table.concat(lines, "\n") or "No simulated gifts.", UDim2.fromOffset(4, 0), UDim2.new(1, -8, 0, math.max(60, #lines * 44)), 13)
            end)
        elseif tab == "Visual" then
            button(footer, "RestoreVisual", "Restore visuals", UDim2.fromScale(0.67, 0), UDim2.new(0.33, 0, 1, 0), function()
                for id, row in pairs(state.items) do
                    if row.visual then
                        if state.native then
                            local ok, err = state.native:sync(row.item, row.count, false, false)
                            if not ok then tell("Restore failed: " .. tostring(err)); return end
                        end
                        equipment:remove(id); row.visual = nil
                    end
                end
                state.visualId = nil; gui:SetAttribute("VisualItemId", nil); closeModal(); tell("Visual selection cleared.")
            end)
        else
            button(footer, "Rescan", "Rescan", UDim2.fromScale(0.67, 0), UDim2.new(0.33, 0, 1, 0), refreshModels)
        end
        local columns = panel.AbsoluteSize.X < 480 and 1 or 2
        make("UIGridLayout", content, {CellSize = UDim2.new(1 / columns, -8, 0, 132),
            CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder})
        if #rows == 0 then
            text(content, "Empty", "No matching items", UDim2.new(), UDim2.new(1, -8, 0, 116), 15, true)
        end
        for index = (page - 1) * 30 + 1, math.min(page * 30, #rows) do
            local item = rows[index]
            local source = sourceFor(item)
            local stock = state.items[item.id]
            local genuinePermanent=false
            if item.category=="Permanent"and state.native then
                local checked,owned=pcall(state.native.ownsPermanent,state.native,item)
                genuinePermanent=checked and owned==true
            end
            local available = NativeAbilities.supports(item)or (source and source.Parent and source:FindFirstChildWhichIsA("BasePart", true))
                or Equipment.findExistingTool(player, item) or (stock and stock.tool and stock.tool.Parent and not stock.tool:GetAttribute("BloxCatalogHotbarOnly")) or fruitModels:available(item)
            local hotbarOnly=Equipment.allowsHotbarOnly(item)and not available
                or NativeAbilities.hotbarFallback(item)~=nil
                or (item.category=="Swords"or item.category=="Guns")and NativeAbilities.supports(item)and not Equipment.findExistingTool(player,item)
            local card = make("Frame", content, {Name = "Item_" .. item.id, LayoutOrder = index,
                BackgroundColor3 = available and colors.available or colors.surface, BorderSizePixel = 0})
            card:SetAttribute("ItemId", item.id); round(card, false)
            local activeSkin=abilities:activeSkin(item)
            local darkV3=item.id=="1250"and stock and stock.tool and stock.tool:GetAttribute("BloxCatalogDarkBladeStage")==3
            if flags.Icons then image(card, darkV3 and DarkBladePreview.icon()or activeSkin and (MagnetPreview.supports(activeSkin)and MagnetPreview.icon or KitsuneSkin.icon)or item, UDim2.fromOffset(8, 8), UDim2.fromOffset(58, 58)) end
            local left = flags.Icons and 74 or 10
            text(card, "Name", stock and stock.tool and stock.tool:GetAttribute("BloxCatalogDisplayName")or item.title ~= "" and item.title or item.name, UDim2.fromOffset(left, 6), UDim2.new(1, -left - 8, 0, 50), 13)
            text(card, "Metadata", item.rarity .. " • " .. item.id..(genuinePermanent and " • Real unlocked"or item.category=="Permanent"and " • Local copies"or ""), UDim2.fromOffset(10, 64), UDim2.new(1, -20, 0, 16), 10, true)
            if tab == "Added" then
                local galaxy=KitsuneSkin.supports(item)or MagnetPreview.supports(item)
                local skinnedBase=activeSkin~=nil and activeSkin~=false
                if galaxy then
                    card.Metadata.Text..=" • ×"..stock.count
                    button(card,"Skin",abilities:skinEquipped(item)and "On"or "Skin",UDim2.fromOffset(8,84),UDim2.new(1,-184,0,42),function()applyFruitSkin(item)end)
                elseif item.id=="1250"then
                    local stage=stock.tool and stock.tool:GetAttribute("BloxCatalogDarkBladeStage")or 1
                    button(card,"Variant",stage==3 and "V1"or "V3",UDim2.fromOffset(8,84),UDim2.new(1,-184,0,42),function()equip(item,false,stage==3 and "V1"or "V3")end)
                else
                    text(card, "Count", "×" .. stock.count, UDim2.fromOffset(10, 88), UDim2.new(0.4, 0, 0, 22), 12)
                end
                button(card, "Equip", skinnedBase and "Base"or genuinePermanent and "Equip real"or stock.equipped and (item.category=="Permanent"and "Previewing"or "Equipped")or item.category=="Permanent"and "Preview"or hotbarOnly and "Hotbar"or available and "Equip" or "No model", UDim2.new(1, -168, 1, -48), UDim2.fromOffset(76, 42), function() if skinnedBase or not stock.equipped then equip(item)end end, (available or hotbarOnly)and colors.green or colors.surface)
                button(card, "Clear", "Clear", UDim2.new(1, -84, 1, -48), UDim2.fromOffset(76, 42), function()
                    local ok, err = Inventory.clear(state, item.id)
                    updateQuantity(); render(); tell(ok and "Item cleared from the local inventory." or ("Clear failed: " .. tostring(err)))
                end, colors.red)
            else
                local details=button(card, "Details", "View", UDim2.fromOffset(8, 84), UDim2.fromOffset(60, 42), function() preview(item) end)
                local directEquip=tab=="Inventory"and (item.category=="Permanent"or item.category=="Fruits"or item.isPhysicalFruit)
                if directEquip then
                    details.Size=UDim2.new(1/3,-12,0,42)
                    button(card,"Equip",genuinePermanent and "Equip real"or stock and stock.equipped and (item.category=="Permanent"and "Previewing"or "Equipped")or item.category=="Permanent"and "Preview"or hotbarOnly and "Hotbar"or available and "Equip"or "No model",UDim2.new(1/3,4,1,-48),UDim2.new(1/3,-8,0,42),function()
                        if not available and not hotbarOnly then tell("Missing 3D model for "..item.name);return end
                        if not state.items[item.id]and not genuinePermanent then
                            local ok,err=Inventory.add(state,item);if not ok then tell(tostring(err));return end
                            updateQuantity()
                        end
                        equip(item)
                    end,(available or hotbarOnly)and colors.green or colors.surface)
                end
                local action=button(card, "Action", tab == "Visual" and (hotbarOnly and "Hotbar"or available and "Equip" or "No model") or tab == "Gift Perm" and "Gift" or "+ Add",
                    UDim2.new(1, -94, 1, -48), UDim2.fromOffset(86, 42), function()
                        if tab == "Visual" then useVisual(item)
                        elseif tab == "Gift Perm" then showGift(item)
                        else
                            local ok, err = Inventory.add(state, item)
                            if ok then
                                updateQuantity()
                                if hotbarOnly and item.category~="Permanent"then equip(item)
                                else tell((state.native and "Added to Items locally: " or "Added to panel only / Items offline: ") .. item.name)end
                            else
                                tell("Add failed: " .. tostring(err))
                                warn("[Blox Catalog] " .. status.Text)
                                if state.native and state.native.lastFailure and typeof(writefile) == "function" then
                                    local failure = {schemaVersion = 1, placeId = game.PlaceId, placeVersion = game.PlaceVersion, write = state.native.lastFailure}
                                    pcall(writefile, "blox-catalog-native-error-" .. game.PlaceId .. ".json", game:GetService("HttpService"):JSONEncode(failure))
                                end
                            end
                        end
                    end, tab == "Visual" and not available and colors.surface or colors.green)
                if directEquip then
                    action.Position=UDim2.new(2/3,4,1,-48);action.Size=UDim2.new(1/3,-12,0,42)
                end
            end
        end
    end

    refreshModels = function()
        if scanning or not alive then return end
        fruitModels:clearErrors()
        scanning = true
        task.spawn(function()
            if not state.native then
                local linked, bridge = pcall(NativeItems.connect, equip,function()abilities:removeCategory({category="Permanent"})end)
                if linked then
                    -- The GUI may close while cached imports are yielding.
                    if not alive then bridge:close(); return end
                    local synced, syncError = true, nil
                    for _, row in pairs(state.items) do
                        synced, syncError = bridge:sync(row.item, row.count, row.tool and row.tool.Parent ~= nil, row.equipped)
                        if not synced then break end
                    end
                    if synced then
                        state.native = bridge; state.nativeError = nil
                        print("[Blox Catalog] Native Items linked locally")
                    else
                        local cleaned = bridge:close()
                        if not cleaned then state.native = bridge end
                        state.nativeError = tostring(syncError)
                    end
                else state.nativeError = tostring(bridge) end
            end
            local storage = game:GetService("ReplicatedStorage")
            local previewHolder=playerGui:FindFirstChild("__ReplicatedSpinnerInstances")
            local roots = previewHolder and {previewHolder} or {}
            for _, root in pairs({storage:FindFirstChild("HybridDownloadedFruitTemplates"),
                player:FindFirstChild("Backpack"), player.Character, playerGui:FindFirstChild("WeaponAssetCache")}) do
                table.insert(roots, root)
            end
            for _, node in ipairs(workspace:GetChildren()) do
                if node:IsA("Tool") then table.insert(roots, node) end
            end
            local found, visited = {}, 0
            for _, root in ipairs(roots) do
                local queue, head = {root}, 1
                while queue[head] and visited < 3000 and alive do
                    local node = queue[head]; head += 1; visited += 1
                    if not node:GetAttribute("BloxCatalogOwned") and (node:IsA("Tool") or node:IsA("Model")) then
                        local id = tostring(node:GetAttribute("ItemId") or "")
                        if id == "" and node:IsA("Tool") and node.Parent~=previewHolder then id = Catalog.byToolName[node.Name] or "" end
                        if Catalog.byId[id] then
                            if node.Parent==previewHolder then
                                local captured=fruitModels:capture(Catalog.byId[id],node)
                                if captured then found[id]=captured end
                            else
                                found[id] = node
                                if node:IsA("Tool") and (node.Parent == workspace or node.Parent == player.Character or node.Parent == player:FindFirstChildOfClass("Backpack")) then
                                    fruitModels:capture(Catalog.byId[id],node)
                                end
                            end
                        end
                    end
                    for _, child in ipairs(node:GetChildren()) do
                        if #queue >= 3000 then break end
                        if not node:GetAttribute("BloxCatalogOwned") and not child:IsA("LuaSourceContainer") and not child:IsA("BasePart") then table.insert(queue, child) end
                    end
                    if visited % 100 == 0 then task.wait() end
                end
            end
            scanning = false
            if not alive then return end
            models = found
            info.Text = Catalog.count .. " records / " .. (state.native and "Items linked locally" or "Items offline / panel only")
            info:SetAttribute("ItemsLinked", state.native ~= nil)
            if tab ~= "Balance" then render() end
            local modelCount = 0
            for _ in pairs(found) do modelCount += 1 end
            tell(state.nativeError and ("Items offline: " .. state.nativeError) or ("Items linked locally / " .. modelCount .. " models available"))
            print("[Blox Catalog] " .. status.Text)
        end)
    end
    table.insert(connections, search:GetPropertyChangedSignal("Text"):Connect(function()
        query = search.Text; page = 1; render()
    end))
    table.insert(connections, player.CharacterAdded:Connect(function()
        equipment:close()
        for _, row in pairs(state.items) do
            if state.native then
                local ok, err = state.native:sync(row.item, row.count, false, false)
                if not ok then tell(tostring(err)) end
            end
        end
        refreshModels()
    end))
    table.insert(connections, Input.InputBegan:Connect(function(key, processed)
        if Input:GetFocusedTextBox() then return end
        if key.KeyCode==Enum.KeyCode.P then setVisible(gui:GetAttribute("Hidden")==true);return end
        if processed then return end
        if key.KeyCode == Enum.KeyCode.Escape then closeModal()
        elseif key.KeyCode == Enum.KeyCode.RightShift then setVisible(gui:GetAttribute("Hidden") == true)
        elseif key.KeyCode == Enum.KeyCode.F6 then refreshModels() end
    end))
    local dragging, origin, start
    local function clamp(position)
        local bounds, size = gui.AbsoluteSize, panel.AbsoluteSize
        return UDim2.fromOffset(math.clamp(position.X.Scale * bounds.X + position.X.Offset, size.X / 2, math.max(size.X / 2, bounds.X - size.X / 2)),
            math.clamp(position.Y.Scale * bounds.Y + position.Y.Offset, size.Y / 2, math.max(size.Y / 2, bounds.Y - size.Y / 2)))
    end
    table.insert(connections, drag.InputBegan:Connect(function(key)
        if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
            dragging, origin, start = key, key.Position, panel.Position
        end
    end))
    table.insert(connections, Input.InputChanged:Connect(function(key)
        if dragging and (key == dragging or key.UserInputType == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1) then
            local delta = key.Position - origin
            panel.Position = clamp(start + UDim2.fromOffset(delta.X, delta.Y))
        end
    end))
    table.insert(connections, Input.InputEnded:Connect(function(key)
        if key == dragging then dragging = nil end
    end))
    resize=function()
        local size = gui.AbsoluteSize
        local point=Vector2.new(panel.Position.X.Scale*size.X+panel.Position.X.Offset,panel.Position.Y.Scale*size.Y+panel.Position.Y.Offset)
        local bounds=TradeLayout.measure(size,fullLayout,point)
        local rect=bounds.catalog
        panel.Size=UDim2.fromOffset(rect.w,rect.h)
        local compact = size.Y < 540
        nav.Position = UDim2.fromOffset(12, 48); nav.Size = UDim2.new(1, -24, 0, compact and 30 or 38)
        info.Visible = not compact; info.Position = UDim2.fromOffset(14, 92); info.Size = UDim2.new(1, -28, 0, 18)
        search.Position = UDim2.fromOffset(12, compact and 86 or 116); search.Size = UDim2.new(1, -24, 0, compact and 32 or 40)
        tabs.Position = UDim2.fromOffset(12, compact and 124 or 164); tabs.Size = UDim2.new(1, -24, 0, compact and 32 or 38)
        layoutContent()
        footer.Position = UDim2.new(0, 12, 1, -58); footer.Size = UDim2.new(1, -24, 0, 34)
        status.Position = UDim2.new(0, 14, 1, -22); status.Size = UDim2.new(1, -28, 0, 20)
        panel.Position=UDim2.fromOffset(rect.x+rect.w/2,rect.y+rect.h/2)
        render()
    end
    table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
    gui.Destroying:Connect(function()
        alive = false
        if env.__catalogActiveUI==gui then env.__catalogActiveUI=nil end
        stopTradeClone()
        if visualizer then visualizer.stop(false) end
        state.previewStates:close()
        equipment:close(true)
        fruitModels:close()
        nativeEquip:close()
        shopGifts:close()
        trade:close()
        if nativeDialogue then nativeDialogue:close() end
        if state.native then
            local called, ok, err = pcall(state.native.close, state.native)
            if not called or not ok then warn("[Blox Catalog] Native restore failed: " .. tostring(called and err or ok)) end
        end
        for _, connection in ipairs(connections) do connection:Disconnect() end
        table.clear(models)
    end)
    fruitModels:watch(player,Catalog.byId,function()if alive then render()end end)
    fruitModels.archive=FruitArchive.new(nil,function(id,ok,message)
        if not alive then return end
        gui:SetAttribute("FruitArchiveLastId",id)
        gui:SetAttribute("FruitArchiveStatus",ok and "Saved"or "Failed")
        if not ok then warn("[Blox Catalog] Fruit capture not saved: "..id.." / "..tostring(message))end
    end)
    resize(); refreshModels()
    task.spawn(function()
        local function prepareWeaponHost(tool)
            local selected
            for _,root in pairs({player:FindFirstChildOfClass("Backpack"),player.Character})do
                for _,real in ipairs(root:GetChildren())do
                    if real:IsA("Tool")and not real:GetAttribute("BloxCatalogOwned")and (real.ToolTip=="Sword"or real.ToolTip=="Gun")then
                        selected=Catalog.byId[tostring(real:GetAttribute("ItemId"))];if selected then break end
                    end
                end
                if selected then break end
            end
            if selected and NativeAbilities.supports(selected)then return abilities:previewTool(tool,selected)end
        end
        local ok, value = pcall(AvatarVisualizer.start, {host=avatarHost, states=state.previewStates,onClose=function()end,prepareWeaponHost=prepareWeaponHost,getWeaponHotbarFrame=function(tool)return abilities:hotbarFrame(tool)end})
        if ok then
            visualizer = value
            if not alive then visualizer.stop(false)end
        else
            warn("[Blox Catalog] Visualizer startup failed: " .. tostring(value))
            tell("Visualizer chưa khởi tạo: " .. tostring(value))
        end
    end)
    return gui
end

return UI
