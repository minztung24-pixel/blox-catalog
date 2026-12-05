-- Ported from the user's own THT Item Visualizer; native game data and purchases remain separate.
local GiftMask = require(script.Parent.GiftMask)
local MotionPacks = require(script.Parent.MotionPacks)
local AvatarBody = require(script.Parent.AvatarBody)
local AvatarTitles = require(script.Parent.AvatarTitles)
local VisualWeapons = require(script.Parent.VisualWeapons)
local AvatarClones = require(script.Parent.AvatarClones)
local CharacterStates = require(script.Parent.CharacterStates)
local AvatarWearables = require(script.Parent.AvatarWearables)
local AvatarVisualizer={}
function AvatarVisualizer.start(options)
options=options or {}
-- Catalog animation item IDs are not playable AnimationIds. Ask Roblox to
-- build a temporary R15 rig so its Animate tree supplies the actual clips.
local function resolveCatalogMotionPack(assets, poses)
    local description = Instance.new("HumanoidDescription")
    for _, pose in ipairs(poses) do
        local id = assets[pose]
        if id then
            local property = pose:sub(1,1):upper() .. pose:sub(2) .. "Animation"
            description[property] = id
        end
    end
    local ok, model = pcall(function()
        return game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(
            description, Enum.HumanoidRigType.R15,
            Enum.AssetTypeVerification.ClientOnly)
    end)
    description:Destroy()
    if not ok or not model then error("Không tạo được gói chuyển động: " .. tostring(model)) end
    local clips = {}
    local animate = model:FindFirstChild("Animate", true)
    for _, pose in ipairs(poses) do
        if assets[pose] then
            local group = animate and animate:FindFirstChild(pose)
            local animation = group and (group:IsA("Animation") and group
                or group:FindFirstChild("Animation1")
                or group:FindFirstChildWhichIsA("Animation", true))
            if animation and animation:IsA("Animation") and animation.AnimationId ~= "" then
                clips[pose] = animation.AnimationId
            end
        end
    end
    model:Destroy()
    for _, pose in ipairs(poses) do
        if assets[pose] and not clips[pose] then
            error("Thiếu clip " .. pose .. " trong gói chuyển động")
        end
    end
    return clips
end

do
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local env = type(getgenv) == "function" and getgenv() or _G
local previousKeys = {"__bloxCatalogVisualWeaponPicker", "__bloxCatalogVisualWeaponFX", "__bloxCatalogVisualNativeWeapon", "__bloxCatalogVisualWeaponSkin", "__bloxCatalogVisualExactAvatar", "__bloxCatalogVisualStableRoomMoon", "__bloxCatalogVisualR6GaitAura", "__bloxCatalogVisualV8R6AdidasFix", "__bloxCatalogVisualV8V24RigFix", "__bloxCatalogVisualV8SkinAdidas", "__bloxCatalogVisualV8FaceAdidas", "__bloxCatalogVisualPanelV26Safe", "__bloxCatalogVisualPanelV26Fixed"}
for version = 26, 9, -1 do previousKeys[#previousKeys+1] = "__bloxCatalogVisualPanelV" .. version end
for _, key in ipairs(previousKeys) do
    local previous = env[key]
    if previous and type(previous.stop) == "function" then pcall(function() previous.stop(true) end) end
    env[key] = nil
end
for _, key in ipairs({"__bloxCatalogVisualPanelV8", "__bloxCatalogVisualPanelV7", "__bloxCatalogVisualPanelV6", "__bloxCatalogVisualPanelV5", "__bloxCatalogVisualPanelV4", "__bloxCatalogVisualPanelV2", "__bloxCatalogVisualPanel"}) do
    local old = env[key]
    if old and type(old.stop) == "function" then old.stop(true) end
end
if env.__bloxCatalogVisualHideState and type(env.__bloxCatalogVisualHideState.stop) == "function" then
    env.__bloxCatalogVisualHideState.stop()
end
if type(env.__bloxCatalogVisualHideStop) == "function" then env.__bloxCatalogVisualHideStop() end
if env.__bloxCatalogVisualListMask then
    for _, connection in ipairs(env.__bloxCatalogVisualListMask) do connection:Disconnect() end
    env.__bloxCatalogVisualListMask = nil
end
-- Call from a LocalScript for a local visual only. The decorative blue check
-- does not change account verification.
-- Required api fields: Instance, UDim2, Color3, Enum, and TweenService.
-- UDim, TweenInfo, Vector2, Vector3, and ColorSequence are Roblox globals.
-- RunService is not needed.

local createDeveloperNameplate=AvatarTitles
local function createVisualizerSettings(api)
    local file="BloxCatalog_Visualizer_"..tostring(api.placeId)..".json"
    local function companionDefaults()
        return {mode="display",role="off",color="blue",roleColor="red",ownerShine="white",
            adminShine="white",developerShine="white",creatorShine="white",direction="right",height=0.75,size=1}
    end
    local data={version=1,hideRoom=true,username="",avatar="",weapon="",
        pack="",customBundle="",developer=false,developerMode="developer",developerColor="blue",
        developerRole="off",developerRoleColors={owner="red",admin="red",developer="red",creator="red"},
        developerOwnerShine="white",developerAdminShine="white",
        developerDeveloperShine="white",developerCreatorShine="white",
        cloneTitleMode="follow",cloneRole="follow",
        companionTitles={companionDefaults(),companionDefaults()},
        companionUsernames={"",""},companionPacks={"default","default"},
        developerShineDirection="right",developerHeight=0.75,developerSize=1,
        page="avatar",collapsed=false,
        autoExecute=true}
    local disk=type(api.readfile)=="function" and type(api.writefile)=="function"
    local raw
    if disk then
        local ok,value=pcall(api.readfile,file)
        if ok and type(value)=="string" then raw=value end
    end
    if not raw and disk and game.GameId==994732206 then
        local ok,previous=pcall(api.readfile,"THT_Item_Visualizer_"..tostring(api.placeId)..".json")
        if ok and type(previous)=="string"then
            local decoded,value=pcall(function()return api.http:JSONDecode(previous)end)
            if decoded and type(value)=="table"then
                value.weapon="";value.autoExecute=true
                local encoded,text=pcall(function()return api.http:JSONEncode(value)end)
                if encoded then raw=text end
            end
        end
    end
    if not raw and api.env then raw=api.env.__BloxCatalogVisualizerSettings end
    if type(raw)=="string" then
        local ok,value=pcall(function() return api.http:JSONDecode(raw) end)
        if ok and type(value)=="table" and value.version==1 then
            if type(value.hideRoom)=="boolean" then data.hideRoom=value.hideRoom end
            if type(value.username)=="string" and #value.username<=40
                and (value.username=="" or value.username:match("^[%w_]+$")) then data.username=value.username end
            if type(value.avatar)=="string" and #value.avatar<=40
                and (value.avatar=="" or value.avatar:match("^[%w_]+$")) then data.avatar=value.avatar end
            if type(value.weapon)=="string" and #value.weapon<=40
                and value.weapon:match("^[%w_]*$") then data.weapon=value.weapon end
            if value.pack=="community" or value.pack=="aura" then data.pack=value.pack end
            if type(value.customBundle)=="string" and #value.customBundle<=16 and value.customBundle:match("^%d+$") then data.customBundle=value.customBundle end
            if value.pack=="custom" and data.customBundle~="" then data.pack="custom" end
            if type(value.developer)=="boolean" then data.developer=value.developer end
            if value.developerMode=="developer" or value.developerMode=="creator"
                or value.developerMode=="owner" or value.developerMode=="admin"
                or value.developerMode=="display" then data.developerMode=value.developerMode end
            if value.developerRole=="off" or value.developerRole=="owner"
                or value.developerRole=="admin" or value.developerRole=="developer"
                or value.developerRole=="creator" then
                data.developerRole=value.developerRole end
            if value.cloneTitleMode=="follow" or value.cloneTitleMode=="off"
                or value.cloneTitleMode=="developer" or value.cloneTitleMode=="creator"
                or value.cloneTitleMode=="owner" or value.cloneTitleMode=="admin"
                or value.cloneTitleMode=="display" then data.cloneTitleMode=value.cloneTitleMode end
            if value.cloneRole=="follow" or value.cloneRole=="off"
                or value.cloneRole=="owner" or value.cloneRole=="admin"
                or value.cloneRole=="developer" or value.cloneRole=="creator" then data.cloneRole=value.cloneRole end
            if type(value.companionTitles)=="table" then
                for index=1,2 do
                    local saved=value.companionTitles[index]
                    if type(saved)=="table" then
                        local style=data.companionTitles[index]
                        if saved.mode=="off" or saved.mode=="developer" or saved.mode=="creator"
                            or saved.mode=="owner" or saved.mode=="admin"
                            or saved.mode=="display" then style.mode=saved.mode end
                        if saved.role=="off" or saved.role=="owner" or saved.role=="admin"
                            or saved.role=="developer" or saved.role=="creator" then style.role=saved.role end
                        if saved.color=="blue" or saved.color=="sky" or saved.color=="navy" or saved.color=="red"
                            or saved.color=="yellow" then style.color=saved.color end
                        if saved.roleColor=="blue" or saved.roleColor=="sky" or saved.roleColor=="navy"
                            or saved.roleColor=="red" or saved.roleColor=="yellow" then
                            style.roleColor=saved.roleColor end
                        for _,field in ipairs({"ownerShine","adminShine","developerShine","creatorShine"}) do
                            if saved[field]=="white" or saved[field]=="yellow" or saved[field]=="red" then
                                style[field]=saved[field]
                            end
                        end
                        if saved.direction=="right" or saved.direction=="left" then
                            style.direction=saved.direction end
                        if type(saved.height)=="number" and saved.height==saved.height then
                            style.height=math.clamp(saved.height,0,3) end
                        if type(saved.size)=="number" and saved.size==saved.size then
                            style.size=math.clamp(saved.size,0.7,1.6) end
                    end
                end
            end
            if type(value.companionUsernames)=="table" then
                for index=1,2 do
                    local name=value.companionUsernames[index]
                    if type(name)=="string" and (name==""
                        or (#name>=3 and #name<=20 and name:match("^[%w_]+$"))) then
                        data.companionUsernames[index]=name
                    end
                end
            end
            if type(value.companionPacks)=="table" then
                for index=1,2 do
                    local pack=value.companionPacks[index]
                    if pack=="default" or pack=="community" or pack=="aura" then
                        data.companionPacks[index]=pack
                    end
                end
            end
            if value.developerRoleShine=="white" or value.developerRoleShine=="yellow"
                or value.developerRoleShine=="red" then
                data.developerOwnerShine=value.developerRoleShine
                data.developerAdminShine=value.developerRoleShine
            end
            for _,entry in ipairs({{"developerOwnerShine","owner"},
                {"developerAdminShine","admin"},{"developerDeveloperShine","developer"},
                {"developerCreatorShine","creator"}}) do
                local selected=value[entry[1]]
                if selected=="white" or selected=="yellow" or selected=="red" then
                    data[entry[1]]=selected
                end
            end
            if value.developerColor=="blue" or value.developerColor=="sky" or value.developerColor=="navy" or value.developerColor=="red"
                or value.developerColor=="yellow" then data.developerColor=value.developerColor end
            if type(value.developerRoleColors)=="table" then
                for _,role in ipairs({"owner","admin","developer","creator"}) do
                    local selected=value.developerRoleColors[role]
                    if selected=="blue" or selected=="sky" or selected=="navy" or selected=="red"
                        or selected=="yellow" then data.developerRoleColors[role]=selected end
                end
            end
            if value.developerShineDirection=="right" or value.developerShineDirection=="left" then
                data.developerShineDirection=value.developerShineDirection end
            if type(value.developerHeight)=="number" and value.developerHeight==value.developerHeight then
                data.developerHeight=math.clamp(value.developerHeight,0,3) end
            if type(value.developerSize)=="number" and value.developerSize==value.developerSize then
                data.developerSize=math.clamp(value.developerSize,0.7,1.6) end
            if value.page=="avatar" or value.page=="weapons" or value.page=="effects" or value.page=="clone"or value.page=="states"then data.page=value.page end
            if type(value.collapsed)=="boolean" then data.collapsed=value.collapsed end
            if type(value.autoExecute)=="boolean" then data.autoExecute=value.autoExecute end
        end
    end
    local function save()
        local ok,encoded=pcall(function() return api.http:JSONEncode(data) end)
        if not ok then return false end
        if api.env then api.env.__BloxCatalogVisualizerSettings=encoded end
        if not disk then return false end
        local written=pcall(api.writefile,file,encoded)
        return written
    end
    return data,save,disk,file
end

local settings,saveSettings,settingsPersistent=createVisualizerSettings({
    http=game:GetService("HttpService"),placeId=game.PlaceId,
    readfile=readfile,writefile=writefile,env=env})
local persistSettings
local state: any = {
    alive = true, hideRoom = settings.hideRoom, connections = {},
    giftTitles = setmetatable({}, {__mode = "k"}),
    targets = setmetatable({}, {__mode = "k"}), avatarToken = 0,
    statusSerial = 0,
    avatarBusy = false, originalAppearance = nil,
}
env.__bloxCatalogVisualWeaponPicker = state

local function on(signal, callback)
    local connection = signal:Connect(function(...)
        if state.alive then callback(...) end
    end)
    state.connections[#state.connections + 1] = connection
    return connection
end

local function corner(parent, radius)
    local item = Instance.new("UICorner")
    item.CornerRadius = UDim.new(0, radius)
    item.Parent = parent
end

local function makeText(parent, value, x, y, width, height, size, color)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Text = value
    item.TextColor3 = color
    item.TextSize = size
    item.Font = Enum.Font.GothamBold
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.TextTruncate = Enum.TextTruncate.AtEnd
    item.Position = UDim2.fromOffset(x, y)
    item.Size = UDim2.fromOffset(width, height)
    item.ZIndex = parent.ZIndex + 1
    item.Parent = parent
    return item
end

local function makeButton(parent, value, x, y, width, height, color)
    local item = Instance.new("TextButton")
    item.Text = value
    item.TextColor3 = Color3.fromRGB(255, 255, 255)
    item.TextSize = 13
    item.Font = Enum.Font.GothamBold
    item.AutoButtonColor = true
    item.BorderSizePixel = 0
    item.BackgroundColor3 = color
    item.Position = UDim2.fromOffset(x, y)
    item.Size = UDim2.fromOffset(width, height)
    item.ZIndex = parent.ZIndex + 1
    item.Parent = parent
    corner(item, 8)
    return item
end
local ownUI=options.host==nil
local ui=ownUI and Instance.new("ScreenGui") or options.host:FindFirstAncestorWhichIsA("ScreenGui")
assert(ui,"Visualizer host must belong to a ScreenGui")
if ownUI then
    ui.Name="BloxCatalogVisualizer"; ui.ResetOnSpawn=false; ui.IgnoreGuiInset=true
    ui.DisplayOrder=86; ui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
end
local theme={surface=Color3.fromRGB(20,22,31),card=Color3.fromRGB(35,38,52),
    edge=Color3.fromRGB(66,66,89),purple=Color3.fromRGB(115,86,255),
    text=Color3.fromRGB(241,241,250),muted=Color3.fromRGB(152,156,180)}
local function themeStroke(parent,color,transparency)
    local stroke=Instance.new("UIStroke"); stroke.Color=color or theme.edge
    stroke.Thickness=1; stroke.Transparency=transparency or 0; stroke.Parent=parent
end
local panel=Instance.new("Frame"); panel.Name="Controls"
panel.Size=UDim2.fromOffset(360,548); panel.Position=UDim2.new(1,-374,0,54)
panel.BackgroundColor3=theme.surface; panel.BorderSizePixel=0; panel.ZIndex=20
panel.ClipsDescendants=true; panel.Parent=ui; corner(panel,12); themeStroke(panel,Color3.fromRGB(100,87,147),.15)
for row=0,9 do for column=0,7 do
    local dot=Instance.new("Frame"); dot.Size=UDim2.fromOffset(2,2)
    dot.Position=UDim2.fromOffset(20+column*44,62+row*44)
    dot.BackgroundColor3=Color3.fromRGB(95,92,132); dot.BackgroundTransparency=.88
    dot.BorderSizePixel=0; dot.ZIndex=20; dot.Parent=panel
end end
local header=Instance.new("Frame"); header.Name="Header"
header.Size=UDim2.fromOffset(360,44); header.BackgroundColor3=Color3.fromRGB(29,31,43)
header.BorderSizePixel=0; header.ZIndex=21; header.Parent=panel; corner(header,12)
local headerGradient=Instance.new("UIGradient")
headerGradient.Color=ColorSequence.new(Color3.fromRGB(34,35,51),Color3.fromRGB(24,26,36)); headerGradient.Parent=header
local logo=makeButton(header,"B",10,9,27,27,theme.purple); logo.AutoButtonColor=false; logo.TextSize=15
makeText(header,"BLOX FRUITS · VISUALIZER",45,10,196,25,12,theme.text)
local badge=makeText(header,"LOCAL",246,14,43,18,9,Color3.fromRGB(191,180,255))
badge.BackgroundTransparency=0; badge.BackgroundColor3=Color3.fromRGB(53,43,89); corner(badge,6)
badge.TextXAlignment=Enum.TextXAlignment.Center
local collapseButton=makeButton(header,"-",296,10,24,24,Color3.fromRGB(43,46,62))
local closeButton=makeButton(header,"X",326,10,24,24,Color3.fromRGB(43,46,62))
local body=Instance.new("Frame"); body.Name="MenuBody"
body.BackgroundTransparency=1; body.Position=UDim2.fromOffset(0,44)
body.Size=UDim2.fromOffset(360,504); body.ZIndex=21; body.Parent=panel
local pages,tabs={},{}
local openWeaponPicker
local usernameBox
local function showMenuPage(id)
    for key,page in pairs(pages) do page.Visible=key==id end
    for key,tab in pairs(tabs) do
        tab.BackgroundColor3=key==id and theme.purple or Color3.fromRGB(39,42,57)
        tab.TextColor3=key==id and theme.text or theme.muted
    end
end
for index,entry in ipairs({{"avatar","AVATAR"},{"weapons","VŨ KHÍ"},{"effects","HIỆU ỨNG"},{"clone","BẢN SAO"},{"states","TỘC / Ô"}}) do
    local id=entry[1]
    local tab=makeButton(body,entry[2],10+(index-1)*68,8,64,31,theme.card)
    tab.Name="Tab_"..id; tab.TextSize=10; tabs[id]=tab
    local page=Instance.new((id=="effects" or id=="clone"or id=="states") and "ScrollingFrame" or "Frame"); page.Name="Page_"..id
    page.BackgroundTransparency=1; page.Position=UDim2.fromOffset(10,52)
    page.Size=UDim2.fromOffset(340,394); page.ZIndex=22; page.Parent=body; pages[id]=page
    if id=="effects" then
        page.BorderSizePixel=0; page.ScrollBarThickness=4
        page.ScrollBarImageColor3=Color3.fromRGB(124,103,199)
        page.CanvasSize=UDim2.fromOffset(0,1410)
        page.ScrollingDirection=Enum.ScrollingDirection.Y
    elseif id=="clone"or id=="states" then
        page.BorderSizePixel=0; page.ScrollBarThickness=4
        page.ScrollBarImageColor3=Color3.fromRGB(124,103,199)
        page.CanvasSize=UDim2.fromOffset(0,id=="states"and 804 or 820)
        page.ScrollingDirection=Enum.ScrollingDirection.Y
    end
    on(tab.MouseButton1Click,function()
        usernameBox:ReleaseFocus(false)
        showMenuPage(id)
        settings.page=id; persistSettings()
        if id=="weapons" and openWeaponPicker then openWeaponPicker() end
    end)
end
local avatarPage,effectsPage,weaponPage=pages.avatar,pages.effects,pages.weapons
state.CloneHostPage=pages.clone
local function section(parent,label,y)
    local accent=Instance.new("Frame"); accent.BorderSizePixel=0
    accent.BackgroundColor3=theme.purple; accent.Position=UDim2.fromOffset(0,y+3)
    accent.Size=UDim2.fromOffset(3,12); accent.ZIndex=parent.ZIndex+1; accent.Parent=parent; corner(accent,2)
    makeText(parent,label,10,y,326,18,10,Color3.fromRGB(165,147,255))
end
local function surface(parent,y,height)
    local card=Instance.new("Frame"); card.BackgroundColor3=theme.card
    card.BackgroundTransparency=.1; card.BorderSizePixel=0; card.Position=UDim2.fromOffset(0,y)
    card.Size=UDim2.fromOffset(340,height); card.ZIndex=parent.ZIndex+1; card.Parent=parent
    corner(card,8); themeStroke(card,theme.edge,.45); return card
end
if options.states then
    local controller=options.states
    local page=pages.states
    section(page,"ĐỀ XUẤT Ô CÒN THIẾU",0)
    local suggestion=makeText(page,"",0,24,340,42,11,theme.text);suggestion.TextWrapped=true
    local addControls=makeButton(page,"Add các ô còn thiếu",0,72,340,32,theme.purple)
    local refresh=makeButton(page,"Quét lại",0,112,340,30,theme.card)
    local result=makeText(page,"",0,150,340,50,11,theme.muted);result.TextWrapped=true
    local stateLabels,stateButtons,colorButtons={},{},{}
    local function update()
        local keys={};for _,def in ipairs(controller:missing())do table.insert(keys,def.key)end
        suggestion.Text=#keys==0 and "Đã đủ T → J → E → R"or "Đề xuất Add: "..table.concat(keys," → ")
        addControls.Active=#keys>0;addControls.Text=#keys>0 and "Add các ô còn thiếu"or "Đã đủ các ô"
        local names=CharacterStates.statusTools(controller:currentRace().name)
        for index,label in pairs(stateLabels)do
            local slot=index+4
            label.Text=slot.." · "..names[index]
            local tool=controller.stateSlots[slot]
            stateButtons[index].Text=tool and tool.Parent and tool.Name==names[index]and "Đã thêm"or "Add"
        end
        for color,button in pairs(colorButtons)do
            button.BackgroundColor3=controller.selected and controller.selected.name=="Draco"and controller.dracoColor==color and theme.purple or theme.card
        end
    end
    local function perform(callback)
        local ok,value=pcall(callback);result.Text=ok and tostring(value or "Đã áp dụng hiển thị")or tostring(value);update()
    end
    on(addControls.MouseButton1Click,function()perform(function()return "Đã thêm "..controller:addMissing().." ô hiển thị"end)end)
    on(refresh.MouseButton1Click,function()perform(function()controller:scanRaces();return "Đã quét mẫu tộc và các ô gốc"end)end)
    section(page,"TỘC NHÂN VẬT",210)
    for index,race in ipairs(CharacterStates.races)do
        local button=makeButton(page,race.name,(index-1)%2*172,240+math.floor((index-1)/2)*39,166,32,theme.card)
        button.Name="Race_"..race.name
        on(button.MouseButton1Click,function()perform(function()controller:selectRace(race.name);return "Tộc hiển thị: "..race.name end)end)
    end
    local restore=makeButton(page,"Khôi phục tộc gốc",172,357,166,32,theme.card)
    restore.Name="RestoreRace"
    on(restore.MouseButton1Click,function()perform(function()controller:restoreRace();return "Đã khôi phục tộc gốc"end)end)
    section(page,"MÀU CÁNH DRACO",407)
    for index,color in ipairs(CharacterStates.dracoColors)do
        local button=makeButton(page,color.name,(index-1)*172,437,166,32,theme.card)
        button.Name="DracoColor_"..color.id;colorButtons[color.id]=button
        on(button.MouseButton1Click,function()perform(function()
            controller:setDracoColor(color.id)
            if not controller.selected or controller.selected.name~="Draco"then controller:selectRace("Draco")end
            return "Cánh Draco: "..color.name
        end)end)
    end
    section(page,"TỰ ADD Ô HIỂN THỊ HOTBAR",510)
    for index,hint in ipairs({"Race V4","Kỹ năng tộc V3","10 triệu Bounty / Honor"})do
        local y=540+(index-1)*57
        stateLabels[index]=makeText(page,"",0,y,246,23,12,theme.text)
        makeText(page,hint,0,y+24,246,18,10,theme.muted)
        local button=makeButton(page,"Add",256,y,80,34,theme.purple);stateButtons[index]=button
        on(button.MouseButton1Click,function()perform(function()
            return controller:addState(index+4)and "Đã hiển thị ô "..(index+4)or "Ô này đã có"
        end)end)
    end
    makeText(page,"Chỉ hiển thị; chọn tộc không tự Add các ô.",0,715,340,22,11,theme.muted)
    local clear=makeButton(page,"Gỡ các ô và tộc đã thêm",0,748,340,32,theme.card)
    clear.Name="ClearRaceStates"
    on(clear.MouseButton1Click,function()perform(function()controller:reset();return "Đã gỡ phần hiển thị đã thêm"end)end)
    on(tabs.states.MouseButton1Click,update);update()
end
section(avatarPage,"NGƯỜI CHƠI",0)
local roomCard=surface(avatarPage,25,62)
makeText(roomCard,"Ẩn người trong room",12,9,233,22,12,theme.text)
makeText(roomCard,"Quản lý danh sách người chơi",12,32,233,18,10,theme.muted)
local hideToggle=makeButton(roomCard,"BẬT",264,16,64,29,Color3.fromRGB(57,161,112))
section(avatarPage,"NGOẠI HÌNH ROBLOX",106)
usernameBox=Instance.new("TextBox"); usernameBox.Name="AvatarUsername"
usernameBox.PlaceholderText="Nhập username Roblox"; usernameBox.Text=""; usernameBox.ClearTextOnFocus=false
usernameBox.TextColor3=theme.text; usernameBox.PlaceholderColor3=theme.muted
usernameBox.TextSize=12; usernameBox.Font=Enum.Font.Gotham
usernameBox.BackgroundColor3=Color3.fromRGB(30,33,45); usernameBox.BorderSizePixel=0
usernameBox.Position=UDim2.fromOffset(0,132); usernameBox.Size=UDim2.fromOffset(340,36)
usernameBox.ZIndex=23; usernameBox.Parent=avatarPage; corner(usernameBox,7); themeStroke(usernameBox,theme.edge,.2)
local applyButton=makeButton(avatarPage,"Apply avatar",0,179,166,34,theme.purple)
local restoreButton=makeButton(avatarPage,"Khôi phục",174,179,166,34,theme.card)
makeText(avatarPage,"Nhập username rồi bấm Apply avatar.",0,220,340,19,11,theme.muted)
section(avatarPage,"VŨ KHÍ",262)
local weaponPickerButton=makeButton(avatarPage,"Chọn vũ khí…",0,289,340,34,theme.purple)
local scanWeaponButton=makeButton(avatarPage,"Quét mẫu game",0,348,340,31,theme.card)
makeText(avatarPage,"Đọc lại các mẫu vũ khí và hiệu ứng đã tải.",0,378,340,16,10,theme.muted)
section(effectsPage,"GÓI CHUYỂN ĐỘNG",0)
local communityCard=surface(effectsPage,28,86)
makeText(communityCard,"COMMUNITY",12,9,310,21,12,theme.text)
local adidasButton=makeButton(communityCard,"adidas Community: TẮT",12,43,316,31,Color3.fromRGB(69,58,94))
local auraCard=surface(effectsPage,128,86)
makeText(auraCard,"AURA",12,9,310,21,12,theme.text)
local auraButton=makeButton(auraCard,"adidas Aura: TẮT",12,43,316,31,Color3.fromRGB(69,58,94))
section(effectsPage,"GÓI CHUYỂN ĐỘNG TÙY CHỈNH",238)
local customCard=surface(effectsPage,266,86)
local customBox=Instance.new("TextBox"); customBox.Name="MotionBundleId";customBox.Text=settings.customBundle
customBox.PlaceholderText="ID bundle chuyển động";customBox.ClearTextOnFocus=false
customBox.Size=UDim2.fromOffset(206,34);customBox.Position=UDim2.fromOffset(10,26)
customBox.TextColor3=theme.text;customBox.BackgroundColor3=theme.surface;customBox.Parent=customCard;corner(customBox,8)
local customApply=makeButton(customCard,"Apply ID",224,26,104,34,theme.purple)
makeText(effectsPage,"Bấm lại gói đang chọn để tắt.",0,365,340,20,11,theme.muted)
section(effectsPage,"DANH HIỆU NHÂN VẬT",396)
local developerCard=surface(effectsPage,423,785)
makeText(developerCard,"Danh hiệu / tên hiển thị  •  tích xanh",12,9,316,21,12,theme.text)
local developerToggle=makeButton(developerCard,"Danh hiệu: TẮT",12,37,316,32,Color3.fromRGB(69,58,94))
developerToggle.Name="DeveloperToggle"
local titleModeButtons={}
for index,entry in ipairs({{"developer","Developer"},{"creator","Creator"},
    {"display","Tên hiển thị"},{"owner","Owner"},{"admin","Admin"}}) do
    local topRow=index<=3
    local button=makeButton(developerCard,entry[2],
        topRow and 12+(index-1)*107 or 12+(index-4)*164,
        topRow and 78 or 113,topRow and 102 or 152,31,theme.card)
    button.Name="TitleMode_"..entry[1]
    button.TextSize=11
    titleModeButtons[entry[1]]=button
end
makeText(developerCard,"VAI TRÒ TRÊN TÊN HIỂN THỊ",12,151,316,18,10,theme.muted)
local roleButtons={}
for index,entry in ipairs({{"off","KHÔNG"},{"owner","OWNER"},
    {"admin","ADMIN"},{"developer","DEVELOPER"},{"creator","CREATOR"}}) do
    local topRow=index<=3
    local button=makeButton(developerCard,entry[2],
        topRow and 12+(index-1)*107 or 12+(index-4)*164,
        topRow and 173 or 208,topRow and 102 or 152,30,theme.card)
    button.Name="RoleMode_"..entry[1]
    button.TextSize=entry[1]=="developer" and 9 or 10
    roleButtons[entry[1]]=button
end
local developerColorCaption=makeText(developerCard,"MÀU DANH HIỆU",12,245,316,18,10,theme.muted)
local developerColors={}
for index,entry in ipairs({{"blue","XANH SÁNG",Color3.fromRGB(0,140,235)},
    {"sky","XANH TRỜI",Color3.fromRGB(79,190,255)},
    {"navy","XANH DƯƠNG ĐẬM",Color3.fromRGB(32,122,248)},
    {"red","ĐỎ",Color3.fromRGB(231,72,83)},
    {"yellow","VÀNG",Color3.fromRGB(239,181,54)}}) do
    local topRow=index<=3
    local button=makeButton(developerCard,entry[2],
        topRow and 12+(index-1)*107 or 12+(index-4)*164,
        topRow and 267 or 303,topRow and 102 or 152,31,entry[3])
    button.TextSize=entry[1]=="navy" and 8 or 10
    if entry[1]=="sky" or entry[1]=="yellow" then
        button.TextColor3=Color3.fromRGB(24,30,42)
    end
    developerColors[entry[1]]=button
end
local roleShineButtons={owner={},admin={},developer={},creator={}}
for roleIndex,role in ipairs({"owner","admin","developer","creator"}) do
    local y=342+(roleIndex-1)*59
    makeText(developerCard,"VỆT SÁNG "..role:upper(),12,y,316,18,10,theme.muted)
    for index,entry in ipairs({{"white","TRẮNG"},{"yellow","VÀNG"},{"red","ĐỎ"}}) do
        local button=makeButton(developerCard,entry[2],12+(index-1)*107,y+21,102,30,theme.card)
        button.Name="RoleShine_"..role.."_"..entry[1]
        button.TextSize=11
        roleShineButtons[role][entry[1]]=button
    end
end
makeText(developerCard,"HƯỚNG VỆT SÁNG",12,578,316,18,10,theme.muted)
local shineRightButton=makeButton(developerCard,"TRÁI → PHẢI",12,599,152,31,theme.card)
local shineLeftButton=makeButton(developerCard,"PHẢI → TRÁI",176,599,152,31,theme.card)
shineRightButton.TextSize=11; shineLeftButton.TextSize=11
makeText(developerCard,"ĐỘ CAO TRÊN ĐẦU",12,639,316,18,10,theme.muted)
local heightDownButton=makeButton(developerCard,"−",12,661,69,32,theme.card)
local heightValue=makeText(developerCard,"",91,663,155,27,13,theme.text)
heightValue.TextXAlignment=Enum.TextXAlignment.Center
local heightUpButton=makeButton(developerCard,"+",258,661,70,32,theme.card)
makeText(developerCard,"CỠ CHỮ",12,700,316,18,10,theme.muted)
local sizeDownButton=makeButton(developerCard,"−",12,722,69,32,theme.card)
local sizeValue=makeText(developerCard,"",91,724,155,27,13,theme.text)
sizeValue.TextXAlignment=Enum.TextXAlignment.Center
local sizeUpButton=makeButton(developerCard,"+",258,722,70,32,theme.card)
makeText(developerCard,"Hiện trên người thật và bản sao • chỉ máy bạn",12,762,316,18,10,theme.muted)
section(effectsPage,"TRẠNG THÁI",1220)
local automationCard=surface(effectsPage,1247,137)
local autoExecuteButton=makeButton(automationCard,"Auto Execute",12,10,316,37,theme.card)
autoExecuteButton.Name="Automation_autoExecute"
autoExecuteButton.TextXAlignment=Enum.TextXAlignment.Left
autoExecuteButton.TextSize=12
local autoExecuteLinkButton=makeButton(automationCard,"Sao chép link file autoexec",12,53,316,30,theme.card)
autoExecuteLinkButton.Name="AutoExecuteInstallLink"
autoExecuteLinkButton.TextSize=10
makeText(automationCard,"Mỗi máy cài file autoexec một lần.",12,91,316,17,10,theme.muted)
makeText(automationCard,"Bật ở đây cho game đang chơi.",12,109,316,17,10,theme.muted)
local woodButton=makeButton(weaponPage,"Tắt vũ khí / khôi phục",0,364,340,30,theme.card)
local statusBar=Instance.new("Frame"); statusBar.Name="StatusBar"
statusBar.BackgroundColor3=Color3.fromRGB(27,29,40); statusBar.BorderSizePixel=0
statusBar.Position=UDim2.fromOffset(10,466); statusBar.Size=UDim2.fromOffset(340,27)
statusBar.ZIndex=22; statusBar.Parent=body; corner(statusBar,7)
makeText(statusBar,"•",8,4,12,18,13,Color3.fromRGB(154,129,255))
local status=makeText(statusBar,"Sẵn sàng",24,4,306,19,10,theme.muted)
showMenuPage(settings.page)
usernameBox.Text=settings.username
if ownUI then ui.Parent=playerGui;ui.Enabled=not options.startHidden
else
    panel.Parent=options.host;header.Visible=false
    panel.BackgroundTransparency=1;panel.Size=UDim2.fromOffset(360,504)
    body.Position=UDim2.new();body.Size=UDim2.fromOffset(360,504)
end
state.gui=ui; state.panel=panel; state.Settings=settings
on(logo.MouseButton1Click,function() if options.onCatalog then options.onCatalog() end end)
local function resizeVisualizer()
    if not ownUI then
        local scale=panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale",panel)
        scale.Scale=math.min(1,math.max(.4,(options.host.AbsoluteSize.X-8)/360))
        panel.AnchorPoint=Vector2.new(.5,0);panel.Position=UDim2.fromScale(.5,0)
        options.host.CanvasSize=UDim2.fromOffset(0,504*scale.Scale)
        return
    end
    local camera=workspace.CurrentCamera
    local bounds=camera and camera.ViewportSize or Vector2.new(800,600)
    local scale=panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale",panel)
    scale.Scale=math.min(1,(bounds.X-24)/360,(bounds.Y-24)/548)
    panel.Position=UDim2.new(1,-12-360*scale.Scale,0,math.max(12,(bounds.Y-548*scale.Scale)/2))
end
resizeVisualizer()
if options.host then on(options.host:GetPropertyChangedSignal("AbsoluteSize"),resizeVisualizer)end
if workspace.CurrentCamera then on(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),resizeVisualizer)end
badge.Text=settingsPersistent and "SAVE" or "RAM"
persistSettings=function()
    badge.Text=saveSettings() and "SAVE" or "RAM"
end

local function setStatus(message)
    state.statusSerial = state.statusSerial + 1
    status.Text = message
end

local developerNameplate=createDeveloperNameplate({
    Instance=Instance, UDim2=UDim2, Color3=Color3, Enum=Enum,
    TweenService=game:GetService("TweenService"), RunService=RunService,
})
developerNameplate:SetColor(settings.developerColor)
developerNameplate:SetShineDirection(settings.developerShineDirection)
developerNameplate:SetHeight(settings.developerHeight)
developerNameplate:SetSize(settings.developerSize)
developerNameplate:SetMode(settings.developerMode)
developerNameplate:SetRole(settings.developerRole)
developerNameplate:SetRoleShineColor("owner",settings.developerOwnerShine)
developerNameplate:SetRoleShineColor("admin",settings.developerAdminShine)
developerNameplate:SetRoleShineColor("developer",settings.developerDeveloperShine)
developerNameplate:SetRoleShineColor("creator",settings.developerCreatorShine)
for _,role in ipairs({"owner","admin","developer","creator"}) do
    developerNameplate:SetRoleColor(role,settings.developerRoleColors[role])
end
developerNameplate:SetCloneStyle("follow","follow")
for index=1,2 do
    developerNameplate:SetCompanionStyle(index,settings.companionTitles[index])
end
developerNameplate:SetEnabled(settings.developer)
local appliedDisplayName=localPlayer.DisplayName
state.GetDisplayName=function()return state.originalAppearance and appliedDisplayName or localPlayer.DisplayName end
developerNameplate:SetDisplayText(appliedDisplayName)
local hiddenNameHumanoids={}
local function restoreDefaultNames()
    for humanoid,displayType in pairs(hiddenNameHumanoids) do
        if humanoid.Parent then humanoid.DisplayDistanceType=displayType end
        hiddenNameHumanoids[humanoid]=nil
    end
end
local function hideDefaultName(model)
    local humanoid=model and model:FindFirstChildOfClass("Humanoid")
    if humanoid and hiddenNameHumanoids[humanoid]==nil then
        hiddenNameHumanoids[humanoid]=humanoid.DisplayDistanceType
        humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
    end
end
local function refreshDeveloperReal()
    local camera=game:GetService("Workspace").CurrentCamera
    local display=camera and camera:FindFirstChild("BloxCatalogVisualBodyDisplay")
    local character=localPlayer.Character
    local visual=display and display:IsA("Model") and display:FindFirstChild("Head")
        and display or nil
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local shownName=state.originalAppearance and appliedDisplayName
        or humanoid and humanoid.DisplayName ~= "" and humanoid.DisplayName
        or localPlayer.DisplayName
    developerNameplate:SetDisplayText(shownName)
    if character then developerNameplate:Attach(character,"real",visual,shownName)
    else developerNameplate:Detach("real") end
    restoreDefaultNames()
    if settings.developer then
        hideDefaultName(character)
        hideDefaultName(visual)
    end
end
state.SetDeveloperCloneModel=function(model, shownName)
    if model then developerNameplate:Attach(model,"clone",nil,shownName)
    else developerNameplate:Detach("clone") end
end
state.SetDeveloperCloneStyle=function(mode,role)
    settings.cloneTitleMode=mode
    settings.cloneRole=role
    developerNameplate:SetCloneStyle(mode,role)
    persistSettings()
end
state.GetDeveloperCloneStyle=function()
    return settings.cloneTitleMode,settings.cloneRole
end
state.SetDeveloperCompanionModel=function(index,model,shownName)
    local key="friend"..tostring(index)
    if model then developerNameplate:Attach(model,key,nil,shownName)
    else developerNameplate:Detach(key) end
end
state.GetDeveloperCompanionStyle=function(index)
    return settings.companionTitles[index]
end
state.SetDeveloperCompanionStyle=function(index,style)
    if index~=1 and index~=2 then return end
    developerNameplate:SetCompanionStyle(index,style)
    settings.companionTitles[index]=style
    persistSettings()
end
state.GetCompanionPreferences=function(index)
    if index~=1 and index~=2 then return "","default" end
    return settings.companionUsernames[index],settings.companionPacks[index]
end
state.SetCompanionUsername=function(index,raw)
    if (index~=1 and index~=2) or type(raw)~="string" then return false end
    local name=raw:match("^%s*(.-)%s*$"):gsub("^@","")
    if name~="" and (#name<3 or #name>20 or not name:match("^[%w_]+$")) then
        return false
    end
    if settings.companionUsernames[index]~=name then
        settings.companionUsernames[index]=name
        persistSettings()
    end
    return true
end
state.SetCompanionPack=function(index,pack)
    if (index~=1 and index~=2)
        or (pack~="default" and pack~="community" and pack~="aura") then
        return false
    end
    if settings.companionPacks[index]~=pack then
        settings.companionPacks[index]=pack
        persistSettings()
    end
    return true
end
local function watchRealDisplayName(character)
    local humanoid=character and (character:FindFirstChildOfClass("Humanoid")
        or character:WaitForChild("Humanoid",5))
    if not humanoid then return end
    on(humanoid:GetPropertyChangedSignal("DisplayName"),function()
        if state.alive and localPlayer.Character==character
            and not state.originalAppearance then refreshDeveloperReal() end
    end)
end
if localPlayer.Character then task.spawn(watchRealDisplayName,localPlayer.Character) end
on(localPlayer:GetPropertyChangedSignal("DisplayName"),function()
    if not state.originalAppearance then
        appliedDisplayName=localPlayer.DisplayName
        refreshDeveloperReal()
    end
end)
local developerColorStrokes={}
local developerColorLabels={blue="XANH SÁNG",sky="XANH TRỜI",navy="XANH DƯƠNG ĐẬM",red="ĐỎ",yellow="VÀNG"}
for key,button in pairs(developerColors) do
    local stroke=Instance.new("UIStroke")
    stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    stroke.Color=Color3.fromRGB(255,255,255)
    stroke.Parent=button
    developerColorStrokes[key]=stroke
end
local function paintDeveloperControls()
    local names={developer="Developer",creator="Creator",owner="Owner",admin="Admin",
        display="Tên hiển thị"}
    developerToggle.Text=(names[settings.developerMode] or "Danh hiệu")
        ..(settings.developer and ": BẬT" or ": TẮT")
    developerToggle.BackgroundColor3=settings.developer
        and Color3.fromRGB(57,161,112) or Color3.fromRGB(69,58,94)
    for key,button in pairs(titleModeButtons) do
        button.BackgroundColor3=settings.developerMode==key and theme.purple or theme.card
    end
    for key,button in pairs(roleButtons) do
        button.BackgroundColor3=settings.developerRole==key and theme.purple or theme.card
    end
    for role,group in pairs(roleShineButtons) do
        local selected=role=="owner" and settings.developerOwnerShine
            or role=="admin" and settings.developerAdminShine
            or role=="creator" and settings.developerCreatorShine
            or settings.developerDeveloperShine
        for key,button in pairs(group) do
            button.BackgroundColor3=selected==key and theme.purple or theme.card
        end
    end
    local activeRole=settings.developerMode=="display" and settings.developerRole~="off"
        and settings.developerRole or nil
    developerColorCaption.Text=activeRole and "MÀU VAI TRÒ "..activeRole:upper()
        or "MÀU DANH HIỆU"
    local activeColor=activeRole and settings.developerRoleColors[activeRole]
        or settings.developerColor
    for key,button in pairs(developerColors) do
        local selected=activeColor==key
        button.Text=(selected and "✓ " or "")..developerColorLabels[key]
        local stroke=developerColorStrokes[key]
        stroke.Thickness=selected and 2 or 1
        stroke.Transparency=selected and 0 or .72
    end
    shineRightButton.BackgroundColor3=settings.developerShineDirection=="right"
        and theme.purple or theme.card
    shineLeftButton.BackgroundColor3=settings.developerShineDirection=="left"
        and theme.purple or theme.card
    heightValue.Text=string.format("+%.2f studs",settings.developerHeight)
    heightDownButton.BackgroundColor3=settings.developerHeight<=0 and theme.card or theme.purple
    heightUpButton.BackgroundColor3=settings.developerHeight>=3 and theme.card or theme.purple
    sizeValue.Text=string.format("%d%%",math.floor(settings.developerSize*100+0.5))
    sizeDownButton.BackgroundColor3=settings.developerSize<=0.7 and theme.card or theme.purple
    sizeUpButton.BackgroundColor3=settings.developerSize>=1.6 and theme.card or theme.purple
end
on(developerToggle.MouseButton1Click,function()
    settings.developer=not settings.developer
    developerNameplate:SetEnabled(settings.developer)
    refreshDeveloperReal()
    paintDeveloperControls(); persistSettings()
    setStatus(settings.developer and "Đã bật danh hiệu cục bộ" or "Đã tắt danh hiệu")
end)
for key,button in pairs(titleModeButtons) do
    on(button.MouseButton1Click,function()
        settings.developerMode=key
        developerNameplate:SetMode(key)
        refreshDeveloperReal()
        paintDeveloperControls(); persistSettings()
        setStatus(key=="display" and "Đang hiện Display Name cục bộ"
            or "Đã chọn danh hiệu "..key:upper())
    end)
end
for key,button in pairs(roleButtons) do
    on(button.MouseButton1Click,function()
        settings.developerRole=key
        developerNameplate:SetRole(key)
        paintDeveloperControls(); persistSettings()
        setStatus(key=="off" and "Đã tắt nhãn vai trò" or "Đã chọn nhãn "..key:upper().." trên tên hiển thị")
    end)
end
for role,group in pairs(roleShineButtons) do
    for key,button in pairs(group) do
        on(button.MouseButton1Click,function()
            if role=="owner" then settings.developerOwnerShine=key
            elseif role=="admin" then settings.developerAdminShine=key
            elseif role=="creator" then settings.developerCreatorShine=key
            else settings.developerDeveloperShine=key end
            developerNameplate:SetRoleShineColor(role,key)
            paintDeveloperControls(); persistSettings()
            setStatus("Đã chọn vệt sáng "..role:upper().." màu "..key)
        end)
    end
end
for key,button in pairs(developerColors) do
    on(button.MouseButton1Click,function()
        local activeRole=settings.developerMode=="display" and settings.developerRole~="off"
            and settings.developerRole or nil
        if activeRole then
            settings.developerRoleColors[activeRole]=key
            developerNameplate:SetRoleColor(activeRole,key)
        else
            settings.developerColor=key
            developerNameplate:SetColor(key)
        end
        paintDeveloperControls(); persistSettings()
        setStatus("Đã chọn màu "..(activeRole and activeRole:upper() or "danh hiệu")
            ..": "..developerColorLabels[key])
    end)
end
local autoExecuteUrl="https://raw.githubusercontent.com/minztung24-pixel/catalog/main/potassium_autoexec.luau"
local function paintAutoExecute()
    autoExecuteButton.Text="   Auto Execute  •  "..(settings.autoExecute and "BẬT" or "TẮT")
    autoExecuteButton.BackgroundColor3=settings.autoExecute
        and Color3.fromRGB(57,161,112) or theme.card
end
paintAutoExecute()
on(autoExecuteButton.MouseButton1Click,function()
    if not settingsPersistent then
        setStatus("Auto Execute cần Potassium lưu cài đặt vào file.")
        return
    end
    local enabled=not settings.autoExecute
    settings.autoExecute=enabled
    local saved=saveSettings()
    badge.Text=saved and "SAVE" or "RAM"
    if not saved then
        settings.autoExecute=not enabled
        saveSettings()
        setStatus("Không lưu được Auto Execute; đã giữ cài đặt cũ.")
        return
    end
    paintAutoExecute()
    setStatus(enabled and "Đã bật. Mỗi máy cần cài file Potassium autoexec một lần."
        or "Đã tắt Auto Execute cho game này.")
end)
on(autoExecuteLinkButton.MouseButton1Click,function()
    if type(setclipboard)=="function" then
        local ok=pcall(setclipboard,autoExecuteUrl)
        setStatus(ok and "Đã sao chép link file autoexec; đặt file vào Potassium/autoexec."
            or "Không sao chép được link file autoexec.")
    else
        setStatus("Mở GitHub và tải potassium_autoexec.luau vào Potassium/autoexec.")
    end
end)
on(shineRightButton.MouseButton1Click,function()
    settings.developerShineDirection="right"
    developerNameplate:SetShineDirection("right")
    paintDeveloperControls(); persistSettings()
end)
on(shineLeftButton.MouseButton1Click,function()
    settings.developerShineDirection="left"
    developerNameplate:SetShineDirection("left")
    paintDeveloperControls(); persistSettings()
end)
local function changeDeveloperHeight(delta)
    settings.developerHeight=math.clamp(math.floor((settings.developerHeight+delta)*4+0.5)/4,0,3)
    developerNameplate:SetHeight(settings.developerHeight)
    paintDeveloperControls(); persistSettings()
    setStatus(string.format("Độ cao danh hiệu: +%.2f studs",settings.developerHeight))
end
on(heightDownButton.MouseButton1Click,function() changeDeveloperHeight(-0.25) end)
on(heightUpButton.MouseButton1Click,function() changeDeveloperHeight(0.25) end)
local function changeDeveloperSize(delta)
    settings.developerSize=math.clamp(math.floor((settings.developerSize+delta)*10+0.5)/10,0.7,1.6)
    developerNameplate:SetSize(settings.developerSize)
    paintDeveloperControls(); persistSettings()
    setStatus(string.format("Cỡ chữ danh hiệu: %d%%",math.floor(settings.developerSize*100+0.5)))
end
on(sizeDownButton.MouseButton1Click,function() changeDeveloperSize(-0.1) end)
on(sizeUpButton.MouseButton1Click,function() changeDeveloperSize(0.1) end)
paintDeveloperControls()
refreshDeveloperReal()

local function paintToggle()
    hideToggle.Text = state.hideRoom and "BẬT" or "TẮT"
    hideToggle.BackgroundColor3 = state.hideRoom and Color3.fromRGB(57, 161, 112) or Color3.fromRGB(71, 66, 88)
end

local dragging, dragStart, panelStart
on(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        panelStart = panel.Position
    end
end)
on(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
on(UserInputService.InputChanged, function(input)
    if dragging and dragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X, panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
    end
end)
on(collapseButton.MouseButton1Click, function()
    body.Visible = not body.Visible
    panel.Size = UDim2.fromOffset(360, body.Visible and 548 or 44)
    collapseButton.Text = body.Visible and "-" or "+"
    settings.collapsed=not body.Visible; persistSettings()
end)
if ownUI and settings.collapsed then
    body.Visible=false
    panel.Size=UDim2.fromOffset(360,44)
    collapseButton.Text="+"
end
local giftMask=GiftMask.new(playerGui)
giftMask:setHidden(state.hideRoom)
local function setRealListVisible(visible) giftMask:setHidden(not visible)end
local function createV8Additions(api)
    local extras = {generation = 0, enabled = false, pending = nil, bank = nil, activePack = nil}
    local packs = {
        community = {name="Community", assets={idle=126354114956642, walk=106810508343012,
            run=124765145869332, jump=115715495289805, fall=93993406355955,
            climb=123695349157584, swim=106537993816942}},
        aura = {name="Aura", assets={idle=73137983344853, walk=75183215343859,
            run=123973978164540, jump=129527230938281, fall=99457463463495,
            climb=140398319728398, swim=119007025452432}},
    }
    local poses = {"idle", "walk", "run", "jump", "fall", "climb", "swim"}
    local cache = {}
    packs.custom={name="Bundle tùy chỉnh"}
    local function destroy(item)
        if item then pcall(function() item:Destroy() end) end
    end
    function extras:ApplyFace(snapshot, sourceHead, head, description)
        if not sourceHead or not head then error("Không tải được đầu của avatar") end
        local folder = api.Instance.new("Folder")
        folder.Name = "BloxCatalogVisualFace"
        snapshot.added[#snapshot.added + 1] = folder
        local visual = sourceHead:Clone()
        if description then
            if description.HeadColor then visual.Color = description.HeadColor end
            if (description.Head or 0) == 0 and (description.Face or 0) == 0 then
                local face = visual:FindFirstChild("face") or visual:FindFirstChild("Face")
                if not face then face = api.Instance.new("Decal"); face.Name = "face"; face.Parent = visual end
                face.Texture = "rbxasset://textures/face.png"
            end
        end
        visual.Name = "VisualHead"
        visual.Parent = folder
        for _, item in ipairs(visual:GetDescendants()) do
            if item:IsA("JointInstance") or item:IsA("Constraint")
                or item:IsA("WeldConstraint") or item:IsA("BaseScript")
                or item:IsA("ModuleScript") or item:IsA("BasePart") then
                item:Destroy()
            end
        end
        visual.Anchored = false
        visual.CanCollide = false
        visual.CanTouch = false
        visual.CanQuery = false
        visual.Massless = true
        visual.LocalTransparencyModifier = 0
        visual.CFrame = head.CFrame
        local weld = api.Instance.new("Weld")
        weld.Name = "BloxCatalogVisualFaceWeld"
        weld.Part0, weld.Part1 = visual, head
        weld.C0, weld.C1 = api.CFrame.new(), api.CFrame.new()
        weld.Parent = visual
        snapshot.faceOriginal = {head = head, transparency = head.Transparency}
        folder.Parent = snapshot.character
        head.Transparency = 1
    end

    function extras:RestoreFace(snapshot)
        local saved = snapshot and snapshot.faceOriginal
        if saved then
            pcall(function() saved.head.Transparency = saved.transparency end)
            snapshot.faceOriginal = nil
        end
    end

    local function release(bank)
        if not bank or bank.closed then return end
        bank.closed = true
        for _, connection in ipairs(bank.connections) do connection:Disconnect() end
        for _, entry in ipairs(bank.resources) do
            pcall(function() entry.track:Stop(0.15) end)
        end
        api.task.spawn(function()
            api.task.wait(0.2)
            for _, entry in ipairs(bank.resources) do
                destroy(entry.track)
                destroy(entry.animation)
            end
        end)
    end

    function extras:Disable()
        self.generation = self.generation + 1
        self.enabled = false
        self.activePack = nil
        release(self.pending)
        release(self.bank)
        self.pending, self.bank = nil, nil
        api.onToggle(false, false)
    end

    local function resolvePack(packKey)
        if cache[packKey] then return cache[packKey] end
        local clips
        if packKey=="custom"then clips=MotionPacks.bundle(extras.customBundle,resolveCatalogMotionPack)
        else clips=resolveCatalogMotionPack(packs[packKey].assets,poses)end
        cache[packKey] = clips
        return clips
    end

    function extras:EnableBundle(raw)
        assert(type(raw)=="string"and raw:match("^%d+$")and #raw<=16 and tonumber(raw)>0 and tonumber(raw)<=9007199254740991,"ID bundle không hợp lệ")
        self:Disable();self.customBundle=raw;cache.custom=nil;self:Enable("custom")
    end
    function extras:Enable(packKey)
        packKey = packKey or "community"
        local pack = packs[packKey]
        if not pack then api.onStatus("Gói animation không tồn tại"); return end
        if self.pending and self.pending.packKey == packKey then return end
        if self.enabled and self.activePack == packKey and not self.pending then return end
        release(self.pending)
        self.pending = nil
        local character = api.player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            api.onStatus("Chờ nhân vật xuất hiện")
            return
        end
        if humanoid.RigType ~= api.Enum.HumanoidRigType.R15 then
            api.onStatus("adidas cần R15; rig game hiện là R6")
            return
        end
        if api.canAnimate and not api.canAnimate() then
            api.onStatus("adidas cần bộ thân R15; đang hiển thị R6")
            return
        end
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if not animator then api.onStatus("Chưa có Animator của game"); return end
        self.generation = self.generation + 1
        local token = self.generation
        local bank: any = {packKey=packKey, tracks = {}, resources = {}, connections = {}, currentPose = nil}
        self.pending = bank
        api.onToggle(self.enabled, true, self.activePack, packKey)
        api.onStatus("Đang tải adidas " .. pack.name .. "...")
        local function valid()
            return api.isActive() and not bank.closed
                and (self.bank == bank or self.pending == bank and self.generation == token)
                and api.player.Character == character and humanoid.Parent == character
                and humanoid.Health > 0 and animator.Parent == humanoid
        end
        api.task.spawn(function()
            local ok, problem = pcall(function()
                local resolved = resolvePack(packKey)
                for _, pose in ipairs(poses) do
                    if not valid() then return end
                    local animation = api.Instance.new("Animation")
                    animation.AnimationId = resolved[pose]
                    local loaded, track = pcall(function() return animator:LoadAnimation(animation) end)
                    if not loaded then destroy(animation); error(track) end
                    if not valid() then destroy(track); destroy(animation); return end
                    bank.resources[#bank.resources + 1] = {track = track, animation = animation}
                    bank.tracks[pose] = track
                    track.Priority = pose == "idle" and api.Enum.AnimationPriority.Idle
                        or api.Enum.AnimationPriority.Movement
                    track.Looped = pose ~= "jump"
                end
                local deadline = api.clock() + 5
                while valid() do
                    local count = 0
                    for _, pose in ipairs(poses) do
                        if bank.tracks[pose].Length > 0 then count = count + 1 end
                    end
                    if count == #poses then return end
                    if api.clock() >= deadline then error("adidas chỉ tải được " .. count .. "/7") end
                    api.task.wait(0.05)
                end
            end)
            if not valid() then release(bank); return end
            if not ok then
                release(bank)
                if self.pending == bank then self.pending = nil end
                api.onToggle(self.enabled, false, self.activePack)
                api.onStatus("Không tải được " .. pack.name .. ": " .. tostring(problem):gsub("^.-:%d+:%s*", ""):sub(1,65))
                return
            end
            local function update()
                if not valid() then self:Disable(); return end
                local pose, speed
                local cloneMotion = api.getCloneMotion and api.getCloneMotion()
                local mode = humanoid:GetState().Name
                if cloneMotion then
                    -- The real Humanoid is intentionally stationary while the
                    -- local copy moves. Drive the selected pack with the copy's
                    -- motion so its visual pose does not remain on idle.
                    if not cloneMotion.grounded then
                        pose = cloneMotion.airState == "jump" and "jump" or "fall"
                    elseif (cloneMotion.speed or 0) > 0.5
                        and (cloneMotion.amount or 0) > 0.025 then
                        local horizontal = cloneMotion.speed
                        pose = horizontal >= 12 and "run" or "walk"
                        speed = math.clamp(horizontal / (pose == "run" and 16 or 8), 0.1, 3)
                    else
                        pose = "idle"
                    end
                elseif mode == "Jumping" then pose = "jump"
                elseif mode == "Freefall" then
                    pose = bank.jumpUntil and api.clock() < bank.jumpUntil and "jump" or "fall"
                elseif mode == "Climbing" then
                    pose = "climb"
                    local root = character:FindFirstChild("HumanoidRootPart")
                    speed = root and root.AssemblyLinearVelocity.Y / 5 or 1
                elseif mode == "Swimming" then
                    pose = "swim"
                    speed = humanoid.MoveDirection.Magnitude > 0.05 and 1 or 0
                elseif mode == "Running" or mode == "RunningNoPhysics"
                    or mode == "Landed" then
                    if humanoid.MoveDirection.Magnitude <= 0.05 then pose = "idle"
                    else
                        local root = character:FindFirstChild("HumanoidRootPart")
                        local v = root and root.AssemblyLinearVelocity
                        local horizontal = v and math.sqrt(v.X*v.X + v.Z*v.Z) or humanoid.WalkSpeed
                        pose = horizontal >= 12 and "run" or "walk"
                        speed = math.clamp(horizontal / (pose == "run" and 16 or 8), 0.1, 3)
                    end
                end
                if pose ~= bank.currentPose then
                    local old = bank.currentPose and bank.tracks[bank.currentPose]
                    if old then old:Stop(0.15) end
                    bank.currentPose = pose
                    if pose then bank.tracks[pose]:Play(0.15, 1, speed or 1) end
                elseif pose and bank.tracks[pose].Looped and not bank.tracks[pose].IsPlaying then
                    bank.tracks[pose]:Play(0.15, 1, speed or 1)
                end
                if pose and speed and (bank.speedTrack ~= bank.tracks[pose]
                    or not bank.lastSpeed or math.abs(speed-bank.lastSpeed) >= .01) then
                    bank.tracks[pose]:AdjustSpeed(speed)
                    bank.speedTrack, bank.lastSpeed = bank.tracks[pose], speed
                end
            end
            local previous = self.bank
            bank.jumpUntil = previous and previous.jumpUntil
            self.pending, self.bank, self.enabled, self.activePack = nil, bank, true, packKey
            bank.connections[#bank.connections + 1] = humanoid.StateChanged:Connect(function(_, nextState)
                if nextState.Name == "Jumping" then
                    bank.jumpUntil = api.clock() + 0.3
                    local old = bank.currentPose and bank.tracks[bank.currentPose]
                    if old then old:Stop(0.05) end
                    bank.currentPose = nil
                    bank.tracks.jump:Play(0.1, 1, 1)
                    bank.currentPose = "jump"
                elseif nextState.Name == "Landed" or nextState.Name == "Running"
                    or nextState.Name == "Swimming" or nextState.Name == "Climbing" then
                    bank.jumpUntil = nil
                end
            end)
            bank.connections[#bank.connections + 1] = api.RunService.Heartbeat:Connect(function()
                local updated, err = pcall(update)
                if not updated then self:Disable(); api.onStatus("adidas lỗi: " .. tostring(err):sub(1, 65)) end
            end)
            update()
            if not valid() then release(previous); return end
            if previous and previous.currentPose == bank.currentPose and bank.currentPose then
                local oldTrack, newTrack = previous.tracks[bank.currentPose], bank.tracks[bank.currentPose]
                local phase = oldTrack.Length > 0 and (oldTrack.TimePosition or 0) / oldTrack.Length or 0
                newTrack.TimePosition = math.clamp(phase * newTrack.Length,0,math.max(0,newTrack.Length-.01))
            end
            release(previous)
            api.onToggle(true, false, packKey)
            api.onStatus("adidas " .. pack.name .. " / 7/7")
        end)
    end
    return extras
end
local function createR6Locomotion(api, model, humanoid, character, isCurrent)
    local driver: any = {closed = false, ready = false, resources = {}, tracks = {}}
    local ids = {idle = 180435571, walk = 180426354, jump = 125750702,
        fall = 180436148, climb = 180436334}
    local controller = api.Instance.new("AnimationController")
    controller.Name = "R6VisualLocomotion"
    controller.Parent = model
    local animator = api.Instance.new("Animator")
    animator.Parent = controller
    local function current()
        return not driver.closed and isCurrent() and humanoid.Parent == character
            and humanoid.Health > 0 and model.Parent ~= nil
    end
    local function stopPose(fade)
        if driver.active then driver.active:Stop(fade == nil and 0.15 or fade) end
        driver.active, driver.pose = nil, nil
    end
    function driver:Destroy()
        if self.closed then return end
        self.closed = true
        if self.jumpConnection then self.jumpConnection:Disconnect() end
        for _, entry in ipairs(self.resources) do
            pcall(function() entry.track:Stop(0); entry.track:Destroy() end)
            entry.animation:Destroy()
        end
        controller:Destroy()
    end
    driver.jumpConnection = humanoid.StateChanged:Connect(function(_, nextState)
        if nextState.Name == "Jumping" then driver.jumpUntil = api.clock() + .3
        elseif nextState.Name == "Landed" then driver.jumpUntil = nil end
    end)
    api.task.spawn(function()
        local ok, problem = pcall(function()
            for pose, id in pairs(ids) do
                if not current() then return end
                local animation = api.Instance.new("Animation")
                animation.AnimationId = "rbxassetid://" .. id
                local loaded, track = pcall(function() return animator:LoadAnimation(animation) end)
                if not loaded then animation:Destroy(); error(track) end
                if not current() then track:Destroy(); animation:Destroy(); return end
                driver.resources[#driver.resources+1] = {track=track, animation=animation}
                driver.tracks[pose] = track
                track.Looped = pose ~= "jump"
                track.Priority = pose == "idle" and api.Enum.AnimationPriority.Idle or api.Enum.AnimationPriority.Movement
            end
            local deadline = api.clock() + 5
            while current() do
                local ready = true
                for _, track in pairs(driver.tracks) do if track.Length <= 0 then ready = false end end
                if ready then driver.ready = true; return end
                if api.clock() >= deadline then error("Chưa tải đủ clip chuyển động R6") end
                api.task.wait(.05)
            end
        end)
        if not ok and current() then
            driver:Destroy()
            if api.onStatus then api.onStatus(tostring(problem):sub(1,90)) end
        end
    end)
    function driver:Step()
        if not current() or not self.ready then return false end
        if api.getCloneMotion and api.getCloneMotion() then stopPose(0); return false end
        if api.isAdidasActive() then stopPose(); return false end
        local state = humanoid:GetState().Name
        local root = character:FindFirstChild("HumanoidRootPart")
        local v = root and root.AssemblyLinearVelocity
        local speed = v and math.sqrt(v.X*v.X + v.Z*v.Z) or 0
        if speed < .1 then speed = humanoid.MoveDirection.Magnitude * humanoid.WalkSpeed end
        local pose, rate = "idle", 1
        if state == "Jumping" or state == "Freefall" and self.jumpUntil and api.clock() < self.jumpUntil then pose = "jump"
        elseif state == "Freefall" then pose = "fall"
        elseif state == "Climbing" then pose = "climb"; rate = v and v.Y / 12 or 1
        elseif state == "Swimming" then pose = speed > .1 and "walk" or "idle"; rate = math.max(.1,speed/14.5)
        elseif state == "Running" or state == "RunningNoPhysics" or state == "Landed" then
            if speed > .5 then pose = "walk"; rate = math.clamp(speed/14.5,.1,3) end
        elseif state ~= "Seated" then stopPose(); return false end
        local track = self.tracks[pose]
        if self.active ~= track then
            stopPose(); self.active, self.pose = track, pose
            track:Play(.15,1,rate)
        elseif track.Looped and not track.IsPlaying then track:Play(.15,1,rate) end
        if self.speedTrack ~= track or not self.lastSpeed or math.abs(rate-self.lastSpeed) >= .01 then
            track:AdjustSpeed(rate)
            self.speedTrack, self.lastSpeed = track, rate
        end
        return true
    end
    return driver
end
-- Use the displayed avatar's own walk/run clips when available. The Animator
-- lives only on a local visual model, never on the physical player character.
local function animationAssetId(value)
    local id = tostring(value or ""):match("%d+")
    return id and tonumber(id) and tonumber(id) > 0 and id or nil
end

local function resolveCloneClips(source, description, rig)
    local defaults = rig == "R6" and {walk = "180426354", run = "180426354",
        jump = "125750702", fall = "180436148"}
        or {walk = "507777826", run = "507767714",
            jump = "507765000", fall = "507767968"}
    local animate = source and source:FindFirstChild("Animate")
    local function fromAnimate(pose)
        local group = animate and animate:FindFirstChild(pose)
        local clip = group and group:FindFirstChildWhichIsA("Animation", true)
        return clip and animationAssetId(clip.AnimationId)
    end
    local walk = fromAnimate("walk")
        or rig == "R15" and animationAssetId(description and description.WalkAnimation)
        or defaults.walk
    local run = fromAnimate("run")
        or rig == "R15" and animationAssetId(description and description.RunAnimation)
        or defaults.run
    local jump = fromAnimate("jump")
        or rig == "R15" and animationAssetId(description and description.JumpAnimation)
        or defaults.jump
    local fall = fromAnimate("fall")
        or rig == "R15" and animationAssetId(description and description.FallAnimation)
        or defaults.fall
    return {walk = walk, run = run, fallbackWalk = defaults.walk,
        fallbackRun = defaults.run, jump = jump, fall = fall,
        fallbackJump = defaults.jump, fallbackFall = defaults.fall, rig = rig,
        blox = game.GameId==994732206 and animate~=nil}
end

local function createCloneClipDriver(api, model, ids, isCurrent)
    local driver = {closed = false, ready = false, tracks = {}, resources = {}}
    local controller = model:FindFirstChildOfClass("Humanoid")
        or model:FindFirstChildOfClass("AnimationController")
    local ownsController = not controller
    if not controller then
        controller = api.Instance.new("AnimationController")
        controller.Name = "LocalCloneLocomotion"
        controller.Parent = model
    end
    local animator = controller:FindFirstChildOfClass("Animator")
    local ownsAnimator = not animator
    if not animator then
        animator = api.Instance.new("Animator")
        animator.Parent = controller
    end
    local function current()
        return not driver.closed and isCurrent() and model:IsDescendantOf(api.Workspace)
    end
    local function stopPose(fade)
        if driver.active then driver.active:Stop(fade or 0) end
        driver.active, driver.pose = nil, nil
    end
    function driver:Destroy()
        if self.closed then return end
        self.closed = true
        stopPose()
        for _, resource in ipairs(self.resources) do
            pcall(function() resource.track:Stop(0); resource.track:Destroy() end)
            resource.animation:Destroy()
        end
        if ownsController then controller:Destroy()
        elseif ownsAnimator then animator:Destroy() end
    end
    local function loadClip(primary, fallback, pose)
        local candidates = {primary}
        if fallback ~= primary then candidates[#candidates + 1] = fallback end
        for _, id in ipairs(candidates) do
            if not current() then return nil end
            local animation = api.Instance.new("Animation")
            animation.AnimationId = "rbxassetid://" .. id
            local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
            if ok and track then
                local deadline = api.clock() + 3
                while current() and track.Length <= 0 and api.clock() < deadline do
                    api.task.wait(0.05)
                end
                if current() and track.Length > 0 then
                    track.Looped = pose ~= "jump"
                    track.Priority = api.Enum.AnimationPriority.Movement
                    driver.resources[#driver.resources + 1] = {track = track, animation = animation}
                    return track
                end
                pcall(function() track:Destroy() end)
            end
            animation:Destroy()
        end
        return nil
    end
    api.task.spawn(function()
        local walk = loadClip(ids.walk, ids.fallbackWalk, "walk")
        if not current() then return end
        driver.tracks.walk = walk
        if walk then
            driver.tracks.run = ids.run == ids.walk and walk
                or loadClip(ids.run, ids.fallbackRun, "run") or walk
            driver.ready = current()
            if current() then driver.tracks.jump = loadClip(ids.jump, ids.fallbackJump, "jump") end
            if current() then driver.tracks.fall = loadClip(ids.fall, ids.fallbackFall, "fall") end
        end
    end)
    function driver:Step(motion)
        if not current() or not self.ready or not motion then return false end
        local speed = tonumber(motion.speed) or 0
        if motion.grounded and ((motion.amount or 0) < 0.025 or speed < 0.5) then
            stopPose()
            return false
        end
        local pose = not motion.grounded and (motion.airState == "jump" and "jump" or "fall")
            or (motion.running==true or motion.running==nil and speed>=12) and "run" or "walk"
        local track = self.tracks[pose]
        if not track then stopPose(); return false end
        local nominal = ids.blox and (pose=="run"and 26 or 18)or ids.rig == "R6" and 14.5
            or self.tracks.run == self.tracks.walk and 16
            or pose == "run" and 16 or 8
        local rate = (pose == "jump" or pose == "fall") and 1
            or math.clamp(speed / nominal, 0.1, 3.5)
        if self.active ~= track then
            stopPose(0.14)
            self.active, self.pose = track, pose
            track:Play(0.14, 1, rate)
        elseif pose ~= "jump" and not track.IsPlaying then
            track:Play(0.14, 1, rate)
        end
        if self.speedTrack ~= track or not self.lastSpeed
            or math.abs(rate - self.lastSpeed) >= 0.02 then
            track:AdjustSpeed(rate)
            self.speedTrack, self.lastSpeed = track, rate
        end
        return track.IsPlaying or pose == "jump" and self.active == track
    end
    return driver
end
-- Animate only the local display body. The physical character keeps its normal
-- position and Humanoid state while the controlled copy supplies a gait clock.
local function cloneDisplayGait(name, motion, CFrame)
    if not motion then
        return CFrame.new()
    end
    if not motion.grounded then
        if name == "LeftUpperLeg" or name == "Left Leg" then
            return CFrame.Angles(-0.27, 0, 0)
        elseif name == "RightUpperLeg" or name == "Right Leg" then
            return CFrame.Angles(0.15, 0, 0)
        elseif name == "LeftUpperArm" or name == "Left Arm" then
            return motion.holdingLimb == "LeftArm" and CFrame.new() or CFrame.Angles(-0.18, 0, 0)
        elseif name == "RightUpperArm" or name == "Right Arm" then
            return motion.holdingLimb == "RightArm" and CFrame.new() or CFrame.Angles(-0.18, 0, 0)
        end
        return CFrame.new()
    end
    if (motion.amount or 0) < 0.025 then return CFrame.new() end
    local amount = math.clamp(motion.amount, 0, 1)
    local stride = math.sin(motion.phase or 0) * amount
    local bend = math.max(0, math.cos(motion.phase or 0)) * amount
    if name == "LeftUpperLeg" or name == "Left Leg" then
        return CFrame.Angles(stride * 0.42, 0, 0)
    elseif name == "RightUpperLeg" or name == "Right Leg" then
        return CFrame.Angles(-stride * 0.42, 0, 0)
    elseif name == "LeftLowerLeg" then
        return CFrame.Angles(bend * 0.28, 0, 0)
    elseif name == "RightLowerLeg" then
        return CFrame.Angles(math.max(0, -math.cos(motion.phase or 0)) * amount * 0.28, 0, 0)
    elseif name == "LeftUpperArm" or name == "Left Arm" then
        if motion.holdingLimb == "LeftArm" then return CFrame.new() end
        return CFrame.Angles(-stride * 0.28, 0, 0)
    elseif name == "RightUpperArm" or name == "Right Arm" then
        if motion.holdingLimb == "RightArm" then return CFrame.new() end
        return CFrame.Angles(stride * 0.28, 0, 0)
    end
    return CFrame.new()
end

local function createV8BodyDisplay(api)
    local display = {}
    local groups = {Head = "Head", Torso = "Torso", UpperTorso = "Torso", LowerTorso = "Torso",
        ["Left Arm"] = "LeftArm", ["Right Arm"] = "RightArm", ["Left Leg"] = "LeftLeg", ["Right Leg"] = "RightLeg",
        LeftUpperArm = "LeftArm", LeftLowerArm = "LeftArm", LeftHand = "LeftArm",
        RightUpperArm = "RightArm", RightLowerArm = "RightArm", RightHand = "RightArm",
        LeftUpperLeg = "LeftLeg", LeftLowerLeg = "LeftLeg", LeftFoot = "LeftLeg",
        RightUpperLeg = "RightLeg", RightLowerLeg = "RightLeg", RightFoot = "RightLeg"}
    local counterparts = {Torso = "LowerTorso", LowerTorso = "Torso", UpperTorso = "Torso",
        ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm",
        ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg",
        LeftUpperArm = "Left Arm", RightUpperArm = "Right Arm",
        LeftUpperLeg = "Left Leg", RightUpperLeg = "Right Leg"}
    local r6PoseParts = {Torso = "UpperTorso", Head = "Head",
        ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm",
        ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg"}
    local r15PoseParts = {LowerTorso = "Torso", Head = "Head",
        LeftUpperArm = "Left Arm", RightUpperArm = "Right Arm",
        LeftUpperLeg = "Left Leg", RightUpperLeg = "Right Leg"}

    function display:CanUse(description)
        for _, key in ipairs({"Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}) do
            if (description[key] or 0) <= 0 then return false end
        end
        if (description.Shirt or 0) > 0 or (description.GraphicTShirt or 0) > 0 then return false end
        if (description.Pants or 0) > 0 and (description.Head or 0) == 0 then return false end
        return true
    end

    local function convertR6(model)
        local names = {[api.Enum.BodyPart.Torso] = "Torso", [api.Enum.BodyPart.LeftArm] = "Left Arm",
            [api.Enum.BodyPart.RightArm] = "Right Arm", [api.Enum.BodyPart.LeftLeg] = "Left Leg",
            [api.Enum.BodyPart.RightLeg] = "Right Leg"}
        for _, item in ipairs(model:GetChildren()) do
            if item:IsA("CharacterMesh") then
                local part = model:FindFirstChild(names[item.BodyPart] or "")
                if part and part:IsA("Part") and tonumber(item.MeshId) and tonumber(item.MeshId) > 0 then
                    local mesh = part:FindFirstChildOfClass("SpecialMesh") or api.Instance.new("SpecialMesh")
                    mesh.MeshType = api.Enum.MeshType.FileMesh
                    mesh.MeshId = "rbxassetid://" .. tostring(item.MeshId)
                    local texture = tonumber(item.OverlayTextureId) or 0
                    if texture <= 0 then texture = tonumber(item.BaseTextureId) or 0 end
                    mesh.TextureId = texture > 0 and "rbxassetid://" .. tostring(texture) or ""
                    mesh.Parent = part
                end
                item:Destroy()
            end
        end
    end

    function display:Restore(snapshot)
        local body = snapshot and snapshot.bodyDisplay
        if not body then return end
        snapshot.bodyDisplay = nil
        for _, connection in ipairs(body.connections) do connection:Disconnect() end
        if body.cloneDriver then body.cloneDriver:Destroy() end
        if body.r6Driver then body.r6Driver:Destroy() end
        if body.worn then body.worn:close()end
        body.model:Destroy()
        for _, entry in ipairs(body.saved) do
            pcall(function() entry[1].LocalTransparencyModifier = entry[2] end)
        end
    end

    function display:Apply(source, snapshot, description)
        local model = source:Clone()
        local body: any = {model = model, saved = {}, connections = {}}
        snapshot.bodyDisplay = body
        model.Name = "BloxCatalogVisualBodyDisplay"
        local renderer = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        if not renderer or not root then error("Bộ thân nguồn chưa tải đủ") end
        local rig = renderer.RigType.Name
        local cloneClipIds = resolveCloneClips(source, description, rig)
        local retargetR15 = description.forceFullRig and rig == "R15"
            and snapshot.humanoid.RigType == api.Enum.HumanoidRigType.R6
        convertR6(model)
        for _, part in ipairs(model:GetChildren()) do
            local group = groups[part.Name]
            if group and part:IsA("BasePart") and description[group .. "Color"] then
                part.Color = description[group .. "Color"]
            end
        end
        local head = model:FindFirstChild("Head")
        if head and (description.Head or 0) == 0 and (description.Face or 0) == 0 then
            local face = head:FindFirstChild("face") or head:FindFirstChild("Face")
            if not face then face = api.Instance.new("Decal"); face.Name = "face"; face.Parent = head end
            face.Texture = "rbxasset://textures/face.png"
        end
        local lowest
        for _, part in ipairs(model:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") and part.Transparency < 0.99 then
                local y = root.CFrame:ToObjectSpace(part.CFrame).Y - part.Size.Y / 2
                if not lowest or y < lowest then lowest = y end
            end
        end
        if not lowest then error("Bộ thân không có hình học hiển thị") end
        body.floorDistance = -lowest
        body.rig = rig
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("AnimationConstraint") then
                local a, b = item.Part0, item.Part1
                if a and b and a:IsDescendantOf(model) and b:IsDescendantOf(model) then
                    local motor = api.Instance.new("Motor6D")
                    motor.Name = item.Name
                    motor.Part0, motor.Part1 = a, b
                    motor.C0, motor.C1 = item.C0, item.C1
                    motor.Transform = item.Transform
                    motor.Parent = item.Parent
                end
                item:Destroy()
            end
        end
        renderer:Destroy()
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("Tool") or item:IsA("BaseScript") or item:IsA("ModuleScript")
                or item:IsA("BodyMover") or item:IsA("Constraint") then
                item:Destroy()
            elseif item:IsA("BasePart") then
                item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
                item.Massless = true
                item.Anchored = true
                item.LocalTransparencyModifier = 0
            elseif item:IsA("JointInstance") then
                if (item.Part0 and not item.Part0:IsDescendantOf(model))
                    or (item.Part1 and not item.Part1:IsDescendantOf(model)) then item:Destroy() end
            end
        end
        local identity = api.CFrame.new()
        local rootRest = root.CFrame
        local links, freeParts, remaining = {}, {}, {}
        local known = {[root] = true}
        local realByChild = {}
        for _, joint in ipairs(snapshot.character:GetDescendants()) do
            if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint"))
                and joint.Part1 and joint.Part1.Parent == snapshot.character then
                realByChild[joint.Part1.Name] = joint
            end
        end
        for _, joint in ipairs(model:GetDescendants()) do
            if joint:IsA("JointInstance") and joint.Part0 and joint.Part1 then
                remaining[#remaining+1] = joint
            end
        end
        while #remaining > 0 do
            local progress = false
            for index = #remaining, 1, -1 do
                local joint = remaining[index]
                local a, b = joint.Part0, joint.Part1
                if known[a] or known[b] then
                    if not (known[a] and known[b]) then
                        local forward = known[a] == true
                        local child = forward and b or a
                        local posePart = rig == "R6" and snapshot.humanoid.RigType == api.Enum.HumanoidRigType.R15
                            and snapshot.character:FindFirstChild(r6PoseParts[child.Name] or "")
                        if retargetR15 and r15PoseParts[child.Name] then
                            posePart = snapshot.character:FindFirstChild(r15PoseParts[child.Name])
                        end
                        links[#links+1] = {joint = joint, a = a, b = b, forward = forward,
                            c0 = joint.C0, c1 = joint.C1, i0 = joint.C0:Inverse(), i1 = joint.C1:Inverse(),
                            r0 = joint.C0.Rotation:Inverse(), r1 = joint.C1.Rotation,
                            posePart = posePart, childName = child.Name,
                            real = realByChild[child.Name] or realByChild[counterparts[child.Name] or ""]}
                        known[child] = true
                    end
                    table.remove(remaining, index)
                    progress = true
                end
            end
            if not progress then break end
        end
        for _, part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") and not known[part] then
                freeParts[#freeParts+1] = {part, rootRest:ToObjectSpace(part.CFrame)}
            end
        end
        local wornAt=0
        local function sync(restPose)
            local realRoot = snapshot.character:FindFirstChild("HumanoidRootPart")
            local humanoid = snapshot.humanoid
            if not realRoot or humanoid.Parent ~= snapshot.character then return end
            for _,entry in ipairs(body.saved)do entry[1].LocalTransparencyModifier=1 end
            local driverDistance = humanoid.HipHeight + realRoot.Size.Y / 2
            if humanoid.RigType == api.Enum.HumanoidRigType.R6 then
                local leg = snapshot.character:FindFirstChild("Left Leg")
                driverDistance = driverDistance + (leg and leg.Size.Y or 2)
            end
            local combatFrame=model:GetAttribute("BloxCatalogCombatFrame")
            root.CFrame = typeof(combatFrame)=="CFrame"and combatFrame
                or realRoot.CFrame * api.CFrame.new(0, body.floorDistance - driverDistance, 0)
            local cloneMotion = not restPose and api.getCloneMotion and api.getCloneMotion()
            -- The selected pack animates the physical R15 rig even when the
            -- displayed avatar is R6. Retarget those live joint rotations to
            -- the display instead of replacing them with default R6 clips.
            local packMotion = cloneMotion
                and humanoid.RigType == api.Enum.HumanoidRigType.R15
                and api.isPackActive and api.isPackActive()
            if cloneMotion and not packMotion and not body.cloneDriver
                and model:IsDescendantOf(api.Workspace) then
                body.cloneDriver = createCloneClipDriver({Instance=api.Instance, Enum=api.Enum,
                    Workspace=api.Workspace, task=task, clock=os.clock}, model, cloneClipIds,
                    function() return snapshot.bodyDisplay == body end)
            elseif (not cloneMotion or packMotion) and body.cloneDriver then
                body.cloneDriver:Destroy()
                body.cloneDriver = nil
            end
            local nativeR6 = not restPose and body.r6Driver and body.r6Driver:Step()
            local nativeClone = body.cloneDriver and body.cloneDriver:Step(cloneMotion)
            for _, entry in ipairs(links) do
                local transform = not restPose and not retargetR15 and entry.real
                    and entry.real.Transform or identity
                if model:GetAttribute("BloxCatalogCombatPose")and entry.joint:IsA("Motor6D")then
                    transform=AvatarBody.combatTransform(entry.childName,entry.joint.Transform)
                elseif nativeClone and entry.joint:IsA("Motor6D") then
                    -- Preserve the authored limb pose. Only suppress root
                    -- translation, which can lift a tiny 3D skin off the floor.
                    local clipTransform = entry.joint.Transform
                    transform = (entry.childName == "Torso" or entry.childName == "LowerTorso"
                        or entry.childName == "UpperTorso") and clipTransform.Rotation
                        or clipTransform
                elseif nativeR6 and entry.joint:IsA("Motor6D") then
                    transform = entry.joint.Transform
                elseif not restPose and entry.posePart and entry.posePart.Parent == snapshot.character
                    and entry.joint:IsA("Motor6D") then
                    local desired = entry.posePart.CFrame.Rotation
                    local rotation0 = entry.forward and entry.a.CFrame.Rotation or desired
                    local rotation1 = entry.forward and desired or entry.b.CFrame.Rotation
                    transform = entry.r0 * rotation0:Inverse() * rotation1 * entry.r1
                end
                if entry.joint:IsA("Motor6D") then
                    if cloneMotion and not nativeClone and not packMotion then
                        transform = transform * cloneDisplayGait(entry.childName, cloneMotion, api.CFrame)
                    end
                    if not nativeR6 and not nativeClone or cloneMotion and not nativeClone then
                        entry.joint.Transform = transform
                    end
                else transform = identity end
                if entry.forward then
                    entry.b.CFrame = entry.a.CFrame * entry.c0 * transform * entry.i1
                else
                    entry.a.CFrame = entry.b.CFrame * entry.c1 * transform:Inverse() * entry.i0
                end
            end
            for _, entry in ipairs(freeParts) do
                entry[1].CFrame = root.CFrame * entry[2]
            end
            if not restPose and humanoid.FloorMaterial~=api.Enum.Material.Air then
                if cloneMotion then AvatarBody.plant(model,realRoot.Position.Y-driverDistance)
                else AvatarBody.plantPose(model,snapshot.character,realRoot.Position.Y-driverDistance)end
            end
            if body.worn then
                if os.clock()-wornAt>.2 then body.worn:refresh();wornAt=os.clock()end
                body.worn:sync()
            end
        end
        body.sync = sync
        sync(true)
        local lowestFoot, lowestBody
        for _, part in ipairs(model:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") and part.Transparency < 0.99 then
                local cf = root.CFrame:ToObjectSpace(part.CFrame)
                local extent = (math.abs(cf.RightVector.Y) * part.Size.X
                    + math.abs(cf.UpVector.Y) * part.Size.Y + math.abs(cf.LookVector.Y) * part.Size.Z) / 2
                local bottom = cf.Y - extent
                lowestBody = lowestBody and math.min(lowestBody, bottom) or bottom
                if part.Name == "LeftFoot" or part.Name == "RightFoot"
                    or part.Name == "Left Leg" or part.Name == "Right Leg" then
                    lowestFoot = lowestFoot and math.min(lowestFoot, bottom) or bottom
                end
            end
        end
        body.floorDistance = -(lowestFoot or lowestBody)
        model:SetAttribute("VisualFloorDistance", body.floorDistance)
        sync()
        local camera = api.Workspace.CurrentCamera
        if not camera then error("Camera chưa sẵn sàng") end
        for _, part in ipairs(snapshot.character:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") then
                -- Native race cosmetics follow Transparency; hide only the local body.
                local base=part:GetAttribute("BloxCatalogBaseTransparency")
                body.saved[#body.saved+1] = {part, type(base)=="number"and base or part.LocalTransparencyModifier}
                part.LocalTransparencyModifier = 1
            end
        end
        model.Parent = camera
        if game.GameId==994732206 then body.worn=AvatarWearables.new(snapshot.character,source,model,true,true);body.worn:refresh();body.worn:sync()end
        if rig == "R6" and api.createR6Driver then
            body.r6Driver = api.createR6Driver(model, snapshot.humanoid, snapshot.character, function()
                return snapshot.bodyDisplay == body
            end)
        end
        body.connections[#body.connections+1] = api.RunService.RenderStepped:Connect(function()
            local ok, problem = pcall(function()
                local currentCamera = api.Workspace.CurrentCamera
                if currentCamera and model.Parent ~= currentCamera then model.Parent = currentCamera end
                sync()
            end)
            if not ok then
                self:Restore(snapshot)
                api.onFailure(snapshot, problem)
            end
        end)
        return rig
    end
    return display
end
local function createRoomR6Locomotion(api, model, humanoid, character, isCurrent)
    local driver: any = {closed = false, ready = false, resources = {}, tracks = {}}
    local ids = {idle = 180435571, walk = 180426354, jump = 125750702,
        fall = 180436148, climb = 180436334}
    local controller = model:FindFirstChildOfClass("Humanoid")
    local ownsController = not controller
    if not controller then
        controller = api.Instance.new("AnimationController")
        controller.Name = "R6VisualLocomotion"
        controller.Parent = model
    end
    local animator = controller:FindFirstChildOfClass("Animator") or api.Instance.new("Animator")
    animator.Parent = controller
    local function current()
        return not driver.closed and isCurrent() and humanoid.Parent == character
            and humanoid.Health > 0 and model.Parent ~= nil
    end
    local function stopPose(fade)
        if driver.active then driver.active:Stop(fade == nil and 0.15 or fade) end
        driver.active, driver.pose = nil, nil
    end
    function driver:Destroy()
        if self.closed then return end
        self.closed = true
        if self.jumpConnection then self.jumpConnection:Disconnect() end
        for _, entry in ipairs(self.resources) do
            pcall(function() entry.track:Stop(0); entry.track:Destroy() end)
            entry.animation:Destroy()
        end
        if ownsController then controller:Destroy() end
    end
    driver.jumpConnection = humanoid.StateChanged:Connect(function(_, nextState)
        if nextState.Name == "Jumping" then driver.jumpUntil = api.clock() + .3
        elseif nextState.Name == "Landed" then driver.jumpUntil = nil end
    end)
    api.task.spawn(function()
        local ok, problem = pcall(function()
            for pose, id in pairs(ids) do
                if not current() then return end
                local animation = api.Instance.new("Animation")
                animation.AnimationId = "rbxassetid://" .. id
                local loaded, track = pcall(function() return animator:LoadAnimation(animation) end)
                if not loaded then animation:Destroy(); error(track) end
                if not current() then track:Destroy(); animation:Destroy(); return end
                driver.resources[#driver.resources+1] = {track=track, animation=animation}
                driver.tracks[pose] = track
                track.Looped = pose ~= "jump"
                track.Priority = pose == "idle" and api.Enum.AnimationPriority.Idle or api.Enum.AnimationPriority.Movement
            end
            local deadline = api.clock() + 5
            while current() do
                local ready = true
                for _, track in pairs(driver.tracks) do if track.Length <= 0 then ready = false end end
                if ready then driver.ready = true; return end
                if api.clock() >= deadline then error("Chưa tải đủ clip chuyển động R6") end
                api.task.wait(.05)
            end
        end)
        if not ok and current() then
            driver:Destroy()
            if api.onStatus then api.onStatus(tostring(problem):sub(1,90)) end
        end
    end)
    function driver:Step()
        if not current() or not self.ready then return false end
        if api.getCloneMotion and api.getCloneMotion() then stopPose(0); return false end
        if api.isAdidasActive() then stopPose(); return false end
        local state = humanoid:GetState().Name
        local root = character:FindFirstChild("HumanoidRootPart")
        local v = root and root.AssemblyLinearVelocity
        local speed = v and math.sqrt(v.X*v.X + v.Z*v.Z) or 0
        if speed < .1 then speed = humanoid.MoveDirection.Magnitude * humanoid.WalkSpeed end
        local pose, rate = "idle", 1
        if state == "Jumping" or state == "Freefall" and self.jumpUntil and api.clock() < self.jumpUntil then pose = "jump"
        elseif state == "Freefall" then pose = "fall"
        elseif state == "Climbing" then pose = "climb"; rate = v and v.Y / 12 or 1
        elseif state == "Swimming" then pose = speed > .1 and "walk" or "idle"; rate = math.max(.1,speed/14.5)
        elseif state == "Running" or state == "RunningNoPhysics" or state == "Landed" then
            if speed > .5 then pose = "walk"; rate = math.clamp(speed/14.5,.1,3) end
        elseif state ~= "Seated" then stopPose(); return false end
        local track = self.tracks[pose]
        if self.active ~= track then
            stopPose(); self.active, self.pose = track, pose
            track:Play(.15,1,rate)
        elseif track.Looped and not track.IsPlaying then track:Play(.15,1,rate) end
        if self.speedTrack ~= track or not self.lastSpeed or math.abs(rate-self.lastSpeed) >= .01 then
            track:AdjustSpeed(rate)
            self.speedTrack, self.lastSpeed = track, rate
        end
        return true
    end
    return driver
end
local function createRoomBodyDisplay(api)
    local display = {}
    local groups = {Head = "Head", Torso = "Torso", UpperTorso = "Torso", LowerTorso = "Torso",
        ["Left Arm"] = "LeftArm", ["Right Arm"] = "RightArm", ["Left Leg"] = "LeftLeg", ["Right Leg"] = "RightLeg",
        LeftUpperArm = "LeftArm", LeftLowerArm = "LeftArm", LeftHand = "LeftArm",
        RightUpperArm = "RightArm", RightLowerArm = "RightArm", RightHand = "RightArm",
        LeftUpperLeg = "LeftLeg", LeftLowerLeg = "LeftLeg", LeftFoot = "LeftLeg",
        RightUpperLeg = "RightLeg", RightLowerLeg = "RightLeg", RightFoot = "RightLeg"}
    local counterparts = {Torso = "LowerTorso", LowerTorso = "Torso", UpperTorso = "Torso",
        ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm",
        ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg",
        LeftUpperArm = "Left Arm", RightUpperArm = "Right Arm",
        LeftUpperLeg = "Left Leg", RightUpperLeg = "Right Leg"}
    local r6PoseParts = {Torso = "UpperTorso", Head = "Head",
        ["Left Arm"] = "LeftUpperArm", ["Right Arm"] = "RightUpperArm",
        ["Left Leg"] = "LeftUpperLeg", ["Right Leg"] = "RightUpperLeg"}
    local r15PoseParts = {LowerTorso = "Torso", Head = "Head",
        LeftUpperArm = "Left Arm", RightUpperArm = "Right Arm",
        LeftUpperLeg = "Left Leg", RightUpperLeg = "Right Leg"}

    function display:Restore(snapshot)
        local body = snapshot and snapshot.bodyDisplay
        if not body then return end
        snapshot.bodyDisplay = nil
        for _, connection in ipairs(body.connections) do connection:Disconnect() end
        if body.cloneDriver then body.cloneDriver:Destroy() end
        if body.r6Driver then body.r6Driver:Destroy() end
        if body.worn then body.worn:close()end
        body.model:Destroy()
        for _, entry in ipairs(body.saved) do
            pcall(function() entry[1].LocalTransparencyModifier = entry[2] end)
        end
    end

    function display:Apply(source, snapshot, description)
        local model = source:Clone()
        local body: any = {model = model, saved = {}, connections = {}}
        snapshot.bodyDisplay = body
        model.Name = "BloxCatalogVisualBodyDisplay"
        local renderer = model:FindFirstChildOfClass("Humanoid")
        if game.GameId==994732206 then
            AvatarBody.fit(model,snapshot.character)
        end
        local root = model:FindFirstChild("HumanoidRootPart")
        if not renderer or not root then error("Bộ thân nguồn chưa tải đủ") end
        local rig = renderer.RigType.Name
        local cloneClipIds = resolveCloneClips(source, description, rig)
        local retargetR15 = description.forceFullRig and rig == "R15"
            and snapshot.humanoid.RigType == api.Enum.HumanoidRigType.R6
        renderer.EvaluateStateMachine = false
        renderer.AutomaticScalingEnabled = false
        renderer.AutoRotate = false
        renderer.RequiresNeck = false
        renderer.BreakJointsOnDeath = false
        renderer.DisplayDistanceType = api.Enum.HumanoidDisplayDistanceType.None
        renderer.DisplayName = ""
        body.renderer = renderer
        for _, part in ipairs(model:GetChildren()) do
            local group = groups[part.Name]
            if not description.fromLive and group and part:IsA("BasePart") and description[group .. "Color"] then
                part.Color = description[group .. "Color"]
            end
        end
        local head = model:FindFirstChild("Head")
        if not description.fromLive and head and (description.Head or 0) == 0 and (description.Face or 0) == 0 then
            local face = head:FindFirstChild("face") or head:FindFirstChild("Face")
            if not face then face = api.Instance.new("Decal"); face.Name = "face"; face.Parent = head end
            face.Texture = "rbxasset://textures/face.png"
        end
        local lowest
        for _, part in ipairs(model:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") and part.Transparency < 0.99 then
                local y = root.CFrame:ToObjectSpace(part.CFrame).Y - part.Size.Y / 2
                if not lowest or y < lowest then lowest = y end
            end
        end
        if not lowest then error("Bộ thân không có hình học hiển thị") end
        body.floorDistance = -lowest
        body.rig = rig
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("AnimationConstraint") then
                local a, b = item.Part0, item.Part1
                if a and b and a:IsDescendantOf(model) and b:IsDescendantOf(model) then
                    local motor = api.Instance.new("Motor6D")
                    motor.Name = item.Name
                    motor.Part0, motor.Part1 = a, b
                    motor.C0, motor.C1 = item.C0, item.C1
                    motor.Transform = item.Transform
                    motor.Parent = item.Parent
                end
                item:Destroy()
            end
        end
        for _, item in ipairs(model:GetDescendants()) do
            if item:IsA("Tool") or item:IsA("BaseScript") or item:IsA("ModuleScript") or item:IsA("BillboardGui")
                or item:IsA("BodyMover") or item:IsA("Constraint") then
                item:Destroy()
            elseif item:IsA("BasePart") then
                item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
                item.Massless = true
                item.Anchored = true
                item.LocalTransparencyModifier = 0
            elseif item:IsA("JointInstance") then
                if (item.Part0 and not item.Part0:IsDescendantOf(model))
                    or (item.Part1 and not item.Part1:IsDescendantOf(model)) then item:Destroy() end
            end
        end
        local identity = api.CFrame.new()
        local rootRest = root.CFrame
        root.Transparency = 1
        local links, freeParts, remaining = {}, {}, {}
        local known = {[root] = true}
        local realByChild = {}
        for _, joint in ipairs(snapshot.character:GetDescendants()) do
            if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint"))
                and joint.Part1 and joint.Part1.Parent == snapshot.character then
                realByChild[joint.Part1.Name] = joint
            end
        end
        for _, joint in ipairs(model:GetDescendants()) do
            if joint:IsA("JointInstance") and joint.Part0 and joint.Part1 then
                remaining[#remaining+1] = joint
            end
        end
        while #remaining > 0 do
            local progress = false
            for index = #remaining, 1, -1 do
                local joint = remaining[index]
                local a, b = joint.Part0, joint.Part1
                if known[a] or known[b] then
                    if not (known[a] and known[b]) then
                        local forward = known[a] == true
                        local child = forward and b or a
                        local posePart = rig == "R6" and snapshot.humanoid.RigType == api.Enum.HumanoidRigType.R15
                            and snapshot.character:FindFirstChild(r6PoseParts[child.Name] or "")
                        if retargetR15 and r15PoseParts[child.Name] then
                            posePart = snapshot.character:FindFirstChild(r15PoseParts[child.Name])
                        end
                        links[#links+1] = {joint = joint, a = a, b = b, forward = forward,
                            c0 = joint.C0, c1 = joint.C1, i0 = joint.C0:Inverse(), i1 = joint.C1:Inverse(),
                            r0 = joint.C0.Rotation:Inverse(), r1 = joint.C1.Rotation,
                            posePart = posePart, childName = child.Name,
                            real = realByChild[child.Name] or realByChild[counterparts[child.Name] or ""]}
                        known[child] = true
                    end
                    table.remove(remaining, index)
                    progress = true
                end
            end
            if not progress then break end
        end
        for _, part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") and not known[part] then
                freeParts[#freeParts+1] = {part, rootRest:ToObjectSpace(part.CFrame)}
            end
        end
        local wornAt=0
        local function sync(restPose)
            local realRoot = snapshot.character:FindFirstChild("HumanoidRootPart")
            local humanoid = snapshot.humanoid
            if not realRoot or humanoid.Parent ~= snapshot.character then return end
            for _,entry in ipairs(body.saved)do entry[1].LocalTransparencyModifier=1 end
            local driverDistance = humanoid.HipHeight + realRoot.Size.Y / 2
            if humanoid.RigType == api.Enum.HumanoidRigType.R6 then
                local leg = snapshot.character:FindFirstChild("Left Leg")
                driverDistance = driverDistance + (leg and leg.Size.Y or 2)
            end
            local combatFrame=model:GetAttribute("BloxCatalogCombatFrame")
            root.CFrame = typeof(combatFrame)=="CFrame"and combatFrame
                or realRoot.CFrame * api.CFrame.new(0, body.floorDistance - driverDistance, 0)
            local cloneMotion = not restPose and api.getCloneMotion and api.getCloneMotion()
            -- R6 display bodies also inherit the active pack's live R15 pose.
            local packMotion = cloneMotion
                and humanoid.RigType == api.Enum.HumanoidRigType.R15
                and api.isPackActive and api.isPackActive()
            if cloneMotion and not packMotion and not body.cloneDriver
                and model:IsDescendantOf(api.Workspace) then
                body.cloneDriver = createCloneClipDriver({Instance=api.Instance, Enum=api.Enum,
                    Workspace=api.Workspace, task=task, clock=os.clock}, model, cloneClipIds,
                    function() return snapshot.bodyDisplay == body end)
            elseif (not cloneMotion or packMotion) and body.cloneDriver then
                body.cloneDriver:Destroy()
                body.cloneDriver = nil
            end
            local nativeR6 = not restPose and body.r6Driver and body.r6Driver:Step()
            local nativeClone = body.cloneDriver and body.cloneDriver:Step(cloneMotion)
            for _, entry in ipairs(links) do
                local transform = not restPose and not retargetR15 and entry.real
                    and entry.real.Transform or identity
                if model:GetAttribute("BloxCatalogCombatPose")and entry.joint:IsA("Motor6D")then
                    transform=AvatarBody.combatTransform(entry.childName,entry.joint.Transform)
                elseif nativeClone and entry.joint:IsA("Motor6D") then
                    local clipTransform = entry.joint.Transform
                    transform = (entry.childName == "Torso" or entry.childName == "LowerTorso"
                        or entry.childName == "UpperTorso") and clipTransform.Rotation
                        or clipTransform
                elseif nativeR6 and entry.joint:IsA("Motor6D") then
                    transform = entry.joint.Transform
                elseif not restPose and entry.posePart and entry.posePart.Parent == snapshot.character
                    and entry.joint:IsA("Motor6D") then
                    local desired = entry.posePart.CFrame.Rotation
                    local rotation0 = entry.forward and entry.a.CFrame.Rotation or desired
                    local rotation1 = entry.forward and desired or entry.b.CFrame.Rotation
                    transform = entry.r0 * rotation0:Inverse() * rotation1 * entry.r1
                end
                if entry.joint:IsA("Motor6D") then
                    if cloneMotion and not nativeClone and not packMotion then
                        transform = transform * cloneDisplayGait(entry.childName, cloneMotion, api.CFrame)
                    end
                    if not nativeR6 and not nativeClone or cloneMotion and not nativeClone then
                        entry.joint.Transform = transform
                    end
                else transform = identity end
                if entry.forward then
                    entry.b.CFrame = entry.a.CFrame * entry.c0 * transform * entry.i1
                else
                    entry.a.CFrame = entry.b.CFrame * entry.c1 * transform:Inverse() * entry.i0
                end
            end
            for _, entry in ipairs(freeParts) do
                entry[1].CFrame = root.CFrame * entry[2]
            end
            if not restPose and humanoid.FloorMaterial~=api.Enum.Material.Air then
                if cloneMotion then AvatarBody.plant(model,realRoot.Position.Y-driverDistance)
                else AvatarBody.plantPose(model,snapshot.character,realRoot.Position.Y-driverDistance)end
            end
            if body.worn then
                if os.clock()-wornAt>.2 then body.worn:refresh();wornAt=os.clock()end
                body.worn:sync()
            end
        end
        body.sync = sync
        sync(true)
        local lowestFoot, lowestBody
        for _, part in ipairs(model:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") and part.Transparency < 0.99 then
                local cf = root.CFrame:ToObjectSpace(part.CFrame)
                local extent = (math.abs(cf.RightVector.Y) * part.Size.X
                    + math.abs(cf.UpVector.Y) * part.Size.Y + math.abs(cf.LookVector.Y) * part.Size.Z) / 2
                local bottom = cf.Y - extent
                lowestBody = lowestBody and math.min(lowestBody, bottom) or bottom
                if part.Name == "LeftFoot" or part.Name == "RightFoot"
                    or part.Name == "Left Leg" or part.Name == "Right Leg" then
                    lowestFoot = lowestFoot and math.min(lowestFoot, bottom) or bottom
                end
            end
        end
        body.floorDistance = -(lowestFoot or lowestBody)
        model:SetAttribute("VisualFloorDistance", body.floorDistance)
        sync()
        local camera = api.Workspace.CurrentCamera
        if not camera then error("Camera chưa sẵn sàng") end
        for _, part in ipairs(snapshot.character:GetChildren()) do
            if groups[part.Name] and part:IsA("BasePart") then
                -- Native race cosmetics follow Transparency; hide only the local body.
                local base=part:GetAttribute("BloxCatalogBaseTransparency")
                body.saved[#body.saved+1] = {part, type(base)=="number"and base or part.LocalTransparencyModifier}
                part.LocalTransparencyModifier = 1
            end
        end
        local function disablePhysicalContacts()
            -- Roblox may enable torso collisions when a Humanoid model enters
            -- the Workspace. The display overlaps the real character, so
            -- collisions here push the real character upward on every sync.
            for _, part in ipairs(model:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                    part.CanTouch = false
                    part.CanQuery = false
                end
            end
        end
        model.Parent = camera
        if game.GameId==994732206 then body.worn=AvatarWearables.new(snapshot.character,source,model,true,true);body.worn:refresh();body.worn:sync()end
        disablePhysicalContacts()
        if rig == "R6" and api.createR6Driver then
            body.r6Driver = api.createR6Driver(model, snapshot.humanoid, snapshot.character, function()
                return snapshot.bodyDisplay == body
            end)
        end
        body.connections[#body.connections+1] = api.RunService.RenderStepped:Connect(function()
            local ok, problem = pcall(function()
                local currentCamera = api.Workspace.CurrentCamera
                if currentCamera and model.Parent ~= currentCamera then
                    model.Parent = currentCamera
                    disablePhysicalContacts()
                end
                sync()
            end)
            if not ok then
                self:Restore(snapshot)
                api.onFailure(snapshot, problem)
            end
        end)
        return rig
    end
    return display
end
local renderWeaponThumbnail=VisualWeapons.thumbnail
local createWeaponPickerLocal=VisualWeapons.new
local function createPartialLegDisplay(api)
    local display={}
    local rank={LowerTorso=0,RightUpperLeg=1,LeftUpperLeg=1,RightLowerLeg=2,LeftLowerLeg=2,RightFoot=3,LeftFoot=3}
    local function binding(joint)
        local a,b,c0,c1
        if joint:IsA("Motor6D") then
            a,b,c0,c1=joint.Part0,joint.Part1,joint.C0,joint.C1
        elseif joint:IsA("AnimationConstraint") then
            local first,second=joint.Attachment0,joint.Attachment1
            if first and second then a,b,c0,c1=first.Parent,second.Parent,first.CFrame,second.CFrame
            else
                pcall(function() a,b,c0,c1=joint.Part0,joint.Part1,joint.C0,joint.C1 end)
            end
        end
        if not a or not b or not c0 or not c1 then return nil end
        local reverse=(rank[a.Name] or 0)>(rank[b.Name] or 0)
        return {joint=joint,child=reverse and a or b,parent=reverse and b or a,
            c0=reverse and c1 or c0,c1=reverse and c0 or c1,reverse=reverse}
    end
    function display:Restore(snapshot)
        local view=snapshot and snapshot.partialLegs
        if not view then return end
        snapshot.partialLegs=nil
        if view.connection then view.connection:Disconnect() end
        view.model:Destroy()
        for _,entry in ipairs(view.saved) do pcall(function() entry.part.Transparency=entry.value end) end
    end
    function display:Apply(source,snapshot,data)
        if data.useBody or snapshot.humanoid.RigType~=api.Enum.HumanoidRigType.R15 then return end
        local sourceHumanoid=source:FindFirstChildOfClass("Humanoid")
        if not sourceHumanoid or sourceHumanoid.RigType~=api.Enum.HumanoidRigType.R15 then return end
        local selected={}
        for _,side in ipairs({"Left","Right"}) do
            if (data[side.."Leg"] or 0)>0 then
                for _,suffix in ipairs({"UpperLeg","LowerLeg","Foot"}) do selected[side..suffix]=true end
            end
        end
        if not next(selected) then return end
        local joints,realJoints={},{}
        for _,joint in ipairs(source:GetDescendants()) do
            local link=binding(joint)
            if link then joints[link.child.Name]=link end
        end
        for _,joint in ipairs(snapshot.character:GetDescendants()) do
            local link=binding(joint)
            if link then realJoints[link.child.Name]=link end
        end
        local model=api.Instance.new("Model"); model.Name="NativePartialLegs"
        local view={model=model,saved={},parts={}}
        snapshot.partialLegs=view
        local ok,problem=pcall(function()
            for name in pairs(selected) do
                local native=source:FindFirstChild(name)
                local real=snapshot.character:FindFirstChild(name)
                if native and real and native:IsA("BasePart") and real:IsA("BasePart") then
                    local clone=native:Clone(); clone.Parent=model
                    for _,child in ipairs(clone:GetDescendants()) do
                        if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance")
                            or child:IsA("Decal") or child:IsA("Texture") or child:IsA("Bone")
                            or child:IsA("Attachment")) then child:Destroy() end
                    end
                    clone.Anchored=true; clone.Massless=true; clone.LocalTransparencyModifier=0
                    clone.CanCollide,clone.CanTouch,clone.CanQuery=false,false,false
                    local joint=joints[name]
                    view.parts[name]={clone=clone,real=real,joint=joint,
                        driver=realJoints[name],c0=joint and joint.c0,c1=joint and joint.c1,
                        parent=joint and joint.parent.Name}
                end
            end
            if not next(view.parts) then self:Restore(snapshot); return end
            local order={"LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
            local function sync()
                local camera=api.Workspace.CurrentCamera
                if camera and model.Parent~=camera then model.Parent=camera end
                for _,name in ipairs(order) do
                    local part=view.parts[name]
                    if part then
                        local parent=view.parts[part.parent]
                        parent=parent and parent.clone or snapshot.character:FindFirstChild(part.parent or "")
                        if parent and part.c0 and part.c1 then
                            local transform=part.driver and part.driver.joint.Transform or api.CFrame.new()
                            if part.driver and part.driver.reverse then transform=transform:Inverse() end
                            part.clone.CFrame=parent.CFrame*part.c0*transform*part.c1:Inverse()
                        else part.clone.CFrame=part.real.CFrame end
                    end
                end
            end
            sync()
            for _,part in pairs(view.parts) do
                view.saved[#view.saved+1]={part=part.real,value=part.real.Transparency}
                part.real.Transparency=1
            end
            view.connection=api.RunService.RenderStepped:Connect(function()
                local success,err=pcall(sync)
                if not success then self:Restore(snapshot); if api.onFailure then api.onFailure(err) end end
            end)
        end)
        if not ok then self:Restore(snapshot); error(problem) end
    end
    return display
end
local createWeaponPickerUI=VisualWeapons.picker
local restoreAppearance
local bodyDisplay = createV8BodyDisplay({Instance = Instance, CFrame = CFrame, Enum = Enum,
    Workspace = game:GetService("Workspace"),
    RunService = RunService,
    getCloneMotion = function() return state.CloneMotion end,
    isPackActive = function() return state.adidasActive == true end,
    createR6Driver = function(model, humanoid, character, current)
        return createR6Locomotion({Instance=Instance, Enum=Enum, task=task, clock=os.clock,
            getCloneMotion=function() return state.CloneMotion end,
            isAdidasActive=function() return state.adidasActive == true end,
            onStatus=setStatus}, model, humanoid, character, current)
    end,
    onFailure = function(snapshot, problem)
        if state.originalAppearance == snapshot then state.originalAppearance = nil end
        pcall(function() restoreAppearance(snapshot) end)
        warn("[V8 Body] " .. tostring(problem))
        setStatus("Hiển thị thân lỗi; đã khôi phục")
    end,
})
local roomBodyDisplay = createRoomBodyDisplay({Instance = Instance, CFrame = CFrame, Enum = Enum,
    Workspace = game:GetService("Workspace"),
    RunService = RunService,
    getCloneMotion = function() return state.CloneMotion end,
    isPackActive = function() return state.adidasActive == true end,
    createR6Driver = function(model, humanoid, character, current)
        return createRoomR6Locomotion({Instance=Instance, Enum=Enum, task=task, clock=os.clock,
            getCloneMotion=function() return state.CloneMotion end,
            isAdidasActive=function() return state.adidasActive == true end,
            onStatus=setStatus}, model, humanoid, character, current)
    end,
    onFailure = function(snapshot, problem)
        if state.originalAppearance == snapshot then state.originalAppearance = nil end
        pcall(function() restoreAppearance(snapshot) end)
        warn("[V8 Body] " .. tostring(problem))
        setStatus("Hiển thị thân lỗi; đã khôi phục")
    end,
})
state.CreateCloneClipDriver = function(model, source, rig, current)
    return createCloneClipDriver({Instance=Instance, Enum=Enum, Workspace=game:GetService("Workspace"),
        task=task, clock=os.clock}, model, resolveCloneClips(source, nil, rig), current)
end
local weaponReportFrame,weaponReportBox
local function showWeaponReport(report)
    if not weaponReportFrame then
        weaponReportFrame=Instance.new("Frame")
        weaponReportFrame.Name="WeaponAssetReport"
        weaponReportFrame.Size=UDim2.fromOffset(520,420)
        weaponReportFrame.Position=UDim2.new(.5,-260,.5,-210)
        weaponReportFrame.BackgroundColor3=Color3.fromRGB(22,18,34)
        weaponReportFrame.BorderSizePixel=0
        weaponReportFrame.ZIndex=100
        weaponReportFrame.Parent=ui
        corner(weaponReportFrame,10)
        makeText(weaponReportFrame,"Model vũ khí đã tải / Blox Fruits",14,10,450,25,14,Color3.fromRGB(255,255,255))
        local dismiss=makeButton(weaponReportFrame,"X",476,8,30,28,Color3.fromRGB(69,58,94))
        local copy=makeButton(weaponReportFrame,"Copy báo cáo",14,373,492,33,Color3.fromRGB(114,65,208))
        weaponReportBox=Instance.new("TextBox")
        weaponReportBox.Size=UDim2.fromOffset(492,322)
        weaponReportBox.Position=UDim2.fromOffset(14,42)
        weaponReportBox.BackgroundColor3=Color3.fromRGB(35,30,50)
        weaponReportBox.TextColor3=Color3.fromRGB(235,230,245)
        weaponReportBox.TextSize=11
        weaponReportBox.Font=Enum.Font.Code
        weaponReportBox.MultiLine=true
        weaponReportBox.TextEditable=false
        weaponReportBox.ClearTextOnFocus=false
        weaponReportBox.TextXAlignment=Enum.TextXAlignment.Left
        weaponReportBox.TextYAlignment=Enum.TextYAlignment.Top
        weaponReportBox.TextWrapped=true
        weaponReportBox.ZIndex=101
        weaponReportBox.Parent=weaponReportFrame
        on(dismiss.MouseButton1Click,function() weaponReportFrame.Visible=false end)
        on(copy.MouseButton1Click,function()
            local copier=type(setclipboard)=="function" and setclipboard
            local ok=copier and pcall(function() copier(weaponReportBox.Text) end)
            if ok then setStatus("Đã copy báo cáo mẫu vũ khí")
            else
                weaponReportBox:CaptureFocus()
                weaponReportBox.SelectionStart=1
                weaponReportBox.CursorPosition=#weaponReportBox.Text+1
                setStatus("Nhấn Ctrl+C để copy báo cáo")
            end
        end)
    end
    weaponReportBox.Text=report
    weaponReportFrame.Visible=true
end
local partialLegDisplay=createPartialLegDisplay({Instance=Instance,CFrame=CFrame,Enum=Enum,
    Workspace=game:GetService("Workspace"),RunService=RunService,
    onFailure=function(problem) warn("[Native Leg] "..tostring(problem)); setStatus("Chân hiển thị lỗi; đã khôi phục") end})
local weaponPicker
local function drawWeaponThumbnail(prepared,parent,options)
    return renderWeaponThumbnail({Instance=Instance,UDim2=UDim2,Color3=Color3,CFrame=CFrame,Vector3=Vector3},prepared,parent,options)
end
local function visualWeaponHandOffset(api,snapshot,character)
    local body=snapshot and snapshot.character==character and snapshot.bodyDisplay
    local model=body and body.model
    if not model or not model.Parent then return nil end
    if type(body.sync)=="function" then pcall(body.sync) end
    local shown=model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
    local real=character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
    if not shown or not real or not shown:IsA("BasePart") or not real:IsA("BasePart") then return nil end
    local function gripFrame(part)
        local attachment=part:FindFirstChild("RightGripAttachment")
        if attachment then return part.CFrame*attachment.CFrame end
        if part.Name=="Right Arm" then return part.CFrame*api.CFrame.new(0,-part.Size.Y*.42,0) end
        return part.CFrame
    end
    local shownGrip,realGrip=gripFrame(shown),gripFrame(real)
    local cached=body.weaponHandScale
    if cached and cached.shown==shown and cached.real==real then
        return shownGrip.Position-realGrip.Position,cached.scale,shownGrip,realGrip,body
    end
    local scale=1
    if shown.Name==real.Name and real.Size.Magnitude>.05 then
        scale=math.min(scale,shown.Size.Magnitude/real.Size.Magnitude)
    end
    local visualHead=model:FindFirstChild("Head")
    local realHead=character:FindFirstChild("Head")
    local visualRoot=model:FindFirstChild("HumanoidRootPart")
    local realRoot=character:FindFirstChild("HumanoidRootPart")
    local humanoid=snapshot.humanoid
    if visualHead and realHead and visualRoot and realRoot and humanoid and body.floorDistance then
        local driverDistance=humanoid.HipHeight+realRoot.Size.Y/2
        if humanoid.RigType==api.Enum.HumanoidRigType.R6 then
            local leg=character:FindFirstChild("Left Leg")
            driverDistance+=leg and leg.Size.Y or 2
        end
        local visualHeight=visualHead.CFrame.Position.Y+visualHead.Size.Y/2
            -(visualRoot.CFrame.Position.Y-body.floorDistance)
        local realHeight=realHead.CFrame.Position.Y+realHead.Size.Y/2
            -(realRoot.CFrame.Position.Y-driverDistance)
        if visualHeight>0 and realHeight>.1 then scale=math.min(scale,visualHeight/realHeight) end
    end
    scale=scale<.85 and math.clamp(scale,.45,.84) or 1
    body.weaponHandScale={shown=shown,real=real,scale=scale}
    return shownGrip.Position-realGrip.Position,scale,shownGrip,realGrip,body
end

local handAnchorApi={CFrame=CFrame,Enum=Enum}
local function currentVisualWeaponHandOffset(character)
    return visualWeaponHandOffset(handAnchorApi,state.originalAppearance,character)
end
local weaponVisual = createWeaponPickerLocal({Instance=Instance, CFrame=CFrame, Vector3=Vector3,
    Color3=Color3, ColorSequence=ColorSequence, NumberSequence=NumberSequence,
    NumberSequenceKeypoint=NumberSequenceKeypoint, NumberRange=NumberRange, Vector2=Vector2,
    getVisualHandOffset=currentVisualWeaponHandOffset, prepareWeaponHost=options.prepareWeaponHost,getHotbarFrame=options.getWeaponHotbarFrame, Enum=Enum, player=localPlayer, playerGui=playerGui,
    Workspace=game:GetService("Workspace"), ReplicatedStorage=game:GetService("ReplicatedStorage"),
    RunService=RunService, task=task, clock=os.clock, Players=Players, placeId=game.PlaceId, onStatus=setStatus, onReport=showWeaponReport,
    getCoreGui=function() return game:GetService("CoreGui") end,
    renderThumbnail=drawWeaponThumbnail, overlayRoot=ui, UDim2=UDim2,
    onSelection=function(mode,busy)
        if weaponPicker then weaponPicker:SetSelected(mode,busy) end
        weaponPickerButton.Text=busy and "Đang tải vũ khí…" or "Chọn vũ khí…"
        if not busy and mode and mode~="wood" and not state.restoringWeapon then
            settings.weapon=mode; persistSettings()
        elseif not busy and state.restoringWeapon then state.restoringWeapon=false
        elseif not busy and not mode then settings.weapon="";persistSettings()end
    end})
weaponPicker=createWeaponPickerUI({Instance=Instance,UDim2=UDim2,Color3=Color3,Enum=Enum,
    ui=ui,host=weaponPage,showPage=showMenuPage,on=on,corner=corner,makeText=makeText,makeButton=makeButton,
    renderThumbnail=drawWeaponThumbnail,manager=weaponVisual})
openWeaponPicker=function() weaponPicker:Open() end
local extras = createV8Additions({
    Instance = Instance, CFrame = CFrame, Enum = Enum, player = localPlayer,
    RunService = RunService, task = task, clock = os.clock,
    getCloneMotion = function() return state.CloneMotion end,
    isActive = function() return state.alive end,
    onStatus = setStatus,
    onToggle = function(enabled, busy, active, pending)
        state.adidasActive = enabled
        if enabled and not busy and active then settings.pack=active; persistSettings() end
        for key, button in pairs({community=adidasButton, aura=auraButton}) do
            local name = key == "community" and "Community" or "Aura"
            local selected = enabled and active == key
            button.Text = "adidas " .. name .. ": " .. (busy and pending == key and "ĐANG TẢI" or selected and "BẬT" or "TẮT")
            button.BackgroundColor3 = selected and Color3.fromRGB(57,161,112) or Color3.fromRGB(69,58,94)
        end
    end,
})
state.Weapon=weaponVisual;state.Extras=extras;state.Nameplate=developerNameplate
state.SetStatus=setStatus
local stopHold=MotionPacks.holdFruit(localPlayer,function()return extras.enabled end)
on(customApply.MouseButton1Click,function()
    customBox:ReleaseFocus(false)
    local raw=customBox.Text:match("^%s*(.-)%s*$")
    local ok,why=pcall(extras.EnableBundle,extras,raw)
    if ok then settings.customBundle=raw;persistSettings()else setStatus(tostring(why))end
end)
local function isCosmetic(item)
    return item:IsA("Accoutrement")and not CharacterStates.isRaceAccessory(item) or item:IsA("Shirt") or item:IsA("Pants")
        or item:IsA("ShirtGraphic") or item:IsA("BodyColors")
        or item:IsA("CharacterMesh")
end

local function keepOriginal(snapshot, item)
    snapshot.originals[#snapshot.originals + 1] = {item, item.Parent}
    item.Parent = snapshot.stash
end

local function addCosmetic(snapshot, item, parent)
    item.Parent = parent
    snapshot.added[#snapshot.added + 1] = item
end

restoreAppearance = function(snapshot)
    if not snapshot then return end
    partialLegDisplay:Restore(snapshot)
    bodyDisplay:Restore(snapshot)
    for _, item in ipairs(snapshot.added) do
        item:Destroy()
    end
    for _, entry in ipairs(snapshot.originals) do
        local item, originalParent = entry[1], entry[2]
        if originalParent and originalParent.Parent then item.Parent = originalParent end
    end
    if snapshot.humanoid.Parent then
        snapshot.humanoid.DisplayName = snapshot.displayName
    end
    extras:RestoreFace(snapshot)
    snapshot.stash:Destroy()
end

local function makeSnapshot(character, humanoid)
    return {
        character = character, humanoid = humanoid,
        displayName = humanoid.DisplayName,
        stash = Instance.new("Folder"),
        originals = {}, added = {},
    }
end

local function findMatchingAttachment(character, handle)
    for _, accessoryAttachment in ipairs(handle:GetChildren()) do
        if accessoryAttachment:IsA("Attachment") then
            for _, bodyPart in ipairs(character:GetChildren()) do
                if bodyPart:IsA("BasePart") then
                    local bodyAttachment = bodyPart:FindFirstChild(accessoryAttachment.Name)
                    if bodyAttachment and bodyAttachment:IsA("Attachment") then
                        return bodyPart, accessoryAttachment.CFrame, bodyAttachment.CFrame
                    end
                end
            end
        end
    end
    return nil
end

local function cloneAccessory(source, sourceModel, character)
    local sourceHandle = source:FindFirstChild("Handle")
    if not sourceHandle or not sourceHandle:IsA("BasePart") then return nil end
    local clone = source:Clone()
    local handle = clone:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then clone:Destroy(); return nil end

    local sourceWeld = sourceHandle:FindFirstChild("AccessoryWeld")
    local realPart, c0, c1
    if sourceWeld and sourceWeld:IsA("Weld") and sourceWeld.Part1 then
        realPart = character:FindFirstChild(sourceWeld.Part1.Name)
        c0, c1 = sourceWeld.C0, sourceWeld.C1
    end
    if not realPart then
        realPart, c0, c1 = findMatchingAttachment(character, handle)
    end
    if not realPart then
        local sourceHead = sourceModel:FindFirstChild("Head")
        realPart = character:FindFirstChild("Head")
        if sourceHead and realPart and realPart:IsA("BasePart") then
            c0 = CFrame.new()
            c1 = sourceHead.CFrame:ToObjectSpace(sourceHandle.CFrame)
        end
    end
    if not realPart or not realPart:IsA("BasePart") then
        clone:Destroy()
        return nil
    end

    for _, part in ipairs(clone:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.Massless = true
        elseif part:IsA("JointInstance") or part:IsA("WeldConstraint") then
            local p0, p1 = part.Part0, part.Part1
            if (p0 and not p0:IsDescendantOf(clone))
                or (p1 and not p1:IsDescendantOf(clone)) then
                part:Destroy()
            end
        end
    end
    handle.CFrame = realPart.CFrame * c1 * c0:Inverse()
    local weld = Instance.new("Weld")
    weld.Name = "GiftPlayerVisualWeld"
    weld.Part0 = handle
    weld.Part1 = realPart
    weld.C0 = c0
    weld.C1 = c1
    weld.Parent = handle
    return clone
end

local function applyCosmetics(sourceModel, snapshot, displayName, faceHead, targetData)
    -- The requested avatar supplies cosmetics; live race anatomy comes from the wearer.
    AvatarWearables.stripRaceAccessories(sourceModel)
    local character = snapshot.character
    local humanoid = snapshot.humanoid
    local head = character:FindFirstChild("Head")
    local sourceHead = faceHead or sourceModel:FindFirstChild("Head")
    for _, item in ipairs(character:GetChildren()) do
        if isCosmetic(item) then keepOriginal(snapshot, item) end
    end
    if head then
        for _, item in ipairs(head:GetChildren()) do
            if item:IsA("Decal") and item.Name:lower() == "face" then
                keepOriginal(snapshot, item)
            end
        end
    end

    if targetData.useBody then
        -- Classic clothing needs a passive Humanoid to render on the complete
        -- visual body. Mesh-only avatars can use the lighter display path.
        local hasClassicClothing = sourceModel:FindFirstChildOfClass("Shirt")
            or sourceModel:FindFirstChildOfClass("Pants")
            or sourceModel:FindFirstChildOfClass("ShirtGraphic")
        local display = (game.GameId==994732206 or targetData.fromLive or hasClassicClothing)
            and roomBodyDisplay or bodyDisplay
        display:Apply(sourceModel, snapshot, targetData)
        humanoid.DisplayName = displayName
        return
    end
    for _, item in ipairs(sourceModel:GetChildren()) do
        if isCosmetic(item) and not (game.GameId==994732206 and item:IsA("CharacterMesh")) then
            local clone
            if item:IsA("Accoutrement") then
                clone = cloneAccessory(item, sourceModel, character)
            else
                clone = item:Clone()
            end
            if clone then addCosmetic(snapshot, clone, character) end
        end
    end
    if game.GameId==994732206 then
        local face=sourceHead and sourceHead:FindFirstChildWhichIsA("Decal")
        if face and head then addCosmetic(snapshot,face:Clone(),head)end
    else
        extras:ApplyFace(snapshot, sourceHead, head, targetData)
        partialLegDisplay:Apply(sourceModel,snapshot,targetData)
    end
    humanoid.DisplayName = displayName
end

local function setError(stage, problem)
    local message = tostring(problem)
    warn("[Gift Player V8] " .. stage .. ": " .. message)
    setStatus(stage .. ": " .. message:sub(1, 65))
end

local function restoreNow()
    weaponVisual:Disable()
    usernameBox:ReleaseFocus(false)
    extras:Disable()
    state.avatarToken = state.avatarToken + 1
    local snapshot = state.originalAppearance
    state.originalAppearance = nil
    if snapshot then
        local ok, problem = pcall(function() restoreAppearance(snapshot) end)
        if not ok then setError("Khôi phục lỗi", problem); return end
    end
    appliedDisplayName=localPlayer.DisplayName
    refreshDeveloperReal()
    settings.avatar=""; settings.weapon=""; settings.pack=""
    persistSettings()
    setStatus(snapshot and "Đã khôi phục avatar" or "Đã hủy Apply")
end

local function cloneRoomAvatar(userId)
    local target = Players:GetPlayerByUserId(userId)
    local source = target and target ~= localPlayer and target.Character
    local h = source and source:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 or not source:FindFirstChild("Head")
        or not source:FindFirstChild("HumanoidRootPart") then return nil end
    local originalArchivable = source.Archivable
    local ok,model = pcall(function() source.Archivable=true; return source:Clone() end)
    pcall(function() source.Archivable=originalArchivable end)
    if not ok then return nil end
    if not model or not model:FindFirstChildOfClass("Humanoid") or not model:FindFirstChild("Head") then
        if model then model:Destroy() end
        return nil
    end
    return model,{useBody=true,fromLive=true}
end

local function applyAvatar(rawUsername)
    usernameBox:ReleaseFocus(false)
    local username = rawUsername:match("^%s*(.-)%s*$"):gsub("^@", "")
    if username == "" then setStatus("Nhập username Roblox trước"); return end
    if state.avatarBusy then setStatus("Đang tải avatar, chờ một chút"); return end
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        setStatus("Chờ nhân vật xuất hiện rồi thử lại")
        return
    end

    state.avatarToken = state.avatarToken + 1
    local token = state.avatarToken
    state.avatarBusy = true
    setStatus("Đang tải avatar @" .. username .. "...")
    task.spawn(function()
        local function current()
            return state.alive and token == state.avatarToken
                and localPlayer.Character == character and humanoid.Parent == character
        end
        local okId, userId = pcall(function() return Players:GetUserIdFromNameAsync(username) end)
        if not current() then state.avatarBusy = false; return end
        if not okId or not userId then
            state.avatarBusy = false
            setError("Username lỗi", userId)
            return
        end
        local targetDisplayName=username
        local roomPlayer=Players:GetPlayerByUserId(userId)
        if roomPlayer and type(roomPlayer.DisplayName)=="string" and roomPlayer.DisplayName~="" then
            targetDisplayName=roomPlayer.DisplayName
        else
            local okUsers,users=pcall(function()
                return UserService:GetUserInfosByUserIdsAsync({userId})
            end)
            if okUsers and type(users)=="table" and type(users[1])=="table"
                and type(users[1].DisplayName)=="string" and users[1].DisplayName~="" then
                targetDisplayName=users[1].DisplayName
            end
        end
        if not current() then state.avatarBusy=false; return end
        local okInfo, info = pcall(function()
            return Players:GetCharacterAppearanceInfoAsync(userId)
        end)
        if not current() then state.avatarBusy = false; return end
        local accountRig = okInfo and type(info) == "table" and info.playerAvatarType
        local okRoom, roomModel, roomData = pcall(function() return cloneRoomAvatar(userId) end)
        if not current() then
            if okRoom and roomModel then roomModel:Destroy() end
            state.avatarBusy=false; return
        end
        local desiredRig=game.GameId==994732206 and humanoid.RigType.Name or accountRig
        if okRoom and roomModel and (desiredRig == "R6" or desiredRig == "R15") then
            local roomHumanoid = roomModel:FindFirstChildOfClass("Humanoid")
            if not roomHumanoid or roomHumanoid.RigType.Name ~= desiredRig then
                roomModel:Destroy()
                roomModel, roomData = nil, nil
            end
        end
        local okModel,model,targetData,faceModel
        if okRoom and roomModel then
            okModel,model,targetData = true,roomModel,roomData
        else
        local okDesc, description = pcall(function()
            return Players:GetHumanoidDescriptionFromUserIdAsync(userId)
        end)
        if not current() then
            if okDesc and description then description:Destroy() end
            state.avatarBusy = false; return
        end
        if not okDesc or not description then
            state.avatarBusy = false
            setError("Tải avatar lỗi", description)
            return
        end
        targetData = {}
        for _, field in ipairs({"Head", "Face", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
            "Shirt", "Pants", "GraphicTShirt", "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor",
            "LeftLegColor", "RightLegColor", "WalkAnimation", "RunAnimation",
            "JumpAnimation", "FallAnimation"}) do
            targetData[field] = description[field]
        end
        local hasAccountRig = accountRig == "R6" or accountRig == "R15"
        targetData.sourceRig = game.GameId==994732206 and humanoid.RigType.Name
            or hasAccountRig and accountRig or humanoid.RigType.Name
        targetData.forceFullRig = targetData.sourceRig ~= humanoid.RigType.Name
        targetData.useBody = true
        local modelRig = targetData.sourceRig == "R15" and Enum.HumanoidRigType.R15
            or Enum.HumanoidRigType.R6
        if game.GameId==994732206 then modelRig=AvatarBody.configure(description,humanoid)end
        pcall(function() description.UseAvatarSettings = false end)
        okModel, model = pcall(function()
            return Players:CreateHumanoidModelFromDescriptionAsync(description, modelRig)
        end)
        if okModel and model and current() and not targetData.useBody and description.Head > 0
            and humanoid.RigType == Enum.HumanoidRigType.R6 then
            local okFace, loadedFace = pcall(function()
                return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
            end)
            if okFace then faceModel = loadedFace end
        end
        description:Destroy()
        if not current() then
            if faceModel then faceModel:Destroy() end
            if okModel and model then model:Destroy() end
            state.avatarBusy = false
            return
        end
        if not okModel or not model then
            state.avatarBusy = false
            setError("Tạo avatar lỗi", model)
            return
        end
        if targetData.forceFullRig then
            local generated = model:FindFirstChildOfClass("Humanoid")
            if not generated or generated.RigType.Name ~= targetData.sourceRig
                or not model:FindFirstChild("HumanoidRootPart") then
                model:Destroy()
                state.avatarBusy = false
                setError("Rig avatar lỗi", "Roblox chưa tạo đúng bộ khớp " .. targetData.sourceRig)
                return
            end
        end
        end
        if state.originalAppearance then
            local old = state.originalAppearance
            state.originalAppearance = nil
            local okRestore, problem = pcall(function() restoreAppearance(old) end)
            if not okRestore then
                if faceModel then faceModel:Destroy() end
                model:Destroy()
                state.avatarBusy = false
                setError("Khôi phục cũ lỗi", problem)
                return
            end
            appliedDisplayName=localPlayer.DisplayName
        end
        local snapshot = makeSnapshot(character, humanoid)
        state.originalAppearance = snapshot
        local okApply, problem = pcall(function()
            applyCosmetics(model, snapshot, targetDisplayName,
                faceModel and faceModel:FindFirstChild("Head"), targetData)
        end)
        if faceModel then faceModel:Destroy() end
        model:Destroy()
        if not okApply then
            state.originalAppearance = nil
            pcall(function() restoreAppearance(snapshot) end)
            state.avatarBusy = false
            appliedDisplayName=localPlayer.DisplayName
            refreshDeveloperReal()
            setError("Apply lỗi", problem)
            return
        end
        state.avatarBusy = false
        appliedDisplayName=targetDisplayName
        weaponVisual:RefreshAvatarDisplay()
        refreshDeveloperReal()
        settings.username=username; settings.avatar=username; persistSettings()
        if snapshot.bodyDisplay then
            setStatus("@" .. username .. " / hiển thị " .. snapshot.bodyDisplay.rig .. " / game " .. humanoid.RigType.Name)
            return
        end
        local gameRig = humanoid.RigType.Name
        setStatus("@" .. username .. " / rig game " .. gameRig .. " / local")
        local statusSerial = state.statusSerial
        task.spawn(function()
            local okInfo, info = pcall(function()
                return Players:GetCharacterAppearanceInfoAsync(userId)
            end)
            if not current() or state.originalAppearance ~= snapshot
                or state.statusSerial ~= statusSerial then return end
            local sourceRig = okInfo and type(info) == "table" and info.playerAvatarType
            if sourceRig == "R6" or sourceRig == "R15" then
                if sourceRig == gameRig then
                    setStatus("@" .. username .. " / mỹ phẩm V8 / game " .. gameRig)
                else
                    setStatus("@" .. username .. " gốc " .. sourceRig .. ", game " .. gameRig)
                end
            end
        end)
    end)
end

on(localPlayer.CharacterAdded, function(character)
    developerNameplate:Detach("real")
    appliedDisplayName=localPlayer.DisplayName
    task.spawn(watchRealDisplayName,character)
    extras:Disable()
    state.avatarToken = state.avatarToken + 1
    local snapshot = state.originalAppearance
    state.originalAppearance = nil
    if snapshot then pcall(function() restoreAppearance(snapshot) end) end
    setStatus("Nhân vật mới / nhập tên rồi Apply")
    task.spawn(function()
        character:WaitForChild("Head",5)
        if state.alive and localPlayer.Character==character then refreshDeveloperReal() end
    end)
end)

on(hideToggle.MouseButton1Click, function()
    state.hideRoom = not state.hideRoom
    settings.hideRoom=state.hideRoom; persistSettings()
    paintToggle()
    setRealListVisible(not state.hideRoom)
    setStatus(state.hideRoom and "Ẩn room; kết quả tìm kiếm vẫn hiện" or "Đã hiện người trong room")
end)
state.ApplyAvatar = function(rawUsername)
    usernameBox.Text = rawUsername
    applyAvatar(rawUsername)
end
on(applyButton.MouseButton1Click, function() applyAvatar(usernameBox.Text) end)
on(usernameBox.FocusLost, function(enterPressed)
    local username=usernameBox.Text:match("^%s*(.-)%s*$"):gsub("^@", "")
    if #username<=40 and username:match("^[%w_]*$") then
        settings.username=username; persistSettings()
    end
    if enterPressed then applyAvatar(usernameBox.Text) end
end)
on(restoreButton.MouseButton1Click, restoreNow)
local function choosePack(key)
    usernameBox:ReleaseFocus(false)
    if extras.enabled and extras.activePack == key or extras.pending and extras.pending.packKey == key then
        settings.pack=""; persistSettings()
        extras:Disable()
        setStatus("adidas tắt / R6 dùng chuyển động R6")
    else extras:Enable(key) end
end
on(adidasButton.MouseButton1Click, function() choosePack("community") end)
on(auraButton.MouseButton1Click, function() choosePack("aura") end)
on(scanWeaponButton.MouseButton1Click, function() usernameBox:ReleaseFocus(false); weaponVisual:Inspect() end)
on(weaponPickerButton.MouseButton1Click,function()
    usernameBox:ReleaseFocus(false); weaponPicker:Open()
end)
on(woodButton.MouseButton1Click, function()
    usernameBox:ReleaseFocus(false)
    settings.weapon=""; persistSettings()
    weaponVisual:SetMode(nil)
end)

function state.stop(keepGiftHidden)
    if not state.alive then return end
    if type(state.CloseClone)=="function" then pcall(state.CloseClone); state.CloseClone=nil end
    state.CloneMotion = nil
    state.alive = false
    restoreDefaultNames()
    developerNameplate:Destroy()
    weaponPicker:Destroy()
    weaponVisual:Destroy()
    extras:Disable()
    stopHold()
    usernameBox:ReleaseFocus(false)
    state.avatarToken = state.avatarToken + 1
    local snapshot = state.originalAppearance
    state.originalAppearance = nil
    if snapshot then pcall(function() restoreAppearance(snapshot) end) end
    giftMask:close()
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    if ownUI then ui:Destroy()else panel:Destroy()end
    if options.onClose then options.onClose()end
    if env.__bloxCatalogVisualWeaponPicker == state then env.__bloxCatalogVisualWeaponPicker = nil end
end

on(closeButton.MouseButton1Click, function() if options.onCatalog then options.onCatalog()else state.stop(false)end end)
local initialWeapon=settings.weapon
task.delay(2,function()
    if not state.alive then return end
    if settings.pack=="custom"and settings.customBundle~=""then extras:EnableBundle(settings.customBundle)
    elseif settings.pack~=""then extras:Enable(settings.pack)end
    if initialWeapon~=""and settings.weapon==initialWeapon and not weaponVisual.mode and not weaponVisual.pendingToken then
        local known=false
        weaponVisual:Scan(nil,nil,false)
        for _,definition in ipairs(weaponVisual:GetDefinitions()) do
            if definition.id==settings.weapon then known=true; break end
        end
        if known then
            state.restoringWeapon=true
            weaponVisual:SetMode(settings.weapon)
        else settings.weapon=""; persistSettings() end
    end
    if settings.avatar~="" then
        task.spawn(function()
            local character=localPlayer.Character or localPlayer.CharacterAdded:Wait()
            if character then character:WaitForChild("Humanoid",10) end
            if state.alive then applyAvatar(settings.avatar) end
        end)
    end
end)
end

AvatarClones.start(resolveCatalogMotionPack)

local env=type(getgenv)=="function"and getgenv()or _G
return env.__bloxCatalogVisualWeaponPicker
end
return AvatarVisualizer
